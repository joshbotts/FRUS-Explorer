// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - VolumeView

/// Browser level showing volume metadata, tag chips, and the section/compilation list.
///
/// Volume structure is loaded lazily via `BrowserViewModel.loadVolumeStructure(for:)` on
/// appear. If the volume is not downloaded, a "Download Required" placeholder is shown
/// instead, with a Download button that tracks the transfer live via
/// `AppState.downloadQueue` and loads the structure in place when it completes. When a page link
/// opened the page (#1766), the placeholder comes first and names the page the link was to.
/// Tag chips call `vm.activateTagFilter(slug:on:)` which pops navigation
/// back to the Subseries level with the filter applied.
///
/// ## Front Matter Split (Session 2026-06-08)
/// The section list is split into three groups: **Front Matter** (preface, persons,
/// sources, terms, press release, summary, etc.), **Contents** (compilations, chapters,
/// appendices), and **Back Matter** (errata, index). The `<front>` and `<back>` wrapper
/// sections are automatically expanded so their subsections appear directly rather than
/// requiring an extra tap to enter the wrapper.
///
/// Version history:
///   1.0 — Session 11: initial implementation
///   2.0 — Session 2026-06-08: Front Matter / Contents split; front-matter div types surfaced
///   2.1 — Session 2026-06-10: kind sets moved to `VolumeSection.frontMatterKinds`
///          (real corpus encoding); Back Matter group added with `<back>` expansion
///   2.2 — Session 153: added a toolbar button presenting `VolumeConnectionGraphView`
///          in a sheet, closing the iOS gap with the macOS corpus browser's
///          per-volume cross-reference graph affordance
///   2.3 — Session 2026-07-02: on-page downloads now complete in place — the
///          placeholder shows a live "Downloading…" row driven by
///          `AppState.downloadQueue`, and the volume structure loads automatically
///          when the transfer finishes (previously "Download started." never
///          progressed because nothing observable changed on completion)
///   2.4 — Session 2026-07-03: complete long titles — the full volume title heads the
///          metadata section (the inline nav-bar title truncates), and
///          `SectionRowLabel` wraps section titles instead of clipping at two lines
///   2.5 — Session 1 / #237: iOS two-line principal nav-bar title (`TwoLineNavTitleView`)
///          so the distinctive title tail shows past the boilerplate prefix; the
///          in-content full title gains the `.isHeader` trait for the headings rotor
///   Session 09: "Top subjects" Section (bundled volume-subject profiles) between
///         the Tags section and the structure list; chips pivot to the other
///         volumes covering a subject.
///   2.6 — #1051 B-1: the metadata header's document count comes from the R-2 accessor
///          (`AdministrationProfilesStore.documentCount(forVolumeId:)`); the old gate read
///          the manifest's structurally-dead `documentCount` and had never rendered
///   2.7 — #1301: the structure `.task` is keyed on `volume.volumeId`, under the reuse contract
///          written at `BrowserView.levelView`. Recorded here as latent — `.volume → .volume`
///          unreachable from Browse — and **corrected in round 2**: `CorpusView`'s root search
///          calls `select(_:)`, which assigns the path rather than appending, so on regular-width
///          iPad (list pane beside detail pane) picking a second volume there is a live
///          self-to-self step. The key goes through `BrowseLoadKey.volume(_:)`, which a test holds
///          to varying with the volume
///   2.8 — 2026-09-30: #1483 — the header's "Partially Published" has a key of its own,
///          `browser.volume.partial.label`, as Planned's does; the row's "Partial" keeps
///          `browser.volume.partial`
///   2.9 — 2026-10-22: #1766 — when a page link opened this page, the "Download Required"
///          placeholder comes first and names the page the link was to (`AppState.followedPageLink`,
///          `FollowedPageLink.notice`)
///   2.10 — 2026-11-06: the editors' annotations design, lane B — the "Editors’ Annotations"
///          section (`VolumeAnnotationsSection`) right after the metadata header
///   2.11 — 2026-11-06: lane C — a row of that section opens its layer's page on the axis
///          (`.annotationCategory`), with this volume marked in its lists
///   2.12 — L20 (#1920, HCD-3): a download that failed with its retries spent shows its failure in
///          Keeping Current's words with Retry, in Download Volume's place, and VoiceOver hears it
///          (`DownloadFailureNotice`)
///   2.13 — L78 (#2121): Editors’ Annotations, Tags and Top subjects each fold from a header that says
///          how many it holds, and start folded, so the page opens on the volume's contents; each
///          stays as the reader left it, for the next volume, on the device (`VolumeSectionFolds`)
///   2.14 — L113 (#2107): under the line a page link brought, a button opens the page on history.state.gov in
///          the in-app browser (`FollowedPrintedPageButton`), where the site has it
///   2.15 — L150 (answers 614, 634, 635 and 636): the bar draws the volume's title without the series' name, on
///          iPhone and iPad at every width (`VolumeBarTitle`), and VoiceOver reads it whole
///   2.16 — L165 (#2318, answer 733): in an iPad window narrow enough to put the tabs at the bottom, the bar gives
///          the title up to three lines (`VolumeBarTitle.titleLines(isPad:isRegularWidth:)`)
///   2.17 — L162 (#2315): the page follows its volume when another window downloads or removes it, and reads the
///          contents of a file that arrives without a download too (`VolumeFileWatch`)
///   2.18 — 2026-12-29 (row L205): a volume published since the app was made says so under its details (`NewVolumeLine`)
///   2.19 — 2026-12-29 (row L211): so does one that has gained a chapter since, with *Update Volume* where the copy here lacks it;
///          and its count of documents is then the copy's own
struct VolumeView: View {

    let vm: BrowserViewModel
    let volume: VolumeManifestEntry

    @Environment(AppState.self) private var appState
    #if os(iOS)
    /// With the idiom, how many lines the bar gives the volume's title (`VolumeBarTitle.titleLines`, L165).
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif

    @State private var showConnectionGraph = false
    /// Set when the user taps Download on the "Download Required" placeholder, so the
    /// button flips to the "Downloading…" row immediately — before the enqueue lands
    /// in `AppState.downloadQueue`. Reset when the volume leaves the queue so a failed
    /// download re-offers the button.
    @State private var downloadRequested = false

    /// Whether the reader has opened Tags: folded until they do, then as they left it, for the next
    /// volume too, on this device (L78, #2121).
    @AppStorage(VolumeSectionFolds.tagsKey) private var tagsExpanded = false
    /// Whether the reader has opened Top subjects, kept the same way (L78, #2121).
    @AppStorage(VolumeSectionFolds.subjectsKey) private var subjectsExpanded = false

    /// Whether a page link opened this page because the volume is not on the device (#1766): its
    /// not-downloaded section then comes first. On an iPhone the volume's details, tags and topics
    /// filled the screen above it, so in its usual place the reader arrived to no word of why there
    /// was no page to show (measured on an iPhone 17 under iOS 27.0: Paris Peace Conference vol. II's
    /// section began below the fold). Once the volume is downloaded the page is laid out as usual.
    /// L78 (#2121) folded the tags, the topics and Editors’ Annotations, which came after; the
    /// section still comes first here, ahead of the details.
    private var followedHere: Bool {
        appState.followedPageLink?.volumeId == volume.volumeId && !vm.isDownloaded(volume.volumeId)
    }

    var body: some View {
        List {
            // #2075 (L72): a page link brought the reader here because nothing in this volume, which
            // is on the device, opens its page; the line says so above the volume's contents.
            if let followed = appState.followedPageLink, followed.volumeId == volume.volumeId,
               followed.opensNothingInTheVolume {
                Section {
                    Label(followed.notice, systemImage: "info.circle")
                        .font(.callout)
                    // #2107 (L113): the page itself, on the site, where the volume prints it.
                    FollowedPrintedPageButton(followed: followed)
                }
            }
            if followedHere {
                volumeStructureSection
            }

            // Volume metadata header
            Section {
                VolumeMetadataView(volume: volume, documentCount: documentCount)
            }
            .volumeDescriptionSpacing()

            // Row L205: a volume the Office has published since the app was made says so, and what waits for an app update; and so
            // does one it has added a chapter to, with the way to it (row L211).
            if NewVolumeLine.isShown(for: volume.volumeId, in: appState) {
                Section {
                    NewVolumeLine(volumeId: volume.volumeId)
                }
                .volumeDescriptionSpacing()
            }

            // Editors’ Annotations: what the volume's editors annotated, from the bundled
            // `volume-annotations-index.json`, so it renders before download too. A row opens its
            // layer's page on the axis, with this volume marked in its lists. It, Tags and Top
            // subjects describe the volume, and each folds under a header that says how many it
            // holds, folded until the reader opens it (L78, #2121): open, the three filled an
            // iPhone's screen above the volume's contents.
            VolumeAnnotationsSection(volumeId: volume.volumeId, host: .list, onOpen: { [vm, volume] layer in
                vm.navigationPath.append(.annotationCategory(id: layer.rawValue, fromVolume: volume.volumeId))
            })

            // Tag chips
            let chips = vm.tagChips(for: volume)
            if !chips.isEmpty {
                Section {
                    if tagsExpanded {
                        VolumeTagChipsView(vm: vm, volume: volume, chips: chips)
                    }
                } header: {
                    ArchivesSectionHeader(
                        title: VolumeSectionFolds.tagsTitle,
                        detail: VolumeSectionFolds.tags(chips.count),
                        isExpanded: tagsExpanded,
                        onToggle: { withAnimation { tagsExpanded.toggle() } })
                        .accessibilityIdentifier("volume.tags.header")
                }
                .volumeDescriptionSpacing()
            }

            // Top subjects (#236 / Session 9): the volume's most characteristic subjects
            // from the bundled aggregate. Renders even for undownloaded/unindexed volumes.
            if VolumeSubjectsChips.hasContent(forVolumeId: volume.volumeId) {
                Section {
                    if subjectsExpanded {
                        VolumeSubjectsChips(volume: volume)
                    }
                } header: {
                    ArchivesSectionHeader(
                        title: String(localized: "browser.volume.subjects.header", defaultValue: "Top subjects"),
                        detail: VolumeSectionFolds.subjects(
                            VolumeSectionFolds.subjectCount(forVolumeId: volume.volumeId)),
                        isExpanded: subjectsExpanded,
                        onToggle: { withAnimation { subjectsExpanded.toggle() } })
                        .accessibilityIdentifier("volume.subjects.header")
                }
                .volumeDescriptionSpacing()
            }

            // Structure / section list
            if !followedHere {
                volumeStructureSection
            }
        }.measuresLastRows()
        #if os(iOS)
        .listStyle(.insetGrouped)
        #else
        .listStyle(.inset)
        #endif
        .navigationTitle(volume.displayTitle)
        #if os(iOS)
        // Inline (not large) title: the large title here only restates the breadcrumb's
        // volume crumb, wasting a ~52pt band above the content. (Corpus root keeps large.)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        // Keyed, under the reuse contract at `BrowserView.levelView` (#1301; welded into a
        // modifier in round 3, so there is no key at this call site to get wrong). Round 1
        // recorded a `.volume → .volume` step as unreachable — "every row that appends a volume
        // appends it from a different level" — and that is wrong, which is worth correcting rather
        // than deleting: rows append, but `CorpusView`'s root search calls
        // `vm.select(.volume(entry))`, and `select` ASSIGNS the path. On regular-width iPad that
        // list pane stands beside a detail pane which may already be showing a volume, so choosing
        // a second one there is a live self-to-self step, not a latent one — and since round 3 it
        // is walked by `BrowseNestedSectionTests`, which is what makes this key load-bearing
        // rather than conventional. `loadVolumeStructure` no-ops on a cached structure, so a key
        // that does not change costs a single dictionary read.
        .volumeStructureLoad(vm: vm, volume: volume)
        // The volume's file, as this page draws it. A download that lands has put the XML on disk before
        // the queue lets the volume go (`DownloadManager` moves the file into place before firing
        // `onStateChanged`), so the structure loads now. After a failure there is no file, and the Download
        // button is offered again because `downloadRequested` resets. L162 (#2315): a file can also arrive
        // with no download, side-loaded from another window, and the page is now drawn again when it does,
        // so its structure has to be read then too, or it would wait on "Loading structure…" for good.
        .onChange(of: VolumeFileWatch(volumeId: volume.volumeId,
                                      isQueued: appState.downloadQueue.contains(volume.volumeId),
                                      isDownloaded: vm.isDownloaded(volume.volumeId))) { old, new in
            if new.leftTheQueue(since: old) { downloadRequested = false }
            guard new.fileArrived(since: old) else { return }
            Task { await vm.loadVolumeStructure(for: volume) }
        }
        // L20 (#1920, HCD-3): a download that failed with its retries spent is said, as its notice
        // takes Download Volume's place; nothing else on the page changes that VoiceOver would hear.
        .onChange(of: appState.downloadFailures[volume.volumeId]) { previous, failure in
            guard previous == nil, let failure else { return }
            AccessibilityNotification.Announcement(DownloadFailureNotice.announcement(for: failure)).post()
        }
        // #1766: the page a link was to is named on the visit that link made, and not on a later one.
        // On iPad this view can take another volume in place (#1301), which is a departure too.
        .onChange(of: volume.volumeId) { previous, _ in
            if appState.followedPageLink?.volumeId == previous { appState.followedPageLink = nil }
            // The download asked for here was the other volume's.
            downloadRequested = false
        }
        .onDisappear {
            if appState.followedPageLink?.volumeId == volume.volumeId { appState.followedPageLink = nil }
        }
        .toolbar {
            #if os(iOS)
            // Two-line principal title: the inline nav-bar title (below) tail-truncates to
            // the constant "Foreign Relations of the United States, …" boilerplate; two lines
            // show the distinctive tail. The full title still heads the content list. (#237)
            // L150 (answers 614, 634, 635 and 636): the bar draws the title without the series' name, on iPhone and
            // iPad at every width, and VoiceOver reads it whole (`VolumeBarTitle`).
            // L165 (#2318, answer 733): a third line in a narrow iPad window, whose bar has less room for it than an
            // iPhone's.
            ToolbarItem(placement: .principal) {
                TwoLineNavTitleView(title: volume.displayTitle,
                                    drawnTitle: VolumeBarTitle.drawnTitle(for: volume.displayTitle),
                                    titleLines: VolumeBarTitle.titleLines(
                                        isPad: UIDevice.current.userInterfaceIdiom == .pad,
                                        isRegularWidth: horizontalSizeClass == .regular))
            }
            #endif
            ToolbarItem(placement: .primaryAction) {
                let isIndexed = vm.isIndexed(volume.volumeId)
                Button {
                    showConnectionGraph = true
                } label: {
                    Label(
                        String(localized: "browser.volume.connectionGraph",
                               defaultValue: "Cross-Volume Connections"),
                        systemImage: "point.3.connected.trianglepath.dotted"
                    )
                }
                .disabled(!isIndexed)
                .accessibilityLabel(
                    String(localized: "browser.volume.connectionGraph.a11y",
                           defaultValue: "Cross-volume connection graph for \(volume.volumeId)")
                )
                .accessibilityHint(
                    isIndexed
                        ? ""
                        : String(localized: "browser.volume.connectionGraph.notIndexed.a11y",
                                 defaultValue: "Index this volume to view its cross-volume connections.")
                )
            }
        }
        // The graph benefits from extra vertical room — large layouts and the
        // force-directed simulation are easier to read at full height. Letting
        // the user drag between .medium/.large mirrors the presentation used
        // for DocumentView's DocumentSheet.crossReferenceGraph sheet.
        .sheet(isPresented: $showConnectionGraph) {
            NavigationStack {
                VolumeConnectionGraphView(volumeId: volume.volumeId)
                    .navigationTitle(String(localized: "browser.volume.connectionGraph.title",
                                            defaultValue: "Connections"))
                    #if os(iOS)
                    .navigationBarTitleDisplayMode(.inline)
                    #endif
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button(String(localized: "browser.volume.connectionGraph.done",
                                          defaultValue: "Done")) {
                                showConnectionGraph = false
                            }
                        }
                    }
            }
            #if os(iOS)
            .presentationDetents([.medium, .large])
            #endif
        }
    }

    /// How many documents the volume holds: by the app's own data, or, for a volume that has gained a chapter since that was made, by
    /// the copy on this device once it has every chapter that is out (row L211). Until then nothing here has the count, and the
    /// page leaves it out.
    private var documentCount: Int? {
        let id = volume.volumeId
        guard appState.manifestStore.newChapters[id] != nil else { return appState.documentCount(ofVolume: id) }
        let chapters = appState.chapterState(of: id)
        guard chapters.isHere, chapters.missing.isEmpty, let structure = vm.volumeStructures[id] else { return nil }
        return structure.sections.reduce(0) { $0 + $1.allDocumentIds.count }
    }

    // MARK: - Structure Section

    @ViewBuilder
    private var volumeStructureSection: some View {
        let isDownloaded = vm.isDownloaded(volume.volumeId)

        if !isDownloaded {
            VolumeDownloadSection(vm: vm, volumeId: volume.volumeId, downloadRequested: $downloadRequested)
        } else if let structure = vm.volumeStructures[volume.volumeId] {
            if structure.isEmpty {
                Section {
                    Text(String(localized: "browser.volume.emptyStructure",
                                defaultValue: "No structural sections found in this volume."))
                        .foregroundStyle(.secondary)
                        .font(.callout)
                }
            } else {
                // Split into front-matter, body-content, and back-matter groups.
                // The "<front>" and "<back>" wrappers are expanded so their
                // subsections appear directly.
                let frontMatterItems = Self.extractFrontMatter(from: structure.sections)
                let backMatterItems = Self.extractBackMatter(from: structure.sections)
                let contentSections = structure.sections.filter {
                    !$0.isFrontMatterKind && $0.divType != "back"
                }

                if !frontMatterItems.isEmpty {
                    Section(header: Text(String(localized: "browser.volume.frontMatter.header",
                                                defaultValue: "Front Matter"))) {
                        ForEach(frontMatterItems) { section in
                            sectionRow(section: section)
                        }
                    }
                }

                if !contentSections.isEmpty {
                    Section(header: Text(String(localized: "browser.volume.sections.header",
                                                defaultValue: "Contents"))) {
                        ForEach(contentSections) { section in
                            sectionRow(section: section)
                        }
                    }
                }

                if !backMatterItems.isEmpty {
                    Section(header: Text(String(localized: "browser.volume.backMatter.header",
                                                defaultValue: "Back Matter"))) {
                        ForEach(backMatterItems) { section in
                            sectionRow(section: section)
                        }
                    }
                }
            }
        } else if let error = vm.structureError {
            Section {
                // That the volume's file is damaged or can't be opened, and what to do, as its documents' own page says it. It read
                // "Failed to load volume structure." until row L198 (issue 2403).
                Label(
                    (error as? any ReadableError)?.errorDescription ?? FailureWords.volumeFileNotOpened,
                    systemImage: "exclamationmark.triangle"
                )
                .foregroundStyle(.secondary)
                .font(.callout)
            }
        } else {
            // Structure not cached yet and no error: `loadVolumeStructure` is either in
            // flight or about to be kicked off (view appear, or a download that just
            // completed). Showing the loading row here — rather than gating on
            // `isLoadingStructure`, which is false during the persisted-structure fast
            // path — avoids a blank gap during those windows.
            Section {
                HStack {
                    ProgressView()
                    Text(String(localized: "browser.volume.loading",
                                defaultValue: "Loading structure…"))
                        .foregroundStyle(.secondary)
                        .font(.callout)
                }
                // minHeight reserves space equal to a typical section list so the
                // view doesn't visually jump when content loads (F-025).
                .frame(minHeight: 120, alignment: .center)
                .padding(.vertical, 4)
            }
        }
    }

    @ViewBuilder
    private func sectionRow(section: VolumeSection) -> some View {
        Button {
            vm.navigationPath.append(.compilation(
                volumeId: volume.volumeId, section: section
            ))
            #if DEBUG
            print("[BrowserView] Navigate → compilation \(section.sectionId)")
            #endif
        } label: {
            SectionRowLabel(section: section)
        }
        .buttonStyle(.plain)
    }

    /// Extracts front-matter sections to display directly under the "Front Matter" header.
    ///
    /// If the top-level sections contain a `<front>` wrapper, its subsections are
    /// flattened out (one tap saved). Any other top-level sections typed as front matter
    /// (e.g. `"preface"` placed outside `<front>`) are included as-is. A `<front>`
    /// wrapper that holds documents directly (the 1861-era volumes place the
    /// President's annual message in `<front>`) is kept alongside its subsections so
    /// those documents stay reachable.
    private static func extractFrontMatter(from sections: [VolumeSection]) -> [VolumeSection] {
        var items: [VolumeSection] = []
        for section in sections {
            if section.divType == "front" {
                // Expand: show subsections directly, or the front section itself
                // when it is empty or carries direct documents.
                if section.subsections.isEmpty || !section.documentIds.isEmpty {
                    items.append(section)
                }
                items.append(contentsOf: section.subsections)
            } else if section.isFrontMatterKind {
                items.append(section)
            }
        }
        return items
    }

    /// Extracts back-matter sections (errata, index) by expanding the `<back>` wrapper,
    /// mirroring `extractFrontMatter`.
    private static func extractBackMatter(from sections: [VolumeSection]) -> [VolumeSection] {
        var items: [VolumeSection] = []
        for section in sections where section.divType == "back" {
            if section.subsections.isEmpty || !section.documentIds.isEmpty {
                items.append(section)
            }
            items.append(contentsOf: section.subsections)
        }
        return items
    }
}

// MARK: - VolumeFileWatch

/// What a volume's page on iPhone and iPad watches of its volume's file: whether its download is queued, and whether
/// the file is here (L162, #2315).
///
/// The page's own load reads the volume's contents as the page opens. A file that arrives while the page is on screen
/// is read when this says so, once, whichever of its two facts the page hears first.
///
/// Version history:
///   1.0 — L162 (#2315): initial implementation
struct VolumeFileWatch: Equatable {
    /// The volume. On an iPad the page takes another volume in place (#1301), which the page's own load reads.
    var volumeId: String
    /// The volume's download is waiting or under way.
    var isQueued: Bool
    /// The volume's file is on this device.
    var isDownloaded: Bool

    /// Whether the queue has let the volume go since `old`: its download landed, failed or was cancelled, or a failed
    /// attempt waits to be tried again.
    func leftTheQueue(since old: VolumeFileWatch) -> Bool {
        volumeId == old.volumeId && old.isQueued && !isQueued
    }

    /// Whether the volume's file has arrived since `old`: its download has landed, or a file came another way.
    ///
    /// While the volume is still queued it hasn't, whatever the disk says: the queue's own change follows, and one
    /// load answers both.
    func fileArrived(since old: VolumeFileWatch) -> Bool {
        volumeId == old.volumeId && isDownloaded && !isQueued && (old.isQueued || !old.isDownloaded)
    }
}

// MARK: - VolumeMetadataView

private struct VolumeMetadataView: View {
    let volume: VolumeManifestEntry
    /// The volume's document count from the R-2 accessor, or `nil` to omit the line.
    /// (#1051 B-1 — the old `volume.documentCount > 0` gate read the manifest's
    /// structurally-dead field and had never rendered.)
    var documentCount: Int? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Full volume title, wrapping to as many lines as it needs. The navigation
            // bar title (inline) truncates long titles — older volumes carry appended
            // clauses hundreds of characters long — so the complete value must be
            // readable in the content area.
            Text(volume.displayTitle)
                .font(.headline)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
                // Canonical full-title display; expose to the VoiceOver headings rotor.
                .accessibilityAddTraits(.isHeader)
            if let documentCount {
                Text(CountCopy.documents(documentCount))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if let pub = volume.publicationDate {
                Text("Published \(pub)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if !volume.editors.isEmpty {
                Text(volume.editors.joined(separator: ", "))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if let ge = volume.generalEditor {
                Text(String(localized: "browser.volume.meta.generalEditor", defaultValue: "General Editor:") + " \(ge)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if volume.status == .partiallyPublished {
                Label(
                    String(localized: "browser.volume.partial.label", defaultValue: "Partially Published"),
                    systemImage: "ellipsis.circle"
                )
                .font(.footnote)
                .foregroundStyle(FRUSTheme.warningText)
            } else if volume.status == .planned {
                Label(
                    String(localized: "browser.volume.planned.label", defaultValue: "Planned"),
                    systemImage: "clock"
                )
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - VolumeTagChipsView

private struct VolumeTagChipsView: View {
    let vm: BrowserViewModel
    let volume: VolumeManifestEntry
    let chips: [VolumeLevelTag]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(chips, id: \.slug) { chip in
                    VolumeTagChip(tag: chip) {
                        vm.activateTagFilter(slug: chip.slug, on: volume)
                    }
                }
            }
            .padding(.vertical, 2)
        }
    }
}

// MARK: - VolumeTagChip

/// One of a volume's tags on its page, which shows the volume's subseries narrowed by the tag. iPhone and iPad's volume page
/// draws it in *Tags*, and so does the Mac's Corpus Browser (L180).
///
/// Version history:
///   1.0 — L180: moved out of `VolumeTagChipsView`, for the Mac to draw too
struct VolumeTagChip: View {
    let tag: VolumeLevelTag
    /// Narrows the subseries by the tag, and shows it.
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(tag.displayName)
                .font(.caption)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.accentColor.opacity(0.12))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(
            String(localized: "browser.volume.filterChip.a11y",
                   defaultValue: "Filter by \(tag.displayName)")
        )
        .help(String(
            localized: "browser.volume.filterChip.help",
            defaultValue: "Show other volumes in this subseries with this tag"
        ))
    }
}

// MARK: - SectionRowLabel

/// Row label for a volume section (compilation/chapter/front-matter) in the Browse lists.
///
/// Used as the label of `.buttonStyle(.plain)` row Buttons in `VolumeView` and
/// `CompilationView` (and the macOS corpus browser); it expands to the full row width and
/// declares a rectangular content shape so the entire row is tappable — plain buttons
/// otherwise hit-test only their opaque text (Session 2026-07-03 tap-target fix).
struct SectionRowLabel: View {
    let section: VolumeSection

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(section.title)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                Text(sectionTypeLabel)
                    .foregroundStyle(.secondary)
                // Through `CountCopy` (#1374): 3,421 sections hold one document and 1,655 one
                // subsection, and both read as plurals ("1 docs", "1 sections").
                let docCount = section.allDocumentIds.count
                if docCount > 0 {
                    Text(CountCopy.docs(docCount))
                        .foregroundStyle(.secondary)
                }
                if !section.subsections.isEmpty {
                    Text(CountCopy.phrase(
                        section.subsections.count,
                        one: String(localized: "browser.section.subsections.one", defaultValue: "%@ section"),
                        many: String(localized: "browser.section.subsections.many", defaultValue: "%@ sections")))
                        .foregroundStyle(.secondary)
                }
            }
            .font(.caption)
        }
        .padding(.vertical, 3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    private var sectionTypeLabel: String {
        switch section.divType {
        case "compilation":
            return String(localized: "browser.section.type.compilation", defaultValue: "Compilation")
        case "chapter":
            return String(localized: "browser.section.type.chapter", defaultValue: "Chapter")
        case "subchapter":
            return String(localized: "browser.section.type.subchapter", defaultValue: "Subchapter")
        case "appendix":
            return String(localized: "browser.section.type.appendix", defaultValue: "Appendix")
        case "preface":
            return String(localized: "browser.section.type.preface", defaultValue: "Preface")
        case "intro", "introduction":
            return String(localized: "browser.section.type.introduction", defaultValue: "Introduction")
        case "front":
            return String(localized: "browser.section.type.front", defaultValue: "Front Matter")
        case "back":
            return String(localized: "browser.section.type.back", defaultValue: "Back Matter")
        case "errata":
            return String(localized: "browser.section.type.errata", defaultValue: "Errata")
        case "index":
            return String(localized: "browser.section.type.index", defaultValue: "Index")
        case "prefatoryNote":
            return String(localized: "browser.section.type.prefatoryNote", defaultValue: "Prefatory Note")
        case "sources":
            return String(localized: "browser.section.type.sources", defaultValue: "Sources")
        case "persons":
            return String(localized: "browser.section.type.persons", defaultValue: "Persons")
        case "terms":
            return String(localized: "browser.section.type.terms", defaultValue: "Terms & Abbreviations")
        case "table-of-contents":
            return String(localized: "browser.section.type.toc", defaultValue: "Table of Contents")
        case "press-release":
            return String(localized: "browser.section.type.pressRelease", defaultValue: "Press Release")
        case "volume-summary":
            return String(localized: "browser.section.type.volumeSummary", defaultValue: "Volume Summary")
        case "about-frus-series":
            return String(localized: "browser.section.type.aboutSeries", defaultValue: "About the Series")
        case "historical-document":
            return String(localized: "browser.section.type.historicalDocument", defaultValue: "Document")
        case "section":
            return String(localized: "browser.section.type.section", defaultValue: "Section")
        default:
            return section.divType
        }
    }
}

// MARK: - VolumeDownloadSection

/// What a page of a volume that is not on the device shows in the place of its contents: that it needs the download,
/// Download Volume, and the download as it goes, or why it failed.
///
/// The volume's page draws it, and since L162 (#2315) so does the page of one of its sections, whose volume can be
/// removed in Settings, or from another window, while the reader is on it.
///
/// Version history:
///   1.0 — L162 (#2315): moved out of `VolumeView`, for `CompilationView` to draw too. A request that queues nothing
///          gives the button back. Says Volume Removed, with no button, for a volume added from the reader's own file
///          (`VolumeRemovedCopy`, the owner's answer 738), which it had offered to download
struct VolumeDownloadSection: View {

    let vm: BrowserViewModel
    /// The volume that isn't here.
    let volumeId: String
    /// Set as the reader asks for the download, so that the button gives way at once, before the volume is in
    /// `AppState.downloadQueue`. The page keeps it, and clears it when the volume leaves the queue: a row of a `List`
    /// can be off screen, and unheard, when that happens.
    @Binding var downloadRequested: Bool

    @Environment(AppState.self) private var appState

    var body: some View {
        Section {
            if vm.manifestStore.downloadableEntry(forVolumeId: volumeId) != nil {
                downloadOffer
            } else {
                volumeRemoved
            }
        }
    }

    /// What the page says of a volume the app has no address for: that it was the reader's own file, and how to have
    /// it back (`VolumeRemovedCopy`).
    private var volumeRemoved: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(VolumeRemovedCopy.title, systemImage: VolumeRemovedCopy.symbol)
                .font(.headline)
            Text(VolumeRemovedCopy.detail)
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 6)
    }

    /// The download, offered, under way or failed.
    private var downloadOffer: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(
                String(localized: "browser.volume.downloadRequired",
                       defaultValue: "Download Required"),
                systemImage: "arrow.down.circle"
            )
            .font(.headline)
            // #1766: a page link brought the reader here, since no document on that page
            // could be named without the volume.
            if let followed = appState.followedPageLink, followed.volumeId == volumeId,
               !followed.opensNothingInTheVolume {
                Text(followed.notice)
                    .font(.callout)
                // #2107 (L113): the page itself, on the site, without the download.
                FollowedPrintedPageButton(followed: followed)
            }
            Text(String(localized: "browser.volume.downloadRequired.detail",
                        defaultValue: "Download this volume to browse its contents."))
                .font(.callout)
                .foregroundStyle(.secondary)

            if downloadRequested || appState.downloadQueue.contains(volumeId) {
                HStack(spacing: 10) {
                    ProgressView()
                    Text(String(localized: "browser.volume.downloading",
                                defaultValue: "Downloading… Contents will appear when the download completes."))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            } else if let failure = appState.downloadFailures[volumeId] {
                // L20 (#1920, HCD-3): the last download failed with its retries spent.
                DownloadFailureNotice(failure: failure) { requestDownload() }
            } else {
                Button {
                    requestDownload()
                } label: {
                    Label {
                        Text(String(localized: "browser.volume.downloadAction",
                                    defaultValue: "Download Volume"))
                    } icon: {
                        Image(systemName: "arrow.down.circle").prominentRowIcon()
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(vm.downloadManager == nil)
            }
        }
        .padding(.vertical, 6)
    }

    /// Asks for the download, and gives the button back when nothing is coming: the volume's file is already here, put
    /// there by another window, or it has no address to download from.
    private func requestDownload() {
        guard let dm = vm.downloadManager,
              let volume = vm.manifestStore.downloadableEntry(forVolumeId: volumeId) else { return }
        downloadRequested = true
        Task {
            let outcome = await dm.enqueueDownload(volume)
            if CorpusVolumePageFollow.reopensAfter(outcome) { downloadRequested = false }
        }
    }
}

// MARK: - DownloadFailureNotice

/// A volume's failed download on its page, in Keeping Current's words, with **Retry**
/// (L20, #1920, HCD-3).
///
/// Until L20 a download that failed with its retries spent vanished: the page offered Download
/// Volume again with no word of what had happened, and on the Mac its Corpus Browser kept saying
/// "Downloading…". The notice takes the place of Download Volume while the failure stands
/// (`AppState.downloadFailures`), and its line is Keeping Current's for the same failure
/// (`KeepingCurrentCopy.failure(_:)`): "The download took too long…", and so on. Retry queues
/// the volume again, which forgets the failure. The page that shows it posts ``announcement(for:)``
/// as the failure arrives.
///
/// Version history:
///   1.0 — L20 (#1920, HCD-3): initial implementation
struct DownloadFailureNotice: View {

    /// Why the download failed.
    let failure: DownloadFailure
    /// Queues the volume again.
    let onRetry: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label {
                Text(Self.line(for: failure))
            } icon: {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(FRUSTheme.warningText)
            }
            .font(.callout)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("volume.download.failure")

            Button(action: onRetry) {
                Label {
                    Text(KeepingCurrentCopy.retry)
                } icon: {
                    Image(systemName: "arrow.clockwise").prominentRowIcon()
                }
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("volume.download.retry")
        }
    }

    /// The notice's line: Keeping Current's for the same failure.
    ///
    /// - Parameter failure: Why the download failed.
    /// - Returns: The line.
    static func line(for failure: DownloadFailure) -> String {
        KeepingCurrentCopy.failure(.download(failure))
    }

    /// What VoiceOver hears as the failure arrives: the line, at high priority, since the page's own
    /// change of state is silent.
    ///
    /// - Parameter failure: Why the download failed.
    /// - Returns: The announcement.
    static func announcement(for failure: DownloadFailure) -> AttributedString {
        TransientToast.announcement(line(for: failure))
    }
}

// MARK: - FollowedPrintedPageButton

/// The page a link was to, offered on history.state.gov under the line that says why the link opened its volume's page
/// (#2107, L113; `FollowedPageLink.notice`), on iPhone and iPad (`VolumeView`) and on the Mac (the Corpus Browser's volume
/// page) alike. The site shows the scan of the printed page, with *Show Documents on this Page*. Draws nothing where the
/// link offers no page (`FollowedPageLink.printedPage`).
///
/// It opens in the in-app browser, as About's links do. The browser keeps to history.state.gov, where the page's own links
/// are (its documents and the volume's other pages), and hands a link to any other site to the system (decision 136).
///
/// Version history:
///   1.0 — L113 (#2107): initial implementation
///   1.1 — L132 (#2231): a link on the Mac, where a borderless button is drawn gray, as plain text is
struct FollowedPrintedPageButton: View {

    /// The link that opened the volume's page.
    let followed: FollowedPageLink

    /// The page shown in the in-app browser, while it is.
    @State private var shown: URL?

    var body: some View {
        if let url = followed.printedPage, let title = followed.printedPageTitle {
            Button {
                shown = url
            } label: {
                Label(title, systemImage: "doc.text.image")
            }
            #if os(macOS)
            // L132 (#2231): the Mac draws a borderless button gray, as it draws the plain text beside it ("Approx. 6 MB"),
            // so there it is a link, as Show All Volumes is. Neither of the Mac's two places for it is a row that answers
            // a click of its own.
            .buttonStyle(.link)
            #else
            // Borderless, so that in a list row that holds Download Volume too a tap answers only the button it is on.
            .buttonStyle(.borderless)
            #endif
            .font(.callout)
            .accessibilityIdentifier("browser.volume.followedPage.printed")
            .sheet(item: $shown) { url in
                InAppBrowserView(url: url)
            }
        }
    }
}
