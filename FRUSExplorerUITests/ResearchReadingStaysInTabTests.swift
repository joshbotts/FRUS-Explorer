// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import XCTest
import notify

/// The owner's report, driven end to end: a document opened from a Research-tab list, then Back,
/// returns to that list — in the Research tab, not the Browse tab (2026-09-11).
///
/// Before the change the document opened in Browse, and Back unwound Browse's own history, landing on
/// the corpus root. Unit tests pin the wiring; only a UI test can see which tab Back lands in, and
/// whether a reading position survives the iPad layout changing underneath it.
///
/// ## Oracles, and why these
/// - `navigationBars["All Research Documents"]` exists only while the STACK layout shows that list on
///   top. It is the sound oracle `UIObstructionTests` settled on; `staticTexts` of the same string is
///   vacuous, since the category row renders it too. The iPad two-pane never shows it, which is what
///   tells the two layouts apart.
/// - "Reading" is Back present, that list bar absent, and the category row not hittable. Each half of
///   that fails in a state the other allows: the stack's list has Back but shows the bar; the two-pane's
///   list shows the category row; the stack's root has no Back. Only a pushed document satisfies all three.
/// - `navigationBars["FRUS Corpus"]` is the Browse root. It must never appear: if it does, the document
///   opened in Browse and Back unwound Browse — the bug.
/// - Nothing queries the document's content. Queries over the WKWebView reader time out on iPhone.
///
/// Version history:
///   1.0 — 2026-09-11: initial implementation (iPhone)
///   1.1 — 2026-09-11: iPad — reading in whichever layout the width gives, and the document opened from
///          the list surviving the window crossing the 820 pt two-pane width in both directions. That is
///          a guard, NOT the evidence for the reading chain: measured by A/B on one iPad mini, it passes on
///          the pre-chain reader too, whose first document already lived above the layout branch. What
///          the chain fixed — a page-turned or cross-referenced position — had no runtime test; the
///          UI-test store held no document to page through.
///   1.2 — #1273: `ResearchReadingDepthTests`, in this file, turns a page and requires it to survive
///          the crossing — the test 1.1 said was missing.
@MainActor
final class ResearchReadingStaysInTabTests: XCTestCase {
    /// Resolves tab destinations across every representation, including the floating iPad bar when
    /// it has paged a tab off screen.
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }


    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        // The seeded note gives the Research list one row to open (UITestResearchSeeder).
        app.launchEnvironment["FRUS_UI_TEST_SEED_NOTE"] = "1"
        app.launchArguments = UITestLaunch.arguments()
        app.launch()
    }

    override func tearDown() async throws {
        XCUIDevice.shared.orientation = .portrait
        app = nil
    }

    // MARK: - iPhone

    func testBackFromAResearchDocumentReturnsToTheResearchList() throws {
        try XCTSkipIf(UIDevice.current.userInterfaceIdiom == .pad,
                      "iPhone only — the iPad tests below cover both iPad layouts")

        // Through the navigator, not `app.tabBars…` — that query can never match on iPad, where
        // the floating bar's container is a plain `Other` element, and this test's own skip is the
        // only thing that kept it off one.
        XCTAssertTrue(navigator.select(.research).tapped, "no Research tab")

        // Drill into the list BEFORE any swipe — a preceding swipe stops the tap driving the push
        // (UIObstructionTests' measured ordering quirk).
        let allDocuments = app.cells.containing(
            NSPredicate(format: "label CONTAINS[c] %@", "All Research Documents")).firstMatch
        XCTAssertTrue(allDocuments.waitForExistence(timeout: 10), "no All Research Documents row")
        allDocuments.tap()
        let listBar = app.navigationBars["All Research Documents"]
        XCTAssertTrue(listBar.waitForExistence(timeout: 10), "the Research list did not open")

        let seeded = app.staticTexts["UI Test Research Note"].firstMatch
        XCTAssertTrue(seeded.waitForExistence(timeout: 10),
                      "the seeded note is not in the list — the seeder did not run or the list did not load")
        // The row is one button, which VoiceOver stops at once. Until L201 it was a stack of texts with a tap on it
        // (#2428).
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "UI Test Research Note")).firstMatch.exists,
                      "a document's row in Research is no button: \(app.buttons.allElementsBoundByIndex.map(\.label))")
        seeded.tap()

        // The document is on top: the list's bar is gone and something is pushed.
        let back = app.buttons["BackButton"]
        XCTAssertTrue(back.waitForExistence(timeout: 10), "opening the document pushed nothing")
        XCTAssertFalse(listBar.waitForExistence(timeout: 2), "the document did not cover the list")
        XCTAssertFalse(app.navigationBars["FRUS Corpus"].exists,
                       "the document opened in the Browse tab — the reader left Research")

        back.tap()

        // Back lands on the list the document came from, still in Research.
        XCTAssertTrue(listBar.waitForExistence(timeout: 10), """
            Back did not return to the Research list. Before 2026-09-11 the document opened in Browse \
            and Back unwound Browse's history instead.
            """)
        XCTAssertFalse(app.navigationBars["FRUS Corpus"].exists,
                       "Back landed in the Browse tab")
        XCTAssertTrue(navigator.isSelected(.research),
                      "the Research tab is no longer selected")
    }

    // MARK: - iPad

    /// On iPad the document reads in Research in whichever layout this width gives — in the two-pane,
    /// over the whole two-pane rather than inside its detail pane — and Back returns to the list.
    func testBackFromAResearchDocumentReturnsToTheResearchListOniPad() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad only")
        let seeded = try openResearchList()

        seeded.tap()
        XCTAssertTrue(waitUntil { isReading }, "opening the document did not cover the Research list")
        XCTAssertFalse(app.navigationBars["FRUS Corpus"].exists,
                       "the document opened in the Browse tab — the reader left Research")

        backButton.tap()
        XCTAssertTrue(waitUntil { seeded.isHittable }, "Back did not return to the Research list")
        XCTAssertFalse(app.navigationBars["FRUS Corpus"].exists, "Back landed in the Browse tab")
    }

    /// The document opened from the list survives the window crossing the two-pane width, in both
    /// directions, and Back still returns to the list it came from.
    ///
    /// Crossing the gate swaps Research's stack for its two-pane (or back), which rebuilds every view
    /// pushed on it. Driven by rotation on an iPad whose portrait is narrower than the gate and whose
    /// landscape is wider — iPad mini — and it CHECKS the gate was crossed instead of assuming it: a
    /// rotation that changes no layout would pass every other assertion here while testing nothing.
    ///
    /// **Scope, measured:** this passes on the pre-chain reader as well (same iPad mini, iOS 26.3), so it
    /// guards the first document and the list beneath it — not the position the host-owned chain exists
    /// to keep. `ResearchReadingDepthTests` below covers the PAGE-TURNED half of that (#1273). A followed
    /// cross-reference is still not exercised at RUNTIME: the fixture carries no reference, and a link
    /// lives inside the WKWebView these suites do not query. Its code shape is pinned, though:
    /// `HandoffVisibilityTests.inPlaceReaderUsesTheChain` reads the reader's own body for the single
    /// `InPlaceReading.apply` call both jump kinds go through, and for the destination that presents the
    /// level a cross-reference pushes.
    func testReadingSurvivesTheWindowCrossingTheTwoPaneWidth() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad only")
        let seeded = try openResearchList()
        try XCTSkipUnless(listBar.waitForExistence(timeout: 3), """
            This iPad already shows Research's two-pane in portrait, so rotating cannot cross the \
            820 pt gate. Run on iPad mini, whose portrait is 744 pt.
            """)

        // Stack → two-pane, while reading.
        seeded.tap()
        XCTAssertTrue(waitUntil { isReading }, "opening the document did not cover the Research list")
        XCUIDevice.shared.orientation = .landscapeLeft
        Thread.sleep(forTimeInterval: 1.5)
        XCTAssertTrue(waitUntil(5) { isReading }, """
            Rotating across the two-pane width dropped the document. The reading position must live \
            above the layout swap, or the views the swap rebuilds take it with them.
            """)
        backButton.tap()
        XCTAssertTrue(waitUntil { seeded.isHittable }, "Back after rotating did not return to the Research list")
        XCTAssertFalse(listBar.exists, """
            Landscape still shows the stack layout, so this run never crossed the two-pane gate and the \
            assertions above tested nothing. The tab sidebar may be taking the width.
            """)

        // Two-pane → stack, while reading.
        seeded.tap()
        XCTAssertTrue(waitUntil { isReading }, "opening the document in the two-pane did not cover it")
        XCUIDevice.shared.orientation = .portrait
        Thread.sleep(forTimeInterval: 1.5)
        XCTAssertTrue(waitUntil(5) { isReading }, "rotating back to portrait dropped the document")
        backButton.tap()
        XCTAssertTrue(waitUntil { seeded.isHittable }, """
            Back after rotating to portrait did not return to the Research list — the rebuilt stack \
            lost the category the document was opened from.
            """)
        XCTAssertFalse(app.navigationBars["FRUS Corpus"].exists, "the reader left Research")
    }

    // MARK: - Helpers

    /// The Research category row that opens every annotated document.
    private var categoryRow: XCUIElement {
        app.cells.containing(NSPredicate(format: "label BEGINSWITH 'All Research Documents'")).firstMatch
    }

    /// The stack layout's list bar; the two-pane never shows it.
    private var listBar: XCUIElement { app.navigationBars["All Research Documents"] }

    /// The navigation bar's Back button.
    private var backButton: XCUIElement { app.buttons["BackButton"].firstMatch }

    /// Whether a document is on top of Research, in either layout — see the suite's note on oracles.
    private var isReading: Bool {
        backButton.exists && !listBar.exists && !categoryRow.isHittable
    }

    /// Selects Research in whichever tab-bar representation is up, and opens All Research Documents.
    ///
    /// - Returns: The seeded note's row.
    private func openResearchList() throws -> XCUIElement {
        guard navigator.select(.research).tapped else { throw XCTestError(.failureWhileWaiting) }
        // Before any swipe — a preceding swipe stops the tap driving the push.
        XCTAssertTrue(categoryRow.waitForExistence(timeout: 10), "no All Research Documents row")
        categoryRow.tap()
        let seeded = app.staticTexts["UI Test Research Note"].firstMatch
        XCTAssertTrue(seeded.waitForExistence(timeout: 10),
                      "the seeded note is not in the list — the seeder did not run or the list did not load")
        return seeded
    }

    /// Polls `condition` until it holds or `timeout` passes.
    private func waitUntil(_ timeout: TimeInterval = 10, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if condition() { return true }
            Thread.sleep(forTimeInterval: 0.25)
        }
        return condition()
    }
}

// MARK: - ResearchReadingDepthTests

/// A page turned inside Research survives the iPad window crossing the two-pane width (#1273).
///
/// ## Why this exists beside the rotation test above
/// Research's reading chain lives on `ResearchView`, above the branch that swaps its stack for its
/// two-pane at 820 pt, because that swap rebuilds every view pushed on either (#1272). The rotation
/// test above opens only the FIRST document, and an A/B showed it passing on a reader that kept its
/// position in its own state: the first document had lived above the branch all along. What the chain
/// exists to keep is a position the reader REACHED — here, a page turned. So this turns one, crosses the
/// gate both ways, and requires the turned-to page each time.
///
/// ## Fixture
/// `FRUS_UI_TEST_SEED_VOLUME` writes a volume whose first three documents are `d1…d3`, "UI Test Document
/// One/Two/Three" (#1301 appended a nested branch after them — `n1`, `n2` and then, in round 2, `t1` —
/// so the fixture now reads `d1, d2, d3, n1, n2, t1` and the `d1 → d2` adjacency this suite turns a page
/// across is untouched),
/// and `FRUS_UI_TEST_SEED_NOTE_DOCUMENT=d1` puts the seeded Research note on its first document, so the
/// row opens a real document with a next page. `UITestFixtureVolumeTests` pins that the fixture reads in
/// that order.
///
/// The page-turn zones need three things (`DocumentView.documentEdgeNavigationOverlay`): the research
/// rail closed, the edge-tap preference on, and a neighbour loaded from the index. The first two are
/// pinned as launch arguments rather than trusted: both are persisted user preferences, so a simulator
/// where either was changed would hide the zones and fail this test for a reason it is not about. The
/// argument domain is searched before the application domain, so those two pins hold for the whole launch
/// whatever the app writes. The reading MODE is pinned for the opposite reason — so this suite writes
/// nothing: under Read or Research, `DocumentView` stores `panelVisible` into the PERSISTENT domain on
/// every open (DocumentView.swift:514-520), which would outlive the run and reach other suites;
/// `rememberLast` writes nothing on iPad.
///
/// ## Oracles — native chrome only; nothing queries the WKWebView's content
/// - The navigation bar's identifier is the document's title, so `navigationBars["UI Test Document Two"]`
///   says which page is showing. `buttons["Previous document"]` exists only off the first page: a second,
///   title-independent witness.
/// - The Back button's label says which layout the reader is in: "All Research Documents" in the stack
///   (Back returns to the pushed category), "Research" over the two-pane (Back returns to the root). That
///   is how the test proves the gate was crossed BEFORE it asserts what survived the crossing — a rotation
///   that changed no layout would otherwise pass while testing nothing.
/// - The page-turn is the edge zone's own accessibility element, `buttons["Next document"]`.
///
/// All three were measured by a probe on iPad mini (A17 Pro), iOS 26.5, before this was written.
///
/// ## One side effect, and the half of it that is not established
/// This is the first UI suite to tap a page-turn zone, and `DocumentView` invalidates
/// `EdgeTapNavigationTip` with `.actionPerformed` inside that gesture, unconditionally. Whether that write
/// still reaches TipKit's datastore while `Tips.hideAllTipsForTesting()` is in force is NOT established
/// anywhere in this repo, so treat it as a possibility rather than a fact: if the owner's manual seam
/// (`FRUS_UI_TEST_SHOW_TIPS=1`) ever fails to show that one tip, a simulator this suite has run on is the
/// first thing to check, and Settings ▸ show tips again re-arms it.
///
/// Version history:
///   1.0 — #1273: initial implementation
@MainActor
final class ResearchReadingDepthTests: XCTestCase {
    /// Resolves tab destinations across every representation, including the floating iPad bar when
    /// it has paged a tab off screen.
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }


    private var app: XCUIApplication!

    /// Carried by every assertion about the surviving page, so an A/B can confirm a failure happened
    /// there and not at a precondition.
    private static let lostPage = "PAGE-TURN LOST ACROSS THE TWO-PANE SWAP"

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_VOLUME"] = "frus1961-63v06"
        app.launchEnvironment["FRUS_UI_TEST_SEED_NOTE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_NOTE_DOCUMENT"] = "d1"
        app.launchArguments = UITestLaunch.arguments() + [
                               "-frus.document.researchPanel.visible", "NO",
                               "-frus.reading.edgeTapNavigation", "YES",
                               "-frus.reading.defaultMode", "rememberLast"]
        app.launch()
    }

    override func tearDown() async throws {
        XCUIDevice.shared.orientation = .portrait
        app = nil
    }

    func testATurnedPageSurvivesTheWindowCrossingTheTwoPaneWidth() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad only")
        let seeded = try openResearchList()
        try XCTSkipUnless(listBar.waitForExistence(timeout: 3), """
            This iPad already shows Research's two-pane in portrait, so rotating cannot cross the \
            820 pt gate. Run on iPad mini, whose portrait is 744 pt.
            """)

        // Stack → two-pane.
        try openTheFirstDocumentAndTurnThePage(from: seeded)
        XCTAssertEqual(backButton.label, "All Research Documents", "the page-turn left the stack layout")
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(waitUntil { backButton.exists && backButton.label == "Research" }, """
            Landscape did not put the reader over Research's two-pane, so the gate was never crossed and \
            the assertions after this would test nothing. The tab sidebar may be taking the width.
            """)
        assertStillOnPageTwo(after: "rotating from the stack to the two-pane")
        backButton.tap()
        XCTAssertTrue(waitUntil { seeded.isHittable }, "one Back from the turned page did not return to the list")
        XCTAssertFalse(app.navigationBars["FRUS Corpus"].exists, "the reader left Research")

        // Two-pane → stack.
        try openTheFirstDocumentAndTurnThePage(from: seeded)
        XCTAssertEqual(backButton.label, "Research", "the page-turn left the two-pane")
        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(waitUntil { backButton.exists && backButton.label == "All Research Documents" }, """
            Portrait did not put the reader back in Research's stack, so the gate was never crossed and \
            the assertions after this would test nothing.
            """)
        assertStillOnPageTwo(after: "rotating from the two-pane to the stack")
        backButton.tap()
        XCTAssertTrue(waitUntil { listBar.exists && seeded.isHittable },
                      "one Back from the turned page did not return to the list")
    }

    // MARK: - Steps

    /// Opens the seeded note's document — the fixture's first — and turns to its second page.
    private func openTheFirstDocumentAndTurnThePage(from seeded: XCUIElement) throws {
        seeded.tap()
        XCTAssertTrue(app.navigationBars["UI Test Document One"].waitForExistence(timeout: 15),
                      "the seeded row did not open the fixture's first document")

        // The zone appears once the index gives d1 a neighbour. A launch that indexes the fixture in
        // the background can open d1 before that, and the reader asks for its neighbours once per
        // open — so reopen rather than wait for something that will not change.
        var hasNext = nextDocument.waitForExistence(timeout: 10)
        var reopened = 0
        while !hasNext && reopened < 2 {
            reopened += 1
            backButton.tap()
            _ = seeded.waitForExistence(timeout: 10)
            Thread.sleep(forTimeInterval: 3)
            seeded.tap()
            hasNext = nextDocument.waitForExistence(timeout: 10)
        }
        guard hasNext else {
            XCTFail("""
                No "Next document" zone on the fixture's first document after two reopens. Either the \
                fixture never indexed — an interrupted index keeps a volume out of every later launch's \
                reconcile (`frus.indexingInProgress`); Browse ▸ the volume ▸ Index Now clears it — or the \
                research rail is open, which hides the zones.
                """)
            throw XCTestError(.failureWhileWaiting)
        }
        XCTAssertFalse(previousDocument.exists, "the fixture's first document should have no previous page")

        nextDocument.tap()
        XCTAssertTrue(app.navigationBars["UI Test Document Two"].waitForExistence(timeout: 15),
                      "the page-turn did not reach the fixture's second document")
        XCTAssertTrue(previousDocument.waitForExistence(timeout: 5), "page two should offer a previous page")
    }

    /// The discriminating assertion: after the layout swap the reader still shows the page it turned to.
    ///
    /// Checked twice, a moment apart, and with page one required ABSENT: the swap replaces the whole
    /// stack, and a single early query could still find the outgoing bar. Page one is a sound negative
    /// here because no reference was followed — Back names the list, never the previous page.
    ///
    /// The two oracles are NOT ready at the same moment, which is why only one of them is polled. The
    /// title comes from the chain entry before the document parses (`DocumentView.displayTitle`), while
    /// the Previous zone waits on the rebuilt reader's whole async load — `vm.load` and then
    /// `loadAdjacentEntries`. Asserting the zone's bare `exists` made a slow rebuild report the very
    /// failure this message names, which an A/B could not tell from the defect.
    private func assertStillOnPageTwo(after crossing: String) {
        let pageTwo = app.navigationBars["UI Test Document Two"]
        XCTAssertTrue(pageTwo.waitForExistence(timeout: 10), """
            \(Self.lostPage): after \(crossing), the reader no longer shows the page it turned to. A \
            position kept in the reader's own state is rebuilt away with the layout; it must live in the \
            host's reading chain (#1272, #1273).
            """)
        Thread.sleep(forTimeInterval: 1.5)
        XCTAssertTrue(pageTwo.exists && !app.navigationBars["UI Test Document One"].exists,
                      "\(Self.lostPage): after \(crossing), the reader went back to page one")
        XCTAssertTrue(previousDocument.waitForExistence(timeout: 15),
                      "\(Self.lostPage): after \(crossing), page two's Previous zone is gone")
    }

    // MARK: - Helpers

    /// The stack layout's list bar; the two-pane never shows it.
    private var listBar: XCUIElement { app.navigationBars["All Research Documents"] }

    /// The navigation bar's Back button.
    private var backButton: XCUIElement { app.buttons["BackButton"].firstMatch }

    /// The page-turn zones — each is its own accessibility element (`DocumentView.documentEdgeTapZone`).
    private var nextDocument: XCUIElement { app.buttons["Next document"].firstMatch }
    private var previousDocument: XCUIElement { app.buttons["Previous document"].firstMatch }

    /// Selects Research in whichever tab-bar representation is up, and opens All Research Documents.
    ///
    /// - Returns: The seeded note's row.
    private func openResearchList() throws -> XCUIElement {
        guard navigator.select(.research).tapped else { throw XCTestError(.failureWhileWaiting) }
        // Before any swipe — a preceding swipe stops the tap driving the push.
        let category = app.cells.containing(
            NSPredicate(format: "label BEGINSWITH 'All Research Documents'")).firstMatch
        XCTAssertTrue(category.waitForExistence(timeout: 10), "no All Research Documents row")
        category.tap()
        let seeded = app.staticTexts["UI Test Research Note"].firstMatch
        XCTAssertTrue(seeded.waitForExistence(timeout: 10),
                      "the seeded note is not in the list — the seeder did not run or the list did not load")
        return seeded
    }

    /// Polls `condition` until it holds or `timeout` passes.
    private func waitUntil(_ timeout: TimeInterval = 10, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if condition() { return true }
            Thread.sleep(forTimeInterval: 0.25)
        }
        return condition()
    }
}

// MARK: - HistoryVisitTitleTests

/// A document opened from a `frusexplorer://` link is listed in History under its OWN title, with its
/// volume and document ids beneath (#1361).
///
/// The link handler opens a document with its VOLUME's manifest title as the header — the only title
/// it has before the volume is downloaded — and the writer used to record that header, so every such
/// visit was listed under the volume's name, over the volume id alone. Unit tests pin the writer
/// (`DocumentViewTests`) and the row (`HistoryPaneSnapshotTests`); only this sees what History DRAWS
/// after the real link path, and it is the one place the caption's drawing is checked.
///
/// ## Oracles
/// - The History row is a `Button` whose accessibility label joins its texts. It is found by
///   EITHER the bare volume id OR the document's head — deliberately broader than the caption it must
///   now carry, `frus1961-63v06 · d1`, so the row is found before the fix as well as after, and a
///   missing caption fails as the caption assertion rather than as "no visit". Its label is then read
///   whole.
/// - With the fix the title line is the document's head, so the identifier pair can only have come
///   from the caption; before it, the label held the volume's title and the bare volume id.
///
/// Version history:
///   1.0 — #1361: initial implementation
///   1.1 — #1361 review fixes: the oracle says how the row is really found
@MainActor
final class HistoryVisitTitleTests: XCTestCase {
    /// Resolves tab destinations across every representation.
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    private var app: XCUIApplication!

    /// The seeded volume, and the manifest title the link handler hands the reader as its header.
    private static let volumeId = "frus1961-63v06"
    private static let volumeTitle =
        "Foreign Relations of the United States, 1961–1963, Volume VI, Kennedy-Khrushchev Exchanges"

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_VOLUME"] = Self.volumeId
        app.launchArguments = UITestLaunch.arguments()
        app.launch()
    }

    override func tearDown() async throws {
        XCUIDevice.shared.orientation = .portrait
        app = nil
    }

    func testALinkedDocumentIsListedUnderItsOwnTitle() throws {
        // Measured on an iPhone only (iPhone 17e, iOS 26.4). The iPad Research tab reaches History
        // through a two-pane sidebar above 820 pt, which this test's row and bar queries have not
        // been run against; the row it reads is the same shared `HistoryView` either way.
        try XCTSkipIf(UIDevice.current.userInterfaceIdiom == .pad,
                      "iPhone only — not yet measured against the iPad Research two-pane")
        let link = try XCTUnwrap(URL(string: "frusexplorer://document/\(Self.volumeId)/d1"))
        app.open(link)

        // The reader's bar shows the parsed head once the document has loaded — and the visit is
        // recorded only after a successful load, so wait for it before looking at History.
        let head = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@", "UI Test Document One")).firstMatch
        XCTAssertTrue(head.waitForExistence(timeout: 30), "the link did not open and load d1")

        XCTAssertTrue(navigator.select(.research).tapped, "no Research tab")
        let historyRow = app.cells.containing(
            NSPredicate(format: "label CONTAINS[c] %@", "Documents opened and searches run")).firstMatch
        XCTAssertTrue(historyRow.waitForExistence(timeout: 10), "no History row in Research")
        historyRow.tap()
        XCTAssertTrue(app.navigationBars["History"].waitForExistence(timeout: 10), "History did not open")

        let identifiers = "\(Self.volumeId) · d1"
        let visit = app.buttons.matching(
            NSPredicate(format: "label CONTAINS %@ OR label CONTAINS %@", Self.volumeId,
                        "UI Test Document One")).firstMatch
        XCTAssertTrue(visit.waitForExistence(timeout: 10),
                      "no History row naming \(Self.volumeId) or the document's head")

        // What History drew, kept for the reviewer: the row's two lines are the thing under test.
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "History after a frusexplorer:// link"
        shot.lifetime = .keepAlways
        add(shot)

        // Every check below is reported, not only the first: together they say which half regressed.
        continueAfterFailure = true
        let label = visit.label
        XCTAssertTrue(label.contains("UI Test Document One"),
                      "the visit is not listed under the document's own title: \(label)")
        XCTAssertTrue(label.contains(identifiers),
                      "the visit's caption does not name the document: \(label)")
        XCTAssertFalse(label.contains(Self.volumeTitle),
                       "the visit is listed under its volume's title: \(label)")
    }
}

// MARK: - ResearchSidebarSelectionTests

/// The category open in Research's iPad two-pane is marked in the category list beside it — and it is
/// the only row marked (#1362).
///
/// ## Why a UI test, and what it reads
/// The two-pane (F-2) draws each category row as a plain `Button`, because a `NavigationLink(value:)`
/// outside a stack is inert, and a plain button draws no selected state. The list keeps its rows on
/// screen beside the detail, so before #1362 nothing told the reader — or VoiceOver — which category was
/// open. The fix is two modifiers read from `selectedItem`: a row fill and the `.isSelected` trait.
/// **This suite reads the trait and only the trait.** XCUI's `isSelected` reports it, and a fill changes
/// no trait, so a row whose fill were deleted would pass every assertion here. That the two-pane row
/// carries both, on one condition, is pinned in the source by `ResearchSidebarOpenMarkSourceTests` in
/// the unit target; that the fill is visible is checked by eye, from the screenshots this suite keeps.
///
/// ## Where it can fail, and where it skips
/// It can fail only on an iPad whose Research content area — the width `ResearchView`'s 820 pt gate
/// measures, which the tab sidebar narrows — reaches the gate. On an iPhone both tests skip as iPad-only,
/// measuring no width: the stack pushes a chosen category and no list stays on screen to mark. On an
/// iPad whose content area is under the gate they skip, naming the content width they measured. Over
/// the gate they never skip: a two-pane that is not there fails, and so does a selection the
/// representation toggle loses. Run them on an iPad Pro 13-inch; in landscape both representations are
/// two-pane there.
///
/// ## Both tab-bar representations, and why landscape
/// `.sidebarAdaptable`'s representation persists per install and has no launch pin, and the sidebar takes
/// real layout width: iPad Pro 13-inch portrait (1,032 pt) with the sidebar open is under the gate. So
/// the suite launches in LANDSCAPE. The first test runs in whichever representation the install has; the
/// second toggles to the other one and asserts there, and `tearDown` puts the install's own back. Every
/// assertion message and screenshot names the representation it ran in.
///
/// ## Oracles
/// - Rows are found by identifier (`ResearchSidebarItem.rowAccessibilityIdentifier`), and ALL of them at
///   once by its prefix, read from one snapshot of the element tree per sweep, so no read can land on an
///   element a re-render has since removed. The sweep must find the four rows iOS always draws, or "no
///   other row is marked" would hold over an empty set; a sweep that does not find them fails under its
///   own tag, so a missing row cannot read as a missing mark.
/// - Arrival is checked apart from the mark, so a tap that did not take cannot read as a missing mark:
///   History's search field or the seeded note appears, and the detail placeholder leaves.
/// - Before any category is chosen NO row is marked — the control that `isSelected` is not simply on for
///   every row.
///
/// Version history:
///   1.0 — #1362: initial implementation
///   1.1 — #1362 review, round 1: the doc says the suite reads the trait and not the fill; both skips
///          key on the content width the gate measures, so a lost two-pane and a selection lost on the
///          toggle FAIL; the placeholder's leaving is asserted; each row sweep reads one snapshot, and one
///          that finds no rows fails under its own tag
///   1.2 — #1431: the content-width measure moved to `TabBarNavigator`, unchanged, so Browse's
///          `BrowseRootSelectionTests` reads the same one
@MainActor
final class ResearchSidebarSelectionTests: XCTestCase {
    /// Resolves tab destinations across every representation.
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    private var app: XCUIApplication!

    /// The `.sidebarAdaptable` representation this launch found, restored in `tearDown` — see
    /// `UIObstructionTests.baselineSidebarExpanded` for why a baseline and not a flag.
    private var baselineSidebarExpanded = false

    /// Carried by every assertion about the mark, so an A/B can confirm a failure happened there and not
    /// at a precondition.
    private static let unmarked = "OPEN CATEGORY NOT MARKED ALONE"

    /// Carried by the sweep's precondition — the four always-drawn rows found — so a sweep that finds no
    /// rows (an identifier renamed, a tree not yet drawn) fails under this tag and never under `unmarked`.
    private static let rowsMissing = "CATEGORY ROWS NOT FOUND"

    /// `ResearchView.twoPaneMinimumWidth`, which this target cannot import.
    private static let twoPaneGate: CGFloat = 820

    /// `ResearchSidebarItem.rowAccessibilityIdentifierPrefix`, and the identifiers of the four rows iOS
    /// always draws. `ResearchSidebarRowIdentityTests` pins the app's side of these strings.
    private static let rowPrefix = "research.sidebar.row."
    private static let allAnnotated = rowPrefix + "allAnnotated"
    private static let hasNotes = rowPrefix + "hasNotes"
    private static let notes = rowPrefix + "notes"
    private static let history = rowPrefix + "history"
    private static let alwaysDrawn: Set<String> = [allAnnotated, hasNotes, notes, history]

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .landscapeLeft
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        // The seeded note gives All Research Documents a row to open, for the Back re-entry.
        app.launchEnvironment["FRUS_UI_TEST_SEED_NOTE"] = "1"
        // Every assertion reads a screen at rest (CLAUDE.md: the iOS 27 idle-counter stall).
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchArguments = UITestLaunch.arguments()
        app.launch()
        baselineSidebarExpanded = navigator.sidebarIsExpanded
    }

    override func tearDown() async throws {
        // Restore the install's representation whoever displaced it — the toggle test, or the
        // navigator's sidebar route — and after an `XCTFail` unwind too.
        if app != nil, navigator.sidebarIsExpanded != baselineSidebarExpanded,
           let toggle = navigator.sidebarToggleButton(timeout: 2) {
            toggle.tap()
        }
        XCUIDevice.shared.orientation = .portrait
        app = nil
    }

    // MARK: - Tests

    /// In the launch representation: nothing marked before a choice; History alone once chosen; the mark
    /// moves with the choice; and it is still there after the two ways back to the list — Back from a
    /// document read over the two-pane, and leaving the tab and returning.
    func testTheOpenCategoryAloneIsMarked() throws {
        try openResearchTwoPane()
        let representation = representationName

        assertMarked(nil, "before any category is chosen", representation)

        row(Self.history).tap()
        assertArrived(historySearchField, "choosing History", representation)
        assertMarked(Self.history, "after choosing History", representation)
        attachScreenshot("#1362 History chosen — \(representation)")

        row(Self.allAnnotated).tap()
        assertArrived(seededNote, "choosing All Research Documents", representation)
        assertMarked(Self.allAnnotated, "after moving to All Research Documents", representation)

        // Back from a document read over the whole two-pane: the list is drawn again beneath it.
        seededNote.tap()
        XCTAssertTrue(waitUntil { backButton.exists && !row(Self.allAnnotated).isHittable },
                      "opening the seeded note did not cover the two-pane [\(representation)]")
        backButton.tap()
        XCTAssertTrue(waitUntil { seededNote.isHittable },
                      "Back did not return to All Research Documents [\(representation)]")
        assertMarked(Self.allAnnotated, "after Back from a document", representation)

        // Leaving the tab and coming back.
        XCTAssertTrue(navigator.select(.browse).tapped, "no Browse tab [\(representation)]")
        XCTAssertTrue(navigator.select(.research).tapped, "no Research tab on return [\(representation)]")
        XCTAssertTrue(seededNote.waitForExistence(timeout: 10),
                      "returning to Research did not show All Research Documents [\(representation)]")
        assertMarked(Self.allAnnotated, "after leaving the tab and returning", representation)
    }

    /// In the OTHER representation: the choice and its mark survive the toggle, and a choice made there is
    /// marked alone.
    func testTheMarkHoldsInTheOtherTabBarRepresentation() throws {
        try openResearchTwoPane()
        let launched = representationName

        row(Self.history).tap()
        assertArrived(historySearchField, "choosing History", launched)
        assertMarked(Self.history, "after choosing History", launched)

        let toggle = try XCTUnwrap(navigator.sidebarToggleButton(timeout: 5),
                                   "no sidebar toggle — the other representation cannot be reached [\(launched)]")
        toggle.tap()
        XCTAssertTrue(waitUntil { navigator.sidebarIsExpanded != baselineSidebarExpanded },
                      "the toggle did not change the tab-bar representation from \(launched)")
        let toggled = representationName

        // The skip keys on the width the gate measures and on nothing else. History leaving the detail
        // while the content area is still over the gate is a lost selection, and fails below.
        let width = try settledContentWidth(toggled)
        try XCTSkipIf(width < Self.twoPaneGate, """
            In the \(toggled) representation Research's content area is \(Int(width)) pt, under the \
            820 pt two-pane gate, so no list stays beside the detail to mark. Run on iPad Pro 13-inch in \
            landscape.
            """)
        XCTAssertTrue(waitUntil(5) { row(Self.history).isHittable }, """
            TWO-PANE LOST ON THE TOGGLE: Research's content area is \(Int(width)) pt, over the 820 pt gate, \
            but the category list is not on screen beside the detail [\(toggled)]
            """)
        XCTAssertTrue(historySearchField.waitForExistence(timeout: 10), """
            SELECTION LOST ON THE TOGGLE: History left the detail pane when the representation changed, \
            though Research's content area is \(Int(width)) pt and still two-pane [\(toggled)]
            """)
        XCTAssertTrue(waitUntil(5) { !detailPlaceholder.exists },
                      "the detail placeholder is drawn again after the toggle [\(toggled)]")
        assertMarked(Self.history, "after toggling to the other representation", toggled)
        attachScreenshot("#1362 History chosen — \(toggled)")

        row(Self.allAnnotated).tap()
        assertArrived(seededNote, "choosing All Research Documents", toggled)
        assertMarked(Self.allAnnotated, "after moving to All Research Documents", toggled)
        attachScreenshot("#1362 All Research Documents chosen — \(toggled)")
    }

    // MARK: - Steps and oracles

    /// Selects Research and requires its two-pane wherever the gate admits one. On an iPhone it skips as
    /// iPad-only, measuring nothing; on an iPad whose Research content area is under the gate it skips,
    /// naming that width; on an iPad over the gate a missing two-pane FAILS.
    private func openResearchTwoPane() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, """
            iPad only: on iPhone Research is a stack, a chosen category is pushed, and no list stays on \
            screen to mark.
            """)
        XCTAssertTrue(navigator.select(.research, resolveTimeout: 10).tapped,
                      "no Research tab [\(representationName)]")
        let representation = representationName
        let width = try settledContentWidth(representation)
        try XCTSkipIf(width < Self.twoPaneGate, """
            Research's content area is \(Int(width)) pt in the \(representation) representation — under \
            the 820 pt two-pane gate, where a chosen category is pushed and no list stays beside it to \
            mark. Run on iPad Pro 13-inch in landscape.
            """)
        XCTAssertTrue(detailPlaceholder.waitForExistence(timeout: 10), """
            TWO-PANE LOST: Research's content area is \(Int(width)) pt in the \(representation) \
            representation, over the 820 pt gate, but the two-pane's detail placeholder never appeared.
            """)
        print("[#1362] representation=\(representation) window=\(app.windows.firstMatch.frame.width)pt "
              + "content=\(width)pt")
    }

    /// Requires the tap that chose a category to have taken: `landmark`, which only that category's
    /// detail draws, appears, and the detail placeholder leaves.
    private func assertArrived(_ landmark: XCUIElement, _ choice: String, _ representation: String,
                               file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(landmark.waitForExistence(timeout: 10),
                      "\(choice) did not show its detail [\(representation)]", file: file, line: line)
        XCTAssertTrue(waitUntil(5) { !detailPlaceholder.exists },
                      "\(choice) left the detail placeholder drawn [\(representation)]", file: file, line: line)
    }

    /// Requires `expected` to be the only category row reporting `isSelected` (`nil`: none), polled
    /// briefly because the mark is drawn on the render after the tap. The four always-drawn rows are
    /// asserted first, under their own tag.
    private func assertMarked(_ expected: String?, _ moment: String, _ representation: String,
                              file: StaticString = #filePath, line: UInt = #line) {
        let want: Set<String> = expected.map { [$0] } ?? []
        var rows: [RowState] = []
        _ = waitUntil(5) {
            rows = rowStates()
            return Self.alwaysDrawn.isSubset(of: Set(rows.map(\.identifier)))
                && Set(rows.filter(\.isSelected).map(\.identifier)) == want
        }
        let table = rows.map { "\($0.identifier)[type \($0.type.rawValue)]=\($0.isSelected ? "SELECTED" : "-")" }
            .joined(separator: ", ")
        print("[#1362] \(moment) [\(representation)]: \(table)")
        XCTAssertTrue(Self.alwaysDrawn.isSubset(of: Set(rows.map(\.identifier))), """
            \(Self.rowsMissing): \(moment), in the \(representation) representation, the sweep did not find \
            the four rows iOS always draws (\(Self.alwaysDrawn.sorted())), so no mark could be read. \
            Read: \(table.isEmpty ? "nothing" : table)
            """, file: file, line: line)
        XCTAssertTrue(Set(rows.filter(\.isSelected).map(\.identifier)) == want, """
            \(Self.unmarked): \(moment), in the \(representation) representation, expected \
            \(expected ?? "no row") alone to report isSelected among the category rows. Read: \(table)
            """, file: file, line: line)
    }

    /// One element carrying a category-row identifier, as XCUI reports it.
    private struct RowState {
        /// The row's accessibility identifier.
        let identifier: String
        /// The element's type — printed so a failure shows whether a cell or a button carried it.
        let type: XCUIElement.ElementType
        /// Whether the element reports the selected trait.
        let isSelected: Bool
    }

    /// Every element carrying a category-row identifier, with its selected state, from ONE snapshot.
    private func rowStates() -> [RowState] {
        snapshotElements()
            .filter { $0.identifier.hasPrefix(Self.rowPrefix) }
            .map { RowState(identifier: $0.identifier, type: $0.elementType, isSelected: $0.isSelected) }
    }

    /// Every element of one snapshot of the app's tree, or none when the snapshot cannot be taken.
    ///
    /// One snapshot, rather than a query's `allElementsBoundByIndex`: each property read from an element
    /// bound by index resolves it again, and when a re-render has dropped that index the read is a hard
    /// XCTest failure, not a `false`. A snapshot is read once, so a sweep either sees a whole tree or,
    /// when it throws, nothing — which the polling callers treat as "not yet".
    private func snapshotElements() -> [any XCUIElementSnapshot] {
        guard let root = try? app.snapshot() else { return [] }
        var found: [any XCUIElementSnapshot] = []
        var pending: [any XCUIElementSnapshot] = [root]
        while let next = pending.popLast() {
            found.append(next)
            pending.append(contentsOf: next.children)
        }
        return found
    }

    /// The width `ResearchView`'s 820 pt gate measures: the window, less the tab sidebar when the sidebar
    /// is the representation, settled — `TabBarNavigator.settledContentAreaWidth(timeout:logTag:)`,
    /// which carries the measurement that chose it and which Browse's suite (#1431) reads too.
    private func settledContentWidth(_ representation: String,
                                     file: StaticString = #filePath, line: UInt = #line) throws -> CGFloat {
        try XCTUnwrap(navigator.settledContentAreaWidth(logTag: "[#1362] [\(representation)]"),
                      "Research's content width never settled [\(representation)]", file: file, line: line)
    }

    /// The category row with `identifier`.
    private func row(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    /// Which `.sidebarAdaptable` representation is up.
    private var representationName: String {
        navigator.sidebarIsExpanded ? "sidebar" : "floating tab bar"
    }

    /// The detail pane's placeholder, drawn only by the two-pane with nothing chosen.
    private var detailPlaceholder: XCUIElement { app.staticTexts["Select a category"].firstMatch }

    /// History's search field — present whatever History holds, so it says History is in the detail.
    private var historySearchField: XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@", "Search history")).firstMatch
    }

    /// The seeded note's row in All Research Documents.
    private var seededNote: XCUIElement { app.staticTexts["UI Test Research Note"].firstMatch }

    /// The navigation bar's Back button.
    private var backButton: XCUIElement { app.buttons["BackButton"].firstMatch }

    /// Attaches a screenshot the reviewer keeps — the only check on the fill's colour, which no
    /// assertion here can read.
    private func attachScreenshot(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// Polls `condition` until it holds or `timeout` passes.
    private func waitUntil(_ timeout: TimeInterval = 10, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if condition() { return true }
            Thread.sleep(forTimeInterval: 0.25)
        }
        return condition()
    }
}

// MARK: - ResearchColumnTitleTests (L136, #2244)

/// On the iPad, Research's title leaves the column of categories as its rows scroll, whether or not a
/// category is chosen (#2244).
///
/// ## The defect
/// In the two panes the column and the chosen category's list sit side by side under ONE navigation bar
/// (`ResearchView.navigationContainerBody`), and a bar shrinks its large title by following one scroll
/// view. With nothing chosen that is the column's, so the title shrinks as the rows scroll up. Once a
/// category is chosen the bar follows the list in the detail pane, which asked for a large title
/// (`ResearchView.documentList(for:)`), so the column's rows scrolled under a *Research* that stayed
/// where it was. Found by T3 on build 1865's code (iPad Pro 13-inch (M5), iPadOS 27.2), where it kept
/// *By Highlight* out of frame 06's iPad capture.
///
/// ## Oracle
/// The column is dragged to its top, the bar's *Research* texts are read, the column is dragged up, and
/// they are read again. A *Research* still where it was at rest, lying over the column's cells, buttons
/// or texts, stood still while the rows moved under it: that is the fault. A title that moved is one the
/// bar shrank with the column. It is not judged, because UIKit keeps a shrunk large title in the
/// accessibility tree, 52 points higher, under the rows that scrolled up (L136's first run, with nothing
/// chosen). The drag must move the column, its first category row rising 60 points or more, or the test
/// fails as `COLUMN DID NOT SCROLL`: a column that fits the screen proves nothing. The seeds give the
/// column a note's, a tag's, two collections' and a highlight's rows, more than a 13-inch iPad holds in
/// landscape. Each test reads the launch's tab-bar representation and then the other, and asserts once
/// both are read; `tearDown` puts the launch's representation back.
///
/// Devices: iPad Pro 13-inch (M5), `OS=27.2`, which the suite turns to landscape. An iPhone skips:
/// Research is a stack there, and a chosen category is pushed over the column.
///
/// Version history:
///   1.0 — L136 (#2244): initial implementation
@MainActor
final class ResearchColumnTitleTests: XCTestCase {
    /// Resolves tab destinations across every representation.
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    private var app: XCUIApplication!

    /// The `.sidebarAdaptable` representation this launch found, restored in `tearDown`.
    private var baselineSidebarExpanded = false

    /// Carried by the assertion this suite exists for.
    private static let overTheRows = "TITLE STOOD OVER THE COLUMN'S ROWS"

    /// Carried by the precondition that the drag moved the column.
    private static let didNotScroll = "COLUMN DID NOT SCROLL"

    /// `ResearchView.twoPaneMinimumWidth`, which this target cannot import.
    private static let twoPaneGate: CGFloat = 820

    /// `ResearchSidebarItem.rowAccessibilityIdentifierPrefix`.
    private static let rowPrefix = "research.sidebar.row."

    /// The first category row the column always draws.
    private static let allAnnotated = rowPrefix + "allAnnotated"

    /// The title the two panes' bar shows.
    private static let title = "Research"

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .landscapeLeft
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        // Rows enough to run the column past a 13-inch iPad's landscape height: the note's documents,
        // a tag, two collections and a highlight colour.
        app.launchEnvironment["FRUS_UI_TEST_SEED_NOTE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_TAG"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_PROJECT"] = "export"
        // Every assertion reads a screen at rest (CLAUDE.md: the iOS 27 idle-counter stall).
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchArguments = UITestLaunch.arguments(startingOn: .research)
        app.launch()
        baselineSidebarExpanded = navigator.sidebarIsExpanded
    }

    override func tearDown() async throws {
        if app != nil, navigator.sidebarIsExpanded != baselineSidebarExpanded,
           let toggle = navigator.sidebarToggleButton(timeout: 2) {
            toggle.tap()
        }
        XCUIDevice.shared.orientation = .portrait
        app = nil
    }

    // MARK: - Tests

    /// The control: with nothing chosen the bar follows the column, and its title shrinks as the rows
    /// scroll. Passes on the code before L136 too.
    func testTheTitleLeavesTheRowsWithNothingChosen() throws {
        try openTwoPane()
        var faults = [try titleStoodOverTheColumn("nothing chosen")]
        try showTheOtherRepresentation()
        XCTAssertTrue(detailPlaceholder.exists, "the toggle chose a category [\(representationName)]")
        faults.append(try titleStoodOverTheColumn("nothing chosen"))
        let found = faults.compactMap { $0 }
        XCTAssertTrue(found.isEmpty, found.joined(separator: "\n"))
    }

    /// The guard: with All Research Documents chosen, the column's rows must not scroll under a title that
    /// stays where it was.
    func testTheTitleLeavesTheRowsWithACategoryChosen() throws {
        try openTwoPane()
        let first = row(Self.allAnnotated)
        XCTAssertTrue(first.waitForExistence(timeout: 10), "no All Research Documents row [\(representationName)]")
        first.tap()
        XCTAssertTrue(waitUntil { !detailPlaceholder.exists },
                      "choosing All Research Documents left the detail placeholder [\(representationName)]")
        var faults = [try titleStoodOverTheColumn("All Research Documents chosen")]
        try showTheOtherRepresentation()
        XCTAssertFalse(detailPlaceholder.exists, "the toggle lost the chosen category [\(representationName)]")
        faults.append(try titleStoodOverTheColumn("All Research Documents chosen"))
        let found = faults.compactMap { $0 }
        XCTAssertTrue(found.isEmpty, found.joined(separator: "\n"))
    }

    // MARK: - Steps and oracles

    /// Selects Research and requires its two panes: an iPhone skips, as does an iPad under the gate.
    private func openTwoPane() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad,
                          "iPad only: on an iPhone Research is a stack, and a chosen category is pushed.")
        XCTAssertTrue(navigator.select(.research, resolveTimeout: 10).tapped,
                      "no Research tab [\(representationName)]")
        let width = try contentWidth()
        try XCTSkipIf(width < Self.twoPaneGate, """
            Research's content area is \(Int(width)) pt in the \(representationName) representation, under the \
            820 pt two-pane gate. Run on iPad Pro 13-inch (M5) in landscape.
            """)
        XCTAssertTrue(detailPlaceholder.waitForExistence(timeout: 10),
                      "TWO-PANE LOST: \(Int(width)) pt, over the gate, and no detail placeholder [\(representationName)]")
    }

    /// Switches to the other tab-bar representation, which `tearDown` undoes. Skips when the content area
    /// there is under the two-pane gate, which a 13-inch iPad in landscape never is.
    private func showTheOtherRepresentation() throws {
        let launched = representationName
        let toggle = try XCTUnwrap(navigator.sidebarToggleButton(timeout: 5),
                                   "no sidebar toggle, so the other representation cannot be read [\(launched)]")
        toggle.tap()
        XCTAssertTrue(waitUntil { navigator.sidebarIsExpanded != baselineSidebarExpanded },
                      "the toggle did not change the representation from \(launched)")
        let width = try contentWidth()
        try XCTSkipIf(width < Self.twoPaneGate, """
            In the \(representationName) representation Research's content area is \(Int(width)) pt, under the \
            two-pane gate; the \(launched) representation's reading stands.
            """)
    }

    /// Drags the column to its top and reads the bar's *Research* texts, drags the column up and reads
    /// them again, and returns where one stood still over the column's rows, or `nil` where none did.
    /// Fails at once when the drag did not move the column. Leaves the column at its top again.
    private func titleStoodOverTheColumn(_ moment: String,
                                         file: StaticString = #filePath, line: UInt = #line) throws -> String? {
        let representation = representationName
        let first = row(Self.allAnnotated)
        XCTAssertTrue(first.waitForExistence(timeout: 10),
                      "no All Research Documents row, \(moment) [\(representation)]", file: file, line: line)
        let column = first.frame
        let height = app.windows.firstMatch.frame.height
        // Twice down, to the column's top, where its title rests.
        toTheTop(x: column.midX, height: height)
        let resting = titles(in: snapshotElements())
        let atRest = first.frame.minY
        drag(x: column.midX, fromY: height * 0.7, by: -220)
        // The list settles, and the bar with it.
        Thread.sleep(forTimeInterval: 1)
        let moved = atRest - first.frame.minY
        attachScreenshot("#2244 \(moment), column dragged — \(representation)")
        let elements = snapshotElements()
        let after = titles(in: elements)
        let stood = after.filter { title in
            resting.contains { abs($0.minX - title.minX) < 2 && abs($0.minY - title.minY) < 2 }
        }
        let rows = elements.filter {
            !$0.inNavigationBar && [.cell, .button, .staticText].contains($0.type) && !$0.frame.isEmpty
                && $0.frame.midX >= column.minX && $0.frame.midX <= column.maxX
                && $0.frame.width <= column.width + 40 && $0.label != Self.title
        }
        let under = stood.flatMap { title in
            rows.compactMap { row -> String? in
                let shared = title.intersection(row.frame)
                guard !shared.isNull, shared.width >= 2, shared.height >= 2 else { return nil }
                return "\"\(row.label.isEmpty ? row.identifier : row.label)\" \(Self.describe(row.frame))"
            }
        }
        toTheTop(x: column.midX, height: height)
        let reading = """
            \(moment) [\(representation)]: the first row rose \(Int(moved)) pt; the bar's "\(Self.title)" at rest \
            \(resting.map(Self.describe)), after \(after.map(Self.describe)); column x \(Int(column.minX))–\(Int(column.maxX))
            """
        print("[#2244] \(reading)")
        XCTAssertGreaterThanOrEqual(moved, 60, """
            \(Self.didNotScroll): \(reading). The drag did not move the column, so nothing here was read \
            under scrolled rows.
            """, file: file, line: line)
        guard !under.isEmpty else { return nil }
        return """
            \(Self.overTheRows): \(reading). A "\(Self.title)" stayed where it was while the column's rows \
            scrolled under it, over \(under.count) of them: \(under.prefix(4).joined(separator: "; ")).
            """
    }

    /// The frames of the bar's *Research* texts in a snapshot.
    private func titles(in elements: [Seen]) -> [CGRect] {
        elements.filter {
            $0.inNavigationBar && $0.type == .staticText && $0.label == Self.title && !$0.frame.isEmpty
        }.map(\.frame)
    }

    /// Drags the column down twice, which leaves it at its top.
    private func toTheTop(x: CGFloat, height: CGFloat) {
        for _ in 0..<2 { drag(x: x, fromY: height * 0.3, by: 300) }
        Thread.sleep(forTimeInterval: 1)
    }

    /// One element of a snapshot, with whether it lies inside a navigation bar.
    private struct Seen {
        /// The element's type.
        let type: XCUIElement.ElementType
        /// Its label.
        let label: String
        /// Its identifier.
        let identifier: String
        /// Its frame, in the window.
        let frame: CGRect
        /// Whether a navigation bar holds it.
        let inNavigationBar: Bool
    }

    /// Every element of one snapshot of the app's tree, or none when the snapshot cannot be taken.
    private func snapshotElements() -> [Seen] {
        guard let root = try? app.snapshot() else { return [] }
        var found: [Seen] = []
        var pending: [(snapshot: any XCUIElementSnapshot, inBar: Bool)] = [(root, false)]
        while let next = pending.popLast() {
            let inBar = next.inBar || next.snapshot.elementType == .navigationBar
            found.append(Seen(type: next.snapshot.elementType, label: next.snapshot.label,
                              identifier: next.snapshot.identifier, frame: next.snapshot.frame,
                              inNavigationBar: inBar))
            pending.append(contentsOf: next.snapshot.children.map { ($0, inBar) })
        }
        return found
    }

    /// Drags vertically by `dy` from (`x`, `fromY`), slowly and held at the end, so the list moves by
    /// the drag and does not fling.
    private func drag(x: CGFloat, fromY: CGFloat, by dy: CGFloat) {
        let origin = app.coordinate(withNormalizedOffset: .zero)
        let start = origin.withOffset(CGVector(dx: x, dy: fromY))
        let end = origin.withOffset(CGVector(dx: x, dy: fromY + dy))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.3)
    }

    /// The width the two-pane gate measures, settled.
    private func contentWidth() throws -> CGFloat {
        try XCTUnwrap(navigator.settledContentAreaWidth(logTag: "[#2244] [\(representationName)]"),
                      "Research's content width never settled [\(representationName)]")
    }

    /// A frame as `x,y wxh`, in whole points.
    private static func describe(_ frame: CGRect) -> String {
        "\(Int(frame.minX)),\(Int(frame.minY)) \(Int(frame.width))x\(Int(frame.height))"
    }

    /// The category row with `identifier`.
    private func row(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    /// Which `.sidebarAdaptable` representation is up.
    private var representationName: String {
        navigator.sidebarIsExpanded ? "sidebar" : "floating tab bar"
    }

    /// The detail pane's placeholder, drawn only by the two panes with nothing chosen.
    private var detailPlaceholder: XCUIElement { app.staticTexts["Select a category"].firstMatch }

    /// Attaches a screenshot the reviewer keeps.
    private func attachScreenshot(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// Polls `condition` until it holds or `timeout` passes.
    private func waitUntil(_ timeout: TimeInterval = 10, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if condition() { return true }
            Thread.sleep(forTimeInterval: 0.25)
        }
        return condition()
    }
}

// MARK: - SelectionEditMenuTests

/// A text selection in the iPhone and iPad reader offers the app's own actions at the START of the
/// system edit menu, and no floating selection bar is drawn beside it (#1540).
///
/// ## The defect
/// Until #1540 the reader drew its own dark pill — four colour dots, Excerpt, Look Up, Note — anchored
/// below the selection, on the assumption that UIKit always puts its edit menu above. UIKit puts it below
/// too, and the bar flipped above a selection near the bottom edge, so the system menu sometimes covered
/// the bar. The owner chose (2026-09-29) to put the app's actions into the system menu itself and retire
/// the iOS bar; the Mac keeps its bar.
///
/// ## Seven colors (L207)
/// Since L207 the menu begins with two dots, the colors used last, and *Highlight*, which opens a list of the seven colors by
/// the reader's names for them (the owner's answer 1059). It had a dot for each of four colors, which filled an iPhone's row. A
/// highlight's own card, which a tap on it opens, moves it to another color and takes it off (answer 1063).
///
/// ## Oracles
/// - `app.menuItems` is the edit menu's own accessibility tree — the names VoiceOver reads. Its row
///   shows what fits (with four dots, on iOS 26.5 and 27.0, those and Excerpt on an iPhone 17, and Look
///   Up in NARA too on an iPad Pro 13-inch) and ends in › (`Forward` under iOS 26.5, `Next Page` under
///   27.0), which opens the whole menu as a list of buttons. The row must open with the app's items in
///   the decision's order, and the list must hold all six first, under their spoken names, with Copy
///   after them.
/// - The retired bar drew its dots and verbs as BUTTONS named "Highlight Yellow", "Look Up" and so on. A
///   button of one of those names on screen while the menu is up is the bar, and fails.
/// - A highlight is observed where a reader would find it: back on the Research root, whose "By
///   Highlight" section lists a colour only while the store holds a highlight of it (the UI-test store is
///   in memory, so every launch starts with none).
/// - Look Up in NARA is observed in the sheet it opens: "Look Up in NARA Catalog", with the selected
///   word in its query field. Excerpt and Note are observed the same way, in the sheets they open:
///   "Add Excerpt to Collection" and "New Research Note".
/// - That the selection is CLEARED after an item is chosen is not observable here: UIKit dismisses an
///   edit menu whenever one of its items is chosen, whether or not the page's selection survives, so
///   a menu that goes away proves nothing about the selection. `SelectionEditMenuItemTests` pins the
///   clear in the unit target, through the real selection bridge.
///
/// ## Fixture
/// The same as `ResearchReadingDepthTests`: the seeded note sits on `d1` of the seeded volume, whose
/// body reads "Synthetic UI-test content for frus1961-63v06, document 1.", so the row opens a real
/// document with text to select. The suite long-presses the first word, "Synthetic", which lies inside
/// one text node and so has document offsets: a press at the middle of the two-line paragraph on an
/// iPhone 17 selected something with none, and the menu offered only Look Up in NARA and Note. The
/// press is held 3 s, and a tap follows it when it raises no menu, for the reasons below.
///
/// ## Under iOS 27.0
/// Measured 2026-11-16 on iPhone 17 and iPad Pro 13-inch (M5), iOS 27.0. XCTest's long press selects
/// the word, and the edit menu comes only when the selection has landed before the press lifts: one
/// that lands after it leaves the word selected, its handles drawn, with no menu, and a long press
/// over that selection raises none either. The 1.2 s press this suite made until then lifted too soon
/// on the iPhone 17 in all six runs, 12 s after the page rendered as at 1 s, so every test failed on
/// "On screen: []", on `v2`'s code too; held 2 s or 3 s it raised the menu in 3 of 3 runs each, the
/// lookup opening on "Synthetic". A 3 s press still lifted too soon in 1 of 14 tries on the iPhone and
/// 2 of 19 on the iPad, each on a slow page (the three lookups of the paragraph XCTest makes as it
/// presses took 3.2 to 6.7 s each, against 1.4 to 3.1 s where it raised the menu), and pressing again
/// did not help. A tap on the selected word did: after a 1.2 s press had left the word selected with
/// no menu, a 3 s press raised none and the tap raised the whole menu, the lookup opening on
/// "Synthetic" (3 of 3 runs, on both devices). A long press of 1.2 s by hand (L19, the simulator
/// control tool, #1919) raises the menu, so the app's menu stands. The menu's › is `Next Page` under
/// 27.0, which the suite's `Forward` did not find.
///
/// ## Where it fails
/// Measured on iPhone 17 and iPad Pro 13-inch (M5), both iOS 26.5: before #1540 the first three tests
/// fail on each (the menu read Copy, Find Selection, Look Up — and Translate on the iPad — beside the
/// bar's buttons). The fourth, `testExcerptAndNoteFromTheEditMenuOpenTheirSheets`, was added in review
/// round 1 and measured against the reader's Excerpt and Note branches swapped instead; it failed on
/// iPhone 17, naming the sheet Excerpt opened. The first test's check that the menu's first page
/// OPENS with "Highlight Yellow" was measured against an extra item put ahead of the app's, on the
/// same device: the row read ["Probe", "Highlight Yellow", …], and the check before it, which reads
/// only the app's items, passed.
///
/// ## Running it
/// The suite lives in this file but is not `ResearchReadingStaysInTabTests`, so
/// `-only-testing FRUSExplorerUITests/ResearchReadingStaysInTabTests` runs none of it: name
/// `FRUSExplorerUITests/SelectionEditMenuTests`. Run it on an iPhone AND an iPad — the menu pages
/// differently on each, so Look Up in NARA is in the row on one and behind › on the other (see
/// `CLAUDE.md`).
///
/// Version history:
///   1.0 — #1540: initial implementation
///   1.1 — #1540 review round 1: Excerpt and Note are driven to their sheets; the first page must open
///          with the app's first item; the colour test no longer claims to see the selection cleared
///   1.2 — 2026-11-16: the press is held 3 s and followed by a tap on the word when it raises no
///          menu, and the menu's › is found as `Next Page` too, so the suite runs under iOS 27.0
///   1.3 — L207: two dots and *Highlight* where there were four dots; a color chosen from the list, moved to another on its
///          highlight's card and taken off there; and a color's name, given in Settings, in the menu and in Research, where
///          *Rename* changes it
///   1.4 — 2027-01-01 (row L201): the list behind › names each dot by its color from iOS 27 on, which L207 gave it after this
///          suite's last run
@MainActor
final class SelectionEditMenuTests: XCTestCase {
    /// Resolves tab destinations across every representation, including the floating iPad bar when
    /// it has paged a tab off screen.
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    private var app: XCUIApplication!

    /// The app's items, under their spoken names, in the order of #1540's decision and the owner's answer 1059, for a reader
    /// who has highlighted nothing yet: a new launch has no highlight.
    private static let appItems = ["Highlight Yellow", "Highlight Green", "Highlight", "Excerpt", "Look Up in NARA", "Note"]

    /// What *Highlight* lists.
    private static let colors = ["Yellow", "Green", "Blue", "Pink", "Purple", "Teal", "Gray"]

    /// The app's items as the list behind › names them. From iOS 27 on a dot has its color's name for a subtitle, which the list
    /// shows beside it, and the item goes by that name there (L207).
    private static var listedItems: [String] {
        if #available(iOS 27.0, *) { Array(colors.prefix(2)) + appItems.dropFirst(2) } else { appItems }
    }

    /// The word the suite selects: the first of the fixture's body.
    private static let selectedWord = "Synthetic"

    /// How long the suite holds its press on the word, in seconds. Under iOS 27.0 a press of 1.2 s
    /// (this suite's until 2026-11-16) selects the word and raises no edit menu; 2 s raised it on an
    /// iPhone 17 in 3 of 3 runs, and 3 s leaves a second to spare (see the suite's notes).
    private static let pressDuration: TimeInterval = 3

    /// How many presses ``selectTheFirstWord()`` makes, each followed by a tap when it raises no menu,
    /// before it leaves the tests to report no menu (see the suite's notes).
    private static let pressAttempts = 3

    /// The names UIKit gives the edit menu's page-turn button (›): `Forward` under iOS 26.5, `Next
    /// Page` under iOS 27.0. Matched exactly, since the app's own results pager is "Next page".
    private static let pageTurnNames = ["Forward", "Next Page"]

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_VOLUME"] = "frus1961-63v06"
        app.launchEnvironment["FRUS_UI_TEST_SEED_NOTE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_NOTE_DOCUMENT"] = "d1"
        // The rail closed and the mode pinned to `rememberLast`, so this suite writes no reading
        // preference (see ResearchReadingDepthTests' note on it).
        app.launchArguments = UITestLaunch.arguments() + [
            "-frus.document.researchPanel.visible", "NO",
            "-frus.reading.defaultMode", "rememberLast"]
        app.launch()
    }

    override func tearDown() async throws {
        // The sheet tests close their own sheets; this catches a lookup a failure left open. It does
        // not press the excerpt picker's Cancel or the composer's Discard, but those sheets are the
        // reader's `activeSheet`, plain view state that no launch restores.
        UITestPresentation.dismissAnyPresentation(in: app)
        XCUIDevice.shared.orientation = .portrait
        app = nil
    }

    /// The app's actions open the edit menu under their spoken names, Copy follows them, and the bar
    /// is gone.
    func testTheEditMenuLeadsWithTheReadersActions() throws {
        try openTheSeededDocument()
        selectTheFirstWord()

        XCTAssertTrue(app.menuItems["Highlight Yellow"].waitForExistence(timeout: 8), """
            #1540: the edit menu does not open with "Highlight Yellow". On screen: \(pageLabels()). \
            Buttons named like the retired bar's: \(barButtonLabels()).
            """)
        attachScreenshot("Edit menu, first page")
        XCTAssertTrue(barButtonLabels().isEmpty, """
            #1540: the retired floating selection bar is still drawn beside the edit menu: \
            \(barButtonLabels())
            """)

        let firstPage = pageLabels()
        let leading = Array(firstPage.prefix { Self.appItems.contains($0) })
        XCTAssertEqual(leading, Array(Self.appItems.prefix(leading.count)),
                       "#1540: the app's actions on the menu's first page are out of order: \(firstPage)")
        // The check above compares an empty prefix with an empty prefix when the row opens with
        // anything else, so the row's first item is asked for by name.
        XCTAssertEqual(firstPage.first, Self.appItems.first,
                       "#1540: the menu's first page does not open with the app's actions: \(firstPage)")

        let expected = forward.exists && forward.isHittable ? Self.listedItems : Self.appItems
        let items = wholeMenu()
        print("[#1540] edit menu: first page \(firstPage); whole menu \(items)")
        XCTAssertEqual(Array(items.prefix(expected.count)), expected,
                       "#1540: the app's actions do not open the menu, in order. Whole menu: \(items)")
        let copy = try XCTUnwrap(items.firstIndex(of: "Copy"),
                                 "the system menu's Copy is missing. Whole menu: \(items)")
        XCTAssertGreaterThanOrEqual(copy, Self.appItems.count,
                                    "#1540: Copy comes before one of the app's actions. Whole menu: \(items)")
        attachScreenshot("Edit menu, whole")
    }

    /// Choosing a colour from the menu makes a highlight.
    ///
    /// The menu going away after the tap is UIKit's doing, not the app's: it does not show that the
    /// selection was cleared (see the suite's oracles).
    func testAColourFromTheEditMenuMakesAHighlight() throws {
        try openTheSeededDocument()
        selectTheFirstWord()

        let yellow = app.menuItems["Highlight Yellow"]
        XCTAssertTrue(yellow.waitForExistence(timeout: 8),
                      "#1540: the edit menu has no \"Highlight Yellow\" item. On screen: \(pageLabels())")
        yellow.tap()
        XCTAssertTrue(waitUntil(5) { app.menuItems.count == 0 },
                      "The menu stayed up after a colour was chosen: \(pageLabels())")
        attachScreenshot("After Highlight Yellow")

        // Back to the Research root, where a highlight adds a row under "By Highlight".
        goBackToTheResearchRoot()
        XCTAssertTrue(researchRow("Yellow").waitForExistence(timeout: 10), """
            #1540: no Yellow row under By Highlight on the Research root, so the menu's colour made no \
            highlight.
            """)
    }

    /// *Highlight* opens the list of the seven colors, and the highlight's own card moves it to another and takes it off
    /// (L207, the owner's answers 1059 and 1063). Each tap that opens the card is on the word itself, so what it opens says
    /// that the page paints the highlight in the color chosen last.
    func testAColorFromTheListIsMovedAndTakenOffOnItsCard() throws {
        try openTheSeededDocument()
        selectTheFirstWord()
        chooseFromTheMenu("Highlight")
        XCTAssertTrue(waitUntil(8) { listed("Purple") != nil },
                      "L207: Highlight opened no list with Purple in it. On screen: \(pageLabels()), \(listLabels())")
        XCTAssertEqual(Self.colors.filter { listed($0) == nil }, [], "L207: the list lacks a color. It has: \(listLabels())")
        attachScreenshot("Highlight, its list")
        try XCTUnwrap(listed("Purple")).tap()
        XCTAssertTrue(waitUntil(5) { app.menuItems.count == 0 }, "The menu stayed up after a color was chosen: \(pageLabels())")

        let purple = app.buttons["reader.highlight.color.purple"], teal = app.buttons["reader.highlight.color.teal"]
        tapTheFirstWord()
        XCTAssertTrue(purple.waitForExistence(timeout: 8), "L207: a tap on the highlight opened no card with the colors in it")
        XCTAssertTrue(purple.isSelected && !teal.isSelected, "L207: the card's ring isn't around the highlight's own color")
        XCTAssertTrue(app.staticTexts["Purple"].exists, "L207: the card doesn't say the highlight's color")
        attachScreenshot("A highlight's card")
        teal.tap()
        XCTAssertTrue(waitUntil(5) { !teal.exists }, "L207: the card stayed up after a color was chosen")
        attachScreenshot("Moved to teal")

        tapTheFirstWord()
        XCTAssertTrue(teal.waitForExistence(timeout: 8), "L207: a tap on the moved highlight opened no card")
        XCTAssertTrue(teal.isSelected && !purple.isSelected, "L207: the highlight wasn't moved to the color chosen on its card")
        app.buttons["reader.highlight.remove"].tap()
        XCTAssertTrue(waitUntil(5) { !teal.exists }, "L207: the card stayed up after Remove Highlight")

        tapTheFirstWord()
        XCTAssertFalse(teal.waitForExistence(timeout: 3), "L207: Remove Highlight left the highlight on the page")
        attachScreenshot("Taken off")
    }

    /// A name given to a color in Settings is what the menu and Research call it, and *Rename* on its row in Research changes
    /// it (L207, the owner's answers 1061 and 1064).
    func testANameGivenToAColorIsWhatTheMenuAndResearchSay() throws {
        XCTAssertTrue(navigator.select(.settings).tapped, "Settings could not be opened")
        let page = app.staticTexts.matching(NSPredicate(format: "label == 'Highlight Colors'")).firstMatch
        for _ in 0..<8 where !(page.exists && page.isHittable) {
            app.swipeUp(velocity: .slow)
            Thread.sleep(forTimeInterval: 0.4)
        }
        XCTAssertTrue(page.waitForExistence(timeout: 5), "L207: Settings lists no Highlight Colors")
        page.tap()
        let field = app.textFields["settings.highlightColors.yellow"]
        XCTAssertTrue(field.waitForExistence(timeout: 10), "L207: Highlight Colors has no field for yellow")
        field.tap()
        field.typeText("Policy\n")
        attachScreenshot("Highlight Colors")

        try openTheSeededDocument()
        selectTheFirstWord()
        let named = app.menuItems["Highlight as Policy, yellow"]
        XCTAssertTrue(named.waitForExistence(timeout: 8),
                      "L207: the menu doesn't call yellow by its new name. On screen: \(pageLabels())")
        named.tap()
        goBackToTheResearchRoot()
        XCTAssertTrue(researchRow("Policy").waitForExistence(timeout: 10), "L207: Research doesn't list the color by its new name")
        attachScreenshot("Research, by the reader's name")

        researchRow("Policy").press(forDuration: 1.2)
        let rename = app.buttons["Rename"].firstMatch
        XCTAssertTrue(rename.waitForExistence(timeout: 8), "L207: the color's row in Research has no Rename")
        rename.tap()
        let name = app.alerts.textFields.firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 8), "L207: Rename asked for no name")
        XCTAssertEqual(name.value as? String, "Policy", "L207: the field doesn't start with the name the color has")
        attachScreenshot("Rename")
        // At the field's end, then one delete per character: the cursor lands where the tap does.
        name.coordinate(withNormalizedOffset: CGVector(dx: 0.97, dy: 0.5)).tap()
        name.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 8) + "People")
        app.alerts.buttons["Save"].firstMatch.tap()
        XCTAssertTrue(researchRow("People").waitForExistence(timeout: 10), "L207: Research doesn't show the name that Rename was given")
        XCTAssertFalse(researchRow("Policy").exists, "L207: the old name is still listed")
    }

    /// Look Up in NARA opens the NARA lookup with the selected word as its query.
    func testLookUpInNARAOpensTheLookupWithTheSelection() throws {
        try openTheSeededDocument()
        selectTheFirstWord()

        XCTAssertTrue(app.menuItems["Highlight Yellow"].waitForExistence(timeout: 8),
                      "#1540: the edit menu does not open with the app's actions. On screen: \(pageLabels())")
        var lookUp = app.menuItems["Look Up in NARA"]
        if !(lookUp.exists && lookUp.isHittable), forward.exists {
            // Behind the menu's ›, which opens the whole menu as a list of buttons.
            forward.tap()
            Thread.sleep(forTimeInterval: 0.5)
            lookUp = app.cells.buttons["Look Up in NARA"].firstMatch
        }
        XCTAssertTrue(lookUp.exists && lookUp.isHittable,
                      "#1540: no \"Look Up in NARA\" in the edit menu. Whole menu: \(listLabels())")
        lookUp.tap()

        let sheet = app.navigationBars["Look Up in NARA Catalog"]
        XCTAssertTrue(sheet.waitForExistence(timeout: 10),
                      "Look Up in NARA did not open the NARA Catalog lookup")
        let query = app.textFields.matching(
            NSPredicate(format: "value == %@", Self.selectedWord)).firstMatch
        XCTAssertTrue(query.waitForExistence(timeout: 5), """
            The lookup did not open on the selected word "\(Self.selectedWord)". Text fields: \
            \(app.textFields.allElementsBoundByIndex.map { $0.value as? String ?? "" })
            """)
        attachScreenshot("Look Up in NARA")
        app.navigationBars["Look Up in NARA Catalog"].buttons["Close"].tap()
        XCTAssertTrue(waitUntil(5) { !sheet.exists }, "the lookup's Close did not close it")
    }

    /// Excerpt opens the collection picker for an excerpt of the selection, and Note opens the note
    /// composer: the reader's other two branches for a chosen item (`DocumentView.performSelectionVerb`).
    func testExcerptAndNoteFromTheEditMenuOpenTheirSheets() throws {
        try openTheSeededDocument()

        selectTheFirstWord()
        chooseFromTheMenu("Excerpt")
        let picker = app.navigationBars["Add Excerpt to Collection"]
        XCTAssertTrue(picker.waitForExistence(timeout: 10), """
            #1540: Excerpt did not open the collection picker for an excerpt. Navigation bars: \
            \(navigationBarNames())
            """)
        attachScreenshot("Excerpt")
        picker.buttons["Cancel"].tap()
        XCTAssertTrue(waitUntil(5) { !picker.exists }, "the picker's Cancel did not close it")

        selectTheFirstWord()
        chooseFromTheMenu("Note")
        let composer = app.navigationBars["New Research Note"]
        XCTAssertTrue(composer.waitForExistence(timeout: 10), """
            #1540: Note did not open the note composer. Navigation bars: \(navigationBarNames())
            """)
        attachScreenshot("Note")
        composer.buttons["Discard"].tap()
        XCTAssertTrue(waitUntil(5) { !composer.exists }, "the composer's Discard did not close it")
    }

    // MARK: - Steps

    /// Goes back from the document to the Research root, which lists the colors.
    private func goBackToTheResearchRoot() {
        for _ in 0..<3 where backButton.exists {
            backButton.tap()
            Thread.sleep(forTimeInterval: 1)
        }
    }

    /// The Research root's row for the color called `name`.
    private func researchRow(_ name: String) -> XCUIElement {
        app.cells.containing(NSPredicate(format: "label CONTAINS %@", name)).firstMatch
    }

    /// The item called `name` in the list that *Highlight* opens, or `nil` until it can be tapped. A list is drawn as cells with
    /// a button in each where it stands alone, and as menu items where it takes the row's place.
    private func listed(_ name: String) -> XCUIElement? {
        [app.cells.buttons[name], app.buttons[name], app.menuItems[name]].map(\.firstMatch).first { $0.exists && $0.isHittable }
    }

    /// Taps the body's first word once, as a reader does to see what its highlight is.
    private func tapTheFirstWord() {
        // Two taps close together are a double tap, which selects the word.
        Thread.sleep(forTimeInterval: 1)
        app.webViews.firstMatch.staticTexts
            .matching(NSPredicate(format: "label CONTAINS %@", Self.selectedWord)).firstMatch
            .coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 30, dy: 10)).tap()
    }

    /// Chooses the item named `name` from the edit menu: from its row when the row shows it, else
    /// from the list the menu's › opens.
    private func chooseFromTheMenu(_ name: String) {
        XCTAssertTrue(app.menuItems["Highlight Yellow"].waitForExistence(timeout: 8),
                      "#1540: the edit menu does not open with the app's actions. On screen: \(pageLabels())")
        var item = app.menuItems[name]
        if !(item.exists && item.isHittable), forward.exists {
            forward.tap()
            Thread.sleep(forTimeInterval: 0.5)
            item = app.cells.buttons[name].firstMatch
        }
        XCTAssertTrue(item.exists && item.isHittable,
                      "#1540: no \"\(name)\" in the edit menu. Whole menu: \(listLabels())")
        item.tap()
    }

    /// Opens Research ▸ All Research Documents ▸ the seeded note, which reads the fixture's first document.
    private func openTheSeededDocument() throws {
        guard navigator.select(.research).tapped else { throw XCTestError(.failureWhileWaiting) }
        let category = app.cells.containing(
            NSPredicate(format: "label BEGINSWITH 'All Research Documents'")).firstMatch
        XCTAssertTrue(category.waitForExistence(timeout: 10), "no All Research Documents row")
        category.tap()
        let seeded = app.staticTexts["UI Test Research Note"].firstMatch
        XCTAssertTrue(seeded.waitForExistence(timeout: 10),
                      "the seeded note is not in the list — the seeder did not run or the list did not load")
        seeded.tap()
        XCTAssertTrue(app.navigationBars["UI Test Document One"].waitForExistence(timeout: 15),
                      "the seeded row did not open the fixture's first document")
    }

    /// Long-presses the body's first word, which selects it and raises the edit menu.
    ///
    /// The press lands 30 pt into the paragraph's first line rather than at the element's centre: on
    /// an iPhone the paragraph wraps to two lines, and its centre falls between them. It is held for
    /// ``pressDuration``, since under iOS 27.0 a press of 1.2 s selects the word and raises no menu.
    /// When no menu comes even so, the selection landed after the lift (see the suite's notes), and a
    /// tap on the selected word raises it, as a reader's would; a press that selected nothing is made
    /// again, up to ``pressAttempts`` presses in all. Any menu ends the steps, one without the app's
    /// items included, so the tests' checks still see it.
    private func selectTheFirstWord() {
        let body = app.webViews.firstMatch.staticTexts
            .matching(NSPredicate(format: "label CONTAINS %@", Self.selectedWord)).firstMatch
        XCTAssertTrue(body.waitForExistence(timeout: 20), "the fixture's body text never rendered")
        Thread.sleep(forTimeInterval: 1)
        let word = body.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: 30, dy: 10))
        let menu = app.menuItems.firstMatch
        for press in 1...Self.pressAttempts {
            word.press(forDuration: Self.pressDuration)
            if menu.waitForExistence(timeout: 5) { return }
            print("[SelectionEditMenuTests] press \(press) of \(Self.pressAttempts) raised no edit menu; "
                  + "tapping the word")
            word.tap()
            if menu.waitForExistence(timeout: 5) { return }
            print("[SelectionEditMenuTests] the tap after press \(press) raised no edit menu")
        }
    }

    /// Every item of the menu, in its order.
    ///
    /// A menu with more items than its row holds ends the row with › (``forward``), which opens the
    /// WHOLE menu as a vertical list, each item a button in a cell, from the first item on (measured
    /// on iPhone 17 and iPad Pro 13-inch (M5), under iOS 26.5 and 27.0). With no › the row is the
    /// whole menu.
    private func wholeMenu() -> [String] {
        guard forward.exists && forward.isHittable else { return pageLabels() }
        forward.tap()
        Thread.sleep(forTimeInterval: 0.5)
        return listLabels()
    }

    /// The items of the menu's list, top to bottom: each cell's button.
    private func listLabels() -> [String] {
        app.cells.allElementsBoundByIndex
            .filter { $0.exists && $0.isHittable }
            .sorted { $0.frame.minY < $1.frame.minY }
            .compactMap { cell in
                let button = cell.buttons.firstMatch
                return button.exists ? button.label : nil
            }
    }

    // MARK: - Helpers

    /// The edit-menu items on screen, read in the menu's own order (top to bottom, then leading to
    /// trailing).
    private func pageLabels() -> [String] {
        app.menuItems.allElementsBoundByIndex
            .filter { $0.exists && $0.isHittable }
            .sorted { lhs, rhs in
                abs(lhs.frame.midY - rhs.frame.midY) > 4
                    ? lhs.frame.midY < rhs.frame.midY : lhs.frame.minX < rhs.frame.minX
            }
            .map(\.label)
    }

    /// The menu's page-turn button (›), under either of ``pageTurnNames``.
    ///
    /// The floating tab bar's pager is `Next Page` too (`TabBarNavigator`), so of the buttons so
    /// named the one taken is the one level with the menu's items.
    private var forward: XCUIElement {
        let named = app.buttons.matching(NSPredicate(format: "label IN %@ OR identifier IN %@",
                                                     Self.pageTurnNames, Self.pageTurnNames))
        guard let row = app.menuItems.allElementsBoundByIndex.first(where: { $0.exists })?.frame else {
            return named.firstMatch
        }
        return named.allElementsBoundByIndex
            .first { $0.exists && abs($0.frame.midY - row.midY) < row.height } ?? named.firstMatch
    }

    /// Buttons carrying the retired bar's names. The bar drew each dot and verb as a button; the menu
    /// draws them as menu items.
    private func barButtonLabels() -> [String] {
        (Self.appItems + ["Look Up"]).filter { app.buttons[$0].exists }
    }

    /// The navigation bar's Back button.
    private var backButton: XCUIElement { app.buttons["BackButton"].firstMatch }

    /// The identifiers of the navigation bars on screen, which name the screens and sheets showing.
    private func navigationBarNames() -> [String] {
        app.navigationBars.allElementsBoundByIndex.map(\.identifier)
    }

    /// Attaches a screenshot the reviewer keeps.
    private func attachScreenshot(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// Polls `condition` until it holds or `timeout` passes.
    private func waitUntil(_ timeout: TimeInterval = 10, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if condition() { return true }
            Thread.sleep(forTimeInterval: 0.25)
        }
        return condition()
    }
}

// MARK: - NoteEditorUnsavedChangesTests

/// The note editor loses nothing the reader typed without asking, and deletes a note only once asked
/// (L19, #1919, IPA-2).
///
/// Before L19 the editor was an ordinary sheet: nothing is saved before Save, so a swipe down or
/// Discard closed it and the typed text was gone, and its Delete erased the note at once, where All
/// Notes asks "Delete Note?" first; on an iPad the app then trapped as All Notes' sheet closed.
///
/// ## What each test drives
/// - `testASwipeAsksBeforeLosingTypedText` types into the seeded note, swipes the sheet down, and
///   requires "Discard Changes?" with the editor still open; closes the dialog without discarding and
///   requires the typed words still in the body; on an iPad taps beside the sheet and requires the
///   editor still open with them, since UIKit ignores a touch outside a sheet it holds modal and
///   reports no attempt, so that tap asks nothing and loses nothing; then Discard, which asks too,
///   and Discard Changes, after which the list still shows the note as it was.
/// - `testAnUntouchedNoteClosesOnASwipeAndSaveAsksNothing` swipes an untouched note away (nothing to
///   lose, so no dialog), then types and saves: the editor closes with no dialog and the row reads the
///   saved words. Save is the case the guard must stand aside for.
/// - `testDeleteAsksAsAllNotesDoes` requires All Notes' dialog, its title and message, before the
///   note is deleted, and the note still there after the dialog is closed without deleting; then
///   deletes it through the dialog and requires All Notes empty. On an iPad that last step is where
///   the code before L19 trapped, building the editor again around the deleted note as the sheet
///   closed (iPad Pro 13-inch (M5), iOS 27.0; `ResearchNoteEditorViewModel.readable`).
///
/// ## Fixture and oracles
/// `FRUS_UI_TEST_SEED_NOTE` puts one note, "UI Test Research Note", on a document no fixture holds;
/// All Notes lists it and its row opens the editor, titled "Edit Note". A dialog is read by its title.
/// Under iOS 27.0 each hangs from its button as a popover, on the iPhone as on the iPad, and draws no
/// cancel button, so a tap outside it closes it; where an action sheet draws a cancel button, that
/// button is tapped.
///
/// ## Running it
/// The suite lives in this file but is not `ResearchReadingStaysInTabTests`: name
/// `FRUSExplorerUITests/NoteEditorUnsavedChangesTests`. Run it on an iPhone and an iPad, under iOS 27
/// with the allowance `CLAUDE.md` gives.
///
/// Version history:
///   1.0 — L19 (#1919, IPA-2): initial implementation
///   1.1 — L142 (#2251): a dialog is closed by the dismiss region whose frame is the window's, and the tap
///          beside the sheet is placed from the sheet's frame
@MainActor
final class NoteEditorUnsavedChangesTests: XCTestCase {
    /// Resolves tab destinations across every representation.
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    private var app: XCUIApplication!

    /// `UITestResearchSeeder.noteBody`, repeated because a UI-test target cannot import the app.
    private static let seededBody = "UI Test Research Note"
    /// What the tests type: words the keyboard leaves as they are.
    private static let typed = "Typed in the test"
    /// The editor's navigation title for an existing note.
    private static let editorTitle = "Edit Note"
    /// The dialog that asks before typed text is lost.
    private static let discardTitle = "Discard Changes?"
    /// How long a wait waits: long, for the slow queries `CollectionEditorTitleTests.patience` records.
    private static let patience: TimeInterval = 30

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_NOTE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchArguments = UITestLaunch.arguments(startingOn: .research)
        app.launch()
    }

    override func tearDown() async throws {
        // An editor a failure left open: Discard, and Discard Changes if it asks. The editor is view
        // state no launch restores, but a dialog left up would hold this launch's screen.
        if let app, app.state == .runningForeground, editorBar.exists {
            editorButton("Discard").tap()
            findDialogButton("Discard Changes", within: 3)?.tap()
        }
        XCUIDevice.shared.orientation = .portrait
        app = nil
    }

    /// A swipe asks before the typed words are lost, and on an iPad a tap beside the sheet leaves the
    /// editor open with them; Discard asks too, and Discard Changes leaves the note as it was.
    func testASwipeAsksBeforeLosingTypedText() throws {
        openTheSeededNote()
        typeIntoTheBody()

        swipeTheEditorDown()
        requireTheDiscardDialog("after a swipe down")
        XCTAssertTrue(editorBar.exists, "The swipe closed the editor, and the typed words with it")
        attachScreenshot("Discard Changes? after a swipe")
        try closeTheDialogWithoutChoosing(Self.discardTitle)
        XCTAssertTrue(editorBar.exists, "Closing the dialog closed the editor")
        XCTAssertTrue(bodyHoldsTheTypedWords(), "Closing the dialog lost the typed words: \(bodyText())")

        if UIDevice.current.userInterfaceIdiom == .pad {
            // Beside the form sheet: halfway from the window's left edge to the sheet's, which the centred sheet does
            // not reach. UIKit ignores a touch outside a sheet it holds modal and reports no attempt, so the tap asks
            // nothing and the editor stays with the typed words (measured on the iPad Pro 13-inch (M5), iOS 27.0). A
            // dialog, should a later iOS report the tap, is closed without choosing.
            tapBesideTheSheet()
            Thread.sleep(forTimeInterval: 2)
            attachScreenshot("The editor after a tap beside the sheet")
            if app.staticTexts[Self.discardTitle].exists { try closeTheDialogWithoutChoosing(Self.discardTitle) }
            XCTAssertTrue(editorBar.exists, "A tap beside the sheet closed the editor")
            XCTAssertTrue(bodyHoldsTheTypedWords(), "The tap beside the sheet lost the typed words: \(bodyText())")
        }

        editorButton("Discard").tap()
        requireTheDiscardDialog("after Discard")
        XCTAssertTrue(editorBar.exists, "Discard closed the editor before its dialog was answered")
        try dialogButton("Discard Changes").tap()
        XCTAssertTrue(editorBar.waitForNonExistence(timeout: Self.patience), "Discard Changes left the editor open")
        XCTAssertTrue(app.staticTexts[Self.seededBody].waitForExistence(timeout: Self.patience),
                      "All Notes no longer lists the note as it was. Texts: \(visibleTexts())")
        XCTAssertFalse(listShowsTheTypedWords(), "Discard Changes saved the typed words")
    }

    /// Nothing to lose closes on a swipe; Save closes without asking and keeps the words.
    func testAnUntouchedNoteClosesOnASwipeAndSaveAsksNothing() throws {
        openTheSeededNote()
        swipeTheEditorDown()
        XCTAssertTrue(editorBar.waitForNonExistence(timeout: Self.patience),
                      "A swipe did not close an untouched note's editor")
        XCTAssertFalse(app.staticTexts[Self.discardTitle].exists, "An untouched note asked before closing")

        openTheSeededNote()
        typeIntoTheBody()
        editorButton("Save").tap()
        XCTAssertTrue(editorBar.waitForNonExistence(timeout: Self.patience), "Save left the editor open")
        XCTAssertFalse(app.staticTexts[Self.discardTitle].exists, "Save asked \"\(Self.discardTitle)\"")
        XCTAssertTrue(waitUntil { self.listShowsTheTypedWords() },
                      "After Save, All Notes does not show the typed words. Texts: \(visibleTexts())")
    }

    /// Delete asks All Notes' question, and closing the dialog without deleting keeps the note.
    func testDeleteAsksAsAllNotesDoes() throws {
        openTheSeededNote()
        editorButton("Delete").tap()
        XCTAssertTrue(app.staticTexts["Delete Note?"].waitForExistence(timeout: Self.patience), """
            Delete did not ask "Delete Note?". Texts: \(visibleTexts())
            """)
        XCTAssertTrue(app.staticTexts["This note will be permanently deleted."].exists,
                      "The dialog does not say what All Notes' says. Texts: \(visibleTexts())")
        XCTAssertTrue(editorBar.exists, "Delete closed the editor before its dialog was answered")
        attachScreenshot("Delete Note?")
        try closeTheDialogWithoutChoosing("Delete Note?", cancel: "Cancel")
        XCTAssertTrue(editorBar.exists, "Closing the dialog closed the editor")

        editorButton("Delete").tap()
        try dialogButton("Delete").tap()
        XCTAssertTrue(editorBar.waitForNonExistence(timeout: Self.patience), "Delete left the editor open")
        XCTAssertTrue(app.staticTexts["No Notes"].waitForExistence(timeout: Self.patience),
                      "All Notes still lists the deleted note. Texts: \(visibleTexts())")
    }

    // MARK: - Steps

    /// Research ▸ All Notes ▸ the seeded note, which opens the editor.
    private func openTheSeededNote() {
        if !app.staticTexts[Self.seededBody].exists {
            XCTAssertTrue(navigator.select(.research, resolveTimeout: 15).tapped, "no Research tab")
            let allNotes = app.cells.containing(NSPredicate(format: "label BEGINSWITH 'All Notes'")).firstMatch
            let row = allNotes.exists ? allNotes
                : app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'All Notes'")).firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: Self.patience), "Research has no All Notes row")
            row.tap()
        }
        let seeded = app.staticTexts.matching(
            NSPredicate(format: "label BEGINSWITH %@", Self.seededBody)).firstMatch
        XCTAssertTrue(seeded.waitForExistence(timeout: Self.patience),
                      "All Notes does not list the seeded note. Texts: \(visibleTexts())")
        seeded.tap()
        XCTAssertTrue(editorBar.waitForExistence(timeout: Self.patience), "The note's row did not open its editor")
    }

    /// Types into the note's body, then puts the keyboard away with the formatting bar's Done.
    private func typeIntoTheBody() {
        XCTAssertTrue(noteBody.waitForExistence(timeout: Self.patience), "The editor has no note body")
        noteBody.tap()
        noteBody.typeText(" " + Self.typed)
        let done = app.toolbars.buttons["Done"].firstMatch
        if done.waitForExistence(timeout: 5) { done.tap() }
        XCTAssertTrue(waitUntil { self.bodyHoldsTheTypedWords() }, "The body does not hold the typed words: \(bodyText())")
        Thread.sleep(forTimeInterval: 1)
    }

    /// Drags the sheet down by its navigation bar, far and fast, as a reader closes a sheet.
    private func swipeTheEditorDown() {
        let start = editorBar.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: 600)),
                    withVelocity: .fast, thenHoldForDuration: 0)
        Thread.sleep(forTimeInterval: 1.5)
    }

    /// Requires "Discard Changes?" to be up.
    private func requireTheDiscardDialog(_ when: String) {
        XCTAssertTrue(app.staticTexts[Self.discardTitle].waitForExistence(timeout: Self.patience), """
            No "\(Self.discardTitle)" \(when). Navigation bars: \
            \(app.navigationBars.allElementsBoundByIndex.map(\.identifier)); texts: \(visibleTexts())
            """)
    }

    /// Closes the dialog titled `titled` choosing nothing: its cancel button where an action sheet
    /// draws one, else a tap outside the popover, which is how iOS 27.0 shows it on iPhone and iPad.
    private func closeTheDialogWithoutChoosing(_ titled: String, cancel: String = "Keep Editing") throws {
        let title = app.staticTexts[titled].firstMatch
        let cancelButton = app.sheets.buttons[cancel].firstMatch
        if cancelButton.waitForExistence(timeout: 3) {
            cancelButton.tap()
        } else {
            // The region spans the window. At its left edge and 45% down, the tap falls below a popover
            // hanging from a bar button and above a keyboard the swipe left up: at the foot of the
            // window it met the iPhone 17's keyboard in one run of three (iOS 27.0) and closed nothing.
            // The region is the window's, not the last by index, which under iPadOS 27.2 is three times
            // the window and put this tap off the screen (#2251).
            XCTAssertTrue(UITestPresentation.tapOutsidePopover(in: app, at: CGVector(dx: 0.03, dy: 0.45)),
                          "The dialog has no \(cancel) and no popover to tap outside")
        }
        XCTAssertTrue(title.waitForNonExistence(timeout: Self.patience), "The dialog did not close")
        Thread.sleep(forTimeInterval: 1)
    }

    // MARK: - Queries

    /// The editor's navigation bar.
    private var editorBar: XCUIElement { app.navigationBars[Self.editorTitle] }

    /// Taps beside the editor's form sheet: halfway from the left edge of the window that holds it to the sheet's, at
    /// the window's middle height, placed from the sheet's own bar (#2251, L142). The window's left edge, taken from
    /// `app.windows.firstMatch` until L142, put the tap at (944, 951) under iPadOS 27.2 (R11, iPad Pro 13-inch (M5),
    /// in Windowed Apps), where the 899-point window gives (18, 688), and the checks after it passed whatever it met.
    private func tapBesideTheSheet() {
        let sheet = editorBar.frame
        let window = app.windows.allElementsBoundByIndex.map(\.frame)
            .filter { $0.contains(CGPoint(x: sheet.midX, y: sheet.midY)) }
            .min { $0.width * $0.height < $1.width * $1.height } ?? app.frame
        let gap = sheet.minX - window.minX
        print("[NoteEditorUnsavedChangesTests] beside the sheet: sheet \(sheet), window \(window), "
              + "tap at (\(window.minX + gap / 2), \(window.midY))")
        XCTAssertGreaterThan(gap, 20, "The window leaves no room beside the sheet: sheet \(sheet), window \(window)")
        editorBar.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: -gap / 2, dy: window.midY - sheet.minY)).tap()
    }

    /// The note's body: a rich-text view named for VoiceOver, and the editor's one text view.
    private var noteBody: XCUIElement {
        let named = app.textViews["Research note body"].firstMatch
        return named.exists ? named : app.textViews.firstMatch
    }

    /// The editor's toolbar button `label`, wherever its placement drew it: the navigation bar, or a
    /// toolbar.
    private func editorButton(_ label: String) -> XCUIElement {
        let inBar = editorBar.buttons[label].firstMatch
        if inBar.exists { return inBar }
        let inToolbar = app.toolbars.buttons[label].firstMatch
        return inToolbar.exists ? inToolbar : app.buttons[label].firstMatch
    }

    /// The body's text.
    private func bodyText() -> String { (noteBody.value as? String) ?? "" }

    /// Whether the body holds the typed words.
    private func bodyHoldsTheTypedWords() -> Bool { bodyText().contains(Self.typed) }

    /// Whether a row of All Notes shows the typed words.
    private func listShowsTheTypedWords() -> Bool {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", Self.typed)).count > 0
    }

    /// The open dialog's button `label`, in a popover, an action sheet or an alert, as the system drew it.
    private func dialogButton(_ label: String) throws -> XCUIElement {
        try XCTUnwrap(findDialogButton(label, within: Self.patience),
                      "The dialog offered no \"\(label)\" in a popover, sheet or alert")
    }

    /// The open dialog's button `label`, or `nil` when none appears within `timeout`. Asserts nothing,
    /// so `tearDown` can ask.
    private func findDialogButton(_ label: String, within timeout: TimeInterval) -> XCUIElement? {
        let candidates = [app.popovers.buttons[label], app.sheets.buttons[label], app.alerts.buttons[label]]
        let deadline = Date().addingTimeInterval(timeout)
        repeat {
            if let found = candidates.first(where: { $0.exists }) { return found }
            Thread.sleep(forTimeInterval: 0.25)
        } while Date() < deadline
        return nil
    }

    /// The labels of the texts on screen, for a failure's message.
    private func visibleTexts() -> [String] {
        app.staticTexts.allElementsBoundByIndex.prefix(30).map(\.label).filter { !$0.isEmpty }
    }

    /// Attaches a screenshot the reviewer keeps.
    private func attachScreenshot(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// Polls `condition` until it holds or `timeout` passes.
    private func waitUntil(_ timeout: TimeInterval = NoteEditorUnsavedChangesTests.patience,
                           _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if condition() { return true }
            Thread.sleep(forTimeInterval: 0.25)
        }
        return condition()
    }
}

// MARK: - AllNotesFollowsOtherDevicesTests

/// All Notes, left open, follows a note another device adds and a note another device deletes, with no
/// relaunch (R6a, F4).
///
/// In R6's pass the iPad's All Notes kept listing a note deleted on the Mac until the app was force-quit,
/// and the Mac showed a note the iPad's import brought back only after a restart (X2, X3). The screen
/// fetched a snapshot of its own when it appeared, and drew it in place of the one Research keeps fresh
/// from its live query, so nothing another device did reached it while it was open.
///
/// The test opens Research ▸ All Notes with the seeded note, then has the app add a note and delete the
/// seeded one through a second context on its container, as an iCloud import writes
/// (`FRUS_UI_TEST_NOTES_ON_SIGNAL`, each change on a Darwin signal), and requires the open list to follow
/// each. On the code before R6a it fails at the added note, which the open list never shows.
///
/// **Run it on iPhone 17 and iPad Pro 13-inch (M5)**, `OS=27.0`, allowing 600 s.
///
/// Version history:
///   1.0 — R6a (F4): initial implementation
@MainActor
final class AllNotesFollowsOtherDevicesTests: XCTestCase {
    /// Resolves tab destinations across every representation.
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    private var app: XCUIApplication!

    /// `UITestResearchSeeder.noteBody`, repeated because a UI-test target cannot import the app.
    private static let seededBody = "UI Test Research Note"
    /// `UITestResearchSeeder.otherDeviceNoteBody`.
    private static let otherDeviceBody = "A note from another device"
    /// `UITestBrowseSeams.Signal.addNote`'s name.
    private static let addSignal = "bottsywattsy.FRUS-Explorer.uitest.add-note"
    /// `UITestBrowseSeams.Signal.deleteNote`'s name.
    private static let deleteSignal = "bottsywattsy.FRUS-Explorer.uitest.delete-note"
    /// How long a wait for a launch's screens waits.
    private static let patience: TimeInterval = 30
    /// How long the open list has to follow a change: a CloudKit import reaches Research's query in
    /// well under this on a device, and the seam's save is immediate.
    private static let follow: TimeInterval = 10

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_NOTE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_NOTES_ON_SIGNAL"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchArguments = UITestLaunch.arguments(startingOn: .research)
        app.launch()
    }

    override func tearDown() async throws {
        UITestPresentation.dismissAnyPresentation(in: app)
        app = nil
    }

    func testAllNotesFollowsANoteAddedAndANoteDeletedElsewhere() throws {
        XCTAssertTrue(navigator.select(.research, resolveTimeout: 15).tapped, "no Research tab")
        let allNotes = app.cells.containing(NSPredicate(format: "label BEGINSWITH 'All Notes'")).firstMatch
        let door = allNotes.exists ? allNotes
            : app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'All Notes'")).firstMatch
        XCTAssertTrue(door.waitForExistence(timeout: Self.patience), "Research has no All Notes row")
        door.tap()
        XCTAssertTrue(row(Self.seededBody).waitForExistence(timeout: Self.patience),
                      "All Notes does not list the seeded note. Texts: \(texts())")
        XCTAssertFalse(row(Self.otherDeviceBody).exists, "The other device's note is listed before it was added")

        XCTAssertEqual(notify_post(Self.addSignal), UInt32(NOTIFY_STATUS_OK),
                       "The system refused to post \(Self.addSignal), so no note was added")
        XCTAssertTrue(row(Self.otherDeviceBody).waitForExistence(timeout: Self.follow), """
            All Notes, left open, does not list the note another device added: it draws a snapshot of its own \
            in place of the one Research refreshes (R6, X3). Texts: \(texts())
            """)
        attachScreenshot("All Notes after another device added a note")

        XCTAssertEqual(notify_post(Self.deleteSignal), UInt32(NOTIFY_STATUS_OK),
                       "The system refused to post \(Self.deleteSignal), so no note was deleted")
        XCTAssertTrue(row(Self.seededBody).waitForNonExistence(timeout: Self.follow), """
            All Notes, left open, still lists the note another device deleted (R6, X2). Texts: \(texts())
            """)
        XCTAssertTrue(row(Self.otherDeviceBody).exists, "Deleting one note took the other device's note too")
        attachScreenshot("All Notes after another device deleted a note")
    }

    // MARK: - Steps

    /// The list's row whose text begins with `body`.
    private func row(_ body: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", body)).firstMatch
    }

    private func texts() -> [String] {
        app.staticTexts.allElementsBoundByIndex.prefix(30).map(\.label).filter { !$0.isEmpty }
    }

    private func attachScreenshot(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}

// MARK: - RailAtCompactWidthTests

/// On an iPad at compact width the reader's rail is the iPhone's tap-to-open sheet, and closing it leaves the rail on
/// for the next document read at full width (L19, #1919, IPA-6).
///
/// A document opened from Project Home reads inside a form sheet, which reports a compact width. Before L19 the rail's
/// `.inspector` there showed nothing with its toggle on; toggled off and on it came up as a sheet of its own over the
/// document, and that sheet's closing wrote the stored rail setting off, so the next document opened at full width had
/// no rail (the check of 2026-11-16, iPad Pro 13-inch (M5), iOS 27.0).
///
/// ## What the test drives
/// It opens the seeded note's document from Research at full width and turns the rail on there if it is off, so that
/// the stored setting is on: the setting is read as stored, never pinned by a launch argument, since an argument-domain
/// default cannot be overwritten and would hide the very write this guards against. Then Project Home ▸ Recently Read
/// opens the same document in the form sheet, where no rail may show; a tap on the toggle must open the rail as a sheet,
/// with its tiles; a swipe closes it. Back at full width the document must show its rail column again. Whether the
/// toggle reads on is not asked: on the code before L19 XCUI reported it unselected while it was drawn on, in the run's
/// own screenshot (iPad Pro 13-inch (M5), iOS 27.0).
///
/// ## Narrowing a window (R6a, F8)
/// `testNarrowingTheWindowWithTheRailOpenCrashesNothing` resizes the window by its corner grip, which needs Windowed
/// Apps, and skips, naming the setting, where the window does not narrow. It relaunches with the rail's five sections
/// open, turns to landscape, widens the window and opens the document with its rail column, then narrows the window to
/// its least width (375 pt, which iPadOS centres) and widens it again twelve times, requiring after each that the app
/// runs, the column is back and no sheet is left over the reader. On the code before R6a it fails at narrowing 1 on the
/// iPad Pro 13-inch (M5) under iOS 27.2: an empty form sheet is left over the reader, the sheet SwiftUI made of the open
/// `.inspector` as the width turned compact, which is the host 1.0 (1823) crashed in on the owner's iPad (R6, PD21).
/// That code never crashed in the simulator, in 24 narrowings, so the sheet is what the test sees, not the crash.
///
/// ## A resize under Read (L37, F11)
/// The two tests above launch under *Open Documents In* ▸ Remember Last, which leaves the stored rail setting alone at
/// every open. `testUnderReadAResizeAcrossBrowsesTwoPaneWidthKeepsTheRail` launches under Read, opens the fixture's
/// first document in Browse's two-pane layout, opens its rail, narrows the window to Browse's one-pane stack and widens
/// it to the two-pane layout again: each crossing builds the reader anew, and on the code before L37 each one applied
/// Read again and closed the rail.
/// Then the compilation's second document must open without its rail, since Read still applies when a different
/// document opens. It needs Windowed Apps, as the narrowing test does, and skips without it.
///
/// ## A return to the reader's tab under Read (L109, #2043)
/// `testUnderReadReturningToTheReadersTabKeepsTheRail` launches under Read, widens the window as the Read test does,
/// opens the fixture's first document in Browse, where it must open without its rail, and opens the rail. Then Search
/// is chosen, and Browse again 3 s later, longer than L37's ledger's second: the rail must still be open. The reader's
/// task runs again at each return to the screen, and before L109 it applied Read again unless the ledger read a rebuild.
/// Only a newly opened document takes the setting now; a return, and **Back** to a document (the owner's answer 230),
/// leave the rail as the reader left it. **Back** is not driven here, since no fixture document links to another: the
/// rule is the reader's own (`DocumentView.readerStart`) and Browse's signal (`BrowserViewModel.pathWentBack`), both
/// pinned in the unit target (`RailThroughRebuildTests`, `BrowsePathWentBackTests`).
///
/// ## Turning the page beside the open rail (L197, #2417)
/// `testTheBarTurnsThePageBesideTheOpenRail` opens the seeded note's document with its rail column and presses the bar
/// under the text (`VolumePageBar`): the volume's next document must open in the same place, with the rail still beside it,
/// and the bar must lead back. With the rail closed the bar goes and the page's edges are back. Then it launches with
/// *Edge-Tap Page Turn* off, which takes the edges away and must leave the bar. Before L197 there was no bar, and the edges
/// stay out while the rail is open, so an iPad with no keyboard had to close the rail to turn a page.
///
/// ## Running it
/// iPad only (an iPhone skips): name `FRUSExplorerUITests/RailAtCompactWidthTests` and run it on iPad Pro 13-inch (M5),
/// `OS=27.0`, allowing 600 s, and the narrowing test and the two Read tests on the same iPad under `OS=27.2` in
/// Windowed Apps, allowing 900 s. On the code before L19 the first test fails at that tap, which there turned the stored
/// setting off and opened nothing.
///
/// Version history:
///   1.0 — L19 (#1919, IPA-6): initial implementation
///   1.1 — R6a (F8): `testNarrowingTheWindowWithTheRailOpenCrashesNothing`
///   1.2 — R6a (the Facets check): the corner grip's steps forward to `WindowedAppsGrip`, which
///          `FacetsAtCompactWidthTests` shares
///   1.3 — L37 (F11): `testUnderReadAResizeAcrossBrowsesTwoPaneWidthKeepsTheRail`, and the Browse walk it opens its
///          document by
///   1.4 — L109 (#2043): `testUnderReadReturningToTheReadersTabKeepsTheRail`
///   1.5 — L197 (#2417): `testTheBarTurnsThePageBesideTheOpenRail`, and a tap that the FRUS Research Guide took is made again
@MainActor
final class RailAtCompactWidthTests: XCTestCase {
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    private var app: XCUIApplication!

    /// `UITestProjectSeeder.projectIdString`.
    private static let projectId = "14570000-B4B4-4B4B-8B4B-000000001457"
    /// The fixture's first document.
    private static let documentTitle = "UI Test Document One"
    private static let patience: TimeInterval = 30

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_VOLUME"] = "frus1961-63v06"
        app.launchEnvironment["FRUS_UI_TEST_SEED_NOTE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_NOTE_DOCUMENT"] = "d1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_PROJECT"] = "1"
        // The reading mode as the reader leaves it, so that a document's open writes no rail setting of its own.
        app.launchArguments = UITestLaunch.arguments(startingOn: .research, activeProjectId: Self.projectId)
            + ["-frus.reading.defaultMode", "rememberLast"]
        app.launch()
    }

    override func tearDown() async throws {
        UITestPresentation.dismissAnyPresentation(in: app)
        XCUIDevice.shared.orientation = .portrait
        app = nil
    }

    func testARailClosedInProjectHomesSheetLeavesTheColumnOn() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad only: an iPhone's rail is always a sheet")

        // Full width: the seeded note's document, with its rail column on.
        openTheSeededDocumentFromResearch()
        if !railTiles.waitForExistence(timeout: 5) { try toggleRail() }
        XCTAssertTrue(railTiles.waitForExistence(timeout: Self.patience),
                      "The rail column did not show at full width, so the stored setting is not on")
        attachScreenshot("Full width, rail on")
        goBackToTheResearchRoot()

        // Compact width: the same document in Project Home's form sheet.
        let home = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Project Home")).firstMatch
        XCTAssertTrue(home.waitForExistence(timeout: Self.patience), "Research shows no Project Home row")
        home.tap()
        let visit = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", Self.documentTitle)).firstMatch
        let found = scrollUntilHittable(visit)
        XCTAssertTrue(found, "Project Home's Recently Read does not list \(Self.documentTitle)")
        visit.tap()
        let toggle = app.buttons["researchRailToggle"].firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: Self.patience), "The document in Project Home has no rail toggle")
        Thread.sleep(forTimeInterval: 2)
        attachScreenshot("Project Home's sheet, as it opens")
        // The toggle's state is not read: XCUI's `isSelected` was false on the code before L19 while the toggle was drawn
        // on, so it cannot tell on from off here. The tap below is the guard; there it turned the setting off.
        XCTAssertFalse(railTiles.exists, "The rail opened by itself at compact width")

        toggle.tap()
        XCTAssertTrue(railTiles.waitForExistence(timeout: Self.patience), "The toggle opened no rail at compact width")
        attachScreenshot("Project Home's sheet, rail sheet up")
        // Closed by a swipe on the rail's own header.
        let header = app.staticTexts.matching(NSPredicate(format: "label ==[c] %@", "Research")).firstMatch
        let grip = header.exists ? header : railTiles
        let start = grip.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 0, dy: 700)),
                    withVelocity: .fast, thenHoldForDuration: 0)
        XCTAssertTrue(railTiles.waitForNonExistence(timeout: Self.patience), "A swipe did not close the rail's sheet")

        // Back out of Project Home and read the document at full width again.
        let back = app.buttons["BackButton"].firstMatch
        if back.waitForExistence(timeout: 5) { back.tap() }
        UITestPresentation.dismissAnyPresentation(in: app)
        openTheSeededDocumentFromResearch()
        XCTAssertTrue(railTiles.waitForExistence(timeout: Self.patience), """
            At full width the document opened with no rail column: closing the rail at compact width turned the \
            stored setting off.
            """)
        attachScreenshot("Full width again")
    }

    /// Narrowing a window with a document and its rail column open, and widening it again, crashes nothing (R6a, F8).
    ///
    /// 1.0 (1823) crashed on the owner's iPad as its window narrowed with the rail open, intermittently (R6, PD21), at
    /// SwiftUI's trap for a view reading an `@Environment` value its hierarchy was never given, in the sheet SwiftUI made
    /// of the open inspector. The guard is that sheet: on the code before R6a it was left up, empty, after narrowing 1.
    /// The window is resized by its corner grip, which needs Windowed Apps: a window that does not narrow skips, naming
    /// the setting.
    func testNarrowingTheWindowWithTheRailOpenCrashesNothing() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad only: an iPhone's rail is always a sheet")
        // Every section of the rail open, so that each is built when SwiftUI hosts the rail anew, and landscape, as the
        // owner's iPad was.
        app.terminate()
        app.launchArguments += Self.everySectionOpen
        app.launch()
        XCUIDevice.shared.orientation = .landscapeLeft
        Thread.sleep(forTimeInterval: 1.5)
        // XCUI reports SpringBoard's frame in portrait while the window's frame and the drags are in landscape, so the
        // screen's width is the frame's longer side (measured on the iPad Pro 13-inch (M5) under iOS 27.2).
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard").frame
        let screen = CGRect(x: 0, y: 0, width: max(springboard.width, springboard.height),
                            height: min(springboard.width, springboard.height))
        widenTheWindow(to: screen)
        closeTheGuideIfPresent()
        openTheSeededDocumentFromResearch()
        closeTheGuideIfPresent()
        if !railTiles.waitForExistence(timeout: 5) { try toggleRail() }
        XCTAssertTrue(railTiles.waitForExistence(timeout: Self.patience), """
            The rail column did not show in the widened window, so it is not at regular width and nothing below would \
            narrow it across the rail's change of presentation.
            """)
        attachScreenshot("Widened, rail column on")

        // Three speeds, since the owner saw the crash on some narrowings and not on others. None is fast: a fast corner
        // drag has crashed the simulator's own `backboardd` (the runbook's entry for this suite).
        let speeds: [CGFloat] = [300, 900, 2_000]
        for attempt in 1...Self.narrowings {
            let speed = speeds[(attempt - 1) % speeds.count]
            closeTheGuideIfPresent()
            let wide = app.windows.firstMatch.frame
            dragTheCornerGrip(of: wide, to: CGPoint(x: wide.minX + 120, y: wide.maxY - Self.gripInset), speed: speed)
            Thread.sleep(forTimeInterval: 1)
            XCTAssertEqual(app.state, .runningForeground,
                           "Narrowing \(attempt) of \(Self.narrowings), at \(Int(speed)) pt/s, crashed the app (F8)")
            let narrow = app.windows.firstMatch.frame
            if attempt == 1 {
                attachScreenshot("Narrowed")
                try XCTSkipUnless(narrow.width < wide.width - 200, """
                    The window kept its width (\(Int(wide.width)) pt, then \(Int(narrow.width)) pt), so this simulator \
                    is not in Windowed Apps: set Settings ▸ Multitasking & Gestures ▸ Windowed Apps and run again.
                    """)
            }

            widenTheWindow(to: screen, speed: speed)
            XCTAssertEqual(app.state, .runningForeground,
                           "Widening \(attempt) of \(Self.narrowings), at \(Int(speed)) pt/s, crashed the app (F8)")
            XCTAssertTrue(railTiles.waitForExistence(timeout: Self.patience), """
                After narrowing \(attempt) the widened window shows no rail column: the app was relaunched by the \
                system after a crash, or the narrowing wrote the stored setting off (L19, IPA-6).
                """)
            // The sheet SwiftUI makes of the open inspector as the width turns compact is the host the crash came from.
            // On the code before R6a it was left up after the narrowing, empty, a 580 × 660 pt form sheet over the
            // reader with its dismiss region behind it (iPad Pro 13-inch (M5), iOS 27.2, landscape).
            XCTAssertFalse(app.otherElements["PopoverDismissRegion"].waitForExistence(timeout: 2), """
                After narrowing \(attempt) of \(Self.narrowings) a sheet is left over the widened reader: the \
                inspector was shown as a sheet as the window narrowed (F8).
                """)
        }
        attachScreenshot("Widened again after \(Self.narrowings) narrowings")
    }

    /// Under *Open Documents In* ▸ Read, a resize across Browse's one-pane and two-pane widths keeps the rail the reader
    /// opened, and a different document still opens in Read (L37, F11).
    ///
    /// Browse draws one pane or two by width (`BrowseTwoPaneMetrics.showsDetailPane`), so a resize across that width
    /// builds the reader anew. On the code before L37 the new reader's per-open task applied the setting again, and Read
    /// closed the rail the reader had opened: F11, seen on the owner's iPad during F8's check of 1.0 (1842). The suite's
    /// other tests open under Remember Last, which leaves the rail alone, so they could not see it. The window is resized
    /// by its corner grip, which needs Windowed Apps: a window that does not narrow skips, naming the setting.
    func testUnderReadAResizeAcrossBrowsesTwoPaneWidthKeepsTheRail() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad only: an iPhone's rail is always a sheet")
        try resizeAcrossBrowsesTwoPaneWidth(underMode: "read")
    }

    /// #2043 (L109): under *Open Documents In* ▸ Read, a rail the reader opened stays open when the reader's tab is left
    /// and chosen again. The reader's per-open task runs again each time it comes back to the screen, and before L109 it
    /// took a return seconds later for an open, which L37's ledger tells from a rebuild only within its second, and
    /// applied Read again: measured on L37's code, iPad Pro 13-inch (M5) under iOS 27.2, the fixture's document in
    /// Browse, its rail opened, Search chosen, and Browse chosen again 3 s later. The document must open without its rail
    /// first, so that Read is shown in force. In Windowed Apps the window is widened first, as the Read test widens it,
    /// so that the rail is the reader's column and not the sheet a compact width draws, which would cover the tab bar.
    func testUnderReadReturningToTheReadersTabKeepsTheRail() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad only: an iPhone's rail is always a sheet")
        app.terminate()
        app.launchArguments = UITestLaunch.arguments(startingOn: .browse, activeProjectId: Self.projectId)
            + ["-frus.reading.defaultMode", "read", "-frus.filterDownloadedOnly", "YES"]
        app.launch()
        XCUIDevice.shared.orientation = .landscapeLeft
        Thread.sleep(forTimeInterval: 1.5)
        widenTheWindow(to: WindowedAppsGrip.landscapeScreen)
        closeTheGuideIfPresent()
        let window = app.windows.firstMatch.frame
        try XCTSkipUnless(window.width >= Self.browseTwoPaneWindowWidth, """
            The window is \(Int(window.width)) pt, under the \(Int(Self.browseTwoPaneWindowWidth)) pt that is sure of \
            Browse's two-pane layout and the rail's column: run on the iPad Pro 13-inch (M5), which this test turns to \
            landscape.
            """)

        // Read in force: the document opens without its rail, and its toggle opens it.
        openTheFixtureDocumentInBrowse(Self.documentTitle)
        XCTAssertFalse(railTiles.waitForExistence(timeout: 3), "Under Read the document opened with its rail")
        try toggleRail()
        XCTAssertTrue(railTiles.waitForExistence(timeout: Self.patience), "The rail's toggle opened no rail")
        attachScreenshot("Browse, the rail opened")

        // Another tab, for longer than the ledger's second, and back to the reader's.
        XCTAssertTrue(navigator.select(.search, resolveTimeout: 15).tapped, "no Search tab")
        Thread.sleep(forTimeInterval: 3)
        XCTAssertTrue(navigator.select(.browse, resolveTimeout: 15).tapped, "no Browse tab to come back to")
        XCTAssertTrue(app.navigationBars[Self.documentTitle].waitForExistence(timeout: Self.patience),
                      "Back in Browse, the reader no longer shows \(Self.documentTitle)")
        // The task writes the rail after an await, so it is given time to run before the rail is read.
        Thread.sleep(forTimeInterval: 3)
        let kept = railTiles.exists
        attachScreenshot(kept ? "Browse again, the rail kept" : "Browse again, the rail closed")
        // The stored setting back on before the verdict, which the suite's other tests and `AuxWindowCloseTests` need.
        if !kept { try toggleRail() }
        XCTAssertTrue(kept, """
            Back in Browse's tab, the rail the reader opened is closed: the reader's return to the screen applied \
            Open Documents In ▸ Read again, as an open (#2043).
            """)
    }

    /// #2417 (L197): with the rail beside the document, a bar under the text turns to the volume's next document and back.
    func testTheBarTurnsThePageBesideTheOpenRail() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad only: an iPhone's rail is always a sheet")
        let next = app.buttons["document.pageBar.next"].firstMatch
        let previous = app.buttons["document.pageBar.previous"].firstMatch
        let edge = app.buttons["Next document"].firstMatch

        openTheSeededDocumentFromResearch()
        closeTheGuideIfPresent()
        if !railTiles.waitForExistence(timeout: 5) { try toggleRail() }
        XCTAssertTrue(railTiles.waitForExistence(timeout: Self.patience), "The document has no rail beside it")
        XCTAssertTrue(next.waitForExistence(timeout: Self.patience), """
            With the rail beside the document nothing on the screen turns the page (#2417). Buttons: \
            \(app.buttons.allElementsBoundByIndex.map(\.label))
            """)
        XCTAssertEqual(next.label, "Doc 2", "The bar's button doesn't name the page it turns to")
        XCTAssertFalse(edge.exists, "The page's edges are live beside the open rail, where a touch while selecting turns the page")
        attachScreenshot("The bar beside the open rail")

        next.tap()
        XCTAssertTrue(app.navigationBars[Self.secondDocumentTitle].waitForExistence(timeout: Self.patience),
                      "The bar's button didn't turn to the volume's next document")
        XCTAssertTrue(railTiles.waitForExistence(timeout: 10), "Turning the page closed the rail")
        XCTAssertTrue(previous.waitForExistence(timeout: Self.patience), "The second document's bar has no way back")
        XCTAssertEqual(previous.label, "Doc 1")
        attachScreenshot("The next document, the rail still open")
        previous.tap()
        XCTAssertTrue(app.navigationBars[Self.documentTitle].waitForExistence(timeout: Self.patience),
                      "The bar didn't turn back to the first document")

        try toggleRail()
        XCTAssertTrue(edge.waitForExistence(timeout: Self.patience), "With the rail closed the page's edges aren't back")
        XCTAssertFalse(next.exists, "The bar stays although the edges are back")
        // The stored setting back on, which the suite's other tests and `AuxWindowCloseTests` need.
        try toggleRail()
        XCTAssertTrue(next.waitForExistence(timeout: Self.patience))

        // The setting that turns the edges off is there for a touch by accident, which can't press a button.
        app.terminate()
        app.launchArguments += ["-frus.reading.edgeTapNavigation", "NO"]
        app.launch()
        openTheSeededDocumentFromResearch()
        XCTAssertTrue(next.waitForExistence(timeout: Self.patience), "Edge-Tap Page Turn, turned off, took the bar as well")
    }

    /// Opens the fixture's first document in Browse's two-pane layout under `mode`, opens its rail, narrows the window to
    /// Browse's one-pane stack and widens it to the two-pane layout again, and requires the rail still open; under Read,
    /// also that the document opened without its rail and that the compilation's second document opens without it. It
    /// leaves the stored rail setting on, as the suite's other tests and `AuxWindowCloseTests` need it.
    ///
    /// - Parameter mode: The `frus.reading.defaultMode` the app is launched with, as stored (`read`, `research` or
    ///   `rememberLast`). L37's confirmation ran it under `rememberLast` on the code before L37, where the rail stayed.
    private func resizeAcrossBrowsesTwoPaneWidth(underMode mode: String) throws {
        app.terminate()
        app.launchArguments = UITestLaunch.arguments(startingOn: .browse, activeProjectId: Self.projectId)
            + ["-frus.reading.defaultMode", mode, "-frus.filterDownloadedOnly", "YES"]
        app.launch()
        XCUIDevice.shared.orientation = .landscapeLeft
        Thread.sleep(forTimeInterval: 1.5)
        let screen = WindowedAppsGrip.landscapeScreen
        widenTheWindow(to: screen)
        closeTheGuideIfPresent()
        let wide = app.windows.firstMatch.frame
        try XCTSkipUnless(wide.width >= Self.browseTwoPaneWindowWidth, """
            The widened window is \(Int(wide.width)) pt, under the \(Int(Self.browseTwoPaneWindowWidth)) pt that is \
            sure of Browse's two-pane layout beside the tab sidebar: run on the iPad Pro 13-inch (M5), which this test \
            turns to landscape.
            """)

        // The two-pane layout: the document, with its rail opened by its toggle. Below 1,100 pt of content the layout
        // gives up its list pane beside a document (`BrowseTwoPaneMetrics.showsListPane`), so the reader may fill it.
        openTheFixtureDocumentInBrowse(Self.documentTitle)
        let readApplies = mode == "read"
        if readApplies {
            XCTAssertFalse(railTiles.waitForExistence(timeout: 3), "Under Read the document opened with its rail")
        }
        if !railTiles.waitForExistence(timeout: 3) { try toggleRail() }
        XCTAssertTrue(railTiles.waitForExistence(timeout: Self.patience),
                      "The rail's toggle opened no rail column in Browse's two-pane layout")
        attachScreenshot("Two-pane layout, rail open")

        // One pane: the window at its least width, where Browse draws its stack and builds the reader anew.
        closeTheGuideIfPresent()
        WindowedAppsGrip.narrow(app, speed: 900)
        Thread.sleep(forTimeInterval: 1.5)
        let narrow = app.windows.firstMatch.frame
        attachScreenshot("One pane")
        try XCTSkipUnless(narrow.width < Self.browseTwoPaneGate, """
            The window kept \(Int(narrow.width)) pt of its \(Int(wide.width)), over Browse's \
            \(Int(Self.browseTwoPaneGate)) pt two-pane gate, so this simulator is not in Windowed Apps: set Settings ▸ \
            Multitasking & Gestures ▸ Windowed Apps and run again.
            """)
        XCTAssertEqual(app.state, .runningForeground, "Narrowing the window crashed the app")

        // The two-pane layout again: the reader built anew a second time, which must keep the rail as the reader left it.
        widenTheWindow(to: screen, speed: 900)
        closeTheGuideIfPresent()
        XCTAssertTrue(app.navigationBars[Self.documentTitle].waitForExistence(timeout: Self.patience),
                      "After the resize Browse no longer shows \(Self.documentTitle)")
        XCTAssertTrue(railTiles.waitForExistence(timeout: Self.patience), """
            After the window crossed Browse's two-pane width and back, the rail the reader opened is closed: the reader \
            built anew applied Open Documents In ▸ \(mode) again (F11).
            """)
        attachScreenshot("Two-pane layout again, rail kept")

        // A different document: under Read it opens without its rail, since the setting applies to every open.
        if readApplies {
            let back = app.buttons.matching(NSPredicate(format: "label == %@", "Back")).firstMatch
            XCTAssertTrue(back.waitForExistence(timeout: Self.patience),
                          "Browse's detail pane shows no Back beside the document")
            back.tap()
            openRow(containing: Self.secondDocumentTitle, "the compilation's second document")
            XCTAssertTrue(app.navigationBars[Self.secondDocumentTitle].waitForExistence(timeout: Self.patience),
                          "The second document's row did not open it")
            XCTAssertTrue(app.buttons["researchRailToggle"].firstMatch.waitForExistence(timeout: Self.patience),
                          "The second document's reader has no rail toggle")
            Thread.sleep(forTimeInterval: 2)
            XCTAssertFalse(railTiles.exists, """
                The second document opened with the rail the first one had open: Open Documents In ▸ Read is not applied \
                when a different document opens.
                """)
            attachScreenshot("The second document, in Read")
            // The stored setting back on.
            try toggleRail()
            XCTAssertTrue(railTiles.waitForExistence(timeout: Self.patience), "The toggle did not turn the rail back on")
        }
    }

    // MARK: - Steps

    /// Browse's two-pane gate (`BrowseTwoPaneMetrics.minimumWidth`, a 340 pt list and a 480 pt detail floor).
    private static let browseTwoPaneGate: CGFloat = 820
    /// The narrowest window this test takes as sure of Browse's two-pane layout: the gate's 820 pt of content beside the
    /// tab sidebar, which took 280 pt in landscape on the iPad Pro 13-inch (M5) under iOS 27.2.
    private static let browseTwoPaneWindowWidth: CGFloat = 1_100
    /// The fixture's second document, in the same compilation (`UITestVolumeSeeder`).
    private static let secondDocumentTitle = "UI Test Document Two"

    /// Browse ▸ Subseries ▸ the fixture's subseries ▸ its volume ▸ its compilation ▸ the document titled `title`, indexing
    /// on the way if this is a cold run: `TwoPaneDocumentTests`' walk, which needs `-frus.filterDownloadedOnly YES`.
    private func openTheFixtureDocumentInBrowse(_ title: String) {
        XCTAssertTrue(navigator.select(.browse, resolveTimeout: 15).tapped, "no Browse tab")
        let tile = app.buttons["browse.root.subseriesTile"].firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: Self.patience), "Browse's root shows no Subseries tile")
        tile.tap()
        openRow(beginningWith: "Subseries 1961-63", "the fixture's subseries")
        openRow(containing: "Kennedy-Khrushchev", "the fixture volume")
        openRow(containing: "UI Test Compilation", "the fixture's compilation")
        let indexNow = app.buttons["Index Now"]
        if indexNow.waitForExistence(timeout: 5), indexNow.isEnabled { indexNow.tap() }
        closeTheGuideIfPresent()
        // Indexing a cold run's volume lists the documents, which can take a while; the row's tap scrolls to it.
        _ = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", title)).firstMatch
            .waitForExistence(timeout: 60)
        openRow(containing: title, title)
        XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: Self.patience),
                      "The row did not open \(title) in Browse")
        XCTAssertTrue(app.buttons["researchRailToggle"].firstMatch.waitForExistence(timeout: Self.patience),
                      "\(title)'s reader has no rail toggle")
    }

    /// Taps the button whose label contains `text`, scrolling to it first.
    private func openRow(containing text: String, _ what: String) {
        tapRow(app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", text)).firstMatch, what)
    }

    /// Taps the button whose label begins with `text`, scrolling to it first.
    private func openRow(beginningWith text: String, _ what: String) {
        tapRow(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", text)).firstMatch, what)
    }

    /// Scrolls Browse's detail pane to `row`, named `what` in a failure, and taps it.
    ///
    /// Two traps, both met by this walk's first runs (iPad Pro 13-inch (M5), iOS 27.2, landscape):
    /// - A lazy list leaves a row below the fold out of the tree, so waiting for the row before scrolling fails. The
    ///   volume's Editors' Annotations section puts its compilation well below the fold.
    /// - `app.swipeUp` scrolled nothing: XCUI reports the app's frame in portrait while the window lies in landscape,
    ///   so the swipe's centre fell in the list pane. The drag here is taken in the window's own frame, at 80% of its
    ///   width, which is the detail pane whether or not the list pane is drawn.
    private func tapRow(_ row: XCUIElement, _ what: String) {
        var found = row.waitForExistence(timeout: 5) && row.isHittable
        var scrolls = 0
        let window = app.windows.firstMatch
        while !found && scrolls < 16 {
            window.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.75))
                .press(forDuration: 0.05, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.35)),
                       withVelocity: .slow, thenHoldForDuration: 0.1)
            Thread.sleep(forTimeInterval: 0.6)
            scrolls += 1
            found = row.exists && row.isHittable
        }
        XCTAssertTrue(found, "No row for \(what) after \(scrolls) scrolls: was the fixture seeded?")
        row.tap()
        Thread.sleep(forTimeInterval: 0.8)
    }

    /// How many times F8's test narrows and widens the window.
    private static let narrowings = 12
    /// The rail's six sections, each pinned open (`ResearchRailView`'s accordion keys).
    private static let everySectionOpen = ["subjects", "summary", "notes", "highlights", "tags", "collections"]
        .flatMap { ["-frus.document.researchPanel.\($0)", "YES"] }
    /// How far inside the window's bottom-right corner its grip is taken.
    private static let gripInset = WindowedAppsGrip.inset

    /// Drags the bottom-right corner grip of a window whose frame is `frame` to `end`, both in screen points.
    private func dragTheCornerGrip(of frame: CGRect, to end: CGPoint, speed: CGFloat = 1_500) {
        WindowedAppsGrip.drag(from: frame, to: end, speed: speed)
    }

    /// Pages through the FRUS Research Guide and closes it, if a launch's indexing raised it.
    private func closeTheGuideIfPresent() {
        WindowedAppsGrip.closeTheGuideIfPresent(in: app)
    }

    /// Widens the window to all the width right of its origin, and waits for the layout to settle.
    private func widenTheWindow(to screen: CGRect, speed: CGFloat = 1_500) {
        WindowedAppsGrip.widen(app, to: screen, speed: speed)
    }

    /// The rail's Cite tile, which shows wherever the rail does.
    private var railTiles: XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Cite")).firstMatch
    }

    /// Research ▸ All Research Documents ▸ the seeded note, which reads the fixture's first document.
    private func openTheSeededDocumentFromResearch() {
        XCTAssertTrue(navigator.select(.research, resolveTimeout: 15).tapped, "no Research tab")
        let category = app.cells.containing(
            NSPredicate(format: "label BEGINSWITH 'All Research Documents'")).firstMatch
        XCTAssertTrue(category.waitForExistence(timeout: Self.patience), "no All Research Documents row")
        let seeded = app.staticTexts["UI Test Research Note"].firstMatch
        XCTAssertTrue(tap(category, toOpen: seeded), "the seeded note is not listed")
        XCTAssertTrue(tap(seeded, toOpen: app.navigationBars[Self.documentTitle].firstMatch),
                      "the seeded row did not open the fixture's first document")
    }

    /// Taps `row` until `opened` is on the screen, three times at most, and says whether it is.
    ///
    /// On a fresh install the launch's indexing raises the FRUS Research Guide within the first few taps. In L197's first run it
    /// came up over Research as the row was tapped, and the tap closed it and opened nothing. So the Guide is closed first
    /// wherever it's up, and a tap that opened nothing is made again.
    private func tap(_ row: XCUIElement, toOpen opened: XCUIElement) -> Bool {
        for attempt in 1...3 {
            closeTheGuideIfPresent()
            if attempt > 1, opened.exists { return true }
            row.tap()
            if opened.waitForExistence(timeout: Self.patience / 2) { return true }
        }
        return opened.exists
    }

    /// Back to Research's root, where Project Home is.
    private func goBackToTheResearchRoot() {
        var backs = 0
        let back = app.buttons["BackButton"].firstMatch
        while back.exists && backs < 4 {
            back.tap()
            backs += 1
            Thread.sleep(forTimeInterval: 1)
        }
    }

    /// Turns the rail on from its toggle, in the toolbar or in its overflow menu.
    private func toggleRail() throws {
        let toggle = app.buttons["researchRailToggle"].firstMatch
        if toggle.exists && toggle.isHittable {
            toggle.tap()
            return
        }
        let more = app.navigationBars.buttons["More"].firstMatch
        XCTAssertTrue(more.waitForExistence(timeout: Self.patience), "The reader's toolbar has no rail toggle or overflow")
        more.tap()
        let item = app.buttons["Research rail"].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: Self.patience), "The toolbar's overflow has no Research rail")
        item.tap()
    }

    /// Scrolls the frontmost scroll view up until `element` is hittable, eight times at most.
    private func scrollUntilHittable(_ element: XCUIElement) -> Bool {
        for _ in 0..<8 {
            if element.exists && element.isHittable { return true }
            let window = app.windows.firstMatch
            window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
                .press(forDuration: 0.05, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.4)))
            Thread.sleep(forTimeInterval: 0.75)
        }
        return element.exists && element.isHittable
    }

    private func attachScreenshot(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}

// MARK: - ReaderAtLargeTextTests

/// On an iPhone at iOS's text sizes for accessibility a bar under the document turns its page, the page's edges do nothing, and
/// the document's summary is one line that opens the Research rail at it (L201, #2428; the owner's answers 1092 and 1093). At
/// the ordinary sizes the edges turn the page, the summary stands over it, and there is no bar.
///
/// A document's text follows iOS's size since L201. At the sizes for accessibility its margins are 16 points on a narrow page,
/// so words and links reach under the edges that turn it, 56 points wide, and a tap on a link would turn the page. The rule is
/// the reader's own (`DocumentView.isNarrowAtLargeText`), by the page's width and the system's size, and no unit test lays the
/// reader out. The page's own part is measured in WebKit (`LargeTextRenderTests`).
///
/// ## Running it
/// iPhone only (an iPad skips): name `FRUSExplorerUITests/ReaderAtLargeTextTests`, and run it on iPhone 17 and on iPhone SE (3rd
/// generation), where the room is least, `OS=27.0`, allowing 600 s.
///
/// Version history:
///   1.0 — 2026-12-31 (row L201): initial implementation
@MainActor
final class ReaderAtLargeTextTests: XCTestCase {

    private var app: XCUIApplication!
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    private static let largest = "UICTContentSizeCategoryAccessibilityXXXL"
    private static let largestOrdinary = "UICTContentSizeCategoryXXXL"
    /// The fixture's first two documents.
    private static let documentTitle = "UI Test Document One", secondDocumentTitle = "UI Test Document Two"
    /// The summary that the export collection's seed stores for the first of them.
    private static let summary = "A stored summary of d1."
    private static let patience: TimeInterval = 30

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    override func tearDown() async throws {
        UITestPresentation.dismissAnyPresentation(in: app)
        app?.terminate()
        app = nil
    }

    private var next: XCUIElement { app.buttons["document.pageBar.next"].firstMatch }
    private var previous: XCUIElement { app.buttons["document.pageBar.previous"].firstMatch }
    /// The page's right edge, a button to VoiceOver and to this suite.
    private var edge: XCUIElement { app.buttons["Next document"].firstMatch }
    /// The summary's one line over the page.
    private var summaryLine: XCUIElement { app.buttons["document.summary.line"].firstMatch }

    func testAtTheLargestSizeTheBarTurnsThePageAndItsEdgesDont() throws {
        try openTheFirstDocument(at: Self.largest)
        XCTAssertTrue(next.waitForExistence(timeout: Self.patience), """
            Nothing on the screen turns the page at the largest text size. Buttons: \(app.buttons.allElementsBoundByIndex.map(\.label))
            """)
        XCTAssertFalse(edge.exists, "The page's edges are live over words and links that reach under them")
        XCTAssertEqual(next.label, "Doc 2", "The bar's button doesn't name the page it turns to")
        let page = app.webViews.firstMatch.frame, tabs = app.tabBars.firstMatch.frame
        XCTAssertTrue(next.isHittable && next.frame.maxY <= tabs.minY + 1, "The bar, at \(next.frame), is under the tabs, at \(tabs)")
        XCTAssertLessThanOrEqual(page.maxY, next.frame.minY + 1, "The page's text runs on under the bar")
        attachScreenshot("The bar at the largest text size")

        next.tap()
        XCTAssertTrue(app.navigationBars[Self.secondDocumentTitle].waitForExistence(timeout: Self.patience),
                      "The bar's button didn't turn to the volume's next document")
        XCTAssertTrue(previous.waitForExistence(timeout: Self.patience), "The second document's bar has no way back")
        previous.tap()
        XCTAssertTrue(app.navigationBars[Self.documentTitle].waitForExistence(timeout: Self.patience),
                      "The bar didn't turn back to the first document")
    }

    func testAtTheLargestOrdinarySizeTheEdgesTurnThePageAndTheSummaryStandsOverIt() throws {
        try openTheFirstDocument(at: Self.largestOrdinary)
        XCTAssertTrue(edge.waitForExistence(timeout: Self.patience), "The page has no edge that turns it")
        XCTAssertFalse(next.exists, "The bar is there although the edges turn the page")
        XCTAssertFalse(summaryLine.exists, "The summary is one line at a size that has room for it")
        XCTAssertTrue(app.staticTexts[Self.summary].waitForExistence(timeout: Self.patience), "The summary isn't over the page")
        attachScreenshot("The largest ordinary text size")
    }

    func testAtTheLargestSizeTheSummaryIsOneLineThatOpensTheRailAtIt() throws {
        try openTheFirstDocument(at: Self.largest)
        XCTAssertTrue(summaryLine.waitForExistence(timeout: Self.patience), "The document's summary has no line over the page")
        XCTAssertFalse(app.staticTexts[Self.summary].exists, "The summary itself is over the page as well")
        XCTAssertLessThan(summaryLine.frame.height, 90, "The line is \(summaryLine.frame.height) points tall")
        attachScreenshot("The summary's line")
        summaryLine.tap()
        let summary = app.staticTexts[Self.summary].firstMatch
        XCTAssertTrue(summary.waitForExistence(timeout: Self.patience), "The line opened no summary")
        attachScreenshot("The rail, opened at the summary")
        XCTAssertTrue(summary.isHittable, "The rail opened with the summary out of sight, at \(summary.frame)")
    }

    // MARK: Steps

    /// Launches at a text size and opens the fixture's first document from Research, which lists it for its notes.
    private func openTheFirstDocument(at size: String) throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone, "iPhone only: an iPad's page is wide enough for its edges")
        app = FirstDocumentFromResearch.launch(at: size)
        XCTAssertTrue(navigator.select(.research, resolveTimeout: 15).tapped, "no Research tab")
        FirstDocumentFromResearch(app: app, patience: Self.patience).open()
    }

    private func attachScreenshot(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}

// MARK: - RailHeadHitAreaTests

/// The two small buttons at the head of the Research rail have 44 points each to touch, and share none (row L201, #2428): the ⓘ on
/// every device, and on an iPad the one beside it that opens the document in a window of its own.
///
/// ## The defect
/// Both glyphs are 13 points. iOS takes a touch a little off a button by itself, and where two are near it takes either: 18 points
/// under the ⓘ's middle a touch opened the tile below, on an iPhone 17.
///
/// ## What it requires
/// SwiftUI reports a plain button's frame from its content shape, so the frame XCUI reads is the hit area
/// (`CollectionSectionPillHitAreaTests`), and it's the guard. Then a touch 18 points under the ⓘ opens *Document tools*.
///
/// An iPhone's rail is a sheet, and iOS draws a sheet that isn't pulled all the way up a little smaller than it's laid out, 8 points
/// in from each side of the screen: 386 of an iPhone 17's 402 points across. So 44 points there are 42.2 of the screen's, and no
/// iPhone makes them less than 42.
///
/// ## On the code before
/// The ⓘ's frame is 14.4 points each way on an iPhone 17 (15, in the sheet) and 15 on an iPad Pro 13-inch, and the window's button is
/// 19 by 14. The first form of L201's change left the ⓘ's as it was, since a button of the default style takes no notice of its
/// label's shape.
///
/// Version history:
///   1.0 — 2027-01-01 (row L201): initial implementation
@MainActor
final class RailHeadHitAreaTests: XCTestCase {

    private var app: XCUIApplication!
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }
    private static let patience: TimeInterval = 30

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    override func tearDown() async throws {
        UITestPresentation.dismissAnyPresentation(in: app)
        app?.terminate()
        app = nil
    }

    func testTheHeadsButtonsHave44PointsEachAndShareNone() throws {
        let isPad = UIDevice.current.userInterfaceIdiom == .pad
        app = FirstDocumentFromResearch.launch(railIsOpen: isPad)
        XCTAssertTrue(navigator.select(.research, resolveTimeout: 15).tapped, "no Research tab")
        FirstDocumentFromResearch(app: app, patience: Self.patience).open()
        if !isPad {
            let toggle = app.buttons["researchRailToggle"].firstMatch
            XCTAssertTrue(toggle.waitForExistence(timeout: Self.patience), "The reader has no rail toggle")
            toggle.tap()
        }
        let info = app.buttons["Document tools"].firstMatch, window = app.buttons["Open document in a new window"].firstMatch
        XCTAssertTrue(info.waitForExistence(timeout: Self.patience), "The rail has no ⓘ")
        // An iPhone's rail is a sheet, which comes up first.
        Thread.sleep(forTimeInterval: 1)
        let frame = info.frame, least: CGFloat = isPad ? 43.5 : 42
        XCTAssertTrue(frame.width > least && frame.height > least, "The ⓘ takes touches in \(frame.size), under 44 points each way")
        XCTAssertEqual(window.exists, isPad, "The button for the document's window is an iPad's alone")
        if isPad {
            let beside = window.frame
            XCTAssertTrue(beside.width > 43.5 && beside.height > 43.5, "The window's button takes touches in \(beside.size)")
            XCTAssertFalse(beside.insetBy(dx: 0.5, dy: 0.5).intersects(frame.insetBy(dx: 0.5, dy: 0.5)), "They share \(beside.intersection(frame))")
        }
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: frame.midX - app.frame.minX, dy: frame.midY + 18 - app.frame.minY)).tap()
        XCTAssertTrue(app.staticTexts["Document tools"].firstMatch.waitForExistence(timeout: Self.patience),
                      "A touch 18 points under the ⓘ's middle opened something else")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "Document tools, opened from 18 points under the ⓘ"
        shot.lifetime = .keepAlways
        add(shot)
    }
}

// MARK: - FirstDocumentFromResearch

/// The way from Research to the fixture's first document, at any text size, for `ReaderAtLargeTextTests` and
/// `RailHeadHitAreaTests`. The fixture is `frus1961-63v06`'s, with a note on the document and the export collection's seed, which
/// has a summary of it.
///
/// Version history:
///   1.0 — 2027-01-01 (row L201): initial implementation
@MainActor
private struct FirstDocumentFromResearch {

    let app: XCUIApplication
    let patience: TimeInterval

    static let title = "UI Test Document One"

    /// Starts the app on Research, with the rail as `railIsOpen` has it.
    static func launch(at size: String? = nil, railIsOpen: Bool? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_VOLUME"] = "frus1961-63v06"
        app.launchEnvironment["FRUS_UI_TEST_SEED_NOTE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_NOTE_DOCUMENT"] = "d1"
        // The export collection's seed: a summary, a note and a highlight for the document, among more.
        app.launchEnvironment["FRUS_UI_TEST_SEED_PROJECT"] = "export"
        app.launchArguments = UITestLaunch.arguments(startingOn: .research, contentSizeCategory: size)
            + (railIsOpen.map { ["-frus.document.researchPanel.visible", $0 ? "YES" : "NO"] } ?? [])
        app.launch()
        return app
    }

    /// Opens the document, from a Research that's on the screen.
    func open() {
        let category = app.cells.containing(NSPredicate(format: "label BEGINSWITH 'All Research Documents'")).firstMatch
        let row = app.cells.containing(NSPredicate(format: "label CONTAINS %@", Self.title)).firstMatch
        // An iPad's list stands beside the categories and has no title bar of its own.
        let list = UIDevice.current.userInterfaceIdiom == .pad ? row : app.navigationBars["All Research Documents"].firstMatch
        XCTAssertTrue(tap(category, toOpen: list), "Research didn't open its list of documents")
        XCTAssertTrue(tap(row, toOpen: app.navigationBars[Self.title].firstMatch), "The list didn't open the fixture's first document")
        XCTAssertTrue(app.webViews.firstMatch.waitForExistence(timeout: patience), "The document has no page")
    }

    /// Taps `row` until `opened` is on the screen, three times at most: on a fresh install the launch's indexing raises the FRUS
    /// Research Guide, which takes a tap that lands as it comes up.
    private func tap(_ row: XCUIElement, toOpen opened: XCUIElement) -> Bool {
        for attempt in 1...3 {
            WindowedAppsGrip.closeTheGuideIfPresent(in: app)
            if attempt > 1, opened.exists { return true }
            _ = row.waitForExistence(timeout: 5)
            guard let place = place(on: row) else { return false }
            place.tap()
            if opened.waitForExistence(timeout: patience / 2) { return true }
        }
        return opened.exists
    }

    /// The middle of what shows of `row` between the list's title and the bars at its foot, once the list has been scrolled to it. At
    /// the largest text size three cards fill Research's first screen on an iPhone, a list makes no row that's far below it, and
    /// one document's row can be taller than the room there is. An iPad's tabs are at the top, and are no tab bar to XCUI.
    private func place(on row: XCUIElement) -> XCUICoordinate? {
        for _ in 1...12 {
            let top = app.navigationBars.firstMatch.frame.maxY, tabs = app.tabBars.firstMatch
            let banner = app.buttons["tabShell.syncBanner"].firstMatch
            let foot = min(tabs.exists ? tabs.frame.minY : app.frame.maxY, banner.exists ? banner.frame.minY : .infinity)
            if row.exists {
                let shown = row.frame.intersection(CGRect(x: 0, y: top, width: app.frame.width, height: max(0, foot - top)))
                if !shown.isNull, shown.height > 44 {
                    return app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: shown.midX, dy: shown.midY))
                }
            }
            let window = app.windows.firstMatch
            window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.65))
                .press(forDuration: 0.05, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)))
            Thread.sleep(forTimeInterval: 0.6)
        }
        return nil
    }
}

// MARK: - WindowedAppsGrip

/// Resizes the app's window in Windowed Apps by its bottom-right corner grip, as a reader does, for
/// `RailAtCompactWidthTests` (R6a, F8), `FacetsAtCompactWidthTests` (R6a, the Facets check) and
/// `SeriesMapsViewsTests` (row L100), which drags the series maps' own window by its frame.
///
/// Version history:
///   1.0 — R6a: lifted from `RailAtCompactWidthTests` for a second suite
///   1.1 — 2026-12-04 (row L100): a third suite, `SeriesMapsViewsTests`
@MainActor
enum WindowedAppsGrip {
    /// How far inside the window's bottom-right corner its grip is taken.
    static let inset: CGFloat = 6

    /// The screen in the drags' frame. XCUI reports SpringBoard's frame in portrait while the window's frame and the
    /// drags are in landscape, so its width is the frame's longer side (iPad Pro 13-inch (M5), iOS 27.2).
    static var landscapeScreen: CGRect {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard").frame
        return CGRect(x: 0, y: 0, width: max(springboard.width, springboard.height),
                      height: min(springboard.width, springboard.height))
    }

    /// Drags the bottom-right corner grip of a window whose frame is `frame` to `end`, both in screen points.
    static func drag(from frame: CGRect, to end: CGPoint, speed: CGFloat = 1_500) {
        let origin = XCUIApplication(bundleIdentifier: "com.apple.springboard")
            .coordinate(withNormalizedOffset: .zero)
        let grip = origin.withOffset(CGVector(dx: frame.maxX - inset, dy: frame.maxY - inset))
        grip.press(forDuration: 0.3, thenDragTo: origin.withOffset(CGVector(dx: end.x, dy: end.y)),
                   withVelocity: XCUIGestureVelocity(speed), thenHoldForDuration: 0.3)
    }

    /// Narrows `app`'s window to its least width (375 pt, which iPadOS centres) by dragging its grip to 120 pt right of
    /// its left edge.
    static func narrow(_ app: XCUIApplication, speed: CGFloat) {
        let wide = app.windows.firstMatch.frame
        drag(from: wide, to: CGPoint(x: wide.minX + 120, y: wide.maxY - inset), speed: speed)
    }

    /// Drags the window's corner grip to the screen's right edge, which widens a window in Windowed Apps to all the
    /// width right of its origin, and waits for the layout to settle.
    static func widen(_ app: XCUIApplication, to screen: CGRect, speed: CGFloat = 1_500) {
        let frame = app.windows.firstMatch.frame
        drag(from: frame, to: CGPoint(x: screen.maxX - 2, y: frame.maxY - inset), speed: speed)
        Thread.sleep(forTimeInterval: 1)
    }

    /// Pages through the FRUS Research Guide and closes it, if a launch's indexing raised it (`IndexingGuideSheetModifier`
    /// opens it once a session, 0.6 s after a queue of two or more volumes begins), as `VolumeRemovalTests` does.
    static func closeTheGuideIfPresent(in app: XCUIApplication) {
        let start = app.buttons["Start exploring"]
        let next = app.buttons["Next"]
        let firstPage = app.staticTexts["The Official Record of American Foreign Policy"]
        guard start.exists || (next.exists && firstPage.exists) else { return }
        var pages = 0
        while !start.exists, pages < 20 {
            guard next.waitForExistence(timeout: 2), next.isHittable else { break }
            next.tap()
            pages += 1
            Thread.sleep(forTimeInterval: 0.8)
        }
        if start.waitForExistence(timeout: 2), start.isHittable { start.tap() }
        _ = start.waitForNonExistence(timeout: 3)
    }
}

// MARK: - FacetsAtCompactWidthTests

/// A Year staged in Search's Facets panel stays staged and unapplied as an iPad window narrows and widens with the
/// panel open (R6a, the Facets check; the owner's "Fix before R7").
///
/// On an iPad, Facets is a trailing `.inspector`. As the window narrows to compact width, SwiftUI closes it through its
/// binding's setter, and on the code before R6a that setter took every close for the reader's own and applied what
/// Years or Volumes held staged, IPH-3's rule for the sheet's Done, a swipe and the binoculars menu's Facets: in R6a's
/// check a staged *1962* was applied at the first narrowing, and the results then read *Narrowed by 1962*. A narrowing
/// is not the reader's close, so it applies nothing.
///
/// The first test stages a Year, narrows the window by its corner grip and widens it again three times, at three
/// speeds. After each it requires the app running, no *Narrowed by* row, the results still listed, and the Year still
/// staged (the panel's pinned bar), opening Facets from the binoculars menu if the widened window shows it closed. The
/// second narrows the window first, opens Facets as the sheet SwiftUI makes of the inspector at compact width, stages a
/// Year and closes the sheet with a swipe, which must apply it: the reader's own close, which the first test's rule must
/// not take away. Both need Windowed Apps and skip, naming the setting, where the window does not narrow.
///
/// **Run it on the iPad Pro 13-inch (M5) under `OS=27.2`, in Windowed Apps**, allowing 900 s.
///
/// Version history:
///   1.0 — R6a (the Facets check): initial implementation
@MainActor
final class FacetsAtCompactWidthTests: XCTestCase {
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    private var app: XCUIApplication!

    private static let patience: TimeInterval = 30

    override func tearDown() async throws {
        UITestPresentation.dismissAnyPresentation(in: app)
        // A window left narrow is restored narrow at the next launch, which then cannot be narrowed further.
        if let app, app.state == .runningForeground {
            WindowedAppsGrip.widen(app, to: WindowedAppsGrip.landscapeScreen)
        }
        XCUIDevice.shared.orientation = .portrait
        app?.terminate()
        app = nil
        try await super.tearDown()
    }

    func testNarrowingKeepsAStagedYearUnapplied() throws {
        let screen = try launchWidenedOnSearch()
        searchUntilTheFixtureIsListed()
        openFacets()
        let year = stageTheFirstYear()
        attachScreenshot("Widened, \(year) staged")

        for (index, speed) in [CGFloat(300), 900, 2_000].enumerated() {
            let attempt = index + 1
            WindowedAppsGrip.closeTheGuideIfPresent(in: app)
            let wide = app.windows.firstMatch.frame
            WindowedAppsGrip.narrow(app, speed: speed)
            Thread.sleep(forTimeInterval: 1.5)
            XCTAssertEqual(app.state, .runningForeground, "Narrowing \(attempt), at \(Int(speed)) pt/s, crashed the app")
            if attempt == 1 {
                let narrow = app.windows.firstMatch.frame
                attachScreenshot("Narrowed")
                try XCTSkipUnless(narrow.width < wide.width - 200, """
                    The window kept its width (\(Int(wide.width)) pt, then \(Int(narrow.width)) pt), so this simulator \
                    is not in Windowed Apps: set Settings ▸ Multitasking & Gestures ▸ Windowed Apps and run again.
                    """)
            }
            WindowedAppsGrip.widen(app, to: screen, speed: speed)
            Thread.sleep(forTimeInterval: 1.5)
            attachScreenshot("Widened after narrowing \(attempt)")
            XCTAssertFalse(app.staticTexts["Narrowed by"].exists, """
                After narrowing \(attempt) the staged \(year) was applied: the results read Narrowed by. SwiftUI's close \
                of the inspector as the window narrowed was taken for the reader's own (IPH-3).
                """)
            XCTAssertTrue(fixtureRows.firstMatch.exists, "After narrowing \(attempt) the results are no longer listed")
            if !yearsHeader.exists { openFacets() }
            XCTAssertTrue(stagedBar.waitForExistence(timeout: 10),
                          "After narrowing \(attempt) \(year) is no longer staged in Facets")
        }
    }

    /// At compact width Facets is the sheet SwiftUI makes of the inspector, and a swipe that closes it is the reader's
    /// own close, which applies what is staged (IPH-3). The narrowing's close above must not take that away.
    func testASwipeClosingTheCompactSheetAppliesTheStagedYear() throws {
        _ = try launchWidenedOnSearch()
        let wide = app.windows.firstMatch.frame
        WindowedAppsGrip.narrow(app, speed: 900)
        Thread.sleep(forTimeInterval: 1.5)
        let narrow = app.windows.firstMatch.frame
        try XCTSkipUnless(narrow.width < wide.width - 200, """
            The window kept its width (\(Int(wide.width)) pt, then \(Int(narrow.width)) pt), so this simulator is not \
            in Windowed Apps: set Settings ▸ Multitasking & Gestures ▸ Windowed Apps and run again.
            """)
        searchUntilTheFixtureIsListed()
        openFacets()
        let year = stageTheFirstYear()
        attachScreenshot("Compact, \(year) staged in Facets' sheet")
        yearsHeader.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98)))
        XCTAssertTrue(yearsHeader.waitForNonExistence(timeout: Self.patience), "A downward drag did not close Facets")
        attachScreenshot("Compact, Facets closed by a swipe")
        XCTAssertTrue(app.staticTexts["Narrowed by"].waitForExistence(timeout: Self.patience), """
            A swipe closing Facets' sheet at compact width did not apply the staged \(year): a reader's own close \
            applies what is staged (IPH-3).
            """)
    }

    // MARK: - Steps

    /// Launches on Search with the fixture volume and the Meaning seam, in landscape, the window widened to all the
    /// screen right of its origin; returns the screen in the drags' frame.
    private func launchWidenedOnSearch() throws -> CGRect {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad only: an iPhone's Facets is always a sheet")
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_VOLUME"] = "frus1961-63v06"
        app.launchEnvironment["FRUS_UI_TEST_SEED_MEANING"] = "1"
        app.launchArguments = UITestLaunch.arguments(startingOn: .search)
            + ["-frus.semantic.autoDownloadShards", "<false/>"]
        app.launch()
        XCUIDevice.shared.orientation = .landscapeLeft
        Thread.sleep(forTimeInterval: 1.5)
        let screen = WindowedAppsGrip.landscapeScreen
        // A window the last launch left narrow comes back narrow and centred, and once the first widening after the
        // relaunch left it so (375 pt, measured): widen until the window spans most of the screen.
        for _ in 1...3 where app.windows.firstMatch.frame.width < screen.width * 0.6 {
            WindowedAppsGrip.closeTheGuideIfPresent(in: app)
            WindowedAppsGrip.widen(app, to: screen)
        }
        WindowedAppsGrip.closeTheGuideIfPresent(in: app)
        // The iPad's tab sidebar restores the tab it last showed, whatever the launch asked for.
        XCTAssertTrue(navigator.select(.search, resolveTimeout: 15).tapped, "No Search tab")
        return screen
    }

    /// The fixture's documents, as listed.
    private var fixtureRows: XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "UI Test Document"))
    }

    /// Facets' Years section header, which shows wherever the panel does.
    private var yearsHeader: XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Years")).firstMatch
    }

    /// The bar pinned to the panel's foot while Years or Volumes holds a staged choice (IPH-3).
    private var stagedBar: XCUIElement {
        app.descendants(matching: .any).matching(identifier: "facets.selection.bar").firstMatch
    }

    /// Searches the fixture's phrase until its documents are listed: the fixture is indexed during launch, and a
    /// search that runs first finds nothing.
    private func searchUntilTheFixtureIsListed() {
        let field = app.searchFields.firstMatch
        for _ in 1...5 where !fixtureRows.firstMatch.exists {
            WindowedAppsGrip.closeTheGuideIfPresent(in: app)
            XCTAssertTrue(field.waitForExistence(timeout: Self.patience), "The Search tab shows no search field")
            field.tap()
            if let typed = field.value as? String, !typed.isEmpty, typed != field.placeholderValue {
                field.buttons["Clear text"].firstMatch.tap()
                field.tap()
            }
            field.typeText("\"Synthetic UI-test content\"\n")
            _ = fixtureRows.firstMatch.waitForExistence(timeout: 12)
        }
        XCTAssertTrue(fixtureRows.firstMatch.exists, "The fixture's documents are not listed")
    }

    /// Opens Facets from the binoculars menu.
    private func openFacets() {
        let examine = app.descendants(matching: .any).matching(identifier: "search.actions.examine").firstMatch
        XCTAssertTrue(examine.waitForExistence(timeout: Self.patience), "The actions bar has no Examine menu")
        examine.tap()
        let facets = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Facets")).firstMatch
        XCTAssertTrue(facets.waitForExistence(timeout: Self.patience), "The Examine menu has no Facets")
        facets.tap()
        XCTAssertTrue(yearsHeader.waitForExistence(timeout: Self.patience), "Facets did not open")
    }

    /// Discloses Years and chooses its first bucket, which stages it; returns the bucket's label.
    private func stageTheFirstYear() -> String {
        yearsHeader.tap()
        let bucket = app.buttons.matching(NSPredicate(format: "label MATCHES %@", "^(1[89]|20)[0-9]{2}.*")).firstMatch
        XCTAssertTrue(bucket.waitForExistence(timeout: Self.patience), "Years lists no year")
        let label = bucket.label
        bucket.tap()
        XCTAssertTrue(stagedBar.waitForExistence(timeout: 10), "Choosing \(label) staged nothing")
        return label
    }

    private func attachScreenshot(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}

// MARK: - AddToCollectionAnnouncementTests

/// Add to Collection says what it did to VoiceOver: "Added to “UI Test Unattached Collection”" (L19, #1919, A11Y-3).
///
/// Until L19 the picker drew a green check that the sheet's own closing took away 0.6 s later, and said nothing, so a
/// VoiceOver reader heard no outcome at all. The test opens the seeded note's document, `d2`, which the seeded
/// collection does not hold, and the rail's Collections ▸ Add to Collection. With VoiceOver on it moves VoiceOver's
/// cursor to the collection's row and double-taps, as a VoiceOver reader activates a row: with VoiceOver on a single
/// tap only moves its cursor (`SearchResultVoiceOverTests`). It then reads VoiceOver's speech four times a second for
/// eight seconds and requires the announcement among it, which the sheet's closing and VoiceOver's move to the screen
/// beneath must not cut off.
///
/// **Run it alone, on a simulator shut down before it**, on iPhone 17 and iPad Pro 13-inch (M5), both `OS=27.0`, with
/// 600 s a test: under Xcode 27.2, once the VoiceOver service's speech has been read, `disable()` leaves VoiceOver on,
/// and any later test of the run meets its cursor (`SearchResultVoiceOverTests`' entry in the runbook). It needs
/// iOS 27's VoiceOver service and skips below it. The fixture is `FRUS_UI_TEST_SEED_VOLUME`'s volume, the seeded note
/// on its `d2` (`FRUS_UI_TEST_SEED_NOTE_DOCUMENT`) and `FRUS_UI_TEST_SEED_PROJECT`'s collection, which holds `d1`.
///
/// Version history:
///   1.0 — L19 (#1919, A11Y-3): initial implementation
@MainActor
final class AddToCollectionAnnouncementTests: XCTestCase {
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    private var app: XCUIApplication!

    /// `UITestProjectSeeder.collectionName`.
    private static let collectionName = "UI Test Unattached Collection"
    /// The fixture's second document, which the seeded collection does not hold.
    private static let documentTitle = "UI Test Document Two"
    /// What the picker says once the document is in the collection.
    private static let announcement = "Added to “\(collectionName)”"
    private static let patience: TimeInterval = 30

    override func setUp() async throws {
        continueAfterFailure = false
        // A run that ended inside a test could have left VoiceOver on.
        turnVoiceOverOff()
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_VOLUME"] = "frus1961-63v06"
        app.launchEnvironment["FRUS_UI_TEST_SEED_NOTE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_NOTE_DOCUMENT"] = "d2"
        app.launchEnvironment["FRUS_UI_TEST_SEED_PROJECT"] = "1"
        app.launchArguments = UITestLaunch.arguments(startingOn: .research)
        app.launch()
    }

    override func tearDown() async throws {
        turnVoiceOverOff()
        UITestPresentation.dismissAnyPresentation(in: app)
        app?.terminate()
        app = nil
    }

    func testAnAddIsSaidToVoiceOver() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("Listens through iOS 27's VoiceOver service") }
        openTheSeededDocument()
        openAddToCollection()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", Self.collectionName)).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: Self.patience), """
            Add to Collection does not list \(Self.collectionName). Buttons: \(labels(of: .button))
            """)

        let voiceOver = XCUIDevice.shared.voiceOverService
        try voiceOver.enable()
        RunLoop.current.run(until: Date().addingTimeInterval(2))
        var passed: [String] = []
        var onTheRow = false
        // The cursor stops on the last element and says it again, so a row not met in thirty steps is not on screen.
        for _ in 1...30 {
            let spoken = try voiceOver.moveForward().utterance
            if spoken.hasPrefix(Self.collectionName) { onTheRow = true; break }
            passed.append(spoken)
        }
        guard onTheRow else {
            try voiceOver.disable()
            XCTFail("VoiceOver never reached the \(Self.collectionName) row. It spoke: \(passed)")
            return
        }
        // A VoiceOver reader's double tap activates the element under VoiceOver's cursor.
        row.doubleTap()
        var heard: [String] = []
        for _ in 1...32 where !heard.contains(where: { $0.contains(Self.announcement) }) {
            RunLoop.current.run(until: Date().addingTimeInterval(0.25))
            let spoken = try voiceOver.currentSpeech().utterance
            if heard.last != spoken { heard.append(spoken) }
        }
        try voiceOver.disable()
        XCTAssertTrue(heard.contains { $0.contains(Self.announcement) }, """
            VoiceOver did not say "\(Self.announcement)" within eight seconds of the row's activation. It said: \(heard)
            """)
    }

    // MARK: - Steps

    /// Research ▸ All Research Documents ▸ the seeded note, which reads the fixture's second document.
    private func openTheSeededDocument() {
        XCTAssertTrue(navigator.select(.research, resolveTimeout: 15).tapped, "no Research tab")
        let category = app.cells.containing(
            NSPredicate(format: "label BEGINSWITH 'All Research Documents'")).firstMatch
        let row = category.exists ? category
            : app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'All Research Documents'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: Self.patience), "no All Research Documents row")
        row.tap()
        let seeded = app.staticTexts["UI Test Research Note"].firstMatch
        XCTAssertTrue(seeded.waitForExistence(timeout: Self.patience), "the seeded note is not listed")
        seeded.tap()
        XCTAssertTrue(app.navigationBars[Self.documentTitle].waitForExistence(timeout: Self.patience),
                      "the seeded row did not open the fixture's second document")
    }

    /// The rail's Collections ▸ Add to Collection, the rail opened first where it is not showing.
    private func openAddToCollection() {
        let add = app.buttons["Add to Collection"].firstMatch
        if !railHeader.waitForExistence(timeout: 5) {
            let toggle = app.buttons["researchRailToggle"].firstMatch
            XCTAssertTrue(toggle.waitForExistence(timeout: Self.patience), "The reader has no rail toggle")
            toggle.tap()
            XCTAssertTrue(railHeader.waitForExistence(timeout: Self.patience), "The toggle opened no rail")
        }
        if !add.waitForExistence(timeout: 3) {
            let collections = app.scrollViews.buttons.matching(
                NSPredicate(format: "label BEGINSWITH 'Collections'")).firstMatch
            XCTAssertTrue(collections.waitForExistence(timeout: Self.patience), """
                The rail has no Collections accordion. Buttons: \(labels(of: .button))
                """)
            collections.tap()
        }
        XCTAssertTrue(add.waitForExistence(timeout: Self.patience), "The Collections accordion has no Add to Collection")
        add.tap()
    }

    /// The rail's Cite tile, which shows wherever the rail does (`RailAtCompactWidthTests`' sign of the rail).
    private var railHeader: XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Cite")).firstMatch
    }

    /// Turns VoiceOver off if a test left it on.
    private func turnVoiceOverOff() {
        guard #available(iOS 27.0, *) else { return }
        let voiceOver = XCUIDevice.shared.voiceOverService
        if voiceOver.isEnabled { try? voiceOver.disable() }
    }

    /// The labels of the elements of `type` on screen, for a failure message.
    private func labels(of type: XCUIElement.ElementType) -> [String] {
        app.descendants(matching: type).allElementsBoundByIndex.prefix(40).map(\.label).filter { !$0.isEmpty }
    }
}
