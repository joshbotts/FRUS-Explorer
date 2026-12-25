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

/// The reader's rail opens the three Series Maps on its document, and Chronology a week either side of its date
/// (row L147, #2272 and #2276).
///
/// ## The gaps
/// - **On the Map held the document on Meaning alone (#2272).** The rail's *On the Map* opens Series Maps with its
///   document revealed on *Meaning*, the semantic map. The window offers *Timeline* and *Cross-References* beside it,
///   and on the code before L147 neither held the document: *Timeline* opened with no day chosen and *Cross-References*
///   with no document, so the reader had to find it again in a series of 314,616. The owner chose one tile with a
///   choice of the three maps (answer 674): on the code before L147 *On the Map* offered none, and opened *Meaning*.
/// - **No way from a document to what else happened around it (#2276).** Chronology lists the documents on this device
///   by day, and the rail had no door to it: the reader had to open Analysis Tools and type the two days.
/// - **The Timeline never brought a chosen day into view.** Its strips stayed where they were, and nothing but a tap
///   on a strip chose a day until L147 held the document's, so its decade could sit below the strips or behind the
///   day's card: in L147's pictures the card named November 9, 1960, over strips that showed the 1860s.
///
/// ## What it reads
/// The fixture volume (`frus1961-63v06`, seeded by `FRUS_UI_TEST_SEED_VOLUME`), whose first document Browse opens.
/// - The three map tests open *On the Map*'s menu and choose a map from it by its name. The menu's three items must be
///   on screen before Series Maps is, since an iPad's window names its maps in its picker too, and the window must
///   open on the map chosen, by its header (`seriesMaps.header.<map>`). *Meaning* must show its card for the document
///   revealed, naming `frus1961-63v06 · d1`. *Timeline* must show its day's card (`seriesMaps.dayCard`) on November 9,
///   1960, the day the series' dates give the volume's `d1`, Khrushchev's message to the President-elect: the series
///   maps are bundled, so they date the real volume's document, not the fixture's. Its strips must then show the
///   1960s' row whole, inside their scroll view, and above the day's card where the card stands over the strips' foot,
///   as on an iPad. *Cross-References* must show its document's card (`seriesMaps.documentCard`) naming
///   `frus1961-63v06 · d1`.
/// - The Chronology test taps the rail's tile by its identifier (`researchRail.tile.chronology`), whose words are the
///   owner's, and reads the two date pickers' days, as `ChronologyFirstRangeTests` does. The fixture's `d1` is dated
///   January 1, 1962 on this device, by its dateline, so Chronology must open on December 25, 1961 to January 8, 1962,
///   loaded, with the document listed.
/// - Meaning's header must begin below the bar's picker with the document's card shown (the owner's answer 676), as
///   `SeriesMapsViewsTests` reads it.
///
/// ## Devices
/// iPhone 17, `OS=27.0`, and iPad Pro 13-inch (M5), `OS=27.2`, in Windowed Apps, as a simulator made for the run is;
/// nothing skips. On an iPhone the rail, the map and Chronology are sheets; on an iPad the rail is a column and the map
/// and Chronology open in windows of their own, which the next launch restores, so each iPad test runs alone on a
/// fresh boot with the app removed first. The runbook's entry has the measurements.
///
/// Version history:
///   1.0 — L147 (#2272, #2276): initial implementation
///   1.1 — 2026-12-25 (R14): touches the menu's item again while the menu stays open, since a touch there can be lost
@MainActor
final class ResearchRailMapsTests: XCTestCase {

    private var app: XCUIApplication!
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    /// The fixture volume, as `AuxWindowCloseTests` and `ChronologyRangeFixture` seed it.
    private static let seededVolumeId = "frus1961-63v06"
    /// The fixture's first document (`UITestVolumeSeeder.documentTitles`).
    private static let documentTitle = "UI Test Document One"
    /// The rail's tile that opens Series Maps, a menu of its three maps since L147 (`RailTileCopy.semanticMap`).
    private static let onTheMap = "On the Map"
    /// Series Maps' three maps, as the menu and the window's picker name them, and the raw value of each one's
    /// `SeriesViewsModel.Kind`, which its header's identifier ends with (`SeriesMapsHeader.identifierPrefix`).
    private static let maps = ["Meaning": "map", "Timeline": "chronology", "Cross-References": "crossReferences"]
    /// `SeriesMapsHeader.identifierPrefix`.
    private static let headerPrefix = "seriesMaps.header."
    /// The rail's tile that opens Chronology on the weeks around the document's date, found by its identifier, since
    /// its words are the owner's to choose.
    private static let chronologyTile = "researchRail.tile.chronology"
    /// `SeriesDayCard.identifier` and `SeriesDocumentCard.identifier`, repeated because a UI-test target cannot import
    /// the app.
    private static let dayCard = "seriesMaps.dayCard"
    private static let documentCard = "seriesMaps.documentCard"
    /// The day the series' bundled dates give the real `frus1961-63v06` `d1`, as the day's card names it in English
    /// (`SeriesMapsExport.dayName`).
    private static let documentsSeriesDay = "November 9, 1960"
    /// How the document's card names it (`SeriesDocumentCard`: its volume and its id).
    private static let documentsSeriesName = "frus1961-63v06 · d1"
    /// The Timeline (`SeriesChronologyView.identifier`), whose strips scroll.
    private static let timeline = "seriesMaps.chronology"
    /// How VoiceOver's reading of the day's decade row begins (`SeriesMapsExport.decadeName` and a colon).
    private static let documentsDecadeRow = "1960s:"
    /// The two days Chronology must open on: a week before and after January 1, 1962, the fixture's `d1`.
    private static let weekStart = "1961-12-25"
    private static let weekEnd = "1962-01-08"
    /// Long, because a wait that is met returns at once and this Mac is not always quiet.
    private static let patience: TimeInterval = 30
    /// Longer for the maps, which load lazily (`SeriesMapsViewsTests`' patience).
    private static let mapPatience: TimeInterval = 90

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_VOLUME"] = Self.seededVolumeId
        // The fixture's subseries alone, as `AuxWindowCloseTests` walks it, and no semantic shard fetched over the
        // network: the map's three views need only the bundled files.
        app.launchArguments = UITestLaunch.arguments(startingOn: .browse)
            + ["-frus.filterDownloadedOnly", "YES", "-frus.semantic.autoDownloadShards", "<false/>"]
        app.launch()
    }

    override func tearDown() async throws {
        // The map and Chronology are windows on an iPad, which the next launch restores unless they are closed.
        UITestPresentation.dismissAnyPresentation(in: app)
        app?.terminate()
        app = nil
    }

    // MARK: - Tests

    /// *On the Map* ▸ *Meaning* reveals the document on the semantic map, with its card, as the tile did alone before
    /// it was a menu.
    func testOnTheMapHoldsTheDocumentOnMeaning() throws {
        try openTheMapFromTheRail(choosing: "Meaning")
        let name = app.staticTexts.matching(NSPredicate(format: "label == %@", Self.documentsSeriesName)).firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: Self.mapPatience), """
            On the Map ▸ Meaning opened the semantic map, and it shows no card for the document, \
            \(Self.documentsSeriesName). Texts on screen: \(texts())
            """)
        keepScreenshot(named: "Meaning, from On the Map")
        try expectMeaningsHeaderBelowTheBar()
    }

    /// *On the Map* ▸ *Timeline* shows the document's day, chosen, with its card, and its decade's row in view.
    func testOnTheMapHoldsTheDocumentsDayOnTheTimeline() throws {
        try openTheMapFromTheRail(choosing: "Timeline")
        let card = element(Self.dayCard)
        XCTAssertTrue(card.waitForExistence(timeout: Self.patience), """
            On the Map opened Series Maps on the document, and Timeline shows no day chosen: the window does not hold \
            the document's day (#2272). Texts on screen: \(texts())
            """)
        keepScreenshot(named: "Timeline, from On the Map")
        XCTAssertTrue(texts(in: card).contains(Self.documentsSeriesDay), """
            Timeline's card is not the document's day, \(Self.documentsSeriesDay). Its texts: \(texts(in: card))
            """)
        expectTheDaysDecadeInView(card: card)
    }

    /// *On the Map* ▸ *Cross-References* shows the document, chosen, with its card.
    func testOnTheMapHoldsTheDocumentOnTheCrossReferences() throws {
        try openTheMapFromTheRail(choosing: "Cross-References")
        let card = element(Self.documentCard)
        XCTAssertTrue(card.waitForExistence(timeout: Self.patience), """
            On the Map opened Series Maps on the document, and Cross-References shows no document chosen: the window \
            does not hold the document (#2272). Texts on screen: \(texts())
            """)
        keepScreenshot(named: "Cross-References, from On the Map")
        XCTAssertTrue(texts(in: card).contains(Self.documentsSeriesName), """
            Cross-References' card is not the document's, \(Self.documentsSeriesName). Its texts: \(texts(in: card))
            """)
    }

    /// The rail's tile opens Chronology on the week before and after the document's date, loaded, with the document in
    /// its list.
    func testTheRailOpensChronologyOnTheDocumentsWeek() throws {
        openTheFixtureDocumentInBrowse()
        try openTheRail()
        let tile = app.buttons[Self.chronologyTile].firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: 10), """
            The rail has no tile that opens Chronology around the document's date (#2276). Buttons on screen: \
            \(buttonLabels())
            """)
        keepScreenshot(named: "The rail, with Chronology's tile")
        tile.tap()
        XCTAssertTrue(waitUntil(timeout: Self.patience) { self.rangePickers().count >= 2 }, """
            The tile opened no Chronology with its From and To. Texts on screen: \(texts())
            """)
        let loaded = app.buttons["Search in this range"].firstMatch
        XCTAssertTrue(loaded.waitForExistence(timeout: Self.patience), """
            Chronology loaded no document in the week, where the fixture has three. Buttons on screen: \(buttonLabels())
            """)
        keepScreenshot(named: "Chronology, from the rail")
        let pickers = rangePickers()
        let from = pickers.first.flatMap { Self.shownDay(of: $0) }
        let to = pickers.dropFirst().first.flatMap { Self.shownDay(of: $0) }
        XCTAssertEqual(from, Self.weekStart, "Chronology's From is not a week before the document's date, January 1, 1962")
        XCTAssertEqual(to, Self.weekEnd, "Chronology's To is not a week after the document's date, January 1, 1962")
        let row = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS[c] %@", Self.documentTitle)).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), """
            Chronology's week does not list the document it was opened from. Texts on screen: \(texts())
            """)
    }

    // MARK: - Steps

    /// Opens the fixture's first document and its rail, chooses `map` from *On the Map*'s menu, and waits until Series
    /// Maps shows that map, by its header.
    ///
    /// **The menu's items must be on screen while no map is.** On the code before L147 *On the Map* opened the window
    /// on *Meaning* at once, and an iPad's window names the three maps as its picker's segments, which a query for a
    /// button of a map's name finds: an item tapped there would choose the map in the window, not in the rail. Items
    /// are read before headers, so a window that appeared between the two reads is still seen.
    /// - Parameter map: *Meaning*, *Timeline* or *Cross-References*.
    private func openTheMapFromTheRail(choosing map: String) throws {
        let kind = try XCTUnwrap(Self.maps[map], "Series Maps has no map named \(map)")
        openTheFixtureDocumentInBrowse()
        try openTheRail()
        let tile = app.buttons.matching(NSPredicate(format: "label == %@", Self.onTheMap)).firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: Self.patience), """
            The rail has no \(Self.onTheMap) tile. Buttons on screen: \(buttonLabels())
            """)
        let items = Self.maps.keys.map { app.buttons.matching(NSPredicate(format: "label == %@", $0)).firstMatch }
        let anyHeader = app.otherElements
            .matching(NSPredicate(format: "identifier BEGINSWITH %@", Self.headerPrefix)).firstMatch
        var offered = false
        for _ in 0..<3 where !offered {
            WindowedAppsGrip.closeTheGuideIfPresent(in: app)
            if tile.isHittable { tile.tap() }
            offered = waitUntil(timeout: 10) { items.allSatisfy { $0.exists } && !anyHeader.exists }
        }
        keepScreenshot(named: "On the Map's menu")
        XCTAssertTrue(offered, """
            \(Self.onTheMap) offers no menu of Meaning, Timeline, and Cross-References before Series Maps opens \
            (#2272). Buttons on screen: \(buttonLabels())
            """)
        // A touch on an item of an open menu can be lost: in R14's run of 2026-12-25, on the iPad under 27.2, the menu stood open
        // to the test's end. So the item is touched again when its menu still stands two seconds later, three times at most, and
        // the log says so. It's looked for in the menu's list alone, since the window that opens has segments of the same names.
        let item = app.collectionViews.buttons.matching(NSPredicate(format: "label == %@", map)).firstMatch
        var touches = 0
        while item.exists && touches < 3 {
            item.tapAtItsMiddle()
            touches += 1
            _ = waitUntil(timeout: 2) { !item.exists }
        }
        if touches != 1 { print("[ResearchRailMapsTests] \(map) took \(touches) touches in the rail's menu") }
        XCTAssertTrue(app.otherElements[Self.headerPrefix + kind].firstMatch.waitForExistence(timeout: Self.mapPatience),
                      """
            \(Self.onTheMap) ▸ \(map) opened no Series Maps showing \(map). Buttons on screen: \(buttonLabels())
            """)
        keepScreenshot(named: "Series Maps, from On the Map ▸ \(map)")
    }

    /// Requires Meaning's header to begin below the bar's picker, as `SeriesMapsViewsTests.expectTheHeaderUnderTheBar`
    /// measures it (the owner's answer 676): with the document's card shown, on the code before L147 it began 3 points
    /// above the picker's foot on an iPhone 17, under the bar's Done. Read from one snapshot of the header.
    private func expectMeaningsHeaderBelowTheBar() throws {
        let header = app.otherElements[Self.headerPrefix + "map"].firstMatch
        let picker = SeriesMapsPicker.isMenu(in: app) == true
            ? app.buttons[SeriesMapsPicker.identifier].firstMatch
            : app.segmentedControls[SeriesMapsPicker.identifier].firstMatch
        XCTAssertTrue(header.exists && picker.exists, "Meaning shows no header or no picker. Buttons: \(buttonLabels())")
        let root = try header.snapshot()
        var tops: [CGFloat] = []
        var stack = [root]
        while let node = stack.popLast() {
            if [.staticText, .image, .button].contains(node.elementType), !node.frame.isEmpty {
                tops.append(node.frame.minY)
            }
            stack.append(contentsOf: node.children)
        }
        let top = try XCTUnwrap(tops.min(), "Meaning's header shows nothing: \(root.frame)")
        XCTAssertGreaterThanOrEqual(top, picker.frame.maxY, """
            Meaning's header begins above the bar's picker, under the bar: the picker \(picker.frame), the header's \
            content from \(top)
            """)
    }

    /// Requires the Timeline's row for the document's decade, the 1960s, whole in view: inside the strips' scroll view,
    /// and above the day's card where the card stands over the strips' foot (an iPad's width; on an iPhone the card
    /// stands under the view, clear of the strips). It waits, since the strips scroll once the day is chosen.
    ///
    /// The rows are in a plain stack, so XCUI holds every one of them with its frame, the ones out of view too.
    /// - Parameter card: The day's card, already found.
    private func expectTheDaysDecadeInView(card: XCUIElement) {
        let strips = element(Self.timeline).scrollViews.firstMatch
        XCTAssertTrue(strips.waitForExistence(timeout: Self.patience), """
            Timeline shows no strips. Texts on screen: \(texts())
            """)
        let row = strips.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", Self.documentsDecadeRow)).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: Self.patience), """
            Timeline has no row that VoiceOver reads as \(Self.documentsDecadeRow)… Texts on screen: \(texts())
            """)
        var seen = ""
        let inView = waitUntil(timeout: 10) {
            // The screen bounds it too, should the strips' own frame run past it in a sheet that scrolls.
            let rowFrame = row.frame, stripsFrame = strips.frame.intersection(app.frame)
            let cardFrame: CGRect? = card.exists ? card.frame : nil
            let cardText = cardFrame.map { "\($0)" } ?? "gone"
            seen = "the row \(rowFrame), the strips on screen \(stripsFrame), the card \(cardText)"
            guard !stripsFrame.isNull, rowFrame.minY >= stripsFrame.minY - 1, rowFrame.maxY <= stripsFrame.maxY + 1
            else { return false }
            if let cardFrame, cardFrame.intersects(stripsFrame), rowFrame.maxY > cardFrame.minY + 1 { return false }
            return true
        }
        keepScreenshot(named: "Timeline, the day's decade")
        XCTAssertTrue(inView, """
            Timeline holds the document's day, \(Self.documentsSeriesDay), and its decade's row is not in view: the \
            strips did not scroll to it. Frames, in points: \(seen)
            """)
    }

    /// Browse ▸ Subseries ▸ the fixture's subseries ▸ its volume ▸ its compilation ▸ its first document, indexing on
    /// the way if this is a cold run: `RailAtCompactWidthTests`' walk, which needs `-frus.filterDownloadedOnly YES`.
    ///
    /// **The guide can take the walk's first tap.** A fresh install's first launch indexes the fixture, and the FRUS
    /// Research Guide opens over Browse 0.6 s after the queue begins (`IndexingGuideSheetModifier`). In L147's first
    /// gap run it took the Subseries tile's tap in the first test on the iPhone 17 and in one of the three on the iPad,
    /// each on a fresh install, and the walk stopped at the subseries' row. So the walk closes the guide before the
    /// tile and before each row, and taps the tile until the subseries' directory opens.
    private func openTheFixtureDocumentInBrowse() {
        XCTAssertTrue(navigator.select(.browse, resolveTimeout: 15).tapped, "no Browse tab")
        let tile = app.buttons["browse.root.subseriesTile"].firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: Self.patience), "Browse's root shows no Subseries tile")
        // A row of the directory, and not the root's tile, whose label also begins with the word.
        let directory = app.buttons.matching(NSPredicate(
            format: "label BEGINSWITH 'Subseries ' AND identifier != 'browse.root.subseriesTile'")).firstMatch
        for attempt in 0..<3 where !directory.exists {
            WindowedAppsGrip.closeTheGuideIfPresent(in: app)
            if tile.isHittable { tile.tap() }
            _ = directory.waitForExistence(timeout: attempt == 0 ? 5 : 10)
        }
        openRow(beginningWith: "Subseries 1961-63", "the fixture's subseries")
        openRow(containing: "Kennedy-Khrushchev", "the fixture volume")
        openRow(containing: "UI Test Compilation", "the fixture's compilation")
        let indexNow = app.buttons["Index Now"]
        if indexNow.waitForExistence(timeout: 5), indexNow.isEnabled { indexNow.tap() }
        WindowedAppsGrip.closeTheGuideIfPresent(in: app)
        // Indexing a cold run's volume lists the documents, which can take a while; the row's tap scrolls to it.
        _ = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", Self.documentTitle)).firstMatch
            .waitForExistence(timeout: 60)
        openRow(containing: Self.documentTitle, Self.documentTitle)
        XCTAssertTrue(app.navigationBars[Self.documentTitle].waitForExistence(timeout: Self.patience),
                      "The row did not open \(Self.documentTitle) in Browse")
    }

    /// Opens the rail where it is not showing: its Cite tile, which shows wherever the rail does, is the mark. On an
    /// iPhone the toggle opens the rail as a sheet; on an iPad the rail is a column, on by default.
    private func openTheRail() throws {
        let cite = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Cite")).firstMatch
        if cite.waitForExistence(timeout: 5) && cite.isHittable { return }
        let toggle = app.buttons["researchRailToggle"].firstMatch
        if toggle.waitForExistence(timeout: Self.patience) && toggle.isHittable {
            toggle.tap()
        } else {
            let more = app.navigationBars.buttons["More"].firstMatch
            XCTAssertTrue(more.waitForExistence(timeout: Self.patience),
                          "The reader's toolbar has no rail toggle or overflow")
            more.tap()
            let item = app.buttons["Research rail"].firstMatch
            XCTAssertTrue(item.waitForExistence(timeout: Self.patience), "The toolbar's overflow has no Research rail")
            item.tap()
        }
        XCTAssertTrue(cite.waitForExistence(timeout: Self.patience), "The rail did not open: no Cite tile")
    }

    /// Taps the button whose label contains `text`, scrolling to it first.
    private func openRow(containing text: String, _ what: String) {
        tapRow(app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", text)).firstMatch, what)
    }

    /// Taps the button whose label begins with `text`, scrolling to it first.
    private func openRow(beginningWith text: String, _ what: String) {
        tapRow(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", text)).firstMatch, what)
    }

    /// Scrolls Browse's detail pane to `row`, named `what` in a failure, and taps it: `RailAtCompactWidthTests`' drag,
    /// taken in the window's own frame at 80% of its width, which is the detail pane whether or not a list pane is
    /// drawn.
    private func tapRow(_ row: XCUIElement, _ what: String) {
        WindowedAppsGrip.closeTheGuideIfPresent(in: app)
        var found = row.waitForExistence(timeout: 5) && row.isHittable
        var scrolls = 0
        let window = app.windows.firstMatch
        while !found && scrolls < 16 {
            WindowedAppsGrip.closeTheGuideIfPresent(in: app)
            window.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.75))
                .press(forDuration: 0.05, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.8, dy: 0.35)),
                       withVelocity: .slow, thenHoldForDuration: 0.1)
            Thread.sleep(forTimeInterval: 0.6)
            scrolls += 1
            found = row.exists && row.isHittable
        }
        XCTAssertTrue(found, "No row for \(what) after \(scrolls) scrolls: was the fixture seeded?")
        row.tap()
        Thread.sleep(forTimeInterval: 0.8)
    }

    // MARK: - Reading the screen

    /// The element with `identifier`, of any type.
    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    /// The labels of the texts inside `element`, read from one snapshot of it (see `labels(ofType:in:upTo:)`).
    private func texts(in element: XCUIElement) -> [String] {
        labels(ofType: .staticText, in: element, upTo: .max)
    }

    /// Chronology's two compact date pickers, From before To: by row, then along it. A picker's calendar, while it is
    /// open, is a date picker too, and the tallest, so only the compact ones count (`ChronologyFirstRangeTests`).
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

    /// The day a compact picker shows, as `yyyy-MM-dd`, from what it draws (*Dec 25, 1961*); `nil` when nothing it draws
    /// reads as a date.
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

    /// The `yyyy-MM-dd` day a date names as a compact picker draws it (*Dec 25, 1961*), or `nil`.
    private static func day(fromShown text: String) -> String? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "MMM d, yyyy"
        guard let date = formatter.date(from: text.trimmingCharacters(in: .whitespacesAndNewlines)) else { return nil }
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    /// The labels of the first texts on screen, for a failure's message.
    private func texts() -> String {
        labels(ofType: .staticText, in: app, upTo: 40).joined(separator: " | ")
    }

    /// The labels of the first buttons on screen, for a failure's message.
    private func buttonLabels() -> String {
        labels(ofType: .button, in: app, upTo: 60).joined(separator: " | ")
    }

    /// The non-empty labels of the elements of `type` inside `root`, in the tree's order, at most `limit` of them.
    ///
    /// Read from one snapshot of the tree (`XCUIElement.snapshot()`), as `MeaningResultsSeamTests`' frames are.
    /// `allElementsBoundByIndex` resolves each element in its turn, and in L147's second gap run (iPhone 17, iOS 27.0)
    /// a text that went away between the count and its turn failed the test inside a failure's message, so the run
    /// recorded *No matches found for Element at index 30* in place of the message.
    private func labels(ofType type: XCUIElement.ElementType, in root: XCUIElement, upTo limit: Int) -> [String] {
        guard let tree = try? root.snapshot() else { return ["(no snapshot of the screen)"] }
        var found: [String] = []
        var stack: [any XCUIElementSnapshot] = [tree]
        while let next = stack.popLast(), found.count < limit {
            if next.elementType == type, !next.label.isEmpty { found.append(next.label) }
            stack.append(contentsOf: next.children.reversed())
        }
        return found
    }

    /// Polls `condition` every quarter second for up to `timeout` seconds.
    private func waitUntil(timeout: TimeInterval, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        repeat {
            if condition() { return true }
            Thread.sleep(forTimeInterval: 0.25)
        } while Date() < deadline
        return condition()
    }

    /// Keeps a screenshot of the whole screen, named, in the result.
    private func keepScreenshot(named name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }
}
