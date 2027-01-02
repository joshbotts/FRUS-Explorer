// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import os
import SwiftUI
import SwiftData
import TipKit

// DocumentView and all its supporting types are iOS-only.
// macOS uses MacDocumentView (App/MacDocumentView.swift) with the new window-based architecture.
#if os(iOS)

// MARK: - DocumentSheet

/// Identifies which sheet is currently active in `DocumentView`.
///
/// A single enum replaces 7 independent `@State` boolean/optional sheet triggers.
/// SwiftUI can only present one sheet at a time; the enum makes that contract
/// explicit and eliminates impossible states (e.g. two sheets open simultaneously).
///
/// Version history:
///   1.0 — Session 59: initial implementation (F-024)
///   1.1 — Session 121: `addToCollection` case added (Bug 3 — iOS had no document-level
///          collection membership control; only tag-based membership was available)
///   1.2 — Authoring Phase 5 (excerpts): `addSelectionAsExcerpt` — the collection picker
///          reused with a frozen selection capture (creation path b)
///   Session 09: `subjectTagStore` no longer passed to `DocumentViewModel` (the
///         document-level subject taxonomy was retired).
///   1.3 — Session 7 / #240B: `brokenRefExplanation` — the explanation sheet for
///          unresolvable cross-references degraded by the broken-refs index.
///   1.4 — 2026-12-18 (row L147, #2276): `chronology` — Chronology on the days around this document, where
///          there are no extra windows to open it in
enum DocumentSheet: Identifiable {
    case personDetail(PersonEntry)
    case glossDetail(GlossEntry)
    case citation
    case noteEditor
    case noteEditorForHighlight(UUID)
    case crossReferenceGraph
    case summarizePromptPicker
    case sourceExplorer(String)
    case editNote(ResearchNote)
    /// User-tag picker — lets the user toggle or create document-level tags on iOS.
    case tagPicker
    /// Collection picker — lets the user add this document to an existing collection
    /// or create a new one directly from the document view.
    case addToCollection
    /// Collection picker in excerpt mode (Authoring Phase 5): inserts the captured
    /// text selection into the chosen collection as a frozen `.excerpt` entry.
    case addSelectionAsExcerpt(CollectionExcerptCapture)
    /// Person link was tapped but the lookup returned nil — volume not indexed or
    /// persons list not yet available for this volume.
    case personNotFound
    /// Gloss link was tapped but the lookup returned nil.
    case glossNotFound
    /// User selected text in the document and chose "Look Up in NARA Catalog".
    /// `blockContext` is the enclosing footnote body for a footnote selection (#269), else `nil`.
    case naraLookup(text: String, blockContext: String?)
    /// An unresolvable cross-reference was tapped — explains why it can't be followed (#240).
    case brokenRefExplanation(BrokenRefInfo)
    /// The #308 find-related list, on surfaces without multiple windows (iPhone / non-Stage-Manager
    /// iPad). Where windows exist the caller opens the `RelatedDocumentsRequest` window instead.
    case relatedDocuments(RelatedDocumentsRequest)
    /// The semantic map focused on this document, where there are no extra windows to open one in.
    case semanticMap(SemanticMapRequest)
    /// Chronology on the days around this document (row L147, #2276), where there are no extra windows to
    /// open it in.
    case chronology(ChronologyParameters)

    /// This document's word cloud, presented in place when multi-window is unavailable (#752).
    /// The four sibling rail tools already had this shape; the cloud rode an app-level hand-off
    /// presented by `MainTabView`, which a standalone document window does not host.
    case wordCloud(WordCloudScope)
    /// The Research rail as an iPhone bottom sheet (Phase D). On a regular-width iPad the rail is the
    /// trailing column instead; on iPhone it folds into this consolidated sheet (owner decision D2).
    case researchRail
    /// The per-document review of a volume update's change set (R-5 P3).
    case reviewChanges

    var id: String {
        switch self {
        case .personDetail(let p):             return "person-\(p.ref)"
        case .glossDetail(let g):              return "gloss-\(g.term)"
        case .brokenRefExplanation(let i):     return "brokenRef-\(i.id)"
        case .citation:                        return "citation"
        case .noteEditor:                      return "noteEditor"
        case .noteEditorForHighlight(let hId): return "noteEditorForHighlight-\(hId)"
        case .crossReferenceGraph:             return "crossReferenceGraph"
        case .summarizePromptPicker:           return "summarizePromptPicker"
        case .sourceExplorer:                  return "sourceExplorer"
        case .editNote(let note):              return "editNote-\(note.id)"
        case .tagPicker:                       return "tagPicker"
        case .addToCollection:                 return "addToCollection"
        case .addSelectionAsExcerpt:           return "addSelectionAsExcerpt"
        case .personNotFound:                  return "personNotFound"
        case .glossNotFound:                   return "glossNotFound"
        case .naraLookup:                      return "naraLookup"
        case .relatedDocuments(let r):         return "relatedDocs-\(r.anchor.compositeString)"
        case .semanticMap(let r):              return "semanticMap-\(r.focusDocumentKey ?? "all")"
        case .chronology(let p):               return "chronology-\(p.startDay ?? "")-\(p.endDay ?? "")"
        case .wordCloud(let scope):            return "wordCloud-\(scope.id)"
        case .researchRail:                    return "researchRail"
        case .reviewChanges:                   return "reviewChanges"
        }
    }
}

// MARK: - DocumentView

/// Renders a single FRUS document using the TEI rendering pipeline.
///
/// ## Layout (top to bottom)
/// 1. Toolbar — research note, user tag, collection, citation, cross-reference, summarize actions
/// 2. Summary strip — active generated summary with "View others" control and chunked indicator
/// 3. Document body — `FRUSDocumentWebView` (WKWebView) with persName/gloss/ref callbacks
/// 4. Tag section — subject tag chips and user tag chips
/// 5. Cross-project note indicator — disclosure if notes from other projects exist
///
/// ## Accessibility
/// - Tag chips use the resolved pattern `"\(name), subject tag"` per spec §18.
/// - VoiceOver reading order: natural document order (header → dateline → body → tags).
///
/// ## Open Questions (resolved for Session 12)
/// - VoiceOver label: `"\(tagName), subject tag"` — confirmed by the spec note in §18.
/// - Reading order: natural SwiftUI layout order, top-to-bottom.
///
/// Version history:
///   1.0 — Session 12: initial implementation
///   1.1 — Session 20: add summarize toolbar button, prompt picker sheet, wasChunked indicator
///   1.2 — Session 23: add source explorer toolbar button and sheet
///   1.3 — Session 56: collapse 6–7 toolbar icons into 2 direct buttons + 1 overflow Menu
///          (HIG: ≤ 4 toolbar items on iPhone); Source Explorer, Cross-References,
///          Summarize, and Citation sub-actions move inside the overflow "More" menu
///   1.3 — Session 27: Q5 curated badge icon; Q1 confidence-aware a11y label; tag hint
///   1.4 — Session 40: personMentionStore wired; PersonDetailSheet gains mention count + Find all mentions
///   1.5 — Session 44: handleCrossRefTap wired cross-platform via pendingBrowseDocument
///   1.6 — Session 54: OpenURLAction handles frusexplorer://doc/… links from AttributedString cross-refs
///   1.7 — Session 59: consolidate 7 sheet modifiers into single .sheet(item: $activeSheet) via
///          DocumentSheet enum (F-024); add .presentationDetents on PersonDetail/Gloss/Citation (F-006)
///   1.8 — Session 65: pass `embedInScrollView: false` to FRUSDocumentRenderer to eliminate
///          nested ScrollViews (fixes scroll-stuck bug and unblocks link/tap hit-testing);
///          extend \.openURL handler to route frusexplorer://person/ and frusexplorer://gloss/
///          URLs to the person/gloss detail sheets via vm.personsByRef / vm.termsByRef
///   1.9 — Session 66: fix empty navigation title and breadcrumb for cross-reference targets;
///          navigationTitle now uses vm.documentTitle (set after parse) falling back to
///          entry.header or entry.documentId; handleCrossRefTap uses docId as placeholder header
///          so the breadcrumb is non-empty while the document loads
///   2.0 — Session 68: fix cross-reference and search-result document loading. Both paths
///          reached DocumentView as a prop update on an existing view instance (NavigationSplitView
///          detail column reuse), leaving vm stale for the old entry. Replaced .onAppear with
///          .task(id: documentId/volumeId): the task auto-cancels and restarts when the entry
///          identity changes, resetting vm and re-bootstrapping for the new document. Same-entry
///          reappearance is a no-op because bootstrapViewModel guards on vm == nil.
///   2.1 — Session 92: FRUSTheme tokens applied — documentHorizontalPadding replaces
///          .padding(.horizontal) magic numbers; sectionLabelSize/Weight/Kerning on the
///          tag section header; tagChipSpacing on the chip row; EditorialNoteBadge added
///          at the top of the document body for editorial note entries (iOS parity with macOS)
///   2.2 — Session 104: highlight mode toolbar toggle + DocumentHighlightTextView (UITextView
///          UIViewRepresentable) + color-picker sheet + DocumentHighlight SwiftData insertion
///   2.3 — Session 105: renderingVersion uses SHA-256(flatText ++ kVersion) via
///          ASTToRenderNodeConverter.renderingVersion(for:)
///   2.4 — Session 106: @Query for stored highlights; overlay rendering; stale warning banner;
///          DocumentSheet.noteEditorForHighlight; note anchoring to highlights
///   2.5 — Session 107: iPad (.regular) side panel for research notes; DocumentSheet.editNote;
///          @Query documentNotes; iPadDocumentLayout + notesPanel
///   2.6 — Session 108: @Environment(\.openWindow); Source Explorer opens in new window on iPad;
///          "Open in New Window" menu item routes to DocumentWindowID Stage Manager scene
///   2.7 — Session 109: Notes panel hidden during highlight mode; notesPanel frame fill fix;
///          note count badge; CollectionEditorView iPadCollectionLayout frame fix
///   2.8 — Session 110: Replace HStack notes panel with .inspector(isPresented:) — system-
///          managed width, collapsible; Notes toggle button in .topBarLeading (iPad only);
///          toggleHighlightMode() closes inspector; remove iPadDocumentLayout HStack
///   2.9 — Session 120: DocumentSheet.tagPicker added; tag toolbar button wired to show
///          TagPickerSheetView (replaces empty Session-14 stub on iOS)
///   3.0 — Session 121: TagPickerSheetView now saves tag associations via IndexingPipeline
///          (Bug 2 — selected tags were stored in @State only and lost on dismiss);
///          DocumentSheet.addToCollection + CollectionPickerSheetView added (Bug 3 — iOS
///          had no document-level collection membership control); "Add to Collection"
///          button added to moreMenu
///   3.1 — Session 2026-06-07: edge-tap "page-turn" navigation — invisible
///          leading/trailing tap zones (documentEdgeNavigationOverlay) open the
///          previous/next document in the volume, ebook-reader style. Active only
///          in Read mode (!panelVisible — the existing "Read"/"Research" segmented
///          toggle) so research-mode interaction (selection, highlighting, panel
///          use) is never disrupted by inadvertent edge taps. Adjacent entries are
///          resolved by DocumentViewModel.loadAdjacentEntries, mirroring
///          MacDocumentView's existing prevEntry/nextEntry chevron buttons.
///   3.2 — Session 2026-06-07: removed the app-owned "More" `Menu` wrapper
///          (and its nested Citation sub-menu) from the iOS document toolbar.
///          On iPhone the items overflowed into the system's own "···"
///          button, which then contained our "More" — a wasted, confusing
///          two-level "···" → "More" → tools hierarchy. All actions (Citation
///          view/copy, Add to Collection, Cross-References, NARA Lookup,
///          Source Explorer, Open in New Window, Summarize) now sit as flat,
///          direct items in the single `ToolbarItemGroup(placement:
///          .primaryAction)`; the system overflow — when triggered — is the
///          one and only "···" menu and surfaces every tool in one tap.
///   3.3 — Session 2026-06-07: added "Share Citation" to the document
///          toolbar — a `ShareLink` presenting the system share sheet with a
///          message combining the formatted citation and the document's
///          canonical history.state.gov URL (`DocumentViewModel
///          .shareableCitationMessage`), mirroring the new "Share Citation"
///          item added to the macOS citation popover's Export menu.
///   3.4 — Session 154: added Reading preferences — edge-tap page-turn zones
///          can be disabled (`edgeTapNavigationEnabled`), and a default
///          document mode (Read/Research/remember-last) is applied to
///          `panelVisible` once per document open.
///   3.5 — Session 159: "Open in New Window" gated on
///          `@Environment(\.supportsMultipleWindows)` instead of
///          `sizeClass == .regular` (iPad/Mac parity Phase 5). The size-class
///          proxy is true on every iPad, so the button previously appeared for
///          all iPad users but `openWindow` silently no-ops without Stage
///          Manager; the new gate offers it only when a second window can open.
///   3.6 — Authoring Phase 5 review fixes: highlight `selectedText` and excerpt
///          captures re-extract via `flatTextExcerpt` (block-aware — paragraph breaks
///          survive as "\n\n" instead of fusing at the flat text's zero-width block
///          seams); `lastValidSelectionRange` preserves the in-document selection
///          offsets across the system overflow menu's false `selectioncleared` blur so
///          the iPhone "Add Selection as Excerpt" path keeps its A9 anchors.
///   3.7 — Session 2026-07-03 (people-eval findings F+G): PersonDetailSheet's "Find all
///          mentions" now switches to the Search tab (it set `pendingSearch` but never
///          `activeTab`, so on iOS nothing visibly happened) and searches the resolved
///          rollup identity (`vm.selectedPersonRollupId`, matching the displayed count)
///          instead of the cross-volume-colliding raw `personRef`.
///   3.8 — Session 2026-07-04 (UI audit A3): highlight color picker swatches use the
///          localized `displayName` for their accessibility label and show the color's
///          initial under Differentiate Without Color
///   3.9 — Dynamic Type pass 2026-07-04 (UI audit A1/A2): not-found empty-state
///          glyphs scale via `@ScaledMetric` (capped at accessibility3); the tag
///          button + panel disclosure chevron use scalable caption text; the
///          highlight color-picker sheet gains a `.medium` detent so its content
///          isn't clipped by the fixed 180 pt detent at large Dynamic Type sizes.
///   3.10 — Dynamic Type review 2026-07-04: not-found glyph caps enforced in code
///          via `FRUSTheme.cappedGlyphSize` (the `.dynamicTypeSize` cap was inert
///          on a `.system(size:)` font); the highlight color-picker sheet content
///          is wrapped in a `ScrollView` so the grown chrome scrolls instead of
///          clipping at the smallest (`.height(180)`) detent.
///   3.11 — Wave R / R-8: the research-rail toolbar toggle names itself in its `Label`. This
///          toolbar holds one item and cannot overflow today; the shape is normalised so that
///          adding a second item can never silently rename this one to its SF Symbol.
///   3.12 — #1540: the floating selection bar is retired here. Its four colours, Excerpt, Look Up
///          in NARA and Note now lead the system edit menu (`.onSelectionVerb`,
///          `performSelectionVerb`), which UIKit could draw over the bar.
///   3.13 — #1761: the research-rail toggle asks for its accent colour with `.tint` on the button,
///          which a toolbar reads, where a `.foregroundStyle` inside its `Label` was never drawn
///   3.14 — #1766: a page link goes where `PageLink` sends it, as the Mac's does: into a volume not
///          on the device, the document the bundled page map names (offering the download), or the
///          volume's page in Browse naming the page, where it did nothing
///   3.15 — L19 (#1919, IPA-6): an iPad at compact width takes the iPhone's tap-to-open rail sheet
///          (``railIsSheet``) where SwiftUI presented the `.inspector` as a full-height sheet over the
///          document and its closing turned the rail off for every later document
///   3.16 — R6a (F8): the regular-width rail is a column the reader draws (`.safeAreaInset`), not
///          `.inspector`, which SwiftUI showed as a sheet as a window narrowed: the host the iPad's crash
///          came from, left up empty under iOS 27.2. The rail is also handed `AppState` and the model
///          context with its scene id, for the `.researchRail` sheet
///   3.17 — L31 (#1975): `extractYear(from:)` forwards to `CentralFilesClassifier.documentYear(fromDateline:)`,
///          the one copy of the dateline's year rule, where it kept its own
///   3.18 — L37 (F11): *Open Documents In* is applied when a document opens and not when its reader is built again by
///          a layout that changed with width (``ReaderRebuildLedger``, `railSetting(for:isPhone:isBuiltAgain:)`), so a
///          window resized across Browse's two-pane width keeps the rail as the reader left it
///   3.19 — L39 (F7): a page link whose page names no document opens the division that begins on it
///          (the Index a Contents line links to), and a page numbered in Roman numerals
///          (`.romanPage`, the Preface's) opens what `PageLink` finds on it; both did nothing
///   3.20 — L72 (#2074): a page link on a line of the volume's own Contents opens what begins on its page,
///          a division before a document the page is printed in (`PageLink`'s `fromContents:`)
///   3.21 — L109 (#2043): *Open Documents In* is applied when a document opens and not when the reader comes back to
///          it, its tab chosen again or Back gone to it (``openedHere``, ``arrivedByBack``, ``ReaderStart``; the owner's
///          answer of 2026-12-05), so under Read a rail the reader opened stays open
///   3.22 — L105 (#2071): Source Explorer and Related Documents open with the parsed document's year
///          (`DocumentViewModel.sourceExplorerYear`), the Office's where the dateline misprints it
///   3.23 — L113 (#2107): a page link that opens its volume's page in Browse hands it the printed page on
///          history.state.gov to offer (`FollowedPageLink.printedPage`), where the site has it
///   3.24 — 2026-12-09 (row Copy-6m): the missing volume's sentence, the cross-reference's download message and a
///          person's mention count are FRUSCoreKit's `ReaderCopy`, word for word
///   3.25 — 2026-12-18 (row L147, #2276): the rail opens Chronology on the days around this document, in a window
///          where there is one and in the reader's sheet where there is not
///   3.26 — 2026-12-18 (row L147, #2272): the rail's On the Map menu opens Series Maps on the map chosen
///          (`AppState.seriesMapChoice`)
///   3.27 — L165 (the owner's answer 732): the sheet for a changed document is titled as the bar is (`displayTitle`),
///          where a document opened from a cross-reference read `d34`
///   3.28 — L165 (the owner's answer 742): Handoff sends the document's own heading once it's read, where it sent what
///          the route in had passed (`DocumentViewModel.entryAsRead`); the bar falls back to the same name (`title(of:)`)
///   3.29 — L173 (the owner's answer 752): a document whose volume wasn't here loads when the volume arrives
///          (`DocumentLoadFollower`), and asks the index again once it has read the volume, where the page waited to
///          be opened again
///   3.30 — L173 (the owner's answer 747): a document in a volume the catalogue doesn't list says that the app can't
///          download it, where it sent the reader to Browse, which doesn't list it either
///   3.31 — L173: a cross-reference into such a volume says so too, and its alert offers no **Download Volume**, which
///          did nothing
///   3.32 — L173: a document whose type the reader corrects is drawn again where they are, with its badge and title,
///          where the page kept its old shape until it was opened again
///   3.33 — L173 (the owner's answer 799): the graph's sheet says that the index would not open, where it was about
///          to appear for good
///   3.34 — L173 (the owner's answer 794): *Remove Highlight* points at the highlight that was tapped, where it pointed
///          at the page
///   3.35 — L197 (#2417): on an iPad with the rail beside the document, a bar under the text turns the page
///          (`VolumePageBar`)
///   3.36 — L197 (#2422): a summary being made says which part it's on, with *Stop* (`SummaryRunRow`), in the strip and,
///          for a first one, where the strip will be. At the accessibility text sizes the summary there steps aside for it.
///          A finished summary of a long document says *Summarized in parts*, for *in sections* (the owner's answer 981)
///   3.37 — L210 (the owner's answer 1069): a page link whose page couldn't be read from the index says so on the volume's
///          page, and a selected person whose documents couldn't be counted isn't *Not found in indexed documents*
///   3.38 — 2026-12-31 (row L207; the owner's answers 963, 1059 and 1063): seven highlight colors, by the reader's names for
///          them. The menu over a selection begins with the two used last and *Highlight*, which lists all seven; and a tap on
///          a highlight says its color, moves it to another and takes it off (`HighlightCard`), where it asked only whether to
///          remove it
///   3.39 — 2026-12-31 (row L201; the owner's answers 1090 to 1093 and 1095): at iOS's five text sizes for accessibility, a narrow page,
///          as on an iPhone held upright, has narrow margins, and the bar under the text turns it in place of its edges; and
///          the summary over it is one line, which opens it in the rail. The summary's heading stands on several lines where
///          one can't hold it. VoiceOver says that a passage is highlighted, and in what color (#2428)
///   3.40 — 2026-12-31 (row L216; the owner's answers 1100, 1107 and 1108): the rail lists the document's highlights, and a row
///          of the list goes to its passage. A rail that covers the page closes for it
///   3.41 — 2027-01-01 (row L217): a link to a footnote of this document leads there each time it's followed, where a second tap
///          on the same one did nothing. And a document opened at a footnote doesn't go back to it when the reader, who has
///          since followed a link to another note of it, comes back from another document or another tab
struct DocumentView: View {

    @Environment(AppState.self) private var appState
    /// #338 step 2: this scene's identity, so a word-cloud hand-off is addressed to THIS window.
    @Environment(\.sceneID) private var sceneID
    @Environment(\.modelContext) private var modelContext

    let entry: DocumentBrowserEntry

    /// Where a document-to-document jump should go, when this view is **not** hosted by the
    /// Browse tab (#750 / audit H-10, M-15).
    ///
    /// Cross-reference taps and edge-tap page-turns default to `openTab(.browse)` +
    /// `openBrowseDocument`, which is right for the Browse stack and wrong everywhere else. Three
    /// sheets push `DocumentView` on their **own** stacks — Chronology, Citation Lookup, and the
    /// in-document cross-reference graph — and for those the Browse append happened *beneath the
    /// still-presented sheet*: the tap looked dead, and the user later found a pile of documents on
    /// a stack they never navigated, with their chronology or lookup context gone.
    ///
    /// A host that passes this keeps the jump inside its own stack, so the reader stays where they
    /// are. Every iOS reader host now passes one — Browse, Search, the reader sheets, the standalone
    /// window, and `InPlaceDocumentReader` for documents opened inside Research, Collections, Settings
    /// and the Archives Visit editor (2026-09-11). `nil` falls back to the scene-addressed Browse
    /// hand-off.
    var onNavigateToDocument: ((DocumentBrowserEntry, DocumentJump) -> Void)? = nil

    /// Whether the host shows this document because Back went to it (L109, #2043), so that *Open Documents In* is not
    /// applied again (the owner's answer of 2026-12-05: Back keeps the rail as the reader left it).
    ///
    /// Only Browse's two-pane layout needs to say so: it draws the path's last level in one reader, which Back hands the
    /// document beneath (`BrowserViewModel.pathWentBack`), and a reader given a new document in place cannot tell Back
    /// from a link. A stack uncovers the reader it kept, which knows its own document (``openedHere``), so every other
    /// host leaves this `false`.
    var arrivedByBack: Bool = false

    /// Point size of the "…unavailable" empty-state glyphs (person / gloss not
    /// found sheets), scaled with Dynamic Type relative to `.largeTitle` so the
    /// glyph tracks the message text. Clamped via `FRUSTheme.cappedGlyphSize`
    /// at each site.
    @ScaledMetric(relativeTo: .largeTitle) private var notFoundGlyphSize: CGFloat = 44

    @State private var vm: DocumentViewModel?

    /// The navigation title: the parsed title once the document loads (derived through the
    /// index's own `extractHeader`, so a head-nested source note can never ride along — #888),
    /// else the stored header run through `DocumentHeaderDisplay.trimmedHeader` (a device whose
    /// index predates the v15 extraction fix can still hold a leaky header until it re-indexes),
    /// else the document id so the bar is never blank.
    private var displayTitle: String {
        if let title = vm?.documentTitle, !title.isEmpty { return title }
        return Self.title(of: vm?.entryAsRead ?? entry)
    }

    /// The name an entry gives its document: its heading, without a source note that ran on into it, or its id where it
    /// has none. The bar shows it until the document is read, and Handoff sends it.
    ///
    /// - Parameter document: The entry, as read (`DocumentViewModel.entryAsRead`) once there is one.
    static func title(of document: DocumentBrowserEntry) -> String {
        document.header.isEmpty ? document.documentId : DocumentHeaderDisplay.trimmedHeader(document.header)
    }
    /// Drives the single consolidated sheet for all DocumentView-level presentations (F-024).
    @State private var activeSheet: DocumentSheet?
    /// Set when a cross-reference targets a document in an undownloaded volume; drives a
    /// prompt offering to download it (or view the connection graph) rather than silently
    /// redirecting.
    @State private var crossRefDownloadVolumeId: String? = nil

    /// The footnote to reveal in the rendered document (#988), seeded from `entry.footnoteAnchor`
    /// when the reader arrived by following a reference to a note, and re-set in place, each time
    /// anew, when they follow one that points at a note in this same document.
    @State private var revealedFootnote: FootnoteReveal? = nil
    /// The index entry a "See" reference on the page named, to scroll to (Lane 2 of the editors'
    /// annotations follow-ups plan), or `nil`.
    @State private var revealedIndexEntry: IndexEntryReveal? = nil
    /// The highlight to go to, the one whose row was chosen in the rail (L216), or `nil`.
    @State private var revealedHighlight: HighlightReveal? = nil
    /// Selected detent for the cross-reference graph sheet; starts at `.large`
    /// so the graph never opens half-height (Session 161).
    @State private var graphSheetDetent: PresentationDetent = .large

    // MARK: Highlight state
    /// The `DocumentHighlight.id` of the most recently created highlight. Non-nil while the rail's
    /// transient "Add Note to Highlight" row should appear (a colour was just chosen from the
    /// selection's edit menu); cleared once the linked note is composed.
    @State private var pendingHighlightLink: UUID? = nil
    /// WebKit selection range — `(start, end)` UTF-16 offsets (the
    /// `DocumentHighlight.startOffset` coordinate space; `frus-selection.js` counts a JS string's
    /// `length`, which is UTF-16 code units). This comment said Unicode scalar; the three units
    /// agree on every BMP character, which is what kept the mismatch invisible.
    /// Set by `onSelectionChanged` from `FRUSDocumentWebView`.
    @State private var webKitSelectionRange: (Int, Int)? = nil
    /// Raw selected text from the WebKit renderer. Pre-populates the NARA lookup field.
    @State private var webKitSelectedText: String? = nil
    /// The enclosing footnote body for a footnote selection (the JS `blockText`, #269), or
    /// `nil` for an in-document selection. Feeds the NARA lookup's candidate-citation scan.
    @State private var webKitSelectedBlockText: String? = nil
    /// The last *valid in-document* selection range, preserved across the false
    /// `selectioncleared` the system overflow "···" menu fires when it blurs the web
    /// view (see `onSelectionCleared`). `webKitSelectedText` already survives that
    /// blur for the NARA button; this is its offset twin, so the "Add Selection as
    /// Excerpt" action — which on iPhone lives behind that overflow menu — still
    /// captures the A9 anchors (offsets + rendering version) instead of freezing
    /// text-only. Nil'd whenever a selection with no valid offsets replaces it.
    @State private var lastValidSelectionRange: (Int, Int)? = nil
    /// The highlight tapped last. It's kept once the reader has chosen, so that the card doesn't move as it closes.
    @State private var tappedHighlight: HighlightTap?
    /// Whether the card over ``tappedHighlight`` is up.
    @State private var isShowingTappedHighlight = false

    // MARK: Keyboard + find state (CW-6)

    /// Raises this document's system find bar (UI review F-7). One per reader, like the macOS
    /// `DocumentFindController`, so a document opened in a sheet over another one searches its
    /// own text. Handed the live `WKWebView` by the representable.
    @State private var findPresenter = DocumentFindPresenter()

    /// Which page-turn chevron the pointer is over, keyed by its SF Symbol name (UI review F-10).
    ///
    /// Keyed by symbol rather than by a Bool per side because the two zones share one builder;
    /// the symbol is already threaded in and is distinct between them ("chevron.left" /
    /// "chevron.right"). Inert on touch — a finger never hovers — so the chevrons simply stay at
    /// their resting opacity there.
    @State private var hoveredEdge: String? = nil

    /// Whether this reader is the one the keyboard commands should act on (UI review F-6).
    ///
    /// **iOS focus is not macOS focus, and this flag is the whole difference.** On macOS every
    /// `MacDocumentView` owns a window, so "the key window's document" is unambiguous and
    /// `.focusedSceneValue` needs no help. iOS puts every reader in ONE scene: the Browse tab's
    /// stack and the Search tab's stack can each hold a live `DocumentView`, and seven more
    /// sites present one in a sheet over the first. All of them would publish, and the one that
    /// won would not reliably be the one on screen — a ⌘⌥↓ that turned the page of a document
    /// in a hidden tab is worse than no shortcut at all.
    ///
    /// So the value is published only while this reader is on screen, and `nil` otherwise:
    /// `onAppear` claims the menu, `onDisappear` relinquishes it. A sheet-hosted reader appears
    /// after its host and so takes over; dismissing it hands the menu back.
    @State private var ownsKeyboardCommands = false
    /// Research rail visibility (persisted; shared with macOS via AppStorage). On a regular-width iPad
    /// it shows the trailing column; on iPhone it shadows the `.researchRail` sheet's presence
    /// and gates the Read-mode edge-tap zones; on an iPad at compact width it is left alone, for the
    /// column to read when the width comes back (L19, IPA-6, ``railIsSheet``). The per-accordion
    /// expansion keys are owned by ``ResearchRailView``.
    @AppStorage("frus.document.researchPanel.visible")  private var panelVisible    = true
    /// The user's persisted find-related weight tuning (#308), captured into the request on open.
    @AppStorage(SettingsKeys.relatedAxisWeights) private var relatedWeights = AxisWeights.default
    /// Whether the Read-mode edge-tap "page-turn" zones are active (Session 154).
    @AppStorage(SettingsKeys.edgeTapNavigationEnabled) private var edgeTapNavigationEnabled = true
    /// Which mode (Read/Research/remember-last) a document opens in (Session 154).
    @AppStorage(SettingsKeys.defaultDocumentMode) private var defaultDocumentMode: DefaultDocumentMode = .rememberLast
    /// The document this reader is counted as showing in ``readerLedger``, from its per-open task until it leaves the
    /// screen (L37, F11).
    @State private var countedShowing: ReaderRebuildLedger.Key?
    /// The document this reader last ran its per-open task for (L109, #2043). When the task runs again for it, the reader
    /// has come back to the document, its tab chosen again or Back uncovering it in a stack, and nothing opened. `nil`
    /// until the task's first run.
    @State private var openedHere: String?
    /// The readers on screen in every scene, which tell a reader built again from a document opened (L37, F11).
    private static let readerLedger = ReaderRebuildLedger()

    @Environment(\.openWindow) private var openWindow
    // NO `@Environment(\.openURL)` HERE — deliberately, and do not re-add it.
    //
    // This view INSTALLS an `OpenURLAction` (see `documentContent`) to route frusexplorer://
    // links, so reading the same key made it depend on a value it also writes. `OpenURLAction`
    // wraps a closure and never compares equal to the previous one, so every body evaluation
    // published a "new" value, invalidating the view that read it, which rebuilt the action.
    // Measured on iPad with the body counter armed: 750+ `DocumentView.body` evaluations for ONE
    // document open, accelerating 3/s → 31/s, with `_printChanges` naming `_openURL` each time —
    // enough main-thread work to trip the 10s scene-update watchdog.
    //
    // External (non-FRUS) cross-reference URLs now go straight to `UIApplication.shared.open`
    // in `handleCrossRefTap`.
    /// `true` only where a second window opens: an iPad with windows, never a phone, the
    /// iPhone Duo included (``AuxWindowGate``). The rail's tools open as windows there and as
    /// sheets elsewhere, and "Open in New Window" is offered only there, never where `openWindow`
    /// would silently no-op. `sizeClass == .regular` is true on *all* iPads and
    /// is therefore the wrong proxy for multi-window capability.
    @AuxWindowGate private var opensAuxWindows

    /// `true` on iPhone — the rail presents as a bottom sheet there; iPad (and any regular-width
    /// idiom) gets the trailing column. Uses `userInterfaceIdiom`, not `sizeClass`, because an
    /// iPhone Plus/Max in landscape reports `.regular` yet must still use the sheet (the same idiom
    /// probe `Browser/BrowserView` uses).
    private var isPhone: Bool { UIDevice.current.userInterfaceIdiom == .phone }

    /// The width this reader is laid out at. An iPad meets compact width in Split View, Slide Over, a
    /// narrow window, and inside a form sheet, where the rail goes the iPhone's way (``railIsSheet``).
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    /// Whether the rail is the tap-to-open bottom sheet (`.researchRail`) rather than the trailing
    /// column: on iPhone, and on an iPad at compact width (L19, #1919, IPA-6).
    ///
    /// At compact width SwiftUI presented the rail's `.inspector` (until R6a) as a sheet. Checked on 2026-11-16
    /// (iPad Pro 13-inch (M5), iOS 27.0): a document opened from Project Home, which reads inside a form
    /// sheet, showed no rail with its toggle on; toggled off and on, the rail came up as a full-height
    /// sheet covering the document; and that sheet's closing — by Cite, or by the window widening —
    /// wrote the stored rail setting off, so the next document at full width opened without the rail.
    /// The narrowest Windowed Apps window did the same. So at compact width an iPad's rail is the
    /// iPhone's: opened by the reader, in a medium sheet, and leaving the stored setting, which is the
    /// column's at regular width, as it was.
    private var railIsSheet: Bool { isPhone || horizontalSizeClass != .regular }

    /// The text size set in iOS's Settings, which a document's text follows (L201).
    @Environment(\.dynamicTypeSize) private var systemTextSize
    /// How wide the page is, once it's been laid out.
    @State private var pageWidth: CGFloat?
    /// Whether the rail's sheet was opened by the summary's line over the page, and so begins at the summary (L201).
    @State private var railOpensAtSummary = false
    /// Whether the rail's Summary section is unfolded: the key that ``ResearchRailView`` keeps it under.
    @AppStorage("frus.document.researchPanel.summary") private var summarySectionIsOpen = true

    /// Whether the page is a narrow one with its text at one of iOS's sizes for accessibility: an iPhone's held upright, or an
    /// iPad window's as narrow (L201; the owner's answer 1092). Its margins are then 16 points and not 48
    /// (`ReaderPage.largeTextCSS(for:at:)`), so that a line holds about 16 letters and not 13.
    private var isNarrowAtLargeText: Bool {
        guard let pageWidth else { return false }
        return systemTextSize.isAccessibilitySize && pageWidth <= CGFloat(ReaderPage.narrowPage)
    }

    /// Whether a page is turned by the bar under the reader's column (``VolumePageBar``) and not by its edges: on an iPad
    /// while the rail stands beside the document (L197, #2417), and on a narrow page at the sizes for accessibility, where
    /// words and links reach under the edges and a tap on a link would turn the page (L201).
    ///
    /// The bar doesn't follow *Edge-Tap Page Turn*, for the reason that the keyboard doesn't (``documentCommands``): the
    /// setting is there because a touch near an edge can turn the page by accident, and a button can't be pressed so.
    private var turnsPagesByBar: Bool { isNarrowAtLargeText || (!railIsSheet && panelVisible) }

    /// The width of the rail's column at regular width: the width Browse's two-pane gate budgets for it, which is
    /// the width SwiftUI's `.inspector` gave the rail before the column became the reader's own (R6a, F8).
    private static var railColumnWidth: CGFloat { BrowseTwoPaneMetrics.researchRailWidth }

    @Query private var highlights:             [DocumentHighlight]
    /// The newest highlight in any document, whose color ⇧⌘H highlights in (L207).
    @Query(HighlightColorsUsed.newest) private var newestHighlight: [DocumentHighlight]
    /// The preferences record that holds what the reader calls the highlight colors (L207).
    @Query(sort: \SyncedPreferences.createdAt) private var preferences: [SyncedPreferences]
    /// What the reader calls the highlight colors.
    private var highlightNames: HighlightColorNames { HighlightColorNames(in: preferences) }
    /// This document's `document_revisions` row (R-5 P2), loaded per open; nil until read or when
    /// the volume has never been re-indexed. Feeds `DocumentChangeBanner` beside the highlight check.
    @State private var revision: IndexingPipeline.DocumentRevision?
    @Query private var documentNotes:          [ResearchNote]
    @Query private var documentTagAssignments: [DocumentTagAssignment]
    @Query(sort: \UserTag.name) private var allUserTags: [UserTag]

    // MARK: - Init

    /// - Parameters:
    ///   - entry: The document to read.
    ///   - onNavigateToDocument: where document-to-document jumps go when this reader is
    ///     hosted by a sheet rather than the Browse tab (#750). See the property's doc comment.
    ///   - arrivedByBack: Whether the host shows the document because Back went to it (L109). See the property's doc
    ///     comment.
    init(entry: DocumentBrowserEntry,
         onNavigateToDocument: ((DocumentBrowserEntry, DocumentJump) -> Void)? = nil,
         arrivedByBack: Bool = false) {
        self.entry = entry
        self.onNavigateToDocument = onNavigateToDocument
        self.arrivedByBack = arrivedByBack
        let vId = entry.volumeId
        let dId = entry.documentId
        self._highlights = Query(
            filter: #Predicate<DocumentHighlight> { h in
                h.volumeId == vId && h.documentId == dId
            },
            sort: \DocumentHighlight.createdAt
        )
        self._documentNotes = Query(
            filter: #Predicate<ResearchNote> { n in
                n.volumeId == vId && n.documentId == dId
            },
            sort: \ResearchNote.lastModified,
            order: .reverse
        )
        self._documentTagAssignments = Query(
            filter: #Predicate<DocumentTagAssignment> { a in
                a.volumeId == vId && a.documentId == dId
            }
        )
    }

    var body: some View {
        Group {
            if let vm {
                loadedView(vm: vm)
            } else {
                ProgressView(String(localized: "document.initializing",
                                    defaultValue: "Opening document…"))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        // Use .task(id:) rather than .onAppear so that SwiftUI auto-cancels and
        // restarts the task whenever the entry identity changes. This is necessary
        // because NavigationSplitView reuses the same DocumentView instance when the
        // detail column's last path element changes from one .document entry to another
        // (cross-reference taps and search-result selections both hit this path).
        // When reused, `entry` is updated as a prop but `@State var vm` retains the
        // old DocumentViewModel — so the body shows the old document until we reset.
        //
        // The id string encodes both documentId and volumeId so cross-volume references
        // (same docId, different volume) also trigger a reset.
        // R-5 P3b-7: a Summarize Again that failed AFTER its sheet was dismissed. Success already
        // reaches this document through `revisionReviewToken`; this is the other half, routed onto
        // the same `summarizationError` surface the document's own Regenerate uses, and claimed
        // only by the document it names.
        .onChange(of: appState.summarizeAgainFailure) { _, failure in
            guard let failure,
                  failure.volumeId == entry.volumeId,
                  failure.documentId == entry.documentId else { return }
            vm?.summarizationError = failure.message
            appState.summarizeAgainFailure = nil
        }
        // L197 (#2422): a summary of this document is being made, whichever page or sheet started it, as when this page was
        // left meanwhile and is opened again. It takes the new summary, or says why there is none.
        .onChange(of: vm?.summaryToFollow, initial: true) { vm?.followSummary(context: modelContext) }
        // R-5 P3: a review write anywhere (this sheet, Research, the hub) re-reads the row.
        .onChange(of: appState.revisionReviewToken) { _, _ in
            // R-5 P3b-7: the carousel is a snapshot ARRAY, not a `@Query`, so a summary made from
            // the review sheet is invisible until something reloads it. Without this the reader
            // presses Summarize Again, closes the sheet, and finds the same summaries as before.
            // Position-preserving because this token fires on every review write, and a plain
            // `loadSummaries` sends the reader back to summary 1 when they mark a change reviewed.
            vm?.reloadSummariesPreservingSelection(context: modelContext)
            Task {
                revision = await DocumentChangeBanner.revision(volumeId: entry.volumeId,
                                                               documentId: entry.documentId,
                                                               pipeline: appState.indexingPipeline)
            }
        }
        .task(id: entry.documentId + "/" + entry.volumeId) {
            // L37 (F11): whether this run opens the document or is its reader built again by a layout that changed with
            // width, asked first, before anything here awaits, so that the moment it reads is this reader's start.
            let builtAgain = startShowing(entry)
            // L109 (#2043): a run for the document this reader last ran for, or for the one Back went to, is the reader
            // come back to it, which keeps the rail as the reader left it, as a rebuild does. Asked before anything here
            // awaits, as the ledger is.
            let start = Self.readerStart(builtAgain: builtAgain, openedHere: openedHere, document: entry.id,
                                         arrivedByBack: arrivedByBack)
            openedHere = entry.id
            // Reset vm if we detect view reuse for a different entry.
            // bootstrapViewModel() alone is not enough because it guards on vm == nil.
            if let existingVm = vm,
               existingVm.entry.documentId != entry.documentId
                   || existingVm.entry.volumeId != entry.volumeId {
                vm = nil
                // A different document is loading into this reused view. Clear ALL selection-derived
                // state — not just the geometry — because Phase B made the range/text load-bearing:
                // `createHighlight` falls back to `lastValidSelectionRange`, and the edit menu's
                // NARA look-up and note-linking read `webKitSelected*`/`pendingHighlightLink`. The
                // reloaded web view won't reliably fire `selectioncleared`, so anything left set here
                // would act against the NEW document — a wrong-offset highlight, or a note bound to
                // the outgoing document's highlight. (macOS clears the equivalent block in
                // HighlightCoordinator.reset(); this is the iOS twin the Phase-A note deferred.)
                clearSelectionState()
            }
            // #988: the note this navigation was aimed at. Seeded here rather than in an `onAppear`
            // so a REUSED view (the iPad two-pane detail pane renders one `DocumentView` and swaps
            // its `entry`) picks up the new entry's anchor and drops the previous document's. The reader
            // come back to the document passes here too, and isn't taken to the note again (L217).
            revealedFootnote = entry.footnoteAnchor.map(FootnoteReveal.init(openedAt:))
            revealedIndexEntry = nil
            revealedHighlight = nil
            // R-5 P2: this document's recorded change, if an update stamped one. Per entry, so a
            // reused view swaps it with the document.
            revision = await DocumentChangeBanner.revision(volumeId: entry.volumeId,
                                                           documentId: entry.documentId,
                                                           pipeline: appState.indexingPipeline)
            // Apply the default document mode on open (owner decision D2). On iPad/Mac the rail is the
            // persistent trailing column: .read closes it, .research opens it (via `panelVisible`),
            // .rememberLast leaves the persisted state untouched (defaults open).
            //
            // On iPhone the rail is a TRANSIENT bottom sheet, and per #404 it is ALWAYS user-triggered
            // — never auto-presented by the default mode, because a sheet covering the document on
            // every open is intrusive. So every mode resolves to CLOSED on iPhone (which also makes a
            // fresh install's unset `panelVisible` key, defaulting `true`, read as closed).
            //
            // L37 (F11) and L109 (#2043): never on an iPad reader built again for the document it showed, or come back
            // to it, which keeps the rail as the reader left it. `railSetting(for:isPhone:start:)` has the rule.
            if let rail = Self.railSetting(for: defaultDocumentMode, isPhone: isPhone, start: start) {
                panelVisible = rail
            }
            // #404: the iPhone rail is user-triggered only, so never leave its sheet up across a
            // document open — including SwiftUI view reuse, where a sheet raised for the PREVIOUS
            // document would otherwise persist over the new one. No-op on a fresh open (activeSheet is
            // already nil); inert where the rail is the column and `activeSheet` is never
            // `.researchRail`. The `onChange` below keeps `panelVisible` in sync on an iPhone's
            // dismissal. L19 (IPA-6): a compact iPad's rail sheet is the iPhone's, and closes so too.
            if railIsSheet, activeSheet?.id == "researchRail" { activeSheet = nil }
            // Wave R-2a: the `appState.logEvent(.documentOpen(…))` that used to sit here is gone.
            // It recorded the open a second time, ~50 lines from
            // `DocumentViewModel.recordReadingHistory` below, into a store nothing but the session
            // log read — the duplication this wave exists to remove. Reading history is the trail.
            loadIfItWaited()
            bootstrapViewModel()
        }
        // The page loads when what it waits for is here: the app's start, for a restored window that
        // outraces the boot (F-19), or the document's volume (L173, the owner's answer 752).
        // `bootstrapViewModel` cannot retry: it guards on `vm == nil`, and the vm exists from the
        // first attempt.
        .modifier(DocumentLoadFollower(volumeId: entry.volumeId, gate: loadGate,
                                       load: loadIfItWaited, readIndexAgain: readIndexAgain))
        // vm.documentTitle is set after the document loads; it provides a real
        // title for cross-reference targets, which are created with header: "".
        // Falls back to entry.header (known at browse time) or to entry.documentId
        // as a last resort so the navigation bar is never blank.
        .navigationTitle(displayTitle)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        // #888: the system inline title is single-line and clips a long document title at the
        // screen edge — the owner's build-43 screenshot shows one running off the right of an
        // iPad. A `.principal` item replaces the bar's title VIEW (while `.navigationTitle`
        // above still feeds the back-button menu, Handoff, and the app switcher) and is the
        // one way to let the title wrap.
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(displayTitle)
                    .font(.subheadline.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.9)
                    // The bar proposes a single-line height to its principal view; without
                    // claiming the wrapped ideal height the Text truncates to one line and the
                    // second line this item exists for never renders.
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }
        }
        #endif
        .userActivity(AppActivityTypes.document, element: vm?.entryAsRead ?? entry) { document, activity in
            activity.title = Self.title(of: document)
            activity.userInfo = ["volumeId": document.volumeId, "documentId": document.documentId]
            activity.isEligibleForHandoff = true
        }
        // UI review F-6 / P-12: this reader's keyboard commands, published for the iOS
        // Document and Find menus. `nil` while the reader is off screen — see
        // `ownsKeyboardCommands` for why iOS cannot simply publish unconditionally the way
        // `MacDocumentView` does.
        .focusedSceneValue(\.documentCommands, ownsKeyboardCommands ? documentCommands : nil)
        .onAppear {
            ownsKeyboardCommands = true
            #if DEBUG
            print("[DocumentView] keyboard commands claimed by \(entry.volumeId)/\(entry.documentId)")
            #endif
        }
        .onDisappear {
            ownsKeyboardCommands = false
            stopShowing()
            #if DEBUG
            print("[DocumentView] keyboard commands released by \(entry.volumeId)/\(entry.documentId)")
            #endif
        }
    }

    // MARK: - The rail through a rebuild (L37, F11) and a return (L109, #2043)

    /// Counts this reader as showing `entry` in its scene, and answers whether it is that document's reader built again
    /// rather than the document opened (L37, F11; ``ReaderRebuildLedger``).
    ///
    /// A reader already counted for another document is this view given a new one in place, by a page turn or a link,
    /// which is an open whatever the ledger holds. A reader already counted for `entry` ran its task again without
    /// leaving the screen, which opens nothing.
    ///
    /// - Parameter entry: The document the per-open task is for.
    /// - Returns: `true` when the reader is the document's built again, so that *Open Documents In* is not applied.
    private func startShowing(_ entry: DocumentBrowserEntry) -> Bool {
        let key = ReaderRebuildLedger.Key(scene: sceneID?.raw, document: entry.id)
        guard countedShowing != key else { return true }
        let now = ContinuousClock.now
        let turnedInPlace = countedShowing != nil
        if let previous = countedShowing {
            Self.readerLedger.readerStops(showing: previous, at: now)
        }
        countedShowing = key
        let builtAgain = Self.readerLedger.readerStarts(showing: key, at: now)
        return builtAgain && !turnedInPlace
    }

    /// Takes this reader off the ledger as it leaves the screen (L37, F11).
    private func stopShowing() {
        guard let key = countedShowing else { return }
        Self.readerLedger.readerStops(showing: key, at: .now)
        countedShowing = nil
    }

    /// How a reader's per-open task came to run, which decides whether *Open Documents In* is applied (L37, F11; L109,
    /// #2043). The task runs each time the reader comes to the screen, and only an open applies the setting: the
    /// setting chooses how a newly opened document starts, and the rail's toggle wins for a document being read.
    ///
    /// Version history:
    ///   1.0 — L109 (#2043): initial implementation, where L37's rule read one flag for its rebuild
    enum ReaderStart: Equatable, Sendable {
        /// The document opened: from a list, a search, a link, a page turn or a hand-off. The setting applies.
        case opened
        /// The document's reader built again by a layout that changed with width (L37, F11; ``ReaderRebuildLedger``).
        case builtAgain
        /// The reader come back to a document it showed: its tab chosen again, Back uncovering it in a stack, or Back
        /// going to it in Browse's two-pane layout (L109, #2043).
        case returned
    }

    /// How this run of a reader's per-open task came about (L37, F11; L109, #2043).
    ///
    /// Before L109 a reader's return was taken for an open whenever it came more than ``ReaderRebuildLedger/window``
    /// after the reader left: under Read, the rail a reader opened closed when its tab was chosen again 3 s later
    /// (#2043, measured on an iPad Pro 13-inch (M5) under iOS 27.2), and Back to a document applied the setting too.
    /// The owner's answer of 2026-12-05 keeps the rail through Back as through a tab: only an open applies the setting.
    ///
    /// - Parameters:
    ///   - builtAgain: Whether the ledger reads the reader as its document's built again (``ReaderRebuildLedger``).
    ///   - openedHere: The document the reader last ran its task for, or `nil` before its first run.
    ///   - document: The document this run is for (`DocumentBrowserEntry.id`).
    ///   - arrivedByBack: Whether the host shows the document because Back went to it (``arrivedByBack``).
    /// - Returns: A rebuild, a return, or an open.
    static func readerStart(builtAgain: Bool, openedHere: String?, document: String,
                            arrivedByBack: Bool) -> ReaderStart {
        if builtAgain { return .builtAgain }
        if arrivedByBack || openedHere == document { return .returned }
        return .opened
    }

    /// What a reader's per-open task writes to the stored rail setting, or `nil` to leave it as it is (D2, Session 154;
    /// #404; L37, F11; L109, #2043).
    ///
    /// - On iPhone the rail is a sheet only the reader raises, so every mode closes it, at every start (#404).
    /// - On iPad a reader built again for the document it showed, or come back to it, writes nothing, so the rail stays
    ///   as the reader left it. Before L37 a rebuild applied the mode again: under Read a window resized across
    ///   Browse's two-pane width closed the rail the reader had opened (F11), and under Research the same code opened
    ///   one the reader had closed. Before L109 a return did the same (#2043).
    /// - Otherwise, at an open, the mode: Read closes the rail, Research opens it, Remember Last leaves it.
    ///
    /// - Parameters:
    ///   - mode: *Open Documents In*.
    ///   - isPhone: Whether the reader runs on an iPhone.
    ///   - start: How the per-open task came to run (``readerStart(builtAgain:openedHere:document:arrivedByBack:)``).
    /// - Returns: The rail setting to store, or `nil` to store nothing.
    static func railSetting(for mode: DefaultDocumentMode, isPhone: Bool, start: ReaderStart) -> Bool? {
        if isPhone { return false }
        guard start == .opened else { return nil }
        switch mode {
        case .read:         return false
        case .research:     return true
        case .rememberLast: return nil
        }
    }

    // MARK: - Keyboard Commands (UI review F-6 / P-12)

    /// This reader's actions for the iOS **Document** and **Find** menus.
    ///
    /// Deliberately a SUBSET of what `MacDocumentView` publishes, and the omissions are
    /// properties of the platform rather than unfinished work:
    ///
    /// - `printDocument` — the Mac runs `WKWebView.printOperation(with:)` against an
    ///   `NSPrintInfo` and an `NSWindow`. iOS has no equivalent here (the app has no
    ///   `UIPrintInteractionController` anywhere), so the closure is a no-op and the iOS Find
    ///   menu offers no Print item. A menu entry wired to nothing is worse than no entry.
    /// - `openInNewWindow` — `openWindow(value:)` silently does nothing on iPhone and on any
    ///   iPad without Stage Manager, which is why the rail's own "Open in New Window" is gated
    ///   on ``AuxWindowGate``. The menu applies the same gate.
    /// - `findNext` / `findPrevious` — `UIFindInteraction` owns next/previous itself, inside
    ///   the find bar it presents. Declaring ⌘G against it would be a second owner of a key
    ///   the system already binds.
    ///
    /// Two fields differ from the Mac's in a way that matters:
    ///
    /// - `isResearchPanelVisible` reads `railToggleActive`, NOT the raw `panelVisible`. On
    ///   iPhone the rail is a sheet and `panelVisible` merely shadows it, so binding the menu
    ///   toggle to the stored key would render the wrong checkmark on every iPhone.
    /// - `goPrevious`/`goNext` route through `navigateToAdjacentDocument`, which REPLACES the
    ///   top of the host's stack. macOS appends. The difference is deliberate: appending cost
    ///   one Back tap per document turned (audit M-17a), and a keyboard page-turn must behave
    ///   exactly like the edge tap beside it.
    ///
    /// **Not gated on `edgeTapNavigationEnabled`, and that is not an oversight.** That setting
    /// exists because a *touch* zone at the screen edge misfires — a reader brushing the margin
    /// while scrolling loses their place (Session 154). ⌥⌘↑ cannot be pressed by accident, so
    /// gating the keyboard on the touch escape hatch would take page-turning away from the
    /// keyboard user who turned the zones off precisely because they have a keyboard.
    /// Read/Research mode is likewise not a gate here: the menu acts on the document, and the
    /// rail being open does not make the next document unreachable.
    private var documentCommands: DocumentCommandActions? {
        guard let vm, vm.renderModel != nil else { return nil }
        let previous = vm.previousEntry
        let next = vm.nextEntry
        return DocumentCommandActions(
            documentKey: "\(entry.volumeId)/\(entry.documentId)",
            canGoPrevious: previous != nil,
            canGoNext: next != nil,
            // Reads the same range `createHighlight` does, including the blur-surviving
            // fallback — otherwise ⌘⇧H would be dead exactly when the menu bar took focus
            // away from the web view.
            canHighlight: webKitSelectionRange != nil || lastValidSelectionRange != nil,
            highlightNames: highlightNames,
            highlightColorUsedLast: HighlightColorsUsed.last(newestHighlight),
            isResearchPanelVisible: railToggleActive,
            goPrevious: { if let previous { navigateToAdjacentDocument(previous) } },
            goNext: { if let next { navigateToAdjacentDocument(next) } },
            addNote: { activeSheet = .noteEditor },
            highlightSelection: { color in createHighlight(color: color) },
            toggleResearchPanel: { toggleRail() },
            openInNewWindow: {
                guard opensAuxWindows else { return }
                var id = DocumentWindowID(entry: entry)
                id.header = vm.documentTitle ?? entry.header
                openWindow(value: id)
            },
            canFindInDocument: findPresenter.canFind,
            startFindInDocument: { findPresenter.present() },
            // Owned by `UIFindInteraction`'s own bar on iOS — see the note above.
            findNext: {},
            findPrevious: {},
            printDocument: {}
        )
    }

    // MARK: - Bootstrap

    /// Why the document has not started loading, when it has not (iPad review F-19).
    @State private var loadGate: DocumentLoadGate = .open

    private func bootstrapViewModel() {
        guard vm == nil else { return }
        let allVolumes = appState.manifestStore.catalogueEntries
        let volumeEntry = allVolumes.first { $0.volumeId == entry.volumeId }
        vm = DocumentViewModel(
            entry: entry,
            volumeEntry: volumeEntry,
            parser: FRUSDocumentParser(),
            personMentionStore: appState.personMentionStore,
            astCache: appState.documentASTCache
        )
        guard let vm else { return }
        // #279 / W-4: the effective classification (index value, overrides applied) — the
        // badge and the body's shape both follow it.
        vm.effectiveClassificationLookup = { [weak appState, modelContext] volumeId, documentId in
            await DocumentClassificationOverrideStore.effective(volumeId: volumeId, documentId: documentId,
                                                                pipeline: appState?.indexingPipeline,
                                                                context: modelContext)
        }
        startLoadIfPossible()
    }

    /// Loads the document that had to wait, if what it waited for is here (L173, the owner's answer 752). The follower
    /// calls it when that comes, and so does the reader's return to this page, since it may have come behind another
    /// tab. The first call opens the gate, so the document loads once, and its visit is recorded once.
    private func loadIfItWaited() {
        guard loadGate != .open else { return }
        startLoadIfPossible()
    }

    /// Asks the index again for what this page shows from it, once the index has read the document's volume (L173):
    /// the documents before and after, and the change a volume update made.
    private func readIndexAgain() {
        Task {
            await vm?.loadAdjacentEntries(pipeline: appState.indexingPipeline)
            revision = await DocumentChangeBanner.revision(volumeId: entry.volumeId,
                                                           documentId: entry.documentId,
                                                           pipeline: appState.indexingPipeline)
        }
    }

    /// Kicks the volume load when the gate allows it — callable again when the boot race
    /// resolves (F-19), which `bootstrapViewModel` cannot be: it is guarded on `vm == nil`
    /// and the vm exists from the first attempt.
    private func startLoadIfPossible() {
        guard let vm, vm.renderModel == nil, !vm.isLoading else { return }
        // The two causes the one spinner used to hide, now recorded apart: a nil manager is
        // the app booting; an undownloaded volume is a fact about this device, stated on screen.
        // `DocumentLoadFollower` loads the document when either has passed.
        guard let dm = appState.downloadManager else {
            loadGate = .awaitingBoot
            return
        }
        guard dm.isVolumeDownloaded(entry.volumeId) else {
            loadGate = .volumeMissing
            return
        }
        loadGate = .open
        let url = dm.volumeURL(for: entry.volumeId)
        // Live-parse the publication year from the volume's TEI XML so the
        // citation tools show the volume's actual print year rather than a
        // coverage-range value that may be indexed in the bundled manifest
        // (mirrors CitationPopoverView.loadPublicationYear on macOS).
        Task {
            await vm.loadPublicationYear(from: url)
        }
        Task {
            await vm.load(volumeURL: url, chaptersMissing: appState.chapterState(of: entry.volumeId).missingIds)
            if vm.renderModel != nil {
                vm.recordReadingHistory(projectId: appState.activeProjectId, in: modelContext)
                vm.loadSummaries(context: modelContext)
                vm.refreshCrossProjectNoteCount(
                    activeProjectId: appState.activeProjectId, context: modelContext
                )
                // Adjacent-document lookup powers the Read-mode edge-tap "page-turn"
                // gesture (documentEdgeNavigationOverlay). Loaded unconditionally —
                // the overlay itself is hidden in Research mode and at volume boundaries.
                await vm.loadAdjacentEntries(pipeline: appState.indexingPipeline)
            }
        }
    }

    // MARK: - Loaded View

    @ViewBuilder
    private func loadedView(vm: DocumentViewModel) -> some View {
        if vm.isLoading {
            ProgressView(String(localized: "document.loading", defaultValue: "Loading document…"))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if vm.copyOutcome != .readAsUsual {
            // L133: a document the copy of its volume doesn't hold as published, most often one the Office published
            // after the volume was downloaded, says so and offers the update (`DocumentNotInCopyView`).
            DocumentNotInCopyView(volumeId: entry.volumeId, documentId: entry.documentId,
                                  outcome: vm.copyOutcome, reload: { startLoadIfPossible() })
        } else if let err = vm.loadError {
            ContentUnavailableView(
                String(localized: "document.error.title", defaultValue: "Failed to Load"),
                systemImage: "exclamationmark.triangle",
                description: Text(DocumentLoadError.text(of: err))
            )
        } else if let model = vm.renderModel {
            documentContent(vm: vm, model: model)
        } else {
            // F-19: the causes the one spinner used to hide, each stated. A restored
            // Stage-Manager window whose volume was removed used to sit here forever.
            switch loadGate {
            case .volumeMissing:
                ContentUnavailableView {
                    Label(String(localized: "document.volumeMissing.title",
                                 defaultValue: "Volume Not Downloaded"),
                          systemImage: "arrow.down.circle.dotted")
                } description: {
                    // L173 (the owner's answer 747): Browse lists no volume that the catalogue doesn't.
                    Text(appState.manifestStore.downloadableEntry(forVolumeId: entry.volumeId) == nil
                         ? ReaderCopy.volumeNotListedDetail
                         : ReaderCopy.volumeMissingDetail(volume: ReaderCopy.volumeName(
                             entry.volumeId, entry: appState.manifestStore.entry(forVolumeId: entry.volumeId))))
                }
            case .awaitingBoot:
                // The graph scene's #753 treatment, at the level every presentation shares.
                BootPlaceholderView(
                    detail: String(localized: "document.preparing.detail",
                                   defaultValue: "The document will appear in a moment."))
            case .open:
                // The initial render frame before `bootstrapViewModel()` fires.
                ProgressView(String(localized: "document.initializing",
                                    defaultValue: "Opening document…"))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    // MARK: - Document Content

    @ViewBuilder
    private func documentContent(vm: DocumentViewModel, model: FRUSDocumentRenderModel) -> some View {
        webKitDocumentContent(vm: vm, model: model)
            .toolbar { documentToolbar(vm: vm) }
        // Summarization failures must be visible even when the research panel is
        // hidden (Read mode) — previously they were logged and silently dropped.
        .alert(
            String(localized: "summary.error.title", defaultValue: "Summarization Failed"),
            isPresented: Binding(
                get: { vm.summarizationError != nil },
                set: { if !$0 { vm.summarizationError = nil } }
            )
        ) {
            Button(String(localized: "common.ok", defaultValue: "OK"), role: .cancel) { }
        } message: {
            Text(vm.summarizationError ?? "")
        }
        .alert(
            String(localized: "document.crossref.download.title",
                   defaultValue: "Volume Not Downloaded"),
            isPresented: Binding(
                get: { crossRefDownloadVolumeId != nil },
                set: { if !$0 { crossRefDownloadVolumeId = nil } }
            ),
            presenting: crossRefDownloadVolumeId
        ) { volumeId in
            // L173: only where the catalogue has an address for the volume. Without one the button did nothing.
            if let download = appState.manifestStore.downloadableEntry(forVolumeId: volumeId) {
                Button(String(localized: "document.crossref.download.confirm",
                              defaultValue: "Download Volume")) {
                    if let dm = appState.downloadManager { Task { await dm.enqueueDownload(download) } }
                    crossRefDownloadVolumeId = nil
                }
            }
            Button(String(localized: "document.crossref.download.viewGraph",
                          defaultValue: "View Connections")) {
                crossRefDownloadVolumeId = nil
                activeSheet = .crossReferenceGraph
            }
            Button(String(localized: "common.cancel", defaultValue: "Cancel"), role: .cancel) {
                crossRefDownloadVolumeId = nil
            }
        } message: { volumeId in
            let name = ReaderCopy.volumeName(volumeId, entry: appState.manifestStore.entry(forVolumeId: volumeId))
            Text(appState.manifestStore.downloadableEntry(forVolumeId: volumeId) == nil
                 ? ReaderCopy.crossReferenceNotListedMessage(volume: name)
                 : ReaderCopy.crossReferenceDownloadMessage(volume: name))
        }
        // Single consolidated sheet driven by the DocumentSheet enum (F-024).
        // One .sheet modifier is cheaper than 7 and makes the "only one sheet at a
        // time" constraint explicit in the type system.
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .personDetail(let person):
                PersonDetailSheet(
                    person: person,
                    mentionCount: vm.selectedPersonMentionCount,
                    unread: vm.selectedPersonIsUnread,
                    // #1351: the search opens in a Search TAB, so it is offered only where a tab
                    // hand-off lands in front of the reader — not in a popped-out document window,
                    // whose borrowed scene would switch the launcher's tab behind it.
                    onFindAllMentions: !SceneID.tabHandoffOpensInFront(from: sceneID) ? nil : {
                        activeSheet = nil
                        // Search the resolved cross-corpus rollup identity — the same identity
                        // whose count the sheet displays. The raw per-volume `ref` is shared by
                        // unrelated people across volumes, so it is only the fallback when the
                        // rollup isn't built yet (people-eval finding G).
                        if let rollupId = vm.selectedPersonRollupId {
                            appState.openSearch(SearchParameters(personRollupId: rollupId,
                                                                      personLabel: person.name), from: sceneID)
                        } else {
                            appState.openSearch(SearchParameters(
                                personRef: person.ref, personLabel: person.name,
                                personAnchor: PersonRollupAnchor(volumeId: entry.volumeId, ref: person.ref)), from: sceneID)
                        }
                        #if os(iOS)
                        // Switch to the Search tab so the handoff is visible — without this the
                        // sheet dismissed and nothing happened (people-eval finding F).
                        appState.openTab(.search, from: sceneID)
                        #endif
                    }
                )
            case .glossDetail(let gloss):
                GlossDetailSheet(gloss: gloss)
            case .citation:
                CitationSheetView(vm: vm)
            case .noteEditor:
                ResearchNoteEditorView(
                    documentId: entry.documentId,
                    volumeId: entry.volumeId,
                    activeProjectId: appState.activeProjectId,
                    indexingPipeline: appState.indexingPipeline
                )
            case .noteEditorForHighlight(let hlId):
                ResearchNoteEditorView(
                    documentId: entry.documentId,
                    volumeId: entry.volumeId,
                    activeProjectId: appState.activeProjectId,
                    linkedHighlightId: hlId,
                    indexingPipeline: appState.indexingPipeline
                )
            case .editNote(let note):
                ResearchNoteEditorView(
                    documentId: entry.documentId,
                    volumeId: entry.volumeId,
                    activeProjectId: appState.activeProjectId,
                    noteToEdit: note,
                    indexingPipeline: appState.indexingPipeline
                )
            case .crossReferenceGraph:
                if let store = appState.crossReferenceStore {
                    CrossReferenceGraphView(
                        entry: entry,
                        crossReferenceStore: store,
                        indexingPipeline: appState.indexingPipeline,
                        downloadedVolumeIds: downloadedVolumeIds
                    )
                    // The graph benefits from extra vertical room — large layouts and
                    // the force-directed simulation are easier to read at full height.
                    // Opens at .large (Session 161: a half-height canvas was the
                    // weakest first impression of the feature); the user can still
                    // drag down to .medium as a system gesture.
                    .presentationDetents([.medium, .large], selection: $graphSheetDetent)
                    // #752 (audit L-39): sheets do not reliably inherit `\.sceneID`. Its sibling
                    // `.relatedDocuments` case injects this; without it, cross-references inside a
                    // document pushed in the graph sheet posted to `.anyWindow`.
                    .environment(\.sceneID, sceneID)
                } else {
                    // #757 (audit L-44): a nil store used to present a COMPLETELY BLANK sheet — this
                    // `if let` had no else, and neither entry point checked the store first. The
                    // store is nil during search-infrastructure boot and briefly while the read-only
                    // stores are recreated after an in-session reindex, so this is reachable, not
                    // theoretical. Says "still starting" instead, reusing #753's placeholder.
                    // An index that would not open is said in its place (L173).
                    BootPlaceholderView(
                        detail: String(localized: "graphSheet.preparing.detail",
                                       defaultValue: "The cross-reference graph will appear in a moment."))
                        .givesWayToIndexFailure(in: appState)
                        .presentationDetents([.medium, .large], selection: $graphSheetDetent)
                }
            case .summarizePromptPicker:
                SummarizationPromptPickerSheet(
                    vm: vm,
                    service: appState.summarizationService,
                    activeProjectId: appState.activeProjectId
                )
            case .sourceExplorer(let note):
                SourceExplorerView(
                    rawSourceNote: note,
                    documentYear: vm.sourceExplorerYear ?? Self.extractYear(from: entry.dateline),
                    indexingPipeline: appState.indexingPipeline,
                    onRelatedDocumentTapped: { [self] vid, did in
                        handleCrossRefTap(target: did, targetVolumeId: vid, citing: nil)
                    },
                    documentHeader: entry.header,
                    documentDateline: entry.dateline,
                    documentVolumeId: entry.volumeId,
                    documentId: entry.documentId
                )
            case .tagPicker:
                UserTagPickerSheet(
                    entry: entry,
                    indexingPipeline: appState.indexingPipeline,
                    initialTagIds: Set(documentTagAssignments.map(\.tagId))
                )
            case .addToCollection:
                CollectionPickerSheet(entry: entry)
            case .addSelectionAsExcerpt(let capture):
                CollectionPickerSheet(entry: entry, excerpt: capture)
            case .personNotFound:
                personNotFoundSheet
            case .glossNotFound:
                glossNotFoundSheet
            case .naraLookup(let text, let blockContext):
                NARACatalogLookupView(initialText: text, blockContext: blockContext)
            case .reviewChanges:
                DocumentChangeReviewSheet(volumeId: entry.volumeId, documentId: entry.documentId,
                                          title: displayTitle, currentVersion: currentRenderingVersion)
            case .brokenRefExplanation(let info):
                BrokenRefExplanationSheet(info: info)
                    .presentationDetents([.medium])
            case .relatedDocuments(let request):
                RelatedDocumentsSheet(appState: appState, request: request)
                    // #338 step 4: publish this window's scene id so RelatedDocuments' open-document
                    // action targets THIS window (a sheet doesn't reliably inherit `\.sceneID`).
                    .environment(\.sceneID, sceneID)
            case .semanticMap(let request):
                // `onNavigate`: the map's scope bar carries a Topic-index door that leaves for the
                // Browse tab, so this sheet has to close behind it or the index opens underneath
                // it (#1274) — the shape `openRailTool`'s own topic door uses two screens down.
                SemanticAnalyticsView(appState: appState, continued: request,
                                      onNavigate: { activeSheet = nil })
                    .environment(\.sceneID, sceneID)
            case .chronology(let parameters):
                // L147: as Browse presents Chronology (`BrowserView`), with the store its range's save writes
                // through, and this window's scene id, which a sheet does not reliably inherit.
                ChronologyView(initialParameters: parameters)
                    .environment(appState)
                    .modelContainer(modelContext.container)
                    .environment(\.sceneID, sceneID)
            case .wordCloud(let scope):
                // #752: publish this window's scene id, exactly as the MainTabView presentation
                // this replaces did — the cloud's own Analyze / Chronology producers address it,
                // and a sheet does not reliably inherit `\.sceneID`.
                WordCloudView(scope: scope)
                    .environment(\.sceneID, sceneID)
            case .researchRail:
                // The bottom-sheet rail of an iPhone, and of an iPad at compact width (L19, IPA-6); a
                // regular-width iPad uses the trailing column. medium/large detents + a visible
                // drag indicator (owner decision D2 / plan §5). On an iPhone swipe-dismiss writes
                // panelVisible = false via the activeSheet onChange below.
                researchRail(vm: vm)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
        }
        // Trailing Research rail — a regular-width iPad only (Phase D; L19, IPA-6; R6a, F8). It shows
        // while `panelVisible` is on, and never where the rail is the `.researchRail` bottom sheet instead
        // (``railIsSheet``): an iPhone, and an iPad at compact width. This keeps the shared
        // `panelVisible` mode bit (edge-tap gate, macOS ⌘⇧R parity) but presents the right surface per
        // width.
        //
        // R6a (F8): the column is the reader's own, not SwiftUI's `.inspector`. As a window narrowed
        // to compact width SwiftUI showed the open inspector as a sheet before this view could close it
        // (L19 measured it, and wrote the stored setting off through it until the binding wrote opens
        // only). That sheet is the host 1.0 (1823) crashed in on the owner's iPad, now and then, when
        // it updated the rail without `AppState` (R6, PD21); and under iOS 27.2 it was left up after
        // the narrowing, empty, over the reader (iPad Pro 13-inch (M5) simulator, landscape, every
        // narrowing). A column the reader draws is laid out like any other view: a narrowing takes it
        // away, and no sheet is ever made of it (the owner's choice, 2026-11-19). It looks as the
        // inspector did: its background behind the bar's trailing buttons, its header below the bar.
        .safeAreaInset(edge: .trailing, spacing: 0) {
            if !railIsSheet && panelVisible {
                HStack(spacing: 0) {
                    Divider()
                    researchRail(vm: vm)
                        .frame(width: Self.railColumnWidth)
                }
                .background(Color(uiColor: .secondarySystemBackground))
                .transition(.move(edge: .trailing))
            }
        }
        // L19 (IPA-6): a compact iPad's rail sheet gives way to the column when the window widens, so
        // the two are never up at once.
        .onChange(of: horizontalSizeClass) { _, _ in
            if !railIsSheet, activeSheet?.id == "researchRail" { activeSheet = nil }
        }
        // Load the mention count for the selected person from the FTS index.
        // vm.selectedPerson is set alongside activeSheet so the task id fires correctly.
        .task(id: vm.selectedPerson?.ref) {
            guard let person = vm.selectedPerson else { return }
            await vm.loadPersonMentionCount(for: person)
        }
        // Clear the persisted person selection when any sheet closes so the
        // mention-count task does not re-fire with a stale ref after dismissal.
        // Uses activeSheet?.id (String?) rather than activeSheet directly because
        // DocumentSheet associated-value types (PersonEntry, GlossEntry) are not
        // necessarily Equatable — String? always is.
        .onChange(of: activeSheet?.id) { oldId, newId in
            sheetIdentityChanged(from: oldId, to: newId)
        }
        // Handle frusexplorer:// deep-link URLs. The body's own links come from
        // `FRUSRenderNodeHTMLSerializer` and are dispatched by `FRUSURLSchemeHandler`; this is the
        // residual `openURL` route. Three URL forms are supported:
        //
        //   frusexplorer://doc/{volumeId}/{documentId}
        //     Cross-reference navigation.  volumeId is "_" when the renderer
        //     had no explicit target volume (same volume as current document).
        //
        //   frusexplorer://person/{ref}
        //     Opens the PersonDetailSheet for the persName entry whose xml:id
        //     matches {ref}.  Resolved via vm.personsByRef.
        //
        //   frusexplorer://gloss/{ref}
        //     Opens the GlossDetailSheet for the glossary entry whose xml:id
        //     matches {ref}.  Resolved via vm.termsByRef.
        //
        // SwiftUI routes Text(AttributedString) link taps through this
        // \.openURL environment action on iOS.  On macOS the same routing
        // applies when the frusexplorer:// scheme is registered in Info.plist.
        .environment(\.openURL, OpenURLAction { url in
            guard url.scheme == "frusexplorer" else { return .systemAction }
            let parts = url.pathComponents.filter { $0 != "/" }
            switch url.host {
            case "doc":
                guard parts.count == 2 else { return .systemAction }
                let volComponent = parts[0]
                let docId        = parts[1]
                let targetVol    = volComponent == "_" ? nil : volComponent
                handleCrossRefTap(target: docId, targetVolumeId: targetVol, citing: nil)
                return .handled
            case "person":
                guard let ref = parts.first, !ref.isEmpty else { return .systemAction }
                if let person = vm.personsByRef[ref] {
                    vm.selectedPerson = person
                    activeSheet = .personDetail(person)
                }
                return .handled
            case "gloss":
                guard let ref = parts.first, !ref.isEmpty else { return .systemAction }
                if let gloss = vm.termsByRef[ref] {
                    activeSheet = .glossDetail(gloss)
                }
                return .handled
            default:
                return .systemAction
            }
        })
    }

    private var downloadedVolumeIds: Set<String> {
        guard let dm = appState.downloadManager else { return [] }
        let known = appState.manifestStore.catalogueEntries
        return Set(known.compactMap { dm.isVolumeDownloaded($0.volumeId) ? $0.volumeId : nil })
    }

    /// Reacts to the presented sheet changing identity.
    ///
    /// Extracted from the `.onChange` closure because `documentContent`'s modifier chain crossed
    /// the type checker's budget once `VolumeManifestEntry.downloadUrl` became optional (#777).
    /// The reported line is wherever the solver gave up, not the cause; a named method is solved
    /// on its own and takes the chain back under.
    private func sheetIdentityChanged(from oldId: String?, to newId: String?) {
        // Clear the persisted person selection when any sheet closes so the mention-count task
        // does not re-fire with a stale ref after dismissal.
        if newId == nil { vm?.selectedPerson = nil }
        // iPhone: `panelVisible` shadows "the rail sheet is up". Leaving `.researchRail` by ANY
        // path — swipe, the toggle, or a tile swapping the sheet for its target — writes false, so
        // the shared mode bit stays truthful and the Read-mode edge-tap zones re-enable once the
        // target is also dismissed (the gate additionally requires `activeSheet == nil`). (D2.)
        // An iPad's rail sheet, at compact width, leaves the stored setting alone: it is the
        // column's, at regular width (L19, IPA-6).
        if oldId == "researchRail", isPhone { panelVisible = false }
        if oldId == "researchRail" { railOpensAtSummary = false }
    }

    // MARK: - Tool Windows (iPad Stage Manager) / sheet fallback

    /// Shows this document's cross-reference graph. When the platform can open a
    /// second window (Stage Manager on iPad), it opens the value-based graph scene with a
    /// `GraphWindowRequest` describing this document (#317 — self-describing, so the window
    /// survives a background/relaunch); otherwise it presents the in-place sheet so the graph
    /// is reachable on every device.
    private func openCrossReferenceGraph() {
        // #597 Phase 0: the `ExploreCrossReferencesTip().invalidate(…)` that used to sit here was
        // an orphan. Its `.popoverTip` was attached to a Cross-References toolbar button the
        // Research Rail redesign removed, so the tip could never display — while this call kept
        // marking it invalidated on every document open, burning the id for every existing user.
        // That is why the tip was deleted rather than re-anchored. Phase 1 adds its replacement
        // under a new type; when it lands, its `.invalidate` belongs here.
        if opensAuxWindows {
            appState.openAuxWindow(GraphWindowRequest(entry: entry), from: sceneID, using: openWindow)
        } else {
            activeSheet = .crossReferenceGraph
        }
    }

    /// Resolves this document's source note in the Source Explorer. When multi-window is
    /// available (Stage Manager on iPad), it opens the value-based Source Explorer scene with a
    /// `SourceExplorerRequest` carrying the note + display fields (#317 — self-describing, so a
    /// restored window rebuilds correctly); otherwise the in-place sheet.
    /// Opens this document's word cloud — a Stage Manager window when multi-window is available,
    /// else an in-place sheet. Mirrors `openCrossReferenceGraph`, `openSourceExplorer`,
    /// `openSemanticMap` and `openRelatedDocuments`; the word cloud was the one rail tool that did
    /// not, and #752/M-31 is the bug that cost (see `openRailTool`).
    private func openWordCloud() {
        let scope = WordCloudScope.document(volumeId: entry.volumeId, documentId: entry.documentId)
        if opensAuxWindows {
            appState.openAuxWindow(scope, from: sceneID, using: openWindow)
        } else {
            activeSheet = .wordCloud(scope)
        }
    }

    private func openSourceExplorer(vm: DocumentViewModel) {
        if opensAuxWindows {
            appState.openAuxWindow(SourceExplorerRequest(
                rawSourceNote: vm.sourceNote ?? "",
                documentYear: vm.sourceExplorerYear ?? Self.extractYear(from: entry.dateline),
                documentHeader: entry.header,
                documentDateline: entry.dateline,
                documentVolumeId: entry.volumeId,
                documentId: entry.documentId
            ), from: sceneID, using: openWindow)
        } else {
            activeSheet = .sourceExplorer(vm.sourceNote ?? "")
        }
    }

    /// Opens Series Maps on one of its maps, with this document revealed on the map and held on the
    /// other two (row L147, #2272, the owner's answer 674: the rail's *On the Map* menu).
    ///
    /// Multi-window where there is one (Stage Manager on iPad), the in-place sheet otherwise —
    /// the same split `openRelatedDocuments` makes, and for the same reason.
    ///
    /// The map rides beside the request (`AppState.seriesMapChoice`), so the document has one window on an iPad, which
    /// the choice turns whether it opens the window or raises it.
    ///
    /// - Parameter map: The map the window turns to.
    private func openSemanticMap(_ map: SeriesViewsModel.Kind) {
        let request = SemanticMapRequest(
            volumeIDs: nil, scopeLabel: nil, lensRawValue: SemanticMapLens.cluster.rawValue,
            focusDocumentKey: "\(entry.volumeId)/\(entry.documentId)")
        appState.seriesMapChoice = SeriesMapChoice(request: request, map: map)
        if opensAuxWindows {
            appState.openAuxWindow(request, from: sceneID, using: openWindow)
        } else {
            activeSheet = .semanticMap(request)
        }
    }

    /// Opens Chronology on the days around this document (row L147, #2276): in a window where there is
    /// one, as Browse's Analysis Tools opens it (`BrowserView.presentChronology`), and in the in-place
    /// sheet otherwise, the split ``openSemanticMap(_:)`` makes.
    ///
    /// - Parameter parameters: The document's days and a week either side (`ChronologyAroundDocument`).
    private func openChronology(_ parameters: ChronologyParameters) {
        if opensAuxWindows {
            appState.openAuxWindow(parameters, from: sceneID, using: openWindow)
        } else {
            activeSheet = .chronology(parameters)
        }
    }

    /// Opens this document's #308 find-related list. When multi-window is available (Stage Manager on
    /// iPad), it opens the value-based `RelatedDocumentsRequest` window (self-describing, so a restored
    /// window rebuilds correctly with its tuning); otherwise the in-place sheet. The request captures
    /// the user's persisted weight tuning and the document's coverage year.
    private func openRelatedDocuments() {
        let request = RelatedDocumentsRequest(
            anchor: DocumentKey(volumeId: entry.volumeId, documentId: entry.documentId),
            anchorYear: vm?.sourceExplorerYear ?? Self.extractYear(from: entry.dateline),
            weights: relatedWeights,
            scope: .allIndexed)
        if opensAuxWindows {
            appState.openAuxWindow(request, from: sceneID, using: openWindow)
        } else {
            activeSheet = .relatedDocuments(request)
        }
    }

    // MARK: - Tag Helpers


    private func removeUserTag(_ tag: UserTag) {
        let vId = entry.volumeId
        let dId = entry.documentId
        // Capture remaining IDs before deleting so the FTS5 string is correct.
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

    // MARK: - Document Year Extraction

    /// The year a dateline gives ("Washington, January 15, 1946" → 1946), or `nil` when it gives none:
    /// `CentralFilesClassifier.documentYear(fromDateline:)`, the one rule Source Explorer and Related
    /// Documents read a document's year by (#1975). It kept a copy of its own, as did
    /// `MacDocumentView.extractYear(from:)` and the Research rail, until the rule moved there.
    ///
    /// The routes read it only until the document is parsed: from then on they read the model's
    /// `sourceExplorerYear`, which is the Office of the Historian's year where the dateline misprints
    /// its own (#2071), as Source Explorer's hydration and its export read it.
    static func extractYear(from dateline: String?) -> Int? {
        CentralFilesClassifier.documentYear(fromDateline: dateline)
    }

    // MARK: - Cross-Reference Navigation

    /// Resolves a cross-reference `<ref>` tap to document navigation.
    ///
    /// Extracts the document ID from `target` (strips a leading `#` or takes the
    /// fragment after `#`). Determines the target volume from `targetVolumeId` if
    /// provided, otherwise falls back to the current document's volume.
    ///
    /// A footnote in this document is revealed in place, and a target in a volume that is not
    /// downloaded offers the download. Otherwise the jump goes to `onNavigateToDocument` as a
    /// `.push`, so the reader stays in the tab or sheet that hosts this view — every iOS reader host
    /// passes one. Without a router it falls back to the scene-addressed Browse hand-off
    /// (`openTab(.browse)` + `openBrowseDocument`), whose consumer appends to Browse's stack.
    ///
    /// The `DocumentBrowserEntry` is constructed with an empty `header` because the
    /// document title is not known until the XML is parsed. `DocumentView` repopulates
    /// the navigation title from the AST on load — the placeholder is visible only
    /// during the push animation.
    ///
    /// Version history:
    ///   1.0 — Session 44: initial implementation
    /// Routes a tapped in-document cross-reference through
    /// `FRUSURLSchemeHandler.resolveCrossRefTarget` (Session 162): documents
    /// navigate (footnote-suffixed ids resolve to their base document), printed
    /// pages resolve via `PageRangeStore`, and absolute URLs open externally. `citing` is what a page
    /// link's footnote names (#1509), which decides among several documents the page names. It has
    /// no default, so a caller says what it carries (#1509 review round 1): only the web view's page
    /// links come from a footnote; `readerViewsPassTheHintThrough` pins the chain to the store.
    private func handleCrossRefTap(target: String, targetVolumeId: String?,
                                   citing: PageCitationHint?) {
        switch FRUSURLSchemeHandler.resolveCrossRefTarget(target, volumeId: targetVolumeId) {
        case .document(let volumeId, let documentId):
            navigateToCrossRef(documentId: documentId, volumeId: volumeId ?? entry.volumeId)

        case .footnote(let volumeId, let documentId, let anchor):
            navigateToCrossRef(documentId: documentId, volumeId: volumeId ?? entry.volumeId,
                               footnoteAnchor: anchor)

        case .page(let volumeId, let page):
            resolvePageReference(page: page, volumeId: volumeId ?? entry.volumeId, citing: citing)

        case .romanPage(let volumeId, let page):
            resolveRomanPageReference(page: page, volumeId: volumeId ?? entry.volumeId)

        case .pageAnchor(let volumeId, let anchor):
            resolvePageAnchorReference(anchor: anchor, volumeId: volumeId ?? entry.volumeId)

        case .volume(let volumeId):
            openCrossRefVolume(volumeId)

        case .indexEntry(let volumeId, let anchor):
            revealIndexEntry(anchor, volumeId: volumeId ?? entry.volumeId)

        case .external(let url):
            // NOT `openURL(url)`. That was `@Environment(\.openURL)` — the very value this view
            // REPLACES a few lines below, in `documentContent`'s
            // `.environment(\.openURL, OpenURLAction { … })`. Reading it made DocumentView depend
            // on an environment key it also writes, and because `OpenURLAction` wraps a closure it
            // is never equal to the previous one: every body evaluation installed a "new" value,
            // which invalidated the view that read it, which rebuilt the action. Measured on an
            // iPad with the body counter armed: 750+ evaluations of `DocumentView.body` for ONE
            // document open, accelerating 3/s → 31/s, `_printChanges` naming `_openURL` every
            // time — enough main-thread work to trip the 10s scene-update watchdog.
            //
            // Going straight to the system opener also expresses the intent better: this case is
            // an ordinary http(s) link, and routing it through the app's own frusexplorer://
            // interceptor only to have it fall through to `.systemAction` was a detour.
            UIApplication.shared.open(url)

        case .unresolved:
            #if DEBUG
            print("[DocumentView] Cross-ref skipped (unresolvable target): \(target)")
            #endif
        }
    }

    /// Follows a reference to a whole volume (#1603), as `WholeVolumeLink` decides: the volume's
    /// page in this window's Browse tab, or history.state.gov's page for a volume outside the
    /// catalogue. Browse's page offers the download when the volume is not on the device.
    ///
    /// The Browse hand-off is the one `navigateToCrossRef` falls back to for a document, so it has
    /// that fallback's limit: from a reader inside a sheet, or in a window of its own on iPad, the
    /// volume opens in the main window's Browse tab, beneath the sheet or beside that window.
    ///
    /// `followed` is why a page link falls back to its volume: the volume is not on the device
    /// (#1766, `PageLink.volume`), or nothing in it opens the page (#2075, `PageLink.unopenedPage`).
    /// The volume's page in Browse says which and names the page; a link to the whole volume passes
    /// none, and clears any a page link left. `printedPage` is the page on history.state.gov that the
    /// volume's page offers then (#2107, L113; `PageLink.printedPage(inCatalogue:volumeFile:)`).
    private func openCrossRefVolume(_ volumeId: String, followed: FollowedPageLink.Reason? = nil,
                                    printedPage: URL? = nil) {
        let inCatalogue = appState.manifestStore.entry(forVolumeId: volumeId) != nil
        switch WholeVolumeLink.destination(for: volumeId, inCatalogue: inCatalogue) {
        case .browse(let volumeId):
            #if os(iOS)
            appState.openTab(.browse, from: sceneID)
            #endif
            appState.openBrowseVolume(volumeId, from: sceneID)
            // After the hand-off, which clears it.
            if let followed {
                appState.followedPageLink = FollowedPageLink(volumeId: volumeId, reason: followed,
                                                             printedPage: printedPage)
            }
        case .web(let url):
            // The system opener, for the reason `.external` gives above.
            UIApplication.shared.open(url)
        case nil:
            #if DEBUG
            print("[DocumentView] Cross-ref skipped (unusable volume id): \(volumeId)")
            #endif
        }
    }

    /// Scrolls to the entry an index's "See" reference names (Lane 2 of
    /// `Planning/Editors-Annotations-Followups-2026-11-08.md`). Every such reference in the 553
    /// catalogue volumes sits in the index that holds its entry, so the entry is on the page on
    /// screen and nothing is pushed: a push would stack a second copy of the index, as a reference
    /// to a note of the document on screen would have (#988), and until this the reader opened a
    /// document named `in2`, which no volume has, and said so. A reference into another volume's
    /// index, which the corpus does not have, is left alone and logged. The Mac twin makes the same
    /// call.
    private func revealIndexEntry(_ anchor: String, volumeId: String) {
        guard volumeId == entry.volumeId else {
            #if DEBUG
            print("[DocumentView] Index reference into another volume skipped: \(volumeId)#\(anchor)")
            #endif
            return
        }
        revealedIndexEntry = IndexEntryReveal(anchor: anchor)
    }

    /// Opens `documentId` in `volumeId`, or the cross-reference graph when the
    /// volume isn't downloaded.
    private func navigateToCrossRef(documentId: String, volumeId: String,
                                    footnoteAnchor: String? = nil) {
        guard !documentId.isEmpty else { return }
        // #988: a reference to a footnote in the document already on screen — 8.5% of the 16,921
        // footnote references — must NOT push. Pushing would stack a second copy of the document
        // the reader is looking at (a pre-existing defect for same-document refs generally), and on
        // the iPad two-pane layout it would not even reload: `detailPane` renders
        // `navigationPath.last`, so an identical entry leaves this view's `entry` prop unchanged,
        // `.task(id:)` does not re-fire and `WebViewSignature` does not change. Revealing the note
        // in place is both the correct behaviour and the only one that works there.
        if let footnoteAnchor, documentId == entry.documentId, volumeId == entry.volumeId {
            revealedFootnote = FootnoteReveal(followedTo: footnoteAnchor)
            return
        }
        guard let dm = appState.downloadManager, dm.isVolumeDownloaded(volumeId) else {
            crossRefDownloadVolumeId = volumeId
            #if DEBUG
            print("[DocumentView] Cross-ref: \(volumeId) not downloaded, offering download")
            #endif
            return
        }

        let crossEntry = DocumentBrowserEntry(
            documentId: documentId,
            volumeId: volumeId,
            documentNumber: nil,
            // Use documentId as a non-empty placeholder so the breadcrumb label is
            // visible while the document loads. DocumentView replaces the navigation
            // title with vm.documentTitle once the XML has been parsed.
            header: documentId,
            dateline: nil,
            sourceNote: nil,
            footnoteAnchor: footnoteAnchor
        )
        // A sheet-hosted reader follows the reference inside its own stack (#750).
        if let onNavigateToDocument {
            onNavigateToDocument(crossEntry, .push)
            #if DEBUG
            print("[DocumentView] Cross-ref tap → host stack: \(volumeId)/\(documentId)")
            #endif
            return
        }
        #if os(iOS)
        appState.openTab(.browse, from: sceneID)
        #endif
        appState.openBrowseDocument(crossEntry, from: sceneID)

        #if DEBUG
        print("[DocumentView] Cross-ref tap → \(volumeId)/\(documentId)")
        #endif
    }

    /// Opens the document a page reference names (#1503): of several the page names, the one its
    /// footnote names by number or day, else the first (#1509) — the document the index stored the
    /// reference's edge against. Where it goes is `PageLink`'s (#1766), which the Mac's reader asks
    /// too: a volume on the device answers from its page index, as before, then, where that names no
    /// document, from the division that begins on the page (F7, L39: the Index a Contents line links
    /// to, opened by its id as Browse opens it), and from the bundled page map where neither names
    /// anything; a volume that is not answers from the map, and the document opens as a link to it
    /// does, offering the download; a page of it the map does not list opens the volume's page in
    /// Browse, which names it. Since #2075 a page no division begins on opens the division it is
    /// printed in, and a page of a volume on the device that nothing opens, the volume's page in
    /// Browse, which says so, where it opened nothing.
    private func resolvePageReference(page: Int, volumeId: String, citing: PageCitationHint?) {
        // When the app cannot yet tell what is on the device, the page index answers, as before #1766.
        let onDevice = appState.downloadManager?.isVolumeDownloaded(volumeId) ?? true
        let store = appState.pageRangeStore
        let source = FollowedPageLink.printedPageSource(volumeId: volumeId, appState: appState)
        let pipeline = appState.indexingPipeline
        let shown = (volumeId: entry.volumeId, sectionId: entry.documentId)
        Task {
            // A line of the volume's own Contents opens what begins on its page (#2074).
            let structure = volumeId == shown.volumeId
                ? ((try? await pipeline?.cachedVolumeStructure(forVolumeId: volumeId)) ?? nil) : nil
            let destination = await PageLink.destination(page: page, volumeId: volumeId, citing: citing,
                                                         onDevice: onDevice, store: store,
                                                         map: { CitedPageMapStore.shared },
                                                         fromContents: structure?.isContents(sectionId: shown.sectionId) ?? false)
            // #2107: the printed page the volume's page offers, read off the main actor, since it may read the volume's file.
            let printed = await destination.printedPage(inCatalogue: source.inCatalogue, volumeFile: source.volumeFile)
            await MainActor.run { follow(destination, printedPage: printed) }
        }
    }

    /// Opens what a page of a volume's front matter, numbered in Roman numerals, holds (F7, L39): a
    /// volume's Contents links its Preface, its Sources and its lists of abbreviations and persons that
    /// way (`#pg_III`), which the grammar read as nothing until L39. Where it goes is `PageLink`'s,
    /// which the Mac's reader asks too: a document that begins on the page, else the section that
    /// begins on it, opened by its id as Browse opens the Preface, else the section the page is printed
    /// in, else the division that prints it (#2075); a volume not on the device opens its page in
    /// Browse, which names no page for it, and one on the device whose page nothing opens, its page
    /// in Browse, which names the page in Roman numerals.
    private func resolveRomanPageReference(page: Int, volumeId: String) {
        let onDevice = appState.downloadManager?.isVolumeDownloaded(volumeId) ?? true
        let store = appState.pageRangeStore
        let source = FollowedPageLink.printedPageSource(volumeId: volumeId, appState: appState)
        Task {
            let destination = await PageLink.destination(romanPage: page, volumeId: volumeId,
                                                         onDevice: onDevice, store: store)
            // #2107: the printed page the volume's page offers, read off the main actor, since it may read the volume's file.
            let printed = await destination.printedPage(inCatalogue: source.inCatalogue, volumeFile: source.volumeFile)
            await MainActor.run { follow(destination, printedPage: printed) }
        }
    }

    /// Opens what holds a page break a link names by its id (#2075, L72): `frus1943CairoTehran`'s
    /// charts (`#pg-seq-299-chart-1`), printed in d225 with no page number. Where it goes is
    /// `PageLink`'s, which the Mac's reader asks too: the document or division that holds the break,
    /// else the volume's page in Browse.
    private func resolvePageAnchorReference(anchor: String, volumeId: String) {
        let onDevice = appState.downloadManager?.isVolumeDownloaded(volumeId) ?? true
        let store = appState.pageRangeStore
        let source = FollowedPageLink.printedPageSource(volumeId: volumeId, appState: appState)
        Task {
            let destination = await PageLink.destination(pageAnchor: anchor, volumeId: volumeId,
                                                         onDevice: onDevice, store: store)
            // #2107: the printed page the volume's page offers, read off the main actor, since it may read the volume's file.
            let printed = await destination.printedPage(inCatalogue: source.inCatalogue, volumeFile: source.volumeFile)
            await MainActor.run { follow(destination, printedPage: printed) }
        }
    }

    /// Goes where a page link's `PageLink` says: a document or division, or the volume's page in
    /// Browse, which says why the link brought the reader there.
    private func follow(_ destination: PageLink, printedPage: URL? = nil) {
        switch destination {
        case .document(let volumeId, let documentId):
            navigateToCrossRef(documentId: documentId, volumeId: volumeId)
        case .volume(let volumeId, let page):
            openCrossRefVolume(volumeId, followed: page.map { FollowedPageLink.Reason.notDownloaded(page: $0) },
                               printedPage: printedPage)
        case .unopenedPage(let volumeId, let page):
            #if DEBUG
            print("[DocumentView] Page ref: \(page ?? "a break") of \(volumeId) names nothing on the device")
            #endif
            openCrossRefVolume(volumeId, followed: .unopened(page: page), printedPage: printedPage)
        case .unreadPage(let volumeId, let page):
            openCrossRefVolume(volumeId, followed: .unread(page: page), printedPage: printedPage)
        }
    }

    // MARK: - Toolbar

    /// Document toolbar — collapsed to a single **Research rail toggle** (Phase D).
    ///
    /// The redesign moved every former toolbar action onto the rail (its tiles + the
    /// Summary/Notes/Tags/Collections accordions) or the selection's verbs (the edit menu since
    /// #1540), so the navigation bar carries just this one control. Back is free (the enclosing
    /// `NavigationStack`). The toggle shows/hides the rail: on iPad the trailing column, on
    /// iPhone the `.researchRail` bottom sheet. "Open in New Window" lives in the rail header on iPad
    /// (D8); the summarize-failure alert and the retired color picker's replacement (the edit menu's
    /// colours) live outside the toolbar, so nothing is stranded by the collapse.
    @ToolbarContentBuilder
    private func documentToolbar(vm: DocumentViewModel) -> some ToolbarContent {
        // Find in Document (UI review F-7). The web view has carried
        // `isFindInteractionEnabled` since #363 #5, so a hardware ⌘F and the selection edit
        // menu already raise the system find bar — but a reader with no keyboard and no
        // selection had no way in. This is the door, and it is the ONLY new toolbar item:
        // Phase D moved every former action onto the rail, and find is not a former action
        // but a reading verb with no other home. The R-8 note below is what makes a second
        // item safe (both carry a named `Label`, so neither is renamed on overflow).
        ToolbarItem(placement: .primaryAction) {
            Button {
                findPresenter.present()
            } label: {
                Label(Self.findInDocumentName, systemImage: "magnifyingglass")
            }
            .controlHelp(
                Self.findInDocumentName,
                detail: String(localized: "document.toolbar.find.hint",
                               defaultValue: "Searches the text of this document only"),
                systemImage: "magnifyingglass"
            )
            .accessibilityIdentifier("documentFindButton")
            .disabled(!findPresenter.canFind)
        }
        ToolbarItem(placement: .primaryAction) {
            Button {
                toggleRail()
            } label: {
                // R-8: named `Label`, not a bare `Image`. This toolbar holds one item and
                // so cannot overflow today; the shape is normalised so that adding a
                // second item can never silently rename this one to its SF Symbol.
                Label(Self.researchRailName, systemImage: "doc.text.magnifyingglass")
            }
            // The tint is the button's, not the label's (#1761). A toolbar draws its items' glyphs itself, and a
            // foreground style set inside the label does not reach that drawing: asked for with `.foregroundStyle` on
            // the `Label`, the glyph was drawn black with the rail open (S1's `research-rail`, iOS 27.0, and the
            // build-47 device frame). With `.tint` here, an iPad Pro 13-inch (M5) simulator under iOS 27.0 drew it
            // in the accent blue with the rail open and black with it closed, measured by pixel.
            .tint(railToggleActive ? Color.accentColor : Color.primary)
            .controlHelp(
                Self.researchRailName,
                detail: String(localized: "document.toolbar.panelMode.hint",
                               defaultValue: "Read mode also enables edge-tap navigation to the previous and next document in this volume"),
                systemImage: "doc.text.magnifyingglass"
            )
            .accessibilityAddTraits(railToggleActive ? [.isSelected] : [])
            .accessibilityIdentifier("researchRailToggle")
            // #597 Phase 1. On iPhone the rail is forced closed on every open (#404), so this one
            // unlabelled glyph is the only door to every document-scoped tool.
            //
            // iPHONE ONLY, and the gate is load-bearing. `DocumentView` is also the iPad reader,
            // where `panelVisible = !isPhone` means the rail is already open — the tip would point
            // at tools the user can see. Worse, it presented a UIPopover in the SAME main-thread
            // pass that reflows the split view for the `.inspector` and inserts the WKWebView,
            // which drove a view-graph update loop: 90s of CPU in 101s (89%), the main thread never
            // returning to the run loop, the spinner still animating off the render server, no
            // touch ever handled, and a `scene-update` watchdog kill at 10s. The doc comment above
            // and #634's PR body both asserted this was already iPhone-only. It never was — there
            // was no gate. `popoverTip` takes an optional, so `nil` is the entire fix.
            .popoverTip(isPhone ? ResearchRailTip() : nil)
        }
    }

    /// The rail toggle's name, read from its `Label` (what an overflowed toolbar row would
    /// announce) as well as from `.controlHelp`. One definition, so the two cannot drift.
    static var researchRailName: String {
        String(localized: "document.toolbar.researchRail.a11y", defaultValue: "Research rail")
    }

    /// The find button's name, shared by its `Label`, its `.controlHelp` and the Find menu's
    /// item, so the toolbar and the menu bar cannot drift apart.
    static var findInDocumentName: String {
        String(localized: "document.toolbar.find", defaultValue: "Find in Document")
    }

    /// Whether the rail is currently visible — accent-tints the toggle. A regular-width iPad reads
    /// `panelVisible` (which shows the column); an iPhone, and an iPad at compact width (L19,
    /// IPA-6), read whether the `.researchRail` sheet is up.
    private var railToggleActive: Bool {
        railIsSheet ? (activeSheet?.id == "researchRail") : panelVisible
    }

    /// Shows/hides the rail from the toolbar toggle. iPad drives the column via `panelVisible`;
    /// iPhone presents/dismisses the `.researchRail` sheet — dismissing writes `panelVisible = false`
    /// (via the `activeSheet` onChange) so Research mode and the edge-tap gate stay coherent (D2).
    private func toggleRail() {
        // The user found the door — retire the tip that pointed at it.
        ResearchRailTip().invalidate(reason: .actionPerformed)
        if railIsSheet {
            if activeSheet?.id == "researchRail" {
                activeSheet = nil
            } else {
                // An iPhone's `panelVisible` shadows the sheet (D2); a compact iPad's sheet leaves the
                // stored setting to the column (L19, IPA-6).
                if isPhone { panelVisible = true }
                activeSheet = .researchRail
            }
        } else {
            withAnimation(.easeInOut(duration: 0.2)) { panelVisible.toggle() }
        }
    }

    /// Opens the rail's sheet at the document's summary, unfolded, which the summary's one line over the page is for at the
    /// text sizes for accessibility (L201; the owner's answer 1093).
    private func openSummaryInRail() {
        ResearchRailTip().invalidate(reason: .actionPerformed)
        summarySectionIsOpen = true
        railOpensAtSummary = true
        if isPhone { panelVisible = true }
        activeSheet = .researchRail
    }

    /// Builds the shared Research rail for this document, wiring the iOS-specific note-composer and
    /// tool presentations. Note editing presents `DocumentView`'s sheets; the tiles route through
    /// ``openRailTool(_:)``. Mounted twice — the iPad's column and the iPhone's `.researchRail`
    /// sheet — so the closures are captured here once.
    private func researchRail(vm: DocumentViewModel) -> some View {
        ResearchRailView(
            entry: entry,
            vm: vm,
            pendingHighlightLink: pendingHighlightLink,
            onAddNote: { activeSheet = .noteEditor },
            onEditNote: { note in activeSheet = .editNote(note) },
            onAddNoteToHighlight: { highlightId in
                if pendingHighlightLink == highlightId { pendingHighlightLink = nil }
                activeSheet = .noteEditorForHighlight(highlightId)
            },
            onGoToHighlight: { goToHighlight($0, vm: vm) },
            onReviewChanges: { activeSheet = .reviewChanges },
            onOpenTool: { tool in openRailTool(tool, vm: vm) },
            opensAtSummary: railOpensAtSummary,
            onClassificationChanged: {
                // #279 / W-4: the body's shape, the badge and the title follow the document's type, never one of them
                // alone. L173: drawn again where it is, since `load` does nothing for a document already on screen.
                Task { await vm.redrawAsClassified() }
            })
        // #338 step 2: the rail was presented via `.inspector` (iPad) / `.researchRail` sheet
        // (iPhone) — neither reliably inherited `\.sceneID` (review Finding 1), so publish it
        // explicitly here so the rail's Word Cloud tile addresses its hand-off to THIS window.
        .environment(\.sceneID, sceneID)
        // R6a (F8): the app's state and the store too, for the `.researchRail` sheet, which need not
        // carry this window's environment (the tab shell hands every sheet it presents `AppState` for
        // that reason). `ResearchRailView` declares `@Environment(AppState.self)`, which traps where
        // none was given: 1.0 (1823) crashed so, now and then, in the sheet SwiftUI made of the old
        // `.inspector` as the owner narrowed an iPad Pro 12.9-inch's window under iPadOS 27.2.1 (R6,
        // PD21). The column, drawn by this view, inherits both.
        .environment(appState)
        .modelContext(modelContext)
    }

    /// Goes to a highlight's passage, once its row in the rail is chosen (L216; the owner's answer 1108). Where the rail is a
    /// sheet it covers the page, and closes. Where the page has no such passage, since an update made the document shorter, the
    /// review opens, which can find the passage's words elsewhere or take the highlight off.
    ///
    /// The rail opens before the document has loaded, and where its volume isn't on the device. The page goes to the passage
    /// then once it's here.
    private func goToHighlight(_ highlight: DocumentHighlight, vm: DocumentViewModel) {
        if let model = vm.renderModel, !HighlightReview.isOnThePage(highlight, of: model) {
            activeSheet = .reviewChanges
            return
        }
        revealedHighlight = HighlightReveal(id: highlight.id)
        if railIsSheet { activeSheet = nil }
    }

    /// Fulfils a rail tile/summary tap with `DocumentView`'s existing iOS presentation. Cite and
    /// Summarize present consolidated sheets; Sources/Graph/Related/Semantic Map/Word Cloud/Chronology open a
    /// Stage-Manager window when available, else an in-place sheet; a topic chip leaves for the
    /// Browse tab's Topic index.
    private func openRailTool(_ tool: ResearchRailTool, vm: DocumentViewModel) {
        switch tool {
        case .cite:
            activeSheet = .citation
        case .wordCloud:
            // #752/M-31: resolved HERE, like the four sibling tools, rather than through the
            // app-level `pendingWordCloud` hand-off. That hand-off is presented by `MainTabView`,
            // an ancestor of this view in the tab hierarchy but NOT of a standalone document
            // window — so from such a window the cloud presented in the LAUNCHING window, which
            // iPadOS does not raise. #769 fixed only M-31's other half, a launcher that had since
            // closed. Every other producer still routes through `openWordCloud`, where the
            // launching window is the right destination.
            //
            // Assigning `activeSheet` also replaces the rail sheet on iPhone in one step, which is
            // what the old set-then-dismiss dance was working around: SwiftUI will not present an
            // ancestor's sheet over a descendant's, so the tap used to be a no-op that then
            // ghost-presented when the rail was dismissed.
            openWordCloud()
        case .sources:
            openSourceExplorer(vm: vm)
        case .graph:
            openCrossReferenceGraph()
        case .related:
            openRelatedDocuments()
        case .semanticMap(let map):
            openSemanticMap(map)
        case .chronology(let parameters):
            openChronology(parameters)
        case .summarize:
            activeSheet = .summarizePromptPicker
        case .topic(let request):
            // The index is a Browse-tab level whose hand-off REPLACES Browse's path, and this document
            // may be read in any tab — Research, Collections, Settings, Search. Handed off alone, the
            // tap changed nothing the reader could see. So this is the "Find all mentions" shape:
            // close the sheet (on iPhone the rail IS `activeSheet`; on iPad it is the column and
            // this is a no-op), hand off, then bring Browse forward. A reader who came from another
            // tab finds this document still on that tab's stack.
            activeSheet = nil
            appState.openSubjectExplorer(request, from: sceneID)
            appState.openTab(.browse, from: sceneID)
        }
    }

    // MARK: - Person / Gloss Not Found Sheets

    /// Shown when a persName link is tapped but the person data isn't in the index.
    /// This happens when a volume hasn't been indexed yet, or when the index was built
    /// before the Session 130 parser fix that correctly reads `xml:id` from persons lists.
    /// The sheet provides actionable guidance (re-index the volume) rather than silently
    /// doing nothing.
    private var personNotFoundSheet: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(systemName: "person.crop.circle.badge.questionmark")
                    .font(.system(size: FRUSTheme.cappedGlyphSize(notFoundGlyphSize, base: 44)))
                    .foregroundStyle(.secondary)
                Text(String(localized: "personNotFound.title",
                            defaultValue: "Person Information Unavailable"))
                    .font(.headline)
                Text(String(localized: "personNotFound.detail.v2",
                            defaultValue: "This volume was indexed before the app recorded details about people. To add them, re-index the volume in Settings → Volumes & Storage."))
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            .padding()
            .navigationTitle(String(localized: "personNotFound.navTitle",
                                    defaultValue: "Person"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "personNotFound.dismiss",
                                  defaultValue: "Done")) {
                        activeSheet = nil
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }

    /// Shown when a gloss link is tapped but the term data isn't in the index.
    private var glossNotFoundSheet: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(systemName: "text.book.closed")
                    .font(.system(size: FRUSTheme.cappedGlyphSize(notFoundGlyphSize, base: 44)))
                    .foregroundStyle(.secondary)
                Text(String(localized: "glossNotFound.title",
                            defaultValue: "Term Definition Unavailable"))
                    .font(.headline)
                Text(String(localized: "glossNotFound.detail.v2",
                            defaultValue: "This volume was indexed before the app recorded definitions. To add them, re-index the volume in Settings → Volumes & Storage."))
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            .padding()
            .navigationTitle(String(localized: "glossNotFound.navTitle",
                                    defaultValue: "Term"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "glossNotFound.dismiss",
                                  defaultValue: "Done")) {
                        activeSheet = nil
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }

    // MARK: - WebKit document content (Session 142+)

    /// Document view for the WebKit rendering path (`FeatureFlags.useWebKitRenderer == true`).
    ///
    /// `WKWebView` handles all scrolling and footnote display (HTML Popover API).
    /// Header items (summary strip, editorial badge, highlights banner) are pinned
    /// above the web view. `DocumentTagSection` and volume navigation are omitted
    /// from this path until Session 147 finalises the WebKit migration.
    @ViewBuilder
    private func webKitDocumentContent(
        vm: DocumentViewModel,
        model: FRUSDocumentRenderModel
    ) -> some View {
        @Bindable var vm = vm
        VStack(spacing: 0) {
            // Non-scrollable header.
            //
            // **The strip yields to the rail when both would show the same summary** (UI review
            // F-15): on iPad with the rail open — the default — the identical text rendered here AND
            // in the rail's Summary accordion filled the first screenful twice and pushed the
            // document below the fold. One surface owns the summary at a time: the rail while it is
            // open, this strip on iPhone (where the rail is a transient sheet) and in Read mode.
            if let summary = vm.activeSummary, railIsSheet || !panelVisible {
                SummaryStripView(vm: vm, summary: summary, totalCount: vm.summaries.count, isOverThePage: true,
                                 onOpenInRail: railIsSheet ? { openSummaryInRail() } : nil)
                    .padding(.horizontal, FRUSTheme.documentHorizontalPadding)
                    .padding(.top, 12)
                Divider()
            } else if let run = vm.summaryRun, railIsSheet || !panelVisible {
                // L197 (#2422): a first summary is said here too, where it will stand. On an iPhone the rail's sheet
                // closes as the prompt is chosen, and until then nothing on the screen said that one was being made.
                SummaryRunRow(run: run)
                    .padding(.horizontal, FRUSTheme.documentHorizontalPadding)
                    .padding(.vertical, 10)
                Divider()
            }
            if vm.effectiveIsEditorialNote ?? entry.isEditorialNote {
                EditorialNoteBadge()
                    .padding(.horizontal, FRUSTheme.documentHorizontalPadding)
                    .padding(.top, 8)
                    .padding(.bottom, 4)
            }
            // Change banner (R-5 P2): a recorded update to this document and/or stored highlights
            // whose renderingVersion doesn't match the current one. One shared view for both twins.
            let renderingVersion = ASTToRenderNodeConverter.renderingVersion(for: model)
            DocumentChangeBanner(revision: revision,
                                 highlightsStale: highlights.contains { $0.renderingVersion != renderingVersion },
                                 onReview: { activeSheet = .reviewChanges },
                                 isShortAtLargeText: railIsSheet)

            // Document body — WKWebView handles scrolling, footnotes, and highlights.
            // The edge-tap navigation overlay is layered on top via ZStack rather than
            // composed as a sibling, so it can float over the web view without
            // participating in its layout or scrolling.
            ZStack {
            FRUSDocumentWebView(
                model: model,
                footnote: revealedFootnote,
                indexEntry: revealedIndexEntry,
                highlightReveal: revealedHighlight,
                onPersonTap: { person in
                    vm.selectedPerson = person
                    if let person {
                        activeSheet = .personDetail(person)
                    } else {
                        // Lookup failed — persons not yet indexed for this volume,
                        // or the person ref doesn't match any entry in the index.
                        activeSheet = .personNotFound
                    }
                },
                onGlossTap: { entry in
                    if let entry {
                        activeSheet = .glossDetail(entry)
                    } else {
                        activeSheet = .glossNotFound
                    }
                },
                onCrossRefTap: { target, targetVolumeId, citing in
                    handleCrossRefTap(target: target, targetVolumeId: targetVolumeId, citing: citing)
                },
                onBrokenRefTap: { info in
                    if let info { activeSheet = .brokenRefExplanation(info) }
                }
            )
            .highlights(highlights)
            // UI review F-7: hand this document's web view to the find presenter, so the
            // toolbar's Find button and ⌘F reach the find bar the web view already carries.
            .findPresenter(findPresenter)
            .onSelectionChanged { selection in
                if selection.hasOffsets {
                    // In-document selection with valid offsets — enables highlights + lookup.
                    webKitSelectionRange = (selection.start, selection.end)
                    // Preserved past the overflow-menu blur for excerpt capture; must
                    // always describe the same selection as webKitSelectedText, so it
                    // is nil'd on the footnote branch below and for empty text.
                    lastValidSelectionRange = selection.text.isEmpty ? nil : (selection.start, selection.end)
                    webKitSelectedBlockText = nil
                } else {
                    // Footnote / out-of-document selection — text only, no valid offsets.
                    // Clear the range so highlight creation is not offered, but keep the
                    // text so NARA lookup remains available, plus the enclosing note body
                    // so the lookup can characterise the footnote's citations (#269).
                    webKitSelectionRange = nil
                    lastValidSelectionRange = nil
                    webKitSelectedBlockText = selection.blockText.isEmpty ? nil : selection.blockText
                }
                webKitSelectedText = selection.text.isEmpty ? nil : selection.text
            }
            .onSelectionCleared {
                // Only clear the offset range. webKitSelectedText is intentionally
                // preserved so the NARA lookup button stays available after the selection
                // is released (e.g. when the user opens the More menu on iOS, which causes
                // the WebView to blur and fire a false selectioncleared event).
                // webKitSelectedText is cleared when the NARA lookup button is tapped.
                // lastValidSelectionRange is likewise preserved so the overflow-menu
                // "Add Selection as Excerpt" action still captures the A9 anchors.
                webKitSelectionRange = nil
            }
            // #1540: the selection's verbs lead the system edit menu. The web view decides which
            // it offers (a footnote selection gets Look Up in NARA and Note) and clears the
            // selection after one is chosen; this performs it.
            .onSelectionVerb(colors: { .init(used: HighlightColorsUsed.lastTwo(in: modelContext), names: highlightNames) }) { verb in
                performSelectionVerb(verb, vm: vm)
            }
            .onHighlightTapped { tap in
                tappedHighlight = tap
                isShowingTappedHighlight = true
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay {
                HighlightCardAnchor(tap: tappedHighlight, isShown: $isShowingTappedHighlight, highlights: highlights,
                                    names: highlightNames)
            }

            documentEdgeNavigationOverlay(vm: vm)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { pageWidth = $0 }

            if turnsPagesByBar, vm.previousEntry != nil || vm.nextEntry != nil {
                VolumePageBar(previous: vm.previousEntry, shown: vm.entryAsRead, next: vm.nextEntry,
                              turn: navigateToAdjacentDocument)
            }
            // The inline Summary/Notes/Tags accordion is retired (Phase D) — the shared Research rail
            // (the iPad's column / the `.researchRail` sheet) is now the one research surface.
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }


    // MARK: - NARA look-up context (#235)

    /// The passage around the reader's selection, for the lookup sheet's citation detection.
    ///
    /// A footnote selection already carries its enclosing body (`webKitSelectedBlockText`, #269)
    /// and that is the better context — it is bounded by the footnote rather than by a character
    /// count. Everything else — the large majority, an ordinary selection in the document body —
    /// used to arrive with **no context at all**, so the lookup detected nothing and opened on a
    /// hardcoded keyword strategy. `frus-selection.js:99-100` even documents Swift as supplying
    /// this; it did not.
    ///
    /// Widened Swift-side rather than in JavaScript on purpose: the JS lives in two files pinned
    /// byte-identical by `FRUSOffsetEngineTests`, and `flatTextExcerpt` already does block-aware
    /// extraction with out-of-range clamping, which is exactly what a ± window needs.
    @MainActor
    private func lookupContext(vm: DocumentViewModel) -> String? {
        if let block = webKitSelectedBlockText,
           !block.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return block
        }
        guard let range = webKitSelectionRange ?? lastValidSelectionRange,
              let model = vm.renderModel else { return nil }
        return flatTextExcerpt(from: model,
                               start: max(0, range.0 - NARALookupAnalyzer.contextBefore),
                               end: range.1 + NARALookupAnalyzer.contextAfter)
    }

    // MARK: - Selection verbs (#1540)

    /// Performs one of the selection's verbs, chosen from the start of the system edit menu
    /// (`SelectionEditMenu`) — the iPhone and iPad home of what the retired floating selection bar
    /// offered, and what the Mac's bar still does. Every verb reads the blur-surviving
    /// `lastValidSelectionRange`/`webKitSelectedText`, as the bar's did. The range is dropped
    /// afterwards: the web view then clears the page's selection, and the iPad's Highlight Selection
    /// (⌘⇧H) must not stay enabled for the passage just handled.
    /// - Parameters:
    ///   - verb: The chosen verb. The menu offers a colour and Excerpt only for a selection in the
    ///     document body; a footnote selection gets Look Up in NARA and Note.
    ///   - vm: The document view model (the render model the excerpt and look-up read).
    @MainActor
    private func performSelectionVerb(_ verb: SelectionVerb, vm: DocumentViewModel) {
        switch verb {
        case .highlight(let color):
            createHighlight(color: color)
        case .excerpt:
            if let capture = selectionExcerptCapture(vm: vm) {
                activeSheet = .addSelectionAsExcerpt(capture)
            }
        case .lookUpInNARA:
            let text = webKitSelectedText ?? ""
            let blockContext = lookupContext(vm: vm)
            webKitSelectedText = nil
            webKitSelectedBlockText = nil
            activeSheet = .naraLookup(text: text, blockContext: blockContext)
        case .note:
            // Always a document note — NOT linked to `pendingHighlightLink`. A colour chosen from
            // the menu clears the selection, so Note can only ever be chosen on a *later, different*
            // selection; linking to the still-pending earlier highlight would silently misattribute
            // the note. The rail's "Add Note to Highlight" (shown right after highlighting) remains
            // the linked path.
            activeSheet = .noteEditor
        }
        // `onSelectionCleared` keeps `lastValidSelectionRange` through a blur's false clear; the clear
        // that follows a verb is real, so the range goes here, or ⌘⇧H would highlight it again.
        webKitSelectionRange = nil
        lastValidSelectionRange = nil
    }

    // MARK: - Edge-Tap Document Navigation (Read mode "page-turn")

    /// Invisible leading/trailing edge-tap zones that navigate to the previous/next
    /// document in the current volume — an ebook-reader-style "page-turn" gesture.
    ///
    /// Shown only when:
    ///  - **The user has not disabled it** (`edgeTapNavigationEnabled`,
    ///    `SettingsKeys.edgeTapNavigationEnabled`, default on). Some readers
    ///    trigger the zones accidentally; this is an escape hatch (Session 154).
    ///  - **Read mode is active** (`!panelVisible` — the "Read"/"Research" segmented
    ///    control in the toolbar; see `documentToolbar`), or the rail is a sheet, as it is
    ///    on an iPhone and on an iPad at compact width (``railIsSheet``, L19 IPA-6), where
    ///    no column takes the edge. Research mode hides the zones entirely so taps near
    ///    the edges while annotating, selecting text, or using the research panel are
    ///    never misread as page-turns; the bar under the text turns the page there
    ///    (``turnsPagesByBar``, L197).
    ///  - **The page's margins hold them**, as they don't on a narrow page at iOS's text sizes for
    ///    accessibility, where the bar turns the page too (``isNarrowAtLargeText``, L201).
    ///  - **An adjacent document exists** in that direction (`vm.previousEntry`/
    ///    `vm.nextEntry`, populated by `DocumentViewModel.loadAdjacentEntries`).
    ///    No zone is shown at the first/last document of a volume.
    ///
    /// Each zone is a narrow, fully transparent strip pinned to its edge —
    /// `FRUSTheme.documentEdgeTapZoneWidth` is chosen to sit mostly outside the
    /// reading column (which begins at `documentHorizontalPadding`), minimising
    /// overlap with inline `<persName>`/`<gloss>`/cross-reference links so WKWebView
    /// still receives taps on in-column content. A `Spacer` between the two zones
    /// guarantees the entire central reading area is never intercepted.
    ///
    /// Version history:
    ///   1.0 — Session 2026-06-07: initial implementation
    ///   1.1 — Session 154: gated on `edgeTapNavigationEnabled` preference
    ///   1.2 — Phase D: also suppressed while ANY DocumentView sheet is up (`activeSheet != nil`) —
    ///          on iPhone the rail sheet keeps `panelVisible` false, so without this term the zones
    ///          would stay live under person/citation/NARA/rail sheets and steal edge taps.
    ///   1.3 — L19 (#1919, IPA-6): shown on an iPad at compact width whatever the stored rail
    ///          setting, as on an iPhone, since the rail there is a sheet and not a column.
    @ViewBuilder
    private func documentEdgeNavigationOverlay(vm: DocumentViewModel) -> some View {
        if !turnsPagesByBar && edgeTapNavigationEnabled && activeSheet == nil {
            // #597 Phase 1: the tip needs no `Tip.Rule` — this `if` IS the rule. The overlay only
            // exists when the capability is live, so the anchor cannot appear while it is not.
            HStack(spacing: 0) {
                documentEdgeTapZone(
                    adjacentEntry: vm.previousEntry,
                    systemImage: "chevron.left",
                    label: String(localized: "document.nav.previous.a11y",
                                  defaultValue: "Previous document"),
                    hint: String(localized: "document.nav.previous.hint",
                                 defaultValue: "Opens the previous document in this volume"),
                    // Exactly one zone carries the tip: the leading one when it renders, else
                    // the trailing one. At a volume boundary the empty zone shows nothing, so
                    // the anchor follows whichever strip actually exists.
                    showsTip: vm.previousEntry != nil
                )
                Spacer(minLength: 0)
                documentEdgeTapZone(
                    adjacentEntry: vm.nextEntry,
                    systemImage: "chevron.right",
                    label: String(localized: "document.nav.next.a11y",
                                  defaultValue: "Next document"),
                    hint: String(localized: "document.nav.next.hint",
                                 defaultValue: "Opens the next document in this volume"),
                    showsTip: vm.previousEntry == nil
                )
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // Let the zones themselves opt into hit-testing; the HStack/Spacer must
            // not swallow taps meant for the web view's central reading column.
            .allowsHitTesting(true)
            // NO `.popoverTip` HERE. #597 Phase 1 anchored the tip on this HStack "so the popover
            // is centred over the reading area" — but `.popoverTip` presents with
            // `attachmentAnchor: .rect(.bounds)`, and these bounds ARE the reading area. While a
            // popover is up, `UIPopoverPresentationController` installs a full-window blocker with
            // `passthroughViews == nil`: a TAP dismisses it, a PAN is simply swallowed. So the
            // document would not scroll, and because scrolling never dismissed the tip it never
            // recorded an impression, so `MaxDisplayCount(3)` never counted down and the block was
            // permanent. The tip now hangs off one 56pt zone (below), which is what it points at.
        }
    }

    /// A single transparent edge-tap zone. Renders nothing (and accepts no taps)
    /// when `adjacentEntry` is `nil`, so volume boundaries show no dead tap area.
    @ViewBuilder
    private func documentEdgeTapZone(
        adjacentEntry: DocumentBrowserEntry?,
        systemImage: String,
        label: String,
        hint: String,
        showsTip: Bool = false
    ) -> some View {
        if let adjacentEntry {
            Color.clear
                .contentShape(Rectangle())
                .frame(width: FRUSTheme.documentEdgeTapZoneWidth)
                .onTapGesture {
                    // The gesture was found — retire the tip that revealed it.
                    EdgeTapNavigationTip().invalidate(reason: .actionPerformed)
                    navigateToAdjacentDocument(adjacentEntry)
                }
                // A 56pt anchor, not the whole reading area — see the note on the overlay above.
                // `popoverTip` takes an optional, so the non-tip zone passes `nil`.
                .popoverTip(showsTip ? EdgeTapNavigationTip() : nil)
                .accessibilityElement()
                .accessibilityLabel(label)
                .accessibilityHint(hint)
                .accessibilityAddTraits(.isButton)
                // UI review F-10: on iPad the zone shows its chevron. The gesture is an
                // iPhone-reader idiom — a thumb sweeping the edge of a held device — and it was
                // invisible on every platform, discoverable only through `EdgeTapNavigationTip`.
                //
                // **The review's premise that "macOS has chevrons" is only half true**, which is
                // why this does not copy them: `MacDocumentView.edgeNavChevron` renders at
                // `.opacity(0)` until the pointer enters, so a Mac user who is not currently
                // pointing at that edge sees nothing either. A touch iPad never hovers, so an
                // opacity-0 chevron there IS the finding rather than a fix for it. This one rests
                // visible but quiet, and the pointer still brightens it for a trackpad user.
                //
                // iPhone keeps the invisible zone: the tip teaches it, the screen is narrow enough
                // that a resting chevron sits close to the text, and Wave 1's 70ch measure — which
                // moved the iPad column well clear of these strips — does not bind at that width.
                .overlay {
                    if !isPhone {
                        Image(systemName: systemImage)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .frame(width: 34, height: 34)
                            .background(Circle().fill(.quaternary))
                            .opacity(hoveredEdge == systemImage ? 1 : 0.35)
                            .animation(.easeOut(duration: 0.15), value: hoveredEdge)
                            // Decorative: the zone itself is already the accessibility element
                            // with the label, hint and button trait.
                            .accessibilityHidden(true)
                            .allowsHitTesting(false)
                    }
                }
                .onHover { inside in hoveredEdge = inside ? systemImage : nil }
                #if DEBUG
                // Visualise the full 56pt hit area during development — wider than the chevron
                // above, which is why this survives it. FRUS_DEBUG_EDGE_TAP_ZONES is unset by
                // default; set it in the scheme's environment variables to tint the strip.
                .overlay {
                    if ProcessInfo.processInfo.environment["FRUS_DEBUG_EDGE_TAP_ZONES"] != nil {
                        Color.accentColor.opacity(0.08)
                    }
                }
                #endif
        } else {
            Color.clear
                .frame(width: FRUSTheme.documentEdgeTapZoneWidth)
                .allowsHitTesting(false)
        }
    }

    /// Navigates to a sibling document within the same volume, triggered by the
    /// edge-tap "page-turn" gesture.
    ///
    /// Routes like `navigateToCrossRef`, but as a `.replace`: the host's router swaps the reading
    /// position in place, so paging through a volume never deepens the stack (#751 / M-17a). Every
    /// iOS reader host passes a router, so the page turns inside the tab or sheet the reader is in; a
    /// host without one would fall back to the Browse hand-off, whose consumer appends.
    private func navigateToAdjacentDocument(_ adjacent: DocumentBrowserEntry) {
        // A sheet-hosted reader turns the page inside its own stack (#750).
        if let onNavigateToDocument {
            onNavigateToDocument(adjacent, .replace)
            #if DEBUG
            print("[DocumentView] Edge-tap page-turn → host stack: \(adjacent.volumeId)/\(adjacent.documentId)")
            #endif
            return
        }
        #if os(iOS)
        appState.openTab(.browse, from: sceneID)
        #endif
        appState.openBrowseDocument(adjacent, from: sceneID)
        #if DEBUG
        print("[DocumentView] Edge-tap page-turn → \(adjacent.volumeId)/\(adjacent.documentId)")
        #endif
    }

    // MARK: - Highlight Actions

    /// The open document's `renderingVersion`, for the review sheet (R-5 P3); nil before load.
    private var currentRenderingVersion: String? {
        vm?.renderModel.map { ASTToRenderNodeConverter.renderingVersion(for: $0) }
    }

    /// Drops every piece of text-selection state when this view is reused for a different document
    /// (see the `.task(id:)` reset), so no offsets/text/highlight-link from the outgoing document
    /// can act against the incoming one — the iOS counterpart to macOS's `HighlightCoordinator.reset()`.
    /// Load-bearing since Phase B: `createHighlight` falls back to `lastValidSelectionRange`, and the
    /// edit menu's NARA look-up reads `webKitSelected*`.
    @MainActor
    private func clearSelectionState() {
        webKitSelectionRange = nil
        lastValidSelectionRange = nil
        webKitSelectedText = nil
        webKitSelectedBlockText = nil
        pendingHighlightLink = nil
    }

    @MainActor
    private func createHighlight(color: DocumentHighlight.Color) {
        // Fall back to the blur-surviving `lastValidSelectionRange`: ⌘⇧H from an iPad's menu bar
        // can blur the web view, which fires a false `selectioncleared` that nils
        // `webKitSelectionRange` before this runs (the same race excerpt capture already guards
        // against; the retired floating bar's dots raced it too). Both track the same in-document
        // selection, so the fallback recovers the correct offsets.
        guard let range = webKitSelectionRange ?? lastValidSelectionRange,
              let model = vm?.renderModel else { return }
        let rv = ASTToRenderNodeConverter.renderingVersion(for: model)
        // Block-aware extraction: a selection spanning paragraph boundaries keeps its
        // "\n\n" breaks instead of fusing at the flat text's zero-width block seams —
        // this string is also what excerpt captures freeze (CollectionExcerpts).
        let selectedText = flatTextExcerpt(from: model, start: range.0, end: range.1) ?? ""
        let highlight = DocumentHighlight(
            volumeId:         entry.volumeId,
            documentId:       entry.documentId,
            startOffset:      range.0,
            endOffset:        range.1,
            colorTag:         color.rawValue,
            selectedText:     selectedText,
            renderingVersion: rv
        )
        modelContext.insert(highlight)
        HighlightAnnouncement.colored(color).post(highlightNames)
        webKitSelectionRange = nil
        pendingHighlightLink = highlight.id
    }

    // MARK: - Excerpt Capture (Authoring Phase 5)

    /// Freezes the current text selection into an excerpt capture (creation path b).
    ///
    /// What the selection APIs expose (see `FRUSDocumentWebView.onSelectionChanged`):
    /// an in-document selection reports flat-text offsets (`webKitSelectionRange`, kept
    /// alive across the overflow-menu blur by `lastValidSelectionRange`) plus the raw
    /// text; a footnote/out-of-document selection reports text only. When offsets
    /// exist, the passage is re-extracted block-aware from the flat text
    /// (`flatTextExcerpt` — the same canonicalization `createHighlight` stores, with
    /// paragraph breaks restored at block seams) and the document's current
    /// `renderingVersion` is recorded; otherwise the raw selection text is frozen with
    /// `nil` anchors — a fully valid excerpt under A9, just not precision-renderable
    /// later. Anchors are only ever stored alongside the re-extracted text, so they
    /// always delimit the flat-text span the frozen passage came from.
    ///
    /// - Parameter vm: The document view model (render model source).
    /// - Returns: The capture, or `nil` when no selection text is available.
    @MainActor
    private func selectionExcerptCapture(vm: DocumentViewModel) -> CollectionExcerptCapture? {
        var text = webKitSelectedText ?? ""
        var start: Int? = nil
        var end: Int? = nil
        var renderingVersion: String? = nil
        if let range = webKitSelectionRange ?? lastValidSelectionRange,
           let model = vm.renderModel,
           let sliced = flatTextExcerpt(from: model, start: range.0, end: range.1) {
            text = sliced
            start = range.0
            end = range.1
            renderingVersion = ASTToRenderNodeConverter.renderingVersion(for: model)
        }
        guard !text.isEmpty else { return nil }
        return CollectionExcerptCapture(
            text: text,
            volumeId: entry.volumeId,
            documentId: entry.documentId,
            start: start,
            end: end,
            renderingVersion: renderingVersion,
            colorTag: nil)
    }

    // MARK: - Clipboard

    private func copyToPasteboard(_ text: String) {
        #if os(iOS)
        UIPasteboard.general.string = text
        #else
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #endif
    }
}

// MARK: - DocumentShareMenu

/// Document-level Share / Export toolbar menu (iOS) — independent of the citation
/// sheet. Owns the actions that *send the document somewhere*: into the user's
/// Zotero library via the Web API, out as a Zotero-importable file (BibTeX/RIS), or
/// via the system share sheet. Citation viewing/copying stays on the Citation menu.
///
/// Version history:
///   1.0 — Document Share/Export control split out from the citation sheet
///   1.1 — L41 (#1925): while a send runs, its row reads what the send last said through its
///          `status`, a wait on Zotero's word with its seconds included
///   1.2 — L64 (#1923): a send that stops part-way is kept on this device; the alert says which part
///          stopped and offers Finish Sending, and the row reads Finish Sending to Zotero Library… until it
///          is finished
///   1.3 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
struct DocumentShareMenu<LabelContent: View>: View {
    let vm: DocumentViewModel
    /// The `Menu`'s tap target. The default construction (see the extension below) uses the standard
    /// "Share" `Label`; the Research rail passes a tile-shaped label (Phase D).
    let label: () -> LabelContent
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openURL) private var openURL

    init(vm: DocumentViewModel, @ViewBuilder label: @escaping () -> LabelContent) {
        self.vm = vm
        self.label = label
    }

    @State private var bibtexFileURL: URL?
    @State private var risFileURL: URL?
    @State private var zoteroItem: ZoteroJSONExporter.Item?
    @State private var zoteroSending = false
    @State private var zoteroResult: ZoteroSendResult?
    @State private var zoteroError: String?
    /// What the send in progress last said through its `status`: its step, or how long Zotero asked
    /// it to wait (#1925). Nil when no send runs.
    @State private var zoteroStatus: String?
    /// This document's send to the connected Zotero account that stopped part-way, which the row and the
    /// stop's alert offer to finish (#1923); nil when there is none.
    @State private var stoppedZoteroSend: StoppedZoteroSend?

    var body: some View {
        Menu {
            if ZoteroAccountStore.shared.isConnected, zoteroItem != nil {
                Button {
                    Task { await sendToZoteroLibrary() }
                } label: {
                    // A menu closes when chosen, so the send's row reads its progress while it runs.
                    if zoteroSending, let zoteroStatus {
                        Label(zoteroStatus, systemImage: "hourglass")
                    } else if stoppedZoteroSend != nil {
                        Label(String(localized: "document.share.finishZoteroLibrary",
                                     defaultValue: "Finish Sending to Zotero Library…"), systemImage: "books.vertical")
                    } else {
                        Label(String(localized: "document.share.sendZoteroLibrary",
                                     defaultValue: "Send to Zotero Library…"), systemImage: "books.vertical")
                    }
                }
                .disabled(zoteroSending)
                Divider()
            }
            if let bibtexFileURL {
                ShareLink(item: bibtexFileURL) {
                    Label(String(localized: "document.share.bibtexFile",
                                 defaultValue: "Export Zotero file (BibTeX)…"), systemImage: "doc")
                }
            }
            if let risFileURL {
                ShareLink(item: risFileURL) {
                    Label(String(localized: "document.share.risFile",
                                 defaultValue: "Export Zotero file (RIS)…"), systemImage: "doc")
                }
            }
            #if os(iOS)
            // #358: the only route into Zotero on iOS without an API key.
            //
            // An RIS file is NOT that route, and the two entries above over-promise if read as
            // one: `zotero-ios` declares no `CFBundleDocumentTypes` for `.ris`/`.bib` and has no
            // File → Import, so a shared citation file makes Zotero appear in the sheet — it
            // conforms to `public.text` — and then produces nothing. Its share extension accepts
            // `public.url` and runs Zotero's own web translators, so sharing the document's
            // canonical page is what actually creates an item.
            //
            // Lossy on purpose, and the caption says so: Zotero extracts what it can from the
            // page, so FRUS's tags and research notes do not travel. The Web API path above is
            // the one that carries them, which is why this sits below it rather than replacing it.
            if let pageURL = FRUSCanonicalURL.url(volumeId: vm.entry.volumeId,
                                                 documentId: vm.entry.documentId) {
                ShareLink(item: pageURL) {
                    Label(String(localized: "document.share.zoteroWeb",
                                 defaultValue: "Send to Zotero (web page)…"),
                          systemImage: "safari")
                }
            }
            #endif
            if let message = vm.shareableCitationMessage {
                ShareLink(item: message) {
                    Label(String(localized: "document.share.citation",
                                 defaultValue: "Share Citation…"), systemImage: "quote.bubble")
                }
            }
        } label: {
            label()
        }
        .controlHelp(
            String(localized: "document.toolbar.share", defaultValue: "Share"),
            detail: String(localized: "document.toolbar.share.help",
                           defaultValue: "Send this document to your Zotero library, export a Zotero file, or share its citation"),
            systemImage: "square.and.arrow.up"
        )
        .task(id: vm.entry.documentId) { prepareExportFiles() }
        .zoteroResultAlert(result: $zoteroResult, message: zoteroResultMessage, openURL: openURL)
        .alert(
            String(localized: "document.share.zotero.error.title", defaultValue: "Couldn’t Send to Zotero"),
            isPresented: Binding(get: { zoteroError != nil }, set: { if !$0 { zoteroError = nil } }),
            presenting: zoteroError
        ) { _ in
            // #1923: a send that stopped part-way can be finished from here, or later from the row.
            if stoppedZoteroSend != nil {
                Button(String(localized: "document.share.zotero.finishButton", defaultValue: "Finish Sending")) {
                    Task { await sendToZoteroLibrary() }
                }
            }
            Button(String(localized: "common.ok", defaultValue: "OK"), role: .cancel) {}
        } message: { Text($0) }
    }

    /// Pushes this single document (with its tags + notes) into the user's Zotero
    /// library via the Web API. No collection is created — it lands in My Library.
    ///
    /// #1923: a send of this document that stopped part-way, which this device keeps, is finished rather
    /// than sent again, so the document is not written twice; the send keeps its record as it goes. A stop
    /// keeps it, and the alert says which part stopped.
    private func sendToZoteroLibrary() async {
        guard let item = zoteroItem else { return }
        let store = ZoteroAccountStore.shared
        guard let apiKey = store.retrieveKey(), let userID = store.userID else {
            zoteroError = ZoteroAPIError.missingCredentials.errorDescription
            return
        }
        zoteroSending = true
        zoteroStatus = nil
        defer { zoteroSending = false; zoteroStatus = nil }
        let subject = ZoteroSendProgressStore.Subject.document(volumeId: vm.entry.volumeId,
                                                               documentId: vm.entry.documentId)
        let earlier = ZoteroSendProgressStore.load(subject, userID: userID)
        do {
            let result = try await ZoteroAPIClient().send(
                items: [item], collectionName: nil,
                apiKey: apiKey, userID: userID, username: store.username,
                resuming: earlier?.progress,
                status: { message in
                    Task { @MainActor in zoteroStatus = message }
                },
                progress: { progress in
                    ZoteroSendProgressStore.save(
                        StoppedZoteroSend(progress: progress, reason: nil, recordedItemCount: 0), for: subject)
                }
            )
            ZoteroSendProgressStore.remove(subject, userID: userID)
            stoppedZoteroSend = nil
            zoteroResult = result
        } catch let stopped as ZoteroSendStopped {
            let record = StoppedZoteroSend(progress: stopped.progress, reason: stopped.errorDescription,
                                           recordedItemCount: 0)
            ZoteroSendProgressStore.save(record, for: subject)
            stoppedZoteroSend = record
            zoteroError = [stopped.errorDescription, record.documentStopSentence]
                .compactMap { $0 }.joined(separator: " ")
        } catch {
            zoteroError = FailureWords.sentence(for: error, "Sending a document to Zotero") { _ in
                ZoteroAPIError.network("").errorDescription ?? ""
            }
        }
    }

    private func zoteroResultMessage(_ result: ZoteroSendResult) -> String {
        // #1923: the finish of a send that stopped at the document's notes adds notes alone.
        if let notesOnly = StoppedZoteroSend.notesOnlyMessage(result) { return notesOnly }
        return CountCopy.phrase(result.addedNotes,
                                one: String(localized: "document.share.zotero.result.one",
                                            defaultValue: "Added %2$@ and %1$@ note to Zotero."),
                                many: String(localized: "document.share.zotero.result.many",
                                             defaultValue: "Added %2$@ and %1$@ notes to Zotero."),
                                then: [CountCopy.documents(result.addedItems)])
    }

    /// Writes the BibTeX and RIS exports to temporary files for `ShareLink`, and
    /// resolves the document's Zotero item (carrying tags + notes) for the Web API send,
    /// and reads the document's stopped send, if this device keeps one (#1923).
    private func prepareExportFiles() {
        stoppedZoteroSend = ZoteroAccountStore.shared.userID.flatMap { userID in
            ZoteroSendProgressStore.load(.document(volumeId: vm.entry.volumeId, documentId: vm.entry.documentId),
                                         userID: userID)
        }
        if let bibtex = vm.bibtexCitation {
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("\(vm.entry.volumeId)-\(vm.entry.documentId).bib")
            if (try? bibtex.write(to: url, atomically: true, encoding: .utf8)) != nil {
                bibtexFileURL = url
            }
        }
        let resolved = ZoteroJSONExporter.fetchTagsAndNotes(
            documentId: vm.entry.documentId, volumeId: vm.entry.volumeId, context: modelContext)
        if let item = vm.zoteroItem(tags: resolved.tags, notes: resolved.notes) {
            zoteroItem = item
            let ris = RISExporter().export(zoteroItem: item)
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("\(vm.entry.volumeId)-\(vm.entry.documentId).ris")
            if (try? ris.write(to: url, atomically: true, encoding: .utf8)) != nil {
                risFileURL = url
            }
        }
    }
}


// MARK: - CitationSheetView

/// Displays a formatted citation string in a sheet with Copy/Done actions and
/// an Export menu (BibTeX/RIS copy plus "Send to Zotero" share actions).
///
/// `formattedCitation` wraps the FRUS series title in Markdown italic syntax
/// (`_Foreign Relations of the United States_…`, see
/// `HistoryAtStateCitationFormatter.italicizedTitle`). Plain `Text(String)`
/// does not interpret Markdown for runtime strings, so the underscores would
/// render literally; parsing into an `AttributedString` first renders the
/// series title in actual italics — mirroring `CitationPopoverView` on macOS.
///
/// Version history:
///   1.0 — Session 59: initial implementation
///   1.1 — Session 155: added Export menu (Copy BibTeX/RIS, "Send to Zotero"
///          BibTeX/JSON share actions); takes `vm` instead of a raw string
private struct CitationSheetView: View {
    let vm: DocumentViewModel
    @Environment(\.dismiss) private var dismiss

    private var citation: String {
        vm.formattedCitation ?? ""
    }

    /// The citation parsed as inline Markdown so `_…_` renders as italics;
    /// falls back to the raw string if parsing fails.
    private var attributedCitation: AttributedString {
        (try? AttributedString(
            markdown: citation,
            options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        )) ?? AttributedString(citation)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(attributedCitation)
                        .font(.body)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    // One-tap copy of the formatted prose citation (italic markers stripped) —
                    // restores the discrete "Copy Citation" the old toolbar Citation menu carried,
                    // which the Cite rail tile → this sheet otherwise dropped (Phase D review).
                    Button {
                        if let plain = vm.plainTextFormattedCitation {
                            copyToPasteboard(plain)
                        }
                    } label: {
                        Label(String(localized: "document.citation.copy", defaultValue: "Copy Citation"),
                              systemImage: "doc.on.doc")
                    }
                    .buttonStyle(.bordered)
                    .disabled(vm.plainTextFormattedCitation == nil)

                    exportMenu
                }
                .padding()
            }
            .navigationTitle(
                String(localized: "document.citation.title", defaultValue: "Citation")
            )
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "document.sheet.done", defaultValue: "Done")) {
                        dismiss()
                    }
                }
            }
        }
        #if os(iOS)
        .presentationDetents([.medium, .large])
        #endif
        #if os(macOS)
        .frame(minWidth: 380, minHeight: 220)
        #endif
    }

    // MARK: - Export Menu

    @ViewBuilder
    private var exportMenu: some View {
        Menu {
            Button {
                if let bibtex = vm.bibtexCitation {
                    copyToPasteboard(bibtex)
                }
            } label: {
                Label(String(localized: "document.citation.copyBibtex", defaultValue: "Copy BibTeX"), systemImage: "doc.on.clipboard")
            }
            .disabled(vm.bibtexCitation == nil)

            Button {
                if let ris = vm.risCitation {
                    copyToPasteboard(ris)
                }
            } label: {
                Label(String(localized: "document.citation.copyRis", defaultValue: "Copy RIS"), systemImage: "doc.on.clipboard")
            }
            .disabled(vm.risCitation == nil)
        } label: {
            Label(String(localized: "document.citation.copyAs", defaultValue: "Copy as…"),
                  systemImage: "doc.on.doc")
        }
    }

    private func copyToPasteboard(_ text: String) {
        UIPasteboard.general.string = text
    }
}

// MARK: - SummaryStripView

struct SummaryStripView: View {
    @Bindable var vm: DocumentViewModel
    let summary: GeneratedSummary
    let totalCount: Int
    /// Whether the strip is pinned over the page, where it has the screen's height and no more, or in the rail, which scrolls.
    var isOverThePage = false
    /// Opens the summary in the rail, where the strip over the page can be one line (``isOneLine``). `nil` in the rail, and over
    /// an iPad's page, which has room for the summary at every text size.
    var onOpenInRail: (() -> Void)?
    /// Whether the summary is shown whole from the start, and not its first four lines: in a rail that its line over the page
    /// opened, since that's what the reader asked for (L201).
    var startsWhole = false

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    // Both mounts sit inside `DocumentView`'s environment, which supplies these — the rail's copy
    // reaches them through the iPhone rail sheet, which the review sheet's own `AppState` read from
    // the same presentation already proves propagates.
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext

    /// Number of lines shown before the summary is collapsed behind "Show more".
    private static let collapsedLineLimit = 4

    /// Whether the strip is one line that opens the summary in the rail (L201; the owner's answer 1093): over the page of an
    /// iPhone, or of an iPad's narrow window, at iOS's text sizes for accessibility. Its four lines and its buttons left two
    /// lines of the document on an iPhone SE at the largest size, before the document's own text grew with them.
    private var isOneLine: Bool {
        isOverThePage && onOpenInRail != nil && dynamicTypeSize.isAccessibilitySize
    }

    /// Whether this summary steps aside while another is being made, for the line and its *Stop* (L197, #2422). Over the
    /// page at the accessibility text sizes the two don't both fit: at the largest, on an iPhone SE, the strip ran under the
    /// page's title at one end and under the tab bar at the other. The rail shows both.
    private var stepsAside: Bool {
        isOverThePage && vm.summaryRun != nil && dynamicTypeSize.isAccessibilitySize
    }

    /// Which prompt a regeneration would run, and the name this strip may print.
    private var promptResolution: SummarizationPrompt.Resolution {
        SummarizationPrompt.resolve(preferredId: summary.promptId, in: modelContext)
    }

    /// Whether the Regenerate control is offered at all.
    ///
    /// Gated on the service as well as the model: an offered control that returns on its first line
    /// is worse than none, which is the defect this phase fixes on the other platform.
    private var canRegenerate: Bool {
        AppleIntelligenceProvider.shared.isAvailable
            && appState.summarizationService != nil
            && promptResolution.prompt != nil
    }

    /// Regenerates with the prompt that made THIS summary, keeping the old one.
    ///
    /// Deliberately NOT routed through `onOpenTool(.summarize)`, which the rail's generate button
    /// uses: that presents the prompt picker — re-asking for a prompt is the opposite of
    /// regenerating with the summary's own — and on iPhone it REPLACES the rail sheet in one step,
    /// tearing down the surface the reader tapped in.
    ///
    /// Keeping is free: `SummarizationService.summarize` only ever inserts, and `loadSummaries`
    /// resets the carousel to index 0, so the new summary is the one shown and the old one is one
    /// tap of Next away.
    ///
    /// The failure surfaces on `DocumentView`'s existing alert over `vm.summarizationError`, not
    /// inline here: both strips are alive at once on iPhone, so an inline label would report one
    /// failure twice, and this task outlives a dismissed rail sheet by design.
    private func regenerate() async {
        guard let service = appState.summarizationService,
              let prompt = promptResolution.prompt else { return }
        await vm.generateSummary(
            prompt: prompt,
            provider: AppleIntelligenceProvider.shared,
            service: service,
            activeProjectId: appState.activeProjectId,
            context: modelContext)
    }

    /// What the reader chose with *Show more* and *Show less*, or `nil` before they have.
    @State private var chosenWhole: Bool?

    /// Whether the full summary text is shown. Collapsed by default so a long
    /// summary doesn't dominate the pinned header; tapping expands it inline.
    /// Whole from the start where ``startsWhole`` says so.
    private var isExpanded: Bool { chosenWhole ?? startsWhole }

    /// `true` once the collapsed text is detected to overflow `collapsedLineLimit`
    /// lines — gates whether the "Show more" control appears at all.
    @State private var isTruncated = false

    var body: some View {
        if isOneLine {
            oneLine
        } else {
            wholeStrip
        }
    }

    /// The strip as one line (``isOneLine``), over the line of a summary that's being made.
    private var oneLine: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button { onOpenInRail?() } label: {
                HStack(spacing: 8) {
                    Label(String(localized: "document.summary.label", defaultValue: "Summary"), systemImage: "sparkles")
                        .font(.caption.bold())
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                }
                .lineLimit(1)
                .foregroundStyle(.secondary)
                .minimumHitTarget()
            }
            .buttonStyle(.plain)
            .accessibilityHint(String(localized: "document.summary.openInRail.hint",
                                      defaultValue: "Opens the summary in the Research rail"))
            .accessibilityIdentifier("document.summary.line")
            if let run = vm.summaryRun {
                SummaryRunRow(run: run)
            }
        }
        .padding(.bottom, 4)
    }

    /// What the strip is, which prompt made the summary, and its buttons: on one line where the name of the strip and the
    /// buttons fit on it, and otherwise under one another, as at iOS's text sizes for accessibility (L201). The line read
    /// *Su… · Regener…* there, on an iPhone SE at the largest.
    private func heading(_ resolution: SummarizationPrompt.Resolution) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                title.fixedSize()
                if let made = promptLine(resolution, isBesideTheTitle: true) {
                    made
                } else {
                    Spacer(minLength: 0)
                }
                buttons(resolution)
            }
            VStack(alignment: .leading, spacing: 4) {
                title
                promptLine(resolution, isBesideTheTitle: false)
                HStack(spacing: 16) { buttons(resolution) }
            }
            VStack(alignment: .leading, spacing: 4) {
                title
                promptLine(resolution, isBesideTheTitle: false)
                buttons(resolution)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The strip's name.
    private var title: some View {
        Label(String(localized: "document.summary.label", defaultValue: "Summary"), systemImage: "sparkles")
            .font(.caption.bold())
            .foregroundStyle(.secondary)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
    }

    /// The prompt that MADE this summary, by name — the same rule and the same key the macOS block uses, so the two twins
    /// cannot describe one summary two ways. The name is the reader's own and of any length, so it takes the room it's given,
    /// cut at its end, and has no say in which form of the heading fits. A dot parts it from the strip's own name beside it, and
    /// on a line of its own it needs none.
    private func promptLine(_ resolution: SummarizationPrompt.Resolution, isBesideTheTitle: Bool) -> (some View)? {
        resolution.provenanceName.map { name in
            Text(isBesideTheTitle ? String(format: String(localized: "summary.block.prompt %@", defaultValue: "· %@"), name) : name)
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .lineLimit(isBesideTheTitle ? 1 : 2)
                .fixedSize(horizontal: false, vertical: true)
                .frame(minWidth: 0, idealWidth: 0, maxWidth: .infinity, alignment: isBesideTheTitle ? .trailing : .leading)
        }
    }

    /// *Next*, where the document has more than one summary, and *Regenerate*.
    @ViewBuilder
    private func buttons(_ resolution: SummarizationPrompt.Resolution) -> some View {
        if totalCount > 1 {
            Button {
                vm.activeSummaryIndex = (vm.activeSummaryIndex + 1) % totalCount
            } label: {
                Text(String(localized: "document.summary.next", defaultValue: "Next"))
                    .font(.caption)
                    .fixedSize()
            }
            .buttonStyle(.borderless)
            .accessibilityLabel(String(localized: "document.summary.next.a11y", defaultValue: "View next summary"))
        }
        // R-5 P3b-6: iOS had NO regenerate control at all — the rail offers "Summarize this
        // Document" only in the branch reached when no summary exists. It lives HERE rather
        // than in that rail branch because the strip is also the pinned iPhone and Read-mode
        // surface, where it is the only place a summary appears; one edit covers both.
        if resolution.prompt != nil, canRegenerate {
            Button {
                Task { await regenerate() }
            } label: {
                Text(String(localized: "summary.block.regenerate", defaultValue: "Regenerate"))
                    .font(.caption)
                    .fixedSize()
            }
            .buttonStyle(.borderless)
            // Both mounts are alive at once on iPhone, so without this the second press is
            // a silent no-op against the view model's own `!isSummarizing` guard.
            .disabled(vm.isSummarizing || vm.documentPlainText.isEmpty)
            .accessibilityLabel(String(localized: "summary.block.regenerate.a11y",
                                       defaultValue: "Regenerate this summary"))
        }
    }

    /// The strip with the summary in it, in the rail and wherever a page has the room.
    private var wholeStrip: some View {
        // Resolved once per pass: it runs a SwiftData fetch, and this view re-renders as the rail
        // scrolls and as the document body reflows.
        let resolution = promptResolution
        return VStack(alignment: .leading, spacing: 6) {
            heading(resolution)
            // L197 (#2422): which part the new summary is on, with its *Stop*. The word above only dims meanwhile, so
            // that nothing beside it moves.
            if let run = vm.summaryRun {
                SummaryRunRow(run: run)
            }
            // The macOS twin prints this and iOS did not, so the same deleted prompt produced a
            // warning on one platform and a silent substitution on the other — which is exactly the
            // harm the enum's own doc calls a caller obligation ("The caller must SAY so before
            // running"). Same key, same words, so the twins cannot describe one summary two ways.
            if case .standardFallback(let p) = resolution, canRegenerate {
                Text(String(format: String(localized: "summary.block.regenerate.fallback %@",
                                           defaultValue: "Regenerate will use “%@” — the prompt that made this summary is no longer on this device."),
                            p.name))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            // Inline, NOT only on the document's alert. A regeneration started from the iPhone rail
            // SHEET raises `summarizationError` on a view the sheet is covering, so the alert cannot
            // present and the failure reached nobody. Only one strip is ever visible at a time — the
            // sheet covers the pinned one — so this cannot double-report.
            if let error = vm.summarizationError {
                Label(error, systemImage: "exclamationmark.triangle")
                    .font(.caption2)
                    .foregroundStyle(FRUSTheme.warningText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if !stepsAside {
                Text(summary.readerText)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(isExpanded ? nil : Self.collapsedLineLimit)
                    .fixedSize(horizontal: false, vertical: true)
                    .background {
                        // Behind the (possibly clamped) text, try to fit the full text
                        // into the same proposed height. If it doesn't fit, the visible
                        // text is truncated and the "Show more" control should appear.
                        ViewThatFits(in: .vertical) {
                            Text(summary.readerText)
                                .font(.callout)
                                .hidden()
                                .accessibilityHidden(true)
                            Color.clear
                                .onAppear { isTruncated = true }
                                .accessibilityHidden(true)
                        }
                    }
                if isTruncated || isExpanded {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) { chosenWhole = !isExpanded }
                    } label: {
                        Text(isExpanded
                             ? String(localized: "document.summary.showLess", defaultValue: "Show less")
                             : String(localized: "document.summary.showMore", defaultValue: "Show more"))
                            .font(.caption.weight(.medium))
                    }
                    .buttonStyle(.borderless)
                }
                if summary.wasChunked {
                    Label(
                        String(localized: "document.summary.chunked",
                               defaultValue: "Summarized in parts"),
                        systemImage: "info.circle"
                    )
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                }
            }
        }
        .padding(.vertical, 8)
    }
}

// MARK: - SummarizationPromptPickerSheet

private struct SummarizationPromptPickerSheet: View {
    let vm: DocumentViewModel
    let service: SummarizationService?
    let activeProjectId: UUID?

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \SummarizationPrompt.createdAt) private var allPrompts: [SummarizationPrompt]

    var body: some View {
        NavigationStack {
            List {
                ForEach(allPrompts) { prompt in
                    Button {
                        dismiss()
                        guard let service else { return }
                        Task {
                            await vm.generateSummary(
                                prompt: prompt,
                                provider: AppleIntelligenceProvider.shared,
                                service: service,
                                activeProjectId: activeProjectId,
                                context: modelContext
                            )
                        }
                    } label: {
                        PromptPickerRow(prompt: prompt)
                    }
                    .buttonStyle(.plain)
                }
            }
            .navigationTitle(
                String(localized: "document.summarize.picker.title",
                       defaultValue: "Choose a Prompt")
            )
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "document.summarize.picker.cancel",
                                  defaultValue: "Cancel")) {
                        dismiss()
                    }
                }
            }
            .overlay {
                if allPrompts.isEmpty {
                    ContentUnavailableView(
                        String(localized: "document.summarize.picker.empty.title",
                               defaultValue: "No Prompts"),
                        systemImage: "sparkles",
                        description: Text(
                            String(localized: "document.summarize.picker.empty.detail",
                                   defaultValue: "Add a prompt in Settings → Summarization.")
                        )
                    )
                }
            }
        }
        #if os(iOS)
        .presentationDetents([.medium, .large])
        #else
        .frame(minWidth: 400, minHeight: 340)
        #endif
    }
}

// MARK: - PromptPickerRow

private struct PromptPickerRow: View {
    let prompt: SummarizationPrompt

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                Text(prompt.name).font(.body)
                if prompt.isStandard {
                    Text(String(localized: "prompt.picker.row.standard",
                                defaultValue: "Standard"))
                        .font(.caption2.bold())
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(Color.accentColor.opacity(0.12))
                        .clipShape(Capsule())
                        .foregroundStyle(Color.accentColor)
                }
            }
            Text(formatLabel)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
        // #312 follow-up: full-row tap target — both modifiers, in this order. Prompt names are
        // short, so without the frame most of this picker row is dead under `.buttonStyle(.plain)`.
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private var formatLabel: String {
        switch prompt.responseFormat {
        case .general:
            return String(localized: "prompt.picker.row.format.general",
                          defaultValue: "General prose")
        case .structured(let schema):
            let names = schema.fields.map(\.name).joined(separator: ", ")
            return String(localized: "prompt.picker.row.format.structured",
                          defaultValue: "Structured: \(names)")
        }
    }
}

// (Document-level subject tags were fully retired in Session 09: the display layer was
// removed earlier, and the underlying SubjectTagStore / DocumentViewModel.subjectTags /
// bundled taxonomy were dropped for low signal-to-noise. The successor is the
// volume-level subject-profiles feature in the volume browser.)

// MARK: - CrossProjectNoteIndicator

private struct CrossProjectNoteIndicator: View {
    let notes: [ResearchNote]
    let activeProjectId: UUID?
    let onPromote: (ResearchNote) -> Void

    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Button {
                isExpanded.toggle()
            } label: {
                HStack {
                    Image(systemName: "note.text")
                        .foregroundStyle(.secondary)
                    Text(CountCopy.phrase(notes.count,
                                         one: String(localized: "document.crossProject.notes.one",
                                                     defaultValue: "%@ note from other projects"),
                                         many: String(localized: "document.crossProject.notes.many",
                                                      defaultValue: "%@ notes from other projects")))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(CountCopy.phrase(notes.count,
                                                 one: String(localized: "document.crossProject.notes.a11y.one",
                                                             defaultValue: "%@ research note from other projects"),
                                                 many: String(localized: "document.crossProject.notes.a11y.many",
                                                              defaultValue: "%@ research notes from other projects")))
            .accessibilityHint(
                isExpanded
                    ? String(localized: "document.crossProject.collapse.hint",
                             defaultValue: "Collapse")
                    : String(localized: "document.crossProject.expand.hint",
                             defaultValue: "Expand to reveal")
            )

            if isExpanded {
                if activeProjectId != nil {
                    ForEach(notes, id: \.id) { note in
                        CrossProjectNoteRow(note: note, onPromote: { onPromote(note) })
                    }
                } else {
                    Text(String(localized: "document.crossProject.detail",
                                defaultValue: "Switch projects to view these notes."))
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .padding(.leading, 24)
                }
            }
        }
        .padding(.vertical, 6)
    }
}

// MARK: - CrossProjectNoteRow

private struct CrossProjectNoteRow: View {
    let note: ResearchNote
    let onPromote: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            if note.bodyText.isEmpty {
                Text(String(localized: "document.crossProject.emptyNote",
                            defaultValue: "Empty note"))
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .italic()
            } else {
                Text(note.bodyText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            Spacer()
            Button(String(localized: "document.crossProject.promote",
                          defaultValue: "Add to project")) {
                onPromote()
            }
            .font(.caption)
            .buttonStyle(.borderless)
            .accessibilityLabel(
                String(localized: "document.crossProject.promote.a11y",
                       defaultValue: "Add this note to the current project")
            )
        }
        .padding(.leading, 24)
        .padding(.vertical, 4)
    }
}

// MARK: - PersonDetailSheet

private struct PersonDetailSheet: View {
    let person: PersonEntry
    let mentionCount: Int
    /// What stands in place of the count where the index couldn't be read (row L210).
    let unread: String?
    /// Runs the corpus-wide search for this person, or nil where it cannot open in front of the
    /// reader (#1351) — the sheet then states the count without offering the button.
    let onFindAllMentions: (() -> Void)?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(person.name).font(.headline)
                    if let desc = person.description {
                        Text(desc).font(.body).foregroundStyle(.secondary)
                    }
                }

                Section {
                    if mentionCount > 0 {
                        Label(ReaderCopy.personMentionCount(mentionCount), systemImage: "doc.text.magnifyingglass")
                        .foregroundStyle(.secondary)
                        .font(.subheadline)

                        if let onFindAllMentions {
                            Button {
                                dismiss()
                                onFindAllMentions()
                            } label: {
                                Label(
                                    String(localized: "document.persons.findAll",
                                           defaultValue: "Find all mentions"),
                                    systemImage: "magnifyingglass"
                                )
                            }
                            .accessibilityLabel(
                                String(localized: "document.persons.findAll.a11y",
                                       defaultValue: "Find all documents mentioning this person")
                            )
                        }
                    } else {
                        Text(unread ?? String(localized: "document.persons.noMentions",
                                              defaultValue: "Not found in indexed documents"))
                            .foregroundStyle(.secondary)
                            .font(.subheadline)
                    }
                } header: {
                    Text(String(localized: "document.persons.section.indexed",
                                defaultValue: "In Indexed Documents"))
                }
            }
            #if os(iOS)
            .listStyle(.insetGrouped)
            #else
            .listStyle(.inset)
            #endif
            .navigationTitle(
                String(localized: "document.persons.title", defaultValue: "List of Persons")
            )
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "document.sheet.done", defaultValue: "Done")) {
                        dismiss()
                    }
                }
            }
        }
        #if os(iOS)
        .presentationDetents([.medium, .large])
        #endif
        #if os(macOS)
        .frame(minWidth: 400, minHeight: 300)
        #endif
    }
}

// MARK: - GlossDetailSheet

private struct GlossDetailSheet: View {
    let gloss: GlossEntry
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(gloss.term).font(.headline)
                    if let def = gloss.definition {
                        Text(def).font(.body).foregroundStyle(.secondary)
                    }
                }
            }
            #if os(iOS)
            .listStyle(.insetGrouped)
            #else
            .listStyle(.inset)
            #endif
            .navigationTitle(
                String(localized: "document.terms.title", defaultValue: "Terms and Abbreviations")
            )
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "document.sheet.done", defaultValue: "Done")) {
                        dismiss()
                    }
                }
            }
        }
        #if os(iOS)
        .presentationDetents([.medium])
        #endif
        #if os(macOS)
        .frame(minWidth: 380, minHeight: 220)
        #endif
    }
}

// The iOS document-level user-tag picker is now the shared `UserTagPickerSheet`
// (`DocumentView/UserTagPickerSheet.swift`), consolidated with the former macOS
// `MacTagPickerSheet` (Session 1 / #242).

// MARK: - ReaderRebuildLedger

/// The readers on screen in each scene, by document, which tell a reader built again from a document opened (L37, F11).
///
/// ## Why a reader cannot tell for itself
/// A layout that changes with width builds its reader anew for the document it already shows: Browse draws one pane or
/// two (`BrowseTwoPaneMetrics.showsDetailPane`), and so does Research (`ResearchView.isTwoPane`), whose crossing
/// rebuilds every view pushed on it. The new reader's state is new, and its per-open task looks like an open. Before L37
/// that task applied *Open Documents In* again, so under Read a window resized across Browse's two-pane width closed the
/// rail the reader had opened (F11, seen on the owner's iPad during F8's check of 1.0 (1842)).
///
/// ## What tells them apart: the moment, not the document
/// A reader built again starts in the same update as its predecessor stops, in an order SwiftUI does not promise, so a
/// reader is the document's built again when another reader in its scene still shows the document, or one stopped
/// showing it within ``window`` of this one's start. Whether the document is the one the scene last opened would not do:
/// it would apply the setting to a rebuild after another reader, in a sheet or another tab, opened something else in
/// between. So the ledger tells only a rebuild: every other start is an open to it, a document opened again included.
///
/// **A reader's return is told by the reader, not here** (L109, #2043): a reader keeps the document it last ran for
/// (`DocumentView.openedHere`), so its tab chosen again, or Back uncovering it in a stack, comes back to it, and Browse's
/// two-pane layout says when Back went to the document it hands its reader (`DocumentView.arrivedByBack`). Before L109 a
/// return more than ``window`` after the reader left was an open, and under Read closed the rail the reader had opened.
///
/// Two opens count as a rebuild too, and keep the rail as it is: a document opened again within ``window`` of leaving
/// it, and a second reader of a document already on screen in the scene, such as a sheet opened over it. The window is
/// wide against the gap it measures, a stop and a start in the same SwiftUI update.
///
/// Version history:
///   1.0 — L37 (F11): initial implementation
///   1.1 — L109 (#2043): the doc says a reader's return is told by the reader, which the owner's answer of 2026-12-05
///          keeps the rail through. Comment only
@MainActor
final class ReaderRebuildLedger {

    /// A document in a scene.
    struct Key: Hashable, Sendable {
        /// The scene's raw token (`SceneID.raw`), or `nil` for a reader whose host published none.
        let scene: String?
        /// The document's `volumeId/documentId` (`DocumentBrowserEntry.id`).
        let document: String
    }

    /// How near another reader's stop must come to a reader's start for the start to be a rebuild.
    static let window: Duration = .seconds(1)

    /// How many readers show each document, by scene.
    private var shown: [Key: Int] = [:]
    /// When the last reader of a document stopped showing it, for the stops within ``window`` of the latest call.
    private var stopped: [Key: ContinuousClock.Instant] = [:]

    /// One line for each rebuild, with the gap it measured, for a device's log (`ReaderRebuild`).
    private static let log = Logger(subsystem: "bottsywattsy.FRUS-Explorer", category: "ReaderRebuild")

    /// Counts a reader as showing `key`'s document from `now`, and answers whether the reader is that document's built
    /// again: another reader in the scene shows the document, or one stopped showing it within ``window`` of `now`.
    ///
    /// - Parameters:
    ///   - key: The document, in the reader's scene.
    ///   - now: The reader's start.
    /// - Returns: `true` for a reader built again, `false` for a document opened.
    func readerStarts(showing key: Key, at now: ContinuousClock.Instant) -> Bool {
        forgetStops(before: now)
        let alsoShown = shown[key, default: 0] > 0
        let lastStop = stopped[key]
        shown[key, default: 0] += 1
        stopped[key] = nil
        guard alsoShown || lastStop != nil else { return false }
        let gap = lastStop.map { "stopped \($0.duration(to: now)) before" } ?? "still shown"
        Self.log.notice("A reader of \(key.document, privacy: .public) built again: its last reader \(gap, privacy: .public)")
        return true
    }

    /// Notes that a reader stopped showing `key`'s document at `now`.
    ///
    /// - Parameters:
    ///   - key: The document, in the reader's scene.
    ///   - now: The moment the reader left the screen or turned to another document.
    func readerStops(showing key: Key, at now: ContinuousClock.Instant) {
        guard let count = shown[key] else { return }
        shown[key] = count > 1 ? count - 1 : nil
        stopped[key] = now
        forgetStops(before: now)
    }

    /// Drops the stops more than ``window`` before `now`.
    private func forgetStops(before now: ContinuousClock.Instant) {
        stopped = stopped.filter { $0.value.duration(to: now) <= Self.window }
    }
}

#endif // os(iOS)
