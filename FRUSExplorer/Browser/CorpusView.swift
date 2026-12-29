// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import SwiftData

// MARK: - CorpusView

/// The top-level Browser view: an inline volume search, the cross-volume index doors, and
/// the "Browse by" axis tiles (#1051 root direction 2a).
///
/// ## The 2a shape, and the constraint it deliberately bends
/// The subseries list — the root's whole content since Session 11 — now lives one tap deep
/// behind the double-width "Subseries" tile (`BrowserLevel.subseriesIndex`), so the root can
/// hold the browse-axes program's doors without scrolling. The owner explicitly accepted
/// that trade (decision register Q-9, Browse-Axes-Development-Plan.md §2): the tile's width,
/// icon, and count copy carry the hierarchy's primacy instead of its position.
///
/// ## What is pinned
/// People stays the FIRST cross-volume row — two UI-test doc comments and
/// `testBrowseIsTwoPaneOnWideiPad` use it as the two-pane list-pane oracle. The search
/// field row sits above the section (it is a text field, not a cross-volume row), and
/// `ResumeReadingRow` stays first of all.
///
/// ## Search
/// The root search is an INLINE field, not `.searchable`, on purpose: in the two-pane
/// layout this view is a persistent list pane inside the same navigation container as the
/// detail pane, and two `.searchable` sources on one container (this plus a pushed level's,
/// e.g. the catalogue's) is an unsupported composition. An inline row is deterministic in
/// both layouts and matches the 2a mock. While a query is active the doors give way to the
/// matching volume rows.
///
/// The query is the view model's `rootSearch`, not this view's own state (#1363 review round 1).
/// The phone's stack never takes the root down, so a search there outlives every level opened from
/// it; the iPad two-pane does — its list pane gives way to a document on a window too narrow for
/// both, and crossing the two-pane gate mounts the other layout's root — and each of those used to
/// bring the root back with its field empty.
///
/// Version history:
///   1.0 — Session 11: initial implementation
///   1.1 — Session 58: wrap bare interpolation in accessibilityLabel with String(localized:) (F-022)
///   1.2 — Session 87: People cross-volume index entry
///   1.3 — Session 130: removed CorpusStatsView section (volume/document counts and date ranges
///          from the manifest were inaccurate or irrelevant to in-app navigation)
///   1.4 — #312: both row types are now tappable across the full row width. They were
///          `Button … .buttonStyle(.plain)` wrapping an intrinsically-sized label, so only the
///          label's own glyphs were hit-testable and most of a ~370pt row was dead space —
///          for a finger, not just for the UI-test harness that spent three investigations
///          (`UIObstructionTests` 1.6/1.7/1.9) blaming XCUITest for it.
///   2.0 — #1051 B-1 (root direction 2a): inline volume search; the subseries list moves
///          behind the "Subseries" tile (`.subseriesIndex`); "Browse by" tile section with
///          the Subseries and All Volumes doors (the grid grows an axis tile per session —
///          Administrations/Editors land with B-2, and the section becomes a 2-column grid
///          when it holds four); `SubseriesRowLabel` moved to `SubseriesDirectoryView.swift`
///          with its dead `totalDocuments` gate rewired to the R-2 accessor
///   2.1 — #1051 B-2: the section reached four doors, so the 2a grid arrives — the
///          Subseries tile double-width above a two-column `LazyVGrid` (All Volumes,
///          Administrations, Editors), tiles painting their own cards in one
///          chrome-free row
///   2.2 — #1070: the root search keyboard can be put away — the #861 Done bar +
///          interactive scroll dismissal on the List, `.submitLabel(.search)` on the
///          field, and a result-row tap resigns before navigating (the raised keyboard
///          covered the tab bar and nothing dismissed it)
///   2.3 — #1365: the Topics row resets the Topic index (`vm.openTopicIndex()`) rather than only
///          selecting it, so it opens the whole index — on iPad even with the index beside it
///   2.4 — #1367: `showsNavigationChrome` replaces `showsWorkingOnSubtitle`. The iPad two-pane's
///          list pane writes nothing to the bar it shares with the detail pane — no title, no
///          large display mode, no research question — so the detail level's title reaches it
///   2.5 — #1364: the Subseries tile's caption follows the "Browsing within" filter — it names the
///          scope and counts that scope's volumes (`ScopeAxis.subseriesTileCaption`) — and the tile
///          exposes its caption to VoiceOver as its value, where the label override had hidden it;
///          My Scopes' help says the filter narrows the subseries list, not "the whole Browse tab"
///   2.6 — #1431: in the iPad two-pane the door whose level is open in the detail pane is marked —
///          the selected fill and `.isSelected` (`BrowseOpenDoor`), keyed on `openRoot` — and the
///          People, Topics, Continue reading and search-result rows gain accessibility identifiers
///   2.7 — #1363 review round 1: the search is the view model's `rootSearch`, so the list pane the
///          iPad two-pane brings back beside a document's parent, or across its gate, still holds it
///   2.8 — 2026-11-06: the editors' annotations design, lane C — a full-width "Editors’ Annotations"
///          door below the grid, opening the `.annotations` axis
///   2.9 — 2026-11-10: that door joins the grid as a half-width tile titled "Annotations", its caption
///          going with the full width, and the grid's six tiles take the owner's order: All Volumes and
///          Administrations, Editors and Annotations, Archives and Clusters
///   2.10 — 2026-11-15: #1905 (L15) — the root's row is *Subjects*, with its VoiceOver label and tooltip
///   2.11 — L21 (UI review A11Y-5, #1921): each "Browse by" tile is handed its VoiceOver label as
///          `spokenLabel`, and the tile gives Voice Control its visible word as a name as well
///   2.12 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
struct CorpusView: View {

    let vm: BrowserViewModel

    /// Whether this instance writes to its navigation bar: the "FRUS Corpus" title, the large
    /// display mode, and the "Working on:" research-question subtitle (#1367).
    ///
    /// `false` only for the list pane of Browse's iPad two-pane. That layout puts this view and
    /// the detail level in one `HStack` inside a SINGLE `NavigationStack`, so one bar spans both
    /// panes and whatever this view writes reaches all of it. It used to write all three, on the
    /// reasoning that the list pane should keep the question "because it is the pane that is
    /// always present" — and being always present is exactly why it always won. The bar read
    /// "FRUS Corpus" over every level beside it, the level's own title appeared nowhere, and the
    /// question ran from this 340 pt pane across the divider into the detail pane. Silent, it lets
    /// the detail level's own title reach the bar at every depth — measured by the B0 probe on
    /// iPadOS 26.5 and 27.0 — and `BrowserView.twoPaneLayout` applies the question once, to the
    /// whole bar.
    ///
    /// Everywhere else — the single-column stack, where this view is the root and alone under
    /// its bar — it writes all three, as it always has. `UIObstructionTests` scenario 15 checks the
    /// two-pane on an iPad; scenarios 14 and 15b check the stack's "FRUS Corpus" root on iPhone.
    var showsNavigationChrome: Bool = true

    /// The level the detail pane beside this list was opened from — `vm.navigationPath.first` — so
    /// the door that opened it can say so (#1431); `nil` wherever nothing stays beside this view.
    ///
    /// Only `BrowserView.twoPaneLayout` passes one: there this view is the list pane and the level it
    /// opened sits beside it, rendered, so a door that looked like every other left the reader — and
    /// VoiceOver — no way to tell which one the detail came from. The single-column stack pushes the
    /// level over this view, which then has nothing beside it to mark, and passes nothing. It is the
    /// path's FIRST element, not its last, because every door here assigns the path
    /// (`BrowserViewModel.select(_:)`) and everything opened inside the level is appended after it —
    /// see `BrowseOpenDoor`, which also holds the mark itself.
    var openRoot: BrowserViewModel.BrowserLevel? = nil

    @Environment(AppState.self) private var appState

    /// This window's scene, which the notice's *View Volume* hands the volume's page to (L133).
    @Environment(\.sceneID) private var sceneID

    /// The user's scopes, for the Your Sets row's count (#1051 B-3) and to resolve the browse-within
    /// filter the Subseries tile's caption reports (#1364) — live, as the subseries list resolves it.
    @Query private var scopes: [CustomVolumeScope]

    /// The user's working corpora, for the Your Sets row's count (#1051 B-4).
    @Query private var corpora: [WorkingCorpus]

    /// The root search query, kept on the view model (`BrowserViewModel.rootSearch`) — see the type
    /// doc. Its field is inline, deliberately not `.searchable`.
    private var searchText: String {
        get { vm.rootSearch }
        nonmutating set { vm.rootSearch = newValue }
    }

    /// What a new version brings (L133, decisions 848 and 849), beside Continue reading: see `WhatsNewRow`.
    /// Renders nothing when there is no note to show. Its *View Volume* hands the volume's page to this window
    /// as any other producer does, rather than selecting a root as a door does: the row goes once taken, so
    /// there is nothing for it to mark. Its *Open Search* brings this window's Search tab forward.
    private var whatsNewRow: some View {
        WhatsNewRow(onShowVolume: { volumeId in
            appState.openBrowseVolume(volumeId, from: sceneID)
        }, onOpenSearch: {
            #if os(iOS)
            appState.openTab(.search, from: sceneID)
            #endif
        })
        .accessibilityIdentifier("browse.root.whatsNewRow")
    }

    /// The field's binding to ``searchText``.
    private var searchBinding: Binding<String> {
        Binding(get: { vm.rootSearch }, set: { vm.rootSearch = $0 })
    }

    var body: some View {
        List {
            // #754: the one thing a relaunch gives back. Offered, never forced — see
            // `ResumeReadingRow`. Renders nothing when there is no resumable read.
            // A door like the rest (#1431): it SELECTS its document, so it marks itself while that
            // document is the open root — which only it can tell, since only it knows its entry.
            ResumeReadingRow(openRoot: openRoot) { entry in
                vm.select(.document(entry))
            }
            .accessibilityIdentifier("browse.root.resumeRow")

            // L133: what a new version brings, below Continue reading, which stays first of all (the owner's answer
            // 620). With nothing to continue, it stands alone in that place.
            whatsNewRow

            searchFieldSection

            if searchTrimmed.isEmpty {
                crossVolumeIndicesSection
                browseBySection
                yourSetsSection
            } else {
                searchResultsSection
            }
        }.measuresLastRows()
        #if os(iOS)
        .listStyle(.insetGrouped)
        #else
        .listStyle(.inset)
        #endif
        // The title, the large display mode and the research question, all three or none — see
        // `showsNavigationChrome`.
        .modifier(CorpusNavigationChrome(isShown: showsNavigationChrome))
        // #1070: the root search field shipped (B-1) with NO dismissal affordance — a plain
        // TextField in a List has no Cancel, the root is often too short to scroll-dismiss,
        // and the raised keyboard covers the tab bar, so the reader was trapped on Browse.
        // The house #861 pair: the Done bar always works; the interactive scroll dismissal
        // covers the reader who drags the list instead.
        .scrollDismissesKeyboard(.interactively)
        .keyboardDismissBar()
    }

    // MARK: - The open door (#1431)

    /// Whether `level` — the level a door here opens — is the one open in the two-pane's detail.
    /// Always `false` without an `openRoot`, which is every layout but the iPad two-pane.
    private func isOpen(_ level: BrowserViewModel.BrowserLevel) -> Bool {
        openRoot == level
    }

    // MARK: - Search

    private var searchTrimmed: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Volumes matching the root query, on title or volume number, in manifest order.
    private var searchMatches: [VolumeManifestEntry] {
        let query = searchTrimmed
        guard !query.isEmpty else { return [] }
        return vm.allVolumes.filter {
            $0.titleMatchText.localizedCaseInsensitiveContains(query)
                || $0.volumeId.localizedCaseInsensitiveContains(query)
        }
    }

    private var searchFieldSection: some View {
        Section {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                TextField(
                    CountCopy.phrase(vm.allVolumes.count,
                                     one: String(localized: "browser.corpus.search.prompt.one",
                                                 defaultValue: "Search %@ volume by title or number"),
                                     many: String(localized: "browser.corpus.search.prompt.many",
                                                  defaultValue: "Search %@ volumes by title or number")),
                    text: searchBinding
                )
                .textFieldStyle(.plain)
                .autocorrectionDisabled()
                #if os(iOS)
                .textInputAutocapitalization(.never)
                #endif
                // #1070: the return key reads "Search" and — search being live — its one
                // job is putting the keyboard away.
                .submitLabel(.search)
                .accessibilityIdentifier("browse.root.searchField")
                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel(
                        String(localized: "browser.corpus.search.clear.a11y",
                               defaultValue: "Clear volume search")
                    )
                }
            }
        }
    }

    /// The matching volume rows, replacing the doors while a query is active.
    private var searchResultsSection: some View {
        let matches = searchMatches
        return Group {
            if matches.isEmpty {
                NoMatchingVolumesSection()
            } else {
                Section(header: Text(String(localized: "browser.corpus.search.header",
                                            defaultValue: "Volumes (\(matches.count))"))) {
                    ForEach(matches) { entry in
                        Button {
                            // #1070: picking a result must not carry the raised keyboard into
                            // the volume view (the pushed screen has no field to resign it).
                            KeyboardDismissBar.dismiss()
                            // Root-level selection ASSIGNS the path (the list-pane contract) —
                            // a volume chosen from root search is a fresh start, not a push.
                            vm.select(.volume(entry))
                            #if DEBUG
                            print("[BrowserView] Root search → volume \(entry.volumeId)")
                            #endif
                        } label: {
                            VolumeRowLabel(
                                volume: entry,
                                isDownloaded: vm.isDownloaded(entry.volumeId),
                                isIndexed: vm.isIndexed(entry.volumeId),
                                isDownloading: appState.downloadQueue.contains(entry.volumeId),
                                documentCount: appState.administrationProfilesStore
                                    .documentCount(forVolumeId: entry.volumeId)
                            )
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("browse.root.searchResult.\(entry.volumeId)")
                        .browseOpenDoorMark(isOpen(.volume(entry)))
                    }
                }
            }
        }
    }

    // MARK: - Cross-volume indices

    private var crossVolumeIndicesSection: some View {
        Section {
            Button {
                vm.select(.people)
            } label: {
                Label(
                    String(localized: "browser.corpus.people", defaultValue: "People"),
                    systemImage: "person.2"
                )
                .foregroundStyle(.primary)
                // Both modifiers are required, and in this order. `.contentShape` reshapes the
                // hit area WITHIN the view's frame; it does not widen the frame, and a bare
                // `Label` in a List row is only as wide as its glyphs (~65pt of a ~370pt row).
                // So contentShape alone buys nothing here — it just fills the gaps between the
                // glyphs it already covers.
                //
                // A/B-MEASURED, not assumed (iPhone 17, iOS 26.3.1), against
                // `UIObstructionTests.testBreadcrumbBarNotObstructingFirstRow`, which taps a row
                // and requires a push: with contentShape ALONE the test FAILS ("did not push a
                // browser level"); with the frame restored it PASSES, on iPhone and iPad both.
                // Do not "simplify" by deleting the frame — that silently restores the dead zone
                // and turns that test red. Same idiom as the Settings rows, where the greed comes
                // from an `HStack { … Spacer() }` rather than an explicit frame.
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("browse.root.peopleRow")
            .browseOpenDoorMark(isOpen(.people))
            .accessibilityLabel(
                String(localized: "browser.corpus.people.a11y",
                       defaultValue: "Browse people mentioned across all indexed volumes")
            )
            .help(String(localized: "browser.corpus.people.help",
                         defaultValue: "Browse an alphabetical index of all people mentioned across your indexed volumes — tap a name to search for every document where they appear"))

            // BELOW People, deliberately. Two UI-test doc comments state that the corpus list's
            // FIRST cross-volume row "since Session 87 is People", and
            // `testBrowseIsTwoPaneOnWideiPad` uses that row as its list-pane oracle. Inserting
            // above would make both stale without failing anything.
            //
            // `openTopicIndex()`, not `select(.subjects)`: the index's search and chip live in the
            // view model (#1365), so this row — which hands nothing off — must reset them to open
            // the whole index, including when the index is already beside it in the two-pane.
            Button {
                vm.openTopicIndex()
            } label: {
                Label(
                    String(localized: "browser.corpus.subjects", defaultValue: "Subjects"),
                    systemImage: "tag"
                )
                .foregroundStyle(.primary)
                // Both modifiers, in this order — see the A/B measurement on the row above.
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("browse.root.topicsRow")
            // `.subjects` is the level `openTopicIndex()` selects.
            .browseOpenDoorMark(isOpen(.subjects))
            .accessibilityLabel(
                String(localized: "browser.corpus.subjects.a11y",
                       defaultValue: "Browse subjects across the whole series")
            )
            .help(String(localized: "browser.corpus.subjects.help",
                         defaultValue: "Browse an index of the subjects across the whole series — including volumes you have not downloaded. Tap one to see its reach and find documents on it"))
        }
    }

    // MARK: - Browse by (the axis doors, 2a)

    /// The axis doors: the double-width Subseries tile above the two-column grid — the 2a
    /// shape, which arrived when the section reached four doors (B-2). Later sessions added
    /// their axes' tiles (Archives in B-5, Clusters in B-7, the editors' annotations in lane C
    /// of their design, a full-width door below the grid until 2026-11-10). The grid fills row
    /// by row, so the tiles' order in the source is its layout: All Volumes and
    /// Administrations, Editors and Annotations, Archives and Clusters. The tiles paint their
    /// own cards because the section's one row clears the grouped-list chrome to host the
    /// grid — and, for the same reason, their own open mark (`isOpen:`, #1431), where a row
    /// takes `.browseOpenDoorMark(_:)`.
    private var browseBySection: some View {
        Section(header: Text(String(localized: "browser.corpus.browseBy.header",
                                    defaultValue: "Browse by"))) {
            VStack(spacing: 10) {
                BrowseAxisTile(
                    title: String(localized: "browser.corpus.tile.subseries", defaultValue: "Subseries"),
                    caption: subseriesTileCaption,
                    systemImage: "books.vertical",
                    spokenLabel: String(localized: "browser.corpus.tile.subseries.a11y",
                                        defaultValue: "Browse by subseries"),
                    accessibilityIdentifier: "browse.root.subseriesTile",
                    isOpen: isOpen(.subseriesIndex)
                ) {
                    vm.select(.subseriesIndex)
                    #if DEBUG
                    print("[BrowserView] Navigate → subseries directory")
                    #endif
                }
                .help(String(localized: "browser.corpus.tile.subseries.help",
                             defaultValue: "Browse the series era by era — every subseries with its volumes"))

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())],
                          spacing: 10) {
                    // Its picture is a list, since it's the whole series in one. The filter's is the toolbar button's (#2421).
                    BrowseAxisGridTile(
                        title: String(localized: "browser.corpus.tile.catalogue",
                                      defaultValue: "All Volumes"),
                        systemImage: "list.bullet.rectangle",
                        spokenLabel: String(localized: "browser.corpus.tile.catalogue.a11y",
                                            defaultValue: "Browse all volumes"),
                        accessibilityIdentifier: "browse.root.catalogueTile",
                        isOpen: isOpen(.catalogue)
                    ) {
                        vm.select(.catalogue)
                        #if DEBUG
                        print("[BrowserView] Navigate → All Volumes catalogue")
                        #endif
                    }
                    .help(String(localized: "browser.corpus.tile.catalogue.help",
                                 defaultValue: "One catalog of every volume: search it, or arrange it by title, publication year, era, or length."))

                    BrowseAxisGridTile(
                        title: String(localized: "browser.corpus.tile.administrations",
                                      defaultValue: "Administrations"),
                        systemImage: "building.columns",
                        spokenLabel: String(localized: "browser.corpus.tile.administrations.a11y",
                                            defaultValue: "Browse by administration"),
                        accessibilityIdentifier: "browse.root.administrationsTile",
                        isOpen: isOpen(.administrations)
                    ) {
                        vm.select(.administrations)
                        #if DEBUG
                        print("[BrowserView] Navigate → administrations index")
                        #endif
                    }
                    .help(String(localized: "browser.corpus.tile.administrations.help",
                                 defaultValue: "Volumes filed by the presidency their documents cover"))

                    BrowseAxisGridTile(
                        title: String(localized: "browser.corpus.tile.editors",
                                      defaultValue: "Editors"),
                        systemImage: "person.text.rectangle",
                        spokenLabel: String(localized: "browser.corpus.tile.editors.a11y",
                                            defaultValue: "Browse by editor"),
                        accessibilityIdentifier: "browse.root.editorsTile",
                        isOpen: isOpen(.editors)
                    ) {
                        vm.select(.editors)
                        #if DEBUG
                        print("[BrowserView] Navigate → editors index")
                        #endif
                    }
                    .help(String(localized: "browser.corpus.tile.editors.help",
                                 defaultValue: "Volumes filed by the editors named on their title pages"))

                    // "Annotations", not the axis's own "Editors’ Annotations": a grid tile holds one
                    // line, and in the iPad's 340 pt list pane a title has 83 to 94 pt beside its icon
                    // (iPad Pro 13-inch: tiles of 145 pt beside the tab sidebar and 149 without it on
                    // iPadOS 26.5 and 27.0, and of 151 on 27.2). The full name needs 99 even at the
                    // tile's 70% minimum scale, and "Annotations" 80 at full size (Core Text, 14 pt medium).
                    // VoiceOver hears the full name from the label; the level it opens is titled in full.
                    BrowseAxisGridTile(
                        title: String(localized: "browser.corpus.tile.annotations",
                                      defaultValue: "Annotations"),
                        systemImage: "pencil.line",
                        spokenLabel: String(localized: "browser.corpus.tile.annotations.a11y",
                                            defaultValue: "Browse by editors' annotations"),
                        accessibilityIdentifier: "browse.root.annotationsTile",
                        isOpen: isOpen(.annotations)
                    ) {
                        vm.select(.annotations)
                        #if DEBUG
                        print("[BrowserView] Navigate → editors' annotations axis")
                        #endif
                    }
                    .help(String(localized: "browser.corpus.tile.annotations.help",
                                 defaultValue: "Volumes categorized by what their editors annotated — people tagged, source notes, classification and more — and the era each practice became standard"))

                    BrowseAxisGridTile(
                        title: String(localized: "browser.corpus.tile.archives",
                                      defaultValue: "Archives"),
                        systemImage: "archivebox",
                        spokenLabel: String(localized: "browser.corpus.tile.archives.a11y",
                                            defaultValue: "Browse by archival provenance"),
                        accessibilityIdentifier: "browse.root.archivesTile",
                        isOpen: isOpen(.archives)
                    ) {
                        vm.select(.archives)
                        #if DEBUG
                        print("[BrowserView] Navigate → archives axis")
                        #endif
                    }
                    .help(String(localized: "browser.corpus.tile.archives.help",
                                 defaultValue: "Volumes filed by the type of source their documents cite, and the archival collections and central-file classes that FRUS drew on"))

                    BrowseAxisGridTile(
                        title: String(localized: "browser.corpus.tile.clusters",
                                      defaultValue: "Clusters"),
                        systemImage: SemanticGlyph.clusters,
                        spokenLabel: String(localized: "browser.corpus.tile.clusters.a11y",
                                            defaultValue: "Browse by semantic cluster"),
                        accessibilityIdentifier: "browse.root.clustersTile",
                        isOpen: isOpen(.clusters)
                    ) {
                        vm.select(.clusters)
                        #if DEBUG
                        print("[BrowserView] Navigate → clusters axis")
                        #endif
                    }
                    .help(String(localized: "browser.corpus.tile.clusters.help",
                                 defaultValue: "Documents grouped by the language they share, computed from the text — labels are sampled terms, not subject headings"))
                }
            }
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        }
    }

    // MARK: - Your sets (#1051 B-3)

    /// The user's own collections of the corpus — My Scopes now, Working Corpora with B-4.
    /// Rows, not tiles: the 1d/2a design keeps Your Sets as a row section with counts.
    private var yourSetsSection: some View {
        Section(header: Text(String(localized: "browser.corpus.yourSets.header",
                                    defaultValue: "Your sets"))) {
            Button {
                vm.select(.scopes)
                #if DEBUG
                print("[BrowserView] Navigate → my scopes")
                #endif
            } label: {
                HStack {
                    Label(
                        String(localized: "browser.corpus.scopes", defaultValue: "My Scopes"),
                        systemImage: "square.stack.3d.up"
                    )
                    .foregroundStyle(.primary)
                    Spacer(minLength: 8)
                    if !scopes.isEmpty {
                        Text("\(scopes.count)")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                }
                // Both modifiers, in this order — see the People row's A/B measurement.
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("browse.root.scopesRow")
            .browseOpenDoorMark(isOpen(.scopes))
            .accessibilityLabel(
                String(localized: "browser.corpus.scopes.a11y",
                       defaultValue: "Browse your custom volume scopes")
            )
            .help(String(localized: "browser.corpus.scopes.help",
                         defaultValue: "Volume sets you assemble yourself — browse, edit, or narrow the subseries list to one"))

            Button {
                vm.select(.corpora)
                #if DEBUG
                print("[BrowserView] Navigate → working corpora")
                #endif
            } label: {
                HStack {
                    Label(
                        String(localized: "browser.corpus.corpora", defaultValue: "Working Corpora"),
                        systemImage: "tray.full"
                    )
                    .foregroundStyle(.primary)
                    Spacer(minLength: 8)
                    if !corpora.isEmpty {
                        Text("\(corpora.count)")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                }
                // Both modifiers, in this order — see the People row's A/B measurement.
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("browse.root.corporaRow")
            .browseOpenDoorMark(isOpen(.corpora))
            .accessibilityLabel(
                String(localized: "browser.corpus.corpora.a11y",
                       defaultValue: "Browse your working corpora")
            )
            .help(String(localized: "browser.corpus.corpora.help",
                         defaultValue: "Fixed document sets captured from Search results or the semantic map — browse each one’s documents, grouped by volume"))
        }
    }

    /// "553 volumes by era, 1861–1989", or — while the subseries hierarchy is narrowed to a scope —
    /// "Browsing within: <scope> · 12 volumes by era, 1945–1961" (#1364; a span names each era's
    /// FIRST year, so a scope ending in the 1961-63 volumes ends at 1961). The filter is resolved
    /// exactly as `SubseriesDirectoryView` resolves it, so the tile counts the volumes the filter
    /// leaves in the list it opens. It follows the toolbar's downloaded-only filter too (L186, #2421),
    /// which also outlasts a relaunch and also narrows that list.
    /// The rule lives on `ScopeAxis`, NOT here: a `View`'s statics are MainActor-isolated, so a
    /// helper parked on the view type crashes a nonisolated test that calls it (the
    /// move-the-rule-don't-annotate lesson).
    private var subseriesTileCaption: String {
        ScopeAxis.subseriesTileCaption(
            volumes: vm.allVolumes,
            state: ScopeAxis.filterState(
                filterId: appState.browseScopeFilterId,
                scopes: scopes,
                manifestIds: Set(vm.allVolumes.map(\.volumeId))
            ),
            // Until the download manager has booted no volume reads as downloaded.
            isDownloaded: vm.filterDownloadedOnly && vm.downloadManager != nil ? { vm.isDownloaded($0) } : nil
        )
    }
}

// MARK: - NoMatchingVolumesSection

/// What a search for a volume says when it finds none: at Browse's root, and in All Volumes and a scope's Add Volumes,
/// which are one list (L186, #2355: that list went blank).
///
/// Version history:
///   1.0 — L186: moved out of `CorpusView`, for `VolumeCatalogueView` to say too
struct NoMatchingVolumesSection: View {
    var body: some View {
        Section(header: Text(String(localized: "browser.corpus.search.none", defaultValue: "No Matching Volumes"))) {
            Text(String(localized: "browser.corpus.search.emptyDetail",
                        defaultValue: "No volume title or number matches this search."))
                .foregroundStyle(.secondary)
                .font(.callout)
                .accessibilityIdentifier("browse.search.none")
        }
    }
}

// MARK: - BrowseTileChrome

/// The card ground the axis tiles paint, since their section row clears the grouped-list
/// chrome to host the 2a grid. A tile whose level is open paints `BrowseOpenDoor.fill` in its
/// place (#1431, `BrowseOpenDoor.tileFill(isOpen:)`).
enum BrowseTileChrome {
    /// The tile card color — the grouped list's own card color, so the tiles read as
    /// native rows that happen to sit in a grid.
    static var cardColor: Color {
        #if os(iOS)
        Color(uiColor: .secondarySystemGroupedBackground)
        #else
        Color(nsColor: .controlBackgroundColor)
        #endif
    }
}

// MARK: - BrowseOpenDoor

/// The mark a door on Browse's corpus root wears while the level it opened is on screen beside it
/// (#1431).
///
/// ## Where a door can be open
/// Only in the iPad two-pane, where `CorpusView` stays on screen as the list pane beside the level a
/// door opened. The single-column stack pushes the level over the root, so nothing stays beside it
/// to mark, and `BrowserView.stackLayout` hands `CorpusView` no open level at all.
///
/// ## Which door is open
/// The one whose level is `vm.navigationPath.first` — the ROOT of the path, not its end. Every door
/// calls `BrowserViewModel.select(_:)`, which assigns the path, and whatever the reader then opens
/// inside that level is appended after it, so the first element names the door the detail pane was
/// opened from however deep the reader has gone. A hand-off that makes its level the root marks that
/// level's door as a tap would — a topic always does (`consumePendingSubjectExplorer` selects
/// `.subjects`), a volume or a document only onto an empty path, since those two append — so the
/// Topics row, the search result for a volume the search is showing, or the Continue reading row for
/// its own document is marked. One appended onto a longer path leaves the root, and its mark, where
/// they were. Browse Within This Scope (#1364, `BrowseScopesLevel.browseWithin`) is such a hand-off
/// and adds no door of its own: it selects `.subseriesIndex`, so the mark moves from My Scopes to the
/// Subseries tile, whose caption then names the scope the list beside it is narrowed to.
/// `BrowseRootOpenMarkSourceTests` requires every root selection outside `CorpusView` to land a
/// level one of the doors it always draws opens, so no hand-off opens a level nothing marks.
///
/// ## The one door that has to hold on to what it opened
/// Every other door's level is fixed. The Continue reading row names a document, and it used to name
/// the reading history's NEWEST — which moves, because `DocumentView` writes an entry on every load.
/// A cross-reference followed from the resumed document is appended, leaving the root where it was,
/// but the document it leads to becomes the newest read; so does a document read in another tab. The
/// row then named that newer document, and no door was marked while the detail pane still sat under
/// the one it had opened (#1431's review, round 1). So while the root is a document the row can
/// offer, the row offers THAT document — `resumeEntry(in:root:ids:isIndexed:)` — and stays marked
/// however deep the reader goes, and tapping it returns to it, as tapping any open door returns to
/// its level. Wherever the root is not such a document — the stack, the Mac, any other door — it
/// offers the newest read, as it always did.
///
/// ## The look
/// Rows take `ResearchView.sidebarRow`'s selected-row fill (#1362), `ReferenceListPanel.nodeRow`'s
/// before it, so an open door reads the same in both two-panes. The "Browse by" tiles cannot take a
/// row fill: their shared row clears its background to host the grid, and each tile paints its own
/// card. So an open tile paints the same fill on its card in place of the card colour. It lands on
/// the same list background a row's fill does, which is what makes an open tile and an open row
/// read alike. Both announce `.isSelected`, which is what VoiceOver says and all a UI test can read.
///
/// Version history:
///   1.0 — #1431: initial implementation
///   1.1 — #1431 review, round 1: `resumeEntry(in:root:ids:isIndexed:)` keeps the Continue reading row
///          on the document it opened
///   1.2 — #1431, on merging #1364: Browse Within This Scope is named as a hand-off, not a door
enum BrowseOpenDoor {

    /// The open door's fill: the accent colour at 12%, Research's selected-row fill (#1362).
    static let fill = Color.accentColor.opacity(0.12)

    /// A "Browse by" tile's card: the open fill while its level is open, the card colour otherwise.
    ///
    /// - Parameter isOpen: Whether the tile's level is the open root.
    /// - Returns: The colour the tile paints its card.
    static func tileFill(isOpen: Bool) -> Color {
        isOpen ? fill : BrowseTileChrome.cardColor
    }

    /// Whether the "Continue reading" row's document is the open root.
    ///
    /// **Both ids, never `root == .document(entry)`.** `BrowserLevel`'s equality compares a document
    /// by its `documentId` alone, and document ids repeat across volumes — 543 of the local corpus's
    /// 744 volume files carry an `xml:id="d5"` — so that comparison would mark the row while another
    /// volume's document of the same id is open.
    ///
    /// - Parameters:
    ///   - volumeId: The row's document's volume.
    ///   - documentId: The row's document's id within that volume.
    ///   - root: The open root, `vm.navigationPath.first`, or `nil` when nothing is open.
    /// - Returns: `true` only while that document, in that volume, is the root.
    static func opensDocument(volumeId: String, documentId: String,
                              root: BrowserViewModel.BrowserLevel?) -> Bool {
        guard case .document(let open) = root else { return false }
        return open.volumeId == volumeId && open.documentId == documentId
    }

    /// The reading-history entry the "Continue reading" row offers: while the open root is a document
    /// the history holds in an indexed volume, that document's newest entry; otherwise the newest entry
    /// in an indexed volume, which is all the row offered before — see "The one door that has to hold
    /// on to what it opened" above.
    ///
    /// Generic over the entry so a test can drive it without a SwiftData store; the row hands it its
    /// `ReadingHistoryEntry` query, newest first.
    ///
    /// - Parameters:
    ///   - history: The reading history, newest first.
    ///   - root: The open root, `vm.navigationPath.first`, or `nil` wherever nothing sits beside the row.
    ///   - ids: An entry's volume and document ids.
    ///   - isIndexed: Whether a volume is still in the index — the offer's own filter, applied to the
    ///     root's document too, so the row never offers a read it would otherwise refuse.
    /// - Returns: The entry to offer, or `nil` when the history holds none in an indexed volume.
    static func resumeEntry<Entry>(in history: [Entry], root: BrowserViewModel.BrowserLevel?,
                                   ids: (Entry) -> (volumeId: String, documentId: String),
                                   isIndexed: (String) -> Bool) -> Entry? {
        if case .document = root, let open = history.first(where: { entry in
            let (volumeId, documentId) = ids(entry)
            return isIndexed(volumeId) && opensDocument(volumeId: volumeId, documentId: documentId, root: root)
        }) {
            return open
        }
        return history.first { isIndexed(ids($0).volumeId) }
    }
}

/// A corpus-root door row's open mark (#1431): `BrowseOpenDoor.fill` behind the row and the
/// `.isSelected` trait, both on one condition. Applied through `View.browseOpenDoorMark(_:)`.
///
/// **Both halves live here so that no row can wear one without the other.** A fill changes no trait,
/// so a row that lost its fill would still pass every UI test. `BrowseRootOpenMarkSourceTests`
/// requires each door row to call this, and `ResearchSidebarOpenMarkSourceTests`' sweep requires this
/// body to pair the two.
struct BrowseOpenDoorMark: ViewModifier {

    /// Whether the row's level is the open root.
    let isOpen: Bool

    /// The row, with the fill and the trait while open, and untouched otherwise.
    func body(content: Content) -> some View {
        content
            .accessibilityAddTraits(isOpen ? .isSelected : [])
            .listRowBackground(isOpen ? BrowseOpenDoor.fill : nil)
    }
}

extension View {
    /// Marks a corpus-root door row as open while `isOpen` (#1431) — see `BrowseOpenDoorMark`.
    ///
    /// - Parameter isOpen: Whether the row's level is the open root.
    /// - Returns: The row, marked while open.
    func browseOpenDoorMark(_ isOpen: Bool) -> some View {
        self.modifier(BrowseOpenDoorMark(isOpen: isOpen))
    }
}

// MARK: - BrowseAxisTile

/// The double-width "Browse by" door on the corpus root (#1051 2a): icon, title, caption,
/// chevron — the Subseries tile's shape, whose width and count copy carry the hierarchy's
/// primacy (the trade Q-9 signed off). The action assigns the path via `vm.select` at the
/// call site — root doors assign, never append.
///
/// The caption is also the button's accessibility VALUE. The tile's label is its `spokenLabel`
/// ("Browse by subseries"), and a label replaces the children VoiceOver would otherwise read, so
/// without the value the caption — and with it the "Browsing within" filter it reports — was on
/// screen and silent.
///
/// Version history:
///   1.0 — #1051 B-1: initial implementation
///   1.1 — #1051 B-2: paints its own card (the section row's chrome is cleared for the
///          2a grid)
///   1.2 — #1364: the caption is the accessibility value
///   1.3 — #1431: `isOpen` paints the card with `BrowseOpenDoor.fill` and announces `.isSelected`
///          while the tile's level is open in the iPad two-pane's detail
///   1.4 — L21 (UI review A11Y-5, #1921): `spokenLabel`, which the tile sets as its label with its
///          title and that label as its input labels (`BrowseTileInputLabels`)
struct BrowseAxisTile: View {
    let title: String
    let caption: String
    let systemImage: String
    /// What VoiceOver says for the tile ("Browse by subseries"). Voice Control takes it as the
    /// tile's second name, after the title it shows (`BrowseTileInputLabels`).
    let spokenLabel: String
    var accessibilityIdentifier: String? = nil
    /// Whether the tile's level is the one open beside it in the iPad two-pane (#1431) — the card
    /// takes `BrowseOpenDoor.fill` and the button announces `.isSelected`. `false` everywhere else.
    var isOpen: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: systemImage)
                    .font(.system(size: 21))
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 30)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.primary)
                    Text(caption)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
            // Both modifiers, in this order — the #312 full-row tap-target idiom.
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            // #1431: the open fill replaces the card colour — see `BrowseOpenDoor`, "The look".
            .background(BrowseOpenDoor.tileFill(isOpen: isOpen),
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(spokenLabel)
        .accessibilityInputLabels(BrowseTileInputLabels.names(title: title, spokenLabel: spokenLabel))
        .accessibilityValue(caption)
        .accessibilityAddTraits(isOpen ? .isSelected : [])
        .modifier(OptionalAccessibilityIdentifier(identifier: accessibilityIdentifier))
    }
}

// MARK: - BrowseAxisGridTile

/// One half-width "Browse by" door in the 2a grid: icon plus a single-line label
/// (the 1d/2a tile shape — 21pt icon, 14pt medium label, radius-12 card).
///
/// Version history:
///   1.0 — #1051 B-2: initial implementation
///   1.1 — #1431: `isOpen`, as on `BrowseAxisTile`
///   1.2 — L21 (UI review A11Y-5, #1921): `spokenLabel`, as on `BrowseAxisTile`
///   1.3 — L165 (the owner's answer 732): *Administrations* is drawn whole in the iPad's list pane, where it read
///          *Administrati…*: no spacer after the title, and a title may shrink to 70%, not 85%
struct BrowseAxisGridTile: View {
    let title: String
    let systemImage: String
    /// What VoiceOver says for the tile ("Browse by archival provenance"). Voice Control takes it
    /// as the tile's second name, after the title it shows (`BrowseTileInputLabels`).
    let spokenLabel: String
    var accessibilityIdentifier: String? = nil
    /// Whether the tile's level is the one open beside it in the iPad two-pane (#1431) — the card
    /// takes `BrowseOpenDoor.fill` and the button announces `.isSelected`. `false` everywhere else.
    var isOpen: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: systemImage)
                    .font(.system(size: 21))
                    .foregroundStyle(Color.accentColor)
                    .accessibilityHidden(true)
                // *Administrations* is drawn at about 78% in the narrowest tile, 145 pt wide beside the tab sidebar on
                // iPadOS 26.5 and 27.0, and smaller there with Bold Text. The others are drawn at full size (L165).
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 14)
            // Both modifiers, in this order — the #312 full-row tap-target idiom. The frame alone sets the row to the
            // leading edge: a spacer after the title pushed nothing, and took 8 pt from it (L165).
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            // #1431: the open fill replaces the card colour — see `BrowseOpenDoor`, "The look".
            .background(BrowseOpenDoor.tileFill(isOpen: isOpen),
                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(spokenLabel)
        .accessibilityInputLabels(BrowseTileInputLabels.names(title: title, spokenLabel: spokenLabel))
        .accessibilityAddTraits(isOpen ? .isSelected : [])
        .modifier(OptionalAccessibilityIdentifier(identifier: accessibilityIdentifier))
    }
}

// MARK: - BrowseTileInputLabels

/// The names Voice Control and Full Keyboard Access know a Browse tile by (L21, UI review A11Y-5,
/// #1921): the word on the tile, then what VoiceOver says.
///
/// A control's input labels default to its accessibility label, and four of the seven tiles' labels
/// do not hold the word the tile shows: Administrations ("Browse by administration"), Editors
/// ("Browse by editor"), Archives ("Browse by archival provenance") and Clusters ("Browse by
/// semantic cluster"). So a reader who said "Tap Archives", the word on the screen, was answered
/// with nothing (WCAG 2.5.3, Label in Name, Level A). The rule `ArchivesArrangementControls`' Sort
/// menu already follows. The title comes first because Voice Control's *Show Names* draws the first
/// input label; the spoken label stays a name, so "Tap Browse by archival provenance" still works.
enum BrowseTileInputLabels {

    /// The tile's input labels.
    ///
    /// - Parameters:
    ///   - title: The word on the tile.
    ///   - spokenLabel: What VoiceOver says for it.
    /// - Returns: The title, then the spoken label when it differs.
    static func names(title: String, spokenLabel: String) -> [String] {
        spokenLabel == title ? [title] : [title, spokenLabel]
    }
}

/// What `CorpusView` writes to its navigation bar, applied as one unit or not at all (#1367).
///
/// Three modifiers behind one switch, because they fail together: any one of them written from
/// the two-pane's list pane reaches the bar over both panes. See
/// `CorpusView.showsNavigationChrome`.
///
/// The switch chooses between two views, so `isShown` must be fixed for the call site — every
/// caller passes a constant. A value that changed at runtime would rebuild the whole corpus list,
/// which is what `WorkingOnSubtitleModifier`'s old `if/else` did on every project switch (#1367
/// review).
private struct CorpusNavigationChrome: ViewModifier {

    /// Whether the title, the large display mode and the research question are written.
    let isShown: Bool

    /// The chrome, or the content untouched.
    func body(content: Content) -> some View {
        if isShown {
            content
                .navigationTitle(String(localized: "browser.corpus.title", defaultValue: "FRUS Corpus"))
                #if os(iOS)
                .navigationBarTitleDisplayMode(.large)
                #endif
                // #377 Phase 5: on regular-width iPad the top-inset "Working on:" banner is
                // suppressed (it collides with the floating tab bar, #238); the research question
                // is this subtitle instead.
                .workingOnSubtitle()
        } else {
            content
        }
    }
}

/// Applies an accessibility identifier only when one is provided.
private struct OptionalAccessibilityIdentifier: ViewModifier {
    let identifier: String?

    func body(content: Content) -> some View {
        if let identifier {
            content.accessibilityIdentifier(identifier)
        } else {
            content
        }
    }
}
