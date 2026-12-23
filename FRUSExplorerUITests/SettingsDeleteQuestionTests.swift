// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import XCTest

// MARK: - SettingsDeleteQuestionTests (L174)

/// What Settings asks before it deletes, on an iPhone and an iPad (L174, the owner's answers 788, 792, 794 and 813).
///
/// ## The five lists
/// Until L174 a swipe deleted a tag, a project, a summary prompt, a working corpus or a saved search at once, with no
/// question and no undo, on every device that syncs. Each test here swipes a seeded row, with animations on, as a reader
/// has them, and requires the question by name with what it says, the row still listed two seconds later, the row still
/// listed once the question is closed unanswered, and the row gone only after the question's own Delete. The row menus of
/// a working corpus and a saved search ask the same question.
///
/// ## Where a question points
/// On these devices a confirmation is a popover whose arrow points at the view that carries it. Eleven of Settings'
/// questions hung on the whole page, so their arrows pointed at whatever stood in its middle. A question about a row must
/// stand where the system puts one that points at it (``anchorFailure(_:row:asked:screen:)``), and one is asked from two
/// rows far apart where a screen has two. A working corpus's question is an alert, which points at nothing.
///
/// ## Fix iCloud Sync
/// The message that says to quit never showed on an iPhone or iPad: the welcome replaced Settings as the reader confirmed.
/// `testFixICloudSyncSaysToQuitAndWaits` walks it with animations on, as the walk that found it did. A UI test's request
/// is never stored (`AppState.requestFixICloudSync`), so nothing is cleared at the simulator's next launch.
///
/// ## Devices
/// **iPhone 17** (`OS=27.0`) **and iPad Pro 13-inch (M5)** (`OS=27.2`), allowing 900 s a test. Nothing skips.
///
/// Version history:
///   1.0 — L174: initial implementation
@MainActor
final class SettingsDeleteQuestionTests: XCTestCase {

    /// XCTest's first check of a slow query waits a second; see `CollectionEditorTitleTests.patience`.
    private static let patience: TimeInterval = 30
    /// How far a popover's facing edge may stand from its row's: its arrow, with room to spare (`VolumeRemovalTests`).
    private static let adjacency: CGFloat = 24

    var app: XCUIApplication!

    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    override func tearDown() async throws {
        UITestPresentation.dismissAnyPresentation(in: app)
        app?.terminate()
        app = nil
        try await super.tearDown()
    }

    // MARK: - The five lists

    func testATagsSwipeAsks() throws {
        launch(["FRUS_UI_TEST_SEED_TAG": "1"])
        openInSettings("Tags")
        try requireTheSwipeToAsk(about: "UI Test Tag", saying: "The app removes it from 4 documents")
    }

    func testAProjectsSwipeAsks() throws {
        launch(["FRUS_UI_TEST_SEED_PROJECT": "1"])
        openInSettings("Projects")
        try requireTheSwipeToAsk(about: "UI Test Project", saying: "Its research question and focus settings go with it")
    }

    func testAPromptsSwipeAsks() throws {
        launch(["FRUS_UI_TEST_SEED_PROJECT": "export"])
        openInSettings("Summarization")
        try requireTheSwipeToAsk(about: "UI Test Prompt", saying: "on your other devices too")
    }

    func testAVolumeScopesSwipeAsks() throws {
        launch(["FRUS_UI_TEST_SEED_SCOPE": "1"])
        openInSettings("Volume Scopes")
        try requireTheSwipeToAsk(about: "UI Test Scope", question: "Delete Scope?", saying: nil)
    }

    /// A working corpus's question is an alert: its list also names one, combines several and deletes several, each from a
    /// menu that has closed by the time the question is up.
    func testAWorkingCorpussSwipeAndMenuAsk() throws {
        launch(["FRUS_UI_TEST_SEED_CORPUS": "1"])
        openInSettings("Working Corpora")
        let name = "UI Test Working Corpus", saying = "Any corpora you made from it stay as they are."
        try requireTheMenuToAsk(about: name, saying: saying)
        try requireTheSwipeToAsk(about: name, saying: saying, points: false)
    }

    /// The seeded search supplies a smart collection, which its question names.
    func testASavedSearchsSwipeAndMenuAsk() throws {
        launch(["FRUS_UI_TEST_SEED_SAVED_SEARCH": "linked"], startingOn: .search)
        XCTAssertTrue(navigator.select(.search, resolveTimeout: 15).tapped, "Could not open the Search tab")
        let more = app.descendants(matching: .any).matching(identifier: "search.actions.more").firstMatch
        XCTAssertTrue(more.waitForExistence(timeout: Self.patience), "Search has no More menu")
        more.tap()
        tapMenuItem("Saved searches")
        let name = "UI Test Saved Search", saying = "the smart collection “UI Test Smart Collection,” which will have none without it"
        try requireTheMenuToAsk(about: name, saying: saying)
        try requireTheSwipeToAsk(about: name, saying: saying)
    }

    // MARK: - Where the other questions point

    /// The two questions Data & Recovery asks from its rows, one after the other, and the first of Erase Everything's.
    func testDataAndRecoverysQuestionsPointAtTheirRows() throws {
        launch([:])
        openInSettings("Data & Recovery")
        for (button, question) in [("Fix iCloud Sync", "Re-download everything from iCloud?"),
                                   ("Reset This Device", "Remove volumes and the index from this device?")] {
            let row = scrollTo(button)
            row.tap()
            requireQuestion(question)
            requireItPoints(at: row, named: button)
            closeTheQuestion(question)
        }
        scrollTo("Erase Everything…").tap()
        let erase = scrollTo("Erase Everything…", within: app.buttons)
        erase.tap()
        XCTAssertTrue(waitForSurface(), "Erase Everything's button asked nothing. Texts: \(texts())")
        requireItPoints(at: erase, named: "Erase Everything's button")
        XCTAssertTrue(UITestPresentation.tapOutsidePopover(in: app), "The question has no popover to tap outside")
    }

    /// A tag's page and a project's, whose Delete asks what the list's swipe does.
    func testATagsAndAProjectsPagePointAtTheirDelete() throws {
        launch(["FRUS_UI_TEST_SEED_TAG": "1", "FRUS_UI_TEST_SEED_PROJECT": "1"])
        for (pane, name, button) in [("Tags", "UI Test Tag", "Delete Tag"), ("Projects", "UI Test Project", "Delete Project")] {
            openInSettings(pane)
            row(name).tap()
            let delete = scrollTo(button, within: app.buttons)
            delete.tap()
            requireQuestion("Delete “\(name)”?")
            requireItPoints(at: delete, named: button)
            closeTheQuestion("Delete “\(name)”?")
            XCTAssertTrue(delete.exists, "Closing the question left the page")
            leaveThePage()
        }
    }

    // MARK: - Fix iCloud Sync

    /// Fix iCloud Sync's walk: the question, the message that says to quit, and a row that waits until it's canceled.
    func testFixICloudSyncSaysToQuitAndWaits() throws {
        launch([:])
        openInSettings("Data & Recovery")
        scrollTo("Fix iCloud Sync").tap()
        requireQuestion("Re-download everything from iCloud?")
        try questionButton("Fix iCloud Sync").tap()

        let message = app.alerts["Quit and Reopen to Finish"].firstMatch
        XCTAssertTrue(message.waitForExistence(timeout: Self.patience), """
            Nothing told the reader to quit and reopen. Bars: \(barTitles()). Texts: \(texts())
            """)
        keepScreenshot(named: "The message that says to quit")
        message.buttons["OK"].tap()
        XCTAssertTrue(app.navigationBars["Data & Recovery"].waitForExistence(timeout: Self.patience),
                      "Settings was replaced once the reader confirmed. Bars: \(barTitles())")
        let cancel = scrollTo("Cancel Fix iCloud Sync", within: app.buttons)
        XCTAssertTrue(text(containing: "Quit the app and open it again to finish").exists,
                      "The row doesn't say that it waits. Texts: \(texts())")
        keepScreenshot(named: "The row waits")

        // It says so after the screen has been left and opened again.
        leaveThePage()
        openInSettings("Data & Recovery")
        XCTAssertTrue(scrollTo("Cancel Fix iCloud Sync", within: app.buttons).exists, "The row forgot that it waits")
        cancel.tap()
        XCTAssertTrue(app.buttons["Cancel Fix iCloud Sync"].firstMatch.waitForNonExistence(timeout: Self.patience),
                      "Canceling left the row waiting")
        scrollTo("Fix iCloud Sync").tap()
        requireQuestion("Re-download everything from iCloud?")
    }

    // MARK: - Steps

    private func launch(_ environment: [String: String], startingOn tab: TabDestination = .settings) {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        for (key, value) in environment { app.launchEnvironment[key] = value }
        app.launchArguments = UITestLaunch.arguments(startingOn: tab)
        app.launch()
    }

    /// Settings, and the row whose name begins with `label`. The root is a lazy list, so a row below the fold is absent
    /// from the tree until it's scrolled to.
    private func openInSettings(_ label: String) {
        XCTAssertTrue(navigator.select(.settings, resolveTimeout: 15).tapped, "Could not open the Settings tab")
        scrollTo(label).tap()
    }

    /// Scrolls until an element whose label begins with `label` can be tapped, and returns it.
    @discardableResult
    private func scrollTo(_ label: String, within query: XCUIElementQuery? = nil) -> XCUIElement {
        let named = NSPredicate(format: "label BEGINSWITH %@", label)
        func candidates() -> [XCUIElement] {
            query.map { [$0.matching(named).firstMatch] }
                ?? [app.staticTexts.matching(named).firstMatch, app.buttons.matching(named).firstMatch]
        }
        _ = candidates()[0].waitForExistence(timeout: 5)
        for swipe in 0..<14 {
            if let found = candidates().first(where: { $0.exists && $0.isHittable }) { return found }
            swipe < 10 ? app.swipeUp(velocity: .slow) : app.swipeDown(velocity: .slow)
            Thread.sleep(forTimeInterval: 0.4)
        }
        XCTFail("\"\(label)\" is not on this screen. Bars: \(barTitles()). Texts: \(texts())")
        return candidates()[0]
    }

    /// Swipes `name`'s row, answers its question twice, and requires the row to stay until the question's Delete.
    private func requireTheSwipeToAsk(about name: String, question: String? = nil, saying: String?,
                                      points: Bool = true) throws {
        let question = question ?? "Delete “\(name)”?"
        // A prompt of the reader's own stands under the app's eight, below the fold, and a lazy list holds no such row yet.
        scrollTo(name)
        XCTAssertTrue(row(name).waitForExistence(timeout: Self.patience), "\"\(name)\" is not listed. Texts: \(texts())")
        swipeDelete(name)
        requireQuestion(question)
        if let saying { XCTAssertTrue(text(containing: saying).exists, "The question doesn't say \"\(saying)\": \(texts())") }
        if points { requireItPoints(at: row(name), named: name) }
        // R6a's trap: a swipe button with the destructive role animates the row out, and its question goes with it.
        Thread.sleep(forTimeInterval: 2)
        XCTAssertTrue(app.staticTexts[question].firstMatch.exists, "The question closed by itself, unanswered")
        XCTAssertTrue(row(name).exists, "\"\(name)\" left the list while its question was up")
        keepScreenshot(named: "\(name)'s question, from a swipe")
        closeTheQuestion(question)
        XCTAssertTrue(row(name).waitForExistence(timeout: 5), "Closing the question deleted \"\(name)\"")

        swipeDelete(name)
        requireQuestion(question)
        try questionButton("Delete").tap()
        XCTAssertTrue(row(name).waitForNonExistence(timeout: Self.patience), "\"\(name)\" is still listed after its Delete")
    }

    /// Opens `name`'s menu, taps its Delete, and requires the question, which it closes unanswered.
    private func requireTheMenuToAsk(about name: String, saying: String) throws {
        scrollTo(name)
        XCTAssertTrue(row(name).waitForExistence(timeout: Self.patience), "\"\(name)\" is not listed. Texts: \(texts())")
        row(name).press(forDuration: 1.2)
        tapMenuItem("Delete")
        let question = "Delete “\(name)”?"
        requireQuestion(question)
        XCTAssertTrue(text(containing: saying).exists, "The question doesn't say \"\(saying)\": \(texts())")
        keepScreenshot(named: "\(name)'s question, from its menu")
        closeTheQuestion(question)
        XCTAssertTrue(row(name).waitForExistence(timeout: 5), "Closing the question deleted \"\(name)\"")
    }

    /// Swipes the row left, as a reader does, and taps the Delete it reveals.
    private func swipeDelete(_ name: String) {
        row(name).swipeLeft()
        let reveal = app.buttons["Delete"].firstMatch
        XCTAssertTrue(reveal.waitForExistence(timeout: Self.patience), "The swipe revealed no Delete on \"\(name)\"")
        reveal.tap()
    }

    private func tapMenuItem(_ label: String) {
        let item = app.buttons[label].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: Self.patience), "The menu has no \"\(label)\"")
        item.tap()
    }

    /// Back, to the list the page was opened from.
    private func leaveThePage() {
        let back = app.navigationBars.buttons.element(boundBy: 0)
        XCTAssertTrue(back.exists, "The page has no way back. Bars: \(barTitles())")
        back.tap()
        Thread.sleep(forTimeInterval: 1)
    }

    // MARK: - The question

    private func requireQuestion(_ title: String) {
        XCTAssertTrue(app.staticTexts[title].firstMatch.waitForExistence(timeout: Self.patience),
                      "Nothing asked \"\(title)\" Texts: \(texts())")
    }

    /// The question's own button `label`, in whichever form the device presents it.
    private func questionButton(_ label: String) throws -> XCUIElement {
        let candidates = [app.popovers.buttons[label], app.sheets.buttons[label], app.alerts.buttons[label]]
        let deadline = Date().addingTimeInterval(Self.patience)
        var found: XCUIElement?
        repeat {
            found = candidates.first { $0.exists }
            if found == nil { Thread.sleep(forTimeInterval: 0.25) }
        } while found == nil && Date() < deadline
        return try XCTUnwrap(found, "The question offers no \"\(label)\" Tree:\n\(app.debugDescription)")
    }

    /// Closes the question without deleting: an alert's or an action sheet's Cancel, or a tap outside a popover, which
    /// draws none. Under iOS 27 that is an iPhone's confirmation too.
    private func closeTheQuestion(_ title: String) {
        let cancels = [app.alerts.buttons["Cancel"].firstMatch, app.sheets.buttons["Cancel"].firstMatch]
        if let cancel = cancels.first(where: \.exists) {
            cancel.tap()
        } else {
            XCTAssertTrue(UITestPresentation.tapOutsidePopover(in: app), "The question has no Cancel and no popover to tap outside")
        }
        XCTAssertTrue(app.staticTexts[title].firstMatch.waitForNonExistence(timeout: Self.patience), "The question did not close")
    }

    /// Waits for a popover or an action sheet.
    private func waitForSurface() -> Bool {
        let deadline = Date().addingTimeInterval(Self.patience)
        while Date() < deadline {
            if app.popovers.firstMatch.exists || app.sheets.firstMatch.exists { return true }
            Thread.sleep(forTimeInterval: 0.25)
        }
        return false
    }

    /// Requires the open question to point at `element`, or at the list row that holds it.
    private func requireItPoints(at element: XCUIElement, named name: String) {
        let popover = app.popovers.firstMatch
        guard popover.exists else {
            // An action sheet stands at the screen's foot and points at nothing: an iPhone's, before iOS 27.
            XCTAssertTrue(app.sheets.firstMatch.exists, "The question is neither a popover nor an action sheet")
            return
        }
        // The popover's frame is read once it has stopped moving.
        var frame = popover.frame
        for _ in 0..<10 {
            Thread.sleep(forTimeInterval: 0.3)
            let now = popover.frame
            if now == frame { break }
            frame = now
        }
        let asked = words(of: element)
        let middle = CGPoint(x: asked.midX, y: asked.midY)
        let cell = app.cells.allElementsBoundByIndex.map(\.frame).first { $0.contains(middle) } ?? asked
        print("[L174] \(name): popover \(frame), row \(cell), asked \(asked)")
        keepScreenshot(named: "Where \(name)'s question points")
        if let failure = anchorFailure(frame, row: cell, asked: asked, screen: app.frame) {
            XCTFail("\(name)'s question doesn't point at it: \(failure). Popover \(frame), row \(cell), asked \(asked)")
        }
    }

    /// Where the words of `element` stand, which is what the arrow points at. A button's frame is its row's, so they are the text
    /// inside it. A button of words alone holds no such text (Erase Everything's, on an iPad under iOS 27.2): its words start at
    /// the card's margin, and are as wide as they're drawn.
    private func words(of element: XCUIElement) -> CGRect {
        let text = element.staticTexts.firstMatch
        if text.exists { return text.frame }
        guard element.elementType == .button else { return element.frame }
        let row = element.frame, margin: CGFloat = 20
        let width = (element.label as NSString).size(withAttributes: [.font: UIFont.preferredFont(forTextStyle: .body)]).width
        return CGRect(x: row.minX + margin, y: row.minY, width: width, height: row.height)
    }

    /// Why `popover` doesn't point at what asked, or `nil` when it does. An arrow has no frame to read, so this knows a
    /// question by the three places the system puts one (iOS 27.0, L174):
    /// - **above or below the row,** clear of its middle, with the facing edge at the row's (`VolumeRemovalTests`' rule);
    /// - **beside the name of what was tapped,** across from its middle, with the facing side at the name's end: a short one
    ///   leaves an iPhone the room, and the arrow points left at it;
    /// - **over the row, from the row's own edge,** where the question is taller than the room above the row and below it,
    ///   as Fix iCloud Sync's is on an iPhone.
    private func anchorFailure(_ popover: CGRect, row: CGRect, asked: CGRect, screen: CGRect) -> String? {
        func meet(_ a: CGFloat, _ b: CGFloat) -> Bool { abs(a - b) <= Self.adjacency }
        let isAcross = popover.minX <= row.maxX && popover.maxX >= row.minX
        if isAcross, popover.maxY <= row.midY, meet(popover.maxY, row.minY) { return nil }
        if isAcross, popover.minY >= row.midY, meet(popover.minY, row.maxY) { return nil }
        if popover.minY <= asked.midY, popover.maxY >= asked.midY,
           meet(popover.minX, asked.maxX) || meet(popover.maxX, asked.minX) { return nil }
        let room = max(row.minY - screen.minY, screen.maxY - row.maxY)
        if isAcross, popover.height > room, meet(popover.minY, row.minY) || meet(popover.maxY, row.maxY) { return nil }
        let gap = popover.midY < row.midY ? row.minY - popover.maxY : popover.minY - row.maxY
        return gap > 0 ? "it's \(Int(gap)) pt from the row" : "it stands over the row, and not from the row's edge"
    }

    // MARK: - Queries

    /// The list's row whose name is `name`: a text of its own, or the start of its button's label or of a text that reads
    /// the whole row.
    private func row(_ name: String) -> XCUIElement {
        let text = app.collectionViews.staticTexts[name].firstMatch
        if text.exists { return text }
        let named = NSPredicate(format: "label BEGINSWITH %@", name)
        let button = app.collectionViews.buttons.matching(named).firstMatch
        return button.exists ? button : app.collectionViews.staticTexts.matching(named).firstMatch
    }

    private func text(containing words: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", words)).firstMatch
    }

    private func texts() -> String {
        app.staticTexts.allElementsBoundByIndex.prefix(40).map { "\"\($0.label)\"" }.joined(separator: ", ")
    }

    private func barTitles() -> String {
        app.navigationBars.allElementsBoundByIndex.map(\.identifier).joined(separator: " | ")
    }

    private func keepScreenshot(named name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}

// MARK: - SettingsRowActionsVoiceOverTests (L174)

/// VoiceOver offers Delete once on a row of Settings' lists (L174). The swipe's Delete lost the destructive role, so its
/// button is hidden from VoiceOver, which offers the swipe as the row's action of itself; a row that kept both would read
/// Delete twice, as a collection's did until L110 (#2085).
///
/// How it listens, and why it runs alone on a simulator shut down before it: `CollectionListRowActionsTests`.
///
/// ## Devices
/// iPhone 17 (`OS=27.0`) and iPad Pro 13-inch (M5) (`OS=27.2`). It skips below iOS 27.
///
/// Version history:
///   1.0 — L174: initial implementation
@MainActor
final class SettingsRowActionsVoiceOverTests: XCTestCase {

    private static let tag = "UI Test Tag"
    private static let patience: TimeInterval = 30
    /// VoiceOver's own action, which it reads last.
    private static let activateDefault = "Activate Default"

    var app: XCUIApplication!

    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    override func tearDown() async throws {
        turnVoiceOverOff()
        app?.terminate()
        app = nil
        try await super.tearDown()
    }

    func testATagsRowOffersDeleteOnce() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("Listens through iOS 27's VoiceOver service") }
        continueAfterFailure = false
        turnVoiceOverOff()
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_TAG"] = "1"
        app.launchArguments = UITestLaunch.arguments(startingOn: .settings)
        app.launch()
        XCTAssertTrue(navigator.select(.settings, resolveTimeout: 15).tapped, "Could not open the Settings tab")
        let link = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Tags'")).firstMatch
        _ = link.waitForExistence(timeout: 5)
        for _ in 0..<10 where !(link.exists && link.isHittable) {
            app.swipeUp(velocity: .slow)
            Thread.sleep(forTimeInterval: 0.4)
        }
        link.tap()
        XCTAssertTrue(app.navigationBars["Tags"].waitForExistence(timeout: Self.patience), "Tags did not open")

        // Every tap is done; from here on only VoiceOver moves.
        let voiceOver = XCUIDevice.shared.voiceOverService
        try voiceOver.enable()
        var heard: [String]?
        var spokenOnTheWay: [String] = []
        for _ in 1...30 where heard == nil {
            let spoken = try voiceOver.moveForward().utterance
            guard spoken.hasPrefix(Self.tag) else { spokenOnTheWay.append(spoken); continue }
            var actions: [String] = []
            for _ in 1...10 {
                app.swipeUp()
                let action = try voiceOver.currentSpeech().utterance
                if action == Self.activateDefault { break }
                actions.append(action)
            }
            heard = actions
        }
        try voiceOver.disable()
        print("[L174 VoiceOver] actions: \(heard ?? [])")
        let actions = try XCTUnwrap(heard, "VoiceOver never reached \(Self.tag): \(spokenOnTheWay)")
        XCTAssertEqual(actions.filter { $0 == "Delete" }.count, 1, "VoiceOver offers Delete other than once: \(actions)")
    }

    /// Turns VoiceOver off if a test left it on.
    private func turnVoiceOverOff() {
        guard #available(iOS 27.0, *) else { return }
        let voiceOver = XCUIDevice.shared.voiceOverService
        if voiceOver.isEnabled { try? voiceOver.disable() }
    }
}

// MARK: - SettingsRowTouchTests (L174)

/// In Settings ▸ Connections, **Cancel** leaves the NARA key as it was, and **Save** stores the one that was typed (L174, the
/// owner's answer 855).
///
/// ## The defect it stops
/// The two share a row, and neither had a style of its own, so on an iPhone and an iPad one touch pressed both: a reader who
/// typed a key and thought better of it lost the one that was there. 1.1 has it too.
///
/// ## What it touches
/// The buttons themselves, as a reader does: a key typed and cancelled where there was none, one saved, and another typed over
/// it and cancelled. A key that is stored says *Saved* beside the button, so no *Saved* is what shows that none was. The values
/// are made up, and the test takes out what it stored. It skips where the simulator holds a key already, since it couldn't
/// put that one back.
///
/// ## Devices
/// **iPhone 17** (`OS=27.0`) **and iPad Pro 13-inch (M5)** (`OS=27.2`), allowing 600 s.
///
/// Version history:
///   1.0 — L174: initial implementation
@MainActor
final class SettingsRowTouchTests: XCTestCase {

    private static let patience: TimeInterval = 30

    var app: XCUIApplication!
    /// Whether a key was typed, and so may have been stored.
    private var hasTyped = false

    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    override func tearDown() async throws {
        if hasTyped { takeTheKeyOut() }
        app?.terminate()
        app = nil
        try await super.tearDown()
    }

    func testCancelLeavesTheKeyAsItWas() throws {
        openTheKeysScreen()
        try XCTSkipIf(!text("No key stored").waitForExistence(timeout: 5),
                      "This simulator holds a NARA key already, and the test couldn't put it back")

        type("first-made-up-key", after: "Add Key…")
        touch("Cancel")
        XCTAssertFalse(text("Saved").waitForExistence(timeout: 4), "Cancel stored the key that was typed")
        XCTAssertTrue(text("No key stored").exists, "After Cancel the screen says that a key is stored")

        type("first-made-up-key", after: "Add Key…")
        touch("Save")
        XCTAssertTrue(text("Saved").waitForExistence(timeout: Self.patience), "Save didn't store the key that was typed")
        XCTAssertTrue(text("Key stored").exists, "After Save the screen doesn't say that a key is stored")

        type("second-made-up-key", after: "Replace Key…")
        touch("Cancel")
        XCTAssertFalse(text("Saved").waitForExistence(timeout: 4), "Cancel stored the second key in place of the first")
        XCTAssertTrue(text("Key stored").exists, "After Cancel the first key is gone")
    }

    // MARK: - Steps

    private func openTheKeysScreen() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchArguments = UITestLaunch.arguments(startingOn: .settings)
        app.launch()
        _ = navigator.select(.settings, resolveTimeout: 15)
        for name in ["Connections", "NARA Catalog"] { row(name)?.tap() }
        _ = app.navigationBars["NARA Catalog"].waitForExistence(timeout: Self.patience)
    }

    /// Opens the field with `button`, and types `key` in it.
    private func type(_ key: String, after button: String) {
        row(button)?.tap()
        let field = app.secureTextFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: Self.patience), "\(button) opened no field")
        field.tap()
        hasTyped = true
        field.typeText(key)
    }

    /// Touches the button named `name`, beside the other.
    private func touch(_ name: String) {
        let button = app.buttons[name].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: Self.patience), "There is no \(name)")
        button.tap()
        XCTAssertTrue(app.secureTextFields.firstMatch.waitForNonExistence(timeout: Self.patience), "\(name) left the field open")
    }

    /// Takes out the key the test stored, from a new launch, since a failure can leave the field open.
    private func takeTheKeyOut() {
        app?.terminate()
        openTheKeysScreen()
        let remove = app.buttons["Remove Key"].firstMatch
        for _ in 0..<6 where !(remove.exists && remove.isHittable) { app.swipeUp(velocity: .slow) }
        guard remove.exists else { return }
        remove.tap()
        let yes = app.buttons["Remove"].firstMatch
        if yes.waitForExistence(timeout: Self.patience) { yes.tap() }
        _ = text("No key stored").waitForExistence(timeout: Self.patience)
    }

    /// The list's row, or the button in it, whose words start with `name`.
    private func row(_ name: String) -> XCUIElement? {
        let named = NSPredicate(format: "label BEGINSWITH %@", name)
        for swipe in 0..<14 {
            let found = [app.collectionViews.buttons.matching(named).firstMatch, app.collectionViews.staticTexts.matching(named).firstMatch]
                .first { $0.exists && $0.isHittable }
            if let found { return found }
            swipe < 9 ? app.swipeUp(velocity: .slow) : app.swipeDown(velocity: .slow)
            Thread.sleep(forTimeInterval: 0.4)
        }
        XCTFail("\"\(name)\" is not on this screen")
        return nil
    }

    private func text(_ words: String) -> XCUIElement { app.staticTexts[words].firstMatch }
}
