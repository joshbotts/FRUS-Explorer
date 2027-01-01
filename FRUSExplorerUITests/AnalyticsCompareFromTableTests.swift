// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import XCTest

// MARK: - AnalyticsCompareFromTableTests

/// A Corpus Analytics comparison begun from the table is a chart with a live Values control (#1583).
///
/// ## What the defect was
/// Chart one term, switch to the table, add a second term. Two or more terms are always drawn as
/// a chart, but the chart/table control's stored value was still Table, and every gate read that
/// value: the comparison was drawn in raw counts, the Values control (Raw count / % of documents)
/// was disabled while it read "% of documents", and the chart/table control was disabled with its
/// table segment selected. No control on the screen could turn the comparison into shares.
///
/// ## What this observes
/// The two controls, since they are what was locked. With two terms committed from the table:
/// the Display control's **Chart** segment is the selected one, and the two **Values** choices
/// (Raw count, % of documents) are enabled. On an iPhone they are listed in the **Options** menu;
/// on an iPad they are a control in the toolbar. No index is needed: the controls answer for a
/// comparison whether or not either term matches.
///
/// ## Devices
/// One shared view. It never skips: a control it cannot find is a failure that prints the buttons
/// on screen. Measured on iPhone 17 (iOS 27.0) at the commit that fixed it: 1 test, 1 passed; and
/// on the code before the fix, 1 failed, on both observations. On an iPad simulator (iPad Pro
/// 11-inch and iPad mini, iOS 27.0) every step ran with no failed assertion, and the run was then
/// killed with the simulator at teardown, as `AnalyticsKeyboardTests` is on `v2` (#1620).
///
/// Version history:
///   1.0 — 2026-10-09: #1583 — initial implementation
///   1.1 — R14: animations are off, as the runbook asks of a suite that reads a screen at rest: under iOS 27.0 one run
///          waited 60 s nine times and ran out of its ten minutes
@MainActor
final class AnalyticsCompareFromTableTests: XCTestCase {

    var app: XCUIApplication!

    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        // Nothing here is read in motion, and with animations on, iOS 27 can leave XCTest waiting 60 s before every step
        // (the runbook: "it is not the app").
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchArguments = UITestLaunch.arguments()
        app.launch()
    }

    override func tearDown() async throws {
        // Corpus Analytics is a window scene on iPad, and iPadOS restores it at the next launch
        // unless it is closed (#1279).
        UITestPresentation.dismissAnyPresentation(in: app)
        app?.terminate()
        app = nil
    }

    /// The term field, resolved fresh each time: its placeholder changes when a term commits.
    private var termField: XCUIElement { app.textFields["analytics.termField"].firstMatch }

    /// The labels of the buttons on screen, for a failure to print.
    private var buttonsOnScreen: [String] {
        app.buttons.allElementsBoundByIndex.prefix(40).map(\.label).filter { !$0.isEmpty }
    }

    /// Types `term` into the term field and commits it, then waits for its chip.
    private func commit(_ term: String) {
        let field = termField
        XCTAssertTrue(field.waitForExistence(timeout: 10), "the term field is not on screen")
        field.tap()
        field.typeText("\(term)\n")
        XCTAssertTrue(app.staticTexts[term].waitForExistence(timeout: 10), "\(term) did not commit")
    }

    func testComparisonStartedFromTheTableIsAChartWithLiveValues() throws {
        try AnalysisToolsMenu.open("Corpus Analytics", in: app, through: navigator)
        commit("Berlin")

        // One term: switch to the table.
        let table = app.segmentedControls.buttons["Table"].firstMatch
        XCTAssertTrue(table.waitForExistence(timeout: 5),
                      "the Display control has no Table segment. Buttons on screen: \(buttonsOnScreen)")
        table.tap()
        XCTAssertTrue(table.isSelected, "precondition: the table is the selected display")

        // A second term, from the table.
        commit("Vienna")

        // The comparison is a chart, and the Display control says so.
        let chart = app.segmentedControls.buttons["Chart"].firstMatch
        XCTAssertTrue(chart.waitForExistence(timeout: 5))
        let chartIsSelected = chart.isSelected

        // Values is live. Its two choices are in the toolbar on a regular width; on a compact one
        // they are listed in the Options menu, under Measure's two.
        var share = app.segmentedControls.buttons["% of documents"].firstMatch
        var raw = app.segmentedControls.buttons["Raw count"].firstMatch
        var openedMenu = false
        if !share.exists {
            let options = app.buttons["Options"].firstMatch
            XCTAssertTrue(options.waitForExistence(timeout: 5),
                          "neither a Values control nor an Options menu is on screen. Buttons: \(buttonsOnScreen)")
            options.tap()
            openedMenu = true
            share = app.buttons["% of documents"].firstMatch
            raw = app.buttons["Raw count"].firstMatch
            XCTAssertTrue(share.waitForExistence(timeout: 5) && raw.exists,
                          "the Options menu lists no Values choices. Buttons: \(buttonsOnScreen)")
        }
        let valuesAreLive = share.isEnabled && raw.isEnabled
        // Close the menu before asserting, so a failure leaves the screen as teardown expects it.
        if openedMenu { app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.92)).tap() }

        // Both read before either is asserted, so a run on the unfixed code reports both.
        continueAfterFailure = true
        XCTAssertTrue(chartIsSelected, """
            #1583: two terms are on screen and the Display control still has Table selected. A \
            comparison is drawn as a chart, and every control reads the display it is drawn in.
            """)
        XCTAssertTrue(valuesAreLive, """
            #1583: the Values choices are disabled over a comparison, so nothing on the screen can \
            turn it between raw counts and % of documents.
            """)
    }
}

// MARK: - ArchivalFlowsFilesTests

/// Archival Analytics' *Flows* between the State Department's central files, as a reader comes to it (row L188, the owner's
/// answer 947): the choice under *References*, a file found by its number and by another name of its country, the diagram, and
/// a file's card, which opens the file's page in Browse.
///
/// ## What only a run of the app shows
/// That the menu's second entry is there and takes; that the search field finds a file, and choosing it draws its diagram; that
/// a block opens the card under it; and that *Show Volumes in Browse* closes the analytics over Browse and stands on the
/// Archives axis's page for that file, with the list of classes behind it. For the third entry, that one list has both kinds,
/// a file leads to collections and a collection to files, and each block's card offers what the app has on its own kind. What
/// each says is the unit suites' to check.
///
/// ## Devices
/// One shared view, in a sheet on an iPhone and in a window of its own on an iPad. It never skips, and it needs no volume: the
/// figures ship with the app.
///
/// Version history:
///   1.0 — 2026-12-29 (row L188): initial implementation
///   1.1 — 2026-12-30 (row L208, the owner's answers 1011 and 1012): what runs between collections and central files; and *Mode* is
///          tapped again where a tap was lost
///   1.2 — 2026-12-31 (row L214, the owner's answer 1104): the list for a second focus opens whole, not on the first's search
///   1.3 — 2026-12-31 (row L215, the owner's answer 1122): a number with two meanings is two files, so 893.00's page opens at once, and a
///          test of its own has a file that asks which period
@MainActor
final class ArchivalFlowsFilesTests: XCTestCase {

    var app: XCUIApplication!

    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchArguments = UITestLaunch.arguments()
        app.launch()
    }

    override func tearDown() async throws {
        // The list of files closes with Cancel, which the helper doesn't press. Left open over an iPad's analytics window it keeps
        // that window from closing, and the next launch opens on the window, with no tab bar to leave it by.
        if app.state == .runningForeground, app.navigationBars.buttons["Cancel"].firstMatch.exists {
            app.navigationBars.buttons["Cancel"].firstMatch.tap()
            try await Task.sleep(for: .milliseconds(750))
        }
        UITestPresentation.dismissAnyPresentation(in: app)
        app?.terminate()
        app = nil
    }

    /// The labels of the buttons on screen, for a failure to print.
    private var buttonsOnScreen: [String] {
        app.buttons.allElementsBoundByIndex.prefix(60).map(\.label).filter { !$0.isEmpty }
    }

    /// A picture of a step, kept when the test fails.
    private func picture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .deleteOnSuccess
        add(shot)
    }

    /// Opens Archival Analytics on *Flows*, between central files.
    private func openFilesLayer() throws {
        try openLayer("Between central files", showing: "The pairs of central files with the most references")
    }

    /// Opens Archival Analytics on *Flows*, and chooses an entry of *References*.
    ///
    /// - Parameters:
    ///   - name: The entry.
    ///   - title: What the whole series' list is then called.
    private func openLayer(_ name: String, showing title: String) throws {
        try AnalysisToolsMenu.open("Archival Analytics", in: app, through: navigator)
        // A menu on an iPhone, which reads "Mode, Collections", and segments on an iPad.
        let menu = app.navigationBars.buttons["Mode, Collections"].firstMatch
        let segment = app.segmentedControls.buttons["Flows"].firstMatch
        let deadline = Date(timeIntervalSinceNow: 20)
        while !menu.exists, !segment.exists, Date() < deadline { Thread.sleep(forTimeInterval: 0.5) }
        if segment.exists {
            // An iPad's window has its segments before it has settled, and a tap then can be lost.
            for _ in 0..<3 where !segment.isSelected {
                segment.tap()
                Thread.sleep(forTimeInterval: 1)
            }
        } else {
            // The button is there while its sheet is still coming up, and a tap then can be lost too.
            let flows = app.buttons["Flows"].firstMatch
            for _ in 0..<3 where !flows.exists {
                menu.tap()
                _ = flows.waitForExistence(timeout: 5)
            }
            XCTAssertTrue(flows.exists, "the Mode menu offers no Flows: \(buttonsOnScreen)")
            flows.tap()
        }
        let layer = app.buttons["archival.flows.layer"].firstMatch
        XCTAssertTrue(layer.waitForExistence(timeout: 20), "Flows has no References menu: \(buttonsOnScreen)")
        layer.tap()
        picture("the menu")
        let entry = app.buttons[name].firstMatch
        XCTAssertTrue(entry.waitForExistence(timeout: 5), "References doesn't offer \(name): \(buttonsOnScreen)")
        for other in ["Between collections", "Between central files", "Between collections and central files", "To unprinted material"] {
            XCTAssertTrue(app.buttons[other].firstMatch.exists, "References has no \(other): \(buttonsOnScreen)")
        }
        entry.tap()
        XCTAssertTrue(app.staticTexts[title].waitForExistence(timeout: 20), "\(title) never appeared: \(buttonsOnScreen)")
    }

    /// Opens the list a focus is chosen from, which opens whole whatever was searched for last (row L214), and types `query`.
    private func search(_ query: String) {
        let focus = app.buttons["archival.flows.focus"].firstMatch
        for _ in 0..<6 where !focus.isHittable { app.swipeDown(velocity: .fast) }
        focus.tap()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 10), "the list has no search field: \(buttonsOnScreen)")
        field.tap()
        XCTAssertFalse(field.buttons["Clear text"].firstMatch.exists, "the list opened on the last search")
        field.typeText(query)
    }

    /// Scrolls the page until `element` stands clear of its foot, by drags from its margin, which no button takes.
    private func scroll(to element: XCUIElement) {
        let window = app.windows.firstMatch
        for _ in 0..<12 where !(element.exists && element.frame.maxY < window.frame.maxY - 60 && element.frame.height > 0) {
            let from = window.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.75))
            from.press(forDuration: 0.05, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.02, dy: 0.45)))
        }
    }

    func testACentralFileFromTheMenuToItsPageInBrowse() throws {
        try openFilesLayer()
        picture("the whole series")

        // By its number, which is first though others begin with it.
        search("893.51")
        let file = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "893.51, China — Financial conditions")).firstMatch
        XCTAssertTrue(file.waitForExistence(timeout: 20), "893.51 isn't found by its number: \(buttonsOnScreen)")
        picture("a number found")
        file.tap()
        XCTAssertTrue(app.staticTexts["Where these documents point"].waitForExistence(timeout: 20),
                      "choosing a file drew no diagram: \(buttonsOnScreen)")
        picture("the diagram")

        // Its heaviest: 46 references to 893.00, whose card names both files and what the app has on the other. The number has another
        // meaning from 1950, so its name has its years (row L215, the owner's answer 1122).
        let block = app.buttons["893.00, China — Political affairs (1910–1949)"].firstMatch
        XCTAssertTrue(block.waitForExistence(timeout: 5), "the diagram has no block for 893.00: \(buttonsOnScreen)")
        scroll(to: block)
        block.tap()
        XCTAssertTrue(app.staticTexts["893.51 → 893.00"].waitForExistence(timeout: 10), "a block opened no card: \(buttonsOnScreen)")
        let browse = app.buttons["Show Volumes in Browse"].firstMatch
        scroll(to: browse)
        XCTAssertTrue(browse.waitForExistence(timeout: 10), "the card offers no page in Browse: \(buttonsOnScreen)")
        XCTAssertTrue(app.buttons["Show Archival Neighbors"].firstMatch.exists)
        picture("the card")
        browse.tap()
        // The number is used in two of the Department's filing periods, and this file in one, so its page opens at once.
        let page = app.navigationBars["893.00 — China — Political affairs"].firstMatch
        XCTAssertTrue(page.waitForExistence(timeout: 20), "Browse isn't on the file's page: \(buttonsOnScreen)")
        // An iPad's tabs stand where the bar would draw its title, so the page begins with its name there.
        let name = app.staticTexts["browser.volumeList.name"].firstMatch
        XCTAssertEqual(name.waitForExistence(timeout: 3) ? name.label : nil,
                       UIDevice.current.userInterfaceIdiom == .pad ? "893.00 — China — Political affairs" : nil)
        picture("the page in Browse")
        // Back is the Archives axis on its classes, where the page belongs. An iPad has it over the page, and has the bar of the
        // window the reader came from in its tree too.
        let back = app.buttons["Back"].firstMatch
        (back.exists ? back : page.buttons.firstMatch).tap()
        XCTAssertTrue(app.navigationBars["Archives"].firstMatch.waitForExistence(timeout: 10), "Back left the axis: \(buttonsOnScreen)")
    }

    /// A number that means the same in two filing periods is one file with a page in each, so the button asks which. Until row L215 the
    /// test above asked it of 893.00.
    func testAFileOfTwoFilingPeriodsAsksWhich() throws {
        try openFilesLayer()
        search("795.00")
        let korea = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "795.00, Korea — Political affairs")).firstMatch
        XCTAssertTrue(korea.waitForExistence(timeout: 20), "795.00 isn't found by its number: \(buttonsOnScreen)")
        korea.tap()
        let block = app.buttons["396.1-GE, International conferences at Geneva"].firstMatch
        XCTAssertTrue(block.waitForExistence(timeout: 20), "the diagram has no block for 396.1-GE: \(buttonsOnScreen)")
        scroll(to: block)
        block.tap()
        let browse = app.buttons["Show Volumes in Browse"].firstMatch
        XCTAssertTrue(browse.waitForExistence(timeout: 10), "the card offers no page in Browse: \(buttonsOnScreen)")
        scroll(to: browse)
        browse.tap()
        let period = app.buttons["Decimal file · 1950–1959"].firstMatch
        XCTAssertTrue(period.waitForExistence(timeout: 5), "396.1-GE has two periods and the button asked of none: \(buttonsOnScreen)")
        XCTAssertTrue(app.buttons["Decimal file · 1960–1963"].firstMatch.exists)
        picture("which filing period")
        period.tap()
        XCTAssertTrue(app.navigationBars["396.1-GE — International conferences at Geneva"].firstMatch.waitForExistence(timeout: 20),
                      "Browse isn't on the file's page: \(buttonsOnScreen)")
    }

    /// At the largest text size the diagram is a list, a row's card opens under the row, and nothing is wider than the screen:
    /// a button in the card that kept its width pushed the page's own words off both sides.
    func testAtTheLargestTextSizeThePageKeepsToTheScreen() throws {
        app.terminate()
        app.launchArguments = UITestLaunch.arguments(contentSizeCategory: "UICTContentSizeCategoryAccessibilityXXXL")
        app.launch()
        try openFilesLayer()
        search("893.51")
        let file = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "893.51, China — Financial conditions")).firstMatch
        XCTAssertTrue(file.waitForExistence(timeout: 20), "893.51 isn't found by its number: \(buttonsOnScreen)")
        file.tap()

        let row = app.buttons["893.00, China — Political affairs (1910–1949)"].firstMatch
        scroll(to: row)
        XCTAssertTrue(row.waitForExistence(timeout: 10), "the list has no row for 893.00: \(buttonsOnScreen)")
        row.tap()
        let card = app.staticTexts["893.51 → 893.00"].firstMatch, browse = app.buttons["Show Volumes in Browse"].firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 10), "the row opened no card: \(buttonsOnScreen)")
        XCTAssertGreaterThanOrEqual(card.frame.minY, row.frame.maxY - 1, "the card isn't under its row")
        scroll(to: browse)
        picture("the card at the largest text size")
        let screen = app.windows.firstMatch.frame
        for (name, element) in [("the card's title", card), ("its button", browse), ("the row", row)] where element.exists {
            XCTAssertTrue(element.frame.minX >= screen.minX && element.frame.maxX <= screen.maxX,
                          "\(name) runs from \(element.frame.minX) to \(element.frame.maxX), and the screen from \(screen.minX) to \(screen.maxX)")
        }
    }

    /// Between the two kinds (row L208): one list has collections and files. A file's diagram leads to collections, whose card
    /// opens the collection, and a collection's leads to files, whose card opens the file's page in Browse.
    func testACollectionAndAFileAreChosenFromOneList() throws {
        try openLayer("Between collections and central files", showing: "The pairs with the most references")
        picture("the whole series between the two")

        search("laos")
        let file = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "751J.00, Laos")).firstMatch
        XCTAssertTrue(file.waitForExistence(timeout: 20), "751J.00 isn't found by Laos: \(buttonsOnScreen)")
        picture("a file in the one list")
        file.tap()
        XCTAssertTrue(app.staticTexts["Where these documents point"].waitForExistence(timeout: 20), "a file drew no diagram: \(buttonsOnScreen)")
        app.segmentedControls.buttons["Incoming"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Collections have 94 references to this file."].waitForExistence(timeout: 20),
                      "Incoming didn't turn the diagram: \(app.staticTexts.allElementsBoundByIndex.prefix(20).map(\.label))")
        let library = app.buttons["National Security Files, Kennedy Library"].firstMatch   // who holds it is heard since row L214
        scroll(to: library)
        library.tap()
        XCTAssertTrue(app.staticTexts["National Security Files → 751J.00"].waitForExistence(timeout: 10), "a collection opened no card: \(buttonsOnScreen)")
        XCTAssertTrue(app.buttons["Open Collection"].firstMatch.exists && !app.buttons["Show Volumes in Browse"].firstMatch.exists)
        picture("a file's diagram and a collection's card")

        search("johnson national security")
        let collection = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "National Security File, Johnson Library")).firstMatch
        XCTAssertTrue(collection.waitForExistence(timeout: 20), "the same list has no collection by its holder: \(buttonsOnScreen)")
        picture("a collection in the one list")
        collection.tap()
        XCTAssertTrue(app.staticTexts["Central files have 461 references to this collection."].waitForExistence(timeout: 20),
                      "a collection drew no diagram: \(app.staticTexts.allElementsBoundByIndex.prefix(20).map(\.label))")
        let war = app.buttons["POL 27 VIET S, Vietnam, South — MILITARY OPERATIONS"].firstMatch
        scroll(to: war)
        war.tap()
        XCTAssertTrue(app.staticTexts["POL 27 VIET S → National Security File"].waitForExistence(timeout: 10), "a file opened no card: \(buttonsOnScreen)")
        let browse = app.buttons["Show Volumes in Browse"].firstMatch
        XCTAssertTrue(browse.waitForExistence(timeout: 10) && !app.buttons["Open Collection"].firstMatch.exists)
        picture("a collection's diagram and a file's card")
    }

    func testAFileIsFoundByAnotherNameOfItsCountry() throws {
        try openFilesLayer()
        // The manuals print Union of Soviet Socialist Republics, and list Russia under the same number. The file has its years in the
        // same bracket, since 861.00 is another file from 1950 (row L215).
        search("russia")
        let file = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ AND label CONTAINS %@", "861.00",
                                                    "(1910–1949; also Russia)")).firstMatch
        XCTAssertTrue(file.waitForExistence(timeout: 20), "861.00 isn't found by Russia: \(buttonsOnScreen)")
        picture("a country found by another name")
    }
}

// MARK: - ChartStopsTests

/// What VoiceOver is given along a chart over years (row L188, #2401): a stop for each decade, with what the chart shows for
/// it, on *About the Series*' three pages of such charts.
///
/// Over plain numbers Swift Charts' own stops read "1,940 to 1,950", hold every line of the chart at once, and leave out the
/// words the app gives its marks. XCUITest reads the tree that VoiceOver does, and only while the app runs does that tree
/// exist, so this is where the app's stops are seen to replace them. Their words are `ChartStopTests`' and
/// `ChartStopWordsTests`'.
///
/// The charts draw data that ships with the app, so the suite needs no volume and never skips. Run it on the iPhone 17 and on
/// the iPad Pro 13-inch.
///
/// Version history:
///   1.0 — 2026-12-29 (row L188): initial implementation
@MainActor
final class ChartStopsTests: XCTestCase {

    var app: XCUIApplication!

    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchArguments = UITestLaunch.arguments()
        app.launch()
    }

    override func tearDown() async throws {
        UITestPresentation.dismissAnyPresentation(in: app)
        app?.terminate()
        app = nil
    }

    /// Where the stops of one chart stand, by what they all say, such as "source notes".
    private var frames: [String: [CGRect]] = [:]

    /// Every stop on the page, by name, with all that is said there: the page has several charts, and each has a "1950s".
    private func stops(onPage title: String) throws -> [String: [String]] {
        XCTAssertTrue(app.staticTexts[title].firstMatch.waitForExistence(timeout: 15), "\(title) never opened")
        var found: [String: [String]] = [:]
        frames = [:]
        for _ in 0..<7 {
            // The pages before and after this one are in the tree too, beside the screen.
            let screen = app.frame
            func read(_ element: any XCUIElementSnapshot) {
                if element.elementType == .other, !element.label.isEmpty, let value = element.value as? String, !value.isEmpty,
                   element.frame.minX >= screen.minX, element.frame.maxX <= screen.maxX, found[element.label]?.contains(value) != true {
                    found[element.label, default: []].append(value)
                    for said in ["source notes", "volumes to date"] where value.hasSuffix(said) { frames[said, default: []].append(element.frame) }
                }
                element.children.forEach(read)
            }
            read(try app.snapshot())
            app.swipeUp(velocity: .slow)
        }
        return found
    }

    /// Holds one page to its stops: a decade by name, with `words` said there, and no year with a comma in it.
    private func expect(_ words: [String], at decade: String, onPage title: String) throws {
        let stops = try stops(onPage: title)
        let grouped = stops.keys.filter { $0.range(of: "[0-9],[0-9]{3}", options: .regularExpression) != nil }
        XCTAssertTrue(grouped.isEmpty, "\(title) has a year with a comma: \(grouped)")
        for word in words {
            XCTAssertTrue(stops[decade]?.contains { $0.contains(word) } == true,
                          "\(title) doesn't say \(word) at \(decade): \(stops.map { "\($0.key): \($0.value)" }.sorted())")
        }
    }

    /// Holds a chart's stops to its plot: each begins where the one before it ends, and the last ends short of the numbers at
    /// the chart's right. Laid over the whole chart, the last ones stood over other decades' bars.
    private func expectStopsOverThePlot(_ said: String) throws {
        let along = try XCTUnwrap(frames[said]).sorted { $0.minX < $1.minX }
        XCTAssertGreaterThan(along.count, 8, "\(said): \(along)")
        for (one, next) in zip(along, along.dropFirst()) {
            XCTAssertEqual(one.maxX, next.minX, accuracy: 2, "\(said): a stop ends at \(one.maxX), and the next begins at \(next.minX)")
        }
        XCTAssertLessThan(try XCTUnwrap(along.last).maxX, app.frame.maxX - 40, "\(said): the last stop is over the chart's numbers")
    }

    /// Goes back a page at a time until `title` is the one shown.
    private func turnBack(to title: String) {
        for _ in 0..<4 {
            app.buttons["Back"].firstMatch.tap()
            if app.staticTexts[title].firstMatch.waitForExistence(timeout: 2), app.staticTexts[title].firstMatch.isHittable { return }
        }
    }

    func testEachDecadeIsAStopAndNoYearHasAComma() throws {
        try AnalysisToolsMenu.open("Archival Analytics", in: app, through: navigator)
        let about = app.buttons["About Archival Sourcing"].firstMatch
        XCTAssertTrue(about.waitForExistence(timeout: 20), "Archival Analytics has no button for the series' page")
        about.tap()
        try expect(["Central Decimal File", "source notes"], at: "1950s", onPage: "Archival Sourcing")
        try expectStopsOverThePlot("source notes")
        turnBack(to: "Geographic Emphasis")
        try expect(["Europe"], at: "1950s", onPage: "Geographic Emphasis")
        turnBack(to: "Production & Timeliness")
        try expect(["volumes, lag", "volumes to date"], at: "1990s", onPage: "Production & Timeliness")
        try expectStopsOverThePlot("volumes to date")
    }
}
