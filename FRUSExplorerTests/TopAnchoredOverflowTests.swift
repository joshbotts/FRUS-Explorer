// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import SwiftUI
import Testing
import UIKit
@testable import FRUSExplorer

// MARK: - TopAnchoredOverflowTests

/// Content taller than its room runs out at the bottom, and the bars attached above and below it
/// stay at their edges (#1576 lane 3).
///
/// These lay the Search screen's arrangement out in small, in a real hosting controller in a
/// window of the test host's scene: content with one bar attached above it and one below as
/// safe-area insets. What the layout is for is what SwiftUI does with a view that is too tall,
/// which no value-level test can see. On the Search screen itself the list gives way before
/// this layout has anything to do, so the one test of it there is the Collocates reading at the
/// largest text size (`ResultSelectionBarFitTests`); this suite is the part that runs with the
/// unit target.
///
/// The window is 320 × 480 at the screen's origin. Each test reads the host's own safe-area
/// insets and measures from them, so a simulator left on its side by another suite, where the
/// insets are at the sides and the foot, does not fail these falsely.
///
/// Version history:
///   1.0 — #1576 lane 3: initial implementation
@Suite("Top-anchored overflow (#1576 lane 3)")
@MainActor
struct TopAnchoredOverflowTests {

    /// Where the hosted views were laid out, in the window.
    @Observable
    final class Probe {
        var topBar: CGRect = .null
        var bottomBar: CGRect = .null
        var content: CGRect = .null
    }

    /// What the content asks for.
    enum Content {
        /// A block that insists on a height.
        case fixed(CGFloat)
        /// A view that takes the room it is offered, as a list does.
        case filling
    }

    private nonisolated static let size = CGSize(width: 320, height: 480)
    private nonisolated static let barHeight: CGFloat = 40

    /// The arrangement: content, a bar above it and a bar below it.
    private struct Screen: View {
        let probe: Probe
        let content: Content
        /// Whether the content is inside the layout. `false` is the control.
        let anchored: Bool

        var body: some View {
            base
                .safeAreaInset(edge: .top, spacing: 0) {
                    Color.blue.frame(height: TopAnchoredOverflowTests.barHeight)
                        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: {
                            probe.topBar = $0
                        }
                }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    Color.green.frame(height: TopAnchoredOverflowTests.barHeight)
                        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: {
                            probe.bottomBar = $0
                        }
                }
        }

        @ViewBuilder
        private var base: some View {
            if anchored {
                TopAnchoredOverflow { block }
            } else {
                block
            }
        }

        @ViewBuilder
        private var block: some View {
            switch content {
            case .fixed(let height):
                Color.red.frame(height: height)
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: {
                        probe.content = $0
                    }
            case .filling:
                Color.red
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: {
                        probe.content = $0
                    }
            }
        }
    }

    /// What one arrangement measured.
    struct Measured {
        let topBar: CGRect
        let bottomBar: CGRect
        let content: CGRect
        /// The host's safe-area insets: the status bar's at the top of an upright iPhone.
        let safe: UIEdgeInsets

        /// Where the top bar's head belongs.
        var top: CGFloat { safe.top }
        /// Where the bottom bar's foot belongs.
        var foot: CGFloat { TopAnchoredOverflowTests.size.height - safe.bottom }
        /// The room between the two bars.
        var room: CGFloat { foot - top - 2 * TopAnchoredOverflowTests.barHeight }
    }

    /// Whether two lengths are the same to within half a point.
    private func same(_ a: CGFloat, _ b: CGFloat) -> Bool { abs(a - b) <= 0.5 }

    /// Hosts the arrangement in a window and answers where its three views were laid out.
    private func measure(_ content: Content, anchored: Bool) async throws -> Measured {
        let scene = try #require(
            UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
            "The test host has no window scene to lay out in")
        let probe = Probe()
        let controller = UIHostingController(rootView: Screen(probe: probe, content: content, anchored: anchored))
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(origin: .zero, size: Self.size)
        window.rootViewController = controller
        window.isHidden = false
        window.layoutIfNeeded()
        defer {
            window.isHidden = true
            window.rootViewController = nil
        }
        // The frames are reported on a later turn of the main queue than the layout.
        for _ in 0..<150 where probe.topBar.isNull || probe.bottomBar.isNull || probe.content.isNull {
            try await Task.sleep(for: .milliseconds(20))
        }
        try #require(!probe.topBar.isNull && !probe.bottomBar.isNull && !probe.content.isNull,
                     "the arrangement was not laid out in three seconds")
        // One more turn, so that a frame still moving is read where it came to rest.
        try await Task.sleep(for: .milliseconds(100))
        return Measured(topBar: probe.topBar, bottomBar: probe.bottomBar, content: probe.content,
                        safe: controller.view.safeAreaInsets)
    }

    @Test("Content taller than its room leaves both bars at their edges and starts under the top one")
    func tallContentLeavesTheBarsWhereTheyAre() async throws {
        let measured = try await measure(.fixed(900), anchored: true)
        try #require(measured.room < 900, "the fixture's content must be taller than the room")
        #expect(same(measured.topBar.minY, measured.top),
                "the top bar is at \(measured.topBar), not at the top of the safe area (\(measured.top))")
        #expect(same(measured.bottomBar.maxY, measured.foot),
                "the bottom bar is at \(measured.bottomBar), not at the foot of the safe area (\(measured.foot))")
        #expect(same(measured.content.minY, measured.topBar.maxY),
                "the content starts at \(measured.content.minY), not under the top bar (\(measured.topBar.maxY))")
        #expect(same(measured.content.height, 900), "the content keeps the height it needs: \(measured.content)")
    }

    /// The control, and the reason the layout exists. If this stops failing the bars, SwiftUI no
    /// longer centres a view that is too tall, and `TopAnchoredOverflow` can go.
    @Test("Control: without the layout the same content moves both bars off their edges")
    func withoutTheLayoutTheBarsMove() async throws {
        let measured = try await measure(.fixed(900), anchored: false)
        #expect(measured.topBar.minY < measured.top - 0.5,
                "the top bar stayed at \(measured.topBar): the premise of TopAnchoredOverflow no longer holds")
        #expect(measured.bottomBar.maxY > measured.foot + 0.5,
                "the bottom bar stayed at \(measured.bottomBar): the premise of TopAnchoredOverflow no longer holds")
    }

    @Test("Content that fits is laid out exactly where it is without the layout")
    func fittingContentIsNotMoved() async throws {
        let with = try await measure(.fixed(100), anchored: true)
        let without = try await measure(.fixed(100), anchored: false)
        try #require(with.room > 100, "the fixture's content must fit the room")
        #expect(with.content == without.content)
        #expect(with.topBar == without.topBar)
        #expect(with.bottomBar == without.bottomBar)
        #expect(same(with.content.height, 100))
    }

    @Test("Content that fills its room is given the room between the bars")
    func fillingContentGetsTheRoom() async throws {
        let measured = try await measure(.filling, anchored: true)
        #expect(same(measured.content.minY, measured.top + Self.barHeight)
                && same(measured.content.height, measured.room),
                "the content is at \(measured.content), not the \(measured.room) pt between the bars")
        #expect(same(measured.content.minX, measured.safe.left)
                && same(measured.content.width, Self.size.width - measured.safe.left - measured.safe.right),
                "the content is not as wide as the safe area: \(measured.content)")
        #expect(same(measured.topBar.minY, measured.top))
        #expect(same(measured.bottomBar.maxY, measured.foot))
    }

    @Test("The height reported is the content's where it fits and the room's where it does not")
    func reportedHeightIsNeverMoreThanTheRoom() {
        #expect(TopAnchoredOverflow.reportedHeight(needed: 500, offered: 300) == 300)
        #expect(TopAnchoredOverflow.reportedHeight(needed: 200, offered: 300) == 200)
        #expect(TopAnchoredOverflow.reportedHeight(needed: 300, offered: 300) == 300)
        // Asked for its ideal size, or offered everything, the content's own.
        #expect(TopAnchoredOverflow.reportedHeight(needed: 500, offered: nil) == 500)
        #expect(TopAnchoredOverflow.reportedHeight(needed: 500, offered: .infinity) == 500)
        // Asked for its smallest size, none at all: the layout can always give way.
        #expect(TopAnchoredOverflow.reportedHeight(needed: 500, offered: 0) == 0)
    }
}

// MARK: - SearchResultsColumnWiringTests

/// The Search screen's results are one column that gives way, inside the layout that keeps its
/// overflow from moving the bars (#1576 lane 3). Source scans, matched on the call.
///
/// Version history:
///   1.0 — #1576 lane 3: initial implementation
@Suite("Search results column, the wiring (#1576 lane 3)")
struct SearchResultsColumnWiringTests {

    private static func source(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(path), encoding: .utf8)
    }

    /// `source` without its comment lines and with every run of whitespace removed.
    private static func squeezedCode(_ source: String) -> String {
        source.split(separator: "\n", omittingEmptySubsequences: false)
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
            .joined(separator: "\n")
            .filter { !$0.isWhitespace }
    }

    private static func squeezed(_ text: String) -> String { text.filter { !$0.isWhitespace } }

    /// The declaration that opens with `header`, to the line that closes it at the header's own
    /// indentation.
    private static func declaration(_ header: String, in source: String) throws -> String {
        let start = try #require(source.range(of: header), "\(header) is gone: moved or renamed?")
        let lineStart = source[..<start.lowerBound].lastIndex(of: "\n").map(source.index(after:)) ?? source.startIndex
        let indent = source[lineStart..<start.lowerBound]
        let close = try #require(source.range(of: "\n\(indent)}\n", range: start.upperBound..<source.endIndex))
        return String(source[start.lowerBound..<close.upperBound])
    }

    private static let view = "FRUSExplorer/Search/SearchView.swift"

    @Test("The navigation root's content is inside the layout, and every bar is attached outside it")
    func rootIsInsideTheLayout() throws {
        let source = try Self.source(Self.view)
        let code = Self.squeezedCode(source)
        #expect(code.contains(Self.squeezed("""
            NavigationStack(path: $vm.navigationPath) {
                TopAnchoredOverflow {
                    if rowsScroll, !showsTheList { scrollingPage } else { resultsSection }
                }
                .background {
            """)), "the results must be the layout's content, with the modifiers on the layout")
        // Every inset is attached after the layout closes, so the bars are outside it.
        let body = try Self.declaration("var body: some View {", in: source)
        let layout = try #require(body.range(of: "if rowsScroll, !showsTheList { scrollingPage } else { resultsSection }"))
        #expect(!body[..<layout.lowerBound].contains(".safeAreaInset(edge:"),
                "an inset is attached before the layout")
        let insets = body[layout.upperBound...].components(separatedBy: ".safeAreaInset(edge:").count - 1
        #expect(insets >= 2, "the body attaches the banners and the bars: found \(insets) insets")
    }

    /// The layout lays each of its views from the top over the others, so a branch of two
    /// siblings would be drawn one on the other. This holds the results branch, which was three
    /// siblings, to one view; the other branches were each one view already and are not checked.
    ///
    /// Since row L178 it comes first, for a search's first page and for its whole list alike, so that the list on screen is
    /// one list, and stays where the reader has scrolled it, when the rest arrives.
    @Test("The results branch is one view: the column")
    func resultsBranchIsTheColumn() throws {
        let section = Self.squeezedCode(try Self.declaration("private var resultsSection: some View {",
                                                             in: try Self.source(Self.view)))
        #expect(section.contains(Self.squeezed("""
            private var resultsSection: some View {
                if showsRows {
                    resultsColumn
                } else if vm.isSearching {
            """)))
        #expect(section.components(separatedBy: "resultsColumn").count == 2, "one branch shows the column")
        #expect(!section.contains("resultCountHeader") && !section.contains("checklistHiddenBanner"),
                "the header and the strip belong to the column, not to the section's own stack")
    }

    @Test("The fixed rows take their height where they fit half the column, and scroll where they do not")
    func fixedRowsGiveWay() throws {
        let source = try Self.source(Self.view)
        let column = Self.squeezedCode(try Self.declaration("private var resultsColumn: some View {", in: source))
        #expect(column.contains(Self.squeezed("""
            let rows = resultsFixedRows
            return VStack {
                if !rowsScroll {
                    ViewThatFits(in: .vertical) {
                        rows
                        ScrollView { rows }
                            .scrollBounceBehavior(.basedOnSize)
                            .id(vm.bulkOutcomeSerial)
                    }
                }
                resultsReading
            }
            """)), "the rows built once; the plain rows first, then the same rows in a scroll view, above the reading; and none where they scroll with the list")
        let rows = Self.squeezedCode(try Self.declaration("private var resultsFixedRows: some View {", in: source))
        #expect(rows.contains(Self.squeezed("""
                resultCountHeader
                checklistHiddenBanner
            }
            """)), "the count header and the checklist's strip are among the rows that give way")
        let reading = try Self.declaration("private var resultsReading: some View {", in: source)
        #expect(reading.contains("resultsList"), "the list is the reading under the fixed rows")
        #expect(!reading.contains("resultCountHeader") && !reading.contains("checklistHiddenBanner"))
    }
}

// MARK: - SearchRowsRoomTests

/// When the rows over Search's results scroll with them, by the heights the page measures (row L200, #2365).
///
/// The heights are an iPhone SE's, on its side and upright, and an iPhone 17's. The page itself is `SearchOnItsSideTests`'.
///
/// Version history:
///   1.0 — 2026-12-31 (row L200): initial implementation
@Suite("Where the rows over Search's results stand (#2365)")
struct SearchRowsRoomTests {

    /// The height a result needs at the standard text size.
    private static let result: CGFloat = 100

    /// A page of `page` points with `rows` over the results and a count of 30.
    private static func room(page: CGFloat, rows: CGFloat, header: CGFloat = 30) -> SearchRowsRoom {
        var room = SearchRowsRoom()
        room.page = page
        room.asking = rows
        room.header = header
        room.settle(least: result)
        return room
    }

    @Test("Rows that leave a result its height stay, and rows that don't scroll")
    func aResultsRoomDecides() {
        #expect(!Self.room(page: 440, rows: 150).scrolls, "a phone held upright")
        #expect(!Self.room(page: 280, rows: 150).scrolls, "a result's height exactly")
        #expect(Self.room(page: 279, rows: 150).scrolls, "a point less")
        #expect(Self.room(page: 160, rows: 150).scrolls, "a phone on its side")
        #expect(!Self.room(page: 279, rows: 150, header: 0).scrolls, "no count, no result: a message takes what's left")
    }

    @Test("What the search is about counts with how it is asked")
    func theLinesUnderTheRowsCount() {
        var room = Self.room(page: 320, rows: 150)
        #expect(!room.scrolls)
        room.scope = 41
        room.settle(least: Self.result)
        #expect(room.scrolls, "one line more, and a result has no room")
        #expect(room.left == 99)
    }

    @Test("A height at the edge doesn't move the rows back and forth")
    func theEdgeHolds() {
        var room = Self.room(page: 279, rows: 150)
        #expect(room.scrolls)
        room.page = 280
        room.settle(least: Self.result)
        #expect(room.scrolls, "a result's height again, which alone doesn't bring them back")
        room.page = 279 + SearchRowsRoom.slack
        room.settle(least: Self.result)
        #expect(room.scrolls)
        room.page = 280 + SearchRowsRoom.slack
        room.settle(least: Self.result)
        #expect(!room.scrolls, "and the slack over it does")
        room.page = 280
        room.settle(least: Self.result)
        #expect(!room.scrolls)
    }

    @Test("The rows stay as they are while the field has the keyboard, and nothing is decided before the page is measured")
    func theKeyboardHoldsTheRows() {
        var room = Self.room(page: 279, rows: 150)
        room.isHeld = true
        room.page = 420
        room.settle(least: Self.result)
        #expect(room.scrolls, "the banner has given way to the keyboard, so the page is taller")
        room.isHeld = false
        room.page = 279
        room.settle(least: Self.result)
        #expect(room.scrolls)

        var unmeasured = SearchRowsRoom()
        unmeasured.asking = 150
        unmeasured.settle(least: Self.result)
        #expect(!unmeasured.scrolls)
    }

    @Test("The selection's bar, which stays, takes its height from the results only where the rows scroll")
    func theSelectionsBarCounts() {
        var room = Self.room(page: 300, rows: 150)
        room.pinned = 50
        #expect(room.left == 120, "among the rows that stay it's counted with them")
        room.page = 270
        room.settle(least: Self.result)
        #expect(room.scrolls)
        #expect(room.left == 40)
    }
}

// MARK: - ResultsPlaceTests

/// Which result Search's list comes back to when it's laid out anew (row L200). The turn itself is `SearchOnItsSideTests`'.
///
/// Version history:
///   1.0 — 2026-12-31 (row L200): initial implementation
@Suite("The result a turned list comes back to")
@MainActor
struct ResultsPlaceTests {

    private static let page = (1...25).map { "d\($0)" }

    /// The results `from` to `to`, 100 points each, the first of them at `y`, in a list that begins at 200 and is at rest.
    private static func place(from: Int, to: Int, at y: CGFloat) -> ResultsPlace {
        let place = ResultsPlace()
        place.top = 200
        for (step, number) in (from...to).enumerated() {
            place.record("d\(number)", at: CGRect(x: 0, y: y + CGFloat(step) * 100, width: 375, height: 100))
        }
        place.note(among: page)
        return place
    }

    @Test("The first result with two lines or half of itself under the list's top is the one")
    func theFirstThatCanBeRead() {
        #expect(Self.place(from: 9, to: 13, at: 100).anchor(among: Self.page) == "d10", "the ninth is over the top, and the tenth at it")
        #expect(Self.place(from: 9, to: 13, at: 145).anchor(among: Self.page) == "d9", "45 points of the ninth are left")
        #expect(Self.place(from: 9, to: 13, at: 140).anchor(among: Self.page) == "d10", "40 aren't enough")
    }

    @Test("A list at its own top stays as it is, with the rows over the results or without")
    func theTopStaysTheTop() {
        for y in [200, 365] as [CGFloat] {
            #expect(Self.place(from: 1, to: 4, at: y).anchor(among: Self.page) == nil)
        }
        #expect(Self.place(from: 1, to: 4, at: 190).anchor(among: Self.page) == "d1", "ten points on, it's the first result that is held")
        #expect(ResultsPlace().anchor(among: Self.page) == nil, "a list that has just come up")
    }

    @Test("Where the result has gone from the list the next one is brought back, and none from another list")
    func theResultHasGone() {
        let place = Self.place(from: 9, to: 13, at: 200)
        #expect(place.anchor(among: Self.page) == "d9")
        #expect(place.anchor(among: Self.page.filter { $0 != "d9" && $0 != "d10" }) == "d11", "Checklist Mode hides what has been read")
        #expect(place.anchor(among: ["e1", "e2"]) == nil)
        #expect(place.anchor(among: []) == nil)
    }

    @Test("A result that has left the screen isn't the one at the top")
    func offTheScreen() {
        let place = Self.place(from: 9, to: 13, at: 200)
        place.record("d9", at: nil)
        place.note(among: Self.page)
        #expect(place.anchor(among: Self.page) == "d10")
        // With nothing on the screen, as behind a document, what was noted stands.
        for number in 9...13 { place.record("d\(number)", at: nil) }
        place.note(among: Self.page)
        #expect(place.anchor(among: Self.page) == "d10")
    }
}

// MARK: - ReadingPlaceTests

/// How far the reading made in another's place is to go, and that it goes there once its list is up (row L200). The turn itself is
/// `SearchOnItsSideTests`'.
///
/// Version history:
///   1.0 — 2026-12-31 (row L200): initial implementation
@Suite("Where a reading made anew is put")
@MainActor
struct ReadingPlaceTests {

    @Test("The same reading of the same search goes as far as the last one had, down and sideways")
    func theSameReading() {
        let place = ReadingPlace()
        #expect(place.wayBack(to: ["concordance", "3", "0", "leftContext"]) == nil, "nothing has been read yet")
        place.record(CGPoint(x: 212, y: 640), of: ["concordance", "3", "0", "leftContext"])
        #expect(place.wayBack(to: ["concordance", "3", "0", "leftContext"]) == CGPoint(x: 212, y: 640))
        place.record(CGPoint(x: 212, y: 0), of: ["concordance", "3", "0", "leftContext"])
        #expect(place.wayBack(to: ["concordance", "3", "0", "leftContext"]) == CGPoint(x: 212, y: 0), "at its top, but to the side")
    }

    @Test("Another reading, search, page or order begins at its own top, and so does one that had not been scrolled",
          arguments: [["collocates", "3", "0", "leftContext"], ["concordance", "4", "0", "leftContext"],
                      ["concordance", "3", "1", "leftContext"], ["concordance", "3", "0", "document"]])
    func anotherReading(shown: [String]) {
        let place = ReadingPlace()
        place.record(CGPoint(x: 0, y: 640), of: ["concordance", "3", "0", "leftContext"])
        #expect(place.wayBack(to: shown) == nil)
        place.record(.zero, of: shown)
        #expect(place.wayBack(to: shown) == nil)
    }

    /// A reading as the three are: a line of its own over a list, which comes up once what it shows has been read.
    private struct Reading: View {
        let place: ReadingPlace
        let shown: AnyHashable
        /// How long the read takes.
        let wait: Duration
        @State private var isRead = false

        var body: some View {
            VStack(spacing: 0) {
                Color.blue.frame(height: 40)
                if isRead {
                    List(0..<200, id: \.self) { Text(verbatim: "Line \($0)") }
                        .listStyle(.plain)
                        .modifier(ComesUpInReading())
                } else {
                    ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .modifier(KeepsReadingPlace(place: place, shown: shown))
            .task {
                try? await Task.sleep(for: wait)
                isRead = true
            }
        }
    }

    /// The Timeline reads its dates first, and Collocates the words around every match, so a list can come up seconds after the
    /// reading does. On this row's first code the reading was looked for in its first half second alone, and the second case failed.
    @Test("A reading is put back however long its list takes to come up, and noted again from there", arguments: [0, 1_500])
    func aLateListIsPutBack(wait: Int) async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
                                 "The test host has no window scene to lay out in")
        let place = ReadingPlace(), shown: AnyHashable = ["timeline", "3", "list"]
        place.record(CGPoint(x: 0, y: 1_200), of: shown)
        let controller = UIHostingController(rootView: Reading(place: place, shown: shown, wait: .milliseconds(wait)))
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 320, height: 480)
        window.rootViewController = controller
        window.isHidden = false
        defer {
            window.isHidden = true
            window.rootViewController = nil
        }
        func list(in view: UIView) -> UIScrollView? {
            view as? UIScrollView ?? view.subviews.lazy.compactMap { list(in: $0) }.first
        }
        func gone() -> CGFloat? { list(in: controller.view).map { $0.contentOffset.y + $0.adjustedContentInset.top } }
        // Within a row of where it was: the list learns its rows' heights as it draws them.
        for _ in 0..<300 where abs((gone() ?? 0) - 1_200) > 44 { try await Task.sleep(for: .milliseconds(20)) }
        #expect(abs((gone() ?? 0) - 1_200) <= 44, "the list is \(gone() ?? -1) points down, not 1,200")

        // Past the last look, what the reader moves is what the next one goes back to.
        try await Task.sleep(for: .milliseconds(800))
        let reading = try #require(list(in: controller.view), "the list has gone")
        reading.contentOffset = CGPoint(x: 0, y: 300 - reading.adjustedContentInset.top)
        #expect(place.wayBack(to: shown) == CGPoint(x: 0, y: 300))
    }
}
