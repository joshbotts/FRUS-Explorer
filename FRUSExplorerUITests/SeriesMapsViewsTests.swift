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

/// The series' chronology and cross-reference graph beside the semantic map (row L76 of the plan of record from
/// 2026-11-25, #2119): on an iPad the map's window offers *Map*, *Chronology* and *Cross-References*, each view says
/// under it what it draws, and one choice of scope serves the three; on an iPhone the map stays as it is (decision
/// 364).
///
/// ## What it reads
/// The bundled series maps, which draw the whole series with nothing downloaded, so no volume is seeded. The lines under
/// the views are read by their shape, not their numbers, which a release changes: the chronology's *… placed on the day
/// each is dated.*, the graph's *… links between … documents; … of the links stand in footnotes.* Then *Administration*
/// ▸ *John F. Kennedy* scopes the map, and both lines begin *In scope:*: the scope is the map's, read by the two views.
///
/// ## Devices
/// iPad Pro 13-inch (M5), `OS=27.0`, where the map is a window of its own (CW-9a): `testTheViewsBesideTheMap` runs and
/// `testTheIPhoneKeepsTheMapAlone` skips. iPhone 17, `OS=27.0`: the reverse. So one device alone is not the guard. The
/// Mac's half is walked in the check copy, since no UI suite runs on the Mac.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
@MainActor
final class SeriesMapsViewsTests: XCTestCase {

    /// `SemanticMapSpikeView.seriesViewPickerIdentifier`, `SeriesChronologyView.captionIdentifier` and
    /// `SeriesGraphView.captionIdentifier`, repeated because a UI-test target cannot import the app.
    private static let pickerIdentifier = "seriesMaps.viewPicker"
    private static let chronologyCaption = "seriesMaps.chronology.caption"
    private static let graphCaption = "seriesMaps.graph.caption"
    /// `SemanticMapReaderSetsMenu.identifier`'s neighbour, which shows on every map.
    private static let administration = "Administration"
    /// An administration with mapped volumes, as *Administration* names it (`administration-profiles-index.json`).
    private static let kennedy = "John F. Kennedy"
    /// Long: the map and the series maps load lazily, and this Mac is not always quiet.
    private static let patience: TimeInterval = 90

    private var app: XCUIApplication!
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .landscapeLeft
    }

    override func tearDown() async throws {
        // The map is a window on the iPad, which iPadOS restores at the next launch unless it is closed.
        UITestPresentation.dismissAnyPresentation(in: app)
        app?.terminate()
        app = nil
        XCUIDevice.shared.orientation = .portrait
    }

    /// Opens Semantic Analytics, from a restored window or from Browse's Analysis Tools.
    private func openTheMap() throws {
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchArguments = UITestLaunch.arguments(startingOn: .browse)
            + ["-frus.semantic.autoDownloadShards", "<false/>"]
        app.launch()
        let administration = app.buttons[Self.administration].firstMatch
        if !administration.waitForExistence(timeout: 5) {
            try AnalysisToolsMenu.open("Semantic Analytics", in: app, through: navigator)
        }
        XCTAssertTrue(administration.waitForExistence(timeout: Self.patience), """
            The map's controls are not on screen. Buttons: \(buttonLabels())
            """)
    }

    /// *Chronology* and *Cross-References* each draw a view whose line says what it draws; *Administration* ▸ *Kennedy*
    /// scopes both, as it scopes the map.
    func testTheViewsBesideTheMap() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "The views are offered on an iPad and the Mac.")
        try openTheMap()
        keepScreenshot(named: "The map, with the three views offered")

        try choose("Chronology")
        let chronologyLine = app.staticTexts[Self.chronologyCaption].firstMatch
        XCTAssertTrue(chronologyLine.waitForExistence(timeout: Self.patience), """
            The chronology has no line under it. Texts: \(texts())
            """)
        XCTAssertTrue(matches(chronologyLine.label, #"^[0-9,]+ documents placed on the day each is dated\. Not drawn: .+\.$"#),
                      "The chronology's line: \(chronologyLine.label)")
        keepScreenshot(named: "The chronology, the whole series")

        try choose("Cross-References")
        let graphLine = app.staticTexts[Self.graphCaption].firstMatch
        XCTAssertTrue(graphLine.waitForExistence(timeout: Self.patience), "The graph has no line under it. Texts: \(texts())")
        XCTAssertTrue(matches(graphLine.label,
                              #"^[0-9,]+ links between [0-9,]+ documents; [0-9,]+ of the links stand in footnotes\.$"#),
                      "The graph's line: \(graphLine.label)")
        keepScreenshot(named: "The graph, the whole series")

        // One scope for the three: Administration ▸ Kennedy, chosen while the graph is shown.
        let menu = app.buttons[Self.administration].firstMatch
        XCTAssertTrue(menu.waitForExistence(timeout: 10))
        menu.tap()
        let kennedy = app.buttons[Self.kennedy].firstMatch
        XCTAssertTrue(kennedy.waitForExistence(timeout: 10), "Administration has no \(Self.kennedy). Buttons: \(buttonLabels())")
        kennedy.tap()
        let scopedGraph = expectation(for: NSPredicate(format: "label BEGINSWITH %@", "In scope: "), evaluatedWith: graphLine)
        XCTAssertEqual(XCTWaiter().wait(for: [scopedGraph], timeout: Self.patience), .completed,
                       "The graph's line under Kennedy: \(graphLine.label)")
        keepScreenshot(named: "The graph, scoped to Kennedy")

        try choose("Chronology")
        let scopedChronology = expectation(for: NSPredicate(format: "label BEGINSWITH %@", "In scope: "),
                                           evaluatedWith: app.staticTexts[Self.chronologyCaption].firstMatch)
        XCTAssertEqual(XCTWaiter().wait(for: [scopedChronology], timeout: Self.patience), .completed,
                       "The chronology's line under Kennedy: \(texts())")
        keepScreenshot(named: "The chronology, scoped to Kennedy")

        // And back to the map, which keeps the scope.
        try choose("Map")
        XCTAssertTrue(app.staticTexts["semanticMap.scope.caption"].firstMatch.waitForExistence(timeout: Self.patience),
                      "The map lost the scope the views were given. Texts: \(texts())")
    }

    /// On an iPhone the map's window offers no other view.
    func testTheIPhoneKeepsTheMapAlone() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone, "An iPhone's case.")
        XCUIDevice.shared.orientation = .portrait
        try openTheMap()
        XCTAssertFalse(app.segmentedControls[Self.pickerIdentifier].exists, "The iPhone offers the series views")
        XCTAssertFalse(app.buttons["Chronology"].exists, "The iPhone offers the chronology")
        keepScreenshot(named: "The iPhone's map")
    }

    /// Picks one of the three in the window's segmented control.
    private func choose(_ name: String) throws {
        let picker = app.segmentedControls[Self.pickerIdentifier].firstMatch
        XCTAssertTrue(picker.waitForExistence(timeout: Self.patience), """
            The map's window offers no Map, Chronology and Cross-References. Buttons: \(buttonLabels())
            """)
        let segment = picker.buttons[name].firstMatch
        XCTAssertTrue(segment.waitForExistence(timeout: 10), "The picker has no \(name). Buttons: \(buttonLabels())")
        segment.tap()
    }

    /// Whether a label matches a pattern whole.
    private func matches(_ label: String, _ pattern: String) -> Bool {
        label.range(of: pattern, options: .regularExpression) != nil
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
