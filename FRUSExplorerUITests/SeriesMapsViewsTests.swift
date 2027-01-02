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
/// 2026-11-25, #2119): the map's window offers *Meaning*, *Timeline* and *Cross-References*, each view says under it
/// what it draws, and one choice of scope serves the three. On an iPad and the Mac since L76, and on an iPhone since
/// L100 (the owner's answer 178), where the three are a menu and the cards keep part of the view in sight.
///
/// ## What it reads
/// The bundled series maps, which draw the whole series with nothing downloaded, so no volume is seeded. The lines under
/// the views are read by their shape, not their numbers, which a release changes: the chronology's *The timeline draws …
/// documents, each on the day it is dated.*, the graph's *The graph draws … links between … documents.* Then *Administration*
/// ▸ *John F. Kennedy* scopes the map, and both lines begin *In scope:*: the scope is the map's, read by the two views.
///
/// ## What a tap selects (row L79)
/// A tap on the strip of the latest decade wholly on screen opens the day's card, and a tap at the graph's centre the
/// document's card with its first hop; at the end the day's card opens Analytics' Chronology, found by its two compact
/// date pickers. On both devices the map opens on the card of a document in a cluster, revealed by the seam
/// `FRUS_UI_TEST_SEMANTIC_MAP_FOCUS`, whose *Show Cluster in Browse* opens the document's cluster on Browse's Semantic
/// Clusters axis, found by its page's identifier, after the map closes. A view is chosen by its segment, or on an
/// iPhone its menu's item (`SeriesMapsPicker`), and the choice is waited for, since a tap as the map draws its first
/// frames can be lost.
///
/// ## At a compact width (row L100)
/// On an iPhone (the owner's answer 178), and in an iPad window narrowed to an iPhone's width (answer 179), the picker
/// is a menu, not segments, and the day's card and the document's card each leave part of their view above them. On an
/// iPhone the document card's *Cross-Reference Graph* opens the graph in a sheet over the map, whose Done returns to
/// the card, where until L100 it opened a window, which a phone does not open.
/// `testANarrowedIPadWindowLaysTheViewsOutAsAnIPhone` narrows the map's window by its corner grip (`WindowedAppsGrip`),
/// and widens it again, its segments back on the view chosen while it was narrow.
///
/// ## A range of dates (row L179)
/// `testARangeOfDatesScopesTheThreeMaps` opens *Dates* beside *Administration*, chooses October 16 and October 28, 1962,
/// in the two pickers' calendars, as a reader does, and reads the range on the three maps: the line under the controls,
/// by its shape and not its counts, Timeline scrolled to the 1960s, and *Clear Dates*, which brings the whole series back.
/// *Dates* stands in *Administration*'s row on an iPhone, which has no room for one more. No device skips it.
///
/// ## The map's share of the page (row L189, #2380)
/// `testEveryMapHasRoomAtTheLargestTextSize` and `testAnIPhoneHeldSidewaysKeepsRoomForEachMap` require each map to keep a
/// third of the page, the header over it and what stands under it folded to a line each where the page is short, and open
/// both lines' sheets as a reader does. *Meaning*'s map is measured by its DEBUG readout (`semanticMap.debug.surface`), and
/// the other two by their own elements. On an iPhone SE the header is a line at every text size (`expectHeader`).
///
/// ## A slice's way back (row L189, #2393)
/// `testASliceKeepsItsWayBackUnderItOnAnIPhone` draws a slice from two documents' cards, as a reader does, and requires
/// *Back to the map* under it and no card over it.
///
/// ## One kind of source (row L217)
/// `testOneKindOfSourceIsShownAlone` colors the map by *Provenance*, chooses *Presidential and Other Libraries* in the menu beside it, and
/// reads the kind in the key's place, by the shape of its count. *Timeline* and *Cross-References* then draw a scope, and *All
/// Sources* brings the whole key back. No device skips it, nor `testOneKindOfSourceLeavesTheMapItsRoomAtTheLargestTextSize`, which reads
/// the map's share of the page with that menu on it.
///
/// ## Devices
/// iPad Pro 13-inch (M5), `OS=27.2`, in Windowed Apps, where the map is a window of its own (CW-9a) and a window
/// narrows; under 27.0 `backboardd` aborted as the map's window opened (#1620). iPhone 17, `OS=27.0`, and the iPhone SE
/// (3rd generation), the narrowest, where the iPhone's half runs. On the iPad seven of the nine tests run, each alone on a
/// fresh boot, and the iPhone's two, held sideways and with a slice, skip; on an iPhone the narrowed window's case skips.
/// The Mac's half is walked in the check copy, since no UI suite runs on the Mac.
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
///   1.5 — 2026-12-04 (row L100): the views on an iPhone too (the owner's answer 178): `testTheViewsBesideTheMap` runs
///          on both devices, with the iPhone's menu, cards and graph sheet, where `testTheIPhoneKeepsTheMapAlone` held
///          the iPhone to the map; `testANarrowedIPadWindowLaysTheViewsOutAsAnIPhone`, an iPad window narrowed laid out
///          as an iPhone (answer 179); a map is chosen through `SeriesMapsPicker`; the frames the record measures are
///          printed; and at a compact width each card is laid out whole, its list as tall as its rows
///          (`assertTheCardIsWhole`)
///   1.6 — 2026-12-05 (row L100, the owner's question): each map's header stands directly under the bar
///          (`expectTheHeaderUnderTheBar`), where a large title's band, empty, had stood over it; the header read
///          from one snapshot
///   1.7 — 2026-12-17 (row L137, #2245): a decade's row is tapped at its strip's middle, 34 points under the row's
///          top, since its line moved under the strip (`openADaysCard`)
///   1.8 — 2026-12-18 (row L147, the owner's answer 676): a header must begin below the bar as well as close under
///          it, and the cluster case reads Meaning's with the document's card shown, where on an iPhone it rose under
///          the bar (`expectTheHeaderUnderTheBar`)
///   1.9 — 2026-12-23 (row L176, the owner's answer 831): the lines under the views and the two editorial headers in their
///          new words, and the map's line under a president's term whole on an iPhone (`expectTheScopeLineWhole`)
///   1.10 — 2026-12-25 (row L179, the owner's answer 757): a range of dates over the three maps, chosen in the pickers'
///          calendars (`testARangeOfDatesScopesTheThreeMaps`)
///   1.11 — 2026-12-25 (R14): under iPadOS 26 the tap that closes a calendar closes *Dates* with it, and the case opens it
///          again; and the panel's words are read against their ground
///   1.12 — 2026-12-25 (R14, the owner's answer 901): the three maps at the largest text size
///          (`testEveryMapHasRoomAtTheLargestTextSize`)
///   1.13 — 2026-12-28 (row L189, #2380, #2393): each map keeps a third of the page at that size and on an iPhone held
///          sideways (`testAnIPhoneHeldSidewaysKeepsRoomForEachMap`), and a slice's way back is under it on an iPhone
///          (`testASliceKeepsItsWayBackUnderItOnAnIPhone`)
///   1.14 — 2026-12-29 (row L189): the timeline's strips found where its line is folded away (`timelineStrips`), and
///          *Administration*'s menu swiped up where it opens downward; a sheet's line is told from the same words on the page
///   1.15 — 2026-12-31 (row L217, the owner's answer 1126): one kind of source shown alone (`testOneKindOfSourceIsShownAlone`), and the map's
///          third of the page with its menu there, which the case for the largest text size never had on (#2380)
@MainActor
final class SeriesMapsViewsTests: XCTestCase {

    /// `SeriesChronologyView.captionIdentifier` and `SeriesGraphView.captionIdentifier`, repeated because a UI-test
    /// target cannot import the app.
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
    /// `SeriesDocumentCard.graphIdentifier`.
    private static let documentCardGraph = "seriesMaps.documentCard.graph"
    /// The cross-reference graph's title in its bar (`graph.title`), which names its sheet on an iPhone.
    private static let graphSheetTitle = "Cross-References"
    /// The least height a view keeps at a compact width with its card open under it, in points (row L100): the
    /// timeline's scroll, or the graph above its line. Measured on 2026-12-05 with the cards the suite opens, each laid
    /// out whole (`e559bfa1`): on the iPhone SE (3rd generation) 176.5 and 107, on the iPhone 17 308.7 and 238.7, the
    /// SE's day's card listing one document and its document's card 76 points of rows under the warning that the
    /// volume is not on the device. A list at its cap, 96 points, would leave the SE's timeline about 95 and its graph
    /// about 87.
    private static let leastViewBesideACard: CGFloat = 80
    /// The most space the bar's picker may leave above the shown map's header, in points, to the header's content (row
    /// L100): less than a large title's band, 52 points, which a bar whose principal item is set kept under itself,
    /// empty, until the bar's title was made inline. With the band the iPhone 17 left 78.7 (L100's gap run), its
    /// header's inset and the bar's foot, about 27, and the band.
    private static let mostSpaceAboveTheHeader: CGFloat = 52
    /// The tallest a card's list stands at a compact width, in points: `SeriesCardListHeight.compact`, about four rows
    /// of the lists' caption, repeated because a UI-test target cannot import the app (row L100). A list whose rows
    /// need less is as tall as its rows.
    private static let compactListCap: CGFloat = 96
    /// `SeriesCardListHeight.rowsReadoutIdentifier`: in a DEBUG build, an element over a card's list whose frame is the
    /// list's and whose value is its rows' height (row L100).
    private static let cardRowsReadout = "seriesMaps.debug.cardRows"
    /// The administrations as *Administration* names them, oldest first (`administration-profiles-index.json`), by
    /// which its open menu's list is found wherever it is scrolled (row L100).
    private static let presidents = [
        "Abraham Lincoln", "Andrew Johnson", "Ulysses S. Grant", "Rutherford B. Hayes", "James A. Garfield",
        "Chester A. Arthur", "Grover Cleveland", "Benjamin Harrison", "William McKinley", "Theodore Roosevelt",
        "William H. Taft", "Woodrow Wilson", "Warren G. Harding", "Calvin Coolidge", "Herbert Hoover",
        "Franklin D. Roosevelt", "Harry S. Truman", "Dwight D. Eisenhower", "John F. Kennedy", "Lyndon B. Johnson",
        "Richard M. Nixon", "Gerald R. Ford", "Jimmy Carter", "Ronald Reagan", "George H. W. Bush",
        "William J. Clinton", "George W. Bush", "Barack Obama", "Donald J. Trump", "Joseph R. Biden Jr."
    ]
    /// `SemanticMapSpikeView.showClusterInBrowseIdentifier` and `ClusterDocumentsView.identifier`.
    private static let showClusterInBrowse = "semanticMap.selection.clusterInBrowse"
    private static let clusterPage = "browser.clusters.documents"
    /// `SemanticMapReaderSetsMenu.identifier`'s neighbour, which shows on every map.
    private static let administration = "Administration"
    /// An administration with mapped volumes, as *Administration* names it (`administration-profiles-index.json`).
    private static let kennedy = "John F. Kennedy"
    /// `SemanticMapSpikeView.datesButtonIdentifier`, and `SemanticMapDatesPicker`'s two pickers and its way back.
    private static let dates = "semanticMap.scope.dates"
    private static let firstDay = "semanticMap.dates.first"
    private static let lastDay = "semanticMap.dates.last"
    private static let clearDates = "semanticMap.dates.clear"
    /// `SemanticMapSpikeView.scopeCaptionIdentifier`: the line that says what a scope holds.
    private static let scopeCaption = "semanticMap.scope.caption"
    /// `SemanticMapSpikeView.controlsLineIdentifier`: the line that what stands under a map folds to (row L189).
    private static let controlsLine = "seriesMaps.controlsLine"
    /// `SemanticMapSpikeView.surfaceReadoutIdentifier`: in a DEBUG build, an element as large as *Meaning*'s map (row L189).
    private static let mapSurface = "semanticMap.debug.surface"
    /// `SemanticMapSpikeView.cameraReadoutIdentifier`, a DEBUG build's alone.
    private static let mapCamera = "semanticMap.debug.camera"
    /// `SemanticMapZoomButton.identifier` (row L189).
    private static let zoomButton = "semanticMap.gathering.zoom"
    /// `SemanticMapSpikeView.lensIdentifier`, and `SemanticMapKindMenu`'s menu and key (row L217).
    private static let lens = "semanticMap.lens.picker"
    private static let kinds = "semanticMap.kinds"
    private static let kindKey = "semanticMap.kinds.key"
    /// The three maps by their names in the picker, with the kind each header's identifier ends with.
    private static let maps = [("Meaning", "map"), ("Timeline", "chronology"), ("Cross-References", "crossReferences")]
    /// *Meaning*'s title in its header (L93; the owner's words since L95's EditableContent review).
    private static let languageTitle = "A model’s reading of the series"
    /// Long: the map and the series maps load lazily, and this Mac is not always quiet.
    private static let patience: TimeInterval = 90

    /// How fast a window's corner grip is dragged, in points a second: `RailAtCompactWidthTests`' middle speed. A fast
    /// corner drag has crashed the simulator's `backboardd` (row L100).
    private static let gripSpeed: CGFloat = 900

    private var app: XCUIApplication!
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }
    /// Whether the map's window is narrowed, so that `tearDown` widens it before any later case meets it (row L100).
    private var narrowedMapWindow = false

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .landscapeLeft
    }

    override func tearDown() async throws {
        // L100: a map's window left narrow by a failure is widened first, since iPadOS opens it again at its last size.
        // Found by its header, which it draws with a picker or with none, as on the code before L100.
        if narrowedMapWindow, let app, app.state == .runningForeground, let window = SeriesMapsPicker.window(in: app) {
            widenTheMapWindow(from: window.frame)
        }
        narrowedMapWindow = false
        // The map is a window on the iPad, which iPadOS restores at the next launch unless it is closed.
        UITestPresentation.dismissAnyPresentation(in: app)
        app?.terminate()
        app = nil
        XCUIDevice.shared.orientation = .portrait
    }

    /// Opens Series Maps, from a restored window or from Browse's Analysis Tools.
    /// - Parameters:
    ///   - environment: What the launch is told beside.
    ///   - contentSizeCategory: The text size to launch at, or `nil` for the simulator's own.
    private func openTheMap(environment: [String: String] = [:], contentSizeCategory: String? = nil) throws {
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        for (key, value) in environment { app.launchEnvironment[key] = value }
        app.launchArguments = UITestLaunch.arguments(startingOn: .browse, contentSizeCategory: contentSizeCategory)
            + ["-frus.semantic.autoDownloadShards", "<false/>"]
        app.launch()
        // What stands under a map, or at the largest text sizes the line it folds to (row L189).
        let controls = app.buttons.matching(NSPredicate(format: "label == %@ OR identifier == %@", Self.administration,
                                                        Self.controlsLine)).firstMatch
        if !controls.waitForExistence(timeout: 5) {
            try AnalysisToolsMenu.open("Series Maps", in: app, through: navigator)
        }
        XCTAssertTrue(controls.waitForExistence(timeout: Self.patience), """
            The map's controls are not on screen. Buttons: \(buttonLabels())
            """)
    }

    /// *Timeline* and *Cross-References* each draw a view whose line says what it draws; *Administration* ▸ *Kennedy*
    /// scopes both, as it scopes the map. On both devices since L100; on an iPhone, upright, the picker is a menu, each
    /// card stands under its view in the controls' place, and the document's graph opens in a sheet.
    func testTheViewsBesideTheMap() throws {
        // An iPhone is held upright here, where every control is on the page. `testAnIPhoneHeldSidewaysKeepsRoomForEachMap`
        // turns it.
        if isPhone { XCUIDevice.shared.orientation = .portrait }
        try openTheMap()
        keepScreenshot(named: "The map, with the three views offered")
        // L93: *Meaning*'s header names the map and carries the model's warning, whole or folded.
        XCTAssertTrue(app.staticTexts[Self.languageTitle].firstMatch.waitForExistence(timeout: 10) || showsWarning(),
                      "Meaning's header is missing. Texts: \(texts())")
        XCTAssertTrue(showsWarning(), "Meaning carries no warning that a model reads the series. Texts: \(texts())")
        // L100: a compact width's picker is a menu, its three segments too wide for the bar; a regular width's is not.
        XCTAssertEqual(SeriesMapsPicker.isMenu(in: app), isPhone, """
            The picker is \(isPhone ? "not a menu" : "a menu") on \(isPhone ? "an iPhone" : "an iPad"). \
            Buttons: \(buttonLabels())
            """)
        try expectTheHeaderUnderTheBar("map")

        try choose("Timeline")
        // L93: the chronology's own header, whose line says which documents are drawn (row L176), and no warning.
        try expectHeader(title: "A timeline of the entire series",
                         line: #"^Each document is on the day the editors dated it, if that’s a single day from 1860 on\.$"#)
        try expectTheHeaderUnderTheBar("chronology")
        let chronologyLine = app.staticTexts[Self.chronologyCaption].firstMatch
        XCTAssertTrue(chronologyLine.waitForExistence(timeout: Self.patience), """
            The chronology has no line under it. Texts: \(texts())
            """)
        XCTAssertTrue(matches(chronologyLine.label, #"^The timeline draws [0-9,]+ documents, each on the day it is dated\. It leaves out .+\.$"#),
                      "The chronology's line: \(chronologyLine.label)")
        keepScreenshot(named: "The chronology, the whole series")
        try openADaysCard(compact: isPhone)

        try choose("Cross-References")
        try expectHeader(title: "The entire series’ cross-references",
                         line: #"^Each line joins a document to another that it cites, where the citation is a link in the published volume\. A citation printed without a link isn’t drawn\.$"#)
        try expectTheHeaderUnderTheBar("crossReferences")
        let graphLine = app.staticTexts[Self.graphCaption].firstMatch
        XCTAssertTrue(graphLine.waitForExistence(timeout: Self.patience), "The graph has no line under it. Texts: \(texts())")
        XCTAssertTrue(matches(graphLine.label,
                              #"^The graph draws [0-9,]+ links between [0-9,]+ documents\. Of these links, [0-9,]+ are in footnotes\.$"#),
                      "The graph's line: \(graphLine.label)")
        keepScreenshot(named: "The graph, the whole series")
        try openADocumentsCard(compact: isPhone)
        if isPhone {
            // L100: on a phone the document's graph opens in a sheet over the map, where a window was asked for and a
            // phone opens none; the sheet's Done returns to the map and its card.
            let graphButton = element(Self.documentCardGraph)
            XCTAssertTrue(graphButton.waitForExistence(timeout: 10), "The document's card offers no graph.")
            graphButton.tap()
            let sheet = app.navigationBars[Self.graphSheetTitle].firstMatch
            XCTAssertTrue(sheet.waitForExistence(timeout: Self.patience), """
                The card's Cross-Reference Graph opened nothing. Bars: \
                \(app.navigationBars.allElementsBoundByIndex.map(\.identifier))
                """)
            keepScreenshot(named: "The document's cross-reference graph, in a sheet over the map")
            sheet.buttons["Done"].firstMatch.tap()
            XCTAssertTrue(waitUntil(timeout: 30) { !sheet.exists } && element(Self.documentCard).exists,
                          "The graph's Done did not return to the map's card. Texts: \(texts())")
            // The card stands in the controls' place until it is closed.
            closeTheCard(Self.documentCard)
        }

        // One scope for the three: Administration ▸ Kennedy, chosen while the graph is shown.
        let menu = app.buttons[Self.administration].firstMatch
        XCTAssertTrue(menu.waitForExistence(timeout: 10))
        menu.tap()
        let kennedy = app.buttons[Self.kennedy].firstMatch
        XCTAssertTrue(revealInAdministrationMenu(kennedy),
                      "Administration has no \(Self.kennedy). Buttons: \(buttonLabels())")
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
        if isPhone { expectTheScopeLineWhole() }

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

    /// An iPad window narrowed to an iPhone's width lays the views out as an iPhone does (row L100, the owner's answer
    /// 179): the picker a menu, and each card under its view in the controls' place; widened again, the window offers
    /// the segments, on the view chosen while it was narrow. The map's window is narrowed by its corner grip to its
    /// least width, which iPadOS centres (`WindowedAppsGrip`, as `RailAtCompactWidthTests` narrows the main window), so
    /// the case needs Windowed Apps (Settings ▸ Multitasking & Gestures) and skips, naming the setting, where the
    /// window does not narrow. It skips on an iPhone, whose window is not narrowed: `testTheViewsBesideTheMap` reads
    /// the iPhone's layout.
    func testANarrowedIPadWindowLaysTheViewsOutAsAnIPhone() throws {
        guard !isPhone else {
            throw XCTSkip("An iPhone's window does not narrow; testTheViewsBesideTheMap reads the iPhone's layout.")
        }
        try openTheMap()
        let wide = mapWindowFrame(picker: .segmentedControl)
        XCTAssertFalse(wide.isEmpty, "No window holds the map's segments. Buttons: \(buttonLabels())")
        narrowedMapWindow = true
        WindowedAppsGrip.drag(from: wide, to: CGPoint(x: wide.minX + 120, y: wide.maxY - WindowedAppsGrip.inset),
                              speed: Self.gripSpeed)
        guard waitUntil(timeout: 15, { SeriesMapsPicker.isMenu(in: app) == true }) else {
            let after = mapWindowFrame(picker: .segmentedControl)
            if !after.isEmpty, after.width >= wide.width - 1 {
                narrowedMapWindow = false
                throw XCTSkip("""
                    Series Maps' window did not narrow from \(Int(wide.width)) points: run the iPad in Windowed Apps \
                    (Settings ▸ Multitasking & Gestures).
                    """)
            }
            XCTFail("""
                Series Maps' window, narrowed from \(Int(wide.width)) points, offers no menu of its views: segments \
                \(after). Buttons: \(buttonLabels())
                """)
            return
        }
        let narrow = mapWindowFrame(picker: .button)
        print("[SeriesMapsViewsTests] the map's window narrowed from \(wide) to \(narrow)")
        keepScreenshot(named: "The map in a narrowed window, its views in a menu")

        try choose("Timeline")
        try openADaysCard(compact: true)
        try choose("Cross-References")
        try openADocumentsCard(compact: true)

        // Widened again, the window offers the segments, on the view it showed while narrow (decision 480).
        widenTheMapWindow(from: narrow)
        XCTAssertTrue(waitUntil(timeout: 15) { SeriesMapsPicker.isMenu(in: app) == false }, """
            The widened window still offers its views in a menu: \(mapWindowFrame(picker: .button)). \
            Buttons: \(buttonLabels())
            """)
        narrowedMapWindow = false
        let segment = app.segmentedControls[SeriesMapsPicker.identifier].firstMatch
            .buttons["Cross-References"].firstMatch
        XCTAssertTrue(segment.isSelected,
                      "The widened window left the view chosen while narrow. Buttons: \(buttonLabels())")
        print("[SeriesMapsViewsTests] the map's window widened to \(mapWindowFrame(picker: .segmentedControl))")
        keepScreenshot(named: "The map's window widened again, on the view chosen")
    }

    /// *Dates* scopes the three maps to the days between two, and *Clear Dates* brings the whole series back (row L179,
    /// the owner's answer 757). The days are chosen in the pickers' calendars, as a reader chooses them. The maps follow
    /// the first choice at once, and *Dates* stays open for the second.
    func testARangeOfDatesScopesTheThreeMaps() throws {
        if isPhone { XCUIDevice.shared.orientation = .portrait }
        try openTheMap()
        let dates = app.buttons[Self.dates].firstMatch
        XCTAssertTrue(dates.waitForExistence(timeout: 10), "The map offers no Dates. Buttons: \(buttonLabels())")
        // No row of its own, which an iPhone's screen has no room for.
        let administration = app.buttons[Self.administration].firstMatch
        XCTAssertEqual(dates.frame.midY, administration.frame.midY, accuracy: 4, """
            Dates does not stand in Administration's row: \(dates.frame) and \(administration.frame)
            """)
        let chip = app.buttons["Analysis scope"].firstMatch
        XCTAssertTrue(chip.exists, "The map has no scope control. Buttons: \(buttonLabels())")
        let wholeCorpus = chip.frame.width
        dates.tap()
        let first = app.datePickers[Self.firstDay].firstMatch, last = app.datePickers[Self.lastDay].firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: Self.patience) && last.exists,
                      "Dates offers no two days. Texts: \(texts())")
        let rule = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "The three maps will color only")).firstMatch
        XCTAssertTrue(rule.exists, "Dates does not say what a choice will do. Texts: \(texts())")
        // As dark as the captions under the map, which read 3.4:1. In light appearance: `XCUIDevice.appearance` left an iPhone
        // 17 under iOS 27.0 in it (R14).
        XCTAssertGreaterThanOrEqual(try contrast(of: rule), 3.3, "The panel's words are paler than the captions around it.")
        let clear = app.buttons[Self.clearDates].firstMatch
        XCTAssertTrue(clear.exists && !clear.isEnabled, "Clear Dates is missing, or on before any day is chosen.")
        // The panel is one size whatever is chosen: an iPad closes the calendar over a popover that changes its own.
        let place = clear.frame.origin

        let stayed = choose(month: "October", day: "16", year: "1962", in: first)
        let open = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "In scope: the ")).firstMatch
        XCTAssertTrue(open.waitForExistence(timeout: Self.patience) && open.label.contains("dated from October 16, 1962, to "),
                      "The first day did not take effect at once. Texts: \(texts())")
        XCTAssertTrue(last.exists, "Choosing the first day closed Dates.")
        if stayed { XCTAssertEqual(clear.frame.origin, place, "The panel moved or changed its size as the first day was chosen.") }
        choose(month: "October", day: "28", year: "1962", in: last)
        let range = "dated from October 16 to 28, 1962"
        XCTAssertTrue(waitUntil(timeout: 15) { open.exists && open.label.contains(range) },
                      "The last day did not take effect. Texts: \(texts())")
        keepScreenshot(named: "Dates, with October 16 to 28, 1962")
        closeDates()

        let line = app.staticTexts[Self.scopeCaption].firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: 10), "No line says what the range holds. Texts: \(texts())")
        XCTAssertTrue(matches(line.label, "^In scope: the [0-9,]+ documents on the map \(range), in [0-9,]+ volumes\\. "
                                  + "The [0-9,]+ dated to spans that run past those days are left out\\.$"),
                      "The range's line: \(line.label)")
        // While the panel is a popover the scope control keeps its width, which cuts the range's longer name; closed, it's whole.
        XCTAssertTrue(waitUntil(timeout: 5) { chip.frame.width > wholeCorpus + 20 }, """
            The scope control is \(chip.frame.width) points wide with the range's name, and was \(wholeCorpus) with "Whole corpus".
            """)
        keepScreenshot(named: "The map, scoped to October 16 to 28, 1962")
        if isPhone { expectTheScopeLineWhole() }
        try moveInOnTheRangeAndBack()

        // One scope for the three. Timeline brings the range's decade into view, where it opened on the 1860s.
        try choose("Timeline")
        let timeline = app.staticTexts[Self.chronologyCaption].firstMatch
        XCTAssertTrue(waitUntil(timeout: Self.patience) { timeline.exists && timeline.label.hasPrefix("In scope: the timeline draws ") },
                      "The timeline's line under the range: \(texts())")
        let strips = timelineStrips
        let sixties = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "1960s: ")).firstMatch
        XCTAssertTrue(waitUntil(timeout: 10) { sixties.exists && strips.frame.contains(CGPoint(x: strips.frame.midX, y: sixties.frame.midY)) },
                      "Timeline does not show the 1960s: \(sixties.exists ? "\(sixties.frame)" : "no such row") in \(strips.frame)")
        keepScreenshot(named: "The timeline, scoped to October 16 to 28, 1962")
        try choose("Cross-References")
        let graph = app.staticTexts[Self.graphCaption].firstMatch
        XCTAssertTrue(waitUntil(timeout: Self.patience) { graph.exists && graph.label.hasPrefix("In scope: ") },
                      "The graph's line under the range: \(texts())")

        try choose("Meaning")
        dates.tap()
        XCTAssertTrue(clear.waitForExistence(timeout: 10) && clear.isEnabled, "Dates offers no way back. Buttons: \(buttonLabels())")
        // The month is set before the year, so on its way to February 1963 the last day is in February 1962, before the first.
        // The first goes there with it, and comes back.
        choose(month: "February", day: "1", year: "1963", in: last)
        XCTAssertTrue(waitUntil(timeout: 15) { open.exists && open.label.contains("dated from October 16, 1962, to February 1, 1963") },
                      "The last day took the first one's place. Texts: \(texts())")
        clear.tap()
        XCTAssertTrue(waitUntil(timeout: 10) { !clear.isEnabled }, "Clear Dates left the range.")
        closeDates()
        XCTAssertTrue(waitUntil(timeout: 10) { !line.exists }, "The whole series still has a scope's line: \(texts())")
    }

    /// Most of the range's documents lie close together on the map, so a button over it says how many and moves in on them, four
    /// times closer at least, and then goes back (row L189). The map never moves by itself for a range.
    private func moveInOnTheRangeAndBack() throws {
        let zoom = app.buttons[Self.zoomButton].firstMatch, camera = app.staticTexts[Self.mapCamera].firstMatch
        XCTAssertTrue(zoom.waitForExistence(timeout: 10) && matches(zoom.label, "^Zoom In on [0-9,]+ of [0-9,]+$"),
                      "The map offers no way in on the range. Buttons: \(buttonLabels())")
        let whole = camera.label, extent = try XCTUnwrap(Self.halfExtent(in: whole), "The map's camera reads \(whole)")
        zoom.tap()
        XCTAssertTrue(waitUntil(timeout: Self.patience) { (Self.halfExtent(in: camera.label) ?? extent) <= extent / 4 },
                      "The map did not move in on the range: \(camera.label), from \(whole)")
        XCTAssertTrue(waitUntil(timeout: 5) { zoom.label == "Fit the Map" }, "The way back is called \(zoom.label)")
        keepScreenshot(named: "The map, moved in on most of October 16 to 28, 1962")
        zoom.tap()
        XCTAssertTrue(waitUntil(timeout: Self.patience) { camera.label == whole }, "Fit the Map left the map at \(camera.label), not \(whole)")
    }

    /// One kind of source shown alone (row L217, the owner's answer 1126). Until then only their colors told the eleven kinds apart. The menu
    /// beside *Color by* has each by its whole name, the kind and its count stand in the key's place, and the other two maps draw it as a
    /// scope. *Regions* has no such menu: its regions have their names on the map.
    func testOneKindOfSourceIsShownAlone() throws {
        if isPhone { XCUIDevice.shared.orientation = .portrait }
        try openTheMap()
        let lens = app.buttons[Self.lens].firstMatch, kinds = app.buttons[Self.kinds].firstMatch, key = element(Self.kindKey)
        XCTAssertTrue(lens.waitForExistence(timeout: Self.patience), "Nothing says what colors the map. Buttons: \(buttonLabels())")
        XCTAssertFalse(kinds.exists, "Regions has a menu of kinds: \(kinds.label)")
        let height = mapFrame("map").height
        lens.tap()
        let provenance = app.buttons["Provenance"].firstMatch
        XCTAssertTrue(provenance.waitForExistence(timeout: 10), "Color by has no Provenance. Buttons: \(buttonLabels())")
        provenance.tap()
        XCTAssertTrue(kinds.waitForExistence(timeout: Self.patience), "Provenance has no menu of its kinds. Buttons: \(buttonLabels())")
        XCTAssertEqual(kinds.value as? String, "All Sources")
        XCTAssertFalse(key.exists, "A kind stands in the key's place before one is chosen: \(key.label)")
        XCTAssertTrue(lens.frame.maxX <= kinds.frame.minX && abs(lens.frame.midY - kinds.frame.midY) < 8,
                      "The menu isn't beside Color by's: \(lens.frame) and \(kinds.frame)")
        keepScreenshot(named: "The map colored by Provenance, with every kind of source")
        let whole = mapFrame("map").height

        kinds.tap()
        let libraries = app.buttons["Presidential and Other Libraries"].firstMatch
        XCTAssertTrue(libraries.waitForExistence(timeout: 10), "The menu has no libraries. Buttons: \(buttonLabels())")
        keepScreenshot(named: "The menu of the kinds of source")
        libraries.tap()
        XCTAssertTrue(key.waitForExistence(timeout: Self.patience), "The key doesn't name the kind chosen. Texts: \(texts())")
        XCTAssertTrue(matches(key.label, "^Presidential and Other Libraries, [0-9,]+ documents in [0-9,]+ volumes$"), "The key: \(key.label)")
        XCTAssertEqual(kinds.value as? String, "Presidential and Other Libraries")
        XCTAssertEqual(mapFrame("map").height, whole, accuracy: 1, "A choice in the menu changed the map's size, from \(height) with no menu")
        XCTAssertFalse(app.staticTexts[Self.scopeCaption].firstMatch.exists, "A line under the scope's row says that a scope was chosen")
        keepScreenshot(named: "The libraries alone on the map")

        for (name, line) in [("Timeline", Self.chronologyCaption), ("Cross-References", Self.graphCaption)] {
            try choose(name)
            let caption = app.staticTexts[line].firstMatch
            XCTAssertTrue(waitUntil(timeout: Self.patience) { caption.exists && caption.label.hasPrefix("In scope: ") },
                          "\(name) draws more than the libraries: \(caption.exists ? caption.label : texts())")
            keepScreenshot(named: "The libraries alone on \(name)")
        }

        kinds.tap()
        let all = app.buttons["All Sources"].firstMatch
        XCTAssertTrue(all.waitForExistence(timeout: 10), "The menu has no way back. Buttons: \(buttonLabels())")
        all.tap()
        XCTAssertTrue(key.waitForNonExistence(timeout: Self.patience), "All Sources left one alone: \(key.label)")
        XCTAssertEqual(kinds.value as? String, "All Sources")
    }

    /// At the largest text size the menu of the kinds of source takes none of the map's third (row L217, #2380), with *Provenance* chosen and then
    /// with one kind alone. `testEveryMapHasRoomAtTheLargestTextSize` has *Regions* on, which has no such menu.
    func testOneKindOfSourceLeavesTheMapItsRoomAtTheLargestTextSize() throws {
        if isPhone { XCUIDevice.shared.orientation = .portrait }
        try openTheMap(contentSizeCategory: "UICTContentSizeCategoryAccessibilityXXXL")
        let folded = app.buttons[Self.controlsLine].firstMatch, kinds = app.buttons[Self.kinds].firstMatch
        for (identifier, choice) in [(Self.lens, "Provenance"), (Self.kinds, "Central Decimal File")] {
            let inSheet = folded.exists
            if inSheet { touch(folded) }
            let menu = app.buttons[identifier].firstMatch
            XCTAssertTrue(menu.waitForExistence(timeout: 10) && scrollsIntoReach(menu), "The menu of \(choice) is out of reach. Buttons: \(buttonLabels())")
            menu.tap()
            let item = app.buttons[choice].firstMatch
            XCTAssertTrue(item.waitForExistence(timeout: 10), "The menu has no \(choice). Buttons: \(buttonLabels())")
            item.tap()
            let shown = identifier == Self.lens ? "All Sources" : choice
            XCTAssertTrue(waitUntil(timeout: Self.patience) { kinds.exists && kinds.value as? String == shown },
                          "\(choice) was chosen, and the menu of kinds doesn't say \(shown). Buttons: \(buttonLabels())")
            if inSheet { closeTheSheet(over: kinds, of: "the line under the map") }
            expectAThirdOfThePage(for: "Meaning, with \(shown)", "map")
            keepScreenshot(named: "\(shown) at the largest text size")
        }
    }

    /// Brings a control into reach where the controls scroll, in the sheet or in the part of the page they have under a map. The drag stays low: from
    /// the middle of an iPad's page it would move the map.
    private func scrollsIntoReach(_ control: XCUIElement) -> Bool {
        for _ in 0..<6 where !control.isHittable {
            app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9))
                .press(forDuration: 0.05, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7)))
        }
        return control.isHittable
    }

    /// The half-extent a camera's readout gives, *camera x, y · half-extent*.
    private static func halfExtent(in label: String) -> Int? { label.components(separatedBy: " · ").last.flatMap { Int($0) } }

    /// At the largest text size each map keeps a third of the page, its header a line, and what stands under it a line too
    /// where the page is short, as on every iPhone. Each line opens what it folds away in a sheet (R14; row L189, #2380).
    /// Before R14 *Meaning*'s header was taller than an iPhone's screen, with its ✕ above it and every control below it, and
    /// nothing scrolled. After it, the controls took half the page and the map a fifth of an iPhone's screen.
    func testEveryMapHasRoomAtTheLargestTextSize() throws {
        if isPhone { XCUIDevice.shared.orientation = .portrait }
        try openTheMap(contentSizeCategory: "UICTContentSizeCategoryAccessibilityXXXL")
        for (name, kind, words, under) in [
            ("Meaning", "map", "Every document placed by an AI model", "Documents near each other"),
            ("Timeline", "chronology", "Each document is on the day the editors dated it", "The timeline draws "),
            ("Cross-References", "crossReferences", "Each line joins a document to another that it cites", "The graph draws ")
        ] {
            try choose(name)
            let window = SeriesMapsPicker.window(in: app)?.frame ?? app.windows.firstMatch.frame
            let bar = barsFoot()
            let line = app.otherElements["seriesMaps.header." + kind].firstMatch.buttons.firstMatch
            XCTAssertTrue(line.waitForExistence(timeout: 10), "\(name)'s header has no line to touch. Buttons: \(buttonLabels())")
            XCTAssertGreaterThan(line.frame.maxY, bar + 40, "\(name)'s header is under the bar, which ends at \(bar): \(line.frame)")
            expectAThirdOfThePage(for: name, kind)
            keepScreenshot(named: "\(name) at the largest text size")
            touch(line)
            let said = text(beginning: words)
            XCTAssertTrue(said.waitForExistence(timeout: 10), "A touch on \(name)'s line opened nothing. Texts: \(texts())")
            keepScreenshot(named: "What \(name)'s header says, at the largest text size")
            closeTheSheet(over: said, of: "\(name)'s header")

            let folded = app.buttons[Self.controlsLine].firstMatch
            let caption = text(beginning: under)
            if isPhone { XCTAssertTrue(folded.exists, "\(name)'s controls aren't folded. Buttons: \(buttonLabels())") }
            guard folded.exists else {
                XCTAssertTrue(caption.waitForExistence(timeout: Self.patience), "\(name) has no line under it. Texts: \(texts())")
                for control in ["Analysis scope", Self.administration, Self.dates] {
                    let place = app.buttons[control].firstMatch.frame
                    XCTAssertTrue(place.midY > bar && place.midY < window.maxY, "\(name): \(control) is off the screen, at \(place) in \(window)")
                }
                continue
            }
            touch(folded)
            let menu = app.buttons[Self.administration].firstMatch
            XCTAssertTrue(menu.waitForExistence(timeout: 10),
                          "A touch on the line under \(name) opened nothing. Buttons: \(buttonLabels())")
            for control in ["Analysis scope", Self.administration, Self.dates] {
                XCTAssertTrue(comesIntoReach(app.buttons[control].firstMatch), "\(name): \(control) is out of reach in the sheet. Buttons: \(buttonLabels())")
            }
            // The graph's words for VoiceOver open with its line's sentence, and stay in the tree behind the sheet, so they're left out.
            let sentence = NSPredicate(format: "label BEGINSWITH %@", under)
            let ofTheGraph = app.descendants(matching: .any).matching(identifier: Self.graph).staticTexts.matching(sentence)
            XCTAssertGreaterThan(app.staticTexts.matching(sentence).count, ofTheGraph.count,
                                 "The sheet leaves out \(name)'s own line. Texts: \(texts())")
            keepScreenshot(named: "What stands under \(name), at the largest text size")
            closeTheSheet(over: menu, of: "the line under \(name)")
        }
    }

    /// On an iPhone held sideways each map keeps a third of the page, with a line over it and a line under it, and a
    /// president's term chosen from the second is on the map (row L189, #2380). Until then the header and the controls filled
    /// the height there, and *Meaning*'s canvas drew no frame (L79, L100).
    func testAnIPhoneHeldSidewaysKeepsRoomForEachMap() throws {
        guard isPhone else { throw XCTSkip("An iPad's page is tall enough for its maps, held either way.") }
        XCUIDevice.shared.orientation = .portrait
        try openTheMap()
        XCUIDevice.shared.orientation = .landscapeLeft
        let controls = app.buttons[Self.controlsLine].firstMatch
        XCTAssertTrue(controls.waitForExistence(timeout: 15), "Sideways, the controls aren't folded. Buttons: \(buttonLabels())")
        for (name, kind) in Self.maps {
            try choose(name)
            XCTAssertTrue(app.otherElements["seriesMaps.header." + kind].firstMatch.buttons.firstMatch.waitForExistence(timeout: 10),
                          "\(name)'s header is no line sideways. Buttons: \(buttonLabels())")
            expectAThirdOfThePage(for: name, kind)
            keepScreenshot(named: "\(name), the iPhone held sideways")
        }
        touch(controls)
        let menu = app.buttons[Self.administration].firstMatch
        XCTAssertTrue(menu.waitForExistence(timeout: 10) && comesIntoReach(menu), "The sheet has no Administration. Buttons: \(buttonLabels())")
        menu.tap()
        let kennedy = app.buttons[Self.kennedy].firstMatch
        XCTAssertTrue(revealInAdministrationMenu(kennedy, maxSwipes: 12), "Administration has no \(Self.kennedy). Buttons: \(buttonLabels())")
        kennedy.tap()
        closeTheSheet(over: menu, of: "the line under the map")
        XCTAssertTrue(waitUntil(timeout: Self.patience) { controls.exists && controls.label.hasPrefix(Self.kennedy) },
                      "The line under the map does not name the term chosen: \(controls.exists ? controls.label : buttonLabels())")
        keepScreenshot(named: "Kennedy's term, chosen with the iPhone held sideways")
    }

    /// On an iPhone a slice's way back stands under it, and no card covers its years and its two volumes' names (row L189,
    /// #2393). The axis's card is as wide as an iPhone's map, and until then it stood over the slice's lower third.
    func testASliceKeepsItsWayBackUnderItOnAnIPhone() throws {
        guard isPhone else { throw XCTSkip("An iPad's slice is wider than the axis's card, which stands in its corner.") }
        XCUIDevice.shared.orientation = .portrait
        try openTheMap(environment: [Self.mapFocusSeam: "clustered"])
        let from = app.buttons["Axis: from here"].firstMatch, to = app.buttons["…to here"].firstMatch
        XCTAssertTrue(from.waitForExistence(timeout: Self.patience), "No document's card is on the map. Texts: \(texts())")
        let first = try XCTUnwrap(shownVolume(), "The card names no volume. Texts: \(texts())")
        from.tap()
        let dismiss = app.buttons["Dismiss"].firstMatch
        XCTAssertTrue(dismiss.waitForExistence(timeout: 10), "The document's card has no ✕. Buttons: \(buttonLabels())")
        dismiss.tap()
        // One end is set, so the axis's card says what the other needs. It's over the map, whose top is free.
        let card = app.buttons["Clear axis and return to the map"].firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 10), "With one end set, nothing says what the other needs. Texts: \(texts())")
        let map = app.otherElements[Self.mapSurface].firstMatch.frame
        let height = (map.minY + card.frame.minY) / 2
        var second: String?
        for share in [0.5, 0.35, 0.65, 0.2, 0.8] where second == nil {
            app.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: map.minX + map.width * share - app.frame.minX, dy: height - app.frame.minY)).tap()
            // A touch on a region's name opens the region's card, and one beside the first document may find its own volume.
            if to.waitForExistence(timeout: 5), let shown = shownVolume(), shown != first { second = shown } else if dismiss.exists { dismiss.tap() }
        }
        _ = try XCTUnwrap(second, "Five touches on the map found no document of a volume other than \(first). Texts: \(texts())")
        to.tap()
        let back = app.buttons["Back to the map"].firstMatch
        XCTAssertTrue(back.waitForExistence(timeout: Self.patience), "No slice was drawn. Texts: \(texts())")
        dismiss.tap()
        XCTAssertTrue(waitUntil(timeout: 10) { !to.exists }, "The document's card did not close.")
        let slice = app.otherElements[Self.mapSurface].firstMatch.frame
        print("[SeriesMapsViewsTests] the slice \(slice), and its way back \(back.frame)")
        XCTAssertFalse(card.exists, "The axis's card stands over the slice, at \(card.exists ? card.frame : .zero) in \(slice)")
        XCTAssertGreaterThanOrEqual(back.frame.minY, slice.maxY - 0.5, "The way back is over the slice: \(back.frame) in \(slice)")
        XCTAssertTrue(back.isHittable, "The way back is out of reach, at \(back.frame)")
        keepScreenshot(named: "A slice, its way back under it")
        back.tap()
        XCTAssertTrue(waitUntil(timeout: 15) { !back.exists }, "Back to the map left the slice on the map.")
    }

    /// Where the bar of the maps' window ends.
    private func barsFoot() -> CGFloat {
        (SeriesMapsPicker.window(in: app) ?? app.windows.firstMatch).navigationBars.firstMatch.frame.maxY
    }

    /// Requires the shown map to keep a third of the page, which is the window under its bar (row L189, #2380). The page that
    /// the app measures ends above the home indicator, 34 points at most.
    /// - Parameters:
    ///   - name: The map's name in the picker.
    ///   - kind: The kind that its header's identifier ends with.
    private func expectAThirdOfThePage(for name: String, _ kind: String) {
        let window = SeriesMapsPicker.window(in: app)?.frame ?? app.windows.firstMatch.frame
        let page = window.maxY - barsFoot(), map = mapFrame(kind)
        // What the record measures: how much of the page the map has.
        print("[SeriesMapsViewsTests] \(name) has \(map.height) points of the page's \(page), \(map.width) wide")
        XCTAssertGreaterThanOrEqual(map.height, (page - 34) / 3, "\(name) keeps \(map.height) points of the page's \(page): \(map)")
    }

    /// Where the shown map is drawn: *Meaning*'s by its DEBUG readout, the timeline's strips by their scroll, and the graph
    /// above its line, where the line isn't folded away.
    /// - Parameter kind: The kind that its header's identifier ends with.
    private func mapFrame(_ kind: String) -> CGRect {
        func drawn() -> XCUIElement {
            switch kind {
            case "map": app.otherElements[Self.mapSurface].firstMatch
            case "chronology": timelineStrips
            default: element(Self.graph)
            }
        }
        guard waitUntil(timeout: Self.patience, { drawn().exists }) else { return .zero }
        var frame = drawn().frame
        let line = app.staticTexts[Self.graphCaption].firstMatch
        if kind == "crossReferences", line.exists { frame.size.height = line.frame.minY - frame.minY }
        return frame
    }

    /// The timeline's strips, which scroll. Where the line under them is folded away they're the view's one child, and take its
    /// name in the tree (row L189).
    private var timelineStrips: XCUIElement {
        let alone = app.scrollViews[Self.chronology].firstMatch
        return alone.exists ? alone : element(Self.chronology).scrollViews.firstMatch
    }

    /// Touches a line at the middle of what shows of it: the lower one's frame reaches down past the home indicator, and until row
    /// L189 *Meaning*'s header reached up behind the bar (`expectTheHeaderUnderTheBar`).
    private func touch(_ line: XCUIElement) {
        let top = max(barsFoot(), line.frame.minY)
        app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: line.frame.midX - app.frame.minX, dy: (top + line.frame.maxY) / 2 - app.frame.minY)).tap()
    }

    /// Closes the sheet that a line opened, by its *Done*.
    /// - Parameters:
    ///   - shown: Something the sheet alone shows.
    ///   - what: What the line stands for, for a failure's message.
    private func closeTheSheet(over shown: XCUIElement, of what: String) {
        app.buttons.matching(NSPredicate(format: "label == %@", "Done")).allElementsBoundByIndex.last?.tap()
        XCTAssertTrue(shown.waitForNonExistence(timeout: 10), "Done did not close what \(what) opened.")
    }

    /// Whether a control in a sheet can be touched, once the sheet has been swiped up as far as it needs.
    private func comesIntoReach(_ control: XCUIElement) -> Bool {
        for _ in 0..<6 {
            if control.exists, control.isHittable { return true }
            app.swipeUp()
        }
        return control.exists && control.isHittable
    }

    /// The static text that begins with some words.
    private func text(beginning words: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", words)).firstMatch
    }

    /// The volume of the document whose card is on the map, by the card's line *frus1861 · d1*.
    private func shownVolume() -> String? {
        let line = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", #"^frus[0-9A-Za-z-]+ · \S+$"#)).firstMatch
        return line.exists ? line.label.components(separatedBy: " · ").first : nil
    }

    /// Chooses a day in a compact date picker's calendar, as a reader does: its month and its year on the wheels the
    /// calendar's title opens, and then the day. The calendar is a popover over *Dates* on every device, closed by a tap
    /// beside it. Under iPadOS 26 that tap closes *Dates* with it, so *Dates* is opened again, as a reader would (R14,
    /// 2026-12-25). A touch on the other day goes straight from one calendar to the other there.
    /// - Parameters:
    ///   - month: The month's name.
    ///   - day: The day of the month.
    ///   - year: The year.
    ///   - picker: The picker.
    /// - Returns: Whether *Dates* stayed open as the calendar closed.
    @discardableResult
    private func choose(month: String, day: String, year: String, in picker: XCUIElement) -> Bool {
        let button = picker.buttons.firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 10), "The picker has no day to tap: \(picker.debugDescription)")
        button.tap()
        let title = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "year picker")).firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 10), "The calendar has no month and year. Buttons: \(buttonLabels())")
        title.tap()
        XCTAssertTrue(app.pickerWheels.element(boundBy: 1).waitForExistence(timeout: 10), "The calendar has no wheels.")
        app.pickerWheels.element(boundBy: 0).adjust(toPickerWheelValue: month)
        app.pickerWheels.element(boundBy: 1).adjust(toPickerWheelValue: year)
        app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "year picker")).firstMatch.tap()
        // "Tuesday, October 16".
        let cell = app.buttons.matching(NSPredicate(format: "label ENDSWITH %@", ", \(month) \(day)")).firstMatch
        XCTAssertTrue(cell.waitForExistence(timeout: 10), "The calendar has no \(month) \(day). Buttons: \(buttonLabels())")
        cell.tap()
        // The nearest dismiss region is the calendar's, over the one *Dates* has where it is a popover itself.
        let beside = app.buttons.matching(identifier: "PopoverDismissRegion")
        if beside.firstMatch.exists { beside.element(boundBy: beside.count - 1).tap() }
        XCTAssertTrue(waitUntil(timeout: 10) { !cell.exists }, "The calendar did not close.")
        if #available(iOS 27, *) { return true }
        guard waitUntil(timeout: 3, { !picker.exists }) else { return true }
        app.buttons[Self.dates].firstMatch.tap()
        XCTAssertTrue(picker.waitForExistence(timeout: 10), "Dates did not open again. Buttons: \(buttonLabels())")
        return false
    }

    /// How far an element's words stand out from the ground they are on, as WCAG counts contrast: the commonest color in its
    /// picture against the half percent of pixels farthest from it, which are the middles of the letters' strokes (R14).
    /// - Parameter element: The element.
    /// - Returns: The contrast, from 1 to 21.
    private func contrast(of element: XCUIElement) throws -> Double {
        let picture = try XCTUnwrap(element.screenshot().image.cgImage, "\(element) has no picture")
        let width = picture.width, height = picture.height
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        bytes.withUnsafeMutableBytes { buffer in
            let context = CGContext(data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                                    space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
            context?.draw(picture, in: CGRect(x: 0, y: 0, width: width, height: height))
        }
        let pixels = stride(from: 0, to: bytes.count, by: 4).map { [Double(bytes[$0]), Double(bytes[$0 + 1]), Double(bytes[$0 + 2])] }
        let ground = try XCTUnwrap(Dictionary(grouping: pixels, by: { $0 }).max { $0.value.count < $1.value.count }?.key)
        func distance(_ pixel: [Double]) -> Double { zip(pixel, ground).reduce(0) { $0 + abs($1.0 - $1.1) } }
        let strokes = pixels.sorted { distance($0) > distance($1) }.prefix(max(8, pixels.count / 200))
        let words = (0..<3).map { channel in strokes.reduce(0) { $0 + $1[channel] } / Double(strokes.count) }
        func light(_ color: [Double]) -> Double {
            let linear = color.map { $0 / 255 <= 0.04045 ? $0 / 255 / 12.92 : pow(($0 / 255 + 0.055) / 1.055, 2.4) }
            return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]
        }
        let ratio = (max(light(ground), light(words)) + 0.05) / (min(light(ground), light(words)) + 0.05)
        print("[SeriesMapsViewsTests] words \(words.map { Int($0) }) on \(ground.map { Int($0) }): \(ratio)")
        return ratio
    }

    /// Closes *Dates*: a sheet on an iPhone, by its *Done*, and a popover on an iPad, by a tap beside it. The region beside
    /// it is no button once a calendar has opened over it and closed (iPadOS 27.2), as the calendar's own is.
    private func closeDates() {
        let first = app.datePickers[Self.firstDay].firstMatch
        if isPhone {
            app.buttons.matching(NSPredicate(format: "label == %@", "Done")).allElementsBoundByIndex.last?.tap()
        } else if !UITestPresentation.tapOutsidePopover(in: app) {
            // Once, right after a calendar had closed over the panel, XCUI listed no region beside it (R14, iPadOS 27.2): then
            // a touch on the map, up and right of the panel.
            let panel = first.frame
            app.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: panel.maxX + 300 - app.frame.minX, dy: panel.minY - 120 - app.frame.minY)).tap()
        }
        XCTAssertTrue(waitUntil(timeout: 10) { !first.exists }, "Dates did not close.")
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
        // L147 (the owner's answer 676): with a document's card, Meaning's header rose under the bar on an iPhone.
        try expectTheHeaderUnderTheBar("map")
        button.tap()
        XCTAssertTrue(app.collectionViews[Self.clusterPage].firstMatch.waitForExistence(timeout: Self.patience), """
            Browse did not open the cluster's page. Bars: \(app.navigationBars.allElementsBoundByIndex.map(\.identifier))
            """)
        keepScreenshot(named: "The cluster's page in Browse")
    }

    /// Picks one of the three, by its segment or, at a compact width, its menu's item, and waits until it is shown
    /// (`SeriesMapsPicker`, row L100). A tap as the map draws its first frames can be lost: in L79's landing set (the
    /// iPad under iOS 27.2, 2026-12-01) the tap on Chronology landed as the map's regions took their colours, and the
    /// map stayed until the wait for the chronology's line ran out, which the run's recording shows. So the helper
    /// waits on the choice and taps again, three times at most, as `VolumeAnnotationsSectionTests` does.
    private func choose(_ name: String) throws {
        SeriesMapsPicker.choose(name, in: app, timeout: Self.patience)
    }

    /// Whether the suite runs on a phone, where the views are laid out at a compact width (row L100).
    private var isPhone: Bool { UIDevice.current.userInterfaceIdiom == .phone }

    /// Taps a decade's strip and reads the day's card (row L79). The strips scroll, and a row below the scroll's edge
    /// is in the tree where a tap does not reach it (measured: the 1940s' row at y 866 under a view ending at 823), so
    /// the tap goes to the latest decade wholly inside the scroll, a later decade being busier, two thirds along its
    /// strip. The scroll, not the view: the view holds its line too, and on an iPhone SE a row reaching under the line
    /// was chosen and the tap landed on the line (row L100). At a compact width, an iPhone's or a narrowed iPad
    /// window's, the card stands under the view, which it covers none of (row L100).
    ///
    /// The tap lands at the strip's middle, 34 points under the row's top: the busiest day's mark's lane, 10 points,
    /// and half the strip's 48 (row L137, #2245). The row's line is under its strip since then, and a tap at four
    /// fifths of the row's height, as before, landed under the strip, where a tap opens nothing.
    /// - Parameter compact: Whether the timeline is laid out at a compact width.
    private func openADaysCard(compact: Bool) throws {
        let scroll = timelineStrips.frame
        let rows = app.descendants(matching: .any).matching(NSPredicate(format: "label MATCHES %@", "^[0-9]{4}s: .*"))
        let shown = rows.allElementsBoundByIndex
            .filter { $0.frame.minY >= scroll.minY && $0.frame.maxY <= scroll.maxY }
        let decade = try XCTUnwrap(shown.last, "No decade's row is wholly on screen. Texts: \(texts())")
        decade.coordinate(withNormalizedOffset: CGVector(dx: 0.66, dy: 0)).withOffset(CGVector(dx: 0, dy: 34)).tap()
        XCTAssertTrue(element(Self.dayCard).waitForExistence(timeout: 30),
                      "A tap on \(decade.label) opened no day's card.")
        XCTAssertTrue(element(Self.dayCardChronology).exists, "The day's card offers no Chronology.")
        keepScreenshot(named: "The chronology's day card")
        let card = element(Self.dayCard).frame
        let view = element(Self.chronology).frame
        let strips = timelineStrips.frame
        // L100: what the record measures, a pass keeping no frame: the timeline's, before and with the card, the
        // tapped row's and the card's.
        print("""
            [SeriesMapsViewsTests] the timeline's scroll \(scroll), with the card \(strips) in the view \(view); \
            the tapped row \(decade.frame); the day's card \(card)
            """)
        guard compact else { return }
        // L100: at a compact width the day's card stands under the timeline, in the controls' place, and the strips
        // keep a height of their own.
        XCTAssertGreaterThanOrEqual(card.minY, view.maxY - 0.5,
                                    "The day's card covers the timeline: card \(card), view \(view)")
        XCTAssertGreaterThanOrEqual(strips.height, Self.leastViewBesideACard, """
            The day's card leaves the strips \(Int(strips.height)) points: card \(card), strips \(strips)
            """)
        // On an iPhone, whose one window is the map's: an iPad's main window is in the tree too.
        if isPhone {
            XCTAssertFalse(controlsShow, "The controls still show beside the day's card. Buttons: \(buttonLabels())")
        }
        try assertTheCardIsWhole(Self.dayCard)
    }

    /// Whether the map's controls show, which a compact width's card hides while it is open (row L100). Hidden, they
    /// leave the tree, and `isHittable` fails on an element that is not there.
    private var controlsShow: Bool {
        let menu = app.buttons[Self.administration].firstMatch
        return menu.exists && menu.isHittable
    }

    /// Taps the graph's centre, the central web, and reads the document's card with its first hop (row L79). At a
    /// compact width the card stands under the graph, which it covers none of (row L100).
    /// - Parameter compact: Whether the graph is laid out at a compact width.
    private func openADocumentsCard(compact: Bool) throws {
        let graph = element(Self.graph)
        XCTAssertTrue(graph.waitForExistence(timeout: 10))
        let before = graph.frame
        graph.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.45)).tap()
        XCTAssertTrue(element(Self.documentCard).waitForExistence(timeout: 30), "A tap on the graph opened no card.")
        let cites = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Cites ")).firstMatch
        let citedBy = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Cited by ")).firstMatch
        XCTAssertTrue(cites.exists && citedBy.exists, "The document's card lists no first hop. Texts: \(texts())")
        keepScreenshot(named: "The graph's document card")
        let view = graph.frame
        let card = element(Self.documentCard).frame
        // The graph's drawing, above the line under it.
        let line = app.staticTexts[Self.graphCaption].firstMatch.frame
        // L100: the graph's frame before the card, at which `SeriesViewsPhoneTests` counts the names, with the card,
        // and the card's.
        print("""
            [SeriesMapsViewsTests] the graph \(before), with the card \(view) above its line at \(line.minY); \
            the document's card \(card)
            """)
        guard compact else { return }
        // L100: at a compact width the document's card stands under the graph, in the controls' place, and the graph
        // keeps a height of its own.
        XCTAssertGreaterThanOrEqual(card.minY, view.maxY - 0.5,
                                    "The document's card covers the graph: card \(card), view \(view)")
        XCTAssertGreaterThanOrEqual(line.minY - view.minY, Self.leastViewBesideACard, """
            The document's card leaves the graph \(Int(line.minY - view.minY)) points: card \(card), view \(view)
            """)
        try assertTheCardIsWhole(Self.documentCard)
    }

    /// Requires a card at a compact width laid out whole (row L100, decision 484): its list as tall as its rows, up to
    /// `compactListCap`. Offered a share of the height, as a stack offers its flexible children, a card under its view
    /// was cut short with every other check passing (`acb52ce0`): on the iPhone SE (3rd generation) the document's
    /// card showed half a row of its list and one line of its headline's two, which only the run's screenshots showed.
    /// The rows' height is the app's own measure, read from the list's readout (`cardRowsReadout`), and the list's
    /// height that element's frame: the frames XCUI gives the rows ran 9 points above a list that held its one row
    /// whole, on both phones.
    /// - Parameter identifier: The card's identifier.
    private func assertTheCardIsWhole(_ identifier: String) throws {
        let card = element(identifier)
        let readout = card.descendants(matching: .any).matching(identifier: Self.cardRowsReadout).firstMatch
        XCTAssertTrue(readout.waitForExistence(timeout: 10), """
            The card \(identifier) has no readout of its list's rows. Its tree: \(card.debugDescription)
            """)
        let value = readout.value as? String ?? ""
        let rows = try XCTUnwrap(Double(value).map { CGFloat($0) }, """
            The card \(identifier)'s list reads no rows' height: \(value)
            """)
        let list = readout.frame
        let needed = min(rows, Self.compactListCap)
        // What the record measures: the list's frame, its rows' height and the card's frame.
        print("""
            [SeriesMapsViewsTests] \(identifier)'s list \(list), its rows \(rows) points, in the card \(card.frame)
            """)
        XCTAssertGreaterThanOrEqual(list.height, needed - 0.5, """
            The card \(identifier) cuts its list short: \(list.height) points of the \(needed) its rows need; \
            list \(list), card \(card.frame)
            """)
    }

    /// Requires the line that says what the scope holds to be whole on an iPhone (row L176): as tall as its words need.
    /// A line cut short keeps its whole text for VoiceOver, so only its height shows it. Kennedy's was three lines of its
    /// five, "… and are in scope because the…", under a map with height to spare. The height its words need is UIKit's, at
    /// the width the controls give them, which is the window's less 16 points on each side.
    private func expectTheScopeLineWhole() {
        let line = app.staticTexts["semanticMap.scope.caption"].firstMatch
        let width = app.windows.firstMatch.frame.width - 32
        let needed = (line.label as NSString).boundingRect(
            with: CGSize(width: width, height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin, .usesFontLeading],
            attributes: [.font: UIFont.preferredFont(forTextStyle: .caption2)], context: nil).height
        // What the record measures: the line's height, and the map's room above it.
        print("[SeriesMapsViewsTests] the scope's line is \(line.frame.height) points tall, and its words need \(needed); it begins at \(line.frame.minY)")
        keepScreenshot(named: "The map, scoped to Kennedy")
        XCTAssertGreaterThanOrEqual(line.frame.height, needed - 4, "The scope's line is cut short: \(line.label)")
    }

    /// Closes the shown card by its ×, which at a compact width brings the controls back in its place (row L100).
    /// - Parameter identifier: The card's identifier.
    private func closeTheCard(_ identifier: String) {
        let dismiss = element(identifier).buttons["Dismiss"].firstMatch
        XCTAssertTrue(dismiss.waitForExistence(timeout: 10), "The card has no ×. Buttons: \(buttonLabels())")
        dismiss.tap()
        XCTAssertTrue(waitUntil(timeout: 15) { controlsShow },
                      "Closing the card did not bring the controls back. Buttons: \(buttonLabels())")
    }

    /// Brings an item of *Administration*'s open menu into reach (row L100). On a phone the menu opens upward from the
    /// controls with its first item, Lincoln, nearest the button, scrolled to its end, so Kennedy, the twentieth, is
    /// out of sight above Woodrow Wilson (measured on the iPhone 17 and the iPhone SE (3rd generation): *Vertical
    /// scroll bar, 3 pages*, at 100%). The menu is swiped down until the item stands below its top edge, as
    /// `SearchTipsSheetTests.scrollMenu` swipes its own up, and an iPad's opens upward too. On a phone held sideways the
    /// button is near the top of the controls' sheet, so the menu opens downward from it, with Lincoln at its head and Kennedy
    /// below its foot, and it's swiped up (row L189). Which way it runs is told by Lincoln and the president after him, not by
    /// where he stands in the list's own frame, which runs past the screen: on an iPad that gave the wrong way.
    /// - Parameters:
    ///   - item: The menu's item.
    ///   - maxSwipes: The most swipes to try.
    /// - Returns: Whether the item is in reach.
    private func revealInAdministrationMenu(_ item: XCUIElement, maxSwipes: Int = 6) -> Bool {
        let menu = app.collectionViews.containing(NSPredicate(format: "label IN %@", Self.presidents)).firstMatch
        guard menu.waitForExistence(timeout: 10) else { return false }
        func isInReach() -> Bool {
            guard item.exists else { return false }
            let place = item.frame, shown = menu.frame
            return place.minY >= shown.minY && place.maxY <= shown.maxY && item.isHittable
        }
        let oldest = app.buttons[Self.presidents[0]].firstMatch, next = app.buttons[Self.presidents[1]].firstMatch
        let opensDownward = oldest.exists && next.exists && oldest.frame.minY < next.frame.minY
        for _ in 0..<maxSwipes {
            if isInReach() { return true }
            if opensDownward { menu.swipeUp() } else { menu.swipeDown() }
        }
        return isInReach()
    }

    /// The frame of the window that holds Series Maps' picker, a segmented control at a regular width and a menu's
    /// button at a compact one, or an empty rectangle where none does. Typed, as this suite's queries on an iPad are.
    /// - Parameter picker: The picker's type at the width expected.
    /// - Returns: The window's frame, in screen points.
    private func mapWindowFrame(picker: XCUIElement.ElementType) -> CGRect {
        let window = app.windows.containing(picker, identifier: SeriesMapsPicker.identifier).firstMatch
        return window.exists ? window.frame : .zero
    }

    /// Widens the map's window by its corner grip to the screen's right edge, as `WindowedAppsGrip.widen` widens the
    /// app's first window, and lets the layout settle (row L100).
    /// - Parameter frame: The window's frame, narrow.
    private func widenTheMapWindow(from frame: CGRect) {
        WindowedAppsGrip.drag(from: frame, to: CGPoint(x: WindowedAppsGrip.landscapeScreen.maxX - 2,
                                                       y: frame.maxY - WindowedAppsGrip.inset), speed: Self.gripSpeed)
        Thread.sleep(forTimeInterval: 1)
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
    /// *Meaning*'s alone. The line's counts come from the bundled index, read when the map is first shown. Where the header is
    /// one line, as on an iPhone SE at every text size (row L189), that line is the title, and its sheet has the rest.
    private func expectHeader(title: String, line pattern: String) throws {
        let whole = app.staticTexts[title].firstMatch, folded = app.buttons[title].firstMatch
        XCTAssertTrue(waitUntil(timeout: Self.patience) { folded.exists || whole.exists },
                      "The header does not name \(title). Texts: \(texts())")
        let isOneLine = folded.exists
        if isOneLine { touch(folded) }
        let line = app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", pattern)).firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: Self.patience),
                      "The header's line under \(title) does not read as it should. Texts: \(texts())")
        if isOneLine { closeTheSheet(over: line, of: title) }
        XCTAssertFalse(showsWarning(), "The model's warning shows under \(title). Texts: \(texts())")
    }

    /// Requires the shown map's header to stand directly under the bar (row L100, the owner's question of 2026-12-05).
    /// A navigation stack keeps a large title's band, 52 points, under a bar whose principal item is set, and empty
    /// where the view gives no title: the picker's menu brought it to the iPhone, over every map's header, and the
    /// iPad's segments had carried it since decision 368. Measured from the picker, which stands in the bar on every
    /// device, segments or a menu, to the header's content, its topmost text, image or button. Not to the header's own
    /// frame, which begins at the sheet's top, under the bar, as far as its background reaches: measured so, the check
    /// passed on the code with the band (its first run, on the iPhone 17). The header is read from one snapshot, as
    /// `CollectionEditorTitleTests.snapshotFrames` reads the editor: read element by element, a query each, its frames
    /// took 2.7 s apiece and 29 s a header on the iPhone 17, and the views case 525 s of its 600 (L100's run at
    /// `bbad6b2b`).
    ///
    /// **Below the bar as well as close under it** (row L147, the owner's answer 676). A header whose content begins
    /// above the picker's foot stands under the bar, and the bound on the space above it alone let that pass: on the
    /// code before L147, with a document's card shown, Meaning's header began 3 points above the picker's foot on an
    /// iPhone 17, under the bar's Done, its card having made the window taller than the sheet.
    ///
    /// **A header folded to its line is a button, and its frame counts** (row L189). *Meaning*'s reached up behind the bar, from
    /// 20 points on an iPhone SE, though its words began at 90: its VoiceOver label had been set on the line with its background.
    /// VoiceOver outlines that frame, so it's held to the bar as the words are.
    /// - Parameter kind: The shown map's kind, which its header's identifier ends with (`seriesMaps.header.<kind>`).
    private func expectTheHeaderUnderTheBar(_ kind: String) throws {
        let header = app.otherElements["seriesMaps.header." + kind].firstMatch
        let picker = SeriesMapsPicker.isMenu(in: app) == true
            ? app.buttons[SeriesMapsPicker.identifier].firstMatch
            : app.segmentedControls[SeriesMapsPicker.identifier].firstMatch
        XCTAssertTrue(header.waitForExistence(timeout: Self.patience) && picker.exists, """
            No header or no picker for \(kind). Buttons: \(buttonLabels())
            """)
        let root = try header.snapshot()
        var content: [CGRect] = []
        var stack = [root]
        while let node = stack.popLast() {
            if [.staticText, .image, .button].contains(node.elementType), !node.frame.isEmpty {
                content.append(node.frame)
            }
            stack.append(contentsOf: node.children)
        }
        let top = try XCTUnwrap(content.map(\.minY).min(), "\(kind)'s header shows nothing: \(root.frame)")
        let bar = picker.frame
        let space = top - bar.maxY
        // What the record measures: the picker's frame, and where the header's content begins.
        print("""
            [SeriesMapsViewsTests] \(kind): the picker \(bar), the header's content from \(top), the header \(root.frame)
            """)
        XCTAssertLessThanOrEqual(space, Self.mostSpaceAboveTheHeader, """
            The bar leaves \(Int(space)) points above \(kind)'s header: picker \(bar), its content from \(top)
            """)
        XCTAssertGreaterThanOrEqual(space, 0, """
            \(kind)'s header begins \(Int((-space).rounded())) points above the picker's foot, under the bar: picker \
            \(bar), its content from \(top)
            """)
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
