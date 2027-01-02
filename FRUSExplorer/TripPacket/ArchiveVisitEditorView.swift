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

// MARK: - ArchiveVisitEditorView

/// The plan editor — a TARGET list, not a document list (design §4, artboard 1b), with the
/// seed list as its secondary tab (1d).
///
/// ## The honesty rules this screen carries
/// - **Claim counts never sum** (§3d): a target reads "drawn from 3 · pointed at by 2", and the
///   two lists render under their own labeled headings with verbatim context.
/// - **Restriction is a line, not a badge**: worst covered status + the series it belongs to +
///   the unmeasured claimant count.
/// - **A claim with nothing behind it never renders a dead control** (1d): an absent half is a
///   caption, and a document with both halves off carries the contributes-nothing warning.
/// - **Orphans are kept and labeled, never deleted**: a stored row whose key no longer derives
///   from the seeds renders under its own heading with its tier and notes intact, and so does a
///   row that answers for a target another stored row is shown on (decision 62), naming it.
/// - **Coverage in both numbers, orange when incomplete** — the `WorkingCorpusResolver` grammar.
///
/// State mutations write the plan (minting overlay rows through `targetState(forKey:resolvedBy:…)` — §2a:
/// a row exists only once the user gives a target state) and re-derive through the ONE
/// derivation path the list row and the export sheet also use.
///
/// Version history:
///   1.0 — Archive Visits Phase 3: initial implementation
///   1.1 — Archive Visits UI pass (adversarial review vs the Collections-editor conventions):
///         macOS drops the in-body header for toolbar chrome (tab picker at `.principal`,
///         filters in a toolbar menu, checkbox toggles, Rename… in the More menu) and is
///         hosted by `MacArchiveVisitManagerView` as a detail pane; iOS buffers the inline
///         rename and consolidates the compact toolbar into one labeled menu. Citations
///         render their Markdown italics instead of literal underscores, counts go through
///         `.formatted()`, seed/tier rows gain context menus and `.onDelete`, stale filters
///         reset after derivation, and destructive orphan-state removal confirms first.
///   1.2 — #1366: Re-seed from Project also offers the project's current research question to
///         the inquiry topic (filled when empty, confirmed before it replaces other text), and
///         the packet sheet is handed that question so its seeded caption can appear.
///   1.3 — #1366 review: Re-seed from Project is offered only while the plan's project exists
///         (a `@Query` of projects, so a delete hides it at once); the replace-the-topic question
///         is an alert, which iPad centres, not a confirmation dialog, which iPad drew as a
///         popover pointing at the whole editor (#1357's class); its cancel button reads
///         "Keep Current Topic", since the topic may be the project's old question, not the reader's.
///   1.4 — #1366 review, round 2: the replace-the-topic message sets each quoted text in a
///         paragraph of its own, so a question's own "?" is never followed by a full stop.
///   1.5 — #1421 review: every state write resolves its target through the rendered overlay
///         (`targetState(forKey:resolvedBy:…)`), so a target whose row was minted before the
///         v59 re-index re-spelled its key updates that row instead of minting a second one.
///   1.6 — #1378: on the Mac the ⋯ menu also carries Export packet, since the window can be
///         narrower than its toolbar; every Export packet control runs one action under one
///         disabled rule; and the toolbar button, icon-only on the Mac, carries a tooltip, as
///         Filter, About research targets and the ⋯ menu now do too (review, round 1).
///   1.7 — #1458: the Targets list's sections and its summary line read one rule
///         (`ArchiveVisitCounts`), so the summary counts every repository section drawn,
///         presidential libraries included; a section header finds its links by its exact name.
///   1.8 — #1456: the derivation re-runs when the plan changes from outside — another window's Add
///         to Archives Visit, a seed's volume finishing indexing — keyed on
///         `ArchiveVisitDerivation.inputSignature` beside the editor's own counter. #1462: on the Mac
///         no sheet hosts the editor any more; Project Home and Review Changes open the plan in the
///         Archives Visits window, whose frame and toolbar are the editor's only size and chrome.
///   1.9 — #1692: a collection target whose documents cite several lots lists each lot with its
///         own records line and access line, the packet's own lines (`Target.lots`).
///   1.10 — decision 62 (A15): Stored targets also lists each row that answers for a target another
///         stored row is shown on, naming the target and saying when the row had excluded its own.
///   1.11 — 2026-11-24 (FRUS Explorer Light, S30b): a target's tier, exclusion and note are written by the
///         plan (`setTier`, `setIncluded`, `setNote`), through FRUSCoreKit's rules, and a rename's draft is
///         read by its rule (`ArchiveVisitPlanWrites.name(fromDraft:)`); nothing the editor does changes.
///   1.12 — 2026-11-26 (L26, decision 191): a seed's reference count reads the packet's channel through
///         `ExternalCitation.isInPacketChannel`, which leaves out the Central Foreign Policy File as well.
///   1.13 — 2026-11-28 (L63, decision 235): a seed's reference count takes a footnote's central-file class, as
///         the packet does, and the corpus-wide sparsity caption is measured again (35,749 of 321,749).
///   1.14 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`, and a
///         verb or pronoun a count governs agrees with it (the owner's answer 668)
///   1.15 — 2026-12-22 (row L162, the owner's answer 732): the derivation runs again when a seed's volume is indexed
///         again, as after an update, where an open editor kept the old index's targets and counts; and a derivation
///         that a newer one has replaced writes nothing
///   1.16 — 2026-12-21 (row L169, the owner's answer 728): the comma after a stored target's name goes inside its
///         closing quotation mark
///   1.17 — L173 (the owner's answer 799): an index that would not open is said, where the targets were derived for
///          good
///   1.18 — 2026-12-23 (row L175, the owner's answers 816 to 818): a document whose volume isn't indexed here says that, and
///         not that it has no notes, and keeps its two switches; a stored target has a name and says why it is there; the
///         records the Department of State still holds have a section; and the two counts and the filter are named as the
///         packet names them, with Named In, Source Notes and Footnotes for Claim, Drawn from and Pointed at
///   1.19 — 2026-12-23 (row L175, the owner's answer 819): a target lists its first eight documents, and its first eight citations,
///         and a button lists them all, where a line said that the packet has the same short list; and footnotes are counted,
///         not the citations in them
///   1.20 — 2026-12-28 (row L182, the owner's answer 930, "By series"; issues 2347 and 2389): a National Archives series lists its
///         boxes, and each of its lots its own; an access line has the warning color only where it asks something of the
///         reader, and an unrestricted series' has the other lines'; and a stored target whose documents are now in several
///         targets says which
///   1.21 — 2026-12-28 (row L182): a target that FRUS cites at the Washington National Records Center says so
///   1.22 — 2026-12-28 (row L182, the owner's answer 949): a library's collection lists its boxes too, the first six lines of them
///         and a button for the rest; and so do a lot cited through the Department of State and an agency's own files
///   1.23 — 2026-12-28 (row L182, the owner's answer 950): the Central Intelligence Agency's records have a section of their own, which
///         says where they are and how to ask for them, with a link to CREST, and a target for each job number
///   1.24 — 2026-12-30 (row L210, the owner's answer 1069): source notes that can't be read are said, with *Retry*, where each
///         document was said to have none and each stored target to belong to nothing any more
///   1.25 — 2026-12-30 (row L196, the owner's answer 1035): on the Mac *Set tier* has one arrow
///   1.26 — 2026-12-31 (row L200): what runs the derivation again is a view behind the editor (`DerivationWatch`), so a volume
///         finishing indexing no longer draws the editor and the sheet over it again. On iPhone and iPad the packet is the next
///         page of the sheet the visit is in, and no longer a sheet over it (#2420)
///   1.27 — L212: the name field on an iPhone and an iPad follows a name that another device gives the plan, where nobody has
///         typed there. Return in it put the old one back
struct ArchiveVisitEditorView: View {

    let plan: ArchiveVisitPlan

    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    /// Routes a seed row's Open Document (#755's rule: every document list reaches the reader).
    @Environment(\.openWindow) private var openWindow
    @Environment(\.sceneID) private var sceneID
    /// Every project, read by ``ArchiveVisitPlan/owningProject(among:)`` to decide whether the plan's
    /// project still exists. A `@Query`, not a fetch, because a fetch made in the body is never
    /// re-run when a project is deleted or merged away, and Re-seed from Project would stay on the
    /// menu with nothing behind it (#1366 review).
    @Query private var projects: [Project]
    /// The reader's text size: at an accessibility size a target's name has a line of its own, over its tier.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    #if os(iOS)
    /// Compact width consolidates the toolbar into one labeled menu (the Collections
    /// editor's `collectionAuthoringToolbar` rule).
    @Environment(\.horizontalSizeClass) private var sizeClass
    #endif

    /// The two tabs (1b/1d).
    private enum Tab: Hashable { case targets, documents }
    /// The tier filter's three shapes.
    private enum TierFilter: Hashable { case all, tier(UUID), unprioritized }
    /// The claim filter (1b's chips).
    private enum ClaimFilter: Hashable { case all, drawnFrom, pointedAt }

    /// Per-seed facts for the Documents tab — which halves exist, and the row's label
    /// (the document's header + volume title; the full publication citation is
    /// export-grade verbosity in a row list, and its Markdown markers rendered literally).
    struct SeedFacts: Equatable {
        var header: String?
        var volumeTitle: String?
        var hasSourceNote: Bool
        var referenceCount: Int
        /// Whether this device has indexed the document's volume, without which the two above say nothing.
        var isIndexed: Bool

        /// One half of the document's row: a switch for what its notes offer, or the sentence that says they offer nothing.
        enum Half: Equatable {
            case offered(String)
            case nothing(String)
        }

        /// The half for the document's own source note. A document of a volume this device hasn't indexed prints notes that the
        /// app can't read here, so both its halves are switches: the plan is on the reader's other devices too (row L175). The
        /// row drew neither, and said that the document carried no note.
        var source: Half {
            isIndexed && !hasSourceNote
                ? .nothing(String(localized: "archiveVisit.document.noSource", defaultValue: "This document carries no source note"))
                : .offered(Self.sourceLabel)
        }

        /// The half for the references in its footnotes, counted only where they were read.
        var references: Half {
            guard isIndexed else { return .offered(Self.referencesLabel) }
            guard referenceCount > 0 else {
                return .nothing(String(localized: "archiveVisit.document.noRefs",
                                       defaultValue: "This document’s footnotes cite no unprinted records that the app can list as targets"))
            }
            return .offered(String(format: String(localized: "archiveVisit.document.refs.counted %lld",
                                                  defaultValue: "Unprinted references · %lld"), Int64(referenceCount)))
        }

        /// What the row says above both where the volume isn't indexed.
        var unread: String? {
            isIndexed ? nil : String(localized: "archiveVisit.document.notIndexed",
                                     defaultValue: "This volume isn’t indexed on this device, so the app can’t read this document’s notes")
        }

        /// The switches' labels, which the row also draws until it has the facts.
        static var sourceLabel: String { String(localized: "archiveVisit.document.source", defaultValue: "Archival source") }
        static var referencesLabel: String { String(localized: "archiveVisit.document.refs", defaultValue: "Unprinted references") }
    }

    /// A target's list of documents or of citations, the first eight until the reader asks for the rest (row L175, the owner's
    /// answer 819), or its lines of boxes, the first six (row L182, answer 949).
    struct SeedingLists {
        /// Which of a target's lists.
        enum Kind: String {
            case documents, citations, boxes

            /// How many entries it opens on.
            var limit: Int { self == .boxes ? ArchiveVisitCopy.boxLineLimit : TripPacketExporter.seedingRowLimit }
        }

        private var whole: Set<String> = []

        /// The entries a target's list draws, and whether a button offers the rest.
        func shown<Entry>(of all: [Entry], _ kind: Kind, target: String) -> (entries: ArraySlice<Entry>, hasMore: Bool) {
            guard all.count > kind.limit, !whole.contains(Self.key(kind, target)) else { return (all[...], false) }
            return (all.prefix(kind.limit), true)
        }

        /// Lists every entry from now on.
        mutating func showAll(_ kind: Kind, target: String) { whole.insert(Self.key(kind, target)) }

        private static func key(_ kind: Kind, _ target: String) -> String { "\(kind.rawValue)|\(target)" }
    }

    @State private var tab: Tab = .targets
    @State private var derived: ArchiveVisitDerivation.Derived?
    @State private var seedFacts: [String: SeedFacts] = [:]
    @State private var seedingLists = SeedingLists()
    /// The live index's pointed-at sparsity (Phase 4): documents with lot/library footnote
    /// references over all indexed documents — the measured local fact the sparsity
    /// captions state beside the corpus-wide claim. `nil` until measured.
    @State private var sparsity: (withReferences: Int, indexed: Int)?
    @State private var isDeriving = true
    /// Whether the last derivation couldn't read the index (L210). Both tabs give way to a page that says so: the targets
    /// would lack what wasn't read, and a document would be said to have no notes.
    @State private var isUnread = false
    /// Bumped on the editor's own plan mutations, the tier sheet's dismiss and the index boot. The
    /// derivation task is keyed on it together with the plan's ``ArchiveVisitDerivation/InputSignature``
    /// (``DerivationKey``), because a write from anywhere else never moves it (#1456).
    @State private var revision = 0

    /// What the derivation task is keyed on (#1456).
    ///
    /// `revision` alone moved only on this editor's own writes, so seeds added from another window's
    /// Add to Archives Visit and a seed's volume finishing indexing left the screen on the derivation
    /// of the plan as it had been — "No targets derive from these documents" over a plan with six.
    /// The signature is everything the derivation reads from the plan, and which seed volumes are
    /// indexed, so either moves the key; an indexed volume no seed lives in does not. It does not
    /// carry the index's content (``ArchiveVisitDerivation/InputSignature`` says why), so the passes
    /// over the seeds' volumes stand beside it: until row L162 a seed's volume indexed again, as after
    /// an update, left the old targets on screen. State that arrives through iCloud moves the key only
    /// if SwiftData reports the merged rows to this body, which is unchecked.
    private struct DerivationKey: Equatable {
        /// The editor's own counter.
        let revision: Int
        /// Everything the derivation reads from the plan, and which of its seeds' volumes are indexed.
        let inputs: ArchiveVisitDerivation.InputSignature
        /// How many index passes have finished over each of those volumes.
        let indexPasses: [String: Int]

        /// The key over `finishedPasses`, every volume's (`AppState.finishedIndexingPasses`).
        init(revision: Int, inputs: ArchiveVisitDerivation.InputSignature, finishedPasses: [String: Int]) {
            self.revision = revision
            self.inputs = inputs
            indexPasses = inputs.indexPasses(in: finishedPasses)
        }
    }

    /// Runs the derivation when the editor opens, and again when anything it reads has changed: a view of its own, which draws
    /// nothing (row L200).
    ///
    /// Keyed on what the derivation reads as well as on the editor's own counter (#1456), so a
    /// write made anywhere else — another window, a seed's volume finishing indexing — re-derives
    /// too. Computed in the body so the body observes every seed, state row, the indexed set and the
    /// finished passes, which is what re-evaluates it when one of them changes, on another device too:
    /// SwiftData doesn't tell a body of that, and `OtherWriters` does (L212). The passes are for a volume
    /// indexed again: the signature carries index membership, not index content (row L162).
    ///
    /// Those two are every volume's, and change as each one finishes. Read in the editor's own body, they drew it and the sheet
    /// over it again each time. In *Priority Tiers* the rows being edited then slid aside and back, and a row's **Delete** was
    /// gone before it could be tapped, for as long as the app was indexing.
    private struct DerivationWatch: View {
        /// The plan.
        let plan: ArchiveVisitPlan
        /// The editor's own counter.
        let revision: Int
        /// Derives the plan.
        let derive: @MainActor () async -> Void
        @Environment(AppState.self) private var appState

        var body: some View {
            Color.clear
                .accessibilityHidden(true)
                .task(id: DerivationKey(
                    revision: revision,
                    inputs: ArchiveVisitDerivation.inputSignature(plan: plan,
                                                                  indexedVolumeIds: appState.indexedVolumeIds),
                    finishedPasses: appState.finishedIndexingPasses)) {
                    await derive()
                }
        }
    }

    @State private var repositoryFilter: String?
    @State private var tierFilter: TierFilter = .all
    @State private var claimFilter: ClaimFilter = .all
    @State private var includedOnly = false

    @State private var showInfo = false
    @State private var showTiers = false
    @State private var showShare = false
    @State private var showDeleteConfirm = false
    /// iOS inline rename buffer — committed on submit, never written per keystroke. The Mac's alert has it too.
    @State private var nameDraft = FormText("")
    #if os(iOS)
    /// The plan that `nameDraft` was taken from — see the `.task(id: plan.id)` that takes it.
    @State private var draftPlan: UUID?
    #endif
    #if os(macOS)
    /// macOS renames through an explicit alert (the More menu's Rename…), matching the
    /// plan list; the Mac editor has no in-body name field.
    @State private var showRenameAlert = false
    #endif
    /// Transient confirmation after Duplicate (the Collections editor's toast pattern) —
    /// without it the copy is created invisibly — and after a Re-seed from Project that wrote the
    /// project's question into an empty topic, which lives in the packet sheet, not on this screen.
    @State private var toast: String?
    /// The project's research question waiting on the reader's say-so before it replaces an
    /// inquiry topic that says something else (#1366): Re-seed from Project never overwrites a
    /// written topic silently.
    @State private var pendingTopicReplacement: (question: String, current: String)?
    /// The orphan key whose stored state is pending removal — destructive (it deletes the
    /// user's tier and hand-typed note), so it confirms first.
    @State private var removingStoredKey: String?
    #if os(iOS)
    /// Compact width presents the About content as a sheet (a menu item cannot anchor a
    /// popover); regular width keeps the toolbar button's popover.
    @State private var showInfoSheet = false
    #endif
    #if os(iOS)
    /// The seeded documents opened from this editor, read INSIDE the sheet that hosts it (2026-09-11).
    ///
    /// Every iOS host presents the editor in a sheet with a navigation stack — the Research tab's
    /// Archives Visits list, Project Home's Plan a Visit, and Review Changes — and the open used to
    /// switch the window to Browse without dismissing any of them, so the document landed underneath
    /// a sheet that stayed up (the #750 H-5 shape). See `InPlaceDocumentReader`.
    @State private var readingChain: [DocumentBrowserEntry] = []
    #endif
    /// The target key whose note is being edited, with the draft.
    @State private var noteEditingKey: String?
    @State private var noteDraft = ""

    var body: some View {
        VStack(spacing: 0) {
            // macOS carries no in-body header: the tab picker lives in the toolbar
            // (`.principal`) and the plan's name in the manager's picker — the Collections
            // window's shape. The iOS header keeps the inline rename + segmented tabs.
            #if os(iOS)
            header
            Divider()
            #endif
            content
        }
        #if os(iOS)
        // The screen's ROLE, not the plan's name — the name is the editable field right
        // below, and printing it twice made the field read as a redundant static title.
        .navigationTitle(String(localized: "archiveVisit.editor.title",
                                defaultValue: "Archives Visit"))
        .navigationBarTitleDisplayMode(.inline)
        .inPlaceReader($readingChain)
        #endif
        .toolbar { editorToolbar }
        .transientToast($toast)
        // Behind the editor and not on it, so that a volume finishing indexing doesn't draw the editor again (row L200).
        .background { DerivationWatch(plan: plan, revision: revision, derive: derive) }
        // Recovery for an editor opened before the search index boots: the boot placeholder
        // stays up (derive() returns with `isDeriving` still true) and this re-derives the
        // moment the pipeline appears — without it the editor rendered permanently blank.
        .onChange(of: appState.indexingPipeline == nil) { _, isNil in
            if !isNil { bump() }
        }
        #if os(iOS)
        // Takes the draft from another plan whole, and follows the same plan's name where the reader has not typed —
        // never over a rename typed but not yet submitted. Opening a seeded document pushes the reader
        // over this editor, so this task runs again on Back, and it used to discard that draft.
        .task(id: plan.id) {
            if draftPlan == plan.id { nameDraft.follow(plan.name) } else { nameDraft = FormText(plan.name) }
            draftPlan = plan.id
        }
        // A name that another device gives the plan while it stands open here (L212). Return in the field put the old one back.
        .onChange(of: plan.whileReadable?.name) { _, name in
            if let name, draftPlan == plan.id { nameDraft.follow(name) }
        }
        .sheet(isPresented: $showInfoSheet) { infoPopover }
        #endif
        #if os(macOS)
        .alert(String(localized: "archiveVisit.rename.title",
                      defaultValue: "Rename Archives Visit"),
               isPresented: $showRenameAlert) {
            TextField(String(localized: "archiveVisit.rename.placeholder", defaultValue: "Name"),
                      text: $nameDraft.text)
            Button(String(localized: "common.cancel", defaultValue: "Cancel"), role: .cancel) {}
            Button(String(localized: "common.save", defaultValue: "Save")) { commitRename() }
        }
        #endif
        .sheet(isPresented: $showTiers, onDismiss: { bump() }) {
            ArchiveVisitTierSheet(plan: plan)
        }
        #if os(macOS)
        .sheet(isPresented: $showShare) { packet }
        #else
        // In the visit's own sheet, with Back (row L200, #2420). Every host here gives the editor a stack.
        .navigationDestination(isPresented: $showShare) { packet }
        #endif
        // An alert, not a confirmation dialog: it is asked from the ⋯ menu, which is gone by the
        // time it presents, so on iPad a dialog could only point its popover at the whole editor
        // (#1357's class). An alert is centred and anchored to nothing.
        .alert(
            String(localized: "archiveVisit.reseed.topic.title",
                   defaultValue: "Replace the inquiry topic?"),
            isPresented: Binding(get: { pendingTopicReplacement != nil },
                                 set: { if !$0 { pendingTopicReplacement = nil } }),
            presenting: pendingTopicReplacement
        ) { pending in
            Button(String(localized: "archiveVisit.reseed.topic.replace",
                          defaultValue: "Replace Topic")) {
                plan.replaceInquiryTopic(with: pending.question)
                try? modelContext.save()
                pendingTopicReplacement = nil
            }
            // Not "Keep My Topic": the topic may be the project's old question, which the
            // reader never wrote, and the plan keeps no record that would tell the two apart.
            Button(String(localized: "archiveVisit.reseed.topic.keep",
                          defaultValue: "Keep Current Topic"), role: .cancel) {
                pendingTopicReplacement = nil
            }
        } message: { pending in
            // Each quoted text ends its own paragraph (#1366 review, round 2). A research question
            // ends in "?", and the one-line form went on after it with a full stop: `…target?”. This`.
            Text(String(localized: "archiveVisit.reseed.topic.message",
                        defaultValue: "The project’s research question now reads:\n\n“\(pending.question)”\n\nThis plan’s inquiry drafts include:\n\n“\(pending.current)”\n\nReplace the topic with the question?"))
        }
        .alert(String(localized: "archiveVisit.note.title", defaultValue: "Target Note"),
               isPresented: Binding(get: { noteEditingKey != nil },
                                    set: { if !$0 { noteEditingKey = nil } })) {
            TextField(String(localized: "archiveVisit.note.placeholder", defaultValue: "Note"),
                      text: $noteDraft)
            Button(String(localized: "common.cancel", defaultValue: "Cancel"), role: .cancel) {
                noteEditingKey = nil
            }
            Button(String(localized: "common.save", defaultValue: "Save")) { commitNote() }
        }
        #if os(macOS)
        .asksToDelete(.archivesVisit, isPresented: $showDeleteConfirm, onDelete: deletePlan)
        #endif
    }

    /// The plan's packet: a sheet on the Mac, and on iPhone and iPad the next page of the sheet this plan is in.
    private var packet: some View {
        // The plan's project's CURRENT question — not a seed (the topic is the plan's own
        // `inquiryText`), only what the packet's caption compares the field against (#1366).
        TripPacketSheet(plan: plan, title: plan.displayName,
                        researchQuestion: plan.owningProject(in: modelContext)?.researchQuestion)
            .environment(appState)
    }

    /// Deletes the plan and closes it, once the reader confirms.
    private func deletePlan() {
        plan.deleteWithChildren(in: modelContext)
        try? modelContext.save()
        dismiss()
    }

    /// The message of a stored target's question, which depends on whether the target became part of another (`ArchiveVisitCopy`).
    private func removeStoredMessage(forKey key: String) -> String {
        ArchiveVisitCopy.removeStoredMessage(nowPartOf: derived?.overlay.superseded[key].map { targetName(forKey: $0.targetKey) })
    }

    /// A target's name by its key: the derived target's label, or the name the key gives where this device derives none.
    private func targetName(forKey key: String) -> String {
        derived?.model.targets.first { $0.key == key }?.label ?? ArchiveVisitCopy.storedTargetName(forKey: key)
    }

    // MARK: - Header: inline rename + tabs (iOS)

    #if os(iOS)
    /// The iOS editor header: the inline name field and the Targets/Documents picker,
    /// leading-aligned with the content column. The name edits a local DRAFT and commits
    /// through `rename(to:)` on submit — never per keystroke, and an empty commit reverts
    /// rather than clearing to Untitled (the plan list's own rule).
    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField(ArchiveVisitPlan.untitledName, text: $nameDraft.text)
                .textFieldStyle(.plain)
                .font(.headline)
                .onSubmit { commitRename() }
                .accessibilityLabel(String(localized: "archiveVisit.editor.name.a11y",
                                           defaultValue: "Archives Visit name"))
            tabPicker
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
    }
    #endif

    /// The Targets/Documents switcher — in the iOS header, and in the macOS toolbar at
    /// `.principal` (the segmented control renders natively in the Mac title bar).
    private var tabPicker: some View {
        Picker(String(localized: "archiveVisit.editor.tab", defaultValue: "View"),
               selection: $tab) {
            Text(String(localized: "archiveVisit.editor.tab.targets",
                        defaultValue: "Targets")).tag(Tab.targets)
            Text(String(localized: "archiveVisit.editor.tab.documents",
                        defaultValue: "Documents")).tag(Tab.documents)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
    }

    /// Commits the buffered rename: trimmed non-empty renames through `rename(to:)` (the
    /// stamper moves `lastModified` at save); an empty draft reverts to the current name.
    private func commitRename() {
        let name = ArchiveVisitPlanWrites.name(fromDraft: nameDraft.text)
        if name == nil {
            nameDraft = FormText(plan.name)
        } else if let name, nameDraft.isChanged, name != plan.name {
            plan.rename(to: name)
            try? modelContext.save()
        }
    }

    @ViewBuilder
    private var content: some View {
        if isUnread {
            UnreadListView(sentence: FailureWords.sourceNotesNotRead) { bump() }
        } else if isDeriving && derived == nil {
            BootPlaceholderView(detail: String(
                localized: "archiveVisit.editor.deriving",
                defaultValue: "Deriving research targets from the plan’s documents…"))
                .givesWayToIndexFailure(in: appState)
                .frame(maxHeight: .infinity)
        } else {
            switch tab {
            case .targets: targetsTab
            case .documents: documentsTab
            }
        }
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var editorToolbar: some ToolbarContent {
        #if os(macOS)
        // macOS: the tab switcher and filters belong to the window chrome (the Collections
        // window's rule) — the segmented control at `.principal`, the Targets-tab filters
        // as one toolbar menu, and the actions as labeled items.
        ToolbarItem(placement: .principal) { tabPicker }
        ToolbarItem(placement: .primaryAction) { filterToolbarMenu }
        exportToolbarItem
        infoToolbarItem
        moreToolbarItem
        #else
        if sizeClass == .compact {
            // iPhone: ONE labeled menu (the `collectionAuthoringToolbar` rule — never a
            // row of bare glyphs in a compact nav bar). About presents as a sheet, since
            // a menu item cannot anchor a popover.
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button {
                        exportPacket()
                    } label: {
                        Label(String(localized: "archiveVisit.editor.export",
                                     defaultValue: "Export packet"),
                              systemImage: "square.and.arrow.up")
                    }
                    .disabled(exportIsUnavailable)
                    Button {
                        showInfoSheet = true
                    } label: {
                        Label(String(localized: "archiveVisit.editor.about",
                                     defaultValue: "About research targets"),
                              systemImage: "info.circle")
                    }
                    Divider()
                    moreMenuItems
                } label: {
                    Label(String(localized: "archiveVisit.editor.menu",
                                 defaultValue: "Menu"),
                          systemImage: "ellipsis.circle")
                }
                .asksToDelete(.archivesVisit, isPresented: $showDeleteConfirm, onDelete: deletePlan)
            }
        } else {
            exportToolbarItem
            infoToolbarItem
            moreToolbarItem
        }
        #endif
    }

    /// Export — disabled while the plan has nothing to export (the sheet's own guard stays
    /// as belt-and-braces). The Mac draws a toolbar button as its icon alone, so the tooltip is
    /// where this one says what it does (#1378), as the Collections window's Export… does.
    private var exportToolbarItem: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Button {
                exportPacket()
            } label: {
                Label(String(localized: "archiveVisit.editor.export",
                             defaultValue: "Export packet"),
                      systemImage: "square.and.arrow.up")
            }
            .help(String(localized: "archiveVisit.editor.export.help",
                         defaultValue: "Open this plan’s packet, with its research targets, repository visit-planning links, and inquiry email drafts, to share as plain text or as a PDF"))
            .disabled(exportIsUnavailable)
        }
    }

    /// Opens the packet. Every Export packet control runs this one action — the toolbar
    /// button, the iPhone menu's item and the Mac ⋯ menu's (#1378) — so none of them can come to
    /// do something the others do not.
    private func exportPacket() {
        showShare = true
    }

    /// Whether Export packet is disabled: a plan with no documents has nothing to export. Every
    /// Export packet control reads this one rule, for the reason ``exportPacket()`` gives.
    private var exportIsUnavailable: Bool {
        (plan.documents ?? []).isEmpty
    }

    private var infoToolbarItem: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Button {
                showInfo = true
            } label: {
                Label(String(localized: "archiveVisit.editor.about",
                             defaultValue: "About research targets"),
                      systemImage: "info.circle")
            }
            // Icon-only on the Mac, so the tooltip says what the popover explains (#1378 review).
            // Not gated: the sentence is as true on iPad, where `.help` draws no tooltip and is
            // VoiceOver's hint alone.
            .help(String(localized: "archiveVisit.editor.about.help",
                         defaultValue: "What a research target is, what its two counts mean, and why they are never added"))
            .popover(isPresented: $showInfo) { infoPopover }
        }
    }

    private var moreToolbarItem: some ToolbarContent {
        ToolbarItem(placement: .secondaryAction) {
            Menu {
                moreMenuItems
            } label: {
                Label(String(localized: "archiveVisit.editor.more", defaultValue: "More"),
                      systemImage: "ellipsis.circle")
            }
            #if os(iOS)
            .asksToDelete(.archivesVisit, isPresented: $showDeleteConfirm, onDelete: deletePlan)
            #endif
            // The Mac's tooltip names the ⋯ menu's items, Export packet first, since that is where
            // the packet is when its button is behind the overflow chevron (#1378 review). Mac
            // only: iPad's ⋯ menu holds neither Export packet nor Rename.
            #if os(macOS)
            .help(String(localized: "archiveVisit.editor.more.help",
                         defaultValue: "Export packet, Rename, Priority Tiers, Duplicate, and Delete. A plan that belongs to a project also has Re-seed from Project."))
            #endif
        }
    }

    /// The overflow actions, shared by the regular-width menu and the compact consolidated
    /// menu so the two cannot drift.
    @ViewBuilder
    private var moreMenuItems: some View {
        #if os(macOS)
        // Export packet here as well as on its toolbar button (#1378). The window's minimum width
        // is 640 pt, well below the width its toolbar needs, and a window restored at a saved size
        // never takes the default one, so the button can end up behind the overflow chevron. Mac
        // only: the iPhone's consolidated menu lists Export packet first and then these items, so
        // there it would appear twice.
        Button {
            exportPacket()
        } label: {
            Label(String(localized: "archiveVisit.editor.export",
                         defaultValue: "Export packet"),
                  systemImage: "square.and.arrow.up")
        }
        .disabled(exportIsUnavailable)
        Divider()
        // macOS has no in-body name field — rename is an explicit command here, matching
        // the plan list's alert.
        Button {
            nameDraft = FormText(plan.name)
            showRenameAlert = true
        } label: {
            Label(String(localized: "common.rename", defaultValue: "Rename"),
                  systemImage: "pencil")
        }
        #endif
        Button {
            showTiers = true
        } label: {
            Label(String(localized: "archiveVisit.editor.tiers",
                         defaultValue: "Priority Tiers…"),
                  systemImage: "list.number")
        }
        Button {
            duplicatePlan()
        } label: {
            Label(String(localized: "common.duplicate", defaultValue: "Duplicate"),
                  systemImage: "plus.square.on.square")
        }
        if let project = plan.owningProject(among: projects) {
            // 1e: an explicit re-seed, never a live mirror — the plan is the
            // researcher's edit surface, and only this button moves seeds, or offers the
            // project's research question to the topic, again (#1366). Offered only while the
            // project exists: after a delete there is no question behind it and the button
            // would do nothing, silently (#1366 review; a merge re-points the plan instead).
            let projectId = project.id
            Button {
                Task { await reseed(fromProject: projectId) }
            } label: {
                Label(String(localized: "archiveVisit.editor.reseed",
                             defaultValue: "Re-seed from Project"),
                      systemImage: "arrow.triangle.2.circlepath")
            }
        }
        Divider()
        Button(role: .destructive) {
            showDeleteConfirm = true
        } label: {
            Label(String(localized: "common.delete", defaultValue: "Delete"),
                  systemImage: "trash")
        }
    }

    /// Duplicates the plan with visible feedback — the copy used to be created invisibly.
    private func duplicatePlan() {
        let copy = plan.duplicate(in: modelContext)
        try? modelContext.save()
        toast = String(localized: "archiveVisit.duplicate.toast",
                       defaultValue: "Duplicated as “\(copy.displayName)”")
    }

    #if os(macOS)
    /// The Targets-tab filters as ONE toolbar menu (the iOS chip strip stays iOS-only) —
    /// meaningless on the Documents tab, so disabled there rather than vanishing.
    private var filterToolbarMenu: some View {
        Menu {
            if let derived {
                Picker(String(localized: "archiveVisit.filter.repository",
                              defaultValue: "Repository"), selection: $repositoryFilter) {
                    Text(String(localized: "archiveVisit.filter.all", defaultValue: "All"))
                        .tag(String?.none)
                    ForEach(facilityHeadings(derived), id: \.self) { facility in
                        Text(facility).tag(String?.some(facility))
                    }
                }
                Picker(String(localized: "archiveVisit.filter.tier",
                              defaultValue: "Tier"), selection: $tierFilter) {
                    Text(String(localized: "archiveVisit.filter.all", defaultValue: "All"))
                        .tag(TierFilter.all)
                    ForEach(derived.overlay.tiers) { tier in
                        Text(derived.overlay.displayName(for: tier))
                            .tag(TierFilter.tier(tier.id))
                    }
                    Text(String(localized: "archiveVisit.tier.unprioritized",
                                defaultValue: "Unprioritized"))
                        .tag(TierFilter.unprioritized)
                }
                Picker(String(localized: "archiveVisit.filter.claim",
                              defaultValue: "Named In"), selection: $claimFilter) {
                    Text(String(localized: "archiveVisit.filter.all", defaultValue: "All"))
                        .tag(ClaimFilter.all)
                    Text(String(localized: "archiveVisit.claim.drawnFrom",
                                defaultValue: "Source Notes")).tag(ClaimFilter.drawnFrom)
                    Text(String(localized: "archiveVisit.claim.pointedAt",
                                defaultValue: "Footnotes")).tag(ClaimFilter.pointedAt)
                }
                Divider()
                Toggle(String(localized: "archiveVisit.filter.includedOnly",
                              defaultValue: "Included only"), isOn: $includedOnly)
            }
        } label: {
            Label(String(localized: "archiveVisit.filter.menu", defaultValue: "Filter"),
                  systemImage: hasActiveFilters
                      ? "line.3.horizontal.decrease.circle.fill"
                      : "line.3.horizontal.decrease.circle")
        }
        // Icon-only in the toolbar, so the tooltip says what it narrows (#1378 review).
        .help(String(localized: "archiveVisit.filter.menu.help",
                     defaultValue: "Narrow the Targets list by repository, by tier, or by where a target is named, or hide the targets excluded from the packet"))
        .disabled(tab == .documents || derived == nil)
    }
    #endif

    /// Whether any Targets-tab filter narrows the list — drives the toolbar glyph's fill.
    private var hasActiveFilters: Bool {
        repositoryFilter != nil || tierFilter != .all || claimFilter != .all || includedOnly
    }

    /// The 1b info popover: the claim definitions and the never-summed rule, stated once.
    private var infoPopover: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text(String(localized: "archiveVisit.info.title",
                            defaultValue: "About research targets"))
                    .font(.headline)
                Text(String(localized: "archiveVisit.info.body",
                            defaultValue: "A target is one archival unit, such as a lot file or a central-file class. “Published from this file” counts the documents whose own source notes name it. “Cited in footnotes” counts the footnotes that cite something there that FRUS doesn’t print. A target can have either or both, and the two counts are never added, because they answer different questions. One document can seed several targets, each prioritized on its own. A row is stored only once you give it a tier, a note, or an exclusion — the rest derives from the document seeds each time, so it always reflects the current app index."))
                    .font(.callout)
                Text(String(localized: "archiveVisit.info.sparsity",
                            defaultValue: "About one FRUS document in eight has a footnote that cites unprinted records the app can list as targets. Most of those documents are from 1946 or later, so a plan of earlier documents may show few."))
                    .font(.callout)
                    .foregroundStyle(.secondary)
                if let sparsity, sparsity.indexed > 0 {
                    // Phase 4: the measured local fact, in the both-numbers grammar —
                    // beside the corpus claim, never replacing it (the two describe
                    // different populations). Grouped digits.
                    Text(measuredSparsityLine(sparsity))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            .padding()
        }
        .frame(minWidth: 280, idealWidth: 340, minHeight: 200)
        .presentationDetents([.medium])
    }

    // MARK: - Targets tab (1b)

    private var targetsTab: some View {
        List {
            summarySection
            if let derived {
                if (plan.documents ?? []).isEmpty {
                    Section { noSeedsView }
                } else if derived.model.targets.isEmpty {
                    Section {
                        Text(noTargetsExplanation(derived))
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                } else if visibleTargets(derived).isEmpty {
                    // Targets exist but every one is filtered out — say so, or a stale
                    // filter (a deleted tier, a vanished repository) reads as an empty plan.
                    Section {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(String(localized: "archiveVisit.editor.noMatches",
                                        defaultValue: "No targets match the current filters."))
                                .font(.callout)
                                .foregroundStyle(.secondary)
                            Button(String(localized: "archiveVisit.filter.clear",
                                          defaultValue: "Clear Filters")) {
                                clearFilters()
                            }
                            .font(.callout)
                        }
                    }
                } else {
                    facilitySections(derived)
                    orphanSection(derived)
                }
            }
        }.measuresLastRows()
        #if os(iOS)
        .listStyle(.insetGrouped)
        #endif
    }

    /// The shared no-seeds empty state — ONE view for both tabs, so the two cannot drift.
    private var noSeedsView: some View {
        ContentUnavailableView(
            String(localized: "archiveVisit.editor.noSeeds.title",
                   defaultValue: "No documents seeded"),
            systemImage: "building.columns",
            description: Text(String(
                localized: "archiveVisit.editor.noSeeds.detail",
                defaultValue: "Seed this plan from Source Explorer, Archival Neighbors, or a collection. Each can add its documents to an Archives Visit. If the plan belongs to a project, choose Re-seed from Project in its menu.")))
    }

    /// Resets every Targets-tab filter to its unfiltered state.
    private func clearFilters() {
        repositoryFilter = nil
        tierFilter = .all
        claimFilter = .all
        includedOnly = false
    }

    /// The summary block: counts, the coverage line (orange when partial), and the filters.
    @ViewBuilder
    private var summarySection: some View {
        if let derived, !(plan.documents ?? []).isEmpty {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    // Counts through `ArchiveVisitCounts` — grouped, because a unit-grain seed
                    // can run to 20,000 documents and ungrouped five-digit numbers shipped once
                    // already, and singular at one, which `.formatted()` alone was not (#1374) —
                    // and the repositories counted are the sections drawn below (#1458).
                    Text(ArchiveVisitCounts.editorSummary(of: derived.model))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if let coverage = ArchiveVisitCopy.coverage(indexed: derived.indexedDocumentCount,
                                                                of: derived.seededDocumentCount) {
                        Text(coverage)
                            .font(.caption)
                            .foregroundStyle(FRUSTheme.warningText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    #if os(iOS)
                    // The chip strip is an iOS idiom; macOS filters from the toolbar menu.
                    filterRow(derived)
                    #endif
                }
            }
        }
    }

    /// The 1b filter chips: repository, tier, claim, included-only.
    private func filterRow(_ derived: ArchiveVisitDerivation.Derived) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Menu {
                    Picker(String(localized: "archiveVisit.filter.repository",
                                  defaultValue: "Repository"), selection: $repositoryFilter) {
                        Text(String(localized: "archiveVisit.filter.all", defaultValue: "All"))
                            .tag(String?.none)
                        ForEach(facilityHeadings(derived), id: \.self) { facility in
                            Text(facility).tag(String?.some(facility))
                        }
                    }
                } label: {
                    filterChip(String(localized: "archiveVisit.filter.repository",
                                      defaultValue: "Repository"),
                               value: repositoryFilter)
                }
                Menu {
                    Picker(String(localized: "archiveVisit.filter.tier",
                                  defaultValue: "Tier"), selection: $tierFilter) {
                        Text(String(localized: "archiveVisit.filter.all", defaultValue: "All"))
                            .tag(TierFilter.all)
                        ForEach(derived.overlay.tiers) { tier in
                            Text(derived.overlay.displayName(for: tier))
                                .tag(TierFilter.tier(tier.id))
                        }
                        Text(String(localized: "archiveVisit.tier.unprioritized",
                                    defaultValue: "Unprioritized"))
                            .tag(TierFilter.unprioritized)
                    }
                } label: {
                    filterChip(String(localized: "archiveVisit.filter.tier",
                                      defaultValue: "Tier"),
                               value: tierFilterLabel(derived))
                }
                Menu {
                    Picker(String(localized: "archiveVisit.filter.claim",
                                  defaultValue: "Named In"), selection: $claimFilter) {
                        Text(String(localized: "archiveVisit.filter.all", defaultValue: "All"))
                            .tag(ClaimFilter.all)
                        Text(String(localized: "archiveVisit.claim.drawnFrom",
                                    defaultValue: "Source Notes")).tag(ClaimFilter.drawnFrom)
                        Text(String(localized: "archiveVisit.claim.pointedAt",
                                    defaultValue: "Footnotes")).tag(ClaimFilter.pointedAt)
                    }
                } label: {
                    filterChip(String(localized: "archiveVisit.filter.claim",
                                      defaultValue: "Named In"),
                               value: claimFilterLabel)
                }
                Toggle(String(localized: "archiveVisit.filter.includedOnly",
                              defaultValue: "Included only"), isOn: $includedOnly)
                    .toggleStyle(.button)
                    .font(.caption)
            }
        }
    }

    private func filterChip(_ name: String, value: String?) -> some View {
        HStack(spacing: 3) {
            Text(value ?? name)
            Image(systemName: "chevron.down")
                .imageScale(.small)
        }
        .font(.caption)
    }

    private func tierFilterLabel(_ derived: ArchiveVisitDerivation.Derived) -> String? {
        switch tierFilter {
        case .all: return nil
        case .unprioritized:
            return String(localized: "archiveVisit.tier.unprioritized",
                          defaultValue: "Unprioritized")
        case .tier(let id):
            return derived.overlay.tiers.first { $0.id == id }
                .map { derived.overlay.displayName(for: $0) }
        }
    }

    private var claimFilterLabel: String? {
        switch claimFilter {
        case .all: return nil
        case .drawnFrom:
            return String(localized: "archiveVisit.claim.drawnFrom", defaultValue: "Source Notes")
        case .pointedAt:
            return String(localized: "archiveVisit.claim.pointedAt", defaultValue: "Footnotes")
        }
    }

    // MARK: - Facility sections

    /// A section's grouping key — ``ArchiveVisitCounts/sectionHeading(for:)``, the rule the
    /// summary's repository count reads too (#1458).
    private func sectionKey(for target: TripPacketModel.Target) -> String {
        ArchiveVisitCounts.sectionHeading(for: target)
    }

    /// The Targets list's sections in drawing order — ``ArchiveVisitCounts/sectionHeadings(of:)``.
    private func facilityHeadings(_ derived: ArchiveVisitDerivation.Derived) -> [String] {
        ArchiveVisitCounts.sectionHeadings(of: derived.model.targets)
    }

    private func visibleTargets(_ derived: ArchiveVisitDerivation.Derived)
        -> [TripPacketModel.Target] {
        derived.model.targets.filter { target in
            if let repositoryFilter, sectionKey(for: target) != repositoryFilter { return false }
            switch tierFilter {
            case .all: break
            case .unprioritized:
                if derived.overlay.tier(for: target.key) != nil { return false }
            case .tier(let id):
                if derived.overlay.tierAssignments[target.key] != id { return false }
            }
            switch claimFilter {
            case .all: break
            case .drawnFrom: if target.drawnFrom.isEmpty { return false }
            case .pointedAt: if target.pointedAt.isEmpty { return false }
            }
            if includedOnly, derived.overlay.excludedKeys.contains(target.key) { return false }
            return true
        }
    }

    @ViewBuilder
    private func facilitySections(_ derived: ArchiveVisitDerivation.Derived) -> some View {
        let visible = visibleTargets(derived)
        let sections = facilityHeadings(derived).filter { heading in
            visible.contains { sectionKey(for: $0) == heading }
        }
        ForEach(sections, id: \.self) { heading in
            Section {
                #if os(macOS)
                sectionNote(under: heading)
                #endif
                // Within a repository: tier groups in order, Unprioritized last (§5),
                // label-sorted within a group — the exporter's own ordering.
                let members = visible.filter { sectionKey(for: $0) == heading }
                    .sorted {
                        let l = derived.overlay.tierOrderIndex(for: $0.key)
                        let r = derived.overlay.tierOrderIndex(for: $1.key)
                        if l != r { return l < r }
                        return $0.label < $1.label
                    }
                ForEach(members, id: \.key) { target in
                    targetRow(target, derived: derived)
                }
            } header: {
                sectionHeader(heading, derived: derived)
            }
        }
    }

    /// A repository section header: the name plus its (a) links — a link renders only with a
    /// `verifiedDate` (D12; `linkLines` is the exporter's own gate, reused so no second rule).
    private func sectionHeader(_ heading: String,
                               derived: ArchiveVisitDerivation.Derived) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(heading)
            #if os(iOS)
            sectionNote(under: heading)
            #endif
            let row = RepositoryFactTable.current.row(forHeading: heading)
            if let row {
                ForEach(row.links.filter(\.isPrintable), id: \.url) { link in
                    if let url = URL(string: link.url) {
                        Link(destination: url) { Text(link.label).multilineTextAlignment(.leading) }
                            .font(.caption)
                            .textCase(nil)
                    }
                }
            }
        }
    }

    /// What a group that is no repository says under its heading: where its records are, and what to do, once for the group, as the
    /// packet says it (rows L175 and L182). The Central Intelligence Agency's has Source Explorer's own button for a record of the
    /// CIA's whose job it doesn't know.
    ///
    /// The Mac draws it as the group's first row, since a Mac list draws a heading on one line and cut both sentences short (row L182).
    @ViewBuilder
    private func sectionNote(under heading: String) -> some View {
        if let note = ArchiveVisitCounts.sectionNote(under: heading) {
            VStack(alignment: .leading, spacing: 3) {
                Text(note)
                    #if os(macOS)
                    .foregroundStyle(.secondary) // a heading has it already
                    #endif
                    .fixedSize(horizontal: false, vertical: true)
                if heading == ArchiveVisitCounts.intelligenceSectionHeading {
                    Link(destination: NARACatalogClient.ciaReadingRoomURL) {
                        Text(SourceExplorerCopy.crestLabel(jobNumber: nil)).multilineTextAlignment(.leading)
                    }
                }
            }
            .font(.caption)
            .textCase(nil)
            #if os(macOS)
            .listRowSeparator(.hidden)
            #endif
        }
    }

    // MARK: - Target rows

    @ViewBuilder
    private func targetRow(_ target: TripPacketModel.Target,
                           derived: ArchiveVisitDerivation.Derived) -> some View {
        let excluded = derived.overlay.excludedKeys.contains(target.key)
        DisclosureGroup {
            seedingRows(target, derived: derived)
        } label: {
            VStack(alignment: .leading, spacing: 3) {
                // One above the other at an accessibility text size: side by side at the largest on an iPhone 17, the name broke inside
                // its words, "Em-bassy" and "Archive-s" (row L182).
                let stacked = dynamicTypeSize.isAccessibilitySize
                let title = stacked ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout())
                title {
                    Text(target.label)
                        .font(.callout.weight(.medium))
                        .strikethrough(excluded)
                        .foregroundStyle(excluded ? Color.secondary : Color.primary)
                        .fixedSize(horizontal: false, vertical: true)
                    if !stacked { Spacer() }
                    tierMenu(for: target.key, derived: derived)
                }
                if let line = target.recordsLine {
                    Text(line).font(.caption).foregroundStyle(.secondary)
                }
                Text(claimCountsLine(target))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                boxLines(target.boxes, of: target.key)
                if target.lots.isEmpty { withoutBoxLine(target) }
                // It asks something of the reader, as a restricted series' line does.
                if let line = ArchiveVisitCopy.recordsCenter(target) {
                    Text(line).font(.caption2).foregroundStyle(StatusLineStyle(isWarning: true))
                        .fixedSize(horizontal: false, vertical: true)
                }
                if target.drawnFrom.contains(where: { hasSubstitute($0, derived: derived) }) {
                    let line = String(localized: "archiveVisit.target.substitute",
                                      defaultValue: "⇄ Some of these records are digitized or on microfilm. NARA requires you to read those copies instead of the originals.")
                    Text(line)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .accessibilityLabel(ArchiveVisitCopy.spoken(line))
                }
                // DELIBERATE: the access line renders the PACKET's own English sentence
                // (`restrictionLines`), unlocalized — it quotes NARA status vocabulary and
                // must read identically here and in the exported packet (§3a's one-line
                // rule); a localized mirror would be a second sentence to drift. The claim
                // counts above localize because they are arithmetic labels, not quotations.
                accessLine(target.restriction)
                // A collection whose documents cite several lots: each lot's own lines, which the
                // target's would state for one lot over documents citing another (#1692). The
                // access line is the packet's English sentence, as above.
                ForEach(target.lots, id: \.lotAsPrinted) { lot in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(format: String(localized: "archiveVisit.target.lot %@ %@",
                                                   defaultValue: "Lot %1$@ — %2$@"),
                                    lot.lotAsPrinted, CountCopy.documents(lot.documentCount)))
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                        boxLines(lot.boxes, of: "\(target.key)|\(lot.lotAsPrinted)")
                        if let line = lot.recordsLine {
                            Text(line).font(.caption).foregroundStyle(.secondary)
                        }
                        accessLine(lot.restriction)
                    }
                    // A stack in a row's stack is offered an equal share of its height, and would cut a line short (row L175).
                    .fixedSize(horizontal: false, vertical: true)
                }
                if !target.lots.isEmpty { withoutBoxLine(target) }
                if let note = derived.overlay.notes[target.key] {
                    Text(note).font(.caption).italic().foregroundStyle(.secondary)
                }
                if excluded {
                    Text(String(localized: "archiveVisit.target.excluded",
                                defaultValue: "Excluded from the exported packet"))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .contextMenu { targetContextMenu(for: target.key, derived: derived, isOrphan: false) }
    }

    /// The boxes a target's notes print, or one of its lots', a line for those numbered together (row L182, the owner's answers 930
    /// and 949).
    @ViewBuilder
    private func boxLines(_ lines: [TripPacketModel.BoxLine], of owner: String) -> some View {
        let list = seedingLists.shown(of: lines, .boxes, target: owner)
        ForEach(Array(list.entries.enumerated()), id: \.offset) { _, line in
            Text(ArchiveVisitCopy.boxes(line)).font(.caption).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        if list.hasMore { showAllButton(ArchiveVisitCopy.showAllBoxes, .boxes, target: owner) }
    }

    /// How many of the target's documents have a note that prints no box, under the boxes the others print.
    @ViewBuilder
    private func withoutBoxLine(_ target: TripPacketModel.Target) -> some View {
        if let line = ArchiveVisitCopy.withoutBox(target) {
            Text(line).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }

    /// An access line, in the warning color where it asks something of the reader: a series is restricted, or NARA records no
    /// status for one of them (`TargetRestriction.needsAsking`). An unrestricted series' line has the color of the lines around
    /// it (issue 2389).
    private func accessLine(_ restriction: TripPacketModel.TargetRestriction?) -> some View {
        ForEach(TripPacketExporter.restrictionLines(restriction), id: \.self) {
            Text($0).font(.caption2)
                .foregroundStyle(StatusLineStyle(isWarning: restriction?.needsAsking == true))
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    /// The expanded row: the seedings, itemized under their claims with verbatim context —
    /// the two groups visibly distinct, each opening on the packet's first eight with a button for the rest. A document with a
    /// digitized or filmed copy says so, since the target's line says only that some have one (row L175).
    @ViewBuilder
    private func seedingRows(_ target: TripPacketModel.Target, derived: ArchiveVisitDerivation.Derived) -> some View {
        if !target.drawnFrom.isEmpty {
            Text(CountCopy.phrase(target.drawnFrom.count,
                                  one: String(localized: "archiveVisit.claim.drawnFrom.header.one",
                                              defaultValue: "Published from this file: %@ document"),
                                  many: String(localized: "archiveVisit.claim.drawnFrom.header.many",
                                               defaultValue: "Published from this file: %@ documents")))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            let list = seedingLists.shown(of: target.drawnFrom, .documents, target: target.key)
            ForEach(list.entries, id: \.id) { doc in
                VStack(alignment: .leading, spacing: 2) {
                    // The citation is Markdown BY DESIGN (CitationFormatter wraps the
                    // series title in underscores for copy/export) — parse it, so the
                    // title italicizes instead of printing literal markers.
                    Text(AttributedString(markdownBody: doc.citation)).font(.caption)
                    Text(quotedExcerpt(doc.sourceNote))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    if hasSubstitute(doc, derived: derived) {
                        Text(ArchiveVisitCopy.digitized)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .accessibilityLabel(ArchiveVisitCopy.spoken(ArchiveVisitCopy.digitized))
                    }
                }
            }
            if list.hasMore {
                showAllButton(ArchiveVisitCopy.showAllDocuments(target.drawnFrom.count), .documents, target: target.key)
            }
        }
        if !target.pointedAt.isEmpty {
            Text(CountCopy.phrase(target.footnoteCount,
                                  one: String(localized: "archiveVisit.claim.pointedAt.header.one",
                                              defaultValue: "Cited in %@ footnote, not printed"),
                                  many: String(localized: "archiveVisit.claim.pointedAt.header.many",
                                               defaultValue: "Cited in %@ footnotes, not printed")))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            let list = seedingLists.shown(of: target.pointedAt, .citations, target: target.key)
            ForEach(Array(list.entries.enumerated()), id: \.offset) { _, seeding in
                VStack(alignment: .leading, spacing: 2) {
                    // Format first, then parse: the wrapper adds no Markdown of its own,
                    // and parsing the whole line renders the citation's italics.
                    // One rule for the editor and the exported packet (#1322): the number the
                    // volume printed, or a line that claims none.
                    Text(AttributedString(
                        markdownBody: TripPacketExporter.footnoteLine(for: seeding)))
                        .font(.caption)
                    Text(quotedExcerpt(seeding.rawText))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    if seeding.inherited {
                        Text(String(localized: "archiveVisit.seeding.inherited",
                                    defaultValue: "This footnote cites the file as “Ibid.,” which refers to the source cited before it."))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            if list.hasMore {
                showAllButton(ArchiveVisitCopy.showAllCitations(target.pointedAt.count), .citations, target: target.key)
            }
        }
    }

    /// The button under the first entries of a target's list. Borderless, since a button in a list's row with no style of its own
    /// answers a touch anywhere on the row, on an iPhone and an iPad (row L173). The Mac draws a borderless button in the gray of the
    /// lines over it, so there it's a link (row L182).
    private func showAllButton(_ label: String, _ kind: SeedingLists.Kind, target: String) -> some View {
        Button { seedingLists.showAll(kind, target: target) } label: { Text(label).multilineTextAlignment(.leading) }
            .font(.caption)
            #if os(macOS)
            .buttonStyle(.link)
            #else
            .buttonStyle(.borderless)
            #endif
            .accessibilityIdentifier("archiveVisit.seedings.showAll.\(kind.rawValue)")
    }

    /// Whether the file that `document`'s source note names is in a range NARA has digitized, or on a filmed roll.
    private func hasSubstitute(_ document: TripPacketModel.Group.DocumentRef,
                               derived: ArchiveVisitDerivation.Derived) -> Bool {
        derived.model.substitutes.matchesByDocument[document.id] != nil
    }

    /// The row's claim-count line, LOCALIZED, in the packet's words with grouped counts —
    /// `TripPacketExporter.claimCounts` stays the
    /// PACKET's English line. The never-summed rule holds: two clauses, never one total. A line of its own, it opens with a
    /// capital where only footnotes name the target, as the packet's does: "Cited in 1 footnote".
    private func claimCountsLine(_ target: TripPacketModel.Target) -> String {
        var parts: [String] = []
        if !target.drawnFrom.isEmpty {
            let n = target.drawnFrom.count
            parts.append(CountCopy.phrase(n,
                                          one: String(localized: "archiveVisit.row.drawnFrom.one",
                                                      defaultValue: "%@ document published from this file"),
                                          many: String(localized: "archiveVisit.row.drawnFrom.other",
                                                       defaultValue: "%@ documents published from this file")))
        }
        if !target.pointedAt.isEmpty {
            let n = target.footnoteCount
            parts.append(CountCopy.phrase(n,
                                          one: String(localized: "archiveVisit.row.pointedAt.one",
                                                      defaultValue: "cited in %@ footnote"),
                                          many: String(localized: "archiveVisit.row.pointedAt.other",
                                                       defaultValue: "cited in %@ footnotes")))
        }
        let line = parts.joined(separator: " · ")
        return line.prefix(1).localizedUppercase + line.dropFirst()
    }

    /// Wraps a verbatim excerpt in localized quotation marks — hardcoded curly quotes
    /// would be wrong in locales with their own quotation conventions.
    private func quotedExcerpt(_ text: String) -> String {
        String(format: String(localized: "archiveVisit.seeding.quoted %@",
                              defaultValue: "“%@”"), text)
    }

    /// The row's tier control — "Set tier ⌄" or the current tier's name.
    private func tierMenu(for key: String,
                          derived: ArchiveVisitDerivation.Derived) -> some View {
        Menu {
            tierAssignmentButtons(for: key, derived: derived)
        } label: {
            HStack(spacing: 3) {
                Text(derived.overlay.tier(for: key)
                        .map { derived.overlay.displayName(for: $0) }
                     ?? String(localized: "archiveVisit.target.setTier",
                               defaultValue: "Set tier"))
                Image(systemName: "chevron.down").imageScale(.small)
            }
            .font(.caption)
        }
        // The label has an arrow, and the Mac would add its own (row L196).
        .menuIndicator(.hidden)
    }

    @ViewBuilder
    private func tierAssignmentButtons(for key: String,
                                       derived: ArchiveVisitDerivation.Derived) -> some View {
        Button(String(localized: "archiveVisit.tier.unprioritized",
                      defaultValue: "Unprioritized")) {
            setTier(nil, forKey: key)
        }
        ForEach(derived.overlay.tiers) { tier in
            Button(derived.overlay.displayName(for: tier)) {
                setTier(tier.id, forKey: key)
            }
        }
        Divider()
        Button(String(localized: "archiveVisit.editor.tiers",
                      defaultValue: "Priority Tiers…")) {
            showTiers = true
        }
    }

    @ViewBuilder
    private func targetContextMenu(for key: String,
                                   derived: ArchiveVisitDerivation.Derived,
                                   isOrphan: Bool) -> some View {
        Menu(String(localized: "archiveVisit.target.setTier", defaultValue: "Set tier")) {
            tierAssignmentButtons(for: key, derived: derived)
        }
        Button {
            noteDraft = derived.overlay.notes[key] ?? ""
            noteEditingKey = key
        } label: {
            Label(String(localized: "archiveVisit.target.editNote",
                         defaultValue: "Edit Note…"), systemImage: "note.text")
        }
        if !isOrphan {
            let excluded = derived.overlay.excludedKeys.contains(key)
            Button {
                setIncluded(excluded, forKey: key)
            } label: {
                excluded
                    ? Label(String(localized: "archiveVisit.target.include",
                                   defaultValue: "Include in Packet"),
                            systemImage: "checkmark.circle")
                    : Label(String(localized: "archiveVisit.target.exclude",
                                   defaultValue: "Exclude from Packet"),
                            systemImage: "minus.circle")
            }
        } else {
            // The orphan's ONE destructive affordance: the app never deletes the row
            // itself, but the researcher may — behind a confirmation, since it deletes
            // their tier choice and hand-typed note.
            Button(role: .destructive) {
                removingStoredKey = key
            } label: {
                Label(String(localized: "archiveVisit.target.removeStored",
                             defaultValue: "Remove Stored Target"), systemImage: "trash")
            }
        }
    }

    // MARK: - Orphans (1b)

    @ViewBuilder
    private func orphanSection(_ derived: ArchiveVisitDerivation.Derived) -> some View {
        // A row that answers for a target another stored row is shown on (decision 62) is kept
        // here too, after the orphans, with the tier, note and exclusion that no longer apply.
        let superseded = derived.overlay.superseded.keys.sorted()
        if !derived.overlay.orphanKeys.isEmpty || !superseded.isEmpty {
            Section(String(localized: "archiveVisit.orphans.header",
                           defaultValue: "Stored targets")) {
                ForEach(derived.overlay.orphanKeys, id: \.self) { key in
                    storedTargetRow(key, derived: derived) {
                        if let entry = derived.overlay.divided[key] {
                            Text(ArchiveVisitCopy.dividedCaption(into: entry.targetKeys.map(targetName(forKey:))))
                            if entry.excluded { excludedAlone }
                        } else {
                            Text(String(localized: "archiveVisit.orphan.caption",
                                        defaultValue: "None of this plan’s documents leads to this target on this device. A volume may not be indexed here, or you may have removed or switched off the document it came from. The app keeps your tier, note, or exclusion until you remove it."))
                        }
                    }
                }
                ForEach(superseded, id: \.self) { key in
                    if let entry = derived.overlay.superseded[key] {
                        storedTargetRow(key, derived: derived) {
                            Text(SemanticMapPlateScope.insideQuotes(String(
                                format: String(localized: "archiveVisit.superseded.caption %@",
                                               defaultValue: "This target is now part of “%@”, which shows its own tier, note, or exclusion. The app keeps the ones you gave this target until you remove it."),
                                targetName(forKey: entry.targetKey))))
                            if entry.excluded { excludedAlone }
                        }
                    }
                }
            }
        }
    }

    /// What a stored target that is now part of another, or of several, says of its exclusion, which applies to none of them.
    private var excludedAlone: some View {
        Text(String(localized: "archiveVisit.superseded.excluded",
                    defaultValue: "You excluded it from the packet when it was a target of its own."))
    }

    /// One row under Stored targets: the stored key's label with its tier menu, `caption`, and the
    /// row's note, with the orphan's context menu. Written by its own key, through
    /// `targetState(forKey:resolvedBy:…)`.
    private func storedTargetRow<Caption: View>(
        _ key: String, derived: ArchiveVisitDerivation.Derived,
        @ViewBuilder caption: () -> Caption
    ) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(ArchiveVisitCopy.storedTargetName(forKey: key))
                    .font(.callout.weight(.medium))
                Spacer()
                tierMenu(for: key, derived: derived)
            }
            VStack(alignment: .leading, spacing: 2) { caption() }
                .font(.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            if let note = derived.overlay.notes[key] {
                Text(note).font(.caption).italic().foregroundStyle(.secondary)
            }
        }
        .contextMenu {
            targetContextMenu(for: key, derived: derived, isOrphan: true)
        }
        // On the row: on an iPhone and an iPad the question is a popover whose arrow points at the view that carries it, and on
        // the page that was whatever stood in its middle (the owner's answer 794).
        .confirmationDialog(
            String(localized: "archiveVisit.orphan.remove.title",
                   defaultValue: "Remove this stored target?"),
            isPresented: Binding(get: { removingStoredKey == key },
                                 set: { if !$0, removingStoredKey == key { removingStoredKey = nil } }),
            titleVisibility: .visible
        ) {
            Button(String(localized: "archiveVisit.target.removeStored",
                          defaultValue: "Remove Stored Target"), role: .destructive) {
                removeStoredState(forKey: key)
            }
            Button(String(localized: "common.cancel", defaultValue: "Cancel"), role: .cancel) {}
        } message: {
            Text(removeStoredMessage(forKey: key))
        }
    }

    /// Which half is missing, when seeds derive no targets (1b's undrawn state).
    private func noTargetsExplanation(_ derived: ArchiveVisitDerivation.Derived) -> String {
        let seeds = plan.documents ?? []
        let anyOn = seeds.contains { $0.includeSource || $0.includeExternalRefs }
        if !anyOn {
            return String(localized: "archiveVisit.editor.allOff",
                          defaultValue: "Every document’s contributions are switched off — turn a document’s archival source or unprinted references back on under Documents.")
        }
        return String(localized: "archiveVisit.editor.noTargets",
                      defaultValue: "The app finds no targets for these documents. Their volumes may not be indexed on this device, or what’s switched on for them may name no records. Look under Documents to see what each one offers.")
    }

    // MARK: - Documents tab (1d)

    private var documentsTab: some View {
        List {
            if (plan.documents ?? []).isEmpty {
                Section { noSeedsView }
            } else {
                WrappingFooterSection {
                    ForEach(sortedSeeds, id: \.documentKey) { seed in
                        documentRow(seed)
                    }
                    .onDelete { offsets in
                        removeSeeds(at: offsets)
                    }
                } footer: {
                    // #1096's per-text .fixedSize did not stop the Mac's List footer cutting this to one
                    // line; the WrappingFooterSection draws it as a row there, where it wraps (#1475).
                    VStack(alignment: .leading, spacing: 4) {
                        Text(String(localized: "archiveVisit.documents.footer",
                                    defaultValue: "Each document contributes through two kinds of annotation: its own source note and its footnotes’ citations to unprinted material. References beyond FRUS exist on only about 13% of documents, and the control discloses when only one annotation type can provide Archives Visits research targets."))
                            .fixedSize(horizontal: false, vertical: true)
                        if let sparsity, sparsity.indexed > 0 {
                            Text(measuredSparsityLine(sparsity))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }.measuresLastRows()
        #if os(iOS)
        .listStyle(.insetGrouped)
        #endif
    }

    /// The measured-sparsity sentence, grouped digits — used by the info popover and the
    /// Documents-tab footer, one string so the two cannot disagree.
    private func measuredSparsityLine(_ sparsity: (withReferences: Int, indexed: Int)) -> String {
        CountCopy.phrase(sparsity.withReferences,
                         one: String(localized: "archiveVisit.info.sparsity.measured.v2.one",
                                     defaultValue: "On this device: %1$@ of %2$@ carries such references."),
                         many: String(localized: "archiveVisit.info.sparsity.measured.v2.many",
                                      defaultValue: "On this device: %1$@ of %2$@ carry such references."),
                         then: [CountCopy.phrase(sparsity.indexed,
                                                 one: String(localized: "archiveVisit.info.sparsity.indexed.one",
                                                             defaultValue: "%@ indexed document"),
                                                 many: String(localized: "archiveVisit.info.sparsity.indexed.many",
                                                              defaultValue: "%@ indexed documents"))])
    }

    /// Removes seeds at the given offsets of `sortedSeeds` — the `.onDelete` twin of the
    /// row's swipe/context Remove, through the same delete-and-rederive tail.
    private func removeSeeds(at offsets: IndexSet) {
        let seeds = sortedSeeds
        for index in offsets { modelContext.delete(seeds[index]) }
        try? modelContext.save()
        bump()
    }

    /// The plan's documents, in the order its targets and its packet list them: by volume, and in a volume by number.
    private var sortedSeeds: [ArchiveVisitDocument] {
        DocumentPlace.sorted(plan.documents ?? [], byKey: \.documentKey)
    }

    @ViewBuilder
    private func documentRow(_ seed: ArchiveVisitDocument) -> some View {
        let facts = seedFacts[seed.documentKey]
        VStack(alignment: .leading, spacing: 5) {
            // The Collections row anatomy: header as the primary line, volume title as the
            // caption — never the full publication citation.
            // With no head to read, the document's number, as a collection's list gives it (row L175).
            Text(facts?.header ?? Self.documentLabel(forKey: seed.documentKey))
                .font(.callout)
                .lineLimit(2)
            if let volumeTitle = facts?.volumeTitle {
                Text(volumeTitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            if seed.includeSource == false && seed.includeExternalRefs == false {
                Text(String(localized: "archiveVisit.document.nothing",
                            defaultValue: "Contributes nothing to this plan"))
                    .font(.caption)
                    .foregroundStyle(FRUSTheme.warningText)
            }
            if let unread = facts?.unread { rowCaption(unread) }
            half(facts?.source ?? .offered(SeedFacts.sourceLabel), isOn: seedBinding(seed, \.includeSource))
            half(facts?.references ?? .offered(SeedFacts.referencesLabel), isOn: seedBinding(seed, \.includeExternalRefs))
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                removeSeed(seed)
            } label: {
                Label(String(localized: "archiveVisit.document.remove",
                             defaultValue: "Remove"), systemImage: "trash")
            }
        }
        // Mouse-reachable twins of the swipe action, plus the reader route every document
        // list owes (#755): swipe-only Remove was unreachable on macOS.
        .contextMenu {
            Button {
                openSeedInReader(seed)
            } label: {
                Label(String(localized: "archiveVisit.document.open",
                             defaultValue: "Open Document"), systemImage: "doc.text")
            }
            Button(role: .destructive) {
                removeSeed(seed)
            } label: {
                Label(String(localized: "archiveVisit.document.remove",
                             defaultValue: "Remove"), systemImage: "trash")
            }
        }
    }

    /// One half of a document's row (``SeedFacts/Half``).
    @ViewBuilder
    private func half(_ half: SeedFacts.Half, isOn: Binding<Bool>) -> some View {
        switch half {
        case .offered(let label):
            Toggle(label, isOn: isOn)
                .font(.caption)
                #if os(macOS)
                .toggleStyle(.checkbox)
                #endif
        case .nothing(let caption):
            rowCaption(caption)
        }
    }

    /// A sentence in a document's row, on as many lines as it takes.
    private func rowCaption(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    /// What a seeded document is called where this device can't read its head: "Document 114", or its id alone where the id gives
    /// no number (a chapter's is `ch8`), as a collection's list names one.
    static func documentLabel(forKey key: String) -> String {
        guard let tuple = ArchiveVisitDerivation.documentTuple(fromKey: key) else { return key }
        return CitableDocumentNumber.rowLabel(printed: nil, documentId: tuple.documentId)
    }

    /// Removes one seed — the single delete tail behind the swipe action, the context
    /// menu, and (via `removeSeeds(at:)`) edit-mode delete.
    private func removeSeed(_ seed: ArchiveVisitDocument) {
        modelContext.delete(seed)
        try? modelContext.save()
        bump()
    }

    /// Opens a seeded document in the app's reader: the provenance chain on macOS, and on iOS a read
    /// inside the sheet hosting this editor, so closing the document returns to the plan.
    private func openSeedInReader(_ seed: ArchiveVisitDocument) {
        guard let tuple = ArchiveVisitDerivation.documentTuple(fromKey: seed.documentKey)
        else { return }
        let entry = DocumentBrowserEntry(
            documentId: tuple.documentId,
            volumeId: tuple.volumeId,
            header: seedFacts[seed.documentKey]?.header ?? Self.documentLabel(forKey: seed.documentKey))
        #if os(macOS)
        appState.openDocument(entry, from: .global, using: openWindow)
        #else
        readingChain = [entry]
        #endif
    }

    private func seedBinding(_ seed: ArchiveVisitDocument,
                             _ keyPath: ReferenceWritableKeyPath<ArchiveVisitDocument, Bool>)
        -> Binding<Bool> {
        Binding(
            get: { seed[keyPath: keyPath] },
            set: { newValue in
                seed[keyPath: keyPath] = newValue
                try? modelContext.save()
                bump()
            })
    }

    // MARK: - Mutations

    private func bump() { revision += 1 }

    private func setTier(_ tierId: UUID?, forKey key: String) {
        // Assigning a tier is STATE, so it mints the overlay row (§2a); clearing back to
        // Unprioritized keeps the row — an explicit choice is state too.
        plan.setTier(tierId, forKey: key, resolvedBy: derived?.overlay, in: modelContext)
        try? modelContext.save()
        bump()
    }

    private func setIncluded(_ included: Bool, forKey key: String) {
        plan.setIncluded(included, forKey: key, resolvedBy: derived?.overlay, in: modelContext)
        try? modelContext.save()
        bump()
    }

    private func commitNote() {
        guard let key = noteEditingKey else { return }
        plan.setNote(fromDraft: noteDraft, forKey: key, resolvedBy: derived?.overlay, in: modelContext)
        try? modelContext.save()
        noteEditingKey = nil
        bump()
    }

    private func removeStoredState(forKey key: String) {
        guard let row = plan.targetState(forKey: key, resolvedBy: derived?.overlay,
                                         mintIfMissing: false,
                                         in: modelContext) else { return }
        modelContext.delete(row)
        try? modelContext.save()
        bump()
    }

    /// 1e's explicit re-seed, through the plan's own ``ArchiveVisitPlan/reseed(fromProject:in:)``:
    /// the project's CURRENT leads union as new seeds (never removing anything — a mirror would
    /// silently erase choices), then its current research question offered to the topic (#1366)
    /// — written into an empty topic with a toast, since the topic lives in the packet sheet, and
    /// asked about before it replaces a topic that says something else.
    private func reseed(fromProject projectId: UUID) async {
        let topic = await plan.reseed(fromProject: projectId, in: modelContext)
        try? modelContext.save()
        switch topic {
        case .unchanged:
            break
        case .filled:
            toast = String(localized: "archiveVisit.reseed.topic.filled",
                           defaultValue: "The inquiry topic now reads the project’s research question.")
        case .needsConfirmation(let question, let current):
            pendingTopicReplacement = (question: question, current: current)
        }
        bump()
    }

    // MARK: - Derivation

    /// Derives the plan, and reads what the Documents tab says of each seed.
    ///
    /// The task's key moving cancels the run before, and a cancelled run still ends its queries, so each write
    /// asks first whether the run is still the one wanted: a plan's old targets could otherwise land over its new
    /// ones (row L162).
    private func derive() async {
        guard let pipeline = appState.indexingPipeline else {
            // Keep the boot placeholder up (isDeriving stays true) — the body's onChange
            // re-derives when the pipeline appears. Setting it false here rendered the
            // editor permanently blank when opened before the index booted.
            return
        }
        isDeriving = true
        defer { if !Task.isCancelled { isDeriving = false } }
        let manifest = appState.manifestStore.catalogueEntries
        let dataSource = TripPacketDataSource(
            pipeline: pipeline,
            manifestMap: Dictionary(manifest.map { ($0.volumeId, $0) },
                                    uniquingKeysWith: { first, _ in first }))
        let latest = await ArchiveVisitDerivation.derive(
            plan: plan,
            indexedVolumeIds: appState.indexedVolumeIds,
            dataSource: dataSource)
        guard !Task.isCancelled else { return }
        guard dataSource.reads.failure == nil else {
            isUnread = true
            return
        }
        derived = latest

        // Phase 4: the live sparsity measure — one query, refreshed with every derivation
        // so the caption tracks the index it describes. Without it the caption isn't there.
        let measured = await FailureWords.passingOver("Counting the notes that cite records") { try await pipeline.externalCitationSparsity() }
        guard !Task.isCancelled else { return }
        sparsity = measured.map { (withReferences: $0.documentsWithReferences, indexed: $0.indexedDocuments) }

        // The Documents tab's per-seed facts: which halves exist, through the same two
        // batched queries the builder runs — so the captions and the packet cannot disagree.
        let seeds = (plan.documents ?? []).compactMap {
            ArchiveVisitDerivation.documentTuple(fromKey: $0.documentKey)
        }
        let records = await dataSource.documentSources(for: seeds)
        let noteKeys = Set(records.map { "\($0.volumeId)/\($0.documentId)" })
        let citations = await dataSource.externalCitations(for: seeds)
        var facts: [String: SeedFacts] = [:]
        for seed in seeds {
            let key = "\(seed.volumeId)/\(seed.documentId)"
            let relevant = (citations[key] ?? []).filter(\.isInPacketChannel)
            facts[key] = SeedFacts(
                header: await dataSource.documentHeader(volumeId: seed.volumeId,
                                                        documentId: seed.documentId),
                volumeTitle: dataSource.volumeTitle(volumeId: seed.volumeId),
                hasSourceNote: noteKeys.contains(key),
                referenceCount: relevant.count,
                // A volume being indexed again keeps what its last pass stored, which is read all the same.
                isIndexed: appState.indexedVolumeIds.contains(seed.volumeId) || noteKeys.contains(key) || !relevant.isEmpty)
        }
        guard !Task.isCancelled else { return }
        isUnread = dataSource.reads.failure != nil
        guard !isUnread else { return }
        seedFacts = facts

        // Filters can go stale between derivations — a deleted tier or a repository that
        // no longer derives would silently empty the list while the controls read as
        // unfiltered. Reset exactly the stale ones.
        if let derived {
            if case .tier(let id) = tierFilter,
               !derived.overlay.tiers.contains(where: { $0.id == id }) {
                tierFilter = .all
            }
            if let repositoryFilter, !facilityHeadings(derived).contains(repositoryFilter) {
                self.repositoryFilter = nil
            }
        }
    }
}

// MARK: - ArchiveVisitTierSheet

/// Priority-tier management (artboard 1c): create, rename, reorder, delete — any number,
/// user-named. A new plan starts with NO tiers and only the add control; deleting a tier
/// drops its members to Unprioritized, and the confirmation says so.
///
/// Platform-split chrome (the `PersonMergePickerSheet` rule): iOS keeps the
/// `NavigationStack` + toolbar; macOS is a plain `VStack` with a headline row and a
/// bottom-right Done — a `NavigationStack` inside a macOS sheet renders sidebar-style
/// artifacts.
///
/// Version history:
///   1.0 — Archive Visits Phase 3: initial implementation
///   1.1 — UI pass: macOS plain-VStack chrome; tier rows gain a context menu and
///         `.onDelete` (delete was swipe-only — mouse-unreachable on macOS, and absent
///         from iOS edit mode); both routes arm the SAME confirmation.
///   1.2 — 2026-11-24 (FRUS Explorer Light, S30b): the add, rename, reorder and delete are the plan's
///         (`addTier`, `relabelTier`, `moveTiers`, `removeTier`), through FRUSCoreKit's rules; unchanged.
///   1.3 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`, and a
///         verb or pronoun a count governs agrees with it (the owner's answer 668); deleting a priority with no
///         targets says so in a sentence of its own (the owner's answer 669)
///   1.4 — 2026-12-21 (row L169, the owner's answer 728): a mark that follows a quotation goes inside its closing
///         quotation mark
///   1.5 — 2026-12-31 (row L200): a tier's **Delete** in Edit stays open while the app is indexing. The sheet holds whether its
///         list is being edited, and the list is a view of its own (`ArchiveVisitTierList`), which the sheet drawn again leaves
///         alone
struct ArchiveVisitTierSheet: View {

    let plan: ArchiveVisitPlan

    @Environment(\.dismiss) private var dismiss

    #if os(iOS)
    /// Whether the tiers are being edited. It's the sheet's own: the one the system gives a sheet starts again each time that
    /// what presents the sheet is drawn, and the rows being edited slid aside and back (row L200).
    @State private var editMode: EditMode = .inactive
    #endif

    var body: some View {
        #if os(macOS)
        VStack(spacing: 0) {
            HStack {
                Text(String(localized: "archiveVisit.tiers.title",
                            defaultValue: "Priority Tiers"))
                    .font(.headline)
                Spacer()
                Button(String(localized: "common.done", defaultValue: "Done")) { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
            .padding(20)
            Divider()
            ArchiveVisitTierList(plan: plan)
        }
        .frame(minWidth: 380, minHeight: 320)
        #else
        NavigationStack {
            ArchiveVisitTierList(plan: plan)
            .navigationTitle(String(localized: "archiveVisit.tiers.title",
                                    defaultValue: "Priority Tiers"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) { EditButton() }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "common.done", defaultValue: "Done")) { dismiss() }
                }
            }
            .environment(\.editMode, $editMode)
        }
        #endif
    }

    /// The message under a priority's Delete. It read "Its 0 targets move to Unprioritized" for a priority with none, and
    /// "Its 1 targets move" for one (row L139, #2229): none is a sentence of its own (the owner's answer 669).
    ///
    /// - Parameter targets: The targets the priority holds.
    /// - Returns: The message, its count grouped for the locale.
    nonisolated static func tierDeleteMessage(targets: Int) -> String {
        guard targets > 0 else {
            return String(localized: "archiveVisit.tiers.delete.message.none",
                          defaultValue: "It has no targets. Nothing is removed from the plan.")
        }
        return CountCopy.phrase(targets,
                                one: String(localized: "archiveVisit.tiers.delete.message.one",
                                            defaultValue: "Its %@ target moves to Unprioritized. Nothing is removed from the plan."),
                                many: String(localized: "archiveVisit.tiers.delete.message.many",
                                             defaultValue: "Its %@ targets move to Unprioritized. Nothing is removed from the plan."))
    }
}

/// The list of a plan's tiers, inside the sheet's chrome on both platforms.
///
/// A view of its own, holding nothing but the plan, so that the sheet drawn again leaves the list as it is (row L200). The sheet
/// reads how to dismiss itself, which changes whenever what presents it is drawn again, and a list whose rows are made again
/// while the reader edits it closes the **Delete** it had just opened.
private struct ArchiveVisitTierList: View {

    let plan: ArchiveVisitPlan

    @Environment(\.modelContext) private var modelContext

    @State private var renaming: ArchiveVisitTier?
    @State private var draftLabel = ""
    @State private var deleting: ArchiveVisitTier?

    var body: some View {
        List {
            WrappingFooterSection {
                ForEach(plan.tiers) { tier in
                    tierRow(tier)
                }
                .onMove(perform: move)
                // Edit-mode delete arms the SAME confirmation the swipe path uses —
                // the swipe-arms-a-confirmation rule survives because `.onDelete` only
                // sets `deleting`; `delete(_:)` still runs behind the dialog.
                .onDelete { offsets in
                    if let index = offsets.first, plan.tiers.indices.contains(index) {
                        deleting = plan.tiers[index]
                    }
                }
                Button {
                    plan.addTier()
                    try? modelContext.save()
                } label: {
                    Label(String(localized: "archiveVisit.tiers.add",
                                 defaultValue: "Add a priority tier"),
                          systemImage: "plus.circle")
                        .foregroundStyle(Color.accentColor)
                }
                .buttonStyle(.plain)
            } footer: {
                Text(String(localized: "archiveVisit.tiers.footer",
                            defaultValue: "Targets without a tier stay in Unprioritized, always listed last. An unlabeled tier reads “Priority 1.”"))
                    .font(.footnote)
                    // No gray of its own: the list grays a footer, and iOS would halve it (`HeadingGraySourceTests`).
            }
        }.measuresLastRows()
        .drawnAnewForVoiceOver()
        .alert(String(localized: "archiveVisit.tiers.rename.title",
                      defaultValue: "Rename Tier"),
               isPresented: Binding(get: { renaming != nil },
                                    set: { if !$0 { renaming = nil } })) {
            renameAlertContent
        }
    }

    /// The rename alert's fields.
    @ViewBuilder
    private var renameAlertContent: some View {
        TextField(String(localized: "archiveVisit.tiers.rename.placeholder",
                         defaultValue: "Label"), text: $draftLabel)
        Button(String(localized: "common.cancel", defaultValue: "Cancel"),
               role: .cancel) { renaming = nil }
        Button(String(localized: "common.save", defaultValue: "Save")) { commitRename() }
    }

    private func tierRow(_ tier: ArchiveVisitTier) -> some View {
        let members = (plan.targets ?? []).filter { $0.tierId == tier.id }.count
        return Button {
            draftLabel = tier.label ?? ""
            renaming = tier
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(displayName(tier)).font(.body).foregroundStyle(.primary)
                Text(CountCopy.phrase(members,
                                      one: String(localized: "archiveVisit.tiers.members.one",
                                                  defaultValue: "%@ target"),
                                      many: String(localized: "archiveVisit.tiers.members.many",
                                                   defaultValue: "%@ targets")))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .swipesToDelete { deleting = tier }
        // Mouse-reachable twins — swipe-only delete was near-undiscoverable on macOS.
        .contextMenu {
            Button {
                draftLabel = tier.label ?? ""
                renaming = tier
            } label: {
                Label(String(localized: "common.rename", defaultValue: "Rename"),
                      systemImage: "pencil")
            }
            Button(role: .destructive) {
                deleting = tier
            } label: {
                Label(String(localized: "common.delete", defaultValue: "Delete"),
                      systemImage: "trash")
            }
        }
        // On the row, which the question points at on an iPhone and an iPad (the owner's answer 794).
        .confirmationDialog(
            deleteTitle(tier),
            isPresented: Binding(get: { deleting?.id == tier.id },
                                 set: { if !$0, deleting?.id == tier.id { deleting = nil } }),
            titleVisibility: .visible
        ) {
            Button(String(localized: "archiveVisit.tiers.delete.confirm",
                          defaultValue: "Delete Tier"), role: .destructive) { delete(tier) }
            Button(String(localized: "common.cancel", defaultValue: "Cancel"), role: .cancel) {}
        } message: {
            Text(ArchiveVisitTierSheet.tierDeleteMessage(targets: members))
        }
    }

    private func displayName(_ tier: ArchiveVisitTier) -> String {
        if let label = tier.label, !label.isEmpty { return label }
        let position = (plan.tiers.firstIndex(of: tier) ?? 0) + 1
        return String(format: String(localized: "archiveVisit.tier.unnamed %lld",
                                     defaultValue: "Priority %lld"), Int64(position))
    }

    private func deleteTitle(_ tier: ArchiveVisitTier) -> String {
        String(format: String(localized: "archiveVisit.tiers.delete.title %@",
                              defaultValue: "Delete “%@”?"), displayName(tier))
    }

    private func move(from source: IndexSet, to destination: Int) {
        plan.moveTiers(fromOffsets: source, toOffset: destination)
        try? modelContext.save()
    }

    private func commitRename() {
        guard let tier = renaming else { return }
        if plan.relabelTier(tier.id, toDraft: draftLabel) {
            try? modelContext.save()
        }
        renaming = nil
    }

    private func delete(_ tier: ArchiveVisitTier) {
        // Same-device cleanliness: members drop to Unprioritized NOW rather than dangling.
        // A row referencing this tier from another device still degrades to Unprioritized
        // by the overlay's dangling-id rule.
        plan.removeTier(tier.id)
        try? modelContext.save()
    }
}
