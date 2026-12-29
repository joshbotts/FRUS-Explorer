// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - IndexHealthView

/// Compact "Index Health" block for the Storage settings pane, shared by the
/// iOS `VolumesStorageHubView` and the macOS `MacVolumesStorageHub`.
///
/// Merges two previously disconnected facts about the search index into one
/// display (Session 162, user request):
///
/// 1. **Status** — whether the index is being updated right now
///    (`AppState.indexingBatch != nil`), has a version-triggered
///    update pending (`needsDateReindex` / `needsFTSRebuildReindex` — normally
///    started automatically at launch), or is current.
/// 2. **Integrity** — the manual "Check Integrity" button (SQLite
///    `quick_check` + FTS5 `integrity-check`; the expensive on-demand
///    diagnostic) with its inline result list.
///
/// The index's format version stood under the status until L174 (the owner's answer 801). *Copy Research-State Record*,
/// beside the integrity button, still gives it.
///
/// The status row is passive observation; only the integrity check runs work,
/// and it is disabled while any indexing is active (its own activity, the
/// host's batch operations via `actionsDisabled`, or a live re-index).
///
/// Version history:
///   1.0 — Session 162: initial implementation
///   1.1 — 2026-12-21 (row L169, the owner's answer 728): Check Integrity's hint says what it does, without the
///         database's own words, and that it can take a minute or more
///   1.2 — L173 (the owner's answer 799): an index that would not open is said, where the row read "Index up to date"
///   1.3 — L174 (the owner's answer 801): the status row no longer gives the index's format version; and where a row has no
///         room for the status and both buttons, the buttons stand under it (the owner's answer 852)
///   1.4 — L170: that layout and the buttons' words moved to `FlowLayout.swift`, for a headnote's buttons and All Notes' filters
///   1.5 — 2026-12-29 (row L198): a check that couldn't read the index to its end says so in the app's words; what to do about the
///         problems a check finds stands before their list, which can be copied; and Check Integrity's icon dims with its words
struct IndexHealthView: View {

    @Environment(AppState.self) private var appState

    /// Host-supplied extra disable for the integrity button — e.g. a
    /// Settings-triggered batch (Reindex All / Delete Index & Rebuild) in flight.
    var actionsDisabled: Bool = false

    /// `true` while `checkIndexIntegrity()` is running.
    @State private var integrityCheckRunning = false
    /// Result of the most recent integrity check: `nil` before the first run,
    /// empty when no problems were found, else one string per problem.
    @State private var integrityCheckResult: [String]? = nil
    /// Whether the last check couldn't read the index to its end, which is no list of problems (row L198).
    @State private var integrityCheckFailed = false

    // MARK: - Derived status

    /// The states the status row can report.
    private enum HealthStatus {
        /// The index would not open, and nothing has opened or replaced it since.
        case wouldNotOpen
        /// A volume is being parsed/indexed right now.
        case updating
        /// The on-disk index was built by an older pipeline version; the
        /// automatic background re-index has not (yet) completed.
        case updatePending
        /// Index format is current and nothing is running.
        case upToDate
    }

    /// Flips the copy button's label for two seconds, so the press is acknowledged.
    @State private var copiedRecord = false

    private var status: HealthStatus {
        if appState.searchIndexFailure != nil { return .wouldNotOpen }
        // Queue-grained: per volume this dropped back to `.upToDate` in every gap,
        // so the chip alternated all the way through a multi-volume download.
        if appState.indexingBatch != nil { return .updating }
        if let pipeline = appState.indexingPipeline,
           pipeline.needsDateReindex || pipeline.needsFTSRebuildReindex {
            return .updatePending
        }
        return .upToDate
    }

    // MARK: - Body

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            LineOrColumn(line: .statusFirst(clearance: 28), spacing: 10, rowSpacing: 10) {
                statusLine
                integrityButton
                researchStateButton
            }

            integrityResultRows
        }
    }

    // MARK: - Status row

    /// The status's icon and words, one element for VoiceOver. The buttons are elements of their own since L174: with the
    /// row one element, each could be reached only among its actions.
    ///
    /// The explanation asks for no more room than a title's and wraps in what it gets, so a long one doesn't send the
    /// buttons under it on a screen that has room for them.
    private var statusLine: some View {
        HStack(alignment: .center, spacing: 10) {
            statusIcon
            VStack(alignment: .leading, spacing: 1) {
                Text(statusTitle)
                    .font(.callout)
                if let statusDetail {
                    Text(statusDetail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(idealWidth: 160, alignment: .leading)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var statusIcon: some View {
        switch status {
        case .wouldNotOpen:
            Image(systemName: "exclamationmark.triangle")
                .foregroundStyle(FRUSTheme.warningText)
        case .updating:
            ProgressView()
                .controlSize(.small)
        case .updatePending:
            Image(systemName: "clock.arrow.circlepath")
                .foregroundStyle(FRUSTheme.warningText)
        case .upToDate:
            Image(systemName: "checkmark.seal")
                .foregroundStyle(.green)
        }
    }

    private var statusTitle: String {
        switch status {
        case .wouldNotOpen:
            return SearchIndexFailureCopy.title
        case .updating:
            return String(localized: "indexHealth.status.updating",
                          defaultValue: "Updating index…")
        case .updatePending:
            return String(localized: "indexHealth.status.pending",
                          defaultValue: "Index update pending")
        case .upToDate:
            return String(localized: "indexHealth.status.current",
                          defaultValue: "Index up to date")
        }
    }

    /// What the reader should know of the status, or `nil` where its title says it all: until L174 (the owner's answer 801)
    /// it gave the index's format version, and called every pass, one new download's included, a rebuild. An index that
    /// would not open has none either: what to do about that is the button above, which the message everywhere else sends
    /// the reader to (L173).
    private var statusDetail: String? {
        switch status {
        case .wouldNotOpen, .updating, .upToDate:
            return nil
        case .updatePending:
            return String(localized: "indexHealth.detail.pending.v2",
                          defaultValue: "An earlier version of the app built this index. The app updates it by itself.")
        }
    }

    // MARK: - Research-state record (W-19 row L-7)

    /// Puts the guide's §13 reproducibility record on the clipboard as one small JSON.
    ///
    /// Beside the integrity button because it answers the same question from the other side: that
    /// one asks whether the index is sound now, this one records what the index *was* when a
    /// finding was taken. A machine-assisted claim nobody can re-derive is a claim nobody can
    /// publish, and until now every field here needed either a SQL client or a walk through three
    /// screens.
    ///
    /// Deliberately NOT sharing the integrity button's `.disabled` interlock. That one guards a
    /// long read of the whole index; this is a metadata snapshot, and refusing to record state
    /// *during* a re-index would withhold the record exactly when the two version numbers disagree
    /// — which is the most interesting thing it can report.
    private var researchStateButton: some View {
        Button {
            let record = ResearchStateRecord.make(
                pipeline: appState.indexingPipeline,
                semanticDigest: BundledSemanticVectors.provenance?.digestHex)
            copyToClipboard(record.jsonText())
        } label: {
            // The button keeps its width while it says Copied, so that the row, which goes by room, can't move under a finger.
            ZStack {
                ButtonWords(
                    String(localized: "indexHealth.researchState.button",
                           defaultValue: "Copy Research-State Record"),
                    systemImage: "doc.on.clipboard"
                )
                .opacity(copiedRecord ? 0 : 1)
                if copiedRecord {
                    ButtonWords(String(localized: "indexHealth.researchState.copied", defaultValue: "Copied"),
                                systemImage: "checkmark")
                }
            }
            .font(.callout)
        }
        .buttonStyle(.bordered)
        .controlHelp(
            String(localized: "indexHealth.researchState.a11y",
                   defaultValue: "Copy a record of this index’s state"),
            detail: String(localized: "indexHealth.researchState.help",
                           defaultValue: "Copies a record of this index to cite with your research: the app’s version, the index’s version, the volumes in it, and the versions of its subjects and match files."),
            systemImage: "doc.on.clipboard"
        )
    }

    /// Platform clipboard, with the two-second label flip `DataRecoveryView` established.
    private func copyToClipboard(_ text: String) {
        #if os(iOS)
        UIPasteboard.general.string = text
        #else
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #endif
        copiedRecord = true
        Task {
            try? await Task.sleep(for: .seconds(2))
            copiedRecord = false
        }
    }

    // MARK: - Integrity check

    private var integrityButton: some View {
        Button {
            Task { await runIndexIntegrityCheck() }
        } label: {
            // It keeps its width while it checks, as the other does while it says Copied.
            ZStack {
                ButtonWords(
                    String(localized: "indexHealth.integrity.button",
                           defaultValue: "Check Integrity"),
                    systemImage: "stethoscope"
                )
                .opacity(integrityCheckRunning ? 0 : 1)
                if integrityCheckRunning {
                    HStack(spacing: 4) {
                        ProgressView()
                            .controlSize(.small)
                        Text(String(localized: "settings.storage.integrity.running",
                                    defaultValue: "Checking…"))
                    }
                }
            }
            .font(.callout)
        }
        .buttonStyle(.bordered)
        .rowIconDims()
        .disabled(actionsDisabled
                  || integrityCheckRunning
                  || status == .updating
                  || appState.indexingPipeline == nil)
        .controlHelp(
            String(localized: "settings.storage.integrity.a11y",
                   defaultValue: "Check the search index for corruption"),
            detail: String(localized: "indexHealth.integrity.help",
                           defaultValue: "Read the whole search index and list any problems in it. With a large library, this can take a minute or more."),
            systemImage: "stethoscope"
        )
    }

    @ViewBuilder
    private var integrityResultRows: some View {
        if integrityCheckFailed {
            Label(Self.checkUnfinished, systemImage: "exclamationmark.triangle")
                .foregroundStyle(.red)
                .font(.callout)
        } else if let result = integrityCheckResult {
            if result.isEmpty {
                Label(
                    String(localized: "settings.storage.integrity.ok",
                           defaultValue: "No problems found"),
                    systemImage: "checkmark.circle"
                )
                .foregroundStyle(.green)
                .font(.callout)
            } else {
                // What to do comes first. SQLite names each damaged page, up to a hundred of them, so under the list it was
                // screens away. The list is SQLite's own and there for a report, so it's one text, which can be copied whole.
                VStack(alignment: .leading, spacing: 4) {
                    Label(
                        String(localized: "settings.storage.integrity.suggestion",
                               defaultValue: "To fix these problems, choose Rebuild From Scratch, under Storage & Index."),
                        systemImage: "exclamationmark.triangle"
                    )
                    .foregroundStyle(.red)
                    .font(.callout)
                    Text(verbatim: result.joined(separator: "\n"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
            }
        }
    }

    /// Runs `IndexingPipeline.checkIndexIntegrity()` and stores the result for display.
    private func runIndexIntegrityCheck() async {
        guard let pipeline = appState.indexingPipeline else { return }
        integrityCheckRunning = true
        integrityCheckResult = nil
        integrityCheckFailed = false
        do {
            integrityCheckResult = try await pipeline.checkIndexIntegrity()
        } catch {
            FailureWords.note(error, "Checking the index")
            integrityCheckFailed = true
        }
        integrityCheckRunning = false
    }

    /// What a check says that couldn't read the index to its end (row L198, the owner's answer 977). The system's sentence stood
    /// in the list of problems until then.
    static var checkUnfinished: String {
        String(localized: "settings.storage.integrity.unfinished",
               defaultValue: "The app couldn’t read the whole index, so it may be damaged. Check it again. If that fails too, choose Rebuild From Scratch, under Storage & Index.")
    }
}
