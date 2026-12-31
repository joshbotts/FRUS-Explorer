// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
@testable import FRUSExplorer

// MARK: - WindowPagesTests

/// What Back leaves for Forward (row L196, #2423), read from the changes of a window's path alone.
///
/// The toolbar's ‹ changes the path and tells nobody, so `WindowPages` has to know a step back from a page that the reader opened
/// by comparing two paths. Each test makes the changes a window makes, and calls ``WindowPages/follow(_:)`` after each, as the
/// window's `onChange` does.
///
/// Version history:
///   1.0 — 2026-12-30 (row L196): initial implementation
@Suite("What Back leaves, Forward goes on to (row L196, #2423)")
struct WindowPagesTests {

    /// A window: its path, and what it knows of it.
    private struct Window {
        var path: [String] = []
        var pages = WindowPages<String>()

        /// Changes the path as a link, the ‹ or another window does, and lets the window follow it.
        mutating func set(_ path: [String]) {
            self.path = path
            pages.follow(path)
        }

        /// The menu's Back, and then the window's own `onChange`.
        mutating func back() {
            pages.goBack(on: &path)
            pages.follow(path)
        }

        /// The menu's Forward, and then the window's own `onChange`.
        mutating func forward() {
            pages.goForward(on: &path)
            pages.follow(path)
        }
    }

    @Test("A step back leaves its page ahead, and the pages come again in the order they were first opened")
    func stepsBackAndForward() {
        var window = Window()
        for path in [["a"], ["a", "b"], ["a", "b", "c"]] { window.set(path) }
        #expect(window.pages.ahead.isEmpty, "a page the reader opens has nothing ahead of it")
        window.back()
        #expect(window.path == ["a", "b"])
        #expect(window.pages.ahead == ["c"])
        window.back()
        #expect(window.path == ["a"])
        #expect(window.pages.ahead == ["b", "c"], "the page left last comes first")
        window.back()
        #expect(window.path.isEmpty, "the first page of the window is the one under its path")
        window.forward()
        window.forward()
        #expect(window.path == ["a", "b"])
        #expect(window.pages.ahead == ["c"])
        window.forward()
        #expect(window.path == ["a", "b", "c"])
        #expect(window.pages.ahead.isEmpty)
    }

    /// The ‹ tells nobody, so this is all the window hears of it. Holding it, the reader can go back several pages at once.
    @Test("The toolbar's ‹ counts as a step back, several pages at once too, and Forward works after it")
    func theToolbarsBackCounts() {
        var window = Window()
        window.set(["a", "b", "c"])
        window.set(["a"])
        #expect(window.pages.ahead == ["b", "c"])
        window.forward()
        #expect(window.path == ["a", "b"])
        #expect(window.pages.ahead == ["c"])
    }

    @Test("A page that the reader opens after going back lets go of what was ahead")
    func aNewPageLetsGo() {
        var window = Window()
        window.set(["a", "b", "c"])
        window.back()
        window.set(["a", "b", "x"])
        #expect(window.pages.ahead.isEmpty)
        window.forward()
        #expect(window.path == ["a", "b", "x"], "there is nothing to go on to")
    }

    @Test("Opening the very page that is ahead is a step forward, and keeps the pages after it")
    func openingThePageAheadKeepsTheRest() {
        var window = Window()
        window.set(["a", "b", "c"])
        window.set([])
        window.set(["a"])
        #expect(window.pages.ahead == ["b", "c"])
        window.set(["a", "b", "x"])
        #expect(window.pages.ahead.isEmpty, "two pages at once, of which the second is another")
    }

    @Test("A document sent from another window takes the place of the path, and is no step back")
    func aReplacedPathLetsGo() {
        var window = Window()
        window.set(["a", "b"])
        window.set(["a"])
        #expect(window.pages.ahead == ["b"])
        window.set(["z"])
        #expect(window.pages.ahead.isEmpty)
        window.back()
        #expect(window.path.isEmpty)
        #expect(window.pages.ahead == ["z"])
    }

    @Test("With nothing behind or ahead, neither step changes anything")
    func nothingToTake() {
        var window = Window()
        window.back()
        window.forward()
        #expect(window.path.isEmpty && window.pages.ahead.isEmpty)
        window.set(["a"])
        window.forward()
        #expect(window.path == ["a"] && window.pages.ahead.isEmpty)
    }

    /// ⌘[ pressed twice in quick succession comes before the window has heard of the first.
    @Test("Two presses before the window's next update are two steps")
    func twoPressesAtOnce() {
        var path = ["a", "b", "c"]
        var pages = WindowPages<String>()
        pages.follow(path)
        pages.goBack(on: &path)
        pages.goBack(on: &path)
        pages.follow(path)
        #expect(path == ["a"])
        #expect(pages.ahead == ["b", "c"])
        pages.goForward(on: &path)
        #expect(pages.ahead == ["c"], "the menu would offer the page that is open already")
        pages.goForward(on: &path)
        #expect(pages.ahead.isEmpty)
        pages.follow(path)
        #expect(path == ["a", "b", "c"])
        #expect(pages.ahead.isEmpty)
    }

    /// A restored window has a path before anything has followed it.
    @Test("A path that was never followed is known at the first step")
    func aPathNotYetFollowed() {
        var path = ["a", "b"]
        var pages = WindowPages<String>()
        pages.goBack(on: &path)
        #expect(path == ["a"])
        #expect(pages.ahead == ["b"])
    }

    /// The Corpus Browser's sidebar empties the path, which looks the same as going back to the start of it. The reader may have
    /// gone back before it, which left a page ahead too.
    @Test("Another choice in the sidebar empties the path, is no step back, and lets go of what was ahead", arguments: [false, true])
    func aSidebarsChoiceStartsOver(afterGoingBack: Bool) {
        var window = Window()
        window.set(["volume", "chapter"])
        if afterGoingBack {
            window.back()
            #expect(window.pages.ahead == ["chapter"])
        }
        window.path = []
        window.pages.startOver()
        window.pages.follow(window.path)
        #expect(window.pages.ahead.isEmpty, "Forward would open a chapter of the page the reader has left")
        window.forward()
        #expect(window.path.isEmpty)
    }

    /// A volume scope's editor closes itself with Done, which drops the last page of the path.
    @Test("A page closed because the reader was done with it isn't ahead, and the pages under it are still behind")
    func aFinishedPageIsNotAhead() {
        var window = Window()
        window.set(["scope", "editor"])
        window.path.removeLast()
        window.pages.startOver(at: window.path)
        window.pages.follow(window.path)
        #expect(window.pages.ahead.isEmpty)
        window.back()
        #expect(window.path.isEmpty)
        #expect(window.pages.ahead == ["scope"])
    }
}

// MARK: - WindowHistoryCommandsTests

/// A menu is drawn again only when what a window publishes has changed, so two of these are equal when a menu would draw the same
/// for the same pages.
@Suite("What the Document menu's Back and Forward are told (row L196, #2423)")
@MainActor
struct WindowHistoryCommandsTests {

    @Test("Two values are equal by whose pages they are and by the two flags, one at a time")
    func equality() {
        let base = WindowHistoryCommands(of: "main", canGoBack: true, goBack: {}, canGoForward: false, goForward: {})
        #expect(WindowHistoryCommands(of: "main", canGoBack: true, goBack: { print("another") }) == base,
                "a step reads the window when it's taken, so another closure is no change")
        #expect(WindowHistoryCommands(of: "other", canGoBack: true, goBack: {}) != base,
                "one graph's Back must never be kept for the next graph's")
        #expect(WindowHistoryCommands(of: "main", canGoBack: false, goBack: {}) != base)
        #expect(WindowHistoryCommands(of: "main", canGoBack: true, goBack: {}, canGoForward: true, goForward: {}) != base)
    }

    @Test("A page that keeps no way forward leaves Forward dimmed")
    func backAlone() {
        var steps = 0
        let commands = WindowHistoryCommands(of: "graph", canGoBack: true, goBack: { steps += 1 })
        #expect(!commands.canGoForward)
        commands.goForward()
        #expect(steps == 0)
        commands.goBack()
        #expect(steps == 1)
    }
}

// MARK: - MacMenuBarWiringTests

/// The Mac's menus and windows as their sources have them, since this target is built for iOS alone: which windows give the
/// Document menu their pages, that a graph's menu item takes the graph's own step, and the items the owner approved (row L196;
/// #2423, and the owner's answers 1029 and 1031).
///
/// Version history:
///   1.0 — 2026-12-30 (row L196): initial implementation
@Suite("The Mac's Document, View and Help menus, and the Corpus Browser's sidebar, are wired (row L196)")
struct MacMenuBarWiringTests {

    /// A source file of the app, without the lines that are comments.
    private static func code(_ file: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appending(path: "FRUSExplorer/\(file)"), encoding: .utf8)
            .split(separator: "\n", omittingEmptySubsequences: false)
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }.joined(separator: "\n")
    }

    /// The braces that `header` opens in `source`, with its spaces run together so that a line's length doesn't matter.
    private static func body(of header: String, in source: String) throws -> String {
        let start = try #require(source.range(of: header), "no «\(header)»")
        let block = try #require(WindowTargetingTests.balancedBlock(in: source, from: start.lowerBound))
        return String(block).replacing(/\s+/, with: " ")
    }

    // MARK: Back and Forward

    @Test("Back and Forward are the first two items of the Mac's Document menu, on ⌘[ and ⌘], over a divider")
    func theDocumentMenuBeginsWithThem() throws {
        let app = try Self.code("App/FRUSExplorerApp.swift")
        let menu = try Self.body(of: "struct DocumentMenuContent: View {", in: app)
        let items = try #require(menu.range(of: "var body: some View { #if os(macOS) BackAndForwardMenuItems() Divider() #endif"),
                                 "the Mac's two items and their divider don't begin the menu, or an iPad has them too")
        let previous = try #require(menu.range(of: "\"menu.document.previous\""))
        #expect(items.upperBound < previous.lowerBound)
        let both = try Self.body(of: "struct BackAndForwardMenuItems: View {", in: Self.code("App/WindowHistory.swift"))
        #expect(both.contains(#"defaultValue: "Back")) { take(history?.goBack) } .keyboardShortcut("[", modifiers: .command) .disabled(history?.canGoBack != true)"#))
        #expect(both.contains(#"defaultValue: "Forward")) { take(history?.goForward) } .keyboardShortcut("]", modifiers: .command) .disabled(history?.canGoForward != true)"#))
        #expect(both.contains("guard NSApp.keyWindow?.sheetParent == nil else { return }"),
                "⌘[ under a sheet would turn the page the sheet is about")
    }

    /// Each names its own path four times, so a window that followed one and stepped on another would fail here.
    @Test("Each of the Mac's windows that opens pages follows its path and gives the menu both steps on it", arguments: [
        ("App/MainWindowView.swift", "navigationPath"),
        ("App/MacDocumentView.swift", "navigationPath"),
        ("App/MacCorpusBrowserWindow.swift", "detailPath"),
    ])
    func windowsWithAPathGiveBothSteps(file: String, path: String) throws {
        let window = try Self.code(file).replacing(/\s+/, with: " ")
        #expect(window.contains(".onChange(of: \(path)) { _, path in pages.follow(path) }"), "the toolbar's ‹ would leave no way forward")
        #expect(window.contains("canGoBack: !\(path).isEmpty, goBack: { pages.goBack(on: &\(path)) }"))
        #expect(window.contains("canGoForward: !pages.ahead.isEmpty, goForward: { pages.goForward(on: &\(path)) }"))
        #expect(window.contains(".focusedSceneValue(\\.windowHistory, historyCommands as WindowHistoryCommands?)"))
        #expect(window.components(separatedBy: "WindowHistoryCommands(of:").count == 2, "one window has one history")
    }

    /// Every one of these had a Back of its own on the screen, and keeps no way forward. A comparison's is the toolbar's ‹, over a
    /// page that is open while `comparison` holds one.
    @Test("A graph, a network and a compared word cloud give the menu the very step their own Back takes", arguments: [
        ("CrossReference/CrossReferenceGraphView.swift", "canGoBack: !vm.history.isEmpty, goBack: { vm.navigateBack() }", "vm.navigateBack()"),
        ("Analytics/PersonCoMentionGraphView.swift", "canGoBack: vm.canNavigateBack, goBack: { vm.navigateBack() }", "vm.navigateBack()"),
        ("Analytics/ArchivalNetworkView.swift", "canGoBack: !history.isEmpty, goBack: goBack", "Button(action: goBack)"),
        ("Analytics/WordCloud/WordCloudView.swift", "canGoBack: comparison != nil, goBack: { comparison = nil }",
         ".navigationDestination(item: $comparison)"),
    ])
    func graphsGiveTheirOwnBack(file: String, menu: String, onScreen: String) throws {
        let view = try Self.code(file).replacing(/\s+/, with: " ")
        let published = try #require(view.range(of: menu), "the menu's Back is another step than the screen's, or none")
        #expect(view.contains(".focusedSceneValue(\\.windowHistory"))
        let rest = view[..<published.lowerBound] + view[published.upperBound...]
        #expect(rest.contains(onScreen), "the screen's own Back is gone, or takes another step")
    }

    /// The window that a volume's graph and the lists share has a Back on the graph and one on its toolbar.
    @Test("A volume's graph gives its own Back while it has one, and then the way back to the list of volumes")
    func theGraphWindowsTwoBacks() throws {
        let window = try Self.body(of: "private var pickerHistory: WindowHistoryCommands {",
                                   in: Self.code("CrossReference/CrossReferenceGraphWindowView.swift"))
        let graph = try #require(window.range(of: "graph.canNavigateBack"))
        let step = try #require(window.range(of: "graph.navigateBack(from: store"))
        let list = try #require(window.range(of: "canGoBack: !isAtVolumePicker, goBack: { withAnimation { stage = .selectVolume } }"))
        #expect(graph.upperBound <= step.lowerBound && step.upperBound <= list.lowerBound)
    }

    /// The Corpus Browser pushed a related collection past its path, so its page had no way back in the menu and opened its
    /// volumes in another window's place.
    @Test("In the Corpus Browser a related collection is a page of the window's own path")
    func relatedCollectionsAreOnThePath() throws {
        let page = try Self.code("SourceExplorer/CollectionDetailView.swift").replacing(/\s+/, with: " ")
        #expect(page.contains("#if os(macOS) if onOpenVolumeInPlace != nil { NavigationLink(value: CorpusNavValue.collection(collectionId: item.record.id)) { relatedRow(item) } } else { relatedLink(item) } #else relatedLink(item) #endif"))
    }

    // MARK: View, and the names of what is shown

    @Test("View has the system's sidebar item, and Show Parts under it")
    func theViewMenu() throws {
        let app = try Self.code("App/FRUSExplorerApp.swift").replacing(/\s+/, with: " ")
        #expect(app.contains("SidebarCommands() CommandGroup(after: .sidebar) { CollectionViewMenuContent() }"))
        #expect(!app.contains("CommandGroup(after: .toolbar)"))
    }

    /// Each was a toggle that kept its name, with a checkmark while the thing was shown. The Mac's own items change their names.
    @Test("The rail, the preview and the parts are Show or Hide by what is on the screen, and none has a checkmark", arguments: [
        ("struct DocumentMenuContent: View {", "commands?.isResearchPanelVisible == true",
         "\"menu.document.researchPanel.hide\", defaultValue: \"Hide Research Rail\"", "\"menu.document.researchPanel\", defaultValue: \"Show Research Rail\""),
        ("struct CollectionMenuContent: View {", "detail?.isPreviewShown == true",
         "\"menu.collection.preview.hide\", defaultValue: \"Hide Preview\"", "\"menu.collection.preview\", defaultValue: \"Show Preview\""),
        ("struct CollectionViewMenuContent: View {", "detail?.isPreviewShown == true && detail?.isPartsShown == true",
         "CollectionPreviewPointing.hidePartsTitle", "CollectionPreviewPointing.showPartsTitle"),
    ])
    func showBecomesHide(menu: String, shown: String, hide: String, show: String) throws {
        let menu = try Self.body(of: menu, in: Self.code("App/FRUSExplorerApp.swift"))
        let condition = try #require(menu.range(of: "Button(\(shown) ? "), "the item doesn't ask what is on the screen")
        let hides = try #require(menu.range(of: hide, range: condition.upperBound..<menu.endIndex))
        let shows = try #require(menu.range(of: show, range: hides.upperBound..<menu.endIndex))
        #expect(condition.upperBound <= hides.lowerBound && hides.upperBound <= shows.lowerBound)
        #expect(!menu.contains("Toggle("), "a toggle has a checkmark, beside a name that says the same")
    }

    @Test("Show Parts and Hide Parts are the switch's two names")
    func partsTitles() {
        #expect(CollectionPreviewPointing.showPartsTitle == "Show Parts")
        #expect(CollectionPreviewPointing.hidePartsTitle == "Hide Parts")
    }

    // MARK: The Corpus Browser's sidebar

    /// They were in the toolbar, where the sidebar's first width has no room for them, so all three stood behind the ».
    @Test("People and Subjects are rows under Editors that open their windows, and the sidebar has no toolbar")
    func peopleAndSubjectsAreRows() throws {
        let code = try Self.code("App/MacCorpusBrowserWindow.swift")
        let window = try Self.body(of: "struct CorpusBrowserWindowView: View {", in: code)
        let detail = try #require(window.range(of: "} detail: {"))
        let sidebar = window[..<detail.lowerBound]
        #expect(!sidebar.contains(".toolbar {"), "a button there is behind the » while the sidebar is at its first width")
        var place = sidebar.startIndex
        for row in [".tag(CorpusSidebarItem.editors)", "defaultValue: \"People\"", "action: openPeople)",
                    "defaultValue: \"Subjects\"", "action: openSubjects)", ".tag(CorpusSidebarItem.archives)"] {
            let found = try #require(sidebar.range(of: row, range: place..<sidebar.endIndex), "\(row) isn't in its place")
            place = found.upperBound
        }
        for (open, tool, id) in [("private func openPeople() {", ".people", "frus.people"),
                                 ("private func openSubjects() {", ".subjects", "frus.subjects")] {
            let opened = try Self.body(of: open, in: code)
            #expect(opened == "{ appState.bindTool(\(tool), to: appState.provenance(of: .corpusBrowser)) openWindow.fronting(id: \"\(id)\") }")
        }
    }

    /// Measured on macOS 27.3: a list there makes its heading and the buttons in it one element for VoiceOver, named by the
    /// first button, and lists its actions the other way round from how they're given.
    @Test("The Subseries heading holds the order and the filter, and keeps its name for VoiceOver with both as its actions")
    func theHeadingHoldsTheTwoButtons() throws {
        let heading = try Self.body(of: "private var subseriesHeading: some View {", in: Self.code("App/MacCorpusBrowserWindow.swift"))
        let order = try #require(heading.range(of: "headingButton(sortName,"))
        let filter = try #require(heading.range(of: "headingButton(downloadedFilterName,"))
        #expect(order.upperBound <= filter.lowerBound)
        #expect(heading.contains("""
            .accessibilityElement(children: .ignore) .accessibilityLabel(name) .accessibilityAddTraits(.isHeader) \
            .accessibilityActions { Button(downloadedFilterName) { filterDownloaded.toggle() } Button(sortName) { sortDescending.toggle() } }
            """))
    }

    /// A choice in the sidebar and an editor's Done empty the path or drop its last page, and neither is a step back.
    @Test("A sidebar's choice and the scope editor's Done leave nothing ahead")
    func whatIsNoStepBack() throws {
        let window = try Self.code("App/MacCorpusBrowserWindow.swift").replacing(/\s+/, with: " ")
        #expect(window.contains(".onChange(of: selection) { _, _ in detailPath = [] pages.startOver()"))
        #expect(window.contains("detailPath.removeLast() pages.startOver(at: detailPath)"))
    }

    // MARK: + Filter, and Settings

    /// #2405: a borderless menu draws a label's picture and title and nothing else, so the outline was left out.
    @Test("+ Filter is one text in a plain button, with its outline, and offers what its search can use")
    func addFilterDrawsItsOutline() throws {
        let menu = try Self.body(of: "private var addFilterMenu: some View {", in: Self.code("App/SearchSheet.swift"))
        #expect(menu.contains("over: searchVM.coverageAtRest)"))
        let label = try #require(menu.range(of: "} label: { let plus = Image(systemName: \"plus\") Text(\"\\(plus) "), "the label is more than one text")
        let outline = try #require(menu.range(of: ".overlay(Capsule().strokeBorder("))
        let style = try #require(menu.range(of: ".menuStyle(.button) .buttonStyle(.plain)"), "the outline isn't drawn in another style")
        #expect(label.upperBound <= outline.lowerBound && outline.upperBound <= style.lowerBound)
        #expect(menu.contains(".help(SearchFilterTokens.addHelp(over: searchVM.coverageAtRest))"))
    }

    /// #2424: they opened on *Volumes & Storage* each time. A page that a later version doesn't have opens that one still.
    @Test("The Mac's Settings open on the page they were last on, which a button that leads to a page still overrides")
    func settingsOpenWhereTheyWere() throws {
        let settings = try Self.code("Settings/FRUSSettingsView.swift").replacing(/\s+/, with: " ")
        #expect(settings.contains("@AppStorage(SettingsKeys.macSettingsPane) private var selection: SettingsPane = .volumesStorage"))
        #expect(settings.contains("consumePendingSettingsPane()"))
        #expect(SettingsPane(rawValue: "a page of a later version") == nil)
        for pane in SettingsPane.allCases { #expect(SettingsPane(rawValue: pane.rawValue) == pane) }
    }
}
