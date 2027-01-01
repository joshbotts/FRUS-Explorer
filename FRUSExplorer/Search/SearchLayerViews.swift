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

// MARK: - SearchLayerBaseRow

/// The row that names a held base while a layer runs inside it (#1577 lane 4).
///
/// It takes the Keywords | Meaning control's place in the search screen's top inset, so the inset
/// does not gain a row: while a base is held the field runs the other engine and the control has
/// nothing to choose. One element for VoiceOver, "Searching within 100 closest matches to …", with its
/// close button as a child, "Stop searching within these results". The button keeps a 44-point target.
///
/// At the accessibility sizes it stays near the height of the control it replaces: its text is drawn at
/// XXXL, the largest standard size, in two lines at most, without the second line, and a touch and hold
/// shows the whole of both in the Large Content Viewer (VoiceOver reads both at every size). Grown to AX5
/// the sentence took three lines of 52 points on an iPhone 17, more than the inset has: SwiftUI centred
/// the inset, which put the row above the screen and the list's first row below it; and capped at AX1, as
/// the selection bar is, it still took three lines on an iPhone SE, and left no room for a result above
/// the tab shell's banner (`SearchLayerBaseRowFitTests`, 2026-10-17).
///
/// The sentences are ``PinnedResultBase``'s, so that a test can read them with no view.
///
/// Once a search has run inside the base, the row offers **Swap** before its close button (#1577 lane 7): the two
/// searches change places (``SearchLayerSwap``). A titled button, since an arrow alone beside the ✕ would not say what it
/// does; VoiceOver hears "Swap the two searches", with the two searches named in the hint. While a swap or any other
/// search runs it stays in the row, dimmed, so the sentence does not reflow under the reader.
///
/// Version history:
///   1.0 — #1577 lane 4: initial implementation
///   1.1 — #1577 lane 7: Swap
///   1.2 — 2026-12-31 (row L200): the glyph keeps the row's cap where the row stands in the list
struct SearchLayerBaseRow: View {

    /// The held base.
    let base: PinnedResultBase
    /// The swap the row offers, or `nil` while there is none: no search has run inside the base yet, or the base has
    /// no words of its own (``SearchLayerSwap``).
    var swap: SearchLayerSwap? = nil
    /// Whether Swap acts now: not while a search runs, a swap's own included.
    var canSwap: Bool = true
    /// Whether the close button acts now: not while a swap is under way, whose list the row goes on naming until the
    /// new one is held.
    var canLeave: Bool = true
    /// Swaps the base and the search inside it.
    var performSwap: () -> Void = {}
    /// Leaves the base: its rows come back, with no search.
    let leave: () -> Void

    /// The reader's text size, before the row's own cap: whether the row is drawn compact.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let compact = dynamicTypeSize.isAccessibilitySize
        HStack(alignment: .center, spacing: 8) {
            // The Meaning feature's glyph for a Meaning list, as the strip and the model offer use it. Its font is named, since a
            // list's row, which this is where the rows scroll, draws a glyph without one past the cap below.
            Image(systemName: base.kind == .meaning ? SemanticGlyph.feature : "magnifyingglass")
                .font(.body)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(base.rowDescription)
                    .font(.footnote)
                    .lineLimit(compact ? 2 : 3)
                    .fixedSize(horizontal: false, vertical: true)
                if !compact, let leftOut = base.leftOutDescription {
                    Text(leftOut)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel([base.accessibilityLabel, base.leftOutDescription]
                .compactMap { $0 }.joined(separator: ". "))
            .accessibilityShowsLargeContentViewer {
                Label([base.rowDescription, base.leftOutDescription].compactMap { $0 }.joined(separator: " "),
                      systemImage: base.kind == .meaning ? SemanticGlyph.feature : "magnifyingglass")
            }
            .accessibilityIdentifier("search.layer.base")
            if let swap {
                Button(action: performSwap) {
                    Label(SearchLayerCopy.swapTitle, systemImage: SearchLayerCopy.swapGlyph)
                        .labelStyle(.titleAndIcon)
                        .font(.footnote)
                        .lineLimit(1)
                        .fixedSize()
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.borderless)
                .disabled(!canSwap)
                .controlHelp(SearchLayerCopy.swapLabel, detail: SearchLayerCopy.swapHelp(swap),
                             systemImage: SearchLayerCopy.swapGlyph)
                .accessibilityIdentifier("search.layer.swap")
            }
            Button(action: leave) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
            .disabled(!canLeave)
            .controlHelp(
                String(localized: "search.layer.leave.a11y", defaultValue: "Stop searching within these results"),
                detail: String(localized: "search.layer.leave.help",
                               defaultValue: "Show the list you were searching within again, as it was"),
                systemImage: "xmark.circle.fill")
            .accessibilityIdentifier("search.layer.leave")
        }
        .padding(.leading)
        .padding(.trailing, 6)
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .background(.bar)
        .accessibilityElement(children: .contain)
    }
}

// MARK: - SearchLayerEmptyState

/// What the results area shows when a layer finds nothing (#1577 lane 4): what it looked in, and the
/// ways on from there.
///
/// Neither the keyword zero-state nor the corpus-wide Meaning fallback is shown while a base is held
/// (rule 7): the first diagnoses a term's absence across the library, and the second ignores every
/// filter and answers a different question. Words found nowhere in a Meaning list can be searched for
/// across the whole library, which leaves the base; or the reader goes back to the list.
///
/// Version history:
///   1.0 — #1577 lane 4: initial implementation
///   1.1 — #1577 lane 6: ``rankedStatement(route:disclosure:)``, an empty ranking of a whole match whose set held
///          documents, which says why none could be listed
struct SearchLayerEmptyState: View {

    /// What the layer looked in, and that it found nothing: the results header's sentence.
    let statement: String
    /// The command that searches the whole library for the layer's words, or `nil` where the layer
    /// was a ranking, whose question is no keyword search.
    let searchLibraryTitle: String?
    /// The command that goes back to the held list ("Back to the 100 Matches").
    let backTitle: String
    /// Leaves the base and runs the words across the library.
    let searchLibrary: () -> Void
    /// Leaves the base, putting its rows back.
    let back: () -> Void

    @ScaledMetric(relativeTo: .largeTitle) private var glyphSize: CGFloat = 40

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                Image(systemName: "doc.text.magnifyingglass")
                    .font(.system(size: FRUSTheme.cappedGlyphSize(glyphSize, base: 40)))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
                Text(statement)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("search.layer.empty.statement")
                if let searchLibraryTitle {
                    Button(searchLibraryTitle, action: searchLibrary)
                        .buttonStyle(.borderedProminent)
                        .accessibilityIdentifier("search.layer.empty.searchLibrary")
                }
                Button(backTitle, action: back)
                    .buttonStyle(.bordered)
                    .accessibilityIdentifier("search.layer.empty.back")
            }
            .padding()
            .frame(maxWidth: .infinity)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    /// "Search the Whole Library for These Words": the empty state's command for words found nowhere
    /// in a Meaning list.
    static var searchLibraryTitle: String {
        String(localized: "search.layer.empty.searchLibrary", defaultValue: "Search the Whole Library for These Words")
    }

    /// What an empty ranking says. A ranking returns its whole list, so it is empty only when the
    /// filters, or a working corpus applied since, removed every member.
    static var rankedStatement: String {
        String(localized: "search.layer.empty.ranked",
               defaultValue: "None of the results you are searching within passes your filters.")
    }

    /// What an empty ranking says, by what it ranked (#1577 lane 6).
    ///
    /// A ranking of a list's rows, and a ranking of a whole match whose set was empty, say
    /// ``rankedStatement``: the filters or a working corpus applied since removed every member. A ranking of a
    /// whole match whose set held documents is empty for another reason, since its filters narrowed the set before
    /// it was ranked: none of the documents could be ranked and the list held none of them to list unranked, or those
    /// ranked are not in this device's index. A search inside a set words those cases already
    /// (`SemanticUnscoredCopy.emptyInsideSet`), and a ranking of a whole match is one; "passes your filters" there
    /// would blame filters every one of the set passes.
    ///
    /// - Parameters:
    ///   - route: The rows' route, as the view model recorded it.
    ///   - disclosure: The ranking's disclosure, or `nil`.
    /// - Returns: The sentence.
    static func rankedStatement(route: ExecutedSearchRoute, disclosure: SemanticSearchBackend.Disclosure?) -> String {
        guard case .rankedByMeaning(_, let wholeMatch?) = route, wholeMatch.size > 0, let disclosure else {
            return rankedStatement
        }
        return SemanticUnscoredCopy.emptyInsideSet(
            setSize: wholeMatch.size, ranked: disclosure.rankedCount ?? 0, filteredOut: 0,
            volumes: disclosure.unscoredVolumes, downloading: disclosure.downloadingVolumes)
    }
}

// MARK: - SearchLayerCopy (the app's members)

/// The members of FRUSCoreKit's `SearchLayerCopy` that take an app type, which stay in the app (row Copy-6m).
extension SearchLayerCopy {
    /// What Swap will do, with both searches named (``SearchLayerCopy/swapHelp(direction:listQuery:layerQuery:)``).
    ///
    /// - Parameter swap: The swap the row offers.
    /// - Returns: The sentence.
    static func swapHelp(_ swap: SearchLayerSwap) -> String {
        swapHelp(direction: swap.direction, listQuery: swap.listQuery, layerQuery: swap.layerQuery)
    }

    /// The help of the plain label that takes the Keywords | Meaning control's place on the Mac while a list is held
    /// (``SearchLayerCopy/heldEngineHelp(engineName:)``).
    ///
    /// - Parameter engine: The engine the field runs inside the held list.
    /// - Returns: The help.
    static func heldEngineHelp(_ engine: SearchMode) -> String {
        heldEngineHelp(engineName: engine.label)
    }
}
