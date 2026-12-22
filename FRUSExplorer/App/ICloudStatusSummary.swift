// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import CloudKit

// MARK: - ICloudStatusSummary

/// The ONE iCloud status a surface shows, resolved from the four facts `AppState` keeps apart.
///
/// ## Why this exists
/// `AppState` tracks iCloud through four independent properties — whether the container came up
/// with CloudKit at all, the most recent sync *event*, the account status, and whether the private
/// zone was found — and the surfaces that show them (the iOS Settings root's iCloud Sync section,
/// the macOS status bar, and the iOS workspace banner) used to render them on their own. A device
/// that was simply not signed in to iCloud therefore showed three Settings rows, each titled
/// "Status", that contradicted one another: **Sync Error** (the account check wrote its own
/// description into the sync-event channel), **Private Zone Missing** (a private database cannot
/// be listed without an account, and the failed listing read as "missing"), and **Account Issue**.
/// Only the last was the cause — and the banner, reading the event channel raw, called it
/// "iCloud Sync Failed".
///
/// ## Precedence
/// Most fundamental first; each later fact is, in practice, a consequence of an earlier one:
///
/// 1. **Local only** — CloudKit never initialised, so none of the other three means anything.
/// 2. **Account unavailable** — nothing syncs without an account; a failed event or an unlistable
///    zone is the account problem seen from further downstream.
/// 3. **Zone missing** — records cannot move until the zone is recreated. This outranks a
///    succeeded event on purpose: a missing zone is the silent failure the event stream does not
///    report, which is why the zone check exists at all.
/// 4. **Stopped** — an upload failed in an EARLIER launch and none has succeeded since (#1531).
///    The reader has already relaunched, so "relaunch to try again" would be false; and it outranks
///    every event state below, so a successful import or an upload in flight cannot quiet it.
/// 5. **Failed** — the most recent sync event's redacted reason, or an upload that failed earlier
///    in THIS launch and has not succeeded since, whatever events followed it.
/// 6. **Syncing**, 7. **Succeeded**, 8. **Idle** — the event stream, when nothing above applies.
///
/// A surface shows one of these and nothing else. The facts it drops are not lost: every event
/// and health check is recorded by `SyncDiagnosticsLog`, which Data & Recovery ▸ Sync Log
/// shows in full.
///
/// Version history:
///   1.0 — one status row for a signed-out device, where the iOS Settings root showed three
///   1.1 — `SyncStatusBanner` reads it too, so all three surfaces show the same one status
///   1.2 — #1531: `.stopped`, from an upload failure remembered across launches
///          (``SyncExportFailureMemory``); an unrecovered upload keeps a failure on screen
///   1.3 — L174 (the owner's answer 791): ``FixICloudSync``, which says from this status whether Fix iCloud Sync can help
enum ICloudStatusSummary: Equatable, Sendable {
    /// The container fell back to a local store; `diagnostic` is `AppState.cloudKitInitError`.
    case localOnly(diagnostic: String?)
    /// The iCloud account is not `.available`: no account or iCloud off for the app, restricted…
    case accountUnavailable(CKAccountStatus)
    /// The account is fine but the private sync zone was not found on the server.
    case zoneMissing
    /// An upload failed in an earlier launch and none has succeeded since (#1531).
    case stopped(UnrecoveredExport)
    /// The most recent sync event failed, or an upload failed earlier in this launch and has not
    /// succeeded since; `message` is the observer's redacted reason.
    case failed(message: String)
    /// A sync event is in flight.
    case syncing
    /// The most recent sync event completed at the given date.
    case succeeded(Date)
    /// No sync event has arrived since launch and no check has found a problem.
    case idle

    /// Resolves the single status to show from `AppState`'s four iCloud facts.
    ///
    /// Pure, so the precedence can be tested without a CloudKit container. Every view that shows
    /// iCloud status — the Settings row, the macOS status chip, the iOS workspace banner — reads it
    /// through `AppState.iCloudStatusSummary`, which calls this.
    ///
    /// - Parameters:
    ///   - cloudKitEnabled: `AppState.cloudKitSyncEnabled` — `false` when the container fell back
    ///     to local-only.
    ///   - initError: `AppState.cloudKitInitError`, carried into `.localOnly`.
    ///   - syncState: `AppState.cloudKitSyncState`, the most recent sync event.
    ///   - accountStatus: `AppState.cloudKitAccountStatus`; `nil` until the first check returns.
    ///   - zoneVerified: `AppState.cloudKitZoneVerified`; `nil` until verified or when unknowable.
    ///   - unrecoveredExport: `AppState.unrecoveredExport` — an upload that failed with none
    ///     succeeding since, from ``SyncExportFailureMemory``; `nil` when there is none.
    ///   - launchID: this process's ``SyncExportFailureMemory/currentLaunchID``, which says whether
    ///     that failure began in this launch or an earlier one. A parameter only so tests can say.
    static func resolve(
        cloudKitEnabled: Bool,
        initError: String?,
        syncState: CloudKitSyncState,
        accountStatus: CKAccountStatus?,
        zoneVerified: Bool?,
        unrecoveredExport: UnrecoveredExport? = nil,
        launchID: UUID = SyncExportFailureMemory.currentLaunchID
    ) -> ICloudStatusSummary {
        guard cloudKitEnabled else { return .localOnly(diagnostic: initError) }
        if let accountStatus, accountStatus != .available {
            return .accountUnavailable(accountStatus)
        }
        if zoneVerified == false { return .zoneMissing }
        if let unrecoveredExport {
            // Begun in an earlier launch: the reader relaunched and it failed again, or nothing
            // has uploaded since. Either way the event channel no longer describes it.
            if unrecoveredExport.began(beforeLaunch: launchID) { return .stopped(unrecoveredExport) }
            // Begun in this launch: a failure, and it stays one until an upload succeeds — a later
            // import, or an upload merely in flight, must not quiet it (#1531: "never quiet").
            if case .failed(let message) = syncState { return .failed(message: message) }
            return .failed(message: unrecoveredExport.message
                ?? String(localized: "cloudkit.error.unknown", defaultValue: "Unknown sync error"))
        }
        switch syncState {
        case .failed(let message): return .failed(message: message)
        case .syncing: return .syncing
        case .succeeded(let date): return .succeeded(date)
        case .unknown: return .idle
        }
    }
}

// MARK: - AppState convenience

extension AppState {
    /// The one iCloud status to show right now — see `ICloudStatusSummary` for the precedence.
    ///
    /// Read this rather than the four properties it resolves. Reading them separately is how the
    /// iOS Settings root came to show three contradictory status rows for a signed-out device.
    ///
    /// In a DEBUG build a UI test can launch the app as a reader with iCloud off sees it
    /// (``ICloudStatusSummary/isUITestICloudOff``, L152), and this reports no account; or as one whose copy in iCloud is
    /// missing (``ICloudStatusSummary/isUITestICloudCopyMissing``, L174).
    var iCloudStatusSummary: ICloudStatusSummary {
        #if DEBUG
        if ICloudStatusSummary.isUITestICloudOff { return .accountUnavailable(.noAccount) }
        if ICloudStatusSummary.isUITestICloudCopyMissing { return .zoneMissing }
        #endif
        return ICloudStatusSummary.resolve(
            cloudKitEnabled: cloudKitSyncEnabled,
            initError: cloudKitInitError,
            syncState: cloudKitSyncState,
            accountStatus: cloudKitAccountStatus,
            zoneVerified: cloudKitZoneVerified,
            unrecoveredExport: unrecoveredExport
        )
    }
}

// MARK: - FixICloudSync

/// Whether Settings → Data & Recovery → **Fix iCloud Sync** can help now (L174, the owner's answer 791).
///
/// The action clears this device's copy of the reader's research the next time the app starts, and downloads iCloud's.
/// Where iCloud has nothing to download, all it can do is clear what may be the only copy. Until L174 the row was offered
/// in every state, and the words for a missing copy told the reader to use it.
///
/// ## The two states it's off in
/// Each is what `AppState.checkCloudKitHealth()` last found: iCloud holds no copy of the research, or the app can't use the
/// account. The check runs at launch and each time the app comes back to the front, so the row turns off and on again with
/// no relaunch.
///
/// It's on in every other state. Before the first check answers, nothing is known against it. In **Local Only** the app
/// never looks in iCloud, and the action may be the repair, for a store that this build can't open.
///
/// ## Once it's asked for
/// The clearing waits for the next launch (`PendingStoreReset`), and until then the row says so and offers to cancel
/// (answer 792). A missing copy outranks the waiting, since the app withdraws the request then: carried out at the next
/// launch, it would clear what may be the only copy (`AppState.checkCloudKitHealth()`).
///
/// Version history:
///   1.0 — L174: initial implementation
enum FixICloudSync: Equatable, Sendable {
    /// The reader can ask for it.
    case offered
    /// The reader has asked for it, and the app hasn't been reopened since.
    case waiting
    /// Off: the app looked in iCloud, and found no copy of the reader's research.
    case offCopyMissing
    /// Off: the app can't use the iCloud account, so nothing can be downloaded.
    case offAccountUnavailable

    /// What the action can do now.
    ///
    /// - Parameters:
    ///   - status: The one iCloud status every surface shows.
    ///   - isWaiting: Whether it has been asked for since the app started (`AppState.isFixICloudSyncWaiting`).
    init(status: ICloudStatusSummary, isWaiting: Bool) {
        switch status {
        case .zoneMissing: self = .offCopyMissing
        case _ where isWaiting: self = .waiting
        case .accountUnavailable: self = .offAccountUnavailable
        case .localOnly, .stopped, .failed, .syncing, .succeeded, .idle: self = .offered
        }
    }
}

// MARK: - UnrecoveredExport

/// An upload that failed, with no upload succeeding since — the fact #1531 needed the app to keep
/// across launches.
///
/// ## Why the event channel alone could not carry it
/// `AppState.cloudKitSyncState` is the most recent EVENT, and it lives for one process. In #1531 a
/// field missing from the Production schema made every export fail about 1.3 s into every launch,
/// and the status read "idle" on most of them: the failure came before the old observer existed,
/// and after it Core Data refused every request without sending another event. Nothing on screen
/// said that sync had stopped, in both directions, for days. This is the fact that does say so.
///
/// Only ``SyncExportFailureMemory`` writes it, and only a successful upload (or Fix iCloud Sync,
/// which discards what failed to upload) ends it.
///
/// Version history:
///   1.0 — #1531
struct UnrecoveredExport: Codable, Equatable, Sendable {
    /// When the first upload of this unbroken run of failures failed.
    var firstFailedAt: Date
    /// When the most recent one failed.
    var lastFailedAt: Date
    /// The launch that recorded the first failure — its ``SyncExportFailureMemory/currentLaunchID``.
    var firstLaunchID: UUID
    /// The redacted reason of the most recent failure, as `FRUSExplorerApp.cloudKitDiagnostic(_:)`
    /// formatted it. Never free error text.
    var message: String?
    /// The `CD_…` schema identifiers the failures named, from the error itself or from this
    /// process's own system log (``SystemLogSchemaScan``) — allow-listed, sorted.
    var schemaIdentifiers: [String]?

    /// Whether the run began in an earlier launch than `launchID`, i.e. the reader has relaunched
    /// since the first failure and no upload has succeeded.
    func began(beforeLaunch launchID: UUID) -> Bool { firstLaunchID != launchID }
}

// MARK: - SyncStoppedCopy

/// The words for a stopped sync, shared by the iOS Settings row and the macOS status chip, so the
/// two cannot describe one state differently (#1531).
///
/// Version history:
///   1.0 — #1531
enum SyncStoppedCopy {

    /// When the run began, as the reader's locale writes a date and time.
    static func since(_ run: UnrecoveredExport) -> String {
        run.firstFailedAt.formatted(date: .abbreviated, time: .shortened)
    }

    /// The explanation: since when, that the changes are safe here, and what Fix iCloud Sync would
    /// do to them. It promises no retry, because none is coming that the reader can cause.
    static func detail(_ run: UnrecoveredExport) -> String {
        String(format: String(
            localized: "sync.stopped.detail %@",
            defaultValue: "No upload from this device has succeeded since %@. Your changes are kept here, and Fix iCloud Sync would discard them."),
            since(run))
    }

    /// The redacted reason and any schema names, for the reader who reports it — `nil` when the
    /// run carries neither. The schema names are the ones #1531 had to be diagnosed from by hand.
    static func diagnostic(_ run: UnrecoveredExport) -> String? {
        let parts = [run.message, run.schemaIdentifiers.map { $0.joined(separator: ", ") }]
            .compactMap { $0 }.filter { !$0.isEmpty }
        guard !parts.isEmpty else { return nil }
        return diagnosticLine(parts.joined(separator: " · "))
    }

    /// "Diagnostic: CKErrorDomain networkFailure", for a report. ``SyncFailedCopy`` ends in the same line.
    static func diagnosticLine(_ code: String) -> String {
        String(format: String(localized: "sync.stopped.diagnostic %@", defaultValue: "Diagnostic: %@"), code)
    }

    /// The detail followed by the diagnostic, as the Settings row and the chip's popover show it.
    static func fullDetail(_ run: UnrecoveredExport) -> String {
        guard let diagnostic = diagnostic(run) else { return detail(run) }
        return "\(detail(run))\n\n\(diagnostic)"
    }
}

// MARK: - SyncFailedCopy

/// What the Settings row and the Mac's popover say of a sync that failed in this launch (L174, the owner's answer 815). Until
/// then both showed only the code, "CKErrorDomain networkFailure".
///
/// Version history:
///   1.0 — L174: initial implementation
enum SyncFailedCopy {

    /// What happened, that nothing is lost, and what to try. The Mac's chip shows this alone, as its help.
    static var detail: String {
        String(localized: "sync.failed.detail",
               defaultValue: "The app couldn’t finish syncing with iCloud. Your changes are kept on this device. To try again, quit the app and reopen it.")
    }

    /// The same, with the error's code under it for a report.
    static func fullDetail(_ message: String) -> String {
        message.isEmpty ? detail : detail + "\n\n" + SyncStoppedCopy.diagnosticLine(message)
    }
}

// MARK: - ICloudAccountCopy

/// The title for an iCloud account the app can't use, shared by the iOS banner and the macOS
/// status chip, so the two name the state alike (L116, #2106).
///
/// The chip read "Not Signed In" for every status but `.available`, while the banner read "iCloud
/// Account Issue" for the same statuses. CloudKit also gives `.noAccount` to a reader who is signed
/// in to iCloud with iCloud turned off for FRUS Explorer, so the chip told that reader the wrong
/// cause. The explanation, beneath the banner's title and in the chip's help, is
/// `AppState.accountStatusDescription(_:)`, the words the Settings row shows.
///
/// Version history:
///   1.0 — L116 (#2106)
enum ICloudAccountCopy {

    /// The banner's first line and the Mac chip's label.
    static var title: String {
        String(localized: "sync.banner.account.title", defaultValue: "iCloud Account Issue")
    }
}

// MARK: - SyncExportFailureMemory

/// Remembers an unrecovered upload across launches, in this device's own `UserDefaults` (#1531).
///
/// ## Where it lives, and why there
/// `UserDefaults`, never SwiftData: the fact is about this device's store, and a synced record
/// would be both a new CloudKit field (a Production deploy) and absurd — a failure to upload
/// recorded in the very store that cannot upload. One key per build configuration
/// (``FRUSStoreConfiguration``), because a Debug build keeps a store of its own: its failures say
/// nothing about the shipped app's store beside it.
///
/// ## Who writes it
/// ``SyncEventMonitor``, for every ended export event, from the moment the container starts —
/// before `AppState` exists, so the first failure of a launch is never missed. A failed export
/// starts or extends the run; a successful one ends it. ``forget(defaults:configuration:)`` ends it
/// too, when Fix iCloud Sync clears the store the unsent changes were in.
///
/// Version history:
///   1.0 — #1531
enum SyncExportFailureMemory {

    /// This process's launch identity. A run whose ``UnrecoveredExport/firstLaunchID`` differs began
    /// in an earlier launch.
    static let currentLaunchID = UUID()

    /// The `UserDefaults` key for one build configuration's store.
    static func key(for configuration: FRUSStoreConfiguration) -> String {
        "frus.sync.unrecoveredExport.\(configuration.rawValue)"
    }

    /// The remembered run, or `nil` when the last upload succeeded or none has ever failed.
    static func load(defaults: UserDefaults = .standard,
                     configuration: FRUSStoreConfiguration = .current) -> UnrecoveredExport? {
        guard let data = defaults.data(forKey: key(for: configuration)) else { return nil }
        return try? JSONDecoder().decode(UnrecoveredExport.self, from: data)
    }

    /// Records one ended export event and returns the run as it now stands.
    ///
    /// A success ends the run (`nil`). A failure starts one, or extends the run already
    /// remembered: its first failure, its first launch and any identifiers it already named are
    /// kept, so a relaunch that fails again still reads as "stopped since" the first.
    @discardableResult
    static func recordExport(succeeded: Bool,
                             at date: Date,
                             message: String?,
                             schemaIdentifiers: [String]?,
                             launchID: UUID = currentLaunchID,
                             defaults: UserDefaults = .standard,
                             configuration: FRUSStoreConfiguration = .current) -> UnrecoveredExport? {
        guard !succeeded else {
            forget(defaults: defaults, configuration: configuration)
            return nil
        }
        var run = load(defaults: defaults, configuration: configuration)
            ?? UnrecoveredExport(firstFailedAt: date, lastFailedAt: date, firstLaunchID: launchID,
                                 message: nil, schemaIdentifiers: nil)
        run.lastFailedAt = max(run.lastFailedAt, date)
        if let message { run.message = message }
        run.schemaIdentifiers = merged(run.schemaIdentifiers, schemaIdentifiers)
        save(run, defaults: defaults, configuration: configuration)
        return run
    }

    /// Adds identifiers found after the event — the system-log scan finishes seconds later — to the
    /// run still remembered. Does nothing when an upload has succeeded in between.
    @discardableResult
    static func addSchemaIdentifiers(_ identifiers: [String],
                                     defaults: UserDefaults = .standard,
                                     configuration: FRUSStoreConfiguration = .current) -> UnrecoveredExport? {
        guard !identifiers.isEmpty,
              var run = load(defaults: defaults, configuration: configuration) else { return nil }
        run.schemaIdentifiers = merged(run.schemaIdentifiers, identifiers)
        save(run, defaults: defaults, configuration: configuration)
        return run
    }

    /// Ends the run without an upload — for Fix iCloud Sync, which clears the store whose unsent
    /// changes it was about.
    static func forget(defaults: UserDefaults = .standard,
                       configuration: FRUSStoreConfiguration = .current) {
        defaults.removeObject(forKey: key(for: configuration))
    }

    // MARK: Private

    /// The identifiers already remembered (`kept`) joined by newly found ones (`found`), sorted,
    /// capped as the inspector caps them; `nil` if empty.
    ///
    /// Past the cap, what is remembered stays and the new names fill what room is left, in the
    /// order their producer ranked them — a system-log read puts the server's rejection first
    /// (``SystemLogSchemaScan/identifiers(in:from:to:)``). A plain sort of the union would let a
    /// later failure's record types evict a field found earlier, since every `CD_<RecordType>`
    /// sorts before every `CD_<field>`. The cost: once twelve names are remembered, a name found
    /// later is not added; the Sync Log row of the failure that found it still shows it.
    private static func merged(_ kept: [String]?, _ found: [String]?) -> [String]? {
        let cap = CloudKitErrorInspector.maxSchemaIdentifiers
        var chosen = Array(Set(kept ?? []).sorted().prefix(cap))
        for name in found ?? [] where chosen.count < cap && !chosen.contains(name) {
            chosen.append(name)
        }
        guard !chosen.isEmpty else { return nil }
        return chosen.sorted()
    }

    /// Writes the run. A run that cannot be encoded is not written, which leaves the previous one.
    private static func save(_ run: UnrecoveredExport, defaults: UserDefaults,
                             configuration: FRUSStoreConfiguration) {
        guard let data = try? JSONEncoder().encode(run) else { return }
        defaults.set(data, forKey: key(for: configuration))
    }
}

// MARK: - ICloudStatusSummary.isUITestICloudOff (L152)

#if DEBUG
extension ICloudStatusSummary {
    /// Whether a UI test launched the app as a reader with iCloud off sees it: `FRUS_UI_TEST_ICLOUD_OFF=1`, in a
    /// DEBUG build. `AppState.iCloudStatusSummary` then reports no account, so the tab shell's banner, the Settings
    /// root's iCloud row and the Mac's status chip read as they do on such a device. Nothing else changes: no account
    /// is checked, and nothing syncs.
    ///
    /// A UI test's store opens without iCloud, so its banner is **Local Only**. A reader's device opens the store with
    /// iCloud, and with no account, or with iCloud turned off for the app, CloudKit reports no account (both give
    /// `.noAccount`), so the banner reads **iCloud Account Issue**. Its title and line are the longer two, so at the
    /// accessibility sizes it is the taller banner: on an iPhone SE at AX5, before L152 held its text at AX1, it was
    /// 356 points tall and *Local Only* 240. The suites that measure Search's room above the banner launch with this
    /// switch, so they measure the banner such a reader sees.
    ///
    /// Read once: a process's environment does not change while it runs.
    ///
    /// Version history:
    ///   1.0 — L152: initial implementation
    static let isUITestICloudOff = ProcessInfo.processInfo.environment["FRUS_UI_TEST_ICLOUD_OFF"] == "1"

    /// Whether a UI test launched the app as a reader whose copy in iCloud is missing sees it:
    /// `FRUS_UI_TEST_ICLOUD_COPY_MISSING=1`, in a DEBUG build (L174). `AppState.iCloudStatusSummary` then reports the
    /// missing copy, so the banner, the Settings root's iCloud row and Data & Recovery's **Fix iCloud Sync** read as they
    /// do there. As with ``isUITestICloudOff``, nothing else changes, and it is read once.
    static let isUITestICloudCopyMissing =
        ProcessInfo.processInfo.environment["FRUS_UI_TEST_ICLOUD_COPY_MISSING"] == "1"
}
#endif
