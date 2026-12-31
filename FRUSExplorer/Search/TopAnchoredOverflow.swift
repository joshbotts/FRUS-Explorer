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

// MARK: - TopAnchoredOverflow

/// Lays a view out in the room it is offered, and where the view is taller than that room lets it
/// run out at the bottom only (#1576 lane 3).
///
/// ## Why
///
/// A view that needs more height than its parent offers reports the height it needs, and the
/// parent centres it: it runs out equally above and below, and so does everything attached to its
/// edges. The Search screen's results are the base that the mode picker, the actions bar and the
/// Query Inspector are attached above as safe-area insets. Seen 2026-10-10 on an iPhone 17e at
/// the third accessibility size, with Checklist Mode on and the tab shell's banner showing, on
/// this lane's code with two things taken out, this layout and the results column's scrolling
/// rows: the count header and the checklist's strip needed more than the room between the Query
/// Inspector and the banner, the mode picker drew about 35 pt up, behind the search field, the
/// strip's Undo was cut off by the banner, and no result showed. `TopAnchoredOverflowTests`
/// holds the same arrangement in small, with a control that fails if SwiftUI stops centring.
///
/// With the scrolling rows in, the list reading gives way by itself and this layout has nothing
/// to do there; nor, on the same day's evidence, has it with the Timeline reading or with All
/// Results Reviewed, which give way too. It is for a reading that cannot: Collocates has controls
/// of its own above its list. Seen on the iPhone 17e at the largest accessibility size, with this
/// layout out and the scrolling rows in: the Collocates reading put the mode picker behind the
/// search field and the actions bar half behind it.
/// `ResultSelectionBarFitTests.testCollocatesTallerThanTheirRoomLeaveTheModePickerInPlace` is
/// the test of it on the Search screen.
///
/// Inside this layout the view still has the height it needs. What changes is what the parent is
/// told: never more than was offered. So the parent has nothing to centre, the bars stay at their
/// edges, and the part that does not fit is below the room, where the banner covers it.
///
/// ## What it does not change
///
/// A view that fits reports its own size, as it did without the layout, and is placed where it
/// was. A view that fills the room it is offered, as a list does, is offered the same room.
///
/// It is not a way to make content reachable: what runs out at the bottom cannot be scrolled to.
/// The content has to give way by itself, as ``SearchView``'s results column does.
///
/// More than one view is laid from the top over the others, each as if it were alone.
///
/// Version history:
///   1.0 — #1576 lane 3: initial implementation
struct TopAnchoredOverflow: Layout {

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        var needed = CGSize.zero
        for subview in subviews {
            let size = subview.sizeThatFits(proposal)
            needed.width = max(needed.width, size.width)
            needed.height = max(needed.height, size.height)
        }
        return CGSize(width: needed.width,
                      height: Self.reportedHeight(needed: needed.height, offered: proposal.height))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews,
                       cache: inout ()) {
        let room = ProposedViewSize(width: bounds.width, height: bounds.height)
        for subview in subviews {
            subview.place(at: CGPoint(x: bounds.midX, y: bounds.minY), anchor: .top, proposal: room)
        }
    }

    /// The height the layout reports for content that needs `needed` in a room of `offered`: the
    /// content's own where it fits, and the room's where it does not.
    ///
    /// - Parameters:
    ///   - needed: The height the content takes when offered the room.
    ///   - offered: The room's height, or `nil` when the parent asks for the ideal size.
    /// - Returns: The height to report to the parent.
    static func reportedHeight(needed: CGFloat, offered: CGFloat?) -> CGFloat {
        guard let offered else { return needed }
        return min(needed, offered)
    }
}

// MARK: - SearchRowsRoom

/// Whether the rows over Search's results stay above them or scroll with them, on iPhone and iPad (row L200, #2365).
///
/// ## Why
///
/// How a search is asked, what narrows it, and what it runs inside stand over the results, pinned there as safe-area insets, so
/// that a list doesn't lose its first rows under them. They take the height they need whatever is left. On an iPhone SE on its
/// side, with 375 points from edge to edge, the search field, these rows, the results' count and the tab shell's banner took
/// all of it: no result showed, and at the largest text size the choice of Keywords or Meaning was behind the field.
///
/// So where a result has no room under the rows, they scroll with the results, as the first rows of the list. Nothing is out of
/// reach, and a scroll gives the results the whole of the page.
///
/// ## What it measures
///
/// Each part's own height, which is the same wherever the part stands, and never the room the results have at the moment: that
/// depends on the answer, and the two would chase each other. ``slack`` keeps a height at the very edge from going back and forth.
///
/// ``isHeld`` is for the keyboard. The tab shell's banner gives way to it (#1070), so the page grows as the reader begins to type
/// and shrinks as they finish, and a list drawn anew for that would lose their place in it.
///
/// Version history:
///   1.0 — 2026-12-31 (row L200, #2365): initial implementation
struct SearchRowsRoom: Equatable {

    /// The height between the search field and what stands at the foot of the screen, a keyboard apart. Zero until it's measured.
    var page: CGFloat = 0
    /// How the search is asked and what narrows it: Keywords or Meaning, the buttons, the strip and *Narrowed by*.
    var asking: CGFloat = 0
    /// What the search is about: *Working on*, the set it runs inside, and its volumes.
    var scope: CGFloat = 0
    /// What stands between those and the first result: the count, and Checklist Mode's strip. Zero where no result shows.
    var header: CGFloat = 0
    /// The bar that stays over the results while they're being selected, where the other rows scroll.
    var pinned: CGFloat = 0
    /// Whether the answer is held as it is, while the search field has the keyboard.
    var isHeld = false

    /// Whether the rows scroll with the results.
    private(set) var scrolls = false

    /// How much more room than a result needs there has to be before rows that scroll are pinned again.
    static let slack: CGFloat = 12

    /// What the rows leave for the results. Under rows that scroll, it's what shows of them before a scroll, and can be negative.
    var left: CGFloat { page - asking - scope - header - (scrolls ? pinned : 0) }

    /// Decides again, by what has been measured.
    ///
    /// - Parameter least: The height a result needs, at the reader's text size.
    mutating func settle(least: CGFloat) {
        guard page > 0, !isHeld else { return }
        if scrolls {
            if left >= least + Self.slack { scrolls = false }
        } else if left < least {
            scrolls = true
        }
    }
}

// MARK: - ResultsPlace

/// Which result stands at the top of Search's list, so that the list comes back to it when it's laid out anew (row L200, #2365).
///
/// A list keeps its place in points. Turning a phone gives each result another height, and takes the rows over the results in
/// among the list's own or gives them back, so the same points are another result's: one that stood 23rd gave way to the 21st.
/// A document read with the phone turned does the same on the way back, and so does a line that comes or goes over the results at
/// the largest text sizes.
///
/// It isn't observed: it's written as the reader scrolls, and nothing is drawn from it.
///
/// Version history:
///   1.0 — 2026-12-31 (row L200): initial implementation
@MainActor
final class ResultsPlace {

    /// Where the results on the screen stand, in the window.
    private var frames: [String: CGRect] = [:]
    /// Where the list begins, in the window: under the field, or under the rows that stay.
    var top: CGFloat = 0
    /// Whether the list is at rest.
    var isAtRest = true
    /// The page's results from the one at the top on, in their order, as the list last came to rest. Empty where the list was at
    /// its own top.
    private var fromTheTop: [String] = []

    /// Records where a result stands, or that it has left the screen.
    func record(_ id: String, at frame: CGRect?) { frames[id] = frame }

    /// Notes the result at the top: the first with half of itself, or two lines, under the list's top.
    ///
    /// - Parameter results: The page's results, in their order.
    func note(among results: [String]) {
        let first = results.firstIndex { id in
            guard let frame = frames[id] else { return false }
            return frame.maxY - top > min(44, frame.height / 2)
        }
        guard let first, let frame = frames[results[first]] else { return }
        fromTheTop = first == 0 && frame.minY >= top - 1 ? [] : Array(results[first...])
    }

    /// The result to bring back to the top: the one noted or, where Checklist Mode has hidden that since, the next.
    ///
    /// - Parameter results: The page's results, in their order.
    /// - Returns: The result's id, or `nil` where the list can stay as it is.
    func anchor(among results: [String]) -> String? {
        let here = Set(results)
        return fromTheTop.first(where: here.contains)
    }
}

extension EnvironmentValues {
    /// Where the rows of Search's list record their places.
    @Entry var resultsPlace: ResultsPlace?
}

/// Brings Search's list back to the result that stood at its top, when the list is laid out anew (``ResultsPlace``).
///
/// It belongs inside the list's identity, whose place it keeps: another page, or another search, is another list, at its top.
struct KeepsPlaceInResults: ViewModifier {
    /// The page's results, in their order.
    let results: [String]
    /// Whether the rows over the results are the list's own first rows.
    let rowsScroll: Bool

    @State private var place = ResultsPlace()
    @State private var width: CGFloat = 0
    /// The way back that is under way, which the next one replaces.
    @State private var wayBack: Task<Void, Never>?

    func body(content: Content) -> some View {
        ScrollViewReader { proxy in
            content
                .environment(\.resultsPlace, place)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
                    place.top = frame.minY
                    if width != frame.width { width = frame.width }
                }
                .onScrollPhaseChange { _, phase in
                    place.isAtRest = phase == .idle
                    if place.isAtRest { place.note(among: results) }
                }
                .onChange(of: width) { was, _ in if was > 0 { goBack(by: proxy) } }
                .onChange(of: rowsScroll) { goBack(by: proxy) }
                // Another order, or a row less, with no scroll to say so.
                .task(id: results) {
                    try? await Task.sleep(for: .milliseconds(600))
                    if !Task.isCancelled, place.isAtRest { place.note(among: results) }
                }
        }
    }

    /// Once the list has its new rows, and again once the turn is over: the rows that stay come back over the list as it ends.
    private func goBack(by proxy: ScrollViewProxy) {
        guard let result = place.anchor(among: results) else { return }
        wayBack?.cancel()
        wayBack = Task {
            for wait in [20, 450] {
                try? await Task.sleep(for: .milliseconds(wait))
                guard !Task.isCancelled, place.isAtRest else { return }
                proxy.scrollTo(result, anchor: .top)
            }
        }
    }
}

/// Records where one result stands (``ResultsPlace``).
struct StandsInResults: ViewModifier {
    /// The result's id.
    let id: String
    @Environment(\.resultsPlace) private var place

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { place?.record(id, at: $0) }
            .onDisappear { place?.record(id, at: nil) }
    }
}

// MARK: - ReadingPlace

/// How far a reading of the results other than the list has been scrolled, for the one made in its place when a phone is turned
/// (row L200).
///
/// The list stays one view whatever the layout, and keeps its place itself (``KeepsPlaceInResults``). The Concordance, Collocates
/// and the Timeline stand in a page that scrolls where the rows over them do, and in a column where the rows stay, so a turn makes
/// each of them anew. The Concordance's lines have one height at every width, so the same offset is the same line, and as far to
/// the side.
///
/// A reading made anew can take a while to have its list again: the Timeline reads its dates first, and Collocates the words
/// around every match. So the list says when it comes up (``ComesUpInReading``), and it's put back then.
///
/// Version history:
///   1.0 — 2026-12-31 (row L200): initial implementation
@MainActor
final class ReadingPlace {
    /// What the reading showed. Another search, page or order begins at its own top.
    fileprivate(set) var shown: AnyHashable?
    /// How far it had gone from its own top and left edge.
    fileprivate(set) var offset = CGPoint.zero
    #if os(iOS)
    /// What puts the reading on the screen back where it was.
    fileprivate weak var follower: ReadingScroll.Follower?
    #endif

    /// The reading's list has come up, and can be put back.
    func listCameUp() {
        #if os(iOS)
        follower?.look()
        #endif
    }

    /// Records how far a reading has gone.
    func record(_ offset: CGPoint, of shown: AnyHashable) {
        self.shown = shown
        self.offset = offset
    }

    /// How far a reading that shows `shown` is to go: as far as the last one had, or nowhere where that showed something else.
    func wayBack(to shown: AnyHashable) -> CGPoint? {
        guard self.shown == shown, offset.x > 1 || offset.y > 1 else { return nil }
        return offset
    }
}

extension EnvironmentValues {
    /// Where the reading around a list keeps its place. None where the reading is never made anew, as on the Mac and in Collections.
    @Entry var readingPlace: ReadingPlace?
}

/// Says that the list or table of a reading is up (``ReadingPlace``). It belongs on the list itself, inside ``KeepsReadingPlace``.
struct ComesUpInReading: ViewModifier {
    @Environment(\.readingPlace) private var place

    func body(content: Content) -> some View { content.onAppear { place?.listCameUp() } }
}

/// Puts a reading back where the reader had it, when it's made anew (``ReadingPlace``).
struct KeepsReadingPlace: ViewModifier {
    /// Where the last one stood. The host keeps it.
    let place: ReadingPlace
    /// What the reading shows.
    let shown: AnyHashable

    func body(content: Content) -> some View {
        #if os(iOS)
        content
            .environment(\.readingPlace, place)
            .background { ReadingScroll(place: place, shown: shown).accessibilityHidden(true) }
        #else
        // A window on the Mac isn't turned, and its layout is one.
        content
        #endif
    }
}

#if os(iOS)
/// Finds the scroll view of the reading it's behind, notes how far that goes, and takes a new one back.
///
/// By UIKit, since the three readings are a table that scrolls both ways and two lists, and SwiftUI says how far a list has gone
/// but can't be told where to put it.
private struct ReadingScroll: UIViewRepresentable {
    let place: ReadingPlace
    let shown: AnyHashable

    func makeUIView(context: Context) -> Follower { Follower(place: place, shown: shown) }
    func updateUIView(_ follower: Follower, context: Context) { follower.shown = shown }

    /// The view behind the reading, as big as it is.
    final class Follower: UIView {
        private let place: ReadingPlace
        /// What the reading shows now. What is noted from here on is of that.
        var shown: AnyHashable { didSet { if shown != oldValue { wayBack = nil } } }
        /// Where the new reading is to go, until it's there.
        private var wayBack: CGPoint?
        private weak var reading: UIScrollView?
        private var follows: NSKeyValueObservation?
        private var looking: Task<Void, Never>?

        init(place: ReadingPlace, shown: AnyHashable) {
            self.place = place
            self.shown = shown
            wayBack = place.wayBack(to: shown)
            super.init(frame: .zero)
            isUserInteractionEnabled = false
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("init(coder:) isn't used") }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            guard window != nil else { return }
            place.follower = self
            if reading == nil { look() }
        }

        /// Looks for the reading's scroll view, and takes it back once it's there: as this comes up, and again as the list does,
        /// which can be a read of the index later. The way back is kept until then.
        func look() {
            if reading?.window == nil { reading = nil; follows = nil }
            looking?.cancel()
            looking = Task { [weak self] in
                // The list's own view comes up a moment after SwiftUI says so, and a lazy table learns how tall it is as it's drawn.
                for wait in [20, 120, 400] {
                    try? await Task.sleep(for: .milliseconds(wait))
                    guard !Task.isCancelled else { return }
                    self?.goBack()
                }
                if self?.reading != nil { self?.wayBack = nil }
            }
        }

        private func goBack() {
            guard window != nil, !bounds.isEmpty, let reading = reading ?? find() else { return }
            if self.reading == nil { follow(reading) }
            let page = page()
            guard let wayBack, !isTheReaders(reading), page.map(isTheReaders) != true else { return }
            let inset = reading.adjustedContentInset
            let furthest = CGPoint(x: max(0, reading.contentSize.width + inset.left + inset.right - reading.bounds.width),
                                   y: max(0, reading.contentSize.height + inset.top + inset.bottom - reading.bounds.height))
            reading.contentOffset = CGPoint(x: min(wayBack.x, furthest.x) - inset.left, y: min(wayBack.y, furthest.y) - inset.top)
            // In a page that scrolls, past the rows over the reading as well.
            if wayBack.y > 1, let page {
                page.contentOffset.y = min(convert(CGPoint.zero, to: page).y - page.adjustedContentInset.top,
                                           max(-page.adjustedContentInset.top,
                                               page.contentSize.height + page.adjustedContentInset.bottom - page.bounds.height))
            }
        }

        /// Whether the reader is moving a scroll view, or has just let it go.
        private func isTheReaders(_ view: UIScrollView) -> Bool { view.isTracking || view.isDragging || view.isDecelerating }

        private func follow(_ reading: UIScrollView) {
            self.reading = reading
            follows = reading.observe(\.contentOffset) { [weak self] reading, _ in
                MainActor.assumeIsolated {
                    guard let self, self.wayBack == nil, reading.window != nil else { return }
                    self.place.record(CGPoint(x: reading.contentOffset.x + reading.adjustedContentInset.left,
                                              y: reading.contentOffset.y + reading.adjustedContentInset.top), of: self.shown)
                }
            }
        }

        /// The page this stands in, where the rows over it scroll.
        private func page() -> UIScrollView? {
            sequence(first: superview, next: { $0?.superview }).lazy.compactMap { $0 as? UIScrollView }.first
        }

        /// The scroll view that lies over this view: in the page it stands in, or on its own screen, and never in a sheet over that.
        private func find() -> UIScrollView? {
            let screen = sequence(first: self as UIView, next: { $0.superview }).first { $0.superview is UIWindow }
            guard let around = page() ?? screen else { return nil }
            let own = convert(bounds, to: nil)
            func all(_ view: UIView) -> [UIScrollView] {
                view.subviews.flatMap { ($0 as? UIScrollView).map { [$0] } ?? all($0) }
            }
            return all(around).max { overlap(of: $0, with: own) < overlap(of: $1, with: own) }
                .flatMap { overlap(of: $0, with: own) > own.width * own.height * 0.5 ? $0 : nil }
        }

        private func overlap(of view: UIView, with own: CGRect) -> CGFloat {
            let shared = view.convert(view.bounds, to: nil).intersection(own)
            return shared.isNull ? 0 : shared.width * shared.height
        }
    }
}
#endif
