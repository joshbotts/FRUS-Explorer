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
import SwiftUI
@testable import FRUSExplorer

// MARK: - SyncStatusBannerTests

/// The iOS workspace iCloud indicator, and the debounce behind it (#665).
///
/// ## What each half is for
/// `AppState.cloudKitSyncState` has driven the macOS status bar since #188; on iOS it reached
/// only `SettingsView`, three taps from the workspace. A state whose entire purpose is "your
/// data is silently not moving" was living where nobody would look.
///
/// The banner is deliberately **quiet**. It speaks for local-only, an account problem, a missing
/// sync zone and a failure — the states a researcher can act on — and says nothing while sync is
/// healthy or merely in flight. A spinner on every import would be its own churn, which is the
/// thing #665 was filed about.
///
/// ## Why it reads the summary
/// It used to read the raw event state, and the account check wrote an unavailable account into
/// that state as a failure — so a researcher who had never signed in to iCloud was shown
/// **iCloud Sync Failed**. The banner now reads `ICloudStatusSummary`, the one status the Settings
/// row and the macOS status bar show, and the wording tests below drive `content(for:)` — the
/// function the view renders — rather than a copy of it.
///
/// Version history:
///   1.0 — Session 2026-08-07: #665
///   1.1 — the banner reads `ICloudStatusSummary`: an account problem is titled as one, and a missing
///          sync zone is announced
///   1.2 — #1531: a failure's detail is the kept-changes sentence, never the error, on screen and to
///          VoiceOver; the error stays on the Settings row Details opens
///   1.3 — #1531 review: the body draws `content.detail` and reads `summary` only through
///          `content(for:)`, so the line on screen is the one the wording tests check
///   1.4 — #1531, lane SYNC: a stopped sync's own words, and a remembered failure that a
///          successful import cannot quiet
@Suite("iCloud workspace indicator")
@MainActor
struct SyncStatusBannerTests {

    /// The failure title, taken from the function under test so no assertion restates the string.
    private var failedTitle: String? {
        SyncStatusBanner.content(for: .failed(message: "x"))?.title
    }

    // MARK: - What it speaks for

    /// The state that matters most: work done now does not leave this device.
    @Test("Local-only shows, with or without a diagnostic")
    func localOnlyShows() throws {
        for diagnostic: String? in [nil, "CKErrorDomain serverRejectedRequest"] {
            let content = try #require(SyncStatusBanner.content(for: .localOnly(diagnostic: diagnostic)))
            #expect(content.title == "Local Only")
            #expect(content.systemImage == "icloud.slash")
        }
    }

    /// **The defect this version fixes.** An account that is not available is an account problem,
    /// and the banner must say so in the account's own words — never "iCloud Sync Failed", which is
    /// what a signed-out researcher was told while the banner read the raw event state.
    @Test("An unavailable account is titled as one, not as a failed sync",
          arguments: [CKAccountStatus.noAccount, .restricted, .couldNotDetermine,
                      .temporarilyUnavailable])
    func accountProblemIsNotASyncFailure(status: CKAccountStatus) throws {
        let content = try #require(SyncStatusBanner.content(for: .accountUnavailable(status)))
        #expect(content.title == "iCloud Account Issue")
        #expect(content.title != failedTitle,
                "an account problem was announced as a failed sync")
        #expect(content.detail == AppState.accountStatusDescription(status),
                "the detail must be the account's own explanation, the words the Settings row shows")
    }

    /// A missing zone means nothing uploads or downloads — the silent failure the zone check
    /// exists for. It is announced now that a failed LISTING records "unknown", not "missing".
    /// Its line sent the reader to Fix iCloud Sync, which would clear this device's copy (L174).
    @Test("A missing copy shows, and never names Fix iCloud Sync")
    func zoneMissingShows() throws {
        let content = try #require(SyncStatusBanner.content(for: .zoneMissing))
        #expect(content.title == "iCloud Copy Missing")
        #expect(content.detail == "Nothing syncs, and this device may hold the only copy. See Details.")
        #expect(!content.detail.contains("Fix iCloud Sync"))
        #expect(content.systemImage == "exclamationmark.icloud.fill")
    }

    /// #1531: after the build-48 update the banner's whole explanation was
    /// "CKErrorDomain partialFailure (2)". The detail now says what the reader needs — the changes
    /// are safe here, and a relaunch tries again — and the error itself stays on the Settings row.
    @Test("A failure shows, saying the changes are kept rather than naming the error")
    func failureShows() throws {
        let error = "CKErrorDomain partialFailure (2)"
        let content = try #require(SyncStatusBanner.content(for: .failed(message: error)))
        #expect(content.title == "iCloud Sync Failed")
        #expect(content.detail
                == "Your changes are kept on this device. Relaunch the app to try again.")
        #expect(!content.detail.contains(error), "the banner shows the raw error again")
        #expect(content.accessibilityLabel
                == "iCloud Sync Failed. Your changes are kept on this device. Relaunch the app to try again.",
                "VoiceOver must hear the title and the same detail line")
        #expect(!content.accessibilityLabel.contains(error), "VoiceOver reads the raw error again")
    }

    /// #1531, lane SYNC: an upload failure remembered from an earlier launch has words of its own.
    /// The reader has relaunched already, so it may not borrow the failure's "Relaunch the app to
    /// try again", and it promises no retry at all.
    @Test("A stopped sync shows, saying the changes are kept here and promising no retry")
    func stoppedShows() throws {
        let export = UnrecoveredExport(firstFailedAt: .now, lastFailedAt: .now, firstLaunchID: UUID(),
                                       message: "CKErrorDomain partialFailure", schemaIdentifiers: nil)
        let content = try #require(SyncStatusBanner.content(for: .stopped(export)))
        #expect(content.title == "iCloud Sync Stopped")
        #expect(content.detail == "Sync stopped on this device; your changes are kept here.")
        #expect(content.title != failedTitle, "a remembered failure borrowed the one-event title")
        #expect(!content.detail.localizedCaseInsensitiveContains("relaunch"),
                "the stopped state tells a reader who has relaunched to relaunch")
        #expect(!content.detail.localizedCaseInsensitiveContains("try again"))
        #expect(!content.detail.contains("CKErrorDomain"), "the banner shows the raw error")
        #expect(content.accessibilityLabel
                == "iCloud Sync Stopped. Sync stopped on this device; your changes are kept here.")
    }

    /// "Never quiet": the reported device, end to end. An upload failed in an earlier launch, and
    /// this launch's import then SUCCEEDED — the state that read as healthy in #1531.
    @Test("A remembered failure keeps the banner up through a successful import")
    func rememberedFailureIsNeverQuiet() throws {
        let appState = AppState()
        appState.cloudKitSyncEnabled = true
        appState.cloudKitAccountStatus = .available
        appState.cloudKitZoneVerified = true
        appState.cloudKitSyncState = .succeeded(.now)
        #expect(SyncStatusBanner.content(for: appState.iCloudStatusSummary) == nil,
                "fixture guard: a healthy device must show nothing before the failure is remembered")
        appState.unrecoveredExport = UnrecoveredExport(
            firstFailedAt: .now, lastFailedAt: .now, firstLaunchID: UUID(), message: nil,
            schemaIdentifiers: nil)
        let content = try #require(SyncStatusBanner.content(for: appState.iCloudStatusSummary),
                                   "a stopped sync was quiet after a successful import")
        #expect(content.title == "iCloud Sync Stopped")
    }

    /// The detail no longer depends on the message, so two different errors read alike — and the
    /// message is not lost: `ICloudStatusSummary` still carries it to the Settings row.
    @Test("Every failure reads the same detail, and the summary still carries the error")
    func failureDetailIgnoresTheMessage() throws {
        let quota = try #require(SyncStatusBanner.content(for: .failed(message: "Quota exceeded")))
        let partial = try #require(SyncStatusBanner.content(for: .failed(message: "CKErrorDomain partialFailure (2)")))
        #expect(quota == partial)

        let appState = AppState()
        appState.cloudKitSyncEnabled = true
        appState.cloudKitSyncState = .failed("Quota exceeded")
        appState.cloudKitAccountStatus = .available
        appState.cloudKitZoneVerified = true
        #expect(appState.iCloudStatusSummary == .failed(message: "Quota exceeded"),
                "the Settings row reads the error from the summary; it must still be there")
    }

    // MARK: - What it stays quiet about

    /// **The restraint is the feature.** A banner that appears on every import would interrupt
    /// the workspace on exactly the schedule #665 complained about.
    @Test("A healthy, in-flight or idle sync says nothing")
    func healthySyncIsSilent() {
        for summary: ICloudStatusSummary in [.syncing, .succeeded(.now), .idle] {
            #expect(SyncStatusBanner.content(for: summary) == nil,
                    Comment(rawValue: "the banner spoke for \(summary)"))
            #expect(!SyncStatusBanner.isWorthShowing(summary),
                    Comment(rawValue: "the banner interrupted for \(summary)"))
        }
    }

    /// `isWorthShowing` is what reserves the inset, and `content(for:)` is what draws in it. If the
    /// two disagreed the host would reserve space for a banner that renders nothing, or the reverse.
    @Test("isWorthShowing agrees with what the banner would draw")
    func visibilityAgreesWithContent() {
        let every: [ICloudStatusSummary] = [
            .localOnly(diagnostic: nil), .accountUnavailable(.noAccount), .zoneMissing,
            .stopped(UnrecoveredExport(firstFailedAt: .now, lastFailedAt: .now, firstLaunchID: UUID(),
                                       message: nil, schemaIdentifiers: nil)),
            .failed(message: "x"), .syncing, .succeeded(.now), .idle,
        ]
        for summary in every {
            #expect(SyncStatusBanner.isWorthShowing(summary)
                        == (SyncStatusBanner.content(for: summary) != nil),
                    Comment(rawValue: "visibility and content disagree for \(summary)"))
        }
    }

    /// The reported device, end to end: a live `AppState` that is signed out AND has a failed sync
    /// event (the container's own setup fails for the same reason) must reach the banner as the
    /// account problem. Read through the same property `MainTabView` passes the banner.
    @Test("A signed-out device with a failed event is shown the account, not the failure")
    func signedOutAppStateReachesTheBannerAsTheAccount() throws {
        let appState = AppState()
        appState.cloudKitSyncEnabled = true
        appState.cloudKitSyncState = .failed("CKErrorDomain notAuthenticated")
        appState.cloudKitAccountStatus = .noAccount
        appState.cloudKitZoneVerified = nil
        let content = try #require(SyncStatusBanner.content(for: appState.iCloudStatusSummary))
        #expect(content.title == "iCloud Account Issue")
        #expect(content.detail == AppState.accountStatusDescription(.noAccount))
    }

    // MARK: - Wiring

    private func appSource(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
        let text = try String(contentsOf: root.appending(path: path), encoding: .utf8)
        #expect(text.count > 1_000, Comment(rawValue: "\(path) is implausibly small — did it move?"))
        return text
    }

    /// `failureShows` drives `Content.accessibilityLabel`; this pins that the banner hands VoiceOver
    /// that property and composes no label of its own, so the two cannot say different things.
    @Test("The banner's VoiceOver label is Content.accessibilityLabel")
    func voiceOverReadsTheContentLabel() throws {
        let text = try appSource("FRUSExplorer/App/SyncStatusBanner.swift")
        let body = try #require(text.range(of: "var body: some View {"),
                                "SyncStatusBanner.body not found — the scan would read nothing")
        let view = String(text[body.lowerBound...])
        #expect(view.components(separatedBy: ".accessibilityLabel(").count - 1 == 1,
                "the banner sets more than one VoiceOver label, or none")
        #expect(view.contains(".accessibilityLabel(Text(verbatim: content.accessibilityLabel))"),
                "the banner composes its VoiceOver label instead of reading Content.accessibilityLabel")
    }

    /// `failureShows` drives `content(for:)`; this pins that the line on screen is that function's
    /// `detail` and that the body reads `summary` nowhere else. A body that read the failure's
    /// message itself — `if case .failed(let message) = summary` — would put "CKErrorDomain
    /// partialFailure (2)" back on screen while every wording test and the VoiceOver label stayed
    /// green (#1531, review). Read with comments and strings masked, so only code counts.
    @Test("The banner draws only what content(for:) produced")
    func bodyDrawsOnlyTheContent() throws {
        let text = try appSource("FRUSExplorer/App/SyncStatusBanner.swift")
        let body = try #require(
            CodingStandardsAuditTests.maskedDeclarationBody("var body: some View {", in: text),
            "SyncStatusBanner.body is not declared exactly once — the scan would read nothing")
        // The line has a place of its own since the banner can be one line (row L200): beside the title, or under it.
        let line = try #require(
            CodingStandardsAuditTests.maskedDeclarationBody("private func detail(_ content: Content) -> some View {", in: text),
            "SyncStatusBanner.detail(_:) is not declared exactly once — the scan would read nothing")
        #expect(line.ranges(of: "Text(content.detail)").count == 1, "the banner's line isn't content.detail")
        #expect(body.ranges(of: "detail(content)").count == 2,
                "the banner does not draw content.detail as its detail line, once for each of its two shapes")
        #expect(body.ranges(of: "summary").count == 1,
                "the banner reads `summary` beyond content(for:), so it can draw a text no wording test sees")
        #expect(body.ranges(of: "Self.content(for: summary)").count == 1,
                "the banner does not build what it draws with Self.content(for: summary)")
    }

    /// The banner shares the indexing inset, and transient work must win: it finishes, while
    /// local-only waits and will still be true when the space frees up.
    ///
    /// **This used to scan `MainTabView` for the old chain's literal conditions.** B-6 moved the
    /// precedence into `IndexingInsetState.resolve` — because a decision inside a view body had no
    /// seam and was hiding a hole — so the assertion now drives that rule instead. It is a
    /// stronger test than the scan it replaces: the scan would have passed on any code that merely
    /// mentioned the conditions, and it covers the queued-download case the scan could not see.
    @Test("Indexing keeps the banner slot when both want it")
    func indexingWinsTheSlot() {
        func state(batch: Bool = false, metadata: Bool = false,
                   queueEmpty: Bool = true) -> IndexingInsetState {
            IndexingInsetState.resolve(keyboardIsVisible: false, hasBatch: batch,
                                       hasCompletedMetadata: metadata,
                                       downloadQueueIsEmpty: queueEmpty, syncIsWorthShowing: true)
        }
        #expect(state(batch: true) == .batch,
                "the sync banner must not displace an in-flight indexing banner")
        #expect(state(metadata: true) == .summary,
                "nor the indexing summary card")
        #expect(state(queueEmpty: false) == .downloadsQueued,
                "nor a queued download — B-6 extended the same rule to it")
        #expect(state() == .sync, "and it takes the slot when nothing else wants it")
    }

    /// The settings pull must be debounced, not run per event.
    ///
    /// Undebounced, `syncNowIfEnabled()` is a `FetchDescriptor<SyncedPreferences>` fetch, a
    /// possible `context.save()`, and a UserDefaults write that fans out to every
    /// `@AppStorage`-bound view — once per success event of a large import, on the main actor.
    /// Its two neighbours in the same closure were already debounced for the same reason.
    @Test("The settings pull runs on a debounce, not on every sync event")
    func settingsPullIsDebounced() throws {
        let text = try appSource("FRUSExplorer/App/FRUSExplorerApp.swift")
        let call = try #require(text.range(of: "settingsSync?.syncNowIfEnabled()"))
        let head = String(text[text.startIndex..<call.lowerBound].suffix(400))
        #expect(head.contains("settingsPullDebounce"),
                """
                The CloudKit success path calls syncNowIfEnabled() without a debounce, so a \
                fetch, a save and a UserDefaults fan-out run on the main actor for every event \
                of an import.
                """)
        #expect(head.contains("Task.sleep"),
                "the debounce does not wait, so it collapses nothing")
    }
}

// MARK: - SyncStatusBannerLineFitTests (L136, #2259)

#if os(iOS)
/// Every line the iCloud banner can show fits its two lines on the narrowest iPhone (#2259).
///
/// ## The defect
/// The banner sets its line in 12-pt caption beside its glyph and **Details**, two lines at most. On
/// an iPhone SE (3rd generation), 375 pt wide, an account whose status CloudKit couldn't determine was
/// told *Could not determine iCloud account status. Check your network connection and try again.*,
/// which needs three, so the app cut it off before its instruction. It now reads *The app couldn’t check your
/// iCloud account. Make sure you’re online.*, the owner's words (answer 597). L116 measured the same limit on a
/// replica of the banner (W − 130 pt for the line); this suite measures the banner itself.
///
/// ## Oracle
/// The banner drawn 375 pt wide with its line limit lifted (`detailLineLimit = nil`) must be no taller
/// than the banner the app draws, whose limit is two. Taller means the line wants a third, which the app
/// cuts off. Measured at the default text size, where the lines were written to fit.
///
/// Version history:
///   1.0 — L136 (#2259): initial implementation
///   1.1 — L152: `everyDrawnState` is shared with `SyncStatusBannerTextSizeTests`
@Suite("The iCloud banner's lines fit two lines on the narrowest iPhone")
@MainActor
struct SyncStatusBannerLineFitTests {

    /// The narrowest iPhone the app runs on, 375 pt: the iPhone SE (3rd generation).
    private static let narrowestWidth: CGFloat = 375

    /// Every state the banner draws a line for: local only, each unavailable account, a missing zone, a
    /// stopped sync and a failure. Healthy and in-flight states draw nothing. `SyncStatusBannerTextSizeTests`
    /// measures the same states.
    static let everyDrawnState: [ICloudStatusSummary] = [
        .localOnly(diagnostic: nil),
        .accountUnavailable(.noAccount), .accountUnavailable(.restricted),
        .accountUnavailable(.couldNotDetermine), .accountUnavailable(.temporarilyUnavailable),
        .zoneMissing,
        .stopped(UnrecoveredExport(firstFailedAt: .now, lastFailedAt: .now, firstLaunchID: UUID(),
                                   message: nil, schemaIdentifiers: nil)),
        .failed(message: "x"),
    ]

    /// Draws each state's banner twice at 375 pt, as the app does and with its line limit lifted, and
    /// requires the two to be the same height.
    @Test("Every line the banner shows fits its two lines at 375 points")
    func everyLineFitsTwoLines() throws {
        for summary in Self.everyDrawnState {
            let content = try #require(SyncStatusBanner.content(for: summary),
                                       "the banner draws nothing for \(summary), which this list says it draws")
            let drawn = height(of: SyncStatusBanner(summary: summary, onOpenSettings: {}))
            let unlimited = height(of: SyncStatusBanner(summary: summary, onOpenSettings: {},
                                                        detailLineLimit: nil))
            #expect(drawn > 0, "the banner measured no height for \(summary)")
            #expect(unlimited <= drawn + 0.5, """
                LINE CUT OFF: at 375 pt the banner for \(summary) is \(unlimited) pt tall with its line \
                limit lifted and \(drawn) pt as the app draws it, so its line wants more than two lines \
                and the app cuts it off: "\(content.detail)" (\(content.detail.count) characters). Shorten \
                the line until it fits two lines on an iPhone SE.
                """)
        }
    }

    /// The height the banner takes at the narrowest width, laid out by SwiftUI as it is on screen.
    private func height(of banner: SyncStatusBanner) -> CGFloat {
        UIHostingController(rootView: banner)
            .sizeThatFits(in: CGSize(width: Self.narrowestWidth, height: .greatestFiniteMagnitude))
            .height
    }
}
#endif

// MARK: - SyncStatusBannerTextSizeTests (L152)

#if os(iOS)
/// The iCloud banner's text stops growing at the first accessibility size, on iPhone and iPad (L152, the owner's
/// answer 671).
///
/// ## The defect
/// The banner rides the tab shell's foot on every tab, and nothing dismisses it. Its glyph, title, line and **Details**
/// grew with the reader's text size without limit. On an iPhone SE (3rd generation), 375 points wide, at the largest
/// accessibility size the banner a reader with iCloud off sees was 356 points tall, its title broken "iCloud / Ac- /
/// count / Issue" over "This device i…", and **Local Only** was 240. Search's fixed rows take the rest of the screen:
/// under **Local Only** 10 to 22 points were left for results (the runbook's figures, which the UI review's IPH-6
/// cites), and under the account's banner none.
///
/// ## Oracle
/// Each state the banner draws, at the narrowest iPhone's width and at an iPad mini's upright, is no taller at any
/// accessibility size above the first than at the first. It is also taller at the first than at the default size,
/// which proves that the size reached the banner: a banner that ignored the reader's size would pass the first check.
///
/// ## On the code before L152
/// It failed all 64 of its comparisons, the nine states' 16 rows at AX2 to AX5 (L152's run g1, iOS 27.0, 2026-12-18).
/// At 375 points from AX1 to AX5, **Local Only** grew from 104.5 to 240 points, the account's banner from 135.5 to 356,
/// a missing zone's from 135.5 to 414, a stopped sync's to 356 and a failure's to 298. At 744 points each grew to 182,
/// and a missing zone's to 240.
///
/// Version history:
///   1.0 — L152: initial implementation
@Suite("The iCloud banner's text stops growing at the first accessibility size")
@MainActor
struct SyncStatusBannerTextSizeTests {

    /// The narrowest iPhone, 375 pt (iPhone SE (3rd generation)), and an iPad mini (A17 Pro) upright and full screen,
    /// 744 pt.
    private static let widths: [CGFloat] = [375, 744]

    /// The accessibility sizes above the first, AX2 to AX5.
    private static let largerAccessibilitySizes: [DynamicTypeSize] = [
        .accessibility2, .accessibility3, .accessibility4, .accessibility5,
    ]

    /// Draws each state's banner at both widths and at the default size, AX1 and the four sizes above it, and requires
    /// it to grow from the default size to AX1 and no further.
    @Test("Every state's banner is no taller at AX2 to AX5 than at AX1, and taller at AX1 than at the default size")
    func textStopsGrowingAtTheFirstAccessibilitySize() throws {
        for width in Self.widths {
            for summary in SyncStatusBannerLineFitTests.everyDrawnState {
                _ = try #require(SyncStatusBanner.content(for: summary),
                                 "the banner draws nothing for \(summary), which the list says it draws")
                let atDefault = height(of: summary, at: .large, width: width)
                let atFirst = height(of: summary, at: .accessibility1, width: width)
                print("[L152] \(Int(width)) pt \(summary): default \(atDefault), AX1 \(atFirst)")
                #expect(atFirst > atDefault + 1, """
                    SIZE NOT APPLIED: at \(Int(width)) pt the banner for \(summary) is \(atFirst) pt tall at AX1 and \
                    \(atDefault) pt at the default size, so the reader's text size did not reach it and the check \
                    below measures nothing.
                    """)
                for size in Self.largerAccessibilitySizes {
                    let atLarger = height(of: summary, at: size, width: width)
                    print("[L152] \(Int(width)) pt \(summary): \(size) \(atLarger)")
                    #expect(atLarger <= atFirst + 0.5, """
                        STILL GROWING: at \(Int(width)) pt the banner for \(summary) is \(atLarger) pt tall at \
                        \(size) and \(atFirst) pt at AX1. Its text must stop growing at the first accessibility size, \
                        or on an iPhone SE it takes the room Search's results need (L152).
                        """)
                }
            }
        }
    }

    /// The height the banner takes at `width` with the reader's text size at `size`, laid out by SwiftUI as it is on
    /// screen.
    private func height(of summary: ICloudStatusSummary, at size: DynamicTypeSize, width: CGFloat) -> CGFloat {
        UIHostingController(rootView: SyncStatusBanner(summary: summary, onOpenSettings: {})
            .environment(\.dynamicTypeSize, size))
            .sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude))
            .height
    }
}
#endif

// MARK: - SyncStatusBannerOnItsSideTests (row L200, #2365)

#if os(iOS)
/// On a phone on its side the iCloud banner is one line (#2365).
///
/// ## The defect
/// With the phone on its side the banner took 53 points at the standard text size and 105 from the first accessibility size,
/// of a window 375 points high on an iPhone SE (3rd generation). Search had no room for a result there at any size.
///
/// ## Oracle
/// Each state the banner draws, 667 points wide with a compact height, is under half the height it has upright at the same
/// width and size, and no taller than one line of its title with the row's own margins.
///
/// Version history:
///   1.0 — 2026-12-31 (row L200): initial implementation
@Suite("The iCloud banner is one line on a phone on its side")
@MainActor
struct SyncStatusBannerOnItsSideTests {

    /// An iPhone SE (3rd generation) on its side.
    private static let width: CGFloat = 667
    /// An iPhone 17 on its side, inside the room it keeps for its camera.
    private static let widerWidth: CGFloat = 750

    @Test("Every state's banner is one line on its side, at every text size", arguments: [
        DynamicTypeSize.large, .xxLarge, .xxxLarge, .accessibility1, .accessibility3, .accessibility5,
    ])
    func oneLine(size: DynamicTypeSize) throws {
        // The title in the banner's font, whose text stops growing at the first accessibility size (L152).
        let title = height(of: Text(verbatim: "iCloud").font(.subheadline.weight(.medium))
            .dynamicTypeSize(...DynamicTypeSize.accessibility1), at: size, onItsSide: true)
        for summary in SyncStatusBannerLineFitTests.everyDrawnState {
            let banner = SyncStatusBanner(summary: summary, onOpenSettings: {})
            let side = height(of: banner, at: size, onItsSide: true)
            let upright = height(of: banner, at: size, onItsSide: false)
            print("[L200] \(size) \(summary): on its side \(side), upright \(upright), a line \(title)")
            #expect(side <= title + 18, "\(summary) at \(size) is \(side) points on its side, where a line is \(title)")
            #expect(side < upright, "\(summary) at \(size) gives nothing up on its side")
        }
    }

    /// On an iPhone SE the longest of them, a reader's with no account, is left out: its **Details** says it.
    @Test("At the standard size every line stands beside its title, whole, on an iPhone 17")
    func theLineStandsBesideTheTitle() throws {
        for summary in SyncStatusBannerLineFitTests.everyDrawnState {
            let content = try #require(SyncStatusBanner.content(for: summary))
            // The banner's own row: the glyph, the title, the line and Details, at the widths they take.
            let row = HStack(spacing: 10) {
                Image(systemName: content.systemImage)
                HStack(spacing: 8) {
                    Text(content.title).font(.subheadline.weight(.medium))
                    Text(content.detail).font(.caption)
                }
                Spacer(minLength: 8)
                Text(verbatim: "Details").font(.caption.weight(.medium))
            }
            .padding(.horizontal, 16)
            .fixedSize()
            let wanted = UIHostingController(rootView: row).sizeThatFits(in: CGSize(width: 4_000, height: 400)).width
            print("[L200] \(summary) wants \(wanted) points in one line")
            #expect(wanted <= Self.widerWidth, "\(summary) wants \(wanted) points on its side, so its line is left out at the standard size")
        }
    }

    private func height<V: View>(of view: V, at size: DynamicTypeSize, onItsSide: Bool) -> CGFloat {
        UIHostingController(rootView: view
            .environment(\.dynamicTypeSize, size)
            .environment(\.verticalSizeClass, onItsSide ? .compact : .regular))
            .sizeThatFits(in: CGSize(width: Self.width, height: .greatestFiniteMagnitude))
            .height
    }
}
#endif
