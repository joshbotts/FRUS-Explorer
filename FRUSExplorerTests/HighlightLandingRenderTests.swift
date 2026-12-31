// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
import UIKit
import WebKit
@testable import FRUSExplorer

// MARK: - HighlightLandingRenderTests

/// Where a row of the Research rail's highlights brings the reader, in WebKit itself (row L216): the page after the kit's
/// `HighlightLanding` script, asked for as the reader's web view asks (`_FRUSWebViewCoordinator.revealHighlight(on:)`).
/// `HighlightLandingTests` reads the script's text.
///
/// Version history:
///   1.0 — 2026-12-31 (row L216): initial implementation
@Suite("A highlight's row brings the reader to its passage (L216)")
@MainActor
struct HighlightLandingRenderTests {

    // MARK: The page

    /// Sixty paragraphs, a footnote after the last, and a table of eight columns between the fortieth and the forty-first.
    private static let fixture: String = {
        let words = (1...60).map { n in
            (n == 60 ? "<p>Paragraph \(n) of the telegram<note n=\"1\" xml:id=\"d9fn1\">Not printed.</note> ends it.</p>"
                     : "<p>Paragraph \(n) of the telegram stands on a line or two of the page.</p>")
                + (n == 40 ? "<table><row>\((1...8).map { "<cell>Representatives\($0)</cell>" }.joined())</row></table>" : "")
        }
        return "<div type=\"document\" subtype=\"historical-document\" n=\"9\" xml:id=\"d9\"><head>9. A Long Telegram</head>\(words.joined())</div>"
    }()

    /// The page of the fixture, 320 points wide and 500 high, with a highlight on each of `passages`, the oldest first.
    ///
    /// - Parameters:
    ///   - landed: Words that the page begins at, 40 points down the window, as one that's drawn again does (`ReaderPlace`).
    ///   - boxesTables: Whether each table is in a box that slides by itself, as in both readers since L201.
    private static func page(highlighting passages: [String], landingOn landed: String? = nil,
                             boxesTables: Bool = false) async throws -> (harness: OffsetEngineTestHarness, made: [DocumentHighlight]) {
        let model = try await ListShapeFixtures.renderModel(fixture), flat = buildFlatText(from: model) as NSString
        let (harness, made) = try reader(of: model, highlighting: passages)
        let place = landed.map { "{ \"offset\": \(flat.range(of: $0).location), \"top\": 40 }" }
        try await harness.load(ReaderPlace.page(HTMLTemplate.build(model: model, colorScheme: .light, boxesTables: boxesTables), landingOn: place))
        await harness.coordinator.renderHighlights(on: harness.webView)
        return (harness, made)
    }

    /// The reader's web view before its page has come, 320 points wide and 500 high, with a highlight on each of `passages`.
    private static func reader(of model: FRUSDocumentRenderModel,
                               highlighting passages: [String]) throws -> (harness: OffsetEngineTestHarness, made: [DocumentHighlight]) {
        let flat = buildFlatText(from: model) as NSString
        let made = try passages.map { words in
            let range = flat.range(of: words)
            try #require(range.location != NSNotFound, "\"\(words)\" isn't in the text")
            return DocumentHighlight(volumeId: "v1", documentId: "d9", startOffset: range.location, endOffset: NSMaxRange(range),
                                     selectedText: words, renderingVersion: "now")
        }
        let harness = OffsetEngineTestHarness()
        harness.webView.frame.size = CGSize(width: 320, height: 500)
        harness.coordinator.currentRenderingVersion = "now"
        harness.coordinator.pendingHighlights = made
        return (harness, made)
    }

    /// The page as it stands: how far it's scrolled, where a passage is in the window, and what the landing leaves.
    private struct Place: Decodable {
        var scrollX = 0.0, scrollY = 0.0, width = 0.0, height = 0.0
        /// The passage's box, from the window's corner.
        var left = 0.0, top = 0.0, right = 0.0
        /// How many washes there are, and the corners of the last.
        var washes = 0, washTop = 0.0, washLeft = 0.0
        /// The wash's animation, by name.
        var fade = ""
        /// How many letters the offset engine has a place for, and how tall the page is.
        var letters = 0, pageHeight = 0.0
    }

    /// Reads ``Place`` for a highlight's passage.
    private static func place(of highlight: DocumentHighlight, in harness: OffsetEngineTestHarness) async throws -> Place {
        let answer = try #require(try await harness.evaluateString("""
            (() => {
              const passage = buildRanges(\(highlight.startOffset), \(highlight.endOffset))[0].getBoundingClientRect();
              const washes = document.querySelectorAll('.\(HighlightLanding.washClass) > div'), last = washes[washes.length - 1];
              const wash = last ? last.getBoundingClientRect() : { top: 0, left: 0 };
              return JSON.stringify({ scrollX, scrollY, width: innerWidth, height: innerHeight,
                left: passage.left, top: passage.top, right: passage.right, washes: washes.length, washTop: wash.top, washLeft: wash.left,
                fade: last ? getComputedStyle(last).animationName : '', letters: window.FRUSOffsets.charToNode.length,
                pageHeight: document.documentElement.scrollHeight });
            })()
            """), "the page returned nothing")
        return try JSONDecoder().decode(Place.self, from: Data(answer.utf8))
    }

    /// Asks for a highlight, and waits until the page has come to rest at it.
    private static func goTo(_ highlight: DocumentHighlight,
                             in harness: OffsetEngineTestHarness) async throws -> (found: Bool, place: Place) {
        harness.coordinator.pendingHighlightReveal = HighlightReveal(id: highlight.id)
        let found = await harness.coordinator.revealHighlight(on: harness.webView)
        return (found, try await rest(at: highlight, in: harness))
    }

    /// Waits until a highlight's passage stands 30% down the window and the page has come to rest, or three seconds. The scroll
    /// is the web content process's, so the page is read until then.
    private static func rest(at highlight: DocumentHighlight, in harness: OffsetEngineTestHarness) async throws -> Place {
        var now = try await Self.place(of: highlight, in: harness)
        for _ in 0..<30 {
            let before = now
            try await Task.sleep(for: .milliseconds(100))
            now = try await Self.place(of: highlight, in: harness)
            if (now.scrollX, now.scrollY) == (before.scrollX, before.scrollY), abs(now.top - now.height * 0.3) <= 2 { break }
        }
        return now
    }

    // MARK: The landing

    @Test("The passage's first line stands 30% down the window, on a wash, and no letter of the page has moved")
    func landsOnThePassage() async throws {
        let (harness, made) = try await Self.page(highlighting: ["Paragraph 30 of the telegram stands"])
        let before = try await Self.place(of: made[0], in: harness)
        #expect(before.scrollY == 0 && before.top > before.height && before.washes == 0, "the fixture's passage is on the first screen: \(before)")
        let (found, after) = try await Self.goTo(made[0], in: harness)
        #expect(found)
        #expect(abs(after.top - after.height * 0.3) <= 2, "the passage stands \(after.top) down a window of \(after.height)")
        #expect(after.washes == 1 && abs(after.washTop - (after.top - 5)) <= 1 && abs(after.washLeft - (after.left - 6)) <= 1,
                "the wash isn't where the passage is: \(after)")
        #expect(after.fade == "fn-arrived-flash")
        #expect(after.letters == before.letters && after.pageHeight == before.pageHeight, "the page changed: \(before) then \(after)")
        var washes = after.washes
        for _ in 0..<40 where washes > 0 {
            try await Task.sleep(for: .milliseconds(100))
            washes = try await Self.place(of: made[0], in: harness).washes
        }
        #expect(washes == 0, "the wash is still there after four seconds")
    }

    /// The reader scrolls away and chooses the row again; *Move Here* gives a highlight other places; and a view that's handed
    /// another document still has the last one's choice for a moment.
    @Test("A highlight is found by its id, at the places it has now, once for each choice of its row, and only among the page's own")
    func highlightIsFoundByItsId() async throws {
        let (harness, made) = try await Self.page(highlighting: ["Paragraph 20 of the telegram", "Paragraph 50 of the telegram"])
        #expect(try await Self.goTo(made[1], in: harness).found)
        // The same choice isn't answered twice, however often the view is updated.
        _ = try await harness.webView.evaluateJavaScript("window.scrollTo(0, 0)")
        #expect(await harness.coordinator.revealHighlight(on: harness.webView) == false)
        #expect(try await Self.place(of: made[1], in: harness).scrollY == 0)
        let again = try await Self.goTo(made[1], in: harness)
        #expect(again.found && again.place.scrollY > 0)
        // Its places as they are now.
        made[1].startOffset = made[0].startOffset
        made[1].endOffset = made[0].endOffset
        let moved = try await Self.goTo(made[1], in: harness)
        #expect(moved.found && moved.place.scrollY < again.place.scrollY && abs(moved.place.top - moved.place.height * 0.3) <= 2)
        // One that isn't the page's.
        let elsewhere = HighlightReveal(id: UUID())
        harness.coordinator.pendingHighlightReveal = elsewhere
        #expect(await harness.coordinator.revealHighlight(on: harness.webView) == false)
        #expect(try await Self.place(of: made[1], in: harness).scrollY == moved.place.scrollY, "the page moved for another document's highlight")
        #expect(harness.coordinator.lastHighlightReveal == elsewhere, "it would be looked for at every update")
    }

    /// The rail opens while its document is still being read, and where the volume isn't on the device, so a row can be chosen
    /// before there's a page. A view asks for it at once, which finds nothing, and again when WebKit says that the page has come.
    @Test("A row chosen before the page is there brings the reader to its passage once the page has loaded")
    func rowChosenBeforeThePage() async throws {
        let model = try await ListShapeFixtures.renderModel(Self.fixture)
        let (harness, made) = try Self.reader(of: model, highlighting: ["Paragraph 30 of the telegram"])
        harness.coordinator.pendingHighlightReveal = HighlightReveal(id: made[0].id)
        harness.webView.loadHTMLString(HTMLTemplate.build(model: model, colorScheme: .light), baseURL: nil)
        await harness.coordinator.revealHighlight(on: harness.webView)
        for _ in 0..<100 where harness.webView.isLoading { try await Task.sleep(for: .milliseconds(50)) }
        try #require(!harness.webView.isLoading, "the page hasn't loaded in five seconds")
        harness.coordinator.webView(harness.webView, didFinish: nil)
        let place = try await Self.rest(at: made[0], in: harness)
        #expect(place.scrollY > 0 && abs(place.top - place.height * 0.3) <= 2, "the choice was lost: \(place)")
    }

    /// A highlight made against a longer text than the document has now.
    @Test("Places past the text's end answer false, and nothing moves", arguments: [(900_000, 900_020), (40, 40), (40, 20), (-4, 9)])
    func placesThatArentInTheText(start: Int, end: Int) async throws {
        let (harness, made) = try await Self.page(highlighting: ["Paragraph 30 of the telegram"])
        let answer = try await harness.webView.evaluateJavaScript(HighlightLanding.script(start: start, end: end))
        #expect(try #require(answer as? Bool) == false)
        let place = try await Self.place(of: made[0], in: harness)
        #expect(place.scrollY == 0 && place.scrollX == 0 && place.washes == 0)
    }

    /// A table wider than the page slides in a box of its own in both readers (L201), and slides the page with it where a host has
    /// no boxes, as the web edition's page has none.
    @Test("In a table wider than the page the passage comes into sight sideways too, by whatever slides", arguments: [false, true])
    func passageInAWideTable(isBoxed: Bool) async throws {
        let (harness, made) = try await Self.page(highlighting: ["Representatives8", "Representatives1"], boxesTables: isBoxed)
        let before = try await Self.place(of: made[0], in: harness)
        #expect(before.left > before.width, "the fixture's last column is in sight already: \(before)")
        let last = try await Self.goTo(made[0], in: harness).place
        #expect(last.left >= 0 && last.right <= last.width, "the last column is out of sight: \(last)")
        #expect((last.scrollX > 0) == !isBoxed, "the wrong thing slid: \(last)")
        // And back to the first.
        let first = try await Self.goTo(made[1], in: harness).place
        #expect(first.left >= 0 && first.right <= first.width, "the first column is out of sight: \(first)")
    }

    // MARK: What it leaves

    /// An image that comes late brings back the footnote that the reader came for (`FRUSURLSchemeHandler.figureRetryScript`).
    @Test("A reader who came for a footnote and then chose a highlight isn't taken back to the footnote")
    func footnoteIsLetGo() async throws {
        let (harness, made) = try await Self.page(highlighting: ["Paragraph 20 of the telegram"])
        let held = "String(window.\(FootnoteLanding.revealedGlobal))"
        harness.coordinator.pendingFootnoteAnchor = "d9fn1"
        #expect(await harness.coordinator.revealFootnote(on: harness.webView))
        #expect(try await harness.evaluateString(held) == "fnote-x-d9fn1")
        #expect(try await Self.goTo(made[0], in: harness).found)
        #expect(try await harness.evaluateString(held) == "null")
    }

    /// A page that's drawn again, as for a larger text size, lands where the reader was as its text comes, and once more when its
    /// images are in, which can be seconds later.
    @Test("A reader who chose a highlight while a page drawn again was still coming isn't taken back to where they were")
    func placeIsLetGo() async throws {
        let (harness, made) = try await Self.page(highlighting: ["Paragraph 50 of the telegram"], landingOn: "Paragraph 20 of")
        let landed = try await Self.place(of: made[0], in: harness).scrollY
        #expect(landed > 0, "the page doesn't begin at the reader's place")
        /// The page's images come in.
        func imagesAreIn() async throws -> Double {
            _ = try await harness.webView.evaluateJavaScript("window.dispatchEvent(new Event('load')); true")
            return try await Self.place(of: made[0], in: harness).scrollY
        }
        _ = try await harness.webView.evaluateJavaScript("window.scrollTo(0, 0); true")
        let again = try await imagesAreIn()
        #expect(abs(again - landed) <= 1, "the page no longer lands again once its images are in: \(again) for \(landed)")
        let gone = try await Self.goTo(made[0], in: harness)
        #expect(gone.found && gone.place.scrollY > landed)
        let after = try await imagesAreIn()
        #expect(abs(after - gone.place.scrollY) <= 1, "the reader is taken back from the highlight they chose: \(after) for \(gone.place.scrollY)")
    }

    @Test("With Reduce Motion on the wash stands still, and a second row's takes the place of the first's")
    func washStandsStill() async throws {
        let (harness, made) = try await Self.page(highlighting: ["Paragraph 20 of the telegram", "Paragraph 50 of the telegram"])
        _ = try await harness.webView.evaluateJavaScript("window.matchMedia = () => ({ matches: true }); true")
        #expect(try await Self.goTo(made[0], in: harness).place.fade == "none")
        let second = try await Self.goTo(made[1], in: harness).place
        #expect(second.washes == 1 && abs(second.washTop - (second.top - 5)) <= 1, "\(second)")
    }

    /// The wash hangs where the passage is on the screen, which is no place on paper.
    @Test("A document that's printed just then has no wash on paper, and as many pages as at any other time")
    func paperHasNoWash() async throws {
        let (harness, made) = try await Self.page(highlighting: ["Paragraph 50 of the telegram"])
        let addCopy = "return await \(ReaderPrinting.script())"
        _ = try await harness.webView.callAsyncJavaScript(addCopy, arguments: [:], in: nil, contentWorld: .page)
        let pages = Self.pagesOnPaper(harness)
        #expect(pages > 1, "the fixture fits on \(pages) page")
        #expect(try await Self.goTo(made[0], in: harness).place.washes == 1)
        let marks = try await harness.webView.callAsyncJavaScript(addCopy, arguments: [:], in: nil, contentWorld: .page) as? Int
        #expect(marks == 1)
        #expect(try await harness.evaluateString("'' + document.querySelectorAll('.frus-paper .\(HighlightLanding.washClass)').length") == "0")
        #expect(Self.pagesOnPaper(harness) == pages)
    }

    /// US Letter, with half an inch around it.
    private final class Letter: UIPrintPageRenderer {
        override var paperRect: CGRect { CGRect(x: 0, y: 0, width: 612, height: 792) }
        override var printableRect: CGRect { paperRect.insetBy(dx: 36, dy: 36) }
    }

    /// How many pages the page prints on, as WebKit lays it out for paper.
    private static func pagesOnPaper(_ harness: OffsetEngineTestHarness) -> Int {
        let letter = Letter()
        letter.addPrintFormatter(harness.webView.viewPrintFormatter(), startingAtPageAt: 0)
        return letter.numberOfPages
    }
}
