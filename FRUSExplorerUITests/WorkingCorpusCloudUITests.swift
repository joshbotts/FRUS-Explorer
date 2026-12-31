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
/// ## A chart and a search kept to the corpus (row L194)
/// Every document of the fixture has the word *synthetic*: the corpus's three, and three more in chapters of their own. So a
/// chart or a search that isn't kept to the corpus finds six. Corpus Analytics takes the corpus as its scope from *Your
/// Research*, says that it counts three of the corpus's four documents, and its link opens Search inside the corpus. So does
/// *Search within this corpus*, from the menu of a word in the corpus's cloud. Search names the corpus over its results, lists
/// its three documents, and lists the others once the ✕ has left it.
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
///   1.1 — R14: waits for the cloud as long as the app may, 120 s, since a simulator just erased has no word analyzer yet
///   1.2 — 2026-12-30 (row L194): a chart of the corpus, and a word of its cloud, each searched inside it
@MainActor
final class WorkingCorpusCloudUITests: XCTestCase {

    /// `UITestCorpusSeeder.corpusName`, repeated because a UI-test target cannot import the app.
    private static let corpusName = "UI Test Working Corpus"
    /// A word that every document of the fixture has: the corpus's three, and the three others.
    private static let sharedWord = "synthetic"
    /// The corpus's sentence once the fixture is indexed: three of its four documents.
    private static let coverage = "3 of 4 documents indexed on this device"
    /// Long, because a wait that is met returns at once and this Mac is not always quiet.
    private static let patience: TimeInterval = 30
    /// What a cloud may take to show. The app gives Apple's word analyzer three tries of 30 s
    /// (`NaturalLanguageReadiness.assetWaitBudget`), and on a simulator erased a few minutes before it answers none (R14).
    private static let cloudPatience: TimeInterval = 120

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

    /// Corpus Analytics ▸ the scope's button ▸ *Your Research* ▸ *Working Corpus*: the chart counts the corpus's documents, says
    /// how many of them it can, and its link opens Search inside the corpus. *Visualize in Corpus Analytics* there charts what the
    /// search looked in, the corpus again (row L194).
    func testAChartCountsTheCorpusAndItsLinkSearchesInsideIt() throws {
        launch()
        try openWorkingCorporaInSettingsOnceIndexed()
        try AnalysisToolsMenu.open("Corpus Analytics", in: app, through: navigator)
        let field = app.textFields["analytics.termField"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: Self.patience), "Corpus Analytics has no term field. Texts: \(texts())")
        field.tap()
        field.typeText("\(Self.sharedWord)\n")

        let chip = app.buttons["Analysis scope"].firstMatch
        XCTAssertTrue(chip.waitForExistence(timeout: Self.patience), "Corpus Analytics has no scope button. Buttons: \(buttons())")
        chip.tap()
        let corpora = app.buttons["Working Corpus"].firstMatch
        XCTAssertTrue(corpora.waitForExistence(timeout: 10), "The scope's menu lists no working corpora. Buttons: \(buttons())")
        keepScreenshot(named: "The scope's menu")
        // By its frame, as over the maps: XCTest can find no point on an open menu's item under iOS 27.
        corpora.tapAtItsMiddle()
        // The item says how much of the corpus is indexed after its name.
        let corpus = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", Self.corpusName)).firstMatch
        XCTAssertTrue(corpus.waitForExistence(timeout: 10), "Working Corpus doesn't list the corpus. Buttons: \(buttons())")
        corpus.tapAtItsMiddle()

        let line = app.staticTexts["analytics.countedSet"].firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: Self.patience), "Nothing says what the chart counts. Texts: \(texts())")
        XCTAssertEqual(line.label, "Counts 3 of the working corpus’s 4 documents. The other one is in a volume you haven’t indexed.")
        // Search has counted what the link opens: the corpus's three, and not the fixture's six.
        let link = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "View 3 documents")).firstMatch
        XCTAssertTrue(link.waitForExistence(timeout: Self.patience), "The chart's link doesn't count the corpus's three. Buttons: \(buttons())")
        keepScreenshot(named: "The corpus's chart")
        link.tap()
        try requireSearchInsideTheCorpus { try self.requireTheChartOfThatSearch() }
    }

    /// The menu of a word in the corpus's cloud: *Search within this corpus* opens Search inside it (row L194).
    func testAWordOfTheCloudIsSearchedInsideTheCorpus() throws {
        launch()
        try openWorkingCorporaInSettingsOnceIndexed()
        try openWordCloud(fromMenuOf: app.staticTexts[Self.corpusName].firstMatch)
        try requireTheCorpusCloud()
        // The cloud is one drawing. Its list gives each word a row.
        let list = app.segmentedControls.buttons["List"].firstMatch
        XCTAssertTrue(list.waitForExistence(timeout: Self.patience), "The cloud has no list. Buttons: \(buttons())")
        list.tap()
        let word = app.buttons[Self.sharedWord].firstMatch
        XCTAssertTrue(word.waitForExistence(timeout: Self.patience), "The cloud's list has no \(Self.sharedWord). Buttons: \(buttons())")
        word.press(forDuration: 1.2)
        let search = app.buttons["Search within this corpus"].firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: Self.patience), "The word's menu doesn't search the corpus. Buttons: \(buttons())")
        XCTAssertTrue(app.buttons["Analyze within this corpus"].firstMatch.exists, "The word's menu doesn't chart the corpus. Buttons: \(buttons())")
        keepScreenshot(named: "The word's menu")
        search.tapAtItsMiddle()
        try requireSearchInsideTheCorpus()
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
        XCTAssertTrue(coverage.waitForExistence(timeout: Self.cloudPatience), """
            No word cloud with a coverage line opened. Texts on screen: \(texts())
            """, file: file, line: line)
        keepScreenshot(named: "The corpus's word cloud")
        XCTAssertEqual(coverage.label, Self.coverage, "The cloud's coverage line", file: file, line: line)
        XCTAssertEqual(app.staticTexts["wordcloud.header.title"].firstMatch.label, Self.corpusName,
                       "The cloud is not titled by the corpus's name", file: file, line: line)
    }

    /// Search is open inside the corpus: it says so over its results, which are the corpus's three documents. Its ✕ leaves the
    /// corpus, and the same search then lists the fixture's others. `inside` runs before it's left.
    private func requireSearchInsideTheCorpus(file: StaticString = #filePath, line: UInt = #line, inside: () throws -> Void = {}) throws {
        let banner = app.staticTexts["Inside “\(Self.corpusName)”"].firstMatch
        XCTAssertTrue(banner.waitForExistence(timeout: Self.patience), "Search doesn't say that it's inside the corpus. Texts: \(texts())",
                      file: file, line: line)
        // `UITestVolumeSeeder.documentTitles` and `nestedDocumentTitles`. A result's row is a button, its heading first.
        let ofTheCorpus = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'UI Test Document'"))
        let others = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'UI Test Nested Document'"))
        XCTAssertTrue(ofTheCorpus.element(boundBy: 2).waitForExistence(timeout: Self.patience), "Search doesn't list the corpus's three. Buttons: \(buttons())",
                      file: file, line: line)
        XCTAssertEqual(others.count, 0, "Search lists a document that isn't in the corpus. Buttons: \(buttons())", file: file, line: line)
        keepScreenshot(named: "Search, inside the corpus")
        try inside()

        let leave = app.buttons["Leave this working corpus"].firstMatch
        XCTAssertTrue(leave.waitForExistence(timeout: Self.patience), "Nothing leaves the corpus. Buttons: \(buttons())", file: file, line: line)
        leave.tap()
        // The others are a word longer, so they rank under the three, below an iPhone's screen, where a list has no row yet.
        for _ in 0..<4 where !others.firstMatch.waitForExistence(timeout: 5) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(others.firstMatch.exists, "The search outside the corpus doesn't list the others. Buttons: \(buttons())", file: file, line: line)
        XCTAssertFalse(banner.exists, "Search still says that it's inside the corpus", file: file, line: line)
        keepScreenshot(named: "Search, the corpus left")
    }

    /// Search's *Visualize in Corpus Analytics*: the chart counts the documents that the search looked in, which are the corpus's.
    /// The word has a chip, and the term field is free for another. Closes the chart again.
    private func requireTheChartOfThatSearch(file: StaticString = #filePath, line: UInt = #line) throws {
        let visualize = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Visualize in Corpus Analytics'")).firstMatch
        XCTAssertTrue(visualize.waitForExistence(timeout: Self.patience), "Search offers no chart. Buttons: \(buttons())", file: file, line: line)
        visualize.tap()
        let counted = app.staticTexts["analytics.countedSet"].firstMatch
        XCTAssertTrue(counted.waitForExistence(timeout: Self.patience), "The search's chart doesn't say what it counts. Texts: \(texts())",
                      file: file, line: line)
        XCTAssertTrue(counted.label.hasPrefix("Counts 3 of the working corpus’s 4 documents."), "The search's chart counts something else: \(counted.label)",
                      file: file, line: line)
        XCTAssertNotEqual(app.textFields["analytics.termField"].firstMatch.value as? String, Self.sharedWord,
                          "The term field keeps the word that has its chip", file: file, line: line)
        keepScreenshot(named: "The search's chart")
        UITestPresentation.dismissAnyPresentation(in: app)
        // On an iPhone the chart is a sheet of Browse's, so closing it leaves the reader there (#369). Search is as it was.
        if !app.staticTexts["Inside “\(Self.corpusName)”"].firstMatch.waitForExistence(timeout: 5) {
            XCTAssertTrue(navigator.select(.search, resolveTimeout: 15, file: file, line: line).tapped, "Could not open the Search tab",
                          file: file, line: line)
        }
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

// MARK: - SemanticMapReaderSetScopeTests (L77)

/// The semantic map scoped to one of the reader's own sets (row L77 of the plan of record from 2026-11-25, #2120): a tag,
/// chosen from the map's *Your Research* menu beside *Administration* (decision 354), lights the tag's documents, and the
/// line under the controls says what the scope holds, and why a word cloud of the tag counts fewer (decision 355).
///
/// ## What it reads
/// The app seeds one tag (`UITestTagSeeder`, `FRUS_UI_TEST_SEED_TAG`): `d1` and `d2` of the fixture volume, which the
/// launch seeds and indexes (`FRUS_UI_TEST_SEED_VOLUME`), `d5` of `frus1969-76v12`, which must not be indexed on the
/// simulator, and a key in a volume in no manifest. The map reads no text and draws the whole series from its bundled
/// artifact, so it draws the three it places, `d5` among them; a word cloud of the tag counts the two indexed here. The
/// line says both: *In scope: the tag’s 3 documents on the map, in 2 volumes. One of them is in a volume not indexed on
/// this device, so a word cloud does not count it. One of its documents has no point on the map.* The test waits for it
/// whole, since the fixture is indexed as the app boots and the line follows the device's indexed volumes. Then the scope
/// bar's *Whole corpus* leaves the tag, and the line goes: the bar knew the map was scoped, since it offers *Whole
/// corpus* to leave a scope (its chip reads *Analysis scope* to VoiceOver, so the chip's name for the tag is not read
/// here).
///
/// ## The set's frame (row L80, decision 376)
/// Choosing the tag frames its three documents. The camera is read from the DEBUG readout under the map's frame counter
/// (`SemanticMapSpikeView.cameraReadout`, *camera x, y · half-extent*), since no element of the Metal surface says where
/// it looks: the map opens on its whole grid, 30,000, and the tag brings the half-extent under a third of it (2,802 on
/// the bundled map at L80, about 11 times closer). The graph frames the tag too when *Cross-References* is first shown,
/// read from its own readout, on an iPhone as well since L100 (the owner's answer 178). *Whole corpus* then leaves the
/// camera where the tag put it. The numbers a release's map moves are not pinned: only that the frame closes in, and
/// that leaving the tag does not move it.
///
/// ## The markers (row L81, decision 383)
/// A scope of a hundred documents on the map or fewer draws each as a ringed marker. The DEBUG readouts under the
/// cameras say how many each view marks (`semanticMap.debug.markers`, `seriesMaps.debug.graphMarkers`): *3 marked* for
/// the tag on the map and on the graph, and *0 marked* once *Whole corpus* has left it. What a marker looks like
/// is read pixel by pixel in `SemanticMapOffscreenTests`, and on this suite's screenshots in L81's record.
///
/// ## Devices
/// iPad Pro 13-inch (M5), where the map is a window of its own (CW-9a); L77 ran it under `OS=27.0`, and L80 under
/// `OS=27.2` on a fresh boot, as `SeriesMapsViewsTests`' iPad cases run, since under 27.0 `backboardd` aborted as the
/// map's window opened (#1620). Nothing skips, so an iPhone 17 (`OS=27.0`) runs it too, in the map's sheet, the graph's
/// step included since L100, its map chosen from the picker's menu. The Mac's half is walked in the check copy, since
/// no UI suite runs on the Mac.
///
/// Version history:
///   1.0 — 2026-11-30 (L77): initial implementation
///   1.1 — 2026-12-01 (L80): the tag's frame on the map, and on an iPad on the graph, and *Whole corpus* leaving the
///          camera where it is
///   1.2 — 2026-12-01 (L81): the tag's three documents marked on the map and the graph, and none after *Whole corpus*
///   1.4 — 2026-12-03 (L95): the map's segment is *Meaning*, the owner's word in the EditableContent review
///   1.3 — 2026-12-03 (L93): the window is opened as *Series Maps*, and its map's segment is *Language*
///   1.5 — 2026-12-04 (L100): the graph's step on an iPhone too, a map chosen through `SeriesMapsPicker`
///   1.6 — 2026-12-24 (R14): the menu's two items are tapped at the middle of their own frames, since XCTest found no
///          point on *Tag* three times over
@MainActor
final class SemanticMapReaderSetScopeTests: XCTestCase {

    /// `UITestTagSeeder.tagName`, repeated because a UI-test target cannot import the app.
    private static let tagName = "UI Test Tag"
    /// What the line under the controls says of the seeded tag, once the fixture is indexed.
    private static let caption = "In scope: the tag’s 3 documents on the map, in 2 volumes. "
        + "One of them is in a volume not indexed on this device, so a word cloud does not count it. "
        + "One of its documents has no point on the map."
    /// `SemanticMapReaderSetsMenu.identifier` and `SemanticMapSpikeView.scopeCaptionIdentifier`.
    private static let menuIdentifier = "semanticMap.scope.researchMenu"
    private static let captionIdentifier = "semanticMap.scope.caption"
    /// `SemanticMapSpikeView.cameraReadoutIdentifier` and `SeriesGraphView.cameraReadoutIdentifier`: the DEBUG
    /// readouts of the map's camera and the graph's (L80).
    private static let mapCameraIdentifier = "semanticMap.debug.camera"
    private static let graphCameraIdentifier = "seriesMaps.debug.graphCamera"
    /// `SemanticMapSpikeView.markersReadoutIdentifier` and `SeriesGraphView.markersReadoutIdentifier`: how many documents
    /// each view draws as markers (L81).
    private static let mapMarkersIdentifier = "semanticMap.debug.markers"
    private static let graphMarkersIdentifier = "seriesMaps.debug.graphMarkers"
    /// The whole map's half-extent, the map's grid (`semantic-map-index.json`'s `gridExtent`) and the graph's.
    private static let wholeExtent = 30_000
    /// Long: the map loads its 314,616 points lazily, and this Mac is not always quiet.
    private static let patience: TimeInterval = 60

    private var app: XCUIApplication!
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    override func tearDown() async throws {
        // The map is a window on the iPad, which iPadOS restores at the next launch unless it is closed.
        UITestPresentation.dismissAnyPresentation(in: app)
        app?.terminate()
        app = nil
    }

    /// *Your Research* ▸ *Tag* ▸ the tag: the map's line says the tag's documents, the one a word cloud does not count
    /// and the one with no point; the bar's *Whole corpus* leaves the tag.
    func testATagScopesTheMapToItsDocuments() throws {
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_TAG"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_VOLUME"] = ChronologyRangeFixture.seededVolumeId
        app.launchArguments = UITestLaunch.arguments(startingOn: .browse)
            + ["-frus.semantic.autoDownloadShards", "<false/>"]
        app.launch()
        ChronologyRangeFixture.closeTheIndexingGuideIfItOpens(in: app)

        // iPadOS may restore the map's window from an earlier run; otherwise Browse ▸ Analysis Tools opens it.
        let menu = app.buttons[Self.menuIdentifier].firstMatch
        if !menu.waitForExistence(timeout: 5) {
            try AnalysisToolsMenu.open("Series Maps", in: app, through: navigator)
        }
        XCTAssertTrue(menu.waitForExistence(timeout: Self.patience), """
            The map has no Your Research menu beside Administration. Buttons on screen: \(buttonLabels())
            """)
        // L80: the map opens on its whole grid, once it has loaded.
        let mapCamera = app.staticTexts[Self.mapCameraIdentifier].firstMatch
        XCTAssertTrue(mapCamera.waitForExistence(timeout: Self.patience), "The map's camera readout is not on screen. "
                      + "Texts: \(texts())")
        let opened = expectation(for: NSPredicate(format: "label ENDSWITH %@", "· \(Self.wholeExtent)"),
                                 evaluatedWith: mapCamera)
        XCTAssertEqual(XCTWaiter().wait(for: [opened], timeout: Self.patience), .completed,
                       "The map did not open on its whole grid: \(mapCamera.label)")
        keepScreenshot(named: "The map, unscoped")
        menu.tap()
        let tags = app.buttons["Tag"].firstMatch
        XCTAssertTrue(tags.waitForExistence(timeout: 10), "Your Research has no Tag. Buttons on screen: \(buttonLabels())")
        // By its frame: XCTest can find no point on an open menu's item under iOS 27. On R11's iPhone it was refused twice
        // and then given, and on R14's refused three times, which is all it tries.
        tags.tapAtItsMiddle()
        let tag = app.buttons[Self.tagName].firstMatch
        XCTAssertTrue(tag.waitForExistence(timeout: 10), "Tag does not list the seeded tag. Buttons: \(buttonLabels())")
        tag.tapAtItsMiddle()

        // L80: the tag's three documents are framed, a third of the whole map's half-extent or less.
        let framed = try XCTUnwrap(settledCamera(mapCamera, below: Self.wholeExtent / 3),
                                   "The map did not frame the tag: \(mapCamera.label)")
        let line = app.staticTexts[Self.captionIdentifier].firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: Self.patience), """
            No line under the controls says what the tag's scope holds. Texts on screen: \(texts())
            """)
        // The fixture is indexed as the app boots, and the line follows the device's indexed volumes: wait for it whole.
        let fullLine = expectation(for: NSPredicate(format: "label == %@", Self.caption), evaluatedWith: line)
        _ = XCTWaiter().wait(for: [fullLine], timeout: Self.patience)
        keepScreenshot(named: "The map, scoped to the tag")
        XCTAssertEqual(line.label, Self.caption, "The tag's scope line")
        // L81: a scope this small draws each of its documents as a marker.
        XCTAssertEqual(app.staticTexts[Self.mapMarkersIdentifier].firstMatch.label, "3 marked",
                       "The map does not mark the tag's three documents")

        // L80: the graph frames the tag in its own layout when it is first shown, and the map keeps its frame; on an
        // iPhone too since L100, whose picker is a menu (`SeriesMapsPicker`).
        SeriesMapsPicker.choose("Cross-References", in: app, timeout: Self.patience)
        let graphCamera = app.staticTexts[Self.graphCameraIdentifier].firstMatch
        XCTAssertTrue(graphCamera.waitForExistence(timeout: Self.patience), "The graph's camera readout is not on "
                      + "screen. Texts: \(texts())")
        XCTAssertNotNil(settledCamera(graphCamera, below: Self.wholeExtent / 3),
                        "The graph did not frame the tag: \(graphCamera.label)")
        XCTAssertEqual(app.staticTexts[Self.graphMarkersIdentifier].firstMatch.label, "3 marked",
                       "The graph does not mark the tag's three documents")
        keepScreenshot(named: "The graph, scoped to the tag")
        SeriesMapsPicker.choose("Meaning", in: app, timeout: Self.patience)
        XCTAssertTrue(mapCamera.waitForExistence(timeout: Self.patience))
        XCTAssertEqual(mapCamera.label, framed, "The map lost the tag's frame while the graph was shown")

        // The bar's chip offers Whole corpus, which leaves the tag: the line goes with it.
        let chip = app.buttons["Analysis scope"].firstMatch
        XCTAssertTrue(chip.waitForExistence(timeout: 10), "The scope bar's chip is not on screen")
        chip.tap()
        let whole = app.buttons["Whole corpus"].firstMatch
        XCTAssertTrue(whole.waitForExistence(timeout: 10), "The chip's menu has no Whole corpus. Buttons: \(buttonLabels())")
        whole.tap()
        let gone = NSPredicate(format: "exists == false")
        let wait = expectation(for: gone, evaluatedWith: app.staticTexts[Self.captionIdentifier].firstMatch)
        XCTAssertEqual(XCTWaiter().wait(for: [wait], timeout: 15), .completed,
                       "Whole corpus left the line under the map: \(texts())")
        keepScreenshot(named: "The map, unscoped again")
        // L80: leaving the tag leaves the camera where the tag put it, so its neighbourhood shows in colour.
        XCTAssertEqual(mapCamera.label, framed, "Whole corpus moved the camera")
        // L81: and with no scope nothing is marked.
        XCTAssertEqual(app.staticTexts[Self.mapMarkersIdentifier].firstMatch.label, "0 marked",
                       "The whole corpus kept the tag's markers")
    }

    /// A camera readout's line once it has settled under `limit`: read until two readings a second apart agree and
    /// give a half-extent under it, since a frame travels for 0.6 s (`SemanticMapSpikeView.cameraTransit`). `nil` when
    /// that does not happen within `timeout`.
    private func settledCamera(_ readout: XCUIElement, below limit: Int, timeout: TimeInterval = 60) -> String? {
        let deadline = Date().addingTimeInterval(timeout)
        var previous: String?
        while Date() < deadline {
            let label = readout.label
            if label == previous, let halfExtent = Self.halfExtent(in: label), halfExtent < limit { return label }
            previous = label
            Thread.sleep(forTimeInterval: 1)
        }
        return nil
    }

    /// The half-extent a camera readout gives: the number after its last `·`.
    private static func halfExtent(in label: String) -> Int? {
        guard let dot = label.range(of: "· ", options: .backwards) else { return nil }
        return Int(label[dot.upperBound...])
    }

    /// The labels of the static texts on screen, for a failure's message.
    private func texts() -> String {
        app.staticTexts.allElementsBoundByIndex.prefix(40).map(\.label).filter { !$0.isEmpty }.joined(separator: " | ")
    }

    /// The labels of the buttons on screen, for a failure's message.
    private func buttonLabels() -> String {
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
