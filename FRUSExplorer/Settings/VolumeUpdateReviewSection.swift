// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import SwiftData

// MARK: - VolumeUpdateReviewSection

/// The storage hubs' post-update summary (Volume-Update-Annotation-Integrity design §5.5, R-5 P2):
/// what the last volume updates did to the documents the reader has annotated, per volume, and
/// one control that takes them to the review surface.
///
/// One shared view mounted by BOTH hubs — `VolumesStorageHubView` and `MacVolumesStorageHub` are
/// hand-maintained twins, and a section written twice is two places for the same numbers to
/// drift (the #900 rule, for the same reason).
///
/// The numbers come from two facts the app already holds and nothing else: the unreviewed rows of
/// `document_revisions`, and the reader's annotated documents as `ResearchView` counts them
/// (`ResearchDocumentAggregation.annotatedKeys`, six sources). So the count here is the count on
/// the Research sidebar's "Changed by an update" row, by construction. Reloaded on appearance, as each
/// of Keeping Current's updates ends, and whenever an indexing batch finishes, which is when any other
/// re-download's rows land.
///
/// The Research tab carries no badge by owner decision (`MainTabView`); this section and the
/// sidebar row are where the count waits, which is what §5.5's "nothing modal, nothing at launch"
/// asked for. Reviewing a change — confirm, repair, delete — is P3; until then the list stays.
///
/// Version history:
///   1.0 — R-5 P2: initial implementation
///   1.1 — R-5 P3: per-volume Mark Reviewed; reloads on the review token
///   1.2 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`; the
///      summary's second sentence is `yoursSentence(changed:yours:)`, which calls one changed document "it" and says
///      none of several in words (the owner's answers 668 and 669)
///   1.3 — 2026-12-21 (row L169, the owner's answer 728): a mark that follows a quotation goes inside its closing
///         quotation mark
///   1.4 — 2026-12-28 (row L186, #2356): a row for each volume that updates added documents to, which opens their list
///         (``NewDocumentsView``). Until then nothing named them, and an update that did nothing else read "No changes
///         waiting". The line for changes to documents that carry none of the reader's research has a **Mark Reviewed**:
///         it stayed until each was opened and marked. It reads again as each update ends, and not only once the last has
///   1.5 — 2026-12-30 (row L210, the owner's answer 1069): changes that can't be read are said, with *Retry*, where the section
///         had "No changes waiting" beside a check mark. It said that before there was an index as well
struct VolumeUpdateReviewSection: View {

    @Environment(AppState.self) private var appState
    /// R-5 P3b-2: the volume-grain Mark Reviewed mints one ledger row per changed document.
    @Environment(\.modelContext) private var modelContext
    #if os(macOS)
    @Environment(\.openWindow) private var openWindow
    #endif

    // The six annotation sources, exactly as ResearchView queries them.
    @Query private var notes: [ResearchNote]
    @Query private var tagAssignments: [DocumentTagAssignment]
    @Query private var collections: [Collection]
    @Query private var highlights: [DocumentHighlight]
    @Query private var summaries: [GeneratedSummary]
    @Query private var visitDocuments: [ArchiveVisitDocument]

    /// Every unreviewed, stamped revision row, across volumes.
    @State private var revisions: [IndexingPipeline.DocumentRevision] = []
    /// The documents updates have added, by volume, that the reader hasn't marked as reviewed (L186).
    @State private var newDocuments: [VolumeUpdateReview.NewDocuments] = []
    #if os(macOS)
    /// The volume whose new documents are listed in the sheet.
    @State private var listedVolume: VolumeUpdateReview.NewDocuments?
    #endif
    /// The volume whose changes the reader is about to stamp as reviewed (R-5 P3); drives the dialog.
    @State private var volumeToReview: VolumeUpdateReview.VolumeSummary?
    /// Set once the first read has returned, so the "nothing waiting" row is a finding and not a
    /// placeholder shown before the table was consulted.
    @State private var loaded = false
    /// Whether the last read failed, or the index wouldn't open, so that what's waiting isn't known (L210).
    @State private var isUnread = false

    /// How many per-volume rows to list before folding the rest into a count.
    private static let rowCap = 6

    private var annotatedKeys: Set<String> {
        ResearchDocumentAggregation.annotatedKeys(
            notes: notes, tagAssignments: tagAssignments, collections: collections,
            highlights: highlights, summaries: summaries, visitDocuments: visitDocuments)
    }

    private var summariesByVolume: [VolumeUpdateReview.VolumeSummary] {
        VolumeUpdateReview.summaries(revisions: revisions, annotatedKeys: annotatedKeys)
    }

    var body: some View {
        Section {
            if isUnread {
                SettingsStatusRow(label: FailureWords.updateChangesNotReadLabel, detail: FailureWords.updateChangesNotRead,
                                  state: .warning) {
                    Button(FailureWords.retry) { Task { await reload() } }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                        .accessibilityIdentifier("settings.updateReview.retry")
                }
            } else if loaded {
                let all = summariesByVolume
                let totals = VolumeUpdateReview.totals(of: all)
                ForEach(newDocuments) { newDocumentsRow($0) }
                if all.isEmpty, newDocuments.isEmpty {
                    SettingsStatusRow(
                        label: String(localized: "settings.updateReview.none.label",
                                      defaultValue: "No changes waiting"),
                        detail: String(localized: "settings.updateReview.none.detail",
                                       defaultValue: "There are no changes from volume updates for you to review."),
                        state: .ok)
                } else if !all.isEmpty {
                    SettingsStatusRow(
                        label: String(localized: "settings.updateReview.summary.label",
                                      defaultValue: "Updates changed documents"),
                        detail: Self.summaryDetail(totals),
                        state: totals.annotatedDocuments > 0 ? .warning : .ok
                    ) {
                        if totals.annotatedDocuments > 0 { openResearchButton } else { markChangesReviewedButton(all) }
                    }
                    .accessibilityIdentifier("settings.updateReview.summary")
                    let annotated = all.filter { $0.annotatedDocuments > 0 }
                    ForEach(annotated.prefix(Self.rowCap)) { volume in
                        volumeRow(volume)
                    }
                    if annotated.count > Self.rowCap {
                        Text(CountCopy.phrase(annotated.count - Self.rowCap,
                                              one: String(localized: "settings.updateReview.more.one",
                                                          defaultValue: "And %@ more volume with changes to documents that carry your research."),
                                              many: String(localized: "settings.updateReview.more.many",
                                                           defaultValue: "And %@ more volumes with changes to documents that carry your research.")))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            } else {
                Text(String(localized: "settings.updateReview.loading", defaultValue: "Checking for changed documents…"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text(String(localized: "settings.updateReview.header", defaultValue: "After an Update"))
        } footer: {
            // One text on every platform since L174 (the owner's answer 801): it names Research, not the tab or the window,
            // and says what to do rather than how the app compares. A document the update removed opens the review sheet, and
            // any other a banner; both say what changed.
            Text(String(localized: "settings.updateReview.footer.v3",
                        defaultValue: "When a volume update changes a document that carries your research (a note, tag, highlight, quotation, collection, summary, or Archives Visit), Research lists it under “Changed by an update.” Open it to see what changed."))
        }
        // Again once there's an index, for a page open since before there was one.
        .task(id: appState.indexingPipeline == nil) { await reload() }
        // A batch is called done two seconds after its last volume, and an Update All is one batch, so until L186 a volume's
        // row said Updated over "No changes waiting" for as long as the others took.
        .onChange(of: appState.keepingCurrent.endedUpdates) { _, _ in Task { await reload() } }
        .onChange(of: appState.indexingBatch) { _, batch in
            if batch == nil { Task { await reload() } }
        }
        // R-5 P3: a review write anywhere re-reads the set.
        .onChange(of: appState.revisionReviewToken) { _, _ in Task { await reload() } }
    }

    // MARK: - Rows

    /// One volume that updates added documents to: how many, and the way to their list (L186).
    @ViewBuilder
    private func newDocumentsRow(_ volume: VolumeUpdateReview.NewDocuments) -> some View {
        let row = SettingsNavRow(label: volumeTitle(volume.volumeId), systemImage: "doc.badge.plus",
                                 detail: NewDocumentsCopy.count(volume.documents.count))
        #if os(macOS)
        Button {
            listedVolume = volume
        } label: {
            HStack {
                row
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sheet(isPresented: Binding(get: { listedVolume?.id == volume.id }, set: { if !$0 { listedVolume = nil } })) {
            NewDocumentsView(volume: volume, title: volumeTitle(volume.volumeId)) { await markNewReviewed(volume) }
                .environment(appState)
        }
        #else
        NavigationLink {
            NewDocumentsView(volume: volume, title: volumeTitle(volume.volumeId)) { await markNewReviewed(volume) }
                .environment(appState)
        } label: {
            row
        }
        .accessibilityIdentifier("settings.updateReview.new.\(volume.volumeId)")
        #endif
    }

    /// A volume's title from the manifest when the app has one, else the id.
    private func volumeTitle(_ volumeId: String) -> String {
        appState.manifestStore.entry(forVolumeId: volumeId)?.displayTitle ?? volumeId
    }

    /// One volume with changed documents that carry the reader's research.
    private func volumeRow(_ volume: VolumeUpdateReview.VolumeSummary) -> some View {
        SettingsStatusRow(
            label: volumeTitle(volume.volumeId),
            detail: Self.volumeDetail(volume),
            state: .warning
        ) {
            Button(String(localized: "settings.updateReview.markVolumeReviewed", defaultValue: "Mark Reviewed")) {
                volumeToReview = volume
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        // R-5 P3: the volume-grain disposition. It stamps every changed document in the volume —
        // annotated or not, which is what lets the headline count reach zero — and says so.
        .confirmationDialog(
            CountCopy.phrase(volumeToReview?.changedDocuments ?? 0,
                             one: String(localized: "settings.updateReview.markVolume.title.one",
                                         defaultValue: "Mark %@ changed document as reviewed?"),
                             many: String(localized: "settings.updateReview.markVolume.title.many",
                                          defaultValue: "Mark %@ changed documents as reviewed?")),
            isPresented: Binding(get: { volumeToReview?.id == volume.id },
                                 set: { if !$0 { volumeToReview = nil } }),
            titleVisibility: .visible
        ) {
            Button(String(localized: "settings.updateReview.markVolume.confirm", defaultValue: "Mark Reviewed")) {
                let id = volume.volumeId
                volumeToReview = nil
                Task { await markReviewed([id]) }
            }
            Button(String(localized: "settings.updateReview.markVolume.cancel", defaultValue: "Cancel"), role: .cancel) {
                volumeToReview = nil
            }
        } message: {
            Text(String(localized: "settings.updateReview.markVolume.message.v2",
                        defaultValue: "This marks every changed document in the volume as reviewed. With iCloud sync it reaches your other devices too, a few seconds after they next sync or when they next open. Highlights stay flagged until you confirm each one, and the next update re-opens anything that changes again."))
        }
    }

    /// Stamps the volumes, then reloads and tells the other readers.
    ///
    /// **One ledger row per changed document (R-5 P3b-2), and the fan-out is deliberate.** The
    /// review is per document — that is the grain the reader's other devices need — so a volume
    /// where the Office of the Historian corrected many documents mints many rows in one tap.
    /// They are small and byte-identical across devices, and `markVolumeRevisionsReviewed`
    /// returns only a count, so the rows are minted from the revisions this section already holds
    /// rather than from its result.
    ///
    /// - Parameter volumeIds: The volumes, one of them or every one that updates changed.
    private func markReviewed(_ volumeIds: Set<String>) async {
        guard let pipeline = appState.indexingPipeline else { return }
        AnnotationReviewStore.record(revisions.filter { volumeIds.contains($0.volumeId) }, context: modelContext)
        try? modelContext.save()
        for volumeId in volumeIds { _ = try? await pipeline.markVolumeRevisionsReviewed(volumeId: volumeId) }
        await reload()
        appState.revisionReviewToken += 1
    }

    /// Puts a volume's new documents away, and tells the other readers (L186).
    ///
    /// One ledger row for each document listed, as for a changed one (``markReviewed(_:)``), so that the reader's
    /// other devices put them away too. They hold the same text once they have the same update, and until then, or on a
    /// device whose version of the app names no new documents, a row matches nothing.
    private func markNewReviewed(_ volume: VolumeUpdateReview.NewDocuments) async {
        guard let pipeline = appState.indexingPipeline else { return }
        let listed = Set(volume.documents.map(\.documentId))
        do {
            let rows = try await pipeline.documentRevisions(forVolumeId: volume.volumeId)
            AnnotationReviewStore.record(rows.filter { listed.contains($0.documentId) && $0.recordsAddition && $0.reviewedAt == nil },
                                         context: modelContext)
            try? modelContext.save()
            _ = try? await pipeline.markNewDocumentsReviewed(volumeId: volume.volumeId)
        } catch {
            // Put away here alone, they'd stay on the reader's other devices for good. The section says that it can't read.
            FailureWords.note(error, "Marking a volume’s new documents as reviewed")
        }
        await reload()
        appState.revisionReviewToken += 1
    }

    /// Puts away the changes to documents that carry none of the reader's research, which had no button and no list, and so
    /// stayed until each was opened and marked (L186). It asks nothing first, since nothing of the reader's is at stake.
    ///
    /// - Parameter volumes: Every volume with a changed document, none of which carries the reader's research.
    private func markChangesReviewedButton(_ volumes: [VolumeUpdateReview.VolumeSummary]) -> some View {
        Button(String(localized: "settings.updateReview.markVolumeReviewed", defaultValue: "Mark Reviewed")) {
            Task { await markReviewed(Set(volumes.map(\.volumeId))) }
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
    }

    private var openResearchButton: some View {
        Button(String(localized: "settings.updateReview.openResearch", defaultValue: "Open Research")) {
            #if os(iOS)
            appState.pendingTab = Handoff(target: .anyWindow, payload: .research)
            #else
            appState.bindTool(.research, to: nil)
            openWindow.fronting(id: "frus.research")
            #endif
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
    }

    // MARK: - Sentences

    /// The totals in one sentence: how many documents, in how many volumes, how many are the reader's.
    ///
    /// Each count agrees with its own words (row L139, #2229): one changed document is "it", and none of the
    /// reader's is said in words rather than "0 of them" (the owner's answers 668 and 669).
    static func summaryDetail(_ t: VolumeUpdateReview.Totals) -> String {
        CountCopy.phrase(t.changedDocuments,
                         one: String(localized: "settings.updateReview.summary.detail.one",
                                     defaultValue: "%1$@ document changed in %2$@. %3$@"),
                         many: String(localized: "settings.updateReview.summary.detail.many",
                                      defaultValue: "%1$@ documents changed in %2$@. %3$@"),
                         then: [CountCopy.phrase(t.volumes,
                                                 one: String(localized: "settings.updateReview.summary.volumes.one",
                                                             defaultValue: "%@ updated volume"),
                                                 many: String(localized: "settings.updateReview.summary.volumes.many",
                                                              defaultValue: "%@ updated volumes")),
                                yoursSentence(changed: t.changedDocuments, yours: t.annotatedDocuments)])
    }

    /// The summary's second sentence: how many of the changed documents carry the reader's research.
    ///
    /// - Parameters:
    ///   - changed: The changed documents.
    ///   - yours: How many of them carry the reader's research.
    /// - Returns: "It carries your research." for one changed document, "None of them carry your research." for
    ///   none of several, "1 of them carries your research." and "4 of them carry your research." otherwise.
    static func yoursSentence(changed: Int, yours: Int) -> String {
        if changed == 1 {
            return yours == 0
                ? String(localized: "settings.updateReview.summary.yours.it.none",
                         defaultValue: "It doesn’t carry your research.")
                : String(localized: "settings.updateReview.summary.yours.it",
                         defaultValue: "It carries your research.")
        }
        if yours == 0 {
            return String(localized: "settings.updateReview.summary.yours.none",
                          defaultValue: "None of them carry your research.")
        }
        return CountCopy.phrase(yours,
                                one: String(localized: "settings.updateReview.summary.yours.one",
                                            defaultValue: "%@ of them carries your research."),
                                many: String(localized: "settings.updateReview.summary.yours.many",
                                             defaultValue: "%@ of them carry your research."))
    }

    /// A volume's line: the reader's changed documents, split by what moved.
    ///
    /// Each count names only what two hashes can prove — text, apparatus, gone — and never that an
    /// annotation is wrong. A zero part is left out rather than printed, so a volume where only
    /// footnotes changed does not say "0 text changes".
    static func volumeDetail(_ v: VolumeUpdateReview.VolumeSummary) -> String {
        var parts: [String] = []
        if v.body > 0 {
            parts.append(String(localized: "settings.updateReview.part.body %lld",
                                defaultValue: "\(v.body) with changed text"))
        }
        if v.apparatus > 0 {
            parts.append(String(localized: "settings.updateReview.part.apparatus %lld",
                                defaultValue: "\(v.apparatus) with changed footnotes, source note, or heading"))
        }
        if v.vanished > 0 {
            parts.append(String(localized: "settings.updateReview.part.vanished %lld",
                                defaultValue: "\(v.vanished) no longer in the volume"))
        }
        let lead = CountCopy.phrase(v.annotatedDocuments,
                                    one: String(localized: "settings.updateReview.volume.lead.one",
                                                defaultValue: "%1$@ of %2$@ carries your research"),
                                    many: String(localized: "settings.updateReview.volume.lead.many",
                                                 defaultValue: "%1$@ of %2$@ carry your research"),
                                    then: [CountCopy.phrase(v.changedDocuments,
                                                            one: String(localized: "settings.updateReview.volume.changed.one",
                                                                        defaultValue: "%@ changed document"),
                                                            many: String(localized: "settings.updateReview.volume.changed.many",
                                                                         defaultValue: "%@ changed documents"))])
        return parts.isEmpty ? lead + "." : lead + ": " + parts.joined(separator: ", ") + "."
    }

    // MARK: - Loading

    private func reload() async {
        guard let pipeline = appState.indexingPipeline else {
            // Until the index opens the section goes on checking, and where it won't open nothing can be said of the changes.
            isUnread = appState.searchIndexFailure != nil
            return
        }
        let rows: [IndexingPipeline.DocumentRevision], new: [VolumeUpdateReview.NewDocuments]
        do {
            rows = try await pipeline.unreviewedDocumentRevisions()
            new = try await pipeline.newDocuments()
        } catch {
            FailureWords.note(error, "Reading what volume updates changed")
            isUnread = true
            return
        }
        isUnread = false
        revisions = rows
        newDocuments = new
        #if os(macOS)
        // The sheet goes with its row. Left set, this would open it by itself once the volume had a row again.
        if let listed = listedVolume, !new.contains(where: { $0.id == listed.id }) { listedVolume = nil }
        #endif
        loaded = true
    }
}

// MARK: - NewDocumentsCopy

/// What After an Update says of the documents an update added to a volume (L186, #2356).
///
/// Version history:
///   1.0 — L186: initial implementation
enum NewDocumentsCopy {

    /// The list's title.
    static let title = String(localized: "settings.updateReview.new.title", defaultValue: "New Documents")
    /// The button that puts the list away.
    static let markReviewed = String(localized: "settings.updateReview.new.markReviewed", defaultValue: "Mark Reviewed")
    /// The line that says what the button does.
    static let footer = String(localized: "settings.updateReview.new.footer",
                               defaultValue: "Mark Reviewed takes this list out of After an Update. With iCloud sync, it goes from your other devices too.")

    /// "47 new documents": a volume's line in After an Update.
    ///
    /// - Parameter count: How many documents.
    /// - Returns: The line.
    static func count(_ count: Int) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "settings.updateReview.new.count.one", defaultValue: "%@ new document"),
                         many: String(localized: "settings.updateReview.new.count.many", defaultValue: "%@ new documents"))
    }

    /// "A volume update added these 47 documents.": the line under the volume's title, over the list. The reader may not
    /// have looked since the update before, and then it says "Volume updates".
    ///
    /// - Parameters:
    ///   - count: How many documents.
    ///   - updates: How many updates added them.
    /// - Returns: The sentence.
    static func added(_ count: Int, by updates: Int = 1) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "settings.updateReview.new.added.one",
                                     defaultValue: "A volume update added this document."),
                         many: updates == 1
                            ? String(localized: "settings.updateReview.new.added.many",
                                     defaultValue: "A volume update added these %@ documents.")
                            : String(localized: "settings.updateReview.new.added.updates",
                                     defaultValue: "Volume updates added these %@ documents."))
    }
}

// MARK: - NewDocumentsView

/// The documents that updates added to a volume, under the headings the volume prints over them: what the volume's row in
/// After an Update opens (L186, #2356). A page on iPhone and iPad, whose documents open over it, and a sheet on the Mac,
/// whose documents open in the reader's window.
///
/// Version history:
///   1.0 — L186: initial implementation
struct NewDocumentsView: View {

    /// The volume and its new documents.
    let volume: VolumeUpdateReview.NewDocuments
    /// The volume's title.
    let title: String
    /// Puts the documents away.
    let onReviewed: () async -> Void

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    #if os(macOS)
    @Environment(\.openWindow) private var openWindow
    #else
    /// The document opened from the list, then each one a cross-reference pushed over it (`InPlaceDocumentReader`).
    @State private var readingChain: [DocumentBrowserEntry] = []
    #endif

    /// The documents under their headings; without them until the volume's outline has been read.
    @State private var sections: [VolumeUpdateReview.NewDocumentSection] = []
    /// Whether the documents are being put away, so that a second press asks nothing.
    @State private var isMarking = false

    var body: some View {
        #if os(macOS)
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(NewDocumentsCopy.title)
                            .font(.headline)
                        Text(title)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 12)
                    markReviewedButton
                    Button(String(localized: "settings.hub.done", defaultValue: "Done")) { dismiss() }
                        .keyboardShortcut(.cancelAction)
                }
                // Over the list and not in it: a Mac list draws a section's footer on one line, and cut this one short.
                VStack(alignment: .leading, spacing: 2) {
                    Text(NewDocumentsCopy.added(volume.documents.count, by: volume.updates))
                    Text(NewDocumentsCopy.footer)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(20)
            Divider()
            list
                .listStyle(.inset)
        }
        .frame(minWidth: 560, minHeight: 560)
        #else
        list
            .listStyle(.insetGrouped)
            .navigationTitle(NewDocumentsCopy.title)
            .navigationBarTitleDisplayMode(.inline)
            .inPlaceReader($readingChain)
        #endif
    }

    /// What was added, by chapter.
    private var list: some View {
        List {
            #if os(iOS)
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                    Text(NewDocumentsCopy.added(volume.documents.count, by: volume.updates))
                        .foregroundStyle(.secondary)
                }
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine)
                // Here and not in the bar, where it cut the title short from the XXXL text size up. The line that says what
                // it does is right under it.
                markReviewedButton
            } footer: {
                Text(NewDocumentsCopy.footer)
            }
            #endif
            ForEach(sections) { section in
                #if os(macOS)
                // The heading is a row: a Mac list draws a section's header on one line, and a chapter's title can take three.
                Section {
                    if let title = section.title {
                        Text(title)
                            .font(.headline)
                            .fixedSize(horizontal: false, vertical: true)
                            .accessibilityAddTraits(.isHeader)
                    }
                    rows(section.documents)
                }
                #else
                Section {
                    rows(section.documents)
                } header: {
                    if let title = section.title { Text(title) }
                }
                #endif
            }
        }
        .measuresLastRows()
        // As the list opens, and again when a later update adds more while it's open.
        .task(id: volume) { await readOutline() }
    }

    /// The documents of one section, each of which opens.
    private func rows(_ documents: [DocumentBrowserEntry]) -> some View {
        ForEach(documents) { document in
            Button {
                open(document)
            } label: {
                DocumentRowLabel(doc: document)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("settings.updateReview.new.document.\(document.documentId)")
        }
    }

    /// Puts the list away, and closes it.
    private var markReviewedButton: some View {
        Button(NewDocumentsCopy.markReviewed) {
            isMarking = true
            Task {
                await onReviewed()
                dismiss()
            }
        }
        .disabled(isMarking)
        .accessibilityIdentifier("settings.updateReview.new.markReviewed")
    }

    /// Opens a document: over the list on iPhone and iPad, so that Back returns to it, and in the reader's window on the
    /// Mac, with the sheet left where it was.
    private func open(_ document: DocumentBrowserEntry) {
        #if os(iOS)
        readingChain = [document]
        #else
        appState.openDocument(document, from: .global, using: openWindow)
        #endif
    }

    /// Reads the volume's outline and puts the documents under its headings. Without an outline they're listed all the same.
    private func readOutline() async {
        let outline = try? await appState.indexingPipeline?.cachedVolumeStructure(forVolumeId: volume.volumeId)
        sections = VolumeUpdateReview.sections(of: volume.documents, in: outline?.sections ?? [])
    }
}
