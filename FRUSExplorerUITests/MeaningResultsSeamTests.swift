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
import notify

// MARK: - MeaningResultsSeamTests (#1577 lane 3)

/// Meaning results, on screen, through `UITestMeaningSeeder`.
///
/// ## What this is the first test of
/// Until this suite no UI test reached a Meaning result: a Meaning search needs the 310 MB query
/// encoder, which no simulator has and no test may download. `FRUS_UI_TEST_SEED_MEANING` stands in
/// for the encoder and gives the searcher a match-file store of the seam's own, holding one file,
/// made for the seeded fixture volume. The searcher's code, the backend, the bundled index and the
/// bundled sign bits are the app's own. So these rows are what a reader's would be, for a question
/// whose answer the test knows.
///
/// The store is the seam's own so that the simulator's state cannot reach these rows: a match file
/// the simulator's app had fetched for another volume would score that volume's candidates, and a
/// far question's 800 candidates lie in 124 volumes. The launch also turns the reader's automatic
/// match-file download off, which keeps the run offline.
///
/// ## The two questions, and why there are two
/// Every question is answered as if it were the fixture's second document, so a plain Meaning
/// search lists the fixture's three documents that have vectors, that one first: 100, 32 and 3
/// percent. They are three of 80 hits. The real volume has 120 documents, 80 of whose rows are
/// among the question's 800 candidates, and the seam's match file scores them all; the fixture
/// holds three, so the strip above the list says that 77 close matches aren’t listed and that the
/// app couldn’t rank 720 possible matches. (Through build 50, with EmbeddingGemma 300m's bits and
/// no score calibration, the three read 100, 65 and 61 percent; `UITestMeaningSeeder`'s header
/// says why the calibrated figures of the seam's sign vectors sit lower.)
///
/// A question that holds the word "afield" is answered as a document of another volume, far from
/// all three: a plain search then lists none of them, and a search **inside a working corpus** of
/// them lists all three, Three, Two and One, each at 0 percent (24, 24 and 16 through build 50). That last is what #1577 lane 1 changed. Before
/// it, a Meaning search inside a set took the whole series' closest hundred and kept the members
/// among them, which for the far question is none
/// (`testAFarQuestionInsideAWorkingCorpusRanksEveryMemberWithAVector` lists no row on that tree:
/// the pull request quotes the run).
///
/// The figures are the bundled artifacts' own, and `UITestMeaningSeederTests` holds them there, so
/// a regenerated bundle that moves them fails a unit test that says which figure moved.
///
/// ## Fixture
/// `FRUS_UI_TEST_SEED_VOLUME` writes six documents: three whose ids the real volume has, and so
/// have bundled vectors, and three of the fixture's own, which have none. The working corpus is
/// saved and applied by the test itself, in the UI-test store, which is in memory.
///
/// ## Devices
/// An iPhone and an iPad; nothing skips. A row's score is read from its accessibility value, which
/// this lane gave it: the row's label was its heading alone (since #1684, the row as drawn).
///
/// Version history:
///   1.0 — #1577 lane 3: initial implementation
///   1.1 — B4 (#1659): the rows' order and percentages for EmbeddingGemma 2's bits and calibration
///   1.2 — 2026-10-15: `submit` empties the field with its Clear text button and waits for the list to
///          empty, so `ask` reads the new question's rows and not the last search's. The third test's
///          Filters step failed on iPhone 17 (iOS 27.0) from a defect in Search, not here:
///          `FilterVolumeListTests`, below, is its guard.
///   1.3 — 2026-12-17: L151 (the owner's answers 616, 643 and 644): `testFacetsOpensOverAMeaningList`, Facets from the
///          binoculars menu over the near question's three rows, naming no whole match, with *Read as* off.
///   1.4 — 2026-12-22 (row L169): that test looks for the line's new words, *Every result your search found* (the
///          owner's answer 728), and `testTheExamineMenuSaysWhatConcordanceAndFacetsRead` finds that line, and
///          Concordance's, over a keyword match, where no menu drew either until then. It reads the words from iOS 27 on,
///          and under iOS 26 the items' heights alone, since a label there leaves the line out.
///   1.5 — row L172 (the owner's answer 744): the first three tests read what the percentage means, above the first result,
///          without its ranges inside a working corpus, and not at all where nothing is listed.
@MainActor
final class MeaningResultsSeamTests: XCTestCase {

    private var app: XCUIApplication!
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    /// The volume `UITestVolumeSeeder` writes and `UITestMeaningSeeder` plants a match file for.
    private static let seededVolumeId = "frus1961-63v06"
    /// The start of the three titles that have vectors. The fixture's other three begin "UI Test
    /// Nested" and "UI Test Twin".
    private static let titlePrefix = "UI Test Document"
    /// A phrase every fixture document holds and no published document does.
    private static let fixturePhrase = "\"Synthetic UI-test content\""
    private static let nearQuestion = "how did the exchange of letters begin"
    private static let farQuestion = "a question from far afield"
    private static let corpusName = "Seam Corpus"
    /// Long, because a wait that is met returns at once and this Mac is not always quiet.
    private static let patience: TimeInterval = 30

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        // Every step waits on a menu, a sheet or a list, and XCTest's idle counter drifts on
        // iOS 27 (CLAUDE.md, #1320).
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_VOLUME"] = Self.seededVolumeId
        app.launchEnvironment["FRUS_UI_TEST_SEED_MEANING"] = "1"
        app.launchArguments = UITestLaunch.arguments(startingOn: .search)
        // The reader's own "download vectors automatically" switch, off: the app then asks the
        // network for no match file on the seeded volume's account. The seam's searcher asks for
        // none in any case. `<false/>` and not `NO`, since the app reads the key with `as? Bool`;
        // the key is `SettingsKeys.autoDownloadSemanticShards`, which a UI suite cannot name.
        app.launchArguments += ["-frus.semantic.autoDownloadShards", "<false/>"]
        app.launch()
        XCTAssertTrue(navigator.select(.search, resolveTimeout: 15).tapped,
                      "Could not open the Search tab, so this suite would read another screen")
    }

    override func tearDown() async throws {
        if let app {
            if app.state == .runningForeground {
                let cancel = app.navigationBars["Save Working Corpus"].buttons["Cancel"].firstMatch
                if cancel.exists { cancel.tap() }
                UITestPresentation.dismissAnyPresentation(in: app)
            }
            app.terminate()
        }
        app = nil
    }

    // MARK: Tests

    /// The plain search: every question is the fixture's second document, so that document is
    /// first at 100 percent and the other two with vectors follow it.
    func testAMeaningSearchListsTheFixtureDocumentsWithTheirScores() throws {
        chooseMeaning()
        let rows = ask(Self.nearQuestion, expecting: 3)
        XCTAssertEqual(rows.map(\.title),
                       ["UI Test Document Two", "UI Test Document One", "UI Test Document Three"],
                       "A Meaning list is in order of score, and the question's own document is first")
        XCTAssertEqual(rows.map(\.score),
                       ["Semantic match 100 percent", "Semantic match 32 percent", "Semantic match 3 percent"])
        // What the percentage means, above the first result and not one itself.
        XCTAssertTrue(scoreNote.waitForExistence(timeout: Self.patience), "The list doesn't say what its percentages mean")
        XCTAssertEqual(scoreNote.label, Self.scoreNoteMeaning + " " + Self.scoreNoteRanges)
        XCTAssertLessThanOrEqual(scoreNote.frame.maxY, fixtureRows.firstMatch.frame.minY + 0.5,
                                 "The line on the percentage is not above the first result")
        keepScreenshot("A Meaning list and what its percentages mean")
    }

    /// The control for the next test, on this tree: outside any set the far question reaches none
    /// of the fixture's documents, so nothing is listed.
    ///
    /// The near question is asked first. An empty list alone would not show that the far question
    /// was what emptied it: a Meaning search that runs before the launch has indexed the fixture
    /// lists nothing either. Three rows first show that the seam is answering and the index holds
    /// the fixture, and then the far question takes them away.
    func testAFarQuestionOutsideAnySetListsNoFixtureDocument() throws {
        chooseMeaning()
        _ = ask(Self.nearQuestion, expecting: 3)

        submit(Self.farQuestion)
        // A Meaning search that ran and listed nothing says so in the Meaning empty state
        // (`search.semantic.empty.title`). The wait is on that, so "no rows" is read after the
        // search and not before it.
        let empty = app.staticTexts["No semantic matches yet"].firstMatch
        XCTAssertTrue(empty.waitForExistence(timeout: Self.patience), """
            The far question showed neither rows nor the Meaning empty state. Texts on screen: \
            \(app.staticTexts.allElementsBoundByIndex.prefix(30).map { "\"\($0.label)\"" }.joined(separator: ", "))
            """)
        XCTAssertEqual(fixtureRows.count, 0, "A far question outside any set listed fixture documents")
        XCTAssertFalse(scoreNote.exists, "The empty state explains a percentage that nothing on screen shows")
        // Why it is empty: every one of the 800 candidates is in a volume the seam's store has no
        // file for. The near question leaves 720 unscored, so this figure is the far question's own.
        let unscored = app.staticTexts.matching(NSPredicate(format: "label CONTAINS '800 possible matches'")).firstMatch
        XCTAssertTrue(unscored.waitForExistence(timeout: Self.patience), """
            The strip does not say that the far question's 800 candidates went unscored. Texts on screen: \
            \(app.staticTexts.allElementsBoundByIndex.prefix(30).map { "\"\($0.label)\"" }.joined(separator: ", "))
            """)
    }

    /// Inside a working corpus every member that has a vector is ranked, however far the question
    /// is from it (#1577 lane 1). The corpus is the fixture's six documents; three have vectors.
    func testAFarQuestionInsideAWorkingCorpusRanksEveryMemberWithAVector() throws {
        // A keyword search that lists the fixture's documents, saved as a working corpus.
        submit(Self.fixturePhrase)
        XCTAssertTrue(fixtureRows.firstMatch.waitForExistence(timeout: Self.patience),
                      "The keyword search for the fixture's phrase listed none of its documents")
        saveTheResultsAsAWorkingCorpus()
        applyTheWorkingCorpus()

        chooseMeaning()
        let rows = ask(Self.farQuestion, expecting: 3)
        XCTAssertEqual(rows.map(\.title),
                       ["UI Test Document Three", "UI Test Document Two", "UI Test Document One"],
                       "Inside the corpus the three members with vectors are ranked, closest first")
        // Each is below the score calibration's offset, so each reads 0 percent; the order above is
        // the cosine's (186, 187 and 201 bits from the question).
        XCTAssertEqual(rows.map(\.score),
                       ["Semantic match 0 percent", "Semantic match 0 percent", "Semantic match 0 percent"])
        // Without the ranges, which are the series': the corpus may not hold the subject.
        XCTAssertTrue(scoreNote.waitForExistence(timeout: Self.patience), "The list doesn't say what its percentages mean")
        XCTAssertEqual(scoreNote.label, Self.scoreNoteMeaning)
        keepScreenshot("What the percentages mean inside a working corpus")
    }

    /// Facets opens over a Meaning list, on iPhone and iPad as on the Mac (L151, the owner's answers 616 and 643).
    ///
    /// The binoculars menu holds the readings and Facets. Until L151 one gate offered the whole menu over a keyword
    /// match's rows alone (`examineOffered`, which read the readings' door), so over a Meaning list Facets was out of
    /// reach, though the panel already counted a Meaning list's own rows. Now the menu opens over any rows, *Read as*
    /// stays off by its own door, as the Mac's Reading picker is, and Facets opens. The panel's heading is the proof that
    /// it describes the list and not a match in the index: the list's three rows, in the Meaning wording.
    func testFacetsOpensOverAMeaningList() throws {
        chooseMeaning()
        _ = ask(Self.nearQuestion, expecting: 3)
        keepScreenshot("The Meaning list and its actions bar")

        let examine = app.descendants(matching: .any).matching(identifier: "search.actions.examine").firstMatch
        XCTAssertTrue(examine.waitForExistence(timeout: Self.patience), "The actions bar has no Examine menu")
        XCTAssertTrue(examine.isEnabled, "The Examine menu is off over a Meaning list, and Facets in it")
        examine.tap()
        // Its label is the item's title and the set it counts, so it is found by its start.
        let facets = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH %@", "Facets")).firstMatch
        XCTAssertTrue(facets.waitForExistence(timeout: Self.patience), "The Examine menu has no Facets")
        XCTAssertTrue(facets.isEnabled, "Facets is off in the Examine menu over a Meaning list")
        // Over a list Facets has no line on what it counts, which is a keyword match's alone (the owner's answer 644).
        XCTAssertFalse(Self.read(facets).contains("your search found"),
                       "Facets says it counts every result a search found, over a Meaning list: \(Self.read(facets))")
        // Read as stays off: every reading in it reads the words a keyword match found (`offersReadings`).
        let timeline = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Timeline")).firstMatch
        XCTAssertTrue(timeline.waitForExistence(timeout: Self.patience), "The Examine menu has no Timeline")
        XCTAssertFalse(timeline.isEnabled, "Read as is on over a Meaning list, whose rows no reading can read")
        keepScreenshot("The Examine menu over the Meaning list")
        facets.tap()

        let heading = app.staticTexts["Describing the 3 closest matches"].firstMatch
        XCTAssertTrue(heading.waitForExistence(timeout: Self.patience), """
            Facets did not open on the Meaning list's three rows. Texts on screen: \
            \(app.staticTexts.allElementsBoundByIndex.prefix(30).map { "\"\($0.label)\"" }.joined(separator: ", "))
            """)
        keepScreenshot("Facets over the Meaning list")
    }

    /// Over a keyword match the Examine menu says, under *Concordance* and *Facets*, what each reads: one page of the
    /// results, and every result the search found, past the list's own limit too.
    ///
    /// Until row L169 each line was a second text inside its label's title, which no menu draws, and since no test read
    /// the open menu's lines, nobody saw that neither was there. *Concordance* is an option of a picker, and is written
    /// as a button so that it can hold its line. So the test chooses it as well: the reading opens, and the menu's
    /// checkmark moves to it, which VoiceOver says as "selected" (#601).
    ///
    /// The lines' words are read from iOS 27 on, where an item's label says its line after its name. Under iOS 26.5 the
    /// menu draws the line and the label is the name alone, so there a line is known by its height only: it makes its item
    /// taller than *List*, whose name stands alone.
    func testTheExamineMenuSaysWhatConcordanceAndFacetsRead() throws {
        _ = ask(Self.fixturePhrase, expecting: 3)
        let list = examineItem("List"), concordance = examineItem("Concordance"), facets = examineItem("Facets")

        openTheExamineMenu()
        keepScreenshot("The Examine menu over a keyword match")
        XCTAssertTrue(facets.waitForExistence(timeout: Self.patience), "The Examine menu has no Facets")
        if #available(iOS 27.0, *) {
            XCTAssertTrue(Self.read(facets).contains("Every result your search found"),
                          "Facets does not say what it reads: \(Self.read(facets))")
            XCTAssertTrue(Self.read(concordance).contains("This page"),
                          "Concordance does not say what it reads: \(Self.read(concordance))")
        }
        let nameAlone = list.frame.height
        XCTAssertGreaterThan(facets.frame.height, nameAlone + 10, "The menu draws no line under Facets")
        XCTAssertGreaterThan(concordance.frame.height, nameAlone + 10, "The menu draws no line under Concordance")
        XCTAssertTrue(list.isSelected, "The list is on screen, and List is not checked in the menu")
        XCTAssertFalse(concordance.isSelected, "Concordance is checked in the menu before it is chosen")

        concordance.tap()
        // The count above the lines, "6 occurrences …", which no other reading shows.
        let count = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'occurrence'")).firstMatch
        XCTAssertTrue(count.waitForExistence(timeout: Self.patience), "Concordance was chosen and did not open")
        openTheExamineMenu()
        keepScreenshot("The Examine menu with Concordance on")
        XCTAssertTrue(concordance.waitForExistence(timeout: Self.patience), "The Examine menu has no Concordance")
        XCTAssertTrue(concordance.isSelected, "Concordance is on screen, and is not checked in the menu")
        XCTAssertFalse(list.isSelected, "List is still checked in the menu after Concordance was chosen")
    }

    // MARK: Steps

    /// The two sentences on the percentage (`SemanticScoreCopy.explanation(insideASet:)`), which a UI suite cannot name.
    private static let scoreNoteMeaning =
        "The percentage is how close a match’s meaning is to your question, not a probability."
    private static let scoreNoteRanges =
        "The best match is usually 50% to 70% if the series covers your subject, and 20% to 40% if it doesn’t."

    /// The Meaning list's first row, which says what the percentage on its results means.
    private var scoreNote: XCUIElement { app.staticTexts["search.meaning.scoreNote"].firstMatch }

    /// Opens the actions bar's Examine menu, the binoculars, once a list is there for it to read.
    private func openTheExamineMenu(file: StaticString = #filePath, line: UInt = #line) {
        let examine = app.descendants(matching: .any).matching(identifier: "search.actions.examine").firstMatch
        XCTAssertTrue(examine.waitForExistence(timeout: Self.patience), "The actions bar has no Examine menu",
                      file: file, line: line)
        XCTAssertTrue(examine.isEnabled, "The Examine menu is off over a list", file: file, line: line)
        examine.tap()
        XCTAssertTrue(examineItem("Timeline").waitForExistence(timeout: Self.patience), "The Examine menu did not open",
                      file: file, line: line)
    }

    /// An item of the open Examine menu, found by how its name begins, since its line may be read with it.
    private func examineItem(_ name: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
    }

    /// What a menu item says: its label and its value, since its line may be in either.
    private static func read(_ item: XCUIElement) -> String {
        "\(item.label) \(item.value.map { "\($0)" } ?? "")"
    }

    /// Keeps a picture of the screen in the result bundle, for the pull request's pictures before and after.
    private func keepScreenshot(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// The result rows that are the fixture's documents with vectors.
    private var fixtureRows: XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", Self.titlePrefix))
    }

    /// Chooses Meaning in the Keywords | Meaning picker. The picker is drawn once the launch has
    /// loaded the bundled vectors and built the searcher, which is after the first frame and after
    /// the launch's other work: on a simulator just booted, with this Mac busy, it was not there
    /// in thirty seconds (iPad Pro 13-inch, 2026-10-11). So this wait is longer than the others.
    private func chooseMeaning(file: StaticString = #filePath, line: UInt = #line) {
        let meaning = app.segmentedControls.buttons["Meaning"].firstMatch
        XCTAssertTrue(meaning.waitForExistence(timeout: 3 * Self.patience),
                      "Search shows no Keywords | Meaning picker: the semantic stack did not start", file: file, line: line)
        meaning.tap()
    }

    /// Replaces the field's text with `text` and submits it.
    ///
    /// The field is emptied with its own Clear text button, not with delete keys. A tap on a field
    /// that already has the keyboard puts the cursor where it lands, and the keys then delete only
    /// what is before it: on an iPhone 17 (iOS 26.5) the far question went out as `a question from
    /// far afield content"`. Emptying the field empties the list too (Search clears its results
    /// when the text goes), and the wait for that is what lets ``ask(_:expecting:file:line:)`` wait
    /// for the new question's rows. Without it the third test asked while the list still held
    /// three fixture rows, from the Meaning search that choosing Meaning runs on the field's text,
    /// and read them while they were being replaced. On the same iPhone, with build 50's model, it
    /// read Three, Two, One: neither the order it replaced (Two, One, Three) nor the one the list
    /// settled on two seconds later (Two, Three, One).
    private func submit(_ text: String, file: StaticString = #filePath, line: UInt = #line) {
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: Self.patience), "The Search tab shows no search field",
                      file: file, line: line)
        field.tap()
        if let typed = field.value as? String, !typed.isEmpty, typed != field.placeholderValue {
            let clear = field.buttons["Clear text"].firstMatch
            XCTAssertTrue(clear.waitForExistence(timeout: Self.patience),
                          "The search field holds \"\(typed)\" and shows no Clear text button", file: file, line: line)
            clear.tap()
            let emptied = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"),
                                                    object: fixtureRows.firstMatch)
            XCTAssertEqual(XCTWaiter.wait(for: [emptied], timeout: Self.patience), .completed,
                           "The field was emptied and the last search's rows are still listed", file: file, line: line)
            field.tap()
        }
        field.typeText(text + "\n")
    }

    /// Submits `question` until `count` fixture rows are listed, and reads them top to bottom.
    ///
    /// The fixture volume is indexed during launch, and a Meaning search that runs first finds its
    /// documents in the bundled index and no row for them in the search index, so it lists nothing.
    private func ask(_ question: String, expecting count: Int,
                     file: StaticString = #filePath, line: UInt = #line) -> [(title: String, score: String)] {
        for _ in 1...5 {
            submit(question, file: file, line: line)
            // The last of the rows expected: it exists once at least `count` are listed.
            if fixtureRows.element(boundBy: count - 1).waitForExistence(timeout: 12) { break }
        }
        let rows = fixtureRows.allElementsBoundByIndex
        if rows.count != count {
            print("[#1577] \"\(question)\" listed \(rows.count) fixture rows; buttons on screen: "
                  + app.buttons.allElementsBoundByIndex.prefix(40).map { "\"\($0.label)\"" }.joined(separator: ", "))
        }
        XCTAssertEqual(rows.count, count, "\"\(question)\" should list \(count) fixture documents", file: file, line: line)
        return rows.sorted { $0.frame.minY < $1.frame.minY }
            .map { (title: Self.heading(of: $0.label), score: ($0.value as? String) ?? "") }
    }

    /// A row's heading: its label up to the first comma. A result's label is its heading and then the
    /// rest of what the row draws, joined by commas (#1684), and no fixture heading holds a comma.
    private static func heading(of label: String) -> String {
        String(label.prefix { $0 != "," })
    }

    /// More ▸ Save as Working Corpus…, with a name, saved.
    private func saveTheResultsAsAWorkingCorpus(file: StaticString = #filePath, line: UInt = #line) {
        let more = app.descendants(matching: .any).matching(identifier: "search.actions.more").firstMatch
        XCTAssertTrue(more.waitForExistence(timeout: Self.patience), "The actions bar has no More menu", file: file, line: line)
        more.tap()
        let save = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Save as Working Corpus'")).firstMatch
        XCTAssertTrue(save.waitForExistence(timeout: Self.patience), "The More menu has no Save as Working Corpus…",
                      file: file, line: line)
        save.tap()
        let sheet = app.navigationBars["Save Working Corpus"]
        XCTAssertTrue(sheet.waitForExistence(timeout: Self.patience), "Save as Working Corpus… opened no sheet",
                      file: file, line: line)
        let name = app.textFields["Corpus name"].firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: Self.patience), "The sheet has no name field", file: file, line: line)
        name.tap()
        name.typeText(Self.corpusName)
        let confirm = sheet.buttons["Save"].firstMatch
        XCTAssertTrue(confirm.isEnabled, "Save is dimmed with a name typed and results to keep", file: file, line: line)
        confirm.tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: sheet)
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: Self.patience), .completed,
                       "The Save Working Corpus sheet did not close", file: file, line: line)
    }

    /// Filters ▸ My Working Corpora ▸ the corpus, then Done.
    private func applyTheWorkingCorpus(file: StaticString = #filePath, line: UInt = #line) {
        let filters = app.descendants(matching: .any).matching(identifier: "search.actions.filter").firstMatch
        XCTAssertTrue(filters.waitForExistence(timeout: Self.patience), "The actions bar has no Filters control",
                      file: file, line: line)
        filters.tap()
        let panel = app.navigationBars["Filters"]
        XCTAssertTrue(panel.waitForExistence(timeout: Self.patience), "Filters did not open", file: file, line: line)

        // The group is below the fold on an iPhone: bring it up, then open it.
        let group = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label BEGINSWITH 'My Working Corpora'")).firstMatch
        let corpus = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", Self.corpusName)).firstMatch
        var swipes = 0
        while !group.exists && !corpus.exists && swipes < 8 {
            app.swipeUp()
            swipes += 1
        }
        if !corpus.exists {
            XCTAssertTrue(group.waitForExistence(timeout: Self.patience), """
                Filters has no My Working Corpora group after \(swipes) swipes. Elements: \
                \(app.staticTexts.allElementsBoundByIndex.prefix(40).map { "\"\($0.label)\"" }.joined(separator: ", "))
                """, file: file, line: line)
            group.tap()
        }
        if !corpus.waitForExistence(timeout: 8) {
            // The group may have opened below the fold.
            app.swipeUp()
        }
        XCTAssertTrue(corpus.waitForExistence(timeout: Self.patience), """
            My Working Corpora does not list "\(Self.corpusName)". Buttons: \
            \(app.buttons.allElementsBoundByIndex.prefix(40).map { "\"\($0.label)\"" }.joined(separator: ", "))
            """, file: file, line: line)
        corpus.tap()
        let done = panel.buttons["Done"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: Self.patience), "Filters has no Done", file: file, line: line)
        done.tap()
        let applied = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", Self.corpusName)).firstMatch
        XCTAssertTrue(applied.waitForExistence(timeout: Self.patience),
                      "No line says the search is inside \"\(Self.corpusName)\"", file: file, line: line)
    }
}

// MARK: - FilterVolumeListTests

/// Filters offers a volume that was indexed while the Search tab was on screen.
///
/// ## The defect
/// Search read the filter panel's volume list once, when the tab appeared, from the indexed set as it
/// stood then. The list gates four of the panel's groups: My Working Corpora, My Volume Scopes, By
/// Subject and Limit to Volumes. `MeaningResultsSeamTests`' third test met it on an iPhone 17 (iOS
/// 27.0) whose restored window opens on Search: the tab read the set a second before boot's own read
/// of the index began, and Filters had no My Working Corpora group to apply the corpus from. That
/// test sees the defect only where the app opens on Search, which the simulator's saved scene
/// decides, and only while boot's read loses the race; on an iPad Pro 13-inch whose saved scene opens
/// on Collections it passed. `SearchView.reloadAvailableVolumes` says what Search does now.
///
/// ## How this test makes it certain
/// The fixture is cold at launch (`FRUS_UI_TEST_COLD_SEEDED_VOLUME`), so the tab reads a set without
/// it whatever the timing. It is indexed only when the test, on Search, sends the signal that
/// finishes its download (`FRUS_UI_TEST_FINISH_SEEDED_DOWNLOAD_ON_SIGNAL`), and then by the app's own
/// post-download closure, as after any download. Nothing in between leaves the tab, so its `.task`
/// does not run again. A keyword search for the fixture's phrase says when the index holds it, so a
/// failure below is Filters' and not a slow index.
///
/// ## Devices
/// Any iPhone or iPad; nothing skips. A simulator that holds other indexed volumes draws Limit to
/// Volumes from the start, so the test looks for the fixture's own row in it, by its title.
///
/// Version history:
///   1.0 — 2026-10-15: initial implementation
@MainActor
final class FilterVolumeListTests: XCTestCase {

    private var app: XCUIApplication!
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    /// The seeded volume, `frus1961-63v06`, by words of its title that no other volume's title holds.
    private static let volumeTitle = "Kennedy-Khrushchev"
    /// The start of the fixture's document titles that a keyword search lists.
    private static let documentTitlePrefix = "UI Test Document"
    /// A phrase every fixture document holds and no published document does.
    private static let fixturePhrase = "\"Synthetic UI-test content\""
    /// Long, because a wait that is met returns at once and this Mac is not always quiet.
    private static let patience: TimeInterval = 30

    /// What this suite can tell the running app: `UITestBrowseSeams.Signal`'s raw value, repeated
    /// here because a UI suite cannot reference the app's constants.
    private enum SeamSignal: String {
        /// Finish the seeded volume's download (`FRUS_UI_TEST_FINISH_SEEDED_DOWNLOAD_ON_SIGNAL`).
        case finishSeededDownload = "bottsywattsy.FRUS-Explorer.uitest.finish-seeded-download"
    }

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_VOLUME"] = "frus1961-63v06"
        app.launchEnvironment["FRUS_UI_TEST_COLD_SEEDED_VOLUME"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_FINISH_SEEDED_DOWNLOAD_ON_SIGNAL"] = "1"
        app.launchArguments = UITestLaunch.arguments(startingOn: .search)
        // The post-download closure also fetches the volume's match file. The reader's own switch,
        // off, keeps the run offline; see `MeaningResultsSeamTests.setUp` for the spelling.
        app.launchArguments += ["-frus.semantic.autoDownloadShards", "<false/>"]
        app.launch()
        XCTAssertTrue(navigator.select(.search, resolveTimeout: 15).tapped,
                      "Could not open the Search tab, so this suite would read another screen")
    }

    override func tearDown() async throws {
        if let app {
            if app.state == .runningForeground {
                UITestPresentation.dismissAnyPresentation(in: app)
            }
            app.terminate()
        }
        app = nil
    }

    // MARK: Test

    func testFiltersOffersAVolumeIndexedWhileSearchIsOnScreen() throws {
        XCTAssertTrue(app.searchFields.firstMatch.waitForExistence(timeout: Self.patience),
                      "The Search tab shows no search field")
        XCTAssertFalse(filtersOffersTheVolume(), """
            Filters offers the seeded volume before its download has finished, though the launch \
            un-indexed it (FRUS_UI_TEST_COLD_SEEDED_VOLUME). Something else indexed it, so what \
            follows would pass whatever Search does.
            """)
        send(.finishSeededDownload)

        // The app's own post-download closure indexes the volume. Once it has, a keyword search for
        // the fixture's phrase lists its documents.
        let documents = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", Self.documentTitlePrefix))
        let deadline = Date().addingTimeInterval(4 * Self.patience)
        repeat {
            search(for: Self.fixturePhrase)
        } while !documents.firstMatch.waitForExistence(timeout: 10) && Date() < deadline
        XCTAssertTrue(documents.firstMatch.exists,
                      "The seeded volume's download was finished and the index never listed its documents")

        XCTAssertTrue(filtersOffersTheVolume(), """
            The index holds the seeded volume, and Filters ▸ Limit to Volumes does not offer it: the \
            panel's volume list is still the one the tab read when it appeared, before the volume \
            was indexed. On an iPhone or iPad that holds no other indexed volume, Limit to Volumes \
            and the other groups the list gates are not drawn at all.
            """)
    }

    // MARK: Steps

    /// Sends `signal` to the app as a Darwin notification. The app registered for it at boot.
    private func send(_ signal: SeamSignal) {
        XCTAssertTrue(notify_post(signal.rawValue) == NOTIFY_STATUS_OK,
                      "The system refused to post \(signal.rawValue), so the volume will never be indexed")
    }

    /// Replaces the field's text with `text` and submits it, emptying the field with its Clear text
    /// button (see `MeaningResultsSeamTests.submit`).
    private func search(for text: String) {
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: Self.patience), "The Search tab shows no search field")
        field.tap()
        if let typed = field.value as? String, !typed.isEmpty, typed != field.placeholderValue {
            let clear = field.buttons["Clear text"].firstMatch
            XCTAssertTrue(clear.waitForExistence(timeout: Self.patience),
                          "The search field holds \"\(typed)\" and shows no Clear text button")
            clear.tap()
            field.tap()
        }
        field.typeText(text + "\n")
    }

    /// Whether Filters ▸ Limit to Volumes ▸ Volumes lists the seeded volume. Opens Filters and closes it.
    ///
    /// Limit to Volumes is drawn only while some volume is indexed, above Person; on an iPhone it can
    /// be below the fold. So the panel is swiped until its Volumes row or the Person header is on
    /// screen, and the Person header with no Volumes row above it means the group is not drawn.
    private func filtersOffersTheVolume() -> Bool {
        let filters = app.descendants(matching: .any).matching(identifier: "search.actions.filter").firstMatch
        XCTAssertTrue(filters.waitForExistence(timeout: Self.patience), "The actions bar has no Filters control")
        filters.tap()
        let panel = app.navigationBars["Filters"]
        XCTAssertTrue(panel.waitForExistence(timeout: Self.patience), "Filters did not open")
        defer {
            let done = panel.buttons["Done"].firstMatch
            if done.waitForExistence(timeout: Self.patience) { done.tap() }
            let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: panel)
            XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: Self.patience), .completed, "Filters did not close")
        }

        let volumesRow = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Volumes'")).firstMatch
        let personHeader = app.staticTexts["Person"].firstMatch
        var swipes = 0
        while !volumesRow.exists && !personHeader.exists && swipes < 6 {
            app.swipeUp()
            swipes += 1
        }
        guard volumesRow.exists else { return false }
        volumesRow.tap()
        let list = app.navigationBars["Volumes"]
        XCTAssertTrue(list.waitForExistence(timeout: Self.patience), "Filters ▸ Volumes did not open")
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", Self.volumeTitle)).firstMatch
        let offered = row.waitForExistence(timeout: 5)
        // Back to the panel's root, where its Done is.
        list.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(panel.waitForExistence(timeout: Self.patience), "Filters ▸ Volumes did not go back")
        return offered
    }
}

// MARK: - FilterSheetDoneTests (#1918, IPS-1)

/// Closing Filters runs the search on screen again when its filters changed.
///
/// ## The defect
/// The iPhone and iPad Filters sheet edits the search's own fields, so the *Narrowed by* chips, the scope banners and
/// the filled filter glyph changed as soon as a filter did. **Done** only closed the sheet: nothing ran, and the list
/// went on showing the search from before the change, "3 results" under a chip that said they were narrowed to
/// editorial notes. Clear and then Done was the mirror image. The iOS manual's §7.4 told the reader to submit the
/// search again (the review's IPS-1). `SearchViewModel.filterSheetClosed()` says what closing does now.
///
/// ## Fixture
/// The spoken-row volume (`FRUS_UI_TEST_SEED_SPOKEN_VOLUME`, which `SearchResultVoiceOverTests` describes): a keyword
/// search for "xylograph" lists its document, its editorial note and its preface, and Filters ▸ Document Type ▸
/// Editorial notes only leaves the note alone.
///
/// ## Devices
/// iPhone 17 and iPad Pro 13-inch (M5), `OS=27.0`, with the iOS 27 timeout flags; nothing skips. On the code before the
/// fix each test fails at its first count after the sheet closes.
///
/// Version history:
///   1.0 — #1918 (L18, IPS-1): initial implementation
///   1.1 — row L170 (the owner's answer 860): Document Type is a menu on the iPhone and segments on the iPad, and each test
///         fails where the device shows the other
@MainActor
final class FilterSheetDoneTests: XCTestCase {

    /// The word every section of the spoken-row volume holds (`UITestVolumeSeeder.spokenQueryWord`).
    private static let query = "xylograph"
    /// The volume's document, its editorial note and its preface: the three rows the search lists.
    private static let document = "UI Test Spoken Document"
    private static let editorialNote = "UI Test Spoken Editorial Note"
    private static let preface = "UI Test Spoken Preface"
    /// Long, because a wait that is met returns at once and this Mac is not always quiet.
    private static let patience: TimeInterval = 30

    private var app: XCUIApplication!
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_SPOKEN_VOLUME"] = "1"
        app.launchArguments = UITestLaunch.arguments(startingOn: .search)
        app.launch()
        XCTAssertTrue(navigator.select(.search, resolveTimeout: 15).tapped,
                      "Could not open the Search tab, so this suite would read another screen")
    }

    override func tearDown() async throws {
        if let app {
            if app.state == .runningForeground {
                UITestPresentation.dismissAnyPresentation(in: app)
            }
            app.terminate()
        }
        app = nil
    }

    // MARK: Tests

    /// A filter changed in the sheet narrows the list when Done closes it.
    func testDoneRunsTheSearchAgainUnderTheChangedFilter() throws {
        runTheSearch()
        openFilters()
        chooseDocumentType("Editorial notes only")
        closeFiltersWithDone()
        assertTheListHolds([Self.editorialNote], count: "1 result", after: "Editorial notes only and Done")
    }

    /// Clear and then Done takes the filter away from the list as well as from the chips.
    func testClearAndDoneRunTheSearchAgainWithoutTheFilter() throws {
        runTheSearch()
        openFilters()
        chooseDocumentType("Editorial notes only")
        closeFiltersWithDone()
        assertTheListHolds([Self.editorialNote], count: "1 result", after: "Editorial notes only and Done")

        openFilters()
        let clear = app.navigationBars["Filters"].buttons["Clear"].firstMatch
        XCTAssertTrue(clear.waitForExistence(timeout: Self.patience),
                      "Filters offers no Clear while a document type is in force")
        clear.tap()
        closeFiltersWithDone()
        assertTheListHolds([Self.document, Self.editorialNote, Self.preface], count: "3 results",
                           after: "Clear and Done")
    }

    /// A swipe that closes the sheet runs the search again too: the chips already say the filter is in force.
    func testASwipeThatClosesFiltersRunsTheSearchAgain() throws {
        runTheSearch()
        openFilters()
        chooseDocumentType("Editorial notes only")
        let panel = app.navigationBars["Filters"]
        panel.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
            .press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98)))
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: panel)
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: Self.patience), .completed,
                       "A downward drag from its navigation bar did not close Filters")
        assertTheListHolds([Self.editorialNote], count: "1 result", after: "Editorial notes only and a swipe")
    }

    // MARK: Steps

    /// A result row, by the heading it draws. Found by `CONTAINS`, since a row that draws its number says it first.
    private func resultRow(_ heading: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", heading)).firstMatch
    }

    /// Runs the keyword search and waits for its three rows. The volume is indexed during launch, and a search that
    /// runs first lists nothing, so the query is submitted until the rows are there.
    private func runTheSearch(file: StaticString = #filePath, line: UInt = #line) {
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: Self.patience), "The Search tab shows no search field",
                      file: file, line: line)
        for attempt in 1...5 {
            field.tap()
            if attempt > 1, let typed = field.value as? String, typed == Self.query {
                field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: typed.count))
            }
            field.typeText(Self.query + "\n")
            if app.staticTexts["3 results"].firstMatch.waitForExistence(timeout: 12),
               [Self.document, Self.editorialNote, Self.preface].allSatisfy({
                   resultRow($0).waitForExistence(timeout: 5) }) {
                return
            }
        }
        XCTFail("A search for \"\(Self.query)\" did not list the spoken-row volume's three sections in five attempts",
                file: file, line: line)
    }

    /// Opens Filters from the actions bar.
    private func openFilters(file: StaticString = #filePath, line: UInt = #line) {
        let filters = app.descendants(matching: .any).matching(identifier: "search.actions.filter").firstMatch
        XCTAssertTrue(filters.waitForExistence(timeout: Self.patience), "The actions bar has no Filters control",
                      file: file, line: line)
        filters.tap()
        XCTAssertTrue(app.navigationBars["Filters"].waitForExistence(timeout: Self.patience), "Filters did not open",
                      file: file, line: line)
    }

    /// Chooses one of Document Type's three: from its menu on an iPhone, and as a segment on an iPad, whose window is wide here.
    /// The section is below the sheet's fold at its medium height, on an iPhone and on an iPad alike, so the sheet is first
    /// raised to its full height by its own navigation bar, and then swiped up until the control can be tapped.
    ///
    /// Two ways failed on the iPad Pro 13-inch (M5) under iOS 27.0. A drag from just below the sheet's bar moved nothing,
    /// probably because it began on the Limit by date switch. A swipe at the app's centre, which landed at the medium
    /// sheet's top edge, moved nothing in two runs of three (its recording shows eight swipes and the sheet still).
    private func chooseDocumentType(_ name: String, file: StaticString = #filePath, line: UInt = #line) {
        let isPhone = UIDevice.current.userInterfaceIdiom == .phone
        let control = isPhone ? app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Document type'")).firstMatch
                              : app.segmentedControls.buttons[name].firstMatch
        if !(control.exists && control.isHittable) {
            app.navigationBars["Filters"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
                .press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.08)))
        }
        var swipes = 0
        while !(control.exists && control.isHittable) && swipes < 8 {
            app.swipeUp()
            swipes += 1
        }
        XCTAssertTrue(control.exists && control.isHittable,
                      "Filters ▸ Document Type offers no \(isPhone ? "menu" : "\(name) segment") after \(swipes) swipes",
                      file: file, line: line)
        control.tap()
        guard isPhone else {
            XCTAssertTrue(control.isSelected, "\(name) is not selected after a tap on it", file: file, line: line)
            return
        }
        let item = app.buttons[name].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: Self.patience), "Document Type's menu has no \(name)", file: file, line: line)
        item.tap()
        // What VoiceOver reads of the row: its name and the choice, which iOS gives as the label or as the value.
        var reads = ""
        let deadline = Date().addingTimeInterval(Self.patience)
        repeat { reads = [control.label, (control.value as? String) ?? ""].filter { !$0.isEmpty }.joined(separator: ", ") }
        while !reads.hasSuffix(name) && Date() < deadline
        XCTAssertEqual(reads, "Document type, \(name)", "What the row reads after \(name) is chosen", file: file, line: line)
    }

    /// Closes Filters with its navigation bar's Done, and waits for it to go.
    private func closeFiltersWithDone(file: StaticString = #filePath, line: UInt = #line) {
        let panel = app.navigationBars["Filters"]
        let done = panel.buttons["Done"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: Self.patience), "Filters has no Done", file: file, line: line)
        done.tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: panel)
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: Self.patience), .completed, "Filters did not close",
                       file: file, line: line)
    }

    /// Requires the results header to read `count` and the list to hold exactly the rows of `headings` among the three.
    private func assertTheListHolds(_ headings: [String], count: String, after step: String,
                                    file: StaticString = #filePath, line: UInt = #line) {
        let header = app.staticTexts[count].firstMatch
        if !header.waitForExistence(timeout: Self.patience) {
            let shot = XCTAttachment(screenshot: app.screenshot())
            shot.name = "After \(step)"
            shot.lifetime = .keepAlways
            add(shot)
        }
        XCTAssertTrue(header.exists, """
            After \(step) the results header does not read "\(count)": the list was not searched again under the \
            filters the chips describe
            """, file: file, line: line)
        for heading in [Self.document, Self.editorialNote, Self.preface] {
            if headings.contains(heading) {
                XCTAssertTrue(resultRow(heading).waitForExistence(timeout: Self.patience),
                              "After \(step) the list has no row for \(heading)", file: file, line: line)
            } else {
                let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"),
                                                     object: resultRow(heading))
                XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: Self.patience), .completed,
                               "After \(step) the list still has a row for \(heading)", file: file, line: line)
            }
        }
    }
}

// MARK: - FilterDateRangeHandOffTests (#2013, L57)

/// Filters ▸ Limit by date shows the two days a hand-off gave Search, and a day picked there is the day the search is
/// then filtered by.
///
/// ## The defect
/// On iPhone and iPad, Search read a hand-off's two days into its filter's dates at midnight GMT, and wrote the dates
/// back as days in GMT (#2013), while Filters' two date pickers show and set those dates in the device's zone. West of
/// UTC midnight GMT is the evening before. On the code before the fix (iPhone 17, iOS 27.0, New York's zone,
/// 2026-11-27), after a hand-off of 1 to 31 October 1962 the pickers read Sep 30, 1962 and Oct 30, 1962, over a
/// *Narrowed by* chip, and a search, on the 1st and the 31st. A pick keeps the time of day of the date the picker held:
/// the 5th was picked at 20:00 EDT, which is the 6th in GMT, and so was written as the 6th.
///
/// ## Fixture
/// The search seam hands Search a keyword search on two days (`FRUS_UI_TEST_SEARCH_ON_SIGNAL`, with
/// `FRUS_UI_TEST_SEARCH_ON_SIGNAL_DATES`) through `AppState.openSearch(_:from:)`, the route Chronology's Search in this
/// range takes, when the test posts the search signal. The spoken-row volume (`FRUS_UI_TEST_SEED_SPOKEN_VOLUME`) gives
/// Search an index. The app runs in New York's zone (`TZ`), west of UTC, whatever zone the Mac is in.
///
/// ## Devices
/// iPhone 17 and iPad Pro 13-inch (M5), `OS=27.0`; nothing skips. Measured on 2026-11-27: 2 passed on each, and on the
/// code before the fix 2 failed (iPhone 17). On the iPad run each test alone on a fresh boot: `backboardd` aborted in
/// Metal at the second launch of one boot (#1620's frames). On the iPhone leave the app installed: a fresh install's first
/// launch opens the while-indexing guide over Search. The runbook's entry has the rest.
///
/// Version history:
///   1.0 — #2013 (L57): initial implementation
///   1.1 — row L170 (2026-12-23, the owner's answer 849): the chip names its days in words (`SearchDateChip`)
@MainActor
final class FilterDateRangeHandOffTests: XCTestCase {

    /// The words the hand-off searches for: every section of the spoken-row volume holds it
    /// (`UITestVolumeSeeder.spokenQueryWord`).
    private static let words = "xylograph"
    /// The first of the hand-off's two days, as Chronology's Search in this range writes 1 October 1962.
    private static let firstDay = "1962-10-01"
    /// The last of them, 31 October 1962.
    private static let lastDay = "1962-10-31"
    /// The zone the app runs in: New York's, west of UTC, where the defect showed.
    private static let zone = "America/New_York"
    /// `UITestBrowseSeams.Signal.search`'s raw value, repeated because a UI suite cannot reference the app's constants.
    private static let searchSignal = "bottsywattsy.FRUS-Explorer.uitest.search"
    /// Long, because a wait that is met returns at once and this Mac is not always quiet.
    private static let patience: TimeInterval = 30

    private var app: XCUIApplication!
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    /// Filters' two date pickers, From above To.
    private enum Picker: String {
        case from = "From"
        case to = "To"
    }

    override func setUp() async throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    override func tearDown() async throws {
        if let app {
            if app.state == .runningForeground {
                UITestPresentation.dismissAnyPresentation(in: app)
            }
            app.terminate()
        }
        app = nil
    }

    // MARK: Tests

    /// After the hand-off, From and To show the two days it carried.
    func testThePickersShowTheDaysAHandOffGave() throws {
        launch()
        handOff()
        openFilters()
        XCTAssertEqual(shownDay(of: .from), Self.firstDay, """
            After a hand-off of \(Self.firstDay) to \(Self.lastDay), Filters' From picker shows another day, under a \
            Narrowed by chip that names \(Self.firstDay). It draws \(drawn(by: .from))
            """)
        XCTAssertEqual(shownDay(of: .to), Self.lastDay, """
            After a hand-off of \(Self.firstDay) to \(Self.lastDay), Filters' To picker shows another day, under a \
            Narrowed by chip that names \(Self.lastDay). It draws \(drawn(by: .to))
            """)
    }

    /// A day picked in From after the hand-off is the day the *Narrowed by* chip then names. A pick keeps the time of day
    /// of the date the picker held, so on the code before the fix the 5th was picked at 20:00, New York's evening, and
    /// written as the 6th.
    func testADayPickedAfterAHandOffIsTheDayTheFilterNames() throws {
        launch()
        handOff()
        openFilters()
        let before = shownDay(of: .from)
        pickTheFifth(in: .from)
        let picked = try XCTUnwrap(shownDay(of: .from), "From shows no day after the pick. It draws \(drawn(by: .from))")
        XCTAssertNotEqual(picked, before, "Tapping the 5th in From's calendar left From on \(picked)")
        closeFiltersWithDone()
        let chip = SearchDateChip.shown(in: app)
        XCTAssertTrue(chip.waitForExistence(timeout: Self.patience), "The Narrowed by row has no date chip after the pick")
        XCTAssertTrue(chip.label.hasPrefix("Remove the \(SearchDateChip.inWords(picked)) – "), """
            From shows \(picked) after the pick, and the Narrowed by chip, which names the days the search runs on, \
            reads "\(chip.label)"
            """)
    }

    // MARK: Steps

    /// Launches the app in New York's zone on the Search tab, with the search seam armed for the hand-off.
    private func launch(file: StaticString = #filePath, line: UInt = #line) {
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_SPOKEN_VOLUME"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEARCH_ON_SIGNAL"] = Self.words
        app.launchEnvironment["FRUS_UI_TEST_SEARCH_ON_SIGNAL_DATES"] = "\(Self.firstDay)/\(Self.lastDay)"
        // The app's zone, whatever the Mac's. L57 measured that it reaches the app: under the same build a run in
        // Tokyo's zone showed 1 October where this one showed 30 September.
        app.launchEnvironment["TZ"] = Self.zone
        app.launchArguments = UITestLaunch.arguments(startingOn: .search)
        app.launch()
        XCTAssertTrue(navigator.select(.search, resolveTimeout: 15).tapped,
                      "Could not open the Search tab, so this suite would read another screen", file: file, line: line)
    }

    /// Posts the search signal until the hand-off's date chip is on screen. The app listens for the signal once its boot
    /// has armed the seam, which can be after the Search tab is up, and it acts on the first signal alone.
    private func handOff(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(app.searchFields.firstMatch.waitForExistence(timeout: Self.patience),
                      "The Search tab shows no search field", file: file, line: line)
        let chip = SearchDateChip.naming(Self.firstDay, to: Self.lastDay, in: app)
        let deadline = Date().addingTimeInterval(4 * Self.patience)
        repeat {
            XCTAssertEqual(notify_post(Self.searchSignal), UInt32(NOTIFY_STATUS_OK),
                           "The system refused to post \(Self.searchSignal), so no hand-off will arrive",
                           file: file, line: line)
        } while !chip.waitForExistence(timeout: 5) && Date() < deadline
        XCTAssertTrue(chip.exists, "The hand-off of \(Self.firstDay) to \(Self.lastDay) put no date chip on screen",
                      file: file, line: line)
    }

    /// Opens Filters from the actions bar.
    private func openFilters(file: StaticString = #filePath, line: UInt = #line) {
        let filters = app.descendants(matching: .any).matching(identifier: "search.actions.filter").firstMatch
        XCTAssertTrue(filters.waitForExistence(timeout: Self.patience), "The actions bar has no Filters control",
                      file: file, line: line)
        filters.tap()
        XCTAssertTrue(app.navigationBars["Filters"].waitForExistence(timeout: Self.patience), "Filters did not open",
                      file: file, line: line)
    }

    /// Closes Filters with its navigation bar's Done, and waits for it to go.
    private func closeFiltersWithDone(file: StaticString = #filePath, line: UInt = #line) {
        let panel = app.navigationBars["Filters"]
        let done = panel.buttons["Done"].firstMatch
        XCTAssertTrue(done.waitForExistence(timeout: Self.patience), "Filters has no Done", file: file, line: line)
        done.tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: panel)
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: Self.patience), .completed, "Filters did not close",
                       file: file, line: line)
    }

    /// Filters' date picker `picker`: From above To. A picker's calendar, while it is open, is a date picker too, and
    /// the tallest, so only the two compact ones count.
    private func datePicker(_ picker: Picker) -> XCUIElement? {
        let compact = app.datePickers.allElementsBoundByIndex
            .filter { $0.exists && !$0.frame.isEmpty && $0.frame.height < 80 }
            .sorted { $0.frame.minY < $1.frame.minY }
        guard compact.count >= 2 else { return nil }
        return picker == .from ? compact[0] : compact[1]
    }

    /// What `picker` draws: its labels and values, the date it shows among them ("Date Picker", "Oct 1, 1962").
    private func drawn(by picker: Picker) -> [String] {
        guard let element = datePicker(picker) else { return ["no \(picker.rawValue) picker"] }
        var texts: [String] = []
        for part in [element] + element.descendants(matching: .any).allElementsBoundByIndex {
            texts.append(part.label)
            if let value = part.value as? String { texts.append(value) }
        }
        return texts.filter { !$0.isEmpty }
    }

    /// The day `picker` shows, as `yyyy-MM-dd`; `nil` when nothing it draws reads as a date.
    private func shownDay(of picker: Picker) -> String? {
        for text in drawn(by: picker) {
            if let day = Self.day(fromShown: text) { return day }
        }
        return nil
    }

    /// The `yyyy-MM-dd` day that a date as a compact picker draws it names ("Oct 1, 1962"), or `nil`.
    private static func day(fromShown text: String) -> String? {
        let reader = DateFormatter()
        reader.locale = Locale(identifier: "en_US_POSIX")
        reader.timeZone = TimeZone(identifier: "UTC")
        reader.dateFormat = "MMM d, yyyy"
        guard let date = reader.date(from: text.trimmingCharacters(in: .whitespacesAndNewlines)) else { return nil }
        let writer = DateFormatter()
        writer.locale = reader.locale
        writer.timeZone = reader.timeZone
        writer.dateFormat = "yyyy-MM-dd"
        return writer.string(from: date)
    }

    /// Opens `picker`'s calendar, taps its 5th, and closes the calendar with a tap where the picker is, which lands on
    /// the calendar's dismiss region. On an iPhone the calendar opens over the sheet's navigation bar, so a tap there
    /// would pick another day.
    ///
    /// The point is fixed on the screen before the calendar opens. `datePicker(_:)`'s element is bound to its place
    /// among the date pickers, and the open calendar, a date picker too, takes the first place: a coordinate on the
    /// element then lands in the calendar's middle, and picked the 10th (measured on an iPhone 17, iOS 27.0).
    private func pickTheFifth(in picker: Picker, file: StaticString = #filePath, line: UInt = #line) {
        guard let element = datePicker(picker) else {
            XCTFail("Filters has no \(picker.rawValue) date picker", file: file, line: line)
            return
        }
        let frame = element.frame
        let window = app.frame
        let control = app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: frame.midX - window.minX, dy: frame.midY - window.minY))
        control.tap()
        let month = app.buttons["DatePicker.NextMonth"].firstMatch
        XCTAssertTrue(month.waitForExistence(timeout: Self.patience), "\(picker.rawValue)'s calendar did not open",
                      file: file, line: line)
        // A day's button reads "Wednesday, September 5": the 5th of whichever month the picker opened on.
        let fifth = app.buttons.matching(NSPredicate(format: "label ENDSWITH %@", " 5")).allElementsBoundByIndex
            .first { $0.isHittable && Self.namesAMonth($0.label) }
        guard let fifth else {
            XCTFail("\(picker.rawValue)'s calendar has no 5th to tap", file: file, line: line)
            return
        }
        fifth.tap()
        control.tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: month)
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: Self.patience), .completed,
                       "\(picker.rawValue)'s calendar did not close", file: file, line: line)
    }

    /// Whether `label` names a month, as a calendar's day does.
    private static func namesAMonth(_ label: String) -> Bool {
        ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October",
         "November", "December"].contains { label.contains($0) }
    }
}

// MARK: - MeaningStripFitTests

/// Search in Meaning mode at five text sizes on the two iPhone widths: the Keywords | Meaning control, the actions bar
/// and the Meaning strip under the search field, and a result between them and the tab shell's banner; and at AX5 the
/// whole caption, a tap away.
///
/// ## The defect it guards
/// The Meaning strip (`SemanticModeStrip`) is drawn in the top inset under the actions bar, and its sentences grew with
/// the reader's text size. A Meaning search adds to its opening what the run could not do, and the fixture's near
/// question gives it its longest caption: "Of the close matches, 77 aren’t listed…" and "The app couldn’t rank 720
/// possible matches in 248 volumes…" (the `MeaningResultsSeamTests` header says why). At the accessibility sizes the
/// inset was then taller than the screen, and SwiftUI centres a view taller than its room, so the control and the
/// actions bar went above the screen and the list below it. Found by #1577 lane 7 on an iPhone 17 (iOS 27.0): the More
/// menu at y −394 at AX5, and no result row on screen at AX3 or AX5. A reader at those sizes could reach none of More,
/// Sort or Filters in Meaning mode. On the code before the fix this suite failed at AX3 and AX5 on an iPhone 17, the
/// strip 857 and 1,530 points tall, and at AX1, AX3 and AX5 on an iPhone SE, 404, 896 and 1,785. With the sentences the
/// owner worded in row 1.1's copy pass, the whole caption took 13 lines at XXXL on an iPhone SE, 297 points, and the
/// first result started a point under the banner; since then an iPhone draws the row from XXXL up (the owner's answer
/// 474).
///
/// ## What it requires
/// Once the near question has listed the fixture's three, with the keyboard put away (the tab shell's banner gives way
/// to a keyboard, #1070): the control and the bar's five controls inside the window and under the search field's foot,
/// the bar under the control and above the banner; the strip starting under the bar and above the banner, with every
/// sentence of its caption in what VoiceOver reads; and the first result under the strip, where it can be read at rest or, since
/// row L200, after a scroll where the strip scrolls with it (``SearchResultRoom``). At L the list
/// says above that result what the percentages mean, and from XXXL up, where that would leave no result on the screen, the
/// strip's sheet says it and VoiceOver reads it from the strip (row L172). From XXXL up
/// the strip is one row, its ⓘ inside it and the window and 44 points each way, no less, as a target, and no more,
/// since the row is drawn at XXXL at most, and the row no taller than its ⓘ; at L the strip is the whole caption and
/// offers no ⓘ. It requires the banner, as `ResultSelectionBarFitTests` does, and since L152 the banner of a reader with
/// iCloud off, **iCloud Account Issue**, which the launch names (`UITestLaunch.iCloudOffEnvironment`): a UI test's own
/// banner is **Local Only**, which is shorter at the accessibility sizes, so before L152 the suite measured less banner
/// than such a reader sees. Each accessibility size proves it took effect by the search field's height, and
/// every run prints `[Meaning strip]` lines with the frames, pass or fail, and attaches a screenshot of what it
/// measured.
///
/// A sixth test opens the ⓘ at AX5 and requires the sheet to hold the whole caption, a paragraph to each part, with what
/// the percentages mean after its opening, starting under its navigation bar, and its Done to close it.
///
/// Every frame is read from one accessibility snapshot (`XCUIElement.snapshot()`), as `TabShellBannerClearanceTests`
/// reads its lists: a query per frame costs 4 to 13 s under Xcode 27.1 (`SearchLayerBaseRowFitTests`).
///
/// ## Devices
/// An iPhone 17 (402 pt) and an iPhone SE (3rd generation, 375 pt, iOS 27), as for the other suites that measure
/// Search's top inset. It skips on an iPad.
///
/// Version history:
///   1.0 — the Meaning strip at the accessibility sizes: initial implementation
///   1.1 — 2026-12-10: row 1.1's copy pass — the row from XXXL up (the owner's answer 474), and the disclosures in the
///         owner's words
///   1.2 — L152: launches as a reader with iCloud off, and requires their banner
///   1.3 — row L172 (the owner's answer 744): what the percentages mean, above the first result at L and in the strip's sheet
///         from XXXL up
///   1.4 — 2026-12-31 (row L200, #2365): a result can be read, at rest or after a scroll (`SearchResultRoom`)
@MainActor
final class MeaningStripFitTests: XCTestCase {

    private var app: XCUIApplication!
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    /// The search field's height at the default text size, measured once per run.
    private static var defaultFieldHeight: CGFloat = 0
    private static let phoneOnlyReason =
        "iPhone-only: the suites that measure Search's top inset run on the two iPhone widths, where it is tightest"
    /// How every caption of the strip begins, and the row's own words at the accessibility sizes.
    private static let stripOpening = "Meaning search (experimental)"
    /// What only the near question's run that listed the fixture's three adds to the strip: of its 80 hits in the real
    /// volume the fixture holds three, and 720 of its 800 candidates lie in volumes the seam has no match file for.
    private static let disclosures = ["Of the close matches, 77 aren’t listed",
                                      "The app couldn’t rank 720 possible matches in 248 volumes"]
    /// How the two sentences on the percentages begin (`SemanticScoreCopy.explanation(insideASet:)`).
    private static let scoreNoteOpening = "The percentage is how close a match’s meaning is to your question"
    /// The actions bar's controls, in the order the row lays them out.
    private static let barIdentifiers = ["search.actions.filter", "search.actions.examine", "search.actions.checklist",
                                         "search.actions.sort", "search.actions.more"]
    /// The title of the sheet the strip's ⓘ opens (`SemanticModeStrip.sheetTitle`).
    private static let sheetTitle = "Meaning Search"

    /// Whether an iPhone draws the strip as its one row at `category`: from XXXL up (`SemanticModeStrip.drawsRow`),
    /// since row 1.1's copy pass (the owner's answer 474), where it was at the accessibility sizes alone.
    ///
    /// - Parameter category: The content-size category the test launched at.
    /// - Returns: `true` where the strip is the row.
    private static func drawsRow(_ category: String) -> Bool {
        category.contains("Accessibility") || category == "UICTContentSizeCategoryXXXL"
    }

    override func tearDown() async throws {
        if let app {
            LayerScreen(app: app).leave()
            app.terminate()
        }
        app = nil
    }

    func testMeaningStripFitsAtStandardSize() throws { try assertMeaningScreenFits(at: nil, named: "L") }
    func testMeaningStripFitsAtLargestStandardSize() throws {
        try assertMeaningScreenFits(at: "UICTContentSizeCategoryXXXL", named: "XXXL")
    }
    func testMeaningStripFitsAtFirstAccessibilitySize() throws {
        try assertMeaningScreenFits(at: "UICTContentSizeCategoryAccessibilityM", named: "AX1")
    }
    func testMeaningStripFitsAtMiddleAccessibilitySize() throws {
        try assertMeaningScreenFits(at: "UICTContentSizeCategoryAccessibilityXL", named: "AX3")
    }
    func testMeaningStripFitsAtLargestAccessibilitySize() throws {
        try assertMeaningScreenFits(at: "UICTContentSizeCategoryAccessibilityXXXL", named: "AX5")
    }

    /// The strip's ⓘ at AX5 opens the whole caption at the reader's size, a paragraph to each part.
    func testTheWholeCaptionOpensFromTheStripAtLargestAccessibilitySize() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone, Self.phoneOnlyReason)
        launch(at: "UICTContentSizeCategoryAccessibilityXXXL")
        let screen = LayerScreen(app: app)
        screen.chooseMeaning()
        askUntilTheStripDiscloses(screen, at: "AX5")
        screen.putTheKeyboardAway()

        let more = screen.element("search.meaning.strip.more")
        XCTAssertTrue(more.waitForExistence(timeout: LayerScreen.patience), "The strip offers no ⓘ at AX5")
        XCTAssertEqual(more.label, "About Meaning search", "The ⓘ's name for VoiceOver")
        more.tap()
        let sheet = app.navigationBars[Self.sheetTitle]
        XCTAssertTrue(sheet.waitForExistence(timeout: LayerScreen.patience), "The ⓘ opened no \(Self.sheetTitle) sheet")

        // Each part of the caption is a paragraph of its own, the opening first. The paragraphs are read by their
        // identifier and from one snapshot: the row behind the sheet begins with the opening's words too.
        let part = app.staticTexts.matching(identifier: "search.meaning.strip.sheet.part")
        XCTAssertTrue(part.element(boundBy: 1 + Self.disclosures.count).waitForExistence(timeout: LayerScreen.patience), """
            The sheet does not hold the opening, what the percentages mean and the \(Self.disclosures.count) disclosures as \
            paragraphs
            """)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "The whole caption at AX5"
        shot.lifetime = .keepAlways
        add(shot)
        var paragraphs: [(frame: CGRect, label: String)] = []
        func collect(_ node: XCUIElementSnapshot) {
            if node.identifier == "search.meaning.strip.sheet.part" { paragraphs.append((node.frame, node.label)) }
            node.children.forEach(collect)
        }
        collect(try app.snapshot())
        let barFoot = sheet.frame.maxY
        print("[Meaning strip] sheet: bar foot \(Int(barFoot)), paragraphs at y "
              + paragraphs.map { Self.span($0.frame) }.joined(separator: ", "))
        XCTAssertEqual(paragraphs.count, 2 + Self.disclosures.count, "The sheet's paragraphs: \(paragraphs.map(\.label))")
        for (paragraph, start) in zip(paragraphs, [Self.stripOpening, Self.scoreNoteOpening] + Self.disclosures) {
            XCTAssertTrue(paragraph.label.hasPrefix(start), "A paragraph of the sheet begins \"\(paragraph.label.prefix(40))\", "
                          + "where the caption's part begins \"\(start)\"")
        }
        let opening = try XCTUnwrap(paragraphs.first).frame
        XCTAssertGreaterThanOrEqual(opening.minY, barFoot - 0.5, "The sheet's opening is behind its navigation bar")
        XCTAssertLessThan(opening.minY, app.windows.firstMatch.frame.maxY, "The sheet's opening is below the screen")
        XCTAssertTrue(zip(paragraphs, paragraphs.dropFirst()).allSatisfy { $0.frame.maxY <= $1.frame.minY + 0.5 },
                      "The sheet's paragraphs are not one under another, in the caption's order")
        // Done closes it.
        sheet.buttons["Done"].firstMatch.tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: sheet)
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: LayerScreen.patience), .completed, "Done left the sheet open")
    }

    private func assertMeaningScreenFits(at category: String?, named size: String) throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .phone, Self.phoneOnlyReason)
        if Self.defaultFieldHeight == 0 {
            launch(at: nil)
            let field = app.searchFields.firstMatch
            XCTAssertTrue(field.waitForExistence(timeout: LayerScreen.patience), "The Search tab shows no search field")
            Self.defaultFieldHeight = field.frame.height
        }
        launch(at: category)
        let screen = LayerScreen(app: app)
        screen.chooseMeaning()
        askUntilTheStripDiscloses(screen, at: size)
        // The layout a reader reads the list in: the keyboard the search raised put away, and the banner back.
        screen.putTheKeyboardAway()
        // Up whatever account the simulator has, with the keyboard away: the banner of a reader with iCloud off,
        // which the launch names (L152). `ResultSelectionBarFitTests` relies on it the same way.
        XCTAssertTrue(screen.element("tabShell.syncBanner").waitForExistence(timeout: LayerScreen.patience),
                      "The tab shell's banner is not showing, so nothing here is measured against it")

        let reading = try MeaningScreenReading(app.snapshot(), stripOpening: Self.stripOpening,
                                               barIdentifiers: Self.barIdentifiers)
        if let bannerLabel = reading.bannerLabel { UITestLaunch.assertICloudOffBanner(bannerLabel, at: size) }
        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "Meaning strip at \(size)"
        screenshot.lifetime = .keepAlways
        add(screenshot)
        let window = reading.window
        let barFrames = Self.barIdentifiers.compactMap { identifier in reading.bar[identifier].map { (identifier, $0) } }
        let barTop = barFrames.map(\.1.minY).min() ?? 0
        let barFoot = barFrames.map(\.1.maxY).max() ?? 0
        // The measurement record, printed before anything is required of it.
        print("[Meaning strip] \(size) window \(Int(window.width))x\(Int(window.height)) "
              + "field foot \(reading.field.map { String(Int($0.maxY)) } ?? "none") "
              + "control y \(Self.span(reading.picker)) bar y \(Int(barTop))–\(Int(barFoot)) "
              + "x \(Int(barFrames.map(\.1.minX).min() ?? 0))–\(Int(barFrames.map(\.1.maxX).max() ?? 0)) "
              + "more y \(Self.span(reading.bar["search.actions.more"])) "
              + "strip y \(Self.span(reading.stripFrame)) (\(reading.stripFrame.map { String(Int($0.height)) } ?? "no") pt) "
              + "ⓘ \(reading.wholeCaptionButton.map { "x \(Int($0.minX))–\(Int($0.maxX)) \(Int($0.width))x\(Int($0.height))" } ?? "none") "
              + "banner top \(reading.banner.map { String(Int($0.minY)) } ?? "none") "
              + "score note y \(Self.span(reading.scoreNote)) "
              + "first row top \(reading.firstRowTop.map { String(Int($0)) } ?? "none")")
        let field = try XCTUnwrap(reading.field, "The snapshot holds no search field at \(size)")
        let picker = try XCTUnwrap(reading.picker, "The snapshot holds no Keywords | Meaning control at \(size)")
        XCTAssertEqual(barFrames.map(\.0), Self.barIdentifiers, "The snapshot does not hold the whole actions bar at \(size)")
        let strip = try XCTUnwrap(reading.stripFrame, "The snapshot holds no Meaning strip at \(size)")
        let speech = try XCTUnwrap(reading.stripSpeech, "Nothing VoiceOver reads begins \"\(Self.stripOpening)\" at \(size)")
        let bannerTop = try XCTUnwrap(reading.banner, "The snapshot holds no banner at \(size)").minY

        // The control and the bar inside the window, under the search field, the bar under the control.
        for (name, frame) in [("the Keywords | Meaning control", picker)] + barFrames {
            XCTAssertGreaterThanOrEqual(frame.minY, field.maxY - 0.5,
                                        "\(name) is above the screen or behind the search field at \(size): \(frame)")
            XCTAssertGreaterThanOrEqual(frame.minX, 0, "\(name) runs off the leading edge at \(size): \(frame)")
            XCTAssertLessThanOrEqual(frame.maxX, window.maxX + 0.5, "\(name) runs off the trailing edge at \(size): \(frame)")
            XCTAssertGreaterThan(frame.width, 0, "\(name) has no width at \(size)")
        }
        XCTAssertGreaterThanOrEqual(barTop, picker.maxY - 0.5,
                                    "The actions bar is drawn over the Keywords | Meaning control at \(size)")
        XCTAssertLessThanOrEqual(barFoot, bannerTop + 0.5, "The actions bar is under the banner at \(size)")
        // The strip starts under the bar, on screen, and VoiceOver reads the whole of it.
        XCTAssertGreaterThanOrEqual(strip.minY, barFoot - 0.5, "The strip is drawn over the actions bar at \(size)")
        XCTAssertLessThan(strip.minY, bannerTop, "The strip starts under the banner at \(size)")
        for disclosure in Self.disclosures {
            XCTAssertTrue(speech.contains(disclosure),
                          "VoiceOver does not read \"\(disclosure)\" in the strip at \(size): \(speech)")
        }
        // From XXXL up the strip is one row with its ⓘ in it; at L it is the caption.
        if let category, Self.drawsRow(category) {
            let more = try XCTUnwrap(reading.wholeCaptionButton, "The strip offers no ⓘ at \(size)")
            XCTAssertGreaterThanOrEqual(more.minX, 0, "The ⓘ runs off the leading edge at \(size): \(more)")
            XCTAssertLessThanOrEqual(more.maxX, window.maxX + 0.5, "The ⓘ runs off the trailing edge at \(size): \(more)")
            XCTAssertGreaterThanOrEqual(more.width, 44 - 0.5, "The ⓘ is under 44 points wide at \(size)")
            XCTAssertGreaterThanOrEqual(more.height, 44 - 0.5, "The ⓘ is under 44 points tall at \(size)")
            XCTAssertGreaterThanOrEqual(more.minY, strip.minY - 0.5, "The ⓘ is above the strip at \(size)")
            XCTAssertLessThanOrEqual(more.maxY, strip.maxY + 0.5, "The ⓘ is below the strip at \(size)")
            // Drawn at XXXL at most, the row keeps to its ⓘ's 44 points. Uncapped, the ⓘ grew to 62 points at AX5 on
            // an iPhone SE and the row's words were cut to "Meaning…", which no frame shows; at AX3 the row took 77.
            XCTAssertLessThanOrEqual(max(more.width, more.height), 44 + 0.5,
                                     "The ⓘ grew past 44 points at \(size): the row is not drawn at XXXL at most")
            XCTAssertLessThanOrEqual(strip.height, more.height + 0.5,
                                     "The row is taller than its ⓘ at \(size): its words take more than one line, or its glyph is past XXXL")
        } else {
            XCTAssertNil(reading.wholeCaptionButton, "The strip offers its ⓘ at \(size), below XXXL")
        }
        // The first result is under the strip. Where the strip scrolls with the results, it can be too far down to be in the tree
        // yet, and whether it can be read is asked at the end.
        let rowTop = reading.firstRowTop ?? .infinity
        XCTAssertGreaterThanOrEqual(rowTop, strip.maxY - 0.5, "the first result is drawn over the strip at \(size)")
        // What the percentages mean: above that result at L, and in the strip's sheet, whose words VoiceOver reads from the
        // strip, where the strip is a row.
        if let category, Self.drawsRow(category) {
            XCTAssertNil(reading.scoreNote, "the list says what its percentages mean at \(size), where the strip's sheet does")
            XCTAssertTrue(speech.contains(Self.scoreNoteOpening),
                          "VoiceOver does not read what the percentages mean in the strip at \(size): \(speech)")
        } else {
            let note = try XCTUnwrap(reading.scoreNote, "the list doesn't say what its percentages mean at \(size)")
            XCTAssertGreaterThanOrEqual(note.minY, strip.maxY - 0.5, "the list is drawn over the strip at \(size)")
            XCTAssertLessThanOrEqual(note.maxY, rowTop + 0.5, "the first result is drawn over the line above it at \(size)")
            XCTAssertFalse(speech.contains(Self.scoreNoteOpening), "the strip and the list both say it at \(size)")
        }

        // The category really applied.
        if let category, category.contains("Accessibility") {
            XCTAssertGreaterThan(field.height, Self.defaultFieldHeight + 1, """
                \(size) rendered the search field at its default height (\(field.height) vs \(Self.defaultFieldHeight)): \
                the content-size category did not take effect, so this run says nothing
                """)
        }
        SearchResultRoom.require(screen.fixtureRows, in: app, under: field.maxY, above: bannerTop, at: "\(size), by meaning")
    }

    /// Submits the near question until the strip says what only the run that listed the fixture's three says. The
    /// fixture is indexed during launch, and a Meaning search that runs first lists none of it, with every one of its
    /// 80 hits not listed. The wait is on the strip and not on the rows: on the code before the fix the list was below
    /// the screen at AX3 and AX5, and a list draws only the rows near the screen, so there was no row to wait for.
    private func askUntilTheStripDiscloses(_ screen: LayerScreen, at size: String,
                                           file: StaticString = #filePath, line: UInt = #line) {
        // Any element: at the accessibility sizes the caption is what VoiceOver reads of the row's words, not the
        // words drawn.
        let disclosed = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", Self.disclosures[0])).firstMatch
        for _ in 1...5 {
            screen.submit(LayerScreen.nearQuestion, file: file, line: line)
            if disclosed.waitForExistence(timeout: 12) { return }
        }
        XCTFail("At \(size) the strip never said \"\(Self.disclosures[0])\"; texts on screen: "
                + app.staticTexts.allElementsBoundByIndex.prefix(40).map { "\"\($0.label)\"" }.joined(separator: ", "),
                file: file, line: line)
    }

    private func launch(at category: String?) {
        if let app {
            LayerScreen(app: app).leave()
            app.terminate()
        }
        app = LayerScreen.launch(contentSizeCategory: category, iCloudOff: true)
        XCTAssertTrue(navigator.select(.search, resolveTimeout: 15).tapped,
                      "Could not open the Search tab, so this suite would read another screen")
    }

    /// A frame's vertical extent, to the point, or "none".
    private static func span(_ frame: CGRect?) -> String {
        frame.map { "\(Int($0.minY))–\(Int($0.maxY))" } ?? "none"
    }
}

/// What `MeaningStripFitTests` measures, read from one accessibility snapshot of the app.
@MainActor
private struct MeaningScreenReading {
    /// The window's frame.
    private(set) var window: CGRect = .zero
    /// The search field's frame.
    private(set) var field: CGRect?
    /// The Keywords | Meaning control's frame.
    private(set) var picker: CGRect?
    /// The actions bar's controls' frames, by identifier.
    private(set) var bar: [String: CGRect] = [:]
    /// The Meaning strip's frame: the row's at the accessibility sizes, the caption's otherwise.
    var stripFrame: CGRect? { row ?? caption?.frame }
    /// What VoiceOver reads of the strip: the caption's label, at the accessibility sizes the row's words'.
    var stripSpeech: String? { caption?.label }
    /// The ⓘ that opens the whole caption, which the strip offers at the accessibility sizes.
    private(set) var wholeCaptionButton: CGRect?
    /// The tab shell's banner's frame.
    private(set) var banner: CGRect?
    /// What VoiceOver reads of the tab shell's banner (L152).
    private(set) var bannerLabel: String?
    /// The top of the highest fixture row in the tree.
    private(set) var firstRowTop: CGFloat?
    /// The frame of the line that says what the percentage means, the list's first row (row L172).
    private(set) var scoreNote: CGRect?

    /// The strip's row, at the accessibility sizes.
    private var row: CGRect?
    /// The first element whose label begins as the strip does, and that label.
    private var caption: (frame: CGRect, label: String)?
    private let stripOpening: String
    private let barIdentifiers: Set<String>

    init(_ root: XCUIElementSnapshot, stripOpening: String, barIdentifiers: [String]) {
        self.stripOpening = stripOpening
        self.barIdentifiers = Set(barIdentifiers)
        window = root.children.first { $0.elementType == .window }?.frame ?? root.frame
        visit(root)
    }

    /// Takes each element the first time the walk meets it, in the tree's order, as a query's `firstMatch` does.
    private mutating func visit(_ node: XCUIElementSnapshot) {
        let frame = node.frame
        if field == nil, node.elementType == .searchField { field = frame }
        if picker == nil, node.elementType == .segmentedControl,
           node.children.contains(where: { $0.identifier == "Keywords" || $0.label == "Keywords" }) {
            picker = frame
        }
        if barIdentifiers.contains(node.identifier), bar[node.identifier] == nil { bar[node.identifier] = frame }
        if row == nil, node.identifier == "search.meaning.strip" { row = frame }
        if caption == nil, node.label.hasPrefix(stripOpening) { caption = (frame, node.label) }
        if wholeCaptionButton == nil, node.identifier == "search.meaning.strip.more" { wholeCaptionButton = frame }
        if banner == nil, node.identifier == "tabShell.syncBanner" { banner = frame; bannerLabel = node.label }
        if scoreNote == nil, node.identifier == "search.meaning.scoreNote" { scoreNote = frame }
        if node.elementType == .button, node.label.hasPrefix(LayerScreen.titlePrefix) {
            firstRowTop = min(firstRowTop ?? frame.minY, frame.minY)
        }
        for child in node.children { visit(child) }
    }
}
