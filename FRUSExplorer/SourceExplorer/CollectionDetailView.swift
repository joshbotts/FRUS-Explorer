// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Charts
import SwiftUI

// MARK: - CollectionDetailLoad

/// The three values ``CollectionDetailView`` loads for one record, carried **with the record they
/// describe** (#1301 round 3; writes refused unless the current load issued them, round 4).
///
/// ## Why the identity is in the value rather than in a line of the task
/// `CollectionDetailView` is the whole body of the `.archivalCollection` level, and on iPad the
/// detail pane renders the deepest path element in place — so an
/// `.archivalCollection → .archivalCollection` step updates `record` as a property while `@State`
/// survives. Round 2 keyed the load task and cleared three `@State` properties at the top of it,
/// which is correct and which nothing could hold it to: a mutation deleting those three lines left
/// every suite green, and the screen it produces is one collection's document count, related list
/// and era timeline under **another collection's name**, with nothing to say so.
///
/// Here a reader asks for a value *for a record* and gets one only when the stored values are that
/// record's, so values loaded for A are never reported for B.
///
/// ## Why a write needs a ticket (round 4)
/// Round 3 let a write naming a different record **replace** the value, and that closed the wrong
/// half of the race. `loadRelated` awaits a detached ranking pass, and awaiting a detached task's
/// `value` is not a cancellation point, so the load for A can land **after** the level has moved to
/// B and B's task has started writing. Replacing on it erased what B had already recorded — B's
/// timeline is written once, before B's first await, so the Cited Over Time section vanished for as
/// long as the reader stayed on B.
///
/// So a load now starts by calling ``open(for:)``, which makes this value B's and issues B's
/// ``Ticket``; every write presents the ticket its load was issued, and a write whose ticket names
/// another record is **dropped**, so a superseded load for ANOTHER record lands nowhere. A ticket
/// names only the record, so a superseded load for the SAME record is accepted — harmless, as its
/// data is the same. Deleting the opening does not compile; a ticket can still be minted in this file.
///
/// Version history:
///   1.0 — #1301 round 3: initial implementation
///   1.1 — #1301 round 4: ``open(for:)`` and ``Ticket``. A write for another record is dropped
///          rather than adopted, and opening the value for the record already in it keeps what it
///          holds, so returning to a collection no longer blanks it while it reloads
///   1.2 — 2026-12-29 (row L198, issue 2407): local counts that couldn't be read are kept as that, where they read as none
struct CollectionDetailLoad {

    /// The record these values describe. `""` is the empty value a fresh view starts with — no
    /// `AuthorityCollectionRecord.id` is empty, so nothing is ever reported for it.
    private let recordId: String

    private var stats: IndexingPipeline.CollectionLocalStats?
    /// Whether the index couldn't be read for ``stats`` (row L198).
    private var statsUnread = false
    private var relatedCollections: [RelatedCollection]?
    private var eraTimeline: [CollectionEraCount]

    /// The right to write into a ``CollectionDetailLoad``, issued by ``open(for:)`` to the load it
    /// is starting (#1301 round 4).
    ///
    /// Only ``open(for:)`` can make one — its initialiser is `fileprivate` — so a load cannot write
    /// without first opening the value for its own record.
    ///
    /// Version history:
    ///   1.0 — #1301 round 4: initial implementation
    struct Ticket: Equatable {
        /// The record the load was started for.
        fileprivate let recordId: String
    }

    /// An empty value for `recordId`.
    ///
    /// - Parameter recordId: The record about to be loaded, or `""` before the first load.
    init(for recordId: String) {
        self.recordId = recordId
        self.stats = nil
        self.relatedCollections = nil
        self.eraTimeline = []
    }

    /// Makes this value the one for `recordId` and issues the ticket that load's writes must carry.
    ///
    /// A value holding **another** record's figures is replaced by an empty one, which is what
    /// takes a reused view to "still loading" and drops the previous record's arrays at once. A
    /// value already holding `recordId`'s figures keeps them: the task re-runs every time the view
    /// re-appears, and blanking a collection the reader is returning to would show "loading" over
    /// figures that are about to be written back unchanged.
    ///
    /// - Parameter recordId: The record the load is for.
    /// - Returns: The ticket every write of that load presents.
    mutating func open(for recordId: String) -> Ticket {
        if self.recordId != recordId { self = CollectionDetailLoad(for: recordId) }
        return Ticket(recordId: recordId)
    }

    /// The S5 local counts, **only** when they were loaded for this record.
    ///
    /// - Parameter recordId: The record on screen now.
    /// - Returns: The counts, or `nil` — which this view draws as "still loading".
    func localStats(for recordId: String) -> IndexingPipeline.CollectionLocalStats? {
        self.recordId == recordId ? stats : nil
    }

    /// The related collections, **only** when they were ranked for this record.
    ///
    /// - Parameter recordId: The record on screen now.
    /// - Returns: The ranking, or `nil` while it is still unknown for this record.
    func related(for recordId: String) -> [RelatedCollection]? {
        self.recordId == recordId ? relatedCollections : nil
    }

    /// The era timeline, **only** when it was bucketed for this record.
    ///
    /// - Parameter recordId: The record on screen now.
    /// - Returns: The buckets, empty when there are none for this record.
    func timeline(for recordId: String) -> [CollectionEraCount] {
        self.recordId == recordId ? eraTimeline : []
    }

    /// Stores the local counts — **dropped** unless `ticket` was issued for the record this value
    /// holds.
    ///
    /// - Parameters:
    ///   - localStats: What `IndexingPipeline.localCollectionStats` answered.
    ///   - ticket: What ``open(for:)`` issued the load that asked.
    mutating func record(localStats: IndexingPipeline.CollectionLocalStats, with ticket: Ticket) {
        guard ticket.recordId == recordId else { return }
        stats = localStats
        statsUnread = false
    }

    /// Stores that the local counts couldn't be read, on the same terms (row L198, issue 2407). They read as no document
    /// until then.
    ///
    /// - Parameter ticket: What ``open(for:)`` issued the load that asked.
    mutating func recordUnreadLocalStats(with ticket: Ticket) {
        guard ticket.recordId == recordId else { return }
        stats = nil
        statsUnread = true
    }

    /// Whether the local counts couldn't be read, **only** when it was this record's load that failed.
    ///
    /// - Parameter recordId: The record on screen now.
    func isLocalStatsUnread(for recordId: String) -> Bool {
        self.recordId == recordId && statsUnread
    }

    /// Stores the related-collection ranking — **dropped** unless `ticket` was issued for the record
    /// this value holds.
    ///
    /// - Parameters:
    ///   - related: What `CollectionRelations.related(to:in:)` answered.
    ///   - ticket: What ``open(for:)`` issued the load that asked.
    mutating func record(related: [RelatedCollection], with ticket: Ticket) {
        guard ticket.recordId == recordId else { return }
        relatedCollections = related
    }

    /// Stores the era timeline — **dropped** unless `ticket` was issued for the record this value
    /// holds.
    ///
    /// - Parameters:
    ///   - timeline: What `CollectionRelations.citedOverTime(volumeMidpoints:)` answered.
    ///   - ticket: What ``open(for:)`` issued the load that asked.
    mutating func record(timeline: [CollectionEraCount], with ticket: Ticket) {
        guard ticket.recordId == recordId else { return }
        eraTimeline = timeline
    }
}

// MARK: - CollectionDetailView

/// The shared "Collection" surface (Source Explorer Phase 4): everything the app knows
/// about one archival collection from the bundled cross-volume authority, wherever a
/// researcher meets it — a volume's front-matter Sources list, a document's Source
/// Explorer sheet, or the browse-by-collection list.
///
/// ## Sections
/// - **Overview** — canonical name, repository, record group, lot key, and the alias
///   forms the corpus actually writes (the grain-mismatch bridges).
/// - **NARA Catalog** — the offline-resolved catalog record link, when one exists.
/// - **In Your Library** — the S5 local counts ("N documents in M of your indexed
///   volumes", always recomputed from the user's own index via
///   `IndexingPipeline.localCollectionStats`) and the Archival Neighbors action.
/// - **Related Collections** (#762) — the collections cited alongside this one in the
///   same volumes' source lists, ranked by overlap coefficient; each row pushes its own
///   detail. Shown only for records citing two or more volumes.
/// - **Cited Over Time** (#762) — the citing volumes on a coverage-era axis, with a
///   caption generated from the data. Shown only when they reach two or more eras.
/// - **Divided at NARA** (#762) — the several NARA series claiming this record's lot,
///   when NARA divided it (`lot-claimants-index.json`, #675).
/// - **Cited Across the Series** — the corpus-wide citing-volume list from the
///   artifact (the "Cited in N volumes" affordance, upgraded).
/// - **Sub-series** — the record's level-2 children (S4: two levels); class-keyed
///   children carry their own Archival Neighbors action (their citing documents are
///   local `decimal_class` queries — S5).
///
/// Push-friendly: this view is plain `List` content with a navigation title, so it can
/// be pushed inside an existing `NavigationStack` (the iOS Source Explorer sheet, the
/// macOS Source Explorer window) or wrapped in ``CollectionDetailSheet`` for
/// `.sheet(item:)` presentation from list surfaces.
///
/// Version history:
///   1.0 — Session 2026-07-03 (Source Explorer Phase 4 step 2): initial implementation
///   1.1 — Session 2026-07-04 (Phase 4 adversarial review): the collection-level
///          Archival Neighbors action runs `IndexingPipeline.collectionNeighbors`
///          (the same OR-union clause the S5 count uses), so the sheet total always
///          equals the "N documents in M volumes" line
///   1.2 — Session 2026-07-04 (Source Explorer Phase 5 S6): both Archival Neighbors
///          actions (collection-level and class sub-series) open the value-based
///          window on macOS (`ArchivalNeighborsRequest.collection` /
///          `.decimalClass`); the sheet, its target, and its loader are now iOS-only
///   1.3 — Session 2026-08-08 (#762, archival analytics Phase 1): Related Collections,
///          Cited Over Time, and Divided at NARA; the citing-volume list gains the same
///          preview-plus-"Show all" disclosure the new sections use
///   1.4 — #1301 round 2: the load `.task` is KEYED on the record, under the reuse contract at
///          `BrowserView.levelView`. As the `.archivalCollection` level's body this view can be
///          updated in place on iPad, where a bare task would leave one collection's counts,
///          related list and timeline under another collection's name
///   1.5 — #1301 round 3: the key is welded into
///          ``SwiftUI/View/archivalCollectionLoad(recordId:load:)`` so the call site has none to
///          get wrong, and the three loaded values move into ``CollectionDetailLoad``, which
///          reports them only for the record they were loaded for. Round 2's three `@State`
///          resets were the only thing standing between a reuse and another collection's figures,
///          and deleting them left every suite green (46 tests in 3 suites)
///   1.6 — #1301 round 4: the task opens ``CollectionDetailLoad`` for its record and every write
///          carries the ticket that issues, so a superseded load's late write is dropped rather
///          than adopted — round 3's adoption let a late write for A erase B's Cited Over Time
///          chart for as long as the reader stayed on B. The two awaiting loaders also stop at a
///          cancellation
///   1.7 — #1363 review round 1: the three "Show all" expansions are one ``Expansions`` value,
///          which a host may keep (``expansions``) — Browse does, so the iPad two-pane's Back from a
///          citing volume returns the lists as the reader left them; `nil` keeps them here
///   1.8 — 2026-12-06 (row L118, the owner's answers 237 and 260): the Cited Over Time export names the
///          authority's count and the day it was counted (`CollectionAuthorityStore.seriesCount`), where it named the
///          volumes indexed on this device
///   1.9 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`, and a
///          verb or pronoun a count governs agrees with it (the owner's answer 668), and "all" gives way at one
///   1.10 — 2026-12-23 (row L175, the owner's answers 806 to 809): the repository and the lot read as a reader knows them, not as
///          the authority's keys; Cited Over Time's caption says what a bar counts; and Pointed At, Not Printed is Unprinted
///          Material, as in Source Explorer
///   1.11 — 2026-12-30 (row L210): where the documents that cite it can't be read, the button that adds them to a visit says so,
///          where it did nothing
///   1.12 — 2026-12-30 (row L196): in the Corpus Browser a related collection is a page of the window's own path
struct CollectionDetailView: View {

    /// Which of the detail's lists the reader has expanded past their preview of
    /// ``CollectionRelations/previewRowCap`` rows (#1363 review round 1) — one value, so a host can
    /// keep it past the life of this view (``CollectionDetailView/expansions``).
    struct Expansions: Equatable {
        /// The Related Collections list.
        var related = false
        /// The Cited Across the Series list — the citing volumes.
        var volumes = false
        /// The Unprinted Material list's volumes.
        var pointerVolumes = false
    }

    /// The bundled authority record being shown.
    let record: AuthorityCollectionRecord

    @Environment(AppState.self) private var appState
    /// #338 step 4: the scene this view renders in (nil inside the SourceExplorer aux window), so the
    /// Archival-Neighbors sheet's open-document action targets a window — or `.anyWindow` if scene-less.
    @Environment(\.sceneID) private var sceneID
    /// Opens the S6 Archival Neighbors window (`WindowGroup(for: ArchivalNeighborsRequest.self)`)
    /// — macOS, and iPad with Stage Manager as of #241.
    @Environment(\.openWindow) private var openWindow
    /// Closes this view after an iOS hand-off, so the destination is not left under the sheet or
    /// the push this view was presented in (#825d). Harmless when the view is not presented.
    @Environment(\.dismiss) private var dismiss
    /// Told when a row hands off to a different surface, so a host that is ITSELF presented can
    /// get out of the way (#825d).
    ///
    /// Dismissing this view is not enough when it was opened from another sheet: on iOS the
    /// Archival Analytics surface is a sheet, so a hand-off to the Browse tab lands underneath
    /// it and the reader sees nothing happen. Only the host knows it is presented, so only the
    /// host can close itself.
    var onNavigateAway: (() -> Void)?
    /// #1051 B-5: when this detail is PUSHED inside a browse stack, citing-volume rows
    /// route here — appending the volume to the SAME stack — instead of the sheet-era
    /// `pendingBrowseVolume` hand-off, which flips the corpus browser's sidebar and
    /// tears down the axis back-stack the reader is standing in. `nil` (every sheet and
    /// window host) keeps the shipped hand-off behaviour unchanged.
    var onOpenVolumeInPlace: ((String) -> Void)? = nil
    /// The host's expansions, when they must outlive this view (#1363 review round 1). Browse passes
    /// its view model's per-level memory, because the iPad two-pane draws only the path's last level:
    /// a citing volume opened in place takes this view out of the hierarchy, and Back builds a new
    /// one, which started every list collapsed — hiding the volume the reader had come from. `nil`
    /// keeps them in ``ownExpansions`` — Source Explorer's sheets and window, and the macOS Corpus
    /// Browser, whose detail column is a real navigation stack.
    var expansions: Binding<Expansions>? = nil
    #if os(iOS)
    /// Gates the neighbors window on iOS (``AuxWindowGate``): false on every phone (the sheet stays the
    /// presentation); on iPad the value is plist-derived, NOT strictly "Stage Manager on" —
    /// a Full Screen Apps-mode iPad reports true and gives a full-screen window. **The #241
    /// review finding is PROBED, not owed** (W-2d/F-18, 2026-08-27, iPad Pro 13-inch simulator,
    /// iPadOS 26.5): the true report is TRUTHFUL. `openWindow` opened a real second full-screen
    /// scene, reached through the app switcher — the mode governs how windows are ARRANGED, not
    /// whether a scene can open, so no extra fallback is owed here. The measurement is stated
    /// once, in `FRUSExplorerApp`'s scene table; it drove the standalone document scene rather
    /// than this one, but both cross the same environment value and the same `openWindow`. The
    /// sheet stays for every phone: an iPhone's flag is false, and the iPhone Duo's true is overruled.
    @AuxWindowGate private var opensAuxWindows
    #endif

    /// Everything this view loads for the record it is showing, carried with the record's own id
    /// (#1301 round 3). The three accessors below read through it; see ``CollectionDetailLoad``.
    @State private var detail = CollectionDetailLoad(for: "")

    /// The S5 local counts, loaded from the user's index on appear — `nil` until they have been
    /// loaded **for this record**.
    private var localStats: IndexingPipeline.CollectionLocalStats? { detail.localStats(for: record.id) }
    /// #762: collections cited alongside this one, ranked off-main on appear. `nil` while
    /// the scan is still running for this record; empty when nothing clears the shared-volume floor.
    private var related: [RelatedCollection]? { detail.related(for: record.id) }
    /// The expansions when the host passes none.
    @State private var ownExpansions = Expansions()
    /// The expansions, wherever they are kept.
    private var expansionState: Binding<Expansions> { expansions ?? $ownExpansions }
    /// Whether the Related Collections list is expanded past ``CollectionRelations/previewRowCap``.
    private var showsAllRelated: Bool {
        get { expansionState.wrappedValue.related }
        nonmutating set { expansionState.wrappedValue.related = newValue }
    }
    /// #762: citing volumes bucketed by coverage era for this record. Empty when they reach fewer
    /// than two eras — and empty, rather than another record's, before this one's load lands.
    private var timeline: [CollectionEraCount] { detail.timeline(for: record.id) }
    /// The Cited Over Time table, non-nil while its inspector sheet is up (#832b).
    @State private var timelineInspector: ChartInspectorData?
    /// Delivery for that chart's CSV — owns the share sheet and the failure alert.
    @State private var timelineExportBox = SeriesExportBox()
    /// Whether the citing-volume list is expanded past ``CollectionRelations/previewRowCap``.
    private var showsAllVolumes: Bool {
        get { expansionState.wrappedValue.volumes }
        nonmutating set { expansionState.wrappedValue.volumes = newValue }
    }
    /// Whether the pointed-at volume list is expanded past its preview cap.
    private var showsAllPointerVolumes: Bool {
        get { expansionState.wrappedValue.pointerVolumes }
        nonmutating set { expansionState.wrappedValue.pointerVolumes = newValue }
    }
    #if os(iOS)
    /// When set, the Archival Neighbors sheet presents for the collection (or one of
    /// its class-keyed sub-series). Anchored once, on this view's `List`. iOS only —
    /// macOS opens the S6 Archival Neighbors window instead.
    @State private var neighborsTarget: CollectionNeighborsTarget? = nil
    #endif

    /// The Add-to-Archive-Visit picker over this unit's citing documents (Phase 4 — the
    /// unit-grain entry). Presented only after the full citing set is fetched, so the
    /// picker's banner discloses the exact count before anything is written. Both
    /// platforms — this view is the shared unit surface.
    @State private var planPickerRequest: PlanPickerRequest? = nil
    /// Guards the citing-set fetch against double-taps while it runs.
    @State private var isFetchingPlanSeeds = false
    /// Whether those documents couldn't be read, which the row under the button says (row L210).
    @State private var planSeedsAreUnread = false

    /// Maximum alias forms shown in the Overview section.
    private static let aliasDisplayCap = 6

    /// Whether to surface this record's NARA Catalog link (#351). A lot cluster whose baked
    /// NAID traces to a central-files `fileUnit`/flagged mis-resolution (the 60 D 627 →
    /// "Operation Mongoose" class the #335 audit flagged) is suppressed here — the downstream
    /// `collection-authority` bundle still carries the wrong NAID until the keyed re-resolution
    /// (#352), so the guard is applied at render time against the trusted central-files set. The
    /// collection identity, citing-volume list, and sub-series still show; only the wrong NARA
    /// link is withheld.
    private var showsCatalogLink: Bool {
        record.url != nil
            && CentralFilesIndexStore.shared?.isUntrustworthyNAID(record.naId) != true
    }

    /// The NARA series claiming this record's lot, when NARA divided it across more than one
    /// (#675). `nil` for every record that is not lot-keyed, and for the great majority of
    /// those that are — 117 of the 4,432 shipped records reach a divided lot.
    private var dividedLotClaimants: [LotClaimant]? {
        guard let lot = record.lotFileNorm else { return nil }
        return LotClaimantsIndexStore.shared?.claimants(forRawLot: lot)
    }

    var body: some View {
        List {
            overviewSection
            if showsCatalogLink {
                catalogSection
            }
            localSection
            if record.volumeIds.count >= CollectionRelations.minimumSharedVolumes {
                relatedCollectionsSection
            }
            if !timeline.isEmpty {
                citedOverTimeSection
            }
            if let claimants = dividedLotClaimants {
                dividedAtNARASection(claimants)
            }
            if unprintedPointers.total > 0 {
                unprintedPointersSection
            }
            citingVolumesSection
            if !record.children.isEmpty {
                subSeriesSection
            }
        }.measuresLastRows()
        .navigationTitle(String(localized: "collection.detail.title",
                                defaultValue: "Collection"))
        // Phase 4: the unit-grain picker — both platforms; this view is the shared
        // unit surface (hosted by the iOS sheet and the macOS Source Explorer window).
        .sheet(item: $planPickerRequest) { request in
            PlanPickerSheet(request: request)
                .environment(appState)
        }
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $neighborsTarget) { target in
            ArchivalNeighborsSheet(appState: appState) { scopeVolumeIds in
                await loadNeighbors(for: target, scopeVolumeIds: scopeVolumeIds)
            }
            .environment(appState)
            .environment(\.sceneID, sceneID ?? .anyWindow)
        }
        #endif
        // Anchored on the `List`, never inside the Section that draws the chart: a presentation
        // modifier applied per section (or per `Group` child) mounts once per child.
        .sheet(item: $timelineInspector) { ChartDataInspectorView(data: $0) }
        .seriesExportPresentation(timelineExportBox)
        // KEYED ON THE RECORD, under the reuse contract at `BrowserView.levelView` (#1301 round 2;
        // welded into a modifier in round 3, so there is no key at this call site to get wrong).
        // This view is the `.archivalCollection` level's whole body — `BrowseArchivalCollectionLevel`
        // mounts it inside a single `if let record` branch — so on iPad, where the detail pane
        // RENDERS the deepest path element in place, an `.archivalCollection → .archivalCollection`
        // step would update this same instance: `record` would change as a property while the
        // loaded values kept the PREVIOUS collection's local counts, related collections and era
        // timeline. That is #1301's shape with a worse screen than a spinner — one collection's
        // numbers under another's name, with nothing to say so. `CollectionDetailLoad` is the
        // other half of the answer: it reports nothing for a record it was not loaded for, and it
        // drops a write whose ticket names another record.
        //
        // Latent today (`.archivalCollection` is appended from one site, the Archives index, and
        // the related-collection rows use `NavigationLink`, which builds a fresh view), and keyed
        // for the reason `VolumeView` and `ClusterDocumentsView` are: a rule with exceptions is a
        // rule nobody can apply. Round 1's sweep missed this one because it counted bare `.task`s
        // in `FRUSExplorer/Browser` and this file is in `FRUSExplorer/SourceExplorer`.
        //
        // NO TERMINAL STATE IS OWED HERE, unlike the compilation list: none of these three loaders
        // can fail. `loadTimeline` is a manifest lookup, `loadRelated` returns `[]` when the
        // authority is absent, and `loadLocalStats` swallows its query with `try?` and falls back
        // to a zero count — so there is no failure to record and no error row to draw.
        .archivalCollectionLoad(recordId: record.id) {
            // OPENED FIRST (#1301 round 4): the three writes below present the ticket `open(for:)`
            // issues, so deleting this line does not compile (a ticket can still be minted directly
            // in this file — accepted item 7). On a reuse it empties the value, which draws "still loading" and
            // drops the previous record's arrays; it also retires the previous load's ticket, so
            // that load's late write — `loadRelated` awaits a detached pass no cancellation
            // interrupts — is dropped rather than erasing what this one has written. Round 3's
            // value ADOPTED such a write, and B's timeline, written once before this task's first
            // await, went with it.
            let ticket = detail.open(for: record.id)
            loadTimeline(with: ticket)
            await loadRelated(with: ticket)
            await loadLocalStats(with: ticket)
        }
    }

    // MARK: - Overview

    @ViewBuilder
    private var overviewSection: some View {
        Section {
            Text(record.name)
                .font(.headline)
                .textSelection(.enabled)
            // **The badge that justifies wave PV**, and it belongs on this half rather than the
            // card: everything in this section — the canonical name, the repository keyword, the
            // record group, the lot key, the variant spellings — was clustered out of FRUS's own
            // front matter and source notes by `CollectionAuthorityGenerator`. `recordGroup` is a
            // vote over parsed references, not a catalogue lookup. A reader may write "FRUS calls
            // it this" and stop there.
            //
            // The source is named HERE, per claim, and never fetched from
            // `BundledArtifactProvenance.source(ofArtifact:)` — that table holds one entry per
            // file and would answer `.naraCatalog` for both halves of this record, which is the
            // §1a error the whole wave exists to avoid.
            ProvenanceChip(source: .frusText)
            if let repository = record.repositoryName {
                LabeledContent(
                    String(localized: "collection.detail.repository", defaultValue: "Repository"),
                    value: repository
                )
            }
            if let rg = record.recordGroup {
                LabeledContent(
                    String(localized: "collection.detail.recordGroup", defaultValue: "Record Group"),
                    value: "RG \(rg)"
                )
            }
            if let lot = record.lotNumber {
                LabeledContent(
                    String(localized: "collection.detail.lot", defaultValue: "Lot File"),
                    value: lot
                )
            }
            if !record.aliases.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    Text(String(localized: "collection.detail.aliases",
                                defaultValue: "Also cited as"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    ForEach(record.aliases.prefix(Self.aliasDisplayCap), id: \.self) { alias in
                        Text(alias)
                            .font(.caption)
                            .textSelection(.enabled)
                    }
                    if record.aliases.count > Self.aliasDisplayCap {
                        Text(CountCopy.phrase(record.aliases.count - Self.aliasDisplayCap,
                                              one: String(localized: "collection.detail.aliases.more.one",
                                                          defaultValue: "%@ more spelling"),
                                              many: String(localized: "collection.detail.aliases.more.many",
                                                           defaultValue: "%@ more spellings")))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 2)
            }
        } header: {
            Text(String(localized: "collection.detail.overview.header",
                        defaultValue: "Archival Collection"))
        }
    }

    // MARK: - NARA Catalog

    @ViewBuilder
    private var catalogSection: some View {
        Section(String(localized: "collection.detail.catalog.header",
                       defaultValue: "NARA Catalog")) {
            // The other half of §1c's 77/23 split. Measured on the shipped authority, 1,014 of
            // 4,432 collections carry an identifier here; the 3,418 that do not still have
            // everything in `overviewSection`, so the absence of this section is not a gap in the
            // record but the ordinary case.
            ProvenanceChip(source: .naraCatalog)
            if let url = record.url {
                Link(destination: url) {
                    Label(String(localized: "collection.detail.catalog.open",
                                 defaultValue: "View in NARA Catalog"),
                          systemImage: "building.columns")
                }
                .help(String(localized: "browser.sources.catalog.help",
                             defaultValue: "View this collection in the NARA Catalog"))
            }
            if let naId = record.naId {
                Text(String(format: String(localized: "collection.detail.catalog.naid %@",
                                           defaultValue: "NAID %@"),
                            naId))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Local stats (S5)

    @ViewBuilder
    private var localSection: some View {
        WrappingFooterSection {
            // Row L198 (issue 2407): "No document in your indexed volumes cites this collection" stood for both.
            if appState.searchIndexFailure != nil {
                Text(SearchIndexFailureCopy.message)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else if detail.isLocalStatsUnread(for: record.id) {
                Text(FailureWords.sourceNotesNotRead)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else if let stats = localStats {
                if stats.documentCount > 0 {
                    Text(CountCopy.phrase(stats.documentCount,
                                          one: String(localized: "collection.detail.local.counts.one",
                                                      defaultValue: "In your indexed volumes, %1$@ document cites this collection."),
                                          many: String(localized: "collection.detail.local.counts.many",
                                                       defaultValue: "In your indexed volumes, %1$@ documents in %2$@ cite this collection."),
                                          then: [CountCopy.volumes(stats.volumeCount)]))
                        .font(.callout)
                    Button {
                        // S6/#241: window wherever windows exist (macOS; iPad with Stage
                        // Manager) — the neighbor list is a work list and must survive row
                        // navigation; sheet only where they do not.
                        #if os(iOS)
                        guard opensAuxWindows else {
                            neighborsTarget = CollectionNeighborsTarget(decimalClass: nil)
                            return
                        }
                        appState.openAuxWindow(ArchivalNeighborsRequest(collectionRecord: record), from: sceneID, using: openWindow)
                        #else
                        // This view is hosted in the Source Explorer window's Collections
                        // segment — the neighbors window inherits its provenance.
                        let request = ArchivalNeighborsRequest(collectionRecord: record)
                        appState.bindTool(.archivalNeighbors(request),
                                          to: appState.provenance(of: .sourceExplorer))
                        openWindow(value: request)
                        #endif
                    } label: {
                        Label(String(localized: "collection.detail.neighbors",
                                     defaultValue: "Show Archival Neighbors"),
                              systemImage: "archivebox")
                    }
                    .accessibilityHint(String(localized: "collection.detail.neighbors.hint",
                                              defaultValue: "Lists your indexed documents drawn from this collection"))
                    // Archive Visits Phase 4 — the UNIT-GRAIN entry: seed a plan from every
                    // indexed document drawn from this unit, the count disclosed on the
                    // control itself and again on the picker's banner before anything is
                    // written (the unit tail is real: p99 = 506 citing documents, max
                    // 17,613 — nothing that size may be added silently).
                    Button {
                        Task { await fetchCitingDocumentsForPlan(expected: stats.documentCount) }
                    } label: {
                        Label(CountCopy.phrase(stats.documentCount,
                                               one: String(localized: "collection.detail.addToVisit.one",
                                                           defaultValue: "Add the %@ citing document to an Archives Visit…"),
                                               many: String(localized: "collection.detail.addToVisit.many",
                                                            defaultValue: "Add the %@ citing documents to an Archives Visit…")),
                              systemImage: "building.columns")
                    }
                    .rowIconDims()
                    .disabled(isFetchingPlanSeeds)
                    if planSeedsAreUnread {
                        Text(FailureWords.sourceNotesNotRead).font(.callout).foregroundStyle(.secondary)
                    }
                } else {
                    Text(String(localized: "collection.detail.local.empty",
                                defaultValue: "No document in your indexed volumes cites this collection. The volumes that cite it, or list it as a source, are below, under Cited Across the Series."))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            } else {
                HStack {
                    ProgressView()
                    Text(String(localized: "collection.detail.local.loading",
                                defaultValue: "Counting your indexed documents…"))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text(String(localized: "collection.detail.local.header",
                        defaultValue: "In Your Library"))
        } footer: {
            Text(String(localized: "collection.detail.local.footer",
                        defaultValue: "This counts only the volumes you’ve indexed. Cited Across the Series, below, covers every volume, downloaded or not."))
        }
    }

    // MARK: - Unit-grain seeding (Archive Visits Phase 4)

    /// The citing-set fetch ceiling — above the measured per-unit maximum (17,613), so the
    /// fetch is whole in practice; the guard below still discloses a shortfall rather than
    /// letting a capped list present itself as the unit.
    private static let planSeedFetchCeiling = 20_000

    /// Fetches every indexed document drawn from this unit — the SAME match clause the
    /// Archival Neighbors list runs (`collectionNeighbors`, built from the record's own
    /// fields), with the limit raised past the corpus's per-unit maximum — and presents the
    /// picker over the whole set, source-only preset (these documents are DRAWN FROM the
    /// unit; that is the claim a unit-grain seed makes).
    private func fetchCitingDocumentsForPlan(expected: Int) async {
        guard let pipeline = appState.indexingPipeline, !isFetchingPlanSeeds else { return }
        isFetchingPlanSeeds = true
        planSeedsAreUnread = false
        defer { isFetchingPlanSeeds = false }
        let result: (documents: [IndexingPipeline.RelatedDocument], totalCount: Int, basis: String?)
        do {
            result = try await pipeline.collectionNeighbors(
                lotFileNorm: record.lotFileNorm,
                repository: record.repository,
                recordGroup: record.recordGroup,
                names: [record.name] + record.aliases,
                limit: Self.planSeedFetchCeiling)
        } catch {
            FailureWords.note(error, "Reading the documents that cite a collection, for a visit")
            planSeedsAreUnread = true
            return
        }
        guard !result.documents.isEmpty else { return }
        // The honest-shortfall guard: unreachable while the ceiling clears the corpus
        // maximum, but a capped fetch must never present itself as the whole unit.
        let basis: String
        if result.totalCount > result.documents.count {
            basis = CountCopy.phrase(result.totalCount,
                                     one: String(localized: "archiveVisit.basis.unit.partial.one",
                                                 defaultValue: "from the first %2$@ of %1$@ document that cites “%3$@”"),
                                     many: String(localized: "archiveVisit.basis.unit.partial.many",
                                                  defaultValue: "from the first %2$@ of %1$@ documents that cite “%3$@”"),
                                     then: [result.documents.count.formatted(), record.name])
        } else {
            basis = String(format: String(
                localized: "archiveVisit.basis.unit %@",
                defaultValue: "from the documents that cite “%@”"), record.name)
        }
        planPickerRequest = PlanPickerRequest(
            documents: result.documents.map { (volumeId: $0.volumeId,
                                               documentId: $0.documentId) },
            includeSource: true, includeExternalRefs: false,
            basis: basis,
            suggestedName: record.name)
    }

    // MARK: - Related collections (#762-A)

    @ViewBuilder
    private var relatedCollectionsSection: some View {
        WrappingFooterSection {
            if let related {
                if related.isEmpty {
                    Text(String(localized: "collection.detail.related.empty",
                                defaultValue: "No other collection is cited alongside this one in two or more volumes."))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                } else {
                    let shown = showsAllRelated
                        ? related
                        : Array(related.prefix(CollectionRelations.previewRowCap))
                    ForEach(shown) { item in
                        #if os(macOS)
                        // In the Corpus Browser the collection is one more page of the window's path, as every page there is, so
                        // that its volumes open in place and Document ▸ Back takes one step (row L196).
                        if onOpenVolumeInPlace != nil {
                            NavigationLink(value: CorpusNavValue.collection(collectionId: item.record.id)) { relatedRow(item) }
                        } else {
                            relatedLink(item)
                        }
                        #else
                        relatedLink(item)
                        #endif
                    }
                    if related.count > CollectionRelations.previewRowCap {
                        Button {
                            showsAllRelated.toggle()
                        } label: {
                            Text(showsAllRelated
                                 ? String(localized: "collection.detail.related.showFewer",
                                          defaultValue: "Show fewer")
                                 : CountCopy.phrase(related.count,
                                                    one: String(localized: "collection.detail.related.showAll.one",
                                                                defaultValue: "Show %@ related collection"),
                                                    many: String(localized: "collection.detail.related.showAll.many",
                                                                 defaultValue: "Show all %@ related collections")))
                        }
                    }
                }
            } else {
                HStack {
                    ProgressView()
                    Text(String(localized: "collection.detail.related.loading",
                                defaultValue: "Finding collections cited alongside this one…"))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text(String(localized: "collection.detail.related.header",
                        defaultValue: "Related Collections"))
        } footer: {
            Text(String(localized: "collection.detail.related.footer",
                        defaultValue: "These collections are cited in the same volumes as this one, in a list of sources or in a document’s source note. Each bar shows what share of the less-cited collection’s volumes cite both, and the largest share comes first. The same volume doesn’t mean the same documents."))
        }
    }

    /// A Related Collections row that opens its collection's page over this one, in whatever stack this page is in.
    private func relatedLink(_ item: RelatedCollection) -> some View {
        NavigationLink {
            CollectionDetailView(record: item.record)
                .environment(appState)
        } label: {
            relatedRow(item)
        }
    }

    /// One Related Collections row: identity on the left, the shared count and an overlap
    /// meter on the right.
    ///
    /// The meter shows the coefficient the list is ranked on, but it saturates readily — any
    /// partner whose citing volumes all sit inside this record's scores a full bar — so equal
    /// meters are the common case, and what separates rows within them is the shared count
    /// printed above it.
    @ViewBuilder
    private func relatedRow(_ item: RelatedCollection) -> some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(item.record.name)
                    .font(.callout)
                if let provenance = Self.provenanceCaption(for: item.record) {
                    Text(provenance)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 4) {
                Text(CountCopy.phrase(item.sharedVolumeCount,
                                      one: String(localized: "collection.detail.related.shared.one",
                                                  defaultValue: "%@ shared volume"),
                                      many: String(localized: "collection.detail.related.shared.many",
                                                   defaultValue: "%@ shared volumes")))
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                overlapMeter(item.overlap)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text(String(format: String(
            localized: "collection.detail.related.overlap.value %@",
            defaultValue: "Overlap %@"),
            item.overlap.formatted(.percent.precision(.fractionLength(0))))))
    }

    /// The 56×4pt overlap meter. Decorative — the coefficient reaches VoiceOver through the
    /// row's accessibility value, so the shape itself is hidden rather than announced twice.
    private func overlapMeter(_ overlap: Double) -> some View {
        let fraction = min(max(overlap, 0), 1)
        return Capsule()
            .fill(.quaternary)
            .frame(width: 56, height: 4)
            .overlay(alignment: .leading) {
                Capsule()
                    .fill(Color.accentColor)
                    .frame(width: max(2, 56 * fraction), height: 4)
            }
            .accessibilityHidden(true)
    }

    /// `"Department of State · RG 59"` — whichever of the two the record carries, or `nil`.
    private static func provenanceCaption(for record: AuthorityCollectionRecord) -> String? {
        let parts = [record.repositoryName, record.recordGroup.map { "RG \($0)" }].compactMap { $0 }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    // MARK: - Cited over time (#762-C)

    @ViewBuilder
    private var citedOverTimeSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                let peak = max(timeline.map(\.volumeCount).max() ?? 1, 1)
                Chart {
                    ForEach(timeline) { bucket in
                        BarMark(
                            x: .value(String(localized: "collection.detail.timeline.x",
                                             defaultValue: "Coverage era"),
                                      bucket.era.shortLabel),
                            y: .value(String(localized: "collection.detail.timeline.y",
                                             defaultValue: "Citing volumes"),
                                      bucket.volumeCount)
                        )
                        // Tint tracks height so the shape survives a glance at 92pt, where
                        // three bars within one volume of each other are otherwise level.
                        .foregroundStyle(Color.accentColor
                            .opacity(0.45 + 0.55 * Double(bucket.volumeCount) / Double(peak)))
                        .accessibilityLabel(Text(bucket.era.fullLabel))
                        .accessibilityValue(Text(bucket.volumeCount, format: .number))
                    }
                }
                .chartYAxis(.hidden)
                .chartXAxis {
                    AxisMarks { _ in
                        AxisValueLabel()
                    }
                }
                .frame(height: 92)
                .axChartDescriptor(inspector: timelineTable, title: timelineExportTitle)
                Text(String(format: String(
                    localized: "collection.detail.timeline.caption %@",
                    defaultValue: "Each bar counts the volumes that cite this collection, and each volume is in one bar. %@"),
                    CollectionRelations.timelineNarrative(for: timeline)))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                timelineControls
            }
            .padding(.vertical, 4)
        } header: {
            Text(String(localized: "collection.detail.timeline.header",
                        defaultValue: "Cited Over Time"))
        }
    }

    /// The chart's title wherever it is named outside the section header — the inspector sheet and
    /// the export's methods statement, which both leave this screen and so cannot say only
    /// "Cited Over Time".
    private var timelineExportTitle: String {
        String(format: String(localized: "collection.detail.timeline.exportTitle %@",
                              defaultValue: "%@ — cited over time"), record.name)
    }

    /// The chart's tabular form: one value feeding the inspector, the CSV, and the Audio Graph
    /// descriptor, so the numbers a reader sees, hears, and takes away cannot drift apart.
    private var timelineTable: ChartInspectorData {
        ChartInspectorData(
            id: "collection.detail.timeline",
            title: timelineExportTitle,
            columns: [
                String(localized: "collection.detail.timeline.x", defaultValue: "Coverage era"),
                String(localized: "collection.detail.timeline.y", defaultValue: "Citing volumes"),
            ],
            rowCells: timeline.map { [$0.era.fullLabel, "\($0.volumeCount)"] })
    }

    /// "View as table" and the export menu (#832b), the pair every other analytics chart carries.
    ///
    /// Composed here rather than by adopting ``SeriesChartCard`` because this chart lives in a
    /// `List` section whose header already names it; the card would draw a second heading directly
    /// beneath the first. CSV only, no figure — the same shape as the Your Library cards.
    private var timelineControls: some View {
        HStack(spacing: 16) {
            Spacer()
            Button {
                timelineInspector = timelineTable
            } label: {
                Label(String(localized: "series.inspector.viewTable",
                             defaultValue: "View as table"),
                      systemImage: "tablecells")
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            .accessibilityLabel(Text(String(
                localized: "collection.detail.timeline.viewTable.a11y",
                defaultValue: "View cited over time as a table")))
            AnalyticsSectionExportControl(
                isEnabled: !timeline.isEmpty,
                exportCSV: {
                    timelineExportBox.deliver(
                        timelineTable,
                        ArchivalAnalyticsExport.collectionTimeline(
                            collectionName: record.name, counted: CollectionAuthorityStore.seriesCount))
                })
        }
    }

    /// Opens a citing volume in the browser (#825d).
    ///
    /// These rows have been inert since the section's first commit — `git show d7c53185` has the
    /// same `ForEach` of plain `VStack`s — while the sibling list in `VolumeSourcesView` that
    /// shows the *same* volumes for the *same* collection has been navigable since the UI audit
    /// that recorded "the rows used to be dead ends". This is that fix, applied to the surface
    /// that superseded it, through the same `pendingBrowseVolume` hand-off both platforms consume.
    ///
    /// The presenting sheet is deliberately left open on macOS, matching the sibling: the
    /// Corpus Browser is a separate window there, so dismissing would throw away the reader's
    /// place in a list they are working through.
    private func openVolume(_ volumeId: String) {
        // #1051 B-5: a push host keeps the reader in their axis stack — see the property doc.
        if let onOpenVolumeInPlace {
            onOpenVolumeInPlace(volumeId)
            return
        }
        appState.openBrowseVolume(volumeId, from: sceneID)
        #if os(macOS)
        openWindow.fronting(id: "frus.corpusBrowser")
        #else
        appState.openTab(.browse, from: sceneID)
        dismiss()
        onNavigateAway?()
        #endif
    }

    // MARK: - Divided at NARA (#762-F)

    @ViewBuilder
    private func dividedAtNARASection(_ claimants: [LotClaimant]) -> some View {
        WrappingFooterSection {
            // Every value below is NARA's own assertion — a `variantControlNumber` on a series IS
            // the catalogue saying that series holds this lot — so the claimant titles, NAIDs and
            // HMS/MLR entry numbers are catalogue values, not readings of FRUS. The section's
            // title says "at NARA" and could be taken to make that obvious, but a reader copying
            // an entry number into a request slip is citing the catalogue and should know it.
            ProvenanceChip(source: .naraCatalog)
            VStack(alignment: .leading, spacing: 4) {
                // Two or more, always: the claimants' file holds no lot with one.
                Text(String(format: String(localized: "collection.detail.divided.intro %@",
                                           defaultValue: "NARA divided this lot file across %@ series."),
                            claimants.count.formatted()))
                    .font(.callout)
                if let naId = record.naId, claimants.contains(where: { $0.naId == naId }) {
                    Text(String(localized: "collection.detail.divided.oneOfThem",
                                defaultValue: "The NARA Catalog link above points to one of them; the citation alone does not say which holds a given document."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 2)
            ForEach(Array(claimants.enumerated()), id: \.offset) { _, claimant in
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(claimant.title)
                            .font(.callout)
                            .textSelection(.enabled)
                        Text(Self.claimantCaption(claimant))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        if let entries = claimant.hmsMlrEntryNumbers, !entries.isEmpty {
                            Text(String(format: String(
                                localized: "collection.detail.divided.entries %@",
                                defaultValue: "Entry %@"),
                                entries.joined(separator: ", ")))
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }
                    Spacer(minLength: 8)
                    if let url = URL(string: claimant.catalogURL) {
                        Link(String(localized: "collection.detail.divided.view",
                                    defaultValue: "View"),
                             destination: url)
                            .font(.callout)
                    }
                }
                .padding(.vertical, 2)
            }
        } header: {
            Text(String(localized: "collection.detail.divided.header",
                        defaultValue: "Divided at NARA"))
        } footer: {
            Text(CountCopy.phrase(LotClaimantsIndexStore.shared?.lots.count ?? 0,
                                  one: String(localized: "collection.detail.divided.footer.one",
                                              defaultValue: "FRUS cites %@ lot that NARA divided among more than one series."),
                                  many: String(localized: "collection.detail.divided.footer.many",
                                               defaultValue: "FRUS cites %@ lots that NARA divided among more than one series.")))
        }
    }

    /// `"NAID 4682721 · RG 59 · 1948–1961"` — every field NARA states about the claiming
    /// series. Deliberately not a per-series document count: a FRUS citation names a lot and
    /// never a series, so which of the claimants holds a given document is exactly the fact
    /// NARA's division destroyed.
    private static func claimantCaption(_ claimant: LotClaimant) -> String {
        var parts = [String(format: String(localized: "collection.detail.divided.naid %@",
                                           defaultValue: "NAID %@"), claimant.naId)]
        if let rg = claimant.recordGroup { parts.append("RG \(rg)") }
        if let dates = claimant.dateRange { parts.append(dates) }
        return parts.joined(separator: " · ")
    }

    // MARK: - Pointed at, not drawn from (#829b)

    /// What the editors' footnotes point at here, and from where.
    ///
    /// **A different body of evidence from every other count on this screen, and the copy has to
    /// keep saying so.** Everywhere else — In Your Library, Cited Across the Series, the timeline —
    /// counts documents FRUS *printed from* this collection. This counts footnotes that pointed a
    /// reader at material here that FRUS did **not** print. The two must never be added: that
    /// addition is the defect #783 removed, and `externalCitationStats` exists as a separate method
    /// to keep it out.
    ///
    /// Bundled and corpus-wide, so it renders with **zero volumes indexed** — which is most of its
    /// value, since the In Your Library section directly above it is empty until the reader has
    /// downloaded a citing volume.
    private var unprintedPointers: (total: Int, volumes: [(volumeId: String, count: Int)]) {
        guard let index = ExternalCitationIndexStore.shared else { return (0, []) }
        return (index.referenceCount(forCollectionId: record.id),
                index.volumeCounts(forCollectionId: record.id))
    }

    @ViewBuilder
    private var unprintedPointersSection: some View {
        let pointers = unprintedPointers
        WrappingFooterSection {
            Text(CountCopy.phrase(pointers.total,
                                  one: String(localized: "collection.detail.unprinted.counts.one",
                                              defaultValue: "In %2$@, the editors’ footnotes cite unprinted records in this collection once."),
                                  many: String(localized: "collection.detail.unprinted.counts.many",
                                               defaultValue: "In %2$@, the editors’ footnotes cite unprinted records in this collection %1$@ times."),
                                  then: [CountCopy.volumes(pointers.volumes.count)]))
                .font(.callout)
            ForEach(showsAllPointerVolumes
                    ? pointers.volumes
                    : Array(pointers.volumes.prefix(CollectionRelations.previewRowCap)),
                    id: \.volumeId) { entry in
                Button {
                    openVolume(entry.volumeId)
                } label: {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(appState.manifestStore.entry(forVolumeId: entry.volumeId)?.displayTitle
                                 ?? entry.volumeId)
                                .font(.callout)
                            Text(entry.volumeId)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 12)
                        Text(verbatim: entry.count.formatted(.number))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                    // The greedy frame must come before the shape, or only the text is tappable.
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint(String(localized: "collection.detail.unprinted.row.hint",
                                          defaultValue: "Opens this volume in the browser"))
            }
            if pointers.volumes.count > CollectionRelations.previewRowCap {
                Button {
                    showsAllPointerVolumes.toggle()
                } label: {
                    Text(showsAllPointerVolumes
                         ? String(localized: "collection.detail.unprinted.showFewer",
                                  defaultValue: "Show fewer")
                         : CountCopy.phrase(pointers.volumes.count,
                                            one: String(localized: "collection.detail.unprinted.showAll.one",
                                                        defaultValue: "Show %@ volume"),
                                            many: String(localized: "collection.detail.unprinted.showAll.many",
                                                         defaultValue: "Show all %@ volumes")))
                }
            }
        } header: {
            Text(String(localized: "collection.detail.unprinted.header",
                        defaultValue: "Unprinted Material"))
        } footer: {
            Text(String(localized: "collection.detail.unprinted.footer",
                        defaultValue: "These are records the editors cite but don’t print. The counts above are of documents the volumes print, so the two are never added together."))
        }
    }

    // MARK: - Citing volumes (corpus-wide, from the artifact)

    @ViewBuilder
    private var citingVolumesSection: some View {
        Section {
            let shown = showsAllVolumes
                ? record.volumeIds
                : Array(record.volumeIds.prefix(CollectionRelations.previewRowCap))
            ForEach(shown, id: \.self) { volumeId in
                Button {
                    openVolume(volumeId)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(appState.manifestStore.entry(forVolumeId: volumeId)?.displayTitle ?? volumeId)
                            .font(.callout)
                        Text(volumeId)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                    // The greedy frame must come before the shape, or only the text is tappable.
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint(String(localized: "collection.detail.volumes.row.hint",
                                          defaultValue: "Opens this volume in the browser"))
            }
            if record.volumeIds.count > CollectionRelations.previewRowCap {
                Button {
                    showsAllVolumes.toggle()
                } label: {
                    Text(showsAllVolumes
                         ? String(localized: "collection.detail.volumes.showFewer",
                                  defaultValue: "Show fewer")
                         : CountCopy.phrase(record.volumeIds.count,
                                            one: String(localized: "collection.detail.volumes.showAll.one",
                                                        defaultValue: "Show %@ volume"),
                                            many: String(localized: "collection.detail.volumes.showAll.many",
                                                         defaultValue: "Show all %@ volumes")))
                }
            }
        } header: {
            Text(CountCopy.phrase(record.volumeIds.count,
                                  one: String(localized: "collection.detail.volumes.header.one",
                                              defaultValue: "Cited Across the Series (%@ volume)"),
                                  many: String(localized: "collection.detail.volumes.header.many",
                                               defaultValue: "Cited Across the Series (%@ volumes)")))
        }
    }

    // MARK: - Sub-series (S4 level 2)

    @ViewBuilder
    private var subSeriesSection: some View {
        Section {
            ForEach(Array(record.children.enumerated()), id: \.offset) { _, child in
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(child.name)
                            .font(.callout)
                            .textSelection(.enabled)
                        if child.volumeIds.count > 1 {
                            Text(CountCopy.phrase(child.volumeIds.count,
                                                  one: String(localized: "collection.detail.child.volumes.one",
                                                              defaultValue: "Cited in %@ volume"),
                                                  many: String(localized: "collection.detail.child.volumes.many",
                                                               defaultValue: "Cited in %@ volumes")))
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Spacer(minLength: 8)
                    if let cls = child.decimalClass {
                        Button {
                            // Same gate as the record-level action above (#241).
                            #if os(iOS)
                            guard opensAuxWindows else {
                                neighborsTarget = CollectionNeighborsTarget(decimalClass: cls)
                                return
                            }
                            appState.openAuxWindow(ArchivalNeighborsRequest.decimalClass(cls), from: sceneID, using: openWindow)
                            #else
                            // Same provenance inheritance as the record-level action above.
                            let request = ArchivalNeighborsRequest.decimalClass(cls)
                            appState.bindTool(.archivalNeighbors(request),
                                              to: appState.provenance(of: .sourceExplorer))
                            openWindow(value: request)
                            #endif
                        } label: {
                            Image(systemName: "archivebox")
                        }
                        .buttonStyle(.borderless)
                        .help(String(localized: "browser.sources.archivalNeighbors.help",
                                     defaultValue: "Show indexed documents drawn from this archival source"))
                        .accessibilityLabel(String(localized: "browser.sources.archivalNeighbors",
                                                   defaultValue: "Archival Neighbors"))
                    }
                }
                .padding(.vertical, 2)
            }
        } header: {
            Text(String(localized: "collection.detail.children.header",
                        defaultValue: "Sub-Series"))
        }
    }

    // MARK: - Loading

    /// Ranks the collections cited alongside this one (#762-A).
    ///
    /// Off-main because it intersects this record's volume list against all 4,432 shipped
    /// records; sub-millisecond in practice, but it runs on the same appear as the SQLite
    /// local-stats query and neither should be able to hold a frame.
    ///
    /// - Parameter ticket: What `CollectionDetailLoad.open(for:)` issued this load.
    private func loadRelated(with ticket: CollectionDetailLoad.Ticket) async {
        let focus = record
        let ranked = await Task.detached(priority: .userInitiated) {
            guard let index = CollectionAuthorityStore.shared else { return [RelatedCollection]() }
            return CollectionRelations.related(to: focus, in: index.collections)
        }.value
        // `.task(id:)` cancels this task when the level moves to another collection, but awaiting a
        // detached task's `value` is not a cancellation point, so execution reaches here either
        // way. Two guards, and the ticket is the one the tests pin: a cancelled load stops here, and
        // a write that got past this anyway is dropped by `CollectionDetailLoad` unless its ticket
        // names the record the value now holds.
        guard !Task.isCancelled else { return }
        detail.record(related: ranked, with: ticket)
    }

    /// Buckets the citing volumes by coverage era (#762-C).
    ///
    /// Main-thread on purpose: it is one O(1) manifest lookup per citing volume (157 at the
    /// widest record in the corpus), and `ManifestStore` is main-actor isolated.
    ///
    /// - Parameter ticket: What `CollectionDetailLoad.open(for:)` issued this load.
    private func loadTimeline(with ticket: CollectionDetailLoad.Ticket) {
        let midpoints = record.volumeIds.compactMap { volumeId -> Int? in
            appState.manifestStore.entry(forVolumeId: volumeId)?.coveredYears?.middle
        }
        detail.record(timeline: CollectionRelations.citedOverTime(volumeMidpoints: midpoints),
                      with: ticket)
    }

    /// Loads the S5 local counts from the user's index.
    ///
    /// - Parameter ticket: What `CollectionDetailLoad.open(for:)` issued this load.
    private func loadLocalStats(with ticket: CollectionDetailLoad.Ticket) async {
        guard let pipeline = appState.indexingPipeline else {
            // An index that wouldn't open says so in the section itself (row L198, issue 2407).
            detail.record(localStats: IndexingPipeline.CollectionLocalStats(documentCount: 0,
                                                                            volumeCount: 0),
                          with: ticket)
            return
        }
        let counted: IndexingPipeline.CollectionLocalStats
        do {
            counted = try await pipeline.localCollectionStats(
                lotFileNorm: record.lotFileNorm,
                repository: record.repository,
                recordGroup: record.recordGroup,
                names: [record.name] + record.aliases
            )
        } catch {
            // It read as no document until row L198.
            guard !Task.isCancelled else { return }
            FailureWords.note(error, "Counting a collection’s documents")
            detail.recordUnreadLocalStats(with: ticket)
            return
        }
        // The two guards `loadRelated` describes. Here the cancellation check only saves a redundant
        // write: `localCollectionStats` is a synchronous actor method with no cancellation point that
        // throws only on an SQLite error, so a cancelled task's count is the same count, and a write
        // for the same record carries the same data.
        guard !Task.isCancelled else { return }
        detail.record(localStats: counted, with: ticket)
    }

    #if os(iOS)
    /// Runs the Archival Neighbors query for the collection (or a class sub-series).
    /// iOS sheet loader only — the macOS window reconstructs the identical queries
    /// from its `ArchivalNeighborsRequest` value.
    ///
    /// The collection-level query is `IndexingPipeline.collectionNeighbors` — the
    /// same OR-union clause `localCollectionStats` counts with, so the sheet's total
    /// always equals the "N documents in M volumes" line above the button.
    private func loadNeighbors(for target: CollectionNeighborsTarget,
                               scopeVolumeIds: Set<String>?) async -> ArchivalNeighborsResult {
        let record = record
        return await .ofSource(in: appState.indexingPipeline) {
            if let cls = target.decimalClass {
                return try await $0.archivalNeighbors(
                    forLotFile: nil, recordGroup: nil, series: nil,
                    repository: nil, decimalClass: cls,
                    scopeVolumeIds: scopeVolumeIds)
            }
            return try await $0.collectionNeighbors(
                lotFileNorm: record.lotFileNorm,
                repository: record.repository,
                recordGroup: record.recordGroup,
                names: [record.name] + record.aliases,
                scopeVolumeIds: scopeVolumeIds)
        }
    }
    #endif
}

#if os(iOS)

// MARK: - CollectionNeighborsTarget

/// Identifiable `.sheet(item:)` target for the detail view's Archival Neighbors
/// actions: `decimalClass == nil` queries the collection itself; a class key queries
/// one class-keyed sub-series. iOS only — macOS routes both actions to the S6
/// Archival Neighbors window via `ArchivalNeighborsRequest`.
private struct CollectionNeighborsTarget: Identifiable {
    /// The sub-series class key, or `nil` for the collection-level query.
    let decimalClass: String?
    let id = UUID()
}

#endif

// MARK: - CollectionDetailSheet

/// `.sheet(item:)` wrapper around ``CollectionDetailView`` for list surfaces (the
/// volume Sources list, the browse-by-collection list): its own `NavigationStack`
/// and a Done button.
struct CollectionDetailSheet: View {

    /// The bundled authority record being shown.
    let record: AuthorityCollectionRecord
    /// Forwarded to ``CollectionDetailView/onNavigateAway``, so a host that is itself presented
    /// can close when a row hands off to another surface (#825d).
    var onNavigateAway: (() -> Void)?

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            CollectionDetailView(record: record, onNavigateAway: onNavigateAway)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(String(localized: "common.done", defaultValue: "Done")) { dismiss() }
                    }
                }
        }
        #if os(macOS)
        .frame(minWidth: 460, minHeight: 480)
        #endif
    }
}

// MARK: - Presenting hosts

extension CollectionDetailSheet {

    /// Runs `action` when a row inside the record hands off to another surface.
    ///
    /// A modifier rather than an initializer argument because the closure is about the *host's*
    /// presentation, not about the record: the four existing call sites do not need it and
    /// should not have to name it.
    func onNavigateAwayFromCollection(_ action: @escaping () -> Void) -> CollectionDetailSheet {
        var copy = self
        copy.onNavigateAway = action
        return copy
    }
}
