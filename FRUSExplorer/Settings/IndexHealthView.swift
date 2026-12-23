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
            StatusAndButtons {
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
        if let result = integrityCheckResult {
            if result.isEmpty {
                Label(
                    String(localized: "settings.storage.integrity.ok",
                           defaultValue: "No problems found"),
                    systemImage: "checkmark.circle"
                )
                .foregroundStyle(.green)
                .font(.callout)
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(result, id: \.self) { problem in
                        Label(problem, systemImage: "exclamationmark.triangle")
                            .foregroundStyle(.red)
                            .font(.callout)
                    }
                    Text(String(localized: "settings.storage.integrity.suggestion",
                                defaultValue: "To fix these problems, choose Rebuild From Scratch, under Storage & Index."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    /// Runs `IndexingPipeline.checkIndexIntegrity()` and stores the result for display.
    private func runIndexIntegrityCheck() async {
        guard let pipeline = appState.indexingPipeline else { return }
        integrityCheckRunning = true
        integrityCheckResult = nil
        do {
            integrityCheckResult = try await pipeline.checkIndexIntegrity()
        } catch {
            integrityCheckResult = [error.localizedDescription]
        }
        integrityCheckRunning = false
    }
}

// MARK: - ButtonWords (L174)

/// The words of one of the index's buttons, behind its icon.
///
/// At the accessibility text sizes the icon is part of the text. A list draws a `Label`'s icon into its first line by itself at
/// those sizes, and where the words wrap it leaves that line too little room: "Check" lost the end of its "k" on an iPhone.
///
/// Version history:
///   1.0 — L174: initial implementation
private struct ButtonWords: View {

    /// What the button says.
    let title: String
    /// The icon's SF Symbol.
    let systemImage: String

    @Environment(\.dynamicTypeSize) private var textSize

    /// The words `title` behind the symbol `systemImage`, as a `Label` takes them.
    init(_ title: String, systemImage: String) {
        self.title = title
        self.systemImage = systemImage
    }

    var body: some View {
        if textSize.isAccessibilitySize {
            Text("\(Image(systemName: systemImage)) \(title)")
        } else {
            Label(title, systemImage: systemImage)
        }
    }
}

// MARK: - StatusAndButtons (L174)

/// The index's status and its two buttons: on one line where there's room for all three whole, and one below the other where
/// there isn't (the owner's answer 852).
///
/// It goes by room, not by device. An iPhone has none for all three, and broke the buttons' words every two or three letters
/// until L174; a narrow iPad window and a large text size have none either.
///
/// **It isn't `ViewThatFits`,** which asks each view for its ideal width. In a form's row a button's `Label` answers with its
/// narrowest, 40 points for Check Integrity where its words take 150 (iOS 27.0 and 27.2), so the one line always seemed to
/// fit, and the words were crushed. Asked in endless room, as here, the button answers with its words' own width.
///
/// Version history:
///   1.0 — L174: initial implementation
private struct StatusAndButtons: Layout {

    /// Between two views, side by side or one below the other.
    private let spacing: CGFloat = 10
    /// The least room between the status and the first button on one line.
    private let clearance: CGFloat = 28

    /// A view's place in the row, and the room it was measured in. It's placed in that same room, so that it's drawn as it was
    /// measured: asked again in the width it answered with, a button whose words wrap can answer with a narrower one.
    private struct Place {
        let frame: CGRect
        let room: ProposedViewSize
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let frames = places(of: subviews, in: proposal.width).map(\.frame)
        return CGSize(width: max(proposal.width ?? 0, frames.map(\.maxX).max() ?? 0), height: frames.map(\.maxY).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (view, place) in zip(subviews, places(of: subviews, in: bounds.width)) {
            view.place(at: CGPoint(x: bounds.minX + place.frame.minX, y: bounds.minY + place.frame.minY), proposal: place.room)
        }
    }

    /// Where each view goes in `width`, from the row's own corner. The first is the status, which has what the buttons leave.
    private func places(of views: Subviews, in width: CGFloat?) -> [Place] {
        guard let status = views.first else { return [] }
        let endless = ProposedViewSize(width: .infinity, height: nil), buttons = views.dropFirst().map { $0.sizeThatFits(endless) }
        let taken = buttons.map(\.width).reduce(clearance + spacing * CGFloat(max(0, buttons.count - 1)), +)
        let least = status.sizeThatFits(.unspecified).width + taken, width = width ?? least
        guard width >= least else {
            let room = ProposedViewSize(width: width, height: nil)
            var y: CGFloat = 0
            return views.map { view in
                let size = view.sizeThatFits(room)
                defer { y += size.height + spacing }
                return Place(frame: CGRect(origin: CGPoint(x: 0, y: y), size: size), room: room)
            }
        }
        let left = ProposedViewSize(width: width - taken, height: nil), first = status.sizeThatFits(left)
        let height = buttons.map(\.height).reduce(first.height, max)
        var x = width - taken + clearance
        return [Place(frame: CGRect(origin: CGPoint(x: 0, y: (height - first.height) / 2), size: first), room: left)] + buttons.map { size in
            defer { x += size.width + spacing }
            return Place(frame: CGRect(origin: CGPoint(x: x, y: (height - size.height) / 2), size: size), room: endless)
        }
    }
}
