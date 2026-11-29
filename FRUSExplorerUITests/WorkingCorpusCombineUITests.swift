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

// L66 (plan of record of 2026-11-25, decisions 263 and 265): two working corpora chosen in a list and combined into a
// new one, whose question says what it holds before it is saved, in Browse ▸ Working Corpora and in Settings ▸ Working
// Corpora. The app seeds two corpora that share two documents (`FRUS_UI_TEST_SEED_CORPUS=2`, `UITestCorpusSeeder`):
// the browse fixture's `d1`, `d2` and `d3` with a document no device holds, and the fixture's `d2`, `d3` and `n1`.
// Combined they hold five documents, each once, four of them indexed here.
//
// Written first, against the code before L66, whose lists offer no way to choose several (decision 183).
//
// Version history:
//   1.0 — 2026-11-29 (L66): initial implementation

/// *Combine…* in both lists of working corpora, on an iPhone and an iPad.
@MainActor
final class WorkingCorpusCombineUITests: XCTestCase {

    /// `UITestCorpusSeeder.corpusName` and `secondCorpusName`, repeated because a UI-test target cannot import the app.
    private static let firstName = "UI Test Working Corpus"
    private static let secondName = "UI Test Second Corpus"
    /// The first corpus's sentence once the fixture is indexed: three of its four documents.
    private static let firstCoverage = "3 of 4 documents indexed on this device"
    /// The combination's sentence: five documents, each once, four of them in the indexed fixture.
    private static let combinedCoverage = "4 of 5 documents indexed on this device"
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

    /// Browse ▸ Working Corpora: Select, the two corpora, Actions ▸ Combine…, and the question's Save make a third
    /// corpus of five documents, which the list then shows; the two stay as they were.
    func testCombineTwoCorporaInBrowse() throws {
        launch()
        try openWorkingCorporaInSettingsOnceIndexed()
        try openWorkingCorporaInBrowse()
        try combineTheTwo()
        let combined = app.buttons.matching(NSPredicate(
            format: "label CONTAINS ', combined — ' AND label ENDSWITH ', 5 documents'")).firstMatch
        XCTAssertTrue(combined.waitForExistence(timeout: Self.patience), """
            Browse's Working Corpora lists no combined corpus of five documents. Buttons on screen: \
            \(ChronologyRangeFixture.buttonLabels(in: app))
            """)
        for (name, count) in [(Self.firstName, 4), (Self.secondName, 3)] {
            let source = app.buttons.matching(NSPredicate(format: "label == %@", "\(name), \(count) documents")).firstMatch
            XCTAssertTrue(source.exists, "\(name) is no longer listed with its \(count) documents")
        }
        keepScreenshot(named: "Browse's list with the combined corpus")
    }

    /// Settings ▸ Working Corpora: the same, read by the new corpus's coverage line.
    func testCombineTwoCorporaInSettings() throws {
        launch()
        try openWorkingCorporaInSettingsOnceIndexed()
        try combineTheTwo()
        let coverage = app.staticTexts[Self.combinedCoverage].firstMatch
        XCTAssertTrue(coverage.waitForExistence(timeout: Self.patience), """
            Settings' Working Corpora lists no corpus reading "\(Self.combinedCoverage)". Texts on screen: \(texts())
            """)
        XCTAssertTrue(app.staticTexts[Self.firstCoverage].firstMatch.exists,
                      "The first corpus no longer reads \"\(Self.firstCoverage)\"")
        keepScreenshot(named: "Settings' list with the combined corpus")
    }

    // MARK: Steps

    /// Launches the app on Settings with the fixture volume and the two corpora seeded.
    private func launch() {
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_VOLUME"] = ChronologyRangeFixture.seededVolumeId
        app.launchEnvironment["FRUS_UI_TEST_SEED_CORPUS"] = "2"
        app.launchArguments = UITestLaunch.arguments(startingOn: .settings)
        app.launch()
        ChronologyRangeFixture.closeTheIndexingGuideIfItOpens(in: app)
    }

    /// Settings ▸ Working Corpora, and the first corpus's row reading *3 of 4*: the fixture is indexed. The Settings root
    /// is a lazy list, so a row below the fold is absent from the tree until it is scrolled to.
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
        for name in [Self.firstName, Self.secondName] {
            XCTAssertTrue(app.staticTexts[name].firstMatch.waitForExistence(timeout: Self.patience), """
                Working Corpora does not list "\(name)". Texts on screen: \(texts())
                """, file: file, line: line)
        }
        XCTAssertTrue(app.staticTexts[Self.firstCoverage].firstMatch.waitForExistence(timeout: Self.patience), """
            The first corpus's row never read "\(Self.firstCoverage)": the fixture was not indexed. Texts on screen: \
            \(texts())
            """, file: file, line: line)
    }

    /// Browse ▸ Working Corpora, the list Browse's root names *Your sets*, listing both corpora as buttons named for the
    /// corpus and its count of documents.
    private func openWorkingCorporaInBrowse(file: StaticString = #filePath, line: UInt = #line) throws {
        XCTAssertTrue(navigator.select(.browse, resolveTimeout: 15, file: file, line: line).tapped,
                      "Could not open the Browse tab", file: file, line: line)
        let corpora = app.buttons["browse.root.corporaRow"].firstMatch
        XCTAssertTrue(corpora.waitForExistence(timeout: Self.patience), """
            Browse's root has no Working Corpora row. Buttons on screen: \(ChronologyRangeFixture.buttonLabels(in: app))
            """, file: file, line: line)
        corpora.tap()
        for name in [Self.firstName, Self.secondName] {
            let row = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
            XCTAssertTrue(row.waitForExistence(timeout: Self.patience), """
                Browse's Working Corpora does not list "\(name)". Buttons on screen: \
                \(ChronologyRangeFixture.buttonLabels(in: app))
                """, file: file, line: line)
        }
    }

    /// In the list on screen: Select, the two corpora, Actions ▸ Combine…; then the question, which says what the new
    /// corpus holds and offers its name by rule, and its Save.
    private func combineTheTwo(file: StaticString = #filePath, line: UInt = #line) throws {
        let select = try toolbarButton(named: "Select", file: file, line: line)
        select.tap()
        let count = app.staticTexts["corpora.selection.count"].firstMatch
        XCTAssertTrue(count.waitForExistence(timeout: Self.patience), """
            Select drew no selection bar. Texts on screen: \(texts())
            """, file: file, line: line)
        for name in [Self.firstName, Self.secondName] {
            app.staticTexts[name].firstMatch.tap()
        }
        XCTAssertEqual(count.label, "2 selected", "The bar's count after both corpora were chosen",
                       file: file, line: line)
        keepScreenshot(named: "Two corpora chosen")
        let actions = app.buttons["corpora.selection.actions"].firstMatch
        XCTAssertTrue(actions.waitForExistence(timeout: Self.patience), """
            The selection bar has no Actions menu. Buttons on screen: \(ChronologyRangeFixture.buttonLabels(in: app))
            """, file: file, line: line)
        actions.tap()
        // The item's name, which its subtitle may follow in what VoiceOver reads.
        let combine = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Combine…'")).firstMatch
        XCTAssertTrue(combine.waitForExistence(timeout: Self.patience), """
            Actions has no Combine…. Buttons on screen: \(ChronologyRangeFixture.buttonLabels(in: app))
            """, file: file, line: line)
        keepScreenshot(named: "The Actions menu")
        combine.tap()

        let question = app.alerts.firstMatch
        XCTAssertTrue(question.waitForExistence(timeout: Self.patience), """
            Combine… asked nothing. Texts on screen: \(texts())
            """, file: file, line: line)
        let said = question.staticTexts.allElementsBoundByIndex.map(\.label).joined(separator: "\n")
        XCTAssertTrue(said.contains("Combined from 2 working corpora"),
                      "The question does not say how the corpus was made: \(said)", file: file, line: line)
        XCTAssertTrue(said.contains(Self.combinedCoverage),
                      "The question does not say how much of the corpus is indexed: \(said)", file: file, line: line)
        let name = question.textFields.firstMatch
        XCTAssertTrue(name.exists, "The question has no name field", file: file, line: line)
        let offered = (name.value as? String) ?? ""
        XCTAssertTrue(offered.contains(", combined — ") && offered.contains(Self.firstName)
                      && offered.contains(Self.secondName),
                      "The name offered is not the rule's: \(offered)", file: file, line: line)
        keepScreenshot(named: "The question before the save")
        question.buttons["Save"].tap()
        XCTAssertTrue(question.waitForNonExistence(timeout: Self.patience), "The question did not close",
                      file: file, line: line)
    }

    /// A button of the bar, or of its overflow, More, where the bar folds it (L65 met the fold on the iPad).
    private func toolbarButton(named name: String,
                               file: StaticString = #filePath, line: UInt = #line) throws -> XCUIElement {
        let inBar = app.navigationBars.buttons[name].firstMatch
        if inBar.waitForExistence(timeout: 10), inBar.isHittable { return inBar }
        let overflow = ["More", "Show More", "More Actions"].lazy
            .map { self.app.navigationBars.buttons[$0].firstMatch }
            .first { $0.exists }
        let more = try XCTUnwrap(overflow, """
            The bar has no \(name) and no overflow control. Buttons on screen: \
            \(ChronologyRangeFixture.buttonLabels(in: app))
            """, file: file, line: line)
        more.tap()
        let inOverflow = app.buttons[name].firstMatch
        XCTAssertTrue(inOverflow.waitForExistence(timeout: Self.patience), """
            The bar's overflow holds no \(name). Buttons on screen: \(ChronologyRangeFixture.buttonLabels(in: app))
            """, file: file, line: line)
        return inOverflow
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
