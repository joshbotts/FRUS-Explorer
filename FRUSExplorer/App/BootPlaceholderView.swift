// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - BootPlaceholderView

/// "We are still starting up" — the one surface that says so, rather than lying (#753).
///
/// ## Why this exists
/// The app's async boot runs *after* the first frame: the CloudKit check, sentinel read, FTS5 store
/// open, pipeline init, duplicate-record cleanup and research-trail migration all complete before
/// `searchService`, `crossReferenceStore` and `downloadManager` exist. Every surface that reads one
/// of those had a branch for "it is nil", and each of them rendered a **definitive** statement:
///
/// - the Search tab said *"Search Unavailable — the search index is not available"* over a fully
///   built index of 316,839 documents (audit M-23);
/// - a restored Cross-Reference Graph window said *"No Document Selected"* while holding a perfectly
///   good request (M-22);
/// - and `ContentView` routed a long-onboarded user with hundreds of volumes back to the first-run
///   **Welcome** screen (M-20), because `hasDownloadedVolumes(in: nil)` is `false` and a nil
///   download manager is indistinguishable from an empty library.
///
/// None of those is a wait; all three read as loss or breakage, and the flash lengthens with store
/// size — worst exactly for the users with most to lose.
///
/// macOS Search already carried the fix, with a comment naming the principle: a restored surface
/// "never renders the definitive empty state as a lie". This is that placeholder, extracted so the
/// three iOS sites share one vocabulary instead of three near-copies.
///
/// ## What this is not
/// It is not an error state and must never replace one. A store that genuinely failed to open still
/// needs to say so — the point of the distinction is that "not yet" and "not working" stopped being
/// the same sentence. `givesWayToIndexFailure(in:)`, below, is how a view that shows this one says it.
///
/// Version history:
///   1.0 — Session 2026-08-08: #753 (audit M-20, M-22, M-23)
///   1.1 — L125: `waitsForBoot()`, which shows it in place of a window's content until the boot is done
///   1.2 — L173 (the owner's answer 799): `SearchIndexFailureCopy` and `givesWayToIndexFailure(in:)`, for an index
///          that would not open
///   1.3 — 2026-12-30: L210 (the owner's answer 1069) — `UnreadListView` and `UnreadListRow`, for a list that an open index
///          couldn't give
struct BootPlaceholderView: View {

    /// Optional line under the spinner, naming what this particular surface is waiting for.
    var detail: String?

    var body: some View {
        VStack(spacing: 10) {
            ProgressView()
            Text(String(localized: "boot.preparingIndex", defaultValue: "Preparing your index…"))
                .font(.headline)
            if let detail {
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // One announcement for the whole surface, so VoiceOver says "still working" rather than
        // reading a spinner with no context.
        .accessibilityElement(children: .combine)
        .accessibilityLabel(String(localized: "boot.preparingIndex.a11y",
                                   defaultValue: "Preparing your index. This surface will fill in when startup finishes."))
    }
}

// MARK: - An index that would not open

/// What the app says of a search index that would not open (L173; the owner's answer 799).
///
/// Version history:
///   1.0 — 2026-12-22 (L173, answer 799): initial implementation
enum SearchIndexFailureCopy {

    /// What is wrong: the title, where the message has a page or a banner to itself.
    static let title = String(localized: "searchIndex.failed.title",
                              defaultValue: "The app couldn’t open its search index")

    /// What to do about it, under the title.
    static let detail = String(localized: "searchIndex.failed.detail",
                               defaultValue: "Quit the app and open it again. If this message comes back, the index is damaged. Choose Rebuild From Scratch in Settings → Volumes & Storage to build a new one from the volumes on this device. Your notes, tags, and highlights aren’t affected.")

    /// Both as one text, for an error drawn as one.
    static let message = "\(title). \(detail)"
}

/// What the app says of a search index that would not open, where a page has nothing to show without one.
///
/// At the largest text sizes it is taller than an iPhone's page, and then it scrolls.
struct SearchIndexFailedView: View {

    var body: some View {
        ViewThatFits(in: .vertical) {
            message
            ScrollView { message }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var message: some View {
        ContentUnavailableView(SearchIndexFailureCopy.title, systemImage: "exclamationmark.triangle",
                               description: Text(SearchIndexFailureCopy.detail))
    }
}

extension View {

    /// Shows what is wrong with the search index here when it would not open, and this view otherwise.
    ///
    /// For a view that waits for the index, which would otherwise wait for good. It goes by the failure the launch
    /// recorded (`AppState.searchIndexFailure`) and not by what is missing: the same things are missing while the app
    /// starts.
    @ViewBuilder
    func givesWayToIndexFailure(in appState: AppState?) -> some View {
        if appState?.searchIndexFailure == nil {
            self
        } else {
            SearchIndexFailedView()
        }
    }
}

// MARK: - A list the index couldn't give

/// What stands in place of a list that couldn't be read from an open index: the title, what failed and what to do about it,
/// and *Retry* (L210; the owner's answer 1069).
///
/// For a page or a panel of its own. On iPhone and iPad the system's view scrolls by itself where the sentence is taller than
/// the page, and on the Mac it fills the column, or the search field over it would sink (row L198 measured both).
///
/// Version history:
///   1.0 — 2026-12-30 (L210): initial implementation
struct UnreadListView: View {
    /// The title. *This List Didn’t Load*, unless the page has one of its own.
    var title = FailureWords.listNotLoaded
    /// What failed, and what to do about it.
    let sentence: String
    /// Reads the list again.
    let retry: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: "exclamationmark.triangle")
        } description: {
            Text(sentence)
        } actions: {
            Button(FailureWords.retry, action: retry)
                .buttonStyle(.bordered)
                .accessibilityIdentifier("unreadList.retry")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// The same in a row of a list or a form that has other rows (L210).
///
/// Version history:
///   1.0 — 2026-12-30 (L210): initial implementation
struct UnreadListRow: View {
    /// What failed, in a few words. `nil` where the sentence says it all.
    var title: String?
    /// What failed, and what to do about it.
    let sentence: String
    /// Reads the list again.
    let retry: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let title {
                Label(title, systemImage: "exclamationmark.triangle")
                    .font(.headline)
            }
            Text(sentence)
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Button(action: retry) {
                Label(FailureWords.retry, systemImage: "arrow.clockwise")
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("unreadList.retry")
        }
        .padding(.vertical, 6)
    }
}

// MARK: - Waiting for the boot

/// Shows ``BootPlaceholderView`` in place of a window's content until the app has started, then the content.
///
/// ## Why a window waits, rather than its view looking again (L125)
/// A window left open at a quit is drawn before the app has an index. A view that looks for what the boot
/// makes once, as it first appears, finds nothing then and never looks again. Seen on 1.1 (1865) in the Mac
/// check copy on 2026-12-13, with each window the only one to come back:
///
/// - Cross-Reference Graph's volume list said *No Indexed Volumes*, over 298 of them;
/// - Chronology's Show button did nothing until the window was closed and opened again.
///
/// Corpus Analytics and Word Cloud look once too, by reading: on the iPad, a window left on a term's chart or a
/// volume's cloud would have come back without it. A view made once the boot is done finds what it looks for, so
/// none of the four has to know about a relaunch.
///
/// The windows that need no gate watch for what they need, or read nothing the boot makes:
/// `WindowBootTests` says which, for each.
///
/// ## When the index would not open (L173)
/// The boot ends all the same, and the view would look for its index then and find none. So the gate says what is
/// wrong in its place, and the view is made once there is an index, which Rebuild From Scratch can bring later.
private struct BootGate: ViewModifier {

    @Environment(AppState.self) private var appState

    func body(content: Content) -> some View {
        Group {
            if appState.isBootComplete {
                content
            } else {
                BootPlaceholderView()
            }
        }
        .givesWayToIndexFailure(in: appState)
    }
}

extension View {

    /// Shows ``BootPlaceholderView`` here until the app has started, then this view, made only then. Where the search
    /// index would not open, it shows that instead, until there is one.
    ///
    /// For a window's content, and inside the `.task` that starts the app: the other way round, a window that
    /// comes back alone would wait for a boot nothing has begun. The app's state must be in the environment.
    func waitsForBoot() -> some View {
        modifier(BootGate())
    }
}
