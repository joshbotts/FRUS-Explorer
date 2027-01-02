# UI test destinations runbook

Which simulators each UI suite needs, what it measured, and the commands. `.claude/rules/ui-tests.md`
holds the index (suite, devices, expected counts) and the five rules that hold for every UI run,
moved there from `CLAUDE.md`'s *Build & Test Commands* section on 2026-11-26; this file holds each
suite's full entry. The entries were moved here from
`CLAUDE.md` word for word on 2026-10-09, so that a session loads them when it needs one and not
with every request. Add a new suite's entry here, and its row to the index.

**Run the UI obstruction suite on an iPad destination** (scenario 4 covers the iPadOS
`.sidebarAdaptable` floating-top-tab-bar overlay, #238; it self-skips on an iPhone
destination — any installed iPad simulator works; check `xcrun simctl list devices available`):
```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -only-testing FRUSExplorerUITests/UIObstructionTests
```

**Scenarios 14a and 14b, the paged tab bar, need an iPad mini (A17 Pro) under iOS 27.0, in Full Screen Apps.** Both launch
at an accessibility text size and need a floating tab bar too narrow for its five tabs: 14a,
`testEveryTabIsReachableAtAccessibilityTextSize`, turns the bar to a later page and back, and 14b,
`testSidebarRouteReachesAPagedTabWithoutLeakingTheRepresentation`, reaches Settings through the sidebar and requires the
sidebar put back as it was. They skip on an iPhone, being iPad-only, and on the iPad Pro 13-inch, whose bar shows all five
tabs at that size: 2 tests, 2 passed on the mini. Expect **20 tests: 12 skipped on the iPhone and 6 on the iPad Pro**.

**Scenario 6b, *Working on:* on an iPad** (row L200, the owner's answer 1087), is `testWorkingOnIsOneLineUnderTheBarOnAnIPadHoweverItsTabsAreDrawn`.
A project's question was the navigation bar's subtitle on a wide iPad, and iPadOS draws no title and no subtitle over a list
while the tabs float over the bar (#1430). It's a line now, as on an iPhone. The test turns the iPad on its side, and with the
tabs in the sidebar and then floating, whichever the install had first, it reads Browse's first page, *My Scopes* and Search. In each there must be one line and only one, since Browse's two
columns could each draw their own; it must stand under every bar at the top; its words must be readable in its picture, so
nothing is drawn over it; and a finger on it must open nothing. Scenarios 15 and 16 read the same line, where they read the
subtitle. Scenario 6 stays an iPhone's, for the Back button in its second half.
**It runs on an iPad mini (A17 Pro) under iOS 27.0 as well, in Full Screen Apps, and only there is the finger a guard.** The
mini's list has to be scrolled for *My Scopes*, which puts *People* under the line, and the log then says `with People under it`.
On the larger iPads the list fits, and nothing lies there. Until the line had a tap of its own (`e553f0a2f`) a finger on it
opened *People* on the mini, each time, and on an iPhone 17 at the largest standard text size. Not in *All Volumes*, in six tries.
**The test doesn't ask `isHittable`.** With a row of a list under the line and nothing over it, XCTest called the line not
hittable, on the mini and on the iPhone (and hittable where the question was longer). The app's own accessibility
(`accessibilityHitTest`) answers with the line there.
**Measured** on 2027-01-01 (`d1f988083`): of the suite's 20 tests 8 passed and 12 skipped on an iPhone 17 under iOS 27.0 (303 s), and
14 passed and 6 skipped on an iPad Pro 13-inch (M5) under 27.2 (488 s). The line stood at y 91 to 105.5 in Browse and *My Scopes*,
under a bar that ended at 86, and at 227 to 241.5 in Search, under its buttons, with the tabs either way.
**With the line's own tap** (`e553f0a2f`, the same day): 1 of 1 on the mini (83 s), where the log has `with People under it` at *My
Scopes*; the four scenarios that show the line, 4 of 4 on the iPad Pro 13-inch (280 s); and scenario 6 on the iPhone 17. The app
before it fails the mini's run at *My Scopes*: after the tap the bar reads *People*. 14a and 14b passed on the mini (90 s).

**`BrowseNestedSectionTests` (#1301) must run on BOTH an iPad and an iPhone, and one destination
gives you only one idiom's layout tests.** The suite self-skips on the wrong idiom in both
directions: `testNestedSectionsLoadInTwoPane` needs a pad idiom *and* 820 pt of content width (it
skips on any iPad below the two-pane gate, naming the width it measured), and
`testNestedSectionsLoadOnPushPath` — the non-regression control for the `.navigationDestination`
path — needs a phone. Each reports the other as a **skip**, not a pass. **Round 3 adds a THIRD
iPad-only test**, `testASecondVolumeFromRootSearchLoadsItsOwnStructure`, which walks
`.volume → .volume` from the corpus root's search; it skips on a phone with the other two-pane one.
The **four** round-2 tests (the failure row and its Retry, the in-flight spinner, the cold-index
kick, the late-pipeline kick) and round 4's **fifth** (the progress kick, driven by finishing the
cold fixture's download while its compilation is open — the only loader on the download → open →
browse path) are idiom-agnostic and run on whichever destination you give it — the in-flight one is
the test that kills the pre-load-drawn-as-rows mutant, so a run that reports it missing has lost
the guard, not a spare. **#1363 adds three**: `testLevelStateSurvivesBackInTwoPane` is the guard —
the root's own search left for a document, then Archives (a closed era, a lens switch that must
EMPTY the collection search, the collection search, a collection's Show-all list left for its sixth
volume), All Volumes and Editors, each left and returned to with Back. It needs the iPad two-pane
IN PORTRAIT, which it sets (a document takes the list pane down only under 1100 pt), so on an iPad
Pro 13-inch it needs the tabs as a floating bar: with the tab sidebar showing — it persists per
install — portrait is under the 820 pt gate and the test skips like the reproduction, naming the
width. `testLevelStateSurvivesBackOnPushPath` walks the same levels on a phone as the control,
which passes with or without the per-level memory; only its lens-switch step can fail, that rule
being the same in both layouts. `testLevelStateSurvivesTheTwoPaneGate` carries the root's search
and a narrowed Archives across the 820 pt gate and back, so it needs an iPad whose portrait is below
the gate: **iPad mini**. On the iPad Pro 13-inch portrait is already two panes and it skips, naming
the width. Both iPad tests put the device back in the orientation they found. **L175 adds two**, a
volume's Persons and its Sources before the volume is indexed (`FRUS_UI_TEST_SEED_FRONT_LISTS=1`
gives the fixture both lists, over the cold seam): each page says that the volume has the list, and
the list takes its place once **Index Now** has run, with the page still open. They run on either
device. Expect **13 tests with 3 skipped on iPad Pro 13-inch** and **13 with 4 skipped on iPhone**, so
the honest pair is the first two commands; the third is the gate. Measured on iOS 26.5 and on iOS 27.0
(the iPad Pro 13-inch suite, the phone's control and the gate on iPad mini, each with the flags below):

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -test-timeouts-enabled YES \
  -default-test-execution-time-allowance 1500 -maximum-test-execution-time-allowance 1500 \
  -only-testing FRUSExplorerUITests/BrowseNestedSectionTests

xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 600 \
  -only-testing FRUSExplorerUITests/BrowseNestedSectionTests

xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad mini (A17 Pro),OS=27.0" \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 600 \
  -only-testing FRUSExplorerUITests/BrowseNestedSectionTests/testLevelStateSurvivesTheTwoPaneGate
```

**The late-pipeline test and the progress test release their seams themselves** (2026-10-11). Each
used to hold its seam back for a number of seconds counted from launch, 25 for the pipeline and 30
for the seeded download, and then check the screen it expected to find in the meantime. On iPhone 17
(iOS 27.0) the walk to the compilation took 46 to 50 seconds that day, each query 2 to 3.5, so the
pipeline had attached and the volume was indexed before either test looked, and both failed on their
own premise, on `v2` @ `af64ceae` as on a branch. Now `FRUS_UI_TEST_HOLD_PIPELINE=1` and
`FRUS_UI_TEST_FINISH_SEEDED_DOWNLOAD_ON_SIGNAL=1` hold each seam until the test posts a Darwin
notification (`notify_post`, which crosses from the runner to the app in one simulator), and each
test posts it once it has seen "Preparing your index…" ("Search Index Unavailable" until L173) or "Not
Indexed Yet" ("Index Required" until L175). `BrowseSeamSignalTests`
(unit target) holds the names the two sides share. **Give the suite 600 seconds a test on the
iPhone, not 300, and 1,500 on the iPad:**
`testLevelStateSurvivesBackOnPushPath`, the phone's control, took 368 and 358 seconds in two runs
that day, the second with the load average under 8, so the 300 the commands above used to pass
ends it as a failure with no assertion failed.

**The suite's walk opens the fixture's own subseries, by name** (2026-10-11). It launches with
downloaded volumes only and used to tap the first row labelled "Subseries". The UI-test app shares a
simulator's volumes with every other run on it, so a simulator that holds a real volume lists more
than one subseries: on an iPad Pro 13-inch (iOS 27.0) holding `frus1964-68v01` and `v02`, the first
match was "Subseries 1964-68, 35 volumes" and the test failed one step on, with "The seeded volume's
row did not appear in the subseries list". An iPhone 17 under iOS 26.5 that held another session's
volumes had failed with the same message that afternoon. The walk now asks for "Subseries 1961-63".

**Since A12 (#1694, 2026-10-20) every walk to the fixture volume names its subseries the same way**:
`CompilationDocumentsTests`, `TwoPaneDocumentTests`, `BrowseRootSelectionTests`' Continue reading
test and `AuxWindowCloseTests`' Research rail cases. Three queries still take the first subseries
row, and need no more: `UIObstructionTests`' row, `AuxWindowCloseTests`' launcher mark and
`BrowseRootSelectionTests`' first test. None depends on which subseries its row belongs to, and their
launches do not narrow Browse to downloaded volumes, so the simulator's volumes do not change which
row comes first. The iPad Pro 13-inch (M5) under iOS 27.0 (`9AB3A0C9`) still held `frus1964-68v01`
and `v02` beside the fixture on 2026-10-20, so the code before A12 misfires there in all four walks:
each opened "Subseries 1964-68, 35 volumes" and failed one step on, at the fixture volume's row.

**A typed search is waited for in its field** (2026-10-11). `typeSearch` read the field in the
statement after `typeText` and, on the iPad Pro 13-inch (iOS 27.0) with another job running on the
Mac, got "Bator Pape" where "Bator Papers" had been typed: `testLevelStateSurvivesBackInTwoPane`
stopped on that precondition. The read now waits up to 30 seconds for the field to hold the text.
**On the iPad that test needs more than ten minutes now, and one flag does not give it them.** Run by
itself on that iPad the same evening, with the load average under 7, it passed in 677 seconds. A test
gets the DEFAULT allowance, 600 seconds, whatever `-maximum-test-execution-time-allowance` says above
that: it was ended at ten minutes twice, still walking, once with the maximum at 600 and once with
the maximum alone at 1,500 ("exceeded execution time allowance of 10 minutes"). Pass
`-default-test-execution-time-allowance` with it, as the iPad's command above does. (A maximum under
600, like the 300 other entries pass, does cap.)

**On the iPad Pro 13-inch (M5) under iOS 27.0 (`9AB3A0C9`), `testASecondVolumeFromRootSearchLoadsItsOwnStructure` fails on `v2` itself (measured 2026-11-16, L21, #1921).** It stops at its premise, "The first volume did not open on its 'Download Required' placeholder", after it types `frus1945Malta` into the root's search and taps the result: twice on L21's branch and once on `v2` at `6a859422`, which no row of L21 touches. The simulator held three volumes, Malta not among them. The suite's other tests passed on that iPad, 7 with 3 skipped, `testLevelStateSurvivesBackInTwoPane` among them. On the iPhone 17 under 27.0 (`80CF0F18`), the late-pipeline test and `testNestedSectionsLoadOnPushPath` failed at their premises in the suite's full run, and each passed when run alone again with the Mac quiet (load average 4): the timing the late-pipeline note above describes. Not investigated further. R5's bullet in the plan of record has it.

**Settled by R5 (2026-11-18), in test code.** The 13-inch iPad's failure is the page, not the walk: the volume's page opens on its Editors' Annotations (#1860), its tags and its top subjects (#1905), which fill that iPad's pane, so the placeholder below them is out of the lazy List's tree until it is scrolled to. The failure's saved tree ended in the subjects, Malta's sixteen editorial notes above them. The test now scrolls to the placeholder, up to eight swipes, before it requires it. Measured after on the same iPad, warmed and given 600 s: passed (99 s).

**`TopicIndexArrivalTests` (#1365) must run on an iPad two-pane AND an iPhone. It never skips, so
either destination alone reports green.** Its guard for the iPad's Back,
`testBackFromAVolumeKeepsTheAreaAndTheSearch`, works only in Browse's two-pane. There a covering
volume opened from a topic's sheet replaces the Topic index, and Back mounts a new one. A phone's
navigation stack keeps the index alive under the volume, so on an iPhone the test is a control that
passes with or without the fix. Measured: round 1's view-held state failed it on the iPad Pro
13-inch and passed it on an iPhone 17e. `testTopicsRowAfterAHandOffOpensTheWholeIndex` also has a
two-pane-only step (the Topics row tapped beside the narrowed index). The suite chooses its path from
the screen (no Back in the bar at the index means two panes). It does not skip and does not say which
path it took, so an iPad under Browse's 820 pt gate (an iPad mini, in the portrait the suite forces)
silently runs the phone path. Use the iPad Pro 13-inch, and confirm the two-pane in the activity log:
Back from the volume taps the detail pane's own "Back", not the bar's. No unit test stands in for it.
`SubjectIndexGroupingTests.aDeliveryLandsOnceAndAReMountRestores` drives `HostState` alone and cannot
see an index view that keeps its own state instead of the host's. Expect **3 tests, 3 passed, on
each** (measured on the iPad Pro 13-inch (M5) on iOS 27.0 and an iPhone 17e on iOS 26.3):

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300 \
  -only-testing FRUSExplorerUITests/TopicIndexArrivalTests

xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300 \
  -only-testing FRUSExplorerUITests/TopicIndexArrivalTests
```

**Under iOS 27.0 on the iPhone 17 (`80CF0F18`), two of the three fail on `v2` itself (measured 2026-11-15, L15, #1905).** `testAreaDoorReplacesTheSearchEveryTime` and `testBackFromAVolumeKeepsTheAreaAndTheSearch` stop in `revealTopicSearch()`: the index is open and listing its rows, but the screen has no search field and no Search button in a navigation bar ("Search fields: none"), with the tab shell's *Local Only* banner up. The same two failed with the same message on `v2` at `7918075f`, before L15, warmed and given 600 s; `testTopicsRowAfterAHandOffOpensTheWholeIndex` passed on both. The iPad Pro 13-inch (M5) under iOS 27.0 (`9AB3A0C9`) passed 3 of 3. So the iPhone's half of the guard does not run under iOS 27.0 until the test finds the field where iOS 27 puts it; it was measured green on an iPhone 17e under iOS 26.3. Not investigated further.

**Settled by R5 (2026-11-18), in test code.** Under iOS 27.0 a phone keeps the pushed index's search field in the navigation bar's drawer, out of the accessibility tree, until the list is pulled down, as Mail's is: a probe on the iPhone 17 (`80CF0F18`) found no field on arrival, *Search subjects* after one pull of the list, and none again after a scroll up, and its screenshots show the field above the caption once pulled. So a reader has the field; the test did not pull. `revealTopicSearch()` now pulls the list down on a phone before it looks for the iPad's bar button. After the fix, on the iPhone 17 under 27.0, warmed and given 600 s: **3 tests, 3 passed** (309, 256 and 126 s); and on the iPad Pro 13-inch (M5) two-pane (`9AB3A0C9`), which the pull never reaches, 3 passed (339, 328 and 285 s). The plan of record's R6 still looks for the field on a device.

**`CollectionEditorTitleTests` (#1359, #1415, #1413) must run on an iPhone AND an iPad, and only the iPhone guards the
push-over and the Collections-tab exit.** On a compact width Collection settings is PUSHED over the editor; on a regular
width it is a sheet, which covers nothing and fires no `onDisappear`. So the push-over test
(`testContentAloneDoesNotNameANewCollection`) can fail on an iPhone and cannot fail on an iPad, and the three tab-tap
tests — `testAnUntouchedCollectionLeftFromItsSettingsIsDiscarded`, and #1415's
`testANameTypedInSettingsSurvivesTheCollectionsTab` and `testFieldsSetInSettingsSurviveTheCollectionsTab` — need the
pushed screen and skip on the sheet route. #1413's three Section defaults tests run, and can fail, on both idioms: all
three failed on the pre-fix editor on iPhone 17 and on iPad Pro 13-inch (M5). Expect **9 tests with 0 skipped on iPhone
17** and **9 with 3 skipped on iPad Pro 13-inch (M5)** (8 and 8 until #1704). The suite passed on an iOS 27.0 iPhone 17 when it had its first
3 tests (pass the iOS 27 timeout flags below), and all 8 ran on an iOS 27.0 iPad Pro 13-inch (M5) on 2026-10-01 with
those flags, 5 passing and 3 skipping; all 9 ran on both on 2026-10-17 (below).
**A third destination guards #1450: iPad Air 11-inch in portrait, which the suite sets.** There the toolbar folds
＋ Add into its ⋯ overflow (⚙ Collection stays in the bar, and Collection settings is still the sheet), and the suite,
which looked for the menu in the bar alone, failed in `addSectionHeading()` before testing anything. Lane K3 measured
that on the one test that then added a heading; the other three came with #1413. Both suites in the file now open the
menu through `CollectionEditorAddMenu.open`, which looks in the overflow too (the lookup `CollectionProseRowRestTests`
already had), and each call prints `[CollectionEditorAddMenu] opened from …`. Measured on iPad Air 11-inch (M4), iOS
26.5, 2026-10-01: **8 tests with 3 skipped and none failed**, the four heading tests each opening the menu "from the
toolbar's overflow menu"; with the bar-only lookup put back, **those four failed** ("The editor has no Add menu"), 3
skipped and 1 passed. Neither of the other two devices folds the menu, so on them that line never names the overflow
and a change to the helper is unexercised: run the Air too.
**#1704 added a ninth test, `testLinkToSavedSearchOpensOverCollectionSettings`, and only the iPads guard it.** It opens
Collection settings, taps Link to Saved Search… (the launch seeds the search it needs, `FRUS_UI_TEST_SEED_SAVED_SEARCH`),
and requires the picker to open over the settings and the pick to show in them. On a regular width the settings are a
sheet, and before the fix the picker's sheet hung on the editor beneath it, so the tap opened nothing. Measured on the
code before the fix, 2026-10-17: it failed on iPad Air 11-inch (M4), iOS 26.5, and on iPad Pro 13-inch (M5), iOS 27.0,
each with "opened no picker. Bars: Collection settings | New Collection" while the app logged SwiftUI's "Currently, only
presenting a single sheet is supported."; on iPhone 17, iOS 27.0, which pushes its settings screen, it passed: there it
is the control. With the fix it passed on all three, alone, inside the 300 s allowance: 218 s on the iPad Pro, 222 s on
the Air, 196 s on the iPhone. It skips on no device. **The seeded search matches nothing, on purpose** (`UITestSavedSearchSeeder.keywords`): with
"missile" the iPad Pro 13-inch simulator's own volumes gave the linked collection 22 documents, the editor's live preview
drew them, single queries took up to 67 s, and the test ran out its allowance in its last step, Done, though the run's
screen recording shows the sheet gone 2 s after the tap. **On iPad Pro 13-inch (M5) under iOS 27.0 the
runner twice failed before the test began**, "Timed out waiting for AX loaded notification", and the simulator's
SpringBoard was being killed (`launchctl list` showed it at -9) when the app was launched by hand with a volume seed;
`simctl shutdown` and `boot` cleared the runner's failure, as the next run showed. Read a run that executes no test as the
simulator's, not the suite's.
**Every wait in the suite is 30 s, and it needs 600 s a test** (2026-10-17, plan of record §6g). Since Xcode 27.1
(installed 2026-10-16) one XCUI query on these screens takes seconds: in #1704's runs a query for a control by its
identifier took 4 to 13 s at a run's median, and up to 28 s, against about a second for one by label, on all three
devices and on a quiet Mac too. XCTest first checks a wait's condition about a second after the wait begins, so a 5 s wait
ran out while that first check was still running, whatever the screen showed. #1413's three Section defaults tests
(`testTheEditorShowsASubtitleSetInSectionDefaults`, `testASubtitleSetInSectionDefaultsSurvivesTheEditorsNextEdit` and
`testADescriptionSetInSectionDefaultsSurvivesAToggleInTheSameSheet`) wait for the sheet to go in an `XCTWaiter` of their
own, which checks nothing more once it runs out, so all three failed "The Section defaults sheet did not close" on iPhone
17 (iOS 27.0), iPad Air 11-inch (M4) (iOS 26.5) and iPad Pro 13-inch (M5) (iOS 27.0), on `v2` itself (`b3272d86`, built in
a control worktree) as on #1704's branch. `waitForExistence(timeout:)` does check once more after it runs out, and that
second check is all that kept the suite's other 5 s waits passing: all 61 waits for a control by identifier in #1704's
runs ran past their 5 s. Every wait is now the suite's `patience`, 30 s; a wait that is met returns at once.
**Measured on 2026-10-17 with the commands below:** iPhone 17 (iOS 27.0) **9 tests, 0 skipped, 0 failed**, in 1,514 s;
iPad Air 11-inch (M4) (iOS 26.5) **9, 3 skipped, 0 failed**, in 1,081 s; iPad Pro 13-inch (M5) (iOS 27.0) **9, 3 skipped,
0 failed**, in 1,222 s. In each run all five waits for the Section defaults sheet to go took longer than 5 s (up to 11.6 s
on the iPhone, 7.6 s on the Air, 8.1 s on the iPad Pro), and 22 to 29 of a run's 102 to 124 waits did. The Section
defaults tests took 139 to 348 s on the iPhone, 166 to 266 s on the Air and 191 to 342 s on the iPad Pro; in #1704's
control with a 30 s wait they took 326 to 430 s on the Air, and in #1704's run of the whole suite the 300 s allowance
ended `testContentAloneDoesNotNameANewCollection` on the iPad Pro (it passed alone in 191 s, given 600). Hence 600 s.
**Since L44, #1413's three tests set a switch in the Apparatus step**, which holds the colophon, the project stamp and the
query log now that a section's sheet holds none of the collection's fields:
`testASwitchSetInTheApparatusStepIsShownWhenItOpensAgain`, `testASwitchSetInTheApparatusStepSurvivesTheEditorsNextEdit`
and `testANoteSurvivesASwitchInTheApparatusStep`. Each still adds a section heading through the Add menu first, so the
Air's overflow lookup is exercised as before, and `reveal` drags under the step's own bar where it is showing.
`testFieldsSetInSettingsSurviveTheCollectionsTab` reads the fields that stay in Collection settings. **Measured on L44's
code:** on the iPhone 17, on `cb1b9beb`, 9 tests, 0 skipped, 0 failed, the three Apparatus-step tests in 271, 279 and 243 s; on the iPad Pro 13-inch (M5), 9 tests, 3 skipped (the three tab-tap tests), 0 failed, the three in 245, 268 and 305 s; on the iPad Air 11-inch (M4) under 26.5, 9 tests, 3 skipped, 0 failed, the four heading tests each opening the Add menu from the toolbar's overflow, the three in 262, 282 and 293 s.

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/CollectionEditorTitleTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600

xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.0" \
  -only-testing FRUSExplorerUITests/CollectionEditorTitleTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600

xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Air 11-inch (M4),OS=26.5" \
  -only-testing FRUSExplorerUITests/CollectionEditorTitleTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`SelectionEditMenuTests` (#1540) must run on an iPhone AND an iPad, and it lives in
`ResearchReadingStaysInTabTests.swift` — so `-only-testing FRUSExplorerUITests/ResearchReadingStaysInTabTests` runs a
different suite and none of these, while reporting green. Name the type.** It long-presses a word in the reader and reads
the system edit menu, which leads with two colours, *Highlight* with all seven in it (L207), Excerpt, Look Up in NARA and
Note. The menu shows what fits and puts the rest behind ›, and the two idioms split it differently: at the default text
size an iPhone 17's row held four dots and Excerpt until L207, an iPad Pro 13-inch's those and Look Up in NARA, so Look Up
in NARA was reached through › on one and from the row on the other. The suite skips on neither. Expect **6 tests, 6
passed, on each**: L207 added two, a colour from the list with the highlight's card, and a colour's name from Settings to
the menu and Research. (Four were measured 2026-11-16 on iPhone 17 and iPad Pro 13-inch (M5) under iOS 27.0 and on iPhone
17 under 26.5; #1540 measured both under 26.5.) Its unit half is `FRUSExplorerTests/SelectionEditMenuItemTests`, which also
pins the clear that follows a chosen item.

**It holds its press 3 s, taps the word when the press raises no menu, and finds the › under either of UIKit's names
(2026-11-16).** Under iOS 27.0 the edit menu comes only when WebKit's selection has landed before the press lifts; one
that lands after it leaves the word selected, its handles drawn, with no menu, and a long press over that selection
raises none either. The 1.2 s press the suite made until then lifted too soon on the iPhone 17 in all six runs, 12 s
after the page rendered as at 1 s, so all four tests failed on *On screen: []*, on `v2` at `915bcb79` too, as L19
(#1919) found with `v2` as its control. Held 2 s or 3 s it raised the menu in 3 of 3 runs each, the lookup opening on
*Synthetic*. A 3 s press still raised none in 1 of 14 tries on the iPhone 17 and 2 of 19 on the iPad Pro 13-inch (M5),
each on a slow page (the three lookups of the paragraph XCTest makes as it presses took 3.2 to 6.7 s each, against 1.4
to 3.1 s where the press raised the menu), and pressing again did not help (twice on the iPad, once on the iPhone); a
tap on the selected word raised the whole menu, which a probe (not kept) measured after a 1.2 s press had left the word
selected and a 3 s press had raised nothing: 2 of 2 on the iPad and 1 of 1 on the iPhone, the lookup opening on
*Synthetic*. So the suite presses 3 s, taps the word when no menu comes, and presses again, three presses at most; a
run's log prints `press N of 3 raised no edit menu; tapping the word` each time it taps. L19's long press of 1.2 s by
hand raised the menu, so the app's menu was never in question. The menu's › is `Next Page` under 27.0 (`Forward` under
26.5), which is also the name of the floating tab bar's pager, so the suite takes the one level with the menu's items.

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300 \
  -only-testing FRUSExplorerUITests/SelectionEditMenuTests

xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.0" \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300 \
  -only-testing FRUSExplorerUITests/SelectionEditMenuTests
```

**`NoteEditorUnsavedChangesTests` (#1919, IPA-2, in `ResearchReadingStaysInTabTests.swift`) runs on an iPhone and an
iPad, and nothing skips.** It opens the seeded note (`FRUS_UI_TEST_SEED_NOTE=1`) from Research ▸ All Notes and types
into its body. A swipe down on the editor must ask **Discard Changes?** and keep the editor and the typed words; on an
iPad a tap beside the form sheet must leave the editor open with them, which only the iPad's run drives; Discard asks,
and Discard Changes closes the note as it was. **The tap beside the sheet asks nothing**, measured on the iPad Pro
13-inch (M5) under iOS 27.0, where the suite's first iPad run required the dialog there and failed: UIKit ignores a
touch outside a sheet it holds modal (`interactiveDismissDisabled`) and reports no attempt, so the tap is refused
silently, which loses nothing. Its second test requires Delete to ask All Notes' question, *This note will be
permanently deleted.*, and its third that an untouched note closes on a swipe and that Save asks nothing. **The swipe's
dialog comes through a relay**: `interactiveDismissDisabled` refuses the swipe, and UIKit then calls
`presentationControllerDidAttemptToDismiss` on the sheet's delegate, SwiftUI's own, for which SwiftUI gives no callback;
`SheetDismissAttemptHook` puts a relay in the delegate's place that forwards everything and hears that call (DEBUG
builds log it under the `NoteEditorGuard` category). `dismissalConfirmationDialog` guards a window, not a sheet, so it
is the Mac's alone. **Under iOS 27.0 both dialogs hang from their buttons as popovers on the iPhone too**, with no
cancel button, so the suite closes one by a tap outside it, at the region's left edge and 45% down. At the window's foot
that tap met a keyboard the swipe had left up (iPhone 17, one run of three) and closed nothing. **Measured on L19's
final code, iOS 27.0:** 3 of 3 on the iPhone 17 (106, 147 and 63 s) and on the iPad Pro 13-inch (M5) (105, 169 and 65
s). **On the code before L19** the swipe's test fails at its dialog, with the editor gone and All Notes showing, and
Delete's at its dialog, with the note gone (iPhone 17); on the iPad Pro 13-inch (M5) Delete's crashes the app, which
builds the editor again around the deleted note as All Notes' sheet closes and traps reading it
(`ResearchNoteEditorViewModel.readable` is the fix); the untouched note's passes on that code, as it must (iPhone 17).
**On a simulator just booted, run one test first**: on 2026-11-16 the first test launch after a boot crashed the runner
or timed out.

**`AllNotesFollowsOtherDevicesTests` (R6a, F4, in `ResearchReadingStaysInTabTests.swift`) runs on an iPhone and an iPad, and
nothing skips.** It opens Research ▸ All Notes with the seeded note (`FRUS_UI_TEST_SEED_NOTE=1`), then has the app add a
note, *A note from another device*, and delete the seeded one, each on a Darwin signal
(`FRUS_UI_TEST_NOTES_ON_SIGNAL=1`; `UITestBrowseSeams.Signal.addNote` and `.deleteNote`), through a second `ModelContext` on
the app's container, as an iCloud import writes, never through the screen; and requires the open list to show the first and
drop the second within 10 s. The UI-test store is in memory, and a second context's save reaches Research's live query
there too: the fixed code passes. **On the code before R6a** it fails at the added note (iPad Pro 13-inch (M5), iOS
27.2): the screen drew a snapshot it fetched when it appeared, in place of the one Research refreshes (R6, X2 and X3).
**Measured on R6a's code, iOS 27.0:** passed on the iPhone 17 (56 s) and on the iPad Pro 13-inch (M5) (55 s, at a second launch: at the first the simulator's `backboardd` aborted in Metal, #1620's frames, and the runner restarted), with
`NoteEditorUnsavedChangesTests`' three, which guard L19's delete path, passing beside it on each.

**`CollectionFollowsOtherDevicesTests` (L212, in `CollectionEditorTitleTests.swift`) runs on an iPhone and an iPad, and
nothing skips.** Each of its two tests opens the seeded parts collection (`FRUS_UI_TEST_SEED_PROJECT=parts`), then has the
app change its heading and its note, and add a heading under them, on a Darwin signal
(`FRUS_UI_TEST_COLLECTION_ON_SIGNAL=1`; `UITestBrowseSeams.Signal.changeCollection`), through a second `ModelContext` on the
app's container, as an iCloud import writes; and requires the open editor to show it within 10 s. The first test then types
a letter in the note, and on a second signal (`.answerCollection`) the app saves what the screens hold and writes the stored
note over the heading, where the test reads it: the letter must be in the new note and not in the old one. The second adds a
heading as a reader does, leaves the collection and opens it again: the row that the other device added must still be there.
**They're the only tests that fail if the app's launch stops starting `OtherWriters`** (`bootDownloadManager`):
`AnOpenCollectionTests` and `OtherWritersTests`, in the unit target, start one themselves. **They guard the words, and not
the row.** With `OtherWriters` not started, both fail on both devices: the open editor shows neither the new heading nor the
new note, and a heading added there puts the old ones back in the store. The other device's row comes onto the screen and
stays all the same, since the list of collections behind the editor reads it again within a second. What holds the row is
`OtherWritersTests`, under iOS 27.0 or earlier, where a save of a changed collection puts its whole list of rows back as it
was last read. **Measured on L212's code:** 2 passed on the iPhone 17 under iOS 27.0 (41 s) and on the iPad Pro 13-inch (M5)
under iOS 27.2 (52 s) on January 1, 2027, and on an iPhone Air and an iPad Air 11-inch (M4) under iOS 26.5 (35 and 46 s) on
January 2.

**`AddToCollectionAnnouncementTests` (#1919, A11Y-3, in `ResearchReadingStaysInTabTests.swift`) runs on an iPhone and an
iPad under iOS 27, alone, on a simulator shut down before it.** It opens the seeded note's document, `d2`
(`FRUS_UI_TEST_SEED_NOTE_DOCUMENT=d2`), which the seeded collection does not hold, and the rail's Collections ▸ Add to
Collection; then turns VoiceOver on through iOS 27's VoiceOver service, moves its cursor to the collection's row and
double-taps, as a VoiceOver reader activates a row: the service moves VoiceOver and reads its speech but activates
nothing, and with VoiceOver on a single tap only moves its cursor. It reads the speech four times a second for eight
seconds and requires *Added to “UI Test Unattached Collection”*, which the sheet's closing must not cut off. Run it as
`SearchResultVoiceOverTests`' cases are run, and for the same reason (its entry above): once the service's speech has
been read, `disable()` leaves VoiceOver on under Xcode 27.2. **Measured on L19's code, iOS 27.0,** each run alone on a
simulator shut down before it: passed on the iPhone 17 (128 s) and on the iPad Pro 13-inch (M5) (84 s). **On the code
before L19** (iPhone 17) it fails: VoiceOver said the row's name, *UI Test Unattached Collection, 1 document*, and then
the sheet's grabber, and nothing of the add.

**`RailAtCompactWidthTests` (#1919, IPA-6, in `ResearchReadingStaysInTabTests.swift`) is iPad-only.** A document opened
from Project Home reads inside a form sheet, which reports a compact width. The test opens the seeded note's document
from Research at full width and turns the rail on there if it is off, so that the stored setting is on: the setting is
read as stored, never pinned by a launch argument, since an argument-domain default cannot be overwritten and would hide
the very write it guards against. Then Project Home ▸ Recently Read opens the same document in the sheet, where the
toggle must read off with no rail shown; a tap opens the rail as a sheet, with its tiles; a swipe closes it; and back at
full width the document must show its rail column again. **It leaves the simulator's stored rail setting on.**
`AuxWindowCloseTests` and `TwoPaneDocumentTests`, which need the rail, have pinned it open for themselves since L166
(`AuxWindowCloseTests`' entry below). An iPhone skips it. **Whether the
toggle reads on is not asked**: on the code before L19 XCUI read the toggle unselected while it was drawn on, tinted, in
the run's own screenshot, so an `isSelected` check there could not fail; the tap is the guard. **Measured on L19's
code:** passed on the iPad Pro 13-inch (M5), iOS 27.0 (191 s, with the binding below; 149 s before it). **On the code
before L19** it fails at the tap, which there turned the stored setting off and opened nothing.

**`testNarrowingTheWindowWithTheRailOpenCrashesNothing` resizes the window (R6a, F8).** It needs Windowed Apps
(Settings ▸ Multitasking & Gestures) and skips, naming the setting, where the window does not narrow; run it on the iPad
Pro 13-inch (M5) under `OS=27.2`, allowing 900 s. It relaunches with the rail's five sections pinned open, turns to
landscape, widens the window by its corner grip and opens the document with its rail column, then narrows the window to
its least width and widens it again twelve times at 300, 900 and 2,000 pt/s, requiring after each that the app runs,
the column is back and no sheet is left over the reader (`PopoverDismissRegion`). None of its speeds is fast: a fast
corner drag has crashed the simulator's `backboardd`. Three things measured on that iPad under iOS 27.2 on 2026-11-19:
- **XCUI reports SpringBoard's frame in portrait while the window's frame and the drags are in landscape**, so a drag to
  "the screen's right edge" narrowed the window; the test takes the screen's width from the frame's longer side.
- **The narrowed window is 375 pt wide and iPadOS centres it** (x 329–704 in portrait, 501–876 in landscape), at compact
  width in both orientations.
- **A launch's indexing can raise the FRUS Research Guide** over the window; the test pages it closed.

**On the code before R6a** (`v2` at `10f2fc31`) it fails at narrowing 1: an empty 580 × 660 pt form sheet is left over
the reader. It was the sheet SwiftUI made of the open `.inspector` as the width turned compact, which is the host 1.0
(1823) crashed in on the owner's iPad (R6, PD21). That code never crashed in the simulator, in 24 narrowings (12 in
portrait, 12 in landscape with every section open), so the sheet is what the test sees, not the crash; handing the rail
`AppState` alone failed the same way. Since R6a the column is the reader's own (`DocumentView`, a trailing
`.safeAreaInset`), and SwiftUI makes no sheet of it. **Measured on R6a's code:** the suite's 2 tests passed, the
narrowing test in 558 s.

**`testUnderReadAResizeAcrossBrowsesTwoPaneWidthKeepsTheRail` resizes the window under Read (L37, F11).** The suite's
other two tests launch under *Open Documents In* ▸ Remember Last, which writes no rail setting at an open, so neither
could see F11: a resize across Browse's two-pane width builds the reader anew, and its per-open task applied the setting
again. This one launches under Read with `-frus.filterDownloadedOnly YES`, turns to landscape, widens the window, and
opens the fixture's first document in Browse's two-pane layout by `TwoPaneDocumentTests`' walk (Subseries ▸ Subseries
1961-63 ▸ Kennedy-Khrushchev ▸ UI Test Compilation, Index Now on a cold run, UI Test Document One). It requires the
document opened without its rail (Read applied), opens the rail from its toggle, narrows the window to its least width,
where Browse draws its one-pane stack at compact width, widens it to the two-pane layout again, and requires the rail
still open. (At a document below 1,100 pt of content the two-pane layout gives up its list pane, and beside the tab
sidebar the widened window's reader fills the layout, its own Back above it: the layout, not the list, is what the
gate switches.) Then it goes Back to the compilation and requires UI Test Document Two to open without its rail, since
Read still applies to a different document, and turns the rail on again so that the stored setting is left on. It
needs Windowed Apps and skips without it, as the narrowing test does. Two traps the walk met on its first runs, both
in landscape: a lazy list leaves a row below the fold out of the tree, and the volume's Editors' Annotations put its
compilation well below the fold, so the walk scrolls before it gives a row up; and `app.swipeUp` scrolled nothing,
since XCUI reports the app's frame in portrait and the swipe's centre fell in the list pane, so the walk drags in the
window's own frame, at 80% of its width.
**On the code before L37** (`v2` at `5fba4c9a`, iPad Pro 13-inch (M5), iOS 27.2, Windowed Apps) it fails at the
widened window, the rail closed, in 277 s, after every step before it held. **The brief's confirmation, on the same
code:** the same steps under Remember Last (a twin of the test, run once and not committed) passed in 246 s: the rail
stayed through both crossings, so the setting applied again at the rebuild is what closed it.
**Measured on L37's code** (the same iPad, iOS 27.2, Windowed Apps): the suite's 3 tests passed, the Read test in 287 s,
the narrowing test in 566 s and the first in 210 s, and the first passed under `OS=27.0` too (194 s). The reader's
`ReaderRebuild` log line named 64 rebuilds over that run, every one either 0.00006 to 0.155 s after a reader of the
same document stopped or while one still showed it, so both orders SwiftUI stops and starts the two readers in were
met; the rule's window is one second. **XCUI's screenshots in landscape are portrait-sized**, as its frames are, so
the rail column at the window's right edge falls outside the attachments: read the assertions, which ask for the
rail's Cite tile, not the pictures.

**`testUnderReadReturningToTheReadersTabKeepsTheRail` returns to the reader's tab under Read (L109, #2043).** The
reader's per-open task runs again each time the reader comes back to the screen, and before L109 it applied *Open
Documents In* again at each such run unless L37's ledger read a rebuild, which a return seconds later is not. Now only a
newly opened document takes the setting: the reader tells an open from a return by the document it last ran for
(`DocumentView.readerStart`), and Browse's two-pane layout, which shows each document in one reused reader, tells it that
the path went **Back** (`BrowserViewModel.pathWentBack`; the owner's answer 230: Back keeps the rail too). The test
launches under Read with `-frus.filterDownloadedOnly YES`, turns to landscape and widens the window as the resize test
does, and skips under the 1,100 pt that is sure of the rail's column (a compact width draws the rail as a sheet, which
covers the tab bar). It opens the fixture's first document in Browse by the same walk, requires it opened without its
rail, opens the rail, chooses Search, waits 3 s, longer than the ledger's second, chooses Browse again, gives the task
3 s to run and requires the rail still open; before its verdict it turns a closed rail on again, so the stored setting is
left on. **Back is not driven here**: no fixture document links to another, and Back from the walk's document leaves the
reader for the compilation. Back's half is the unit target's (`RailThroughRebuildTests`, `BrowsePathWentBackTests`).
**On the code before L109** (`v2` at `5a9e2081`, iPad Pro 13-inch (M5), iOS 27.2, Windowed Apps) it fails at its verdict, in 245 s: the document opened without its rail and the toggle opened it, and after Search and Browse again the rail was closed.
**Measured on L109's code** (the same iPad, `8ea053b5`): passed in 207 s, in one run with L37's Read test (253 s) and L19's toggle test (202 s), none skipped. The narrowing test was not run: it launches under Remember Last, which the reader's rule leaves alone at every start.

**`testTheBarTurnsThePageBesideTheOpenRail` turns the page with the rail open (L197, #2417).** The edges that turn a page are out while an iPad's rail stands beside the document, so a bar under the text does it (`VolumePageBar`). The test opens the seeded note's document with its rail, requires the bar's *Doc 2* and no edges, presses it, requires the second document with the rail still open and a *Doc 1* that leads back, and goes back. Then it closes the rail, where the bar must go and the edges come back, and opens it again, so that the stored setting is left on. Last it launches with *Edge-Tap Page Turn* off, which must leave the bar. It needs no resizing, so it runs in either window mode. **On a fresh install the launch's indexing raises the FRUS Research Guide within the first few taps,** and in L197's first run a tap on *All Research Documents* closed it and opened nothing. The suite closes the Guide first and makes such a tap again, three times at most (`tap(_:toOpen:)`). **Without the bar** (`d5cbd9bf4` with the bar taken out, iPad Pro 13-inch (M5), iOS 27.2, Windowed Apps) it fails at its first look for the bar, in 93 s. **Measured on L197's code** (the same iPad): it passed in 73 s alone, and in 37 s with the suite, whose 5 tests passed in 604 s.

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -only-testing FRUSExplorerUITests/RailAtCompactWidthTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 900 -maximum-test-execution-time-allowance 900
```

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/NoteEditorUnsavedChangesTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600

xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.0" \
  -only-testing FRUSExplorerUITests/NoteEditorUnsavedChangesTests \
  -only-testing FRUSExplorerUITests/RailAtCompactWidthTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600

xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/AddToCollectionAnnouncementTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`FacetsAtCompactWidthTests` (R6a, the Facets check, in `ResearchReadingStaysInTabTests.swift`) is iPad-only and needs
Windowed Apps.** Search's Facets is an `.inspector` on an iPad, and SwiftUI closes it through its binding as a window
narrows to compact width. On the code before R6a that close applied what Years or Volumes held staged, as the reader's
own close does (IPH-3). The first test seeds the fixture volume and the Meaning seam, searches the fixture's phrase,
opens Facets, stages its first Year, and narrows the window by its corner grip (`WindowedAppsGrip`, shared with
`RailAtCompactWidthTests`) and widens it again three times at 300, 900 and 2,000 pt/s. After each it requires the app
running, no *Narrowed by* row, the results listed and the Year still staged. The second narrows first, opens Facets as
the sheet SwiftUI makes of the inspector at compact width, stages a Year and closes the sheet by a downward drag from
its Years header, and requires *Narrowed by*: a reader's swipe still applies. **On the code before R6a** (`v2`, iPad Pro
13-inch (M5), iOS 27.2) the first test fails at narrowing 1, *the staged 1962 was applied*; the second is a control
there, since that code applied every close. Seen in R6a's check of that code: at 375 pt no sheet is left (unlike the
reader's rail, F8), and at full width Facets shows again. **What the binding receives**, logged at each write: as the
width turns compact SwiftUI writes `false` about 0.17 s *before* `body` runs at the new width, then `true` and `false`
again once it has; widening writes `true`, `false` and `true`. At the first write the size class still reads regular,
so neither the size class alone nor a timer that `body` starts alone tells every one of those closes from a reader's
swipe (each was tried, and failed this test); `SearchView.closesFacetsByHand` applies a close only at a compact width
that `body` noted more than a second before, where a reader's swipe on the compact sheet comes. **Measured on R6a's code:** 2 of 2 on the iPad Pro 13-inch (M5) under iOS 27.2, in Windowed Apps (the narrowing test 279 s, the swipe 215 s). Allow 900 s.

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -only-testing FRUSExplorerUITests/FacetsAtCompactWidthTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 900 -maximum-test-execution-time-allowance 900
```

**`ResearchReadingDepthTests` needs its own, NARROWER iPad.** The iPad command for
`UIObstructionTests` further up is scoped to that suite, so it never runs this one. #1273's test turns a page and rotates across Research's
820 pt two-pane gate, which needs an iPad whose PORTRAIT canvas is under the gate: iPad mini (744 pt). On
iPad Pro 13-inch portrait is already two-pane, so the suite takes its `XCTSkipUnless` — reported as a skip
naming the required device, not as a pass.

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad mini (A17 Pro),OS=27.0" \
  -only-testing FRUSExplorerUITests/ResearchReadingDepthTests
```

**`ResearchReadingStaysInTabTests` crosses the same gate, so it needs the iPad mini beside an iPhone and an iPad Pro.** A
document opened from a Research list must read in the Research tab, and Back must return to that list. One test holds it on
an iPhone and one on an iPad, and each skips on the other. The third, `testReadingSurvivesTheWindowCrossingTheTwoPaneWidth`,
rotates across the 820 pt gate with the document open. It skips on the iPhone, and on the iPad Pro 13-inch, whose portrait is
two-pane already. The suite seeds one research note (`FRUS_UI_TEST_SEED_NOTE=1`). Expect **3 tests: 2 skipped on the
iPhone 17 and 2 on the iPad Pro 13-inch (M5)**, and the third passing on the mini.

**And in Full Screen Apps.** A simulator's multitasking mode is a setting of its own, and Windowed Apps is a fresh iOS
27.0 simulator's default (`AuxWindowCloseTests`' entry below). On 2026-11-16 the iPad mini (A17 Pro) under 27.0
(`22BCEC47`) was in Windowed Apps with the app's window at its 374-pt minimum, where a measurement of the day before had
left it. Turning the device to landscape then never took the window across the gate, and this suite and
`ResearchReadingStaysInTabTests.testReadingSurvivesTheWindowCrossingTheTwoPaneWidth` failed at their own guards, whose
messages blame the tab sidebar; `TwoPaneDocumentTests` measured Browse at 375 pt. Settings ▸ Multitasking & Gestures ▸
Full Screen Apps put the window back to the screen's size, and both passed on L19's next build, whose change (the note
editor's) does not touch them.

**The three keyboard/toolbar suites need iPad mini too, and #1279 is why.** Measured on `v2` at
`69dfac7d`, `AnalyticsKeyboardTests` + `KeyboardDismissBarReachTests` +
`ToolbarOverflowAccessibilityTests` ran **8 tests with 4 skipped and 3 failures** on iPad mini while
passing on iPhone 17 and iPad Pro 13-inch — a suite ending with an analytics window open, another
launch restoring it, and four bare tab guards that reported the wrong cause. They are green on all
three devices now; run them on the mini, because that is the one that catches this class.

**Since L27 (2026-11-26), run them on `OS=27.0`, and the year-range test on `OS=26.5` as well.**
This row moved because #1835's test holds under 27.0:
- **The run.** One build of L27's branch (`c7f7d4cb`, the tab shell's room check and nothing else
  in these screens), on the iPad mini (A17 Pro) under 27.0 (`22BCEC47`, Full Screen Apps), booted
  for the run: 9 tests, 8 passed, 0 skipped.
- **#1835's test passed.** That is
  `KeyboardDismissBarReachTests.testDismissBarRendersOnTheBrowseRootSearchField`: the banner up
  before focus and gone with the keyboard, as in all sixteen runs of 2026-11-01 that the issue
  records.
- **The one failure is `testDismissBarRendersInTheYearRangePopover`,** at its last assertion,
  "Tapping the popover's Done left the keyboard up". It failed the same way in every suite run of
  2026-11-01, where the app's log showed the popover's own keyboard going down about 8 s after Done,
  against the test's 5-s wait (#2024).
- **The control.** The same branch, that test alone on the iPad mini under **26.5** (`0093684B`):
  passed, 1 of 1. So it follows the 27.0 runtime, and it is not the tab shell's banner.
- **What the run's log showed.** The app logs its banner's room (category `TabShellBanner`, L27), and
  it logged no mismatch through the run's keyboard cycles: 11 first measurements, every band 0.0 pt.
- **#2024 was closed as not planned on 2026-11-30,** after a device, an iPad Pro 12.9-inch (5th generation) under
  iPadOS 27.2.1, put the year range's keyboard away at once: the 8-s lag is the 27.0 simulator's. On 2026-12-11 R11 ran
  the three suites under 27.0 with no lag, 9 tests of 9. Since L142 the test times the keyboard from Done's tap, for up
  to 15 s, and still requires it gone within 5: a failure that reads about 8 s is that lag.
- **A mini that draws no software keyboard skips four of the nine (L142, 2026-12-17).** On
  the shared mini under 27.0 (`22BCEC47`), at `4e7c0251`, no software keyboard appeared: the three Corpus Analytics
  tests and the year-range test skipped, each saying why, and the toolbar's four passed. Its keyboard settings held
  `AutomaticMinimizationEnabled`, one of R11's two, and a fresh mini's hold no such key. The year-range test skips with
  its popover open, so its teardown's tap on the window's Done, under the popover, found no hit point (*Computed hit
  point {-1, -1}*); the window stayed open, the next launch restored it as the app's only window (#1279's symptom), and
  #1835's case failed: *Could not reach the 'Browse' tab*. Since L153 the teardown taps outside the year range before
  that Done (L142's finding 2): on the same mini at `de43f815`, `KeyboardDismissBarReachTests`' two cases skipped, each
  saying why, where at `b18db67d` the second had failed. On a mini made for the run (`3B34FAA6`, the app never run
  there), in Full Screen Apps, the nine passed, 9 of 9, the keyboard docked across the window's foot (744 by 282 points)
  and one tap on Done closing the year range and the keyboard 1.4 s after it. So run these suites on a fresh mini, and
  read a skip of the keyboard's as the simulator's.

**Under `OS=26.5` the year-range test is #2248's guard (L142).** R11 ran it twice on the iPad mini under 26.5
(`0093684B`, 2026-12-11). In the first run 26.5 drew the number pad as a small popover of its own, anchored to the year
range's start field under the fields; the tap on Done, at the popover's top right and clear of the number pad, closed
only the number pad, since a tap outside a popover closes that popover and goes no further, and the year range stayed
open (XCUI: *Computed hit point {-1, -1}*). The test failed at its keyboard check. Alone on the same simulator that
evening, it passed. So on 26.5 a reader can need two taps on Done, and the app's deployment target is 26.0. Since L142
the test reads where the keyboard is drawn and whether Done takes a tap (`[#2248] before Done` in the log), taps Done
once at its middle, as a reader's tap lands, and requires the year range closed as well as the keyboard gone, each
within 5 s of the tap (`[#2248] after one tap on Done`).

**L142 has not seen #2248 again.** On an iPad mini (A17 Pro) under 26.5 made for the row, the number pad docked across
the window's foot, 744 by 282 points, and one tap on Done closed the year range 1.1 s and 0.7 s after it, the keyboard
0.1 s later: 2 of 2. R11's simulator held two keyboard settings the new one didn't (`HardwareKeyboardLastSeen` and
`AutomaticMinimizationEnabled`, in `com.apple.keyboard.preferences.plist`). Written while it was shut down, they left
the software keyboard zero points high, as with a hardware keyboard, and one tap closed both in 0.7 s: 1 of 1. Neither
draws R11's keypad of its own, so what does is not known. One more run with those settings never reached the year
range: the app opened on Corpus Analytics' window, which the suite's last run on that simulator, before a reboot, had
closed with Done in `tearDown`, as in #1279; the runs that began with the app uninstalled, as the general rules say,
did not meet it.

**Until L27: run them on `OS=26.5`. #1620 no longer holds them there; `KeyboardDismissBarReachTests` does.**
Measured on 2026-11-01 on this Mac, now Xcode 27.2 (27B52) and macOS 27.2 with the same iOS 27.0
runtime (24A434), one build of `v2` at `c5e0608a`, the iPad mini (A17 Pro) under 27.0 (`22BCEC47`)
booted for each run: the three suites with `AnalyticsCompareFromTableTests` ran **10 tests, 9
passed**, with no `backboardd` report, so #1620's crash did not come on the mini, and the issue was closed (on the
iPad Pros under 27.0 it has come back: *Run an iPad Pro under iOS 27.2*, with the general rules below). The one
failure is `KeyboardDismissBarReachTests.testDismissBarRendersOnTheBrowseRootSearchField`, at its
#1070 assertion: the tab shell's banner, up before the field was focused, was still on screen
after the keyboard rose, through 19 polls. A second run of that suite under 27.0 failed the same
way, 1 of 2. The same build on the iPad mini under **iOS 26.5** (`0093684B`) passed it 2 of 2, and
there the assertion did run: the banner was up before focus and gone at the first poll. So under
iOS 27.0 the keyboard does not hide the banner on that iPad (#1835). Not looked into: why, and whether a
device does it. Until then this row is read on 26.5, and its analytics and toolbar suites can be
read under 27.0 as well.

**History: #1620 (closed 2026-11-02; back on the iPad Pros under 27.0, #2253).** Measured on 2026-10-09 on this Mac, one build, an iPad mini (A17 Pro) shut down
and booted for each run. Under **iOS 27.0**, `AnalyticsKeyboardTests` ended 3 tests of 3 with
"Restarting after unexpected exit, crash, or test timeout", "Executed 0 tests" and three new
`backboardd` crash reports, as the issue filed it. Under **iOS 26.5** the same suite passed 3 of 3
with no report, and then the three suites with `AnalyticsCompareFromTableTests` ran **10 tests, 0
failures, 0 skipped** (3, 2, 4 and 1), again with none. So the crash follows the 27.0 simulator
and not the app or the Mac, and this row is read on 26.5 until a later 27 runtime is shown to run
it. One 26.5 iPad was used; no device was.

```bash
Scripts/heavy.sh xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad mini (A17 Pro),OS=27.0" \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300 \
  -only-testing FRUSExplorerUITests/AnalyticsKeyboardTests \
  -only-testing FRUSExplorerUITests/KeyboardDismissBarReachTests \
  -only-testing FRUSExplorerUITests/ToolbarOverflowAccessibilityTests

Scripts/heavy.sh xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad mini (A17 Pro),OS=26.5" \
  -only-testing FRUSExplorerUITests/KeyboardDismissBarReachTests/testDismissBarRendersInTheYearRangePopover
```

**`YearRangeFieldWidthTests` (the years' box of Corpus Analytics, `AnalyticsYearRangeBar`; extended by row L218) runs on two iPhones and an iPad, and nothing skips.**
It opens Corpus Analytics from Browse's Analysis Tools, charts *Berlin*, and opens *Year range* at six text sizes, one a test: the smallest,
the standard, the largest before the accessibility sizes, and the first, the third and the largest of those. It needs no volume and no index.
At each size:

- **Both fields show their whole year.** Vision reads a picture of each field, since a field that draws *18…* still tells VoiceOver *1861*.
- **The fields and their steppers stand inside the box and the window,** by 8 points or more. On an iPhone the two fields are one over the
  other, and on an iPad side by side.
- **The line that says the chart takes the years too is there, whole** (L218), under both fields and inside the box. Vision reads it as well:
  on an iPhone SE the accessibility tree has held a line that the screen didn't show.
- **With the years narrowed, both fields and *Reset* are whole,** and *Reset* can be tapped. The line is there whole or not at all, and never
  cut. It gives way on an iPhone SE at the largest size, and on an iPad mini under 27.0 at the smallest, where iOS opens the box over the chip
  and the window's top is near.
- **While the first field is edited, its four digits still show,** with the caret after the last.

**What it found (L218, 2027-01-02).** On an iPhone 17 the line wasn't drawn at the standard size, at the third accessibility size and at the
largest, and its room stood empty. The box gets its height a rounding error short of what it asked for, and `ViewThatFits` compares exactly. On an
iPhone SE at the largest size the line was 10 points too tall. So it's a view of its own now, `YearsNote`, with a point to spare, and it takes
all the width that a wide box has. Before the fields had their own width they were about 44 points wide on an iPhone 17 and drew *18…* and
*19…* (iOS 26.3 and 27.0, 2026-09-19).

**The Mac's box is outside it.** A Mac's popover takes the least height that its content allows, where an iPhone's takes the ideal, so there a view
that may give way is never drawn. A hidden copy of the app showed that, and `YearsNoteTests`, in the unit target, reads that the Mac's line has
nothing to give way to.

It launches with view animations off (`FRUS_UI_TEST_DISABLE_ANIMATIONS`), since with them it was the best reproducer of the idle stall that
the general rules below describe.

Measured on 2027-01-02 at `faba57681`: 6 of 6 on an iPhone 17 and an iPhone SE (3rd generation) under 27.0, on an iPad Pro 13-inch (M5) under
27.2, and on an iPad mini (A17 Pro) under 27.0 and 26.5. About 40 seconds a test, four minutes in all, and up to 58 seconds on the mini. On the
iPhone 17 the line is 30 points tall at the standard size, 107 at the first accessibility size, where it stops growing, and 53 at the largest,
where the box is wide.

```bash
Scripts/heavy.sh xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone SE (3rd generation),OS=27.0" \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300 \
  -only-testing FRUSExplorerUITests/YearRangeFieldWidthTests
```

**`SearchActionsBarFitTests` (#1307) is iPhone-only and wants two widths.** It measures the Search
actions bar's frames at five text sizes; at iPad width the row fits either way, so it self-skips
there. Run it on an iPhone 17 (402 pt) and on an **iPhone SE 3rd generation (375 pt, iOS 27)**,
which is the narrowest device type iOS 27 supports — create one if the machine has none. The
suite's own guard is worth knowing: an unrecognised `UICTContentSizeCategory…` name renders at the
DEFAULT size while every fit assertion passes, so each accessibility case proves its category took
effect. The tiers are spelled `M`, `L`, `XL`, `XXL`, `XXXL` — `…AccessibilityMedium` is not a name,
and a launch carrying it measured pixel-identical to L.

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/SearchActionsBarFitTests
```

**`SearchTipsSheetTests` (#1299) runs on an iPhone and an iPad, and its two tests at the largest text size are the iPhone's.**
It opens Search Tips by each of its three doors, and closes it with **Done**: *More* ▸ **Search Tips**, the link on the page
before a search, and the link under a search the app can't run (`-korea`). At AX5, on an iPhone, the menu must scroll to its
item, the sheet must scroll to its last row, and the link before a search must come clear of the tab shell's banner. On an
iPad those two skip, since nothing crowds there and a pass would show nothing. The suite had no row in the index until row
L200, which changed the page before a search.

**Measured** on 2027-01-01 (`d1f988083`): on an iPhone 17 under iOS 27.0, 5 tests, 5 passed (166 s), and at AX5 the link came to
rest at y 607 to 671 after one drag, over a banner that began at 687. On an iPad Pro 13-inch (M5) under 27.2, 3 passed and 2
skipped (64 s).

```bash
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/SearchTipsSheetTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`SearchHitAreaTests` (#1918, IPH-5, in `SearchTipsSheetTests.swift`) runs on an iPhone and an iPad, and nothing skips.**
It taps Search's small controls beside or below their glyphs, inside the 44 points `minimumHitTarget()` gives each and
outside the glyph's frame, and requires what a tap on the glyph does: 8 pt before Filter and 6 pt below it, Filters; 6 pt
below Examine, Sort and More, and 8 pt after More, each one's menu; 6 pt below the pager's ›, page 2. And since L217, a tap at the foot of a button's 44 points, 18 pt under its middle, does what the button does: Filter's, Checklist's and the pager's. Its fixture is the
bulk volume (`FRUS_UI_TEST_SEED_BULK_VOLUME`, which `SearchBulkActionsTests`' entry describes), thirty results on two
pages. Every run prints `[#1918 IPH-5]` lines with each control's frame; `SearchActionsBarFitTests`, above, holds the
frames themselves, which the fix leaves as they were.

**A menu's label takes no tap beyond its frame**, measured on the iPhone 17 under iOS 27.0 while the fix was built. With
the outset shape on More's label, a tap 8 pt after its glyph opened nothing. Drawn as a button (`.menuStyle(.button)`),
Examine took no tap below its glyph. The shape on the menu itself, or a twin inside the identified element, grew that
element's frame to 44 pt, which `SearchActionsBarFitTests` reads as the glyph's. So each of the three menus' taps here
reaches the hidden twin behind it (`SearchView.menuHitTwin`), and since L217 so does each button's (`hitTwin(disabled:action:)`). A button of iOS's own style takes no notice of its label's shape, so the outset shapes that #1918 had given these did nothing.
**The pager is tapped below, not beside.** On the iPad Pro 13-inch (M5) a tap 8 pt after › turned nothing, though it was
inside the 44 pt: the chevron's frame was 1,006–1,016 of a 1,032-pt window. The same tap passed on the iPhone 17.

Measured on 2026-11-15 under iOS 27.0, each device alone under the heavy-job lock and warmed with `testAppLaunches`:
**iPhone 17 (`80CF0F18`), iPhone SE (3rd generation) (`0D979960`) and iPad Pro 13-inch (M5) (`9AB3A0C9`): 7 tests, 7
passed on each** (408, 413 and 451 s). **The control** (`minimumHitTarget()` drawing nothing and the menus' twins
empty, iPhone 17): the four menu taps failed, each opening nothing ("A tap 6.0 pt below Examine's glyph … did not open
its menu"), and the two Filter taps and the pager's passed. The system already takes a tap 6–8 pt off a button's frame,
so the menus' four are the suite's guard, and it does not show a button's outset shape at work.

Measured again on 2027-01-02 for L217, with the three taps at the foot of a button's area: 10 tests, 10 passed on each of an iPhone 17 and an iPhone SE (3rd generation) under iOS 27.0 (247 and 256 s, with the 6 of `SearchActionsBarFitTests`), and on an iPad Pro 13-inch (M5) under 27.2 (208 s). **With the buttons' hidden twins put away** (iPhone 17) all ten passed as well, in 163 s: where nothing else is as near, iOS gives a button a touch beside it by itself. So the menus' four are the guard, and the buttons' six only hold what a reader can do.
```bash
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone SE (3rd generation),OS=27.0" \
  -only-testing FRUSExplorerUITests/SearchHitAreaTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`AuxWindowCloseTests` (#1368) is iPad-only, and which of its cases guard against the Home Screen
depends on the runtime and the multitasking mode.** It opens each Analysis Tools window, and — from a
seeded document's Research rail, which the suite seeds itself — Source Explorer, the graph and the
word cloud; taps Done; and requires the app to still be in the foreground with the window it was
opened from in front. Before opening anything it marks that window (Browse's Subseries directory, or
the open document) and counts the Browse tab items, so a close that opened a new main window fails
too. One case closes Archival Analytics through a citing-volume hand-off and requires the handed
volume on screen, and one opens Source Explorer from the standalone document window and requires
that window back. It self-skips on an iPhone, where these surfaces are sheets, and its Analysis
Tools cases skip on an iPad too narrow for Browse's two-pane. On `v2`, on an iPad Pro 13-inch (M5),
the Home Screen drop reproduced deterministically in one configuration: **iOS 27.0 in Windowed
Apps** — a fresh iOS 27.0 simulator's default, set in Settings ▸ Multitasking & Gestures — where
Archival Analytics' Done, Semantic Analytics' Done and the hand-off dropped in all three round-0 runs
and again in review round 1's; the rail cases and the document-window case came back even on `v2`
there. On iPadOS 26.5 in the same mode (a long-lived simulator, so its mode says nothing about a
fresh 26.x default) the hand-off dropped in one run of two; on iOS 27.0 in Full Screen Apps nothing
dropped, but Cross-Reference Analytics' window was still on screen after its Done in the one run, so
that case failed there; in Stage Manager nothing failed. The other cases are controls against the
Home Screen. Against a close that opens a new main window every case is a guard (measured in
Windowed Apps: all eleven fail under that mutant), and the document-window case also fails on round
0's code, which fronted the main window instead. The mode is a simulator setting that persists per
install and no launch argument sets it, so check it before reading a green run as a guard against
the drop.

**Its relaunch case, `testAWindowClosedWithDoneIsNotBackAtTheNextLaunch` (L40, decision 179), is the iPad's check of
D1** (`Planning/iPhone-Duo-Assessment-2026-11-19.md`): on the iPhone Duo before L40 a window closed with Done stayed one
of the app's windows, and the next launch read *2 Views Open*. The case opens Cross-Reference Analytics, taps Done,
quits, launches again, then shows iPadOS's app switcher and counts the app's cards there: SpringBoard names each
`card:<bundle identifier>:sceneID:<scene>`. **The count is the switcher's, not the element tree's.** On the Duo the
closed window was never connected again, only listed, so a check of the tree would have passed the defect. Measured
on 2026-11-27, each on a simulator made for the run:
- **iPad Pro 13-inch (M5), iOS 27.2, Windowed Apps (its default):** passed (139 s): one card after the relaunch, and
  no analytics in the tree. An earlier form, which counted no cards, drew the same switcher (235 s), and SpringBoard's
  log never named the closed window's scene after the quit. Until the quit that scene stayed connected in the
  background: 3 s after Done the tree still held its heading.
- **The same, with Done made to front its launcher and leave its own window open:** failed on two cards, with no
  analytics in the tree.
- **iOS 27.0, Windowed Apps:** could not run. `backboardd` aborted on the Metal texture assertion below
  (`MTLSimDevice newTextureWithDescriptor`), on the iPad Pro 13-inch at the app's first launch, before any window of its
  own, and on the iPad Pro 11-inch (M5) as the analytics window opened. So on 27.0 the assertion is not the restored
  windows' alone.

It takes about four minutes on a fresh simulator, so pass `-maximum-test-execution-time-allowance 600`.

**Since L142 (#2247) it reads the switcher's windows by scene, and a second case floats the window before Done.** The
count failed on any iPad that held windows earlier runs had left, as R11's long-used 27.2 iPad Pro 13-inch
(`6F46E6FA`) did on 2026-12-11, its pill reading *8 Hidden Windows*. So the case reads the cards' identifiers once the
launcher is marked, before the window opens, and again after the relaunch, and fails on a scene the second read lists
alone; a window open before the case began is in both. In that run of R11's the closed window, which had floated at
899 × 1,376 points, was listed after the relaunch; in three runs after, on that iPad and on one made for the run, it
opened full screen and was not listed, so whether floating is the cause was open. The second case,
`testAFloatingWindowClosedWithDoneIsNotBackAtTheNextLaunch`, makes the window float before Done: it narrows it to 899
points by its corner grip (`WindowedAppsGrip`) if it opened the screen's width, and leaves it if it opened narrower. A
window floats only in Windowed Apps, so in Full Screen Apps the case closes it with Done and skips, naming the setting.
Read both on an iPad made for the run, which holds no windows of the app's: the scenes make the first robust to
windows left over, but a launch still opens on the window left in front.

**Floating is the cause, and the fault is in the app's Done (L142).** Measured on 2026-12-17 on an iPad Pro 13-inch
(M5) under 27.2 made for the row, in Windowed Apps, erased before each case so that the window opened the screen's
width, 1,032 points, and was narrowed to 899:
- **Done:** failed, 3 of 3. The window went behind the main window that Done brings forward, and stayed in the app's
  tree, 899 points wide, its heading there through the 15 s a scratch case read it. After the relaunch the switcher
  listed its card again, with no analytics in the tree, which is how L40's mutant failed above, a Done that fronts its
  launcher and leaves its own window open.
- **iPadOS's own close, the same way:** passed, 1 of 1. The window's controls are one button
  (`window-controls:<bundle>`) until it is tapped, then three. *Close* (`Close-button`) took the window out of the tree
  within 2.7 s, and nothing new was listed after the relaunch.
- **Done on a window iPadOS opened at 899 points itself:** passed, 1 of 1. A simulator that has had the window narrowed
  opens it at that width again, even with the app reinstalled, so the case leaves it as it is.

A heading still in the tree after Done is not the fault by itself: L40's passing run held it 3 s after Done. The card
after the relaunch is. The floating case failed on a fresh iPad in Windowed Apps from L142's merge until L153's, 4 of 4,
with no mark of a known failure, since the owner chose to fix #2247 in 1.1.1 (answer 645).

**Why, and L153's fix (#2247, the owner's answer 664).** iPadOS destroys a window's scene at the app's request only
while the window is in front. Done asked for the main window first, and SpringBoard declined the destruction that
followed: "Transition request <…; source: SceneDestroyal> was declined: Vetoed by request validator". It did so in every
case where the activation went first: as built, at full width and narrowed, with a direct
`requestSceneSessionDestruction`, and with retries 1 to 8 s later. The window stayed open in the background, and the app
was told nothing. Read it in the simulator's log: `xcrun simctl spawn <udid> log show --last 10m --predicate 'process ==
"SpringBoard" AND eventMessage CONTAINS "SceneDestroyal"'`. A full-width window is declined too, but the switcher
doesn't list it after the relaunch, which is why L40's case passes when its window is at the screen's width. Since L153
a window narrower than its screen closes first and brings the main window forward after (`AuxWindowCloseOrder`), with
about 0.3 s of Home Screen between, and the floating case passes. So #1368's guard, `assertInTheForeground`, waits up to
10 s for the app to come forward after its 2.5 s, instead of reading once: #1368's defect left the Home Screen up until
the reader tapped the app's icon, and a close that brings nothing forward still fails it. On L142's 27.2 iPad Pro,
erased and booted first, in Windowed Apps, the floating case failed on `v2` at `b18db67d` (L153's job 1), and at L153's
head the whole suite passed, 15 of 15, in 554 s (job 7, at `d3bd8921`; R11's run under 27.2 had 11 pass): #1368's guard
read the app in front after every Done and hand-off, and after the relaunch the switcher listed no window it hadn't
listed before. So the index allows 720 s. SpringBoard's log showed each of that run's 13 closes taking L153's order:
after the floating case had narrowed its window, iPadOS opened each later window of the app narrower than the screen
(the link case's document window measured 899 points), until the simulator was erased. So after the floating
case a whole run exercises the narrowed order alone. Run alone on an erased iPad, L40's full-width case opens its window
at the screen's width and keeps #1368's order: the activation first, the close declined, and the case passing (L153's
job 10, at `d3bd8921`).

**L40's case judges a full-width window alone since L181 (#2412).** In a run of the suite it comes after the floating
case, so its window opens 899 points wide. Until L181 it passed on that one, and said nothing of the full-width one. It
reads the window's width before Done now, and on a narrower window it skips, naming the floating case. **To judge the
full-width order, erase the iPad and run this case alone.** Measured on 2026-12-28 on an iPad Pro 13-inch (M5) made for
the row, iPadOS 27.2, in Windowed Apps:
- **After the floating case, the code before L181:** passed, on a window 899 points wide. (The floating case itself
  failed in that run, below.)
- **The same, the code since:** skipped, on a window 899 points wide.
- **Alone, on the iPad erased again:** passed, on a window 1,032 points wide, the screen's width.
- **The whole suite, on the iPad erased again:** 15 tests, 14 passed and 1 skipped (746 s).

**#1368's guard could fail with the app in front, until L181.** `assertInTheForeground` polled `XCUIApplication.state`
between sleeps, and XCTest hears of a change of state on the test's run loop, which a sleeping thread doesn't turn. In
the floating case's run above, the iPad just erased, the main window was in front within a second of Done, by the
recording, and `state` said background for the 12 s that followed, so the case failed at the guard. A throwaway case
showed it on the same day: the app brought forward from outside (`simctl launch`) while the test slept, `state` at
background for the nine seconds left of the sleep, and at foreground once the run loop had turned for 0.2 s. The guard
waits with `wait(for:timeout:)` now. The floating case then passed twice, on the iPad erased each time, and the guard
still fails with the Home Screen in front. A Browse tab that reads as hittable is no sign that the app is in front: one
does behind the Home Screen too.

**A sixteenth test, since L196: Chronology comes back as it was left** (`testChronologyLeftOpenAtAQuitComesBackAsItWasLeft`, the owner's
answer 1036). It lists the fixture's three months, turns the order round, puts the chart away, opens another app, and quits this one
from the background. The second launch is told a year with no documents to open Chronology on (`FRUS_UI_TEST_CHRONOLOGY_RANGE`), so
a window that had kept nothing would list nothing. **It has to leave the app
before it quits it.** iPadOS saves what a window keeps as it goes to the background. With a window of the screen's width Home sends it
there. With one that floats, as every window does once an earlier case has narrowed one, Home only uncovers the Home Screen: the status
bar goes on naming the app, and its window in front stays in the foreground. Quit from there, Chronology came back on other days
(the whole suite, 2026-12-31). It passes both ways now, with a window that floats and in Full
Screen Apps, in 72 s each. In that whole run the other fifteen did as they should: 14 passed, and 1 was skipped.

**A seventeenth test, since L217, is about no window's close** (`testTheGraphsListButtonSaysWhetherTheListIsOpen`). This
suite is the one that opens an iPad's graph in its window, from the Research rail. The test reads the button for the graph's
list from the bar, *Off*, *On* and *Off* as it's pressed, in the button's name. It reads the bar and not the source because
an iPad's bar hands VoiceOver a button's name alone: a value, a hint or a trait that's set on a bar's button is in the code
and reaches no one. Measured on 2027-01-02 on an iPad Pro 13-inch (M5) under 27.2, in Windowed Apps: passed in 51 s, and with
the state as the button's value, as it was at first, failed in 47 s. The other 16 weren't run again for it.

**How the teardown closes a document's own window (L153).** A document's own window has no Done, so `tearDown` swipes
its card away in the app switcher (L125). It finds the card by scene, not by place: each case that opens such a window
(L125's two and the rail-tool case) first reads the switcher's windows by scene, and the teardown swipes away the one
card whose scene is new, only when exactly one is and a card listed before is still there. Otherwise it closes nothing
and fails the case with both lists, the scenes before and after. Every card's label is the app's name, so the scene is
the only thing that tells them apart, and the switcher's order isn't fixed. Until L153 the teardown took the card at one
end of the list, and in L153's first run of the whole suite on the 27.2 iPad Pro, after the floating case had narrowed
its window, the link case's document window opened 899 points wide and the main window's card came first with the
main window in front. The teardown closed the main window, and the twelve cases after it opened on the document and
failed at "Could not reach the 'Browse' tab", with the document's tree printed. A case that fails that way met a
teardown that closed the wrong window, or one that a stopped run left open.

**Its second relaunch case, `testADocumentWindowLeftOpenAtAQuitComesBackAsItself` (L125, #2214), is the iPad's check
that a window left open comes back as itself.** It opens the fixture document in a window of its own, goes to the Home
Screen, quits and launches again, and requires that document's window in front. A simulator's relaunch is the hard
case: before L125 the app saved a window under a name that held an address in memory, which moves at every launch
there and only at a restart on an iPad. Measured on 2026-12-13 on an iPad Pro 13-inch (M5) made for the run, iOS 27.2,
Windowed Apps:
- **on L125's code:** 1 passed, in 156 s; the suite's two other cases that open or close such windows passed beside it;
- **on the app before it,** the same test driving an app built at `914354a5`: it fails at its last check, which
  says the app *came back on a main window (#2214)*, after 307 s.

**Its third, `testALinkOpensInTheMainWindowWhileADocumentWindowIsInFront` (L125), is the iPad's check that a link tapped
in another app opens, whichever of the app's windows is in front.** It begins as the second does. With the document's
window back in front it has the system open `frusexplorer://document/` and the fixture's second document
(`XCUIDevice.shared.system.open`), and requires a main window in front on that document, and two cards in the app
switcher, so that the link made no window of its own. Measured on the same day and simulator:
- **on L125's code:** 1 passed, in 159 s;
- **on the app built just before it,** with the same test: it fails after 307 s, the document's own window still in
  front. 1.1's code does the same with no relaunch before the link.

**What iPadOS 27.2 does with an app's windows after a quit,** measured by L125 on the same simulator:
- The app opens on the window that was in front when it quit. The others are hidden, behind a pill that reads
  *1 Hidden Window · Show All Windows*, and are in the app switcher, the front window's card last.
- XCUITest's tree still holds a hidden window's elements, so ask whether an element is hittable, not whether it exists.
- With every card swiped away in the switcher, the next launch opens on the window closed last.
- A link from another app goes to the app's window in front, and is lost where that window has no listener for one: only
  a main window has (`ContinuationHost`). A window that takes none (`handlesExternalEvents` with two empty sets, which
  `AuxWindowOriginModifier` gives every iPad window but the main one) is passed over, and iPadOS brings a main window
  forward with the link, or makes one where none is left.

**So a document's own window left in front gives the next test a document and no tab bar.** It has no Done, and until
L125 nothing had to close it, since it came back as a main window. `tearDown` now swipes its card away after the
cases that open one, and leaves the main window. A run stopped before its `tearDown` still leaves the window, and then
every case of the next run on that simulator fails at once with *Could not reach the 'Browse' tab* (measured by L125).
Uninstall the app from the simulator first; the message says so.

**On 2026-11-16 its four rail cases could not be read on the iPad Pro 13-inch (M5) under 27.0, in Windowed Apps.** Each
window a case opened aborted the simulator's `backboardd` on a Metal texture assertion (`MTLSimDevice`), which killed
the test runner, on `v2`'s code as on L19's: seven reports between 11:50 and 12:43. The app then restored five window
scenes at each launch and crashed `backboardd` at once, until its `.savedState` folder was moved out of the container,
after which it launched cleanly. Whether a window opened from that clean state still crashes it was not measured.

**On 2026-12-13 the whole suite passed under 27.2,** on L125's code, on an iPad Pro 13-inch (M5) made for each run, in
Windowed Apps: 14 cases in two runs, none skipped. **Run it under 27.2** (#2253): on 2026-12-11 R11 lost 8 of its 11
cases but the relaunch ones to the abort under 27.0 (`9AB3A0C9`), six just after a Done, and the same 11 passed under
27.2 in Windowed Apps (`6F46E6FA`).

**Its four rail cases need the Research rail open, and so does `TwoPaneDocumentTests`, so both suites
launch with it pinned open** (found in A12, 2026-10-20; pinned in L166, 2026-12-22, #2320), by the
launch argument `-frus.document.researchPanel.visible YES`, as `BrowseRootSelectionTests` does. The
rail's state is a persisted preference, and until then what an earlier suite left stored decided these
tests: on a simulator whose app held `false`, as the iPad Pro 13-inch (M5) under iOS 27.0 (`9AB3A0C9`)
did that day, every document opened without the rail, and they failed once their walk reached the
document ("The document opened without its Research rail…", "The Research rail is not present…").
Measured on L166's iPad Pro 13-inch (M5) under iOS 27.2 with `false` stored: without the argument both
tests tried failed in those words; with it 6 of 6 passed, and `false` was still stored after. The
argument outranks the stored value and hides the app's own writes to it, so a suite that tests the
toggle can't use it (`RailAtCompactWidthTests`). The key is in the app container's
`Library/Preferences/bottsywattsy.FRUS-Explorer.plist`, which `simctl spawn … defaults` does not reach.

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 600 \
  -only-testing FRUSExplorerUITests/AuxWindowCloseTests
```

**`VolumeRemovalTests` (#1356/#1357, #2315) needs an iPad for two of its eight tests, and iOS 27 is where
the first two issues were found.** The two confirmation-anchor tests exist only where a confirmation dialog
is a popover — a regular-width size class — so a phone skips them, since there it is an action
sheet with no source. The skip reads the idiom, not the size class, so run the iPad full-screen:
a compact Split View or Slide Over window would present an action sheet too, and the tests would
fail on `app.popovers` instead of skipping (reasoned, not measured). The row
test asks from two rows and reads each popover against its own row's frame, so it does not depend
on where one device happens to put a misanchored popover. The other six tests run on both idioms:
L162's three, below; a removed row leaving *Volumes on This Device* with nothing touched while the list itself stays —
it PASSED against unfixed `v2` (1.1 s), so it guards wiring, not #1356's symptom;
`testRemovalMarkSurvivesLeavingTheHub`, which holds the removal open for 40 s through
`FRUS_UI_TEST_HOLD_STORAGE_REMOVAL` and requires the row to read *removing…* both before and after
the reader leaves Volumes & Storage and comes back; and
`testFreeUpSpaceKeepsItsVolumeWhileRemovingIt`, which holds a Free Up Space removal for 20 s and
requires the sheet to go on listing the volume it is removing — never "No Removable Volumes" — and
then to close on its own. That test removes the browse fixture's catalogue volume; the next launch
that seeds the fixture writes it and indexes it again. The suite seeds five side-loaded rows through
`FRUS_UI_TEST_SEED_STORAGE_ROWS`, which every launch WITHOUT it removes again, and runs with
`FRUS_UI_TEST_DISABLE_ANIMATIONS=1`. Expect **8 tests, 0 skipped on iPad** and **8 with 2 skipped
on iPhone**, and run it on an iOS 27 iPad as well as an iOS 26 one:

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 11-inch (M5),OS=27.0" \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300 \
  -only-testing FRUSExplorerUITests/VolumeRemovalTests
```

**Under iOS 27.0, 3 of 5 pass on the iPad Pro 13-inch (M5) (`9AB3A0C9`) and on the iPad Pro 11-inch (M5)
(`27A97343`), on `v2` itself (measured 2026-11-16, L20, #1920).** Both failures are the suite's own timing: under
iOS 27.0 and Xcode 27.2 the walks between its steps take longer than its holds allow, and each case read the right
state when it read.
- `testRemovalMarkSurvivesLeavingTheHub` drew the mark, then left the hub and came back 43.6 to 50.2 s after its
  confirmation (four runs; `v2` at `914ccac8`, built in a detached worktree, 50.2 s), past its 40-s hold
  (`removalHoldSeconds`). The removal had finished, the hub's *Show all* counted one volume fewer, and `requireRow`
  found no row for `uitest-storage-04` before the test's own guard could say to raise the hold.
- `testFreeUpSpaceKeepsItsVolumeWhileRemovingIt` read the sheet right (the volume still listed, selected, and no
  *No Removable Volumes*) but in 18.2, 18.7 and 21.7 s on L20's code and 18.9 s on `v2`'s, against its guard of
  18 s (`freeUpHoldSeconds` − 2), on the 13-inch; the last two back to back.
- Twice, on `v2`'s 13-inch run and on the 11-inch, the Free Up Space test failed at its launch instead (*Failed to
  get launch progress … No such process*), and in both the next test opened on the onboarding wizard and walked
  through it. With `-test-iterations 2` each side gave one reading: after the guard failed the runner restarted, and
  on one side it had aborted in XCTest's async tear-down (`_swift_task_dealloc_specific`).

Raising the two holds is test code only, and R5 settles it (the plan of record's R5 bullet). Until then this suite's
two timing cases are not a guard on these iPads under iOS 27.0; its two popover-anchor cases and its removed-row case are.

**Settled by R5 (2026-11-18), in test code:** `removalHoldSeconds` 40 → 90 and `freeUpHoldSeconds` 20 → 45. Measured
after, each iPad warmed and given 600 s, the suite in one run:
- `testRemovalMarkSurvivesLeavingTheHub` re-entered the list 49.0 s after its confirmation on the 11-inch and 54.6 s
  on the 13-inch, each row reading *removing…*, and passed; the removed row left at 93.6 and 92.3 s.
- The two popover-anchor cases and the removed-row case passed on both (the row left 2.9 and 3.4 s after its confirmation).
- `testFreeUpSpaceKeepsItsVolumeWhileRemovingIt` failed at its launch on both, again right after
  `testFreeUpSpaceConfirmationPointsAtItsButton` (*Failed to get launch progress … No such process*, 9.6 and 8.3 s).
  CoreSimulator's launch "did not return a process handle nor launch error", and no crash report was written. The
  13-inch's run before the change launched it in the same order and read it at 19.0 s, so the failure comes and
  goes: L20's twice, R5's twice. R5 runs it alone on both iPads after the suite, in its checklist, and its bullet in the plan of record gives the reading.

**Three of its tests stand in Browse (L162), on an iPhone as on an iPad:**
- `testBrowseFollowsARemoval` (#2315) asks for the catalogue volume's removal, held for 90 s, goes to the volume's row
  in Browse before the removal runs, and touches nothing more. The row must lose its *Downloaded* and *Indexed* marks
  and stay listed. To that list it is a removal made in another window, which the suite does not drive. On the code
  before L162 it fails on both, 207.7 s on the iPad mini (A17 Pro) and 203.6 s on the iPhone 17, the row still
  reading both marks two minutes after the confirmation.
- `testARemovedOwnFilesPageSaysSo` (the owner's answer 738) opens a seeded row's page, removes the volume in Settings
  and goes back: the page must read *Volume Removed*, with its sentence and no **Download Volume**. On the code before
  L162 it fails on both at the heading, the page reading *Download Required* (82.5 s on the iPhone 17,
  114.9 s on the iPad mini).
- `testAnEmptiedSubseriesSaysWhy` (the owner's answer 790) is launched with *Show downloaded volumes only* on, by an
  argument that the app never stores. It opens the subseries of the catalogue volume, the only volume of 1961-63 on the
  device, removes it in Settings and goes back: the page must say that none is downloaded, and its **Show All Volumes**
  must list the volume again. On the code before L162 it fails on both (79.5 s on the iPhone 17, 118.2 s on the
  iPad mini), the removed volume still in the list. A simulator with another volume of 1961-63 stops it at its first check.

With L162's change (`0f619a7b8`, 2026-12-22) all eight pass on the iPad mini (A17 Pro), in 572 s under iOS 27.0 and in
551 s under 26.5. On the iPhone 17 under iOS 27.0 six pass and the two anchor tests skip, in 445 s.

An iPad mini upright shows its tabs on two pages, and the walk from Settings to Browse turns the bar back. The *Previous
Page* button is still in the tree a moment after the first page has come up, and gone at the tap (*No matches found*), so
since L162 `TabBarNavigator` waits 1.5 s after each turn back.

**`DownloadCancelAllTests` and `OnboardingBackCancelsDownloadsTests` (#1920, L20, HCD-2, in
`VolumeRemovalTests.swift`) run on an iPhone and an iPad, and nothing skips.** Both stand on the download
seam (`UITestBrowseSeams.downloadSeam`, DEBUG only): `FRUS_UI_TEST_DOWNLOADS=hold` makes every transfer
wait until it is cancelled, so nothing reaches the network, and the seam keeps its queue in a defaults
suite of its own, emptied at each launch that arms it, so no queue a test leaves behind is downloaded by
a later launch without the seam. `FRUS_UI_TEST_QUEUE_DOWNLOADS=6` queues six catalogue volumes not on the
device at launch, four running and two waiting. `DownloadCancelAllTests`' first test requires **Cancel
All** above Active Downloads' rows (`settings.hub.active.cancelAll`), its question naming the six
(*Stop downloading 6 volumes?*), and, after **Cancel All Downloads**, no Cancel All and no row; the
second dismisses the question and requires it to name the six again. The form is lazy, so the count is
read from the question, not the rows. **Under iOS 27.0 the question is a popover on the iPhone as on the
iPad**, with no Keep Downloading button; the suite closes it with a tap at its dismiss region's
lower-left corner, as `VolumeRemovalTests` does: at the region's middle the tap met the popover itself,
which hangs below the button, and the question stayed (the second test's first run, iPhone 17).
`OnboardingBackCancelsDownloadsTests` launches with `-hasCompletedOnboarding 0`: Get Started, Continue
with Corpus (the step's default, which queues every catalogue volume), Back from Ready, Skip, Finish, and
Settings ▸ Volumes & Storage must list no Active Downloads. It reads the hub, not the Ready step's
sentence, which also turns on volumes already on the simulator. **On the code before L20** (#1920) `DownloadCancelAllTests`
fails at **Cancel All** and `OnboardingBackCancelsDownloadsTests` at Active Downloads. Allow 600 s a test.

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/DownloadCancelAllTests \
  -only-testing FRUSExplorerUITests/OnboardingBackCancelsDownloadsTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600

xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.0" \
  -only-testing FRUSExplorerUITests/DownloadCancelAllTests \
  -only-testing FRUSExplorerUITests/OnboardingBackCancelsDownloadsTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`OnboardingTextSizeFitTests` (L152, the owner's answer 672, in `VolumeRemovalTests.swift`) runs on an iPhone
SE (3rd generation) and an iPhone 17, both under iOS 27.0, and never skips.** It launches into onboarding
(`-hasCompletedOnboarding 0`) with the download seam holding every transfer (`FRUS_UI_TEST_DOWNLOADS=hold`)
and animations off, and walks **Get Started**, **Skip** and **Finish** at the default size, AX1, AX3 and AX5.
Before each tap it requires that step's buttons whole on the screen, and at Add Volumes the question and the
choices inside the screen's width. At each accessibility size the welcome's title must be taller than at the
default size, so a size that didn't take effect can't pass; an accessibility test that runs first reads the
default size's height by a launch of its own. **Each walk also finds the step's words by its title, then
requires no scroll view holding them at the default size, and at every size, more than a point and a half of
them below the foot of any scroll view holding them,** since the dock draws words within two points of fitting
as they are. Each step prints its frames (`[Onboarding fit]`), with where its words end against the top of its
buttons, and keeps a screenshot. **On the code before L152** (run o2, at `e9355a46`, 2026-12-18) it failed at
AX3 and AX5 on the SE and at AX5 on the iPhone 17. On the SE at AX3, Add Volumes' *Continue* ended at x 386 on
the 375-point screen, and at AX5 the welcome's *Get Started* sat at y 656 to 812 of 667. On the iPhone 17 at
AX5, Add Volumes' card ran from x −51 to 453 on the 402-point screen. **On L152's fix** (run o3, at
`88862bd8`): 4 tests, 4 passed on each, about 15 to 21 s a test. **The fifth test opens the list *Subseries*
and *Volume* put above the dock,** at AX5, each on a launch of its own. Where a scroll view holds the dock's
words, it requires each such region at least one line of the reader's text tall (*Skip*'s label, about 63
points at AX5) and never under 44. Where none does, it requires the words whole on the screen, ending above
the buttons' top less the dock's 14-point spacing, past it by no more than a point. It requires *Continue*,
*Back* and *Skip* whole. Then it drags each region, half its height at a time and never from the choices,
until its last line shows, and requires the choices whole on the way and the choice kept. Its lines print each
scroll region and its texts' foot. **On L152's first build** (run o4b, at `77098d47`, on `88862bd8`'s code) it
failed on both: with *Subseries* open, the caption's region was 0 points tall on the SE and 47.3 on the iPhone
17. **On one region** (run o5, at `7c9e620e`): 5 tests, 5 passed on each, the fifth about 40 s; with either
list open the region was 156 points tall on the SE and 287 on the iPhone 17. **Words that fit, in a scroll
view:** `7c9e620e`'s code drew Welcome's words in one on the iPhone 17 at the default size and at AX3, though
they fit, and run o6 failed at both; run g3 failed at AX3 on `91fe6bde`'s, whose words ended a point below its
scroll view's foot. **Where no scroll view holds the words,** no build L152 measured fails the fifth test's
checks: on `v2`'s onboarding (run g4, on the iPhone 17) the list shrinks and the words end 14.0 points above
the buttons, and the fifth test fails at the width instead. With the dock's scroll view taken out (run g5, on
the SE), the dock grows past the screen with the words whole in it, and the test fails at *Continue*, below
the screen's foot. On scratch commits the branch's two checks failed on the iPad mini: with the plain choice's
words drawn 10 points low (run g6) they ended 4 points above the buttons, and drawn 300 points low (run g7)
they ran past the screen's foot. **On two points** (run o8, at `20049c9d`): 5 tests, 5 passed on each. Every
step's words end 14.0 points above its buttons, and no scroll view holds words that fit: on the iPhone 17 none
appears below AX5, and on the SE none below AX3. **On an iPad mini (A17 Pro) under iOS 27.0** (run m9, at
`20049c9d`), which isn't one of the suite's devices: 5 tests, 5 passed. No scroll view holds the words at any
size, and with either list open at AX5 they end 14.0 points above the buttons. Allow 600 s a test.

```bash
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone SE (3rd generation),OS=27.0" \
  -only-testing FRUSExplorerUITests/OnboardingTextSizeFitTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600

Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/OnboardingTextSizeFitTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`ResearchSidebarSelectionTests` (#1362) needs an iPad whose Research tab is two-pane in BOTH
tab-bar representations: iPad Pro 13-inch or iPad Air 13-inch, which the suite turns to landscape
itself.** It asserts that the category open in the two-pane's detail is the only row in the list
beside it whose `.isSelected` trait is set. **It reads the trait, not the row's fill**: a fill
changes no trait, so a row whose fill were deleted would pass it (measured: both tests green with
the fill removed). `ResearchSidebarOpenMarkSourceTests`, in the unit target, pins the two together
in the source, and whether the fill is visible is checked by eye from the screenshots the suite
keeps. On an iPhone both tests skip as iPad-only, measuring no width, because the stack pushes the
category and no list stays on screen to mark, so an iPhone run is a skip, not a guard. On an iPad
whose Research content area — the window less the tab sidebar, the width the 820 pt gate measures —
is under the gate, they skip naming that width. Over the gate they never skip: a missing two-pane
fails, and so does a selection the representation toggle loses. The first test runs in whichever
representation the install has, and the second toggles to the other, so one run covers both; the
log's `[#1362]` lines name the representation and the content width. Expect **2 tests, 0 skipped**.
Measured green on iPad Pro 13-inch (M5), iOS 26.3, launching in the floating bar, and on iPad Air
13-inch (M4), iOS 27.0, launching in the sidebar; the flags below are for iOS 27.

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300 \
  -only-testing FRUSExplorerUITests/ResearchSidebarSelectionTests
```

**`ResearchColumnTitleTests` (row L136 of the plan of record from 2026-12-12, #2244, in `ResearchReadingStaysInTabTests.swift`) needs an iPad whose Research tab is two-pane in both tab-bar representations: the iPad Pro 13-inch (M5) under `OS=27.2`, which the suite turns to landscape.** It seeds a note, a tag and the export collection (`FRUS_UI_TEST_SEED_NOTE`, `FRUS_UI_TEST_SEED_TAG`, `FRUS_UI_TEST_SEED_PROJECT=export`), so the column of categories runs past the screen's foot. Each test drags the column to its top and reads where the bar's *Research* texts rest. It then drags the column 220 points up at its middle and reads them again. A *Research* still where it rested, over a cell, button or text of the column, stood still while the rows moved under it: that is the fault. A *Research* that moved is the bar shrinking its large title with the column, and isn't judged. UIKit keeps the shrunk title in the accessibility tree, 52 points higher, over the rows that scrolled up: L136's first oracle judged it and failed its own control. The drag must raise the first category row (`research.sidebar.row.allAnnotated`) 60 points or more, or the test fails as `COLUMN DID NOT SCROLL`, since a column that fits the screen proves nothing.
- `testTheTitleLeavesTheRowsWithNothingChosen` is the control, and passes on the code before L136 too: with nothing chosen the bar follows the column.
- `testTheTitleLeavesTheRowsWithACategoryChosen` chooses All Research Documents first, and is the guard.

Each test reads the launch's representation, toggles to the other, reads again, and asserts once both are read; `tearDown` toggles back. On an iPhone both skip, since Research is a stack there and a chosen category is pushed over the column. On an iPad whose Research content area is under 820 points they skip naming the width. Expect **2 tests, 2 passed**. Each reading keeps a screenshot (*#2244 …, column dragged — floating tab bar*, *— sidebar*), and the log's `[#2244]` lines give how far the first row rose and the titles' frames at rest and after.

**Measured** on 2026-12-17, each run under the heavy-job lock. **Before the fix, on the code without it: iPad Pro 13-inch (M5) (`0A4855C0…`), `OS=27.2`: 2 tests, 1 passed and 1 failed (105 s).** The category's test failed in both representations: the first row rose 140 points while *Research* stayed at y 89 (20,89 with the floating tab bar, 300,89 with the sidebar), over two rows, the FRUS Research Guide's card among them. The control passed: there *Research* rose from y 89 to 37 with the column. **With the fix: 2 tests, 2 passed (106 s).** With the sidebar, *Research* sat inline in the bar at y 43 before the drag and after it, while the first row rose 123 points; with the floating tab bar the bar drew no title, as iPadOS draws none inline there (#1430).
```bash
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -only-testing FRUSExplorerUITests/ResearchColumnTitleTests \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 600
```

**`TwoPaneDocumentTests` (the follow-up to UI review F-2) needs an iPad whose Browse has two columns: an iPad Pro 13-inch.** One
test. It opens the fixture's first document (`frus1961-63v06`) from Browse's two columns, and measures the text beside the
Research rail, which the launch opens (#2320). The list on the left must be gone, so the text begins at the window's edge and
has more than six tenths of its width. **Back** must bring the list back, and a document opened by *Continue reading*, with
nothing before it, must have a **Back** too. It skips on an iPhone, and where Browse has one column. It had no row in the
index until row L200, which put one *Working on:* line over both columns.

**Measured** on 2027-01-01 (`d1f988083`), on an iPad Pro 13-inch (M5) under iOS 27.2, upright: 1 test, 1 passed (52 s). The text had
751.5 of the window's 1,032 points, from its left edge, and the rail had the rest.

```bash
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -only-testing FRUSExplorerUITests/TwoPaneDocumentTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`BrowseRootSelectionTests` (#1431) is Browse's sibling and needs the same iPads: iPad Pro 13-inch
or iPad Air 13-inch, turned to landscape by the suite.** It lives in `TwoPaneDocumentTests.swift`
and asserts that the door the Browse two-pane's detail was opened from — a row or tile on the
corpus root, a root-search result, or the Continue reading row — is the only element under the
`browse.root.` identifier prefix whose `.isSelected` trait is set. Like the Research suite it reads
the trait and not the fill (measured: with the row fill removed, its first test passed);
`BrowseRootOpenMarkSourceTests`, in the unit target, pins the fill on every door in the source.
Both suites read the content width through `TabBarNavigator.settledContentAreaWidth`. On an iPhone
all four tests skip as iPad-only before launching, so an iPhone run is a skip, not a guard. Under
the 820 pt gate the first three skip naming the width; over it a missing two-pane or a door lost on
the representation toggle fails. The fourth, the Continue reading row, needs the 1,100 pt DOCUMENT
gate (the list pane survives a document only with room for the Research rail), so it switches to
the floating bar itself — in landscape a 13-inch iPad's sidebar leaves 1,086–1,096 pt — and skips
below 1,100 pt naming the width; it seeds `frus1961-63v06` and a research note on its `d2`, taps
Index Now when the fixture's compilation offers it, and after Continue reading reads `d2` in
Research, so a newer reading-history entry must leave the row marked and naming its own document.
Expect **4 tests, 0 skipped**. Measured green on iPad Pro 13-inch (M5), iOS 26.3, launching in the
floating bar, and on iPad Air 13-inch (M4), iOS 27.0, launching in the sidebar. Those are the only
devices measured, not the only ones it runs on: an iPad mini or 11-inch in landscape clears the
gates too, so there the suite runs, and can fail.

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300 \
  -only-testing FRUSExplorerUITests/BrowseRootSelectionTests
```

**On the iPad Pro 13-inch (M5) under iOS 27.0 (`9AB3A0C9`), 3 of 4 pass and the Continue reading test fails on `v2` itself (measured 2026-11-15, L15, #1905).** `testTheResumeRowIsMarkedWhileItsDocumentIsOpen` stops at "the seeded compilation's row is absent", after it taps the fixture volume's row, on `v2` at `7918075f` as on L15's branch, warmed and given 600 s; the simulator held the fixture `frus1961-63v06` (six documents). Not investigated further. The other three, the doors' titles among them, passed; the first run of that day, on a simulator just booted and given 300 s, timed out on its first test and passed it when the simulator was warmed first and given 600 s.

**Settled by R5 (2026-11-18), in test code.** The fixture volume's page opens on its Editors' Annotations (#1860), which in a 13-inch iPad's landscape detail pane fill it, so the compilation's row starts below the fold, out of the lazy List's tree: the failure's saved tree ended in the annotations' rows (*Marked editorial omissions*, two documents). The test now scrolls to the row, up to eight swipes, before it requires it. Measured after on the same iPad, warmed and given 600 s: passed (274 s).

**`ClusterPageNameTests` (row L98 of the plan of record from 2026-11-25, #2158) runs on an iPad and an iPhone: the iPad's case and the iPhone's each skip on the other device, so one device alone is not the guard.** It lives in `TwoPaneDocumentTests.swift`, beside `BrowseRootSelectionTests`. It launches on Browse with the downloaded-only filter off, opens the root's Clusters door (`browse.root.clustersTile`) and the first cluster on the list, the largest, taking the cluster's label from its row as VoiceOver reads it (*terms · joined, N documents*), and reads the page (`browser.clusters.documents`, its `List`) for an element carrying `browser.clusters.documents.name` or reading the label, which must read the label whole. It seeds nothing: the clusters are the bundled map's, and the page draws a volume not on the simulator as a grey row.
- `testTheIPadPageNamesItsClusterInBothRepresentations` (iPad): turned to landscape, it requires Browse's two-pane, 820 pt read by `TabBarNavigator.settledContentAreaWidth`, and skips under it naming the width; reads the page in the representation the install has; toggles the tab view's sidebar and reads it again in the other; and asserts once both are read, so a failure names each representation that lacked the name. **Where the other representation leaves Browse's content under the gate** (the sidebar's 619 points in the 899-point window R11's long-used 27.2 iPad gave the app in Windowed Apps), it reads the first alone, asserts its name, and then skips, saying which representation it read and the other's width; until L142 (#2251, answer 640) it passed there with one representation read. A run reaches that path upright on the iPad Pro 13-inch with the floating bar first, where the sidebar leaves Browse 752 points: there L142's scratch runs skipped as built and failed with the first representation's name check broken, neither skipping (plan of record, decision 991). `tearDown` toggles the install's representation back while the iPad is still in landscape, then turns it back.
- `testTheIPhonePageLeavesItsNameToTheBar` (iPhone): the control, the page as it was: the bar names the cluster (`navigationBars[label]`) and the page holds no name of its own.

Each pass keeps a screenshot (*The cluster's page — floating tab bar*, *— sidebar*, *— iPhone*), and the log prints the bars' identifiers and the name's frame. **Read the screenshots, not the bars' identifiers, for what the bar draws:** in both of the iPad's representations the window's bar carries the cluster's label as its identifier, and only the sidebar's draws it; with the floating tab bar the tab bar takes the title's place (#1430). That is why the test reads the page and not the bar. A landscape screenshot is saved in a portrait frame, its right edge cut off.

**Measured** on 2026-12-04, each run under the heavy-job lock. **At `754519ec`, the test alone over `v2` at `4b30135c`: iPad Pro 13-inch (M5) (`6F46E6FA…`), `OS=27.2`: 2 tests, 1 failed (231 s) and the iPhone's skipped**, the failure naming both representations, the install's the sidebar, at a content width of 1,096 points, and the floating tab bar's at 1,376, for the page of *nanking · shanghai · chinese · tientsin* (37,899 documents), listed by XCUI's first check about 4 s after the tap; **iPhone 17 (`80CF0F18…`), `OS=27.0`: 2 tests, 1 passed (87 s) and the iPad's skipped**, its bar and its breadcrumb naming the cluster. **At `ddd7e402`, the fix: on the iPad, 2 tests, 1 passed (268 s) and the iPhone's skipped**, the name read in both representations, its row's frame from 155.5 points down, under the bar, which ends at 86, and 727.5 points wide beside the sidebar and 1,007.5 with the tab bar; **on the iPhone, 2 tests, 1 passed (92 s) and the iPad's skipped**, the page as it was.
```bash
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -only-testing FRUSExplorerUITests/ClusterPageNameTests \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 600

Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/ClusterPageNameTests \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 600
```

**`BrowsePageNameTests` (row L101 of the plan of record from 2026-11-25, §5's *Found by L98*, the rest of #2158's question; and row L103, §5's *Found by L101*) runs on an iPad and an iPhone. On the iPad no test skips, and on the iPhone one does, the era's list, a cell of the matrix only an iPad draws. The iPad's run is the guard, and the iPhone's is the control, which passes on the code before L101 and L103 too, so an iPhone run alone guards nothing.** It lives in `TwoPaneDocumentTests.swift`, after `ClusterPageNameTests`. Each test launches on Browse with the downloaded-only filter off, opens a door on the root and a row on the door's page, taking the page's name from that row as VoiceOver reads it, and reads the page's `List` for an element carrying the page's name identifier or reading the name, which must read it whole. It finds the list by something the page has always carried, so the same test reads the code before the fix.
- `testASubseriesPageNamesItsSubseries`: Subseries (`browse.root.subseriesTile`) and the first subseries listed (*Subseries 1989-92, 1 volume*, which read *1 volumes* before L103); the page found by its *Published* count; `browser.subseries.name`.
- `testAScopePageNamesItsScope`: My Scopes (`browse.root.scopesRow`) and the seeded *UI Test Scope* (`FRUS_UI_TEST_SEED_SCOPE=1`); found by its caption (*… in this scope, by volume number.*); `browser.volumeList.name`.
- `testAWorkingCorpusPageNamesItsCorpus`: Working Corpora (`browse.root.corporaRow`) and the seeded *UI Test Working Corpus* (`FRUS_UI_TEST_SEED_CORPUS=1`); found by its coverage line (*… indexed on this device*); `browser.corpora.documents.name`.
- `testAnAnnotationLayerPageNamesItsLayer`: Editors' Annotations (`browse.root.annotationsTile`) and its first layer, *People tagged* (`annotations.layer.people`); found by its reach (`annotations.category.reach`); `annotations.category.name`.
- `testAnAnnotationLayersListNamesItsLayerAndHalf` (L103): Editors' Annotations, *People tagged*, and on its page *Volumes without it* (`annotations.drill.without`), at the page's foot, which the test swipes clear of the sync banner before it taps, as a door; the name *Without:* and the layer's name as the axis's row reads it, *Without: People tagged*; the list found by its caption, a count of volumes and the layer's rule in one sentence (*265 of 553 volumes. A volume counts when …*), the layer page's reach (`annotations.category.reach`), which reads the same way, left out; `browser.volumeList.name`.
- `testAnEraCellsListNamesItsLayerAndEra` (L103), on an iPad alone: Editors' Annotations and the matrix's cell for *People tagged* in 1955–1968 (`annotations.cell.people.1955-1968`); the name the cell's spoken label gives before its count, *People tagged, 1955–1968*; the list found by its caption (*1955–1968: 114 of 114 volumes. A volume counts when …*); `browser.volumeList.name`. On an iPhone it skips, naming the matrix.

On the iPad, turned to landscape, a test requires Browse's two-pane, 820 pt read by `TabBarNavigator.settledContentAreaWidth`, and skips under it naming the width; reads the page in the representation the install has; toggles the tab view's sidebar and reads it again in the other; and asserts once both are read, so a failure names each representation that lacked the name. Where the other representation is under the gate, it skips once the first's name is read, as `ClusterPageNameTests`' iPad case does (L142, answer 640). `tearDown` toggles the install's representation back while the iPad is still in landscape, then turns it back. On the iPhone, upright, each test is the control: the bar names the page (`navigationBars[label]`) and the page holds no name of its own. Each pass keeps a screenshot (*the subseries's page — floating tab bar*, *— sidebar*, *— iPhone*, and so for each page), and the log prints, tagged `[L101]`, the row's words, the name's frame and the bars' identifiers, and, tagged `[L103]`, the drill's words and where the swipes left a door or a drill, with the banner's top. **As for `ClusterPageNameTests`, the bars are not the oracle:** in both of the iPad's representations the window's bar carries the page's title as its identifier, drawn or not.

**A door near the foot of the iPhone's root lies under the sync banner** (`tabShell.syncBanner`, *Local Only*, in the bottom safe area): My Scopes' row, 719 to 771 points down, read as hittable, and a tap on it landed on the banner, from 722 down, which opened nothing. The test swipes the root's list until the door is clear of the banner before it taps, as `BrowseWithinScopeTests` does; its first iPhone run, before that, lost the scope's door to the banner. Since L103 (the suite's 1.3) clear means the centre, where a tap lands, above the banner's top, and no longer the row's foot: on the iPad the banner spans the window's foot from 958.5 points down, and in L103's first run the drill *Volumes without it*, at the foot of a layer's page, kept its foot below that through eight swipes at the window's middle, about 150 s of an 8 m 11 s test, while the tap at its centre opened its list.

**Measured** on 2026-12-04, each run under the heavy-job lock, one build for the simulator a run. **At `f5da48ea`, the tests alone over `v2` at `ef78f31c`: iPad Pro 13-inch (M5) (`6F46E6FA…`), `OS=27.2`: 4 tests, 4 failed** (3 m 17 s to 4 m 51 s each), each naming both representations, the install's the sidebar, at a content width of 1,096 points, and the floating tab bar's at 1,376, for the pages of *1989-92*, *UI Test Scope*, *UI Test Working Corpus* and *People tagged*; **iPhone 17 (`80CF0F18…`), `OS=27.0`: 4 tests, 3 passed** (52 s to 1 m 43 s), each bar naming its page, and the scope's failed on the banner (above). **At `8d19980d`, the fix: on the iPad, 4 tests, 4 passed** (3 m 37 s to 4 m 41 s), the name read in both representations, its row's frame from 155.5 points down, where L98's cluster row stands, the page's list beginning at 120.5, and 727.5 points wide beside the sidebar and 1,007.5 with the tab bar; **on the iPhone, 4 tests, 4 passed** (59 s to 1 m 50 s), the pages as they were. `ClusterPageNameTests` in the same runs, against the rule's new name: on the iPad 1 passed (232 s) and the iPhone's skipped, on the iPhone 1 passed (53 s) and the iPad's skipped.

**Measured for L103** on 2026-12-05, each run under the heavy-job lock, one `build-for-testing` a run, which both devices' runs used. **At `1ba76da9`, the two tests alone over L101's head, `d2711c37`: on the iPad, 2 tests, 2 failed**, each naming both representations while the bar's identifier named the list: *Without: People tagged* (8 m 11 s, the eight swipes above about 150 s of it) and *People tagged, 1955–1968* (4 m 3 s); **on the iPhone, 2 tests, 1 passed and 1 skipped**: the control (2 m 32 s, one swipe bringing the drill clear of the banner), and the era's list. **At `184f17bd`, the fix: on the iPad, 6 tests, 6 passed** (3 m 37 s to 4 m 54 s), the two lists' names read in both representations where L101's pages put theirs, 155.5 points down, and the drill tapped with no swipe, its centre above the banner (913.5 to 965.5 points down against 958.5), so its test took 4 m 54 s; **on the iPhone, 6 tests, 5 passed and 1 skipped** (60 s to 1 m 36 s), one swipe bringing the drill clear (649.7 to 701.7 against the banner's 721.7).
```bash
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -only-testing FRUSExplorerUITests/BrowsePageNameTests \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 600

Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/BrowsePageNameTests \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 600
```

**`WordCloudLensTests` (#1373) is a guard only on an iOS 27.0 simulator.** On iOS 27.0 an
`NLTagger` scheme whose first use in a process fails stays failed for that process; the app's
`NaturalLanguageReadiness` warm-up (WordCloudKit) prevents it, and these tests assert that a
part-of-speech or entity lens keeps something whenever the warm-up's request for the scheme it
reads (lexical classes, names) answered `available`. On the pre-fix tree they failed on the iPad Pro
13-inch (M5) and the iPhone 17e, both iOS 27.0, and those two requests answered `available` in every
iOS 27.0 launch whose warm-up line was recorded (103, all on the iPhone 17e). On the Mac the warm-up
starts **at launch**, as the first statement of its `FRUSExplorerApp` init; on iPhone and iPad it
starts on the app's **first foreground** (#1539), because a background launch runs the init too — the
iOS init's first statement installs `LanguageAnalysisLifecycle`, which makes any earlier first use
wait for that foreground (`NaturalLanguageReadinessScanTests.initsInstallTheLifecycleBeforeAnythingCanTag`
and `onlyTheMacInitStartsTheWarmUp`). Either way it has usually finished before a test first tags,
and no runtime test reliably sees the gate that makes a tagger wait for it —
`taggerReadsTheVerdictBeforeItBuilds` pins that wait in the source instead. Since #1539 a lemma
request that does not answer within its 30 s in the foreground withholds the lemma scheme from every
tagger built until a request for it answers (one left unanswered by a trip to the background keeps
the whole verdict pending instead), so in such a launch the word lenses count printed forms, and the
printed line contains `withheld=[Lemma]`. An earlier attempt moved
it to first use after counting 7 of 14 iPhone 17e launches losing the lemmatiser at launch against 1
of the 14 recorded on first use (six more went unrecorded, one of which spent the full 30 s budget);
those were blocks of one arrangement at a time, and rotated launch by launch on the same simulator
the launch start, the search-boot start and first use lost it in 7, 5 and 6 of 25 launches — the
simulator's state, not the arrangement. So on that one iPhone 17e, over the 2 to 28 minutes after
it booted, about one launch in four (18 of 75) lost its lemmatiser wherever the warm-up started —
where a command-line probe on a warm iPad Pro lost it in 1 of 41 processes, so do not read the rate
as a property of iOS 27.0. Such a launch is the canary's to report, and a passing run does not mean
every launch lemmatised: read the printed line. Counted again on 2026-10-12 (#1608): the iPhone 17
under iOS 27.0 kept its lemmatiser in 15 launches of 15, and the iPad Pro 13-inch (M5) lost it in 1 of
3, the first after its boot, which was this pair of suites' own run (8 tests passed in it, its line
reading `Lemma=timedOut@30.002s withheld=[Lemma]`). Since #1608 such a launch also ranks: Collocates,
Distinctive sizing and Related Documents' shared words compare printed forms with a reference counted
as printed. To have one on demand, launch a Debug build with `FRUS_DEBUG_NO_LEMMA_ANSWER=1`
(`CLAUDE.md`, "To see a launch with no lemmatiser"). Each run's `NaturalLanguageReadinessWarmUpTests`
prints the warm-up it saw (`[#1373] …` — the release log's own line since #1539: what started it,
how far into the process, what each request answered and what was withheld), which is how those
launches were counted. On the **iOS 26 simulators** (26.3,
26.4 and 26.5 measured, iPhone 17) no request answers and nothing tags at all, so below 27 the
warm-up does not ask (`NaturalLanguageReadiness.asksForAssets(onMajorVersion:)` — it used to wait
out the 30 s budget in every process there) and the same tests fall back to checking that the
canary agrees with the tokenizer: a control there, not a guard. Under `swift test` on the macOS host
(`WordCloudKitTests`) tagging works with or without the warm-up, so those runtime cases are controls
too.

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.0" \
  -only-testing FRUSExplorerTests/WordCloudLensTests \
  -only-testing FRUSExplorerTests/NaturalLanguageReadinessWarmUpTests
```

**`CrossReferenceMatrixScrollTests` (#1379) must run on BOTH an iPad and an iPhone, and one
destination gives you only one idiom's cases.** It lives in `AnalyticsRotationTests.swift` and
launches with `FRUS_UI_TEST_SEED_CROSSREF_MATRIX=1`, which writes 422 citations among fifteen real
volumes into the index so the matrix is full with nothing downloaded (`UITestVolumeSeeder`); every
later debug launch without the key deletes them again. It turns the device to portrait itself. The
two page-scroll tests need an iPad whose portrait window shows the whole 565 pt grid — iPad Pro
11-inch (M5) and iPad mini (A17 Pro) are the ones measured — and skip on an iPhone, where a window
shorter than the grid and the chrome above it would fail the second however the matrix scrolled.
`testTheCellsScrollSidewaysBesideLabelsThatStayPut` needs a window under 707 pt, where the cells
really scroll sideways, and skips on every full-screen iPad naming the width it measured: an iPhone
in portrait runs it. The label-width and row-alignment tests run on both. Expect **5 tests, 1
skipped** on an iPad and **5 tests, 2 skipped** on an iPhone. On `v2`'s layout, iPad Pro 11-inch
(M5), iOS 26.5: a 260 pt drag from a matrix cell moved the *Landmark Documents* heading 0 pt, the
last row never came on screen in six drags of the page, and the row labels ended at x 229.5 instead
of 293. On an iPhone 17, iOS 26.5, a sideways drag carried a row label from x 16 to −124 with the
cells, and an upward drag from the cells moved the page 0 pt. On iPad Pro 11-inch (M5), iOS 27.0,
with the timeout flags below, it ran 5 tests with 1 skipped and none failed, its analytics window
full screen at 834 pt. **A drag must not start at the foot of an iPhone's
screen**: there it is the system's home gesture, and the sideways test's first run measured the app
shrinking toward the Home Screen, which is why it raises its row into the upper two-thirds of the
window first. The Mac's scrolling over the matrix is checked by eye, with the steps in
`Planning/DEVELOPMENT-PLAN.md` (2026-09-25). The **wheel** half passed on 2026-09-25 on an isolated
Mac copy (`Planning/Completed/Mac-Check-2026-09-25.md`, A2: the page scrolls and nothing inside the
matrix scrolls on its own); a two-finger **trackpad** swipe and the row label's tooltip could not
be driven there and are still owed.

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 11-inch (M5),OS=27.2" \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300 \
  -only-testing FRUSExplorerUITests/CrossReferenceMatrixScrollTests

xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300 \
  -only-testing FRUSExplorerUITests/CrossReferenceMatrixScrollTests
```

**`CrossReferenceRankingChartTests` (#1473) runs on any iPhone or iPad and never skips, and on an iPad it is a
guard only because its floor is 150 pt**; it lives in `AnalyticsRotationTests.swift` beside the matrix suite and
launches with the same `FRUS_UI_TEST_SEED_CROSSREF_MATRIX=1`. It reads the Most-Referenced Documents chart's bars
by their VoiceOver value ("N inbound citations"). Swift Charts gives each bar's element the bar's ROW ACROSS THE
PLOT, not the bar's length (every one 218 pt on an iPhone 17), so it is the plot's width it requires: at least
`RankingChartAxis.minimumPlotWidth` less 10 pt, 150 pt, inside the window (`RankingChartAxisTests` reads the UI
suite's spelling of the figure). `v2`'s label column is its widest title's one line, about 961 pt whatever the
device: on an iPhone 17, iOS 26.5, every bar was 1 pt wide at x 977 of a 402 pt window, and a 13-inch iPad in the
portrait the suite sets keeps a plot of only about 31–39 pt. The suite's first floor, 20 pt, passes that: a mutant
leaving the iPhone 17 a plot that size drew every bar's row 36 pt wide, which the 150 pt floor fails. The first iPad
run was #1797's, on the fixed code, so that the floor fails the code before #1473 on an iPad is still reasoned. The Mac, where #1473 was found at 720–820 pt,
has no UI target: `RankingChartAxisTests` draws the chart at 720, 820 and 402 pt and counts the bars in the
pixels, and the by-eye check is the owner's. **Since #1797 two more tests tap the ranking's first bar and its
title** and find the document open: the fixture's documents are in volumes the simulator lacks, so each opens
on its *Volume Not Downloaded* page, which names the volume, as the list's row opens it. Each bar is now a
button over its row across the plot (identifier `crossRefAnalytics.ranking.bar.<volume>/<document>`, which
`RankingChartAxisTests` holds the suite's spelling to), so the first test still measures the row Swift Charts
gave the mark: 218 pt on the iPhone 17, as before. Measured on the iPhone 17, iOS 27.0, and an iPad Pro 13-inch (M5), iOS 26.5: **3 tests, 3 passed** on each;
on the iPhone, with the screen's chart given no action, as on `v2`, both tap tests fail (no bar button). **Since R14 a fourth
test, `testEveryBarHasItsCount`, reads each bar's count from the screen's picture** (answer 904). The chart hides its marks from
VoiceOver, since the buttons speak for them. A mark hidden after its count was put beside it took the count off the screen once
something had read the page's accessibility tree, as any UI test does, under iOS 27, whichever SDK the app says it was built
with, and in 1.1 as in 1867. No query
can see that, because a count is part of no element, and a drawing made in a unit test has its counts. The fixture's first document
has 12 references and the others 10, or every bar would reach the plot's end and leave its count no room. On the chart as it
was, the test finds 0 of 15 counts on an iPad Pro 13-inch (M5) under 27.2 and 0 of 10 on an iPhone 17 under 27.0, whose screen
holds ten of the bars. Under iPadOS 26.5 all 15 stay, so **a run on iOS 26 guards nothing**. Expect **4 tests, 4 passed**.

**`CollectionProseRowRestTests` (#1360) must run on an iPad AND an iPhone; it lives in
`CollectionEditorTitleTests.swift`.** It types a long paragraph into a collection note block (and into the
introduction in Collection settings), puts the keyboard away and asks Vision what the text view DRAWS — a text view's
`value` is its whole text whether or not any of it is on screen, so no XCUI query can see the defect. Two more tests
read the block while it is edited: at AX3 a tap must not SHRINK it (six resting lines, 292 pt, outgrow the 220 pt
editing height), and typing into the Text Color picker's own Red field — which takes focus, where merely opening the
picker does not — must not collapse it. The two idioms reach different screens. On iPhone the Add menu is one nav-bar
menu and Collection settings is a pushed screen. On iPad settings is a sheet and the Add menu is the toolbar's ＋ Add,
inside its ⋯ overflow only where the toolbar is too narrow for it: measured, iPad Air 11-inch in portrait at the
default text size, but not at AX3 on the same device and not on iPad Pro 13-inch (iOS 26.4), where every note-block test
took the plain Add. Every test fails on the code it guards on both idioms — the three resting tests on v2's row, the two
editing tests on #1360's first build — measured on iPad Air 11-inch (M4) and iPhone Air, iOS 26.5. Expect **5 tests, 0
skipped** on each. The AX3 tests prove their size took effect from the recognized line height, and the default-size
test checks the other side of the same threshold. The unit half is `FRUSExplorerTests/RichTextRestingCapTests`. A
`name=` alone picks one of several runtimes on this machine, so pin the OS the figures came from.
**Every wait in it is 30 s, and give it 600 s a test** (2026-10-17, plan of record §6g). In #1704's runs on iPad Air
11-inch (M4) 3 passed and 2 failed: `testALongIntroductionRestsOnItsOpeningWords` ("Done did not put the keyboard away",
its first check of the settings sheet's Done taking 4.3 s) and `testTextColorKeepsALongNoteBlockOpenWhileItsPickerIsUp`
("The colour picker did not close", and once "Text Color opened no colour picker with a Sliders tab"), each the same way
on `v2` at `a9361e7e`, built in a control worktree; iPhone Air passed all 5. The cause is the one
`CollectionEditorTitleTests`' entry above gives: a 5 s wait ran out while XCTest's first check, a second in, was still
running. With every wait at the suite's `patience`, 30 s, it passed whole on both on 2026-10-17 with the commands below:
**5 tests, 0 skipped, 0 failed** on each, in 583 s on the Air and 590 s on the iPhone Air. The wait for the keyboard to
go took about 5.3 s on the Air and 5.5 s on the iPhone Air in that run, past the old 5 s. The slowest test took 137 s,
but #1704's runs of the Text Color test on the Air reached 214 and 228 s before failing in its last steps, so the
commands pass 600 s.

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Air 11-inch (M4),OS=26.5" \
  -only-testing FRUSExplorerUITests/CollectionProseRowRestTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600

xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone Air,OS=26.5" \
  -only-testing FRUSExplorerUITests/CollectionProseRowRestTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`CollectionListManagementTests` (#1823) must run on an iPhone AND an iPad; it lives in
`CollectionEditorTitleTests.swift`.** It drives the Collections list's three delete routes — a row's menu, its swipe,
and Edit's Delete over two chosen rows — and its Rename, and requires the delete dialog before anything goes and the
collection gone only after the dialog's Delete. The idioms present that dialog differently, which is why it needs both:
on the iPhone an action sheet with a Cancel, on the iPad a popover hanging from the row (or from Edit's Delete) with no
Cancel, which the menu test closes by tapping outside it. Its two collections are the launch's own seeds,
`FRUS_UI_TEST_SEED_PROJECT=1`'s unattached collection and `FRUS_UI_TEST_SEED_SAVED_SEARCH=linked`'s smart one, in the
in-memory store, so each launch has both and nothing is left behind. Nothing skips: expect **4 tests, 0 skipped** on
each. On the code before #1823 every test fails, by reading rather than by a run: the row's menu had no Rename and no
Delete, the list had no Edit, and the swipe's Delete deleted at once, so no dialog appeared. Measured 2026-11-01, Xcode
27.2: **iPhone 17, iOS 27.0, 4 tests, 0 failed, in 64 s** (13–20 s a test), and **iPad Pro 13-inch (M5), iOS 27.0, 4 tests,
0 failed, in 65 s**, each beside `CollectionEditorTitleTests`' 9, which passed with their expected skips (0 and 3). Give it 600 s a test, as for the suite it shares a file with.

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/CollectionListManagementTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600

xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.0" \
  -only-testing FRUSExplorerUITests/CollectionListManagementTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`CollectionRowDeleteTests` (#1919, MAC-2, in `CollectionEditorTitleTests.swift`) runs on an iPhone and an iPad, and
nothing skips.** It writes a note block into the seeded collection (`FRUS_UI_TEST_SEED_PROJECT=1`'s, which holds `d1` of
`FRUS_UI_TEST_SEED_VOLUME`'s volume), swipes it, and requires **Delete Note Block?** with the block and its text still
there; closes the dialog and requires the text intact; then deletes the block through the dialog. Its second test
requires the seeded document's row, at its defaults, to go on its swipe with no dialog, since the rule asks only where
there is something to lose. **Under iOS 27.0 the dialog is a popover pointing at the row on the iPhone as on the iPad**,
with no Cancel, which the test closes by a tap outside it; the collection list's own delete dialog, which hangs on no
row, is an action sheet on the iPhone (`CollectionListManagementTests`, above). A swipe over a block still being typed
in may only end the typing, so the test swipes a second time when the first revealed nothing. **What its first run
caught:** with the dialog in place but the swipe still `.onDelete`'s, the note block left the list at once and no dialog
showed (iPhone 17, iOS 27.0), and the block came back when the collection was opened again. A destructive swipe button,
which `.onDelete` makes, animates its row out as if deleted and takes the row's dialog with it, as
`VolumesStorageHubView` had found; each row now has a swipe action of its own, red by tint. **Measured on L19's code,
iOS 27.0:** 2 of 2 on the iPhone 17 (191 s and 61 s) and on the iPad Pro 13-inch (M5) (218 s and 59 s). In every run of
that code the swipe was a full one and acted at once. **On the code before L19** (iPhone 17) the note block's test fails
at its dialog, which is its guard. The untouched document's test fails there too and guards nothing: the swipe stopped
at `.onDelete`'s revealed Delete, which the cell does not hold, so the helper tapped nothing and the row stayed (the
run's recording).

**`CollectionFactsAccessibilityTests` (L43, in `CollectionEditorTitleTests.swift`) runs on an iPhone and an iPad, and
nothing skips.** Each control L43 adds speaks its name and its value, read back as XCUI reads an element's label and value
(the Collections design's §9). The first test makes a new collection and adds a section heading: the section's sheet's
*Headnotes* reads *Default*; then in Collection settings, *Opening* reads *The volume’s heading leads* (decision 159), *See
also* is off, *Citation style* reads *History at State* (Settings ▸ Display's, decision 160), and *Wording* opens on its ten
fields, each named "Contents, printed as" (and so on) with the word it prints for its value. It finds each of *Wording*'s
fields by its identifier or by the name VoiceOver reads. The second opens the seeded
document's settings and requires no *Date line* until *Title override* has text, then the line typed into it as its value.
The iPhone pushes Collection settings and a document's settings, and the iPad presents both as sheets: different code.
**Measured on L43's code, iOS 27.0:** 2 of 2 on the iPhone 17 (526 s and 115 s) and on the iPad Pro 13-inch (M5) (531 s and
121 s), on a Mac running other builds, where each query took 5 to 20 s. **Two findings made the first run fail on both
devices, each a test's lookup and not the screen** (the screen recording showed every field drawn): an
`accessibilityIdentifier` on the *Wording* `DisclosureGroup` reached the text fields inside it in place of their own, so it
now sits on the group's header; and under iOS 27 a form's `TextField` carries no label, its title unshown, so
`textFields["Title override"]` matched nothing. The test finds the title field by an identifier, and the *Date line* field
has an `accessibilityLabel`, without which VoiceOver would name it by its placeholder. On the code before L43 it fails at its
first control, which does not exist.
**Since L44 it reads the controls where L44 put them:** *Opening* and *See also* in the Documents step, *Citation style* in
Collection settings, *Wording*'s ten fields on a screen of their own, and the section's *Headnotes*, whose first choice now
says what it follows, *Follow the collection: Off*. **Measured on L44's code:** on the iPhone 17, on `cb1b9beb`, 2 passed (373 and 106 s); on the iPad Pro 13-inch (M5), 2 passed (381 and 119 s).
**The third, since L109 (#2084):** the seeded document's *Title override* reads *Title override* as its label, and its
placeholder, waited for until it names the series (the volume's title stands in until the citation resolves), carries no
`_` or `*`. The placeholder is the citation the export's heading prints when the field is blank, which `exportCitation`
hands back with the exporters' italic marks, `_Foreign Relations of the United States, …_`; it now shows the citation
through `CitationPlainText`, as Copy Citation does, and the field has an `accessibilityLabel`, as the *Date line* has.
**On the code before L109** (`v2` at `5a9e2081`, iOS 27.0) it fails on the iPhone 17 (66 s) and the iPad Pro 13-inch (M5) (133 s) at its placeholder check, after its wait for the citation had passed: the placeholder read `_Foreign Relations of the United States_, 1961–1963, Volume VI, Kennedy-Khrushchev Exchanges, ed. Charles S. Sampson (Washington, D.C.: Government Printing Office, 1996), Document 1.` The label's check, after it, was not reached. **Measured on L109's code** (`8ea053b5`): on the iPhone 17, 3 passed (470, 108 and 50 s); on the iPad Pro 13-inch (M5), 3 passed (517, 119 and 46 s).
**Since L193** the first also turns on *Number the documents*, off for a new collection, whose label says what it prints, and
reads twelve of *Wording*'s fields: *Item* and *Items* are among them, which show only while the documents are numbered. **On
L193's code** (`44ed6c5fb`, 2026-12-31), 3 passed on the iPhone 17 under 27.0 (37, 16 and 11 s) and on the iPad Pro 13-inch
(M5) under 27.2 (51, 18 and 12 s).

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/CollectionFactsAccessibilityTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 900 -maximum-test-execution-time-allowance 900

xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.0" \
  -only-testing FRUSExplorerUITests/CollectionFactsAccessibilityTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 900 -maximum-test-execution-time-allowance 900
```

**`CollectionTemplateStepsTests` (L44, in `CollectionEditorTitleTests.swift`) runs on an iPhone and an iPad, and nothing
skips.** The iPhone pushes Collection settings and each step in the editor's stack; the iPad pushes each step in the
settings sheet's own stack: different code. Three tests: a new collection's step rows say what it is (*Like Full text as
printed · 2 differ*, J26, and *Contents by citation*), a card writes its seven with the line and *Undo* under it, in view
(J17), and *Undo* puts them back; the one tap on step 2's row adds *Bibliography, Sources & Archives and Note on the
Text*, names each on the row and takes them out again with its *Undo* (J14), and step 2's *All* and *None* add and remove
with their line and *Undo*, a tick speaking its block's name and whether the collection has it; a section's sheet holds
the section's settings and none of the collection's, each first choice saying *Follow the collection: On*, and the count
at the collection, *1 sets its own*, opens the list whose *Clear* returns the section to following. **A picker is read as
VoiceOver reads it, its label then its value**: under iOS 27 a form's menu picker carries its choice in its label,
"Footnotes, Off", with an empty value. The first run waited on the value alone and failed at "Footnotes did not take
Off" while its screen recording showed the picker at *Off*. **Measured on L44's code, iOS 27.0:** on the iPhone 17, on `8dea5088`, 2 passed (149 and 218 s), and the section's sheet passed alone (274 s) once its picker was read as VoiceOver reads it; on the final code, `cb1b9beb`, 3 passed (251, 150 and 223 s); on the iPad Pro 13-inch (M5), on `687350ab` before the replay onto L49, 3 passed (260, 143 and 223 s), the picker reading "Footnotes, Off" as its label.
On the code before L44 each test fails at its first step row, which does not exist.
Since L173 the first test also touches the line's sentence, on its last line, 11 points above *Undo*'s words, and requires the
line and the template to stay. **On the code before L173** the touch put the template back, since a button with no style of
its own answers for its whole row in a list; and with `.borderless` alone it did so still, since iOS gives a button the touches that
land near it. **Measured on 2026-12-23, this test alone:** on the iPhone 17 (iOS 27.0) it failed at that touch on `b47112aa`,
before L173, and with `.borderless` alone, and passed on L173's code (22 s); on the iPad Pro 13-inch (M5) (iOS 27.2) it failed
with `.borderless` alone and passed on L173's code (25 s). With `.borderless` alone, on the iPhone, a touch straight above the
words pressed *Undo* from 12 points away and not from 16.

**`CollectionInspectorSwitchNamesTests` (L44, #2006, in `CollectionEditorTitleTests.swift`) runs on an iPhone and an
iPad, and nothing skips.** The seeded export collection's `d1` holds the project seeder's note and, with
`FRUS_UI_TEST_SEED_NOTE_DOCUMENT=d1`, the research seeder's, so its settings draw two notes' switches. It requires two
switches with two names, each the note's opening words (*Include the note “…”*), since what VoiceOver reads for a switch is
its label. **On the code before L44** (in a control worktree at `dc3c7512` holding only this file) it failed on both
devices: two switches, one name, *Include this research note when notes apply*. **On L44's code:** on the iPhone 17, on `cb1b9beb`, 1 passed (79 s);
on the iPad Pro 13-inch (M5), on `687350ab`, 1 passed (62 s).

**`CollectionTemplateFitTests` (L44, #2006, J17, in `CollectionEditorTitleTests.swift`) runs on an iPhone and an iPad,
and nothing skips.** At the default size, AX3 and AX5 it adds a section heading and reads the pill (taller than 45 points
at an accessibility size, which only grown type gives, since the frame is the pill's 44-point hit area), keeps a
screenshot of the outline's section row, opens step 1 and requires *Full text as printed*'s card inside the window; at
the default size, the design's grid of two on the iPad (the card narrower than 60 % of the step's bar) and rows on the
iPhone (wider than 70 %), the design's §5.4; at an accessibility size, the card drawn larger (over 85 points) and one
column (wider than 70 %); then the line and its *Undo* in view after a card, and after step 2's *None*. A fourth test
reads the card at the default size and at AX5 in one run and requires it 1.4 times taller: AX5, since on the iPad the
default size draws two cards to a row, narrower and so taller, and AX3's one column leaves too little growth to tell.
**On the code before L44** that test failed on the iPhone 17 (read then at AX3): the card was 44.7 points high at both
sizes, its type fixed in points. The other three fail there at the pill's growth, at AX3 and AX5, or at the first step
row. **L44's first code showed two defects of its own here.** On the iPad the card was 548
points wide at the default size in a sheet about 580 wide, one column, because the iPad's settings sheet is compact
itself; the editor now passes its own width in (`collectionTemplatesInGrid`). And on the iPhone the pill, beside the
title, was 124 points wide and 126.3 high at AX3 and 469.3 at AX5, *Section* broken inside the word; at the
accessibility sizes it now has a line of its own under the title. The cards on the iPhone then: 76.0 points high at the
default size (370 wide), 155.3 at AX3, 305.0 at AX5. **On L44's code:** on the iPhone 17, on `cb1b9beb`, the cards rows at the default size, 370 points wide and 76 high, 155.3 at AX3 and 305.0 at AX5; the pill on its own line, 312.3 by 48.3 at AX3 and 338.0 by 61.3 at AX5, one line where beside the title it had been 126.3 and 469.3 high; 4 passed (150, 140, 142 and 165 s); on the iPad Pro 13-inch (M5), on `687350ab`, the card 258 points wide and 105 high at the default size, two to a row, and 548 wide, 116.5 high at AX3 and 196.0 at AX5; the pill on its own line, 312.5 by 48.5 at AX3 and 361.5 by 61.5 at AX5; 4 passed (152, 155, 153 and 170 s).

**`CollectionSectionPillHitAreaTests` (L44, #2006, in `CollectionEditorTitleTests.swift`) runs on an iPhone and an iPad,
and nothing skips.** `minimumHitTarget()` grows the pill's content shape to 44 points, and SwiftUI reports a button's
frame from its content shape, so the frame XCUI reads is the hit area while the pill is drawn as before: the test
requires the frame at least 44 points each way (the guard), then taps 20 points above the centre, inside the area and,
on the iPad, 7.75 points above the pill as drawn, and requires the section's sheet. **On the code before L44** the frame
was the pill as drawn: 24.5 points high on the iPad Pro and 38.7 on the iPhone 17, whose outline wraps *Section* over
*defaults* (the control runs' `[L44 pill]` lines, read by the suite's first form, which tapped 8 points past the drawn
edge). There the iPad's tap passed too: the system takes a tap that close to a button by itself, as it took Search's
Filter and pager taps before #1918 (`SearchHitAreaTests`), so the tap is a check and the frame is the guard. The first
form skipped where the frame was over 34 points, which on L44's code is every device (the iPhone read 44.0), so the
frame became the test. **On L44's code:** on the iPhone 17, on `cb1b9beb`, the frame 99.3 by 44.0, 1 passed (35 s); on the iPad Pro 13-inch (M5), on `687350ab`, the frame 147.5 by 44.0, 1 passed (105 s).

**`CollectionTemplateLineAnnouncementTests` (L44, in `CollectionEditorTitleTests.swift`) runs on an iPhone and an iPad
under iOS 27, alone, on a simulator shut down before it.** It listens through iOS 27's VoiceOver service, as
`AddToCollectionAnnouncementTests` does: with VoiceOver on it moves VoiceOver's cursor to *Full text as printed*'s card,
double-taps as a VoiceOver reader activates it, reads VoiceOver's speech four times a second for eight seconds and
requires the line's opening, *Changed Archival source note from Off to On* (the service returns 64 characters and the
line is 77), then moves on from the card to the line and requires *Undo* as the next element (the design's §9). On the
iPhone the line follows the card; on the iPad it follows the grid's row of two. It skips below iOS 27. Under Xcode 27.2
VoiceOver stays on once its speech has been read (`SearchResultVoiceOverTests`' entry), hence alone. **On L44's code:**
on the iPhone 17, on `cb1b9beb`, 1 passed (132 s), the line the element after the card, then *Undo, Button*; on the iPad Pro 13-inch (M5), on `687350ab`, 1 passed (113 s): VoiceOver said "Changed Archival source note from Off to On and Research notes f", its 64 characters, and on from the card read *Full text with your annotations*, the card beside it, then the line, then *Undo, Button*. On the code before L44 it fails at its first step row.

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/CollectionTemplateStepsTests \
  -only-testing FRUSExplorerUITests/CollectionInspectorSwitchNamesTests \
  -only-testing FRUSExplorerUITests/CollectionTemplateFitTests \
  -only-testing FRUSExplorerUITests/CollectionSectionPillHitAreaTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 900 -maximum-test-execution-time-allowance 900

# Shut the iPhone 17 down first (Simulator, or `xcrun simctl shutdown <its UDID>`), then run this alone:
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/CollectionTemplateLineAnnouncementTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

The same two on `iPad Pro 13-inch (M5),OS=27.0`.

**`CollectionCoverageLineTests` (L50, in `CollectionEditorTitleTests.swift`) runs on an iPhone and an iPad, and nothing
skips.** The line of coverage spoken with its tick's name and value (the Collections design's §11, check 8). It launches
with `FRUS_UI_TEST_SEED_PROJECT=coverage`, whose seed writes Run 1's collection of Wave 6 prep: the eight telegrams of
`frus1946v06`, whose editors tagged no one, with a Persons Index and a Sources & Archives block. The line reads the
bundled annotations file, so the simulator needs neither the volume nor an index. It drags the two blocks' rows into view
under the editor's bar and requires the Persons Index's row's value to be the line (*The editors did not tag people in
this collection's one volume, so no one is listed.*), its label naming the block, and Sources & Archives' row to have
none; then opens step 2 and requires the Persons Index's tick to speak, label then value, *Persons Index*, the line and
*1*, and after a tap *0*, the line still said, and Sources & Archives' tick its name and *1* alone. The iPhone pushes
Collection settings and step 2 in the editor's stack, the iPad step 2 in the settings sheet's own stack. It goes back to
the top of the editor before it opens the settings, since on the iPhone the reveal scrolls the settings row out of view,
and it unticks at the switch, at the row's trailing end: a tap at the centre of a form's switch row falls on its label,
which is long here, and toggles nothing (the first run, on both devices). **On the code before L50** the row has no value
and the tick's label is the block's name alone, so it would fail at the row: read from the code, with no control run.
**On L50's code** (`9f948e20`, 2026-11-28): 1 of 1 on the iPhone 17 (310 s) and on the iPad Pro 13-inch (M5) (297 s),
the tick read on each as *Persons Index, The editors did not tag people in this collection's one volume, so no one is
listed.*, value 1 (its `[L50 tick]` line).

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/CollectionCoverageLineTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

The same on `iPad Pro 13-inch (M5),OS=27.0`.

**`CollectionTemplateActionsTests` (L47, in `CollectionEditorTitleTests.swift`) runs on an iPhone and an iPad, and
nothing skips.** *Save as Template…* and *Same Settings for Others…* driven as a reader drives them, on the coverage
collection (`FRUS_UI_TEST_SEED_PROJECT=coverage`, the eight telegrams of `frus1946v06`, every choice following), which
needs neither the volume nor an index. The first test opens step 1, requires *Save as Template…* named and offered,
types a name in the field it opens (whose label VoiceOver reads, since iOS 27 gives a form's field none), saves, and
requires the saved card drawn chosen (value *Active*), the line *Saved Seminar reader. …* with *Undo*, the button no
longer offered and the line saying why; then *Undo*, which takes the card away and offers the button again. The second
long-presses d470's row, requires *Same Settings for Others…* in its menu, the sheet's *Research notes* among the settings it gives, d473 as
the first document to give them to (the list draws only the rows on screen, two on the iPhone 17, so it is not
counted: the seven are the kit's rule's test), *Give* counting the one chosen, dragged into view, the line *The 1 document chosen already had the same settings as
frus1946v06 d470.* (every choice follows in the seed) with *Undo*, and Done closing the sheet. The iPhone pushes
Collection settings and step 1 in the editor's stack, the iPad step 1 in the settings sheet's own stack. **On the code
before L47** step 1 has no *Save as Template…* and the row no *Same Settings for Others…*: read from the code, with no
control run. **On L47's code** (`c0ff6a4c`, 2026-11-29): 2 of 2 on the iPhone 17 (Save as Template 278 s, Same settings 204 s); on the iPad Pro 13-inch (M5) Save as Template passed (320 s) and Same settings found no line, which the form sheet had left below the fold, so the sheet scrolls to it since `08ef0631` and the test requires the line in view where *Give* was tapped. On `08ef0631` (01:52 to 02:04 UTC, one `Scripts/heavy.sh` call): Same settings passed on the iPad Pro 13-inch (M5) (213 s) and on the iPhone 17 (223 s). Two earlier runs failed on the test's own faults, a count of a list that draws the rows on screen alone and a date compared to the fraction, both fixed.

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/CollectionTemplateActionsTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

The same on `iPad Pro 13-inch (M5),OS=27.0`.

**`CollectionTemplateActionNamesTests` (L47, in `CollectionEditorTitleTests.swift`) runs on an iPhone and an iPad, each
test alone.** What VoiceOver offers for L47's two actions, the plan's "held by the VoiceOver suite, for both actions'
names": a document's row's actions include *Same Settings for Others…* beside *Open Document*, and the seeded saved
template's card (*UI Test Template*, which the coverage value writes) offers *Rename…* then *Delete Template*. It reads
them as `CollectionListRowActionsTests` does, through iOS 27's VoiceOver service, every tap made before VoiceOver is on,
and skips below iOS 27. Under Xcode 27.2 VoiceOver stays on once its speech has been read, so run each test alone, on a
simulator shut down before it, as `SearchResultVoiceOverTests`' entry says. **On the code before L47** the row offers no
such action and step 1 no saved card: read from the code. **On L47's code** (`c0ff6a4c`, 2026-11-29, the iPhone 17): 1 of 1 each, alone on a simulator shut down before it; VoiceOver read the row's actions as *Delete*, *Open Document*, *Same Settings for Others…*, *Move Up*, *Move Down*, *Delete*, and the card's as *Rename…*, *Delete Template* (their `[L47 VoiceOver]` lines). Not run on the iPad.

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/CollectionTemplateActionNamesTests/testADocumentRowOffersSameSettingsForOthers \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

Then `testASavedCardOffersRenameAndDelete` the same way, on a simulator shut down before it, and both on
`iPad Pro 13-inch (M5),OS=27.0`.

**`CollectionInspectorOpenDocumentTests` (#1919, IPA-4, in `CollectionEditorTitleTests.swift`) runs on an iPhone and an
iPad, and nothing skips.** The iPhone's per-entry drill-in and the iPad's Configure sheet are different code. It taps
the seeded document's row, requires **Open Document** (`collection.inspector.openDocument`) in the settings the tap
opens, opens the reader with it, whose navigation bar the document's header or, before it has loaded, its id titles, and
goes Back: on the iPhone to the settings it came from, on the iPad to the editor, since the sheet closes before the
document opens. **Measured on L19's code, iOS 27.0:** 1 of 1 on the iPhone 17 (85 s) and on the iPad Pro 13-inch (M5)
(57 s). **On the code before L19** (iPhone 17) it fails at its first check: the row's settings offer no Open Document. **Run again on L44's code**, which rewrote the settings it opens (`cb1b9beb`): 1 passed on the iPhone 17 (44 s) and
on the iPad Pro 13-inch (M5) (47 s).

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/CollectionRowDeleteTests \
  -only-testing FRUSExplorerUITests/CollectionInspectorOpenDocumentTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600

xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.0" \
  -only-testing FRUSExplorerUITests/CollectionRowDeleteTests \
  -only-testing FRUSExplorerUITests/CollectionInspectorOpenDocumentTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`CollectionHeadnoteWriterChipTests` (L69, in `CollectionEditorTitleTests.swift`) runs on an iPhone and an iPad, and
nothing skips.** Whose headnote a document's settings name (decision 297). It launches with
`FRUS_UI_TEST_SEED_COLLEAGUE_FILE=1`, whose seeder (`UITestColleagueCollectionSeeder`) writes a colleague's collection
file with L58's keys and imports it through `NativeCollectionSerializer.importCollection(from:into:)` once the search
pipeline is built: Jane Doe's headnote on d1, under a file whose author line is *Prepared for HIST 310*; an edited draft
on d2; and on d3 a headnote whose file names nobody, all in the fixture volume (`FRUS_UI_TEST_SEED_VOLUME=frus1961-63v06`).
It opens d1's settings (the iPhone's drill-in, the iPad's Configure sheet), drags them inside their own list until the
headnote card's title is on screen, and requires the chip as an element of its own (`collection.inspector.headnote.writer`)
whose label, what VoiceOver reads, is the export's line, *Headnote by Jane Doe*. **On the code before L69** (`65b2c20a`,
the iPhone 17, 2026-11-29): 1 test, 1 failed at that first check (115 s), the card's texts reading *Key takeaway ·
headnote*, *Yours* and the colleague's headnote. **On L69's code** (`d281965a`, 2026-11-29): 1 passed on the iPhone 17
(105 s) and on the iPad Pro 13-inch (M5) (134 s), whose sheet shows the card's title at its foot.

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/CollectionHeadnoteWriterChipTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

The same on `iPad Pro 13-inch (M5),OS=27.0`.

**`CollectionHeadnoteWriteYourOwnTests` (L83, in `CollectionEditorTitleTests.swift`) runs on an iPhone and an iPad, and
nothing skips.** A headnote its compiler writes from a blank start, on a document with an Apple Intelligence summary, is
captioned as theirs (#2130). It launches with `FRUS_UI_TEST_SEED_PROJECT=export`, whose collection has headnotes on and
`d1` with a summary stored under the collection's prompt, and `FRUS_UI_TEST_SEED_AUTHOR_LINE=Jane Doe`, the collection's
author line (`UITestProjectSeeder` 1.4). It opens d1's settings, drags them until the card's title is on screen (the frame
of the settings' list read once, before the first drag), reads the chip as VoiceOver does, *Headnote by Apple Intelligence
(on-device)*, taps **Write Your Own** (`collection.inspector.headnote.blankStart`), requires the editor
(`collection.inspector.headnote.editor`) blank, types a headnote, taps Save (`collection.inspector.headnote.saveDraft`),
and requires the chip to read *Headnote by Jane Doe*. Each control is found by identifier, app-wide and of any type, and
tapped at its middle once that is in the list's visible part, above the keyboard. **Two first runs failed at the reveal,
not at the card**: they scoped their lookups to the collection view that holds Open Document, which matches nothing once
the drags have carried that button's cell away, so the list read as one with no buttons. **On the code before L83**
(`8ea0c1d6`, the iPhone 17, 2026-12-03): 1 test, 1 failed at **Write Your Own** (156 s), the card's texts reading *Key
takeaway · headnote*, *Headnote by Apple Intelligence (on-device)*, *A stored summary of d1.*, *Edit* and *Regenerate*.
**On L83's code** (`ccb80fa7`): 1 passed on the iPhone 17 (437 s, most of it XCUI's waits: about 6 s an app-wide lookup
and 25 s a tap). **Run the iPad under 27.2, booted first:** on the iPad Pro 13-inch (M5) under 27.0 (`9AB3A0C9`) the
simulator's `backboardd` aborted in Metal, #1620's frames, as the app launched, killing the run (*Test crashed with signal
kill*, 0 tests executed), once booted by the run and once booted first; R6a met the same and passed at a second launch.
At L83's landing (`d85056cd`, 2026-12-03): 1 passed on the iPhone 17 under 27.0 (410 s) and on the iPad Pro 13-inch
(M5) under 27.2 (`6F46E6FA`), booted first (568 s), so allow 900 s a test.

**L94 added two tests** (the owner's Mac sitting of 2026-12-03, D4 and D5), each opening d1's card as the first does
(`openTheCardOnD1()`). `testEditAndWriteYourOwnPutTheCaretInTheEditor` taps **Edit**
(`collection.inspector.headnote.edit`, found by its label beside Write Your Own where the identifier is missing, as on the
code before L94). It requires the editor to hold the keyboard's focus, reading XCUI's `hasKeyboardFocus` every 0.25 s for
5 s, then types with no tap, requires the words in the editor, and cancels (`collection.inspector.headnote.cancel`). It
does the same after **Write Your Own** and saves. `testRegenerateAsksBeforeReplacingYourHeadnote` saves a headnote
written from a blank start and taps **Regenerate** (`collection.inspector.headnote.regenerate`). It requires the alert
*Replace your headnote with a new draft?*, taps **Cancel**, and requires the headnote, its chip *Headnote by Jane Doe*
and no *Generating…* (since L193, no line of a draft being written, `summary.run.line`, which took its place). It then taps Regenerate again and **Replace**, and requires the question to close. The card offers
Regenerate only where Apple Intelligence is, and a simulator's answer is its Mac's, so the test fails naming the texts on
screen where the card offers none. It never asserts the model's new draft. **On the code before L94** (`beb55a8a`, the
tests alone over `v2` at `19b1a665`, the iPhone 17 under 27.0, 2026-12-03), both failed on their defect: D4 at *Edit opened
the editor without the caret in it* (224 s), and D5 at *Regenerate replaced the headnote written here without asking*
(387 s), with Apple Intelligence's new draft already in the headnote's place. **On L94's code** (`f4bfffb8`, test without
building on one build): 3 tests, 3 passed on the iPhone 17 under 27.0 (459, 532 and 472 s, 1,463 s in all), and
3 passed on the iPad Pro 13-inch (M5) under 27.2, booted first: Regenerate's test in one run (574 s), and the first two again in a run of their own (633 and 643 s). On L193's code (`44ed6c5fb`) 3 passed on the iPhone 17 under 27.0 (44, 47 and 45 s). **Pass both allowance flags, as the command below
does.** `-maximum-test-execution-time-allowance` only caps the allowance, it never raises it. A run that passed the
maximum alone at 900 kept the default 600 s, and on the iPad it cut the first two tests at 600 s, each at its last tap,
the editor's Save. Neither was hung: each was waiting on XCUI's lookups of about 6 s.

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/CollectionHeadnoteWriteYourOwnTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 900 -maximum-test-execution-time-allowance 900
```

The same on `iPad Pro 13-inch (M5),OS=27.2`, booted first.

**`CollectionSettingsColumnTests` (L59, L84, L191 and L193, in `CollectionEditorTitleTests.swift`) runs on an iPad, and an
iPhone skips it.** The iPad's settings column (the Collections design's §8.1, item 13; the third review's J13). In landscape, where
the editor is 1,162 points wide or more (`CollectionSettingsColumnMetrics`), a document's Configure opens its settings in
a column beside the outline and the preview, no sheet over the page (no Done in any navigation bar, which only the sheet
has), the preview at least 480 points wide, and the column's Done closes it. With *Show Parts* on at the preview's foot, a
tap on the document's text opens its settings in the column with *Body depth* in view, and a tap on its citation, a link
from end to end, brings *Title override* into view and leaves the app in front (J34); with the parts hidden the same tap
opens Safari, the control that says the tap was a link's. In portrait the same tap on the text opens the settings in the
sheet with *Body depth* in view, and a document's settings are the sheet in portrait, and in landscape at AX3 and AX5,
each of the two measured as it opens. It reads the column by its Done (`collection.settingsColumn.done`), the preview by
the seeded document's paragraph, which only the page prints, and the citation among the app's links. **Run it on the iPad
Pro 13-inch (M5) under `OS=27.2`, in Full Screen Apps.** A fresh 27.x simulator is in Windowed Apps, where a window need
not have the screen's width: set Full Screen Apps (Settings ▸ Multitasking & Gestures, or SpringBoard's
`SBMedusaMultitaskingEnabled` and `SBChamoisWindowingEnabled` false while the device is shut down, the keys the 27.0 mini
holds after L19 set it from Settings) and give Windowed Apps back after, as L59's job did; boot the device first
(`xcrun simctl bootstatus <udid> -b`), since a shut-down iPad met "Failed to prepare device … Invalid connectionUUID
specified" at the runner's launch. **The tab bar's sidebar takes 280 points:** a landscape test closes it and `tearDown`
puts the representation back, as `TwoPaneDocumentTests` does. L59's stage A run found it open, the editor 1,096 points
wide, under the rule, so the settings rightly opened as the sheet while a guard on the editor's bar, which spans the
sidebar, read 1,376 and passed. Allow 900 s a test. **On the code before L59** (L45's, `58e29198`, with this suite: the
harness `2645e879`, not on the branch; 16:34 to 16:51 UTC), its 6 tests with the opening suite's first: 2 passed (portrait's sheet, and AX3's: the field at
y 860, out of view, and none of the eight choices in view as the settings opened), and the column's test failed at its
first check, the settings a sheet, both pointing tests at *Show Parts*, which the iPad's preview did not offer, and AX5's
on the suite's own first form, which took *Title override*, there out of the tree, for the settings' opening; it reads
*Open Document* now. **What the row measured before it built the column's accessibility rule** (stage A's code, the
column at every size, with this suite: the harness `14f2c94b`): in landscape at AX3 the column's header was 48 points high
and the drawn opening under it, at the column's head, 1,015 in 312 of text width, so its first screen held nothing else;
at AX5 the header 63.5 and the opening 1,966.5, nearly two windows. **On L59's code** (`df07dd7a`, the merge with
`v2` at `27d07903`; 18:38 to 19:10 UTC), 6 passed: beside the page (126 s), the column 340 points wide at x 1,036 and
the preview 575 beside it; pointing in landscape (145 s), the tapped text kept at y 796 as the column opened and the
text reflowed; pointing in portrait (102 s); and the sheet in portrait (61 s), at AX3 (171 s) and at AX5 (158 s), the
field at AX3 at y 860, out of view, and at AX5 out of the tree, none of the eight choices in view as the settings
opened.
**L84's seventh test** (`testATapOnTheCollectionsTitleOpensItsSettings`, #2131): with *Show Parts* on in landscape, a
tap on the collection's title as the preview prints it opens the ⚙ sheet, *Collection settings*, with the name's field
hittable. It finds the title among the preview's own texts, since the editor's bar carries the same words. **On the code
before L84** (the tests alone over `911658f9`, `27e7f161`; 01:03 to 01:13 UTC on 2026-12-03) it failed at the tap, at
167 s, after 243 s: no name field and no sheet's Done. **On L84's code** (`136c9d8e`; 03:47 to 04:04 UTC), 7 passed in
930 s: beside the page (196 s), pointing in landscape (146 s), pointing in portrait (98 s), the title (106 s), and the
sheet at AX3 (175 s), at AX5 (148 s) and in portrait (60 s). It taps the title alone, whose field heads the sheet: the
note's and the introduction's reveals, which scroll, were walked on the Mac (the plan's L84 record).
**L191's eighth and ninth tests** (#2426) open the parts collection (`FRUS_UI_TEST_SEED_PROJECT=parts`), the seeded
document under a heading and a note, over a Chronology and a colophon, in landscape with *Show Parts* on.
`testATapOnANoteOrAHeadingOpensItsRowForTyping` collapses the note's section in Contents and taps the note in the
preview: the section opens, the note's block has the keyboard, and what is typed goes after its words. With the keyboard
still up it taps the heading, whose title takes the keyboard the same way, and the note again, which takes it back; no
sheet opens. `testATapOnTheColophonOrAListOpensApparatusAtItsSwitch` taps the colophon: the ⚙ sheet opens on *Apparatus*
with *Include colophon* in view and still on, Back leads to *Collection settings*, and the page still prints its
colophon. Then it taps the Chronology, whose switch is in view and still on. **A test taps the words that stand lowest
on the page, by their frame** (`tapLowest(_:on:)`), once the page has been drawn again with what was typed: the contents
list prints a heading's words and a list's title too, above them, and the elements' order is not the page's. It drags the
page to them first where they're out of view. **A fast drag goes on as a fling,** and its
length hardly matters: with the keyboard up, 214 points moved the page by 426 to 491 and 98 moved it by 438. In one of L198's
three runs that left the heading above the page, where the test only ever dragged up. Since L192 each drag is slow, 200 points a
second, and as long as what the words lack to the page's middle, up or down. *Apparatus*
has no Done, so `tearDown` goes Back before it closes the sheet; without that it waited 30 s and left *Show Parts* on.
The code before L191 marked none of the four, so there each tap was the page's own, which was read from the code and not
run. **On L191's first build** (`7c4ca4a0`, not on the branch; 00:38 to 00:43 UTC on 2026-12-29) 7 of 9 passed: the
heading's had tapped the contents list's line, and the colophon's found a fault, the sheet open on its own first screen
the first time. **On L191's code** (`e8c7bd00`, over the rows before it; 03:10 to 03:13 UTC), 9 passed in 187 s: beside
the page (20 s), the note and the heading (36 s), pointing in landscape (25 s) and in portrait (15 s), the title (18 s),
the colophon and the Chronology (23 s), and the sheet at AX3 (19 s), at AX5 (19 s) and in portrait (13 s). The two run
on an iPad Air 11-inch (M4) under `OS=26.5` too, whose landscape window, 1,180 points wide, has the room: 2 passed (29
and 23 s; 03:46 to 03:50 UTC).
**L193's tenth test** (`testATapOnANumberOpensTheSettingsAtItsSwitch`) turns on *Number the documents* in the ⚙ sheet, which its
first screen doesn't show, so it's dragged into view. Then, with *Show Parts* on, it taps the number over the document in the
preview: the sheet opens again with that switch in view and still on, and not the document's settings. **WebKit names an element
by its letters as drawn,** and the page draws a number in capitals, so the test asks for *Item 1* in either case; its first run
(`e6d1531c6`) asked for the letters as written and found none, with *ITEM 1* on the page. **On L193's code** (`44ed6c5fb`; 14:02 to
14:08 UTC on 2026-12-31), 10 passed in 204 s: beside the page (16 s), the note and the heading (30 s), the number (25 s),
pointing in landscape (24 s) and in portrait (17 s), the title (18 s), the colophon and the Chronology (22 s), and the sheet at
AX3 (19 s), at AX5 (19 s) and in portrait (13 s). The code before L193 has no such switch.

**`CollectionOpeningCardTests` (L59, in `CollectionEditorTitleTests.swift`) runs on an iPhone and an iPad, and nothing
skips.** The opening drawn in a document's settings (the design's §8.1, item 13; the second review's A11Y-8). At the
default size a document's settings draw its opening as it prints, under *Title override* (the seeded collection's
document opens on its citation, the volume's heading under it, and no *As published:*), and a title typed in the field
leads at once, before *As published:* and the volume's heading. At AX3 and AX5 it reveals the field, by drags inside the
settings' own list, then requires the opening under it, closed under its name and found by it (an identifier on the group is handed
down to the lines it opens on, over theirs), its lines not drawn until it is opened, and opens it on the lines. **iPhone 17 under `OS=27.0` and iPad Pro 13-inch (M5)
under `OS=27.2`, in portrait**: the iPhone's settings are a screen pushed in the editor's stack, the iPad's a sheet.
Allow 900 s a test. **On the code before L59** its opening test fails at its first check, "A document's settings draw no
opening", on the iPhone 17 (L59's gap run, 15:37 UTC) and on the iPad Pro (the harness `2645e879`, 16:34 to 16:51 UTC).
**At AX3 and AX5 1.0's own rows already put the field below the first screen:** on the iPhone 17 at AX3 the heading's row
ended at y 277, *Open Document* at 403, *Document* at 533 and *Volume*, its title wrapping, at 951, in a window 874 high.
**What the row measured before it built the opening's accessibility rule** (stage A, the opening at the head of the
settings, the second form's place): on the iPhone 17, 370 points wide, 919 high at AX3 and 1,360 at AX5, taller than the
window; in the iPad's sheet, 548 wide, 548 and 941.5. **On L59's code** (`df07dd7a`), 3 passed on each: on the iPad
Pro the default size (97 s), AX3 (102 s) and AX5 (114 s), the disclosure 78 and 93.5 points high under the field and
the opening 506.5 and 887 high once opened; on the iPhone 17 (100, 109 and 125 s), the disclosure 126 and 155.3 high
and the opening 877.7 and 1,379. **Its first form failed at AX3 and AX5 on both devices, the opening drawn:** it found
the opened lines by their identifier, and an identifier on the disclosure, which SwiftUI hands down to the lines it
opens on over their own, hid it (the recording shows them). It finds the disclosure by its name now.

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -only-testing FRUSExplorerUITests/CollectionSettingsColumnTests \
  -only-testing FRUSExplorerUITests/CollectionOpeningCardTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 900 -maximum-test-execution-time-allowance 900

xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/CollectionOpeningCardTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 900 -maximum-test-execution-time-allowance 900
```

**`CollectionListExportTests` (L35, in `CollectionEditorTitleTests.swift`) runs on an iPhone and an iPad, and neither
test skips.** It seeds `UITestProjectSeeder`'s collection, one document (`FRUS_UI_TEST_SEED_PROJECT=1`).
`testTheRowsMenuExportOpensTheSheet` touches and holds the row, chooses **Export…** and requires the export sheet, whose
sentence counts the collection's one document. `testARowOpensAnywhereAlongItsWidth` taps the row's line at 85% of the
window's width, past its text, and requires the collection's editor (its Collection settings row on the iPhone, its
Collection button on the iPad). **On the code before L35** both fail, on both devices: the row's menu held Rename,
Duplicate, Word Cloud and Delete; and the tap opened nothing, at x 341 past text ending at 258 on the iPhone 17 and at x
877 past 267 on the iPad Pro 13-inch (M5) (R4 had seen it on the iPad). **Measured on L35's code, iOS 27.0:** 2 of 2 on the
iPhone 17 (40 and 32 s) and on the iPad Pro 13-inch (M5) (45 and 55 s).

**`CollectionExportSheetFitTests` (L35, J9, in `CollectionEditorTitleTests.swift`) is iPhone-only and wants two widths**:
an iPhone 17 (402 pt) and an iPhone SE (3rd generation) (375 pt). It self-skips at iPad width, where the sheet is a form
sheet. Each of its three tests (the default size, AX3 and AX5) launches with `FRUS_UI_TEST_SEED_PROJECT=export`, which
adds *UI Test Export Collection*: six documents of the fixture volume, two in full, two as summaries and two as
citations, headnotes on with four stored, one summary not stored, a note and a highlight that print, and the word cloud
on. It names Apple Intelligence off (`FRUS_UI_TEST_APPLE_INTELLIGENCE=notEnabled`, read in DEBUG by
`AppleIntelligenceAvailability.forExport`), so the sheet also says what this device lacks. The test opens the sheet from
the row's menu, waits for the sentence to be counted, and reads every frame from one snapshot: at every size the
sentence whole between the navigation bar and the bar at the sheet's foot (`collection.export.bar`), and the line of
what the device lacks under it, whole above the bar at the default size and begun at least a line (40 pt) above it at
AX3 and AX5; at the default size the chosen card, PDF, above the bar; at AX3 and AX5 the format's menu inside the bar,
which the sheet draws only at an accessibility size, so the size took effect; and Export inside the bar and the window,
and hittable. Every run prints a `[L35 fit]` line and keeps a screenshot. **The sentence and the line under it are
drawn no larger than AX1** (decision 221), which is what keeps the sentence whole above the bar at AX5.
**On the code before L35** each test fails at its first step, the row's menu having no Export…; 1.0's sheet itself,
opened through the editor's Export… by a probe not kept, fit at the default size on the iPhone 17 (Export at y 709–773
of 874), had Export below the screen at AX3 (the six cards to y 860), and on the iPhone SE had Export below the screen at
the default size already (the Zotero row at y 521–542 of 667). **As L35 was built first, at the reader's size** (iOS 27.0,
3 of 3 on the iPhone 17 (`80CF0F18`) and on the iPhone SE (3rd generation) (`0D979960`) under the suite's rule then,
which required the sentence begun, not whole, at AX3 and AX5): at the default size the sentence ended at y 279 and the
line of what the device lacks at 412 on the iPhone 17, above the PDF card (459–517) and the bar (765); on the SE at 237
and 371, above the card (418–476) and the bar (592). At AX3 the bar, with the format's menu and Export, started at 694 on
the iPhone 17 and 522 on the SE, and the sentence ran to 564 and 568, under the SE's bar; at AX5 it ran to 858 and 876,
under both, and on the SE the form had not built the line's row. **Measured with the cap, iOS 27.0:** 3 of 3 on the iPhone 17 and on the iPhone SE, 63 to 112 s a test. The default size
measures as above. AX3 and AX5 measure the same, both drawn at AX1: the sentence ends at y 356 on the iPhone 17 and 346
on the SE, above their bars (694 and 522), and the line of what the device lacks ends at 609 on the iPhone 17 and on the
SE runs from 346 to 600, under the bar from 522.
**The line is one element** (`.accessibilityElement(children: .combine)`): without it the identifier named the
Label's icon alone, a 23-point square.

**`CollectionExportMenuTests` (row L169, 2026-12-22, in `CollectionEditorTitleTests.swift`) runs on an iPhone and an
iPad.** It opens the same collection's export sheet from its row's menu and reads the line under each name in the
sheet's two menus, an item's label and value together: *Paper size*'s dimensions at the default text size, and at AX1,
the smallest size at which the sheet draws *Format*, what each format is for (the sixth stands at the foot of an
iPhone's open menu there, partly out of view, and is read where it is). Each option is a button inside its picker, for
the line's sake, so the test chooses one as well: the checkmark moves; the closed control says the chosen name alone;
the line under *Paper size* follows; a sheet closed and opened again keeps the paper, which is this device's; and Export
makes the chosen format. The paper test starts and ends on *Not chosen*, which forgets the paper. **Under iOS 26.5 an
item's label is its name alone,** though the menu draws the line, so the words are read from iOS 27 on. Under every iOS
each paper's item must be taller than *Not chosen*, which has no line; *Format* has no such item, so under iOS 26 its
test holds the checkmark and the choice alone. **On the code before the row's mend both tests failed at their first
line,** on an iPhone 17 under iOS 27.0 (`F1AF3EDE…`) and on an iPad Pro 13-inch (M5) under 27.2 (`EF6290B5…`) ("Letter
does not say its dimensions" and "PDF does not say its line"): each option was a stack of two texts, of which a menu
draws the first. **With the mend,** both passed on an iPhone 17 under 27.0 and 26.5 and on the iPad, a paper's item at
60 points on an iPhone and 54 on the iPad, where *Not chosen* takes 42 and 38. The Mac draws the paper's menu too and no
test opens it there: `MenuSecondLineAuditTests` (unit) holds its form, and the row read it in the check copy.

**`MenuRowTouchTests` (L192, #2398, in `CollectionEditorTitleTests.swift`) runs on an iPhone and an iPad.** Three rows of the
app's lists are a menu each: *Sort by Date*, under *Actions* at the foot of a collection's outline; *Suggested for…*, the
first of the shortcuts in step 2 of Collection settings; and *Add Volumes By…*, under the name in a volume scope's editor.
The suite taps six points of each: its words, beside them, the row's end, and close to its left, top and bottom edges. Each
has to open the menu, one of whose choices is looked for. A tap just left of the row closes it, clear of the menu, which
opens upward over the bar from *Add Volumes By…*'s margins, and inside the sheet that holds the row on an iPad, which a tap
at the window's edge closes. The points are taken from the
row's cell and not from the menu's own frame, since the margins that the list keeps round a row are outside it. The first
two are read in the collection of highlights that `UITestProjectSeeder` writes (`FRUS_UI_TEST_SEED_PROJECT=highlights`).
**An iPad in Full Screen Apps has *Sort* in its bar and no *Sort by Date* row,** so that test skips there. **On the code
before L192** a `Menu` in a row answered on its icon and its words alone, and each test fails at its second point. **With
the mend,** under iOS 27.0, all three passed on an iPhone 17 in 101 s, and two on an iPad Pro 13-inch (M5) in 66 s with the
third skipped. An iPhone Air and an iPad Air 11-inch (M4) gave the same under 26.5.

**`CollectionHighlightChoiceTests` (L192, in `CollectionEditorTitleTests.swift`) runs on an iPhone and an iPad.** It opens
*Add Highlighted Passages…* over the same collection: six documents, and eight passages of the volumes' own words, three
yellow, two green and two blue that the collection lacks, and one yellow that it has. It taps each row near its right
end, since the whole row answers. A color chooses its passages, and says so as a switch does; with one of them let go by
hand it says something else than on or off, and a tap on it chooses them all again. *Choose All* takes seven, and *Choose
None* lets them go. The passage that the collection has says *In collection*, is left out by both, and goes in where it's
tapped. After **Insert**, green has nothing left to choose and isn't offered. Every step is read from the button's own
words. It needs no volume and no index: without them a passage's document goes by its id. **On the code before L192** the
sheet has no color, so the test fails at its first assertion. **With the row,** it passed on an iPhone 17 in 38 s and on an
iPad Pro 13-inch (M5) in 44 s under iOS 27.0, and on both of the Airs above under 26.5.

**`CollectionListRowActionsTests` (L35, #2006, in `CollectionEditorTitleTests.swift`) runs on an iPhone and an iPad under
iOS 27, alone, on a simulator shut down before it,** as `SearchResultVoiceOverTests`' cases (its entry above): under
Xcode 27.2 VoiceOver stays on once its speech has been read. It seeds the unattached collection and the smart one
(`FRUS_UI_TEST_SEED_SAVED_SEARCH=linked`), does every tap first, then turns VoiceOver on, moves to each row and flicks up
through its actions until VoiceOver's own *Activate Default*. It requires, Delete set aside, Export…, Rename, Duplicate,
Word Cloud and, since L195, Save as Working Corpus… in that order, and Create Static Snapshot after them on the smart one;
and Delete once (since L110, #2085;
L35's version required it among them), which is the row's swipe and which VoiceOver offers of itself. The service cannot
make VoiceOver do an action, so
`CollectionListRowActionWiringTests` (unit) holds each action to the menu's own builder. **On the code before L35** it
fails at the first row: VoiceOver read its actions as Delete, Delete, and nothing of the menu. **Measured on L35's code,
iOS 27.0:** 1 of 1 on the iPhone 17 (140 s) and on the iPad Pro 13-inch (M5) (150 s), each alone on a simulator shut down
before it. VoiceOver read Delete, Delete, Export…, Rename, Duplicate and Word Cloud, and on the smart row Create Static
Snapshot after them: the two Deletes are the swipe's, as on 1.0.

**Since L110 it fails on the code before L110, at its count of Delete.** At the row's harness commit, with the swipe as
it was, VoiceOver read Delete, Delete on each row (216 s, the iPhone 17): one is the system's action for the swipe, and
the other the swipe button's own element, which L110 hides from VoiceOver. With the button hidden alone (`32b08520`) the
iPhone failed one run of two, its first row reading Delete twice and its second once, the list drawn before the test
turned VoiceOver on; the iPad passed its one. So the list is drawn anew as VoiceOver turns on (`93bc46db`). **Measured
at `c22be7aa`, iOS 27.0:** 4 of 4 on the iPhone 17 (167 to 178 s) and 2 of 2 on the iPad Pro 13-inch (M5) (190 and
207 s), each alone on a simulator shut down before it, every row reading Delete once, first, then the menu's items.

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/CollectionListExportTests \
  -only-testing FRUSExplorerUITests/CollectionExportSheetFitTests \
  -only-testing FRUSExplorerUITests/CollectionExportMenuTests \
  -only-testing FRUSExplorerUITests/MenuRowTouchTests \
  -only-testing FRUSExplorerUITests/CollectionHighlightChoiceTests \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 600

xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,id=0D979960-6C3D-45F3-8422-2EB0727F6C9D" \
  -only-testing FRUSExplorerUITests/CollectionExportSheetFitTests \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 600

# Shut the iPhone 17 down first (Simulator, or `xcrun simctl shutdown <its UDID>`), then run this alone:
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/CollectionListRowActionsTests \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 600
```

**`CollectionListSwipeDeleteTests` (R6a, F10, in `CollectionEditorTitleTests.swift`) runs on an iPhone and an iPad, under
iOS 27.2 and 27.0, and nothing skips.** It launches with animations on, as a reader has them, swipes the seeded collection
(`FRUS_UI_TEST_SEED_PROJECT=1`'s unattached one) and taps the Delete the swipe reveals; requires **Delete “UI Test
Unattached Collection”?** and, two seconds later, the question still up with the collection still listed; closes the
question unanswered (an action sheet's Cancel, or a tap beside a popover) and requires the collection listed; then
deletes it through a second swipe's question. **What it guards:** in R6's pass, on the owner's iPhone under iOS 27.2, the
swipe's question closed as it opened and the collection stayed (X7). The swipe button carried `role: .destructive`, which
animates its row out as if deleted and takes the dialog the row carries with it, the trap L19 measured for a collection's
entries (`CollectionRowDeleteTests`, above); `CollectionListManagementTests`' swipe test passed on that code, since it
launches with animations off and answers the moment the dialog shows. **Under iOS 27.2 and 27.0 alike the question is
a popover pointing at the row, on the iPhone as on the iPad.** **On the code before R6a** (iPhone 17, iOS 27.2) it fails at its first
check, *The swipe's Delete did not ask* (101 s). **Measured on R6a's code:** iPhone 17, iOS 27.2, 1 of 1 (75 s); iPad Pro
13-inch (M5), iOS 27.2, 1 of 1 (66 s); iPhone 17, iOS 27.0, 1 of 1 (66 s); iPad Pro 13-inch (M5), iOS 27.0, 1 of 1 (61 s). `CollectionListManagementTests`' 4 passed beside it on each. Give it 600 s,
as for the suites it shares a file with.

**`VolumeScopeSwipeDeleteTests` (R6a, F10's sweep, in `CustomScopeSaveTests.swift`) runs on an iPhone and an iPad under iOS
27.2, and passes on the code before R6a too: it is the measurement behind a decision, not a guard of a fix.** F10's sweep
looked for a destructive swipe button whose row carries the question it raises. Volume Scopes, the Archives Visits list
and the priority tiers keep `role: .destructive` but hang their question on the list. With `FRUS_UI_TEST_SEED_SCOPE=1`,
the suite opens Settings ▸ Volume Scopes, swipes *UI Test Scope* and taps Delete, and reads four things before asserting
any: the question raised, still up two seconds later, the scope listed meanwhile, and the scope listed once the question
is closed unanswered. **Measured on the code as it was** (the scope screen is unchanged by R6a): all four held on the
iPhone 17 (164 s) and on the iPad Pro 13-inch (M5) (151 s), each under iOS 27.2; the iPad's question is a popover pointing
at the list. It fails if the question moves onto the row while the swipe keeps its role. **Since L174** the question hangs on the row, where its arrow points, and the swipe has no role: red by tint, as `CollectionListSwipeDeleteTests`' is. It passes on that code (iPhone 17, iOS 27.0, and iPad Pro 13-inch (M5), iOS 27.2), and `SettingsDeleteQuestionTests` checks where the question points. The Settings root is a lazy
list, so the suite scrolls to the Volume Scopes row rather than waiting for it.

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.2" \
  -only-testing FRUSExplorerUITests/CollectionListSwipeDeleteTests \
  -only-testing FRUSExplorerUITests/VolumeScopeSwipeDeleteTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600

xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -only-testing FRUSExplorerUITests/CollectionListSwipeDeleteTests \
  -only-testing FRUSExplorerUITests/VolumeScopeSwipeDeleteTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`SettingsDeleteQuestionTests`, `SettingsRowTouchTests` and `SettingsRowActionsVoiceOverTests` (L174, in `SettingsDeleteQuestionTests.swift`) run on an iPhone 17 under iOS 27.0 and an iPad Pro 13-inch (M5) under iOS 27.2.** The first asks what Settings asks before it deletes, on both, since the two draw the question from the same code and each places it for itself:
- **The five lists, and volume scopes** (six tests): each swipes a seeded row and requires the question by its name and by what it says, the row still listed two seconds later (R6a's trap: a button with the destructive role takes the row away with its question), the row still listed once the question is closed unanswered, and the row gone only after the question's own Delete. A working corpus's and a saved search's row menu ask the same question. Until L174 the five swipes deleted at once.
- **Where a question points** (two tests, and each swipe but the working corpus's, whose question is an alert): the popover's facing edge must be within 24 points of its row's, `VolumeRemovalTests`' rule. Eleven of Settings' questions hung on the whole page until L174, so their arrows pointed at its middle.
- **Fix iCloud Sync** (one test): the question, the message that says to quit, and a row that waits until it's canceled. A UI test's request is never stored (`AppState.requestFixICloudSync`), so nothing is cleared at the simulator's next launch.

It launches with animations on, as a reader has them. **On `v2`'s build before L174** (`8283167c`, with this file and the seed of a prompt added), 2026-12-22: **all nine fail on the iPhone 17 under 27.0, and eight on the iPad Pro under 27.2.** A tag, a project, a prompt, a corpus and a saved search are gone after one swipe, with nothing asked. A tag's page asks "Delete Tag?", which doesn't name it. The scope's question stands 351 points from its row on the iPhone; on the iPad that row is the first in its list, where the old arrow happened to point, so the scope's test is a control there. Fix iCloud Sync's question covers its own row on the iPhone and points 803 points away on the iPad. And once it's confirmed the welcome stands over Settings, with nothing that says to quit. **On L174's head:** all nine pass on each. The iPhone ran them in one run of 399 s, each test in 35 to 70 s. On the iPad eight passed in 28 to 51 s, and the ninth failed on a rule of the suite's own: Erase Everything's button there is one element as wide as its row, and the arrow points at the end of its words. The suite measures a button's words since then, and the ninth passed in 42 s.

The second touches **Cancel** and **Save** in *Connections ▸ NARA Catalog*, which share a row (the owner's answer 855). It types a made-up key and cancels where there was none, saves one, then types another over it and cancels. After each Cancel the screen must say what it said before, with no *Saved*. It skips where the simulator holds a key already, since it couldn't put that one back, and it takes out what it stored. **On the code before L174** it fails at the first Cancel, which stores the key: a list's button with no style of its own answers for its whole row, so one touch pressed both. It passes on L174's head on both, in 57 s on the iPhone and 46 s on the iPad. `RowTouchTests`, in the unit target, holds the rule for any row that uses `buttonsAnswerAlone()`.

The third listens to a tag's row as VoiceOver reads it, and requires *Delete* once among its actions: the swipe's button is hidden from VoiceOver, which offers the swipe itself. It passes on both, in 55 s on the iPhone and 51 s on the iPad. How it listens, and why it runs alone on a simulator shut down before it: `CollectionListRowActionsTests`' entry.

```bash
# one build, then each device, booted first; the listener alone on a fresh boot
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/SettingsDeleteQuestionTests \
  -only-testing FRUSExplorerUITests/SettingsRowTouchTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 900 -maximum-test-execution-time-allowance 900

Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -only-testing FRUSExplorerUITests/SettingsDeleteQuestionTests \
  -only-testing FRUSExplorerUITests/SettingsRowTouchTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 900 -maximum-test-execution-time-allowance 900
```

**`BrowseWithinScopeTests` (#1364) must run on an iPhone AND an iPad, and neither is a control.**
Its first two tests failed on the unfixed code on each idiom (measured on `v2` with the suite's
seams, as first written), and the first and third, `testAnotherScopeOffersBrowseWithinWhileNarrowed`,
fail on each when the menu's action only writes the scope's id, which is #1364's own defect
(measured after review round 1 extended the suite). The iPhone reaches My Scopes through
the navigation stack and the iPad through the two-pane's detail pane, so a fix can land on one and
miss the other. `testBrowseWithinLandsUnderTheBanner` also checks the list pane's Subseries tile,
and `testRootTileNamesTheScopeWhenLaunchedNarrowed` checks it again after Stop Browsing Within, but
only in the two-pane; on a stack layout (an iPhone, or an iPad below Browse's 820 pt gate) each
leaves out that one check without skipping, and prints `[#1364] layout: …` so the log says which it
measured. An iPad Pro 11-inch (M5) is two-pane even in portrait. The suite seeds TWO scopes with
`FRUS_UI_TEST_SEED_SCOPE=1` — one to narrow to and one that must read as not narrowed — and
`UITestLaunch` now pins `-frus.browseScopeFilterId ""` for every suite launched through it (all but
`UIObstructionTests`' onboarding launch): a test here that fails or is stopped between choosing the
filter and clearing it leaves the id in the persistent domain, and a later suite would otherwise
launch narrowed to a scope its in-memory store does not hold — the `.unavailable` state, whose
subseries list is empty. Expect **3 tests, 3 passed, on each**, measured on the iOS 26.4 runtime
the destinations below pin. **On iOS 27.0 (measured 2026-10-09, with #1565): 3 passed on iPhone 17
and on iPad Pro 11-inch (M5).** Before #1565 `testBrowseWithinLandsUnderTheBanner` failed on
iPhone 17 under iOS 27.0: the swipes stopped with My Scopes still under the Local Only banner,
where `isHittable` is true, and the tap landed on the banner. The helper now swipes until the row
is above the banner, which the app's fix made possible. Seen once that day, and not looked into:
the first test of a run on a simulator this build had not been installed on before met the
onboarding screen in spite of the launch pin and failed on a missing Browse tab; the same test
passed on the next run. The commands:

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 11-inch (M5),OS=26.4" \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300 \
  -only-testing FRUSExplorerUITests/BrowseWithinScopeTests

xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17 Pro,OS=26.4" \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300 \
  -only-testing FRUSExplorerUITests/BrowseWithinScopeTests
```

**`TabShellBannerClearanceTests` (#1565) runs on an iPhone and an iPad, and turns the iPad to
landscape, because in portrait two of an iPad's lists are too short to reach the banner.** Every
UI-test launch runs without CloudKit, so the Local Only banner is always up. Three scenarios drag a
list to its end (the Browse root, Browse ▸ Archives, the Settings root) and require its lowest text
or control to end at or above the banner's top edge; each SKIPS, saying so, when nothing in the list
ran below that edge before it was scrolled. `testPushedScreenBottomBarSitsAboveTheBanner` requires
the Download button on Settings ▸ Volumes & Storage ▸ Download from GitHub to sit above the banner.
`testEveryTabDrawsTheBannerAboveTheTabBar` visits all five tabs and taps the banner's Details.
`testBannerKeepsItsPlaceWhenTheTabsBecomeASidebar` is iPad-only: it switches the tabs to their other
arrangement, checks the banner and the Settings list again, and `tearDown` switches them back, since
the arrangement persists per install. `setUp` turns an iPad to landscape and an iPhone to portrait,
and `tearDown` returns either to portrait. Measured on 2026-10-09:

- **iPhone 17, iOS 27.0: 6 tests, 5 passed, 1 skipped** (the sidebar scenario, which is iPad-only).
  Banner top at y 721.7; the three lists rest with their last text ending at y 684.7 to 686.0, and
  Download sits at y 671.3–705.7. On iOS 26.5 the same five passed with the same figures, before
  the sidebar scenario was written.
- **On the old drawing (the banner as a bottom `safeAreaInset` outside the stack), iPhone 17,
  iOS 26.5: the three list scenarios and the Download scenario FAIL** (last text at y 732–755,
  Download at y 740.7–775.0) and the five-tab scenario passes. That one guards the new drawing
  alone: it fails when the banner hangs with no room set aside for it, and a list scenario fails
  when the room is set aside and the banner is not hung in it.
- **iPad Pro 11-inch (M5), iOS 27.0, landscape: 6 tests, 6 passed, 0 skipped.** Banner top at
  y 760.5; lists end at y 723.5 to 725.0; Download at y 710.0–744.5. **On the old drawing there,
  five FAIL** (lists at y 762.5 to 778.2, Download at y 763.5–798.0) and the five-tab scenario
  passes. That simulator had its tabs as a sidebar, so the sidebar scenario measured the bar.
- **The same iPad in portrait, before the suite pinned landscape: 5 tests, 3 passed, 2 skipped.**
  The Browse root and Browse ▸ Archives fit above the banner (top at y 1136.5).
- **iPad Pro 13-inch (M5), iOS 27.2, landscape (row L200, 2027-01-01, `d1f988083`): 7 tests, 5 passed, 2 skipped** (149 s). The
  same two lists are too short there on its side as well: the Browse root ends at y 763.5 and Archives at 862, and the banner
  begins at 953.5. So an iPad's run of the suite is the 11-inch's.
- **iPad Pro 11-inch (M5), iOS 27.2, landscape (the same day and commit): 7 tests, 7 passed** (216 s).

**Since L110, 7 tests: `testAnnotationLayerPageRestsAboveTheBanner` reads a page in the iPad's two-pane detail
column**, Browse ▸ Editors' Annotations ▸ People tagged, whose last row, *Volumes without it*
(`annotations.drill.without`), L103 saw under the banner's top edge on an iPad Pro 13-inch (M5) under iOS 27.2 (the
2026-11-25 plan's §5, *Found by L103*); on an iPhone the page is pushed onto Browse's stack, the control. It drags the
page to its end as the scenarios above do and requires each list's lowest text or control above the banner's top
edge, and the row's own frame, its foot included, read before the drags and after them; on an iPad it reads the page
with the tabs as a sidebar and as a tab bar before it judges, and `tearDown` puts the representation back. It skips
only when neither the text nor the row ran under the banner before the drags, either way. The row's frame is the
guard: its text ends 15.7 points above its foot, and a first version that read the text alone skipped on the 13-inch
(212 s), where the text, 929.2 to 949.8, was above the banner's top at 958.5 and the foot, at 965.5, under it.
**Measured by L110 at `32b08520`:** on the iPad Pro 13-inch (M5) under 27.2, 1 of 1 (550 s; the test 489 s): the row
from 913.5 to 965.5 before the drags, as L103 read it, and from 886.5 to 938.5 after them, its foot 20 points above
the banner, with the tabs either way; under 27.0 the same figures (578 s; the test 510 s). On the iPhone 17 under
27.0, the suite's 7, 6 passed and the sidebar scenario skipped (382 s; the test 127 s), the row off the screen before
the drags and from 649.7 to 701.7 after them, against the banner's 721.7. At the row's harness commit, which read the
text alone, the iPad Pro 11-inch (M5) under 27.0 passed the scenario with the suite's other six (7 of 7, 1,054 s; the
test 399 s), its last text resting at 704.2 to 724.8 with the tabs either way against the banner's 760.5. So the
reserve reaches the detail column, and the row runs under the banner only before the page is scrolled, as any list
longer than its room does: L103's finding is not a defect (decision 552). Give the scenario 600 s on an iPad, and run
it alone on an iPad booted for it: a run of the whole suite on the 11-inch under 27.0 read nothing at `32b08520`,
`backboardd` aborting in Metal (#1620's frames) 22 seconds into the scenario and again in the next test, after which
the runner timed out waiting for accessibility to load (205 s). Alone, on the same 11-inch booted for it, the scenario
passed at `c22be7aa` (436 s; the test 386 s): the row off the screen before the drags and from 688.5 to 740.5 after
them, 20 points above the banner's 760.5, with the tabs either way.

On the iPad each scenario takes one to two and a half minutes, and L110's People tagged scenario six
to eight: about seventeen minutes for the suite (1,054 s on the 11-inch). The
list reading leaves out images and anything wider than its list: while a list has rows under the
tab bar, iOS keeps an image named `AdditionalDimmingOverlay` inside it (measured on 26.5), which
reaches below the screen and once ended a scenario halfway down the Settings list. With the tabs as
a sidebar the reading also includes the sidebar's own list, whose last row is far above the banner.
The same rule lives in the unit target as `TabShellBannerReserveTests` (8 tests since L136, any iPhone
or iPad simulator), which hosts the modifier in a window and reads the host's inset, the banner's
frame and a `List`'s bottom inset inside a `NavigationStack`. L27 (F1) added the room the reserve
measures once a change settles (`TabShellBannerRoom`): a settled room equal to the banner; a
controller above the host that sets aside 30 pt after it has settled, read as a 30-pt band and then
as balanced again; and the judgment over F1's own numbers. The controller-above test failed under
each of three mutations, one at a time: the room read from the host's own inset, no measurement on
layout, and the band ignored. The judgment test also failed under the last of the three.
L136 (#2243, the owner's answer 600) added the room with no banner up. The tab shell passes its
keyboard state to the reserve, and while the keyboard is down that room should be nothing, so any
room left is a band, which the app logs as an error a sysdiagnose keeps. While the keyboard is up,
the room is the keyboard's, and isn't judged. The new test leaves 30 pt below the host's content
with no banner, reads it as a band, then as none with the keyboard up, then balanced once it is
given back. Two mutations, run on the iPhone 17 under 27.0 on 2026-12-17, failed it. With the room
judged only while a banner is up, as L27 had it, it failed at four of its expectations, and the
judgment test at three. With the keyboard's state left out of an update, it failed at two: the room
under the keyboard was still read as a band.
The app writes what it measures to the log, category `TabShellBanner`: stream it during a run of this
suite (`xcrun simctl spawn <udid> log stream --level debug --predicate 'category == "TabShellBanner"'`)
to see each tab's first measurement and any room that does not match.

The sync banner's lines have a unit suite of their own since L136 (#2259):
`SyncStatusBannerLineFitTests`, in `SyncStatusBannerTests.swift`, one test, on any iOS simulator. It
draws the banner for each state it shows at 375 points, an iPhone SE's width, once as the app draws
it and once with its detail's line limit lifted (`SyncStatusBanner.detailLineLimit`). A banner
taller without the limit has a line the app cuts off. Before L136 it failed on one state alone, the
account status the app couldn't determine: 85.3 points tall unlimited against 69.3 as drawn (iPhone
17, `OS=27.0`, 2026-12-17).

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300 \
  -only-testing FRUSExplorerUITests/TabShellBannerClearanceTests

xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 11-inch (M5),OS=27.0" \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 600 \
  -only-testing FRUSExplorerUITests/TabShellBannerClearanceTests

xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 600 \
  -only-testing FRUSExplorerUITests/TabShellBannerClearanceTests/testAnnotationLayerPageRestsAboveTheBanner
```

**A device NAME does not name an OS, and a simulator carries state between runs.** This machine
has one "iPad mini (A17 Pro)" per installed runtime (iOS 26.3, 26.4, 26.5 and 27.0), so a
`name=` destination picks one for you. To compare runs, pin a UDID and write down its runtime
(`xcrun simctl list devices`). On 2026-09-18, four iPad mini failures were first read as an iOS
27 change, but the "pinned" mini was on 26.3. The real variable was per-install state: a UI test
had left `activeProjectId` in UserDefaults. `UITestLaunch` now pins it, the same way it pins the
tab. The sidebar representation also persists per install and has no pin; a helper that assumes
the floating bar will fail on a device that has shown the sidebar. When a failure follows one
simulator and not another, diff the app's preferences plist before suspecting the OS — **but a
plist diff will not show the representation.** Measured on 2026-09-24 (#1362, iPad Pro 13-inch,
iOS 26.3): the scene's saved state, `Library/Saved Application State/bottsywattsy.FRUS-Explorer.savedState`
in the app's data container, decides it when one exists. That state was written when the app went
to the BACKGROUND with the sidebar showing: after a probe toggled it and pressed Home, both launches
of the next run opened in the sidebar, and moving the folder away brought the floating bar back.
`com.apple.UIKit.UITabSidebar`'s `preferredVisibility` stayed at the same value across two toggles,
so toggling does not write it. Whether that key decides a launch with NO saved state was not
measured: the one run launched after writing it (2) still had a saved state on disk, so its floating
bar says only that the saved state wins. To make the sidebar the launch representation, toggle it,
press Home, and relaunch. To go back to the floating bar, move that `.savedState` folder out of the
container while the app is not running — measured on a simulator whose `preferredVisibility` read 1.

**Run an iPad Pro under iOS 27.2, and an iPhone under 27.0 (#2253, L142).** Since #1620 was closed (2026-11-02), the
iOS 27.0 simulator's `backboardd` has aborted in Metal on the iPad Pros, with #1620's frames
(`-[MTLTextureDescriptorInternal validateWithDevice:]` under `CA::OGL::FlattenNode::retain_surface`), and taken the run
with it (*Test crashed with signal kill*). Each entry says where: at a launch (R6a's first, and L83's twice, on the
13-inch); as a second test launched the app (L57); as a window opened or closed (L79's map, and L56's save, five runs of
five); and 22 seconds into a scenario on the 11-inch (L110). In R11 (2026-12-10 to 12) it killed a warm-up on the 27.0
13-inch (`9AB3A0C9`) and 8 of `AuxWindowCloseTests`' 11 cases there, and the 13-inch's suites were moved to 27.2,
where none aborted. None of these came under 27.2. The iPad mini (A17 Pro) ran clean under 27.0 in L27's
runs and R11's, and keeps it. It has aborted five times since, with the same frames, each with two of the app's windows up,
as a walk of L162's dragged one by its bar or its corner, or closed the second by its close button. Narrowing the only
window by its corner has not done it. This Mac has no iPad mini (A17 Pro) under 27.2. So the index names 27.0
for an iPad Pro only where the row says why, and a row that names no runtime runs an iPhone and the iPad mini (A17 Pro)
under 27.0, and any other iPad under 27.2. Of the rows L142 moved, R11 read most on its 27.2 iPad and found what L142 fixed; it read
`FilterVolumeListTests`, `BrowseRootSelectionTests` and `ResearchSidebarSelectionTests` on 27.0 only, after their 27.2
runs met an 899-pt window and a library with other volumes, and the 11-inch's rows on 27.0 only.

**A row assumes a device in a fresh simulator's state, booted first (#2252, L142):** no windows and no volumes left
by earlier runs, and an iPad in Full Screen Apps, so that the app's window is the screen's size, unless the row names
Windowed Apps or another state. What R11's long runs met where that did not hold:
- **The window's width.** A fresh iPadOS 27 simulator is in Windowed Apps (Settings ▸ Multitasking & Gestures). There
  the 27.0 iPad Pro 13-inch gave the app a window the screen's size, and the long-used 27.2 one a window 899 points
  wide: with the sidebar's 280, Browse had 619 points of content, under its 820-point two-pane gate. That is not a
  fresh simulator's width. A 27.2 iPad Pro 13-inch made for L142 opened Cross-Reference Analytics' window at the screen's
  width, 1,032 points, new and after each erase (4 of 4); once a case had narrowed it to 899 by its corner grip, it
  opened at 899 in the next runs, with the app uninstalled before each (2 of 2). The main window, which no L142 case
  narrowed, filled the screen there in landscape, 1,376 points; narrowed by one drag of its grip in landscape, it was
  left 448 points wide and centred, widened from there to the screen's right edge it filled the screen, and it filled
  the screen again at each next launch (3 of 3, L142's scratch cases).
  So one window kept a narrowed width and the other did not, and how R11's iPad came to an 899-point main window is
  not known. Most of the suites R11 moved
  to 27.2 ran in Full Screen Apps, set by SpringBoard's `SBMedusaMultitaskingEnabled` and `SBChamoisWindowingEnabled`,
  both false, written in the device's `data/Library/Preferences/com.apple.springboard.plist` while it is shut down and
  removed after (`CollectionSettingsColumnTests`' entry). Boot the device before the run: a shut-down iPad has failed
  to launch the runner.
- **Windows left open.** By the end, the long-used 27.2 iPad Pro 13-inch (`6F46E6FA`) held *8 Hidden Windows*, and L40's
  relaunch case failed there on a window it had not opened (#2247). A case that reads the app switcher, or the window a
  launch opens on, is read on an iPad that holds no windows of the app's: one made for the run, or one the app was
  uninstalled from.
- **The library.** A suite seeds the volumes it reads. A volume another suite left, or one downloaded by hand, can come
  first where a test takes a list's first row (#1694), and `VolumeDownloadFailureTests` and `VolumeAnnotationsSectionTests`
  need *Soviet Union* (`frus1961-63v05`) not to be on the device.

**Boot afresh after two suites (#2252).** In R11's runs all 14 of the runner's losses came at a simulator boot's fourth
UI-test runner launch, counting a warm-up as the first and a relaunch Xcode makes inside a suite as one, on the iPhone
17 under 27.0 and the iPad Pro 13-inch under 27.2 alike. The runner logged *Failed to initialize for UI testing …
Timed out waiting for AX loaded notification* after about 65 s and no test began, so a suite lost this way reads 1
test, 1 failed, in about 70 s. No earlier launch was lost, and a boot whose fourth launch started went on to as many as
ten. From its fifth batch R11 booted afresh after a warm-up and two suites: shut down, `xcrun simctl boot <UDID>`,
`xcrun simctl bootstatus <UDID> -b`.

**Read the simulators' wallpaper store in a long run (#2252).** PosterBoard keeps its wallpaper renders in each
simulator's `data/Library/Application Support/PRBPosterExtensionDataStore`, which no test reads, and every boot adds
about 0.55 GB to it, 607 files, and removes none. On 2026-12-11 it held 62.5 GB of the 27.2 iPad Pro 13-inch's 70 GB,
37.6 GB on the 27.0 one and 16.8 GB on the iPhone 17, and R11's run stopped at its 40-GB disk floor; the two-suite
rule's extra boots fill it faster. Before a long run, read its size (`du -sh`) on each device the run uses, against the
run's floor. Clearing it, with the symbolication cache beside it (`data/Library/Caches/com.apple.coresymbolicationd`),
is the owner's call: R11 cleared both on its three simulators, each shut down, on the owner's answer 487, and got 136 GB
back; the next boot made the store again at 219 MB. On 2026-12-17 the iPhone 17's held 3.3 GB again, and its
symbolication cache 7.8 GB.

**Pass `-test-timeouts-enabled YES -maximum-test-execution-time-allowance 300` when running UI tests
on iOS 27**, so a stall ends the run instead of hanging it. Before every action XCTest waits for
"animations idle", and in a stall that wait is never answered again for the rest of the launch: each
action waits the full 60 s ("App animations complete notification not received"). **The cause is
known (2026-09-19) and it is not the app.** XCTest decides "idle" from one process-wide counter, +1
in its swizzle of `-[UIViewAnimationState animationDidStart:]` and −1 in
`animationDidStop:finished:`, and iOS 27's system animations unbalance it two ways: the new
in-process engine (AnimationKit's `UIViewInProcessAnimationState`, absent on iOS 26.3) leaves
exactly 11 starts unstopped when the Analysis Tools menu opens on an iPhone, and Core Animation
delivers one interrupted spring's start twice when a keyboard comes up or goes down or a sheet's
Done dismisses it. UIKit finishes every animation; only XCTest's count is wrong, and nothing the app
starts is involved. Measured over `YearRangeFieldWidthTests` on iOS 27 simulators: with animations
on, 13 of 221 cases stalled (5.9%, mostly iPhones) and a stalled case often ran out its allowance;
with them off, 0 of 171. **A suite that measures a screen at rest should set
`FRUS_UI_TEST_DISABLE_ANIMATIONS=1`** (see `FRUSExplorerApp.configureUITestAnimations`):
`YearRangeFieldWidthTests` does, which took the events XCTest counts from ~840 to 16–19 per case,
all balanced. It is opt-in because a suite testing an animated transition — `AnalyticsRotationTests`
(#498) — needs its animations. `tools/ui-test-stall/` catches and explains a stall: `watch_stall.py`
loops a test and captures each stall, `animdump.py` reads XCTest's counter from a live app (read its
first line; the layer tree alone showed nothing), and `track_counter.py` logs every move of it. To
reproduce, run the watcher's default test with `INJECT='(void)[UIView setAnimationsEnabled:YES]'`.

**XCTest can say that it finds no point to touch on a control that stands whole on the screen:** *Activation point invalid
and no suggested hit points based on element frame*. `tap()` then tries three times and fails, and `isHittable` ends the
test at once. In both places R14's pass met it, the app was right:
- **An item of an open menu, under iOS 27.** The menu is open and still, and the item has the same good frame in each
  snapshot. Measured on *Your Research* ▸ *Tag* in `SemanticMapReaderSetScopeTests`: in R11's runs of 1.1 it was refused
  twice on the iPhone 17 (27.0) and once on the 27.2 iPad, and then tapped; in R14's run of 1866 it was refused all three
  times, and the test failed.
- **A switch in a list, under iOS 26.5,** in the *Apparatus* step of `CollectionEditorTitleTests` on iPad Air 11-inch. The
  test asked `isHittable` after a drag, with the switch still below the sheet's edge, dragged again at once, and asked
  again. The second question was refused in 15 tests of 20, on 1.1.1 (1866) as on the code after it. At that same moment a
  plain snapshot has the whole switch in view, 20 looks of 20, and with a few seconds between the first question and the
  second drag it was never refused, in 17 runs. So the second answer looks like an old one, from before the drag. R11 never
  met it: each look took eight seconds then, and takes a fifth of one now.

**In such a place go by the control's frame:** `frameAtRest()` and `tapAtItsMiddle()` (`AnalysisToolsMenu.swift`), and assert
what the tap must bring. A refusal that gives the frame as `{{inf, inf}, {0.0, 0.0}}` is another thing, an item read before
it was drawn, and the retry finds it.

**`XCTExpectFailure` doesn't let such a refusal pass, and the test still reads as passed.** XCTest accepts the failure, ends
the test there whatever `continueAfterFailure` says, reports it *passed*, and starts its runner again. A probe built on it
reported eight runs without a refusal that had held thirteen. So count the lines that a probe prints, not its passes.

**A simulator that has just been erased meets a suite with three things that a used one doesn't** (R14, iPadOS 27.2):
- **The guide.** The first launch that indexes a volume opens the guide a reader pages through meanwhile, over Browse. So
  a suite that starts on Browse closes it first (`ChronologyRangeFixture.closeTheIndexingGuideIfItOpens`).
- **No word analyzer.** Apple's analyzer answers none of the app's three requests for the first minutes, and a word cloud
  waits for all three, 30 s each (`NaturalLanguageReadiness.assetWaitBudget`, #1539). Its title came 58 or 59 s after the tap
  in three runs of three. So a test that asks for a cloud waits 120 s, as `ChronologyRangeHandOffTests` and
  `WorkingCorpusCloudUITests` do. The app's log says it as `com.apple.linguisticdata` refused, `MobileAssetError` 6582.
- **A window from before.** That one is the harness's: a simulator shut down just after a suite had closed a window came
  back with the window open, and the next suite found no tab bar. Erase it, or give it a few seconds before the shutdown.

**A simulator's screen recording can carry time stamps that run backward, so never cut its stills by time.** Four of four
recordings read in R14's pass (Xcode 27.3) step back by more than 0.2 s, from 3 times to 177. A still cut by time, with
`ffmpeg -ss` or a player's slider, can then come from another stretch of the test. Cut that way, one recording showed the
home screen in the middle of a test that never left the app. Lay the frames out in the order they were recorded instead:

```bash
ffmpeg -i recording.mp4 -vf "select='not(mod(n\,20))',scale=100:-1,tile=17x1" -fps_mode passthrough -frames:v 1 sheet.png
```

**Three more from R14's third part, 2026-12-25:**
- **A runner that never starts.** On a simulator where the app and the runner had just been installed again, XCTest launched the runner from the copy the system was replacing (*executable couldn't be located*, at a path under `containermanagerd/Dead/`) and ended with status 65 in 3 s, no line of the test having run. It says nothing of the app: run it again.
- **No region beside a popover.** Right after a calendar over a popover has closed, XCUI may list no `PopoverDismissRegion` (seen once, on the iPad under 27.2). `SeriesMapsViewsTests.closeDates()` then touches the map beside the panel.
- **An element's frame can reach up behind the bar,** where its background is the bar's own (`.background(.bar)`). Its middle can then be under the bar, and a tap there lands on the bar. Tap by a point between the bar's foot and the element's.

**And one from its fourth part: what a test sees can differ from what a plain launch draws.** The runner reads the page's
accessibility tree, as VoiceOver does, and that can change what's on the screen. Under iOS 27 a chart whose bars were hidden
from VoiceOver after their counts had been put beside them drew the counts on a plain launch, and lost them once the runner had
read the page (`testEveryBarHasItsCount`). Such a fault is still the app's, since VoiceOver reads the same tree. To tell the two
apart, photograph a plain launch from the display: `xcrun simctl io <id> screenshot`.

**A UI-test suite that opens a presentation must CLOSE it in `tearDown`, not merely terminate.**
`XCUIApplication.launch()` already terminates a running app; what the next launch restores is what
the last one had *open*. On iPad that includes a whole window scene — `BrowserView.presentAnalytics`
branches on `\.supportsMultipleWindows`, so Corpus Analytics is an auxiliary WINDOW there and only a
`.sheet` on iPhone — and a test that inherits it finds no tab bar in the element tree at all.
Nothing in the app restores it (`showAnalytics` is plain `@State`), so do not go looking there.
`UITestPresentation.dismissAnyPresentation(in:)` is the helper, and it is scoped to
`app.navigationBars.buttons` for two measured reasons: a bare `app.buttons["Done"]` closes the #861
keyboard accessory bar instead, and `isHittable` on a dying popover button fails the test outright.

**A test that opens on the onboarding wizard was handed another process, and a Live Activity is
why.** The system opens the app in the background when one of its Live Activities is dismissed while
the app is not running. A launch a test asks for while that background launch is starting is given
its process, which has none of the test's launch arguments and none of its environment: the wizard
(no `-hasCompletedOnboarding 1`), over the simulator's real store and with CloudKit set up (no
`FRUS_UI_TEST_MODE`). The test fails in 12 to 15 seconds on its first tab selection. Measured on
2026-10-11 on iPhone 17 (iOS 27.0), from the simulator's own log, two ways an activity is dismissed
with the app gone:
- **Nothing ended it.** A UI test that taps Index Now passes once the rows are drawn and its app is
  killed while it indexes; a unit run that takes a second ends while its host indexes a volume it
  found at launch. The next `xcodebuild` run's install stops the activity (`liveactivitiesd`:
  "Stopping uninstalled activity") and the request to open follows. Four installs stopped an
  activity left over, two by chance and two made on purpose, and the launch after each came up in
  the background (SpringBoard: "Bootstrapping … with intent background", "Initial launch state:
  BG-Active") and showed the wizard, the test's request 9 to 23 ms behind `liveactivitiesd`'s. No
  other launch did: of the 20 the log holds up to the third, after 11 installs, the other 17 came
  up in front.
- **The app ended it**, and its dismissal came due three seconds later, the host having exited: the
  request followed 3.013 seconds after the end, twice out of two. Neither met a test's launch.

**A test's process now starts no Live Activity** (`LiveActivityPolicy`, in `AppState.swift`: a unit
test's host and a UI test's app), so the suites no longer do this to each other. Measured after: the
test that left an activity behind leaves none, and the test run first after it passed, in front.
What still can: **the tests of a build older than the rule** (a control build of a commit before
2026-10-11) and **the app killed by hand while it indexes**. The next run's first test then fails
once, and `TabBarNavigator` says why when it meets the wizard. Run again. Since #1642 (2026-10-12)
an activity the app left is ended at the app's next launch, a test's launch included, so what the
killed app leaves lasts only until then; an `xcodebuild` install that comes first still stops it and
opens the app. **A second way the system opens the app in the background**, measured the same day
on an iPhone 17 simulator (iOS 27.0), twice of two: tapping **Allow** (and later **Always Allow**)
on the Lock Screen's "Allow Live Activities from FRUS Explorer?" prompt. `liveactivitiesd` logs
"Launching process to deliver push token", and the launch asked for 11 seconds later was handed
that process and showed the wizard. To see it in the log:
```bash
xcrun simctl spawn <UDID> log show --last 10m --style compact --predicate \
  '(process == "liveactivitiesd" AND eventMessage BEGINSWITH "Stopping uninstalled activity") OR (process == "SpringBoard" AND (eventMessage CONTAINS "Received request to open \"bottsywattsy.FRUS-Explorer\"" OR eventMessage CONTAINS "Initial launch state"))'
```
A launch the test got reads `from CoreSimulatorBr` and then `FV-Focal`; one it did not get has a
line `from liveactivitiesd` just above it and reads `BG-Active`.

**`SummarizationPromptCopyTests` (#1590) runs on an iPhone or an iPad, and its test must stay the
Summarization pane's FIRST action.** It opens Settings ▸ Summarization, presses **Use as Template**
on the first standard prompt, and requires the New Prompt editor's name field to read "Copy of
<that prompt>" with no **Choose a Template** sheet over it. The defect it guards showed only on the
first Use as Template or Duplicate of a visit to the pane: the pane kept the copy in a `@State`
beside the sheet's Bool and read it only inside the sheet's content closure, so the sheet was built
from the closure made before the tap. Anything that reads that state first hides it (pressing **New
Prompt…** is enough), so the test touches nothing in the pane before the button, and each test
method is a fresh launch. One pane serves both idioms, so one device is the guard, and it never
skips. Measured on 2026-10-09 on **iPhone 17, iOS 27.0: 1 test, 1 passed**, and on **iPad Pro
11-inch (M5), iOS 27.0: 1 test, 1 passed**; and on the code before the fix (the three app files at
`9c774265`), on iPhone 17, **1 failed**, on Choose a Template being up.
```bash
xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/SummarizationPromptCopyTests \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300
```

**`AnalyticsCompareFromTableTests` (#1583) needs no index, and runs on an iPhone or the iPad mini (A17 Pro)
under iOS 27.0.** Until 2026-11-01 an iPad run under 27.0 was killed at teardown (#1620, below); on
Xcode and macOS 27.2 it passed on the iPad mini (A17 Pro) under 27.0, twice, and the issue was
closed. On an iPad Pro run it under 27.2, where the abort has not come (#2253). It
opens Corpus Analytics, commits one term, switches the Display control to **Table**, commits a
second term, and reads two things before asserting either: the Display control's **Chart** segment
is the selected one, and the two **Values** choices (Raw count, % of documents) are enabled. On an
iPhone the choices are listed in the **Options** menu, under Measure's two; on a regular width they
are a segmented control in the toolbar, and the test looks there first. The controls answer for a
comparison whether or not either term matches a document, so an empty index is enough. It never
skips: a control it cannot find fails and prints the buttons on screen. `tearDown` closes Corpus
Analytics, which on an iPad is a window scene the next launch would restore (#1279). Measured on
2026-10-09 on **iPhone 17, iOS 27.0: 1 test, 1 passed**; and with `AnalyticsView.swift` as it was
at `9c774265`, **1 failed, on both observations** (Table selected, both Values choices disabled).
**On iPad Pro 11-inch (M5) and iPad mini (A17 Pro), iOS 27.0, every step ran and no assertion
failed, and then the simulator's `backboardd` aborted about two seconds after `tearDown`
terminated the app and took the test runner with it** ("Test crashed with signal kill"). That is
not this suite's: `v2`'s own `AnalyticsKeyboardTests` does the same on a newly booted iPad mini, 3
tests of 3 (#1620). **On an iPad mini (A17 Pro) under iOS 26.5 it passed, 1 test, later the same
day**, in the run of ten the keyboard suites' entry above records. *(That paragraph is the record
of #1620. Since 2026-11-02 an iPad mini run under iOS 27.0 is read like any other; an iPad Pro runs under 27.2, as the
general rules below say.)*
```bash
xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/AnalyticsCompareFromTableTests \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300
```

**`ArchivalFlowsFilesTests` and `ChartStopsTests` (rows L188 and L208, both in `AnalyticsCompareFromTableTests.swift`) need no
volume, and never skip.** They read data that ships with the app. Run both on the iPhone 17 and on the iPad Pro 13-inch
(M5), the iPad under 27.2 (#2253).

`ArchivalFlowsFilesTests` is *Flows* between the State Department's central files (the owner's answer 947), and between
collections and those files (answers 1011 and 1012), in five tests. One goes from the References menu to a file found by its number, its diagram, the card of a file tapped there,
and that file's page in Browse. It is the only test of the hand-off, since Browse opens the page from a value the
analytics page leaves for it. The file is `893.00` as it was to 1949, one of the two that the number has had since row L215, so its page opens
at once. Another test has a file that means the same in two filing periods, `396.1-GE`, whose button asks which. On the iPad that page must begin with its name, since the tabs stand where the bar would
draw its title, and *Back* is a button of its own over the page. The analytics window is in the iPad's tree too, with a
navigation bar of its own, so a test that presses the first bar's first button presses that one. One finds a file by
another name of its country. One is at the largest text size, where the diagram is a list: it holds the card, its
button and the row to the screen's two edges. With one button in the card kept at its own width, the whole page was
wider than an iPhone, and its words ran off both sides. The last chooses a file and then a collection from the one list
that has both, and reads the card of each: a collection's opens the collection, and a file's its page in Browse. The list opens
whole the second time, whatever was searched for the first (row L214), and the suite's `search(_:)` fails if it doesn't.

**The suite taps *Mode* until *Flows* is there** (L208). The button exists while its sheet is still coming up, and a tap then
can be lost: it was once in L187's run on an iPhone, in the test at the largest text size.

`ChartStopsTests` reads what VoiceOver is given on *About the Series*' three pages of charts over years (#2401), which it
reaches by Archival Analytics' **?** button and the guide's **Back**. A page's stops are the elements with a name and a value
under the finger's reach, read from one snapshot at each of seven scrolls, since the pages beside it are in the tree too. It
fails on any name with a comma in a year, and where a decade doesn't say what its chart shows. No unit test can: the tree
exists only while an app runs with accessibility on. With Swift Charts' own stops the same pages gave "1,940 to 1,960,
varies between 0.89 and 0, 9 Provenances". It holds two charts' stops to the plot as well: each begins where the one before
it ends, and the last ends short of the numbers at the chart's right.

**What it can't see is a stop that only a late reader finds out of place,** since accessibility is on here from the launch.
While this suite passed on both devices, every stop stood in its chart's corner on a Mac, a point wide, with the right words
(L188, 2026-12-29). `ChartsOverYearsTests`, in the unit target, holds the source to the mend, and only a walk of the Mac app
that prints each element's frame shows it.

**On an iPad `ChartStopsTests` leaves its window in front,** and the next suite of the same run opens there: its first test
fails with *Could not reach the 'Settings' tab*. Run it last in its group (row L194, 2026-12-31, on the iPad Pro 13-inch).

Measured on 2026-12-29: **iPhone 17, iOS 27.0, 4 tests, 4 passed; iPad Pro 13-inch (M5), iOS 27.2, 4 tests, 4 passed.**
`ArchivalFlowsFilesTests` by itself on 2027-01-02, with L214 and L215: **5 tests, 5 passed on each,** in 238 seconds on the iPhone 17
(iOS 27.0) and 231 on the iPad Pro 13-inch (M5, iOS 27.2). With the list for *Focus* kept on the last search,
`testACollectionAndAFileAreChosenFromOneList` fails with *the list opened on the last search*.
```bash
# one build, then the iPhone under 27.0 and the iPad under 27.2
xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/ArchivalFlowsFilesTests \
  -only-testing FRUSExplorerUITests/ChartStopsTests \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300
```
The iPad's run is the same, with `name=iPad Pro 13-inch (M5),OS=27.2`.

**`SearchResultAddToCollectionTests` (#1576 lane 2) runs on an iPhone and an iPad, and only the
iPad guards the picker row's tap.** Each of its two tests seeds the six-document volume
(`FRUS_UI_TEST_SEED_VOLUME`) and `UITestProjectSeeder`'s collection, "UI Test Unattached
Collection", which holds `d1` (`FRUS_UI_TEST_SEED_PROJECT`; the seeded project is not made active),
and runs a keyword search for "Synthetic", which every fixture paragraph holds. The search is
submitted until its rows are there, five times at most, because the seeded volume is indexed
during launch and a search that runs first lists nothing. Each then long-presses a result row,
chooses **Add to Collection…**, taps the seeded collection's row, and reads that row's count from
a picker presented again:
- `testAResultAddedFromItsMenuRaisesTheCollectionsCount` adds "UI Test Document Two" and reads
  "1 document" then "2 documents", and adds "UI Test Document Three" and reads "3 documents". Two
  different documents, so a request that carried the wrong row, or always the same document, comes
  out at the wrong count.
- `testADocumentTheCollectionHoldsIsNotAddedAgain` adds "UI Test Document One", which the
  collection holds, and reads "1 document" before and after.

Neither skips. The count is read in the app's one context, and the UI-test store is in memory, so
this proves the entry was linked and does not prove the save; `CollectionAttachmentTests` reads a
second context for that. `tearDown` taps the picker's Cancel by name before the shared helper
runs, since that helper does not choose Cancel.

The row is tapped at its centre. On an iPhone that is over the collection's name. On an iPad's
wider sheet it is the blank part of the row, and a plain button takes a tap only where its label
draws, so until this lane gave the row a content shape the tap did nothing there. Measured on
2026-10-10 on **iPhone 17, iOS 27.0: 2 tests, 2 passed**, and on **iPad Pro 13-inch (M5),
iOS 27.0: 2 tests, 2 passed**. Before the split into two tests, the one test that held all five
sheets was run on that iPad with the content shape taken out, twice, and **failed** each time on
"The picker did not close after adding UI Test Document Two"; and with `appendDocuments` changed to
add a document the collection holds, it failed on the iPhone on the row reading "3 documents".
**It was split because of time:** as one test it took 130 s on a quiet Mac and 292 s on the iPhone
while other sessions' builds had the load average over 300, against the 300 s a test is allowed
under iOS 27. As two, run as that load was coming down, they took 144 s and 173 s on the iPhone
and 140 s and 114 s on the iPad.
```bash
xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.0" \
  -only-testing FRUSExplorerUITests/SearchResultAddToCollectionTests \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300
```

**`SearchResultVoiceOverTests` (#1684) runs on an iPhone and an iPad under iOS 27, and nothing skips there.** It is
the first suite to listen to VoiceOver: iOS 27's VoiceOver service for UI tests (`XCUIDevice.shared.voiceOverService`,
Xcode 27.1) turns VoiceOver on in the simulator, moves its cursor (`moveForward()`) and returns what it spoke
(`utterance`), and a flick up (`swipeUp()`) with VoiceOver on moves through the focused element's actions, which
VoiceOver speaks. Its fixture is `FRUS_UI_TEST_SEED_SPOKEN_VOLUME`, a side-loaded volume of three sections that hold
the word "xylograph", which no other fixture holds: a document numbered 7 in `@n` and not in its head, dated and with
a source note classified "Secret; Nodis"; an editorial note numbered 8; and a preface, which is front matter. A
launch without the flag removes the file and its index rows. The search is submitted until the three rows are there.
- `testEachRowSaysWhatItDraws` reads each row's label, "7. UI Test Spoken Document, Washington, May 4, 1962,
  uitest-spoken-01, Classification markings: Secret; Nodis", "8. UI Test Spoken Editorial Note, uitest-spoken-01,
  Editorial Note" and "UI Test Spoken Preface, uitest-spoken-01, Front Matter", then turns VoiceOver on and requires
  it to speak each label and then "Button".
- `testATagIsSaidAndOfferedAsAnActionThatFilters` tags the document from its row's menu (Add Tags…, a tag made in
  the picker titled "Tag 1 Document", Done) and requires the label to end ", Tags: UI Test Spoken Tag"; with
  VoiceOver on the row it flicks up through the actions and requires Add to Collection…, Add Tags…, Filter by UI
  Test Spoken Tag; then, VoiceOver off, it taps the tag's chip and requires "1 result", the document's row, and
  neither of the other two.
- `testSelectionOffersNoActionForATag` tags the document, enters selection from More ▸ Select Results, and requires
  the row's actions, flicked through with VoiceOver, to hold Add Tags… and not Filter by.
- `testAFinishedSearchSaysWhatItFound` (#1918, A11Y-2) runs the search with VoiceOver off, turns VoiceOver on, waits
  two seconds and posts a Darwin signal on which the app runs the same search (`FRUS_UI_TEST_SEARCH_ON_SIGNAL`,
  `UITestBrowseSeams.searchOnSignal`, as a hand-off hands it one). It reads VoiceOver's speech once a second, six times
  at most, and requires "3 results", the results header's words. **Nothing is tapped or typed while VoiceOver is on**:
  with it on, a single tap only moves VoiceOver to what it lands on (on Filters' Done it said "Done Button" and ran
  nothing), so the test's first versions, which submitted the search from the keyboard or with Filters' Done, ran none.

**The service itself fails when the Mac is busy, and then no check of the app's has run.** On 2026-12-24 six VoiceOver cases
of six failed within fourteen minutes, with the Mac's five-minute load above 330 (a backup and Spotlight beside the
simulator's boots): *Failed to send moveForward command* (`AXVoiceOverAutomationErrorDomain`, code 3) or *No speech
available*. A case of the same kind passed 3 of 3 on the same build a few minutes later. Let a simulator's own daemons rest
after its boot, and read such a failure as the Mac's.

**Three things measured about the service** (iPhone 17, iOS 27.0, 2026-10-19), which the suite is written around.
**It returns the first 64 characters of what VoiceOver speaks** ("Toggle filters Button Filter results by volume,
date range, docu"), so speech is compared up to that length and the whole label is read from the element. **The
cursor stops on the last element** and says it again at each step, so a row not met in forty steps is not on the
screen. **A tap goes to the element under it, not to VoiceOver**: a double tap, which a reader uses to do the action
VoiceOver last spoke, opened the editorial note's row when it fell on the screen's centre and the document's own row
when it fell on that row, did nothing on the 23 points of empty list under the rows, and Ctrl-Option-Space did
nothing either. So no test can make VoiceOver do a custom action: the suite reads the action's words from VoiceOver,
drives what it does through the chip's tap, and `SearchResultAccessibilityTests` holds the action to the chip's
function, read from source.

**On the code before #1684** (`v2` at `c9e26509`, with this suite and its fixture): **iPhone 17: 3 tests, 3 failed**, each at the label, which read "UI Test Spoken Document" where the row as drawn was required. The actions VoiceOver
read there were Add to Collection…, Add Tags… and its own Activate Default. **Mutations** (each built and run alone,
the file restored from the commit after each): **two of two caught**. The tags' actions taken out failed `testATagIsSaidAndOfferedAsAnActionThatFilters`, the actions reading Add to Collection… and Add Tags…; the actions offered in selection too failed `testSelectionOffersNoActionForATag`, with Filter by UI Test Spoken Tag among them.

Measured at the final code under iOS 27.0, 2026-10-19, each device alone under the heavy-job lock: **iPhone 17 (`80CF0F18`): 3 tests, 3 passed** (61, 28 and 60 s), and **iPad Pro 13-inch (M5) (`9AB3A0C9`), built into its own build folder and warmed with one test first: 3 tests, 3 passed** (62, 27 and 59 s). A test spends most of its minute on VoiceOver: each flick waits about five seconds for the app to idle.

**Warm the iPhone with one test too** (A10b, 2026-10-20). Twice on iPhone 17 (`80CF0F18`), each time the first test after the unit target had run on the same simulator and the simulator had restarted, `testATagIsSaidAndOfferedAsAnActionThatFilters` failed at its first step, "The row's menu has no Add Tags…": the long press opened no menu. Its recording shows the app indexing volumes under the rows (*Indexing frus1900…*, then *frus1902…*). Alone, or after one test, it passed. At A10b's final code, warmed with `testEachRowSaysWhatItDraws`: iPhone 17, 3 tests, 3 passed (60, 28 and 60 s); iPad Pro 13-inch (M5) (`9AB3A0C9`), 3 tests, 3 passed (60, 26 and 58 s).
**Under Xcode 27.2, run a test at a time, on a simulator shut down before each** (2026-11-15, iPhone 17 `80CF0F18`, iOS
27.0). Once the service's speech has been read, `disable()` leaves VoiceOver on in the simulator, and the service reports
it off. A probe isolated the reads: forty with no search left VoiceOver on, and an announcement with none read did not.
So `testATagIsSaidAndOfferedAsAnActionThatFilters` fails at its chip, whose tap only moves VoiceOver ("The tag's chip did
not narrow the search…"), and the tests after it in the run fail at "Could not open the Search tab". The same happened
on `v2` at `f29a3710`, on the same simulator. A test run alone after a shutdown starts with VoiceOver off. The tagging
test fails so even as a run's first test, since it reads speech before its chip, and the plan of record's R5 bullet
carries it.

**Settled by R5 as far as test code can (2026-11-18, iPhone 17 `80CF0F18`, iOS 27.0, Xcode 27.2).** A probe read five
utterances, then tried four ways back, each checked by a tap on the Research tab: `disable()`; `enable()` then
`disable()` with nothing read; `disable()` again; and `enable()`, `currentSpeech()`, `disable()`. After each the service
read `isEnabled` false and the tap only moved VoiceOver's cursor, so no call of the service turns it off once speech has
been read. So the tagging test now taps its chip, and reads "1 result", before it listens (the row offers its tag's
action whether or not the search is filtered by it), and a test whose Search tab will not open after an earlier test of
its run has listened skips, saying why (`listenedThisRun`), where it failed at "Could not open the Search tab". Measured
after: the whole suite in one run, 1 passed (`testAFinishedSearchSaysWhatItFound`, which runs first) and 3 skipped; each
test alone on a simulator shut down before it, warmed and given 600 s: the tagging test passed (199 s), the rows' labels
(127 s), selection's actions (171 s) and the announcement (119 s). **So run each test alone, on a simulator shut
down before it**; a run of the whole suite is a guard for its first test only.

Measured on 2026-11-15 under iOS 27.0, each run alone under the heavy-job lock, on a simulator shut down before it and
warmed with `testAppLaunches`: **`testAFinishedSearchSaysWhatItFound` passed on the iPhone 17 (`80CF0F18`, 79 s) and on
the iPad Pro 13-inch (M5) (`9AB3A0C9`, 109 s)**, each having heard "3 results". **The control** (the `isLayer` guard put back on
iPhone and iPad's announcement, iPhone 17): it failed, having heard only "FRUS Explorer xylograph Search field Double tap to
edit."
```bash
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.0" \
  -only-testing FRUSExplorerUITests/SearchResultVoiceOverTests/testAFinishedSearchSaysWhatItFound \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`SearchBulkActionsTests` (#1576 lane 3) runs on an iPhone and an iPad, and nothing skips on either.** It is the only suite that drives a selection of search results. Each of its five tests is its own launch with two fixtures: `FRUS_UI_TEST_SEED_BULK_VOLUME`, a side-loaded volume of thirty documents that all hold the word "quillwort", so a search for it lists a first page of twenty-five and a second of five; and `FRUS_UI_TEST_SEED_PROJECT`, whose collection, "UI Test Unattached Collection", holds one document of another volume. A launch without the first flag removes the volume and its index rows, so no other suite lists it. The search is submitted until its rows are there, five times at most, because the volume is indexed during launch.
- `testPickedRowsAreCountedAndOutliveAPageTurn` enters from More ▸ Select Results, taps two rows and reads "2 selected" and the two rows' selected trait, turns to page 2 and waits for its five rows, then reads the count after This Page (7), All 30 Shown (30) and None (0), and after Done finds the actions bar back.
- `testASelectionIsAddedToACollectionAndUndoTakesItBack` enters from a row's long-press ▸ Select, picks a second row, chooses Actions ▸ Add to Collection…, taps the seeded collection, reads "Added 2 documents to “UI Test Unattached Collection.”" (the period inside the closing mark since row L169) and then, after Undo, "Removed 2 documents…", and reads the collection's row back at "1 document" from the picker presented again.
- `testAddingASelectionTwiceSaysTheDocumentsWereAlreadyThere` adds the same two twice and reads "Nothing added: 2 were already in…" with no Undo beside it.
- `testASelectedPageIsMarkedReviewedAndUndoBringsItBack` turns Checklist Mode on, picks the page, chooses Actions ▸ Mark Reviewed, reads "25 reviewed hidden", "0 selected" and five rows, and after Undo "Nothing hidden".
- `testASelectionIsTaggedAndUndoTakesTheTagBack` (#1576 lane 5) picks two rows, chooses Actions ▸ Add Tags…, makes a tag in the picker titled "Tag 2 Documents" and taps Done, and reads "Added “UI Test Tag” to 2 documents." It opens the picker again and reads "All 2 have it" beside the tag, with its switch off; after Undo it reads "Removed “UI Test Tag” from 2 documents." and, from the picker once more, no count beside the tag. **The tag is read back from the picker and not from the rows**: the picker says how many of the two carry it. A row's tag chips are not elements a test can find, though since #1684 the row's label names its tags (`SearchResultVoiceOverTests` reads one). `SearchSelectionModelTests` holds the rows' refresh. Since #1684 the suite finds a row by `label CONTAINS` the title, since a bulk document's row draws its number first and its label begins "1. UI Test Bulk Document 01, uitest-bulk-01". Measured on 2026-10-11 under iOS 27.0: passed on an iPhone 17 (172 s) and on an iPad Pro 13-inch (M5) (226 s).

**On a simulator that has just booted, the first test of a run can fail before it starts.** On 2026-10-10 the suite's first test on a freshly booted iPad Pro 13-inch (M5) failed in two runs running, once when the runner restarted while the app launched and once when the search field never took the keyboard ("Neither element nor any descendant has keyboard focus"), and the three tests after it passed both times. Run by itself after one other test, it passed. It is not the iPad's alone: on 2026-10-11 the first test of `ResultSelectionBarFitTests` on an iPhone SE (3rd generation) booted for that run failed on the same line about keyboard focus, the five after it passed, and it passed when run by itself afterwards; the same night an iPad Pro 13-inch (M5) that had run one test first passed all five of this suite. So on a just-booted simulator run one test first, and read which test failed and at what step: `Executed 3 tests, with 0 failures` beside `TEST EXECUTE FAILED` is this, and the missing test has no verdict line.

The commands are chosen from the selection bar's Actions menu (`search.selection.actions`), by their titles. The counts are read in the app's one context and the UI-test store is in memory, so the suite proves what the screen says and does not prove the save; `CollectionEntryRemovalTests` and `CollectionAttachmentTests` read a store for that. Measured on 2026-10-10 under iOS 27.0, the two devices run at once: **iPhone 17: 4 tests, 4 passed; iPad Pro 13-inch (M5): 4 tests, 4 passed**, in each of three runs. A test took 147 to 259 s with the load average under 50, and 183 to 280 s while other sessions' builds held it between 65 and 165. **The waits are 30 s (`BulkActionsScreen.patience`) because of a third run**: with the waits at 8 s and the load average over 200, all four tests failed on the iPhone and one on the iPad, each on a wait whose text was right by the time the failure was written. Allow 600 s a test when the Mac is busy.
```bash
xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.0" \
  -only-testing FRUSExplorerUITests/SearchBulkActionsTests \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 600
```

**`SearchFirstPageScreenTests` (row L178, in `SearchBulkActionsTests.swift`) runs on an iPhone and an iPad. The test of Facets skips on the iPhone, whose Facets is a sheet that no search runs under.** It is the one suite that looks at a long list's first page, which stands under *Searching…* while the rest of the list is read. The app shows one only when the rest takes more than a tenth of a second, and no fixture is that long. So the launch holds the rest back: `FRUS_UI_TEST_LIST_HOLD=30` (`UITestListHold`, DEBUG-only and inert without `FRUS_UI_TEST_MODE`) reads it 30 seconds after the page. The fixture is `SearchBulkActionsTests`' thirty documents, a page of 25 and five more. Each test launches the app itself, since a test that fails inside `setUp` hangs until its time allowance. The query's own strip, **MATCH**, comes in a third of a second after the last keystroke and moves the rows down by its height, so each test waits for it before it takes a row's place.

- **`testTheFirstPageStandsUntilTheListIsWhole`** requires, over the page: *Searching…* and no count, no **Next page**, **Examine** and **Checklist** off, and **Sort** on. Checklist must also look as dim as Examine beside it, by the contrast of its picture, since `isEnabled` said that it was off while it was drawn in its own black. When the list comes it requires "30 results", the same rows within a point of where they were, and each of those controls back.
- **`testNoRowMovesWhenAListThatWasCutArrives`** lists 28 of the thirty (`FRUS_UI_TEST_SEARCH_CEILING=28`), since a list that was cut gets a line of advice under its count. It requires that neither is found over the page, and that no row moves when both come.
- **`testADateOrderPutsTheFirstPageAway`** chooses **Date ↑** over the page, and requires that its rows go and that the list then comes with its count.
- **`testTheMoreMenuWaitsForTheWholeList`** opens the More menu over the page, and requires that **Save as Working Corpus…** and **Select Results** are off in it and come on with the list.
- **`testFacetsWaitForTheWholeList`**, on the iPad, opens Facets over a whole list, runs the search again, and requires that its sections can't be reached over the first page and can when the list is whole. It keeps a picture, "Facets over a first page".

The rules behind the first four are `SearchFirstPageTests`', in the unit target. If a look takes longer than the hold, a test says so ("fixture: the list came before the looks were over, so raise the hold"). **Two things to know before changing it:** under iOS 27.0 a touch beside an open menu closes it and goes on to what's under it or near it, a row's document or the link under the header's words, and one on the status bar closes nothing. So the suite leaves the More menu open, which updates in place. And a view at no opacity that is marked hidden from accessibility was still found by XCTest under iOS 27.0, where one with `hidden()` was not.

Measured on 2026-12-23 under iOS 27.0 at `e71b046ec`, each device alone under the heavy-job lock: **iPhone 17 (`23025BC9…`): 5 tests, 4 passed and 1 skipped (157 s); iPad Pro 13-inch (M5) (`9AB3A0C9…`): 5 tests, 5 passed (201 s)**, 37 to 42 s a test. No row moved on either: the first row's top was at 277 before and after the list came on the iPhone and at 247.5 on the iPad, and over a list that was cut at 292.3 and 263. **Warm a simulator that has just booted with one test of the suite and don't count it:** the first keystroke into the search field failed there on both devices ("Neither element nor any descendant has keyboard focus"). The suite wasn't run on the code before this row, which has no first page.

```bash
xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.0" \
  -only-testing FRUSExplorerUITests/SearchFirstPageScreenTests \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 600
```

**`ResultSelectionBarFitTests` (#1576 lane 3, in `SearchBulkActionsTests.swift`) is iPhone-only and wants two widths**, as `SearchActionsBarFitTests` does: an iPhone 17 (402 pt) and an **iPhone SE 3rd generation (375 pt, iOS 27)**. It self-skips at iPad width. With the same two fixtures, Checklist Mode on (it waits for the strip) and the tab shell's banner showing (it fails if the banner is not there, and since L152 if it is not the one a reader with iCloud off sees), it enters selection at five text sizes and requires: the bar's four controls (`search.selection.done`, `.count`, `.menu`, `.actions`) inside the window's width, in order and apart, and their feet above the banner's head; the mode picker's top under the search field's foot; room between Done and Select for "8,888 selected" at the smallest scale the count draws at; and the first result's top between the bar and the banner. Each accessibility size proves it took effect by the search field's height. A sixth test turns the Collocates reading on at AX5 and requires the mode picker under the search field. Every run prints `[#1576]` lines with the frames and the count's room, pass or fail.

What its assertions beyond the frames guard:
- *A result between the bar and the banner.* The rows above the list (the count header, a command's line, and in Checklist Mode the strip) scroll where they would take more than their share of the column (`SearchView.resultsColumn`). With the rows not scrolling, the suite failed at AX5 on the iPhone 17, the first result's top at y 745 under a banner whose head was at 551; at AX3 there, where the plain rows fit, it passed.
- *The mode picker under the search field, in the Collocates reading.* A view taller than its room is centred by SwiftUI and takes what is attached to it along. The list gives way before that happens, and so, as measured, do the Timeline reading and All Results Reviewed; the Collocates reading has two controls of its own above its list and cannot. `TopAnchoredOverflow`, at the navigation root, keeps the results from reporting more height than they are offered. With the layout taken out, this test failed on the iPhone 17: the picker's top at y 155, the field's foot at 186. The same mutation left a test of the Timeline reading passing, which is why the test is of Collocates.
- *The count's room.* A line of text never draws wider than it is offered, so a count cut short does not show in its frame. The room is worked out from Done's and Select's frames and the row's spacing, and the widest count's width from the system font; the suite carries copies of `ResultSelectionBar.spacing` and `.countMinimumScale`, which `ResultSelectionWiringTests` holds to the same figures. Measured: 123 to 124 pt on the iPhone SE at the accessibility sizes against 111 needed, and 150 to 151 on the iPhone 17. With the Actions glyph drawn at three times its size, the suite failed on the iPhone SE at AX1: 71 pt of room.
- *An identifier on a `Label` names two elements*, its glyph and its words, and a first match can answer with either: at XXXL on the iPhone 17 the checklist strip's count answered "Checklist With Checkmarks". `BulkActionsScreen.waitFor` matches any element with the identifier that holds the text.

**It also decided the lane's design.** The plan put the commands in a bar at the foot of the results, with the rule that if the bar could not clear the banner at 375 pt and the accessibility sizes they would go in one Actions menu in the selection bar. Measured on 2026-10-10 with that bar built: on the iPhone SE at AX5 Mark Reviewed drew at y 334 to 382 under a banner whose top was at y 344, and at AX3 the first result's top (y 283) was under the bar's top edge (y 280); on the iPhone 17 it cleared at all five sizes, with 7 pt left for the list at AX5. So the commands are a menu, and this suite measures one bar.

Measured on 2026-10-10 under iOS 27.0, with the commands in the menu: **iPhone 17: 6 tests, 6 passed; iPhone SE (3rd generation): 6 tests, 6 passed.** From the first result's top to the banner's head there were 381, 303, 251, 162 and 67 pt on the iPhone 17 at L, XXXL, AX1, AX3 and AX5, and 215, 138, 118, 58 and 10 pt on the iPhone SE. A test took 99 to 210 s with the load average under 10, and up to 304 s while other sessions' builds held it between 34 and 143, so allow 600 s a test when the Mac is busy.

**It also guards the More menu's order on a small screen (2026-10-17, #1577 lane 4).** At AX5 an iPhone SE's More menu shows three items and draws the rest only once scrolled to. With lane 4's Search Within These Results command placed after the two save items, the menu showed Save this search, Save as Working Corpus… and that command, and `testBarsFitAtLargestAccessibilitySize` failed "The More menu has no Select Results". The command now follows Select Results, and the suite then passed 6 of 6 on the iPhone SE (`0D979960…`, iOS 27.0). The iPhone 17 (`2CD5886D…`), whose menu shows more items, had passed 6 of 6 with the command before Select Results.

**Since L152 (2026-12-18) it measures the banner a reader with iCloud off sees.** A UI test's store opens without iCloud, so the tab shell drew *Local Only*, and every figure above measured that banner. With no account on the device, or iCloud off for the app, CloudKit reports the account unavailable, and the banner is *iCloud Account Issue*, which is taller from AX1 up: 375 points wide, it is 135.5, 227.5 and 356 pt tall at AX1, AX3 and AX5, where *Local Only* is 104.5, 184.5 and 240 (`SyncStatusBannerTextSizeTests`, at `1147f016`). The suite launches with `FRUS_UI_TEST_ICLOUD_OFF=1` (`UITestLaunch.iCloudOffEnvironment`), which in a DEBUG build has `AppState.iCloudStatusSummary` report no account, and fails when the banner it measured reads otherwise (`UITestLaunch.assertICloudOffBanner`). **The control** (`1147f016`, the switch with the banner as `v2` drew it; run g1, L152's iPhone SE (3rd generation) (`CB51E2EB…`) under iOS 27.0): 6 tests, 1 failed, at AX5, "The More menu has no Select Results". From the first result's top to the banner's head there were 215, 138, 102 and 36 pt at L, XXXL, AX1 and AX3. **With the banner's text held at AX1** (L152's fix, `862bdb85`, run g2, iOS 27.0): **iPhone SE (`CB51E2EB…`): 6 tests, 6 passed; iPhone 17 (`7EF2B86D…`): 6 tests, 6 passed.** There were 215, 138, 102, 82 and 36 pt on the SE at L, XXXL, AX1, AX3 and AX5, and 381, 303, 220, 165 and 119 on the iPhone 17. At AX5 on the SE only the top edge of the first result shows: given room, the rows above the list take their full height first.

**Its Collocates test reads one snapshot, taken once the screen is at rest** (since L166, 2026-12-22, #2320). It reads the search field, the mode picker, More and Rank by from one snapshot after another until twenty in a row agree, and compares, prints and reports from that one. When the four change place ten times first, or don't agree in 30 seconds, it fails and gives the last two places they were in. Until then it asked for each frame on its own, about 50 ms apart, and in L152's run m3 (the SE under iOS 27.0, before the banner was capped) the column kept changing between two places 44 points apart: the comparison read the picker's top as 116 against the field's foot at 143.5, and the message gave 160. That run's printed line was picker y 116 to 191 and More 205 to 197, which can only be reads from two moments. Run g1, on the same app, passed. On L166's code, under iOS 27.0, the screen never moved: 10 of 10 on the SE (picker y 160 to 191, under a field that ends at 144) and 2 of 2 on the iPhone 17 (202 to 233, and 186). With L152's cap taken off the banner it kept changing between the two places again, and the test failed 9 times in 10: six at the Examine menu, which shuts or is missed while the column moves, and three on what it read. The tenth time the column came to rest in the right place. So this test doesn't guard the cap; `SyncStatusBannerTextSizeTests` does.
```bash
xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone SE (3rd generation),OS=27.0" \
  -only-testing FRUSExplorerUITests/ResultSelectionBarFitTests \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 600
```

**`MeaningResultsSeamTests` (#1577 lane 3) runs on an iPhone and an iPad, and nothing skips on either.** It is the first suite to reach a Meaning result. A Meaning search needs the 310 MB query encoder, which no simulator has and no test may download, so until this suite every surface a Meaning list reaches was tested below the view. `FRUS_UI_TEST_SEED_MEANING=1`, with `FRUS_UI_TEST_SEED_VOLUME` naming the fixture volume, has `UITestMeaningSeeder` stand in for the encoder and build the searcher over a match-file store of the seam's own: a folder of the temporary directory, made afresh at each such launch, holding one file made for that volume. The searcher's code, the backend, the bundled index and the bundled sign bits are the app's own. **The app's match-file store is not read or written**, so a match file the simulator's app holds for another volume cannot put a row into these lists (a far question's 800 candidates lie in 124 volumes), and a launch without the flag does nothing. The suite also launches with `-frus.semantic.autoDownloadShards <false/>`, the reader's own switch, so the app asks the network for no match file.

What it expects is a fact about the bundled artifacts, held by `UITestMeaningSeederTests` (unit target), which fails first if a regenerated bundle moves it:
- *Every question is answered as the fixture's second document* (`frus1961-63v06` d2), whose three documents with bundled vectors are the 1st, 2nd and 50th of 314,616 by Hamming distance. `testAMeaningSearchListsTheFixtureDocumentsWithTheirScores` reads UI Test Document Two, One and Three, at "Semantic match 100 percent", 32 and 3. They are three of 80 hits: the real volume has 120 documents, 80 of whose rows are among the question's 800 candidates, and the fixture holds three. So the strip above the list reads "Of the close matches, 77 aren’t listed: this device’s index doesn’t hold those documents." and "The app couldn’t rank 720 possible matches in 248 volumes." (until row 1.1's copy pass, "77 close matches are not listed: this device's index does not hold those documents." and "720 possible matches in 248 volumes could not be scored.") **Since B4 (2026-10-15)** these are EmbeddingGemma 2's bits through its score calibration; through build 50 the three read 100, 65 and 61, of 78 hits, with 722 unscored in 179 volumes.
- *A question that holds the word "afield" is answered as a document of another volume* (`frus1861` d1), none of whose 800 candidates is in the fixture volume. `testAFarQuestionOutsideAnySetListsNoFixtureDocument` asks the near question first and reads its three rows, then asks the far one and reads "No semantic matches yet", no fixture row, and "800 possible matches" in the strip. The near question comes first because an empty list alone shows nothing: a Meaning search that runs before the launch has indexed the fixture lists nothing either.
- *The same far question inside a working corpus of the fixture's documents ranks every member that has a vector.* `testAFarQuestionInsideAWorkingCorpusRanksEveryMemberWithAVector` searches the fixture's phrase in Keywords, saves the six results from More ▸ Save as Working Corpus…, applies the corpus in Filters ▸ My Working Corpora, switches to Meaning and reads Three, Two and One, each at 0 percent: the seam's sign-vector cosines, about 0.27, sit below the calibration's 0.47 offset (`UITestMeaningSeeder`'s header). Through build 50 it read Two, Three and One at 24, 24 and 16. It is the first UI test to save and to apply a working corpus.

**The control, on the tree before #1577 lane 1** (`477ee9b6` with the seeder, the launch's hook, the row's accessibility value and this suite added; iPhone 17, iOS 27.0, 2026-10-11, run twice, the second time with the seam as it landed): the first two tests passed, and the third failed with `"a question from far afield" should list 3 fixture documents`, 0 listed, with the corpus applied ("Leave this working corpus" on screen). That is lane 1's change seen on a screen: before it a Meaning search inside a set took the whole series' closest hundred and kept the members among them.

A row's score is read from its accessibility value ("Semantic match 65 percent"), which lane 3 gave it: on iPhone and iPad a result row is one accessibility element whose label was its heading, and since #1684 is the row as drawn, heading first ("UI Test Document Two, Washington, January 2, 1962, frus1961-63v06"), so the suite reads the heading as the label up to its first comma. The order is read from the rows' frames.

Measured on 2026-10-11 under iOS 27.0, each after one test run first: **iPhone 17: 3 tests, 3 passed (214 s); iPad Pro 13-inch (M5): 3 tests, 3 passed (211 s).** **On 2026-10-15 (B4's second pull request, the Mac loaded by builds):** iPad Pro 13-inch (M5), 3 of 3 passed with the new figures; iPhone 17 (`80CF0F18…`), the first two passed, and `testAFarQuestionInsideAWorkingCorpusRanksEveryMemberWithAVector` failed twice before its Meaning search, "Filters has no My Working Corpora group after 8 swipes", **and the same at `v2` `28dd78a0` without that change**, on the same simulator with the same `-only-testing`. **The cause was Search's, found the same day:** Search read Filters' volume list once, when the tab appeared, and Filters draws My Working Corpora, My Volume Scopes, By Subject and Limit to Volumes only while that list has a volume in it. Boot publishes the search service and reads which volumes the index holds afterwards, in a task of its own, so a Search tab the app opens on can read the set before boot has. Which tab a run opens on is the simulator's: the window's saved scene (`frus.selectedTab` in the app's `Library/Saved Application State`) opens on the tab the last saved state held, and `-frus.activeTab` seeds only a window with none. That iPhone's opens on Search: the app's log put the tab's `.task` on an empty set a second before boot's read began, and Filters saw the saved corpus and no volume. The iPad Pro 13-inch's opens on Collections, so Search appeared when the test tapped it, six seconds after the read had landed. The tree at #1634 (`9d247985`) failed the same way on the same iPhone that day, so the runs of 2026-10-11 passed on that day's saved scene, not on that day's code. `SearchView.reloadAvailableVolumes` now reads the list when the tab appears, when the panel opens and whenever the indexed set changes; `FilterVolumeListTests`, below, is the guard. An iPhone 17 under iOS 26.5, whose window opens on Browse, got past Filters with build 50's model and failed later: `ask` read the rows while the Meaning search that choosing Meaning runs on the field's text was being replaced (Three, Two, One, which is neither list), and the delete keys had left `content"` after the question. `submit` now empties the field with its Clear text button and waits for the list to empty. **With both, after B4's merge: iPhone 17 (`80CF0F18…`), 3 tests, 3 passed; iPad Pro 13-inch (M5) (`9AB3A0C9…`), 3 tests, 3 passed (each beside `FilterVolumeListTests`, 2026-10-15).** In an earlier run that day on the iPad, the one test run first, on the simulator just booted and with a build loading this Mac (load average 172), failed waiting thirty seconds for the Keywords | Meaning picker, which the launch draws only once it has loaded the bundled vectors; that wait is ninety seconds now. Run one test first on a simulator just booted, as for the suites above.

**`testFacetsOpensOverAMeaningList` (L151, 2026-12-17)** asks the near question, waits for its three rows, and opens Facets from the binoculars menu. On the way it requires the menu on, Facets on and without the line that says it counts every result a search found, which shows over a keyword match alone (its label and value read together; until row L169 the line read "The whole match, before any narrowing"), and *Read as* off, read at Timeline; then it reads the panel's heading, *Describing the 3 closest matches*, which says the panel describes the list. It keeps three screenshots: the list's actions bar, the open menu and the panel. **On the code before L151 it failed at the menu,** off over a Meaning list ("The Examine menu is off over a Meaning list, and Facets in it"), on the iPhone 17 (`80CF0F18…`, iOS 27.0) and on the iPad Pro 13-inch (M5) under 27.0 (`9AB3A0C9…`) and 27.2 (`6F46E6FA…`). **With L151 the suite passed whole,** 4 tests, on the iPhone 17 under 27.0 (85 s) and the iPad under 27.2 (88 s), each after the gap's test alone on the boot. On the iPad under 27.2, just booted, a run on `v2`'s code stopped earlier: the Meaning segment existed, but the tap on it computed no hit point (`{-1, -1}`), so the question went out in Keywords, listed nothing, and the test failed at its count. With a test of the suite run first on that boot, the gap's test reached the menu and failed there, as on the other two. It is a second reason to run one test first, after the picker's wait above.

**`testTheExamineMenuSaysWhatConcordanceAndFacetsRead` (row L169, 2026-12-22)** lists the fixture's documents by their phrase, in Keywords, opens the binoculars menu and reads the line under two of its items, each item's label and value together: *Every result your search found* under Facets, and *This page* under Concordance. It requires List checked and Concordance not, chooses Concordance, waits for the count of occurrences above its lines, opens the menu again and requires the checkmark moved, since each reading is a button inside the picker, for its line's sake. It keeps two screenshots of the open menu. **Under iOS 26.5 an item's label is its name alone,** though the menu draws the line, so the words are read from iOS 27 on and each item's height under every iOS: a line makes it taller than *List*, whose name stands alone. **On the code before the row's mend it failed at Facets' line,** on an iPhone 17 under iOS 27.0 (`F1AF3EDE…`) and on an iPad Pro 13-inch (M5) under 27.2 (`EF6290B5…`) ("Facets does not say what it reads: Facets"), and under 26.5 (iPhone 17, `06DCDB70…`) the two items measured 42 points, as *List* does: each line was a second text inside its label's title, which a menu drops. **With the mend,** it passed on an iPhone 17 under 27.0 and 26.5 and on an iPad Pro 13-inch (M5) under 27.2: *Concordance*'s item measured 60 points and Facets', whose line takes two lines of type, 78 on the iPhone, and 54 and 72 on the iPad.

**A new installation's first launch fails it (row L185, 2026-12-28).** The while-indexing guide opens over Search on that launch, so the tap on the field computes no hit point (`{-1, -1}`), and the typing finds no keyboard focus. It was seen on the iPhone 17 and on the iPad Pro 13-inch (M5) under 27.0, where a script had removed the app after its warm-up run. With the app removed before that run instead, so that `testAppLaunches` was the first launch (6.9 s and 7.4 s), it passed on both (26 s and 27 s). Row L184 saw the guide outlast a warm-up launch of under six seconds, so leaving the app installed is surer.

**What the percentages mean (row L172, the owner's answer 744).** Three of the suite's tests read the line a Meaning list opens with, `search.meaning.scoreNote`, whose words are `SemanticScoreCopy`'s. `testAMeaningSearchListsTheFixtureDocumentsWithTheirScores` requires both sentences over the near question's three rows, above the first of them. `testAFarQuestionOutsideAnySetListsNoFixtureDocument`, a control, requires no such line, since its list is empty. `testAFarQuestionInsideAWorkingCorpusRanksEveryMemberWithAVector` requires the first sentence alone, since the two ranges are the whole series' and a set's best match can stand below both. The first and the third keep a screenshot. **With the old behavior put back** in a build of `62c062c25` (iPhone 17, iOS 27.0, 2026-12-23) the first and the third fail, each at "The list doesn't say what its percentages mean". **With the row,** at `fa459efe9` (2026-12-23), each device alone under the heavy-job lock: **iPhone 17 (`76597BF9…`, iOS 27.0): 5 tests, 5 passed (152 s); iPad Pro 13-inch (M5) (`371BE5E0…`, iPadOS 27.2): 5 tests, 5 passed (170 s).**
```bash
xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.0" \
  -only-testing FRUSExplorerUITests/MeaningResultsSeamTests \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 600
```

**`FilterVolumeListTests` (2026-10-15, in `MeaningResultsSeamTests.swift`) runs on any iPhone or iPad, and nothing skips.** It guards Search's Filters volume list (`SearchViewModel.availableVolumes`), which gates My Working Corpora, My Volume Scopes, By Subject and Limit to Volumes, and which Search read only when the tab appeared until 2026-10-15 (the `MeaningResultsSeamTests` entry above has the finding). The defect needs a volume indexed after the Search tab first appears. `MeaningResultsSeamTests` meets that only where the window opens on Search and boot's read of the index loses the race; this suite makes it certain with two of `UITestBrowseSeams`' seams. `FRUS_UI_TEST_COLD_SEEDED_VOLUME` un-indexes the fixture at launch, and `FRUS_UI_TEST_FINISH_SEEDED_DOWNLOAD_ON_SIGNAL` finishes its download when the test, on Search, posts the signal; the app's own post-download closure then indexes it, as after any download. The test reads Filters ▸ Limit to Volumes ▸ Volumes before the signal, for the premise (the fixture's row, "Kennedy-Khrushchev", is not there), and again once a keyword search for the fixture's phrase lists its documents (the row is there). A simulator that holds other indexed volumes draws Volumes from the start, so the test looks for the fixture's own row; where none is indexed, the Person header with no Volumes row above it is the answer.

Measured on 2026-10-15 under iOS 27.0. **On the code before the fix it failed at its last assertion on both devices**, with the volume indexed and its documents listed: iPhone 17 (`80CF0F18…`, 84 s), whose app logged the list at 0 volumes after the index had marked the fixture, and iPad Pro 13-inch (M5) (`9AB3A0C9…`, 114 s), whose list stayed at the two other volumes it holds. **With the fix: iPhone 17, 1 test, 1 passed (103 s); iPad Pro 13-inch (M5), 1 test, 1 passed (107 s).** Measured again on 2026-12-23, with Document Type a menu on the iPhone (row L170, at `4b27ee12b`): iPhone 17 under iOS 27.0, 1 passed (27 s); iPad Pro 13-inch (M5) (`6F46E6FA…`) under 27.2, 1 passed (26 s).
```bash
xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/FilterVolumeListTests \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 600
```

**`FilterSheetDoneTests` (#1918, IPS-1, in `MeaningResultsSeamTests.swift`) runs on an iPhone and an iPad, and nothing
skips.** It guards what closing Filters does to the search on screen: `SearchViewModel.filterSheetClosed()` runs it
again when its parameters changed while the sheet was open, and `FilterSheetDismissalTests` (unit) holds that rule. The
fixture is the spoken-row volume (`FRUS_UI_TEST_SEED_SPOKEN_VOLUME`, which `SearchResultVoiceOverTests`' entry
describes): a keyword search for "xylograph" lists three rows, its document, its editorial note and its preface. Each
test chooses Filters ▸ Document Type ▸ Editorial notes only and closes the sheet, by Done in two tests and in one by a
drag from its navigation bar to the window's foot, and requires "1 result" and the note's row alone. The second test
then chooses Clear and Done, and requires "3 results" and all three rows. **Document Type is a menu on the iPhone and three
segments on the iPad** (row L170, the owner's answer 860), and a test fails where the device shows the other. (At the
accessibility text sizes the iPhone lists the three names, which these tests don't reach.) On the
iPhone it requires the row to read *Document type, Editorial notes only* once that is chosen. **The Document Type section
is below the sheet's fold on both devices.** So the test first raises the sheet to its full height by a drag on its own
navigation bar, then swipes the app up until the control is hittable. Two ways failed on the iPad Pro 13-inch, each at "offers no
Editorial notes only segment after 8 swipes". A drag from just below the sheet's bar moved nothing in all three tests,
probably because it began on the Limit by date switch. A swipe at the app's centre, which landed at the medium sheet's
top edge, moved nothing in two of three; the recording shows eight swipes and a sheet that never moved.

Measured on 2026-11-15 under iOS 27.0, each device alone under the heavy-job lock and warmed with `testAppLaunches`:
**iPhone 17 (`80CF0F18`): 3 tests, 3 passed (405 s)**; **iPad Pro 13-inch (M5) (`9AB3A0C9`): 3 tests, 3 passed
(479 s)**. **The control** (the sheet's `onDismiss` taken out, iPhone 17): 3 tests, 3 failed, each at its first count
after the sheet closed ("the results header does not read “1 result”: the list was not searched again under the filters
the chips describe").
Measured again on 2026-12-23, with Document Type a menu on the iPhone (row L170, at `4b27ee12b`): **iPhone 17 (`80CF0F18`)
under iOS 27.0: 3 tests, 3 passed (98 s)**; **iPad Pro 13-inch (M5) (`6F46E6FA`) under 27.2: 3 tests, 3 passed (117 s)**.

**Leave the app installed** (L184, 2026-12-28). Where it has just been removed, the first launch that seeds the spoken-row volume opens the while-indexing guide over Search, and the suite's first test fails as it types: *Neither element nor any descendant has keyboard focus*. It failed so in three runs on an iPhone 17 under iOS 27.0, and the third's recording shows the guide. In that run `testAppLaunches` had gone first on the same installation, for 5.8 s, and the guide opened all the same (`VolumeAnnotationsSectionTests`' entry has the mechanism). **Where the app has been removed, let another test index this volume first.** `FilterDateRangeHandOffTests/testThePickersShowTheDaysAHandOffGave` did: that test failed at *Filters did not open*, as its own entry says it does then, and the suite after it passed, 3 of 3 (109 s).
```bash
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.0" \
  -only-testing FRUSExplorerUITests/FilterSheetDoneTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`FilterDateRangeHandOffTests` (#2013, L57, in `MeaningResultsSeamTests.swift`) runs on an iPhone and an iPad, and
nothing skips.** It guards the days of Search's date filter on iPhone and iPad after a hand-off: `SearchViewModel` reads a
day it is handed, and writes a date as a day, in the zone Filters' two pickers are in (`dateRangeTimeZone`), and the unit
suite `SearchDateFilterZoneTests` holds the rule with its zone pinned in nine zones. The search seam hands Search a keyword
search for "xylograph" between 1962-10-01 and 1962-10-31 (`FRUS_UI_TEST_SEARCH_ON_SIGNAL`, with
`FRUS_UI_TEST_SEARCH_ON_SIGNAL_DATES`) through `AppState.openSearch(_:from:)`, the route Chronology's Search in this range
takes. The test posts the search signal until the *Narrowed by* chip names the two days, since the app acts on the first
signal after its boot has armed the seam. The spoken-row volume gives Search an index. The app runs in New York's zone
(`TZ=America/New_York`), west of UTC, where the defect showed; under one build a run in Tokyo's zone showed 1 October where
New York's showed 30 September, so the key reaches the app. One test reads From and To: a compact picker draws its date
as the value of a child labelled "Date Picker" ("Oct 1, 1962"). The other taps the 5th in From's calendar, closes it, and
requires the chip to name the day From then shows. **On an iPhone the calendar opens over the sheet's navigation bar.** A
tap on the bar's title, or at the centre of the popover's dismiss region, which lies under the calendar, picks another day
(the first run picked the 12th, and its teardown the 22nd). So the test closes the calendar with a tap at From's own place,
fixed on the screen before the calendar opens: `allElementsBoundByIndex` binds an element to its place among the date
pickers, the open calendar is a date picker and takes the first place, and a coordinate on the bound element picked the
10th, the calendar's middle. For the same reason the test counts only the compact pickers, under 80 pt tall.

Measured on 2026-11-27 under iOS 27.0, each device alone under the heavy-job lock: **iPhone 17 (`80CF0F18`): 2 tests, 2
passed (95 and 35 s)**; **iPad Pro 13-inch (M5) (`9AB3A0C9`): each test alone on a fresh boot, 1 passed and 1 passed (73 and
112 s)**. **The control** (the hand-off's read, the search's two days and the chip put back in GMT, as before the fix,
iPhone 17): 2 tests, 2 failed, the first at From showing Sep 30, 1962 and the second at From showing Sep 5, 1962 under the
chip *1962-09-06 to 1962-10-31* (the chip has named its days in words since row L170): a pick keeps the time of day of the
date the picker held, there 20:00 EDT, which is the next day in GMT. **On the iPad, run each test alone on a fresh boot.** In one run of both on one boot the first passed, and
then `backboardd` aborted in Metal as the second launched the app (`-[MTLTextureDescriptorInternal validateWithDevice:]`
under `CA::OGL::FlattenNode::retain_surface`, #1620's frames), and the test "crashed with signal kill". Each alone, booted
afresh with the app removed, passed. **On the iPhone, leave the app installed.** With the app removed, its first launch
indexed the spoken-row volume and opened the while-indexing guide over Search, and the first test failed at "Filters did
not open"; with the app left installed both passed. **On the iPad, leave it installed too** (row L170, 2026-12-23): under
iOS 27.2 the guide came up there as well, the test's tap on Filters closed it, and both tests failed in the same words.

Measured again on 2026-12-23, with the chip's days in words (row L170), the app left installed: **iPhone 17 (`80CF0F18`)
under iOS 27.0 at `f668cf8e9`: 2 tests, 2 passed (13 and 20 s)**; **iPad Pro 13-inch (M5) (`6F46E6FA`) under 27.2 at
`2db32df83`, each alone on a fresh boot: 1 passed and 1 passed (22 and 38 s)**.
```bash
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/FilterDateRangeHandOffTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`ChronologyRangeHandOffTests` and `ChronologyRangeSaveTests` (#2012, L56, in `ChronologyRangeTests.swift`) run on an
iPhone and an iPad, and nothing skips.** Both open Chronology from Browse's Analysis Tools on 1 January to 31 March 1962
over the browse fixture (`FRUS_UI_TEST_SEED_VOLUME=frus1961-63v06`, six documents dated 1 January to 1 March 1962). A
DEBUG seam names the range (`FRUS_UI_TEST_CHRONOLOGY_RANGE`, `UITestBrowseSeams.chronologyRange`), since the screen's
compact pickers are set a month at a time through their calendars and the manifest's latest year is 64 years on. On an
iPhone Chronology is a sheet over Browse, on an iPad a window. The mark that the range loaded is the range bar's *Search in
this range*, which is in the tree at every text size, where the list's first row is not at the largest.
- *The hand-offs.* `testSearchInThisRangeHandsSearchTheDaysTheScreenShows` runs the app in Tokyo's zone (`TZ=Asia/Tokyo`)
  and requires Search's *Narrowed by* chip, *Remove the Jan 1, 1962 – Mar 31, 1962 filter*, after *Search in this
  range*. (The chip has named its days in words since row L170; the control below read it as it was, with the days as
  they are stored. `SearchDateChip`, in the same file, finds it for this class and for `FilterDateRangeHandOffTests`.)
  `testSearchInThisRangeNamesTheLoadedRangeAfterThePickersMove` runs it in New York's, moves From to the 5th through its
  calendar without Show (L57's route: a tap fixed at the picker's place closes the calendar), and requires the same chip.
- *What is on screen after a hand-off* (L148). `testSearchInThisRangeBringsTheMainWindowToTheFront` and
  `testWordCloudForThisRangeBringsTheMainWindowToTheFront` run each hand-off and require its mark to be tappable,
  Search's chip for the range or the word cloud's title (`wordcloud.header.title`), and Chronology's *Search in this
  range* not. On an iPad, iPadOS refuses the close that follows the main window's activation, so Chronology's window, at
  the screen's width, stays in the element tree behind it (since L153 a narrower one closes first, at Done and at each
  hand-off: #2247, the owner's answers 664 and 666), and the tests read `isHittable`, as `AuxWindowCloseTests` does. The
  class's teardown closes Chronology only for a test that stopped before its hand-off: after one, the shared dismissal
  tapped the Done of the window behind, which XCTest gave no point on screen ("Computed hit point {-1, -1}"), to no
  effect.
- *The save.* `testTheRangeTheScreenShowsIsSavedAsAWorkingCorpus` requires Done in the bar at the default size, opens the
  toolbar's This Range menu and its *Save as Working Corpus…*, reads the question (the range, the coverage line, the kinds
  adding up to it), saves, reads the toast, waits for it to go, closes Chronology, and finds the corpus in Browse ▸
  Working Corpora by the toast's name and the question's count. The counts are read from the screen, not pinned, since a
  simulator can hold real volumes of 1962. `testTheSaveIsReachableAtTheLargestTextSize` launches at AX5
  (`UICTContentSizeCategoryAccessibilityXXXL`), keeps screenshots, and reaches the save through the bar's More.
- **The while-indexing guide.** A fresh install's first launch indexed the fixture as a queue and opened the guide over
  Browse as Analysis Tools opened, which took the menu with it (the control's first run, below). The fixture taps through
  the guide's Next and Start exploring when it opens, waiting 8 s for it at each launch.
- **Done in the bar.** With *Save as Working Corpus…* as a sixth item of its own, the bar on the iPhone 17 at the default
  size held Hide chart, Oldest first, Chart colors, Word Cloud for this range, the save and More, and More held Done and
  About Chronology (the UI's hierarchy at "Chronology has no Done"). The row gathered the range's actions into one menu,
  and the save's test holds Done in the bar.
- **On the iPad, run the save test under iOS 27.2.** Under 27.0, in five runs of five on fresh boots, `backboardd` aborted
  in Metal (`-[MTLTextureDescriptorInternal validateWithDevice:]` under `CA::OGL::FlattenNode::retain_surface`, #1620's
  frames) as Done closed Chronology's window after the save, and the test "crashed"; waiting for the toast to go first
  changed nothing. The window closes cleanly with no save, by Done or by a hand-off, so the other three pass under 27.0.
  Under 27.2 all four pass. Run each test alone on a fresh boot with the app uninstalled first: L57 found the boot, and
  L148 the uninstall (below). The toast is matched by its words and never read, since it goes by itself after 2.6 s: on
  the iPad it had gone before its label was read.
- **On the iPad, uninstall the app before each test** (L148, 2026-12-17). With the app left installed and the hand-off
  class's four tests run each alone on a fresh boot, in the class's order, the third launch opened on Chronology's
  window, its Done in the tree and no tab bar, and the test could not reach the Browse tab. The old teardown and the
  new met it alike, and the fourth test passed; L131's runs met it first. By hand on the same build, a quit and a
  reboot after each of two hand-offs, with or without an install over the app, left the third launch on the main
  window, so it comes from the runs. The cause was not found.

**The control** (the code before the fix, this row's own iPhone 17, `2D57EC59`, iOS 27.0, 2026-11-27): the pickers' test
failed at the chip, *Remove the 1962-01-05 to 1962-03-31 filter* (164 s); the Tokyo test failed first at Analysis Tools on
the fresh install (the guide), and alone on the same build at the chip, *Remove the 1961-12-31 to 1962-03-30 filter*
(135 s): #2012 seen in the app for the first time. L148's control (iPad Pro 13-inch (M5) under 27.2, `6F46E6FA`, on
2026-12-17): with the hand-offs' two `closeWindow(frontingHandOffTo:)` removed, each of its tests alone on a fresh boot
with the app uninstalled first failed at its check: Search's chip was not in the tree (69 s), and the word cloud's title
was in the tree but could not be tapped (79 s).

Measured on 2026-11-27 under iOS 27.0, with the fix, on this row's own simulators (iPhone 17 `2D57EC59`, iPad Pro
13-inch (M5) `63364553`, Windowed Apps, and `5CFBEB26` under 27.2): **iPhone 17: 4 tests, 4 passed** (the hand-offs 76
and 119 s, the save 124 s, AX5 59 s; the save again after its last steps changed, 144 s). **iPad, each test alone on a
fresh boot: under 27.2, 4 passed** (Tokyo 337 s, the pickers 201 s, AX5 151 s, the save 184 s; the save's first run on
the fresh simulator stopped in the runner, "crashed while preparing to run tests" in `XCTWaiter`'s stall handling, and
passed alone after); **under 27.0, 3 passed** (Tokyo 99 s, the pickers 133 s, AX5 119 s) **and the save test aborted
`backboardd` at Done in five runs of five**. Measured again for the hand-off class on 2026-12-17 (L148): **iPhone 17
(`80CF0F18`) under 27.0 at `4629f655`, the class in one run: 4 passed** (Tokyo 21 s, the pickers 25 s, the main
window 31 s, the word cloud 21 s); **iPad Pro 13-inch (M5) (`6F46E6FA`) under 27.2 at `bde61eb0`, each alone on a
fresh boot with the app uninstalled first: 4 passed** (Tokyo 59 s, the pickers 54 s, the main window 49 s, the word
cloud 45 s). And on 2026-12-23, with the chip's days in words (row L170): **iPhone 17 (`80CF0F18`) under 27.0 at `f668cf8e9`,
the class in one run: 4 passed** (Tokyo 23 s, the pickers 30 s, the main window 25 s, the word cloud 36 s); **iPad Pro
13-inch (M5) (`6F46E6FA`) under 27.2 at `4b27ee12b`, each alone on a fresh boot with the app uninstalled first: 4
passed** (Tokyo 40 s, the pickers 52 s, the main window 40 s, the word cloud 44 s).
```bash
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/ChronologyRangeHandOffTests -only-testing FRUSExplorerUITests/ChronologyRangeSaveTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`ChronologyFirstRangeTests` (#2047, L71, in `ChronologyRangeTests.swift`) runs on an iPhone and an iPad, and nothing
skips.** `testAnalysisToolsOpensChronologyOnTheLatestYearAndWaitsForShow` opens Chronology from Browse's Analysis Tools over
the browse fixture with L56's seam unarmed (`ChronologyRangeFixture.launch(zone:contentSizeCategory:opensOnTheRange:)`), so
the screen opens as it does for a reader: a sheet on an iPhone, and on an iPad a window, which Analysis Tools opens with
`ChronologyParameters()`, a value that names no day. It reads the two compact pickers' days as they draw them (*Dec 31,
1992*), and what the screen shows once settled: the prompt *Choose a Date Range* before a load, *No Documents* or the range
bar's *Search in this range* after one. The screen can draw its prompt before its `.task` runs, so once the prompt shows
the test gives it 8 s to start a load. It requires the prompt and no load, To on the last day of a year and From the same
day a year before: the manifest's latest year, a year back from its last day. The year is not pinned; with the bundled
manifest, whose latest volumes are `1989-92`, the pickers read 31 December 1991 to 31 December 1992.
- **A window left open at a quit is not read.** A second test, in the shown-first commit, left the window open, terminated
  and relaunched the app, and waited for the window's pickers. Under iOS 27.2 the next launch drew the app's launch screen
  with a *2 Hidden Windows · Show All Windows* pill at its foot (the run's screen recording), then the main window alone:
  the tree held Browse's texts and no picker (180 s). The window comes back only when the reader brings it from there, and
  the value it carries then is the one it was opened with, which `AnalyticsWindowValueTests.emptyChronologyRequestHandsNoRange`
  reads through a Codable round trip. The test was dropped with the fix.

**The control** (the code before the fix, the shown-first commit `222ecbf3`, 2026-11-29, one `Scripts/heavy.sh` job;
iPad Pro 13-inch (M5) `6F46E6FA` under iOS 27.2, on a fresh boot, and the shared iPhone 17 `80CF0F18` under iOS 27.0):
**iPad: failed** at its first check, *Analysis Tools opened Chronology on 1969-01-01 to 1969-12-31, loaded (No
Documents)* (118 s): #2047 seen in the app for the first time, the window loading the screen's placeholder year at once.
**iPhone: passed**, *1991-12-31 to 1992-12-31, waiting for Show* (101 s): the sheet opened so before the fix too, so the
iPad is the guard.

Measured on 2026-11-29 with the fix (`77e00cfe`, one `Scripts/heavy.sh` job, 09:47 to 10:05 UTC, the same simulators): **iPad: 1 test, 1 passed**, *1991-12-31 to 1992-12-31, waiting for Show* (137 s), and L56's Tokyo hand-off test, which opens the window through the seam the fix reads again, passed alone after it on a fresh boot (104 s); **iPhone 17: 1 test, 1 passed**, the same two days (86 s), and L56's two suites 4 of 4.
```bash
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -only-testing FRUSExplorerUITests/ChronologyFirstRangeTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`WorkingCorpusCloudUITests` (L65) runs on an iPhone and an iPad, and nothing skips.** It opens a working corpus's word
cloud three ways and reads the cloud's header: from the corpus's row menu in Settings ▸ Working Corpora
(`testACorpusRowInSettingsOpensItsWordCloud`), from its row menu in Browse ▸ Working Corpora
(`testACorpusRowInBrowseOpensItsWordCloud`), and from the toolbar of the corpus's own screen
(`testACorpusScreenOpensItsWordCloud`). The app seeds the corpus (`FRUS_UI_TEST_SEED_CORPUS=1`, `UITestCorpusSeeder`): the
browse fixture's `d1`, `d2` and `d3` (`FRUS_UI_TEST_SEED_VOLUME=frus1961-63v06`) and one document in a volume no manifest
holds, `frus-uitest-absent/d1`, so once the fixture is indexed the corpus's sentence reads *3 of 4 documents indexed on
this device*, whatever real volumes the simulator holds besides.
- **Waiting for the index.** *Word Cloud* is disabled while none of a corpus's documents is indexed, and the fixture is
  indexed as the app boots, so every test first opens Settings ▸ Working Corpora and waits for the row to read *3 of 4*.
- **The cloud's own line.** The row under the sheet can carry the same sentence, so the header's title and coverage are
  read by identifier (`wordcloud.header.title`, `wordcloud.header.coverage`).
- **On the iPad the screen's Word Cloud is in More.** The corpus's screen shares its bar with Browse's own items, and on the
  iPad Pro 13-inch (M5) the bar folds *Word Cloud* into its overflow, More (the first run's failure, *The corpus's screen
  has no Word Cloud*, listed `More` among the bar's buttons). The test looks in the bar and then in More.
- **A chart and a search kept to the corpus (row L194), two tests more.** `testAChartCountsTheCorpusAndItsLinkSearchesInsideIt`
  charts *synthetic* in Corpus Analytics, chooses the corpus in the scope's menu under *Your Research*, and reads the line
  under the chips by its identifier (`analytics.countedSet`): *Counts 3 of the working corpus’s 4 documents. The other one is
  in a volume you haven’t indexed.* Then the link counts three and opens Search, and Search's *Visualize in Corpus Analytics*
  opens a chart of the same three, with nothing left in its term field.
  `testAWordOfTheCloudIsSearchedInsideTheCorpus` opens the corpus's cloud, turns to its list, since the cloud itself is one
  drawing, and takes *Search within this corpus* from the menu of the same word. Both end in Search, which reads *Inside “UI
  Test Working Corpus”* over the corpus's three documents, and lists the fixture's others once the ✕ has left the corpus.
  Every document of the fixture has the word, three in the corpus and three out of it, so a scope that was dropped on the way
  lists six. The code before the row has neither menu item, so each fails there at its menu.
- **The word is looked for as a button.** Until row L194 each row of the list had another accessibility element in its
  button's place, and `app.buttons["synthetic"]` found nothing on an iPhone SE, an iPhone 17 or an iPad Pro with the word
  on screen. So this query is also what holds the rows to being buttons.

Measured on 2026-11-29 under iOS 27.0 (the shared iPhone 17 `80CF0F18`; iPad Pro 13-inch (M5) `9AB3A0C9`, booted for the
run and shut down after): **iPhone 17: 3 tests, 3 passed** (Settings 134 s, Browse 228 s, the screen 146 s, 03:12 to
03:22 UTC). **iPad: the two rows passed** (Settings 158 s, Browse 259 s) and the screen's test failed at the bar, before
the overflow was read (186 s); with it, the screen's test passed alone on both, reaching *Word Cloud* through More on the iPad and in the bar on the iPhone (iPad 240 s, iPhone 157 s, 03:39 to 03:47 UTC). There is no control run: the suite is the row's feature, which the
code before it does not have.

Measured on 2026-12-31 with row L194's two (04:37 to 05:33 UTC): **iPhone 17 under iOS 27.0, 5 tests, 5 passed; iPad Pro 13-inch
(M5) under 27.2, 5 tests, 5 passed.** On each, four ran together (165 s and 135 s) and the chart's test alone (89 s and 91 s),
after a first run in which its last step looked for Search where an iPhone shows Browse, and on the iPad opened in a window that
`ChartStopsTests` had left in front.
```bash
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/WorkingCorpusCloudUITests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`WorkingCorpusCombineUITests` (L66) runs on an iPhone and an iPad, and nothing skips.** It combines two working corpora
in each list that lists them and reads the question before the save and the list after it: Browse ▸ Working Corpora
(`testCombineTwoCorporaInBrowse`) and Settings ▸ Working Corpora (`testCombineTwoCorporaInSettings`). The app seeds two
corpora (`FRUS_UI_TEST_SEED_CORPUS=2`, `UITestCorpusSeeder`): L65's, the browse fixture's `d1`, `d2` and `d3`
(`FRUS_UI_TEST_SEED_VOLUME=frus1961-63v06`) with `frus-uitest-absent/d1`, which no device holds, and a second over the
fixture's `d2`, `d3` and `n1`. Combined they hold five documents, each once, four of them indexed here, so the new corpus's
sentence reads *4 of 5 documents indexed on this device*, which neither source reads.
- **Documents chosen on a corpus's own page** (`testChooseDocumentsOnACorpussPage`, R14, the owner's answer 882). It opens
  the first corpus from Browse, and reads the bar's count after each step: *Select*, a touch at the far end of One's row, one
  on Three, a second on One, *Choose All* in the fixture's volume, *Choose None*. It chooses One and Three again and takes
  Actions ▸ *Save the Chosen as a Corpus…*, whose question counts *2 of 2 documents indexed on this device*. The save ends
  the choosing, so a touch at the far end of One's row then opens its document. R14 put each row of that page in a container
  of its own, and this guards what a reader touches: it passed on the code before (`1577d756`, the iPhone 17 under iOS 27.0,
  64 s) as it does after (59 s; iPad Pro 13-inch (M5) under 27.2, 77 s), from 02:13 to 02:19 UTC on 2026-12-24. The test that
  failed before is `LongListsInBrowseTests` in the unit target, which counts the rows the page builds.
- **Waiting for the index.** Each test first opens Settings ▸ Working Corpora and waits for the first corpus's row to read
  *3 of 4*, as L65's suite does: the question's coverage line reads the index.
- **Select may be in More.** *Select* is a toolbar button, and Browse's bar holds Browse's own three items beside it; the
  test looks in the bar and then in More, as L65's suite looks for the corpus screen's *Word Cloud*. The actions are in the
  bar *Select* pins over the list, which never folds.
- **What it reads.** The bar's count (`corpora.selection.count`, *2 selected*), *Combine…* in the bar's Actions
  (`corpora.selection.actions`), the question's *Combined from 2 working corpora* and coverage, its name field offering the
  rule's name (*…, combined — <stamp>*), and after Save the list: in Browse a button named for a combined corpus and *5
  documents*, with both sources still listed with their counts; in Settings the new corpus's coverage line, with the first
  corpus's still there.

**The control** (`87679075`, the suite and the second corpus on the code before L66, the iPhone 17 under iOS 27.0, 04:22 to
04:31 UTC on 2026-11-29): 2 tests, 2 failed, each at *The bar has no Select and no overflow control*, with both corpora
listed and the fixture indexed. Measured on 2026-11-29 under iOS 27.0 (the shared iPhone 17 `80CF0F18`; iPad Pro 13-inch
(M5) `9AB3A0C9`, booted for the run and shut down after), with L65's suite beside it: **iPhone 17: 2 tests, 2 passed**
(Browse 173 s, Settings 152 s; *Select* in the bar), and L65's three and Chronology's two saves passed with them (05:14 to
05:30 UTC); **iPad: 2 tests, 2 passed** (Browse 207 s, Settings 158 s; Browse's *Select* in More), with L65's three
(05:30 to 05:45 UTC). Its screenshots showed the iPad's Actions menu without the line under each action's name, which
sat inside each `Label`'s title; moved beside it, as Search's selection bar has its line, the suite passed again on both
(06:06 to 06:20 UTC: iPhone 193 s and 161 s, iPad 240 s and 164 s), and the menu matches *Combine…* by the start of its
name, which its line may follow.
```bash
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/WorkingCorpusCombineUITests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`WorkingCorpusSetsUITests` (L195) runs on an iPhone and an iPad, and nothing skips.** It drives what the row added around a
working corpus, over the browse fixture's volume (`FRUS_UI_TEST_SEED_VOLUME=frus1961-63v06`), each test in a launch of its own:
- **Out** (`testACorpusGoesOutAsAListOfCitationsAndHistoryKeepsIt`, with L65's corpus, `FRUS_UI_TEST_SEED_CORPUS=1`). *Export
  Citations* in the toolbar over the corpus's documents gives *UI Test Working Corpus.ris*, and in the menu of the corpus's row
  *UI Test Working Corpus.csv*. Each kind is read with what it's for under its name. Research ▸ History then has both under
  *Exports*. The toolbar's item can be in More on an iPad, whose bar has Browse's own items beside it.
- **In** (`testATagIsKeptAsACorpusAndASearchThatFindsNothingSaysSo`, with L77's tag and #1619's smart collection). *Save as
  Working Corpus…* in the menu of a tag's row in Research asks, saying where the documents come from and that they're kept, and
  Browse then lists the corpus. In the menu of a smart collection's row in Collections, whose saved search finds nothing, a line
  at the top of the screen says so and nothing is saved. Research lists no smart collection. **The line's plate must stand 15
  points or more from each side of the screen;** its margin is 16. XCTest gives the plate's frame, and not that of the words. The
  line wraps on an iPhone at the default text size, which is what the measure needs: on an iPhone 17 the plate stands 23 points from
  each side, and stood 9.5 before it had a margin (that one computed, with the same text in a program of a few lines, which gives
  the 23 too). An iPad's screen is too wide to wrap it, so there the measure is a control.
- **Back** (`testASearchSavedInsideACorpusOpensInsideItAgain`, with the corpus and the Meaning seam, which Search's More menu
  waits for). The fixture's phrase finds six documents, and three of them inside the corpus, which is applied in Filters. The
  search is saved there, the ✕ leaves the corpus, and the search opened from *Saved searches* is inside it again.

**Measured on 2026-12-31:** iPad Pro 13-inch (M5) under 27.2, 3 tests, 3 passed (165 s), at `6b4e59521`. iPhone 17 (`80CF0F18…`) under 27.0: *Out* and *Back* passed there (44 and 54 s), and *In* at `35e7b2193` (31 s). The first run, at `15b552e05`, failed three of the six, each by the suite's own mistake: it looked for a smart collection in Research, and on the iPad it took the first button of the first bar for *Back*, which is the project's menu.

```bash
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/WorkingCorpusSetsUITests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`SearchWithinResultsTests` (#1577 lane 4) runs on an iPhone and an iPad, and nothing skips on either.** It drives Search Within These Results end to end through lane 3's Meaning seam (`FRUS_UI_TEST_SEED_MEANING`; the `MeaningResultsSeamTests` entry above says what the seam answers and why): the near question's Meaning list of the fixture's three documents with vectors, Two, One and Three at 100, 32 and 3 percent, and the fixture's phrase, `"Synthetic UI-test content"`, which lists all six of its documents, the three with no vectors among them. Seven tests, each reading the screen and not the model:
- *Words in a Meaning list.* More ▸ Find Words in These Matches holds the three. The row that names the base reads "Searching within 3 closest matches to “…”" to VoiceOver (it shows "Within …"), the Keywords | Meaning control has gone, the field's prompt is "Words to find in these matches…", and the three stay listed until words are typed. "Two OR Three" then lists Two and Three, in the list's order, at 100 and 3 percent, under "2 of your 3 closest matches contain these words".
- *A keyword list ranked by a question.* Sort ▸ Closest to a Question… holds the six, and the near question lists Two, One and Three first at 100, 32 and 3 percent, under "6 results · 3 ranked · 3 not ranked", with the line "3 results not ranked by meaning" below the last of them and a row with no vector under the line (on a phone the list is dragged up a third to draw it).
- *Closing the row* puts back "3 closest matches", the control on Meaning, the question in the field and the three rows, with no search.
- *Words found nowhere* read "None of your 3 closest matches contains these words" and offer Back to the 3 Matches and Search the Whole Library for These Words, with no "No semantic matches yet"; Back puts the list back, and the whole library leaves the base and searches the words as keywords.
- *A recalled saved search*, a hand-off, leaves the base, and Save this search is dimmed while one is held, and says why on a line of its own (row L169).
- *Swap* (#1577 lane 7). The words `"Synthetic UI-test content" Two`, which only Two and Nested Document Two hold and no published document does, are found in one of the near question's three closest matches ("1 of your 3 closest matches contains these words"); no Swap shows before that search. Swap, read as "Swap the two searches", then lists both documents that hold the words: the row reads "Searching within 2 results for “…”", the header "2 results · 1 ranked · 1 not ranked", Two at 100 percent, and Nested Document Two, which has no vector and which the Meaning list never held, under "1 result not ranked by meaning"; the field holds the question. Swapped back, the row names the three closest matches again, the words are found in one of them, and the field holds the words.
- *Front matter in a list that a question ranks* (L184, #2371). The app is launched again with a second volume, which has a preface and no vectors (`FRUS_UI_TEST_SEED_SPOKEN_VOLUME`). The phrase `"UI test"` finds nine sections, the near question ranks them (*9 results · 3 ranked · 6 not ranked*), and Filters ▸ *Include front matter*, turned off, leaves *8 results · 3 ranked · 5 not ranked*. **The control:** 1.1.1's app, driven by the same runner on 2026-12-28, fails on both devices at *Filters offers no "Include front matter" after 8 swipes*. **Measured** the same day: iPhone 17 (iOS 27.0), 7 tests, 7 passed (194 s; this one 34 s); iPad Pro 13-inch (M5) (iOS 27.2), 7 tests, 7 passed (188 s; this one 34 s).

Two things the suite does because a run without them failed. **It waits for the Meaning engine before any More menu** (`LayerScreen.chooseFromTheMoreMenu`): the ranking command in that menu is dimmed until the launch has built the engine, and a menu whose contents change while it is open is rebuilt under the tap (measured: "Save this search opened no sheet", and at AX3 the ranking command found and then gone). **On a small screen it scrolls the More menu**, which draws only the items in view. Until the Save Search sheet's fix (2026-10-18, `SaveSearchSheetTests` below) the recalled-search test also typed a space after the sheet's name before Save, which the sheet left off until the name was edited (iPhone 17 and iPad Pro 13-inch (M5), iOS 27.0); it saves the name as offered now.

**The control** (`v2` at `632dc509` with this suite added, iPhone 17 `2CD5886D…`, iOS 27.0, 2026-10-17): 5 tests, 5 failed, each at its way in after its fixture search had listed the documents: "The More menu has no "Find Words in These Matches"" (three), "The Sort menu has no Closest to a Question…" and "The More menu has no "Rank These Results by a Question"".

Measured on 2026-10-17 under iOS 27.0 at the final code: **iPhone 17 (`2CD5886D…`): 5 tests, 5 passed (627 s); iPad Pro 13-inch (M5) (`B2FF6BBE…`): 5 tests, 5 passed (696 s)**, none skipped. A test took 90 to 227 s, the ranking the longest. On the way there the recalled-search test failed on its own, each time fixed in the test: the More menu opened before the engine booted ("Save this search opened no sheet"); a name typed over the sheet's own, which on the iPhone came out unlike the name the test then looked for ("The saved search is not listed") and on the iPad left the sheet open ("The sheet did not close", cause not seen); and Save left off because nothing edited the name ("The sheet's Save … is off", seen in the run's recording on both devices). **At the Save Search sheet's fix** (2026-10-18, the recalled-search test saving the offered name with nothing typed, each run with `SaveSearchSheetTests`): iPad Pro 13-inch (M5) (`B2FF6BBE…`), 5 tests, 5 passed, the recalled-search test in 163 s; iPhone 17 (`2CD5886D…`), 5 tests, 4 passed and 1 failed: the ranking test, at "No row names the held base", with the hierarchy taken at the failure showing the Sort menu still open and Closest to a Question… in it, so the tap on the item did not take. Run alone on the same build and simulator it passed (209 s). The recalled-search test passed in 136 s.

**With Swap** (#1577 lane 7, 2026-10-18, iOS 27.0, nothing building beside it): iPhone 17 (`EBCC150E…`), 6 tests, 6 passed (1,234 s; the Swap test 250 s), with `SearchWithinTheWholeMatchTests` 1 of 1 (152 s); its first attempt started no test ("Timed out waiting for AX loaded notification") and ran once the simulator was rebooted. iPad Pro 13-inch (M5) (`E35529EB…`), alone under the heavy-job lock after a restart: 6 tests, 6 passed (199 s; the Swap test 30 s), with `SearchWithinTheWholeMatchTests` 1 of 1 (20 s). **The control** (`v2` at `ee3b4431` with only this file's lane 7 version added, iPhone 17, iOS 27.0, 2026-10-18): the Swap test failed (51 s) at "The row offers no Swap once a search has run inside the list", after the words were found in the list, and the fit suite's L test (112 s) at "The row offers no Swap at L", after its first measurement had passed.

**With the phrase quoted once** (plan of record §6g, 2026-10-19, iOS 27.0, nothing building beside it): the two labels for the list held from the fixture's phrase read "Searching within 6 results for “Synthetic UI-test content”", the phrase's own marks no longer inside the row's, and the Swap test's label for `"Synthetic UI-test content" Two`, a phrase beside a word, keeps them. iPhone 17 (`80CF0F18…`): 6 tests, 6 passed (159 s), with `SearchWithinTheWholeMatchTests` 1 of 1 (20 s). iPad Pro 13-inch (M5) (`9AB3A0C9…`, built for it): 6 of 6 (164 s), and the whole-match test 1 of 1 (19 s). The suite had passed with the doubled form at lane 7, so the new labels fail on the code before the fix. Typed by hand into the same fixture, the phrase came out curly in the field (Smart Punctuation, which the suite's typing does not trigger), and the row quoted it once all the same.

**The line under Save this search** (row L169, 2026-12-22): with a list held, the recalled-search test reads in the dimmed item "This is off while you search within results.", in its label and value together. The line was in the code from lane 4 and no menu drew it. On the code before the row's mend the test failed there, on an iPhone 17 under iOS 27.0 (`F1AF3EDE…`) and on an iPad Pro 13-inch (M5) under 27.2 (`EF6290B5…`) ("Save this search is dimmed, and does not say why: Save this search"), and under 26.5 (iPhone 17, `06DCDB70…`) the item measured 42 points, as *Saved searches* does. The words then were the Mac's help, two sentences, of which the menu drew three lines of type and cut the rest, while the label said them whole. So the test counts the lines too, from the item's height over that of *Saved searches*, whose name stands alone: about 18 points a line at the default text size, on an iPhone and on an iPad. Under iOS 26.5 an item's label is its name alone, though the menu draws the line, so there the count is all it reads. With the two sentences it failed, on an iPhone SE (3rd generation) under 27.0 (`2946A8D2…`) ("Save this search has 3 lines of type under its name"); the owner's shorter sentence (answer 800) takes two. With it, the test passed on the SE, on an iPhone 17 under 27.0 and 26.5 and on the iPad, the item at 78 points on an iPhone and 72 on the iPad.
```bash
xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.0" \
  -only-testing FRUSExplorerUITests/SearchWithinResultsTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`SearchLayerBaseRowFitTests` (#1577 lane 4, in `SearchWithinResultsTests.swift`) is iPhone-only and wants two widths**, as `SearchActionsBarFitTests` does: an iPhone 17 (402 pt) and an iPhone SE (3rd generation) (375 pt, iOS 27). It self-skips at iPad width. The row that names a held base takes the Keywords | Meaning control's place, which ran off both edges once (#1307). At five text sizes the suite holds the six-document keyword list (More ▸ Rank These Results by a Question, the longest sentence the fixture can give the row), puts away the keyboard the hold raised (the tab shell's banner gives way to a keyboard, #1070), and requires: the row, its ✕ and the actions bar's five controls inside the window's width; the sentence ending before the ✕; the ✕ at least 44 points each way; the row under the search field's foot and above the actions bar; and the first result between the bar's foot and the banner, whose head the bar stays above. It requires the banner a reader with iCloud off sees, as `ResultSelectionBarFitTests` does (L152; that entry says why). **Since #1577 lane 7 each size measures the row a second time with Swap on it**, which the row offers once a search has run inside the held list: the near question's Meaning list, whose sentence is the longest the fixture gives the row, held, with "Two" found in it; Swap must end after the sentence and before the ✕, inside the width, 44 points tall, with a result still above the banner (`[#1577 lane 7]` lines). Lane 7 took the second measurement at L, XXXL and AX1 only: the way there passes through a plain Meaning list, whose strip at AX3 and AX5 made the top inset taller than an iPhone 17's screen (More at y −394, the list below the screen, so the near question listed nothing on screen). Since the Meaning strip's fix (#1721, 2026-10-18, the `MeaningStripFitTests` entry below) AX3 and AX5 take it too. Each accessibility size proves it took effect by the search field's height, every run prints `[#1577]` lines with the frames, and each frame is read once: a read is a query, 4 to 13 s apiece under Xcode 27.1, and reading them as needed took the first test past 10 minutes on a loaded Mac.

**What it found** (2026-10-17). At AX3 and AX5 on the iPhone 17 the top inset was taller than the screen once a list was held: the row's sentence took three lines (156 pt at AX5) where the control takes one, and over a held keyword list the Meaning strip's opening sat under the actions bar. SwiftUI centred the inset, which put the row above the screen (y −143 to 13 at AX5) and the first result below it (y 952 of 874). Capped at AX1, as the selection bar is, the row still took three lines on the iPhone SE, and at AX5 the first result started 9 pt under the banner's head. The row now draws its text at XXXL in two lines at most at the accessibility sizes, and the strip waits until a question has ranked the list.

**The control** (`v2` at `632dc509` with this suite added, iPhone 17, iOS 27.0, 2026-10-17): 5 tests, 5 failed, "The More menu has no "Rank These Results by a Question"".

Measured on 2026-10-17 under iOS 27.0 at the final code, each frame read once: **iPhone 17 (`2CD5886D…`): 5 tests, 5 passed (1,011 s); iPhone SE (3rd generation) (`0D979960…`): 5 tests, 5 passed (820 s).** From the first result's top to the banner's head there were 436, 384, 350, 272 and 133 pt on the iPhone 17 at L, XXXL, AX1, AX3 and AX5, and 271, 220, 185, 65 and 15 pt on the iPhone SE. The row was 15 pt tall at L and 47 at XXXL and above on the iPhone 17 (34 and 47 on the SE), and its ✕ 44 by 44 points (a fraction under 44 tall at AX3 and AX5 on the iPhone 17, inside the suite's half-point tolerance). A test took 139 to 228 s. Reading each frame as needed, the same tests took 355 to 512 s, and the SE's first, which launches twice, went past 600 s at a load average over 100: allow 600 s.

**With Swap** (#1577 lane 7, 2026-10-18, iOS 27.0): **iPhone 17 (`EBCC150E…`): 5 tests, 5 passed**: L, XXXL and AX1 in one run (362, 276 and 348 s), and AX3 and AX5 again once the Swap measurement was kept to the first three (168 and 204 s), since the first run's AX3 and AX5 failed on the way there, at the plain Meaning list; **iPhone SE (3rd generation) (`082FF7C0…`): 5 tests, 5 passed (213 s)**, alone under the heavy-job lock. The first measurement read lane 4's figures exactly on both. With Swap on the row there were 443, 329 and 306 pt from the first result to the banner at L, XXXL and AX1 on the iPhone 17, and 278, 165 and 141 on the iPhone SE; Swap was 57 by 44 points at L and 77 or 78 by 44 from XXXL up, and at XXXL the sentence took three lines (71 pt, where it takes two without Swap).

**At all five sizes with Swap** (the Meaning strip's fix, #1721, 2026-10-18, iOS 27.0, each run alone under the heavy-job lock, beside the three other fit suites): **iPhone 17 (`DEAE891C…`): 5 tests, 5 passed; iPhone SE (3rd generation) (`1B365EFB…`): 5 tests, 5 passed**, 44 to 53 s a test. The first measurement and the second at L, XXXL and AX1 read the figures above exactly. With Swap on the row there were 160 and 90 pt from the first result to the banner at AX3 and AX5 on the iPhone 17, and 56 and 8 on the iPhone SE, where at AX5 the result's top is a sliver above the banner, as the selection bar's is (`ResultSelectionBarFitTests`, 10 pt).

**Again at row 1.1's copy pass** (`5b3d3aea`, 2026-12-10, iOS 27.0, after `MeaningStripFitTests` on each device, since that row made the Meaning strip one row from XXXL up on an iPhone, answer 474): **iPhone 17 (`80CF0F18…`): 5 tests, 5 passed; iPhone SE (3rd generation) (`1B365EFB…`): 5 tests, 5 passed.** With Swap on the row there were 443, 329, 306, 160 and 90 pt from the first result to the banner at L, XXXL, AX1, AX3 and AX5 on the iPhone 17, and 278, 165, 141, 56 and 8 on the iPhone SE. Every one is the figure above.

**Since L152 (2026-12-18) it measures the banner a reader with iCloud off sees**, as `ResultSelectionBarFitTests` does, and fails when the banner reads otherwise. **The control** (`1147f016`, run g1, L152's iPhone SE (3rd generation) under iOS 27.0): 5 tests, 1 failed, at AX5, "The More menu has no "Rank These Results by a Question"". From the first result's top to the banner's head there were 271, 220, 154 and 34 pt at L, XXXL, AX1 and AX3, and 278, 165, 110 and 34 with Swap on the row. **With the banner's text held at AX1** (`862bdb85`, run g2, iOS 27.0): **iPhone SE: 5 tests, 5 passed; iPhone 17: 5 tests, 5 passed.** There were 271, 220, 154, 114 and 72 pt on the SE at L, XXXL, AX1, AX3 and AX5, and 278, 165, 110, 80 and 60 with Swap; on the iPhone 17, 436, 384, 319, 278 and 237, and 443, 329, 275, 163 and 142 with Swap.

**Since row L200 (2026-12-31) the sentence has to begin within 56 points of the window's edge at every size,** which is where the row's padding, its glyph at XXXL and a space put it: 51 or 52. Where the rows over the results scroll with them (the `SearchOnItsSideTests` entry below), this row is a row of the list, and a list draws a glyph that names no font at the reader's own size, past the row's cap. In L200's first run (`ce64c30c3`, iOS 27.0) every test passed, and the sentence began at 58 at AX1 with Swap, 71 and 73 at AX3, and 87 and 88 at AX5 on the SE; on the iPhone 17 at 72 at AX3 with Swap, and 86 and 88 at AX5. The glyph names its font now.

**With that mend** (`35cc00335`, iOS 27.0, 2027-01-01): **iPhone SE (3rd generation): 5 tests, 5 passed; iPhone 17: 5 tests, 5 passed.** The sentence begins at 51 or 52 from XXXL up on both, with Swap and without. From the first result's top to the banner's head there were 271, 220, 154, 110 and 80 pt at rest on the SE at L, XXXL, AX1, AX3 and AX5, and 436, 384, 319, 278 and 245 on the iPhone 17. With Swap there were 278, 165 and 118 on the SE at L, XXXL and AX1. At AX3 and AX5 the result began under the banner there, and one scroll gave it 254 and 98. The iPhone 17 had 443, 329, 275, 133 and 29 with Swap, and 314 at AX5 after a scroll.
```bash
xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone SE (3rd generation),OS=27.0" \
  -only-testing FRUSExplorerUITests/SearchLayerBaseRowFitTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`SearchOnItsSideTests` (row L200, #2365 and the owner's answer 1085, in `SearchWithinResultsTests.swift`) is iPhone-only and wants the smallest screen**: an iPhone SE (3rd generation), and an iPhone 17 beside it. It skips on an iPad, whose window has the height. It searches with the phone upright, turns it, and reads the page there, with the banner a reader with iCloud off sees.

- **Three put the phone on its side,** at L, AX3 and AX5. The choice of Keywords or Meaning can be tapped, and shares a line with the buttons. The banner is one line. After a finger has moved the page, a result has 80 points or more between the field and the banner, and a pull brings the choice back.
- **Two hold it upright,** at AX3 and AX5, where the rows over the results leave one no room either.
- **One brings a result from further down to the top** and turns the phone, turns it back, and turns it over a document. The same result is at the top each time. A list keeps its place in points, and on its side those are another result's.
- **One does that for the Concordance,** moved to the side first, and for the Timeline's list, moved down. A turn makes those anew, and the Timeline reads its dates again before it has a list to put back.
- **One turns it under the Meaning strip's sheet,** at XXXL, where the strip is one row with an ⓘ. The row is made anew, and the sheet stays up.
- **One reads where the title stands.** On its side the field takes the title's place and the title goes to the left. Upright again, it's in the middle.

**What it found.** On an iPhone SE on its side, at the standard size, 15 points were left for the list, which didn't scroll the rows away, and from XXXL up the choice was behind the field as well. An iPhone 17 showed the first heading's first line at L and nothing at AX3.

**Measured** (`35cc00335`, iOS 27.0, 2027-01-01): **iPhone SE (3rd generation): 9 tests, 9 passed (184 s); iPhone 17: 9 tests, 9 passed (180 s).** After one move at most, a result has 112, 144 and 99 points on the SE on its side at L, AX3 and AX5, and 101, 171 and 126 on the iPhone 17. Upright at AX3 and AX5 it has 246 and 141 on the SE, and 139 and 306 on the iPhone 17. **With a mend put away, the test that holds it fails** (iPhone 17, 2026-12-31): the place in the results, the Concordance's, the title in the middle, and the sheet of the Meaning strip.

**It reads any result, and its finger lets go at rest.** The first version read the first result alone, with a finger that let go in motion. At L on the SE the list ran on past that result, and the test said that nothing could be read, with two whole results on the screen (`ce64c30c3`).

**The same rule reaches three older suites.** `SearchLayerBaseRowFitTests`, `MeaningStripFitTests` and `ResultSelectionBarFitTests` had asked that a result begin above the banner, if by a point, at rest. Since row L200 what stands over the results scrolls away with them where it leaves a result no room, so the three ask for 44 points of one, at rest or after a scroll (`SearchResultRoom`), and the record says which. The rooms at rest that their entries give stand where the rows still stay.

```bash
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone SE (3rd generation),OS=27.0" \
  -only-testing FRUSExplorerUITests/SearchOnItsSideTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 300 -maximum-test-execution-time-allowance 300
```

**`SaveSearchSheetTests` (in `SearchWithinResultsTests.swift`) runs on an iPhone and an iPad, and its test must stay the launch's first Save this search.** It lists the fixture's six documents by their phrase (the `SearchWithinResultsTests` entry above says what the fixture holds), opens More ▸ Save this search, and requires the sheet's name field to hold the phrase and its Save to be on within 30 s, with nothing typed; then Save must close the sheet, and Saved searches must list a search under that name (the store is in memory under `FRUS_UI_TEST_MODE`, so the row is that launch's). One test, which never skips; the sheet is one view on both devices.

**The defect it guards** (found 2026-10-17 by `SearchWithinResultsTests`): the sheet opened with the search's words in its name field and its Save off, and Save came on only once the name was edited. More ▸ Save this search set the name and the sheet's Bool, two `@State`s of `SearchView` that its body never read, so the body did not run again, and the sheet was built from the closure made before the tap. **Measured** with a temporary probe, `Logger` lines in the command's action, `SearchView.body`, the sheet's content, its Save item and its `onAppear` (iPhone 17 `2CD5886D…`, iOS 27.0, 2026-10-18): the action set the name to the phrase and the Bool to true; no body ran after it; the sheet's content read the name as empty and its own Bool as false, and built Save disabled; `onAppear`, outside the update, read both as set; and no body ran again for 44 s, while the test's wait found Save off at each of its six checks, until its teardown tapped Cancel. The field showed the words because a binding reads the stored value; Save's `.disabled` was worked out once, from the old name. #1590's `SummarizationPromptCopyTests` guards the same shape, and like it this needs the first presentation of a launch: anything that reads the name first hides it. The fix is #1590's: the command makes a `SaveSearchRequest` (the words, and the search it saves), the screen presents `.sheet(item:)`, and `SaveSearchSheet` keeps the name as its own state. The Mac's Search window built its own sheet the same way, with the same defect (the Mac check copy at `f83acb37`, on a fresh launch: Save drawn dimmed at 1 s and 6 s, and a click on it did nothing); it presents `SaveSearchSheet` too now, with the Mac body it had.

**The control** (`v2` at `f83acb37` with this suite added, iOS 27.0, 2026-10-18): iPhone 17 (`2CD5886D…`) 1 test, 1 failed (92 s), and iPad Pro 13-inch (M5) (`B2FF6BBE…`, booted for the run) 1 test, 1 failed (221 s), both at "Save is off though the sheet offers the name". At the fix, run with `SearchWithinResultsTests`: iPhone 17, the guard passed (84 s), Save on at the wait's first check; iPad Pro 13-inch (M5), the guard passed (194 s), Save on at the wait's first check, and passed again after a reboot (189 s). The iPad's first run at the fix stalled before its first step: the app it launched stayed at about 100% of a core and never went idle ("App event loop idle notification not received") while another session's build drove the load average to about 900 and the Mac paged; that run was stopped, its app terminated, and the run above made once the load fell.
```bash
xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/SaveSearchSheetTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`SearchWithinTheWholeMatchTests` (#1577 lane 6, in `SearchWithinResultsTests.swift`) runs on an iPhone and an iPad, and nothing skips on either.** It is the one suite that reaches a list cut at its ceiling, which a question ranks whole. No fixture holds more than thirty documents one search matches, so the launch lowers the ceiling: `FRUS_UI_TEST_SEARCH_CEILING=4` (`UITestSearchCeiling`, DEBUG-only and inert without `FRUS_UI_TEST_MODE`) fetches a search with text in it at four rows, and the fixture's phrase, which all six of its documents hold (the `SearchWithinResultsTests` entry above), lists four of them, "4 loaded · 6 total". The suite waits for that header rather than for titled rows, since which four the keyword engine loads is its own. Sort ▸ Closest to a Question… holds the list, and the row must read "Searching within all 6 results for “Synthetic UI-test content”" to VoiceOver, the phrase quoted once (plan of record §6g; until 2026-10-19 it read “"Synthetic UI-test content"”, the phrase's own marks inside the row's). The near question must then rank all six, not the four loaded: "Closest 3 of 6 results · 3 not ranked", Two, One and Three at 100, 32 and 3 percent, and "1 result not ranked by meaning" over one of the list's own unranked rows, the room the ceiling of four leaves. One test.

**The control** (`v2` at `b222fcb7` with the seam and this suite added, iPhone 17, iOS 27.0, 2026-10-18): **1 test, 1 failed (141 s)**, at the row that names the base, which there reads "Searching within the first 4 of 6 results for “"Synthetic UI-test content"”": lane 4 ranked the four rows loaded.

Measured on 2026-10-18 under iOS 27.0 at the lane's last code commit (`799f9813`), run with `SearchWithinResultsTests` and nothing building beside them: **iPhone 17 (`E32250EF…`): 1 test, 1 passed (162 s); iPad Pro 13-inch (M5) (`4A953DF9…`): 1 test, 1 passed (90 s)**, and `SearchWithinResultsTests` 5 of 5 on each. At the lane's first app commit the same test had passed in 237 s and 202 s; that iPhone's first run never started its test, its runner "Timed out waiting for AX loaded notification", and after the simulator was rebooted it ran. At plan of record §6g's fix (2026-10-19), run with `SearchWithinResultsTests`: iPhone 17 (`80CF0F18…`) 1 of 1 (20 s), iPad Pro 13-inch (M5) (`9AB3A0C9…`) 1 of 1 (19 s).
```bash
xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.0" \
  -only-testing FRUSExplorerUITests/SearchWithinTheWholeMatchTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`MeaningStripFitTests` (in `MeaningResultsSeamTests.swift`) is iPhone-only and wants two widths**, as `SearchActionsBarFitTests` does: an iPhone 17 (402 pt) and an iPhone SE (3rd generation) (375 pt, iOS 27). It self-skips at iPad width. It is the suite of plain Meaning mode at five text sizes, which no suite measured at the accessibility sizes before it. Each test chooses Meaning and asks lane 3's near question (`FRUS_UI_TEST_SEED_MEANING`; the `MeaningResultsSeamTests` entry above says what the seam answers) until the Meaning strip says "Of the close matches, 77 aren’t listed" ("77 close matches are not listed" until row 1.1's copy pass), which only the run that listed the fixture's three says, puts the keyboard away, and requires: the Keywords | Meaning control and the actions bar's five controls inside the window and under the search field's foot, the bar under the control and above the banner; the strip starting under the bar and above the banner, with "Of the close matches, 77 aren’t listed" and "The app couldn’t rank 720 possible matches in 248 volumes" ("720 possible matches in 248 volumes could not be scored" until row 1.1's copy pass) in what VoiceOver reads of it; from XXXL up the strip one row with its ⓘ inside it, 44 points each way, no less (a target) and no more (the row is drawn at XXXL at most), and the row no taller than its ⓘ, and at L no ⓘ (the row at the accessibility sizes alone until row 1.1's copy pass, below); and the first result between the strip and the banner. A sixth test opens the ⓘ at AX5 and requires the sheet to hold the opening and the two disclosures as three paragraphs, one under another, the first under the sheet's navigation bar, and Done to close it. It requires the banner a reader with iCloud off sees, as `ResultSelectionBarFitTests` does (L152; that entry says why). Each accessibility size proves it took effect by the search field's height. Every frame is read from one accessibility snapshot (`XCUIElement.snapshot()`), as `TabShellBannerClearanceTests` reads its lists, and every run prints `[Meaning strip]` lines with the frames and attaches a screenshot of each screen it measured, pass or fail.

**What it found** (2026-10-18; lane 7's `SearchLayerBaseRowFitTests` had met it on the way to the row with Swap). On `v2` (`ee3b4431`), after the near question, the strip's caption is about 400 characters: the opening, "77 close matches are not listed: this device's index does not hold those documents." and "720 possible matches in 248 volumes could not be scored. Try Download Vectors for Every Volume in Settings to enable scoring." Grown with the text it made Search's top inset taller than the screen, and SwiftUI centred the inset. The strip was 126, 251, 377, 857 and 1,530 pt tall at L, XXXL, AX1, AX3 and AX5 on the iPhone 17, and 126, 274, 404, 896 and 1,785 on the iPhone SE. The control and the bar were on screen at L, XXXL and AX1 on the iPhone 17 (27 pt left above the banner at AX1) and at L and XXXL on the iPhone SE (11 pt at XXXL); at AX1 on the SE the control sat behind the search field (y 39 under a foot at 88) and the first result under the banner; at AX3 More was at y −22 on the iPhone 17 and −188 on the SE, and at AX5 at −394 and −646, with no result row in the tree.

**Three ways were measured**, each with a throwaway switch in the app at AX3 and AX5 on both iPhones, and all three passed the suite there. The room from the first result to the banner at AX5 was 15 / 135 pt (SE / iPhone 17) with the strip capped at XXXL in two lines and the whole caption in the Large Content Viewer, as `SearchLayerBaseRow` is; 22 / 147 with one 44-pt row and an ⓘ that opens the caption in a sheet; and 44 / 126 with the strip moved among the rows that scroll above the results, where it was read through a window about 37 pt tall on the SE and 120 on the iPhone 17, with the results' count scrolled out of view under it. **The Large Content Viewer could not hold the caption**: touched and held at AX5 on the iPhone 17 (the system's text size at AX5 as well), it drew the caption in a column about 170 pt wide that ran off the top and the bottom of the screen, its opening and its last sentence unreadable, and it does not scroll. The owner chose the row and the sheet (2026-10-18): `SemanticModeStrip` at the accessibility sizes, `SemanticModeStripCaptionSheet`.

**The control** (`v2` at `67a3a0b7`, the code before #1721, the strip as it was, with this suite as it now is, iOS 27.0, 2026-10-18): **iPhone 17: 6 tests, 4 failed; iPhone SE: 6 tests, 4 failed**, L and XXXL passing on both. At AX1 the iPhone 17's layout fits (27 pt above the banner) and the test fails on "The strip offers no ⓘ at AX1"; the SE's control is behind the search field (y 39.5 under a foot at 88) and its bar's top is too. At AX3 and AX5 the control and the bar's five controls are above the screen on both, and no result row is in the tree. The sixth test fails on both at "The strip offers no ⓘ at AX5".

Measured on 2026-10-18 under iOS 27.0 at the final code, each device alone under the heavy-job lock, with `SearchActionsBarFitTests`, `SearchLayerBaseRowFitTests` and `ResultSelectionBarFitTests` in the same run: **iPhone 17 (`DEAE891C…`): 6 tests, 6 passed; iPhone SE (3rd generation) (`1B365EFB…`): 6 tests, 6 passed**, 12 to 51 s a test, and the run's 23 tests 23 passed on each (592 and 580 s). From the first result's top to the banner's head there were 353, 178, 364, 286 and 147 pt on the iPhone 17 at L, XXXL, AX1, AX3 and AX5, and 188, 11, 199, 79 and 22 pt on the iPhone SE. The row was 43 or 44 pt tall at every accessibility size on both, its ⓘ 44 by 44 (a fraction under 44 tall at AX1 on the iPhone 17, inside the half-point tolerance); L and XXXL drew the strip as `v2` did, 126 and 251 pt on the iPhone 17 and 126 and 274 on the SE. In the sheet at AX5 the three paragraphs ran from y 148 to 2,043 on the iPhone 17 and from 106 to 2,188 on the SE, the opening alone 869 and 993 pt tall.

**A/B by mutation** (2026-10-18, iPhone SE, each mutation built and run alone, the file restored after each): **five of five caught**, each by the assertion written for it. The ⓘ's 44-point frame removed: "The ⓘ is under 44 points wide at AX1" (27 by 27). The caption taken out of what VoiceOver reads of the row: "the strip never said "77 close matches are not listed"", then "VoiceOver does not read…". The sheet's paragraphs joined into one: "1 is not equal to 3". The row drawn at the standard sizes too: "The strip offers its ⓘ at L, a standard size". The row's XXXL cap removed: it passed at first, since the row still left room for a result, but at AX5 its words were cut to "Meaning…", which no frame shows, and the ⓘ grew to 62 points; the suite now holds the ⓘ to 44 points and the row to its ⓘ's height, and the same mutation failed at AX3 and AX5 ("The ⓘ grew past 44 points"). A sixth, the sheet hung inside the row's cap, changed nothing: a presentation does not take the cap, and the sheet's paragraphs measured the same.

**Row 1.1's copy pass** (2026-12-10) gave the strip the owner's words. At `86d53765`, under iOS 27.0, the iPhone 17 passed 6 of 6, its strip 274 pt tall at XXXL with 155 pt between the first result and the banner. The iPhone SE passed 5: at XXXL its whole caption took 13 lines, 297 pt (y 182 to 480), and the first result started at y 494, under the banner's top at 493. 12 lines had left 11 pt there on 2026-10-18. The thirteenth line comes from the words as ruled, and Core Text, calibrated on the four strip heights measured, put the caption at 13 lines with the owner's answer 464 too. The owner chose the row from XXXL up on an iPhone (answer 474, `SemanticModeStrip.drawsRow(at:onPhone:)`), and the suite's XXXL test requires it; an iPad keeps the caption at XXXL. With the row, at `5b3d3aea` under iOS 27.0, each device alone under the heavy-job lock: **iPhone 17 (`80CF0F18…`): 6 tests, 6 passed; iPhone SE (3rd generation) (`1B365EFB…`): 6 tests, 6 passed.** At XXXL the strip was its one row, 44 pt with its ⓘ 44 by 44, and there were 398 pt from the first result to the banner on the iPhone 17 and 234 on the iPhone SE. At L, AX1, AX3 and AX5 there were 353, 364, 286 and 147 pt on the iPhone 17, and 172, 199, 79 and 22 on the iPhone SE, where the whole caption was 126 and 142 pt tall at L. `SearchLayerBaseRowFitTests` ran after it on each device: 5 tests, 5 passed, and read the figures its own entry gives.

**Since L152 (2026-12-18) it measures the banner a reader with iCloud off sees**, as `ResultSelectionBarFitTests` does, and fails when the banner reads otherwise. **The control** (`1147f016`, run g1, L152's iPhone SE (3rd generation) under iOS 27.0): 6 tests, 2 failed, both at AX5, where the strip never said "Of the close matches, 77 aren’t listed": the banner's head was at y 228, and the snapshot held no strip and no result row. From the first result's top to the banner's head there were 172, 234, 168 and 41 pt at L, XXXL, AX1 and AX3. **With the banner's text held at AX1** (`862bdb85`, run g2, iOS 27.0): **iPhone SE: 6 tests, 6 passed; iPhone 17: 6 tests, 6 passed.** There were 172, 234, 168, 128 and 73 pt on the SE at L, XXXL, AX1, AX3 and AX5, and 353, 398, 333, 292 and 251 on the iPhone 17.

**Since row L172 (2026-12-23) it also requires what the percentages mean** (the owner's answer 744), in the place each size gives it. At L the list's first row says it, between the strip and the first result: 92 pt tall on the iPhone 17 and 93 on the iPhone SE, which leaves 261 and 79 pt from the first result to the banner. From XXXL up on an iPhone the strip is one row (answer 474), and the two sentences are in what VoiceOver reads of it and in the sheet its ⓘ opens, the second of four paragraphs, after the caption's first sentence, and not in the list. By Core Text they'd have needed 342 and 583 pt at AX3 and AX5 on the iPhone 17, where 292 and 251 are free, and 190 at AX1 on the SE, where 168 are, so no result would have been on the first screen. **With the old behavior put back** in a build of `62c062c25` (iPhone 17, iOS 27.0), `testMeaningStripFitsAtStandardSize` fails at "the list doesn't say what its percentages mean at L", and `testTheWholeCaptionOpensFromTheStripAtLargestAccessibilitySize` at "The sheet does not hold the opening, what the percentages mean and the 2 disclosures as paragraphs". **With the row,** at `87c2a3d4a` under iOS 27.0 (2026-12-23), each device alone under the heavy-job lock: **iPhone 17 (`76597BF9…`): 6 tests, 6 passed; iPhone SE (3rd generation) (`05FA1FE1…`): 6 tests, 6 passed**; and at `7c77d734f` on the iPhone 17, 6 of 6 again. From the first result's top to the banner's head there were 261, 398, 333, 292 and 251 pt at L, XXXL, AX1, AX3 and AX5 on the iPhone 17, and 79, 234, 168, 128 and 73 on the SE.

**Row L200 (2026-12-31) broke the row's height, and this suite found it.** Its rows over the results scroll with them where they leave a result no room, and there the strip is a row of the list. A list draws a glyph that names no font at the reader's own size, past the row's cap: 42 points wide at AX3 and 55 at AX5. At `ce64c30c3` under iOS 27.0 the row was 60 pt tall at AX5 on both phones, and 46 at AX3 on the SE, where its words took two lines beside the glyph: "The row is taller than its ⓘ", two tests of six on the SE and one on the iPhone 17. The glyph names its font now.

**With that mend** (`35cc00335`, iOS 27.0, 2027-01-01): **iPhone SE (3rd generation): 6 tests, 6 passed; iPhone 17: 6 tests, 6 passed.** The row is 44 pt tall from XXXL up on both. From the first result's top to the banner's head there were 79, 234, 168, 124 and 42 pt at rest on the SE at L, XXXL, AX1, AX3 and AX5, with 304 at AX5 after a scroll, and 261, 398, 333, 292 and 259 on the iPhone 17.
```bash
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone SE (3rd generation),OS=27.0" \
  -only-testing FRUSExplorerUITests/MeaningStripFitTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`VolumeAnnotationsSectionTests` (the editors' annotations design, lane B) runs on an iPhone and an iPad, and nothing skips on either.** It seeds `frus1961-63v06` (`FRUS_UI_TEST_SEED_VOLUME`, the volume `BrowseNestedSectionTests` seeds), launches on Browse with `-frus.filterDownloadedOnly YES`, and walks Subseries ▸ 1961–63 ▸ Kennedy-Khrushchev to the volume's page, where it requires:
- `testTheSectionReadsTheVolumesAnnotations`: the "Editors’ Annotations" header; the People row read by VoiceOver as one sentence with the bundled file's counts, "People tagged: 120 of 120 documents; 58 people listed."; the three group headings; "Classification markings: 113 of 120 documents."; and no "Not in this volume" disclosure, since the volume carries every standard layer.
- `testRowsWrapInsideTheWindowAtTheLargestTextSize`: at AX5, the same People row inside the window. A row is one accessibility element with its children hidden, so a run cannot read whether its text is cut: the view sets no line limit, and the frame is what a run can see.

Each test keeps a screenshot of the section in the result bundle (`xcrun xcresulttool export attachments`), since no assertion reads whether the rows' symbols line up. At AX5 the list is first dragged until the People row's foot clears the banner: on an iPhone 17 the strip between the pinned breadcrumb and the banner is about 190 pt, shorter than the row, so that screenshot shows the end of the row's wrapped counts, and an iPad's shows the whole row. The Mac's half of the lane, a disclosure in the Corpus Browser's volume column, has no UI test; it was walked in the check copy.

**The walk to the page** (iPhone 17, iOS 27.0, AX5, 2026-11-06). The tab shell's "Local Only" banner covers the lower 323 pt of the screen, and in one run it covered the Subseries tile; in another the tile was clear and the first tap was lost. So each of three tries brings the tile above the banner, taps it, and waits for the 1961–63 row. Leaving the root is not the test: an iPad keeps the root on screen beside the list, and a version that waited for the root to go failed both iPad tests.

Measured on 2026-11-06 under iOS 27.0, each device alone under the heavy-job lock: at `c24f3599`, **iPhone 17 (`80CF0F18…`): 2 tests, 2 passed (20 and 37 s); iPad Pro 13-inch (M5) (`9AB3A0C9…`): 2 tests, 2 passed (19 and 18 s)**, the section's test first; at `43d4aa3d`, with the symbols in one column, the same (20 and 38 s; 22 and 18 s); and at `776b2634`, the lane's last code, **2 of 2 on each (25 and 38 s; 21 and 21 s)**. Not run against `v2`, which has no such section.
```bash
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/VolumeAnnotationsSectionTests \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300 -collect-test-diagnostics never
```

**L78 (#2121) folded the page's three described sections, and the suite holds six tests since, with a VoiceOver suite of its own.** Every UI test's launch opens a volume's page with *Editors’ Annotations*, *Tags* and *Top subjects* folded: the app forgets the three folds at a launch under `FRUS_UI_TEST_MODE` (`VolumeSectionFolds.forgetForUITest`). A launch argument cannot pin them: the argument domain outranks the app's own, so a section a test opened would still read as folded (measured with a scratch binary: `-key NO`, then `set(true)`, read back `NO`). So the suite's first two tests, and `AnnotationsAxisBrowseTests.testAVolumeRowOpensItsLayerWithTheVolumeFirst`, open the section by its header before they read its rows, and wait up to 20 s for its value to read *Expanded*. On 2026-11-30 one read of the page's tree took 4 to 6 s, and the first run's 5-s wait timed out with the section already open on the screen (the run's recording, whose last frame shows it open). The new tests:
- `testTheContentsShowWithoutAScroll`, the page shown first (decision 183): with no scroll, the fixture's compilation, the first row of its Contents, must be on the screen and above the tab shell's banner. **On the code before L78** (`00a90ab0`, through `Scripts/heavy.sh`) it failed on the iPhone 17: "The volume's contents are below the fold as its page opens" (113 s), the screenshot showing the details and Editors’ Annotations' first rows filling the screen above the banner. Folded at the list's default section spacing, the row was on the screen but ran 21 pt under the banner (row 668.7–742.3, banner from 721.7) and failed again; at the compact spacing (decision 366) it clears it.
- `testTheThreeSectionsStartFoldedAndOpen`: each header's label begins with its section's name and ends with what it holds (*13 layers*, *30 tags*, *15 subjects* for `frus1961-63v06`, which `VolumeSectionFoldsTests.seededVolumeCounts` holds to the shipped files), its value reads *Collapsed*, and nothing of the section is in the tree; a tap opens each (*Expanded*, with its People row, a *Filter by* chip or the subject caption), and a second folds it.
- `testAnOpenedSectionStaysOpenForTheNextVolume`: with every volume listed (`-frus.filterDownloadedOnly NO`), Tags is opened on the seeded volume's page, and on *Soviet Union*'s (`frus1961-63v05`), opened next and not downloaded, Tags reads *Expanded* with its chips while Editors’ Annotations reads *Collapsed*.
- `testFoldedHeadersWrapInsideTheWindowAtTheLargestTextSize` reads the three folded headers at AX5: each inside the window, named, counted and *Collapsed*, with a screenshot of each. It is apart from the rows' AX5 test, which opens Editors’ Annotations from the page's top: in one test, walked back up from the third header, the first sat under the banner, reported unhittable, and the next swipes carried it out of the tree. Its first run's screenshots showed each name and count sharing the row and breaking mid-word (*Anno-tations*, *lay-ers*); the header stands the count under the name at the accessibility sizes since. A test lifts a header above the banner before it taps it, where a tap could land on the banner.

**L180 adds a seventh, `testATagNarrowsTheSubseriesAndAnotherNarrowsItFurther`,** over the tags' rule, bar and picker, which the Mac's Corpus Browser shares since that row. With every volume listed (`-frus.filterDownloadedOnly NO`), it opens the seeded volume, the sixth of 1961–63's 27, and taps its tag *Brazil*. The subseries's page must come back with its *Add Tag Filter* row on the screen and read *Volumes (7)*. *Johnson, Lyndon B.*, chosen beside it in the picker, makes 5; Brazil's ✕ leaves 19, and *Clear All* 27. A search in the picker for *Kingman*, whose reef no volume of 1961–63 has as a tag, must say *No Results*. The counts are the shipped catalogue's.
- **What it says of the code before.** Pointed at 1867's app (`52345f89`) by the `.xctestrun` file's `UITargetAppPath`, with no second build, the walk as first written, which scrolled back up to the bar, passed on both devices: the shared code did nothing new on iPhone and iPad. As it stands now it fails there, on an iPhone 17 at the list, which opens where the reader had left it with the bar above the screen, and on an iPad Pro 13-inch at the picker, which offers Kingman Reef.
- **At the app's first launch on a simulator, the FRUS Research Guide opens by itself over the walk, and since L181 the walk closes it.** That launch indexes the seeded volume twice, once for the seeder and once in the launch's own pass. The app's queue counts both, and a queue of two opens the guide 0.6 s later (`IndexingGuideSheetModifier`), over a banner that says only *Finalizing index…*. In L180's first run on an iPad just made (2026-12-25) it opened as the walk began: the tap on Browse had landed, and the Subseries tile was under the guide at all three tries. (Until L181 this entry said that the indexing banner took that tap.) A launch before it that seeds nothing, `FRUSExplorerUITests.testAppLaunches` for one, spends the launch's own pass if it lasts until the app has recorded that pass as done (`markDateReindexComplete`), and then the guide doesn't open. One of 5.8 s didn't keep the guide away (L184, iPhone 17, 2026-12-28); after two of 6.9 s and 7.4 s the next suite passed (L185, iPhone 17 and iPad Pro 13-inch, the same day). Leaving the app installed is surer.
- **The first keyboard after an iPad starts can come and go.** On one just made, the picker's search field drew its caret for about a second and lost it, and the test failed at `typeText` ("Neither element nor any descendant has keyboard focus", L181's first run, 2026-12-28). It taps the field now until the field holds the keyboard.
- **Measured by L181** on 2026-12-28 on an iPad Pro 13-inch (M5) made for the row, iPadOS 27.2, the tag test as the app's first launch on the iPad, erased each time: **before, failed (67 s)** at the Subseries tile, the guide over it; **after, passed (89 s).** The guide can be made to come later: `FRUS_UI_TEST_HOLD_PIPELINE` holds the queue back, and it opens 0.6 s after the test's signal. At 5 s into the walk, over the list of volumes, the old walk failed (*The seeded volume’s row did not appear*) and the new one passed, as it did with the guide at 0.2 and 2.5 s.
- **The three suites that take this walk,** on L181's last code: the iPad, erased first, ran `VolumeAnnotationsSectionTests`, 7 of 7 (306 s), then `VolumeBarTitleTests`, 4 of 4 (82 s), then `VolumeSectionFoldVoiceOverTests` alone on a fresh start, 1 of 1 (77 s). The iPhone 17 under iOS 27.0 (`80CF0F18…`): 7 of 7 (274 s), 3 passed and 1 skipped (53 s), and 1 of 1 (61 s).
- **Since L186 the walk taps a row where it shows.** The line over a list of downloaded volumes alone takes about 220 pt of a subseries's page at AX5 on an iPhone 17. One swipe then left the volume's row with only its top above the *Local Only* banner. `tap()` aims at the middle of a row, which was under the banner, so the volume never opened, and both AX5 tests failed (2026-12-28). `tapWhatShows(of:in:)` brings such a row up and taps the middle of the part that shows. The iPhone 17 since, from a fresh install: 7 of 7 (306 s), then `VolumeBarTitleTests`, 3 passed and 1 skipped, and `VolumeSectionFoldVoiceOverTests` alone, 1 of 1.

`VolumeSectionFoldVoiceOverTests` (in the same file) turns VoiceOver on through iOS 27's service on the seeded volume's page and flicks forward until it has said *Top subjects*; for each header, what VoiceOver said must begin with its name and hold its count and *Collapsed*. **Run it alone, on a simulator shut down before it**, as `SearchResultVoiceOverTests`' cases; it skips below iOS 27.

**Measured** on 2026-11-30 and 2026-12-01 under iOS 27.0, each run under the heavy-job lock in the side-row loop. **iPad Pro 13-inch (M5) (`9AB3A0C9…`), at L78's last code (`9a27d171`): 6 tests, 6 passed** (the next volume 215 s, the folded headers at AX5 242, the rows at AX5 155, the contents 107, the annotations 264, the folds 310). **iPhone 17 (`80CF0F18…`): each of the six passed**, the two AX5 tests at `9a27d171` (245 and 176 s), and the other four at `73ac7896`, whose later change does nothing at the default size (the next volume 197 s, the contents 59, the annotations 224, the folds 239). `AnnotationsAxisBrowseTests.testAVolumeRowOpensItsLayerWithTheVolumeFirst` passed on the iPhone (174 s) at `73ac7896`, and on the iPad at `9a27d171` (228 s), run again alone after the run of all six lost it to a restart. `VolumeSectionFoldVoiceOverTests`, alone: **iPhone 17, 1 of 1** at `9a27d171` (125 s), on a fresh boot; **iPad Pro 13-inch (M5), 1 of 1** (112 s), run after a test that reads no speech on the same boot (`testTheContentsShowWithoutAScroll`, 89 s): its run on a fresh boot lost its one test when the runner restarted at the test's first query. What VoiceOver said of the three, from the test's attachment (the service's first 64 characters): *Editors’ Annotations , 13 layers Collapsed Button Heading Shows*…, *Tags , 30 tags Collapsed Button Heading Shows this group’s rows* and *Top subjects , 15 subjects Collapsed Button Heading Shows this g*…. A freshly booted iPad's first launch can restart the runner while it sets up its automation session, before the first test's body runs ("Restarting after unexpected exit, crash, or test timeout"); the run goes on, and that test is run again.

```bash
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/VolumeAnnotationsSectionTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600 -collect-test-diagnostics never

# alone, on a simulator shut down before it
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/VolumeSectionFoldVoiceOverTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`AnnotationsAxisBrowseTests` (the editors' annotations design, lane C) runs on an iPhone and an iPad, and nothing skips on either.** It seeds `frus1961-63v06` (`FRUS_UI_TEST_SEED_VOLUME`) and launches on Browse with `-frus.filterDownloadedOnly YES`. Every count it reads is the shipped `volume-annotations-index.json`'s, which `AnnotationsAxisTests.theShippedFile` pins as well:
- `testTheAxisOpensALayersPageAndItsVolumes` taps the root's Annotations tile in the Browse by grid (`browse.root.annotationsTile`; a full-width "Editors’ Annotations" door below the grid until 2026-11-10), requires the People tagged row to read "People tagged: 288 of 553 volumes. Standard in the volumes covering 1955 on.", opens its page, requires the drill "Volumes without it: 265 volumes", and opens it to a list whose caption begins "265 of 553 volumes. A volume counts when".
- `testAVolumeRowOpensItsLayerWithTheVolumeFirst` walks to the seeded volume's page as `VolumeAnnotationsSectionTests` does, taps its People row, requires People tagged's page and its "Volumes with it: 288 volumes" drill, and requires a row of that list to carry "You came here from this volume." with the volume's title. In id order the volume would be the list's 126th row.

Lane D added three, so the suite holds five, and one skips on an iPhone:
- `testAMatrixCellOpensItsErasVolumes`, on an iPad only (it skips on an iPhone, naming why: an iPhone's axis draws no matrix), requires the cell `annotations.cell.people.1955-1968` to read "People tagged, 1955–1968: 114 of 114 volumes" and to open a list whose caption begins "1955–1968: 114 of 114 volumes. A volume counts when".
- `testThePeopleBrowserSaysWhichVolumesTagPeople` opens the root's People row and requires the caption "People are tagged in 288 of 553 volumes. You’ll find a volume’s people here only if its editors tagged them. For the others, search for the names." (its words since row L205), over the list or in its empty state, and its "Volumes that tag people" to open People tagged's page.
- `testPersonAnalyticsSaysWhichVolumesTagPeople` opens Person Analytics from Browse's Analysis Tools menu and requires the same line. On an iPhone, where it is a sheet, its link must close the sheet and open People tagged's page in Browse; on an iPad it opens as its own window (Trends), where Browse is in another window, and the line must offer no link (the Topic-index door's rule). The test closes the iPad's window with Done, and `tearDown` dismisses any sheet left open.

**Each launch waits out the app's guide** (row L205). On a fresh install the first launch indexes the fixture, and the app opens its guide over the screen then. On 2026-12-30 it took the first test's taps on both devices, and that test failed on each.

The tests keep screenshots of the axis, People tagged's page and both lists, the only way a run shows the era strips. The Mac's half, the Corpus Browser's sidebar item and pushed page, has no UI test; it was walked in the check copy. Run it with `VolumeAnnotationsSectionTests`, whose rows lane C turned into buttons.

Measured on 2026-11-06 under iOS 27.0, each device alone under the heavy-job lock, the two suites together: at `1e42de2c`, **iPhone 17 (`80CF0F18…`): 4 tests, 4 passed (this suite's in 22 and 16 s); iPad Pro 13-inch (M5) (`9AB3A0C9…`): 4 tests, 4 passed (21 and 14 s)**; and at `2e515e11`, the lane's last code, **4 of 4 on each (this suite's in 26 and 17 s on the iPhone, 24 and 15 s on the iPad)**. With lane D's three, at `b0607989`, the two suites together: **iPhone 17: 7 tests, 6 passed, 1 skipped (the matrix); iPad Pro 13-inch (M5): 7 of 7** (Person Analytics' test in 18 and 21 s). Not run against `v2`, which has no such axis.

**Run again on 2026-11-08 at #1873's code** (Lane 0 of `Editors-Annotations-Followups-2026-11-08.md`; the two suites together, each device alone, iOS 27.0): **iPhone 17 (`80CF0F18…`): 7 tests, 6 passed, 1 skipped (the matrix); iPad Pro 13-inch (M5) (`9AB3A0C9…`): 7 of 7.** The screenshots showed the longer label *Redactions marked as not declassified* on two lines in the iPhone's axis row and volume-page row at the default size, the only label that wraps there; the iPad's matrix wraps five names by its column's width. **A brand-new simulator fails these walks on its first launch:** the seeded fixture indexes then, and the while-indexing guide opens as an eleven-page sheet over Browse (in one run it was still up two minutes later, so it did not close itself with the queue); a throwaway test paged through it with Next to *Start exploring* before the walk. The runbook's devices have the fixture indexed already, so they never show it; a new device needs one launch first, or that paging.

**Run again on 2026-11-10, after the door moved into the grid** (a half-width tile titled *Annotations*, between Editors and Archives; `v2` at `bbd1bcfb` with that change; the two suites together, each device alone, iOS 27.0): **iPhone 17 (`80CF0F18…`): 7 tests, 6 passed, 1 skipped (the matrix); iPad Pro 13-inch (M5) (`9AB3A0C9…`): 7 of 7.** `testTheAxisOpensALayersPageAndItsVolumes`, which finds the door by its identifier and taps it, took 16.4 s on the iPhone and 17.4 s on the iPad.
```bash
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.0" \
  -only-testing FRUSExplorerUITests/AnnotationsAxisBrowseTests \
  -only-testing FRUSExplorerUITests/VolumeAnnotationsSectionTests \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 300 -collect-test-diagnostics never
```

**`IndexSeeLinkTests` (Lane 2 of `Editors-Annotations-Followups-2026-11-08.md`) runs on an iPhone and an iPad, and nothing skips on either.** A back-of-volume index's "See" link, `<ref target="#in2">`, names an entry of the same index, `<item xml:id="in2">`; until Lane 2 the reader read the anchor as a document named `in2`, which no volume has, and pushed a reader that said "Failed to Load: Document 'in2' was not found in the volume." (measured at corpus `6170e4b32`: 49,799 such references in 397 volumes, every one inside the index that holds its entry, none across volumes). The suite seeds `frus1932v04`, a catalogue volume, as one document and a back-matter Index of eighty-odd entries (`UITestVolumeSeeder.prepareIndexVolumeIfRequested(in:)`, on `FRUS_UI_TEST_SEED_INDEX_VOLUME=1`; any launch that does not ask removes the file and its index rows, so the four suites that count on exactly one downloaded volume never see it), launches on Browse with `-frus.filterDownloadedOnly YES`, and walks Subseries ▸ 1932 ▸ the volume ▸ Back Matter ▸ Index into the reader. Its one test, `testASeeLinkScrollsToItsEntryWithinTheIndex`, requires the "China" link of "Aviation. *See under* China", reads the entry "China (see also …" as off the reader's frame, taps the link, and requires no "Failed to Load" page, one web view, and the entry inside the reader's frame. It needs no search model and no real volume.

What the first runs taught it (2026-11-08, each run alone under the heavy-job lock): the compilation page's control is "Read Index" (the format "Read %@"), not "Read"; the Subseries tile needs `VolumeAnnotationsSectionTests`' three-try loop under the tab shell's banner; the launch after a run that ended in the reader restores that page, so the suite taps back to Browse's root before its walk and in `tearDown`; an iPad's reader page holds three web view elements, so "nothing was pushed" compares the count with itself; and WebKit reads a list item's text with its bullet, "• China (see also …", and exposes an entry below the fold, so the entry is found by containment and its frame read before and after. **The control**, a branch of the harness commit plus the walk fix, built and run on the iPhone 17: the test failed where the defect is, "A reader opened for a document named in2". **Measured on the fix:** iPhone 17 (`80CF0F18`, iOS 27.0): 1 test, 1 passed, 41.6 s; iPad Pro 13-inch (M5) (`9AB3A0C9`, iOS 27.0): 1 of 1, 36.8 s. On each the entry read "• China (see also Sino-Japanese dispute), " about 2,450 pt below the reader's frame before the tap and inside it after (y 563 of 116–722 on the iPhone, y 1,168 of 174–1,302 on the iPad), the link it came from 1,670 and 1,044 pt above. **On the tree with v2 merged (Lane 1, #1874, 2026-11-08):** `swift test` 39 runs all passed (`FRUSCoreKitTests` 1,783); the unit target 7,919 tests, 7,882 passed, none failed, 37 skipped; `FRUSExplorerMac` built; this suite on the iPhone 17 twice, 41.2 and 41.9 s, and on the iPad Pro 13-inch (M5), 35.2 s, after one more lesson: the root's Subseries tile can sit on screen, at y 417 of 874 above the banner at 722, and be reported unhittable through twelve swipes (`TabBarNavigator` records the same under-report of `isHittable`), so the walk taps its centre by coordinate when its frame is on screen and swipes only when it is not.
```bash
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/IndexSeeLinkTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600 -collect-test-diagnostics never
```

**`VolumeDownloadFailureTests` and `VolumeDownloadFailureAnnouncementTests` (#1920, L20, HCD-3, in
`VolumeAnnotationsSectionTests.swift`) run on an iPhone and an iPad.** Both walk Browse ▸ Subseries ▸
1961–63 ▸ *Soviet Union* (`frus1961-63v05`, the subseries' one title naming the Soviet Union, which no
suite downloads) with `-frus.filterDownloadedOnly NO`, under the download seam's `fail`
(`FRUS_UI_TEST_DOWNLOADS=fail`): each attempt runs 1.5 s and then fails as with no connection, its two
retries 0.2 s and 0.4 s after, so a download fails for good about five seconds after it starts and the
page shows "Downloading…" first. **The volume must not be on the simulator**: look in the app's
container before a run, as the `VolumeRemovalTests` note on real volumes says. `VolumeDownloadFailureTests`
taps Download Volume, requires "Downloading…", then the failure's line (`volume.download.failure`,
*The download failed: no connection.*) with **Retry** (`volume.download.retry`) and no Download Volume;
Retry must bring "Downloading…" back, which shows it queued the volume again, and then the failure
again. `VolumeDownloadFailureAnnouncementTests` walks to the page with VoiceOver off, turns VoiceOver on,
and has the app start the download by a Darwin signal (`FRUS_UI_TEST_DOWNLOAD_ON_SIGNAL`, the signal
`bottsywattsy.FRUS-Explorer.uitest.start-download`), since with VoiceOver on a tap only moves its cursor;
it then reads VoiceOver's speech four times a second for twenty seconds and requires the line. **Run the
announcement test alone, on a simulator shut down before it**, as `SearchResultVoiceOverTests`' cases:
under Xcode 27.2 a test that has read speech leaves VoiceOver on. It skips below iOS 27. **On the code before
L20** (#1920) the first fails at the failure's line, and the second hears nothing of the failure. Allow 600 s a
test.

```bash
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/VolumeDownloadFailureTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600

# alone, on a simulator shut down before it
xcodebuild test \
  -project FRUSExplorer.xcodeproj \
  -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/VolumeDownloadFailureAnnouncementTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`VolumeBarTitleTests` (rows L136, L150 and L165 of the plan of record from 2026-12-12, #2261 and #2318, in `VolumeAnnotationsSectionTests.swift`) runs on an iPhone and an iPad, upright, the iPad in Windowed Apps: four tests, of which the narrow window's skips on the iPhone. The iPhone guards #2261, the iPad a control there, as its log says; both guard L150's words, in the bar (the owner's answers 614, 634, 635 and 636) and in the volume's crumb (649); and the iPad guards #2318's third line in the narrow window (L165, answer 733).** It seeds the fixture volume (`FRUS_UI_TEST_SEED_VOLUME=frus1961-63v06`), opens its page with the downloaded-only filter on, and finds the title view in the window's navigation bar by its label, the volume's whole title, which VoiceOver reads. So each test also requires that label.
- `testTheBarGivesTheTitleTwoLines` (L136): measures on one line, in the bar's font (`subheadline`, semibold, at the default size, through UIKit), the words the bar draws, the title without the series' name since L150. Where that line is wider than the title view, it requires the view to be at least one and a half lines tall, and fails as `TITLE HELD TO ONE LINE` otherwise. The log's `[#2261]` line gives the view's size, the line's height and the one line's width.
- `testTheBarLeavesOffTheSeriesName` (L150): Vision (`.accurate`, no language correction) reads the screen's picture where the title view draws, 4 points either side of its frame and 8 above and below, since the bar draws the title's lines a little taller than the frame. On the iPhone 17 the second line's ink runs 3.3 points below a frame of 30.7: a picture of the view alone cut its descenders, and Vision read *Exchanges* as *Exchandes* (L150's run 2). The bar's whole height takes in too much: on an iPad at full width the bar holds the floating tab bar above the title, whose words Vision read first (run 3). A picture of the bar, which the test cut from until L165, holds too little: in the narrow window the frame of a title of three lines begins 1.5 points above the bar's (30.5 against 32), so the cut took the top off the first line, and Vision read *1961–1963, Volume VI* as *190-3, volme v*. The words must hold none of *Foreign Relations*, failing as `SERIES' NAME DRAWN`, open with *1961–1963, Volume VI, Kennedy* and hold all of *Kennedy-Khrushchev Exchanges*, letters and digits alone compared. The log's `[L150]` line gives the view's size and the words read.
- `testTheNarrowWindowsBarLeavesOffTheSeriesName` (L150, iPad): narrows the window by its corner grip at 900 pt/s (`WindowedAppsGrip.narrow`) to its least width, 375 points, then opens the page and reads the bar as above, to the title's end since L165: the title view is 175 points wide there, where this title needs three lines even shrunk, so its end tells three lines from two. It opens the page after the narrowing because a title's frame keeps the height it had when its page opened, however the window's width then changes the lines drawn (L165): a test that resizes under an open page has to read the picture, not the frame. It skips on an iPhone, and where the window doesn't come to 100 points narrower than the screen, naming Windowed Apps (Settings ▸ Multitasking & Gestures), so read the count back. `tearDown` widens the window after each test that narrows it, since iPadOS opens a window at its last size. The bar's two tests sort first, and the two that narrow measure against the screen's width, so neither depends on the other's widening.
- `testTheCrumbLeavesOffTheSeriesName` (L150, the owner's answer 649): finds the volume's crumb in Browse's breadcrumb bar by the whole title VoiceOver reads, as the static text under the bar's title view no wider than a crumb's 220 points (`BrowserBreadcrumbBar.maxCrumbWidth`); the page's heading, by the same name, is wider. Vision reads the crumb's own picture: it must hold none of *Foreign Relations*, failing as `SERIES' NAME DRAWN`, and open with *1961–1963, Volume VI, Kennedy*. An iPad draws the breadcrumb only at a compact width (#238), so there the test first narrows the window, as the narrow window's test does. The log's `[L150]` line gives the crumb's size and the words read.

Each test keeps a picture of the screen (`XCUIScreen`'s, since the app's own takes the screen's leading points while iPadOS centres a narrowed window), and the reading tests the picture they read, of the title or the crumb.

**Measured** on 2026-12-17, each run under the heavy-job lock. **Before the fix, the test over `v2` at `fafe77b3`: iPhone 17 (`8CAEF406…`), `OS=27.0`: 1 test, 1 failed (23 s)**, the title view 258 × 18.0 points against one line of the bar's 17.9, for a title 681 points long on one line; **iPad Pro 13-inch (M5) (`0A4855C0…`), `OS=27.2`, upright: 1 test, 1 passed (14 s)**, the view 681 × 18.0, one line holding the title. **With the fix: on the iPhone, 1 test, 1 passed (13 s)**, the view 258 × 30.7, two lines; **on the iPad, 1 test, 1 passed (13 s)**, the view 681 × 31.0, a control, as its log said.

**L150's, on 2026-12-17,** each run under the heavy-job lock, on a fresh iPhone 17 (`179ECC9B…`, `OS=27.0`) and iPad Pro 13-inch (M5) (`3B59D8DF…`, `OS=27.2`), each after a warm-up pass of the first two tests, since a fresh simulator's first launch raises the while-indexing guide over Browse. **Before the fix, the suite over `v2` at `4bc5432f` (run 4): on the iPhone, 3 tests, 1 passed, 1 failed and 1 skipped (76 s)**, the title view 258 × 30.7 points and Vision reading *Foreign Relations of the United States, 1961-1963, Volume VI, Kennedy-Khrushc...*; **on the iPad, 3 tests, 1 passed and 2 failed (59 s)**, the view 681 × 31.0 at full width reading the whole title, and in the window narrowed from 1,032 to 375 points 175 × 31.0, reading *Foreign Relations of the United States, 1961-1963,...*. **With the fix: on the iPhone, 3 tests, 2 passed and 1 skipped (50 s)**, the view 258 × 30.7 and Vision reading *1961-1963, Volume VI, Kennedy- Khrushchev Exchanges*; **on the iPad, 3 tests, 3 passed (56 s)**, the view 402 × 31.0 at full width, sized to the words on one line, and 175 × 31.0 in the narrowed window, reading *1961-1963, Volume VI, Kennedy-Khrushchev Exch...*. **With the crumb's test (run 5, answer 649), before the fix, over `4bc5432f`: on the iPhone, 4 tests, 1 passed, 2 failed and 1 skipped (85 s), the crumb 217 × 14.3 points and Vision reading *Foreign Relations of the United State...*; on the iPad, 4 tests, 1 passed and 3 failed (82 s), the crumb 218 × 14.5 in the window narrowed to 375 points, reading the same. With the fix: on the iPhone, 4 tests, 3 passed and 1 skipped (66 s), the crumb 215 × 14.3 and Vision reading *1961-1963, Volume VI, Kennedy-Khr...*; on the iPad, 4 tests, 4 passed (76 s), the crumb 216 × 14.5, reading the same.**

**L165's, on 2026-12-22,** each run under the heavy-job lock, from one build of `2104cd84` with a throwaway switch between two lines and three, on L165's iPhone 17 (`ECCAF4CC…`, `OS=27.0`) and iPad Pro 13-inch (M5) (`ACF6C961…`, `OS=27.2`), each after a warm-up pass of the first test. **On two lines, the code before the fix: on the iPad, 4 tests, 2 passed and 2 failed (69 s)**, the narrow window's title view 175 × 31.0 points and Vision reading *1961-1963, Volume VI, Kennedy-Khrushchev Exch...*; the other failure is `testTheBarLeavesOffTheSeriesName`, since iPadOS opened that run's window at its last width, 375 points, though the app had been removed and installed again. **On three lines: on the iPad, 4 tests, 4 passed (71 s)**, the view 402 × 31.0 at full width and 175 × 47.0 in the narrowed window, each reading *1961-1963, Volume VI, Kennedy-Khrushchev Exchanges*, and the crumb 216 × 14.5, reading *1961-1963, Volume VI, Kennedy-Khr...*; **on the iPhone, which keeps two, 4 tests, 3 passed and 1 skipped (50 s)**, the view 258 × 30.7 and the crumb 215 × 14.3, reading what they read at L150. **The same build then ran on two more iPads of that model, under earlier versions of iPadOS, each after a warm-up: under 27.0 (`92C88708…`), 4 tests, 4 passed (73 s), and under 26.5 (`BA041CD0…`), 4 tests, 4 passed (64 s)**, each view the size it is under 27.2 and reading the same words.
```bash
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/VolumeBarTitleTests \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 600

Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -only-testing FRUSExplorerUITests/VolumeBarTitleTests \
  -test-timeouts-enabled YES -maximum-test-execution-time-allowance 600
```

**`SeriesMapsViewsTests` (row L76 of the plan of record from 2026-11-25, #2119, extended by L79, L100, L179, R14, L189 and L217) runs on an iPad, in Windowed Apps, and two iPhones: of its nine cases seven run on the iPad, where the iPhone's two skip, and eight on an iPhone, where the narrowed window's skips, so one device alone is not the guard.** It reads the bundled series maps (`series-dates.bin`, `series-links.bin`, `series-layout.bin` and `series-maps-index.json`), which draw the whole series with no volume and no index, so it seeds nothing. It launches on Browse and opens Series Maps (*Semantic Analytics* until L93) from Analysis Tools, or finds it in a window iPadOS restored; the iPad is turned to landscape first, and an iPhone upright. **Since L93 it reads each map's header** (the owner's answer 146): on *Meaning* (*Language* until L95) its title or its warning, folded or not; on *Timeline* (*Chronology* until L95) and *Cross-References* the title, and the line by its shape, *Each document is on the day the editors dated it, if that’s a single day from 1860 on.* and *Each line joins a document to another that it cites, where the citation is a link in the published volume. A citation printed without a link isn’t drawn.* (L176’s words, which give no count), with no warning, which is Meaning's alone.
- `testTheViewsBesideTheMap` (both, since L100): the window's picker, `seriesMaps.viewPicker`, segments on the iPad and a menu on an iPhone, which the case asserts first; *Timeline*, and the line under it by its shape, *The timeline draws … documents, each on the day it is dated. It leaves out ….*; *Cross-References*, and its line, *The graph draws … links between … documents. Of these links, … are in footnotes.* (both since L176); then *Administration* ▸ *John F. Kennedy*, chosen while the graph is shown, after which both lines begin *In scope:*; and back on *Meaning* (*Map* until L93, *Language* until L95), the map's own scope line (`semanticMap.scope.caption`), which on an iPhone must be as tall as its words need (L176: it was cut after three of its five lines, with height to spare in the map above it). The lines are read by their shape and not their numbers, which a release changes. Five screenshots are kept: the map, each view whole and each under Kennedy. Since L79 the case also taps the latest decade wholly on screen, two thirds along its strip and, since L137 (#2245), at its middle, 34 points under the row's top, its line being under it, and reads the day's card (`seriesMaps.dayCard`, its *Open in Chronology* among it); taps the graph's centre and reads the document's card (`seriesMaps.documentCard`) with *Cites …* and *Cited by …*; and at the end, back on *Timeline*, opens Analytics' Chronology from the day's card, found by its second date picker, as the map's window closes. A row scrolled below the strips' view is in the tree where a tap does not reach it (measured: the 1940s' row at y 866 under a view ending at 823), hence the latest decade on screen, read since L100 inside the strips' scroll and not the view, which holds the line under it too: on the iPhone SE (3rd generation) the 1870s' row reached 20 points under the scroll, passed the view's bound, and the tap landed on the line and opened nothing. Three more screenshots: each card, and Chronology. **A view is chosen by its segment, or on an iPhone its menu's item, and the case waits until the segment is selected or, from a menu, which keeps no selection XCUI reads, until the view's header shows (`seriesMaps.header.<kind>`), choosing again if a tap was lost, three times at most** (`SeriesMapsPicker.choose`, in `AnalysisToolsMenu.swift` since L100, which both suites share; the suite's own `choose` from `35f1e306`): in L79's landing set, under 27.2, the tap on *Chronology* landed as the map's regions took their colours and was lost, and *Map* stayed selected until the 90-s wait for the chronology's line ran out. The run's recording shows both, and no crash report was written. In the run after it the first tap was lost again (its screenshot 7 s before the tap shows the map still in one colour), and the second took. Of the seven runs that reached the picker, these two lost the first tap, both under 27.2; four under 27.0 and one under 27.2 took it. A passing run keeps its screenshots alone: the recording and the taps' snapshots go with a pass, so keep the log, whose `Tap "Timeline" Button` lines show a retry (`Tap "Chronology" Button` until L95).
- **On an iPhone (L100, the owner's answer 178)**, in `testTheViewsBesideTheMap`, upright: the picker is a menu (`SeriesMapsPicker.isMenu`); the day's card and the document's card each stand under their view, in the controls' place, and cover none of it, the view keeping at least `leastViewBesideACard`, 80 points, of its height (the strips' scroll, or the graph above its line; at `e559bfa1` 176.5 and 107 points on the iPhone SE (3rd generation) and 308.7 and 238.7 on the iPhone 17, where the row's first build, the cards over their views, had left the iPhone 17's timeline 64 and its graph 38); each card is laid out whole, its list no shorter than its rows up to 96 points (`assertTheCardIsWhole`), by the rows' height the app reads out over the list in a DEBUG build (`SeriesCardListHeight.rowsReadoutIdentifier`, `seriesMaps.debug.cardRows`), since the frames XCUI gives the rows ran 9 points above a list that held them whole; without the card's height first (`controlsLead`, `compactSeriesCardLeads` until L176) the case fails on both phones at the document's card, its list 26.5 points of the 78 its rows need on the SE and 72.7 of 76 on the iPhone 17 (L100's run at `e559bfa1` with that line taken out), where the day's card, of one row, is whole either way; and the controls are hidden while a card is open, so the case closes the document's card by its × before *Administration* (decision 484); a phone's *Administration* menu opens upward from its button, scrolled to its end with Lincoln nearest it and Kennedy out of sight above, so the case swipes it down until *John F. Kennedy* is in reach (`revealInAdministrationMenu`), as `SearchTipsSheetTests.scrollMenu` swipes its own (in L100's second run neither phone found Kennedy); and the document card's *Cross-Reference Graph* (`seriesMaps.documentCard.graph`) opens the document's graph in a sheet, its bar titled *Cross-References*, whose *Done* brings back the card. Until L100 the button called `openWindow` on every device, which opens nothing on a phone (`AuxWindowGate`). One more screenshot: the sheet.
- **Each map's header directly under the bar (L100, the owner's question of 2026-12-05)**, in `testTheViewsBesideTheMap` on every device: on *Meaning*, *Timeline* and *Cross-References* the space from the foot of the bar's picker, segments or a menu, to the header's content, its topmost text, image or button, is no more than `mostSpaceAboveTheHeader`, 52 points, a large title's band (`expectTheHeaderUnderTheBar`), and each map prints its line (`[SeriesMapsViewsTests] <kind>: the picker …, the header's content from …`). A navigation stack takes large titles unless told otherwise, and once its bar's principal item is set it keeps a large title's band under the bar, empty where the view gives no title; the map's stack's title is inline on iOS since L100 (`SemanticAnalyticsView`). The check measures to the header's content and not its frame, which begins at the sheet's top, under the bar, as far as the header's background reaches: measured to the frame, the check passed on the code with the band, on its first run. **Since L147 (the owner's answer 676) a header must also begin at or below the picker's foot**: the bound on the space above it alone passed a header that had risen under the bar. On `v2`'s code at `b9d77a7b`, with the check alone tightened (`e695fc95`), the cluster case's *Meaning*, its document's card shown, began 10 points above the picker's foot on the iPhone 17, under the bar's Done: the card had made the window taller than the sheet. The header is read from one snapshot (`header.snapshot()`): read element by element, a query each, its frames took 2.7 s apiece and 29 s a header on the iPhone 17, and the views case 525 s of its 600 at `bbad6b2b`.
- `testANarrowedIPadWindowLaysTheViewsOutAsAnIPhone` (iPad, L100, the owner's answer 179): the map's window, found by the window that holds its picker (a typed query, `app.windows.containing(_:identifier:)` with the picker's type, a segmented control or, as a menu, a button, since the main window is on screen beside it), is narrowed by its corner grip to its least width at 900 pt/s (`WindowedAppsGrip.drag`, `RailAtCompactWidthTests`' middle speed: a fast corner drag has crashed `backboardd`); then the picker is a menu; *Timeline*'s day's card and *Cross-References*' document's card each stand under their view, as on an iPhone; and the window, widened by its grip to the screen's right edge, offers the segments again with *Cross-References* selected, the view chosen while it was narrow (decision 480). It needs Windowed Apps (Settings ▸ Multitasking & Gestures): where the window does not narrow at all it skips, naming the setting, so read the count back; where it narrows and stays regular it fails, naming its frame, which is how L100 found the scene's default size holding it at 900 points (decision 488). `tearDown` widens a window a failure left narrow, found by its header, which it draws with a picker or none, since iPadOS opens it again at its last size. On an iPhone it skips. Four screenshots: the narrowed map, its two cards, and the window widened again.
- `testTheMapCardOpensItsClusterInBrowse` (both, row L79): the map opens revealing the first document the bundled map places in a cluster, by a seam (`FRUS_UI_TEST_SEMANTIC_MAP_FOCUS=clustered`, `UITestBrowseSeams.semanticMapFocus`, DEBUG only), as a document's rail reveals one; its card's *Show Cluster in Browse* (`semanticMap.selection.clusterInBrowse`) then opens the cluster's page in Browse (`browser.clusters.documents`). Why a seam: a tap takes the nearest document, and measured on the iPad nine taps across the map's middle all found one of the 28% between regions, whose card rightly offers no cluster. The iPhone is turned upright first, since in landscape the map's header and controls fill its height and the canvas draws no frame (*0 frames presented*). Since L147 it reads *Meaning*'s header with the document's card shown (`expectTheHeaderUnderTheBar`). Its queries are typed: on the iPad, with the map's window and the main one, an any-typed query of the whole app took 16 s a check and timed out evaluating.
- `testARangeOfDatesScopesTheThreeMaps` (both, row L179, the owner's answer 757): *Dates* (`semanticMap.scope.dates`) stands in *Administration*'s row, since an iPhone's screen has no room for one more; it opens a sheet on an iPhone and a popover on the iPad, with the rule under two pickers (`semanticMap.dates.first`, `.last`) and *Clear Dates* (`semanticMap.dates.clear`) dimmed. The case chooses October 16 and then October 28, 1962, as a reader does: the picker's button, the calendar's title, its month's wheel and its year's, and the day. After the first day the line must already read *In scope: the … dated from October 16, 1962, to …*, with *Clear Dates* where it stood. After the second it reads the line under the controls whole by its shape, *In scope: the … documents on the map dated from October 16 to 28, 1962, in … volumes. The … dated to spans that run past those days are left out.*; Timeline's line, and the 1960s' row on screen, where it opened on the 1860s; and Cross-References' line. Then *Clear Dates* takes the line away. **Why it chooses through the calendar, and why *Clear Dates* must not move:** the wheels each set a day as they stop, and an iPad closes the calendar over a popover that changes its size. On the row's first build the panel gained its line and its button at the first day set, so on the iPad the calendar closed at the month, and a reader never reached the year (2026-12-25, 03:18 UTC, a throwaway walk: *No matches found for PickerWheel* at the year). A test app of twelve cases found the cause: every case that changed the panel's size closed the calendar, and none that moved it did. The panel is one size from the start since. **Two more things it holds:** once the panel has closed, the scope control is wider with the range's name than it was with *Whole corpus*, since a popover holds the row still and cuts the name meanwhile; and a last day turned to February 1, 1963, which passes through February 1962 as the month is set before the year, leaves the first day at October 16, 1962. **It closes *Dates* on an iPad by `UITestPresentation.tapOutsidePopover(in:)`:** once a calendar has opened over the panel and closed, XCUI types the panel's own region as *Other*, and no longer as a button. **What it fails on:** on the code before L179, which has no *Dates*, the case fails there. **Measured on L179's code, on 2026-12-25:** passed on an iPhone 17 in 192 s, on an iPhone SE (3rd generation) in 185 s and on an iPad Pro 13-inch (M5) in 167 s. **Erase the iPad before each of this suite's cases:** a walk had left the map's window 90 points down the screen, and iPadOS opens a window where it last was. XCUI then gives the bar's picker in the screen's points and the header in the window's, so `testTheViewsBesideTheMap` and `testTheMapCardOpensItsClusterInBrowse` failed with *Meaning*'s header *69 points above the picker's foot*. From an erased simulator both passed on the same build, the header 21 points below it. At L189 another walk had left the window 375 points wide, an iPhone's width, and four of the five iPad cases failed, with `UIObstructionTests.testSemanticMapIsNotCompactOniPad`. Erased before each, all six passed.
- **The same test on iOS 26.5, and what it reads of the panel's words (R14, 2026-12-25).** It passes on an iPad Pro 13-inch (M5) and an iPhone 17 under 26.5 too. There a touch beside an open calendar closes *Dates* as well, where 27.2 closes the calendar alone, so `choose(month:day:year:in:)` says whether the panel stayed open and the case opens it again. A touch on *To* with *From*'s calendar open goes straight to *To*'s under 26.5; under 27.2 it closes *From*'s, and a second opens *To*'s. **Under 27.2 one touch can still close both on a busy Mac (L189):** the case failed once at *Choosing the first day closed Dates*. The recording has the calendar gone at 127.4 s, *Dates* at 127.6, and the page behind it laid out again only at 127.9, so nothing in the app had moved under the panel. The Mac's load was over 200, an erased iPad having just been started for the first time. With the same app, and the load under 60 before each start, it passed three times of three (153, 141, 139 s). So let the Mac settle after the first start of an erased iPad, and if the case fails there, read the recording's order before the app's code. **It also reads the contrast of the rule under the two pickers, at least 3.3 to 1 in light:** on L179's code the iPad draws it at 2.85 under 27.2, and the case fails there. In light alone, since `XCUIDevice.shared.appearance = .dark` changed nothing on an iPhone 17 under 27.0, where `xcrun simctl ui <id> appearance dark` does; the dark figures are in the plan's R14 record.
- `testOneKindOfSourceIsShownAlone` (both, row L217, the owner's answer 1126): *Regions* offers no menu of kinds, since its regions have their names on the map. *Color by* ▸ *Provenance* then has one beside it (`semanticMap.kinds`), which reads *All Sources*. *Presidential and Other Libraries*, by its whole name, puts the kind in the key's place (`semanticMap.kinds.key`), read by its shape, *… documents in … volumes*; the map keeps its height, and no line under the scope's row says that a scope was chosen. *Timeline*'s line and *Cross-References*' then begin *In scope:*, and *All Sources* takes the kind away. Five screenshots.
- `testOneKindOfSourceLeavesTheMapItsRoomAtTheLargestTextSize` (both, row L217, #2380): launched at the largest accessibility text size, *Meaning*'s map keeps a third of the page with *Provenance* chosen in *Color by*, and again with *Central Decimal File* alone. The menu of kinds has a line of its own at those sizes, and the case under this one has *Regions* on, which has no such menu. Where the controls are folded to their line, each choice is made in the line's sheet, and where they scroll in the page, by a drag that stays low, so that it doesn't move the map. Two screenshots, and each share printed.
- `testEveryMapHasRoomAtTheLargestTextSize` (both, R14, the owner's answer 901; L189, #2380, the owner's answer 967): launched at the largest accessibility text size, each of *Meaning*, *Timeline* and *Cross-References* keeps **a third of the page**, which is the window under its bar less the home indicator's 34 points (`expectAThirdOfThePage`). The header is one line, and so is what stands under the map (`seriesMaps.controlsLine`), on an iPhone and in an iPad's whole window. Where it isn't, the scope control, *Administration* and *Dates* must be on the screen. A touch on each line opens what it folds away: what the header says, or the three controls, each brought into reach by a swipe, with the map's own line. *Done* closes either. *Meaning*'s map is measured by an element that a DEBUG build draws as large as the map (`semanticMap.debug.surface`), *Timeline*'s by its strips' scroll, which is the view's own element where its line is folded away (`timelineStrips`), and the graph by its own frame, down to its line where that shows; each is printed (`[SeriesMapsViewsTests] <map> has … points of the page's …`). Until L189 the case asked for 80 points of map, and passed on maps that had 22 to 26% of the page of an iPhone 17. On the code before R14 it fails at *Meaning* on an iPhone 17: the header stood whole there, about 1,700 points high, and its one button, the ✕, ended 750 points above the screen. **At that size the *Analysis Tools* menu is taller than an iPhone's screen,** and an item below its foot isn't in the tree, so `AnalysisToolsMenu` swipes the menu until it is.
- `testAnIPhoneHeldSidewaysKeepsRoomForEachMap` (iPhone, L189, #2380): held sideways, at the standard text size, each map keeps a third of the page with a line over it and a line under it. A president's term is then chosen from the lower one, *John F. Kennedy* in *Administration*, whose menu opens downward from the sheet there and is swiped up to him, and the line must name him once its sheet is closed. Until L189 the header and the controls filled the height there: measured on an iPhone 17, *Meaning*'s map had none of the page, the timeline 15% and the graph 21%. So `testTheViewsBesideTheMap`, which turned the iPhone sideways for a picture and required nothing, doesn't any more.
- `testASliceKeepsItsWayBackUnderItOnAnIPhone` (iPhone, L189, #2393): a slice drawn as a reader draws one, *Axis: from here* on the card of the document the seam reveals (`FRUS_UI_TEST_SEMANTIC_MAP_FOCUS=clustered`) and *…to here* on another's, found by touching the map at up to five places until a card names another volume. *Back to the map* must then stand under the slice, in reach, with no card over it. Until L189 the axis's card stood over the slice's lower third, its years and its two volumes' names. A touch that opens a region's card, or a card of the first document's own volume, is closed and tried at the next place.
- **Moving in on a scope** (L189, the owner's answer 968), in `testARangeOfDatesScopesTheThreeMaps`: over the map a button reads *Zoom In on … of …* (`semanticMap.gathering.zoom`). A touch must bring the camera four times closer at least, by its DEBUG readout (`semanticMap.debug.camera`), and leave the button reading *Fit the Map*, which must bring the readout back to what it said. A move takes a simulator two or three seconds. The readouts over *Meaning*'s map are a view of their own for that (`StatsOverlay`): read in the page's body, they drew the whole page again at each step, and six seconds after the touch the map had come a third of the way.
- **A header that is one line at an ordinary text size** (L189): on an iPhone SE each header is, and `expectHeader` then reads the title from the line and the rest from the sheet it opens. The line is a button, and `expectTheHeaderUnderTheBar` holds its frame below the bar as well as its words, since VoiceOver outlines the frame. On the row's code before `2d2b2aa88` the views' and the cluster's cases failed on the SE at *Meaning*: its button began at 20 points and its words at 90, its VoiceOver label having been set on the line with its background.

The Mac's half has no UI test, since no UI suite runs on the Mac: it is walked in the check copy, ⌘+, ⌘− and ⌘0 on the graph among it. It fails on the code before L100 (L100's gap run, `6a739810`, the suite alone on `v2`'s code at `87a91bdc`): on the iPhone 17 at its first check, the picker, which is not there (`SeriesMapsPicker.isMenu` read nil); and on the iPad at the narrowed window, which stopped at 900 points, the scene's default width, centred, and kept its segments (decision 488). On the code without the bar's inline title (L100's gap run at `fe448d4f`, and on the iPhone 17 again at `ec57a8b2`, the header read from one snapshot) the views case fails at *Meaning*'s header: 78.7 points under the menu's foot on the iPhone 17 (27.0) and 73.0 under the segments' on the iPad Pro 13-inch (M5) (27.2), alone on a fresh boot; with it, 26.7 on the iPhone 17, 27.0 and 26.5 on the iPhone SE (3rd generation), and 21.0 and 20.5 on the iPad. Before L76 the map's window offered the map alone.

**Run each iPad case alone, on a simulator erased and booted before it, under iOS 27.2, in Windowed Apps.** A fresh 27.x simulator is in Windowed Apps; one a Full Screen Apps run left so holds SpringBoard's `SBMedusaMultitaskingEnabled` and `SBChamoisWindowingEnabled` false (`CollectionSettingsColumnTests`' entry, which runs in Full Screen Apps and gives Windowed Apps back after): read them before the run. On 2026-12-01 a run of both cases after other runs on the same boot lost the iPad's to the simulator: `backboardd` aborted in Metal (`MetalContext::create_surface_with_properties`, as in #1620) while the graph's surface was being made, and the run ended with status 65. Alone, on a fresh boot, it passed under 27.0 at L76. At L79 the same abort came twice more under 27.0, each on a fresh boot, as the map's window opened (13:52 and 15:00 UTC, `backboardd-2026-12-01-085227.ips` and `-100010.ips`, whose names give the Mac's local time, −05:00); under 27.2 (`6F46E6FA…`) both iPad cases passed, each alone on a fresh boot, with no abort, as several iPad suites already run there.

**Measured** on 2026-12-01 under iOS 27.0, each run under the heavy-job lock, at `68b99989`, on series maps made from synthetic data in the map's real row order (the tool's export on a dry run, packed by `SeriesMapsGenerator`) and bundled for those runs only: **iPhone 17 (`80CF0F18…`): 2 tests, 1 passed (51 s) and the iPad's skipped**; **iPad Pro 13-inch (M5) (`9AB3A0C9…`), the iPad's case alone on a fresh boot: 1 of 1 (152 s)**. On the files of the tool's run, at `d8032b3d`, the same day and the same way: **iPhone 17: 2 tests, 1 passed (52 s) and the iPad's skipped; iPad Pro 13-inch (M5), the iPad's case alone on a fresh boot: 1 of 1 (157 s).** At L79 (2026-12-01, on the tool's files, at `7eaf4582` with the row's change): **iPhone 17, `OS=27.0`: 3 tests, 2 passed (the map alone 69 s, the cluster 58 and 61 s on two runs) and the iPad's skipped; iPad Pro 13-inch (M5), `OS=27.2`, each case alone on a fresh boot: the views 1 of 1 (309 s), the cluster 1 of 1 (154 s).** Under 27.0 the views case passed once (262 s) and was lost once to the abort; the cluster case was lost to it once. **At L79's head, `35f1e306`, the same way: iPhone 17, `OS=27.0`: 3 tests, 2 passed (the map alone 63 s, the cluster 57 s) and the iPad's skipped; iPad Pro 13-inch (M5), `OS=27.2`, each case alone on a fresh boot: the views 1 of 1 (301 s, its first tap on *Chronology* taken on the retry), the cluster 1 of 1 (148 s).** In the landing set before it, at `91223389`, the cluster case (154 s) and the iPhone's run (51 s and 55 s) passed, and the views case lost its tap. At L95 (2026-12-03, the views named *Meaning* and *Timeline* and the headers' titles the owner's, the tree of `936f73f2`), each run under the heavy-job lock: **iPad Pro 13-inch (M5) (`6F46E6FA…`), `OS=27.2`, the views' case alone on a fresh boot: 1 of 1 (347 s)**; **iPhone 17 (`80CF0F18…`), `OS=27.0`, the iPhone's case: 1 of 1 (75 s)**. At L100 (2026-12-05, the tree of `acb52ce0`), each run under the heavy-job lock: **iPhone 17 (`80CF0F18…`), `OS=27.0`: 3 tests, 2 passed (the views 398 s, the cluster 56 s) and the narrowed window's skipped; iPhone SE (3rd generation) (`0D979960…`), `OS=27.0`: 3 tests, 2 passed (381 s, 56 s) and the narrowed window's skipped; iPad Pro 13-inch (M5) (`6F46E6FA…`), `OS=27.2`, in Windowed Apps, each case alone on a fresh boot: the views 1 of 1 (378 s), the narrowed window 1 of 1 (354 s), the cluster 1 of 1 (190 s).** At `e559bfa1` (2026-12-05), each card laid out whole, the same way: **iPhone 17: 3 tests, 2 passed (the views 410 s, the cluster 57 s) and the narrowed window's skipped; iPhone SE (3rd generation): 3 tests, 2 passed (420 s, 66 s) and the narrowed window's skipped; iPad Pro 13-inch (M5), the narrowed window alone on a fresh boot: 1 of 1 (349 s)**, its cards' lists 52 and 95 points, each as tall as its rows. At `bbad6b2b` (2026-12-05), the bar's title inline, the same way: **iPhone 17: 3 tests, 2 passed (the views 525 s, the cluster 57 s) and the narrowed window's skipped; iPhone SE (3rd generation): 3 tests, 2 passed (488 s, 66 s) and the narrowed window's skipped; iPad Pro 13-inch (M5), each case alone on a fresh boot: the views 1 of 1 (431 s), the narrowed window 1 of 1 (345 s), the cluster 1 of 1 (178 s).** At `ec57a8b2` (2026-12-05), the header read from one snapshot, the same way: **iPhone 17: 3 tests, 2 passed (the views 445 s, the cluster 53 s) and the narrowed window's skipped; iPhone SE (3rd generation): 3 tests, 2 passed (433 s, 61 s) and the narrowed window's skipped; iPad Pro 13-inch (M5), the views alone on a fresh boot: 1 of 1 (377 s).** At L137 (2026-12-18, each decade's line under its strip and the views case's tap at the strip's middle, the tree of `0ac09ed8`), each run under the heavy-job lock and each device named by its id: **iPad Pro 13-inch (M5) (`6F46E6FA…`), iOS 27.2, in Windowed Apps, each case alone on a fresh boot: the views 1 of 1 (98 s), the cluster 1 of 1 (37 s), the narrowed window 1 of 1 (67 s), its cards' lists 51.5 and 57.5 points, each as tall as its rows; iPhone 17 (`80CF0F18…`), iOS 27.0: 3 tests, 2 passed (the views 89 s, the cluster 28 s) and the narrowed window's skipped; iPhone SE (3rd generation) (`0D979960…`), iOS 27.0: 3 tests, 2 passed (98 s, 31 s) and the narrowed window's skipped.**
At L147's head, `3bcd5a8a` (2026-12-18, 08:33 to 08:50 UTC), the same way: on the iPhone 17, `testTheViewsBesideTheMap` (87.2 s) and `testTheMapCardOpensItsClusterInBrowse` (37.1 s) passed, and the narrowed iPad window's case skipped there, as it does on a phone; on the iPad, each alone on a fresh boot, 3 of 3 (86.1, 48.6 and 66.7 s).
At L189 (2026-12-29, the app as at `2d2b2aa88`, with each case whose test changed after it run again at `e87bd534d`), each run under the heavy-job lock, on simulators of the row's own: **iPhone 17, iOS 27.0: 7 tests, 6 passed (the views 90 s, the dates 182 s, the largest text size 88 s, the cluster 33 s, held sideways 76 s, the slice 57 s) and the narrowed window's skipped; iPhone SE (3rd generation), iOS 27.0: 7 tests, 6 passed (the views 101 s, the dates 165 s, the largest text size 87 s, the cluster 34 s, held sideways 71 s, the slice 57 s) and the narrowed window's skipped; iPad Pro 13-inch (M5), iOS 27.2, in Windowed Apps, each case alone on a simulator erased for it: the views 104 s, the narrowed window 82 s, the dates 139 s, the largest text size 83 s, the cluster 50 s.**
**On an iPhone, allow the views case 900 s** (#2252, L142). On the iPhone 17 it took 398, 410, 525 and 445 s at L100;
in R11's run of 2026-12-10, on a busy Mac, it ran out of its 600 at its last assertion, and the suite's three cases
then took 580 s together on a boot of their own. On the iPhone SE (3rd generation) it took 420 to 488 s, and 441 in
R11's.
```bash
# each iPad case alone, under 27.2, on a simulator of your own, erased (`xcrun simctl erase <id>`) and booted before it
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -only-testing FRUSExplorerUITests/SeriesMapsViewsTests/testTheViewsBesideTheMap \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600

Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -only-testing FRUSExplorerUITests/SeriesMapsViewsTests/testTheMapCardOpensItsClusterInBrowse \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600

Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -only-testing FRUSExplorerUITests/SeriesMapsViewsTests/testANarrowedIPadWindowLaysTheViewsOutAsAnIPhone \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600

Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/SeriesMapsViewsTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 900 -maximum-test-execution-time-allowance 900

# the iPhone SE (3rd generation) under 27.0, by its id: this Mac's is named "A5L4 iPhone SE (3rd generation)"
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,id=0D979960-6C3D-45F3-8422-2EB0727F6C9D" \
  -only-testing FRUSExplorerUITests/SeriesMapsViewsTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 900 -maximum-test-execution-time-allowance 900
```

**`ResearchRailMapsTests` (row L147 of the plan of record from 2026-12-12, #2272 and #2276) runs on an iPhone and an iPad, and nothing skips.** It seeds the fixture volume (`FRUS_UI_TEST_SEED_VOLUME`, `frus1961-63v06`, indexed as the app boots), opens its first document from Browse and opens the document's Research rail: a sheet on an iPhone, a column on an iPad. The map and Chronology open in sheets on an iPhone and in windows of their own on an iPad.
- **The three map tests** (#2272, the owner's answer 674) open *On the Map*'s menu and choose a map by its name. The menu's three items, *Meaning*, *Timeline* and *Cross-References*, must be on screen while no map's header is (`seriesMaps.header.*`), since an iPad's map window names its maps in its picker too; then the window must open on the map chosen, by its header. `testOnTheMapHoldsTheDocumentOnMeaning`: the document's card, `frus1961-63v06 · d1`, and Meaning's header beginning at or below the bar's picker (the owner's answer 676), read from one snapshot as `SeriesMapsViewsTests` reads it. `testOnTheMapHoldsTheDocumentsDayOnTheTimeline`: the day's card (`seriesMaps.dayCard`) on November 9, 1960, since the bundled series maps date the real volume's `d1`, Khrushchev's message to the President-elect, not the fixture's; then the 1960s' row whole inside the strips' scroll view, and above the day's card where the card stands over the strips' foot, as on an iPad. `testOnTheMapHoldsTheDocumentOnTheCrossReferences`: the document's card (`seriesMaps.documentCard`) naming `frus1961-63v06 · d1`.
- `testTheRailOpensChronologyOnTheDocumentsWeek` (#2276, the owner's answer 673) taps *Meanwhile* by its identifier, `researchRail.tile.chronology`, and reads Chronology's two date pickers, as `ChronologyFirstRangeTests` does. The fixture's `d1` is dated January 1, 1962 on the device, by its dateline, so Chronology must open on December 25, 1961 to January 8, 1962, loaded, with the document listed.
- **The walk to the document** closes the FRUS Research Guide's first page, which opens over Browse on a fresh install and took the Subseries tile's tap in L147's first run, and taps the tile again until the directory opens. The texts a card or the screen holds are read from one snapshot of the element that holds them (`XCUIElement.snapshot()`): read element by element, a text that went away between the count and its turn failed the test inside a failure's message, which the run recorded as *No matches found for Element at index 30*.
- **Each iPad test alone, on a simulator shut down and booted before it, with the app removed first:** iPadOS restores the map's and Chronology's windows at the next launch, over the document a test opens. A simulator made for the run is in Windowed Apps.
- **A touch on the menu's item can be lost while the menu is opening** (R14, 2026-12-25). In *Timeline*'s case on the iPad under 27.2 nothing took it: the menu stood open to the test's end, and no map opened. Alone on a fresh boot the case passed twice. The suite now touches the item again while its menu stands, three times at most, and writes to the log when once wasn't enough.
- **What it doesn't choose:** the same map twice. That matters most on the Mac, with its one Series Maps window, and the Mac has no UI suite, so a walk of a check copy is its check. L147's walk found two faults this suite couldn't see: *Timeline* chosen again only turned the Mac's window, keeping the day the reader had moved to, and the Mac's Timeline opened on the 1860s, since an animated scroll didn't run with the Mac's screen locked. Both are in the row's record.

**The control** (the code before each change, with its test alone added; each run one `Scripts/heavy.sh` job, on L147's iPhone 17 under iOS 27.0, `B52D4D09`, and its iPad Pro 13-inch (M5) under iOS 27.2, `E3CBC67D`):
- **The hold and the tile,** on `v2`'s code at `3c591656` (2026-12-18, 01:11 to 02:16 UTC, when the map tests chose their map from the window's picker): on both devices *Timeline* failed at its day, "Timeline shows no day chosen", *Cross-References* at its card, with no document chosen, and the Chronology test at the rail, "The rail has no tile that opens Chronology".
- **The scroll** (L147's finding 2), at `8c94125d` (04:27 to 04:36 UTC): on both devices the day's card named November 9, 1960, and the test failed at the 1960s' row, "its decade's row is not in view: the strips did not scroll to it".
- **The menu,** at `8b8aa814`, the tests on the menu before the menu was built (05:22 to 05:31 UTC): on the iPhone the whole suite failed, 4 of 4: each map test at the menu, *On the Map offers no menu of Meaning, Timeline, and Cross-References before Series Maps opens*, since the tile had opened the map on Meaning, and the Chronology test at the rail; on the iPad *Meaning*, alone, failed at the menu the same way.
- **The map's loader,** at `da4bc361` (06:17 to 06:30 UTC), the menu built: on both devices *Timeline* and *Cross-References* opened a window that went on saying *Loading the series maps…*, and failed at their day and their card, while *Meaning* and the Chronology test passed.
- **The rows' key,** at `9ad4648e` (06:41 to 06:49 UTC), with the scroll built and the rows keyed by position: on both devices *Timeline* named November 9, 1960, and failed at the 1960s' row, the strips still on the 1860s.

**Measured** with the fix, at `3bcd5a8a` (2026-12-18, 08:33 to 08:50 UTC): **iPhone 17: 4 tests, 4 passed** (*Meaning* 77.3 s, *Timeline* 43.9 s, *Cross-References* 41.4 s, the week 39.2 s); **iPad Pro 13-inch (M5), each alone on a fresh boot: 4 of 4** (*Meaning* 85.6 s, *Timeline* 48.2 s, *Cross-References* 76.6 s, the week 45.1 s).
```bash
# the iPhone: the whole suite, on a fresh install
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/ResearchRailMapsTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600

# the iPad: each test alone, on a simulator shut down and booted before it, the app removed first; then the same for
# testOnTheMapHoldsTheDocumentsDayOnTheTimeline, testOnTheMapHoldsTheDocumentOnTheCrossReferences and
# testTheRailOpensChronologyOnTheDocumentsWeek
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -only-testing FRUSExplorerUITests/ResearchRailMapsTests/testOnTheMapHoldsTheDocumentOnMeaning \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`ResearchRailHighlightsTests` (row L216 of the plan of record from 2026-12-26; the owner's answers 1100, 1107 and 1108) runs on an iPhone and an iPad.** On an iPhone the rail is a sheet, which closes as the page goes to a passage, and on an iPad it's a column, which stays, so one device alone is not the guard. It seeds the fixture volume with its third document in sixty paragraphs, and thirteen highlights on it (`FRUS_UI_TEST_SEED_HIGHLIGHTS`; `UITestHighlightSeeder` has what each is), opens the document from Research, where its highlights list it, and opens the rail.
- `testARowGoesToItsPassage`: the section's header counts thirteen and is folded, unfolded it has ten rows and *+3 more*, and the row of paragraph 40 brings that paragraph to the upper part of the page, by its frame in the web view. Then the row of paragraph 5 brings the page back up.
- `testARowsMenuMovesThePassageTakesItOffAndOpensItsNote`: *Teal* in the row's …, *Remove Highlight* in the menu that touching and holding the row brings, and *Open Note* on the second. A row says its color first, so its name is what shows that the passage moved.
- `testAHighlightThatNeedsReviewOpensTheReview`: *Review…* on the third, and a tap on the thirteenth, whose places run past the text's end, each to the sheet that a highlight can be confirmed in.
- `testASwipeTakesAHighlightOff`: a row in a scroll view can swipe since iOS 27, and the test skips below it. The finger is drawn across the row, which may take nothing off by itself. The swipe's button is hidden from VoiceOver, which has the removal among the row's actions, so the test taps where it stands. **The iPhone's run is the guard against a full swipe that removes by itself:** with one allowed (`allowsFullSwipe`) it fails there, where the finger goes 340 of the row's 402 points, and it passed on the iPad, where it goes 218 of 280. Without the rail's `swipeActionsContainer()` the row swiped all the same in iOS 27.0, so no test here guards that line.

A launch folds the section again, since the setting outlives a launch and the store doesn't. What VoiceOver says of a row and where it goes is no part of the suite. It was listened to, and L216's record has it.

**Measured on January 1, 2027,** each time after the app was removed: at `b3db6eeb9`, 4 of 4 on an iPhone 17 under iOS 27.0 (127 s) and 4 of 4 on an iPad Pro 13-inch (M5) under 27.2 (100 s). The swipe's test as it is now, at `63748b539`: 1 of 1 on each. In its first run the suite gave up on *+3 more*, which stands 113 points above an iPhone 17's foot at the rail's end, in plain sight: it scrolled until a row stood above 85% of the screen's height.
```bash
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/ResearchRailHighlightsTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600

Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -only-testing FRUSExplorerUITests/ResearchRailHighlightsTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`SemanticMapReaderSetScopeTests` (row L77 of the plan of record from 2026-11-25, #2120, extended by L80, decision 376, L81, decision 383, and L100, decision 479) runs on an iPad and an iPhone, and never skips.** It is in `WorkingCorpusCloudUITests.swift`, and had no entry here until L80. It seeds one tag (`UITestTagSeeder`, `FRUS_UI_TEST_SEED_TAG`): `d1` and `d2` of the fixture volume (`FRUS_UI_TEST_SEED_VOLUME`, `frus1961-63v06`, indexed as the app boots), `d5` of `frus1969-76v12`, which must not be indexed on the simulator, and a key in a volume in no manifest. It opens Semantic Analytics from Browse's Analysis Tools, or finds the window iPadOS restored, and chooses the tag from *Your Research* ▸ *Tag*.
- **The line under the controls** (L77), waited for whole, since it follows the device's indexed volumes: *In scope: the tag’s 3 documents on the map, in 2 volumes. One of them is in a volume not indexed on this device, so a word cloud does not count it. One of its documents has no point on the map.* Then the scope chip's *Whole corpus* leaves the tag, and the line goes.
- **The set's frame** (L80). No element of the Metal surface says where the camera looks, so a DEBUG build draws a readout under the map's frame counter, *camera x, y · half-extent* (`semanticMap.debug.camera`), and one at the graph's top trailing corner (`seriesMaps.debug.graphCamera`). The map opens on its whole grid (*· 30000*); the tag brings the half-extent under a third of it, read once two readings a second apart agree, since a frame travels for 0.6 s. *Cross-References*, chosen by its segment on an iPad or its menu's item on an iPhone, and chosen again if a tap is lost (`SeriesMapsPicker`, which `SeriesMapsViewsTests` shares), frames the tag in the graph's own layout, on an iPhone too since L100, and back on *Meaning* (*Map* until L93, *Language* until L95) the map's frame is as it was. After *Whole corpus* the map's readout is unchanged: leaving the set leaves the camera (decision 379). The numbers a release's layout moves are not pinned, only that the frame closes in and that leaving the tag does not move it.
- **The markers** (L81, decision 383). A scope of a hundred documents on the map or fewer draws each as a ringed marker, and each view's DEBUG readout says how many it marks, under its camera's (`semanticMap.debug.markers`, `seriesMaps.debug.graphMarkers`): *3 marked* for the tag on the map and on the graph, and *0 marked* on the map once *Whole corpus* has left the tag. What a marker looks like is read pixel by pixel in `SemanticMapOffscreenTests`, and on this suite's screenshots in L81's record.
- **Screenshots kept:** the map unscoped, the map scoped to the tag, the graph, and the map unscoped again. A pass keeps nothing else, so a lost tap is read from the log's `Tap` lines.

The Mac's half has no UI test, since no UI suite runs on the Mac: it is walked in the check copy. The suite has no control run: on the code before L80 there is no readout, and it fails at its first wait for one (read from the code).

**Run the iPad's alone, on a simulator shut down and booted before it, under iOS 27.2**, as `SeriesMapsViewsTests`' iPad cases run: at L79, under 27.0, `backboardd` aborted as the map's window opened (#1620's frames). L77 ran it twice under 27.0 without an abort.

**Measured.** At L77 (2026-12-01, iPad Pro 13-inch (M5), `OS=27.0`): 1 of 1, in 196 s and, in its landing set, 163 s. At L80 (2026-12-01, the row's change on `41842bc7`): **iPhone 17 (`80CF0F18…`), `OS=27.0`: 1 of 1 (169 s)**, the map's readout *camera -21952, -1479 · 2803*; **iPad Pro 13-inch (M5) (`6F46E6FA…`), `OS=27.2`, alone on a fresh boot: 1 of 1 (221 s)**, the map's readout the same and the graph's *camera -8247, 5098 · 2055*: the frames the kit's rule gives over the bundled layouts, 10.7 and 14.6 times closer than the whole. In L80's landing set, at `7d3ceba4`, the same way: **iPad 1 of 1 (223 s), iPhone 1 of 1 (168 s).** At L81 (2026-12-01, the row's change on `d2233b54`), the same way: **iPhone 1 of 1 (170 s), iPad 1 of 1 (223 s)**, each reading *3 marked* on the map, the iPad *3 marked* on the graph, and *0 marked* after *Whole corpus*. In L81's landing set, at `3b814769`, the same way: **iPad 1 of 1 (229 s), iPhone 1 of 1 (170 s).** At L95 (2026-12-03, *Meaning* where it read *Language*, the tree of `936f73f2`): **iPad Pro 13-inch (M5) (`6F46E6FA…`), `OS=27.2`, alone on a fresh boot: 1 of 1 (229 s)**. At L100 (2026-12-05), the graph's step on an iPhone too: **iPhone 17 (`80CF0F18…`), `OS=27.0`: 1 of 1 (200 s at `89073e78`, 197 s at `0a87bd2c`, 211 s at `e559bfa1`)**; **iPad Pro 13-inch (M5) (`6F46E6FA…`), `OS=27.2`, alone on a fresh boot: 1 of 1 (257 s, the tree of `acb52ce0`)**.
```bash
# the iPad alone, under 27.2, on a simulator shut down and booted before it
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -only-testing FRUSExplorerUITests/SemanticMapReaderSetScopeTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600

Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/SemanticMapReaderSetScopeTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`ScreenTextCensusTests` (row Copy-6m of the plan of record from 2026-12-05) runs once a release, on an iPhone and an iPad, and records rather than guards.** It walks the main paths and writes at each stop the text of every element on the screen with text of its own, in the order the accessibility tree gives it, which is the order VoiceOver reads. Its four tests are each their own launch:
- `testTheFirstRun` launches with `-hasCompletedOnboarding 0` and `FRUS_UI_TEST_DOWNLOADS=hold`: Welcome; What to download under Corpus, Subseries and Volume; Ready with the corpus on its way; and, after Back and Skip, Ready with nothing chosen.
- `testSearch` launches as `SearchBulkActionsTests` does, over the bulk fixture volume: Search before a search, the results for *quillwort*, the Query Inspector with its terms shown, Timeline, Concordance, Collocates and Facets, and a search that finds nothing.
- `testTheReader`: a document opened from those results.
- `testCollections`, over the seeded project: the list, a collection opened, and its export sheet.

**A record, not a guard.** A stop it can't reach is written as *Not reached*, with the reason, and a test fails only when it reaches no stop of its path. Each record is an attachment kept whether the test passes or not, named `<path> on <device>.md`. The simulator can't write to the repository, so the run exports the attachments into `Docs/EditableContent/Census/<release>/`, whose README gives the export.

**Each path opens its own tab after launch.** `-frus.activeTab` is only the default of a scene that restores its own tab (`UITestLaunch`), and XCTest runs the tests in name order, Collections first. At the first run, on 2026-12-09, Search and the reader launched onto Collections, found no search field and reached no stop. The reader's record was lost as well: the search helper's tap on a missing field ends the test past its `defer`. Each path now selects its tab through `TabBarNavigator`, and the reader waits for the field before it searches.

**Run the iPad under iOS 27.2, on a simulator booted before it,** as `SeriesMapsViewsTests`' iPad cases run (#1620).

**Measured** on 2026-12-09, the app at `fc6f36c0`, its records the census's 1.1 folder: **iPhone 17 (`80CF0F18…`), `OS=27.0`: 4 of 4, all 18 stops reached, in 353 s**: Collections 112 s, Search 164 s, the first run 38 s and the reader 40 s. **iPad Pro 13-inch (M5) (`6F46E6FA…`), `OS=27.2`: 4 of 4, all 18 stops reached, in 414 s**: 132, 170, 54 and 59 s. Search's record is the longest, 372 lines on the iPhone and 502 on the iPad.

```bash
# one build, then the iPhone under 27.0 and the iPad under 27.2, booted first; each run keeps its result bundle
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/ScreenTextCensusTests -resultBundlePath <a scratch folder>/iphone.xcresult \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600

Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -only-testing FRUSExplorerUITests/ScreenTextCensusTests -resultBundlePath <a scratch folder>/ipad.xcresult \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600

xcrun xcresulttool export attachments --path <a scratch folder>/iphone.xcresult --output-path <a scratch folder>/iphone
```

**`ArchivesVisitPlanTests` (L175, the owner's answers 794, 821 and 853) runs on an iPhone and an iPad, and nothing skips.** It opens a plan under Research ▸ Archives Visits. No other fixture has a source note or a footnote for a plan's targets to come from, so `FRUS_UI_TEST_SEED_VISIT=1` side-loads a volume of twenty-three documents and seeds a plan over them (`UITestVisitSeeder.swift`). Twelve cite Lot 63 D 351 in their source note and Lot 66 D 95 in a footnote. Two are from the decimal file's class 763.72, and NARA has digitized the first's file and not the second's. Nine are from one collection of the Reagan Library's, eight of them in boxes of eight files (row L182). The plan has two priority tiers, and a stored target that no document leads to.

- **Two tests list everything behind a target.** A target opens on its first eight documents, or eight citations, with a button that shows the rest. The test touches the row beside the button first, which must do nothing: in a list on these devices, a button with no style of its own answers for its whole row (L173).
- **One lists every line of a target's boxes** (L182, the owner's answer 949). A target opens on its first six, in its closed row, and a touch on that row opens it. So the test presses **Show all boxes** and checks that the other lines are listed and that the row is still closed.
- **One reads the mark on a digitized document**, which must stand under that document and under no other. It finds the mark by the words VoiceOver reads, which leave out the arrow.
- **Four ask before a delete**: a plan from its swipe, the plan's own **Delete**, a stored target, and a priority tier. Under iOS 27 the question is a popover on both devices, and its arrow points at the view that carries it. The anchor rule is L174's (`SettingsDeleteQuestionTests`): the popover stands beside the row that asked, and for the plan's own **Delete**, beside the menu in the bar. The swiped plan and tier must still be listed two seconds after the question opens, since a swipe button with the destructive role takes its row out of the list, and the question with it (R6a, F10).
- **One opens the plan's packet** (row L200, #2420 and the owner's answer 1086), which is the next page of the visit's own sheet. The bar must be called *Packet*, with **Share** and no **Done**, and the visit's bar must be gone: under a sheet it stays in the tree, which is how the test tells a page from a third sheet. A topic typed there must still be in its field after Back and **Export packet** again. **Done** used to save a topic that was half a second old or less. No test can tap that soon, so `tripPacketSheetFinishCommitsBeforeClosing` (unit target) holds the page to saving as it leaves.

Each test launches the app, so the first index of the volume is part of each one's time.

- **Remove the app first** (`xcrun simctl uninstall <device> bottsywattsy.FRUS-Explorer`), unless its library is only the fixture. While the app indexed a library, the *Priority Tiers* list didn't settle in Edit: its rows slid aside and back, and the **Delete** behind a row's round minus was gone before it could be tapped, so the tier's test failed. On an iPhone 17 under iOS 27.0, with all 553 volumes and no index stamp (`frusExplorer.dateIndexVersion`), it failed five times of five with 1.1.1's own app and five of five with row L182's. On clean installs it passed eight times of eight, on both devices. The fault was the app's, and row L200 mended it: `EditingWhileIndexingTests`, the next entry, is its guard.
- **A fresh install's first launch indexes the fixture, and opened the app's guide over the screen** until row L200. The guide took the first test's first tap on both devices, so each launch waited it out, as the download suites do (`DownloadSeamWalk.settleAfterLaunch(in:)`). The app keeps it closed in a UI test now, unless the launch sets `FRUS_UI_TEST_SHOW_GUIDE=1`.

**Measured on 2027-01-01** (row L200, `d1f988083`), on clean installs: 9 tests, 9 passed, on each device, in 335 s on an iPhone 17 under iOS 27.0 and in 342 s on an iPad Pro 13-inch (M5) under iOS 27.2.

**Measured on 2026-12-28** (L182), on clean installs: 8 tests, 8 passed, on each device, in 340 s on an iPhone 17 under iOS 27.0 and in 352 s on an iPad Pro 13-inch (M5) under iOS 27.2.

**Measured on 2026-12-23.** On an iPhone 17 under iOS 27.0, 7 tests, 7 passed, in 227 s. On an iPad Pro 13-inch (M5) under iOS 27.2, 7 of 7 as well, in about 270 s over two runs: the first passed six, and the seventh failed on the suite's own step (below), after which the three tests that use the step passed on both devices. With the four questions put back on the page, as they were before L175, their four tests fail on the iPhone, each at where the arrow points: the question about a plan stood 95 points under its row, the one about a stored target 84 points over its own, and the plan's **Delete** 212 points under its menu.

On the iPad the plan is in a sheet, and its last target stands at the sheet's foot. What that target holds opens under the edge, where a list has no row until it's scrolled there, so the step that opens a target scrolls to its first heading.

```bash
# one build, then the iPhone under 27.0 and the iPad under 27.2
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/ArchivesVisitPlanTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600

Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -only-testing FRUSExplorerUITests/ArchivesVisitPlanTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`EditingWhileIndexingTests` (row L200, in `ArchivesVisitPlanTests.swift`) runs on an iPhone and an iPad, and nothing skips.** It deletes a row from a list in *Edit*, while the app is indexing and at rest.

- **Three keep the app indexing.** With `FRUS_UI_TEST_BUSY_INDEX=1` the app reports a volume finished every second, from the moment the test signals and for as long as it runs (`UITestBrowseSeams.keepIndexingOnSignal(in:)`), so no library is needed. In a visit's *Priority Tiers* and in a collection's outline, the round minus opens a row's **Delete**, which must still be there after four volumes. In the note editor's list of projects, **Done** must answer within 45 seconds: a list that starts its *Edit* anew at each step is never at rest, and XCUITest waits a minute for that before and after each touch. That list must also stay open by itself first, for a second and a half.
- **Three delete the last row of a collection's outline, with no indexing.** The only document, by *Edit* and by a swipe; and then, over four seeded collections (`FRUS_UI_TEST_SEED_PROJECT=rows`), the last document of three, a heading, an empty note block, a note block with text, and the first of three.

**What it found.** The Research tab read the indexing's progress in its own body, so each step drew the tab again, about four times a second, with every sheet it had presented, and a sheet drawn again starts the system's own *Edit* anew. On 1.1.1's app a tier's **Delete** was gone 1.2 s after the indexing began. Row L182 had met it in the app's own library. **And deleting the last document, or a heading at the end, closed 1.1.1's app,** on an iPhone 17 under iOS 27.0 and an iPad Pro 13-inch under 27.2: the list asked the row for its swipe actions once more as it closed, and the row read its entry by a place the outline no longer had. An empty note block, a note with text and the first of three didn't. Opened again, the app had the row deleted and the rest as it was. The Mac's app stays open when the only document is deleted by its row's trash.

**Measured on 2027-01-01** (`d1f988083`), on clean installs: 6 tests, 6 passed, on each device, in 184 s on an iPhone 17 under iOS 27.0 and in 180 s on an iPad Pro 13-inch (M5) under iOS 27.2. The four collections take 72 to 74 s of it, and the tiers 32.

```bash
# one build, then the iPhone under 27.0 and the iPad under 27.2
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/EditingWhileIndexingTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`ProjectHomePlanVisitGateTests` (#1457) runs on an iPhone and an iPad, and nothing skips.** One test, with a project and a collection of one document that isn't in it (`FRUS_UI_TEST_SEED_PROJECT=1`). It needs no volume and no index. Project Home's **Plan a Visit** must be off at first, and on within ten seconds of adding the collection through **Manage**, with Project Home open all the while. On an iPhone 17 under iOS 26.4, the code before the fix failed at that last step (the suite's own header). The suite had no row in the index until row L200, which added to the seeder it uses.

**Measured** on 2027-01-01 (`d1f988083`): 1 test, 1 passed on each, in 26 s on an iPhone 17 under iOS 27.0 and 25 s on an iPad Pro 13-inch (M5) under iOS 27.2.

```bash
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/ProjectHomePlanVisitGateTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`UpdateReviewNewDocumentsTests` and `BrowseFilterWordsTests` (row L186, #2356, #2355 and #2421, in `VolumeRemovalTests.swift`) run on an iPhone and an iPad, and nothing skips.** Both stand on the browse fixture (`FRUS_UI_TEST_SEED_VOLUME=frus1961-63v06`), and neither reaches the network.

- **The first walks After an Update.** `FRUS_UI_TEST_SEED_UPDATE=1` has the app take in the fixture and then the same file with one more chapter and one document corrected, by the pipeline's own passes, before Settings can be opened. It requires the volume's row (*2 new documents*), its list under the chapter's heading, a document opened from it and Back, and **Mark Reviewed**, after which the row is gone. Then the line for the corrected document, whose own **Mark Reviewed** leaves *No changes waiting*. That line is one element with its button in it, so the suite taps the button by its place. A run starts the record of changes afresh, so a simulator can be used again.
- **The second opens Browse with the downloaded-only filter left on** (`-frus.filterDownloadedOnly YES`), as a reader finds it after a quit. It requires the tile's count of downloaded volumes, the line over the list of subseries, the line over one subseries's volumes, and all 27 volumes back once the line's ✕ is pressed. Its other test searches All Volumes for *zebra*, and requires *No Matching Volumes*. Upright, an iPad under iOS 27.2 folds that page's search field into a button in the bar, so the test presses the button where it finds no field.
- **On the code before L186** the first fails at the volume's row, where the section reads *No changes waiting*. The second fails at the tile, and its search at the sentence, over a blank list. Shown on an iPhone 17 under iOS 27.0, on this row's own build with the old rules put back by a switch. With the line's old rule alone, the first fails at its end: the line has no button, and *No changes waiting* never comes.
- **The app opens its guide over the screen while it indexes a queue, and both suites meet it.** A fresh install's first launch indexes the fixture, and on the iPad the sheet took the second suite's first tap, where the All Volumes tile stood in plain view. The first suite's launch seeds an update, which is two passes, and the app counts two passes as a queue of two. Whether the guide opens in time is a race: the iPad's first run won it, and the iPhone's found *Settings* under the sheet for 20 seconds. Both suites wait for it now with `DownloadSeamWalk.settleAfterLaunch(in:)`, as the download suites do.
- **The app can come back on the tab where the simulator's last test left it,** whatever tab the launch names, so the second suite selects Browse before it looks for a tile. Under iOS 26.4 it opened on Settings, and both of its tests failed at the tile until it did (2026-12-28).
- **Drag a settings page at 70% of its width, never at its edge.** At 97% a drag takes hold of the scroll bar, whose strip is 30 points wide. At the top of a long page it then moves nothing, and a walk at the largest text size stood still (measured under iOS 27.0).
- **Times,** on 2026-12-28 with the Mac busy: on the iPhone 17 under 27.0, After an Update's test took 100 s, Browse's narrowed one 18 s and its search 48 s, on a fresh install; on the iPad Pro 13-inch (M5) under 27.2, 100 s, 19 s and 59 s.

**`NewVolumeNoteTests` (rows L205 and L211, the owner's answers 933, 988, 994 and 1008) runs on an iPhone and an iPad, and nothing skips.** It launches the app as one made before the news that Browse tells: a volume the Office of the Historian has published since, or a chapter added to a volume that comes out in parts. No test waits for the network. Where the simulator has one, the app reads the Office's list as well, and finds the same volume with the same day.

- **What a launch is given.** `FRUS_UI_TEST_UNLISTED_VOLUMES` takes a volume from the bundled list, and `FRUS_UI_TEST_CHAPTERS_TO_COME` takes chapters from those the list calls published. `FRUS_UI_TEST_NEW_VOLUME_DAY` has the device know the day from a launch before, and `FRUS_UI_TEST_NOW` sets the app's clock. `FRUS_UI_TEST_SHOW_WHATS_NEW=1` lets a note show under a UI test, and `FRUS_UI_TEST_FORGET_WHATS_NEW` says whether the launch forgets a note that was closed before.
- **A volume, on its day.** Browse opens with *New in the series*, which names the volume and the day. **View Volume** opens the volume's page, whose line says what waits for an app update. The note is gone when the reader goes back, and at the next launch.
- **A volume, the day before.** Browse has no note, and its search doesn't find the volume. The control is the same search on the day.
- **Two chapters of a volume that isn't on the device.** The note names both and says to download the volume. The page names them too, has no **Update Volume**, and doesn't count the volume's documents, since the app's own count was made before the chapters.
- **A chapter of a volume whose copy here is older,** `frus1977-80v27` by `FRUS_UI_TEST_SEED_VOLUME`. The note offers **Update**, and the page **Update Volume**. The test presses neither, as that would fetch the volume from the Office's repository.
- **It needs a simulator without `frus1981-88v16`,** since the notes end in other words where the volume is on the device. The seeded copy of `frus1977-80v27` stays on the simulator, and no other test here speaks of that volume.
- **The clock stands at noon in Washington on September 17 or 18, 2026,** so a chapter that the Office publishes after that is no news to any of the four.
- **Each launch waits out the app's guide.** A seeded copy is indexed at once, and at a device's first index the app opens its guide over the screen. In the suite's first run on an iPhone it took the taps on Browse's search field.
- **Each search uses words that one title alone has.** Browse's search is a list, which builds no row below the screen's foot. *Western Europe* finds 18 volumes, and the one the test wants is the last of them.

**Measured on 2026-12-30,** each time after the app was removed. On an iPhone 17 under iOS 27.0, 4 tests, 4 passed, in 62, 45, 37 and 37 s. On an iPad Pro 13-inch (M5) under iOS 27.2, 4 of 4, in 65, 47, 41 and 41 s.

```bash
# one build, then the iPhone and the iPad
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/NewVolumeNoteTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600

Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -only-testing FRUSExplorerUITests/NewVolumeNoteTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`IPadMenuBarUITests` (row L196, #2418, the owner's answer 1030) presses an iPad's menu keys, and its first test needs the first launch after a boot.** In that launch alone the simulator has a keyboard as the app opens, as a reader's iPad with one attached has. In every later one XCTest plugs a keyboard in for each `typeKey` and unplugs it a quarter of a second after. iPadOS has the app write its menus as it opens, when a keyboard is there, and until L196 nothing had them written again. So a run on a simulator that is already in use passes on code that is dead for a reader.

- **Shut the iPad down, boot it, and let it settle** before the run: until the Mac's load is under 15, or 90 seconds at least. A busy app can miss XCTest's keyboard, and then the press stays with the system. The suite presses a key up to three times, and says in its log which press did it.
- **The whole suite in Windowed Apps.** The Help test taps the app's name in the status bar, which only that mode has.
- **Two of its tests in Full Screen Apps too:** the first, and the one that closes a tool's window. As a window opens or closes, iPadOS changes the windows' states, their looks and the keyboard in another order there, and more slowly. That mode has no app's name in the status bar to tap, so *Help* is tried in Windowed Apps alone.
- **The FRUS Research Guide opens by itself** when a fresh install indexes its first volumes, and under it the tabs' keys do nothing, by this row's own rule. A test closes it first.
- **An iPad's window comes back on the tab it was left on,** by the test before as well, whatever the launch asks for. Until this suite's helper went to Search itself, two of its tests failed there on a new simulator, twice.
- **Ask Search's field, and not the tab bar.** An iPad hides the bar while the field is in use.
- **Which window has the keyboard** is in the simulator's log, by UIKit: the category `KeyWindow`, "did become application key". Read it with the simulator shut: `/usr/bin/log show -D ~/Library/Developer/CoreSimulator/Devices/<id>/data/var/db/diagnostics --info --predicate '…'`.

**What it measured on the code before.** On 1.1.1's menus all five of its tests of the day failed, and ⌘⇧N, ⌘F, ⌥⌘↓ and ⌘⇧R did nothing over an open document. With the five tabs and the Mac's focused value, ⌘3, ⌘2, ⌘5 and ⌘4 did nothing with a keyboard from the start. On the menus' next form, which named the window whose look had changed, ⌘3 did nothing once Chronology's window was closed. On the one after it, which asked who had the keyboard at each change but only once, the same in Full Screen Apps.

**Measured on 2026-12-31,** on an iPad Pro 13-inch (M5) made for the row, iPadOS 27.2, each time on a calm fresh boot and a fresh install: in Windowed Apps the whole suite, 6 of 6, in 9, 37, 26, 18, 21 and 31 s; in Full Screen Apps the first test and the one that closes a tool's window, 2 of 2, in 11 and 31 s. There the first press of ⌘3 after *Done* was lost and the second worked: the test presses as the window comes forward, before the menus have followed.

```bash
# after a build for testing: the whole suite in Windowed Apps, on an iPad just booted and left to settle
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPad Pro 13-inch (M5),OS=27.2" \
  -only-testing FRUSExplorerUITests/IPadMenuBarUITests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`ReaderAtLargeTextTests` (row L201, #2428, the owner's answers 1092 and 1093, in `ResearchReadingStaysInTabTests.swift`) runs on an iPhone 17 and an iPhone SE (3rd generation) under iOS 27.0, and an iPad skips it.** It opens the fixture's first document from Research at one of iOS's text sizes, which it gives at launch. The SE is where the room is least.

- **At the largest size, the bar.** It stands over the tabs and names the document that it turns to, *Doc 2*. The page ends above it, and the page's edges, which turn it at the ordinary sizes, aren't there. The bar turns to the second document and back.
- **At the largest ordinary size, the edges.** There is no bar, and the summary stands over the page as text.
- **At the largest size, the summary.** It's one line, under 90 points tall, and a tap on it opens the rail with the summary in sight.
- **The summary comes with the export seed** (`FRUS_UI_TEST_SEED_PROJECT=export`), so the test needs no model.
- **The page's own part isn't here.** Its margins, its footnotes' cards and its tables are measured in WebKit, by the unit suite `LargeTextRenderTests`.

**Measured on January 1, 2027** (at `7ab5f5a52`), each time after the app was removed: on the iPhone 17, 3 tests, 3 passed, in 89 s; on the iPhone SE, 3 of 3, in 92 s. An iPad Pro 13-inch (M5) skipped all three.

Its first run failed twice on each iPhone. At the largest size three cards fill Research's first screen, a list makes no row that's far below it, and the suite hadn't scrolled.

```bash
Scripts/heavy.sh xcodebuild test -project FRUSExplorer.xcodeproj -scheme FRUSExplorer \
  -destination "platform=iOS Simulator,name=iPhone 17,OS=27.0" \
  -only-testing FRUSExplorerUITests/ReaderAtLargeTextTests \
  -test-timeouts-enabled YES -default-test-execution-time-allowance 600 -maximum-test-execution-time-allowance 600
```

**`RailHeadHitAreaTests` (row L201, #2428, in `ResearchReadingStaysInTabTests.swift`) runs on an iPhone 17 and an iPad Pro 13-inch, and nothing skips.** It opens the fixture's first document from Research with the rail open, and reads the two small buttons at the rail's head: the ⓘ, and an iPad's button for the document's own window.

- **The guard is each button's frame.** SwiftUI reports a plain button's frame from its content shape, so the frame is what it takes touches in: 44 points each way, and no point of it shared.
- **An iPhone's 44 points are 42.2 of the screen's.** The rail there is a sheet, and until a sheet is pulled all the way up iOS draws it 8 points in from each side of the screen: 386 of an iPhone 17's 402 points across. So the suite asks for 42 on an iPhone.
- **Then a touch 18 points under the ⓘ's middle** opens *Document tools*. On an iPhone it opened the tile below.
- **On the code before,** the ⓘ's frame is 14.4 points on an iPhone 17 and 15 on an iPad Pro 13-inch, and the window's button is 19 by 14, so it fails at its first assertion. It fails there on L201's own first form too, which grew the shape of a button that takes no notice of one.
- **Its first run failed on both** (at `46b5a6593`): on the iPhone for the 44 points of a sheet, and on the iPad because the way to the document asked for a tab bar, which XCUI finds on an iPhone alone.

**Measured on January 1, 2027** (at `a86016f2a`), each time after the app was removed: on the iPhone 17, 1 test, 1 passed, in 34 s; on the iPad Pro 13-inch (M5), 1 test, 1 passed, in 43 s.
