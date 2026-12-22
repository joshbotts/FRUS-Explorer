// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import XCTest

/// What happens when a **document** lands in F-2's two-pane detail pane (UI review F-2 follow-up).
///
/// ## The interaction, and why it was left unverified
/// `#914` shipped the two-pane and its probe drilled three levels — subseries, volume,
/// compilation. It never opened a *document*, and the document level is the one that brings a
/// second pane of its own: `DocumentView` presents the Research rail as a trailing `.inspector`
/// on every non-phone idiom, defaulting **open** (`panelVisible = true`, and `.rememberLast`
/// leaves it alone). So a document in the detail pane asks for three columns in a container that
/// was gated for two.
///
/// The arithmetic is the finding, and it does not depend on which container the inspector
/// resolves against: a rail is a fixed-width column either way, so the reader gets
/// `container − listPane − rail`. At F-2's own 820 pt gate that is roughly **160 pt of document**.
/// The app already states the floor it violates — `MacDocumentView.railOverlayBreakpoint`
/// (`:349`) exists so the Mac's reading column "never reflows below its ~340 pt floor".
///
/// ## Why this suite seeds a volume instead of joining `UIObstructionTests`
/// Reaching a document needs one on disk. `CompilationDocumentsTests` established the seam for
/// that (`FRUS_UI_TEST_SEED_VOLUME` + `-frus.filterDownloadedOnly YES`), and this suite reuses its
/// navigation verbatim. It is a separate `XCTestCase` for the same reason that one is: the launch
/// configuration differs from `UIObstructionTests`', and the two cannot share a host.
///
/// ## The recorded hazard this suite walks into deliberately
/// `CompilationDocumentsTests`' coverage ledger records that a `testDocumentRowOpensReader` was
/// written, run, and **removed**: after the reader pushed, every XCUI query timed out with
/// "Failed to get matching snapshots" for ~200 s, on iPhone 17 Pro. Two causes were left
/// unseparated — a fixture the loader waits on, or the accessibility snapshot and the `WKWebView`
/// bring-up wedging each other.
///
/// This suite therefore measures **before** it asserts, prints every number it takes, and keeps
/// its post-open queries to the cheapest forms available. If the wedge reproduces here, that is
/// itself the result: it means the interaction is not reachable by this harness on iPad either,
/// and the geometry has to be settled another way.
///
/// Version history:
///   1.0 — F-2 follow-up: the document-into-the-detail-pane interaction
///   1.1 — #1694: the walk opens the fixture's subseries by name, not the first subseries row
///   1.2 — L166 (#2320): launches with the Research rail open, which it measures beside, where it took the
///         setting an earlier suite left stored
@MainActor
final class TwoPaneDocumentTests: XCTestCase {

    /// The manifest volume the fixture is written for — the same one `CompilationDocumentsTests`
    /// seeds, so a single `UITestVolumeSeeder` fixture serves both suites.
    private static let seededVolumeId = "frus1961-63v06"

    /// The seeded volume's subseries, as its row's label begins (#1694): a real volume of a later
    /// subseries on the simulator puts its row first (see `CompilationDocumentsTests`).
    private static let seededSubseriesLabel = "Subseries 1961-63"

    /// The compilation `<head>` in the seeded fixture. Must match `UITestVolumeSeeder`.
    private static let compilationTitle = "UI Test Compilation"

    /// The first document `<head>` in the seeded fixture. Must match `UITestVolumeSeeder`.
    private static let firstDocumentTitle = "UI Test Document One"

    /// The list pane's width in `BrowserView` (`twoPaneLayout`, `listPaneWidth`).
    private static let listPaneWidth: CGFloat = 340

    var app: XCUIApplication!

    /// Resolves tab destinations across every representation, including the floating iPad bar when
    /// it has paged a tab off screen. Shared with every other suite — this was one of six
    /// hand-copied ladders, none of which could page.
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_VOLUME"] = Self.seededVolumeId
        app.launchArguments = UITestLaunch.arguments() + [
            "-frus.filterDownloadedOnly", "YES",
            // The rail is the third column measured here. Its setting is stored, so a suite that closed it
            // would leave it closed for this one (#2320).
            "-frus.document.researchPanel.visible", "YES",
        ]
        app.launch()
    }

    override func tearDown() async throws {
        app = nil
    }

    // MARK: - Navigation (borrowed from CompilationDocumentsTests)

    @discardableResult
    private func selectSection(_ label: String,
                               file: StaticString = #filePath, line: UInt = #line) -> Bool {
        guard let destination = TabDestination(rawValue: label) else {
            XCTFail("'\(label)' is not one of MainTabView's five tabs", file: file, line: line)
            return false
        }
        return navigator.select(destination, file: file, line: line).tapped
    }

    private var subseriesRow: XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", Self.seededSubseriesLabel)).firstMatch
    }

    private var volumeRow: XCUIElement {
        app.buttons.matching(
            NSPredicate(format: "label CONTAINS[c] 'Kennedy-Khrushchev'")).firstMatch
    }

    private var compilationRow: XCUIElement {
        app.buttons.matching(
            NSPredicate(format: "label CONTAINS[c] %@", Self.compilationTitle)).firstMatch
    }

    private var documentRow: XCUIElement {
        app.buttons.matching(
            NSPredicate(format: "label CONTAINS[c] %@", Self.firstDocumentTitle)).firstMatch
    }

    /// Swipes up until `element` is present and hittable. SwiftUI `List` is lazy, so a row below
    /// the fold is absent from the accessibility tree, not merely invisible.
    private func scrollDownUntil(_ element: XCUIElement, attempts: Int) {
        for _ in 0..<attempts {
            if element.exists && element.isHittable { return }
            app.swipeUp(velocity: .slow)
            Thread.sleep(forTimeInterval: 0.4)
        }
    }

    /// Counts the cells on each side of the pane divider and reports the widest.
    @discardableResult
    private func panes(_ step: String) -> (list: Int, detail: Int, widest: CGFloat) {
        var list = 0, detail = 0, widest = CGFloat(0)
        let divider = Self.listPaneWidth
        for index in 0..<app.cells.count {
            let frame = app.cells.element(boundBy: index).frame
            if frame.maxX <= divider + 12 { list += 1 }
            if frame.minX >= divider - 12 { detail += 1 }
            widest = max(widest, frame.width)
        }
        print("[F-2 doc] \(step): list=\(list) detail=\(detail) widest=\(widest)")
        return (list, detail, widest)
    }

    // MARK: - The probe

    /// Opens a document into the two-pane detail pane and measures what the reader is left with.
    func testDocumentInTwoPaneDetailPane() throws {
        #if canImport(UIKit)
        try XCTSkipUnless(
            UIDevice.current.userInterfaceIdiom == .pad,
            "iPad-only: the two-pane gate requires a pad idiom and 820pt of content width"
        )
        #else
        throw XCTSkip("UIKit-only test")
        #endif

        selectSection("Browse")

        let window = app.windows.firstMatch.frame
        print("[F-2 doc] window=\(window)")

        // The two-pane placeholder is the layout probe. Skipping on its absence rather than
        // asserting a width lets this run on ANY iPad and report honestly which side of the gate
        // that device falls on — which is the question for the 11-inch, whose 834pt sits 14pt
        // above the gate.
        try XCTSkipUnless(
            app.staticTexts["Choose a Subseries"].waitForExistence(timeout: 10),
            "Browse is a single column at \(window.width)pt — this device is below the two-pane "
                + "gate, so the interaction does not arise here"
        )

        // #1051 B-1 (root 2a): the subseries list moved one tap deep behind the root's
        // "Subseries" tile (in the persistent list pane); the directory renders in the
        // detail pane and the rows keep their labels.
        let subseriesTile = app.buttons["browse.root.subseriesTile"].firstMatch
        XCTAssertTrue(subseriesTile.waitForExistence(timeout: 15),
                      "The Browse root's Subseries tile did not appear in the list pane")
        subseriesTile.tap()
        Thread.sleep(forTimeInterval: 1.0)

        XCTAssertTrue(subseriesRow.waitForExistence(timeout: 15),
                      "No \"\(Self.seededSubseriesLabel)\" row with filterDownloadedOnly=YES — the "
                          + "fixture volume was probably not seeded")
        subseriesRow.tap()
        Thread.sleep(forTimeInterval: 1.0)
        panes("subseries")

        XCTAssertTrue(volumeRow.waitForExistence(timeout: 10), "The seeded volume's row is absent")
        volumeRow.tap()
        Thread.sleep(forTimeInterval: 1.0)
        panes("volume")

        scrollDownUntil(compilationRow, attempts: 8)
        XCTAssertTrue(compilationRow.waitForExistence(timeout: 15),
                      "The seeded volume's compilation row did not appear")
        compilationRow.tap()
        Thread.sleep(forTimeInterval: 1.0)

        let indexNow = app.buttons["Index Now"]
        if indexNow.waitForExistence(timeout: 5), indexNow.isEnabled { indexNow.tap() }

        XCTAssertTrue(documentRow.waitForExistence(timeout: 60),
                      "No document rows at the compilation level")
        let compilationPanes = panes("compilation")
        XCTAssertGreaterThan(compilationPanes.list, 0,
                             "the corpus list is gone before the document even opened")

        // ── The interaction this suite exists for ──────────────────────────────────────────
        print("[F-2 doc] opening the document…")
        documentRow.tap()
        Thread.sleep(forTimeInterval: 6.0)

        // Cheapest post-open query first. If the recorded wedge reproduces, it stalls here and
        // the ~200 s stall IS the result — see the class docstring.
        print("[F-2 doc] after open: navBars=\(app.navigationBars.count)")

        let webViews = app.webViews
        print("[F-2 doc] webViews=\(webViews.count)")
        guard webViews.count > 0 else {
            XCTFail("The document did not render a web view — nothing below measures the reader")
            return
        }
        let reader = webViews.firstMatch.frame
        print("[F-2 doc] webView frame=\(reader)")

        let addNote = app.buttons["Add Note"]
        print("[F-2 doc] Add Note (rail) exists=\(addNote.exists) "
              + "frame=\(addNote.exists ? "\(addNote.frame)" : "n/a")")
        XCTAssertTrue(addNote.exists,
                      "The Research rail is not present, so this run says nothing about the "
                          + "three-column arrangement it exists to measure")

        let after = panes("document")

        // The rule: below `documentMinimumWidth` (1100 = F-2's 820 gate + a 280pt rail) the list
        // pane is given up so the reader gets the width. Every iPad in portrait is below it.
        //
        // The oracle is the reader's LEFT EDGE, not the cell count. Before the fix the web view
        // began at x=340.5 on both devices measured — exactly the list pane's width — so a
        // leading edge near zero is the fix and nothing else produces it. Cell counts are a
        // corroborating check: `list` counts cells left of the divider, and the corpus list is
        // the only thing that puts any there.
        XCTAssertLessThan(
            reader.minX, 100,
            "The document begins at x=\(reader.minX) in a \(window.width)pt window — the corpus "
                + "list pane is still taking 340pt beside a reader that also has a 240pt Research "
                + "rail. Measured before the fix: 340.5 on both a 13-inch and an 11-inch iPad."
        )
        XCTAssertGreaterThan(
            reader.width, window.width * 0.6,
            "The reader is \(reader.width)pt of a \(window.width)pt window. Three columns left it "
                + "451.5pt on a 13-inch iPad — below the document's own 70ch measure, and below "
                + "the ~340pt floor MacDocumentView.railOverlayBreakpoint refuses to cross."
        )
        XCTAssertEqual(
            after.list, 0,
            "Cells are still present left of the divider at the document level — the corpus list "
                + "pane was not given up (F-2 follow-up)"
        )

        // Back must survive the list pane, or the reader is stranded — and at depth 1, which a
        // hand-off from Research or Search produces, it is the ONLY way out.
        let back = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Back'")).firstMatch
        XCTAssertTrue(back.exists,
                      "The detail pane offers no Back with the list pane gone — the document is a "
                          + "dead end")
        back.tap()
        Thread.sleep(forTimeInterval: 1.5)
        let restored = panes("after Back")
        XCTAssertGreaterThan(restored.list, 0,
                             "Going back from the document did not restore the corpus list pane")

        // ── The depth-1 case, driven rather than reasoned about ────────────────────────────
        //
        // Everything above is at depth 4, where Back renders from `pathDepth > 1` and would render
        // with the coupling removed. This is the case that discriminates: `ResumeReadingRow` calls
        // `vm.select(.document(entry))`, which REPLACES the path — a document at depth 1, the same
        // shape `consumePendingBrowseDocument` produces for a hand-off from Research, Search or a
        // citation. Depth 1 is exactly where the two-pane suppressed Back, on the grounds that the
        // corpus list was beside it, and it is the list this fix gives up.
        //
        // Reachable here only because the document above was actually read: the row renders
        // nothing without reading history. If it is absent the case is unexercised and this says
        // so, rather than passing quietly.
        vm_resumeReading()
    }

    /// Drills the corpus root's "Continue reading" row and asserts the depth-1 document is not a
    /// dead end. Split out for a legible failure, not because it stands alone — it needs the
    /// reading history the scenario above creates.
    private func vm_resumeReading() {
        // Scroll back to the top of the list pane: the compilation walk left it scrolled, and the
        // resume row is the FIRST row in `CorpusView`.
        app.swipeDown(velocity: .slow)
        Thread.sleep(forTimeInterval: 0.6)

        let resume = app.buttons.matching(
            NSPredicate(format: "label CONTAINS[c] 'Continue reading'")).firstMatch
        guard resume.waitForExistence(timeout: 5) else {
            XCTFail("No 'Continue reading' row after reading a document, so the depth-1 case — a "
                    + "document that REPLACES the path rather than extending it — went untested. "
                    + "That is the case where a missing Back is a dead end.")
            return
        }
        resume.tap()
        Thread.sleep(forTimeInterval: 5.0)

        let after = panes("resume (depth 1)")
        XCTAssertEqual(after.list, 0,
                       "The list pane survived a depth-1 document — the level gate reads the path's "
                           + "last element, and `select(_:)` replaces the path rather than appending")

        let back = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Back'")).firstMatch
        XCTAssertTrue(
            back.exists,
            "A depth-1 document has no Back and no list pane — a dead end. This is the coupling "
                + "`BrowseTwoPaneMetrics.showsBackControl` exists for: the old `depth > 1` rule was "
                + "correct only while the corpus list was guaranteed to be beside the document."
        )
    }
}

// MARK: - BrowseRootSelectionTests

/// The door open in Browse's iPad two-pane is marked in the corpus list beside it — and it is the only
/// door marked (#1431).
///
/// ## Why a UI test, and what it reads
/// The two-pane (F-2) keeps `CorpusView` on screen as a list pane beside the level a door opened, and
/// every door there is a plain `Button` row or a tile that paints its own card; neither draws a selected
/// state. Before #1431 nothing told the reader — or VoiceOver — which door the detail pane had come from.
/// The fix is two halves on one condition, keyed on `vm.navigationPath.first`: the selected fill and the
/// `.isSelected` trait. **This suite reads the trait and only the trait.** XCUI's `isSelected` reports it
/// and a fill changes no trait, so a door whose fill were deleted would pass every assertion here.
/// `BrowseRootOpenMarkSourceTests`, in the unit target, pins both halves on every door in the source;
/// whether the fill is visible is checked by eye, from the screenshots this suite keeps.
///
/// ## Where it can fail, and where it skips
/// It can fail only on an iPad whose Browse content area — the width `BrowserView`'s 820 pt gate
/// measures, which the tab sidebar narrows — reaches the gate. On an iPhone every test skips as iPad-only
/// before launching, measuring no width: the stack pushes a door's level over the root and no list stays
/// on screen to mark, so an iPhone run is a skip, not a guard. On an iPad under the gate the tests skip,
/// naming the width they measured; over it they never skip, and a two-pane that is not there fails, as
/// does a door the representation toggle loses. The resume-row test needs the DOCUMENT gate instead —
/// 1,100 pt, since the list pane survives a document only with room for the Research rail as well — which
/// in landscape an iPad Pro 13-inch reaches in the floating representation and not in the sidebar, so it
/// switches to the floating bar itself and skips below 1,100 pt naming the width. The suite turns the
/// device to landscape itself. It was measured only on iPad Pro 13-inch and iPad Air 13-inch; by the
/// repo's own widths an iPad mini (853 pt beside the landscape sidebar) and an 11-inch (about 930 pt)
/// clear the 820 pt gate too, so the suite runs, and can fail, there as well.
///
/// ## Both tab-bar representations
/// The first test runs in whichever representation the install has; the second toggles to the other and
/// asserts the open door survived and is still marked there. `tearDown` restores the install's own
/// representation while the device is still in landscape, then the orientation the test found — the
/// order #1367's review measured to matter.
///
/// ## Oracles
/// - Doors are found by identifier, and ALL of them at once by the `browse.root.` prefix, read from one
///   snapshot of the tree per sweep. A sweep must find every door it expects, or "no other door is
///   marked" would hold over an empty set; one that does not fails under its own tag.
/// - Arrival is checked apart from the mark, so a tap that did not take cannot read as a missing mark:
///   the navigation bar names the level (#1367 gave the two-pane's one bar the detail level's title) and
///   the empty-path placeholder has gone.
/// - Controls that `isSelected` is not on for every door: before any door is opened NO door is marked
///   (the first test only); and with a volume open from the root search, clearing the search brings
///   the ten always-drawn doors back with none marked — which fails an `isOpen` true for any open root,
///   or one comparing only the level's kind. That step cannot show the mark is not stuck on the last
///   door tapped (no door is tapped in that test, and the result tapped last is not drawn once the
///   search is cleared); the first test's ten doors, each marked ALONE in turn, and the Malta → United
///   Nations move show that.
/// - The Continue reading row must stay marked while the reader is deeper inside the document it
///   opened. The fixture carries no cross-reference to follow, so the test moves the reading history
///   the other way #1431's review found: it reads another document in Research, which writes a newer
///   entry while Browse's root stays put.
///
/// Version history:
///   1.0 — #1431: initial implementation
///   1.1 — #1431 review, round 1: the resume-row test reads a second document in Research and requires
///          the row still marked, and still naming its own document; the controls are described as
///          what they show
///   1.2 — #1694: the resume-row test opens the fixture's subseries by name; the first test still opens
///          the first subseries row, which any subseries answers
///   1.3 — 2026-11-15: #1905 (L15) — the root's subject door is titled *Subjects*
///   1.4 — R5 (1.0 (1823)): the resume-row test scrolls the volume's page to its compilation, which
///          the page's Editors' Annotations (#1860) put below the fold on a 13-inch iPad
///   1.5 — L166 (#2320): launches with the Research rail open, as a new install has it, where it took the
///          setting an earlier suite left stored
@MainActor
final class BrowseRootSelectionTests: XCTestCase {
    /// Resolves tab destinations across every representation.
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    private var app: XCUIApplication!

    /// The `.sidebarAdaptable` representation this launch found, restored in `tearDown`.
    private var baselineSidebarExpanded = false

    /// The orientation the test found, restored in `tearDown` after the representation.
    private var baselineOrientation: UIDeviceOrientation = .portrait

    /// Carried by every assertion about the mark, so an A/B can confirm a failure happened there and not
    /// at a precondition.
    private static let unmarked = "OPEN DOOR NOT MARKED ALONE"

    /// Carried by the sweep's precondition — every expected door found — so a sweep that finds none (an
    /// identifier renamed, a tree not yet drawn) fails under this tag and never under `unmarked`.
    private static let doorsMissing = "BROWSE DOORS NOT FOUND"

    /// `BrowseTwoPaneMetrics.minimumWidth`, which this target cannot import.
    private static let twoPaneGate: CGFloat = 820

    /// `BrowseTwoPaneMetrics.documentMinimumWidth`: the gate plus the 280 pt Research rail.
    private static let documentGate: CGFloat = 1100

    /// The volume `UITestVolumeSeeder` writes for the resume-row test — the one the other two-pane
    /// suites seed.
    private static let seededVolumeId = "frus1961-63v06"

    /// `seededVolumeId`'s subseries, as its row's label begins (#1694): a real volume of a later
    /// subseries on the simulator puts its row first (see `CompilationDocumentsTests`).
    private static let seededSubseriesLabel = "Subseries 1961-63"

    /// The fixture document the resume-row test reads in Research, after Continue reading has reopened
    /// the first — `UITestVolumeSeeder`'s second.
    private static let otherDocumentId = "d2"

    /// `otherDocumentId`'s title, which its navigation bar carries.
    private static let otherDocumentTitle = "UI Test Document Two"

    /// The corpus root's identifier prefix, and the identifiers of its doors (`CorpusView`).
    private static let prefix = "browse.root."
    private static let people = prefix + "peopleRow"
    private static let topics = prefix + "topicsRow"
    private static let subseriesTile = prefix + "subseriesTile"
    private static let archivesTile = prefix + "archivesTile"
    private static let resumeRow = prefix + "resumeRow"

    /// A root-search result row's identifier.
    private static func searchResult(_ volumeId: String) -> String { prefix + "searchResult." + volumeId }

    /// Every door the root always draws, with the title its level gives the navigation bar.
    private static let doors: [(identifier: String, title: String)] = [
        (people, "People"),
        (topics, "Subjects"),
        (subseriesTile, "Subseries"),
        (prefix + "catalogueTile", "All Volumes"),
        (prefix + "administrationsTile", "Administrations"),
        (prefix + "editorsTile", "Editors"),
        (archivesTile, "Archives"),
        (prefix + "clustersTile", "Clusters"),
        (prefix + "scopesRow", "My Scopes"),
        (prefix + "corporaRow", "Working Corpora"),
    ]

    /// The identifiers of `doors`.
    private static var doorIdentifiers: Set<String> { Set(doors.map(\.identifier)) }

    override func setUp() async throws {
        continueAfterFailure = false
        let found = XCUIDevice.shared.orientation
        baselineOrientation = found.isValidInterfaceOrientation ? found : .portrait
        XCUIDevice.shared.orientation = .landscapeLeft
    }

    override func tearDown() async throws {
        // Restore the install's representation whoever displaced it, while still in landscape, and
        // wait for it to read as found before rotating back (#1367's review measured the order).
        if app != nil, navigator.sidebarIsExpanded != baselineSidebarExpanded,
           let toggle = navigator.sidebarToggleButton(timeout: 2) {
            toggle.tap()
            _ = waitUntil(5) { navigator.sidebarIsExpanded == baselineSidebarExpanded }
        }
        XCUIDevice.shared.orientation = baselineOrientation
        app = nil
    }

    // MARK: - Tests

    /// In the launch representation: no door marked before one is opened; then each door the root
    /// always draws, opened in turn, is the only one marked; a level opened inside a door keeps that door
    /// marked, and so do Back and leaving the tab.
    func testEachOpenDoorAloneIsMarked() throws {
        try requirePad()
        launch()
        try openBrowseTwoPane()
        let representation = representationName

        assertMarked(nil, among: Self.doorIdentifiers, "before any door is opened", representation)

        for door in Self.doors {
            row(door.identifier).tap()
            assertArrived(at: door.title, "opening \(door.title)", representation)
            assertMarked(door.identifier, among: Self.doorIdentifiers, "after opening \(door.title)", representation)
            if door.identifier == Self.people || door.identifier == Self.archivesTile {
                attachScreenshot("#1431 \(door.title) open — \(representation)")
            }
        }

        // A level opened INSIDE a door keeps the door marked: the mark follows the path's root. Any
        // subseries will do (#1694): nothing here depends on which one opens, and this launch pins the
        // downloaded-only filter off, so the first row is the catalogue's latest whatever volumes the
        // simulator holds.
        row(Self.subseriesTile).tap()
        assertArrived(at: "Subseries", "opening Subseries again", representation)
        let subseries = app.buttons.matching(NSPredicate(
            format: "label BEGINSWITH 'Subseries ' AND identifier != %@", Self.subseriesTile)).firstMatch
        XCTAssertTrue(subseries.waitForExistence(timeout: 15),
                      "the subseries directory drew no subseries row [\(representation)]")
        subseries.tap()
        XCTAssertTrue(backControl.waitForExistence(timeout: 10),
                      "opening a subseries did not deepen the detail pane [\(representation)]")
        assertMarked(Self.subseriesTile, among: Self.doorIdentifiers, "after opening a subseries inside it",
                     representation)

        backControl.tap()
        assertArrived(at: "Subseries", "Back from the subseries", representation)
        assertMarked(Self.subseriesTile, among: Self.doorIdentifiers, "after Back", representation)

        XCTAssertTrue(navigator.select(.research).tapped, "no Research tab [\(representation)]")
        XCTAssertTrue(navigator.select(.browse).tapped, "no Browse tab on return [\(representation)]")
        assertArrived(at: "Subseries", "returning to Browse", representation)
        assertMarked(Self.subseriesTile, among: Self.doorIdentifiers, "after leaving the tab and returning",
                     representation)
    }

    /// In the OTHER representation: the open door and its mark survive the toggle, and a door opened
    /// there is marked alone.
    func testTheMarkHoldsInTheOtherTabBarRepresentation() throws {
        try requirePad()
        launch()
        try openBrowseTwoPane()
        let launched = representationName

        row(Self.archivesTile).tap()
        assertArrived(at: "Archives", "opening Archives", launched)
        assertMarked(Self.archivesTile, among: Self.doorIdentifiers, "after opening Archives", launched)

        let toggle = try XCTUnwrap(navigator.sidebarToggleButton(timeout: 5),
                                   "no sidebar toggle — the other representation cannot be reached [\(launched)]")
        toggle.tap()
        XCTAssertTrue(waitUntil { navigator.sidebarIsExpanded != baselineSidebarExpanded },
                      "the toggle did not change the tab-bar representation from \(launched)")
        let toggled = representationName

        // The skip keys on the width the gate measures and on nothing else. Archives leaving the
        // detail while the content area is still over the gate is a lost door, and fails below.
        let width = try contentWidth(toggled)
        try XCTSkipIf(width < Self.twoPaneGate, """
            In the \(toggled) representation Browse's content area is \(Int(width)) pt, under the 820 pt \
            two-pane gate, so no list stays beside the detail to mark. Run on iPad Pro 13-inch or iPad Air \
            13-inch.
            """)
        XCTAssertTrue(waitUntil(5) { row(Self.archivesTile).isHittable }, """
            TWO-PANE LOST ON THE TOGGLE: Browse's content area is \(Int(width)) pt, over the 820 pt gate, \
            but the corpus list is not on screen beside the detail [\(toggled)]
            """)
        XCTAssertTrue(app.navigationBars["Archives"].waitForExistence(timeout: 10), """
            DOOR LOST ON THE TOGGLE: Archives left the detail pane when the representation changed, though \
            Browse's content area is \(Int(width)) pt and still two-pane [\(toggled)]. Bars: \(barIdentifiers)
            """)
        assertMarked(Self.archivesTile, among: Self.doorIdentifiers, "after toggling to the other representation",
                     toggled)
        attachScreenshot("#1431 Archives open — \(toggled)")

        row(Self.people).tap()
        assertArrived(at: "People", "opening People", toggled)
        assertMarked(Self.people, among: Self.doorIdentifiers, "after opening People", toggled)
        attachScreenshot("#1431 People open — \(toggled)")
    }

    /// The root search's result rows are doors too: the one opened is marked alone, the mark moves with
    /// the next, and clearing the search brings the doors back with none marked.
    func testTheOpenSearchResultAloneIsMarked() throws {
        try requirePad()
        launch()
        try openBrowseTwoPane()
        let representation = representationName

        let field = app.textFields["browse.root.searchField"]
        XCTAssertTrue(field.waitForExistence(timeout: 15), "no root search field [\(representation)]")
        field.tap()
        // Thirteen manifest volumes carry "frus1945" in their id; these two are the fourth and fifth.
        field.typeText("frus1945")
        let malta = Self.searchResult("frus1945Malta")
        let unitedNations = Self.searchResult("frus1945v01")
        let results: Set<String> = [malta, unitedNations]
        assertMarked(nil, among: results, "before a result is opened", representation)

        row(malta).tap()
        assertArrivedAtVolume(titled: "Malta and Yalta", listRow: malta, "opening the Malta result", representation)
        assertMarked(malta, among: results, "after opening the Malta result", representation)

        row(unitedNations).tap()
        assertArrivedAtVolume(titled: "The United Nations", listRow: unitedNations,
                              "opening the United Nations result", representation)
        assertMarked(unitedNations, among: results, "after moving to the United Nations result", representation)
        attachScreenshot("#1431 search result open — \(representation)")

        // The volume stays open; the doors come back; none of them opened it. Tapping a result scrolled
        // the list pane to it, and the lazy list drops the search field's row from the tree once it is
        // off screen (measured), so scroll the list pane back to the top first — by dragging a result
        // row, which only the list pane holds.
        let clear = app.buttons["Clear volume search"]
        for _ in 0..<6 where !clear.exists {
            row(unitedNations).swipeDown(velocity: .fast)
        }
        XCTAssertTrue(clear.waitForExistence(timeout: 5), "no Clear volume search control [\(representation)]")
        clear.tap()
        assertMarked(nil, among: Self.doorIdentifiers, "after clearing the search with a volume open",
                     representation)
    }

    /// The "Continue reading" row is a door as well — it SELECTS its document — so it is marked while
    /// that document is the open root, and not while the same document is open under another door; and
    /// it stays marked, still naming that document, when a newer read moves the reading history.
    func testTheResumeRowIsMarkedWhileItsDocumentIsOpen() throws {
        try requirePad()
        launch(seedingVolume: true, notingDocument: Self.otherDocumentId)
        XCTAssertTrue(navigator.select(.browse, resolveTimeout: 10).tapped, "no Browse tab")
        // The list pane stays beside a document only where the Research rail fits as well; in landscape
        // the sidebar takes that width on a 13-inch iPad, so this test runs in the floating bar.
        if navigator.sidebarIsExpanded {
            let toggle = try XCTUnwrap(navigator.sidebarToggleButton(timeout: 5),
                                       "no sidebar toggle to reach the floating tab bar")
            toggle.tap()
            XCTAssertTrue(waitUntil { !navigator.sidebarIsExpanded }, "the toggle did not collapse the sidebar")
        }
        let representation = representationName
        let width = try contentWidth(representation)
        try XCTSkipIf(width < Self.documentGate, """
            Browse's content area is \(Int(width)) pt in the \(representation) representation — under the \
            1,100 pt document gate, where the list pane gives way to a document and nothing stays beside \
            it to mark. Run on iPad Pro 13-inch or iPad Air 13-inch.
            """)
        XCTAssertTrue(detailPlaceholder.waitForExistence(timeout: 10), """
            TWO-PANE LOST: Browse's content area is \(Int(width)) pt [\(representation)], over the gate, but \
            the two-pane's detail placeholder never appeared.
            """)

        // Read the fixture's first document through the Subseries door, so reading history offers it.
        row(Self.subseriesTile).tap()
        let subseries = app.buttons.matching(
            NSPredicate(format: "label BEGINSWITH %@", Self.seededSubseriesLabel)).firstMatch
        XCTAssertTrue(subseries.waitForExistence(timeout: 15),
                      "no \"\(Self.seededSubseriesLabel)\" row — the fixture was not seeded")
        subseries.tap()
        let volume = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] 'Kennedy-Khrushchev'")).firstMatch
        XCTAssertTrue(volume.waitForExistence(timeout: 10), "the seeded volume's row is absent")
        volume.tap()
        let compilation = app.buttons.matching(
            NSPredicate(format: "label CONTAINS[c] 'UI Test Compilation'")).firstMatch
        // The volume's page opens on its Editors' Annotations (#1860), which on a 13-inch iPad in
        // landscape fill the pane, so its contents start below the fold, and a List row there is not
        // in the tree until it is scrolled to (R5, 2026-11-18).
        scrollDownUntil(compilation, attempts: 8)
        XCTAssertTrue(compilation.waitForExistence(timeout: 15), "the seeded compilation's row is absent")
        compilation.tap()
        let indexNow = app.buttons["Index Now"]
        if indexNow.waitForExistence(timeout: 5), indexNow.isEnabled { indexNow.tap() }
        let document = app.buttons.matching(
            NSPredicate(format: "label CONTAINS[c] 'UI Test Document One'")).firstMatch
        XCTAssertTrue(document.waitForExistence(timeout: 60), "no document rows at the seeded compilation")
        document.tap()
        XCTAssertTrue(waitUntil(20) { app.webViews.count > 0 }, "the document did not open a reader")

        let resume = row(Self.resumeRow)
        XCTAssertTrue(resume.waitForExistence(timeout: 15),
                      "no Continue reading row after reading a document [\(representation)]")
        let required = Self.doorIdentifiers.union([Self.resumeRow])
        // The document is open — but under the Subseries door, which is the door marked.
        assertMarked(Self.subseriesTile, among: required, "with the document open under Subseries", representation)

        resume.tap()
        // Depth 1 beside the list pane has no Back: the arrival, checked apart from the mark.
        XCTAssertTrue(waitUntil(10) { !backControl.exists && app.webViews.count > 0 },
                      "Continue reading did not reopen its document at the root [\(representation)]")
        assertMarked(Self.resumeRow, among: required, "after Continue reading", representation)
        attachScreenshot("#1431 Continue reading open — \(representation)")

        // A newer read, with Browse's root left where it is (#1431's review, round 1): the seeded
        // note's document, read in Research. Every load writes a reading-history entry, as a
        // cross-reference followed from this document would; the row used to follow the newest entry
        // off the document it opened, and no door was marked.
        XCTAssertTrue(navigator.select(.research).tapped, "no Research tab [\(representation)]")
        let allDocuments = app.cells.containing(
            NSPredicate(format: "label BEGINSWITH 'All Research Documents'")).firstMatch
        XCTAssertTrue(allDocuments.waitForExistence(timeout: 10), "no All Research Documents row [\(representation)]")
        allDocuments.tap()
        let note = app.staticTexts["UI Test Research Note"].firstMatch
        XCTAssertTrue(note.waitForExistence(timeout: 10),
                      "the seeded note is not in the Research list — the seeder did not run [\(representation)]")
        note.tap()
        XCTAssertTrue(app.navigationBars[Self.otherDocumentTitle].waitForExistence(timeout: 15),
                      "the note did not open \(Self.otherDocumentTitle) in Research [\(representation)]")
        XCTAssertTrue(waitUntil(20) { app.webViews.count > 0 },
                      "\(Self.otherDocumentTitle) did not open a reader in Research [\(representation)]")

        XCTAssertTrue(navigator.select(.browse).tapped, "no Browse tab on return [\(representation)]")
        // Still the resumed document, at the root: no Back beside the list, and a reader drawn.
        XCTAssertTrue(waitUntil(10) { !backControl.exists && app.webViews.count > 0 },
                      "Browse no longer shows the resumed document at the root [\(representation)]")
        assertMarked(Self.resumeRow, among: required, "after reading another document in Research",
                     representation)
        XCTAssertTrue(row(Self.resumeRow).label.contains("UI Test Document One"), """
            RESUME ROW MOVED: the Continue reading row is marked but no longer names the document it \
            opened — it reads "\(row(Self.resumeRow).label)" [\(representation)]
            """)
    }

    // MARK: - Steps and oracles

    /// Skips on an iPhone before anything launches.
    private func requirePad() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, """
            iPad only: on iPhone Browse is a stack, a door's level is pushed over the root, and no list \
            stays on screen to mark.
            """)
    }

    /// Launches on Browse in Global context, the downloaded-only filter pinned — on and with the fixture
    /// volume seeded for the resume-row test, off otherwise — and records the representation found.
    /// `notingDocument` also seeds `UITestResearchSeeder`'s note on that fixture document, so Research
    /// can open it.
    private func launch(seedingVolume: Bool = false, notingDocument: String? = nil) {
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        // Every assertion reads a screen at rest (CLAUDE.md: the iOS 27 idle-counter stall).
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        if seedingVolume { app.launchEnvironment["FRUS_UI_TEST_SEED_VOLUME"] = Self.seededVolumeId }
        if let notingDocument {
            app.launchEnvironment["FRUS_UI_TEST_SEED_NOTE"] = "1"
            app.launchEnvironment["FRUS_UI_TEST_SEED_NOTE_DOCUMENT"] = notingDocument
        }
        app.launchArguments = UITestLaunch.arguments()
            + ["-frus.filterDownloadedOnly", seedingVolume ? "YES" : "NO",
               // The document gate leaves room for the rail, so the resume-row test reads its document beside it.
               "-frus.document.researchPanel.visible", "YES"]
        app.launch()
        // Read the representation once the tab chrome is drawn, not before it.
        _ = navigator.sidebarToggleButton(timeout: 10)
        baselineSidebarExpanded = navigator.sidebarIsExpanded
    }

    /// Selects Browse and requires its two-pane wherever the gate admits one: under the gate it skips,
    /// naming the width; over it a missing two-pane FAILS.
    private func openBrowseTwoPane() throws {
        XCTAssertTrue(navigator.select(.browse, resolveTimeout: 10).tapped,
                      "no Browse tab [\(representationName)]")
        let representation = representationName
        let width = try contentWidth(representation)
        try XCTSkipIf(width < Self.twoPaneGate, """
            Browse's content area is \(Int(width)) pt in the \(representation) representation — under the \
            820 pt two-pane gate, where a door's level is pushed and no list stays beside it to mark. Run on \
            iPad Pro 13-inch or iPad Air 13-inch.
            """)
        XCTAssertTrue(detailPlaceholder.waitForExistence(timeout: 10), """
            TWO-PANE LOST: Browse's content area is \(Int(width)) pt in the \(representation) \
            representation, over the 820 pt gate, but the two-pane's detail placeholder never appeared.
            """)
        print("[#1431] representation=\(representation) window=\(app.windows.firstMatch.frame.width)pt "
              + "content=\(width)pt")
    }

    /// The width Browse's gates measure, settled — see `TabBarNavigator.settledContentAreaWidth`.
    private func contentWidth(_ representation: String,
                              file: StaticString = #filePath, line: UInt = #line) throws -> CGFloat {
        try XCTUnwrap(navigator.settledContentAreaWidth(logTag: "[#1431] [\(representation)]"),
                      "Browse's content width never settled [\(representation)]", file: file, line: line)
    }

    /// Requires the tap that opened a door to have taken: the bar names `title` and the empty-path
    /// placeholder has gone.
    private func assertArrived(at title: String, _ step: String, _ representation: String,
                               file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: 10),
                      "\(step) did not show \(title) in the detail pane [\(representation)]. Bars: \(barIdentifiers)",
                      file: file, line: line)
        XCTAssertTrue(waitUntil(5) { !detailPlaceholder.exists },
                      "\(step) left the detail placeholder drawn [\(representation)]", file: file, line: line)
    }

    /// Requires a volume whose title contains `title` to be the one in the detail pane: its heading is
    /// drawn right of `listRow`, the result row just tapped, where no result row — each of which also
    /// carries a title — can be.
    ///
    /// The edge is read from the tapped row, not the search field: tapping a result scrolls the list
    /// pane to it, and the field above can leave the lazy list's tree (measured: the Malta result's
    /// tap scrolled the field away on iPad Pro 13-inch, iOS 26.3).
    private func assertArrivedAtVolume(titled title: String, listRow: String, _ step: String,
                                       _ representation: String,
                                       file: StaticString = #filePath, line: UInt = #line) {
        let arrived = waitUntil(10) {
            let elements = snapshotElements()
            guard let listEdge = elements.first(where: { $0.identifier == listRow })?.frame.maxX else { return false }
            return elements.contains {
                $0.elementType == .staticText && $0.label.contains(title) && $0.frame.minX >= listEdge
            }
        }
        XCTAssertTrue(arrived, "\(step) did not show that volume in the detail pane [\(representation)]",
                      file: file, line: line)
        XCTAssertTrue(waitUntil(5) { !detailPlaceholder.exists },
                      "\(step) left the detail placeholder drawn [\(representation)]", file: file, line: line)
    }

    /// Requires `expected` to be the only element under the `browse.root.` prefix reporting `isSelected`
    /// (`nil`: none), once every identifier in `required` has been found — polled briefly, because the
    /// mark is drawn on the render after the tap.
    private func assertMarked(_ expected: String?, among required: Set<String>, _ moment: String,
                              _ representation: String, file: StaticString = #filePath, line: UInt = #line) {
        let want: Set<String> = expected.map { [$0] } ?? []
        var doors: [DoorState] = []
        _ = waitUntil(5) {
            doors = doorStates()
            return required.isSubset(of: Set(doors.map(\.identifier)))
                && Set(doors.filter(\.isSelected).map(\.identifier)) == want
        }
        let table = doors.map { "\($0.identifier)[type \($0.type.rawValue)]=\($0.isSelected ? "SELECTED" : "-")" }
            .joined(separator: ", ")
        print("[#1431] \(moment) [\(representation)]: \(table)")
        XCTAssertTrue(required.isSubset(of: Set(doors.map(\.identifier))), """
            \(Self.doorsMissing): \(moment), in the \(representation) representation, the sweep did not find \
            \(required.subtracting(doors.map(\.identifier)).sorted()), so no mark could be read. \
            Read: \(table.isEmpty ? "nothing" : table)
            """, file: file, line: line)
        XCTAssertTrue(Set(doors.filter(\.isSelected).map(\.identifier)) == want, """
            \(Self.unmarked): \(moment), in the \(representation) representation, expected \
            \(expected ?? "no door") alone to report isSelected under the browse.root. prefix. Read: \(table)
            """, file: file, line: line)
    }

    /// One element carrying a `browse.root.` identifier, as XCUI reports it.
    private struct DoorState {
        /// The element's accessibility identifier.
        let identifier: String
        /// The element's type — printed so a failure shows whether a cell or a button carried it.
        let type: XCUIElement.ElementType
        /// Whether the element reports the selected trait.
        let isSelected: Bool
    }

    /// Every element carrying a `browse.root.` identifier, with its selected state, from ONE snapshot.
    private func doorStates() -> [DoorState] {
        snapshotElements()
            .filter { $0.identifier.hasPrefix(Self.prefix) }
            .map { DoorState(identifier: $0.identifier, type: $0.elementType, isSelected: $0.isSelected) }
    }

    /// Every element of one snapshot of the app's tree, or none when the snapshot cannot be taken — see
    /// `ResearchSidebarSelectionTests.snapshotElements` for why a snapshot and not bound elements.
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

    /// The navigation bars' identifiers, for a failure message.
    private var barIdentifiers: [String] {
        snapshotElements().filter { $0.elementType == .navigationBar }.map(\.identifier)
    }

    /// The element carrying `identifier`.
    private func row(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    /// Which `.sidebarAdaptable` representation is up.
    private var representationName: String {
        navigator.sidebarIsExpanded ? "sidebar" : "floating tab bar"
    }

    /// The detail pane's placeholder, drawn only by the two-pane with nothing open.
    private var detailPlaceholder: XCUIElement { app.staticTexts["Choose a Subseries"].firstMatch }

    /// The detail pane's own Back row, drawn where there is a parent level beside the list pane.
    private var backControl: XCUIElement {
        app.buttons.matching(NSPredicate(format: "label == 'Back'")).firstMatch
    }

    /// Swipes up until `element` is present and hittable. SwiftUI `List` is lazy, so a row below
    /// the fold is absent from the accessibility tree, not merely invisible. The swipe is at the
    /// app's centre, which in Browse's landscape two-pane is the detail pane.
    private func scrollDownUntil(_ element: XCUIElement, attempts: Int) {
        for _ in 0..<attempts {
            if element.exists && element.isHittable { return }
            app.swipeUp(velocity: .slow)
            Thread.sleep(forTimeInterval: 0.4)
        }
    }

    /// Attaches a screenshot the reviewer keeps — the only check on the fill, which no assertion here
    /// can read.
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

// MARK: - PageNameRepresentations

/// What an iPad page-name case says when it read its page in one tab-bar representation only (#2251, L142).
///
/// `ClusterPageNameTests` and `BrowsePageNameTests` read a page in the install's representation, toggle the sidebar and
/// read it again. Where the second representation leaves Browse's content under the two-pane gate, as the sidebar did
/// in the 899-point window R11's long-used iPad Pro 13-inch under iPadOS 27.2 gave the app in Windowed Apps (619 points
/// of content), the second read cannot happen. Until L142 the case then passed with one representation read; it
/// now asserts the first representation's name and then skips, saying which was read and why the other was not.
///
/// Version history:
///   1.0 — L142 (#2251): initial implementation
enum PageNameRepresentations {

    /// The skip's text.
    /// - Parameters:
    ///   - read: The representation read, `sidebar` or `floating tab bar`.
    ///   - unread: The representation under the gate.
    ///   - width: Browse's content width there.
    ///   - gate: The two-pane gate, `BrowseTwoPaneMetrics.minimumWidth`.
    static func readOneOnly(_ read: String, unread: String, width: CGFloat, gate: CGFloat) -> String {
        "Read in the \(read) representation only: in the \(unread) representation Browse's content area is "
            + "\(Int(width)) pt, under the \(Int(gate)) pt two-pane gate. Run on iPad Pro 13-inch in landscape, "
            + "in Full Screen Apps."
    }
}

// MARK: - ClusterPageNameTests

/// A cluster's page in Browse names its cluster on the iPad, by the label Browse's list uses (row L98 of the plan of
/// record from 2026-11-25, #2158).
///
/// ## The defect
/// `ClusterDocumentsView` named its cluster only by its navigation title. On an iPad at regular width that title is
/// the one name left, since the breadcrumb is suppressed there (#238), and in the floating tab-bar representation
/// iPadOS draws no inline title at all (#1430). R9c met it on an iPad with the tab bar showing, from the semantic map's
/// *Show Cluster in Browse*, and could tell which cluster had opened only by matching its document count.
///
/// ## What it reads
/// Browse ▸ Clusters ▸ a cluster from the list, whose label the test takes from the row as VoiceOver reads it
/// (`<label>, <count> documents`), then the page's name: an element inside the page carrying
/// `ClusterDocumentsView.nameIdentifier` or reading the label, which must read the label whole. The map's card opens the same view with the same label (`BrowseClusterTarget`), so the way into the
/// page does not change what it draws. Each representation's page is kept as a screenshot, with the bars' identifiers
/// and the name's frame printed, for a reader to see whether the bar drew the title.
///
/// ## Devices
/// iPad Pro 13-inch (M5): `testTheIPadPageNamesItsClusterInBothRepresentations` reads the page in the representation
/// the install has, toggles to the other, reads it again there, and asserts once both are read, so a failure names
/// each representation that lacked the name; `tearDown` puts the install's representation back while the device is
/// still in landscape. Under the 820 pt two-pane gate it skips, naming the width. iPhone 17:
/// `testTheIPhonePageLeavesItsNameToTheBar` is the control, the page as it was, named by its bar and holding no name
/// of its own. Each test skips on the other idiom, so one device alone is not the guard.
///
/// Version history:
///   1.0 — 2026-12-04 (row L98, #2158): initial implementation
///   1.1 — L142 (#2251): where the other representation leaves Browse's content under the two-pane gate, the iPad's
///          case skips once the first representation's name is read, rather than passing
@MainActor
final class ClusterPageNameTests: XCTestCase {

    /// Resolves tab destinations across every representation.
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    private var app: XCUIApplication!

    /// The `.sidebarAdaptable` representation this launch found, restored in `tearDown`.
    private var baselineSidebarExpanded = false

    /// The orientation the test found, restored in `tearDown` after the representation.
    private var baselineOrientation: UIDeviceOrientation = .portrait

    /// `CorpusView`'s Clusters door.
    private static let clustersDoor = "browse.root.clustersTile"

    /// `ClusterDocumentsView.identifier` and `ClusterDocumentsView.nameIdentifier`, repeated because a UI-test target
    /// cannot import the app.
    private static let clusterPage = "browser.clusters.documents"
    private static let clusterName = "browser.clusters.documents.name"

    /// A cluster's row on Browse ▸ Clusters as VoiceOver reads it (`browser.clusters.row.a11y`): its terms joined by
    /// " · ", then its document count.
    private static let clusterRowLabel = #"^.+ · .+, [0-9][0-9,.]* documents$"#

    /// `BrowseTwoPaneMetrics.minimumWidth`, which this target cannot import.
    private static let twoPaneGate: CGFloat = 820

    /// Long: the cluster list waits for the bundled map, and the page for its cluster's membership scan.
    private static let patience: TimeInterval = 90

    override func setUp() async throws {
        continueAfterFailure = false
        let found = XCUIDevice.shared.orientation
        baselineOrientation = found.isValidInterfaceOrientation ? found : .portrait
        // A 13-inch iPad in landscape is two-pane in both representations; an iPhone stands upright.
        XCUIDevice.shared.orientation = UIDevice.current.userInterfaceIdiom == .pad ? .landscapeLeft : .portrait
    }

    override func tearDown() async throws {
        // Restore the install's representation while still in landscape, and wait for it to read as found before
        // rotating back (#1367's review measured the order).
        if app != nil, UIDevice.current.userInterfaceIdiom == .pad,
           navigator.sidebarIsExpanded != baselineSidebarExpanded,
           let toggle = navigator.sidebarToggleButton(timeout: 2) {
            toggle.tap()
            _ = waitUntil(5) { navigator.sidebarIsExpanded == baselineSidebarExpanded }
        }
        UITestPresentation.dismissAnyPresentation(in: app)
        XCUIDevice.shared.orientation = baselineOrientation
        app?.terminate()
        app = nil
    }

    // MARK: - Tests

    /// On an iPad the cluster's page names its cluster in both tab-bar representations, by the label Browse's list
    /// gave it.
    func testTheIPadPageNamesItsClusterInBothRepresentations() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "An iPad's case; the iPhone's is the control.")
        launch()
        try openBrowseTwoPane()
        let label = try openFirstCluster()

        // Read the page in each representation before asserting, so a failure names both.
        var unnamed: [String] = []
        var firstRead = ""
        var unread: (representation: String, width: CGFloat)?
        for pass in 0..<2 {
            let representation = representationName
            if pass == 0 {
                firstRead = representation
            } else {
                let width = try contentWidth(representation)
                guard width >= Self.twoPaneGate else {
                    print("[L98] \(representation): content \(Int(width)) pt, under the two-pane gate; not read")
                    unread = (representation, width)
                    break
                }
            }
            XCTAssertTrue(page.waitForExistence(timeout: Self.patience),
                          "The cluster's page is not on screen in the \(representation) representation")
            let named = readName(label, representation)
            keepScreenshot(named: "The cluster's page — \(representation)")
            if !named { unnamed.append(representation) }
            if pass == 0 {
                let toggle = try XCTUnwrap(navigator.sidebarToggleButton(timeout: 5), """
                    No sidebar toggle, so the other representation cannot be reached [\(representation)]
                    """)
                toggle.tap()
                XCTAssertTrue(waitUntil { navigator.sidebarIsExpanded != baselineSidebarExpanded },
                              "The toggle did not change the tab-bar representation from \(representation)")
            }
        }
        XCTAssertTrue(unnamed.isEmpty, """
            The cluster's page does not name its cluster “\(label)” in the \(unnamed.joined(separator: " or the ")) \
            representation. Bars: \(barIdentifiers)
            """)
        if let unread {
            throw XCTSkip(PageNameRepresentations.readOneOnly(firstRead, unread: unread.representation, width: unread.width,
                                                              gate: Self.twoPaneGate))
        }
    }

    /// On an iPhone the page is as it was: its bar names the cluster, and the page holds no name of its own.
    func testTheIPhonePageLeavesItsNameToTheBar() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone, "The iPhone's control.")
        launch()
        XCTAssertTrue(navigator.select(.browse, resolveTimeout: 10).tapped, "No Browse tab")
        let label = try openFirstCluster()
        XCTAssertTrue(page.waitForExistence(timeout: Self.patience), "The cluster's page is not on screen")
        XCTAssertTrue(app.navigationBars[label].waitForExistence(timeout: 10), """
            The iPhone's bar does not name the cluster “\(label)”. Bars: \(barIdentifiers)
            """)
        keepScreenshot(named: "The cluster's page — iPhone")
        XCTAssertFalse(nameElement(label).exists, """
            The iPhone's page draws a name of its own for “\(label)”, which its bar and breadcrumb already give
            """)
    }

    // MARK: - Steps and oracles

    /// Launches on Browse, the downloaded-only filter off so the root draws every door, and records the
    /// representation found.
    private func launch() {
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        // Every assertion reads a screen at rest (CLAUDE.md: the iOS 27 idle-counter stall).
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchArguments = UITestLaunch.arguments() + ["-frus.filterDownloadedOnly", "NO"]
        app.launch()
        // Read the representation once the tab chrome is drawn, not before it.
        if UIDevice.current.userInterfaceIdiom == .pad {
            _ = navigator.sidebarToggleButton(timeout: 10)
            baselineSidebarExpanded = navigator.sidebarIsExpanded
        }
    }

    /// Selects Browse and requires its two-pane: under the gate it skips, naming the width.
    private func openBrowseTwoPane() throws {
        XCTAssertTrue(navigator.select(.browse, resolveTimeout: 10).tapped, "No Browse tab [\(representationName)]")
        let representation = representationName
        let width = try contentWidth(representation)
        try XCTSkipIf(width < Self.twoPaneGate, """
            Browse's content area is \(Int(width)) pt in the \(representation) representation, under the 820 pt \
            two-pane gate. Run on iPad Pro 13-inch in landscape.
            """)
        print("[L98] representation=\(representation) window=\(app.windows.firstMatch.frame.width)pt content=\(width)pt")
    }

    /// Opens Browse ▸ Clusters and the first cluster row found, and returns the label the row gave the cluster.
    private func openFirstCluster() throws -> String {
        let door = app.descendants(matching: .any).matching(identifier: Self.clustersDoor).firstMatch
        XCTAssertTrue(door.waitForExistence(timeout: 15), "The Browse root has no Clusters door")
        scrollUntilHittable(door, attempts: 6)
        door.tap()
        let row = app.buttons.matching(NSPredicate(format: "label MATCHES %@", Self.clusterRowLabel)).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: Self.patience), "Browse ▸ Clusters lists no cluster")
        let spoken = row.label
        let comma = try XCTUnwrap(spoken.range(of: ", ", options: .backwards), "The row reads \(spoken)")
        let label = String(spoken[..<comma.lowerBound])
        print("[L98] the cluster row reads “\(spoken)”; its label is “\(label)”")
        row.tap()
        return label
    }

    /// Whether the page names its cluster by `label`, printing what was read.
    private func readName(_ label: String, _ representation: String) -> Bool {
        let name = nameElement(label)
        guard name.waitForExistence(timeout: 10) else {
            print("[L98] \(representation): no name in the page. Bars: \(barIdentifiers)")
            return false
        }
        let bar = app.navigationBars.firstMatch
        print("""
            [L98] \(representation): the page's name reads “\(name.label)”, id “\(name.identifier)”, \
            frame \(name.frame), hittable \(name.isHittable); first bar \(bar.identifier) at \(bar.frame); \
            bars \(barIdentifiers)
            """)
        return name.label == label
    }

    /// The page's name: an element inside the page carrying the name's identifier, or reading `label`, in case a
    /// container's identifier has replaced the row's own. Nothing else in the page reads a cluster's label: its rows
    /// are counts, eras, actions, volumes and documents.
    private func nameElement(_ label: String) -> XCUIElement {
        page.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier == %@ OR label == %@", Self.clusterName, label))
            .firstMatch
    }

    /// The cluster's page: its `List`, which carries the page's identifier once the cluster has loaded.
    private var page: XCUIElement { app.collectionViews[Self.clusterPage].firstMatch }

    /// The width Browse's gates measure, settled — see `TabBarNavigator.settledContentAreaWidth`.
    private func contentWidth(_ representation: String,
                              file: StaticString = #filePath, line: UInt = #line) throws -> CGFloat {
        try XCTUnwrap(navigator.settledContentAreaWidth(logTag: "[L98] [\(representation)]"),
                      "Browse's content width never settled [\(representation)]", file: file, line: line)
    }

    /// Which `.sidebarAdaptable` representation is up.
    private var representationName: String {
        navigator.sidebarIsExpanded ? "sidebar" : "floating tab bar"
    }

    /// The navigation bars' identifiers, for a failure message.
    private var barIdentifiers: [String] {
        app.navigationBars.allElementsBoundByIndex.map(\.identifier)
    }

    /// Swipes up until `element` is present and hittable. A SwiftUI `List` is lazy, so a row below the fold is absent
    /// from the accessibility tree, not merely invisible.
    private func scrollUntilHittable(_ element: XCUIElement, attempts: Int) {
        for _ in 0..<attempts {
            if element.exists && element.isHittable { return }
            app.swipeUp(velocity: .slow)
        }
    }

    /// Keeps a screenshot in the result bundle, for a reader to see whether the bar drew the title.
    private func keepScreenshot(named name: String) {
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

// MARK: - BrowsePageNameTests

/// Four more Browse pages name themselves on the iPad, each by the label its row in Browse's list uses (row L101 of the
/// plan of record from 2026-11-25, §5's *Found by L98*: the rest of #2158's question, whether other Browse levels lose
/// their titles the same way); and an editors' annotation layer's lists of volumes name theirs, the layer and the half
/// or the era (row L103, §5's *Found by L101*).
///
/// ## The defect
/// A subseries's volumes (`SubseriesView`), a custom scope's volumes opened from My Scopes (`VolumeListView`), a working
/// corpus's documents (`CorpusDocumentsView`) and an editors' annotation layer's page (`AnnotationCategoryView`) named
/// themselves only by their navigation titles. On an iPad at a regular width that title is the one name left: Browse
/// draws no breadcrumb there (#238), and with the floating tab bar iPadOS draws no inline title (#1430). It is the gap
/// `ClusterPageNameTests` found on a cluster's page (#2158), which L98 then read in these four from the code.
///
/// A layer's drills open `VolumeListView` too, under a title that names the layer and the half (*Without: People
/// tagged*) or, from a cell of the iPad's matrix, the layer and the era (*People tagged, 1955–1968*), over a caption of
/// a count and the layer's rule. So with the tab bar *Without: People tagged* read *265 of 553 volumes. A volume counts
/// when at least half its documents link a name to its List of Persons.*, which reads as the volumes that do. L101 read
/// it from the code; these two tests are where it is first seen.
///
/// ## What it reads
/// Each test opens one page from its door on the Browse root, two levels down, and takes the page's name from the row it
/// tapped there, as VoiceOver reads the row. It finds the page by something its content has always carried, so the same
/// test reads the code before the fix: the subseries's *Published* count, the scope's caption (*… in this scope, by
/// volume number.*), the corpus's coverage line (*… indexed on this device*) and the layer's reach
/// (`annotations.category.reach`). In it the page's name is an element carrying the name's identifier or reading the
/// label, which must read the label whole. Nothing else in these pages reads their names: their rows are counts,
/// captions, volumes and documents. The bars are never the oracle: in both of the iPad's representations the window's
/// bar carries the page's title as its identifier, whether it draws it or not (L98).
///
/// The layer's *Without* list is three levels down: the layer's row on the axis gives the layer's name, as VoiceOver
/// reads it, and the drill below its page opens the list, named *Without:* and the layer. An era's list is a cell of the
/// matrix, whose spoken label gives the layer and the era. Each is found by its caption, a count of volumes and the
/// layer's rule in one sentence; the layer's page under the first carries the two only in its reach, which the
/// search leaves out.
///
/// ## Devices
/// iPad Pro 13-inch (M5), turned to landscape: each test reads its page in the representation the install has, toggles
/// the tab view's sidebar, reads it again in the other, and asserts once both are read, so a failure names each
/// representation that lacked the name; `tearDown` puts the install's representation back while the iPad is still in
/// landscape. Under the 820 pt two-pane gate it skips, naming the width. iPhone 17, upright: each test is the control,
/// the page as it was, its bar naming it and the page holding no name of its own, but the era's, which skips, since an
/// iPhone's axis draws no matrix. The iPad's run is the guard, and the iPhone's, the control, passes on the code before
/// the fix too, so an iPhone run alone guards nothing.
///
/// Version history:
///   1.0 — 2026-12-04 (row L101): initial implementation
///   1.1 — 2026-12-04 (row L101): a door on the Browse root clears the sync banner before the tap, which on the
///          first iPhone run landed on the banner over My Scopes' row
///   1.2 — 2026-12-05 (row L103): an annotation layer's *Without* list and an era's list from the matrix, which skips
///          on an iPhone; a drill on the layer's page clears the banner as a door does
///   1.3 — 2026-12-05 (row L103, with the fix): the swipes stop once the element's centre, where a tap lands, is
///          above the banner, not its foot, which no swipe brought there on the iPad's first run; the banner read once
///   1.4 — L142 (#2251): where the other representation leaves Browse's content under the two-pane gate, an iPad
///          test skips once the first representation's name is read, rather than passing
@MainActor
final class BrowsePageNameTests: XCTestCase {

    /// One of the pages: how a test reaches it from the Browse root, finds it, and reads its name.
    private enum Page: String, CustomStringConvertible {
        case subseries, scope, corpus, layer, withoutList, eraList

        var description: String {
            switch self {
            case .subseries: return "the subseries's page"
            case .scope: return "the custom scope's page"
            case .corpus: return "the working corpus's page"
            case .layer: return "the annotation layer's page"
            case .withoutList: return "the annotation layer's list of the volumes without it"
            case .eraList: return "the annotation layer's list of an era's volumes"
            }
        }

        /// The door on the Browse root that opens the page's list.
        var door: String {
            switch self {
            case .subseries: return "browse.root.subseriesTile"
            case .scope: return "browse.root.scopesRow"
            case .corpus: return "browse.root.corporaRow"
            case .layer, .withoutList, .eraList: return "browse.root.annotationsTile"
            }
        }

        /// The row on the door's page that opens the page, by what VoiceOver reads of it or by its identifier.
        var row: NSPredicate {
            switch self {
            // `browser.corpus.subseries.a11y.v2`: "Subseries <name>, <count> volumes", "1 volume" at one since
            // row L103. The Subseries tile reads "Browse by subseries", and the directory's header is no button.
            case .subseries: return NSPredicate(format: "label MATCHES %@", #"^Subseries .+, [0-9]+ volumes?$"#)
            // `browser.scopes.row` as `UITestScopeSeeder` seeds it: "UI Test Scope, 2 volumes". The other seeded
            // scope's name does not begin with this one's.
            case .scope: return NSPredicate(format: "label BEGINSWITH %@", "UI Test Scope,")
            // `browser.corpora.row.a11y` as `UITestCorpusSeeder` seeds it: "UI Test Working Corpus, 4 documents".
            case .corpus: return NSPredicate(format: "label BEGINSWITH %@", "UI Test Working Corpus,")
            // The axis's first layer, People tagged; on an iPad its name in the matrix, on an iPhone its row. The
            // list of the volumes without it is a drill on its page (`drill`).
            case .layer, .withoutList: return NSPredicate(format: "identifier == %@", "annotations.layer.people")
            // People tagged's cell for 1955–1968 in the iPad's matrix, which the shipped file fills.
            case .eraList: return NSPredicate(format: "identifier == %@", "annotations.cell.people.1955-1968")
            }
        }

        /// The drill on the row's page that opens the page, by its identifier, or `nil` when the row opens it.
        var drill: String? {
            switch self {
            case .withoutList: return "annotations.drill.without"
            case .subseries, .scope, .corpus, .layer, .eraList: return nil
            }
        }

        /// Whether only an iPad reaches the page: an iPhone's axis draws no matrix, its cells being under a tap's 44 pt.
        var isPadOnly: Bool { self == .eraList }

        /// The name the row gives the page: the label Browse's list draws, which the page takes as its title.
        func name(fromRow spoken: String) -> String? {
            switch self {
            case .subseries:
                guard spoken.hasPrefix("Subseries "), let comma = spoken.range(of: ", ", options: .backwards) else {
                    return nil
                }
                return String(spoken[spoken.index(spoken.startIndex, offsetBy: 10)..<comma.lowerBound])
            case .scope, .corpus:
                guard let comma = spoken.range(of: ", ", options: .backwards) else { return nil }
                return String(spoken[..<comma.lowerBound])
            case .layer, .withoutList:
                // `AnnotationsAxis.spokenRow`: "People tagged: 288 of 553 volumes. …".
                guard let colon = spoken.range(of: ": ") else { return nil }
                let layer = String(spoken[..<colon.lowerBound])
                // `browser.annotations.drill.without.title`: "Without: %@".
                return self == .layer ? layer : "Without: " + layer
            case .eraList:
                // `AnnotationsAxis.spokenCell`: "People tagged, 1955–1968: 114 of 114 volumes", whose list is titled
                // "People tagged, 1955–1968" (`browser.annotations.era.drill.title`).
                guard let colon = spoken.range(of: ": ", options: .backwards) else { return nil }
                return String(spoken[..<colon.lowerBound])
            }
        }

        /// Something the page's content has always carried, by which the test finds the page's `List`.
        var anchor: NSPredicate {
            switch self {
            // `SubseriesStatsView`'s first pill, drawn for every subseries.
            case .subseries: return NSPredicate(format: "label == %@", "Published")
            // `browser.scopes.drill.caption`: "<count> volumes in this scope, by volume number."
            case .scope: return NSPredicate(format: "label CONTAINS %@", "in this scope, by volume number")
            // `WorkingCorpusResolver.coverageDescription`: "<n> of <count> documents indexed on this device".
            case .corpus: return NSPredicate(format: "label CONTAINS %@", "indexed on this device")
            case .layer: return NSPredicate(format: "identifier == %@", "annotations.category.reach")
            // `browser.annotations.drill.caption`: "265 of 553 volumes. A volume counts when …". The layer's page,
            // under it, carries the count and the rule as two lines of one element, its reach, which is left out
            // whatever its two lines are joined with.
            case .withoutList:
                return NSPredicate(format: "label MATCHES %@ AND identifier != %@",
                                   #"^[0-9,]+ of [0-9,]+ volumes?\. A volume counts when .+"#,
                                   "annotations.category.reach")
            // The same, after the era: "1955–1968: 114 of 114 volumes. A volume counts when …".
            case .eraList:
                return NSPredicate(format: "label MATCHES %@",
                                   #"^[^:]+: [0-9,]+ of [0-9,]+ volumes?\. A volume counts when .+"#)
            }
        }

        /// The identifier of the row that names the page on an iPad, repeated because a UI-test target cannot import
        /// the app.
        var nameIdentifier: String {
            switch self {
            case .subseries: return "browser.subseries.name"
            case .scope, .withoutList, .eraList: return "browser.volumeList.name"
            case .corpus: return "browser.corpora.documents.name"
            case .layer: return "annotations.category.name"
            }
        }

        /// What the launch seeds for the page: a scope or a corpus. The subseries and the layers are the bundle's.
        var seed: (key: String, value: String)? {
            switch self {
            case .scope: return ("FRUS_UI_TEST_SEED_SCOPE", "1")
            case .corpus: return ("FRUS_UI_TEST_SEED_CORPUS", "1")
            case .subseries, .layer, .withoutList, .eraList: return nil
            }
        }
    }

    /// Resolves tab destinations across every representation.
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    private var app: XCUIApplication!

    /// The `.sidebarAdaptable` representation this launch found, restored in `tearDown`.
    private var baselineSidebarExpanded = false

    /// The orientation the test found, restored in `tearDown` after the representation.
    private var baselineOrientation: UIDeviceOrientation = .portrait

    /// `BrowseTwoPaneMetrics.minimumWidth`, which this target cannot import.
    private static let twoPaneGate: CGFloat = 820

    /// Each page lists from the manifest, a seed or the bundled annotations file: no index, no map.
    private static let patience: TimeInterval = 30

    override func setUp() async throws {
        continueAfterFailure = false
        let found = XCUIDevice.shared.orientation
        baselineOrientation = found.isValidInterfaceOrientation ? found : .portrait
        // A 13-inch iPad in landscape is two-pane in both representations; an iPhone stands upright.
        XCUIDevice.shared.orientation = UIDevice.current.userInterfaceIdiom == .pad ? .landscapeLeft : .portrait
    }

    override func tearDown() async throws {
        // Restore the install's representation while still in landscape, and wait for it to read as found before
        // rotating back (#1367's review measured the order).
        if app != nil, UIDevice.current.userInterfaceIdiom == .pad,
           navigator.sidebarIsExpanded != baselineSidebarExpanded,
           let toggle = navigator.sidebarToggleButton(timeout: 2) {
            toggle.tap()
            _ = waitUntil(5) { navigator.sidebarIsExpanded == baselineSidebarExpanded }
        }
        UITestPresentation.dismissAnyPresentation(in: app)
        XCUIDevice.shared.orientation = baselineOrientation
        app?.terminate()
        app = nil
    }

    // MARK: - Tests

    /// A subseries's volumes, from Browse ▸ Subseries.
    func testASubseriesPageNamesItsSubseries() throws {
        try check(.subseries)
    }

    /// A custom scope's volumes, from Browse ▸ My Scopes.
    func testAScopePageNamesItsScope() throws {
        try check(.scope)
    }

    /// A working corpus's documents, from Browse ▸ Working Corpora.
    func testAWorkingCorpusPageNamesItsCorpus() throws {
        try check(.corpus)
    }

    /// An editors' annotation layer's page, from Browse ▸ Editors' Annotations.
    func testAnAnnotationLayerPageNamesItsLayer() throws {
        try check(.layer)
    }

    /// A layer's list of the volumes without it, from its page's *Volumes without it* (row L103): *Without: People
    /// tagged*, whose caption alone reads as the volumes with it.
    func testAnAnnotationLayersListNamesItsLayerAndHalf() throws {
        try check(.withoutList)
    }

    /// An era's list of a layer's volumes, from a cell of the iPad's matrix (row L103): *People tagged, 1955–1968*.
    /// An iPhone draws no matrix, and skips.
    func testAnEraCellsListNamesItsLayerAndEra() throws {
        try check(.eraList)
    }

    // MARK: - Steps and oracles

    /// Opens `page` and reads it: on an iPad, its name in the page in both representations; on an iPhone, the control.
    private func check(_ page: Page) throws {
        try XCTSkipIf(page.isPadOnly && UIDevice.current.userInterfaceIdiom != .pad,
                      "\(page) opens from the matrix, which an iPhone's axis does not draw: its cells would be under 44 pt")
        launch(page)
        let isPad = UIDevice.current.userInterfaceIdiom == .pad
        if isPad {
            try openBrowseTwoPane()
        } else {
            XCTAssertTrue(navigator.select(.browse, resolveTimeout: 10).tapped, "No Browse tab")
        }
        let label = try open(page)
        let content = list(of: page)
        guard isPad else {
            XCTAssertTrue(content.waitForExistence(timeout: Self.patience), "\(page) is not on screen")
            XCTAssertTrue(app.navigationBars[label].waitForExistence(timeout: 10), """
                The iPhone's bar does not name \(page), “\(label)”. Bars: \(barIdentifiers)
                """)
            keepScreenshot(named: "\(page) — iPhone")
            XCTAssertFalse(nameElement(of: page, label, in: content).exists, """
                The iPhone draws a name of its own on \(page) for “\(label)”, which its bar and breadcrumb already give
                """)
            return
        }

        // Read the page in each representation before asserting, so a failure names both.
        var unnamed: [String] = []
        var firstRead = ""
        var unread: (representation: String, width: CGFloat)?
        for pass in 0..<2 {
            let representation = representationName
            if pass == 0 {
                firstRead = representation
            } else {
                let width = try contentWidth(representation)
                guard width >= Self.twoPaneGate else {
                    print("[L101] \(representation): content \(Int(width)) pt, under the two-pane gate; not read")
                    unread = (representation, width)
                    break
                }
            }
            XCTAssertTrue(content.waitForExistence(timeout: Self.patience),
                          "\(page) is not on screen in the \(representation) representation")
            let named = readName(of: page, label, in: content, representation)
            keepScreenshot(named: "\(page) — \(representation)")
            if !named { unnamed.append(representation) }
            if pass == 0 {
                let toggle = try XCTUnwrap(navigator.sidebarToggleButton(timeout: 5), """
                    No sidebar toggle, so the other representation cannot be reached [\(representation)]
                    """)
                toggle.tap()
                XCTAssertTrue(waitUntil { navigator.sidebarIsExpanded != baselineSidebarExpanded },
                              "The toggle did not change the tab-bar representation from \(representation)")
            }
        }
        XCTAssertTrue(unnamed.isEmpty, """
            \(page) does not name itself “\(label)” in the \(unnamed.joined(separator: " or the ")) \
            representation. Bars: \(barIdentifiers)
            """)
        if let unread {
            throw XCTSkip(PageNameRepresentations.readOneOnly(firstRead, unread: unread.representation, width: unread.width,
                                                              gate: Self.twoPaneGate))
        }
    }

    /// Launches on Browse with the page's seed, the downloaded-only filter off so the root draws every door, and records
    /// the representation found.
    private func launch(_ page: Page) {
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        // Every assertion reads a screen at rest (CLAUDE.md: the iOS 27 idle-counter stall).
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        if let seed = page.seed { app.launchEnvironment[seed.key] = seed.value }
        app.launchArguments = UITestLaunch.arguments() + ["-frus.filterDownloadedOnly", "NO"]
        app.launch()
        // Read the representation once the tab chrome is drawn, not before it.
        if UIDevice.current.userInterfaceIdiom == .pad {
            _ = navigator.sidebarToggleButton(timeout: 10)
            baselineSidebarExpanded = navigator.sidebarIsExpanded
        }
    }

    /// Selects Browse and requires its two-pane: under the gate it skips, naming the width.
    private func openBrowseTwoPane() throws {
        XCTAssertTrue(navigator.select(.browse, resolveTimeout: 10).tapped, "No Browse tab [\(representationName)]")
        let representation = representationName
        let width = try contentWidth(representation)
        try XCTSkipIf(width < Self.twoPaneGate, """
            Browse's content area is \(Int(width)) pt in the \(representation) representation, under the 820 pt \
            two-pane gate. Run on iPad Pro 13-inch in landscape.
            """)
        print("[L101] representation=\(representation) window=\(app.windows.firstMatch.frame.width)pt content=\(width)pt")
    }

    /// Opens the page's door on the Browse root, then its row, and returns the name the row gave the page.
    private func open(_ page: Page) throws -> String {
        let door = app.descendants(matching: .any).matching(identifier: page.door).firstMatch
        XCTAssertTrue(door.waitForExistence(timeout: 15), "The Browse root has no door \(page.door)")
        scrollRootUntilHittable(door)
        XCTAssertTrue(door.isHittable, "The Browse root's door \(page.door) cannot be reached")
        door.tap()
        let row = app.buttons.matching(page.row).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: Self.patience), "The door \(page.door) lists no row for \(page)")
        let spoken = row.label
        let label = try XCTUnwrap(page.name(fromRow: spoken), "The row for \(page) reads “\(spoken)”")
        print("[L101] \(page.rawValue): the row reads “\(spoken)”; its name is “\(label)”")
        row.tap()
        if let identifier = page.drill {
            // The drills close the layer's page, below the fold on an iPhone and across the sync banner's top edge on
            // the iPad (row L103). The swipe is the app's, at the window's middle, which is the page on an iPhone and
            // on the iPad in either representation: a query for the page's list by its reach would die once the reach
            // scrolled away (L83's trap).
            let reach = app.descendants(matching: .any).matching(identifier: "annotations.category.reach").firstMatch
            XCTAssertTrue(reach.waitForExistence(timeout: Self.patience), "The row for \(page) opened no layer's page")
            let drill = app.buttons.matching(identifier: identifier).firstMatch
            scroll(app, untilClear: drill)
            XCTAssertTrue(drill.exists && drill.isHittable, "The layer's page has no drill \(identifier) to tap")
            print("[L103] \(page.rawValue): the drill reads “\(drill.label)”")
            drill.tap()
        }
        return label
    }

    /// Whether the page names itself by `label`, printing what was read.
    private func readName(of page: Page, _ label: String, in content: XCUIElement, _ representation: String) -> Bool {
        let name = nameElement(of: page, label, in: content)
        guard name.waitForExistence(timeout: 10) else {
            print("[L101] \(page.rawValue), \(representation): no name in the page. Bars: \(barIdentifiers)")
            return false
        }
        print("""
            [L101] \(page.rawValue), \(representation): the page's name reads “\(name.label)”, id “\(name.identifier)”, \
            frame \(name.frame), hittable \(name.isHittable); the page at \(content.frame); bars \(barIdentifiers)
            """)
        return name.label == label
    }

    /// The page's name: an element inside the page carrying the name's identifier, or reading `label`, in case a
    /// container's identifier has replaced the row's own.
    private func nameElement(of page: Page, _ label: String, in content: XCUIElement) -> XCUIElement {
        content.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier == %@ OR label == %@", page.nameIdentifier, label))
            .firstMatch
    }

    /// The page's `List`: the collection view holding the page's anchor. The list pane beside it on an iPad, and the
    /// tab sidebar, hold no such element.
    private func list(of page: Page) -> XCUIElement {
        app.collectionViews.containing(page.anchor).firstMatch
    }

    /// The width Browse's gates measure, settled — see `TabBarNavigator.settledContentAreaWidth`.
    private func contentWidth(_ representation: String,
                              file: StaticString = #filePath, line: UInt = #line) throws -> CGFloat {
        try XCTUnwrap(navigator.settledContentAreaWidth(logTag: "[L101] [\(representation)]"),
                      "Browse's content width never settled [\(representation)]", file: file, line: line)
    }

    /// Which `.sidebarAdaptable` representation is up.
    private var representationName: String {
        navigator.sidebarIsExpanded ? "sidebar" : "floating tab bar"
    }

    /// The navigation bars' identifiers, for a failure message.
    private var barIdentifiers: [String] {
        app.navigationBars.allElementsBoundByIndex.map(\.identifier)
    }

    /// Swipes the Browse root's own list until `element` is hittable and clear of the shell's sync banner: on an iPad
    /// the root is the list pane, which a swipe at the window's middle would miss. A SwiftUI `List` is lazy, so a row
    /// below the fold is absent from the accessibility tree, not merely invisible. The banner rides the bottom safe
    /// area over the root's last rows, and a row under it reads as hittable while a tap on it lands on the banner: on
    /// the first iPhone run My Scopes' row sat under it and the tap opened nothing (`BrowseWithinScopeTests` guards
    /// the same way).
    private func scrollRootUntilHittable(_ element: XCUIElement) {
        scroll(app.collectionViews.containing(.textField, identifier: "browse.root.searchField").firstMatch,
               untilClear: element)
    }

    /// Swipes `list` until `element` is hittable and the point a tap lands on, its frame's centre, is above the
    /// shell's sync banner (`scrollRootUntilHittable`), for the root's doors and for the drills at the foot of a
    /// layer's page (row L103). The banner spans the window's foot, so a centre above its top edge is clear of it.
    /// The centre, not the row's foot: in L103's first iPad run the drill *Volumes without it* kept its foot below
    /// the banner's top, 958.5 points down, through eight swipes at the window's middle, about 150 seconds, and
    /// the tap at its centre then opened its list. The banner rides the bottom safe area and does not move, so its
    /// frame is read once, and the log prints where the element stood when the swipes stopped.
    private func scroll(_ list: XCUIElement, untilClear element: XCUIElement) {
        let banner = app.descendants(matching: .any).matching(identifier: "tabShell.syncBanner").firstMatch
        let bannerTop: CGFloat? = banner.exists ? banner.frame.minY : nil
        let bannerLine = bannerTop.map { "the banner from \($0)" } ?? "no banner"
        var swipes = 0
        while true {
            if element.exists && element.isHittable {
                let frame = element.frame
                if frame.midY < bannerTop ?? .infinity {
                    print("[L103] clear after \(swipes) swipes: the element at \(frame), \(bannerLine)")
                    return
                }
            }
            guard swipes < 8 else {
                print("[L103] not clear after \(swipes) swipes, \(bannerLine)")
                return
            }
            list.swipeUp(velocity: .slow)
            Thread.sleep(forTimeInterval: 0.4)
            swipes += 1
        }
    }

    /// Keeps a screenshot in the result bundle, for a reader to see whether the bar drew the title.
    private func keepScreenshot(named name: String) {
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
