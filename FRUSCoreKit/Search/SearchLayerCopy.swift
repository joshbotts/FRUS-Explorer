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

import Foundation

// MARK: - SearchLayerCopy

/// The search screen's other words for a layer (#1577 lane 4), apart from the views so that a test can
/// read them.
///
/// Version history:
///   1.0 — #1577 lane 4: initial implementation
///   1.1 — #1577 lane 5: the Mac window's toolbar button and the label in the Keywords | Meaning control's place
///   1.2 — #1577 lane 6: the toolbar button's help over a list cut at its ceiling, which a question ranks whole
///   1.3 — #1577 lane 7: Swap's title, glyph, name and help
///   1.4 — plan of record §6g, found in A8: Swap's help quotes a search that is one phrase once, as the row does
///   1.5 — 2026-12-22 (row L169, the owner's answer 800): the line under a dimmed Save this search in the iPhone's and
///         iPad's menu has a string of its own, one sentence, which fits there; the Mac's help keeps its two
public enum SearchLayerCopy {

    /// The Sort menu's way into a ranking, on a keyword list: it is an order, as the menu's others are.
    public static var closestToAQuestion: String {
        String(localized: "search.layer.sort.closestToQuestion", defaultValue: "Closest to a Question…")
    }

    /// The Mac's help on Save this search while a base is held, when the button is off: a layered search
    /// is not saved (the owner's decision 4), and the durable form is the result set. A full sentence with its subject
    /// (row 1.1's copy pass, answer 423), since the button is a bookmark that shows no name.
    public static var saveSearchUnavailable: String {
        String(localized: "search.saveSearch.layered",
               defaultValue: "Save Search is off while you search within results. Save as Working Corpus keeps these results.")
    }

    /// What stands under a dimmed Save this search in the More menu on iPhone and iPad, while a base is held. It is one
    /// sentence and leaves the command's name out, since the name is right above it: at the default text size a menu
    /// draws three lines of type under an item's name and cuts the rest, and the help's two sentences need four or more.
    /// What keeps these results is the menu's next item, Save as Working Corpus… (row L169, the owner's answer 800).
    public static var saveSearchUnavailableInMenu: String {
        String(localized: "search.saveSearch.layered.menu",
               defaultValue: "This is off while you search within results.")
    }

    /// What VoiceOver hears when the reader leaves a base.
    public static var leftAnnouncement: String {
        String(localized: "search.layer.announce.leave",
               defaultValue: "Stopped searching within these results")
    }

    // MARK: Swap (#1577 lane 7)

    /// Swap's title on the row that names a held list, on iPhone, iPad and the Mac.
    public static var swapTitle: String {
        String(localized: "search.layer.swap", defaultValue: "Swap")
    }

    /// Swap's glyph: two arrows passing, which the Sort control's up and down arrows are not.
    public static let swapGlyph = "arrow.left.arrow.right"

    /// Swap's name for VoiceOver and the Large Content Viewer.
    public static var swapLabel: String {
        String(localized: "search.layer.swap.a11y", defaultValue: "Swap the two searches")
    }

    /// The line over the rows a ranking could not rank, which follow the ranked ones (rule 4).
    ///
    /// - Parameters:
    ///   - count: How many rows were not ranked.
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    /// - Returns: The line.
    public static func unrankedHeader(_ count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "search.layer.unranked.one",
                                     defaultValue: "%@ result not ranked by meaning"),
                         many: String(localized: "search.layer.unranked.many",
                                      defaultValue: "%@ results not ranked by meaning"),
                         locale: locale)
    }

    // MARK: The Mac's window (#1577 lane 5)

    /// The Mac Search window's toolbar button that holds the list on screen. Titled, as its neighbours are, and the
    /// same whichever way the layer will run, since a toolbar button's title is its place; its help says which.
    public static var searchWithinResults: String {
        String(localized: "search.layer.toolbar", defaultValue: "Search Within Results")
    }

    /// The toolbar button's help: what it will do with the list on screen, or why it does nothing now.
    ///
    /// Over a keyword list or a browse cut at its ceiling a question ranks the whole match and lists the closest of it
    /// (#1577 lane 6), so "every result stays listed" would be untrue there, and the help says what happens instead.
    ///
    /// - Parameters:
    ///   - direction: The way a layer over the list on screen would run, or `nil` when none can start.
    ///   - isHolding: Whether a list is held already, which is one reason none can start.
    ///   - cutAt: The list's ceiling where the list on screen was cut at it, so that a question would rank its whole
    ///     match; `nil` otherwise.
    ///   - locale: The locale that groups the ceiling; the user's own unless a test passes one.
    /// - Returns: The help.
    public static func searchWithinResultsHelp(_ direction: SearchLayerDirection?, isHolding: Bool,
                                               cutAt ceiling: Int? = nil,
                                               locale: Locale = .autoupdatingCurrent) -> String {
        if direction == .rankByMeaning, !isHolding, let ceiling {
            return String(format: String(localized: "search.layer.toolbar.help.rankWholeMatch %@",
                                         defaultValue: "Rank every result of this search by a question, not only those loaded. The closest %@ are listed."),
                          ceiling.formatted(.number.locale(locale)))
        }
        if isHolding {
            return String(localized: "search.layer.toolbar.help.held",
                          defaultValue: "You’re searching within results already. Stop searching within them to hold another list.")
        }
        switch direction {
        case .wordsInMatches?:
            return String(localized: "search.layer.toolbar.help.wordsInMatches",
                          defaultValue: "Find words in these closest matches. They keep their order, and only those that contain your words stay listed.")
        case .rankByMeaning?:
            return String(localized: "search.layer.toolbar.help.rankByMeaning",
                          defaultValue: "Rank these results by a question. Every result stays listed, the closest first.")
        case nil:
            return String(localized: "search.layer.toolbar.help.unavailable",
                          defaultValue: "Hold the list on screen and search inside it with the other engine: words in a Meaning search’s matches, or a question over keyword results.")
        }
    }

    /// What Swap will do, with both searches named: its help, its VoiceOver hint, and what VoiceOver hears as a swap
    /// starts. Each search is quoted as the row quotes the held list (`PinnedResultBase.quotable(_:)`), so words typed
    /// as one phrase, `"offset agreement"`, read “offset agreement”.
    ///
    /// - Parameters:
    ///   - direction: The way the search inside the new list runs: the other way from the held list's.
    ///   - listQuery: The words or question the new list is found by: the layer's, as it ran.
    ///   - layerQuery: The words or question searched inside the new list: the held list's own.
    /// - Returns: The sentence.
    public static func swapHelp(direction: SearchLayerDirection, listQuery: String, layerQuery: String) -> String {
        let list = PinnedResultBase.quotable(listQuery)
        let layer = PinnedResultBase.quotable(layerQuery)
        switch direction {
        case .rankByMeaning:
            return String(format: String(localized: "search.layer.swap.help.rankByMeaning %@ %@",
                                         defaultValue: "Search for “%1$@” first, then rank what it finds by “%2$@”"),
                          list, layer)
        case .wordsInMatches:
            return String(format: String(localized: "search.layer.swap.help.wordsInMatches %@ %@",
                                         defaultValue: "Ask “%1$@” first, then find “%2$@” among its closest matches"),
                          list, layer)
        }
    }

    /// The help of the plain label that takes the Keywords | Meaning control's place on the Mac while a list is held:
    /// a disabled control explains nothing, and the field runs one engine only inside a held list (the owner's
    /// decision 5).
    ///
    /// - Parameter engineName: The engine the field runs inside the held list, as the Keywords | Meaning control names
    ///   it.
    /// - Returns: The help.
    public static func heldEngineHelp(engineName: String) -> String {
        String(format: String(localized: "search.layer.engine.help %@",
                              defaultValue: "While you search within results, the field searches by %@. Stop searching within them to choose the engine again."),
               engineName)
    }
}
