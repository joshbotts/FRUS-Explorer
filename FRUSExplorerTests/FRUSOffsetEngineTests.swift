// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
import UIKit
import WebKit
@testable import FRUSExplorer

// MARK: - FRUSOffsetEngineTests

/// Swift–JS flat-text equivalence tests for the offset engine.
///
/// Each test builds a `FRUSDocumentRenderModel`, obtains the Swift flat text via
/// `buildFlatText(from:)`, serializes the model to HTML, loads it into a real
/// `WKWebView` (with the offset engine, `kOffsetEngineJS`, injected as a user script), evaluates
/// `window.FRUSOffsets.flatText`, and asserts the two strings are identical.
///
/// If any test fails, the `data-skip` attributes emitted by
/// `FRUSRenderNodeHTMLSerializer` are inconsistent with the Swift traversal rules.
/// The fix is always in the serializer — never patch the JS to paper over a
/// mismatch.
///
/// These tests are `@MainActor` because `WKWebView` must be created and used on
/// the main thread.
@Suite("FRUSOffsetEngine — Swift/JS flat-text equivalence")
@MainActor
struct FRUSOffsetEngineTests {

    // MARK: - Convenience

    private func model(
        body: [FRUSRenderNode],
        footnotes: [FRUSRenderNode] = []
    ) -> FRUSDocumentRenderModel {
        FRUSDocumentRenderModel(documentId: "test", bodyNodes: body, footnotes: footnotes)
    }

    /// Loads `html` into a WKWebView, waits for completion, and returns
    /// `window.FRUSOffsets.flatText` evaluated via JavaScript.
    private func jsFlatText(
        for model: FRUSDocumentRenderModel
    ) async throws -> String {
        let html = HTMLTemplate.build(model: model, colorScheme: .light)
        let harness = OffsetEngineTestHarness()
        try await harness.load(html)
        return try await harness.evalFlatText()
    }

    // MARK: - Tests

    @Test("WKUserScript injection sets window.FRUSOffsets global")
    func userScriptInjectionSetsGlobal() async throws {
        let m = model(body: [.paragraph([.plainText("Hello.")])])
        let html = HTMLTemplate.build(model: m, colorScheme: .light)
        let harness = OffsetEngineTestHarness()
        try await harness.load(html)
        let injected = try await harness.userScriptInjected()
        // If this test fails, WKUserScript injection is broken — Sessions 144/145
        // depend on window.FRUSOffsets being set at document end.
        #expect(injected, "window.FRUSOffsets should be set by the injected WKUserScript")
    }

    @Test("Empty document produces empty flat text")
    func emptyDocument() async throws {
        let m = model(body: [])
        let swift = buildFlatText(from: m)
        let js    = try await jsFlatText(for: m)
        #expect(swift.isEmpty)
        #expect(swift == js)
    }

    @Test("Plain prose: heading + paragraphs")
    func plainProse() async throws {
        let m = model(body: [
            .heading([.plainText("Memorandum From Secretary Kissinger")]),
            .paragraph([.plainText("Washington, January 15, 1972.")]),
            .paragraph([.plainText("The meeting began at 10 a.m.")])
        ])
        let swift = buildFlatText(from: m)
        let js    = try await jsFlatText(for: m)
        #expect(swift == js)
    }

    @Test("Inline formatting: bold, italic, underline, small-caps are transparent")
    func inlineFormatting() async throws {
        let m = model(body: [
            .paragraph([
                .plainText("See "),
                .boldText([.plainText("Document 42")]),
                .plainText(", "),
                .italicText([.plainText("supra")]),
                .plainText(", "),
                .underlineText([.plainText("p. 17")]),
                .plainText(" and "),
                .smallCapsText([.plainText("nsc")]),
                .plainText(".")
            ])
        ])
        let swift = buildFlatText(from: m)
        let js    = try await jsFlatText(for: m)
        #expect(swift == js)
    }

    @Test("lineBreak contributes '\\n' to both")
    func lineBreak() async throws {
        let m = model(body: [
            .paragraph([
                .plainText("First line."),
                .lineBreak,
                .plainText("Second line.")
            ])
        ])
        let swift = buildFlatText(from: m)
        let js    = try await jsFlatText(for: m)
        #expect(swift.contains("\n"))
        #expect(swift == js)
    }

    @Test("pageBreak is offset-invisible (data-skip=1)")
    func pageBreak() async throws {
        let m = model(body: [
            .paragraph([.plainText("Before")]),
            .pageBreak(pageNumber: .arabic(17)),
            .paragraph([.plainText("After")])
        ])
        let swift = buildFlatText(from: m)
        let js    = try await jsFlatText(for: m)
        // "Before" and "After" should be contiguous — no page number in flat text
        #expect(!swift.contains("17"))
        #expect(swift == js)
    }

    @Test("footnoteMarker is offset-invisible (data-skip=1)")
    func footnoteMarker() async throws {
        let m = model(body: [
            .paragraph([
                .plainText("Body text"),
                .footnoteMarker(id: nil, type: .footnote, sequentialNumber: 1, displayLabel: "1"),
                .plainText(" continues.")
            ])
        ])
        let swift = buildFlatText(from: m)
        let js    = try await jsFlatText(for: m)
        // The marker "1" should NOT appear in the flat text
        #expect(swift == "Body text continues.")
        #expect(swift == js)
    }

    @Test("figureBlock is offset-invisible (data-skip=1)")
    func figureBlock() async throws {
        let m = model(body: [
            .paragraph([.plainText("Before figure.")]),
            .figureBlock(FigureBlock(image: FigureImageName(volumeId: "frus1946v01", graphic: "figure_1162"),
                                     head: [.plainText("Map of South-East Asia")],
                                     captions: [[.plainText("Scale 1:1,000,000")]])),
            .paragraph([.plainText("After figure.")])
        ])
        let swift = buildFlatText(from: m)
        let js    = try await jsFlatText(for: m)
        // A figure's head, placeholder and caption must NOT appear in flat text
        #expect(!swift.contains("Map") && !swift.contains("Scale") && !swift.contains("Figure"))
        #expect(swift == "Before figure.After figure.")
        #expect(swift == js)
    }

    @Test("footnoteBody in model.footnotes is offset-invisible (aside has data-skip=1)")
    func footnoteBodyIsInvisible() async throws {
        let footnote = FRUSRenderNode.footnoteBody(
            id: nil,
            type: .footnote,
            printedNumber: "1",
            sequentialNumber: 1,
            displayLabel: "1",
            children: [.paragraph([.plainText("Footnote content here.")])]
        )
        let m = model(
            body: [.paragraph([
                .plainText("Main text."),
                .footnoteMarker(id: nil, type: .footnote, sequentialNumber: 1, displayLabel: "1")
            ])],
            footnotes: [footnote]
        )
        let swift = buildFlatText(from: m)
        let js    = try await jsFlatText(for: m)
        // Footnote content must NOT appear in flat text
        #expect(!swift.contains("Footnote content"))
        // Footnote marker ("1") must also not appear
        #expect(swift == "Main text.")
        #expect(swift == js)
    }

    @Test("persNameLink: children contribute, ref and PersonEntry do not")
    func persNameLink() async throws {
        let m = model(body: [
            .paragraph([
                .persNameLink(
                    ref: "#p_HK1",
                    children: [.plainText("Henry Kissinger")],
                    person: nil
                ),
                .plainText(" met with the President.")
            ])
        ])
        let swift = buildFlatText(from: m)
        let js    = try await jsFlatText(for: m)
        #expect(swift == "Henry Kissinger met with the President.")
        #expect(swift == js)
    }

    @Test("glossLink: children contribute, ref does not")
    func glossLink() async throws {
        let m = model(body: [
            .paragraph([
                .plainText("The "),
                .glossLink(ref: "#t_NSC1", children: [.plainText("NSC")], entry: nil),
                .plainText(" meeting was brief.")
            ])
        ])
        let swift = buildFlatText(from: m)
        let js    = try await jsFlatText(for: m)
        #expect(swift == "The NSC meeting was brief.")
        #expect(swift == js)
    }

    @Test("crossRefLink: children contribute, target URL does not")
    func crossRefLink() async throws {
        let m = model(body: [
            .paragraph([
                .plainText("See "),
                .crossRefLink(target: "d42", volumeId: "frus1969-76v02",
                              broken: nil, children: [.plainText("Document 42")]),
                .plainText(".")
            ])
        ])
        let swift = buildFlatText(from: m)
        let js    = try await jsFlatText(for: m)
        #expect(swift == "See Document 42.")
        #expect(swift == js)
    }

    @Test("Broken crossRefLink: dagger marker is offset-invisible, children still contribute (#240B)")
    func brokenCrossRefLink() async throws {
        let info = BrokenRefInfo(target: "#pg_700", reason: "unknownPage",
                                 resolvedVolume: "frus1872p2v3", resolvedAnchor: "pg_700")
        let m = model(body: [
            .paragraph([
                .plainText("See "),
                .crossRefLink(target: "#pg_700", volumeId: nil,
                              broken: info, children: [.plainText("700")]),
                .plainText(".")
            ])
        ])
        let swift = buildFlatText(from: m)
        let js    = try await jsFlatText(for: m)
        // The serializer-injected dagger (†) must not enter the JS flat text — a counted
        // dagger would shift every downstream highlight offset in the document.
        #expect(swift == "See 700.")
        #expect(!js.contains("\u{2020}"))
        #expect(swift == js)
    }

    @Test("tableBlock: cell text contributes in row-major order")
    func tableBlock() async throws {
        let cells: [[TableCell]] = [
            [
                TableCell(rowSpan: 1, colSpan: 1, children: [.plainText("R1C1")]),
                TableCell(rowSpan: 1, colSpan: 2, children: [.plainText("R1C2-3")])
            ],
            [
                TableCell(rowSpan: 2, colSpan: 1, children: [.plainText("R2C1")]),
                TableCell(rowSpan: 1, colSpan: 1, children: [.plainText("R2C2")])
            ]
        ]
        let m = model(body: [.tableBlock(caption: nil, rows: cells)])
        let swift = buildFlatText(from: m)
        let js    = try await jsFlatText(for: m)
        #expect(swift.contains("R1C1"))
        #expect(swift.contains("R2C2"))
        #expect(swift == js)
    }

    @Test("listBlock: item text contributes")
    func listBlock() async throws {
        let m = model(body: [
            .listBlock(type: "ordered", heading: nil, items: [
                ListItemEntry(children: [.plainText("First item")]),
                ListItemEntry(children: [.plainText("Second item")]),
                ListItemEntry(children: [.boldText([.plainText("Third")]), .plainText(" item")])
            ], trailing: [])
        ])
        let swift = buildFlatText(from: m)
        let js    = try await jsFlatText(for: m)
        #expect(swift.contains("First item"))
        #expect(swift.contains("Third item"))
        #expect(swift == js)
    }

    @Test("attachmentBlock: nested content contributes")
    func attachmentBlock() async throws {
        let m = model(body: [
            .paragraph([.plainText("Main document.")]),
            .attachmentBlock(n: "A", children: [
                .attachmentHeading([.plainText("Attachment A")]),
                .paragraph([.plainText("Attachment content.")])
            ])
        ])
        let swift = buildFlatText(from: m)
        let js    = try await jsFlatText(for: m)
        #expect(swift.contains("Attachment A"))
        #expect(swift.contains("Attachment content."))
        #expect(swift == js)
    }

    @Test("Mixed: all skip-invisible nodes in one document")
    func allSkipInvisibleTogether() async throws {
        let footnoteBody = FRUSRenderNode.footnoteBody(
            id: nil, type: .source, printedNumber: nil,
            sequentialNumber: 1, displayLabel: "Source",
            children: [.paragraph([.plainText("NARA RG 59.")])]
        )
        let m = model(
            body: [
                .heading([.plainText("Title")]),
                .pageBreak(pageNumber: .roman(5)),         // invisible
                .paragraph([
                    .plainText("Text "),
                    .footnoteMarker(id: nil, type: .footnote, sequentialNumber: 1, displayLabel: "1"), // invisible
                    .plainText("here.")
                ]),
                .figureBlock(FigureBlock(head: [.plainText("Invisible figure")]))   // invisible
            ],
            footnotes: [footnoteBody]                        // invisible
        )
        let swift = buildFlatText(from: m)
        let js    = try await jsFlatText(for: m)
        #expect(swift == "TitleText here.")
        #expect(swift == js)
    }

    @Test("HTML special characters are identical in both representations")
    func htmlSpecialCharacters() async throws {
        let m = model(body: [
            .paragraph([.plainText("Costs < $10 & profits > $5; label: \"value\".")])
        ])
        let swift = buildFlatText(from: m)
        let js    = try await jsFlatText(for: m)
        // Swift flat text has the raw characters; JS text node values are
        // decoded (WebKit un-escapes &lt; → <, etc.)
        #expect(swift.contains("<"))
        #expect(swift.contains("&"))
        #expect(swift == js)
    }

    @Test("Long document: hundreds of paragraphs maintain offset alignment")
    func longDocument() async throws {
        let paragraphs: [FRUSRenderNode] = (1...200).map { i in
            .paragraph([.plainText("Paragraph \(i): The meeting resumed at noon.")])
        }
        let m = model(body: paragraphs)
        let swift = buildFlatText(from: m)
        let js    = try await jsFlatText(for: m)
        #expect(swift == js)
        #expect(swift.contains("Paragraph 200"))
    }

    // MARK: List heads, labels and other list children (#1371)

    /// What the page's own DOM carries for a list fixture, read after load.
    private struct ListDOMReport: Decodable {
        /// `textContent` of `.frus-document` — everything drawn, including `data-skip` text.
        let documentText: String
        /// `textContent` of each element the reader draws but the offset engine skips.
        let skippedTexts: [String]
    }

    /// Loads `fixture`, a document of `volumeId` where the test names one, through the reader's real
    /// pipeline and returns the Swift flat text, the offset engine's flat text, and what the DOM draws.
    private func listParity(
        _ fixture: String, volumeId: String? = nil
    ) async throws -> (swift: String, js: String, dom: ListDOMReport) {
        let m = try await ListShapeFixtures.renderModel(fixture, converter: ASTToRenderNodeConverter(volumeId: volumeId))
        let html = HTMLTemplate.build(model: m, colorScheme: .light)
        let harness = OffsetEngineTestHarness()
        try await harness.load(html)
        let js = try await harness.evalFlatText()
        let raw = try #require(try await harness.evaluateString("""
        (() => {
          const root = document.querySelector('.frus-document');
          const skipped = Array.from(root.querySelectorAll('[data-skip="1"]'))
            .filter(e => !e.parentElement.closest('[data-skip="1"]'))
            .map(e => e.textContent);
          return JSON.stringify({ documentText: root.textContent, skippedTexts: skipped });
        })()
        """), "the DOM report script must return a string")
        let dom = try JSONDecoder().decode(ListDOMReport.self, from: Data(raw.utf8))
        return (buildFlatText(from: m), js, dom)
    }

    /// `renderingVersion` hashes only the converter's flat text, so it cannot see a list label
    /// that reaches the DOM OUTSIDE its `data-skip` span: the hash stays put while the offset
    /// engine counts "(1)" and every highlight after it lands three characters early. Only this
    /// parity catches that, so it runs on the real d84 markup and on a list holding every child.
    @Test("d84's list heads and labels are drawn, and Swift and JS still agree on the flat text (#1371)")
    func d84ListHeadsAndLabelsParity() async throws {
        let (swift, js, dom) = try await listParity(ListShapeFixtures.d84)
        for printed in ["SUBJECT", "PARTICIPANTS:", "(1)", "(2)", "(3)", "(4)", "(5)", "(6)"] {
            #expect(dom.documentText.contains(printed), "the page does not draw \(printed)")
            #expect(dom.skippedTexts.contains { $0.contains(printed) },
                    "\(printed) is drawn outside every data-skip element")
            #expect(!swift.contains(printed), "\(printed) entered the Swift flat text")
        }
        #expect(swift.contains("In discussing agricultural problems"))
        #expect(swift == js, "Swift/JS flat text diverged on d84's lists")
    }

    @Test("A list holding every direct child the corpus uses keeps Swift and JS flat text equal (#1371)")
    func everyListChildParity() async throws {
        let (swift, js, dom) = try await listParity(ListShapeFixtures.everyChild)
        for drawn in ["Recommendations:", "By desire and on behalf of the meeting:", "a.", "b.",
                      "Henry A. Kissinger"] {
            #expect(dom.documentText.contains(drawn), "the page does not draw \(drawn)")
            #expect(dom.skippedTexts.contains { $0.contains(drawn) },
                    "\(drawn) is drawn outside every data-skip element")
        }
        #expect(swift == "Opening paragraph.First item text.Second item text.Third item text.Closing paragraph.")
        #expect(swift == js, "Swift/JS flat text diverged on a list with every child")
    }

    // MARK: Table captions (#1495)

    /// `renderingVersion` hashes only the converter's flat text, so it cannot see a caption that
    /// reaches the DOM outside its `data-skip` element: the hash stays put while the offset engine
    /// counts "Millions of Dollars" and every highlight after the table is misplaced by 19 characters.
    /// Only this parity catches that. d71's caption holds a footnote marker and ve07 d85's two
    /// line breaks, each a way for the caption to leak a character.
    @Test("Real table captions are drawn, offset-invisible, and Swift and JS still agree on the flat text (#1495)")
    func tableCaptionParity() async throws {
        let cases = [
            (TableCaptionFixtures.d355, "Millions of Dollars", "Year Ending March 20, 1950"),
            (TableCaptionFixtures.d71, "Table 1 Weapons Allocation Priorities", "Day-to-day alert"),
            (TableCaptionFixtures.ve07d85, "(billion US dollars)", "Authorized"),
        ]
        for (fixture, caption, cell) in cases {
            let (swift, js, dom) = try await listParity(fixture)
            #expect(dom.documentText.contains(caption), "the page does not draw \(caption)")
            #expect(dom.skippedTexts.contains { $0.contains(caption) },
                    "\(caption) is drawn outside every data-skip element")
            #expect(!swift.contains(caption), "\(caption) entered the Swift flat text")
            #expect(swift.contains(cell), "the cells must still be flat text")
            #expect(swift == js, "Swift/JS flat text diverged on the table captioned \(caption)")
        }
    }

    // MARK: Words of the book's own (L173)

    /// `renderingVersion` can't see words that reach the DOM outside their `data-skip` element: the offset engine would
    /// count "[Extract.]", and every highlight after it would be drawn ten characters early. Only this parity sees that.
    @Test("Words of the book's own are drawn, offset-invisible, and Swift and JS still agree on the flat text (L173)",
          arguments: PrintedMarkFixtures.marked)
    func printedMarkParity(_ document: PrintedMarkFixtures.Document) async throws {
        let (swift, js, dom) = try await listParity(document.xml, volumeId: document.volume)
        let compact = PrintedMarkFixtures.compact
        for mark in document.marks {
            #expect(compact(dom.documentText).contains(compact(mark.drawn + mark.next)),
                    "“\(mark.drawn)” isn't drawn above “\(mark.next)”: \(dom.documentText)")
            #expect(dom.skippedTexts.contains(mark.drawn), "“\(mark.drawn)” is drawn outside data-skip: \(dom.skippedTexts)")
        }
        #expect(!swift.isEmpty && swift == js, "Swift/JS flat text diverged on \(document)")
    }
}

// MARK: - TableCaptionLayoutTests (#1495)

/// Measures, through the reader's own stylesheet, that a table's caption prints the way
/// history.state.gov prints a table's head: above the table, in italics, from the table's left
/// edge. The `<caption>` element's own default is centred.
@Suite("A table's caption prints above the table, in italics, from its left edge (#1495)")
@MainActor
struct TableCaptionLayoutTests {

    /// What the page drew for the caption.
    private struct CaptionReport: Decodable {
        /// Computed `font-style` of the caption.
        let fontStyle: String
        /// The caption's bottom edge and the table's first row's top edge.
        let captionBottom: Double, firstRowTop: Double
        /// The left edge of the caption's first character, and of the table.
        let textLeft: Double, tableLeft: Double
    }

    @Test("d355's caption sits above its first row, italic, starting at the table's left edge")
    func captionSitsAboveTheTable() async throws {
        let model = try await ListShapeFixtures.renderModel(TableCaptionFixtures.d355)
        let harness = OffsetEngineTestHarness()
        try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light))
        let raw = try #require(try await harness.evaluateString("""
        (() => {
          const caption = document.querySelector('.frus-document table.frus-table > caption');
          if (!caption) return null;
          const table = caption.closest('table');
          const row = table.querySelector('tr');
          const text = document.createTreeWalker(caption, NodeFilter.SHOW_TEXT).nextNode();
          const r = document.createRange(); r.setStart(text, 0); r.setEnd(text, 1);
          return JSON.stringify({
            fontStyle: getComputedStyle(caption).fontStyle,
            captionBottom: caption.getBoundingClientRect().bottom,
            firstRowTop: row.getBoundingClientRect().top,
            textLeft: r.getBoundingClientRect().left,
            tableLeft: table.getBoundingClientRect().left
          });
        })()
        """), "d355's table has no caption on the page")
        let report = try JSONDecoder().decode(CaptionReport.self, from: Data(raw.utf8))
        #expect(report.fontStyle == "italic", "the caption must print in italics: \(report.fontStyle)")
        #expect(report.captionBottom <= report.firstRowTop + 0.5,
                "the caption must sit above the first row (caption bottom \(report.captionBottom), row top \(report.firstRowTop))")
        #expect(abs(report.textLeft - report.tableLeft) < 1,
                "the caption must start at the table's left edge, not centred (text \(report.textLeft), table \(report.tableLeft))")
    }
}

// MARK: - ListLabelSelectionTests (#1371)

/// A selection whose start or end falls inside an offset-invisible (`data-skip`) node maps to −1
/// in `kSelectionJS`, so the reader treats it as a footnote selection: the Mac's selection bar
/// disables Highlight and Excerpt, and the iPhone and iPad edit menu leaves them out (#1540).
/// A drag from the left edge of a numbered item commonly starts on its
/// printed label, so restoring the labels under `data-skip` (#1371) would have made numbered
/// paragraphs harder to highlight than they were while the labels were missing.
///
/// These tests hit-test the reader's page with `document.caretRangeFromPoint` — the same
/// point → `VisiblePosition` path a macOS mouse-down and an iOS selection gesture take, which a
/// unit-test web view cannot synthesise natively — make the selection a drag between those two
/// points would make, and read the payload the production bridge posts to the coordinator.
@Suite("List labels and heads do not block a highlightable selection (#1371)")
@MainActor
struct ListLabelSelectionTests {

    /// What the drag script found, so a failure names what it hit.
    private struct DragReport: Decodable {
        /// Why the script could not run the drag, when it could not.
        let error: String?
        /// Where the start caret landed: its container, the element holding it, and the offset.
        let startCaret: String?
        /// Where the end caret landed, described the same way.
        let endCaret: String?
    }

    /// Loads d84 and returns the harness plus the Swift flat text its offsets index.
    private func loadedD84() async throws -> (OffsetEngineTestHarness, String) {
        let model = try await ListShapeFixtures.renderModel(ListShapeFixtures.d84)
        let harness = OffsetEngineTestHarness()
        try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light))
        return (harness, buildFlatText(from: model))
    }

    /// The UTF-16 offset of `needle` in `flat`.
    private func offset(of needle: String, in flat: String) throws -> Int {
        let range = try #require(flat.range(of: needle), "\"\(needle)\" is not in the flat text")
        return flat.utf16.distance(from: flat.utf16.startIndex, to: range.lowerBound)
    }

    /// A script that drags from one point to another and reports what it hit.
    ///
    /// `from` and `to` are JS expressions, evaluated in the page, that each yield
    /// `{ el, x, y }` — a point in viewport coordinates and the drawn element it aims at (or
    /// `null`). The target is scrolled to the middle of the viewport first, because
    /// `caretRangeFromPoint` only hit-tests what is on screen.
    private func dragScript(scrollTo: String, from: String, to: String) -> String {
        """
        (() => {
          const scrollTarget = \(scrollTo);
          if (!scrollTarget) return JSON.stringify({ error: 'the element to drag over is not on the page' });
          scrollTarget.scrollIntoView({ block: 'center' });
          const centre = (el) => { const r = el.getBoundingClientRect(); return { el, x: r.left + r.width / 2, y: r.top + r.height / 2 }; };
          const inText = (li, skipEl, n) => {
            const walker = document.createTreeWalker(li, NodeFilter.SHOW_TEXT,
              { acceptNode: t => (skipEl && skipEl.contains(t)) ? NodeFilter.FILTER_REJECT : NodeFilter.FILTER_ACCEPT });
            let t = walker.nextNode();
            while (t && t.nodeValue.trim().length <= n) t = walker.nextNode();
            if (!t) return null;
            const r = document.createRange(); r.setStart(t, n); r.setEnd(t, n + 1);
            const b = r.getBoundingClientRect();
            return { el: null, x: b.left + 0.5, y: b.top + b.height / 2 };
          };
          const from = \(from);
          const to = \(to);
          if (!from || !to) return JSON.stringify({ error: 'a drag endpoint could not be placed' });
          const a = document.caretRangeFromPoint(from.x, from.y);
          const b = document.caretRangeFromPoint(to.x, to.y);
          if (!a || !b) return JSON.stringify({ error: 'caretRangeFromPoint returned no caret' });
          const describe = (c) => {
            const n = c.startContainer;
            const el = n.nodeType === Node.ELEMENT_NODE ? n : n.parentElement;
            const what = n.nodeType === Node.TEXT_NODE ? '#text "' + n.nodeValue.slice(0, 16) + '"' : n.nodeName;
            return what + ' in ' + el.tagName.toLowerCase() + (el.className ? '.' + el.className : '') + ' @' + c.startOffset;
          };
          getSelection().removeAllRanges();
          getSelection().setBaseAndExtent(a.startContainer, a.startOffset, b.startContainer, b.startOffset);
          return JSON.stringify({ error: null, startCaret: describe(a), endCaret: describe(b) });
        })()
        """
    }

    /// The label element reading `text`, as a JS expression.
    private func label(_ text: String) -> String {
        "Array.from(document.querySelectorAll('.list-label')).find(e => e.textContent.trim() === '\(text)')"
    }

    /// Runs `script` and returns the report and the payload the bridge posted.
    private func drag(
        _ harness: OffsetEngineTestHarness, _ script: String
    ) async throws -> (DragReport, SelectionPayload?) {
        var report: DragReport?
        let payload = try await harness.selectionPayload {
            let raw = try await harness.evaluateString(script)
            report = try JSONDecoder().decode(DragReport.self, from: Data((raw ?? "{\"error\":\"no result\"}").utf8))
        }
        return (try #require(report), payload)
    }

    @Test("A drag that starts on a printed label selects from the item's first word, highlightably")
    func dragStartingOnALabel() async throws {
        let (harness, flat) = try await loadedD84()
        let script = dragScript(
            scrollTo: label("(2)"),
            from: "centre(\(label("(2)")))",
            to: "inText(\(label("(2)")).closest('li'), \(label("(2)")), 20)")
        let (report, payload) = try await drag(harness, script)
        #expect(report.error == nil, "\(report.error ?? "")")
        let selection = try #require(payload, "the selection bridge posted nothing")
        #expect(selection.hasOffsets,
                "a drag starting on (2) must stay highlightable; the bridge posted start \(selection.start), end \(selection.end) for \"\(selection.text)\"; carets \(report.startCaret ?? "?") → \(report.endCaret ?? "?")")
        let itemStart = try offset(of: "In discussing agricultural", in: flat)
        #expect(selection.start == itemStart, "the selection should begin at the item's first word")
        #expect(selection.end == itemStart + 20)
    }

    /// "(1)" is the list's first label, and it opens the list inside d84's `<p>`: the snap must
    /// find the item after it, not the paragraph text before it.
    @Test("A drag that starts on the first label, (1), selects from its item's first word, highlightably")
    func dragStartingOnTheFirstLabel() async throws {
        let (harness, flat) = try await loadedD84()
        let script = dragScript(
            scrollTo: label("(1)"),
            from: "centre(\(label("(1)")))",
            to: "inText(\(label("(1)")).closest('li'), \(label("(1)")), 20)")
        let (report, payload) = try await drag(harness, script)
        #expect(report.error == nil, "\(report.error ?? "")")
        let selection = try #require(payload, "the selection bridge posted nothing")
        #expect(selection.hasOffsets,
                "a drag starting on (1) must stay highlightable; the bridge posted start \(selection.start), end \(selection.end) for \"\(selection.text)\"; carets \(report.startCaret ?? "?") → \(report.endCaret ?? "?")")
        let itemStart = try offset(of: "During the discussion", in: flat)
        #expect(selection.start == itemStart, "the selection should begin at item (1)'s first word")
        #expect(selection.end == itemStart + 20)
    }

    @Test("A drag that ends on a printed label keeps its offsets, ending where that item begins")
    func dragEndingOnALabel() async throws {
        let (harness, flat) = try await loadedD84()
        let script = dragScript(
            scrollTo: label("(3)"),
            from: "inText(\(label("(2)")).closest('li'), \(label("(2)")), 5)",
            to: "centre(\(label("(3)")))")
        let (report, payload) = try await drag(harness, script)
        #expect(report.error == nil, "\(report.error ?? "")")
        let selection = try #require(payload, "the selection bridge posted nothing")
        #expect(selection.hasOffsets,
                "a drag ending on (3) must stay highlightable; the bridge posted start \(selection.start), end \(selection.end) for \"\(selection.text)\"; carets \(report.startCaret ?? "?") → \(report.endCaret ?? "?")")
        #expect(selection.start == (try offset(of: "In discussing agricultural", in: flat)) + 5)
        #expect(selection.end == (try offset(of: "With reference to Gagarin", in: flat)))
    }

    /// A selection that spans labels — both ends inside items — was always mappable; this pins
    /// that the labels between its ends do not disturb its offsets, and that the text WebKit
    /// hands the bridge — what Look Up and Copy receive — keeps the labels it crosses. That text
    /// is the cost `user-select: none` on the list parts would have had: measured, it drops them.
    @Test("A selection across several labelled items keeps its offsets, and its text keeps the labels")
    func aSelectionAcrossLabelsKeepsItsOffsets() async throws {
        let (harness, flat) = try await loadedD84()
        let script = dragScript(
            scrollTo: label("(2)"),
            from: "inText(\(label("(1)")).closest('li'), \(label("(1)")), 4)",
            to: "inText(\(label("(3)")).closest('li'), \(label("(3)")), 4)")
        let (report, payload) = try await drag(harness, script)
        #expect(report.error == nil, "\(report.error ?? "")")
        let selection = try #require(payload, "the selection bridge posted nothing")
        #expect(selection.hasOffsets, "start \(selection.start), end \(selection.end)")
        #expect(selection.start == (try offset(of: "During the discussion", in: flat)) + 4)
        #expect(selection.end == (try offset(of: "With reference to Gagarin", in: flat)) + 4)
        #expect(selection.text.contains("In discussing agricultural problems"))
        #expect(selection.text.contains("(2)") && selection.text.contains("(3)"),
                "the selection's own text lost a label it crosses: \(selection.text.debugDescription)")
    }

    /// The words under a letter's heading are where a drag over the whole letter starts, as a table's caption is.
    @Test("A drag that starts or ends on words of the book's own keeps its offsets (L173)")
    func dragOverAPrintedMark() async throws {
        let model = try await PrintedMarkFixtures.model(PrintedMarkFixtures.letter)
        let harness = OffsetEngineTestHarness()
        try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light))
        let flat = buildFlatText(from: model)
        let mark = "document.querySelector('.printed-mark')"
        let number = try offset(of: "No. 1.]", in: flat)

        let (from, starting) = try await drag(harness, dragScript(
            scrollTo: mark, from: "inText(\(mark), null, 2)",
            to: "inText(document.querySelector('p.body:not(.printed-mark)'), null, 12)"))
        #expect(from.error == nil, "\(from.error ?? "")")
        let start = try #require(starting, "the selection bridge posted nothing")
        #expect(start.hasOffsets, "carets \(from.startCaret ?? "") and \(from.endCaret ?? ""): \(start.start)–\(start.end)")
        #expect(start.start == number, "the selection should begin at the text after the words")
        #expect(start.end == (try offset(of: ": Contrary to what", in: flat)) + 12)

        let (to, ending) = try await drag(harness, dragScript(
            scrollTo: mark, from: "inText(document.querySelector('.frus-document h2'), null, 1)",
            to: "inText(\(mark), null, 4)"))
        #expect(to.error == nil, "\(to.error ?? "")")
        let end = try #require(ending, "the selection bridge posted nothing")
        #expect(end.hasOffsets && end.start == 1 && end.end == number,
                "carets \(to.startCaret ?? "") and \(to.endCaret ?? ""): \(end.start)–\(end.end)")
    }

    @Test("A drag that starts on a list heading selects from the list's first item, highlightably")
    func dragStartingOnAHeading() async throws {
        let (harness, flat) = try await loadedD84()
        let heading = "Array.from(document.querySelectorAll('.list-heading')).find(e => e.textContent.trim() === 'SUBJECT')"
        let script = dragScript(
            scrollTo: heading,
            from: "centre(\(heading))",
            to: "inText(\(heading).nextElementSibling.querySelector('li'), null, 12)")
        let (report, payload) = try await drag(harness, script)
        #expect(report.error == nil, "\(report.error ?? "")")
        let selection = try #require(payload, "the selection bridge posted nothing")
        #expect(selection.hasOffsets,
                "a drag starting on SUBJECT must stay highlightable; the bridge posted start \(selection.start), end \(selection.end) for \"\(selection.text)\"; carets \(report.startCaret ?? "?") → \(report.endCaret ?? "?")")
        let itemStart = try offset(of: "Vienna Meeting Between", in: flat)
        #expect(selection.start == itemStart)
        #expect(selection.end == itemStart + 12)
    }

    // MARK: The move is scoped to list parts in the document body

    /// A body footnote, a labelled list inside that footnote, and a list whose closer is the last
    /// thing in the document — the three places a list part's endpoint must NOT move, or has
    /// nothing mapped after it to move to.
    private static let scopeFixture = """
    <div type="document" xml:id="d1">
      <p>Body text with a note.<note n="1" xml:id="d1fn1"><p>The enclosures were:</p><list><label>(a)</label><item>A memorandum of conversation.</item><label>(b)</label><item>A draft reply.</item></list></note> More body text.</p>
      <list><label>1.</label><item>The last item.</item><closer><signed>Henry A. Kissinger</signed></closer></list>
    </div>
    """

    /// Selects from `startOffset` in the first text node under the element `start` names to
    /// `endOffset` in the first text node under `end` — the endpoints themselves, no hit-testing,
    /// because a popover and the Footnotes list are not on screen to hit-test.
    /// `prepare` runs first — it opens the footnote popover, which is not rendered until shown.
    private func selectScript(prepare: String = "", start: String, startOffset: Int,
                              end: String, endOffset: Int) -> String {
        """
        (() => {
          \(prepare);
          const firstText = (el) => el && document.createTreeWalker(el, NodeFilter.SHOW_TEXT).nextNode();
          const a = firstText(\(start));
          const b = firstText(\(end));
          if (!a || !b) return JSON.stringify({ error: 'an endpoint element is not on the page' });
          getSelection().removeAllRanges();
          getSelection().setBaseAndExtent(a, \(startOffset), b, \(endOffset));
          return JSON.stringify({ error: null, startCaret: a.nodeValue, endCaret: b.nodeValue });
        })()
        """
    }

    /// Loads the scope fixture and returns the harness plus its Swift flat text.
    private func loadedScopeFixture() async throws -> (OffsetEngineTestHarness, String) {
        let model = try await ListShapeFixtures.renderModel(Self.scopeFixture)
        let harness = OffsetEngineTestHarness()
        try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light))
        return (harness, buildFlatText(from: model))
    }

    /// #1371 kept a footnote marker outside every list part unmapped, so this selection, which ends
    /// on the body paragraph's marker, was a footnote selection, and this test pinned that. #2132
    /// found the cost: a reader who selects a sentence with its note's mark loses Highlight and
    /// Excerpt. The marker is now a drawn part, and the end maps where it stands, after "Body text
    /// with a note." (`FootnoteMarkSelectionTests` holds the rest). A popover and the Footnotes list
    /// stay unmapped, below.
    @Test("A selection ending on a footnote marker in the body ends where the marker stands (#2132)")
    func aFootnoteMarkerInTheBodyEndsWhereItStands() async throws {
        let (harness, flat) = try await loadedScopeFixture()
        let (report, payload) = try await drag(harness, selectScript(
            start: Self.bodyParagraph, startOffset: 5,
            end: "document.querySelector('.frus-document button.fn-marker')", endOffset: 0))
        #expect(report.error == nil, "\(report.error ?? "")")
        let selection = try #require(payload, "the selection bridge posted nothing")
        #expect(selection.hasOffsets, "a marker endpoint in the body must map: start \(selection.start), end \(selection.end)")
        let base = try offset(of: "Body text with a note.", in: flat)
        #expect(selection.start == base + 5)
        #expect(selection.end == base + "Body text with a note.".utf16.count)
    }

    /// The body paragraph the next two tests start in: its first text node is mapped.
    private static let bodyParagraph =
        "Array.from(document.querySelectorAll('.frus-document p.body')).find(p => p.textContent.includes('Body text'))"

    /// Nothing mapped follows a popover, so a label inside one would move to the end of the flat
    /// text and turn a drag from the body into the popover into a highlight of the rest of the
    /// document. It must stay unmapped, as it was.
    @Test("A selection ending on a label inside a footnote popover is still a footnote selection")
    func aLabelInAFootnotePopoverStillMapsToNothing() async throws {
        let (harness, _) = try await loadedScopeFixture()
        let (report, payload) = try await drag(harness, selectScript(
            prepare: "document.querySelector('aside.footnote').showPopover()",
            start: Self.bodyParagraph, startOffset: 5,
            end: "document.querySelector('aside.footnote .list-label')", endOffset: 1))
        #expect(report.error == nil, "\(report.error ?? "")")
        let selection = try #require(payload, "the selection bridge posted nothing")
        #expect(!selection.hasOffsets, "a popover label must stay unmapped: start \(selection.start), end \(selection.end)")
    }

    @Test("A selection ending on a label in the Footnotes list is still a footnote selection")
    func aLabelInTheFootnotesListStillMapsToNothing() async throws {
        let (harness, _) = try await loadedScopeFixture()
        let (report, payload) = try await drag(harness, selectScript(
            start: Self.bodyParagraph, startOffset: 5,
            end: "document.querySelector('.footnotes-section .list-label')", endOffset: 1))
        #expect(report.error == nil, "\(report.error ?? "")")
        let selection = try #require(payload, "the selection bridge posted nothing")
        #expect(!selection.hasOffsets, "a Footnotes-list label must stay unmapped: start \(selection.start), end \(selection.end)")
    }

    @Test("A drag that ends on a closer after the document's last item ends at the end of the flat text")
    func aDragEndingOnTheLastCloserEndsAtTheEnd() async throws {
        let (harness, flat) = try await loadedScopeFixture()
        let (report, payload) = try await drag(harness, selectScript(
            start: "Array.from(document.querySelectorAll('.frus-document li')).find(li => li.textContent.includes('The last item'))",
            startOffset: 0,
            end: "document.querySelector('.frus-document .list-trailing')", endOffset: 5))
        #expect(report.error == nil, "\(report.error ?? "")")
        let selection = try #require(payload, "the selection bridge posted nothing")
        #expect(selection.hasOffsets, "start \(selection.start), end \(selection.end) for \"\(selection.text)\"")
        #expect(selection.start == (try offset(of: "The last item.", in: flat)))
        #expect(selection.end == flat.utf16.count, "nothing mapped follows the closer, so the end is the flat text's end")
    }

    // MARK: The list's other children, and a footnote marker inside a list part

    /// Loads `everyChild` — a salute, a line break, a loose note, page breaks and a figure among
    /// the items — and returns the harness plus its Swift flat text.
    private func loadedEveryChild() async throws -> (OffsetEngineTestHarness, String) {
        let model = try await ListShapeFixtures.renderModel(ListShapeFixtures.everyChild)
        let harness = OffsetEngineTestHarness()
        try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light))
        return (harness, buildFlatText(from: model))
    }

    /// A list child that is neither its head nor a label — a salute before the first item, a loose
    /// note, a line break, a figure, a page break — is drawn in a `.list-aside` inside the item it
    /// precedes, where no heading or label encloses it; only the aside's own rule moves it.
    @Test("A drag that starts on a salute inside a list selects from the first item's first word, highlightably")
    func dragStartingOnAListAside() async throws {
        let (harness, flat) = try await loadedEveryChild()
        let aside = "Array.from(document.querySelectorAll('.frus-document .list-aside')).find(e => e.textContent.includes('By desire'))"
        let script = dragScript(
            scrollTo: aside,
            from: "centre(\(aside).querySelector('.salutation'))",
            to: "inText(\(aside).closest('li'), \(aside), 5)")
        let (report, payload) = try await drag(harness, script)
        #expect(report.error == nil, "\(report.error ?? "")")
        let selection = try #require(payload, "the selection bridge posted nothing")
        #expect(selection.hasOffsets,
                "a drag starting on the salute must stay highlightable; the bridge posted start \(selection.start), end \(selection.end) for \"\(selection.text)\"; carets \(report.startCaret ?? "?") → \(report.endCaret ?? "?")")
        let itemStart = try offset(of: "First item text.", in: flat)
        #expect(selection.start == itemStart, "the selection should begin at the first item's first word")
        #expect(selection.end == itemStart + 5)
    }

    /// A footnote marker drawn inside a list part — a note in a label, as 87 labels in 51
    /// documents carry, or in a head — is part of that part, so an endpoint on it moves with the
    /// part to the item's first letter rather than mapping to −1. Since #2132 the marker is a drawn
    /// part of its own, and the first mapped character after it is still the item's first letter,
    /// since the rest of the label is skipped. (A marker outside every list part maps where it
    /// stands: `aFootnoteMarkerInTheBodyEndsWhereItStands`.)
    @Test("A selection starting on a footnote marker inside a label moves to that label's item, highlightably")
    func aFootnoteMarkerInsideALabelMovesWithIt() async throws {
        let (harness, flat) = try await loadedEveryChild()
        let (report, payload) = try await drag(harness, selectScript(
            start: "document.querySelector('.frus-document .list-label button.fn-marker')", startOffset: 0,
            end: "Array.from(document.querySelectorAll('.frus-document p.body')).find(p => p.textContent.includes('Closing paragraph'))",
            endOffset: 7))
        #expect(report.error == nil, "\(report.error ?? "")")
        #expect(report.startCaret == "2", "the start must sit in the label's footnote marker, not \(report.startCaret ?? "nothing")")
        let selection = try #require(payload, "the selection bridge posted nothing")
        #expect(selection.hasOffsets, "start \(selection.start), end \(selection.end) for \"\(selection.text)\"")
        #expect(selection.start == (try offset(of: "First item text.", in: flat)))
        #expect(selection.end == (try offset(of: "Closing paragraph.", in: flat)) + 7)
    }

    // MARK: A table's caption (#1495)

    /// Loads `fixture` and returns the harness plus its Swift flat text.
    private func loaded(_ fixture: String) async throws -> (OffsetEngineTestHarness, String) {
        let model = try await ListShapeFixtures.renderModel(fixture)
        let harness = OffsetEngineTestHarness()
        try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light))
        return (harness, buildFlatText(from: model))
    }

    /// A table's caption is drawn under `data-skip` like a list's heading, so a drag that starts
    /// on "Millions of Dollars" — the natural place to start selecting a table — would otherwise
    /// map to −1 and lose Highlight and Excerpt. d355's first cell is empty, so the selection
    /// begins at the first cell that holds text.
    @Test("A drag that starts on a table's caption selects from its first cell's first word, highlightably")
    func dragStartingOnACaption() async throws {
        let (harness, flat) = try await loaded(TableCaptionFixtures.d355)
        let caption = "document.querySelector('.frus-document caption.table-caption')"
        let cell = "Array.from(document.querySelectorAll('.frus-document td')).find(td => td.textContent.includes('Year Ending March 20, 1950'))"
        let script = dragScript(
            scrollTo: caption,
            from: "centre(\(caption))",
            to: "inText(\(cell), null, 10)")
        let (report, payload) = try await drag(harness, script)
        #expect(report.error == nil, "\(report.error ?? "")")
        let selection = try #require(payload, "the selection bridge posted nothing")
        #expect(selection.hasOffsets,
                "a drag starting on the caption must stay highlightable; the bridge posted start \(selection.start), end \(selection.end) for \"\(selection.text)\"; carets \(report.startCaret ?? "?") → \(report.endCaret ?? "?")")
        let cellStart = try offset(of: "Year Ending March 20, 1950", in: flat)
        #expect(selection.start == cellStart, "the selection should begin at the first cell's first word")
        #expect(selection.end == cellStart + 10)
    }

    /// v41 d86's captioned table sits in a footnote. Nothing mapped follows a popover, so a caption
    /// there that moved like a body caption would turn a drag from the body into the popover into
    /// a highlight of the rest of the document. It must stay unmapped, as a label there does.
    @Test("A selection ending on a table caption inside a footnote popover is still a footnote selection")
    func aCaptionInAFootnotePopoverStillMapsToNothing() async throws {
        let (harness, _) = try await loaded(TableCaptionFixtures.v41d86)
        let (report, payload) = try await drag(harness, selectScript(
            prepare: "document.querySelector('aside.footnote').showPopover()",
            start: "document.querySelector('.frus-document p.body')", startOffset: 5,
            end: "document.querySelector('aside.footnote caption.table-caption')", endOffset: 3))
        #expect(report.error == nil, "\(report.error ?? "")")
        let selection = try #require(payload, "the selection bridge posted nothing")
        #expect(!selection.hasOffsets, "a popover caption must stay unmapped: start \(selection.start), end \(selection.end)")
    }
}

// MARK: - ListLabelLayoutTests (#1371)

/// Measures, through the reader's own stylesheet, that a printed label sits where the bullet
/// went: a labelled list draws no bullet, and each label hangs left of its item's first line —
/// including an item that opens with a `<p>`, which 11,343 labelled items in the corpus do and
/// which an inline label would push onto a line of its own.
@Suite("A printed list label hangs where the bullet went (#1371)")
@MainActor
struct ListLabelLayoutTests {

    /// One label and the box of its item's first line of text.
    private struct LabelBox: Decodable {
        /// The label's text, so a failure names it.
        let label: String
        /// The label's border box, left and right edges and vertical middle.
        let left: Double, right: Double, middle: Double
        /// The item's first character: its left edge, top and bottom.
        let textLeft: Double, textTop: Double, textBottom: Double
    }

    /// What the page drew for the labelled list.
    private struct LayoutReport: Decodable {
        /// Computed `list-style-type` of each labelled list.
        let listStyles: [String]
        /// Each label and its item's first line.
        let labels: [LabelBox]
    }

    @Test("A labelled list draws no bullet, and each label hangs beside its item's first line")
    func labelsHangBesideTheirItems() async throws {
        let model = try await ListShapeFixtures.renderModel("""
        <div type="document" xml:id="d1">
          <p>The points were these: <list>
            <label>(1)</label>
            <item>An item that runs inline, long enough to wrap onto a second line of the reading column so the hang can be seen.</item>
            <label>(2)</label>
            <item><p>An item that opens with its own paragraph, the shape 11,343 labelled items take.</p></item>
            <label>Article 12.</label>
            <item>An item whose label is wider than the space a bullet takes.</item>
          </list></p>
        </div>
        """)
        let harness = OffsetEngineTestHarness()
        try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light))
        let raw = try #require(try await harness.evaluateString("""
        (() => {
          const lists = Array.from(document.querySelectorAll('.frus-document ul.labelled, .frus-document ol.labelled'));
          const labels = Array.from(document.querySelectorAll('.frus-document li > .list-label')).map(label => {
            const box = label.getBoundingClientRect();
            const li = label.closest('li');
            const walker = document.createTreeWalker(li, NodeFilter.SHOW_TEXT,
              { acceptNode: t => (label.contains(t) || !t.nodeValue.trim()) ? NodeFilter.FILTER_REJECT : NodeFilter.FILTER_ACCEPT });
            const text = walker.nextNode();
            const r = document.createRange(); r.setStart(text, 0); r.setEnd(text, 1);
            const t = r.getBoundingClientRect();
            return { label: label.textContent, left: box.left, right: box.right, middle: (box.top + box.bottom) / 2,
                     textLeft: t.left, textTop: t.top, textBottom: t.bottom };
          });
          return JSON.stringify({ listStyles: lists.map(l => getComputedStyle(l).listStyleType), labels });
        })()
        """), "the layout script must return a string")
        let report = try JSONDecoder().decode(LayoutReport.self, from: Data(raw.utf8))

        #expect(report.listStyles == ["none"], "the labelled list must draw no bullet: \(report.listStyles)")
        try #require(report.labels.map(\.label) == ["(1)", "(2)", "Article 12."],
                     "measured the wrong labels: \(report.labels.map(\.label))")
        for box in report.labels {
            #expect(box.right <= box.textLeft + 0.5,
                    "\(box.label) overlaps its item's text (label right \(box.right), text left \(box.textLeft))")
            #expect(box.middle >= box.textTop && box.middle <= box.textBottom,
                    "\(box.label) is not on its item's first line (label middle \(box.middle), line \(box.textTop)–\(box.textBottom))")
        }
        // The two short labels hang in the same column, so their items start flush.
        #expect(abs(report.labels[0].textLeft - report.labels[1].textLeft) < 0.5,
                "items (1) and (2) must start at the same x: \(report.labels[0].textLeft) vs \(report.labels[1].textLeft)")
    }
}

// MARK: - Test harness

/// Async `WKWebView` wrapper for loading HTML and evaluating JavaScript in tests.
///
/// Creates a WKWebView with the full production configuration (URL scheme handler
/// + offset-engine user script) so the injection path is identical to production.
///
/// Internal rather than private since #1386: `FootnoteListIndentRenderTests` loads the
/// reader's real stylesheet through it and measures computed style and layout, which no
/// string assertion on the serializer's markup can see.
@MainActor
final class OffsetEngineTestHarness: NSObject, WKNavigationDelegate {

    /// The iPhone and iPad reader's own web view (#1540), wired to ``coordinator`` as
    /// `_FRUSDocumentWebViewiOS.makeUIView` wires it, so a test can build the edit menu's group
    /// from what the page reported and see what choosing an item does to the page.
    let webView: _FRUSEditMenuWebView
    private var loadContinuation: CheckedContinuation<Void, Error>?

    /// The production message handler the page's scripts post to. Kept (#1371) so a test can
    /// read the `selectionChanged` payload the real bridge sends — see
    /// ``selectionPayload(timeout:after:)``. Nothing else in the harness reads it.
    let coordinator: _FRUSWebViewCoordinator

    /// Builds an 800×600 web view on the production configuration, delegating to `self`, whose
    /// scheme handler serves no figure image and fetches none: an empty store of its own, never
    /// the app's (#1516), so no test reaches the device's figures or the network through it.
    override convenience init() {
        self.init(figureImages: FigureImageStore())
    }

    /// Builds the web view with a scheme handler that serves figure images from `figureImages`.
    init(figureImages: FigureImageStore) {
        // A coordinator with no callbacks set satisfies the messageHandler requirement; a test
        // that wants the selection payload sets `onSelectionChanged` through
        // `selectionPayload(timeout:after:)`.
        let stubCoordinator = _FRUSWebViewCoordinator()
        coordinator = stubCoordinator
        let handler = FRUSURLSchemeHandler()
        handler.figureImages = figureImages
        let config = WKWebViewConfiguration.frusExplorerConfiguration(
            schemeHandler:  handler,
            messageHandler: stubCoordinator
        )
        // Give the web view a concrete frame so WebKit allocates a proper
        // rendering surface for script execution.
        webView = _FRUSEditMenuWebView(
            frame: CGRect(x: 0, y: 0, width: 800, height: 600),
            configuration: config
        )
        super.init()
        webView.selectionReports = stubCoordinator
        webView.navigationDelegate = self
    }

    /// Loads an HTML string and waits until `webView(_:didFinish:)` fires.
    func load(_ html: String) async throws {
        try await withCheckedThrowingContinuation { cont in
            loadContinuation = cont
            webView.loadHTMLString(html, baseURL: nil)
        }
    }

    /// Runs the offset engine JS inline and returns the flat text.
    ///
    /// We execute the DFS inline rather than reading `window.FRUSOffsets.flatText`
    /// (set by the injected WKUserScript) because `WKUserScript` injection timing
    /// can be unreliable in unit-test environments where the WebKit process runs
    /// without a foreground window. The inline execution is semantically identical
    /// — same traversal logic, same DOM state — and produces the correct result for
    /// the equivalence assertion. A separate test (`userScriptInjectionSetsGlobal`)
    /// specifically verifies that the injected script sets `window.FRUSOffsets`.
    func evalFlatText() async throws -> String {
        // Mirror of kOffsetEngineJS, executed after didFinish guarantees
        // the DOM is ready. Uses chars.join('') instead of string concatenation
        // to avoid O(n²) string growth for large documents.
        let js = """
        (() => {
          const root = document.querySelector('.frus-document');
          if (!root) return '';
          const chars = [];
          function walk(n) {
            if (n.nodeType === 3) { chars.push(n.nodeValue); return; }
            if (n.nodeType !== 1) return;
            if (n.dataset && n.dataset.skip === '1') return;
            if (n.tagName === 'BR') { chars.push('\\n'); return; }
            for (const c of n.childNodes) walk(c);
          }
          walk(root);
          return chars.join('');
        })()
        """
        let result = try await webView.evaluateJavaScript(js)
        return (result as? String) ?? ""
    }

    /// Evaluates `script` in the loaded page and returns its result as a string.
    ///
    /// The script must evaluate to a string — typically `JSON.stringify(...)` of whatever
    /// the caller measured — because the async `evaluateJavaScript` bridge cannot carry
    /// `undefined` or a DOM object back to Swift. A non-string result returns `nil`, so a
    /// caller that `#require`s it fails naming the script rather than decoding an empty
    /// string.
    func evaluateString(_ script: String) async throws -> String? {
        let result = try await webView.evaluateJavaScript(script)
        return result as? String
    }

    /// Runs `action` — which must change the page's selection — and returns the first
    /// `selectionChanged` payload the production bridge posts afterwards, or `nil` when none
    /// arrives within `timeout`.
    ///
    /// This is the path the reader takes end to end: WebKit fires `selectionchange`,
    /// `kSelectionJS` maps the range through `window.FRUSOffsets`, posts `selectionChanged`, and
    /// the coordinator decodes it with `decodeFRUSSelectionEvent` — the same payload whose
    /// `hasOffsets` decides whether `DocumentView` enables Highlight and Excerpt. A cleared
    /// selection is not a payload and is skipped.
    ///
    /// `timeout` bounds a hang, not WebKit's pace: its clock starts before `action` runs, and the
    /// first payload ends the wait, so a pass costs only what the bridge takes. It was 5 s until
    /// 2026-11-27, when CI's three-core runner went past it: `ListLabelSelectionTests`' popover
    /// test, the slowest of its suite in 8 of 14 runs there, took 4.52 s in one and failed after
    /// 5.71 s in another with nothing posted, each time more than five times the median of the
    /// rest of its suite (run 46022965606, at a commit that changed no reader code).
    /// `FigureReaderTests` had already waited 20 s for the same failure, seen once on an iPhone 17
    /// under iOS 26.4. A bridge that never posts costs a minute a test.
    func selectionPayload(
        timeout: Duration = .seconds(60),
        after action: () async throws -> Void
    ) async throws -> SelectionPayload? {
        let (events, continuation) = AsyncStream.makeStream(of: SelectionPayload.self)
        coordinator.onSelectionChanged = { continuation.yield($0) }
        defer { coordinator.onSelectionChanged = nil }
        let timer = Task {
            try? await Task.sleep(for: timeout)
            continuation.finish()
        }
        defer { timer.cancel() }
        try await action()
        for await payload in events {
            return payload
        }
        return nil
    }

    /// Runs `action` and returns whether the production bridge reports the page's selection cleared
    /// within `timeout`: the `{ start: -1, end: -1 }` message `postCleared` sends, which the
    /// coordinator turns into `onSelectionCleared` (#1540). `timeout` bounds a hang, as
    /// ``selectionPayload(timeout:after:)``'s does.
    func selectionCleared(
        timeout: Duration = .seconds(60),
        after action: () async throws -> Void
    ) async throws -> Bool {
        let (events, continuation) = AsyncStream.makeStream(of: Void.self)
        coordinator.onSelectionCleared = { continuation.yield(()) }
        defer { coordinator.onSelectionCleared = nil }
        let timer = Task {
            try? await Task.sleep(for: timeout)
            continuation.finish()
        }
        defer { timer.cancel() }
        try await action()
        for await _ in events {
            return true
        }
        return false
    }

    /// Returns `true` if `window.FRUSOffsets` was set by the injected WKUserScript.
    func userScriptInjected() async throws -> Bool {
        let result = try await webView.evaluateJavaScript(
            "window.FRUSOffsets !== null && window.FRUSOffsets !== undefined"
        )
        return (result as? Bool) ?? false
    }

    // MARK: WKNavigationDelegate

    /// Resumes a pending `load(_:)` once the page has finished loading.
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        loadContinuation?.resume(returning: ())
        loadContinuation = nil
    }

    /// Fails a pending `load(_:)` with the navigation's error.
    func webView(
        _ webView: WKWebView,
        didFail navigation: WKNavigation!,
        withError error: Error
    ) {
        loadContinuation?.resume(throwing: error)
        loadContinuation = nil
    }

    /// Fails a pending `load(_:)` when the navigation fails before it commits.
    func webView(
        _ webView: WKWebView,
        didFailProvisionalNavigation navigation: WKNavigation!,
        withError error: Error
    ) {
        loadContinuation?.resume(throwing: error)
        loadContinuation = nil
    }
}

// MARK: - SelectionScriptParityTests (#269)

/// Guards the two copies of the text-selection bridge script — the embedded Swift constant
/// `kSelectionJS` (the copy actually injected) and the reference `Resources/frus-selection.js`
/// — against drift. They diverged before #269 (the constant had gained `text`/footnote handling
/// the file lacked); this suite fails loudly if the file's body ever falls out of sync again.
struct SelectionScriptParityTests {

    /// The JS body below any leading `/** … */` JSDoc header, whitespace-trimmed. `kSelectionJS`
    /// has no block comment, so it is just trimmed; the resource file's header is stripped.
    private func jsBody(_ source: String) -> String {
        if let close = source.range(of: "*/") {
            return String(source[close.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return source.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    @Test("kSelectionJS and frus-selection.js share an identical body")
    func selectionScriptsInSync() throws {
        let url = try #require(
            Bundle.main.url(forResource: "frus-selection", withExtension: "js"),
            "frus-selection.js must ship in the app bundle for the parity guard to run")
        let fileSource = try String(contentsOf: url, encoding: .utf8)
        #expect(jsBody(fileSource) == jsBody(kSelectionJS))
    }

    @Test("both copies capture blockText in the footnote branch")
    func bothCaptureBlockText() throws {
        let url = try #require(Bundle.main.url(forResource: "frus-selection", withExtension: "js"))
        let fileSource = try String(contentsOf: url, encoding: .utf8)
        // A regression tripwire independent of the byte-parity check above.
        for source in [kSelectionJS, fileSource] {
            #expect(source.contains("enclosingBlockText"))
            #expect(source.contains("start: -1, end: -1, text, blockText"))
        }
    }

    @Test("both copies carry the selection rect and post the scroll hide-signal")
    func bothCaptureRectAndScroll() throws {
        let url = try #require(Bundle.main.url(forResource: "frus-selection", withExtension: "js"))
        let fileSource = try String(contentsOf: url, encoding: .utf8)
        // Research-rail Phase A: rect/scale on selections + a throttled selectionScrolled signal.
        for source in [kSelectionJS, fileSource] {
            #expect(source.contains("getBoundingClientRect"))
            #expect(source.contains("rect: geom.rect, scale: geom.scale"))
            #expect(source.contains("selectionScrolled"))
        }
    }
}

// MARK: - FRUSSelectionEventDecodeTests (#269 + Research-rail Phase A)

/// Pure decode of the `selectionChanged` message body, testable without a `WKScriptMessage`.
struct FRUSSelectionEventDecodeTests {

    @Test("In-document selection decodes to a .selection payload with offsets")
    func rangedSelection() {
        let event = decodeFRUSSelectionEvent(from: ["start": 3, "end": 10, "text": "telegram"])
        #expect(event == .selection(SelectionPayload(start: 3, end: 10, text: "telegram")))
        if case .selection(let p) = event { #expect(p.hasOffsets) } else { Issue.record("expected .selection") }
    }

    @Test("Footnote selection carries text and blockText, no offsets")
    func footnoteSelection() {
        let event = decodeFRUSSelectionEvent(from: [
            "start": -1, "end": -1, "text": "64 D 171",
            "blockText": "Source: National Archives, RG 59, Lot File 64 D 171."])
        #expect(event == .selection(SelectionPayload(
            start: -1, end: -1, text: "64 D 171",
            blockText: "Source: National Archives, RG 59, Lot File 64 D 171.")))
        if case .selection(let p) = event { #expect(!p.hasOffsets) } else { Issue.record("expected .selection") }
    }

    @Test("Footnote selection with missing blockText falls back to the raw text")
    func footnoteWithoutBlockText() {
        let event = decodeFRUSSelectionEvent(from: ["start": -1, "end": -1, "text": "64 D 171"])
        #expect(event == .selection(SelectionPayload(start: -1, end: -1, text: "64 D 171", blockText: "64 D 171")))
    }

    @Test("Sentinel offsets with empty text decode to .cleared, even with a stray blockText")
    func clearedSelection() {
        #expect(decodeFRUSSelectionEvent(from: ["start": -1, "end": -1]) == .cleared)
        #expect(decodeFRUSSelectionEvent(from: ["start": -1, "end": -1, "text": ""]) == .cleared)
        // The empty-text guard precedes the blockText read, so a stray key can't resurrect it.
        #expect(decodeFRUSSelectionEvent(
            from: ["start": -1, "end": -1, "text": "", "blockText": "junk"]) == .cleared)
    }

    @Test("In-document selection ignores a stray blockText key")
    func rangedIgnoresBlockText() {
        let event = decodeFRUSSelectionEvent(
            from: ["start": 2, "end": 6, "text": "abc", "blockText": "junk"])
        #expect(event == .selection(SelectionPayload(start: 2, end: 6, text: "abc")))
    }

    @Test("Malformed and degenerate bodies decode to nil")
    func malformedBodies() {
        #expect(decodeFRUSSelectionEvent(from: [:]) == nil)
        #expect(decodeFRUSSelectionEvent(from: ["start": "x", "end": 4]) == nil)
        // Degenerate in-document range (end <= start) is not a valid selection.
        #expect(decodeFRUSSelectionEvent(from: ["start": 5, "end": 5, "text": "x"]) == nil)
    }

    @Test("Selection carries the bounding rect + scale when present (both branches)")
    func selectionCarriesRect() {
        let ranged = decodeFRUSSelectionEvent(from: [
            "start": 3, "end": 10, "text": "t",
            "rect": ["x": 12.0, "y": 40.0, "w": 100.0, "h": 18.0], "scale": 1.0])
        #expect(ranged == .selection(SelectionPayload(
            start: 3, end: 10, text: "t", rect: CGRect(x: 12, y: 40, width: 100, height: 18), scale: 1)))

        let footnote = decodeFRUSSelectionEvent(from: [
            "start": -1, "end": -1, "text": "x", "blockText": "b",
            "rect": ["x": 5.0, "y": 6.0, "w": 7.0, "h": 8.0], "scale": 2.0])
        #expect(footnote == .selection(SelectionPayload(
            start: -1, end: -1, text: "x", blockText: "b",
            rect: CGRect(x: 5, y: 6, width: 7, height: 8), scale: 2)))
    }

    @Test("Absent or partial rect tolerates to nil rect, scale 1 (old payloads still decode)")
    func rectTolerant() {
        // Pre-rect payload shape (no rect/scale keys).
        #expect(decodeFRUSSelectionEvent(from: ["start": 3, "end": 10, "text": "t"])
                == .selection(SelectionPayload(start: 3, end: 10, text: "t", rect: nil, scale: 1)))
        // Rect present but missing a field → nil rect, scale still defaults.
        #expect(decodeFRUSSelectionEvent(from: [
            "start": 3, "end": 10, "text": "t", "rect": ["x": 1.0, "y": 2.0, "w": 3.0]])
                == .selection(SelectionPayload(start: 3, end: 10, text: "t", rect: nil, scale: 1)))
    }
}

// MARK: - NARACitationStrategyTests (#269)

/// The strategy routing for a footnote's detected citation quick-fills — F1 of the #269 review
/// (route by the citation's own record group, not a hardcoded RG 59).
struct NARACitationStrategyTests {

    @Test("Lot strategy honours an explicit record group")
    func lotHonoursExplicitRG() {
        #expect(LookupStrategy.lotStrategy(recordGroup: "84", lotFile: "64 D 171") == .lotFileRG84)
        #expect(LookupStrategy.lotStrategy(recordGroup: "59", lotFile: "55 F 44") == .lotFileRG59)
    }

    @Test("Lot strategy infers RG 84 from an F-designator when the RG is absent")
    func lotInfersFDesignator() {
        #expect(LookupStrategy.lotStrategy(recordGroup: nil, lotFile: "55 F 44") == .lotFileRG84)
        #expect(LookupStrategy.lotStrategy(recordGroup: nil, lotFile: "57–F103") == .lotFileRG84)
        // A D-designator (or any non-F) lot without an explicit RG stays RG 59 (the default).
        #expect(LookupStrategy.lotStrategy(recordGroup: nil, lotFile: "64 D 171") == .lotFileRG59)
    }

    @Test("Keyword strategy scopes to the named RG, else general")
    func keywordStrategyRouting() {
        #expect(LookupStrategy.keywordStrategy(recordGroup: "59") == .keywordRG59)
        #expect(LookupStrategy.keywordStrategy(recordGroup: "84") == .keywordRG84)
        // A presidential-library collection (no record group) gets a general keyword search.
        #expect(LookupStrategy.keywordStrategy(recordGroup: nil) == .keyword)
        #expect(LookupStrategy.keywordStrategy(recordGroup: "256") == .keyword)
    }
}

// MARK: - FloatingSelectionBarGeometryTests (Research-rail Phase B)

/// Pure clamping/flip geometry for the floating selection bar's ``FloatingSelectionBar/anchorCenter``.
struct FloatingSelectionBarGeometryTests {

    private let container = CGSize(width: 800, height: 600)
    private let barSize = CGSize(width: 200, height: 40)   // halfW 100, halfH 20

    @Test("Below anchoring centres the bar under the selection")
    @MainActor
    func belowCentred() {
        let center = FloatingSelectionBar.anchorCenter(
            selection: CGRect(x: 100, y: 200, width: 60, height: 20),   // midX 130, maxY 220
            barSize: barSize, in: container, below: true)
        // x = midX (well within bounds); y = maxY + gap(8) + halfH(20) = 248.
        #expect(center == CGPoint(x: 130, y: 248))
    }

    @Test("A selection near the left edge clamps the bar fully on-screen")
    @MainActor
    func clampsLeft() {
        let center = FloatingSelectionBar.anchorCenter(
            selection: CGRect(x: 0, y: 200, width: 20, height: 20),     // midX 10
            barSize: barSize, in: container, below: true)
        // minX = halfW(100) + margin(8) = 108 wins over midX 10.
        #expect(center.x == 108)
    }

    @Test("A selection near the right edge clamps the bar fully on-screen")
    @MainActor
    func clampsRight() {
        let center = FloatingSelectionBar.anchorCenter(
            selection: CGRect(x: 780, y: 200, width: 20, height: 20),   // midX 790
            barSize: barSize, in: container, below: true)
        // maxX = width(800) - halfW(100) - margin(8) = 692 wins over midX 790.
        #expect(center.x == 692)
    }

    @Test("Below anchoring flips above when it would clip past the container bottom")
    @MainActor
    func flipsAboveNearBottom() {
        let center = FloatingSelectionBar.anchorCenter(
            selection: CGRect(x: 100, y: 560, width: 60, height: 20),   // maxY 580, minY 560
            barSize: barSize, in: container, below: true)
        // centreBelow 608 would clip (608+20+8 > 600) → flip to centreAbove = 560 - 8 - 20 = 532.
        #expect(center.y == 532)
    }

    @Test("Above anchoring (macOS) flips below when it would clip past the container top")
    @MainActor
    func flipsBelowNearTop() {
        let center = FloatingSelectionBar.anchorCenter(
            selection: CGRect(x: 100, y: 10, width: 60, height: 20),    // minY 10, maxY 30
            barSize: barSize, in: container, below: false)
        // centreAbove -18 would clip (-18-20-8 < 0) → flip to centreBelow = 30 + 8 + 20 = 58.
        #expect(center.y == 58)
    }
}

// MARK: - SelectionBarStateTests (Research-rail Phase B)

/// Visibility + the false-clear debounce for ``SelectionBarState`` — the bar must survive the
/// spurious `selectioncleared` a bar tap fires, yet dismiss on a real clear.
@MainActor
struct SelectionBarStateTests {

    @Test("present shows the bar with its anchor + footnote flag; hideNow clears it")
    func presentAndHide() {
        let state = SelectionBarState()
        #expect(state.isVisible == false)

        let rect = CGRect(x: 1, y: 2, width: 3, height: 4)
        state.present(rect: rect, atFootnote: true)
        #expect(state.isVisible)
        #expect(state.anchor == rect)
        #expect(state.atFootnote)

        state.hideNow()
        #expect(state.isVisible == false)
        #expect(state.anchor == nil)
    }

    @Test("A re-present cancels a pending debounced hide (bar survives the false clear)")
    func presentCancelsScheduledHide() async {
        let state = SelectionBarState()
        state.present(rect: CGRect(x: 0, y: 0, width: 10, height: 10), atFootnote: false)
        state.scheduleHide(after: 50)   // false-clear opens the debounce window…
        let reanchored = CGRect(x: 5, y: 5, width: 10, height: 10)
        state.present(rect: reanchored, atFootnote: false)   // …but a fresh selection re-presents
        try? await Task.sleep(for: .milliseconds(120))       // let the cancelled window elapse
        #expect(state.isVisible)
        #expect(state.anchor == reanchored)
    }

    @Test("scheduleHide dismisses the bar once its window elapses with no intervening present")
    func scheduleHideDismisses() async {
        let state = SelectionBarState()
        state.present(rect: CGRect(x: 0, y: 0, width: 10, height: 10), atFootnote: false)
        state.scheduleHide(after: 30)
        try? await Task.sleep(for: .milliseconds(120))
        #expect(state.isVisible == false)
    }
}

// MARK: - SelectionEditMenuItemTests (#1540)

/// The iPhone and iPad edit menu's own items (#1540): which verbs a selection offers, in what order,
/// under what spoken names, and what each performs — and the web view's rule for adding them.
///
/// `SelectionEditMenuTests` in the UI target is the half that drives UIKit: it selects a word in a
/// real document and reads the menu UIKit drew. This half pins what that test cannot reach — a
/// footnote selection (the fixture has no footnote), each colour's action, the three guards in
/// `_FRUSEditMenuWebView.selectionGroup()` (a handler, a reported selection, text in it), and the
/// clear that follows a chosen item, read from a page through the real selection bridge.
///
/// Two pieces of the wiring are reached by no test here or in the UI suite: `buildMenu(with:)`'s
/// `builder.system == .context` guard, which keeps the items out of the iPad's menu bar (a
/// `UIMenuBuilder` cannot be built in a test), and the representables' `forgetSelection()` call
/// when a new page loads (`updateUIView` needs a SwiftUI context). The insertion at the start of
/// the menu is the UI suite's.
///
/// Version history:
///   1.0 — #1540: initial implementation, with a dot for each of four colours
///   1.1 — L207 (the owner's answers 1059 and 1064): two dots, *Highlight* with the seven colours in it, and the reader's names
@MainActor
struct SelectionEditMenuItemTests {

    /// Collects what the menu's items perform, so a test can read it back.
    @MainActor
    private final class Recorder {
        var verbs: [SelectionVerb] = []
        var changed = 0
        var cleared = 0
    }

    /// The names the edit menu speaks for a reader who has highlighted nothing yet, in the order of #1540's decision and the
    /// owner's answer 1059.
    static let spokenNames = ["Highlight Yellow", "Highlight Green", "Highlight", "Excerpt", "Look Up in NARA", "Note"]

    /// A selection in the document body, as the selection bridge reports one.
    private static let bodySelection = SelectionPayload(start: 3, end: 12, text: "Synthetic")

    /// A selection inside a footnote: text, its note, no offsets.
    private static let footnoteSelection = SelectionPayload(
        start: -1, end: -1, text: "Lot 61 D 233", blockText: "Source: Lot 61 D 233.")

    /// What each item is called aloud: its title, or for an untitled colour dot its image's label,
    /// which is where the menu reads an untitled item's name (the UI suite measured "Circle" when
    /// the name was on the action instead).
    static func spokenName(_ item: UIMenuElement) -> String {
        item.title.isEmpty ? (item.image?.accessibilityLabel ?? "") : item.title
    }

    /// The colours' list among a group's items, *Highlight*.
    private func list(in group: UIMenu) throws -> UIMenu {
        try #require(group.children.compactMap { $0 as? UIMenu }.first { $0.identifier == SelectionEditMenu.listIdentifier })
    }

    /// Every item of `group` that does something, those of a list inside it among them, in order.
    private func actions(in group: UIMenu) -> [UIAction] {
        group.children.flatMap { ($0 as? UIMenu).map(actions(in:)) ?? [$0 as? UIAction].compactMap(\.self) }
    }

    @Test("Besides the colours, a selection in the document body offers Excerpt, Look Up in NARA and Note")
    func bodySelectionOffersEveryVerb() {
        #expect(SelectionEditMenu.verbs(hasDocumentOffsets: true) == [.excerpt, .lookUpInNARA, .note])
    }

    @Test("A footnote selection offers only Look Up in NARA and Note")
    func footnoteSelectionOffersLookUpAndNote() {
        #expect(SelectionEditMenu.verbs(hasDocumentOffsets: false) == [.lookUpInNARA, .note])
    }

    @Test("The group is inline: two dots, the list of colours, and the three verbs, each with the name VoiceOver reads")
    func itemsCarryTheirSpokenNames() throws {
        let group = SelectionEditMenu.menu(hasDocumentOffsets: true) { _ in }
        #expect(group.identifier == SelectionEditMenu.identifier)
        #expect(group.options.contains(.displayInline))
        #expect(group.children.map(Self.spokenName) == Self.spokenNames)
        // A colour of the row is an untitled dot with an image; the list and the three verbs are titled.
        for dot in group.children.prefix(2) {
            #expect(dot is UIAction && dot.title.isEmpty && dot.image != nil)
        }
        #expect(group.children.dropFirst(2).allSatisfy { !$0.title.isEmpty && $0.image != nil })
        // The list is a menu of its own, which opens, and not a part of the row: every colour by name, with its dot.
        let list = try list(in: group)
        #expect(group.children.firstIndex(of: list) == 2 && !list.options.contains(.displayInline))
        #expect(list.children.map(\.title) == ["Yellow", "Green", "Blue", "Pink", "Purple", "Teal", "Gray"])
        #expect(list.children.allSatisfy { $0.image != nil })
    }

    /// The two colours are the ones used last, and every colour goes by the reader's name for it: aloud with the colour where
    /// there's only a dot to go by, and without it where the name is written.
    @Test("The row begins with the colours it's given, and says the reader's names for them")
    func theRowTakesTheReadersColours() throws {
        let names = HighlightColorNames().naming(.blue, "Policy").naming(.teal, String(repeating: "long name ", count: 8))
        let group = SelectionEditMenu.menu(hasDocumentOffsets: true, colors: .init(used: [.blue, .gray], names: names)) { _ in }
        #expect(group.children.map(Self.spokenName)
                == ["Highlight as Policy, blue", "Highlight Gray", "Highlight", "Excerpt", "Look Up in NARA", "Note"])
        // The list that the arrow opens leaves the dots out at an accessibility text size, so each has its name there.
        if #available(iOS 27.0, *) { #expect(group.children.prefix(2).map(\.subtitle) == ["Policy", "Gray"]) }
        let titles = try list(in: group).children.map(\.title)
        #expect(titles.count == 7 && titles[2] == "Policy" && titles[6] == "Gray")
        #expect(titles[5].hasPrefix("long name long name") && titles[5].hasSuffix("…") && titles[5].count <= 40, "\(titles[5])")
    }

    @Test("Choosing an item performs its own verb, in the row and in the list")
    func eachItemPerformsItsVerb() {
        let recorder = Recorder()
        let group = SelectionEditMenu.menu(hasDocumentOffsets: true, colors: .init(used: [.pink, .teal])) {
            recorder.verbs.append($0)
        }
        for action in actions(in: group) { action.performWithSender(nil, target: nil) }
        #expect(recorder.verbs == [.highlight(.pink), .highlight(.teal)] + SelectionVerb.allInOrder)
        #expect(recorder.verbs.count == 12)
    }

    @Test("The Mac bar has one name per verb, and says a colour as the reader calls it; Look Up says NARA")
    func verbNames() {
        #expect(SelectionVerb.allInOrder.map(\.title)
                == ["Highlight Yellow", "Highlight Green", "Highlight Blue", "Highlight Pink", "Highlight Purple", "Highlight Teal",
                    "Highlight Gray", "Excerpt", "Look Up in NARA", "Note"])
        #expect(SelectionVerb.lookUpInNARA.title == "Look Up in NARA")
        #expect(SelectionVerb.allInOrder.filter(\.needsDocumentOffsets).count == 8)
        // A dot's help is the name; VoiceOver, which has only a dot to go by, says the colour with it.
        let names = HighlightColorNames().naming(.blue, "Policy")
        #expect(SelectionVerb.highlight(.blue).title(calling: names) == "Highlight as Policy")
        #expect(SelectionVerb.highlight(.blue).spokenTitle(calling: names) == "Highlight as Policy, blue")
        #expect(SelectionVerb.highlight(.pink).title(calling: names) == "Highlight Pink"
                && SelectionVerb.highlight(.pink).spokenTitle(calling: names) == "Highlight Pink")
        #expect(SelectionVerb.note.title(calling: names) == "Note" && SelectionVerb.note.spokenTitle(calling: names) == "Note")
    }

    @Test("The coordinator keeps the selection the page reported last, and forgets it on a clear")
    func coordinatorTracksTheLiveSelection() {
        let coordinator = _FRUSWebViewCoordinator()
        let recorder = Recorder()
        coordinator.onSelectionChanged = { _ in recorder.changed += 1 }
        coordinator.onSelectionCleared = { recorder.cleared += 1 }
        #expect(coordinator.liveSelection == nil)

        coordinator.receive(.selection(Self.bodySelection))
        #expect(coordinator.liveSelection == Self.bodySelection)
        coordinator.receive(.selection(Self.footnoteSelection))
        #expect(coordinator.liveSelection == Self.footnoteSelection)
        coordinator.receive(.cleared)
        #expect(coordinator.liveSelection == nil)
        // The view's callbacks still hear every report.
        #expect(recorder.changed == 2)
        #expect(recorder.cleared == 1)

        coordinator.receive(.selection(Self.bodySelection))
        coordinator.forgetSelection()
        #expect(coordinator.liveSelection == nil)
    }

    /// A web view wired to a coordinator, as `makeUIView` builds it.
    private func webView(reporting selection: SelectionPayload?,
                         recorder: Recorder?) -> (_FRUSEditMenuWebView, _FRUSWebViewCoordinator) {
        let coordinator = _FRUSWebViewCoordinator()
        let webView = _FRUSEditMenuWebView(frame: .zero, configuration: WKWebViewConfiguration())
        webView.selectionReports = coordinator
        if let recorder {
            webView.onSelectionVerb = { recorder.verbs.append($0) }
        }
        if let selection {
            coordinator.receive(.selection(selection))
        }
        return (webView, coordinator)
    }

    @Test("The web view adds the colours and every other verb for a selection in the document body")
    func webViewGroupForABodySelection() throws {
        let recorder = Recorder()
        let (webView, coordinator) = webView(reporting: Self.bodySelection, recorder: recorder)
        let group = try #require(webView.selectionGroup())
        #expect(group.children.map(Self.spokenName) == Self.spokenNames)
        let lookUp = try #require(actions(in: group).first { $0.title == "Look Up in NARA" })
        lookUp.performWithSender(nil, target: nil)
        #expect(recorder.verbs == [.lookUpInNARA])
        withExtendedLifetime(coordinator) {}
    }

    /// The reader highlights in teal, and the next selection's menu begins with teal: the colours are asked for as each menu
    /// is built, and not when the page was drawn. A footnote's menu, which has none, asks for none.
    @Test("The web view asks which colours the menu begins with each time it builds one")
    func theColoursAreAskedForAsTheMenuOpens() throws {
        let (webView, coordinator) = webView(reporting: Self.bodySelection, recorder: Recorder())
        /// The colours used last, and how often the web view has asked for them.
        @MainActor final class Used { var colors: [DocumentHighlight.Color] = [.yellow, .green], asked = 0 }
        let used = Used()
        webView.selectionColors = { used.asked += 1; return .init(used: used.colors) }
        #expect(try #require(webView.selectionGroup()).children.prefix(2).map(Self.spokenName) == ["Highlight Yellow", "Highlight Green"])
        used.colors = [.yellow, .teal]
        #expect(try #require(webView.selectionGroup()).children.prefix(2).map(Self.spokenName) == ["Highlight Yellow", "Highlight Teal"])
        coordinator.receive(.selection(Self.footnoteSelection))
        #expect(webView.selectionGroup() != nil && used.asked == 2)
        withExtendedLifetime(coordinator) {}
    }

    @Test("The web view adds only Look Up in NARA and Note for a footnote selection")
    func webViewGroupForAFootnoteSelection() throws {
        let (webView, coordinator) = webView(reporting: Self.footnoteSelection, recorder: Recorder())
        let group = try #require(webView.selectionGroup())
        #expect(group.children.map(Self.spokenName) == ["Look Up in NARA", "Note"])
        withExtendedLifetime(coordinator) {}
    }

    @Test("The web view adds nothing before the page has reported a selection")
    func webViewGroupWithNoReportedSelection() {
        let (webView, coordinator) = webView(reporting: nil, recorder: Recorder())
        #expect(webView.selectionGroup() == nil)
        withExtendedLifetime(coordinator) {}
    }

    @Test("The web view adds nothing after the page reports a clear")
    func webViewGroupAfterAClear() {
        let (webView, coordinator) = webView(reporting: Self.bodySelection, recorder: Recorder())
        coordinator.receive(.cleared)
        #expect(webView.selectionGroup() == nil)
        // Held to here, as in the tests beside it: the web view holds the coordinator weakly, and a
        // coordinator released early would make the group nil whether or not the clear was recorded.
        withExtendedLifetime(coordinator) {}
    }

    /// A one-paragraph document to select a word in, through the real selection bridge.
    private static let pageFixture = """
    <div type="document" xml:id="d1"><p>Synthetic text for the edit menu.</p></div>
    """

    @Test("Choosing an item performs its verb and clears the page's selection, which the page reports")
    func choosingAnItemClearsTheSelection() async throws {
        let model = try await ListShapeFixtures.renderModel(Self.pageFixture)
        let harness = OffsetEngineTestHarness()
        try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light))
        let recorder = Recorder()
        harness.webView.onSelectionVerb = { recorder.verbs.append($0) }

        let reported = try await harness.selectionPayload {
            _ = try await harness.evaluateString("""
                (() => {
                  const walker = document.createTreeWalker(
                    document.querySelector('.frus-document'), NodeFilter.SHOW_TEXT);
                  let t = walker.nextNode();
                  while (t && !t.nodeValue.includes('Synthetic')) t = walker.nextNode();
                  if (!t) return 'no text';
                  const at = t.nodeValue.indexOf('Synthetic');
                  getSelection().removeAllRanges();
                  getSelection().setBaseAndExtent(t, at, t, at + 9);
                  return getSelection().toString();
                })()
                """)
        }
        let selection = try #require(reported, "the selection bridge posted nothing")
        #expect(selection.hasOffsets && selection.text == "Synthetic",
                "start \(selection.start), end \(selection.end), \"\(selection.text)\"")
        #expect(harness.coordinator.liveSelection == selection)

        let group = try #require(harness.webView.selectionGroup())
        let yellow = try #require(actions(in: group).first { Self.spokenName($0) == "Highlight Yellow" })
        let cleared = try await harness.selectionCleared {
            yellow.performWithSender(nil, target: nil)
        }
        #expect(recorder.verbs == [.highlight(.yellow)])
        #expect(cleared, "choosing Highlight Yellow reported no clear: the page kept its selection")
        #expect(harness.coordinator.liveSelection == nil)
        let collapsed = try await harness.evaluateString("String(getSelection().isCollapsed)")
        #expect(collapsed == "true", "the page still holds a selection after Highlight Yellow")
    }

    @Test("The web view adds nothing for a reported selection with no text")
    func webViewGroupForAnEmptySelection() {
        let (webView, coordinator) = webView(
            reporting: SelectionPayload(start: 3, end: 12, text: ""), recorder: Recorder())
        #expect(webView.selectionGroup() == nil)
        withExtendedLifetime(coordinator) {}
    }

    @Test("The web view adds nothing when no handler is attached")
    func webViewGroupWithNoHandler() {
        let (webView, coordinator) = webView(reporting: Self.bodySelection, recorder: nil)
        #expect(webView.selectionGroup() == nil)
        withExtendedLifetime(coordinator) {}
    }
}

// MARK: - SelectionBarRetirementTests (#1540)

/// The iPhone and iPad reader mounts no floating selection bar, and routes the selection's verbs
/// through the edit menu instead (#1540).
///
/// A source read, because the bar's absence has no runtime value a unit test can observe. The
/// runtime guard is the UI suite `SelectionEditMenuTests`, which fails on iPhone and iPad when a
/// button named like one of the bar's is on screen beside the edit menu. This pins the two calls
/// the fix turns on, so a bar mounted again fails here with its site named.
struct SelectionBarRetirementTests {

    /// `DocumentView.swift`, the iPhone and iPad reader.
    private static func readerSource() throws -> String {
        let url = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/DocumentView/DocumentView.swift")
        return try String(contentsOf: url, encoding: .utf8)
    }

    /// The 1-based lines of `source` holding `needle`.
    private static func lines(of needle: String, in source: String) -> [Int] {
        source.components(separatedBy: "\n").enumerated()
            .filter { $0.element.contains(needle) }.map { $0.offset + 1 }
    }

    @Test("The iOS reader mounts no FloatingSelectionBar and wires the edit menu's verbs")
    func readerUsesTheEditMenu() throws {
        let source = try Self.readerSource()
        #expect(source.count > 50_000, "read too little of DocumentView.swift to judge it")
        let barSites = Self.lines(of: "FloatingSelectionBar(", in: source)
            + Self.lines(of: "FloatingSelectionBarPositioner(", in: source)
        #expect(barSites.isEmpty, "DocumentView.swift mounts the retired bar at lines \(barSites)")
        let menuSites = Self.lines(of: ".onSelectionVerb(colors:", in: source)
        #expect(menuSites.count == 1,
                "DocumentView.swift should hand the edit menu's verbs to the reader once; found \(menuSites)")
    }
}

// MARK: - TextNodeEndSelectionTests (#1540 review round 1)

/// A selection endpoint just past a text node's last character maps to the offset after that
/// character, not to −1 (#1540 review round 1).
///
/// The offset engine holds one `charToNode` entry per character, so an endpoint at
/// `(textNode, textNode.length)` — where a drag that ends a paragraph, or ends just before a
/// footnote marker or a name, puts its end — had no entry, and the whole selection took the
/// footnote branch: on iPhone and iPad the edit menu left out the colours and Excerpt, and the
/// Mac's bar drew them dimmed. `buildRanges` in `kHighlightsJS` ends a highlight's range at
/// exactly that endpoint, so the reverse mapping now accepts what the forward one produces.
///
/// The endpoints are placed directly, as `ListLabelSelectionTests`' scope tests place theirs, and
/// the payload read is the one the production bridge posts.
@Suite("A selection ending at a text node's end keeps its offsets (#1540)")
@MainActor
struct TextNodeEndSelectionTests {

    /// A paragraph whose first text node ends at a footnote marker, the text after the marker, a
    /// second paragraph, and a footnote shorter than the body's first text node, so that a rule
    /// matching a character by its position alone would find one in the body.
    private static let fixture = """
    <div type="document" xml:id="d1">
      <p>Body text with a note.<note n="1" xml:id="d1fn1"><p>Lot 61 D 233.</p></note> More body text.</p>
      <p>A second paragraph.</p>
    </div>
    """

    /// Loads the fixture and returns the harness plus the Swift flat text its offsets index.
    private func loaded() async throws -> (OffsetEngineTestHarness, String) {
        let model = try await ListShapeFixtures.renderModel(Self.fixture)
        let harness = OffsetEngineTestHarness()
        try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light))
        return (harness, buildFlatText(from: model))
    }

    /// The UTF-16 offset of `needle` in `flat`.
    private func offset(of needle: String, in flat: String) throws -> Int {
        let range = try #require(flat.range(of: needle), "\"\(needle)\" is not in the flat text")
        return flat.utf16.distance(from: flat.utf16.startIndex, to: range.lowerBound)
    }

    /// A JS expression: the first text node under `root` holding `needle`, outside any `data-skip`
    /// element (so the body's text, not a footnote popover's).
    private func textNode(_ needle: String,
                          under root: String = "document.querySelector('.frus-document')") -> String {
        """
        (() => {
          const walker = document.createTreeWalker(\(root), NodeFilter.SHOW_TEXT, { acceptNode: t =>
            t.parentElement.closest('[data-skip="1"]') ? NodeFilter.FILTER_REJECT : NodeFilter.FILTER_ACCEPT });
          let t = walker.nextNode();
          while (t && !t.nodeValue.includes('\(needle)')) t = walker.nextNode();
          return t;
        })()
        """
    }

    /// Selects from `startOffset` in the text node `start` to `endOffset` in `end`, and returns the
    /// payload the bridge posts. The offsets are JS expressions, so `a.length` and `b.length` name
    /// the ends of the start and end nodes.
    private func select(_ harness: OffsetEngineTestHarness,
                        from start: String, _ startOffset: String,
                        to end: String, _ endOffset: String) async throws -> SelectionPayload? {
        try await harness.selectionPayload {
            let result = try await harness.evaluateString("""
                (() => {
                  const a = \(start);
                  const b = \(end);
                  if (!a || !b) return 'an endpoint text node is not on the page';
                  getSelection().removeAllRanges();
                  getSelection().setBaseAndExtent(a, \(startOffset), b, \(endOffset));
                  return 'ok';
                })()
                """)
            #expect(result == "ok", "\(result ?? "the script returned nothing")")
        }
    }

    @Test("A selection ending just before a footnote marker, at its text node's end, keeps its offsets")
    func endAtATextNodesEndBeforeAMarker() async throws {
        let (harness, flat) = try await loaded()
        let node = textNode("Body text")
        let payload = try await select(harness, from: node, "5", to: node, "b.length")
        let selection = try #require(payload, "the selection bridge posted nothing")
        #expect(selection.hasOffsets,
                "start \(selection.start), end \(selection.end) for \"\(selection.text)\": took the footnote branch")
        let base = try offset(of: "Body text with a note.", in: flat)
        #expect(selection.start == base + 5)
        #expect(selection.end == base + 22)
        #expect(selection.text == "text with a note.")
    }

    @Test("A selection ending at the end of a paragraph keeps its offsets")
    func endAtTheEndOfAParagraph() async throws {
        let (harness, flat) = try await loaded()
        let node = textNode("A second")
        let payload = try await select(harness, from: node, "2", to: node, "b.length")
        let selection = try #require(payload, "the selection bridge posted nothing")
        #expect(selection.hasOffsets,
                "start \(selection.start), end \(selection.end) for \"\(selection.text)\": took the footnote branch")
        let base = try offset(of: "A second paragraph.", in: flat)
        #expect(selection.start == base + 2)
        #expect(selection.end == base + 19)
    }

    @Test("A selection starting at a text node's end starts at the next character in the flat text")
    func startAtATextNodesEnd() async throws {
        let (harness, flat) = try await loaded()
        let payload = try await select(harness, from: textNode("Body text"), "a.length",
                                       to: textNode("More body"), "5")
        let selection = try #require(payload, "the selection bridge posted nothing")
        #expect(selection.hasOffsets,
                "start \(selection.start), end \(selection.end) for \"\(selection.text)\": took the footnote branch")
        let next = try offset(of: " More body text.", in: flat)
        #expect(selection.start == next, "the marker between adds nothing to the flat text")
        #expect(selection.end == next + 5)
    }

    /// Nothing in the Footnotes list is in the offset map, so the end of one of its text nodes must
    /// stay unmapped: a rule that matched the character before it by position, or moved it to the
    /// next mapped character, would turn a drag into a footnote into a highlight of the body.
    @Test("A selection ending at the end of a footnote's text is still a footnote selection")
    func endAtTheEndOfAFootnoteStaysAFootnoteSelection() async throws {
        let (harness, _) = try await loaded()
        let payload = try await select(
            harness, from: textNode("Body text"), "5",
            to: textNode("Lot 61", under: "document.querySelector('.footnotes-section')"), "b.length")
        let selection = try #require(payload, "the selection bridge posted nothing")
        #expect(!selection.hasOffsets,
                "a footnote endpoint must stay unmapped: start \(selection.start), end \(selection.end)")
    }
}

// MARK: - FootnoteMarkSelectionTests (#2132)

/// A selection that starts or ends on a footnote mark in the document's text keeps its offsets, and
/// with them Highlight and Excerpt (#2132, row L85 of the plan of record from 2026-11-25).
///
/// A mark prints none of the flat text: it is drawn as `<button class="fn-marker" data-skip="1">`, so
/// an endpoint inside it had no offset of its own, and `kSelectionJS` posted the selection as one
/// inside a footnote. On the iPhone and the iPad the edit menu then kept Look Up in NARA and Note
/// alone, and the Mac's selection bar dimmed the colours and Excerpt. R9b found it on an iPad in
/// `frus1946v06` d470, selecting the second paragraph to its end with note 34's mark; the same
/// selection stopped at "Jan 20),", before the mark, offered all seven verbs, by #1540's rule for an
/// end at a text node's end (`TextNodeEndSelectionTests`).
///
/// An endpoint on a mark in the document's text maps to where the mark stands: after the text before
/// it, where an end just before it maps, and before the text after it, where a start just after it
/// maps. The mark adds nothing to the flat text, so the two are one offset, and a highlight made this
/// way holds the words up to the mark and not its number. A mark's popover and the Footnotes list
/// stay outside the map, as #1371 left them.
///
/// The fixture is d470's first three paragraphs as the volume prints them, with note 34's page link
/// kept as its text. The drags hit-test the page as `ListLabelSelectionTests`' do; the placed
/// selections put an end at each position in or on a mark that a range can name.
///
/// Version history:
///   1.0 — L85 (#2132): initial implementation
@Suite("A selection that takes in a footnote mark keeps Highlight and Excerpt (#2132)")
@MainActor
struct FootnoteMarkSelectionTests {

    /// `frus1946v06` d470's first three paragraphs: note 32's mark inside a sentence, after
    /// "Benton.", two marks numbered 33, and note 34's mark, the last thing in the second paragraph.
    private static let fixture = """
    <div type="document" xml:id="d470">
      <p>351. Confidential for Benton.<note n="32" xml:id="d470fn1">William Benton, Assistant Secretary of State for Public Affairs.</note> Questions re broadcasting to USSR raised in <gloss target="#t_Dept1">Dept</gloss>’s 199, Feb 1.<note n="33" xml:id="d470fn2">Not printed.</note> Embassy’s 315, Feb 1<note n="33" xml:id="d470fn3">Not printed.</note> which crossed <gloss target="#t_Dept1">Dept</gloss>’s 199 made recommendations on programming. If you wish further details please let us know.</p>
      <p>Only evidence we can advance that risks of repercussions to Russian language broadcast would not be great is fact that before war German radio broadcasted to USSR without encountering Soviet interference. An American correspondent who has lived long in USSR and is intimately acquainted with Russians expresses view that Soviet authorities would not directly manifest objections to American broadcasts in Russian provided programs did not include irresponsible criticism of Soviet Govt, policies or personalities. He said that straight news statements by US Govt and moderate press comment would cause no serious repercussions. We are inclined to agree with this estimate and would add that for reasons of domestic prestige Govt would hesitate to admit concern over effects of moderate and reasonable American broadcasts. (See also paragraphs 8 and 10 of Embassy’s 120[<hi rend="italic">187</hi>], Jan 20),<note n="34" xml:id="d470fn4">See the seventh and ninth paragraph of this telegram as printed, p. 676.</note></p>
      <p>In this connection, it should be borne in mind that while USSR has no hesitation in attacking views of private enterprises and individuals in USA, (Hearst, Scripps Howard, Kent Cooper, Constantino Brown, Hanson Baldwin) it would probably be less quick to criticize a Govt undertaking.</p>
    </div>
    """

    /// What a drag's two carets hit, so a failure names it.
    private struct Carets: Decodable {
        /// Why the script could not run the drag, when it could not.
        let error: String?
        /// Where the start caret landed: its container, the element holding it, and the offset.
        let start: String?
        /// Where the end caret landed, described the same way.
        let end: String?
    }

    /// Loads the fixture and returns the harness, the Swift flat text its offsets index, and the
    /// model a highlight's words are taken from (`flatTextExcerpt(from:start:end:)`).
    private func loaded() async throws -> (OffsetEngineTestHarness, String, FRUSDocumentRenderModel) {
        let model = try await ListShapeFixtures.renderModel(Self.fixture)
        let harness = OffsetEngineTestHarness()
        try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light))
        return (harness, buildFlatText(from: model), model)
    }

    /// The UTF-16 offset of `needle` in `flat`.
    private func offset(of needle: String, in flat: String) throws -> Int {
        let range = try #require(flat.range(of: needle), "\"\(needle)\" is not in the flat text")
        return flat.utf16.distance(from: flat.utf16.startIndex, to: range.lowerBound)
    }

    /// The offset where note 34's mark stands: just after "Jan 20),", the second paragraph's last
    /// words, which is where the third paragraph begins, since the mark adds nothing.
    private func whereMarkThirtyFourStands(in flat: String) throws -> Int {
        let stands = try offset(of: "Jan 20),", in: flat) + "Jan 20),".utf16.count
        #expect(stands == (try offset(of: "In this connection", in: flat)),
                "note 34's mark must add nothing to the flat text")
        return stands
    }

    /// A JS expression: the mark numbered `number` in the document's text (the first, for 33).
    private func mark(_ number: String) -> String {
        "Array.from(document.querySelectorAll('.frus-document button.fn-marker')).find(b => b.textContent.trim() === '\(number)')"
    }

    /// A JS expression: the first text node in the document's text holding `needle`, outside any
    /// `data-skip` element.
    private func text(_ needle: String) -> String {
        """
        (() => {
          const walker = document.createTreeWalker(document.querySelector('.frus-document'), NodeFilter.SHOW_TEXT,
            { acceptNode: t => t.parentElement.closest('[data-skip="1"]') ? NodeFilter.FILTER_REJECT : NodeFilter.FILTER_ACCEPT });
          let t = walker.nextNode();
          while (t && !t.nodeValue.includes('\(needle)')) t = walker.nextNode();
          return t;
        })()
        """
    }

    /// A JS expression: the point over the left half of character `n` of `needle`, where a caret
    /// lands before that character.
    private func point(in needle: String, at n: Int) -> String {
        """
        (() => {
          const t = \(text(needle));
          if (!t) return null;
          const at = t.nodeValue.indexOf('\(needle)') + \(n);
          const r = document.createRange(); r.setStart(t, at); r.setEnd(t, at + 1);
          const b = r.getBoundingClientRect();
          return { x: b.left + 0.5, y: b.top + b.height / 2 };
        })()
        """
    }

    /// A JS expression: a point on mark `number`'s drawn number, at its centre or just inside its
    /// right edge.
    private func point(onMark number: String, rightEdge: Bool = false) -> String {
        """
        (() => {
          const m = \(mark(number));
          if (!m) return null;
          const r = document.createRange(); r.selectNodeContents(m);
          const b = r.getBoundingClientRect();
          return { x: \(rightEdge ? "b.right - 1" : "b.left + b.width / 2"), y: b.top + b.height / 2 };
        })()
        """
    }

    /// A JS expression: a point past the end of the line that ends with `needle`, at the height of
    /// its last character, where a handle dragged to a paragraph's end is let go.
    private func point(pastTheLineEnding needle: String) -> String {
        """
        (() => {
          const t = \(text(needle));
          if (!t) return null;
          const at = t.nodeValue.indexOf('\(needle)') + \(needle.utf16.count) - 1;
          const r = document.createRange(); r.setStart(t, at); r.setEnd(t, at + 1);
          const b = r.getBoundingClientRect();
          return { x: document.documentElement.clientWidth - 4, y: b.top + b.height / 2 };
        })()
        """
    }

    /// Drags between two points as a pointer or a selection handle does: each is hit-tested with
    /// `document.caretRangeFromPoint`, the selection is set between the two carets, and the payload
    /// the bridge posts is returned with what the carets hit. `scrollTo` is brought to the middle of
    /// the viewport first, since only what is on screen can be hit-tested.
    private func drag(_ harness: OffsetEngineTestHarness, scrollTo: String,
                      from: String, to: String) async throws -> (Carets, SelectionPayload?) {
        var carets: Carets?
        let payload = try await harness.selectionPayload {
            let raw = try await harness.evaluateString("""
                (() => {
                  const target = \(scrollTo);
                  if (!target) return JSON.stringify({ error: 'the element to drag over is not on the page' });
                  target.scrollIntoView({ block: 'center' });
                  const from = \(from);
                  const to = \(to);
                  if (!from || !to) return JSON.stringify({ error: 'a drag endpoint could not be placed' });
                  const a = document.caretRangeFromPoint(from.x, from.y);
                  const b = document.caretRangeFromPoint(to.x, to.y);
                  if (!a || !b) return JSON.stringify({ error: 'caretRangeFromPoint returned no caret' });
                  const describe = (c) => {
                    const n = c.startContainer;
                    const el = n.nodeType === Node.ELEMENT_NODE ? n : n.parentElement;
                    const what = n.nodeType === Node.TEXT_NODE ? '#text "' + n.nodeValue.slice(0, 16) + '"' : n.nodeName;
                    return what + ' in ' + el.tagName.toLowerCase() + (el.className ? '.' + el.className : '') + ' @' + c.startOffset;
                  };
                  getSelection().removeAllRanges();
                  getSelection().setBaseAndExtent(a.startContainer, a.startOffset, b.startContainer, b.startOffset);
                  return JSON.stringify({ error: null, start: describe(a), end: describe(b) });
                })()
                """)
            carets = try JSONDecoder().decode(Carets.self, from: Data((raw ?? "{\"error\":\"no result\"}").utf8))
        }
        return (try #require(carets), payload)
    }

    /// Selects from `startOffset` in the node `start` names to `endOffset` in the node `end` names,
    /// placed directly rather than hit-tested, and returns the payload the bridge posts. The offsets
    /// are JS expressions, in which `a` and `b` are the two nodes. `prepare` runs first.
    private func select(_ harness: OffsetEngineTestHarness, prepare: String = "",
                        from start: String, _ startOffset: String,
                        to end: String, _ endOffset: String) async throws -> SelectionPayload? {
        try await harness.selectionPayload {
            let result = try await harness.evaluateString("""
                (() => {
                  \(prepare);
                  const a = \(start);
                  const b = \(end);
                  if (!a || !b) return 'an endpoint node is not on the page';
                  getSelection().removeAllRanges();
                  getSelection().setBaseAndExtent(a, \(startOffset), b, \(endOffset));
                  return 'ok';
                })()
                """)
            #expect(result == "ok", "\(result ?? "the script returned nothing")")
        }
    }

    /// What each item of the edit menu's group is called aloud.
    private func spokenNames(_ group: UIMenu) -> [String] { group.children.map(SelectionEditMenuItemTests.spokenName) }

    /// R9b's selection: from a point in the second paragraph's last sentence to note 34's mark, drawn
    /// as the paragraph's last thing. The end is let go on the mark's centre, just inside its right
    /// edge, and past the end of its line, where a handle dragged to a paragraph's end comes to rest.
    /// Each drag starts one character further on, so a payload left over from the one before cannot
    /// pass for its own. Measured before the fix, on the iPhone 17 under iOS 27.0, WebKit put the
    /// three ends inside the mark's number after its first digit, after its second, and on the mark
    /// itself after its number (`BUTTON … @1`): each mapped to −1, and the edit menu offered Look Up
    /// in NARA and Note alone.
    @Test("R9b's selection to the end of d470's second paragraph, with note 34's mark, keeps its offsets and the edit menu's colours and verbs")
    func aSelectionEndingOnMarkThirtyFourKeepsItsOffsets() async throws {
        let (harness, flat, model) = try await loaded()
        harness.webView.onSelectionVerb = { _ in }
        let stands = try whereMarkThirtyFourStands(in: flat)
        let sentence = try offset(of: "(See also", in: flat)
        let everyItem = SelectionEditMenuItemTests.spokenNames
        let ends: [(name: String, point: String)] = [
            ("the mark's centre", point(onMark: "34")),
            ("just inside the mark's right edge", point(onMark: "34", rightEdge: true)),
            ("past the end of the mark's line", point(pastTheLineEnding: "Jan 20),")),
        ]
        for (step, end) in ends.enumerated() {
            let (carets, payload) = try await drag(
                harness, scrollTo: mark("34"), from: point(in: "(See also", at: 5 + step), to: end.point)
            #expect(carets.error == nil, "\(end.name): \(carets.error ?? "")")
            let selection = try #require(payload, "\(end.name): the selection bridge posted nothing")
            #expect(selection.hasOffsets,
                    "\(end.name): the bridge posted start \(selection.start), end \(selection.end) for \"\(selection.text)\"; carets \(carets.start ?? "?") → \(carets.end ?? "?")")
            #expect(selection.start == sentence + 5 + step, "\(end.name): carets \(carets.start ?? "?") → \(carets.end ?? "?")")
            #expect(selection.end == stands,
                    "\(end.name): the selection must end where note 34's mark stands; carets \(carets.start ?? "?") → \(carets.end ?? "?")")
            if step == 0 {
                // The iPhone's and the iPad's edit menu, as the web view builds it for this selection.
                let group = try #require(harness.webView.selectionGroup(), "the web view added no items")
                #expect(spokenNames(group) == everyItem,
                        "the edit menu offered \(spokenNames(group)), not the colours and Excerpt beside Look Up in NARA and Note")
                if selection.hasOffsets {
                    // What `createHighlight` and an Excerpt store: the words up to the mark, not its number.
                    #expect(flatTextExcerpt(from: model, start: selection.start, end: selection.end)
                            == "also paragraphs 8 and 10 of Embassy’s 120[187], Jan 20),")
                }
            }
        }
    }

    /// An end placed at each position in or on a mark that a range can name: the start and the end of
    /// its number's text, and the mark itself before and after that text. Each maps where the mark
    /// stands. Each selection starts one character further on, as the drags above do.
    @Test("An end placed in or on a mark, at each position a range can name, maps where the mark stands")
    func anEndInOrOnAMarkMapsWhereItStands() async throws {
        let (harness, flat, _) = try await loaded()
        let stands = try whereMarkThirtyFourStands(in: flat)
        let sentence = try offset(of: "(See also", in: flat)
        let ends: [(name: String, node: String, offset: String)] = [
            ("the start of the mark's number", "\(mark("34")).firstChild", "0"),
            ("the end of the mark's number", "\(mark("34")).firstChild", "b.length"),
            ("the mark, before its number", mark("34"), "0"),
            ("the mark, after its number", mark("34"), "b.childNodes.length"),
        ]
        for (step, end) in ends.enumerated() {
            let payload = try await select(harness, from: text("(See also"), "a.nodeValue.indexOf('(See also') + \(1 + step)",
                                           to: end.node, end.offset)
            let selection = try #require(payload, "\(end.name): the selection bridge posted nothing")
            #expect(selection.hasOffsets,
                    "\(end.name): start \(selection.start), end \(selection.end) for \"\(selection.text)\": took the footnote branch")
            #expect(selection.start == sentence + 1 + step, "\(end.name)")
            #expect(selection.end == stands, "\(end.name): the selection must end where the mark stands")
        }
    }

    /// Note 32's mark stands inside the first paragraph's text, after "Benton.", so a selection that
    /// starts on it starts at the first character after it: the space before "Questions". Dragged
    /// from the mark's centre, and placed at the start of its number.
    @Test("A selection that starts on a mark inside a sentence starts at the first character after it")
    func aSelectionStartingOnAMarkStartsAfterIt() async throws {
        let (harness, flat, _) = try await loaded()
        let after = try offset(of: " Questions re", in: flat)
        #expect(after == (try offset(of: "Benton.", in: flat)) + "Benton.".utf16.count,
                "note 32's mark must add nothing to the flat text")

        let (carets, dragged) = try await drag(
            harness, scrollTo: mark("32"), from: point(onMark: "32"), to: point(in: " Questions re", at: 13))
        #expect(carets.error == nil, "\(carets.error ?? "")")
        let selection = try #require(dragged, "the selection bridge posted nothing")
        #expect(selection.hasOffsets,
                "the bridge posted start \(selection.start), end \(selection.end) for \"\(selection.text)\"; carets \(carets.start ?? "?") → \(carets.end ?? "?")")
        #expect(selection.start == after, "carets \(carets.start ?? "?") → \(carets.end ?? "?")")
        #expect(selection.end == after + 13)

        let placedPayload = try await select(
            harness, from: "\(mark("32")).firstChild", "0", to: text(" Questions re"), "12")
        let placed = try #require(placedPayload, "the selection bridge posted nothing")
        #expect(placed.hasOffsets, "start \(placed.start), end \(placed.end) for \"\(placed.text)\": took the footnote branch")
        #expect(placed.start == after)
        #expect(placed.end == after + 12)
    }

    /// A selection of a mark's number alone holds none of the document's text: both ends map where the
    /// mark stands, so it is empty, and it is posted as the footnote branch posts one, its number for
    /// Look Up in NARA and Note. This was so before #2132, when both ends mapped to −1.
    @Test("A selection of a mark's number alone is still no highlight")
    func aMarkAloneIsStillNoHighlight() async throws {
        let (harness, _, _) = try await loaded()
        let payload = try await select(harness, from: "\(mark("34")).firstChild", "0",
                                       to: "\(mark("34")).firstChild", "b.length")
        let selection = try #require(payload, "the selection bridge posted nothing")
        #expect(!selection.hasOffsets, "start \(selection.start), end \(selection.end): an empty selection is no highlight")
        #expect(selection.text == "34")
    }

    /// A drag from the text into the popover of the mark it passes ends inside the note's own text,
    /// which the offset engine does not map: it stays a footnote selection, as before.
    @Test("A selection ending inside a mark's open popover is still a footnote selection")
    func aSelectionIntoAMarksPopoverIsStillAFootnoteSelection() async throws {
        let (harness, _, _) = try await loaded()
        let popover = "document.getElementById(\(mark("34")).getAttribute('popovertarget'))"
        let payload = try await select(
            harness, prepare: "\(popover).showPopover()",
            from: text("(See also"), "a.nodeValue.indexOf('(See also') + 5",
            to: "document.createTreeWalker(\(popover), NodeFilter.SHOW_TEXT).nextNode()", "3")
        let selection = try #require(payload, "the selection bridge posted nothing")
        #expect(!selection.hasOffsets, "a popover endpoint must stay unmapped: start \(selection.start), end \(selection.end)")
    }

    /// The Footnotes list prints each note's number beside it, outside `.frus-document`; an end on
    /// note 34's number there stays unmapped, as the list's text does.
    @Test("A selection ending on a note's number in the Footnotes list is still a footnote selection")
    func aSelectionEndingOnTheFootnotesListsNumberIsStillAFootnoteSelection() async throws {
        let (harness, _, _) = try await loaded()
        let number = """
            document.createTreeWalker(Array.from(document.querySelectorAll('.footnotes-section li.fn-list-item'))
              .find(li => li.textContent.includes('seventh and ninth')).querySelector('.fn-list-label'), NodeFilter.SHOW_TEXT).nextNode()
            """
        let payload = try await select(harness, from: text("(See also"), "a.nodeValue.indexOf('(See also') + 5",
                                       to: number, "1")
        let selection = try #require(payload, "the selection bridge posted nothing")
        #expect(!selection.hasOffsets, "a Footnotes-list endpoint must stay unmapped: start \(selection.start), end \(selection.end)")
    }
}

// MARK: - DeadLinkMarkSelectionTests (#2370)

/// A selection that starts or ends on the † after a dead cross-reference keeps its offsets, and with them Highlight and
/// Excerpt (L197, #2370).
///
/// The reader draws † after a link whose target the series' files don't have. It prints none of the flat text
/// (`<span class="cross-ref-broken-mark" data-skip="1">`), so an end on it had no offset, and `kSelectionJS` took the whole
/// selection for one in a footnote: the edit menu kept Look Up in NARA and Note alone. An end on the † now stands after the
/// link's own words, as an end on a footnote's mark stands after the text before it (`FootnoteMarkSelectionTests`).
///
/// The bundled list has 300 dead links. Five stand in a document's own text, in three documents, and 266 in the indexes of
/// nineteen volumes; three of those have a target that is no address at all, and get no †. The other 29 are in footnotes,
/// where a selection is a footnote's whatever it ends on, so a † there gives no offset still.
///
/// The fixtures are the volumes' own markup, converted for their volume with the app's own list, so that the † is drawn by
/// the reader's rule and not by the test.
///
/// Version history:
///   1.0 — L197 (#2370): initial implementation
@Suite("A selection that takes in a dead link's dagger keeps Highlight and Excerpt (#2370)")
@MainActor
struct DeadLinkMarkSelectionTests {

    /// `frus1904` d284, Hay to Tower, without its last paragraphs: the first of its two references is dead.
    private static let letter = """
    <div type="document" xml:id="d284" n="284">
      <head><hi rend="italic">Mr. <persName type="from">Hay</persName> to Mr. <persName type="to">Tower</persName>.</hi></head>
      <p><hi rend="smallcaps">Sir</hi>: The Department has received your No. 358, of May 13, relative to the rejection by your embassy of the application for a passport of Robert Allen Böker.</p>
      <p>The Department has ruled: “If born after the father has in any way expatriated himself, the children born abroad are to all intents and purposes aliens, and not entitled to protection from the United States” (<ref target="frus1873p2v3#pg_1191">For. Rel. 1873, pt. 2, p. 1191</ref>); and again: “If the father has, at the time of the birth of a son, abandoned his citizenship in the United States, the son can make no claim to such citizenship.” (<ref target="frus1885#pg_396">For. Rel. 1885, p, 396</ref>.) See Van Dyne on Citizenship, page 34.</p>
    </div>
    """

    /// Two entries of the index of `frus1961-63v10`, the volume with the most dead links: 99, each a *See* to an entry
    /// that its file doesn't mark.
    private static let index = """
    <div type="document" xml:id="index">
      <list>
        <item>Alianza para el progreso. <hi rend="italic">See</hi> <ref target="#in1">Alliance for Progress</ref>.</item>
        <item><persName>Allen, Ward P.</persName>, <ref target="#pg_1039">1039<hi rend="italic">n</hi></ref></item>
      </list>
    </div>
    """

    /// The end of a sentence of `frus1933v04` d68, whose footnote 8 cites a page that the series' files don't have.
    private static let footnote = """
    <div type="document" xml:id="d68" n="68">
      <p>and one clause of Bryan peace treaties.<note n="8" xml:id="d68fn8">See <ref target="frus1900-18Index#pg_420"><hi rend="italic">ibid.</hi>, General Index, 1900–1918, p. 420</ref>.</note></p>
    </div>
    """

    /// A page on the screen, its flat text, and the model a highlight's words are taken from.
    private struct Page {
        let harness: OffsetEngineTestHarness
        let flat: String
        let model: FRUSDocumentRenderModel

        /// The UTF-16 offset of `needle` in the flat text.
        func offset(of needle: String) throws -> Int {
            let range = try #require(flat.range(of: needle), "\"\(needle)\" is not in the flat text")
            return flat.utf16.distance(from: flat.utf16.startIndex, to: range.lowerBound)
        }
        /// The offset just after `needle`.
        func offset(after needle: String) throws -> Int { try offset(of: needle) + needle.utf16.count }
    }

    /// Converts a fixture as the reader of its volume does, with the app's list of dead links or with none.
    private func model(_ fixture: String, of volume: String, marksDeadLinks: Bool = true) async throws -> FRUSDocumentRenderModel {
        let dead = try #require(BrokenRefsIndexStore.shared, "the app's list of dead links did not load")
        return try await ListShapeFixtures.renderModel(fixture, converter: ASTToRenderNodeConverter(
            readerOf: volume, lookups: ReaderLookups(persons: [], terms: []), brokenRefs: marksDeadLinks ? dead : nil))
    }

    /// Draws a fixture on the reader's own page, and requires the † on it.
    private func page(_ fixture: String, of volume: String) async throws -> Page {
        let model = try await self.model(fixture, of: volume)
        let harness = OffsetEngineTestHarness()
        try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light))
        let marks = try await harness.evaluateString("Array.from(document.querySelectorAll('.cross-ref-broken-mark')).map(m => m.textContent).join('')")
        let daggers = try #require(marks)
        #expect(!daggers.isEmpty && daggers.allSatisfy { $0 == "\u{2020}" }, "the reader drew \(daggers) for the dead link")
        return Page(harness: harness, flat: buildFlatText(from: model), model: model)
    }

    /// Selects between two places and returns what the page tells the app. A place is a JavaScript expression for a node
    /// and an offset in it: `text(words, n)`, or one of the † `mark`'s (`inside`, `onIt` and `under` a pointer).
    private func select(_ page: Page, mark: String = ".frus-document", prepare: String = "",
                        from: String, to: String) async throws -> SelectionPayload {
        let payload = try await page.harness.selectionPayload {
            let said = try await page.harness.evaluateString("""
                (() => {
                  \(prepare);
                  const mark = document.querySelector('\(mark) .cross-ref-broken-mark');
                  if (!mark) return 'the mark is not on the page';
                  const text = (words, n) => {
                    const walker = document.createTreeWalker(document.querySelector('.frus-document'), NodeFilter.SHOW_TEXT,
                      { acceptNode: t => t.parentElement.closest('[data-skip="1"]') ? NodeFilter.FILTER_REJECT : NodeFilter.FILTER_ACCEPT });
                    let t = walker.nextNode();
                    while (t && !t.nodeValue.includes(words)) t = walker.nextNode();
                    return t && [t, t.nodeValue.indexOf(words) + n];
                  };
                  const inside = (n) => [mark.firstChild, n];
                  const onIt = (n) => [mark, n];
                  const under = (share) => {
                    mark.scrollIntoView({ block: 'center' });
                    const b = mark.getBoundingClientRect();
                    const caret = document.caretRangeFromPoint(b.left + b.width * share, b.top + b.height / 2);
                    return caret && [caret.startContainer, caret.startOffset];
                  };
                  const from = \(from), to = \(to);
                  if (!from || !to) return 'an end of the selection is not on the page';
                  getSelection().removeAllRanges();
                  getSelection().setBaseAndExtent(from[0], from[1], to[0], to[1]);
                  return 'ok';
                })()
                """)
            #expect(said == "ok", "\(said ?? "the script returned nothing")")
        }
        return try #require(payload, "the page told the app nothing of the selection")
    }

    /// The four places on a mark that a selection can name, and the two where a finger or a pointer let go of its last
    /// letter would put the end.
    private static let places = [
        ("before the † in its text", "inside(0)"), ("after the † in its text", "inside(1)"),
        ("on the mark, before its text", "onIt(0)"), ("on the mark, after its text", "onIt(mark.childNodes.length)"),
        ("under a pointer at the mark's middle", "under(0.5)"), ("under a pointer at its right edge", "under(0.95)"),
    ]

    /// Each selection starts one character further on, so that what the page said of the one before can't pass for its own.
    @Test("A selection in a document that ends on the † ends after the link's words, and keeps the edit menu's colours and verbs")
    func aSelectionEndingOnTheDagger() async throws {
        let page = try await self.page(Self.letter, of: "frus1904")
        page.harness.webView.onSelectionVerb = { _ in }
        let begins = try page.offset(of: "The Department has ruled"), stands = try page.offset(after: "p. 1191")
        #expect(stands == (try page.offset(of: "); and again")), "the † must add nothing to the flat text")
        for (step, place) in Self.places.enumerated() {
            let selection = try await select(page, from: "text('The Department has ruled', \(step))", to: place.1)
            #expect(selection.hasOffsets, "\(place.0): start \(selection.start), end \(selection.end), so it was taken for a footnote's")
            #expect(selection.start == begins + step, "\(place.0)")
            #expect(selection.end == stands, "\(place.0): it must end after the link's words")
            guard step == 0, selection.hasOffsets else { continue }
            let excerpt = try #require(flatTextExcerpt(from: page.model, start: selection.start, end: selection.end))
            #expect(excerpt.hasPrefix("The Department has ruled") && excerpt.hasSuffix("(For. Rel. 1873, pt. 2, p. 1191"), "\(excerpt)")
            let group = try #require(page.harness.webView.selectionGroup(), "the web view added no items")
            #expect(group.children.map(SelectionEditMenuItemTests.spokenName) == SelectionEditMenuItemTests.spokenNames)
        }
    }

    @Test("A selection that starts on the † starts at the text after it")
    func aSelectionStartingOnTheDagger() async throws {
        let page = try await self.page(Self.letter, of: "frus1904")
        let after = try page.offset(of: "); and again")
        for (step, place) in Self.places.enumerated() {
            let selection = try await select(page, from: place.1, to: "text('); and again', \(8 + step))")
            #expect(selection.hasOffsets, "\(place.0): start \(selection.start), end \(selection.end)")
            #expect(selection.start == after, "\(place.0)")
            #expect(selection.end == after + 8 + step, "\(place.0)")
        }
    }

    @Test("So does one on a page of a volume's index, where most of the dead links are")
    func aSelectionInAnIndex() async throws {
        let page = try await self.page(Self.index, of: "frus1961-63v10")
        let begins = try page.offset(of: "Alianza"), stands = try page.offset(after: "Alliance for Progress")
        for (step, place) in Self.places.enumerated() {
            let selection = try await select(page, from: "text('Alianza', \(step))", to: place.1)
            #expect(selection.hasOffsets, "\(place.0): start \(selection.start), end \(selection.end)")
            #expect(selection.start == begins + step && selection.end == stands, "\(place.0): \(selection.start) to \(selection.end)")
        }
    }

    /// A † in a footnote gives no offset, which is what sends a footnote's selection to Look Up in NARA: in the note's
    /// popover, which stands inside the document, and in the Footnotes list under it.
    @Test("A selection that ends on a † in a footnote is still a footnote's")
    func aDaggerInAFootnote() async throws {
        let page = try await self.page(Self.footnote, of: "frus1933v04")
        let popover = try await select(page, mark: "aside.footnote", prepare: "document.querySelector('aside.footnote').showPopover()",
                                       from: "text('Bryan peace', 0)", to: "inside(1)")
        #expect(!popover.hasOffsets, "in the popover: start \(popover.start), end \(popover.end)")
        let list = try await select(page, mark: ".footnotes-section", from: "text('Bryan peace', 1)", to: "inside(1)")
        #expect(!list.hasOffsets, "in the Footnotes list: start \(list.start), end \(list.end)")
    }

    /// The † prints nothing a highlight's place counts, so a stored highlight stands where it stood, and no volume is
    /// indexed again.
    @Test("The † adds nothing to the text that a highlight's place counts")
    func theDaggerIsNoText() async throws {
        for (fixture, volume) in [(Self.letter, "frus1904"), (Self.index, "frus1961-63v10"), (Self.footnote, "frus1933v04")] {
            let marked = try await model(fixture, of: volume), plain = try await model(fixture, of: volume, marksDeadLinks: false)
            #expect(HTMLTemplate.build(model: marked, colorScheme: .light).contains("class=\"cross-ref-broken-mark\""), "\(volume)")
            #expect(!HTMLTemplate.build(model: plain, colorScheme: .light).contains("class=\"cross-ref-broken-mark\""), "\(volume)")
            #expect(buildFlatText(from: marked) == buildFlatText(from: plain), "\(volume)")
            #expect(ASTToRenderNodeConverter.renderingVersion(for: marked) == ASTToRenderNodeConverter.renderingVersion(for: plain), "\(volume)")
            let page = try await self.page(fixture, of: volume)
            #expect(try await page.harness.evalFlatText() == page.flat, "\(volume): the page's text and the app's differ")
        }
    }
}

// MARK: - FigureReaderTests (#1516)

/// The reader's own page, in a real web view, drawing figures: the image through the scheme
/// handler, the placeholder for an image that is not on the device, and the parts of the page —
/// a figure's text, the space between two inline elements — that are drawn outside the flat text.
///
/// Every test loads `HTMLTemplate.build`, the page the reader loads, into the production web-view
/// configuration with a scheme handler whose figure store is the test's own folder. Nothing here
/// reads the device's figures or reaches the network. The suite runs on any iOS destination.
@Suite("The reader draws a figure's image from the device, and its text outside the flat text (#1516)")
@MainActor
struct FigureReaderTests {

    /// What the page drew for one figure.
    private struct DrawnFigure: Decodable {
        /// The `<img>`'s `src`, or `nil` when the figure has no image element.
        let src: String?
        /// The image's decoded width in pixels: 0 until, or unless, it loads.
        let naturalWidth: Int
        /// Whether the image element is displayed.
        let imageShown: Bool
        /// Whether the placeholder is displayed.
        let placeholderShown: Bool
        /// The figure's visible text.
        let text: String
    }

    private static let figuresScript = """
    JSON.stringify(Array.from(document.querySelectorAll('.frus-figure')).map(f => {
      const i = f.querySelector('img.figure-image');
      const m = f.querySelector('.figure-missing');
      return {
        src: i ? i.getAttribute('src') : null,
        naturalWidth: i ? i.naturalWidth : 0,
        imageShown: !!i && getComputedStyle(i).display !== 'none',
        placeholderShown: !!m && getComputedStyle(m).display !== 'none',
        text: f.innerText
      };
    }))
    """

    /// What the page drew for each figure, in document order.
    private func figures(_ harness: OffsetEngineTestHarness) async throws -> [DrawnFigure] {
        let raw = try #require(try await harness.evaluateString(Self.figuresScript), "the page returned nothing")
        return try JSONDecoder().decode([DrawnFigure].self, from: Data(raw.utf8))
    }

    /// d587 converted in its volume. That the reader's own load converts a document in its
    /// volume is ``theReadersLoadNamesImagesByItsVolume()``'s to show; this is the fixture.
    private func d587() async throws -> FRUSDocumentRenderModel {
        try await ListShapeFixtures.renderModel(
            FigureFixtures.d587, converter: ASTToRenderNodeConverter(volumeId: "frus1946v01"))
    }

    /// The reader shows an image only because `DocumentViewModel.load` tells the converter its
    /// document's volume: without it every figure is named with no volume, the page gets no
    /// `<img>` for it, and "[Figure]" prints for every image in every document. Driven through
    /// the real load, since a test that builds its own converter cannot see that line.
    @Test("The reader's own load names each figure's image by the document's volume, and the page draws it")
    func theReadersLoadNamesImagesByItsVolume() async throws {
        try await FigureTestImages.withLibrary { library in
            try FigureTestImages.seedVolume("frus1946v01", in: library)
            #expect(library.store(try FigureTestImages.png(width: 120, height: 80),
                                  volumeId: "frus1946v01", fileName: "figure_1162.png"))
            let viewModel = DocumentViewModel(
                entry: DocumentBrowserEntry(documentId: "d587", volumeId: "frus1946v01", header: ""),
                volumeEntry: nil, parser: FRUSDocumentParser())
            await viewModel.load(volumeURL: library.volumesDirectory.appendingPathComponent("frus1946v01.xml"))
            let model = try #require(viewModel.renderModel, "d587 did not load: \(String(describing: viewModel.loadError))")
            #expect(model.figureImages == [
                FigureImageName(volumeId: "frus1946v01", graphic: "figure_1162"),
                FigureImageName(volumeId: "frus1946v01", graphic: "figure_1163"),
                FigureImageName(volumeId: "frus1946v01", graphic: "figure_1166"),
            ])

            let harness = OffsetEngineTestHarness(figureImages: FigureImageStore(library: library))
            try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light))
            let first = try #require(try await figures(harness).first, "the page drew no figure")
            #expect(first.src == "frusexplorer://figure/frus1946v01/figure_1162.png")
            #expect(first.naturalWidth == 120 && first.imageShown && !first.placeholderShown, "\(first)")
        }
    }

    /// Where the page is scrolled to, and where a footnote's entry sits in the window.
    private struct FootnotePlace: Decodable {
        let scrollY: Double
        let top: Double
        let bottom: Double
        let windowHeight: Double
        /// Whether the whole entry is inside the window.
        var inView: Bool { top >= 0 && bottom <= windowHeight }
    }

    private func footnotePlace(_ harness: OffsetEngineTestHarness, id: String) async throws -> FootnotePlace {
        let raw = try #require(try await harness.evaluateString("""
            (() => {
              const r = document.getElementById("\(id)").getBoundingClientRect();
              return JSON.stringify({ scrollY: window.scrollY, top: r.top, bottom: r.bottom, windowHeight: window.innerHeight });
            })()
            """), "the page has no element \(id)")
        return try JSONDecoder().decode(FootnotePlace.self, from: Data(raw.utf8))
    }

    /// #988 brings the reader to a footnote when the page has loaded. An image that is not on the
    /// device is fetched after that and laid out when it lands, which pushes everything under it —
    /// the footnotes among it — down by its height. The reader must still be at the footnote.
    @Test("An image fetched after the reader was brought to a footnote leaves that footnote in view")
    func aLateImageKeepsARevealedFootnoteInView() async throws {
        try await FigureTestImages.withLibrary { library in
            // Three windows tall: nothing a scroll margin could absorb.
            let png = try FigureTestImages.png(width: 400, height: 1_800)
            let gate = FigureTestImages.Gate()
            let store = FigureImageStore(library: library) { volumeId, fileName in
                await gate.wait()
                return library.store(png, volumeId: volumeId, fileName: fileName)
            }
            let paragraphs = (1...60).map { "<p>Paragraph \($0) of a document long enough to scroll.</p>" }.joined()
            let model = try await ListShapeFixtures.renderModel("""
                <div type="document" xml:id="d1">
                  <p>A map:</p><figure><graphic url="map"/></figure>
                  <p>A sentence with a note.<note n="1" xml:id="d1fn1">The note the reader is brought to.</note></p>
                  \(paragraphs)
                </div>
                """, converter: ASTToRenderNodeConverter(volumeId: "v"))
            let harness = OffsetEngineTestHarness(figureImages: store)
            try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light))

            // The reader arrives at the note while the map is still its placeholder. The reveal is
            // over when the page and its scroll view agree on it (`rest`, #1568): this test reads
            // the page at the moment the one below was found reading a position its scroll view had
            // not reached. It was not seen to fail for it, in eight runs from a shut-down simulator.
            harness.coordinator.pendingFootnote = FootnoteReveal(openedAt: "d1fn1")
            #expect(await harness.coordinator.revealFootnote(on: harness.webView), "the note is not on the page")
            let atTheNote = try await rest(harness) { $0 > 0 }
            try #require(atTheNote.rested, "the reveal never came to rest at the note: \(atTheNote)")
            let before = try await footnotePlace(harness, id: "fnote-x-d1fn1")
            #expect(before.inView && before.scrollY > 0, "the reveal did not bring the note into view: \(before)")

            // The map lands, and is drawn.
            await gate.open()
            var drawn = try await figures(harness).first
            for _ in 0..<400 where drawn?.naturalWidth != 400 {
                try await Task.sleep(for: .milliseconds(50))
                drawn = try await figures(harness).first
            }
            #expect(drawn?.naturalWidth == 400, "the fetched image was never drawn: \(String(describing: drawn))")
            var after = try await footnotePlace(harness, id: "fnote-x-d1fn1")
            for _ in 0..<40 where !after.inView {
                try await Task.sleep(for: .milliseconds(50))
                after = try await footnotePlace(harness, id: "fnote-x-d1fn1")
            }
            #expect(after.inView, "the map pushed the note out of view: it is \(after.top) pt down a \(after.windowHeight) pt window")
            #expect(after.scrollY > before.scrollY + 1_000, "the page did not follow the note down past the map: \(before) then \(after)")
        }
    }

    /// How far the web view's own scroll view is from its top: its offset, plus the inset the system
    /// keeps above the page, which is where the page's `scrollY` is measured from too. The inset
    /// is zero in this harness, whose web view is in no window.
    private func scrollViewPosition(_ harness: OffsetEngineTestHarness) -> Double {
        let scrollView = harness.webView.scrollView
        return Double(scrollView.contentOffset.y + scrollView.adjustedContentInset.top)
    }

    /// Where the page is scrolled to, read on both sides of the web view, and whether the two had
    /// come to rest together.
    private struct ScrollRest: CustomStringConvertible {
        /// `window.scrollY`: the web process's answer.
        let page: Double
        /// The web view's own scroll view's position (`scrollViewPosition`): the app process's.
        let view: Double
        /// Whether the two agreed, at a position the caller accepts, three readings in a row.
        let rested: Bool

        var description: String { "the page says \(page), its scroll view \(view)" }
    }

    /// Waits for the page and the scroll view to come to rest together at a position `isThere`
    /// accepts: three readings in a row, 50 ms apart, within five seconds. Returns the last
    /// reading either way.
    ///
    /// One reading is not rest. A scroll crosses two processes, and for a moment after one the
    /// page can report a position its scroll view has not reached, or has already left.
    private func rest(_ harness: OffsetEngineTestHarness, where isThere: (Double) -> Bool) async throws -> ScrollRest {
        var steady = 0
        var page = 0.0
        var view = 0.0
        for _ in 0..<100 {
            let raw = try #require(try await harness.evaluateString("String(window.scrollY)"),
                                   "the page gave no scroll position")
            page = try #require(Double(raw), "scrollY read as \(raw)")
            view = scrollViewPosition(harness)
            steady = abs(page - view) < 1 && isThere(page) ? steady + 1 : 0
            if steady == 3 { return ScrollRest(page: page, view: view, rested: true) }
            try await Task.sleep(for: .milliseconds(50))
        }
        return ScrollRest(page: page, view: view, rested: false)
    }

    /// The reader leaves the note for the top of the document, and the late image must leave them
    /// there.
    ///
    /// ## The reader's scroll is the scroll view's (#1568)
    /// Until #1568 the reader's move was `window.scrollTo(0, 0)`, sent in the script that
    /// dispatched the wheel, straight after the reveal. From a newly booted simulator it failed
    /// two runs in three, the page ending at the note's place. Traced in the page on 2026-10-09,
    /// with every scroll, script and image event logged, two of six cold runs failed, and in
    /// both:
    /// - the script that brings a revealed note back did not run after the image arrived, and
    ///   the wheel had cleared what it reads. The app did what it should.
    /// - the test's own scroll did nothing. A few milliseconds after the reveal's scroll (three
    ///   in one run, nine in the other) the page reported position 0 again, while its scroll
    ///   view was at the note (1835 pt) or reached it afterwards; `scrollTo(0, 0)` arrived then,
    ///   at a page that said it was already there. The page ended at the note, 1835 pt, or at
    ///   3612 pt in the run where the image landed after the scroll view had moved and WebKit
    ///   kept the reader's place by the image's height (1777 pt). The reader had never left.
    ///
    /// So the reveal is waited to rest at the note, the reader's scroll is made where a finger
    /// makes it, in the web view's own scroll view, and that is waited to rest at the top before
    /// the image is let through. The wheel is still dispatched in the page: it is what the
    /// reveal's script listens for.
    @Test("A late image does not bring the reader back to a footnote they have since scrolled away from")
    func aLateImageLeavesAReaderWhoMovedOn() async throws {
        try await FigureTestImages.withLibrary { library in
            let png = try FigureTestImages.png(width: 400, height: 1_800)
            let gate = FigureTestImages.Gate()
            let store = FigureImageStore(library: library) { volumeId, fileName in
                await gate.wait()
                return library.store(png, volumeId: volumeId, fileName: fileName)
            }
            let paragraphs = (1...60).map { "<p>Paragraph \($0) of a document long enough to scroll.</p>" }.joined()
            let model = try await ListShapeFixtures.renderModel("""
                <div type="document" xml:id="d1">
                  <p>A map:</p><figure><graphic url="map"/></figure>
                  <p>A sentence with a note.<note n="1" xml:id="d1fn1">The note the reader is brought to.</note></p>
                  \(paragraphs)
                </div>
                """, converter: ASTToRenderNodeConverter(volumeId: "v"))
            let harness = OffsetEngineTestHarness(figureImages: store)
            try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light))
            harness.coordinator.pendingFootnote = FootnoteReveal(openedAt: "d1fn1")
            #expect(await harness.coordinator.revealFootnote(on: harness.webView))
            let atTheNote = try await rest(harness) { $0 > 0 }
            try #require(atTheNote.rested, "the reveal never came to rest at the note: \(atTheNote)")

            // The reader turns the wheel and goes back to the top of the document.
            _ = try await harness.evaluateString("""
                (() => { window.dispatchEvent(new WheelEvent("wheel", { deltaY: -400 })); return "ok"; })()
                """)
            let scrollView = harness.webView.scrollView
            scrollView.setContentOffset(CGPoint(x: 0, y: -scrollView.adjustedContentInset.top), animated: false)
            let atTheTop = try await rest(harness) { $0 == 0 }
            try #require(atTheTop.rested, "the reader's scroll never came to rest at the top: \(atTheTop)")

            await gate.open()
            var drawn = try await figures(harness).first
            for _ in 0..<400 where drawn?.naturalWidth != 400 {
                try await Task.sleep(for: .milliseconds(50))
                drawn = try await figures(harness).first
            }
            #expect(drawn?.naturalWidth == 400, "the fetched image was never drawn")
            try await Task.sleep(for: .milliseconds(300))
            let after = try await footnotePlace(harness, id: "fnote-x-d1fn1")
            #expect(after.scrollY == 0, "the page was scrolled back to a note the reader had left: \(after)")
            #expect(scrollViewPosition(harness) == 0,
                    "the scroll view was moved from the top: \(scrollViewPosition(harness))")
        }
    }

    @Test("An image on the device is drawn through the scheme handler; one that is not shows the placeholder in its place")
    func imageOnTheDeviceIsDrawn() async throws {
        try await FigureTestImages.withLibrary { library in
            let png = try FigureTestImages.png(width: 120, height: 80)
            #expect(library.store(png, volumeId: "frus1946v01", fileName: "figure_1162.png"))
            let harness = OffsetEngineTestHarness(figureImages: FigureImageStore(library: library))
            try await harness.load(HTMLTemplate.build(model: try await d587(), colorScheme: .light))

            let drawn = try await figures(harness)
            #expect(drawn.count == 3, "d587 has three figures: \(drawn)")
            let first = try #require(drawn.first)
            #expect(first.src == "frusexplorer://figure/frus1946v01/figure_1162.png")
            #expect(first.naturalWidth == 120, "the image did not load: \(first)")
            #expect(first.imageShown && !first.placeholderShown, "\(first)")
            #expect(!first.text.contains("[Figure]"), "the placeholder shows beside a loaded image: \(first.text)")
            #expect(first.text.localizedCaseInsensitiveContains("Locations at Which Military Air Transit Rights Are Desired"))

            // figure_1163 is one of the 13 names history.state.gov does not serve.
            let second = drawn[1]
            #expect(second.src == "frusexplorer://figure/frus1946v01/figure_1163.png")
            #expect(second.naturalWidth == 0)
            #expect(!second.imageShown && second.placeholderShown, "\(second)")
            #expect(second.text.contains("[Figure]"), "\(second.text)")
            #expect(second.text.contains("Military Air Transit Requirements (Eastern Hemisphere)"))
        }
    }

    @Test("An image fetched after the page asked for it replaces its placeholder without a reload, asked for once")
    func imageFetchedLaterIsDrawn() async throws {
        try await FigureTestImages.withLibrary { library in
            let png = try FigureTestImages.png(width: 64, height: 48)
            let asked = FigureTestImages.Counter()
            let store = FigureImageStore(library: library) { volumeId, fileName in
                await asked.add("\(volumeId)/\(fileName)")
                switch fileName {
                // As history.state.gov answers: this volume's first map, and not its third.
                case "figure_1162.png": return library.store(png, volumeId: volumeId, fileName: fileName)
                // An image reported fetched that is then not there (removed with its volume, say):
                // the page asks once more, and that request must not start a fetch of its own.
                case "figure_1163.png": return true
                default: return false
                }
            }
            let harness = OffsetEngineTestHarness(figureImages: store)
            try await harness.load(HTMLTemplate.build(model: try await d587(), colorScheme: .light))

            // Up to twenty seconds, here and below (#1516 review, round 1): a five-second wait
            // of this shape timed out once in the first run of a newly built test host.
            var first: DrawnFigure?
            for _ in 0..<400 {
                first = try await figures(harness).first
                if first?.naturalWidth == 64 { break }
                try await Task.sleep(for: .milliseconds(50))
            }
            let drawn = try #require(first)
            #expect(drawn.naturalWidth == 64, "the fetched image was never drawn: \(drawn)")
            #expect(drawn.imageShown && !drawn.placeholderShown, "\(drawn)")
            // The second was asked for again by the page, found absent, and is back to its placeholder.
            var all = try await figures(harness)
            for _ in 0..<400 where !(all[1].src?.hasSuffix("?retry=1") == true && all[1].placeholderShown) {
                try await Task.sleep(for: .milliseconds(50))
                all = try await figures(harness)
            }
            #expect(all[1].src == "frusexplorer://figure/frus1946v01/figure_1163.png?retry=1", "\(all[1])")
            // The third was refused and never asked for again. Both keep their placeholders.
            #expect(all[2].src == "frusexplorer://figure/frus1946v01/figure_1166.png", "\(all[2])")
            #expect(all.dropFirst().allSatisfy { !$0.imageShown && $0.placeholderShown }, "\(all)")
            // Each image asked for once: the retry's own request starts no second fetch.
            #expect(await asked.values.sorted() == [
                "frus1946v01/figure_1162.png", "frus1946v01/figure_1163.png", "frus1946v01/figure_1166.png",
            ])
        }
    }

    /// `renderingVersion` hashes only the converter's flat text, so it cannot see a caption, a
    /// placeholder or a drawn space that reaches the DOM outside a `data-skip` element: the hash
    /// would stay put while the offset engine counted the text, and every highlight after it would
    /// be misplaced. Only this parity catches that.
    @Test("Swift and JS agree on the flat text of real figures and of the drawn spaces, which are drawn under data-skip")
    func flatTextParity() async throws {
        let cases: [(fixture: String, volume: String, drawn: [String], flat: String)] = [
            (FigureFixtures.d587, "frus1946v01", ["Locations at Which Military Air Transit", "[Figure]"], "Azores"),
            (FigureFixtures.d289, "frus1951v03p1", ["W. Averell Harriman", "[Figure]"], "General Marshall"),
            (FigureFixtures.d77, "frus1969-76ve16", ["CHILE: Cost of Living Indexes", "Figure 2"], "A strict price freeze"),
            (FigureFixtures.d278, "frus1943CairoTehran", ["Notes by Hopkins"], "Generalissimo"),
            (FigureFixtures.d178, "frus1897", ["[Figure]"], "Case  17"),
            (FigureFixtures.appendix1, "frus1917-72PubDipv06", ["Reel 1", "Watch on history.state.gov"], "[MUSIC PLAYING]"),
            (FigureFixtures.d2, "frus1861", [], "Washington,February 28, 1861."),
        ]
        for (fixture, volume, drawn, flatNeedle) in cases {
            let model = try await ListShapeFixtures.renderModel(
                fixture, converter: ASTToRenderNodeConverter(volumeId: volume))
            let harness = OffsetEngineTestHarness()
            try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light))
            let swift = buildFlatText(from: model)
            let js = try await harness.evalFlatText()
            #expect(swift == js, "Swift/JS flat text diverged on \(model.documentId) of \(volume)")
            #expect(swift.contains(flatNeedle), "\(flatNeedle) must be flat text in \(model.documentId): \(swift)")
            let skipped = try #require(try await harness.evaluateString("""
                Array.from(document.querySelectorAll('.frus-document [data-skip="1"]')).map(e => e.textContent).join('\\u0001')
                """))
            for text in drawn {
                #expect(skipped.contains(text), "\(text) is not drawn under data-skip in \(model.documentId)")
                #expect(!swift.contains(text), "\(text) entered the Swift flat text of \(model.documentId)")
            }
        }
        // d2's three drawn spaces — after a place name, a term and a footnote's marker.
        let d2 = try await ListShapeFixtures.renderModel(FigureFixtures.d2)
        let harness = OffsetEngineTestHarness()
        try await harness.load(HTMLTemplate.build(model: d2, colorScheme: .light))
        let spaces = try await harness.evaluateString(
            "String(document.querySelectorAll('.frus-document span.element-space[data-skip]').length)")
        #expect(spaces == "3", "d2 draws a space after Washington, after SecState and after its footnote's marker")
        let line = try await harness.evaluateString("document.querySelector('p.dateline').innerText")
        #expect(line?.contains("Washington, February 28, 1861.") == true, "\(line ?? "")")
    }

    @Test("A figure inside a sentence leaves its paragraph whole when the page is parsed")
    func figureInsideAParagraphDoesNotSplitIt() async throws {
        let model = try await ListShapeFixtures.renderModel(
            FigureFixtures.d77, converter: ASTToRenderNodeConverter(volumeId: "frus1969-76ve16"))
        let harness = OffsetEngineTestHarness()
        try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light))
        // Parsed, not serialized: a <figure> start tag inside the <p> would have closed it, leaving
        // "A strict price freeze" outside every paragraph.
        let report = try await harness.evaluateString("""
            JSON.stringify(Array.from(document.querySelectorAll('.frus-document > p.body')).map(p => p.textContent))
            """)
        let paragraphs = try JSONDecoder().decode([String].self, from: Data((report ?? "[]").utf8))
        #expect(paragraphs.count == 2, "d77 has two paragraphs: \(paragraphs)")
        let first = try #require(paragraphs.first)
        #expect(first.contains("popular support.") && first.contains("A strict price freeze"),
                "the sentence was split around its figure: \(paragraphs)")
        let loose = try await harness.evaluateString("""
            Array.from(document.querySelector('.frus-document').childNodes)
              .filter(n => n.nodeType === Node.TEXT_NODE).map(n => n.nodeValue).join('|')
            """)
        #expect(loose == "", "text fell out of its paragraph: \(loose ?? "")")
    }

    /// The UTF-16 offset of `needle` in `flat`.
    private func offset(of needle: String, in flat: String) throws -> Int {
        let range = try #require(flat.range(of: needle), "\"\(needle)\" is not in the flat text")
        return flat.utf16.distance(from: flat.utf16.startIndex, to: range.lowerBound)
    }

    /// Sets the page's selection between two JS-expressed boundary points and returns the payload
    /// the production bridge posts.
    ///
    /// The wait is the harness's. It was 20 s here, against the harness's 5, from the first run
    /// of a newly built test host, with twelve suites running, in which 5 was not enough once
    /// (iPhone 17, iOS 26.4: "the selection bridge posted nothing"; the next three runs passed).
    private func select(_ harness: OffsetEngineTestHarness, from start: String, _ startOffset: String,
                        to end: String, _ endOffset: String) async throws -> SelectionPayload? {
        try await harness.selectionPayload {
            let result = try await harness.evaluateString("""
                (() => {
                  const a = \(start);
                  const b = \(end);
                  if (!a || !b) return 'an endpoint node is not on the page';
                  getSelection().removeAllRanges();
                  getSelection().setBaseAndExtent(a, \(startOffset), b, \(endOffset));
                  return 'ok';
                })()
                """)
            #expect(result == "ok", "\(result ?? "the script returned nothing")")
        }
    }

    /// A JS expression: the first text node holding `needle` anywhere in the document's body.
    private func textNode(_ needle: String) -> String {
        """
        (() => {
          const walker = document.createTreeWalker(document.querySelector('.frus-document'), NodeFilter.SHOW_TEXT);
          let t = walker.nextNode();
          while (t && !t.nodeValue.includes('\(needle)')) t = walker.nextNode();
          return t;
        })()
        """
    }

    @Test("A selection that starts on a figure's caption starts at the first letter after the figure, highlightably")
    func selectionStartingOnACaption() async throws {
        let model = try await ListShapeFixtures.renderModel(FigureFixtures.d289)
        let harness = OffsetEngineTestHarness()
        try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light))
        let flat = buildFlatText(from: model)
        let payload = try await select(harness, from: textNode("W. Averell Harriman"), "3",
                                       to: textNode("I have discussed"), "16")
        let selection = try #require(payload, "the selection bridge posted nothing")
        #expect(selection.hasOffsets,
                "start \(selection.start), end \(selection.end) for \"\(selection.text)\": took the footnote branch")
        let after = try offset(of: "I have discussed the matter", in: flat)
        #expect(selection.start == after, "a start on a caption must move to the first letter after its figure")
        #expect(selection.end == after + 16)
    }

    @Test("A selection that ends on the space drawn between two inline elements ends before the next word")
    func selectionEndingOnADrawnSpace() async throws {
        let model = try await ListShapeFixtures.renderModel(FigureFixtures.d2)
        let harness = OffsetEngineTestHarness()
        try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light))
        let flat = buildFlatText(from: model)
        let space = "document.querySelector('p.dateline span.element-space').firstChild"
        let payload = try await select(harness, from: textNode("Washington"), "0", to: space, "1")
        let selection = try #require(payload, "the selection bridge posted nothing")
        #expect(selection.hasOffsets,
                "start \(selection.start), end \(selection.end) for \"\(selection.text)\": took the footnote branch")
        #expect(selection.start == (try offset(of: "Washington,", in: flat)))
        #expect(selection.end == (try offset(of: "February 28, 1861", in: flat)),
                "the drawn space is no flat text: the selection ends at the next word's first letter")
        // What the reader copies has the space; what a highlight stores is the flat text.
        #expect(selection.text == "Washington, ")
    }
}

// MARK: - HighlightTextRenderTests (#1602)

/// What WebKit computes for text inside one of the reader's highlights (#1602).
///
/// `ReaderPageTests` reads the stylesheet as text: each `::highlight(frus-…)` rule names
/// `--color-highlight-text`, and that colour is at least 4.5:1 over every tint. Neither says the
/// engine applies a `color` written with a variable inside `::highlight()`. If it did not, the
/// declaration would be dropped, a link in a highlight would keep its own colour, and every
/// arithmetic test would still pass. So this loads the real variables and stylesheet in the
/// reader's web view, highlights a link, a person's name and plain text through the CSS Custom
/// Highlight API the reader uses, and asks the page what colour each is drawn in.
///
/// Measured first outside the app, in WebKit on macOS 27.0.1, where a snapshot's pixels agreed
/// with these computed values: a link in a highlight was painted rgb(0,124,213) with no colour
/// rule and rgb(29,40,50) with one.
///
/// Version history:
///   1.0 — 2026-10-09: #1602 — initial implementation
@Suite("Text inside a reader highlight is drawn in the highlight text colour, in a web view (#1602)")
@MainActor
struct HighlightTextRenderTests {

    /// What the page reports for one element.
    private struct Drawn: Decodable {
        /// The element's own colour, outside any highlight.
        let own: String
        /// The colour of its text inside the highlight.
        let highlighted: String
        /// The highlight's tint.
        let tint: String
        /// The colour reported for a highlight no rule names: the element's own.
        let unnamed: String
    }

    /// The reader's variables and stylesheet around a paragraph holding a cross-reference, a
    /// person's name and plain text, as the serializer writes each.
    private static func page(_ appearance: ReaderAppearance) -> String {
        """
        <!DOCTYPE html><html><head><style>
        \(ReaderPage.cssVariables(appearance: appearance))
        \(ReaderPage.documentCSS)
        </style></head><body><div class="frus-document"><p class="body">See \
        <a class="cross-ref" id="link" href="#">Document 12</a>, sent by \
        <a class="pers-name" id="person" href="#">Kennan</a> <span id="plain">from Moscow</span>.</p></div></body></html>
        """
    }

    private static let script = """
    (() => {
      const ids = ['link', 'person', 'plain'];
      const ranges = ids.map(id => { const r = new Range(); r.selectNodeContents(document.getElementById(id)); return r; });
      CSS.highlights.set('frus-blue', new Highlight(...ranges));
      const out = {};
      for (const id of ids) {
        const el = document.getElementById(id);
        const inside = getComputedStyle(el, '::highlight(frus-blue)');
        out[id] = { own: getComputedStyle(el).color, highlighted: inside.color, tint: inside.backgroundColor,
                    unnamed: getComputedStyle(el, '::highlight(frus-no-such-colour)').color };
      }
      return JSON.stringify(out);
    })()
    """

    @Test("A link, a person's name and plain text in a highlight are all drawn in the highlight text colour, in both palettes")
    func highlightedTextTakesTheHighlightTextColour() async throws {
        let expected: [ReaderAppearance: (text: String, link: String, person: String)] = [
            .light: ("rgb(0, 0, 0)", "rgb(0, 102, 204)", "rgb(0, 121, 107)"),
            .dark: ("rgb(255, 255, 255)", "rgb(64, 156, 255)", "rgb(0, 179, 161)"),
        ]
        for appearance in ReaderAppearance.allCases {
            let harness = OffsetEngineTestHarness()
            try await harness.load(Self.page(appearance))
            let raw = try #require(try await harness.evaluateString(Self.script), "\(appearance): the page returned nothing")
            let drawn = try JSONDecoder().decode([String: Drawn].self, from: Data(raw.utf8))
            let want = try #require(expected[appearance])
            let link = try #require(drawn["link"]), person = try #require(drawn["person"]), plain = try #require(drawn["plain"])

            // Outside a highlight the two links have the colours #1602 measured over the tints.
            #expect(link.own == want.link, "\(appearance): the cross-reference's own colour is \(link.own)")
            #expect(person.own == want.person, "\(appearance): the person's own colour is \(person.own)")
            // Inside one, all three are the highlight text colour.
            for (name, element) in [("the cross-reference", link), ("the person's name", person), ("plain text", plain)] {
                #expect(element.highlighted == want.text,
                        "\(appearance): \(name) in a highlight is drawn in \(element.highlighted)")
                #expect(element.tint == "rgba(0, 122, 255, 0.4)", "\(appearance): the highlight's tint is \(element.tint)")
                // The reading is of the rule: a highlight no rule names reports the element's own colour.
                #expect(element.unnamed == element.own,
                        "\(appearance): an unnamed highlight reports \(element.unnamed), not the element's \(element.own)")
            }
        }
    }
}

// MARK: - HighlightLineBreakRenderTests

/// The reader draws a highlight that ends on a line break, and the document's others with it.
///
/// The offset engine maps a `<br>` as one character of the flat text, `{node: BR, localOffset: 0}`.
/// `buildRanges` in `kHighlightsJS` ended every range with `setEnd(node, localOffset + 1)`, which for
/// a `<br>`, a node with no children, throws `IndexSizeError`. `FRUSHighlights.render` had already
/// cleared the page's highlights, and `renderHighlights(on:)` drops the error (`try?`), so the
/// reader drew none of the document's highlights. A drag that ends at the start of the line after a
/// `<br>` makes such a highlight: the selection bridge maps that end to the offset after the break.
///
/// Each test makes its highlights as the reader does, from the bridge's own payload where a drag
/// makes them, and draws them through the coordinator's `renderHighlights(on:)`, the call the reader
/// makes after each load; the page is then asked what the CSS Custom Highlight API holds.
///
/// Version history:
///   1.0 — Session 2026-10-24 (FRUS Explorer Light, S15c's follow-up): initial implementation, with
///          `buildRanges`' end after a `<br>`
@Suite("A highlight that ends on a line break is drawn, with the document's others, in a web view")
@MainActor
struct HighlightLineBreakRenderTests {

    /// A paragraph broken by `<lb/>`, as an address block or a signature is, and a second paragraph.
    private static let fixture = """
    <div type="document" xml:id="d1">
      <p>CHAPMAN COLEMAN,<lb/>Second Secretary of Legation, at the Legation.</p>
      <p>A second paragraph, highlighted on its own.</p>
    </div>
    """

    /// The rendering version the highlights are made at and the page is drawn at, so none is stale.
    private static let version = "0123456789abcdef"

    /// What the page reports for one drawn range.
    private struct Drawn: Decodable, Equatable {
        /// The range's text, which a `<br>` adds nothing to.
        let text: String
        /// Whether the range ends just after a `<br>`.
        let endsAfterBreak: Bool
    }

    /// Every range the CSS Custom Highlight API holds, by highlight name, in the order drawn.
    private static let drawnScript = """
    (() => {
      const out = {};
      for (const [name, highlight] of CSS.highlights) {
        out[name] = [...highlight].map(r => {
          const last = r.endContainer.nodeType === Node.ELEMENT_NODE ? r.endContainer.childNodes[r.endOffset - 1] : null;
          return { text: r.toString(), endsAfterBreak: !!last && last.tagName === 'BR' };
        });
      }
      return JSON.stringify(out);
    })()
    """

    /// Loads the fixture and returns the harness plus the Swift flat text its offsets index.
    private func loaded() async throws -> (OffsetEngineTestHarness, String) {
        let model = try await ListShapeFixtures.renderModel(Self.fixture)
        let harness = OffsetEngineTestHarness()
        try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light))
        let renderer = try await harness.evaluateString(
            "typeof window.FRUSHighlights === 'object' && typeof window.FRUSOffsets === 'object' ? 'ok' : 'missing'")
        #expect(renderer == "ok", "the reader's scripts were not injected")
        return (harness, buildFlatText(from: model))
    }

    /// The UTF-16 offset of `needle` in `flat`.
    private func offset(of needle: String, in flat: String) throws -> Int {
        let range = try #require(flat.range(of: needle), "\"\(needle)\" is not in the flat text")
        return flat.utf16.distance(from: flat.utf16.startIndex, to: range.lowerBound)
    }

    /// A JS expression: the first text node of the document's body holding `needle`.
    private func textNode(_ needle: String) -> String {
        """
        (() => {
          const walker = document.createTreeWalker(document.querySelector('.frus-document'), NodeFilter.SHOW_TEXT);
          let t = walker.nextNode();
          while (t && !t.nodeValue.includes('\(needle)')) t = walker.nextNode();
          return t;
        })()
        """
    }

    /// Selects from `startOffset` in the text node `start` to `endOffset` in `end`, as a drag
    /// leaves them, and returns the payload the selection bridge posts.
    private func select(_ harness: OffsetEngineTestHarness,
                        from start: String, _ startOffset: Int,
                        to end: String, _ endOffset: Int) async throws -> SelectionPayload? {
        try await harness.selectionPayload {
            let result = try await harness.evaluateString("""
                (() => {
                  const a = \(start);
                  const b = \(end);
                  if (!a || !b) return 'an endpoint text node is not on the page';
                  getSelection().removeAllRanges();
                  getSelection().setBaseAndExtent(a, \(startOffset), b, \(endOffset));
                  return 'ok';
                })()
                """)
            #expect(result == "ok", "\(result ?? "the script returned nothing")")
        }
    }

    /// A highlight over `start..<end` in `color`, at the page's version.
    private func highlight(_ start: Int, _ end: Int, _ color: HighlightColor) -> DocumentHighlight {
        DocumentHighlight(volumeId: "v1", documentId: "d1", startOffset: start, endOffset: end,
                          colorTag: color.rawValue, renderingVersion: Self.version)
    }

    /// Draws `highlights` as the reader does after a load, and returns what the page holds.
    private func draw(_ highlights: [DocumentHighlight],
                      in harness: OffsetEngineTestHarness) async throws -> [String: [Drawn]] {
        harness.coordinator.currentRenderingVersion = Self.version
        harness.coordinator.pendingHighlights = highlights
        await harness.coordinator.renderHighlights(on: harness.webView)
        let raw = try #require(try await harness.evaluateString(Self.drawnScript), "the page returned nothing")
        return try JSONDecoder().decode([String: [Drawn]].self, from: Data(raw.utf8))
    }

    @Test("A drag to the start of the line after a line break makes a highlight the reader draws, with the others")
    func dragToTheNextLine() async throws {
        let (harness, flat) = try await loaded()
        let payload = try await select(harness, from: textNode("CHAPMAN"), 0, to: textNode("Second Secretary"), 0)
        let selection = try #require(payload, "the selection bridge posted nothing")
        #expect(selection.hasOffsets,
                "start \(selection.start), end \(selection.end) for \"\(selection.text)\": took the footnote branch")
        let lineBreak = try offset(of: ",\nSecond", in: flat) + 1
        #expect(selection.start == (try offset(of: "CHAPMAN", in: flat)))
        #expect(selection.end == lineBreak + 1, "the drag's end maps to the offset after the line break")

        // The step the renderer took before its fix, which WebKit refuses.
        let refused = try await harness.evaluateString("""
            (() => {
              const br = document.querySelector('.frus-document br');
              try { new Range().setEnd(br, 1); return 'set'; } catch (e) { return e.name; }
            })()
            """)
        #expect(refused == "IndexSizeError")

        let second = try offset(of: "A second paragraph", in: flat)
        let drawn = try await draw([highlight(selection.start, selection.end, .yellow),
                                    highlight(second, second + 18, .green)], in: harness)
        #expect(drawn["frus-yellow"] == [Drawn(text: "CHAPMAN COLEMAN,", endsAfterBreak: true)],
                "the highlight ending on the line break: \(drawn)")
        #expect(drawn["frus-green"] == [Drawn(text: "A second paragraph", endsAfterBreak: false)],
                "the document's other highlight: \(drawn)")
        #expect(drawn.count == 2)
    }

    /// The start side never threw, since `setStart(br, 0)` is a boundary point of a node with no
    /// children; these pin that it still draws beside the fixed end.
    @Test("A highlight of the line break alone, and one starting on it, are drawn too")
    func breakAloneAndStartingOnIt() async throws {
        let (harness, flat) = try await loaded()
        let lineBreak = try offset(of: ",\nSecond", in: flat) + 1
        let drawn = try await draw([highlight(lineBreak, lineBreak + 1, .blue),
                                    highlight(lineBreak, lineBreak + 7, .pink),
                                    highlight(0, lineBreak + 1, .yellow)], in: harness)
        #expect(drawn["frus-blue"] == [Drawn(text: "", endsAfterBreak: true)], "\(drawn)")
        #expect(drawn["frus-pink"] == [Drawn(text: "Second", endsAfterBreak: false)], "\(drawn)")
        #expect(drawn["frus-yellow"] == [Drawn(text: "CHAPMAN COLEMAN,", endsAfterBreak: true)], "\(drawn)")
        #expect(drawn.count == 3)
    }
}

// MARK: - HighlightSkipRenderTests

/// The reader draws a document's highlights when one of them cannot be drawn.
///
/// `FRUSHighlights.render` clears the page's highlights, then builds each one's range. A throw from `buildRanges` ended
/// the call there, and `renderHighlights(on:)` drops the error (`try?`), so one highlight the page could not hold left
/// the reader drawing none of the document's. A highlight stored with a `startOffset` below 0 was one: `map[-1]` is
/// undefined, and reading its node threw a `TypeError`. Neither reader makes one, since a selection with no offsets
/// cannot be highlighted and FRUS Explorer Light refuses offsets outside the text, so each test stores its own.
///
/// The fix has two parts, and each has a test the other part cannot pass: `buildRanges` builds no range from a
/// negative start, as from any other offset outside the map (FRUS Explorer Light's host calls it itself), and `render`
/// skips a highlight whose range throws for a reason no check of the offsets can see, here a text node shortened after
/// the offset engine mapped it. The highlights are drawn through `renderHighlights(on:)`, the call the reader makes
/// after each load, and the page is then asked what the CSS Custom Highlight API holds.
///
/// Version history:
///   1.0 — Session 2026-10-25: initial implementation, with `buildRanges`' guard for a negative start and `render`'s
///          skip of a highlight whose range throws
@Suite("One highlight the page cannot draw leaves the document's others drawn, in a web view")
@MainActor
struct HighlightSkipRenderTests {

    /// Two paragraphs, as `HighlightLineBreakRenderTests` draws them.
    private static let fixture = """
    <div type="document" xml:id="d1">
      <p>CHAPMAN COLEMAN,<lb/>Second Secretary of Legation, at the Legation.</p>
      <p>A second paragraph, highlighted on its own.</p>
    </div>
    """

    /// The rendering version the highlights are made at and the page is drawn at, so none is stale.
    private static let version = "0123456789abcdef"

    /// The text of every range the CSS Custom Highlight API holds, by highlight name.
    private static let drawnScript = """
    (() => {
      const out = {};
      for (const [name, highlight] of CSS.highlights) out[name] = [...highlight].map(r => r.toString());
      return JSON.stringify(out);
    })()
    """

    /// Loads the fixture and returns the harness plus the Swift flat text its offsets index.
    private func loaded() async throws -> (OffsetEngineTestHarness, String) {
        let model = try await ListShapeFixtures.renderModel(Self.fixture)
        let harness = OffsetEngineTestHarness()
        try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light))
        let renderer = try await harness.evaluateString(
            "typeof window.FRUSHighlights === 'object' && typeof window.FRUSOffsets === 'object' ? 'ok' : 'missing'")
        #expect(renderer == "ok", "the reader's scripts were not injected")
        return (harness, buildFlatText(from: model))
    }

    /// The UTF-16 offset of `needle` in `flat`.
    private func offset(of needle: String, in flat: String) throws -> Int {
        let range = try #require(flat.range(of: needle), "\"\(needle)\" is not in the flat text")
        return flat.utf16.distance(from: flat.utf16.startIndex, to: range.lowerBound)
    }

    /// A highlight over `start..<end` in `color`, at the page's version.
    private func highlight(_ start: Int, _ end: Int, _ color: HighlightColor) -> DocumentHighlight {
        DocumentHighlight(volumeId: "v1", documentId: "d1", startOffset: start, endOffset: end,
                          colorTag: color.rawValue, renderingVersion: Self.version)
    }

    /// Draws `highlights` as the reader does after a load, and returns what the page holds.
    private func draw(_ highlights: [DocumentHighlight],
                      in harness: OffsetEngineTestHarness) async throws -> [String: [String]] {
        harness.coordinator.currentRenderingVersion = Self.version
        harness.coordinator.pendingHighlights = highlights
        await harness.coordinator.renderHighlights(on: harness.webView)
        let raw = try #require(try await harness.evaluateString(Self.drawnScript), "the page returned nothing")
        return try JSONDecoder().decode([String: [String]].self, from: Data(raw.utf8))
    }

    /// How many ranges `buildRanges` builds over `start..<end`, or the name of what it throws.
    private func builtRanges(_ start: Int, _ end: Int, in harness: OffsetEngineTestHarness) async throws -> String? {
        try await harness.evaluateString(
            "(() => { try { return String(buildRanges(\(start), \(end)).length); } catch (e) { return e.name; } })()")
    }

    @Test("A highlight with a negative start is not drawn, and the document's others are")
    func negativeStartIsSkipped() async throws {
        let (harness, flat) = try await loaded()
        let second = try offset(of: "A second paragraph", in: flat)
        let drawn = try await draw([highlight(-1, 7, .yellow), highlight(second, second + 18, .green)], in: harness)
        // Before the fix the page held no highlight at all: the yellow one's TypeError ended render().
        #expect(drawn == ["frus-green": ["A second paragraph"]], "\(drawn)")
    }

    @Test("buildRanges builds no range from a negative start, as from any offset outside the map")
    func buildRangesRefusesANegativeStart() async throws {
        let (harness, _) = try await loaded()
        let inside = try await builtRanges(0, 7, in: harness)
        let negative = try await builtRanges(-1, 7, in: harness)
        #expect(inside == "1", "the control: offsets inside the map build one range")
        #expect(negative == "0", "before the fix this threw a TypeError")
    }

    @Test("A highlight whose range throws is not drawn, and the document's others are")
    func throwingRangeIsSkipped() async throws {
        let (harness, flat) = try await loaded()
        // The first text node is cut to four characters after the offset engine mapped all sixteen, so a range that
        // starts at the ninth throws in setStart. Its offsets are inside the map, so no check of them can see it.
        let premise = try await harness.evaluateString("""
            (() => {
              const node = window.FRUSOffsets.charToNode[0].node;
              if (node.nodeValue !== 'CHAPMAN COLEMAN,') return 'the first mapped node holds ' + node.nodeValue;
              node.nodeValue = 'CHAP';
              try { new Range().setStart(node, 8); return 'set'; } catch (e) { return e.name; }
            })()
            """)
        #expect(premise == "IndexSizeError")
        let second = try offset(of: "A second paragraph", in: flat)
        let drawn = try await draw([highlight(8, 12, .blue), highlight(0, 4, .pink),
                                    highlight(second, second + 18, .green)], in: harness)
        #expect(drawn == ["frus-pink": ["CHAP"], "frus-green": ["A second paragraph"]], "\(drawn)")
    }
}

// MARK: - HighlightTapTests

/// A tap on a highlight asks about the highlight that was tapped, and says where in the web view that is (L173, the
/// owner's answer 794).
///
/// On iPhone and iPad the question is a popover, whose arrow has to point somewhere, and until L173 the page said only
/// which highlight it was. It also read a tap on the right half of a text's last letter, or on the space beside it, as
/// one on the text's **first** letter: the caret is then just past the last letter, where the offset engine's map has
/// no entry (#1540 found the same of a drag). So a tap beside the end of a paragraph asked about a highlight at its
/// start, and a tap there on one that ends the paragraph asked nothing.
///
/// Each tap is a `click` at a point of the page, which is what WebKit gives the page for one, and the highlights are
/// drawn through `renderHighlights(on:)`, the call the reader makes after each load. `RemovalQuestionTests` taps a page
/// that is scrolled or magnified, which takes a window.
///
/// Version history:
///   1.0 — L173: initial implementation
///   1.1 — L207 (the owner's answer 1063): the tap says the highlight's color, and where two overlap it's on the one that is
///          drawn on top
@Suite("A tap on a highlight asks about that highlight, and says where it is, in a web view")
@MainActor
struct HighlightTapTests {

    /// Two paragraphs. The first ends in a wide letter, whose halves are points apart.
    private static let fixture = """
    <div type="document" xml:id="d1">
      <p>The first cable came by telegram</p>
      <p>Another paragraph.</p>
    </div>
    """

    /// The rendering version the highlights are made at and the page is drawn at, so none is stale.
    private static let version = "0123456789abcdef"

    /// The page, with a highlight on each of `words` and on "Another", which each reading taps last.
    private func page(highlighting words: [String]) async throws -> (OffsetEngineTestHarness, String) {
        try await page(marking: words.map { ($0, .yellow) })
    }

    /// The page, with a highlight on each of `marks`' words in its color, in that order, the oldest first, and on "Another".
    private func page(marking marks: [(words: String, color: DocumentHighlight.Color)]) async throws -> (OffsetEngineTestHarness, String) {
        let model = try await ListShapeFixtures.renderModel(Self.fixture)
        let harness = OffsetEngineTestHarness()
        try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light))
        let flat = buildFlatText(from: model)
        harness.coordinator.currentRenderingVersion = Self.version
        harness.coordinator.pendingHighlights = try (marks + [("Another", .yellow)]).map {
            let start = try offset(of: $0.words, in: flat)
            return DocumentHighlight(volumeId: "v1", documentId: "d1", startOffset: start, endOffset: start + $0.words.utf16.count,
                                     colorTag: $0.color.rawValue, renderingVersion: Self.version)
        }
        await harness.coordinator.renderHighlights(on: harness.webView)
        return (harness, flat)
    }

    /// The UTF-16 offset of `needle` in `flat`.
    private func offset(of needle: String, in flat: String) throws -> Int {
        let range = try #require(flat.range(of: needle), "\"\(needle)\" is not in the flat text")
        return flat.utf16.distance(from: flat.utf16.startIndex, to: range.lowerBound)
    }

    /// The box of the letter at `offset`, as the page measures it.
    private func box(of offset: Int, in harness: OffsetEngineTestHarness) async throws -> CGRect {
        let raw = try #require(try await harness.evaluateString("""
            (() => {
              const at = window.FRUSOffsets.charToNode[\(offset)], letter = new Range();
              letter.setStart(at.node, at.localOffset);
              letter.setEnd(at.node, at.localOffset + 1);
              const box = letter.getBoundingClientRect();
              return JSON.stringify([box.x, box.y, box.width, box.height]);
            })()
            """), "the page returned nothing")
        let sides = try JSONDecoder().decode([Double].self, from: Data(raw.utf8))
        try #require(sides.count == 4)
        return CGRect(x: sides[0], y: sides[1], width: sides[2], height: sides[3])
    }

    /// Taps the page at `point`.
    private func tap(_ point: CGPoint, in harness: OffsetEngineTestHarness) async throws {
        let tapped = try await harness.evaluateString("""
            (() => {
              const there = document.elementFromPoint(\(point.x), \(point.y));
              if (!there) return 'nothing is there';
              there.dispatchEvent(new MouseEvent('click', { bubbles: true, clientX: \(point.x), clientY: \(point.y) }));
              return 'ok';
            })()
            """)
        try #require(tapped == "ok", "\(point): \(tapped ?? "the page returned nothing")")
    }

    /// What the page asks about when it's tapped at `point`, or `nil` where it asks nothing. A tap on "Another" follows,
    /// and its question comes last, so that nothing is told from not yet without waiting.
    private func question(at point: CGPoint, in harness: OffsetEngineTestHarness, _ flat: String) async throws -> HighlightTap? {
        let last = try offset(of: "Another", in: flat)
        let lastLetter = try await box(of: last, in: harness)
        let (taps, continuation) = AsyncStream.makeStream(of: HighlightTap.self)
        harness.coordinator.onHighlightTapped = { continuation.yield($0) }
        defer { harness.coordinator.onHighlightTapped = nil }
        // It bounds a hang, as `selectionPayload(timeout:after:)`'s does.
        let timer = Task {
            try? await Task.sleep(for: .seconds(60))
            continuation.finish()
        }
        defer { timer.cancel() }
        try await tap(point, in: harness)
        try await tap(CGPoint(x: lastLetter.minX + 2, y: lastLetter.midY), in: harness)
        var asked: HighlightTap?
        for await tap in taps {
            if tap.start == last { return asked }
            asked = tap
        }
        Issue.record("the page asks nothing about a tap on \"Another\"")
        return nil
    }

    @Test("A tap asks about the highlight under it, and one past a line's last letter about that letter's")
    func aTapIsOnTheLetterItHit() async throws {
        let (harness, flat) = try await page(highlighting: ["The", "telegram"])
        let first = try offset(of: "The", in: flat), word = try offset(of: "telegram", in: flat)
        let firstLetter = try await box(of: first, in: harness)
        let lastLetter = try await box(of: word + 7, in: harness)
        try #require(lastLetter.width > 8, "the letter's halves are too near each other to tap: \(lastLetter)")
        for (name, point, start, letter) in [
            ("the first letter", CGPoint(x: firstLetter.minX + 2, y: firstLetter.midY), first, firstLetter),
            ("the last letter's left half", CGPoint(x: lastLetter.minX + 2, y: lastLetter.midY), word, lastLetter),
            ("the last letter's right half", CGPoint(x: lastLetter.maxX - 2, y: lastLetter.midY), word, lastLetter),
            ("the space beside it", CGPoint(x: lastLetter.maxX + 60, y: lastLetter.midY), word, lastLetter),
        ] {
            let asked = try await question(at: point, in: harness, flat)
            #expect(asked?.start == start && asked?.end == start + (start == first ? 3 : 8),
                    "\(name) asks about \(asked.map { "\($0.start)–\($0.end)" } ?? "nothing")")
            let place = asked?.rect ?? .null
            #expect(abs(place.minX - letter.minX) < 0.5 && abs(place.minY - letter.minY) < 0.5
                    && abs(place.maxX - letter.maxX) < 0.5 && abs(place.maxY - letter.maxY) < 0.5,
                    "\(name): the letter is at \(letter), and the page says \(place)")
        }
    }

    @Test("A tap past the last letter of a paragraph doesn't ask about a highlight at its start")
    func aTapPastTheEndIsNotOnTheStart() async throws {
        let (harness, flat) = try await page(highlighting: ["The"])
        let lastLetter = try await box(of: try offset(of: "telegram", in: flat) + 7, in: harness)
        for (name, x) in [("the last letter's right half", lastLetter.maxX - 2), ("the space beside it", lastLetter.maxX + 60)] {
            let asked = try await question(at: CGPoint(x: x, y: lastLetter.midY), in: harness, flat)
            #expect(asked == nil, "\(name) asks about the highlight at the paragraph's start")
        }
    }

    /// A reader sees the color that is painted over the other, and the card a tap opens says a color by name, so it has to be
    /// that one's: until L207 it was the older highlight's. Of the colors here the page paints last the one whose first
    /// highlight comes last in the document's list, whichever of the two overlapping is the older, and of two in one color the
    /// two are one paint, so the later counts.
    @Test("Where highlights overlap, a tap is on the one whose color is drawn on top, over the same words too")
    func aTapIsOnTheColorTheReaderSees() async throws {
        for (name, marks, start, length, color) in [
            ("a word marked again inside a longer passage", [("The first cable", .blue), ("first", .pink)], "first", 5, "pink"),
            ("a longer passage marked over a word", [("first", .pink), ("The first cable", .blue)], "The", 15, "blue"),
            ("the same words marked twice", [("first", .green), ("first", .purple)], "first", 5, "purple"),
            // Pink is drawn before blue here, by the first of its highlights, so blue is on top though the pink word is newer.
            ("a color begun earlier elsewhere", [("telegram", .pink), ("The first cable", .blue), ("first", .pink)], "The", 15, "blue"),
            ("two in one color", [("The first cable", .teal), ("first", .teal)], "first", 5, "teal"),
        ] as [(String, [(String, DocumentHighlight.Color)], String, Int, String)] {
            let (harness, flat) = try await page(marking: marks.map { (words: $0.0, color: $0.1) })
            let letter = try await box(of: try offset(of: "first", in: flat), in: harness)
            let asked = try await question(at: CGPoint(x: letter.midX, y: letter.midY), in: harness, flat)
            let from = try offset(of: start, in: flat)
            #expect(asked?.start == from && asked?.end == from + length && asked?.color == color,
                    "\(name): \(asked.map { "\($0.start)–\($0.end) in \($0.color)" } ?? "nothing")")
        }
    }

    @Test("A tap's message needs the highlight's offsets and the letter's box, and says its color")
    func aMessageIsRead() {
        let box = ["x": 12.5, "y": 40, "w": 9, "h": 19.25]
        let tap = HighlightTap(body: ["startOffset": 3, "endOffset": 10, "color": "yellow", "rect": box])
        #expect(tap?.start == 3 && tap?.end == 10 && tap?.color == "yellow")
        #expect(HighlightTap(body: ["startOffset": 3, "endOffset": 10, "rect": box])?.color == "")
        #expect(tap?.rect == CGRect(x: 12.5, y: 40, width: 9, height: 19.25))
        #expect(HighlightTap(body: ["endOffset": 10, "rect": box]) == nil)
        #expect(HighlightTap(body: ["startOffset": 3, "rect": box]) == nil)
        #expect(HighlightTap(body: ["startOffset": 3, "endOffset": 10]) == nil)
    }
}

// MARK: - IndexEntryLandingWebKitTests

/// The index entry's landing (Lane 2 of `Planning/Editors-Annotations-Followups-2026-11-08.md`)
/// run in WebKit against the page the serializer writes: `FootnoteLandingTests` holds the script's
/// text, and this holds what it does, since a scroll that reads right and does nothing is the
/// failure #988 measured.
///
/// Version history:
///   1.0 — 2026-11-08: Lane 2 of the follow-ups plan
@Suite("Index entry landing — the script scrolls to the serializer's <li id=\"ix-…\"> in WebKit")
@MainActor
struct IndexEntryLandingWebKitTests {

    /// An index of eighty entries, the fiftieth carrying the id a "See" reference names, in a page
    /// taller than the harness's 600 pt.
    private func indexPage() -> String {
        let items = (1...80).map { n -> ListItemEntry in
            ListItemEntry(children: [.plainText("UI Test Index Entry \(n), \(n)")], id: n == 50 ? "in50" : nil)
        }
        let model = FRUSDocumentRenderModel(
            documentId: "index",
            bodyNodes: [.listBlock(type: nil, heading: nil, items: items, trailing: [])],
            footnotes: [])
        return HTMLTemplate.build(model: model, colorScheme: .light)
    }

    @Test("The script finds the entry, scrolls it into view and marks it arrived; a missing entry answers false")
    func landsOnTheEntry() async throws {
        let harness = OffsetEngineTestHarness()
        try await harness.load(indexPage())
        let before = try #require(try await harness.webView.evaluateJavaScript("window.scrollY") as? Double)
        #expect(before == 0)
        // The value is read first and the cast required after: Swift Testing calls
        // `#require(try await … as? Bool)` ambiguous (an optional to unwrap, or a Boolean to
        // check?) and warns, while `#require(value as? Bool)` over a plain name it reads as the
        // unwrap. R5 measured both spellings with the toolchain's macro (Xcode 27.2).
        let foundValue = try await harness.webView.evaluateJavaScript(
            #require(IndexEntryLanding.script(anchor: "in50")))
        let found = try #require(foundValue as? Bool)
        #expect(found)
        // The scroll crosses into the web content process; read it until it has moved, two
        // seconds at most (`env_wkwebview_harness_scroll_two_processes`).
        var after = 0.0
        for _ in 0..<20 {
            after = (try? await harness.webView.evaluateJavaScript("window.scrollY") as? Double) ?? 0
            if after > 0 { break }
            try await Task.sleep(for: .milliseconds(100))
        }
        #expect(after > 0, "the page did not scroll")
        let arrived = try await harness.webView.evaluateJavaScript(
            "(document.querySelector('li.ix-arrived') || {}).id || ''") as? String
        #expect(arrived == "ix-in50")
        #expect(try await harness.webView.evaluateJavaScript("window.FRUSRevealedFootnote") as? String == "ix-in50")
        let missing = try await harness.webView.evaluateJavaScript(
            #require(IndexEntryLanding.script(anchor: "in999"))) as? Bool
        #expect(missing == false)
    }

    /// An index of sixty short entries and then one far taller than the window, as De Long's in
    /// frus1873p1v1 is (his entry lists dozens of letters), with the id a "See" reference names.
    private func tallEntryPage() -> String {
        var items = (1...60).map { n -> ListItemEntry in
            ListItemEntry(children: [.plainText("UI Test Index Entry \(n), \(n)")], id: nil)
        }
        let letters = (1...90).map { n in
            ListItemEntry(children: [.plainText("to Mr. Fish, letter \(n) of the entry, \(500 + n)")], id: nil)
        }
        items.append(ListItemEntry(children: [
            .plainText("De Long, C. E.: "),
            .listBlock(type: nil, heading: nil, items: letters, trailing: []),
        ], id: "in32"))
        items += (61...80).map { ListItemEntry(children: [.plainText("UI Test Index Entry \($0), \($0)")], id: nil) }
        let model = FRUSDocumentRenderModel(
            documentId: "index",
            bodyNodes: [.listBlock(type: nil, heading: nil, items: items, trailing: [])],
            footnotes: [])
        return HTMLTemplate.build(model: model, colorScheme: .light)
    }

    /// R6a (F6): a "See" reference brings the entry's own first line into view, however tall the
    /// entry. The script centred the entry, and an entry taller than the window, as De Long's in
    /// frus1873p1v1's index, was centred on the middle of its letters with its name above the top of
    /// the window: measured on the real index page in this harness, the entry's top 592 pt above it.
    /// So *See … De Long* reached nothing a reader could recognise (R6, PD12, MC15, PH16).
    @Test("A See reference brings a tall entry's first line into view, not the middle of its letters (R6a, F6)")
    func landsOnATallEntrysFirstLine() async throws {
        let harness = OffsetEngineTestHarness()
        try await harness.load(tallEntryPage())
        let foundValue = try await harness.webView.evaluateJavaScript(
            #require(IndexEntryLanding.script(anchor: "in32")))
        #expect(try #require(foundValue as? Bool))
        var top = -1.0
        var height = 0.0
        for _ in 0..<20 {
            try await Task.sleep(for: .milliseconds(100))
            top = (try? await harness.webView.evaluateJavaScript(
                "document.getElementById('ix-in32').getBoundingClientRect().top") as? Double) ?? -1
            height = (try? await harness.webView.evaluateJavaScript("window.innerHeight") as? Double) ?? 0
            if top >= 0 && top < height { break }
        }
        let entryHeight = try await harness.webView.evaluateJavaScript(
            "document.getElementById('ix-in32').getBoundingClientRect().height") as? Double ?? 0
        #expect(entryHeight > height, "the fixture's entry is \(entryHeight) pt, not taller than the \(height) pt window")
        #expect(top >= 0 && top < height * 0.5, """
            After the landing the entry's first line is at \(top) pt in a \(height) pt window: a reader sees \
            the middle of its letters, not the entry a "See" reference names (R6a, F6).
            """)
    }
}

// MARK: - VoiceOverLandingTests

/// Where VoiceOver is once a link has led to a footnote or an index entry (row L217), or a row of the Research rail to a highlight
/// (L216). It isn't where a page is scrolled to, and it goes where the keyboard's focus goes. So with VoiceOver on, the entry, or
/// the paragraph that the highlight begins in, takes that as well.
/// Nothing here hears it: that was tried on an iPhone and an iPad.
///
/// Version history:
///   1.0 — 2027-01-01 (row L217): initial implementation
///   1.1 — 2027-01-02 (row L217): the page has the keyboard first, and VoiceOver that's still on a bar is taken along again
@Suite("With VoiceOver on, the footnote, index entry or highlight that the page goes to takes the keyboard's focus as well (L217)")
@MainActor
struct VoiceOverLandingTests {

    /// What a link leads to, by the id of its element.
    enum Landing: String, CaseIterable, Sendable {
        case footnote = "fnote-x-d1fn1"
        case indexEntry = "ix-in50"
        case highlight = "ix-in60"
    }

    /// An index of eighty entries with a footnote after it. What the page is asked to do later, it does once
    /// ``letTimePass(in:)`` says so.
    private static func page() async throws -> OffsetEngineTestHarness {
        let entries = (1...80).map { ListItemEntry(children: [.plainText("Entry \($0), \($0)")], id: "in\($0)") }
        let note = FRUSRenderNode.footnoteBody(id: "d1fn1", type: .footnote, printedNumber: "1", sequentialNumber: 1, displayLabel: "1",
                                               children: [.paragraph([.plainText("The note that a link leads to.")])])
        let model = FRUSDocumentRenderModel(
            documentId: "d1", bodyNodes: [.listBlock(type: nil, heading: nil, items: entries, trailing: [])], footnotes: [note])
        let harness = OffsetEngineTestHarness()
        try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light))
        _ = try await harness.webView.evaluateJavaScript("""
            window.later = []; window.setTimeout = act => window.later.push(act);
            window.taken = []; document.addEventListener("focusin", event => window.taken.push(event.target.id)); true
            """)
        return harness
    }

    /// Follows a link to `landing`, as the reader's view hands it on.
    private static func follow(_ landing: Landing, in harness: OffsetEngineTestHarness) async throws {
        let coordinator = harness.coordinator, isThere: Bool
        switch landing {
        case .footnote:
            coordinator.pendingFootnote = FootnoteReveal(followedTo: "d1fn1")
            isThere = await coordinator.revealFootnote(on: harness.webView)
        case .indexEntry:
            coordinator.pendingIndexEntry = IndexEntryReveal(anchor: "in50")
            isThere = await coordinator.revealIndexEntry(on: harness.webView)
        case .highlight:
            let words = try #require(try await harness.evaluateString("window.FRUSOffsets.flatText") as String?) as NSString
            let passage = words.range(of: "Entry 60"), highlight = DocumentHighlight(
                volumeId: "v1", documentId: "d1", startOffset: passage.location, endOffset: NSMaxRange(passage), renderingVersion: "now")
            coordinator.pendingHighlights = [highlight]
            coordinator.pendingHighlightReveal = HighlightReveal(id: highlight.id)
            isThere = await coordinator.revealHighlight(on: harness.webView)
        }
        try #require(isThere, "the page has no such entry")
    }

    /// Has the page do what it was asked to do later.
    private static func letTimePass(in harness: OffsetEngineTestHarness) async throws {
        _ = try await harness.webView.evaluateJavaScript("window.later.splice(0).forEach(act => act()); true")
    }

    /// Who has the keyboard's focus.
    private struct Focus: Decodable, Equatable {
        /// The id of the element that has it, or nothing.
        let at: String
        /// How many elements can take it that the Tab key passes by.
        let passedBy: Int
        /// Each element that has taken it, in order.
        let taken: [String]
    }

    private static func focus(in harness: OffsetEngineTestHarness) async throws -> Focus {
        let answer = try #require(try await harness.evaluateString("""
            JSON.stringify({ at: document.activeElement.id, passedBy: document.querySelectorAll('[tabindex="-1"]').length, taken: window.taken })
            """), "the page returned nothing")
        return try JSONDecoder().decode(Focus.self, from: Data(answer.utf8))
    }

    @Test("The entry takes the focus a moment later, each time its link is followed, and is as it was once that moves on", arguments: Landing.allCases)
    func entryTakesTheFocus(_ landing: Landing) async throws {
        let harness = try await Self.page(), entry = landing.rawValue
        harness.coordinator.isVoiceOverOn = { true }
        try await Self.follow(landing, in: harness)
        let atOnce = try await Self.focus(in: harness)
        #expect(atOnce == Focus(at: "", passedBy: 0, taken: []),
                "the entry doesn't wait, and a page that has just come up sends VoiceOver to the top of the screen after that")
        try await Self.letTimePass(in: harness)
        let once = try await Self.focus(in: harness)
        #expect(once == Focus(at: entry, passedBy: 1, taken: [entry]), "VoiceOver stays behind")
        try await Self.follow(landing, in: harness)
        try await Self.letTimePass(in: harness)
        let twice = try await Self.focus(in: harness)
        #expect(twice == Focus(at: entry, passedBy: 1, taken: [entry, entry]), "VoiceOver says nothing when the same link is followed again")
        _ = try await harness.webView.evaluateJavaScript("document.activeElement.blur(); true")
        let after = try await Self.focus(in: harness)
        #expect(after == Focus(at: "", passedBy: 0, taken: [entry, entry]), "the entry isn't as it was")
    }

    /// A page that a link has just opened doesn't have the keyboard, and an entry that takes the focus in it tells no one: VoiceOver
    /// stayed on *Back*. Every other test here passed while it did.
    @Test("The page has the keyboard by the time its entry asks for the focus, and with VoiceOver off it's left without", arguments: Landing.allCases)
    func pageHasTheKeyboard(_ landing: Landing) async throws {
        let harness = try await Self.page(), coordinator = harness.coordinator
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene), controller = UIViewController()
        window.rootViewController = controller
        window.makeKeyAndVisible()
        defer {
            window.isHidden = true
            window.rootViewController = nil
        }
        controller.view.addSubview(harness.webView)
        func hasTheKeyboard(after seconds: Double) async throws -> Bool {
            for _ in 0..<Int(seconds * 20) {
                if try await harness.webView.evaluateJavaScript("document.hasFocus()") as? Bool == true { return true }
                try await Task.sleep(for: .milliseconds(50))
            }
            return false
        }
        coordinator.isVoiceOverOn = { false }
        try await Self.follow(landing, in: harness)
        let without = try await hasTheKeyboard(after: 0.5)
        #expect(!without, "every reader's keyboard goes to the page, or it had it from the start and this says nothing")
        coordinator.isVoiceOverOn = { true }
        try await Self.follow(landing, in: harness)
        let with = try await hasTheKeyboard(after: 3)
        #expect(with, "the entry takes the focus in a page without the keyboard, and VoiceOver isn't told")
    }

    /// The page can lose the keyboard as it slides in, and VoiceOver is then left on a bar. It's asked for again, and no longer once
    /// VoiceOver is in the page, or for ever.
    @Test("While VoiceOver stands outside the page it's taken along again, twice at most", arguments: Landing.allCases)
    func takenAlongAgain(_ landing: Landing) async throws {
        let harness = try await Self.page(), coordinator = harness.coordinator
        let page = UIAccessibility.convertToScreenCoordinates(harness.webView.bounds, in: harness.webView)
        let back = CGRect(x: page.minX + 16, y: page.minY - 54, width: 44, height: 44)
        coordinator.isVoiceOverOn = { true }
        coordinator.voiceOverWaits = 10
        /// How often the entry takes the focus, with VoiceOver at each of these places in turn, and then at the last.
        func timesTaken(_ places: [CGRect?]) async throws -> Int {
            var left = places
            coordinator.voiceOverPlace = { left.count > 1 ? left.removeFirst() : left[0] }
            let before = try await Self.focus(in: harness).taken.count
            try await Self.follow(landing, in: harness)
            await coordinator.voiceOverTrip?.value
            try await Self.letTimePass(in: harness)
            return try await Self.focus(in: harness).taken.count - before
        }
        let inThePage = try await timesTaken([page]), nowhere = try await timesTaken([nil])
        #expect(inThePage == 1, "VoiceOver is in the page, and is moved from where a reader may have taken it")
        #expect(nowhere == 1, "the app isn't told where VoiceOver is")
        let late = try await timesTaken([back, page]), never = try await timesTaken([back])
        #expect(late == 2, "VoiceOver stands on the bar, and is left there")
        #expect(never == 3, "VoiceOver is called to the page again and again")
    }

    @Test("With VoiceOver off the keyboard's focus stays where it is", arguments: Landing.allCases)
    func keyboardStays(_ landing: Landing) async throws {
        let harness = try await Self.page()
        harness.coordinator.isVoiceOverOn = { false }
        try await Self.follow(landing, in: harness)
        try await Self.letTimePass(in: harness)
        let focus = try await Self.focus(in: harness)
        #expect(focus == Focus(at: "", passedBy: 0, taken: []), "every reader's keyboard goes to the page")
    }
}
