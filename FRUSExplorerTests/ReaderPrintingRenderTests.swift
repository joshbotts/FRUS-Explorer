// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import PDFKit
import SwiftUI
import Testing
import UIKit
import WebKit
@testable import FRUSExplorer

// MARK: - ReaderPrintingRenderTests

/// What the reader's page prints, in WebKit itself (row L207; the owner's answer 1084): the copy that `ReaderPrinting`'s script
/// adds to the page, the page beside it, and the paper. `ReaderPrintingTests` reads the copy's stylesheet.
///
/// Each test draws a document and its highlights as the reader does, with `HTMLTemplate.build` and `renderHighlights(on:)`. The
/// paper is the web view's own print formatter, drawn into a PDF. No iPhone or iPad prints a document, but WebKit lays its page
/// out for paper as it does for the Mac's *File ▸ Print…*, whose panel no test can open. `DocumentPrinter`, which opens it, is
/// walked in the hidden Mac copy.
///
/// Version history:
///   1.0 — 2026-12-31 (row L207): initial implementation
///   1.1 — 2026-12-31 (row L216; the owner's answer 1109): the line over a passage that needs review
///   1.2 — L212: a chart stays with its heading on paper, and no page ends on an attachment's label or heading
///   1.3 — L217: a table wider than the paper is whole, under text of its own size, and an attachment's rows keep their places
@Suite("The reader's page prints each highlight in its color, and stays as it was (L207)")
@MainActor
struct ReaderPrintingRenderTests {

    /// A document with what a highlight can cross: a person's name, a footnote's number, a line break, and an item's label.
    private static let fixture = """
    <div type="document" subtype="historical-document" n="7" xml:id="d7">
      <head>7. Telegram From the Embassy in France</head>
      <opener><dateline>Paris, October 22, 1962.</dateline></opener>
      <p>The Ambassador saw <persName corresp="#p_BG1">Bidault</persName> this morning<note n="1" xml:id="d7fn1">Not printed.</note> and spoke of the quarantine.<lb/>He asked for an early answer.</p>
      <p>Two matters remain: <list>
          <label>(1)</label>
          <item>the date of the meeting;</item>
          <label>(2)</label>
          <item>the text of the note.</item>
        </list></p>
      <p>The allies were told of it. No record of a reply has been found.</p>
    </div>
    """

    /// A passage in each of the seven colors, the first of them over a person's name.
    private static let sevenColors: [(words: String, color: HighlightColor)] = [
        ("The Ambassador saw Bidault", .yellow), ("spoke of the quarantine", .green), ("an early answer", .blue),
        ("the date of the meeting", .pink), ("the text of the note", .purple), ("The allies were told", .teal),
        ("No record of a reply", .gray)]

    /// The rendering version the page is drawn at.
    private static let version = "0123456789abcdef"

    /// The reader's page of the fixture, with a highlight on each of `marks`' words in its color, the oldest first. One whose
    /// words are in `stale` was made at another version, so it needs review.
    private static func page(marking marks: [(words: String, color: HighlightColor)], stale: Set<String> = [],
                             in scheme: ColorScheme = .light) async throws -> (harness: OffsetEngineTestHarness, flat: String) {
        let model = try await ListShapeFixtures.renderModel(fixture)
        let harness = OffsetEngineTestHarness(), flat = buildFlatText(from: model)
        harness.webView.frame.size.height = 200   // shorter than the page, so that a reader can be partway down it
        try await harness.load(HTMLTemplate.build(model: model, colorScheme: scheme))
        harness.coordinator.currentRenderingVersion = version
        harness.coordinator.pendingHighlights = try marks.map {
            try highlight($0.words, $0.color, in: flat, version: stale.contains($0.words) ? "an older version" : version)
        }
        await harness.coordinator.renderHighlights(on: harness.webView)
        return (harness, flat)
    }

    /// A highlight on `words`, which stand once in `flat`.
    private static func highlight(_ words: String, _ color: HighlightColor, in flat: String,
                                  version: String = version) throws -> DocumentHighlight {
        let found = flat.ranges(of: words)
        try #require(found.count == 1, "\"\(words)\" stands \(found.count) times in the text")
        let start = flat.utf16.distance(from: flat.utf16.startIndex, to: found[0].lowerBound)
        return DocumentHighlight(volumeId: "v1", documentId: "d7", startOffset: start, endOffset: start + words.utf16.count,
                                 colorTag: color.rawValue, renderingVersion: version)
    }

    /// The copy's marks, in order: each one's class and words.
    private static func marks(_ harness: OffsetEngineTestHarness) async throws -> [[String]] {
        let answer = try #require(try await harness.evaluateString("""
            JSON.stringify(Array.from(document.querySelectorAll('.frus-paper mark')).map(m => [m.className, m.textContent]))
            """), "the page returned nothing")
        return try JSONDecoder().decode([[String]].self, from: Data(answer.utf8))
    }

    /// Adds the copy, as `DocumentPrinter` does, and answers how many marks it has.
    @discardableResult
    private static func addCopy(to harness: OffsetEngineTestHarness) async throws -> Int? {
        try await harness.webView.callAsyncJavaScript("return await \(ReaderPrinting.script())",
                                                      arguments: [:], in: nil, contentWorld: .page) as? Int
    }

    /// Takes the copy away, and answers how many are left.
    private static let undo = ReaderPrinting.undoScript + "; '' + document.querySelectorAll('.frus-paper').length"

    // MARK: The marks

    /// On the screen WebKit tints every word that stands between a highlight's first letter and its last, an item's label too,
    /// which is no part of the text that a highlight's place counts, but not a footnote's number.
    @Test("The copy marks each highlight's words as the page shows them: a name, a line break and an item's label inside it, and no footnote's number")
    func eachHighlightsWordsAreMarked() async throws {
        let (harness, _) = try await Self.page(marking: [
            ("October 22, 1962", .purple), ("saw Bidault this morning and spoke", .yellow), ("quarantine.\nHe asked", .teal),
            ("date of the meeting;the text", .blue), ("The allies were told of it.", .gray)], stale: ["The allies were told of it."])
        let count = try await Self.addCopy(to: harness)
        #expect(try await Self.marks(harness) == [
            ["frus-purple", "October 22, 1962"],
            ["frus-yellow", "saw "], ["frus-yellow", "Bidault"], ["frus-yellow", " this morning"], ["frus-yellow", " and spoke"],
            ["frus-teal", "quarantine."], ["frus-teal", "He asked"],
            ["frus-blue", "date of the meeting;"], ["frus-blue", "(2)"], ["frus-blue", "the text"],
            // Needs review, so it's in the amber that the page has for it, whatever its color.
            ["frus-stale", "The allies were told of it."],
        ])
        #expect(count == 11, "the script answers \(count.map(String.init) ?? "nothing")")
        // The words are the page's, letter for letter, the footnote's number among them.
        #expect(try await harness.evaluateString("""
            document.querySelector('.frus-paper .frus-document').textContent === document.querySelector('.frus-document').textContent ? 'same' : 'different'
            """) == "same")
    }

    /// The screen lays one see-through tint over the other. Paper has the upper one alone, which is the color a tap there is on
    /// (`HighlightTapTests.aTapIsOnTheColorTheReaderSees`, whose cases these are).
    @Test("Where highlights overlap, the words print in the color that is drawn on top")
    func theUpperColorPrints() async throws {
        for (name, marks, printed) in [
            ("a word marked again inside a longer passage", [("The allies were told", .blue), ("allies", .pink)],
             [["frus-blue", "The "], ["frus-pink", "allies"], ["frus-blue", " were told"]]),
            ("a longer passage marked over a word", [("allies", .pink), ("The allies were told", .blue)],
             [["frus-blue", "The allies were told"]]),
            ("the same words marked twice", [("allies", .green), ("allies", .purple)], [["frus-purple", "allies"]]),
            // Pink is drawn before blue here, by the first of its highlights, so blue is on top though the pink word is newer.
            ("a color begun earlier elsewhere", [("early", .pink), ("The allies were told", .blue), ("allies", .pink)],
             [["frus-pink", "early"], ["frus-blue", "The allies were told"]]),
            ("two in one color", [("The allies were", .teal), ("were told", .teal)], [["frus-teal", "The allies were told"]]),
            ("one that begins inside another", [("The allies were", .green), ("were told", .gray)],
             [["frus-green", "The allies "], ["frus-gray", "were told"]]),
        ] as [(String, [(String, HighlightColor)], [[String]])] {
            let (harness, _) = try await Self.page(marking: marks.map { (words: $0.0, color: $0.1) })
            try await Self.addCopy(to: harness)
            let found = try await Self.marks(harness)
            #expect(found == printed, "\(name): \(found)")
        }
    }

    // MARK: The page beside the copy

    /// What the page is like: where its letters stand, which nodes they're in, what's selected, what's highlighted, and its place.
    private static let state = """
    (() => {
      const map = window.FRUSOffsets.charToNode, kept = window.kept || (window.kept = map.map(at => [at.node, at.node.nodeValue]));
      const letters = map.every((at, i) => at.node === kept[i][0] && at.node.nodeValue === kept[i][1] && at.node.isConnected);
      const drawn = Array.from(CSS.highlights.keys()).map(name => name + ': ' + Array.from(CSS.highlights.get(name)).map(range => range.toString()).join(' | '));
      return JSON.stringify([letters, window.scrollY, document.documentElement.scrollHeight, window.getSelection().toString(), drawn,
                             document.querySelectorAll('aside:popover-open').length]);
    })()
    """

    /// Scrolls the page `y` points down and waits until it stands there, three readings in a row, 50 ms apart, within five seconds.
    ///
    /// The scroll is made in the web view's own scroll view, where a finger makes it. With the page's `scrollTo`, sent straight after
    /// the load, this test failed in ten runs of twenty on 2027-01-01: the page said it was at the top, or it had said 40 and didn't
    /// stay as it was. A scroll crosses two processes, and until the scroll view has made one, it can put the page back (#1568).
    private static func scroll(_ harness: OffsetEngineTestHarness, to y: Int) async throws {
        let view = harness.webView.scrollView
        var readings = 0
        for _ in 0..<100 where readings < 3 {
            if view.contentOffset.y != CGFloat(y) { view.setContentOffset(CGPoint(x: 0, y: y), animated: false) }
            try await Task.sleep(for: .milliseconds(50))
            let isThere = try await harness.evaluateString("'' + window.scrollY") == "\(y)" && view.contentOffset.y == CGFloat(y)
            readings = isThere ? readings + 1 : 0
        }
    }

    /// The owner's answer 1084: the page is as it was afterwards. It is so all along, since a reader can wait at the print panel
    /// for as long as they like, and a highlight made in another window is drawn on the page behind it.
    @Test("The page keeps its letters, its place, a selection, its highlights and an open note, while the copy is there and once it's gone")
    func thePageStaysAsItWas() async throws {
        let (harness, flat) = try await Self.page(marking: Self.sevenColors)
        try await Self.scroll(harness, to: 40)
        let selected = try await harness.selectionPayload {
            _ = try await harness.evaluateString("""
                (() => {
                  document.querySelector('aside[popover]').showPopover();
                  const range = buildRanges(\(flat.utf16.count - 20), \(flat.utf16.count - 5))[0];
                  window.getSelection().removeAllRanges();
                  window.getSelection().addRange(range);
                  return 'selected';
                })()
                """)
        }
        try #require(selected?.start == flat.utf16.count - 20 && selected?.end == flat.utf16.count - 5)
        let before = try #require(try await harness.evaluateString(Self.state))
        try #require(before.contains("frus-teal: The allies were told"), "the page draws no highlights: \(before)")
        #expect(before.hasPrefix("[true,40,"), "the reader isn't partway down the page: \(before)")

        try await Self.addCopy(to: harness)
        let beside = try await harness.evaluateString(Self.state)
        #expect(beside == before, "the page changed when the copy came")

        // Run again, the script makes the one copy anew.
        try await Self.addCopy(to: harness)
        #expect(try await harness.evaluateString("'' + document.querySelectorAll('.frus-paper').length") == "1")
        #expect(try await Self.marks(harness).count == 8, "seven passages, one with a name in it")

        // A selection made beside the copy is read at the right letters, so a highlight made of it stands on them.
        let words = try Self.highlight("asked for", .gray, in: flat)
        let meanwhile = try await harness.selectionPayload {
            _ = try await harness.evaluateString("""
                (() => {
                  window.getSelection().removeAllRanges();
                  window.getSelection().addRange(buildRanges(\(words.startOffset), \(words.endOffset))[0]);
                  return 'selected';
                })()
                """)
        }
        #expect(meanwhile?.start == words.startOffset && meanwhile?.end == words.endOffset && meanwhile?.text == "asked for")
        harness.coordinator.pendingHighlights.append(words)
        await harness.coordinator.renderHighlights(on: harness.webView)
        #expect(try await harness.evaluateString(Self.state)?.contains("frus-gray: No record of a reply | asked for") == true)

        // And once it's gone, the page has nothing of it and is otherwise the same.
        let last = try await harness.evaluateString(Self.state)
        for when in ["when the copy went", "though there was no copy"] {
            #expect(try await harness.evaluateString(Self.undo) == "0")
            let after = try await harness.evaluateString(Self.state)
            #expect(after == last, "the page changed \(when)")
        }
    }

    // MARK: The paper

    /// US Letter with one-inch margins.
    private final class LetterPages: UIPrintPageRenderer {
        override var paperRect: CGRect { CGRect(x: 0, y: 0, width: 612, height: 792) }
        override var printableRect: CGRect { paperRect.insetBy(dx: 72, dy: 72) }
    }

    /// A printed page's pixels, two to a point, over white.
    private struct Sheet: Equatable {
        /// Red, green, blue and an unused byte for each pixel.
        let pixels: [UInt8]

        /// How many pixels are the color `hex`, each channel to within 1.
        func count(of hex: String) throws -> Int {
            let color = try #require(Int(hex, radix: 16)), channels = [color >> 16 & 255, color >> 8 & 255, color & 255]
            return stride(from: 0, to: pixels.count, by: 4).count { at in
                (0..<3).allSatisfy { abs(Int(pixels[at + $0]) - channels[$0]) <= 1 }
            }
        }
    }

    /// The page as `harness`'s web view prints it: its own print formatter, drawn into a PDF, whose one page is drawn over white.
    private static func paper(_ harness: OffsetEngineTestHarness) throws -> Sheet {
        let pdf = try pdf(harness)
        try #require(pdf.pageCount == 1, "the document prints on \(pdf.pageCount) pages")
        return try sheet(#require(pdf.page(at: 0)))
    }

    /// The pages that `harness`'s web view prints, by its own print formatter.
    private static func pdf(_ harness: OffsetEngineTestHarness) throws -> PDFDocument {
        let pages = LetterPages()
        pages.addPrintFormatter(harness.webView.viewPrintFormatter(), startingAtPageAt: 0)
        let count = pages.numberOfPages
        pages.prepare(forDrawingPages: NSRange(location: 0, length: count))
        let data = UIGraphicsPDFRenderer(bounds: pages.paperRect).pdfData { context in
            for index in 0..<count {
                context.beginPage()
                pages.drawPage(at: index, in: pages.paperRect)
            }
        }
        return try #require(PDFDocument(data: data))
    }

    /// `page`, drawn over white.
    private static func sheet(_ page: PDFPage) throws -> Sheet {
        let page = try #require(page.pageRef)
        let width = 612 * 2, height = 792 * 2, colors = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let context = try #require(CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                                             space: colors, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        context.setFillColor(gray: 1, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.scaleBy(x: 2, y: 2)
        context.drawPDFPage(page)
        let bytes = try #require(context.data)
        return Sheet(pixels: Array(UnsafeRawBufferPointer(start: bytes, count: width * 4 * height)))
    }

    /// Measured on the Mac first, with the operation that `DocumentPrinter` runs: none of a highlight's color without the copy,
    /// and with it from 2,981 pixels of the blue to 5,111 of the yellow; and no black, then 3,874 pixels of it.
    @Test("Paper has each highlight in the color a collection's PDF has it in, with black words over it, and none of them without the copy")
    func paperHasEveryColor() async throws {
        let (harness, _) = try await Self.page(marking: Self.sevenColors)
        let name = "00796B", black = "000000"
        let bare = try Self.paper(harness)
        for color in HighlightColor.allCases {
            // The day WebKit prints a page's highlights itself, this says so, and the copy may no longer be needed for them.
            #expect(try bare.count(of: color.tint.onWhiteHex) < 20, "WebKit prints \(color) by itself")
        }
        #expect(try bare.count(of: name) > 50, "the person's name has another color")

        try await Self.addCopy(to: harness)
        let marked = try Self.paper(harness)
        for color in HighlightColor.allCases {
            let count = try marked.count(of: color.tint.onWhiteHex)
            #expect(count > 1_000, "\(color) is \(count) pixels of the paper")
        }
        // The words over a highlight are black, the person's name among them, where the rest of the text is 85% of it.
        #expect(try bare.count(of: black) == 0 && marked.count(of: black) > 1_000)
        #expect(try marked.count(of: name) == 0, "the person's name keeps its color over the highlight")

        #expect(try await harness.evaluateString(Self.undo) == "0")
        #expect(try Self.paper(harness) == bare, "the paper isn't what it was once the copy is gone")
    }

    /// The owner's answer 1109. The words are in the amber, whatever color the reader gave them.
    @Test("A passage that needs review is on the paper in its amber, with the line over its words")
    func aPassageThatNeedsReviewPrintsWithItsLine() async throws {
        let words = "The allies were told of it.", line = "A84F00"
        for (stale, name) in [([], "one that doesn't"), ([words], "one that needs review")] as [(Set<String>, String)] {
            let (harness, _) = try await Self.page(marking: [(words: words, color: .blue)], stale: stale)
            try await Self.addCopy(to: harness)
            let paper = try Self.paper(harness)
            let amber = try paper.count(of: HighlightTint.needsReview.onWhiteHex), blue = try paper.count(of: HighlightColor.blue.tint.onWhiteHex)
            #expect(stale.isEmpty ? amber < 20 && blue > 1_000 : amber > 1_000 && blue < 20, "\(name): \(amber) pixels of amber, \(blue) of blue")
            // The words are about 170 points long, and the line 2 points thick, four pixels here.
            let drawn = try paper.count(of: line)
            #expect(stale.isEmpty ? drawn == 0 : drawn > 300, "\(name): \(drawn) pixels of the line")
        }
    }

    /// WebKit leaves the dark background off the paper, and printed the dark page's text at 2.05 to 1 on white.
    @Test("A page in the dark prints as the page in the light does, pixel for pixel, and so does one with no highlights")
    func aDarkPagePrintsAsALightOne() async throws {
        for marks in [Self.sevenColors, []] {
            let light = try await Self.page(marking: marks).harness, dark = try await Self.page(marking: marks, in: .dark).harness
            let plain = try Self.paper(light)
            #expect(try Self.paper(dark) != plain, "WebKit prints the dark page as the light one by itself")
            for harness in [light, dark] { try await Self.addCopy(to: harness) }
            let paper = try Self.paper(light)
            #expect(try Self.paper(dark) == paper, "\(marks.count) highlights")
            // With no highlight, the light page's copy prints as the page itself does.
            if marks.isEmpty { #expect(paper == plain) }
        }
    }

    /// A document can be printed while its images are still coming. The copy asks for each of them again, and the paper had none
    /// of the four charts of `frus1977-80v04` d95 when it was printed the moment its text was there, from the copy or without it.
    @Test("An image that's still coming to the page is on the paper")
    func anImageStillComingIsPrinted() async throws {
        try await FigureTestImages.withLibrary { library in
            try FigureTestImages.seedVolume("frus1946v01", in: library)
            #expect(library.store(try FigureTestImages.png(width: 200, height: 120, red: 1, green: 0, blue: 1),
                                  volumeId: "frus1946v01", fileName: "figure_1162.png"))
            let model = try await ListShapeFixtures.renderModel("""
                <div type="document" n="1" xml:id="d1"><p>See the map.</p><figure><head>Map 1</head><graphic url="figure_1162"/></figure></div>
                """, converter: ASTToRenderNodeConverter(volumeId: "frus1946v01"))
            let harness = OffsetEngineTestHarness(figureImages: FigureImageStore(library: library))
            try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light))
            // The page asks for its image again, as it does for one that has just been fetched, and the copy is made at once.
            // The copy's images are read in the turn the script ends in: a moment later they'd have come by themselves.
            let widths = try await harness.webView.callAsyncJavaScript("""
                const map = document.querySelector('img');
                map.src += '?retry=1';
                if (map.complete) { throw new Error('the image was there already'); }
                await \(ReaderPrinting.script());
                return Array.from(document.querySelectorAll('.frus-paper img')).map(image => image.naturalWidth);
                """, arguments: [:], in: nil, contentWorld: .page) as? [Int]
            #expect(widths == [200], "the copy's image isn't there when the panel opens: \(widths ?? [])")
            #expect(try Self.paper(harness).count(of: "FF00FF") > 10_000, "the map isn't on the paper")
        }
    }

    /// L217: a table wider than the paper lost its last columns, and every word around it was as small as WebKit had made the page for
    /// it. A list in *1891* has a table of 20 columns, of which 10 were on the paper, under text of 7 points.
    @Test("On paper a table of 24 columns is whole, and the text around it is as large as where there's no table (L217)")
    func aWideTableIsWhole() async throws {
        let columns = (0..<24).map { "Column" + String(UnicodeScalar(UInt8(65 + $0))) }
        let row = "<row>" + columns.map { "<cell>\($0)</cell>" }.joined() + "</row>"
        /// The words on the paper with no space between them, and how wide the line over the table is there.
        func printed(_ table: String) async throws -> (letters: String, line: CGFloat) {
            let model = try await ListShapeFixtures.renderModel(
                "<div type=\"document\" n=\"1\" xml:id=\"d1\"><head>1. Memorandum</head><p>Before the table.</p>\(table)<p>After it.</p></div>")
            let harness = OffsetEngineTestHarness()
            try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light))
            try await Self.addCopy(to: harness)
            let pdf = try Self.pdf(harness)
            let line = try #require(pdf.findString("Before the table.", withOptions: []).first), page = try #require(line.pages.first)
            return ((pdf.string ?? "").filter { !$0.isWhitespace }, line.bounds(for: page).width)
        }
        let without = try await printed(""), with = try await printed("<table>\(row)\(row)\(row)</table>")
        for column in columns { #expect(with.letters.ranges(of: column).count == 3, "\(column) is on the paper \(with.letters.ranges(of: column).count) times of 3") }
        #expect(abs(with.line - without.line) < 0.5, "the line over the table is \(with.line) points wide, and \(without.line) with no table")
    }

    /// L217, where it meets L212's rule that an attachment which fits on a page is whole. WebKit leaves room between two rows of a table
    /// where a page ends, and the attachment then goes to the next page. What fits a wide table to the paper is a size container, and in
    /// one the room stayed. This row had put every table in one: on this paper three of these twelve, in hidden WebKit, had two rows up to
    /// 16 points further apart than the rest. The wide table here is in one still, and the twelve aren't. Each text before them is
    /// three lines longer than the last, so they stand at every height.
    @Test("On paper the rows of an attachment's table are as close together as anywhere, wherever the text before it ends (L217)")
    func anAttachmentsRowsKeepTheirPlaces() async throws {
        let wide = "<row>" + (0..<24).map { "<cell>Column" + String(UnicodeScalar(UInt8(65 + $0))) + "</cell>" }.joined() + "</row>"
        let parts = (1...12).map { number in
            (number == 6 ? "<table>\(wide)\(wide)</table>" : "")
                + "<p>" + (1...number * 3).map { "Line \($0) of text \(number)." }.joined(separator: "<lb/>") + "</p>"
                + "<frus:attachment><head>Table \(number)</head><table>"
                + (1...20).map { "<row><cell>Row \($0) of \(number)</cell></row>" }.joined() + "</table></frus:attachment>"
        }.joined()
        let model = try await ListShapeFixtures.renderModel(
            "<div type=\"document\" n=\"1\" xml:id=\"d1\"><head>1. Memorandum</head>\(parts)</div>")
        let harness = OffsetEngineTestHarness()
        try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light))
        try await Self.addCopy(to: harness)
        let pdf = try Self.pdf(harness)

        var rows: [Int: [(page: Int, top: CGFloat)]] = [:], moved = 0
        for index in 0..<pdf.pageCount {
            let page = try #require(pdf.page(at: index))
            let lines = (page.selection(for: page.bounds(for: .mediaBox))?.selectionsByLine() ?? [])
                .map { (words: ($0.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines), top: $0.bounds(for: page).maxY) }
                .filter { !$0.words.isEmpty }.sorted { $0.top > $1.top }
            if lines.first?.words.hasPrefix("Table ") == true { moved += 1 }
            for line in lines {
                guard let found = line.words.wholeMatch(of: /Row \d+ of (\d+)/), let number = Int(found.1) else { continue }
                rows[number, default: []].append((index + 1, line.top))
            }
        }
        // A table that stays where it first stands says nothing.
        try #require(rows.count == 12 && moved >= 4, "\(rows.count) tables, and \(moved) of them went to the next page")
        for (number, places) in rows.sorted(by: { $0.key < $1.key }) {
            let steps = zip(places, places.dropFirst()).map { $0.top - $1.top }, pages = Set(places.map(\.page))
            let most = try #require(steps.max()), least = try #require(steps.min())
            #expect(places.count == 20 && pages.count == 1 && most - least < 0.6,
                    "table \(number): \(places.count) rows of 20, on pages \(pages.sorted()), from \(least) to \(most) points apart")
        }
    }

    /// L212: the charts of `frus1977-80v04` d95 are attachments of their own, each with its label, its heading and a date over it,
    /// and those stood at a page's foot with the chart on the next. Here each of 18 begins two lines lower than the one before,
    /// under a page's worth of text or less, and the last attachment is longer than a page, so it can't be kept whole.
    @Test("On paper each chart is on its heading's page, and no page ends on an attachment's label or heading, wherever they fall (L212)")
    func aChartStaysWithItsHeading() async throws {
        try await FigureTestImages.withLibrary { library in
            try FigureTestImages.seedVolume("frus1946v01", in: library)
            #expect(library.store(try FigureTestImages.png(width: 300, height: 200, red: 1, green: 0, blue: 1),
                                  volumeId: "frus1946v01", fileName: "figure_1162.png"))
            func lines(_ count: Int, of name: String) -> String {
                "<p>" + (1...count).map { "Line \($0) of \(name)." }.joined(separator: "<lb/>") + "</p>"
            }
            func attachment(_ name: String, _ content: String) -> String {
                "<frus:attachment><note rend=\"inline\"><hi rend=\"strong\">Tab \(name)</hi></note><head>Paper Prepared in the Council</head>"
                    + "<opener><dateline>Washington, undated</dateline></opener>\(content)</frus:attachment>"
            }
            let charts = (1...18).map { number in
                lines(number * 2, of: "text \(number)")
                    + attachment("\(number)", "<figure><head>CHART \(number)</head><graphic url=\"figure_1162\"/></figure>")
            }.joined()
            let long = (1...6).map { lines(30 + $0 * 2, of: "text \(30 + $0)") + attachment("L\($0)", lines(60, of: "paper \($0)")) }.joined()
            let model = try await ListShapeFixtures.renderModel(
                "<div type=\"document\" n=\"1\" xml:id=\"d1\"><head>1. Memorandum</head>\(charts)\(long)</div>",
                converter: ASTToRenderNodeConverter(volumeId: "frus1946v01"))
            let harness = OffsetEngineTestHarness(figureImages: FigureImageStore(library: library))
            try await harness.load(HTMLTemplate.build(model: model, colorScheme: .light))
            try await Self.addCopy(to: harness)
            let pdf = try Self.pdf(harness)

            var titles = 0, whole: [Int] = [], apart: [String] = [], stranded: [String] = []
            for index in 0..<pdf.pageCount {
                let page = try #require(pdf.page(at: index))
                let words = (page.selection(for: page.bounds(for: .mediaBox))?.selectionsByLine() ?? [])
                    .map { (words: ($0.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines), top: $0.bounds(for: page).maxY) }
                    .filter { !$0.words.isEmpty }.sorted { $0.top > $1.top }.map(\.words)
                let named = words.count { $0.hasPrefix("CHART ") }, pixels = try Self.sheet(page).count(of: "FF00FF")
                titles += named
                if named == 1 { whole.append(pixels) }
                if (named == 0) != (pixels == 0) { apart.append("page \(index + 1): \(named) titles, \(pixels) pixels of a chart") }
                if let last = words.last, last.hasPrefix("Tab ") || last.hasPrefix("Paper Prepared") { stranded.append(last) }
            }
            #expect(titles == 18 && pdf.pageCount > 24, "\(titles) charts' titles on \(pdf.pageCount) pages")
            #expect(apart.isEmpty, "\(apart)")
            // Every chart alone on its page is the whole of one.
            #expect(whole.allSatisfy { $0 > 9_000 && abs($0 - whole[0]) < whole[0] / 50 }, "\(whole)")
            #expect(stranded.isEmpty, "\(stranded.count) pages end on \(stranded)")
        }
    }
}
