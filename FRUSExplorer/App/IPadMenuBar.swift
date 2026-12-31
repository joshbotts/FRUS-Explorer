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

// What the menu bar of an iPad acts on (row L196, #2418; the owner's answer 1030): the window in front, with its five tabs for the View
// and Find menus, its document for Document and Find, and the window itself, for the guide that the Help menu opens. A menu belongs to
// no window, so each window keeps what it has (`OffersMenus`), and the menus read what the one in front has (`MenuBar`).

// MARK: - The window in front

/// One of an iPad's windows, as the menu bar knows it: what the menus can act on while it's in front.
///
/// Version history:
///   1.0 — 2026-12-31 (row L196, #2418): initial implementation
@MainActor
@Observable
final class MenuWindow {

    /// The window's tabs; `nil` in a document's window and a tool's, which have none.
    var tabs: WindowTabs?

    /// What can be done with the document on the screen; `nil` where there's none.
    var document: DocumentCommandActions?

    /// The window itself, which the Help menu opens the guide over.
    @ObservationIgnored let guide = GuideWindow()
}

/// Which of an iPad's windows the menus act on: the one in front.
///
/// The Mac's menus read a focused value. An iPad's can't: with a keyboard attached, iPadOS has the app write its menus as it opens,
/// before a window has anything to give them, and SwiftUI doesn't write them again when a focused value changes. An item that was dim
/// then stayed dim, and took its key and did nothing (read in the app's own log, iPadOS 27.2). A change here has them written again.
///
/// Version history:
///   1.0 — 2026-12-31 (row L196, #2418): initial implementation
@MainActor
@Observable
final class MenuBar {

    /// The app's.
    static let shared = MenuBar { (UIApplication.shared as any KnowsTheKeyWindow).keyWindow }

    /// The window in front, or the last one that was: a menu that is open can take the keyboard from its window, and still acts on it.
    private(set) var front: MenuWindow?

    /// The app's windows.
    @ObservationIgnored private let windows = NSHashTable<MenuWindow>.weakObjects()

    /// Answers which of the app's windows has the keyboard now, or `nil` where none has.
    @ObservationIgnored private let withTheKeyboard: @MainActor () -> UIWindow?

    /// Answers whether a window is active, as each one on the screen is, alone or beside others.
    @ObservationIgnored private let isActive: @MainActor (UIWindow) -> Bool

    /// - Parameters:
    ///   - withTheKeyboard: Answers which of the app's windows has the keyboard now, or `nil` where none has.
    ///   - isActive: Answers whether a window is active, as each one on the screen is.
    init(withTheKeyboard: @escaping @MainActor () -> UIWindow?,
         isActive: @escaping @MainActor (UIWindow) -> Bool = { $0.windowScene?.activationState == .foregroundActive }) {
        self.withTheKeyboard = withTheKeyboard
        self.isActive = isActive
    }

    /// Lets the menus act on `window` while it's in front. The app's first is, until iPadOS names another.
    func add(_ window: MenuWindow) {
        windows.add(window)
        if front == nil { front = window }
        look()
    }

    /// Has the menus act on the window that has the keyboard now. Where that's none, they stay with the one they have.
    func look() {
        guard let key = withTheKeyboard() else { return }
        let all = windows.allObjects
        // Or on the one it stands over, where it's a window of its own, as an alert's can be.
        act(on: all.first { $0.guide.view?.window === key } ?? all.first { $0.guide.view?.window?.windowScene === key.windowScene })
    }

    /// Has the menus act on a window that has become active, where it's alone on the screen: it's in front then, though the keyboard is
    /// still on its way to it. Beside others, the keyboard says.
    func aWindowBecameActive() {
        let active = windows.allObjects.filter { $0.guide.view?.window.map(isActive) == true }
        if active.count == 1 { act(on: active[0]) } else { look() }
    }

    /// Has the menus act on `window`, and has them written again if it's another than before.
    private func act(on window: MenuWindow?) {
        if let window, window !== front { front = window }
    }
}

/// Which window has the keyboard, of all the app's: `UIApplication.keyWindow`. UIKit deprecates it because it answers for every scene at
/// once, which is what the menus ask, and has nothing in its place: each scene has a key window of its own, in front or not. Asked for
/// through a protocol it's the same property, checked by the compiler, and no warning.
@MainActor
private protocol KnowsTheKeyWindow {
    var keyWindow: UIWindow? { get }
}

extension UIApplication: KnowsTheKeyWindow {}

// MARK: - The tabs

/// A window's tabs, which `MainTabView` publishes. A document's window and a tool's have no tabs and publish none, which dims the
/// View menu's five items while one of them is in front.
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
    private var tabs: WindowTabs? { MenuBar.shared.front?.tabs }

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
final class GuideWindow {

    /// A view in the window, or `nil` until SwiftUI has built it (`MenuWindowReader`).
    weak var view: UIView?

    /// The window's identity, which the guide's own links address (`SeriesScopeBar`).
    var scene: SceneID?

    /// The guide, while it's open.
    private weak var guide: UIViewController?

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

// MARK: - Each window

/// Has the menu bar act on this window while it's in front. Each of an iPad's windows has it, through `ContinuationHost` and
/// `AuxWindowOriginModifier`.
struct OffersMenus: ViewModifier {

    /// The menus that act on it. A test gives its own.
    var menuBar = MenuBar.shared

    /// The window's identity.
    @Environment(\.sceneID) private var sceneID

    /// What this window has. It keeps its own, so that what changes in a window behind never reaches the menus.
    @State private var window = MenuWindow()

    /// This window's tabs, as `MainTabView` publishes them.
    @FocusedValue(\.windowTabs) private var tabs

    /// The actions of the document on the screen, as `DocumentView` publishes them.
    @FocusedValue(\.documentCommands) private var document

    func body(content: Content) -> some View {
        content
            .background(MenuWindowReader(window: window, scene: sceneID, menuBar: menuBar))
            .onReceive(NotificationCenter.default.publisher(for: UIScene.didActivateNotification)) { _ in
                // A turn later, when the window that was left isn't active any more.
                Task { menuBar.aWindowBecameActive() }
            }
            .onChange(of: tabs, initial: true) { _, now in window.tabs = now }
            .onChange(of: document, initial: true) { _, now in window.document = now }
    }
}

/// Puts a view in the window, which has the menus look when another window can have come to the front, and gives the guide a place to
/// open from.
private struct MenuWindowReader: UIViewRepresentable {

    /// What the window has. Its guide is a plain object that no view observes, so writing to it here redraws nothing.
    let window: MenuWindow

    /// The window's identity now.
    let scene: SceneID?

    /// The menus to tell.
    let menuBar: MenuBar

    func makeUIView(context: Context) -> MenuWindowView {
        let view = MenuWindowView { [menuBar] in menuBar.look() }
        window.guide.view = view
        window.guide.scene = scene
        menuBar.add(window)
        return view
    }

    func updateUIView(_ uiView: MenuWindowView, context: Context) {
        window.guide.view = uiView
        window.guide.scene = scene
    }
}

/// A view that draws nothing and takes no touches, and says when another window can have come to the front: as its own window's look
/// changes between active and inactive, and as it's put in a window.
///
/// The look says that a window is no longer in front (UIKit's page on `activeAppearance`), so it says when to ask, and not which window
/// to name: it's the one that was left whose look changes. In the background it turns active again half a second later, and a menu that
/// took it at its word went with the wrong window (read in the app's own log, iPadOS 27.2). A window that the reader comes back to by
/// the app switcher can change no look at all, so `OffersMenus` hears of that by itself.
final class MenuWindowView: UIView {

    /// Called where the keyboard can have gone to another window.
    private let look: @MainActor () -> Void

    /// - Parameter look: Called where the keyboard can have gone to another window.
    init(look: @escaping @MainActor () -> Void) {
        self.look = look
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        registerForTraitChanges([UITraitActiveAppearance.self]) { (view: MenuWindowView, _: UITraitCollection) in view.look() }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { nil }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        look()
    }
}

// MARK: - Focused values

/// Focused-value key for `WindowTabs` (see `FocusedValues.windowTabs`).
private struct WindowTabsKey: FocusedValueKey {
    /// The published value type.
    typealias Value = WindowTabs
}

extension FocusedValues {

    /// The tabs of the window in front, which `OffersMenus` hands to the menus.
    var windowTabs: WindowTabs? {
        get { self[WindowTabsKey.self] }
        set { self[WindowTabsKey.self] = newValue }
    }
}

#endif
