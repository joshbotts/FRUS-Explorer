// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import TipKit
import SwiftData
import UniformTypeIdentifiers

// MARK: - SettingsView

/// Root Settings screen.
///
/// ## Layout
/// `Form` inside a `NavigationStack`. Each panel is a `NavigationLink` to a dedicated
/// sub-view. Panels are grouped into functional sections matching the specification.
///
/// ## Panels
/// The rows, their labels, icons, grouping, and order all come from the shared `SettingsPane`
/// model (S-1) — see `SettingsPaneModel.swift` for the tree, which is the same one the macOS
/// sidebar renders. This file supplies only the destination view for each pane, in
/// `settingsRow(for:)`. The hand-maintained table that used to sit here drifted from what shipped.
///
/// ## Log prefix
/// `[Settings]`
///
/// Version history:
///   1.0 — Session 24: initial implementation
///   1.1 — Session 26: add About row
///   1.2 — Session 35: fix macOS blank NavigationLink destinations via frame expansion
///   1.3 — Session 44: Done button and dismiss guarded to non-iOS (Settings is a tab on iOS)
///   1.4 — Session 49: Download Manager row added to Volumes section
///   1.5 — Session 50: About row removed from iOS SettingsView (now in macOS App menu)
///   1.6 — Session 57: VolumeManagementView delete moved to swipe action + confirmation dialog
///          (F-010); UserTagsView gains leading swipe-to-rename action (F-004)
///   1.7 — Session 67: macOS scroll affordances for all detail panes (remove maxHeight:
///          .infinity from Form so NavigationSplitView detail column bounds it correctly;
///          add .scrollIndicators(.visible)); StorageManagementView adds per-volume
///          indexing-status badge and Reindex button via IndexingPipeline API
///   1.8 — Session 70: fix three macOS Settings issues: (a) VolumeManagementView
///          Available Volumes section gains a live search filter so 552 entries don't
///          fill the view — only matching results are shown; title text gets lineLimit(2)
///          to prevent horizontal overflow; (b) StorageManagementView perVolumeRow
///          redesigned from one wide HStack to a two-line VStack (title+size on row 1,
///          volumeId+indexed-status on row 2) so it fits narrow detail columns; (c) macOS
///          MacSettingsView switches from the newer Tab API to the stable .tabItem API
///          (fixes Advanced tab not appearing); .navigationSplitViewStyle(.balanced) added
///          to all three panes to prevent sidebar auto-collapse on minimum-width windows;
///          minWidth increased from 700 → 760 to give detail columns more breathing room
///   1.9 — Session 90: General section added to iOS with Display and Search Defaults panes
///          (close gap with macOS FRUSSettingsView); storage limit picker added to
///          StorageManagementView (matches macOS Storage pane)
///   2.0 — Session 101: Log Research Sessions toggle added to Research section
///   2.1 — Session 115: ReindexView gains "Needs Attention" section for interrupted volumes
///   2.2 — Session 117: Download Manager row removed; Volume Management renamed to Downloads
///          and replaced by DownloadsSettingsView (merged scope picker + browse list)
///   2.3 — Session 118: Reindex row removed; Storage renamed to Storage & Index; Reindex All
///          controls absorbed into StorageManagementView; Summarization Prompts → Summarization
///   2.4 — Session 153: Projects row added to Research section (ProjectsSettingsView), closing
///          the iOS gap where projects could be created but never renamed/merged/deleted;
///          delete/merge mutations shared with macOS SettingsProjectsPane via ProjectAdminService
///   2.5 — Session 154: Data section added with "Export Research Data…" row
///          (ResearchDataExportView) — JSON + per-note Markdown export via ShareLink
///   2.6 — S-2c: `DownloadsSettingsView`, `StorageManagementView`, and `SideloadView` (1,577
///          lines) leave this file for the merged `VolumesStorageHubView`; Library is one row.
///          The stale hand-copied panel table above is replaced by a pointer to the model
///   2.7 — Wave R-1: removed the orphaned `researchSessionLoggingEnabled` `@AppStorage`
///          property — the switch itself has lived in `ResearchSessionsView` since S-1 and
///          nothing in this file read the value
///   2.8 — the iCloud Sync section shows ONE status row, resolved by `ICloudStatusSummary` (a
///          signed-out device showed three contradictory ones: Sync Error, Private Zone Missing,
///          Account Issue); every status `Label` sets `.titleAndIcon`, without which iOS 27 drew
///          the row with ~180 pt of blank space under it, signed in or out
///   2.9 — #1531: a **Sync Stopped** row, for an upload failure remembered across launches
///   3.0 — Session 2026-11-08 (FRUS Explorer Light, S21a): `SideloadError`, `SideloadValidator` and
///          `RootElementSnifferDelegate` moved into FRUSCoreKit (`Settings/SideloadValidator.swift`),
///          unchanged but for access
struct SettingsView: View {

    #if !os(iOS)
    @Environment(\.dismiss) private var dismiss
    #endif

    // The research-logging `@AppStorage` that used to sit here was removed in Wave R-1: the
    // switch moved to `ResearchSessionsView` in S-1 and nothing in this file had read the
    // property since. Leaving it behind made the key look like it had more readers than it did.

    /// Device-local master toggle for optional cross-device settings sync.
    @AppStorage(SettingsSyncCoordinator.enabledKey) private var syncSettingsEnabled = false

    /// Settings-search text (S-1). Matches panes through `SettingsPane.matches(_:)`, which reads
    /// the shared model's keywords — so "stop words" finds Word Cloud and "api key" finds NARA.
    @State private var paneQuery = ""
    @Environment(AppState.self) private var appState

    var body: some View {
        // The `@Bindable` shadow went with the Research Guide sheet (#752 / L-43) — it existed
        // only to spell `$appState.showResearchGuide`, and nothing in this body binds `appState`
        // any more. An unused one is a warning on a CLEAN build, which an incremental build will
        // not re-emit.
        NavigationStack {
            Form {
                // iCloud sync status — visible on iOS where there is no macOS status bar.
                // Shows container init result and the most recent sync event outcome.
                SyncSettingsSection { iCloudSyncStatusRow }

                // Rows come from the shared `SettingsPane` model (S-1) in the four task-first
                // groups, so this root and the macOS sidebar cannot disagree about a pane's name,
                // icon, or placement. `paneQuery` filters them through the model's keywords.
                ForEach(SettingsPane.groupedPanes(on: .iOS), id: \.group) { entry in
                    let visible = entry.panes.filter { $0.matches(paneQuery) }
                    if !visible.isEmpty {
                        Section(entry.group.label) {
                            ForEach(visible) { pane in
                                settingsRow(for: pane)
                            }
                        }
                    }
                }

                #if os(iOS) && DEBUG
                if paneQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Section("Diagnostics") {
                        NavigationLink("Summarization Probe") {
                            SummarizationProbeView()
                        }
                    }
                }
                #endif
            }
            .navigationTitle(String(localized: "settings.title", defaultValue: "Settings"))
            #if os(iOS)
            .searchable(text: $paneQuery,
                        placement: .navigationBarDrawer(displayMode: .automatic),
                        prompt: Text(String(localized: "settings.search.prompt",
                                            defaultValue: "Search Settings")))
            #endif
            // HIG: top-level destination screens use .large title to match system weight.
            // Child panes (the Volumes & Storage hub, Tags, Display, etc.) keep .inline.
            #if os(iOS)
            .navigationBarTitleDisplayMode(.large)
            #endif
            .toolbar {
                #if !os(iOS)
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "settings.done", defaultValue: "Done")) {
                        dismiss()
                    }
                }
                #endif
            }
            // The Research Guide sheet moved to `AboutView`, which owns the row that opens it
            // (#752 / L-43). Presenting it here off an `AppState` flag meant every open iPad
            // window's Settings tab was bound to the same Bool.
        }
        #if os(macOS)
        // Provides stable minimum dimensions for the settings sheet on macOS so that
        // NavigationLink destinations inherit a proper sized container and render correctly.
        .frame(minWidth: 500, minHeight: 440)
        #endif
    }

    // MARK: - Pane Rows

    /// The row for one shared-model pane, with its destination.
    ///
    /// The label and icon come from `SettingsPane` so they cannot drift from the macOS sidebar;
    /// only the destination view is platform-local. A pane whose `platforms` excludes iOS never
    /// reaches here, so the `EmptyView` arms are unreachable by construction.
    @ViewBuilder
    private func settingsRow(for pane: SettingsPane) -> some View {
        switch pane {
        case .volumesStorage:
            // `VolumesStorageHubView` is iOS-only (it is built from `.swipeActions`,
            // `.navigationBarTitleDisplayMode`, the Live Activity toggle, and other UIKit-side
            // idioms). This whole root only ever renders inside `MainTabView`, which is the iOS
            // layout — macOS uses `FRUSSettingsView` — but the file itself compiles for both.
            #if os(iOS)
            NavigationLink { VolumesStorageHubView() } label: { paneLabel(pane) }
            #else
            EmptyView()
            #endif
        case .projects:
            NavigationLink { ProjectsSettingsView() } label: { paneLabel(pane) }
        case .tags:
            NavigationLink { UserTagsView() } label: { paneLabel(pane) }
        case .highlightColors:
            NavigationLink { HighlightColorsView() } label: { paneLabel(pane) }
        case .scopes:
            NavigationLink { CustomScopesView() } label: { paneLabel(pane) }
        case .workingCorpora:
            NavigationLink { WorkingCorporaView() } label: { paneLabel(pane) }
        case .summarization:
            NavigationLink { SummarizationPromptsSettingsView() } label: { paneLabel(pane) }
        case .wordCloud:
            NavigationLink { WordCloudSettingsView() } label: { paneLabel(pane) }
        case .display:
            NavigationLink { DisplaySettingsView() } label: { paneLabel(pane) }
        case .search:
            NavigationLink { SearchDefaultsView() } label: { paneLabel(pane) }
        case .connections:
            NavigationLink { ConnectionsView() } label: { paneLabel(pane) }
        case .dataRecovery:
            NavigationLink { DataRecoveryView() } label: { paneLabel(pane) }
        case .about:
            NavigationLink { AboutView() } label: { paneLabel(pane) }
        case .researchSessions:
            NavigationLink { ResearchSessionsView() } label: { paneLabel(pane) }
        // macOS-only pane (see `SettingsPane.platforms`): iOS renders sync as the inline section
        // at the top of this root, not as a pushed destination.
        case .sync:
            EmptyView()
        }
    }

    /// One row label, icon and title straight from the shared model.
    private func paneLabel(_ pane: SettingsPane) -> some View {
        Label(pane.label, systemImage: pane.icon)
    }

    // MARK: - iCloud Sync Status Row
    //
    // ONE row, whatever the state. This used to switch on the sync-event state and then add a
    // row of its own for a missing zone and another for an account problem, so a device that was
    // simply not signed in showed three "Status" rows that contradicted each other — the account
    // check writes its description into the event channel, and a private zone cannot be listed
    // without an account. `ICloudStatusSummary` owns the precedence and has the tests; this only
    // draws what it resolves.

    @ViewBuilder
    private var iCloudSyncStatusRow: some View {
        switch appState.iCloudStatusSummary {
        case .localOnly(let diagnostic):
            // Append the actual CloudKit diagnostic (domain + error code name +
            // description, e.g. "CKErrorDomain serverRejectedRequest: …") below the
            // general guidance whenever `AppState.cloudKitInitError` has one — so
            // users and testers can see exactly *why* initialisation failed, not just
            // that it did. Previously this was a hardcoded "check console for details"
            // placeholder with no code visible anywhere in the running app.
            let guidance = String(localized: "settings.icloud.localOnly.detail",
                                  defaultValue: "The app couldn’t open the research that syncs with iCloud, so it’s keeping a separate set on this device. Your earlier notes and collections don’t show here, and what you add now won’t sync. Update the app if you can, then quit it and open it again. If that doesn’t help, use Export as JSON to save what you’ve added, then choose Fix iCloud Sync, both in Data & Recovery. That clears both sets from this device and downloads what iCloud has, so any earlier work that never reached iCloud is lost.")
            // Computed via an immediately-invoked closure rather than an `if`/`else`
            // directly in this @ViewBuilder body — a plain `if let … else …` whose
            // branches only assign to `detail` makes the result-builder transform try
            // to coerce each branch's `()` result to `View`, producing "Type '()'
            // cannot conform to 'View'". The closure keeps it a normal expression the
            // builder evaluates once, outside the View-producing chain.
            let detail: String = {
                guard let diagnostic else { return guidance }
                return "\(guidance)\n\n\(String(localized: "settings.icloud.localOnly.diagnostic.label", defaultValue: "Diagnostic")): \(diagnostic)"
            }()
            iCloudStatusCell(
                label: String(localized: "settings.icloud.localOnly", defaultValue: "Local Only"),
                systemImage: "icloud.slash",
                color: FRUSTheme.warningText,
                detail: detail
            )

        case .accountUnavailable(let status):
            iCloudStatusCell(
                label: String(localized: "settings.icloud.accountIssue", defaultValue: "Account Issue"),
                systemImage: "person.crop.circle.badge.exclamationmark",
                color: FRUSTheme.warningText,
                detail: AppState.accountStatusDescription(status)
            )

        case .zoneMissing:
            // A silent failure — never reported by sync events, which is why it outranks them.
            iCloudStatusCell(
                label: String(localized: "settings.icloud.zoneMissing", defaultValue: "iCloud Copy Missing"),
                systemImage: "exclamationmark.icloud.fill",
                color: .red,
                // It sent the reader to Fix iCloud Sync, which clears this device's copy and downloads
                // iCloud's: with none there, what may be the only copy (L174, answer 791). The Mac's
                // chip says the same in its help (`statusBar.sync.zoneMissing.help`).
                detail: String(localized: "settings.icloud.zoneMissing.detail",
                               defaultValue: "The app can’t find your research in iCloud, so nothing syncs. This device may hold the only copy, so first save it with Export as JSON, in Data & Recovery. Then quit the app and open it again. Don’t use Fix iCloud Sync, which would clear this device’s copy.")
            )

        case .stopped(let run):
            // #1531: an upload failed in an earlier launch and none has succeeded since. Red, like
            // a missing zone: nothing this device writes is reaching iCloud.
            iCloudStatusCell(
                label: String(localized: "settings.icloud.stopped", defaultValue: "Sync Stopped"),
                systemImage: "exclamationmark.icloud.fill",
                color: .red,
                detail: SyncStoppedCopy.fullDetail(run)
            )

        case .failed(let message):
            iCloudStatusCell(
                label: String(localized: "settings.icloud.error", defaultValue: "Sync Error"),
                systemImage: "exclamationmark.icloud",
                color: FRUSTheme.warningText,
                detail: SyncFailedCopy.fullDetail(message)
            )

        case .syncing:
            LabeledContent(
                String(localized: "settings.icloud.status", defaultValue: "Status")
            ) {
                HStack(spacing: 6) {
                    ProgressView().scaleEffect(0.75, anchor: .center)
                    Text(String(localized: "settings.icloud.syncing", defaultValue: "Syncing…"))
                        .foregroundStyle(.secondary)
                }
            }

        case .succeeded(let date):
            LabeledContent(
                String(localized: "settings.icloud.status", defaultValue: "Status")
            ) {
                VStack(alignment: .trailing, spacing: 2) {
                    Label(
                        String(localized: "settings.icloud.synced", defaultValue: "Synced"),
                        systemImage: "checkmark.icloud"
                    )
                    .labelStyle(.titleAndIcon)   // see `iCloudStatusCell` — not optional
                    .foregroundStyle(.green)
                    // "2 min, 14 sec ago", which counts up on screen. It read "2 min, 14 sec" until L174.
                    Text("\(Text(date, style: .relative)) \(String(localized: "settings.icloud.synced.ago", defaultValue: "ago"))")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

        case .idle:
            LabeledContent(
                String(localized: "settings.icloud.status", defaultValue: "Status")
            ) {
                Label(
                    String(localized: "settings.icloud.enabled", defaultValue: "iCloud Sync Enabled"),
                    systemImage: "checkmark.icloud"
                )
                .labelStyle(.titleAndIcon)   // see `iCloudStatusCell` — not optional
                .foregroundStyle(.secondary)
            }
        }
    }

    /// Compact single-row iCloud status indicator with a status label and inline detail text.
    ///
    /// **The `.labelStyle(.titleAndIcon)` is the fix for a blank row, not a style choice.** Inside
    /// a `LabeledContent` value in this `Form`, a `Label` left at the automatic style drew its title
    /// and icon on one line but sized its row about 180 pt too tall — measured on an iPad Pro
    /// 13-inch on iOS 27.0, where a signed-out device's "Account Issue" row was mostly empty space.
    /// A controlled comparison in the same `Form` isolated it: a bare `LabeledContent { Label }`
    /// was tall; the same `Label` outside `LabeledContent`, a `LabeledContent` holding plain `Text`,
    /// and a `LabeledContent { Label }` with an explicit `.titleAndIcon` style were all one line
    /// high. The detail text played no part. The signed-in states' labels (Synced, iCloud Sync
    /// Enabled) carry the same style for the same reason: their exact construction, probed in the
    /// same `Form`, had the same gap.
    /// `ICloudStatusSummaryTests` fails if a `Label` in this section is added without it.
    ///
    /// The detail runs from the left, across the row, under the status it explains. Until L174 it stood beside the name
    /// and set from the right, which suited a line or two; some of these run to ten on an iPhone.
    private func iCloudStatusCell(
        label: String,
        systemImage: String,
        color: Color,
        detail: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            LabeledContent(
                String(localized: "settings.icloud.status", defaultValue: "Status")
            ) {
                Label(label, systemImage: systemImage)
                    .labelStyle(.titleAndIcon)
                    .foregroundStyle(color)
            }
            Text(detail)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - SideloadCatalogueNotice

/// What the reader is told after side-loading a volume the bundled catalogue does not list
/// (#1523, owner decision D7).
///
/// Such a volume is on disk, indexed and browsable, and still left out of the features that rely
/// on the app's bundled publication data: Citation Lookup and Add Documents do not resolve a
/// citation or history.state.gov link to it (`ManifestStore.citableEntries`). Before #1523 nothing
/// said so, and a reader who looked one up read "No Matches Found … Check the subseries and
/// volume" about a volume they had just added. A file named after a catalogue volume is that
/// volume, which those features do answer for, so it draws no notice.
///
/// Both storage hubs show it, beneath the import's outcome, through `SideloadCatalogueNoticeRow`.
///
/// Version history:
///   1.0 — #1523: initial implementation
enum SideloadCatalogueNotice {

    /// The notice's title.
    static let label = String(localized: "settings.hub.sideload.notCatalogued",
                              defaultValue: "Not in the bundled catalog")

    /// The notice: what leaves the volume out, and where it can be reached instead.
    static let detail = String(
        localized: "settings.hub.sideload.notCatalogued.detail",
        defaultValue: "Volumes added from your own files cannot be used with some features that rely on the app’s bundled publication data. Citation Lookup and Add Documents do not resolve a citation or history.state.gov link to them; open them from Browse or find them with Search.")

    /// Whether an import of `importedVolumeIds` draws the notice: at least one of them is a volume
    /// citation resolution does not answer for, one `citableVolumeIds` does not hold.
    ///
    /// - Parameters:
    ///   - importedVolumeIds: The volumes the import added.
    ///   - citableVolumeIds: The ids of `ManifestStore.citableEntries`.
    /// - Returns: `true` when the reader should be told.
    static func applies(importedVolumeIds: [String], citableVolumeIds: Set<String>) -> Bool {
        importedVolumeIds.contains { !citableVolumeIds.contains($0) }
    }
}

/// The side-load notice as a status row, shared by both storage hubs so the twins cannot drift
/// (`SideloadCatalogueNotice`, #1523).
///
/// Version history:
///   1.0 — #1523: initial implementation
struct SideloadCatalogueNoticeRow: View {
    var body: some View {
        SettingsStatusRow(label: SideloadCatalogueNotice.label,
                          detail: SideloadCatalogueNotice.detail,
                          state: .warning)
    }
}

// MARK: - UserTagsView

/// iOS Settings → Research → Tags — the list, in the shared row grammar (S-3b).
///
/// Every row states what the tag is attached to and opens `TagEditorView`, where rename, merge and
/// delete are visible rows with footers that say what each costs. The swipes survive as shortcuts
/// for people who already know them, but nothing is *only* reachable by gesture any more — the old
/// footer that had to teach them ("Tap or swipe right to rename. Swipe left to delete.") is gone,
/// and so is the tap-to-rename mode that made a plain tap destructive-adjacent.
///
/// Version history:
///   1.0 — Session 24: initial implementation
///   1.1 — S-3a: rows carry their attachment tally; merge moved to `UserTagAdmin`
///   1.2 — S-3b: row → editor; "New Tag…" ends the list; the empty state says where tags come from
///   1.3 — #1275: the reader's own order, set here by drag in Reorder mode or by Move to Top / Up /
///          Down, and read live so a reorder anywhere re-renders the list
///   1.4 — L174 (the owner's answer 788): the swipe's Delete asks first, with the words of the tag's own page
private struct UserTagsView: View {

    @Environment(\.modelContext) private var modelContext
    /// The app's state, for the index a deleted tag's documents are rewritten in (#1591). Optional,
    /// as `TagEditorView`'s is: a host without it leaves the index to the next reconcile.
    @Environment(AppState.self) private var appState: AppState?
    @Query(sort: \UserTag.name) private var tags: [UserTag]
    /// The preferences record carrying the reader's own tag order (#1275). Observed, so a reorder
    /// from this list's drag, another window or another device re-renders it.
    @Query(sort: \SyncedPreferences.createdAt) private var preferences: [SyncedPreferences]
    #if os(iOS)
    /// Reorder mode. Bound on the whole Form: bound on the tag Section it flipped the Reorder button
    /// while SwiftUI never entered editing, and no drag handle appeared (measured on iPad mini).
    @State private var listEditMode: EditMode = .inactive
    #endif

    /// The tags in the reader's own order over the alphabetical baseline (#1275).
    private var orderedTags: [UserTag] {
        ListOrderPreferences.apply(tags, order: ListOrderPreferences.order(for: .tags, in: preferences),
                                   id: \.id)
    }

    /// The tag open in the editor sheet.
    @State private var editingTag: UserTag? = nil
    /// The tag whose merge picker the host is presenting.
    @State private var mergingTag: UserTag? = nil
    /// A freshly created tag, opened straight into the editor so it can be named.
    @State private var pendingNewTag: UserTag? = nil
    /// How much is attached to each tag, fetched once per appearance rather than per row.
    @State private var counts: ResearchItemCounts = .empty
    /// The question the swipe's Delete asks, and of which tag (L174).
    @State private var deleting = RowDeleteQuestion()

    var body: some View {
        Form {
            Section {
                if tags.isEmpty {
                    Text(String(localized: "settings.tags.empty.where",
                                defaultValue: "No tags yet. Tags are the labels you apply to research notes and documents as you read — create one here, or from any note."))
                        .foregroundStyle(.secondary)
                        .font(.callout)
                } else {
                    let orderedIDs = orderedTags.map(\.id)
                    ForEach(orderedTags) { tag in
                        Button {
                            editingTag = tag
                        } label: {
                            HStack {
                                SettingsNavRow(label: tag.name, detail: counts.tag(tag.id).summary)
                                Spacer(minLength: 8)
                                Image(systemName: "chevron.right")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        // Swipes stay as shortcuts — everything they do is also a row in the editor.
                        .swipesToDelete {
                            deleting.ask(.about(tag, tally: counts.tag(tag.id), in: modelContext), of: tag.id)
                        }
                        .asksToDelete(row: tag.id, $deleting) {
                            UserTagAdmin.deleteCascading(tag, context: modelContext,
                                                         pipeline: appState?.indexingPipeline)
                            counts = ResearchItemCounts.fetch(from: modelContext)
                        }
                        .swipeActions(edge: .leading, allowsFullSwipe: false) {
                            Button {
                                editingTag = tag
                            } label: {
                                Label(String(localized: "settings.tags.rename.swipe",
                                             defaultValue: "Edit"), systemImage: "pencil")
                            }
                            .tint(.accentColor)
                        }
                        // Move to Top / Up / Down (#1275): the way to set the order without a drag,
                        // and the only way VoiceOver can reach.
                        .listOrderMoveControls(for: tag.id, displayed: orderedIDs, list: .tags,
                                               in: modelContext, includesContextMenu: true)
                    }
                    .onMove { source, destination in
                        ListOrderPreferences.storeMove(of: orderedIDs, from: source, to: destination,
                                                       for: .tags, in: modelContext)
                    }
                }

                SettingsNewItemRow(label: String(localized: "settings.tags.new",
                                                 defaultValue: "New Tag…")) {
                    let tag = UserTag(name: String(localized: "settings.tags.new.default",
                                                   defaultValue: "New Tag"))
                    modelContext.insert(tag)
                    pendingNewTag = tag
                }
            } header: {
                Text(String(localized: "settings.tags.list.header", defaultValue: "Tags"))
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(String(localized: "settings.tags.list.footer.grammar",
                                defaultValue: "Your tags work in every project."))
                    Text(String(localized: "settings.tags.list.footer.order",
                                defaultValue: "This order is also the order of your tags in the note editor, the document tag picker, and Search."))
                }
            }
        }
        .drawnAnewForVoiceOver()
        #if os(iOS)
        // Edit mode is the LIST's, not a section's: set on the Section it flips the Reorder button
        // while UIKit never enters editing, so no drag handles appear (measured on iPad mini).
        .environment(\.editMode, $listEditMode)
        #endif
        .navigationTitle(String(localized: "settings.tags.title", defaultValue: "Tags"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // Kept while editing even if a merge or delete elsewhere leaves one tag, or the list
            // would be stuck in edit mode with no Done.
            if tags.count > 1 || listEditMode.isEditing {
                ToolbarItem(placement: .primaryAction) {
                    SettingsReorderButton(editMode: $listEditMode)
                }
            }
        }
        #endif
        .task { counts = ResearchItemCounts.fetch(from: modelContext) }
        .sheet(item: $editingTag) { tag in
            TagEditorView(
                tag: tag,
                tally: counts.tag(tag.id),
                peerTagCount: tags.count,
                onMergeRequested: { source in mergingTag = source },
                onDeleted: { counts = ResearchItemCounts.fetch(from: modelContext) }
            )
        }
        .sheet(item: $pendingNewTag) { tag in
            // A new tag opens straight into the editor so it can be named; Merge and Delete are
            // hidden, because neither makes sense before it has been named or used.
            TagEditorView(tag: tag)
        }
        .sheet(item: $mergingTag) { sourceTag in
            MergeTagSheet(
                sourceTag: sourceTag,
                allTags: orderedTags.filter { $0.id != sourceTag.id },
                onMerge: { targetTag in
                    UserTagAdmin.merge(sourceTag, into: targetTag, context: modelContext,
                                       pipeline: appState?.indexingPipeline)
                    mergingTag = nil
                    counts = ResearchItemCounts.fetch(from: modelContext)
                }
            )
        }
    }
}

#if os(iOS)
// MARK: - ProjectHomeReadingHost

/// Project Home pushed from Settings ▸ Projects, reading its documents inside the Settings tab.
///
/// The Research tab's and the project picker's Project Home sheets already read in their own stacks
/// through `ProjectHomeView.onOpenInSheet` (#553 / O-3). The Settings push was the one presenter that
/// passed nothing, so its leads and recent documents handed off to the Browse tab and the reader left
/// Settings. This is that presenter's stack: a state-driven push, since the Settings stack is
/// path-less and navigates with destination links. See `InPlaceDocumentReader`.
///
/// Version history:
///   1.0 — 2026-09-11: initial implementation
private struct ProjectHomeReadingHost: View {
    /// The project whose home this is.
    let projectId: UUID
    /// The documents the reader opened from Project Home, while they are open.
    @State private var readingChain: [DocumentBrowserEntry] = []

    var body: some View {
        ProjectHomeView(projectId: projectId, onOpenInSheet: { readingChain = [$0] })
            .inPlaceReader($readingChain)
    }
}
#endif

// MARK: - WorkingCorporaRow

/// What the row that opens Working Corpora, under Projects, says of them.
enum WorkingCorporaRow {

    /// "3 corpora", or "3 corpora · 1 not fully indexed": a corpus with nothing indexed is one of those (L174; until then a
    /// bare number, and "partly indexed").
    static func detail(count: Int, notFullyIndexed: Int) -> String {
        let corpora = CountCopy.phrase(count,
                                       one: String(localized: "settings.corpora.detail.one", defaultValue: "%@ corpus"),
                                       many: String(localized: "settings.corpora.detail.many", defaultValue: "%@ corpora"))
        guard notFullyIndexed > 0 else { return corpora }
        return corpora + " · " + String(format: String(localized: "settings.corpora.detail.notFullyIndexed %@",
                                                       defaultValue: "%@ not fully indexed"), notFullyIndexed.formatted())
    }
}

// MARK: - ProjectsSettingsView

/// iOS Settings → Research → Projects — the hub for the research trio (S-3b).
///
/// ## Shape
/// Context first, admin second, siblings last:
///
/// 1. **Active Project** + **Project Home**, pinned as their own group. Switching context is the
///    thing a reader does most often here and it is not destructive; keeping it away from rename,
///    merge and delete means a mis-tap can't be expensive.
/// 2. **Projects** — one row each, stating what is filed under it, opening the editor. "New
///    Project…" ends the list.
/// 3. **Related** — Tags and Volume Scopes, with their counts. The three lists share one grammar,
///    so the two siblings are reachable from the one a reader lands on.
///
/// Rename, merge and delete used to be a tap, a long-press and a swipe respectively, explained by a
/// footer. They are now rows in `ProjectEditorView`; the swipes remain as shortcuts.
///
/// Version history:
///   1.0 — Session 153: initial implementation (closes the iOS delete/merge gap)
///   1.1 — #377 Phase 5 follow-up: New Project toolbar button (iOS project creation)
///   1.2 — S-3b: row → editor, counts on rows, "New Project…" ends the list, Related group
///   1.3 — #1275: the reader's own order, set here by drag in Reorder mode or by Move to Top / Up /
///          Down, and shared by the Active Project picker
///   1.4 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
///   1.5 — L174 (the owner's answer 788): the swipe's Delete asks first, with the words of the project's own page
private struct ProjectsSettingsView: View {

    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Project.name) private var projects: [Project]
    @Query(sort: \UserTag.name) private var tags: [UserTag]
    @Query(sort: \CustomVolumeScope.name) private var scopes: [CustomVolumeScope]
    @Query(sort: \WorkingCorpus.name) private var workingCorpora: [WorkingCorpus]
    /// The preferences record carrying the reader's own project order (#1275). Observed, so the
    /// Active Project picker and the list re-render when the order changes anywhere.
    @Query(sort: \SyncedPreferences.createdAt) private var preferences: [SyncedPreferences]
    #if os(iOS)
    /// Reorder mode, bound on the whole Form for the reason `UserTagsView` gives. Only the project rows
    /// carry `onMove`, so only they show a handle. While it is on, Project Home and the Related links
    /// are dimmed until Done; the Active Project picker stays usable (measured on iPad mini).
    @State private var listEditMode: EditMode = .inactive
    #endif

    /// The projects in the reader's own order over the alphabetical baseline (#1275). The Active
    /// Project picker and the list both read it, so the two never disagree.
    private var orderedProjects: [Project] {
        ListOrderPreferences.apply(projects,
                                   order: ListOrderPreferences.order(for: .projects, in: preferences),
                                   id: \.id)
    }

    /// The project open in the editor sheet.
    @State private var editingProject: Project? = nil
    /// The project whose merge picker is presented.
    @State private var mergingProject: Project? = nil
    /// Presents `ProjectEditorView` in create mode.
    @State private var showEditor = false
    /// How much is filed under each project, fetched once per appearance rather than per row.
    @State private var counts: ResearchItemCounts = .empty
    /// The question the swipe's Delete asks, and of which project (L174).
    @State private var deleting = RowDeleteQuestion()

    var body: some View {
        Form {
            // 1. Context — the non-destructive half, pinned above the admin list.
            Section {
                Picker(selection: Binding(get: { appState.activeProjectId },
                                          set: { appState.activeProjectId = $0 })) {
                    Text(String(localized: "settings.projects.active.global",
                                defaultValue: "Global Context")).tag(UUID?.none)
                    ForEach(orderedProjects) { project in
                        Text(project.name).tag(UUID?.some(project.id))
                    }
                } label: {
                    Label(String(localized: "settings.projects.active.label",
                                 defaultValue: "Active Project"),
                          systemImage: appState.activeProjectId == nil ? "globe" : "folder")
                }

                if let pid = appState.activeProjectId, projects.contains(where: { $0.id == pid }) {
                    NavigationLink {
                        #if os(iOS)
                        // Reads a lead or recent document inside the Settings stack (2026-09-11) —
                        // it used to hand off to Browse, leaving the reader in another tab.
                        ProjectHomeReadingHost(projectId: pid)
                        #else
                        ProjectHomeView(projectId: pid)
                        #endif
                    } label: {
                        Label(String(localized: "settings.projects.home",
                                     defaultValue: "Project Home"),
                              systemImage: "square.grid.2x2")
                    }
                }
            } footer: {
                Text(String(localized: "settings.projects.active.footer",
                            defaultValue: "The app files your new notes, collections, Archives Visits, summaries, and history under the active project. Your lists still show everything, whichever project is active. In Global Context, new work belongs to no project."))
            }

            // 2. The list itself.
            Section {
                if projects.isEmpty {
                    Text(String(localized: "settings.projects.empty.where",
                                defaultValue: "No projects yet. A project gathers the notes, collections, Archives Visits, summaries, and history of one line of research."))
                        .foregroundStyle(.secondary)
                        .font(.callout)
                } else {
                    let orderedIDs = orderedProjects.map(\.id)
                    ForEach(orderedProjects) { project in
                        Button {
                            editingProject = project
                        } label: {
                            HStack {
                                SettingsNavRow(label: project.name, detail: rowDetail(project))
                                Spacer(minLength: 8)
                                Image(systemName: "chevron.right")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                            }
                            // Without this the row is only tappable where its glyphs are — the
                            // whole row has to be the target, or the grammar is a lie.
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .swipesToDelete {
                            deleting.ask(.project(named: project.name), of: project.id)
                        }
                        .asksToDelete(row: project.id, $deleting) {
                            ProjectAdminService.delete(project, context: modelContext, appState: appState)
                            counts = ResearchItemCounts.fetch(from: modelContext)
                        }
                        .swipeActions(edge: .leading, allowsFullSwipe: false) {
                            Button {
                                editingProject = project
                            } label: {
                                Label(String(localized: "settings.projects.rename.swipe",
                                             defaultValue: "Edit"), systemImage: "pencil")
                            }
                            .tint(.accentColor)
                        }
                        // Move to Top / Up / Down (#1275): the way to set the order without a drag,
                        // and the only way VoiceOver can reach.
                        .listOrderMoveControls(for: project.id, displayed: orderedIDs, list: .projects,
                                               in: modelContext, includesContextMenu: true)
                    }
                    .onMove { source, destination in
                        ListOrderPreferences.storeMove(of: orderedIDs, from: source, to: destination,
                                                       for: .projects, in: modelContext)
                    }
                }

                SettingsNewItemRow(label: String(localized: "settings.projects.new",
                                                 defaultValue: "New Project…")) {
                    showEditor = true
                }
            } header: {
                Text(String(localized: "settings.projects.list.header", defaultValue: "All Projects"))
            } footer: {
                Text(String(localized: "settings.projects.list.footer.order",
                            defaultValue: "This order is also the order of the Active Project picker, the project switcher, and the note editor’s project list."))
            }

            // 3. The two lists that share this grammar.
            Section {
                NavigationLink {
                    UserTagsView()
                } label: {
                    SettingsNavRow(label: String(localized: "settings.pane.tags", defaultValue: "Tags"),
                                   systemImage: "tag",
                                   detail: tagsDetail)
                }
                NavigationLink {
                    CustomScopesView()
                } label: {
                    SettingsNavRow(label: String(localized: "settings.pane.scopes",
                                                 defaultValue: "Volume Scopes"),
                                   systemImage: "square.stack.3d.up",
                                   detail: scopesDetail)
                }
                NavigationLink {
                    WorkingCorporaView()
                } label: {
                    SettingsNavRow(label: String(localized: "settings.pane.workingCorpora",
                                                 defaultValue: "Working Corpora"),
                                   systemImage: "tray.full",
                                   detail: workingCorporaDetail)
                }
            } header: {
                Text(String(localized: "settings.projects.related.header", defaultValue: "Related"))
            } footer: {
                Text(String(localized: "settings.projects.related.footer",
                            defaultValue: "Open Tags to rename, merge, or delete a tag. Open Volume Scopes to edit or delete a scope — scopes cannot be merged."))
            }
        }
        .drawnAnewForVoiceOver()
        #if os(iOS)
        // Edit mode is the LIST's, not a section's — see UserTagsView. Only the project rows carry
        // `onMove`, so they are the only rows that show a handle.
        .environment(\.editMode, $listEditMode)
        #endif
        .navigationTitle(String(localized: "settings.projects.title", defaultValue: "Projects"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // Kept while editing even if a merge or delete elsewhere leaves one project, or the list
            // would be stuck in edit mode with no Done.
            if projects.count > 1 || listEditMode.isEditing {
                ToolbarItem(placement: .primaryAction) {
                    SettingsReorderButton(editMode: $listEditMode)
                }
            }
        }
        #endif
        .task { counts = ResearchItemCounts.fetch(from: modelContext) }
        .sheet(isPresented: $showEditor) {
            // Create mode. Re-inject AppState: ProjectEditorView reads it for the #377 Phase-5
            // second-project nudge signal, and a sheet doesn't reliably inherit it.
            ProjectEditorView(projectToEdit: nil,
                              onSaved: { counts = ResearchItemCounts.fetch(from: modelContext) })
                .environment(appState)
        }
        .sheet(item: $editingProject) { project in
            ProjectEditorView(
                projectToEdit: project,
                onSaved: { counts = ResearchItemCounts.fetch(from: modelContext) },
                onMergeRequested: { source in mergingProject = source },
                onDeleted: { counts = ResearchItemCounts.fetch(from: modelContext) },
                peerProjectCount: projects.count
            )
            .environment(appState)
        }
        .sheet(item: $mergingProject) { sourceProject in
            MergeProjectSheet(
                sourceProject: sourceProject,
                allProjects: orderedProjects.filter { $0.id != sourceProject.id },
                onMerge: { targetProject in
                    ProjectAdminService.merge(sourceProject, into: targetProject,
                                              context: modelContext, appState: appState)
                    mergingProject = nil
                    counts = ResearchItemCounts.fetch(from: modelContext)
                }
            )
        }
    }

    // MARK: - Row detail

    /// "12 notes · 3 collections · active" — what is filed under the project, and whether it is the
    /// one currently scoping the app.
    private func rowDetail(_ project: Project) -> String {
        var line = counts.project(project.id).summary
        if appState.activeProjectId == project.id {
            line += " · " + String(localized: "settings.projects.row.active", defaultValue: "active")
        }
        if let question = project.researchQuestion, !question.isEmpty {
            line += "\n" + question
        }
        return line
    }

    private var tagsDetail: String {
        tags.isEmpty
            ? String(localized: "settings.projects.related.tags.none", defaultValue: "None yet")
            : (CountCopy.phrase(tags.count,
                                one: String(localized: "settings.projects.related.tags.one",
                                            defaultValue: "1 tag"),
                                many: String(localized: "settings.projects.related.tags.many",
                                             defaultValue: "%@ tags")))
    }

    /// The corpora row's detail: how many, and how many this device cannot fully reach.
    private var workingCorporaDetail: String {
        guard !workingCorpora.isEmpty else {
            return String(localized: "settings.projects.related.scopes.none", defaultValue: "None yet")
        }
        let resolver = WorkingCorpusResolver(indexedVolumeIds: appState.indexedVolumeIds)
        let partial = workingCorpora.filter { !resolver.resolve($0).isComplete }.count
        return WorkingCorporaRow.detail(count: workingCorpora.count, notFullyIndexed: partial)
    }

    private var scopesDetail: String {
        guard !scopes.isEmpty else {
            return String(localized: "settings.projects.related.scopes.none", defaultValue: "None yet")
        }
        let unindexed = scopes.filter {
            CustomScopeResolver.indexedResolution(memberVolumeIds: $0.volumeIds,
                                                  indexed: appState.indexedVolumeIds)
                == .noIndexedMembers
        }.count
        let base = CountCopy.phrase(scopes.count,
                                    one: String(localized: "settings.projects.related.scopes.one",
                                                defaultValue: "1 scope"),
                                    many: String(localized: "settings.projects.related.scopes.many",
                                                 defaultValue: "%@ scopes"))
        guard unindexed > 0 else { return base }
        return base + " · " + String(format: String(
            localized: "settings.projects.related.scopes.unindexed %lld",
            defaultValue: "%lld not yet indexed"), Int64(unindexed))
    }
}

// MARK: - MergeTagSheet

struct MergeTagSheet: View {
    let sourceTag: UserTag
    let allTags: [UserTag]
    let onMerge: (UserTag) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var selectedTagId: UUID? = nil

    /// What the merge does to the tag's uses and then to the tag, whose name the reader gave: the period after it goes
    /// inside its quotation mark, and isn't doubled after a name that ends in one (L174).
    nonisolated static func explanation(merging name: String) -> String {
        SemanticMapPlateScope.insideQuotes(String(
            localized: "settings.tags.merge.explanation",
            defaultValue: "The app switches every note, document, and saved search that uses “\(name)” to the tag you choose. Then it deletes “\(name)”."))
    }

    @ViewBuilder
    private func mergeTagRow(tag: UserTag) -> some View {
        let isSelected: Bool = selectedTagId == tag.id
        HStack {
            Text(tag.name)
            Spacer()
            if isSelected {
                Image(systemName: "checkmark")
                    .foregroundStyle(Color.accentColor)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { selectedTagId = tag.id }
        .accessibilityLabel(tag.name)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }

    var body: some View {
        #if os(macOS)
        macBody
        #else
        iOSBody
        #endif
    }

    // MARK: - macOS body

    #if os(macOS)
    /// macOS-native layout: title row + tag list + explanation + Cancel/Merge button bar.
    /// `SettingsView` can be presented on macOS (it has a `#if !os(iOS)` dismiss environment),
    /// so this sheet must render correctly on both platforms.
    private var macBody: some View {
        VStack(spacing: 0) {
            Text(String(localized: "settings.tags.merge.title", defaultValue: "Merge Tag"))
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 10)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(String(localized: "settings.tags.merge.source.header",
                                defaultValue: "Merge “\(sourceTag.name)” into:"))
                        .font(.callout.weight(.medium))

                    ForEach(allTags) { tag in
                        mergeTagRow(tag: tag)
                    }

                    Divider()

                    Text(Self.explanation(merging: sourceTag.name))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                .padding(16)
            }

            Divider()

            HStack {
                Button(String(localized: "settings.tags.merge.cancel",
                              defaultValue: "Cancel")) {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Spacer()

                Button(String(localized: "settings.tags.merge.confirm",
                              defaultValue: "Merge")) {
                    if let id = selectedTagId,
                       let target = allTags.first(where: { $0.id == id }) {
                        onMerge(target)
                    }
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
                .disabled(selectedTagId == nil)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
        .frame(minWidth: 380, minHeight: 260)
    }
    #endif

    // MARK: - iOS body

    #if os(iOS)
    private var iOSBody: some View {
        NavigationStack {
            Form {
                Section(String(localized: "settings.tags.merge.source.header",
                               defaultValue: "Merge “\(sourceTag.name)” into:")) {
                    ForEach(allTags) { tag in
                        mergeTagRow(tag: tag)
                    }
                }

                Text(Self.explanation(merging: sourceTag.name))
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .navigationTitle(String(localized: "settings.tags.merge.title",
                                    defaultValue: "Merge Tag"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "settings.tags.merge.cancel",
                                  defaultValue: "Cancel")) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "settings.tags.merge.confirm",
                                  defaultValue: "Merge")) {
                        if let id = selectedTagId,
                           let target = allTags.first(where: { $0.id == id }) {
                            onMerge(target)
                        }
                    }
                    .disabled(selectedTagId == nil)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
    #endif
}

// MARK: - SummarizationPromptsSettingsView

/// iOS Settings → Research → Summarization (S-3d).
///
/// ## Availability first, receipt last
/// The pane answers two questions without anyone keeping a progress screen open: *can it work?* —
/// the Apple Intelligence row at the top — and *did it work?* — the Last run row at the bottom.
/// Between them sit the prompts, which are the pane's one job.
///
/// The batch-run form used to live here, embedded below the prompt lists and (on this platform)
/// nested inside another `Section`, which is malformed. It is now a door: "New Batch Run…" opens
/// `BatchRunSheet`. The pane stopped having two jobs, and a running batch's progress ticks stopped
/// re-rendering the prompt list.
///
/// Version history:
///   1.0 — Session 20: initial implementation
///   1.1 — S-3d: availability row, run form moves to a sheet, per-prompt counts come from a
///          one-shot `PromptSummaryTally` rather than a per-row scan of every summary
///   1.2 — 2026-10-09: #1590 — the New Prompt sheet is presented from an item
///          (`NewPromptRequest`) that carries the copy Use as Template or Duplicate made, where a
///          Bool beside a sibling `@State` opened the first one of a visit blank
///   1.3 — L174 (the owner's answer 788): a prompt's swipe to Delete asks first. It was `.onDelete`, where one long
///          swipe deleted a prompt with no question and no undo
private struct SummarizationPromptsSettingsView: View {

    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SummarizationPrompt.createdAt) private var allPrompts: [SummarizationPrompt]

    /// Non-nil when editing an existing user prompt.
    @State private var editingPrompt: SummarizationPrompt? = nil
    /// The New Prompt sheet's item: non-nil while it is up, carrying the copy "Use as Template"
    /// (standard prompts) or "Duplicate" (user prompts) made, or no copy for New Prompt… (#1590).
    @State private var newPromptRequest: NewPromptRequest? = nil
    /// Controls the batch-run sheet.
    @State private var showRunSheet = false
    /// Per-prompt summary counts, tallied once per appearance rather than per row.
    @State private var tally: PromptSummaryTally = .empty
    /// The question the swipe's Delete asks, and of which prompt (L174).
    @State private var deleting = RowDeleteQuestion()

    var body: some View {
        Form {
            availabilitySection
            promptsSection
            generateSection
        }
        .drawnAnewForVoiceOver()
        .navigationTitle(String(localized: "settings.pane.summarization",
                                defaultValue: "Summarization"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .task { tally = SummarizationPaneTally.fetch(from: modelContext) }
        .sheet(item: $editingPrompt, onDismiss: refreshTally) { prompt in
            PromptEditorView(promptToEdit: prompt)
        }
        // #1590: the copy rides in the item. As a sibling `@State` beside a Bool it reached the
        // sheet as it stood before the tap, and the first Use as Template opened a blank prompt.
        .sheet(item: $newPromptRequest, onDismiss: refreshTally) { request in
            PromptEditorView(initialTemplate: request.template)
        }
        .sheet(isPresented: $showRunSheet, onDismiss: refreshTally) {
            BatchRunSheet().environment(appState)
        }
    }

    private func refreshTally() {
        tally = SummarizationPaneTally.fetch(from: modelContext)
    }

    // MARK: - Availability

    @ViewBuilder
    private var availabilitySection: some View {
        Section {
            if AppleIntelligenceProvider.shared.isAvailable {
                SettingsStatusRow(
                    label: String(localized: "settings.summarization.availability.label",
                                  defaultValue: "Apple Intelligence"),
                    detail: String(localized: "settings.summarization.availability.ready",
                                   defaultValue: "Ready. Apple Intelligence writes summaries on this device."),
                    state: .ok
                )
            } else {
                // L20 (#1920, HCD-5): why, where turning it on or waiting would do.
                SettingsStatusRow(
                    label: String(localized: "settings.summarization.availability.label",
                                  defaultValue: "Apple Intelligence"),
                    detail: AppleIntelligenceAvailability.current.unavailableSentence(
                        notEligible: String(localized: "settings.summarization.availability.unavailable",
                                            defaultValue: "Not available on this device. You can still edit your prompts, and use them on a device that has Apple Intelligence once they sync."),
                        consequence: String(localized: "settings.summarization.availability.unavailable.prompts",
                                            defaultValue: "You can still edit your prompts, and use them on a device that has Apple Intelligence once they sync.")),
                    state: .warning
                )
            }
        }
    }

    // MARK: - Prompts

    @ViewBuilder
    private var promptsSection: some View {
        let standard = allPrompts.filter { $0.isStandard }
        let user = allPrompts.filter { !$0.isStandard }

        if !standard.isEmpty {
            Section {
                ForEach(standard) { prompt in
                    HStack {
                        SettingsNavRow(label: prompt.name, detail: tally.rowSummary(for: prompt.id))
                        Spacer(minLength: 8)
                        Button {
                            newPromptRequest = NewPromptRequest(template: templateFrom(prompt))
                        } label: {
                            Text(String(localized: "settings.summarization.useAsTemplate",
                                        defaultValue: "Use as Template"))
                                .font(.caption)
                        }
                        .buttonStyle(.borderless)
                        .accessibilityLabel(
                            String(localized: "settings.summarization.useAsTemplate.a11y",
                                   defaultValue: "Use \(prompt.name) as a template for a new prompt")
                        )
                    }
                }
            } header: {
                Text(String(localized: "settings.summarization.standard.header",
                            defaultValue: "Standard Prompts"))
            } footer: {
                Text(String(localized: "settings.summarization.standard.footer",
                            defaultValue: "The prompts the app ships with. They can’t be edited — start from one with Use as Template."))
            }
        }

        Section {
            if user.isEmpty {
                Text(String(localized: "settings.summarization.user.empty.where",
                            defaultValue: "No prompts of your own yet. Prompts you create appear here and sync to your other devices via iCloud."))
                    .foregroundStyle(.secondary)
                    .font(.callout)
            } else {
                ForEach(user) { prompt in
                    Button {
                        editingPrompt = prompt
                    } label: {
                        HStack {
                            SettingsNavRow(label: prompt.name,
                                           detail: tally.rowSummary(for: prompt.id))
                            Spacer(minLength: 8)
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    // Swipes stay as shortcuts; everything they do is also reachable from the row.
                    .swipeActions(edge: .leading, allowsFullSwipe: false) {
                        Button {
                            newPromptRequest = NewPromptRequest(template: templateFrom(prompt))
                        } label: {
                            Label(String(localized: "settings.summarization.duplicate",
                                         defaultValue: "Duplicate"),
                                  systemImage: "doc.on.doc")
                        }
                        .tint(.accentColor)
                    }
                    .swipesToDelete {
                        deleting.ask(.prompt(named: prompt.name, summaries: tally.count(for: prompt.id)),
                                     of: prompt.id)
                    }
                    .asksToDelete(row: prompt.id, $deleting) {
                        modelContext.delete(prompt)
                        refreshTally()
                    }
                }
            }

            SettingsNewItemRow(label: String(localized: "settings.summarization.newPrompt",
                                             defaultValue: "New Prompt…")) {
                newPromptRequest = NewPromptRequest(template: nil)
            }
        } header: {
            Text(String(localized: "settings.summarization.user.header",
                        defaultValue: "Your Prompts"))
        }
    }

    // MARK: - Generate

    @ViewBuilder
    private var generateSection: some View {
        let runState = appState.backgroundSummarizationProgress.state
        Section {
            Button {
                showRunSheet = true
            } label: {
                SettingsNavRow(
                    label: String(localized: "settings.summarization.newRun",
                                  defaultValue: "New Batch Run…"),
                    systemImage: "sparkles",
                    detail: String(localized: "settings.summarization.newRun.detail",
                                   defaultValue: "Scope, prompt, and progress.")
                )
            }
            .buttonStyle(.plain)

            SettingsNavRow(
                label: String(localized: "settings.summarization.generated",
                              defaultValue: "Generated so far"),
                value: tally.documentSummaries.formatted()
            )

            SettingsStatusRow(
                label: String(localized: "settings.summarization.lastRun",
                              defaultValue: "Last run"),
                detail: BatchRunReceipt.text(for: runState),
                state: BatchRunReceipt.isFailure(runState)
                    ? .error
                    : (BatchRunReceipt.isCancelled(runState) ? .warning : .ok)
            )
        } header: {
            Text(String(localized: "settings.summarization.generate.header",
                        defaultValue: "Generate"))
        } footer: {
            Text(headnoteFooter)
        }
    }

    /// The count's caveat. Headnote drafts are `GeneratedSummary` rows too but are excluded from
    /// every summary query in the app, so the figure above counts document summaries only — and
    /// says so when there are drafts that would otherwise appear to be missing from it.
    private var headnoteFooter: String {
        let base = String(localized: "settings.summarization.generate.footer",
                          defaultValue: "Runs continue after you leave the app if “Continue in the background” is on in New Batch Run. The switch applies to every run.")
        guard tally.headnoteDrafts > 0 else { return base }
        let drafts = PromptSummaryTally.headnoteDraftsNote(tally.headnoteDrafts)
        return base + " " + drafts
    }

    // MARK: - Helpers

    /// Builds a `PromptTemplate` value from any `SummarizationPrompt` for use-as-template flows.
    private func templateFrom(_ prompt: SummarizationPrompt) -> PromptTemplate {
        let fields: [StructuredSummarySchema.Field]
        if case .structured(let schema) = prompt.responseFormat {
            fields = schema.fields
        } else {
            fields = []
        }
        return PromptTemplate(
            id: UUID(),
            name: String(localized: "settings.summarization.copyOf",
                         defaultValue: "Copy of \(prompt.name)"),
            promptText: prompt.promptText,
            fields: fields
        )
    }
}

// MARK: - EraseEverythingView

/// The last rung of the recovery ladder, on its own screen with two confirmations (S-4b).
///
/// The two lighter repairs — Fix iCloud Sync and Reset This Device — moved onto the Data & Recovery
/// door itself, where a reader scanning for the smallest thing that might help meets them first.
/// This one is deliberately further away: it is the only one that destroys work.
///
/// Version history:
///   1.0 — Session 24: initial implementation as `ResetView`, all three rungs
///   1.1 — S-4b: reduced to the full erase; the two non-destructive rungs live on the door
///   1.2 — Wave R-5: the warning names the research trail. `performReset` has deleted it since
///          R-2a, but the copy still listed only notes/projects/tags/collections/highlights/
///          summaries, so the screen under-stated its own reach. New key (`…warning.trail`)
///   1.3 — R-5 P3b-1: `performReset` clears `document_revisions` — the one site that may
///   1.4 — L174 (the owner's answers 794 and 815): both questions hang on the button; the queries kept in Corpus Analytics
///          go too; and while the app can't use iCloud it says what the erase can't reach
///   1.5 — 2026-12-31 (row L195): the list of what goes names the lists of citations exported, which History keeps too
struct EraseEverythingView: View {

    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext

    @State private var showFirstConfirmation  = false
    @State private var showSecondConfirmation = false
    @State private var isResetting = false

    var body: some View {
        Form {
            Section {
                // New key for Wave R-5 (`…warning.trail`). R-2a extended `performReset` below to
                // delete the whole research trail, and this list — the screen's entire account of
                // what is about to go — was not updated with it. A destructive action that
                // under-states its reach is the same fault the wave exists to fix, one screen
                // over. Rewriting `settings.erase.warning` in place would be a silent collision:
                // no String Catalog ships.
                // #746 supersedes `…warning.trail`: that key was itself written because the
                // list under-stated its reach after Wave R-2a, and the audit then found five more
                // synced types the screen never mentioned because the code never deleted them.
                // New key rather than an in-place edit, for the same reason R-5 minted the last
                // one — no String Catalog ships, so rewriting a key in place is a silent
                // collision. The retention is stated too: a promise with an unlisted exception is
                // the fault this screen keeps repeating.
                // Archive Visits Phase 2 supersedes `…warning.inventory` in turn: the reset now
                // reaches archive visit plans, and a destructive screen that under-states its
                // reach is this screen's recurring fault — so the list is extended and, per the
                // standing rule, the key is minted anew rather than rewritten in place.
                // W-4 (#279) supersedes `…inventory.visits` the same way: the reset now deletes
                // document-classification corrections too. L47 supersedes `…inventory.corrections`:
                // the reset now deletes the collection templates the reader saved. L174 (the owner's answer
                // 815) supersedes `…inventory.templates`: it now takes the queries the reader saved in Corpus
                // Analytics, names the prompts they wrote and the keys it keeps, and says what it can't reach
                // while the app can't use iCloud. The words are in `inventory(reachesICloud:)`.
                Text(Self.inventory(reachesICloud: reachesICloud))
                    .foregroundStyle(.secondary)
            } header: {
                Text(String(localized: "settings.erase.header", defaultValue: "What This Removes"))
            }

            Section {
                Button(role: .destructive) {
                    showFirstConfirmation = true
                } label: {
                    if isResetting {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text(String(localized: "settings.erase.working", defaultValue: "Erasing…"))
                        }
                    } else {
                        Text(String(localized: "settings.erase.button",
                                    defaultValue: "Erase Everything…"))
                    }
                }
                .disabled(isResetting)
                // Both on the button, so that each question's arrow points at it on an iPhone and an iPad (L174, answer 794).
                .confirmationDialog(
                    String(localized: "settings.erase.confirm1.title",
                           defaultValue: "Erase everything?"),
                    isPresented: $showFirstConfirmation,
                    titleVisibility: .visible
                ) {
                    Button(String(localized: "settings.erase.confirm1.proceed",
                                  defaultValue: "Continue"), role: .destructive) {
                        showSecondConfirmation = true
                    }
                    Button(String(localized: "settings.connections.cancel", defaultValue: "Cancel"),
                           role: .cancel) {}
                } message: {
                    Text(Self.firstQuestion(reachesICloud: reachesICloud))
                }
                .confirmationDialog(
                    String(localized: "settings.erase.confirm2.title",
                           defaultValue: "This cannot be undone"),
                    isPresented: $showSecondConfirmation,
                    titleVisibility: .visible
                ) {
                    Button(String(localized: "settings.erase.confirm2.proceed",
                                  defaultValue: "Erase Everything"), role: .destructive) {
                        performReset()
                    }
                    Button(String(localized: "settings.connections.cancel", defaultValue: "Cancel"),
                           role: .cancel) {}
                } message: {
                    Text(String(localized: "settings.erase.confirm2.message",
                                defaultValue: "Export your research data first if you might want it back."))
                }

            } footer: {
                Text(String(localized: "settings.erase.footer",
                            defaultValue: "The app asks you twice. Afterwards it goes back to its welcome."))
            }
        }
        #if os(macOS)
        .formStyle(.grouped)
        #endif
        .navigationTitle(String(localized: "settings.dataRecovery.erase",
                                defaultValue: "Erase Everything…"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    // MARK: - What it takes, in words

    /// Whether erasing here reaches iCloud now, and through it the reader's other devices.
    private var reachesICloud: Bool { Self.reachesICloud(appState.iCloudStatusSummary) }

    /// Whether an erase reaches iCloud in `status` (L174, the owner's answer 815).
    ///
    /// It can't while the app can't use the account, nor when it couldn't open the research that syncs and opened a
    /// separate set in its place. The system takes the synced research off a device whose iCloud is off for the app, and
    /// brings all of it back once iCloud is on again (`Planning/iCloud-Sync-Switch-Assessment-2026-11-28.md`, section 7,
    /// measured on an iPhone), so an erase then has nothing of iCloud's to delete.
    nonisolated static func reachesICloud(_ status: ICloudStatusSummary) -> Bool {
        switch status {
        case .localOnly, .accountUnavailable: false
        case .zoneMissing, .stopped, .failed, .syncing, .succeeded, .idle: true
        }
    }

    /// The screen's whole account of what is about to go, and of what stays.
    nonisolated static func inventory(reachesICloud: Bool) -> String {
        let elsewhere = reachesICloud
            ? String(localized: "settings.erase.warning.otherDevices",
                     defaultValue: "Erasing your data here will erase it from your other devices too.")
            : String(localized: "settings.erase.warning.otherDevices.unreachable",
                     defaultValue: "The app can’t use iCloud on this device, so what’s in iCloud and on your other devices stays for now. It can come back here once the app can use iCloud again.")
        return String(format: String(localized: "settings.erase.warning.inventory.v2 %@",
                                     defaultValue: "This deletes every volume on this device and the search index. It deletes all of your research notes, projects, tags, collections, highlights, and AI-generated summaries. It also deletes your saved searches, saved Corpus Analytics queries, working corpora, custom volume scopes, Archives Visits, project leads, collection templates, the summarization prompts you wrote, and any person-identity or document-classification corrections you have made. It deletes your whole research trail as well: every document you opened, every search you ran, and every collection and list of citations you exported. %@ Your app preferences are kept, and so are your NARA and Zotero keys. This cannot be undone."),
                      elsewhere)
    }

    /// The first of the two questions.
    nonisolated static func firstQuestion(reachesICloud: Bool) -> String {
        reachesICloud
            ? String(localized: "settings.erase.confirm1.message",
                     defaultValue: "Everything listed above will be deleted from this device and from iCloud.")
            : String(localized: "settings.erase.confirm1.message.unreachable",
                     defaultValue: "This deletes the volumes and research you see in the app. What’s in iCloud and on your other devices stays for now.")
    }

    private func performReset() {
        isResetting = true
        Task {
            var isResearchErased = true
            // Delete downloaded volumes and clear the search index.
            var left = await ResetService.resetLocalData(appState: appState) { index in
                // R-5 P3b-1 (design Q-9 rider): the change records go too — HERE and nowhere else.
                // `resetLocalData` is also "Reset This Device", which promises the annotations
                // return; only Erase Everything erases what the records describe.
                try? await index?.clearDocumentRevisions()
                // Delete every SwiftData type `ResetInventory.erased` names, in its order —
                // dependents before the records they reference, because this sequence is not
                // transactional (an interrupted reset should leave a harmless orphaned child, not
                // a dangling reference to a deleted parent). The list moved out of this function
                // in #746: spelled out inline it fell behind `frusModelTypes` twice, most
                // recently leaving five CloudKit-synced user-data types alive under a screen that
                // promises the app "returns to onboarding as if newly installed".
                // `ResetInventoryTests` fails the moment a new `@Model` is enrolled without a
                // decision recorded here.
                do {
                    // A delete of a whole type takes what's in the store. A record made a moment ago and not saved yet
                    // outlived it, and was saved after it (measured, row L198).
                    ResetInventory.settle(modelContext)
                    for modelType in ResetInventory.erased {
                        try modelContext.delete(model: modelType)
                        // Counted, since a delete that didn't work says nothing (row L198). It stops there, as it does for an
                        // error, so that no record goes before the ones that name it.
                        guard try ResetInventory.isGone(modelType, from: modelContext) else { throw ResetInventory.StillThere() }
                    }
                } catch {
                    FailureWords.note(error, "Erasing the reader’s research")
                    isResearchErased = false
                }
            }
            if !isResearchErased { left.insert(.research) }
            await MainActor.run {
                // The queries saved and recently run in Corpus Analytics are the reader's work too, kept in this
                // device's settings, which the inventory above doesn't reach (L174).
                appState.clearAnalyticsQueries(AnalyticsQueryLists.List.allCases)
                appState.activeProjectId = nil
                appState.hasCompletedOnboarding = false
                appState.hasFinishedOnboardingWithoutVolumes = false
                // Over the welcome on every device. An iPhone and an iPad have left this page by now, and an error kept on it
                // went with it until row L198 (issue 2357).
                appState.resetShortfall = ResetShortfall(.eraseEverything, left: left)
                isResetting = false
            }

            #if DEBUG
            print("[Settings] App reset complete")
            #endif
        }
    }
}

// MARK: - SyncSettingsSection

/// The iCloud Sync section — the device-local master switch for cross-device settings sync.
///
/// One declaration, two hosts (S-5b): a section of the iOS Settings root, and the whole of the
/// macOS Sync pane. Before this the two kept private copies of the same four sentences and had
/// already drifted — the Mac said "shares those settings", iOS "shares the settings above", and
/// `Docs/EditableContent.md` claimed all three keys were a "single edit point" when they were
/// not. `leading` lets iOS put its sync-status row inside the same section; macOS shows status
/// in the main window's status bar and passes nothing.
///
/// Version history:
///   1.0 — S-5b: extracted from `SettingsView` so `SettingsSyncPane` could be deleted
struct SyncSettingsSection<Leading: View>: View {

    /// Rows shown above the toggle — the iOS sync-status cell, or nothing.
    @ViewBuilder var leading: Leading

    /// Whether to draw the "iCloud Sync" section header. False on the macOS pane, where the
    /// window already carries that title and a header would stutter it.
    var showsHeader: Bool = true

    @AppStorage(SettingsSyncCoordinator.enabledKey) private var syncSettingsEnabled = false
    @Environment(AppState.self) private var appState

    var body: some View {
        if showsHeader {
            Section {
                rows
            } header: {
                Text(String(localized: "settings.section.icloud", defaultValue: "iCloud Sync"))
            } footer: {
                footerText
            }
        } else {
            Section {
                rows
            } footer: {
                footerText
            }
        }
    }

    @ViewBuilder
    private var rows: some View {
        Group {
            leading
            Toggle(isOn: $syncSettingsEnabled) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "settings.sync.toggle",
                                defaultValue: "Sync Settings Across Devices"))
                    Text(String(localized: "settings.sync.toggle.detail",
                                defaultValue: "Word Cloud’s filters, thresholds, and hidden words; your citation style; how documents open; and Log Research Sessions."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .disabled(!appState.cloudKitSyncEnabled)
            .onChange(of: syncSettingsEnabled) { _, newValue in
                appState.settingsSync?.handleEnabledChange(newValue)
            }
            if !appState.cloudKitSyncEnabled {
                Text(String(localized: "settings.sync.unavailable",
                            defaultValue: "The app couldn’t open your iCloud data when it started, so you can’t turn this on now. Quit the app and open it again."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var footerText: Text {
        Text(String(localized: "settings.sync.footer",
                    defaultValue: "Your research syncs through iCloud whether this is on or off. The switch is only for the settings above. When you turn it on, this device takes any settings already in iCloud, and shares its own changes with your other devices that have it on."))
    }
}

extension SyncSettingsSection where Leading == EmptyView {
    /// The section with no leading rows — the macOS pane, which gets its sync status from the
    /// main window's status bar rather than repeating it here.
    init(showsHeader: Bool = true) {
        self.init(leading: { EmptyView() }, showsHeader: showsHeader)
    }
}

#if os(macOS)
/// The macOS Settings → iCloud Sync pane: the shared section, in a Form of its own.
///
/// Version history:
///   1.0 — S-5b: replaces the hand-rolled `SettingsSyncPane`
struct SyncSettingsView: View {
    var body: some View {
        Form {
            SyncSettingsSection(showsHeader: false)
        }
        .formStyle(.grouped)
        .navigationTitle(String(localized: "settings.pane.sync", defaultValue: "iCloud Sync"))
        .frame(maxWidth: .infinity)
        .scrollIndicators(.visible)
    }
}
#endif

// MARK: - DisplaySettingsView

/// The Display pane — text size, chart colors, citation style, and reading defaults.
///
/// Shared by both platforms since S-5b. macOS had a parallel `SettingsDisplayPane` that had
/// drifted from this one in section order and in three footer sentences; it is gone. The
/// controls a platform doesn't have (edge-tap page turn) stay behind their own fence, and the
/// one sentence that is genuinely macOS-only — the citation popover — is a separate key rather
/// than the same key with two texts, which would be a silent collision.
///
/// Version history:
///   1.0 — Session 26: iOS Display settings
///   1.1 — S-5b: shared with macOS; `SettingsDisplayPane` deleted
///   1.2 — #1665: Reading Width, beside Document Text Size
///   1.3 — 2026-12-31 (row L201, the owner's answer 1096): the note under Document Text Size says that a document's text grows
///         with iOS's own text size too, and at the text sizes for accessibility an iPhone's note on the page's edges says that
///         a bar turns the page there
struct DisplaySettingsView: View {
    @AppStorage("frus.display.textSize") private var textSize: TextSizePreference = .medium
    @AppStorage(SettingsKeys.readingWidth) private var readingWidth: ReadingWidth = .standard
    @AppStorage(SettingsKeys.citationStyle) private var citationStyle: CitationStyle = .historyAtState
    @AppStorage(SettingsKeys.defaultDocumentMode) private var defaultDocumentMode: DefaultDocumentMode = .rememberLast
    @AppStorage(ChartSeriesPalette.storageKey) private var chartSeriesCount = ChartSeriesPalette.defaultCount
    #if os(iOS)
    @AppStorage(SettingsKeys.edgeTapNavigationEnabled) private var edgeTapNavigationEnabled = true
    #endif

    /// Set once the reset has run, so the button reads as having done something.
    ///
    /// Deliberately view state and not persisted: it acknowledges *this* tap. A tip that has been
    /// re-armed and not yet re-seen is not a state Settings should keep describing on the next
    /// visit, and the honest confirmation is the tip itself reappearing.
    @State private var didResetTips = false

    /// Re-arms every discovery tip. See ``DiscoveryTipRegistry/resetAll()``.
    private func resetDiscoveryTips() {
        didResetTips = true
        Task { await DiscoveryTipRegistry.resetAll() }
    }

    /// Whether this is an iPhone. The "Open Documents In" default is offered only where passive
    /// Research mode is usable — the iPad/Mac side panel. On iPhone the rail is a user-triggered
    /// bottom sheet (#404), so a "Research" default would have nothing to act on; the picker is
    /// hidden there and the mode setting simply doesn't apply.
    private var isPhone: Bool {
        #if os(iOS)
        UIDevice.current.userInterfaceIdiom == .phone
        #else
        false
        #endif
    }

    /// iOS's text size, at whose sizes for accessibility an iPhone held upright turns the page by a bar and not by its edges.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// What sets the size of a document's text: this choice, and on iPhone and iPad iOS's own text size under it (L201, the
    /// owner's answers 1090 and 1096). A Mac's own size reaches only the apps that its Settings list.
    private var textSizeFooter: String {
        let choice = String(localized: "settings.display.textSize.footer",
                            defaultValue: "Changes the size of a document’s text, its headings and footnotes included.")
        #if os(iOS)
        return choice + " " + String(localized: "settings.display.textSize.footer.system",
                                     defaultValue: "The text also grows with the text size you’ve set in iOS’s Settings.")
        #else
        return choice
        #endif
    }

    /// What each Reading Width step gives on this device's ladder (#1665): the mean characters a
    /// line `ReadingWidth` records, at Medium text.
    private var readingWidthFooter: String {
        switch ReadingWidth.currentLadder {
        case .phone:
            return String(localized: "settings.display.readingWidth.footer.phone",
                          defaultValue: "How long a document’s lines may grow: about 63 characters at Narrow, 77 at Standard, and 100 at Wide, at Medium text. In portrait the screen is narrower than all three.")
        case .wide:
            return String(localized: "settings.display.readingWidth.footer.wide",
                          defaultValue: "How long a document’s lines may grow: about 77 characters at Narrow, 100 at Standard, and 145 at Wide, at Medium text. A narrower window, or the Research rail beside the document, makes them shorter.")
        }
    }

    var body: some View {
        Form {
            Section {
                Picker(String(localized: "settings.display.textSize.label",
                              defaultValue: "Document Text Size"),
                       selection: $textSize) {
                    ForEach(TextSizePreference.allCases) { size in
                        Text(size.label).tag(size)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityLabel(
                    String(localized: "settings.display.textSize.a11y",
                           defaultValue: "Document text size")
                )
            } header: {
                Text(String(localized: "settings.display.textSize.header",
                            defaultValue: "Text Size"))
            } footer: {
                Text(textSizeFooter)
            }

            Section {
                Picker(String(localized: "settings.display.readingWidth.label",
                              defaultValue: "Reading Width"),
                       selection: $readingWidth) {
                    ForEach(ReadingWidth.allCases) { width in
                        Text(width.label).tag(width)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityLabel(
                    String(localized: "settings.display.readingWidth.a11y",
                           defaultValue: "Document reading width")
                )
            } header: {
                Text(String(localized: "settings.display.readingWidth.header",
                            defaultValue: "Reading Width"))
            } footer: {
                Text(readingWidthFooter)
            }

            // #1756: the setting counts a chart's colors, the gray "Other volumes" among them once the
            // volumes outnumber them (`ChartSeriesPalette`). It said volumes, so its default of 8 read
            // as eight volumes beside the seven the charts name.
            Section {
                Stepper(value: $chartSeriesCount, in: ChartSeriesPalette.range) {
                    Text(String(format: String(localized: "settings.display.chartColors.value.v2 %lld",
                                               defaultValue: "Colors per chart: %lld"),
                                Int64(chartSeriesCount)))
                }
            } header: {
                Text(String(localized: "settings.display.chartColors.header",
                            defaultValue: "Chart Colors"))
            } footer: {
                Text(String(localized: "settings.display.chartColors.footer.v2",
                            defaultValue: "How many colors the Chronology and Corpus Analytics charts use for their volumes. When more volumes contribute than there are colors, the last color is a gray “Other volumes” holding the rest, so a chart names one volume fewer than its colors. To change it for one chart, use Colors per chart in that chart’s menu."))
            }

            Section {
                Picker(String(localized: "settings.display.citationStyle.label",
                              defaultValue: "Citation Style"),
                       selection: $citationStyle) {
                    ForEach(CitationStyle.allCases) { style in
                        Text(style.displayName).tag(style)
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
                .accessibilityLabel(
                    String(localized: "settings.display.citationStyle.a11y",
                           defaultValue: "Citation style")
                )
            } header: {
                Text(String(localized: "settings.display.citationStyle.header",
                            defaultValue: "Citations"))
            } footer: {
                // The citation popover is a macOS surface (`CitationPopoverView`), so only the
                // Mac footer may promise it. Same key with two texts would be the silent
                // collision the localized-key lesson warns about.
                #if os(macOS)
                Text(String(localized: "settings.display.citationStyle.footer.mac",
                            defaultValue: "Used when you copy or share a citation. Cite, in the Research rail, opens with it and lets you compare the others. New collections start with it too, and each can choose its own."))
                #else
                Text(String(localized: "settings.display.citationStyle.footer",
                            defaultValue: "Used when you copy or share a citation. New collections start with it too, and each can choose its own."))
                #endif
            }

            Section {
                // #404: the "Open Documents In" default applies only where passive Research mode is
                // usable — the iPad/Mac side panel. On iPhone the rail is a user-triggered bottom
                // sheet, so a Research default would have no effect; the picker is hidden there.
                if !isPhone {
                    Picker(String(localized: "settings.display.defaultMode.label",
                                  defaultValue: "Open Documents In"),
                           selection: $defaultDocumentMode) {
                        ForEach(DefaultDocumentMode.allCases) { mode in
                            Text(mode.label).tag(mode)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                    .accessibilityLabel(
                        String(localized: "settings.display.defaultMode.a11y",
                               defaultValue: "Default document mode")
                    )
                }

                #if os(iOS)
                Toggle(
                    String(localized: "settings.display.edgeTapNavigation.label",
                           defaultValue: "Edge-Tap Page Turn"),
                    isOn: $edgeTapNavigationEnabled
                )
                .accessibilityHint(
                    String(localized: "settings.display.edgeTapNavigation.a11y",
                           defaultValue: "When on, tapping near the left or right edge of a document opens the previous or next one — available whenever the Research rail is closed")
                )
                #endif
            } header: {
                Text(String(localized: "settings.display.reading.header",
                            defaultValue: "Reading"))
            } footer: {
                if isPhone {
                    let usual = String(localized: "settings.display.reading.footer.iphone",
                                       defaultValue: "The Research rail opens as a bottom sheet from the toolbar’s Research button. It never opens on its own, so it cannot cover a document you only meant to read. Edge-Tap Page Turn moves you between documents while the rail is closed.")
                    // The page's edges turn nothing there while the iPhone is upright (L201, the owner's answers 1092 and 1096).
                    Text(dynamicTypeSize.isAccessibilitySize
                         ? usual + " " + String(localized: "settings.display.reading.footer.iphone.bar",
                                                defaultValue: "At your text size, with the iPhone upright, the bar under the text does that instead.")
                         : usual)
                } else {
                    Text(String(localized: "settings.display.reading.footer",
                                defaultValue: "“Remember Last” reopens documents in the mode you used last, Read or Research. Research mode shows the Research rail in a side panel beside the document. Read mode hides the rail so you can just read. The rail toggle inside a document always wins for that document."))
                }
            }

            Section {
                Button {
                    resetDiscoveryTips()
                } label: {
                    Label(String(localized: "settings.display.tips.reset",
                                 defaultValue: "Show Tips Again"),
                          systemImage: "lightbulb")
                }
                .disabled(didResetTips)
                #if os(macOS)
                .buttonStyle(.link)
                #endif
                if didResetTips {
                    Text(String(localized: "settings.display.tips.reset.done",
                                defaultValue: "Tips will appear again as you reach the controls they point at."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text(String(localized: "settings.display.tips.header", defaultValue: "Discovery Tips"))
            } footer: {
                // Each platform's own: the page-turn edges and the ways to read a result set have no tip on the Mac (L174).
                #if os(macOS)
                Text(String(localized: "settings.display.tips.footer.mac",
                            defaultValue: "Tips point out controls that are easy to miss, such as the rows in Search’s Facets and the reference list in the cross-reference graph. A tip stops appearing once you use its control, close it, or have seen it three times. This brings them all back."))
                #else
                Text(String(localized: "settings.display.tips.footer",
                            defaultValue: "Tips point out controls that are easy to miss, such as the page-turn edges and the ways to read a result set. A tip stops appearing once you use its control, close it, or have seen it three times. This brings them all back."))
                #endif
            }
        }
        #if os(macOS)
        .formStyle(.grouped)
        #endif
        .navigationTitle(String(localized: "settings.display.title", defaultValue: "Display"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        #if os(macOS)
        // maxWidth only — Session 67 removed `maxHeight: .infinity` here because it stops the
        // NavigationSplitView detail column from bounding the Form's own scroll view.
        .frame(maxWidth: .infinity)
        .scrollIndicators(.visible)
        #endif
    }
}

// MARK: - SearchDefaultsView

/// The Search pane — default scope, default document type, and result-preview length.
///
/// Shared by both platforms since S-5b. The macOS `SettingsSearchPane` it replaces carried a
/// footer that told Mac readers to override these "per-session in the Search sheet" — macOS has
/// a Search *window* with a Filters panel, so that sentence had been wrong on the Mac since the
/// window shipped. One view, one true sentence.
///
/// Version history:
///   1.0 — Session 26: iOS search defaults
///   1.1 — S-5b: shared with macOS; `SettingsSearchPane` deleted
///   1.2 — 2026-12-21 (row L169, the owner's answer 728): a mark that follows a quotation goes inside its closing
///         quotation mark
///   1.3 — 2026-12-23 (row L170, the owner's answers 822 and 832): the default document type has Search's three names, and
///         the section says what *Documents Only* leaves out
struct SearchDefaultsView: View {
    @AppStorage(SearchDefaults.scopeDocumentsKey) private var scopeDocuments    = true
    @AppStorage(SearchDefaults.scopeNotesKey)     private var scopeNotes        = true
    @AppStorage(SearchDefaults.scopeSummariesKey) private var scopeSummaries    = true
    @AppStorage(SearchDefaults.typeFilterKey)     private var defaultTypeFilter = "all"
    @AppStorage(SearchDefaults.snippetLineCountKey) private var snippetLineCount = SearchDefaults.defaultSnippetLineCount
    /// Presents the classification-corrections manager (#279 / W-4).
    @State private var showClassificationCorrections = false

    /// Whether `scope` is the only search scope still enabled.
    ///
    /// Its toggle is then disabled: with all three off, `SearchService.makeMatchExpressions`
    /// renders no expression for either table and throws `FTS5Error.emptyQuery`, so every search
    /// would fail rather than return an honest empty result. Guarding the last one keeps the
    /// setting in a state the search path can actually execute.
    private func isOnlyEnabledScope(_ scope: Bool) -> Bool {
        scope && [scopeDocuments, scopeNotes, scopeSummaries].filter { $0 }.count == 1
    }

    var body: some View {
        Form {
            Section(header: Text(String(localized: "settings.search.scope.header",
                                        defaultValue: "Default Search Scope")),
                    footer: Text(String(localized: "settings.search.scope.footer",
                                        defaultValue: "Search starts with these, and at least one stays on. You can change them in its filters. If Search is already open, it keeps the settings it has until you change them there. Meaning search ignores them and covers only the documents."))) {
                Toggle(String(localized: "settings.search.scope.documents",
                              defaultValue: "Documents"),
                       isOn: $scopeDocuments)
                .disabled(isOnlyEnabledScope(scopeDocuments))
                .accessibilityLabel(
                    String(localized: "settings.search.scope.documents.a11y",
                           defaultValue: "Search FRUS document text by default")
                )
                Text(String(localized: "settings.search.scope.documents.detail",
                            defaultValue: "Search indexed FRUS document text."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Toggle(String(localized: "settings.search.scope.notes",
                              defaultValue: "Research Notes"),
                       isOn: $scopeNotes)
                .disabled(isOnlyEnabledScope(scopeNotes))
                .accessibilityLabel(
                    String(localized: "settings.search.scope.notes.a11y",
                           defaultValue: "Search your research notes by default")
                )
                Text(String(localized: "settings.search.scope.notes.detail",
                            defaultValue: "Find documents by the words in your notes on them."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Toggle(String(localized: "settings.search.scope.summaries",
                              defaultValue: "AI Summaries"),
                       isOn: $scopeSummaries)
                .disabled(isOnlyEnabledScope(scopeSummaries))
                .accessibilityLabel(
                    String(localized: "settings.search.scope.summaries.a11y",
                           defaultValue: "Search AI summaries by default")
                )
                Text(String(localized: "settings.search.scope.summaries.detail",
                            defaultValue: "Find documents by the words in their AI summaries."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            // The three names Search has, and what the second leaves out (the owner's answers 822 and 832).
            Section {
                Picker(String(localized: "settings.search.typeFilter.label",
                              defaultValue: "Default type filter"),
                       selection: $defaultTypeFilter) {
                    ForEach([DocumentTypeFilter.all, .documentsOnly, .editorialNotesOnly], id: \.self) { choice in
                        Text(choice.settingsName).tag(choice.rawValue)
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
                .accessibilityLabel(
                    String(localized: "settings.search.typeFilter.a11y",
                           defaultValue: "Default document type filter")
                )
            } header: {
                Text(String(localized: "settings.search.typeFilter.header",
                            defaultValue: "Default Document Type"))
            } footer: {
                Text(DocumentTypeFilter.documentsOnlySettingsNote)
            }

            Section {
                Button {
                    showClassificationCorrections = true
                } label: {
                    Text(String(localized: "settings.search.classificationCorrections",
                                defaultValue: "Classification Corrections…"))
                }
            } footer: {
                Text(String(localized: "settings.search.classificationCorrections.footer",
                            defaultValue: "The documents you’ve reclassified as editorial notes, and the editorial notes you’ve reclassified as documents. Search’s filters, badges, counts, and exports follow your corrections. The charts in the FRUS Research Guide don’t."))
            }

            Section {
                Picker(String(localized: "settings.search.snippet.label",
                              defaultValue: "Preview length"),
                       selection: $snippetLineCount) {
                    ForEach(1...10, id: \.self) { n in
                        Text(SearchDefaults.snippetLinesLabel(n)).tag(n)
                    }
                }
            } header: {
                Text(String(localized: "settings.search.snippet.header", defaultValue: "Result Preview"))
            } footer: {
                Text(String(localized: "settings.search.snippet.footer",
                            defaultValue: "How many lines of a document’s text each search result shows. Search and Add Documents can each use a different number."))
            }
        }
        #if os(macOS)
        .formStyle(.grouped)
        #endif
        .sheet(isPresented: $showClassificationCorrections) {
            ClassificationCorrectionsSheet()
        }
        // "Search", not "Search Defaults" — S-0 renamed the row that leads here, and a
        // destination whose title disagrees with the row that opened it reads as a wrong turn.
        .navigationTitle(String(localized: "settings.search.title", defaultValue: "Search"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        #if os(macOS)
        .frame(maxWidth: .infinity)
        .scrollIndicators(.visible)
        #endif
    }
}

// MARK: - Shared Helpers

/// Formats a byte count using `ByteCountFormatter` with adaptive style.
func formattedBytes(_ bytes: Int) -> String {
    let formatter = ByteCountFormatter()
    formatter.allowedUnits = [.useKB, .useMB, .useGB]
    formatter.countStyle = .file
    return formatter.string(fromByteCount: Int64(bytes))
}

// MARK: - SettingsKeys

enum SettingsKeys {
    /// The page the Mac's Settings were last open on, a `SettingsPane` raw value (row L196, #2424). This Mac's own, as its
    /// windows' places are.
    static let macSettingsPane = "frus.settings.macPane"

    /// Settings ▸ Display's Reading Width (#1665), a `ReadingWidth` raw value. Device-local, as
    /// Document Text Size (`frus.display.textSize`) is, and NOT on `SyncedPreferences`: a stored
    /// property on a mirrored `@Model` would need a Production deploy (the #488 gate), and a width
    /// suited to one device's screen is not another's.
    static let readingWidth = "frus.display.readingWidth"

    /// The global find-related axis tuning, as an `AxisWeights` raw string.
    ///
    /// Device-local by nature and NOT on `SyncedPreferences`: a ranking tuning is edited in the
    /// feature and re-ranks what is on screen, and a stored property on a mirrored `@Model` would
    /// need a Production deploy before shipping (the #488 gate).
    ///
    /// **Absent means "unconfigured", and that is load-bearing** — `ProjectLeadsService`
    /// .effectiveWeights overlays the current defaults onto whatever is stored, so an axis missing
    /// from the string inherits its default rather than an implicit 0. Reset therefore REMOVES this
    /// key rather than writing defaults into it (#1021, #1029).
    static let relatedAxisWeights = "frus.related.weights"

    /// UserDefaults key for the maximum simultaneous volume downloads.
    /// Written by the Downloads settings (both platforms), read at boot by
    /// `FRUSExplorerApp` and applied live via `DownloadManager.setConcurrencyLimit`.
    static let concurrentDownloadLimit = "frus.concurrentDownloadLimit"
    /// How many documents a bulk-summarization run works on at once (#560). Distinct from
    /// ``concurrentDownloadLimit``, which is downloads — reusing that key would make one slider
    /// silently move the other.
    static let summarizationConcurrencyLimit = "frus.summarization.concurrencyLimit"

    /// UserDefaults key for the persisted citation style (history.state.gov /
    /// Chicago / Turabian). Read via `CitationStyle.current`; drives
    /// `DocumentViewModel.formattedCitation` and friends, the iOS
    /// `CitationSheetView`, and the macOS citation popover's initial selection.
    static let citationStyle = "frus.citation.style"

    /// UserDefaults key (Bool, default `true`) controlling whether volume
    /// downloads may use cellular data. Read by `DownloadManager.processQueue()`
    /// and applied per-request via `URLRequest.allowsCellularAccess` — changing
    /// it only affects downloads started afterwards, not transfers already
    /// handed to the background session. iOS only; surfaced in the iOS
    /// Downloads settings "Settings" section (Session 154).
    static let allowCellularDownloads = "frus.downloads.allowCellular"

    /// UserDefaults key (Bool, default `true`) controlling whether a volume's semantic-vector
    /// shard is fetched automatically when the volume downloads, and on demand when a semantic
    /// surface first wants it.
    ///
    /// **Device-local by nature, and deliberately NOT on `SyncedPreferences`.** A download policy
    /// is about this device's storage and network — a phone on cellular and a Mac on ethernet want
    /// different answers — which is the same reasoning that keeps
    /// ``allowCellularDownloads`` local. It also keeps this off the CloudKit schema entirely: a
    /// stored property on a mirrored `@Model` would need a Production deploy before shipping
    /// (the #488 gate), and a preference about bytes on one disk has no business there.
    ///
    /// Read by `AppState.fetchSemanticShardIfNeeded(for:reason:)` and applied to the
    /// `.volumeDownloaded` reason ONLY — the ride-along this control names on screen.
    ///
    /// Two paths deliberately ignore it. The manual download, because pressing a button IS the
    /// consent this withholds. And an on-demand fetch from a semantic surface, because reaching one
    /// already required raising an experimental axis off its zero default — a finer and later
    /// consent that a coarser earlier setting should not overrule.
    static let autoDownloadSemanticShards = "frus.semantic.autoDownloadShards"

    /// UserDefaults key (Bool, default `true`) controlling whether the note editor edits its body
    /// as RICH text (#1275).
    ///
    /// Device-local rather than on `SyncedPreferences`, and the line is the same one
    /// ``autoDownloadSemanticShards`` draws: whether this Mac shows a formatting bar above a
    /// three-word note is a property of how the reader works on this device, not of the research.
    /// The note's CONTENT syncs either way — `ResearchNote.richText` is a mirrored property; this
    /// only decides which editor draws it here.
    static let noteEditorRichText = "frus.notes.editor.richText"

    /// UserDefaults key (Bool, default `true`) controlling whether the document
    /// reader's invisible leading/trailing edge-tap zones page through to the
    /// previous/next document while in Read mode. Read by
    /// `DocumentView.documentEdgeNavigationOverlay` (iOS only — macOS uses
    /// explicit prev/next chevron buttons instead). Surfaced in the "Reading"
    /// group of the iOS Display settings (Session 154).
    static let edgeTapNavigationEnabled = "frus.reading.edgeTapNavigation"

    /// UserDefaults key (`DefaultDocumentMode` raw value, default `"rememberLast"`)
    /// controlling which mode a document opens in: forced Read, forced Research,
    /// or remember the last choice (the pre-Session-154 behaviour, where
    /// `frus.document.researchPanel.visible` simply persists across documents).
    /// Applied once per document open by `DocumentView` (iOS) and
    /// `MacDocumentView` (macOS); the in-document Read/Research rail toggle
    /// still overrides live for that document. Surfaced in the
    /// "Reading" group of Display settings on both platforms (Session 154).
    static let defaultDocumentMode = "frus.reading.defaultMode"

    /// UserDefaults key (Bool, default `true`) controlling whether indexing
    /// progress requests a Live Activity (Dynamic Island / Lock Screen widget).
    /// Checked in `AppState.syncIndexingLiveActivity()` before
    /// `Activity<IndexingActivityAttributes>.request`; when off, any running
    /// activity is ended. iOS only; surfaced in the iOS Storage & Index
    /// settings, near the reindex controls (Session 154).
    static let liveActivityEnabled = "frus.indexing.liveActivityEnabled"
}

