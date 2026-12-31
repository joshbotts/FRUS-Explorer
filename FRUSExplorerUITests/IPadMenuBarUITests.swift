// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import XCTest

/// An iPad's menu bar, worked from its keyboard and by a finger (row L196, #2418; the owner's answer 1030).
///
/// - **View**'s five tabs by ⌘1 to ⌘5. The View menu had none of them until then, and ⌘1 did nothing. With a tool's window in front
///   they do nothing, and they work again once it's closed.
/// - **Find ▸ Search**, ⌥⌘F: until then it opened the tab and left the cursor out of the field, so a reader with a keyboard had to
///   touch the screen before typing. Each test types with no touch between the key and the words, which fails where no field has the
///   keyboard.
/// - **Neither takes a note away.** A menu's key works under a sheet, where a tap can't reach what's beneath it, so a note being
///   written over a document must keep both.
/// - **Help ▸ FRUS Research Guide**, from the menu bar that a tap on the app's name in the status bar shows, over the screen the
///   reader is on.
///
/// `IPadMenuBarTests` and `GuideWindowTests` hold what no key can show: which window a request goes to, and the guide over a sheet.
///
/// Devices: an iPad Pro 13-inch (M5), in Windowed Apps, where the status bar has the app's name, on a fresh boot, which the first test
/// is about. That test and the one of a tool's window are run in Full Screen Apps too, where iPadOS tells the app of its windows in
/// another way (`Planning/UI-Test-Destinations-Runbook.md`, `IPadMenuBarUITests`). An iPhone has no menu bar, and skips.
///
/// Version history:
///   1.0 — 2026-12-30 (row L196): initial implementation
//
// Note: the XCUI APIs are main-actor isolated, so the class is `@MainActor` and overrides the ASYNC
// `setUp`/`tearDown` (see the note at the head of `UIObstructionTests`).
@MainActor
final class IPadMenuBarUITests: XCTestCase {

    private var app: XCUIApplication!

    /// Resolves tab destinations across every representation. Shared with every other suite.
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    /// The results' controls, for the test that opens one.
    private var screen: BulkActionsScreen { BulkActionsScreen(app: app) }

    override func setUp() async throws {
        continueAfterFailure = false
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, """
            The menu bar is an iPad's, and an iPhone would press these keys at nothing: run this on an iPad Pro 13-inch (M5).
            """)
        XCUIDevice.shared.orientation = .portrait
    }

    override func tearDown() async throws {
        UITestPresentation.dismissAnyPresentation(in: app)
        app?.terminate()
        app = nil
    }

    // MARK: - View

    /// The first of the suite, and so the first launch after a boot, where the simulator has a keyboard from the start, as a reader's
    /// iPad with one attached has. iPadOS makes the menus then, before the window has any tabs to give them, and the five items stayed
    /// dim and took their keys until the menus asked which window is in front (`MenuBar`).
    func testAKeyboardFromTheStartOpensEachTab() throws {
        launch(keyboardAttached: true)
        // Out of order, and Browse last, so that each press leaves another tab.
        for (key, tab) in [("3", TabDestination.research), ("2", .search), ("5", .settings), ("4", .collections), ("1", .browse)] {
            XCTAssertFalse(navigator.isSelected(tab), "\(tab.label) is open already, so ⌘\(key) would show nothing")
            XCTAssertTrue(press(key, .command) { self.navigator.isSelected(tab) }, "⌘\(key) didn't open \(tab.label).\n\(app.debugDescription)")
        }
    }

    /// A tool's window has no tabs. While it's in front the keys do nothing, and once it's closed they work in the main window again, and
    /// so does the guide in Help, which opens over the window in front. In the menus' first forms they stayed with the window that was
    /// gone: in Windowed Apps, and once that was mended, in Full Screen Apps.
    func testTheMenusComeBackAsAToolsWindowCloses() throws {
        launch(on: .browse)
        try AnalysisToolsMenu.open("Chronology", in: app, through: navigator)
        let done = app.navigationBars.buttons["Done"].firstMatch
        XCTAssertTrue(waitUntil(timeout: 40) { done.exists && done.isHittable }, "Chronology's window isn't in front.\n\(app.debugDescription)")
        app.typeKey("4", modifierFlags: .command)
        Thread.sleep(forTimeInterval: 2)
        XCTAssertTrue(done.exists && done.isHittable, "⌘4 took Chronology's window from the screen.\n\(app.debugDescription)")
        done.tap()
        XCTAssertTrue(waitUntil(timeout: 30) { !done.exists || !done.isHittable }, "Done didn't close Chronology's window.")
        XCTAssertTrue(waitUntil(timeout: 10) { self.navigator.isSelected(.browse) },
                      "⌘4 in Chronology's window changed the tab of the window behind it.\n\(app.debugDescription)")
        XCTAssertTrue(press("3", .command) { self.navigator.isSelected(.research) },
                      "⌘3 did nothing once Chronology's window was closed.\n\(app.debugDescription)")
        guard appsName.exists else { return print("[IPadMenuBarUITests] Full Screen Apps has no app's name to tap, so Help isn't tried there") }
        try XCTUnwrap(menuBarItem("Help"), "The menu bar has no Help.\n\(trees)").tap()
        try chooseTheGuide(over: "Research, once Chronology's window was closed")
    }

    // MARK: - Find

    func testFindSearchOpensTheTabReadyToType() throws {
        launchOnSearch()
        XCTAssertTrue(navigator.select(.settings).tapped, "Couldn't leave Search, so ⌥⌘F would have nothing to do.")
        let field = app.searchFields.firstMatch
        XCTAssertFalse(field.exists, "Settings has a search field, so the one below could be that.")
        // Not by the tab bar, which an iPad hides while the field is in use.
        XCTAssertTrue(press("f", [.command, .option]) { self.holdsTheKeyboard(field) },
                      "⌥⌘F didn't open Search with the cursor in its field.\n\(app.debugDescription)")
        app.typeText("quillwort")
        XCTAssertEqual(field.value as? String, "quillwort")
        keepScreenshot(named: "Search, after ⌥⌘F and nine letters")
    }

    func testFindSearchLeavesADocumentForItsResults() throws {
        launchOnSearch()
        screen.runTheSearch()
        let row = screen.rows.firstMatch
        openTheFirstResult()
        XCTAssertTrue(waitUntil { !row.isHittable }, "The results are still on the screen, so nothing is over them.")

        let field = app.searchFields.firstMatch
        XCTAssertTrue(press("f", [.command, .option]) { row.exists && row.isHittable },
                      "⌥⌘F didn't go back to the results.\n\(app.debugDescription)")
        XCTAssertTrue(waitUntil { self.holdsTheKeyboard(field) }, "⌥⌘F went back to the results and left the cursor out of the field.")
        // After what the field holds, so that a reader can go on with the words they had.
        app.typeText("s")
        XCTAssertEqual(field.value as? String, "\(BulkActionsScreen.query)s")
        keepScreenshot(named: "The results, after ⌥⌘F over a document")
    }

    // MARK: - Under a sheet

    func testANoteBeingWrittenStaysUnderTheKeys() throws {
        launchOnSearch()
        screen.runTheSearch()
        openTheFirstResult()
        // Dim in the menus until the document came, which is after iPadOS first made them.
        let editor = app.navigationBars["New Research Note"].firstMatch
        XCTAssertTrue(press("n", [.command, .shift]) { editor.exists }, "⌘⇧N opened no note over the document.\n\(app.debugDescription)")
        let named = app.textViews["Research note body"].firstMatch
        let body = named.waitForExistence(timeout: 10) ? named : app.textViews.firstMatch
        body.tap()
        body.typeText("Half a thought")

        app.typeKey("f", modifierFlags: [.command, .option])
        app.typeKey("1", modifierFlags: .command)
        // For longer than Search goes on asking for its cursor, which is two seconds.
        Thread.sleep(forTimeInterval: 4)
        // A plain letter by the same keyboard, which shows that the two keys before it had come to the app.
        app.typeKey("z", modifierFlags: [])
        keepScreenshot(named: "A note, after ⌥⌘F and ⌘1")
        XCTAssertTrue(editor.exists, "The document went from under the note, and the note with it.\n\(app.debugDescription)")
        XCTAssertTrue(waitUntil(timeout: 5) { (body.value as? String ?? "").contains("Half a thoughtz") },
                      "The note lost its words, or the keys never came to the app: \(body.value ?? "nothing")")

        editor.buttons["Discard"].firstMatch.tap()
        let discard = app.buttons["Discard Changes"].firstMatch
        XCTAssertTrue(discard.waitForExistence(timeout: 10), "Discard asked nothing.")
        discard.tap()
        XCTAssertTrue(editor.waitForNonExistence(timeout: 20), "The note didn't close.")
        XCTAssertTrue(navigator.isSelected(.search) && app.webViews.firstMatch.exists,
                      "The note closed onto another screen than the document it was about.\n\(app.debugDescription)")
    }

    // MARK: - Help

    func testHelpOpensTheGuideOverTheScreen() throws {
        launch(on: .settings)
        let help = try XCTUnwrap(menuBarItem("Help"), "The menu bar has no Help.\n\(trees)")
        help.tap()
        for item in ["FRUS Explorer Quick Start", "FRUS Explorer User Manual", "Privacy Policy", "FRUS Explorer Support"] {
            XCTAssertNotNil(menuItem(item), "Help has no \(item).\n\(trees)")
        }
        keepScreenshot(named: "The Help menu")
        try chooseTheGuide(over: "Settings")
        XCTAssertTrue(navigator.isSelected(.settings), "The guide closed onto another screen than the one it opened over.")
    }

    /// Chooses the guide in the Help menu, which is open, and closes it again.
    private func chooseTheGuide(over screen: String) throws {
        try XCTUnwrap(menuItem("FRUS Research Guide"), "Help has no FRUS Research Guide.").tap()
        let guide = app.navigationBars["Research Guide"].firstMatch
        XCTAssertTrue(guide.waitForExistence(timeout: 20), "The guide didn't open over \(screen).\n\(app.debugDescription)")
        keepScreenshot(named: "The guide over \(screen)")
        guide.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(guide.waitForNonExistence(timeout: 10), "Close didn't close the guide.")
    }

    // MARK: - Helpers

    /// Launches with nothing seeded, and goes to `tab`. An iPad's window comes back on the tab it was left on, by the test before this
    /// one as well, whatever the launch asks for.
    ///
    /// - Parameters:
    ///   - tab: The tab to go to.
    ///   - keyboardAttached: Whether the simulator has a keyboard already, as it does in the first launch after a boot.
    private func launch(on tab: TabDestination = .browse, keyboardAttached: Bool = false) {
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchArguments = UITestLaunch.arguments(startingOn: tab)
        app.launch()
        if !waitUntil(timeout: 5, { self.navigator.isSelected(tab) }) { navigator.select(tab, resolveTimeout: BulkActionsScreen.patience) }
        XCTAssertTrue(navigator.isSelected(tab), "The app isn't on \(tab.label).\n\(app.debugDescription)")
        if !keyboardAttached { bringAKeyboard() }
    }

    /// Launches on Search, with thirty documents to find.
    private func launchOnSearch() {
        app = BulkActionsScreen.launch()
        ChronologyRangeFixture.closeTheIndexingGuideIfItOpens(in: app)
        // On the tab that the test before this one left, whatever the launch asked for.
        if !navigator.isSelected(.search) { navigator.select(.search, resolveTimeout: BulkActionsScreen.patience) }
        XCTAssertTrue(waitUntil { self.navigator.isSelected(.search) }, "The app isn't on Search.\n\(app.debugDescription)")
        bringAKeyboard()
    }

    /// Opens the search's first result and waits for its words. A web view is in the tree before a page is in it, and until the
    /// document is there the Document menu has nothing to act on.
    private func openTheFirstResult() {
        screen.rows.firstMatch.tap()
        XCTAssertTrue(app.webViews.staticTexts.firstMatch.waitForExistence(timeout: BulkActionsScreen.patience), "The result didn't open.")
    }

    /// Presses a key that no menu has, as the app opens, so that iPadOS makes the app's menus then. It does so for a reader whose
    /// keyboard is attached all along; XCTest plugs one in for each press and unplugs it a quarter of a second later.
    private func bringAKeyboard() {
        app.typeKey("9", modifierFlags: .command)
        Thread.sleep(forTimeInterval: 2)
    }

    /// Presses a key until `done`, three times at most, six seconds apart, and says in the log which press did it.
    ///
    /// A busy app can miss XCTest's keyboard, and then the press stays with the system (read in the simulator's log, iPadOS 27.2:
    /// `KCMD: match in` SpringBoard). None of the keys pressed here undoes what it did.
    private func press(_ key: String, _ flags: XCUIElement.KeyModifierFlags, until done: () -> Bool) -> Bool {
        for count in 1...3 {
            app.typeKey(key, modifierFlags: flags)
            if waitUntil(timeout: 6, done) {
                print("[IPadMenuBarUITests] \(key), press \(count)")
                return true
            }
        }
        return false
    }

    /// Whether `field` has the keyboard.
    private func holdsTheKeyboard(_ field: XCUIElement) -> Bool {
        field.exists && (field.value(forKey: "hasKeyboardFocus") as? Bool) == true
    }

    /// Shows the menu bar and finds one of its menus.
    ///
    /// In Windowed Apps the status bar has the app's name beside the date, and a tap on it draws the menu bar in its place. A swipe
    /// down from the top edge didn't, in the simulator (iPadOS 27.0). Where the name isn't in the tree, the tap goes where it was
    /// drawn then.
    private func menuBarItem(_ name: String) -> XCUIElement? {
        let system = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for _ in 0..<3 {
            if appsName.exists {
                appsName.tap()
            } else {
                system.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 225, dy: 16)).tap()
            }
            if let found = menuElement(name, timeout: 4) { return found }
        }
        return nil
    }

    /// The app's name in the status bar, which Windowed Apps has and Full Screen Apps doesn't.
    private var appsName: XCUIElement {
        XCUIApplication(bundleIdentifier: "com.apple.springboard").statusBars.descendants(matching: .any)
            .matching(NSPredicate(format: "label == 'FRUS Explorer'")).firstMatch
    }

    /// The app's tree and the system's, for a menu that isn't found: either can be the one that draws it.
    private var trees: String {
        "\(app.debugDescription)\n\(XCUIApplication(bundleIdentifier: "com.apple.springboard").debugDescription)"
    }

    /// An item of the menu that is open.
    private func menuItem(_ name: String) -> XCUIElement? { menuElement(name, timeout: 5) }

    /// A menu or an item by its name, in the app or in the system's own process, which one of them draws.
    private func menuElement(_ name: String, timeout: TimeInterval) -> XCUIElement? {
        let named = NSPredicate(format: "label == %@", name)
        let system = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let queries = [app.menuBarItems, app.menuItems, system.menuBarItems, system.menuItems, app.buttons, system.buttons]
            .map { $0.matching(named) }
        var found: XCUIElement?
        _ = waitUntil(timeout: timeout) {
            found = queries.lazy.map(\.firstMatch).first { $0.exists && $0.isHittable }
            return found != nil
        }
        return found
    }

    /// Polls `condition` every quarter second for up to `timeout` seconds.
    private func waitUntil(timeout: TimeInterval = 20, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        repeat {
            if condition() { return true }
            Thread.sleep(forTimeInterval: 0.25)
        } while Date() < deadline
        return false
    }

    /// Keeps a screenshot in the result bundle, to be looked at by eye.
    private func keepScreenshot(named name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
