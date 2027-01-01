// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

#if os(iOS)

import Foundation
import SwiftData
import SwiftUI
import Testing
import UIKit
import os
@testable import FRUSExplorer

// MARK: - IPadMenuBarTests

/// What an iPad's menu bar acts on in the window in front (row L196, #2418; the owner's answer 1030): its five tabs, and the
/// request that puts the cursor in Search's field. `IPadMenuBarUITests` presses the keys on an iPad.
///
/// Version history:
///   1.0 — 2026-12-30 (row L196): initial implementation
@Suite("An iPad's menu bar acts on the window in front (row L196, #2418)")
@MainActor
struct IPadMenuBarTests {

    /// A source file of the app, without the lines that are comments, each run of spaces one space.
    private static func code(_ file: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appending(path: "FRUSExplorer/\(file)"), encoding: .utf8)
            .split(separator: "\n", omittingEmptySubsequences: false)
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }.joined(separator: "\n")
            .replacing(/\s+/, with: " ")
    }

    /// One name for one tab in the tab bar, the sidebar and the menu, and one order, since the menu gives each tab the key of its
    /// place.
    @Test("View lists the five tabs in the tab bar's words and order")
    func theMenusTabsAreTheTabBars() throws {
        #expect(AppTab.allCases.map(\.title) == ["Browse", "Search", "Research", "Collections", "Settings"])
        let tab = try Regex(#"Tab\( AppTab\.(\w+)\.title, systemImage: "[\w.]+", value: AppTab\.(\w+) \)"#)
        let bar = try Self.code("App/MainTabView.swift").matches(of: tab).map { [$0.output[1].substring, $0.output[2].substring] }
        #expect(bar == AppTab.allCases.map { [Substring($0.rawValue), Substring($0.rawValue)] })
    }

    @Test("Each tab has the key of its place, a checkmark while it's the one on the screen, and is dimmed in a window with no tabs")
    func theMenusKeys() throws {
        let menu = try Self.code("App/IPadMenuBar.swift")
        #expect(menu.contains(#"ForEach(Array(AppTab.allCases.enumerated()), id: \.element) { place, tab in"#))
        #expect(menu.contains("Toggle(tab.title, isOn: Binding(get: { tabs?.selected == tab }, set: { _ in tabs?.choose(tab) }))"))
        #expect(menu.contains(#".keyboardShortcut(KeyEquivalent(Character("\(place + 1)")), modifiers: .command) .disabled(tabs == nil)"#))
        let app = try Self.code("App/FRUSExplorerApp.swift")
        #expect(app.contains("CommandGroup(after: .sidebar) { TabMenuContent() }"))
        #expect(try Self.code("App/MainTabView.swift").contains(#".focusedSceneValue(\.windowTabs, windowTabs as WindowTabs?)"#))
    }

    /// A tap can't reach the tab bar under a sheet, and a key can: the reader would close a note onto another tab than the one
    /// they had left.
    @Test("A tab's key leaves the tabs alone while another screen is over them")
    func theTabsUnderASheet() throws {
        let shell = try Self.code("App/MainTabView.swift")
        #expect(shell.contains("choose: { tab in if !window.isCovered { selectedTab = tab } })"))
        #expect(shell.contains(".background(WindowCoverReader(cover: window))"), "a window that is never told answers that it's covered")
    }

    @Test("A menu is drawn again when the window in front or its open tab is another, and not otherwise")
    func equality() {
        let base = WindowTabs(scene: SceneID("front"), selected: .search, choose: { _ in })
        #expect(WindowTabs(scene: SceneID("front"), selected: .search, choose: { print($0) }) == base)
        #expect(WindowTabs(scene: SceneID("other"), selected: .search, choose: { _ in }) != base)
        #expect(WindowTabs(scene: SceneID("front"), selected: .browse, choose: { _ in }) != base)
    }

    @Test("The request for the cursor goes to the window in front, and one window takes it, once")
    func theCursorsRequest() {
        let state = AppState()
        let front = SceneID("front"), other = SceneID("other")
        state.openSearchField(from: front)
        #expect(state.consumeHandoff(\.pendingSearchField, for: other, orAnyWindow: true) == nil, "another window took the cursor")
        #expect(state.consumeHandoff(\.pendingSearchField, for: front, orAnyWindow: true) == true)
        #expect(state.consumeHandoff(\.pendingSearchField, for: front, orAnyWindow: true) == nil, "it was taken twice")
        // From a document's window or a tool's, which has no Search of its own, the first main window takes it.
        state.openSearchField(from: nil)
        #expect(state.consumeHandoff(\.pendingSearchField, for: other, orAnyWindow: true) == true)
        #expect(state.pendingSearchField == nil)
    }

    /// Pressed twice in a row, ⌥⌘F asks twice, and the second press must be heard as the first was.
    @Test("Each press is a request of its own")
    func eachPressIsARequest() {
        let state = AppState()
        state.openSearchField(from: SceneID("front"))
        let first = state.pendingSearchField
        state.openSearchField(from: SceneID("front"))
        #expect(state.pendingSearchField != first, "Search's `onChange` would hear nothing")
    }
}

// MARK: - MenuBarTests

/// Which window an iPad's menus act on when two of the app's are open (row L196, #2418): the one in front, with a document's window
/// beside the main one. What a window has is its own, so what changes in the one behind can't reach the menus.
///
/// `IPadMenuBarUITests` presses the keys, and its first test does so as a reader's iPad has them, with the keyboard there from the
/// start.
///
/// Version history:
///   1.0 — 2026-12-31 (row L196, #2418): initial implementation
@Suite("An iPad's menus act on the window in front, and on no other (row L196, #2418)", .serialized)
@MainActor
struct MenuBarTests {

    /// The main window, with tabs, and a document's, which has a document and no tabs, side by side in the test host's scene.
    @MainActor
    struct SideBySide {
        /// What iPadOS would answer: which window has the keyboard, and which are on the screen.
        final class Screen {
            var keyboard: UIWindow?
            var windows: [UIWindow] = []
        }

        /// How the windows' looks change as the keyboard goes from one to the other.
        enum Looks: CaseIterable {
            /// Each window's is active while it has the keyboard, as for windows that stand side by side.
            case followTheKeyboard
            /// That of the one that is left turns inactive, and active again in the background, and the one in front changes nothing: read
            /// of two windows that each fill the screen. The menus' first form went with the window whose look had turned active.
            case ofTheOneThatIsLeft
        }

        let screen = Screen()
        let menuBar: MenuBar
        let main = MenuWindow(), document = MenuWindow()
        let mainWindow: UIWindow, documentWindow: UIWindow

        init() throws {
            let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
                                     "the test host has no window scene")
            let screen = screen, menuBar = MenuBar(withTheKeyboard: { screen.keyboard }, isOnScreen: { screen.windows.contains($0) })
            self.menuBar = menuBar
            mainWindow = Self.window(in: scene, for: main, of: menuBar)
            documentWindow = Self.window(in: scene, for: document, of: menuBar)
            screen.windows = [mainWindow, documentWindow]
            main.tabs = Self.tabs(on: .browse)
            document.document = Self.actions(of: "frus1961-63v05/d42")
        }

        /// A window without the keyboard, with the view that `OffersMenus` puts in each.
        private static func window(in scene: UIWindowScene, for menus: MenuWindow, of menuBar: MenuBar) -> UIWindow {
            let window = UIWindow(windowScene: scene)
            window.traitOverrides.activeAppearance = .inactive
            window.rootViewController = UIViewController()
            window.isHidden = false
            let view = MenuWindowView { menuBar.aWindowChanged() }
            menus.guide.view = view
            menuBar.add(menus)
            window.rootViewController?.view.addSubview(view)
            return window
        }

        static func tabs(on tab: AppTab) -> WindowTabs { WindowTabs(scene: SceneID("main"), selected: tab, choose: { _ in }) }

        static func actions(of document: String) -> DocumentCommandActions {
            DocumentCommandActions(documentKey: document, canGoPrevious: true, canGoNext: true, canHighlight: false,
                                   highlightNames: HighlightColorNames(), highlightColorUsedLast: .yellow,
                                   isResearchPanelVisible: true, goPrevious: {}, goNext: {}, addNote: {}, highlightSelection: { _ in },
                                   toggleResearchPanel: {}, openInNewWindow: {}, canFindInDocument: true, startFindInDocument: {},
                                   findNext: {}, findPrevious: {}, printDocument: {})
        }

        /// Gives the keyboard to `window`, or to neither, which is how it can be while a menu is open, and changes the look of the
        /// windows as iPadOS does.
        func bringForward(_ window: UIWindow?, looks: Looks = .followTheKeyboard) throws {
            let left = screen.keyboard
            screen.keyboard = window
            switch looks {
            case .followTheKeyboard:
                for each in [mainWindow, documentWindow] { try give(each, each === window ? .active : .inactive) }
            case .ofTheOneThatIsLeft:
                if let left, left !== window { try give(left, .inactive); try give(left, .active) }
            }
        }

        /// Gives a window a look, and lets its views hear of it. Asked of a view, and not of the window, UIKit changes nothing.
        private func give(_ window: UIWindow, _ look: UIUserInterfaceActiveAppearance) throws {
            window.traitOverrides.activeAppearance = look
            window.updateTraitsIfNeeded()
            let view = try #require(window.rootViewController?.view.subviews.first { $0 is MenuWindowView })
            try #require(view.traitCollection.activeAppearance == look, "precondition: the window's view has its look")
        }

        /// Whether `change` changes anything that the menus have read, which is what has them written again.
        func menusHear(_ change: () throws -> Void) rethrows -> Bool {
            let heard = OSAllocatedUnfairLock(initialState: false)
            withObservationTracking {
                _ = menuBar.front?.tabs
                _ = menuBar.front?.document
            } onChange: { heard.withLock { $0 = true } }
            try change()
            return heard.withLock { $0 }
        }

        /// Takes both windows down.
        func close() {
            for window in [mainWindow, documentWindow] {
                window.isHidden = true
                window.rootViewController = nil
            }
        }
    }

    @Test("With the main window in front the menus have its tabs, and with a document's in front they have its document and no tabs",
          arguments: SideBySide.Looks.allCases)
    func theOneInFront(looks: SideBySide.Looks) throws {
        let both = try SideBySide()
        #expect(both.menuBar.front === both.main, "the app's first window is in front until iPadOS names another")
        try both.bringForward(both.mainWindow, looks: looks)
        #expect(both.menuBar.front === both.main)
        #expect(both.menuBar.front?.tabs?.selected == .browse && both.menuBar.front?.document == nil)
        try both.bringForward(both.documentWindow, looks: looks)
        #expect(both.menuBar.front === both.document)
        #expect(both.menuBar.front?.tabs == nil, "the View menu's five items aren't dimmed over a document's window")
        #expect(both.menuBar.front?.document?.documentKey == "frus1961-63v05/d42")
        try both.bringForward(both.mainWindow, looks: looks)
        #expect(both.menuBar.front === both.main)
        both.close()
    }

    /// What iPadOS says of a window's state: it's active, no longer active, in the background, gone.
    nonisolated static let changes = [UIScene.didActivateNotification, UIScene.willDeactivateNotification,
                                      UIScene.didEnterBackgroundNotification, UIScene.didDisconnectNotification]

    /// In Full Screen Apps the keyboard came to the main window 0.3 s after a tool's window had gone to the background, and nothing said
    /// so (read in the simulator's log, iPadOS 27.2).
    @Test("The menus find the window that gets the keyboard last, after anything iPadOS says of a window", arguments: changes)
    func theKeyboardComesLast(change: Notification.Name) async throws {
        let both = try SideBySide()
        defer { both.close() }
        try both.bringForward(both.documentWindow)
        await both.menuBar.looks?.value
        NotificationCenter.default.post(name: change, object: nil)
        both.screen.keyboard = both.mainWindow
        #expect(both.menuBar.front === both.document, "precondition: the first look was before the keyboard moved")
        await both.menuBar.looks?.value
        #expect(both.menuBar.front === both.main)
    }

    @Test("A new change begins the looks again")
    func anotherChange() async throws {
        let both = try SideBySide()
        defer { both.close() }
        try both.bringForward(both.documentWindow)
        let first = try #require(both.menuBar.looks)
        NotificationCenter.default.post(name: UIScene.didEnterBackgroundNotification, object: nil)
        #expect(first.isCancelled)
        await first.value
        both.screen.keyboard = both.mainWindow
        await both.menuBar.looks?.value
        #expect(both.menuBar.front === both.main)
    }

    @Test("The app's only window on the screen is in front, wherever the keyboard is")
    func aloneOnTheScreen() throws {
        let both = try SideBySide()
        defer { both.close() }
        try both.bringForward(both.documentWindow)
        both.screen.windows = [both.mainWindow]
        NotificationCenter.default.post(name: UIScene.didEnterBackgroundNotification, object: nil)
        #expect(both.screen.keyboard === both.documentWindow && both.menuBar.front === both.main)
    }

    @Test("Each of an iPad's windows gives itself to the menus")
    func aWindowGivesItself() async throws {
        let both = try SideBySide()
        let window = UIWindow(windowScene: try #require(both.mainWindow.windowScene))
        window.rootViewController = UIHostingController(rootView: Color.clear.modifier(OffersMenus(menuBar: both.menuBar)))
        window.isHidden = false
        defer {
            window.isHidden = true
            window.rootViewController = nil
            both.close()
        }
        func isThere(_ view: UIView) -> Bool { view is MenuWindowView || view.subviews.contains(where: isThere) }
        for _ in 0..<250 where !isThere(window) { try await Task.sleep(for: .milliseconds(20)) }
        try #require(isThere(window), "precondition: the modifier's view is in the window")
        both.screen.keyboard = window
        both.menuBar.aWindowChanged()
        #expect(both.menuBar.front?.guide.view?.window === window)
    }

    @Test("A menu that is open takes the keyboard from its window, and still acts on it")
    func anOpenMenu() throws {
        let both = try SideBySide()
        try both.bringForward(both.documentWindow)
        try both.bringForward(nil)
        #expect(both.menuBar.front === both.document)
        both.close()
    }

    @Test("What changes in the window in front has the menus written again, and what changes in the one behind doesn't")
    func whatTheMenusHear() throws {
        let both = try SideBySide()
        try both.bringForward(both.documentWindow)
        #expect(!both.menusHear { both.main.tabs = SideBySide.tabs(on: .search) }, "the menus heard a window that isn't in front")
        #expect(both.menuBar.front?.tabs == nil)
        #expect(both.menusHear { both.document.document = SideBySide.actions(of: "frus1961-63v05/d43") })
        #expect(both.menusHear { both.document.document = nil }, "closing the document left the menus as they were")
        #expect(try both.menusHear { try both.bringForward(both.mainWindow) }, "another window came forward and the menus weren't told")
        #expect(both.menuBar.front?.tabs?.selected == .search, "the window behind lost what changed in it")
        both.close()
    }

    /// A focused value that comes once iPadOS has made the menus never reaches them. The Mac's half of the two shared menus is its own.
    @Test("No menu of an iPad's reads a focused value")
    func noFocusedValues() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        for (file, menu) in [("App/FRUSExplorerApp.swift", "struct DocumentMenuContent: View {"),
                             ("App/FRUSExplorerApp.swift", "struct HelpMenuContent: View {"),
                             ("App/FRUSExplorerApp.swift", "struct IOSFindMenuContent: View {"),
                             ("App/IPadMenuBar.swift", "struct TabMenuContent: View {")] {
            let source = try String(contentsOf: root.appending(path: "FRUSExplorer/\(file)"), encoding: .utf8)
            let start = try #require(source.range(of: menu), "no \(menu)")
            let body = String(try #require(WindowTargetingTests.balancedBlock(in: source, from: start.lowerBound)))
            let iPads = body.replacing(/#if os\(macOS\)[\s\S]*?(#else|#endif)/, with: "")
            #expect(!iPads.contains("@FocusedValue"), "\(menu) waits on a value that comes too late for it")
            #expect(iPads.contains("MenuBar.shared.front?."), "\(menu) doesn't ask which window is in front")
        }
    }
}

// MARK: - GuideWindowTests

/// Help ▸ FRUS Research Guide on an iPad: the guide over the window in front, whatever that window shows (row L196, the owner's
/// answer 1030). SwiftUI's own sheet waits while a window has another, and then opens by itself.
///
/// The guide is presented without its slide: a window of the test host's isn't the one in front, and nothing here waits for it.
///
/// Version history:
///   1.0 — 2026-12-30 (row L196): initial implementation
@Suite("The Help menu's guide opens over the window in front (row L196)", .serialized)
@MainActor
struct GuideWindowTests {

    /// A window of the test host's scene with an empty page, and the `GuideWindow` that stands for it.
    @MainActor
    private struct Host {
        let window: UIWindow
        let page: UIViewController
        let guideWindow = GuideWindow()
        let container: ModelContainer

        init() throws {
            let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
                                     "the test host has no window scene")
            window = UIWindow(windowScene: scene)
            page = UIViewController()
            window.rootViewController = page
            window.isHidden = false
            let view = UIView()
            page.view.addSubview(view)
            guideWindow.view = view
            container = try ModelContainer.makeTestContainer()
        }

        /// Chooses the menu's item.
        func chooseTheGuide() { guideWindow.openGuide(appState: AppState(), container: container) }

        /// Presents an empty sheet from `controller` and waits until it's up.
        func presentASheet(from controller: UIViewController) async -> UIViewController {
            let sheet = UIViewController()
            await withCheckedContinuation { up in controller.present(sheet, animated: false) { up.resume() } }
            return sheet
        }

        /// Takes everything over `controller` down, and waits.
        func dismissAll(over controller: UIViewController) async {
            await withCheckedContinuation { down in controller.dismiss(animated: false) { down.resume() } }
        }

        /// Takes the window down.
        func close() async {
            if page.presentedViewController != nil { await dismissAll(over: page) }
            window.isHidden = true
            window.rootViewController = nil
        }
    }

    @Test("It opens over the window's page, as a form sheet, once however often it's chosen")
    func opensOnce() async throws {
        let host = try Host()
        host.chooseTheGuide()
        let guide = try #require(host.page.presentedViewController, "nothing opened")
        #expect(guide.modalPresentationStyle == .formSheet)
        host.chooseTheGuide()
        #expect(host.page.presentedViewController === guide)
        #expect(guide.presentedViewController == nil, "a second guide opened over the first")
        await host.close()
    }

    @Test("It opens over a sheet, and over a sheet's own sheet, where SwiftUI's would wait for both to close")
    func opensOverSheets() async throws {
        let host = try Host()
        let sheet = await host.presentASheet(from: host.page)
        let second = await host.presentASheet(from: sheet)
        host.chooseTheGuide()
        #expect(second.presentedViewController?.modalPresentationStyle == .formSheet, "the guide isn't over what the reader sees")
        #expect(sheet.presentedViewController === second && host.page.presentedViewController === sheet, "a sheet the reader was in is gone")
        await host.close()
    }

    @Test("Once it's closed it opens again")
    func opensAgain() async throws {
        let host = try Host()
        host.chooseTheGuide()
        let first = try #require(host.page.presentedViewController)
        await host.dismissAll(over: host.page)
        #expect(host.page.presentedViewController == nil)
        host.chooseTheGuide()
        #expect(host.page.presentedViewController != nil && host.page.presentedViewController !== first)
        await host.close()
    }

    @Test("A window whose view isn't there yet opens nothing")
    func withoutAView() async throws {
        let host = try Host()
        host.guideWindow.view = nil
        host.chooseTheGuide()
        #expect(host.page.presentedViewController == nil)
        await host.close()
    }

    /// `WindowTargetingTests.onlyAMainWindowTakesWhatComesFromOutside` holds that every iPad window but the main one goes through
    /// `AuxWindowOriginModifier`, in one of its two forms, and the main one through `ContinuationHost`.
    @Test("Every iPad window gives the menu bar itself: the main one, and both forms of the others")
    func everyWindowOffersIt() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        for (file, type, times) in [("App/AppState.swift", "struct AuxWindowOriginModifier: ViewModifier {", 2),
                                    ("App/FRUSExplorerApp.swift", "private struct ContinuationHost: ViewModifier {", 1)] {
            let source = try String(contentsOf: root.appending(path: "FRUSExplorer/\(file)"), encoding: .utf8)
            let start = try #require(source.range(of: type), "no \(type)")
            let body = try #require(WindowTargetingTests.balancedBlock(in: source, from: start.lowerBound))
            #expect(body.components(separatedBy: "OffersMenus()").count - 1 == times, "\(type)")
        }
    }
}

#endif
