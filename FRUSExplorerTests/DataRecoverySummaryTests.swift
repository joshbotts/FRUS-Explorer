// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import CloudKit
import Foundation
import SwiftData
import Testing
@testable import FRUSExplorer

// MARK: - SyncLogSummaryTests

/// Tests the Sync Log row's one-line state (S-4b).
///
/// The row exists so "is anything wrong with sync?" can be answered without opening a monospaced
/// dump. Its two traps are both about honesty: an empty log must not read as a healthy one, and a
/// log whose newest entry is weeks old must not read as current.
struct SyncLogSummaryTests {

    private let calendar = Calendar(identifier: .gregorian)
    private let now = Date(timeIntervalSince1970: 1_700_000_000)

    private func hoursAgo(_ h: Double) -> Date { now.addingTimeInterval(-h * 3600) }

    /// One summary input, with the Wave R-6 "could not describe it" flag defaulted off.
    private func event(_ h: Double, _ hasError: Bool,
                       undiagnosed: Bool = false) -> SyncLogSummary.Event {
        .init(timestamp: hoursAgo(h), hasError: hasError, isUndiagnosed: undiagnosed)
    }

    @Test("An empty log says so rather than claiming health")
    func emptyLog() {
        let summary = SyncLogSummary.make(entries: [], now: now, calendar: calendar)
        #expect(summary.lastEvent == nil)
        #expect(!summary.hasErrors)
        let text = summary.text(now: now, calendar: calendar)
        #expect(text == "No sync events recorded yet")
        #expect(!text.contains("no errors"), "an empty log must not read as a clean bill of health")
    }

    @Test("A clean log today reports the last event and no errors")
    func cleanToday() {
        let summary = SyncLogSummary.make(
            entries: [event(1, false), event(2, false)], now: now, calendar: calendar)
        #expect(summary.lastEvent == hoursAgo(1))
        #expect(!summary.hasErrors)
        #expect(summary.text(now: now, calendar: calendar).hasSuffix("no errors today"))
    }

    @Test("Errors today are counted and agree in number")
    func errorsToday() {
        let one = SyncLogSummary.make(entries: [event(1, true)], now: now, calendar: calendar)
        #expect(one.hasErrors)
        #expect(one.text(now: now, calendar: calendar).hasSuffix("1 error today"))

        let many = SyncLogSummary.make(
            entries: [event(1, true), event(2, true), event(3, false)],
            now: now, calendar: calendar)
        #expect(many.text(now: now, calendar: calendar).hasSuffix("2 errors today"))
    }

    /// Yesterday's failures are not today's problem — the row says "today" and has to mean it.
    @Test("Errors from earlier days are not counted as today's")
    func errorsFromOtherDays() {
        let summary = SyncLogSummary.make(
            entries: [event(50, true), event(80, true), event(1, false)],
            now: now, calendar: calendar)
        #expect(summary.errorsToday == 0)
        #expect(!summary.hasErrors)
        #expect(summary.text(now: now, calendar: calendar).hasSuffix("no errors today"))
    }

    // MARK: Undescribed failures (Wave R-6)

    /// The row used to collapse every failure to "an error", so #488 — a `partialFailure` the app
    /// could not describe — looked exactly like a fully diagnosed one.
    @Test("An error the app could not describe is called out")
    func undescribedErrorIsDistinguished() {
        let described = SyncLogSummary.make(entries: [event(1, true)], now: now, calendar: calendar)
        let undescribed = SyncLogSummary.make(entries: [event(1, true, undiagnosed: true)],
                                              now: now, calendar: calendar)

        #expect(described.undiagnosedToday == 0)
        #expect(undescribed.undiagnosedToday == 1)
        #expect(described.text(now: now, calendar: calendar)
                != undescribed.text(now: now, calendar: calendar))
        #expect(undescribed.text(now: now, calendar: calendar)
                .hasSuffix("1 error today, no detail recorded"))
    }

    @Test("A mix reports both counts")
    func mixedErrors() {
        let summary = SyncLogSummary.make(
            entries: [event(1, true, undiagnosed: true), event(2, true), event(3, true)],
            now: now, calendar: calendar)
        #expect(summary.errorsToday == 3)
        #expect(summary.undiagnosedToday == 1)
        #expect(summary.text(now: now, calendar: calendar)
                .hasSuffix("3 errors today, 1 with no detail"))
    }

    /// The two counts appear in one sentence, so the second must never exceed the first.
    @Test("An undescribed non-error is impossible by construction")
    func undescribedImpliesError() {
        let summary = SyncLogSummary.make(
            entries: [.init(timestamp: hoursAgo(1), hasError: false, isUndiagnosed: true)],
            now: now, calendar: calendar)
        #expect(summary.errorsToday == 0)
        #expect(summary.undiagnosedToday == 0)
    }

    @Test("Undescribed errors from earlier days are not today's either")
    func undescribedFromOtherDays() {
        let summary = SyncLogSummary.make(
            entries: [event(50, true, undiagnosed: true), event(1, false)],
            now: now, calendar: calendar)
        #expect(summary.undiagnosedToday == 0)
        #expect(summary.text(now: now, calendar: calendar).hasSuffix("no errors today"))
    }

    /// A log that stopped three weeks ago would otherwise read as current, because a bare "12:04"
    /// gives no hint of the date.
    @Test("A stale log shows a date, not just a time")
    func staleLogShowsDate() {
        let stale = SyncLogSummary.make(entries: [event(24 * 21, false)],
                                        now: now, calendar: calendar)
        let recent = SyncLogSummary.make(entries: [event(1, false)],
                                         now: now, calendar: calendar)
        #expect(stale.text(now: now, calendar: calendar)
                != recent.text(now: now, calendar: calendar))
        // The stale line carries a date component the fresh one does not.
        #expect(stale.text(now: now, calendar: calendar).count
                > recent.text(now: now, calendar: calendar).count)
    }

    @Test("The last event is the newest, regardless of the order entries arrive in")
    func lastEventIsNewest() {
        let summary = SyncLogSummary.make(
            entries: [event(5, false), event(1, false), event(3, false)],
            now: now, calendar: calendar)
        #expect(summary.lastEvent == hoursAgo(1))
    }
}

// MARK: - Fix iCloud Sync while an upload is unrecovered (#1531)

/// Fix iCloud Sync deletes this device's store and downloads iCloud's copy, so while an upload has
/// failed with none succeeding since it discards real work — in #1531, everything a Mac made in the
/// week its uploads were refused. Each place the action is offered says so then, and says nothing
/// new otherwise. These drive the three functions the view renders. Idiom-agnostic.
@Suite("Fix iCloud Sync warning (#1531)")
@MainActor
struct FixICloudSyncWarningTests {

    private let run = UnrecoveredExport(
        firstFailedAt: Date(timeIntervalSince1970: 1_790_000_000),
        lastFailedAt: Date(timeIntervalSince1970: 1_790_003_600), firstLaunchID: UUID(),
        message: "CKErrorDomain partialFailure", schemaIdentifiers: nil)

    /// The owner's confirmation text (lane WB, 2026-09-30), which ships unchanged in both states.
    private let ownerMessage = "This clears the local copy of your synced data and downloads it again. Nothing in iCloud is deleted, but unsynced local data could be lost. The app returns to onboarding while it restores. The clearing happens the next time the app starts, so quit and reopen it."

    @Test("With nothing unrecovered the confirmation is the owner's message alone")
    func healthyConfirmationIsUnchanged() {
        #expect(DataRecoveryView.fixSyncMessage(unrecovered: nil) == ownerMessage)
    }

    @Test("While an upload is unrecovered the confirmation warns first, then says the same")
    func confirmationWarnsFirst() {
        let message = DataRecoveryView.fixSyncMessage(unrecovered: run)
        #expect(message.hasSuffix("\n\n" + ownerMessage), "the owner's message was changed or dropped")
        #expect(message.hasPrefix("Warning:"))
        #expect(message.contains(SyncStoppedCopy.since(run)), "the warning does not say since when")
        #expect(message.contains("Fix iCloud Sync would discard them"))
    }

    /// The row and the footer are seen BEFORE the dialog; the footer's "deletes nothing" is false
    /// of Fix iCloud Sync in this state.
    @Test("The row and the ladder's footer warn too, and only while an upload is unrecovered")
    func rowAndFooter() {
        #expect(DataRecoveryView.fixSyncRowDetail(.offered, unrecovered: nil)
                == "Re-download from iCloud at next launch")
        #expect(DataRecoveryView.fixSyncRowDetail(.offered, unrecovered: run)
                == "Would discard changes not yet in iCloud")
        // L174: "the one that deletes nothing" was said of Fix iCloud Sync, whose own question warns that unsynced
        // changes could be lost. The footer says what it deletes, and what it doesn't.
        let healthy = DataRecoveryView.recoveryFooter(.offered, unrecovered: nil)
        #expect(!healthy.contains("the one that deletes nothing"))
        #expect(healthy.contains("deletes nothing from iCloud, but changes this device hasn’t uploaded are lost"))
        let warned = DataRecoveryView.recoveryFooter(.offered, unrecovered: run)
        #expect(!warned.contains("deletes nothing"),
                "the footer still calls Fix iCloud Sync the rung that deletes nothing")
        #expect(warned.contains("Fix iCloud Sync would discard them"))
    }

    /// The view renders those three functions and reads the run from `AppState` — not from the
    /// status summary, which shows a failure begun THIS launch as `.failed` and would have hidden
    /// the warning then. Read with comments and strings masked.
    @Test("Data & Recovery renders the three from AppState.unrecoveredExport")
    func viewReadsTheRun() throws {
        let code = String(decoding: CodingStandardsAuditTests.maskedCode(
            try DebugStoreSeparationTests.appSource("FRUSExplorer/Settings/DataRecoveryView.swift")),
            as: UTF8.self)
        for call in ["Text(Self.fixSyncMessage(unrecovered: appState.unrecoveredExport))",
                     "detail: Self.fixSyncRowDetail(fixSync, unrecovered: appState.unrecoveredExport)",
                     "Text(Self.recoveryFooter(fixSync, unrecovered: appState.unrecoveredExport))"] {
            #expect(code.contains(call), Comment(rawValue: "DataRecoveryView no longer renders \(call)"))
        }
    }
}

// MARK: - Fix iCloud Sync where iCloud has nothing to download (L174)

/// Fix iCloud Sync clears this device's copy of the research and downloads iCloud's. Until L174 it was offered while
/// iCloud's copy was missing, or the account couldn't be used, where all it could do was clear what may be the only copy
/// (the owner's answer 791). It's off in those two states and no other, and it follows the app's own check with no
/// relaunch. Idiom-agnostic.
@Suite("Fix iCloud Sync is off where there is nothing to download (L174)")
@MainActor
struct FixICloudSyncAvailabilityTests {

    private let run = UnrecoveredExport(
        firstFailedAt: Date(timeIntervalSince1970: 1_790_000_000),
        lastFailedAt: Date(timeIntervalSince1970: 1_790_003_600), firstLaunchID: UUID(),
        message: "CKErrorDomain partialFailure", schemaIdentifiers: nil)

    /// What the row offers for an `AppState`, as the view asks it.
    private func action(_ appState: AppState) -> FixICloudSync {
        FixICloudSync(status: appState.iCloudStatusSummary, isWaiting: appState.isFixICloudSyncWaiting)
    }

    @Test("It's off for a missing copy and for each account the app can't use, and offered in every other state")
    func offInTwoStatesOnly() {
        #expect(FixICloudSync(status: .zoneMissing, isWaiting: false) == .offCopyMissing)
        for status: CKAccountStatus in [.noAccount, .restricted, .couldNotDetermine, .temporarilyUnavailable] {
            #expect(FixICloudSync(status: .accountUnavailable(status), isWaiting: false) == .offAccountUnavailable,
                    Comment(rawValue: "offered with account status \(status.rawValue)"))
        }
        // Local Only is one of them: the app never looks in iCloud there, and the action may be the repair.
        for status: ICloudStatusSummary in [.localOnly(diagnostic: nil), .localOnly(diagnostic: "x"), .stopped(run),
                                            .failed(message: "x"), .syncing, .succeeded(.now), .idle] {
            #expect(FixICloudSync(status: status, isWaiting: false) == .offered, Comment(rawValue: "off for \(status)"))
        }
    }

    /// The check runs at launch and each time the app comes back to the front, and writes these two facts. The row reads
    /// them through the summary, so it turns off and on again with no relaunch.
    @Test("It turns off and on again as the app's check answers")
    func followsTheCheckBothWays() {
        let appState = AppState()
        appState.cloudKitSyncEnabled = true
        #expect(action(appState) == .offered, "it was off before any check had answered")

        appState.cloudKitAccountStatus = .available
        appState.cloudKitZoneVerified = false
        #expect(action(appState) == .offCopyMissing)
        appState.cloudKitZoneVerified = true
        #expect(action(appState) == .offered, "the copy came back, and the row stayed off")

        appState.cloudKitAccountStatus = .noAccount
        appState.cloudKitZoneVerified = nil
        #expect(action(appState) == .offAccountUnavailable)
        appState.cloudKitAccountStatus = .available
        #expect(action(appState) == .offered, "the reader signed in, and the row stayed off")

        // An upload that failed is no reason to turn it off: the row warns then, by the plan of record's choice (#1531).
        appState.cloudKitZoneVerified = true
        appState.unrecoveredExport = run
        #expect(action(appState) == .offered)
    }

    @Test("The row says why it's off, and the footer leaves it out")
    func wordsWhileItsOff() {
        for unrecovered in [nil, run] {
            #expect(DataRecoveryView.fixSyncRowDetail(.offCopyMissing, unrecovered: unrecovered)
                    == "Off while the app can’t find your research in iCloud")
            #expect(DataRecoveryView.fixSyncRowDetail(.offAccountUnavailable, unrecovered: unrecovered)
                    == "Off while the app can’t use your iCloud account")
            for action: FixICloudSync in [.offCopyMissing, .offAccountUnavailable] {
                #expect(DataRecoveryView.recoveryFooter(action, unrecovered: unrecovered)
                        == "Reset This Device keeps your research. Erase Everything deletes it.")
            }
        }
    }

    /// The view has no seam a unit test can press, so the lines that apply the rule are read, with comments and strings
    /// masked: the row is off by it, the question closes by it, and the reset asks again before it's requested.
    @Test("The row, the question and the reset all ask the one rule")
    func viewAsksTheRule() throws {
        let source = try DebugStoreSeparationTests.appSource("FRUSExplorer/Settings/DataRecoveryView.swift")
        let code = String(decoding: CodingStandardsAuditTests.maskedCode(source), as: UTF8.self)
        #expect(code.contains("FixICloudSync(status: appState.iCloudStatusSummary, isWaiting: appState.isFixICloudSyncWaiting)"))
        #expect(code.contains(".disabled(isResetting || fixSync != .offered)"), "the row is not off by the rule")
        #expect(code.contains("if now != .offered { showSyncResetConfirmation = false }"),
                "a question that is open stays open when there turns out to be nothing to download")
        let reset = try #require(DebugStoreSeparationTests.functionBody("private func performSyncReset()", in: source))
        let asks = try #require(reset.range(of: "guard fixSync == .offered else { return }"),
                                "the reset doesn't look again at what iCloud has")
        let requests = try #require(reset.range(of: "appState.requestFixICloudSync()"))
        #expect(asks.lowerBound < requests.lowerBound)
    }

    /// Where the copy is missing, no surface may send the reader to the action that would clear this device's: the iPhone's
    /// and iPad's Settings row and the Mac's help did, and so did the banner (`SyncStatusBannerTests`).
    @Test("The words for a missing copy say to save it first, and not to use Fix iCloud Sync")
    func missingCopySendsNobodyToTheReset() throws {
        let expected = "The app can’t find your research in iCloud, so nothing syncs. This device may hold the only copy, so first save it with Export as JSON, in Data & Recovery. Then quit the app and open it again. Don’t use Fix iCloud Sync, which would clear this device’s copy."
        for (path, key) in [("FRUSExplorer/Settings/SettingsView.swift", "settings.icloud.zoneMissing.detail"),
                            ("FRUSExplorer/App/SupportingViews.swift", "statusBar.sync.zoneMissing.help")] {
            let source = try DebugStoreSeparationTests.appSource(path)
            let at = try #require(source.range(of: "\"\(key)\""), Comment(rawValue: "\(path) has no \(key)"))
            #expect(source[at.upperBound...].prefix(600).contains(expected), Comment(rawValue: "\(key) says something else"))
        }
    }
}

// MARK: - Fix iCloud Sync until the app is reopened (L174)

/// Fix iCloud Sync only asks for the clearing, which the next launch does. Until L174 the app sent the reader to the welcome
/// as they confirmed, on iPhone and iPad in place of the screen that says to quit, and nothing said it again. So a reader
/// could carry on, and lose what hadn't uploaded the next time the app started. Now the reader stays, the row says that it
/// waits and offers to cancel, and the welcome comes with the launch that has cleared the stores (the owner's answer 792).
/// Idiom-agnostic; `FixICloudSyncTests` walks it on an iPhone and an iPad.
@Suite("Fix iCloud Sync waits, and says so, until the app is reopened (L174)")
@MainActor
struct FixICloudSyncWaitingTests {

    /// A `UserDefaults` domain private to one test, with the welcome done, as a reader has it.
    private func onboarded() throws -> (defaults: UserDefaults, name: String) {
        let name = "frus.test.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defaults.set(true, forKey: "hasCompletedOnboarding")
        defaults.set(true, forKey: "frus.onboarding.finishedWithoutVolumes")
        return (defaults, name)
    }

    /// Where the root sends a reader whose flags are `defaults`', at a launch with nothing on the device.
    private func destination(_ defaults: UserDefaults) -> AppRootDestination {
        AppRootRouter.destination(
            hasCompletedOnboarding: defaults.bool(forKey: "hasCompletedOnboarding"), isBootComplete: true,
            hasVolumes: false, hasActiveDownloads: false,
            hasFinishedOnboardingWithoutVolumes: defaults.bool(forKey: "frus.onboarding.finishedWithoutVolumes"),
            isUITestMode: false)
    }

    @Test("Asking for it stores the request and says so; canceling leaves everything as it was")
    func requestAndCancel() throws {
        let (defaults, name) = try onboarded()
        defer { defaults.removePersistentDomain(forName: name) }
        let appState = AppState()
        appState.requestFixICloudSync(defaults: defaults)
        #expect(appState.isFixICloudSyncWaiting)
        #expect(PendingStoreReset.isRequested(defaults: defaults))
        #expect(defaults.bool(forKey: "hasCompletedOnboarding"),
                "asking for it sent the reader to the welcome, in place of the message that says to quit")

        appState.cancelFixICloudSync(defaults: defaults)
        #expect(!appState.isFixICloudSyncWaiting)
        #expect(!PendingStoreReset.isRequested(defaults: defaults))
        #expect(ModelContainer.performRequestedReset(storeURLs: [], defaults: defaults) == nil,
                "a request that was canceled was carried out")
        #expect(destination(defaults) == .main, "a request that was canceled brought the welcome")
    }

    @Test("The launch that carries it out brings the welcome, and one with no request doesn't")
    func welcomeComesAfterTheReset() throws {
        let (defaults, name) = try onboarded()
        defer { defaults.removePersistentDomain(forName: name) }
        #expect(ModelContainer.performRequestedReset(storeURLs: [], defaults: defaults) == nil)
        #expect(destination(defaults) == .main, "an ordinary launch brought the welcome")

        PendingStoreReset.request(defaults: defaults)
        #expect(destination(defaults) == .main, "the welcome came before the reset")
        #expect(ModelContainer.performRequestedReset(storeURLs: [], defaults: defaults) != nil)
        #expect(destination(defaults) == .onboarding, "the stores were cleared, and the welcome never came")
    }

    /// The flags are read once, as `AppState` is made, so the reset has to have written them by then. A stored property's
    /// initial value is made before an `init()`'s own body runs, which is where each platform makes its AppState.
    @Test("The app makes its store before its state, so the welcome's flags are read after the reset")
    func storeIsMadeBeforeTheState() throws {
        let app = try DebugStoreSeparationTests.appSource("FRUSExplorer/App/FRUSExplorerApp.swift")
        #expect(app.contains("private let _containerSetup: ContainerSetup = ModelContainer.makeFRUSContainer()"),
                "the store is no longer made as the app's stored property")
        #expect(app.contains("@State private var appState: AppState\n"),
                "the app's state has an initial value again, which can be made before the store")
    }

    @Test("Waiting outranks an account problem, and a missing copy outranks waiting")
    func precedence() {
        for status: ICloudStatusSummary in [.idle, .syncing, .failed(message: "x"), .localOnly(diagnostic: nil),
                                            .accountUnavailable(.noAccount)] {
            #expect(FixICloudSync(status: status, isWaiting: true) == .waiting, Comment(rawValue: "\(status)"))
        }
        #expect(FixICloudSync(status: .zoneMissing, isWaiting: true) == .offCopyMissing)
        #expect(DataRecoveryView.fixSyncRowDetail(.waiting, unrecovered: nil)
                == "Quit the app and open it again to finish")
    }

    /// The message says what is lost, on every device, and how to quit where only the App Switcher does it.
    @Test("The message after it says what the next launch does, and how to quit on iPhone and iPad")
    func message() {
        for device in DataRecoveryView.QuitDevice.allCases {
            let text = DataRecoveryView.relaunchMessage(on: device)
            #expect(text.hasPrefix("Nothing has been deleted yet. The next time the app starts, it clears this device’s copy of your research and downloads iCloud’s. Anything that hasn’t reached iCloud by then is lost."))
        }
        #expect(DataRecoveryView.relaunchMessage(on: .iPhone).hasSuffix("swipe up on the app."))
        #expect(DataRecoveryView.relaunchMessage(on: .iPad).hasSuffix("swipe up on each of the app’s windows."))
        #expect(DataRecoveryView.relaunchMessage(on: .mac).hasSuffix("by then is lost."))
    }

    /// Two lines no test can drive without a live iCloud account or a press: the check withdraws a waiting request where it
    /// finds no copy to download, and the view's own action asks for no welcome.
    @Test("A missing copy withdraws the request, and the view asks for no welcome")
    func wiring() throws {
        let state = try DebugStoreSeparationTests.appSource("FRUSExplorer/App/AppState.swift")
        let check = try #require(DebugStoreSeparationTests.functionBody("func checkCloudKitHealth()", in: state))
        #expect(check.contains("if isFixICloudSyncWaiting { cancelFixICloudSync() }"),
                "a request that waits is carried out though iCloud has no copy: it clears what may be the only one")
        let view = try DebugStoreSeparationTests.appSource("FRUSExplorer/Settings/DataRecoveryView.swift")
        let reset = try #require(DebugStoreSeparationTests.functionBody("private func performSyncReset()", in: view))
        #expect(!reset.contains("hasCompletedOnboarding"))
        #expect(!reset.contains("hasFinishedOnboardingWithoutVolumes"))
        #expect(reset.contains("showRelaunchNotice = true"))
    }
}

// MARK: - DataRecoveryPageMarginsTests (L170)

/// Each page that Data & Recovery opens has margins on the Mac, where it's a sheet (the owner's answer 860).
///
/// On the Mac a `Form` takes the style of columns unless it's told otherwise, which in a sheet has no margins and doesn't
/// scroll. The Sync Log had that one, so its words and buttons touched the sheet's edge, and the log's last line was cut. No
/// test target draws the Mac's views, so this reads their source.
///
/// Version history:
///   1.0 — 2026-12-23: L170
@Suite("Data & Recovery's pages have margins on the Mac (L170)")
struct DataRecoveryPageMarginsTests {

    @Test("Each page it opens gives its form the grouped style")
    func everyFormIsGrouped() throws {
        let hub = try DebugStoreSeparationTests.appSource("FRUSExplorer/Settings/DataRecoveryView.swift")
        let opens = try #require(DebugStoreSeparationTests.functionBody("private func subScreen(_ screen: SubScreen)", in: hub))
        let pages = opens.matches(of: /case \.\w+:\s+(\w+)\(\)/).map { String($0.1) }
        #expect(pages.count == 5 && pages.contains("SyncDiagnosticsView"), "the pages it opens: \(pages)")

        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let sources = try AppSourceTree.swiftFiles(in: root).map { try String(contentsOf: $0, encoding: .utf8) }
        for page in pages {
            let source = try #require(sources.first { $0.contains("\nstruct \(page): View {") }, "no \(page) in the app")
            let start = try #require(source.range(of: "\nstruct \(page): View {")).upperBound
            let end = try #require(source.range(of: "\n}\n", range: start..<source.endIndex)).lowerBound
            let view = source[start..<end]
            let forms = view.components(separatedBy: "Form {").count - 1
            #expect(forms > 0, "\(page) has no form, and this test says nothing of it")
            #expect(view.components(separatedBy: ".formStyle(.grouped)").count - 1 == forms, "\(page)")
        }
    }

    /// The Sync Log opens in the status bar's popover too, from **Sync Error** and **Sync Stopped**. A grouped form scrolls and has
    /// no height of its own, so there the popover has to make the room, or the log is out of sight under its introduction.
    @Test("The status bar's popover makes room for the log while it's on it")
    func thePopoverMakesRoom() throws {
        let bar = try DebugStoreSeparationTests.appSource("FRUSExplorer/App/SupportingViews.swift")
        let popover = try #require(DebugStoreSeparationTests.functionBody("private func syncDetailPopover(", in: bar))
        #expect(popover.contains("minHeight: popoverShowsSyncLog ? InfoPopoverScrolling<EmptyView>.macMaximumHeight : 160"))
        #expect(popover.contains(".onAppear { popoverShowsSyncLog = true }") && popover.contains(".onDisappear { popoverShowsSyncLog = false }"))
    }
}
