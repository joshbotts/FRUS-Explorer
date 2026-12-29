// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - CompilationView


/// Browser level showing the document list for a single compilation or chapter.
///
/// Documents are loaded lazily via `BrowserViewModel.loadDocuments(for:volumeId:)` on
/// appear. If the volume has not been indexed, a "Not Indexed Yet" prompt is shown with
/// an "Index Now" action that triggers `BrowserViewModel.indexVolume(_:)`.
///
/// ## Front Matter Support
/// Structural sections whose `divType` is in `VolumeSection.proseReadableKinds` (a preface,
/// the terms, and since #1535 a chapter, subchapter or compilation) and that contain bare
/// prose (no nested `<div type="document">` children) are handled specially: instead of
/// showing "No documents in this section", `CompilationView` shows a "Read [Title]" button.
/// Tapping it creates a synthetic `DocumentBrowserEntry` (using the section's
/// `sectionId` as the `documentId`) and navigates to `DocumentView`.
/// `FRUSDocumentParser.parseDocument(documentId:)` matches the structural div by
/// `xml:id` (Session 34 fallback) and renders its prose content.
///
/// ## Persons Section
/// A section with `divType == "persons"` is routed to `FrontMatterPersonsView`, which
/// loads the indexed persons list for the volume from `PersonMentionStore`.
///
/// ## Sources Section
/// A section with `divType == "sources"` is routed to `VolumeSourcesView`, which
/// loads the structured archival sources from `IndexingPipeline.volumeSources(forVolumeId:)`.
///
/// Version history:
///   1.0 — Session 11: initial implementation
///   1.1 — Session 34: front matter direct-read support for prose-only structural sections
///   1.2 — Session 38: `DocumentRowLabel` shows italic header and editorial note badge
///   1.3 — Session 56: "Index Now" demoted to `.bordered` (HIG: only one `.borderedProminent`
///          per view; "Read [Title]" is the true primary action)
///   1.4 — Session 68: rich indexing progress section (`indexingProgressSection`) using
///          `vm.indexingProgress`; `.onChange(of: vm.isIndexing)` auto-loads document
///          list when indexing finishes — no navigate-away required;
///          `DocumentRowLabel` drops the redundant leading document-number chip because
///          the number is already part of the `header` text
///   1.5 — Session 2026-06-08: `"prefatoryNote"` and `"terms"` added to `canReadSectionDirectly`;
///          `"persons"` → `FrontMatterPersonsView`; `"sources"` → `VolumeSourcesView`
///   1.6 — Session 2026-06-10: routing predicates replaced with the shared
///          `VolumeSection` kind helpers (`canReadDirectly`, `isPersonsList`,
///          `isSourcesList`), which understand the real corpus encoding
///   1.7 — Session 2026-07-03: complete long titles — the full section title heads the
///          list (nav-bar title switched to inline; it truncates long chapter titles),
///          and `DocumentRowLabel` wraps document headers instead of clipping at two lines
///   1.8 — Session 2026-07-04 (Source Explorer Phase 5 S6): Archival Neighbors is a
///          window on macOS — the document context-menu action calls
///          `openWindow(value: ArchivalNeighborsRequest…)` and both neighbors sheets
///          (doc-keyed + hoisted volume-source) are now `#if os(iOS)`; the other
///          hoisted sheets (cross-volume, collection detail, person) are unchanged
///   1.9 — Session 2026-07-04 (macOS UI audit B2): the hoisted Cross-Volume
///          Provenance sheet joined the `#if os(iOS)` block — on macOS
///          `VolumeSourcesView` opens the value-based Cross-Volume Provenance
///          window directly, so `crossVolumeTarget` is never set there
///   2.0 — Session 1 / #237: iOS two-line principal nav-bar title
///          (`TwoLineNavTitleView`) matching `VolumeView`; the in-content full title
///          gains the `.isHeader` trait for the headings rotor
///   2.1 — Wave R / R-9: `indexRequiredSection` distinguishes "not indexed" from "no
///          pipeline". With no pipeline it says so, disables "Index Now" (matching
///          `MacCorpusBrowserWindow`), and shows `BrowserIndexingError.pipelineUnavailable`
///          rather than asserting "Index Required" about a volume it cannot check. A new
///          `onChange(of: vm.indexingPipeline == nil)` loads the document list when the
///          pipeline is back-filled while this view is already on screen.
///   2.2 — #1301: the load `.task` is KEYED on `cacheKey`. On iPad's two-pane Browse the detail
///          pane renders the deepest level in place, so a `.compilation → .compilation` step
///          reuses this view and a bare `.task` never re-ran — the reported "Loading documents…"
///          for ever, with the tab round-trip as the only escape. The document list also gained a
///          real terminal state: `documentListSection` now switches on
///          `CompilationDocumentsPresentation`, resolved from the view model's per-section
///          `BrowserDocumentLoadState` rather than from the absence of a cache entry, and a
///          failure draws an error row with a **Retry** control instead of a spinner. The
///          `guard volume != nil` early return is gone (the load never read the manifest); the
///          `isIndexed` one stays and is made observable by the rule's branch order.
///   2.3 — #1301 round 2: the load task and its guard move into
///          `View.compilationDocumentLoad(vm:volumeId:section:)`, so neither the key nor the gate
///          can be written wrongly here (keyed on `section.title`, both mutations passed every
///          test). `documentListSection` switches on `CompilationRowKind`, a value, because a
///          mutation that drew a failure as the spinner left the error row unreachable with every
///          suite green. The row's second line is a readable sentence rather than
///          `error.localizedDescription`, which for the only reachable failure named a Swift type;
///          its **Retry** is a `CompilationRetryAction` carrying the key it asks for. Kick 3's
///          comment named a state no view can produce.
///   2.4 — #1301 round 4: kick 2's comment said it served a Settings-triggered batch. It serves
///          every index not started from this view — the automatic index after a download above
///          all, which makes it the only loader on the download → open → browse path — and
///          `BrowseNestedSectionTests` now walks it. Comment only; no behaviour changed.
///   2.5 — 2026-10-11 (#1536): a section that holds documents or sections and prints text of its
///          own shows that text's row first, under the title and above both lists
///          (`ownTextSection`). The row is the index's, kept by the view model with the section's
///          documents, so it appears when they do and not before the volume is indexed.
///   2.6 — 2026-10-19 (#1690): `documentRows(docs:)` says "No documents in this section." only for
///          a section that lists no subsections, as the Mac's Corpus Browser does
///   2.7 — 2026-10-20: passes `AppState.currentIndexingProgress` to the view model as it changes
///          (`BrowserViewModel.updateIndexingProgress(from:)`), which no longer reads the pipeline's
///          progress stream beside `AppState`, as the Mac's Corpus Browser never did
///   2.8 — L14 (plan of record decision 124): Index Now starts its pass through `AppState.indexWorkInFlight`,
///          so a run of the iOS background task waits for it
///   2.9 — R6a (F9): the iPhone's hoisted Archival Neighbors sheet for a source row runs
///          `sourceNeighbors(for:pipeline:scopeVolumeIds:)`, which passes the row's CIA job number
///   2.10 — L162 (#2315): a section whose volume is removed while the reader is on it offers the download, as the
///          volume's own page does (`VolumeDownloadSection`), where it kept the documents of a volume that had gone.
///          The owner's answer 732: the page shows its section as an update leaves it, where it kept the documents
///          and the sections it had been opened with
///   2.11 — L173 (the owner's answer 799): a section with no index says that the app is starting or that the index
///          would not open, where both read "Search Index Unavailable"
///   2.12 — 2026-12-23 (row L175, the owner's answer 820): Persons and Sources ask for the index as a chapter does, with what
///          each holds, and their lists appear when indexing ends. The heading is "Not Indexed Yet", as on the Mac
struct CompilationView: View {

    let vm: BrowserViewModel
    let volumeId: String
    /// The section as it was when the reader opened it, which is what the path keeps.
    let opened: VolumeSection

    /// The section as its volume has it now, which is what the page shows (L162, the owner's answer 732).
    private var section: VolumeSection { vm.section(openedAs: opened, in: volumeId) }

    @Environment(AppState.self) private var appState
    /// #338 step 4: this window's scene, so the Archival-Neighbors sheets' open-document actions
    /// target THIS window (a sheet doesn't reliably inherit `\.sceneID`).
    @Environment(\.sceneID) private var sceneID
    /// Opens the S6 Archival Neighbors window (`WindowGroup(for: ArchivalNeighborsRequest.self)`)
    /// — macOS, and iPad with Stage Manager as of #241.
    @Environment(\.openWindow) private var openWindow
    #if os(macOS)
    /// The identity of the document host this view is mounted in, when it is one — the
    /// compilation list can render inside document hosts as well as the corpus-browser
    /// window, so neighbor spawns bind to `documentHostID ?? provenance(of: .corpusBrowser)`.
    @Environment(\.documentHostID) private var documentHostID
    #endif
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
    /// Half the gate on the principal title's parent line (F-17) — see `parentVolumeLabel` for
    /// why the pad idiom is the other half and why size class alone is not enough.
    @Environment(\.horizontalSizeClass) private var sizeClass
    #endif

    /// When set, presents the Archival Neighbors sheet for a document row (iOS only —
    /// on macOS the row action opens the S6 Archival Neighbors window instead).
    @State private var archivalNeighborsTarget: ArchivalNeighborsDocKey? = nil
    /// Hoisted presentation targets for the section-emitting front-matter subviews
    /// (`VolumeSourcesView` / `FrontMatterPersonsView`) — see the List-level sheets in
    /// `body` for why these cannot live inside those views.
    @State private var sourceNeighborsTarget: VolumeSourceNeighborsTarget? = nil
    @State private var crossVolumeTarget: CrossVolumeTarget? = nil
    /// Hoisted Collection-detail target (Phase 4) — presented on this view's List.
    @State private var collectionDetailTarget: AuthorityCollectionRecord? = nil
    @State private var selectedPerson: PersonIndexEntry? = nil
    /// Set as the reader asks for the download of a volume that has gone, until it leaves the queue, as on the
    /// volume's own page (`VolumeDownloadSection`, L162, #2315).
    @State private var downloadRequested = false

    private var cacheKey: String {
        vm.compilationKey(volumeId: volumeId, sectionId: section.sectionId)
    }

    /// The section's volume, whatever Browse's lists leave out. `allSubseriesGroups`, which this read until L162,
    /// drops a subseries once nothing of it is downloaded and the reader asks for downloaded volumes only, so a
    /// volume just removed could not be named here (#2315).
    private var volume: VolumeManifestEntry? {
        vm.manifestStore.entry(forVolumeId: volumeId)
    }

    #if os(iOS)
    /// The volume's short name, shown under the compilation title where the breadcrumb is
    /// suppressed (UI review F-17), or `nil` everywhere the breadcrumb still renders.
    ///
    /// **The gate is copied from `BrowserView.breadcrumbBarIfAppropriate` deliberately** — pad
    /// idiom AND regular width, not size class alone. Its comment gives the two cases that make
    /// the difference: a Plus/Max iPhone reports regular width in landscape but keeps its bottom
    /// tab bar, and a compact-width iPad (Slide Over, narrow Split View) also shows the bottom
    /// bar. Both still draw the breadcrumb, so both would get the volume named twice.
    ///
    /// Uses `ChronologyViewModel.distilledVolumeLabel`, the app's existing short-volume form
    /// (Chronology and Cross-Reference Analytics already render it), rather than the full TEI
    /// title — which begins with the same "Foreign Relations of the United States, …"
    /// boilerplate that #237 built this two-line title to see past in the first place.
    private var parentVolumeLabel: String? {
        guard UIDevice.current.userInterfaceIdiom == .pad, sizeClass == .regular,
              let volume else { return nil }
        return ChronologyViewModel.distilledVolumeLabel(volumeId: volume.volumeId,
                                                        subseries: volume.subseries,
                                                        title: volume.displayTitle)
    }
    #endif

    var body: some View {
        List {
            // Full section title, wrapping to as many lines as it needs. The navigation
            // bar title truncates long chapter/compilation titles (older volumes carry
            // appended clauses), so the complete value must be readable in content.
            Section {
                Text(section.title)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
                    // Canonical full-title display; expose to the VoiceOver headings rotor.
                    .accessibilityAddTraits(.isHeader)
            }

            // L162 (#2315): the volume can be removed, in Settings or from another window, while the reader is
            // on one of its sections. Nothing of the section can be read then, and there is no file to index,
            // so the page offers the download, or says that a volume from the reader's own file has been removed.
            if vm.isAbsent(volumeId) {
                VolumeDownloadSection(vm: vm, volumeId: volumeId, downloadRequested: $downloadRequested)
            } else {
                sectionContents
            }
        }.measuresLastRows()
        #if os(iOS)
        .listStyle(.insetGrouped)
        #else
        .listStyle(.inset)
        #endif
        .navigationTitle(section.title)
        #if os(iOS)
        // Inline (not large) title: the full title now heads the content list, so the
        // large title would only restate a truncated copy of it.
        .navigationBarTitleDisplayMode(.inline)
        // Two-line principal title so long chapter/compilation titles show their
        // distinctive tail past the boilerplate prefix; the full title heads the list. (#237)
        .toolbar {
            ToolbarItem(placement: .principal) {
                TwoLineNavTitleView(title: section.title, parent: parentVolumeLabel)
            }
        }
        #endif
        // KEYED ON THE SECTION, and #1301 is what that costs when it is not. On iPad at 820 pt or
        // more `BrowserView.detailPane` RENDERS the deepest path element in place — no second
        // navigation container — so a `.compilation → .compilation` step takes the same
        // `levelView` switch branch at the same structural position and SwiftUI UPDATES this view
        // rather than creating one. `section` changes as a property; a BARE `.task` is scoped to
        // appear/disappear and does not re-run, so the new section's rows were never loaded and
        // the reader sat on "Loading documents…" until they left the tab and came back.
        // `DocumentView.swift:445-455` records the identical failure in the identical container,
        // fixed the identical way; this view never got it. The reuse contract now lives at
        // `BrowserView.levelView`.
        //
        // ONE EARLY RETURN REMAINS, AND IT IS OBSERVABLE. An unindexed volume must not be loaded:
        // `document_cache` would answer with an empty set that cached as `.loaded` and was never
        // reloaded after indexing. The decline is not silent, because
        // `CompilationDocumentsPresentation` resolves that same condition to `.indexRequired` —
        // the banner with the "Index Now" button — before it consults the load state at all.
        // The old `guard volume != nil` is gone: the load never read the manifest.
        //
        // THE KEY AND THE GUARD BOTH LIVE IN THE MODIFIER, and that is round 2's doing: keyed on
        // `section.title` instead of the cache key, this line passed every test the fix shipped —
        // the fixture's two nested heads differ, and so do every parent's and child's in 744 local
        // volumes, so nothing behavioural could tell the difference. There is now no key here to
        // get wrong, and no room for the manifest lookup either.
        .compilationDocumentLoad(vm: vm, volumeId: volumeId, section: section)
        // Index Now's progress, which `indexingProgressSection` draws. `AppState` reads the pipeline's
        // progress stream for the whole app, and the view model takes its volume's updates from it
        // here. Until 2026-10-20 the view model read the stream itself, a second reader that split the
        // updates with `AppState` and, cancelled while it waited, ended the stream for it.
        .onChange(of: appState.currentIndexingProgress) { _, progress in
            vm.updateIndexingProgress(from: progress)
        }
        // THE THREE KICKS BELOW ARE FOR INDEXING, NOT FOR SECTION CHANGES. They existed partly
        // because the load could decline silently and nothing else would ever call it again;
        // since #1301 the keyed task covers "the section I am displaying changed", and each of
        // these covers the one event that turns a DECLINED load into a possible one. They are
        // safe to fire for a section already answered: `loadDocuments` short-circuits on
        // `.loaded`.
        //
        // 1. A user-triggered index run finished — the `.task`'s `isIndexed` guard declined
        //    while it was running, so the rows have to be asked for now.
        .onChange(of: vm.isIndexing) { wasIndexing, isIndexing in
            if wasIndexing && !isIndexing && vm.indexingError == nil {
                Task { await vm.loadDocuments(for: section, volumeId: volumeId) }
            }
        }
        // 2. Any index NOT started from this view: when the pipeline finishes a volume, progress
        //    drops to nil, so re-check whether ours is now indexed. That includes a Settings batch,
        //    and — the common case, which round 3 missed — the automatic index `onVolumeDownloaded`
        //    starts after every download: a reader who opens a chapter of a volume that has just
        //    downloaded is waiting on this kick alone. `vm.isIndexing` is set only by Index Now, so
        //    kick 1 never fires for it (#1301 round 4; walked by
        //    `testAnIndexStartedElsewhereFillsTheOpenCompilation`).
        .onChange(of: appState.currentIndexingProgress) { _, progress in
            guard progress == nil else { return }
            guard !vm.isIndexing else { return }
            if vm.isIndexed(volumeId) {
                Task { await vm.loadDocuments(for: section, volumeId: volumeId) }
            }
        }
        // 3. R-9: `indexingPipeline` is back-filled after boot, and this view can already be on
        //    screen when that happens. Making it an observable `var` is enough for the section
        //    above to stop saying "Preparing your index…", but the `.task` has already run
        //    and DECLINED — `isIndexed` cannot answer without a pipeline, so it returns `false`
        //    and the gate above refuses, leaving the state at `.notStarted`. The task will not
        //    re-run on its own either: its key has not changed. So this kick is the only thing
        //    that asks for the rows, and it works because `.notStarted` — like `.failed` — does
        //    not short-circuit.
        //
        //    NOT `.failed(.pipelineUnavailable)`, which round 1 claimed here: `loadDocuments`
        //    records that only when it is CALLED with no pipeline, and no view path calls it in
        //    that state. The model records it so that a direct caller is told why nothing arrived;
        //    the reader is told by the banner instead.
        .onChange(of: vm.indexingPipeline == nil) { _, isNil in
            guard !isNil, vm.isIndexed(volumeId) else { return }
            Task { await vm.loadDocuments(for: section, volumeId: volumeId) }
        }
        // L162 (#2315): the download of a volume that had gone, as its own page follows it. Once it has left the
        // queue without landing, Download Volume is offered again, and a failure is said as its notice arrives.
        .onChange(of: appState.downloadQueue.contains(volumeId)) { wasQueued, isQueued in
            if wasQueued, !isQueued { downloadRequested = false }
        }
        .onChange(of: appState.downloadFailures[volumeId]) { previous, failure in
            guard previous == nil, let failure, vm.isAbsent(volumeId) else { return }
            AccessibilityNotification.Announcement(DownloadFailureNotice.announcement(for: failure)).post()
        }
        // The two Archival Neighbors presentations are iOS-only (S6): on macOS the
        // row actions open the value-based Archival Neighbors window instead, so
        // neither target binding is ever set there.
        #if os(iOS)
        .sheet(item: $archivalNeighborsTarget) { key in
            ArchivalNeighborsSheet(appState: appState, docKey: key)
                .environment(appState)
                .environment(\.sceneID, sceneID)
        }
        // Presentation for the section-emitting front-matter subviews (sources/persons),
        // anchored HERE on the List — exactly once. Attaching these inside those views
        // (on their Group/Section content) creates one presenter per row and the
        // presenters ping-pong present/dismiss after close (the reported Archival
        // Neighbors open/close loop). Same pattern as `archivalNeighborsTarget` above,
        // which never exhibited the loop.
        .sheet(item: $sourceNeighborsTarget) { target in
            ArchivalNeighborsSheet(
                appState: appState,
                defaultScope: .volume(target.volumeId),
                anchorVolumeId: target.volumeId
            ) { scopeVolumeIds in
                await Self.sourceNeighbors(for: target, pipeline: appState.indexingPipeline,
                                           scopeVolumeIds: scopeVolumeIds)
            }
            .environment(appState)
            .environment(\.sceneID, sceneID)
        }
        // Cross-Volume Provenance is iOS-only here too (B2): on macOS the row action
        // opens the value-based Cross-Volume Provenance window instead, so the
        // binding is never set there.
        .sheet(item: $crossVolumeTarget) { target in
            VolumeSourcesCrossVolumeSheet(collectionTitle: target.title, volumeIds: target.volumeIds)
                .environment(appState)
                .environment(\.sceneID, sceneID)
        }
        #endif
        .sheet(item: $collectionDetailTarget) { record in
            CollectionDetailSheet(record: record)
                .environment(appState)
        }
        .sheet(item: $selectedPerson) { entry in
            PersonIndexDetailSheet(indexEntry: entry)
                .environment(\.sceneID, sceneID)
        }
    }

    /// What the section holds, under its title: its own text, its sections and its documents.
    @ViewBuilder
    private var sectionContents: some View {
        // The section's own text (#1536), when the index holds a row for it: first in the
        // section, above the sections and documents it holds.
        if let ownText = vm.compilationOwnText[cacheKey] {
            ownTextSection(ownText)
        }

        // Subsection navigation if this section has subsections
        if !section.subsections.isEmpty {
            subsectionsList
        }

        // Document list
        documentListSection
    }

    // MARK: - Subsections

    @ViewBuilder
    private var subsectionsList: some View {
        Section(header: Text(String(localized: "browser.compilation.subsections.header",
                                    defaultValue: "Sections"))) {
            ForEach(section.subsections) { sub in
                Button {
                    vm.navigationPath.append(.compilation(volumeId: volumeId, section: sub))
                    #if DEBUG
                    print("[BrowserView] Navigate → subsection \(sub.sectionId)")
                    #endif
                } label: {
                    SectionRowLabel(section: sub)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - The Section's Own Text (#1536)

    /// The row that opens the text a section prints at its own level: a meeting's list of those
    /// present above its minutes, a treaty's signature and ratification dates under its title.
    ///
    /// A row of the list and not the prominent button a prose-only section gets
    /// (`readSectionDirectlySection`): this section's content is the lists below, and its own
    /// text is one thing among them. It opens the index's own row, so the reader shows the row's
    /// heading and Search, the row's notes and its highlights are the same document.
    ///
    /// - Parameter entry: The row, from `BrowserViewModel.compilationOwnText`.
    @ViewBuilder
    private func ownTextSection(_ entry: DocumentBrowserEntry) -> some View {
        WrappingFooterSection {
            Button {
                vm.navigationPath.append(.document(entry))
                #if DEBUG
                print("[BrowserView] Navigate → section text \(entry.documentId)")
                #endif
            } label: {
                Label(
                    String(
                        format: String(localized: "browser.compilation.readSection",
                                       defaultValue: "Read %@"),
                        section.title
                    ),
                    systemImage: "doc.text"
                )
            }
            .accessibilityIdentifier("browse-section-own-text")
        } footer: {
            Text(String(localized: "browser.compilation.ownText.footer",
                        defaultValue: "The text this section prints outside the documents and sections it holds."))
        }
    }

    // MARK: - Front Matter Direct Read

    @ViewBuilder
    private var readSectionDirectlySection: some View {
        WrappingFooterSection {
            Button {
                let entry = DocumentBrowserEntry(
                    documentId: section.sectionId,
                    volumeId: volumeId,
                    documentNumber: nil,
                    header: section.title,
                    dateline: nil,
                    sourceNote: nil
                )
                vm.navigationPath.append(.document(entry))
                #if DEBUG
                print("[BrowserView] Navigate → front matter section \(section.sectionId)")
                #endif
            } label: {
                Label {
                    Text(String(
                        format: String(localized: "browser.compilation.readSection",
                                       defaultValue: "Read %@"),
                        section.title
                    ))
                } icon: {
                    Image(systemName: "doc.text").prominentRowIcon()
                }
            }
            .buttonStyle(.borderedProminent)
        } footer: {
            Text(String(localized: "browser.compilation.readSection.footer",
                        defaultValue: "This section contains prose content rather than individual numbered documents."))
                .font(.caption)
                // No gray of its own: the list grays a footer, and iOS would halve it (`HeadingGraySourceTests`).
        }
    }

    // MARK: - Document List

    /// What the list below the title shows, resolved by the shared rule rather than by a chain of
    /// `else if`s inside this `@ViewBuilder` (#1301).
    ///
    /// The old chain ended `vm.isLoadingDocuments || vm.compilationDocuments[cacheKey] == nil`,
    /// whose second operand is the ABSENCE of a result rather than a loading fact, and whose
    /// `||` SHORT-CIRCUITED: while the flag was true the body never read `compilationDocuments`,
    /// so Observation registered no dependency on it. `CompilationDocumentsPresentation.resolve`
    /// takes every input as an evaluated argument, so the per-section state is always read.
    ///
    /// The switch is over `CompilationRowKind` rather than over the presentation itself, so the
    /// presentation → row mapping is a value with tests of its own. It was a switch here, and a
    /// mutation that replaced the failure row with the spinner left the row declared, localized
    /// and unreachable with every suite green (#1301 round 2).
    @ViewBuilder
    private var documentListSection: some View {
        let loadState = vm.documentLoadState(forKey: cacheKey)
        switch CompilationDocumentsPresentation.resolve(
            canReadDirectly: section.canReadDirectly,
            isPersonsList: section.isPersonsList,
            isSourcesList: section.isSourcesList,
            // A list that is ready is drawn whatever else is being indexed.
            isIndexing: section.isPersonsList || section.isSourcesList ? vm.indexingVolumeId == volumeId : vm.isIndexing,
            isIndexed: vm.isIndexed(section, of: volumeId),
            loadState: loadState
        ).rowKind {
        case .readDirectly:
            // Prose-only section (front matter, or a chapter of prose alone, #1535): open directly.
            readSectionDirectlySection
        case .personsList:
            // Persons list — rendered by FrontMatterPersonsView from the indexed table.
            FrontMatterPersonsView(volumeId: volumeId, selectedPerson: $selectedPerson)
        case .sourcesList:
            // Archival sources list — rendered by VolumeSourcesView from the indexed table.
            VolumeSourcesView(volumeId: volumeId,
                              sourceNeighborsTarget: $sourceNeighborsTarget,
                              crossVolumeTarget: $crossVolumeTarget,
                              collectionDetailTarget: $collectionDetailTarget)
        case .indexingProgress:
            // Indexing in progress — show live progress (takes priority over index check).
            indexingProgressSection
        case .indexRequired:
            // Not indexed and not currently indexing — show prompt.
            indexRequiredSection
        case .spinner:
            // One spinner for `.awaitingLoad` and `.loading` both: an error row before the first
            // attempt would be a lie, and a blank gap reads as a rendering failure. They are
            // distinct VALUES so the rule can be held to "`.loading` only with a load in flight" —
            // see the rule's doc comment, and `rowKind` for the collapse itself.
            loadingSection
        case .errorRow:
            loadFailedSection(loadState.failure)
        case .documentRows:
            documentRows(docs: vm.compilationDocuments[cacheKey] ?? [])
        }
    }

    /// The spinner, for a load in flight or one the keyed `.task` is about to start.
    @ViewBuilder
    private var loadingSection: some View {
        Section {
            HStack {
                ProgressView()
                Text(String(localized: "browser.compilation.loading",
                            defaultValue: "Loading documents…"))
                    .foregroundStyle(.secondary)
                    .font(.callout)
            }
            .padding(.vertical, 4)
        }
    }

    /// The terminal state #1301 added: a load was attempted for this section and could not
    /// produce rows.
    ///
    /// Worded and shaped after `VolumeView`'s structure-error row — the sibling loader has
    /// recorded `structureError` and rendered it since long before this one recorded anything —
    /// with a **Retry** control it does not have, because a document load is cheap to repeat and
    /// `loadDocuments` short-circuits only on `.loaded`.
    ///
    /// `.bordered`, not `.borderedProminent`: the HIG rule already recorded on `indexRequiredSection`
    /// applies here too — "Read [Title]" is this view's one primary action.
    ///
    /// ## The second line is a sentence, not the error's own description
    /// It was `Text(error.localizedDescription)`, and the only failure this row can reach carries
    /// `IndexingError` — which has no `LocalizedError` conformance, so that line read "The
    /// operation couldn’t be completed. (FRUSExplorer.IndexingError error 2.)" in every locale.
    /// `BrowserDocumentLoadFailure.readable(_:)` answers with the error's own sentence when it has
    /// one and a localized sentence when it does not; the SQLite detail goes to the DEBUG log in
    /// `loadDocuments`, where a developer can use it, rather than to a historian (#1301 round 2).
    ///
    /// - Parameter error: The recorded failure, or `nil` (unreachable through the rule, which
    ///   resolves `.failed` only from `BrowserDocumentLoadState.failed`).
    @ViewBuilder
    private func loadFailedSection(_ error: (any Error)?) -> some View {
        let retry = vm.retryAction(for: section, volumeId: volumeId)
        Section {
            VStack(alignment: .leading, spacing: 10) {
                Label(
                    String(localized: "browser.compilation.loadFailed",
                           defaultValue: "Could not load this section’s documents."),
                    systemImage: "exclamationmark.triangle"
                )
                .font(.headline)
                Text(BrowserDocumentLoadFailure.readable(error))
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Button {
                    Task { await retry.run() }
                } label: {
                    Label(
                        String(localized: "browser.compilation.loadFailed.retry",
                               defaultValue: "Retry"),
                        systemImage: "arrow.clockwise"
                    )
                }
                .buttonStyle(.bordered)
            }
            .padding(.vertical, 6)
        }
    }

    @ViewBuilder
    private func documentRows(docs: [DocumentBrowserEntry]) -> some View {
        if docs.isEmpty {
            // Not under a list of sections (#1690). A section whose documents are all in its
            // subsections, as `frus1945Malta`'s *8. Minutes and related documents*'s are, printed
            // the sentence directly beneath the list of the sections that hold them. The Mac's
            // Corpus Browser prints it only for a section with no subsections either.
            if section.subsections.isEmpty {
                Section {
                    Text(String(localized: "browser.compilation.noDocs",
                                defaultValue: "No documents in this section."))
                        .foregroundStyle(.secondary)
                        .font(.callout)
                }
            }
        } else {
            Section(header: Text(docsHeader(count: docs.count))) {
                ForEach(docs) { doc in
                    Button {
                        vm.navigationPath.append(.document(doc))
                        #if DEBUG
                        print("[BrowserView] Navigate → document \(doc.documentId)")
                        #endif
                    } label: {
                        DocumentRowLabel(doc: doc)
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button {
                            // S6/#241: window wherever windows exist (macOS; iPad with
                            // Stage Manager) so it stays browsable beside the document;
                            // sheet only where they do not.
                            #if os(iOS)
                            guard opensAuxWindows else {
                                archivalNeighborsTarget = ArchivalNeighborsDocKey(
                                    volumeId:     doc.volumeId,
                                    documentId:   doc.documentId,
                                    documentYear: nil
                                )
                                return
                            }
                            appState.openAuxWindow(ArchivalNeighborsRequest.document(
                                volumeId:     doc.volumeId,
                                documentId:   doc.documentId,
                                documentYear: nil
                            ), from: sceneID, using: openWindow)
                            #else
                            // Provenance: bind to the mounting document host, else the
                            // corpus-browser window's provenance.
                            let request = ArchivalNeighborsRequest.document(
                                volumeId:     doc.volumeId,
                                documentId:   doc.documentId,
                                documentYear: nil
                            )
                            appState.bindTool(.archivalNeighbors(request),
                                              to: documentHostID ?? appState.provenance(of: .corpusBrowser))
                            openWindow(value: request)
                            #endif
                        } label: {
                            Label(String(localized: "browser.compilation.archivalNeighbors",
                                         defaultValue: "Archival Neighbors…"),
                                  systemImage: "archivebox")
                        }
                    }
                }
            }
        }
    }

    private func docsHeader(count: Int) -> String {
        let base = String(localized: "browser.compilation.docs.header",
                          defaultValue: "Documents")
        return "\(base) (\(count))"
    }

    // MARK: - Not Indexed Yet Placeholder

    /// `true` when the view model has no `IndexingPipeline`, so `vm.isIndexed(_:)` cannot
    /// answer the question this section is named for.
    ///
    /// R-9: without this distinction the section asserted "Index Required" for volumes that were
    /// fully indexed — `isIndexed` returns `false` for a nil pipeline, which is indistinguishable
    /// from "not indexed" at the call site. The banner was simply lying, and the button below it
    /// was mute.
    private var pipelineUnavailable: Bool { vm.indexingPipeline == nil }

    /// What the section says of its volume: a title, its symbol, and a line under it.
    ///
    /// Each claim is knowable in one state alone. With a pipeline we know the volume is unindexed;
    /// without one we know nothing about it, and say why there is none: the index would not open,
    /// or the app is still starting. Until L173 both of those read "Search Index Unavailable".
    private var indexState: (title: String, symbol: String, detail: String?) {
        if !pipelineUnavailable {
            (String(localized: "browser.compilation.indexRequired", defaultValue: "Not Indexed Yet"),
             "magnifyingglass.circle",
             SectionNeedsIndex(section).detail)
        } else if appState.searchIndexFailure != nil {
            (SearchIndexFailureCopy.title, "exclamationmark.triangle", SearchIndexFailureCopy.detail)
        } else {
            (String(localized: "boot.preparingIndex", defaultValue: "Preparing your index…"), "hourglass", nil)
        }
    }

    @ViewBuilder
    private var indexRequiredSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 10) {
                Label(indexState.title, systemImage: indexState.symbol)
                    .font(.headline)
                if let detail = indexState.detail {
                    Text(detail)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                Button {
                    guard let vol = volume else { return }
                    // Counted while it runs, for a run of the background task to wait for (L14).
                    appState.indexWorkInFlight.start { await vm.indexVolume(vol) }
                } label: {
                    Label(
                        String(localized: "browser.compilation.indexNow",
                               defaultValue: "Index Now"),
                        systemImage: "arrow.triangle.2.circlepath"
                    )
                }
                // .bordered (not .borderedProminent) — HIG requires only one primary-
                // action button per view. "Read [Title]" is the true primary action;
                // "Index Now" is a prerequisite maintenance action.
                .buttonStyle(.bordered)
                // Matches `MacCorpusBrowserWindow`'s index button, which has disabled itself on a
                // nil pipeline all along. A disabled control states its unavailability before the
                // tap; the guard inside `indexVolume` still records an error, so the two are belt
                // and braces rather than alternatives (R-9).
                // And while another volume is being indexed, which only a persons or sources list can stand beside: a chapter
                // shows that volume's progress here.
                .rowIconDims()
                .disabled(pipelineUnavailable || vm.isIndexing)
                if let err = vm.indexingError, !pipelineUnavailable {
                    Text(FailureWords.volumeNotIndexed(err))
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
            .padding(.vertical, 6)
        }
    }

    // MARK: - Indexing Progress Section

    /// Shown while `vm.isIndexing` is true. Displays a labelled progress bar fed
    /// by `vm.indexingProgress`: `AppState.currentIndexingProgress` for the volume Index Now is
    /// indexing, which this view passes to the view model as it changes.
    /// Falls back to an indeterminate spinner before the first update arrives.
    @ViewBuilder
    private var indexingProgressSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 12) {
                Label(
                    String(localized: "browser.compilation.indexing.title",
                           defaultValue: "Indexing Volume"),
                    systemImage: "arrow.triangle.2.circlepath"
                )
                .font(.headline)

                if let prog = vm.indexingProgress, prog.totalDocuments > 0 {
                    // Determinate progress once pipeline starts emitting updates
                    VStack(alignment: .leading, spacing: 6) {
                        ProgressView(
                            value: Double(prog.completedDocuments),
                            total: Double(prog.totalDocuments)
                        )

                        HStack {
                            Text(indexingStageLabel(prog.stage))
                                .font(.callout)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(String(
                                format: String(localized: "browser.compilation.indexing.progress",
                                               defaultValue: "%@ / %@ documents"),
                                formattedCount(prog.completedDocuments),
                                formattedCount(prog.totalDocuments)
                            ))
                            .font(.callout.monospacedDigit())
                            .foregroundStyle(.secondary)
                        }

                        if prog.docsPerSecond > 0 {
                            Text(String(
                                format: String(localized: "browser.compilation.indexing.throughput",
                                               defaultValue: "%@ docs/s"),
                                formattedCount(Int(prog.docsPerSecond))
                            ))
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                        }
                    }
                } else {
                    // Indeterminate spinner before first update arrives
                    HStack(spacing: 8) {
                        ProgressView()
                        Text(String(localized: "browser.compilation.indexing.preparing",
                                    defaultValue: "Preparing…"))
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.vertical, 6)
        }
    }

    // MARK: - Indexing Helpers

    private func indexingStageLabel(_ stage: IndexingStage) -> String {
        switch stage {
        case .reading:
            return String(localized: "browser.compilation.indexing.stage.reading",
                          defaultValue: "Reading…")
        case .storingBatch(let current, let total):
            return String(localized: "browser.compilation.indexing.stage.storingBatch",
                          defaultValue: "Storing batch \(current) of \(total)…")
        case .optimizing:
            return String(localized: "browser.compilation.indexing.stage.optimizing",
                          defaultValue: "Finalizing index…")
        case .complete:
            return String(localized: "browser.compilation.indexing.stage.complete",
                          defaultValue: "Complete")
        case .failed:
            return String(localized: "browser.compilation.indexing.stage.failed",
                          defaultValue: "Failed")
        }
    }

    private func formattedCount(_ n: Int) -> String {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = 0
        return f.string(from: NSNumber(value: n)) ?? "\(n)"
    }
}


// MARK: - DocumentRowLabel

/// A single row in the document browser list.
///
/// The leading document-number chip was removed in Session 68 because
/// `DocumentBrowserEntry.documentNumber` is extracted from the leading integer in
/// the `<head>` text, which is also what `header` contains in full. Showing both
/// produced repeated numbers (e.g. "1  1. Memorandum…"). The header is the
/// canonical display text; the `documentNumber` field is retained on the model for
/// search and sort purposes only.
///
/// The label expands to the full row width and declares a rectangular content shape so
/// the entire row is tappable inside its `.buttonStyle(.plain)` Button — plain buttons
/// otherwise hit-test only their opaque text (Session 2026-07-03 tap-target fix).
struct DocumentRowLabel: View {
    let doc: DocumentBrowserEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(doc.header)
                .font(.body)
                .italic(doc.isEditorialNote)
                .fixedSize(horizontal: false, vertical: true)
            if let dateline = doc.dateline {
                Text(dateline)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if let source = doc.sourceNote {
                Text(source)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }
            if doc.isEditorialNote {
                Label(
                    String(localized: "browser.editorialnote.badge", defaultValue: "Editorial Note"),
                    systemImage: "text.badge.checkmark"
                )
                .font(.caption2)
                .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}


// MARK: - A source's Archival Neighbors on the iPhone

extension CompilationView {
    /// The documents the iPhone's hoisted Archival Neighbors sheet lists for a front-matter source
    /// row: every key the row's target carries, as the window's request runs them
    /// (`ArchivalNeighborsRequest.load`, which the iPad and the Mac open) (R6a, F9).
    ///
    /// The sheet ran this inline, and never passed the target's CIA job number (#808, #1929). A job
    /// row is keyed by its job alone, so on the iPhone its sheet listed nothing while its button,
    /// whose count reads the job, said how many there were: `frus1977-80v12`'s Job 09–00438R read 2
    /// over an empty sheet, in both scopes, after a relaunch too (R6, PH18).
    static func sourceNeighbors(for target: VolumeSourceNeighborsTarget, pipeline: IndexingPipeline?,
                                scopeVolumeIds: Set<String>?) async -> ArchivalNeighborsResult {
        await .ofSource(in: pipeline) {
            try await $0.archivalNeighbors(
                forLotFile:   target.lotFile,
                recordGroup:  target.recordGroup,
                series:       target.series,
                repository:   target.repository,
                decimalClass: target.decimalClass,
                jobNumber:    target.jobNumber,
                aliasFallback: target.aliasFallback,
                scopeVolumeIds: scopeVolumeIds)
        }
    }
}
