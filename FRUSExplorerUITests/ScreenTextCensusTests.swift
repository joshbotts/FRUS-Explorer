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

// MARK: - The census of visible text (row Copy-6m)
//
// The copy strategy reaches a screen's text in two ways (`Planning/App-Copy-Strategy-2026-12-04.md`, §3.2): a sentence
// built from values moves into FRUSCoreKit, where `ScreenProofTests` writes it under a fixed host; and the rest of a
// screen, its titles, buttons, menus and the sentences a view still builds, is read off the screen by a UI pass, once a
// release, since a UI run is a heavy job. This suite is that pass. It walks the main paths, the first run, Search, the
// reader and Collections, and records at each stop the text a reader sees: each element on the screen with text of its
// own, in the order the accessibility tree gives it, which is the order VoiceOver reads.
//
// It records; it does not judge. A stop it cannot reach is recorded as not reached, with the reason, and the test
// fails only when it reaches no stop at all. Each test attaches its record to the result bundle, kept whether the test
// passes or not, as `<path> on <device>.md`: the simulator cannot write to the repository, so the run exports the
// attachments into `Docs/EditableContent/Census/` (`xcrun xcresulttool export attachments`; the folder's README
// gives the run).
//
// Version history:
//   1.0 — 2026-12-09 (row Copy-6m): initial implementation
//   1.1 — 2026-12-09 (row Copy-6m): each path opens its tab after launch, and the reader waits for the search field
//         before its search: at the first run, Search and the reader launched onto Collections and reached no stop

/// The text one screen shows, as the census records it.
@MainActor
struct ScreenTextCensus {

    /// One element's text, with what kind of element it is.
    struct Line: Equatable {
        /// What it is: a text, a button, a field, a switch, a link or a tab.
        let kind: String
        /// Its text, its line breaks written as `<br>`.
        let text: String
    }

    /// The record so far, as markdown.
    private(set) var markdown: [String] = []
    /// How many stops were recorded.
    private(set) var reached = 0

    /// Records the screen `app` shows now under `stop`, after giving it a moment to settle.
    /// - Parameters:
    ///   - stop: Where the walk is, as a heading: "Search: results for “quillwort”".
    ///   - app: The app.
    mutating func record(_ stop: String, of app: XCUIApplication) {
        Thread.sleep(forTimeInterval: 1.5)
        guard let root = try? app.snapshot() else {
            notReached(stop, because: "the app's accessibility tree could not be read")
            return
        }
        var lines: [Line] = []
        Self.walk(root, within: root.frame, into: &lines)
        markdown += ["## \(stop)", ""]
        if lines.isEmpty {
            markdown += ["Nothing on the screen has text.", ""]
        } else {
            markdown += ["| Kind | Text |", "| --- | --- |"]
            markdown += lines.map { "| \($0.kind) | \($0.text) |" }
            markdown.append("")
        }
        reached += 1
    }

    /// Records that the walk could not reach `stop`, and why.
    mutating func notReached(_ stop: String, because reason: String) {
        markdown += ["## \(stop)", "", "Not reached: \(reason).", ""]
    }

    /// Adds `element`'s line, then its children's, skipping a line whose text is the one just recorded: a button's
    /// label is usually its text's.
    private static func walk(_ element: any XCUIElementSnapshot, within bounds: CGRect, into lines: inout [Line]) {
        if let line = line(for: element, within: bounds), lines.last?.text != line.text { lines.append(line) }
        for child in element.children { walk(child, within: bounds, into: &lines) }
    }

    /// The line `element` shows, or `nil` when it is off the screen, has no text, or is a container whose children
    /// carry its text.
    private static func line(for element: any XCUIElementSnapshot, within bounds: CGRect) -> Line? {
        let frame = element.frame
        guard frame.width > 0, frame.height > 0, frame.intersects(bounds) else { return nil }
        let kind: String
        var text = element.label
        switch element.elementType {
        case .staticText: kind = "Text"
        case .button: kind = "Button"
        case .link: kind = "Link"
        case .tab: kind = "Tab"
        case .switch, .toggle: kind = "Switch"
        case .menuItem: kind = "Menu item"
        case .textField, .searchField, .textView, .secureTextField:
            kind = "Field"
            let value = (element.value as? String) ?? ""
            text = !value.isEmpty ? value : (element.placeholderValue ?? element.label)
        default: return nil
        }
        text = text.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "|", with: "\\|")
            .replacingOccurrences(of: "\n", with: "<br>")
        return text.isEmpty ? nil : Line(kind: kind, text: text)
    }

    /// The device the census runs on, as the simulator names it.
    static var deviceName: String {
        ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"] ?? "a device"
    }

    /// The device the census runs on, and its system.
    static var device: String {
        let system = ProcessInfo.processInfo.environment["SIMULATOR_RUNTIME_VERSION"].map { "iOS \($0)" } ?? "iOS"
        return "\(deviceName), \(system)"
    }

    /// The commit the app was built from, when the run names it (`TEST_RUNNER_CENSUS_COMMIT`).
    static var commit: String? {
        ProcessInfo.processInfo.environment["CENSUS_COMMIT"].flatMap { $0.isEmpty ? nil : $0 }
    }

    /// The record as one markdown file, headed by `title`, the device, the commit and the day.
    func document(_ title: String) -> String {
        let day = Date.now.formatted(.dateTime.year().month(.wide).day().locale(Locale(identifier: "en_US")))
        let built = Self.commit.map { ", built from `\($0)`" } ?? ""
        let header = "\(Self.device)\(built), on \(day). Each stop's text is in the order VoiceOver reads it."
        return (["# Census: \(title)", "", header, ""] + markdown).joined(separator: "\n") + "\n"
    }
}

// MARK: - ScreenTextCensusTests

/// The census of visible text on the main paths: the first run, Search, the reader and Collections. Each test walks one
/// path and records each stop's text (`ScreenTextCensus`). It needs no network and no index of its own: Search and the
/// reader use the bulk fixture volume, and Collections the seeded project.
@MainActor
final class ScreenTextCensusTests: XCTestCase {

    /// How long a wait for a stop waits. Long, because a wait that is met returns at once and this Mac is not always
    /// quiet (`BulkActionsScreen.patience`).
    static let patience: TimeInterval = 30

    var app: XCUIApplication!
    /// The record this test writes.
    private var census = ScreenTextCensus()

    /// Resolves a tab in whichever representation the system has chosen.
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    override func setUp() async throws {
        // A census records what it reaches: a failed step is recorded, not a reason to stop the walk.
        continueAfterFailure = true
        XCUIDevice.shared.orientation = .portrait
        census = ScreenTextCensus()
    }

    override func tearDown() async throws {
        if let app { UITestPresentation.dismissAnyPresentation(in: app) }
        app?.terminate()
        app = nil
        try await super.tearDown()
    }

    /// Attaches the record of `title` to the result bundle, kept whether the test passes or not, named for the path
    /// and the device. Fails when the walk reached no stop, since such a record says nothing.
    private func write(_ title: String) {
        let attachment = XCTAttachment(string: census.document(title))
        attachment.name = "\(title) on \(ScreenTextCensus.deviceName).md"
        attachment.lifetime = .keepAlways
        add(attachment)
        XCTAssertGreaterThan(census.reached, 0, "The census reached no stop of \(title)")
    }

    /// Opens `tab`, and records `stop` as not reached when it can't. A launch's `-frus.activeTab` is only the
    /// default of a scene that restores its own tab (`UITestLaunch`), so the census's first test leaves its tab for
    /// the next: at its first run, on 2026-12-09, Search and the reader launched onto Collections.
    private func open(_ tab: TabDestination, for stop: String) -> Bool {
        if navigator.select(tab, resolveTimeout: 15).tapped { return true }
        census.notReached(stop, because: "the \(tab.rawValue) tab could not be opened")
        return false
    }

    /// Waits for `element`, and records the stop as not reached when it does not come.
    private func reach(_ element: XCUIElement, for stop: String, what: String) -> Bool {
        if element.waitForExistence(timeout: Self.patience) { return true }
        census.notReached(stop, because: "\(what) did not appear")
        return false
    }

    /// The first element anywhere in the app whose label begins with `prefix`.
    private func labelled(_ prefix: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
    }

    /// The first run's choice of what to download whose title holds `word`.
    private func choiceButton(_ word: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", word)).firstMatch
    }

    // MARK: The first run

    /// Welcome, what to download under each choice, and Ready with volumes on their way and with none. The download
    /// seam holds what Continue queues (`FRUS_UI_TEST_DOWNLOADS=hold`), and Back from Ready cancels it (L20).
    func testTheFirstRun() throws {
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DOWNLOADS"] = "hold"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        var arguments = UITestLaunch.arguments(startingOn: .browse)
        // The first run shows only while onboarding is not complete, which every other suite's launch says it is.
        if let flag = arguments.firstIndex(of: "-hasCompletedOnboarding") {
            arguments[flag + 1] = "0"
        } else {
            arguments += ["-hasCompletedOnboarding", "0"]
        }
        app.launchArguments = arguments
        app.launch()
        defer { write("The first run") }

        let getStarted = app.buttons["Get Started"].firstMatch
        guard reach(getStarted, for: "Welcome", what: "Get Started") else { return }
        census.record("Welcome", of: app)
        getStarted.tap()

        let continueButton = app.buttons["Continue"].firstMatch
        guard reach(continueButton, for: "What to download", what: "Continue") else { return }
        census.record("What to download: the entire corpus", of: app)
        // A choice's title is short or long by the space it has ("Subseries", "A Subseries"), so it is found by its word.
        for (choice, stop) in [("Subseries", "a subseries"), ("Volume", "a single volume")] {
            let segment = choiceButton(choice)
            if segment.waitForExistence(timeout: 5) {
                segment.tap()
                census.record("What to download: \(stop)", of: app)
            } else {
                census.notReached("What to download: \(stop)", because: "its choice did not appear")
            }
        }
        let corpus = choiceButton("Corpus")
        if corpus.waitForExistence(timeout: 5) { corpus.tap() }

        continueButton.tap()
        let finish = app.buttons["Finish"].firstMatch
        guard reach(finish, for: "Ready", what: "Finish") else { return }
        census.record("Ready, with the entire corpus on its way", of: app)
        let back = app.buttons["Back"].firstMatch
        guard back.exists else {
            census.notReached("Ready, with nothing chosen", because: "Ready had no Back")
            return
        }
        back.tap()
        let skip = app.buttons["Skip"].firstMatch
        guard reach(skip, for: "Ready, with nothing chosen", what: "Skip") else { return }
        Thread.sleep(forTimeInterval: 1)
        skip.tap()
        guard reach(finish, for: "Ready, with nothing chosen", what: "Finish") else { return }
        census.record("Ready, with nothing chosen", of: app)
        finish.tap()
    }

    // MARK: Search

    /// Search before a search, a search's results, the Query Inspector open, Facets, each reading, and a search that
    /// finds nothing, over the bulk fixture volume.
    func testSearch() throws {
        app = BulkActionsScreen.launch()
        let screen = BulkActionsScreen(app: app)
        defer { write("Search") }

        guard open(.search, for: "Search, before a search"),
              reach(app.searchFields.firstMatch, for: "Search, before a search", what: "The search field") else { return }
        census.record("Search, before a search", of: app)
        screen.runTheSearch()
        let stop = "Search: results for “\(BulkActionsScreen.query)”"
        guard screen.rows.firstMatch.exists else {
            census.notReached(stop, because: "the search listed no result")
            return
        }
        census.record(stop, of: app)

        let showDetail = app.buttons["Show term detail"].firstMatch
        if showDetail.waitForExistence(timeout: 10) {
            showDetail.tap()
            census.record("Search: the Query Inspector, its terms shown", of: app)
            let hideDetail = app.buttons["Hide term detail"].firstMatch
            if hideDetail.exists { hideDetail.tap() }
        } else {
            census.notReached("Search: the Query Inspector, its terms shown", because: "Show term detail did not appear")
        }

        let examine = screen.element("search.actions.examine")
        for reading in ["Timeline", "Concordance", "Collocates", "Facets"] {
            let stop = "Search: \(reading)"
            guard reach(examine, for: stop, what: "The Examine menu") else { continue }
            examine.tap()
            let item = labelled(reading)
            guard reach(item, for: stop, what: "\(reading) in the Examine menu") else {
                UITestPresentation.dismissAnyPresentation(in: app)
                continue
            }
            item.tap()
            Thread.sleep(forTimeInterval: 2)
            census.record(stop, of: app)
            if reading == "Facets" { UITestPresentation.dismissAnyPresentation(in: app) }
        }
        if examine.waitForExistence(timeout: 5) {
            examine.tap()
            let list = labelled("List")
            if list.waitForExistence(timeout: 5) { list.tap() } else { UITestPresentation.dismissAnyPresentation(in: app) }
        }

        let field = app.searchFields.firstMatch
        let nothing = "Search: a search that finds nothing"
        guard reach(field, for: nothing, what: "The search field") else { return }
        field.tap()
        if let typed = field.value as? String, typed == BulkActionsScreen.query {
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: typed.count))
        }
        field.typeText("xylophonequillwort\n")
        Thread.sleep(forTimeInterval: 3)
        census.record(nothing, of: app)
    }

    // MARK: The reader

    /// A document opened from a search's results: the reader as it opens.
    func testTheReader() throws {
        app = BulkActionsScreen.launch()
        let screen = BulkActionsScreen(app: app)
        defer { write("The reader") }

        // The search's own helper taps the field, and a tap on a field that isn't there ends the test past this
        // `defer`, so the record would be lost: the field is waited for here first.
        let stop = "The reader: a document opened from Search"
        guard open(.search, for: stop), reach(app.searchFields.firstMatch, for: stop, what: "The search field") else { return }
        screen.runTheSearch()
        let row = screen.rows.firstMatch
        guard row.exists else {
            census.notReached(stop, because: "the search listed no result")
            return
        }
        row.tap()
        Thread.sleep(forTimeInterval: 4)
        census.record(stop, of: app)
    }

    // MARK: Collections

    /// The Collections list, a collection opened, and its export sheet, over the seeded collection.
    func testCollections() throws {
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_PROJECT"] = "1"
        app.launchArguments = UITestLaunch.arguments(startingOn: .collections)
        app.launch()
        defer { write("Collections") }

        let name = BulkActionsScreen.collectionName
        let row = app.collectionViews.staticTexts[name].firstMatch
        guard open(.collections, for: "Collections"),
              reach(row, for: "Collections", what: "The seeded collection's row") else { return }
        census.record("Collections", of: app)

        row.tap()
        Thread.sleep(forTimeInterval: 3)
        census.record("A collection opened", of: app)
        UITestPresentation.dismissAnyPresentation(in: app)
        let back = app.navigationBars.buttons["BackButton"].firstMatch
        if back.exists { back.tap() }

        let stop = "A collection's export sheet"
        guard reach(row, for: stop, what: "The seeded collection's row, again") else { return }
        row.press(forDuration: 1.2)
        let export = app.buttons["Export…"].firstMatch
        guard reach(export, for: stop, what: "Export… in the row's menu") else { return }
        export.tap()
        let sentence = app.descendants(matching: .any).matching(identifier: "collection.export.sentence").firstMatch
        guard reach(sentence, for: stop, what: "The export sheet's sentence") else { return }
        census.record(stop, of: app)
    }
}
