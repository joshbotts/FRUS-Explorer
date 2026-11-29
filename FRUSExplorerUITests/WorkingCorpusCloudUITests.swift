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

// MARK: - WorkingCorpusCloudUITests (L65)

/// A working corpus's word cloud opens from the corpus's rows and from its own screen, and says how much of the corpus
/// this device has indexed (plan of record decisions 263 and 266, L65).
///
/// ## What it reads
/// The app seeds one corpus (`UITestCorpusSeeder`, `FRUS_UI_TEST_SEED_CORPUS`): the fixture volume's `d1`, `d2` and
/// `d3`, and one document in a volume that is in no manifest. Once the fixture is indexed, the corpus's own sentence
/// reads *3 of 4 documents indexed on this device*, and its rows offer *Word Cloud*. Each test opens the cloud and reads
/// the cloud's header: its title, the corpus's name, and its coverage line, by the identifiers the header gives them,
/// since the row under the sheet can carry the same sentence.
///
/// ## Waiting for the index
/// *Word Cloud* is disabled while none of the corpus is indexed, and the fixture is indexed as the app boots. Every test
/// first opens Settings ▸ Working Corpora and waits for the row to read *3 of 4*, which only an indexed fixture gives.
///
/// ## Devices
/// iPhone 17 and iPad Pro 13-inch (M5), `OS=27.0`; nothing skips. A sheet on each: the iPad's cloud opens from Browse
/// and Settings over the window it was asked for in (`AppState.openWordCloud(_:from:)`). On the iPad the corpus's
/// screen shares its bar with Browse's own items, which fold *Word Cloud* into the bar's More; the iPhone's bar shows it.
///
/// Version history:
///   1.0 — 2026-11-29 (L65): initial implementation
@MainActor
final class WorkingCorpusCloudUITests: XCTestCase {

    /// `UITestCorpusSeeder.corpusName`, repeated because a UI-test target cannot import the app.
    private static let corpusName = "UI Test Working Corpus"
    /// The corpus's sentence once the fixture is indexed: three of its four documents.
    private static let coverage = "3 of 4 documents indexed on this device"
    /// Long, because a wait that is met returns at once and this Mac is not always quiet.
    private static let patience: TimeInterval = 30

    private var app: XCUIApplication!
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

    // MARK: Tests

    /// Settings ▸ Working Corpora: the row's menu opens the corpus's cloud.
    func testACorpusRowInSettingsOpensItsWordCloud() throws {
        launch()
        try openWorkingCorporaInSettingsOnceIndexed()
        try openWordCloud(fromMenuOf: app.staticTexts[Self.corpusName].firstMatch)
        try requireTheCorpusCloud()
    }

    /// Browse ▸ Working Corpora: the row's menu opens the corpus's cloud.
    func testACorpusRowInBrowseOpensItsWordCloud() throws {
        launch()
        try openWorkingCorporaInSettingsOnceIndexed()
        let row = try openWorkingCorporaInBrowse()
        try openWordCloud(fromMenuOf: row)
        try requireTheCorpusCloud()
    }

    /// A corpus's own screen, from Browse: its toolbar's *Word Cloud* opens the corpus's cloud.
    func testACorpusScreenOpensItsWordCloud() throws {
        launch()
        try openWorkingCorporaInSettingsOnceIndexed()
        let row = try openWorkingCorporaInBrowse()
        row.tap()
        let screenCoverage = app.staticTexts[Self.coverage].firstMatch
        XCTAssertTrue(screenCoverage.waitForExistence(timeout: Self.patience), """
            The corpus's screen does not say how much of it is indexed. Texts on screen: \(texts())
            """)
        let button = try wordCloudInTheToolbar()
        XCTAssertTrue(button.isEnabled, "Word Cloud is disabled though three of the corpus's documents are indexed")
        button.tap()
        try requireTheCorpusCloud()
    }

    /// The corpus screen's *Word Cloud*: in the bar, or in its overflow menu, whose control UIKit labels More. On the
    /// iPad Pro 13-inch (M5) under iOS 27.0 the bar holds Browse's own items beside it and folds it into More
    /// (`ChronologyRangeSaveTests.tapSave` meets the same fold).
    private func wordCloudInTheToolbar(file: StaticString = #filePath, line: UInt = #line) throws -> XCUIElement {
        let inBar = app.buttons["Word Cloud"].firstMatch
        if inBar.waitForExistence(timeout: 10), inBar.isHittable { return inBar }
        let overflow = ["More", "Show More", "More Actions"].lazy
            .map { self.app.navigationBars.buttons[$0].firstMatch }
            .first { $0.exists }
            ?? ["More", "Show More", "More Actions"].lazy.map { self.app.buttons[$0].firstMatch }.first { $0.exists }
        let more = try XCTUnwrap(overflow, """
            The corpus's screen has no Word Cloud and no overflow control. Buttons on screen: \
            \(ChronologyRangeFixture.buttonLabels(in: app))
            """, file: file, line: line)
        more.tap()
        let inOverflow = app.buttons["Word Cloud"].firstMatch
        XCTAssertTrue(inOverflow.waitForExistence(timeout: Self.patience), """
            The toolbar's overflow holds no Word Cloud. Buttons on screen: \(ChronologyRangeFixture.buttonLabels(in: app))
            """, file: file, line: line)
        keepScreenshot(named: "The toolbar's overflow")
        return inOverflow
    }

    // MARK: Steps

    /// Launches the app on Settings with the fixture volume and the corpus seeded.
    private func launch() {
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_VOLUME"] = ChronologyRangeFixture.seededVolumeId
        app.launchEnvironment["FRUS_UI_TEST_SEED_CORPUS"] = "1"
        app.launchArguments = UITestLaunch.arguments(startingOn: .settings)
        app.launch()
        ChronologyRangeFixture.closeTheIndexingGuideIfItOpens(in: app)
    }

    /// Settings ▸ Working Corpora, and the seeded corpus's row reading *3 of 4*: the fixture is indexed. The Settings
    /// root is a lazy list, so a row below the fold is absent from the tree until it is scrolled to.
    private func openWorkingCorporaInSettingsOnceIndexed(file: StaticString = #filePath, line: UInt = #line) throws {
        XCTAssertTrue(navigator.select(.settings, resolveTimeout: 15, file: file, line: line).tapped,
                      "Could not open the Settings tab", file: file, line: line)
        let link = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Working Corpora'")).firstMatch
        _ = link.waitForExistence(timeout: 5)
        for _ in 0..<10 where !(link.exists && link.isHittable) {
            app.swipeUp(velocity: .slow)
            Thread.sleep(forTimeInterval: 0.4)
        }
        XCTAssertTrue(link.exists, "Working Corpora is not reachable from Settings. Texts on screen: \(texts())",
                      file: file, line: line)
        link.tap()
        XCTAssertTrue(app.staticTexts[Self.corpusName].firstMatch.waitForExistence(timeout: Self.patience), """
            Working Corpora does not list the seeded corpus. Texts on screen: \(texts())
            """, file: file, line: line)
        XCTAssertTrue(app.staticTexts[Self.coverage].firstMatch.waitForExistence(timeout: Self.patience), """
            The seeded corpus's row never read "\(Self.coverage)": the fixture was not indexed. Texts on screen: \
            \(texts())
            """, file: file, line: line)
    }

    /// Browse ▸ Working Corpora, the list Browse's root names *Your sets*, and the seeded corpus's row: a button named
    /// for the corpus and its count of documents.
    private func openWorkingCorporaInBrowse(file: StaticString = #filePath, line: UInt = #line) throws -> XCUIElement {
        XCTAssertTrue(navigator.select(.browse, resolveTimeout: 15, file: file, line: line).tapped,
                      "Could not open the Browse tab", file: file, line: line)
        let corpora = app.buttons["browse.root.corporaRow"].firstMatch
        XCTAssertTrue(corpora.waitForExistence(timeout: Self.patience), """
            Browse's root has no Working Corpora row. Buttons on screen: \(ChronologyRangeFixture.buttonLabels(in: app))
            """, file: file, line: line)
        corpora.tap()
        let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", Self.corpusName)).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: Self.patience), """
            Browse's Working Corpora does not list the seeded corpus. Buttons on screen: \
            \(ChronologyRangeFixture.buttonLabels(in: app))
            """, file: file, line: line)
        return row
    }

    /// Presses `row` until its menu opens, and taps the menu's *Word Cloud*, which must be enabled.
    private func openWordCloud(fromMenuOf row: XCUIElement,
                               file: StaticString = #filePath, line: UInt = #line) throws {
        XCTAssertTrue(row.waitForExistence(timeout: Self.patience), "The corpus's row is not on screen",
                      file: file, line: line)
        row.press(forDuration: 1.2)
        let item = app.buttons["Word Cloud"].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: Self.patience), """
            The corpus's row has no Word Cloud in its menu. Buttons on screen: \
            \(ChronologyRangeFixture.buttonLabels(in: app))
            """, file: file, line: line)
        keepScreenshot(named: "The corpus's row menu")
        XCTAssertTrue(item.isEnabled, "Word Cloud is disabled though three of the corpus's documents are indexed",
                      file: file, line: line)
        item.tap()
    }

    /// The cloud is the corpus's: its header names the corpus and says how much of it is indexed here.
    private func requireTheCorpusCloud(file: StaticString = #filePath, line: UInt = #line) throws {
        let coverage = app.staticTexts["wordcloud.header.coverage"].firstMatch
        XCTAssertTrue(coverage.waitForExistence(timeout: Self.patience), """
            No word cloud with a coverage line opened. Texts on screen: \(texts())
            """, file: file, line: line)
        keepScreenshot(named: "The corpus's word cloud")
        XCTAssertEqual(coverage.label, Self.coverage, "The cloud's coverage line", file: file, line: line)
        XCTAssertEqual(app.staticTexts["wordcloud.header.title"].firstMatch.label, Self.corpusName,
                       "The cloud is not titled by the corpus's name", file: file, line: line)
    }

    /// The labels of the static texts on screen, for a failure's message.
    private func texts() -> String {
        app.staticTexts.allElementsBoundByIndex.prefix(40).map(\.label).filter { !$0.isEmpty }.joined(separator: " | ")
    }

    /// Keeps a screenshot with the test's result.
    private func keepScreenshot(named name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
