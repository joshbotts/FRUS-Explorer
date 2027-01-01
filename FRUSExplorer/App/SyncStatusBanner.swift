// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - SyncStatusBanner

/// The workspace-level iCloud indicator on iOS (#665).
///
/// ## Why iOS needed one
/// `AppState`'s iCloud state has driven the macOS status bar since #188 — **Local Only** in
/// orange with the init diagnostic in its tooltip, **iCloud Sync**, **Syncing…** with a spinner,
/// and the failure message. On iOS the same state reached only `SettingsView`, three taps from
/// the workspace, so a user whose sync was off or broken had no way to notice while they worked.
/// The whole point of the state is that data is silently not moving; putting it where nobody
/// looks defeats it.
///
/// ## What it shows, and what it stays quiet about
/// Only the states a researcher needs to act on, read from `ICloudStatusSummary` — the same one
/// status the Settings root and the macOS status bar show, so the three never disagree:
///
/// - **Local Only** — sync is disabled or the container failed to initialise. Notes, tags and
///   collections made now stay on this device. This is the one that matters, and it persists
///   until it is no longer true.
/// - **iCloud Account Issue** — no account (or iCloud off for the app), restricted, or undetermined,
///   with the account's own explanation. This used to arrive titled **iCloud Sync Failed**, because
///   the health check wrote the account's description into the sync-event state and the banner read
///   that state raw: a researcher who had simply never signed in was told a sync had failed.
/// - **iCloud Copy Missing** — the private zone is gone, so nothing uploads or downloads, and this
///   device may hold the only copy of the research.
///   Added with the summary: it is the silent failure the zone check exists for, and it lived only
///   in Settings, three taps away — the problem #665 solved for failures. It is safe to announce
///   only because a FAILED zone listing records "unknown" rather than "missing", and so does one
///   taken before the launch's setup has ended (L174), so neither a network blip nor a first launch
///   reads as a deletion. It says nothing of Fix iCloud Sync, which would clear this device's copy.
/// - **iCloud Sync Stopped** — an upload failed in an earlier launch and none has succeeded since
///   (#1531, lane SYNC). The reader has relaunched already, so it promises no retry: sync has
///   stopped on this device and the changes are kept here. It does not go quiet for an import that
///   succeeds or an upload in flight — only a successful upload ends it.
/// - **iCloud Sync Failed** — with a line that says the reader's changes are kept on this device
///   and that relaunching tries again (#1531). It used to show the observer's redacted reason —
///   "CKErrorDomain partialFailure (2)" after the build-48 update — which told a researcher nothing
///   they could act on. The reason is still one tap away: **Details** opens the Settings root,
///   whose iCloud Sync row shows it as **Sync Error**, and the Sync Log keeps every event. An
///   upload that failed earlier in this launch keeps it up until an upload succeeds.
///
/// It says **nothing** while sync is healthy, and nothing while a sync is merely in flight. A
/// spinner that appears on every import would be its own kind of churn — the same reasoning that
/// keeps the indexing banner off screen between volumes — and "iCloud is working" is not news.
/// `.syncing`, `.succeeded` and `.idle` render nothing at all.
///
/// ## Why a banner rather than a chip
/// It rides the same `.safeAreaInset(edge: .bottom)` as `IndexingBannerView`, which is what the
/// issue asked for: the app already has one place where it tells you something about the state
/// of your data, and this belongs beside it rather than inventing a second vocabulary. When both
/// want the space the indexing banner wins — that one is transient and finishes; this one waits.
///
/// ## Why it's one line on a phone on its side
/// It took a third of what the bars leave there (row L200, #2365): 53 points at the standard size, and 105 from the first
/// accessibility size, under a search field and over the tabs in a window 375 points high. So with the phone on its side the
/// line stands beside the title where both fit, and the title stands alone where they don't.
///
/// ## Why its text stops growing at the first accessibility size
/// It sits above the tab bar on every tab and can't be dismissed, so a reader with iCloud off sees
/// it over whatever they open. Its text grew with the reader's size without limit: on an iPhone SE
/// at the largest accessibility size the account's banner was 356 points tall, its title broken
/// over four lines, and under Search's fixed rows no result showed (L152). Held at AX1, it's 135.5
/// points tall there at every accessibility size. The cap holds on iPhone and iPad (the owner's
/// answer 671). It's Search's own rule for the bars around its results: the selection bar's text
/// and the actions bar's glyphs stop at AX1 too (#1576, #1307). Nothing is lost. VoiceOver reads the
/// whole title and line, and **Details** opens Settings, whose iCloud row says it at the reader's
/// own size.
///
/// Version history:
///   1.0 — Session 2026-08-07: #665
///   1.1 — accessibility identifier, so the #1070 keyboard gate can be asserted end-to-end
///   1.2 — reads `ICloudStatusSummary` instead of the raw event state: an account problem is titled
///          as one, and a missing sync zone is announced
///   1.3 — #1531: a failed sync's detail line says the changes are kept and to relaunch, not the
///          raw error; `Content.accessibilityLabel` is what VoiceOver reads
///   1.4 — #1531, lane SYNC: **iCloud Sync Stopped**, for an upload failure remembered across
///          launches, in words of its own
///   1.5 — L116 (#2106): the account title is `ICloudAccountCopy.title`, which the Mac's status chip
///          shows too, and the no-account line beneath it names both causes CloudKit gives it for
///   1.6 — L136 (#2259): the line's two-line limit is `detailLineLimit`, which
///          `SyncStatusBannerLineFitTests` lifts to see whether a line wants a third on the narrowest iPhone
///   1.7 — L152 (the owner's answer 671): the text stops growing at the first accessibility size, on iPhone
///          and iPad, which `SyncStatusBannerTextSizeTests` holds
///   1.8 — L174 (the owner's answer 791): a missing zone is titled *iCloud Copy Missing*, and its line sends the reader
///          to Details, where it sent them to Fix iCloud Sync
///   1.9 — 2026-12-31 (row L200, #2365): one line on a phone on its side
struct SyncStatusBanner: View {

    /// The one iCloud status to show — `AppState.iCloudStatusSummary`.
    let summary: ICloudStatusSummary
    /// Opens the place with the detail — the Settings root, whose iCloud Sync row explains it.
    let onOpenSettings: () -> Void
    /// How many lines the detail may take: two, on screen. `SyncStatusBannerLineFitTests` draws the
    /// banner with no limit beside the banner with this one, at the narrowest iPhone's width, and a
    /// line that is taller without it would be cut off there (#2259).
    var detailLineLimit: Int? = 2
    #if os(iOS)
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    #endif

    /// Whether the banner is one line, as it is on a phone on its side (row L200, #2365).
    private var isOneLine: Bool {
        #if os(iOS)
        verticalSizeClass == .compact
        #else
        false
        #endif
    }

    /// What the banner says for one status.
    struct Content: Equatable {
        /// The bold first line.
        let title: String
        /// The explanation beneath it, at most two lines.
        let detail: String
        /// The leading SF Symbol.
        let systemImage: String
        /// The symbol's colour.
        let tint: Color

        /// What VoiceOver reads for the whole banner: the title, then the detail.
        var accessibilityLabel: String { "\(title). \(detail)" }
    }

    /// What the banner says for `summary`, or `nil` when there is nothing worth interrupting the
    /// workspace for. The whole visibility and wording rule, in one pure function the tests call.
    static func content(for summary: ICloudStatusSummary) -> Content? {
        switch summary {
        case .localOnly:
            return Content(
                title: String(localized: "sync.banner.localOnly.title", defaultValue: "Local Only"),
                detail: String(localized: "sync.banner.localOnly.detail",
                               defaultValue: "Notes, tags, and collections you make now stay on this device."),
                systemImage: "icloud.slash",
                tint: FRUSTheme.warningText)
        case .accountUnavailable(let status):
            // One title for every unavailable status — the explanation beneath names which, in
            // the same words the Settings row uses — so no restricted or undetermined account is
            // told it is "not signed in". The Mac's status chip shows the same title (L116).
            return Content(
                title: ICloudAccountCopy.title,
                detail: AppState.accountStatusDescription(status),
                systemImage: "person.crop.circle.badge.exclamationmark",
                tint: FRUSTheme.warningText)
        case .zoneMissing:
            return Content(
                title: String(localized: "sync.banner.zoneMissing.title",
                              defaultValue: "iCloud Copy Missing"),
                detail: String(localized: "sync.banner.zoneMissing.detail",
                               defaultValue: "Nothing syncs, and this device may hold the only copy. See Details."),
                systemImage: "exclamationmark.icloud.fill",
                tint: .red)
        case .stopped:
            // #1531: an upload failed in an EARLIER launch and none has succeeded since. The reader
            // has relaunched already, so this says nothing about relaunching and promises no retry;
            // it says only what is true — sync has stopped here, and the changes are safe here.
            // When it started, and why, is on the Settings row Details opens.
            return Content(
                title: String(localized: "sync.banner.stopped.title", defaultValue: "iCloud Sync Stopped"),
                detail: String(localized: "sync.banner.stopped.detail",
                               defaultValue: "Sync stopped on this device; your changes are kept here."),
                systemImage: "exclamationmark.icloud.fill",
                tint: .red)
        case .failed:
            // #1531: what the reader needs, not the error. The redacted message stays where it was:
            // the Settings row Details opens and the macOS status bar show it, and the Sync Log
            // logs the same error's domain and code.
            //
            // This is the wording for ONE failed sync event: the most recent event failed, and the
            // next may not. A failure remembered across launches — an upload that has not succeeded
            // since — is a different state, which lane SYNC adds with words of its own. It must not
            // borrow this line: the reader would already have relaunched, and it failed again.
            return Content(
                title: String(localized: "sync.banner.failed.title", defaultValue: "iCloud Sync Failed"),
                detail: String(localized: "sync.banner.failed.detail",
                               defaultValue: "Your changes are kept on this device. Relaunch the app to try again."),
                systemImage: "exclamationmark.icloud",
                tint: .red)
        case .syncing, .succeeded, .idle:
            return nil
        }
    }

    /// Whether there is anything worth interrupting the workspace for.
    ///
    /// Static so the host can ask before reserving layout space, without building the view.
    static func isWorthShowing(_ summary: ICloudStatusSummary) -> Bool {
        content(for: summary) != nil
    }

    var body: some View {
        if let content = Self.content(for: summary) {
            HStack(spacing: 10) {
                Image(systemName: content.systemImage)
                    .foregroundStyle(content.tint)
                    .accessibilityHidden(true)
                if isOneLine {
                    // The line beside the title where both fit, and else the title alone: Details says the rest, and so does VoiceOver.
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            title(content)
                            detail(content)
                        }
                        title(content)
                    }
                    .lineLimit(1)
                } else {
                    VStack(alignment: .leading, spacing: 1) {
                        title(content)
                        detail(content)
                            .lineLimit(detailLineLimit)
                    }
                }
                Spacer(minLength: 8)
                Button(String(localized: "sync.banner.details", defaultValue: "Details")) {
                    onOpenSettings()
                }
                .font(.caption.weight(.medium))
                .buttonStyle(.borderless)
            }
            // The glyph, the title, the line and Details stop growing at the first accessibility size (L152, the
            // owner's answer 671), as the selection bar's text does (#1576). At AX5 on an iPhone SE the account's
            // banner was 356 points tall, and Search's results had no room left; held here it's 135.5.
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .padding(.horizontal, 16)
            .padding(.vertical, isOneLine ? 6 : 10)
            .frame(maxWidth: .infinity)
            .background(.bar)
            .overlay(alignment: .top) { Divider() }
            .accessibilityElement(children: .combine)
            .accessibilityLabel(Text(verbatim: content.accessibilityLabel))
            // #1070's contract is observable only if the occluder can be named. This banner is
            // the inset's commonest occupant — for a local-only user it is up permanently — so
            // `KeyboardDismissBarReachTests` asserts through this identifier that the inset has
            // yielded while the keyboard is raised. An identifier rather than the label, which is
            // localized and composed from two more localized strings.
            .accessibilityIdentifier("tabShell.syncBanner")
        }
    }

    private func title(_ content: Content) -> some View {
        Text(content.title)
            .font(.subheadline.weight(.medium))
    }

    private func detail(_ content: Content) -> some View {
        Text(content.detail)
            .font(.caption)
            .foregroundStyle(.secondary)
    }
}
