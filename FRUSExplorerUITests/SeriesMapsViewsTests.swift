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
/// 368).
///
/// ## What it reads
/// The bundled series maps, which draw the whole series with nothing downloaded, so no volume is seeded. The lines under
/// the views are read by their shape, not their numbers, which a release changes: the chronology's *… placed on the day
/// each is dated.*, the graph's *… links between … documents; … of the links stand in footnotes.* Then *Administration*
/// ▸ *John F. Kennedy* scopes the map, and both lines begin *In scope:*: the scope is the map's, read by the two views.
///
/// ## What a tap selects (row L79)
/// A tap on the strip of the latest decade wholly on screen opens the day's card, and a tap at the graph's centre the
/// document's card with its first hop; at the end the day's card opens Analytics' Chronology, found by its two compact
/// date pickers. On both devices the map opens on the card of a document in a cluster, revealed by the seam
/// `FRUS_UI_TEST_SEMANTIC_MAP_FOCUS`, whose *Show Cluster in Browse* opens the document's cluster on Browse's Semantic
/// Clusters axis, found by its page's identifier, after the map closes. A view is chosen by its segment, and the
/// segment's selection is waited for, since a tap as the map draws its first frames can be lost.
///
/// ## Devices
/// iPad Pro 13-inch (M5), `OS=27.2`, where the map is a window of its own (CW-9a): `testTheViewsBesideTheMap` runs and
/// `testTheIPhoneKeepsTheMapAlone` skips; under 27.0 `backboardd` aborted as the map's window opened (#1620). iPhone
/// 17, `OS=27.0`: the reverse. So one device alone is not the guard. `testTheMapCardOpensItsClusterInBrowse` runs on
/// both. The Mac's half is walked in the check copy, since no UI suite runs on the Mac.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
///   1.1 — 2026-12-01 (row L79): the day's card and the document's card, Chronology from the day's card, and the map
///          card's way to the document's cluster in Browse
///   1.2 — 2026-12-01 (row L79): a view's segment is tapped until it is selected, three times at most, after a tap
///          lost in L79's landing set; the head says where each tap goes and which iPad runtime the suite needs
///   1.4 — 2026-12-03 (row L95): the owner's EditableContent review names the views *Meaning*, *Timeline* and
///          *Cross-References*, and gives each header its title; the suite picks and reads them by those words
///   1.3 — 2026-12-03 (row L93): the window is *Series Maps* and its map *Language*; each map's header names it and
///          says what it is drawn from, the two editorial lines by their shape, and the model's warning shows on
///          *Language* alone (the owner's answer 146)
@MainActor
final class SeriesMapsViewsTests: XCTestCase {

    /// `SemanticMapSpikeView.seriesViewPickerIdentifier`, `SeriesChronologyView.captionIdentifier` and
    /// `SeriesGraphView.captionIdentifier`, repeated because a UI-test target cannot import the app.
    private static let pickerIdentifier = "seriesMaps.viewPicker"
    private static let chronologyCaption = "seriesMaps.chronology.caption"
    private static let graphCaption = "seriesMaps.graph.caption"
    /// `SeriesGraphView.identifier`, `SeriesDayCard`'s and `SeriesDocumentCard`'s, and `SeriesDayCard.chronologyIdentifier`.
    private static let graph = "seriesMaps.graph"
    /// `SeriesChronologyView.identifier`.
    private static let chronology = "seriesMaps.chronology"
    /// `UITestBrowseSeams.semanticMapFocusKey`: the map opens revealing the first document in a cluster.
    private static let mapFocusSeam = "FRUS_UI_TEST_SEMANTIC_MAP_FOCUS"
    private static let dayCard = "seriesMaps.dayCard"
    private static let documentCard = "seriesMaps.documentCard"
    private static let dayCardChronology = "seriesMaps.dayCard.chronology"
    /// `SemanticMapSpikeView.showClusterInBrowseIdentifier` and `ClusterDocumentsView.identifier`.
    private static let showClusterInBrowse = "semanticMap.selection.clusterInBrowse"
    private static let clusterPage = "browser.clusters.documents"
    /// `SemanticMapReaderSetsMenu.identifier`'s neighbour, which shows on every map.
    private static let administration = "Administration"
    /// An administration with mapped volumes, as *Administration* names it (`administration-profiles-index.json`).
    private static let kennedy = "John F. Kennedy"
    /// *Meaning*'s title in its header (L93; the owner's words since L95's EditableContent review).
    private static let languageTitle = "A model’s reading of the series"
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

    /// Opens Series Maps, from a restored window or from Browse's Analysis Tools.
    private func openTheMap(environment: [String: String] = [:]) throws {
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        for (key, value) in environment { app.launchEnvironment[key] = value }
        app.launchArguments = UITestLaunch.arguments(startingOn: .browse)
            + ["-frus.semantic.autoDownloadShards", "<false/>"]
        app.launch()
        let administration = app.buttons[Self.administration].firstMatch
        if !administration.waitForExistence(timeout: 5) {
            try AnalysisToolsMenu.open("Series Maps", in: app, through: navigator)
        }
        XCTAssertTrue(administration.waitForExistence(timeout: Self.patience), """
            The map's controls are not on screen. Buttons: \(buttonLabels())
            """)
    }

    /// *Timeline* and *Cross-References* each draw a view whose line says what it draws; *Administration* ▸ *Kennedy*
    /// scopes both, as it scopes the map.
    func testTheViewsBesideTheMap() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "The views are offered on an iPad and the Mac.")
        try openTheMap()
        keepScreenshot(named: "The map, with the three views offered")
        // L93: *Meaning*'s header names the map and carries the model's warning, whole or folded.
        XCTAssertTrue(app.staticTexts[Self.languageTitle].firstMatch.waitForExistence(timeout: 10) || showsWarning(),
                      "Meaning's header is missing. Texts: \(texts())")
        XCTAssertTrue(showsWarning(), "Meaning carries no warning that a model reads the series. Texts: \(texts())")

        try choose("Timeline")
        // L93: the chronology's own header, its line counted from the bundled index once it is read, and no warning.
        try expectHeader(title: "A timeline of the entire series",
                         line: #"^Every document on the day the editors dated it\. [0-9,]+ dated only to a span are counted, not drawn\.$"#)
        let chronologyLine = app.staticTexts[Self.chronologyCaption].firstMatch
        XCTAssertTrue(chronologyLine.waitForExistence(timeout: Self.patience), """
            The chronology has no line under it. Texts: \(texts())
            """)
        XCTAssertTrue(matches(chronologyLine.label, #"^[0-9,]+ documents placed on the day each is dated\. Not drawn: .+\.$"#),
                      "The chronology's line: \(chronologyLine.label)")
        keepScreenshot(named: "The chronology, the whole series")

        // L79: a tap on a decade's strip picks a day. The strips scroll, and a row below the view's edge is in the tree
        // where a tap does not reach it (measured: the 1940s' row at y 866 under a view ending at 823), so the tap goes
        // to the latest decade wholly on screen, a later decade being busier, two thirds along its strip.
        let area = element(Self.chronology).frame
        let rows = app.descendants(matching: .any).matching(NSPredicate(format: "label MATCHES %@", "^[0-9]{4}s: .*"))
        let shown = rows.allElementsBoundByIndex.filter { $0.frame.minY >= area.minY && $0.frame.maxY <= area.maxY - 24 }
        let decade = try XCTUnwrap(shown.last, "No decade's row is wholly on screen. Texts: \(texts())")
        decade.coordinate(withNormalizedOffset: CGVector(dx: 0.66, dy: 0.8)).tap()
        XCTAssertTrue(element(Self.dayCard).waitForExistence(timeout: 30), "A tap on \(decade.label) opened no day's card.")
        XCTAssertTrue(element(Self.dayCardChronology).exists, "The day's card offers no Chronology.")
        keepScreenshot(named: "The chronology's day card")

        try choose("Cross-References")
        try expectHeader(title: "The entire series’ cross-references",
                         line: #"^Every citation the editors printed from one document to another; [0-9,]+ of [0-9,]+ are in footnotes\.$"#)
        let graphLine = app.staticTexts[Self.graphCaption].firstMatch
        XCTAssertTrue(graphLine.waitForExistence(timeout: Self.patience), "The graph has no line under it. Texts: \(texts())")
        XCTAssertTrue(matches(graphLine.label,
                              #"^[0-9,]+ links between [0-9,]+ documents; [0-9,]+ of the links stand in footnotes\.$"#),
                      "The graph's line: \(graphLine.label)")
        keepScreenshot(named: "The graph, the whole series")

        // L79: a tap at the graph's centre, the central web, picks a document, and its card lists its first hop.
        let graph = element(Self.graph)
        XCTAssertTrue(graph.waitForExistence(timeout: 10))
        graph.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)).tap()
        XCTAssertTrue(element(Self.documentCard).waitForExistence(timeout: 30), "A tap on the graph opened no card.")
        let cites = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Cites ")).firstMatch
        let citedBy = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Cited by ")).firstMatch
        XCTAssertTrue(cites.exists && citedBy.exists, "The document's card lists no first hop. Texts: \(texts())")
        keepScreenshot(named: "The graph's document card")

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

        try choose("Timeline")
        let scopedChronology = expectation(for: NSPredicate(format: "label BEGINSWITH %@", "In scope: "),
                                           evaluatedWith: app.staticTexts[Self.chronologyCaption].firstMatch)
        XCTAssertEqual(XCTWaiter().wait(for: [scopedChronology], timeout: Self.patience), .completed,
                       "The chronology's line under Kennedy: \(texts())")
        keepScreenshot(named: "The chronology, scoped to Kennedy")

        // And back to the map, which keeps the scope.
        try choose("Meaning")
        XCTAssertTrue(app.staticTexts["semanticMap.scope.caption"].firstMatch.waitForExistence(timeout: Self.patience),
                      "The map lost the scope the views were given. Texts: \(texts())")

        // L79: the day's card is the chronology's still, and opens Analytics' Chronology around its day; the map's window
        // closes for it, and Chronology shows its range in its two compact date pickers.
        try choose("Timeline")
        let chronology = element(Self.dayCardChronology)
        XCTAssertTrue(chronology.waitForExistence(timeout: 30), "The day's card did not stay. Texts: \(texts())")
        chronology.tap()
        // Chronology's From and To: a second date picker is on screen only once it has opened.
        XCTAssertTrue(app.datePickers.element(boundBy: 1).waitForExistence(timeout: Self.patience),
                      "Chronology did not open from the day's card. Buttons: \(buttonLabels())")
        keepScreenshot(named: "Chronology around the day")
    }

    /// The map's card opens its document's cluster on Browse's Semantic Clusters axis (row L79), on an iPad, where the
    /// map is a window and closes for it, and on an iPhone, where it is a sheet.
    func testTheMapCardOpensItsClusterInBrowse() throws {
        // On an iPhone in landscape the map's header and controls fill the screen's height and the canvas draws no
        // frame (measured: "0 frames presented"), so the iPhone stands upright, where the card has room.
        if UIDevice.current.userInterfaceIdiom == .phone { XCUIDevice.shared.orientation = .portrait }
        // The seam reveals the first document the bundled map places in a cluster, as a document's rail reveals one: a
        // tap selects the nearest document, and nine taps across the map's middle all found one between regions.
        try openTheMap(environment: [Self.mapFocusSeam: "clustered"])
        // Typed queries: on the iPad, with the map's window and the main one, an any-typed query of the whole app took
        // 16 s a check and timed out evaluating (measured).
        let button = app.buttons[Self.showClusterInBrowse].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: Self.patience), """
            The revealed document's card offers no cluster. A document's card shown: \
            \(app.buttons["Axis: from here"].exists). Texts: \(texts())
            """)
        keepScreenshot(named: "The map's card, with its cluster")
        button.tap()
        XCTAssertTrue(app.collectionViews[Self.clusterPage].firstMatch.waitForExistence(timeout: Self.patience), """
            Browse did not open the cluster's page. Bars: \(app.navigationBars.allElementsBoundByIndex.map(\.identifier))
            """)
        keepScreenshot(named: "The cluster's page in Browse")
    }

    /// On an iPhone the map's window offers no other view.
    func testTheIPhoneKeepsTheMapAlone() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone, "An iPhone's case.")
        XCUIDevice.shared.orientation = .portrait
        try openTheMap()
        XCTAssertFalse(app.segmentedControls[Self.pickerIdentifier].exists, "The iPhone offers the series views")
        XCTAssertFalse(app.buttons["Timeline"].exists, "The iPhone offers the timeline")
        // L93: the iPhone's one map carries *Meaning*'s header and its warning.
        XCTAssertTrue(showsWarning(timeout: 10), "The iPhone's map carries no warning. Texts: \(texts())")
        keepScreenshot(named: "The iPhone's map")
    }

    /// Picks one of the three in the window's segmented control, and waits until its segment is selected.
    private func choose(_ name: String) throws {
        let picker = app.segmentedControls[Self.pickerIdentifier].firstMatch
        XCTAssertTrue(picker.waitForExistence(timeout: Self.patience), """
            The map's window offers no Meaning, Timeline and Cross-References. Buttons: \(buttonLabels())
            """)
        let segment = picker.buttons[name].firstMatch
        XCTAssertTrue(segment.waitForExistence(timeout: 10), "The picker has no \(name). Buttons: \(buttonLabels())")
        // A tap as the map draws its first frames can be lost. In L79's landing set (the iPad under iOS 27.2,
        // 2026-12-01) the tap on Chronology landed as the map's regions took their colours, and Map (Language since L93)
        // stayed selected
        // until the wait for the chronology's line ran out; the run's recording shows both. So the segment's selection
        // is the signal, and a lost tap is tapped again, three times at most, as `VolumeAnnotationsSectionTests` does.
        var taps = 0
        while !segment.isSelected && taps < 3 {
            segment.tap()
            taps += 1
            _ = waitUntil(timeout: 10) { segment.isSelected }
        }
        XCTAssertTrue(segment.isSelected, "\(name) is not selected after \(taps) taps on it. Buttons: \(buttonLabels())")
    }

    /// Whether *Meaning*'s warning that a model reads the series shows (L93): its line, a static text, or the header
    /// folded to it, a button. Two typed queries, since an any-typed one of the iPad's whole app took 16 s (above).
    private func showsWarning(timeout: TimeInterval = 0) -> Bool {
        let starts = NSPredicate(format: "label BEGINSWITH %@", "Experimental")
        let line = app.staticTexts.matching(starts).firstMatch
        let folded = app.buttons.matching(starts).firstMatch
        return (timeout > 0 ? line.waitForExistence(timeout: timeout) : line.exists) || folded.exists
    }

    /// Checks the shown map's header (L93): its title, its line by its shape, and no model's warning, which is
    /// *Meaning*'s alone. The line's counts come from the bundled index, read when the map is first shown.
    private func expectHeader(title: String, line pattern: String) throws {
        XCTAssertTrue(app.staticTexts[title].firstMatch.waitForExistence(timeout: Self.patience),
                      "The header does not name \(title). Texts: \(texts())")
        let line = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", pattern)).firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: Self.patience),
                      "The header's line under \(title) does not read as it should. Texts: \(texts())")
        XCTAssertFalse(showsWarning(), "The model's warning shows under \(title). Texts: \(texts())")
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

    /// The element with an identifier, of any type.
    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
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
