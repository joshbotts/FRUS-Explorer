// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import SwiftData

// MARK: - ResearchRailTool

/// A document-scoped tool the Research rail asks its host to open (Phase D iOS routing).
///
/// On macOS every tile self-opens a window or popover, so this is unused there. On iOS the tiles have
/// no `openWindow`, and the target presentations (citation sheet, Source Explorer, cross-reference
/// graph, Related list, the word-cloud hand-off, the summarize prompt picker) are owned by
/// `DocumentView` — so the rail signals intent through `onOpenTool` and the host presents. `share`
/// is deliberately absent: it stays self-owned in the rail (a popover on macOS, a `Menu` on iOS).
enum ResearchRailTool {
    /// Cite this document (iOS: the `.citation` sheet).
    case cite
    /// Word cloud of this document's terms (iOS: `appState.pendingWordCloud`).
    case wordCloud
    /// Resolve the source note in the Source Explorer.
    case sources
    /// This document's cross-reference graph.
    case graph
    /// Find related documents.
    case related
    /// Open Series Maps on one of its three maps, *Meaning*, *Timeline* or *Cross-References*, with this document
    /// held on each (row L147, #2272, the owner's answer 674: the *On the Map* menu).
    case semanticMap(SeriesViewsModel.Kind)
    /// Open Chronology on the days around this document (row L147, #2276): a window where there is one, else the
    /// reader's `.chronology` sheet.
    case chronology(ChronologyParameters)
    /// Generate a summary (iOS: the `.summarizePromptPicker` sheet).
    case summarize
    /// Open the Topic index at one of this document's topics (iOS: close the rail sheet, hand the
    /// request to Browse, and switch to it). The index is a Browse-tab level and a document can be
    /// read in any tab, so only the host can make the tap visible — handed off from the rail, it
    /// replaced Browse's path out of sight (2026-09-11).
    case topic(SubjectExplorerRequest)
}

// MARK: - RailFocusStop

/// A control of the Research rail that keyboard focus can land on, which the rail scrolls into view when it does
/// (L87, #2134). Each is named by what it opens or acts on, so that a stop keeps its name while the rail redraws.
enum RailFocusStop: Hashable {
    /// The header's ⓘ button, the document tools' explanations.
    case toolsInfo
    /// A tool's tile, by its title.
    case tile(String)
    /// An accordion's header, by its title.
    case header(String)
    /// A topic's chip, by the topic's reference.
    case topic(String)
    /// The topics' "+N more".
    case moreTopics
    /// A research note's row.
    case note(UUID)
    /// "Add Note to Highlight".
    case addNoteToHighlight
    /// "Add Note".
    case addNote
    /// A highlight's row.
    case highlight(UUID)
    /// The … of a highlight's row.
    case highlightMenu(UUID)
    /// The highlights' "+N more".
    case moreHighlights
    /// An applied tag's chip.
    case tag(UUID)
    /// The tags' add button.
    case addTag
    /// "Add to Collection".
    case addToCollection
}

extension View {
    /// Marks this control as a stop the rail scrolls to when keyboard focus lands on it (L87).
    func railStop(_ stop: RailFocusStop, _ focus: FocusState<RailFocusStop?>.Binding) -> some View {
        focused(focus, equals: stop).id(stop)
    }
}

// MARK: - ResearchRailView

/// The trailing **Research rail** — the shared document research surface introduced by the
/// Research-rail redesign (Phase C1). It replaces the macOS research strip + bottom accordion with
/// one panel: a `RESEARCH` header, a three-column grid of document-scoped action tiles, and a stack
/// of expandable accordions (Topics · Summary · Notes · Highlights · Tags · Collections).
///
/// ## Ownership
/// The rail is largely self-contained — it owns its tile actions (macOS windows/popovers), its tag
/// and collection pickers, and re-declares the notes/highlights/tags/collection-membership `@Query`s from
/// `entry`. Note *editing* is injected (`onAddNote`/`onEditNote`), because it differs by
/// platform (macOS opens the note-composer window; iOS presents a sheet) and is shared with the
/// ⌘⇧N Document-menu command. So is what a highlight's row asks of the page (`onGoToHighlight`,
/// `onReviewChanges`; L216).
///
/// ## Platform status
/// C1 mounted the rail on macOS (inside `MacDocumentView.webKitDocumentView`), where the tiles open
/// their own windows and popovers. Phase D mounted it on iOS through `DocumentView.researchRail(vm:)`
/// — the iPad `.inspector` and the iPhone sheet — where the tiles route through `onOpenTool`. Both
/// grids show the same eight tiles; the chrome (header, accordion headers, rows) is shared.
///
/// Owner decision D1 retired the old panels' Subjects accordion; #308 restored it at document level
/// as Topics (`subjectsAccordion`). `VolumeSubjectsChips` still serves the volume pages.
struct ResearchRailView: View {

    /// The document whose research surface this rail shows.
    let entry: DocumentBrowserEntry

    /// Called after a classification override is applied or removed (#279 / W-4), so the
    /// hosting document view can reload its render model — the body's shape follows the
    /// effective classification, and a stale body beside a fresh badge would be worse than
    /// either alone.
    var onClassificationChanged: (() -> Void)? = nil

    /// The document view model — the Summary block reads its `activeSummary`.
    let vm: DocumentViewModel

    /// Opens the note composer for a new document note (macOS: window; iOS: sheet — Phase D).
    let onAddNote: () -> Void

    /// Opens the note composer to edit an existing note.
    let onEditNote: (ResearchNote) -> Void

    /// The just-created highlight awaiting an optional linked note, or `nil`. When non-nil the Notes
    /// accordion offers a transient "Add Note to Highlight" — the macOS counterpart to the retired
    /// strip's conditional button (C1b review F1). Passed fresh each render so it appears/vanishes
    /// as the highlight is created/consumed.
    let pendingHighlightLink: UUID?

    /// Opens the note composer for a note linked back to a highlight: `pendingHighlightLink`, or one whose row asks for it.
    let onAddNoteToHighlight: (UUID) -> Void

    /// Goes to a highlight's passage on the page, once its row is chosen, and puts away a rail that covers it (L216).
    let onGoToHighlight: (DocumentHighlight) -> Void

    /// Opens the review of what a volume update changed in the document, from the row of a highlight that needs it (L216).
    let onReviewChanges: () -> Void

    /// Asks the host to open a document tool (iOS tile/summary routing — see ``ResearchRailTool``).
    /// Defaults to a no-op so the macOS mount, whose tiles self-open windows, need not pass it.
    let onOpenTool: (ResearchRailTool) -> Void

    /// Whether the rail opens at its Summary section and not at its top: where the summary's one line over an iPhone's page
    /// opened it (L201).
    let opensAtSummary: Bool

    // MARK: Environment

    @Environment(AppState.self) private var appState
    /// #338 step 2: this scene's identity, so a word-cloud hand-off is addressed to THIS window.
    @Environment(\.sceneID) private var sceneID
    @Environment(\.modelContext) private var modelContext
    // Available on both platforms: macOS opens the tile windows; iPadOS opens a second document
    // window from the rail header (D8 — Stage Manager).
    @Environment(\.openWindow) private var openWindow
    #if os(macOS)
    /// The identity of the document host this rail is mounted in (set at each host root).
    /// Tile launches stamp it as the spawned tool's provenance, so the tool's document
    /// opens route back to THIS window — the rail never needs to know which window it
    /// lives in (provenance PR 2).
    @Environment(\.documentHostID) private var documentHostID
    #endif
    #if os(iOS)
    /// Gates the rail-header "Open in New Window" icon to an iPad with windows (D8; ``AuxWindowGate``).
    @AuxWindowGate private var opensAuxWindows
    #endif

    // MARK: Accordion expansion (shared keys — survive navigation, stay in sync with any callers)

    /// Restored in #308: the key C1 orphaned when D1 retired the document-view Subjects section.
    /// Reused rather than minted fresh, so a reader who had it open before still does.
    /// Defaults CLOSED — the row is supplementary, and 24.8% of documents have no topics at all.
    @AppStorage("frus.document.researchPanel.subjects")    private var subjectsExpanded    = false
    @AppStorage("frus.document.researchPanel.summary")     private var summaryExpanded     = true
    @AppStorage("frus.document.researchPanel.notes")       private var notesExpanded       = true
    /// New in L216. Folded at first (the owner's answer 1107): the count shows either way.
    @AppStorage("frus.document.researchPanel.highlights")  private var highlightsExpanded  = false
    @AppStorage("frus.document.researchPanel.tags")        private var tagsExpanded        = false
    /// New in C1: the Collections membership accordion's expansion state.
    @AppStorage("frus.document.researchPanel.collections") private var collectionsExpanded = false
    @AppStorage(SettingsKeys.relatedAxisWeights) private var relatedWeights = AxisWeights.default

    /// Whether the topics row is showing past its cut. Per-view, not persisted: it is a reading
    /// gesture on one document, not a preference.
    @State private var showAllSubjects = false

    // MARK: Data (re-declared from `entry`)

    @Query private var documentNoteCopies: [ResearchNote]
    @Query private var documentHighlightCopies: [DocumentHighlight]
    /// The preferences record that holds what the reader calls the highlight colors (L207).
    @Query(sort: \SyncedPreferences.createdAt) private var preferences: [SyncedPreferences]
    @Query private var documentTagAssignments: [DocumentTagAssignment]
    @Query(sort: \UserTag.name) private var allUserTags: [UserTag]
    /// The document's `.document`-kind collection entries — which collections it belongs to (D5:
    /// excerpt/heading/prose/generated entries are excluded via `kind == "document"`).
    @Query private var memberships: [CollectionEntry]

    // MARK: Self-owned presentation state

    @State private var showTagPicker = false
    @State private var showAddToCollection = false
    /// #279 / W-4: the classification block's state — the effective flag (index value,
    /// overrides applied), whether an override exists, and the parsed (TEI) value it would
    /// restore to. Loaded per document, and again when its volume is indexed or removed (`indexKey`,
    /// L173); nil until known.
    @State private var effectiveIsEditorialNote: Bool?
    @State private var hasClassificationOverride = false
    @State private var parsedIsEditorialNote: Bool?
    #if os(macOS)
    @State private var showCitePopover = false
    @State private var showSharePopover = false
    #endif
    /// What the week's tile opens Chronology on, or why it has nothing to open (row L147, #2276): read from the
    /// index for each document, and again when its volume is indexed or removed (`indexKey`).
    @State private var week: RailWeek = .loading

    /// Horizontal inset for the rail's content (tighter than the full-width panel's
    /// `documentHorizontalPadding`, since the rail is ~300 pt wide).
    private let hInset: CGFloat = 14

    /// The rail's control that keyboard focus is on, among those it scrolls to (L87, #2134), or `nil`.
    @FocusState private var focusedStop: RailFocusStop?

    init(entry: DocumentBrowserEntry,
         vm: DocumentViewModel,
         pendingHighlightLink: UUID?,
         onAddNote: @escaping () -> Void,
         onEditNote: @escaping (ResearchNote) -> Void,
         onAddNoteToHighlight: @escaping (UUID) -> Void,
         onGoToHighlight: @escaping (DocumentHighlight) -> Void,
         onReviewChanges: @escaping () -> Void,
         onOpenTool: @escaping (ResearchRailTool) -> Void = { _ in },
         opensAtSummary: Bool = false,
         onClassificationChanged: (() -> Void)? = nil) {
        self.entry = entry
        self.vm = vm
        self.pendingHighlightLink = pendingHighlightLink
        self.onAddNote = onAddNote
        self.onEditNote = onEditNote
        self.onAddNoteToHighlight = onAddNoteToHighlight
        self.onGoToHighlight = onGoToHighlight
        self.onReviewChanges = onReviewChanges
        self.onOpenTool = onOpenTool
        self.opensAtSummary = opensAtSummary
        self.onClassificationChanged = onClassificationChanged
        let vId = entry.volumeId
        let dId = entry.documentId
        _documentNoteCopies = Query(
            filter: #Predicate<ResearchNote> { $0.volumeId == vId && $0.documentId == dId },
            sort: \.lastModified, order: .reverse)
        _documentHighlightCopies = Query(
            filter: #Predicate<DocumentHighlight> { $0.volumeId == vId && $0.documentId == dId },
            sort: DocumentHighlight.pageOrder)
        _documentTagAssignments = Query(
            filter: #Predicate<DocumentTagAssignment> { $0.volumeId == vId && $0.documentId == dId })
        _memberships = Query(
            filter: Self.membershipPredicate(volumeId: vId, documentId: dId),
            sort: \.sortOrder)
    }

    /// The `CollectionEntry` filter backing the Collections accordion's `memberships` `@Query`: this
    /// document's `.document`-kind entries only (owner decision D5 — headings/prose/excerpts are
    /// composed-collection structure, not memberships). Extracted so the Phase-E unit test guards the
    /// PRODUCTION predicate rather than a hand-copy that could silently drift.
    nonisolated static func membershipPredicate(volumeId: String, documentId: String) -> Predicate<CollectionEntry> {
        #Predicate<CollectionEntry> {
            $0.volumeId == volumeId && $0.documentId == documentId && $0.kind == "document"
        }
    }

    var body: some View {
        // L87 (#2134): the rail follows keyboard focus. A `ScrollView` does not scroll to the control focus moves to,
        // so with Keyboard navigation on, Tab walked down the rail's sections out of sight (R9b, 2026-12-02). Each
        // control is a stop (`railStop(_:_:)`), and the rail scrolls the one focus lands on into view.
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    header
                    tileGrid
                    // `summaryAccordion` carries its OWN leading divider (only when it renders — the
                    // section vanishes with no summarization service + no stored summary), so there's
                    // no double hairline between the tile grid and Notes on non-AI hardware (C1b F6).
                    // ABOVE Summary (#308). Carries its own leading divider, like `summaryAccordion`
                    // below it, because it VANISHES on the 24.8% of documents with no detected topics —
                    // an empty state here would be a permanent fixture on one document in four.
                    subjectsAccordion
                    summaryAccordion
                    Divider()
                    notesAccordion
                    Divider()
                    highlightsAccordion
                    Divider()
                    tagsAccordion
                    Divider()
                    collectionsAccordion
                }
            }
            .letsRowsSwipe()
            .onChange(of: focusedStop) { _, stop in
                guard let stop else { return }
                withAnimation(.easeInOut(duration: 0.15)) { proxy.scrollTo(stop) }
            }
            // Once the rail is laid out, and again where the subjects over the summary came after it.
            .task(id: documentTopics.count) {
                guard opensAtSummary else { return }
                proxy.scrollTo(RailFocusStop.header(Self.summaryTitle), anchor: .top)
            }
        }
        .task(id: indexKey) { await loadClassification() }
        .task(id: indexKey) { await loadWeek() }
        .sheet(isPresented: $showTagPicker) {
            UserTagPickerSheet(
                entry: entry,
                indexingPipeline: appState.indexingPipeline,
                initialTagIds: Set(documentTagAssignments.map(\.tagId)))
        }
        .sheet(isPresented: $showAddToCollection) {
            CollectionPickerSheet(entry: entry)
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            Text(String(localized: "researchRail.header", defaultValue: "Research"))
                .font(.system(size: FRUSTheme.sectionLabelSize, weight: FRUSTheme.sectionLabelWeight))
                .kerning(FRUSTheme.sectionLabelKerning)
                .textCase(.uppercase)
                .foregroundStyle(.tertiary)
            Spacer()
            // UI review F-9. The tile captions are `.caption2`, and the sentence explaining
            // each one reached only a Mac pointer: `.help` renders a tooltip on macOS alone. It is
            // not inert on iOS — the SDK documents it as setting the accessibility hint, so
            // VoiceOver has always spoken these — but a *sighted* iPad reader had no way to get
            // them. This button is that way, and it costs no new copy: the rows are the same
            // `RailTileCopy` values the tiles are built from.
            //
            // A `FeatureInfoButton`, deliberately, NOT a TipKit tip. `DocumentView`'s note on
            // `.popoverTip(isPhone ? ResearchRailTip() : nil)` records what a tip in the iPad
            // reader did: presented during the same main-thread pass that reflows the inspector
            // and inserts the WKWebView, it drove a view-graph update loop — 90s of CPU in 101s
            // and a `scene-update` watchdog kill at 10s. This popover is user-initiated, so it
            // cannot present during that reflow.
            // #279 follow-up (owner decision): the classification override control lives
            // INSIDE this info popover rather than as a rail section — metadata-grade, one
            // step removed from the everyday research surfaces.
            FeatureInfoButton(heading: Self.toolsInfoHeading, items: RailTileCopy.infoItems) {
                ClassificationInfoSection(
                    effectiveIsEditorialNote: effectiveIsEditorialNote,
                    hasOverride: hasClassificationOverride,
                    parsedIsEditorialNote: displayedParsedIsEditorialNote,
                    reclassifyTitle: reclassifyTitle,
                    onConfirm: { await applyReclassification() })
            }
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .railStop(.toolsInfo, $focusedStop)
                #if os(iOS)
                // Beside the next button, whose middle then stands 44 points from this one's, so that each has as much to touch
                // (L201, #2428). They stood 8 points apart, and each was as large as its glyph.
                .padding(.trailing, opensAuxWindows ? 20 : 0)
                #endif
            #if os(iOS)
            // D8: the rail header is the iPad "Open in New Window" home (Stage Manager). Hidden on
            // every phone, the iPhone Duo included — ``AuxWindowGate`` answers false there (D1).
            if opensAuxWindows {
                Button {
                    appState.openAuxWindow(DocumentWindowID(
                        volumeId: entry.volumeId,
                        documentId: entry.documentId,
                        header: vm.documentTitle ?? entry.header), from: sceneID, using: openWindow)
                } label: {
                    Image(systemName: "rectangle.badge.plus")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .minimumHitTarget()
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "researchRail.openInNewWindow.a11y",
                                           defaultValue: "Open document in a new window"))
            }
            #endif
        }
        .padding(.horizontal, hInset)
        .padding(.top, 12)
        .padding(.bottom, 8)
    }

    // MARK: - Tile grid

    private var tileGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), spacing: 6) {
            #if os(macOS)
            railTile("quote.closing", RailTileCopy.cite) {
                showCitePopover = true
            }
            .popover(isPresented: $showCitePopover, arrowEdge: .bottom) {
                CitationPopoverView(entry: entry)
            }
            railTile(WordCloudGlyph.symbol, RailTileCopy.wordCloud, action: openWordCloud)
            railTile("archivebox", RailTileCopy.sources, action: openSources)
            railTile("point.3.connected.trianglepath.dotted", RailTileCopy.graph, action: openGraph)
            railTile("doc.on.doc", RailTileCopy.related, action: openRelated)
            seriesMapsMenu {
                tileLabel(SemanticGlyph.document, RailTileCopy.semanticMap.title)
            }
            railTile(RailTileCopy.weekGlyph, RailTileCopy.week, unavailable: week.unavailableReason,
                     action: openWeek)
            .accessibilityIdentifier(RailTileCopy.weekIdentifier)
            railTile("square.and.arrow.up", RailTileCopy.share) {
                showSharePopover = true
            }
            .popover(isPresented: $showSharePopover, arrowEdge: .bottom) {
                DocumentSharePopover(entry: entry)
            }
            #endif
            #if os(iOS)
            // iOS has no `openWindow` for the reading-scoped tools, so the tiles route through the
            // host (`onOpenTool` → `DocumentView`'s existing sheet/window presentations). Share is the
            // exception — it's a `Menu`, so it stays self-owned here (mirroring the macOS Share tile).
            // On the Map is a menu too since L147, whose three maps route through the host.
            railTile("quote.closing", RailTileCopy.cite) { onOpenTool(.cite) }
            railTile(WordCloudGlyph.symbol, RailTileCopy.wordCloud) { onOpenTool(.wordCloud) }
            railTile("archivebox", RailTileCopy.sources) { onOpenTool(.sources) }
            railTile("point.3.connected.trianglepath.dotted", RailTileCopy.graph) { onOpenTool(.graph) }
            railTile("doc.on.doc", RailTileCopy.related) { onOpenTool(.related) }
            seriesMapsMenu {
                tileLabel(SemanticGlyph.document, RailTileCopy.semanticMap.title)
            }
            railTile(RailTileCopy.weekGlyph, RailTileCopy.week, unavailable: week.unavailableReason,
                     action: openWeek)
            .accessibilityIdentifier(RailTileCopy.weekIdentifier)
            DocumentShareMenu(vm: vm) {
                tileLabel("square.and.arrow.up", RailTileCopy.share.title)
            }
            #endif
        }
        .padding(.horizontal, hInset)
        .padding(.vertical, 8)
    }

    /// Heading for the tools info popover (UI review F-9).
    static var toolsInfoHeading: String {
        String(localized: "researchRail.tools.info.heading", defaultValue: "Document tools")
    }

    /// The visual of one square grid tile — a centred glyph over a caption on a subtle rounded fill.
    /// Extracted so both the `Button` tiles and the iOS Share `Menu` tile read identically.
    private func tileLabel(_ glyph: String, _ label: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: glyph)
                .font(.system(size: 15))
            Text(label)
                .font(.caption2)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 7)
        .padding(.vertical, 6)
        .background(Color.secondary.opacity(0.04))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .contentShape(RoundedRectangle(cornerRadius: 8))
    }

    /// A single square grid tile: centred glyph over a caption label, on a subtle rounded fill.
    ///
    /// The explanation restores the per-tile tooltip the retired strip carried (C1b review F5) —
    /// the caption is `.caption2`, so a sentence says what the glyph does. It goes through
    /// `.controlHelp` rather than `.help` as of CW-6b (UI review F-9): `.help` renders a tooltip
    /// on macOS only, so the whole fan-out — VoiceOver hint, Large Content Viewer entry — reached
    /// nobody on iPad. `controlHelp` is this repo's own answer to that, built in Session 162 and
    /// simply never adopted here. The visible-to-a-sighted-iPad-reader half is the header's
    /// `FeatureInfoButton`; this half is everything else.
    ///
    /// The `accessibilityLabel` `controlHelp` sets is the same string the tile already displays,
    /// so the VoiceOver name is unchanged — worth stating because a blind conversion elsewhere in
    /// the app could overwrite a better-chosen label with a tooltip's subject.
    ///
    /// **A tile with nothing to open is dimmed, not hidden** (row L147, #2276): it keeps its place in the
    /// grid, so no other tile moves from one document to the next, and its reason takes its help's place,
    /// so the Mac's tooltip and VoiceOver's hint say why.
    ///
    /// - Parameters:
    ///   - glyph: The tile's SF Symbol.
    ///   - copy: Its caption and help.
    ///   - unavailable: Why it has nothing to open, or `nil` when it has.
    ///   - action: What a tap or click does.
    private func railTile(_ glyph: String, _ copy: RailTileCopy.Entry, unavailable: String? = nil,
                          action: @escaping () -> Void) -> some View {
        Button(action: action) {
            tileLabel(glyph, copy.title)
                .opacity(unavailable == nil ? 1 : 0.4)
        }
        .buttonStyle(.plain)
        .disabled(unavailable != nil)
        .controlHelp(copy.title, detail: unavailable ?? copy.detail, systemImage: glyph)
        .railStop(.tile(copy.title), $focusedStop)
    }

    /// The *On the Map* tile: a menu of Series Maps' three maps, *Meaning*, *Timeline* and *Cross-References*, each
    /// opening the window on that map with this document held on all three (row L147, #2272, the owner's answer 674:
    /// one tile with a choice, so the rail keeps its three rows).
    ///
    /// The items are named as the window's picker names its maps (`SeriesViewsModel.Kind.title`). On the Mac the menu
    /// draws as a plain tile, as the other tiles do; on iOS a menu's label takes the accent colour, as Share's does.
    /// Its name and help are the tile's, as `railTile` gives them, so VoiceOver, the Mac's tooltip and the header's
    /// info popover read it as before.
    ///
    /// - Parameter label: The tile's face, `tileLabel`, written at the call so `ResearchRailInfoItemsTests` reads it.
    /// - Returns: The menu.
    private func seriesMapsMenu(@ViewBuilder label: () -> some View) -> some View {
        Menu {
            ForEach(SeriesViewsModel.Kind.allCases) { map in
                Button(map.title) {
                    #if os(macOS)
                    openSemanticMap(map)
                    #else
                    onOpenTool(.semanticMap(map))
                    #endif
                }
            }
        } label: {
            label()
        }
        #if os(macOS)
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        #endif
        .controlHelp(RailTileCopy.semanticMap.title, detail: RailTileCopy.semanticMap.detail,
                     systemImage: SemanticGlyph.document)
        .railStop(.tile(RailTileCopy.semanticMap.title), $focusedStop)
    }

    // MARK: - Accordions

    /// The document's detected topics (#308), restoring a document-level display D1 retired.
    ///
    /// ## Why a flat chip row and not the hierarchy
    /// `DocumentSubjectIndex.hierarchy(forDocument:)` exists and groups a document's topics by
    /// category — and the data says not to use it here. Measured over the shipped index:
    /// **36.7% of tagged documents have all their topics in ONE category**, and the median document
    /// carries **2 topics spanning 2 categories**. Grouping would routinely render two headings
    /// with a single chip under each. It earns its keep only for the 18.3% carrying five or more,
    /// and paying that cost on every document to serve a sixth of them is the wrong trade.
    ///
    /// ## The cut
    /// Chips arrive IDF-descending from `subjects(forDocument:)`, so the most distinctive lead —
    /// a document tagged *War* and *Berlin blockade* opens with the one that narrows. Showing five
    /// covers **81.7%** of documents in full; the rest get a "+N more" that expands in place, which
    /// bounds the 85-topic worst case without truncating anyone silently.
    ///
    /// ## Absent, not empty
    /// The whole section vanishes when a document has no topics. That is 24.8% of the corpus —
    /// 78,537 documents — and an empty state on one document in four is furniture, not information.
    @ViewBuilder private var subjectsAccordion: some View {
        let topics = documentTopics
        if !topics.isEmpty {
            Divider()
            accordionHeader(
                title: String(localized: "panel.subjects.title", defaultValue: "Subjects"),
                badge: "\(topics.count)",
                isExpanded: $subjectsExpanded)
            if subjectsExpanded {
                Divider()
                VStack(alignment: .leading, spacing: 8) {
                    subjectChips(topics)
                    // The caption first, where the old account stood, then the chips' order (#1905).
                    Text(SubjectDataCaption.leading(String(localized: "panel.subjects.caveat",
                                                           defaultValue: "Most distinctive first.")))
                        .font(FRUSTheme.captionSmallFont)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, hInset)
                .padding(.vertical, 10)
            }
        }
    }

    /// The chips themselves, cut at five unless expanded.
    ///
    /// A chip opens the Topic index only where ``topicChipsOpenTheIndex`` allows; elsewhere it is
    /// the same chip without the tap, because the topics are still worth reading when the door is
    /// not there (#1351).
    @ViewBuilder
    private func subjectChips(_ topics: [VolumeSubjectProfiles.ResolvedSubject]) -> some View {
        let cut = 5
        let shown = showAllSubjects ? topics : Array(topics.prefix(cut))
        FlowLayout(spacing: 6) {
            ForEach(shown) { topic in
                if topicChipsOpenTheIndex {
                    Button {
                        openTopic(topic)
                    } label: {
                        FRUSTagChip(label: topic.name, style: .system)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(String(localized: "panel.subjects.chip.hint",
                                              defaultValue: "Opens this subject in the Subject index"))
                    .railStop(.topic(topic.ref), $focusedStop)
                } else {
                    FRUSTagChip(label: topic.name, style: .system)
                }
            }
            if topics.count > cut && !showAllSubjects {
                Button {
                    showAllSubjects = true
                } label: {
                    Text(String(format: String(localized: "panel.subjects.more %lld",
                                               defaultValue: "+%lld more"),
                                Int64(topics.count - cut)))
                        .font(FRUSTheme.captionFont)
                        .padding(.horizontal, FRUSTheme.tagPaddingH)
                        .padding(.vertical, FRUSTheme.tagPaddingV)
                        .foregroundStyle(Color.accentColor)
                }
                .buttonStyle(.plain)
                .railStop(.moreTopics, $focusedStop)
            }
        }
    }

    /// This document's topics, most distinctive first; `[]` when the index is absent or it has none.
    private var documentTopics: [VolumeSubjectProfiles.ResolvedSubject] {
        guard let index = DocumentSubjectStore.shared else { return [] }
        return index.subjects(forDocument: DocumentKey(volumeId: entry.volumeId,
                                                       documentId: entry.documentId))
    }

    /// Whether a topic chip opens the Topic index (#1351). Always on macOS, where the index is a
    /// window of its own that the tap brings forward. On iOS only where
    /// ``SceneID/tabHandoffOpensInFront(from:)`` says a tab hand-off lands in front of the reader —
    /// not in a popped-out document window, nor a reader inside a tool window, which have no Browse
    /// tab. It is a scene-level test: a reader pushed inside a sheet over a main window passes it,
    /// and there the index still opens beneath that sheet (see the predicate).
    private var topicChipsOpenTheIndex: Bool {
        #if os(macOS)
        true
        #else
        SceneID.tabHandoffOpensInFront(from: sceneID)
        #endif
    }

    /// Opens the Topic index at this topic — the same hand-off the volume pivot sheet uses (#1023).
    ///
    /// iOS asks the host rather than handing off from here (``ResearchRailTool/topic(_:)``): the index
    /// is a Browse-tab level, and only `DocumentView` can close the iPhone rail sheet and switch tabs.
    private func openTopic(_ topic: VolumeSubjectProfiles.ResolvedSubject) {
        let request = SubjectExplorerRequest.subject(ref: topic.ref, name: topic.name)
        #if os(macOS)
        appState.openSubjectExplorer(request, from: sceneID)
        openWindow.fronting(id: "frus.subjects")
        #else
        onOpenTool(.topic(request))
        #endif
    }

    /// The Summary section's title, by which the rail also scrolls to it.
    private static var summaryTitle: String {
        String(localized: "panel.summary.title", defaultValue: "Summary")
    }

    @ViewBuilder private var summaryAccordion: some View {
        if appState.summarizationService != nil || vm.activeSummary != nil {
            Divider()
            // A structured summary's fields on one line (*Label: text Label: text*), not its JSON.
            let preview = vm.activeSummary.map {
                String($0.plainReaderText(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines).prefix(80))
            }
            accordionHeader(
                title: Self.summaryTitle,
                badge: nil,
                isExpanded: $summaryExpanded,
                preview: preview)
            if summaryExpanded {
                Divider()
                #if os(macOS)
                SummaryBlockView(vm: vm)
                    .padding(.horizontal, hInset)
                    .padding(.vertical, 8)
                #endif
                #if os(iOS)
                // Donated from the retired `iOSResearchPanel` Summary section (Summarize's new home).
                // The generate trigger routes through the host (`.summarizePromptPicker` sheet); the
                // failure alert stays on `DocumentView` so it also shows in Read mode.
                if let summary = vm.activeSummary {
                    SummaryStripView(vm: vm, summary: summary, totalCount: vm.summaries.count, startsWhole: opensAtSummary)
                        .padding(.horizontal, hInset)
                        .padding(.vertical, 8)
                } else if let run = vm.summaryRun {
                    SummaryRunRow(run: run)
                        .padding(.horizontal, hInset)
                        .padding(.vertical, 12)
                } else if AppleIntelligenceProvider.shared.isAvailable {
                    Button {
                        onOpenTool(.summarize)
                    } label: {
                        Label(String(localized: "panel.summary.generate",
                                     defaultValue: "Summarize this Document"),
                              systemImage: "sparkles")
                            .font(.callout)
                    }
                    .buttonStyle(.borderless)
                    .disabled(vm.documentPlainText.isEmpty)
                    .padding(.horizontal, hInset)
                    .padding(.vertical, 12)
                } else {
                    HStack(spacing: 8) {
                        Image(systemName: "sparkles").foregroundStyle(.tertiary)
                        // L20 (#1920, HCD-5): why, where turning it on or waiting would do.
                        Text(AppleIntelligenceAvailability.current.unavailableSentence(
                            notEligible: String(localized: "panel.summary.unavailable",
                                                defaultValue: "Apple Intelligence is not available on this device, so new summaries cannot be generated. Summaries from your other devices still appear here via iCloud."),
                            consequence: String(localized: "panel.summary.unavailable.otherDevices",
                                                defaultValue: "Summaries from your other devices still appear here via iCloud.")))
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, hInset)
                    .padding(.vertical, 12)
                }
                #endif
            }
        }
    }

    @ViewBuilder private var notesAccordion: some View {
        accordionHeader(
            title: String(localized: "panel.notes.title", defaultValue: "Notes"),
            badge: documentNotes.isEmpty ? nil : "\(documentNotes.count)",
            isExpanded: $notesExpanded)
        if notesExpanded {
            Divider()
            VStack(alignment: .leading, spacing: 0) {
                ForEach(documentNotes) { note in
                    Button {
                        onEditNote(note)
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(note.bodyText.isEmpty
                                 ? String(localized: "panel.notes.emptyNote", defaultValue: "Empty note")
                                 : note.bodyText)
                                .font(.callout)
                                .foregroundStyle(note.bodyText.isEmpty ? .tertiary : .primary)
                                .lineLimit(3)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Text(note.lastModified ?? .now, style: .relative)
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.horizontal, hInset)
                        .padding(.vertical, 8)
                        // #312 follow-up: the inner Text already carries a greedy frame, so this
                        // only needs the shape to make the row's gaps hit-testable.
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .railStop(.note(note.id), $focusedStop)
                    Divider()
                }
                // Transient: appears right after a highlight is created (a colour chosen on the Mac
                // bar or the iOS edit menu), so the note anchors back to that highlight — the macOS
                // restoration of the retired strip's conditional "Add Note" verb (C1b review F1).
                // Not once that highlight is gone, which its row under *Highlights* can see to (L216).
                if let link = pendingHighlightLink, documentHighlightCopies.contains(where: { $0.id == link }) {
                    Button {
                        onAddNoteToHighlight(link)
                    } label: {
                        Label(String(localized: "panel.notes.addToHighlight",
                                     defaultValue: "Add Note to Highlight"),
                              systemImage: "highlighter")
                            .font(.callout)
                            .foregroundStyle(Color.accentColor)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            // #312 follow-up: frame was already here; the shape completes the pair so the
                            // whole action row is tappable, not just its label glyphs.
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, hInset)
                    .padding(.vertical, 10)
                    .railStop(.addNoteToHighlight, $focusedStop)
                    Divider()
                }
                Button {
                    onAddNote()
                } label: {
                    Label(String(localized: "panel.notes.add", defaultValue: "Add Note"),
                          systemImage: "plus.circle")
                        .font(.callout)
                        .foregroundStyle(Color.accentColor)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        // #312 follow-up: frame was already here; the shape completes the pair so the
                        // whole action row is tappable, not just its label glyphs.
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.horizontal, hInset)
                .padding(.vertical, 10)
                .railStop(.addNote, $focusedStop)
            }
        }
    }

    /// The document's highlights, in the order of the page (``RailHighlights``, L216; the owner's answers 1107 and 1108).
    @ViewBuilder private var highlightsAccordion: some View {
        let highlights = documentHighlights
        accordionHeader(
            title: RailHighlightCopy.title,
            badge: highlights.isEmpty ? nil : "\(highlights.count)",
            isExpanded: $highlightsExpanded)
        if highlightsExpanded {
            Divider()
            RailHighlights(
                highlights: highlights, notes: documentNotes, names: highlightNames,
                version: vm.renderModel.map { ASTToRenderNodeConverter.renderingVersion(for: $0) },
                actions: .init(go: onGoToHighlight, review: onReviewChanges, recolor: recolor, openNote: onEditNote,
                               addNote: { onAddNoteToHighlight($0.id) }, remove: removeHighlight),
                focusedStop: $focusedStop)
                // Another document in the same rail begins with its first ten.
                .id(entry.id)
        }
    }

    @ViewBuilder private var tagsAccordion: some View {
        let appliedTags = appliedUserTags
        accordionHeader(
            title: String(localized: "panel.tags.title", defaultValue: "Tags"),
            badge: appliedTags.isEmpty ? nil : "\(appliedTags.count)",
            isExpanded: $tagsExpanded)
        if tagsExpanded {
            Divider()
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(appliedTags) { tag in
                        FRUSTagChip(label: tag.name, style: .user) {
                            removeUserTag(tag)
                        }
                        .railStop(.tag(tag.id), $focusedStop)
                    }
                    Button {
                        showTagPicker = true
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: "plus")
                            if appliedTags.isEmpty {
                                Text(String(localized: "panel.tags.add", defaultValue: "Add Tag"))
                            }
                        }
                        .font(.system(size: FRUSTheme.captionSize, weight: .medium))
                        .padding(.horizontal, 8)
                        .padding(.vertical, FRUSTheme.tagPaddingV)
                        .background(Color.accentColor.opacity(0.10))
                        .foregroundStyle(Color.accentColor)
                        .clipShape(RoundedRectangle(cornerRadius: FRUSTheme.tagCornerRadius))
                    }
                    .buttonStyle(.plain)
                    .railStop(.addTag, $focusedStop)
                }
                .padding(.horizontal, hInset)
            }
            .padding(.vertical, 10)
        }
    }

    @ViewBuilder private var collectionsAccordion: some View {
        let cols = membershipCollections
        accordionHeader(
            title: String(localized: "panel.collections.title", defaultValue: "Collections"),
            badge: cols.isEmpty ? nil : "\(cols.count)",
            isExpanded: $collectionsExpanded)
        if collectionsExpanded {
            Divider()
            VStack(alignment: .leading, spacing: 0) {
                if cols.isEmpty {
                    Text(String(localized: "panel.collections.empty",
                                defaultValue: "Not in any collection yet."))
                        .font(.callout)
                        .foregroundStyle(.tertiary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, hInset)
                        .padding(.vertical, 8)
                }
                ForEach(cols) { collection in
                    HStack(spacing: 6) {
                        Image(systemName: "folder")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(CollectionEditorNaming.listName(savedName: collection.name))
                            .font(.callout)
                            .lineLimit(1)
                        Spacer()
                    }
                    .padding(.horizontal, hInset)
                    .padding(.vertical, 6)
                    Divider()
                }
                Button {
                    showAddToCollection = true
                } label: {
                    Label(String(localized: "panel.collections.add", defaultValue: "Add to Collection"),
                          systemImage: "plus.circle")
                        .font(.callout)
                        .foregroundStyle(Color.accentColor)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        // #312 follow-up: frame was already here; the shape completes the pair so the
                        // whole action row is tappable, not just its label glyphs.
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.horizontal, hInset)
                .padding(.vertical, 10)
                .railStop(.addToCollection, $focusedStop)
            }
        }
    }

    // MARK: - Classification (#279 / W-4)

    /// The control's title — the flip, or the restore when an override exists.
    private var reclassifyTitle: String {
        if hasClassificationOverride {
            return String(localized: "panel.classification.restore",
                          defaultValue: "Restore FRUS’s Classification")
        }
        return (effectiveIsEditorialNote ?? false)
            ? String(localized: "panel.classification.toDocument",
                     defaultValue: "Reclassify as Document…")
            : String(localized: "panel.classification.toNote",
                     defaultValue: "Reclassify as Editorial Note…")
    }

    /// What FRUS's own parse says about this document RIGHT NOW — the value behind the
    /// "FRUS tags this as…" sentence and behind the restore an un-override performs
    /// (R-5 P3b-5, design Q-11 i).
    ///
    /// **Read live, and read here rather than snapshotted.** `DocumentClassificationOverride`
    /// stores `parsedIsEditorialNote` once, at override creation, and NOTHING ever refreshes it:
    /// `applyClassificationOverrides` writes only `document_cache.is_editorial_note`, and the
    /// model's own doc comment claiming a later re-index corrects the drift is true of that column
    /// and false of the snapshot. So after the Office of the Historian fixes the very mistag the
    /// reader corrected, the stored value still reports the old parse — and this rail is where the
    /// app tells the reader what FRUS says.
    ///
    /// The live answer is already computed: `DocumentViewModel` records `ast.isShapedAsEditorialNote`
    /// BEFORE the override reshapes the AST, and its comment there names this sentence as the
    /// consumer. Until P3b-5 nothing read it.
    ///
    /// It cannot come from the index instead. Once an override exists the replay has written the
    /// reader's own assertion into `is_editorial_note`, so `effectiveIsEditorialNote` returns the
    /// override — a "refresh from the index" would quote the reader back at themselves as FRUS.
    ///
    /// Computed rather than stored because `.task(id: entry.id)` fires when the ENTRY changes, not
    /// when the document finishes loading; a value captured in `loadClassification` would be nil on
    /// every cold open and never refresh. `DocumentViewModel` is `@Observable`, so reading it in the
    /// body re-renders the popover's footer when the parse arrives. The stored snapshot is the
    /// fallback, not the answer: it keeps the sentence from blanking while the body loads.
    private var displayedParsedIsEditorialNote: Bool? {
        vm.parsedIsEditorialNote ?? parsedIsEditorialNote
    }

    /// Loads the classification block's state: the effective flag from the index (overrides
    /// already applied by the replay), and the stored override when one exists — whose
    /// `parsedIsEditorialNote` is the TEI's own value; with no override, the column IS the
    /// parsed value.
    private func loadClassification() async {
        guard let pipeline = appState.indexingPipeline else {
            effectiveIsEditorialNote = nil
            return
        }
        let effective = await FailureWords.passingOver("Reading a document’s type") {
            try await pipeline.effectiveIsEditorialNote(volumeId: entry.volumeId, documentId: entry.documentId) }
        let override = DocumentClassificationOverrideStore.override(
            volumeId: entry.volumeId, documentId: entry.documentId, context: modelContext)
        effectiveIsEditorialNote = effective
        hasClassificationOverride = override != nil
        parsedIsEditorialNote = override?.parsedIsEditorialNote ?? effective
    }

    /// Applies the flip — or removes the override, restoring FRUS's own value — through the
    /// store's shared persist-and-apply tail, then reloads this block and asks the host to
    /// re-render the body.
    private func applyReclassification() async {
        guard let pipeline = appState.indexingPipeline,
              let effective = effectiveIsEditorialNote else { return }
        if let override = DocumentClassificationOverrideStore.override(
            volumeId: entry.volumeId, documentId: entry.documentId, context: modelContext) {
            // R-5 P3b-5 (design Q-11 i): restore FRUS's CURRENT answer, not the one recorded when
            // the correction was made. `override.snapshot` carries `parsedIsEditorialNote`, which
            // nothing has refreshed since the override was created — so if the Office of the
            // Historian has since fixed the same mistag, un-overriding wrote the OLD parse straight
            // into `document_cache.is_editorial_note`, leaving the column disagreeing with the TEI
            // and no override row left to explain it. Falls back to the snapshot when the document
            // has not finished loading, which is the only state the live parse is unavailable in.
            let restore = DocumentClassificationOverrideData(
                volumeId: override.volumeId,
                documentId: override.documentId,
                isEditorialNote: override.isEditorialNote,
                parsedIsEditorialNote: displayedParsedIsEditorialNote ?? override.parsedIsEditorialNote)
            DocumentClassificationOverrideStore.remove(override, context: modelContext)
            await DocumentClassificationOverrideStore.saveAndApply(
                context: modelContext, pipeline: pipeline, restoring: restore)
        } else {
            // The same live-parse preference on the way IN: this value is the observation being
            // frozen, and the index column can lag a re-download that has not been re-indexed.
            // With no override the two agree, so this changes nothing in the common case.
            DocumentClassificationOverrideStore.setOverride(
                volumeId: entry.volumeId, documentId: entry.documentId,
                isEditorialNote: !effective,
                parsedIsEditorialNote: displayedParsedIsEditorialNote ?? effective,
                context: modelContext)
            await DocumentClassificationOverrideStore.saveAndApply(
                context: modelContext, pipeline: pipeline)
        }
        await loadClassification()
        onClassificationChanged?()
    }

    /// The shared accordion section header (donated from the old panels' `panelSectionHeader`):
    /// uppercase title + optional count badge + optional collapsed preview + chevron.
    private func accordionHeader(
        title: String,
        badge: String?,
        isExpanded: Binding<Bool>,
        preview: String? = nil
    ) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.15)) { isExpanded.wrappedValue.toggle() }
        } label: {
            HStack(spacing: 6) {
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .textCase(.uppercase)
                    .kerning(0.6)
                    .foregroundStyle(.secondary)
                if let badge {
                    Text(badge)
                        .font(.caption2.bold())
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(Color.secondary.opacity(0.12))
                        .clipShape(Capsule())
                }
                if let preview, !isExpanded.wrappedValue {
                    Text(preview + "…")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
                Spacer()
                Image(systemName: isExpanded.wrappedValue ? "chevron.down" : "chevron.right")
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, hInset)
            .padding(.vertical, 8)
            .background(Color.secondary.opacity(0.04))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(Self.openState(isExpanded.wrappedValue))
        .railStop(.header(title), $focusedStop)
    }

    /// What VoiceOver says of a section besides its name and its count (L216): whether it's open, which only the arrow at the
    /// header's end showed. The words are those of the other screens that have sections to fold.
    ///
    /// - Parameter isOpen: Whether what's under the header shows.
    static func openState(_ isOpen: Bool) -> String {
        isOpen ? String(localized: "panel.section.expanded", defaultValue: "Expanded")
               : String(localized: "panel.section.collapsed", defaultValue: "Collapsed")
    }

    // MARK: - Tag helpers (donated)

    private var appliedUserTags: [UserTag] {
        let assignedIds = Set(documentTagAssignments.map(\.tagId))
        return allUserTags.filter { assignedIds.contains($0.id) }
    }

    private func removeUserTag(_ tag: UserTag) {
        let vId = entry.volumeId
        let dId = entry.documentId
        let remaining = documentTagAssignments
            .filter { $0.tagId != tag.id }
            .map { $0.tagId.uuidString }
        let tagString: String? = remaining.isEmpty ? nil : remaining.joined(separator: " ")
        for assignment in documentTagAssignments where assignment.tagId == tag.id {
            modelContext.delete(assignment)
        }
        try? modelContext.save()
        guard let pipeline = appState.indexingPipeline else { return }
        Task.detached(priority: .utility) {
            try? await pipeline.updateUserTagIds(volumeId: vId, documentId: dId, userTagIds: tagString)
        }
    }

    // MARK: - Collections helper

    /// The distinct collections this document belongs to, sorted by name (from the `memberships`
    /// `@Query`). See ``distinctCollections(from:)`` for the pure dedup/orphan-drop/sort.
    private var membershipCollections: [Collection] {
        Self.distinctCollections(from: memberships)
    }

    /// Reduces membership entries to the distinct collections they belong to, sorted by name.
    ///
    /// - Drops entries whose `collection` relationship is nil (orphans — a collection deleted under
    ///   `.nullify`), and de-duplicates when a document has more than one entry in the same
    ///   collection. `memberships` arrives sorted by `CollectionEntry.sortOrder` — a *within*-
    ///   collection position, meaningless across collections — so the result is re-sorted by name for
    ///   a stable, readable order (C1b review F7): the name each row prints, `listName` (#1464). Extracted as an internal `nonisolated` static so
    ///   the Phase-E unit tests can exercise it off the main actor without mounting the view.
    nonisolated static func distinctCollections(from memberships: [CollectionEntry]) -> [Collection] {
        var seen = Set<UUID>()
        var result: [Collection] = []
        for entry in memberships {
            guard let collection = entry.collection, !seen.contains(collection.id) else { continue }
            seen.insert(collection.id)
            result.append(collection)
        }
        // By the name each row prints (#1464): the raw name sorted a padded one by its spaces, and an unnamed one
        // first while it read "Untitled Collection".
        return CollectionEditorNaming.sortedByListName(result)
    }

    // MARK: - Tile actions (macOS)

    #if os(macOS)
    /// Opens the document-scoped Word Cloud window. The rail opens it DIRECTLY (the
    /// `pendingWordCloud` → openWindow observer lives only in `MainWindowView`, so the strip's
    /// old set-only action was dead when mounted in a document window). The cloud is bound
    /// to this rail's host window, so its Search/Analytics/Chronology hand-offs route back here.
    private func openWordCloud() {
        appState.openWordCloud(.document(volumeId: entry.volumeId, documentId: entry.documentId), from: sceneID)
        appState.bindTool(.wordCloud, to: documentHostID)
        openWindow.fronting(id: "frus.wordcloud")
    }

    /// Opens the Source Explorer window, re-priming the source-note fields from the rail's own
    /// `entry` whenever the globals describe a DIFFERENT document (§6.1 leak fix: with two
    /// document windows open, the older window's tile used to open the newer document's note
    /// because it only primed when the globals were nil). The same-document case is left
    /// untouched so `MacDocumentView.loadDocument()`'s richer live-XML-parse priming wins.
    private func openSources() {
        if appState.currentSourceNoteDocumentId != entry.documentId
            || appState.currentSourceNoteVolumeId != entry.volumeId {
            appState.currentSourceNote = entry.sourceNote ?? ""
            // The one rule (#1975), where an inline scan read the first 18xx–2029 number alone, so
            // `Paris, 9 January, 1918 [1919].` was 1918; and the parse's year once there is one, the
            // Office of the Historian's where the dateline misprints its own (#2071).
            appState.currentSourceNoteYear = vm.sourceExplorerYear
                ?? CentralFilesClassifier.documentYear(fromDateline: entry.dateline)
            appState.currentSourceNoteHeader     = entry.header
            appState.currentSourceNoteDateline   = entry.dateline
            appState.currentSourceNoteVolumeId   = entry.volumeId
            appState.currentSourceNoteDocumentId = entry.documentId
        }
        appState.bindTool(.sourceExplorer, to: documentHostID)
        // M-2 / W-2b: per-document window, keyed by the request — a second document's Sources is
        // a second WINDOW rather than a retarget of this one (see ResearchRailView's graph twin).
        // The `sourceNoteFocusID` bump is gone with the singleton it signalled: a value-backed
        // window snapshots from its own request, and bumping the global here would retarget the
        // valueless tri-mode window that the Window menu and the NARA route still own.
        openWindow(value: SourceExplorerRequest(
            rawSourceNote: appState.currentSourceNote ?? entry.sourceNote ?? "",
            documentYear: appState.currentSourceNoteYear,
            documentHeader: entry.header,
            documentDateline: entry.dateline,
            documentVolumeId: entry.volumeId,
            documentId: entry.documentId))
    }

    /// Opens the cross-reference graph window anchored on this document, bound to this
    /// rail's host window so "View Document" routes back here.
    private func openGraph() {
        appState.bindTool(.graph, to: documentHostID)
        // M-2: per-document window (see ResearchView's twin).
        openWindow(value: GraphWindowRequest(entry: entry))
    }

    /// Opens the value-based Related Documents window (focuses an existing equal-request
    /// window), binding the request instance to this rail's host window BEFORE the open so
    /// row taps route back here.
    private func openRelated() {
        let request = RelatedDocumentsRequest(
            anchor: DocumentKey(volumeId: entry.volumeId, documentId: entry.documentId),
            anchorYear: vm.sourceExplorerYear ?? MacDocumentView.extractYear(from: entry.dateline),
            weights: relatedWeights,
            scope: .allIndexed)
        appState.bindTool(.relatedDocuments(request), to: documentHostID)
        openWindow(value: request)
    }

    /// Opens Series Maps on one of its maps, with this document revealed on the map and held on the other two (row
    /// L147, #2272, the owner's answer 674): the *On the Map* menu's three items.
    ///
    /// **Not `openWindow(value:)`, and that mistake shipped once.** The other tool windows on this
    /// rail are value-based `WindowGroup(for:)` scenes, so opening them by value is right; the
    /// macOS semantic map is not one. It is the valueless singleton
    /// `Window("Series Maps", id: "frus.semanticAnalytics")` — deliberately, because an
    /// `MTKView` needs a window rather than a sheet, and converting it to a value-based group is a
    /// separate review finding with its own costs. Passing it a value produced
    /// `No Scene presenting type 'SemanticMapRequest' is defined` at runtime and nothing opened.
    ///
    /// The request therefore rides `AppState.openSemanticMap(_:from:)` — the same hand-off slot the
    /// iPad continuation uses, consumed both by `.task` and `.onChange` so it works whether or not
    /// the window already exists — and the window is raised separately. The map rides beside the request
    /// (`AppState.seriesMapChoice`), which the window takes whether it opens or is open already.
    ///
    /// - Parameter map: The map the window turns to.
    private func openSemanticMap(_ map: SeriesViewsModel.Kind) {
        let request = SemanticMapRequest(
            volumeIDs: nil, scopeLabel: nil, lensRawValue: SemanticMapLens.cluster.rawValue,
            focusDocumentKey: "\(entry.volumeId)/\(entry.documentId)")
        appState.bindTool(.semanticAnalytics, to: documentHostID)
        appState.seriesMapChoice = SeriesMapChoice(request: request, map: map)
        appState.openSemanticMap(request, from: nil)
        openWindow.fronting(id: "frus.semanticAnalytics")
    }
    #endif
}

// MARK: - RailTileCopy

/// The eight document tools' names and explanations, defined once.
///
/// **This exists because the strings had two copies and F-9 needed a third.** Each
/// `railTile` call spelled its caption and sentence inline, and the macOS and
/// iOS tile blocks each carry a full set — so `researchRail.tile.cite.help` appeared twice before
/// the header's info popover wanted it a third time. Three literals per string is three places for
/// one to drift, and a drifted `help` is invisible: nothing renders the two side by side.
///
/// The `String(localized:)` calls stay literal here so string extraction still finds them; what
/// moved is where they are written, not how.
///
/// Version history:
///   1.0 — CW-6b (UI review F-9): extracted from the tile call sites
///   1.1 — #1351: `infoItems` lists On the Map, a tile both grids have shown since #941 and the
///         popover never explained
///   1.2 — 2026-12-18 (row L147, #2276): the week's tile, which opens Chronology on the days around the
///         document, and the two reasons it is dimmed
///   1.3 — 2026-12-18 (row L147, #2272, the owner's answer 674): On the Map is a menu of Series Maps' three
///         maps, and its help says so (`researchRail.tile.semanticMap.help.v2`)
enum RailTileCopy {

    /// One tool's caption and its one-sentence explanation.
    struct Entry {
        /// The tile's visible caption — also its VoiceOver name, its iOS Large Content Viewer title
        /// and the title of its row in the header's info popover.
        let title: String
        /// The sentence explaining what the tool does — the macOS tooltip, the iOS VoiceOver
        /// hint, and the text of its row in the header's info popover.
        ///
        /// One exception to both: on iOS the Share tile is a `DocumentShareMenu`, whose VoiceOver
        /// name, hint and Large Content Viewer title come from `document.toolbar.share` and
        /// `document.toolbar.share.help`. There `share.title` is only the visible caption and its
        /// popover row's title, and `share.detail` only the popover row.
        let detail: String
    }

    /// On the Map — a menu of Series Maps' three maps, each opened with this document on it (row L147).
    static var semanticMap: Entry {
        Entry(title: String(localized: "researchRail.tile.semanticMap", defaultValue: "On the Map"),
              detail: String(localized: "researchRail.tile.semanticMap.help.v2",
                             defaultValue: "Show this document on one of the series maps: Meaning, Timeline, or Cross-References"))
    }

    /// Cite — the citation popover / sheet.
    static var cite: Entry {
        Entry(title: String(localized: "researchRail.tile.cite", defaultValue: "Cite"),
              detail: String(localized: "researchRail.tile.cite.help",
                             defaultValue: "Cite this document — copy a formatted citation or export BibTeX/RIS"))
    }

    /// Word Cloud — this document's most frequent terms.
    static var wordCloud: Entry {
        Entry(title: String(localized: "researchRail.tile.wordCloud", defaultValue: "Word Cloud"),
              detail: String(localized: "researchRail.tile.wordCloud.help",
                             defaultValue: "Show a word cloud of this document’s most frequent terms"))
    }

    /// Sources — the archival source note, resolved.
    static var sources: Entry {
        Entry(title: String(localized: "researchRail.tile.sources", defaultValue: "Sources"),
              detail: String(localized: "researchRail.tile.sources.help",
                             defaultValue: "Resolve this document’s source note in the NARA Catalog or RG-59 records"))
    }

    /// Graph — the cross-reference graph.
    static var graph: Entry {
        Entry(title: String(localized: "researchRail.tile.graph", defaultValue: "Graph"),
              detail: String(localized: "researchRail.tile.graph.help",
                             defaultValue: "Show this document’s cross-reference graph"))
    }

    /// Related — ranked related documents.
    static var related: Entry {
        Entry(title: String(localized: "researchRail.tile.related", defaultValue: "Related"),
              detail: String(localized: "researchRail.tile.related.help",
                             defaultValue: "Find related documents by archival provenance, cross-references, date, and shared people"))
    }

    /// The week's tile — Chronology on the days around this document (row L147, #2276).
    static var week: Entry {
        Entry(title: String(localized: "researchRail.tile.week", defaultValue: "Meanwhile"),
              detail: String(localized: "researchRail.tile.week.help",
                             defaultValue: "Show the documents dated within a week of this one, in Chronology"))
    }

    /// Why the week's tile is dimmed for a document the index holds no date for.
    static var weekUndated: String {
        String(localized: "researchRail.tile.week.undated",
               defaultValue: "This document has no date, so there’s no week to show")
    }

    /// Why the week's tile is dimmed for a document whose volume is not indexed on this device.
    static var weekUnindexed: String {
        String(localized: "researchRail.tile.week.unindexed",
               defaultValue: "Index this volume to see what else was happening that week")
    }

    /// Why the week's tile is dimmed where the index is open and the document's date couldn't be read from it (L210; the
    /// owner's answer 1069). It said that the document has no date.
    static var weekUnread: String {
        String(localized: "researchRail.tile.week.unread",
               defaultValue: "The app couldn’t read this document’s date, so there’s no week to show")
    }

    /// The week tile's glyph: Chronology's, as the Mac's sidebar, Browse and Word Cloud show it.
    static let weekGlyph = "calendar.day.timeline.left"

    /// The week tile's identifier, which the UI tests find it by (`ResearchRailMapsTests`).
    static let weekIdentifier = "researchRail.tile.chronology"

    /// Share — the share/export menu.
    static var share: Entry {
        Entry(title: String(localized: "researchRail.tile.share", defaultValue: "Share"),
              detail: String(localized: "researchRail.tile.share.help",
                             defaultValue: "Share or export this document"))
    }

    /// Every tool, in tile order — the rows of the header's info popover.
    ///
    /// Share is included even though on iOS it is the one tile that never needed this fix (it is a
    /// `Menu`, not a `railTile`, and already carries `.controlHelp` from `DocumentShareMenu`):
    /// a popover that explained all but one of the tiles on screen would read as an omission.
    ///
    /// That is exactly how this list shipped from #941 to #1351: On the Map joined both tile grids
    /// and never joined this array, so the popover explained six of seven. The grid cannot be
    /// read at runtime, so `ResearchRailInfoItemsTests` reads each platform's block of `tileGrid`
    /// and requires the tiles it builds with `railTile` or `tileLabel`, in order, to be these rows:
    /// add such a tile and the suite fails until it is added here too. A tile built from neither
    /// helper, or moved out of `tileGrid`, is invisible to it — see the suite's own limits.
    static var infoItems: [FeatureInfoItem] {
        [cite, wordCloud, sources, graph, related, semanticMap, week, share]
            .map { FeatureInfoItem(title: $0.title, detail: $0.detail) }
    }
}

// MARK: - ClassificationQuestion

/// What the rail asks before it corrects a document's classification, or restores FRUS's.
///
/// Until L174 (the owner's answer 800) both asked in one text, whose last sentence offered to restore FRUS's classification to
/// a reader who was restoring it.
enum ClassificationQuestion {

    /// The message over the two buttons.
    ///
    /// - Parameters:
    ///   - restores: Whether the reader is restoring FRUS's classification, and not correcting it.
    ///   - hasOtherWindows: Whether the app can have another window open, which shows the change only when it's opened again.
    /// - Returns: The message.
    static func message(restores: Bool, hasOtherWindows: Bool) -> String {
        switch (restores, hasOtherWindows) {
        case (false, true):
            String(localized: "classification.override.warning.v3",
                   defaultValue: "The document’s styling and badges, Search’s filters, counts, and exports will follow your correction, on your other devices too once they sync. The charts in the FRUS Research Guide won’t. Other open windows show the change when you reopen them. You can restore FRUS’s classification at any time, here or in Settings → Reading & Search → Search.")
        case (false, false):
            String(localized: "classification.override.warning.phone",
                   defaultValue: "The document’s styling and badges, Search’s filters, counts, and exports will follow your correction, on your other devices too once they sync. The charts in the FRUS Research Guide won’t. You can restore FRUS’s classification at any time, here or in Settings → Reading & Search → Search.")
        case (true, true):
            String(localized: "classification.restore.warning",
                   defaultValue: "The document’s styling and badges, Search’s filters, counts, and exports will follow FRUS’s classification again, on your other devices too once they sync. Other open windows show the change when you reopen them.")
        case (true, false):
            String(localized: "classification.restore.warning.phone",
                   defaultValue: "The document’s styling and badges, Search’s filters, counts, and exports will follow FRUS’s classification again, on your other devices too once they sync.")
        }
    }
}

// MARK: - ClassificationInfoSection

/// The classification override control (#279 / W-4), rendered as the FOOTER of the rail's
/// "Document tools" info popover — the owner's placement decision: the control is
/// metadata-grade, one step removed from the everyday research surfaces, not a standing
/// rail section.
///
/// Its confirmation dialog attaches HERE, inside the popover content, rather than at the
/// rail root: dismissing the popover and then presenting from the rail is a race (the
/// dialog can be dropped while the popover tears down), and staying open means the section
/// re-renders with the new classification the moment the apply completes — visible
/// feedback for free. On iPhone the popover adapts to a sheet and the dialog presents over
/// it; both work.
///
/// A value-props view: the rail owns the state (`loadClassification`) and the apply
/// (`applyReclassification`); this renders and confirms. Absent entirely while the flag is
/// unknown or the document unindexed — an override could not be applied anywhere, so
/// offering one would be a dead control.
///
/// Version history:
///   1.0 — #279 follow-up: moved here from the rail's retired Classification section
private struct ClassificationInfoSection: View {

    /// The indexed value with overrides applied; `nil` = unknown/unindexed (render nothing).
    let effectiveIsEditorialNote: Bool?
    /// Whether the user's override exists (drives the restore shape + the disclosure line).
    let hasOverride: Bool
    /// FRUS's own (TEI) value, for the "FRUS tags this as…" disclosure.
    let parsedIsEditorialNote: Bool?
    /// The action's title — the flip, or the restore when an override exists.
    let reclassifyTitle: String
    /// Applies the reclassification (the rail's `applyReclassification`).
    let onConfirm: () async -> Void

    @State private var showConfirm = false

    /// Whether the app can have another window open. On an iPhone it never does (`AuxWindowGate`).
    private var hasOtherWindows: Bool {
        #if os(iOS)
        UIDevice.current.userInterfaceIdiom != .phone
        #else
        true
        #endif
    }

    var body: some View {
        if let effective = effectiveIsEditorialNote {
            Divider()
            VStack(alignment: .leading, spacing: 4) {
                Text(String(localized: "panel.classification.title",
                            defaultValue: "Classification"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(effective
                     ? String(localized: "panel.classification.note",
                              defaultValue: "Editorial note")
                     : String(localized: "panel.classification.document",
                              defaultValue: "Document"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if hasOverride, let parsed = parsedIsEditorialNote {
                    // R-5 P3b-5: with the parse read LIVE, agreement became reachable for the first
                    // time. The frozen snapshot recorded a disagreement and could never stop
                    // reporting one, so this sentence only ever had the one case; now that FRUS's
                    // own answer can catch up with the reader's, saying "FRUS tags this as a
                    // document — reclassified by you" about a document FRUS also calls a document
                    // would be a disagreement the app is inventing. When they agree it says so, and
                    // says what follows: the correction has stopped doing anything.
                    Text(parsed == effective
                         ? String(localized: "panel.classification.overrideNowRedundant",
                                  defaultValue: "FRUS now tags this the same way, so your correction no longer changes anything. You can restore FRUS’s classification.")
                         : String(format: String(
                            localized: "panel.classification.overridden %@",
                            defaultValue: "FRUS tags this as %@ — reclassified by you."),
                            parsed
                                ? String(localized: "panel.classification.note.inline",
                                         defaultValue: "an editorial note")
                                : String(localized: "panel.classification.document.inline",
                                         defaultValue: "a document")))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Button {
                    showConfirm = true
                } label: {
                    Label(reclassifyTitle,
                          systemImage: hasOverride
                              ? "arrow.uturn.backward" : "pencil.and.list.clipboard")
                        .font(.caption)
                        .foregroundStyle(Color.accentColor)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .padding(.top, 2)
            }
            .confirmationDialog(
                reclassifyTitle,
                isPresented: $showConfirm, titleVisibility: .visible
            ) {
                Button(reclassifyTitle) { Task { await onConfirm() } }
                Button(String(localized: "common.cancel", defaultValue: "Cancel"),
                       role: .cancel) {}
            } message: {
                // The anomaly warning #279 requires: what follows the override, what cannot.
                Text(ClassificationQuestion.message(restores: hasOverride, hasOtherWindows: hasOtherWindows))
            }
        }
    }
}

// MARK: - One copy of each note (#1791)

extension ResearchRailView {
    /// The document's notes, one copy of each however many are stored under its id
    /// (`DuplicateCopies`), newest first as the query sorts them. The Notes accordion's rows and
    /// badge read this, so a note stored twice is listed and counted once.
    private var documentNotes: [ResearchNote] { ResearchNote.oneCopyEach(documentNoteCopies) }

    /// The document's highlights in the same way, in the order of the page (L216).
    private var documentHighlights: [DocumentHighlight] { DuplicateCopies.oneEach(documentHighlightCopies, id: \.id) }
}

// MARK: - What a highlight's row does to it (L216)

extension ResearchRailView {

    /// What the reader calls the highlight colors.
    private var highlightNames: HighlightColorNames { HighlightColorNames(in: preferences) }

    /// Moves a highlight's passage to `color`, and says so to VoiceOver. Its own color is no change, and nothing is said of it.
    private func recolor(_ highlight: DocumentHighlight, to color: DocumentHighlight.Color) {
        guard highlight.color != color else { return }
        copies(of: highlight).forEach { HighlightReview.recolor($0, to: color) }
        HighlightAnnouncement.colored(color).post(highlightNames)
    }

    /// Takes a highlight off, and says so to VoiceOver. A note on it stays with the document.
    private func removeHighlight(_ highlight: DocumentHighlight) {
        copies(of: highlight).forEach { HighlightReview.delete($0, in: modelContext) }
        HighlightAnnouncement.removed.post(highlightNames)
        // One that needed review may have been the last thing the document had to review, which other screens list.
        appState.revisionReviewToken += 1
    }

    /// Every copy that's stored under a highlight's id, so that one taken off doesn't come back from another.
    private func copies(of highlight: DocumentHighlight) -> [DocumentHighlight] {
        documentHighlightCopies.filter { $0.id == highlight.id }
    }
}

#if os(macOS)
// MARK: - Chronology on the document's days (row L147, #2276)

/// The Mac's opener for Chronology on the days around the rail's document.
///
/// Version history:
///   1.0 — 2026-12-18 (row L147, #2276): initial implementation
extension ResearchRailView {

    /// Opens Chronology on the days around this document, bound to this rail's host window so a document opened
    /// from its list routes back here: Word Cloud's Chronology button's hand-off (`WordCloudView.viewInChronology()`)
    /// to the singleton `frus.chronology` window, then the window raised.
    ///
    /// - Parameter parameters: The document's days and a week either side (`ChronologyAroundDocument`).
    private func openChronology(_ parameters: ChronologyParameters) {
        appState.bindTool(.chronology, to: documentHostID)
        appState.openChronology(parameters, from: nil)
        openWindow.fronting(id: "frus.chronology")
    }
}
#endif

// MARK: - The week's tile (row L147, #2276)

/// What the rail's week tile opens Chronology on, or why it has nothing to open (row L147, #2276).
///
/// Version history:
///   1.0 — 2026-12-18 (row L147, #2276): initial implementation
///   1.1 — 2026-12-30 (row L210, the owner's answer 1069): `unread`
enum RailWeek: Equatable {
    /// The index hasn't answered yet for this document.
    case loading
    /// A week either side of the document's days (`ChronologyAroundDocument`).
    case days(ChronologyParameters)
    /// The index holds the document's volume but no date for the document.
    case undated
    /// The document's volume is not indexed on this device, so the index holds none of its dates.
    case unindexed
    /// The document's date couldn't be read from the index, so nobody knows whether it has one.
    case unread

    /// The days to open, once read.
    var range: ChronologyParameters? {
        if case .days(let days) = self { return days }
        return nil
    }

    /// Why the tile is dimmed, in the reader's words, or `nil` when it isn't: while the index answers, the
    /// tile stays bright, and a tap waits for the answer (`ResearchRailView.openWeek()`).
    var unavailableReason: String? {
        switch self {
        case .loading, .days: return nil
        case .undated: return RailTileCopy.weekUndated
        case .unindexed: return RailTileCopy.weekUnindexed
        case .unread: return RailTileCopy.weekUnread
        }
    }
}

/// The week's tile: Chronology on the days around the rail's document.
///
/// Version history:
///   1.0 — 2026-12-18 (row L147, #2276): initial implementation
extension ResearchRailView {

    /// What the rail reads the index again on: the document, and whether its volume is indexed, so a volume indexed
    /// or removed while its document is open is read again. The week's, and since L173 the document's type's.
    private var indexKey: [String] {
        [entry.volumeId, entry.documentId, appState.isVolumeIndexed(entry.volumeId) ? "indexed" : "not indexed"]
    }

    /// Reads the document's days from the index (`ChronologyAroundDocument`).
    private func loadWeek() async {
        guard appState.isVolumeIndexed(entry.volumeId), let pipeline = appState.indexingPipeline else {
            week = .unindexed
            return
        }
        week = .loading
        let read: RailWeek
        do {
            let days = try await ChronologyAroundDocument.parameters(volumeID: entry.volumeId,
                                                                     documentID: entry.documentId, in: pipeline)
            read = days.map { .days($0) } ?? .undated
        } catch {
            FailureWords.note(error, "Reading a document’s days for Chronology")
            read = .unread
        }
        guard !Task.isCancelled else { return }
        week = read
    }

    /// Opens Chronology on the document's days, reading them first when the index hasn't answered yet, so a
    /// tap as the document opens isn't lost.
    private func openWeek() {
        Task {
            if week == .loading { await loadWeek() }
            guard let days = week.range else { return }
            #if os(macOS)
            openChronology(days)
            #else
            onOpenTool(.chronology(days))
            #endif
        }
    }
}
