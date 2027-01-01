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

// MARK: - WorkingCorpusSetsUITests (row L195)

/// A working corpus from more places, and out to a list of citations (row L195 of the plan of record from 2026-12-26, the owner's
/// answers 1025, 1032, 1037 and 1042), on an iPhone and an iPad.
///
/// ## What each test drives
/// - **Out:** *Export Citations* in the toolbar over a corpus's documents and in its row's menu, each to a file named for the
///   corpus, and the two lines that History's *Exports* then has.
/// - **In:** *Save as Working Corpus…* in the menu of a tag's row in Research, its question, and the corpus in Browse. And in the
///   menu of a smart collection's row in Collections, whose saved search finds nothing, where a line at the top of the screen
///   says so, inside the screen's margins. Research lists no smart collection.
/// - **Back:** a search saved inside a corpus runs inside it again after the reader has left it.
///
/// ## The fixture
/// The browse fixture's volume, indexed as the app launches, with the corpus that `WorkingCorpusCloudUITests` reads
/// (`FRUS_UI_TEST_SEED_CORPUS`: three of the volume's documents and one that no device holds), the tag that the semantic map's
/// scope reads (`FRUS_UI_TEST_SEED_TAG`), and a smart collection that follows a search for a word no volume holds
/// (`FRUS_UI_TEST_SEED_SAVED_SEARCH=linked`). The names are repeated here, because a UI-test target can't import the app.
///
/// Version history:
///   1.0 — 2026-12-31 (row L195): initial implementation
@MainActor
final class WorkingCorpusSetsUITests: XCTestCase {

    private static let corpusName = "UI Test Working Corpus"
    private static let tagName = "UI Test Tag"
    private static let smartCollectionName = "UI Test Smart Collection"
    /// The corpus's sentence once the fixture is indexed.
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

    /// The corpus's page and its row, each to a file, and History's two lines.
    func testACorpusGoesOutAsAListOfCitationsAndHistoryKeepsIt() throws {
        launch(["FRUS_UI_TEST_SEED_CORPUS": "1"], startingOn: .browse)
        try openWorkingCorporaInBrowse()
        let row = corpusRow(named: Self.corpusName)
        XCTAssertTrue(row.waitForExistence(timeout: Self.patience), "Browse doesn't list the seeded corpus. Buttons: \(buttons())")
        row.tap()
        XCTAssertTrue(app.staticTexts[Self.coverage].firstMatch.waitForExistence(timeout: 3 * Self.patience),
                      "The corpus's page never read “\(Self.coverage).” Texts: \(texts())")
        keepScreenshot(named: "The corpus's page")
        try inTheToolbar("Export Citations").tap()
        chooseKind("RIS…", purpose: "For Zotero or EndNote")
        closeTheShareSheet(for: "\(Self.corpusName).ris")

        goBack()
        XCTAssertTrue(row.waitForExistence(timeout: Self.patience), "Back didn't return to the list. Buttons: \(buttons())")
        row.press(forDuration: 1.2)
        let menu = app.buttons["Export Citations"].firstMatch
        XCTAssertTrue(menu.waitForExistence(timeout: Self.patience), "The corpus's menu has no Export Citations. Buttons: \(buttons())")
        keepScreenshot(named: "The corpus's menu")
        menu.tapAtItsMiddle()
        chooseKind("CSV…", purpose: "For a spreadsheet")
        closeTheShareSheet(for: "\(Self.corpusName).csv")

        openInResearch(identifier: "research.sidebar.row.history")
        let newest = app.staticTexts["Citations (CSV)"].firstMatch, first = app.staticTexts["Citations (RIS)"].firstMatch
        for _ in 0..<6 where !newest.exists || !first.exists { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(newest.exists && first.exists, "History doesn't have the two exports. Texts: \(texts())")
        XCTAssertTrue(app.staticTexts["Exports"].firstMatch.exists || app.staticTexts["EXPORTS"].firstMatch.exists,
                      "History has no section named Exports. Texts: \(texts())")
        XCTAssertFalse(app.staticTexts["No Exports"].exists)
        keepScreenshot(named: "History's exports")
    }

    /// A tag's row in Research, and a smart collection whose search finds nothing.
    func testATagIsKeptAsACorpusAndASearchThatFindsNothingSaysSo() throws {
        launch(["FRUS_UI_TEST_SEED_TAG": "1", "FRUS_UI_TEST_SEED_SAVED_SEARCH": "linked"], startingOn: .research)
        XCTAssertTrue(navigator.select(.research, resolveTimeout: 15).tapped, "Could not open the Research tab")
        chooseSaveAsWorkingCorpus(inTheMenuOf: tagRow(named: Self.tagName))
        let question = app.alerts.firstMatch
        XCTAssertTrue(question.waitForExistence(timeout: Self.patience), "The tag's save asked nothing. Texts: \(texts())")
        keepScreenshot(named: "The question before a tag is saved")
        let said = question.staticTexts.allElementsBoundByIndex.map(\.label).joined(separator: "\n")
        XCTAssertTrue(said.contains("The tag “\(Self.tagName).”"), "The question doesn't say where the documents come from: \(said)")
        XCTAssertTrue(said.contains("The corpus keeps these documents, whatever you tag later."), "The question doesn't say that they're kept: \(said)")
        question.buttons["Save"].firstMatch.tap()

        XCTAssertTrue(navigator.select(.collections, resolveTimeout: 15).tapped, "Could not open the Collections tab")
        let follower = app.collectionViews.staticTexts[Self.smartCollectionName].firstMatch
        XCTAssertTrue(follower.waitForExistence(timeout: Self.patience), "Collections doesn't list \(Self.smartCollectionName). Texts: \(texts())")
        chooseSaveAsWorkingCorpus(inTheMenuOf: follower)
        let line = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'This saved search finds nothing'")).firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: Self.patience), "Nothing says that there's nothing to save. Texts: \(texts())")
        // Read at once: the line stays up for four and a half seconds.
        let frame = try line.snapshot().frame, screen = app.windows.firstMatch.frame
        keepScreenshot(named: "The line at the top of the screen")
        // The frame is the plate's, whose margin is sixteen points. A line that wraps is as wide as its longest line: on an iPhone 17 this
        // one's plate stands 23 points from each side, and stood 9.5 before it had a margin. On an iPad's wide screen it doesn't wrap.
        XCTAssertGreaterThanOrEqual(frame.minX - screen.minX, 15, "The line's plate is too near the screen's edge: \(frame) in \(screen)")
        XCTAssertGreaterThanOrEqual(screen.maxX - frame.maxX, 15, "The line's plate is too near the screen's edge: \(frame) in \(screen)")
        XCTAssertFalse(app.alerts.firstMatch.exists, "A search that finds nothing asked to save it")

        try openWorkingCorporaInBrowse()
        let kept = corpusRow(named: "\(Self.tagName) — ")
        XCTAssertTrue(kept.waitForExistence(timeout: Self.patience), "Browse doesn't list the tag's corpus. Buttons: \(buttons())")
        XCTAssertEqual(corpusRow(named: Self.smartCollectionName).exists, false, "A corpus was saved with no documents")
        keepScreenshot(named: "Browse's list, with the tag's corpus")
    }

    /// A search saved inside the corpus, the corpus left, and the search opened again from Saved Searches.
    func testASearchSavedInsideACorpusOpensInsideItAgain() throws {
        launch(["FRUS_UI_TEST_SEED_CORPUS": "1", "FRUS_UI_TEST_SEED_MEANING": "1"], startingOn: .search)
        XCTAssertTrue(navigator.select(.search, resolveTimeout: 15).tapped, "Could not open the Search tab")
        let screen = LayerScreen(app: app)
        screen.searchUntilListed(LayerScreen.fixturePhrase, count: 3)
        let others = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'UI Test Nested Document'"))
        applyTheCorpus()
        let banner = app.staticTexts["Inside “\(Self.corpusName)”"].firstMatch
        XCTAssertTrue(banner.waitForExistence(timeout: Self.patience), "Search doesn't say that it's inside the corpus. Texts: \(texts())")

        screen.chooseFromTheMoreMenu("Save this search")
        let sheet = app.navigationBars["Save Search"]
        XCTAssertTrue(sheet.waitForExistence(timeout: Self.patience), "Save this search opened no sheet")
        let save = sheet.buttons["Save"].firstMatch
        let isOn = XCTNSPredicateExpectation(predicate: NSPredicate(format: "enabled == true"), object: save)
        XCTAssertEqual(XCTWaiter.wait(for: [isOn], timeout: Self.patience), .completed, "Save is off though the sheet offers a name")
        save.tap()
        XCTAssertTrue(sheet.waitForNonExistence(timeout: Self.patience), "The sheet didn't close")

        app.buttons["Leave this working corpus"].firstMatch.tap()
        XCTAssertTrue(banner.waitForNonExistence(timeout: Self.patience), "The ✕ left the search inside the corpus")

        screen.chooseFromTheMoreMenu("Saved searches")
        let saved = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", LayerScreen.fixturePhrase)).firstMatch
        XCTAssertTrue(saved.waitForExistence(timeout: Self.patience), "The saved search isn't listed. Buttons: \(buttons())")
        saved.tap()
        XCTAssertTrue(banner.waitForExistence(timeout: Self.patience),
                      "The search saved inside the corpus opened outside it. Texts: \(texts())")
        XCTAssertTrue(screen.fixtureRows.element(boundBy: 2).waitForExistence(timeout: Self.patience), "The corpus's three aren't listed. Buttons: \(buttons())")
        for _ in 0..<2 { app.swipeUp(velocity: .slow) }
        XCTAssertEqual(others.count, 0, "A document outside the corpus is listed. Buttons: \(buttons())")
        keepScreenshot(named: "The saved search, inside the corpus again")
    }

    // MARK: Steps

    /// Launches with the fixture's volume and `seeds`.
    private func launch(_ seeds: [String: String], startingOn tab: TabDestination) {
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_VOLUME"] = ChronologyRangeFixture.seededVolumeId
        for (key, value) in seeds { app.launchEnvironment[key] = value }
        app.launchArguments = UITestLaunch.arguments(startingOn: tab)
        // The reader's own automatic match-file download, off; see `MeaningResultsSeamTests.setUp`.
        app.launchArguments += ["-frus.semantic.autoDownloadShards", "<false/>"]
        app.launch()
        ChronologyRangeFixture.closeTheIndexingGuideIfItOpens(in: app)
    }

    /// Browse ▸ Working Corpora.
    private func openWorkingCorporaInBrowse(file: StaticString = #filePath, line: UInt = #line) throws {
        XCTAssertTrue(navigator.select(.browse, resolveTimeout: 15, file: file, line: line).tapped, "Could not open the Browse tab", file: file, line: line)
        let corpora = app.buttons["browse.root.corporaRow"].firstMatch
        XCTAssertTrue(corpora.waitForExistence(timeout: Self.patience), "Browse's root has no Working Corpora row. Buttons: \(buttons())", file: file, line: line)
        corpora.tap()
    }

    /// A corpus's row in Browse: a button named for the corpus and its count of documents.
    private func corpusRow(named name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
    }

    /// Goes back one level: the bar's Back on an iPhone, and the detail pane's own on an iPad, whose first bar has the project's
    /// menu (`NewVolumeNoteTests`).
    private func goBack(file: StaticString = #filePath, line: UInt = #line) {
        let barBack = app.navigationBars.buttons["BackButton"].firstMatch
        if barBack.waitForExistence(timeout: 3) { return barBack.tap() }
        let paneBack = app.buttons["Back"].firstMatch
        XCTAssertTrue(paneBack.waitForExistence(timeout: Self.patience), "No Back, in the bar or in the pane. Buttons: \(buttons())", file: file, line: line)
        paneBack.tap()
    }

    /// The row of a tag in Research's list, brought onto the screen. A tag has an id of its own in its identifier, so the row is
    /// found by its kind and its name.
    private func tagRow(named name: String, file: StaticString = #filePath, line: UInt = #line) -> XCUIElement {
        let row = app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "research.sidebar.row.tag.", name)).firstMatch
        for _ in 0..<8 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(row.exists, "Research has no row for \(name). Texts: \(texts())", file: file, line: line)
        return row
    }

    /// Opens a category of Research's list by its identifier.
    private func openInResearch(identifier: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(navigator.select(.research, resolveTimeout: 15, file: file, line: line).tapped, "Could not open the Research tab", file: file, line: line)
        let row = app.descendants(matching: .any).matching(identifier: identifier).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: Self.patience), "Research has no \(identifier). Texts: \(texts())", file: file, line: line)
        row.tap()
    }

    /// Presses a row and taps *Save as Working Corpus…* in its menu.
    private func chooseSaveAsWorkingCorpus(inTheMenuOf row: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        row.press(forDuration: 1.2)
        let item = app.buttons["Save as Working Corpus…"].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: Self.patience), "The row's menu doesn't save it as a corpus. Buttons: \(buttons())", file: file, line: line)
        keepScreenshot(named: "A row's menu")
        XCTAssertTrue(item.isEnabled, "Save as Working Corpus… is dimmed", file: file, line: line)
        item.tapAtItsMiddle()
    }

    /// Filters ▸ My Working Corpora ▸ the corpus, then Done.
    private func applyTheCorpus(file: StaticString = #filePath, line: UInt = #line) {
        app.descendants(matching: .any).matching(identifier: "search.actions.filter").firstMatch.tap()
        let panel = app.navigationBars["Filters"]
        XCTAssertTrue(panel.waitForExistence(timeout: Self.patience), "Filters did not open", file: file, line: line)
        // The sheet opens at half height: raise it by its own bar, as `LayerScreen.turnOffInFilters` does.
        panel.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)))
        let group = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'My Working Corpora'")).firstMatch
        let corpus = corpusRow(named: Self.corpusName)
        for _ in 0..<8 where !group.exists && !corpus.exists { app.swipeUp() }
        if !corpus.exists { group.tap() }
        if !corpus.waitForExistence(timeout: 8) { app.swipeUp() }
        XCTAssertTrue(corpus.waitForExistence(timeout: Self.patience), "Filters doesn't list the corpus. Buttons: \(buttons())", file: file, line: line)
        corpus.tap()
        panel.buttons["Done"].firstMatch.tap()
        XCTAssertTrue(panel.waitForNonExistence(timeout: Self.patience), "Filters did not close", file: file, line: line)
    }

    /// An item of the corpus page's toolbar: in the bar, or in the overflow menu that UIKit labels More, where an iPad's bar holds
    /// Browse's own items beside it (`WorkingCorpusCloudUITests`).
    private func inTheToolbar(_ name: String, file: StaticString = #filePath, line: UInt = #line) throws -> XCUIElement {
        let inBar = app.buttons[name].firstMatch
        if inBar.waitForExistence(timeout: 10), inBar.isHittable { return inBar }
        let more = try XCTUnwrap(["More", "Show More", "More Actions"].lazy.map { self.app.navigationBars.buttons[$0].firstMatch }.first { $0.exists }
            ?? ["More", "Show More", "More Actions"].lazy.map { self.app.buttons[$0].firstMatch }.first { $0.exists },
            "The corpus's page has no \(name) and no overflow control. Buttons: \(buttons())", file: file, line: line)
        more.tap()
        let folded = app.buttons[name].firstMatch
        XCTAssertTrue(folded.waitForExistence(timeout: Self.patience), "The toolbar's overflow holds no \(name). Buttons: \(buttons())", file: file, line: line)
        keepScreenshot(named: "The toolbar's overflow")
        return folded
    }

    /// Taps one of the menu's three kinds, once it's there with what it's for under its name.
    private func chooseKind(_ name: String, purpose: String, file: StaticString = #filePath, line: UInt = #line) {
        let kind = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
        XCTAssertTrue(kind.waitForExistence(timeout: Self.patience), "Export Citations has no \(name). Buttons: \(buttons())", file: file, line: line)
        keepScreenshot(named: "Export Citations")
        let read = "\(kind.label) \(kind.value as? String ?? "")"
        XCTAssertTrue(read.contains(purpose), "\(name) doesn't say what it's for: \(read)", file: file, line: line)
        kind.tapAtItsMiddle()
    }

    /// The sheet that hands the file over, by the file's name; and Done.
    private func closeTheShareSheet(for name: String, file: StaticString = #filePath, line: UInt = #line) {
        let shown = app.staticTexts[name].firstMatch
        XCTAssertTrue(shown.waitForExistence(timeout: Self.patience), "No file named \(name) to share. Texts: \(texts())", file: file, line: line)
        keepScreenshot(named: "The file to share")
        app.buttons["Done"].firstMatch.tap()
        XCTAssertTrue(shown.waitForNonExistence(timeout: Self.patience), "The sheet didn't close", file: file, line: line)
    }

    /// The labels of the static texts on screen, for a failure's message.
    private func texts() -> String {
        app.staticTexts.allElementsBoundByIndex.prefix(40).map(\.label).filter { !$0.isEmpty }.joined(separator: " | ")
    }

    /// The labels of the buttons on screen, for a failure's message.
    private func buttons() -> String {
        app.buttons.allElementsBoundByIndex.prefix(60).map(\.label).filter { !$0.isEmpty }.joined(separator: " | ")
    }

    /// Keeps a screenshot with the test's result.
    private func keepScreenshot(named name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
