// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import XCTest

/// The note in Browse of a volume that the Office of the Historian has published since the app was made, and the line on that volume's
/// page (row L205, the owner's answers 933 and 988).
///
/// The app is launched as one made before `frus1981-88v16` was out: `FRUS_UI_TEST_UNLISTED_VOLUMES` takes the volume from the
/// bundled list, `FRUS_UI_TEST_NEW_VOLUME_DAY` has the device know its day from a launch before, so nothing here waits for the
/// network, and `FRUS_UI_TEST_NOW` sets the app's clock. On a Mac with a network the app reads the Office's list as well, and finds
/// the same volume with the same day in it.
///
/// - On the volume's day Browse opens with the note, which names the volume and the day; *View Volume* opens its page, whose line
///   says what waits for an app update; and the note is gone from then on, at the next launch too.
/// - The day before, Browse says nothing of it, and the root's search doesn't find it.
///
/// `NewVolumeStoreTests` holds which lists have the volume and from when, and `NewVolumeNoticeTests` the words.
///
/// Devices: an iPhone 17 and an iPad Pro 13-inch (M5) (`Planning/UI-Test-Destinations-Runbook.md`, `NewVolumeNoteTests`). No test
/// skips.
///
/// Version history:
///   1.0 — 2026-12-29 (row L205): initial implementation
//
// Note: the XCUI APIs are main-actor isolated, so the class is `@MainActor` and overrides the ASYNC
// `setUp`/`tearDown` (see the note at the head of `UIObstructionTests`).
@MainActor
final class NewVolumeNoteTests: XCTestCase {

    /// The volume the app is launched without, its title as the note gives it, and its day.
    private static let volumeId = "frus1981-88v16", volumeTitle = "1981–1988, Volume XVI, South America", day = "2026-09-18"

    /// The note's title.
    private static let noteTitle = "New in the series"

    var app: XCUIApplication!

    /// Resolves tab destinations across every representation. Shared with every other suite.
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    override func setUp() async throws {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        app = nil
    }

    /// Launches on Browse, listing every volume, with the app's clock at noon in Washington on `today`.
    ///
    /// - Parameter forgetting: Whether the launch shows a note that an earlier run closed.
    private func launch(today: String, forgetting: Bool) {
        app = XCUIApplication()
        app.launchEnvironment = [
            "FRUS_UI_TEST_MODE": "1", "FRUS_UI_TEST_SHOW_WHATS_NEW": "1", "FRUS_UI_TEST_UNLISTED_VOLUMES": Self.volumeId,
            "FRUS_UI_TEST_NEW_VOLUME_DAY": Self.day, "FRUS_UI_TEST_NOW": "\(today)T16:00:00Z",
            "FRUS_UI_TEST_FORGET_WHATS_NEW": forgetting ? "1" : "0",
        ]
        app.launchArguments = UITestLaunch.arguments() + ["-frus.filterDownloadedOnly", "NO"]
        app.launch()
        _ = navigator.select(.browse).tapped
        XCTAssertTrue(app.buttons["browse.root.subseriesTile"].firstMatch.waitForExistence(timeout: 30), "Browse's root didn't open.")
    }

    /// The note's title, on screen.
    private var note: XCUIElement { app.staticTexts[Self.noteTitle].firstMatch }

    /// Goes back from the volume's page to Browse's root: the bar's Back on a phone, the detail pane's own beside the root on an
    /// iPad, where the root never left.
    private func goBack() {
        let barBack = app.navigationBars.buttons["BackButton"].firstMatch
        if barBack.waitForExistence(timeout: 3) { return barBack.tap() }
        let paneBack = app.buttons["Back"].firstMatch
        if paneBack.exists { paneBack.tap() }
    }

    func testTheNoteOpensTheVolumeAndDoesNotComeBack() throws {
        launch(today: Self.day, forgetting: true)
        XCTAssertTrue(note.waitForExistence(timeout: 20), "On the volume's own day Browse has no note of it.")
        let sentence = app.staticTexts.matching(NSPredicate(
            format: "label BEGINSWITH %@", "The Office of the Historian published part of “\(Self.volumeTitle)” on ")).firstMatch
        XCTAssertTrue(sentence.exists, "The note doesn't name the volume.")
        XCTAssertTrue(sentence.label.contains("2026") && sentence.label.contains("18"), "The note names no day: \(sentence.label)")
        XCTAssertTrue(sentence.label.hasSuffix("Download the volume to read it."), "The note doesn't say what to do: \(sentence.label)")
        keepScreenshot(named: "The note in Browse")

        let offer = app.buttons["browse.whatsNew.offer"].firstMatch
        XCTAssertEqual(offer.label, "View Volume")
        offer.tap()
        let line = app.descendants(matching: .any)["volume.newVolume.line"].firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: 20), "*View Volume* didn't open the volume's page, or the page has no line.")
        XCTAssertTrue(line.label.hasPrefix("This volume came out on "), "The line reads: \(line.label)")
        keepScreenshot(named: "The volume's page")

        goBack()
        XCTAssertTrue(app.buttons["browse.root.subseriesTile"].firstMatch.waitForExistence(timeout: 15), "Back didn't return to Browse's root.")
        XCTAssertFalse(note.exists, "The note is still there after it was taken.")
        app.terminate()

        launch(today: Self.day, forgetting: false)
        XCTAssertFalse(note.waitForExistence(timeout: 5), "The note came back at the next launch.")
    }

    func testTheDayBeforeNothingIsSaid() throws {
        launch(today: "2026-09-17", forgetting: true)
        XCTAssertFalse(note.waitForExistence(timeout: 5), "Browse tells of the volume before the Office publishes it.")
        search(for: "South America")
        XCTAssertFalse(result.waitForExistence(timeout: 5), "Browse's search finds the volume before the Office publishes it.")
        app.terminate()

        // The control: on the day the same search finds it.
        launch(today: Self.day, forgetting: true)
        search(for: "South America")
        XCTAssertTrue(result.waitForExistence(timeout: 15), "Browse's search doesn't find the volume on its day.")
    }

    /// The volume's row among what the root's search finds.
    private var result: XCUIElement {
        app.descendants(matching: .any)["browse.root.searchResult.\(Self.volumeId)"].firstMatch
    }

    /// Types `words` into the search field of Browse's root, once the field holds the keyboard (`VolumeAnnotationsSectionTests`' note
    /// on an iPad's first keyboard).
    private func search(for words: String) {
        let field = app.textFields["browse.root.searchField"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10), "Browse's root has no search field.")
        for _ in 0..<3 {
            field.tap()
            Thread.sleep(forTimeInterval: 1.5)
            if (field.value(forKey: "hasKeyboardFocus") as? Bool) == true { break }
        }
        field.typeText(words)
    }

    /// Keeps a screenshot in the result bundle, to be looked at by eye.
    private func keepScreenshot(named name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
