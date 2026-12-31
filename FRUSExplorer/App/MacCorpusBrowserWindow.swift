// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

#if os(macOS)

import SwiftUI
import SwiftData

// MARK: - CorpusBrowserWindowView

/// A value pushed onto the corpus browser's detail-column navigation stack, so deeper
/// levels (a volume's structure, a section's documents) open in the resizable window
/// instead of progressively smaller fixed-size sheets.
///
/// Version history:
///   1.0 — Session 170: replaces the nested volume/section sheets with push navigation
enum CorpusNavValue: Hashable {
    /// A volume's structural overview, keyed by id (the entry is re-looked-up from the manifest).
    case volume(volumeId: String)
    /// A section's document list or structured front-matter view within a volume.
    case section(volumeId: String, section: VolumeSection)
    /// An axis's R-1 volume list (#1051 B-2) — an administration's volumes, an editor's
    /// volumes, any future axis's drill. Hashable through the spec, whose identity is its
    /// `axisKey` (never the id array), matching the iOS `.volumeList` level.
    case axisList(VolumeListSpec)
    /// The in-Browse scope editor (#1051 B-3, design 3a), keyed by the scope's id —
    /// pushed in the detail column, never a new window (#824).
    case scopeEditor(UUID)
    /// One working corpus's document drill (#1051 B-4, R-3). Identity is the corpus id;
    /// the name rides along for display.
    case corpusDocuments(id: UUID, name: String)
    /// One archival collection's pushed detail (#1051 B-5) — the STRING id, re-looked-up
    /// via `CollectionAuthorityStore.record(id:)` (the record type is not Hashable, and
    /// the `.volume` case documents the same re-lookup contract).
    case collection(collectionId: String)
    /// One semantic cluster's document drill (#1051 B-7, R-3). Identity is the
    /// ARTIFACT's cluster id — valid only for the loaded generation, and this stack is
    /// in-memory state, never persisted; the label rides along for display.
    case clusterDocuments(id: Int, label: String)
    /// One layer's page on the Editors’ Annotations axis (the editors' annotations design, lane C),
    /// by the layer's id (`AnnotationLayer`), with the volume whose page opened it, if one did,
    /// to be marked in its drills.
    case annotationCategory(id: String, fromVolume: String?)
    /// A subseries's volumes, which a tag on a volume's page opens narrowed to the ones that share the tag, by the
    /// subseries's identifier. The window keeps the tags (`CorpusBrowserWindowView.tagFilters`), so the list is the one the
    /// subseries's sidebar row opens, and Back returns to the volume (L180).
    case subseriesVolumes(String)
}

// MARK: - CorpusSidebarItem

/// One sidebar selection in the corpus browser: a browse axis or a subseries (#1051 R-4).
///
/// The retype from the old `String?` subseries selection is what lets the ONE browser
/// window absorb the browse axes in its sidebar instead of minting per-axis singleton
/// windows (16 exist; each adds an un-suppressible Window-menu entry — the #824 cleanup's
/// regression class). Each axis session adds a case to the BROWSE section; the
/// `.onChange` path-reset and the `pendingVolumePush` deferral carry over unchanged.
///
/// Version history:
///   1.0 — #1051 B-1: initial implementation (`.allVolumes` is the first axis)
enum CorpusSidebarItem: Hashable {
    /// The All Volumes catalogue (#1051 A-1/A-2).
    case allVolumes
    /// The Administrations index (#1051 A-3).
    case administrations
    /// The Editors index (#1051 A-4).
    case editors
    /// The Archives axis (#1051 A-9).
    case archives
    /// The Semantic Clusters axis (#1051 A-8, B-7).
    case clusters
    /// The Editors’ Annotations axis (the editors' annotations design, lane C).
    case annotations
    /// The My Scopes level (#1051 A-5).
    case myScopes
    /// The Working Corpora level (#1051 A-6).
    case workingCorpora
    /// One subseries, keyed by its identifier string (the pre-#1051 selection).
    case subseries(String)
}

/// Standalone macOS window listing all FRUS subseries and their volumes.
///
/// Uses a `NavigationSplitView`: subseries in the sidebar, volumes in the detail column.
/// The detail column hosts a `NavigationStack` (`detailPath`), so selecting a volume — and
/// then a section within it — **pushes** progressively deeper views that each fill the
/// resizable window, rather than opening a stack of progressively smaller fixed-size sheets.
/// People, Subjects and the per-volume connection graph open in their own windows
/// (`frus.people`, `frus.subjects`, `frus.crossReferenceGraph`) — no sheets remain here.
///
/// ## Sidebar controls
/// *People* and *Subjects* are rows under *Browse*, each with a small arrow that says it opens a window. Two buttons on the
/// *Subseries* heading change that list, the only one they change (row L196, the owner's answer 1031):
/// - **Sort**: toggle between newest-first (descending) and oldest-first (ascending)
/// - **Filter**: hide subseries that have no volumes downloaded to this device
///
/// People, the sort and the filter were in the toolbar until then, where the sidebar's first width, 170 points, has no room for
/// them: they stood behind the » at the far end of the window. A wider first width would reach a new reader alone, since a
/// saved one outlives it.
///
/// Version history:
///   1.0 — initial implementation
///   1.1 — sort and filter sidebar controls; volume-structure sheet with in-app
///          download/indexing; `CorpusVolumeDocumentListView` replaced by
///          `CorpusVolumeDetailView` + `CorpusSectionDocumentView`
///   1.2 — Session 87: People toolbar button opens `PersonIndexView` sheet
///   1.3 — Session 170: volume/section drill-down became a resizable detail-column
///          `NavigationStack` (`CorpusNavValue`) instead of nested fixed-size sheets
///   1.4 — Session 2026-07-04 (macOS UI audit gap 12): consumes the
///          `AppState.pendingBrowseVolume` hand-off (Cross-Volume Provenance rows) —
///          selects the volume's subseries and pushes the volume onto the detail path
///   1.5 — Session 2026-07-04 (macOS UI audit B5): the People toolbar button opens the
///          frus.people window instead of a `PersonIndexView` sheet (which stacked the
///          person-detail sheet on top of itself)
///   1.6 — #1051 B-1 (R-4): the sidebar selection retypes from `String?` to
///          `CorpusSidebarItem?` and gains a BROWSE section — All Volumes (the shared
///          `VolumeCatalogueView`) is the first axis, with later sessions adding theirs.
///          The `.onChange` path-reset, the `pendingVolumePush` deferral, and the
///          `.macCorpusBrowser` hand-off consumption survive the retype (the named
///          regression surface). `SubseriesVolumeListView` is promoted out of `private`
///          with a display-title parameter, adopting the unified `VolumeRowLabel` (R-1) —
///          the first shared row between the two hand-written twin browsers (#777)
///   1.7 — #1051 B-2: the BROWSE section gains Administrations and Editors (the shared
///          index views, mounted at the detail root); their drills push the new
///          `CorpusNavValue.axisList` case, hosted by `MacAxisVolumeListView` over the
///          promoted list's caption/accessory/note slots
///   1.8 — #1051 B-4: YOUR SETS gains Working Corpora; a corpus's document drill pushes
///          `CorpusNavValue.corpusDocuments` (the shared R-3 degraded-row surface), with
///          indexed rows routing to this browser's document host
///   1.9 — #1051 B-5: BROWSE gains Archives (sibling lenses — provenance-type doors and
///          the shipped `CollectionBrowserView` through its `onSelect` seam); a
///          collection pushes `CorpusNavValue.collection` hosting the shared
///          `CollectionDetailView` with its citing-volume rows routed in place
///   1.10 — A3c (#1701): the "Working on:" bar moves from a top inset on the whole split
///          view, drawn over the sidebar's Browse header and a pushed volume's header line,
///          to the head of each view in the detail column's stack (`WorkingOnBarAbove`)
///   1.11 — 2026-10-22 (found walking #1766): a volume hand-off that changes the subseries
///          opens the volume's page whatever the browser shows. Its push waits until the split
///          view's own pop of the detail stack is done (`DetailStackRootPresence`); pushed from
///          the selection observer, it showed the new subseries' list and no page
///   1.12 — 2026-11-06: the editors' annotations design, lane C — BROWSE gains Editors’
///          Annotations (`AnnotationsIndexView`); a layer pushes `CorpusNavValue.annotationCategory`
///          (`AnnotationCategoryView`), whose drills push the R-1 list in place
///   1.13 — 2026-11-06: lane D — the axis's matrix cells push their era's list, and the window
///          consumes `AppState.pendingBrowseAnnotationLayer` (`consumePendingAnnotationLayer`): the
///          People and Person Analytics windows' "Volumes that tag people" select the axis and push
///          the page once the split view shows it, as a volume hand-off waits for its subseries
///   1.14 — 2026-11-15: #1918 (L18, HCD-4 with MAC-12) — with Show downloaded only on and nothing downloaded, the
///          Subseries section says so, with Download Volumes… and Show All Volumes, where it stood empty
///   1.15 — L79: consumes `AppState.pendingBrowseCluster` (`consumePendingBrowseCluster`): the semantic map's card
///          selects the Semantic Clusters axis and pushes its document's cluster once the split view shows it
///   1.16 — L132 (#2230): the Subseries counts, Show downloaded only and the All Volumes catalogue's marks read
///          `AppState.isVolumeDownloaded(_:)` and `AppState.isVolumeIndexed(_:)`, so they follow a volume
///          downloaded, indexed or removed in another window
///   1.17 — L162 (the owner's answer 738): a volume's page stays when the catalogue lets the volume go, as it does
///          one added from the reader's own file and then removed, and says so (`CorpusVolumePage`); it went blank
///   1.18 — L180 (the owner's answer 762): a volume's page lists the volume's tags, and one opens the volume's subseries
///          narrowed to the volumes that share it (`CorpusNavValue.subseriesVolumes`), as on iPhone and iPad. Each
///          subseries's list has their *Filter by Tag* above it
///   1.19 — L186 (#2421): Show downloaded only has a filter's picture (`DownloadedFilter`), where it had a download's; and
///          the sidebar's three buttons have names, where the toolbar's » menu listed them blank
///   1.20 — 2026-12-29 (row L188): consumes `AppState.pendingBrowseArchives` (`consumePendingBrowseArchives`), Archival
///          Analytics' Flows opening a central file's page on the Archives axis
///   1.21 — 2026-12-30 (row L196, the owner's answer 1031): *People* and *Subjects* are rows of the sidebar, and the sort and the
///          filter stand on the *Subseries* heading; the toolbar's three buttons are gone. The Document menu's Back and Forward
///          move through this window's pages (`WindowPages`, #2423)
struct CorpusBrowserWindowView: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openWindow) private var openWindow
    /// Opens the Settings window, for an empty Subseries section's Download Volumes… (HCD-4).
    @Environment(\.openSettings) private var openSettings

    @State private var selection: CorpusSidebarItem? = nil
    @State private var searchText: String = ""
    @State private var sortDescending: Bool = true
    @State private var filterDownloaded: Bool = false
    /// The tags each subseries is narrowed by, by the rule iPhone and iPad's Browse has (L180). They last until the app
    /// quits: a closed window keeps its state, and opens again where it was.
    @State private var tagFilters = SubseriesTagFilters()
    /// Drill-down path for the detail column: volume → section → deeper section. Owned by
    /// the window so it survives detail re-renders and is shared by every pushed level.
    @State private var detailPath: [CorpusNavValue] = []
    /// The pages that Back has left, for Forward (row L196, #2423). Another choice in the sidebar empties the path, which is no
    /// step back, so it starts these over too.
    @State private var pages = WindowPages<CorpusNavValue>()
    /// The volume a hand-off opens in another subseries, until its page is pushed (see
    /// `consumePendingVolume`). The push waits for the split view, which pops the detail
    /// stack to its root after the sidebar's selection changes: a path set before AppKit shows
    /// the new selection's root is lost (see the `.onChange(of: selection)` observer).
    @State private var pendingVolumePush: String? = nil
    /// The layer whose page a hand-off opens on the Editors’ Annotations axis, until the page is
    /// pushed (`consumePendingAnnotationLayer`): it waits for the split view as a volume does.
    @State private var pendingLayerPush: String? = nil
    /// The cluster whose page a hand-off opens on the Semantic Clusters axis, until the page is pushed
    /// (`consumePendingBrowseCluster`, row L79): it waits for the split view as a layer's page does.
    @State private var pendingClusterPush: BrowseClusterTarget? = nil
    /// The central file whose page a hand-off opens on the Archives axis, until the page is pushed
    /// (`consumePendingBrowseArchives`, row L188): it waits for the split view as a cluster's page does.
    @State private var pendingArchivesPush: VolumeListSpec? = nil
    /// Which selection's root the detail stack shows, as AppKit has it: how the deferred push
    /// knows that the split view has finished with a change of subseries
    /// (`DetailStackRootPresence`).
    @State private var stackRoot = DetailStackRootPresence()

    private var allEntries: [VolumeManifestEntry] {
        // #777: the catalogue plus anything side-loaded. This expression and its iOS twin in
        // `BrowserViewModel.allVolumes` were written independently and drifted identically —
        // both now read the one property, so a third surface cannot re-introduce the gap.
        appState.manifestStore.browsableEntries
    }

    private var subseries: [String] {
        var seen = Set<String>()
        var all = allEntries.compactMap { e in
            seen.insert(e.subseries).inserted ? e.subseries : nil
        }
        if filterDownloaded {
            // L132 (#2230): asked through AppState, so the list is drawn again when a volume's file
            // arrives or goes in any window.
            all = all.filter { sub in
                allEntries.filter { $0.subseries == sub }
                    .contains { appState.isVolumeDownloaded($0.volumeId) }
            }
        }
        return all.sorted {
            let a = Int(String($0.prefix(4))) ?? 0
            let b = Int(String($1.prefix(4))) ?? 0
            return sortDescending ? a > b : a < b
        }
    }

    private func volumes(for sub: String) -> [VolumeManifestEntry] {
        allEntries.filter { $0.subseries == sub }
    }

    /// The Document menu's Back and Forward for this window (row L196, #2423).
    private var historyCommands: WindowHistoryCommands {
        WindowHistoryCommands(of: "frus.corpusBrowser",
                              canGoBack: !detailPath.isEmpty, goBack: { pages.goBack(on: &detailPath) },
                              canGoForward: !pages.ahead.isEmpty, goForward: { pages.goForward(on: &detailPath) })
    }

    /// What the sidebar's sort button does when it's pressed: its tooltip, and its name for VoiceOver.
    private var sortName: String {
        sortDescending
            ? String(localized: "corpus.sidebar.sort.oldest.help", defaultValue: "Sort oldest first")
            : String(localized: "corpus.sidebar.sort.newest.help", defaultValue: "Sort newest first")
    }

    /// What the sidebar's downloaded-only filter does when it's pressed: its tooltip, and its name for VoiceOver.
    private var downloadedFilterName: String {
        filterDownloaded
            ? String(localized: "corpus.sidebar.filter.all.help", defaultValue: "Show all subseries")
            : String(localized: "corpus.sidebar.filter.downloaded.help", defaultValue: "Show downloaded only")
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                // The BROWSE axes (#1051 R-4). Each axis session appends its row here;
                // the section exists so the one window absorbs them all — never a new
                // singleton Window scene (#824).
                Section(String(localized: "corpus.sidebar.browse", defaultValue: "Browse")) {
                    Label(String(localized: "browser.catalogue.title", defaultValue: "All Volumes"),
                          systemImage: "books.vertical")
                        .tag(CorpusSidebarItem.allVolumes)
                    Label(String(localized: "browser.administrations.title",
                                 defaultValue: "Administrations"),
                          systemImage: "building.columns")
                        .tag(CorpusSidebarItem.administrations)
                    Label(String(localized: "browser.editors.title", defaultValue: "Editors"),
                          systemImage: "person.text.rectangle")
                        .tag(CorpusSidebarItem.editors)
                    windowRow(String(localized: "people.window.title", defaultValue: "People"), systemImage: "person.2",
                              help: String(localized: "corpus.sidebar.people.help",
                                           defaultValue: "Open the People window, with the people named in the volumes you’ve indexed"),
                              action: openPeople)
                    windowRow(String(localized: "subjects.window.title", defaultValue: "Subjects"), systemImage: "tag",
                              help: String(localized: "corpus.sidebar.subjects.help",
                                           defaultValue: "Open the Subjects window, with the subjects found across the whole series"),
                              action: openSubjects)
                    Label(String(localized: "browser.archives.title", defaultValue: "Archives"),
                          systemImage: "archivebox")
                        .tag(CorpusSidebarItem.archives)
                    Label(String(localized: "browser.clusters.title", defaultValue: "Clusters"),
                          systemImage: SemanticGlyph.clusters)
                        .tag(CorpusSidebarItem.clusters)
                    // Two lines where one will not do: at the sidebar's 170 pt the name is 122 pt
                    // of about 110 and truncated to "Editors’ Annotat…" (the check copy, 2026-11-06),
                    // and a reader's saved column width outlives any change to the ideal width.
                    Label {
                        Text(VolumeAnnotationsPresentation.title)
                            .lineLimit(2)
                    } icon: {
                        Image(systemName: "pencil.line")
                    }
                    .tag(CorpusSidebarItem.annotations)
                }
                Section(String(localized: "corpus.sidebar.yourSets", defaultValue: "Your sets")) {
                    Label(String(localized: "browser.scopes.title", defaultValue: "My Scopes"),
                          systemImage: "square.stack.3d.up")
                        .tag(CorpusSidebarItem.myScopes)
                    Label(String(localized: "browser.corpora.title", defaultValue: "Working Corpora"),
                          systemImage: "tray.full")
                        .tag(CorpusSidebarItem.workingCorpora)
                }
                Section {
                    // The review's MAC-12, with HCD-4: the downloaded-only filter over a library with nothing
                    // downloaded left this section empty, with no word of why.
                    // Once the download manager can say what is downloaded: before it boots, nothing reads as downloaded.
                    if filterDownloaded, subseries.isEmpty, appState.downloadManager != nil {
                        emptyDownloadedSubseriesRow
                    }
                    ForEach(subseries, id: \.self) { sub in
                        subseriesRow(sub).tag(CorpusSidebarItem.subseries(sub))
                    }
                } header: {
                    subseriesHeading
                }
            }.measuresLastRows()
            .listStyle(.sidebar)
            .navigationTitle("Corpus Browser")
            .navigationSplitViewColumnWidth(min: 150, ideal: 170)
        } detail: {
            NavigationStack(path: $detailPath) {
                Group {
                    switch selection {
                    case .allVolumes?:
                        catalogueView
                    case .administrations?:
                        AdministrationIndexView(
                            index: appState.administrationProfilesStore.index,
                            onSelect: { spec in detailPath.append(.axisList(spec)) }
                        )
                    case .editors?:
                        EditorIndexView(
                            entries: allEntries,
                            onSelect: { spec in detailPath.append(.axisList(spec)) }
                        )
                    case .archives?:
                        ArchivesIndexView(
                            entries: allEntries,
                            onSelectCategory: { spec in detailPath.append(.axisList(spec)) },
                            onSelectCollection: { record in
                                detailPath.append(.collection(collectionId: record.id))
                            }
                        )
                    case .clusters?:
                        ClustersIndexView(onSelectCluster: { id, label in
                            detailPath.append(.clusterDocuments(id: id, label: label))
                        })
                    case .annotations?:
                        AnnotationsIndexView(
                            index: VolumeAnnotationsStore.shared,
                            onSelect: { layer in
                                detailPath.append(.annotationCategory(id: layer.rawValue, fromVolume: nil))
                            },
                            onSelectEra: { spec in detailPath.append(.axisList(spec)) })
                    case .myScopes?:
                        ScopeIndexView(
                            manifestIds: Set(allEntries.map(\.volumeId)),
                            onOpen: { spec in detailPath.append(.axisList(spec)) },
                            onEdit: { id in detailPath.append(.scopeEditor(id)) }
                        )
                    case .workingCorpora?:
                        CorporaIndexView(onOpen: { id, name in
                            detailPath.append(.corpusDocuments(id: id, name: name))
                        })
                    case .subseries(let sub)?:
                        volumeList(for: sub, search: $searchText)
                    case nil:
                        ContentUnavailableView(
                            String(localized: "corpus.detail.empty.title",
                                   defaultValue: "Select from the Sidebar"),
                            systemImage: "books.vertical",
                            description: Text(String(
                                localized: "corpus.detail.empty.detail",
                                defaultValue: "Choose a browse axis or a subseries from the sidebar."))
                        )
                    }
                }
                // #1701: the "Working on:" bar heads every view the detail column's stack shows,
                // the root here and each pushed view below, as the Search window sets it in its
                // column. On the whole split view it was drawn over both columns' first rows, and
                // outside the stack the Mac's pushed views cover it.
                .modifier(WorkingOnBarAbove())
                // A new reporter for each selection, in the stack's root: it enters the window when
                // AppKit shows that selection's root, and leaves it while a view is pushed over it
                // (`DetailStackRootPresence`).
                .background(
                    DetailStackRootReporter(presence: stackRoot, selection: selection)
                        .id(selection)
                        .accessibilityHidden(true)
                )
                .navigationDestination(for: CorpusNavValue.self) { value in
                    Group {
                        switch value {
                        case .volume(let volumeId):
                            CorpusVolumePage(volumeId: volumeId,
                                             listed: allEntries.first(where: { $0.volumeId == volumeId }),
                                             path: $detailPath,
                                             onChooseTag: narrow(to:by:))
                        case .section(let volumeId, let section):
                            CorpusSectionDocumentView(volumeId: volumeId, opened: section, path: $detailPath)
                        case .axisList(let spec):
                            MacAxisVolumeListView(spec: spec, path: $detailPath)
                        case .scopeEditor(let id):
                            ScopeEditorView(scopeId: id, onDone: {
                                if case .scopeEditor = detailPath.last {
                                    detailPath.removeLast()
                                    // The reader is done with the editor, so Forward doesn't open it again (row L196).
                                    pages.startOver(at: detailPath)
                                }
                            })
                        case .corpusDocuments(let id, _):
                            // Indexed rows route to this browser's document host — the
                            // browser window stays open beside the opened document
                            // (`CorpusSectionDocumentView`'s precedent).
                            CorpusDocumentsView(corpusId: id, onOpenDocument: { entry in
                                appState.openDocument(entry, from: .tool(.corpusBrowser),
                                                      using: openWindow)
                            })
                        case .clusterDocuments(let id, let label):
                            // #1051 B-7: indexed rows route to this browser's document host
                            // (the `.corpusDocuments` precedent); "See on map" rides the
                            // Handoff into the singleton Semantic Analytics window and
                            // fronts it — `openWindow(value:)` has no macOS scene for this
                            // request type (the ResearchRailView-documented mistake).
                            ClusterDocumentsView(
                                clusterId: id,
                                label: label,
                                onOpenDocument: { entry in
                                    appState.openDocument(entry, from: .tool(.corpusBrowser),
                                                          using: openWindow)
                                },
                                onSeeMap: { request in
                                    appState.openSemanticMap(request, from: nil)
                                    openWindow.fronting(id: "frus.semanticAnalytics")
                                })
                        case .collection(let collectionId):
                            // #1051 B-5: the shared detail, push-hosted, with citing-volume
                            // rows routed IN PLACE so the axis back-stack survives. The
                            // NAID/catalog-link trust gate stays inside the shared detail.
                            if let record = CollectionAuthorityStore.shared?.record(id: collectionId) {
                                CollectionDetailView(record: record, onOpenVolumeInPlace: { volumeId in
                                    detailPath.append(.volume(volumeId: volumeId))
                                })
                            } else {
                                ContentUnavailableView(
                                    String(localized: "browser.archives.collection.unavailable.title",
                                           defaultValue: "Collection Unavailable"),
                                    systemImage: "archivebox",
                                    description: Text(String(
                                        localized: "browser.archives.collection.unavailable.detail",
                                        defaultValue: "The app can’t find this collection. Its name may have changed in an update, so look for it under Collections."))
                                )
                            }
                        case .annotationCategory(let id, let fromVolume):
                            // A layer's page: its drills push the R-1 list in place, as every axis
                            // here does; People opens its window, as the sidebar's row does, and
                            // Archives is the sidebar's own axis.
                            if let layer = AnnotationLayer(rawValue: id) {
                                AnnotationCategoryView(
                                    layer: layer,
                                    index: VolumeAnnotationsStore.shared,
                                    fromVolumeId: fromVolume,
                                    onDrill: { spec in detailPath.append(.axisList(spec)) },
                                    onOpenLink: { link in
                                        switch link {
                                        case .people:
                                            openPeople()
                                        case .archives:
                                            selection = .archives
                                        }
                                    })
                            }
                        case .subseriesVolumes(let sub):
                            // Its own search field, so that it opens on every volume that has the tag, whatever was
                            // typed over the sidebar's list.
                            volumeList(for: sub, search: nil)
                        }
                    }
                    .modifier(WorkingOnBarAbove())
                }
            }
        }
        // Switching the sidebar selection returns to the detail root (avoids a stale pushed
        // volume). The retype to `CorpusSidebarItem` (#1051 R-4) keeps this observer's
        // semantics exactly: ANY selection change resets, axis rows included.
        //
        // The split view resets it too, later. A change of the sidebar List's selection makes
        // SwiftUI pop the detail column's stack to its root (`popAllForSelectionChange`, in an
        // update after this observer has run), and the stack reads no change of its path until
        // AppKit has put the new selection's root in the window. A path set before then is lost:
        // popped again (SwiftUI writes `[]` back) or never read (the binding holds the volume
        // while the stack shows the list). So a hand-off's volume (`consumePendingVolume`) is
        // pushed once the new root is in the window (`DetailStackRootPresence`). Pushed here, as
        // it was until 2026-10-22, it was lost every time a volume had been pushed (macOS
        // 27.0.1, in the check copy), and in a copy of this split view with only a list showing
        // as well. No fixed wait will do: in that copy 100 ms was still too early when the new
        // list took 350 ms to draw.
        .onChange(of: selection) { _, _ in
            detailPath = []
            pages.startOver()
            // A layer's page waits for the axis's root as a volume's waits for its subseries'.
            if pendingLayerPush != nil {
                if selection == .annotations {
                    stackRoot.onceShowing(.annotations) { pushPendingLayer() }
                } else {
                    pendingLayerPush = nil    // another row was chosen before the page was pushed
                }
            }
            // A cluster's page waits for the Semantic Clusters axis's root in the same way (L79).
            if pendingClusterPush != nil {
                if selection == .clusters {
                    stackRoot.onceShowing(.clusters) { pushPendingCluster() }
                } else {
                    pendingClusterPush = nil    // another row was chosen before the page was pushed
                }
            }
            // A central file's page waits for the Archives axis's root in the same way (L188).
            if pendingArchivesPush != nil {
                if selection == .archives {
                    stackRoot.onceShowing(.archives) { pushPendingArchives() }
                } else {
                    pendingArchivesPush = nil    // another row was chosen before the page was pushed
                }
            }
            guard let volumeId = pendingVolumePush else { return }
            guard let target = selection, target == subseriesSelection(ofVolume: volumeId) else {
                pendingVolumePush = nil    // another row was chosen before the page was pushed
                return
            }
            stackRoot.onceShowing(target) { pushPendingVolume() }
        }
        // Consume a volume hand-off (Cross-Volume Provenance rows, UI audit gap 12):
        // `.task` covers a window freshly created by the hand-off (`.onChange` misses
        // a value that was already set), `.onChange` covers one already open —
        // mirroring MacSearchWindowView's pendingSearch pattern.
        .task {
            consumePendingVolume()
            consumePendingAnnotationLayer()
            consumePendingBrowseCluster()
            consumePendingBrowseArchives()
            // Warm the lazy volume-subject-profiles decode off the main thread while
            // the user is at the subseries/volume lists (see BrowserView's twin note).
            Task.detached(priority: .utility) { _ = VolumeSubjectProfilesStore.shared }
        }
        .onChange(of: appState.pendingBrowseVolume) { _, volumeId in
            guard volumeId != nil else { return }
            consumePendingVolume()
        }
        .onChange(of: appState.pendingBrowseAnnotationLayer) { _, handoff in
            guard handoff != nil else { return }
            consumePendingAnnotationLayer()
        }
        .onChange(of: appState.pendingBrowseCluster) { _, handoff in
            guard handoff != nil else { return }
            consumePendingBrowseCluster()
        }
        .onChange(of: appState.pendingBrowseArchives) { _, handoff in
            guard handoff != nil else { return }
            consumePendingBrowseArchives()
        }
        // Row L196: Document ▸ Back and Forward act on the window in front. The path is followed here and not in the menu, since
        // the toolbar's ‹ changes it too.
        .onChange(of: detailPath) { _, path in pages.follow(path) }
        .focusedSceneValue(\.windowHistory, historyCommands as WindowHistoryCommands?)
        .frame(minWidth: 540, minHeight: 440)
    }

    // MARK: - The sidebar's rows and buttons

    /// The heading over the subseries, with the two buttons that change them: the order and the downloaded-only filter (row L196,
    /// the owner's answer 1031).
    ///
    /// A list on the Mac makes its heading one element for VoiceOver. Left to itself, SwiftUI reads the first button's name as
    /// the end of the heading's, so the heading keeps its own name here and offers the two as its actions, in their order on the
    /// screen (measured on macOS 27.3: the system lists them the other way round from how they're given).
    private var subseriesHeading: some View {
        let name = String(localized: "corpus.sidebar.subseries", defaultValue: "Subseries")
        return HStack(spacing: 0) {
            Text(name)
            Spacer(minLength: 4)
            headingButton(sortName, systemImage: sortDescending ? "arrow.down" : "arrow.up") { sortDescending.toggle() }
            headingButton(downloadedFilterName, systemImage: DownloadedFilter.symbol(isOn: filterDownloaded)) {
                filterDownloaded.toggle()
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(name)
        .accessibilityAddTraits(.isHeader)
        .accessibilityActions {
            Button(downloadedFilterName) { filterDownloaded.toggle() }
            Button(sortName) { sortDescending.toggle() }
        }
    }

    /// A row of the sidebar that opens a window of its own, which the small arrow at its end says (row L196, the owner's answer
    /// 1031). A button and no choice of the list's: the page beside the list stays as it is. The list draws its symbol as it
    /// draws the others', in the accent color, and gray in a window that isn't in front.
    ///
    /// - Parameters:
    ///   - name: The window's name.
    ///   - systemImage: The row's symbol, the one an iPad's Browse has for the same page.
    ///   - help: What it opens, at the pointer and for VoiceOver.
    ///   - action: Opens the window.
    private func windowRow(_ name: String, systemImage: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Label(name, systemImage: systemImage)
                Spacer(minLength: 4)
                Image(systemName: "arrow.up.forward.square")
                    .imageScale(.small)
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .selectionDisabled()
        .help(help)
    }

    /// One of the two buttons on the *Subseries* heading, by its symbol, with its name at the pointer.
    private func headingButton(_ name: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(name, systemImage: systemImage)
                .labelStyle(.iconOnly)
                // The symbols are 12 to 16 points wide; this is what a click finds.
                .frame(width: 22, height: 19)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .help(name)
    }

    /// Opens People, which is a window (`frus.people`), so that it can be read beside a document. It takes this browser's
    /// provenance, so that its *Find all mentions* lands where the browser's own documents open.
    private func openPeople() {
        appState.bindTool(.people, to: appState.provenance(of: .corpusBrowser))
        openWindow.fronting(id: "frus.people")
    }

    /// Opens Subjects, a window as People is, with this browser's provenance too.
    private func openSubjects() {
        appState.bindTool(.subjects, to: appState.provenance(of: .corpusBrowser))
        openWindow.fronting(id: "frus.subjects")
    }

    /// Applies (and clears) `AppState.pendingBrowseAnnotationLayer`: selects the Editors’ Annotations
    /// axis in the sidebar and pushes the layer's page, waiting for the split view as
    /// `consumePendingVolume` does when the selection has to change.
    private func consumePendingAnnotationLayer() {
        guard let handoff = appState.pendingBrowseAnnotationLayer, handoff.target == .macCorpusBrowser,
              AnnotationLayer(rawValue: handoff.payload) != nil else { return }
        appState.pendingBrowseAnnotationLayer = nil
        if selection != .annotations {
            pendingLayerPush = handoff.payload
            selection = .annotations
        } else if pendingLayerPush != nil {
            // An earlier hand-off's push is still waiting for the split view: it opens this one.
            pendingLayerPush = handoff.payload
        } else {
            detailPath = [.annotationCategory(id: handoff.payload, fromVolume: nil)]
        }
        #if DEBUG
        print("[CorpusBrowserWindowView] pendingBrowseAnnotationLayer consumed: \(handoff.payload)")
        #endif
    }

    /// Pushes the hand-off's layer page once the split view shows the axis (see the selection
    /// observer), unless another row has been chosen since.
    /// Applies (and clears) `AppState.pendingBrowseCluster` (row L79): selects the Semantic Clusters
    /// axis in the sidebar and pushes the cluster's page, waiting for the split view as
    /// `consumePendingAnnotationLayer` does a layer's.
    private func consumePendingBrowseCluster() {
        guard let handoff = appState.pendingBrowseCluster, handoff.target == .macCorpusBrowser else { return }
        appState.pendingBrowseCluster = nil
        if selection != .clusters {
            pendingClusterPush = handoff.payload
            selection = .clusters
        } else if pendingClusterPush != nil {
            // An earlier hand-off's push is still waiting for the split view: it opens this one.
            pendingClusterPush = handoff.payload
        } else {
            detailPath = [.clusterDocuments(id: handoff.payload.id, label: handoff.payload.label)]
        }
        #if DEBUG
        print("[CorpusBrowserWindowView] pendingBrowseCluster consumed: \(handoff.payload.id)")
        #endif
    }

    /// Pushes the hand-off's cluster page once the split view shows the axis, unless another row has
    /// been chosen since.
    private func pushPendingCluster() {
        guard let cluster = pendingClusterPush else { return }
        pendingClusterPush = nil
        guard selection == .clusters else { return }
        detailPath = [.clusterDocuments(id: cluster.id, label: cluster.label)]
    }

    /// Applies (and clears) `AppState.pendingBrowseArchives` (row L188): selects the Archives axis in the sidebar and pushes a
    /// central file's page, waiting for the split view as `consumePendingBrowseCluster` does.
    private func consumePendingBrowseArchives() {
        guard let handoff = appState.pendingBrowseArchives, handoff.target == .macCorpusBrowser else { return }
        appState.pendingBrowseArchives = nil
        if selection != .archives {
            pendingArchivesPush = handoff.payload
            selection = .archives
        } else if pendingArchivesPush != nil {
            // An earlier hand-off's push is still waiting for the split view: it opens this one.
            pendingArchivesPush = handoff.payload
        } else {
            detailPath = [.axisList(handoff.payload)]
        }
        #if DEBUG
        print("[CorpusBrowserWindowView] pendingBrowseArchives consumed: \(handoff.payload.axisKey)")
        #endif
    }

    /// Pushes the hand-off's page once the split view shows the axis, unless another row has been chosen since.
    private func pushPendingArchives() {
        guard let page = pendingArchivesPush else { return }
        pendingArchivesPush = nil
        guard selection == .archives else { return }
        detailPath = [.axisList(page)]
    }

    private func pushPendingLayer() {
        guard let id = pendingLayerPush else { return }
        pendingLayerPush = nil
        guard selection == .annotations else { return }
        detailPath = [.annotationCategory(id: id, fromVolume: nil)]
    }

    /// Applies (and clears) `AppState.pendingBrowseVolume`: selects the volume's
    /// subseries in the sidebar and pushes the volume onto the detail path. When the
    /// subseries selection has to change, the push waits in `pendingVolumePush` until the
    /// split view has popped the detail stack for the new selection (see the selection
    /// observer); within the selected subseries it replaces the path at once.
    private func consumePendingVolume() {
        // #338 step 4: the field is now a scene-addressed Handoff. This singleton window is the sole
        // macOS target (`.macCorpusBrowser`), so the target-check always matches here; the clear is
        // still deferred until the volume entry is resolved (unchanged retry-if-not-found behaviour).
        guard let handoff = appState.pendingBrowseVolume, handoff.target == .macCorpusBrowser else { return }
        let volumeId = handoff.payload
        guard let entry = allEntries.first(where: { $0.volumeId == volumeId }) else { return }
        appState.pendingBrowseVolume = nil
        if selection != .subseries(entry.subseries) {
            pendingVolumePush = volumeId
            selection = .subseries(entry.subseries)
        } else if pendingVolumePush != nil {
            // An earlier hand-off's push is still waiting for the split view: it opens this one.
            pendingVolumePush = volumeId
        } else {
            detailPath = [.volume(volumeId: volumeId)]
        }
        #if DEBUG
        print("[CorpusBrowserWindowView] pendingBrowseVolume consumed: \(volumeId)")
        #endif
    }

    /// Pushes the hand-off's volume once the split view has popped the detail stack for its
    /// subseries (see the selection observer), unless another row has been chosen since.
    private func pushPendingVolume() {
        guard let volumeId = pendingVolumePush else { return }
        pendingVolumePush = nil
        guard selection == subseriesSelection(ofVolume: volumeId) else { return }
        detailPath = [.volume(volumeId: volumeId)]
    }

    /// The sidebar row of the subseries that holds `volumeId`, or nil for a volume the browser
    /// does not list.
    private func subseriesSelection(ofVolume volumeId: String) -> CorpusSidebarItem? {
        allEntries.first { $0.volumeId == volumeId }.map { .subseries($0.subseries) }
    }

    /// The Subseries section's word while Show downloaded only leaves it empty (MAC-12, with HCD-4): the library's
    /// state in `EmptyLibraryNotice`'s words, with its two ways on, sized for a sidebar row. It carries no tag, so it
    /// is not a selection.
    private var emptyDownloadedSubseriesRow: some View {
        let reason: EmptyLibraryNotice.Reason = appState.downloadQueue.isEmpty ? .noVolumes : .preparing
        return VStack(alignment: .leading, spacing: 6) {
            Text(EmptyLibraryNotice.title(for: reason))
                .font(.callout.weight(.medium))
            Text(EmptyLibraryNotice.detail(for: reason, in: .browse))
                .font(.caption)
                .foregroundStyle(.secondary)
            if reason == .noVolumes {
                Button(String(localized: "library.empty.download", defaultValue: "Download Volumes…")) {
                    appState.pendingSettingsPaneRaw = SettingsPane.volumesStorage.rawValue
                    openSettings()
                }
                .buttonStyle(.link)
            }
            Button(String(localized: "library.empty.showAll", defaultValue: "Show All Volumes")) {
                filterDownloaded = false
            }
            .buttonStyle(.link)
        }
        // A sidebar row draws each Text on one line and cuts the rest off ("No volumes on this M…", L18's walk). A
        // vertical `fixedSize` did not lift that; `lineLimit(nil)` on the row does.
        .lineLimit(nil)
        .padding(.vertical, 4)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("library.empty")
    }

    private func subseriesRow(_ sub: String) -> some View {
        let vols = volumes(for: sub)
        // L132 (#2230): "27/27 downloaded" went on reading 27 after a removal in Settings, since the
        // disk was asked directly and nothing the row read changed.
        let dlCount = vols.filter { appState.isVolumeDownloaded($0.volumeId) }.count
        return HStack {
            VStack(alignment: .leading, spacing: 1) {
                Text(sub).font(.system(size: 13))
                // #1374: 40 of the 107 subseries hold one volume, which read "1 volumes". Both
                // branches are Strings now, so the first is keyed rather than left a bare literal.
                Text(dlCount > 0
                     ? String(localized: "browser.mac.subseries.downloaded",
                              defaultValue: "\(dlCount)/\(vols.count) downloaded")
                     : CountCopy.volumes(vols.count))
                    .font(.system(size: 10))
                    .foregroundStyle(dlCount > 0 ? Color.secondary : Color.secondary.opacity(0.5))
            }
            Spacer()
            Button {
                appState.openWordCloud(.subseries(subseriesId: sub), from: nil)   // #338: macOS singleton window
                appState.bindTool(.wordCloud, to: appState.provenance(of: .corpusBrowser))
                openWindow.fronting(id: "frus.wordcloud")            // #334: open directly, not via MainWindowView's observer
            } label: {
                Image(systemName: WordCloudGlyph.symbol)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.borderless)
            .help(String(localized: "corpus.subseries.wordCloudButton.help",
                         defaultValue: "Word cloud for this subseries"))
            .accessibilityLabel(
                String(localized: "corpus.subseries.wordCloudButton.a11y",
                       defaultValue: "Word cloud for \(sub)")
            )
        }
        .contextMenu {
            Button {
                appState.openWordCloud(.subseries(subseriesId: sub), from: nil)   // #338: macOS singleton window
                appState.bindTool(.wordCloud, to: appState.provenance(of: .corpusBrowser))
                openWindow.fronting(id: "frus.wordcloud")            // #334
            } label: {
                Label { Text(String(localized: "corpus.subseries.wordCloud", defaultValue: "Word Cloud")) }
                    icon: { Image(systemName: WordCloudGlyph.symbol) }
            }
        }
    }

    /// A subseries's volumes: the list its sidebar row opens, whose search the window keeps, and the one a tag on a
    /// volume's page opens, which keeps its own.
    private func volumeList(for subseries: String, search: Binding<String>?) -> some View {
        MacSubseriesVolumesView(subseries: subseries, entries: allEntries, tagFilters: $tagFilters,
                                path: $detailPath, search: search)
    }

    /// Narrows a volume's subseries by one of the volume's tags, and shows it over the volume's page, so that Back returns
    /// there. iPhone and iPad's `BrowserViewModel.activateTagFilter` pops to the subseries where the reader came by it;
    /// here that would take Back's volume away.
    private func narrow(to volume: VolumeManifestEntry, by slug: String) {
        tagFilters.choose(slug, on: volume)
        detailPath.append(.subseriesVolumes(volume.subseries))
        #if DEBUG
        print("[CorpusBrowserWindowView] Tag \(slug) of \(volume.volumeId) narrows \(volume.subseries)")
        #endif
    }

    /// The All Volumes catalogue at the detail root (#1051 A-1/A-2) — the shared
    /// `VolumeCatalogueView`, wired to this window's stores; rows push the existing
    /// string-keyed `.volume` case.
    private var catalogueView: some View {
        VolumeCatalogueView(
            entries: allEntries,
            documentCount: { [appState] id in appState.documentCount(ofVolume: id) },
            status: { [appState] id in
                VolumeCatalogueStatus(
                    isDownloaded: appState.isVolumeDownloaded(id),
                    isIndexed: appState.isVolumeIndexed(id),
                    isDownloading: appState.downloadQueue.contains(id)
                )
            },
            onSelect: { entry in
                detailPath.append(.volume(volumeId: entry.volumeId))
                #if DEBUG
                print("[CorpusBrowserWindowView] Catalogue → volume \(entry.volumeId)")
                #endif
            },
            onEditScope: { id in
                detailPath.append(.scopeEditor(id))
            }
        )
    }
}

// MARK: - WorkingOnBarAbove

/// Heads a view in the Corpus Browser's detail column with the "Working on:" bar (#1701).
///
/// A top `.safeAreaInset` on a `NavigationSplitView` does not move its columns: each keeps its
/// own safe area under the toolbar, so the inset is drawn over the first rows of both. In the
/// Corpus Browser that hid the sidebar's Browse header and a pushed volume's header line, which
/// sat at the same height with the bar showing as without it. Stacked above the column's whole
/// `NavigationStack` instead, the bar showed over the stack's root and was covered by every view
/// pushed onto it, which on the Mac takes the column's full height. So it goes where #486 put
/// iOS's: inside the stack, on the root view and on each pushed view. All three measured in the
/// Mac check copy on 2026-10-16.
///
/// The content fills the column below the bar. Without that, a root view that does not, such as
/// the empty column's placeholder, was centred in the column with the bar just above it, halfway
/// down. `WorkingOnBanner` draws nothing when no project with a question is active, so the stack
/// is then the content alone.
///
/// Version history:
///   1.0 — A3c (#1701): initial implementation
private struct WorkingOnBarAbove: ViewModifier {
    func body(content: Content) -> some View {
        VStack(spacing: 0) {
            WorkingOnBanner()
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

// MARK: - DetailStackRootPresence

/// Which selection's root the Corpus Browser's detail stack shows, as AppKit has it, so that a
/// hand-off's push can wait until the split view has finished with a change of subseries.
///
/// After the sidebar's selection changes, the split view pops the detail stack to its root, and
/// the stack reads no change of its path until AppKit has put the new selection's root in the
/// window. On the Mac a `NavigationStack` keeps only its top view in the window, so with a view
/// pushed that happens after the pop, when the root's view comes back; with only a list showing,
/// when the new list is in place. A path set before then is lost. `DetailStackRootReporter`,
/// re-created in the root for each selection, reports each move into and out of the window.
///
/// Measured on macOS 27.0.1 in a copy of this split view: every push made after the new root's
/// view had entered the window was read (74 hand-offs), and a push 24 ms before it was not (a
/// volume had been pushed); with only a list showing, a push 32 ms after the selection change
/// was not read, and in another run the new root's view arrived 45 ms after it.
///
/// Version history:
///   1.0 — 2026-10-22: initial implementation
@MainActor
private final class DetailStackRootPresence {
    /// The selection whose root view is in the window now, if any.
    private(set) var showing: CorpusSidebarItem?
    /// The selection a waiting action needs on screen, and the action.
    private var waiting: (selection: CorpusSidebarItem, action: @MainActor () -> Void)?

    /// Runs `action` on a later turn of the main queue, once `selection`'s root view is in the
    /// window: on the next turn if it is there now, otherwise after it arrives. A later call
    /// replaces an action still waiting. Never at once, since a path set in the update that
    /// changed the sidebar's selection is popped with it.
    func onceShowing(_ selection: CorpusSidebarItem, _ action: @escaping @MainActor () -> Void) {
        if showing == selection {
            waiting = nil
            DispatchQueue.main.async { action() }
        } else {
            waiting = (selection, action)
        }
    }

    /// Records a move of `selection`'s root view into or out of the window.
    func rootMoved(_ selection: CorpusSidebarItem?, inWindow: Bool) {
        if inWindow {
            showing = selection
            guard let waiting, waiting.selection == selection else { return }
            self.waiting = nil
            // Not inside AppKit's view move, which runs within SwiftUI's update of the window.
            DispatchQueue.main.async { waiting.action() }
        } else if showing == selection {
            showing = nil
        }
    }
}

// MARK: - DetailStackRootReporter

/// An empty AppKit view that tells a `DetailStackRootPresence` each time it moves into or out of
/// the window. Placed in the root of the Corpus Browser's detail stack with the selection as its
/// identity, so that each selection's root has a reporter of its own, it moves with the root.
///
/// Version history:
///   1.0 — 2026-10-22: initial implementation
private struct DetailStackRootReporter: NSViewRepresentable {
    /// The record its moves update.
    let presence: DetailStackRootPresence
    /// The selection whose root it is placed in.
    let selection: CorpusSidebarItem?

    func makeNSView(context: Context) -> ReportingView {
        let view = ReportingView()
        view.presence = presence
        view.selection = selection
        return view
    }

    func updateNSView(_ nsView: ReportingView, context: Context) {
        nsView.presence = presence
        nsView.selection = selection
    }

    /// The view that reports its moves; it draws nothing and takes no clicks.
    final class ReportingView: NSView {
        /// The record its moves update; set by the representable.
        var presence: DetailStackRootPresence?
        /// The selection whose root it is in; set by the representable.
        var selection: CorpusSidebarItem?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            presence?.rootMoved(selection, inWindow: window != nil)
        }

        /// Never participates in hit testing; interaction stays with SwiftUI.
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
    }
}

// MARK: - SubseriesVolumeListView

/// Volume list for an arbitrary entry set in the corpus browser's detail column — a
/// subseries today, any axis's list from B-2 on — with per-volume cross-reference graph
/// access.
///
/// Each volume row has a small graph button that opens the Cross-Reference Graph
/// *window* (`frus.crossReferenceGraph`) in its volume-connections stage, pre-selected
/// to that volume — corpus-wide edges, not restricted to the subseries — so the user
/// can see every volume that cross-references the chosen volume regardless of which
/// subseries it belongs to, while this browser stays open beside it.
///
/// Version history:
///   1.0 — extracted from `CorpusBrowserWindowView`
///   1.1 — Session 75: added subseries-scoped `VolumeConnectionGraphView` toolbar toggle
///   1.2 — Session 75: subseries filter removed; per-volume graph button replaces toolbar
///          toggle; volume detail and graph sheets unified under a single `SheetContent` enum
///   1.3 — Session 2026-07-03: volume titles wrap to their full value (three-line clip removed)
///   1.4 — Session 2026-07-04 (macOS UI audit B6): the graph button routes to the
///          frus.crossReferenceGraph window via the `pendingVolumeGraph` hand-off
///          instead of presenting `VolumeConnectionGraphView` in a local sheet — the
///          graph is browsable content, and the window precedent already existed
///   1.5 — #1051 B-1 (R-1): promoted out of `private` with a display-title parameter
///          (its list contract already took an arbitrary entry array — the `subseries:`
///          name was the only subseries-specific thing left); adopts the unified
///          `VolumeRowLabel`, ending the hand-rolled twin row (#777); gains the R-1
///          caption and trailing-accessory slots the axis lists arrive with
///   1.6 — L132 (#2230): a row's marks and its VoiceOver value read `AppState.isVolumeDownloaded(_:)` and
///          `AppState.isVolumeIndexed(_:)`, so they follow a volume downloaded, indexed or removed in another
///          window
///   1.7 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
///   1.8 — L180: a subseries's list has *Filter by Tag* above it (`tags`), and says how many volumes its tags let through.
///          A list whose search or tags let none through says so, where it stood empty
struct SubseriesVolumeListView: View {
    /// The navigation title — a subseries string today, an axis entity's name from B-2 on.
    let title: String
    let filteredVolumes: [VolumeManifestEntry]

    @Binding var searchText: String
    /// The window's detail-column drill-down path; tapping a volume pushes onto it.
    @Binding var path: [CorpusNavValue]

    /// The R-1 coverage-caption slot, rendered above the rows. Every counting axis owes one.
    var caption: String? = nil
    /// The R-1 per-row trailing accessory slot (e.g. an administration's "N docs / N.N%").
    var accessory: (@MainActor (VolumeManifestEntry) -> String?)? = nil
    /// The R-1 per-row amber attention-note slot (the administration axis's
    /// "Also under Eisenhower" dual-membership disclosure, #1051 B-2).
    var note: (@MainActor (VolumeManifestEntry) -> String?)? = nil
    /// The tags a subseries's list is narrowed by, in the bar above it; `nil` for an axis's list, which has none (L180).
    var tags: SubseriesTagChoice? = nil

    @Environment(AppState.self) private var appState
    @Environment(\.openWindow) private var openWindow
    @Environment(\.modelContext) private var modelContext

    /// The 3c capture prompt's working name (#1051 B-3).
    @State private var captureName = ""
    @State private var showingCapturePrompt = false

    /// Whether a tag narrows the list.
    private var isTagged: Bool { !(tags?.chosen().isEmpty ?? true) }

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            if let tags {
                SubseriesTagFilterBar(choice: tags)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                Divider()
            }
            volumeRows
        }
        .searchable(text: $searchText, prompt: "Search volumes…")
        .navigationTitle(title)
        .toolbar {
            // #1051 B-3 (3c): whole-slice capture on every R-1 list — subseries and axis
            // drills alike; name pre-filled from the list's identity.
            ToolbarItem(placement: .automatic) {
                Button {
                    captureName = CountCopy.phrase(filteredVolumes.count,
                                                   one: String(localized: "browser.scopes.capture.prefill.one",
                                                               defaultValue: "%2$@ (%1$@ volume)"),
                                                   many: String(localized: "browser.scopes.capture.prefill.many",
                                                                defaultValue: "%2$@ (%1$@ volumes)"),
                                                   then: [title])
                    showingCapturePrompt = true
                } label: {
                    Label(String(localized: "browser.scopes.capture", defaultValue: "Save as Scope…"),
                          systemImage: "plus.square.on.square")
                }
                .help(String(localized: "browser.scopes.capture.help",
                             defaultValue: "Save this list’s volumes as a custom scope"))
            }
        }
        .alert(String(localized: "browser.scopes.capture.title", defaultValue: "Save as Scope"),
               isPresented: $showingCapturePrompt) {
            TextField(String(localized: "browser.scopes.capture.name", defaultValue: "Scope name"),
                      text: $captureName)
            Button(String(localized: "browser.scopes.capture.save", defaultValue: "Save")) {
                _ = ScopeAxis.create(named: captureName,
                                     volumeIds: filteredVolumes.map(\.volumeId),
                                     in: modelContext)
            }
            Button(String(localized: "browser.scopes.capture.cancel", defaultValue: "Cancel"),
                   role: .cancel) {}
        } message: {
            Text(String(localized: "browser.scopes.capture.detail",
                        defaultValue: "The scope keeps this list’s volumes; the axis’s ordering and counts stay here."))
        }
    }

    // MARK: - The list

    private var volumeRows: some View {
        List {
            if let caption {
                Section {
                    Text(caption)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Section {
                ForEach(filteredVolumes) { vol in
                    volumeRow(vol)
                }
            } header: {
                if isTagged, !filteredVolumes.isEmpty {
                    Text(SubseriesVolumesHeader.text(count: filteredVolumes.count))
                }
            }
        }.measuresLastRows()
        .listStyle(.inset)
        .overlay {
            // Only where the reader narrowed the list: an empty scope's list is empty on its own account.
            if filteredVolumes.isEmpty, isTagged || !searchText.isEmpty {
                ContentUnavailableView(SubseriesVolumesHeader.text(count: 0), systemImage: "books.vertical",
                                       description: Text(EmptySubseriesReason.noMatch.sentence))
            }
        }
    }

    // MARK: - Volume Row

    private func volumeRow(_ vol: VolumeManifestEntry) -> some View {
        HStack(spacing: 8) {
            // Primary navigation is a Button, not a whole-row `.onTapGesture` (which is
            // invisible to VoiceOver and unreachable by keyboard). The two accessory actions
            // stay as separate trailing buttons; `CorpusVolumeDetailView`'s rows already use
            // this Button(.plain) pattern.
            Button {
                path.append(.volume(volumeId: vol.volumeId))
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        // R-1: the unified row, shared with the iOS lists — one badge
                        // vocabulary on both platforms instead of the hand-written twin
                        // this row used to be (#777).
                        VolumeRowLabel(
                            volume: vol,
                            isDownloaded: appState.isVolumeDownloaded(vol.volumeId),
                            isIndexed: appState.isVolumeIndexed(vol.volumeId),
                            isDownloading: appState.downloadQueue.contains(vol.volumeId),
                            documentCount: appState.documentCount(ofVolume: vol.volumeId),
                            showsVolumeId: true
                        )
                        if let accessory, let text = accessory(vol) {
                            Text(text)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    if let note, let text = note(vol) {
                        Text(text)
                            .font(.caption2)
                            .foregroundStyle(FRUSTheme.warningText)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "corpus.volume.row.a11y",
                                       defaultValue: "Volume \(vol.volumeId), \(vol.displayTitle)"))
            // The explicit label above replaces the content-derived one, which would
            // otherwise have carried the status badges — restate them as the value so
            // VoiceOver still reports download/index state.
            .accessibilityValue(volumeStatusA11yValue(vol))
            .accessibilityHint(String(localized: "corpus.volume.row.hint",
                                      defaultValue: "Opens the volume’s contents"))
            Button {
                appState.openWordCloud(.volume(volumeId: vol.volumeId), from: nil)   // #338: macOS singleton window
                appState.bindTool(.wordCloud, to: appState.provenance(of: .corpusBrowser))
                openWindow.fronting(id: "frus.wordcloud")            // #334: open directly, not via MainWindowView's observer
            } label: {
                Image(systemName: WordCloudGlyph.symbol)
                    .font(.system(size: 11))
            }
            .buttonStyle(.bordered)
            .controlSize(.mini)
            .help(String(localized: "corpus.volume.wordCloudButton.help",
                         defaultValue: "Word cloud for this volume"))
            .accessibilityLabel(
                String(localized: "corpus.volume.wordCloudButton.a11y",
                       defaultValue: "Word cloud for \(vol.volumeId)")
            )
            Button {
                // B6: hand the volume to the graph window's volume-connections stage
                // (a window, so this list stays open while exploring the graph). The
                // window consumes and clears pendingVolumeGraph. The graph inherits
                // this browser's provenance (transitive bind).
                appState.pendingVolumeGraph = vol.volumeId
                appState.bindTool(.graph, to: appState.provenance(of: .corpusBrowser))
                // A VOLUME graph has no document to key a window on, so it opens the one window that
                // belongs to none, by that window's value: a second volume's graph brings it forward
                // (#2211). By the group's id alone it was one more window, behind the first.
                openWindow(value: GraphWindowRequest.noDocument)
            } label: {
                Image(systemName: "point.3.connected.trianglepath.dotted")
                    .font(.system(size: 11))
            }
            .buttonStyle(.bordered)
            .controlSize(.mini)
            .help(String(localized: "corpus.volume.graphButton.help",
                         defaultValue: "Cross-reference graph for this volume"))
            .accessibilityLabel(
                String(localized: "corpus.volume.graphButton.a11y",
                       defaultValue: "Cross-reference graph for \(vol.volumeId)")
            )
        }
        .padding(.vertical, 2)
        .contextMenu {
            // #1051 B-3 (3b): the scope items lead, then the volume's own actions.
            VolumeScopeMenuItems(volumeId: vol.volumeId) { id in
                path.append(.scopeEditor(id))
            }
            Divider()
            Button {
                appState.openWordCloud(.volume(volumeId: vol.volumeId), from: nil)   // #338: macOS singleton window
                appState.bindTool(.wordCloud, to: appState.provenance(of: .corpusBrowser))
                openWindow.fronting(id: "frus.wordcloud")            // #334
            } label: {
                Label { Text(String(localized: "corpus.volume.wordCloud", defaultValue: "Word Cloud")) }
                    icon: { Image(systemName: WordCloudGlyph.symbol) }
            }
        }
    }

    /// The download/index state of a volume as a VoiceOver value string, mirroring the
    /// row's visual status badges (which live inside the navigation Button's label and are
    /// therefore replaced by its explicit `accessibilityLabel`). Empty when the volume is
    /// not downloaded and not downloading.
    private func volumeStatusA11yValue(_ vol: VolumeManifestEntry) -> String {
        if appState.isVolumeDownloaded(vol.volumeId) {
            if appState.isVolumeIndexed(vol.volumeId) {
                return String(localized: "corpus.volume.row.status.downloadedIndexed",
                              defaultValue: "Downloaded and indexed")
            }
            return String(localized: "corpus.volume.row.status.downloaded",
                          defaultValue: "Downloaded")
        }
        if appState.downloadQueue.contains(vol.volumeId) {
            return String(localized: "corpus.volume.row.status.downloading",
                          defaultValue: "Downloading")
        }
        return ""
    }
}

// MARK: - MacSubseriesVolumesView

/// One subseries's volumes in the Corpus Browser, narrowed by the tags chosen for it and by the list's search field: what
/// the subseries's sidebar row opens, and what a tag on a volume's page opens over that page (L180).
///
/// Version history:
///   1.0 — L180: moved out of `CorpusBrowserWindowView.volumeList(for:)`, with the tags
private struct MacSubseriesVolumesView: View {
    /// The subseries's identifier.
    let subseries: String
    /// Every volume the browser lists.
    let entries: [VolumeManifestEntry]
    /// The window's tags.
    @Binding var tagFilters: SubseriesTagFilters
    /// The window's detail-column path; a volume pushes onto it.
    @Binding var path: [CorpusNavValue]
    /// The window's search, or `nil` to keep one here.
    let search: Binding<String>?

    @Environment(AppState.self) private var appState
    /// The search, where the window passes none.
    @State private var ownSearch = ""

    var body: some View {
        let query = (search ?? $ownSearch).wrappedValue
        let volumes = tagFilters.volumes(in: subseries, of: entries)
        SubseriesVolumeListView(
            title: subseries,
            filteredVolumes: query.isEmpty ? volumes : volumes.filter {
                $0.titleMatchText.localizedCaseInsensitiveContains(query) ||
                $0.volumeId.localizedCaseInsensitiveContains(query)
            },
            searchText: search ?? $ownSearch,
            path: $path,
            tags: SubseriesTagChoice(filters: $tagFilters, subseries: subseries, volumes: entries,
                                     tagStore: appState.volumeLevelTagStore)
        )
    }
}

// MARK: - MacAxisVolumeListView

/// The macOS host for an axis's R-1 drill (`CorpusNavValue.axisList`, #1051 B-2): resolves
/// the spec's ids against the manifest **in the spec's own order** (the R-1 contract — an
/// administration hands over document-count order, an editor publication order, and the
/// list never re-sorts), and mounts the promoted `SubseriesVolumeListView` with the spec's
/// caption, accessory, and note slots.
///
/// Owns its search state — the window's `searchText` belongs to the subseries lists, and
/// sharing it would leak a query between unrelated levels.
///
/// Version history:
///   1.0 — #1051 B-2: initial implementation
private struct MacAxisVolumeListView: View {
    let spec: VolumeListSpec
    /// The window's detail-column path; tapping a volume pushes onto it.
    @Binding var path: [CorpusNavValue]

    @Environment(AppState.self) private var appState
    @State private var searchText = ""

    var body: some View {
        // Caller order preserved; ids the manifest cannot resolve are skipped, never
        // invented — then the local search narrows without re-sorting.
        let entries = spec.volumeIds.compactMap { appState.manifestStore.entry(forVolumeId: $0) }
        let filtered = searchText.isEmpty ? entries : entries.filter {
            $0.titleMatchText.localizedCaseInsensitiveContains(searchText) ||
            $0.volumeId.localizedCaseInsensitiveContains(searchText)
        }
        SubseriesVolumeListView(
            title: spec.title,
            filteredVolumes: filtered,
            searchText: $searchText,
            path: $path,
            caption: spec.caption,
            accessory: { spec.accessories[$0.volumeId] },
            note: { spec.notes[$0.volumeId] }
        )
    }
}

// `BoundedTitleHeader` — the height-bounded full-title header used by the corpus-browser
// detail columns below — now lives in its own file, `App/BoundedTitleHeader.swift`
// (extracted Session 1 / #238 so it is reusable and Dynamic-Type-aware).

// MARK: - BoundedTagsBlock

/// A volume's tags on the Mac: a disclosure titled "Tags", with how many the volume has, over the tags as chips under
/// *People*, *Places* and *Topics*, bounded in height as Top subjects below it is (`BoundedSubjectsBlock`). Folded until the
/// reader opens it, and then as they left it, for the next volume too, on this Mac (``VolumeSectionFolds``).
///
/// The chips wrap, where Top subjects' rows scroll sideways: `frus1977-80v02` has 140 places, and half of all volumes have 35
/// tags or more, too many for a row that a mouse has to scroll sideways.
///
/// Version history:
///   1.0 — L180 (the owner's answer 762): initial implementation
private struct BoundedTagsBlock: View {
    /// The volume's tags, by category.
    let groups: [VolumeTagGroup]
    /// The most the column gives the chips, under their own cap (``VolumeColumnRoom``).
    let room: CGFloat
    /// Shows the volume's subseries narrowed by a tag.
    let onChoose: (_ slug: String) -> Void

    /// The tallest the chips may grow before they scroll. Not Top subjects' 180: every volume with tags has people and
    /// places, whose lines stand 29 points apart, and with the people on one line 180 ended between two lines of places,
    /// with nothing to show that more follow. 192 ends within a line, under *Places* and under *Topics*.
    @ScaledMetric(relativeTo: .caption) private var maxHeight: CGFloat = 192

    /// The chips' natural height at the current column width, measured live.
    @State private var naturalHeight: CGFloat = 0

    /// Whether the reader has opened the block.
    @AppStorage(VolumeSectionFolds.tagsKey) private var isExpanded = false

    /// The most the chips may take before they scroll.
    private var cap: CGFloat { min(maxHeight, room) }

    var body: some View {
        // An explicit height, as Top subjects' chips and Editors’ Annotations' rows have: the Mac's `DisclosureGroup` lays
        // its content out at its ideal size.
        DisclosureGroup(isExpanded: $isExpanded) {
            ScrollView(.vertical) {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(groups) { group in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(group.category.displayName)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .textCase(.uppercase)
                                .accessibilityAddTraits(.isHeader)
                            FlowLayout(spacing: 6) {
                                ForEach(group.tags) { tag in
                                    VolumeTagChip(tag: tag) { onChoose(tag.slug) }
                                }
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { naturalHeight = $0 }
            }
            // Hugs a few tags and caps many. Starts at 0 before the first measurement, as the blocks beside it do.
            .frame(height: min(naturalHeight, cap))
            .scrollDisabled(naturalHeight <= cap)
            // A short column's cap can fall between two lines of chips, where nothing else shows that more follow.
            .scrollIndicatorsFlash(onAppear: true)
        } label: {
            VolumeColumnFoldTitle(title: VolumeSectionFolds.tagsTitle,
                                  detail: VolumeSectionFolds.tags(groups.reduce(0) { $0 + $1.tags.count }),
                                  identifier: "volume.tags.header")
                .togglesDisclosure($isExpanded)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }
}

// MARK: - BoundedSubjectsBlock

/// The macOS host for `VolumeSubjectsChips`: a disclosure titled "Top subjects", with how many
/// subjects the volume has, over the chips, bounded in height so the block can never crowd the
/// phase content out of `CorpusVolumeDetailView`'s **non-scrolling** column (the same geometry class
/// `BoundedTitleHeader` exists for — 101 volumes' profiles span 8–9 category groups
/// and three span 10, up to ~540 pt tall unbounded, against the window's minimum height of 440 pt;
/// its minimum width is 540 pt, `MacCorpusBrowserWindow`'s frame).
///
/// Collapsed until the reader opens it, and then as they left it, for the next volume too, on this
/// Mac (L78, #2121), as Editors’ Annotations below it is: the two describe the volume, and folded
/// they give their room to its structure (``VolumeSectionFolds``).
///
/// Open, it mirrors `BoundedTitleHeader`: the chips' natural height is measured live; the
/// block hugs short profiles exactly and caps tall ones at a Dynamic-Type-scaled
/// maximum, beyond which it scrolls internally.
///
/// Version history:
///   1.0 — Session 9 review: bounds the Top-subjects block (unbounded, it crushed
///          the structure list / Download button for many-category volumes)
///   1.1 — 2026-11-15: #1905 (L15) — the subject data's caption is drawn below the capped scroll
///          view, not inside it, where a profile taller than the cap hid it until scrolled to
///   1.2 — L78 (#2121): a disclosure, collapsed until opened and remembered, whose title says how
///          many subjects the volume has; the cap is the chips' alone, the title above it
///   1.3 — L94 (B1 and B2 of the owner's Mac sitting of 2026-12-03): the 440 pt the note names is the
///          window's minimum height; the caption wraps whole, by the column's layout priority
///   1.4 — L180: in a short column the chips take no more than the share the column gives them (`room`)
private struct BoundedSubjectsBlock: View {
    /// The volume whose subject profile is shown.
    let volume: VolumeManifestEntry

    /// The most the column gives the chips, under their own cap (``VolumeColumnRoom``).
    let room: CGFloat

    /// The tallest the chips may grow before they scroll internally. Scaled with the
    /// user's text-size setting (relative to `.caption`, the chips' text style).
    @ScaledMetric(relativeTo: .caption) private var maxHeight: CGFloat = 180

    /// The chips' natural height at the current column width, measured live.
    @State private var naturalHeight: CGFloat = 0

    /// Whether the reader has opened the block: collapsed until they do, then as they left it, for
    /// the next volume too, on this Mac (L78, #2121).
    @AppStorage(VolumeSectionFolds.subjectsKey) private var isExpanded = false

    /// The most the chips may take before they scroll.
    private var cap: CGFloat { min(maxHeight, room) }

    var body: some View {
        // The caption is drawn outside the cap (#1905): inside it, a profile taller than the cap hid
        // it below the groups until the reader scrolled the block (measured on frus1961-63v01). And
        // outside the disclosure, while it is open (L78): the disclosure would lay it out at its
        // ideal size, as a fixed-size caption is.
        // Never `.fixedSize(horizontal: false, vertical: true)` on it: this column does not scroll,
        // and a caption that may not compress gave the window a minimum height of the caption
        // wrapped at no width, which left the whole volume page blank (the check copy,
        // 2026-11-15). It wraps at the column's width and may shorten only where the column is
        // short: the column gives the title and this block the first call on its height (L94, B2;
        // `CorpusVolumeDetailView`'s layout priority), where its share left the caption one line
        // with the structure list below it holding room to spare.
        VStack(alignment: .leading, spacing: 6) {
            // The chips in a `ScrollView` of explicit height, as Editors’ Annotations' rows are: the
            // Mac's `DisclosureGroup` lays its content out at its ideal size, so a flexible height
            // inside it would take its whole cap.
            DisclosureGroup(isExpanded: $isExpanded) {
                ScrollView(.vertical) {
                    VolumeSubjectsChips(volume: volume, showsCaption: false)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { naturalHeight = $0 }
                }
                // Hug short profiles (height == natural), cap tall ones (scrolls internally).
                // Starts at 0 before the first measurement — briefly collapsed is harmless,
                // a greedy height would reintroduce the overflow this guards against.
                .frame(height: min(naturalHeight, cap))
                .scrollDisabled(naturalHeight <= cap)
            } label: {
                VolumeColumnFoldTitle(
                    title: String(localized: "corpus.volume.subjects.header", defaultValue: "Top subjects"),
                    detail: VolumeSectionFolds.subjects(
                        VolumeSectionFolds.subjectCount(forVolumeId: volume.volumeId)),
                    identifier: "volume.subjects.header")
                    .togglesDisclosure($isExpanded)
            }
            // Below the cap and outside the disclosure, as the note above the stack says.
            if isExpanded {
                Text(SubjectDataCaption.text)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }
}

// MARK: - CorpusVolumePage

/// A volume's page as the window's path holds it, by the volume's id (L162, the owner's answer 738).
///
/// The page draws the volume's catalogue entry, and the catalogue lets go of a volume added from the reader's own file
/// as the volume is removed. The page keeps the entry it was opened with, so that it can say what has happened to the
/// volume; until L162 there was then nothing to draw, and the column went blank.
///
/// Version history:
///   1.0 — L162 (the owner's answer 738): initial implementation
private struct CorpusVolumePage: View {
    let volumeId: String
    /// The volume's entry, while the catalogue lists it.
    let listed: VolumeManifestEntry?
    /// The window's detail-column path; opening a section pushes onto it.
    @Binding var path: [CorpusNavValue]
    /// Shows the volume's subseries narrowed by one of the volume's tags (L180).
    let onChooseTag: (_ volume: VolumeManifestEntry, _ slug: String) -> Void
    /// The last entry the catalogue gave, for the volume it was given for: the window can put another volume in the
    /// page's place.
    @State private var last: VolumeManifestEntry? = nil

    /// The entry the page draws.
    private var volume: VolumeManifestEntry? {
        listed ?? last.flatMap { $0.volumeId == volumeId ? $0 : nil }
    }

    var body: some View {
        Group {
            if let volume {
                CorpusVolumeDetailView(volume: volume, path: $path, onChooseTag: { onChooseTag(volume, $0) })
            }
        }
        .onChange(of: listed, initial: true) { _, entry in
            if let entry { last = entry }
        }
    }
}

// MARK: - CorpusVolumeRemovedView

/// ``VolumeRemovedCopy`` as the Mac's Corpus Browser draws it, on the page of a removed volume and on the page of one of
/// its sections: in the form of the page's Volume Not Downloaded, with no button (L162, the owner's answer 738).
///
/// Version history:
///   1.0 — L162 (the owner's answer 738): initial implementation
private struct CorpusVolumeRemovedView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: VolumeRemovedCopy.symbol)
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text(VolumeRemovedCopy.title)
                .font(.headline)
            Text(VolumeRemovedCopy.detail)
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 320)
        }
        .padding()
        .scrollingWhereShort()
    }
}

// MARK: - CorpusVolumeNotDownloadedView

/// The Corpus Browser's offer of a volume's download, Volume Not Downloaded, or the word that the last download failed,
/// with Retry. The volume's page draws it, and so does the page of one of its sections once the volume has gone (L162).
///
/// Version history:
///   1.0 — L162: moved out of `CorpusVolumeDetailView`, for `CorpusSectionDocumentView` to draw too, with a least height of
///         its own
///   1.1 — L180: gives way where the room is short, so that its button stays in the window
private struct CorpusVolumeNotDownloadedView: View {
    let volume: VolumeManifestEntry
    /// Asks for the volume's download, for the page that draws this.
    let requestDownload: () -> Void
    @Environment(AppState.self) private var appState

    /// The offer, at a spacing and with its symbol or without.
    private func offer(spacing: CGFloat, withSymbol: Bool) -> some View {
        VStack(spacing: spacing) {
            if withSymbol {
                Image(systemName: "arrow.down.circle")
                    .font(.system(size: 48))
                    .foregroundStyle(.secondary)
            }
            Text("Volume Not Downloaded")
                .font(.headline)
            // #1766: a page link brought the reader here, since no document on that page could be
            // named without the volume.
            if let followed = appState.followedPageLink, followed.volumeId == volume.volumeId,
               !followed.opensNothingInTheVolume {
                Text(followed.notice)
                    .font(.callout)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 320)
                // #2107 (L113): the page itself, on the site, without the download.
                FollowedPrintedPageButton(followed: followed)
            }
            if volume.sizeBytes > 0 {
                Text("Approx. \(Self.formattedMB(volume.sizeBytes))")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Text("Download this volume to browse its chapters, compilations, and documents.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 320)
            if let failure = appState.downloadFailures[volume.volumeId] {
                // L20 (#1920, HCD-3): the last download failed with its retries spent.
                DownloadFailureNotice(failure: failure) { requestDownload() }
                    .frame(maxWidth: 320)
            } else {
                Button(action: requestDownload) {
                    Label("Download Volume", systemImage: "arrow.down.circle")
                }
                .buttonStyle(.borderedProminent)
                .disabled(appState.downloadManager == nil)
            }
        }
    }

    var body: some View {
        // Centered where it has the room. Under an open block in a short window it hasn't: it ran up over the block above, and
        // its button out below the window (540 by 492 with Top subjects open, 2026-12-25). There it is drawn closer and
        // without its symbol, in the height the page keeps for it (`downloadOfferHeight`), so that the button shows. Under
        // open Editors’ Annotations and another block at that size, or with more to say, it scrolls (L180).
        ViewThatFits(in: .vertical) {
            offer(spacing: 16, withSymbol: true)
                .padding()
            offer(spacing: 8, withSymbol: false)
                .padding(8)
            ScrollView(.vertical) {
                offer(spacing: 8, withSymbol: false)
                    .padding(8)
                    .frame(maxWidth: .infinity)
            }
        }
        // `minHeight`, because the failed download's line may not compress: without it the window's least height is that
        // line wrapped at no width, some 890 points, and a shorter window drew an open chapter's title up under its
        // toolbar (the check copy, 2026-12-22). The volume's page has a floor of its own (`structureFloor`).
        .frame(maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
    }

    private static func formattedMB(_ bytes: Int) -> String {
        String(format: "%.0f MB", Double(bytes) / 1_000_000)
    }
}

// MARK: - CorpusVolumeDownloadingView

/// The Corpus Browser's word for a volume on its way, on the volume's page and on the page of one of its sections.
///
/// Version history:
///   1.0 — L162: moved out of `CorpusVolumeDetailView`, for `CorpusSectionDocumentView` to draw too
///   1.1 — L164: its second line is a caption, where it had been the palest gray, and both lines are localized
private struct CorpusVolumeDownloadingView: View {
    var body: some View {
        VStack(spacing: 12) {
            ProgressView()
            Text(String(localized: "corpus.volume.downloading", defaultValue: "Downloading…"))
                .font(.callout)
                .foregroundStyle(.secondary)
            Text(String(localized: "corpus.volume.downloading.detail",
                        defaultValue: "Indexing will begin automatically when the download completes."))
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
        .scrollingWhereShort()
    }
}

// MARK: - CorpusVolumeDetailView

/// A volume's structural overview (chapters, compilations), pushed into the corpus browser
/// window's resizable detail column.
///
/// ## Phase machine
/// ```
/// notDownloaded ──(Download)──► downloading
/// downloading ──(complete)──► indexing   [app auto-indexes after download]
/// notIndexed ──(Index Now)──► indexing
/// indexing ──(pipeline done)──► loadingStructure ──► ready
/// ready ──(tap section)──► pushes CorpusSectionDocumentView onto the detail path
/// ```
///
/// Download progress is inferred from `AppState.downloadQueue` transitions.
/// Indexing progress is read from `AppState.currentIndexingProgress`.
/// Both are `@Observable` properties so the view re-renders automatically.
///
/// Version history:
///   1.0 — Session 51: initial implementation
///   1.1 — Session 113: `DiscoveredMetadataRow` added to indexing phase view
///   1.2 — Session 115: `.interrupted` phase added; amber warning view with Re-index Now button
///   1.3 — Session 2026-06-09: `frontMatterTypes` + `extractFrontMatter` added; `structureView`
///          now splits sections into "Front Matter" and "Contents" headers, matching `VolumeView`
///   1.4 — Session 2026-07-03: full-title header above the phase content — the window
///          title truncates the long appended clauses older volume titles carry
///   1.5 — Session 2026-07-08: the full-title header is now `BoundedTitleHeader` (height
///          capped, scrolls when longer) — an unbounded `fixedSize` title overflowed the
///          non-scrolling column and blanked the volume's contents for long-titled volumes
///   1.6 — Session 1 / #238 hardening: `indexingView` is wrapped in a `ScrollView` so its
///          discovered-metadata row and context card can't be clipped at the window's
///          minimum height (`BoundedTitleHeader` now lives in `App/BoundedTitleHeader.swift`)
///   1.7 — Session 9: "Top subjects" block (bundled volume-subject profiles) above the
///          phase content, height-bounded via `BoundedSubjectsBlock`; `determinePhase`
///          re-keyed on the volume id (`.task(id:)`) — `consumePendingVolume` replaces
///          the path element in place, and the identity-stable view otherwise kept the
///          previous volume's structure under the new volume's header
///   1.8 — 2026-10-22: #1766 — the not-downloaded view names the page a page link was to when
///          the link opened this page (`AppState.followedPageLink`, `FollowedPageLink.notice`)
///   1.9 — 2026-11-06: the editors' annotations design, lane B — "Editors’ Annotations" below Top
///          subjects (`VolumeAnnotationsSection`, `.column`), collapsed until opened; the column
///          measures its height and the title's and subjects' so that, open, the block shares the
///          room below them with the phase content
///   1.10 — 2026-11-06: lane C — a row of Editors’ Annotations pushes its layer's page
///          (`CorpusNavValue.annotationCategory`), with this volume marked in its lists
///   1.11 — L20 (#1920, HCD-3): a download that failed with its retries spent returns the page from
///          "Downloading…", where it stayed for good, to the download prompt, which shows the failure
///          with Retry in Download Volume's place (`DownloadFailureNotice`), and VoiceOver hears it
///   1.12 — L78 (#2121): Top subjects is a disclosure too, collapsed until opened and remembered as
///          Editors’ Annotations is, and each title says how much its block holds; folded, the two
///          give their room to the phase content
///   1.13 — L94 (B2 of the owner's Mac sitting of 2026-12-03): the title and Top subjects take their
///          height first (`layoutPriority(1)`), so the subject caption wraps whole
///   1.14 — L113 (#2107): under the line a page link brought, a button opens the page on history.state.gov in the
///          in-app browser (`FollowedPrintedPageButton`), where the site has it, as on iOS
///   1.15 — L132 (#2230): follows what other windows do to its volume (`CorpusVolumePresence`,
///          `CorpusVolumePageFollow`). A removal there returns it to the download prompt; a download there
///          draws "Downloading…" and leads to the contents; a file put back and indexed there opens them; and
///          the banner over them follows the index, after the page's own download too. Download Volume opens
///          a volume whose file is already here, where it waited on "Downloading…" for good, and tells the
///          window, whose counts and marks then agree
///   1.16 — L162: reads its contents again when the index has taken an update in (#2312), where it went on
///          listing the file's before the update; and leaves "Downloading…" when the download is cancelled
///          (#2313), where it stayed until it was opened again. Says Volume Removed of a volume added from the
///          reader's own file (the owner's answer 738)
///   1.17 — L173 (the owner's answer 799): the banner says that the index would not open, where it said the volume
///          was not indexed
///   1.18 — 2026-12-23 (row L172, the owner's answer 857): keeps its own volume's card, where the next volume's took
///          its place if that one finished within the card's six seconds
///   1.19 — L180 (the owner's answer 762): "Tags" above Top subjects (`BoundedTagsBlock`), folded until opened and
///          remembered as the other two are. With three blocks the column shares its height between the open ones and the
///          contents (`VolumeColumnRoom`), and has a least height of its own, so that nothing pushes the title up
///   1.20 — 2026-12-29 (row L205): a volume published since the app was made says so under its title (`NewVolumeLine`)
///   1.21 — 2026-12-29 (row L211): so does one that has gained a chapter since, with *Update Volume* where this copy lacks it
///   1.22 — 2026-12-31 (row L210): an index that can't be read doesn't make its volume one that isn't indexed
private struct CorpusVolumeDetailView: View {
    let volume: VolumeManifestEntry
    /// The window's detail-column path; opening a section pushes onto it.
    @Binding var path: [CorpusNavValue]
    /// Shows the volume's subseries narrowed by one of the volume's tags (L180).
    let onChooseTag: (_ slug: String) -> Void
    @Environment(AppState.self) private var appState
    /// Mint tail for `AppState.openDocument` — when no document host is live, a
    /// prose-section open lands in a fresh standalone document window.
    @Environment(\.openWindow) private var openWindow

    enum Phase {
        case notDownloaded, downloading, indexing, loadingStructure
        case ready(VolumeStructure)
        /// What failed, in a reader's words, and what Retry does again.
        case error(String, retry: Attempt)
    }

    /// What the page was doing when it failed, for Retry (row L198, the owner's answer 978).
    enum Attempt {
        case indexing, readingContents

        /// The page's title when it failed. A volume that couldn't be indexed was open until then, so it isn't called one that
        /// wouldn't open (seen in row L198's look at the Mac).
        var failedTitle: String {
            switch self {
            case .indexing:
                String(localized: "corpus.volume.notIndexed.title", defaultValue: "Couldn’t Index This Volume")
            case .readingContents:
                String(localized: "corpus.volume.failed.title", defaultValue: "Couldn’t Open This Volume")
            }
        }
    }

    @State private var phase: Phase = .notDownloaded
    @State private var liveProgress: IndexingProgressUpdate? = nil
    /// The figures of this volume's own pass while its card is up, and `nil` otherwise. Held here since the app keeps
    /// one volume's at a time, and takes the next one's as soon as that one finishes (row L172).
    @State private var summary: VolumeMetadataDiscovered?
    /// Whether the downloaded volume has been indexed, and whether a prior indexing pass was
    /// interrupted. These drive a non-blocking status banner (#214): the structure itself is
    /// now browsable regardless, at parity with iOS, so indexing is offered — not required —
    /// to browse. Search / document text / connections still depend on the index.
    @State private var isVolumeIndexed = false
    @State private var isInterrupted = false
    /// The column's height, and that of the title, Tags and Top subjects above Editors’ Annotations,
    /// measured live: the annotations block shares what is left with the phase content.
    @State private var columnHeight: CGFloat = 0
    @State private var headerHeight: CGFloat = 0
    /// The title's own height, for what the open Tags and Top subjects may take below it (L180).
    @State private var titleHeight: CGFloat = 0
    /// Which of the three blocks are open, as each block keeps it, for the share of the column an open one takes (L180).
    @AppStorage(VolumeSectionFolds.tagsKey) private var tagsAreOpen = false
    @AppStorage(VolumeSectionFolds.subjectsKey) private var subjectsAreOpen = false
    @AppStorage(VolumeSectionFolds.annotationsKey) private var annotationsAreOpen = false
    /// A block's own title row with its padding and the line under it, open or folded.
    @ScaledMetric(relativeTo: .headline) private var blockTitleHeight: CGFloat = 41
    /// The caption under open subjects, with the space above it: its four lines at the column's least width.
    @ScaledMetric(relativeTo: .caption) private var captionHeight: CGFloat = 58
    /// The least an open block of chips shows: a heading and its first line of chips.
    @ScaledMetric(relativeTo: .caption) private var leastChipsHeight: CGFloat = 40
    /// The least open Editors’ Annotations takes for its rows, as that block has it.
    @ScaledMetric(relativeTo: .body) private var leastAnnotationsHeight: CGFloat = BoundedVolumeAnnotationsBlock.leastRowsHeight
    private let parser = FRUSDocumentParser()

    /// The least height the phase content keeps below the title and the open blocks (L94, B2): the structure list's
    /// section header and its first row. The title and Top subjects take their height first, so the subject caption
    /// shortens only where the column cannot give the list this much, at the window's least height.
    static let structureFloor: CGFloat = 60

    /// The height of the offer of the volume's download, drawn close: its two lines, its size and its button, with the
    /// space around them (`CorpusVolumeNotDownloadedView`).
    @ScaledMetric(relativeTo: .callout) private var downloadOfferHeight: CGFloat = 126

    /// What an open Tags or Top subjects leaves the phase content: the contents' first rows, or, while the volume isn't on
    /// the Mac, the whole offer of its download, whose button is what a reader came to that page for (L180).
    private var contentsFloor: CGFloat {
        if case .notDownloaded = phase { downloadOfferHeight } else { Self.structureFloor }
    }

    /// The most the open Tags and Top subjects may each take of the column (``VolumeColumnRoom``), under their own caps.
    ///
    /// - Parameters:
    ///   - blocks: How many of the three blocks the volume has.
    ///   - tags: Whether it has tags.
    ///   - annotations: Whether it has annotations.
    /// - Returns: The height.
    private func chipsCap(blocks: Int, tags: Bool, annotations: Bool) -> CGFloat {
        let openTags = tags && tagsAreOpen
        return VolumeColumnRoom.chipsCap(
            room: columnHeight - titleHeight - blockTitleHeight * CGFloat(blocks) - (subjectsAreOpen ? captionHeight : 0),
            openChips: (openTags ? 1 : 0) + (subjectsAreOpen ? 1 : 0),
            annotationsFloor: annotations && annotationsAreOpen ? leastAnnotationsHeight : nil,
            contentsFloor: contentsFloor,
            least: leastChipsHeight)
    }

    var body: some View {
        let tagGroups = appState.volumeLevelTagStore.tagGroups(of: volume)
        let hasSubjects = VolumeSubjectsChips.hasContent(forVolumeId: volume.volumeId)
        let hasAnnotations = VolumeAnnotationsPresentation.hasContent(forVolumeId: volume.volumeId)
        let cap = chipsCap(blocks: [!tagGroups.isEmpty, hasSubjects, hasAnnotations].count { $0 },
                           tags: !tagGroups.isEmpty, annotations: hasAnnotations)
        // Pushed into the browser window's resizable detail column (not a sheet), so the
        // structure list, and any section drilled into, inherit the window's size.
        // The full volume title heads the content — the window/navigation title truncates
        // the long appended clauses older volumes carry, so the complete value must be
        // readable (and selectable) in the content area. `BoundedTitleHeader` caps that
        // header's height so a paragraph-length title can't push the phase content
        // (structure list / download prompt) out of the non-scrolling column.
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                VStack(spacing: 0) {
                    BoundedTitleHeader(title: volume.displayTitle)
                    // Row L205: a volume the Office has published since the app was made says so, and what waits for an app
                    // update; and so does one it has added a chapter to, with the way to it (row L211). It's measured with the
                    // title, so the open blocks leave it its room.
                    if NewVolumeLine.isShown(for: volume.volumeId, in: appState) {
                        NewVolumeLine(volumeId: volume.volumeId)
                            .padding(.horizontal, 16)
                            .padding(.bottom, 10)
                    }
                    Divider()
                }
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { titleHeight = $0 }
                // Tags (L180): the Office's own, from the volume's header, bundled as the subjects are, and
                // above them as on iPhone and iPad. Keyed to the volume, as the annotations are, so that the
                // next volume's open at their first line.
                if !tagGroups.isEmpty {
                    BoundedTagsBlock(groups: tagGroups, room: cap, onChoose: onChooseTag)
                        .id(volume.volumeId)
                    Divider()
                }
                // Top subjects (Session 9): the volume's most characteristic subjects from the
                // bundled aggregate. Placed above the phase content so it shows regardless of
                // download/index state (the profiles are bundled, not index-derived). Collapsed until
                // the reader opens it, as Editors’ Annotations is (L78, #2121); its height, open or
                // folded, is measured with the title's, so the annotations' room follows it.
                if hasSubjects {
                    BoundedSubjectsBlock(volume: volume, room: cap)
                    Divider()
                }
            }
            // L94 (B2): the title, Tags and Top subjects take their height first, so the subject caption
            // wraps whole and the phase content's list takes what is left, down to its floor
            // (`structureFloor`). Without it the column's `VStack` shared its height out by each
            // part's flexibility, and the caption, the one part of the header that can shorten, was
            // cut to its first line, "Experimental subject data from the Office of the Historian, not
            // publi…", while the structure list below it had room to spare (the sitting, 540 × 900;
            // a harness of this column, 540 × 600 and 700). Its parts are capped
            // (`BoundedTitleHeader`, the chips' scroll views, by `VolumeColumnRoom` where the column is
            // short); no part is `fixedSize`, whose trap blanked the page.
            .layoutPriority(1)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { headerHeight = $0 }
            // Editors’ Annotations: bundled, so it shows in every phase, as Top subjects does;
            // collapsed until opened, since this column does not scroll, and open, sharing the room
            // below Top subjects with the phase content. Keyed to the volume, as the path element is
            // replaced in place.
            if hasAnnotations {
                VolumeAnnotationsSection(volumeId: volume.volumeId,
                                         host: .column(room: max(0, columnHeight - headerHeight)),
                                         onOpen: { layer in
                                             path.append(.annotationCategory(id: layer.rawValue,
                                                                             fromVolume: volume.volumeId))
                                         })
                    .id(volume.volumeId)
                Divider()
            }
            // L94 (B2): where the column is short, the window at its least height with Top subjects
            // open, the caption gives way before the volume's structure does, which keeps a row.
            phaseContent
                .frame(minHeight: Self.structureFloor)
        }
            // The whole column, whatever the phase, so that its measured height is the column's. `minHeight`, because a
            // frame without one passes its content's least height on: with two blocks open at the window's least height the
            // column asked for 458 points of its 440, and the title stood 9 points up, under the toolbar (L180).
            .frame(maxWidth: .infinity, minHeight: 0, maxHeight: .infinity, alignment: .topLeading)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { columnHeight = $0 }
            .navigationTitle(volume.displayTitle)
            // Keyed to the volume id: `consumePendingVolume` REPLACES the detail path's
            // `.volume` element in place (same structural position), so SwiftUI reuses
            // this view's identity and a plain `.task` would never re-run — leaving the
            // previous volume's structure under the new volume's header. Reachable from
            // any same-subseries volume hand-off (cross-volume provenance rows, and the
            // Session 9 subject pivot, whose hops are typically within one subseries).
            .task(id: volume.volumeId) {
                liveProgress = nil
                await determinePhase()
            }
            // #1766: the page a link was to is named on the visit that link made, and not on a later
            // one. `consumePendingVolume` can replace this view's volume in place, so a change of
            // volume is a departure too.
            .onChange(of: volume.volumeId) { previous, _ in
                if appState.followedPageLink?.volumeId == previous { appState.followedPageLink = nil }
            }
            .onDisappear {
                if appState.followedPageLink?.volumeId == volume.volumeId { appState.followedPageLink = nil }
            }
        // L132 (#2230): where the volume stands, whichever window changed it. A download that lands
        // leads to its indexing, and a removal, a download or an indexing pass in another window moves
        // the page as its own would (`CorpusVolumePageFollow`). Until L132 the page heard only its own
        // download, by the queue, and the end of a pass, so a volume removed in Settings kept its
        // contents here, and one put back and indexed there stayed Volume Not Downloaded.
        .onChange(of: presence) { old, new in
            follow(from: old, to: new)
        }
        // L20 (#1920, HCD-3): a download that failed with its retries spent returns the page to the
        // download prompt, which shows the failure with Retry, and is said. Until L20 the page stayed
        // on "Downloading…" for good: nothing above leaves that phase when no file arrives. The
        // failure, not the queue, is what is heard, since a volume leaves the queue when its file has
        // arrived too.
        .onChange(of: appState.downloadFailures[volume.volumeId]) { previous, failure in
            guard previous == nil, let failure else { return }
            if case .downloading = phase { phase = .notDownloaded }
            AccessibilityNotification.Announcement(DownloadFailureNotice.announcement(for: failure)).post()
        }
        // Indexing progress: update display; when complete → show summary card.
        // A pass another window runs over this volume is heard by the presence observer above, which
        // redraws the banner and reloads the contents when the volume has just been indexed (L132; this
        // branch read the index at the end of every pass to the same end until then).
        .onChange(of: appState.currentIndexingProgress) { _, progress in
            guard case .indexing = phase else { return }
            if let progress, progress.volumeId == volume.volumeId {
                liveProgress = progress
            } else if progress == nil {
                switch CorpusVolumePageFollow.afterAPass(over: appState.completedIndexingMetadata?.volumeId,
                                                         onPageOf: volume.volumeId, withCardUp: summary != nil) {
                case .showCard: summary = appState.completedIndexingMetadata
                case .loadContents: Task { await loadStructure() }
                case .nothing: break
                }
            }
        }
    }

    @ViewBuilder
    private var phaseContent: some View {
        switch phase {
        case .notDownloaded:
            // L132 (#2230): a download another window started is drawn as the page's own is, as iOS's
            // page draws it, and the presence observer opens the volume when it lands.
            if appState.downloadQueue.contains(volume.volumeId) {
                CorpusVolumeDownloadingView()
            } else if appState.manifestStore.downloadableEntry(forVolumeId: volume.volumeId) == nil {
                // L162 (the owner's answer 738): the reader's own file, which the app can't download.
                CorpusVolumeRemovedView()
            } else {
                CorpusVolumeNotDownloadedView(volume: volume, requestDownload: requestDownload)
            }
        case .downloading:      CorpusVolumeDownloadingView()
        case .indexing:
            if let summary {
                summaryCardView(summary)
            } else {
                indexingView
            }
        case .loadingStructure:
            ProgressView(String(localized: "corpus.volume.loadingContents", defaultValue: "Loading contents…"))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .ready(let s):     structureView(s)
        case .error(let said, let attempt):
            // It read "Error" with no way to try again until row L198 (issue 2403) but to choose another volume and come back.
            ContentUnavailableView {
                Label(attempt.failedTitle, systemImage: "exclamationmark.triangle")
            } description: {
                Text(said)
            } actions: {
                Button(KeepingCurrentCopy.retry) {
                    switch attempt {
                    case .indexing: indexVolume()
                    case .readingContents: Task { await determinePhase() }
                    }
                }
                .accessibilityIdentifier("corpus.volume.failed.retry")
            }
            .scrollingWhereShort()
        }
    }

    // MARK: Phase logic

    private func determinePhase() async {
        if appState.downloadQueue.contains(volume.volumeId) { phase = .downloading; return }
        if let p = appState.currentIndexingProgress, p.volumeId == volume.volumeId {
            phase = .indexing; liveProgress = p; return
        }
        guard let dm = appState.downloadManager, dm.isVolumeDownloaded(volume.volumeId) else {
            phase = .notDownloaded; return
        }
        // iOS parity (#214): a downloaded volume's structure is browsable straight from the
        // downloaded XML, regardless of index state. The old macOS gate routed unindexed or
        // interrupted volumes to a content wall — which bit the large early volumes that are
        // most often left downloaded-but-unindexed (or whose long indexing pass was
        // interrupted). Record index/interrupt state for the non-blocking banner, then load
        // the structure; index-dependent affordances stay gated where they are actually used
        // (per-section document lists, search scoping, connections).
        isInterrupted = appState.interruptedVolumeIds.contains(volume.volumeId)
        if let pipeline = appState.indexingPipeline {
            isVolumeIndexed = (try? pipeline.isVolumeIndexed(volume.volumeId)) ?? appState.isVolumeIndexed(volume.volumeId)
        } else {
            isVolumeIndexed = false
        }
        await loadStructure()
    }

    /// Where this page's volume stands, as the app's state says it in every window (L132, #2230).
    private var presence: CorpusVolumePresence {
        CorpusVolumePresence(of: volume.volumeId, in: appState)
    }

    /// The page's phase, as ``CorpusVolumePageFollow`` reads it.
    private var pagePhase: CorpusVolumePagePhase {
        switch phase {
        case .notDownloaded: .notDownloaded
        case .downloading: .downloading
        case .indexing: .indexing
        case .loadingStructure: .loadingStructure
        case .ready: .ready
        case .error: .error
        }
    }

    /// Moves the page as ``CorpusVolumePageFollow/follow(from:to:in:)`` says when where its volume
    /// stands changes, and records the index's state for the banner in every phase (L132, #2230).
    private func follow(from old: CorpusVolumePresence, to new: CorpusVolumePresence) {
        let step = CorpusVolumePageFollow.follow(from: old, to: new, in: pagePhase)
        if old.isIndexed != new.isIndexed || old.isInterrupted != new.isInterrupted {
            isVolumeIndexed = new.isIndexed
            isInterrupted = new.isInterrupted
        }
        switch step {
        case .nothing:
            break
        case .awaitIndexing:
            phase = .indexing
            liveProgress = nil
            summary = nil
        case .reopen:
            liveProgress = nil
            summary = nil
            Task { await determinePhase() }
        case .reloadContents:
            Task { await loadStructure() }
        }
    }

    /// Asks for this volume's download, from Download Volume or a failed download's Retry, and opens the
    /// volume again when no download is coming (L132, #2230): its file is already here, put there from
    /// another window, or the volume has no address to download from.
    private func requestDownload() {
        guard let dm = appState.downloadManager else { return }
        phase = .downloading
        Task {
            let outcome = await dm.enqueueDownload(volume)
            if outcome == .alreadyDownloaded {
                // No download brought this file, so nothing has said it's here: say so, and the window's
                // counts and marks agree with this page.
                appState.volumeFilesDidChange()
            }
            if CorpusVolumePageFollow.reopensAfter(outcome) {
                await determinePhase()
            }
        }
    }

    /// Kicks off (or restarts) indexing for this volume from the status banner, then reloads
    /// the structure so section document lists populate. Surfaces failures instead of silently
    /// swallowing them (the "persisted after reindex" report, #214).
    private func indexVolume() {
        guard let pipeline = appState.indexingPipeline else { return }
        phase = .indexing
        liveProgress = nil
        Task {
            do {
                try await pipeline.indexVolume(volume.volumeId)
                isVolumeIndexed = true
                isInterrupted = false
                await loadStructure()
            } catch {
                FailureWords.note(error, "Indexing a volume")
                phase = .error(FailureWords.volumeNotIndexed(error), retry: .indexing)
            }
        }
    }

    private func loadStructure() async {
        guard let dm = appState.downloadManager else { return }
        phase = .loadingStructure
        // Fast path: structure persisted at index time — a single SQLite read
        // instead of a SAX pass over the whole volume XML.
        if let pipeline = appState.indexingPipeline,
           let cached = try? await pipeline.cachedVolumeStructure(forVolumeId: volume.volumeId),
           !cached.isEmpty {
            phase = .ready(cached)
            return
        }
        let url = dm.volumeURL(for: volume.volumeId)
        do {
            let structure = try await parser.parseVolumeStructure(volumeURL: url)
            phase = .ready(structure)
        } catch {
            FailureWords.note(error, "Reading a volume’s contents")
            phase = .error((error as? any ReadableError)?.errorDescription ?? FailureWords.volumeFileNotOpened,
                           retry: .readingContents)
        }
    }

    // MARK: Phase views

    private var indexingView: some View {
        // Wrapped in a ScrollView so the discovered-metadata row and the indexing-context
        // card can't be clipped at the corpus-browser window's minimum height (#238 hardening
        // — this phase is not a List, so a ScrollView is the right fix here; the List phases
        // are never wrapped, which would break their own scrolling).
        ScrollView(.vertical) {
            VStack(alignment: .leading, spacing: 12) {
                Label("Indexing Volume", systemImage: "arrow.triangle.2.circlepath")
                    .font(.headline)
                if let prog = liveProgress, prog.totalDocuments > 0 {
                    ProgressView(value: Double(prog.completedDocuments),
                                 total: Double(prog.totalDocuments))
                    HStack {
                        Text(indexingStageLabel(prog.stage))
                            .font(.callout)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(prog.completedDocuments) / \(prog.totalDocuments)")
                            .font(.callout.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                } else {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text("Preparing…")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                }
                if let meta = appState.lastDiscoveredMetadata,
                   meta.volumeId == volume.volumeId {
                    DiscoveredMetadataRow(metadata: meta)
                }
                IndexingContextCard(
                    volume: volume,
                    metadata: appState.lastDiscoveredMetadata.flatMap {
                        $0.volumeId == volume.volumeId ? $0 : nil
                    }
                )
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .top)
        }
    }

    @ViewBuilder
    private func summaryCardView(_ meta: VolumeMetadataDiscovered) -> some View {
        let title = appState.manifestStore.entry(forVolumeId: meta.volumeId)?.displayTitle
        IndexingSummaryCard(
            subject: .volume(meta, title: title),
            onSearch: { volumeIds in
                // Open the Search window DIRECTLY (the MainWindowView relay is retired —
                // provenance PR 2); it inherits this browser's provenance. The browser
                // stays where it is (this view is pushed, not a sheet to dismiss).
                appState.openSearch(SearchParameters(volumeIds: volumeIds), from: nil)
                appState.bindTool(.search, to: appState.provenance(of: .corpusBrowser))
                openWindow.fronting(id: "frus.search")
            },
            onDismiss: {
                summary = nil
                // This volume's alone: one that finished since is the status bar's to show.
                if appState.completedIndexingMetadata?.volumeId == meta.volumeId {
                    appState.completedIndexingMetadata = nil
                }
                Task { await loadStructure() }
            }
        )
    }

    /// Non-blocking banner shown atop a browsable (downloaded) volume when it isn't fully
    /// indexed or a prior pass was interrupted (#214). Unlike the old content walls it does not
    /// hide the structure — it just explains that search / document text need indexing and
    /// offers to run it. `interrupted` takes visual precedence when both apply.
    ///
    /// With an index that would not open, nothing here can say whether the volume is indexed, so the banner says
    /// what is wrong with the index instead (L173).
    @ViewBuilder
    private var indexStatusBanner: some View {
        let failed = appState.searchIndexFailure != nil
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: failed || isInterrupted ? "exclamationmark.triangle.fill" : "magnifyingglass.circle")
                .foregroundStyle(failed || isInterrupted ? FRUSTheme.warningText : .secondary)
                .imageScale(.large)
            VStack(alignment: .leading, spacing: 2) {
                Text(failed ? SearchIndexFailureCopy.title
                     : isInterrupted
                     ? String(localized: "corpus.volume.indexInterrupted.title",
                              defaultValue: "Indexing Interrupted")
                     : String(localized: "corpus.volume.indexRequired.title",
                              defaultValue: "Not Indexed Yet"))
                    .font(.subheadline.weight(.semibold))
                Text(failed ? SearchIndexFailureCopy.detail
                     : isInterrupted
                     ? String(localized: "corpus.volume.indexInterrupted.detail",
                              defaultValue: "You can browse this volume’s contents now. Re-index it to restore full search coverage and document text.")
                     : String(localized: "corpus.volume.indexRequired.detail",
                              defaultValue: "You can browse this volume’s contents now. Index it to search inside it and open its documents."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Button {
                indexVolume()
            } label: {
                Label(isInterrupted
                      ? String(localized: "corpus.volume.reindexNow", defaultValue: "Re-index")
                      : String(localized: "corpus.volume.indexNow", defaultValue: "Index"),
                      systemImage: "arrow.triangle.2.circlepath")
            }
            .buttonStyle(.bordered)
            .disabled(appState.indexingPipeline == nil)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background((isInterrupted ? Color.orange : Color.secondary).opacity(0.12))
    }

    /// Flattens front-matter sections for display under the "Front Matter" header.
    ///
    /// A `"front"` wrapper is expanded so its subsections appear directly (one fewer
    /// tap); a wrapper carrying direct documents (1861-era volumes place the
    /// President's annual message in `<front>`) is kept alongside them. Any other
    /// top-level section whose kind is front matter is included as-is.
    private static func extractFrontMatter(from sections: [VolumeSection]) -> [VolumeSection] {
        var items: [VolumeSection] = []
        for section in sections {
            if section.divType == "front" {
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

    /// Flattens back-matter sections (errata, index) by expanding the `<back>`
    /// wrapper, mirroring `extractFrontMatter`.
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

    /// Handles a tap on a section row in the volume structure list.
    ///
    /// Prose-readable sections (preface, errata, a chapter of prose alone, etc.) open straight
    /// into this browser's provenance host on the first tap — the same one-tap behaviour
    /// as a numbered document — via `AppState.openDocument(_:from: .tool(.corpusBrowser))`.
    /// Sections that need an intermediate list or a structured view (compilations with
    /// documents, the Persons glossary, the Sources list) push `CorpusSectionDocumentView`
    /// onto the detail-column path instead.
    private func openSection(_ section: VolumeSection) {
        if section.canReadDirectly {
            appState.openDocument(DocumentBrowserEntry(
                documentId: section.sectionId,
                volumeId: volume.volumeId,
                header: section.title
            ), from: .tool(.corpusBrowser), using: openWindow)
        } else {
            path.append(.section(volumeId: volume.volumeId, section: section))
        }
    }

    @ViewBuilder
    private func structureView(_ structure: VolumeStructure) -> some View {
        if structure.isEmpty {
            ContentUnavailableView(
                "No Contents",
                systemImage: "doc.text",
                description: Text("No structural sections were found in this volume.")
            )
        } else {
            let frontMatterItems = Self.extractFrontMatter(from: structure.sections)
            let backMatterItems = Self.extractBackMatter(from: structure.sections)
            let contentSections = structure.sections.filter {
                !$0.isFrontMatterKind && $0.divType != "back"
            }
            VStack(spacing: 0) {
            if !isVolumeIndexed || isInterrupted {
                indexStatusBanner
                Divider()
            }
            // #2075 (L72): a page link brought the reader here because nothing in this volume, which
            // is on this Mac, opens its page; the line says so above the volume's contents.
            if let followed = appState.followedPageLink, followed.volumeId == volume.volumeId,
               followed.opensNothingInTheVolume {
                VStack(alignment: .leading, spacing: 6) {
                    Label(followed.notice, systemImage: "info.circle")
                        .font(.callout)
                    // #2107 (L113): the page itself, on the site, where the volume prints it.
                    FollowedPrintedPageButton(followed: followed)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                Divider()
            }
            List {
                if !frontMatterItems.isEmpty {
                    Section("Front Matter") {
                        ForEach(frontMatterItems) { section in
                            Button { openSection(section) } label: {
                                SectionRowLabel(section: section)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                if !contentSections.isEmpty {
                    Section("Contents") {
                        ForEach(contentSections) { section in
                            Button { openSection(section) } label: {
                                SectionRowLabel(section: section)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                if !backMatterItems.isEmpty {
                    Section("Back Matter") {
                        ForEach(backMatterItems) { section in
                            Button { openSection(section) } label: {
                                SectionRowLabel(section: section)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }.measuresLastRows()
            .listStyle(.inset)
            }
        }
    }

    // MARK: Helpers

    private func indexingStageLabel(_ stage: IndexingStage) -> String {
        switch stage {
        case .reading:
            return String(localized: "corpus.detail.indexing.stage.reading",
                          defaultValue: "Reading…")
        case .storingBatch(let current, let total):
            return String(localized: "corpus.detail.indexing.stage.storingBatch",
                          defaultValue: "Storing batch \(current) of \(total)…")
        case .optimizing:
            return String(localized: "corpus.detail.indexing.stage.optimizing",
                          defaultValue: "Finalizing index…")
        case .complete:
            return String(localized: "corpus.detail.indexing.stage.complete",
                          defaultValue: "Complete")
        case .failed:
            return String(localized: "corpus.detail.indexing.stage.failed",
                          defaultValue: "Failed")
        }
    }
}

// MARK: - DiscoveredMetadataRow

/// Two-column grid of aggregate discovery counts shown inside `CorpusVolumeDetailView`
/// once `VolumeMetadataDiscovered` arrives from the pipeline's metadata stream.
///
/// Omits any row whose value is zero. Includes a date-range line when present.
///
/// Version history:
///   1.0 — Session 113: initial implementation
///   1.1 — 2026-11-29 (L72, #2046): the date range's two days printed through the kit's
///          `DateRange.monthLabel(ofDay:in:locale:)`.
private struct DiscoveredMetadataRow: View {
    let metadata: VolumeMetadataDiscovered

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Divider()
            Grid(alignment: .leading, horizontalSpacing: 20, verticalSpacing: 4) {
                if metadata.uniquePersonCount > 0 {
                    GridRow {
                        Text("Persons")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("\(metadata.uniquePersonCount)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.primary)
                    }
                }
                if metadata.crossReferenceCount > 0 {
                    GridRow {
                        Text("Cross-references")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("\(metadata.crossReferenceCount)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.primary)
                    }
                }
                if metadata.datedDocumentCount > 0 {
                    GridRow {
                        Text("Dated")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("\(metadata.datedDocumentCount) / \(metadata.totalDocuments)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.primary)
                    }
                }
                if metadata.editorialNoteCount > 0 {
                    GridRow {
                        Text("Editorial notes")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("\(metadata.editorialNoteCount)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.primary)
                    }
                }
            }
            if let dateRange = formattedDateRange {
                Text(dateRange)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var formattedDateRange: String? {
        guard let minISO = metadata.dateRangeMin,
              let maxISO = metadata.dateRangeMax else { return nil }
        let minFormatted = formatISODate(minISO) ?? minISO
        let maxFormatted = formatISODate(maxISO) ?? maxISO
        return "\(minFormatted) – \(maxFormatted)"
    }

    /// The range's day as its month and year in the device's zone and words, through the kit's helper (#2046).
    private func formatISODate(_ iso: String) -> String? {
        DateRange.monthLabel(ofDay: iso, in: .current, locale: .current)
    }
}

// MARK: - CorpusSectionDocumentView

/// The content for a single section, pushed into the corpus browser window's detail column
/// from `CorpusVolumeDetailView`.
///
/// Routes to the appropriate view based on section type:
/// - **Prose sections** (`preface`, `intro`, `introduction`, `errata`, `prefatoryNote`,
///   `terms`) with an explicit `xml:id` show a "Read" button that opens the section as a
///   document.
/// - **`"persons"`** sections embed `FrontMatterPersonsView` inside a `List` (since that
///   view emits `Section` content rather than a root container).
/// - **`"sources"`** sections embed `VolumeSourcesView` inside a `List` for the same reason.
/// - All other sections fetch the indexed document list and display rows.
///
/// Tapping a document (or the "Read" button) routes the entry to this browser's provenance
/// host via `AppState.openDocument(_:from: .tool(.corpusBrowser))`; the browser window
/// stays where it is. The system back button returns to the volume overview.
///
/// Version history:
///   1.0 — Session 11: initial implementation (document list only)
///   1.1 — Session 2026-06-09: front-matter routing — persons, sources, prose sections
///   1.2 — Session 170: pushed into the detail column instead of presented as a sheet
///   1.3 — Session 2026-07-03: full-title header above the routed content — the window
///          title truncates long chapter/compilation titles
///   1.4 — Session 2026-07-04 (Source Explorer Phase 5 S6): the Archival Neighbors
///          sheet for volume-source rows removed — `VolumeSourcesView` opens the
///          value-based Archival Neighbors window directly on macOS, so the hoisted
///          binding is never set here anymore
///   1.5 — Session 2026-07-04 (macOS UI audit B2): the Cross-Volume Provenance sheet
///          removed the same way — `VolumeSourcesView` opens the value-based
///          Cross-Volume Provenance window directly on macOS, so `crossVolumeTarget`
///          is never set here anymore either
///   1.6 — Session 2026-07-08: the full-title header is now `BoundedTitleHeader` (height
///          capped, scrolls when longer) — an unbounded `fixedSize` title overflowed the
///          non-scrolling column and blanked the section's contents for long chapter titles
///   1.7 — 2026-10-11 (#1536): a section that holds documents or sections and prints text of
///          its own lists that text's row first, above both lists; `loadDocuments` finds the
///          row by `VolumeSection.ownTextEntry(among:)`
///   1.8 — L162 (the owner's answer 732): the page is read again when an indexing pass over its volume ends, and
///          shows its section as the pass left it, so an open chapter shows an update; it kept its list until it was
///          opened again. Once its volume has gone it says what the volume's page says then, and downloads the volume
///          as that page does, where it kept the documents of a volume that had gone; and of a volume added from the
///          reader's own file, that it was removed (the owner's answer 738)
///   1.9 — L173 (the owner's answer 799): the page says that the index would not open, where it said the volume was
///          not indexed
///   1.10 — 2026-12-23 (row L175, the owner's answer 820): Persons and Sources wait for the index as a chapter does, and say
///          that the volume has the list
///   1.11 — 2026-12-29 (row L198): a section whose documents the index couldn't be read for says so, with Retry, as Browse does
///   1.12 — 2026-12-31 (row L210): so does a list of persons or of sources, which read *Not Indexed Yet*
private struct CorpusSectionDocumentView: View {
    let volumeId: String
    /// The section as it was when the reader opened it, which is what the window's path keeps.
    let opened: VolumeSection
    /// The window's detail-column path; a subsection row pushes deeper onto it.
    @Binding var path: [CorpusNavValue]

    @Environment(AppState.self) private var appState
    @Environment(\.openWindow) private var openWindow

    /// The section as the index has it, once the page has read it: an update can change what a section holds after
    /// the reader has opened it (L162, the owner's answer 732).
    @State private var current: VolumeSection? = nil
    @State private var documents: [DocumentBrowserEntry] = []
    /// The row the index holds for the text this section prints at its own level (#1536), or
    /// `nil`: `VolumeSection.ownTextEntry(among:)`, the rule Browse on iPhone and iPad asks.
    @State private var ownText: DocumentBrowserEntry? = nil
    /// Why the section's documents couldn't be read from the index, in a reader's words, or `nil` where they were.
    @State private var unread: String? = nil
    @State private var isLoading = true
    /// Whether this section's volume is indexed. Defaults `true` so an indexed volume never
    /// flashes the prompt; set in `loadDocuments`. When `false`, an empty leaf section shows an
    /// "index to view documents" prompt instead of the misleading "No documents" (#214), since
    /// the document list reads `document_cache`, which is only populated for indexed volumes.
    @State private var volumeIndexed = true
    /// Hoisted presentation targets for the section-emitting front-matter subviews —
    /// the sheets anchor on this view's Lists, exactly once (see the body comments).
    /// `sourceNeighborsTarget` and `crossVolumeTarget` are required by
    /// `VolumeSourcesView`'s shared init but are never written on macOS (S6/B2): the
    /// row actions open the Archival Neighbors / Cross-Volume Provenance windows
    /// directly, so no sheets anchor for them here.
    @State private var sourceNeighborsTarget: VolumeSourceNeighborsTarget? = nil
    @State private var crossVolumeTarget: CrossVolumeTarget? = nil
    /// Hoisted Collection-detail target (Phase 4) — presented on this view's List.
    @State private var collectionDetailTarget: AuthorityCollectionRecord? = nil
    @State private var selectedPerson: PersonIndexEntry? = nil

    // MARK: - Section Routing

    /// The section the page shows.
    private var section: VolumeSection { current ?? opened }

    /// `true` when this section is a prose-only div (front matter, or a chapter) that can be opened
    /// directly as a document, bypassing the indexed document list.
    private var canReadSectionDirectly: Bool { section.canReadDirectly }

    /// `true` when this section is the structured Persons list.
    private var isPersonsSection: Bool { section.isPersonsList }

    /// `true` when this section is the structured archival Sources list.
    private var isSourcesSection: Bool { section.isSourcesList }

    // MARK: - The volume

    /// Whether the volume has gone from this Mac, with neither its file nor its documents here, as after a removal
    /// (L162). Nothing of the section can be read then. Before the app's services have started nothing is known to have
    /// gone. Browse asks the same in `BrowserViewModel.isAbsent(_:)`.
    private var isGone: Bool {
        appState.downloadManager != nil
            && !appState.isVolumeDownloaded(volumeId) && !appState.isVolumeIndexed(volumeId)
    }

    /// Set as the reader asks for the download of a volume that has gone, until that download has ended (L162).
    @State private var downloadRequested = false

    /// What the page says once its volume has gone, which is what the volume's own page says, one step up: the
    /// download, offered or on its way, or that a volume from the reader's own file was removed (the owner's answer
    /// 738).
    @ViewBuilder
    private var goneContent: some View {
        if let volume = appState.manifestStore.downloadableEntry(forVolumeId: volumeId) {
            if downloadRequested || appState.downloadQueue.contains(volumeId) {
                CorpusVolumeDownloadingView()
            } else {
                CorpusVolumeNotDownloadedView(volume: volume) { requestDownload(of: volume) }
            }
        } else {
            CorpusVolumeRemovedView()
        }
    }

    /// Asks for the volume's download, as the volume's page does, and offers it again when no download is coming: the
    /// file is already here, put there from another window.
    private func requestDownload(of volume: VolumeManifestEntry) {
        guard let dm = appState.downloadManager else { return }
        downloadRequested = true
        Task {
            let outcome = await dm.enqueueDownload(volume)
            // No download brought this file, so nothing has said it's here.
            if outcome == .alreadyDownloaded { appState.volumeFilesDidChange() }
            if CorpusVolumePageFollow.reopensAfter(outcome) { downloadRequested = false }
        }
    }

    /// What the page reads its section and documents again for (L162).
    private struct LoadKey: Equatable {
        /// How many indexing passes over the volume have finished since launch.
        var finishedPasses: Int
        /// The volume has gone. The rows read before it went are then dropped, so that they don't come back with a
        /// file put back in its place, which has yet to be indexed.
        var isGone: Bool
    }

    // MARK: - Body

    var body: some View {
        // Pushed into the browser window's resizable detail column (not a sheet), so the
        // title comes from `.navigationTitle` and the system back button handles dismissal.
        // The full section title heads the content — the window/navigation title truncates
        // long chapter/compilation titles, so the complete value must be readable here.
        // `BoundedTitleHeader` caps that header's height so a paragraph-length title can't
        // push the routed content (document list / persons / sources) out of the
        // non-scrolling column.
        VStack(alignment: .leading, spacing: 0) {
            BoundedTitleHeader(title: section.title)
            Divider()
            if isGone {
                goneContent
            } else {
                sectionContent
            }
        }
        .navigationTitle(section.title)
        // As the page opens, and again each time an indexing pass over its volume ends (L162, the owner's
        // answer 732): an update replaces the volume's file, and the section with it. The volume going, and coming
        // back, starts it too.
        .task(id: LoadKey(finishedPasses: appState.finishedIndexingPasses[volumeId, default: 0], isGone: isGone)) {
            await findSection()
            // Skip the document-list fetch for sections handled by dedicated views. The two lists are in the index, which
            // is asked whether it has this one (row L175, the owner's answer 820). Where it can't say, what the app knows of
            // the volume stands, and the list's own read says that it failed (row L210).
            if canReadSectionDirectly {
                isLoading = false
            } else if let list = SectionNeedsIndex(section).list {
                volumeIndexed = appState.indexingPipeline.map {
                    (try? $0.canShow(list, of: volumeId)) ?? appState.isVolumeIndexed(volumeId)
                } ?? false
                isLoading = false
            } else {
                await loadDocuments()
            }
        }
        // The download asked for here ends as the volume's page's own does (`CorpusVolumePageFollow`): once it lands or
        // is cancelled, and not while a failed attempt waits to be tried again. One that has failed for good says so.
        .onChange(of: CorpusVolumePresence(of: volumeId, in: appState)) { old, new in
            guard downloadRequested else { return }
            if CorpusVolumePageFollow.follow(from: old, to: new, in: .downloading) != .nothing { downloadRequested = false }
        }
        .onChange(of: appState.downloadFailures[volumeId]) { previous, failure in
            guard previous == nil, let failure else { return }
            downloadRequested = false
            guard isGone else { return }
            AccessibilityNotification.Announcement(DownloadFailureNotice.announcement(for: failure)).post()
        }
        // Live-refresh the document list / "index to view documents" prompt when indexing
        // completes externally while the user is inside this section of a not-yet-indexed
        // volume (#214 review). Only re-fetch for the structural document path.
        .onChange(of: appState.currentIndexingProgress) { _, progress in
            if progress == nil, !volumeIndexed,
               !(canReadSectionDirectly || isPersonsSection || isSourcesSection) {
                Task { await loadDocuments() }
            }
        }
    }

    /// The routed per-kind content (prose Read button, persons list, sources list, or the
    /// structural subsection/document list) shown below the full-title header.
    @ViewBuilder
    private var sectionContent: some View {
        Group {
            if canReadSectionDirectly {
                proseSectionView
            } else if (isPersonsSection || isSourcesSection) && !volumeIndexed {
                listNeedsIndex
            } else if isPersonsSection {
                // FrontMatterPersonsView emits Section content and must live inside a List.
                // Its detail sheet anchors HERE on the List — presentation modifiers inside
                // section-emitting list content apply per row (the Archival Neighbors
                // open/close-loop class), so the subview only sets the binding.
                List { FrontMatterPersonsView(volumeId: volumeId, selectedPerson: $selectedPerson) }.measuresLastRows()
                    .listStyle(.inset)
                    .sheet(item: $selectedPerson) { entry in
                        PersonIndexDetailSheet(indexEntry: entry)
                    }
            } else if isSourcesSection {
                // VolumeSourcesView emits Section content and must live inside a List.
                // The remaining sheet anchors HERE on the List (see above). No sheets
                // for `sourceNeighborsTarget` / `crossVolumeTarget`: on macOS those
                // row affordances open the S6 Archival Neighbors / B2 Cross-Volume
                // Provenance windows directly, so the bindings are never set (they
                // exist only for the shared iOS init).
                List {
                    VolumeSourcesView(volumeId: volumeId,
                                      sourceNeighborsTarget: $sourceNeighborsTarget,
                                      crossVolumeTarget: $crossVolumeTarget,
                                      collectionDetailTarget: $collectionDetailTarget)
                }.measuresLastRows()
                .listStyle(.inset)
                .sheet(item: $collectionDetailTarget) { record in
                    CollectionDetailSheet(record: record)
                        .environment(appState)
                }
            } else {
                structuralList
            }
        }
    }

    /// What Persons and Sources say until the volume is indexed: that it has the list, and where the button is (row L175, the
    /// owner's answer 820). Persons said that its editors had published none. The list takes its place when a pass over the
    /// volume ends, which starts this page's task again.
    private var listNeedsIndex: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Label(String(localized: "browser.compilation.indexRequired", defaultValue: "Not Indexed Yet"),
                          systemImage: "magnifyingglass.circle")
                        .font(.headline)
                    Text(SectionNeedsIndex(section).macDetail)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 2)
                .givesWayToIndexFailure(in: appState)
            }
        }.measuresLastRows()
        .listStyle(.inset)
    }

    /// Prose front-matter section — a single "Read" action that opens it in the main window.
    private var proseSectionView: some View {
        VStack(spacing: 16) {
            Image(systemName: "doc.text")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text(String(localized: "corpus.section.proseSection",
                        defaultValue: "Prose Section"))
                .font(.headline)
            Text(String(localized: "corpus.section.proseSection.detail",
                        defaultValue: "This section contains prose content rather than individual numbered documents."))
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 320)
            Button {
                appState.openDocument(DocumentBrowserEntry(
                    documentId: section.sectionId,
                    volumeId: volumeId,
                    documentNumber: nil,
                    header: section.title,
                    dateline: nil,
                    sourceNote: nil
                ), from: .tool(.corpusBrowser), using: openWindow)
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
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }

    /// A structural section: its child subsections as drill-down rows, plus its own *direct*
    /// documents — mirroring history.state.gov, where an interior grouping node shows its
    /// child groups (and any documents attached directly to it), while a leaf lists its
    /// documents. Drilling into a subsection pushes a deeper `CorpusSectionDocumentView`, so
    /// arbitrarily-nested volumes work with no new screens.
    @ViewBuilder
    private var structuralList: some View {
        List {
            // The section's own text (#1536), when the index holds a row for it: first, above the
            // sections and documents it holds. It opens the index's row, as a document row does.
            if let ownText {
                WrappingFooterSection {
                    Button {
                        appState.openDocument(ownText, from: .tool(.corpusBrowser), using: openWindow)
                    } label: {
                        Label(
                            String(
                                format: String(localized: "browser.compilation.readSection",
                                               defaultValue: "Read %@"),
                                section.title
                            ),
                            systemImage: "doc.text"
                        )
                        .labelStyle(.titleAndIcon)
                    }
                    .buttonStyle(.link)
                    .accessibilityIdentifier("corpus-section-own-text")
                } footer: {
                    Text(String(localized: "browser.compilation.ownText.footer",
                                defaultValue: "The text this section prints outside the documents and sections it holds."))
                }
            }
            if !section.subsections.isEmpty {
                Section(String(localized: "corpus.section.subsections", defaultValue: "Sections")) {
                    ForEach(section.subsections) { sub in
                        Button {
                            path.append(.section(volumeId: volumeId, section: sub))
                        } label: {
                            SectionRowLabel(section: sub)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            if isLoading {
                Section {
                    HStack {
                        ProgressView()
                        Text(String(localized: "corpus.section.loading", defaultValue: "Loading…"))
                            .foregroundStyle(.secondary)
                    }
                }
            } else if let unread {
                // The row that iPhone and iPad have (`CompilationView`, #1301). Until row L198 a read that failed said that the
                // section holds no documents.
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Label(String(localized: "browser.compilation.loadFailed",
                                     defaultValue: "Could not load this section’s documents."),
                              systemImage: "exclamationmark.triangle")
                            .font(.headline)
                        Text(unread)
                            .foregroundStyle(.secondary)
                        Button(String(localized: "browser.compilation.loadFailed.retry", defaultValue: "Retry")) {
                            Task { await loadDocuments() }
                        }
                        .accessibilityIdentifier("corpus.section.failed.retry")
                    }
                    .padding(.vertical, 2)
                }
            } else if !documents.isEmpty {
                Section(String(format: String(localized: "corpus.section.documents %lld",
                                              defaultValue: "Documents (%lld)"), Int64(documents.count))) {
                    ForEach(documents, id: \.documentId) { doc in
                        documentButton(doc)
                    }
                }
            } else if section.subsections.isEmpty {
                Section {
                    if volumeIndexed {
                        Text(String(localized: "corpus.section.noDocuments",
                                    defaultValue: "No documents in this section."))
                            .foregroundStyle(.secondary)
                    } else {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(String(localized: "corpus.section.needsIndex",
                                        defaultValue: "This volume isn’t indexed yet."))
                                .foregroundStyle(.secondary)
                            Text(SectionNeedsIndex.documents.macDetail)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 2)
                        .givesWayToIndexFailure(in: appState)
                    }
                }
            }
        }.measuresLastRows()
        .listStyle(.inset)
    }

    /// A tappable document row that opens the document in this browser's provenance host.
    private func documentButton(_ doc: DocumentBrowserEntry) -> some View {
        Button {
            appState.openDocument(doc, from: .tool(.corpusBrowser), using: openWindow)
        } label: {
            DocumentRowLabel(doc: doc)
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button {
                appState.bindTool(.graph, to: appState.provenance(of: .corpusBrowser))
                // M-2: per-document window.
                openWindow(value: GraphWindowRequest(entry: doc))
            } label: {
                Label("Show Cross-Reference Graph",
                      systemImage: "point.3.connected.trianglepath.dotted")
            }
        }
    }

    /// Finds the section again in what the index has of its volume, or leaves it as it was where the index has nothing
    /// or no longer lists it (L162, the owner's answer 732). Browse asks the same of its own copy, in
    /// `BrowserViewModel.section(openedAs:in:)`.
    private func findSection() async {
        guard let pipeline = appState.indexingPipeline,
              let structure = try? await pipeline.cachedVolumeStructure(forVolumeId: volumeId),
              let found = structure.section(withId: opened.sectionId),
              // A pass that has ended since starts this again, and its read is the one to keep.
              !Task.isCancelled else { return }
        current = found
    }

    private func loadDocuments() async {
        guard let pipeline = appState.indexingPipeline else {
            volumeIndexed = false; isLoading = false; return
        }
        volumeIndexed = (try? pipeline.isVolumeIndexed(volumeId)) == true
        var all: [DocumentBrowserEntry] = [], failure: (any Error)?
        do { all = try await pipeline.documents(forVolume: volumeId) } catch { failure = error }
        guard !Task.isCancelled else { return }
        if let failure { FailureWords.note(failure, "Listing a section’s documents") }
        unread = failure.map { BrowserDocumentLoadFailure.readable($0) }
        // Direct documents only (`documentIds`, not `allDocumentIds`); subsections list and
        // load their own, so a compilation with chapters isn't flattened into one long list.
        let sectionIds = Set(section.documentIds)
        documents = all.filter { sectionIds.contains($0.documentId) }
        ownText = section.ownTextEntry(among: all)
        isLoading = false
    }
}

#endif // os(macOS)
