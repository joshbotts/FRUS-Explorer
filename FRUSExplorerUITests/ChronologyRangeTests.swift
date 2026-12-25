// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import XCTest

// MARK: - ChronologyRangeFixture

/// What this file's suites stand on: the browse fixture's volume, whose six documents are dated from 1 January to
/// 1 March 1962 (`UITestVolumeSeeder`), and, for the first two, Chronology opened on its first three months by the seam
/// that names a range (`UITestBrowseSeams.chronologyRange`), since the screen's date pickers are set a month at a time
/// through their calendars and the manifest's latest year is 64 years on. `ChronologyFirstRangeTests` arms no seam, so
/// the screen opens as it does for a reader (#2047, L71).
///
/// Version history:
///   1.0 — #2012 (L56): initial implementation
///   1.1 — #2047 (L71): `launch(zone:contentSizeCategory:opensOnTheRange:)` can leave the seam unarmed
@MainActor
enum ChronologyRangeFixture {

    /// The fixture volume, as `CompilationDocumentsTests` and `AuxWindowCloseTests` seed it.
    static let seededVolumeId = "frus1961-63v06"
    /// The first day of the range Chronology opens on.
    static let firstDay = "1962-01-01"
    /// The last day of it.
    static let lastDay = "1962-03-31"
    /// Long, because a wait that is met returns at once and this Mac is not always quiet.
    static let patience: TimeInterval = 30

    /// Launches the app on Browse with the fixture seeded and, unless told not to, Chronology armed to open on the range.
    ///
    /// - Parameters:
    ///   - zone: The zone the app runs in (`TZ`), whatever the Mac's; `nil` leaves the Mac's.
    ///   - contentSizeCategory: A `UICTContentSizeCategory…` name to force, or `nil`.
    ///   - opensOnTheRange: Whether the seam opens Chronology on the fixture's three months; `false` leaves it unarmed.
    /// - Returns: The launched app.
    static func launch(zone: String?, contentSizeCategory: String? = nil,
                       opensOnTheRange: Bool = true) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_VOLUME"] = seededVolumeId
        if opensOnTheRange {
            app.launchEnvironment["FRUS_UI_TEST_CHRONOLOGY_RANGE"] = "\(firstDay)/\(lastDay)"
        }
        if let zone { app.launchEnvironment["TZ"] = zone }
        app.launchArguments = UITestLaunch.arguments(contentSizeCategory: contentSizeCategory)
        app.launch()
        closeTheIndexingGuideIfItOpens(in: app)
        return app
    }

    /// Closes the while-indexing guide when it opens: a queue of volumes indexing opens it over the screen, which a
    /// fresh install's first launch is (measured on a simulator made for this row, iPhone 17, iOS 27.0: it came up over
    /// Browse as Analysis Tools opened, and the menu went with it). It pages with Next and closes with Start exploring.
    /// It opens within moments of the launch or not at all, so the wait for it is short.
    static func closeTheIndexingGuideIfItOpens(in app: XCUIApplication) {
        let next = app.buttons["Next"].firstMatch
        guard next.waitForExistence(timeout: 8) else { return }
        let start = app.buttons["Start exploring"].firstMatch
        var pages = 0
        while !start.exists, next.exists, pages < 40 {
            next.tap()
            pages += 1
        }
        if start.waitForExistence(timeout: 5) { start.tap() }
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: start)
        _ = XCTWaiter.wait(for: [gone], timeout: patience)
    }

    /// Opens Chronology from Browse's Analysis Tools and waits for the range to load: a sheet on an iPhone, a window on
    /// an iPad.
    ///
    /// The mark is the range bar's *Search in this range*, which the screen draws once a load holds a document dated
    /// inside the range, and which is in the tree at every text size. The list's rows are not: at the largest sizes the
    /// first is below the screen, where the list draws no cell.
    ///
    /// - Parameters:
    ///   - app: The app under test.
    ///   - navigator: The suite's navigator.
    static func openChronology(in app: XCUIApplication, through navigator: TabBarNavigator,
                               file: StaticString = #filePath, line: UInt = #line) throws {
        try AnalysisToolsMenu.open("Chronology", in: app, through: navigator, file: file, line: line)
        let loaded = app.buttons["Search in this range"].firstMatch
        XCTAssertTrue(loaded.waitForExistence(timeout: patience), """
            Chronology loaded no document dated from \(firstDay) to \(lastDay), where the fixture has six. Buttons on \
            screen: \(buttonLabels(in: app))
            """, file: file, line: line)
    }

    /// The labels of the first buttons on screen, for a failure's message.
    static func buttonLabels(in app: XCUIApplication) -> String {
        app.buttons.allElementsBoundByIndex.prefix(40).map(\.label).filter { !$0.isEmpty }.joined(separator: " | ")
    }
}

// MARK: - SearchDateChip

/// Search's *Narrowed by* chip for a range of days, as a UI test finds it: by its accessibility label, "Remove the Jan 1,
/// 1962 – Mar 31, 1962 filter". `ChronologyRangeHandOffTests` and `FilterDateRangeHandOffTests` read it.
///
/// The chip names its days in words since row L170 (the owner's answer 849), and a range of one day once. Before that it
/// printed them as they are stored, "1962-01-01 to 1962-03-31".
///
/// Version history:
///   1.0 — row L170 (2026-12-23): initial implementation
@MainActor
enum SearchDateChip {

    /// The chip for the days from `first` to `last`, each a `yyyy-MM-dd` day, and not the same one.
    static func naming(_ first: String, to last: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons["Remove the \(inWords(first)) – \(inWords(last)) filter"]
    }

    /// The date chip on screen, whatever days it names.
    static func shown(in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label MATCHES %@", "^Remove the [A-Z][a-z]+ [0-9]{1,2}, [0-9]{4}.* filter$"))
            .firstMatch
    }

    /// A `yyyy-MM-dd` day as the chip writes it ("Jan 5, 1962"), or the string itself when it names no day.
    static func inWords(_ day: String) -> String {
        let stored = DateFormatter()
        stored.locale = Locale(identifier: "en_US_POSIX")
        stored.dateFormat = "yyyy-MM-dd"
        let written = DateFormatter()
        written.locale = Locale(identifier: "en_US")
        written.setLocalizedDateFormatFromTemplate("MMM d, yyyy")
        return stored.date(from: day).map(written.string(from:)) ?? day
    }
}

// MARK: - ChronologyRangeHandOffTests (#2012, L56)

/// Chronology's *Search in this range* hands Search the two days the screen shows: the range it loaded, in any zone.
///
/// ## The two defects
/// - **A day early east of UTC (#2012).** The hand-off wrote its two days through a formatter in UTC, over the local
///   midnights the screen's calendar gave it, so wherever the device's zone is east of UTC it handed Search the day
///   before each end. Read from the code and an emulation when the issue was filed; this suite runs the app in Tokyo's
///   zone to see it.
/// - **The pickers, not the screen.** Both hand-offs read the two date pickers, which a reader can move without pressing
///   Show; after that they named a range the screen was not showing. This suite moves From's day and runs the hand-off
///   in New York's zone, west of UTC, where the first defect cannot show.
///
/// Both read the *Narrowed by* chip Search draws for the hand-off's filter, whose accessibility label names the two days
/// it was handed (`SearchView.narrowedByRow`; `SearchDateChip` finds it).
///
/// ## What is on screen after a hand-off (L148)
/// On an iPad each hand-off brings the main window to the front, and iPadOS refuses the close that follows (#1368 asks
/// for the main window first, then closes), so Chronology's window stays alive behind the main window until the app
/// quits, as Done's does. Measured in L148 on the iPad Pro 13-inch (M5) under iOS 27.2: closing first does close it,
/// but shows the Home Screen for about a quarter second before the main window, and the owner kept the crossfade. The
/// element tree keeps the window behind, so `testSearchInThisRangeBringsTheMainWindowToTheFront` and
/// `testWordCloudForThisRangeBringsTheMainWindowToTheFront` read what can be tapped, as `AuxWindowCloseTests` does:
/// the hand-off's mark can be, and Chronology's *Search in this range* cannot. On an iPhone the hand-off closes the
/// sheet.
///
/// ## Devices
/// iPhone 17, `OS=27.0`, and iPad Pro 13-inch (M5), `OS=27.2`; nothing skips. On an iPhone Chronology is a sheet over
/// Browse, and on an iPad a window, which the hand-off leaves behind the main window it brings forward (#1368). On the
/// iPad run each test alone on a fresh boot with the app uninstalled first: left installed, a run's third launch opened
/// on Chronology's window under this teardown and the one before it alike, where a reader's quit and relaunch, after a
/// reboot or an install over the app, opened on the main window (L148). The runbook's entry has the measurements.
///
/// Version history:
///   1.0 — #2012 (L56): initial implementation
///   1.1 — L148: after each hand-off the main window is on screen and Chronology is not
///   1.2 — L148: the teardown closes Chronology only for a test that stopped before its hand-off
///   1.3 — row L170 (2026-12-23, the owner's answer 849): the chip names its days in words
///   1.4 — R14: the word cloud's title is given as long as the app may wait for its word analyzer, which a simulator just
///          booted needs
@MainActor
final class ChronologyRangeHandOffTests: XCTestCase {

    private var app: XCUIApplication!
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }
    /// Whether the test tapped its hand-off, after which an iPad keeps Chronology's window behind the main window with
    /// its Done in the element tree.
    private var handedOff = false

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    /// Closes Chronology for a test that stopped before its hand-off, and quits.
    ///
    /// `UITestPresentation.dismissAnyPresentation(in:)` taps a navigation bar's Done that is in the element tree, and
    /// after a hand-off on an iPad that Done is Chronology's, in the window behind the main one: XCTest finds no
    /// point for it on screen ("Computed hit point {-1, -1}") and taps all the same. So the dismissal runs only
    /// before a hand-off, when Chronology may be on screen, and the teardown asks nothing of the screen, where a
    /// failed query would replace the test's own failure (the helper's doc).
    override func tearDown() async throws {
        if !handedOff { UITestPresentation.dismissAnyPresentation(in: app) }
        app?.terminate()
        app = nil
    }

    // MARK: Tests

    /// In Tokyo's zone, nine hours east of UTC, *Search in this range* hands Search the range's own two days.
    func testSearchInThisRangeHandsSearchTheDaysTheScreenShows() throws {
        app = ChronologyRangeFixture.launch(zone: "Asia/Tokyo")
        try ChronologyRangeFixture.openChronology(in: app, through: navigator)
        searchInThisRange()
        assertSearchIsNarrowed(from: ChronologyRangeFixture.firstDay, to: ChronologyRangeFixture.lastDay, """
            In Tokyo's zone Chronology showed \(ChronologyRangeFixture.firstDay) to \(ChronologyRangeFixture.lastDay), \
            and Search in this range handed Search other days (#2012: a UTC formatter over a local midnight writes the \
            day before, east of UTC)
            """)
    }

    /// After From is moved to the 5th without Show, *Search in this range* still hands the range the screen shows.
    func testSearchInThisRangeNamesTheLoadedRangeAfterThePickersMove() throws {
        app = ChronologyRangeFixture.launch(zone: "America/New_York")
        try ChronologyRangeFixture.openChronology(in: app, through: navigator)
        pickTheFifthInFrom()
        searchInThisRange()
        assertSearchIsNarrowed(from: ChronologyRangeFixture.firstDay, to: ChronologyRangeFixture.lastDay, """
            From was moved to the 5th and Show was not pressed, so Chronology still showed \
            \(ChronologyRangeFixture.firstDay) to \(ChronologyRangeFixture.lastDay); Search in this range handed Search \
            the pickers' days instead
            """)
    }

    /// *Search in this range* brings the main window to the front on Search, and Chronology goes from the screen: on an
    /// iPad behind the main window, and on an iPhone with its sheet.
    func testSearchInThisRangeBringsTheMainWindowToTheFront() throws {
        app = ChronologyRangeFixture.launch(zone: nil)
        try ChronologyRangeFixture.openChronology(in: app, through: navigator)
        searchInThisRange()
        let chip = SearchDateChip.naming(ChronologyRangeFixture.firstDay, to: ChronologyRangeFixture.lastDay, in: app)
        assertOnScreen(chip, "Search's chip for the range", after: "Search in this range")
        assertChronologyIsOffScreen(after: "Search in this range")
    }

    /// *Word Cloud for this range*, in the toolbar's This Range menu, brings the main window to the front with the
    /// range's cloud, and Chronology goes from the screen.
    func testWordCloudForThisRangeBringsTheMainWindowToTheFront() throws {
        app = ChronologyRangeFixture.launch(zone: nil)
        try ChronologyRangeFixture.openChronology(in: app, through: navigator)
        try wordCloudForThisRange()
        let title = app.staticTexts["wordcloud.header.title"].firstMatch
        // The cloud first asks whether the word analyzer works. On a simulator just booted that can take the app's whole
        // wait for each of three requests, 30 seconds a request (`NaturalLanguageReadiness.assetWaitBudget`).
        _ = title.waitForExistence(timeout: 120)
        assertOnScreen(title, "the word cloud's title", after: "Word Cloud for this range")
        assertChronologyIsOffScreen(after: "Word Cloud for this range")
    }

    // MARK: Steps

    /// Taps *Search in this range*, in the range bar's summary row.
    private func searchInThisRange(file: StaticString = #filePath, line: UInt = #line) {
        let button = app.buttons["Search in this range"].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: ChronologyRangeFixture.patience), """
            Chronology shows no Search in this range. Buttons on screen: \(ChronologyRangeFixture.buttonLabels(in: app))
            """, file: file, line: line)
        button.tap()
        handedOff = true
    }

    /// Opens the toolbar's This Range menu, in the bar or in its overflow menu, which UIKit labels More, and taps *Word
    /// Cloud for this range* (`ChronologyRangeSaveTests.tapSave` reaches the menu the same way).
    private func wordCloudForThisRange(file: StaticString = #filePath, line: UInt = #line) throws {
        let inBar = app.buttons["This Range"].firstMatch
        if inBar.waitForExistence(timeout: 10), inBar.isHittable {
            inBar.tap()
        } else {
            let overflow = ["More", "Show More", "More Actions"].lazy
                .map { self.app.navigationBars.buttons[$0].firstMatch }
                .first { $0.exists }
            try XCTUnwrap(overflow, """
                Chronology's toolbar shows no This Range and no overflow control. Buttons on screen: \
                \(ChronologyRangeFixture.buttonLabels(in: app))
                """, file: file, line: line).tap()
            let inOverflow = app.buttons["This Range"].firstMatch
            XCTAssertTrue(inOverflow.waitForExistence(timeout: 10), "The toolbar's overflow holds no This Range",
                          file: file, line: line)
            inOverflow.tap()
        }
        let item = app.buttons["Word Cloud for this range"].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: ChronologyRangeFixture.patience), """
            The This Range menu holds no Word Cloud for this range. Buttons on screen: \
            \(ChronologyRangeFixture.buttonLabels(in: app))
            """, file: file, line: line)
        item.tap()
        handedOff = true
    }

    /// Requires `element` on screen after `handOff`: it can be tapped. Being in the tree is not enough, since on an
    /// iPad the tree keeps the elements of a window behind the one in front (`AuxWindowCloseTests` measured it).
    private func assertOnScreen(_ element: XCUIElement, _ name: String, after handOff: String,
                                file: StaticString = #filePath, line: UInt = #line) {
        let onScreen = Self.waitUntil { element.exists && element.isHittable }
        let state = element.exists ? "is in the tree but cannot be tapped" : "is not in the tree"
        XCTAssertTrue(onScreen, """
            After \(handOff), \(name) \(state): the main window did not come forward. Buttons on screen: \
            \(ChronologyRangeFixture.buttonLabels(in: app))
            """, file: file, line: line)
    }

    /// Requires Chronology off the screen after `handOff`: its *Search in this range* cannot be tapped. On an iPad the
    /// window stays in the tree behind the main window, and on an iPhone its sheet leaves the tree.
    private func assertChronologyIsOffScreen(after handOff: String,
                                             file: StaticString = #filePath, line: UInt = #line) {
        let bar = app.buttons["Search in this range"].firstMatch
        XCTAssertTrue(Self.waitUntil { !(bar.exists && bar.isHittable) }, """
            After \(handOff), Chronology is still on screen: its Search in this range can be tapped
            """, file: file, line: line)
    }

    /// Polls `condition` every quarter second for up to `ChronologyRangeFixture.patience` seconds.
    private static func waitUntil(_ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(ChronologyRangeFixture.patience)
        repeat {
            if condition() { return true }
            Thread.sleep(forTimeInterval: 0.25)
        } while Date() < deadline
        return false
    }

    /// Requires Search's *Narrowed by* row to show the hand-off's chip for `first` to `last`, naming the chip it shows
    /// instead in the failure.
    private func assertSearchIsNarrowed(from first: String, to last: String, _ message: String,
                                        file: StaticString = #filePath, line: UInt = #line) {
        let expected = SearchDateChip.naming(first, to: last, in: app)
        if expected.waitForExistence(timeout: ChronologyRangeFixture.patience) { return }
        let shown = SearchDateChip.shown(in: app)
        let reads = shown.exists ? "Search's date chip reads \"\(shown.label)\"" : "Search shows no date chip"
        XCTFail("\(message). \(reads). Buttons on screen: \(ChronologyRangeFixture.buttonLabels(in: app))",
                file: file, line: line)
    }

    /// Opens From's calendar, taps the 5th of the month it opens on, and closes it with a tap where the picker is, as
    /// `FilterDateRangeHandOffTests` picks a day (L57 measured the route on an iPhone 17 under iOS 27.0). The point is
    /// fixed before the calendar opens, since the calendar is a date picker too and takes the first place among them.
    private func pickTheFifthInFrom(file: StaticString = #filePath, line: UInt = #line) {
        let compact = app.datePickers.allElementsBoundByIndex
            .filter { $0.exists && !$0.frame.isEmpty && $0.frame.height < 80 }
            .sorted { ($0.frame.minY, $0.frame.minX) < ($1.frame.minY, $1.frame.minX) }
        guard let from = compact.first else {
            XCTFail("Chronology's range bar has no date picker", file: file, line: line)
            return
        }
        let frame = from.frame
        let window = app.frame
        let control = app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: frame.midX - window.minX, dy: frame.midY - window.minY))
        control.tap()
        let month = app.buttons["DatePicker.NextMonth"].firstMatch
        XCTAssertTrue(month.waitForExistence(timeout: ChronologyRangeFixture.patience), "From's calendar did not open",
                      file: file, line: line)
        // A day's button reads "Friday, January 5": the 5th of the month the picker opened on, January 1962.
        let fifth = app.buttons.matching(NSPredicate(format: "label ENDSWITH %@", " 5")).allElementsBoundByIndex
            .first { $0.isHittable && $0.label.contains("January") }
        guard let fifth else {
            XCTFail("From's calendar has no January 5 to tap", file: file, line: line)
            return
        }
        fifth.tap()
        control.tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: month)
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: ChronologyRangeFixture.patience), .completed,
                       "From's calendar did not close", file: file, line: line)
    }
}

// MARK: - ChronologyRangeSaveTests (L56)

/// Chronology's **Save as Working Corpus…** asks what it holds, saves the range the screen shows, says what it did, and
/// writes the record Browse ▸ Working Corpora lists (decisions 184 and 185, L56).
///
/// ## What it reads
/// The question's message (the corpus's description, the coverage line every corpus shows, and the save's count of each
/// kind), the toast the save shows after it, matched and never read since it goes by itself, and the corpus's row in
/// Browse ▸ Working Corpora, a button named for the range and the count of documents the question said. The counts are read from the screen and checked against each other rather than pinned,
/// since a simulator may hold real volumes of 1962 beside the fixture; on a simulator that holds the fixture alone they
/// are six, all dated inside the range.
///
/// ## The bar's fit
/// The save is an item of the toolbar's This Range menu, with the two hand-offs. Measured on an iPhone 17 under iOS 27.0
/// at the default text size, a sixth item of its own moved Done and About Chronology into the bar's overflow menu, so the
/// save's test requires Done in the bar, where a reader looks for it. Another test opens the screen at the largest
/// accessibility size, where the bar folds even its five items into the overflow, keeps a screenshot, and reaches the
/// save where the bar puts the menu.
///
/// ## Devices
/// iPhone 17 and iPad Pro 13-inch (M5), `OS=27.0`; nothing skips. The runbook's entry has the measurements.
///
/// Version history:
///   1.0 — L56: initial implementation
@MainActor
final class ChronologyRangeSaveTests: XCTestCase {

    private var app: XCUIApplication!
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    /// The toolbar's menu of the range's actions.
    private static let rangeMenuLabel = "This Range"
    /// The save's item in that menu.
    private static let saveLabel = "Save as Working Corpus…"
    /// The question's title (`workingCorpus.capture.confirm.title`).
    private static let questionTitle = "Save as Working Corpus?"
    /// The toast's words before the corpus's name (`workingCorpus.capture.saved %@`).
    private static let savedPrefix = "Saved as the working corpus “"

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    override func tearDown() async throws {
        UITestPresentation.dismissAnyPresentation(in: app)
        app?.terminate()
        app = nil
    }

    // MARK: Tests

    /// The question says what the save holds, Save writes it, the toast names it, and Working Corpora lists it with its
    /// documents.
    func testTheRangeTheScreenShowsIsSavedAsAWorkingCorpus() throws {
        app = ChronologyRangeFixture.launch(zone: nil)
        try ChronologyRangeFixture.openChronology(in: app, through: navigator)
        XCTAssertTrue(app.navigationBars.buttons["Done"].firstMatch.isHittable, """
            Chronology's Done is not in its bar at the default text size, where the toolbar folded it into its overflow \
            menu. Buttons on screen: \(ChronologyRangeFixture.buttonLabels(in: app))
            """)
        try tapSave()

        let question = app.alerts[Self.questionTitle]
        XCTAssertTrue(question.waitForExistence(timeout: ChronologyRangeFixture.patience), """
            Save as Working Corpus… asked nothing. Buttons on screen: \(ChronologyRangeFixture.buttonLabels(in: app))
            """)
        let message = question.staticTexts.allElementsBoundByIndex.map(\.label).joined(separator: "\n")
        XCTAssertTrue(message.contains("Chronology, Jan 1"), "The question names no range: \(message)")
        XCTAssertTrue(message.contains("31, 1962: every document whose dates overlap the range."),
                      "The question does not say what the save takes: \(message)")
        let coverage = try XCTUnwrap(Self.coverage(in: message), "The question has no coverage line: \(message)")
        XCTAssertEqual(coverage.indexed, coverage.total, "Chronology reads indexed documents alone: \(message)")
        XCTAssertGreaterThanOrEqual(coverage.total, 6, "The range holds the fixture's six documents: \(message)")
        XCTAssertEqual(Self.kindsCounted(in: message), coverage.total,
                       "The save's kinds do not add up to what it holds: \(message)")
        question.buttons["Save"].tap()

        // The toast names the corpus for its range. It goes by itself after 2.6 s, so it is matched, never read: on an
        // iPad it had gone by the time its label was asked for.
        let named = "Chronology, Jan 1"
        let toast = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", Self.savedPrefix + named))
            .firstMatch
        XCTAssertTrue(toast.waitForExistence(timeout: ChronologyRangeFixture.patience), """
            The save said nothing after it, or named the corpus for another range. Texts on screen: \(texts())
            """)
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: toast)
        _ = XCTWaiter.wait(for: [gone], timeout: ChronologyRangeFixture.patience)

        closeChronology()
        openWorkingCorpora()
        // A row of Browse's Working Corpora is a button named for the corpus and its count of documents.
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@ AND label ENDSWITH %@",
                                                   named, ", \(coverage.total) documents")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: ChronologyRangeFixture.patience), """
            Working Corpora lists no corpus named for the range with \(coverage.total) documents. Buttons on screen: \
            \(ChronologyRangeFixture.buttonLabels(in: app))
            """)
    }

    /// At the largest accessibility text size the save is reached where the toolbar puts it, and asks its question.
    func testTheSaveIsReachableAtTheLargestTextSize() throws {
        app = ChronologyRangeFixture.launch(zone: nil,
                                            contentSizeCategory: "UICTContentSizeCategoryAccessibilityXXXL")
        try ChronologyRangeFixture.openChronology(in: app, through: navigator)
        keepScreenshot(named: "Chronology at AX5")
        try tapSave()
        XCTAssertTrue(app.alerts[Self.questionTitle].waitForExistence(timeout: ChronologyRangeFixture.patience), """
            At the largest text size Save as Working Corpus… asked nothing. Buttons on screen: \
            \(ChronologyRangeFixture.buttonLabels(in: app))
            """)
        keepScreenshot(named: "The question at AX5")
        app.alerts[Self.questionTitle].buttons["Cancel"].tap()
    }

    // MARK: Steps

    /// Opens the toolbar's This Range menu, in the bar or in its overflow menu, whose control UIKit labels More, and taps
    /// the save in it.
    private func tapSave(file: StaticString = #filePath, line: UInt = #line) throws {
        let inBar = app.buttons[Self.rangeMenuLabel].firstMatch
        if inBar.waitForExistence(timeout: 10), inBar.isHittable {
            inBar.tap()
        } else {
            let overflow = ["More", "Show More", "More Actions"].lazy
                .map { self.app.navigationBars.buttons[$0].firstMatch }
                .first { $0.exists }
            let more = try XCTUnwrap(overflow, """
                The toolbar shows no \(Self.rangeMenuLabel) and no overflow control. Buttons on screen: \
                \(ChronologyRangeFixture.buttonLabels(in: app))
                """, file: file, line: line)
            keepScreenshot(named: "The toolbar, folded")
            more.tap()
            let inOverflow = app.buttons[Self.rangeMenuLabel].firstMatch
            XCTAssertTrue(inOverflow.waitForExistence(timeout: 10), """
                The toolbar's overflow holds no \(Self.rangeMenuLabel). Buttons on screen: \
                \(ChronologyRangeFixture.buttonLabels(in: app))
                """, file: file, line: line)
            inOverflow.tap()
        }
        let item = app.buttons[Self.saveLabel].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 10), """
            \(Self.rangeMenuLabel) holds no \(Self.saveLabel). Buttons on screen: \
            \(ChronologyRangeFixture.buttonLabels(in: app))
            """, file: file, line: line)
        keepScreenshot(named: "The range's menu")
        item.tap()
    }

    /// Closes Chronology with its Done: the sheet on an iPhone, the window on an iPad, which brings the main window
    /// forward (#1368).
    private func closeChronology(file: StaticString = #filePath, line: UInt = #line) {
        let done = app.navigationBars.buttons["Done"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: ChronologyRangeFixture.patience), "Chronology has no Done",
                      file: file, line: line)
        done.tap()
    }

    /// Opens Browse ▸ Working Corpora, the list Browse's root names *Your sets*.
    private func openWorkingCorpora(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(navigator.select(.browse, resolveTimeout: 15, file: file, line: line).tapped,
                      "Could not open the Browse tab", file: file, line: line)
        let corpora = app.buttons["browse.root.corporaRow"].firstMatch
        XCTAssertTrue(corpora.waitForExistence(timeout: ChronologyRangeFixture.patience), """
            Browse's root has no Working Corpora row. Buttons on screen: \(ChronologyRangeFixture.buttonLabels(in: app))
            """, file: file, line: line)
        corpora.tap()
    }

    /// The question's coverage line, "6 of 6 documents indexed on this device", as its two counts.
    private static func coverage(in message: String) -> (indexed: Int, total: Int)? {
        guard let match = message.firstMatch(of: /([\d,]+) of ([\d,]+) documents? indexed on this device/),
              let indexed = Int(match.1.replacing(",", with: "")),
              let total = Int(match.2.replacing(",", with: "")) else { return nil }
        return (indexed, total)
    }

    /// The sum of the counts in the question's sentence of kinds, "6 are dated inside the range, …".
    private static func kindsCounted(in message: String) -> Int? {
        guard let sentence = message.split(separator: "\n").first(where: {
            $0.contains("inside the range") || $0.contains("beyond the range") || $0.contains("more than a year")
        }) else { return nil }
        return sentence.matches(of: /([\d,]+) (?:is|are|extends?|spans?)\b/)
            .compactMap { Int($0.1.replacing(",", with: "")) }
            .reduce(0, +)
    }

    /// The labels of the first texts on screen, for a failure's message.
    private func texts() -> String {
        app.staticTexts.allElementsBoundByIndex.prefix(40).map(\.label).filter { !$0.isEmpty }.joined(separator: " | ")
    }

    /// Keeps a screenshot of the screen in the result bundle.
    private func keepScreenshot(named name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}

// MARK: - ChronologyFirstRangeTests (#2047, L71)

/// Chronology opened from Browse's Analysis Tools, with no range handed to it, opens on the corpus's latest year and loads
/// nothing until Show: as a sheet on an iPhone, and as a window on an iPad that opens windows (#2047, L71).
///
/// ## The defect
/// Analysis Tools opens the iPad's window with a value that names no day, `ChronologyParameters()`, since a value keys
/// the window, and the screen took any value as a hand-off's range: it set neither day and loaded its placeholder year,
/// 1 January to 31 December 1969, at once. The iPhone's sheet is given no value, opens on the manifest's latest year and
/// waits for Show. Read from the code when the issue was filed (L56, whose suites above open the screen on a range of
/// their own); this suite arms no seam, so the screen opens as it does for a reader.
///
/// ## What it reads
/// The two date pickers' days, as they draw them (*Dec 31, 1992*), and what the screen shows once it has settled: its
/// prompt, *Choose a Date Range*, before a load, and after one *No Documents* or the range bar's *Search in this range*.
/// The latest year is a year back from the manifest's last day, so To must show the last day of a year and From the same
/// day a year before. The year itself is not pinned: the manifest gives it (1992 when this was written, from its
/// `1989-92` volumes), and the live listing can move it.
///
/// ## Devices
/// iPhone 17, `OS=27.0`, and iPad Pro 13-inch (M5), `OS=27.2`. The iPhone's sheet opened this way before the fix too, so
/// the iPad is the guard. Nothing skips. The runbook's entry has the measurements.
///
/// ## A window left open at a quit
/// It is not read here. Under iOS 27.2 the next launch showed the main window alone, with *2 Hidden Windows* at its foot,
/// and Chronology's window comes back only when the reader brings it from there. The value it carries then is the one it
/// was opened with, which `AnalyticsWindowValueTests.emptyChronologyRequestHandsNoRange` reads through a round trip.
///
/// Version history:
///   1.0 — #2047 (L71): initial implementation
@MainActor
final class ChronologyFirstRangeTests: XCTestCase {

    private var app: XCUIApplication!
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    /// The screen's prompt before a load (`chronology.prompt.title`).
    private static let promptTitle = "Choose a Date Range"
    /// What the screen shows after a load that found no document (`chronology.empty.title`).
    private static let emptyTitle = "No Documents"
    /// The range bar's link, drawn after a load that found a document dated inside the range.
    private static let loadedMark = "Search in this range"
    /// How long the screen is given to start a load once its prompt shows: the code before the fix started one at once.
    private static let settle: TimeInterval = 8

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    override func tearDown() async throws {
        UITestPresentation.dismissAnyPresentation(in: app)
        app?.terminate()
        app = nil
    }

    // MARK: Tests

    /// Analysis Tools opens Chronology on the corpus's latest year, and the screen waits for Show.
    func testAnalysisToolsOpensChronologyOnTheLatestYearAndWaitsForShow() throws {
        app = ChronologyRangeFixture.launch(zone: nil, opensOnTheRange: false)
        try AnalysisToolsMenu.open("Chronology", in: app, through: navigator)
        let screen = try read()
        print("[ChronologyFirstRangeTests] Analysis Tools opened Chronology on \(screen)")
        assertItWaitsOnTheLatestYear(screen, opened: "Analysis Tools opened Chronology")
    }

    // MARK: Reading the screen

    /// What Chronology shows once it has settled: its two days, and whether it waits for Show or has loaded.
    private struct Screen: CustomStringConvertible {
        /// From's day, `yyyy-MM-dd`, or `nil` when it draws none that reads as a date.
        let from: String?
        /// To's day, `yyyy-MM-dd`, or `nil`.
        let to: String?
        /// Whether the prompt that waits for Show is on screen.
        let waitsForShow: Bool
        /// The mark of a load on screen, *No Documents* or *Search in this range*, or `nil` when neither is.
        let loadMark: String?

        var description: String {
            let days = "\(from ?? "no day") to \(to ?? "no day")"
            if let loadMark { return "\(days), loaded (\(loadMark))" }
            return waitsForShow ? "\(days), waiting for Show" : "\(days), neither loaded nor waiting for Show"
        }
    }

    /// Waits for Chronology's two date pickers and for the screen to settle, and reads it.
    ///
    /// The screen can draw its prompt before its `.task` runs, so a prompt is not yet a screen that waits: once it shows,
    /// the screen is given `settle` seconds to start a load.
    ///
    /// - Returns: What the screen shows.
    private func read(file: StaticString = #filePath, line: UInt = #line) throws -> Screen {
        XCTAssertTrue(waitUntil(timeout: ChronologyRangeFixture.patience) { self.rangePickers().count >= 2 }, """
            Chronology shows no From and To date pickers. Texts on screen: \(texts()). Buttons on screen: \
            \(ChronologyRangeFixture.buttonLabels(in: app))
            """, file: file, line: line)
        let prompt = staticText(beginningWith: Self.promptTitle)
        _ = waitUntil(timeout: ChronologyRangeFixture.patience) { prompt.exists || self.loadMark() != nil }
        if prompt.exists {
            _ = waitUntil(timeout: Self.settle) { self.loadMark() != nil }
        }
        let pickers = rangePickers()
        return Screen(from: pickers.first.flatMap { Self.shownDay(of: $0) },
                      to: pickers.dropFirst().first.flatMap { Self.shownDay(of: $0) },
                      waitsForShow: prompt.exists,
                      loadMark: loadMark())
    }

    /// Requires the screen to wait for Show over the corpus's latest year: To the last day of a year, From the same day a
    /// year before.
    private func assertItWaitsOnTheLatestYear(_ screen: Screen, opened: String,
                                              file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertNil(screen.loadMark, """
            \(opened) on \(screen): it loaded before Show was pressed, where the iPhone's sheet waits for Show (#2047: \
            the window's value names no day, and the screen took it as a hand-off's range and loaded its placeholder \
            year, 1969)
            """, file: file, line: line)
        XCTAssertTrue(screen.waitsForShow, "\(opened) on \(screen): its prompt, \(Self.promptTitle), is not on screen",
                      file: file, line: line)
        guard let from = screen.from, let to = screen.to else {
            XCTFail("\(opened) on \(screen): a date picker draws no day", file: file, line: line)
            return
        }
        XCTAssertTrue(to.hasSuffix("-12-31"), """
            \(opened) on \(screen): To is not the last day of a year, where the screen opens on the corpus's latest \
            year, which ends on 31 December
            """, file: file, line: line)
        XCTAssertEqual(from, Self.dayAYearBefore(to), """
            \(opened) on \(screen): From is not a year before To, where the screen opens on the corpus's latest year, \
            a year back from its last day (1 January to 31 December 1969 is the screen's placeholder, #2047)
            """, file: file, line: line)
    }

    /// The two compact date pickers, From before To: by row, then along it. A picker's calendar, while it is open, is a
    /// date picker too, and the tallest, so only the compact ones count.
    private func rangePickers() -> [XCUIElement] {
        let compact: [XCUIElement] = app.datePickers.allElementsBoundByIndex.filter { picker in
            picker.exists && !picker.frame.isEmpty && picker.frame.height < 80
        }
        let placed: [(picker: XCUIElement, frame: CGRect)] = compact.map { ($0, $0.frame) }
        let ordered = placed.sorted { a, b in
            if abs(a.frame.minY - b.frame.minY) < 8 { return a.frame.minX < b.frame.minX }
            return a.frame.minY < b.frame.minY
        }
        return ordered.map(\.picker)
    }

    /// The mark of a load on screen: *No Documents*, or the range bar's *Search in this range*; `nil` when neither is.
    private func loadMark() -> String? {
        if staticText(beginningWith: Self.emptyTitle).exists { return Self.emptyTitle }
        if app.buttons[Self.loadedMark].firstMatch.exists { return Self.loadedMark }
        return nil
    }

    /// The first text on screen whose label begins with `text`: a `ContentUnavailableView` can read its title and its
    /// description as one.
    private func staticText(beginningWith text: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", text)).firstMatch
    }

    /// The day a compact picker shows, as `yyyy-MM-dd`, from what it draws (*Dec 31, 1992*), as
    /// `FilterDateRangeHandOffTests` reads Filters' pickers; `nil` when nothing it draws reads as a date.
    private static func shownDay(of picker: XCUIElement) -> String? {
        let parts: [XCUIElement] = [picker] + picker.descendants(matching: .any).allElementsBoundByIndex
        for part in parts {
            let drawn: [String] = [part.label, (part.value as? String) ?? ""]
            for text in drawn where !text.isEmpty {
                if let day = day(fromShown: text) { return day }
            }
        }
        return nil
    }

    /// The `yyyy-MM-dd` day a date names as a compact picker draws it (*Dec 31, 1992*), or `nil`.
    private static func day(fromShown text: String) -> String? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "MMM d, yyyy"
        guard let date = formatter.date(from: text.trimmingCharacters(in: .whitespacesAndNewlines)) else { return nil }
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    /// The day a year before `day`, both `yyyy-MM-dd`: the year less one, its month and day kept.
    private static func dayAYearBefore(_ day: String) -> String? {
        let parts = day.split(separator: "-")
        guard parts.count == 3, let year = Int(parts[0]) else { return nil }
        return "\(year - 1)-\(parts[1])-\(parts[2])"
    }

    /// The labels of the first texts on screen, for a failure's message.
    private func texts() -> String {
        app.staticTexts.allElementsBoundByIndex.prefix(40).map(\.label).filter { !$0.isEmpty }.joined(separator: " | ")
    }

    /// Polls `condition` every quarter second for up to `timeout` seconds, as `AuxWindowCloseTests` waits.
    private func waitUntil(timeout: TimeInterval, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        repeat {
            if condition() { return true }
            Thread.sleep(forTimeInterval: 0.25)
        } while Date() < deadline
        return condition()
    }
}
