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

/// Closing an iPad auxiliary window returns the reader to the window they opened it from, not to
/// the Home Screen and not to a window they never opened (#1368).
///
/// ## What was wrong
/// On iPad every Analysis Tools surface but the word cloud opens as its own `WindowGroup` scene,
/// filling the screen, and the launching window goes to the background — and so do the Research
/// rail's Source Explorer, cross-reference graph and word cloud. Each surface's Done still called
/// the `dismiss()` it was written with when it was a sheet, which at the root of a window scene
/// closes the scene — and with nothing asking iPadOS to show another of the app's windows, it
/// sometimes showed the Home Screen. The process kept running; tapping the icon brought the main
/// window back exactly as it was.
///
/// ## What each test asserts
/// Before it opens anything, each case puts the launching window into a state a NEW main window
/// cannot have: Browse's Subseries directory for the Analysis Tools cases, a document open in Browse
/// for the rail cases. After Done it requires, in order, that the app is **foreground**, that the
/// marked state is what is on screen (hittable — the element tree keeps a backgrounded window's
/// elements), and that the tree holds no more Browse tab items than before — a new main window
/// brings its own tab bar. So a close that opened a brand-new main window instead of bringing the
/// launcher forward fails, where a check for "some Browse screen with an Analysis Tools button"
/// would pass it: a new window opens on Browse, because `UITestLaunch` pins that tab. The
/// foreground check waits for the scene transition to finish first: read immediately after the
/// tap, the app still reports `.runningForeground` on the way to the Home Screen, which would pass
/// the defect. The hand-off case's mark after the close is the volume it handed to Browse, checked
/// before the foreground state (see the case).
///
/// **This suite needs an iPad destination, and it self-skips on an iPhone**, where every one of
/// these surfaces is a sheet and Done has always closed it. A run on an iPhone is therefore a
/// skip, never a pass. The Analysis Tools cases also need Browse's two-pane (820 pt of width, every
/// iPad Pro in portrait): their mark is drawn in its detail pane, and a narrower iPad skips them,
/// naming the width it measured.
///
/// **Which cases guard against the Home Screen depends on the runtime and the multitasking mode.**
/// On `v2`, on iPad Pro 13-inch (M5), iPadOS did not drop every surface to the Home Screen, and
/// which ones it dropped varied (`Planning/DEVELOPMENT-PLAN.md`, 2026-09-24):
/// - **iOS 27.0, Windowed Apps** (a fresh iOS 27.0 simulator's default) — Archival Analytics' Done,
///   Semantic Analytics' Done and the citing-volume hand-off dropped to the Home Screen, identically
///   in three runs and again in review round 1's; Chronology, Corpus, Person and Cross-Reference
///   Analytics came back to the main window even on `v2`, and so did round 1's three rail cases
///   and its document-window case (one run): iPadOS brought back the window the reader came from.
/// - **iPadOS 26.5, Windowed Apps** — the hand-off dropped in one run of two, and nothing else did.
/// - **iOS 27.0, Full Screen Apps** — nothing dropped to the Home Screen, but in the one run
///   Cross-Reference Analytics' window was still on screen after its Done, so that case failed on
///   `v2` there.
/// - **iOS 27.0, Stage Manager** — nothing failed.
///
/// Against the Home Screen drop, then, Chronology, Corpus and Person are controls everywhere
/// measured, Cross-Reference is a control except in Full Screen Apps, and round 1's four cases are
/// controls where they were measured (iOS 27.0, Windowed Apps). Since review round 1 every case is
/// also a guard against a close that opens a new main window — that is what the launcher's mark and
/// the tab-item count measure; all eleven failed under that mutant in iOS 27.0 Windowed Apps — and
/// the document-window case against round 0's code, which fronted the main window instead. The
/// mode is set in the simulator's Settings ▸ Multitasking & Gestures, persists per install, and no
/// launch argument can set it.
///
/// Version history:
///   1.0 — Session 2026-09-24: #1368
///   1.1 — #1368 review round 1: the launcher is marked before the aux window opens and the Browse
///         tab items are counted, so fronting the launcher is told apart from opening a new main
///         window; the hand-off case asserts the handed volume is on screen; the rail's Source
///         Explorer, graph and word cloud are driven from a seeded document; and a tool opened in
///         the standalone document window closes back to that window
///   1.2 — #1694: the walk to the fixture document opens the fixture's subseries by name; the
///         launcher's mark is still any subseries row
///   1.3 — L40 (D1, decision 179): `testAWindowClosedWithDoneIsNotBackAtTheNextLaunch`, the iPad check:
///         after Done, a quit and a relaunch, the app switcher holds the main window alone
///   1.4 — L93 (the owner's answer 146): the map's window is opened by its new name, *Series Maps*
///   1.5 — L125 (#2214): `testADocumentWindowLeftOpenAtAQuitComesBackAsItself`: a document's own window, in
///         front when the app quits, is in front at the next launch, where a second main window was. `tearDown`
///         closes that window from the app switcher after the cases that open one
///   1.6 — L125: `testALinkOpensInTheMainWindowWhileADocumentWindowIsInFront`: a link from another app, which a
///         document's own window in front kept and did nothing with
///   1.7 — L142 (#2247): L40's case compares the app switcher's windows by scene, before the window opens and after
///         the relaunch, where it counted them; `testAFloatingWindowClosedWithDoneIsNotBackAtTheNextLaunch` floats the
///         window before Done
///   1.8 — L153 (#2247, the owner's answer 664): #1368's guard waits for the app to come forward, since a window
///         narrower than the screen now closes before the main window comes forward; `tearDown` closes a document's own
///         window by its scene, which each case that opens one reads from the app switcher first, where it took the card
///         at one end of the switcher's list
///   1.9 — L166 (#2320): launches with the Research rail open, which the rail cases open their tools from, where it
///         took the setting an earlier suite left stored
///   1.10 — R14: closes the guide that opens while the volume is indexed for the first time, over Browse, where the
///         first case on a new simulator tapped behind it
///   1.11 — 2026-12-28 (row L181): L40's case skips on a window that opened narrower than the screen, and says why;
///         #1368's guard lets XCTest wait for the app, whose state it could miss while it slept
///   1.12 — 2026-12-30 (row L196): `testChronologyLeftOpenAtAQuitComesBackAsItWasLeft`: the days, the order and the chart
///         that the reader left, where the window came back on the days it had been opened with
///   1.13 — 2027-01-02 (row L217): `testTheGraphsListButtonSaysWhetherTheListIsOpen`, which is about no window's close: it reads
///         a button in the bar of an iPad's graph, and this suite is the one that opens that window from a document
@MainActor
final class AuxWindowCloseTests: XCTestCase {

    var app: XCUIApplication!

    /// Read through a closure: `setUp` mints a fresh `XCUIApplication` per test (#1278).
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    /// The fixture volume the rail cases open — the one `TwoPaneDocumentTests` and
    /// `CompilationDocumentsTests` seed, so one `UITestVolumeSeeder` fixture serves all three.
    private static let seededVolumeId = "frus1961-63v06"

    /// The seeded volume's subseries, as its row's label begins (#1694): a real volume of a later
    /// subseries on the simulator puts its row first (see `CompilationDocumentsTests`).
    private static let seededSubseriesLabel = "Subseries 1961-63"

    /// The compilation `<head>` in the seeded fixture. Must match `UITestVolumeSeeder`.
    private static let compilationTitle = "UI Test Compilation"

    /// The first document `<head>` in the seeded fixture. Must match `UITestVolumeSeeder`.
    private static let firstDocumentTitle = "UI Test Document One"

    /// The second document `<head>` in the seeded fixture. Must match `UITestVolumeSeeder`.
    private static let secondDocumentTitle = "UI Test Document Two"

    /// The Research rail header's "open in a new window" button — present only while a document is
    /// open, which makes it the rail cases' mark.
    private static let openInNewWindowLabel = "Open document in a new window"

    /// Whether this test opened a document's own window, which `tearDown` then closes (L125).
    private var openedADocumentWindow = false

    /// The app's windows in the app switcher, by scene, before this test opened a document's own window: `tearDown`
    /// closes the one window not among them (L153).
    private var scenesBeforeTheDocumentWindow: Set<String> = []

    override func setUp() async throws {
        continueAfterFailure = false
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, """
            #1368 is an iPad defect: these surfaces open as window scenes only where the app may \
            open more than one window. On an iPhone each is a sheet, and this suite would measure \
            nothing — run it on an iPad Pro 13-inch (M5).
            """)
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        // The rail cases need the Research rail. Its setting is stored, so a suite that closed it would leave it
        // closed for this one (#2320).
        app.launchArguments = UITestLaunch.arguments() + ["-frus.document.researchPanel.visible", "YES"]
    }

    override func tearDown() async throws {
        // Close what is open, then terminate (#1279): an aux window left open is restored by the
        // next launch, and the next test would find no tab bar at all.
        UITestPresentation.dismissAnyPresentation(in: app)
        // A document's own window has no Done, and the next launch would open on it (L125).
        let notClosed = openedADocumentWindow ? closeTheDocumentWindowFromTheAppSwitcher() : nil
        app?.terminate()
        app = nil
        // Last, since a failure stops the case: the window the teardown couldn't tell is still open (L153).
        if let notClosed { XCTFail(notClosed) }
    }

    // MARK: - Done, one Analysis Tools surface at a time

    /// Chronology's window (`chronologyScene`).
    func testChronologyDoneReturnsToTheMainWindow() throws {
        try openAndClose("Chronology")
    }

    /// Corpus Analytics' window (`corpusAnalyticsScene`).
    func testCorpusAnalyticsDoneReturnsToTheMainWindow() throws {
        try openAndClose("Corpus Analytics")
    }

    /// Person Analytics' Trends window (`personAnalyticsScene`) — the menu offers each mode as its
    /// own window where windows exist, so the item is a submenu.
    func testPersonAnalyticsDoneReturnsToTheMainWindow() throws {
        try openAndClose("Person Analytics", submenuItem: "Trends")
    }

    /// Cross-Reference Analytics' window (`crossReferenceAnalyticsScene`).
    func testCrossReferenceAnalyticsDoneReturnsToTheMainWindow() throws {
        try openAndClose("Cross-Reference Analytics")
    }

    /// Archival Analytics' window (`archivalAnalyticsScene`), reached through the tab shell's
    /// hand-off rather than `BrowserView`, unlike the other five.
    func testArchivalAnalyticsDoneReturnsToTheMainWindow() throws {
        try openAndClose("Archival Analytics")
    }

    /// The semantic map's window (`semanticMapScene`) — one of the four surfaces #1368 observed. *Series Maps* since L93
    /// (the owner's answer 146), its menu item named so; the test's name keeps the window's old one.
    func testSemanticAnalyticsDoneReturnsToTheMainWindow() throws {
        try openAndClose("Series Maps")
    }

    // MARK: - After the next launch (L40, decision 179)

    /// L40's iPad check (decision 179): Cross-Reference Analytics closed with Done, the app quit and
    /// launched again, and the app's windows read where the reader sees them, in the app switcher.
    ///
    /// On the iPhone Duo, before L40, a window closed this way stayed one of the app's windows: the
    /// next launch read "2 Views Open", and the views switcher drew it (D1). It was never connected
    /// again, only listed, so the windows are the switcher's and not the element tree's. Measured on an
    /// iPad Pro 13-inch (M5) under iOS 27.2 in Windowed Apps, the iPad keeps the closed window's scene
    /// in the background until the app quits, and the next launch's switcher holds the main window
    /// alone. The screenshots it keeps show what the reader would see at each step.
    ///
    /// **The switcher's windows are compared by scene, before the window opens and after the relaunch
    /// (#2247, L142).** Until L142 the case counted the cards and required one, so it failed on an iPad
    /// that held windows an earlier run had left (R11, `6F46E6FA`, 2026-12-11). A card's identifier
    /// names its window's scene, so a window open before the case began is in both sets, and the
    /// closed window, were it back, would be in the second alone.
    ///
    /// **It judges a window the screen's width, and skips on a narrower one (L181).** In a run of the whole suite the
    /// floating window's case comes before this one. Once it has narrowed its window, iPadOS opens every later one
    /// narrow until the simulator is erased, and since L153 a narrow window closes in the other order. So this case
    /// passed on a narrow window there, and said nothing of the one it is for.
    func testAWindowClosedWithDoneIsNotBackAtTheNextLaunch() throws {
        var before: Set<String> = []
        var opened: (window: CGRect, screen: CGRect)?
        try openAndClose("Cross-Reference Analytics", afterMarking: { before = self.windowScenesBeforeOpening() },
                         beforeDone: { opened = self.theAnalyticsWindowAndTheScreen() })
        let frames = try XCTUnwrap(opened, "The case never reached its window")
        print("[AuxWindowCloseTests] Cross-Reference Analytics' window opened \(frames.window), on a screen of "
              + "\(frames.screen.size)")
        try XCTSkipIf(frames.window.width < frames.screen.width - 1, """
            Cross-Reference Analytics' window opened narrower than the screen (\(frames.window) on \(frames.screen)), \
            and this case is about a window the screen's width: the narrower one's is \
            testAFloatingWindowClosedWithDoneIsNotBackAtTheNextLaunch. An earlier case narrowed a window here, and \
            iPadOS opens each later one at that width. Erase the simulator, and run this case alone. Done closed the \
            window.
            """)
        assertTheClosedWindowIsNotBack(since: before)
    }

    /// L40's case with the window floating before Done (#2247, L142): narrower than the screen, 899 points
    /// if it opened full width, the width R11's window had.
    ///
    /// In R11's runs (iPadOS 27.2, 2026-12-11) the closed window was listed after the relaunch once,
    /// on the long-used `6F46E6FA`, where it had floated at 899 × 1,376 points. In the three runs
    /// after, it opened full screen and was not listed. This case asks whether floating is the
    /// cause: a pass here, on a fresh iPad, says a floated window closes for good too. A window
    /// floats only in Windowed Apps: where it stays the screen's width, the case closes it with Done
    /// and skips, naming the setting.
    ///
    /// It failed on 1.1.1's base, 4 of 4 (L142 and L153), and passes since L153 (#2247): iPadOS declined the close that
    /// followed the main window's activation, so the window stayed open in the background, and a window narrower than
    /// the screen now closes first (the owner's answer 664).
    func testAFloatingWindowClosedWithDoneIsNotBackAtTheNextLaunch() throws {
        var before: Set<String> = []
        var floated: (window: CGRect, screen: CGRect)?
        try openAndClose("Cross-Reference Analytics", afterMarking: { before = self.windowScenesBeforeOpening() },
                         beforeDone: { floated = self.floatTheWindow() })
        let frames = try XCTUnwrap(floated, "The case never reached its window")
        try XCTSkipIf(frames.window.width >= frames.screen.width - 1, """
            Cross-Reference Analytics' window stayed the screen's width (\(frames.window) on \(frames.screen)): a \
            window floats only in Windowed Apps (Settings ▸ Multitasking & Gestures). Done closed it.
            """)
        assertTheClosedWindowIsNotBack(since: before)
    }

    /// A document's own window, in front when the app quits, is in front at the next launch (#2214, L125).
    ///
    /// iPadOS opens an app on the window that was in front when it quit, and keeps the app's other windows hidden
    /// until they are asked for.
    ///
    /// Until L125 the window that came back was a main window, on Browse. SwiftUI saves a window under its group's
    /// `id:`, and under its content's type where the group has none. That type holds private ones, printed with their
    /// addresses in memory, which a simulator changes at each launch and an iPad at each restart. A saved window that
    /// no group claims is given to the first, the main window's.
    func testADocumentWindowLeftOpenAtAQuitComesBackAsItself() throws {
        launch(withFixture: true)
        try openTheFixtureDocument()
        readTheScenesBeforeTheDocumentWindow()
        let openInNewWindow = try XCTUnwrap(firstHittable(railMark),
                                            "The Research rail offers no 'Open document in a new window'.\n\(tree())")
        openedADocumentWindow = true
        openInNewWindow.tap()
        XCTAssertTrue(waitUntil(timeout: 20) { self.documentWindowIsInFront }, """
            The standalone document window did not come to the front with its rail.\n\(tree())
            """)
        keepScreenshot("1 the document's own window")

        quitFromTheHomeScreenAndRelaunch()
        let cameBack = waitUntil(timeout: 30) { self.documentWindowIsInFront }
        keepScreenshot("2 after the relaunch")
        XCTAssertTrue(cameBack, """
            The app was quit with a document's own window in front, and came back on \
            \(anyHittable(browseTabItems) ? "a main window (#2214)" : "no window showing a document").\n\(tree())
            """)
    }

    /// Chronology's window, in front when the app quits, comes back on the days that it listed, in the order and with or
    /// without the chart that the reader left it (row L196, the owner's answer 1036).
    ///
    /// Until then it came back on the days it had been opened with, oldest first and with its chart. The two launches are
    /// told different days to open Chronology on (`FRUS_UI_TEST_CHRONOLOGY_RANGE`): the first the three months that the
    /// fixture's six documents are dated in, and the second a year that has none. So a window that had kept nothing
    /// would list nothing, and *Search in this range* would not be there to find.
    func testChronologyLeftOpenAtAQuitComesBackAsItWasLeft() throws {
        app.launchEnvironment["FRUS_UI_TEST_CHRONOLOGY_RANGE"] = "\(ChronologyRangeFixture.firstDay)/\(ChronologyRangeFixture.lastDay)"
        launch(withFixture: true)
        try AnalysisToolsMenu.open("Chronology", in: app, through: navigator)
        try waitForAuxWindow("Chronology")
        let inRange = named("Search in this range"), newestFirst = named("Newest first"), showChart = named("Show chart")
        XCTAssertTrue(waitUntil(timeout: 30) { self.anyHittable(inRange) },
                      "Chronology listed none of the fixture's documents.\n\(tree())")
        for button in ["Oldest first", "Hide chart"] {
            try XCTUnwrap(firstHittable(named(button)), "Chronology's toolbar has no \(button).\n\(tree())").tap()
        }
        XCTAssertTrue(waitUntil { self.anyHittable(newestFirst) && self.anyHittable(showChart) },
                      "Chronology didn't turn its order round and put its chart away.\n\(tree())")
        keepScreenshot("1 Chronology as it was left")

        app.launchEnvironment["FRUS_UI_TEST_CHRONOLOGY_RANGE"] = "1861-01-01/1861-12-31"
        leaveForAnotherApp()
        quitFromTheHomeScreenAndRelaunch()
        let onItsDays = waitUntil(timeout: 30) { self.anyHittable(inRange) }
        keepScreenshot("2 after the relaunch")
        XCTAssertTrue(onItsDays, """
            The app was quit with Chronology in front, and didn't come back on the days it listed: \
            \(anyHittable(browseTabItems) ? "a main window is in front" : "its list is another's").\n\(tree())
            """)
        XCTAssertTrue(anyHittable(newestFirst), "Chronology came back with its order turned round.\n\(tree())")
        XCTAssertTrue(anyHittable(showChart), "Chronology came back with the chart that was put away.\n\(tree())")
    }

    /// A link tapped in another app while a document's own window is in front opens in the main window (L125).
    ///
    /// iPadOS hands a link to the app's window in front, unless that window takes none, and only a main window listens
    /// for one. Until L125 the document's window stayed in front and nothing opened, on 1.1's code as well. The app is
    /// quit and launched again before the link, so the main window is one iPadOS remembers and has not yet drawn, as
    /// after a restart of the iPad.
    func testALinkOpensInTheMainWindowWhileADocumentWindowIsInFront() throws {
        launch(withFixture: true)
        try openTheFixtureDocument()
        readTheScenesBeforeTheDocumentWindow()
        let openInNewWindow = try XCTUnwrap(firstHittable(railMark),
                                            "The Research rail offers no 'Open document in a new window'.\n\(tree())")
        openedADocumentWindow = true
        openInNewWindow.tap()
        XCTAssertTrue(waitUntil(timeout: 20) { self.documentWindowIsInFront }, """
            The standalone document window did not come to the front with its rail.\n\(tree())
            """)
        quitFromTheHomeScreenAndRelaunch()
        XCTAssertTrue(waitUntil(timeout: 30) { self.documentWindowIsInFront }, """
            The app was quit with a document's own window in front and did not come back on it.\n\(tree())
            """)

        let link = try XCTUnwrap(URL(string: "frusexplorer://document/\(Self.seededVolumeId)/d2"))
        XCUIDevice.shared.system.open(link)
        let second = app.staticTexts.matching(NSPredicate(format: "label == %@", Self.secondDocumentTitle))
        let opened = waitUntil(timeout: 30) { self.anyHittable(self.browseTabItems) && self.anyHittable(second) }
        keepScreenshot("3 after the link")
        XCTAssertTrue(opened, """
            A link to the fixture's second document, opened from another app with a document's own window in front, did \
            not bring up the main window on it. \
            \(documentWindowIsInFront ? "The document's own window kept the link." : "Another window is in front.")\n\(tree())
            """)
        showTheAppSwitcher()
        let cards = windowCards.count
        XCUIDevice.shared.press(.home)
        XCTAssertEqual(cards, 2, """
            The app switcher holds \(cards) of the app's windows where the main window and the document's own were \
            open: the link opened a window of its own rather than the main one.
            """)
    }

    // MARK: - A hand-off that closes the window

    /// Archival Analytics ▸ a collection ▸ one of its citing volumes: the row hands the volume to
    /// Browse and closes the collection sheet AND the window (#825d). In a window that closed the
    /// app's only foreground scene, and the Browse tab the volume went to was in the backgrounded
    /// launcher.
    ///
    /// **Why this exit and not Chronology ▸ Search in this range**, which the plan named: that link
    /// is drawn only over a range holding indexed documents that Chronology can date, and reaching
    /// one from here costs more than it measures. This suite seeds no volume for the Analysis Tools
    /// cases, so what Chronology would show depends on whatever that simulator's index already
    /// holds; seeding the fixture would give it dated documents (their datelines parse to January
    /// 1962), but Chronology opens on the manifest's latest year and loads nothing until its range is
    /// driven back to 1962 and Show is tapped. Archival Analytics reads bundled artifacts only and
    /// reaches a citing volume with nothing downloaded. The two exits share the close action, and
    /// the unit suite pins every one of them (`WindowTargetingTests.everyClosingExitFrontsItsTarget`
    /// and `everyClosingExitAddressesTheWindowItFronts`).
    func testArchivalCitingVolumeHandOffReturnsToTheMainWindow() throws {
        launch()
        try markTheLauncher()
        let tabItemsBefore = browseTabItemCount
        try AnalysisToolsMenu.open("Archival Analytics", in: app, through: navigator)
        try waitForAuxWindow("Archival Analytics")

        // The chart draws twelve bars; the full list is one tap away and its rows are buttons.
        let showAll = app.buttons.matching(NSPredicate(
            format: "label BEGINSWITH 'Show all' AND label CONTAINS 'collections in this era'")).firstMatch
        XCTAssertTrue(scrollTo(showAll), "No 'Show all … collections in this era' button.\n\(tree())")
        showAll.tap()

        let firstUnit = app.buttons.matching(NSPredicate(format: "label BEGINSWITH '1.'")).firstMatch
        XCTAssertTrue(firstUnit.waitForExistence(timeout: 15), "The all-units list has no first row.\n\(tree())")
        firstUnit.tap()

        // The collection's record: its citing volumes are rows reading "<title>, <volume id>".
        let citingVolume = app.buttons.matching(NSPredicate(format: "label CONTAINS ', frus'")).firstMatch
        XCTAssertTrue(scrollTo(citingVolume), "The collection sheet lists no citing volume.\n\(tree())")
        let volumeTitle = try XCTUnwrap(
            citingVolume.label.range(of: ", frus", options: .backwards).map { String(citingVolume.label[..<$0.lowerBound]) },
            "The citing-volume row '\(citingVolume.label)' does not read '<title>, <volume id>'")
        print("[AuxWindowCloseTests] citing volume: \(citingVolume.label)")
        citingVolume.tap()

        // FIRST the volume, THEN the foreground state (review round 1). Browse was selected before
        // the hand-off as well as after it, and the tree keeps a backgrounded window's elements, so
        // `isSelected(.browse)` — what this case asserted before — held on `v2` and with the Archival
        // window still open. The handed volume's title, HITTABLE, holds only when the launcher is in
        // front showing it: a new main window opens on Browse's root, and the Archival window, left
        // open, covers the launcher.
        waitForTheTransition()
        XCTAssertTrue(waitUntilAnyHittable(app.staticTexts.matching(NSPredicate(format: "label == %@", volumeTitle))), """
            After the citing volume's hand-off the volume it was handed — '\(volumeTitle)' — is not \
            on screen (app state \(app.state.rawValue); 4 is foreground). #1368: the app went to \
            the Home Screen, the Archival window did not close, or another window came forward \
            instead of the one the volume went to.\n\(tree())
            """)
        XCTAssertEqual(app.state, .runningForeground)
        assertNoNewMainWindow(since: tabItemsBefore, after: "the citing volume's hand-off")
    }

    // MARK: - The Research rail's windows (review round 1)

    /// Source Explorer's window (`SourceExplorerRequest`), from the rail's Sources tile — one of the
    /// four surfaces #1368 observed, and the only Done that reads `\.isPresented` at the root of a
    /// `NavigationStack` (`SourceExplorerWindowContent`) rather than outside its own stack.
    func testSourceExplorerDoneReturnsToTheDocument() throws {
        try openRailToolAndClose("Sources")
    }

    /// The cross-reference graph's window (`GraphWindowRequest`), from the rail's Graph tile.
    func testCrossReferenceGraphDoneReturnsToTheDocument() throws {
        try openRailToolAndClose("Graph")
    }

    /// The button that opens the list beside a document's graph says whether the list is open, by its color and to VoiceOver
    /// (L217). It's read from the bar, as VoiceOver has it, since an iPad's bar takes a button's name and leaves its value behind:
    /// the button said "Off" and "On" in the code, and nothing in the bar.
    func testTheGraphsListButtonSaysWhetherTheListIsOpen() throws {
        launch(withFixture: true)
        try openTheFixtureDocument()
        let tile = try XCTUnwrap(firstHittable(app.buttons.matching(NSPredicate(format: "label == 'Graph'"))),
                                 "The Research rail has no 'Graph' tile.\n\(tree())")
        tile.tap()
        try waitForAuxWindow("Graph")
        let button = app.navigationBars.buttons.matching(
            NSPredicate(format: "label BEGINSWITH 'Toggle reference list'")).firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 10), "The graph's bar has no button for its list.\n\(tree())")
        for state in ["Off", "On", "Off"] {
            XCTAssertTrue(waitUntil { button.label == "Toggle reference list, \(state)" }, """
                The list's button is '\(button.label)' with the value '\(button.value as? String ?? "")', and should say that the \
                list is \(state.lowercased()).
                """)
            button.tap()
        }
        app.navigationBars.buttons["Done"].firstMatch.tap()
    }

    /// The rail word cloud's window (`WordCloudScope`), from the rail's Word Cloud tile.
    func testRailWordCloudDoneReturnsToTheDocument() throws {
        try openRailToolAndClose("Word Cloud")
    }

    /// A rail tool opened in the STANDALONE document window closes back to that window — not to the
    /// main window it borrowed its identity from (review round 1, correctness#0). Round 0 fronted
    /// the main window: the document window republishes the main window's `\.sceneID`, so Source
    /// Explorer recorded the main window as its launcher.
    ///
    /// The two windows are told apart by the tab bar: the main window has one, the document window
    /// does not. Both show the fixture document and its rail, so the rail being hittable says a
    /// document is in front, and the Browse tab item NOT being hittable says it is not the main
    /// window's.
    func testARailToolOpenedInTheDocumentWindowReturnsToIt() throws {
        launch(withFixture: true)
        try openTheFixtureDocument()
        readTheScenesBeforeTheDocumentWindow()
        let tabItemsBefore = browseTabItemCount

        let openInNewWindow = try XCTUnwrap(firstHittable(app.buttons.matching(
            NSPredicate(format: "label == %@", Self.openInNewWindowLabel))),
            "The Research rail offers no 'Open document in a new window'.\n\(tree())")
        openedADocumentWindow = true
        openInNewWindow.tap()
        XCTAssertTrue(waitUntil { self.documentWindowIsInFront }, """
            The standalone document window did not come to the front with its rail.\n\(tree())
            """)

        let sources = try XCTUnwrap(firstHittable(app.buttons.matching(NSPredicate(format: "label == 'Sources'"))),
                                    "The document window's rail has no Sources tile.\n\(tree())")
        sources.tap()
        try waitForAuxWindow("Source Explorer (from the document window)")
        app.navigationBars.buttons["Done"].firstMatch.tap()

        assertInTheForeground(after: "Source Explorer's Done in a window opened from the document window")
        XCTAssertTrue(waitUntil { self.documentWindowIsInFront }, """
            After Source Explorer's Done the document window it was opened from is not the one in \
            front — \(anyHittable(browseTabItems) ? "the main window is" : "nothing of the app's is"). \
            A tool opened in the standalone document window must close back to it.\n\(tree())
            """)
        assertNoNewMainWindow(since: tabItemsBefore, after: "Source Explorer's Done")

        // The document window stays open: it has no Done, the simulator does not close it on ⌘W,
        // and XCUI reaches no window control (measured: after ⌘W it was still in front, and
        // SpringBoard's tree exposed no buttons). `tearDown` closes it from the app switcher (L125).
    }

    // MARK: - Helpers

    /// Launches the app — with the fixture volume seeded, and Browse narrowed to it, for the cases
    /// that need a document.
    private func launch(withFixture: Bool = false) {
        if withFixture {
            app.launchEnvironment["FRUS_UI_TEST_SEED_VOLUME"] = Self.seededVolumeId
            app.launchArguments += ["-frus.filterDownloadedOnly", "YES"]
        }
        app.launch()
        // The first launch on a new simulator indexes the volume, and the guide that opens meanwhile covers Browse.
        if withFixture { ChronologyRangeFixture.closeTheIndexingGuideIfItOpens(in: app) }
    }

    /// The Browse tab items in the tree, a backgrounded main window's included — which is what makes
    /// their count grow when a close opens a new main window. Measured on iOS 27.0, each main
    /// window's tab bar shows its Browse item as TWO nested buttons of the same identifier and label,
    /// so the count is twice the main windows; the tests compare it with itself, never with a window
    /// count. Not the Analysis Tools menu: with a document open, Browse's toolbar folds it into its
    /// `More` overflow control, where it is no button at all (measured: the document-window case's
    /// failure tree held no Analysis Tools button). Aux windows and the standalone document window
    /// have no tab bar, so a hittable Browse item says a MAIN window is in front.
    private var browseTabItems: XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "identifier == %@ AND label == %@",
                                         TabDestination.browse.symbol, TabDestination.browse.label))
    }

    /// How many Browse tab items the tree holds — a fixed number per main window (see
    /// ``browseTabItems``), so it rises exactly when a main window is added.
    private var browseTabItemCount: Int { browseTabItems.count }

    /// A row of Browse's Subseries directory — the launcher's mark for the Analysis Tools cases. The
    /// root's Subseries TILE is excluded by identifier: a new window has one, and its label also
    /// begins with the word.
    ///
    /// Any subseries row marks the directory as open (#1694): these cases open none of the rows, and
    /// their launch does not narrow Browse to downloaded volumes, so the simulator's volumes do not
    /// change which row comes first. The walk to the fixture document names its subseries instead.
    private var launcherMark: XCUIElement {
        app.buttons.matching(NSPredicate(
            format: "label BEGINSWITH 'Subseries ' AND identifier != 'browse.root.subseriesTile'")).firstMatch
    }

    /// Opens Browse's Subseries directory in the detail pane — a state a new main window, which
    /// opens on Browse's root with "Choose a Subseries", cannot have.
    private func markTheLauncher(file: StaticString = #filePath, line: UInt = #line) throws {
        XCTAssertTrue(navigator.select(.browse, resolveTimeout: 15, file: file, line: line).tapped,
                      "Could not open the Browse tab to mark the launcher.", file: file, line: line)
        let width = app.windows.firstMatch.frame.width
        try XCTSkipUnless(app.staticTexts["Choose a Subseries"].waitForExistence(timeout: 10), """
            Browse is a single column at \(width) pt, below the two-pane gate, so the launcher's \
            mark has no detail pane to be drawn in — run on an iPad Pro in portrait.
            """)
        let tile = app.buttons["browse.root.subseriesTile"].firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: 15), "No Subseries tile at Browse's root.\n\(tree())",
                      file: file, line: line)
        tile.tap()
        XCTAssertTrue(waitUntilHittable(launcherMark), "The Subseries directory did not open.\n\(tree())",
                      file: file, line: line)
    }

    /// Opens an Analysis Tools surface from a marked launcher, taps its Done, and asserts the
    /// launcher — not a new main window — is what came back.
    ///
    /// `afterMarking` runs once the launcher is marked, before the surface opens, and `beforeDone` once its
    /// window is in front, before its Done is tapped (#2247, L142).
    private func openAndClose(_ item: String, submenuItem: String? = nil,
                              afterMarking: (() throws -> Void)? = nil,
                              beforeDone: (() throws -> Void)? = nil,
                              file: StaticString = #filePath, line: UInt = #line) throws {
        launch()
        try markTheLauncher(file: file, line: line)
        try afterMarking?()
        let tabItemsBefore = browseTabItemCount
        try AnalysisToolsMenu.open(item, in: app, through: navigator, file: file, line: line)
        if let submenuItem {
            let entry = app.buttons[submenuItem].firstMatch
            XCTAssertTrue(entry.waitForExistence(timeout: 10),
                          "'\(item)' offers no '\(submenuItem)'.\n\(tree())", file: file, line: line)
            entry.tap()
        }
        try waitForAuxWindow(item, file: file, line: line)
        try beforeDone?()
        app.navigationBars.buttons["Done"].firstMatch.tap()
        assertInTheForeground(after: "\(item)'s Done", file: file, line: line)
        let newWindowNote = browseTabItemCount > tabItemsBefore ? "A new main window opened instead." : ""
        XCTAssertTrue(waitUntilHittable(launcherMark), """
            After \(item)'s Done the window the menu was opened from — marked by its open Subseries \
            directory — is not the one on screen. \(newWindowNote)\n\(tree())
            """, file: file, line: line)
        assertNoNewMainWindow(since: tabItemsBefore, after: "\(item)'s Done", file: file, line: line)
    }

    /// Opens a Research rail tool on the fixture document, taps its Done, and asserts the document's
    /// main window is what came back.
    private func openRailToolAndClose(_ tile: String,
                                      file: StaticString = #filePath, line: UInt = #line) throws {
        launch(withFixture: true)
        try openTheFixtureDocument(file: file, line: line)
        let tabItemsBefore = browseTabItemCount
        let button = try XCTUnwrap(firstHittable(app.buttons.matching(NSPredicate(format: "label == %@", tile))),
                                   "The Research rail has no '\(tile)' tile.\n\(tree())", file: file, line: line)
        button.tap()
        try waitForAuxWindow(tile, file: file, line: line)
        app.navigationBars.buttons["Done"].firstMatch.tap()
        assertInTheForeground(after: "the \(tile) window's Done", file: file, line: line)
        XCTAssertTrue(waitUntil { self.anyHittable(self.railMark) && self.anyHittable(self.browseTabItems) }, """
            After the \(tile) window's Done the main window showing the document it was opened \
            from is not the one on screen.\n\(tree())
            """, file: file, line: line)
        assertNoNewMainWindow(since: tabItemsBefore, after: "the \(tile) window's Done", file: file, line: line)
    }

    /// The rail header's "open in a new window" button — present only beside an open document.
    private var railMark: XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "label == %@", Self.openInNewWindowLabel))
    }

    /// True while the standalone document window is in front: a rail is hittable and no main
    /// window's tab bar is.
    private var documentWindowIsInFront: Bool {
        anyHittable(railMark) && !anyHittable(browseTabItems)
    }

    /// Browse ▸ Subseries ▸ the fixture's subseries ▸ its volume ▸ its compilation ▸ its first
    /// document, indexing on the way if this is a cold run — `TwoPaneDocumentTests`' walk.
    private func openTheFixtureDocument(file: StaticString = #filePath, line: UInt = #line) throws {
        XCTAssertTrue(navigator.select(.browse, resolveTimeout: 15, file: file, line: line).tapped,
                      "Could not open the Browse tab.", file: file, line: line)
        let tile = app.buttons["browse.root.subseriesTile"].firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: 15), "No Subseries tile at Browse's root.",
                      file: file, line: line)
        tile.tap()
        let steps: [(what: String, query: XCUIElementQuery, timeout: TimeInterval)] = [
            ("the fixture's subseries", app.buttons.matching(NSPredicate(
                format: "label BEGINSWITH %@", Self.seededSubseriesLabel)), 15),
            ("the fixture volume", app.buttons.matching(NSPredicate(
                format: "label CONTAINS[c] 'Kennedy-Khrushchev'")), 15),
            ("the fixture compilation", app.buttons.matching(NSPredicate(
                format: "label CONTAINS[c] %@", Self.compilationTitle)), 15),
        ]
        for step in steps {
            let element = step.query.firstMatch
            XCTAssertTrue(scrollTo(element, timeout: step.timeout),
                          "No row for \(step.what) — was the fixture seeded?\n\(tree())", file: file, line: line)
            element.tap()
            Thread.sleep(forTimeInterval: 0.8)
        }
        let indexNow = app.buttons["Index Now"]
        if indexNow.waitForExistence(timeout: 5), indexNow.isEnabled { indexNow.tap() }
        let document = app.buttons.matching(NSPredicate(
            format: "label CONTAINS[c] %@", Self.firstDocumentTitle)).firstMatch
        XCTAssertTrue(document.waitForExistence(timeout: 60), "No document rows at the compilation.\n\(tree())",
                      file: file, line: line)
        document.tap()
        XCTAssertTrue(waitUntil(timeout: 30) { self.anyHittable(self.railMark) }, """
            The document opened without its Research rail, so there are no rail tools to open.\n\(tree())
            """, file: file, line: line)
    }

    /// Waits for the surface's window to be the one on screen: its Done can be tapped.
    ///
    /// **Hittable, not merely present.** The element tree keeps a backgrounded window's elements:
    /// with the aux window in front, `exists` on the main window's Analysis Tools button was `true`
    /// in all seven cases of the first runs on both runtimes, measured. Whether a main window's tab
    /// bar is ALSO hittable beside the aux window is logged, not asserted — see below.
    private func waitForAuxWindow(_ item: String,
                                  file: StaticString = #filePath, line: UInt = #line) throws {
        let done = app.navigationBars.buttons["Done"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: 20) && waitUntilHittable(done),
                      "\(item) did not open in front with a Done button.\n\(tree())",
                      file: file, line: line)
        // Measured in Windowed Apps, Full Screen Apps and Stage Manager, the new window covered the
        // main one every time. Were both visible, the test would still measure the same thing —
        // where Done leaves you — so this only says so in the log.
        if anyHittable(browseTabItems) {
            print("[AuxWindowCloseTests] The main window is still hittable beside \(item)'s window; "
                  + "this multitasking mode shows both.")
        }
    }

    /// Fails when the tree holds more Browse tab items than it did before the aux window opened —
    /// another main window's tab bar, because the close asked iPadOS for a new main window instead of
    /// bringing an open one forward.
    private func assertNoNewMainWindow(since before: Int, after action: String,
                                       file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(browseTabItemCount, before, """
            After \(action) the tree holds \(browseTabItemCount) Browse tab items where it held \
            \(before) before the aux window opened: another main window's tab bar, so the close \
            opened a new main window rather than bringing the launcher forward.
            """, file: file, line: line)
    }

    /// Polls until `element` can be tapped, for up to `timeout` seconds.
    private func waitUntilHittable(_ element: XCUIElement, timeout: TimeInterval = 10) -> Bool {
        waitUntil(timeout: timeout) { element.exists && element.isHittable }
    }

    /// Polls until some element of `query` can be tapped, for up to `timeout` seconds.
    private func waitUntilAnyHittable(_ query: XCUIElementQuery, timeout: TimeInterval = 10) -> Bool {
        waitUntil(timeout: timeout) { self.anyHittable(query) }
    }

    /// Polls `condition` every quarter second for up to `timeout` seconds.
    private func waitUntil(timeout: TimeInterval = 10, _ condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        repeat {
            if condition() { return true }
            Thread.sleep(forTimeInterval: 0.25)
        } while Date() < deadline
        return false
    }

    /// The first element of `query` that can be tapped. `firstMatch` alone may be a backgrounded
    /// window's copy: with two windows showing the same document, the tree holds both rails.
    private func firstHittable(_ query: XCUIElementQuery) -> XCUIElement? {
        query.allElementsBoundByIndex.first { $0.exists && $0.isHittable }
    }

    /// The buttons that carry `label`.
    private func named(_ label: String) -> XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "label == %@", label))
    }

    /// Whether any element of `query` can be tapped.
    private func anyHittable(_ query: XCUIElementQuery) -> Bool { firstHittable(query) != nil }

    /// Waits out the scene transition after a window closes. Read at once, `state` is still
    /// `.runningForeground` while the window animates away toward the Home Screen.
    ///
    /// It turns the run loop rather than sleep (L181): XCTest hears of a change of state there, so `state` read after a
    /// sleep can be the one from before it.
    private func waitForTheTransition() {
        RunLoop.current.run(until: Date().addingTimeInterval(2.5))
    }

    /// Asserts the app is in front once the window has gone, waiting for it after the transition rather than reading
    /// once (#2247, the owner's answer 664): a window narrower than the screen closes before the main window comes
    /// forward, and iPadOS shows the Home Screen for about 0.3 s between the two. #1368's defect left the Home Screen
    /// up until the reader tapped the app's icon, which a wait of 10 s still finds.
    ///
    /// XCTest does the waiting (L181). Until then this polled `state` with `Thread.sleep`, and on an iPad just erased
    /// `state` said background for all 10 s with the app in front, since XCTest hears of a change on the run loop. A
    /// Browse tab that reads as hittable is no sign that the app is in front: one does behind the Home Screen too.
    private func assertInTheForeground(after action: String,
                                       file: StaticString = #filePath, line: UInt = #line) {
        waitForTheTransition()
        let inFront = app.wait(for: .runningForeground, timeout: 10)
        print("[AuxWindowCloseTests] after \(action): state \(app.state.rawValue), a Browse tab "
              + (anyHittable(browseTabItems) ? "hittable" : "not hittable"))
        XCTAssertTrue(inFront, """
            After \(action) the app is not in the foreground 10 s after the transition (state \(app.state.rawValue)) — \
            iPadOS is showing the Home Screen, the #1368 defect: closing the app's only foreground window without \
            bringing another forward.
            """, file: file, line: line)
    }

    /// Swipes the frontmost scroll view up until `element` is hittable, or gives up.
    private func scrollTo(_ element: XCUIElement, timeout: TimeInterval = 15) -> Bool {
        if element.waitForExistence(timeout: timeout), element.isHittable { return true }
        for _ in 0..<8 {
            app.swipeUp()
            if element.exists, element.isHittable { return true }
        }
        return element.exists && element.isHittable
    }

    /// Keeps a screenshot of the whole screen in the result bundle, named.
    private func keepScreenshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// Leaves the app for the Home Screen, quits it with its windows open, and launches it again.
    ///
    /// The Home Screen comes first because iPadOS saves the app's windows as the app leaves the screen; a quit alone
    /// does not wait for that.
    private func quitFromTheHomeScreenAndRelaunch(file: StaticString = #filePath, line: UInt = #line) {
        XCUIDevice.shared.press(.home)
        Thread.sleep(forTimeInterval: 3)
        app.terminate()
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 30), "The app did not come back.", file: file, line: line)
    }

    /// Opens another app, and waits until iPadOS has put this one in the background, which is when it saves what a window keeps.
    ///
    /// Home alone does that with a window of the screen's width. With one that floats it only uncovers the Home Screen: the status bar
    /// went on naming the app, its window in front stayed in the foreground, and quit three seconds later it came back with nothing it
    /// had kept (row L196, read in the recording and in SpringBoard's log, iPadOS 27.2).
    private func leaveForAnotherApp(file: StaticString = #filePath, line: UInt = #line) {
        let settings = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        for _ in 0..<3 {
            XCUIDevice.shared.press(.home)
            settings.activate()
            if app.wait(for: .runningBackground, timeout: 8) || app.wait(for: .runningBackgroundSuspended, timeout: 2) {
                // Not left for the next test to find beside the app.
                return settings.terminate()
            }
        }
        XCTFail("The app is still in front of Settings, so iPadOS has saved nothing of its windows.", file: file, line: line)
    }

    /// Closes the document's own window, by swiping its card away in the app switcher, and leaves the main one open.
    /// Returns what it read when it closes nothing, for `tearDown` to fail the case with.
    ///
    /// A document's own window has no Done. Its card is the one whose scene the app switcher did not list before the
    /// window opened (``readTheScenesBeforeTheDocumentWindow(file:line:)``), since the switcher's order is not fixed
    /// (L153): until L153 the teardown took the card at one end, and in a whole-suite run, after L142's floating case had
    /// narrowed its window and the link case's document window had opened 899 points wide, the main window's card came
    /// first with the main window in front. The swipe closed the main window, and the next twelve cases opened on the
    /// document (iPadOS 27.2). So it swipes no card it has to guess: it closes the window only when exactly one card is
    /// new and a card listed before is still there.
    ///
    /// The main window is left because a launch opens on the window that was in front, or on the one closed last: with
    /// every card swiped away and the document's last, the next test found a document and no tab bar.
    private func closeTheDocumentWindowFromTheAppSwitcher() -> String? {
        showTheAppSwitcher()
        let cards = windowCards.allElementsBoundByIndex
        let after = cards.map(\.identifier)
        let new = cards.filter { !scenesBeforeTheDocumentWindow.contains($0.identifier) }
        print("[AuxWindowCloseTests] closing the document's own window: before \(scenesBeforeTheDocumentWindow.sorted()); "
              + "after \(after)")
        guard new.count == 1, cards.count > 1 else {
            XCUIDevice.shared.press(.home)
            return """
                The teardown closed no window: \(new.count) of the app switcher's \(cards.count) cards are new since the \
                document's own window opened. It closes one only when exactly one card is new and a card listed before \
                is still there. Before: \(scenesBeforeTheDocumentWindow.sorted()); after: \(after).
                """
        }
        new[0].swipeUp(velocity: .fast)
        Thread.sleep(forTimeInterval: 1.5)
        XCUIDevice.shared.press(.home)
        return nil
    }

    /// The app's windows in SpringBoard's app switcher, while it shows: one card each, in an order that is not fixed
    /// (L153), so a card is told by its identifier, `card:<bundle identifier>:sceneID:<scene>` (measured on iOS 27.2).
    /// Every card's label is the app's name.
    private var windowCards: XCUIElementQuery {
        XCUIApplication(bundleIdentifier: "com.apple.springboard").otherElements.matching(NSPredicate(
            format: "identifier BEGINSWITH %@", "card:bottsywattsy.FRUS-Explorer:"))
    }

    /// Shows iPadOS's app switcher: a slow swipe up from the bottom edge, held in the middle.
    private func showTheAppSwitcher() {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let bottom = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.999))
        let middle = springboard.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55))
        bottom.press(forDuration: 0.05, thenDragTo: middle, withVelocity: .slow, thenHoldForDuration: 1.2)
        _ = windowCards.firstMatch.waitForExistence(timeout: 10)
    }

    /// Shows the app switcher, prints SpringBoard's tree, and returns the identifiers of the app's windows' cards,
    /// each naming its window's scene (#2247, L142).
    private func appSwitcherScenes() -> Set<String> {
        showTheAppSwitcher()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        print("[AuxWindowCloseTests] the app switcher's tree:\n\(springboard.debugDescription)")
        return Set(windowCards.allElementsBoundByIndex.map(\.identifier))
    }

    /// The app's windows in the app switcher before the surface opens, by scene, and back to the app on the window it
    /// marked (#2247, L142).
    private func windowScenesBeforeOpening(file: StaticString = #filePath, line: UInt = #line) -> Set<String> {
        let scenes = appSwitcherScenes()
        keepScreenshot("0 the app switcher before the window opens")
        print("[AuxWindowCloseTests] before the window opens: \(scenes.count) app switcher cards, \(scenes.sorted())")
        app.activate()
        XCTAssertTrue(waitUntilHittable(launcherMark, timeout: 20), """
            Back from the app switcher, the window the launcher marked is not in front.\n\(tree())
            """, file: file, line: line)
        return scenes
    }

    /// The app's windows in the app switcher before a document's own window opens, by scene, and back to the app on the
    /// document's rail (L153): `tearDown` closes the window whose scene is not among them.
    private func readTheScenesBeforeTheDocumentWindow(file: StaticString = #filePath, line: UInt = #line) {
        scenesBeforeTheDocumentWindow = appSwitcherScenes()
        print("[AuxWindowCloseTests] before the document's own window opens: \(scenesBeforeTheDocumentWindow.count) app "
              + "switcher cards, \(scenesBeforeTheDocumentWindow.sorted())")
        app.activate()
        XCTAssertTrue(waitUntil(timeout: 20) { self.anyHittable(self.railMark) }, """
            Back from the app switcher, the fixture document's rail is not in front.\n\(tree())
            """, file: file, line: line)
    }

    /// After Cross-Reference Analytics' Done: quits and relaunches the app, and requires that its window is neither
    /// drawn nor listed in the app switcher, whose windows must be among those listed before it opened (L40, #2247).
    private func assertTheClosedWindowIsNotBack(since before: Set<String>,
                                                file: StaticString = #filePath, line: UInt = #line) {
        // Its own heading: no other surface draws it, and its window shows no title to match.
        let analyticsContent = app.staticTexts.matching(NSPredicate(format: "label == 'Most-Referenced Documents'"))
        Thread.sleep(forTimeInterval: 3)
        keepScreenshot("1 after Done")
        print("[AuxWindowCloseTests] after Done: \(app.windows.count) app windows, \(analyticsContent.count) analytics headings")
        app.terminate()
        app.launch()
        XCTAssertTrue(waitUntilAnyHittable(browseTabItems, timeout: 30), "No main window after the relaunch.\n\(tree())",
                      file: file, line: line)
        Thread.sleep(forTimeInterval: 4)
        keepScreenshot("2 after the relaunch")
        let headingsAfterRelaunch = analyticsContent.count
        let after = appSwitcherScenes()
        keepScreenshot("3 the app switcher")
        let added = after.subtracting(before)
        print("[AuxWindowCloseTests] after the relaunch: \(app.windows.count) app windows, "
              + "\(headingsAfterRelaunch) analytics headings, \(after.count) app switcher cards, \(added.count) not "
              + "listed before the window opened: \(added.sorted())")
        XCUIDevice.shared.press(.home)
        XCTAssertEqual(headingsAfterRelaunch, 0, """
            Cross-Reference Analytics, closed with Done before the app quit, is a window again after \
            the relaunch.\n\(tree())
            """, file: file, line: line)
        XCTAssertTrue(added.isEmpty, """
            After the relaunch the app switcher lists \(added.count) of the app's windows that it did not list \
            before Cross-Reference Analytics opened: the window closed with Done is still one of them, as on \
            the iPhone Duo before L40 (D1). Before: \(before.sorted()); after: \(after.sorted()).
            """, file: file, line: line)
    }

    /// Makes the window in front, Cross-Reference Analytics', float as R11's did (#2247, L142): a window that opened the
    /// screen's width is narrowed by its corner grip to 899 points, and one already narrower is left as it is. Returns
    /// its frame then and the screen's, upright. In Full Screen Apps the window stays the screen's width.
    private func floatTheWindow() -> (window: CGRect, screen: CGRect) {
        let (opened, screen) = theAnalyticsWindowAndTheScreen()
        var frame = opened
        if opened.width >= screen.width - 1 {
            WindowedAppsGrip.drag(from: opened, to: CGPoint(x: opened.minX + 899, y: opened.maxY - WindowedAppsGrip.inset),
                                  speed: 600)
            Thread.sleep(forTimeInterval: 2)
            frame = theAnalyticsWindowAndTheScreen().window
        }
        keepScreenshot("0b the window floating")
        print("[AuxWindowCloseTests] Cross-Reference Analytics' window: opened \(opened), before Done \(frame), on a "
              + "screen of \(screen.size)")
        return (frame, screen)
    }

    /// The frame of the window in front, Cross-Reference Analytics', and the screen's, upright.
    private func theAnalyticsWindowAndTheScreen() -> (window: CGRect, screen: CGRect) {
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard").frame
        let screen = CGRect(x: 0, y: 0, width: min(springboard.width, springboard.height),
                            height: max(springboard.width, springboard.height))
        let window = app.windows.containing(NSPredicate(format: "label == 'Most-Referenced Documents'")).firstMatch
        return (window.exists ? window.frame : app.windows.firstMatch.frame, screen)
    }

    /// The element tree, for a failure message that says what WAS on screen.
    private func tree() -> String {
        app.state == .runningForeground ? app.debugDescription : "(app not in the foreground)"
    }
}
