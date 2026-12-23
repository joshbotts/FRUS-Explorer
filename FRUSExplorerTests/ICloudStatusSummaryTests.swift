// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
import CloudKit
@testable import FRUSExplorer

// MARK: - ICloudStatusSummaryTests

/// The one iCloud status the Settings root and the macOS status bar show.
///
/// ## The defect this pins
/// On a device not signed in to iCloud (observed 2026-09-22, build 48, iPad Pro 13-inch on
/// iOS 27.0), the iOS Settings root's iCloud Sync section showed THREE rows, each titled
/// "Status", that contradicted one another — **Sync Error**, **Private Zone Missing** and
/// **Account Issue** — because the view rendered each of `AppState`'s iCloud facts on its own.
/// All three were true at once, and each is a real state of `AppState` on that device:
///
/// - `checkCloudKitHealth()` wrote the account description into `cloudKitSyncState` as `.failed`,
///   so the event channel said "Sync Error" with the account's own words (it no longer does, but
///   an event can still fail for the same underlying reason, so the fixtures keep the combination);
/// - the zone check listed a private database that cannot be listed without an account, and the
///   failed listing read as "zone missing";
/// - and the account status itself said `.noAccount`, which was the only cause.
///
/// So the fixtures below set every fact AT ONCE. A fixture that set only the account status would
/// pass under any precedence at all, and would not have caught the three-row screen.
///
/// The same screen had a second, separate defect — rows padded with blank space — whose cause was
/// the `Label` style, not the state; the last test pins that.
///
/// Version history:
///   1.0 — one status row for a signed-out device
///   1.1 — the zone-listing rule (a failed listing is unknown, not missing) and the three
///          `checkCloudKitHealth()` wirings a unit test cannot drive, pinned by source
///   1.2 — Session 2026-11-08 (FRUS Explorer Light, S21a): the status-row scan ends at the mark
///          after the row, `SideloadCatalogueNotice`'s, since `SideloadError` moved into FRUSCoreKit
///   1.3 — L116 (#2106): `ICloudNoAccountLineTests`, at the end of this file
@Suite("iCloud status summary")
@MainActor
struct ICloudStatusSummaryTests {

    /// The redacted text the health check used to write into the event channel for a signed-out
    /// device — taken from the real function, so the fixture is the state the device was actually in.
    private var signedOutMessage: String { AppState.accountStatusDescription(.noAccount) }

    // MARK: - The reported screen

    /// The whole defect in one assertion: every fact the signed-out iPad had, resolved to one
    /// status, and that status is the account — the cause, not either symptom.
    @Test("A signed-out device resolves to the account, not to three rows")
    func signedOutDeviceIsOneAccountStatus() {
        let summary = ICloudStatusSummary.resolve(
            cloudKitEnabled: true,
            initError: nil,
            syncState: .failed(signedOutMessage),
            accountStatus: .noAccount,
            zoneVerified: false
        )
        #expect(summary == .accountUnavailable(.noAccount))
    }

    /// Every non-available account status is the cause of whatever the zone check and the event
    /// stream report — restricted and undetermined accounts cannot list a private zone either.
    @Test("Every unavailable account outranks a missing zone and a failed event",
          arguments: [CKAccountStatus.noAccount, .restricted, .couldNotDetermine,
                      .temporarilyUnavailable])
    func unavailableAccountOutranksSymptoms(status: CKAccountStatus) {
        let summary = ICloudStatusSummary.resolve(
            cloudKitEnabled: true,
            initError: nil,
            syncState: .failed(AppState.accountStatusDescription(status)),
            accountStatus: status,
            zoneVerified: false
        )
        #expect(summary == .accountUnavailable(status))
    }

    // MARK: - The rest of the precedence

    /// A container that never came up with CloudKit makes every other fact meaningless, and its
    /// diagnostic must survive the resolution — it is the only place the init error is shown.
    @Test("Local-only outranks everything and keeps its diagnostic")
    func localOnlyOutranksEverything() {
        let summary = ICloudStatusSummary.resolve(
            cloudKitEnabled: false,
            initError: "CKErrorDomain serverRejectedRequest",
            syncState: .failed("x"),
            accountStatus: .noAccount,
            zoneVerified: false
        )
        #expect(summary == .localOnly(diagnostic: "CKErrorDomain serverRejectedRequest"))
    }

    /// With the account fine, a missing zone is the cause and a failed event its symptom.
    @Test("With the account available, a missing zone outranks a failed event")
    func zoneOutranksFailure() {
        let summary = ICloudStatusSummary.resolve(
            cloudKitEnabled: true, initError: nil,
            syncState: .failed("Zone not found"),
            accountStatus: .available, zoneVerified: false
        )
        #expect(summary == .zoneMissing)
    }

    /// A missing zone is the silent failure the event stream does not report — which is why the
    /// zone check exists — so a succeeded event must not paper over it.
    @Test("A missing zone outranks a succeeded or in-flight event")
    func zoneOutranksHealthyEvents() {
        for state: CloudKitSyncState in [.succeeded(.now), .syncing, .unknown] {
            let summary = ICloudStatusSummary.resolve(
                cloudKitEnabled: true, initError: nil, syncState: state,
                accountStatus: .available, zoneVerified: false
            )
            #expect(summary == .zoneMissing,
                    Comment(rawValue: "a missing zone was hidden behind \(state)"))
        }
    }

    /// Facts not yet checked are not problems: `nil` account status and `nil` zone verification
    /// must let the event stream through, and must not mask a failure it reports.
    @Test("Unchecked account and zone let the event stream through")
    func uncheckedFactsAreNotProblems() {
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        let cases: [(CloudKitSyncState, ICloudStatusSummary)] = [
            (.failed("Quota exceeded"), .failed(message: "Quota exceeded")),
            (.syncing, .syncing),
            (.succeeded(date), .succeeded(date)),
            (.unknown, .idle),
        ]
        for (state, expected) in cases {
            for account: CKAccountStatus? in [nil, .available] {
                for zone: Bool? in [nil, true] {
                    let summary = ICloudStatusSummary.resolve(
                        cloudKitEnabled: true, initError: nil, syncState: state,
                        accountStatus: account, zoneVerified: zone
                    )
                    #expect(summary == expected, Comment(rawValue:
                        "\(state) with account \(String(describing: account)) and zone \(String(describing: zone)) resolved to \(summary)"))
                }
            }
        }
    }

    /// An account check that has not returned yet must not hide a zone the check DID find missing.
    @Test("An unchecked account does not hide a missing zone")
    func uncheckedAccountDoesNotHideZone() {
        let summary = ICloudStatusSummary.resolve(
            cloudKitEnabled: true, initError: nil, syncState: .unknown,
            accountStatus: nil, zoneVerified: false
        )
        #expect(summary == .zoneMissing)
    }

    // MARK: - Wiring

    /// The views read `AppState.iCloudStatusSummary`, so the property must hand the resolver the
    /// REAL four facts. Driven through a live `AppState` in the reported state, so dropping or
    /// swapping one of its arguments fails here rather than on a signed-out device.
    @Test("AppState's summary resolves its own four facts")
    func appStateSummaryReadsItsOwnFacts() {
        let appState = AppState()
        appState.cloudKitSyncEnabled = true
        appState.cloudKitSyncState = .failed(signedOutMessage)
        appState.cloudKitAccountStatus = .noAccount
        appState.cloudKitZoneVerified = false
        #expect(appState.iCloudStatusSummary == .accountUnavailable(.noAccount))

        appState.cloudKitAccountStatus = .available
        #expect(appState.iCloudStatusSummary == .zoneMissing)

        appState.cloudKitZoneVerified = true
        #expect(appState.iCloudStatusSummary == .failed(message: signedOutMessage))

        appState.cloudKitSyncEnabled = false
        appState.cloudKitInitError = "diag"
        #expect(appState.iCloudStatusSummary == .localOnly(diagnostic: "diag"))
    }

    /// The zone check is not run for an account that cannot list a private database, so it cannot
    /// record a "missing" zone that was never looked for. `nil` — the account check threw — still
    /// runs it, as before: an unknown account is not evidence either way.
    @Test("The zone check runs only when the account can answer it")
    func zoneCheckNeedsAnAccount() {
        #expect(AppState.zoneCheckApplies(afterAccountStatus: .available))
        #expect(AppState.zoneCheckApplies(afterAccountStatus: nil))
        for status: CKAccountStatus in [.noAccount, .restricted, .couldNotDetermine,
                                        .temporarilyUnavailable] {
            #expect(!AppState.zoneCheckApplies(afterAccountStatus: status),
                    Comment(rawValue: "the zone check ran for account status \(status.rawValue)"))
        }
    }

    /// A missing zone is a listing that SUCCEEDED without it. A listing that failed — offline at
    /// launch, a rate limit — establishes nothing, and used to be recorded as missing: a red row,
    /// and now that the workspace banner announces a missing zone, a red banner too.
    @Test("A failed zone listing is unknown; only a successful one can find the zone missing",
          arguments: [true, false])
    func failedListingIsNotAMissingZone(setupHasEnded: Bool) {
        #expect(AppState.zoneVerification(listedZoneNames: nil, setupHasEnded: setupHasEnded) == nil,
                "a failed listing was recorded as a verdict")
        #expect(AppState.zoneVerification(
            listedZoneNames: ["some.other.zone", "com.apple.coredata.cloudkit.zone"],
            setupHasEnded: setupHasEnded) == true)
    }

    /// L174: the launch's iCloud setup makes the zone, so a listing taken before it ends finds none on an account that
    /// has never held one. A new reader, with nothing written yet, was told that this device may hold the only copy.
    @Test("A listing without the zone is a missing copy only once setup has ended")
    func noZoneBeforeSetupEndsIsNotAMissingCopy() {
        for listed in [[], ["some.other.zone"]] {
            #expect(AppState.zoneVerification(listedZoneNames: listed, setupHasEnded: false) == nil,
                    "a zone that setup had not made yet was reported missing")
            #expect(AppState.zoneVerification(listedZoneNames: listed, setupHasEnded: true) == false,
                    "a zone that setup left missing was not reported")
        }
    }

    /// The end of setup, in success or failure, lets the check report a missing zone. A launch whose setup sends no
    /// event at all gets there by the limit, so that a copy which really is missing is reported in the end.
    @Test("Setup's end lets the check report a missing zone, and so does its limit")
    func setupEndsByItsEventOrItsLimit() async {
        // The check itself needs a live iCloud container, so it's kept from asking: `checkCloudKitHealth()` does nothing
        // with sync off.
        let told = AppState()
        told.cloudKitSyncEnabled = false
        #expect(!told.hasCloudKitSetupEnded)
        told.noteCloudKitSetupEnded()
        #expect(told.hasCloudKitSetupEnded)

        let untold = AppState()
        untold.cloudKitSyncEnabled = false
        await untold.endCloudKitSetupWait(after: .milliseconds(1))
        #expect(untold.hasCloudKitSetupEnded, "a setup that sends no event keeps a missing copy from being reported")
    }

    /// `checkCloudKitHealth()` and the CloudKit event observer need a live `CKContainer`, so the
    /// three rules they apply are pinned by the lines that apply them — each the exact call, so a
    /// comment explaining the rule cannot satisfy it:
    ///
    /// - the account check no longer writes into the sync-EVENT state (it titled the iOS banner
    ///   "iCloud Sync Failed" and outlived a sign-in);
    /// - the zone listing's failure path goes through `zoneVerification(listedZoneNames:setupHasEnded:)`;
    /// - both paths ask with what setup had done BEFORE the listing was taken (L174);
    /// - an ended `setup` event, whatever it came to, re-runs the health check, and the launch's first
    ///   check comes with a second for a setup that sends no event (L174).
    @Test("The health check's CloudKit-bound wiring applies the tested rules")
    func healthCheckWiring() throws {
        let appState = try appSource("FRUSExplorer/App/AppState.swift")
        #expect(!appState.contains("cloudKitSyncState = .failed(Self.accountStatusDescription"),
                "the account check writes into the sync-event state again")
        #expect(appState.contains("cloudKitZoneVerified = Self.zoneVerification(listedZoneNames: nil, setupHasEnded: setupHadEnded)"),
                "the failed-listing path no longer goes through zoneVerification(listedZoneNames:setupHasEnded:)")
        #expect(!appState.contains("cloudKitZoneVerified = false"),
                "a hard-coded missing-zone verdict is back")
        let asked = try #require(appState.range(of: "let setupHadEnded = hasCloudKitSetupEnded"),
                                 "the check no longer reads what setup had done")
        let listed = try #require(appState.range(of: "try await container.privateCloudDatabase.allRecordZones()"),
                                  "the zone listing moved")
        #expect(asked.lowerBound < listed.lowerBound,
                "setup is read after the listing: one taken before setup ended can report a missing zone")
        let app = try appSource("FRUSExplorer/App/FRUSExplorerApp.swift")
        #expect(app.contains(#"if hasEnded && phase == "setup" { appState.noteCloudKitSetupEnded() }"#),
                "an ended setup event no longer re-runs the health check")
        #expect(app.contains("appState.beginCloudKitHealthChecks()"),
                "the launch no longer asks again for a setup that sends no event")
    }

    // MARK: - The views read the summary, not the facts

    private func appSource(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
        let text = try String(contentsOf: root.appending(path: path), encoding: .utf8)
        #expect(text.count > 1_000, Comment(rawValue: "\(path) is implausibly small — did it move?"))
        return text
    }

    /// A SwiftUI body has no seam a unit test can drive, so this reads the two files that render
    /// iCloud status. Each must switch on the summary, and neither may read the three facts it
    /// resolves — reading any one of them directly is how the extra rows got there. The forbidden
    /// strings are member accesses on `appState`, which no comment in either file spells.
    @Test("The Settings row and the macOS status chip switch on the summary alone",
          arguments: ["FRUSExplorer/Settings/SettingsView.swift",
                      "FRUSExplorer/App/SupportingViews.swift"])
    func viewsSwitchOnTheSummary(path: String) throws {
        let source = try appSource(path)
        #expect(source.contains("switch appState.iCloudStatusSummary {"),
                Comment(rawValue: "\(path) no longer switches on the resolved summary"))
        for fact in ["appState.cloudKitSyncState", "appState.cloudKitAccountStatus",
                     "appState.cloudKitZoneVerified"] {
            #expect(!source.contains(fact), Comment(rawValue:
                "\(path) reads \(fact) directly — a second status row can come back that way"))
        }
    }

    /// The blank space under the status row was a `Label` left at its automatic style inside a
    /// `LabeledContent` value: on iOS 27 in this `Form` that sized the row about 180 pt too tall,
    /// signed in or out. An explicit `.titleAndIcon` style is what keeps it one line high, and the
    /// failure has no runtime signature a unit test can read, so this counts the source instead —
    /// every `Label(` in the status row and its cell must carry the style.
    ///
    /// Comment text is stripped before counting, because the cell's doc comment names the style in
    /// prose and would otherwise pay for a `Label` that lacks it.
    @Test("Every Label in the Settings status row sets .titleAndIcon explicitly")
    func settingsStatusLabelsSetTheirStyle() throws {
        let source = try appSource("FRUSExplorer/Settings/SettingsView.swift")
        let start = try #require(source.range(of: "private var iCloudSyncStatusRow: some View {"))
        let end = try #require(source.range(of: "// MARK: - SideloadCatalogueNotice",
                                             range: start.upperBound..<source.endIndex))
        let code = source[start.lowerBound..<end.lowerBound]
            .components(separatedBy: "\n")
            .map { line in line.range(of: "//").map { String(line[..<$0.lowerBound]) } ?? line }
            .joined(separator: "\n")
        let labels = code.components(separatedBy: "Label(").count - 1
        let styled = code.components(separatedBy: ".labelStyle(.titleAndIcon)").count - 1
        #expect(labels >= 3, Comment(rawValue:
            "fixture guard: expected the cell's Label plus Synced and iCloud Sync Enabled, found \(labels)"))
        #expect(labels == styled, Comment(rawValue:
            "\(labels) Label(s) in the iCloud status row but \(styled) .labelStyle(.titleAndIcon) — a Label left at the automatic style brings back ~180 pt of blank row"))
    }
}

// MARK: - The remembered upload failure (#1531)

/// An upload that failed with none succeeding since, remembered across launches, and the status it
/// resolves to.
///
/// ## The outage this pins
/// In #1531 Production rejected one summary field about 1.3 s into every launch, Core Data stopped
/// syncing in both directions, and the app said nothing: the event that failed arrived before the
/// observer existed, the status was "idle", and idle shows no banner. A failure the app does see
/// lasted only until the next event of ANY kind succeeded. So the fixtures below put a remembered
/// failure beside every event state, including a succeeded one, and require that only a successful
/// upload ends it.
///
/// Idiom-agnostic: pure state and `UserDefaults` suites of their own, on any destination.
@Suite("Remembered upload failure (#1531)")
@MainActor
struct UnrecoveredExportTests {

    private let thisLaunch = UUID()
    private let earlierLaunch = UUID()
    private let failedAt = Date(timeIntervalSince1970: 1_790_000_000)

    /// A `UserDefaults` domain private to one test, and its suite name — which the test removes
    /// when it ends, so no run leaves a `frus.test.<uuid>` preferences file in the test host.
    private func makeDefaults() throws -> (defaults: UserDefaults, suite: String) {
        let suite = "frus.test.\(UUID().uuidString)"
        return (try #require(UserDefaults(suiteName: suite)), suite)
    }

    private func run(begunIn launch: UUID, message: String? = "CKErrorDomain partialFailure",
                     identifiers: [String]? = nil) -> UnrecoveredExport {
        UnrecoveredExport(firstFailedAt: failedAt, lastFailedAt: failedAt, firstLaunchID: launch,
                          message: message, schemaIdentifiers: identifiers)
    }

    private func resolve(_ state: CloudKitSyncState, _ export: UnrecoveredExport?,
                         account: CKAccountStatus? = .available, zone: Bool? = true,
                         enabled: Bool = true) -> ICloudStatusSummary {
        ICloudStatusSummary.resolve(cloudKitEnabled: enabled, initError: "diag", syncState: state,
                                    accountStatus: account, zoneVerified: zone,
                                    unrecoveredExport: export, launchID: thisLaunch)
    }

    private var everyEventState: [CloudKitSyncState] {
        [.unknown, .syncing, .succeeded(Date(timeIntervalSince1970: 1_790_000_100)),
         .failed("CKErrorDomain networkFailure")]
    }

    // MARK: The status

    /// The reader relaunched and no upload has succeeded since: stopped, whatever the events say —
    /// a successful import or a setup must not quiet it.
    @Test("A failure begun in an earlier launch is Stopped, over every event state")
    func earlierLaunchIsStopped() {
        let export = run(begunIn: earlierLaunch)
        for state in everyEventState {
            #expect(resolve(state, export) == .stopped(export),
                    Comment(rawValue: "\(state) with an unrecovered upload from an earlier launch"))
        }
    }

    /// Begun in this launch, it is a failure — "relaunch to try again" is still true — and it stays
    /// one when a later event of another kind succeeds or starts.
    @Test("A failure begun in this launch stays Failed until an upload succeeds")
    func thisLaunchStaysFailed() {
        let export = run(begunIn: thisLaunch)
        #expect(resolve(.unknown, export) == .failed(message: "CKErrorDomain partialFailure"))
        #expect(resolve(.syncing, export) == .failed(message: "CKErrorDomain partialFailure"))
        #expect(resolve(.succeeded(.now), export) == .failed(message: "CKErrorDomain partialFailure"),
                "a successful import quieted an upload that has not recovered")
        #expect(resolve(.failed("CKErrorDomain networkFailure"), export)
                == .failed(message: "CKErrorDomain networkFailure"),
                "the latest failed event's own reason is the one to show")
    }

    /// A run with no recorded reason still reads as a failure, in the observer's own fallback words.
    @Test("A failure with no reason falls back to the observer's wording")
    func reasonlessFailure() {
        #expect(resolve(.succeeded(.now), run(begunIn: thisLaunch, message: nil))
                == .failed(message: "Unknown sync error"))
    }

    /// Precedence: local-only, an account problem and a missing zone are each more fundamental.
    @Test("Local-only, an account problem and a missing zone still outrank Stopped")
    func moreFundamentalStatesOutrankStopped() {
        let export = run(begunIn: earlierLaunch)
        #expect(resolve(.unknown, export, enabled: false) == .localOnly(diagnostic: "diag"))
        #expect(resolve(.unknown, export, account: .noAccount) == .accountUnavailable(.noAccount))
        #expect(resolve(.unknown, export, zone: false) == .zoneMissing)
    }

    /// The views read `AppState.iCloudStatusSummary`; it must hand the resolver the remembered run.
    @Test("AppState's summary reads its remembered failure")
    func appStateReadsTheRun() {
        let appState = AppState()
        appState.cloudKitSyncEnabled = true
        appState.cloudKitAccountStatus = .available
        appState.cloudKitZoneVerified = true
        appState.cloudKitSyncState = .succeeded(.now)
        let export = run(begunIn: earlierLaunch)
        appState.unrecoveredExport = export
        #expect(appState.iCloudStatusSummary == .stopped(export))
    }

    // MARK: The memory

    /// The whole lifecycle in one device's defaults: a failure starts a run, a second extends it
    /// (keeping when and in which launch it began), and a successful upload ends it.
    @Test("A failure starts the run, another extends it, a success ends it")
    func lifecycle() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        let first = SyncExportFailureMemory.recordExport(
            succeeded: false, at: failedAt, message: "CKErrorDomain partialFailure",
            schemaIdentifiers: ["CD_GeneratedSummary"], launchID: earlierLaunch,
            defaults: defaults, configuration: .debug)
        #expect(first?.firstLaunchID == earlierLaunch)

        let later = failedAt.addingTimeInterval(3_600)
        let second = try #require(SyncExportFailureMemory.recordExport(
            succeeded: false, at: later, message: "CKErrorDomain serverRejectedRequest",
            schemaIdentifiers: ["CD_GeneratedSummary", "CD_sourceContentHash"], launchID: thisLaunch,
            defaults: defaults, configuration: .debug))
        #expect(second.firstFailedAt == failedAt, "a relaunch that failed again restarted the clock")
        #expect(second.firstLaunchID == earlierLaunch, "the run forgot which launch it began in")
        #expect(second.lastFailedAt == later)
        #expect(second.message == "CKErrorDomain serverRejectedRequest")
        #expect(second.schemaIdentifiers == ["CD_GeneratedSummary", "CD_sourceContentHash"])
        #expect(SyncExportFailureMemory.load(defaults: defaults, configuration: .debug) == second,
                "the run did not survive a reload — it would not survive a relaunch")

        let ended = SyncExportFailureMemory.recordExport(
            succeeded: true, at: later.addingTimeInterval(60), message: nil, schemaIdentifiers: nil,
            launchID: thisLaunch, defaults: defaults, configuration: .debug)
        #expect(ended == nil)
        #expect(SyncExportFailureMemory.load(defaults: defaults, configuration: .debug) == nil,
                "a successful upload did not end the run")
    }

    /// A Debug build keeps a store of its own, so its failures are not the shipped app's.
    @Test("Each build configuration remembers its own store's failures")
    func configurationsAreSeparate() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        SyncExportFailureMemory.recordExport(succeeded: false, at: failedAt, message: "x",
                                             schemaIdentifiers: nil, launchID: thisLaunch,
                                             defaults: defaults, configuration: .debug)
        #expect(SyncExportFailureMemory.load(defaults: defaults, configuration: .release) == nil)
        #expect(SyncExportFailureMemory.load(defaults: defaults, configuration: .debug) != nil)
        #expect(SyncExportFailureMemory.key(for: .debug) != SyncExportFailureMemory.key(for: .release))
    }

    /// Identifiers the system-log read finds seconds later join the run — and do nothing once an
    /// upload has succeeded in between.
    @Test("Late identifiers join a live run and never revive an ended one")
    func lateIdentifiers() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        #expect(SyncExportFailureMemory.addSchemaIdentifiers(
            ["CD_GeneratedSummary"], defaults: defaults, configuration: .debug) == nil,
                "identifiers created a run where no upload had failed")
        SyncExportFailureMemory.recordExport(succeeded: false, at: failedAt, message: "x",
                                             schemaIdentifiers: nil, launchID: thisLaunch,
                                             defaults: defaults, configuration: .debug)
        let updated = SyncExportFailureMemory.addSchemaIdentifiers(
            ["CD_sourceContentHash", "CD_GeneratedSummary"], defaults: defaults, configuration: .debug)
        #expect(updated?.schemaIdentifiers == ["CD_GeneratedSummary", "CD_sourceContentHash"])
    }

    /// Past the cap, a later failure's names fill only the room left: they never evict a name the
    /// run already holds. A sort of the union would let twelve record types found later push out
    /// the field found first — `CD_sourceContentHash`, which sorts after every `CD_<Type>`.
    @Test("Names already remembered are not evicted by later ones past the cap")
    func rememberedNamesStay() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        SyncExportFailureMemory.recordExport(succeeded: false, at: failedAt, message: "x",
                                             schemaIdentifiers: ["CD_sourceContentHash"],
                                             launchID: thisLaunch, defaults: defaults,
                                             configuration: .debug)
        let types = (0..<14).map { String(format: "CD_Type%02d", $0) }
        let run = try #require(SyncExportFailureMemory.addSchemaIdentifiers(
            types, defaults: defaults, configuration: .debug))
        let names = try #require(run.schemaIdentifiers)
        #expect(names.count == CloudKitErrorInspector.maxSchemaIdentifiers)
        #expect(names.contains("CD_sourceContentHash"),
                "a later failure's record types evicted the field the run had found")
        #expect(names == names.sorted(), "the remembered names are no longer sorted")
        #expect(names.filter { $0.hasPrefix("CD_Type") } == Array(types.prefix(11)),
                "the room left was not filled in the order the new names came")
    }

    /// Fix iCloud Sync clears the store whose unsent changes the run was about.
    @Test("Forgetting ends the run")
    func forgetEndsTheRun() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        SyncExportFailureMemory.recordExport(succeeded: false, at: failedAt, message: "x",
                                             schemaIdentifiers: nil, launchID: thisLaunch,
                                             defaults: defaults, configuration: .debug)
        SyncExportFailureMemory.forget(defaults: defaults, configuration: .debug)
        #expect(SyncExportFailureMemory.load(defaults: defaults, configuration: .debug) == nil)
    }

    /// A value that does not decode is no run, never a crash.
    @Test("An unreadable stored value reads as no run")
    func garbageIsNoRun() throws {
        let (defaults, suite) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(Data("not json".utf8), forKey: SyncExportFailureMemory.key(for: .debug))
        #expect(SyncExportFailureMemory.load(defaults: defaults, configuration: .debug) == nil)
    }

    // MARK: The words

    /// The Settings row and the Mac chip say since when, that the changes are kept, and what Fix
    /// iCloud Sync would do — and carry the reason and the schema names for a report.
    @Test("The stopped detail names the date, the kept changes, and the reason")
    func stoppedCopy() throws {
        let export = run(begunIn: earlierLaunch,
                         identifiers: ["CD_GeneratedSummary", "CD_sourceContentHash"])
        let detail = SyncStoppedCopy.detail(export)
        #expect(detail.contains(SyncStoppedCopy.since(export)))
        #expect(detail.contains("kept here"))
        #expect(detail.contains("Fix iCloud Sync would discard them"))
        #expect(!detail.localizedCaseInsensitiveContains("try again"),
                "the stopped state promised a retry the reader cannot cause")
        let full = SyncStoppedCopy.fullDetail(export)
        #expect(full.hasPrefix(detail))
        #expect(full.contains("CKErrorDomain partialFailure · CD_GeneratedSummary, CD_sourceContentHash"))
        #expect(SyncStoppedCopy.diagnostic(run(begunIn: earlierLaunch, message: nil)) == nil)
        #expect(SyncStoppedCopy.fullDetail(run(begunIn: earlierLaunch, message: nil)) == SyncStoppedCopy.detail(run(begunIn: earlierLaunch, message: nil)))
    }

    /// The two views that render status draw a Stopped arm from the shared copy, so neither can
    /// describe the state in words of its own. Read with comments and strings masked.
    @Test("The Settings row and the Mac chip draw Stopped from SyncStoppedCopy",
          arguments: ["FRUSExplorer/Settings/SettingsView.swift", "FRUSExplorer/App/SupportingViews.swift"])
    func viewsDrawStopped(path: String) throws {
        let code = String(decoding: CodingStandardsAuditTests.maskedCode(
            try DebugStoreSeparationTests.appSource(path)), as: UTF8.self)
        #expect(code.contains("case .stopped(let run):"),
                Comment(rawValue: "\(path) has no Stopped arm"))
        #expect(code.contains("SyncStoppedCopy.fullDetail(run)"),
                Comment(rawValue: "\(path) describes a stopped sync in words of its own"))
    }
}

// MARK: - The no-account line names both causes (L116, #2106)

/// What the app says when CloudKit reports no iCloud account.
///
/// ## The defect this pins
/// CloudKit reports `.noAccount` in two cases the app cannot tell apart: a device with no iCloud
/// account, and a device signed in to iCloud with iCloud turned off for FRUS Explorer in its
/// settings. The second was measured on 2026-11-29, in a Debug build of `8fd6faf5` on a simulator
/// signed in to iCloud (`Planning/iCloud-Sync-Switch-Assessment-2026-11-28.md`, §7): with the app's
/// switch off, `accountStatus()` returned 3, `.noAccount`, the status a signed-out device gets.
/// CloudKit's header describes the status as "The device doesn't have an iCloud account", and the
/// app's line followed it: "Not signed in to iCloud — notes, highlights, and collections won’t
/// sync. Sign in via Settings → Apple ID.", on the iOS Settings row and banner and in the help of
/// the Mac's status chip, whose label read "Not Signed In". A reader who was signed in was told
/// they weren't.
///
/// So the line names both causes, and no string in the app tells a reader they aren't signed in
/// without naming the other. The words are the owner's to change (decision 9): a rewrite brings
/// these checks to its text, with the reason written here.
///
/// Idiom-agnostic: a static function and source files, on any destination.
@Suite("The no-account line (L116, #2106)")
@MainActor
struct ICloudNoAccountLineTests {

    /// The one status stands for both causes, so its line names both: a device not signed in to
    /// iCloud, and iCloud turned off for FRUS Explorer.
    @Test("The no-account line names both causes CloudKit reports it for")
    func noAccountLineNamesBothCauses() {
        let line = AppState.accountStatusDescription(.noAccount)
        #expect(line.localizedCaseInsensitiveContains("signed in to iCloud"),
                Comment(rawValue: "the line no longer names a device not signed in to iCloud: \(line)"))
        #expect(Self.namesTheAppSwitch(line), Comment(rawValue: """
            the line names only a missing account, which CloudKit also reports for a reader signed in \
            with iCloud turned off for FRUS Explorer: \(line)
            """))
    }

    /// Every string in the app, the Mac's included, that tells the reader they aren't signed in
    /// names the other cause too. The Mac's status chip is compiled only for macOS, which the unit
    /// target never runs, so this reads the source: every `defaultValue:` under `FRUSExplorer/` and
    /// `FRUSCoreKit/`, through the copy scans' lexer.
    @Test("No string says a reader isn't signed in without naming iCloud turned off for the app")
    func noStringNamesTheAccountAlone() throws {
        let files = try CodingStandardsAuditTests.lexedAppSources()
        #expect(files.count > 400, "read only \(files.count) files: the scan is broken, not the tree clean")
        var alone: [String] = []
        var claims = 0
        for (path, lexed) in files {
            for literal in lexed.literals where literal.isDefaultValue {
                let text = literal.catalogText
                guard Self.saysNotSignedIn(text) else { continue }
                claims += 1
                if !Self.namesTheAppSwitch(text) {
                    alone.append("\(lexed.key(of: literal)) at \(path):\(literal.line): \"\(text)\"")
                }
            }
        }
        #expect(claims > 0, "no string names a device not signed in: the scan is broken, or the line went")
        #expect(alone.isEmpty, Comment(rawValue: """
            CloudKit reports no account both for a device not signed in to iCloud and for one signed in \
            with iCloud turned off for FRUS Explorer, so the app can't say which. These say only the first:
            \(alone.joined(separator: "\n"))
            """))
    }

    /// The scan's two readings, against the shapes each must take and refuse.
    @Test("The scan reads a claim of no sign-in, and a name of the app's switch")
    func scanReadings() {
        for claim in ["Not signed in to iCloud — notes won’t sync.", "Not Signed In",
                      "This device isn’t signed in to iCloud.", "This device isn't signed in to iCloud.",
                      "You aren’t signed in."] {
            #expect(Self.saysNotSignedIn(claim), Comment(rawValue: claim))
        }
        for other in ["Check that you are signed in to iCloud in Settings.",
                      "Sign in to iCloud and enable it for FRUS Explorer to turn this on.",
                      "Signed in as you."] {
            #expect(!Self.saysNotSignedIn(other), Comment(rawValue: other))
        }
        for name in ["…or iCloud is turned off for FRUS Explorer.", "…or iCloud is off for the app."] {
            #expect(Self.namesTheAppSwitch(name), Comment(rawValue: name))
        }
        for other in ["Sign in via Settings → Apple ID.", "Turn off iCloud Drive.",
                      "FRUS Explorer is off the network."] {
            #expect(!Self.namesTheAppSwitch(other), Comment(rawValue: other))
        }
    }

    /// The Mac's status chip names the state with the iOS banner's title, from one declaration, so
    /// neither can name it in words of its own again. The chip is compiled only for macOS, so its
    /// arm is read from the source with comments and strings masked; the banner's is run.
    @Test("The Mac chip and the iOS banner show one account title")
    func oneAccountTitle() throws {
        for status: CKAccountStatus in [.noAccount, .restricted, .couldNotDetermine,
                                        .temporarilyUnavailable] {
            let content = try #require(SyncStatusBanner.content(for: .accountUnavailable(status)))
            #expect(content.title == ICloudAccountCopy.title,
                    Comment(rawValue: "the banner's title for account status \(status.rawValue)"))
        }
        let chip = String(decoding: CodingStandardsAuditTests.maskedCode(
            try DebugStoreSeparationTests.appSource("FRUSExplorer/App/SupportingViews.swift")), as: UTF8.self)
        let arm = try #require(chip.range(of: "case .accountUnavailable(let status):"))
        let next = try #require(chip.range(of: "case .zoneMissing:", range: arm.upperBound..<chip.endIndex))
        let code = chip[arm.upperBound..<next.lowerBound]
        #expect(code.contains("ICloudAccountCopy.title"),
                "the Mac chip names an unavailable account in words of its own")
        #expect(!code.contains("String(localized:"),
                "the Mac chip's account arm declares a string of its own")
    }

    /// Whether `text` tells the reader they, or their device, aren't signed in.
    static func saysNotSignedIn(_ text: String) -> Bool {
        text.range(of: #"\b(not|isn[’']t|aren[’']t)\s+signed\s+in\b"#,
                   options: [.regularExpression, .caseInsensitive]) != nil
    }

    /// Whether `text` names iCloud turned off for the app, by its name or as "the app".
    static func namesTheAppSwitch(_ text: String) -> Bool {
        text.range(of: #"\boff\s+for\s+(FRUS Explorer|the app)\b"#,
                   options: [.regularExpression, .caseInsensitive]) != nil
    }
}
