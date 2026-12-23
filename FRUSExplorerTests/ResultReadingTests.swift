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
import Testing
#if canImport(UIKit)
import UIKit
#endif
@testable import FRUSExplorer

/// The Q-wave re-glyph of the search actions bar (`examineMenu`).
///
/// Two things are pinned here: that ``ResultReading`` really is a single-selection projection over
/// the three flags the view body still reads, and that every symbol the control names actually
/// exists. The second matters more than it looks — a `systemImage` naming a symbol that is not in
/// the catalog renders as a blank, and nothing in the compiler, the test suite or a code review
/// catches it. The app is currently shipping exactly that bug elsewhere (`cloud.slash`).
///
/// Version history:
///   1.0 — Q wave: initial implementation
@Suite("Result reading projection")
struct ResultReadingTests {

    // MARK: - The projection

    @Test("Every reading round-trips through its own flags")
    func roundTrip() {
        for reading in ResultReading.allCases {
            let flags = reading.flags
            let recovered = ResultReading.active(timeline: flags.timeline,
                                                 concordance: flags.concordance,
                                                 collocates: flags.collocates)
            #expect(recovered == reading, "\(reading) did not survive the round trip")
        }
    }

    @Test("No reading ever sets more than one flag")
    func exclusivity() {
        for reading in ResultReading.allCases {
            let flags = reading.flags
            let on = [flags.timeline, flags.concordance, flags.collocates].filter { $0 }.count
            #expect(on <= 1, "\(reading) set \(on) flags")
            // `.list` is the ABSENCE of a reading, not a fourth one — it must set none.
            #expect(on == (reading == .list ? 0 : 1))
        }
    }

    @Test("All flags off is the list, not a reading")
    func noFlagsIsList() {
        #expect(ResultReading.active(timeline: false, concordance: false, collocates: false) == .list)
    }

    /// The flags are three independent `@State` bools, so an inconsistent triple is representable
    /// even though nothing should now produce one. The precedence must match `resultsList`'s
    /// `else if` chain — collocates, then concordance, then timeline — or the control would name
    /// one reading while the screen showed another.
    @Test("Precedence on an inconsistent triple matches the view body's chain")
    func precedenceMatchesResultsList() {
        #expect(ResultReading.active(timeline: true, concordance: true, collocates: true) == .collocates)
        #expect(ResultReading.active(timeline: true, concordance: true, collocates: false) == .concordance)
        #expect(ResultReading.active(timeline: true, concordance: false, collocates: true) == .collocates)
        #expect(ResultReading.active(timeline: false, concordance: true, collocates: true) == .collocates)
    }

    @Test("List is offered first, so the menu's default reads as the plain result list")
    func listIsFirst() {
        #expect(ResultReading.allCases.first == .list)
        #expect(ResultReading.allCases.count == 4)
    }

    @Test("Every reading has a distinct, non-empty title")
    func titles() {
        let titles = ResultReading.allCases.map(\.title)
        #expect(titles.allSatisfy { !$0.isEmpty })
        #expect(Set(titles).count == titles.count, "two readings share a title: \(titles)")
    }

    // MARK: - The glyphs

    #if canImport(UIKit)
    /// Every symbol the readings name must resolve. A `systemImage` that does not exist renders as
    /// nothing at all and is invisible to the compiler.
    @Test("Every reading's glyph exists in the SF Symbols catalog")
    func readingGlyphsResolve() {
        for reading in ResultReading.allCases {
            #expect(UIImage(systemName: reading.systemImage) != nil,
                    "\(reading) names a symbol that does not exist: \(reading.systemImage)")
        }
    }

    /// The control's own mark, in both states. `binoculars.fill` is what makes an active reading
    /// visible on the control — the previous glyph filled only for Timeline, so turning on
    /// Concordance or Collocates replaced the entire results region while the control looked
    /// untouched.
    @Test("The examine control's own glyphs exist, in both states")
    func examineGlyphsResolve() {
        #expect(UIImage(systemName: "binoculars") != nil)
        #expect(UIImage(systemName: "binoculars.fill") != nil)
    }

    /// Guards the test above against passing vacuously: `UIImage(systemName:)` must actually
    /// return nil for a name that is not in the catalog, or the two tests above prove nothing.
    @Test("The glyph check can fail")
    func glyphCheckIsNotVacuous() {
        #expect(UIImage(systemName: "binoculars.not.a.real.variant") == nil)
        // The real bug this shape of test is meant to catch, shipped elsewhere in the app today.
        #expect(UIImage(systemName: "cloud.slash") == nil)
    }
    #endif
}

// MARK: - ExamineMenuAuditTests

/// Source audits for the Q-wave restructure of the search actions bar.
///
/// These pin claims that no runtime test can reach: which items are in which menu, and which
/// literal drives the Large Content Viewer. Each assertion is scoped to a single brace-matched
/// declaration rather than a fixed-size window, because a window that overruns into the next
/// member passes for the wrong reason.
///
/// Version history:
///   1.0 — Q wave: initial implementation
///   1.1 — #1918 (IPH-5): which items are in which menu is read from `examineMenuItems` and `moreMenuItems`, where the
///         items moved so that each menu's hit twin draws them too; the glyph, the HUD's literal and the value stay the
///         menu's. The slicer's test covers the four declarations, and each twin is pinned off when its menu is off
///   1.2 — L151 (the owner's answers 616 and 643): the menu's gate asks for rows alone, and only *Read as* for a keyword
///         match's (`examineIsOfferedOverAnyRows`); and (answer 644) Facets names the whole match only over a keyword
///         match (`facetsNamesTheWholeMatchOnlyOverAKeywordMatch`)
///   1.3 — 2026-12-21 (row L169): the line that test places reads *Every result your search found* (the owner's answer
///         728), so the test is `facetsSaysWhatItCountsOnlyOverAKeywordMatch`
///   1.4 — 2026-12-22 (row L169): each second line in the two menus stands beside its item's label, where a menu draws it
///         (`secondLinesStandBesideTheirLabels`)
@Suite("Examine menu structure")
struct ExamineMenuAuditTests {

    private static func source(_ relativePath: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appending(path: relativePath), encoding: .utf8)
    }

    /// The body of a declaration, from its opening brace to the brace that matches it.
    ///
    /// Brace matching rather than a line count: each menu sits right after its items' declaration
    /// (`examineMenuItems`, then `examineMenu`; `moreMenuItems`, then `moreMenu`), so a fixed window
    /// over one of them reaches into the next and every "is X absent from this menu?" assertion
    /// would pass vacuously.
    private static func declaration(_ signature: String, in source: String) throws -> String {
        let start = try #require(source.range(of: signature), "no declaration: \(signature)")
        var depth = 0
        var index = start.lowerBound
        var opened = false
        while index < source.endIndex {
            let character = source[index]
            if character == "{" { depth += 1; opened = true }
            if character == "}" {
                depth -= 1
                if opened, depth == 0 { return String(source[start.lowerBound...index]) }
            }
            index = source.index(after: index)
        }
        Issue.record("unbalanced braces after \(signature)")
        return ""
    }

    /// A declaration's code without its comment lines, its whitespace folded, so a test reads the code and not its layout.
    private static func code(in declaration: String) -> String {
        declaration.split(separator: "\n")
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
            .joined(separator: " ")
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
    }

    // MARK: - The slicer itself

    /// Without this, every absence assertion below could pass because the slicer returned "".
    @Test("The declaration slicer returns a bounded, non-empty body")
    func slicerIsSound() throws {
        let source = try Self.source("FRUSExplorer/Search/SearchView.swift")
        let examine = try Self.declaration("private var examineMenu: some View {", in: source)
        let more = try Self.declaration("private var moreMenu: some View {", in: source)
        let examineItems = try Self.declaration("private var examineMenuItems: some View {", in: source)
        let moreItems = try Self.declaration("private var moreMenuItems: some View {", in: source)

        for slice in [examine, more, examineItems, moreItems] {
            #expect(!slice.isEmpty)
        }
        // Bounded: no slice may swallow the declaration after it, or the absence checks prove nothing.
        #expect(!examine.contains("private var moreMenu"))
        #expect(!more.contains("private var examineMenu"))
        #expect(!examineItems.contains("private var examineMenu: some View"))
        #expect(!moreItems.contains("private var moreMenu: some View"))
        // Each menu is a real body, not just the signature line, and draws the declaration its items are read from.
        #expect(examine.contains("Menu {"))
        #expect(more.contains("Menu {"))
        #expect(examine.contains("examineMenuItems"))
        #expect(more.contains("moreMenuItems"))
        #expect(examineItems.contains("Picker("))
        #expect(moreItems.contains("Button {"))
    }

    /// A twin left on behind a menu that is off would open the menu's items from a tap beside its dimmed glyph, and
    /// one left off behind a menu that is on would take back the hit area IPH-5 gave it (#1918).
    @Test("Each menu's hit twin is off exactly when its menu is, and draws that menu's items")
    func hitTwinsFollowTheirMenus() throws {
        let source = try Self.source("FRUSExplorer/Search/SearchView.swift")
        let bar = try Self.declaration("private var searchActionsBar: some View {", in: source)
        for (menu, items, gate) in [
            ("private var examineMenu: some View {", "examineMenuItems", "!examineOffered && !showFacetSheet"),
            ("private var sortMenu: some View {", "sortMenuItems", "vm.results.isEmpty"),
        ] {
            let declaration = try Self.declaration(menu, in: source)
            #expect(declaration.contains(".disabled(\(gate))"), "`\(menu)` is no longer off by `\(gate)`")
            #expect(bar.contains("menuHitTwin(disabled: \(gate)) { \(items) }"),
                    "the twin behind `\(menu)` is not off by its menu's gate, or draws other items")
        }
        let more = try Self.declaration("private var moreMenu: some View {", in: source)
        #expect(!more.contains(".disabled("), "More is never off, so its twin is not either")
        #expect(bar.contains("menuHitTwin(disabled: false) { moreMenuItems }"))
    }

    /// Facets describes any list, so the menu that holds it is offered over any rows, and only *Read as* asks for a
    /// keyword match's (L151, the owner's answer 616). Until L151 the menu's one gate read the readings' door, so over a
    /// Meaning list or a ranking the menu was off, and Facets with it, where the Mac's Facets button asks only for rows.
    @Test("The menu is offered over any rows, and only its readings ask for a keyword match's")
    func examineIsOfferedOverAnyRows() throws {
        let source = try Self.source("FRUSExplorer/Search/SearchView.swift")
        let gate = try Self.declaration("private var examineOffered: Bool {", in: source)
        #expect(!gate.contains("offersReadings"), "the menu, and Facets in it, still wait for a keyword match's rows")
        #expect(gate.contains("!vm.results.isEmpty"), "the menu is no longer off over an empty list")
        let items = try Self.declaration("private var examineMenuItems: some View {", in: source)
        #expect(items.contains(".disabled(vm.results.isEmpty || !vm.offersReadings)"),
                "Read as no longer keeps the readings' own door")
        #expect(items.contains(".disabled(!examineOffered && !showFacetSheet)"),
                "Facets is no longer off by the menu's own gate")
    }

    /// Facets' line under its name, *Every result your search found*, says what Facets reads over a keyword match. Over a
    /// list, a Meaning list's, a ranking's or the words found inside a Meaning list, Facets describes the list itself, as
    /// the panel's heading says, so the line is left out there (L151, the owner's answer 644, which answer 728 kept).
    @Test("Facets says what it counts only over a keyword match")
    func facetsSaysWhatItCountsOnlyOverAKeywordMatch() throws {
        let source = try Self.source("FRUSExplorer/Search/SearchView.swift")
        let code = Self.code(in: try Self.declaration("private var examineMenuItems: some View {", in: source))
        let line = "Text(ResultReading.facetsDenominatorDescription)"
        #expect(code.contains("if !vm.executedRoute.facetsDescribeTheList { \(line) }"),
                "Facets says it counts every result the search found over a list too")
        #expect(code.components(separatedBy: line).count == 2, "Facets' line is drawn in more than one place")
    }

    /// Three items in the two menus say a second thing under their name: *Concordance* and *Facets*, what each reads, and
    /// a dimmed *Save this search*, why. Until row L169 each was a second text inside its label's title, which no menu
    /// draws, so no reader saw one. `MenuSecondLineAuditTests` keeps every label in the app from that; this keeps the
    /// three where a menu draws them, right after their labels.
    @Test("Each second line in the two menus stands beside its item's label")
    func secondLinesStandBesideTheirLabels() throws {
        let source = try Self.source("FRUSExplorer/Search/SearchView.swift")
        let examine = Self.code(in: try Self.declaration("private var examineMenuItems: some View {", in: source))
        let more = Self.code(in: try Self.declaration("private var moreMenuItems: some View {", in: source))
        #expect(examine.contains("""
            Label(reading.title, systemImage: reading.systemImage) \
            if let denominator = reading.denominatorDescription { Text(denominator) }
            """), "Concordance does not say, where the menu draws it, that it reads one page")
        #expect(examine.contains("""
            systemImage: "chart.bar.doc.horizontal") \
            if !vm.executedRoute.facetsDescribeTheList { Text(ResultReading.facetsDenominatorDescription) }
            """), "Facets does not say, where the menu draws it, that it reads every result")
        #expect(more.contains("""
            systemImage: "bookmark") if vm.pinnedBase != nil { Text(SearchLayerCopy.saveSearchUnavailableInMenu) }
            """), "Save this search does not say, where the menu draws it, why it is dimmed while a list is held")
    }

    // MARK: - Membership

    @Test("Save as Working Corpus is not among the readings")
    func saveIsNotAReading() throws {
        let source = try Self.source("FRUSExplorer/Search/SearchView.swift")
        let examine = try Self.declaration("private var examineMenuItems: some View {", in: source)
        #expect(!examine.contains("showSaveCorpusSheet"),
                "the capture action is back inside the examine menu")
        #expect(!examine.contains("search.corpus.save"))
    }

    @Test("Save as Working Corpus sits in the overflow menu beside Save this search")
    func saveLivesInMoreMenu() throws {
        let source = try Self.source("FRUSExplorer/Search/SearchView.swift")
        let more = try Self.declaration("private var moreMenuItems: some View {", in: source)
        #expect(more.contains("showSaveCorpusSheet"))
        #expect(more.contains("search.corpus.save"))
        // Adjacency is the point: saving the results is the sibling of saving the query.
        let query = try #require(more.range(of: "search.saveSearch.a11y"))
        let results = try #require(more.range(of: "search.corpus.save"))
        let between = String(more[query.upperBound..<results.lowerBound])
        // Naming the actual siblings, not counting `Label(` — the corpus row's own `Label` opens
        // before its key, so it always falls in this span and a `Label(` check can never pass.
        #expect(!between.contains("search.savedSearches.a11y"))
        #expect(!between.contains("search.citationLookup.a11y"))
    }

    @Test("The capture action keeps its own enablement rule after the move")
    func saveKeepsItsGate() throws {
        let source = try Self.source("FRUSExplorer/Search/SearchView.swift")
        let more = try Self.declaration("private var moreMenuItems: some View {", in: source)
        #expect(more.contains(".disabled(vm.displayedResults.isEmpty || vm.isSearching)"),
                """
                Save must gate on displayedResults, not results — it captures what is retained — and on no search running \
                (row L178), while the rows it would save are another search's.
                """)
    }

    // MARK: - The glyph

    @Test("The examine control is a binoculars, in both states, and no longer a chart")
    func controlGlyph() throws {
        let source = try Self.source("FRUSExplorer/Search/SearchView.swift")
        let examine = try Self.declaration("private var examineMenu: some View {", in: source)
        #expect(examine.contains(#"Image(systemName: activeReading == .list ? "binoculars" : "binoculars.fill")"#))
        #expect(!examine.contains(#""chart.bar.fill""#), "the control still fills as a chart")
    }

    /// `.controlHelp`'s `systemImage:` is a separate literal driving the Large Content Viewer HUD.
    /// Left behind, a low-vision user keeps seeing the old glyph after the visible one has moved.
    @Test("The Large Content Viewer literal moved with the visible glyph")
    func largeContentViewerGlyph() throws {
        let source = try Self.source("FRUSExplorer/Search/SearchView.swift")
        let examine = try Self.declaration("private var examineMenu: some View {", in: source)
        let help = try #require(examine.range(of: ".controlHelp("))
        let tail = String(examine[help.lowerBound...])
        #expect(tail.contains(#"systemImage: "binoculars""#))
        #expect(!tail.contains(#"systemImage: "chart.bar""#))
    }

    @Test("The control announces which reading is active")
    func announcesItsValue() throws {
        let source = try Self.source("FRUSExplorer/Search/SearchView.swift")
        let examine = try Self.declaration("private var examineMenu: some View {", in: source)
        #expect(examine.contains(".accessibilityValue(activeReading.title)"))
    }

    /// The readings must be a `Picker`, not four `Button`s: `Label(_:systemImage:)` contributes no
    /// accessible text, so a checkmark swapped into the icon slot is silent to VoiceOver. Since row L169 each
    /// of its options is a button, which can hold a second line; the picker still marks the one that is on.
    @Test("The readings are a single-selection Picker")
    func readingsArePicker() throws {
        let source = try Self.source("FRUSExplorer/Search/SearchView.swift")
        let examine = try Self.declaration("private var examineMenuItems: some View {", in: source)
        #expect(examine.contains("Picker("))
        #expect(examine.contains("selection: readingSelection"))
        #expect(!examine.contains(#""checkmark""#), "state is back to a hand-swapped checkmark")
    }

    // MARK: - macOS

    /// On macOS the capture action sat physically between Concordance and Collocates — an action
    /// in the middle of three mutually exclusive readings.
    ///
    /// **Retargeted for M-4 / 1b, not relaxed.** The readings are now one `Picker` over
    /// `ResultReading.allCases`, so an action cannot sit *between* two of them — the ordering this
    /// asserted is structurally unreachable. What can still go wrong is the same mistake one level
    /// up: putting Save Corpus **inside** the readings' own toolbar item, where it would read as a
    /// fourth reading. So the assertion moves to that boundary. Deleting it instead would have
    /// retired a guard whose defect is still expressible.
    @Test("macOS keeps the capture action beside the readings, never inside them")
    func macOSGrouping() throws {
        let source = try Self.source("FRUSExplorer/App/SearchSheet.swift")
        let picker = try #require(source.range(of: "selection: readingSelection"),
                                  "the macOS readings are no longer a Picker — see modesAreMutuallyExclusive")
        let save = try #require(source.range(of: #""tray.full""#))
        #expect(save.lowerBound > picker.upperBound,
                "Save Corpus precedes the readings; source order is what the original finding was about")

        // The boundary: a new `ToolbarItem(` must open between the picker and the capture action,
        // or the two share one item and Save Corpus has become a fourth segment.
        let between = source[picker.upperBound..<save.lowerBound]
        #expect(between.contains("ToolbarItem("), """
            Save Corpus is inside the same toolbar item as the readings picker. It writes a durable \
            WorkingCorpus, it is the only one of these whose effect outlives the search, and it \
            gates on displayedResults where the readings gate on results — it is not a reading.
            """)
    }

    /// macOS showed `text.alignright` for the INACTIVE concordance — the symbol iOS uses for the
    /// ACTIVE one, so the same state read as two different glyphs across platforms.
    ///
    /// **Retargeted for M-4 / 1b.** The macOS picker draws its glyph from `ResultReading.systemImage`,
    /// which a source scan of `SearchSheet.swift` cannot see — so the positive half moves to the
    /// enum, where it becomes a behavioural assertion instead of a text match, and covers *both*
    /// platforms at once. The negative half stays on the macOS source, because that is where the
    /// wrong glyph was written and where it could be written again.
    @Test("the concordance keeps one glyph and lets tint carry the state")
    func macOSConcordanceGlyph() throws {
        let source = try Self.source("FRUSExplorer/App/SearchSheet.swift")
        #expect(!source.contains(#""text.alignright""#),
                "macOS re-adopted the symbol iOS uses for the ACTIVE concordance to mean INACTIVE")
        #expect(ResultReading.concordance.systemImage == "text.alignleft",
                "the shared glyph changed — both platforms draw the concordance from this one value now")
    }
}

// MARK: - ReadingDenominatorTests

/// Which reading states its own denominator, and which deliberately does not.
///
/// The five surfaces behind the examine control span three sets — the concordance covers one
/// page, the list/timeline/collocates the whole retained set, the facets every result the search
/// found, the ones past the list's ceiling included — and each produces a quotable number. "214
/// occurrences" reads as a fact about the search rather than about twenty-five rows.
///
/// Only the two OUTLIERS are labelled. That restraint is the design, not an omission, so it is
/// pinned: annotate all five and the distinction disappears into the annotation.
///
/// Version history:
///   1.0 — Q wave: initial implementation
///   1.1 — 2026-12-21 (row L169): the facets' line is read word for word (the owner's answer 728)
@Suite("Reading denominators")
struct ReadingDenominatorTests {

    @Test("Only the concordance names its own set among the readings")
    func onlyTheOutlierIsLabelled() {
        #expect(ResultReading.concordance.denominatorDescription != nil)
        #expect(ResultReading.list.denominatorDescription == nil)
        #expect(ResultReading.timeline.denominatorDescription == nil)
        #expect(ResultReading.collocates.denominatorDescription == nil)
    }

    /// The restraint, stated as a count so that labelling a second reading fails here and has to
    /// be a decision rather than a drift.
    @Test("Exactly one reading carries a denominator")
    func exactlyOneLabelled() {
        let labelled = ResultReading.allCases.filter { $0.denominatorDescription != nil }
        #expect(labelled == [.concordance],
                "labelled: \(labelled.map(\.rawValue)) — annotating more dissolves the contrast")
    }

    /// The facets' line said "The whole match, before any narrowing" until row L169, but narrowing by a facet runs the
    /// search again and counts what it finds.
    @Test("The concordance says it is the page, and the facets every result")
    func theTwoOutliersSayWhatTheyAre() throws {
        let concordance = try #require(ResultReading.concordance.denominatorDescription)
        #expect(concordance.localizedCaseInsensitiveContains("page"))
        #expect(ResultReading.facetsDenominatorDescription == "Every result your search found")
    }

    /// The two must not say the same thing — they exist to contrast.
    @Test("The two denominators are distinct")
    func theyContrast() throws {
        let concordance = try #require(ResultReading.concordance.denominatorDescription)
        #expect(concordance != ResultReading.facetsDenominatorDescription)
    }
}
