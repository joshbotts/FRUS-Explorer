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
/// - **View**'s five tabs by ⌘1 to ⌘5. The View menu had none of them until then, and ⌘1 did nothing.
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
/// Devices: an iPad Pro 13-inch (M5), in Windowed Apps, where the status bar has the app's name
/// (`Planning/UI-Test-Destinations-Runbook.md`, `IPadMenuBarUITests`). An iPhone has no menu bar, and skips.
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

    func testEachTabOpensByTheKeyOfItsPlace() throws {
        launch()
        bringAKeyboard()
        // Out of order, and Browse last, so that each press leaves another tab.
        for (key, tab) in [("3", TabDestination.research), ("2", .search), ("5", .settings), ("4", .collections), ("1", .browse)] {
            XCTAssertFalse(navigator.isSelected(tab), "\(tab.label) is open already, so ⌘\(key) would show nothing")
            app.typeKey(key, modifierFlags: .command)
            XCTAssertTrue(waitUntil { self.navigator.isSelected(tab) }, "⌘\(key) didn't open \(tab.label).\n\(app.debugDescription)")
        }
    }

    // MARK: - Find

    func testFindSearchOpensTheTabReadyToType() throws {
        app = BulkActionsScreen.launch()
        ChronologyRangeFixture.closeTheIndexingGuideIfItOpens(in: app)
        XCTAssertTrue(navigator.select(.settings).tapped, "Couldn't leave Search, so ⌥⌘F would have nothing to do.")
        bringAKeyboard()
        app.typeKey("f", modifierFlags: [.command, .option])
        XCTAssertTrue(waitUntil { self.navigator.isSelected(.search) }, "⌥⌘F didn't open Search.\n\(app.debugDescription)")
        let field = app.searchFields.firstMatch
        XCTAssertTrue(waitUntil { self.holdsTheKeyboard(field) }, "⌥⌘F opened Search and left the cursor out of its field.")
        app.typeText("quillwort")
        XCTAssertEqual(field.value as? String, "quillwort")
        keepScreenshot(named: "Search, after ⌥⌘F and nine letters")
    }

    func testFindSearchLeavesADocumentForItsResults() throws {
        app = BulkActionsScreen.launch()
        ChronologyRangeFixture.closeTheIndexingGuideIfItOpens(in: app)
        screen.runTheSearch()
        let row = screen.rows.firstMatch
        openTheFirstResult()
        XCTAssertTrue(waitUntil { !row.isHittable }, "The results are still on the screen, so nothing is over them.")

        bringAKeyboard()
        app.typeKey("f", modifierFlags: [.command, .option])
        let field = app.searchFields.firstMatch
        XCTAssertTrue(waitUntil { row.exists && row.isHittable }, "⌥⌘F didn't go back to the results.\n\(app.debugDescription)")
        XCTAssertTrue(waitUntil { self.holdsTheKeyboard(field) }, "⌥⌘F went back to the results and left the cursor out of the field.")
        // After what the field holds, so that a reader can go on with the words they had.
        app.typeText("s")
        XCTAssertEqual(field.value as? String, "\(BulkActionsScreen.query)s")
        keepScreenshot(named: "The results, after ⌥⌘F over a document")
    }

    // MARK: - Under a sheet

    func testANoteBeingWrittenStaysUnderTheKeys() throws {
        app = BulkActionsScreen.launch()
        ChronologyRangeFixture.closeTheIndexingGuideIfItOpens(in: app)
        screen.runTheSearch()
        openTheFirstResult()
        bringAKeyboard()
        app.typeKey("n", modifierFlags: [.command, .shift])
        let editor = app.navigationBars["New Research Note"].firstMatch
        XCTAssertTrue(editor.waitForExistence(timeout: 20), "⌘⇧N opened no note over the document.\n\(app.debugDescription)")
        let named = app.textViews["Research note body"].firstMatch
        let body = named.waitForExistence(timeout: 10) ? named : app.textViews.firstMatch
        body.tap()
        body.typeText("Half a thought")

        app.typeKey("f", modifierFlags: [.command, .option])
        app.typeKey("1", modifierFlags: .command)
        // For longer than Search goes on asking for its cursor, which is two seconds.
        Thread.sleep(forTimeInterval: 4)
        keepScreenshot(named: "A note, after ⌥⌘F and ⌘1")
        XCTAssertTrue(editor.exists, "The document went from under the note, and the note with it.\n\(app.debugDescription)")
        XCTAssertTrue((body.value as? String ?? "").contains("Half a thought"), "The note lost its words: \(body.value ?? "nothing")")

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
        try XCTUnwrap(menuItem("FRUS Research Guide"), "Help has no FRUS Research Guide.").tap()
        let guide = app.navigationBars["Research Guide"].firstMatch
        XCTAssertTrue(guide.waitForExistence(timeout: 20), "The guide didn't open.\n\(app.debugDescription)")
        keepScreenshot(named: "The guide over Settings")
        guide.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(guide.waitForNonExistence(timeout: 10), "Close didn't close the guide.")
        XCTAssertTrue(navigator.isSelected(.settings), "The guide closed onto another screen than the one it opened over.")
    }

    // MARK: - Helpers

    /// Launches with nothing seeded, and goes to `tab`. An iPad's window comes back on the tab it was left on, by the test before this
    /// one as well, whatever the launch asks for.
    private func launch(on tab: TabDestination = .browse) {
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchArguments = UITestLaunch.arguments(startingOn: tab)
        app.launch()
        if !waitUntil(timeout: 5, { self.navigator.isSelected(tab) }) { navigator.select(tab, resolveTimeout: BulkActionsScreen.patience) }
        XCTAssertTrue(navigator.isSelected(tab), "The app isn't on \(tab.label).\n\(app.debugDescription)")
    }

    /// Opens the search's first result and waits for its words. A web view is in the tree before a page is in it, and until the
    /// document is there the Document menu has nothing to act on.
    private func openTheFirstResult() {
        screen.rows.firstMatch.tap()
        XCTAssertTrue(app.webViews.staticTexts.firstMatch.waitForExistence(timeout: BulkActionsScreen.patience), "The result didn't open.")
    }

    /// Presses a key that no menu has, so that the next one reaches the app.
    ///
    /// XCTest plugs in a keyboard for each press and unplugs it after. An app that was launched with none tells the system which keys
    /// are its own only when it hears of the first ⌘, up to half a second later, so that press stays with the system (read in the
    /// simulator's log, iPadOS 27.2). Its keys are known from then on. A reader's keyboard is there all along.
    private func bringAKeyboard() {
        app.typeKey("9", modifierFlags: .command)
        Thread.sleep(forTimeInterval: 2)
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
        let title = system.statusBars.descendants(matching: .any).matching(NSPredicate(format: "label == 'FRUS Explorer'")).firstMatch
        for _ in 0..<3 {
            if title.exists {
                title.tap()
            } else {
                system.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 225, dy: 16)).tap()
            }
            if let found = menuElement(name, timeout: 4) { return found }
        }
        return nil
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
