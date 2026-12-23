// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import XCTest
import notify

/// #1301 — a **nested** Browse section loads its documents without leaving the tab.
///
/// ## The defect
/// Reported against `frus1945Malta` ▸ *III. The Yalta Conference* ▸ *8. Minutes and related
/// documents* ▸ *11. Post-conference documents*: the document list showed "Loading documents…"
/// with a spinner indefinitely, and switching tabs and returning made it appear.
///
/// The mechanism is view reuse, and it is only reachable on iPad. At 820 pt or more of Browse
/// content width `BrowserView.twoPaneLayout` runs, and its `detailPane` **renders** the deepest
/// path element in place — "The detail pane RENDERS the path; it does not push it. No second
/// navigation container" (`BrowserView.swift`). The router it calls, `levelView`, is a
/// `Group { switch level }` chosen deliberately so SwiftUI can see the concrete view type and
/// preserve `@State` identity. So a `.compilation → .compilation` step takes the **same** switch
/// branch at the same structural position: SwiftUI updates the existing `CompilationView` with
/// the new `section` instead of creating one. `CompilationView`'s only unconditional load trigger
/// was a **bare** `.task`, which is scoped to appear/disappear and does not re-run on an update,
/// so the new section's cache entry was never written — and the spinner branch tested
/// `compilationDocuments[cacheKey] == nil`, the *absence of a result*, not a loading fact. There
/// was no error row, no retry and no `.refreshable`, so a missing entry had no terminal state at
/// all. Switching tabs away and back re-runs the bare `.task`, which is the reported workaround.
///
/// iPhone is immune for a structural reason, not an accidental one: `stackLayout` pushes each
/// level through `.navigationDestination`, which builds a new view per push, so the bare `.task`
/// ran every time. ``testNestedSectionsLoadOnPushPath`` is that control.
///
/// ## What this suite asserts, and why each assertion is load-bearing
/// The fixture (`UITestVolumeSeeder`) mirrors Malta's measured shape — compilation → chapter →
/// subchapter, where the middle rung holds **no documents of its own**:
///
///  1. **The first compilation level still loads.** `.volume → .compilation` crosses switch
///     branches and has always worked. It is the control that isolates the *nesting* step from
///     the fixture, the seeding, and the indexing — all three of which would fail this first.
///  2. **The chapter's load reaches a terminal state, and says nothing under its sections.** With
///     the chapter on screen, the spinner goes and neither the failure row, an index banner nor the
///     indexing progress takes its place, which leaves the document list, empty — what separates
///     "loaded and empty" from "never loaded". At `75e0fff2` this is where the run fails: the
///     chapter sits on the spinner forever. Until #1690 the proof was "No documents in this
///     section.", which a completed load drew under the chapter's Sections list; a section that
///     lists sections no longer draws it, and the step asserts that too.
///  3. **The subchapter's own document rows appear.** A second reuse step, one level deeper,
///     proving the fix is not a one-off for the first nested level.
///  4. **A section whose `<head>` repeats its parent's shows its OWN row** (round 2). The fixture's
///     deepest rung is a twin of the section it sits in, which is the one shape that distinguishes
///     a load keyed on the section's cache key from one keyed on `section.title` — a mutation that
///     passed every assertion above. 0 of 744 local TEI volumes publish that shape, so this pins
///     the contract rather than reproducing a defect.
///
/// Nothing here switches tabs between the taps and the assertions. That is the whole point: the
/// tab round-trip is the *workaround*, and a test that used it would pass on the broken build.
///
/// ## The other reused level (round 3)
/// ``testASecondVolumeFromRootSearchLoadsItsOwnStructure`` is the same mechanism one level up, and
/// it is iPad-only for the same reason. `CorpusView`'s root search calls `select(_:)`, which
/// **assigns** the path, so on regular-width iPad — where that search sits in the list pane beside
/// the detail — choosing a second volume updates the `VolumeView` already on screen. It is the only
/// keyed level besides the compilation whose self-to-self step a reader can take today.
///
/// ## The states no ordinary run can reach (round 2, and one more in round 4)
/// Five further tests run on **either** idiom, because none of them is about two-pane reuse.
/// Each asks `UITestBrowseSeams` for a state the app cannot otherwise be put in, and each covers a
/// piece of #1301 that a mutation sweep found undefended:
///  - ``testFailedSectionShowsAReadableErrorRowAndRetryLoadsIt`` — nothing in the app can be made
///    to fail a document load, so the error row, its sentence and its **Retry** had never been
///    rendered by any test. A one-shot injected throw covers the row, the readability of its
///    message, and that Retry asks for *this* section.
///  - ``testIndexingFromTheCompilationFillsItsDocumentList`` — the `.onChange(of: vm.isIndexing)`
///    kick. Three suites carry an "Index Now" step that has never once been taken, because boot
///    indexes every downloaded volume it finds; the cold seam makes that state explicit and the
///    walk REQUIRES the button rather than tolerating its absence.
///  - ``testALoadInFlightShowsTheSpinnerAndNotAnEmptyList`` — a load held open, because a real one
///    finishes in milliseconds and the row it draws meanwhile had never been asserted at all.
///  - ``testAPipelineArrivingLateFillsTheOpenCompilation`` — R-9's back-fill kick, driven by
///    holding the pipeline back past the compilation's first render.
///  - ``testAnIndexStartedElsewhereFillsTheOpenCompilation`` (round 4) — the
///    `.onChange(of: appState.currentIndexingProgress)` kick, driven by finishing the cold
///    fixture's download while its compilation is open. Rounds 2 and 3 called this kick unreachable;
///    it is the only loader on the ordinary download → open → browse path.
///
/// ## The level beneath, after Back (#1363)
/// The same in-place render has a second cost: the pane holds only the path's last level, so a
/// level pushed above another takes the lower one out of the hierarchy, and Back builds it anew.
/// ``testLevelStateSurvivesBackInTwoPane`` walks the root's own search (left for a document, which
/// takes the list pane down in portrait), Archives, a collection, All Volumes and Editors — each
/// narrowed, left for a level above it, and returned to with Back — and asserts what the reader set
/// is still there: the root's and each level's search, Archives' lens and a closed era, and the
/// collection's expanded volume list. Archives also switches lens and back, which must EMPTY its
/// collection search, and takes a round trip through the Search tab. **Only an iPad at two-pane
/// width can fail it** — all but that lens switch, whose rule is the same in both layouts — and it
/// holds the device in portrait, where every iPad that shows two panes drops the list pane for a
/// document. ``testLevelStateSurvivesBackOnPushPath`` takes the same walk on a phone,
/// where the stack keeps each level alive, as the control — which the lens switch alone can fail,
/// its rule being the same in both layouts. The other re-mount is the gate itself:
/// ``testLevelStateSurvivesTheTwoPaneGate`` carries the root's search and then a narrowed Archives
/// from the stack into the two-pane and back, and **needs an iPad mini** — the one iPad whose
/// portrait is below the gate; it skips on the others, naming the width.
///
/// ## Measured
/// A/B on one pinned device, `-only-testing` held identical on both sides, iPad Pro 13-inch (M5),
/// iOS 26.3:
///  - **RED at `75e0fff28c131de69bde38e726872a91a18002c3`**: `testNestedSectionsLoadInTwoPane`
///    fails at assertion 2 — the chapter never leaves "Loading documents…" (60 s), while
///    assertion 1 passed in the same run.
///  - **GREEN with the fix** (`.task(id: cacheKey)` plus the per-section load state).
/// `testNestedSectionsLoadOnPushPath` passes on iPhone 17 (iOS 26.5) **before and after**, which
/// is the non-regression half.
///
/// Version history:
///   1.0 — #1301: initial implementation
///   1.1 — #1301 round 2: assertion 4 steps into a section whose head repeats its parent's, and
///          four new tests drive the failure row, the in-flight spinner and two of the three
///          indexing kicks through `UITestBrowseSeams` — the in-flight one being what catches the
///          composite mutant that drew the pre-load state as the row list, which PASSED assertion
///          2 on a build carrying #1301 in full. (Assertion 1 also gained an empty-label check;
///          round 3 corrected what that check is credited with — see the comment beside it.) The
///          launch moves out of `setUp`, because those four need different app states to exist
///   1.2 — #1301 round 3: ``testASecondVolumeFromRootSearchLoadsItsOwnStructure`` walks the other
///          reachable self-to-self step — `.volume → .volume`, taken from the corpus root's search
///          on regular-width iPad — so `VolumeView`'s key is pinned by a walk rather than by an
///          assertion about the key function nothing was checked to call
///   1.3 — #1301 round 4: ``testAnIndexStartedElsewhereFillsTheOpenCompilation`` drives the third
///          kick — the one every index not started from the compilation depends on, the automatic
///          index after a download included — and ``navigateToSeededCompilation(requireIndexNow:tapIndexNow:)``
///          can require "Index Now" without tapping it. The launch helper's count of tests needing
///          a seam, stale since round 2 ("three of the five"), now says five of eight
///   1.4 — #1363: the level-state walk, ``testLevelStateSurvivesBackInTwoPane`` and its phone
///          control ``testLevelStateSurvivesBackOnPushPath``, and the gate crossing,
///          ``testLevelStateSurvivesTheTwoPaneGate`` (iPad mini)
///   1.5 — #1363 review round 1: the walk adds the root's search (left for a document), a closed
///          era, a lens switch that must empty the collection search, and a collection's expanded
///          volume list left for its sixth volume; the collection is Bator Papers, which has six.
///          The gate test carries the root's search too, and both iPad tests put the device back in
///          the orientation they found it in. A wrong reason for reading the volume's bar rather
///          than its "Download Required" row is corrected: that simulator had the volume. A row
///          tapped at the foot of a phone's list is first lifted clear of the tab bar
///          (`scrollIntoOpenView`), and a level that comes back with no search field fails an
///          assertion instead of a tap on a button that is not there
///   1.6 — 2026-10-11: the late pipeline and the finished download are released by a signal each
///          test sends (``send(_:)``) once it has seen the state it needs, where each fired a fixed
///          time after launch. The walk to the compilation took 46 to 50 seconds (iPhone 17,
///          iOS 27.0) against delays of 25 and 30, and both tests failed on their own check of
///          the premise, on `v2`. The walk also opens the fixture's own subseries by name
///          (``seededSubseriesLabel``), since a simulator that holds other volumes lists more
///          than one, and a typed search is waited for in its field where it was read at
///          once
///   1.7 — #1690: a section that lists sections no longer says "No documents in this section."
///          under them, so assertion 2's proof that the chapter's load finished is the spinner's
///          going, with the chapter on screen and no failure row, index banner or indexing progress
///          in its place, and
///          the step asserts the sentence is not drawn. Assertion 1's check for the sentence goes,
///          since the compilation lists the chapter and so cannot draw it. The in-flight test, which
///          the proof now rests on, checks that the subchapter's rows are not up while its load is
///          held, where it checked for the sentence, which the subchapter (it lists the twin) cannot
///          draw now
///   1.8 — R5 (1.0 (1823)): ``testASecondVolumeFromRootSearchLoadsItsOwnStructure`` scrolls the
///          first volume's page to its Download Required placeholder, which the page's Editors'
///          Annotations (#1860), tags and top subjects (#1905) put below the fold on a 13-inch iPad
///   1.9 — 2026-12-22 (L173, answer 799): a compilation open before there is an index says "Preparing
///          your index…", where it said "Search Index Unavailable" of that and of an index that would
///          not open
///   1.10 — row L175: a volume's Persons and Sources before it is indexed, two tests; the walk to the volume's page is a step of its own
//
// Note: the XCUI APIs are main-actor isolated, so the class is `@MainActor` and overrides the ASYNC
// `setUp`/`tearDown` (see the note at the head of `UIObstructionTests`).
@MainActor
final class BrowseNestedSectionTests: XCTestCase {

    /// The manifest volume the fixture is written for — the same one `CompilationDocumentsTests`
    /// and `TwoPaneDocumentTests` seed, so one `UITestVolumeSeeder` fixture serves all three.
    private static let seededVolumeId = "frus1961-63v06"

    /// The compilation `<head>` in the seeded fixture. Must match `UITestVolumeSeeder`.
    private static let compilationTitle = "UI Test Compilation"

    /// The first document `<head>` directly inside the compilation. Must match
    /// `UITestVolumeSeeder`.
    private static let firstDocumentTitle = "UI Test Document One"

    /// The nested chapter's `<head>` — the middle rung, which holds no documents of its own.
    /// Must match `UITestVolumeSeeder.chapterTitle`.
    private static let chapterTitle = "UI Test Chapter"

    /// The nested subchapter's `<head>` — the leaf that holds the nested documents. Must match
    /// `UITestVolumeSeeder.subchapterTitle`.
    private static let subchapterTitle = "UI Test Subchapter"

    /// The first nested document's `<head>`. Must match
    /// `UITestVolumeSeeder.nestedDocumentTitles`.
    ///
    /// Deliberately not a superstring of ``firstDocumentTitle``: every row query here is
    /// `CONTAINS[c]`, so "Nested UI Test Document One" would have matched both.
    private static let firstNestedDocumentTitle = "UI Test Nested Document One"

    /// The `<head>` of the document inside the fixture's twin section — the third rung, whose own
    /// `<head>` repeats its parent's. Must match `UITestVolumeSeeder.twinDocumentTitle`.
    private static let twinDocumentTitle = "UI Test Twin Document"

    /// The `sectionId` of the subchapter, named here because the failure seam takes a section id
    /// rather than a title. Must match the `xml:id` in `UITestVolumeSeeder.fixtureXML(volumeId:)`.
    private static let subchapterSectionId = "uitestsubchapter"

    /// A second manifest volume, deliberately **not** downloaded, for the `.volume → .volume` walk
    /// (#1301 round 3).
    ///
    /// It is the volume #1301 was reported against, which is incidental here — what matters is
    /// that it is in the bundled manifest (so the root search finds it), that nothing has seeded
    /// it (so `VolumeView` draws "Download Required" and `loadVolumeStructure` no-ops, leaving
    /// `volumeStructures` with no entry for it), and that both its id and a fragment of its title
    /// match exactly one of the 553 catalogue entries — measured against `manifest.json`.
    private static let undownloadedVolumeId = "frus1945Malta"

    /// The label `VolumeView` shows for a volume that is not on disk.
    private static let downloadRequiredLabel = "Download Required"

    /// `CompilationView`'s spinner label — asserted **absent**, never waited on. A spinner that
    /// is merely slow and a spinner that is permanent look identical to a `waitForExistence`.
    private static let loadingLabel = "Loading documents…"

    /// The failure row's headline, and a distinctive fragment of the sentence under it.
    private static let failureHeadline = "Could not load this section’s documents."
    private static let failureDetailFragment = "could not read this section"

    /// The banner a compilation shows while its volume is not indexed, and the one it shows until the
    /// app has its index.
    private static let indexRequiredLabel = "Not Indexed Yet"
    private static let preparingIndexLabel = "Preparing your index…"

    /// The title of the live progress a compilation shows while its volume is indexed from it.
    private static let indexingLabel = "Indexing Volume"

    /// `CompilationView`'s empty-list label. Reachable only through a completed load, and since
    /// #1690 only for a section that lists no sections, so the walk asserts it ABSENT under the
    /// chapter's Sections list.
    private static let emptyLabel = "No documents in this section."

    var app: XCUIApplication!

    /// Resolves tab destinations across every representation, including the floating iPad bar when
    /// it has paged a tab off screen. Shared with every other suite.
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_VOLUME"] = Self.seededVolumeId
        app.launchArguments = UITestLaunch.arguments() + [
            // Collapses Browse to the seeded volume alone, so the walk below needs no title
            // matching against real corpus data.
            "-frus.filterDownloadedOnly", "YES",
        ]
    }

    /// What this suite can tell the running app: `UITestBrowseSeams.Signal`'s raw values, repeated
    /// here because a UI suite cannot reference the app's constants.
    /// `BrowseSeamSignalTests.theUISuiteSendsTheSignalsTheAppListensFor` holds the two lists equal.
    private enum SeamSignal: String {
        /// Release the pipeline `FRUS_UI_TEST_HOLD_PIPELINE` is holding back.
        case attachPipeline = "bottsywattsy.FRUS-Explorer.uitest.attach-pipeline"
        /// Finish the seeded volume's download (`FRUS_UI_TEST_FINISH_SEEDED_DOWNLOAD_ON_SIGNAL`).
        case finishSeededDownload = "bottsywattsy.FRUS-Explorer.uitest.finish-seeded-download"
    }

    /// Sends `signal` to the app, as a Darwin notification: the app registered for it at boot, long
    /// before a test can have walked anywhere, so none is sent to an app that is not yet listening.
    ///
    /// A test sends its signal AFTER it has asserted the state the seam exists to hold. That
    /// order is what makes the held state certain where a delay from launch only made it likely.
    private func send(_ signal: SeamSignal) {
        XCTAssertTrue(notify_post(signal.rawValue) == NOTIFY_STATUS_OK,
                      "The system refused to post \(signal.rawValue), so the app will never release "
                          + "what it is holding and the rows below cannot arrive.")
    }

    /// Launches, with any seam this test needs added to the common environment.
    ///
    /// The launch is per TEST rather than in `setUp` because five of the eleven tests below need a
    /// different app state to exist at all — a document load that throws or is held open, a volume
    /// nothing has indexed, a pipeline that arrives late, a download that finishes while a
    /// compilation is open — and each is requested by its own launch key. See `UITestBrowseSeams`.
    /// The three #1363 walks pass one more key, `FRUS_UI_TEST_DISABLE_ANIMATIONS`, because every
    /// assertion they make reads a screen at rest.
    ///
    /// - Parameter seams: Extra launch-environment entries.
    private func launch(seams: [String: String] = [:]) {
        for (key, value) in seams { app.launchEnvironment[key] = value }
        app.launch()
    }

    override func tearDown() async throws {
        app = nil
    }

    // MARK: - Element queries

    /// The head of the seeded volume's own subseries row (`frus1961-63v06`).
    ///
    /// The fixture's subseries by name, and not the first row that says "Subseries": the launch
    /// shows downloaded volumes only, and the UI-test app shares the simulator's volumes with
    /// every other run on it. On 2026-10-11 an iPad Pro 13-inch (iOS 27.0) that held two real
    /// 1964–68 volumes gave "Subseries 1964-68, 35 volumes" as the first match, and the walk
    /// failed one step later on "The seeded volume's row did not appear in the subseries list".
    private static let seededSubseriesLabel = "Subseries 1961-63"

    private var subseriesRow: XCUIElement {
        // Built fresh on each access: NSPredicate is not Sendable and the XCUI APIs are
        // main-actor-isolated, so a hoisted predicate would be sent twice out of this
        // nonisolated context — a hard error under Swift 6.
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", Self.seededSubseriesLabel)).firstMatch
    }

    private var volumeRow: XCUIElement {
        app.buttons.matching(
            NSPredicate(format: "label CONTAINS[c] 'Kennedy-Khrushchev'")).firstMatch
    }

    private func row(containing text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", text)).firstMatch
    }

    /// Swipes up until `element` is present and hittable. SwiftUI `List` is lazy, so a row below
    /// the fold is absent from the accessibility tree, not merely invisible.
    private func scrollDownUntil(_ element: XCUIElement, attempts: Int) {
        for _ in 0..<attempts {
            if element.exists && element.isHittable { return }
            app.swipeUp(velocity: .slow)
            Thread.sleep(forTimeInterval: 0.4)
        }
    }

    // MARK: - The shared walk

    /// Browse → subseries → volume → compilation, indexing on the way if this is a cold run.
    ///
    /// Fails with a distinct message at each step: the causes are different and reporting them
    /// as one is how `UIObstructionTests` lost three investigations.
    ///
    /// - Parameters:
    ///   - requireIndexNow: When `true`, the volume MUST arrive unindexed and the "Index Now" button
    ///     must be there and enabled — the cold-seam tests assert the post-indexing path and would
    ///     pass vacuously on a volume that was already indexed. `false` tolerates the button's
    ///     absence, which is what every other run finds.
    ///   - tapIndexNow: With `requireIndexNow`, whether to tap the button once it is found. `false`
    ///     leaves the volume to be indexed from somewhere else, which is the scenario the progress
    ///     kick exists for (round 4).
    private func navigateToSeededCompilation(requireIndexNow: Bool = false,
                                             tapIndexNow: Bool = true) {
        navigateToSeededVolume()

        let compilationRow = row(containing: Self.compilationTitle)
        scrollDownUntil(compilationRow, attempts: 8)
        XCTAssertTrue(compilationRow.waitForExistence(timeout: 15),
                      "The seeded volume's compilation row did not appear — `loadVolumeStructure` "
                          + "parses the XML directly, so this step does not depend on indexing.")
        compilationRow.tap()
        Thread.sleep(forTimeInterval: 0.8)

        // Cold run: the seeded volume is on disk but not yet indexed.
        let indexNow = app.buttons["Index Now"]
        if requireIndexNow {
            requireColdVolume(indexNow)
            if tapIndexNow { indexNow.tap() }
        } else if indexNow.waitForExistence(timeout: 5), indexNow.isEnabled {
            indexNow.tap()
        }
    }

    /// Requires the open page to offer `indexNow`, which it does only over a volume that isn't indexed.
    private func requireColdVolume(_ indexNow: XCUIElement) {
        XCTAssertTrue(indexNow.waitForExistence(timeout: 20),
                      "This test asked for a COLD volume (FRUS_UI_TEST_COLD_SEEDED_VOLUME) and "
                          + "the page is not offering 'Index Now' — so the volume is "
                          + "indexed, the seam did not take, and everything below would pass "
                          + "without exercising the post-indexing path at all.")
        XCTAssertTrue(indexNow.isEnabled,
                      "'Index Now' is disabled, which means the view model has no indexing "
                          + "pipeline — a different state from an unindexed volume.")
    }

    /// Walks Browse → subseries → the seeded volume's own page.
    private func navigateToSeededVolume() {
        guard let destination = TabDestination(rawValue: "Browse") else {
            XCTFail("'Browse' is not one of MainTabView's five tabs")
            return
        }
        _ = navigator.select(destination).tapped

        // #1051 B-1 (root 2a): the subseries list moved one tap deep behind the root's tile.
        let subseriesTile = app.buttons["browse.root.subseriesTile"].firstMatch
        XCTAssertTrue(subseriesTile.waitForExistence(timeout: 15),
                      "The Browse root's Subseries tile did not appear — this suite cannot reach "
                          + "a compilation at all.")
        subseriesTile.tap()
        Thread.sleep(forTimeInterval: 0.8)

        XCTAssertTrue(subseriesRow.waitForExistence(timeout: 15),
                      "No subseries row with filterDownloadedOnly=YES — the fixture volume was "
                          + "probably not seeded (look for a [UITestVolumeSeeder] line in the "
                          + "app log).")
        subseriesRow.tap()
        Thread.sleep(forTimeInterval: 0.8)

        XCTAssertTrue(volumeRow.waitForExistence(timeout: 10),
                      "The seeded volume's row did not appear in the subseries list")
        volumeRow.tap()
        Thread.sleep(forTimeInterval: 0.8)
    }

    /// The three assertions, shared by both idioms so the iPhone control exercises exactly the
    /// same oracle as the iPad reproduction — only the layout underneath differs.
    private func assertNestedSectionsLoad(idiom: String) {
        // ── 1. The control: the FIRST compilation level ────────────────────────────────────
        // `.volume → .compilation` crosses `levelView`'s switch branches, so this has always
        // built a fresh view and always loaded. If it fails, the fixture, the seeding or the
        // indexing is at fault and nothing below says anything about #1301.
        XCTAssertTrue(
            row(containing: Self.firstDocumentTitle).waitForExistence(timeout: 60),
            "[\(idiom)] No document rows at the FIRST compilation level. This step is the "
                + "control — it crosses a switch branch and builds a new view — so a failure here "
                + "is the fixture, the seeding or the indexing, not #1301."
        )
        // Rounds 2 and 3 checked here that "No documents in this section." was not beside these
        // rows. Since #1690 a section that lists sections never draws that sentence, and this one
        // lists the chapter, so the check could no longer fail and is gone. It was never the guard
        // on a load drawn before it finishes, as round 3 recorded: that guard is
        // `testALoadInFlightShowsTheSpinnerAndNotAnEmptyList`, which holds a load open for eight
        // seconds so its row can be seen, with the unit test `eachPresentationDrawsItsOwnRow`,
        // which pins the mapping one case at a time.

        // ── 2. The reuse step: compilation → compilation ───────────────────────────────────
        let chapterRow = row(containing: Self.chapterTitle)
        scrollDownUntil(chapterRow, attempts: 8)
        XCTAssertTrue(chapterRow.waitForExistence(timeout: 15),
                      "[\(idiom)] The nested chapter row is absent from the compilation's "
                          + "Sections list — the fixture's branch was not parsed.")
        chapterRow.tap()

        // THE PROOF THAT THE CHAPTER'S LOAD FINISHED (#1690). The chapter holds no documents of its
        // own, only the subchapter, and a completed load of it draws nothing under its Sections
        // list: until #1690 it drew "No documents in this section." there, under the section the
        // list had just named, and that sentence was this step's oracle. The proof now has three
        // parts, in this order, and it is an elimination over `CompilationRowKind`, whose
        // read-directly, persons and sources rows the chapter's kind rules out (it holds a section):
        //  - the subchapter's row is up, which only the CHAPTER's Sections list holds, so the level
        //    on screen is the chapter's and its document list was drawn in the same pass;
        //  - the spinner goes, which it does only when the load reaches a terminal state: it is
        //    drawn for a load awaited or in flight (`testALoadInFlightShowsTheSpinnerAndNotAnEmptyList`
        //    holds one open to see it), and #1301's unkeyed task left it on screen for good;
        //  - and neither the failure row, an index banner nor the indexing progress is drawn in its
        //    place, which leaves the document rows, an empty list.
        XCTAssertTrue(
            row(containing: Self.subchapterTitle).waitForExistence(timeout: 30),
            "[\(idiom)] The chapter did not come up: its Sections list, which names the subchapter, "
                + "is not on screen."
        )
        XCTAssertTrue(
            app.staticTexts[Self.loadingLabel].waitForNonExistence(timeout: 60),
            "[\(idiom)] #1301: the nested chapter never reached a terminal state — "
                + "'\(Self.loadingLabel)' is still on screen after 60 s. On iPad the detail pane "
                + "renders the deepest level in place, so this `.compilation → .compilation` step "
                + "REUSES the CompilationView instance and a bare `.task` — one with no `id:` — "
                + "never re-runs for the new section."
        )
        XCTAssertFalse(app.staticTexts[Self.failureHeadline].exists,
                       "[\(idiom)] The chapter's load failed, with no seam asking it to.")
        XCTAssertFalse(
            app.staticTexts[Self.indexRequiredLabel].exists
                || app.staticTexts[Self.preparingIndexLabel].exists,
            "[\(idiom)] The chapter shows an index banner where the first level loaded its rows."
        )
        XCTAssertFalse(app.staticTexts[Self.indexingLabel].exists,
                       "[\(idiom)] The chapter shows the indexing progress where its rows belong.")
        // #1690: and nothing under the list of sections says the section is empty.
        XCTAssertFalse(
            app.staticTexts[Self.emptyLabel].exists,
            "[\(idiom)] #1690: '\(Self.emptyLabel)' is drawn under the chapter's Sections list. "
                + "The chapter's documents are all in the subchapter that list names."
        )

        // ── 3. One level deeper: a second reuse step ───────────────────────────────────────
        let subchapterRow = row(containing: Self.subchapterTitle)
        scrollDownUntil(subchapterRow, attempts: 8)
        XCTAssertTrue(subchapterRow.waitForExistence(timeout: 15),
                      "[\(idiom)] The nested subchapter row is absent from the chapter's "
                          + "Sections list")
        subchapterRow.tap()

        XCTAssertTrue(
            row(containing: Self.firstNestedDocumentTitle).waitForExistence(timeout: 60),
            "[\(idiom)] #1301: the nested subchapter never rendered its document rows — the "
                + "second `.compilation → .compilation` step. The subchapter holds two documents "
                + "in the fixture. Spinner still on screen: "
                + "\(app.staticTexts[Self.loadingLabel].exists)."
        )
        XCTAssertFalse(
            app.staticTexts[Self.loadingLabel].exists,
            "[\(idiom)] The subchapter's rows rendered but the spinner is still beside them."
        )

        // ── 4. A third reuse step, into a section with ITS PARENT'S TITLE ──────────────────
        // The fixture's deepest rung is a subchapter whose <head> is byte-identical to the
        // subchapter it sits inside. That is the one shape that tells a load keyed on the
        // section's cache key from one keyed on `section.title`: the title does not change across
        // this step, so a title key leaves the task un-re-run and this section shows the previous
        // one's state. Measured over the local corpus, 0 of 744 volumes publish that shape today —
        // so this pins the contract rather than reproducing a defect, and it is the only assertion
        // in either target that can.
        let twinRow = row(containing: Self.subchapterTitle)
        scrollDownUntil(twinRow, attempts: 8)
        XCTAssertTrue(twinRow.waitForExistence(timeout: 15),
                      "[\(idiom)] The twin section's row is absent from the subchapter's Sections "
                          + "list — the fixture's third rung was not parsed.")
        twinRow.tap()

        XCTAssertTrue(
            row(containing: Self.twinDocumentTitle).waitForExistence(timeout: 60),
            "[\(idiom)] #1301: the twin section never rendered its own document row. Its title is "
                + "identical to its parent's, so a load task keyed on the TITLE rather than on the "
                + "section's cache key does not re-run here and this section goes on showing the "
                + "previous one's rows. Spinner still on screen: "
                + "\(app.staticTexts[Self.loadingLabel].exists); the parent's rows still on "
                + "screen: \(row(containing: Self.firstNestedDocumentTitle).exists)."
        )
    }

    // MARK: - iPad: the reproduction

    /// The two-pane reproduction. **Red at `75e0fff2`, green with the fix.**
    func testNestedSectionsLoadInTwoPane() throws {
        #if canImport(UIKit)
        try XCTSkipUnless(
            UIDevice.current.userInterfaceIdiom == .pad,
            "iPad-only: the in-place detail render needs a pad idiom and 820pt of content width"
        )
        #else
        throw XCTSkip("UIKit-only test")
        #endif

        launch()

        guard let destination = TabDestination(rawValue: "Browse") else {
            XCTFail("'Browse' is not one of MainTabView's five tabs")
            return
        }
        _ = navigator.select(destination).tapped

        let window = app.windows.firstMatch.frame
        print("[#1301] window=\(window)")

        // The two-pane placeholder is the layout probe, borrowed from `TwoPaneDocumentTests`.
        // Skipping on its absence rather than asserting a width lets this run on ANY iPad and
        // report honestly which side of the 820 pt gate that device falls on — a narrow Split
        // View or Slide Over falls through to `stackLayout`, where the defect does not arise.
        try XCTSkipUnless(
            app.staticTexts["Choose a Subseries"].waitForExistence(timeout: 10),
            "Browse is a single column at \(window.width)pt — this device is below the two-pane "
                + "gate, so the in-place detail render does not run here"
        )

        navigateToSeededCompilation()
        assertNestedSectionsLoad(idiom: "iPad two-pane")
    }

    // MARK: - iPad: the OTHER level that is reused in place

    /// A second volume chosen from the corpus root's search loads **its own** structure.
    ///
    /// ## Why this walk exists, and why it is the one that had to be a walk
    /// `VolumeView`'s structure task is keyed on `BrowseLoadKey.volume(_:)`, and until round 3 that
    /// key had no gate but an assertion that the *function* varies with its argument — which goes
    /// on passing while nothing calls it. Round 1 recorded `.volume → .volume` as unreachable and
    /// round 2 corrected that: `CorpusView`'s root search calls `BrowserViewModel.select(_:)`,
    /// which **assigns** `navigationPath` rather than appending to it, and on regular-width iPad
    /// that list pane stands beside a detail pane which may already be showing a volume. So this is
    /// the one keyed level besides the compilation whose self-to-self step a reader can take today,
    /// and a behavioural test is the only thing that can see the key being used.
    ///
    /// ## The oracle, and why the fixture's constant section titles do not spoil it
    /// The first volume is **not downloaded**, so `loadVolumeStructure` returns at its
    /// `isVolumeDownloaded` guard and `vm.volumeStructures` gains no entry for it: there is no
    /// stale structure on screen to be mistaken for the second volume's. The second volume is the
    /// seeded fixture, and `volumeStructureSection` reads `vm.volumeStructures[volume.volumeId]` —
    /// keyed by the CURRENT volume — so with a bare `.task` the step leaves that dictionary
    /// untouched and the pane holds "Loading structure…" for the life of the process. That is
    /// #1301's screen, one level up from where it was reported.
    func testASecondVolumeFromRootSearchLoadsItsOwnStructure() throws {
        #if canImport(UIKit)
        try XCTSkipUnless(
            UIDevice.current.userInterfaceIdiom == .pad,
            "iPad-only: on iPhone `select(_:)` assigns a path that `stackLayout` PUSHES, which "
                + "builds a fresh VolumeView, and the root search is no longer on screen to make "
                + "a second choice from"
        )
        #else
        throw XCTSkip("UIKit-only test")
        #endif

        launch()

        guard let destination = TabDestination(rawValue: "Browse") else {
            XCTFail("'Browse' is not one of MainTabView's five tabs")
            return
        }
        _ = navigator.select(destination).tapped

        // The same layout probe the reproduction uses: below the two-pane gate the list pane is
        // not on screen beside the detail, so the step this test is about cannot be taken.
        try XCTSkipUnless(
            app.staticTexts["Choose a Subseries"].waitForExistence(timeout: 10),
            "Browse is a single column at \(app.windows.firstMatch.frame.width)pt — below the "
                + "two-pane gate the root search is replaced by the pushed level"
        )

        let field = app.textFields["browse.root.searchField"]
        XCTAssertTrue(field.waitForExistence(timeout: 15),
                      "The Browse root's volume search field (browse.root.searchField) is absent, "
                          + "so this walk cannot reach a volume at all.")

        // ── 1. A volume that is NOT downloaded ─────────────────────────────────────────────
        field.tap()
        field.typeText(Self.undownloadedVolumeId)

        let undownloadedRow = row(containing: "Malta")
        XCTAssertTrue(undownloadedRow.waitForExistence(timeout: 15),
                      "No search result for '\(Self.undownloadedVolumeId)'. The field reads "
                          + "'\(field.value as? String ?? "")' — the root search matches on title "
                          + "or volume id, and exactly one of the 553 manifest entries matches "
                          + "this one.")
        undownloadedRow.tap()

        // The volume's page opens on its Editors' Annotations (#1860), its tags and its top subjects
        // (#1905), which on a 13-inch iPad fill the pane, so the placeholder below them is not in
        // the tree until it is scrolled to: the failure's tree ended in the subjects (R5, 2026-11-18).
        let placeholder = app.staticTexts[Self.downloadRequiredLabel]
        scrollDownUntil(placeholder, attempts: 8)
        XCTAssertTrue(
            placeholder.waitForExistence(timeout: 20),
            "The first volume did not open on its 'Download Required' placeholder, so this run is "
                + "not standing on a `.volume` level and the step below would prove nothing."
        )

        // ── 2. …and a second one, chosen WITHOUT leaving that level ────────────────────────
        // `select(_:)` assigns the path, so the detail pane takes the same `levelView` switch
        // branch at the same structural position: SwiftUI UPDATES the VolumeView it already has.
        let clear = app.buttons["Clear volume search"]
        XCTAssertTrue(clear.waitForExistence(timeout: 10),
                      "The root search field's clear control is absent, so the second query "
                          + "cannot be typed.")
        clear.tap()
        field.tap()
        field.typeText(Self.seededVolumeId)

        XCTAssertTrue(volumeRow.waitForExistence(timeout: 15),
                      "No search result for the seeded volume '\(Self.seededVolumeId)'. The field "
                          + "reads '\(field.value as? String ?? "")'.")
        volumeRow.tap()

        let compilationRow = row(containing: Self.compilationTitle)
        scrollDownUntil(compilationRow, attempts: 8)
        XCTAssertTrue(
            compilationRow.waitForExistence(timeout: 60),
            "#1301: the SECOND volume never rendered its own structure. Its section list comes "
                + "from `vm.volumeStructures[volume.volumeId]`, which only "
                + "`loadVolumeStructure(for:)` writes, and the only thing that calls it on this "
                + "path is `VolumeView`'s structure task. A bare `.task` — one with no `id:` — "
                + "does not re-run when the detail pane updates this view with a new volume, so "
                + "the dictionary keeps no entry for this one and the pane holds 'Loading "
                + "structure…' for ever. 'Download Required' still on screen: "
                + "\(app.staticTexts[Self.downloadRequiredLabel].exists) (which would mean the "
                + "second choice never landed at all)."
        )
    }

    // MARK: - The terminal state, on either idiom

    /// A load that fails draws the error row, its sentence reads as English, and **Retry** asks
    /// for *this* section.
    ///
    /// Runs on any device: the failure row is not a two-pane phenomenon. Nothing in the app can be
    /// made to fail a document load, which is why no suite has ever rendered this row and why a
    /// mutation that replaced it with the permanent spinner — #1301's own screen — passed every
    /// test the branch shipped. `FRUS_UI_TEST_FAIL_DOCUMENT_LOAD` throws ONCE, where the real
    /// query throws; the retry then runs against a healthy index, which is what lets one test
    /// assert both halves of a terminal state.
    func testFailedSectionShowsAReadableErrorRowAndRetryLoadsIt() throws {
        launch(seams: ["FRUS_UI_TEST_FAIL_DOCUMENT_LOAD": Self.subchapterSectionId])
        navigateToSeededCompilation()

        // Down to the subchapter, whose first load the seam fails.
        let chapterRow = row(containing: Self.chapterTitle)
        scrollDownUntil(chapterRow, attempts: 8)
        XCTAssertTrue(chapterRow.waitForExistence(timeout: 30), "the nested chapter row is absent")
        chapterRow.tap()
        let subchapterRow = row(containing: Self.subchapterTitle)
        scrollDownUntil(subchapterRow, attempts: 8)
        XCTAssertTrue(subchapterRow.waitForExistence(timeout: 30),
                      "the nested subchapter row is absent")
        subchapterRow.tap()

        // 1. The row exists at all.
        XCTAssertTrue(
            app.staticTexts[Self.failureHeadline].waitForExistence(timeout: 30),
            "A failed load must draw the error row. Spinner on screen: "
                + "\(app.staticTexts[Self.loadingLabel].exists). A failure drawn as the spinner is "
                + "#1301's screen exactly — a terminal state that looks like a slow load, with no "
                + "way to ask again."
        )
        XCTAssertFalse(app.staticTexts[Self.loadingLabel].exists,
                       "the error row is up and the spinner is still beside it")

        // 2. The sentence under it is a sentence.
        let systemFallback = app.staticTexts.matching(
            NSPredicate(format: "label CONTAINS[c] 'be completed' OR label CONTAINS 'IndexingError'")
        )
        // `map(\.label)` cannot be written here: the XCUI APIs are main-actor-isolated under the
        // iOS 26 SDK and a key path to `label` is a hard error from this nonisolated context.
        var fallbackLabels: [String] = []
        for element in systemFallback.allElementsBoundByIndex { fallbackLabels.append(element.label) }
        XCTAssertEqual(systemFallback.count, 0,
                       "The failure row is showing Foundation's fallback, which names a Swift "
                           + "module and an enum ordinal: \(fallbackLabels)")
        XCTAssertTrue(
            app.staticTexts.matching(
                NSPredicate(format: "label CONTAINS[c] %@", Self.failureDetailFragment)
            ).firstMatch.exists,
            "The failure row has no readable explanation under its headline."
        )

        // 3. Retry asks for THIS section, and the seam is spent, so its rows arrive.
        let retry = app.buttons["Retry"]
        XCTAssertTrue(retry.exists, "The error row has no Retry control, and it is the only exit "
                          + "from a failed section — this view has no `.refreshable`.")
        retry.tap()

        XCTAssertTrue(
            row(containing: Self.firstNestedDocumentTitle).waitForExistence(timeout: 60),
            "Retry did not bring back THIS section's rows. Error row still on screen: "
                + "\(app.staticTexts[Self.failureHeadline].exists). A button whose action is "
                + "empty, and one wired to a neighbouring section, both look like this."
        )
        XCTAssertFalse(app.staticTexts[Self.failureHeadline].exists,
                       "the rows arrived but the error row is still above them")
    }

    /// A load in flight shows the spinner — and does **not** show an empty document list.
    ///
    /// Real loads finish in milliseconds, so the row a load in flight produces has never been
    /// asserted by anything: by the time a UI test can look, the documents are up. That is how the
    /// mutation which drew the pre-load and in-flight states as the *document list* survived every
    /// suite, and it is not cosmetic: ``assertNestedSectionsLoad``'s second assertion takes the
    /// spinner's going as its proof that a load finished (#1690), which holds only if a load that
    /// has not finished draws the spinner. Under that mutation this section draws nothing at all,
    /// since it lists the twin section and so says nothing under the list when it is empty. Held
    /// open for eight seconds, both halves are ordinary assertions.
    func testALoadInFlightShowsTheSpinnerAndNotAnEmptyList() throws {
        launch(seams: ["FRUS_UI_TEST_DELAY_DOCUMENT_LOAD": "\(Self.subchapterSectionId):8"])
        navigateToSeededCompilation()

        let chapterRow = row(containing: Self.chapterTitle)
        scrollDownUntil(chapterRow, attempts: 8)
        XCTAssertTrue(chapterRow.waitForExistence(timeout: 30), "the nested chapter row is absent")
        chapterRow.tap()
        let subchapterRow = row(containing: Self.subchapterTitle)
        scrollDownUntil(subchapterRow, attempts: 8)
        XCTAssertTrue(subchapterRow.waitForExistence(timeout: 30),
                      "the nested subchapter row is absent")
        subchapterRow.tap()

        XCTAssertTrue(
            app.staticTexts[Self.loadingLabel].waitForExistence(timeout: 6),
            "A load held open for 8 s is not showing '\(Self.loadingLabel)'. A section whose load "
                + "has not finished that draws no spinner looks, to the walk's second assertion, "
                + "like one whose load has, so a load that never ran would pass it."
        )
        // The subchapter's two document rows, which only the finished load draws.
        XCTAssertFalse(
            row(containing: Self.firstNestedDocumentTitle).exists,
            "The subchapter's rows are on screen while its load is held open."
        )

        XCTAssertTrue(
            row(containing: Self.firstNestedDocumentTitle).waitForExistence(timeout: 60),
            "and the rows arrive once the load is let go"
        )
        XCTAssertFalse(app.staticTexts[Self.loadingLabel].exists,
                       "the rows arrived and the spinner is still beside them")
    }

    // MARK: - The three indexing kicks, each driven

    /// A cold volume, indexed from the compilation itself, fills its document list without
    /// leaving the screen.
    ///
    /// This is the `.onChange(of: vm.isIndexing)` kick. The keyed `.task` declined while the
    /// volume was unindexed and will not re-run — its key has not changed — so this kick is the
    /// only thing that asks for the rows once the run finishes.
    ///
    /// The cold state is requested rather than hoped for: boot indexes every downloaded volume it
    /// finds, twice over, so three suites carry an "Index Now" step that has never once been
    /// taken. `requireIndexNow` makes a run that is not cold a failure instead of a pass.
    func testIndexingFromTheCompilationFillsItsDocumentList() throws {
        launch(seams: ["FRUS_UI_TEST_COLD_SEEDED_VOLUME": "1"])
        navigateToSeededCompilation(requireIndexNow: true)

        XCTAssertTrue(
            row(containing: Self.firstDocumentTitle).waitForExistence(timeout: 120),
            "After indexing from this screen the document rows never arrived, and nothing was "
                + "navigated away from. 'Not Indexed Yet' still on screen: "
                + "\(app.staticTexts[Self.indexRequiredLabel].exists); spinner: "
                + "\(app.staticTexts[Self.loadingLabel].exists)."
        )
        XCTAssertFalse(app.staticTexts[Self.indexRequiredLabel].exists,
                       "the rows are up and the Not Indexed Yet banner is still above them")
    }

    /// A pipeline that arrives after the compilation is already on screen fills its document list.
    ///
    /// This is R-9's back-fill kick, `.onChange(of: vm.indexingPipeline == nil)`. Without a
    /// pipeline `isIndexed` answers `false`, so the keyed task declines and the banner reads
    /// "Preparing your index…"; the task will not re-run afterwards, because `cacheKey` has not
    /// changed. The assertion on the banner is what makes this test non-vacuous: it proves the
    /// pipeline really was missing when the level rendered.
    ///
    /// The pipeline is held until this test releases it (`FRUS_UI_TEST_HOLD_PIPELINE`), and it is
    /// released only once the banner has been seen. Until 2026-10-11 it arrived 25 seconds after
    /// launch, whether or not the walk had reached the compilation by then.
    func testAPipelineArrivingLateFillsTheOpenCompilation() throws {
        launch(seams: ["FRUS_UI_TEST_HOLD_PIPELINE": "1"])
        navigateToSeededCompilation()

        XCTAssertTrue(
            app.staticTexts[Self.preparingIndexLabel].waitForExistence(timeout: 30),
            "The compilation opened with a pipeline already attached, though this test holds it "
                + "back until the line below. So the hold did not take, this run never reached the "
                + "state the back-fill kick exists for, and everything below it would pass whatever "
                + "that kick did."
        )
        send(.attachPipeline)

        XCTAssertTrue(
            row(containing: Self.firstDocumentTitle).waitForExistence(timeout: 90),
            "The pipeline was back-filled while this compilation was on screen and its rows never "
                + "arrived. '\(Self.preparingIndexLabel)' still on screen: "
                + "\(app.staticTexts[Self.preparingIndexLabel].exists); spinner: "
                + "\(app.staticTexts[Self.loadingLabel].exists)."
        )
    }

    /// A cold compilation fills its document list when an index started ELSEWHERE finishes — the
    /// automatic index after a download above all — with nothing on screen touched (round 4).
    ///
    /// This is the `.onChange(of: appState.currentIndexingProgress)` kick. Rounds 2 and 3 accepted it
    /// as unreachable, calling it the kick for a bulk index started from Settings. It is the kick for
    /// every index not started from the compilation: `currentIndexingProgress` goes `nil` on each
    /// pipeline `.complete`, the automatic post-download index included, while `vm.isIndexing` —
    /// kick 1's trigger — is set only by "Index Now". So on the ordinary download → open → browse
    /// path it is the ONLY loader: the keyed task declined on the unindexed volume and its key will
    /// not change, and the pipeline already exists, so the back-fill kick cannot fire either.
    ///
    /// `FRUS_UI_TEST_FINISH_SEEDED_DOWNLOAD_ON_SIGNAL` hands the cold fixture to `DownloadManager`'s
    /// completion router when this test, standing on the compilation, asks for it, which runs the
    /// app's own `onVolumeDownloaded` closure — nothing below that call is simulated. "Index Now" is
    /// required and then deliberately NOT tapped: tapping it is ``testIndexingFromTheCompilationFillsItsDocumentList``.
    /// Until 2026-10-11 the download finished 30 seconds after launch, wherever the walk had got to.
    func testAnIndexStartedElsewhereFillsTheOpenCompilation() throws {
        // The same closure also fetches the finished volume's semantic shard, which has nothing to
        // do with this screen; the reader's own "download vectors automatically" switch, off, keeps
        // the run offline. `<false/>` rather than `NO`: the app reads the key with `as? Bool`, and
        // the argument domain hands `NO` over as a string. The key must match
        // `SettingsKeys.autoDownloadSemanticShards` — a UI suite cannot reference app constants.
        app.launchArguments += ["-frus.semantic.autoDownloadShards", "<false/>"]
        launch(seams: ["FRUS_UI_TEST_COLD_SEEDED_VOLUME": "1",
                       "FRUS_UI_TEST_FINISH_SEEDED_DOWNLOAD_ON_SIGNAL": "1"])
        navigateToSeededCompilation(requireIndexNow: true, tapIndexNow: false)

        XCTAssertTrue(
            app.staticTexts[Self.indexRequiredLabel].exists,
            "The cold compilation is not showing '\(Self.indexRequiredLabel)', though the download "
                + "is not finished until the line below. So something else indexed the volume, and "
                + "everything below would pass whatever the progress kick did."
        )
        send(.finishSeededDownload)

        // Touch nothing on screen. The seam finishes the download, the app's own post-download closure
        // indexes the volume, and the progress kick is the only thing left that asks for the rows.
        XCTAssertTrue(
            row(containing: Self.firstDocumentTitle).waitForExistence(timeout: 120),
            "An index started elsewhere — here, the automatic one after a download — finished "
                + "while this compilation was open, and its rows never arrived. That is #1301's "
                + "permanent spinner on the ordinary download → open → browse path: the keyed task "
                + "declined and will not re-run, Index Now was never tapped, and the pipeline was "
                + "already there, so `.onChange(of: appState.currentIndexingProgress)` is the only "
                + "loader. 'Not Indexed Yet' still on screen: "
                + "\(app.staticTexts[Self.indexRequiredLabel].exists); spinner: "
                + "\(app.staticTexts[Self.loadingLabel].exists)."
        )
        XCTAssertFalse(app.staticTexts[Self.indexRequiredLabel].exists,
                       "the rows are up and the Not Indexed Yet banner is still above them")
    }

    // MARK: - A volume's own lists, before it is indexed (row L175)

    /// An unindexed volume's Persons says that the volume has a list of persons, and the list is there once it's indexed.
    ///
    /// Until L175 the page said that this volume did not publish one, and went on saying so once it was indexed, until the reader
    /// left the page and came back.
    func testAnUnindexedVolumesPersonsSayThatTheyWaitForTheIndex() throws {
        try requireListWaits(titled: "UI Test List of Persons",
                             saying: "This volume has a list of persons. Index the volume to see it here.", thenShowing: "Fixture, Frances")
    }

    /// The same of its Sources, whose page was empty.
    func testAnUnindexedVolumesSourcesSayThatTheyWaitForTheIndex() throws {
        try requireListWaits(titled: "UI Test List of Sources",
                             saying: "This volume lists its sources. Index the volume to see them here.", thenShowing: "UI Test Fixture Files")
    }

    private func requireListWaits(titled title: String, saying sentence: String, thenShowing entry: String) throws {
        launch(seams: ["FRUS_UI_TEST_COLD_SEEDED_VOLUME": "1", "FRUS_UI_TEST_SEED_FRONT_LISTS": "1"])
        navigateToSeededVolume()
        let list = row(containing: title)
        scrollDownUntil(list, attempts: 8)
        XCTAssertTrue(list.waitForExistence(timeout: 15), "the volume's page has no \(title)")
        list.tap()

        let indexNow = app.buttons["Index Now"]
        requireColdVolume(indexNow)
        XCTAssertTrue(app.staticTexts[Self.indexRequiredLabel].exists, "\(title) doesn't say that the volume isn't indexed")
        XCTAssertTrue(app.staticTexts[sentence].exists, "\(title) doesn't say what it holds: \(sentence)")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "\(title), before the volume is indexed"; shot.lifetime = .keepAlways
        add(shot)

        indexNow.tap()
        let shown = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", entry)).firstMatch
        XCTAssertTrue(shown.waitForExistence(timeout: 120), "the volume was indexed from this page, and its list never came")
        XCTAssertFalse(app.staticTexts[Self.indexRequiredLabel].exists, "the list is up and still says that the volume isn't indexed")
    }

    // MARK: - iPhone: the non-regression control

    /// The push path must keep working. `stackLayout` gives every pushed level its own view, so
    /// the bare `.task` already ran on each push and iPhone never showed the defect; keying the
    /// task must not change that.
    func testNestedSectionsLoadOnPushPath() throws {
        #if canImport(UIKit)
        try XCTSkipUnless(
            UIDevice.current.userInterfaceIdiom == .phone,
            "iPhone-only: this is the `.navigationDestination` push path, which iPad only takes "
                + "below the two-pane gate"
        )
        #else
        throw XCTSkip("UIKit-only test")
        #endif

        launch()
        navigateToSeededCompilation()
        assertNestedSectionsLoad(idiom: "iPhone push")
    }

    // MARK: - #1363: what the reader set on a level survives Back

    /// What the walk types into the Browse root's own search: a fragment of the seeded volume's
    /// title, which names that one volume of the 553.
    private static let rootQuery = "Kennedy-Khrushchev"
    /// The Archives lens the walk chooses — a rebuilt Archives came back on Provenance Types.
    private static let collectionsLens = "Collections"
    /// The lens the walk switches to and back from, which empties the collection search.
    private static let typesLens = "Provenance Types"
    /// The lens holding the filing eras.
    private static let classesLens = "Classes"
    /// The start of the first filing era's header — `Decimal file · 1910–1949` and its count.
    private static let firstEraTitlePrefix = "Decimal file"
    /// The accessibility values an era header takes.
    private static let eraExpanded = "Expanded"
    private static let eraCollapsed = "Collapsed"
    /// The collection list's search prompt, which no other search field in the app carries.
    private static let collectionSearchPrompt = "Collection name or lot number"
    /// What the walk types into the collection search, and the one collection it lists: a
    /// collection with no sub-series, so its row is a plain button rather than a disclosure, and
    /// with six citing volumes, one more than the detail previews (`CollectionRelations
    /// .previewRowCap`, 5).
    private static let collectionQuery = "Bator Papers"
    private static let collectionName = "Bator Papers"
    /// A pushed collection's title.
    private static let collectionTitle = "Collection"
    /// The detail's control that expands its citing volumes past the preview.
    private static let collectionShowAllVolumes = "Show all 6 volumes"
    /// The collection's sixth citing volume — shown only once its list is expanded — and a fragment
    /// of its title, which the bar carries when it is open.
    private static let collectionHiddenVolumeId = "frus1964-68v33"
    private static let collectionHiddenVolumeTitle = "Organization and Management of Foreign Policy"
    /// The All Volumes search prompt, what the walk types, and the volume it opens. The walk
    /// confirms the volume by the bar that names it, which a volume has whether or not it is on
    /// this simulator.
    private static let catalogueSearchPrompt = "Title or volume number"
    private static let catalogueQuery = "Malta"
    private static let catalogueVolume = "Malta and Yalta"
    /// The Editors search prompt, what the walk types, and the editor it opens.
    private static let editorsSearchPrompt = "Search editors"
    private static let editorsQuery = "Humphrey"
    private static let editorName = "David C. Humphrey"

    /// The iPad two-pane: the root, Archives, a collection, All Volumes and Editors each keep what
    /// the reader set when Back returns to them from a level pushed above (#1363). **This is the
    /// guard, and only an iPad at two-pane width can fail it** (all but the lens switch, which a
    /// phone can fail too): the detail pane draws only the path's last level, so Back mounts a NEW
    /// view, and before the per-level memory that view started on Provenance Types with every
    /// search empty and every list collapsed. The root is
    /// the other pane, and a document takes it down on a window under 1100 pt — which portrait on
    /// every iPad that shows two panes is, so the test holds the device in portrait.
    func testLevelStateSurvivesBackInTwoPane() throws {
        #if canImport(UIKit)
        try XCTSkipUnless(
            UIDevice.current.userInterfaceIdiom == .pad,
            "iPad-only: the in-place detail render needs a pad idiom and 820pt of content width"
        )
        #else
        throw XCTSkip("UIKit-only test")
        #endif

        let entryOrientation = XCUIDevice.shared.orientation
        defer { restoreOrientation(entryOrientation) }
        XCUIDevice.shared.orientation = .portrait
        launch(seams: ["FRUS_UI_TEST_DISABLE_ANIMATIONS": "1"])
        XCTAssertTrue(navigator.select(.browse, resolveTimeout: 15).tapped,
                      "Could not open the Browse tab, so this walk would read another screen")
        try XCTSkipUnless(
            app.staticTexts["Choose a Subseries"].waitForExistence(timeout: 10),
            "Browse is a single column at \(app.windows.firstMatch.frame.width)pt in portrait — "
                + "below the two-pane gate the stack keeps every level alive, which is the phone's "
                + "control"
        )
        assertLevelStateSurvivesBack(idiom: "iPad two-pane", twoPane: true)
    }

    /// The phone's control for ``testLevelStateSurvivesBackInTwoPane``: the same walk through
    /// `stackLayout`, where the navigation stack keeps each level alive under the one pushed above
    /// it. It passes with or without the per-level memory — it proves that moving the state into
    /// the view model left the push path as it was, and guards nothing about the two-pane. The
    /// one step it does guard is the lens switch, whose rule is the same in both layouts.
    func testLevelStateSurvivesBackOnPushPath() throws {
        #if canImport(UIKit)
        try XCTSkipUnless(
            UIDevice.current.userInterfaceIdiom == .phone,
            "iPhone-only: this is the `.navigationDestination` push path, which iPad only takes "
                + "below the two-pane gate"
        )
        #else
        throw XCTSkip("UIKit-only test")
        #endif

        launch(seams: ["FRUS_UI_TEST_DISABLE_ANIMATIONS": "1"])
        XCTAssertTrue(navigator.select(.browse, resolveTimeout: 15).tapped,
                      "Could not open the Browse tab, so this walk would read another screen")
        assertLevelStateSurvivesBack(idiom: "iPhone push", twoPane: false)
    }

    /// The walk both tests take: the root's own search, then Archives, All Volumes and Editors in
    /// turn — narrow the level, open something from it, come Back, and check what the reader set is
    /// still there. Archives also closes an era, switches lens and back, expands a collection's
    /// citing volumes and opens one, and takes a round trip through another tab, the other way a
    /// level is left without being closed.
    ///
    /// - Parameters:
    ///   - idiom: Names the run in failure messages.
    ///   - twoPane: Whether Browse is two panes, so that the root sits beside each level rather
    ///     than under it.
    private func assertLevelStateSurvivesBack(idiom: String, twoPane: Bool) {
        // ── 0. The root's search ▸ a volume ▸ its compilation ▸ a document ▸ Back ────────────
        assertRootSearchSurvivesADocument(idiom: idiom, twoPane: twoPane)

        // ── 1. Archives ▸ Classes: close an era ─────────────────────────────────────────────
        tapRootTile("browse.root.archivesTile", idiom: idiom)
        let collections = app.segmentedControls.buttons[Self.collectionsLens].firstMatch
        XCTAssertTrue(collections.waitForExistence(timeout: 15),
                      "[\(idiom)] Archives opened with no '\(Self.collectionsLens)' lens")
        let classes = app.segmentedControls.buttons[Self.classesLens].firstMatch
        classes.tap()
        let firstEra = app.buttons
            .matching(NSPredicate(format: "label BEGINSWITH %@", Self.firstEraTitlePrefix)).firstMatch
        XCTAssertTrue(firstEra.waitForExistence(timeout: 30),
                      "[\(idiom)] The Classes lens shows no '\(Self.firstEraTitlePrefix)' era. "
                          + "Buttons: \(visibleButtonLabels())")
        XCTAssertEqual(firstEra.value as? String, Self.eraExpanded,
                       "[\(idiom)] Precondition: the first era did not open expanded")
        firstEra.tap()
        XCTAssertEqual(firstEra.value as? String, Self.eraCollapsed,
                       "[\(idiom)] Precondition: tapping the first era's header did not close it")

        // ── 2. Collections ▸ a search ▸ another lens and back empties it ────────────────────
        collections.tap()
        XCTAssertTrue(collections.isSelected,
                      "[\(idiom)] Precondition: tapping '\(Self.collectionsLens)' did not select it")
        typeSearch(Self.collectionQuery, prompt: Self.collectionSearchPrompt, idiom: idiom)
        app.segmentedControls.buttons[Self.typesLens].firstMatch.tap()
        collections.tap()
        assertSearch(reads: "", prompt: Self.collectionSearchPrompt, idiom: idiom, message: """
            [\(idiom)] Switching to '\(Self.typesLens)' and back kept the collection search \
            '\(Self.collectionQuery)'. A lens switch empties it, as tearing the list down always did \
            — the picker must go through ReaderState.show(_:) (#1363)
            """)

        // ── 3. …a search ▸ a collection ▸ Show all ▸ its sixth volume ▸ Back ────────────────
        typeSearch(Self.collectionQuery, prompt: Self.collectionSearchPrompt, idiom: idiom)
        let collectionRow = row(containing: Self.collectionName)
        XCTAssertTrue(collectionRow.waitForExistence(timeout: 20),
                      "[\(idiom)] The search '\(Self.collectionQuery)' lists no "
                          + "'\(Self.collectionName)'. Buttons: \(visibleButtonLabels())")
        collectionRow.tap()
        XCTAssertTrue(app.navigationBars[Self.collectionTitle].waitForExistence(timeout: 15),
                      "[\(idiom)] '\(Self.collectionName)' did not open. "
                          + "Buttons: \(visibleButtonLabels())")
        let showAll = app.buttons[Self.collectionShowAllVolumes].firstMatch
        let hiddenVolume = row(containing: Self.collectionHiddenVolumeId)
        scrollDownUntil(showAll, attempts: 12)
        XCTAssertTrue(showAll.exists && showAll.isHittable,
                      "[\(idiom)] '\(Self.collectionName)' offers no '\(Self.collectionShowAllVolumes)'. "
                          + "Buttons: \(visibleButtonLabels())")
        XCTAssertFalse(hiddenVolume.exists,
                       "[\(idiom)] Precondition: \(Self.collectionHiddenVolumeId) is listed before "
                           + "the list was expanded, so this step could not tell expanded from not")
        showAll.tap()
        scrollIntoOpenView(hiddenVolume, attempts: 6)
        XCTAssertTrue(hiddenVolume.exists && hiddenVolume.isHittable,
                      "[\(idiom)] '\(Self.collectionShowAllVolumes)' did not list "
                          + "\(Self.collectionHiddenVolumeId). Buttons: \(visibleButtonLabels())")
        hiddenVolume.tap()
        let hiddenVolumeBar = app.navigationBars.matching(NSPredicate(
            format: "identifier CONTAINS %@", Self.collectionHiddenVolumeTitle)).firstMatch
        XCTAssertTrue(hiddenVolumeBar.waitForExistence(timeout: 20),
                      "[\(idiom)] \(Self.collectionHiddenVolumeId) did not open: no bar names "
                          + "'\(Self.collectionHiddenVolumeTitle)'. Bars: \(navigationBarIdentifiers())")
        goBack(idiom: idiom)
        XCTAssertTrue(app.navigationBars[Self.collectionTitle].waitForExistence(timeout: 15),
                      "[\(idiom)] Back from \(Self.collectionHiddenVolumeId) did not return to the "
                          + "collection")
        scrollDownUntilEither(hiddenVolume, showAll, attempts: 12)
        XCTAssertTrue(hiddenVolume.exists, """
            [\(idiom)] Back from \(Self.collectionHiddenVolumeId) rebuilt '\(Self.collectionName)' \
            with its citing volumes collapsed to five ('\(Self.collectionShowAllVolumes)' on screen: \
            \(showAll.exists)), hiding the volume the reader came from (#1363)
            """)

        // ── 4. …Back to Archives: the lens, a tab round trip, the search, the closed era ──────
        goBack(idiom: idiom)
        XCTAssertTrue(collections.waitForExistence(timeout: 15),
                      "[\(idiom)] Back from the collection did not return to Archives")
        XCTAssertTrue(collections.isSelected, """
            [\(idiom)] Back from the collection returned to Archives on \
            '\(selectedLensName())', not '\(Self.collectionsLens)': the lens the reader chose is \
            gone (#1363)
            """)

        // A round trip through another tab: Browse is left, not closed, so Archives must be as it
        // was when the reader came back. Taken BEFORE the search is read, because reading it on
        // the two-pane means revealing the field, and with the field revealed an earlier run of
        // this walk tapped the Search tab and never saw it selected.
        XCTAssertTrue(navigator.select(.search, resolveTimeout: 15).tapped,
                      "[\(idiom)] Could not switch to the Search tab")
        XCTAssertTrue(navigator.select(.browse, resolveTimeout: 15).tapped,
                      "[\(idiom)] Could not switch back to the Browse tab")
        XCTAssertTrue(collections.waitForExistence(timeout: 15),
                      "[\(idiom)] Browse came back from the Search tab without Archives on screen")
        XCTAssertTrue(collections.isSelected,
                      "[\(idiom)] A round trip through the Search tab left Archives on "
                          + "'\(selectedLensName())', not '\(Self.collectionsLens)'")
        assertSearch(reads: Self.collectionQuery, prompt: Self.collectionSearchPrompt,
                     level: "Archives ▸ Collections, after Back and a round trip through the Search tab,",
                     idiom: idiom)
        XCTAssertTrue(collectionRow.waitForExistence(timeout: 10),
                      "[\(idiom)] The search survived, but the list no longer shows its match")
        classes.tap()
        XCTAssertTrue(firstEra.waitForExistence(timeout: 30),
                      "[\(idiom)] The Classes lens came back with no '\(Self.firstEraTitlePrefix)' era")
        XCTAssertEqual(firstEra.value as? String, Self.eraCollapsed, """
            [\(idiom)] The era the reader closed is open again after Back from the collection: \
            Archives was rebuilt without the eras the reader closed (#1363)
            """)

        // ── 5. All Volumes ▸ a search ▸ a volume ▸ Back ──────────────────────────────────────
        leaveForRoot(twoPane: twoPane, idiom: idiom)
        tapRootTile("browse.root.catalogueTile", idiom: idiom)
        typeSearch(Self.catalogueQuery, prompt: Self.catalogueSearchPrompt, idiom: idiom)
        let volumeRow = row(containing: Self.catalogueVolume)
        XCTAssertTrue(volumeRow.waitForExistence(timeout: 15),
                      "[\(idiom)] The catalogue search '\(Self.catalogueQuery)' lists no "
                          + "'\(Self.catalogueVolume)'. Buttons: \(visibleButtonLabels())")
        volumeRow.tap()
        // The bar names the volume whether or not it is on this simulator — a volume that is
        // opens with no "Download Required" row to wait for, and one simulator's install had it.
        let volumeBar = app.navigationBars
            .matching(NSPredicate(format: "identifier CONTAINS %@", Self.catalogueVolume)).firstMatch
        XCTAssertTrue(volumeBar.waitForExistence(timeout: 20),
                      "[\(idiom)] The volume did not open: no bar names '\(Self.catalogueVolume)'")
        goBack(idiom: idiom)
        assertSearch(reads: Self.catalogueQuery, prompt: Self.catalogueSearchPrompt,
                     level: "All Volumes", idiom: idiom)
        XCTAssertTrue(volumeRow.waitForExistence(timeout: 10),
                      "[\(idiom)] The catalogue search survived, but the list no longer shows its match")

        // ── 6. Editors ▸ a search ▸ an editor's volumes ▸ Back ───────────────────────────────
        leaveForRoot(twoPane: twoPane, idiom: idiom)
        tapRootTile("browse.root.editorsTile", idiom: idiom)
        typeSearch(Self.editorsQuery, prompt: Self.editorsSearchPrompt, idiom: idiom)
        let editorRow = row(containing: Self.editorName)
        XCTAssertTrue(editorRow.waitForExistence(timeout: 15),
                      "[\(idiom)] The editors search '\(Self.editorsQuery)' lists no "
                          + "'\(Self.editorName)'. Buttons: \(visibleButtonLabels())")
        editorRow.tap()
        XCTAssertTrue(app.navigationBars[Self.editorName].waitForExistence(timeout: 15),
                      "[\(idiom)] \(Self.editorName)'s volume list did not open")
        goBack(idiom: idiom)
        assertSearch(reads: Self.editorsQuery, prompt: Self.editorsSearchPrompt,
                     level: "Editors", idiom: idiom)
        XCTAssertTrue(editorRow.waitForExistence(timeout: 10),
                      "[\(idiom)] The editors search survived, but the list no longer shows its match")
    }

    /// The root's own search, left for a document and returned to with Back (#1363 review round 1).
    ///
    /// On a phone the root is under the whole stack and keeps its field. The iPad two-pane keeps
    /// the root beside every level but a document on a window under 1100 pt, where the list pane
    /// gives way (`BrowseTwoPaneMetrics.documentMinimumWidth`), so Back from the document builds
    /// the root again — which is the step this checks, and why it REQUIRES the pane to go.
    ///
    /// - Parameters:
    ///   - idiom: Names the run in failure messages.
    ///   - twoPane: Whether Browse is two panes.
    private func assertRootSearchSurvivesADocument(idiom: String, twoPane: Bool) {
        let rootField = app.textFields["browse.root.searchField"]
        XCTAssertTrue(rootField.waitForExistence(timeout: 15),
                      "[\(idiom)] The Browse root has no search field (browse.root.searchField)")
        rootField.tap()
        rootField.typeText(Self.rootQuery)
        XCTAssertTrue(volumeRow.waitForExistence(timeout: 15),
                      "[\(idiom)] The root search '\(Self.rootQuery)' lists no seeded volume. "
                          + "Buttons: \(visibleButtonLabels())")
        volumeRow.tap()
        let compilationRow = row(containing: Self.compilationTitle)
        scrollDownUntil(compilationRow, attempts: 8)
        XCTAssertTrue(compilationRow.waitForExistence(timeout: 15),
                      "[\(idiom)] The seeded volume's compilation row did not appear")
        compilationRow.tap()
        let indexNow = app.buttons["Index Now"]
        if indexNow.waitForExistence(timeout: 3), indexNow.isEnabled { indexNow.tap() }
        // Not the root's "Continue reading" row, which names the same document once a run has read it.
        let documentRow = app.buttons.matching(NSPredicate(
            format: "label CONTAINS[c] %@ AND NOT (label BEGINSWITH %@)",
            Self.firstDocumentTitle, "Continue reading")).firstMatch
        XCTAssertTrue(documentRow.waitForExistence(timeout: 60),
                      "[\(idiom)] The compilation lists no '\(Self.firstDocumentTitle)'")
        documentRow.tap()
        XCTAssertTrue(documentRow.waitForNonExistence(timeout: 15),
                      "[\(idiom)] '\(Self.firstDocumentTitle)' did not open")

        if twoPane {
            XCTAssertTrue(rootField.waitForNonExistence(timeout: 15), """
                [\(idiom)] The list pane stayed beside the document at \
                \(app.windows.firstMatch.frame.width)pt, so Back cannot build the root again and \
                this step would test nothing. A document gives the list pane up under 1100 pt.
                """)
            goBack(idiom: idiom)
        } else {
            // The document, the compilation and the volume stand over the root.
            for _ in 0..<3 where !rootField.exists { goBack(idiom: idiom) }
        }
        assertRootSearch(rootField, reads: Self.rootQuery, idiom: idiom,
                         after: "Back from a document opened from a volume the search chose")

        // Emptied, so the root's doors come back for the rest of the walk.
        let clear = app.buttons["Clear volume search"].firstMatch
        if clear.waitForExistence(timeout: 5) { clear.tap() }
        XCTAssertTrue(app.buttons["browse.root.archivesTile"].firstMatch.waitForExistence(timeout: 10),
                      "[\(idiom)] The root's doors did not come back once its search was cleared")
    }

    /// Crossing the two-pane gate keeps what the reader set on the root and on the level on screen
    /// (#1363).
    ///
    /// The crossing swaps `twoPaneLayout` for `stackLayout` or back, and each swap mounts the root
    /// and every level on the path anew — the stack builds a destination for each, the two-pane
    /// renders the last in place — so a level's `@State` did not survive a rotation either. **It
    /// needs an iPad whose portrait is below the 820 pt gate and whose landscape is above it: iPad
    /// mini** (744 pt portrait). On an iPad two panes wide in portrait it skips, naming the width,
    /// and on a phone it skips too, before it turns the device. The root's search is carried across
    /// the gate and back first; then Archives is opened in the stack, narrowed, and carried across
    /// in both directions. The device is put back in the orientation it was found in.
    func testLevelStateSurvivesTheTwoPaneGate() throws {
        #if canImport(UIKit)
        try XCTSkipUnless(
            UIDevice.current.userInterfaceIdiom == .pad,
            "iPad-only: a phone never shows two panes, so it has no gate to cross"
        )
        #else
        throw XCTSkip("UIKit-only test")
        #endif

        let entryOrientation = XCUIDevice.shared.orientation
        defer { restoreOrientation(entryOrientation) }
        XCUIDevice.shared.orientation = .portrait
        launch(seams: ["FRUS_UI_TEST_DISABLE_ANIMATIONS": "1"])
        XCTAssertTrue(navigator.select(.browse, resolveTimeout: 15).tapped,
                      "Could not open the Browse tab, so this walk would read another screen")
        let twoPanePlaceholder = app.staticTexts["Choose a Subseries"]
        try XCTSkipIf(
            twoPanePlaceholder.waitForExistence(timeout: 5),
            "This iPad shows Browse's two panes in portrait "
                + "(\(app.windows.firstMatch.frame.width)pt), so rotating cannot cross the 820 pt "
                + "gate. Run on iPad mini, whose portrait is 744 pt."
        )
        let idiom = "iPad across the gate"

        // The root's search: typed in the stack's root, carried into the two-pane's list pane and
        // back. The empty path's placeholder says which layout is up.
        let rootField = app.textFields["browse.root.searchField"]
        XCTAssertTrue(rootField.waitForExistence(timeout: 15),
                      "[\(idiom)] The Browse root has no search field (browse.root.searchField)")
        rootField.tap()
        rootField.typeText(Self.rootQuery)
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(twoPanePlaceholder.waitForExistence(timeout: 15), """
            [\(idiom)] Landscape did not put Browse in two panes, so the gate was never crossed. \
            The tab sidebar may be taking the width.
            """)
        assertRootSearch(rootField, reads: Self.rootQuery, idiom: idiom,
                         after: "rotating from the stack into the two-pane")
        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(twoPanePlaceholder.waitForNonExistence(timeout: 15),
                      "[\(idiom)] Portrait did not return Browse to one column")
        assertRootSearch(rootField, reads: Self.rootQuery, idiom: idiom,
                         after: "rotating from the two-pane back into the stack")
        let clear = app.buttons["Clear volume search"].firstMatch
        if clear.waitForExistence(timeout: 5) { clear.tap() }

        // The stack: Archives pushed over the root, narrowed.
        tapRootTile("browse.root.archivesTile", idiom: idiom)
        let collections = app.segmentedControls.buttons[Self.collectionsLens].firstMatch
        XCTAssertTrue(collections.waitForExistence(timeout: 15),
                      "[\(idiom)] Archives opened with no '\(Self.collectionsLens)' lens")
        collections.tap()
        XCTAssertTrue(collections.isSelected,
                      "[\(idiom)] Precondition: tapping '\(Self.collectionsLens)' did not select it")
        typeSearch(Self.collectionQuery, prompt: Self.collectionSearchPrompt, idiom: idiom)

        // Stack → two-pane. The root's search field is on screen only in the two-pane: in the
        // stack, Archives covers the root.
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(rootField.waitForExistence(timeout: 15), """
            [\(idiom)] Landscape did not put Browse in two panes, so the gate was never crossed and \
            the assertions after this would test nothing. The tab sidebar may be taking the width.
            """)
        XCTAssertTrue(collections.waitForExistence(timeout: 15),
                      "[\(idiom)] The two-pane shows no Archives beside the root")
        XCTAssertTrue(collections.isSelected, """
            [\(idiom)] Rotating from the stack into the two-pane brought Archives back on \
            '\(selectedLensName())', not '\(Self.collectionsLens)' (#1363)
            """)
        assertSearch(reads: Self.collectionQuery, prompt: Self.collectionSearchPrompt,
                     level: "Archives, rotated from the stack into the two-pane,", idiom: idiom)

        // Two-pane → stack.
        XCUIDevice.shared.orientation = .portrait
        XCTAssertTrue(rootField.waitForNonExistence(timeout: 15), """
            [\(idiom)] Portrait did not return Browse to one column, so the gate was not crossed \
            back.
            """)
        XCTAssertTrue(collections.waitForExistence(timeout: 15),
                      "[\(idiom)] The stack shows no Archives after the rotation back")
        XCTAssertTrue(collections.isSelected, """
            [\(idiom)] Rotating from the two-pane back into the stack brought Archives back on \
            '\(selectedLensName())', not '\(Self.collectionsLens)' (#1363)
            """)
        assertSearch(reads: Self.collectionQuery, prompt: Self.collectionSearchPrompt,
                     level: "Archives, rotated from the two-pane back into the stack,", idiom: idiom)
    }

    /// Taps a Browse-root tile, scrolling the root list to it when it is below the fold.
    private func tapRootTile(_ identifier: String, idiom: String) {
        let tile = app.buttons[identifier].firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: 15),
                      "[\(idiom)] The Browse root has no '\(identifier)'. "
                          + "Buttons: \(visibleButtonLabels())")
        // Swiped on the root's own subseries tile, so the gesture scrolls the root list and not
        // the two-pane's detail beside it.
        let anchor = app.buttons["browse.root.subseriesTile"].firstMatch
        var swipes = 0
        while !tile.isHittable, swipes < 4, anchor.exists {
            anchor.swipeUp(velocity: .slow)
            swipes += 1
        }
        tile.tap()
    }

    /// The search field with `prompt`, revealed through the bar's Search button when the bar has
    /// collapsed it into one. Matched by its prompt, never as the first search field in the tree:
    /// SwiftUI's `.searchable` has no way to give the field an identifier.
    private func searchField(prompt: String, idiom: String) -> XCUIElement {
        let field = app.searchFields
            .matching(NSPredicate(format: "placeholderValue == %@", prompt)).firstMatch
        if field.waitForExistence(timeout: 5) { return field }
        #if canImport(UIKit)
        // A phone can hide the field in the bar's drawer, which a pull on the list reveals. On
        // iPhone 17, iOS 26.5, the Editors index opened with no field in the tree where All
        // Volumes had one.
        if UIDevice.current.userInterfaceIdiom == .phone {
            app.swipeDown(velocity: .slow)
            if field.waitForExistence(timeout: 3) { return field }
        }
        #endif
        // Guarded rather than tapped blind: a level that came back on the wrong lens has no field
        // at all, and an untapped button fails this assertion where tapping it would end the run.
        let collapsed = app.navigationBars.buttons["Search"].firstMatch
        guard collapsed.exists else {
            XCTFail("[\(idiom)] There is no '\(prompt)' search field, and no bar button that "
                        + "reveals one. Search fields: \(searchFieldDescriptions())")
            return field
        }
        collapsed.tap()
        XCTAssertTrue(field.waitForExistence(timeout: 5),
                      "[\(idiom)] The bar's Search button revealed no '\(prompt)' field")
        return field
    }

    /// Types `text` into the search field with `prompt`, and waits for the field to hold it.
    ///
    /// Waited for, and not read at once: the characters reach the field after `typeText` returns.
    /// On 2026-10-11, on an iPad Pro 13-inch (iOS 27.0) with another job running on the Mac, the
    /// field read "Bator Pape" where "Bator Papers" had been typed, and the walk stopped here.
    private func typeSearch(_ text: String, prompt: String, idiom: String) {
        let field = searchField(prompt: prompt, idiom: idiom)
        field.tap()
        field.typeText(text)
        let holdsIt = XCTNSPredicateExpectation(predicate: NSPredicate(format: "value == %@", text),
                                                object: field)
        XCTAssertEqual(XCTWaiter.wait(for: [holdsIt], timeout: 30), .completed,
                       "[\(idiom)] Precondition: the '\(prompt)' field holds "
                           + "'\(field.value as? String ?? "")' and not what was typed, '\(text)'")
    }

    /// Checks that the search field with `prompt` still holds `text` after Back.
    ///
    /// The field is revealed first when the bar has collapsed it into its Search button, which the
    /// iPad two-pane does for every level's search — before a search is typed and again when a
    /// level comes back holding one. Revealing it shows what it holds.
    private func assertSearch(reads text: String, prompt: String, level: String, idiom: String) {
        assertSearch(reads: text, prompt: prompt, idiom: idiom, message: """
            [\(idiom)] Back returned to \(level) with its search emptied — the reader typed \
            '\(text)' before opening what sits above it (#1363)
            """)
    }

    /// Checks that the search field with `prompt` holds `text` — `""` for an empty field — and
    /// fails with `message` when it does not.
    private func assertSearch(reads text: String, prompt: String, idiom: String, message: String) {
        let field = searchField(prompt: prompt, idiom: idiom)
        guard field.exists else { return }  // `searchField` has already failed, saying why.
        let value = field.value as? String ?? ""
        XCTAssertEqual(value == field.placeholderValue ? "" : value, text, message)
    }

    /// Checks that the Browse root's own field holds `text` after `step`.
    private func assertRootSearch(_ field: XCUIElement, reads text: String, idiom: String,
                                  after step: String) {
        XCTAssertTrue(field.waitForExistence(timeout: 15),
                      "[\(idiom)] The Browse root's search field is not on screen after \(step)")
        let value = field.value as? String ?? ""
        XCTAssertEqual(value == field.placeholderValue ? "" : value, text, """
            [\(idiom)] \(step) brought the Browse root back with its search emptied — the reader \
            typed '\(text)' (#1363)
            """)
    }

    /// Swipes up until `element` is hittable and clear of a tab bar along the window's foot.
    ///
    /// For a row the walk TAPS near the end of a list: `isHittable` reads the row's own hit point
    /// and does not see the phone's tab bar floating over the foot of the list. On iPhone 17, iOS
    /// 26.5, the walk tapped the collection's sixth citing volume the moment "Show all" put it in
    /// the tree, and nothing opened. Measured on a later run, that row came in at y 719–830 with
    /// the bar's top at 791, and one swipe lifted it to 608–719.
    private func scrollIntoOpenView(_ element: XCUIElement, attempts: Int) {
        for _ in 0..<attempts {
            if element.exists && element.isHittable && element.frame.maxY <= openViewFloor() { return }
            app.swipeUp(velocity: .slow)
            Thread.sleep(forTimeInterval: 0.4)
        }
    }

    /// The lowest a tapped row may reach: the top of a tab bar along the window's foot — a phone's
    /// — or else the window's own foot. The iPad's floating tab bar is at the TOP and bounds nothing.
    private func openViewFloor() -> CGFloat {
        let window = app.windows.firstMatch.frame
        let bar = app.tabBars.firstMatch
        if bar.exists, bar.frame.minY > window.midY { return bar.frame.minY }
        return window.maxY
    }

    /// Swipes up until `first` or `second` is present and hittable — for a list that may show
    /// either, where waiting on one alone would scroll past the other.
    private func scrollDownUntilEither(_ first: XCUIElement, _ second: XCUIElement, attempts: Int) {
        for _ in 0..<attempts {
            if first.exists && first.isHittable { return }
            if second.exists && second.isHittable { return }
            app.swipeUp(velocity: .slow)
            Thread.sleep(forTimeInterval: 0.4)
        }
    }

    /// Puts the device back in the orientation a test found it in, or in portrait when it was
    /// found face up or unknown — which cannot be set back.
    private func restoreOrientation(_ orientation: UIDeviceOrientation) {
        XCUIDevice.shared.orientation =
            orientation.isPortrait || orientation.isLandscape ? orientation : .portrait
    }

    /// Goes back one level: the bar's Back in a stack, the detail pane's own Back in the two-pane,
    /// which has no navigation container to put one in the bar.
    private func goBack(idiom: String) {
        let barBack = app.navigationBars.buttons["BackButton"].firstMatch
        if barBack.waitForExistence(timeout: 3) {
            barBack.tap()
            return
        }
        let paneBack = app.buttons["Back"].firstMatch
        XCTAssertTrue(paneBack.waitForExistence(timeout: 5),
                      "[\(idiom)] No Back, in the bar or in the detail pane. "
                          + "Buttons: \(visibleButtonLabels())")
        paneBack.tap()
    }

    /// Returns to the Browse root when a level covers it — a stack's Back. The two-pane keeps the
    /// root beside the level, so there it does nothing.
    private func leaveForRoot(twoPane: Bool, idiom: String) {
        guard !twoPane else { return }
        let back = app.navigationBars.buttons["BackButton"].firstMatch
        if !back.exists {
            // A phone keeps the search it came Back to active, and an active search takes the
            // bar's Back away until it is dismissed: the first run of this walk found no Back here.
            // iOS 26.5 labels the dismissal "Close" (the button list read "Close | Clear text");
            // "Cancel" is the older label.
            for label in ["Close", "Cancel"] {
                let dismiss = app.buttons[label].firstMatch
                if dismiss.exists {
                    dismiss.tap()
                    break
                }
            }
        }
        XCTAssertTrue(back.waitForExistence(timeout: 5),
                      "[\(idiom)] No Back to the Browse root. Buttons: \(visibleButtonLabels())")
        back.tap()
    }

    /// The name of the Archives lens that reads as selected, for a failure message.
    private func selectedLensName() -> String {
        app.segmentedControls.buttons.allElementsBoundByIndex.first(where: \.isSelected)?.label
            ?? "no lens"
    }

    /// Failure-message aid: what a button query could have matched instead.
    private func visibleButtonLabels() -> String {
        app.buttons.allElementsBoundByIndex
            .prefix(30)
            .map(\.label)
            .filter { !$0.isEmpty }
            .joined(separator: " | ")
    }

    /// Failure-message aid: the identifier of every navigation bar in the tree.
    private func navigationBarIdentifiers() -> String {
        let bars = app.navigationBars.allElementsBoundByIndex.map(\.identifier)
        return bars.isEmpty ? "none" : bars.joined(separator: " | ")
    }

    /// Failure-message aid: every search field's identifier, label and prompt.
    private func searchFieldDescriptions() -> String {
        let fields = app.searchFields.allElementsBoundByIndex.map {
            "[id: \($0.identifier), label: \($0.label), prompt: \($0.placeholderValue ?? "")]"
        }
        return fields.isEmpty ? "none" : fields.joined(separator: " ")
    }
}
