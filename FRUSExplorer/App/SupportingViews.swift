// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

#if os(macOS)

import AppKit
import SwiftUI
import SwiftData
import UniformTypeIdentifiers

// MARK: - HighlightCoordinator

/// Shared observable state for the document highlight workflow on macOS.
///
/// Owned by `MainWindowView` and passed by reference to both `ResearchRailView`
/// (which hosts the highlight affordances) and `MacDocumentView` (which performs text
/// selection and SwiftData insertion). Resetting on document navigation is handled
/// by `MainWindowView.onChange(of: currentEntry)`.
///
/// Session 147: removed `showHighlightMode`, `highlightTextSelection`, and
/// `createHighlightAction` — the WebKit renderer uses `webKitSelectionRange` instead.
///
/// Authoring Phase 5 review fixes: `currentRenderingVersion` removed in favour of
/// `makeExcerptCaptureAction` — MacDocumentView builds the whole excerpt capture,
/// re-extracting the frozen passage from the flat text next to its anchors.
///
/// Research-rail redesign: `ResearchStripView` was retired; the rail is the host.
@Observable
final class HighlightCoordinator {

    /// WebKit selection range — `(start, end)` UTF-16 offsets into the flat text.
    /// Non-nil when the user has an active selection in `FRUSDocumentWebView`.
    /// Cleared after a highlight is created or the selection is collapsed.
    var webKitSelectionRange: (Int, Int)? = nil

    /// The raw text of the current WebKit selection, as reported by
    /// `window.getSelection().toString()`. Pre-populates the NARA Catalog lookup field.
    var webKitSelectedText: String? = nil

    /// The enclosing footnote body for a footnote selection (the JS `blockText`, #269), or
    /// `nil` for an in-document selection. Feeds the NARA lookup's candidate-citation scan,
    /// which needs the whole note — a footnote selection has no offset range for Swift's
    /// own block-aware look-around.
    var webKitSelectedBlockText: String? = nil

    /// Called by `MacDocumentView` to create a `DocumentHighlight` from the
    /// WebKit selection range and colour chosen in `highlightColorPicker`.
    var createWebKitHighlightAction: ((DocumentHighlight.Color) -> Void)? = nil

    /// Builds an excerpt capture from the current selection (Authoring Phase 5).
    /// Registered by `MacDocumentView` — which owns the render model — so the frozen
    /// passage is re-extracted block-aware from the flat text alongside its offsets
    /// and rendering version (decision A9), never frozen from the raw
    /// `sel.toString()` string (which includes `data-skip` footnote-marker digits
    /// the offsets exclude). Returns `nil` when no selection text is available.
    var makeExcerptCaptureAction: (() -> CollectionExcerptCapture?)? = nil

    /// The `DocumentHighlight.id` of the most recently created highlight.
    /// Non-nil while the "Add Note to Highlight" button should be enabled.
    var pendingHighlightLink: UUID? = nil

    func reset() {
        webKitSelectionRange = nil
        webKitSelectedText   = nil
        webKitSelectedBlockText = nil
        pendingHighlightLink = nil
        createWebKitHighlightAction = nil
        makeExcerptCaptureAction = nil
    }
}

// MARK: - SummaryBlockView

/// Inline AI summary block rendered within the document body — macOS only, by this file's own
/// `#if os(macOS)` fence and by its single fenced mount in `ResearchRailView`.
///
/// Shows the most recent summary with the name of the prompt that MADE it, and history cycling
/// controls. Collapses to a "Summarize this Document" prompt when no summary exists.
///
/// The old header claimed the block is "hidden entirely when `SummarizationService` is
/// unavailable". It was not: the mount tests only for a summary or a service, so the block rendered
/// with its generate controls pressable and `regenerateSummary` returned on its first line. Since
/// R-5 P3b-6 the CONTROLS are gated on the service, which is what that sentence described.
///
/// Version history:
///   1.0 — New UI scaffolding
///   1.1 — R-5 P3b-6: Regenerate runs the summary's own prompt; the prompt is named rather than
///         asserted "custom"; seven literals keyed; the four silent failure paths closed
///   1.2 — L20 (#1920, HCD-5): the sentence for no summary says why Apple Intelligence cannot make one
///         (`AppleIntelligenceAvailability`)
///   1.3 — L197 (#2422): a summary being made says which part it's on, with *Stop* (`SummaryRunRow`)
struct SummaryBlockView: View {
    @Bindable var vm: DocumentViewModel
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext

    @State private var showPromptPicker: Bool = false

    /// Whether the on-device model can generate new summaries right now.
    /// Existing summaries (possibly synced from other devices) are always shown;
    /// only the generate/regenerate affordances are gated.
    private var aiAvailable: Bool { AppleIntelligenceProvider.shared.isAvailable }

    /// Compact older/newer navigation across a document's summary history (shown only when more
    /// than one summary exists) — kept on the header's first row so it stays beside the identity
    /// label in the narrow rail.
    private var summaryHistoryNav: some View {
        HStack(spacing: 2) {
            Button {
                if vm.activeSummaryIndex < vm.summaries.count - 1 {
                    vm.activeSummaryIndex += 1
                }
            } label: {
                Image(systemName: "chevron.left").font(.caption2)
            }
            .buttonStyle(.plain)
            .disabled(vm.activeSummaryIndex >= vm.summaries.count - 1)
            .help(String(localized: "summary.history.older.help", defaultValue: "Show older summary"))
            .accessibilityLabel(String(localized: "summary.history.older.a11y", defaultValue: "Older summary"))

            // Localized, and given the accessibility label its two neighbouring buttons already
            // carry: unlabelled, VoiceOver read this as "one slash three".
            Text(String(format: String(localized: "summary.history.position %lld %lld",
                                       defaultValue: "%lld/%lld"),
                        Int64(vm.activeSummaryIndex + 1), Int64(vm.summaries.count)))
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .accessibilityLabel(String(
                    format: String(localized: "summary.history.position.a11y %lld %lld",
                                   defaultValue: "Summary %lld of %lld"),
                    Int64(vm.activeSummaryIndex + 1), Int64(vm.summaries.count)))

            Button {
                if vm.activeSummaryIndex > 0 { vm.activeSummaryIndex -= 1 }
            } label: {
                Image(systemName: "chevron.right").font(.caption2)
            }
            .buttonStyle(.plain)
            .disabled(vm.activeSummaryIndex <= 0)
            .help(String(localized: "summary.history.newer.help", defaultValue: "Show newer summary"))
            .accessibilityLabel(String(localized: "summary.history.newer.a11y", defaultValue: "Newer summary"))
        }
    }

    var body: some View {
        // Read ONCE per pass. `aiAvailable` is a live unobserved read of
        // `SystemLanguageModel.default.isAvailable`, and it was evaluated separately for the header
        // controls and for the body — so one pass could offer Regenerate above a sentence saying
        // the model is unavailable.
        let available = aiAvailable
        // Likewise once: `promptResolution` runs a SwiftData fetch and was read three times in one
        // pass — by the label, and by each of the two sentences below the controls.
        let resolution = promptResolution
        return VStack(alignment: .leading, spacing: 10) {

            // Header — two rows so the identity label and the Change-prompt / Regenerate controls
            // don't collide and clip in the ~270 pt Research rail (C1 follow-up; this view now lives
            // only in the rail, so it can optimize for that width unconditionally).
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 4) {
                    Label(String(localized: "summary.block.label", defaultValue: "AI summary"),
                          systemImage: "sparkles")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                        .kerning(0.7)

                    // The prompt that MADE this summary, by name. This read "· custom prompt" for
                    // every summary — the gate was `activeSummary != nil`, not the prompt — so it
                    // told the reader every standard-prompt summary was a custom one. A substitute
                    // is never named here: `provenanceName` is nil unless the summary's own prompt
                    // is still on the device, because naming the prompt that WOULD remake it would
                    // attribute the summary to a prompt that never wrote a word of it.
                    if vm.activeSummary != nil, let name = resolution.provenanceName {
                        Text(String(format: String(localized: "summary.block.prompt %@",
                                                   defaultValue: "· %@"), name))
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }

                    Spacer(minLength: 0)

                    if vm.summaries.count > 1 {
                        summaryHistoryNav
                    }
                }

                // Gated on the SERVICE as well as the model. Without it both controls were
                // pressable with `appState.summarizationService == nil`, and `regenerateSummary`
                // returned on its first line with no word to the reader.
                if available, appState.summarizationService != nil {
                    HStack(spacing: 12) {
                        Button(String(localized: "summary.block.changePrompt",
                                      defaultValue: "Change prompt")) { showPromptPicker = true }
                            .font(.caption2)
                            .buttonStyle(.plain)
                            .foregroundStyle(.secondary)
                            .popover(isPresented: $showPromptPicker) {
                                SummaryPromptPickerView(vm: vm)
                            }
                            // The picker GENERATES on tap, so it reaches the same empty-text guard
                            // Regenerate is gated against; without this it is the one control left
                            // that can be pressed and do nothing.
                            .disabled(vm.isSummarizing || vm.documentPlainText.isEmpty)

                        Button(String(localized: "summary.block.regenerate",
                                      defaultValue: "Regenerate")) {
                            Task { await regenerateSummary() }
                        }
                            .font(.caption2)
                            .buttonStyle(.plain)
                            .foregroundStyle(.secondary)
                            // Empty text was the third silent path: the view model's own guard
                            // returns BEFORE it clears `summarizationError`, so a previous
                            // failure's banner stayed on screen and read as this attempt's.
                            .disabled(vm.isSummarizing || vm.documentPlainText.isEmpty)

                        Spacer(minLength: 0)
                    }

                    // The fourth silent path, and the only one that cannot be disabled away: the
                    // prompt store can be EMPTY — Erase Everything deletes every prompt and the
                    // seeder runs only at launch — and a regeneration then did nothing at all.
                    if case .unavailable = resolution {
                        Text(String(localized: "summary.block.noPrompt",
                                    defaultValue: "No summarization prompt is available. Add one in Settings → Research → Summarization."))
                            .font(.caption2)
                            .foregroundStyle(FRUSTheme.warningText)
                    } else if case .standardFallback(let p) = resolution, vm.activeSummary != nil {
                        // The button will substitute. Saying so is the difference between a
                        // regeneration the reader chose and one that quietly changed voice.
                        Text(String(format: String(localized: "summary.block.regenerate.fallback %@",
                                                   defaultValue: "Regenerate will use “%@” — the prompt that made this summary is no longer on this device."),
                                    p.name))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            // Error from the most recent generation attempt — visible regardless
            // of whether a previous summary exists below it.
            if let said = vm.summarizationError {
                Label(said, systemImage: "exclamationmark.triangle")
                    .font(.callout)
                    .foregroundStyle(FRUSTheme.warningText)
                    .accessibilityLabel(String(
                        localized: "summary.error.a11y",
                        defaultValue: "Summarization failed: \(said)"
                    ))
            }

            // Body
            if let run = vm.summaryRun {
                SummaryRunRow(run: run)
            } else if let summary = vm.activeSummary {
                Text(summary.readerText)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .lineSpacing(4)
            } else if available {
                // Adopts the iOS key. The two twins shipped the same action in two spellings —
                // "this document" here, "this Document" there — so one of them had to move; taking
                // the iOS wording puts both under one key rather than minting a second.
                Button(String(localized: "panel.summary.generate",
                              defaultValue: "Summarize this Document")) {
                    Task { await regenerateSummary() }
                }
                    .font(.body)
                    .buttonStyle(.plain)
                    .foregroundStyle(.tertiary)
                    .disabled(vm.documentPlainText.isEmpty)
            } else {
                // No summary and no way to make one here — explain instead of offering a button
                // that fails silently, and why (L20, #1920, HCD-5): turning Apple Intelligence on, or
                // waiting for its model, would do, where only a device that cannot run it is stuck.
                Text(AppleIntelligenceAvailability.current.unavailableSentence(
                    notEligible: String(
                        localized: "summary.unavailable.explanation",
                        defaultValue: "Apple Intelligence is not available on this device, so new summaries cannot be generated. Summaries created on your other devices still appear here via iCloud."
                    ),
                    consequence: String(
                        localized: "summary.unavailable.explanation.otherDevices",
                        defaultValue: "Summaries created on your other devices still appear here via iCloud."
                    )))
                .font(.callout)
                .foregroundStyle(.tertiary)
            }
        }
        .padding(14)
        .background(Color.green.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(Color.green.opacity(0.15), lineWidth: 0.5)
        )
    }

    /// Which prompt a regeneration would run, and the two facts the header prints from it.
    ///
    /// A fetch, so `body` reads it into a `let` once per pass — the rail re-renders as it scrolls,
    /// and this was previously read three times per pass through three separate call sites.
    private var promptResolution: SummarizationPrompt.Resolution {
        SummarizationPrompt.resolve(preferredId: vm.activeSummary?.promptId, in: modelContext)
    }

    /// Regenerates the active summary with THE PROMPT THAT MADE IT.
    ///
    /// It used to fetch every prompt ordered by `createdAt` and take the first. Two things were
    /// wrong with that beyond the obvious. The fetch had no `isStandard` filter, so the winner was
    /// simply the oldest row of any kind — a user's own prompt could become the silent default —
    /// and `SortDescriptor` over an optional `Date` puts NULL FIRST, so a legacy or synced row with
    /// no date won outright. So a reader who summarised with a prompt of their own, then pressed
    /// Regenerate, got a summary in a different voice with nothing on screen saying so.
    ///
    /// The two comment lines this replaces were false as well: `SummarizationService.summarize`
    /// takes a non-optional prompt and has no standard-prompt fallback of its own.
    private func regenerateSummary() async {
        guard let service = appState.summarizationService else { return }
        guard let prompt = promptResolution.prompt else { return }
        await vm.generateSummary(
            prompt: prompt,
            provider: AppleIntelligenceProvider.shared,
            service: service,
            activeProjectId: appState.activeProjectId,
            context: modelContext
        )
    }
}

// FootnoteSectionView removed in Session 147.
// Footnotes are now rendered inline via the HTML Popover API in FRUSDocumentWebView.

// MARK: - StatusBarView

/// Persistent status bar at the bottom of the main macOS window.
///
/// Three zones:
/// - Left: indexed volume count (stable, low-noise)
/// - Centre: active background task with progress bar and ETA
/// - Right: CloudKit sync state
///
/// Progress is driven by `AppState.currentIndexingProgress` (now cross-platform)
/// and `AppState.downloadQueue`.
///
/// When a multi-volume batch is in progress (`AppState.indexingQueuePosition` is
/// non-nil) a `↑` chevron appears next to the centre zone label. Clicking the
/// centre zone opens `MacIndexingQueuePopover` with the full queue detail.
///
/// Version history:
///   1.0 — New UI scaffolding
///   1.1 — Session 118: centre zone tappable during multi-volume batches; opens
///          `MacIndexingQueuePopover` with position, progress, ETA, and pending list;
///          auto-closes when indexing completes
///   1.2 — Session 2026-07-04 (macOS UI audit B7): the WhileIndexing sheet is gone —
///          it auto-presented 0.6 s after indexing started, interrupting whatever the
///          user was doing. The "Learn" button (and the queue panel's) now opens the
///          existing frus.researchGuide window instead; nothing auto-presents. iOS
///          keeps its banner-driven education sheet (`IndexingQueueBannerView`).
///   1.3 — the iCloud chip is ONE label resolved by `ICloudStatusSummary`; a signed-out Mac
///          showed "Sync Error", "Zone Missing" and "Not Signed In" side by side
///   1.4 — #1531: **Sync Stopped**, a button like Sync Error, for an upload failure remembered
///          across launches
///   1.5 — L116 (#2106): an unavailable account reads **iCloud Account Issue**, the iOS banner's
///          title (`ICloudAccountCopy.title`), where it read "Not Signed In"
///   1.6 — 2026-12-23 (row L172, the owner's answer 857): after a queue of several volumes the line names the queue,
///          and a volume that finishes within the last one's six seconds keeps its line
///   1.7 — L170 (the owner's answer 860): the sync popover grows while the Sync Log is on it, so that the log and both of its
///          buttons show. It kept the explanation's height, which cut the log to one line
struct StatusBarView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.openWindow) private var openWindow
    @State private var showQueuePopover = false
    /// Whether the sync-failure popover is showing (M-11).
    @State private var showsSyncErrorDetail = false
    /// Whether the stopped-sync popover is showing (#1531).
    @State private var showsSyncStoppedDetail = false
    /// Whether the Sync Log is on whichever of those two popovers is open.
    @State private var popoverShowsSyncLog = false

    var body: some View {
        HStack(spacing: 16) {

            // Left: index count
            HStack(spacing: 5) {
                Circle()
                    .fill(indexedCount > 0 ? Color.green : Color.secondary)
                    .frame(width: 6, height: 6)
                Text("\(indexedCount) volume\(indexedCount == 1 ? "" : "s") indexed")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            // Centre: active task.
            // Tappable when a multi-volume batch is in progress — opens
            // MacIndexingQueuePanel with full queue detail.
            if let task = activeTask {
                activeTaskView(task)
            }

            // "Learn" button — always visible while any indexing is active,
            // giving persistent access to the research guide even when the
            // queue panel (which also has the button) isn't open. Opens the
            // frus.researchGuide window (UI audit B7) — a click-through, never
            // an auto-presented modal.
            if appState.indexingBatch != nil {
                Button {
                    openResearchGuide()
                } label: {
                    Label(String(localized: "statusbar.learn.label", defaultValue: "Learn"),
                          systemImage: "book.pages")
                        .font(.subheadline)
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color.accentColor)
                .help(String(localized: "statusbar.learn.help",
                             defaultValue: "Learn about FRUS and set up your research context"))
            }

            Spacer()

            // Right: iCloud sync state — one chip, the most fundamental problem first (container
            // init, then account, then zone, then the most recent import/export event).
            cloudKitStatusChip
        }
        .padding(.horizontal, 14)
        .frame(height: 24)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
        // Auto-clear the completion summary after 6 seconds, counted again when what it is about changes:
        // the next volume's, or the queue's once the queue has ended. A timer that is cancelled for
        // that clears nothing (row L172), or it would take the newcomer down.
        .task(id: appState.finishedIndexing?.volumeIds) {
            guard appState.finishedIndexing != nil else { return }
            try? await Task.sleep(for: .seconds(6))
            guard !Task.isCancelled else { return }
            appState.dismissFinishedIndexing()
        }
        // Close the queue popover when the whole QUEUE finishes. Keyed on the queue
        // rather than on `currentIndexingProgress`, which goes nil between every pair of
        // volumes and used to snap the popover shut mid-batch.
        .onChange(of: appState.indexingBatch == nil) { _, isIdle in
            if isIdle { showQueuePopover = false }
        }
        // No auto-presented education modal on macOS (UI audit B7): the sheet that
        // popped 0.6 s after indexing started interrupted first-run exploration.
        // The "Learn" button above is the click-through to the research guide window.
    }

    /// Opens (and foregrounds) the standalone Research Guide window — the same
    /// educational pages the removed WhileIndexing sheet showed (UI audit B7).
    private func openResearchGuide() {
        // #363 #7: value-based guide window; `openWindow(value:)` opens or re-fronts the single
        // guide on its own, so the explicit `bringMacWindowToFront` is no longer needed.
        openWindow(value: ResearchGuideWindowID())
    }

    // MARK: - Computed

    /// Volumes that are both downloaded and present in the FTS5 index.
    ///
    /// Uses `appState.indexedVolumeIds` (Set, seeded at boot) for O(1) lookups instead
    /// of per-volume SQLite queries. The previous implementation ran `isVolumeIndexed()`
    /// (prepare/step/finalize) for every downloaded volume on every body re-evaluation.
    /// Because StatusBarView observes `currentIndexingProgress` (updated ~10×/s), this
    /// caused hundreds of SQLite calls per second on the main thread, making the education
    /// sheet laggy when scrolling or advancing pages.
    private var indexedCount: Int {
        guard let dm = appState.downloadManager else { return 0 }
        return appState.indexedVolumeIds.filter { dm.isVolumeDownloaded($0) }.count
    }

    private struct ActiveTask {
        let label: String
        let systemImage: String
        let progress: Double?
        let eta: String?
        var isSuccess: Bool = false
    }

    private var activeTask: ActiveTask? {
        // Post-index summary — but only once the whole QUEUE is done. It is set once per
        // volume, and while a queue is running it would otherwise displace the progress
        // row after every volume, so the status bar flickered between "Indexing…" and
        // "Indexed …" all the way through a subseries.
        // A queue of several volumes is named as the queue (row L172), and not by the volume that
        // happened to finish last.
        if appState.indexingBatch == nil, let finished = appState.finishedIndexing {
            return ActiveTask(
                // Grouped, localized and singular at one through the shared phrase (#1478).
                label: StatusBarCopy.indexedSummary(of: finished),
                systemImage: "checkmark.circle.fill",
                progress: nil,
                eta: nil,
                isSuccess: true
            )
        }

        // The queue's own last update, which — unlike `currentIndexingProgress` —
        // survives the gap between two volumes.
        if let update = appState.indexingBatch?.latest {
            // Special case: during the post-batch FTS5 optimise phase the update
            // carries an empty volumeId and stage == .optimizing. Render a clear
            // "Finalizing index…" label so the status bar doesn't show
            // "Indexing … (5/5)" with a blank volume name and a frozen-looking bar.
            if update.stage == .optimizing {
                return ActiveTask(
                    label: String(
                        localized: "indexing.queue.statusbar.finalizing",
                        defaultValue: "Finalizing index…"
                    ),
                    systemImage: "wand.and.stars",
                    progress: nil,  // indeterminate; optimise() has no sub-progress
                    eta: nil
                )
            }
            let progress: Double? = update.totalDocuments > 0
                ? Double(update.completedDocuments) / Double(update.totalDocuments)
                : nil
            let eta: String? = {
                guard update.docsPerSecond > 0,
                      update.totalDocuments > update.completedDocuments else { return nil }
                let remaining = update.totalDocuments - update.completedDocuments
                let seconds = Double(remaining) / update.docsPerSecond
                var base = "~\(Int(seconds.rounded()))s"
                if let meta = appState.lastDiscoveredMetadata,
                   meta.volumeId == update.volumeId {
                    let summary = statusBarMetaSummary(meta)
                    if !summary.isEmpty { base += " · " + summary }
                }
                return base
            }()
            let label: String = {
                if let qp = appState.indexingQueuePosition {
                    return "Indexing \(update.volumeId)… (\(qp.current)/\(qp.total))"
                }
                return "Indexing \(update.volumeId)…"
            }()
            return ActiveTask(
                label: label,
                systemImage: appState.indexingQueuePosition != nil
                    ? "square.and.arrow.down.on.square"
                    : "square.and.arrow.down",
                progress: progress,
                eta: eta
            )
        }

        if case .running(let tally, let docId, let step) =
            appState.backgroundSummarizationProgress.state {
            let progress: Double? = tally.attemptable > 0
                ? Double(tally.finished) / Double(tally.attemptable)
                : nil
            let label: String = {
                // Before the total is known the run is parsing volumes, not summarizing — saying
                // "Summarizing…" during a phase that can take a minute is part of why a run reads
                // as stalled.
                if tally.attemptable == 0 {
                    return String(localized: "activetask.summarizing.preparing",
                                  defaultValue: "Preparing to summarize…")
                }
                let base = String(format: String(localized: "activetask.summarizing %@ %@",
                                                 defaultValue: "Summarizing %1$@/%2$@"),
                                  tally.finished.formatted(), tally.attemptable.formatted())
                guard let id = docId else { return base }
                if let detail = SummarizationStepLabel.detail(for: step) {
                    return "\(base) — \(id), \(detail)"
                }
                return "\(base) — \(id)"
            }()
            return ActiveTask(
                label: label,
                systemImage: "sparkles",
                progress: progress,
                eta: nil
            )
        }

        if !appState.downloadQueue.isEmpty {
            return ActiveTask(
                label: "\(appState.downloadQueue.count) download\(appState.downloadQueue.count == 1 ? "" : "s") queued",
                systemImage: "arrow.down.circle",
                progress: nil,
                eta: nil
            )
        }

        return nil
    }

    private func statusBarMetaSummary(_ meta: VolumeMetadataDiscovered) -> String {
        StatusBarCopy.metaSummary(persons: meta.uniquePersonCount, links: meta.crossReferenceCount,
                                  dated: meta.datedDocumentCount, total: meta.totalDocuments)
    }

    // MARK: - CloudKit Status Chip

    /// Renders ONE compact sync-state label for the right side of the status bar.
    ///
    /// Shows "Local Only" when CloudKit init failed, "iCloud Account Issue" for an unavailable account,
    /// "iCloud Copy Missing" when the private zone is gone, "Sync Stopped" (a button opening its detail)
    /// when an upload failed in an earlier launch and none has succeeded since (#1531), the
    /// failure (also a button) when the most recent event failed or an upload has not recovered
    /// since one failed earlier in this launch, a spinning indicator while a sync event is in flight,
    /// and the plain "iCloud Sync" label when no events have fired yet (all is well and quiet).
    ///
    /// Which one is `ICloudStatusSummary`'s decision, not this view's. The chip used to add a
    /// "Zone Missing" and a "Not Signed In" label of its own after the event state, so a
    /// signed-out Mac showed "Sync Error", "Zone Missing" and "Not Signed In" side by side — the
    /// same three-way contradiction the iOS Settings root had, for the same reason.
    @ViewBuilder
    private var cloudKitStatusChip: some View {
        switch appState.iCloudStatusSummary {
        case .localOnly(let diagnostic):
            // Container fell back to local SQLite — CloudKit init failed at launch.
            // Append the actual diagnostic (CloudKit error domain + code name +
            // description) to the tooltip when AppState has one, so the failure's
            // error code is visible directly in the app — not just in Console.app.
            // See AppState.cloudKitInitError / FRUSExplorerApp.cloudKitDiagnostic(_:).
            let guidance = String(
                localized: "statusBar.sync.disabled.help",
                defaultValue: "The app couldn’t open the research that syncs with iCloud, so it’s keeping a separate set on this device. Your earlier notes and collections don’t show here, and what you add now won’t sync. Update the app if you can, then quit it and open it again. If that doesn’t help, use Export as JSON to save what you’ve added, then choose Fix iCloud Sync, both in Data & Recovery. That clears both sets from this device and downloads what iCloud has, so any earlier work that never reached iCloud is lost."
            )
            // Computed via an immediately-invoked closure (not an `if`/`else` directly
            // in this @ViewBuilder body) — a plain `if let … else …` whose branches
            // only assign to `help` makes the result-builder transform try to coerce
            // each branch's `()` result to `View`, producing "Type '()' cannot conform
            // to 'View'". Wrapping the assignment in a closure keeps it a normal
            // expression the builder evaluates once, outside the View-producing chain.
            let help: String = {
                guard let diagnostic else { return guidance }
                return "\(guidance)\n\n\(String(localized: "statusBar.sync.disabled.diagnostic.label", defaultValue: "Diagnostic")): \(diagnostic)"
            }()
            Label(
                String(localized: "statusBar.sync.disabled", defaultValue: "Local Only"),
                systemImage: "icloud.slash"
            )
            .font(.subheadline)
            .foregroundStyle(FRUSTheme.warningText)
            .help(help)

        case .accountUnavailable(let status):
            // Account warning — the health check found a non-available status. It outranks the
            // zone and the event state because both are its consequences on a Mac without iCloud.
            // The iOS banner's title (L116): this label read "Not Signed In" for every such status,
            // and CloudKit gives `.noAccount` to a Mac with iCloud turned off for the app too.
            Label(
                ICloudAccountCopy.title,
                systemImage: "person.crop.circle.badge.exclamationmark"
            )
            .font(.subheadline)
            .foregroundStyle(FRUSTheme.warningText)
            .help(AppState.accountStatusDescription(status))

        case .zoneMissing:
            // Zone deletion is a silent failure the event system never reports, which is why it
            // outranks the event state rather than sitting beside it.
            Label(
                String(localized: "statusBar.sync.zoneMissing", defaultValue: "iCloud Copy Missing"),
                systemImage: "exclamationmark.icloud.fill"
            )
            .font(.subheadline)
            .foregroundStyle(.red)
            // The words of the iPhone's and iPad's Settings row (`settings.icloud.zoneMissing.detail`), which
            // say to save the copy here first and not to use Fix iCloud Sync (L174, answer 791).
            .help(String(localized: "statusBar.sync.zoneMissing.help",
                         defaultValue: "The app can’t find your research in iCloud, so nothing syncs. This device may hold the only copy, so first save it with Export as JSON, in Data & Recovery. Then quit the app and open it again. Don’t use Fix iCloud Sync, which would clear this device’s copy."))

        case .idle:
            // Waiting for the first event; assume OK until proven otherwise.
            Label(
                String(localized: "statusBar.sync.enabled", defaultValue: "iCloud Sync"),
                systemImage: "checkmark.icloud"
            )
            .font(.subheadline)
            .foregroundStyle(.tertiary)
            .help(String(localized: "statusBar.sync.enabled.help",
                         defaultValue: "User data syncs via iCloud across your devices"))

        case .syncing:
            HStack(spacing: 4) {
                ProgressView().scaleEffect(0.55, anchor: .center).frame(width: 11, height: 11)
                Text(String(localized: "statusBar.sync.syncing", defaultValue: "Syncing…"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .help(String(localized: "statusBar.sync.syncing.help",
                         defaultValue: "iCloud is syncing your notes, collections, and tags"))

        case .succeeded:
            Label(
                String(localized: "statusBar.sync.synced", defaultValue: "Synced"),
                systemImage: "checkmark.icloud"
            )
            .font(.subheadline)
            .foregroundStyle(.tertiary)
            .help(String(localized: "statusBar.sync.synced.help",
                         defaultValue: "iCloud sync completed successfully"))

        case .stopped(let run):
            // #1531: an upload failed in an earlier launch and none has succeeded since. A button
            // for the same reason Sync Error is one (M-11), red like a missing copy: nothing this Mac
            // writes is reaching iCloud. The popover says since when and why, in selectable text.
            let detail = SyncStoppedCopy.fullDetail(run)
            Button {
                showsSyncStoppedDetail = true
            } label: {
                Label(
                    String(localized: "statusBar.sync.stopped", defaultValue: "Sync Stopped"),
                    systemImage: "exclamationmark.icloud.fill"
                )
                .font(.subheadline)
                .foregroundStyle(.red)
            }
            .buttonStyle(.plain)
            .help(SyncStoppedCopy.detail(run))
            .popover(isPresented: $showsSyncStoppedDetail, arrowEdge: .bottom) {
                syncDetailPopover(
                    title: String(localized: "statusBar.sync.stopped.title",
                                  defaultValue: "iCloud Sync Stopped"),
                    systemImage: "exclamationmark.icloud.fill",
                    text: detail)
            }

        case .failed(let message):
            // A BUTTON, not a passive label (UI review M-11): the failure state's only detail
            // was a hover tooltip, on the one place a sync failure is announced — while the app
            // ships a whole diagnostics surface the label never connected to. The popover shows
            // the message in selectable text and links the pipeline that explains it.
            Button {
                showsSyncErrorDetail = true
            } label: {
                Label(
                    String(localized: "statusBar.sync.error", defaultValue: "Sync Error"),
                    systemImage: "exclamationmark.icloud"
                )
                .font(.subheadline)
                .foregroundStyle(FRUSTheme.warningText)
            }
            .buttonStyle(.plain)
            .help(SyncFailedCopy.detail)
            .popover(isPresented: $showsSyncErrorDetail, arrowEdge: .bottom) {
                syncDetailPopover(
                    title: String(localized: "statusBar.sync.error.title",
                                  defaultValue: "iCloud Sync Failed"),
                    systemImage: "exclamationmark.icloud",
                    text: SyncFailedCopy.fullDetail(message))
            }
        }
    }

    /// The popover behind the Sync Error and Sync Stopped chips: a title, the explanation in
    /// selectable text, and the way into the Sync Log. One function, so the two popovers cannot
    /// drift apart and the diagnostics link's text is declared once.
    private func syncDetailPopover(title: String, systemImage: String, text: String) -> some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 10) {
                Label(title, systemImage: systemImage)
                    .font(.headline)
                Text(verbatim: text)
                    .font(.callout)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                NavigationLink {
                    SyncDiagnosticsView(logHeight: 250)
                        .environment(appState)
                        .onAppear { popoverShowsSyncLog = true }
                        .onDisappear { popoverShowsSyncLog = false }
                } label: {
                    Label(String(localized: "statusBar.sync.error.diagnostics",
                                 defaultValue: "Open Sync Log"),
                          systemImage: "stethoscope")
                }
            }
            .padding()
        }
        // The Sync Log scrolls, so it has no height of its own to give the popover, and would show its first paragraph alone in
        // the explanation's. The height goes on the stack, which the popover measures, and not on the page pushed on to it.
        .frame(minWidth: 280, maxWidth: 360, minHeight: popoverShowsSyncLog ? InfoPopoverScrolling<EmptyView>.macMaximumHeight : 160)
        .presentationCompactAdaptation(.popover)
    }

    @ViewBuilder
    private func activeTaskView(_ task: ActiveTask) -> some View {
        if appState.indexingQueuePosition != nil,
           let update = appState.indexingBatch?.latest {
            Button {
                showQueuePopover.toggle()
            } label: {
                taskLabel(task, showDisclosure: true)
            }
            .buttonStyle(.plain)
            .help(String(
                localized: "statusbar.indexingQueue.help",
                defaultValue: "Show indexing-queue progress and ETA"
            ))
            .popover(isPresented: $showQueuePopover, arrowEdge: .top) {
                MacIndexingQueuePanel(
                    update: update,
                    queuePosition: appState.indexingQueuePosition!,
                    volumeTitles: appState.indexingQueueVolumeTitles,
                    averageDocsPerSecond: appState.indexingQueueAverageDocsPerSecond,
                    averageDocumentCount: appState.indexingQueueAverageDocumentCount,
                    onLearnTapped: {
                        // B7: a window, not a sheet — no presentation conflict with
                        // the closing popover, so no async-after dance is needed.
                        showQueuePopover = false
                        openResearchGuide()
                    }
                )
            }
        } else {
            taskLabel(task, showDisclosure: false)
        }
    }

    @ViewBuilder
    private func taskLabel(_ task: ActiveTask, showDisclosure: Bool) -> some View {
        HStack(spacing: 6) {
            Image(systemName: task.systemImage)
                .font(.subheadline)
                .foregroundStyle(task.isSuccess ? Color.green : .secondary)
            Text(task.label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if let progress = task.progress {
                ProgressView(value: progress)
                    .progressViewStyle(.linear)
                    .frame(width: 60)
                    .tint(.green)
                if let eta = task.eta {
                    Text(eta)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
            if showDisclosure {
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
    }
}

// MARK: - MacIndexingQueuePanel

/// Popover panel showing multi-volume batch indexing progress on macOS.
///
/// Triggered by clicking the active-task zone in `StatusBarView` when
/// `AppState.indexingQueuePosition` is non-nil. Mirrors the information density
/// of `IndexingQueueBannerView` (the iOS equivalent) in a macOS-native popover.
///
/// ## Layout
/// ```
/// [icon] Indexing Queue          Volume 3 of 12
/// ─────────────────────────────────────────────
/// frus1969-76v03
/// ████████████░░░░░░░░  142 / 380 docs    ~4m
/// ─────────────────────────────────────────────
/// [clock] 9 volumes remaining         [chevron]
///   [clock] Volume 4 title…
///   [clock] Volume 5 title…
/// ```
///
/// Version history:
///   1.0 — initial implementation
///   1.1 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
///   1.2 — 2026-12-21 (row L169, the owner's answer 728): the last step says what it is for, without the database's own
///         words, and takes no count
private struct MacIndexingQueuePanel: View {

    /// Current volume's indexing progress.
    let update: IndexingProgressUpdate
    /// Position in the multi-volume batch (1-based current and fixed total).
    let queuePosition: (current: Int, total: Int)
    /// Titles of volumes still waiting in the queue (not including current).
    let volumeTitles: [String]
    /// Rolling average docs/s from completed volumes in this batch.
    var averageDocsPerSecond: Double = 0
    /// Rolling average document count from completed volumes; falls back to 600.
    var averageDocumentCount: Int = 600
    /// Called when the user taps "Learn about FRUS while you wait" — the presenting
    /// status bar closes this popover and opens the frus.researchGuide window
    /// (UI audit B7; formerly the auto-presenting WhileIndexing sheet).
    var onLearnTapped: (() -> Void)? = nil

    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {

            // Header row
            HStack(spacing: 6) {
                Image(systemName: "square.and.arrow.down.on.square")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Text(String(
                    localized: "indexing.queue.mac.header",
                    defaultValue: "Indexing Queue"
                ))
                .font(.callout.weight(.semibold))
                Spacer()
                Text(String(
                    localized: "indexing.queue.mac.position",
                    defaultValue: "Volume \(queuePosition.current) of \(queuePosition.total)"
                ))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .monospacedDigit()
            }

            Divider()

            // Current volume progress (or batch-wide "Finalizing" state during
            // the post-storage FTS5 optimise phase, when stage == .optimizing).
            VStack(alignment: .leading, spacing: 5) {
                if update.stage == .optimizing {
                    Label {
                        Text(String(
                            localized: "indexing.queue.mac.finalizing",
                            defaultValue: "Finalizing index…"
                        ))
                        .font(.subheadline.weight(.medium))
                    } icon: {
                        ProgressView()
                            .progressViewStyle(.circular)
                            .controlSize(.mini)
                    }
                    // No count: the step merges the whole index, whatever this run indexed.
                    Text(String(
                        localized: "indexing.queue.mac.finalizing.detail",
                        defaultValue: "This last step makes searches faster. With a large library, it can take a minute."
                    ))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text(update.volumeId)
                        .font(.subheadline.weight(.medium))
                        .lineLimit(1)
                        .truncationMode(.middle)

                    if update.totalDocuments > 0 {
                        ProgressView(
                            value: Double(update.completedDocuments),
                            total: Double(update.totalDocuments)
                        )
                        .progressViewStyle(.linear)
                        .tint(.accentColor)

                        HStack {
                            Text(CountCopy.phrase(update.totalDocuments,
                                                  one: String(localized: "indexing.queue.mac.docs.one",
                                                              defaultValue: "%2$@ / %1$@ doc"),
                                                  many: String(localized: "indexing.queue.mac.docs.many",
                                                               defaultValue: "%2$@ / %1$@ docs"),
                                                  then: [update.completedDocuments.formatted()]))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                            Spacer()
                            if let eta = totalETAString {
                                Text(eta)
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                                    .monospacedDigit()
                            }
                        }
                    } else {
                        ProgressView()
                            .progressViewStyle(.linear)
                            .controlSize(.small)
                    }
                }
            }

            // Pending volumes
            if !volumeTitles.isEmpty {
                Divider()

                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { isExpanded.toggle() }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "clock")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                        Text(String(
                            localized: "indexing.queue.mac.remaining",
                            defaultValue: "\(volumeTitles.count) volume\(volumeTitles.count == 1 ? "" : "s") remaining"
                        ))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        Spacer()
                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(
                    localized: "indexing.queue.mac.expand.a11y",
                    defaultValue: isExpanded ? "Collapse queue list" : "Expand queue list"
                ))
                .help(isExpanded
                      ? String(localized: "indexing.queue.mac.expand.collapse.help",
                               defaultValue: "Collapse the pending-volumes list")
                      : String(localized: "indexing.queue.mac.expand.expand.help",
                               defaultValue: "Expand to see the next volumes waiting to be indexed"))

                if isExpanded {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(volumeTitles.prefix(6), id: \.self) { title in
                            HStack(spacing: 5) {
                                Image(systemName: "clock")
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                                Text(title)
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                                    .lineLimit(1)
                            }
                        }
                    }
                    .padding(.leading, 2)
                    .transition(.move(edge: .top).combined(with: .opacity))
                }
            }

            // "Learn while you wait" — opens the educational flow from StatusBarView.
            if let onLearn = onLearnTapped {
                Divider()
                Button {
                    onLearn()
                } label: {
                    Label(
                        String(localized: "indexing.learnWhileWaiting",
                               defaultValue: "Learn about FRUS while you wait →"),
                        systemImage: "book.pages"
                    )
                    .font(.subheadline)
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color.accentColor)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(width: 300)
    }

    // MARK: - ETA

    /// Combined ETA: remaining docs in current volume + remaining queued volumes.
    private var totalETAString: String? {
        var totalSeconds = 0.0

        if update.docsPerSecond > 0, update.totalDocuments > update.completedDocuments {
            let remaining = update.totalDocuments - update.completedDocuments
            totalSeconds += Double(remaining) / update.docsPerSecond
        }

        let remainingVolumes = queuePosition.total - queuePosition.current
        if remainingVolumes > 0 {
            let dps = averageDocsPerSecond > 0 ? averageDocsPerSecond : update.docsPerSecond
            if dps > 0 {
                let estimatedDocs = averageDocumentCount > 0 ? averageDocumentCount : 600
                totalSeconds += Double(remainingVolumes) * Double(estimatedDocs) / dps
            }
        }

        guard totalSeconds > 0 else { return nil }

        if totalSeconds < 60 {
            return "~\(Int(totalSeconds.rounded()))s"
        } else {
            let minutes = Int((totalSeconds / 60).rounded())
            return "~\(minutes)m"
        }
    }
}

// MARK: - CitationPopoverView

/// Pure builders for a document's citation/export artifacts, shared by the citation
/// popover (which owns its style + resolved-metadata state) and the document Share
/// popover (which owns its own). Keeping these stateless avoids the two views drifting.
///
/// Version history:
///   1.0 — Document Share/Export control split out from the citation popover
///   1.1 — FRUS Explorer Light: `extractPublicationYear(volumeURL:)` reads the header with the kit's
///          `TEIPublicationYear`, the scan this type and iOS's `DocumentViewModel` each kept a copy of
@MainActor
enum DocumentExportSupport {

    /// Canonical history.state.gov URL for a document.
    static func canonicalURL(entry: DocumentBrowserEntry) -> String {
        // One spelling, shared with the iOS share menu — see FRUSCanonicalURL for why.
        FRUSCanonicalURL.string(volumeId: entry.volumeId, documentId: entry.documentId)
    }

    /// Citation metadata carrying the effective (entry-or-index) document number, through
    /// `CitableDocumentNumber.resolve` (#1491) — every Mac citation, share, BibTeX, RIS and Zotero
    /// artifact is built here, so a document printed without a number is cited with none, as the
    /// exports cite it, rather than with the editors' bracketed description as its number.
    static func docMeta(entry: DocumentBrowserEntry, documentNumber: String?) -> FRUSDocumentMetadata {
        FRUSDocumentMetadata(citing: entry, printedNumber: documentNumber ?? entry.documentNumber)
    }

    /// Best available publication year: live-parsed first, then a plausible 4-digit
    /// year from the manifest's `publicationDate`, then "n.d.".
    static func effectiveYear(parsed: String?, volume: VolumeManifestEntry) -> String {
        if let live = parsed, !live.isEmpty { return live }
        guard let pd = volume.publicationDate else { return "n.d." }
        let segments = pd.components(separatedBy: .init(charactersIn: "0123456789").inverted)
        if let yr = segments.first(where: { $0.count == 4 }), let y = Int(yr), y > 1750 { return yr }
        return "n.d."
    }

    /// Reads the volume XML header and extracts the publication year, off the main actor, with the
    /// kit's `TEIPublicationYear.read(from:)`.
    static func extractPublicationYear(volumeURL url: URL) async -> String? {
        await Task.detached(priority: .utility) { TEIPublicationYear.read(from: url) }.value
    }

    /// BibTeX record for the document.
    static func bibtex(entry: DocumentBrowserEntry, volume: VolumeManifestEntry,
                       documentNumber: String?, year: String) -> String {
        BibtexExporter().export(
            volumeId: entry.volumeId,
            document: docMeta(entry: entry, documentNumber: documentNumber),
            volume: FRUSVolumeMetadata(volume),
            year: year,
            url: canonicalURL(entry: entry)
        )
    }

    /// RIS record for the document (citation only, no annotations).
    static func ris(entry: DocumentBrowserEntry, volume: VolumeManifestEntry,
                    documentNumber: String?, year: String) -> String {
        RISExporter().export(
            document: docMeta(entry: entry, documentNumber: documentNumber),
            volume: FRUSVolumeMetadata(volume),
            year: year,
            url: canonicalURL(entry: entry)
        )
    }

    /// Zotero item carrying the document's FRUS Explorer tags and research notes.
    static func zoteroItem(entry: DocumentBrowserEntry, volume: VolumeManifestEntry,
                           documentNumber: String?, year: String,
                           context: ModelContext) -> ZoteroJSONExporter.Item {
        let resolved = ZoteroJSONExporter.fetchTagsAndNotes(
            documentId: entry.documentId, volumeId: entry.volumeId, context: context)
        return ZoteroJSONExporter.makeItem(
            document: docMeta(entry: entry, documentNumber: documentNumber),
            volume: FRUSVolumeMetadata(volume),
            year: year,
            url: canonicalURL(entry: entry),
            isEditorialNote: entry.isEditorialNote,
            tags: resolved.tags,
            notes: resolved.notes
        )
    }

    /// Formatted citation (with Markdown italics) for a style and live year.
    static func formatted(entry: DocumentBrowserEntry, volume: VolumeManifestEntry,
                          documentNumber: String?, parsedYear: String?,
                          style: CitationStyle) -> String {
        var volMeta = FRUSVolumeMetadata(volume)
        if let parsedYear { volMeta = volMeta.overridingPublicationYear(parsedYear) }
        return style.makeFormatter().format(
            document: docMeta(entry: entry, documentNumber: documentNumber), volume: volMeta)
    }

    /// Plain-text citation with Markdown italic markers removed (`CitationPlainText.plain`, the
    /// same text the iOS copy makes, #1505).
    static func plainText(_ formatted: String) -> String {
        CitationPlainText.plain(formatted)
    }
}

/// Popover displaying a formatted FRUS citation for the current document.
///
/// Three styles: history.state.gov (default), Chicago, Turabian.
/// Volume editors are sourced from `VolumeManifestEntry.editors`.
/// The general editor is intentionally excluded per history.state.gov guidance.
///
/// Version history:
///   1.0 — New UI scaffolding
///   1.1 — Session 86: Export menu (Copy BibTeX, Copy RIS, Save as .bib)
///   1.2 — Session 2026-06-07: Export menu gained "Share Citation…" — a
///         `ShareLink` presenting the system share sheet with a message
///         combining the formatted citation and its canonical
///         history.state.gov URL (`shareableCitationMessage`), mirroring
///         the new "Share Citation" toolbar item on iOS.
///   1.3 — Session 155: Export menu gained "Send to Zotero (BibTeX)…" and
///         "Send to Zotero (JSON)…" — saves a file via `NSSavePanel`, then
///         opens it in Zotero (if installed) or reveals it in Finder.
///   1.4 — #1491: the citation and every export cite the number through
///         `CitableDocumentNumber.resolve` (`DocumentExportSupport.docMeta`), and the
///         "Document no." row shows that number (`citedDocumentNumber`); the unused `docMeta`
///         property is gone. The identity line above them names the same number, or
///         "Unnumbered (d710a-1)" (`CitableDocumentNumber.captionLabel`, review round 1)
///   1.5 — L165 (the owner's answer 732): the identity line of a section of the volume, which has no number, is the
///         volume's id alone (`identityLine`), where it said "Doc persons" over the heading *List of Names*
///   1.6 — 2026-12-22 (row L173, the owner's answer 776): a BibTeX file that can't be saved says why, as the Zotero file
///         did, and both under one title (`ExportDestinationWriter.saveOrSayWhy`)
struct CitationPopoverView: View {
    let entry: DocumentBrowserEntry

    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    /// Initial selection mirrors the user's persisted preference
    /// (Settings → Display → Citations); the segmented control below lets the
    /// user switch styles per-presentation for comparison without changing
    /// that preference.
    @State private var selectedStyle: CitationStyle = CitationStyle.current
    /// Publication year extracted live from the volume's TEI `<publicationStmt><date>`.
    /// Preferred over the manifest value, which may contain a coverage range rather
    /// than the actual print year.
    @State private var parsedPublicationYear: String? = nil
    /// Authoritative document number resolved from the index (`document_cache.document_number`),
    /// used when `entry.documentNumber` is `nil` (e.g. the document was opened via a
    /// cross-reference, which builds the entry without the number). Resolved in `.task`.
    @State private var resolvedDocumentNumber: String? = nil

    private var volumeEntry: VolumeManifestEntry? {
        appState.manifestStore.entry(forVolumeId: entry.volumeId)
    }

    /// The document's stored number — the entry's, or the index-resolved value as a fallback.
    private var effectiveDocumentNumber: String? {
        entry.documentNumber ?? resolvedDocumentNumber
    }

    /// The number the citation prints (`CitableDocumentNumber.resolve`, #1491), shown in the
    /// popover's "Document no." row so the row and the citation above it agree: none for a document
    /// printed without a number, whose stored `@n` is the editors' bracketed description.
    private var citedDocumentNumber: String? {
        CitableDocumentNumber.resolve(printed: effectiveDocumentNumber, documentId: entry.documentId)
    }

    /// The line over the heading: the number the citation below prints, or "Unnumbered (d710a-1)" for a document printed
    /// without one, never its bracketed description (#1491), and the volume's id. For a section of the volume, which
    /// has no number, the volume's id alone: its heading is the next line (L165).
    private var identityLine: String {
        guard let number = MacDocumentTitle.numberCaption(stored: effectiveDocumentNumber, documentId: entry.documentId) else {
            return entry.volumeId
        }
        return String(format: String(localized: "citation.popover.identity %@ %@",
                                     defaultValue: "%1$@ · %2$@"),
                      number, entry.volumeId)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {

            // Header
            HStack {
                Label("Citation", systemImage: "quote.closing")
                    .font(.callout.weight(.medium))
                Spacer()
            }

            // Document identity: its number and its volume over its heading.
            VStack(alignment: .leading, spacing: 2) {
                Text(identityLine)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(entry.header)
                    .font(.callout.weight(.medium))
                    .lineLimit(2)
            }

            // Style picker
            Picker("Style", selection: $selectedStyle) {
                ForEach(CitationStyle.allCases) { style in
                    Text(style.shortDisplayName).tag(style)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .help(String(
                localized: "citation.popover.stylePicker.help",
                defaultValue: "Choose citation style (history.state.gov, Chicago, Turabian) for this view — change the default in Settings → Display"
            ))

            // Citation text — rendered as Markdown so _series title_ displays as italic.
            Group {
                if let attrStr = try? AttributedString(
                    markdown: formattedCitation,
                    options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)
                ) {
                    Text(attrStr)
                } else {
                    Text(formattedCitation)
                }
            }
            .font(.custom("Georgia", size: 12))
            .lineSpacing(4)
            .textSelection(.enabled)
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.secondary.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .strokeBorder(Color.secondary.opacity(0.15), lineWidth: 0.5)
            )

            // Metadata
            if let vol = volumeEntry {
                VStack(alignment: .leading, spacing: 3) {
                    if !vol.editors.isEmpty {
                        metaRow("Volume editors", vol.editors.joined(separator: ", "))
                    }
                    let yr = effectiveYear(for: vol)
                    metaRow("Published", "\(effectivePublisher(year: yr)), \(yr)")
                    if let docNum = citedDocumentNumber {
                        metaRow("Document no.", docNum)
                    }
                }
                .font(.subheadline)
            }

            // Canonical URL
            if let url = canonicalURL {
                HStack(spacing: 4) {
                    Image(systemName: "link").font(.caption2).foregroundStyle(.secondary)
                    Text(url)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .textSelection(.enabled)
                }
            }

            // Actions
            HStack(spacing: 6) {
                Button {
                    // Copy plain text — markdown italic markers (_..._ / *...*) are
                    // stripped so the clipboard receives clean text without raw syntax.
                    copyToClipboard(plainTextCitation)
                } label: {
                    Label("Copy citation", systemImage: "doc.on.doc").font(.subheadline)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                // #777: with no volume entry there is no citation — `plainTextCitation` is the
                // "Citation unavailable" apology, and this button was copying that sentence to the
                // clipboard. Its sibling `Copy as…` has always been disabled in the same state.
                .disabled(volumeEntry == nil)
                .help(String(
                    localized: "citation.popover.copyCitation.help",
                    defaultValue: "Copy the formatted citation to the clipboard"
                ))

                if let url = canonicalURL {
                    Button {
                        copyToClipboard(url)
                    } label: {
                        Label("Copy URL", systemImage: "link").font(.subheadline)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .help(String(
                        localized: "citation.popover.copyURL.help",
                        defaultValue: "Copy the canonical history.state.gov URL for this document"
                    ))
                }

                Spacer()

                Menu {
                    Button {
                        if let vol = volumeEntry { copyToClipboard(bibtexString(vol: vol)) }
                    } label: {
                        Label("Copy BibTeX", systemImage: "doc.plaintext")
                    }
                    Button {
                        if let vol = volumeEntry { copyToClipboard(risString(vol: vol)) }
                    } label: {
                        Label("Copy RIS", systemImage: "doc.plaintext")
                    }
                    Divider()
                    Button {
                        if let vol = volumeEntry { saveBibFile(bibtexString(vol: vol)) }
                    } label: {
                        Label("Save as .bib\u{2026}", systemImage: "square.and.arrow.down")
                    }
                } label: {
                    Label("Copy as\u{2026}", systemImage: "doc.on.doc").font(.subheadline)
                }
                .menuStyle(.button)
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(volumeEntry == nil)
                .help(String(
                    localized: "citation.popover.copyAs.help",
                    defaultValue: "Copy this citation as BibTeX or RIS, or save a .bib file. Sharing and Zotero are on the document’s Share button."
                ))
            }

        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(width: 440)
        // Load the publication year from the volume's own TEI header when available.
        // The bundled manifest may have a coverage range in publicationDate rather than
        // the actual print year; the live XML is authoritative.
        .task(id: entry.id) {
            await loadPublicationYear()
            // Backfill the document number from the index when the entry lacks it.
            if entry.documentNumber == nil, let pipeline = appState.indexingPipeline {
                resolvedDocumentNumber = (try? await pipeline.documentNumber(
                    volumeId: entry.volumeId, documentId: entry.documentId)) ?? nil
            }
        }
    }

    // MARK: - Formatted Citation

    /// Builds the formatted citation string for `selectedStyle` via the shared
    /// `CitationFormatter` conformers in `FRUSCoreKit/Citation/CitationFormatter.swift`
    /// (relocated here from inline string-building in Session 153).
    ///
    /// The returned string contains Markdown italic markers (`_..._` or `*...*`).
    /// Use `plainTextCitation` when the destination is the clipboard or a share sheet.
    private var formattedCitation: String {
        guard let vol = volumeEntry else {
            return "Citation unavailable — volume metadata not loaded."
        }
        return DocumentExportSupport.formatted(
            entry: entry, volume: vol, documentNumber: effectiveDocumentNumber,
            parsedYear: parsedPublicationYear, style: selectedStyle)
    }

    /// Plain-text version of `formattedCitation` with Markdown italic markers stripped.
    private var plainTextCitation: String {
        DocumentExportSupport.plainText(formattedCitation)
    }

    // MARK: - Publication Year

    /// Best available publication year for `vol` (live-parsed, else manifest, else n.d.).
    private func effectiveYear(for vol: VolumeManifestEntry) -> String {
        DocumentExportSupport.effectiveYear(parsed: parsedPublicationYear, volume: vol)
    }

    private func effectivePublisher(year: String) -> String {
        let y = Int(year) ?? 0
        return y >= 2014
            ? "United States Government Publishing Office"
            : "Government Printing Office"
    }

    /// Reads the publication year live from the volume's TEI header.
    private func loadPublicationYear() async {
        guard let dm = appState.downloadManager,
              dm.isVolumeDownloaded(entry.volumeId) else { return }
        parsedPublicationYear = await DocumentExportSupport.extractPublicationYear(
            volumeURL: dm.volumeURL(for: entry.volumeId))
    }

    // MARK: - BibTeX / RIS Export

    private func bibtexString(vol: VolumeManifestEntry) -> String {
        DocumentExportSupport.bibtex(entry: entry, volume: vol,
                                     documentNumber: effectiveDocumentNumber,
                                     year: effectiveYear(for: vol))
    }

    private func risString(vol: VolumeManifestEntry) -> String {
        DocumentExportSupport.ris(entry: entry, volume: vol,
                                  documentNumber: effectiveDocumentNumber,
                                  year: effectiveYear(for: vol))
    }

    @MainActor
    private func saveBibFile(_ content: String) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.init(filenameExtension: "bib") ?? .data]
        panel.nameFieldStringValue = "\(entry.volumeId)-\(entry.documentId).bib"
        panel.title = "Save BibTeX Citation"
        panel.begin { response in
            guard response == .OK, let url = panel.url else { return }
            ExportDestinationWriter.saveOrSayWhy(content, to: url)
        }
    }

    // MARK: - Helpers

    private var canonicalURL: String? {
        DocumentExportSupport.canonicalURL(entry: entry)
    }


    private func metaRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top, spacing: 0) {
            Text(label).foregroundStyle(.secondary).frame(width: 96, alignment: .leading)
            Text(value).foregroundStyle(.primary)
        }
    }

    private func copyToClipboard(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }
}

// MARK: - DocumentSharePopover

/// Document-level Share / Export popover, presented from the Research strip's
/// "Share" button — independent of the citation popover. Gathers the actions that
/// *send the document somewhere*: into the user's Zotero library via the Web API,
/// out as a Zotero-importable file, or via the system share sheet. Citation copying
/// stays on the Cite popover.
///
/// Version history:
///   1.0 — Document Share/Export control split out from the citation popover
///   1.1 — L41 (#1925): while a send runs, the line under its row reads what the send last said
///          through its `status`, a wait on Zotero's word with its seconds included
///   1.2 — L64 (#1923): a send that stops part-way is kept on this device; the alert says which part
///          stopped and offers Finish Sending, and the row reads Finish Sending to Zotero Library, with
///          what stopped in the line under it, until it is finished
///   1.3 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
struct DocumentSharePopover: View {
    let entry: DocumentBrowserEntry

    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL

    @State private var parsedPublicationYear: String?
    @State private var resolvedDocumentNumber: String?
    @State private var zoteroResult: ZoteroSendResult?
    @State private var zoteroSending = false
    @State private var zoteroError: String?
    /// What the send in progress last said through its `status`: its step, or how long Zotero asked
    /// it to wait (#1925). Nil when no send runs.
    @State private var zoteroStatus: String?
    /// This document's send to the connected Zotero account that stopped part-way, which the row and the
    /// stop's alert offer to finish (#1923); nil when there is none.
    @State private var stoppedZoteroSend: StoppedZoteroSend?

    /// What this document's sends are kept under on this device (#1923).
    private var zoteroSubject: ZoteroSendProgressStore.Subject {
        .document(volumeId: entry.volumeId, documentId: entry.documentId)
    }

    private var volumeEntry: VolumeManifestEntry? {
        appState.manifestStore.entry(forVolumeId: entry.volumeId)
    }
    private var effectiveDocumentNumber: String? {
        entry.documentNumber ?? resolvedDocumentNumber
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Share / Export", systemImage: "square.and.arrow.up")
                    .font(.callout.weight(.medium))
                Spacer()
            }
            Text(entry.header)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)
            Divider()

            if let vol = volumeEntry {
                if ZoteroAccountStore.shared.isConnected {
                    actionRow(stoppedZoteroSend == nil
                                ? "Send to Zotero Library"
                                : String(localized: "document.share.finishZoteroLibrary.mac",
                                         defaultValue: "Finish Sending to Zotero Library"),
                              systemImage: "books.vertical",
                              busy: zoteroSending) {
                        Task { await sendToZoteroLibrary(vol: vol) }
                    }
                    // While a send runs, the line under its row reads what the send last said; while one has
                    // stopped part-way (#1923), what stopped.
                    if zoteroSending, let zoteroStatus {
                        Text(zoteroStatus)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    } else if let stoppedZoteroSend {
                        Text(stoppedZoteroSend.documentStopSentence)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        Text("Adds this document — with your tags and research notes — straight to your Zotero library.")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                actionRow("Export Zotero file (RIS)\u{2026}", systemImage: "doc.badge.arrow.up") {
                    sendToZoteroFile(zoteroRIS(vol: vol), ext: "ris", type: .init(filenameExtension: "ris") ?? .text)
                }
                actionRow("Export Zotero file (BibTeX)\u{2026}", systemImage: "doc.badge.arrow.up") {
                    sendToZoteroFile(DocumentExportSupport.bibtex(entry: entry, volume: vol,
                                                                 documentNumber: effectiveDocumentNumber,
                                                                 year: year(vol)),
                                     ext: "bib", type: .init(filenameExtension: "bib") ?? .data)
                }
                ShareLink(item: shareMessage(vol: vol)) {
                    Label("Share Citation\u{2026}", systemImage: "square.and.arrow.up")
                        .font(.subheadline)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            } else {
                Text("Document metadata isn’t loaded yet.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .frame(width: 320)
        .task(id: entry.id) {
            if let dm = appState.downloadManager, dm.isVolumeDownloaded(entry.volumeId) {
                parsedPublicationYear = await DocumentExportSupport.extractPublicationYear(
                    volumeURL: dm.volumeURL(for: entry.volumeId))
            }
            if entry.documentNumber == nil, let pipeline = appState.indexingPipeline {
                resolvedDocumentNumber = (try? await pipeline.documentNumber(
                    volumeId: entry.volumeId, documentId: entry.documentId)) ?? nil
            }
            stoppedZoteroSend = ZoteroAccountStore.shared.userID.flatMap { userID in
                ZoteroSendProgressStore.load(zoteroSubject, userID: userID)
            }
        }
        .zoteroResultAlert(result: $zoteroResult, message: zoteroResultMessage, openURL: openURL)
        .alert(
            String(localized: "document.share.zotero.error.title", defaultValue: "Couldn’t Send to Zotero"),
            isPresented: Binding(get: { zoteroError != nil }, set: { if !$0 { zoteroError = nil } }),
            presenting: zoteroError
        ) { _ in
            // #1923: a send that stopped part-way can be finished from here, or later from the row.
            if stoppedZoteroSend != nil, let vol = volumeEntry {
                Button(String(localized: "document.share.zotero.finishButton", defaultValue: "Finish Sending")) {
                    Task { await sendToZoteroLibrary(vol: vol) }
                }
            }
            Button(String(localized: "common.ok", defaultValue: "OK"), role: .cancel) {}
        } message: { Text($0) }
    }

    // MARK: - Rows

    @ViewBuilder
    private func actionRow(_ title: String, systemImage: String,
                           busy: Bool = false, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Label(title, systemImage: systemImage).font(.subheadline)
                Spacer()
                if busy { ProgressView().controlSize(.mini) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
        .disabled(busy)
    }

    // MARK: - Builders

    private func year(_ vol: VolumeManifestEntry) -> String {
        DocumentExportSupport.effectiveYear(parsed: parsedPublicationYear, volume: vol)
    }

    private func zoteroItem(vol: VolumeManifestEntry) -> ZoteroJSONExporter.Item {
        DocumentExportSupport.zoteroItem(entry: entry, volume: vol,
                                         documentNumber: effectiveDocumentNumber,
                                         year: year(vol), context: modelContext)
    }

    private func zoteroRIS(vol: VolumeManifestEntry) -> String {
        RISExporter().export(zoteroItem: zoteroItem(vol: vol))
    }

    private func shareMessage(vol: VolumeManifestEntry) -> String {
        let formatted = DocumentExportSupport.formatted(
            entry: entry, volume: vol, documentNumber: effectiveDocumentNumber,
            parsedYear: parsedPublicationYear, style: CitationStyle.current)
        return "\(DocumentExportSupport.plainText(formatted))\n\n\(DocumentExportSupport.canonicalURL(entry: entry))"
    }

    private func zoteroResultMessage(_ result: ZoteroSendResult) -> String {
        // #1923: the finish of a send that stopped at the document's notes adds notes alone.
        if let notesOnly = StoppedZoteroSend.notesOnlyMessage(result) { return notesOnly }
        return CountCopy.phrase(result.addedNotes,
                                one: String(localized: "document.share.zotero.result.one",
                                            defaultValue: "Added %2$@ and %1$@ note to Zotero."),
                                many: String(localized: "document.share.zotero.result.many",
                                             defaultValue: "Added %2$@ and %1$@ notes to Zotero."),
                                then: [CountCopy.documents(result.addedItems)])
    }

    // MARK: - Send

    /// Pushes the document into the user's Zotero library via the Web API (no collection).
    ///
    /// #1923: a send of this document that stopped part-way, which this device keeps, is finished rather
    /// than sent again, so the document is not written twice; the send keeps its record as it goes. A stop
    /// keeps it, and the alert says which part stopped.
    private func sendToZoteroLibrary(vol: VolumeManifestEntry) async {
        let store = ZoteroAccountStore.shared
        guard let apiKey = store.retrieveKey(), let userID = store.userID else {
            zoteroError = ZoteroAPIError.missingCredentials.errorDescription
            return
        }
        zoteroSending = true
        zoteroStatus = nil
        defer { zoteroSending = false; zoteroStatus = nil }
        let subject = zoteroSubject
        let earlier = ZoteroSendProgressStore.load(subject, userID: userID)
        do {
            let result = try await ZoteroAPIClient().send(
                items: [zoteroItem(vol: vol)], collectionName: nil,
                apiKey: apiKey, userID: userID, username: store.username,
                resuming: earlier?.progress,
                status: { message in
                    Task { @MainActor in zoteroStatus = message }
                },
                progress: { progress in
                    ZoteroSendProgressStore.save(
                        StoppedZoteroSend(progress: progress, reason: nil, recordedItemCount: 0), for: subject)
                }
            )
            ZoteroSendProgressStore.remove(subject, userID: userID)
            stoppedZoteroSend = nil
            zoteroResult = result
        } catch let stopped as ZoteroSendStopped {
            let record = StoppedZoteroSend(progress: stopped.progress, reason: stopped.errorDescription,
                                           recordedItemCount: 0)
            ZoteroSendProgressStore.save(record, for: subject)
            stoppedZoteroSend = record
            zoteroError = [stopped.errorDescription, record.documentStopSentence]
                .compactMap { $0 }.joined(separator: " ")
        } catch {
            zoteroError = FailureWords.sentence(for: error, "Sending a document to Zotero") { _ in
                ZoteroAPIError.network("").errorDescription ?? ""
            }
        }
    }

    /// Saves a Zotero-importable file via `NSSavePanel`, then opens it in Zotero
    /// (if installed) or reveals it in Finder.
    private func sendToZoteroFile(_ content: String, ext: String, type: UTType) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [type]
        panel.nameFieldStringValue = "\(entry.volumeId)-\(entry.documentId).\(ext)"
        panel.title = "Export for Zotero"
        panel.begin { response in
            guard response == .OK, let url = panel.url,
                  ExportDestinationWriter.saveOrSayWhy(content, to: url) else { return }
            if let zoteroURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "org.zotero.zotero") {
                NSWorkspace.shared.open([url], withApplicationAt: zoteroURL,
                                        configuration: NSWorkspace.OpenConfiguration())
            } else {
                NSWorkspace.shared.activateFileViewerSelecting([url])
            }
        }
    }
}

// The document-level user-tag picker is now the shared `UserTagPickerSheet`
// (`DocumentView/UserTagPickerSheet.swift`), consolidated from the former
// macOS `MacTagPickerSheet` and iOS `TagPickerSheetView` (Session 1 / #242).


/// Popover that lists available summarization prompts for the document view.
///
/// Presented by `SummaryBlockView`'s "Change prompt" button. Tapping a prompt
/// dismisses the popover and immediately generates a new summary using that prompt.
/// A "New Prompt…" toolbar button opens `PromptEditorView` in a sheet so the user
/// can create a prompt without leaving the document context.
///
/// Version history:
///   1.0 — Session 75: initial implementation (replaces stub)
struct SummaryPromptPickerView: View {
    @Bindable var vm: DocumentViewModel

    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \SummarizationPrompt.createdAt) private var allPrompts: [SummarizationPrompt]
    @State private var showNewPromptEditor = false

    var body: some View {
        // macOS popovers should not contain NavigationStack chrome. The native
        // pattern is a title row + action button at the top, list below.
        VStack(spacing: 0) {
            // Header row: title left, "New Prompt…" button right
            HStack {
                Text(String(localized: "document.summarize.picker.title",
                            defaultValue: "Choose a Prompt"))
                    .font(.headline)
                Spacer()
                Button {
                    showNewPromptEditor = true
                } label: {
                    Label(
                        String(localized: "document.summarize.picker.newPrompt",
                               defaultValue: "New Prompt…"),
                        systemImage: "plus"
                    )
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)

            Divider()

            // Prompt list
            List {
                ForEach(allPrompts) { prompt in
                    Button {
                        dismiss()
                        guard let service = appState.summarizationService else { return }
                        Task {
                            await vm.generateSummary(
                                prompt: prompt,
                                provider: AppleIntelligenceProvider.shared,
                                service: service,
                                activeProjectId: appState.activeProjectId,
                                context: modelContext
                            )
                        }
                    } label: {
                        PromptPickerRowMac(prompt: prompt)
                    }
                    .buttonStyle(.plain)
                }
            }.measuresLastRows()
            .listStyle(.plain)
            .overlay {
                if allPrompts.isEmpty {
                    ContentUnavailableView(
                        String(localized: "document.summarize.picker.empty.title",
                               defaultValue: "No Prompts"),
                        systemImage: "sparkles",
                        description: Text(
                            String(localized: "document.summarize.picker.empty.detail",
                                   defaultValue: "Add a prompt in Settings → Summarization.")
                        )
                    )
                }
            }
        }
        .frame(minWidth: 340, minHeight: 280)
        .sheet(isPresented: $showNewPromptEditor) {
            PromptEditorView(promptToEdit: nil)
        }
    }
}

// MARK: - PromptPickerRowMac

/// Single row in `SummaryPromptPickerView`'s list.
///
/// Displays the prompt name, a "Standard" badge for seeded prompts, and a
/// secondary line describing the response format.
private struct PromptPickerRowMac: View {
    let prompt: SummarizationPrompt

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                Text(prompt.name).font(.body)
                if prompt.isStandard {
                    Text(String(localized: "prompt.picker.row.standard",
                                defaultValue: "Standard"))
                        .font(.caption2.bold())
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(Color.accentColor.opacity(0.12))
                        .clipShape(Capsule())
                        .foregroundStyle(Color.accentColor)
                }
            }
            Text(formatLabel)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }

    private var formatLabel: String {
        switch prompt.responseFormat {
        case .general:
            return String(localized: "prompt.picker.row.format.general",
                          defaultValue: "General prose")
        case .structured(let schema):
            let names = schema.fields.map(\.name).joined(separator: ", ")
            return String(localized: "prompt.picker.row.format.structured",
                          defaultValue: "Structured: \(names)")
        }
    }
}

// MARK: - PersonDetailSheet (macOS)
// The iOS PersonDetailSheet is private to DocumentView/DocumentView.swift.
// This macOS version is used by MacDocumentView.

struct PersonDetailSheet: View {
    let person: PersonEntry
    let mentionCount: Int
    /// What stands in place of the count where the index couldn't be read (row L210).
    let unread: String?
    let onFindAllMentions: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        // Native macOS sheet layout: content area + Divider + bottom button bar.
        // NavigationStack inside a sheet adds unwanted nav-bar chrome on macOS.
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text(person.name)
                        .font(.headline)
                    if let desc = person.description {
                        Text(desc)
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }
                    Divider()
                        .padding(.vertical, 4)
                    Text("In Indexed Documents")
                        .font(.footnote.weight(.semibold))
                        .textCase(.uppercase)
                        .foregroundStyle(.secondary)
                    if mentionCount > 0 {
                        Label(
                            "Mentioned in \(mentionCount) indexed \(mentionCount == 1 ? "document" : "documents")",
                            systemImage: "doc.text.magnifyingglass"
                        )
                        .foregroundStyle(.secondary)
                        .font(.subheadline)
                        Button {
                            dismiss()
                            onFindAllMentions()
                        } label: {
                            Label("Find all mentions", systemImage: "magnifyingglass")
                        }
                    } else {
                        Text(unread ?? String(localized: "document.persons.noMentions",
                                              defaultValue: "Not found in indexed documents"))
                            .foregroundStyle(.secondary)
                            .font(.subheadline)
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            Divider()

            HStack {
                Spacer()
                Button("Done") { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .frame(minWidth: 400, minHeight: 260)
    }
}

// MARK: - GlossDetailSheet (macOS)

struct GlossDetailSheet: View {
    let gloss: GlossEntry
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        // Native macOS sheet layout: content area + Divider + bottom button bar.
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    Text(gloss.term)
                        .font(.headline)
                    if let def = gloss.definition {
                        Text(def)
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            Divider()

            HStack {
                Spacer()
                Button("Done") { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .frame(minWidth: 360, minHeight: 200)
    }
}

/// Content for the macOS **Source Explorer windows** (`frus.sourceExplorer`) — the
/// app's home for NARA integration, in three segments:
/// - **Source Note**: a document's parsed source note (`MacSourceExplorerView`): the
///   window's own document's, or, in the window that belongs to none, the one the
///   `appState.currentSourceNote*` hand-off names.
/// - **Collections**: the corpus-wide browse-by-collection authority list
///   (Source Explorer Phase 4).
/// - **NARA Lookup**: the live catalog query form (`NARACatalogLookupView`),
///   targeted by the `appState.pendingNARALookup` hand-off — a window segment, not
///   a modal, so the researcher can read the document text they are checking the
///   citation against while querying (UI audit B3).
///
/// ## Whose window it is, and its title (L125)
/// Each document's Sources opens a window of its own, and one window belongs to no document:
/// Window ▸ Source Explorer's and Look Up in NARA's (`SourceExplorerRequest.noDocument`, #2211).
/// Every one is titled *Source Explorer*, whichever segment it shows, and a document's own names the
/// document beside it, by the rule a document window is titled by: *1946 v6 · Doc 475* (#2234). The
/// Window menu lists the two together, "Source Explorer (1946 v6 · Doc 475)".
///
/// Version history:
///   1.0 — New UI scaffolding: source-note window content
///   1.1 — Session 2026-07-04 (Source Explorer Phase 4): Collections segment added
///   1.2 — Session 2026-07-04 (macOS UI audit B3): NARA Lookup segment added,
///          replacing the modal `NARACatalogLookupView` sheets in `MainWindowView`
///          and `MacDocumentWindowView`; consumes `pendingNARALookup` (`.task` +
///          `.onChange`, mirroring MacSearchWindowView's pendingSearch) and re-keys
///          the lookup view's identity per hand-off so `@State(initialValue:)`
///          repopulates the query field (the NARACatalogLookupItem rationale)
///   1.3 — #1380: the empty state says "click", and names the control Sources really is on the
///          Mac — a tile in the document's Research rail, not a toolbar item
///   1.4 — L125: the window that belongs to no document is one window, brought forward for a second
///          look-up (#2211); each window is titled, and a document's own names the document (#2234); a
///          document's own window brought back by macOS shows its note again, where it showed the
///          collections (#2214)
///   1.5 — L173: a document's note is asked for by `SourceNoteParser.sourceNote(_:inVolume:)`, whichever
///          way the window was opened, one that macOS brings back included
struct SourceExplorerWindowView: View {
    /// Which window this is: a document's own, or the one that belongs to none (M-2 / W-2b, #2211).
    ///
    /// A document's window shows that document's OWN note and is deliberately DEAF to the global
    /// signals (the `.onChange` guards below): reacting to `sourceNoteFocusID` or
    /// `pendingNARALookup` here would retarget this window to whatever document fired last, which is
    /// exactly the cross-wiring M-2 names. `SourceExplorerRequest.noDocument` is the tri-mode window
    /// that takes them.
    ///
    /// **`nil` is a window macOS is bringing back.** It builds a saved window first and gives it its
    /// value a moment later (measured on macOS 27.2, L125), so what the window shows is set when the
    /// value arrives (`.task(id:)` below). A window saved by 1.1 from the Window menu has no value to
    /// come: it stays on Collections, and is deaf too, so that one window answers a look-up.
    var request: SourceExplorerRequest? = nil

    @Environment(AppState.self) private var appState
    /// Mint tail for `AppState.openDocument` — when no document host is live, a related-
    /// document tap lands in a fresh standalone document window instead of being dropped.
    @Environment(\.openWindow) private var openWindow

    /// The window's three views: the parsed document note, the corpus-wide
    /// browse-by-collection list (Source Explorer Phase 4), or the live NARA
    /// Catalog lookup form (UI audit B3).
    private enum Mode: Hashable { case note, collections, naraLookup }
    // #363: cold default is the standalone Collections browser, so opening this window with no active
    // document (e.g. from the Window menu) shows a working view instead of the note segment's "No
    // Document Selected" placeholder. The `.task`/`.onChange` handlers below override this default when
    // there is context: a NARA hand-off → `.naraLookup`, a present/focused source note → `.note`.
    @State private var mode: Mode = .collections

    /// The current NARA Lookup hand-off, wrapped for view identity: a fresh `UUID`
    /// per hand-off makes SwiftUI create a brand-new `NARACatalogLookupView`, so
    /// `@State(initialValue:)` is honoured and the query field shows the newly
    /// selected text (see `NARACatalogLookupItem`). `nil` when the user switched to
    /// the segment manually — the form opens empty.
    @State private var naraLookupItem: NARACatalogLookupItem? = nil

    /// Snapshot of the `currentSourceNote*` sextet, taken at the moment this window is deliberately
    /// targeted for the note view (#369 BUG-8). The note segment renders THIS, not the live globals,
    /// so a background document window's `loadDocument()` can't mutate the open explorer's content.
    @State private var noteSnapshot: SourceNoteSnapshot? = nil
    /// The Collections view's closed groups, held on the window rather than in the list. The list is
    /// torn down whenever the mode leaves Collections — including the automatic switch to the source
    /// note when a document's Sources are opened — and would reopen every group each time. Browse holds
    /// its own the same way, across a lens switch.
    @State private var collapsedCollectionGroups: Set<String> = []

    /// Whether the look-up and note-focus signals are addressed to this window: the one that belongs to
    /// no document takes them, and no other does (#2211).
    private var takesHandOffs: Bool { request == .noDocument }

    /// Every Source Explorer window's title (#2234). Until L125 none was set, so the bar and the Window
    /// menu read the app's name on two segments and *Archival Collections*, the list's, on the third.
    private var windowTitle: String {
        String(localized: "source.explorer.title", defaultValue: "Source Explorer")
    }

    /// The document a document's own window names beside its title, "1946 v6 · Doc 475", by the rule the
    /// document's own window is titled by; empty in the window that belongs to no document.
    private var windowSubtitle: String {
        guard let document = request?.document else { return "" }
        return MacDocumentTitle.windowTitle(
            for: document, volume: appState.manifestStore.entry(forVolumeId: document.volumeId))
    }

    /// Immutable copy of the Source Explorer note context, snapshotted on focus (see `noteSnapshot`).
    private struct SourceNoteSnapshot: Equatable {
        let note: String
        let year: Int?
        let header: String?
        let dateline: String?
        let volumeId: String?
        let documentId: String?
    }

    var body: some View {
        VStack(spacing: 0) {
            Picker(String(localized: "source.explorer.window.mode", defaultValue: "View"),
                   selection: $mode) {
                Text(String(localized: "source.explorer.window.mode.note",
                            defaultValue: "Source Note")).tag(Mode.note)
                Text(String(localized: "source.explorer.window.mode.collections",
                            defaultValue: "Collections")).tag(Mode.collections)
                Text(String(localized: "source.explorer.window.mode.naraLookup",
                            defaultValue: "NARA Lookup")).tag(Mode.naraLookup)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(maxWidth: 400)
            .padding(.vertical, 8)
            Divider()
            switch mode {
            case .note:
                noteContent
            case .collections:
                // The searchable authority list, with the same Group, Sort and Expand/Collapse
                // controls as the Corpus Browser's Archives axis — stored separately, so arranging
                // one does not rearrange the other. Rows open the shared Collection detail.
                // The list is given the window's title, since one set inside a stack wins over the
                // window's own (#2234).
                NavigationStack {
                    CollectionBrowserView(host: .sourceExplorer, title: windowTitle,
                                          collapsed: $collapsedCollectionGroups)
                }
            case .naraLookup:
                // Live catalog query form. `.id` re-keys the view per hand-off so a
                // new selection replaces a stale query field (fresh @State identity).
                NARACatalogLookupView(initialText: naraLookupItem?.text ?? "",
                                      blockContext: naraLookupItem?.blockContext)
                    .id(naraLookupItem?.id)
            }
        }
        .navigationTitle(windowTitle)
        .navigationSubtitle(windowSubtitle)
        // Presentation is driven by TWO DISJOINT signals, each with its own handler — deliberately
        // not merged into one, because the earlier single-handler consolidation (#363) broke the
        // already-open NARA path (a NARA hand-off arriving at a backgrounded window failed to switch
        // segments). The producers never fire both signals at once (see below), so there is no race.
        //
        // Fresh window: `.task` applies the same precedence (NARA > note > collections). It is keyed on
        // the request, which a window brought back by macOS gets a moment after it is built: unkeyed, it
        // had already run, and a document's note came back as the collections (L125).
        .task(id: request) {
            // A document's window's subject is its request — never the shared globals, and
            // never the NARA hand-off, which belongs to the window without one (W-2b).
            if let request, request.document != nil {
                noteSnapshot = SourceNoteSnapshot(
                    note: request.rawSourceNote,
                    year: request.documentYear,
                    header: request.documentHeader,
                    dateline: request.documentDateline,
                    volumeId: request.documentVolumeId,
                    documentId: request.documentId)
                mode = .note
                return
            }
            guard takesHandOffs else { return }
            // Presentation precedence on a freshly created window (#363): a NARA hand-off wins;
            // otherwise a present source note shows the note segment; otherwise the cold default
            // (`.collections`) stands — never the note segment's "No Document Selected" placeholder.
            let consumedNARA = consumePendingNARALookup()
            snapshotSourceNote()
            if !consumedNARA, noteSnapshot != nil { mode = .note }
        }
        // NARA hand-off into an ALREADY-OPEN window (the reliable pre-#363 mechanism, restored). The
        // sole producer (`lookUpSelectionInNARA`) sets `pendingNARALookup` and does NOT bump
        // `sourceNoteFocusID`, so ONLY this handler fires for a NARA lookup — no race with the note
        // handler below. Snapshot first so flipping the picker to "Source Note" shows THIS document.
        .onChange(of: appState.pendingNARALookup) { _, pending in
            // A document's window is that document's note; the NARA hand-off is for the
            // window that belongs to no document (W-2b, #2211 — see `request`).
            guard takesHandOffs, pending != nil else { return }
            snapshotSourceNote()
            consumePendingNARALookup()   // → mode = .naraLookup
        }
        // #369 BUG-8: re-snapshot the note when a DELIBERATE Sources open bumps the focus id (covers an
        // already-open window; a fresh one is covered by `.task`). Background `loadDocument()` writes to
        // `currentSourceNote*` do NOT bump this, so they no longer leak in. `openSources` bumps the focus
        // id with NO pending NARA, so this handler owns the note path; the `pendingNARALookup == nil`
        // guard is belt-and-suspenders should a future producer ever set both (#363).
        .onChange(of: appState.sourceNoteFocusID) { _, _ in
            // Same deafness rule: retargeting a per-document window on the global focus
            // signal is the M-2 cross-wiring this conversion exists to end.
            guard takesHandOffs else { return }
            snapshotSourceNote()
            if appState.pendingNARALookup == nil, noteSnapshot != nil { mode = .note }
        }
    }

    /// #369 BUG-8: copies the `currentSourceNote*` globals into `noteSnapshot` at focus time so the
    /// note segment renders a stable snapshot rather than the live, shared globals. Pure data capture —
    /// the `mode` (which segment is shown) is decided by the caller, because a NARA hand-off must win
    /// over the note default (see the `.task` below) while a deliberate Sources focus must not (#363).
    private func snapshotSourceNote() {
        if let note = appState.currentSourceNote {
            noteSnapshot = SourceNoteSnapshot(
                note: note,
                year: appState.currentSourceNoteYear,
                header: appState.currentSourceNoteHeader,
                dateline: appState.currentSourceNoteDateline,
                volumeId: appState.currentSourceNoteVolumeId,
                documentId: appState.currentSourceNoteDocumentId
            )
        } else {
            noteSnapshot = nil
        }
    }

    /// Applies (and clears) `AppState.pendingNARALookup`: switches to the NARA Lookup
    /// segment with a fresh lookup-view identity carrying the handed-off query text.
    /// Returns `true` when a hand-off was consumed (so the caller can let the NARA
    /// segment win over the note default — see the `.task` below).
    @discardableResult
    private func consumePendingNARALookup() -> Bool {
        guard let request = appState.pendingNARALookup else { return false }
        appState.pendingNARALookup = nil
        naraLookupItem = NARACatalogLookupItem(text: request.text, blockContext: request.blockContext)
        mode = .naraLookup
        return true
    }

    /// The pre-Phase-4 window content: the current document's parsed source note.
    @ViewBuilder
    private var noteContent: some View {
        if let snap = noteSnapshot {
            MacSourceExplorerView(
                rawSourceNote: SourceNoteParser.sourceNote(snap.note, inVolume: snap.volumeId) ?? "",
                documentYear: snap.year,
                indexingPipeline: appState.indexingPipeline,
                onRelatedDocumentTapped: { vid, did in
                    let entry = DocumentBrowserEntry(
                        documentId: did, volumeId: vid,
                        documentNumber: nil, header: did, dateline: nil, sourceNote: nil
                    )
                    appState.openDocument(entry, from: .tool(.sourceExplorer), using: openWindow)
                },
                documentHeader: snap.header,
                documentDateline: snap.dateline,
                documentVolumeId: snap.volumeId,
                documentId: snap.documentId
            )
        } else {
            ContentUnavailableView(
                String(localized: "source.explorer.window.empty",
                       defaultValue: "No Document Selected"),
                systemImage: "archivebox",
                description: Text(String(localized: "source.explorer.window.empty.detail",
                    defaultValue: "Open a document with a source note, then click Sources in its Research rail. Or switch to Collections to browse the archival collections FRUS cites."))
            )
        }
    }
}

#endif // os(macOS)
