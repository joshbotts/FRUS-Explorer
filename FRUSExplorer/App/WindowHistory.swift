// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
#if os(macOS)
import AppKit
#endif

// MARK: - WindowPages

/// The pages that Back has left in a window, for Forward to go on to (row L196, #2423).
///
/// A window's path holds the pages it has opened, and the toolbar's ‹ drops the last of them. Nothing kept what it dropped, so
/// there was no way forward. The ‹ is the system's, and tells nobody, so this follows the path instead, whatever changes it: the
/// ‹, the menu's Back, a link, a document sent from another window.
/// - A path that is the start of the one before is a step back, or several. What it dropped is ahead, the nearest first.
/// - A path that goes on with the pages ahead is a step forward, and they are ahead no longer.
/// - Any other change is a page that the reader opened, and nothing is ahead of it.
///
/// Version history:
///   1.0 — 2026-12-30 (row L196): initial implementation
struct WindowPages<Page: Equatable>: Equatable {

    /// The pages ahead, the next one first.
    private(set) var ahead: [Page] = []

    /// The path as it was when last followed.
    private var path: [Page] = []

    /// Reads what a change of the window's path was. The window calls it at each change; a change that ``goBack(on:)`` or
    /// ``goForward(on:)`` made is known already, and counts once.
    ///
    /// - Parameter path: The path now.
    mutating func follow(_ path: [Page]) {
        guard path != self.path else { return }
        if path.count < self.path.count, self.path.starts(with: path) {
            ahead = self.path[path.count...] + ahead
        } else if path.count > self.path.count, path.starts(with: self.path),
                  ahead.starts(with: path[self.path.count...]) {
            ahead.removeFirst(path.count - self.path.count)
        } else {
            ahead = []
        }
        self.path = path
    }

    /// Takes a step back on `path`, if there is one to take.
    mutating func goBack(on path: inout [Page]) {
        follow(path)
        guard path.popLast() != nil else { return }
        follow(path)
    }

    /// Takes a step forward on `path`, if there is one to take. Both lists move here and not at the window's next update, since
    /// two presses can come before it.
    mutating func goForward(on path: inout [Page]) {
        follow(path)
        guard let next = ahead.first else { return }
        path.append(next)
        follow(path)
    }

    /// Lets go of what is ahead, for a change that is no step back: another choice in a sidebar, which empties the path, or a
    /// page that was closed because the reader was done with it.
    ///
    /// - Parameter path: The path as that change leaves it.
    mutating func startOver(at path: [Page] = []) {
        ahead = []
        self.path = path
    }
}

// MARK: - WindowHistoryCommands

/// What the Document menu's Back and Forward do in the window in front (row L196, #2423), which publishes it with
/// `.focusedSceneValue(\.windowHistory, …)`. A window that has nothing of the kind publishes none, and both items are dimmed.
///
/// Equal when the menu would draw the same for the same pages, as the other menus' values are (`DocumentCommandActions`): so a
/// step reads the window's state when it is taken, and never what the state was when the value was made.
///
/// Version history:
///   1.0 — 2026-12-30 (row L196): initial implementation
struct WindowHistoryCommands: Equatable {

    /// Whose pages these are, so that one window's or one graph's steps are never taken for another's.
    let owner: AnyHashable

    /// Whether a page was open before this one.
    let canGoBack: Bool

    /// Whether Back has left a page to go on to.
    let canGoForward: Bool

    /// Returns to the page that was open before.
    let goBack: @MainActor () -> Void

    /// Goes on to the page that Back left.
    let goForward: @MainActor () -> Void

    /// Makes the two steps of a window, or of a graph in it.
    ///
    /// - Parameters:
    ///   - owner: Whose pages they are.
    ///   - canGoBack: Whether there is a step back to take.
    ///   - goBack: The step back.
    ///   - canGoForward: Whether there is a step forward to take. A page that keeps no way forward leaves out both.
    ///   - goForward: The step forward.
    init(of owner: some Hashable, canGoBack: Bool, goBack: @escaping @MainActor () -> Void,
         canGoForward: Bool = false, goForward: @escaping @MainActor () -> Void = {}) {
        self.owner = AnyHashable(owner)
        self.canGoBack = canGoBack
        self.canGoForward = canGoForward
        self.goBack = goBack
        self.goForward = goForward
    }

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.owner == rhs.owner && lhs.canGoBack == rhs.canGoBack && lhs.canGoForward == rhs.canGoForward
    }
}

/// Focused-value key for `WindowHistoryCommands` (see `FocusedValues.windowHistory`).
private struct WindowHistoryKey: FocusedValueKey {
    /// The published value type.
    typealias Value = WindowHistoryCommands
}

extension FocusedValues {

    /// The steps back and forward of the window in front, read by `BackAndForwardMenuItems`.
    var windowHistory: WindowHistoryCommands? {
        get { self[WindowHistoryKey.self] }
        set { self[WindowHistoryKey.self] = newValue }
    }
}

#if os(macOS)

// MARK: - BackAndForwardMenuItems

/// The Document menu's Back (⌘[) and Forward (⌘]), on the Mac (row L196, #2423; the owner's answer 1029). An iPad's window has
/// its own ⌘[ from the system.
///
/// ⌘[ and ⌘] are the keys the Mac's own apps use for the two, and a `NavigationStack` gives neither (measured on macOS 27.3).
/// *Previous Document* and *Next Document*, under them, are the pages beside this one in the volume.
struct BackAndForwardMenuItems: View {

    /// The steps of the window in front; `nil` dims both items.
    @FocusedValue(\.windowHistory) private var history

    var body: some View {
        Button(String(localized: "menu.document.back", defaultValue: "Back")) { take(history?.goBack) }
            .keyboardShortcut("[", modifiers: .command)
            .disabled(history?.canGoBack != true)
        Button(String(localized: "menu.document.forward", defaultValue: "Forward")) { take(history?.goForward) }
            .keyboardShortcut("]", modifiers: .command)
            .disabled(history?.canGoForward != true)
    }

    /// Takes a step, but not under a sheet, which is about the page beneath it.
    private func take(_ step: (@MainActor () -> Void)?) {
        guard NSApp.keyWindow?.sheetParent == nil else { return }
        step?()
    }
}

#endif
