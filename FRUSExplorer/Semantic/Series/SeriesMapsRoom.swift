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

/// What folds to one line over and under a map of *Series Maps*, so that the map keeps a share of the page (row L189,
/// #2380; answer 901 folded the introduction first).
///
/// **The introduction over a map folds first, and what stands under the map second.** Each becomes a line that says what it
/// holds, and a touch opens it in a sheet, which scrolls and has *Done*. Nothing folds on the Mac, whose text has one size
/// and whose window is no shorter than 520 points.
///
/// Both ask the same question: whether the map would keep its share with the two of them as they'd be drawn. What stands under
/// a map can't be measured while it's folded, so ``heightUnderTheMap(line:with:in:)`` tells it from the height of a line of
/// its text. The figures are what an iPhone SE, an iPhone 17 and an iPad measured on 2026-12-28, for the map that needs the
/// most, so that the three maps fold alike and a reader who goes from one to another finds the map where it was.
///
/// Version history:
///   1.0 — 2026-12-28 (row L189, #2380): initial implementation
///   1.1 — 2027-01-01 (row L217): the menu that shows one kind of source, era or download alone is counted where it has a line of its own
@MainActor
enum SeriesMapsRoom {

    /// The least of the page's height that a map keeps with no card open: a third.
    static let leastShare: CGFloat = 1.0 / 3.0

    /// What stands under a map besides its own line and the controls.
    struct Additions: OptionSet {
        /// The additions, a bit each.
        let rawValue: Int
        /// A chosen scope's own line, which says what it holds, and its longer name.
        static let scope = Additions(rawValue: 1)
        /// A slice's way back, where it stands under the slice, and its longer line.
        static let slice = Additions(rawValue: 2)
        /// *Your Research*, among the controls of a reader who has tags, collections, working corpora or saved searches.
        static let sets = Additions(rawValue: 4)
        /// The menu that shows one kind of source, era or download alone (`SemanticMapKindMenu`), at an accessibility text size, where it
        /// has a line of its own under *Color by*. At the other sizes it's beside it.
        static let kinds = Additions(rawValue: 8)
    }

    /// Whether the introduction over a map is one line: at the text sizes at which Search's Meaning strip is one
    /// (``SemanticModeStrip/drawsRow(at:onPhone:)``), and wherever, whole, it would leave the map less than its share, as on
    /// an iPhone SE and on an iPhone held sideways.
    ///
    /// - Parameters:
    ///   - size: The reader's text size.
    ///   - onPhone: Whether the app runs on an iPhone.
    ///   - height: The introduction's height, whole, or 0 before it is measured.
    ///   - page: The page's size, or zero before it is measured.
    ///   - line: The height of a line of the controls' text at that size.
    ///   - additions: What else stands under the map.
    /// - Returns: `true` for one line.
    static func foldsIntroduction(at size: DynamicTypeSize, onPhone: Bool, height: CGFloat, in page: CGSize,
                                  line: CGFloat, with additions: Additions) -> Bool {
        #if os(iOS)
        SemanticModeStrip.drawsRow(at: size, onPhone: onPhone)
            || (page.height > 0
                && !leavesTheMapItsShare(height + heightUnderTheMap(line: line, with: additions, in: page), in: page))
        #else
        false
        #endif
    }

    /// Whether what stands under a map is one line: its own line, the scope, the colors and their key. It is where the map
    /// would keep less than its share under an introduction of one line, so the introduction has folded wherever this has.
    ///
    /// - Parameters:
    ///   - size: The reader's text size.
    ///   - page: The page's size, or zero before it is measured.
    ///   - line: The height of a line of the controls' text at that size.
    ///   - additions: What else stands under the map.
    /// - Returns: `true` for one line.
    static func foldsControls(at size: DynamicTypeSize, in page: CGSize, line: CGFloat, with additions: Additions) -> Bool {
        #if os(iOS)
        guard page.height > 0 else { return size.isAccessibilitySize }
        return !leavesTheMapItsShare(introductionLine(line: line)
                                        + heightUnderTheMap(line: line, with: additions, in: page), in: page)
        #else
        false
        #endif
    }

    /// The height of what stands under a map, whole: the map's own line, the scope, the colors and their key, and what else
    /// there is.
    ///
    /// - Parameters:
    ///   - line: The height of a line of the controls' text.
    ///   - additions: What else stands under the map.
    ///   - page: The page's size.
    /// - Returns: Points, within a tenth of what was measured at every size at which the answer is near.
    static func heightUnderTheMap(line: CGFloat, with additions: Additions, in page: CGSize) -> CGFloat {
        let slice: CGFloat = additions.contains(.slice) ? 2.5 * line + 40 : 0
        let isScoped = additions.contains(.scope)
        let rows = scopeRows(line: line, with: additions, width: page.width), row = 1.1 * line + 15.6
        guard page.width < 500 else {
            let more = CGFloat(rows - scopeRows(line: line, with: [], width: page.width))
            return (isScoped ? 14.5 : 12) * line + more * row + slice
        }
        // The kinds' menu is a line of the body's text, which is 1.3 of these at most. A wider page's 12 lines have room for it already: they come
        // to 468 points at the third accessibility size, where what an iPad has under a map measured 351 at most.
        let kinds: CGFloat = additions.contains(.kinds) ? 1.3 * line : 0
        return (isScoped ? 21 : 16.5) * line - 10 + CGFloat(rows - 2) * row + slice + kinds
    }

    /// How many rows the scope, *Administration*, *Your Research* and *Dates* take, by the three layouts that the page's own
    /// controls try (`SemanticMapSpikeView.scopeControls(inSheet:)`): one row; the scope over the rest; and the scope beside
    /// *Dates*' calendar over a row for each of the others. The widths are the chips' at the standard text size, on an iPhone
    /// 17, of which 22 points don't grow with the text.
    ///
    /// - Parameters:
    ///   - line: The height of a line of the controls' text.
    ///   - additions: What else stands under the map.
    ///   - width: The page's width.
    /// - Returns: One, two or three.
    static func scopeRows(line: CGFloat, with additions: Additions, width: CGFloat) -> Int {
        func row(_ chips: [CGFloat]) -> CGFloat {
            chips.reduce(CGFloat(chips.count - 1) * 8) { $0 + 22 + ($1 - 22) * line / 16 }
        }
        // A scope's own name is longer than "Whole corpus": "October 16 to 28, 1962".
        let scope: CGFloat = additions.contains(.scope) ? 186 : 133
        let hasSets = additions.contains(.sets), rest: [CGFloat] = hasSets ? [123, 121, 75] : [123, 75], room = width - 32
        if row([scope] + rest) <= room { return 1 }
        return row(rest) <= room || !hasSets ? 2 : 3
    }

    /// The height of an introduction folded to its line, which is of two lines of text at the largest sizes, no taller there
    /// for being smaller (`SeriesMapsLine`).
    ///
    /// - Parameter line: The height of a line of the controls' text.
    /// - Returns: Points.
    static func introductionLine(line: CGFloat) -> CGFloat { min(100, 3.5 * line - 14) }

    /// Whether a map keeps its share of a page beside what is drawn over and under it.
    ///
    /// - Parameters:
    ///   - height: What is drawn over and under the map.
    ///   - page: The page's size.
    /// - Returns: `true` where it does.
    private static func leavesTheMapItsShare(_ height: CGFloat, in page: CGSize) -> Bool {
        height <= page.height * (1 - leastShare)
    }
}

/// A line that folds something away: a symbol, the words that say what it holds, and the symbol that says there's more.
///
/// At an accessibility text size the words take two lines at most, or one on an iPhone held sideways, where a second is a fifth
/// of the map's height, and are smaller where those don't hold them. The symbols are small ones there: at the largest size they
/// took a third of the row, and the words lost their end.
///
/// Version history:
///   1.0 — 2026-12-25 (R14, the owner's answer 901): initial implementation, for the introduction over a map
///   1.1 — 2026-12-28 (row L189, #2380): for what stands under a map as well, with a symbol of its own and a second line
struct SeriesMapsLine: View {
    /// The words.
    let words: String
    /// What follows them, or `nil`: after a middle dot where one line holds both, and otherwise on a line of its own.
    var second: String?
    /// What VoiceOver calls the line, or `nil` for its words. It's set under the line's background: set on the whole line, it gave
    /// the button the background's frame, which over a map reaches up behind the bar, over the bar's own buttons (row L189).
    var spoken: String?
    /// The symbol before them.
    let systemImage: String
    /// The symbol after them.
    var more = "info.circle"
    /// Shows the rest.
    let open: () -> Void

    @Environment(\.dynamicTypeSize) private var textSize
    #if os(iOS)
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    #endif

    /// The longest name, in characters, that one line holds on an iPhone SE at the largest text size, smaller as it is there:
    /// "FRUS, 1961–1963, vol. XI".
    private static let longestOnALine = 24

    /// The most lines the words take, or `nil` for as many as they need.
    private var mostLines: Int? {
        guard textSize.isAccessibilitySize else { return second == nil ? nil : 2 }
        #if os(iOS)
        return verticalSizeClass == .compact ? 1 : 2
        #else
        return 2
        #endif
    }

    /// The words, and what follows them. A break of its own parts the two, since a text that shrinks to fit two lines breaks
    /// anywhere: at the largest size the second line began with the dot, or with the end of a volume's name. A longer name, such as
    /// a saved search's, runs on, and is cut in the middle where two lines don't hold it, so that what follows is there.
    @ViewBuilder
    private var text: some View {
        if let second {
            ViewThatFits(in: .horizontal) {
                Text(verbatim: words + " · " + second).lineLimit(1)
                Text(verbatim: words.count <= Self.longestOnALine && mostLines != 1
                     ? words + "\n" + second : words + " · " + second.replacingOccurrences(of: " ", with: "\u{A0}"))
                    .lineLimit(mostLines)
            }
            .truncationMode(.middle)
        } else {
            Text(verbatim: words).lineLimit(mostLines)
        }
    }

    var body: some View {
        Button(action: open) {
            HStack(spacing: 6) {
                Image(systemName: systemImage).accessibilityHidden(true)
                text.minimumScaleFactor(textSize.isAccessibilitySize ? 0.45 : 1)
                Spacer(minLength: 8)
                Image(systemName: more).accessibilityHidden(true)
            }
            .imageScale(textSize.isAccessibilitySize ? .small : .medium)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: spoken ?? words))
        .background(.bar)
    }
}

#if os(iOS)
/// What a line folds away, whole: in a sheet that scrolls and has *Done* (R14, the owner's answer 901; row L189).
///
/// Version history:
///   1.0 — 2026-12-28 (row L189, #2380): initial implementation, from `SeriesMapsHeader`'s sheet
struct SeriesMapsSheet<Content: View>: View {
    /// Closes it.
    let close: () -> Void
    /// What it shows.
    @ViewBuilder let content: () -> Content

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) { content() }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "common.done", defaultValue: "Done"), action: close)
                }
            }
        }
    }
}
#endif
