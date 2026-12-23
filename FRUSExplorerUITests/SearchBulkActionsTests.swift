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

// MARK: - BulkActionsScreen

/// What the suites in this file share: the launch on the thirty-document volume, the search
/// that lists it, and the selection's controls by identifier (#1576 lane 3).
///
/// Controls are found by identifier, because iOS 27 reorders the XCUI tree and a label query can
/// match a covered element. Result rows are the exception: a row is a button whose label holds its
/// document's title, and the titles are this fixture's alone.
@MainActor
struct BulkActionsScreen {

    let app: XCUIApplication

    /// The word every document of the bulk volume holds (`UITestVolumeSeeder.bulkQueryWord`).
    static let query = "quillwort"
    /// The start of every bulk document's title (`UITestVolumeSeeder.bulkDocumentTitle`).
    static let titlePrefix = "UI Test Bulk Document"
    /// The seeded collection's name (`UITestProjectSeeder.collectionName`).
    static let collectionName = "UI Test Unattached Collection"
    /// The tag picker's title in its adding mode, for two documents (#1576 lane 5).
    static let tagPickerTitle = "Tag 2 Documents"
    /// The tag the tagging test makes. The UI-test store is in memory, so no earlier run's tag
    /// of this name is there.
    static let tagName = "UI Test Tag"

    /// How long a wait waits. Long, because a wait that is met returns at once and this Mac is not
    /// always quiet: on 2026-10-10, with other sessions' builds holding the load average over
    /// 200, an 8 s wait for "2 selected" timed out on a count that read "2 selected" by the time
    /// the failure was written.
    static let patience: TimeInterval = 30

    /// A launch on the Search tab with the bulk volume and the seeded collection; with `iCloudOff`, as a reader with
    /// iCloud off sees it (``UITestLaunch/iCloudOffEnvironment``, L152); and with a list's rest held back `listHold` seconds
    /// after its first page, where one is given (`UITestListHold`, row L178).
    static func launch(contentSizeCategory: String? = nil, iCloudOff: Bool = false,
                       listHold: Int? = nil, listCeiling: Int? = nil) -> XCUIApplication {
        XCUIDevice.shared.orientation = .portrait
        let app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        // Every step waits on a menu, a sheet or a bar, and XCTest's idle counter drifts on
        // iOS 27 (CLAUDE.md, #1320).
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_BULK_VOLUME"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_PROJECT"] = "1"
        if iCloudOff { app.launchEnvironment.merge(UITestLaunch.iCloudOffEnvironment) { _, named in named } }
        if let listHold { app.launchEnvironment["FRUS_UI_TEST_LIST_HOLD"] = String(listHold) }
        if let listCeiling { app.launchEnvironment["FRUS_UI_TEST_SEARCH_CEILING"] = String(listCeiling) }
        app.launchArguments = UITestLaunch.arguments(startingOn: .search,
                                                     contentSizeCategory: contentSizeCategory)
        app.launch()
        return app
    }

    func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    /// The result rows on screen: buttons whose label holds a bulk document's title.
    ///
    /// Not `BEGINSWITH`: each bulk document is numbered in `@n` and not in its head, so its row draws
    /// the number beside the title and its label says it first, "1. UI Test Bulk Document 01,
    /// uitest-bulk-01" (#1684). Until then the label was the title alone.
    var rows: XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", Self.titlePrefix))
    }

    /// Runs the keyword search and waits for its rows. The volume is indexed during launch, and a
    /// search that runs first lists nothing, so the query is submitted until the rows are there.
    func runTheSearch(file: StaticString = #filePath, line: UInt = #line) {
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: Self.patience), "The Search tab shows no search field",
                      file: file, line: line)
        for attempt in 1...5 {
            field.tap()
            if attempt > 1, let typed = field.value as? String, typed == Self.query {
                field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: typed.count))
            }
            field.typeText(Self.query + "\n")
            if rows.firstMatch.waitForExistence(timeout: 12) { return }
        }
        XCTFail("A search for \"\(Self.query)\" listed no bulk document in five attempts",
                file: file, line: line)
    }

    /// More ▸ Select Results.
    func enterSelectionFromTheMoreMenu(file: StaticString = #filePath, line: UInt = #line) {
        let more = element("search.actions.more")
        XCTAssertTrue(more.waitForExistence(timeout: Self.patience), "The actions bar has no More menu", file: file, line: line)
        more.tap()
        let item = app.buttons["Select Results"].firstMatch
        if !item.waitForExistence(timeout: Self.patience) {
            // What the tap on More did show, for the log: a menu with other items, or no menu.
            // Until the results column could give way, a bar pushed behind the search field
            // took the tap elsewhere and no menu opened (iPhone SE at AX5, 2026-10-10).
            print("[#1576] no Select Results; buttons on screen: "
                  + app.buttons.allElementsBoundByIndex.prefix(40).map { "\"\($0.label)\"" }.joined(separator: ", "))
        }
        XCTAssertTrue(item.exists, "The More menu has no Select Results", file: file, line: line)
        item.tap()
        XCTAssertTrue(element("search.selection.done").waitForExistence(timeout: Self.patience),
                      "Select Results did not show the selection bar", file: file, line: line)
    }

    /// Waits for the selection bar's count to read `text`.
    func waitForCount(_ text: String, _ when: String, file: StaticString = #filePath, line: UInt = #line) {
        let count = element("search.selection.count")
        let reads = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", text), object: count)
        XCTAssertEqual(XCTWaiter.wait(for: [reads], timeout: Self.patience), .completed,
                       "The count reads \"\(count.label)\" \(when), where it should read \"\(text)\"",
                       file: file, line: line)
    }

    /// Waits for an element with `identifier` whose label holds `text`.
    ///
    /// Any element with the identifier, and not the first: a `Label` gives its identifier to its
    /// glyph as well as its words, and which of the two a first match answers is not fixed. On
    /// 2026-10-10 the checklist strip's count answered with its glyph's name, "Checklist With
    /// Checkmarks", at XXXL on an iPhone 17, and with its words at the other sizes.
    func waitFor(_ identifier: String, toHold text: String, _ when: String,
                 file: StaticString = #filePath, line: UInt = #line) {
        let named = app.descendants(matching: .any).matching(identifier: identifier)
        let holding = named.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
        if !holding.waitForExistence(timeout: Self.patience) {
            let labels = named.allElementsBoundByIndex.map { "\"\($0.label)\"" }.joined(separator: ", ")
            XCTFail("\(identifier) reads \(labels.isEmpty ? "<absent>" : labels) \(when), where it should hold \"\(text)\"",
                    file: file, line: line)
        }
    }

    /// Chooses an item of the selection bar's Select menu.
    func chooseFromTheSelectMenu(_ item: String, file: StaticString = #filePath, line: UInt = #line) {
        element("search.selection.menu").tap()
        let button = app.buttons[item].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: Self.patience), "The Select menu has no \"\(item)\"", file: file, line: line)
        button.tap()
    }

    /// Chooses a command from the selection bar's Actions menu.
    func chooseAction(_ item: String, file: StaticString = #filePath, line: UInt = #line) {
        let actions = element("search.selection.actions")
        XCTAssertTrue(actions.waitForExistence(timeout: Self.patience), "The selection bar has no Actions menu", file: file, line: line)
        actions.tap()
        let button = app.buttons[item].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: Self.patience), "The Actions menu has no \"\(item)\"", file: file, line: line)
        button.tap()
    }

    /// Leaves selection and closes any sheet, so the next launch restores a plain list.
    func leave() {
        guard app.state == .runningForeground else { return }
        for title in ["Add 2 Documents to Collection", "Add to Collection", Self.tagPickerTitle] {
            let cancel = app.navigationBars[title].buttons["Cancel"].firstMatch
            if cancel.exists { cancel.tap() }
        }
        let done = element("search.selection.done")
        if done.exists { done.tap() }
        UITestPresentation.dismissAnyPresentation(in: app)
    }
}

// MARK: - SearchBulkActionsTests (#1576 lane 3)

/// Selecting search results and acting on the selection, on iPhone and iPad.
///
/// ## What this is the only test of
/// `ResultSelectionTests` and `SearchSelectionModelTests` run the rules, and
/// `ResultSelectionWiringTests` reads the wiring from source. This suite is where the bar is
/// entered from the More menu and from a row, rows are tapped, the count and the outcome are read
/// off the screen, and the commands are chosen from the bar's Actions menu. It is the first suite
/// to drive a selection.
///
/// ## Fixture
/// `FRUS_UI_TEST_SEED_BULK_VOLUME` writes thirty documents that all hold one word, so a search
/// for it lists a first page of twenty-five and a second of five. `FRUS_UI_TEST_SEED_PROJECT`
/// seeds the collection the picked rows are added to, which holds one document of another
/// volume. A launch without the first flag removes the volume, so no other suite lists it.
///
/// ## Devices
/// An iPhone and an iPad; nothing skips. Each test is its own launch and is kept to two sheets,
/// because a test is allowed 300 s under iOS 27 and this Mac is not always quiet.
///
/// Version history:
///   1.0 — #1576 lane 3: initial implementation
///   1.1 — #1576 lane 5: a selection is tagged, and Undo takes the tag back
///   1.2 — 2026-12-21 (row L169): the outcomes' period is inside the closing quotation mark (the owner's answer 728)
@MainActor
final class SearchBulkActionsTests: XCTestCase {

    private var app: XCUIApplication!
    private var screen: BulkActionsScreen { BulkActionsScreen(app: app) }
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    override func setUp() async throws {
        continueAfterFailure = false
        app = BulkActionsScreen.launch()
        XCTAssertTrue(navigator.select(.search, resolveTimeout: 15).tapped,
                      "Could not open the Search tab, so this suite would read another screen")
        screen.runTheSearch()
    }

    override func tearDown() async throws {
        if let app { BulkActionsScreen(app: app).leave() }
        app?.terminate()
        app = nil
    }

    /// Picks are counted, a picked row says so to VoiceOver, a page turn keeps them, and the
    /// Select menu picks the page and everything shown.
    func testPickedRowsAreCountedAndOutliveAPageTurn() throws {
        screen.enterSelectionFromTheMoreMenu()
        screen.waitForCount("0 selected", "on entering from the More menu")

        let first = screen.rows.element(boundBy: 0)
        let second = screen.rows.element(boundBy: 1)
        first.tap()
        second.tap()
        screen.waitForCount("2 selected", "after tapping two rows")
        XCTAssertTrue(first.isSelected && second.isSelected,
                      "The two tapped rows do not carry the selected trait")
        XCTAssertFalse(screen.rows.element(boundBy: 2).isSelected, "A row that was not tapped reads as selected")

        // Page 2 of the thirty holds five rows, none of them picked.
        let next = app.buttons["Next page"].firstMatch
        XCTAssertTrue(next.waitForExistence(timeout: BulkActionsScreen.patience), "The results have no Next page control")
        next.tap()
        // The count reads the same before and after the turn, so it is no sign the page has
        // changed: wait for the rows themselves, five on the second page of thirty.
        let fiveRows = XCTNSPredicateExpectation(predicate: NSPredicate(format: "count == 5"), object: screen.rows)
        XCTAssertEqual(XCTWaiter.wait(for: [fiveRows], timeout: BulkActionsScreen.patience), .completed,
                       "Page 2 of thirty results should hold five rows; it holds \(screen.rows.count)")
        screen.waitForCount("2 selected", "after turning to page 2")

        screen.chooseFromTheSelectMenu("This Page")
        screen.waitForCount("7 selected", "after This Page on page 2")
        screen.chooseFromTheSelectMenu("All 30 Shown")
        screen.waitForCount("30 selected", "after All 30 Shown")
        screen.chooseFromTheSelectMenu("None")
        screen.waitForCount("0 selected", "after None")

        // Done gives the bar back to the five controls.
        screen.element("search.selection.done").tap()
        XCTAssertTrue(screen.element("search.actions.more").waitForExistence(timeout: BulkActionsScreen.patience),
                      "Done did not bring the actions bar back")
        XCTAssertFalse(screen.element("search.selection.count").exists, "The selection bar is still up after Done")
    }

    /// Select on a row's menu enters selection with that row picked. The two picked documents go
    /// into the seeded collection; a line above the results says so; Undo takes them out again.
    func testASelectionIsAddedToACollectionAndUndoTakesItBack() throws {
        let first = screen.rows.element(boundBy: 0)
        first.press(forDuration: 1.2)
        let select = app.buttons["Select"].firstMatch
        XCTAssertTrue(select.waitForExistence(timeout: BulkActionsScreen.patience), "A row's menu has no Select")
        select.tap()
        screen.waitForCount("1 selected", "after Select on a row's menu")
        screen.rows.element(boundBy: 1).tap()
        screen.waitForCount("2 selected", "after tapping a second row")

        var collection = try openThePickerForTheSelection()
        XCTAssertTrue(collection.label.contains("1 document"),
                      "fixture: the seeded collection should open on \"1 document\": \"\(collection.label)\"")
        collection.tap()
        waitForThePickerToClose()
        screen.waitFor("search.selection.outcome", toHold: "Added 2 documents to “\(BulkActionsScreen.collectionName).”",
                       "after adding the two picked rows")
        screen.waitForCount("2 selected", "after the add: the picks stay")

        let undo = screen.element("search.selection.undo")
        XCTAssertTrue(undo.waitForExistence(timeout: BulkActionsScreen.patience), "The outcome offers no Undo")
        undo.tap()
        screen.waitFor("search.selection.outcome", toHold: "Removed 2 documents from “\(BulkActionsScreen.collectionName).”",
                       "after Undo")
        XCTAssertFalse(screen.element("search.selection.undo").exists, "Undo is still offered after it was used")

        // Read back from the picker: the collection is at its seeded count again.
        collection = try openThePickerForTheSelection()
        XCTAssertTrue(collection.label.contains("1 document") && !collection.label.contains("1 documents"),
                      "Undo did not remove the two documents: the collection's row reads \"\(collection.label)\"")
        app.navigationBars["Add 2 Documents to Collection"].buttons["Cancel"].firstMatch.tap()
        waitForThePickerToClose()
    }

    /// The two picked documents are given a tag made in the picker (#1576 lane 5). A line above
    /// the results says so; the picker, opened again, says both documents carry the tag; Undo
    /// takes it back off both, and the picker then says neither does.
    ///
    /// The tag is read back from the picker and not from the rows: the picker says how many of the
    /// two carry it. A row's chips are not elements a test can find, though since #1684 its label
    /// names its tags (`SearchResultVoiceOverTests` reads it). `SearchSelectionModelTests` holds the
    /// rows' refresh.
    func testASelectionIsTaggedAndUndoTakesTheTagBack() throws {
        screen.enterSelectionFromTheMoreMenu()
        screen.rows.element(boundBy: 0).tap()
        screen.rows.element(boundBy: 1).tap()
        screen.waitForCount("2 selected", "after tapping two rows")

        let picker = try openTheTagPickerForTheSelection()
        let field = app.textFields["New tag name"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: BulkActionsScreen.patience), "The tag picker has no New Tag field")
        field.tap()
        // Return creates the tag, which the picker lists switched on.
        field.typeText(BulkActionsScreen.tagName + "\n")
        XCTAssertTrue(tagSwitch.waitForExistence(timeout: BulkActionsScreen.patience), "The tag made in the picker is not listed")
        picker.buttons["Done"].firstMatch.tap()
        waitForTheTagPickerToClose()
        screen.waitFor("search.selection.outcome", toHold: "Added “\(BulkActionsScreen.tagName)” to 2 documents.",
                       "after tagging the two picked rows")
        screen.waitForCount("2 selected", "after the tagging: the picks stay")

        // Read back from the picker: both documents carry the tag, and it starts switched off.
        var reopened = try openTheTagPickerForTheSelection()
        XCTAssertTrue(tagSwitch.waitForExistence(timeout: BulkActionsScreen.patience), "The tag is not listed when the picker is opened again")
        XCTAssertTrue(tagSwitch.label.contains("All 2 have it"),
                      "The tagging did not reach the store: the tag's row reads \"\(tagSwitch.label)\"")
        XCTAssertEqual(tagSwitch.value as? String, "0", "In the adding mode every tag starts switched off")
        reopened.buttons["Cancel"].firstMatch.tap()
        waitForTheTagPickerToClose()

        let undo = screen.element("search.selection.undo")
        XCTAssertTrue(undo.waitForExistence(timeout: BulkActionsScreen.patience), "The outcome offers no Undo")
        undo.tap()
        screen.waitFor("search.selection.outcome", toHold: "Removed “\(BulkActionsScreen.tagName)” from 2 documents.",
                       "after Undo")
        XCTAssertFalse(screen.element("search.selection.undo").exists, "Undo is still offered after it was used")

        // And again from the picker: neither document carries it now.
        reopened = try openTheTagPickerForTheSelection()
        XCTAssertTrue(tagSwitch.waitForExistence(timeout: BulkActionsScreen.patience), "The tag itself should outlive the Undo")
        XCTAssertFalse(tagSwitch.label.contains("have it"),
                       "Undo did not take the tag off the documents: the tag's row reads \"\(tagSwitch.label)\"")
        reopened.buttons["Cancel"].firstMatch.tap()
        waitForTheTagPickerToClose()
    }

    /// The picker's row for the tag this suite makes: a switch whose label starts with its name.
    private var tagSwitch: XCUIElement {
        app.switches.matching(NSPredicate(format: "label BEGINSWITH %@", BulkActionsScreen.tagName)).firstMatch
    }

    /// Chooses Add Tags… for the two picked rows and returns the tag picker's navigation bar.
    private func openTheTagPickerForTheSelection() throws -> XCUIElement {
        screen.chooseAction("Add Tags…")
        let picker = app.navigationBars[BulkActionsScreen.tagPickerTitle]
        XCTAssertTrue(picker.waitForExistence(timeout: BulkActionsScreen.patience),
                      "Add Tags… did not present the tag picker titled for the two documents")
        return picker
    }

    private func waitForTheTagPickerToClose() {
        let bar = app.navigationBars[BulkActionsScreen.tagPickerTitle]
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: bar)
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: BulkActionsScreen.patience), .completed, "The tag picker did not close")
    }

    /// The same two documents twice: the second add finds them there and says so, with nothing
    /// to undo.
    func testAddingASelectionTwiceSaysTheDocumentsWereAlreadyThere() throws {
        screen.enterSelectionFromTheMoreMenu()
        screen.rows.element(boundBy: 0).tap()
        screen.rows.element(boundBy: 1).tap()
        screen.waitForCount("2 selected", "after tapping two rows")

        try openThePickerForTheSelection().tap()
        waitForThePickerToClose()
        screen.waitFor("search.selection.outcome", toHold: "Added 2 documents", "after the first add")

        let collection = try openThePickerForTheSelection()
        XCTAssertTrue(collection.label.contains("3 documents"),
                      "The first add did not reach the collection: its row reads \"\(collection.label)\"")
        collection.tap()
        waitForThePickerToClose()
        screen.waitFor("search.selection.outcome",
                       toHold: "Nothing added: 2 were already in “\(BulkActionsScreen.collectionName).”",
                       "after adding the same two again")
        XCTAssertFalse(screen.element("search.selection.undo").exists, "An add that added nothing offers an Undo")
    }

    /// Checklist Mode on, the page picked, Mark Reviewed: the page is hidden, the picks go with
    /// it, and Undo brings the rows back unpicked.
    func testASelectedPageIsMarkedReviewedAndUndoBringsItBack() throws {
        let checklist = screen.element("search.actions.checklist")
        XCTAssertTrue(checklist.waitForExistence(timeout: BulkActionsScreen.patience), "The actions bar has no Checklist control")
        checklist.tap()
        screen.waitFor("search.checklist.hidden", toHold: "Nothing hidden", "after turning Checklist Mode on")

        screen.enterSelectionFromTheMoreMenu()
        screen.chooseFromTheSelectMenu("This Page")
        screen.waitForCount("25 selected", "after This Page")

        screen.chooseAction("Mark Reviewed")
        screen.waitFor("search.checklist.hidden", toHold: "25 reviewed hidden", "after Mark Reviewed")
        screen.waitForCount("0 selected", "after Mark Reviewed: what was hidden is no longer picked")
        screen.waitFor("search.selection.outcome", toHold: "25 results marked reviewed", "after Mark Reviewed")
        XCTAssertEqual(screen.rows.count, 5, "The five results of the second page should have moved up")

        screen.element("search.selection.undo").tap()
        screen.waitFor("search.checklist.hidden", toHold: "Nothing hidden", "after Undo")
        screen.waitFor("search.selection.outcome", toHold: "25 results are back in the list", "after Undo")
        screen.waitForCount("0 selected", "after Undo: the rows come back unpicked")
    }

    // MARK: - Steps

    /// Chooses Add to Collection in the Actions menu and answers the seeded collection's row.
    private func openThePickerForTheSelection() throws -> XCUIElement {
        screen.chooseAction("Add to Collection…")
        XCTAssertTrue(app.navigationBars["Add 2 Documents to Collection"].waitForExistence(timeout: BulkActionsScreen.patience), """
            Add to Collection did not present the picker titled for two documents. Bars: \
            \(app.navigationBars.allElementsBoundByIndex.map(\.identifier))
            """)
        let collection = app.buttons
            .matching(NSPredicate(format: "label CONTAINS %@", BulkActionsScreen.collectionName)).firstMatch
        XCTAssertTrue(collection.waitForExistence(timeout: BulkActionsScreen.patience), "The picker does not list the seeded collection")
        return collection
    }

    private func waitForThePickerToClose() {
        let bar = app.navigationBars["Add 2 Documents to Collection"]
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: bar)
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: BulkActionsScreen.patience), .completed, "The picker did not close")
    }
}

// MARK: - ResultSelectionBarFitTests (#1576 lane 3)

/// The selection bar stays on screen at five text sizes on an iPhone, under the search field and
/// above the tab shell's banner, with a result starting between it and the banner.
///
/// The bar's row cannot wrap, so it stops its text growing at the first accessibility size
/// (`.dynamicTypeSize(...accessibility1)`). This measures what that leaves: its four controls
/// inside the window's width, in order and apart, under the search field's foot and above the
/// banner's head; and room for the widest count the bar can show. A line of text never draws
/// wider than it is offered, so the frames alone cannot show a count cut short: the room
/// between Done and Select is worked out from them and held to "8,888 selected" at the smallest
/// scale the count draws at.
///
/// Checklist Mode is on, and the test waits for its strip, so the strip is among the rows above
/// the results: the first result must still start above the banner, which it does only because
/// those rows scroll where they do not fit (`SearchView.resultsColumn`). A start is all that is
/// required: on the iPhone SE at AX5, under the banner a reader with iCloud off sees, the list
/// has 36 pt (L152).
///
/// **The sixth test is the Collocates reading at the largest size.** The list gives way to the
/// rows above it, so nothing in the five tests above is taller than its room. The Collocates
/// reading has controls of its own that cannot give way, which at AX5 with the banner showing
/// are more than the column has, and `TopAnchoredOverflow` is what keeps the mode picker from
/// being carried behind the search field. That test is the one that fails with the layout taken
/// out. The Timeline reading was tried first and is no test of it: with the layout out, at AX5
/// on an iPhone 17, the picker stayed where it was.
///
/// **What it measured with the commands in a bar at the foot**, the plan's first design, on
/// 2026-10-10: on the iPhone SE at AX5 Mark Reviewed drew at y 334 to 382 under a banner whose
/// top was at y 344, and at AX3 the first result started at y 283 under a bar whose top edge was
/// at y 280. That is why the commands are a menu in this bar.
///
/// **Each accessibility size proves it took effect**, as `SearchActionsBarFitTests` does: an
/// unrecognised category name renders at the default size and a fit assertion over that says
/// nothing. The search field's height at the default size is measured once and each accessibility
/// run must find it taller.
///
/// **iPhone only**: at iPad width the bar fits either way. Run it on an iPhone 17 (402 pt) and
/// an iPhone SE (3rd generation) (375 pt).
///
/// **Since L152 it launches as a reader with iCloud off** (`UITestLaunch.iCloudOffEnvironment`)
/// and requires their banner, **iCloud Account Issue**. A UI test's own banner is **Local Only**,
/// which is shorter at the accessibility sizes, so before L152 the suite measured less banner than
/// such a reader sees.
///
/// Version history:
///   1.0 — #1576 lane 3: initial implementation
///   1.1 — L152: launches as a reader with iCloud off, and requires their banner
///   1.2 — L166 (#2320): the Collocates test waits until what it measures has stopped moving, and reads it from one
///         snapshot of the screen, where it asked for the mode picker's frame up to five times
@MainActor
final class ResultSelectionBarFitTests: XCTestCase {

    private var app: XCUIApplication!
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    /// The search field's height at the device's default text size, measured once per run.
    private static var defaultFieldHeight: CGFloat = 0

    private static let phoneOnlyReason =
        "iPhone-only: at iPad width the bar fits either way, so a pass there is not evidence"

    override func tearDown() async throws {
        if let app { BulkActionsScreen(app: app).leave() }
        app?.terminate()
        app = nil
    }

    func testBarsFitAtStandardSize() throws {
        try assertBarsFit(at: nil, named: "L")
    }

    func testBarsFitAtLargestStandardSize() throws {
        try assertBarsFit(at: "UICTContentSizeCategoryXXXL", named: "XXXL")
    }

    func testBarsFitAtFirstAccessibilitySize() throws {
        try assertBarsFit(at: "UICTContentSizeCategoryAccessibilityM", named: "AX1")
    }

    func testBarsFitAtMiddleAccessibilitySize() throws {
        try assertBarsFit(at: "UICTContentSizeCategoryAccessibilityXL", named: "AX3")
    }

    func testBarsFitAtLargestAccessibilitySize() throws {
        try assertBarsFit(at: "UICTContentSizeCategoryAccessibilityXXXL", named: "AX5")
    }

    // MARK: - Helpers

    private func assertBarsFit(at category: String?, named size: String) throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone, Self.phoneOnlyReason)
        if Self.defaultFieldHeight == 0 {
            Self.defaultFieldHeight = try fieldHeight(at: nil)
        }
        launch(at: category)
        let screen = BulkActionsScreen(app: app)
        screen.runTheSearch()

        let checklist = screen.element("search.actions.checklist")
        XCTAssertTrue(checklist.waitForExistence(timeout: BulkActionsScreen.patience), "The actions bar has no Checklist control")
        checklist.tap()
        // The strip is what makes the rows above the results tall: without it this measures less.
        screen.waitFor("search.checklist.hidden", toHold: "Nothing hidden", "after turning Checklist Mode on at \(size)")
        screen.enterSelectionFromTheMoreMenu()

        let window = app.windows.firstMatch.frame
        let banner = screen.element("tabShell.syncBanner")
        XCTAssertTrue(banner.waitForExistence(timeout: BulkActionsScreen.patience),
                      "The tab shell's banner is not showing, so nothing here is measured against it")
        let bannerSnapshot = try banner.snapshot()
        UITestLaunch.assertICloudOffBanner(bannerSnapshot.label, at: size)
        let bannerTop = bannerSnapshot.frame.minY

        let identifiers = ["search.selection.done", "search.selection.count", "search.selection.menu",
                           "search.selection.actions"]
        var frames: [(id: String, frame: CGRect)] = []
        for identifier in identifiers {
            let element = screen.element(identifier)
            XCTAssertTrue(element.waitForExistence(timeout: BulkActionsScreen.patience), "\(identifier) is not in the tree at \(size)")
            frames.append((identifier, element.frame))
        }
        let field = app.searchFields.firstMatch.frame
        let firstRow = screen.rows.firstMatch
        let firstRowTop: CGFloat? = firstRow.exists ? firstRow.frame.minY : nil
        // The measurement record, printed whether or not the assertions hold.
        print("[#1576] \(size) window \(Int(window.width))x\(Int(window.height)) field foot \(Int(field.maxY)) "
              + "banner top \(Int(bannerTop)) first row top \(firstRowTop.map { String(Int($0)) } ?? "none"): "
              + frames.map { "\($0.id.replacingOccurrences(of: "search.selection.", with: "")) "
                  + "x \(Int($0.frame.minX))–\(Int($0.frame.maxX)) y \(Int($0.frame.minY))–\(Int($0.frame.maxY))" }
                  .joined(separator: ", "))

        for (identifier, frame) in frames {
            XCTAssertGreaterThanOrEqual(frame.minX, 0, "\(identifier) runs off the leading edge at \(size): \(frame)")
            XCTAssertLessThanOrEqual(frame.maxX, window.maxX, "\(identifier) runs off the trailing edge at \(size): \(frame)")
            XCTAssertGreaterThan(frame.width, 0, "\(identifier) has no width at \(size)")
            XCTAssertLessThanOrEqual(frame.maxY, bannerTop + 0.5,
                                     "\(identifier) is under the tab shell's banner at \(size): \(frame), banner top \(bannerTop)")
        }
        // In order and apart.
        for (earlier, later) in zip(frames, frames.dropFirst()) {
            XCTAssertLessThanOrEqual(earlier.frame.maxX, later.frame.minX,
                                     "\(earlier.id) and \(later.id) overlap at \(size)")
        }
        // Under the search field, not behind it. The mode picker is the first thing above the
        // results, so it is the first to go behind the field when they are too tall for their
        // room; a build without the Meaning engine draws no picker, and the bar is first.
        let picker = Self.modePicker(in: app)
        let barTop = frames.map(\.frame.minY).min() ?? 0
        let stackTop = picker.exists ? picker.frame.minY : barTop
        XCTAssertGreaterThanOrEqual(stackTop, field.maxY - 0.5,
                                    "what is above the results is behind the search field at \(size): top \(stackTop), field foot \(field.maxY)")
        // Room for the widest count. Done, the count and Select are four gaps apart in the row.
        let room = frames[2].frame.minX - frames[0].frame.maxX - 4 * Self.rowSpacing
        let needed = Self.widestCountWidth(at: category) * Self.countMinimumScale
        print("[#1576] \(size) count room \(Int(room)) widest count at its smallest \(Int(needed.rounded(.up)))")
        XCTAssertLessThanOrEqual(needed, room + 0.5,
                                 "the count's room at \(size) (\(room) pt) cuts \"8,888 selected\" short: it needs \(needed) pt at its smallest")
        // And a result still starts between the bar and the banner: the rows fixed above the
        // list give way to it (`SearchView.resultsColumn`).
        let barFoot = frames.map(\.frame.maxY).max() ?? 0
        let rowTop = try XCTUnwrap(firstRowTop, "no result row is in the tree at \(size)")
        XCTAssertGreaterThanOrEqual(rowTop, barFoot, "the first result is drawn over the selection bar at \(size)")
        XCTAssertLessThan(rowTop, bannerTop,
                          "no result starts above the banner at \(size): first row top \(rowTop), banner top \(bannerTop)")

        // The category really applied.
        if let category, category.contains("Accessibility") {
            let height = app.searchFields.firstMatch.frame.height
            XCTAssertGreaterThan(height, Self.defaultFieldHeight + 1, """
                \(size) rendered the search field at its default height (\(height) vs \
                \(Self.defaultFieldHeight)): the content-size category did not take effect, so this run says nothing
                """)
        }
    }

    /// The space between the bar's controls: `ResultSelectionBar.spacing`, which this target
    /// cannot read. `ResultSelectionWiringTests` holds the two to the same figure.
    private static let rowSpacing: CGFloat = 8
    /// The smallest the count draws: `ResultSelectionBar.countMinimumScale`, likewise.
    private static let countMinimumScale: CGFloat = 0.6

    /// The width of the widest count the bar can show, at full size, in the font the row draws
    /// it in at a text size: body, with digits of one width, growing no further than the first
    /// accessibility size.
    private static func widestCountWidth(at category: String?) -> CGFloat {
        let asked = category.map { UIContentSizeCategory(rawValue: $0) } ?? .large
        let drawn = asked.isAccessibilityCategory ? UIContentSizeCategory.accessibilityMedium : asked
        let body = UIFont.preferredFont(forTextStyle: .body,
                                        compatibleWith: UITraitCollection(preferredContentSizeCategory: drawn))
        let font = UIFont.monospacedDigitSystemFont(ofSize: body.pointSize, weight: .regular)
        return ("8,888 selected" as NSString).size(withAttributes: [.font: font]).width
    }

    /// The Collocates reading's own controls cannot give way, and at the largest text size with
    /// the banner showing they are taller than the column has. Nothing above the results may move
    /// for them.
    func testCollocatesTallerThanTheirRoomLeaveTheModePickerInPlace() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone, Self.phoneOnlyReason)
        launch(at: "UICTContentSizeCategoryAccessibilityXXXL")
        let screen = BulkActionsScreen(app: app)
        screen.runTheSearch()
        let banner = screen.element("tabShell.syncBanner")
        XCTAssertTrue(banner.waitForExistence(timeout: BulkActionsScreen.patience),
                      "The tab shell's banner is not showing, so the column has more room than this test is about")
        UITestLaunch.assertICloudOffBanner(banner.label, at: "AX5, in the Collocates reading")

        let examine = screen.element("search.actions.examine")
        XCTAssertTrue(examine.waitForExistence(timeout: BulkActionsScreen.patience), "The actions bar has no Examine menu")
        examine.tap()
        let collocates = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Collocates")).firstMatch
        XCTAssertTrue(collocates.waitForExistence(timeout: BulkActionsScreen.patience), "The Examine menu has no Collocates")
        collocates.tap()
        // The reading has taken the list's place when its Rank by control is there.
        let rankBy = app.segmentedControls.containing(.button, identifier: "Evidence").firstMatch
        XCTAssertTrue(rankBy.waitForExistence(timeout: BulkActionsScreen.patience),
                      "Collocates did not replace the list: its Rank by control is not in the tree")

        let picker = Self.modePicker(in: app)
        XCTAssertTrue(picker.waitForExistence(timeout: BulkActionsScreen.patience),
                      "The Search tab draws no mode picker, so this test has nothing to measure")
        let more = screen.element("search.actions.more")
        XCTAssertTrue(more.waitForExistence(timeout: BulkActionsScreen.patience), "The actions bar has no More menu")
        guard let reading = collocatesReadingAtRest() else { return }
        print("[#1576] collocates AX5 \(reading)")
        XCTAssertGreaterThanOrEqual(reading.picker.minY, reading.field.maxY - 0.5, """
            the mode picker is behind the search field: its top is at \(reading.picker.minY) and the field's foot at \
            \(reading.field.maxY). A reading taller than its room has moved what is above the results.
            """)
        XCTAssertGreaterThanOrEqual(reading.more.minY, reading.picker.maxY - 0.5, "the actions bar is drawn over the mode picker")
    }

    /// Where the Collocates reading's controls are, in one snapshot of the screen.
    ///
    /// One, because each frame asked for on its own is a query of its own, and the screen can change between two. In
    /// L152's run m3, before the tab shell's banner was held to a size that fits, this screen kept changing between two
    /// places 44 points apart. The queries were about 50 ms apart, so the test compared the picker's top at 116 and its
    /// message gave 160 (#2320).
    private struct CollocatesReading: Equatable, CustomStringConvertible {
        /// The search field.
        var field = CGRect.null
        /// The Keywords and Meaning picker.
        var picker = CGRect.null
        /// The actions bar's More menu.
        var more = CGRect.null
        /// The Rank by control.
        var rankBy = CGRect.null

        /// Finds the four in `root`, each the first the walk meets, as a query's `firstMatch` is, or `nil` when one of
        /// them is not there.
        @MainActor
        init?(_ root: any XCUIElementSnapshot) {
            func holds(_ segment: String, _ control: any XCUIElementSnapshot) -> Bool {
                control.elementType == .segmentedControl
                    && control.children.contains { $0.identifier == segment || $0.label == segment }
            }
            var stack = [root]
            while let next = stack.popLast() {
                if field.isNull, next.elementType == .searchField { field = next.frame }
                if more.isNull, next.identifier == "search.actions.more" { more = next.frame }
                if picker.isNull, holds("Keywords", next) { picker = next.frame }
                if rankBy.isNull, holds("Evidence", next) { rankBy = next.frame }
                stack.append(contentsOf: next.children.reversed())
            }
            if field.isNull || picker.isNull || more.isNull || rankBy.isNull { return nil }
        }

        var description: String {
            func span(_ frame: CGRect) -> String { "\(Int(frame.minY))–\(Int(frame.maxY))" }
            return "field y \(span(field)) picker y \(span(picker)) more y \(span(more)) rank by y \(span(rankBy))"
        }
    }

    /// Reads the Collocates reading's controls again and again, a tenth of a second between readings, until twenty in a
    /// row agree, and returns that one. Fails, giving the last two places they were in, when they have changed place ten
    /// times first, or don't agree in ``BulkActionsScreen/patience``.
    ///
    /// Twenty, because on a screen that keeps changing between two places two readings can agree by chance, and which
    /// place they agreed on would then decide the test. Ten, because such a screen can stand still for a while as well:
    /// with the banner's limit taken out, this one did for twenty readings after about 22 seconds of changing (L166).
    /// With the limit in place it doesn't change at all.
    private func collocatesReadingAtRest(file: StaticString = #filePath, line: UInt = #line) -> CollocatesReading? {
        let began = Date()
        var before: CollocatesReading?
        var last: CollocatesReading?
        var agreeing = 0
        var changes = 0
        while changes < 10, Date().timeIntervalSince(began) < BulkActionsScreen.patience {
            if let now = (try? app.snapshot()).flatMap({ CollocatesReading($0) }) {
                if now == last {
                    agreeing += 1
                    if agreeing == 20 { return now }
                } else {
                    if last != nil { changes += 1 }
                    before = last
                    last = now
                    agreeing = 1
                }
            }
            Thread.sleep(forTimeInterval: 0.1)
        }
        XCTFail("""
            the search field, the mode picker, More and Rank by did not come to rest: they changed place \(changes) \
            times in \(Int(Date().timeIntervalSince(began))) s, so there is nothing to compare. They were last at \
            \(before?.description ?? "no other place"), then at \(last?.description ?? "no place this test could read").
            """, file: file, line: line)
        return nil
    }

    /// The Keywords and Meaning picker. By what it holds: the Collocates reading has a segmented
    /// control of its own, and which of the two a first match answers is not fixed.
    private static func modePicker(in app: XCUIApplication) -> XCUIElement {
        app.segmentedControls.containing(.button, identifier: "Keywords").firstMatch
    }

    private func fieldHeight(at category: String?) throws -> CGFloat {
        launch(at: category)
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: BulkActionsScreen.patience), "The Search tab shows no search field")
        return field.frame.height
    }

    private func launch(at category: String?) {
        if let app {
            BulkActionsScreen(app: app).leave()
            app.terminate()
        }
        app = BulkActionsScreen.launch(contentSizeCategory: category, iCloudOff: true)
        XCTAssertTrue(navigator.select(.search, resolveTimeout: 15).tapped,
                      "Could not open the Search tab, so this suite would read another screen")
    }
}

// MARK: - SearchFirstPageScreenTests (row L178)

/// A long list's first page, on iPhone and iPad: what the screen shows and dims until the whole list is in.
///
/// ## What this is the only test of
/// `SearchFirstPageTests` runs the rules in the view model. This suite looks at the screen they give: the rows under
/// *Searching…* with no count and no page turner, the controls that wait for a list dimmed, and looking it, the sort offered,
/// and the rows standing where they were when the count comes. On an iPad it opens Facets, which waits for the list too.
///
/// ## Fixture
/// The thirty-document volume: a first page of twenty-five and five more. `FRUS_UI_TEST_LIST_HOLD` reads the five a number
/// of seconds after the page, where the app reads them at once and shows no first page for so short a list. The hold is
/// long, because each look is a tree XCTest reads anew, and every wait for its end is longer. For a list that is cut, as one
/// of more than 15,000 is, `FRUS_UI_TEST_SEARCH_CEILING` lists twenty-eight of the thirty.
///
/// ## Devices
/// An iPhone and an iPad. The test of Facets is the iPad's alone, and skips on an iPhone, whose Facets is a sheet that no
/// search runs under.
///
/// Version history:
///   1.0 — 2026-12-23 (row L178): initial implementation
@MainActor
final class SearchFirstPageScreenTests: XCTestCase {

    /// How long the rest of the list is held back, in seconds.
    private static let hold = 30

    private var app: XCUIApplication!
    private var screen: BulkActionsScreen { BulkActionsScreen(app: app) }
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    override func setUp() async throws {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        app?.terminate()
        app = nil
    }

    /// Launches the app and runs the search, whose first page then stands for `hold` seconds.
    ///
    /// The query's own strip, **MATCH**, comes in a third of a second after the last keystroke and moves the rows down by its
    /// height, whatever the list is doing. So it's waited for before anything looks at a row's place.
    ///
    /// - Parameters:
    ///   - ceiling: The most results the list holds, or `nil` for the app's own.
    ///   - hold: How long the rest of the list is held back, in seconds.
    private func showAFirstPage(ceiling: Int? = nil, hold: Int = SearchFirstPageScreenTests.hold) {
        app = BulkActionsScreen.launch(listHold: hold, listCeiling: ceiling)
        XCTAssertTrue(navigator.select(.search, resolveTimeout: 15).tapped,
                      "Could not open the Search tab, so this suite would read another screen")
        screen.runTheSearch()
        XCTAssertTrue(searching.exists, "The first page is up and the header does not say that the search goes on")
        XCTAssertTrue(app.buttons["Show term detail"].firstMatch.waitForExistence(timeout: BulkActionsScreen.patience),
                      "The strip that says what the query became never came")
    }

    private var searching: XCUIElement { app.staticTexts["Searching…"].firstMatch }
    private var count: XCUIElement { app.staticTexts["30 results"].firstMatch }

    /// The rows in sight, whole: each one's label, and where its top is.
    ///
    /// Read from one snapshot of the screen. Asked for one by one, a dozen rows take seconds of the hold. And only those in
    /// sight, since a list makes a few rows more than it shows, and not always as many.
    private func rowTops() -> [String: CGFloat] {
        guard let whole = try? app.snapshot() else { return [:] }
        var tops: [String: CGFloat] = [:]
        var stack = [whole]
        while let element = stack.popLast() {
            if element.elementType == .button, element.label.contains(BulkActionsScreen.titlePrefix),
               whole.frame.contains(element.frame) {
                tops[element.label] = element.frame.minY
            }
            stack.append(contentsOf: element.children)
        }
        return tops
    }

    /// Requires every row that was on screen to be where it was.
    private func assertNoRowMoved(from before: [String: CGFloat], file: StaticString = #filePath, line: UInt = #line) {
        let after = rowTops()
        print("[L178] \(before.count) rows before, \(after.count) after; the first at \(before.values.min() ?? -1) and \(after.values.min() ?? -1)")
        XCTAssertEqual(Set(after.keys), Set(before.keys), "Other rows are on screen", file: file, line: line)
        for (title, top) in before {
            XCTAssertEqual(after[title] ?? .nan, top, accuracy: 1, "\(title) moved when the rest of the list arrived", file: file, line: line)
        }
    }

    /// Opens the More menu and answers whether each of `items` can be chosen, then closes it by a touch on `words`, which stand
    /// in the header beside it.
    ///
    /// Under iOS 27 a touch outside an open menu closes it and goes on to what's under it: on a row, it opened the document. One
    /// on the status bar closes nothing, and the rows behind an open menu are not in what XCTest reads. Words do nothing.
    private func moreMenuOffers(_ items: [String], closingOn words: XCUIElement) -> [Bool] {
        screen.element("search.actions.more").tap()
        let first = app.buttons[items[0]].firstMatch
        XCTAssertTrue(first.waitForExistence(timeout: BulkActionsScreen.patience), "The More menu has no \(items[0])")
        let offered = items.map { app.buttons[$0].firstMatch.isEnabled }
        words.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(first.waitForNonExistence(timeout: BulkActionsScreen.patience), "The More menu stayed open")
        return offered
    }

    /// How far apart the darkest and the lightest points of a control's picture are, from 0 to 1. It's what a reader tells a
    /// dimmed glyph by, and `isEnabled` doesn't say it: a glyph with a color of its own is drawn in it, on or off.
    private func contrast(_ identifier: String) throws -> Double {
        let picture = try XCTUnwrap(screen.element(identifier).screenshot().image.cgImage, "\(identifier) has no picture")
        var gray = [UInt8](repeating: 0, count: picture.width * picture.height)
        gray.withUnsafeMutableBytes { bytes in
            let context = CGContext(data: bytes.baseAddress, width: picture.width, height: picture.height, bitsPerComponent: 8,
                                    bytesPerRow: picture.width, space: CGColorSpaceCreateDeviceGray(),
                                    bitmapInfo: CGImageAlphaInfo.none.rawValue)
            context?.draw(picture, in: CGRect(x: 0, y: 0, width: picture.width, height: picture.height))
        }
        return Double((gray.max() ?? 0) - (gray.min() ?? 0)) / 255
    }

    /// The page stands under *Searching…*, with what needs the whole list dimmed, until the list is in. Its rows are then
    /// where they were, under the count, and the controls are back.
    func testTheFirstPageStandsUntilTheListIsWhole() throws {
        showAFirstPage()
        XCTAssertFalse(count.exists, "A count is given before the list is whole")
        XCTAssertFalse(app.buttons["Next page"].firstMatch.exists, "There is a page to turn to before the list is whole")
        let page = rowTops()
        XCTAssertFalse(page.isEmpty)
        XCTAssertFalse(screen.element("search.actions.examine").isEnabled, "The readings have no list to read yet")
        XCTAssertFalse(screen.element("search.actions.checklist").isEnabled, "Checklist Mode has no list yet")
        let dimmed = try contrast("search.actions.examine"), checklist = try contrast("search.actions.checklist")
        XCTAssertEqual(checklist, dimmed, accuracy: 0.15, "Checklist is off and doesn't look it, beside Examine, which does")
        XCTAssertTrue(screen.element("search.actions.sort").isEnabled, "An order can be chosen already")
        let waiting = ["Save as Working Corpus…", "Select Results"]
        XCTAssertEqual(moreMenuOffers(waiting, closingOn: searching), [false, false], "The More menu offers a list that isn't whole")
        XCTAssertTrue(searching.exists, "fixture: the list came before the looks were over, so raise the hold")

        XCTAssertTrue(count.waitForExistence(timeout: Double(Self.hold) + BulkActionsScreen.patience), "The list never came")
        XCTAssertFalse(searching.exists, "The header still says that the search goes on")
        assertNoRowMoved(from: page)
        XCTAssertTrue(app.buttons["Next page"].firstMatch.waitForExistence(timeout: BulkActionsScreen.patience))
        XCTAssertTrue(screen.element("search.actions.examine").isEnabled && screen.element("search.actions.checklist").isEnabled)
        let offered = try contrast("search.actions.checklist")
        print("[L178] contrast: Examine off \(dimmed); Checklist off \(checklist), and on offer \(offered)")
        XCTAssertGreaterThan(offered, checklist + 0.3, "Checklist is on offer and still looks off")
        XCTAssertEqual(moreMenuOffers(waiting, closingOn: count), [true, true])
    }

    /// Facets stands beside the list on an iPad, so a search can run while it's open. Over the first page it's out of sight and
    /// out of reach, behind a progress indicator, since what it says is of the last search's list. It comes back with the new one.
    func testFacetsWaitForTheWholeList() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad-only: an iPhone's Facets is a sheet that no search runs under")
        let hold = 12
        showAFirstPage(hold: hold)
        XCTAssertTrue(count.waitForExistence(timeout: Double(hold) + BulkActionsScreen.patience), "The list never came")
        screen.element("search.actions.examine").tap()
        let facets = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", "Facets")).firstMatch
        XCTAssertTrue(facets.waitForExistence(timeout: BulkActionsScreen.patience), "The Examine menu has no Facets")
        facets.tap()
        let years = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Years")).firstMatch
        XCTAssertTrue(years.waitForExistence(timeout: BulkActionsScreen.patience) && years.isHittable, "Facets did not open")

        let field = app.searchFields.firstMatch
        field.tap()
        field.typeText("\n")
        XCTAssertTrue(searching.waitForExistence(timeout: BulkActionsScreen.patience), "The same search again shows no first page")
        XCTAssertFalse(years.isHittable, "Facets offers the last search's sections over a first page")
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = "Facets over a first page"
        picture.lifetime = .keepAlways
        add(picture)
        XCTAssertTrue(searching.exists, "fixture: the list came before the looks were over, so raise the hold")

        XCTAssertTrue(count.waitForExistence(timeout: Double(hold) + BulkActionsScreen.patience), "The list never came")
        XCTAssertTrue(years.isHittable, "Facets did not come back with the list")
    }

    /// A list cut at its limit gets a line of advice under its count. The line's place is kept over the first page, empty, so
    /// that no row moves under a finger when it comes.
    func testNoRowMovesWhenAListThatWasCutArrives() throws {
        showAFirstPage(ceiling: 28)
        let advice = app.staticTexts["Add more keywords or filters to see more specific results."].firstMatch
        let cut = app.staticTexts["28 loaded · 30 total"].firstMatch
        XCTAssertFalse(advice.exists || cut.exists, "The header says what isn't so yet")
        let page = rowTops()
        XCTAssertFalse(page.isEmpty)
        XCTAssertTrue(searching.exists, "fixture: the list came before the looks were over, so raise the hold")

        XCTAssertTrue(cut.waitForExistence(timeout: Double(Self.hold) + BulkActionsScreen.patience), "The list never came")
        XCTAssertTrue(advice.exists, "A list that was cut comes with no advice")
        assertNoRowMoved(from: page)
    }

    /// A date order chosen over a first page puts it away, and the whole list comes in that order.
    func testADateOrderPutsTheFirstPageAway() throws {
        showAFirstPage()
        screen.element("search.actions.sort").tap()
        let byDate = app.buttons["Date ↑"].firstMatch
        XCTAssertTrue(byDate.waitForExistence(timeout: BulkActionsScreen.patience), "The Sort menu has no Date ↑")
        byDate.tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "count == 0"), object: screen.rows)
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: BulkActionsScreen.patience), .completed,
                       "The page of best matches is still up under a date order")
        XCTAssertTrue(count.waitForExistence(timeout: Double(Self.hold) + BulkActionsScreen.patience), "The list never came")
        XCTAssertFalse(rowTops().isEmpty)
    }
}
