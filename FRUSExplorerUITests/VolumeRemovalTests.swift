// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import XCTest
#if canImport(UIKit)
import UIKit
#endif

/// Removing a volume from Settings ▸ Volumes & Storage ▸ **Show all N** (*Volumes on This Device*),
/// and the two confirmations that ask first (#1356, #1357).
///
/// ## What each test can catch, and on which device
/// - ``testRemoveConfirmationPointsAtTheSwipedRow()`` — **iPad only** (#1357). In a regular-width
///   size class SwiftUI presents a confirmation dialog as a popover whose source is the view that
///   carries the modifier. The dialog used to be attached to the whole `List`, so its arrow pointed
///   at the list, not at the row the reader swiped. The test asks from TWO rows — the catalogue
///   volume's and a seeded row four below it — and requires each popover to hang from its own row
///   (``rowAnchorFailure(_:row:)`` says what that means). Each popover must also carry its row's
///   #777 message: the promise of a re-download for the catalogue volume, the side-loaded warning
///   for the seeded row. With the dialog moved back onto the list, it fails on iPad Pro 11-inch at
///   iOS 26.4 and at iOS 27.0, where #1357 was reported, on the catalogue row: the list-anchored
///   popover covers that row's middle.
/// - ``testFreeUpSpaceConfirmationPointsAtItsButton()`` — **iPad only**, same mechanism. Free Up
///   Space's *Remove these volumes?* was attached to the sheet's content and asked from a toolbar
///   button; the popover must be presented from that button (``buttonAnchorFailure(_:button:)``).
///   With the dialog back on the sheet's content it fails: on iPad Pro 13-inch (iOS 26.4) the
///   popover spanned x 372–660 against the button's centre at x 711; on iPad Pro 11-inch it spanned
///   x 273–561 against x 612 at iOS 26.4, and at iOS 27.0 it drew at y 935–1180, nowhere near the
///   button at y 289–325.
/// - ``testRemovedRowLeavesTheListWithoutATouch()`` — **both idioms**. #1356's capture had the row
///   on screen six seconds after its file was gone, and gone only at the next touch; this test
///   removes the row and waits, touching nothing, and then requires the LIST to be still there
///   with the removed row's neighbour in it — a list that popped or emptied loses the row too.
///   Against unfixed `v2` it PASSES (the row left 1.1 s after the confirmation on iPad Pro 13-inch,
///   iOS 26.4 and 27.0), so it guards the wiring rather than the reported symptom. It also reads
///   the side-loaded warning out of the dialog on both idioms.
/// - ``testRemovalMarkSurvivesLeavingTheHub()`` — **both idioms**, and the test of what the row
///   reads WHILE it is being removed. The launch holds every removal open for
///   ``removalHoldSeconds`` before its first step (`FRUS_UI_TEST_HOLD_STORAGE_REMOVAL`), so on the
///   fixed code the mark is on screen for as long as the hold lasts, and on code that does not
///   draw it the mark is never there at all — nothing races a fast removal. The test requires the
///   row to read *removing…*, goes Back to Settings and in again — a NEW hub — requires the
///   re-entered list to read it too, and then to lose the row with nothing touched. That is the
///   whole chain no unit test reaches: the row's Remove, the hub's routing, `AppState`'s model
///   and the row's status line. With the model held by the hub, as this PR first had it, the
///   re-entered list read `… · indexed · never opened`; with the hub removing inline, as `v2` did,
///   or the row drawing a status line of its own, the first list never read *removing…* at all.
/// - ``testFreeUpSpaceKeepsItsVolumeWhileRemovingIt()`` — **both idioms**, and the one test that
///   presses the Remove of *Remove these volumes?*. It holds the removal open for
///   ``freeUpHoldSeconds`` and requires the sheet to go on listing the volume it is removing, then
///   to close on its own when the removal ends. Round 1 of #1356's review had the hub hand the sheet
///   a plan that leaves out every volume being removed, and the sheet drew it live: the routing
///   marks the chosen volumes before its first step, so from the confirmation to the re-measure the
///   sheet said "No Removable Volumes" beside its own spinner. Against that code this test fails
///   on iPad Pro 11-inch and on iPhone 17 Pro, both at iOS 26.4: 2.5 s and 2.4 s after the
///   confirmation, the sheet read "No Removable Volumes" and no longer listed the volume. What the
///   sheet may NOT keep — a volume another removal took meanwhile — needs a second removal in a
///   second window, which this suite cannot drive; `DownloadedVolumesListModelTests` pins it.
/// - ``testBrowseFollowsARemoval()`` — **both idioms** (#2315), and the one test that is in Browse when
///   the volume goes. It asks for the catalogue volume's removal, held as above, goes to the volume's row
///   there before the removal runs, and touches nothing more: the row must lose its Downloaded and Indexed
///   marks and stay listed. To that list it is a removal made in another window, which this suite
///   cannot drive. On the code before L162 the row kept both marks after the volume had gone.
/// - ``testARemovedOwnFilesPageSaysSo()`` — **both idioms** (the owner's answer 738). It opens a seeded
///   row's page in Browse, a volume the app has no address for, as one from the reader's own file has
///   none, removes it in Settings and goes back: the page must say Volume Removed, with how to have the
///   volume back and no Download Volume. On the code before L162 it said Download Required, over a
///   button that led to "Downloading…" for good.
/// - ``testAnEmptiedSubseriesSaysWhy()`` — **both idioms** (the owner's answer 790). Launched with Show
///   downloaded volumes only on, it opens the catalogue volume's subseries in Browse, removes the volume in
///   Settings and goes back: the page must say that none is downloaded, and its Show All Volumes must list
///   the volume again. On the code before L162 it said "No volumes match the selected tags." with no tag
///   chosen, and had no button. It needs a simulator with no other volume of 1961-63 downloaded.
///
/// Three checks ride along, each in a test that runs on both idioms:
/// - ``testFreeUpSpaceKeepsItsVolumeWhileRemovingIt()`` taps the row being removed, mid-removal,
///   and requires its checkmark and the recovery line unchanged (#1432): the rows stayed tappable,
///   so a tap toggled both while the removal went on removing the volume.
/// - ``testRemovalMarkSurvivesLeavingTheHub()`` requires the seeded row to read its header's
///   title, "UI Test Storage Row 04", at launch: boot did not reconcile side-loaded volumes, so a
///   relaunch with no indexing batch listed them by raw id.
/// - Every confirmation the suite reads must carry no asterisk (``testRemovedRowLeavesTheListWithoutATouch()``
///   on both idioms, the anchor test on iPad): the side-loaded message's `**…**` is Markdown, and
///   drawn as a plain string it printed them (seen on an iPad popover).
///
/// A phone runs the two anchor tests only to skip them: there the dialog is an action sheet with
/// no source, which neither guards nor controls anything.
///
/// ## The rows
/// `FRUS_UI_TEST_SEED_STORAGE_ROWS=1` makes the app write five side-loaded volumes,
/// `uitest-storage-01` … `-05`, at boot, and every launch without it removes them again
/// (`UITestVolumeSeeder.prepareStorageRows`). `FRUS_UI_TEST_SEED_VOLUME` writes the browse fixture
/// as well — the catalogue row the anchor test asks from first, and the one volume Free Up Space
/// offers, since it offers only volumes the app can download again. The list sorts by id, so the
/// fixture's row comes first and the seeded rows follow it. ``requireRow(_:)`` scrolls to a row
/// rather than assuming it is on screen, so volumes left on a simulator move the rows without
/// breaking the tests.
///
/// ## Animations are off
/// `FRUS_UI_TEST_DISABLE_ANIMATIONS=1`, as CLAUDE.md asks of a suite that measures a screen at
/// rest: two tests read popover frames, and on iOS 27 an interrupted system animation can leave
/// XCTest waiting before every action for an idle that never comes. None of these tests is about
/// an animated transition.
///
/// Version history:
///   1.0 — #1356/#1357: initial implementation
///   1.1 — #1356 review, round 1: the row anchor is asked from two rows and read against each row's
///          own frame; the #777 messages; the list must stay after a removal;
///          `testRemovalMarkSurvivesLeavingTheHub`; animations off; rows found by scrolling
///   1.2 — #1356 review, round 2: `testFreeUpSpaceKeepsItsVolumeWhileRemovingIt`; the two Free Up
///          Space tests open the sheet through one helper
///   1.3 — #1432, and two fold-ins of lane STOR: a tap mid-removal, the row's title at launch, and
///          no asterisks in a confirmation
///   1.4 — R5 (1.0 (1823)): `removalHoldSeconds` 40 → 90 and `freeUpHoldSeconds` 20 → 45, the fix
///          each timing guard names, after L20 measured both walks past their holds under Xcode 27.2
///   1.5 — L142 (#2251): a popover is closed by the dismiss region whose frame is the window's
///   1.6 — L162 (#2315): `testBrowseFollowsARemoval`; and `testARemovedOwnFilesPageSaysSo` and
///          `testAnEmptiedSubseriesSaysWhy` (the owner's answers 738 and 790)
//
// Note: the XCUI APIs are main-actor isolated, so the class is `@MainActor` and overrides the ASYNC
// `setUp`/`tearDown` (see the note at the head of `UIObstructionTests`).
@MainActor
final class VolumeRemovalTests: XCTestCase {

    /// The seeded row the tests remove and ask from: the fourth of the five the seam writes, with
    /// the catalogue row and three seeded rows above it and one below.
    private static let targetVolumeId = "uitest-storage-04"

    /// The row above ``targetVolumeId``, which must still be listed after the removal.
    private static let neighbourVolumeId = "uitest-storage-03"

    /// The catalogue volume the browse fixture is written for — the anchor test's first row, and
    /// Free Up Space's one candidate.
    private static let catalogueVolumeId = "frus1961-63v06"

    /// A phrase from the catalogue volume's title, which is how Free Up Space and Browse name its row.
    private static let catalogueTitle = "Kennedy-Khrushchev"

    /// How Browse's row for the catalogue volume's subseries begins.
    private static let catalogueSubseries = "Subseries 1961-63"

    /// What Browse's row for a volume on the device reads: its two marks' accessibility labels.
    private static let browseMarks = ["Downloaded", "Indexed"]

    /// How long `testRemovalMarkSurvivesLeavingTheHub`, and `testBrowseFollowsARemoval` after it, hold
    /// the removal open, in seconds. The first is the longer walk, and the one measured here. Leaving
    /// and re-entering takes Back, Back, the Volumes & Storage row and Show all at XCUITest's pace:
    /// measured, 13.8 s on iPad Pro 11-inch at iOS 26.4 and 17.1 s at iOS 27.0, so 25 s left too
    /// little room for a loaded machine. Under Xcode 27.2 the same walk took 43.6 to 50.2 s on the
    /// iPad Pro 13-inch and 11-inch (M5) at iOS 27.0 (L20, 2026-11-16), past the 40 s it had then,
    /// so R5 raised it to 90. The test checks that the re-entry finished inside the hold rather
    /// than assuming it.
    private static let removalHoldSeconds = 90

    /// How long `testFreeUpSpaceKeepsItsVolumeWhileRemovingIt` holds the removal open, in seconds.
    /// The test reads the sheet once, within a few seconds of the confirmation, and checks that it
    /// did so inside the hold. Removing the catalogue volume costs the suite nothing: every launch
    /// writes the fixture again and re-indexes it before the pipeline is published. Under Xcode
    /// 27.2 the read came 18.2 to 21.7 s after the confirmation on the iPad Pro 13-inch (M5) at
    /// iOS 27.0 (L20, 2026-11-16), past the 18 s the 20-s hold allowed, so R5 raised it to 45.
    private static let freeUpHoldSeconds = 45

    /// What Free Up Space says when it has nothing to offer — its title, and the start of its
    /// explanation, which blames notes, collections and summaries.
    private static let noCandidatesTitle = "No Removable Volumes"
    private static let noCandidatesDetail = "Free Up Space lists only volumes"

    /// What a row's status line ends with while its removal is under way. The app ships no
    /// localization, so the default value is what renders.
    private static let removingLabel = "removing…"

    /// What the page of a volume from the reader's own file says once the volume has gone, the start of
    /// its sentence, and what it must not offer. The app ships no localization, so these are drawn.
    private static let removedHeading = "Volume Removed"
    private static let removedSentence = "You added this volume from your own file"
    private static let downloadButton = "Download Volume"

    /// What a subseries's page says when the downloaded-only filter has emptied it, and its way out of that.
    private static let noneDownloaded = "This list shows downloaded volumes only, and none of these is downloaded."
    private static let showAllVolumes = "Show All Volumes"

    /// What Browse says on the page of a volume that prints no chapters, as the seeded rows print none.
    private static let noSections = "No structural sections found in this volume."

    /// A phrase only the confirmation of a volume the catalog doesn't list carries, as the side-loaded rows are (#777).
    private static let sideLoadedWarning = "because its catalog"

    /// A phrase only the catalogue confirmation carries.
    private static let redownloadPromise = "you can download the volume again"

    /// How Free Up Space's recovery line begins, in each of its two states: the size while a volume is selected ("Frees up
    /// to about 9 KB") and the prompt while none is. Both are looked for, so the line is found whatever is selected; the
    /// selection is read from the row itself.
    private static let recoveryBeginnings = ["Frees up to about ", "Select volumes to see how much space they take."]

    /// The title the side-load catalogue reads from ``targetVolumeId``'s header.
    private static let targetTitle = "UI Test Storage Row 04"

    /// The end of that title, which Browse's volume search finds it by.
    private static let targetSearch = "Row 04"

    /// How far, in points, a popover's facing edge may sit from its source's facing edge. Covers
    /// the arrow, which XCUI may or may not count in the popover's frame (measured with the fix, it
    /// reached 15 pt into the row); a row here is 67 pt tall.
    private static let adjacency: CGFloat = 24

    var app: XCUIApplication!

    /// Resolves the Settings tab in whichever representation iPadOS has chosen.
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_STORAGE_ROWS"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_SEED_VOLUME"] = Self.catalogueVolumeId
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchArguments = UITestLaunch.arguments(startingOn: .settings)
    }

    override func tearDown() async throws {
        // CLAUDE.md's rule — close what the suite opened, not merely terminate — even though
        // nothing opened here restores across a launch (a `.sheet` and a popover on plain
        // `@State`, a navigation stack with no stored path). A cleanup tap that fails must not
        // STOP the test: measured, one did, with `continueAfterFailure` still false, and the run
        // then sat out its five-minute allowance.
        continueAfterFailure = true
        closePresentations()
        app = nil
    }

    /// Launches the app — holding every storage removal open for `holdSeconds` when given — and
    /// waits out anything a boot pass puts over the screen.
    private func launchApp(holdingRemovalsFor holdSeconds: Int? = nil) {
        if let holdSeconds {
            app.launchEnvironment["FRUS_UI_TEST_HOLD_STORAGE_REMOVAL"] = String(holdSeconds)
        }
        app.launch()
        settleAfterLaunch()
    }

    // MARK: - #1357

    /// Each row's confirmation hangs from the row the reader swiped, not from the list, and says
    /// what removing that row means.
    func testRemoveConfirmationPointsAtTheSwipedRow() throws {
        try skipUnlessPad()
        launchApp()
        try openVolumeList()

        // The catalogue row first: it sorts above the seeded rows, and `requireRow` scrolls down.
        let catalogue = try askToRemove(Self.catalogueVolumeId)
        let catalogueAsk = measurePopover(askedFrom: catalogue, named: Self.catalogueVolumeId)
        requireDialog(saying: Self.redownloadPromise, notSaying: Self.sideLoadedWarning,
                      for: Self.catalogueVolumeId)
        dismissPopover()

        let target = try askToRemove(Self.targetVolumeId)
        let targetAsk = measurePopover(askedFrom: target, named: Self.targetVolumeId)
        requireDialog(saying: Self.sideLoadedWarning, notSaying: Self.redownloadPromise,
                      for: Self.targetVolumeId)

        for (volumeId, ask) in [(Self.catalogueVolumeId, catalogueAsk), (Self.targetVolumeId, targetAsk)] {
            XCTAssertNil(rowAnchorFailure(ask.popover, row: ask.row), """
                "Remove this volume?" asked from \(volumeId) is not anchored to that row: popover \
                \(ask.popover), row \(ask.row) — \(rowAnchorFailure(ask.popover, row: ask.row) ?? ""). \
                Before #1357 it was anchored to the whole list, and landed in one place whichever \
                row asked.
                """)
        }
    }

    /// Free Up Space's confirmation hangs from the button that asks it.
    func testFreeUpSpaceConfirmationPointsAtItsButton() throws {
        try skipUnlessPad()
        launchApp()
        let sheet = try openFreeUpSpaceWithTheCatalogueVolumeSelected()
        let buttonFrame = sheet.ask.frame
        sheet.ask.tap()

        let popover = app.popovers.firstMatch
        XCTAssertTrue(popover.waitForExistence(timeout: 5), """
            "Remove these volumes?" did not open as a popover on iPad. Tree:
            \(app.debugDescription)
            """)
        let popoverFrame = popover.frame
        print("[VolumeRemovalTests] Free Up Space button \(buttonFrame), popover \(popoverFrame)")
        keepScreenshot(named: "Remove these volumes? over Free Up Space")
        XCTAssertNil(buttonAnchorFailure(popoverFrame, button: buttonFrame), """
            "Remove these volumes?" is not anchored to the button that asks it: popover \
            \(popoverFrame), button \(buttonFrame) — \
            \(buttonAnchorFailure(popoverFrame, button: buttonFrame) ?? ""). One anchored to the \
            sheet's content — before #1357 — is centred on the sheet.
            """)
    }

    // MARK: - #1356

    /// Free Up Space goes on listing the volume it is removing until the removal ends, and then
    /// closes on its own. This is the test that presses the Remove of *Remove these volumes?*.
    func testFreeUpSpaceKeepsItsVolumeWhileRemovingIt() throws {
        launchApp(holdingRemovalsFor: Self.freeUpHoldSeconds)
        let sheet = try openFreeUpSpaceWithTheCatalogueVolumeSelected()
        sheet.ask.tap()
        try requireConfirmButton().tap()
        let confirmedAt = Date()

        // The sheet withdraws its Cancel while it removes: the removal has started, and it is held
        // at its first step.
        let cancel = sheet.bar.buttons["Cancel"]
        let removing = XCTWaiter().wait(for: [XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "exists == true AND enabled == false"), object: cancel)],
                                        timeout: 10) == .completed
        XCTAssertTrue(removing, """
            Free Up Space's Cancel is still enabled after its removal was confirmed: the sheet never \
            started removing. Tree:
            \(app.debugDescription)
            """)

        // Read while the removal is held. The claim, when it comes, comes with the first render
        // after the confirmation.
        let claim = app.staticTexts.matching(NSPredicate(
            format: "label == %@ OR label BEGINSWITH %@",
            Self.noCandidatesTitle, Self.noCandidatesDetail)).firstMatch
        let claimed = claim.waitForExistence(timeout: 3)
        let listed = sheet.candidate.exists && sheet.candidate.isSelected
        let readAt = Date().timeIntervalSince(confirmedAt)
        print("[VolumeRemovalTests] Free Up Space, "
              + String(format: "%.1f s after the confirmation: ", readAt)
              + (claimed ? "says \"\(claim.label)\"" : "makes no claim of none")
              + (listed ? ", and still lists the volume selected" : ", and no longer lists the volume"))
        XCTAssertLessThan(readAt, Double(Self.freeUpHoldSeconds) - 2, """
            Reading the sheet took \(Int(readAt)) s, so the \(Self.freeUpHoldSeconds)-s hold may have \
            ended and what was read may be the sheet after the removal. Raise `freeUpHoldSeconds`.
            """)
        XCTAssertFalse(claimed, """
            While it removes \(Self.catalogueVolumeId), Free Up Space says "\(claim.label)". It lists \
            a plan that leaves out the volumes whose removal is under way, which from the \
            confirmation on are its own. Tree:
            \(app.debugDescription)
            """)
        XCTAssertTrue(listed, """
            While it removes \(Self.catalogueVolumeId), Free Up Space no longer lists that volume as \
            selected: the rows it is removing left the sheet when the removal started. Tree:
            \(app.debugDescription)
            """)

        // #1432: a tap on the row being removed changes nothing — not its checkmark, and not the
        // recovery line, which used to follow the selection while the removal ignored it.
        let recovery = app.staticTexts.matching(
            NSPredicate(format: "label BEGINSWITH %@ OR label BEGINSWITH %@",
                        Self.recoveryBeginnings[0], Self.recoveryBeginnings[1])).firstMatch
        let recoveryBefore = recovery.exists ? recovery.label : nil
        sheet.candidate.tap()
        Thread.sleep(forTimeInterval: 1)
        let tappedAt = Date().timeIntervalSince(confirmedAt)
        let stillSelected = sheet.candidate.exists && sheet.candidate.isSelected
        let recoveryAfter = recovery.exists ? recovery.label : nil
        print("[VolumeRemovalTests] tapped the row being removed "
              + String(format: "%.1f s after the confirmation", tappedAt)
              + ": it is \(stillSelected ? "still selected" : "no longer selected"); the recovery line "
              + "read \(recoveryBefore ?? "nothing") before and \(recoveryAfter ?? "nothing") after")
        XCTAssertLessThan(tappedAt, Double(Self.freeUpHoldSeconds) - 2, """
            The tap came \(Int(tappedAt)) s after the confirmation, so the \(Self.freeUpHoldSeconds)-s \
            hold may have ended and the sheet may be closing. Raise `freeUpHoldSeconds`.
            """)
        XCTAssertTrue(stillSelected, """
            A tap on \(Self.catalogueVolumeId)'s row while Free Up Space removes it took its checkmark \
            away, though the removal goes on removing it (#1432): the rows must be disabled while \
            the sheet removes. Tree:
            \(app.debugDescription)
            """)
        XCTAssertNotNil(recoveryBefore, "precondition: the sheet showed its recovery line, in either state, before the tap")
        XCTAssertEqual(recoveryAfter, recoveryBefore,
                       "the recovery line changed on a tap while the sheet removes (#1432)")

        // The removal ends, and the sheet closes itself.
        let closed = sheet.bar.waitForNonExistence(timeout: TimeInterval(Self.freeUpHoldSeconds + 30))
        print("[VolumeRemovalTests] Free Up Space \(closed ? "closed" : "was still open") "
              + String(format: "%.1f s after the confirmation", Date().timeIntervalSince(confirmedAt)))
        XCTAssertTrue(closed, """
            Free Up Space is still open \(Self.freeUpHoldSeconds + 30) s after the removal it held for \
            \(Self.freeUpHoldSeconds) s: the removal never finished, or the sheet did not close. Tree:
            \(app.debugDescription)
            """)
    }

    /// A removed row leaves the list on its own, with nothing touched after the confirmation, and
    /// the list it left is still there.
    func testRemovedRowLeavesTheListWithoutATouch() throws {
        launchApp()
        try openVolumeList()
        let row = try askToRemove(Self.targetVolumeId)
        requireDialog(saying: Self.sideLoadedWarning, notSaying: Self.redownloadPromise,
                      for: Self.targetVolumeId)
        try requireConfirmButton().tap()
        let confirmedAt = Date()

        // Nothing is touched from here on: #1356's row left only at the NEXT touch.
        let left = row.waitForNonExistence(timeout: 30)
        print("[VolumeRemovalTests] the removed row \(left ? "left" : "was still listed") "
              + String(format: "%.1f s after the confirmation", Date().timeIntervalSince(confirmedAt)))
        XCTAssertTrue(left, """
            The removed row \(Self.targetVolumeId) is still in the list 30 s after its removal was \
            confirmed, with nothing touched since. The list did not redraw from the hub's new \
            measurement (#1356). Tree:
            \(app.debugDescription)
            """)
        requireListStillShowsTheNeighbour()
    }

    /// The row reads *removing…* while its removal runs — in the list it was removed from, and in
    /// the list of a hub the reader leaves and re-enters — and leaves that second list on its own.
    func testRemovalMarkSurvivesLeavingTheHub() throws {
        launchApp(holdingRemovalsFor: Self.removalHoldSeconds)
        try openVolumeList()
        // Boot reconciles side-loaded volumes, so the seeded row carries its header's title from
        // launch. Before, a relaunch with no indexing batch listed it as `uitest-storage-04`.
        _ = try requireRow(Self.targetVolumeId)
        XCTAssertTrue(app.staticTexts[Self.targetTitle].waitForExistence(timeout: 5), """
            \(Self.targetVolumeId)'s row does not read its title "\(Self.targetTitle)": side-loaded \
            volumes were not reconciled at boot, so the list names them by raw id. Tree:
            \(app.debugDescription)
            """)
        _ = try askToRemove(Self.targetVolumeId)
        try requireConfirmButton().tap()
        let confirmedAt = Date()

        // The removal is held at its first step, so the mark has to be on now.
        let status = statusText(of: Self.targetVolumeId)
        let marked = waitForLabel(of: status, toEndWith: Self.removingLabel, timeout: 10)
        // A row already gone means the removal was never held: the hold is in the shared routing.
        let seen = status.exists ? "\"\(status.label)\"" : "nothing (it has already left the list)"
        XCTAssertTrue(marked, """
            While its removal is held open, \(Self.targetVolumeId)'s row reads \(seen), not \
            "… · \(Self.removingLabel)" — the list does not draw the removal in progress, or the hub \
            does not remove through the shared routing that holds it (#1356).
            """)

        // Back to Settings, and in again: a NEW hub, and a new list.
        goBack(from: "Volumes on This Device")
        goBack(from: "Volumes & Storage")
        try openVolumeList()
        _ = try requireRow(Self.targetVolumeId)
        let reentered = Date().timeIntervalSince(confirmedAt)
        print("[VolumeRemovalTests] re-entered the list "
              + String(format: "%.1f s after the confirmation", reentered)
              + "; the row reads \"\(status.label)\"")
        XCTAssertLessThan(reentered, Double(Self.removalHoldSeconds) - 2, """
            Leaving and re-entering the hub took \(Int(reentered)) s, so the \
            \(Self.removalHoldSeconds)-s hold may have ended and nothing below can be read. Raise \
            `removalHoldSeconds`.
            """)
        XCTAssertTrue(status.label.hasSuffix(Self.removingLabel), """
            A hub re-entered while \(Self.targetVolumeId) is being removed draws its row as \
            "\(status.label)": the removal's mark belonged to the hub the reader left.
            """)

        // The removal finishes; nothing is touched.
        let left = rowQuery(Self.targetVolumeId).waitForNonExistence(
            timeout: TimeInterval(Self.removalHoldSeconds + 30))
        print("[VolumeRemovalTests] the removed row \(left ? "left" : "was still listed") "
              + String(format: "%.1f s after the confirmation", Date().timeIntervalSince(confirmedAt)))
        XCTAssertTrue(left, """
            The re-entered list still shows \(Self.targetVolumeId) after its removal ended: the \
            removal's re-measure went to the hub the reader left, not the one on screen. Tree:
            \(app.debugDescription)
            """)
        requireListStillShowsTheNeighbour()
    }

    // MARK: - #2315

    /// A volume's row in Browse loses its marks when the volume goes, with nothing touched, and stays
    /// listed.
    func testBrowseFollowsARemoval() throws {
        launchApp(holdingRemovalsFor: Self.removalHoldSeconds)
        try openVolumeList()
        _ = try askToRemove(Self.catalogueVolumeId)
        try requireConfirmButton().tap()
        let confirmedAt = Date()

        // The removal is held at its first step, so the volume is still here when its row comes up.
        let row = openTheCatalogueRowInBrowse()
        let held = row.label
        let arrived = Date().timeIntervalSince(confirmedAt)
        print("[VolumeRemovalTests] in Browse's list "
              + String(format: "%.1f s after the confirmation", arrived) + "; the row reads \"\(held)\"")
        XCTAssertLessThan(arrived, Double(Self.removalHoldSeconds) - 2, """
            Going from the confirmation to Browse's list took \(Int(arrived)) s, so the \
            \(Self.removalHoldSeconds)-s hold may have ended and nothing below can be read. Raise \
            `removalHoldSeconds`.
            """)
        for mark in Self.browseMarks {
            XCTAssertTrue(held.contains(mark), """
                While its removal is held, \(Self.catalogueVolumeId)'s row in Browse reads "\(held)", \
                without "\(mark)", so its losing the mark below would say nothing.
                """)
        }

        // The removal finishes; nothing is touched.
        let unmarked = NSPredicate(format: "exists == true AND NOT (label CONTAINS %@) AND NOT (label CONTAINS %@)",
                                   argumentArray: Self.browseMarks)
        let followed = XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: unmarked, object: row)],
                                        timeout: TimeInterval(Self.removalHoldSeconds + 30)) == .completed
        let left = row.exists ? "\"\(row.label)\"" : "nothing: it is no longer listed"
        print("[VolumeRemovalTests] "
              + String(format: "%.1f s after the confirmation", Date().timeIntervalSince(confirmedAt))
              + " the row in Browse reads \(left)")
        keepScreenshot(named: "Browse's list after the removal")
        XCTAssertTrue(followed, """
            \(Self.catalogueVolumeId) has been removed, and \(Self.removalHoldSeconds + 30) s after the \
            confirmation its row in Browse reads \(left). A list on screen does not hear a removal \
            made in another window (#2315).
            """)

        // A launch opens on the tab the last run left, and this suite's others begin in Settings.
        navigator.select(.settings)
    }

    /// The page of a volume from the reader's own file says that it was removed, and how to have it back,
    /// where it offered a download that could not start.
    func testARemovedOwnFilesPageSaysSo() throws {
        launchApp()
        openTheOwnFilesPageInBrowse()
        let heading = app.staticTexts[Self.removedHeading].firstMatch
        XCTAssertFalse(heading.exists, "\(Self.targetVolumeId) is said to be removed while it is here")

        XCTAssertTrue(navigator.select(.settings, resolveTimeout: 20).tapped, "The Settings tab could not be selected")
        try openVolumeList()
        let row = try askToRemove(Self.targetVolumeId)
        try requireConfirmButton().tap()
        XCTAssertTrue(row.waitForNonExistence(timeout: 30), "precondition: \(Self.targetVolumeId) was not removed")

        // Browse kept the page the reader was on.
        XCTAssertTrue(navigator.select(.browse).tapped, "The Browse tab could not be selected")
        let said = heading.waitForExistence(timeout: 15)
        keepScreenshot(named: "The page of a removed volume from the reader's own file")
        XCTAssertTrue(said, """
            The page of \(Self.targetVolumeId), added from the reader's own file and removed since, does not \
            say "\(Self.removedHeading)". Tree:
            \(app.debugDescription)
            """)
        XCTAssertTrue(app.staticTexts.matching(
            NSPredicate(format: "label BEGINSWITH %@", Self.removedSentence)).firstMatch.exists, """
            "\(Self.removedHeading)" stands without the sentence that says how to have the volume back. Tree:
            \(app.debugDescription)
            """)
        XCTAssertFalse(app.buttons[Self.downloadButton].firstMatch.exists, """
            The page offers "\(Self.downloadButton)" for a volume the app has no address for.
            """)

        // A launch opens on the tab the last run left, and this suite's others begin in Settings.
        navigator.select(.settings)
    }

    /// A subseries that Show downloaded volumes only leaves empty says so, and its button lists every volume again.
    func testAnEmptiedSubseriesSaysWhy() throws {
        // On for this launch alone: the app never stores an argument's value.
        app.launchArguments += ["-frus.filterDownloadedOnly", "YES"]
        launchApp()
        let row = openTheCatalogueRowInBrowse()
        XCTAssertTrue(app.staticTexts["Volumes (1)"].firstMatch.exists, """
            precondition: \(Self.catalogueVolumeId) is not \(Self.catalogueSubseries)'s one downloaded volume, so its \
            removal would not empty the list. Take the app off this simulator and run again. Tree:
            \(app.debugDescription)
            """)

        XCTAssertTrue(navigator.select(.settings, resolveTimeout: 20).tapped, "The Settings tab could not be selected")
        try openVolumeList()
        let listed = try askToRemove(Self.catalogueVolumeId)
        try requireConfirmButton().tap()
        XCTAssertTrue(listed.waitForNonExistence(timeout: 120),
                      "precondition: \(Self.catalogueVolumeId) was not removed")

        // Browse kept the page the reader was on.
        XCTAssertTrue(navigator.select(.browse).tapped, "The Browse tab could not be selected")
        let sentence = app.staticTexts[Self.noneDownloaded].firstMatch
        let said = sentence.waitForExistence(timeout: 15)
        keepScreenshot(named: "A subseries with nothing downloaded, showing downloaded volumes only")
        XCTAssertTrue(said, """
            With downloaded volumes only shown and none of \(Self.catalogueSubseries)'s here, its page does not say \
            "\(Self.noneDownloaded)". Tree:
            \(app.debugDescription)
            """)
        let showAll = app.buttons[Self.showAllVolumes].firstMatch
        XCTAssertTrue(dragUntilReachable(showAll), """
            The page says that none is downloaded, with no reachable button "\(Self.showAllVolumes)". Tree:
            \(app.debugDescription)
            """)
        showAll.tap()
        XCTAssertTrue(sentence.waitForNonExistence(timeout: 10), "\(Self.showAllVolumes) left the list as it was")
        XCTAssertTrue(dragUntilReachable(row), """
            After \(Self.showAllVolumes), \(Self.catalogueSubseries) does not list \(Self.catalogueVolumeId). Tree:
            \(app.debugDescription)
            """)
        keepScreenshot(named: "The same subseries after Show All Volumes")

        // A launch opens on the tab the last run left, and this suite's others begin in Settings.
        navigator.select(.settings)
    }

    // MARK: - Navigation

    /// Browse's volume search ▸ the page of ``targetVolumeId``, whose title the search finds.
    private func openTheOwnFilesPageInBrowse() {
        XCTAssertTrue(navigator.select(.browse).tapped, "The Browse tab could not be selected")
        let field = app.textFields["browse.root.searchField"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 20), "Browse's root shows no volume search")
        let result = app.buttons["browse.root.searchResult.\(Self.targetVolumeId)"].firstMatch
        // A loaded simulator's keyboard can drop a key or repeat one, so a search that reads anything else is typed
        // again. Return puts the keyboard away, and with it any key still repeating.
        for _ in 0..<5 where !(result.exists && field.value as? String == Self.targetSearch) {
            let clear = app.buttons["Clear volume search"].firstMatch
            if clear.exists { clear.tap() }
            field.tap()
            field.typeText(Self.targetSearch + "\n")
            _ = result.waitForExistence(timeout: 8)
        }
        XCTAssertTrue(result.exists, """
            Browse's volume search finds no "\(Self.targetTitle)". Tree:
            \(app.debugDescription)
            """)
        result.tap()
        XCTAssertTrue(app.staticTexts[Self.noSections].firstMatch.waitForExistence(timeout: 20), """
            The page of \(Self.targetVolumeId) did not open on the volume's contents. Tree:
            \(app.debugDescription)
            """)
    }

    /// Browse ▸ Subseries ▸ the catalogue volume's subseries, scrolled to the volume's row.
    private func openTheCatalogueRowInBrowse() -> XCUIElement {
        XCTAssertTrue(navigator.select(.browse).tapped, "The Browse tab could not be selected")
        let tile = app.buttons["browse.root.subseriesTile"].firstMatch
        XCTAssertTrue(tile.waitForExistence(timeout: 20), "Browse's root shows no Subseries tile")
        tile.tap()
        let subseries = app.buttons.matching(
            NSPredicate(format: "label BEGINSWITH %@", Self.catalogueSubseries)).firstMatch
        XCTAssertTrue(dragUntilReachable(subseries), """
            Browse's subseries show no reachable row beginning "\(Self.catalogueSubseries)". Tree:
            \(app.debugDescription)
            """)
        subseries.tap()
        let row = app.buttons.matching(
            NSPredicate(format: "label CONTAINS[c] %@", Self.catalogueTitle)).firstMatch
        XCTAssertTrue(dragUntilReachable(row), """
            \(Self.catalogueSubseries) shows no reachable row for \(Self.catalogueVolumeId). Tree:
            \(app.debugDescription)
            """)
        return row
    }

    /// Drags Browse's list up until `element` is reachable above the window's last quarter, or gives up.
    ///
    /// An iPhone that is not signed in to iCloud draws a banner in that quarter, and it takes the taps
    /// of the rows under it. Each drag moves the list less than a screen, so no row goes by unseen, and
    /// is made at 70% of the width, which is the detail pane where an iPad draws two.
    private func dragUntilReachable(_ element: XCUIElement, drags: Int = 16) -> Bool {
        _ = element.waitForExistence(timeout: 5)
        let window = app.windows.firstMatch
        func isReachable() -> Bool {
            element.exists && element.isHittable
                && element.frame.midY < window.frame.minY + window.frame.height * 0.75
        }
        for _ in 0..<drags where !isReachable() {
            window.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.75))
                .press(forDuration: 0.05,
                       thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.35)),
                       withVelocity: .slow, thenHoldForDuration: 0.1)
            Thread.sleep(forTimeInterval: 0.6)
        }
        return isReachable()
    }

    /// Waits out a boot indexing pass, closing the education sheet its banner opens.
    ///
    /// The first launch after an index-version bump re-indexes every volume on disk, AFTER the
    /// pipeline is published, and the banner that reports it opens *Learn about FRUS* over the
    /// screen once per session. Measured in this suite's first run on iPad Pro 13-inch: the sheet
    /// covered the Settings row, and all three tests failed tapping it. The seeded rows themselves
    /// are indexed before the pipeline is published (`UITestVolumeSeeder.prepareStorageRowIndex`),
    /// so a warm simulator never shows either and this returns within its first wait.
    private func settleAfterLaunch() {
        let banner = app.staticTexts.matching(
            NSPredicate(format: "label MATCHES %@", "Volume [0-9]+ of [0-9]+")).firstMatch
        if banner.waitForExistence(timeout: 3) {
            // Let the pass finish rather than racing it: the sheet can open at any point in it.
            _ = banner.waitForNonExistence(timeout: 240)
        }
        // The sheet opens 0.6 s after the banner first appears, so a short pass can leave it behind.
        Thread.sleep(forTimeInterval: 1)
        closeEducationSheetIfPresent()
    }

    /// Pages *Learn about FRUS* to its end and closes it with **Start exploring**, if it is open.
    ///
    /// Paging rather than tapping outside, because on a phone the sheet has no outside. Every tap is
    /// preceded by a wait and followed by a pause: the pages change with an animation, and a
    /// **Next** that existed a moment ago can be gone by the time it is tapped, which fails the test
    /// in `setUp` — measured, it did, and the run then sat out its five-minute allowance.
    private func closeEducationSheetIfPresent() {
        let start = app.buttons["Start exploring"]
        let next = app.buttons["Next"]
        // The sheet's first page, which is where an auto-opened sheet always starts.
        let firstPage = app.staticTexts["The Official Record of American Foreign Policy"]
        guard start.exists || (next.exists && firstPage.exists) else { return }
        var pages = 0
        while !start.exists, pages < 20 {
            guard next.waitForExistence(timeout: 2), next.isHittable else { break }
            next.tap()
            pages += 1
            Thread.sleep(forTimeInterval: 0.8)
        }
        if start.waitForExistence(timeout: 2), start.isHittable { start.tap() }
        _ = start.waitForNonExistence(timeout: 3)
    }

    /// Skips on a phone, where a confirmation dialog is an action sheet with no source to point at.
    ///
    /// The skip reads the idiom, not the size class, because a UI test cannot read the app's size
    /// class: an iPad in a compact window (Split View, Slide Over, a small Stage Manager window)
    /// would present an action sheet too, and fail on `app.popovers` rather than skip — reasoned
    /// from SwiftUI's rule, not measured. Run the suite full-screen.
    private func skipUnlessPad() throws {
        #if canImport(UIKit)
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, """
            The confirmation is a popover only in a regular-width size class; on a phone it is an \
            action sheet with no anchor, so there is nothing for this test to measure. Run it on \
            an iPad.
            """)
        #else
        throw XCTSkip("UIKit-only test")
        #endif
    }

    /// Settings ▸ Volumes & Storage, waiting for the first storage measurement to land.
    private func openHub() throws {
        if !app.navigationBars["Settings"].waitForExistence(timeout: 20) {
            let outcome = navigator.select(.settings, resolveTimeout: 20)
            XCTAssertTrue(outcome.tapped, "The Settings tab could not be selected")
        }
        let pane = app.buttons["Volumes & Storage"].firstMatch
        XCTAssertTrue(pane.waitForExistence(timeout: 10), "Settings has no Volumes & Storage row")
        pane.tap()
        XCTAssertTrue(app.navigationBars["Volumes & Storage"].waitForExistence(timeout: 10),
                      "The Volumes & Storage hub never opened")
    }

    /// The hub, then **Free Up Space…**, with the catalogue volume — its one candidate — selected.
    ///
    /// - Returns: The sheet's navigation bar, the candidate's row, and the sheet's **Remove 1
    ///   volume**, which asks *Remove these volumes?*.
    private func openFreeUpSpaceWithTheCatalogueVolumeSelected() throws
        -> (bar: XCUIElement, candidate: XCUIElement, ask: XCUIElement) {
        try openHub()
        let freeUp = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Free Up Space")).firstMatch
        XCTAssertTrue(scrollUntilHittable(freeUp), "The hub's Free Up Space… button is not reachable")
        freeUp.tap()
        let bar = app.navigationBars["Free Up Space"]
        XCTAssertTrue(bar.waitForExistence(timeout: 10), "The Free Up Space sheet never opened")

        let candidate = app.buttons.matching(
            NSPredicate(format: "label CONTAINS[c] %@", Self.catalogueTitle)).firstMatch
        XCTAssertTrue(candidate.waitForExistence(timeout: 10), """
            Free Up Space does not offer the seeded catalogue volume \(Self.catalogueVolumeId). Tree:
            \(app.debugDescription)
            """)
        candidate.tap()

        let ask = bar.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Remove ")).firstMatch
        XCTAssertTrue(ask.waitForExistence(timeout: 5), "The sheet's Remove button never appeared")
        XCTAssertTrue(ask.isEnabled, "The sheet's Remove button is still disabled after selecting a volume")
        return (bar, candidate, ask)
    }

    /// The hub, then **Show all N**.
    private func openVolumeList() throws {
        try openHub()
        let showAll = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Show all ")).firstMatch
        XCTAssertTrue(showAll.waitForExistence(timeout: 20), """
            The hub has no Show all row — the seeded rows did not reach the storage report. Tree:
            \(app.debugDescription)
            """)
        XCTAssertTrue(scrollUntilHittable(showAll), "The hub's Show all row is not reachable")
        showAll.tap()
        XCTAssertTrue(app.navigationBars["Volumes on This Device"].waitForExistence(timeout: 10),
                      "Volumes on This Device never opened")
    }

    /// Leaves the screen titled `title` by its Back button.
    private func goBack(from title: String) {
        let bar = app.navigationBars[title]
        XCTAssertTrue(bar.waitForExistence(timeout: 5), "\(title) is not on screen to leave")
        let back = bar.buttons.matching(
            NSPredicate(format: "identifier == %@ OR label == %@", "BackButton", "Back")).firstMatch
        (back.exists ? back : bar.buttons.element(boundBy: 0)).tap()
        XCTAssertTrue(bar.waitForNonExistence(timeout: 10), "Back did not leave \(title)")
    }

    /// Every list cell for `volumeId`, found by the status line that begins with its id.
    private func rowQuery(_ volumeId: String) -> XCUIElement {
        app.cells.containing(NSPredicate(format: "label BEGINSWITH %@", "\(volumeId) ·")).firstMatch
    }

    /// The status line of `volumeId`'s row: `id · size · …`.
    private func statusText(of volumeId: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "\(volumeId) ·")).firstMatch
    }

    /// The list cell for `volumeId`, scrolled to.
    ///
    /// It scrolls BEFORE requiring the row: the list builds cells only near the screen, and on a
    /// simulator carrying other volumes a row further down does not exist until it is scrolled to.
    private func requireRow(_ volumeId: String) throws -> XCUIElement {
        XCTAssertTrue(app.cells.firstMatch.waitForExistence(timeout: 10),
                      "Volumes on This Device lists nothing")
        let row = rowQuery(volumeId)
        XCTAssertTrue(scrollUntilHittable(row, attempts: 12), """
            No reachable row for \(volumeId) in Volumes on This Device. Tree:
            \(app.debugDescription)
            """)
        return row
    }

    /// Swipes `volumeId`'s row and taps its Remove, which asks *Remove this volume?*.
    private func askToRemove(_ volumeId: String) throws -> XCUIElement {
        let row = try requireRow(volumeId)
        row.swipeLeft()
        let remove = app.buttons["Remove"].firstMatch
        XCTAssertTrue(remove.waitForExistence(timeout: 5), "\(volumeId)'s Remove swipe action never appeared")
        remove.tap()
        return row
    }

    /// The popover *Remove this volume?* opened in, and the frame of the row that asked, read
    /// together while the popover is up.
    private func measurePopover(askedFrom row: XCUIElement, named volumeId: String)
        -> (popover: CGRect, row: CGRect) {
        let popover = app.popovers.firstMatch
        XCTAssertTrue(popover.waitForExistence(timeout: 5), """
            "Remove this volume?" did not open as a popover on iPad. Tree:
            \(app.debugDescription)
            """)
        let frames = (popover: popover.frame, row: row.frame)
        print("[VolumeRemovalTests] row \(volumeId) \(frames.row), popover \(frames.popover)")
        keepScreenshot(named: "Remove this volume? over \(volumeId)")
        return frames
    }

    /// Requires the open confirmation to carry `expected` and not `unexpected` (#777).
    private func requireDialog(saying expected: String, notSaying unexpected: String, for volumeId: String) {
        let says = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] %@", expected)).firstMatch
        XCTAssertTrue(says.waitForExistence(timeout: 5), """
            The confirmation for \(volumeId) does not say "\(expected)" (#777). Tree:
            \(app.debugDescription)
            """)
        XCTAssertFalse(app.staticTexts.matching(
            NSPredicate(format: "label CONTAINS[c] %@", unexpected)).firstMatch.exists, """
            The confirmation for \(volumeId) says "\(unexpected)", which is another kind of \
            volume's message (#777).
            """)
        // The side-loaded message's bold is Markdown; drawn as a plain string it printed its `**`.
        XCTAssertFalse(says.label.contains("*"), """
            The confirmation for \(volumeId) prints Markdown's asterisks: "\(says.label)".
            """)
    }

    /// The confirmation's destructive button, in whichever form the idiom presents it.
    private func requireConfirmButton() throws -> XCUIElement {
        let candidates = [app.popovers.buttons["Remove"], app.sheets.buttons["Remove"],
                          app.alerts.buttons["Remove"]]
        var found: XCUIElement?
        let deadline = Date().addingTimeInterval(5)
        repeat {
            found = candidates.first { $0.exists }
            if found == nil { Thread.sleep(forTimeInterval: 0.25) }
        } while found == nil && Date() < deadline
        return try XCTUnwrap(found, """
            The confirmation offered no Remove button in a popover, sheet or alert. Tree:
            \(app.debugDescription)
            """)
    }

    /// Requires *Volumes on This Device* to be still on screen with ``neighbourVolumeId`` in it:
    /// a list that popped back to the hub, or emptied, loses the removed row as well.
    private func requireListStillShowsTheNeighbour() {
        XCTAssertTrue(app.navigationBars["Volumes on This Device"].exists, """
            Volumes on This Device is no longer on screen: the removal took the whole list away, \
            not the row. Tree:
            \(app.debugDescription)
            """)
        XCTAssertTrue(rowQuery(Self.neighbourVolumeId).waitForExistence(timeout: 5), """
            \(Self.neighbourVolumeId), the removed row's neighbour, is no longer listed: the \
            removal emptied the list rather than taking out one row. Tree:
            \(app.debugDescription)
            """)
    }

    /// Waits until `element`'s label ends with `suffix`.
    private func waitForLabel(of element: XCUIElement, toEndWith suffix: String,
                              timeout: TimeInterval) -> Bool {
        let predicate = NSPredicate(format: "exists == true AND label ENDSWITH %@", suffix)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    /// Swipes the frontmost scroll view up until `element` is hittable, or gives up.
    @discardableResult
    private func scrollUntilHittable(_ element: XCUIElement, attempts: Int = 8) -> Bool {
        for _ in 0..<attempts {
            if element.exists && element.isHittable { return true }
            app.swipeUp()
        }
        return element.exists && element.isHittable
    }

    /// Why `popover` does not hang from the list row framed by `row`, or `nil` when it does.
    ///
    /// A popover from a row is centred on it, sits on ONE side of it, and has its facing edge — the
    /// one its arrow leaves from — at the row's own facing edge, within ``adjacency``.
    /// - *Centred on the row*: horizontal alignment. A list row spans the list, so a popover
    ///   centred on the list passes this too; it is necessary, not sufficient.
    /// - *Clear of the row's middle*: refuses a popover drawn over the row — where one anchored to
    ///   the next row down opens, upward across this one.
    /// - *Facing edge at the row's facing edge*: refuses one anchored a row or more away, and one
    ///   anchored to a container, which lands where the container puts it.
    ///
    /// The last two read the row's own frame, and asking from two rows is what makes them binding:
    /// a popover anchored to anything but the row lands in one place whichever row asked, and a
    /// place against two rows four apart would have to fill the space between them exactly.
    ///
    /// Measured on iPad Pro 11-inch (M5) at iOS 26.4. With the fix, the catalogue row at y 235–302
    /// drew its popover BELOW it, at 287–552, and the fourth seeded row at 503–570 drew its popover
    /// ABOVE it, at 193–518 — each facing edge 15 pt inside its row, and each centred on x 417.
    /// Anchored to the list, both drew at the top of the list (y 62–327 and 62–387; at iOS 27.0,
    /// 32–297 and 32–357), over the catalogue row's middle and more than 100 pt short of the
    /// fourth row.
    private func rowAnchorFailure(_ popover: CGRect, row: CGRect) -> String? {
        if abs(popover.midX - row.midX) > Self.adjacency {
            return "its centre is \(Int(popover.midX - row.midX)) pt across from the row's"
        }
        let above = popover.midY < row.midY
        let clearOfMiddle = above ? popover.maxY <= row.midY : popover.minY >= row.midY
        if !clearOfMiddle { return "it covers the middle of the row" }
        let gap = above ? row.minY - popover.maxY : popover.minY - row.maxY
        if abs(gap) > Self.adjacency {
            return "its \(above ? "bottom" : "top") edge is \(Int(abs(gap))) pt from the row's "
                + "\(above ? "top" : "bottom") edge"
        }
        return nil
    }

    /// Why `popover` is not presented from the toolbar `button`, or `nil` when it is: its frame
    /// reaches the button, within ``adjacency``, and spans the button's horizontal centre.
    ///
    /// A popover from a toolbar button grows out of the button and COVERS it — measured with the
    /// fix on iPad Pro 13-inch, *Remove these volumes?* drew at x 567–855 × y 274–506 over its
    /// button at 630–792 × 372–408 — so the row rule, which refuses a popover over its source, does
    /// not apply here, and neither does "directly above or below", the rule #1357 proposed. The
    /// centre condition is what refuses a popover anchored to the sheet: against unfixed `v2` it
    /// drew centred on the sheet at x 372–660 and missed its button's centre at x 711, while its
    /// frame, widened by ``adjacency``, still reached the button.
    private func buttonAnchorFailure(_ popover: CGRect, button: CGRect) -> String? {
        if !popover.insetBy(dx: -Self.adjacency, dy: -Self.adjacency).intersects(button) {
            return "it does not reach the button"
        }
        if !(popover.minX <= button.midX && button.midX <= popover.maxX) {
            return "it does not span the button's centre"
        }
        return nil
    }

    /// Keeps a screenshot in the result bundle whether the test passes or fails, so the anchor a
    /// frame check accepted can also be seen.
    private func keepScreenshot(named name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// Closes the open popover by tapping outside it.
    ///
    /// The tap lands near the dismiss region's lower-left corner, not its centre: the region
    /// covers the screen, and a popover can sit over the centre — a tap there would land on the
    /// popover, and possibly on its Remove.
    private func dismissPopover() {
        XCTAssertTrue(UITestPresentation.tapOutsidePopover(in: app), "No popover to dismiss")
        XCTAssertTrue(app.popovers.firstMatch.waitForNonExistence(timeout: 5), "The popover did not close")
    }

    /// Closes an open popover and the Free Up Space sheet, if either is open.
    ///
    /// The dismiss region is taken by its frame, the window's (`UITestPresentation.tapOutsidePopover`,
    /// L142), not by subscript: with the confirmation open over Free Up Space there are two — one for
    /// the sheet, one for the popover — and a subscript that matches two elements fails the test.
    /// Measured: it did, in `tearDown`. The last by index, which this took until L142, is under iPadOS
    /// 27.2 a region three times the window (#2251).
    private func closePresentations() {
        guard let app, app.state == .runningForeground else { return }
        if UITestPresentation.tapOutsidePopover(in: app) {
            Thread.sleep(forTimeInterval: 0.5)
        }
        let freeUpCancel = app.navigationBars["Free Up Space"].buttons["Cancel"]
        if freeUpCancel.exists { freeUpCancel.tap() }
    }
}

// MARK: - DownloadCancelAllTests (L20, #1920, HCD-2)

/// **Cancel All** above iOS's Active Downloads in Settings ▸ Volumes & Storage (L20, #1920, HCD-2).
///
/// Six catalogue volumes are queued at launch under the download seam's `hold`, so four run (the
/// concurrency limit) and two wait, and none reaches the network (`UITestBrowseSeams.downloadSeam`).
/// Cancel All asks first, naming how many; Cancel All Downloads empties the queue, and the section
/// goes; dismissing the question keeps all six. Before L20 the section had a Cancel per row and
/// nothing else, so the first test fails at its first check on that code.
///
/// Devices: an iPhone 17 and an iPad Pro 13-inch (M5), both under iOS 27.0 (the runbook's entry).
/// Neither test skips. The Mac's Cancel All, on its hub's queue line, is walked in the check copy.
///
/// Version history:
///   1.0 — L20 (#1920, HCD-2): initial implementation
@MainActor
final class DownloadCancelAllTests: XCTestCase {

    /// How many volumes the seam queues.
    private static let queued = 6

    var app: XCUIApplication!

    /// Resolves the Settings tab in whichever representation iPadOS has chosen.
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DOWNLOADS"] = "hold"
        app.launchEnvironment["FRUS_UI_TEST_QUEUE_DOWNLOADS"] = String(Self.queued)
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        app.launchArguments = UITestLaunch.arguments(startingOn: .settings)
    }

    override func tearDown() async throws {
        continueAfterFailure = true
        DownloadSeamWalk.dismissQuestion(in: app)
        UITestPresentation.dismissAnyPresentation(in: app)
        app = nil
    }

    /// Cancel All asks, naming the six, and its confirmation empties the queue.
    func testCancelAllAsksThenEmptiesTheQueue() throws {
        app.launch()
        DownloadSeamWalk.settleAfterLaunch(in: app)
        DownloadSeamWalk.openHub(in: app, navigator: navigator)

        let cancelAll = app.buttons["settings.hub.active.cancelAll"].firstMatch
        XCTAssertTrue(cancelAll.waitForExistence(timeout: 30), """
            Active Downloads shows no Cancel All with \(Self.queued) volumes queued: before L20 it had a \
            Cancel per row and nothing else.
            """)
        // A form is lazy, so the rows below the fold are not in the tree: the question's title is
        // where the count is read.
        XCTAssertTrue(DownloadSeamWalk.rowCancels(in: app).firstMatch.exists, "Active Downloads lists no volume")

        cancelAll.tap()
        let confirm = app.buttons["Cancel All Downloads"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 10), "Cancel All did not ask first")
        XCTAssertTrue(app.staticTexts["Stop downloading \(Self.queued) volumes?"].firstMatch.exists,
                      "the question does not name the \(Self.queued) volumes the seam queued")
        // Kept for a reader of the result bundle: the question, and the button it hangs on.
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "cancel-all-question"
        shot.lifetime = .keepAlways
        add(shot)
        confirm.tap()

        XCTAssertTrue(cancelAll.waitForNonExistence(timeout: 15), "Cancel All stayed after it emptied the queue")
        XCTAssertTrue(DownloadSeamWalk.rowCancels(in: app).firstMatch.waitForNonExistence(timeout: 15),
                      "Active Downloads still lists a volume after Cancel All Downloads")
    }

    /// Dismissing the question stops nothing.
    func testDismissingTheQuestionKeepsTheQueue() throws {
        app.launch()
        DownloadSeamWalk.settleAfterLaunch(in: app)
        DownloadSeamWalk.openHub(in: app, navigator: navigator)

        let cancelAll = app.buttons["settings.hub.active.cancelAll"].firstMatch
        XCTAssertTrue(cancelAll.waitForExistence(timeout: 30), "Active Downloads shows no Cancel All")
        cancelAll.tap()
        let confirm = app.buttons["Cancel All Downloads"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 10), "Cancel All did not ask first")
        DownloadSeamWalk.dismissQuestion(in: app)
        XCTAssertTrue(confirm.waitForNonExistence(timeout: 10), "the question did not close")

        // Asked again, the question still names all six.
        Thread.sleep(forTimeInterval: 1)
        XCTAssertTrue(cancelAll.waitForExistence(timeout: 5), "Cancel All went though nothing was cancelled")
        cancelAll.tap()
        XCTAssertTrue(confirm.waitForExistence(timeout: 10), "Cancel All did not ask again")
        XCTAssertTrue(app.staticTexts["Stop downloading \(Self.queued) volumes?"].firstMatch.exists,
                      "dismissing Cancel All's question stopped downloads")
        DownloadSeamWalk.dismissQuestion(in: app)
    }
}

// MARK: - OnboardingBackCancelsDownloadsTests (L20, #1920, HCD-2)

/// Back from onboarding's Ready step stops the downloads Continue queued (L20, #1920, HCD-2).
///
/// Corpus, the preselected scope, queues every catalogue volume on Continue, held by the download
/// seam. Back, then Skip, then Finish reaches the app; Settings ▸ Volumes & Storage then lists no
/// Active Downloads. Before L20 Back only changed the step, so the whole series stayed queued and the
/// hub listed it: the test fails at its last check on that code. It reads the hub, not the Ready
/// step's sentence, since the sentence also turns on volumes already on the simulator.
///
/// Devices: an iPhone 17 and an iPad Pro 13-inch (M5), both under iOS 27.0. It never skips.
///
/// Version history:
///   1.0 — L20 (#1920, HCD-2): initial implementation
///   1.1 — R14: Back is tapped once the Ready step stands still; on an iPhone 17 a tap 39 points above it, where it was
///          on its way in, left the step as it was
@MainActor
final class OnboardingBackCancelsDownloadsTests: XCTestCase {

    var app: XCUIApplication!

    /// Resolves the Settings tab in whichever representation iPadOS has chosen.
    private lazy var navigator = TabBarNavigator { [unowned self] in self.app }

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DOWNLOADS"] = "hold"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        // Onboarding is the surface under test, so the launch says it has NOT been completed.
        var arguments = UITestLaunch.arguments(startingOn: .settings)
        if let flag = arguments.firstIndex(of: "-hasCompletedOnboarding") { arguments[flag + 1] = "0" }
        app.launchArguments = arguments
    }

    override func tearDown() async throws {
        continueAfterFailure = true
        UITestPresentation.dismissAnyPresentation(in: app)
        app = nil
    }

    func testBackFromReadyStopsWhatContinueQueued() throws {
        app.launch()

        let getStarted = app.buttons["Get Started"].firstMatch
        XCTAssertTrue(getStarted.waitForExistence(timeout: 30), "Onboarding's welcome step did not appear")
        getStarted.tap()

        // Corpus is the step's own default, so Continue queues every catalogue volume.
        let continueButton = app.buttons["Continue"].firstMatch
        XCTAssertTrue(continueButton.waitForExistence(timeout: 10), "The Add Volumes step has no Continue")
        continueButton.tap()

        let finish = app.buttons["Finish"].firstMatch
        XCTAssertTrue(finish.waitForExistence(timeout: 60), "Continue did not reach the Ready step")
        let back = app.buttons["Back"].firstMatch
        XCTAssertTrue(back.exists, "The Ready step has no Back")
        // Ready fades in while its card moves to its place. A tap where Back stood on the way lands on the card.
        var frame = back.frame
        for _ in 0..<10 {
            Thread.sleep(forTimeInterval: 0.3)
            let now = back.frame
            if now == frame { break }
            frame = now
        }
        back.tap()

        let skip = app.buttons["Skip"].firstMatch
        XCTAssertTrue(skip.waitForExistence(timeout: 10), "Back did not return to the Add Volumes step")
        Thread.sleep(forTimeInterval: 1)
        skip.tap()
        XCTAssertTrue(finish.waitForExistence(timeout: 10), "Skip did not reach the Ready step")
        finish.tap()

        DownloadSeamWalk.settleAfterLaunch(in: app)
        DownloadSeamWalk.openHub(in: app, navigator: navigator)
        // Give the hub time to draw a queue, were there one.
        Thread.sleep(forTimeInterval: 3)
        XCTAssertFalse(app.staticTexts["Active Downloads"].firstMatch.exists, """
            Volumes & Storage lists Active Downloads after Back from Ready: Back left the whole \
            series queued, as it did before L20.
            """)
        XCTAssertEqual(DownloadSeamWalk.rowCancels(in: app).count, 0)
    }
}

// MARK: - OnboardingTextSizeFitTests (L152, the owner's answer 672)

/// Onboarding's three steps at the default text size and at three accessibility sizes (L152, the owner's
/// answer 672).
///
/// On an iPhone SE at AX5 a reader could reach Add Volumes and not leave it: its Continue, Skip and Back
/// were drawn below the screen, on a card 504 points wide, and the welcome showed 10 of Get Started's 155
/// points. At AX3 the card was 396 points wide on the 375-point screen, so its question, its choices, Back
/// and Continue were cut at the edges. Each of the first four tests walks the way a reader takes at one
/// text size: Get Started, Skip and Finish. Before each tap it requires the step's buttons whole inside the
/// window, and at Add Volumes the question and the choices inside the window's width too. The walk ends
/// when Finish closes onboarding. AX1 is the first size at which the buttons stack.
///
/// **The fifth opens each list at AX5.** *Subseries* and *Volume* open a list above the dock, and on a phone
/// the step's words scroll above its buttons there. L152's first build scrolled them in two regions, the
/// question with its choices and the caption. On an iPhone SE the caption's region had no height, so a reader
/// couldn't reach its words, and on an iPhone 17 it was 47 points, under one line of them. Where a scroll view
/// holds the dock's words, the test requires each such region at least one line of the reader's text tall, and
/// drags each until its last line shows, with the choices whole on the way. Where none does, as on an iPad mini,
/// whose words fit with a list open, it requires them whole on the screen and ending above the top of the
/// buttons less the dock's spacing, past it by no more than the point the dock may draw them past their frame.
///
/// **A scroll view only where the words don't fit.** L152's first builds drew Welcome's and Ready's words in a
/// scroll view at the default size on an iPhone 17, and Welcome's at AX3, though they fit: each view's texts ended
/// within a point of its foot. Its bar flashed with nothing to scroll, and it bounced when dragged. A later build
/// still drew Welcome's at AX3 there, in a scroll view a point short of them (L152's run o7). Each walk first finds
/// the step's words by its title, so a step it didn't read can't pass. It then requires that no step draws them in
/// a scroll view at the default size, as 1.1 drew none there, and that at every size a scroll view holding them has
/// more than a point and a half of them below its foot: the dock draws words within two points of fitting as they
/// are, and a pixel's rounding is at most half a point. Each step's line also prints where its words end, against
/// the top of its buttons.
///
/// **Each accessibility size proves it took effect** by the welcome's title, which must be taller there
/// than at the default size: a category name the system doesn't know draws at the default size, and a
/// walk at that size says nothing.
///
/// Every frame is read from one accessibility snapshot of each step, and every run prints
/// `[Onboarding fit]` lines with the frames, pass or fail.
///
/// Devices: an iPhone SE (3rd generation) and an iPhone 17, both under iOS 27.0. It never skips.
///
/// Version history:
///   1.3 — L152: a scroll view holding the words must have more than a point and a half of them below its foot;
///         where none holds them with a list open, the fifth test requires them whole above the buttons
///   1.2 — L152: each walk finds the step's words, then requires no scroll view holding them at the default size,
///         and none holding words that fit; each step's line prints where its words end
///   1.1 — L152 (the orchestrator's go on L152's finding): the fifth test, each list open at AX5, whose regions hold
///         at least one line of the reader's text
///   1.0 — L152 (the owner's answer 672): initial implementation
@MainActor
final class OnboardingTextSizeFitTests: XCTestCase {

    var app: XCUIApplication!

    /// The welcome title's height at the default size, read once a run: by the default size's test, or
    /// first by whichever accessibility size's test runs alone.
    private static var defaultTitleHeight: CGFloat = 0

    override func setUp() async throws {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        continueAfterFailure = true
        if let app { UITestPresentation.dismissAnyPresentation(in: app) }
        app = nil
    }

    /// The control: at the default size every step is whole.
    func testAReaderGetsThroughAtTheDefaultSize() throws {
        try walk(at: nil, named: "L")
    }

    /// AX1, the first size at which the buttons stack.
    func testAReaderGetsThroughAtTheFirstAccessibilitySize() throws {
        try walk(at: "UICTContentSizeCategoryAccessibilityM", named: "AX1")
    }

    /// At AX3 Add Volumes' card ran past both edges of an iPhone SE.
    func testAReaderGetsThroughAtTheMiddleAccessibilitySize() throws {
        try walk(at: "UICTContentSizeCategoryAccessibilityXL", named: "AX3")
    }

    /// At AX5 Add Volumes' buttons were below an iPhone SE's screen.
    func testAReaderGetsThroughAtTheLargestAccessibilitySize() throws {
        try walk(at: "UICTContentSizeCategoryAccessibilityXXXL", named: "AX5")
    }

    /// At AX5, with a list open above the dock, the caption of L152's first build had no room on an iPhone SE, and
    /// less than a line on an iPhone 17.
    func testWithAListOpenTheWordsStayWithinReachAtTheLargestAccessibilitySize() throws {
        try openEachList(at: "UICTContentSizeCategoryAccessibilityXXXL", named: "AX5")
    }

    // MARK: The walk

    private func walk(at category: String?, named size: String) throws {
        let welcome = try launchToTheWelcome(at: category, named: size)
        welcome.requireWhole(["Get Started"])
        welcome.requireAScrollViewOnlyWhereTheWordsDontFit(atTheDefaultSize: category == nil)
        app.buttons["Get Started"].firstMatch.tap()

        let addVolumes = try step("Add Volumes", at: size, waitingFor: "Skip")
        addVolumes.requireWhole(["Continue", "Skip", "Back"])
        addVolumes.requireInsideTheWidth(text: OnboardingFitReading.scopeTitle)
        addVolumes.requireTheChoicesInsideTheWidth()
        addVolumes.requireAScrollViewOnlyWhereTheWordsDontFit(atTheDefaultSize: category == nil)
        app.buttons["Skip"].firstMatch.tap()

        let ready = try step("Ready", at: size, waitingFor: "Finish")
        ready.requireWhole(["Finish", "Back"])
        ready.requireAScrollViewOnlyWhereTheWordsDontFit(atTheDefaultSize: category == nil)
        let finish = app.buttons["Finish"].firstMatch
        finish.tap()
        XCTAssertTrue(finish.waitForNonExistence(timeout: 20), "Finish did not close onboarding at \(size)")
    }

    /// Launches at `category` and reads the welcome. At an accessibility size it requires the welcome's title taller
    /// than at the default size, read first by a launch of its own when this run has no reading of it yet.
    private func launchToTheWelcome(at category: String?, named size: String) throws -> OnboardingFitReading {
        if category != nil, Self.defaultTitleHeight == 0 {
            launch(at: nil)
            Self.defaultTitleHeight = try step("Welcome", at: "L", waitingFor: "Get Started")
                .frame(ofText: OnboardingFitReading.welcomeTitle).height
            app.terminate()
        }
        launch(at: category)

        let welcome = try step("Welcome", at: size, waitingFor: "Get Started")
        let title = try welcome.frame(ofText: OnboardingFitReading.welcomeTitle)
        if category == nil {
            Self.defaultTitleHeight = title.height
        } else {
            XCTAssertGreaterThan(title.height, Self.defaultTitleHeight + 1, """
                At \(size) the welcome's title is \(title.height) points tall, no taller than at the default size \
                (\(Self.defaultTitleHeight)): the content-size category did not take effect, so this run says nothing.
                """)
        }
        return welcome
    }

    // MARK: A list open

    /// The least height a region of the dock's words may have at any text size: the least a finger can drag.
    private static let leastDragHeight: CGFloat = 44

    /// Opens *Subseries*' list and then *Volume*'s, each on a launch of its own, so the second starts unscrolled.
    private func openEachList(at category: String, named size: String) throws {
        for choice in ["Subseries", "Volume"] {
            if let app { app.terminate() }
            _ = try launchToTheWelcome(at: category, named: size)
            app.buttons["Get Started"].firstMatch.tap()
            _ = try step("Add Volumes", at: size, waitingFor: "Skip")
            app.buttons[choice].firstMatch.tap()
            try requireTheWordsWithinReach(with: choice, at: size)
        }
    }

    /// With `choice`'s list open: each scrolling region of the dock's words at least one line of the reader's text
    /// tall and never under `leastDragHeight`, or, where none holds them, the words whole above the buttons; and the
    /// buttons whole. Then each region is dragged until its last text shows, and the choices must have shown whole on
    /// the way, with `choice` still chosen.
    private func requireTheWordsWithinReach(with choice: String, at size: String) throws {
        let name = "Add Volumes, \(choice)"
        var reading = try step(name, at: size, waitingFor: "Skip")
        let regions = reading.wordRegions
        if regions.isEmpty {
            reading.requireTheWordsWholeAboveTheButtons()
        }
        // One line of the reader's text: Skip's label is one line in the body style, and the dock's words are in it,
        // the question, or smaller, the caption.
        let line = try reading.frame(ofButton: "Skip").height
        let least = max(Self.leastDragHeight, line)
        for region in regions {
            XCTAssertGreaterThanOrEqual(region.frame.height, least, """
                With \(choice)'s list open at \(size), a scrolling region of the dock's words is \(region.frame.height) \
                points tall (y \(region.frame.minY) to \(region.frame.maxY)), under \(least): one line of the reader's \
                text is \(line) points at this size, Skip's label. It holds «\(region.texts.last?.label ?? "")», which a \
                reader can't read a whole line of.
                """)
        }
        reading.requireWhole(["Continue", "Skip", "Back"])

        var choicesShown = reading.choicesShowWhole
        var drags = 0
        for index in regions.indices {
            while reading.lastTextBelow(regionAt: index) != nil, drags < 24 {
                dragUp(in: reading.wordRegions[index].frame, avoiding: reading.choicesFrame)
                drags += 1
                reading = try OnboardingFitReading(app: app, step: "\(name), drag \(drags)", size: size)
                print(reading.logLine)
                XCTAssertEqual(reading.wordRegions.count, regions.count, """
                    With \(choice)'s list open at \(size), the dock's scrolling regions changed while its words were \
                    dragged, from \(regions.count) to \(reading.wordRegions.count).
                    """)
                choicesShown = choicesShown || reading.choicesShowWhole
            }
            let unseen = reading.lastTextBelow(regionAt: index)
            XCTAssertNil(unseen, """
                With \(choice)'s list open at \(size), the last line of «\(unseen?.label ?? "")» never came into view \
                in its region after \(drags) drags.
                """)
        }
        XCTAssertTrue(choicesShown, """
            With \(choice)'s list open at \(size), the choices never showed whole while the dock's words were dragged.
            """)
        XCTAssertTrue(app.buttons[choice].firstMatch.isSelected,
                      "Dragging the dock's words at \(size) changed the choice from \(choice)")
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "Onboarding fit, \(name), dragged, \(size)"
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// Drags the words in `region` up by half its height, slowly, so they rest where the finger leaves them. The
    /// finger lands where the choices aren't, so the drag scrolls the words and never picks a choice.
    private func dragUp(in region: CGRect, avoiding choices: CGRect?) {
        let landing = [0.85, 0.6, 0.95, 0.4].map { region.minY + region.height * $0 }.first { y in
            guard let choices else { return true }
            return y < choices.minY - 8 || y > choices.maxY + 8
        } ?? region.maxY - 4
        let lift = max(region.minY + 2, landing - region.height / 2)
        let origin = app.coordinate(withNormalizedOffset: .zero)
        let start = origin.withOffset(CGVector(dx: region.midX, dy: landing))
        let end = origin.withOffset(CGVector(dx: region.midX, dy: lift))
        start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.3)
    }

    /// Waits for the step's button, lets the step settle, and reads it from one snapshot.
    private func step(_ name: String, at size: String, waitingFor button: String) throws -> OnboardingFitReading {
        XCTAssertTrue(app.buttons[button].firstMatch.waitForExistence(timeout: 30),
                      "Onboarding never showed \(name) at \(size): its \(button) is not in the tree")
        Thread.sleep(forTimeInterval: 1.5)
        let reading = try OnboardingFitReading(app: app, step: name, size: size)
        print(reading.logLine)
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = "Onboarding fit, \(name), \(size)"
        shot.lifetime = .keepAlways
        add(shot)
        return reading
    }

    /// Launches into onboarding at `category` (`nil`: the device's own size), with downloads held by the seam.
    private func launch(at category: String?) {
        app = XCUIApplication()
        app.launchEnvironment["FRUS_UI_TEST_MODE"] = "1"
        app.launchEnvironment["FRUS_UI_TEST_DOWNLOADS"] = "hold"
        app.launchEnvironment["FRUS_UI_TEST_DISABLE_ANIMATIONS"] = "1"
        // Onboarding is the surface under test, so the launch says it has NOT been completed.
        var arguments = UITestLaunch.arguments(startingOn: .browse, contentSizeCategory: category)
        if let flag = arguments.firstIndex(of: "-hasCompletedOnboarding") { arguments[flag + 1] = "0" }
        app.launchArguments = arguments
        app.launch()
    }
}

/// One onboarding step as the accessibility tree has it: the window, every button, text and segmented
/// control by frame, and every scroll view with the texts in it, read from one snapshot
/// (`OnboardingTextSizeFitTests`).
@MainActor
struct OnboardingFitReading {

    /// The welcome step's title (`OnboardingCopy.welcomeTitle`).
    static let welcomeTitle = "Welcome to FRUS Explorer"
    /// Add Volumes' question (`OnboardingCopy.scopeTitle`).
    static let scopeTitle = "What would you like to download?"
    /// Ready's title (`OnboardingCopy.readyTitle`).
    static let readyTitle = "You\u{2019}re all set"
    /// Each step's title, the first of its words, by the step's name in a walk. A reading named after a step and a
    /// comma, such as the fifth test's *Add Volumes, Subseries*, is that step's.
    static let titles = ["Welcome": welcomeTitle, "Add Volumes": scopeTitle, "Ready": readyTitle]
    /// The dock's buttons, on every step.
    static let dockButtons = ["Get Started", "Continue", "Skip", "Back", "Finish"]
    /// The space between the dock's words and its buttons (`OnboardingView.dockLayout`).
    static let dockSpacing: CGFloat = 14
    /// How much shorter than they draw `OnboardingView.dockLayout`'s middle choice reports the dock's words: words
    /// within this of fitting are drawn as they are, at most half of it past their frame above and below.
    static let fitTolerance: CGFloat = 2

    private struct Item {
        let type: XCUIElement.ElementType
        let label: String
        let frame: CGRect
        /// The index in `regions` of the innermost scroll view holding it, if any.
        let region: Int?
        /// Whether a button holds it.
        let inButton: Bool
    }

    /// A scroll view, and the texts in it outside any button, in the tree's order.
    struct Region {
        /// The scroll view's frame: the part of its content a reader sees.
        let frame: CGRect
        /// Its texts, each with the frame of its whole content, seen or not.
        let texts: [(label: String, frame: CGRect)]
    }

    private let window: CGRect
    private let items: [Item]
    private let regions: [Region]
    private let step: String
    private let size: String

    /// Reads `step` at `size` from one snapshot of `app`.
    init(app: XCUIApplication, step: String, size: String) throws {
        self.step = step
        self.size = size
        window = app.windows.firstMatch.frame
        var found: [Item] = []
        var frames: [CGRect] = []
        var texts: [[(label: String, frame: CGRect)]] = []
        func visit(_ node: XCUIElementSnapshot, region: Int?, inButton: Bool) {
            var region = region
            if node.elementType == .scrollView {
                frames.append(node.frame)
                texts.append([])
                region = frames.count - 1
            }
            switch node.elementType {
            case .button, .staticText, .segmentedControl:
                found.append(Item(type: node.elementType, label: node.label, frame: node.frame, region: region,
                                  inButton: inButton))
            default:
                break
            }
            if node.elementType == .staticText, let region, !inButton {
                texts[region].append((node.label, node.frame))
            }
            let buttoned = inButton || node.elementType == .button
            node.children.forEach { visit($0, region: region, inButton: buttoned) }
        }
        visit(try app.snapshot(), region: nil, inButton: false)
        items = found
        regions = zip(frames, texts).map { Region(frame: $0, texts: $1) }
    }

    /// The scroll views that hold the dock's words: every one whose top is no higher than the top of the one that
    /// holds Add Volumes' question, or than the question's own top where none holds it. A list open above the dock is
    /// higher, and holds rows, not texts.
    var wordRegions: [Region] {
        let holder = regions.first { region in region.texts.contains { $0.label == Self.scopeTitle } }
        let question = items.first { $0.type == .staticText && $0.label == Self.scopeTitle }
        guard let top = holder?.frame.minY ?? question?.frame.minY else { return [] }
        return regions.filter { $0.frame.minY >= top - 0.5 }
    }

    /// The scope's choices' frame, if the step has them.
    var choicesFrame: CGRect? {
        items.first { $0.type == .segmentedControl }?.frame
    }

    /// The last text of the word region at `index` when its foot is still below the region's, so its last line is
    /// out of view; `nil` once it shows, or when the region holds no text.
    func lastTextBelow(regionAt index: Int) -> (label: String, frame: CGRect)? {
        guard wordRegions.indices.contains(index) else { return nil }
        let region = wordRegions[index]
        guard let last = region.texts.max(by: { $0.frame.maxY < $1.frame.maxY }) else { return nil }
        return last.frame.maxY > region.frame.maxY + 0.5 ? last : nil
    }

    /// Whether the scope's choices show whole: inside the scroll view that holds them, or inside the window when none
    /// does.
    var choicesShowWhole: Bool {
        guard let choices = items.first(where: { $0.type == .segmentedControl }) else { return false }
        let bounds = choices.region.map { regions[$0].frame } ?? window
        return choices.frame.minY >= bounds.minY - 0.5 && choices.frame.maxY <= bounds.maxY + 0.5
    }

    /// The frames this step's checks read, for the run's log.
    var logLine: String {
        let read = items.filter { item in
            (item.type == .button && Self.dockButtons.contains(item.label)) || item.type == .segmentedControl
                || (item.type == .staticText && [Self.welcomeTitle, Self.scopeTitle].contains(item.label))
        }.map { item -> String in
            let name = item.type == .segmentedControl ? "choices" : "«\(item.label)»"
            return "\(name) x \(Int(item.frame.minX))–\(Int(item.frame.maxX)) y \(Int(item.frame.minY))–\(Int(item.frame.maxY))"
        }
        let scrolls = regions.map { region -> String in
            let held = region.texts.first.map { "«\($0.label.prefix(24))»" } ?? "no text"
            let foot = region.texts.map { $0.frame.maxY }.max().map { ", its texts' foot at y \(Int($0))" } ?? ""
            return "scroll y \(Int(region.frame.minY))–\(Int(region.frame.maxY)) x \(Int(region.frame.minX))–"
                + "\(Int(region.frame.maxX)) holding \(held)\(foot)"
        }
        let end = wordsFootAndButtonsTop.map { measured in
            "the words end at y " + String(format: "%.1f", measured.foot) + ", "
                + String(format: "%.1f", measured.top - measured.foot) + " points above the buttons' top"
        }
        return "[Onboarding fit] \(size) \(step): window \(Int(window.width))x\(Int(window.height)); "
            + (read + scrolls + [end].compactMap { $0 }).joined(separator: "; ")
    }

    /// The step's words: its title and every text at or below the title's top outside a button, in the tree's order;
    /// none when the step's title isn't in the tree.
    private var words: [Item] {
        guard let name = Self.titles.first(where: { step == $0.key || step.hasPrefix($0.key + ",") })?.value,
              let title = items.first(where: { $0.type == .staticText && $0.label == name }) else { return [] }
        return items.filter { $0.type == .staticText && !$0.inButton && $0.frame.minY >= title.frame.minY - 0.5 }
    }

    /// Where the step's words end on the screen, against the top of its buttons: the foot of the scroll view holding
    /// the last of them, or the last line's own foot where no scroll view holds it.
    private var wordsFootAndButtonsTop: (foot: CGFloat, top: CGFloat)? {
        let tops = items.filter { $0.type == .button && Self.dockButtons.contains($0.label) }.map { $0.frame.minY }
        let feet = words.map { word in word.region.map { regions[$0].frame.maxY } ?? word.frame.maxY }
        guard let top = tops.min(), let foot = feet.max() else { return nil }
        return (foot: foot, top: top)
    }

    /// Fails when the step's words aren't in the tree, so a step the snapshot didn't read can't pass. Then fails for
    /// each scroll view holding them whose texts end within a point and a half of its foot. The dock draws words within
    /// `fitTolerance` of fitting as they are, and a pixel's rounding is at most half a point, so such a scroll view
    /// holds words that fit: its bar flashes as the step appears, with next to nothing to scroll. At the default size
    /// it fails for any scroll view holding them, since 1.1 drew the dock's words as they are there.
    func requireAScrollViewOnlyWhereTheWordsDontFit(atTheDefaultSize: Bool,
                                                    file: StaticString = #filePath, line: UInt = #line) {
        let words = self.words
        guard !words.isEmpty else {
            XCTFail("\(step) at \(size) has no «\(Self.titles[step] ?? step)» in the tree, so its words weren't read",
                    file: file, line: line)
            return
        }
        for index in Set(words.compactMap { $0.region }).sorted() {
            let region = regions[index]
            guard let foot = region.texts.map({ $0.frame.maxY }).max() else { continue }
            if atTheDefaultSize {
                XCTFail("""
                    At the default size \(step) draws its words in a scroll view (y \(region.frame.minY) to \
                    \(region.frame.maxY), its texts' foot at y \(foot)), where 1.1 drew them as they are.
                    """, file: file, line: line)
            } else {
                // Less half a point: a pixel's rounding at 2x.
                XCTAssertGreaterThan(foot, region.frame.maxY + Self.fitTolerance - 0.5, """
                    At \(size) \(step)'s words end at y \(foot), within \(Self.fitTolerance - 0.5) points of the foot \
                    of the scroll view holding them (y \(region.frame.maxY)): they fit, yet its bar flashes.
                    """, file: file, line: line)
            }
        }
    }

    /// Where no scroll view holds the step's words: fails unless they're whole on the screen and end above the top of
    /// its buttons less the dock's spacing, past it by no more than half of `fitTolerance`. On an iPad mini at AX5
    /// they fit there with a list open; where they don't, a reader can't reach all of them.
    func requireTheWordsWholeAboveTheButtons(file: StaticString = #filePath, line: UInt = #line) {
        guard let top = words.map({ $0.frame.minY }).min(), let measured = wordsFootAndButtonsTop else {
            XCTFail("\(step) at \(size) has no title or no buttons in the tree, so its words weren't read",
                    file: file, line: line)
            return
        }
        XCTAssertTrue(top >= window.minY - 0.5 && measured.foot <= window.maxY + 0.5, """
            At \(size) \(step) holds its words in no scroll view, and they run from y \(top) to \(measured.foot), \
            past the screen's y \(window.minY) to \(window.maxY): a reader can't reach all of them.
            """, file: file, line: line)
        XCTAssertLessThanOrEqual(measured.foot, measured.top - Self.dockSpacing + Self.fitTolerance / 2, """
            At \(size) \(step) holds its words in no scroll view, and they end at y \(measured.foot), under the top \
            of its buttons (y \(measured.top)) less the dock's spacing: a reader can't reach their last line.
            """, file: file, line: line)
    }

    /// The frame of the text that reads `label`.
    func frame(ofText label: String) throws -> CGRect {
        try XCTUnwrap(items.first { $0.type == .staticText && $0.label == label }?.frame,
                      "\(step) at \(size) has no text «\(label)»")
    }

    /// The frame of the button that reads `label`.
    func frame(ofButton label: String) throws -> CGRect {
        try XCTUnwrap(items.first { $0.type == .button && $0.label == label }?.frame,
                      "\(step) at \(size) has no \(label)")
    }

    /// Fails for each button in `labels` that is missing or not whole inside the window.
    func requireWhole(_ labels: [String], file: StaticString = #filePath, line: UInt = #line) {
        for label in labels {
            guard let button = items.first(where: { $0.type == .button && $0.label == label }) else {
                XCTFail("\(step) at \(size) has no \(label)", file: file, line: line)
                continue
            }
            XCTAssertTrue(inside(button.frame, vertically: true), """
                At \(size) \(step)'s \(label) is not whole on the screen: its frame runs x \(button.frame.minX) to \
                \(button.frame.maxX), y \(button.frame.minY) to \(button.frame.maxY), in a window of \
                \(window.width) by \(window.height). A reader can't see it whole, or can't reach it.
                """, file: file, line: line)
        }
    }

    /// Fails when the text that reads `label` runs past either edge of the window.
    func requireInsideTheWidth(text label: String, file: StaticString = #filePath, line: UInt = #line) {
        guard let text = items.first(where: { $0.type == .staticText && $0.label == label }) else {
            XCTFail("\(step) at \(size) has no text «\(label)»", file: file, line: line)
            return
        }
        XCTAssertTrue(inside(text.frame, vertically: false), """
            At \(size) \(step)'s «\(label)» runs past the window's edge: x \(text.frame.minX) to \(text.frame.maxX) \
            in a window \(window.width) wide.
            """, file: file, line: line)
    }

    /// Fails when the scope's choices run past either edge of the window.
    func requireTheChoicesInsideTheWidth(file: StaticString = #filePath, line: UInt = #line) {
        guard let choices = items.first(where: { $0.type == .segmentedControl }) else {
            XCTFail("\(step) at \(size) has no choices", file: file, line: line)
            return
        }
        XCTAssertTrue(inside(choices.frame, vertically: false), """
            At \(size) \(step)'s choices run past the window's edge: x \(choices.frame.minX) to \
            \(choices.frame.maxX) in a window \(window.width) wide.
            """, file: file, line: line)
    }

    private func inside(_ frame: CGRect, vertically: Bool) -> Bool {
        let across = frame.minX >= window.minX - 0.5 && frame.maxX <= window.maxX + 0.5
        guard vertically else { return across }
        return across && frame.minY >= window.minY - 0.5 && frame.maxY <= window.maxY + 0.5
    }
}

// MARK: - The walks the download seam's suites share

/// Steps `DownloadCancelAllTests` and `OnboardingBackCancelsDownloadsTests` share.
@MainActor
enum DownloadSeamWalk {

    /// Settings ▸ Volumes & Storage.
    ///
    /// - Parameters:
    ///   - app: The running app.
    ///   - navigator: The suite's tab navigator.
    static func openHub(in app: XCUIApplication, navigator: TabBarNavigator) {
        if !app.navigationBars["Settings"].waitForExistence(timeout: 20) {
            let outcome = navigator.select(.settings, resolveTimeout: 20)
            XCTAssertTrue(outcome.tapped, "The Settings tab could not be selected")
        }
        let pane = app.buttons["Volumes & Storage"].firstMatch
        XCTAssertTrue(pane.waitForExistence(timeout: 10), "Settings has no Volumes & Storage row")
        pane.tap()
        XCTAssertTrue(app.navigationBars["Volumes & Storage"].waitForExistence(timeout: 10),
                      "The Volumes & Storage hub never opened")
    }

    /// Waits out an indexing pass a launch starts, and pages through the FRUS Research Guide's sheet,
    /// which opens by itself at a simulator's first index (`VolumeRemovalTests.settleAfterLaunch()`).
    static func settleAfterLaunch(in app: XCUIApplication) {
        let banner = app.staticTexts.matching(
            NSPredicate(format: "label MATCHES %@", "Volume [0-9]+ of [0-9]+")).firstMatch
        if banner.waitForExistence(timeout: 3) {
            _ = banner.waitForNonExistence(timeout: 240)
        }
        Thread.sleep(forTimeInterval: 1)
        let start = app.buttons["Start exploring"]
        let next = app.buttons["Next"]
        let firstPage = app.staticTexts["The Official Record of American Foreign Policy"]
        guard start.exists || (next.exists && firstPage.exists) else { return }
        var pages = 0
        while !start.exists, pages < 20 {
            guard next.waitForExistence(timeout: 2), next.isHittable else { break }
            next.tap()
            pages += 1
            Thread.sleep(forTimeInterval: 0.8)
        }
        if start.waitForExistence(timeout: 2), start.isHittable { start.tap() }
        _ = start.waitForNonExistence(timeout: 3)
    }

    /// Each queued volume's own Cancel, which VoiceOver names "Cancel download for <volume>".
    static func rowCancels(in app: XCUIApplication) -> XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Cancel download for"))
    }

    /// Closes Cancel All's question without stopping anything: Keep Downloading where the question
    /// shows it, as an action sheet does, and otherwise a tap beside the popover, which iOS 27 shows
    /// in place of an action sheet on an iPhone too and which carries no cancel button.
    ///
    /// The tap is at the dismiss region's lower-left corner, as `VolumeRemovalTests` closes its
    /// popovers: at the region's middle it met the popover itself, which hangs below Cancel All, and
    /// the question stayed (iPhone 17, iOS 27.0, the suite's first run).
    static func dismissQuestion(in app: XCUIApplication?) {
        guard let app, app.state == .runningForeground else { return }
        let keep = app.buttons["Keep Downloading"].firstMatch
        if keep.exists && keep.isHittable {
            keep.tap()
            return
        }
        if UITestPresentation.tapOutsidePopover(in: app) {
            Thread.sleep(forTimeInterval: 0.5)
        }
    }
}

// MARK: - UpdateReviewNewDocumentsTests

/// Settings ▸ Volumes & Storage ▸ After an Update, once an update has added documents to a volume (L186, #2356): the volume's
/// row, the list it opens, a document opened from the list, and the list put away. Then the line for a document it changed,
/// which carries none of the reader's research, put away by a button of its own.
///
/// `FRUS_UI_TEST_SEED_UPDATE=1` has the app take in the browse fixture and then the same file with one more chapter and one
/// document corrected, through the pipeline's own passes, before Settings can be opened. Which passes name a document is
/// `UpdateAdditionsTests`' to say.
///
/// On the code before L186 the section reads "No changes waiting", and the suite fails at the volume's row.
///
/// Version history:
///   1.0 — L186: initial implementation
@MainActor
final class UpdateReviewNewDocumentsTests: XCTestCase {

    private static let volumeId = "frus1961-63v06"
    private static let addedDocuments = ["UI Test Added Document Alpha", "UI Test Added Document Beta"]

    private var app: XCUIApplication!
    private lazy var navigator = TabBarNavigator(app: { self.app })

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = UITestLaunch.arguments(startingOn: .settings)
        app.launchEnvironment = ["FRUS_UI_TEST_MODE": "1", "FRUS_UI_TEST_DISABLE_ANIMATIONS": "1",
                                 "FRUS_UI_TEST_SEED_VOLUME": Self.volumeId, "FRUS_UI_TEST_SEED_UPDATE": "1"]
        app.launch()
        // The fixture and its update are two passes, which the app counts as a queue, and a queue's guide opens over Settings.
        DownloadSeamWalk.settleAfterLaunch(in: app)
    }

    override func tearDown() async throws {
        app.terminate()
        app = nil
    }

    /// The volume's row in After an Update.
    private var row: XCUIElement { app.buttons["settings.updateReview.new.\(Self.volumeId)"].firstMatch }

    /// The first text that begins with `words`. A status row is one element, with its name and its sentence in one label.
    private func text(_ words: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", words)).firstMatch
    }

    /// Drags Volumes & Storage up until `element` stands clear of the bars. Not at the window's edge, where a drag takes hold
    /// of the scroll bar.
    private func bring(_ element: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        let window = app.windows.firstMatch
        for _ in 0..<20 where !(element.exists && element.isHittable && element.frame.maxY < window.frame.height * 0.8) {
            window.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.7))
                .press(forDuration: 0.05, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.45)),
                       withVelocity: .slow, thenHoldForDuration: 0.15)
        }
        XCTAssertTrue(element.exists && element.isHittable, "\(element) can't be reached. Tree:\n\(app.debugDescription)", file: file, line: line)
    }

    private func openStorage() {
        if !app.navigationBars["Settings"].waitForExistence(timeout: 30) {
            XCTAssertTrue(navigator.select(.settings, resolveTimeout: 20).tapped, "The Settings tab could not be selected")
        }
        let pane = app.buttons["Volumes & Storage"].firstMatch
        XCTAssertTrue(pane.waitForExistence(timeout: 20), "Settings has no Volumes & Storage row")
        pane.tap()
        XCTAssertTrue(app.navigationBars["Volumes & Storage"].waitForExistence(timeout: 20))
    }

    func testTheReviewNamesWhatAnUpdateAdded() throws {
        openStorage()
        bring(row)
        XCTAssertTrue(row.label.contains("2 new documents"), "the volume's row reads \"\(row.label)\"")
        XCTAssertFalse(text("No changes waiting").exists, "the section says that the update did nothing")
        row.tap()

        let page = app.navigationBars["New Documents"]
        XCTAssertTrue(page.waitForExistence(timeout: 10), "The volume's row opened no list")
        XCTAssertTrue(app.staticTexts["UI Test Added Chapter"].waitForExistence(timeout: 10), """
            The documents aren't under their chapter's heading. Tree:
            \(app.debugDescription)
            """)
        for id in ["a1", "a2"] { XCTAssertTrue(app.buttons["settings.updateReview.new.document.\(id)"].exists, "\(id) isn't listed") }
        XCTAssertFalse(app.staticTexts["UI Test Document One"].exists, "a document the volume always had is called new")

        // A document opens over the list, and Back returns to it.
        app.buttons["settings.updateReview.new.document.a2"].tap()
        XCTAssertTrue(app.webViews.staticTexts[Self.addedDocuments[1]].firstMatch.waitForExistence(timeout: 20), """
            The document didn't open. Tree:
            \(app.debugDescription)
            """)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(page.waitForExistence(timeout: 10), "Back didn't return to the list")

        app.buttons["settings.updateReview.new.markReviewed"].tap()
        XCTAssertTrue(app.navigationBars["Volumes & Storage"].waitForExistence(timeout: 10), "Mark Reviewed left the list open")
        XCTAssertTrue(row.waitForNonExistence(timeout: 10), "the volume's row is still there")

        // The new documents alone were put away. The changed one's line is a single element, its button at its top right.
        let line = app.descendants(matching: .any)["settings.updateReview.summary"].firstMatch
        XCTAssertTrue(line.waitForExistence(timeout: 10), "the changed document's line went with the new ones. Tree:\n\(app.debugDescription)")
        XCTAssertTrue(line.label.contains("1 document changed in 1 updated volume. It doesn’t carry your research."), "the line reads \"\(line.label)\"")
        bring(line)
        line.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 0)).withOffset(CGVector(dx: -40, dy: 14)).tap()
        XCTAssertTrue(text("No changes waiting").waitForExistence(timeout: 10), """
            Nothing is left to review, and the section doesn't say so. Tree:
            \(app.debugDescription)
            """)
        XCTAssertFalse(line.exists, "the line is still there")
    }
}

// MARK: - BrowseFilterWordsTests

/// What Browse says of a list that something narrows (L186): the downloaded-only filter, which outlasts a relaunch (#2421), and
/// a search of All Volumes that finds nothing (#2355).
///
/// On the code before L186 the root's Subseries tile counts every volume with the filter on and neither list says what narrows
/// it, and All Volumes goes blank.
///
/// Version history:
///   1.0 — L186: initial implementation
@MainActor
final class BrowseFilterWordsTests: XCTestCase {

    private var app: XCUIApplication!
    private lazy var navigator = TabBarNavigator(app: { self.app })

    private func launch(downloadedOnly: Bool) {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = UITestLaunch.arguments() + ["-frus.filterDownloadedOnly", downloadedOnly ? "YES" : "NO"]
        app.launchEnvironment = ["FRUS_UI_TEST_MODE": "1", "FRUS_UI_TEST_DISABLE_ANIMATIONS": "1",
                                 "FRUS_UI_TEST_SEED_VOLUME": "frus1961-63v06"]
        app.launch()
        // A fresh install indexes the fixture at its first launch, and the guide that opens meanwhile takes a tap on Browse.
        DownloadSeamWalk.settleAfterLaunch(in: app)
        // The app can come back on the tab where the simulator's last test left it.
        XCTAssertTrue(navigator.select(.browse, resolveTimeout: 20).tapped, "The Browse tab could not be selected")
    }

    override func tearDown() async throws {
        app?.terminate()
        app = nil
    }

    /// The root's door named `identifier`, once it's drawn.
    private func door(_ identifier: String) -> XCUIElement {
        let door = app.buttons[identifier].firstMatch
        XCTAssertTrue(door.waitForExistence(timeout: 40), "Browse's root has no \(identifier)")
        return door
    }

    /// The line over a list that the filter narrows, and its close button.
    private var line: XCUIElement { app.staticTexts["browse.downloadedFilter.banner"].firstMatch }
    private var clear: XCUIElement { app.buttons["browse.downloadedFilter.clear"].firstMatch }

    /// It opens as a reader finds it who turned the filter on in an earlier session.
    func testBrowseOpenedNarrowedSaysSo() throws {
        launch(downloadedOnly: true)
        let tile = door("browse.root.subseriesTile")
        let narrowed = NSPredicate(format: "value BEGINSWITH %@", "1 downloaded volume")
        XCTAssertEqual(XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: narrowed, object: tile)], timeout: 20), .completed,
                       "with the filter on the Subseries tile says \"\(tile.value ?? "")\"")
        tile.tap()
        XCTAssertTrue(line.waitForExistence(timeout: 10), "the narrowed list of subseries doesn't say so. Tree:\n\(app.debugDescription)")
        XCTAssertEqual(line.label, "This list shows only subseries with downloaded volumes.")
        let subseries = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Subseries "))
        XCTAssertEqual(subseries.count, 1)

        subseries.firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Volumes (1)"].waitForExistence(timeout: 10), "the subseries's page didn't open on its one volume")
        XCTAssertTrue(line.waitForExistence(timeout: 5), "the narrowed subseries doesn't say so. Tree:\n\(app.debugDescription)")
        XCTAssertEqual(line.label, "This list shows downloaded volumes only.")
        clear.tap()
        XCTAssertTrue(line.waitForNonExistence(timeout: 10), "the line's button left the filter on")
        XCTAssertTrue(app.staticTexts["Volumes (27)"].waitForExistence(timeout: 10), "the subseries still lists the downloaded volume alone")
    }

    func testAllVolumesSaysThatNothingMatches() throws {
        launch(downloadedOnly: false)
        door("browse.root.catalogueTile").tap()
        // Upright, an iPad under iOS 27 folds the field into a button in the bar. The tab bar's Search has the same name.
        let field = app.searchFields.firstMatch, folded = app.navigationBars.buttons["Search"].firstMatch
        if !field.waitForExistence(timeout: 5), folded.exists { folded.tap() }
        XCTAssertTrue(field.waitForExistence(timeout: 10), "All Volumes has no search field. Tree:\n\(app.debugDescription)")
        field.tap()
        field.typeText("zebra")
        XCTAssertTrue(app.staticTexts["browse.search.none"].waitForExistence(timeout: 10), "the list is blank. Tree:\n\(app.debugDescription)")
        XCTAssertTrue(app.staticTexts["No Matching Volumes"].exists)
    }
}
