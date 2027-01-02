// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftUI
import Testing
@testable import FRUSExplorer

// MARK: - RailHighlightsTests

/// The Research rail's list of a document's highlights (row L216; the owner's answers 1107 to 1110): its order, its words, and
/// what a row does where the page has no passage to go to.
///
/// `HighlightLandingRenderTests` goes to a passage in WebKit, and `ResearchRailHighlightsTests`, a UI suite, uses the list in the
/// app.
///
/// Version history:
///   1.0 — 2026-12-31 (row L216): initial implementation
@Suite("The rail's highlights (L216)")
@MainActor
struct RailHighlightsTests {

    /// A highlight between two places, made so many seconds after the first.
    private static func highlight(_ start: Int, _ end: Int, made seconds: Double? = 0) -> DocumentHighlight {
        let highlight = DocumentHighlight(volumeId: "v1", documentId: "d1", startOffset: start, endOffset: end, renderingVersion: "now")
        highlight.createdAt = seconds.map { Date(timeIntervalSince1970: 1_000_000 + $0) }
        return highlight
    }

    // MARK: The list

    @Test("Highlights are listed in the order of the page, whatever order they were made in, and those at one place in an order that holds")
    func orderOfThePage() {
        let late = Self.highlight(900, 950, made: 0), first = Self.highlight(10, 40, made: 50)
        // Two that begin at one letter: a word, and the sentence that it begins.
        let word = Self.highlight(300, 309, made: 30), sentence = Self.highlight(300, 380, made: 10)
        // The same words twice, in two colors, and one that a sync brought with no date.
        let once = Self.highlight(600, 640, made: 20), again = Self.highlight(600, 640, made: 40), undated = Self.highlight(600, 640, made: nil)
        let expected = [first, word, sentence, undated, once, again, late].map(\.id)
        for given in [[late, again, undated, sentence, once, word, first], [first, once, late, word, undated, again, sentence]] {
            #expect(given.sorted(using: DocumentHighlight.pageOrder).map(\.id) == expected)
        }
    }

    @Test("Once a row is removed VoiceOver goes to the row after it, or to the one before where it was the last")
    func rowThatVoiceOverGoesTo() {
        let rows = (0..<3).map { _ in UUID() }
        #expect(RailHighlights.neighbor(of: rows[0], in: rows) == rows[1])
        #expect(RailHighlights.neighbor(of: rows[1], in: rows) == rows[2])
        #expect(RailHighlights.neighbor(of: rows[2], in: rows) == rows[1])
        #expect(RailHighlights.neighbor(of: rows[0], in: [rows[0]]) == nil)
        #expect(RailHighlights.neighbor(of: UUID(), in: rows) == nil, "it was gone already, on another device")
    }

    /// The page draws no highlight whose places run past its text (`buildRanges`), so there's nowhere to go, and the row opens
    /// the review. The rule is the page's own, which `FRUSOffsetEngineTests` holds to this text's length.
    @Test("A row goes to a passage that the page draws, and to no other")
    func highlightIsOnThePage() async throws {
        let model = try await ListShapeFixtures.renderModel(
            #"<div type="document" xml:id="d1"><p>The Ambassador saw the Foreign Minister.</p></div>"#)
        let length = buildFlatText(from: model).utf16.count
        try #require(length > 20)
        for (start, end) in [(0, 1), (4, 14), (length - 1, length), (0, length)] {
            #expect(HighlightReview.isOnThePage(Self.highlight(start, end), of: model), "\(start) to \(end)")
        }
        for (start, end) in [(4, length + 1), (length, length + 5), (9, 9), (9, 4), (-3, 8)] {
            #expect(!HighlightReview.isOnThePage(Self.highlight(start, end), of: model), "\(start) to \(end) of \(length)")
        }
    }

    // MARK: Its words

    @Test("A row has the passage's first words on one line, and ends a longer one between two words")
    func firstWords() {
        let short = "degree of cohesion, firmness and vigor which Western World can muster"
        #expect(RailHighlightCopy.firstWords(of: short) == short)
        // Two paragraphs, as a highlight stores them (`flatTextExcerpt`), and a line break within one.
        #expect(RailHighlightCopy.firstWords(of: "the first paragraph.\n\nThe second,\nover two lines") == "the first paragraph. The second, over two lines")
        #expect(RailHighlightCopy.firstWords(of: "") == "Highlighted passage", "a highlight made before the app kept its words")

        let words = (1...400).map { "word\($0)" }, long = words.joined(separator: " ")
        let shown = RailHighlightCopy.firstWords(of: long)
        #expect(shown.count <= RailHighlightCopy.longestPassage + 1 && shown.count > RailHighlightCopy.longestPassage - 10, "\(shown.count) characters")
        #expect(shown.last == "…" && long.hasPrefix(shown.dropLast()) && words.contains(String(shown.dropLast().split(separator: " ").last ?? "")),
                "it ends inside a word: \(shown.suffix(20))")
        // One that's exactly as long as a row takes is whole.
        let exact = String(repeating: "a", count: RailHighlightCopy.longestPassage)
        #expect(RailHighlightCopy.firstWords(of: exact) == exact)
        #expect(RailHighlightCopy.firstWords(of: exact + "a") == exact + "…")
    }

    @Test("The rest of the rows are counted with a comma, and VoiceOver hears a row's color, its words, its note and its review")
    func words() {
        #expect(RailHighlightCopy.more(30) == "+30 more")
        #expect(RailHighlightCopy.more(1_204) == "+\(1_204.formatted()) more")
        let names = HighlightColorNames().naming(.blue, "Policy")
        #expect(RailHighlightCopy.spoken(names.spoken(.blue), "so strange to our form of thought") == "Policy, blue. so strange to our form of thought")
        #expect(RailHighlightCopy.spoken(names.spoken(.pink), "so strange") == "Pink. so strange")
        #expect(RailHighlightCopy.spokenState(hasNote: false, needsReview: false).isEmpty)
        #expect(RailHighlightCopy.spokenState(hasNote: true, needsReview: false) == "Has a note")
        #expect(RailHighlightCopy.spokenState(hasNote: false, needsReview: true) == "Needs review")
        #expect(RailHighlightCopy.spokenState(hasNote: true, needsReview: true) == "Has a note. Needs review")
    }

    /// Two other screens have sections to fold, and say so already (`ArchivesArrangementControls`, `AnalyticsChartChrome`).
    @Test("A section's header says whether it's open, in the words that the app has for it")
    func headerSaysWhetherItIsOpen() {
        #expect(ResearchRailView.openState(true) == "Expanded")
        #expect(ResearchRailView.openState(false) == "Collapsed")
    }
}

// MARK: - RailHighlightDrawingTests

/// How the rows are drawn (row L216; the owner's answer 1107), read from pictures of the list: a bar in the highlight's color as
/// tall as the words beside it, and the … on the line it belongs to.
///
/// The … is laid over a row by an alignment of the row's own, which a text inside the row's button gives. Nothing but a picture
/// says whether it came through.
///
/// Version history:
///   1.0 — 2026-12-31 (row L216): initial implementation
@Suite("How the rail's highlights are drawn (L216)")
@MainActor
struct RailHighlightDrawingTests {

    private static let setting = WarningColorContrastTests.Setting(style: .light, contrast: .normal)
    private static let white: UInt32 = 0xFFFFFF
    /// The width of an iPad's rail, where a row has the least room.
    private static let width: CGFloat = 280
    /// Longer than two lines of it.
    private static let long = "degree of cohesion, firmness and vigor which Western World can muster, and this is factor which it is within our power to influence"

    /// The list alone at the top of the window, on white, at a text size.
    private struct Page: View {
        let highlights: [DocumentHighlight]
        var notes: [ResearchNote] = []
        var names = HighlightColorNames()
        var size = DynamicTypeSize.large
        @FocusState private var focus: RailFocusStop?

        var body: some View {
            VStack(spacing: 0) {
                RailHighlights(highlights: highlights, notes: notes, names: names, version: "now",
                               actions: .init(go: { _ in }, review: {}, recolor: { _, _ in }, openNote: { _ in }, addNote: { _ in }, remove: { _ in }),
                               focusedStop: $focus)
                    .frame(width: RailHighlightDrawingTests.width)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Color.white)
            .ignoresSafeArea()
            .dynamicTypeSize(size)
        }
    }

    private static func highlight(_ words: String, _ color: HighlightColor, version: String = "now", note: UUID? = nil) -> DocumentHighlight {
        DocumentHighlight(volumeId: "v1", documentId: "d1", startOffset: 0, endOffset: words.utf16.count, colorTag: color.rawValue,
                          noteId: note, selectedText: words, renderingVersion: version)
    }

    /// Where a row's parts stand, from the top: its bar, each line of its words and captions, and its ….
    private static func parts(of page: Page) async throws -> (bar: ClosedRange<CGFloat>, lines: [ClosedRange<CGFloat>], menu: ClosedRange<CGFloat>) {
        let picture = try await DrawnView(page, in: setting), margin = RailHighlights.margin
        let isLarge = page.size.isAccessibilitySize, row = CGRect(x: 0, y: 0, width: width, height: 420)
        let bar = try picture.bands(in: CGRect(x: margin, y: 0, width: 4, height: row.height), on: white)
        // Past the bar, and short of the … by the least room that it takes.
        let lines = try picture.inkRuns(along: .vertical, in: CGRect(x: margin + (isLarge ? 18 : 14), y: 0, width: 120, height: row.height), on: white)
        let menu = try picture.inkRuns(along: .vertical, in: CGRect(x: width - margin - 14, y: 0, width: 14, height: row.height), on: white)
        // The list stands alone on the page, so what's past its last row is white.
        return (try #require(bar.first, "the row has no bar"), lines, try #require(menu.last, "the row has no …"))
    }

    private static func middle(_ range: ClosedRange<CGFloat>) -> CGFloat { (range.lowerBound + range.upperBound) / 2 }

    @Test("A row's bar is in its highlight's color, and as tall as its words and the color's name")
    func barIsTheColors() async throws {
        for color in [HighlightColor.yellow, .purple] {
            let page = Page(highlights: [Self.highlight(Self.long, color)])
            let picture = try await DrawnView(page, in: Self.setting), parts = try await Self.parts(of: page)
            let drawn = try picture.color(at: CGPoint(x: RailHighlights.margin + 2, y: Self.middle(parts.bar)))
            let components = color.swiftUIColor.resolve(in: EnvironmentValues())
            let wanted = [components.red, components.green, components.blue].reduce(UInt32(0)) { $0 << 8 | UInt32((min(max($1, 0), 1) * 255).rounded()) }
            #expect(DrawnView.same(drawn, wanted), "\(color): #\(String(drawn, radix: 16)) for #\(String(wanted, radix: 16))")
            // Two lines of the words and one of the name, however long the passage is.
            #expect(parts.lines.count == 3, "\(parts.lines)")
            let first = try #require(parts.lines.first), last = try #require(parts.lines.last)
            #expect(parts.bar.lowerBound <= first.lowerBound && parts.bar.upperBound >= last.upperBound - 1, "\(parts)")
        }
    }

    @Test("The … stands on the words' first line, and at the text sizes for accessibility on the line of the color's name")
    func menuStandsOnItsLine() async throws {
        for size in [DynamicTypeSize.large, .xxxLarge] {
            let parts = try await Self.parts(of: Page(highlights: [Self.highlight(Self.long, .blue)], size: size))
            let first = try #require(parts.lines.first)
            #expect(first.contains(Self.middle(parts.menu)), "\(size): the … at \(parts.menu), the first line at \(first)")
        }
        // Four lines of the words, and then the name.
        let large = try await Self.parts(of: Page(highlights: [Self.highlight(Self.long, .blue)], size: .accessibility1))
        #expect(large.lines.count == 5, "\(large.lines)")
        let name = try #require(large.lines.last)
        #expect(name.contains(Self.middle(large.menu)), "the … at \(large.menu), the name at \(name)")
        #expect(large.bar.upperBound >= name.upperBound - 1, "the bar ends at \(large.bar.upperBound)")
    }

    @Test("Note and Needs review stand beside the color's name, and under it where a long name leaves them no room")
    func marksStandBesideTheName() async throws {
        let note = ResearchNote(documentId: "d1", volumeId: "v1", bodyText: "A note")
        let stale = Self.highlight("so strange", .blue, version: "an older version", note: note.id)
        func height(_ page: Page) async throws -> CGFloat {
            let bar = try await Self.parts(of: page).bar
            return bar.upperBound - bar.lowerBound
        }
        let plain = try await height(Page(highlights: [Self.highlight("so strange", .blue)]))
        let marked = try await height(Page(highlights: [stale], notes: [note]))
        #expect(abs(marked - plain) <= 1, "the marks take a line of their own beside a short name")
        let names = HighlightColorNames().naming(.blue, "What the Department asked the embassies")
        let long = try await height(Page(highlights: [stale], notes: [note], names: names))
        #expect(long > plain + 20, "a long name, a note and a review on one line, \(long) points tall")
        // Needs review is in the app's warning color, and the row of one that doesn't has none of it.
        let warning: UInt32 = 0xA84F00
        let warned = try await DrawnView(Page(highlights: [stale]), in: Self.setting).colors(coveringAtLeast: 4)
        let unwarned = try await DrawnView(Page(highlights: [Self.highlight("so strange", .blue)]), in: Self.setting).colors(coveringAtLeast: 1)
        #expect(warned.contains { DrawnView.same($0, warning) } && !unwarned.contains { DrawnView.same($0, warning) })
    }

    @Test("The list shows ten rows and under them how many more there are, or says how to make a highlight")
    func tenRowsShowAtFirst() async throws {
        /// How many bars there are, which are the only things as tall as two lines in their column, and whether anything is drawn
        /// under the last.
        struct Rows: Equatable { let bars: Int, isMoreUnder: Bool }
        func rows(_ count: Int) async throws -> Rows {
            let page = Page(highlights: (0..<count).map { _ in Self.highlight("so strange", .green) })
            let picture = try await DrawnView(page, in: Self.setting)
            let bars = try picture.bands(in: CGRect(x: RailHighlights.margin, y: 0, width: 4, height: 640), on: Self.white)
                .filter { $0.upperBound - $0.lowerBound > 25 }
            let end = bars.last.map { $0.upperBound + 12 } ?? 0
            let under = try picture.inkRuns(along: .vertical, in: CGRect(x: 0, y: end, width: Self.width, height: 640 - end), on: Self.white)
            return Rows(bars: bars.count, isMoreUnder: !under.isEmpty)
        }
        #expect(try await rows(3) == Rows(bars: 3, isMoreUnder: false))
        #expect(try await rows(10) == Rows(bars: 10, isMoreUnder: false))
        #expect(try await rows(12) == Rows(bars: 10, isMoreUnder: true), "+2 more")
        #expect(try await rows(0) == Rows(bars: 0, isMoreUnder: true), "the list is empty and says nothing")
    }
}
