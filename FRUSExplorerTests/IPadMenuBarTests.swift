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
import Testing
import UIKit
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
    /// Each has its menus made again as well, or a key that was dim as they were first made does nothing.
    @Test("Every iPad window gives the Help menu itself, and has its menus made again: the main one, and both forms of the others")
    func everyWindowOffersIt() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        for (file, type, times) in [("App/AppState.swift", "struct AuxWindowOriginModifier: ViewModifier {", 2),
                                    ("App/FRUSExplorerApp.swift", "private struct ContinuationHost: ViewModifier {", 1)] {
            let source = try String(contentsOf: root.appending(path: "FRUSExplorer/\(file)"), encoding: .utf8)
            let start = try #require(source.range(of: type), "no \(type)")
            let body = try #require(WindowTargetingTests.balancedBlock(in: source, from: start.lowerBound))
            for modifier in ["OffersResearchGuide()", "RemakesMenus()"] {
                #expect(body.components(separatedBy: modifier).count - 1 == times, "\(modifier) in \(type)")
            }
        }
    }
}

#endif
