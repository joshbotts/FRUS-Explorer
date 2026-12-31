// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import UIKit
import XCTest
import notify

// MARK: - ArchivesVisitPlanTests (row L175)

/// An Archives Visit on an iPhone and an iPad: every document behind a target, and what each of its four questions points at
/// (row L175, the owner's answers 794 and 819).
///
/// ## The fixture
/// `FRUS_UI_TEST_SEED_VISIT` seeds a volume and a plan over its documents (`UITestVisitSeeder`). Twelve have a source note that
/// cites Lot 63 D 351 and one footnote that cites Lot 66 D 95, so the plan has a target with twelve documents and one with twelve
/// citations. Two more are from the decimal file's class 763.72, and NARA has digitized the first's file and not the second's. The last
/// nine are from a library's collection, whose notes put eight of them in boxes of eight files. The plan has two priority tiers, and a
/// stored target that none of its documents leads to.
///
/// ## Every document behind a target
/// A target opens on its first eight documents. Until L175 the plan said how many more there were and gave no way to see them, and the
/// packet printed the same eight. In a list's row on these devices, a button with no style of its own answers a touch anywhere
/// on the row (L173), so the test touches the row beside the button before it presses the button.
///
/// ## Every line of a target's boxes
/// A target opens on its first six lines of boxes, in its closed row, with a button for the rest (row L182, the owner's answer 949).
/// A touch on that row opens it, so the press of the button must not.
///
/// ## Where a question points
/// A confirmation here is a popover whose arrow points at the view that carries it. The four hung on the whole page, so the
/// arrows pointed at whatever stood in its middle. The three about a row must stand where the system puts one that points at
/// it, and the row must still be listed while its question is up. The plan's own Delete is asked from the menu in its bar, and points at that
/// button.
///
/// ## Devices
/// **iPhone 17** (`OS=27.0`) **and iPad Pro 13-inch (M5)** (`OS=27.2`), allowing 600 s a test. Nothing skips.
///
/// Version history:
///   1.0 — 2026-12-23 (row L175): initial implementation; its first run on an iPhone gave it where a row can be pressed, and where a
///          button's words end
///   1.1 — 2026-12-28 (row L182): a target's boxes; and each launch waits out the app's guide, as the download suites do
///   1.2 — 2026-12-31 (row L200): the packet is a page of the visit's own sheet; and ``EditingWhileIndexingTests``, a list in
///          *Edit* while the app is indexing
@MainActor
final class ArchivesVisitPlanTests: XCTestCase {

    /// XCTest's first check of a slow query waits a second; see `CollectionEditorTitleTests.patience`.
    private static let patience: TimeInterval = 30
    /// How far a popover's facing edge may stand from what it points at: its arrow, with room to spare (`VolumeRemovalTests`).
    private static let adjacency: CGFloat = 24

    /// `UITestVisitSeeder`'s names, repeated because a UI-test target can't import the app.
    private static let planName = "UI Test Archives Visit"
    private static let tierName = "Read first"
    private static let planQuestion = "Delete this Archives Visit?"

    private var app: XCUIApplication!

    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_VISIT"] = "1"
        app.launchArguments = UITestLaunch.arguments(startingOn: .research)
        app.launch()
        // A fresh install's first index opens the app's guide over the screen, and it took this suite's first tap (row L182).
        DownloadSeamWalk.settleAfterLaunch(in: app)
    }

    override func tearDown() async throws {
        UITestPresentation.dismissAnyPresentation(in: app)
        app?.terminate()
        app = nil
    }

    // MARK: - Every document behind a target

    /// A target lists its first eight documents, and the button under them lists the other four. A touch beside the button does nothing.
    func testShowAllListsEveryDocument() throws {
        try openThePlan()
        try expand("Lot 63 D 351")
        try requireShowAll("documents", listing: "uitest-visit-01/d9", named: "Show all 12 documents")
    }

    /// The same under a target that only footnotes name, over their citations.
    func testShowAllListsEveryCitation() throws {
        try openThePlan()
        try expand("Lot 66 D 95")
        try requireShowAll("citations", listing: "folder 9", named: "Show all 12 citations")
    }

    /// A library's collection opens on its first six lines of boxes, and the button under them lists the other two, with the row still closed.
    func testShowAllBoxesListsEveryLine() throws {
        try openThePlan()
        // The closed row is an element too, of the row's own words, and has the identifier of the first thing in it that has one: the
        // button. So the button is asked for by its words as well. A press of the row opens the row (row L182).
        let named = app.buttons.matching(identifier: "archiveVisit.seedings.showAll.boxes")
        let button = scrollTo(named.matching(NSPredicate(format: "label == 'Show all boxes'")).firstMatch, "the Show all boxes button")
        XCTAssertTrue(text(containing: "Subject File: box 6").exists, "the sixth line is not listed. Texts: \(texts())")
        for hidden in ["Trip File: box 7", "VIP Visits: box 8"] { XCTAssertFalse(text(containing: hidden).exists, "\(hidden) is listed before the button is pressed") }
        XCTAssertTrue(text(containing: "FRUS gives no box for 1 document.").exists, "nothing is said of the document with no box")
        keepScreenshot(named: "Before Show all boxes")
        button.tap()
        XCTAssertTrue(button.waitForNonExistence(timeout: Self.patience), "the button is still there once every line is listed")
        for shown in ["Trip File: box 7", "VIP Visits: box 8"] { scrollTo(text(containing: shown), shown) }
        XCTAssertFalse(text(containing: "Published from this file:").exists, "the press opened the row too")
        keepScreenshot(named: "After Show all boxes")
    }

    // MARK: - A digitized copy

    /// Of the two documents from class 763.72, the plan marks the one whose file NARA has digitized, and VoiceOver reads the mark
    /// without its arrow. Until L175 the plan said only that some of the target's records were digitized.
    func testOnlyTheDigitizedDocumentIsMarked() throws {
        try openThePlan()
        try expand("763.72")
        scrollTo(text(containing: "763.72/40"), "the document with no digitized copy")
        let marks = app.staticTexts.matching(NSPredicate(format: "label == 'Digitized or on microfilm'"))
        XCTAssertTrue(marks.firstMatch.waitForExistence(timeout: Self.patience), "no document is marked. Texts: \(texts())")
        XCTAssertEqual(marks.count, 1, "the document whose file has no digitized copy is marked too")
        let mark = marks.firstMatch.frame.midY, digitized = text(containing: "763.72/1700").frame.midY
        let other = text(containing: "763.72/40").frame.midY
        XCTAssertTrue(digitized < mark && (mark < other || other < digitized),
                      "the mark is at \(mark), and not under the digitized document at \(digitized); the other is at \(other)")
        XCTAssertEqual(app.staticTexts.matching(NSPredicate(format: "label CONTAINS '⇄'")).count, 0, "VoiceOver reads the arrow")
        keepScreenshot(named: "A digitized document, marked")
    }

    // MARK: - The four questions

    /// The list of plans: a swipe on a plan asks from its row, and nothing is deleted until the question's own Delete.
    func testAPlansSwipeAsksFromItsRow() throws {
        openThePlans()
        let row = try require(planRow, "the seeded plan is not listed")
        row.swipeLeft()
        let reveal = app.buttons["Delete"].firstMatch
        XCTAssertTrue(reveal.waitForExistence(timeout: Self.patience), "the swipe revealed no Delete")
        reveal.tap()
        requireQuestion(Self.planQuestion)
        requireItPoints(at: row, named: "the plan's row")
        // The trap R6a met: a swipe button with the destructive role animates the row out, and its question goes with it.
        Thread.sleep(forTimeInterval: 2)
        XCTAssertTrue(app.staticTexts[Self.planQuestion].firstMatch.exists, "the question closed by itself, unanswered")
        XCTAssertTrue(planRow.exists, "the plan left the list while its question was up")
        closeTheQuestion(Self.planQuestion)
        XCTAssertTrue(planRow.waitForExistence(timeout: 5), "closing the question deleted the plan")

        row.swipeLeft()
        XCTAssertTrue(reveal.waitForExistence(timeout: Self.patience), "the second swipe revealed no Delete")
        reveal.tap()
        requireQuestion(Self.planQuestion)
        try questionButton("Delete").tap()
        XCTAssertTrue(planRow.waitForNonExistence(timeout: Self.patience), "the plan is still listed after its Delete")
        XCTAssertTrue(listRow("Another Archives Visit", in: app.collectionViews).exists, "the other plan went with it")
    }

    /// The plan's own Delete, in the menu in its bar.
    func testThePlansDeletePointsAtItsMenu() throws {
        try openThePlan()
        let menu = try theMenu()
        let button = menu.frame
        menu.tap()
        tapMenuItem("Delete")
        requireQuestion(Self.planQuestion)
        let popover = try requirePopover(named: "The plan's Delete")
        XCTAssertTrue(popover.insetBy(dx: -Self.adjacency, dy: -Self.adjacency).intersects(button)
                      && popover.minX <= button.midX && button.midX <= popover.maxX,
                      "the question doesn't point at the menu that asked: popover \(popover), button \(button)")
        closeTheQuestion(Self.planQuestion)
        XCTAssertTrue(text(containing: "Lot 63 D 351").exists, "closing the question left the plan")
    }

    /// A stored target that no document leads to, removed from its row's own menu.
    func testAStoredTargetsRemovalPointsAtItsRow() throws {
        try openThePlan()
        let question = "Remove this stored target?"
        let row = scrollTo(text(containing: "Lot 54 D 423"), "the stored target")
        row.press(forDuration: 1.2)
        tapMenuItem("Remove Stored Target")
        requireQuestion(question)
        requireItPoints(at: row, named: "the stored target's row")
        XCTAssertTrue(row.exists, "the stored target left the list while its question was up")
        closeTheQuestion(question)
        XCTAssertTrue(row.waitForExistence(timeout: 5), "closing the question removed the stored target")

        row.press(forDuration: 1.2)
        tapMenuItem("Remove Stored Target")
        requireQuestion(question)
        try questionButton("Remove Stored Target").tap()
        XCTAssertTrue(row.waitForNonExistence(timeout: Self.patience), "the stored target is still listed after its removal")
    }

    /// A priority tier, asked from a swipe and from Edit's own Delete.
    func testATiersDeletePointsAtItsRow() throws {
        try openThePlan()
        try theMenu().tap()
        tapMenuItem("Priority Tiers…")
        let question = "Delete “\(Self.tierName)”?"
        let row = try require(tierRow, "the tier is not listed")
        row.swipeLeft()
        let reveal = app.buttons["Delete"].firstMatch
        XCTAssertTrue(reveal.waitForExistence(timeout: Self.patience), "the swipe revealed no Delete")
        reveal.tap()
        requireQuestion(question)
        requireItPoints(at: row, named: "the tier's row")
        Thread.sleep(forTimeInterval: 2)
        XCTAssertTrue(app.staticTexts[question].firstMatch.exists, "the question closed by itself, unanswered")
        XCTAssertTrue(row.exists, "the tier left the list while its question was up")
        closeTheQuestion(question)

        app.navigationBars.buttons["Edit"].firstMatch.tap()
        // The round minus beside a row, whose name VoiceOver reads as "Remove" and the tier's.
        let minus = app.collectionViews.images["remove"].firstMatch
        let remove = minus.exists ? minus : app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Remove'")).firstMatch
        XCTAssertTrue(remove.waitForExistence(timeout: Self.patience), "Edit shows no way to delete a tier. Tree:\n\(app.debugDescription)")
        remove.tap()
        if reveal.waitForExistence(timeout: 3) { reveal.tap() }
        requireQuestion(question)
        requireItPoints(at: row, named: "the tier's row, from Edit")
        try questionButton("Delete Tier").tap()
        XCTAssertTrue(row.waitForNonExistence(timeout: Self.patience), "the tier is still listed after its Delete")
    }

    // MARK: - The packet

    /// The packet is the next page of the visit's own sheet, with no *Done* of its own, and Back goes to the visit. A topic
    /// typed there is still in its field when the packet is opened again.
    ///
    /// Until row L200 the packet was a sheet over the visit's, with the same title, so from a project's home three stood on one
    /// another. The visit's bar is what tells: under a sheet it's still in the tree, and in one stack it has become the packet's.
    /// *Done* saved a topic that was half a second old or less. Nothing here can tap that soon, so
    /// `tripPacketSheetFinishCommitsBeforeClosing` in the unit target holds the page to saving as it leaves.
    func testThePacketIsAPageOfTheVisitsSheet() throws {
        let topic = "How the National Security Council came to its files"
        try openThePlan()
        let bar = try openThePacket()
        XCTAssertFalse(app.navigationBars["Archives Visit"].exists, "the visit's bar is still there, so the packet is a sheet over it")
        let buttons = bar.buttons.allElementsBoundByIndex.map(\.label)
        XCTAssertFalse(buttons.contains("Done"), "the packet has a Done of its own. Buttons: \(buttons)")
        XCTAssertTrue(bar.buttons["Share"].firstMatch.exists, "the packet's bar has no Share. Buttons: \(buttons)")
        keepScreenshot(named: "The packet")

        let field = try require(topicField, "the packet has no field for its topic")
        field.tap()
        field.typeText(topic)
        let back = bar.buttons["BackButton"].firstMatch
        XCTAssertTrue(back.exists, "the packet has no Back. Buttons: \(buttons)")
        back.tap()
        XCTAssertTrue(app.navigationBars["Archives Visit"].waitForExistence(timeout: Self.patience), "Back didn't go to the visit")
        XCTAssertTrue(text(containing: "Lot 63 D 351").waitForExistence(timeout: Self.patience), "the visit isn't as it was. Texts: \(texts())")

        _ = try openThePacket()
        XCTAssertEqual(try require(topicField, "the packet opened again has no field for its topic").value as? String, topic,
                       "the topic typed before Back was lost")
    }

    /// Opens the plan's packet: from its own button on an iPad, and from the plan's menu on an iPhone. Returns the packet's bar, once
    /// the packet has been made.
    private func openThePacket() throws -> XCUIElement {
        let button = app.navigationBars["Archives Visit"].buttons["Export packet"].firstMatch
        if button.waitForExistence(timeout: 3) {
            button.tap()
        } else {
            try theMenu().tap()
            tapMenuItem("Export packet")
        }
        let bar = app.navigationBars["Packet"]
        XCTAssertTrue(bar.waitForExistence(timeout: Self.patience),
                      "the packet didn't open as a page of its own name. Bars: \(app.navigationBars.allElementsBoundByIndex.map(\.identifier))")
        XCTAssertTrue(bar.buttons["Share"].firstMatch.waitForExistence(timeout: Self.patience), "the packet wasn't made. Texts: \(texts())")
        return bar
    }

    /// The packet's one field, which the system gives as a text view where it can grow and as a field where it can't.
    private var topicField: XCUIElement {
        let view = app.textViews.firstMatch
        return view.exists ? view : app.textFields.firstMatch
    }

    // MARK: - Steps

    /// Research ▸ Archives Visits.
    private func openThePlans() {
        XCTAssertTrue(navigator.select(.research).tapped, "no Research tab")
        let visits = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Archives Visits")).firstMatch
        XCTAssertTrue(visits.waitForExistence(timeout: 20), "Research shows no Archives Visits. Texts: \(texts())")
        visits.tap()
        XCTAssertTrue(app.navigationBars["Archives Visits"].waitForExistence(timeout: Self.patience), "the plans did not open")
    }

    /// The seeded plan, with its targets derived.
    private func openThePlan() throws {
        openThePlans()
        try require(planRow, "the seeded plan is not listed").tap()
        XCTAssertTrue(app.navigationBars["Archives Visit"].waitForExistence(timeout: Self.patience), "the plan did not open")
        XCTAssertTrue(text(containing: "Lot 63 D 351").waitForExistence(timeout: Self.patience),
                      "the plan shows no target. Texts: \(texts())")
    }

    private var planRow: XCUIElement { listRow(Self.planName, in: app.collectionViews) }

    /// The tier's row in the tiers' own list, which the button that adds one tells from the plan's behind it: that shows the tier too.
    private var tierRow: XCUIElement {
        listRow(Self.tierName, in: app.collectionViews.containing(NSPredicate(format: "label == %@", "Add a priority tier")))
    }

    /// The plan's menu: **Menu** on an iPhone, and **More** on an iPad.
    private func theMenu() throws -> XCUIElement {
        let bar = app.navigationBars["Archives Visit"]
        for label in ["Menu", "More"] {
            let button = bar.buttons[label].firstMatch
            if button.waitForExistence(timeout: 5) { return button }
        }
        return try XCTUnwrap(nil, "the plan's bar has no menu. Buttons: \(bar.buttons.allElementsBoundByIndex.map(\.label))")
    }

    /// Opens the target whose name holds `lot`. The last one stands at the foot of an iPad's sheet, so what it holds can open under the
    /// edge, where a list has no row until it's scrolled there.
    private func expand(_ lot: String) throws {
        scrollTo(text(containing: lot), lot).tap()
        // The headings inside it. The closed row says "Cited in 12 footnotes" too.
        let opened = NSPredicate(format: "label BEGINSWITH 'Published from this file:' OR label ENDSWITH ', not printed'")
        let heading = app.staticTexts.matching(opened).firstMatch
        if !heading.waitForExistence(timeout: 3) { scrollTo(heading, "\(lot) did not open: its first heading") }
    }

    /// The button under a target's first eight: a touch beside it does nothing, and it lists the rest, `hidden` among them.
    private func requireShowAll(_ kind: String, listing hidden: String, named label: String) throws {
        let button = scrollTo(app.buttons["archiveVisit.seedings.showAll.\(kind)"].firstMatch, "the Show all button")
        XCTAssertEqual(button.label, label)
        XCTAssertFalse(text(containing: hidden).exists, "fixture: \(hidden) is listed before the button is pressed")
        keepScreenshot(named: "Before \(label)")

        // The rest of the row, past the button's words. iOS gives the button its row's frame, so where the words end is worked out: from
        // the row's left edge, the most that a list indents them, and their own width.
        let words = (label as NSString).size(withAttributes: [.font: UIFont.preferredFont(forTextStyle: .caption1)]).width
        let beside = CGPoint(x: button.frame.maxX - 30, y: button.frame.midY)
        XCTAssertGreaterThan(beside.x, button.frame.minX + 80 + words + 20, "no room beside the button's words to touch: \(button.frame)")
        app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: beside.x, dy: beside.y)).tap()
        Thread.sleep(forTimeInterval: 1)
        XCTAssertTrue(button.exists, "a touch on the row beside the button pressed it")
        XCTAssertFalse(text(containing: hidden).exists, "a touch on the row beside the button listed every one")

        button.tap()
        XCTAssertTrue(button.waitForNonExistence(timeout: Self.patience), "the button is still there once every one is listed")
        scrollTo(text(containing: hidden), "\(hidden), one of the four that were hidden,")
        keepScreenshot(named: "After \(label)")
    }

    /// Scrolls the list until `element` can be touched, clear of the screen's foot, and returns it. A press down there is the system's,
    /// and a row whose middle is under the foot can still be hit, by XCTest's reckoning. The list's last row goes no higher than its end.
    @discardableResult
    private func scrollTo(_ element: XCUIElement, _ name: String) -> XCUIElement {
        _ = element.waitForExistence(timeout: 5)
        var lastSeen: CGFloat?
        for swipe in 0..<16 {
            if element.exists && element.isHittable {
                let middle = element.frame.midY
                if middle < app.frame.maxY - 110 || middle == lastSeen { return element }
                lastSeen = middle
            }
            // A slow drag that starts on a button scrolls nothing (L165), so they start at different heights.
            let start = [0.62, 0.55, 0.68][swipe % 3], isDown = swipe < 11
            let low = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: start))
            let high = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: start - 0.27))
            (isDown ? low : high).press(forDuration: 0.05, thenDragTo: isDown ? high : low, withVelocity: .slow, thenHoldForDuration: 0.2)
            Thread.sleep(forTimeInterval: 0.3)
        }
        XCTFail("\(name) is not on this screen. Texts: \(texts())")
        return element
    }

    private func tapMenuItem(_ label: String) {
        let item = app.buttons[label].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: Self.patience), "the menu has no \"\(label)\"")
        item.tap()
    }

    /// Waits for what `find` finds, asking it again each time, since it may be read as a text or as its whole row.
    private func require(_ find: @autoclosure () -> XCUIElement, _ message: String) throws -> XCUIElement {
        let deadline = Date().addingTimeInterval(Self.patience)
        repeat {
            let element = find()
            if element.exists { return element }
            Thread.sleep(forTimeInterval: 0.25)
        } while Date() < deadline
        return try XCTUnwrap(nil, "\(message). Texts: \(texts())")
    }

    // MARK: - The question

    private func requireQuestion(_ title: String) {
        XCTAssertTrue(app.staticTexts[title].firstMatch.waitForExistence(timeout: Self.patience),
                      "nothing asked \"\(title)\" Texts: \(texts())")
    }

    /// The question's own button `label`, in whichever form the device presents it.
    private func questionButton(_ label: String) throws -> XCUIElement {
        let candidates = [app.popovers.buttons[label], app.sheets.buttons[label], app.alerts.buttons[label]]
        let deadline = Date().addingTimeInterval(Self.patience)
        repeat {
            if let found = candidates.first(where: \.exists) { return found }
            Thread.sleep(forTimeInterval: 0.25)
        } while Date() < deadline
        return try XCTUnwrap(nil, "the question offers no \"\(label)\" Tree:\n\(app.debugDescription)")
    }

    /// Closes the question without answering it: its Cancel, or a tap outside a popover, which draws none.
    private func closeTheQuestion(_ title: String) {
        let cancels = [app.alerts.buttons["Cancel"].firstMatch, app.sheets.buttons["Cancel"].firstMatch]
        if let cancel = cancels.first(where: \.exists) {
            cancel.tap()
        } else {
            XCTAssertTrue(UITestPresentation.tapOutsidePopover(in: app), "the question has no Cancel and no popover to tap outside")
        }
        XCTAssertTrue(app.staticTexts[title].firstMatch.waitForNonExistence(timeout: Self.patience), "the question did not close")
    }

    /// The open question's popover, read once it has stopped moving.
    private func requirePopover(named name: String) throws -> CGRect {
        let popover = app.popovers.firstMatch
        XCTAssertTrue(popover.waitForExistence(timeout: Self.patience), "\(name)'s question is no popover. Tree:\n\(app.debugDescription)")
        var frame = popover.frame
        for _ in 0..<10 {
            Thread.sleep(forTimeInterval: 0.3)
            let now = popover.frame
            if now == frame { break }
            frame = now
        }
        keepScreenshot(named: "Where \(name)'s question points")
        return frame
    }

    /// Requires the open question to point at the list row that holds `element`: above or below the row, clear of its middle, with the
    /// facing edge at the row's; or beside the words that were touched; or, where it's taller than the room above and below, from the
    /// row's own edge (L174's rule, `SettingsDeleteQuestionTests`).
    private func requireItPoints(at element: XCUIElement, named name: String) {
        guard let popover = try? requirePopover(named: name) else { return }
        // A button's frame is its row's. The arrow points at its name, a text inside it.
        let words = element.staticTexts.firstMatch
        let asked = words.exists ? words.frame : element.frame
        let middle = CGPoint(x: asked.midX, y: asked.midY)
        let row = app.cells.allElementsBoundByIndex.map(\.frame).first { $0.contains(middle) } ?? asked
        func meet(_ a: CGFloat, _ b: CGFloat) -> Bool { abs(a - b) <= Self.adjacency }
        let isAcross = popover.minX <= row.maxX && popover.maxX >= row.minX
        let above = isAcross && popover.maxY <= row.midY && meet(popover.maxY, row.minY)
        let below = isAcross && popover.minY >= row.midY && meet(popover.minY, row.maxY)
        let besideWords = popover.minY <= asked.midY && popover.maxY >= asked.midY
            && (meet(popover.minX, asked.maxX) || meet(popover.maxX, asked.minX))
        let room = max(row.minY - app.frame.minY, app.frame.maxY - row.maxY)
        let overRow = isAcross && popover.height > room && (meet(popover.minY, row.minY) || meet(popover.maxY, row.maxY))
        print("[L175] \(name): popover \(popover), row \(row), asked \(asked)")
        XCTAssertTrue(above || below || besideWords || overRow,
                      "the question doesn't point at \(name): popover \(popover), row \(row), asked \(asked)")
    }

    // MARK: - Queries

    /// A text that holds `words`, or whatever else reads them: a row can be read as one button.
    private func text(containing words: String) -> XCUIElement {
        let holds = NSPredicate(format: "label CONTAINS %@", words)
        let text = app.staticTexts.matching(holds).firstMatch
        return text.exists ? text : app.descendants(matching: .any).matching(holds).firstMatch
    }

    /// The row of `lists` whose words begin with `name`: a text of its own, or a button that reads the whole row (L174's rule).
    private func listRow(_ name: String, in lists: XCUIElementQuery) -> XCUIElement {
        let text = lists.staticTexts[name].firstMatch
        return text.exists ? text
            : lists.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
    }

    private func texts() -> String {
        app.staticTexts.allElementsBoundByIndex.prefix(40).map { "\"\($0.label)\"" }.joined(separator: ", ")
    }

    private func keepScreenshot(named name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}

// MARK: - EditingWhileIndexingTests (row L200)

/// A list in *Edit* while the app is indexing: a row's round minus opens its **Delete**, and that stays until it's touched.
///
/// Row L182 found it in a visit's *Priority Tiers*, on an iPhone 17 with the whole library to index: the rows slid aside and
/// back, and **Delete** was gone before it could be tapped, five times of five, in 1.1.1 as well. The Research tab, which
/// presents the visits, read the indexing's progress in its own body, so each step drew it, and every sheet over it, again; and a
/// sheet drawn again starts its *Edit* anew where that is the system's own. The note editor's lists of tags and projects are
/// sheets like it.
///
/// ## The last row
/// The same tests found that deleting the last row of a collection's outline closed the app, with no indexing: as the swipe
/// closed, the row was asked for it once more, and read its entry by a place that the outline no longer had. So here the only
/// document of a collection is deleted by *Edit* and by a swipe, and then the last row of each kind, and the first.
///
/// ## The fixture
/// No library is needed. With `FRUS_UI_TEST_BUSY_INDEX` the app reports a volume finished every second, from the moment the test
/// signals and for as long as it runs (`UITestBrowseSeams.keepIndexingOnSignal(in:)`). The lists are the seeded visit's, the
/// seeded note's and the seeded collections' (`UITestProjectSeeder.lastRowsValue`).
///
/// ## Devices
/// **iPhone 17** (`OS=27.0`) **and iPad Pro 13-inch (M5)** (`OS=27.2`), allowing 600 s a test. Nothing skips.
///
/// Version history:
///   1.0 — 2026-12-31 (row L200): initial implementation
@MainActor
final class EditingWhileIndexingTests: XCTestCase {

    /// XCTest's first check of a slow query waits a second; see `CollectionEditorTitleTests.patience`.
    private static let patience: TimeInterval = 30
    /// How long **Delete** has to stay: four volumes finish meanwhile.
    private static let fourVolumes: TimeInterval = 4
    /// `UITestBrowseSeams.Signal.startIndexing`, repeated because a UI-test target can't import the app.
    private static let startIndexing = "bottsywattsy.FRUS-Explorer.uitest.start-indexing"

    private var app: XCUIApplication!

    /// Resolves tab destinations across every representation.
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    override func tearDown() async throws {
        UITestPresentation.dismissAnyPresentation(in: app)
        app?.terminate()
        app = nil
    }

    // MARK: - While the app is indexing

    /// A visit's tier, whose **Delete** only asks.
    func testATiersDeleteStaysOpen() throws {
        launch(["FRUS_UI_TEST_SEED_VISIT": "1"], startingOn: .research)
        XCTAssertTrue(navigator.select(.research).tapped, "no Research tab")
        let visits = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Archives Visits")).firstMatch
        XCTAssertTrue(visits.waitForExistence(timeout: Self.patience), "Research shows no Archives Visits. Texts: \(texts())")
        visits.tap()
        // `UITestVisitSeeder`'s names.
        let plan = element(beginning: "UI Test Archives Visit")
        XCTAssertTrue(plan.waitForExistence(timeout: Self.patience), "the seeded plan is not listed")
        plan.tap()
        let bar = app.navigationBars["Archives Visit"]
        XCTAssertTrue(bar.waitForExistence(timeout: Self.patience), "the plan did not open")
        // The plan's menu: **Menu** on an iPhone, and **More** on an iPad.
        let menu = bar.buttons.matching(NSPredicate(format: "label IN {'Menu', 'More'}")).firstMatch
        XCTAssertTrue(menu.waitForExistence(timeout: Self.patience), "the plan's bar has no menu")
        menu.tap()
        let tiers = app.buttons["Priority Tiers…"].firstMatch
        XCTAssertTrue(tiers.waitForExistence(timeout: Self.patience), "the menu has no Priority Tiers…")
        tiers.tap()
        let sheet = app.navigationBars["Priority Tiers"]
        XCTAssertTrue(sheet.waitForExistence(timeout: Self.patience), "Priority Tiers… opened nothing")

        let delete = try openTheFirstDelete(in: sheet, named: "A tier")
        try requireItStays(delete, named: "A tier")
        delete.tap()
        XCTAssertTrue(app.staticTexts["Delete “Read first”?"].firstMatch.waitForExistence(timeout: Self.patience),
                      "the tier's Delete asked nothing. Texts: \(texts())")
    }

    /// A collection's document at its defaults, which **Delete** takes at once.
    func testACollectionRowsDeleteStaysOpen() throws {
        launch(["FRUS_UI_TEST_SEED_PROJECT": "1"], startingOn: .collections)
        openCollection(Self.onlyDocument)
        let document = element(beginning: Self.documents[0])
        XCTAssertTrue(document.waitForExistence(timeout: Self.patience), "the collection lists no document. Texts: \(texts())")
        let delete = try openTheFirstDelete(in: app, named: "A document")
        try requireItStays(delete, named: "A document")
        // The banner names a volume of the seam's own. Without it the test would pass over an app at rest.
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "uitest-indexing")).firstMatch.exists,
                      "the app isn't indexing. Texts: \(texts())")
        delete.tap()
        requireItHasGone(document, "the document")
    }

    /// The note editor's list of projects, where **Edit** gives each row a handle to drag it by. A list that starts its *Edit* anew
    /// at each step of the indexing is never at rest, and a touch waits a minute for it before and after.
    func testTheNotePickersListComesToRest() throws {
        launch(["FRUS_UI_TEST_SEED_NOTE": "1", "FRUS_UI_TEST_SEED_PROJECT": "1"], startingOn: .research)
        XCTAssertTrue(navigator.select(.research, resolveTimeout: 15).tapped, "no Research tab")
        let cell = app.cells.containing(NSPredicate(format: "label BEGINSWITH 'All Notes'")).firstMatch
        let notes = cell.exists ? cell : app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'All Notes'")).firstMatch
        XCTAssertTrue(notes.waitForExistence(timeout: Self.patience), "Research has no All Notes. Texts: \(texts())")
        notes.tap()
        // `UITestResearchSeeder.noteBody`.
        let note = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'UI Test Research Note'")).firstMatch
        XCTAssertTrue(note.waitForExistence(timeout: Self.patience), "All Notes doesn't list the seeded note. Texts: \(texts())")
        note.tap()
        let projects = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Projects. '")).firstMatch
        for _ in 0..<6 where !(projects.exists && projects.isHittable) { app.swipeUp() }
        XCTAssertTrue(projects.exists && projects.isHittable, "the note's editor has no Projects. Texts: \(texts())")
        projects.tap()
        let edit = app.toolbars.buttons["Edit"].firstMatch, done = app.toolbars.buttons["Done"].firstMatch
        XCTAssertTrue(edit.waitForExistence(timeout: 8), "the list of projects has no Edit. Tree:\n\(app.debugDescription)")
        // It has to stay, too.
        Thread.sleep(forTimeInterval: 1.5)
        XCTAssertTrue(edit.exists, "the list of projects closed by itself")
        edit.tap()
        XCTAssertTrue(done.waitForExistence(timeout: Self.patience))

        try signalIndexing()
        let began = Date()
        done.tap()
        let took = Date().timeIntervalSince(began)
        print("[L200] Done took \(String(format: "%.1f", took)) s in the list of projects, with the app indexing")
        XCTAssertLessThan(took, 45, "the list was never at rest in Edit while the app was indexing")
    }

    // MARK: - The end of a collection's outline

    /// A collection's only document, by *Edit*.
    func testACollectionsOnlyDocumentIsDeletedInEdit() throws {
        launch(["FRUS_UI_TEST_SEED_PROJECT": "1"], startingOn: .collections, indexes: false)
        openCollection(Self.onlyDocument)
        let document = element(beginning: Self.documents[0])
        XCTAssertTrue(document.waitForExistence(timeout: Self.patience), "the collection lists no document. Texts: \(texts())")
        try openTheFirstDelete(in: app, named: "A document").tap()
        requireItHasGone(document, "the document")
    }

    /// And by a swipe, which is the shortest way there.
    func testACollectionsOnlyDocumentIsDeletedByASwipe() throws {
        launch(["FRUS_UI_TEST_SEED_PROJECT": "1"], startingOn: .collections, indexes: false)
        openCollection(Self.onlyDocument)
        try deleteBySwipe(element(beginning: Self.documents[0]), "the document")
    }

    /// The last row of each kind: a third document, a heading, a note block that's empty, and one with text, which asks first. The
    /// two documents before it stay. Then the first of those two.
    func testTheLastRowOfEachKindIsDeleted() throws {
        launch(["FRUS_UI_TEST_SEED_PROJECT": "rows"], startingOn: .collections, indexes: false)
        // `UITestProjectSeeder.seedLastRows(context:)`.
        for (collection, asks) in [("UI Test Ends in a Document", false), ("UI Test Ends in a Heading", false),
                                   ("UI Test Ends in an Empty Note", false), ("UI Test Ends in a Note", true)] {
            openCollection(collection)
            let first = element(beginning: Self.documents[0]), second = element(beginning: Self.documents[1])
            XCTAssertTrue(second.waitForExistence(timeout: Self.patience), "\(collection) lists no second document. Texts: \(texts())")
            let last = try XCTUnwrap(rowUnder(second), "\(collection) has no row under its second document. Texts: \(texts())")
            swipe(over: last)
            let delete = app.buttons["Delete"].firstMatch
            XCTAssertTrue(delete.waitForExistence(timeout: Self.patience), "\(collection): a swipe opened no Delete")
            delete.tap()
            if asks {
                let answer = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Delete '")).firstMatch
                XCTAssertTrue(answer.waitForExistence(timeout: Self.patience), "\(collection): Delete asked nothing. Texts: \(texts())")
                answer.tap()
            }
            Thread.sleep(forTimeInterval: 1.5)
            XCTAssertEqual(app.state, .runningForeground, "\(collection): the app closed as its last row went")
            let left = rowUnder(second).map { abs($0.height - last.height) < 1 && abs($0.minY - last.minY) < 1 } ?? false
            XCTAssertFalse(left, "\(collection): Delete left the last row in place")
            XCTAssertTrue(first.exists && second.exists, "\(collection): a document before the last row went with it. Texts: \(texts())")

            try deleteBySwipe(first, "\(collection)'s first document")
            XCTAssertTrue(second.exists, "\(collection): the second document went with the first. Texts: \(texts())")
            guard UIDevice.current.userInterfaceIdiom == .phone else { continue }
            app.navigationBars.buttons.firstMatch.tap()
        }
    }

    // MARK: - Steps

    /// `UITestProjectSeeder.collectionName`.
    private static let onlyDocument = "UI Test Unattached Collection"
    /// What a collection's rows read for the fixture volume's first two documents, d1 and d2. Without the volume they read the ids.
    private static let documents = ["Document UI Test Document One", "Document UI Test Document Two"]

    private func openCollection(_ name: String) {
        XCTAssertTrue(navigator.select(.collections, resolveTimeout: 15).tapped, "no Collections tab")
        let collection = app.collectionViews.staticTexts[name].firstMatch
        XCTAssertTrue(collection.waitForExistence(timeout: Self.patience), "\(name) is not listed. Texts: \(texts())")
        collection.tap()
    }

    private func launch(_ environment: [String: String], startingOn tab: TabDestination, indexes: Bool = true) {
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        // In every launch, since the volume stays on the simulator from one test to the next.
        if tab == .collections { app.launchEnvironment["FRUS_UI_TEST_SEED_VOLUME"] = "frus1961-63v06" }
        if indexes { app.launchEnvironment["FRUS_UI_TEST_BUSY_INDEX"] = "1" }
        for (key, value) in environment { app.launchEnvironment[key] = value }
        app.launchArguments = UITestLaunch.arguments(startingOn: tab)
        app.launch()
    }

    /// Has the app begin to index, and gives it a volume's time.
    private func signalIndexing() throws {
        XCTAssertEqual(notify_post(Self.startIndexing), UInt32(NOTIFY_STATUS_OK), "the system refused the signal, so the app isn't indexing")
        Thread.sleep(forTimeInterval: 1)
    }

    /// Presses **Edit**, then the first row's round minus.
    ///
    /// - Parameters:
    ///   - place: Where **Edit** is.
    ///   - row: What the row is, for a failure.
    /// - Returns: The **Delete** that the minus opened.
    private func openTheFirstDelete(in place: XCUIElement, named row: String) throws -> XCUIElement {
        let edit = place.buttons["Edit"].firstMatch
        XCTAssertTrue(edit.waitForExistence(timeout: Self.patience), "there is no Edit. Texts: \(texts())")
        edit.tap()
        // The round minus beside a row: an image, or a button that VoiceOver reads as "Remove" and the row's name.
        let image = app.collectionViews.images["remove"].firstMatch
        let button = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Remove'")).firstMatch
        XCTAssertTrue(image.waitForExistence(timeout: 10) || button.exists, "Edit shows no way to delete a row. Tree:\n\(app.debugDescription)")
        (image.exists ? image : button).tap()
        let delete = app.buttons["Delete"].firstMatch
        XCTAssertTrue(delete.waitForExistence(timeout: 5), "\(row)'s round minus opened no Delete")
        return delete
    }

    /// Requires an open **Delete** to stay while the app indexes four volumes.
    private func requireItStays(_ delete: XCUIElement, named row: String) throws {
        let began = Date()
        try signalIndexing()
        while Date().timeIntervalSince(began) < Self.fourVolumes + 1 {
            XCTAssertTrue(delete.exists, """
                \(row)'s Delete was gone \(String(format: "%.1f", Date().timeIntervalSince(began))) s after the app began to index
                """)
            Thread.sleep(forTimeInterval: 0.2)
        }
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "\(row)'s Delete after four volumes"
        shot.lifetime = .keepAlways
        add(shot)
    }

    private func requireItHasGone(_ row: XCUIElement, _ what: String) {
        XCTAssertTrue(row.waitForNonExistence(timeout: Self.patience), "\(what)'s Delete did nothing")
        XCTAssertEqual(app.state, .runningForeground, "the app closed as \(what)'s row went")
    }

    private func deleteBySwipe(_ row: XCUIElement, _ what: String) throws {
        XCTAssertTrue(row.waitForExistence(timeout: Self.patience), "\(what) isn't listed. Texts: \(texts())")
        swipe(over: row.frame)
        let delete = app.buttons["Delete"].firstMatch
        XCTAssertTrue(delete.waitForExistence(timeout: Self.patience), "a swipe over \(what) opened no Delete. Tree:\n\(app.debugDescription)")
        delete.tap()
        requireItHasGone(row, what)
    }

    /// A finger from the right of a row to its middle, which opens the row's **Delete** and goes no further.
    private func swipe(over frame: CGRect) {
        let list = app.collectionViews.allElementsBoundByIndex.map(\.frame).filter { $0.contains(CGPoint(x: frame.midX, y: frame.midY)) }
            .min { $0.width < $1.width } ?? app.frame
        let from = app.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: list.maxX - 40, dy: frame.midY))
        from.press(forDuration: 0.05, thenDragTo: from.withOffset(CGVector(dx: -150, dy: 0)), withVelocity: 500, thenHoldForDuration: 0.2)
    }

    /// The frame of the list's row right under an element's own.
    private func rowUnder(_ element: XCUIElement) -> CGRect? {
        let frames = app.cells.allElementsBoundByIndex.map(\.frame), middle = CGPoint(x: element.frame.midX, y: element.frame.midY)
        guard let own = frames.filter({ $0.contains(middle) }).min(by: { $0.height < $1.height }) else { return nil }
        return frames.filter { abs($0.minX - own.minX) < 2 && $0.minY >= own.maxY - 2 && $0.minY < own.maxY + 12 && $0.height > 10 }
            .min { $0.minY < $1.minY }
    }

    /// The text that begins with `name`, or whatever else reads it: a row can be read as one button.
    private func element(beginning name: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
    }

    private func texts() -> String {
        app.staticTexts.allElementsBoundByIndex.prefix(40).map { "\"\($0.label)\"" }.joined(separator: ", ")
    }
}
