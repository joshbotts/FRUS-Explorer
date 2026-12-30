// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import XCTest

/// The Editors’ Annotations axis on a real Browse (the editors' annotations design, lane C,
/// `Planning/Editors-Annotations-Design-2026-11-06.md` §5.4 and §6):
/// - the root's door opens the axis, which lists each layer with how many volumes carry it, read by
///   VoiceOver as one sentence with the bundled file's counts; a layer opens its page, and the page's
///   drill opens the R-1 volume list with its caption;
/// - a row of a volume page's section opens its layer's page, whose drill lists that volume first,
///   with the note that says the reader came from it.
///
/// The counts are the shipped file's, which `AnnotationsAxisTests.theShippedFile` pins as well. The
/// tests keep screenshots of the axis, a layer's page and each list they reach, for a reader to check
/// the strips and rows by eye.
///
/// Lane D adds three more:
/// - at regular width the axis is a matrix, and a cell opens its era's volumes that carry the layer
///   (an iPad only: an iPhone draws no matrix, and the test skips there, naming why);
/// - the People browser says how many volumes tag their people, and its link opens People tagged's
///   page on the axis;
/// - Person Analytics says it too: on an iPhone its link closes the sheet and opens the page in
///   Browse, and in an iPad window, where Browse is in another window, it offers no link.
///
/// Devices: an iPhone 17 and an iPad Pro 13-inch (M5), both under iOS 27.0
/// (`Planning/UI-Test-Destinations-Runbook.md`, `AnnotationsAxisBrowseTests`): five tests, the
/// matrix test skipping on the iPhone.
///
/// Version history:
///   1.0 — 2026-11-06: the editors' annotations design, lane C
///   1.1 — 2026-11-06: lane D — `testAMatrixCellOpensItsErasVolumes`,
///          `testThePeopleBrowserSaysWhichVolumesTagPeople`, `testPersonAnalyticsSaysWhichVolumesTagPeople`
///   1.2 — L78 (#2121): the volume page's section is opened before its People row is tapped
///   1.3 — 2026-12-30 (row L205): each launch waits out the app's guide, which took the first test's taps on a fresh install
//
// Note: the XCUI APIs are main-actor isolated, so the class is `@MainActor` and overrides the ASYNC
// `setUp`/`tearDown` (see the note at the head of `UIObstructionTests`).
@MainActor
final class AnnotationsAxisBrowseTests: XCTestCase {

    /// The volume `BrowseNestedSectionTests` and `VolumeAnnotationsSectionTests` seed, which tags its
    /// people (120 of 120 documents).
    private static let seededVolumeId = "frus1961-63v06"

    /// Its subseries row's label, matched by name: the launch shows downloaded volumes only.
    private static let seededSubseriesLabel = "Subseries 1961-63"

    /// What VoiceOver reads for the axis's People tagged row, from the shipped file.
    private static let peopleRowSpoken =
        "People tagged: 288 of 553 volumes. Standard in the volumes covering 1955 on."

    var app: XCUIApplication!

    /// Resolves tab destinations across every representation. Shared with every other suite.
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_VOLUME"] = Self.seededVolumeId
        app.launchArguments = UITestLaunch.arguments(contentSizeCategory: nil)
            + ["-frus.filterDownloadedOnly", "YES"]
    }

    override func tearDown() async throws {
        // Person Analytics opens as a sheet on an iPhone; the next launch would restore it.
        UITestPresentation.dismissAnyPresentation(in: app)
        app = nil
    }

    /// Launches the app, and waits out the index a launch starts: at a device's first one the app opens its guide over the screen.
    private func launch() {
        app.launch()
        DownloadSeamWalk.settleAfterLaunch(in: app)
    }

    /// The element with `identifier`, of any type.
    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    /// Swipes up until `element` is present and hittable. A SwiftUI `List` is lazy, so a row below
    /// the fold is absent from the accessibility tree, not merely invisible.
    private func scrollUntilHittable(_ element: XCUIElement, attempts: Int) {
        for _ in 0..<attempts {
            if element.exists && element.isHittable { return }
            app.swipeUp(velocity: .slow)
        }
    }

    /// Keeps a screenshot in the result bundle, for a reader to check the list by eye.
    private func keepScreenshot(named name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// Browse → the Subseries tile → 1961–63 → the seeded volume's page, as
    /// `VolumeAnnotationsSectionTests.openSeededVolume()` walks it (its doc has why each try waits
    /// for the subseries row).
    private func openSeededVolume() {
        _ = navigator.select(.browse).tapped
        let tile = app.buttons["browse.root.subseriesTile"].firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: 15), "The Browse root's Subseries tile did not appear.")
        let subseries = app.buttons.matching(
            NSPredicate(format: "label BEGINSWITH %@", Self.seededSubseriesLabel)).firstMatch
        for _ in 0..<3 {
            scrollUntilHittable(tile, attempts: 4)
            if tile.exists && tile.isHittable { tile.tap() }
            if subseries.waitForExistence(timeout: 5) { break }
            scrollUntilHittable(subseries, attempts: 4)
            if subseries.exists { break }
        }
        XCTAssertTrue(subseries.exists, "No 1961–63 subseries row after three taps on the Subseries tile.")
        scrollUntilHittable(subseries, attempts: 6)
        subseries.tap()
        Thread.sleep(forTimeInterval: 0.8)

        let volume = app.buttons.matching(
            NSPredicate(format: "label CONTAINS[c] 'Kennedy-Khrushchev'")).firstMatch
        if !volume.waitForExistence(timeout: 10) { scrollUntilHittable(volume, attempts: 6) }
        XCTAssertTrue(volume.exists, "The seeded volume's row did not appear in the subseries list.")
        scrollUntilHittable(volume, attempts: 6)
        volume.tap()
        Thread.sleep(forTimeInterval: 0.8)
    }

    func testTheAxisOpensALayersPageAndItsVolumes() throws {
        launch()
        _ = navigator.select(.browse).tapped
        let door = element("browse.root.annotationsTile")
        XCTAssertTrue(door.waitForExistence(timeout: 15), "The Browse root has no Editors’ Annotations door.")
        scrollUntilHittable(door, attempts: 6)
        door.tap()

        let people = element("annotations.layer.people")
        XCTAssertTrue(people.waitForExistence(timeout: 10), "The axis lists no People tagged row.")
        XCTAssertEqual(people.label, Self.peopleRowSpoken,
                       "VoiceOver must read the axis's row as one sentence with the shipped file's counts.")
        keepScreenshot(named: "The Editors’ Annotations axis")
        people.tap()

        let reach = element("annotations.category.reach")
        XCTAssertTrue(reach.waitForExistence(timeout: 10), "People tagged's page did not open.")
        XCTAssertTrue(reach.label.hasPrefix("288 of 553 volumes"), "The page's reach reads \(reach.label)")
        keepScreenshot(named: "People tagged's page")

        let without = element("annotations.drill.without")
        scrollUntilHittable(without, attempts: 8)
        XCTAssertEqual(without.label, "Volumes without it: 265 volumes")
        without.tap()

        let caption = app.staticTexts.matching(
            NSPredicate(format: "label BEGINSWITH %@", "265 of 553 volumes. A volume counts when")).firstMatch
        XCTAssertTrue(caption.waitForExistence(timeout: 10),
                      "The drill's list does not say how many volumes it holds and by what rule.")
        keepScreenshot(named: "Without: People tagged")
    }

    func testAVolumeRowOpensItsLayerWithTheVolumeFirst() throws {
        launch()
        openSeededVolume()
        // The section is folded until the reader opens it (L78, #2121), and every UI test's launch
        // opens the page folded.
        let header = element("volume.annotations.header")
        scrollUntilHittable(header, attempts: 6)
        XCTAssertTrue(header.exists, "The volume's page has no Editors’ Annotations header.")
        if header.value as? String != "Expanded" { header.tap() }
        let opened = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", "Expanded"),
                                               object: header)
        // Twenty seconds: on a busy Mac one read of the page's tree took 4 to 6 (2026-11-30).
        XCTAssertEqual(XCTWaiter.wait(for: [opened], timeout: 20), .completed, """
            A tap on the Editors’ Annotations header did not open the section: it reads "\(header.label)", \
            value "\(header.value as? String ?? "nil")".
            """)
        let people = element("volume.annotations.people")
        scrollUntilHittable(people, attempts: 8)
        XCTAssertTrue(people.exists && people.isHittable, "The volume's page has no People row to open.")
        people.tap()

        let reach = element("annotations.category.reach")
        XCTAssertTrue(reach.waitForExistence(timeout: 10), "The People row did not open People tagged's page.")
        let with = element("annotations.drill.with")
        scrollUntilHittable(with, attempts: 8)
        XCTAssertEqual(with.label, "Volumes with it: 288 volumes")
        with.tap()

        let marked = app.buttons.matching(
            NSPredicate(format: "label CONTAINS %@", "You came here from this volume.")).firstMatch
        XCTAssertTrue(marked.waitForExistence(timeout: 10),
                      "The drill does not mark the volume its page was opened from.")
        XCTAssertTrue(marked.label.contains("Kennedy-Khrushchev"),
                      "The marked row is not the seeded volume's: \(marked.label)")
        keepScreenshot(named: "With: People tagged, opened from Kennedy-Khrushchev")
    }

    func testAMatrixCellOpensItsErasVolumes() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad,
                          "iPad-only: an iPhone's axis draws no matrix, its cells being under a tap's 44 pt")
        launch()
        _ = navigator.select(.browse).tapped
        let door = element("browse.root.annotationsTile")
        XCTAssertTrue(door.waitForExistence(timeout: 15), "The Browse root has no Editors’ Annotations door.")
        scrollUntilHittable(door, attempts: 6)
        door.tap()

        let cell = element("annotations.cell.people.1955-1968")
        XCTAssertTrue(cell.waitForExistence(timeout: 10), "At regular width the axis draws no matrix cell.")
        XCTAssertEqual(cell.label, "People tagged, 1955–1968: 114 of 114 volumes",
                       "VoiceOver must read a cell as its layer, its era and its count.")
        keepScreenshot(named: "The Editors’ Annotations matrix")
        cell.tap()

        let caption = app.staticTexts.matching(
            NSPredicate(format: "label BEGINSWITH %@", "1955–1968: 114 of 114 volumes. A volume counts when")).firstMatch
        XCTAssertTrue(caption.waitForExistence(timeout: 10),
                      "The cell did not open the era's volumes with a caption naming the era and the rule.")
        keepScreenshot(named: "People tagged, 1955–1968")
    }

    func testThePeopleBrowserSaysWhichVolumesTagPeople() throws {
        launch()
        _ = navigator.select(.browse).tapped
        let peopleRow = element("browse.root.peopleRow")
        XCTAssertTrue(peopleRow.waitForExistence(timeout: 15), "The Browse root has no People row.")
        scrollUntilHittable(peopleRow, attempts: 4)
        peopleRow.tap()

        // Over the list, or in its empty state when no indexed volume tags its people.
        let caption = element("people.tagging.caption")
        XCTAssertTrue(caption.waitForExistence(timeout: 15), "The People browser does not say which volumes tag people.")
        XCTAssertEqual(caption.label,
                       "People are tagged in 288 of 553 volumes. You’ll find a volume’s people here only if its editors tagged them. For the others, search for the names.")
        keepScreenshot(named: "The People browser's caption")

        let link = element("people.tagging.link")
        XCTAssertTrue(link.exists && link.isHittable, "The caption offers no way to the volumes that tag people.")
        link.tap()
        let reach = element("annotations.category.reach")
        XCTAssertTrue(reach.waitForExistence(timeout: 10), "The link did not open People tagged's page.")
        XCTAssertTrue(reach.label.hasPrefix("288 of 553 volumes"), "The page's reach reads \(reach.label)")
    }

    /// On an iPhone Person Analytics is a sheet over Browse: its link must close the sheet and open
    /// People tagged's page in Browse. On an iPad it is a window of its own, where Browse is in
    /// another window, and the line must offer no link (the Topic-index door's rule).
    func testPersonAnalyticsSaysWhichVolumesTagPeople() throws {
        launch()
        _ = navigator.select(.browse).tapped
        try AnalysisToolsMenu.open("Person Analytics", in: app, through: navigator)
        let isPad = UIDevice.current.userInterfaceIdiom == .pad
        if isPad {
            let trends = app.buttons["Trends"].firstMatch
            XCTAssertTrue(trends.waitForExistence(timeout: 10), "Person Analytics offers no Trends window.")
            trends.tap()
        }

        let caption = element("people.tagging.caption")
        XCTAssertTrue(caption.waitForExistence(timeout: 15), "Person Analytics does not say which volumes tag people.")
        XCTAssertTrue(caption.label.hasPrefix("People are tagged in 288 of 553 volumes"),
                      "Person Analytics' line reads \(caption.label)")
        keepScreenshot(named: "Person Analytics' line")

        let link = element("people.tagging.link")
        if isPad {
            XCTAssertFalse(link.exists, "In its own iPad window, where Browse is in another window, the line must offer no link.")
            let done = app.navigationBars.buttons["Done"].firstMatch
            if done.exists { done.tap() }
            return
        }
        XCTAssertTrue(link.exists && link.isHittable, "Person Analytics' line offers no way to the volumes.")
        link.tap()
        let reach = element("annotations.category.reach")
        XCTAssertTrue(reach.waitForExistence(timeout: 10),
                      "The link did not close the sheet and open People tagged's page in Browse.")
        XCTAssertFalse(caption.exists, "The sheet is still over Browse.")
    }
}
