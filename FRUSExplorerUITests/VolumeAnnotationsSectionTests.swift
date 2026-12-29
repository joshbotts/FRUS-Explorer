// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import XCTest
import UIKit
import notify
import Vision

/// The volume page's "Editors’ Annotations" section on a real page (the editors' annotations
/// design, lane B, `Planning/Editors-Annotations-Design-2026-11-06.md` §5):
/// - the seeded volume's page shows it, each row read by VoiceOver as one sentence with the bundled
///   file's counts, and no "Not in this volume" list, since the volume carries every standard layer;
/// - at the largest accessibility text size its rows wrap inside the window rather than run off it;
/// - the volume's own contents are on the screen the page opens on, with no scroll (L78, #2121);
/// - the page's three described sections, Editors’ Annotations, Tags and Top subjects, start folded,
///   each header saying how many it holds and, to VoiceOver, that it is collapsed; a tap opens each
///   and a second folds it; and a section left open stays open for the next volume (L78, #2121);
/// - a tag on the page shows the volume's subseries narrowed by it, and another chosen there narrows
///   it further, until each is taken off (L180).
///
/// Every launch opens the page folded: a UI test's launch forgets the folds
/// (`VolumeSectionFolds.forgetForUITest`), so a test that reads a section's rows opens it first.
///
/// A row is one accessibility element whose children are hidden, so this suite cannot read whether
/// a row's visible text is truncated; the view sets no line limit, and the frame check is what a
/// run can see.
///
/// Devices: an iPhone 17 and an iPad Pro 13-inch (M5), both under iOS 27.0
/// (`Planning/UI-Test-Destinations-Runbook.md`, `VolumeAnnotationsSectionTests`). No test skips.
///
/// Version history:
///   1.0 — 2026-11-06: the editors' annotations design, lane B
///   1.1 — L78 (#2121): `testTheContentsShowWithoutAScroll`, the page as it opens
///   1.2 — L78 (#2121): the section is opened before its rows are read; the folds' tests
///   1.3 — L180: `testATagNarrowsTheSubseriesAndAnotherNarrowsItFurther`, over code the Mac now shares
///   1.4 — L181 (#2412): the walk closes the FRUS Research Guide where it is up, and the tag test makes sure of the
///         keyboard before it types, so the suite's first run on a simulator just made counts
///   1.5 — 2026-12-28 (L186): the walk taps a row where it shows above the tab shell's banner, since at AX5 the line over a
///         narrowed list leaves the volume's row with its middle under it
//
// Note: the XCUI APIs are main-actor isolated, so the class is `@MainActor` and overrides the ASYNC
// `setUp`/`tearDown` (see the note at the head of `UIObstructionTests`).
@MainActor
final class VolumeAnnotationsSectionTests: XCTestCase {

    /// The volume `BrowseNestedSectionTests` seeds. The bundled file holds it, and it carries every
    /// standard layer: 120 documents, people tagged in all 120, 58 people listed, classification in 113.
    private static let seededVolumeId = "frus1961-63v06"

    /// Its subseries row's label, matched by name: the launch shows downloaded volumes only, and the
    /// simulator may hold other volumes from other runs.
    private static let seededSubseriesLabel = "Subseries 1961-63"

    /// What VoiceOver reads for the seeded volume's People row.
    private static let peopleSpoken = "People tagged: 120 of 120 documents; 58 people listed."

    /// The fixture's one compilation, the first row of the seeded volume's Contents
    /// (`UITestVolumeSeeder.compilationTitle`).
    private static let compilationTitle = "UI Test Compilation"

    /// One of the page's three described sections (L78, #2121): its header's identifier, its name and
    /// what it counts for the seeded volume (`VolumeSectionFoldsTests.seededVolumeCounts` holds the
    /// counts to the shipped files), and how a run finds what it shows open.
    private struct Fold {
        /// The header's accessibility identifier.
        let header: String
        /// The section's name, which begins the header's label.
        let name: String
        /// What the header counts, which ends its label.
        let count: String
        /// Finds what the section shows while it is open, and not while it is folded.
        let content: (XCUIApplication) -> XCUIElement
    }

    /// The three, in the page's order.
    private static let folds: [Fold] = [
        Fold(header: "volume.annotations.header", name: "Editors’ Annotations", count: "13 layers",
             content: { $0.descendants(matching: .any)["volume.annotations.people"].firstMatch }),
        Fold(header: "volume.tags.header", name: "Tags", count: "30 tags",
             content: { $0.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Filter by ")).firstMatch }),
        Fold(header: "volume.subjects.header", name: "Top subjects", count: "15 subjects",
             content: { $0.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@",
                                                            "Experimental subject data")).firstMatch }),
    ]

    /// What a folded header's value says (`ArchivesSectionHeader`).
    private static let collapsed = "Collapsed"
    /// What an open header's value says.
    private static let expanded = "Expanded"

    var app: XCUIApplication!

    /// Resolves tab destinations across every representation. Shared with every other suite.
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_VOLUME"] = Self.seededVolumeId
    }

    override func tearDown() async throws {
        UITestPresentation.dismissAnyPresentation(in: app)
        app = nil
    }

    /// Launches on Browse at `contentSizeCategory`, if one is given, listing the downloaded volumes
    /// alone, which is the seeded one, unless `downloadedOnly` is `false`.
    private func launch(contentSizeCategory: String? = nil, downloadedOnly: Bool = true) {
        app.launchArguments = UITestLaunch.arguments(contentSizeCategory: contentSizeCategory)
            + ["-frus.filterDownloadedOnly", downloadedOnly ? "YES" : "NO"]
        app.launch()
    }

    /// Browse → the Subseries tile → 1961–63 → the seeded volume's page, failing with a distinct
    /// message at each step.
    ///
    /// At AX5 on an iPhone 17 under iOS 27.0 (the runs of 2026-11-06), the tab shell's "Local Only"
    /// banner covers the lower 323 pt of the screen, and the Subseries tile sat under it in one run;
    /// in another the tile was clear of it and the first tap was lost. So each try brings the tile
    /// above the banner and taps it, then waits for what the walk needs, the subseries row, scrolling
    /// the list in case the row is below the fold: three tries at most. Leaving the root is not the
    /// test, since an iPad keeps the root on screen beside the list.
    ///
    /// The FRUS Research Guide can open over any step (L181). The app's first launch on a device indexes the seeded
    /// volume twice, once for the seeder and once in the launch's own pass. Its queue counts both, and a queue of two
    /// opens the guide by itself 0.6 s later (`IndexingGuideSheetModifier`). On an iPad just made (iPadOS 27.2) it opened
    /// as the walk began, and the tile was under it at all three tries, in L180's first run and in L181's. The banner
    /// under it says only "Finalizing index…", so a wait for "Volume 2 of 2" would see nothing. `scrollUntilHittable`
    /// closes the guide where it is up, before it swipes.
    private func openSeededVolume() {
        Self.openSeededVolume(in: app, navigator: navigator)
    }

    /// The walk `openSeededVolume()` describes, which `VolumeSectionFoldVoiceOverTests` takes too.
    ///
    /// - Parameters:
    ///   - app: The running app.
    ///   - navigator: The suite's tab navigator.
    static func openSeededVolume(in app: XCUIApplication, navigator: TabBarNavigator) {
        _ = navigator.select(.browse).tapped
        let tile = app.buttons["browse.root.subseriesTile"].firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: 15), "The Browse root's Subseries tile did not appear.")

        let subseries = app.buttons.matching(
            NSPredicate(format: "label BEGINSWITH %@", seededSubseriesLabel)).firstMatch
        for _ in 0..<3 {
            scrollUntilHittable(tile, in: app, attempts: 4)
            if tile.exists && tile.isHittable { tile.tap() }
            if subseries.waitForExistence(timeout: 5) { break }
            scrollUntilHittable(subseries, in: app, attempts: 4)
            if subseries.exists { break }
        }
        XCTAssertTrue(subseries.exists, """
            No 1961–63 subseries row after three taps on the Subseries tile: the volume was probably \
            not seeded (look for a [UITestVolumeSeeder] line in the app log), or the tile's taps never \
            reached it.
            """)
        scrollUntilHittable(subseries, in: app, attempts: 6)
        tapWhatShows(of: subseries, in: app)
        Thread.sleep(forTimeInterval: 0.8)

        let volume = app.buttons.matching(
            NSPredicate(format: "label CONTAINS[c] 'Kennedy-Khrushchev'")).firstMatch
        if !volume.waitForExistence(timeout: 10) { scrollUntilHittable(volume, in: app, attempts: 6) }
        XCTAssertTrue(volume.exists, "The seeded volume's row did not appear in the subseries list.")
        scrollUntilHittable(volume, in: app, attempts: 6)
        tapWhatShows(of: volume, in: app)
        Thread.sleep(forTimeInterval: 0.8)
    }

    /// Taps `row`. One whose foot is under the tab shell's banner is tapped in the middle of what shows of it, and is brought
    /// up first where less than a line shows.
    ///
    /// At AX5 on an iPhone 17 a volume's row is taller than the list. One whose top has just come into view is hittable, and
    /// `tap()` aims at its middle, which is under the banner. It did once row L186 had put a line over a list that shows
    /// downloaded volumes alone: one swipe left the volume's row just there, and the volume never opened.
    private static func tapWhatShows(of row: XCUIElement, in app: XCUIApplication) {
        let banner = app.descendants(matching: .any).matching(identifier: "tabShell.syncBanner").firstMatch
        guard banner.exists else { return row.tap() }
        // Frames are in the screen's coordinates, whose origin is the app element's. The bars and the breadcrumb take the
        // upper third of the screen at that size.
        let foot = banner.frame.minY, bars = app.frame.height * 0.4, origin = app.coordinate(withNormalizedOffset: .zero)
        for _ in 0..<4 where row.frame.maxY > foot {
            let head = max(row.frame.minY, bars), x = row.frame.midX
            if foot - head >= 60 { return origin.withOffset(CGVector(dx: x, dy: (head + foot) / 2)).tap() }
            origin.withOffset(CGVector(dx: x, dy: foot - 10))
                .press(forDuration: 0.05, thenDragTo: origin.withOffset(CGVector(dx: x, dy: foot - 160)),
                       withVelocity: .slow, thenHoldForDuration: 0.3)
        }
        row.tap()
    }

    /// Opens the section whose header is `identifier`: brings the header on screen and above the tab
    /// shell's banner, where a tap could land on the banner instead, taps it unless it is open
    /// already, and waits for it to say it is open. Every launch opens the page folded.
    private func open(_ identifier: String) {
        let header = element(identifier)
        scrollUntilHittable(header, attempts: 8)
        XCTAssertTrue(header.exists, "The volume's page has no \(identifier) header to open.")
        liftAboveTheBanner(header)
        if header.value as? String != Self.expanded { header.tap() }
        XCTAssertTrue(wait(for: header, toRead: Self.expanded), """
            A tap on \(identifier) did not open its section: the header reads "\(header.label)", value \
            "\(header.value as? String ?? "nil")".
            """)
    }

    /// Waits for `header`'s value, which VoiceOver reads, to be `value`. Twenty seconds, since on a
    /// busy Mac one read of the page's tree took 4 to 6 (the suite's first run, 2026-11-30); on a
    /// timeout it keeps the tree, to say what the header was read as.
    private func wait(for header: XCUIElement, toRead value: String) -> Bool {
        let reads = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", value), object: header)
        guard XCTWaiter.wait(for: [reads], timeout: 20) != .completed else { return true }
        let tree = XCTAttachment(string: app.debugDescription)
        tree.name = "The page's tree when \(header.identifier) did not read \(value)"
        tree.lifetime = .keepAlways
        add(tree)
        return false
    }

    /// Goes back from a volume to the list under it: the bar's Back on a phone, the detail pane's own
    /// Back in the two-pane, which has no navigation container to put one in the bar
    /// (`TopicIndexArrivalTests.goBackFromTheVolume()`).
    private func goBackFromTheVolume() {
        let barBack = app.navigationBars.buttons["BackButton"].firstMatch
        if barBack.waitForExistence(timeout: 3) {
            barBack.tap()
            return
        }
        let paneBack = app.buttons["Back"].firstMatch
        XCTAssertTrue(paneBack.waitForExistence(timeout: 5), "The volume offers no Back, in the bar or in the detail pane.")
        paneBack.tap()
    }

    /// The element with `identifier`, of any type.
    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier].firstMatch
    }

    /// Keeps a screenshot of the page in the result bundle, for a reader to check the rows by eye: a
    /// run reads their labels and frames, not whether their symbols line up or their text wraps well.
    private func keepScreenshot(named name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// Drags the list up until `row`'s foot is just above the tab shell's banner, so that a screenshot
    /// shows the end of the row's wrapped text, and the whole row where it fits. The banner is always up
    /// here, whatever account the simulator has: a UI test's store opens without iCloud, so the banner
    /// reads Local Only. At AX5 on an iPhone 17 the strip between the pinned breadcrumb and the banner
    /// is about 190 pt, shorter than the row (2026-11-06). The drag holds before it lifts, so that the
    /// list does not coast on (`CollectionEditorTitleTests.reveal`).
    private func liftAboveTheBanner(_ row: XCUIElement) {
        let banner = app.descendants(matching: .any).matching(identifier: "tabShell.syncBanner").firstMatch
        guard banner.exists else { return }
        let lift = row.frame.maxY - banner.frame.minY + 12
        guard lift > 0 else { return }
        // Frames are in the screen's coordinates, whose origin is the app element's.
        let origin = app.coordinate(withNormalizedOffset: .zero)
        let start = origin.withOffset(CGVector(dx: row.frame.midX, dy: banner.frame.minY - 10))
        let end = origin.withOffset(CGVector(dx: row.frame.midX, dy: banner.frame.minY - 10 - lift))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.3)
    }

    /// Swipes up until `element` is present and hittable. A SwiftUI `List` is lazy, so a row below
    /// the fold is absent from the accessibility tree, not merely invisible.
    private func scrollUntilHittable(_ element: XCUIElement, attempts: Int) {
        Self.scrollUntilHittable(element, in: app, attempts: attempts)
    }

    /// The same, for the walk any suite of this file takes. An element no tap reaches may be under the FRUS Research
    /// Guide rather than below the fold, so the guide is closed, where it is up, before the swipe (`openSeededVolume()`).
    private static func scrollUntilHittable(_ element: XCUIElement, in app: XCUIApplication, attempts: Int) {
        for _ in 0..<attempts {
            if element.exists && element.isHittable { return }
            WindowedAppsGrip.closeTheGuideIfPresent(in: app)
            if element.exists && element.isHittable { return }
            app.swipeUp(velocity: .slow)
        }
    }

    /// Taps `field` until it holds the keyboard, three times at most, before a test types into it.
    ///
    /// The first keyboard an iPad shows after it starts can come and go (L181): on one just made (iPadOS 27.2) the
    /// picker's search field drew its caret for about a second and lost it, and `typeText` failed with "Neither element
    /// nor any descendant has keyboard focus". So the field has to hold it for a second. If it never does, `typeText`
    /// says so.
    private func giveTheKeyboard(to field: XCUIElement) {
        func holdsIt() -> Bool { (field.value(forKey: "hasKeyboardFocus") as? Bool) == true }
        for _ in 0..<3 {
            field.tap()
            let deadline = Date().addingTimeInterval(3)
            while !holdsIt(), Date() < deadline { Thread.sleep(forTimeInterval: 0.25) }
            Thread.sleep(forTimeInterval: 1)
            if holdsIt() { return }
        }
    }

    func testTheSectionReadsTheVolumesAnnotations() throws {
        launch()
        openSeededVolume()
        let header = element("volume.annotations.header")
        XCTAssertTrue(header.waitForExistence(timeout: 15),
                      "The seeded volume's page has no Editors’ Annotations section.")
        // Folded until the reader opens it (L78, #2121).
        open("volume.annotations.header")

        let people = element("volume.annotations.people")
        scrollUntilHittable(people, attempts: 6)
        XCTAssertTrue(people.exists, "The section has no People row.")
        XCTAssertEqual(people.label, Self.peopleSpoken,
                       "VoiceOver must read the People row as one sentence with the bundled counts.")
        keepScreenshot(named: "Editors’ Annotations")

        for group in ["named", "provenance", "connects"] {
            let heading = element("volume.annotations.group.\(group)")
            scrollUntilHittable(heading, attempts: 8)
            XCTAssertTrue(heading.exists, "The section has no '\(group)' group heading.")
        }

        let classification = element("volume.annotations.classification")
        scrollUntilHittable(classification, attempts: 8)
        XCTAssertEqual(classification.label, "Classification markings: 113 of 120 documents.")

        XCTAssertFalse(element("volume.annotations.absent").exists, """
            The seeded volume carries every standard layer, so its section must not offer a \
            "Not in this volume" list.
            """)
    }

    /// At AX5 the three headers, folded, wrap inside the window and still say what they hold and that
    /// they are folded (L78, #2121), with a screenshot of each. Apart from the rows' test, which opens
    /// a section from the page's top: walked back up from the third header, the first sat under the
    /// banner, reported unhittable, and the next swipes carried it out of the tree (the first run).
    func testFoldedHeadersWrapInsideTheWindowAtTheLargestTextSize() throws {
        launch(contentSizeCategory: "UICTContentSizeCategoryAccessibilityXXXL")
        openSeededVolume()
        let window = app.windows.firstMatch.frame
        for fold in Self.folds {
            let header = element(fold.header)
            scrollUntilHittable(header, attempts: 8)
            XCTAssertTrue(header.exists, "At AX5 the \(fold.name) header never came into view.")
            XCTAssertTrue(header.label.hasPrefix(fold.name) && header.label.hasSuffix(fold.count),
                          "At AX5 the \(fold.name) header reads \"\(header.label)\"")
            XCTAssertEqual(header.value as? String, Self.collapsed, "At AX5 \(fold.name) does not start folded")
            XCTAssertGreaterThanOrEqual(header.frame.minX, window.minX - 0.5,
                                        "At AX5 the \(fold.name) header starts left of the window.")
            XCTAssertLessThanOrEqual(header.frame.maxX, window.maxX + 0.5, """
                At AX5 the \(fold.name) header runs past the window's right edge (header \(header.frame), \
                window \(window)): its title and count must wrap, not overflow.
                """)
            liftAboveTheBanner(header)
            keepScreenshot(named: "\(fold.name), folded, at AX5")
        }
    }

    /// At AX5, open, the annotations' People row wraps inside the window.
    func testRowsWrapInsideTheWindowAtTheLargestTextSize() throws {
        launch(contentSizeCategory: "UICTContentSizeCategoryAccessibilityXXXL")
        openSeededVolume()
        let window = app.windows.firstMatch.frame
        open("volume.annotations.header")
        let people = element("volume.annotations.people")
        scrollUntilHittable(people, attempts: 12)
        XCTAssertTrue(people.exists, "At AX5 the section's People row never came into view.")
        XCTAssertEqual(people.label, Self.peopleSpoken)

        let row = people.frame
        XCTAssertGreaterThanOrEqual(row.minX, window.minX - 0.5, "At AX5 the People row starts left of the window.")
        XCTAssertLessThanOrEqual(row.maxX, window.maxX + 0.5, """
            At AX5 the People row runs past the window's right edge (row \(row), window \(window)): its \
            text must wrap, not overflow.
            """)
        liftAboveTheBanner(people)
        keepScreenshot(named: "Editors’ Annotations at AX5")
    }

    /// The page as it opens shows the volume's own contents (L78, #2121): the fixture's compilation,
    /// the first row of its Contents, is on the screen with no scroll, and above the tab shell's
    /// banner, which covers the screen's foot. Before L78 the volume's details, Editors’ Annotations,
    /// tags and top subjects stood open above it, and on an iPhone the row was below the fold, out of
    /// a lazy list's tree: the page a reader opened was a description of the volume, not its parts.
    ///
    /// Nothing here scrolls. The screenshot keeps the page as it opens, for a reader of the result
    /// bundle.
    func testTheContentsShowWithoutAScroll() throws {
        launch()
        openSeededVolume()
        let compilation = app.buttons.matching(
            NSPredicate(format: "label CONTAINS[c] %@", Self.compilationTitle)).firstMatch
        let shown = compilation.waitForExistence(timeout: 10) && compilation.isHittable
        keepScreenshot(named: "The volume's page as it opens")
        XCTAssertTrue(shown, """
            The volume's contents are below the fold as its page opens: no "\(Self.compilationTitle)" \
            row on the screen without a scroll.
            """)
        let banner = app.descendants(matching: .any).matching(identifier: "tabShell.syncBanner").firstMatch
        if banner.exists {
            XCTAssertLessThanOrEqual(compilation.frame.maxY, banner.frame.minY + 0.5, """
                The compilation's row runs under the tab shell's banner as the page opens (row \
                \(compilation.frame), banner \(banner.frame)).
                """)
        }
    }

    /// The three described sections start folded (L78, #2121): each header names its section, says
    /// what it holds, and, as its value, which VoiceOver reads after the label, that it is collapsed;
    /// no section shows its rows. A tap opens each, its value then saying so, and a second folds it
    /// again. The screenshots keep the folded page and each section open.
    func testTheThreeSectionsStartFoldedAndOpen() throws {
        launch()
        openSeededVolume()
        // Every header first, before any assertion stops the test, so that a failure says what each
        // read as.
        let read = Self.folds.map { fold -> (fold: Fold, label: String, value: String) in
            let header = element(fold.header)
            _ = header.waitForExistence(timeout: 10)
            return (fold, header.label, header.value as? String ?? "nil")
        }
        keepScreenshot(named: "The three sections folded")
        for (fold, label, value) in read {
            XCTAssertTrue(label.hasPrefix(fold.name) && label.hasSuffix(fold.count), """
                The \(fold.name) header reads "\(label)", value "\(value)": it must name the section and \
                end with what it holds, "\(fold.count)". Read: \(read.map { "\($0.label) = \($0.value)" })
                """)
            XCTAssertEqual(value, Self.collapsed, """
                \(fold.name) does not start folded. Read: \(read.map { "\($0.label) = \($0.value)" })
                """)
            XCTAssertFalse(fold.content(app).exists, "\(fold.name) shows what it holds while folded.")
        }

        for fold in Self.folds {
            let header = element(fold.header)
            scrollUntilHittable(header, attempts: 6)
            header.tap()
            XCTAssertTrue(wait(for: header, toRead: Self.expanded), "A tap on its header did not open \(fold.name).")
            XCTAssertTrue(fold.content(app).waitForExistence(timeout: 5), "\(fold.name) opened with nothing in it.")
            keepScreenshot(named: "\(fold.name) open")
            header.tap()
            XCTAssertTrue(wait(for: header, toRead: Self.collapsed), "A second tap did not fold \(fold.name).")
            XCTAssertTrue(fold.content(app).waitForNonExistence(timeout: 5),
                          "\(fold.name), folded again, still shows what it holds.")
        }
    }

    /// A section left open stays open for the next volume, and one never opened stays folded (L78,
    /// #2121): Tags is opened on the seeded volume's page, and on *Soviet Union*'s, the next volume
    /// opened, Tags is open with its chips while Editors’ Annotations is folded. Every volume is listed
    /// (`-frus.filterDownloadedOnly NO`), and *Soviet Union*, which no suite downloads, is opened, not
    /// downloaded.
    func testAnOpenedSectionStaysOpenForTheNextVolume() throws {
        launch(downloadedOnly: false)
        openSeededVolume()
        open("volume.tags.header")
        goBackFromTheVolume()

        // Not a chip of the page just left ("Filter by Soviet Union"), should the pane keep it.
        let next = app.buttons.matching(NSPredicate(
            format: "label CONTAINS[c] 'Soviet Union' AND NOT (label BEGINSWITH 'Filter by')")).firstMatch
        if !next.waitForExistence(timeout: 10) { scrollUntilHittable(next, attempts: 8) }
        XCTAssertTrue(next.exists, "The Soviet Union volume's row did not appear in the subseries list.")
        scrollUntilHittable(next, attempts: 8)
        next.tap()

        let tags = element("volume.tags.header")
        XCTAssertTrue(tags.waitForExistence(timeout: 10), "The next volume's page has no Tags header.")
        XCTAssertTrue(tags.label.hasPrefix("Tags"), "The next volume's Tags header reads \"\(tags.label)\"")
        XCTAssertEqual(tags.value as? String, Self.expanded,
                       "Tags, left open on the last volume's page, opened folded on the next one's.")
        XCTAssertTrue(Self.folds[1].content(app).waitForExistence(timeout: 5),
                      "Tags reads as open on the next volume's page and shows no chips.")
        XCTAssertEqual(element("volume.annotations.header").value as? String, Self.collapsed,
                       "Editors’ Annotations, never opened, is open on the next volume's page.")
        keepScreenshot(named: "The next volume, Tags still open")
    }

    /// A tag on the volume's page shows its subseries narrowed to the volumes that share it; a second
    /// one, chosen from *Add Tag Filter*, narrows it to those that carry both; each comes off by its ✕,
    /// and all of them by *Clear All* (L180). The counts are the catalogue's for 1961–63, all of whose
    /// 27 volumes are listed (`-frus.filterDownloadedOnly NO`).
    ///
    /// L180 moved the rule, the bar and the picker into code the Mac's Corpus Browser shares. As first written this test
    /// passed on the code before it too, on both devices. Since then a tapped tag opens the list at its top, where a
    /// phone left it at the row the reader had come from, and the picker offers the subseries's own tags and says when a
    /// search finds none. So on that code it now stops at the first on an iPhone and at the picker on an iPad.
    func testATagNarrowsTheSubseriesAndAnotherNarrowsItFurther() throws {
        launch(downloadedOnly: false)
        openSeededVolume()
        open("volume.tags.header")
        let brazil = app.buttons["Filter by Brazil"].firstMatch
        XCTAssertTrue(brazil.waitForExistence(timeout: 10), "The volume's open Tags hold no Brazil.")
        liftAboveTheBanner(brazil)
        brazil.tap()
        XCTAssertTrue(brazil.waitForNonExistence(timeout: 10), "A tap on Brazil stayed on the volume's page.")
        let add = app.buttons["Add Tag Filter"].firstMatch
        XCTAssertTrue(add.waitForExistence(timeout: 10) && add.wait(for: \.isHittable, toEqual: true, timeout: 5), """
            A tap on Brazil opened the list past its top: the row that names the tag is not on the screen.
            """)
        requireVolumes(7, after: "A tap on Brazil")
        XCTAssertTrue(app.buttons["Remove Brazil filter"].firstMatch.exists, "No chip names the tag that narrows the list.")
        keepScreenshot(named: "1961–63, narrowed by Brazil")

        app.buttons["Add Tag Filter"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Filter by Tag"].firstMatch.waitForExistence(timeout: 10),
                      "Add Tag Filter opened no picker.")
        // Some sixty people down the first section.
        let johnson = app.buttons["Johnson, Lyndon B."].firstMatch
        for _ in 0..<12 where !(johnson.exists && johnson.isHittable) { app.swipeUp() }
        XCTAssertTrue(johnson.exists, "The picker lists no Johnson, Lyndon B.")
        johnson.tap()
        XCTAssertTrue(johnson.isSelected, "The picker doesn't mark the tag chosen in it.")
        keepScreenshot(named: "The tag picker")
        app.navigationBars["Filter by Tag"].buttons["Done"].firstMatch.tap()
        requireVolumes(5, after: "Johnson, chosen beside Brazil,")

        app.buttons["Remove Brazil filter"].firstMatch.tap()
        requireVolumes(19, after: "Brazil's ✕")
        XCTAssertFalse(app.buttons["Remove Brazil filter"].exists, "The chip of a tag taken off is still there.")
        app.buttons["Clear All"].firstMatch.tap()
        requireVolumes(27, after: "Clear All")
        XCTAssertFalse(app.buttons["Clear All"].exists, "Clear All stands with no tag to clear.")

        // The picker offers the 211 tags that 1961–63's volumes have, and Kingman Reef isn't one.
        app.buttons["Add Tag Filter"].firstMatch.tap()
        let search = app.searchFields["Search tags"].firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10), "The tag picker has no search field.")
        giveTheKeyboard(to: search)
        search.typeText("Kingman")
        let none = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'No Results'")).firstMatch
        let saysSo = none.waitForExistence(timeout: 10)
        keepScreenshot(named: "A search in the tag picker that finds nothing")
        XCTAssertFalse(app.buttons["Kingman Reef"].exists, "The picker offers a tag that none of the subseries's volumes has.")
        XCTAssertTrue(saysSo, "A search that finds no tag left the picker blank.")
    }

    /// Requires the subseries's page to list `count` volumes, by the heading over them.
    private func requireVolumes(_ count: Int, after step: String) {
        XCTAssertTrue(app.staticTexts["Volumes (\(count))"].firstMatch.waitForExistence(timeout: 10), """
            \(step) did not leave \(count) volumes. The list's heading reads \
            "\(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Volumes ('")).firstMatch.label)".
            """)
    }
}

// MARK: - VolumeSectionFoldVoiceOverTests (L78, #2121)

/// What VoiceOver says of a volume page's folded headers (L78, #2121): each its section's name, what
/// it holds and that it is collapsed, read through iOS 27's VoiceOver service as a reader's flicks
/// through the page reach them. `VolumeAnnotationsSectionTests` reads the same from each header's
/// label and value; this listens to what VoiceOver makes of them.
///
/// **Run it alone, on a simulator shut down before it**, on iPhone 17 and iPad Pro 13-inch (M5), both
/// `OS=27.0`, with 600 s a test: under Xcode 27.2, once the VoiceOver service's speech has been read,
/// `disable()` leaves VoiceOver on (`SearchResultVoiceOverTests`' entry in the runbook). The service
/// returns the first 64 characters of what VoiceOver speaks, which hold a header's label and value. It
/// needs iOS 27's VoiceOver service and skips below it.
///
/// Version history:
///   1.0 — L78 (#2121): initial implementation
@MainActor
final class VolumeSectionFoldVoiceOverTests: XCTestCase {

    /// What each header speaks first: its label, then its value.
    private static let headers = [("Editors’ Annotations", "13 layers"), ("Tags", "30 tags"),
                                  ("Top subjects", "15 subjects")]

    var app: XCUIApplication!

    /// Resolves tab destinations across every representation.
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    override func setUp() async throws {
        continueAfterFailure = false
        // A run that ended inside a test could have left VoiceOver on.
        turnVoiceOverOff()
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_VOLUME"] = "frus1961-63v06"
        app.launchArguments = UITestLaunch.arguments() + ["-frus.filterDownloadedOnly", "YES"]
    }

    override func tearDown() async throws {
        turnVoiceOverOff()
        UITestPresentation.dismissAnyPresentation(in: app)
        app?.terminate()
        app = nil
    }

    func testAFoldedHeaderSaysWhatItHoldsAndThatItIsCollapsed() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("Listens through iOS 27's VoiceOver service") }
        app.launch()
        VolumeAnnotationsSectionTests.openSeededVolume(in: app, navigator: navigator)
        let first = app.descendants(matching: .any)["volume.annotations.header"].firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: 15), "The seeded volume's page has no Editors’ Annotations header.")

        let voiceOver = XCUIDevice.shared.voiceOverService
        try voiceOver.enable()
        RunLoop.current.run(until: Date().addingTimeInterval(2))
        var heard: [String] = []
        for _ in 1...60 where !heard.contains(where: { $0.hasPrefix("Top subjects") }) {
            let spoken = try voiceOver.moveForward().utterance
            if heard.last != spoken { heard.append(spoken) }
        }
        try voiceOver.disable()
        // Kept for a reader of the result bundle: what VoiceOver said, element by element, which a pass
        // does not print.
        let speech = XCTAttachment(string: heard.joined(separator: "\n"))
        speech.name = "What VoiceOver said, in order"
        speech.lifetime = .keepAlways
        add(speech)

        for (name, count) in Self.headers {
            let said = try XCTUnwrap(heard.first { $0.hasPrefix(name) },
                                     "VoiceOver never reached the \(name) header. It said: \(heard)")
            XCTAssertTrue(said.contains(count), "VoiceOver says \"\(said)\" of \(name): not what it holds, \(count).")
            XCTAssertTrue(said.contains("Collapsed"), "VoiceOver says \"\(said)\" of \(name): not that it is collapsed.")
        }
    }

    /// Turns VoiceOver off if a test left it on.
    private func turnVoiceOverOff() {
        guard #available(iOS 27.0, *) else { return }
        let voiceOver = XCUIDevice.shared.voiceOverService
        if voiceOver.isEnabled { try? voiceOver.disable() }
    }
}

// MARK: - VolumeDownloadFailureTests (L20, #1920, HCD-3)

/// A volume's download that fails with its retries spent shows on the volume's page, in Keeping
/// Current's words, with **Retry** in Download Volume's place (L20, #1920, HCD-3).
///
/// The download seam's `fail` makes every attempt fail as with no connection, after a second and a
/// half, so the page shows "Downloading…" first (`UITestBrowseSeams.downloadSeam`); nothing reaches
/// the network. The volume is *Soviet Union* (1961–1963, Volume V), which no suite downloads. Before
/// L20 the page offered Download Volume again with no word, so the test fails at the failure's line
/// on that code. Retry is shown to queue the volume again by the "Downloading…" it brings back.
///
/// Devices: an iPhone 17 and an iPad Pro 13-inch (M5), both under iOS 27.0. It never skips. The Mac's
/// Corpus Browser page, which before L20 stayed on "Downloading…" for good, is walked in the check copy.
///
/// Version history:
///   1.0 — L20 (#1920, HCD-3): initial implementation
@MainActor
final class VolumeDownloadFailureTests: XCTestCase {

    var app: XCUIApplication!

    /// Resolves tab destinations across every representation.
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DOWNLOADS"] = "fail"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchArguments = UITestLaunch.arguments() + ["-frus.filterDownloadedOnly", "NO"]
    }

    override func tearDown() async throws {
        UITestPresentation.dismissAnyPresentation(in: app)
        app = nil
    }

    func testAFailedDownloadIsShownWithRetry() throws {
        app.launch()
        UndownloadedVolumeWalk.open(in: app, navigator: navigator)

        let download = app.buttons["Download Volume"].firstMatch
        XCTAssertTrue(download.waitForExistence(timeout: 15), """
            The volume's page offers no Download Volume: is \(UndownloadedVolumeWalk.volumeId) on this simulator?
            """)
        download.tap()
        XCTAssertTrue(UndownloadedVolumeWalk.downloading(in: app).waitForExistence(timeout: 10),
                      "Download Volume did not start the download")

        // The identifier names two elements, the line and its warning glyph ("Warning"), so the line
        // is found by identifier AND label (the iPad's first run read the glyph and failed).
        let named = app.descendants(matching: .any).matching(identifier: "volume.download.failure")
        let failure = named.matching(NSPredicate(format: "label CONTAINS %@",
                                                 UndownloadedVolumeWalk.failureLine)).firstMatch
        XCTAssertTrue(failure.waitForExistence(timeout: 45), """
            The page shows no failure after the download failed with its retries spent: before L20 it \
            offered Download Volume again with no word. Elements named volume.download.failure: \
            \(named.allElementsBoundByIndex.map(\.label))
            """)
        let retry = app.buttons["volume.download.retry"].firstMatch
        XCTAssertTrue(retry.exists, "the failure is shown with no Retry")
        // Kept for a reader of the result bundle: the failure where Download Volume was.
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "download-failure-notice"
        shot.lifetime = .keepAlways
        add(shot)
        XCTAssertFalse(app.buttons["Download Volume"].firstMatch.exists,
                       "Download Volume is offered beside Retry")

        retry.tap()
        XCTAssertTrue(UndownloadedVolumeWalk.downloading(in: app).waitForExistence(timeout: 10),
                      "Retry did not queue the volume again")
        XCTAssertTrue(failure.waitForExistence(timeout: 45), "the second failure was not shown")
    }
}

// MARK: - VolumeDownloadFailureAnnouncementTests (L20, #1920, HCD-3)

/// The failure is said to VoiceOver as it arrives on the volume's page: "The download failed
/// because this device isn’t connected to the internet." (L20, #1920, HCD-3).
///
/// The test walks to the page with VoiceOver off, turns it on, and has the app start the download by a
/// Darwin signal (`UITestBrowseSeams.downloadsOnSignal`), since with VoiceOver on a tap only moves its
/// cursor. It then reads VoiceOver's speech four times a second for twenty seconds, which the download's
/// three failing attempts take about five of. Before L20 nothing was said.
///
/// **Run it alone, on a simulator shut down before it**, on iPhone 17 and iPad Pro 13-inch (M5), both
/// `OS=27.0`, with 600 s a test: under Xcode 27.2, once the VoiceOver service's speech has been read,
/// `disable()` leaves VoiceOver on (`SearchResultVoiceOverTests`' entry in the runbook). It needs iOS 27's
/// VoiceOver service and skips below it.
///
/// Version history:
///   1.0 — L20 (#1920, HCD-3): initial implementation
@MainActor
final class VolumeDownloadFailureAnnouncementTests: XCTestCase {

    /// `UITestBrowseSeams.Signal.startDownload`'s name.
    private static let startDownloadSignal = "bottsywattsy.FRUS-Explorer.uitest.start-download"

    var app: XCUIApplication!

    /// Resolves tab destinations across every representation.
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    override func setUp() async throws {
        continueAfterFailure = false
        // A run that ended inside a test could have left VoiceOver on.
        turnVoiceOverOff()
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DOWNLOADS"] = "fail"
        app.launchEnvironment["FRUS_UI_TEST_DOWNLOAD_ON_SIGNAL"] = UndownloadedVolumeWalk.volumeId
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchArguments = UITestLaunch.arguments() + ["-frus.filterDownloadedOnly", "NO"]
    }

    override func tearDown() async throws {
        turnVoiceOverOff()
        UITestPresentation.dismissAnyPresentation(in: app)
        app?.terminate()
        app = nil
    }

    func testAFailedDownloadIsSaidToVoiceOver() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("Listens through iOS 27's VoiceOver service") }
        app.launch()
        UndownloadedVolumeWalk.open(in: app, navigator: navigator)
        XCTAssertTrue(app.buttons["Download Volume"].firstMatch.waitForExistence(timeout: 15), """
            The volume's page offers no Download Volume: is \(UndownloadedVolumeWalk.volumeId) on this simulator?
            """)

        let voiceOver = XCUIDevice.shared.voiceOverService
        try voiceOver.enable()
        RunLoop.current.run(until: Date().addingTimeInterval(2))
        XCTAssertEqual(notify_post(Self.startDownloadSignal), UInt32(NOTIFY_STATUS_OK),
                       "The system refused to post \(Self.startDownloadSignal), so no download will start")
        var heard: [String] = []
        for _ in 1...80 where !heard.contains(where: { $0.contains(UndownloadedVolumeWalk.failureLineStart) }) {
            RunLoop.current.run(until: Date().addingTimeInterval(0.25))
            let spoken = try voiceOver.currentSpeech().utterance
            if heard.last != spoken { heard.append(spoken) }
        }
        try voiceOver.disable()
        XCTAssertTrue(heard.contains { $0.contains(UndownloadedVolumeWalk.failureLineStart) }, """
            VoiceOver did not say "\(UndownloadedVolumeWalk.failureLine)" within twenty seconds of the \
            download's start. It said: \(heard)
            """)
    }

    /// Turns VoiceOver off if a test left it on.
    private func turnVoiceOverOff() {
        guard #available(iOS 27.0, *) else { return }
        let voiceOver = XCUIDevice.shared.voiceOverService
        if voiceOver.isEnabled { try? voiceOver.disable() }
    }
}

// MARK: - The walk to a volume that is not on the device

/// Browse ▸ the Subseries tile ▸ 1961–63 ▸ *Soviet Union*, the page `VolumeDownloadFailureTests` and
/// `VolumeDownloadFailureAnnouncementTests` stand on, with every volume listed
/// (`-frus.filterDownloadedOnly NO`).
@MainActor
enum UndownloadedVolumeWalk {

    /// *Foreign Relations of the United States, 1961–1963, Volume V, Soviet Union*: no suite downloads it,
    /// and it is the subseries' one title that names the Soviet Union.
    static let volumeId = "frus1961-63v05"

    /// What the page says when its download failed as with no connection: Keeping Current's words.
    static let failureLine = "The download failed because this device isn’t connected to the internet."

    /// How ``failureLine`` starts, for a test that listens: VoiceOver's service gives the first 64 characters of what it says
    /// and no more (iOS 27.0, L174).
    static let failureLineStart = "The download failed because this device isn’t connected"

    /// The page's "Downloading…" line.
    static func downloading(in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Downloading")).firstMatch
    }

    /// Opens the volume's page, failing with a distinct message at each step.
    ///
    /// - Parameters:
    ///   - app: The running app.
    ///   - navigator: The suite's tab navigator.
    static func open(in app: XCUIApplication, navigator: TabBarNavigator) {
        _ = navigator.select(.browse).tapped
        let tile = app.buttons["browse.root.subseriesTile"].firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: 20), "The Browse root's Subseries tile did not appear.")
        let subseries = app.buttons.matching(
            NSPredicate(format: "label BEGINSWITH %@", "Subseries 1961-63")).firstMatch
        for _ in 0..<3 {
            scrollUntilHittable(tile, in: app, attempts: 4)
            if tile.exists && tile.isHittable { tile.tap() }
            if subseries.waitForExistence(timeout: 5) { break }
        }
        scrollUntilHittable(subseries, in: app, attempts: 12)
        XCTAssertTrue(subseries.exists, "No 1961–63 subseries row after three taps on the Subseries tile.")
        subseries.tap()
        Thread.sleep(forTimeInterval: 0.8)

        let volume = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Soviet Union'")).firstMatch
        if !volume.waitForExistence(timeout: 10) { scrollUntilHittable(volume, in: app, attempts: 8) }
        XCTAssertTrue(volume.exists, "The Soviet Union volume's row did not appear in the subseries list.")
        scrollUntilHittable(volume, in: app, attempts: 8)
        volume.tap()
        Thread.sleep(forTimeInterval: 0.8)

        // On an iPhone the page's details, tags and subjects come first, and its Download Required
        // section is below the fold, out of a lazy list's tree until it is scrolled to (the suite's
        // first run, iPhone 17, iOS 27.0).
        let download = app.buttons["Download Volume"].firstMatch
        if !download.waitForExistence(timeout: 5) { scrollUntilHittable(download, in: app, attempts: 10) }
    }

    /// Swipes up until `element` is present and hittable: a SwiftUI `List` is lazy.
    private static func scrollUntilHittable(_ element: XCUIElement, in app: XCUIApplication, attempts: Int) {
        for _ in 0..<attempts {
            if element.exists && element.isHittable { return }
            app.swipeUp(velocity: .slow)
        }
    }
}

// MARK: - VolumeBarTitleTests (L136, #2261; L150; L165, #2318)

/// A volume's page draws the volume's title in its navigation bar on the two lines its title view asks for,
/// wherever one line can't hold it (#2261), and without the series' name (L150, the owner's answers 614, 634 and
/// 636), on an iPhone and on an iPad at every width (answer 635). In a narrow iPad window it may take a third line
/// (L165, #2318, answer 733). VoiceOver still reads the whole title. Its crumb in Browse's breadcrumb bar draws the
/// same words (answer 649).
///
/// ## The defects
/// - **One line (L136, #2261).** `TwoLineNavTitleView` gives a title with no parent line two lines and lets it
///   shrink to 80%. Under iOS 27 the bar offers its principal item about one line's height and draws the height
///   the item takes, and a line limit is a ceiling, not a request, so the title took the one line it was offered:
///   *Foreign Relations of the United States, 19…* for every volume on an iPhone 17 under iOS 27.0 (L119's
///   finding). In a small app under iOS 27.0 (L136), the item measured 310 × 14.3 pt as shipped, and 278.7 × 38,
///   both lines whole, once asked for the height its lines need.
/// - **The series' name (L150).** On its two lines the iPhone 17's bar drew *Foreign Relations of the United
///   States, / 1961–1963, Volume VI, Kennedy-Khrushc…*: the name, which no volume differs by, took the first line,
///   and the words that tell this volume apart ran out on the second. Measured in Core Text, 407 of the 553 titles
///   were cut there, and 5 fit whole. In an iPad window at its least width, 375 points, the title view is 175 points
///   wide, and it drew *Foreign Relations of the / United States, 1961–1963,…*, none of the volume's own words.
/// - **The crumb (L150, answer 649).** Under the bar, on an iPhone and in an iPad window at a compact width, Browse's
///   breadcrumb draws the volume's crumb in one line cut at 220 points, which the series' name alone fills: it drew
///   *Foreign Relations of the United State…*, and the 553 volumes' crumbs drew four different strings.
/// - **Two lines in 175 points (L165, #2318).** Without the series' name, the narrow window's bar drew *1961–1963,
///   Volume VI, / Kennedy-Khrushchev Exch…*, in smaller text. Measured in Core Text, 248 of the 553 titles were cut
///   there, against 106 on an iPhone 17.
///
/// ## Oracles
/// The title view is one accessibility element in the bar whose label is the whole title. Each test finds it by
/// that label, so each also requires that VoiceOver reads the title whole.
/// - **Two lines:** the element's height is set against the line of the bar's font (`subheadline`, semibold, at the
///   default size). Where one line of the title without the series' name, the shortest form the bar draws, is
///   wider than the element, it must be at least one and a half lines tall. Where one line holds it, as on a wide
///   iPad bar, the test is a control and says so in its log.
/// - **The words drawn:** Vision reads the screen's picture where the element draws, 8 points above and below its frame,
///   since the bar draws the title's lines a little taller than the frame. It must hold none of the series' name
///   and open with the volume's own words, *1961–1963, Volume VI, Kennedy*. On an iPhone, where two lines hold the
///   whole title, and on an iPad at its full width, where one does, it must hold all of *Kennedy-Khrushchev Exchanges*
///   too.
/// - **The narrow window:** the same, all of *Kennedy-Khrushchev Exchanges* too, in an iPad window narrowed by its
///   corner grip to its least width, 375 points. The title view there is 175 points wide, where this title needs
///   three lines even shrunk, so its end is what tells three lines from two. The test logs the element's frame, and
///   reads the page opened after the narrowing: a frame keeps the height it had when the page opened, however the
///   window's width then changes the lines drawn (L165). It skips on an iPhone, and where the window doesn't come to
///   100 points narrower than the screen. `tearDown` widens the window after each test that narrows it, since iPadOS
///   opens a window at its last size. The bar's two tests sort first and read the window as it opened, and the two
///   that narrow it measure against the screen's width, so neither depends on the other's widening.
/// - **The crumb:** found by the whole title VoiceOver reads, as the static text below the bar's title view and no
///   wider than a crumb's 220 points; the page's heading, by the same name, is wider. Vision reads the crumb's own
///   picture, which must hold none of the series' name and open with *1961–1963, Volume VI, Kennedy*. An iPad draws
///   no breadcrumb at a regular width (#238), so there the test narrows the window first, as the narrow window's
///   does.
///
/// Devices: iPhone 17, `OS=27.0`, and iPad Pro 13-inch (M5), `OS=27.2`, in portrait and in Windowed Apps
/// (`Planning/UI-Test-Destinations-Runbook.md`, `VolumeBarTitleTests`).
///
/// Version history:
///   1.0 — L136 (#2261): initial implementation
///   1.1 — L150 (answers 614, 634, 635 and 636): the words the bar draws, at full width and in a narrow iPad window
///   1.2 — L150 (answer 649): the volume's crumb
///   1.3 — L165 (#2318, answer 733): the narrow window's title is read to its end, which a third line holds, and in the
///          screen's picture: three lines begin above the bar's own
@MainActor
final class VolumeBarTitleTests: XCTestCase {

    /// The seeded volume's whole title: what VoiceOver reads, and what each test finds the bar's title by.
    private static let volumeTitle =
        "Foreign Relations of the United States, 1961–1963, Volume VI, Kennedy-Khrushchev Exchanges"

    /// The same title without the series' name, which the bar draws (L150).
    private static let shortTitle = "1961–1963, Volume VI, Kennedy-Khrushchev Exchanges"

    /// Carried by the assertion L136's test exists for.
    private static let oneLine = "TITLE HELD TO ONE LINE"

    /// Carried by the assertion L150's tests exist for.
    private static let seriesNameDrawn = "SERIES' NAME DRAWN"

    var app: XCUIApplication!

    /// Resolves tab destinations across every representation.
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    /// Whether a test narrowed the app's window, which `tearDown` widens again: iPadOS opens a window at its last size.
    private var narrowedWindow = false

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_VOLUME"] = "frus1961-63v06"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchArguments = UITestLaunch.arguments() + ["-frus.filterDownloadedOnly", "YES"]
        app.launch()
    }

    override func tearDown() async throws {
        if narrowedWindow, let app, app.state == .runningForeground {
            WindowedAppsGrip.widen(app, to: XCUIApplication(bundleIdentifier: "com.apple.springboard").frame)
        }
        narrowedWindow = false
        app = nil
    }

    /// Opens the seeded volume's page and reads the bar's title view against the bar's line.
    func testTheBarGivesTheTitleTwoLines() throws {
        let title = openTheSeededVolumesBarTitle()
        let frame = title.frame
        let font = Self.barFont
        let line = font.lineHeight
        // L150: the bar draws the title without the series' name, so the line is set against that shorter form. Before
        // L150, when the bar drew the whole title, a bar too narrow for the short form was too narrow for it as well.
        let oneLineWidth = (Self.shortTitle as NSString).size(withAttributes: [.font: font]).width
        let reading = """
            the title view is \(Int(frame.width)) × \(String(format: "%.1f", frame.height)) pt; the bar's line \
            is \(String(format: "%.1f", line)) pt, and the title without the series' name takes \
            \(Int(oneLineWidth)) pt on one
            """
        print("[#2261] \(reading)")
        attachScreen(named: "#2261 the volume's page and its bar")

        guard oneLineWidth > frame.width + 1 else {
            print("[#2261] A control here: one line holds the title.")
            XCTAssertGreaterThanOrEqual(frame.height, line * 0.75,
                                        "The title view is shorter than a line of its own text: \(reading).")
            return
        }
        XCTAssertGreaterThanOrEqual(frame.height, line * 1.5, """
            \(Self.oneLine): \(reading). One line can't hold the title, and the view asks for two, but the \
            bar shows one.
            """)
    }

    /// L150 (answers 614 and 635): the bar draws the seeded volume's title without the series' name, and all of the
    /// words that tell the volume apart, while VoiceOver reads it whole.
    func testTheBarLeavesOffTheSeriesName() throws {
        let title = openTheSeededVolumesBarTitle()
        let drawn = try wordsDrawn(by: title, named: "L150 the bar's title as drawn")
        attachScreen(named: "L150 the volume's page and its bar")
        requireTheShortTitle(drawn, in: title, where: "")
    }

    /// L150 (answer 635) and L165 (#2318): in an iPad window narrowed to its least width, 375 points, where the bar's
    /// title view is narrower than an iPhone 17's, it draws the title without the series' name too, and all of the
    /// words that tell the volume apart, on the third line it may take there.
    func testTheNarrowWindowsBarLeavesOffTheSeriesName() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else {
            throw XCTSkip("An iPhone's window does not narrow: testTheBarLeavesOffTheSeriesName reads its bar.")
        }
        let narrow = try narrowTheWindow()
        let title = openTheSeededVolumesBarTitle()
        let drawn = try wordsDrawn(by: title, named: "L150 the bar's title in a \(narrow.width)-point window")
        attachScreen(named: "L150 the volume's page in a \(narrow.width)-point window")
        requireTheShortTitle(drawn, in: title, where: narrow.place)
    }

    /// L150 (answer 649): the volume's crumb, in Browse's breadcrumb bar under the navigation bar, draws the volume's
    /// title without the series' name too, the volume's own words first. An iPad draws the breadcrumb only at a
    /// compact width (#238), so there the test narrows the window first.
    func testTheCrumbLeavesOffTheSeriesName() throws {
        let place = try UIDevice.current.userInterfaceIdiom == .pad ? narrowTheWindow().place : ""
        _ = openTheSeededVolumesBarTitle()
        let crumb = try XCTUnwrap(theVolumesCrumb(), """
            No crumb named "\(Self.volumeTitle)" under the bar: the breadcrumb bar is not drawn, or the volume's crumb \
            lost the whole title VoiceOver reads.
            """)
        guard let image = crumb.screenshot().image.cgImage else {
            XCTFail("The crumb's screenshot has no bitmap.")
            return
        }
        let drawn = try wordsRead(in: image, named: "L150 the volume's crumb as drawn")
        attachScreen(named: "L150 the volume's page and its crumb")
        requireTheShortCrumb(drawn, in: crumb, where: place)
    }

    /// Narrows the app's window by its corner grip to its least width, for `tearDown` to widen again. Returns the
    /// window's new width and where it was read, for the log; skips where the window doesn't come to 100 points
    /// narrower than the screen, naming Windowed Apps. It measures against the screen, not the window as it opened,
    /// so a test that follows one whose widening failed still narrows the window and reads it.
    private func narrowTheWindow() throws -> (width: Int, place: String) {
        let screen = XCUIApplication(bundleIdentifier: "com.apple.springboard").frame
        narrowedWindow = true
        WindowedAppsGrip.narrow(app, speed: 900)
        Thread.sleep(forTimeInterval: 1.5)
        let narrow = app.windows.firstMatch.frame
        guard narrow.width < screen.width - 100 else {
            narrowedWindow = false
            throw XCTSkip("""
                The window is \(Int(narrow.width)) points wide on a screen of \(Int(screen.width)): run the iPad in \
                Windowed Apps (Settings ▸ Multitasking & Gestures).
                """)
        }
        let place = "in a window narrowed to \(Int(narrow.width)) points on a screen of \(Int(screen.width))"
        return (Int(narrow.width), place)
    }

    /// The volume's crumb in Browse's breadcrumb bar, found by the whole title VoiceOver reads: of the static texts by
    /// that name, the one below the bar's title view and no wider than a crumb's 220 points
    /// (`BrowserBreadcrumbBar.maxCrumbWidth`). The page's own heading, by the same name, is wider. Waits up to 20 s.
    private func theVolumesCrumb() -> XCUIElement? {
        let title = app.navigationBars.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@", Self.volumeTitle)).firstMatch
        let named = app.staticTexts.matching(NSPredicate(format: "label == %@", Self.volumeTitle))
        let deadline = Date().addingTimeInterval(20)
        repeat {
            let below = title.frame.maxY
            let crumbs = named.allElementsBoundByIndex.filter {
                $0.frame.minY >= below && $0.frame.width > 0 && $0.frame.width <= 220.5
            }
            if let crumb = crumbs.min(by: { $0.frame.minY < $1.frame.minY }) { return crumb }
            Thread.sleep(forTimeInterval: 0.5)
        } while Date() < deadline
        return nil
    }

    /// Opens the seeded volume's page and returns the bar's title view, found by the whole title VoiceOver reads.
    private func openTheSeededVolumesBarTitle() -> XCUIElement {
        VolumeAnnotationsSectionTests.openSeededVolume(in: app, navigator: navigator)
        let title = app.navigationBars.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@", Self.volumeTitle)).firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 20), """
            The bar names no element "\(Self.volumeTitle)": the volume's page did not open, or its title view \
            lost its label, which VoiceOver reads whole.
            """)
        return title
    }

    /// Logs what the bar draws, and requires none of the series' name in it and the seeded volume's own words, first
    /// and to their end: two lines hold them on an iPhone 17 and one on an iPad at its full width, and three in a
    /// window at its least width (L165).
    ///
    /// - Parameters:
    ///   - drawn: The words Vision read in the title view.
    ///   - title: The title view.
    ///   - place: Where the bar was read, for the log and the failure, or `""` for the window as it opened.
    private func requireTheShortTitle(_ drawn: String, in title: XCUIElement, where place: String) {
        let reading = """
            \(place.isEmpty ? "" : "\(place), ")the title view is \(Int(title.frame.width)) × \
            \(String(format: "%.1f", title.frame.height)) pt, and Vision reads “\(drawn)” there
            """
        print("[L150] \(reading)")
        let words = Self.letters(drawn)
        XCTAssertFalse(words.contains(Self.letters("Foreign Relations")), """
            \(Self.seriesNameDrawn): \(reading). No volume differs by the series' name, and the bar leaves it off \
            (L150, answers 614 and 635).
            """)
        XCTAssertTrue(words.hasPrefix(Self.letters("1961–1963, Volume VI, Kennedy")), """
            The bar leaves off the series' name but doesn't open with the volume's own words: \(reading).
            """)
        XCTAssertTrue(words.contains(Self.letters("Kennedy-Khrushchev Exchanges")), """
            The bar leaves off the series' name but doesn't draw all of the words that tell the volume apart, which \
            its lines hold here, the third of them in a narrow iPad window (#2318): \(reading).
            """)
    }

    /// Logs what the crumb draws, and requires none of the series' name in it and the seeded volume's own words first.
    /// The crumb ends this title in an ellipsis: 220 points hold *1961–1963, Volume VI, Kennedy-Khr…*.
    private func requireTheShortCrumb(_ drawn: String, in crumb: XCUIElement, where place: String) {
        let reading = """
            \(place.isEmpty ? "" : "\(place), ")the volume's crumb is \(Int(crumb.frame.width)) × \
            \(String(format: "%.1f", crumb.frame.height)) pt, and Vision reads “\(drawn)” there
            """
        print("[L150] \(reading)")
        let words = Self.letters(drawn)
        XCTAssertFalse(words.contains(Self.letters("Foreign Relations")), """
            \(Self.seriesNameDrawn) in the crumb: \(reading). No volume differs by the series' name, and the crumb \
            leaves it off as the bar does (L150, answer 649).
            """)
        XCTAssertTrue(words.hasPrefix(Self.letters("1961–1963, Volume VI, Kennedy")), """
            The crumb leaves off the series' name but doesn't open with the volume's own words: \(reading).
            """)
    }

    /// The bar's title font at the default size: `subheadline`, semibold.
    private static var barFont: UIFont {
        UIFont.systemFont(ofSize: UIFont.preferredFont(forTextStyle: .subheadline).pointSize, weight: .semibold)
    }

    /// Attaches a screenshot of the whole screen, kept with the run's result. It's the screen's own, since iPadOS
    /// centres a window narrowed in Windowed Apps: L150's first run found the app's screenshot of a 375-point window
    /// taken from the screen's leading 375 points, which held the window's edge alone.
    private func attachScreen(named name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// The words Vision reads in the bar where `element` draws, its lines from the top down joined by spaces. The
    /// picture is the screen's own, cut to the element's frame with 4 points either side and 8 above and below. The bar
    /// draws the title's lines a little taller than the frame XCUI gives the element: on the iPhone 17 the second line's
    /// ink runs 3.3 points below a frame of 30.7, so a picture of the element alone cut its descenders, and Vision read
    /// *Exchanges* as *Exchandes* (L150's run 2). The bar's whole height is too much: on an iPad at full width the bar
    /// holds the floating tab bar above the title, whose words Vision read first (run 3). And a picture of the bar, which
    /// this was cut from until L165, is too little: in the narrow window the frame of a title of three lines begins 1.5
    /// points above the bar's, so the cut took the top off the first line, and Vision read *1961–1963, Volume VI* as
    /// *190-3, volme v*. The picture is attached as `name`.
    private func wordsDrawn(by element: XCUIElement, named name: String) throws -> String {
        let shot = XCUIScreen.main.screenshot().image
        guard let screen = shot.cgImage, shot.size.width > 0 else {
            XCTFail("The screen's picture has no bitmap.")
            return ""
        }
        // Pixels per point. XCUI gives a frame in the screen's points wherever the app's window stands, and `setUp` holds
        // the device upright, so the frame and the picture share an origin.
        let scale = CGFloat(screen.width) / shot.size.width
        let span = element.frame.insetBy(dx: -4, dy: -8)
        let cut = CGRect(x: span.minX * scale, y: span.minY * scale, width: span.width * scale, height: span.height * scale)
            .integral.intersection(CGRect(x: 0, y: 0, width: screen.width, height: screen.height))
        guard !cut.isEmpty, let image = screen.cropping(to: cut) else {
            XCTFail("The screen's picture, \(screen.width) × \(screen.height) pixels, holds no part of \(span).")
            return ""
        }
        return try wordsRead(in: image, named: name)
    }

    /// The words Vision reads in `image`, its lines from the top down joined by spaces. The picture is attached as
    /// `name`.
    private func wordsRead(in image: CGImage, named name: String) throws -> String {
        let attachment = XCTAttachment(image: UIImage(cgImage: image))
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        try VNImageRequestHandler(cgImage: image).perform([request])
        return (request.results ?? [])
            .sorted { $0.boundingBox.midY > $1.boundingBox.midY }
            .compactMap { $0.topCandidates(1).first?.string }
            .joined(separator: " ")
    }

    /// `text` lower-cased, with its letters and digits alone, so a line break, a hyphen or a dash Vision reads another
    /// way compares as the same words.
    private static func letters(_ text: String) -> String {
        text.lowercased().filter { $0.isLetter || $0.isNumber }
    }
}
