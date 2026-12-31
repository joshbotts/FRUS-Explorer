// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

#if os(iOS)

import SwiftUI
import SwiftData
import UIKit

// What the menu bar of an iPad acts on in the window in front (row L196, #2418; the owner's answer 1030): the window's five tabs,
// for the View and Find menus, and the window itself, for the guide that the Help menu opens. A menu belongs to no window, so each
// window publishes its own with `.focusedSceneValue(…)`, as a document publishes its actions.

// MARK: - The tabs

/// The tabs of the window in front, which `MainTabView` publishes. A document's window and a tool's have no tabs and publish
/// none, which dims the View menu's five items there.
///
/// Version history:
///   1.0 — 2026-12-30 (row L196, #2418): initial implementation
struct WindowTabs: Equatable {

    /// The window, for a request that goes to its Search tab.
    let scene: SceneID

    /// The tab on the screen, which the View menu gives a checkmark.
    let selected: AppTab

    /// Brings a tab forward in this window.
    let choose: @MainActor (AppTab) -> Void

    static func == (lhs: Self, rhs: Self) -> Bool { lhs.scene == rhs.scene && lhs.selected == rhs.selected }
}

/// The View menu's five tabs, in the tab bar's order, each with the key of its place, ⌘1 to ⌘5, and a checkmark on the one the
/// reader is in: the menu that Apple suggests for an app's tabs.
///
/// Version history:
///   1.0 — 2026-12-30 (row L196, #2418): initial implementation
struct TabMenuContent: View {

    /// The tabs of the window in front; `nil` dims all five.
    @FocusedValue(\.windowTabs) private var tabs

    var body: some View {
        ForEach(Array(AppTab.allCases.enumerated()), id: \.element) { place, tab in
            Toggle(tab.title, isOn: Binding(get: { tabs?.selected == tab }, set: { _ in tabs?.choose(tab) }))
                .keyboardShortcut(KeyEquivalent(Character("\(place + 1)")), modifiers: .command)
                .disabled(tabs == nil)
        }
    }
}

// MARK: - The guide

/// A window that the Help menu can open the FRUS Research Guide over.
///
/// The guide is presented here from the screen on top, a sheet or a popover included. SwiftUI's own sheet waits while the window
/// has another, and would open by itself once the reader had closed that one.
///
/// Version history:
///   1.0 — 2026-12-30 (row L196, the owner's answer 1030): initial implementation
@MainActor
final class GuideWindow: Equatable {

    /// A view in the window, or `nil` until SwiftUI has built it (`GuideWindowReader`).
    weak var view: UIView?

    /// The window's identity, which the guide's own links address (`SeriesScopeBar`).
    var scene: SceneID?

    /// The guide, while it's open.
    private weak var guide: UIViewController?

    nonisolated static func == (lhs: GuideWindow, rhs: GuideWindow) -> Bool { lhs === rhs }

    /// Opens the guide over whatever the window shows. Asked again while it's open, it does nothing.
    ///
    /// - Parameters:
    ///   - appState: The app's state, which the guide's pages read.
    ///   - container: The reader's data, which the guide's charts read.
    func openGuide(appState: AppState, container: ModelContainer) {
        guard guide?.presentingViewController == nil, var top = view?.window?.rootViewController else { return }
        while let over = top.presentedViewController, !over.isBeingDismissed { top = over }
        let guide = UIHostingController(rootView: ResearchGuideView()
            .environment(appState)
            .environment(\.sceneID, scene)
            .modelContainer(container))
        // The size the guide has where the app presents it elsewhere.
        guide.modalPresentationStyle = .formSheet
        top.present(guide, animated: true)
        self.guide = guide
    }
}

/// Lets the Help menu open the guide over this window. Each of an iPad's windows has it, through `ContinuationHost` and
/// `AuxWindowOriginModifier`.
struct OffersResearchGuide: ViewModifier {

    /// The window's identity.
    @Environment(\.sceneID) private var sceneID

    /// This window.
    @State private var window = GuideWindow()

    func body(content: Content) -> some View {
        content
            .background(GuideWindowReader(window: window, scene: sceneID))
            .focusedSceneValue(\.guideWindow, window as GuideWindow?)
    }
}

/// Gives a `GuideWindow` a view in the window it stands for. It draws nothing and takes no touches.
private struct GuideWindowReader: UIViewRepresentable {

    /// The window to tell. A plain object that no view observes, so writing to it here redraws nothing.
    let window: GuideWindow

    /// The window's identity now.
    let scene: SceneID?

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.isUserInteractionEnabled = false
        window.view = view
        window.scene = scene
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        window.view = uiView
        window.scene = scene
    }
}

// MARK: - The menus, made again

/// Has iPadOS make its menus again when what they can act on in this window changes.
///
/// iPadOS answers a key from the menus as they were last made. With a keyboard attached that's as the app opens, before any document
/// is on the screen, so *Add Note…* is dim in them. SwiftUI doesn't ask for them again as a focused value changes, and an item that
/// was dim takes its key and does nothing. Each of an iPad's windows has this, as it has `OffersResearchGuide`.
struct RemakesMenus: ViewModifier {

    /// What the Document and Find menus act on.
    @FocusedValue(\.documentCommands) private var document
    /// What the View and Find menus act on.
    @FocusedValue(\.windowTabs) private var tabs
    /// What the Help menu acts on.
    @FocusedValue(\.guideWindow) private var guide

    func body(content: Content) -> some View {
        content
            .onChange(of: document) { UIMenuSystem.main.setNeedsRebuild() }
            .onChange(of: tabs) { UIMenuSystem.main.setNeedsRebuild() }
            .onChange(of: guide) { UIMenuSystem.main.setNeedsRebuild() }
    }
}

// MARK: - Focused values

/// Focused-value key for `WindowTabs` (see `FocusedValues.windowTabs`).
private struct WindowTabsKey: FocusedValueKey {
    /// The published value type.
    typealias Value = WindowTabs
}

/// Focused-value key for `GuideWindow` (see `FocusedValues.guideWindow`).
private struct GuideWindowKey: FocusedValueKey {
    /// The published value type.
    typealias Value = GuideWindow
}

extension FocusedValues {

    /// The tabs of the window in front, read by `TabMenuContent` and `IOSFindMenuContent`.
    var windowTabs: WindowTabs? {
        get { self[WindowTabsKey.self] }
        set { self[WindowTabsKey.self] = newValue }
    }

    /// The window in front, for the guide, read by `HelpMenuContent`.
    var guideWindow: GuideWindow? {
        get { self[GuideWindowKey.self] }
        set { self[GuideWindowKey.self] = newValue }
    }
}

#endif
