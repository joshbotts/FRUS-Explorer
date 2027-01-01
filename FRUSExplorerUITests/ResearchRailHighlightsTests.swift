// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import XCTest

// MARK: - ResearchRailHighlightsTests

/// The Research rail lists a document's highlights in the order of the page, and each row goes to its passage, moves it to
/// another color, opens its note and takes it off (row L216; the owner's answers 1100, 1107 and 1108).
///
/// ## The gap
/// A highlight was a color on the page and nothing else. To find one again a reader scrolled until it showed, and the only way to
/// recolor or remove one was a tap on it. One made before an update doesn't answer a tap at all.
///
/// ## What it reads
/// The fixture volume with its third document in sixty paragraphs and thirteen highlights on it
/// (`FRUS_UI_TEST_SEED_HIGHLIGHTS`, `UITestHighlightSeeder`): on paragraphs 5, 10 and so on to 60, with a note on the second, the
/// third needing review, and a thirteenth whose places run past the text's end. A row is found by its identifier and its
/// paragraph, and so is the paragraph on the page, whose frame must come to stand in the upper part of the web view: a landing
/// leaves it 30% down.
///
/// ## Devices
/// iPhone 17, where the rail is a sheet and closes as the page goes to a passage, and iPad Pro 13-inch (M5), where it's a column
/// and stays. `testASwipeTakesAHighlightOff` skips below iOS 27, whose scroll views are the first to have rows that swipe.
///
/// Version history:
///   1.0 — 2026-12-31 (row L216): initial implementation
@MainActor
final class ResearchRailHighlightsTests: XCTestCase {

    private var app: XCUIApplication!
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    /// The fixture's third document (`UITestVolumeSeeder.documentTitles`).
    private static let documentTitle = "UI Test Document Three"
    /// The words of the highlight that the document no longer has a place for (`UITestHighlightSeeder.lostWords`).
    private static let lostWords = "Words that a correction took out"
    /// The note on the second highlight (`UITestHighlightSeeder.noteBody`).
    private static let note = "A note on paragraph ten"
    private static let patience: TimeInterval = 30

    private var isPad: Bool { UIDevice.current.userInterfaceIdiom == .pad }

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_VOLUME"] = "frus1961-63v06"
        app.launchEnvironment["FRUS_UI_TEST_SEED_HIGHLIGHTS"] = "1"
        app.launchArguments = UITestLaunch.arguments(startingOn: .research)
            + (isPad ? ["-frus.document.researchPanel.visible", "YES"] : [])
        app.launch()
    }

    override func tearDown() async throws {
        UITestPresentation.dismissAnyPresentation(in: app)
        app?.terminate()
        app = nil
    }

    // MARK: - Tests

    /// The section is folded at first with its count, and shows ten rows. A row several screens down the document brings the page to
    /// its passage, and another brings it back up.
    func testARowGoesToItsPassage() throws {
        openTheDocument()
        openTheRail()
        reach(header, "the rail's Highlights")
        XCTAssertTrue(header.label.hasSuffix("13"), "The section doesn't count thirteen highlights: \(header.label)")
        XCTAssertEqual(header.value as? String, "Collapsed", "The section isn't folded for a reader who's new to it")
        openTheSection()
        XCTAssertEqual(rows.count, 10, "The section doesn't show ten rows at first")
        XCTAssertEqual(more.label, "+3 more")
        keepScreenshot(named: "The rail's highlights")

        XCTAssertFalse(isInView(40), "Paragraph 40 is in view before its row is chosen, so nothing here can show that the page goes to it")
        reach(row(40), "the row of paragraph 40")
        row(40).tap()
        expectThePage(at: 40)
        keepScreenshot(named: "At paragraph 40")
        if isPad {
            XCTAssertTrue(header.exists, "The rail closed, though it stands beside the page")
        } else {
            XCTAssertTrue(waitUntil(5) { !self.header.exists }, "The rail still covers the page")
        }

        openTheRail()
        reach(row(5), "the row of paragraph 5")
        row(5).tap()
        expectThePage(at: 5)
    }

    /// The … of a row moves its passage to another color, touching and holding the row brings the same menu, which takes the
    /// highlight off, and the note on a passage opens from there.
    func testARowsMenuMovesThePassageTakesItOffAndOpensItsNote() throws {
        openTheDocument()
        openTheRail()
        openTheSection()
        reach(row(5), "the first row")
        XCTAssertTrue(row(5).label.hasPrefix("Yellow. "), "The first row doesn't begin with its color: \(row(5).label)")
        openTheMenu(of: 5)
        keepScreenshot(named: "A row's menu")
        choose("Teal")
        XCTAssertTrue(waitUntil(8) { self.row(5).label.hasPrefix("Teal. ") }, "The passage wasn't moved to teal: \(row(5).label)")
        XCTAssertTrue(header.label.hasSuffix("13"), "Moving a passage to another color changed how many there are: \(header.label)")

        row(5).press(forDuration: 1.2)
        choose("Remove Highlight")
        XCTAssertTrue(waitUntil(8) { !self.row(5).exists && self.header.label.hasSuffix("12") },
                      "Remove Highlight left the row, or the count: \(header.label)")

        reach(row(10), "the second row")
        XCTAssertEqual(row(10).value as? String, "Has a note", "The row doesn't say that the passage has a note")
        openTheMenu(of: 10)
        choose("Open Note")
        let words = app.textViews.matching(NSPredicate(format: "value CONTAINS %@", Self.note)).firstMatch
        XCTAssertTrue(words.waitForExistence(timeout: Self.patience), "Open Note didn't open the note on the passage")
        keepScreenshot(named: "The passage's note")
    }

    /// A highlight made against an older text says so, and its menu begins with the review. So does one that the document has no
    /// place for, whose row opens the review by itself.
    func testAHighlightThatNeedsReviewOpensTheReview() throws {
        openTheDocument()
        openTheRail()
        openTheSection()
        reach(row(15), "the third row")
        XCTAssertEqual(row(15).value as? String, "Needs review", "The row doesn't say that the passage needs review")
        XCTAssertNotEqual(row(20).value as? String, "Needs review", "A row that needs no review says so too")
        openTheMenu(of: 15)
        choose("Review…")
        expectTheReview("The row's Review… opened no review")
        app.buttons["Done"].firstMatch.tap()

        openTheRail()
        openTheSection()
        reach(more, "+3 more")
        more.tap()
        XCTAssertTrue(waitUntil(5) { self.rows.count == 13 && !self.more.exists }, "+3 more didn't show the rest: \(rows.count) rows")
        let lost = app.buttons.matching(NSPredicate(format: "identifier == %@ AND label CONTAINS %@", Self.rowIdentifier, Self.lostWords)).firstMatch
        reach(lost, "the last row")
        lost.tap()
        expectTheReview("The row of a passage that the document no longer has did nothing")
        keepScreenshot(named: "The review, from a row with nowhere to go")
    }

    /// iOS 27 lets a row swipe outside a list. The swipe offers the removal and doesn't do it by itself, however far the finger goes.
    ///
    /// The finger is drawn over the row's whole width but for its ends, as a full swipe is. `swipeLeft()` is shorter, and took
    /// nothing off where a full swipe was allowed to.
    func testASwipeTakesAHighlightOff() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("Before iOS 27 a row can swipe in a list alone, which the rail isn't") }
        openTheDocument()
        openTheRail()
        openTheSection()
        reach(row(5), "the first row")
        let place = row(5).frameAtRest(), origin = app.windows.firstMatch.coordinate(withNormalizedOffset: .zero)
        // From beside the …, which takes the last 44 points.
        origin.withOffset(CGVector(dx: place.maxX - 56, dy: place.midY))
            .press(forDuration: 0.05, thenDragTo: origin.withOffset(CGVector(dx: place.minX + 6, dy: place.midY)), withVelocity: .fast, thenHoldForDuration: 0.1)
        Thread.sleep(forTimeInterval: 1)
        keepScreenshot(named: "A row swiped")
        XCTAssertTrue(header.label.hasSuffix("13"), "The swipe took the highlight off by itself: \(header.label)")
        // The button is hidden from VoiceOver, which has the removal among the row's actions, and so from a query here.
        origin.withOffset(CGVector(dx: place.maxX - 32, dy: place.midY)).tap()
        XCTAssertTrue(waitUntil(8) { !self.row(5).exists && self.header.label.hasSuffix("12") },
                      "The swipe's button took no highlight off: \(header.label)")
    }

    // MARK: - The rail

    private static let rowIdentifier = "researchRail.highlight"

    /// The section's header, whose name ends with how many there are.
    private var header: XCUIElement { app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Highlights'")).firstMatch }
    /// The rows.
    private var rows: XCUIElementQuery { app.buttons.matching(identifier: Self.rowIdentifier) }
    /// "+3 more".
    private var more: XCUIElement { app.buttons["researchRail.highlights.more"].firstMatch }
    /// The row of the highlight on a paragraph.
    private func row(_ paragraph: Int) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "identifier == %@ AND label CONTAINS %@", Self.rowIdentifier, "Paragraph \(paragraph) of")).firstMatch
    }

    /// Unfolds the section where it's folded.
    private func openTheSection() {
        reach(header, "the rail's Highlights")
        if header.value as? String == "Collapsed" { header.tap() }
        XCTAssertTrue(waitUntil(8) { self.header.value as? String == "Expanded" && self.rows.firstMatch.exists },
                      "The section didn't open. Buttons: \(labels(of: .button))")
    }

    /// Opens a row's … , which is the one whose middle is beside the row's words.
    private func openTheMenu(of paragraph: Int) {
        reach(row(paragraph), "the row of paragraph \(paragraph)")
        let place = row(paragraph).frameAtRest()
        let menu = app.buttons.matching(identifier: "researchRail.highlight.actions").allElementsBoundByIndex
            .first { place.contains(CGPoint(x: place.midX, y: $0.frame.midY)) }
        guard let menu else { return XCTFail("The row of paragraph \(paragraph) has no menu") }
        XCTAssertEqual(menu.label, "Actions")
        menu.tap()
        XCTAssertTrue(app.buttons["Remove Highlight"].firstMatch.waitForExistence(timeout: 8), "The row's … opened no menu")
    }

    /// Chooses an item of the menu that's open. A touch on one can be lost (R14), so it's touched again while the menu still
    /// stands, three times at most.
    private func choose(_ item: String) {
        let entry = app.collectionViews.buttons[item].firstMatch
        XCTAssertTrue(entry.waitForExistence(timeout: 8), "The menu has no \(item). Buttons: \(labels(of: .button))")
        for _ in 0..<3 where entry.exists {
            entry.tapAtItsMiddle()
            _ = waitUntil(2) { !entry.exists }
        }
    }

    // MARK: - The page

    /// A paragraph on the page, by its first words.
    private func paragraph(_ number: Int) -> XCUIElement {
        app.webViews.firstMatch.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Paragraph \(number) of")).firstMatch
    }

    /// Whether a paragraph's first line stands in the upper part of the page.
    private func isInView(_ number: Int) -> Bool {
        let text = paragraph(number)
        guard text.exists else { return false }
        let line = text.frame.minY, page = app.webViews.firstMatch.frame
        return line > page.minY && line < page.minY + page.height * 0.6
    }

    private func expectThePage(at number: Int) {
        XCTAssertTrue(waitUntil(15) { self.isInView(number) }, """
            The page didn't go to paragraph \(number), which is at \(paragraph(number).exists ? "\(paragraph(number).frame)" : "no place") \
            in a page at \(app.webViews.firstMatch.frame)
            """)
    }

    /// The review of what an update changed, which can confirm a highlight made against an older text.
    private func expectTheReview(_ message: String) {
        XCTAssertTrue(app.buttons["Confirm"].firstMatch.waitForExistence(timeout: Self.patience), message)
    }

    // MARK: - Steps

    /// Research ▸ All Research Documents ▸ the fixture's third document, which is there for its highlights.
    private func openTheDocument() {
        XCTAssertTrue(navigator.select(.research, resolveTimeout: 15).tapped, "no Research tab")
        let title = app.navigationBars[Self.documentTitle].firstMatch
        let cell = app.cells.containing(NSPredicate(format: "label BEGINSWITH 'All Research Documents'")).firstMatch
        let category = cell.waitForExistence(timeout: Self.patience) ? cell
            : app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'All Research Documents'")).firstMatch
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", Self.documentTitle)).firstMatch
        for (step, opened) in [(category, row), (row, title)] {
            for _ in 0..<3 where !opened.exists {
                WindowedAppsGrip.closeTheGuideIfPresent(in: app)
                guard step.waitForExistence(timeout: Self.patience) else { break }
                step.tap()
                _ = opened.waitForExistence(timeout: Self.patience / 2)
            }
        }
        XCTAssertTrue(title.exists, "Research didn't open the fixture's third document. Buttons: \(labels(of: .button))")
        XCTAssertTrue(paragraph(1).waitForExistence(timeout: Self.patience), "The document's page has no text")
    }

    /// The rail's Cite tile, which shows wherever the rail does.
    private var cite: XCUIElement { app.buttons.matching(NSPredicate(format: "label CONTAINS 'Cite'")).firstMatch }

    /// Opens the rail where it isn't showing.
    private func openTheRail() {
        guard !cite.waitForExistence(timeout: isPad ? 10 : 2) else { return }
        let toggle = app.buttons["researchRailToggle"].firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: Self.patience), "The reader has no rail toggle")
        toggle.tap()
        XCTAssertTrue(cite.waitForExistence(timeout: Self.patience), "The toggle opened no rail")
    }

    /// Scrolls the rail until `element` stands clear of the sheet's head and of the screen's foot. An iPhone's sheet grows to its
    /// full height with the first drag. At the rail's end "+3 more" stands 113 points above an iPhone 17's foot, and no drag brings
    /// it higher.
    private func reach(_ element: XCUIElement, _ what: String) {
        let screen = app.windows.firstMatch.frame, x = isPad ? screen.maxX - 140 : screen.midX
        let origin = app.windows.firstMatch.coordinate(withNormalizedOffset: .zero)
        for _ in 0..<14 {
            let place = element.exists ? element.frame : .zero
            if place.height > 0, place.midY > screen.height * 0.2, place.midY < screen.maxY - 60 { return }
            let isAbove = place.height > 0 && place.midY <= screen.height * 0.2
            let from = screen.height * (isAbove ? 0.35 : 0.72), to = screen.height * (isAbove ? 0.72 : 0.35)
            origin.withOffset(CGVector(dx: x, dy: from))
                .press(forDuration: 0.05, thenDragTo: origin.withOffset(CGVector(dx: x, dy: to)), withVelocity: .default, thenHoldForDuration: 0.2)
            Thread.sleep(forTimeInterval: 0.5)
        }
        XCTFail("Couldn't bring \(what) into view. Buttons: \(labels(of: .button))")
    }

    private func labels(of type: XCUIElement.ElementType) -> [String] {
        guard let tree = try? app.snapshot() else { return ["(no snapshot of the screen)"] }
        var found: [String] = [], stack: [any XCUIElementSnapshot] = [tree]
        while let next = stack.popLast(), found.count < 60 {
            if next.elementType == type, !next.label.isEmpty { found.append(next.label) }
            stack.append(contentsOf: next.children.reversed())
        }
        return found
    }

    private func waitUntil(_ timeout: TimeInterval, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        repeat {
            if condition() { return true }
            Thread.sleep(forTimeInterval: 0.25)
        } while Date() < deadline
        return condition()
    }

    private func keepScreenshot(named name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
