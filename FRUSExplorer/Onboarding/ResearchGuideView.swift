// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - ResearchGuideView

/// Standalone presentation of the FRUS educational pages, independent of
/// the indexing flow.
///
/// `IndexingEducationView` was originally built to run only once, while the
/// first index builds. Its content — what FRUS is, how the corpus evolved,
/// how to read a document, and how to research with it — is also valuable
/// as an on-demand reference, so this wrapper re-presents the same five
/// pages with `presentationContext: .standalone`:
///  - the final page offers "Done" instead of the onboarding "Start exploring"
///  - the guide can open directly to a specific page via
///    `AppState.researchGuideInitialPageId`, which contextual entry points
///    (e.g. an info affordance in the Source Explorer) set just before
///    presenting the guide
///
/// ## Entry points
/// - **iOS/iPadOS**: presented as a sheet from **Settings ▸ About**, off `AboutView`'s own
///   `showsResearchGuide` state. It used to hang off an `AppState` flag, which every open iPad
///   window's Settings tab was bound to at once (#752 / L-43).
/// - **An iPad's menu bar**: presented by `GuideWindow` over the window in front, whatever it shows, from
///   Help (row L196)
/// - **macOS**: a value-based `WindowGroup(for: ResearchGuideWindowID.self)` (#363 #7 — the
///   singleton `Window(id: "frus.researchGuide")` it replaced is gone), reachable from the Help menu
///
/// Version history:
///   1.0 — Session 2026-06-06: introduced alongside the standalone
///         `IndexingEducationView.PresentationContext`
///   1.1 — 2026-09-23: #1352 review — the macOS entry point is the value-based window group,
///         not the `Window(id:)` scene #363 #7 retired
///   1.2 — 2026-12-30 (row L196): an iPad's Help menu opens it too
struct ResearchGuideView: View {

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let initialPageId = appState.researchGuideInitialPageId
        content(initialPageId: initialPageId)
            // Consume the deep-link request so a later plain "open the guide"
            // (with no requested topic) starts from the first page again.
            .onDisappear {
                appState.researchGuideInitialPageId = nil
            }
    }

    @ViewBuilder
    private func content(initialPageId: String?) -> some View {
        #if os(iOS)
        NavigationStack {
            educationView(initialPageId: initialPageId)
                .navigationTitle(String(localized: "researchGuide.title",
                                        defaultValue: "Research Guide"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(String(localized: "researchGuide.close", defaultValue: "Close")) {
                            dismiss()
                        }
                    }
                }
        }
        #else
        educationView(initialPageId: initialPageId)
        #endif
    }

    private func educationView(initialPageId: String?) -> some View {
        IndexingEducationView(
            initialPageId: initialPageId,
            presentationContext: .standalone,
            onComplete: { dismiss() }
        )
        // Re-create the view (and its internal page-index state) when the
        // requested topic changes, so a second contextual deep link while
        // the guide is already open jumps to the new page.
        .id(initialPageId ?? "default")
    }
}

#if os(macOS)
/// The window value for the macOS FRUS Research Guide window group (#363 #7).
///
/// A deliberately **empty, always-equal** marker: the guide is a single standalone
/// reference window, so every open resolves to the one window (SwiftUI reuses a
/// value-based window when the presented value compares equal). Migrating the guide
/// from a singleton `Window(id:)` to a `WindowGroup` for this value (`frus.guide`)
/// takes it **off the macOS Window menu** (value-based groups aren't auto-listed);
/// the guide stays reachable from **Help ▸ FRUS Research Guide**, Settings, and the
/// contextual `ResearchGuideLinkButton`s. The requested topic is **not** carried in
/// this value — it flows through `AppState.researchGuideInitialPageId`, which
/// `ResearchGuideView.body` reads directly (and re-keys on), so both a fresh open
/// and a deep-link into an already-open guide jump to the right page.
///
/// Version history:
///   1.0 — #363 #7: initial implementation (value-based, off the Window menu)
struct ResearchGuideWindowID: Codable, Hashable {}

/// Marker value for the About window (#824(3)).
///
/// Always-equal, so `WindowGroup(id: "about", for:)` reuses one window exactly as the singleton
/// `Window` it replaced did — while leaving the macOS Window menu, which lists one entry per
/// `Window` scene and offers no way to suppress one. About belongs in the app menu, where it
/// already is.
struct AboutWindowID: Codable, Hashable {}

/// Marker value for the New Project window (#824(3)). Same shape and reason as ``AboutWindowID``:
/// New Project is an action rather than a place, so it does not belong in a list of windows.
struct NewProjectWindowID: Codable, Hashable {}
#endif

// MARK: - ResearchGuideLinkButton

/// Contextual entry point that opens the standalone Research Guide
/// pre-scrolled to a specific `EducationPage`.
///
/// Several screens reference concepts the Research Guide explains in more
/// depth — Source Explorer's source-note breakdown opens "Understanding What
/// You're Reading" (`EducationPage.page3`, id `"understanding-documents"`),
/// NARA Lookup opens "Using FRUS for Research" (`EducationPage.page4`, id
/// `"research-practices"`, whose *Editorial Notes as a Finding Aid* is the
/// guide's account of the lookup), and Archival Analytics opens the
/// `"series-sourcing"` dashboard. Rather than duplicating "set the deep-link
/// target, then present the guide" at each call site, this button centralizes it:
///  - sets `AppState.researchGuideInitialPageId` to `pageId`
///  - **macOS**: opens the guide window with `openWindow(value: ResearchGuideWindowID())` —
///    the value-based window group #363 #7 put in place of the old `Window(id:)` scene
///  - **iOS/iPadOS**: presents `ResearchGuideView` as a local sheet
///
/// An unknown `pageId` opens the guide at its first page without complaint, so
/// pass a string LITERAL naming an `EducationPage.all` id:
/// `ResearchGuideDeepLinkTests` reads every call's literal and fails on one that
/// names no page, and on one it cannot read (#1352).
///
/// Version history:
///   1.0 — Session 2026-06-06: introduced for contextual deep-links from
///         Source Explorer, NARA Catalog Lookup, and document source notes
///   1.1 — 2026-09-23: #1352 — the doc named `"app-features"`, retired in Session
///         163, as the NARA Lookup target, and a `Window(id:)` scene #363 #7 replaced
///         as the macOS window; the call sites, the body and this comment now agree
struct ResearchGuideLinkButton: View {

    /// The `EducationPage.id` to open the guide to.
    let pageId: String
    /// Accessible label and toolbar/menu title for the button, e.g.
    /// "Learn About Source Notes".
    let label: String

    @Environment(AppState.self) private var appState

    #if os(macOS)
    @Environment(\.openWindow) private var openWindow
    #else
    @State private var showGuide = false
    #endif

    var body: some View {
        Button {
            // Set the deep-link target *before* presenting/opening the guide
            // — `ResearchGuideView` reads it on appearance.
            appState.researchGuideInitialPageId = pageId
            #if os(macOS)
            openWindow(value: ResearchGuideWindowID())   // #363 #7: value-based guide window
            #else
            showGuide = true
            #endif
        } label: {
            Label(label, systemImage: "questionmark.circle")
        }
        #if os(iOS)
        .sheet(isPresented: $showGuide) {
            ResearchGuideView()
        }
        #endif
    }
}
