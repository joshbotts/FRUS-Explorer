// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation

// MARK: - SearchTipsWiringTests

/// Pins where Search Tips are reachable and what each host renders (#1299), by reading the source.
///
/// `SearchTipsTests` checks what the rows SAY against the parser and SQLite. This suite checks the other half, which no
/// runtime unit test can reach: that the macOS panel and the iOS sheet render that model rather than literals of their
/// own, that both replace the rows with the Meaning-mode note, and that every entry point the owner chose (2026-09-17)
/// is wired where it was decided — More ▸ Search Tips after the abbreviation lookup, a keyword-only link on the
/// pre-search screen, a link BELOW the Query Inspector's disclosure button on a refused or narrower-than-typed query,
/// and a Find-menu item on each platform — with no new keyboard shortcut and no sixth icon in the actions bar.
///
/// **No presence check reads a whole file or a fixed window of characters.** Each reads one brace-matched declaration
/// (for the stored hand-off, the `AppState` class itself, since its file also holds an extension and a history note that
/// name the property), or a block, branch, call's argument list, line or key-to-key span inside one. `tipsPanel` and
/// `TipItem` sit in one file beside a dozen other readers of `.meaning`, so a file-wide `contains` passes for the wrong
/// reason (`HybridSearchModeTests.bothSurfacesMountMeaningPieces` is the weak form this avoids), and a window of N
/// characters passes for a call that moved. The branch helper takes the THEN and ELSE blocks of one `if`, so a sheet that
/// showed the rows in both modes, or the note in neither, fails. **Five ABSENCE checks read a whole file on purpose**:
/// four in `macPanelReadsTheModel` — a literal `TipItem(code:` row, the removed person row, the false scope row and the
/// stale date row, anywhere in `SearchSheet.swift` — and one in `inspectorLinkIsASibling`, a Search Tips link anywhere in
/// `QueryInspectorView.swift`. Each is the defect wherever it sits, so scoping those bans would only narrow them.
///
/// The macOS half is read from source because `SearchSheet.swift` and `FindMenuContent` are `#if os(macOS)` and this
/// target builds for iOS only; the iOS half is exercised at runtime too, by `SearchTipsSheetTests`.
///
/// Version history:
///   1.0 — #1299: initial implementation
///   1.1 — #1299 follow-up: the doc claimed every assertion was declaration-scoped while six read fixed windows and the
///         Mac consumer was only COUNTED across the file, so moving the first-load consumer out of `.task` stayed green.
///         Each now reads its own block or argument list. Pins added for the mutants that survived the first round:
///         the Mac error branch's whole header (M13), the More item carrying no `.disabled` (M16), exactly one link in the
///         Inspector card (M21), the presenter passing the real mode to the sheet (M23), no stale literal in the Mac
///         panel (M26), the panel mounting on the button alone (M28), `onDisappear` clearing `isOnScreen` (M33); and
///         the Search window clearing its error when the index is rebuilt.
///   1.2 — #1299 round 2: `appStateRequestIsAHandoff` reads the stored hand-off inside the `AppState` class declaration
///         rather than across the whole file, which 1.1's "no presence check reads a whole file" did not hold for; and
///         the whole-file absence checks are counted as five, where 1.1 said three.
///   1.3 — #1918 (IPH-5): `moreMenuOpensTips` reads the item from `moreMenuItems`, where More's items moved so that its
///         hit twin draws them too, and the help's keys from `moreMenu`.
///   1.4 — row L120: `macPanelChrome` reads the panel's columns as `TipColumns(minimumWidth:)`, a layout laid out
///         whole, where they were a lazy grid's `.adaptive(minimum:)`, whose first jump to its end stopped short
///   1.5 — 2026-12-30 (row L196, #2418): the iPad's Find menu sends both its requests to the window in front, where it sent
///         them to any; and Search asks for the cursor in the field (`iPadFindMenuPutsTheCursorInSearch`)
@Suite("Search Tips are wired where the owner put them")
struct SearchTipsWiringTests {

    // MARK: - Source reading

    private static func source(_ relativePath: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appending(path: relativePath), encoding: .utf8)
    }

    private static let searchView = "FRUSExplorer/Search/SearchView.swift"
    private static let searchSheet = "FRUSExplorer/App/SearchSheet.swift"
    private static let app = "FRUSExplorer/App/FRUSExplorerApp.swift"
    private static let appState = "FRUSExplorer/App/AppState.swift"

    /// The declaration beginning at `signature`, from its first brace to the brace that closes it.
    private static func declaration(_ signature: String, in source: String) throws -> String {
        let start = try #require(source.range(of: signature), "no declaration: \(signature)")
        return try balanced(from: start.lowerBound, in: source)
    }

    /// From `index` to the brace that closes the first brace at or after it.
    private static func balanced(from index: String.Index, in source: String) throws -> String {
        var depth = 0
        var opened = false
        var cursor = index
        while cursor < source.endIndex {
            let character = source[cursor]
            if character == "{" { depth += 1; opened = true }
            if character == "}" {
                depth -= 1
                if opened, depth == 0 { return String(source[index...cursor]) }
            }
            cursor = source.index(after: cursor)
        }
        Issue.record("unbalanced braces from offset \(source.distance(from: source.startIndex, to: index))")
        return ""
    }

    /// The block that opens at the last `{` of `header`, the first occurrence in `scope` — for a header that does not
    /// begin a declaration (`} else if … {`, `.onAppear {`), where `declaration` would start counting at a `}`.
    private static func block(after header: String, in scope: String) throws -> String {
        let range = try #require(scope.range(of: header), "no block: \(header)")
        let brace = try #require(scope[range].lastIndex(of: "{"), "the header has no opening brace: \(header)")
        return try balanced(from: brace, in: scope)
    }

    /// Every block opening with `header` in `scope`, in order.
    private static func blocks(after header: String, in scope: String) throws -> [String] {
        var found: [String] = []
        var searchFrom = scope.startIndex
        while let range = scope.range(of: header, range: searchFrom..<scope.endIndex) {
            let brace = try #require(scope[range].lastIndex(of: "{"), "the header has no opening brace: \(header)")
            found.append(try balanced(from: brace, in: scope))
            searchFrom = range.upperBound
        }
        return found
    }

    /// The argument list of the call `call` opens (e.g. `SearchTipsPresenter(`), from its `(` to the `)` that closes it.
    private static func arguments(of call: String, in scope: String) throws -> String {
        let range = try #require(scope.range(of: call), "no call: \(call)")
        let open = try #require(scope[range].lastIndex(of: "("), "the call has no opening parenthesis: \(call)")
        var depth = 0
        var cursor = open
        while cursor < scope.endIndex {
            if scope[cursor] == "(" { depth += 1 }
            if scope[cursor] == ")" {
                depth -= 1
                if depth == 0 { return String(scope[open...cursor]) }
            }
            cursor = scope.index(after: cursor)
        }
        Issue.record("unbalanced parentheses after \(call)")
        return ""
    }

    /// From `start` in `scope` up to (not including) the next `terminator`, or to the end of `scope`.
    private static func span(from start: String, to terminator: String, in scope: String) throws -> String {
        let range = try #require(scope.range(of: start), "no \(start)")
        let tail = scope[range.upperBound...]
        return String(tail[..<(tail.range(of: terminator)?.lowerBound ?? tail.endIndex)])
    }

    /// The THEN and ELSE blocks of the `if` whose header is exactly `condition` (e.g. `if searchMode == .meaning {`),
    /// the first one in `scope`. The ELSE block is empty when the `if` has none.
    private static func branches(of condition: String, in scope: String) throws -> (then: String, else: String) {
        let header = try #require(scope.range(of: condition), "no branch: \(condition)")
        let then = try balanced(from: header.lowerBound, in: scope)
        let afterThen = scope.index(header.lowerBound, offsetBy: then.count)
        let rest = scope[afterThen...]
        let trimmed = rest.drop(while: { $0.isWhitespace })
        guard trimmed.hasPrefix("else {") else { return (then, "") }
        let elseStart = trimmed.startIndex
        return (then, try balanced(from: elseStart, in: scope))
    }

    // MARK: - The helpers themselves

    /// Without this, every absence assertion below could pass because a slice came back empty or overran.
    @Test("The slicer and the branch reader return bounded, non-empty blocks")
    func slicersAreSound() throws {
        let sheet = try Self.source(Self.searchSheet)
        let panel = try Self.declaration("private var tipsPanel: some View {", in: sheet)
        #expect(!panel.isEmpty)
        #expect(!panel.contains("struct TipItem"), "the panel slice ran into the row type")
        #expect(!panel.contains("func sortOrderHelpText"), "the panel slice ran into the next member")

        let fixture = """
        if flag == .on {
            A { }
        } else {
            B { }
        }
        C
        """
        let split = try Self.branches(of: "if flag == .on {", in: fixture)
        #expect(split.then.contains("A") && !split.then.contains("B"))
        #expect(split.else.contains("B") && !split.else.contains("A") && !split.else.contains("C"))
        let noElse = try Self.branches(of: "if flag == .on {", in: "if flag == .on { A }\nC")
        #expect(noElse.then.contains("A") && noElse.else.isEmpty)

        let chained = "x\n} else if let e = error, flag {\n    view(e) { inner }\n} else if other {\n    D\n}"
        let middle = try Self.block(after: "} else if let e = error, flag {", in: chained)
        #expect(middle.contains("view(e)") && middle.contains("inner") && !middle.contains("D"))
        #expect(try Self.blocks(after: ".task {", in: ".task { A }\n.other { B }\n.task { C { D } }") == ["{ A }", "{ C { D } }"])
        let call = try Self.arguments(of: "Presenter(", in: ".modifier(Presenter(a: f(1), b: g)) .next(x)")
        #expect(call == "(a: f(1), b: g)")
    }

    // MARK: - macOS: the Tips panel

    @Test("macOS: the Tips panel renders the shared rows and the Mac notes, and none of its old literals")
    func macPanelReadsTheModel() throws {
        let sheet = try Self.source(Self.searchSheet)
        let panel = try Self.declaration("private var tipsPanel: some View {", in: sheet)
        #expect(panel.contains("SearchTip.syntaxRows"))
        #expect(panel.contains("SearchTipNote.filterNotesMac"))
        #expect(!panel.contains("SearchTipNote.filterNotesIOS"), "the Mac panel names the iOS scope controls")
        #expect(!panel.contains("TipItem(code:"), "a row typed beside the parser is back")
        #expect(!panel.contains("Text(\""), "the panel shows a literal of its own beside the shared rows")
        // Whole-file bans: a literal row anywhere in this file is the defect.
        #expect(!sheet.contains("TipItem(code: \""), "a literal row survives elsewhere in the file")
        #expect(!sheet.contains("Person filter searches"), "the person row the owner removed (Q1) is back")
        #expect(!sheet.contains("Scope toggles persist"), "the false scope row is back")
        #expect(!sheet.contains("Date filter uses TEI"), "the stale date row, naming an attribute the index no longer prefers, is back")
    }

    /// The Meaning-mode note is inside the panel, so a mount condition that also read the mode would leave the Tips
    /// button doing nothing in Meaning mode — the empty promise owner decision Q3 ruled out.
    @Test("macOS: the Tips panel mounts on the button alone, in both modes")
    func macPanelMountsInBothModes() throws {
        let sheet = try Self.source(Self.searchSheet)
        let body = try Self.declaration("private var loadedBody: some View {", in: sheet)
        let use = try #require(body.range(of: "tipsPanel\n"), "loadedBody does not mount the Tips panel")
        let header = try #require(body[..<use.lowerBound].range(of: "if ", options: .backwards),
                                  "the Tips panel is not mounted under an if")
        let line = body[header.lowerBound...].prefix { $0 != "\n" }
        #expect(line == "if searchVM.showTips {", "the panel's mount reads more than the button: \(line)")
    }

    @Test("macOS: in Meaning mode the panel shows the Meaning-mode note INSTEAD of the rows")
    func macPanelBranchesOnMeaningMode() throws {
        let sheet = try Self.source(Self.searchSheet)
        let panel = try Self.declaration("private var tipsPanel: some View {", in: sheet)
        let split = try Self.branches(of: "if searchVM.searchMode == .meaning {", in: panel)
        #expect(split.then.contains(".meaningMode"))
        #expect(!split.then.contains("syntaxRows"), "the rows show in Meaning mode, where none of them applies")
        #expect(split.else.contains("SearchTip.syntaxRows"))
        #expect(!split.else.contains(".meaningMode"))
    }

    @Test("macOS: the panel's chrome is localized, its header is a heading, and the grid scrolls inside a cap")
    func macPanelChrome() throws {
        let sheet = try Self.source(Self.searchSheet)
        let panel = try Self.declaration("private var tipsPanel: some View {", in: sheet)
        #expect(panel.contains("\"search.tips.header\""))
        #expect(panel.contains(".accessibilityAddTraits(.isHeader)"))
        #expect(!panel.contains("Text(\"Search tips\")"))
        #expect(panel.contains("ScrollView"))
        #expect(panel.contains("TipColumns(minimumWidth:"), """
            the tips are not placed in TipColumns, the layout that puts each where the lazy grid's adaptive columns did \
            and is laid out whole (row L120)
            """)
        #expect(panel.contains("maxHeight:"), "the grid is uncapped and takes the results' height at 640×500")

        let input = try Self.declaration("private var searchInputRow: some View {", in: sheet)
        #expect(input.contains("\"search.tips.button\""))
        #expect(!input.contains("Label(\"Tips\""), "the button label is a bare literal again")
        #expect(input.contains("\"search.tips.help.v2\""))
        #expect(!input.contains("\"search.tips.help\""), "the help text still promises a stemming tip it never had")
        #expect(input.contains(".accessibilityAddTraits(searchVM.showTips ? .isSelected : [])"),
                "the button's on state is carried by colour alone")
    }

    @Test("macOS: a tip row is one accessibility element, with the example verbatim")
    func macRowIsOneElement() throws {
        let sheet = try Self.source(Self.searchSheet)
        let row = try Self.declaration("private struct TipItem: View {", in: sheet)
        #expect(row.contains("let tip: SearchTip"))
        #expect(row.contains("Text(verbatim: tip.example)"))
        #expect(row.contains(".accessibilityElement(children: .ignore)"))
        #expect(row.contains(".accessibilityLabel(tip.accessibilityLabel)"))
    }

    @Test("macOS: Find ▸ Search Tips fronts the Search window and opens the panel, with no shortcut")
    func macFindMenuOpensThePanel() throws {
        let app = try Self.source(Self.app)
        let menu = try Self.declaration("struct FindMenuContent: View {", in: app)
        #expect(menu.contains("\"menu.find.searchTips\""), "no Search Tips item in the Mac Find menu")
        // The item's own span: from its key to the next item, or the end of the menu.
        let span = try Self.span(from: "\"menu.find.searchTips\"", to: "Button(", in: menu)
        #expect(span.contains("appState.openSearchTips(from: nil)"))
        #expect(span.contains("openWindow.fronting(id: \"frus.search\")"))
        #expect(!span.contains(".keyboardShortcut"), "Q2 decided no new keyboard shortcut")

        let sheet = try Self.source(Self.searchSheet)
        let consumer = "consumeHandoff(\\.pendingSearchTips, for: .macSearch)"
        // On first load: the `.task` that reads a search requested before the window existed, since the item usually
        // opens the window too and `.onChange` never sees a value set before its view was created.
        let firstLoad = try Self.blocks(after: ".task {", in: sheet)
            .filter { $0.contains("consumeHandoff(\\.pendingSearch, for: .macSearch)") }
        #expect(firstLoad.count == 1, "expected one first-load .task reading the search hand-off; found \(firstLoad.count)")
        #expect(firstLoad.first?.contains(consumer) == true, "the window never reads a request made before it opened")
        #expect(firstLoad.first?.contains("searchVM.showTips = true") == true)
        // While open.
        let whileOpen = try Self.block(after: ".onChange(of: appState.pendingSearchTips) { _, _ in", in: sheet)
        #expect(whileOpen.contains(consumer), "the open window never reads a request")
        #expect(whileOpen.contains("searchVM.showTips = true"))
    }

    @Test("macOS: a search that fails shows its message instead of an empty list")
    func macShowsSearchErrors() throws {
        let sheet = try Self.source(Self.searchSheet)
        let body = try Self.declaration("private var loadedBody: some View {", in: sheet)
        // The whole header: `performSearch` empties `results` on failure, so a condition reading `!results.isEmpty`, or
        // dropping `!isSearching`, keeps the same prefix and never shows the message.
        let header = "} else if let searchError = searchVM.searchError, searchVM.results.isEmpty, !searchVM.isSearching {"
        let branch = try #require(body.range(of: header),
                                  "the error branch's condition changed, or the message never reaches the screen")
        let zero = try #require(body.range(of: "} else if hasZeroResults {"))
        #expect(branch.lowerBound < zero.lowerBound, "the error branch must precede the zero-result branch")
        let shown = try Self.block(after: header, in: body)
        #expect(shown.contains("searchErrorView(searchError)"))
        let view = try Self.declaration("private func searchErrorView(_ searchError: any Error) -> some View {", in: sheet)
        // Through the view model since row L198 (issue 2403): the error's own text can be the system's.
        #expect(view.contains("Text(MacSearchViewModel.text(of: searchError))"))
    }

    /// The branch above shows ANY standing error, so an error must not outlive the search that set it. A rebuilt
    /// index empties the results and the field; left alone, the last search's error sat under the empty field.
    /// (The view model's own empty-query guards are pinned by `SearchRefusalMessageTests.macEmptyQueryClearsTheError`.)
    @Test("macOS: rebuilding the index clears the error along with the results")
    func macIndexRebuildClearsTheError() throws {
        let sheet = try Self.source(Self.searchSheet)
        let reset = try Self.block(after: ".onChange(of: appState.indexGeneration) { _, _ in", in: sheet)
        #expect(reset.contains("searchVM.results = []"), "the slice is not the index-rebuild reset")
        #expect(reset.contains("searchVM.searchError = nil"), "a rebuilt index leaves the last search's error on screen")
    }

    // MARK: - AppState

    @Test("AppState: a Search Tips request is a one-shot hand-off, addressed like a search")
    func appStateRequestIsAHandoff() throws {
        let file = try Self.source(Self.appState)
        // The stored property, in the class itself: the file also holds the hand-off's history note and an extension.
        let state = try Self.declaration("final class AppState {", in: file)
        #expect(state.count < file.count && !state.contains("\nextension AppState"), "the class slice ran past the class")
        #expect(state.contains("var pendingSearchTips: Handoff<Bool>? = nil"))
        let open = try Self.declaration("func openSearchTips(from sceneID: SceneID?) {", in: file)
        #expect(open.contains("pendingSearchTips = Handoff(target: .macSearch, payload: true)"))
        #expect(open.contains("pendingSearchTips = Handoff(target: sceneID ?? .anyWindow, payload: true)"))
    }

    // MARK: - iOS and iPadOS: the sheet

    @Test("iOS: the sheet renders the shared rows and the iOS notes, and the Meaning-mode note INSTEAD in Meaning mode")
    func iOSSheetBranchesOnMeaningMode() throws {
        let view = try Self.source(Self.searchView)
        let sheet = try Self.declaration("struct SearchTipsSheet: View {", in: view)
        let split = try Self.branches(of: "if searchMode == .meaning {", in: sheet)
        #expect(split.then.contains(".meaningMode"))
        #expect(!split.then.contains("syntaxRows"), "the rows show in Meaning mode, where none of them applies")
        #expect(split.else.contains("SearchTip.syntaxRows"))
        #expect(split.else.contains("SearchTipNote.filterNotesIOS"))
        #expect(!split.else.contains("filterNotesMac"), "the iOS sheet names the Mac's Search in chips")
    }

    @Test("iOS: the sheet is a navigation-bar sheet with Done, an inline title and medium and large detents")
    func iOSSheetShape() throws {
        let view = try Self.source(Self.searchView)
        let sheet = try Self.declaration("struct SearchTipsSheet: View {", in: view)
        #expect(sheet.contains("NavigationStack"))
        #expect(sheet.contains("List"))
        #expect(sheet.contains("\"search.tips.title\""))
        #expect(sheet.contains(".navigationBarTitleDisplayMode(.inline)"))
        // `UITestPresentation.dismissAnyPresentation` looks only in the navigation bar, so Done must live there.
        #expect(sheet.contains("ToolbarItem(placement: .confirmationAction)"))
        #expect(sheet.contains(".presentationDetents([.medium, .large])"))
    }

    @Test("iOS: a tip row is one accessibility element, with the example verbatim")
    func iOSRowIsOneElement() throws {
        let view = try Self.source(Self.searchView)
        let row = try Self.declaration("private struct SearchTipRow: View {", in: view)
        #expect(row.contains("Text(verbatim: tip.example)"))
        #expect(row.contains(".accessibilityElement(children: .ignore)"))
        #expect(row.contains(".accessibilityLabel(tip.accessibilityLabel)"))
    }

    // MARK: - iOS and iPadOS: the entry points

    @Test("iOS: More ▸ Search Tips follows the abbreviation lookup, clear of the two save items")
    func moreMenuOpensTips() throws {
        let view = try Self.source(Self.searchView)
        let more = try Self.declaration("private var moreMenuItems: some View {", in: view)
        let menu = try Self.declaration("private var moreMenu: some View {", in: view)
        let item = try #require(more.range(of: "\"search.tips.open\""), "no Search Tips item in the More menu")
        let glossary = try #require(more.range(of: "\"search.glossaryLookup.a11y\""))
        #expect(glossary.upperBound < item.lowerBound, "Search Tips must come after Look up an abbreviation")
        #expect(more.contains("showSearchTips = true"))
        // The item's own span: from its key to the `#endif` that closes its iOS-only block, where any modifier sits.
        let span = try Self.span(from: "\"search.tips.open\"", to: "#endif", in: more)
        #expect(span.contains("\"questionmark.circle\""))
        #expect(!span.contains(".disabled("), "Q3 keeps Search Tips enabled in Meaning mode, where the sheet explains why")

        let save = try #require(more.range(of: "search.saveSearch.a11y"))
        let corpus = try #require(more.range(of: "search.corpus.save"))
        #expect(!more[save.upperBound..<corpus.lowerBound].contains("search.tips.open"))

        #expect(menu.contains("\"search.moreActions.help.v4\""))
        #expect(!menu.contains("\"search.moreActions.help.v3\""),
                "the help text still omits Search Within These Results (#1577 lane 4)")
        #expect(!menu.contains("\"search.moreActions.help\""), "the help text still omits the lookup and the tips")
        #expect(!menu.contains("\"search.moreActions.help.v2\""), "the help text still omits Select Results (#1576)")
    }

    @Test("iOS: no sixth icon in the actions bar")
    func actionsBarIsUnchanged() throws {
        let view = try Self.source(Self.searchView)
        let bar = try Self.declaration("private var searchActions: some View {", in: view)
        let hstack = try Self.balanced(from: try #require(bar.range(of: "HStack(")).lowerBound, in: bar)
        #expect(!hstack.contains("questionmark.circle"))
        #expect(!hstack.contains("showSearchTips"))
        // Its controls stand in a line of their own, or beside the choice of Keywords or Meaning on a phone on its side (row L200).
        for line in ["private var searchActionsBar: some View {", "private var modeAndActionsBar: some View {"] {
            let drawn = try Self.declaration(line, in: view)
            #expect(drawn.split(separator: "\n").contains { $0.trimmingCharacters(in: .whitespaces) == "searchActions" },
                    "`\(line)` doesn't draw the bar's controls")
            #expect(!drawn.contains("questionmark.circle") && !drawn.contains("showSearchTips"))
        }
    }

    @Test("iOS: the pre-search link shows in Keywords mode only, and runs no search")
    func preSearchLinkIsKeywordOnly() throws {
        let view = try Self.source(Self.searchView)
        let screen = try Self.declaration("private var promptContent: some View {", in: view)
        #expect(screen.contains("vm.searchMode.initialPrompt(scoped: !vm.effectiveVolumeIds.isEmpty)"))
        let split = try Self.branches(of: "if vm.searchMode == .keywords {", in: screen)
        #expect(split.then.contains("showSearchTips = true"))
        #expect(!split.then.contains("runSearch"), "a tips link must not become a search entry point")
        #expect(!split.then.contains("vm.search("))
        #expect(split.else.isEmpty, "the Meaning-mode screen must not offer a second link")
        // In a scroll view of its own, or in the page where the rows over it scroll with it (row L200).
        for place in ["private var initialPromptView: some View {", "private var scrollingPage: some View {"] {
            let scrolls = try Self.declaration(place, in: view)
            #expect(scrolls.contains("ScrollView {") && scrolls.contains("promptContent"),
                    "the prompt and link clip at accessibility sizes without a scroll view: `\(place)`")
        }

        let results = try Self.declaration("private var resultsSection: some View {", in: view)
        #expect(results.contains("initialPromptView"))
    }

    @Test("iOS: the Query Inspector link is a sibling below the disclosure button, on a refused or narrowed query")
    func inspectorLinkIsASibling() throws {
        let view = try Self.source(Self.searchView)
        let card = try Self.declaration("private var queryInspectorCard: some View {", in: view)
        let split = try Self.branches(of: "if inspection.isRefused || inspection.isApproximate {", in: card)
        #expect(split.then.contains("showSearchTips = true"))
        #expect(split.else.isEmpty)
        // And that gated link is the card's only one: a second, ungated link would show on every inspected query.
        let links = card.components(separatedBy: "showSearchTips = true").count - 1
        #expect(links == 1, "the Query Inspector card opens Search Tips from \(links) places; only the gated link may")

        // Below the disclosure button: after its accessibility label, which is the last modifier on that button.
        let disclosure = try #require(card.range(of: ".accessibilityLabel(inspectorExpanded"))
        let gate = try #require(card.range(of: "if inspection.isRefused || inspection.isApproximate {"))
        #expect(disclosure.upperBound < gate.lowerBound, "the link must sit below the disclosure button")
        // And never inside its label, where VoiceOver cannot reach a nested button.
        let label = try Self.balanced(from: try #require(card.range(of: "label: {")).lowerBound, in: card)
        #expect(label.contains("QueryInspectorStrip("), "the label slice missed the strip, so the check proves nothing")
        #expect(!label.contains("showSearchTips"))

        // Whole-file ban: a link anywhere in the strip's file would be nested inside the disclosure button's label.
        let strip = try Self.source("FRUSExplorer/Search/QueryInspectorView.swift")
        #expect(!strip.contains("showSearchTips") && !strip.contains("search.tips."))
    }

    @Test("iPadOS: Find ▸ Search Tips raises the Search tab and asks it for the sheet, with no shortcut")
    func iPadFindMenuRequestsTips() throws {
        let app = try Self.source(Self.app)
        let menu = try Self.declaration("struct IOSFindMenuContent: View {", in: app)
        #expect(menu.contains("\"menu.find.searchTips\""), "no Search Tips item in the iPadOS Find menu")
        let span = try Self.span(from: "\"menu.find.searchTips\"", to: "Button(", in: menu)
        #expect(span.contains("appState.openTab(.search, from: tabs?.scene)"))
        #expect(span.contains("appState.openSearchTips(from: tabs?.scene)"))
        #expect(!span.contains(".keyboardShortcut"), "Q2 decided no new keyboard shortcut")
        let shortcuts = menu.components(separatedBy: ".keyboardShortcut(").count - 1
        #expect(shortcuts == 2, "the iPadOS Find menu carries exactly ⌘F and ⌥⌘F; found \(shortcuts)")
    }

    /// #2418: ⌥⌘F opened the tab and left the cursor out of its field, so a reader with a keyboard had to touch the screen
    /// before typing. The tab and the cursor go to the same window, the one in front.
    @Test("iPadOS: Find ▸ Search raises the Search tab and asks it for the cursor, both in the window in front (#2418)")
    func iPadFindMenuPutsTheCursorInSearch() throws {
        let menu = try Self.declaration("struct IOSFindMenuContent: View {", in: try Self.source(Self.app))
        #expect(menu.contains("private var tabs: WindowTabs? { MenuBar.shared.front?.tabs }"))
        let span = try Self.span(from: "\"menu.find.search\"", to: ".keyboardShortcut(", in: menu)
        #expect(span.contains("appState.openTab(.search, from: tabs?.scene)"))
        #expect(span.contains("appState.openSearchField(from: tabs?.scene)"))

        let view = try Self.source(Self.searchView)
        let consume = try Self.declaration("private func consumePendingSearchField(in window: WindowCover) {", in: view)
        #expect(consume.contains("consumeHandoff(\\.pendingSearchField, for: sceneID, orAnyWindow: true)"))
        // Both only while nothing is over the window, asked again each time round: before the tab is drawn it's in no window, and
        // a note being written in a sheet over a document would go with the document.
        let uncovered = try Self.block(after: "if !window.isCovered {", in: consume)
        #expect(uncovered.contains("vm.navigationPath.removeAll()"), "a document over the results has no field to type in")
        #expect(uncovered.contains("searchFieldFocused = true"))
        #expect(consume.components(separatedBy: "navigationPath").count == 2 && consume.components(separatedBy: "searchFieldFocused = true").count == 2,
                "a step is taken under a sheet")
        let body = try Self.declaration("var body: some View {", in: view)
        let arguments = try Self.arguments(of: ".modifier(SearchFieldRequest(", in: body)
        #expect(arguments.contains("pending: appState.pendingSearchField"))
        #expect(arguments.contains("consume: consumePendingSearchField"))
        let reader = try Self.declaration("private struct SearchFieldRequest: ViewModifier {", in: view)
        #expect(try Self.block(after: ".onAppear {", in: reader).contains("consume(window)"), "a request made before Search appears is never read")
        #expect(reader.contains("if request != nil, isOnScreen { consume(window) }"), "a Search tab that is off the screen must leave it")
        #expect(reader.contains(".background(WindowCoverReader(cover: window))"), "a window that is never told answers that it's covered")
    }

    @Test("iOS: SearchView consumes the request once, on appearing and while on screen, and presents from the stack")
    func searchViewConsumesTheRequest() throws {
        let view = try Self.source(Self.searchView)
        let consume = try Self.declaration("private func consumePendingSearchTips() {", in: view)
        #expect(consume.contains("consumeHandoff(\\.pendingSearchTips, for: sceneID, orAnyWindow: true)"))
        #expect(consume.contains("showSearchTips = true"))

        // One modifier on the body chain carries the sheet and the request.
        let body = try Self.declaration("var body: some View {", in: view)
        #expect(body.contains(".modifier(SearchTipsPresenter("), "SearchView's body does not mount the Search Tips presenter")
        let arguments = try Self.arguments(of: ".modifier(SearchTipsPresenter(", in: body)
        #expect(arguments.contains("isPresented: $showSearchTips"))
        #expect(arguments.contains("pendingRequest: appState.pendingSearchTips"))
        #expect(arguments.contains("consume: consumePendingSearchTips"))
        // Q3: the sheet shows the Meaning note in Meaning mode only if the Search screen's real mode reaches it.
        #expect(arguments.contains("searchMode: vm.searchMode"), "the presenter is not given the Search screen's mode")

        let presenter = try Self.declaration("private struct SearchTipsPresenter: ViewModifier {", in: view)
        let sheet = try Self.block(after: ".sheet(isPresented: $isPresented) {", in: presenter)
        #expect(sheet.contains("SearchTipsSheet(searchMode: searchMode)"), "the sheet is not given the mode it was passed")
        let appear = try Self.block(after: ".onAppear {", in: presenter)
        #expect(appear.contains("isOnScreen = true"))
        #expect(appear.contains("consume()"), "a request made before Search appears is never read")
        let disappear = try Self.block(after: ".onDisappear {", in: presenter)
        #expect(disappear.contains("isOnScreen = false"),
                "a Search tab hidden behind another keeps isOnScreen and takes the Find menu's request")
        let observer = try Self.block(after: ".onChange(of: pendingRequest) { _, request in", in: presenter)
        #expect(observer.contains("if request != nil, isOnScreen { consume() }"),
                "a hidden tab's SearchView must leave the request for the one on screen")
    }
}
