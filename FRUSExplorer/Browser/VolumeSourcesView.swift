// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - VolumeSourcesView

/// Shows the archival sources list from a volume's front-matter `<div type="sources">` section.
///
/// Sources are loaded from `IndexingPipeline.volumeSources(forVolumeId:)`, which queries the
/// `volume_sources` SQLite table populated during indexing. Entries are shown in insertion
/// order (matching the TEI source list). Each entry displays:
/// - `rawText`: the full human-readable citation string (always present)
/// - `recordGroup` / `repository` / `lotFile` / `seriesName` as secondary metadata when non-nil
///
/// The view is embedded inside `CompilationView` when the browser navigates to a
/// `<div type="sources">` structural section.
///
/// ## Indexing Dependency
/// The `volume_sources` table is populated during indexing — volumes that have not been
/// indexed yet will show an empty list with a prompt to index the volume.
///
/// Version history:
///   1.0 — Session 2026-06-08: initial implementation
///   1.1 — Session 2026-07-03: sheet presentation HOISTED to the embedding parents
///          (CompilationView / the macOS corpus-browser section view). Modifiers on
///          `Group`/`Section` inside `List` content apply per child/row, so any
///          `.sheet(item:)` attached in this section-emitting view creates multiple
///          presenters over one binding — the reported Archival Neighbors open/close
///          loop (the first fix moved the anchor from the Group to a Section, which
///          did not help for the same reason). Targets are now `@Binding`s; the target
///          types and `VolumeSourcesCrossVolumeSheet` became internal for the parents
///   1.2 — Session 2026-07-03 (Source Explorer Phase 3 step 2): `makeNeighborsTarget`
///          gains the presidential-library and decimal-class target kinds (and became
///          a testable static); bibliography rows render as plain rows in their own
///          section, excluded by construction from every neighbor/catalog affordance.
///   1.3 — Session 2026-07-03 (Phase 3 adversarial-review fixes): the bibliography
///          kind is now detected from the encodings the corpus actually uses
///          (`Published Sources` pseudo-heading subtrees and published-sources
///          section heads, not just the corpus-unused `listofworks`), so this view's
///          Published Sources section renders for real volumes.
///   1.4 — Session 2026-07-03 (Source Explorer Phase 4 step 2): rows that resolve to
///          a bundled collection-authority record (`CollectionAuthorityStore`, via the
///          shared `CollectionKeying.frontMatterIdentity` derivation) upgrade the
///          cross-volume affordance to the full Collection detail (aliases, NAID link,
///          S5 local counts, sub-series); the old `VolumeSourcesIndexStore` cross-
///          volume sheet remains as the fallback for headings the authority does not
///          track. Neighbors targets carry the record's alias fallback for the
///          display-time grain-mismatch retry in the matcher.
///   1.5 — Session 2026-07-04 (Source Explorer Phase 5 step 1): three-state neighbor
///          affordance. After `loadSources`, ONE batched query
///          (`IndexingPipeline.archivalNeighborCounts(forKeys:)`) resolves neighbor
///          counts for every keyed entry (grouped per key family — no per-row
///          queries), and rows render: no key → no affordance; keyed with 0 → a
///          subdued affordance with an honest "nothing in your index cites this"
///          hint; keyed with N → the button with a count badge. Counts use the
///          direct key paths only — the Phase-4 alias fallback is excluded (cost:
///          it fans out per record; see `archivalNeighborCounts`), so an opened
///          sheet can exceed its badge (including 0 → N) when the fallback fires.
///   1.6 — Session 2026-07-04 (Source Explorer Phase 5 S6): on macOS the neighbors
///          affordance opens the Archival Neighbors WINDOW
///          (`openWindow(value: ArchivalNeighborsRequest(volumeSource:))`) instead of
///          setting the hoisted sheet binding — `openWindow` is an action, not a
///          presentation modifier, so it is safe inside this section-emitting view.
///          `sourceNeighborsTarget` is now written on iOS only.
///   1.7 — Session 2026-07-04 (Phase 5 adversarial-review fixes): neighbor-count
///          badges refresh when a bulk indexing run finishes
///          (`currentIndexingProgress` → `nil`, mirroring CompilationView's
///          observer) — previously a stale subdued 0 kept asserting "no documents
///          in your indexed volumes cite this collection" after the user indexed
///          more volumes mid-session.
///   1.8 — Session 2026-07-04 (macOS UI audit B2): on macOS the cross-volume
///          affordance opens the Cross-Volume Provenance WINDOW
///          (`openWindow(value: CrossVolumeProvenanceRequest(…))`) instead of setting
///          the hoisted sheet binding — mirroring the S6 neighbors conversion.
///          `crossVolumeTarget` is now written on iOS only.
///   1.9 — 2026-12-05: row L110 — the neighbors affordance's VoiceOver label says its count through `CountCopy`,
///          "1 indexed document" at one, where it said "1 indexed documents" (`neighborsAccessibilityLabel(count:)`)
///   1.10 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
///   1.11 — 2026-12-23 (row L175, the owner's answer 820): a source whose list prints a colon after it gains its number, and one
///          kept by a bureau no longer shows the bureau's; and a 0 says that the list also tries the other names
///   1.12 — 2026-12-28 (row L186, #2368): reads the list again when an indexing pass over its volume ends, as after an update,
///          where it kept the old one until it was opened again. The branches the reader had closed stay closed
///   1.13 — 2026-12-30 (row L210, the owner's answer 1069): a list that can't be read says so, with *Retry*, where it read
///          "No Sources Listed"
struct VolumeSourcesView: View {

    /// The volume whose sources list is being shown.
    let volumeId: String

    @Environment(AppState.self) private var appState
    /// Opens the S6 Archival Neighbors window (`WindowGroup(for: ArchivalNeighborsRequest.self)`)
    /// — macOS, and iPad with windowed multitasking as of the #241 review remediation. This
    /// was the one neighbors trigger #318's call-site census missed: its sheet presentation is
    /// hoisted to CompilationView, so a grep for sheet sites never surfaced this file.
    /// Calling `openWindow` from row content is safe — unlike presentation modifiers,
    /// it is an action, so the Group/Section-in-List anchoring rule does not apply.
    @Environment(\.openWindow) private var openWindow
    #if os(macOS)
    /// The identity of the document host this view is mounted in, when it is one — this
    /// list renders both inside document hosts and inside the corpus-browser window, so
    /// neighbor spawns bind to `documentHostID ?? provenance(of: .corpusBrowser)`.
    @Environment(\.documentHostID) private var documentHostID
    #endif
    #if os(iOS)
    /// Gates the neighbors window on iOS: the sheet wherever ``AuxWindowGate`` answers false.
    @AuxWindowGate private var opensAuxWindows
    /// #338 aux-window origin: this main window's scene, recorded as the Archival Neighbors window's
    /// origin so a row-tap document routes back here.
    @Environment(\.sceneID) private var sceneID
    #endif

    @State private var sources: [VolumeSourceEntry] = []
    @State private var isLoading = true
    /// Whether the list couldn't be read from the index (L210). The one read before it stays as it was, for its branches.
    @State private var isUnread = false
    /// How many indexing passes over the volume had ended when the list was last read, or `nil` before the first read.
    ///
    /// Guards `loadSources(after:)` against duplicate runs. The body is a `Group` emitting list
    /// sections, and SwiftUI applies `Group` modifiers to each child — so `.task` fires
    /// again for every section that appears when the loading branch swaps to the loaded
    /// one. Without the guard each re-run read the same rows, and rebuilt `collectionTree`.
    @State private var loadedPasses: Int?
    /// When set by a row's button, the PARENT presents the Archival Neighbors sheet.
    /// **iOS only** — on macOS the row opens the S6 Archival Neighbors window directly
    /// and this binding is never written.
    ///
    /// Presentation state is deliberately hoisted to the embedding view: this view emits
    /// list sections, and modifiers attached to `Group`/`Section` inside `List` content
    /// are applied per child/row — several presenters sharing one item binding ping-pong
    /// present/dismiss after close (the twice-reported Archival Neighbors open/close
    /// loop). The `.sheet(item:)` must anchor exactly once, on the parent's `List`.
    @Binding var sourceNeighborsTarget: VolumeSourceNeighborsTarget?
    /// When set by a row's button, the PARENT presents the cross-volume provenance sheet
    /// (see `sourceNeighborsTarget` for why presentation is hoisted). **iOS only** —
    /// on macOS the row opens the B2 Cross-Volume Provenance window directly and this
    /// binding is never written.
    @Binding var crossVolumeTarget: CrossVolumeTarget?
    /// When set by a row's button, the PARENT presents the Collection detail sheet for
    /// a bundled authority record (see `sourceNeighborsTarget` for why presentation is
    /// hoisted).
    @Binding var collectionDetailTarget: AuthorityCollectionRecord?

    /// The narrative "Note on Sources" paragraphs, shown as flowing prose.
    /// Narrative rows, each paired with its **position in `sources`** — a globally unique
    /// identity, which index-within-the-filtered-array is not.
    ///
    /// #668: both this section and the bibliography section used to key their `ForEach` on the
    /// filtered array's own offset, so prose claimed ids 0…7 and published works claimed 0…39
    /// inside one `List`. Where SwiftUI collapsed those identities a published row rendered the
    /// prose row that shared its id: frus1950v07 showed its eight narrative paragraphs a second
    /// time under "Published Sources", with the real book list resuming at the first id no
    /// prose row had claimed. Positions in `sources` never collide across the three sections.
    private var proseEntries: [(offset: Int, entry: VolumeSourceEntry)] {
        sources.enumerated().compactMap { $0.element.kind == .prose ? ($0.offset, $0.element) : nil }
    }

    /// Published-works bibliography rows (the part under a `Published Sources`
    /// heading, a published-sources section, or `listofworks`), shown as plain rows —
    /// deliberately without neighbor or catalog affordances (they cite books, not
    /// archival collections; audit §2.3 counted 2,634 masquerading as resolvable).
    private var bibliographyEntries: [(offset: Int, entry: VolumeSourceEntry)] {
        sources.enumerated().compactMap { $0.element.kind == .bibliography ? ($0.offset, $0.element) : nil }
    }

    /// The archival-collection outline, built in `loadSources(after:)`. It must be stored
    /// (not recomputed per render): `SourceTreeNode` ids are `UUID`s, so rebuilding the tree
    /// on each body evaluation would hand `OutlineGroup` fresh identities and collapse the
    /// user's expanded disclosure state on any re-render (e.g. opening the neighbors sheet).
    /// A second read keeps the ids of the rows it finds again (`keepingIDs(of:in:)`).
    @State private var collectionTree: [SourceTreeNode] = []
    /// Ids of the outline branches currently open. Seeded with **every** branch when the tree
    /// is built (see `loadSources`), so the outline opens the way the published Sources page
    /// reads rather than as a list of repository names. Keyed by `SourceTreeNode.id`, whose
    /// lifetime is the tree's — the same guard that keeps `OutlineGroup` identities stable.
    @State private var expandedNodes: Set<UUID> = []

    /// Neighbor counts for every keyed entry, resolved by ONE batched query after
    /// `loadSources` (`IndexingPipeline.archivalNeighborCounts(forKeys:)` — grouped
    /// per key family, never per row). `nil` until loaded (rows show the plain
    /// button); once loaded, every keyed row renders its three-state affordance
    /// (0 → subdued + honest hint, N → count badge). Counts use direct keys only —
    /// no alias fallback — so an opened sheet may exceed its badge.
    @State private var neighborCounts: [IndexingPipeline.ArchivalNeighborCountKey: Int]? = nil

    /// Collapses the replicated `onChange` firings from the Group-modifier gotcha (this
    /// body emits multiple sections, so modifiers on the `Group` apply per child) into
    /// one count refresh per indexing-run completion. Set synchronously on the main
    /// actor before the refresh `Task` starts, so sibling firings bail out.
    @State private var isRefreshingCounts = false

    var body: some View {
        Group {
            if isLoading {
                Section {
                    HStack {
                        ProgressView()
                        Text(String(localized: "browser.sources.loading",
                                    defaultValue: "Loading sources…"))
                            .foregroundStyle(.secondary)
                            .font(.callout)
                    }
                    .padding(.vertical, 4)
                }
            } else if isUnread {
                Section {
                    UnreadListRow(sentence: FailureWords.volumeSourcesNotRead) {
                        isLoading = true
                        loadedPasses = nil
                        Task { await loadSources(after: finishedPasses) }
                    }
                }
            } else if sources.isEmpty {
                Section {
                    // Its host draws this view for an indexed volume alone (`SectionNeedsIndex`), and every Sources section of
                    // the series has a list.
                    Text(String(localized: "browser.sources.empty.title",
                                defaultValue: "No Sources Listed"))
                        .font(.headline)
                        .padding(.vertical, 6)
                }
            } else {
                // The section's narrative introduction, then the nested outline of the
                // archival collections it drew on (mirroring history.state.gov/…/sources).
                if !proseEntries.isEmpty {
                    Section(header: Text(String(localized: "browser.sources.about.header",
                                                defaultValue: "About These Sources"))) {
                        ForEach(proseEntries, id: \.offset) { _, entry in
                            Text(entry.rawText)
                                .font(.callout)
                                .textSelection(.enabled)
                                .padding(.vertical, 2)
                        }
                    }
                }
                if !collectionTree.isEmpty {
                    // NO presentation modifiers here: a `.sheet` attached to this Section
                    // (or the enclosing Group) is applied per row inside the parent List,
                    // creating multiple presenters over one binding — the open/close loop.
                    // The sheets anchor once, on the parent's List (see the bindings above).
                    Section {
                        // Every branch is open on load. A bare `OutlineGroup` starts each
                        // disclosure COLLAPSED with no way to open them all, which put the lot
                        // files — the most actionable rows here, and what
                        // history.state.gov/…/sources shows in full — three taps down under
                        // "National Archives and Records Administration ▸ Record Group 59 ▸ Lot
                        // Files". Corpus-wide only 4,268 of 34,152 outline rows were reachable
                        // without a tap, while 17,204 sit at depth ≥ 2 where every lot lives.
                        SourceOutline(nodes: collectionTree, expanded: $expandedNodes) { entry in
                            sourceNodeRow(entry)
                        }
                    } header: {
                        HStack {
                            Text(String(localized: "browser.sources.collections.header",
                                        defaultValue: "Archival Collections"))
                            Spacer()
                            // #727: only where there is something to expand. A flat outline —
                            // every row at depth 0, no node with children — gave
                            // `expandableIDs` an empty set, so the control rendered, did
                            // nothing when pressed, and never changed its own label. Measured
                            // over the reindexed store, **8 of the 255 volumes with an outline
                            // are entirely flat**, carrying 520 rows between them, and every
                            // one of them showed that dead button (frus1969-76ve13 327 rows,
                            // frus1981-88v10 69, frus1951v05 25).
                            if hasExpandableNodes {
                                Button(allExpanded
                                       ? String(localized: "browser.sources.collapseAll",
                                                defaultValue: "Collapse All")
                                       : String(localized: "browser.sources.expandAll",
                                                defaultValue: "Expand All")) {
                                    expandedNodes = allExpanded ? [] : Self.expandableIDs(collectionTree)
                                }
                                .font(.caption)
                                .buttonStyle(.borderless)
                                .textCase(nil)
                            }
                        }
                    }
                }
                if !bibliographyEntries.isEmpty {
                    // Plain rows only: published works carry no archival match keys, so
                    // no neighbor or catalog affordance can ever attach to them.
                    Section(header: Text(String(localized: "browser.sources.bibliography.header",
                                                defaultValue: "Published Sources"))) {
                        ForEach(bibliographyEntries, id: \.offset) { _, entry in
                            Text(entry.rawText)
                                .font(.callout)
                                .textSelection(.enabled)
                                .padding(.vertical, 2)
                        }
                    }
                }
            }
        }
        // As the list opens, and again each time an indexing pass over its volume ends (#2368).
        .task(id: finishedPasses) { await loadSources(after: finishedPasses) }
        // Refresh the count badges when a bulk indexing run finishes (Settings-triggered
        // or otherwise): newly indexed volumes can add neighbors, and a stale subdued 0
        // says that no document in the indexed volumes cites the source — now
        // false. Mirrors CompilationView's `currentIndexingProgress` observer for its
        // document list. The `isRefreshingCounts` flag absorbs the Group-modifier
        // replication (this body emits sections, so `.onChange` fires once per child).
        .onChange(of: appState.currentIndexingProgress) { _, progress in
            guard progress == nil, loadedPasses != nil, !isRefreshingCounts else { return }
            isRefreshingCounts = true
            Task {
                await loadNeighborCounts()
                isRefreshingCounts = false
            }
        }
    }

    /// The #315 archival identifiers for a resolved lot — the enclosing file series (for a
    /// file-unit record) and the HMS/MLR entry number(s) — shown compactly beneath the row so
    /// this surface matches Source Explorer's `bundledLotSection` (#322). Renders nothing for
    /// record-group / API resolutions, un-enriched bundles, or records carrying no entry number.
    /// The series/file-unit distinction goes through `displaySeriesTitle`, so the two surfaces
    /// cannot diverge in labelling.
    @ViewBuilder
    private func resolutionEnrichment(_ resolution: ArchivalResolution?,
                                      lotFile: String?) -> some View {
        // #1205: where NARA divided the lot, `ArchivalResolver` returns nothing rather than one
        // of the claiming series — so this row would otherwise lose its catalogue link and its
        // entry number with no stated reason. Say the reason. The claimants themselves are one
        // hop away, in `CollectionDetailView`'s divided-at-NARA section, which the row's
        // Collection button already opens; naming them again here would duplicate that list on
        // every row of every volume citing the lot.
        //
        // This matters most on THIS surface: the caption it replaces is `HMS/MLR Entry`, the
        // identifier NARA staff ask a researcher to quote when requesting records. Measured on
        // the shipped artifacts, 104 of the 123 divided lots appear as front-matter Sources
        // rows — `62 D 430` in 59 volumes, where NARA's four claiming series carry four
        // different entry numbers.
        if resolution == nil, let claimants = ArchivalResolver.dividedLotClaimants(lotFile: lotFile) {
            Text(String(format: String(localized: "browser.sources.lotFile.divided %@",
                                       defaultValue: "NARA divided this lot file across %@ series. Choose Collection below to see them."),
                        claimants.count.formatted()))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        // #351: `resolution(recordGroup:lotFile:)` never returns a fileUnit-level lot (a
        // wrong-collection mis-resolution), so any resolution reaching here is trustworthy and
        // its enclosing-series enrichment is safe to show.
        if let resolution {
            if !resolution.isSeriesLevel, let seriesTitle = resolution.displaySeriesTitle {
                Text(String(format: String(localized: "browser.sources.lotFile.series %@",
                                           defaultValue: "File Series: %@"), seriesTitle))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if let entries = resolution.hmsMlrEntryNumbers, !entries.isEmpty {
                Text(String(format: String(localized: "browser.sources.lotFile.hmsMlr %@",
                                           defaultValue: "HMS/MLR Entry: %@"),
                            entries.joined(separator: ", ")))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if let seriesEntries = resolution.seriesHmsMlrEntryNumbers, !seriesEntries.isEmpty {
                Text(String(format: String(localized: "browser.sources.lotFile.hmsMlr.series %@",
                                           defaultValue: "HMS/MLR Entry (series): %@"),
                            seriesEntries.joined(separator: ", ")))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    /// One archival-collection outline row: its own text (bold for a major named collection —
    /// a `<hi rend="strong">` heading), a link to the resolved NARA Catalog record where the
    /// collection resolved, an Archival Neighbors affordance where the node carries a
    /// resolvable match key (lot file, or record group + series), and — for a major
    /// collection cited by more than one volume — a cross-volume provenance affordance.
    private func sourceNodeRow(_ entry: VolumeSourceEntry) -> some View {
        // O(1) lookups into the bundled indexes (decoded once, warmed off-main).
        // #372/N-5: central-files first, volume-sources second. The precedence was a fallback
        // rather than a swap because 7 lots resolved ONLY in volume-sources; item 1 folded those
        // into central-files and item 1b supplemented 87 more from the offline harvest, so the
        // volume-sources lot map is now empty and this arm answers everything.
        // `ArchivalResolver` owns the rule for both surfaces.
        let resolution = ArchivalResolver.frontMatterResolution(
            recordGroup: entry.recordGroup, lotFile: entry.lotFile, entryText: entry.rawText,
            repository: entry.repository)
        // Phase 4: the collection-authority record this row resolves to, via the
        // shared front-matter identity derivation (lot key, else repository-scoped
        // leading segment, else unambiguous alias).
        let authority = CollectionAuthorityStore.shared?.record(
            forFrontMatterText: entry.rawText, repository: entry.repository,
            lotFileNorm: entry.lotFileNorm, decimalClass: entry.decimalClass)
        // Legacy cross-volume fallback for headings the authority does not track.
        let crossVolume: MajorCollectionRecord? = (entry.isHeading && authority == nil)
            ? VolumeSourcesIndexStore.shared?.authority(
                recordGroup: entry.recordGroup, lotFile: entry.lotFile, text: entry.rawText)
            : nil
        return VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .top, spacing: 8) {
                Text(entry.rawText)
                    .font(entry.isHeading ? .callout.weight(.semibold) : .callout)
                    .textSelection(.enabled)
                Spacer(minLength: 8)
                // #351: `resolution(recordGroup:lotFile:)` already withholds fileUnit-level
                // mis-resolutions at the source, so a surfaced resolution is trustworthy here.
                if let url = resolution?.url {
                    Link(destination: url) {
                        Image(systemName: "building.columns")
                    }
                    .buttonStyle(.borderless)
                    .help(String(localized: "browser.sources.catalog.help",
                                 defaultValue: "View this collection in the NARA Catalog"))
                    .accessibilityLabel(String(localized: "browser.sources.catalog",
                                               defaultValue: "View in NARA Catalog"))
                }
                if let target = Self.makeNeighborsTarget(for: entry, volumeId: volumeId) {
                    // Three-state affordance (Phase 5): nil count = batch still
                    // loading (plain button), 0 = subdued + honest hint (still
                    // tappable — the alias fallback may rescue the opened sheet),
                    // N = count badge.
                    let count = neighborCount(for: target)
                    Button {
                        // The authority record's lot key and alias forms ride along for
                        // the matcher's display-time fallback when the direct key misses.
                        var presented = target
                        if let authority {
                            presented.aliasFallback = .init(record: authority)
                        }
                        // S6/#241: neighbors open in their own window wherever windows
                        // exist (macOS; iPad with windowed multitasking) — browsable
                        // beside the reading window. Hoisted sheet only where they don't.
                        #if os(iOS)
                        guard opensAuxWindows else {
                            sourceNeighborsTarget = presented
                            return
                        }
                        appState.openAuxWindow(ArchivalNeighborsRequest(volumeSource: presented), from: sceneID, using: openWindow)
                        #else
                        // Provenance: this list mounts inside document hosts AND inside
                        // the corpus-browser window — bind to whichever spawned it.
                        let request = ArchivalNeighborsRequest(volumeSource: presented)
                        appState.bindTool(.archivalNeighbors(request),
                                          to: documentHostID ?? appState.provenance(of: .corpusBrowser))
                        openWindow(value: request)
                        #endif
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: "archivebox")
                            if let count {
                                Text(count, format: .number)
                                    .font(.caption.monospacedDigit())
                            }
                        }
                    }
                    .buttonStyle(.borderless)
                    .foregroundStyle(count == 0 ? AnyShapeStyle(CaptionStyle.tertiary) : AnyShapeStyle(.tint))
                    .help(count == 0
                          ? String(localized: "browser.sources.archivalNeighbors.zero.help",
                                   defaultValue: "No document in your indexed volumes cites this source as it’s listed here. The list also tries any other names the app knows for it.")
                          : String(localized: "browser.sources.archivalNeighbors.help",
                                   defaultValue: "Show indexed documents drawn from this archival source"))
                    .accessibilityLabel(Self.neighborsAccessibilityLabel(count: count))
                }
            }
            // #668 follow-up: the editors' own description of this collection, where the
            // volume's encoding writes it as a separate paragraph. Rendering it here is the
            // whole point of carrying it — after #725 these read as a wall of prose under
            // "About These Sources", divorced from the collection each one describes.
            if let note = entry.note, !note.isEmpty {
                Text(note)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
            // #322: the #315 archival identifiers (file series + HMS/MLR entry number) for a
            // resolved lot, so this surface shows the same detail as Source Explorer.
            resolutionEnrichment(resolution, lotFile: entry.lotFile)
            if let authority {
                // The upgraded cross-volume affordance: the full Collection detail
                // (aliases, catalog link, S5 local counts, citing volumes, sub-series).
                Button {
                    collectionDetailTarget = authority
                } label: {
                    Label {
                        Text(CountCopy.phrase(authority.volumeIds.count,
                                              one: String(localized: "browser.sources.collection.one",
                                                          defaultValue: "Collection · cited in %@ volume"),
                                              many: String(localized: "browser.sources.collection.many",
                                                           defaultValue: "Collection · cited in %@ volumes")))
                    } icon: {
                        Image(systemName: "books.vertical")
                    }
                    .font(.caption)
                }
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
                .accessibilityHint(String(localized: "browser.sources.collection.hint",
                                          defaultValue: "Opens this collection’s page"))
            } else if let crossVolume, crossVolume.volumeIds.count > 1 {
                Button {
                    // B2: window on macOS (browsable beside the volumes it names);
                    // hoisted parent sheet on iOS. `openWindow` is an action, so it
                    // is safe inside this section-emitting view (unlike a sheet).
                    //
                    // Deliberately NOT gated on opensAuxWindows (unlike the
                    // neighbors trigger above): the CrossVolumeProvenanceRequest scene
                    // is still macOS-only (#241's stretch goal, not ported), so an iOS
                    // openWindow(value:) would be a silent no-op and the button would do
                    // nothing. Convert this branch ONLY together with porting that scene.
                    #if os(macOS)
                    openWindow(value: CrossVolumeProvenanceRequest(
                        title: entry.rawText, volumeIds: crossVolume.volumeIds))
                    #else
                    crossVolumeTarget = CrossVolumeTarget(
                        title: entry.rawText, volumeIds: crossVolume.volumeIds)
                    #endif
                } label: {
                    Label {
                        Text(CountCopy.phrase(crossVolume.volumeIds.count,
                                              one: String(localized: "browser.sources.crossVolume.one",
                                                          defaultValue: "Listed in %@ volume"),
                                              many: String(localized: "browser.sources.crossVolume.many",
                                                           defaultValue: "Listed in %@ volumes")))
                    } icon: {
                        Image(systemName: "books.vertical")
                    }
                    .font(.caption)
                }
                .buttonStyle(.borderless)
                .foregroundStyle(.secondary)
                .accessibilityHint(String(localized: "browser.sources.crossVolume.hint",
                                          defaultValue: "Shows the volumes whose Sources have this heading"))
            }
        }
        .padding(.vertical, 2)
    }

    // MARK: - Neighbor Counts (Phase 5)

    /// The batched neighbor count for a row's target: `nil` while the batch is
    /// loading (or when the batch failed — the row keeps the plain button rather
    /// than lying with a 0), otherwise the count under the row's derived key.
    private func neighborCount(for target: VolumeSourceNeighborsTarget) -> Int? {
        guard let counts = neighborCounts,
              let key = IndexingPipeline.neighborCountKey(
                  forLotFile: target.lotFile, recordGroup: target.recordGroup,
                  series: target.series, repository: target.repository,
                  decimalClass: target.decimalClass,
                  jobNumber: target.jobNumber) else { return nil }
        return counts[key] ?? 0
    }

    /// VoiceOver label for the three-state neighbors affordance. A count is `CountCopy`'s, so one reads "1 indexed
    /// document" and a count past 999 is grouped (row L110, from L103's §5: the `%lld` form said "1 indexed documents"
    /// where one indexed document cites the collection, and grouped nothing). None is a count like any other since row L175: it
    /// said that indexing more volumes might find some, which is untrue once they all are.
    ///
    /// - Parameter count: The row's neighbor count, or `nil` while the batch is loading or when it failed.
    /// - Returns: The label.
    nonisolated static func neighborsAccessibilityLabel(count: Int?) -> String {
        switch count {
        case .some(let n):
            return CountCopy.phrase(n,
                                    one: String(localized: "browser.sources.archivalNeighbors.count.accessibility.one",
                                                defaultValue: "Archival Neighbors, %@ indexed document"),
                                    many: String(localized: "browser.sources.archivalNeighbors.count.accessibility.many",
                                                 defaultValue: "Archival Neighbors, %@ indexed documents"))
        case nil:
            return String(localized: "browser.sources.archivalNeighbors",
                          defaultValue: "Archival Neighbors")
        }
    }

    // MARK: - Outline Reconstruction

    /// Rebuilds the collection outline from the flat, pre-ordered `.item` rows using each
    /// row's `depth` (0 = a top-level collection). Parents precede their children in the
    /// input, so a single left-to-right pass with a recursive descent suffices.
    /// Whether every expandable branch is currently open — drives the header button's label
    /// and which way it toggles.
    private var allExpanded: Bool {
        let ids = Self.expandableIDs(collectionTree)
        return !ids.isEmpty && ids.isSubset(of: expandedNodes)
    }

    /// Whether the outline has any node that can be opened at all (#727).
    ///
    /// `allExpanded` cannot answer this: it is `false` both when there is more to open **and**
    /// when there is nothing to open, because it guards on `!ids.isEmpty`. So a flat outline
    /// reported "not all expanded" forever, which is why the control sat there reading
    /// "Expand All" and doing nothing.
    private var hasExpandableNodes: Bool {
        !Self.expandableIDs(collectionTree).isEmpty
    }

    /// The ids of every node that has children, at any depth.
    static func expandableIDs(_ nodes: [SourceTreeNode]) -> Set<UUID> {
        var ids: Set<UUID> = []
        for node in nodes {
            guard let children = node.children, !children.isEmpty else { continue }
            ids.insert(node.id)
            ids.formUnion(expandableIDs(children))
        }
        return ids
    }

    static func buildTree(_ items: [VolumeSourceEntry]) -> [SourceTreeNode] {
        var index = 0
        return build(items, &index, depth: 0)
    }

    /// `new` with the ids that `old` has for the same rows, so that a list read again keeps the reader's place and the
    /// branches they closed (#2368).
    ///
    /// A row is the same one where it prints the same text under the same row. Where a branch prints one text twice, the
    /// two are matched in order.
    ///
    /// - Parameters:
    ///   - old: The outline on screen.
    ///   - new: The outline just read.
    /// - Returns: The new outline.
    static func keepingIDs(of old: [SourceTreeNode], in new: [SourceTreeNode]) -> [SourceTreeNode] {
        var unmatched = Dictionary(grouping: old, by: \.entry.rawText)
        return new.map { node in
            guard let match = unmatched[node.entry.rawText]?.first else { return node }
            unmatched[node.entry.rawText]?.removeFirst()
            return SourceTreeNode(id: match.id, entry: node.entry,
                                  children: node.children.map { keepingIDs(of: match.children ?? [], in: $0) })
        }
    }

    private static func build(_ items: [VolumeSourceEntry], _ index: inout Int, depth: Int) -> [SourceTreeNode] {
        var nodes: [SourceTreeNode] = []
        while index < items.count {
            let item = items[index]
            if item.depth < depth { break }   // belongs to an ancestor level
            // Process the row at this level, then collect children relative to its *own*
            // depth. A row deeper than expected (an orphan from a skipped/empty container
            // level) is clamped here rather than dropped, so no subtree is ever lost.
            index += 1
            let children = build(items, &index, depth: item.depth + 1)
            nodes.append(SourceTreeNode(entry: item, children: children.isEmpty ? nil : children))
        }
        return nodes
    }

    /// Builds an archival-neighbors target for a source entry, or `nil` when the entry
    /// has no match key on any path. Used to gate the per-row "Archival Neighbors"
    /// affordance so it only appears where a query can return results.
    ///
    /// Target kinds (mirroring `IndexingPipeline.archivalNeighbors(forLotFile:…)`):
    /// - **Lot file** (`lotFile`).
    /// - **Decimal / subject-numeric class leaf** (`decimalClass`).
    /// - **Presidential library**: `repository` names a library and a collection name
    ///   exists. Library children rarely pass the series-name gate (it requires an
    ///   RG or lot on the row), so the entry's own text — which *is* the collection
    ///   name in the library outline — stands in. The library heading row itself
    ///   (own text naming the repository) gets no target: its "collection" would be
    ///   the library's name, not a match key.
    /// - **Record group + series** (`recordGroup` + `series`).
    ///
    /// A file listed under the bureau that kept it is matched by its own words. The parser gives such an entry the bureau's name
    /// for its series, so "India political files for 1970, maintained by the Office of India, Nepal, and Sri Lanka Affairs,
    /// Bureau of Near Eastern and South Asian Affairs" (*FRUS*, 1969–1976, Volume XI) showed the 17 documents that cite the
    /// bureau's other files, as did 22 more (row L175, the owner's answer 820).
    ///
    /// Bibliography rows never produce a target (published works, not collections).
    /// Pure and `nonisolated static` so tests can exercise the gating without a
    /// rendered view or a main-actor hop.
    nonisolated static func makeNeighborsTarget(for entry: VolumeSourceEntry, volumeId: String) -> VolumeSourceNeighborsTarget? {
        guard entry.kind == .item else { return nil }
        func trimmed(_ s: String?) -> String? {
            guard let t = s?.trimmingCharacters(in: .whitespaces), !t.isEmpty else { return nil }
            return t
        }
        let lot  = trimmed(entry.lotFile)
        let cls  = trimmed(entry.decimalClass)
        let job  = trimmed(entry.jobNumber)
        let rg   = trimmed(entry.recordGroup)
        let repo = trimmed(entry.repository)
        var series = trimmed(entry.seriesName)
        var libraryRepo: String? = nil
        if let repo, IndexingPipeline.isLibraryRepository(repo) {
            if series == nil,
               !entry.rawText.localizedCaseInsensitiveContains(repo),
               entry.rawText.count >= 4 {
                series = entry.rawText
            }
            if series != nil { libraryRepo = repo }
        }
        if lot == nil, cls == nil, job == nil, let office = series, namesAnOffice(office),
           let own = trimmed(entry.rawText), !own.hasPrefix(office) {
            series = own
        }
        // #808: a CIA Job number is a key. It joins `document_sources.job_number_norm`, and
        // its affordance is the neighbour count ONLY — no catalog link exists or is implied,
        // because CIA records are not described in the NARA catalog.
        let hasKey = lot != nil || cls != nil || libraryRepo != nil || job != nil
            || (rg != nil && series != nil)
        guard hasKey else { return nil }
        return VolumeSourceNeighborsTarget(
            lotFile:      lot,
            recordGroup:  rg,
            series:       series,
            repository:   libraryRepo,
            decimalClass: cls,
            jobNumber:    job,
            volumeId:     volumeId
        )
    }

    /// Whether a series is only the name of the office that kept it, which is no file's: "Bureau of Intelligence and Research", or
    /// "Department of State".
    nonisolated private static func namesAnOffice(_ series: String) -> Bool {
        series.hasPrefix("Bureau of ") || series == "Department of State" || series == "Department of State."
    }

    // MARK: - Data Loading

    /// How many indexing passes over the volume have ended since launch.
    private var finishedPasses: Int { appState.finishedIndexingPasses[volumeId, default: 0] }

    /// Reads the volume's sources. A list on screen stays until the new one takes its place, so the reader's place in it
    /// stays too, and each branch they closed (`keepingIDs(of:in:)`).
    ///
    /// - Parameter passes: How many passes had ended when this was asked for.
    private func loadSources(after passes: Int) async {
        guard loadedPasses != passes else { return }
        loadedPasses = passes
        // Warm the bundled indexes (~1.5 MB, ~2 MB and ~3.4 MB decodes) off the main thread
        // so the per-row catalog / collection-authority lookups in `sourceNodeRow` never
        // block rendering.
        //
        // Central-files joined this list with the #372/N-5 repoint: `ArchivalResolver`'s
        // convenience overload evaluates `CentralFilesIndexStore.shared` as a call *argument*,
        // so the very first row forces its 3.4 MB decode whether or not that row names a lot.
        // Unwarmed, that is a ~19 ms synchronous decode inside a SwiftUI body on the main
        // actor — precisely the stall this block exists to prevent.
        await Task.detached(priority: .utility) {
            _ = VolumeSourcesIndexStore.shared
            _ = CollectionAuthorityStore.shared
            _ = CentralFilesIndexStore.shared
        }.value
        guard let pipeline = appState.indexingPipeline else {
            isLoading = false
            return
        }
        let entries: [VolumeSourceEntry]
        do {
            entries = try await pipeline.volumeSources(forVolumeId: volumeId)
        } catch {
            FailureWords.note(error, "Reading a volume’s sources")
            guard loadedPasses == passes else { return }
            isUnread = true
            isLoading = false
            return
        }
        // A pass that has ended meanwhile reads its own.
        guard loadedPasses == passes else { return }
        isUnread = false
        let closed = Self.expandableIDs(collectionTree).subtracting(expandedNodes)
        sources = entries
        collectionTree = Self.keepingIDs(of: collectionTree, in: Self.buildTree(entries.filter { $0.kind == .item }))
        expandedNodes = Self.expandableIDs(collectionTree).subtracting(closed)
        isLoading = false
        #if DEBUG
        print("[VolumeSourcesView] Loaded \(entries.count) sources for \(volumeId)")
        #endif
        // Phase 5: ONE batched round-trip per key family resolves neighbor counts
        // for every keyed entry (never per-row). Runs after the rows render, so the
        // list never waits on the counts; rows upgrade in place when they arrive.
        await loadNeighborCounts()
    }

    /// Resolves (or re-resolves) the batched neighbor counts for the loaded entries —
    /// ONE `IndexingPipeline.archivalNeighborCounts(forKeys:)` round-trip per call,
    /// never per row. Called from `loadSources(after:)` and again whenever a bulk
    /// indexing run finishes (`currentIndexingProgress` → `nil`): newly indexed
    /// volumes can turn a subdued 0 badge into a real count, and a stale 0 would
    /// falsely say that no document in the indexed volumes cites the source.
    private func loadNeighborCounts() async {
        guard let pipeline = appState.indexingPipeline else { return }
        let keys = sources.compactMap { entry -> IndexingPipeline.ArchivalNeighborCountKey? in
            guard let target = Self.makeNeighborsTarget(for: entry, volumeId: volumeId) else { return nil }
            return IndexingPipeline.neighborCountKey(
                forLotFile: target.lotFile, recordGroup: target.recordGroup,
                series: target.series, repository: target.repository,
                decimalClass: target.decimalClass,
                jobNumber: target.jobNumber)
        }
        do {
            neighborCounts = keys.isEmpty ? [:] : try await pipeline.archivalNeighborCounts(forKeys: keys)
        } catch {
            // Each row keeps its button, without a number on it.
            FailureWords.note(error, "Counting the documents that share a volume’s sources")
            neighborCounts = nil
        }
        #if DEBUG
        print("[VolumeSourcesView] Neighbor counts loaded for \(keys.count) keyed entries")
        #endif
    }
}

// MARK: - VolumeSourceNeighborsTarget

/// Identifiable `.sheet(item:)` target carrying a volume source entry's archival match
/// keys for the Archival Neighbors sheet: lot file, record group + series,
/// presidential-library repository + collection (in `series`), or decimal /
/// subject-numeric class. Fields mirror the parameters of
/// `IndexingPipeline.archivalNeighbors(forLotFile:recordGroup:series:repository:decimalClass:limit:)`.
struct VolumeSourceNeighborsTarget: Identifiable {
    let lotFile: String?
    let recordGroup: String?
    let series: String?
    /// Set only when the entry routes through the presidential-library match path.
    let repository: String?
    /// The decimal / subject-numeric class-leaf key, when the entry is a class leaf.
    let decimalClass: String?
    /// The CIA Job number, when the entry is job-keyed (#808). Joins
    /// `document_sources.job_number_norm`; carries no catalog affordance by design.
    var jobNumber: String? = nil
    /// The volume this front-matter source entry belongs to — seeds the "This volume"
    /// default scope of the Archival Neighbors picker (#217).
    let volumeId: String
    /// The bundled authority record's keys and alias forms (Phase 4), consulted by the
    /// matcher only when every direct key path returns zero — see
    /// `IndexingPipeline.archivalNeighbors(forLotFile:…)` for the documented order.
    var aliasFallback: IndexingPipeline.CollectionAliasFallback? = nil
    let id = UUID()
}

// MARK: - SourceTreeNode

/// A node in the reconstructed archival-collection outline, for `OutlineGroup`. `children`
/// is `nil` for a leaf so the disclosure triangle only appears where there is something to
/// expand.
struct SourceTreeNode: Identifiable {
    /// The row's identity: its own, or the one it had in the outline it takes the place of (`VolumeSourcesView.keepingIDs`).
    var id = UUID()
    let entry: VolumeSourceEntry
    var children: [SourceTreeNode]?
}

// MARK: - SourceOutline

/// The archival-collection outline, with expansion under the caller's control.
///
/// SwiftUI's `OutlineGroup` starts every disclosure collapsed and offers no way to open them
/// all, so this recurses through `DisclosureGroup` bound to a shared id set instead. The row
/// content is injected, so the (substantial) `sourceNodeRow` stays where it is.
private struct SourceOutline<Row: View>: View {
    let nodes: [SourceTreeNode]
    @Binding var expanded: Set<UUID>
    @ViewBuilder let row: (VolumeSourceEntry) -> Row

    var body: some View {
        ForEach(nodes) { node in
            if let children = node.children, !children.isEmpty {
                DisclosureGroup(isExpanded: binding(for: node.id)) {
                    SourceOutline(nodes: children, expanded: $expanded, row: row)
                } label: {
                    row(node.entry)
                }
            } else {
                row(node.entry)
            }
        }
    }

    private func binding(for id: UUID) -> Binding<Bool> {
        Binding(get: { expanded.contains(id) },
                set: { isOpen in
                    if isOpen { expanded.insert(id) } else { expanded.remove(id) }
                })
    }
}

// MARK: - CrossVolumeTarget

/// Identifiable `.sheet(item:)` target carrying a major collection's cross-volume authority:
/// the collection's display text and the volumes whose Sources sections cite it.
struct CrossVolumeTarget: Identifiable {
    let title: String
    let volumeIds: [String]
    let id = UUID()
}

// MARK: - CrossVolumeProvenanceRequest

/// A **value-typed, restorable description** of one cross-volume provenance listing —
/// the hand-off payload for the macOS Cross-Volume Provenance window scene
/// (`WindowGroup(for: CrossVolumeProvenanceRequest.self)`, UI audit B2).
///
/// The payload is fully self-contained: the citing-volume ids come from the bundled
/// `volume-sources-index.json` authority at the moment the row is tapped, and volume
/// titles resolve at render time against the always-available bundled manifest — so a
/// window restored at relaunch renders complete rows immediately, with **no**
/// `indexingPipeline` dependency and therefore no boot race and no possible false
/// empty state (the S6 "Preparing your index…" guard is not needed here by
/// construction; `volumeIds` is non-empty at every call site).
///
/// The request is deliberately the **legacy** (title + volume ids) shape, not a
/// Phase-4 authority-record key: rows that resolve to a bundled
/// `AuthorityCollectionRecord` never present this surface at all — they upgrade to
/// the full Collection detail (`CollectionDetailSheet` / the Source Explorer
/// window), which already lists citing volumes. This window exists precisely for
/// the headings the authority does not track.
///
/// Identity is the full payload: `openWindow(value:)` focuses an existing window
/// whose request compares equal and opens a new one otherwise — one window per
/// distinct collection heading, browsable side by side.
///
/// Version history:
///   1.0 — Session 2026-07-04 (macOS UI audit B2): initial implementation
struct CrossVolumeProvenanceRequest: Codable, Hashable, Sendable {
    /// The collection's front-matter display text, shown as context.
    let title: String
    /// The citing volumes, sorted (as stored in the bundled authority).
    let volumeIds: [String]
}

// MARK: - CrossVolumeProvenanceContent

/// The shared **core** of both cross-volume provenance presentations: the citing-volume
/// list with navigable rows. Chrome stays with the callers — `VolumeSourcesCrossVolumeSheet`
/// wraps it in a `NavigationStack` with a Done button (iOS sheets), and the macOS
/// `CrossVolumeProvenanceWindowView` shows it bare under a window title/subtitle.
///
/// Row taps post the volume to `AppState.pendingBrowseVolume` (consumed by the
/// Corpus Browser window on macOS and the Browse tab on iOS — UI audit gap 12: the
/// rows used to be dead ends) and then invoke `onNavigate`: the sheet passes
/// `dismiss`, the window passes nothing so the list stays open beside the browser.
///
/// Version history:
///   1.0 — Session 2026-07-04 (macOS UI audit B2/gap 12): extracted from
///          `VolumeSourcesCrossVolumeSheet`; rows became navigable
struct CrossVolumeProvenanceContent: View {

    /// The collection's display text, shown as the list footer.
    let collectionTitle: String
    /// The citing volumes, sorted (as stored in the authority).
    let volumeIds: [String]
    /// Invoked after a row tap posts its navigation hand-off. The iOS sheet dismisses
    /// here; the macOS window intentionally stays open (browsable alongside the browser).
    var onNavigate: (() -> Void)? = nil

    @Environment(AppState.self) private var appState
    /// #338 step 4: the scene this sheet renders in (iOS), so a volume-row tap's hand-off addresses
    /// the presenting window. Injected at the sheet site; nil on macOS (targets the singleton window).
    @Environment(\.sceneID) private var sceneID
    #if os(macOS)
    /// Opens the Corpus Browser window for a tapped volume row.
    @Environment(\.openWindow) private var openWindow
    #endif

    var body: some View {
        List {
            WrappingFooterSection {
                ForEach(volumeIds, id: \.self) { volumeId in
                    Button {
                        open(volumeId)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(appState.manifestStore.entry(forVolumeId: volumeId)?.displayTitle ?? volumeId)
                                .font(.callout)
                            Text(volumeId)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(String(localized: "browser.sources.crossVolume.row.hint",
                                              defaultValue: "Opens this volume in the browser"))
                }
            } header: {
                Text(CountCopy.volumes(volumeIds.count))
            } footer: {
                Text(collectionTitle)
                    .font(.caption)
                    // No gray of its own: the list grays a footer, and iOS would halve it (`HeadingGraySourceTests`).
            }
        }.measuresLastRows()
    }

    /// Navigates to the tapped volume (Browse tab on iOS; the Corpus Browser window on
    /// macOS, via the `pendingBrowseVolume` hand-off both consume).
    private func open(_ volumeId: String) {
        appState.openBrowseVolume(volumeId, from: sceneID)
        #if os(macOS)
        openWindow.fronting(id: "frus.corpusBrowser")
        #else
        appState.openTab(.browse, from: sceneID)
        #endif
        onNavigate?()
    }
}

// MARK: - VolumeSourcesCrossVolumeSheet

/// Lists the volumes whose front-matter Sources sections cite a given archival collection —
/// the cross-volume provenance folded by the `VolumeSourcesIndexGenerator`. It answers
/// "which other FRUS volumes drew on this same collection?" for a researcher tracing
/// a body of records across the series; each row opens its volume in the browser.
///
/// Version history:
///   1.0 — Session 2026-07-03 (Source Explorer Phase 3/4 work): read-only volume list
///   1.1 — Session 2026-07-04 (macOS UI audit B2/gap 12): list core extracted into the
///          shared `CrossVolumeProvenanceContent` and rows became navigable
///          (dismiss-and-navigate, like the Archival Neighbors sheet). On macOS every
///          surface now opens the `CrossVolumeProvenanceRequest` window instead of
///          this sheet, so the sheet is presented by the iOS surfaces only.
struct VolumeSourcesCrossVolumeSheet: View {

    /// The collection's display text, shown as context.
    let collectionTitle: String
    /// The citing volumes, sorted (as stored in the authority).
    let volumeIds: [String]

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            CrossVolumeProvenanceContent(
                collectionTitle: collectionTitle,
                volumeIds: volumeIds,
                onNavigate: { dismiss() }
            )
            .navigationTitle(String(localized: "browser.sources.crossVolume.sheet.title",
                                    defaultValue: "Volumes with This Heading"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "common.done", defaultValue: "Done")) { dismiss() }
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 380, minHeight: 420)
        #endif
    }
}

#if os(macOS)

// MARK: - CrossVolumeProvenanceWindowView

/// Content for the macOS **Cross-Volume Provenance window** (UI audit B2): the shared
/// `CrossVolumeProvenanceContent` under window chrome — the title names the surface,
/// the subtitle names the collection.
///
/// A window, not a sheet, because the list is read *alongside* the volumes it names:
/// a researcher tracing a body of records across the series steps through the citing
/// volumes one by one, and a sheet died on its Done button with no way to keep the
/// list in view. Here a row tap hands the volume to the Corpus Browser window
/// (`pendingBrowseVolume`) and this window **stays open** beside it.
///
/// Version history:
///   1.0 — Session 2026-07-04 (macOS UI audit B2): initial implementation
struct CrossVolumeProvenanceWindowView: View {

    /// The restorable listing description this window presents.
    let request: CrossVolumeProvenanceRequest

    var body: some View {
        CrossVolumeProvenanceContent(
            collectionTitle: request.title,
            volumeIds: request.volumeIds,
            onNavigate: nil   // the window stays open — that is the point of B2
        )
        .navigationTitle(String(localized: "browser.sources.crossVolume.sheet.title",
                                defaultValue: "Volumes with This Heading"))
        .navigationSubtitle(request.title)
        .frame(minWidth: 400, minHeight: 420)
    }
}

#endif // os(macOS)
