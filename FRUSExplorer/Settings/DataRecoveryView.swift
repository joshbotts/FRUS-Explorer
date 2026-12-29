// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

// MARK: - DataRecoveryView

/// Settings → System → **Data & Recovery** — your data out, and your app back on its feet (S-4b).
///
/// ## What this replaces
/// Three root rows — "Research Data", "Sync Diagnostics", and "Reset App" — that were really one
/// subject seen from three angles: getting your work out of the app, finding out what the app
/// thinks is wrong, and putting it back together. With Connections (S-4a) this brings the System
/// group down to four rows.
///
/// ## The recovery ladder
/// The three repair actions were always ordered least- to most-destructive, but you had to read a
/// paragraph above each to learn which was which. Each rung now states **what survives** on the row
/// itself, before you tap: *nothing is deleted* → *volumes and index only* → its own screen with
/// two confirmations. A reader scanning for the smallest thing that might help finds it first.
///
/// Version history:
///   1.0 — S-4b: initial implementation
///   1.1 — Wave R-7: an **iCloud Schema** row in Diagnostics, beside the Sync Log, reporting
///          whether the CloudKit container has been taught about everything this build stores.
///          #488 shipped without that answer being available anywhere in the app.
///   1.2 — Wave R-6: the Sync Log row counts errors the app could not describe separately from
///          errors it could, so a `partialFailure` with no sub-errors no longer reads the same
///          as a fully diagnosed one.
///   1.3 — **Fix iCloud Sync now clears a store.** It matched files by the extension `sqlite`
///          while both stores are named `*.store`, so it had never once deleted anything — it
///          only returned the app to onboarding, which made the no-op look like a repair. The
///          work moved to ``PendingStoreReset``, performed at the next launch (the only moment
///          nothing holds the files open) against an explicit file list.
///   1.4 — #1531: while an upload has failed with none succeeding since, Fix iCloud Sync's row,
///          the ladder's footer and the confirmation warn that it would discard those changes.
///   1.5 — #1539: a read-only **Language Analysis** row in Diagnostics (``LanguageAnalysisRow``).
///   1.6 — #1608: under it, **Copy Language Analysis Record**, which copies what this session's
///          language check logged (``LanguageAnalysisRecordReport``).
///   1.7 — #1915 (L24): Import from JSON's file picker and its report (``ResearchImportSheet``),
///          opened by the row `DataExportSections` draws beside Export as JSON.
///   1.8 — L174 (the owner's answer 791): Fix iCloud Sync is off, and says why, where iCloud has nothing to download
///          (``FixICloudSync``), and the ladder's footer no longer calls it the rung that deletes nothing.
///   1.9 — L174 (the owner's answer 792): once it's asked for, the reader stays here and sees the message that says to
///          quit, where an iPhone and an iPad showed the welcome in its place; and until the app has been reopened, the
///          row says that it waits, with **Cancel Fix iCloud Sync** under it. The welcome comes after the reopening.
///   1.10 — L174 (the owner's answer 794): Fix iCloud Sync's and Reset This Device's questions hang on their buttons.
///   1.11 — L174 (the owner's answer 815): Erase Everything's row doesn't say "on every device" while the app can't use
///          iCloud, and Reset This Device's says what it keeps.
struct DataRecoveryView: View {

    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext

    @State private var syncSummary = SyncLogSummary()
    @State private var showSyncResetConfirmation = false
    @State private var showLocalResetConfirmation = false
    @State private var isResetting = false
    /// Shown after a sync reset is requested, because the work happens at the next launch and the
    /// user has to be told that nothing has visibly changed yet.
    @State private var showRelaunchNotice = false
    /// macOS presents the two sub-screens as sheets; iOS pushes.
    @State private var sheet: SubScreen? = nil
    /// Import from JSON's file picker, opened by `DataExportSections`' row (#1915).
    @State private var isPickingImportFile = false
    /// The picked file, which presents the import's report (`ResearchImportSheet`).
    @State private var importRequest: ResearchImportRequest?
    /// How many imports have closed, which prepares the export sections again.
    @State private var importGeneration = 0

    /// The screens this door leads to.
    enum SubScreen: String, Identifiable {
        case brokenReferences, syncLog, schemaStatus, semanticFeedback, eraseEverything
        var id: String { rawValue }
    }

    var body: some View {
        Form {
            DataExportSections(onImportJSON: { isPickingImportFile = true },
                               importGeneration: importGeneration)

            if BrokenRefsIndexStore.shared != nil {
                Section {
                    link(.brokenReferences,
                         label: String(localized: "settings.dataRecovery.reports.brokenRefs",
                                       defaultValue: "Broken Cross-References"),
                         detail: String(localized: "settings.dataRecovery.reports.brokenRefs.detail",
                                        defaultValue: "For the Office of the Historian"),
                         value: "CSV · JSON")
                } header: {
                    Text(String(localized: "settings.dataRecovery.reports.header",
                                defaultValue: "Reports"))
                }
            }

            Section {
                link(.syncLog,
                     label: String(localized: "settings.dataRecovery.syncLog",
                                   defaultValue: "Sync Log"),
                     detail: syncSummary.text())
                if appState.cloudKitSyncEnabled { schemaRow }
                // The semantic axis ships experimental because a quality gate was traded for
                // tester judgement; this is where that judgement is collected and exported.
                link(.semanticFeedback,
                     label: String(localized: "settings.dataRecovery.semanticFeedback",
                                   defaultValue: "Semantic Match Feedback"),
                     detail: String(
                        localized: "settings.dataRecovery.semanticFeedback.detail",
                        defaultValue: "Rate experimental semantic matches and export your verdicts"))
                LanguageAnalysisRow()
            } header: {
                Text(String(localized: "settings.dataRecovery.diagnostics.header",
                            defaultValue: "Diagnostics"))
            }

            recoverySection
        }
        #if os(macOS)
        .formStyle(.grouped)
        #endif
        .navigationTitle(String(localized: "settings.pane.dataRecovery",
                                defaultValue: "Data & Recovery"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .task { await loadSyncSummary() }
        // L174: the question may be open when the app learns that there is nothing to download. It closes, and the row
        // under it says why it's off.
        .onChange(of: fixSync) { _, now in
            if now != .offered { showSyncResetConfirmation = false }
        }
        // Import from JSON (#1915): the picker and the report hang here, on the one `Form`, never on
        // `DataExportSections`, whose sections would each repeat a presenter.
        .fileImporter(isPresented: $isPickingImportFile, allowedContentTypes: [.json]) { result in
            switch result {
            case .success(let url):
                importRequest = ResearchImportRequest(source: .file(url))
            case .failure(let error):
                FailureWords.note(error, "Choosing a file to import")
                importRequest = ResearchImportRequest(source: .problem)
            }
        }
        .sheet(item: $importRequest, onDismiss: { importGeneration += 1 }) { request in
            ResearchImportSheet(request: request)
        }
        #if os(macOS)
        .sheet(item: $sheet) { screen in
            VStack(spacing: 0) {
                subScreen(screen)
                Divider()
                HStack {
                    Spacer()
                    Button(String(localized: "settings.dataRecovery.done", defaultValue: "Done")) {
                        sheet = nil
                        Task { await loadSyncSummary() }
                    }
                    .keyboardShortcut(.cancelAction)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
            }
            .frame(minWidth: 520, minHeight: 460)
        }
        #endif
        // The reset is performed at the next launch, before any store is opened — the only moment
        // no connection is holding the files. Without this the button would appear to do nothing.
        .alert(String(localized: "settings.dataRecovery.fixSync.relaunch.title",
                      defaultValue: "Quit and Reopen to Finish"),
               isPresented: $showRelaunchNotice) {
            Button(String(localized: "settings.dataRecovery.fixSync.relaunch.ok",
                          defaultValue: "OK"), role: .cancel) {}
        } message: {
            Text(Self.relaunchMessage(on: .current))
        }
    }

    // MARK: - iCloud schema (Wave R-7)

    /// The schema-deploy state, beside the Sync Log because it explains the class of sync failure
    /// the log records but cannot name (#488).
    ///
    /// ## Who this is for
    /// A developer or a tester, which is why it lives in **Diagnostics** and not on a screen a
    /// researcher passes through. An undeployed schema is a release-process failure, so it gets no
    /// alert, no badge, no red — a researcher who wanders in should find a fact, not an alarm. It
    /// is nonetheless shown rather than hidden, because on the one build where this mattered the
    /// user-visible symptom was silent: sync simply stopped working, with nothing anywhere saying
    /// why.
    ///
    /// The row is present in **both** states. "Everything deployed" is the answer a tester needs
    /// when they are asked whether the schema is the problem, and a row that only ever appears
    /// when something is wrong cannot be checked in advance — or screenshotted for a bug report.
    ///
    /// Hidden entirely when CloudKit is off for this session: with a local-only store the deploy
    /// state is not a fact about anything the user can observe.
    @ViewBuilder
    private var schemaRow: some View {
        if CloudKitSchemaInventory.isProductionSchemaCurrent {
            link(.schemaStatus,
                 label: String(localized: "settings.dataRecovery.schema",
                               defaultValue: "iCloud Schema"),
                 detail: String(localized: "settings.dataRecovery.schema.detail.current",
                                defaultValue: "Published \(CloudKitSchemaInventory.deployedDay()), and matches this version of the app"),
                 value: String(localized: "settings.dataRecovery.schema.value.current",
                               defaultValue: "Up to date"))
        } else {
            let pending = CloudKitSchemaInventory.identifiersAwaitingDeploy.count
            link(.schemaStatus,
                 label: String(localized: "settings.dataRecovery.schema",
                               defaultValue: "iCloud Schema"),
                 detail: pending == 1
                     ? String(localized: "settings.dataRecovery.schema.detail.pending.one",
                              defaultValue: "One addition in this version is not published yet")
                     : String(localized: "settings.dataRecovery.schema.detail.pending",
                              defaultValue: "\(pending) additions in this version are not published yet"),
                 value: String(localized: "settings.dataRecovery.schema.value.pending",
                               defaultValue: "Update pending"))
        }
    }

    // MARK: - Recovery ladder

    @ViewBuilder
    private var recoverySection: some View {
        Section {
            if fixSync == .waiting {
                // Asked for, and not carried out until the app is reopened (L174, answer 792). A row and not a dimmed
                // button, since it's the one thing the reader has to do.
                fixSyncRow
                Button(String(localized: "settings.dataRecovery.fixSync.cancelRequest",
                              defaultValue: "Cancel Fix iCloud Sync")) {
                    appState.cancelFixICloudSync()
                }
            } else {
                Button {
                    showSyncResetConfirmation = true
                } label: {
                    fixSyncRow
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(isResetting || fixSync != .offered)
                // On the button, as the one below is: on an iPhone and an iPad the question's arrow points at the view that
                // carries it, and on the page it pointed at whatever stood in the middle (L174, the owner's answer 794).
                .confirmationDialog(
                    String(localized: "settings.dataRecovery.fixSync.title",
                           defaultValue: "Re-download everything from iCloud?"),
                    isPresented: $showSyncResetConfirmation,
                    titleVisibility: .visible
                ) {
                    Button(String(localized: "settings.dataRecovery.fixSync.confirm",
                                  defaultValue: "Fix iCloud Sync"), role: .destructive) {
                        performSyncReset()
                    }
                    Button(String(localized: "settings.connections.cancel", defaultValue: "Cancel"),
                           role: .cancel) {}
                } message: {
                    Text(Self.fixSyncMessage(unrecovered: appState.unrecoveredExport))
                }
            }

            Button {
                showLocalResetConfirmation = true
            } label: {
                SettingsNavRow(
                    label: String(localized: "settings.dataRecovery.resetDevice",
                                  defaultValue: "Reset This Device"),
                    systemImage: "internaldrive",
                    detail: String(localized: "settings.dataRecovery.resetDevice.detail",
                                   defaultValue: "Removes your volumes and the search index, and keeps your research")
                )
                .foregroundStyle(.red)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(isResetting)
            .confirmationDialog(
                String(localized: "settings.dataRecovery.resetDevice.title",
                       defaultValue: "Remove volumes and the index from this device?"),
                isPresented: $showLocalResetConfirmation,
                titleVisibility: .visible
            ) {
                Button(String(localized: "settings.dataRecovery.resetDevice.confirm",
                              defaultValue: "Reset This Device"), role: .destructive) {
                    performLocalReset()
                }
                Button(String(localized: "settings.connections.cancel", defaultValue: "Cancel"),
                       role: .cancel) {}
            } message: {
                Text(String(localized: "settings.dataRecovery.resetDevice.message",
                            defaultValue: "Your notes, highlights, tags, collections, and projects stay on this device. You’ll need to download your volumes again, and to add again any that came from your own files. The app goes back to its welcome."))
            }

            link(.eraseEverything,
                 label: String(localized: "settings.dataRecovery.erase",
                               defaultValue: "Erase Everything…"),
                 detail: Self.eraseRowDetail(
                    reachesICloud: EraseEverythingView.reachesICloud(appState.iCloudStatusSummary)),
                 destructive: true)
        } header: {
            Text(String(localized: "settings.dataRecovery.recovery.header",
                        defaultValue: "Recovery"))
        } footer: {
            Text(Self.recoveryFooter(fixSync, unrecovered: appState.unrecoveredExport))
        }
    }

    /// What Fix iCloud Sync can do now, from the one iCloud status and whether it's waiting (L174, answers 791 and 792).
    /// Read from `AppState` on each pass, so the row turns off and on again as the app's own checks answer, and every
    /// open window says that it waits.
    private var fixSync: FixICloudSync {
        FixICloudSync(status: appState.iCloudStatusSummary, isWaiting: appState.isFixICloudSyncWaiting)
    }

    /// Fix iCloud Sync's name and line, inside its button or, while it waits, on its own.
    private var fixSyncRow: some View {
        SettingsNavRow(
            label: String(localized: "settings.dataRecovery.fixSync",
                          defaultValue: "Fix iCloud Sync"),
            systemImage: "arrow.triangle.2.circlepath.icloud",
            // Was "nothing is deleted", which was true only by accident: the action deleted
            // nothing at all. It clears this device's copy at the next launch, and the row
            // now says which of those two facts it means.
            detail: Self.fixSyncRowDetail(fixSync, unrecovered: appState.unrecoveredExport)
        )
    }

    // MARK: - Fix iCloud Sync while an upload is unrecovered (#1531)
    //
    // Fix iCloud Sync deletes this device's store and downloads iCloud's copy. Anything that has not
    // uploaded is in the store and nowhere else, so while an upload has failed with none succeeding
    // since, the action discards real work — in #1531, everything made on a Mac in the week its
    // uploads were refused. These three say so wherever the action is offered. Each reads
    // `AppState.unrecoveredExport` directly rather than the status summary, because a failure
    // begun in THIS launch puts the same changes at risk. Warn, not disable: the plan of record's
    // choice, since a reader may have a reason to discard (and the store may be what is broken).
    // Where iCloud has nothing to download the row is off instead, by answer 791 (L174): nobody has a
    // reason to clear what may be the only copy, and the row says which of the two it is.

    /// The Fix iCloud Sync confirmation: the standing message, after a warning when this device
    /// holds an upload that has not succeeded.
    static func fixSyncMessage(unrecovered: UnrecoveredExport?) -> String {
        let message = String(localized: "settings.dataRecovery.fixSync.message",
                             defaultValue: "This clears the local copy of your synced data and downloads it again. Nothing in iCloud is deleted, but unsynced local data could be lost. The app returns to onboarding while it restores. The clearing happens the next time the app starts, so quit and reopen it.")
        guard let unrecovered else { return message }
        let warning = String(format: String(
            localized: "settings.dataRecovery.fixSync.warning %@",
            defaultValue: "Warning: no upload from this device has succeeded since %@, so it holds changes that are not in iCloud yet. Fix iCloud Sync would discard them."),
            SyncStoppedCopy.since(unrecovered))
        return "\(warning)\n\n\(message)"
    }

    /// The devices whose message after Fix iCloud Sync differs, since each is quit in its own way.
    enum QuitDevice: CaseIterable {
        case iPhone, iPad, mac

        /// The one the app is running on.
        @MainActor static var current: QuitDevice {
            #if os(macOS)
            .mac
            #else
            UIDevice.current.userInterfaceIdiom == .pad ? .iPad : .iPhone
            #endif
        }
    }

    /// The message after Fix iCloud Sync: what the next launch does, that anything not in iCloud by then is lost, and on
    /// iPhone and iPad how to quit, since the App Switcher is the only way there (L174, answer 792). An iPad app with
    /// several windows quits when the last is swiped away.
    static func relaunchMessage(on device: QuitDevice) -> String {
        switch device {
        case .iPhone:
            return String(localized: "settings.dataRecovery.fixSync.relaunch.message.iPhone",
                          defaultValue: "Nothing has been deleted yet. The next time the app starts, it clears this device’s copy of your research and downloads iCloud’s. Anything that hasn’t reached iCloud by then is lost. To quit, open the App Switcher and swipe up on the app.")
        case .iPad:
            return String(localized: "settings.dataRecovery.fixSync.relaunch.message.iPad",
                          defaultValue: "Nothing has been deleted yet. The next time the app starts, it clears this device’s copy of your research and downloads iCloud’s. Anything that hasn’t reached iCloud by then is lost. To quit, open the App Switcher and swipe up on each of the app’s windows.")
        case .mac:
            return String(localized: "settings.dataRecovery.fixSync.relaunch.message.mac",
                          defaultValue: "Nothing has been deleted yet. The next time the app starts, it clears this device’s copy of your research and downloads iCloud’s. Anything that hasn’t reached iCloud by then is lost.")
        }
    }

    /// The Fix iCloud Sync row's line: that it waits, or why it's off, where either is so (L174); otherwise
    /// where the data comes from, or — while an upload is unrecovered — what the action would cost.
    static func fixSyncRowDetail(_ action: FixICloudSync, unrecovered: UnrecoveredExport?) -> String {
        switch action {
        case .waiting:
            return String(localized: "settings.dataRecovery.fixSync.detail.waiting",
                          defaultValue: "Quit the app and open it again to finish")
        case .offCopyMissing:
            return String(localized: "settings.dataRecovery.fixSync.detail.copyMissing",
                          defaultValue: "Off while the app can’t find your research in iCloud")
        case .offAccountUnavailable:
            return String(localized: "settings.dataRecovery.fixSync.detail.accountUnavailable",
                          defaultValue: "Off while the app can’t use your iCloud account")
        case .offered:
            break
        }
        guard unrecovered != nil else {
            return String(localized: "settings.dataRecovery.fixSync.detail",
                          defaultValue: "Re-download from iCloud at next launch")
        }
        return String(localized: "settings.dataRecovery.fixSync.detail.unrecovered",
                      defaultValue: "Would discard changes not yet in iCloud")
    }

    /// The recovery ladder's footer: which of the three to try, and what each would take.
    ///
    /// It leaves Fix iCloud Sync out while that row is off, since the row says why (L174). While an upload is
    /// unrecovered it opens with the changes the action would discard. It used to call Fix iCloud Sync "the one that
    /// deletes nothing", which the question behind that row contradicts.
    static func recoveryFooter(_ action: FixICloudSync, unrecovered: UnrecoveredExport?) -> String {
        guard action == .offered || action == .waiting else {
            return String(localized: "settings.dataRecovery.recovery.footer.nothingToDownload",
                          defaultValue: "Reset This Device keeps your research. Erase Everything deletes it.")
        }
        guard unrecovered != nil else {
            return String(localized: "settings.dataRecovery.recovery.footer",
                          defaultValue: "If sync is the problem, try Fix iCloud Sync first. It deletes nothing from iCloud, but changes this device hasn’t uploaded are lost. Reset This Device keeps your research. Erase Everything deletes it.")
        }
        return String(localized: "settings.dataRecovery.recovery.footer.unrecovered",
                      defaultValue: "This device has changes that haven’t reached iCloud, and Fix iCloud Sync would discard them. Reset This Device keeps your research. Erase Everything deletes it.")
    }

    /// The Erase Everything row's line: what it takes, and from where (L174, the owner's answer 815).
    ///
    /// - Parameter reachesICloud: `EraseEverythingView.reachesICloud(_:)`, which says when an erase can't.
    nonisolated static func eraseRowDetail(reachesICloud: Bool) -> String {
        reachesICloud
            ? String(localized: "settings.dataRecovery.erase.detail.trail",
                     defaultValue: "Every note, tag, collection, project, and recorded session, on every device")
            : String(localized: "settings.dataRecovery.erase.detail.unreachable",
                     defaultValue: "Every note, tag, collection, project, and recorded session in the app now")
    }

    // MARK: - Navigation

    /// One row that leads somewhere: a push on iOS, a sheet on macOS (a Settings window has no
    /// navigation chrome of its own).
    @ViewBuilder
    private func link(_ screen: SubScreen,
                      label: String,
                      detail: String,
                      value: String? = nil,
                      destructive: Bool = false) -> some View {
        #if os(macOS)
        Button {
            sheet = screen
        } label: {
            HStack {
                SettingsNavRow(label: label, detail: detail, value: value)
                    .foregroundStyle(destructive ? Color.red : Color.primary)
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        #else
        NavigationLink {
            subScreen(screen)
                .onDisappear { Task { await loadSyncSummary() } }
        } label: {
            SettingsNavRow(label: label, detail: detail, value: value)
                .foregroundStyle(destructive ? Color.red : Color.primary)
        }
        #endif
    }

    @ViewBuilder
    private func subScreen(_ screen: SubScreen) -> some View {
        switch screen {
        case .brokenReferences: BrokenReferencesReportView()
        case .syncLog:          SyncDiagnosticsView()
        case .schemaStatus:     SchemaDeployStatusView()
        case .semanticFeedback: SemanticFeedbackView()
        case .eraseEverything:  EraseEverythingView()
        }
    }

    // MARK: - State

    private func loadSyncSummary() async {
        let entries = await SyncDiagnosticsLog.shared.entries()
        syncSummary = SyncLogSummary.make(
            entries: entries.map {
                .init(timestamp: $0.timestamp,
                      hasError: $0.errorCode != nil,
                      // Wave R-6: an error the app could not describe is counted separately, so
                      // the row stops reading the same for a diagnosed and an undiagnosed failure.
                      isUndiagnosed: $0.isUndiagnosedFailure)
            })
    }

    // MARK: - Recovery actions

    /// Requests that the local SwiftData stores be cleared at the next launch, so the container
    /// re-downloads from CloudKit. Nothing in iCloud is deleted.
    ///
    /// ## Why this only sets a flag
    /// Two reasons, and the first is a bug this replaces. The previous implementation deleted, from
    /// two Application Support directories, every file whose extension was `sqlite` — but this
    /// app's stores are `default.store` and `FRUSExplorerLocal.store`. Neither loop could ever
    /// match, on any platform, so the button had never cleared a store in its life. It set
    /// `hasCompletedOnboarding = false`, the app returned to onboarding and reported the data it
    /// already had, and the whole thing read as a successful repair.
    ///
    /// The second reason is why the fix is not simply a corrected file list: at this point the
    /// container is open on those files. Deleting them here unlinks them from under a live SQLite
    /// connection, so the rest of the session writes to an unnamed inode and CloudKit's mirroring
    /// state is torn mid-flight. ``PendingStoreReset`` therefore records the request and
    /// ``ModelContainer/makeFRUSContainer()`` performs it at the next launch, before any store is
    /// opened — with an explicit file list, never a pattern, because `frus.db` (the multi-gigabyte
    /// FTS5 index) and `volumes/` live in the same directory.
    ///
    /// It looks again at what iCloud has (L174, answer 791): the app's check may have answered while the question was
    /// open, and with nothing to download there is nothing to ask for.
    ///
    /// It no longer asks for the welcome (answer 792). That replaced this screen, with the message below, in the same
    /// pass; the launch that carries the request out asks for it (`ModelContainer.performRequestedReset`).
    private func performSyncReset() {
        guard fixSync == .offered else { return }
        appState.requestFixICloudSync()
        showRelaunchNotice = true
    }

    /// Deletes downloaded volumes and the search index, leaving the local SwiftData store and
    /// iCloud-synced data untouched.
    private func performLocalReset() {
        isResetting = true
        Task {
            let left = await ResetService.resetLocalData(appState: appState) { _ in }
            await MainActor.run {
                // Over the welcome, since this page has gone by now (row L198, issue 2357).
                appState.resetShortfall = ResetShortfall(.thisDevice, left: left)
                isResetting = false
            }
        }
    }
}

// MARK: - SchemaDeployStatusView

/// Settings → Data & Recovery → **iCloud Schema** — whether the iCloud container has been taught
/// about everything this version of the app can store (Wave R-7).
///
/// ## Why a screen and not a line
/// #488 shipped because nothing anywhere connected "sync stopped working" to "the schema was never
/// deployed". The row next door states the answer; this screen carries what a bug report needs:
/// which identifiers are outstanding, in CloudKit's own vocabulary, copyable in one tap. The
/// diagnosis that took a CloudKit Console session and a `git diff` becomes a paste.
///
/// ## Two audiences, in order
/// The first section is written for whoever opened it — a plain statement of what is or is not
/// happening to their data, with the honest "nothing you can do from here". The identifier list
/// and the deploy checklist come after, for the developer who receives the report. Nobody is
/// alarmed and nobody is patronised.
///
/// Version history:
///   1.0 — Wave R-7: initial implementation
///   1.1 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
struct SchemaDeployStatusView: View {

    /// Set briefly after a successful copy so the button can confirm.
    @State private var didCopy = false

    var body: some View {
        Form {
            Section {
                Text(explanation)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } header: {
                Text(String(localized: "settings.dataRecovery.schema.about",
                            defaultValue: "About"))
            }

            Section {
                SettingsNavRow(
                    label: String(localized: "settings.dataRecovery.schema.state",
                                  defaultValue: "State"),
                    value: CloudKitSchemaInventory.isProductionSchemaCurrent
                        ? String(localized: "settings.dataRecovery.schema.value.current",
                                 defaultValue: "Up to date")
                        : String(localized: "settings.dataRecovery.schema.value.pending",
                                 defaultValue: "Update pending"))
                SettingsNavRow(
                    label: String(localized: "settings.dataRecovery.schema.lastPublished",
                                  defaultValue: "Last published"),
                    detail: String(localized: "settings.dataRecovery.schema.lastPublished.detail",
                                   defaultValue: "Build \(CloudKitSchemaInventory.deployedThroughBuild)"),
                    value: CloudKitSchemaInventory.deployedDay())
                SettingsNavRow(
                    label: String(localized: "settings.dataRecovery.schema.recordTypes",
                                  defaultValue: "Kinds of record"),
                    detail: CountCopy.phrase(CloudKitSchemaInventory.fieldCount,
                                             one: String(localized: "settings.dataRecovery.schema.recordTypes.detail.one",
                                                         defaultValue: "%@ field across them"),
                                             many: String(localized: "settings.dataRecovery.schema.recordTypes.detail.many",
                                                          defaultValue: "%@ fields across them")),
                    value: "\(CloudKitSchemaInventory.recordTypeCount)")
            } header: {
                Text(String(localized: "settings.dataRecovery.schema.status.header",
                            defaultValue: "Status"))
            }

            if !CloudKitSchemaInventory.isProductionSchemaCurrent {
                Section {
                    ForEach(CloudKitSchemaInventory.identifiersAwaitingDeploy, id: \.self) { id in
                        Text(id)
                            .font(.caption.monospaced())
                            .textSelection(.enabled)
                    }
                } header: {
                    Text(String(localized: "settings.dataRecovery.schema.awaiting.header",
                                defaultValue: "Not Yet Published"))
                } footer: {
                    Text(String(localized: "settings.dataRecovery.schema.awaiting.footer",
                                defaultValue: "Records that use these will fail to upload until the developer publishes the schema update in the CloudKit Dashboard. Everything else syncs normally."))
                }
            }

            // R-1g: reserved fields are shown even when the schema is up to date, because they are
            // still an outstanding commitment — but under their own header and without the
            // "will fail to upload" warning, which is false of them: nothing writes them, so no
            // record can carry one.
            if !CloudKitSchemaInventory.identifiersAwaitingWriter.isEmpty {
                Section {
                    ForEach(CloudKitSchemaInventory.identifiersAwaitingWriter, id: \.self) { id in
                        Text(id)
                            .font(.caption.monospaced())
                            .textSelection(.enabled)
                    }
                } header: {
                    Text(String(localized: "settings.dataRecovery.schema.reserved.header",
                                defaultValue: "Reserved"))
                } footer: {
                    Text(String(localized: "settings.dataRecovery.schema.reserved.footer",
                                defaultValue: "Fields the app declares but nothing writes yet. They cannot be published until a future version records one, and nothing syncs differently because of them."))
                }
            }

            Section {
                Button {
                    copyReport()
                } label: {
                    Label(didCopy
                          ? String(localized: "settings.dataRecovery.schema.copied",
                                   defaultValue: "Copied")
                          : String(localized: "settings.dataRecovery.schema.copy",
                                   defaultValue: "Copy Report"),
                          systemImage: didCopy ? "checkmark" : "doc.on.doc")
                }
            } footer: {
                Text(String(localized: "settings.dataRecovery.schema.copy.footer",
                            defaultValue: "Paste this into a bug report alongside the Sync Log."))
            }
        }
        #if os(macOS)
        .formStyle(.grouped)
        #endif
        .navigationTitle(String(localized: "settings.dataRecovery.schema",
                                defaultValue: "iCloud Schema"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    /// The plain-language paragraph, in the state it is actually in. Written for the person
    /// holding the device, not for the person who will fix it.
    private var explanation: String {
        if CloudKitSchemaInventory.isProductionSchemaCurrent {
            return String(localized: "settings.dataRecovery.schema.about.current",
                          defaultValue: "iCloud has to be told about each kind of record the app saves before it will accept one. Everything this version saves has been published, so nothing is being held back for this reason.")
        }
        return String(localized: "settings.dataRecovery.schema.about.pending",
                      defaultValue: "iCloud has to be told about each kind of record the app saves before it will accept one. Some additions in this version have not been published yet. Records that use them will not upload until they are. Everything else keeps syncing. This is a problem with the app, not with your account. There is nothing you can do here except report it.")
    }

    /// The copyable report: the state, the marker, and the outstanding identifiers. Only names
    /// this app defines — no user content, matching the sync log's redaction contract.
    private func reportText() -> String {
        var lines = [
            "FRUS Explorer — iCloud schema",
            "state: \(CloudKitSchemaInventory.isProductionSchemaCurrent ? "up to date" : "update pending")",
            "last published: build \(CloudKitSchemaInventory.deployedThroughBuild) (\(CloudKitSchemaInventory.deployedOn))",
            "record types: \(CloudKitSchemaInventory.recordTypeCount)",
            "fields: \(CloudKitSchemaInventory.fieldCount)",
        ]
        if !CloudKitSchemaInventory.isProductionSchemaCurrent {
            lines.append("awaiting deploy:")
            lines.append(contentsOf: CloudKitSchemaInventory.identifiersAwaitingDeploy
                .map { "  \($0)" })
        }
        if !CloudKitSchemaInventory.identifiersAwaitingWriter.isEmpty {
            // Distinct from "awaiting deploy" on purpose: a reader pasting this report should not
            // be told a deploy is outstanding when none is possible.
            lines.append("reserved, awaiting a first writer (no deploy possible):")
            lines.append(contentsOf: CloudKitSchemaInventory.identifiersAwaitingWriter
                .map { "  \($0)" })
        }
        return lines.joined(separator: "\n")
    }

    /// Copies the report and flips the button label for a moment.
    private func copyReport() {
        let text = reportText()
        #if os(iOS)
        UIPasteboard.general.string = text
        #else
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #endif
        didCopy = true
        Task {
            try? await Task.sleep(for: .seconds(2))
            didCopy = false
        }
    }
}

// MARK: - BrokenReferencesReportView

/// The Office of the Historian's broken-cross-reference report, on its own screen (S-4b).
///
/// It used to be the last section of the export pane, beside the researcher's own data exports —
/// which put a QA artifact for one institution in the same list as "your notes". Same two files,
/// its own door, and the door says who it is for.
///
/// Version history:
///   1.0 — S-4b: extracted from `ResearchDataExportView`
///   1.1 — L174 (the owner's answers 815 and 823): it says when it can't make a file, where it said "Preparing export…" for
///          good; and it says what the CSV's rows are
struct BrokenReferencesReportView: View {

    /// The files, once the app has tried to make them.
    @State private var files: BrokenRefsReportExporter.Files?

    var body: some View {
        Form {
            Section {
                Text(String(localized: "settings.export.brokenRefs.footer",
                            defaultValue: "Every cross-reference in the printed FRUS volumes that points to a document, page, or volume the corpus does not contain. The list covers the whole corpus. The CSV lists a broken target once for each document that cites it, or once for the volume when the reference is outside any document."))
                    .foregroundStyle(.secondary)
            } header: {
                Text(String(localized: "settings.dataRecovery.reports.about", defaultValue: "About"))
            }

            Section {
                if let files {
                    if let csvURL = files.csv {
                        ShareLink(item: csvURL) {
                            Label(String(localized: "settings.export.brokenRefs.csv",
                                         defaultValue: "Export as CSV"), systemImage: "tablecells")
                        }
                    }
                    if let jsonURL = files.json {
                        ShareLink(item: jsonURL) {
                            Label(String(localized: "settings.export.brokenRefs.json",
                                         defaultValue: "Export as JSON"), systemImage: "doc.badge.arrow.up")
                        }
                    }
                    if !files.isComplete {
                        Label(String(localized: "settings.export.brokenRefs.failed",
                                     defaultValue: "The app couldn’t make these files. Make sure this device has free space, then open Broken Cross-References again."),
                              systemImage: "exclamationmark.triangle.fill")
                            .font(.callout)
                            .foregroundStyle(.red)
                    }
                } else {
                    preparingRow
                    preparingRow
                }
            } header: {
                Text(String(localized: "settings.dataRecovery.reports.files", defaultValue: "Files"))
            }
        }
        #if os(macOS)
        .formStyle(.grouped)
        #endif
        .navigationTitle(String(localized: "settings.dataRecovery.reports.brokenRefs",
                                defaultValue: "Broken Cross-References"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .task { files = BrokenRefsReportExporter.writeFiles(from: BrokenRefsIndexStore.shared) }
    }

    @ViewBuilder
    private var preparingRow: some View {
        HStack(spacing: 8) {
            ProgressView()
            Text(String(localized: "settings.export.preparing", defaultValue: "Preparing export…"))
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - LanguageAnalysisRow (#1539)

/// Settings ▸ Data & Recovery ▸ Diagnostics ▸ **Language Analysis** — what this device's language
/// analysis can do in this session, read-only (#1539).
///
/// ## Why it is here
/// On the owner's iPhone and iPad, Search's Collocates refused for want of a lemmatiser and nothing
/// in the app said which part of the language analysis had failed, or whether it was still being
/// checked. The release log (`NaturalLanguageReadiness`, category `NaturalLanguageReadiness`) has the
/// whole record; this row has the verdict, for a reader or a tester who wants to know before
/// reporting a bug. It sits with the Sync Log and the iCloud Schema because it is the same kind of
/// fact: what the app found, stated in both states, never an alarm. One shared view, so the iPhone,
/// iPad and Mac Settings show the same row.
///
/// ## The Copy button (#1608)
/// The row under it copies the session's record: the lines the language check has logged since
/// the app opened, each with its time, under the app's and the system's versions
/// (``LanguageAnalysisRecordReport``). The record holds 200 lines at most, the launch's first
/// eight and the most recent, and says how many it left out between them. The release log has the same lines and does not keep them:
/// read from a collection made on 2026-10-11, the owner's iPhone held the app's own log lines for
/// about nine hours, and reading that log takes a Mac. So this is how a tester sends the record.
/// The button is always enabled. A record with no line yet says so in the text it copies.
///
/// Version history:
///   1.0 — #1539: initial implementation
///   1.1 — #1608: the Copy Language Analysis Record row
struct LanguageAnalysisRow: View {

    /// Set for a moment after a copy, so the button can say it happened.
    @State private var didCopy = false

    var body: some View {
        let summary = LanguageAnalysisSummary(status: LanguageAnalysisMonitor.shared.status)
        SettingsNavRow(
            label: String(localized: "settings.dataRecovery.languageAnalysis",
                          defaultValue: "Language Analysis"),
            detail: summary.detail,
            value: summary.value)
        Button {
            copyRecord()
        } label: {
            Label(didCopy ? Self.copiedLabel : Self.copyLabel,
                  systemImage: didCopy ? "checkmark" : "doc.on.doc")
        }
        .controlHelp(
            Self.copyLabel,
            detail: String(localized: "settings.dataRecovery.languageAnalysis.copy.help",
                           defaultValue: "Copies what the language check has found since the app opened, with the app’s and the system’s versions. Paste it into a bug report."),
            systemImage: "doc.on.doc")
    }

    /// The button's title.
    private static var copyLabel: String {
        String(localized: "settings.dataRecovery.languageAnalysis.copy",
               defaultValue: "Copy Language Analysis Record")
    }

    /// The button's title for a moment after a copy, and what VoiceOver is told then.
    private static var copiedLabel: String {
        String(localized: "settings.dataRecovery.languageAnalysis.copied", defaultValue: "Copied")
    }

    /// Puts the session's record on the clipboard, flips the button's title for two seconds, as
    /// Copy Report does, and tells VoiceOver, whose name for the button does not change.
    private func copyRecord() {
        let text = LanguageAnalysisRecordReport.text(
            record: NaturalLanguageReadiness.sessionRecord, environment: .current)
        #if os(iOS)
        UIPasteboard.general.string = text
        #else
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #endif
        AccessibilityNotification.Announcement(Self.copiedLabel).post()
        didCopy = true
        Task {
            try? await Task.sleep(for: .seconds(2))
            didCopy = false
        }
    }
}

// MARK: - LanguageAnalysisRecordReport (#1608)

/// The text **Copy Language Analysis Record** puts on the clipboard (#1608): what build and system
/// wrote the record, when it was copied, and then the session's lines.
///
/// ```
/// FRUS Explorer — language analysis
/// app: 0.2 (50)
/// system: iOS Version 27.0.1 (Build 24A123)
/// device: iPhone18,1
/// copied: 2026-10-11T23:47:14.000-04:00
/// record:
///   2026-10-11T23:44:26.980-04:00 warm-up started; trigger=firstForeground app=active age=2897.136s
///   2026-10-11T23:44:57.121-04:00 verdict trigger=firstForeground … canary lemmas=false classes=true names=true
/// ```
///
/// ## What is in it
/// Each line is the one `NaturalLanguageReadiness.logLine(for:)` wrote to the release log: enums,
/// scheme names, counts and seconds, and nothing the reader wrote or read. Above them, under the
/// title, three lines carry the four values the Sync Log stamps its rows with: the app's version
/// and build, the system's version, and the device's model class, which is a kind of hardware and
/// no one device. On a Mac and in a simulator that last line is the processor's architecture,
/// `arm64`, as it is in the Sync Log. A fourth line is the time of the copy. The first thing read
/// from the owner's own log was which build had written it.
///
/// Not localised, as Copy Report's text is not: it is for whoever reads the log, and it reads the
/// same whatever the tester's language.
///
/// Version history:
///   1.0 — 2026-10-12: #1608 — initial implementation
enum LanguageAnalysisRecordReport {

    /// The build and the system a record was written under.
    struct Environment: Equatable, Sendable {
        /// The app's marketing version, "0.2".
        let appVersion: String
        /// The app's build number, "50".
        let appBuild: String
        /// The system's name and version, "iOS Version 27.0.1 (Build 24A123)".
        let system: String
        /// The device's model class, "iPhone18,1"; `arm64` on a Mac and in a simulator.
        let deviceModel: String

        /// This process's own, read where the Sync Log reads its rows' stamps.
        @MainActor
        static var current: Environment {
            #if os(macOS)
            let name = "macOS"
            #else
            let name = UIDevice.current.systemName
            #endif
            return Environment(appVersion: SyncDiagnosticsLog.appVersion,
                               appBuild: SyncDiagnosticsLog.appBuild,
                               system: "\(name) \(SyncDiagnosticsLog.osVersion)",
                               deviceModel: SyncDiagnosticsLog.deviceModel)
        }
    }

    /// The report.
    /// - Parameters:
    ///   - record: The session's lines.
    ///   - environment: The build and the system that wrote them.
    ///   - copiedAt: When the report is made; now, unless a test passes a time.
    ///   - timeZone: The zone every time is written in; the device's own unless a test passes one.
    /// - Returns: The text, with no line break at its end.
    static func text(record: NaturalLanguageReadiness.SessionRecord, environment: Environment,
                     copiedAt: Date = Date(), timeZone: TimeZone = .current) -> String {
        var lines = [
            "FRUS Explorer — language analysis",
            "app: \(environment.appVersion) (\(environment.appBuild))",
            "system: \(environment.system)",
            "device: \(environment.deviceModel)",
            "copied: \(NaturalLanguageReadiness.SessionRecord.timestamp(copiedAt, in: timeZone))",
        ]
        let recorded = record.stampedLines(in: timeZone)
        if recorded.isEmpty {
            // Before the app's first time in the foreground nothing has started the check.
            lines.append("record: no line written yet in this session")
        } else {
            lines.append("record:")
            lines.append(contentsOf: recorded.map { "  \($0)" })
        }
        return lines.joined(separator: "\n")
    }
}

/// What ``LanguageAnalysisRow`` says for a readiness status (#1539) — a value, so every case is
/// testable without a view.
///
/// The three capabilities are named in a few words each. Two are the refusals' own words:
/// "dictionary forms" (Collocates, Distinctive, the counted-as-printed note) and "names" (the Word
/// Cloud's unavailable entity lenses). The third, "parts of speech", appears only here: the Word
/// Cloud's part-of-speech refusal says the analysis "isn't telling nouns, verbs, and adjectives apart",
/// which is too long for a list.
///
/// Version history:
///   1.0 — #1539: initial implementation
struct LanguageAnalysisSummary: Equatable {

    /// The row's trailing value.
    let value: String
    /// The row's detail line.
    let detail: String

    /// The summary of `status`.
    /// - Parameter status: Where the readiness gate is.
    init(status: NaturalLanguageReadiness.Status) {
        switch status {
        case .notStarted, .warmingUp, .waitingForAssets:
            value = String(localized: "settings.dataRecovery.languageAnalysis.value.checking",
                           defaultValue: "Checking")
            detail = String(localized: "settings.dataRecovery.languageAnalysis.detail.checking",
                            defaultValue: "Finding out what this device’s language analysis can do.")
        case .settled(let verdict):
            let missing = Self.missingCapabilities(verdict.health)
            if missing.isEmpty {
                value = String(localized: "settings.dataRecovery.languageAnalysis.value.working",
                               defaultValue: "Working")
                detail = String(localized: "settings.dataRecovery.languageAnalysis.detail.working",
                                defaultValue: "Dictionary forms, parts of speech, and names all work on this device.")
            } else {
                value = String(localized: "settings.dataRecovery.languageAnalysis.value.limited",
                               defaultValue: "Limited")
                detail = String(format: String(
                    localized: "settings.dataRecovery.languageAnalysis.detail.limited %@",
                    defaultValue: "Not working right now: %@. The app checks again each time you come back to it."),
                    missing.formatted(.list(type: .and)))
            }
        }
    }

    /// The capabilities `health` lacks, named for the row, in the order the canary checks them.
    /// - Parameter health: A verdict.
    /// - Returns: The missing capabilities' names; empty when all three work.
    static func missingCapabilities(_ health: NaturalLanguageHealth) -> [String] {
        var missing: [String] = []
        if !health.lemmatizes {
            missing.append(String(localized: "settings.dataRecovery.languageAnalysis.capability.lemmas",
                                  defaultValue: "dictionary forms"))
        }
        if !health.classifiesWords {
            missing.append(String(localized: "settings.dataRecovery.languageAnalysis.capability.classes",
                                  defaultValue: "parts of speech"))
        }
        if !health.recognizesNames {
            missing.append(String(localized: "settings.dataRecovery.languageAnalysis.capability.names",
                                  defaultValue: "names"))
        }
        return missing
    }
}
