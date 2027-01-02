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
///   1.1 — 2027-01-01 (row L217): a page drawn again gives up its place for a link to a footnote too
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

    /// The page of the fixture, 320 points wide and 500 high, with a highlight on each of `passages`, the oldest first. It stands
    /// still where it begins: a scroll asked for just as a page has loaded can be lost (``rest(_:reading:_:where:)``). And what
    /// it's asked to do later it does once ``letTimePass(in:)`` says so, since a busy Mac can take longer to read the page than
    /// the wash stays.
    ///
    /// - Parameters:
    ///   - landed: Words that the page begins at, 40 points down the window, as one that's drawn again does (`ReaderPlace`).
    ///   - boxesTables: Whether each table is in a box that slides by itself, as in both readers since L201.
    private static func page(highlighting passages: [String], landingOn landed: String? = nil,
                             boxesTables: Bool = false) async throws -> (harness: OffsetEngineTestHarness, made: [DocumentHighlight]) {
        let model = try await ListShapeFixtures.renderModel(fixture), flat = buildFlatText(from: model) as NSString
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
        let place = landed.map { "{ \"offset\": \(flat.range(of: $0).location), \"top\": 40 }" }
        try await harness.load(ReaderPlace.page(HTMLTemplate.build(model: model, colorScheme: .light, boxesTables: boxesTables), landingOn: place))
        _ = try await harness.webView.evaluateJavaScript("window.later = []; window.setTimeout = act => window.later.push(act); true")
        await harness.coordinator.renderHighlights(on: harness.webView)
        _ = try await rest(harness, reading: made[0], landed == nil ? "at its top" : "where it lands") { ($0.scrollY > 0) == (landed != nil) }
        return (harness, made)
    }

    /// Has the page do what it was asked to do later.
    private static func letTimePass(in harness: OffsetEngineTestHarness) async throws {
        _ = try await harness.webView.evaluateJavaScript("window.later.splice(0).forEach(act => act()); true")
    }

    /// The page as it stands: how far it's scrolled, where a passage is in the window, and what the landing leaves.
    private struct Place: Decodable, Equatable {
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

    /// The page once it stands still with `isThere` true of it, or the test fails.
    ///
    /// The page and its scroll view are in two processes. For a moment after a scroll the page can say that it stands where its
    /// scroll view doesn't, and be put back there (#1568). So the two have to agree, and the page to read the same, three times in
    /// a row, 50 ms apart, within five seconds.
    ///
    /// - Parameters:
    ///   - highlight: The highlight whose passage ``Place`` is read for.
    ///   - expected: Where the page should be, for the message of a test that fails.
    private static func rest(_ harness: OffsetEngineTestHarness, reading highlight: DocumentHighlight, _ expected: String,
                             where isThere: (Place) -> Bool) async throws -> Place {
        let view = harness.webView.scrollView
        var now = try await place(of: highlight, in: harness), readings = 0
        for _ in 0..<100 where readings < 3 {
            try await Task.sleep(for: .milliseconds(50))
            let before = now
            now = try await place(of: highlight, in: harness)
            let agree = abs(now.scrollX * view.zoomScale - view.contentOffset.x) < 1 && abs(now.scrollY * view.zoomScale - view.contentOffset.y) < 1
            readings = agree && now == before && isThere(now) ? readings + 1 : 0
        }
        try #require(readings == 3, "the page never stood still \(expected): it says \(now), and its scroll view is at \(view.contentOffset)")
        return now
    }

    /// Chooses a highlight's row, as the reader's view hands the choice on, and waits until the page stands at the passage, with
    /// its first line 30% down the window.
    private static func goTo(_ highlight: DocumentHighlight, in harness: OffsetEngineTestHarness) async throws -> Place {
        harness.coordinator.pendingHighlightReveal = HighlightReveal(id: highlight.id)
        let found = await harness.coordinator.revealHighlight(on: harness.webView)
        try #require(found, "the page has no such passage")
        return try await rest(harness, reading: highlight, "with the passage 30% down the window") { abs($0.top - $0.height * 0.3) <= 2 }
    }

    /// Scrolls back to the top of the page as a finger does, in the scroll view.
    private static func scrollToTheTop(_ harness: OffsetEngineTestHarness, reading highlight: DocumentHighlight) async throws {
        harness.webView.scrollView.setContentOffset(.zero, animated: false)
        _ = try await rest(harness, reading: highlight, "at its top") { $0.scrollY == 0 }
    }

    // MARK: The landing

    @Test("The passage's first line stands 30% down the window, on a wash, and no letter of the page has moved")
    func landsOnThePassage() async throws {
        let (harness, made) = try await Self.page(highlighting: ["Paragraph 30 of the telegram stands"])
        let before = try await Self.place(of: made[0], in: harness)
        #expect(before.top > before.height && before.washes == 0, "the fixture's passage is on the first screen: \(before)")
        let after = try await Self.goTo(made[0], in: harness)
        #expect(after.washes == 1 && abs(after.washTop - (after.top - 5)) <= 1 && abs(after.washLeft - (after.left - 6)) <= 1,
                "the wash isn't where the passage is: \(after)")
        #expect(after.fade == "fn-arrived-flash")
        #expect(after.letters == before.letters && after.pageHeight == before.pageHeight, "the page changed: \(before) then \(after)")
        try await Self.letTimePass(in: harness)
        #expect(try await Self.place(of: made[0], in: harness).washes == 0, "the wash stays")
    }

    /// The reader scrolls away and chooses the row again; *Move Here* gives a highlight other places; and a view that's handed
    /// another document still has the last one's choice for a moment.
    @Test("A highlight is found by its id, at the places it has now, once for each choice of its row, and only among the page's own")
    func highlightIsFoundByItsId() async throws {
        let (harness, made) = try await Self.page(highlighting: ["Paragraph 20 of the telegram", "Paragraph 50 of the telegram"])
        let first = try await Self.goTo(made[1], in: harness)
        // The same choice isn't answered twice, however often the view is updated.
        try await Self.scrollToTheTop(harness, reading: made[1])
        #expect(await harness.coordinator.revealHighlight(on: harness.webView) == false)
        _ = try await Self.rest(harness, reading: made[1], "at its top, where the reader went") { $0.scrollY == 0 }
        let again = try await Self.goTo(made[1], in: harness)
        #expect(abs(again.scrollY - first.scrollY) <= 1)
        // Its places as they are now.
        made[1].startOffset = made[0].startOffset
        made[1].endOffset = made[0].endOffset
        let moved = try await Self.goTo(made[1], in: harness)
        #expect(moved.scrollY < again.scrollY)
        // One that isn't the page's.
        let elsewhere = HighlightReveal(id: UUID())
        harness.coordinator.pendingHighlightReveal = elsewhere
        #expect(await harness.coordinator.revealHighlight(on: harness.webView) == false)
        let still = try await Self.rest(harness, reading: made[1], "anywhere") { _ in true }
        #expect(still.scrollY == moved.scrollY, "the page moved for another document's highlight")
        #expect(harness.coordinator.lastHighlightReveal == elsewhere, "it would be looked for at every update")
    }

    /// A highlight made against a longer text than the document has now.
    @Test("Places past the text's end answer false, and nothing moves", arguments: [(900_000, 900_020), (40, 40), (40, 20), (-4, 9)])
    func placesThatArentInTheText(start: Int, end: Int) async throws {
        let (harness, made) = try await Self.page(highlighting: ["Paragraph 30 of the telegram"])
        let answer = try await harness.webView.evaluateJavaScript(HighlightLanding.script(start: start, end: end))
        #expect(try #require(answer as? Bool) == false)
        let place = try await Self.rest(harness, reading: made[0], "anywhere") { _ in true }
        #expect(place.scrollY == 0 && place.scrollX == 0 && place.washes == 0)
    }

    /// A table wider than the page slides in a box of its own in both readers (L201), and slides the page with it where a host has
    /// no boxes, as the web edition's page has none.
    @Test("In a table wider than the page the passage comes into sight sideways too, by whatever slides", arguments: [false, true])
    func passageInAWideTable(isBoxed: Bool) async throws {
        let (harness, made) = try await Self.page(highlighting: ["Representatives8", "Representatives1"], boxesTables: isBoxed)
        let before = try await Self.place(of: made[0], in: harness)
        #expect(before.left > before.width, "the fixture's last column is in sight already: \(before)")
        let last = try await Self.goTo(made[0], in: harness)
        #expect(last.left >= 0 && last.right <= last.width, "the last column is out of sight: \(last)")
        #expect((last.scrollX > 0) == !isBoxed, "the wrong thing slid: \(last)")
        // And back to the first.
        let first = try await Self.goTo(made[1], in: harness)
        #expect(first.left >= 0 && first.right <= first.width, "the first column is out of sight: \(first)")
    }

    // MARK: What it leaves

    /// An image that comes late brings back the footnote that the reader came for (`FRUSURLSchemeHandler.figureRetryScript`).
    @Test("A reader who came for a footnote and then chose a highlight isn't taken back to the footnote")
    func footnoteIsLetGo() async throws {
        let (harness, made) = try await Self.page(highlighting: ["Paragraph 20 of the telegram"])
        let held = "String(window.\(FootnoteLanding.revealedGlobal))"
        harness.coordinator.pendingFootnote = FootnoteReveal(openedAt: "d9fn1")
        #expect(await harness.coordinator.revealFootnote(on: harness.webView))
        #expect(try await harness.evaluateString(held) == "fnote-x-d9fn1")
        _ = try await Self.rest(harness, reading: made[0], "at the footnote") { $0.scrollY > 0 }
        _ = try await Self.goTo(made[0], in: harness)
        #expect(try await harness.evaluateString(held) == "null")
    }

    /// A page that's drawn again, as for a larger text size, lands where the reader was as its text comes, and once more when its
    /// images are in, which can be seconds later.
    @Test("A reader who chose a highlight, or followed a link to a footnote, while a page drawn again was still coming isn't taken back to where they were",
          arguments: [false, true])
    func placeIsLetGo(byALink: Bool) async throws {
        let (harness, made) = try await Self.page(highlighting: ["Paragraph 50 of the telegram"], landingOn: "Paragraph 20 of")
        let landed = try await Self.place(of: made[0], in: harness).scrollY
        /// The page's images come in.
        func imagesAreIn() async throws {
            _ = try await harness.webView.evaluateJavaScript("window.dispatchEvent(new Event('load')); true")
        }
        // A reader who chose no highlight is brought back, or nothing here could show that one who did isn't.
        try await Self.scrollToTheTop(harness, reading: made[0])
        try await imagesAreIn()
        _ = try await Self.rest(harness, reading: made[0], "where it landed, once its images are in") { abs($0.scrollY - landed) <= 1 }
        let chosen: Place
        if byALink {
            harness.coordinator.pendingFootnote = FootnoteReveal(followedTo: "d9fn1")
            #expect(await harness.coordinator.revealFootnote(on: harness.webView))
            chosen = try await Self.rest(harness, reading: made[0], "at the footnote") { $0.scrollY > landed + 1 }
        } else {
            chosen = try await Self.goTo(made[0], in: harness)
        }
        #expect(chosen.scrollY > landed)
        try await imagesAreIn()
        let after = try await Self.rest(harness, reading: made[0], "anywhere") { _ in true }
        #expect(abs(after.scrollY - chosen.scrollY) <= 1, "the reader is taken back from where they went: \(after.scrollY) for \(chosen.scrollY)")
    }

    /// VoiceOver goes where the keyboard's focus goes. Nothing here hears it: that was tried on an iPhone and an iPad.
    @Test("For a screen reader the paragraph that the passage begins in takes the focus, with no ring and no scroll, and is as it was once that moves on")
    func paragraphTakesTheFocus() async throws {
        let (harness, made) = try await Self.page(highlighting: ["30 of the telegram stands", "Paragraph 50 of the telegram"])
        /// What has the focus, how it's ringed, and how many elements can take it that couldn't before.
        func focus() async throws -> String? {
            try await harness.evaluateString("""
                (() => {
                  const at = document.activeElement, count = document.querySelectorAll('[tabindex="-1"]').length;
                  return at === document.body ? 'nothing, ' + count : at.tagName + ' ' + at.textContent.slice(0, 12) + ', ' + getComputedStyle(at).outlineStyle + ', ' + count;
                })()
                """)
        }
        let landed = try await Self.goTo(made[0], in: harness)
        try await Self.letTimePass(in: harness)
        #expect(try await focus() == "nothing, 0", "a reader with no screen reader on has the keyboard taken to the page")
        for (highlight, expected) in [(made[0], "P Paragraph 30, none, 1"), (made[1], "P Paragraph 50, none, 1")] {
            let script = HighlightLanding.focusScript(start: highlight.startOffset, end: highlight.endOffset, after: 1_000)
            #expect(try await harness.webView.evaluateJavaScript(script) as? Bool == true)
            try await Self.letTimePass(in: harness)
            #expect(try await focus() == expected)
        }
        let after = try await Self.rest(harness, reading: made[0], "where the first row brought it") { $0.scrollY == landed.scrollY }
        #expect(after.letters == landed.letters && after.pageHeight == landed.pageHeight, "the page changed: \(landed) then \(after)")
        let nowhere = HighlightLanding.focusScript(start: 900_000, end: 900_020, after: 0)
        #expect(try await harness.webView.evaluateJavaScript(nowhere) as? Bool == false)
    }

    @Test("With Reduce Motion on the wash stands still, and a second row's takes the place of the first's")
    func washStandsStill() async throws {
        let (harness, made) = try await Self.page(highlighting: ["Paragraph 20 of the telegram", "Paragraph 50 of the telegram"])
        _ = try await harness.webView.evaluateJavaScript("window.matchMedia = () => ({ matches: true }); true")
        #expect(try await Self.goTo(made[0], in: harness).fade == "none")
        let second = try await Self.goTo(made[1], in: harness)
        #expect(second.washes == 1 && abs(second.washTop - (second.top - 5)) <= 1, "\(second)")
    }

    /// The wash hangs where the passage is on the screen, which is no place on paper.
    @Test("A document that's printed just then has no wash on paper, and as many pages as at any other time")
    func paperHasNoWash() async throws {
        /// How many pages the document prints on, with its highlight's row chosen just before or not. Each count has a page of its
        /// own: one that has been counted stays laid out for paper, where nothing but the copy has a place.
        func pages(afterTheRow: Bool) async throws -> Int {
            let (harness, made) = try await Self.page(highlighting: ["Paragraph 50 of the telegram"])
            if afterTheRow { #expect(try await Self.goTo(made[0], in: harness).washes == 1) }
            let marks = try await harness.webView.callAsyncJavaScript("return await \(ReaderPrinting.script())", arguments: [:], in: nil,
                                                                      contentWorld: .page) as? Int
            #expect(marks == 1)
            #expect(try await harness.evaluateString("'' + document.querySelectorAll('.frus-paper .\(HighlightLanding.washClass)').length") == "0")
            return Self.pagesOnPaper(harness)
        }
        let usual = try await pages(afterTheRow: false)
        #expect(usual > 1, "the fixture fits on \(usual) page")
        #expect(try await pages(afterTheRow: true) == usual)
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
