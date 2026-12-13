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
/// the same sentence.
///
/// Version history:
///   1.0 — Session 2026-08-08: #753 (audit M-20, M-22, M-23)
///   1.1 — L125: `waitsForBoot()`, which shows it in place of a window's content until the boot is done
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
private struct BootGate: ViewModifier {

    @Environment(AppState.self) private var appState

    func body(content: Content) -> some View {
        if appState.isBootComplete {
            content
        } else {
            BootPlaceholderView()
        }
    }
}

extension View {

    /// Shows ``BootPlaceholderView`` here until the app has started, then this view, made only then.
    ///
    /// For a window's content, and inside the `.task` that starts the app: the other way round, a window that
    /// comes back alone would wait for a boot nothing has begun. The app's state must be in the environment.
    func waitsForBoot() -> some View {
        modifier(BootGate())
    }
}
