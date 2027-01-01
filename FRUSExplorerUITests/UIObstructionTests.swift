// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import XCTest
import Vision
#if canImport(UIKit)
import UIKit
#endif

/// UI tests verifying that composed views do not obstruct interactive content.
///
/// Six obstruction scenarios are exercised:
///   1. Tab bar (bottom) — does not cover the last row in a browser list
///   2. Breadcrumb bar (top safeAreaInset) — does not cover the first row of a pushed view
///   3. Software keyboard — does not cover the citation lookup field in CitationLookupView
///   4. iPad `.sidebarAdaptable` representations — Browse content stays reachable in BOTH
///      the leading-sidebar and floating-top-tab-bar representations, asserted before and
///      after a live toggle (#238)
///   5. The same for Research content (#272)
///   6. The "Working on:" project banner (top safeAreaInset) — does not cover the Browse
///      NAVIGATION BAR or its controls (#486); and 6b, on an iPad it is drawn under the bar in
///      Browse and in Search, whichever way the tabs are drawn (row L200)
///
/// Scenarios 1–5 assert on list content. Scenario 6 is the first to assert on a navigation-bar
/// control, which is why #486 — a banner drawn straight over the back button, title, and trailing
/// toolbar items — shipped past a suite named for obstruction. When adding a scenario, ask which
/// chrome it can prove innocent, not merely which one it exercises.
///
/// Scenarios 4 and 5 both cover their tab's root list AND its pushed level (see 2.1 and 1.7) — the
/// pushed level is where #238/#272 actually live, so root-only coverage was gating the wrong column
/// entirely. Scenario 5's remaining gaps are enumerated in the coverage ledger at the end of it.
/// A false-green is worse than a documented gap; so is a documented gap that was never re-measured.
///
/// ## A cautionary tale, kept because it cost three investigations
/// Scenario 4's Browse drill-in was removed and stayed removed for three rounds (1.6, 1.7, 1.9) on
/// the conclusion that XCUITest "cannot drive a programmatic-push `Button`". That was never true.
/// TWO unrelated defects were producing the same symptom, and each round found one more reason to
/// believe the harness explanation instead of separating them:
///   1. **A test-query bug.** `corpusSubseriesRow` (then `corpusContentCell`) matched the section
///      HEADER "Subseries", which SwiftUI also exposes as a cell. Tapping a header cannot push
///      anything, so no change to the app could have made that tap work.
///   2. **An app bug.** `CorpusView`'s rows carried no `.contentShape`, so only the label's glyphs
///      were hit-testable and the row's centre — where an element tap lands — was dead space, for a
///      real finger as much as for the harness.
/// Round 1.6 hit (1) and blamed the driver. Round 1.9 hit (1) and (2) in one run each, and hardened
/// the same wrong explanation into a "structural" claim. #486 found (2) while doing something else.
/// Both had to be fixed before the drill-in could return (2.1).
///
/// The lesson is narrow and worth keeping: when a tap does nothing, verify WHAT element you tapped
/// and WHERE the tap landed before concluding anything about the driver — and having found one
/// cause, keep going, because a symptom this cheap to reproduce can have two.
///
/// ## Launch configuration (inherited from `FRUSExplorerUITests` pattern)
/// Each test class configures `XCUIApplication` with:
///   - `FRUS_UI_TEST_MODE = "1"` — an in-memory store, no CloudKit (#555)
///   - `-hasCompletedOnboarding 1` — skips OnboardingView, lands in MainTabView
///
/// ## Accessibility identifiers relied upon
/// The tests use standard XCTest element queries (`cells`, `buttons`, `textFields`)
/// rather than hard-coded accessibility identifiers where possible, so no production
/// code changes are required. Where a stable identifier is needed it is noted below.
///
/// Version history:
///   1.0 — Session 52: initial implementation
///   1.1 — Session 156: scenario 1 retries scroll-to-bottom with a settle delay until
///          the last row becomes hittable (the floating tab bar's resting position
///          is reached over several swipes, not two); scenario 3 rewritten against
///          `CitationLookupView` (Search tab → "Find by citation") since the
///          "Activity tab → New Project" flow it previously exercised no longer
///          exists on iOS
///   1.2 — Session 1 / #238: added scenario 4 (iPad sidebar → floating top tab bar);
///          the Browse-tab guards resolve the control across bottom-bar / sidebar /
///          top-bar representations and now fail loudly instead of silently skipping
///          on iPad.
///   1.3 — Session 1 review pass: scenario 4 made representation-agnostic — it asserts
///          content hittability in the launch representation AND after toggling, using a
///          content-specific subseries cell (sidebar tab rows are also `cells` and were
///          trivially hittable). A single blind toggle could otherwise assert only the
///          never-broken sidebar mode when a prior aborted run leaked the persisted
///          representation.
///          ** The query introduced here was wrong from the start — see 2.1(a). ** It matched the
///          section header, not a subseries row. The reasoning above is sound; the element was not.
///   1.4 — #272: added scenario 5 (Research counterpart to scenario 4); `selectBrowseSection`
///          generalised to `selectSection(_:)`, which also fixes scenario 3 on iPad (it
///          hardcoded `app.tabBars`, matching only the iPhone bottom bar, so it failed on
///          every iPad destination).
///   1.5 — Adversarial review of scenario 5: it was green for the wrong reasons twice over.
///          (a) It re-selected the tab after the toggle; in the sidebar representation
///          `app.buttons["Research"]` does not exist, so `selectSection` fell through to the
///          sidebar's tab CELL, and tapping that collapsed the sidebar — both blocks then
///          asserted the floating-top-tab-bar representation and the sidebar was never tested.
///          Removed (the tab selection survives the switch, which is why scenario 4 never
///          re-selected). (b) Its drill-in oracle, `app.staticTexts["All Research Documents"]`,
///          also matches the stack root's own row, so it passed with no push having happened;
///          with a sound oracle the step proved unreliable in-suite, so the drill-in was
///          removed rather than left as a false-green. The root-content assertions now genuinely
///          run in BOTH representations.
///   1.6 — The same audit applied to scenario 4's drill-in, which had the identical defect and
///          predates scenario 5: it asserted `app.cells.firstMatch` — the naked query
///          `corpusSubseriesRow` exists to avoid — which matches the un-pushed list, so it passed
///          without navigating. Measured on iPad: after the tap `backButton=false` and the nav
///          bar stayed "FRUS Corpus" (no push), yet the assertion reported true; repeated taps
///          did not push either. Root cause (shared with scenario 5): an XCUITest tap on a
///          SwiftUI List row's Cell element does not activate the Button inside it. Removed;
///          the pushed level is now an explicit, documented gap in both scenarios.
///          ** SUPERSEDED by 2.1 — the stated root cause is WRONG. ** The observations hold (no
///          push, vacuous oracle, removal justified); the diagnosis does not. XCUITest activates
///          such a Button fine. This round's tap could never have pushed for a reason unrelated to
///          Buttons: the query resolved to the section HEADER "Subseries", not a row. See
///          `corpusSubseriesRow`. Fixed in #312 along with the separate `.contentShape` defect 1.9
///          ran into; drill-in restored.
///   1.7 — #272 follow-up, all of it measured on iPad Pro 13-inch (M5); two claims above do not
///          survive re-measurement. (a) 1.6's shared root cause does NOT hold for Research: a tap
///          on `researchContentCell` DOES push (nav bar becomes "All Research Documents",
///          `BackButton` appears). What actually defeated it was ORDER — a preceding `swipeDown`
///          stops the tap driving the push. Drilling in BEFORE the swipe works, so scenario 5's
///          drill-in is restored with 1.5's own suggested sound oracle (`app.navigationBars[...]`),
///          covering the DETAIL column that root-only assertions never reached. It stays scoped to
///          the launch representation, where it is reliable; a run with it after the toggle fails
///          on the same ordering quirk. (Whether 1.6's claim holds for scenario 4's Corpus row is
///          untested here.) (b) `popToResearchRoot()` is retired: it presumed an auto-push that an
///          A/B run shows does not happen, so it was a silent no-op that also navigated every
///          assertion away from the detail column. Replaced by `assertResearchLaunchedAtCategoryRoot`,
///          a sound-oracle guard on that hazard — explicitly NOT a reproduction of it.
///   1.8 — #311: scenarios 4 and 5 could report GREEN having asserted nothing. `sidebarToggleButton()`
///          returns an element only once it exists, so each scenario's
///          `toggle.waitForExistence(timeout: 5)` was dead code — the intended tolerance for a slow
///          launch never ran, and the `guard let` hit nil first and threw `XCTSkip` (a skip passes).
///          The wait moved inside the helper, which now polls to a `timeout:` (0 in `tearDown`,
///          where the control's absence is not a failure), and both guards `XCTFail` instead of
///          skipping — past the idiom check the destination IS an iPad, so a missing toggle is a
///          real fault. Mirrors the same correction 1.2 made to the Browse-tab guards.
///   1.9 — #312 gap 3, measured on iPad Pro 13-inch (M5): 1.7's open question — whether the
///          ordering fix that revived scenario 5's Research drill-in also revives scenario 4's
///          Browse drill-in — is answered NO. Two runs (cell-tap, then the row's `Button`
///          element directly), drilling in before any swipe with a sound oracle: neither pushes.
///          The cause is structural, not ordering: `CorpusView` rows are
///          `Button { navigationPath.append… } .buttonStyle(.plain)` (a programmatic push) where
///          Research's are `NavigationLink(value:)`, and XCUITest drives the link but not the
///          button's action here. No drill-in is added (a red test is worse than a documented
///          gap); the measured finding is recorded in scenario 4's NOTE and on #312.
///          ** SUPERSEDED by 2.1 — "structural" was the wrong conclusion from two sound runs. **
///          Both runs did fail to push, for two DIFFERENT reasons, neither of them the construction
///          of the row: the cell-tap run tapped the section header (see 1.6's correction and
///          `corpusSubseriesRow`), and the direct-`Button` run tapped the row's centre, which was
///          dead space because the row had no `.contentShape`. Finding one cause and stopping is
///          what turned two ordinary bugs into a permanent gap. The `NavigationLink`-vs-`Button`
///          contrast is a coincidence — Research's rows are full-width because a `NavigationLink`
///          row fills its cell, so its centre tap hits. Both defects fixed in #312.
///   2.0 — #486: added scenario 6, the first assertion in this suite against a NAVIGATION-BAR
///          control rather than a list cell. Stages the state the banner needs (creates a project
///          with a research question through Settings ▸ Projects ▸ New Project…, which the create
///          branch of `ProjectEditorView.saveProject()` also makes active) and asserts both that
///          the banner's frame clears the navigation bar and that bar controls stay hittable.
///          iPhone-scoped: the banner is deliberately absent on regular-width iPad (#461/#462).
///          Also corrects 1.9: `CorpusView` rows are not un-drivable, they are un-hittable off
///          their text (no `.contentShape`) — a tap near the row's LEADING edge pushes.
///   2.1 — #312: `CorpusView`'s rows are full-width tap targets now, which retires the harness
///          limitation 1.6/1.9 recorded and 2.0 half-corrected. Four consequences here:
///          (a) `corpusContentCell` → `corpusSubseriesRow`, and it now matches the row's `Button`
///              via `label BEGINSWITH 'Subseries '` (trailing space) instead of a cell via
///              `BEGINSWITH 'Subseries'`. The old predicate matched the section HEADER, which
///              SwiftUI exposes as a cell as well: measured on iPhone 17 (iOS 26.3.1), the resolved
///              element was 40.3pt tall where every real row is 73.7pt. This is a SECOND defect,
///              independent of the app fix, and it is the one that actually defeated 1.6 — a header
///              tap can never push. Every earlier assertion written against that query, including
///              scenario 4's four root hittability assertions, was really asserting on the header.
///          (b) scenario 4's Browse drill-in is RESTORED, with the sound oracle 1.9's own notes
///              specified (`BackButton` + the "FRUS Corpus" nav bar going away) and 1.7's ordering
///              (drill in BEFORE the swipe). This closes #312 gap 3 — the pushed Browse level is
///              covered in the launch representation, matching scenario 5's shape.
///          (c) scenario 2 was another casualty of the app bug, previously invisible: its
///              `app.cells.firstMatch.tap()` targets the corpus list's first row, which since
///              Session 87 is "People", not a subseries — and it never pushed, so the post-tap
///              `app.cells.firstMatch` matched the un-pushed corpus list and the test passed
///              having asserted nothing about the breadcrumb bar it is named for. Now it drills
///              into a subseries (what its name always claimed) behind a `BackButton` oracle.
///              Retargeting is not cosmetic: with the rows fixed, the old target would have pushed
///              into `PersonIndexView`, which on a fresh install renders a cell-less
///              `ContentUnavailableView` — the test would have started FAILING. Verified on the
///              simulator: that view shows "No People Indexed" and contributes no cells.
///          (d) scenario 6's `dx: 0.22` coordinate tap is back to a plain element tap; the offset
///              was a workaround for the app bug, and keeping it would hide the fix. Confirmed
///              green on iPhone 17 with the plain tap.
///   2.2 — #1367: scenario 15, the iPad two-pane's one navigation bar — it names the detail level
///          (read from the bar's identifier, never its title text), carries "Working on:" at the
///          empty path and at depths 1 and 2, keeps both still across a cancelled People search, and
///          answers scenario 14's Browse arrival oracle at the empty path. Sidebar representation
///          and landscape, set by the test. Scenario 15b is its control: People keeps its large
///          title in the single-column stack (iPhone 17, or iPad mini in portrait).
///   2.3 — #1367 review: scenario 16 — switching the project from the two-pane's own bar keeps
///          People's search, which the subtitle modifier's `if/else` threw away. Scenario 15 also
///          checks that the empty path's title sits on My Scopes' inline row, so the container's
///          `.inline` is guarded. `tearDown` restores the tab-bar representation in the ROTATED
///          orientation before rotating back, and back to the orientation the test found.
///   2.4 — L93: the semantic map's window is chosen from Analysis Tools by its new name, *Series Maps*
///   2.5 — R14: scenario 5 reads, in two panes, where the opened list begins and not whether the bar over it is hittable,
///          which it no longer is: that bar is inline since L136 (#2244), with the floating tab bar over its middle
///   2.6 — 2026-12-31 (row L200, the owner's answer 1087): "Working on:" is a line on an iPad too. Scenario 6b is new, and
///          asks for one line under the bar in Browse and in Search with the tabs in the sidebar and with them floating,
///          whose words can be read and which a finger leaves alone. Scenarios 15 and 16 read it there, where they read
///          the bar's subtitle
//
// Note: the iOS 26 SDK isolates the XCUI APIs (`XCUIApplication`/`XCUIElement`) to the main
// actor. Every UI suite is therefore `@MainActor` and overrides the ASYNC `setUp()`/`tearDown()`:
// XCTestCase declares the synchronous `setUpWithError`/`tearDownWithError` nonisolated, so a
// `@MainActor` class overriding THOSE still warns on every XCUI call inside them (the "sending
// self" conflict this note used to cite), while an async override takes the class's isolation.
// Until 2026-09-17 the suites were left unannotated and emitted ~1,400 warnings between them. No
// suite uses `addTeardownBlock` or mixes the two variants, so XCTest's ordering between them is moot.
@MainActor
final class UIObstructionTests: XCTestCase {

    var app: XCUIApplication!

    /// The `.sidebarAdaptable` representation as THIS launch found it.
    ///
    /// The representation is system-persisted per install, so "restore" means "put it back to what
    /// this install had", not "collapse it". Replaces `didToggleSidebar`, a Bool tracking NET
    /// displacement, which had three failure modes and now has none: it could not express two
    /// displacements (the old `tearDown` tapped once for either), it was set on the line AFTER each
    /// toggle so an abort in between leaked with nothing recording it, and a helper that opens and
    /// closes the sidebar left it stale-true — after which `tearDown` OPENED the sidebar. A leaked
    /// expanded sidebar is not read as a leak: it takes real layout width, drops an iPad Pro under
    /// the 820 pt two-pane gate, and reads as an app layout regression in two other suites.
    private var baselineSidebarExpanded = false

    /// What `tearDown` has to undo after a test rotated the device; `nil` when none did.
    ///
    /// **The representation is restored FIRST, while the device is still in the rotated
    /// orientation, and the orientation after it.** iPadOS keeps the tab-bar representation per
    /// orientation. Measured on iPad Pro 13-inch (M5), iPadOS 26.5: with the rotation undone first,
    /// portrait came back floating, the comparison with `baselineSidebarExpanded` (a portrait
    /// reading) matched, nothing was tapped — and the next landscape test on that install found
    /// the sidebar scenario 15 had opened already open (#1367 review). So `tearDown` compares in
    /// the rotated orientation against what the test found THERE, then rotates back, then compares
    /// again against the launch baseline.
    ///
    /// Restored in `tearDown` and not in a `defer` inside the test, because the `defer` did not
    /// run: measured with `continueAfterFailure = false`, scenario 15 failed an assertion with the
    /// restore in a `defer`, and the device stayed in landscape.
    private var rotation: RotationToUndo?

    /// A rotation `tearDown` has to undo — see `rotation`.
    private struct RotationToUndo {
        /// The orientation the device had before the test rotated it; restored last.
        let orientation: UIDeviceOrientation
        /// Whether the tab sidebar was expanded in the ROTATED orientation before the test touched
        /// it, or `nil` if the test failed before it looked.
        var sidebarExpandedAsFound: Bool?
    }

    /// Resolves tab destinations across every representation, including the paginated floating bar.
    /// The closure keeps it pointed at the CURRENT `app` across the relaunches two scenarios do.
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        // #312: seed a research note so scenario 5's detail list has top-anchored CONTENT to
        // gate — an empty list's centered placeholder cannot distinguish the fix from the bug.
        app.launchEnvironment["FRUS_UI_TEST_SEED_NOTE"] = "1"
        app.launchArguments = UITestLaunch.arguments()
        app.launch()
        baselineSidebarExpanded = navigator.sidebarIsExpanded
    }

    override func tearDown() async throws {
        if let rotation {
            // In the rotated orientation first: the representation is kept per orientation, so
            // this is the only place a comparison can see what the test changed (see `rotation`).
            // Waits for the sidebar to READ as found before rotating, and taps once more if it does
            // not: measured, a restore that rotated about a second after its tap left the landscape
            // sidebar open for the next test, although the tap had been made.
            if let asFound = rotation.sidebarExpandedAsFound, navigator.sidebarIsExpanded != asFound {
                for _ in 0..<2 where navigator.sidebarIsExpanded != asFound {
                    guard let toggle = navigator.sidebarToggleButton(timeout: 2) else { break }
                    toggle.tap()
                    let deadline = Date().addingTimeInterval(3)
                    while navigator.sidebarIsExpanded != asFound, Date() < deadline {
                        try await Task.sleep(for: .milliseconds(250))
                    }
                }
                print("[#1367] tearDown: the rotated orientation's tab sidebar is "
                      + (navigator.sidebarIsExpanded ? "expanded" : "collapsed") + ", found "
                      + (asFound ? "expanded" : "collapsed"))
            }
            XCUIDevice.shared.orientation = rotation.orientation.isValidInterfaceOrientation
                ? rotation.orientation : .portrait
            self.rotation = nil
            try await Task.sleep(for: .seconds(1))   // let the rotation settle before reading
        }
        // Restore to the BASELINE, whoever displaced it — a flag cannot say which way the
        // representation moved, and this runs after an `XCTFail` unwind that no flag set around a
        // tap survives. A short poll rather than `timeout: 0`: the toggle is briefly absent while a
        // dismissing overlay animates, and skipping the restore is how the leak used to ship.
        if navigator.sidebarIsExpanded != baselineSidebarExpanded,
           let toggle = navigator.sidebarToggleButton(timeout: 2) {
            toggle.tap()
        }
        app = nil
    }

    // MARK: - Helpers

    /// Selects a tab section by label. A thin wrapper over ``TabBarNavigator``, which resolves the
    /// control across the iPhone bottom tab bar, the iPad sidebar, and — the case this helper's own
    /// doc comment used to NAME and not handle — a floating top tab bar too narrow for five tabs,
    /// which pages Settings and Collections off screen and out of the accessibility tree entirely.
    ///
    /// That is what made `testSidebarCarriesResearcherObjectsOniPad` red on a narrow iPad, in its
    /// own setup rather than at its assertion.
    ///
    /// - Parameters:
    ///   - label: The tab's label, e.g. "Browse", "Search", "Research".
    ///   - file: Forwarded so a failure reports the caller's line.
    ///   - line: Forwarded so a failure reports the caller's line.
    @discardableResult
    private func selectSection(_ label: String,
                               file: StaticString = #filePath, line: UInt = #line) -> Bool {
        guard let destination = TabDestination(rawValue: label) else {
            XCTFail("'\(label)' is not one of MainTabView's five tabs", file: file, line: line)
            return false
        }
        return navigator.select(destination, file: file, line: line).tapped
    }

    /// Selects the Browse section. `file`/`line` are forwarded so the nine Browse call sites report
    /// their own line rather than this wrapper's.
    @discardableResult
    private func selectBrowseSection(file: StaticString = #filePath, line: UInt = #line) -> Bool {
        selectSection("Browse", file: file, line: line)
    }

    /// The OS-provided control that toggles the `.sidebarAdaptable` TabView between its
    /// leading-sidebar and floating-top-tab-bar representations. On iPadOS 26 it carries the
    /// stable accessibility identifier `ToggleSideBar` (label "Toggle sidebar" — confirmed by
    /// a live simulator run); the fuzzy label predicate remains as a fallback for OS versions
    /// that rename the identifier.
    ///
    /// **Polls until `timeout`** (#311). It must: this returns an element only once it exists, so
    /// a caller's `toggle.waitForExistence(timeout:)` is dead code — it can only ever be true, and
    /// callers who wrote one got no wait at all. A slow launch therefore returned nil immediately
    /// and the caller's `guard` threw `XCTSkip`, so both iPad obstruction scenarios reported GREEN
    /// having asserted nothing. The wait has to live here, before the nil.
    ///
    /// - Parameter timeout: How long to keep polling before giving up. Pass `0` for a single
    ///   immediate probe (`tearDown` does, where the control's absence is not a failure).
    /// - Returns: The toggle, or `nil` if it never appeared. On an iPad destination `nil` means
    ///   something is genuinely wrong — prefer failing over skipping.
    private func sidebarToggleButton(timeout: TimeInterval = 5) -> XCUIElement? {
        navigator.sidebarToggleButton(timeout: timeout)
    }

    // MARK: - 1. Tab bar does not obstruct the last browser row

    /// Scrolls the corpus / subseries browser list to the bottom and verifies that
    /// the last visible cell eventually becomes hittable (i.e. not obscured by the
    /// floating tab bar).
    ///
    /// The iOS 18 floating `TabView` bar overlaps the bottom of the `List`'s scroll
    /// content; each `swipeUp` gesture's deceleration/rubber-band animation continues
    /// briefly after the gesture itself returns control to the test, so the list's
    /// final resting position is reached over several swipes rather than after a
    /// fixed count of two. This test repeatedly swipes (with a short settle delay)
    /// until the last row is hittable, guarding against a regression where the row
    /// remains permanently obscured no matter how far the user scrolls.
    func testTabBarNotObstructingLastBrowserRow() throws {
        // The Browse tab is selected by default; confirm we are in the browser.
        selectBrowseSection()

        // #1051 B-1: the LONG list this scenario scrolls is the subseries directory now —
        // the 2a root is a short doors list that may never need to scroll at all, which
        // would let this pass without exercising the obstruction it exists to catch.
        openSubseriesDirectory()

        // The directory shows subseries groups as rows.
        // Wait for at least one cell to appear before scrolling.
        let firstCell = app.cells.firstMatch
        let appeared = firstCell.waitForExistence(timeout: 10)
        XCTAssertTrue(appeared, "Expected browser list cells to appear within 10 s")
        XCTAssertGreaterThan(app.cells.count, 0, "Expected at least one cell in the browser list")

        // Scroll toward the bottom of the list, settling briefly after each swipe,
        // until the last cell becomes hittable. XCTest's `isHittable` returns false
        // when a view is clipped or covered.
        // **Scroll the pane that OWNS the last cell, not `firstMatch`.** This oracle has now
        // been wrong-pane'd twice: `app.swipeUp()` targeted the detail pane when the corpus
        // list held the rows (the F-2 failure this comment used to record), and after #1051's
        // 2a root the DIRECTORY is the detail pane while `collectionViews.firstMatch` resolves
        // the list pane of doors — measured on iPad Pro 13-inch, the gesture scrolled the
        // doors and the directory's 1861 row never moved. Choosing the scroller by the last
        // cell's x-position is correct in every layout this tab has ever had.
        func scrollerOwningLastCell() -> XCUIElement {
            let lastX = app.cells.element(boundBy: app.cells.count - 1).frame.midX
            for index in 0..<app.collectionViews.count {
                let candidate = app.collectionViews.element(boundBy: index)
                let frame = candidate.frame
                if frame.minX <= lastX && lastX <= frame.maxX { return candidate }
            }
            return app.collectionViews.firstMatch.exists
                ? app.collectionViews.firstMatch
                : app.tables.firstMatch
        }
        var becameHittable = false
        for _ in 1...15 {
            let lastCell = app.cells.element(boundBy: app.cells.count - 1)
            if lastCell.isHittable {
                becameHittable = true
                break
            }
            let scroller = scrollerOwningLastCell()
            if scroller.exists {
                scroller.swipeUp(velocity: .fast)
            } else {
                app.swipeUp(velocity: .fast)
            }
            Thread.sleep(forTimeInterval: 0.5)
        }

        XCTAssertTrue(
            becameHittable,
            "Last browser row never became hittable after repeated scrolling — "
                + "it may be permanently obscured by the tab bar"
        )
    }

    // MARK: - 2. Breadcrumb bar does not obstruct the first row of a pushed view

    /// Navigates into a subseries (pushing a new browser level), causing the
    /// `BrowserBreadcrumbBar` to appear via `.safeAreaInset(edge: .top)`, then
    /// verifies that the first row of the pushed list is hittable.
    ///
    /// `BreadcrumbFlowLayout` sizes the bar dynamically; the `.safeAreaInset`
    /// modifier shifts the list content down by exactly the bar's natural height.
    /// This test guards against any regression where the bar's height is
    /// underreported and the first row slides beneath it.
    ///
    /// SCOPE: on a regular-width iPad `breadcrumbBarIfAppropriate` renders `EmptyView` (#238), so on
    /// an iPad destination this exercises the push but has no breadcrumb to prove innocent. It is
    /// left unskipped deliberately — the push half is still worth running there — but do not read an
    /// iPad-only green as breadcrumb coverage.
    func testBreadcrumbBarNotObstructingFirstRow() throws {
        // Ensure we are on the Browse tab.
        selectBrowseSection()

        // #1051 B-1: reach the directory first — the subseries rows moved one tap deep.
        openSubseriesDirectory()

        // Drill into a SUBSERIES — what this test's name and docstring have always described.
        //
        // `app.cells.firstMatch.tap()` used to stand here, and it was wrong twice over (2.1):
        //  - It targets the corpus list's FIRST row, which since Session 87 is the "People"
        //    cross-volume index, not a subseries. On a fresh UI-test install `PersonIndexView` has
        //    no indexed people and renders a cell-less `ContentUnavailableView`, so once #312 made
        //    the row actually tappable the old target would have started FAILING here.
        //  - It never pushed at all, which is what hid the mis-target: `CorpusView`'s rows had no
        //    `.contentShape`, so the element tap landed beside the label. The post-tap assertion
        //    below was then satisfied by the UN-pushed corpus list, and this test passed for years
        //    having asserted nothing whatsoever about the breadcrumb bar it is named for.
        let subseriesRow = corpusSubseriesRow
        XCTAssertTrue(subseriesRow.waitForExistence(timeout: 10),
                      "Expected corpus subseries rows to appear within 10 s")
        subseriesRow.tap()

        // **Sound oracle for "the level opened", in BOTH layouts.** This used to require a
        // `BackButton` and the absence of the "FRUS Corpus" bar — correct while opening a
        // subseries always *pushed*, and wrong under F-2's two-pane, where the level fills the
        // detail pane and the corpus list deliberately stays put. Asserting on the push made this
        // scenario fail the moment the layout changed; asserting that the level OPENED is the
        // thing the test actually needs, and it is true either way.
        //
        // This is the §4 rework the design called for: the oracle is re-established against the
        // new layout rather than relaxed until it passes.
        let opened: Bool
        if isTwoPaneBrowse {
            opened = detailPaneCellCount() > 0
            XCTAssertTrue(opened,
                          "Opening a subseries put nothing in the detail pane — the level did not "
                              + "open, so nothing below this measures what it claims to.")
            XCTAssertGreaterThan(listPaneCellCount(), 0,
                                 "The corpus list vanished when a subseries opened — in a two-pane "
                                     + "it must stay beside the detail (F-2).")
        } else {
            opened = app.buttons["BackButton"].waitForExistence(timeout: 10)
            XCTAssertTrue(
                opened,
                "Tapping a corpus subseries row did not push a browser level — without the push "
                    + "this test cannot see the breadcrumb bar at all (#312)"
            )
            XCTAssertFalse(
                app.navigationBars["FRUS Corpus"].exists,
                "Still at the corpus root after tapping a subseries row — no push happened"
            )
        }

        // After navigating in, the breadcrumb bar appears and a new set of rows loads.
        let pushedFirstCell = app.cells.firstMatch
        XCTAssertTrue(pushedFirstCell.waitForExistence(timeout: 5),
                      "Expected cells in the opened browser level within 5 s")

        // Scroll back to the top in case navigation defaulted to a non-zero offset. Addressed to
        // the scroll view rather than `app`, whose horizontal centre is the DETAIL pane in a
        // two-pane — the same correction the last-row scenario needed.
        let scroller = app.collectionViews.firstMatch.exists
            ? app.collectionViews.firstMatch : app.tables.firstMatch
        if scroller.exists { scroller.swipeDown(velocity: .fast) } else { app.swipeDown(velocity: .fast) }

        // The first row of the OPENED level must be hittable — not hidden under the breadcrumb
        // bar. In a two-pane that row is in the detail pane, so it is selected by position rather
        // than by `firstMatch`, which would resolve the list pane's first row instead and quietly
        // assert about the wrong column.
        let subject = isTwoPaneBrowse ? firstDetailPaneCell() : app.cells.firstMatch
        XCTAssertTrue(
            subject?.isHittable ?? false,
            "First row in the opened browser level is not hittable — it may be obscured by the "
                + "breadcrumb bar"
        )
    }

    // MARK: - Two-pane helpers (F-2)

    /// The list pane's nominal trailing edge, matching `BrowserView.listPaneWidth`.
    private var twoPaneDivider: CGFloat { 340 }

    /// Whether Browse is currently showing F-2's two-pane layout.
    ///
    /// Detected from the layout rather than from the device, because the gate is a measured
    /// container width: the same iPad is two-pane in the floating-tab-bar representation and a
    /// single column in the sidebar one, where the tab sidebar takes a column of its own.
    private var isTwoPaneBrowse: Bool {
        app.staticTexts["Choose a Subseries"].exists || detailPaneCellCount() > 0
    }

    /// Cells whose frames sit entirely left of the divider.
    private func listPaneCellCount() -> Int {
        (0..<app.cells.count).filter {
            app.cells.element(boundBy: $0).frame.maxX <= twoPaneDivider + 12
        }.count
    }

    /// Cells whose frames sit right of the divider.
    private func detailPaneCellCount() -> Int {
        (0..<app.cells.count).filter {
            app.cells.element(boundBy: $0).frame.minX >= twoPaneDivider - 12
        }.count
    }

    /// The topmost cell in the detail pane, or `nil`.
    private func firstDetailPaneCell() -> XCUIElement? {
        (0..<app.cells.count)
            .map { app.cells.element(boundBy: $0) }
            .filter { $0.frame.minX >= twoPaneDivider - 12 }
            .min { $0.frame.minY < $1.frame.minY }
    }

    // MARK: - 3. Software keyboard does not cover the citation lookup field

    /// Opens Citation Lookup from the Search tab, taps the paste-citation
    /// `TextField`, and verifies that the field remains visible (above the keyboard).
    ///
    /// `CitationLookupView` wraps its fields in a `Form`, which uses
    /// `UIScrollView`-backed keyboard avoidance on iOS — the form scrolls so the
    /// focused field stays above the keyboard. This test guards against any
    /// regression where the field is scrolled out of view or the keyboard fully
    /// covers it.
    ///
    /// Note: an earlier version of this test exercised "Activity" tab → "New
    /// Project" → name field. That flow no longer exists on iOS — the Activity tab
    /// was renamed to "Research" (Session 130) and project creation is macOS-only
    /// (`SettingsProjectsPane`). Citation Lookup exercises the same `Form`-based
    /// keyboard-avoidance mechanism and is reachable with no preconditions.
    func testKeyboardDoesNotCoverCitationLookupField() throws {
        // Navigate to the Search tab. Resolved through selectSection so this works on iPad
        // too: `app.tabBars` only matches the iPhone bottom tab bar, so hardcoding it failed
        // on every iPad destination with "Search tab bar item not found" — the
        // .sidebarAdaptable representations surface tabs as sidebar cells / top-bar buttons.
        selectSection("Search")

        // "Find by citation" lives in the "More search actions" overflow menu.
        let moreActions = app.buttons["More search actions"]
        XCTAssertTrue(
            moreActions.waitForExistence(timeout: 5),
            "More search actions toolbar button not found"
        )
        moreActions.tap()

        let citationLookupButton = app.buttons["Find by citation"]
        XCTAssertTrue(
            citationLookupButton.waitForExistence(timeout: 5),
            "Find by citation menu item not found"
        )
        citationLookupButton.tap()

        // The Citation Lookup sheet presents a Form whose first field is the
        // paste-citation text field.
        let pasteField = app.textFields.firstMatch
        let fieldAppeared = pasteField.waitForExistence(timeout: 5)
        XCTAssertTrue(fieldAppeared, "Citation paste text field did not appear in lookup sheet")

        // Tap the field to raise the software keyboard.
        pasteField.tap()

        // Allow the keyboard animation to complete.
        let keyboard = app.keyboards.firstMatch
        let keyboardAppeared = keyboard.waitForExistence(timeout: 3)
        XCTAssertTrue(keyboardAppeared, "Software keyboard did not appear after tapping citation field")

        // The field must still be hittable — Form's scroll-to-visible should have
        // moved it above the keyboard. `isHittable` fails if the element is fully
        // occluded by another view (including the keyboard).
        XCTAssertTrue(
            pasteField.isHittable,
            "Citation paste field is not hittable after keyboard appeared — keyboard may be covering it"
        )
    }

    // MARK: - 4. iPad tab-bar representations do not obstruct Browse content

    /// A Browse content row — the first corpus SUBSERIES row, resolved as the row's own `Button`.
    ///
    /// Excludes the sidebar tab rows that the `.sidebarAdaptable` sidebar representation exposes as
    /// cells: those are trivially hittable and would let an obstruction assertion pass without
    /// testing content at all.
    ///
    /// ## Why a button, and why the trailing space (2.1)
    /// This used to be `app.cells.containing(NSPredicate("label BEGINSWITH 'Subseries'"))`, which
    /// matched the section HEADER — the literal string "Subseries" — because SwiftUI exposes an
    /// inset-grouped header as a cell too, and it sorts before the rows. Measured on iPhone 17
    /// (iOS 26.3.1): the resolved element was 40.3pt tall at y=260.7, while every real subseries row
    /// is 73.7pt. So every assertion written against this query was really asserting on the header.
    ///
    /// That is the SECOND, independent reason 1.6's cell-tap drill-in never pushed — a header has no
    /// action, so no fix to the row's tap target could ever have rescued it. It is separate from the
    /// missing `.contentShape` that defeated 1.9's direct-button attempt (#312).
    ///
    /// The row's accessibility label is "Subseries <name>, <n> volumes", so `BEGINSWITH 'Subseries '`
    /// — with the trailing space — matches rows and excludes the bare header. Do not drop it.
    ///
    /// ## Why the first row, and not the fixture's (#1694)
    /// Any subseries will do here. The suites that seed the fixture volume name its subseries,
    /// because they go on to read the fixture and Browse, narrowed to downloaded volumes, lists a
    /// real volume's later subseries first. This suite seeds no volume, its scenarios do not depend
    /// on which subseries they open, and it does not narrow Browse, so the simulator's volumes do
    /// not change which row comes first.
    private var corpusSubseriesRow: XCUIElement {
        // Built fresh on each access — see `sidebarToggleButton` for the Swift 6 "sending" hazard a
        // hoisted NSPredicate creates in this nonisolated context.
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Subseries '")).firstMatch
    }

    /// Opens the subseries directory from the Browse root (#1051 B-1, root direction 2a).
    ///
    /// The subseries list is no longer the corpus root's content — it lives one tap deep
    /// behind the root's "Subseries" tile. Every scenario that asserts on
    /// `corpusSubseriesRow` calls this first, right after selecting the Browse tab; the
    /// rows keep their exact "Subseries <name>, <n> volumes" labels at the new depth, so
    /// nothing else about those assertions changes. In the two-pane layout the tile lives
    /// in the persistent list pane and the directory renders in the detail pane; in the
    /// stack layout it is an ordinary push (so a BackButton exists from here on — the
    /// deeper drill assertions rely on the level-specific oracles, e.g. "Add Tag Filter",
    /// not on BackButton appearance alone).
    @discardableResult
    private func openSubseriesDirectory(timeout: TimeInterval = 10) -> Bool {
        let tile = app.buttons["browse.root.subseriesTile"].firstMatch
        guard tile.waitForExistence(timeout: timeout) else {
            XCTFail("The Browse root's Subseries tile did not appear within \(Int(timeout))s — "
                    + "the subseries directory (and every subseries-row assertion) is unreachable")
            return false
        }
        tile.tap()
        return corpusSubseriesRow.waitForExistence(timeout: timeout)
    }

    /// On iPad the tabs render via `.tabViewStyle(.sidebarAdaptable)`, which the user can
    /// toggle between a leading sidebar and a floating top tab bar. In the top-tab-bar
    /// representation a `NavigationSplitView` nested inside the TabView mis-computed the
    /// Browse detail column's top safe area and overlaid content that could not be scrolled
    /// into view (#238).
    ///
    /// The representation is system-persisted per install, the OS toggle is direction-blind
    /// (one control, no state readback), and a fresh install can launch in EITHER
    /// representation — so rather than assuming which mode a single tap lands in, this test
    /// asserts content hittability in the launch representation, toggles, and asserts again
    /// in the other representation. Both modes are always exercised regardless of persisted
    /// state, so a leaked representation from an aborted earlier run cannot green-light the
    /// buggy mode.
    ///
    /// The sidebar toggle is an OS-provided control (`ToggleSideBar` on iPadOS 26); the test
    /// **skips gracefully** (`XCTSkip`) when it cannot be located rather than failing on an
    /// iPadOS version where the affordance moved. It restores the representation in
    /// `tearDown`. iPhone destinations skip (no sidebar representation exists).
    func testBothTabBarRepresentationsDoNotObstructBrowseContent() throws {
        #if canImport(UIKit)
        try XCTSkipUnless(
            UIDevice.current.userInterfaceIdiom == .pad,
            "iPad-only: exercises the .sidebarAdaptable representations"
        )
        #else
        throw XCTSkip("iPad-only test")
        #endif

        // Fails rather than skips (#311). Execution only reaches here on an iPad destination, so
        // the toggle is required to exist — and this used to XCTSkip, which reports GREEN. The
        // wait now lives inside the helper; the `waitForExistence` that stood here was dead code
        // against an element the helper only returns once it exists.
        guard let toggle = sidebarToggleButton() else {
            XCTFail("Could not locate the system sidebar/tab-bar toggle on this iPad destination "
                    + "after polling 5s — this scenario cannot exercise both .sidebarAdaptable "
                    + "representations without it (#238/#272 regression net is not running)")
            return
        }

        // Representation A — whatever the install launched in.
        selectBrowseSection()
        // #1051 B-1: reach the directory — the subseries rows moved one tap deep. The
        // representation toggle below happens with the directory open, and navigation
        // state survives it, so no re-drill is needed for representation B.
        openSubseriesDirectory()
        XCTAssertTrue(
            corpusSubseriesRow.waitForExistence(timeout: 10),
            "Corpus subseries rows did not appear in the launch representation"
        )
        // Detail level BEFORE the swipe — same ordering constraint scenario 5 documents (1.7): an
        // immediately-preceding swipe stops the row tap driving the push.
        assertBrowseDetailPushesUnobstructed("launch representation")
        app.swipeDown(velocity: .fast) // ensure we are scrolled to the top
        XCTAssertTrue(
            corpusSubseriesRow.isHittable,
            "First subseries row is not hittable in the launch tab-bar representation — "
                + "chrome may be overlaying content (#238)"
        )

        // Representation B — toggle (sidebar ⇄ floating top tab bar) and re-assert. The bug
        // is transition-sensitive — the size class stays .regular, so Browse never
        // re-evaluates its layout on the switch. Log the matched control for diagnosis.
        print("[UIObstructionTests] Tapping representation toggle: label='\(toggle.label)' id='\(toggle.identifier)'")
        toggle.tap()
        Thread.sleep(forTimeInterval: 0.7)

        XCTAssertTrue(
            corpusSubseriesRow.waitForExistence(timeout: 10),
            "Corpus subseries rows did not appear after toggling the tab-bar representation"
        )
        app.swipeDown(velocity: .fast)
        XCTAssertTrue(
            corpusSubseriesRow.isHittable,
            "First subseries row is not hittable after toggling the tab-bar representation — "
                + "chrome may be overlaying content (#238)"
        )

        // NO drill-in in representation B — the ordering constraint 1.7 measured for scenario 5
        // applies here too: representation A's `swipeDown` above precedes any tap we could make
        // now, and a swipe defeats the tap that drives the push. The drill-in therefore lives in
        // representation A only, exactly as scenario 5's does. Not an app defect; a harness quirk.
        //
        // RESOLVED — the pushed-level gap this comment block used to document is closed (2.1).
        // Kept in outline because the diagnosis was wrong three times, and because the reason it
        // stayed wrong is more instructive than the answer: there were TWO defects, and each round
        // found one, explained the whole symptom with it, and stopped.
        //   1.6 removed the original drill-in for a good reason (`app.cells.firstMatch` matched the
        //       un-pushed list, so it passed without navigating) and then added a bad one: that an
        //       XCUITest tap on a List row's cell "does not activate the Button inside it". What it
        //       had actually tapped was the section HEADER — the old `corpusContentCell` predicate
        //       `label BEGINSWITH 'Subseries'` matched the header text, which SwiftUI also exposes
        //       as a cell. No app change could ever have made that tap push.
        //   1.9 re-measured on iPad Pro 13-inch (M5) and correctly found that neither the cell tap
        //       nor the row's `Button` element pushes — two runs, two different causes, read as one.
        //       It hardened the wrong explanation into a structural claim (`Button` +
        //       `.buttonStyle(.plain)` vs `ResearchView`'s `NavigationLink(value:)`) and a permanent
        //       gap on #312. The `NavigationLink` contrast is a coincidence: those rows fill their
        //       cell, so their centre is live.
        //   #486 found the second cause while doing something else: raw touch injection on iPhone 17
        //       Pro (iOS 26.5) showed `CorpusView`'s rows had no `.contentShape`, so only the
        //       label's glyphs were hit-testable. A row is ~370pt wide and "People" is ~65pt of it,
        //       so a centred tap — an element tap's landing point — fell in dead space. That is what
        //       defeated 1.9's direct-`Button` run.
        //   #312 fixed both: `.frame(maxWidth: .infinity)` + `.contentShape(Rectangle())` on the row
        //       labels (a real UX defect — most of every Browse row was dead to a finger, not just
        //       to the harness), and the query, which now resolves a row instead of the header.
        //       Measured on iPhone 17 (iOS 26.3.1) after the app fix: tapping the header cell still
        //       does not push (`back=false`, nav bar still "FRUS Corpus"), while a plain element tap
        //       on the row's `Button` does (`back=true`). Two fixes, two independent effects.
        //
        // The lesson, since it survived three investigations that each re-derived the wrong answer:
        // a tap that does nothing is evidence about WHICH element you resolved and WHERE the tap
        // landed, before it is evidence about the driver. "The harness cannot do this" is the most
        // expensive conclusion available and needs the most evidence, not the least — and one
        // confirmed cause is not a reason to stop looking for a second.
    }

    /// Drills into a corpus subseries and asserts the **pushed Browse level** appears and is not
    /// overlaid by the iPad tab-bar chrome. Scenario 4's counterpart to
    /// `assertResearchDetailPushesUnobstructed`, and the coverage 1.6/1.9 removed (see 2.1).
    ///
    /// Oracle: `BackButton` plus the disappearance of the "FRUS Corpus" navigation bar. Both are
    /// needed. The first alone can be satisfied by chrome the sidebar representation happens to
    /// expose; the second alone would pass if the whole Browse tab failed to render. Together they
    /// say "we left the corpus root and landed somewhere with a back button", which is the claim.
    /// This is precisely the oracle 1.9's notes specified — it was never the weak link.
    ///
    /// Call this BEFORE any swipe on the root list (1.7's ordering finding, which holds for both
    /// scenarios). Pops back so the caller resumes at the corpus root.
    private func assertBrowseDetailPushesUnobstructed(_ context: String) {
        corpusSubseriesRow.tap()

        // **The opening oracle is layout-aware; the #238 assertions below are not, and must not
        // be.** This required a `BackButton` plus the loss of the "FRUS Corpus" bar — a correct
        // oracle while opening a subseries always PUSHED, and wrong under F-2's two-pane, where
        // the level fills the detail pane and the corpus list deliberately stays. What the
        // scenario is actually for — that a level's top chrome and top control are reachable and
        // not overlaid by the floating tab bar — is unchanged, so only the "did it open" question
        // is rewritten (design §4).
        let twoPane = isTwoPaneBrowse
        if twoPane {
            guard detailPaneCellCount() > 0 else {
                XCTFail("Opening a corpus subseries put nothing in the detail pane (\(context)) — "
                        + "check the row's tap target before concluding anything about XCUITest; "
                        + "that mistake cost three investigations (#312)")
                return
            }
            XCTAssertGreaterThan(listPaneCellCount(), 0,
                                 "The corpus list vanished when a subseries opened (\(context)) — "
                                     + "in a two-pane it must stay beside the detail (F-2)")
        } else {
            guard app.buttons["BackButton"].waitForExistence(timeout: 10) else {
                XCTFail("Tapping a corpus subseries row did not push the subseries level (\(context)) — "
                        + "if this is failing again, check the row's tap target before concluding "
                        + "anything about XCUITest; that mistake cost three investigations (#312)")
                return
            }
            XCTAssertFalse(
                app.navigationBars["FRUS Corpus"].exists,
                "A back button appeared but the navigation bar is still 'FRUS Corpus' (\(context)) — "
                    + "no push happened and the oracle is being satisfied by other chrome"
            )
        }

        // The pushed level's own top chrome must be reachable — the #238 assertion one level
        // deeper than the root-only version could reach.
        let detailBar = app.navigationBars.firstMatch
        XCTAssertTrue(detailBar.waitForExistence(timeout: 5),
                      "The pushed subseries level has no navigation bar (\(context))")
        XCTAssertTrue(
            detailBar.isHittable,
            "The pushed subseries level's navigation bar is not hittable (\(context)) — the "
                + "floating top tab bar may be overlaying the detail column's top safe area (#238)"
        )

        // ...and so must a real control near the TOP of the pushed list, which is where a
        // mis-computed top safe area does its damage. `SubseriesView`'s tag-filter bar renders
        // "Add Tag Filter" unconditionally, so this holds with no seeded data — deliberately NOT
        // `app.cells.firstMatch`, which in the sidebar representation matches the tab rows and
        // would pass without touching Browse content at all (the trap 1.6 fell into).
        let addTagFilter = app.buttons["Add Tag Filter"]
        XCTAssertTrue(addTagFilter.waitForExistence(timeout: 5),
                      "The pushed subseries level's tag-filter bar did not appear (\(context))")
        XCTAssertTrue(
            addTagFilter.isHittable,
            "The pushed subseries level's 'Add Tag Filter' control is not hittable (\(context)) — "
                + "chrome may be overlaying content one level below the corpus root (#238)"
        )

        // Reset for the caller. "In a two-pane there is nothing to pop" stopped being true
        // with #1051's 2a root: the subseries rows live in the DETAIL pane (the directory)
        // now, not the persistent list pane, and this drill just replaced the directory with
        // the subseries level — measured on iPad Pro 13-inch, the caller's next
        // `corpusSubseriesRow` assertion then resolved nothing. The detail pane's own F-2
        // Back control returns it to the directory. (The outer stack has no pushed level in
        // the two-pane, so plain "Back" cannot match a system nav-bar button here.)
        if !twoPane {
            app.buttons["BackButton"].tap()
        } else {
            let detailBack = app.buttons["Back"].firstMatch
            if detailBack.exists, detailBack.isHittable { detailBack.tap() }
        }
        Thread.sleep(forTimeInterval: 0.5)
    }

    // MARK: - 5. iPad tab-bar representations do not obstruct Research content

    /// A Research **content** row — the synthetic "All Research Documents" entry, which
    /// `ResearchView`'s sidebar always emits regardless of how much user data exists, so this
    /// asserts on real content on a fresh install.
    ///
    /// As with `corpusSubseriesRow`, this deliberately does NOT use `app.cells.firstMatch`: the
    /// `.sidebarAdaptable` sidebar representation exposes the tab rows themselves as cells, and
    /// those are trivially hittable — an obstruction assertion against them would pass without
    /// testing content at all.
    private var researchContentCell: XCUIElement {
        app.cells.containing(
            NSPredicate(format: "label BEGINSWITH 'All Research Documents'")).firstMatch
    }

    /// Asserts the Research tab launched at its category-list root rather than auto-pushed one
    /// level deep into a document list.
    ///
    /// The oracle is verified; the hazard it guards is latent. That distinction is deliberate.
    ///
    /// #272 flattened iOS Research to a `NavigationStack` whose path *projects* `selectedItem`,
    /// so a non-nil default asks the stack to launch already pushed, stranding the category list
    /// behind a Back button. `ResearchView` defaults to `nil` on iOS to foreclose that.
    ///
    /// What this does NOT do is fail when that default is re-unified: measured on iPad Pro
    /// 13-inch (M5) at dd16bd7, `.allNotes` on iOS still launches at the root, because SwiftUI
    /// discards the initial path element. So this gates a latent hazard activating — it does not
    /// reproduce a live bug. Do NOT upgrade this comment to "catches the regression" without
    /// re-measuring: a8b20ca recorded that stronger claim and it does not reproduce.
    ///
    /// The oracle itself IS sound, probed in both states: at the category root there is no
    /// back-ish button at all; pushed, one surfaces as `[BackButton|Research]`. If the hazard
    /// ever activates, this fails.
    ///
    /// Replaces the former `popToResearchRoot()`, which tapped Back to work around the auto-push
    /// it presumed — and in doing so navigated away from the detail column before every
    /// assertion, leaving scenario 5 asserting only on the stack root. Since there is no
    /// auto-push, that helper was also a silent no-op: its `waitForExistence` never matched.
    private func assertResearchLaunchedAtCategoryRoot(_ context: String) {
        XCTAssertFalse(
            app.buttons["BackButton"].waitForExistence(timeout: 2),
            "Research launched auto-pushed into a document list instead of at its category root "
                + "(\(context)) — ResearchView.selectedItem must default to nil on iOS, since "
                + "researchNavigationPath projects it into the NavigationStack path (#272)"
        )
    }

    /// Drills into "All Research Documents" and asserts the **pushed detail level** — the column
    /// #272 is actually about — appears and is not overlaid by the floating tab bar.
    ///
    /// Oracle: `app.navigationBars["All Research Documents"]`, which exists only once the detail
    /// is pushed. This is the sound oracle e403faf identified but did not adopt; the oracle it
    /// removed (`app.staticTexts["All Research Documents"]`) was vacuous because the stack root's
    /// own row renders that identical string, so it matched before any tap.
    ///
    /// Call this BEFORE any swipe on the root list. An immediately-preceding swipe stops the row
    /// tap from driving the push (a harness quirk e403faf measured; an instrumented probe without
    /// the swipe pushes reliably). Ordering is therefore load-bearing, not incidental.
    ///
    /// SCOPE — read before trusting this as full #272 coverage: it gates the push and the detail's
    /// top chrome, NOT the obstruction of detail *content*. On a fresh install the document list
    /// is legitimately empty and renders a *centered* `ContentUnavailableView`, so there is no
    /// top-anchored content for the mis-computed safe area to hide. Closing that gap needs seeded
    /// research data (tracked separately) — do not claim content-level coverage until it exists.
    private func assertResearchDetailPushesUnobstructed(_ context: String) {
        // The two-pane placeholder, present only before a category is chosen — and only in the
        // two-pane layout, which makes it both the layout probe and the "did it open" oracle.
        let placeholder = app.staticTexts["Select a category"]
        let twoPane = placeholder.exists

        researchContentCell.tap()

        // **The opening oracle is layout-aware; the #272 assertion below is not.** This required
        // a pushed "All Research Documents" navigation bar — correct while choosing a category
        // always PUSHED, and wrong under F-2's two-pane, where the category fills the detail pane
        // and the single outer bar keeps the tab's own title. What the scenario is for — the
        // detail's top chrome not being overlaid by the floating top tab bar — is unchanged.
        let detailBar: XCUIElement
        if twoPane {
            // The placeholder is replaced by the chosen category's content. Asserting its
            // DISAPPEARANCE avoids depending on the empty document list's copy, which this
            // helper's own scope note explains is legitimately empty on a fresh install.
            let opened = !placeholder.waitForExistence(timeout: 3) || !placeholder.exists
            guard opened else {
                XCTFail("Choosing 'All Research Documents' left the detail pane on its placeholder "
                        + "(\(context)) — the category did not open")
                return
            }
            detailBar = app.navigationBars.firstMatch
        } else {
            let pushed = app.navigationBars["All Research Documents"]
            guard pushed.waitForExistence(timeout: 10) else {
                XCTFail("Tapping 'All Research Documents' did not push the document list (\(context))")
                return
            }
            detailBar = pushed
        }

        // Over two panes the bar is inline (#2244, L136), 54 points high, and the floating tab bar stands over its middle,
        // where `isHittable` asks. The system puts it there, and the bar holds nothing under it, so the bar can't say
        // whether anything is covered. There the seeded row says it, below, by where it begins (R14).
        if !twoPane {
            XCTAssertTrue(
                detailBar.isHittable,
                "The opened document list's navigation bar is not hittable (\(context)) — the "
                    + "floating top tab bar may be overlaying the detail column's top safe area (#272)"
            )
        }

        // #312: the CONTENT gate the scope note above withheld until seeded data existed. When
        // the launch seeded a research note, the opened list has a top-anchored row — exactly
        // what a mis-computed top safe area hides — and that row must be hittable. Gated on the
        // seed key so an unseeded run keeps its honest chrome-only scope rather than failing on
        // an empty list's centered placeholder.
        if app.launchEnvironment["FRUS_UI_TEST_SEED_NOTE"] == "1" {
            let seededRow = app.staticTexts["UI Test Research Note"].firstMatch
            XCTAssertTrue(seededRow.waitForExistence(timeout: 5),
                "The seeded research note is not in the opened list (\(context)) - either the "
                + "seeder did not run or the list did not load; fix that before reading the "
                + "hittability assert as coverage.")
            if seededRow.exists {
                XCTAssertTrue(seededRow.isHittable,
                    "The seeded top-anchored row exists but is not hittable (\(context)) - the "
                    + "floating top tab bar is overlaying the detail column's CONTENT, which is "
                    + "#272's original defect and was previously ungated (#312 gap 1).")
                if twoPane {
                    // The whole row, whose last line is the note's words: its first could be covered with those in view.
                    let row = app.cells.containing(.staticText, identifier: "UI Test Research Note").firstMatch.frame
                    let bar = detailBar.frame
                    XCTAssertGreaterThanOrEqual(row.minY, bar.maxY - 1,
                        "The opened list's first row begins at \(row.minY), under the bar, which ends at "
                        + "\(bar.maxY) (\(context)) - the top chrome covers the detail column's content (#272)")
                }
            }
        }

        // Reset. In a two-pane there is nothing to pop — the category list is on screen
        // throughout — so the selection is cleared by choosing nothing rather than by going back.
        let back = app.buttons["BackButton"]
        if !twoPane, back.waitForExistence(timeout: 3) {
            back.tap()
            Thread.sleep(forTimeInterval: 0.5)
        }
    }

    /// Scenario 4's counterpart for the Research tab (#272 — the #238 class of bug).
    ///
    /// `ResearchView` nested a `NavigationSplitView` inside the `.sidebarAdaptable` TabView, so
    /// in the collapsed floating-top-tab-bar representation the detail column mis-computed its
    /// top safe area and overlaid content that could not be scrolled into view. iOS now
    /// flattens Research to a `NavigationStack` (category list as the stack root, document list
    /// pushed on selection), mirroring BrowserView's fix.
    ///
    /// Same rationale as scenario 4: the representation is system-persisted and the OS toggle is
    /// direction-blind, so this asserts in the launch representation, toggles, and asserts again
    /// — both modes are exercised whichever one the install launched in. iPad-only; restores the
    /// representation in `tearDown`.
    func testBothTabBarRepresentationsDoNotObstructResearchContent() throws {
        #if canImport(UIKit)
        try XCTSkipUnless(
            UIDevice.current.userInterfaceIdiom == .pad,
            "iPad-only: exercises the .sidebarAdaptable representations"
        )
        #else
        throw XCTSkip("iPad-only test")
        #endif

        // Fails rather than skips (#311). Execution only reaches here on an iPad destination, so
        // the toggle is required to exist — and this used to XCTSkip, which reports GREEN. The
        // wait now lives inside the helper; the `waitForExistence` that stood here was dead code
        // against an element the helper only returns once it exists.
        guard let toggle = sidebarToggleButton() else {
            XCTFail("Could not locate the system sidebar/tab-bar toggle on this iPad destination "
                    + "after polling 5s — this scenario cannot exercise both .sidebarAdaptable "
                    + "representations without it (#238/#272 regression net is not running)")
            return
        }

        // Representation A — whatever the install launched in.
        selectSection("Research")
        XCTAssertTrue(
            researchContentCell.waitForExistence(timeout: 10),
            "Research category rows did not appear in the launch representation"
        )
        assertResearchLaunchedAtCategoryRoot("launch representation")
        // Detail level BEFORE the swipe — the swipe would stop the tap driving the push.
        assertResearchDetailPushesUnobstructed("launch representation")
        app.swipeDown(velocity: .fast) // ensure we are scrolled to the top
        XCTAssertTrue(
            researchContentCell.isHittable,
            "'All Research Documents' row is not hittable in the launch tab-bar representation — "
                + "chrome may be overlaying content (#272)"
        )

        // Representation B — toggle and re-assert. The bug is transition-sensitive: the size
        // class stays .regular, so the tab's content never re-evaluates its layout on the switch.
        print("[UIObstructionTests] Tapping representation toggle: label='\(toggle.label)' id='\(toggle.identifier)'")
        toggle.tap()
        Thread.sleep(forTimeInterval: 0.7)

        // Do NOT re-select the tab here. The tab selection survives the representation switch
        // (Research stays `Selected`), and in the sidebar representation `app.buttons["Research"]`
        // does not exist — so selectSection would fall through to the sidebar's "Research" tab
        // CELL, and tapping that collapses the sidebar straight back to the floating top tab bar.
        // Both blocks would then assert the SAME representation and the sidebar would never be
        // tested. Scenario 4 does not re-select for exactly this reason.
        XCTAssertTrue(
            researchContentCell.waitForExistence(timeout: 10),
            "Research category rows did not appear after toggling the tab-bar representation"
        )
        // No drill-in here — MEASURED, not assumed. The row tap will not drive the push once a
        // swipe has preceded it (representation A's swipeDown, above), which is exactly the quirk
        // e403faf hit; a run with the drill-in here fails on "did not push the document list".
        // Ordering it first works in representation A only, so that is where it lives.
        app.swipeDown(velocity: .fast)
        XCTAssertTrue(
            researchContentCell.isHittable,
            "'All Research Documents' row is not hittable after toggling the tab-bar "
                + "representation — chrome may be overlaying content (#272)"
        )

        // COVERAGE LEDGER for #272 — what this scenario proves, and what it still does not.
        // Every line below was measured on iPad Pro 13-inch (M5), not reasoned about.
        //
        // GATED: the root list is unobstructed in BOTH representations; tapping a category
        // actually pushes the detail, and the pushed detail's top chrome is hittable — in the
        // LAUNCH representation. Plus the tab launches at its category root, which guards a
        // latent hazard (see assertResearchLaunchedAtCategoryRoot) rather than a live bug: an
        // A/B run proved `.allNotes` vs nil on iOS are indistinguishable at launch, so that
        // assertion does NOT discriminate the ResearchView default. Claim it as nothing more.
        //
        // GATED SINCE #312: obstruction of detail CONTENT, in the launch representation. The
        // suite now launches with FRUS_UI_TEST_SEED_NOTE=1, `UITestResearchSeeder` puts one
        // research note in the store, and the drill-in helper asserts that top-anchored row is
        // hittable — the exact thing a mis-computed top safe area hides, which no assertion
        // over an empty list could see. Verified live on iPad Pro 13-inch (M5): the pass
        // requires the seeded row to exist AND be hittable, so it cannot pass vacuously.
        //
        // NOT GATED, one remaining gap, which should not be claimed as covered:
        //   The detail push (and therefore the content gate) in the TOGGLED representation —
        //   blocked by the harness quirk noted above (a preceding swipe defeats the tap), not by
        //   any app defect. The known route is a relaunch after the toggle (the representation
        //   is system-persisted per install); nobody has built that yet.
        //
        // History worth keeping: e403faf removed the original drill-in because its oracle
        // (`app.staticTexts["All Research Documents"]`) was vacuous — the stack root's own row
        // renders that same string, so it matched before the tap. That removal was locally right,
        // but it left the scenario asserting only on the root: the pre-fix SIDEBAR column, while
        // #272's bug lives in the DETAIL column. The repair above adopts e403faf's own suggested
        // oracle (`app.navigationBars[...]`) and adds the ordering its notes implied — drill in
        // BEFORE the swipe — which is what makes the launch-representation push reliable.
    }

    // MARK: - 6. The "Working on:" project banner does not obstruct the navigation bar (#486)

    /// The research question given to the project this scenario creates. Distinctive enough that
    /// the banner it produces cannot be confused with any other static text on screen.
    private static let bannerQuestion = "Berlin crisis cable traffic"

    /// The name of the project this scenario creates.
    private static let bannerProjectName = "Banner Obstruction Fixture"

    /// The `WorkingOnBanner` element, matched by the literal prefix it renders.
    ///
    /// Deliberately a `staticTexts` **label** match rather than an identifier: the banner is
    /// production UI with no test hook, and adding one would let the test pass against a banner
    /// that renders nothing.
    private var workingOnBanner: XCUIElement {
        // Built fresh on each access — see `sidebarToggleButton` for why a hoisted NSPredicate
        // is a Swift 6 "sending" hazard in this nonisolated context.
        app.staticTexts.matching(
            NSPredicate(format: "label BEGINSWITH 'Working on:'")).firstMatch
    }

    /// Taps the first control carrying `label`, resolving across the representations a SwiftUI
    /// `List` row can take (button, cell, or a cell containing the labelled text).
    ///
    /// - Returns: `true` if something was tapped.
    @discardableResult
    private func tapRow(_ label: String, timeout: TimeInterval = 5) -> Bool {
        if tapRowWithoutScrolling(label, timeout: timeout) { return true }

        // Not on screen is not the same as not present. A `List` is lazy: a row below the
        // fold has not been materialised, so every query legitimately reports non-existence
        // and `waitForExistence` — which never scrolls — waits the full timeout for something
        // that cannot appear on its own.
        //
        // This is exactly how `testWorkingOnBannerDoesNotObstructBrowseNavigationBar` began
        // failing: accumulated fixture projects pushed "New Project…" below the fold, and the
        // failure read as "the row is missing" rather than "the list is long".
        guard let scroller = firstScrollContainer else { return false }
        for _ in 0..<6 {
            scroller.swipeUp()
            if tapRowWithoutScrolling(label, timeout: 0.5) { return true }
        }
        return false
    }

    /// One pass of the four query shapes, with no scrolling.
    private func tapRowWithoutScrolling(_ label: String, timeout: TimeInterval) -> Bool {
        let candidates = [
            app.buttons[label].firstMatch,
            app.cells[label].firstMatch,
            app.cells.containing(NSPredicate(format: "label CONTAINS[c] %@", label)).firstMatch,
            app.staticTexts[label].firstMatch,
        ]
        for control in candidates where control.waitForExistence(timeout: timeout) {
            control.tap()
            return true
        }
        return false
    }

    /// The scrollable container to swipe when a row is below the fold.
    private var firstScrollContainer: XCUIElement? {
        for candidate in [app.collectionViews.firstMatch, app.tables.firstMatch,
                          app.scrollViews.firstMatch] where candidate.exists {
            return candidate
        }
        return nil
    }

    /// Creates a project with a **non-blank research question** and leaves it active, which is the
    /// only state in which `WorkingOnBanner` renders anything.
    ///
    /// Under `FRUS_UI_TEST_MODE` onboarding is bypassed and no project exists, so the banner is
    /// invisible on a fresh install and an obstruction assertion would be vacuous. The create
    /// branch of `ProjectEditorView.saveProject()` assigns `appState.activeProjectId`, so saving is
    /// also what makes the new project active.
    ///
    /// The UI-test store has been in memory since #555 (`makeEphemeralContainer`), so no project
    /// survives from an earlier run; this still returns early when the banner is already on screen,
    /// which keeps it safe to call twice in one launch. Creating a redundant second project would also trip the one-time
    /// second-project nudge alert (`SecondProjectNudgeModifier`) and block every later step.
    private func ensureActiveProjectWithResearchQuestion() throws {
        selectBrowseSection()
        if workingOnBanner.waitForExistence(timeout: 3) { return }

        selectSection("Settings")
        XCTAssertTrue(tapRow("Projects", timeout: 10),
                      "Could not find the Projects row in the Settings list")
        XCTAssertTrue(tapRow("New Project…", timeout: 10),
                      "Could not find the 'New Project…' row in the Projects pane")

        let nameField = app.textFields["Project name"]
        guard nameField.waitForExistence(timeout: 10) else {
            throw XCTSkip("Project editor's name field did not appear — cannot stage the banner")
        }
        nameField.tap()
        nameField.typeText(Self.bannerProjectName)

        let questionField = app.textViews["Research question"]
        XCTAssertTrue(questionField.waitForExistence(timeout: 5),
                      "Project editor's research-question editor did not appear")
        questionField.tap()
        questionField.typeText(Self.bannerQuestion)

        let save = app.buttons["Save"]
        XCTAssertTrue(save.waitForExistence(timeout: 5), "Project editor's Save button did not appear")
        save.tap()
        Thread.sleep(forTimeInterval: 0.7)
    }

    /// The "Working on: <research question>" banner must sit **below** the Browse navigation bar,
    /// not on top of it (#486).
    ///
    /// `BrowserTabView` applied the banner as a top `.safeAreaInset` to `BrowserView()` — from
    /// OUTSIDE its `NavigationStack`. A top inset applied to a navigation container does not push
    /// its bar down: SwiftUI composites the inset into the same top chrome band and draws it over
    /// the bar, so on iPhone the banner sliced the back chevron, the title, and the trailing
    /// toolbar items at every Browse depth. The fix moves the inset inside the stack.
    ///
    /// ## Why this is a new shape of assertion
    /// Scenarios 1–5 all assert that a **list cell** is hittable. Not one of them ever touched a
    /// navigation-bar control — which is precisely why #486 shipped through a suite named for
    /// obstruction. This asserts on the bar itself, two ways:
    ///
    ///  1. **Geometry** — the banner's frame must not intersect the navigation bar's frame. This is
    ///     the load-bearing oracle, and the ONLY one measured to discriminate the bug. Against the
    ///     pre-fix build it fails with `banner.minY = 66.5` inside a bar spanning 62…168.
    ///  2. **Hittability** — the Browse root's trailing "Analysis Tools" menu button must be
    ///     hittable, and so must the Back button one level down. Keep these, but do NOT rely on
    ///     them: measured against the pre-fix build with the order reversed, `isHittable` on
    ///     "Analysis Tools" returned **true while the banner was drawn across the bar** — a
    ///     non-interactive `Text` over a `.bar` material does not defeat SwiftUI's hit-testing, so
    ///     a hittability-only version of this scenario would have been a false green. They cover a
    ///     louder failure (chrome that genuinely swallows taps); geometry covers #486 itself.
    ///
    /// iPhone-scoped: its second half pushes a level and reads the Back button, which a wide iPad's
    /// two columns don't have there. The iPad's line is scenario 6b's.
    func testWorkingOnBannerDoesNotObstructBrowseNavigationBar() throws {
        #if canImport(UIKit)
        try XCTSkipUnless(
            UIDevice.current.userInterfaceIdiom == .phone,
            "iPhone-only: it reads the Back button of a pushed level, and scenario 6b reads an iPad's line"
        )
        #else
        throw XCTSkip("iPhone-only test")
        #endif

        try ensureActiveProjectWithResearchQuestion()

        // --- Browse ROOT (large title; three trailing toolbar items in the bar row) ---
        selectBrowseSection()
        XCTAssertTrue(workingOnBanner.waitForExistence(timeout: 10),
                      "The 'Working on:' banner never appeared with an active project that has a "
                          + "research question — this scenario cannot assert obstruction without it")

        let rootBar = app.navigationBars.firstMatch
        XCTAssertTrue(rootBar.waitForExistence(timeout: 5), "Browse navigation bar not found")
        assertBannerClearsNavigationBar(rootBar, context: "Browse root")

        let analysisMenu = app.buttons["Analysis Tools"]
        XCTAssertTrue(analysisMenu.waitForExistence(timeout: 5),
                      "The Browse root's 'Analysis Tools' toolbar button was not found")
        XCTAssertTrue(
            analysisMenu.isHittable,
            "The Browse root's 'Analysis Tools' toolbar button is not hittable while the "
                + "'Working on:' banner is displayed — the banner may be drawn over the "
                + "navigation bar (#486)"
        )

        // --- A PUSHED level (inline title; back chevron + title share one bar row) ---
        // This is where #486 was ugliest: with an inline title the bar is a single row, so the
        // banner sliced the back chevron, the title, and the trailing rail toggle at once.
        //
        // A plain element tap drives the push. It did not always: this line used to be a coordinate
        // tap at `dx: 0.22`, because `CorpusView`'s rows had no `.contentShape` and only the label's
        // ~65pt of glyphs were hit-testable — a centred tap (which is where an element tap lands)
        // fell in dead space. #312 made both row types full-width targets, so the workaround is gone
        // rather than left in place to hide the fix. If this ever stops pushing, check the row's tap
        // target first — see the note at the end of scenario 4 for why that ordering matters.
        let peopleRow = app.cells.containing(
            NSPredicate(format: "label CONTAINS[c] 'Browse people mentioned'")).firstMatch
        XCTAssertTrue(peopleRow.waitForExistence(timeout: 10),
                      "The corpus 'People' row did not appear")
        peopleRow.tap()

        let back = app.buttons["BackButton"]
        XCTAssertTrue(back.waitForExistence(timeout: 10),
                      "Tapping the corpus 'People' row did not push a browse level — this "
                          + "scenario's pushed-level half cannot run without it")

        XCTAssertTrue(workingOnBanner.waitForExistence(timeout: 5),
                      "The 'Working on:' banner is missing at a pushed Browse level — it must be "
                          + "present at every depth (#377 Phase 5)")
        let pushedBar = app.navigationBars.firstMatch
        assertBannerClearsNavigationBar(pushedBar, context: "pushed Browse level")
        XCTAssertTrue(
            back.isHittable,
            "The Back button is not hittable at a pushed Browse level while the 'Working on:' "
                + "banner is displayed — the banner may be drawn over the navigation bar (#486)"
        )
    }

    // MARK: - Scenario 6b · an iPad has the line however its tabs are drawn (row L200)

    /// On an iPad the project's question is one line under the bar, in Browse and in Search, with the tabs in the sidebar and
    /// with them floating.
    ///
    /// ## What this caught
    /// Until row L200 a wide iPad had the question as the navigation bar's subtitle. While the tabs float over the bar iPadOS draws
    /// no title and no subtitle on Search, on Browse's first page or on its lists (#1430), so none of them said what the project
    /// was about there. The owner chose a line, as an iPhone has (answer 1087).
    ///
    /// ## The oracles
    /// - **One line.** Browse's two columns could each draw their own, and the levels carry one for the single column.
    /// - **Under the bar, and under the floating tabs.** A top inset outside the stack is drawn over the bar (#486), and the
    ///   breadcrumb's was once beneath the floating tabs (#238).
    /// - **Its words can be read where it stands,** so nothing is drawn over it. A picture says so and not `isHittable`: with a row
    ///   of the list under the line XCTest calls it not hittable, though nothing is over it and the app's own accessibility
    ///   answers there with the line (an iPad mini and an iPhone 17, 2027-01-01).
    /// - **A finger on it opens nothing.** A button of Browse's list, scrolled under the line, took the touch. An iPad mini is the
    ///   guard: its list has to be scrolled for My Scopes, which puts People under the line, and People opened. The log says where
    ///   it lies there.
    ///
    /// In landscape, where the sidebar is a column beside the page and not over it.
    func testWorkingOnIsOneLineUnderTheBarOnAnIPadHoweverItsTabsAreDrawn() throws {
        #if canImport(UIKit)
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad-only: an iPhone's line is scenario 6's")
        #else
        throw XCTSkip("UIKit-only test")
        #endif

        try ensureActiveProjectWithResearchQuestion()
        turnToLandscape()
        let found = navigator.sidebarIsExpanded
        for expanded in [found, !found] {
            if navigator.sidebarIsExpanded != expanded {
                let toggle = try XCTUnwrap(sidebarToggleButton(timeout: 8), "the tabs have no button to move them with")
                toggle.tap()
                let deadline = Date().addingTimeInterval(4)
                while navigator.sidebarIsExpanded != expanded, Date() < deadline { Thread.sleep(forTimeInterval: 0.25) }
                XCTAssertEqual(navigator.sidebarIsExpanded, expanded, "the tabs didn't move")
            }
            let tabs = expanded ? "the tabs in the sidebar" : "the tabs floating"
            selectBrowseSection()
            assertOneWorkingOnLineUnderTheBar("Browse, with \(tabs)")
            assertAFingerOnTheLineOpensNothing("Browse, with \(tabs)")
            if !app.navigationBars["My Scopes"].exists {
                let scopes = app.buttons["browse.root.scopesRow"].firstMatch
                XCTAssertTrue(scopes.waitForExistence(timeout: 10), "Browse has no My Scopes row, with \(tabs)")
                scopes.tap()
            }
            XCTAssertTrue(app.navigationBars["My Scopes"].waitForExistence(timeout: 10), "My Scopes didn't open, with \(tabs)")
            assertOneWorkingOnLineUnderTheBar("My Scopes, with \(tabs)")
            assertAFingerOnTheLineOpensNothing("My Scopes, with \(tabs)")
            selectSection("Search")
            assertOneWorkingOnLineUnderTheBar("Search, with \(tabs)")
            assertAFingerOnTheLineOpensNothing("Search, with \(tabs)")
        }
    }

    /// Asserts that "Working on:" is on the screen once, under everything that stands at its top, with nothing drawn over it.
    private func assertOneWorkingOnLineUnderTheBar(_ context: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(workingOnBanner.waitForExistence(timeout: 8),
                      "No 'Working on:' line in \(context), and the active project has a research question", file: file, line: line)
        Thread.sleep(forTimeInterval: 0.8)
        let lines = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Working on:'")).allElementsBoundByIndex.map(\.frame)
        XCTAssertEqual(lines.count, 1, "\(context) says 'Working on:' \(lines.count) times, at \(lines)", file: file, line: line)
        let window = app.windows.firstMatch.frame, question = workingOnBanner.frame
        let above = (app.navigationBars.allElementsBoundByIndex + app.tabBars.allElementsBoundByIndex).map(\.frame)
            .filter { !$0.isEmpty && $0.midY < window.midY }
        let foot = above.map(\.maxY).max() ?? 0
        print("[L200] \(context): the line at \(question), under \(above)")
        XCTAssertFalse(above.isEmpty, "\(context) has no bar to measure by", file: file, line: line)
        XCTAssertGreaterThanOrEqual(question.minY, foot - 0.5,
                                    "In \(context) the 'Working on:' line (\(question)) isn't under what stands at the top (\(above))",
                                    file: file, line: line)
        XCTAssertTrue(window.insetBy(dx: -0.5, dy: -0.5).contains(question),
                      "In \(context) the 'Working on:' line (\(question)) runs out of the window (\(window))", file: file, line: line)
        let read = lettersRead(in: workingOnBanner.screenshot(), named: "The line in \(context)")
        XCTAssertTrue(read.contains("berlin") && read.contains("crisis"),
                      "In \(context) the 'Working on:' line (\(question)) reads “\(read)”: something is drawn over it", file: file, line: line)
    }

    /// Asserts that a touch on the line leaves the page as it is. It prints whether Browse's *People* lay under the line: where it
    /// did, this is the guard.
    private func assertAFingerOnTheLineOpensNothing(_ context: String, file: StaticString = #filePath, line: UInt = #line) {
        let bars = app.navigationBars.allElementsBoundByIndex.map(\.identifier), question = workingOnBanner.frame
        let people = app.buttons["browse.root.peopleRow"].firstMatch
        let isUnder = people.exists && people.frame.contains(CGPoint(x: question.midX, y: question.midY))
        workingOnBanner.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        Thread.sleep(forTimeInterval: 1)
        let after = app.navigationBars.allElementsBoundByIndex.map(\.identifier)
        print("[L200] \(context): a finger on the line, with \(isUnder ? "People" : "no People") under it, leaves the bars at \(after)")
        XCTAssertEqual(after, bars, "In \(context) a finger on the 'Working on:' line opened the row under it", file: file, line: line)
    }

    /// The letters that Vision reads in a picture of the screen, small and without the spaces. The picture is attached under `name`.
    private func lettersRead(in picture: XCUIScreenshot, named name: String) -> String {
        let kept = XCTAttachment(screenshot: picture)
        kept.name = name
        kept.lifetime = .keepAlways
        add(kept)
        // Drawn anew, so that it's upright however the device is held.
        let shown = picture.image
        guard let image = UIGraphicsImageRenderer(size: shown.size).image(actions: { _ in shown.draw(at: .zero) }).cgImage else { return "" }
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        try? VNImageRequestHandler(cgImage: image).perform([request])
        return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined().lowercased().filter(\.isLetter)
    }

    // MARK: - Scenario 7 · a discovery-tip popover — ATTEMPTED AND WITHDRAWN (#597 Phase 1)
    //
    // A TipKit popover over the navigation bar is the #486 shape, so a scenario for it belongs
    // here. It was written, and it does not work: reaching the anchor means opening a document,
    // and every XCUI query made while the document reader is on screen dies with
    // "Failed to get matching snapshots: Timed out while evaluating UI query" after ~180 s.
    // The reader hosts a WKWebView whose accessibility tree is large enough to defeat the query
    // engine — `app.popovers.firstMatch`, the cheapest first-class accessor, times out too. The
    // navigation itself succeeds; it is the assertion that cannot run.
    //
    // That is a harness limitation, not an app defect, and a test that fails for harness reasons
    // is worse than none — it trains a reader to ignore red. So the property is verified by eye
    // instead, and `FRUS_UI_TEST_SHOW_TIPS=1` is kept as the seam that makes that cheap: it forces
    // tips on in a build that otherwise suppresses them.
    //
    // Do not re-add this without first confirming a query can complete over the document reader.

    /// Asserts the "Working on:" banner's frame lies entirely below `bar`'s frame.
    ///
    /// The primary #486 oracle, and the only one measured to discriminate the bug: against the
    /// pre-fix build `isHittable` on the clipped toolbar button still returned true, because the
    /// banner is a non-interactive `Text` over a `.bar` material and taps fall straight through it.
    /// Overlap does not fall through.
    private func assertBannerClearsNavigationBar(_ bar: XCUIElement, context: String) {
        guard bar.exists, workingOnBanner.exists else {
            XCTFail("Missing navigation bar or banner while checking overlap (\(context))")
            return
        }
        let barFrame = bar.frame
        let bannerFrame = workingOnBanner.frame
        XCTAssertGreaterThanOrEqual(
            bannerFrame.minY, barFrame.maxY,
            "The 'Working on:' banner (\(bannerFrame)) overlaps the navigation bar (\(barFrame)) "
                + "at \(context) — a top .safeAreaInset applied to a NavigationStack is composited "
                + "over its bar instead of pushing content below it; the inset belongs INSIDE the "
                + "stack (#486)"
        )
    }

    // MARK: - Scenario 8 · Chronology's range bar at an accessibility text size (CW-12)

    /// The Chronology range bar must keep both date fields and its Show button on screen when the
    /// reader has chosen an accessibility text size.
    ///
    /// ## What this caught
    /// The range bar was a plain `HStack` of two `.compact` date pickers, a dash, a `Spacer` and the
    /// Show button. At `accessibility-large` the two pickers grow past the row's width and an
    /// `HStack` does not wrap: the row overflowed **both** screen edges at once, putting the From
    /// field's left edge and the Show button off-screen, so the range could not be set at all. The
    /// fix is `ViewThatFits`, which is this repo's idiom for the same problem in seven other places.
    ///
    /// ## Why it is a UI test and not a unit test
    /// `ViewThatFits` picks its child from the size actually proposed at layout time. Nothing about
    /// that is visible to a unit test, and the failure it prevents is purely geometric — the exact
    /// case this suite exists for. It is also the first Dynamic Type check in the suite; the size is
    /// set through `-UIPreferredContentSizeCategoryName`, which UIKit reads at launch, so it needs
    /// its own launch rather than a toggle mid-test.
    ///
    /// ## iPhone-only, and that is measured rather than assumed
    /// The skip is not caution. Running the pre-fix layout on an iPad Pro 13-inch **passes**: the
    /// wide row fits at accessibility-large on a 1032pt canvas, so `ViewThatFits` picks the same
    /// child either way and the assertions hold whether or not the bug is present. A green iPad run
    /// would therefore mean nothing while looking like verification. On an iPhone 17 the same
    /// mutation fails with the Show button at **x = 409.7 in a 402pt window** — off the trailing
    /// edge entirely, and squeezed to 32pt wide by 174pt tall.
    func testChronologyRangeBarFitsAtAccessibilityTextSize() throws {
        #if canImport(UIKit)
        try XCTSkipUnless(
            UIDevice.current.userInterfaceIdiom == .phone,
            "iPhone-only: at iPad width the row fits at accessibility-large either way, so this "
                + "scenario passes with the bug present and is not evidence there"
        )

        // Relaunch at an accessibility content size. The category is applied at launch, so the
        // suite's shared `setUp` app cannot be reused.
        app.terminate()
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        // Through `UITestLaunch`, not a hand-built array (#1279). Spelled out here, this relaunch
        // dropped `-frus.activeTab`, so the tab it came back on was whatever the scene had — the
        // same class of defect as the bare guards #1279 converts, and invisible to that issue's
        // sweep because it matches no `app.buttons["Browse"]`. (It is not the only hand-built array
        // in the file: `testOnboardingDockIsCappedOniPad` builds its own to pass
        // `-hasCompletedOnboarding 0`, which is the whole point of that test and not this defect.)
        app.launchArguments = UITestLaunch.arguments(
            contentSizeCategory: "UICTContentSizeCategoryAccessibilityL")
        app.launch()
        #else
        throw XCTSkip("UIKit-only test")
        #endif

        selectBrowseSection()

        let analysisMenu = app.buttons["Analysis Tools"]
        XCTAssertTrue(analysisMenu.waitForExistence(timeout: 10),
                      "The Browse 'Analysis Tools' menu was not found — this scenario cannot reach "
                          + "Chronology without it")
        analysisMenu.tap()

        let chronologyItem = app.buttons["Chronology"].firstMatch
        XCTAssertTrue(chronologyItem.waitForExistence(timeout: 5),
                      "The 'Chronology' item was not in the Analysis Tools menu")
        chronologyItem.tap()

        // The Show button is the control the overflow pushed off the trailing edge.
        let showButton = app.buttons["Show"].firstMatch
        XCTAssertTrue(showButton.waitForExistence(timeout: 10),
                      "Chronology's 'Show' button never appeared")

        let window = app.windows.firstMatch.frame
        let showFrame = showButton.frame
        XCTAssertTrue(
            window.contains(showFrame),
            "Chronology's 'Show' button (\(showFrame)) is not fully inside the window "
                + "(\(window)) at accessibility-large — the range row is overflowing instead of "
                + "wrapping, so the range cannot be applied (CW-12)"
        )

        // And the leading end: the From field is what ran off the left edge.
        let fromField = app.datePickers.firstMatch
        if fromField.waitForExistence(timeout: 3) {
            XCTAssertTrue(
                window.contains(fromField.frame),
                "Chronology's first date field (\(fromField.frame)) is not fully inside the window "
                    + "(\(window)) at accessibility-large — the row overflowed the LEADING edge, "
                    + "which is the half a trailing-only check would miss (CW-12)"
            )
        }
    }

    // MARK: - Scenario 9 · the onboarding dock is capped on iPad (CW-10 / F-5)

    /// The onboarding dock must not stretch across a 13-inch iPad.
    ///
    /// ## What this caught
    /// Nothing bounded the dock stack on iOS at any level, while macOS pinned its whole window at
    /// 560×540. Measured on this simulator before the cap, the step-2 scope picker filled **1294
    /// of 1294 pt**. Two symptoms the review also named were already handled and are deliberately
    /// NOT asserted here, so a later reader does not "fix" them again: the welcome body carries
    /// its own 340pt cap, and the primary button is 128pt and merely centred.
    ///
    /// ## Why the assertion is on the scope picker and not the glass slab
    /// The slab is a background, and a background has no accessibility element to query. The
    /// segmented picker is the widest *control* in the stack, is queryable, and is the thing that
    /// actually stretched — so it is both the honest target and the one XCTest can see.
    ///
    /// ## iPad-only, for the same reason scenario 8 is iPhone-only
    /// The cap is 640pt and every iPhone is narrower, so on a phone the rule is a no-op by
    /// construction and the assertion would pass whether or not the cap existed.
    func testOnboardingDockIsCappedOniPad() throws {
        #if canImport(UIKit)
        try XCTSkipUnless(
            UIDevice.current.userInterfaceIdiom == .pad,
            "iPad-only: the cap is 640pt and every iPhone is narrower, so this passes with the "
                + "bug present and is not evidence there"
        )

        // Onboarding is the surface under test, so this launch must NOT carry
        // `-hasCompletedOnboarding 1` the way the rest of the suite does.
        app.terminate()
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchArguments = ["-hasCompletedOnboarding", "0"]
        app.launch()
        #else
        throw XCTSkip("UIKit-only test")
        #endif

        let getStarted = app.buttons["Get Started"].firstMatch
        XCTAssertTrue(getStarted.waitForExistence(timeout: 20),
                      "Onboarding's welcome step did not appear — this scenario cannot reach the "
                          + "scope step without it")

        let window = app.windows.firstMatch.frame
        XCTAssertGreaterThan(window.width, 700,
                             "Expected a regular-width iPad canvas; got \(window.width)pt. On a "
                                 + "narrow canvas this scenario proves nothing.")

        getStarted.tap()

        // Step 2's segmented scope control is the widest thing the dock holds.
        let scopePicker = app.segmentedControls.firstMatch
        XCTAssertTrue(scopePicker.waitForExistence(timeout: 10),
                      "The onboarding scope picker never appeared after Get Started")

        let cap: CGFloat = 640
        XCTAssertLessThanOrEqual(
            scopePicker.frame.width, cap,
            "The onboarding scope picker is \(scopePicker.frame.width)pt wide inside a "
                + "\(window.width)pt window — the dock stack is not capped, which is the F-5 "
                + "defect (measured at 1294 of 1294 pt before the fix)"
        )

        // And it must be CENTRED rather than pinned to the leading edge — the failure mode of
        // copying ProjectHomeView's cap-then-re-expand-leading idiom into this stack.
        let leadingGap = scopePicker.frame.minX - window.minX
        let trailingGap = window.maxX - scopePicker.frame.maxX
        XCTAssertEqual(
            leadingGap, trailingGap, accuracy: 2,
            "The onboarding dock is capped but not centred (leading \(leadingGap)pt, trailing "
                + "\(trailingGap)pt) — a leading-aligned cap leaves the slab hugging one edge"
        )
    }

    // MARK: - Scenario 10 · the semantic map gets a REGULAR-width host on iPad (CW-9a / F-25)

    /// On an iPad the semantic map must not run its phone layout.
    ///
    /// ## What this caught, measured on an iPad Pro 13-inch
    /// The map was a `.sheet`, and an iOS form sheet reports **compact** horizontal size class. So
    /// a 1032×1376pt tablet ran the map's phone layout inside a ~582×653pt sheet: display options
    /// folded behind a disclosure, one action card at a time, and — with the explanatory header at
    /// its default expanded state — a Metal canvas of roughly **582×201pt, about 8% of the screen,
    /// for 314,483 documents**.
    ///
    /// So the repair is not "a window instead of a modal", it is **regular width**. That is worth
    /// stating precisely because the two are easy to conflate, and only one of them is testable:
    /// modality is a presentation style, whereas size class has an observable consequence.
    ///
    /// ## `Display options` is the probe, and it is a good one
    /// `SemanticMapSpikeView` emits that `DisclosureGroup` inside `if isCompactWidth` and nowhere
    /// else — the single occurrence in the repo. Its presence *is* the compact layout, so
    /// asserting its absence asserts the thing that actually changed. Asserting on the canvas's
    /// pixel size instead would measure a Metal view through screenshots, which is what the
    /// original measurement had to do and is why it carried ±10pt error bars.
    func testSemanticMapIsNotCompactOniPad() throws {
        #if canImport(UIKit)
        try XCTSkipUnless(
            UIDevice.current.userInterfaceIdiom == .pad,
            "iPad-only: on iPhone the compact layout is correct, so this asserts nothing there"
        )
        #else
        throw XCTSkip("UIKit-only test")
        #endif

        // The map's own caveat strip is the surface's landmark on both hosts.
        let caveat = app.staticTexts.containing(
            NSPredicate(format: "label CONTAINS[c] 'Experimental'")).firstMatch

        // **The map window is a real scene, so iPadOS may RESTORE it as the frontmost one** and
        // the app can come up showing the map with no tab bar at all. That is a property of the
        // value-based window this scenario exists to test — the two sibling scenes
        // (`archivalNeighborsScene`, `relatedDocumentsScene`) have always behaved the same way —
        // so the scenario handles both entry states rather than assuming a cold start. Navigating
        // unconditionally is what made this test fail spuriously on its second run.
        if !caveat.waitForExistence(timeout: 3) {
            selectBrowseSection()

            let analysisMenu = app.buttons["Analysis Tools"]
            XCTAssertTrue(analysisMenu.waitForExistence(timeout: 10),
                          "The Browse 'Analysis Tools' menu was not found, and the app did not "
                              + "restore into the map window either")
            analysisMenu.tap()

            // *Series Maps* since L93 (the owner's answer 146), where it was *Semantic Analytics*.
            let semantic = app.buttons["Series Maps"].firstMatch
            XCTAssertTrue(semantic.waitForExistence(timeout: 5),
                          "'Series Maps' was not in the Analysis Tools menu")
            semantic.tap()

            XCTAssertTrue(caveat.waitForExistence(timeout: 20),
                          "The semantic map never appeared after choosing Series Maps")
        }

        // The assertion. `Display options` exists only under `isCompactWidth`.
        let compactOnlyControl = app.buttons["Display options"].firstMatch
        let disclosureAsAny = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@", "Display options")).firstMatch
        let isCompact = compactOnlyControl.waitForExistence(timeout: 3) || disclosureAsAny.exists
        XCTAssertFalse(
            isCompact,
            "The semantic map is running its COMPACT (phone) layout on an iPad — 'Display "
                + "options' is emitted only inside `if isCompactWidth`. A form sheet reports "
                + "compact width, which is the F-25 defect; a window is regular width (CW-9a)."
        )

        // **Close the map before leaving, or this scenario poisons its siblings.** The window is a
        // real scene, so iPadOS restores it — and the very next scenario to launch (alphabetically
        // `testTabBarNotObstructing…`) came up inside the restored map with no tab bar and failed
        // looking for Browse. It passed in isolation, which is the signature of leaked state
        // rather than a defect in either test. Sheets never needed this; scenes do.
        let done = app.buttons["Done"].firstMatch
        if done.waitForExistence(timeout: 3) { done.tap() }
    }

    // MARK: - Scenario 11 · Archival Analytics' mode control folds on iPhone (P-8)

    /// The four-way mode control must not be four segments on a phone.
    ///
    /// ## What this caught
    /// `Collections / Network / Flows / Your Library` in one `.segmented` `Picker`, in a toolbar,
    /// with **no size-class branch anywhere in the view** — it was the only analytics dashboard
    /// that read no size class at all. On an iPhone the four labels truncated to
    /// `Col… Net… Flo… You…`, which names none of the four views.
    ///
    /// ## The probe
    /// A `.segmented` picker exposes its options as buttons *inside* an `XCUIElement` of type
    /// `segmentedControl`; a `.menu` picker is a single button labelled with the current
    /// selection. So "no segment named Your Library" is exactly the difference between the two
    /// forms, and does not depend on measuring truncated text — which is unreadable to XCTest
    /// anyway, since the accessibility label carries the full string whatever is drawn.
    ///
    /// iPhone-only: at regular width the segments fit and are the better control, which is why
    /// the fix is a branch rather than a replacement.
    func testArchivalModeControlFoldsOnPhone() throws {
        #if canImport(UIKit)
        try XCTSkipUnless(
            UIDevice.current.userInterfaceIdiom == .phone,
            "iPhone-only: at regular width the four segments fit and are kept deliberately"
        )
        #else
        throw XCTSkip("UIKit-only test")
        #endif

        selectBrowseSection()

        let analysisMenu = app.buttons["Analysis Tools"]
        XCTAssertTrue(analysisMenu.waitForExistence(timeout: 10),
                      "The Browse 'Analysis Tools' menu was not found")
        analysisMenu.tap()

        let archival = app.buttons["Archival Analytics"].firstMatch
        XCTAssertTrue(archival.waitForExistence(timeout: 5),
                      "'Archival Analytics' was not in the Analysis Tools menu")
        archival.tap()

        // The surface's landmark: its mode control names whichever view is showing.
        //
        // **Scoped to the NAVIGATION BAR, not `app.buttons["Collections"]`.** A bare label match is
        // satisfied by the COLLECTIONS TAB, which the iPhone bottom bar carries on every screen —
        // so the landmark passed whether or not Archival Analytics opened, after which the real
        // assertion below passed vacuously because no segmented control existed at all. The same
        // false-green shape scenario 12 already defends against by matching an identifier.
        //
        // Not `segmentedControls` either, which is the obvious tightening and is wrong HERE: the
        // whole point of this scenario is that on iPhone the mode control is NOT a segmented
        // control — it folds to a `.menu` Picker, and scoping to `segmentedControls` made this test
        // fail on the one platform it runs on.
        //
        // The label is MEASURED, not guessed. A dump taken with the surface open reads
        // `Button, label: 'Mode, Collections'` inside the sheet's own navigation bar — SwiftUI
        // labels a menu Picker `<title>, <selection>` — while the tab item two hundred lines up the
        // same tree reads `identifier: 'tray.2', label: 'Collections'`. That is the collision, and
        // the comma is what separates them. If the Picker's title ever changes this fails loudly
        // with this message, which is the right direction for a landmark to break in.
        let currentMode = app.navigationBars.buttons["Mode, Collections"].firstMatch
        XCTAssertTrue(currentMode.waitForExistence(timeout: 20),
                      "Archival Analytics never appeared, or its mode control does not name the "
                          + "current view")

        XCTAssertFalse(
            app.segmentedControls.buttons["Your Library"].exists,
            "Archival Analytics is still showing a four-segment mode control on an iPhone — the "
                + "labels truncate to 'Col… Net… Flo… You…', naming none of the four views (P-8)."
        )
    }

    // MARK: - Scenario 12 · the iPad sidebar carries the researcher's own objects (F-3)

    /// The `.sidebarAdaptable` sidebar must not be five rows above an empty column.
    ///
    /// ## What this caught
    /// `MainTabView` declared five flat `Tab`s and nothing else — `TabSection` had never existed
    /// in the app target on any branch — so the expanded sidebar was five rows above roughly
    /// **510 pt** of nothing, while the researcher's own objects (saved searches, projects) lived
    /// behind toolbars and tabs.
    ///
    /// ## Why the assertion is on a PROJECT and not a saved search
    /// Both are in the footer, but only one can be created from the UI in a few taps: the suite
    /// already owns `ensureActiveProjectWithResearchQuestion()`, whereas saving a search needs an
    /// indexed corpus and a query first. Asserting on the reachable half keeps this scenario
    /// honest about what it verifies — the footer renders, is populated from SwiftData, and
    /// appears in the sidebar representation — rather than pretending to cover both lists.
    ///
    /// ## iPad-only and sidebar-only
    /// The footer belongs to the sidebar representation, which iPhone never shows. Scenario 4's
    /// toggle helper is reused rather than duplicated, and `tearDown` restores the representation
    /// so this does not leak into later runs — the same courtesy scenario 10 owes its window.
    func testSidebarCarriesResearcherObjectsOniPad() throws {
        #if canImport(UIKit)
        try XCTSkipUnless(
            UIDevice.current.userInterfaceIdiom == .pad,
            "iPad-only: iPhone never shows the sidebar representation this footer belongs to"
        )
        #else
        throw XCTSkip("UIKit-only test")
        #endif

        // A project to find. This also proves the footer reads live SwiftData rather than a
        // snapshot taken at launch.
        try ensureActiveProjectWithResearchQuestion()

        guard let toggle = sidebarToggleButton(timeout: 8) else {
            throw XCTSkip("No sidebar toggle on this iPad representation — scenario 4 documents "
                          + "that the control is absent in some states, and without the sidebar "
                          + "there is no footer to assert on")
        }
        toggle.tap()

        // Matched by IDENTIFIER, not by label. "Projects" also names a row in Settings, and
        // `ensureActiveProjectWithResearchQuestion` above navigates through exactly that row — so
        // a label match passes with this entire footer deleted. The first version of this
        // scenario did precisely that and survived its own mutation test.
        let projectsHeader = app.descendants(matching: .any)["SidebarShortcuts.folder"]
        XCTAssertTrue(
            projectsHeader.waitForExistence(timeout: 10),
            "The iPad sidebar shows no Projects group — the sidebar footer is missing, so the "
                + "column below the five tabs is still empty (F-3)."
        )
    }

    // MARK: - Scenario 13 · Browse is two panes on a wide iPad (F-2)

    /// The subseries list must stay on screen while a level is open beside it.
    ///
    /// ## What this asserts, and what it deliberately does not
    /// It asserts the **behaviour that distinguishes a two-pane from a stack**: after choosing a
    /// subseries, the corpus list is *still there*. In the single-column layout the list is
    /// covered by the pushed level, so this is exactly the difference and nothing else.
    ///
    /// It does **not** assert pane widths. The design's gate is a measured container width, so
    /// the widths are a function of the device and the `.sidebarAdaptable` representation; pinning
    /// them here would make this a change-detector for two numbers rather than a check that the
    /// layout works.
    ///
    /// ## Why the list is identified by a row that only it contains
    /// `app.cells.firstMatch` resolves whichever pane sorts first, which is the silent-wrong-pane
    /// hazard the design's §4 names — an assertion written that way passes in both layouts and
    /// means nothing. The corpus root's People row exists only in the list pane, so its continued
    /// presence *after* a drill-in is a fact about the list pane specifically.
    func testBrowseIsTwoPaneOnWideiPad() throws {
        #if canImport(UIKit)
        try XCTSkipUnless(
            UIDevice.current.userInterfaceIdiom == .pad,
            "iPad-only: the two-pane gate requires a pad idiom and 820pt of content width"
        )
        #else
        throw XCTSkip("UIKit-only test")
        #endif

        selectBrowseSection()

        let window = app.windows.firstMatch.frame
        try XCTSkipUnless(window.width >= 900,
                          "This canvas (\(window.width)pt) is narrower than the two-pane gate "
                              + "plus the tab sidebar, so Browse is correctly a single column here")

        // The detail pane's empty state exists only in the two-pane layout.
        XCTAssertTrue(app.staticTexts["Choose a Subseries"].waitForExistence(timeout: 10),
                      "Browse is a single column at \(window.width)pt — the two-pane layout is "
                          + "not in effect, so nothing below this measures what it claims to.")

        // Drill THREE levels, checking after each. One level is not enough: the previous shape
        // rendered two panes correctly at rest and collapsed on the first push, and the split
        // probe reported a depth it never reached. Depth is where this layout family fails.
        //
        // Targets are chosen BY LABEL, never by "first cell past the divider" — that positional
        // rule is what let the split probe tap a cell that did nothing three times and report
        // byte-identical numbers as if they were stability (design §7.7).
        let divider = CGFloat(340)
        func panes(_ step: String) -> (list: Int, detail: Int, widest: CGFloat) {
            var list = 0, detail = 0, widest = CGFloat(0)
            for index in 0..<app.cells.count {
                let frame = app.cells.element(boundBy: index).frame
                if frame.maxX <= divider + 12 { list += 1 }
                if frame.minX >= divider - 12 { detail += 1 }
                widest = max(widest, frame.width)
            }
            print("[F-2] \(step): list=\(list) detail=\(detail) widest=\(widest)")
            return (list, detail, widest)
        }

        /// Taps a row in the DETAIL pane, targeting its text rather than the cell.
        ///
        /// The cells in these levels carry empty accessibility labels — the readable string is on
        /// a child `Text`. Targeting the cell by label therefore finds nothing, which is exactly
        /// how the split probe (§7.7) tapped nothing three times and reported byte-identical
        /// numbers as if the layout had held.
        func openInDetail(_ step: String) -> Bool {
            // Tapped by COORDINATE inside the cell, not by its label: these rows carry empty
            // accessibility labels, and targeting their child text hits a count badge rather than
            // the row. A normalized offset lands in the row body regardless.
            for index in 0..<app.cells.count {
                let cell = app.cells.element(boundBy: index)
                let frame = cell.frame
                guard frame.minX >= divider, frame.height > 30, cell.isHittable else { continue }
                print("[F-2] \(step) opening detail row at \(frame)")
                cell.coordinate(withNormalizedOffset: CGVector(dx: 0.35, dy: 0.5)).tap()
                Thread.sleep(forTimeInterval: 2.5)
                return true
            }
            print("[F-2] \(step): nothing tappable in the detail pane")
            return false
        }

        // #1051 B-1: the first drill is the root's Subseries TILE (label-addressed via its
        // identifier, in the spirit of this test's own "never by position" rule) — it puts
        // the subseries directory in the detail pane, and the depth loop's `openInDetail`
        // then walks directory → subseries → volume.
        let tile = app.buttons["browse.root.subseriesTile"].firstMatch
        guard tile.waitForExistence(timeout: 10) else {
            throw XCTSkip("No Subseries tile on this device — nothing to open beside the list")
        }
        tile.tap()
        Thread.sleep(forTimeInterval: 1.5)

        for step in 1...3 {
            let measured = panes("depth \(step)")
            XCTAssertLessThan(
                measured.widest, window.width - 100,
                "depth \(step): a cell is \(measured.widest)pt wide in a \(window.width)pt "
                    + "window — the layout collapsed to one column, which is how both earlier "
                    + "shapes failed."
            )
            XCTAssertGreaterThan(measured.list, 0,
                                 "depth \(step): the corpus list was replaced rather than kept "
                                     + "beside the detail.")
            XCTAssertGreaterThan(measured.detail, 0,
                                 "depth \(step): the detail pane holds no cells.")
            if step < 3, !openInDetail("depth \(step)") { break }
        }
    }

    // MARK: - Scenario 15 · the two-pane's one bar names the level, over the question (#1367)

    /// In Browse's iPad two-pane, the navigation bar names the level the detail pane shows, and the
    /// "Working on:" line stands under it, at every depth and after a search.
    ///
    /// ## What this caught
    /// The two-pane puts the corpus list and the detail level in one `HStack` inside ONE
    /// `NavigationStack`, so one bar spans both panes. The list pane's `CorpusView` wrote its
    /// title, its large display mode and the subtitle to that bar, and because it was always on
    /// screen it always won. The bar read "FRUS Corpus" at every depth, the detail level's own
    /// title appeared nowhere, and the question ran from the list pane across the divider (#1367;
    /// the title half of #1363). Measured on `v2` (B0 probe, iPadOS 26.5 and 27.0): at My Scopes
    /// and at Administrations ▸ Harry S. Truman the bar's identifier was "FRUS Corpus"; on 26.5
    /// Truman showed no title at all once the large title collapsed.
    ///
    /// ## The oracles, and one trap
    /// - **The bar's title is read from the navigation bar's IDENTIFIER**
    ///   (`navigationBars["My Scopes"]`), never from the static text inside it. The probe found
    ///   that once `CorpusView` stops writing a title, the bar's title text keeps the CONTAINER's
    ///   label while drawing the level's words — the element even had the drawn title's width. The
    ///   identifier matched the drawn title in every screenshot.
    /// - **"Working on:" must be one line under the bar.** It was the bar's subtitle until row L200,
    ///   and this read that it lay inside the bar's frame. It pins that the question is there at every
    ///   level now that no pane carries it.
    /// - **After the People search is activated and cancelled, the title element and the question
    ///   keep their frames.** People set `.large` itself, and every anomaly the probe saw — a title
    ///   that moved to the list pane's edge, a question cut at the divider — happened under a large
    ///   title. The pin that fixes it has to be inside `PersonIndexView`; an `.inline` wrapped
    ///   around the level from outside loses to the level's own `.large` (measured).
    /// - **The container's title is inline.** At the empty path the title must sit on the row My
    ///   Scopes' inline title uses, with the same height. Without the container's `.inline` the
    ///   empty path's title is large — measured at (300, 92.5, 210.5, 41) against My Scopes'
    ///   (793.5, 38, 78.5, 18) — and Topics, which asks for no mode, inherits it.
    /// - **The Browse arrival oracle still holds at the empty path.** `assertArrived(at: .browse)`
    ///   is scenario 14's own check, `navigationBars["FRUS Corpus"]`. The two-pane's container is
    ///   titled "FRUS Corpus" for exactly this reason: titled "FRUS Explorer", the empty path's bar
    ///   is "FRUS Explorer", scenario 14 fails on a two-pane iPad (measured, in the floating
    ///   representation), and `ResearchReadingStaysInTabTests`' checks that Back did not land on
    ///   the Browse root — "FRUS Corpus" ABSENT — would pass there whatever happened.
    ///
    /// ## Where it can fail: an iPad, landscape, the tab SIDEBAR
    /// - **iPad only.** iPhone never shows the two-pane; there this is a skip, and iPhone 17 is
    ///   the control for the stack path through scenarios 6, 14 and 15b.
    /// - **The sidebar representation, set here and verified.** In the floating tab-bar
    ///   representation iPadOS draws no inline title at all, on Search as well as
    ///   Browse (#1430, where the owner accepted that for now). So there is no title to assert in
    ///   the floating bar, and this test puts the sidebar up rather than trusting the install: the
    ///   representation is persisted per install and nothing pins it. `tearDown` puts it back, in
    ///   landscape, before it rotates (see `rotation`).
    /// - **Landscape, because that is where the sidebar is a column beside the two panes** — the
    ///   arrangement #1367's captures show, with Browse 1096 pt wide on an iPad Pro 13-inch. In
    ///   portrait on iPadOS 26.5 the sidebar does not take a column: rotating put it away, and
    ///   reopened it overlaid the list pane while Browse stayed 1032 pt wide. Below the 820 pt gate
    ///   this SKIPS, naming the widths it measured (`enterLandscapeSidebarTwoPane`). An iPad mini
    ///   (A17 Pro) is two panes there too: 1133 pt less the sidebar, and scenarios 15 and 16 passed
    ///   on one, iPadOS 26.5.
    func testTwoPaneBarNamesTheLevelAndCarriesTheResearchQuestion() throws {
        #if canImport(UIKit)
        try XCTSkipUnless(
            UIDevice.current.userInterfaceIdiom == .pad,
            "iPad-only: Browse is never two panes on iPhone, whose stack path scenarios 6, 14 and "
                + "15b cover"
        )
        #else
        throw XCTSkip("UIKit-only test")
        #endif

        // The project first, in whatever representation the install launched in — the same
        // order scenario 12 uses — then the canvas this test needs.
        try ensureActiveProjectWithResearchQuestion()
        try enterLandscapeSidebarTwoPane()

        // ── The empty path: the container's title, and the question under it ──────────────────
        assertArrived(at: .browse)
        assertOneWorkingOnLineUnderTheBar("the empty path")
        let rootTitle = barTitleText(in: app.navigationBars["FRUS Corpus"])
        XCTAssertTrue(rootTitle.exists, "The empty path's bar carries no title text")
        let rootTitleFrame = rootTitle.frame

        // ── Depth 1: My Scopes ─────────────────────────────────────────────────────────────
        let scopesRow = app.buttons["browse.root.scopesRow"].firstMatch
        XCTAssertTrue(scopesRow.waitForExistence(timeout: 10),
                      "The Browse root's My Scopes row (browse.root.scopesRow) did not appear")
        scopesRow.tap()
        assertBarNamesLevel("My Scopes")

        // ── The container's title is INLINE: the empty path's sits where My Scopes' does ─────
        // My Scopes asks for an inline title itself (`ScopeBrowseView`), so its title is the
        // reference row. The container's `.inline` is what puts the empty path's title on that
        // row too — and what Topics, which asks for no mode, inherits. Without it the empty path's
        // title is large: taller, and on a row of its own below the toolbar.
        let scopesTitle = barTitleText(in: app.navigationBars["My Scopes"])
        XCTAssertTrue(scopesTitle.exists, "The My Scopes bar carries no title text")
        print("[#1367] title at the empty path=\(rootTitleFrame), at My Scopes=\(scopesTitle.frame)")
        XCTAssertTrue(
            abs(rootTitleFrame.minY - scopesTitle.frame.minY) <= 1
                && abs(rootTitleFrame.height - scopesTitle.frame.height) <= 1,
            "The empty path's title (\(rootTitleFrame)) is not on the row My Scopes' inline title "
                + "uses (\(scopesTitle.frame)), so the two-pane container's title is not inline. "
                + "Every search anomaly #1367 records happened under a large title, and Topics "
                + "inherits the container's mode")

        // ── Depth 2: Administrations ▸ Harry S. Truman (#1363's named case) ─────────────────
        let administrations = app.buttons["browse.root.administrationsTile"].firstMatch
        XCTAssertTrue(administrations.waitForExistence(timeout: 10),
                      "The Browse root's Administrations tile did not appear")
        administrations.tap()
        assertBarNamesLevel("Administrations")
        let truman = app.buttons.matching(
            NSPredicate(format: "label CONTAINS[c] 'Truman'")).firstMatch
        swipeDetailPaneUntilHittable(truman)
        XCTAssertTrue(truman.exists && truman.isHittable,
                      "The Truman row never became hittable in the Administrations index")
        truman.tap()
        assertBarNamesLevel("Harry S. Truman")

        // ── The People search: the title and the question must not move ─────────────────────
        let peopleRow = app.cells.containing(
            NSPredicate(format: "label CONTAINS[c] 'Browse people mentioned'")).firstMatch
        XCTAssertTrue(peopleRow.waitForExistence(timeout: 10), "The corpus 'People' row did not appear")
        peopleRow.tap()
        assertBarNamesLevel("People")
        Thread.sleep(forTimeInterval: 1.0)

        let titleBefore = barTitleText(in: app.navigationBars["People"])
        XCTAssertTrue(titleBefore.exists, "The People bar carries no title text before the search")
        let titleFrameBefore = titleBefore.frame
        let questionFrameBefore = workingOnBanner.frame
        print("[#1367] People before the search: title=\(titleFrameBefore) "
              + "question=\(questionFrameBefore)")

        activateAndCancelSearch(app.searchFields["Search people"].firstMatch, context: "People")
        Thread.sleep(forTimeInterval: 1.5)

        let peopleBar = app.navigationBars["People"]
        XCTAssertTrue(peopleBar.waitForExistence(timeout: 5),
                      "After the People search was cancelled the bar no longer names People")
        let titleAfter = barTitleText(in: peopleBar)
        XCTAssertTrue(titleAfter.exists,
                      "After the People search was cancelled the bar carries no title text — on "
                          + "`v2` the list pane's half of the title stayed hidden (#1367)")
        print("[#1367] People after the search: title=\(titleAfter.frame) "
              + "question=\(workingOnBanner.frame)")
        assertSameFrame(titleAfter.frame, titleFrameBefore,
                        "The bar's title moved when the People search was activated and cancelled. "
                            + "Under a LARGE title the probe saw it jump to the list pane's leading "
                            + "edge; People must be pinned inline in the two-pane, inside "
                            + "PersonIndexView (#1367)")
        XCTAssertTrue(workingOnBanner.exists,
                      "The 'Working on:' line is gone after the People search was cancelled")
        assertSameFrame(workingOnBanner.frame, questionFrameBefore,
                        "The 'Working on:' line moved when the People search was activated and "
                            + "cancelled — on `v2` it was left cut at the divider (#1367)")
    }

    // MARK: - Scenario 15b · scenario 15's control: People keeps its LARGE title in the stack

    /// In the single-column stack, People keeps the large title the two-pane pins inline.
    ///
    /// `PersonIndexView.pinsInlineTitle` is set only by the iPad two-pane (#1367). This is the
    /// check that the pin did not leak: pushed on the stack, People's title sits on a row of its
    /// own BELOW the Back button, which is what a large title looks like; inline, it would share
    /// the Back button's row. It is a control: on `v2` People asked for `.large` everywhere, which
    /// is the state it pins (it was not run there). The mutant it exists for is a People view
    /// pinned inline everywhere, and against that it fails — measured on iPhone 17, iOS 26.5, with
    /// the title's top at 73.7 pt against the Back button's bottom at 106 pt.
    ///
    /// ## Where it runs
    /// Wherever Browse is a single column: iPhone 17 (the documented control), or an iPad whose
    /// Browse is under the 820 pt gate — iPad mini in portrait, where it passed on iPadOS 26.5 with
    /// the title's top at 143.5 pt against the Back button's bottom at 76 pt. It skips where
    /// Browse is two panes, naming the width. An iPad Pro 13-inch is two panes in every
    /// orientation and representation: measured on iPadOS 26.5, rotating to portrait put the tab
    /// sidebar away, and reopened there it overlaid Browse, which stayed 1032 pt wide.
    func testPeopleKeepsItsLargeTitleInTheSingleColumnStack() throws {
        selectBrowseSection()
        try XCTSkipIf(
            app.staticTexts["Choose a Subseries"].waitForExistence(timeout: 3),
            "Browse is two panes here (window \(app.windows.firstMatch.frame.width)pt), where People "
                + "is pinned inline by design. This control needs the single-column stack: iPhone 17, "
                + "or iPad mini in portrait"
        )
        XCTAssertTrue(app.navigationBars["FRUS Corpus"].waitForExistence(timeout: 10),
                      "The stack's root bar is not 'FRUS Corpus' — CorpusView must keep writing its "
                          + "own title outside the two-pane (#1367)")

        let peopleRow = app.cells.containing(
            NSPredicate(format: "label CONTAINS[c] 'Browse people mentioned'")).firstMatch
        XCTAssertTrue(peopleRow.waitForExistence(timeout: 10), "The corpus 'People' row did not appear")
        peopleRow.tap()

        let back = app.buttons["BackButton"]
        XCTAssertTrue(back.waitForExistence(timeout: 10),
                      "Tapping the corpus 'People' row did not push a browse level")
        let bar = app.navigationBars["People"]
        XCTAssertTrue(bar.waitForExistence(timeout: 5), "The pushed People level has no 'People' bar")
        let title = bar.staticTexts["People"].firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 5), "The People bar carries no 'People' title")
        print("[#1367] stack People: title=\(title.frame) back=\(back.frame) bar=\(bar.frame)")
        XCTAssertGreaterThanOrEqual(
            title.frame.minY, back.frame.maxY - 1,
            "People's title (\(title.frame)) shares the Back button's row (\(back.frame)) in the "
                + "single-column stack, so it is inline there — the two-pane's pin leaked out. People "
                + "keeps its large title everywhere but the iPad two-pane (#1367)"
        )
    }

    // MARK: - Scenario 16 · switching the project keeps what the two-pane holds (#1367 review)

    /// What scenario 16 types into People's search before it switches the project.
    private static let projectSwitchSearchText = "Kennan"

    /// Switching the active project from the two-pane's own bar leaves both panes as they were.
    ///
    /// ## What this caught
    /// #1367 applied the research question once, to the two-pane's `HStack`, so BOTH panes sat
    /// inside `WorkingOnSubtitleModifier`. That modifier was an `if/else` over its content — the
    /// subtitle while a project with a question was active, the bare content otherwise — and
    /// SwiftUI gives the two branches different identities. Picking Global Context in the project
    /// picker on that same bar, or a project without a question, or going back, flipped the branch
    /// and rebuilt both panes with fresh state: a search emptied, a document reloaded and lost its
    /// place, the Archives lens reset. Before #1367 only the list pane sat inside a modifier that
    /// could flip; the detail level beside it was outside. Measured on the pre-fix build (iPad Pro
    /// 13-inch (M5), iPadOS 26.5): People's search field, holding "Kennan", was empty after the
    /// switch to Global Context. With the subtitle on a clear background it still held "Kennan"
    /// after both switches. Since row L200 the question is a line over both panes, which comes and
    /// goes inside its own view, and this holds that to the same rule.
    ///
    /// ## The oracle
    /// The text typed into People's search is still in the field after the switch to Global
    /// Context, and again after the switch back. The "Working on:" line going and coming back is
    /// what proves each switch happened. This runs where scenario 15 does — landscape, the tab
    /// SIDEBAR, and the same 820 pt skip. The line is drawn with the tabs floating too since row
    /// L200, so nothing but the shared set-up keeps it there.
    func testSwitchingTheProjectKeepsTheTwoPaneState() throws {
        #if canImport(UIKit)
        try XCTSkipUnless(
            UIDevice.current.userInterfaceIdiom == .pad,
            "iPad-only: Browse is never two panes on iPhone"
        )
        #else
        throw XCTSkip("UIKit-only test")
        #endif

        try ensureActiveProjectWithResearchQuestion()
        try enterLandscapeSidebarTwoPane()

        let peopleRow = app.cells.containing(
            NSPredicate(format: "label CONTAINS[c] 'Browse people mentioned'")).firstMatch
        XCTAssertTrue(peopleRow.waitForExistence(timeout: 10), "The corpus 'People' row did not appear")
        peopleRow.tap()
        assertBarNamesLevel("People")

        let text = Self.projectSwitchSearchText
        let field = app.searchFields["Search people"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5), "People has no search field in the bar")
        field.tap()
        Thread.sleep(forTimeInterval: 0.8)
        field.typeText(text)
        field.typeText(XCUIKeyboardKey.return.rawValue)
        Thread.sleep(forTimeInterval: 0.8)
        XCTAssertEqual(field.value as? String, text,
                       "People's search field does not hold what was typed into it, before any switch")

        // ── To Global Context: the question goes, the search stays ─────────────────────────
        switchProject(to: "Global Context")
        XCTAssertTrue(workingOnBanner.waitForNonExistence(timeout: 5),
                      "The 'Working on:' line is still there after switching to Global "
                          + "Context, so the switch did not happen")
        let peopleBar = app.navigationBars["People"]
        print("[#1367] People in Global Context: title=\(barTitleText(in: peopleBar).frame) "
              + "bar=\(peopleBar.frame) field=\(String(describing: field.value))")
        XCTAssertEqual(
            field.value as? String, text,
            "Switching to Global Context emptied People's search: the panes were rebuilt. What comes "
                + "and goes with the project must never be around them (#1367 review)")

        // ── And back: the question returns, the search still stays ──────────────────────────
        switchProject(to: Self.bannerProjectName)
        XCTAssertTrue(workingOnBanner.waitForExistence(timeout: 5),
                      "The 'Working on:' line did not come back after switching back to "
                          + "'\(Self.bannerProjectName)'")
        print("[#1367] People back in the project: title=\(barTitleText(in: peopleBar).frame) "
              + "question=\(workingOnBanner.frame)")
        XCTAssertEqual(
            field.value as? String, text,
            "Switching back to the project emptied People's search: the panes were rebuilt "
                + "(#1367 review)")
    }

    /// Opens the project picker on the Browse bar and picks `label`.
    private func switchProject(to label: String,
                               file: StaticString = #filePath, line: UInt = #line) {
        let picker = app.buttons["Switch project context"].firstMatch
        XCTAssertTrue(picker.waitForExistence(timeout: 5), "No project picker on the Browse bar",
                      file: file, line: line)
        picker.tap()
        let item = app.buttons[label].firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 5),
                      "The project picker offers no '\(label)'", file: file, line: line)
        item.tap()
        Thread.sleep(forTimeInterval: 1.0)
    }

    /// Rotates to landscape, and records in `rotation` the orientation to go back to and the
    /// representation it found in landscape, BEFORE a test changes either, so `tearDown` can undo both.
    private func turnToLandscape() {
        rotation = RotationToUndo(orientation: XCUIDevice.shared.orientation)
        XCUIDevice.shared.orientation = .landscapeLeft
        Thread.sleep(forTimeInterval: 1.5)
        rotation?.sidebarExpandedAsFound = navigator.sidebarIsExpanded
        print("[#1367] landscape: the tab sidebar was "
              + (navigator.sidebarIsExpanded ? "expanded" : "collapsed") + " as found")
    }

    /// Rotates to landscape, puts up the tab SIDEBAR, selects Browse, and skips below the 820 pt
    /// two-pane gate — the canvas scenarios 15 and 16 assert on.
    private func enterLandscapeSidebarTwoPane() throws {
        turnToLandscape()
        try showTabSidebar()
        selectBrowseSection()

        let window = app.windows.firstMatch.frame
        let browseRow = app.cells["Browse"].firstMatch
        let sidebarEdge = browseRow.exists ? browseRow.frame.maxX : 0
        try XCTSkipUnless(
            app.staticTexts["Choose a Subseries"].waitForExistence(timeout: 10),
            "Browse is a single column here: the window is \(window.width)pt wide and the tab "
                + "sidebar's Browse row ends at x=\(sidebarEdge)pt, which leaves Browse under the "
                + "820pt two-pane gate. Run on an iPad whose landscape width minus the sidebar "
                + "reaches 820pt — iPad Pro 13-inch (M5) has 1096pt"
        )
    }

    /// Puts the `.sidebarAdaptable` TabView in its SIDEBAR representation and checks it took.
    ///
    /// Fails, rather than skips, when there is no toggle: on an iPad the control must exist, and a
    /// skip there reported green having asserted nothing (#311). Skips only when the toggle was
    /// tapped and the sidebar still is not showing — the floating representation, where #1430
    /// records that iPadOS draws no inline title or subtitle.
    private func showTabSidebar() throws {
        if navigator.sidebarIsExpanded { return }
        guard let toggle = sidebarToggleButton() else {
            XCTFail("Could not locate the system sidebar/tab-bar toggle on this iPad destination "
                    + "after polling 5s — the sidebar representation cannot be set")
            return
        }
        toggle.tap()
        let deadline = Date().addingTimeInterval(3)
        while !navigator.sidebarIsExpanded, Date() < deadline { Thread.sleep(forTimeInterval: 0.25) }
        try XCTSkipUnless(
            navigator.sidebarIsExpanded,
            "The tab sidebar did not open. In the floating tab-bar representation iPadOS draws no "
                + "inline navigation title or subtitle at all (#1430), so there is no title and no "
                + "'Working on:' line on the bar to assert about"
        )
    }

    /// Asserts the Browse bar names `title`, the level the detail pane shows, and not the corpus
    /// root — then that the research question is one line under that bar.
    private func assertBarNamesLevel(_ title: String,
                                     file: StaticString = #filePath, line: UInt = #line) {
        let bar = app.navigationBars[title]
        XCTAssertTrue(
            bar.waitForExistence(timeout: 10),
            "The two-pane's bar does not name '\(title)', the level on screen. Bars present: "
                + "\(app.navigationBars.allElementsBoundByIndex.map(\.identifier)). On `v2` the list "
                + "pane's 'FRUS Corpus' won at every depth (#1367)",
            file: file, line: line)
        XCTAssertFalse(app.navigationBars["FRUS Corpus"].exists,
                       "At '\(title)' the bar still names the corpus root (#1367)",
                       file: file, line: line)
        assertOneWorkingOnLineUnderTheBar("'\(title)'", file: file, line: line)
    }

    /// The bar's title text: the static text inside `bar` that is not the "Working on:" line.
    ///
    /// Its LABEL is not evidence of the title (see scenario 15's trap); its frame is.
    private func barTitleText(in bar: XCUIElement) -> XCUIElement {
        bar.staticTexts.matching(
            NSPredicate(format: "NOT (label BEGINSWITH 'Working on:')")).firstMatch
    }

    /// Asserts two frames agree to within a point.
    private func assertSameFrame(_ actual: CGRect, _ expected: CGRect, _ message: String,
                                 file: StaticString = #filePath, line: UInt = #line) {
        let close = abs(actual.minX - expected.minX) <= 1 && abs(actual.minY - expected.minY) <= 1
            && abs(actual.width - expected.width) <= 1 && abs(actual.height - expected.height) <= 1
        XCTAssertTrue(close, "\(message). Before: \(expected); after: \(actual)",
                      file: file, line: line)
    }

    /// Activates a bar search field, types into it, and ends the search.
    ///
    /// On iPadOS 26.5 and 27.0 a search field in the navigation bar has no Cancel button; the ⓧ
    /// clears the field and ends editing, which is how the B0 probe cancelled. A Cancel button is
    /// taken first where an OS offers one. Either way the field must end without keyboard focus,
    /// or "cancelled" would be a claim this helper did not make true.
    private func activateAndCancelSearch(_ field: XCUIElement, context: String) {
        XCTAssertTrue(field.waitForExistence(timeout: 5), "\(context) has no search field in the bar")
        field.tap()
        Thread.sleep(forTimeInterval: 0.8)
        field.typeText("a")
        Thread.sleep(forTimeInterval: 0.8)
        let cancel = app.buttons["Cancel"].firstMatch
        if cancel.exists {
            cancel.tap()
        } else {
            let clear = app.buttons["Clear text"].firstMatch
            XCTAssertTrue(clear.waitForExistence(timeout: 3),
                          "\(context)'s search field offers neither Cancel nor a clear button")
            clear.tap()
            Thread.sleep(forTimeInterval: 0.8)
            if (field.value(forKey: "hasKeyboardFocus") as? Bool) == true {
                field.typeText(XCUIKeyboardKey.return.rawValue)
            }
        }
        Thread.sleep(forTimeInterval: 0.8)
        XCTAssertFalse((field.value(forKey: "hasKeyboardFocus") as? Bool) ?? false,
                       "\(context)'s search still has keyboard focus — it was not cancelled")
    }

    /// Swipes the DETAIL pane up until `element` is on screen and hittable, up to twelve times.
    ///
    /// Swipes at 75% of the window's width, which is inside the detail pane in the sidebar
    /// representation's landscape two-pane (sidebar 0–280, list 280–620, detail 620 on). A `List`
    /// is lazy, so a row below the fold is absent from the tree rather than merely off screen.
    private func swipeDetailPaneUntilHittable(_ element: XCUIElement) {
        let window = app.windows.firstMatch
        for _ in 0..<12 where !(element.exists && element.isHittable) {
            let start = window.coordinate(withNormalizedOffset: CGVector(dx: 0.75, dy: 0.8))
            let end = window.coordinate(withNormalizedOffset: CGVector(dx: 0.75, dy: 0.4))
            start.press(forDuration: 0.05, thenDragTo: end)
            Thread.sleep(forTimeInterval: 0.6)
        }
    }

    // MARK: - Helpers · arrival, and a relaunch that pins the launch tab

    /// Asserts the app really is showing `destination`, both ways.
    ///
    /// Two oracles because neither alone is evidence. The navigation bar proves the CONTENT
    /// changed — scoped to `navigationBars` because three of the five bars carry the tab's own word
    /// and a bare label match is satisfied by the tab item itself. The selection state proves the
    /// BAR agrees, which is what distinguishes "the tap opened the right tab" from "the tap landed
    /// on something else that happened to show a similar screen".
    private func assertArrived(at destination: TabDestination,
                               file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(
            app.navigationBars[destination.rootNavigationBar].waitForExistence(timeout: 10),
            "Tapped '\(destination.label)' but its root ('\(destination.rootNavigationBar)') never "
                + "appeared — the tap landed somewhere else.",
            file: file, line: line)
        XCTAssertTrue(navigator.isSelected(destination),
                      "'\(destination.label)' content is showing but the tab item does not report "
                          + "itself selected.", file: file, line: line)
    }

    /// Relaunches, optionally forcing a content-size category. Pins the launch tab like `setUp`.
    private func relaunch(contentSizeCategory: String? = nil) {
        app.terminate()
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchArguments = UITestLaunch.arguments(contentSizeCategory: contentSizeCategory)
        app.launch()
    }

    // MARK: - Scenario 14 · every tab is reachable, and the bar comes BACK

    /// The plain case: each of the five tabs opens, and Browse opens again from the last of them.
    ///
    /// The trailing return to Browse is the only assertion in the bundle that requires the bar to
    /// be paged BACKWARD. The bar follows the selected tab, so after Settings, Browse is behind the
    /// current page — and on a narrow iPad there is no forward chevron to reach it with.
    func testEveryTabIsReachableInThisRepresentation() throws {
        for destination in TabDestination.allCases {
            XCTAssertTrue(navigator.select(destination).tapped,
                          "Could not reach the '\(destination.label)' tab")
            assertArrived(at: destination)
        }
        let home = navigator.select(.browse)
        XCTAssertTrue(home.tapped, "Could not get back to Browse from a tab on a later page")
        assertArrived(at: .browse)
    }

    // MARK: - Scenario 14a · the same, with pagination FORCED

    /// Forces an accessibility text size so the paging route is exercised on a wide iPad too.
    ///
    /// Without this the route has zero coverage on the destination `CLAUDE.md` documents: at the
    /// default text size an iPad Pro 13-inch shows all five tabs and never pages.
    func testEveryTabIsReachableAtAccessibilityTextSize() throws {
        #if canImport(UIKit)
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad,
                          "iPad-only: iPhone's bottom bar carries all five tabs at 393pt")
        relaunch(contentSizeCategory: "UICTContentSizeCategoryAccessibilityXL")
        #else
        throw XCTSkip("UIKit-only test")
        #endif

        // Force the FLOATING representation before measuring. `tabBarIsPaginated` is false while
        // the sidebar is expanded, and the representation is system-persisted per install — so a
        // machine carrying a leaked expanded sidebar would skip this pin silently, forever.
        if navigator.sidebarIsExpanded, let toggle = navigator.sidebarToggleButton(timeout: 3) {
            toggle.tap()
            Thread.sleep(forTimeInterval: 0.7)
        }
        try XCTSkipUnless(navigator.tabBarIsPaginated, """
            This iPad shows all five tabs at accessibility-extra-large, so nothing is paged and \
            this would pass without exercising the route. It needs a floating bar too narrow for \
            five tabs: iPad Pro 13-inch at this text size, or iPad mini at any size. If an iPad Pro \
            skips here, check whether -UIPreferredContentSizeCategoryName reaches the tab bar at \
            all — set `xcrun simctl ui <udid> content_size accessibility-extra-large` by hand \
            (and restore it to `medium`) — before concluding the canvas is simply wide enough.
            """)

        for destination in TabDestination.allCases {
            XCTAssertTrue(navigator.select(destination).tapped,
                          "Could not reach '\(destination.label)' while the bar is paginated")
            assertArrived(at: destination)
        }

        // **Both directions are asserted, and each from a page that really requires it.** They fail
        // separately, and each has a fallback that will cover for it: deleting the forward sweep
        // left every pin green while this asserted only the rewind, because the sidebar route
        // reached Settings instead. Asserting it inside the loop above does not work either — by
        // the time the loop reaches Settings the bar has already paged forward for Collections, so
        // no turn is needed and the honest answer is `.none`. Both of those were measured, on the
        // mutations written to kill them.
        let home = navigator.select(.browse)
        guard case .paged(let back, _) = home.reveal else {
            return XCTFail("Browse came back by \(home.reveal), not by paging. Another route "
                           + "covered for the pager, which is what this pin exists to expose.")
        }
        XCTAssertGreaterThan(back, 0, "Browse was reached without rewinding, so the rewind — the "
                             + "step the persisted tab seed makes load-bearing — is untested.")
        assertArrived(at: .browse)

        // Now the other direction, from the first page: Settings is on the last one.
        let away = navigator.select(.settings)
        guard case .paged(_, let forward) = away.reveal else {
            return XCTFail("Settings was reached by \(away.reveal), not by paging forward. Another "
                           + "route covered for the pager, which is what this pin exists to expose.")
        }
        XCTAssertGreaterThan(forward, 0, "Settings — the tab a narrow bar pages off screen — was "
                             + "reached from page one without turning the bar forward.")
        assertArrived(at: .settings)
    }

    // MARK: - Scenario 14b · the sidebar route, in isolation, and proved not to leak

    func testSidebarRouteReachesAPagedTabWithoutLeakingTheRepresentation() throws {
        #if canImport(UIKit)
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad-only")
        relaunch(contentSizeCategory: "UICTContentSizeCategoryAccessibilityXL")
        #else
        throw XCTSkip("UIKit-only test")
        #endif
        try XCTSkipUnless(navigator.tabBarIsPaginated,
                          "Needs a floating bar too narrow for five tabs, or Settings is reachable "
                              + "without the fallback and this would prove nothing")

        let before = navigator.sidebarIsExpanded
        let outcome = navigator.select(.settings, using: [.directly, .sidebar])
        XCTAssertEqual(outcome.reveal, .sidebar, "Settings was reached by \(outcome.reveal)")
        assertArrived(at: .settings)
        XCTAssertEqual(navigator.sidebarIsExpanded, before,
                       "The sidebar route displaced the representation. It is persisted per "
                           + "install, so that leaks into every later test AND later run, and it "
                           + "reads as a two-pane layout regression in other suites rather than as "
                           + "this.")
    }

    // MARK: - Scenario 14c · the anti-pin: an unpaginated bar is left alone

    /// The one new pin that runs on the documented destination at the default text size.
    ///
    /// A helper that paged unconditionally would widen the pill and collapse two of Browse's
    /// trailing toolbar buttons into a `…` overflow (measured) — breaking scenario 6's
    /// "Analysis Tools" assertion for a reason that has nothing to do with what it checks.
    func testTheBarIsNotPagedWhenEveryTabIsAlreadyVisible() throws {
        #if canImport(UIKit)
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad-only")
        #else
        throw XCTSkip("UIKit-only test")
        #endif
        try XCTSkipIf(navigator.tabBarIsPaginated,
                      "This iPad paginates at the default text size, so it cannot demonstrate that "
                          + "an unpaginated bar is left alone. Run on iPad Pro 13-inch (M5).")

        let outcome = navigator.select(.settings)
        XCTAssertEqual(outcome.reveal, .none,
                       "A reveal ran on a bar that already showed every tab — paging and sidebar "
                           + "expansion are both observable side effects, and neither is free.")
        XCTAssertFalse(outcome.tappedAnUnhittableControl,
                       "The Settings tab was visible and should not have needed the unhittable "
                           + "last-resort tap.")
        assertArrived(at: .settings)
    }
}
