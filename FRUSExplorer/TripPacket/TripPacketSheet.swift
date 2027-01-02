// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import SwiftUI
import SwiftData
import CoreText
#if os(iOS)
import UIKit
#else
import AppKit
#endif

// MARK: - TripPacketSheet

/// Presents a generated research-trip packet (#830 T-2).
///
/// ## One packet, one way in
/// The Archives Visit editor's Export packet opens it, over the plan it is editing, and
/// nothing else does (`TripPacketEntryPointParityTests`). Project Home makes or opens the
/// project's plan, and a collection's menus add its documents to one; neither opens a packet of
/// its own — a second presenter would be a second place for the packet's honesty rules to be
/// applied differently, and those rules are the whole point of the feature.
///
/// ## Scoping is a render filter, never a rebuild
/// The repository scope and the citation-appendix toggle re-run the exporter over the model
/// already in hand (the export-scoping amendment: "a scoped export is a render filter, not a
/// second pipeline"). The packet is built when it opens, and again when an indexing pass over
/// one of its plan's volumes ends, as after an update (#2368).
///
/// ## Platform-split chrome
/// On iPhone and iPad the packet is the next page of the sheet the visit is in, in that sheet's own
/// `NavigationStack`: Back closes it, both Shares and Options are in its bar, and it commits the
/// topic as it leaves (row L200, #2420). It was a sheet of its own until then, and from a project's
/// home, a sheet too, three stood on one another. macOS keeps the sheet, since a visit has a window
/// there. It is a plain `VStack` that lays its buttons out itself — a header row with the title and
/// the Options menu, the content, and a bottom bar with Share, Share as PDF and a default-button Done,
/// the shape of `ResearchNoteEditorView`'s Mac body (#1377). A macOS sheet has no toolbar of its own: given this sheet's one `NavigationStack`, it
/// drew Done (`.confirmationAction`) and nothing at `.primaryAction` or `.secondaryAction`, so a Mac
/// reader never saw Options, Share or Share as PDF. The content, the Options menu and the two
/// `ShareLink`s are one declaration each; only their container differs by platform.
/// `MacSheetToolbarPlacementAuditTests` fails a Mac sheet's toolbar item anywhere but
/// `.confirmationAction` or `.cancellationAction`, unless its `pendingMacChecks` lists the view.
///
/// Version history:
///   1.0 — Session 2026-08-22: #830 T-2
///   1.1 — Session 2026-08-23: #830 — the roster's citations come from the real formatter
///          (the data source gains the manifest map), and a PDF share rides beside the
///          plain-text one — the SAME string paginated, never a second composition
///   1.2 — Archive Visits Phase 0: (a) the sheet takes a ``TripPacketSeed`` — a document list,
///          or a Collection resolved HERE, so a smart (saved-search) collection finally has a
///          route and excerpt entries count as the documents they quote; one sheet stays the
///          one place the packet's rules are applied. (b) The inquiry's topic sentence gains
///          its editor — `TripPacketTopicSentence.edited` was designed for exactly this and
///          written by nothing; the drafts send what the researcher types here, never the
///          stored project note. (c) The empty state stopped naming a cause it cannot have:
///          it is reachable only with an empty reading list or no search index, never by
///          "no source notes" (that case builds a real packet with a help-me-locate list).
///   1.3 — Archive Visits Phase 1: the visit-date bar leaves with chapter 1 (its checklist
///          was the only reader of the date); the share surface gains the repository scope
///          (§3's export-scoping amendment), each facility's inquiry draft gains its own
///          Copy (a draft's whole purpose is to be pasted into one email), and the citation
///          appendix becomes an opt-in toggle, default off (§3a)
///   1.4 — Archive Visits Phase 3: the `.plan` seed — derivation through the editor's own
///          path, topic edits persisting to `plan.inquiryText`, and the 1f deliverables
///          section writing the plan's stored toggles rather than sheet-local state
///   1.5 — #1366: the seeded caption shows while the topic field still reads the project's
///          research question, which the plan editor now passes (it passed `nil`, so the
///          caption could never appear)
///   1.6 — #1366 review, round 2: a `.plan` rebuild opens its topic field through
///          `TripPacketTopicSentence.openPlanDraft`, from the plan's stored topic alone, so the
///          no-render-time-seed rule is driven by a test rather than living in the view
///   1.7 — #1377: a macOS body that is a plain `VStack` — header row with the Options menu, bottom
///          bar with both Shares and a default-button Done — so the Mac shows the controls its
///          sheet's toolbar dropped; Done on both platforms commits a topic edit the debounce has
///          not yet taken before it closes
///   1.8 — #1459: Options ▸ Repository and Copy inquiry draft list every repository the export
///          includes a target at (`TripPacketExporter.offeredRepositories`, review round 1),
///          presidential libraries included, and a copied draft applies the plan's exclusions
///          (`TripPacketExporter.copiedInquiryDraft`)
///   1.9 — #1423: the sheet takes its `ArchiveVisitPlan` directly. `TripPacketSeed`'s `.documents`
///          and `.collection` cases, `resolveSeedDocuments()`, the non-plan half of `rebuild()`
///          and the smart-search empty state they alone could reach are deleted: nothing
///          constructed either seed, and on those paths the project's question seeded the topic
///          at render time, which #1366 had stopped on the plan path
///   2.0 — #1619 (#1558's reading): `TripPacketSeed.resolve` throws why a smart collection's
///          search could not run, where it returned `nil` and its three callers said nothing
///   2.1 — 2026-11-23 (FRUS Explorer Light, S30a): `TripPacketSeed` and `TripPacketPDFRenderer` are declared
///          in FRUSCoreKit (`TripPacketSheetRules.swift`) with the static collection's seeds, over values, and
///          the PDF's file name; this file extends them with the smart collection's resolution and the drawing
///   2.2 — 2026-12-28 (row L186, #2368): the packet is built again when a pass over one of the plan's volumes ends, with the
///          one on screen left there until the new one takes its place. It kept the old index's records until the sheet was
///          opened again
///   2.3 — 2026-12-30 (row L210, the owner's answer 1069): where the index can't be read no packet is made, and the sheet
///          says so, with *Retry*. It made one without what wasn't read
///   2.4 — 2026-12-31 (row L200, #2420): on iPhone and iPad the packet is the next page of the visit's own sheet, called
///          **Packet**, which Back closes. A topic edit the debounce has not yet taken is committed as the page leaves, where
///          Done committed it (`commitTopic()`)
///   2.5 — L212: the topic field follows what another device makes of the plan's topic, where nobody has changed it here, and each
///          switch of What to Include is the plan's own. The sheet held a copy of the four and wrote them all when one was turned

/// The app's half of ``TripPacketSeed``, declared in FRUSCoreKit with the static collection's rule
/// (`TripPacketSheetRules.swift`): a collection as the app stores it, smart or static.
extension TripPacketSeed {

    /// Resolves a collection to its reading list — the ONE membership rule every add-to-plan
    /// flow shares (Phase 3 factored it out of the sheet): smart → the export's own
    /// `smartRefs`; static → documents + excerpts through ``staticSeedDocuments(from:)``.
    ///
    /// Throws when a smart collection's search cannot run: the export's own errors, "Search is
    /// not ready yet" before the index has opened and "The linked saved search could not be
    /// found" after it was deleted (`CollectionResolveError`), or the search's own. Its three
    /// callers, the iOS editor's two Add menus and the Mac Collections window's, show the
    /// message in an alert. Until #1619 this returned `nil` and they returned without a word,
    /// so Add to Archives Visit… did nothing and said nothing (#1558's reading).
    @MainActor
    static func resolve(collection: Collection, appState: AppState,
                        modelContext: ModelContext)
        async throws -> [(volumeId: String, documentId: String)] {
        if collection.savedSearchId != nil {
            let resolver = CollectionContentResolver(appState: appState,
                                                     modelContext: modelContext)
            let refs = try await resolver.smartRefs(for: collection)
            return refs.sorted { $0.sortOrder < $1.sortOrder }
                .map { (volumeId: $0.volumeId, documentId: $0.documentId) }
        }
        return staticSeedDocuments(from: collection.documentEntries ?? [])
    }
}

struct TripPacketSheet: View {

    /// The Archives Visit plan the packet is built over. Its seeds resolve through the plan's own
    /// contribution flags via `ArchiveVisitDerivation` — the derivation the editor renders from —
    /// and the sheet's topic edits and deliverable toggles PERSIST to it rather than living for
    /// the sheet's lifetime. The only thing a packet is built over, since #1423.
    let plan: ArchiveVisitPlan
    /// Names the packet, and seeds nothing else.
    let title: String
    /// The project's research question. It seeds nothing — the plan's own `inquiryText` is the
    /// topic (#1366) — and only decides the caption, which says "Seeded from your project’s
    /// research question" while the field still reads it.
    let researchQuestion: String?

    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    #if os(macOS)
    @Environment(\.dismiss) private var dismiss
    #endif

    /// Why there is no packet, when there is none — each state names its actual cause.
    enum UnavailableReason {
        /// The plan holds no documents.
        case noDocuments
        /// `appState.indexingPipeline` is nil — nothing can be read.
        case indexUnavailable
        /// The index is open and couldn't be read (L210): no packet is made with its targets missing.
        case unread
    }

    @State private var packet: String?
    /// The packet paginated as a PDF, regenerated with the packet itself.
    @State private var packetPDF: URL?
    /// The built model, held so the topic-sentence edit re-renders WITHOUT a rebuild.
    @State private var model: TripPacketModel?
    /// The inquiry topic sentence as typed; committed to `model.topicSentence.edited`.
    @State private var topicDraft = ""
    /// Debounces the re-render while typing — the export is cheap, the PDF is not.
    @State private var topicRenderTask: Task<Void, Never>?
    @State private var unavailableReason: UnavailableReason?
    /// The repository scope — `nil` renders the whole plan (the default and the master
    /// reference); a facility name renders that repository's self-contained slice.
    @State private var facilityScope: String?
    /// The plan's stored per-target state, derived alongside the model.
    @State private var overlay: ArchiveVisitOverlay?
    /// The plan's seed-coverage numbers, for the 1h documents line.
    @State private var seedCoverage: (seeded: Int, indexed: Int)?
    @State private var isBuilding = true

    var body: some View {
        #if os(macOS)
        // #1377: a macOS sheet has no toolbar of its own, so every control is placed here — the
        // Options menu beside the title, both Shares and Done in the bottom bar.
        VStack(spacing: 0) {
            HStack {
                Text(String(localized: "packet.title", defaultValue: "Archives Visit"))
                    .font(.headline)
                Spacer()
                if model != nil {
                    optionsMenu
                        .fixedSize()
                }
            }
            .padding(20)
            Divider()
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            Divider()
            HStack {
                if let packet { textShareLink(packet) }
                if let packetPDF { pdfShareLink(packetPDF) }
                Spacer()
                Button(String(localized: "common.done", defaultValue: "Done")) { finish() }
                    .keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
        }
        .frame(minWidth: 620, minHeight: 640)
        #else
        // A page of the sheet the visit is in, which Back closes (row L200, #2420). It was a sheet of its own, so from a project's
        // home three stood on one another.
        content
            .navigationTitle(String(localized: "packet.page.title", defaultValue: "Packet"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if let packet {
                    ToolbarItem(placement: .primaryAction) { textShareLink(packet) }
                }
                if let packetPDF {
                    ToolbarItem(placement: .primaryAction) { pdfShareLink(packetPDF) }
                }
                if model != nil {
                    ToolbarItem(placement: .secondaryAction) { optionsMenu }
                }
            }
            .onDisappear { commitTopic() }
        #endif
    }

    /// The packet with its topic editor, or the state that says why there is none, together with
    /// the lifecycle that builds and re-renders it. Both platforms' chrome wrap this one view.
    private var content: some View {
        Group {
            if isBuilding {
                BootPlaceholderView(detail: String(
                    localized: "packet.building",
                    defaultValue: "Reading your documents’ source notes…"))
            } else if let packet {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        topicEditor
                        Divider()
                        Text(packet)
                            .font(.system(.footnote, design: .monospaced))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding()
                    }
                }
            } else {
                // Each unavailable state names its ACTUAL cause. The old single message
                // ("none of these documents has an indexed source note") described a state
                // this branch cannot be shown in — a no-source-notes reading list builds a
                // real packet whose inquiry lists them as help-me-locate items.
                switch unavailableReason {
                case .indexUnavailable:
                    ContentUnavailableView(
                        String(localized: "packet.empty.noIndex.title",
                               defaultValue: "The search index isn’t ready"),
                        systemImage: "doc.text.magnifyingglass",
                        description: Text(String(
                            localized: "packet.empty.noIndex.message",
                            defaultValue: "The packet reads source notes from the search index, which isn’t available yet. Finish indexing and try again.")))
                        .givesWayToIndexFailure(in: appState)
                case .unread:
                    UnreadListView(sentence: FailureWords.sourceNotesNotRead) { Task { await rebuild() } }
                case .noDocuments, nil:
                    ContentUnavailableView(
                        String(localized: "packet.empty.title", defaultValue: "Nothing to plan yet"),
                        systemImage: "doc.text.magnifyingglass",
                        description: Text(String(
                            localized: "packet.empty.noDocuments.message",
                            defaultValue: "This plan has no documents. Add some, and the packet will list the records behind them.")))
                }
            }
        }
        // As the packet opens, and again when a pass over one of the plan's volumes ends (#2368): the plan editor behind it
        // keys its own derivation on the same passes.
        .task(id: ArchiveVisitDerivation.inputSignature(plan: plan, indexedVolumeIds: appState.indexedVolumeIds)
            .indexPasses(in: appState.finishedIndexingPasses)) {
            await rebuild()
        }
        // Scope and deliverables are render filters over the model already in hand — the
        // export-scoping amendment's whole point. Neither rebuilds. A deliverable is the plan's (1f),
        // and is drawn again whoever changes it.
        .onChange(of: facilityScope) { _, _ in if let model { render(model) } }
        .onChange(of: plan.deliverables) { _, _ in if let model { render(model) } }
    }

    /// Shares the packet as plain text — the format the inquiry drafts must survive in, since
    /// they are pasted into a mail client.
    private func textShareLink(_ packet: String) -> some View {
        ShareLink(item: packet) {
            Label(String(localized: "packet.share", defaultValue: "Share"),
                  systemImage: "square.and.arrow.up")
        }
    }

    /// Shares the same text paginated as a PDF, for printing and filing. It rides beside the
    /// plain-text share, never instead of it.
    private func pdfShareLink(_ packetPDF: URL) -> some View {
        ShareLink(item: packetPDF) {
            Label(String(localized: "packet.share.pdf", defaultValue: "Share as PDF"),
                  systemImage: "doc.richtext")
        }
    }

    /// Writes a topic edit still inside ``scheduleTopicRender()``'s half-second debounce, as the packet closes: on **Done** in
    /// the Mac's sheet, and as the page leaves on iPhone and iPad. So closing never races the debounce for what was just typed.
    private func commitTopic() {
        topicRenderTask?.cancel()
        if let model,
           TripPacketTopicSentence.isUncommitted(draft: topicDraft, edited: model.topicSentence.edited) {
            applyTopicEdit()
        }
    }

    #if os(macOS)
    /// Closes the sheet: **Done**, and Return, since Done is the default button (#1377).
    private func finish() {
        commitTopic()
        dismiss()
    }
    #endif

    /// The repositories the built model can scope or draft for, in section order — the list the
    /// packet's header counts, with the plan's exclusions applied
    /// (`TripPacketExporter.offeredRepositories`, #1459 review, round 1), so a repository whose
    /// every target the reader excluded is offered neither for scoping nor for Copy.
    private var facilities: [String] {
        guard let model else { return [] }
        return TripPacketExporter.offeredRepositories(model: model, overlay: overlay)
    }

    /// The export options: the repository scope (the export-scoping amendment — a
    /// single-repository export is a self-contained artifact, so no one divides one by
    /// hand), each facility's own Copy for its inquiry draft, and the citation appendix.
    @ViewBuilder
    private var optionsMenu: some View {
        Menu {
            Picker(String(localized: "packet.scope.picker", defaultValue: "Repository"),
                   selection: $facilityScope) {
                Text(String(localized: "packet.scope.all", defaultValue: "All repositories"))
                    .tag(String?.none)
                ForEach(facilities, id: \.self) { facility in
                    Text(facility).tag(String?.some(facility))
                }
            }
            if !facilities.isEmpty {
                Section(String(localized: "packet.copyDraft.section",
                               defaultValue: "Copy inquiry draft")) {
                    ForEach(facilities, id: \.self) { facility in
                        Button(facility) { copyDraft(for: facility) }
                    }
                }
            }
            // 1f: the full per-plan deliverables — what to include travels WITH the plan.
            Section(String(localized: "packet.deliverables.section",
                           defaultValue: "What to Include")) {
                Toggle(String(localized: "packet.deliverables.links",
                              defaultValue: "Repository visit-planning links"),
                       isOn: including(\.includeLinks))
                Toggle(String(localized: "packet.deliverables.targets",
                              defaultValue: "Target list"),
                       isOn: including(\.includeTargets))
                Toggle(String(localized: "packet.deliverables.inquiry",
                              defaultValue: "Inquiry email drafts"),
                       isOn: including(\.includeInquiry))
                Toggle(String(localized: "packet.appendix.crib",
                              defaultValue: "NARA citation guidance"),
                       isOn: including(\.includeCitationCrib))
            }
        } label: {
            Label(String(localized: "packet.options", defaultValue: "Options"),
                  systemImage: "slider.horizontal.3")
        }
    }

    /// Copies one facility's inquiry draft to the pasteboard — a draft's entire purpose is
    /// to be pasted into an email to that one archivist, so it must not need carving out of
    /// the grouped document by hand.
    private func copyDraft(for facility: String) {
        guard let model else { return }
        let draft = TripPacketExporter.copiedInquiryDraft(model: model, projectName: title,
                                                          overlay: overlay, repository: facility)
        #if os(iOS)
        UIPasteboard.general.string = draft
        #else
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(draft, forType: .string)
        #endif
    }

    /// The inquiry's topic sentence, editable in place (Phase 0 — the missing
    /// `TripPacketTopicSentence.edited` writer). The caption states the rule that is the whole
    /// point: the drafts send what is typed HERE, never the stored project note — the note is
    /// internal, the draft is an email to reference staff.
    @ViewBuilder
    private var topicEditor: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(String(localized: "packet.topic.header", defaultValue: "Inquiry topic sentence"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
            TextField(String(localized: "packet.topic.field", defaultValue: "Topic sentence"),
                      text: $topicDraft,
                      prompt: Text(TripPacketTopicSentence.placeholder),
                      axis: .vertical)
                .textFieldStyle(.roundedBorder)
                .lineLimit(2...5)
                .onChange(of: topicDraft) { _, _ in scheduleTopicRender() }
                .onSubmit { applyTopicEdit() }
            // #1366: seeded only while the field still reads the question — the old test of the
            // question alone was never true (the one construction passed `nil`), and would now
            // caption a rewritten topic as the project's.
            Text(TripPacketTopicSentence.showsSeededCaption(draft: topicDraft,
                                                            researchQuestion: researchQuestion)
                 ? String(localized: "packet.topic.caption.seeded",
                          defaultValue: "Seeded from your project’s research question — edit freely. The drafts include what you write here, never the stored note.")
                 : String(localized: "packet.topic.caption.unseeded",
                          defaultValue: "The inquiry drafts include what you write here."))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .onChange(of: plan.inquiryText) { _, stored in followTopic(stored) }
    }

    /// Takes into the field what another device has made of the plan's topic while the packet stands open, unless the field holds
    /// something that hasn't been committed yet (L212). The field went on showing the older words, and a letter typed there saved
    /// them over the newer.
    private func followTopic(_ stored: String?) {
        guard !TripPacketTopicSentence.isUncommitted(draft: topicDraft, edited: model?.topicSentence.edited) else { return }
        topicDraft = stored ?? ""
    }

    /// Debounce the re-render while typing: the export is a cheap string build, the PDF is not.
    private func scheduleTopicRender() {
        topicRenderTask?.cancel()
        topicRenderTask = Task {
            try? await Task.sleep(nanoseconds: 500_000_000)
            guard !Task.isCancelled else { return }
            applyTopicEdit()
        }
    }

    /// Writes the draft into the model's `edited` slot and re-renders — no rebuild, the model
    /// is already assembled; only the export string and its PDF change. The edit also PERSISTS
    /// to `plan.inquiryText` — the whole reason the plan carries the field: the draft survives
    /// the packet, and re-opens identically on another device. A topic that the plan has already,
    /// as when the packet opens or another device wrote it, isn't written again.
    private func applyTopicEdit() {
        guard var model else { return }
        let trimmed = topicDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let topic = trimmed.isEmpty ? nil : topicDraft
        model.topicSentence.edited = topic
        self.model = model
        if plan.inquiryText != topic {
            plan.inquiryText = topic
            try? modelContext.save()
        }
        render(model)
    }

    /// One render path for build, edit, scope, and appendix, so no pair can compose differently.
    private func render(_ model: TripPacketModel) {
        var exporter = TripPacketExporter(model: model, projectName: title)
        exporter.facilityScope = facilityScope
        exporter.deliverables = plan.deliverables
        exporter.overlay = overlay
        if let seedCoverage {
            exporter.seededDocumentCount = seedCoverage.seeded
            exporter.resolvedDocumentCount = seedCoverage.indexed
        }
        exporter.generatedOn = Date()
        let rendered = exporter.export()
        packet = rendered
        packetPDF = TripPacketPDFRenderer.render(packet: rendered, title: title)
    }

    /// One of the plan's switches (1f: they are part of the plan, not an app preference), saved as it's turned.
    private func including(_ part: WritableKeyPath<ArchiveVisitDeliverables, Bool>) -> Binding<Bool> {
        Self.including(part, of: plan) { try? modelContext.save() }
    }

    /// One switch of `plan`, read from it and written into what it has now, so that turning one leaves the others as another device
    /// has set them (L212).
    static func including(_ part: WritableKeyPath<ArchiveVisitDeliverables, Bool>, of plan: ArchiveVisitPlan,
                          save: @escaping () -> Void) -> Binding<Bool> {
        Binding(get: { plan.deliverables[keyPath: part] }, set: { isOn in
            plan.deliverables[keyPath: part] = isOn
            save()
        })
    }

    /// Builds the packet from the plan.
    ///
    /// One path, since #1423: the plan derives through `ArchiveVisitDerivation`, the derivation
    /// the editor renders from, so the sheet and the plan editor cannot disagree about a plan's
    /// targets. There was a second half, for a document-list or collection seed, that built
    /// through `TripPacketBuilder.build(documents:researchQuestion:)` and so let the project's
    /// question seed the topic at render time; nothing constructed either seed.
    ///
    /// A packet on screen stays there until the new one takes its place, so a rebuild moves neither the reader's place in
    /// it nor the topic they are typing (#2368).
    private func rebuild() async {
        if packet == nil { isBuilding = true }
        // A run that a newer one has replaced ends without a word, as the plan editor's derivation does.
        defer { if !Task.isCancelled { isBuilding = false } }
        unavailableReason = nil
        guard let pipeline = appState.indexingPipeline else {
            packet = nil
            packetPDF = nil
            model = nil
            unavailableReason = .indexUnavailable
            return
        }
        // The same manifest set CollectionContentResolver batches, keyed once — what lets
        // the roster's citations come from the real formatter rather than the fallback.
        let manifest = appState.manifestStore.catalogueEntries
        let dataSource = TripPacketDataSource(
            pipeline: pipeline,
            manifestMap: Dictionary(manifest.map { ($0.volumeId, $0) },
                                    uniquingKeysWith: { first, _ in first }))

        // The plan derives through the ONE derivation path the editor renders from, and its
        // inquiry text loads into the sheet's state.
        guard !(plan.documents ?? []).isEmpty else {
            packet = nil
            packetPDF = nil
            model = nil
            unavailableReason = .noDocuments
            return
        }
        let derived = await ArchiveVisitDerivation.derive(
            plan: plan,
            indexedVolumeIds: Set(appState.indexedVolumeIds),
            dataSource: dataSource)
        guard !Task.isCancelled else { return }
        guard dataSource.reads.failure == nil else {
            packet = nil
            packetPDF = nil
            model = nil
            unavailableReason = .unread
            return
        }
        overlay = derived.overlay
        seedCoverage = (seeded: derived.seededDocumentCount,
                        indexed: derived.indexedDocumentCount)
        var planModel = derived.model
        // A live sheet edit wins over the stored text until committed, so a rebuild does not
        // discard what the researcher is typing; with no live edit, mirror the stored text — and
        // only that: `researchQuestion` is not a seed here (#1366). The rule is the model's, so
        // a test can drive it.
        let opened = planModel.topicSentence.openPlanDraft(draft: topicDraft,
                                                           stored: plan.inquiryText)
        if opened != topicDraft { topicDraft = opened }
        model = planModel
        // A re-derived plan can lose the scoped facility; falling back to the whole plan beats
        // rendering an empty slice under a stale heading.
        if let scope = facilityScope, !facilities.contains(scope) { facilityScope = nil }
        render(planModel)
    }
}

// MARK: - TripPacketPDFRenderer

/// The app's half of ``TripPacketPDFRenderer``, declared in FRUSCoreKit with the PDF's file name
/// (`TripPacketSheetRules.swift`): the drawing, through CoreText.
extension TripPacketPDFRenderer {

    /// Renders the packet to a temporary PDF, or `nil` when the context cannot be made.
    ///
    /// - Parameters:
    ///   - packet: The exporter's plain-text output.
    ///   - title: Names the file, through `fileName(title:)`.
    /// - Returns: A `file://` URL in the temporary directory.
    static func render(packet: String, title: String) -> URL? {
        var pageRect = CGRect(x: 0, y: 0, width: 612, height: 792)   // US Letter, points
        let textRect = pageRect.insetBy(dx: 54, dy: 54)              // 0.75" margins

        let font = CTFontCreateWithName("Menlo" as CFString, 9, nil)
        let attributed = NSAttributedString(
            string: packet,
            attributes: [
                NSAttributedString.Key(kCTFontAttributeName as String): font,
                NSAttributedString.Key(kCTForegroundColorAttributeName as String):
                    CGColor(gray: 0, alpha: 1),
            ])
        let framesetter = CTFramesetterCreateWithAttributedString(attributed)

        let url = FileManager.default.temporaryDirectory.appendingPathComponent(fileName(title: title))
        guard let consumer = CGDataConsumer(url: url as CFURL),
              let context = CGContext(consumer: consumer, mediaBox: &pageRect, nil) else {
            return nil
        }

        var location = 0
        let length = attributed.length
        var pages = 0
        // The page cap is a runaway guard, not a feature limit: at ~60 lines a page it
        // sits far above any packet a reading list can produce.
        while location < length && pages < 500 {
            context.beginPDFPage(nil)
            let path = CGPath(rect: textRect, transform: nil)
            let frame = CTFramesetterCreateFrame(
                framesetter, CFRange(location: location, length: 0), path, nil)
            CTFrameDraw(frame, context)
            context.endPDFPage()
            let visible = CTFrameGetVisibleStringRange(frame)
            // Always advances, so a zero-visible frame (a degenerate rect) cannot loop.
            location += max(visible.length, 1)
            pages += 1
        }
        context.closePDF()
        return url
    }
}
