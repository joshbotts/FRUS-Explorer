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
import UniformTypeIdentifiers

// MARK: - MacCollectionManagerView

/// Root view for the "Collections" window on macOS.
///
/// Presents (Composer v2 §B, which replaced the `NavigationSplitView` sidebar):
///   - **Collection picker** (toolbar) — switches collections, and offers New Collection…, Import
///     Collection… and Manage Collections…, a sheet that renames, duplicates and deletes them.
///   - **Detail** — inline editor for the selected collection: editable name and note
///     (auto-saved), reorderable document list, per-document note management, and
///     toolbar actions for Add Documents, Sort by Date, and Export.
///
/// The Collection menu renames, duplicates and deletes the collection the window shows (#1823), and
/// every delete — the menu's, and Manage Collections' right-click Delete and swipe — asks first
/// (`collectionDeleteConfirmation`). Composer v2 had left the window one delete, Manage Collections'
/// `.onDelete`, which on macOS 27.2 is a trackpad swipe and VoiceOver's Delete only (measured with a
/// scratch app): a mouse, a right-click, the menu bar and ⌫ reached none, and the swipe asked nothing.
///
/// Version history:
///   1.0 — Session 73: initial implementation replacing CollectionListView in the
///          Collections window scene; NavigationSplitView with inline editing.
///   1.1 — Session 74: two-line research note preview added to MacEntryRow beneath
///          volume title; caption2/tertiary styling; fixedSize for correct wrapping
///   1.2 — Session 89: manual entry deletion before collection delete (deleteRule .nullify)
///   1.3 — Session 130: drop outer ScrollView from CollectionDetailPane so the document
///          List fills available window height instead of being fixed to entry-count height
///   1.4 — Session 130: document header (from document_cache) shown in each row;
///          per-row delete button; multi-note support via selectedNoteIds; inline
///          Sort by Date control in Documents section header; toolbar tooltip improvements
///   1.5 — Session 2026-07-02: consumes appState.pendingCollectionSelection so an
///          open-with .fruscollection import lands on the imported collection
///   1.5 — Authoring Phase 1: header/date loading and Sort by Date moved to the shared
///          `CollectionEntryData` (behavior-identical; now also used by the iOS editor);
///          `.unrecognized` entries render as an inert row; import fileImporter narrowed
///          from `.data` to the declared `.fruscollection` UTI
///   1.6 — Authoring Phase 1 shell: Composition moved from a bounded popover to an inline
///          collapsed disclosure at the top of the entries List — inline as the scope asks,
///          but inside the scrolling region so expansion can never grow the fixed header
///          past the window (the constraint that forced the popover)
///   1.7 — Authoring Phase 2b: detail pane gains a toolbar-toggled side-by-side live
///          preview (`CollectionPreviewView`) to the right of the editor column
///   1.8 — Authoring Phase 3: toolbar "Add by Tag" replaced by "Add Documents…"
///          (`CollectionAddDocumentsSheet`: Search | Browse | Citations | Tags, ⇧⌘A);
///          added documents append at the end of the entry list in selection order;
///          `appendEntries` allows duplicates (A4) via the shared
///          `CollectionDocumentDiscovery.appendEntries`, with repeated documents
///          badged "Also in collection" on their rows
///   1.9 — Authoring Phase 4 (editor step): the entries List renders the derived outline
///          (rows indent by `CollectionOutline` depth; headings step typography, gain
///          collapse chevrons — view state only — and the section context menu with
///          rename / indent / outdent / delete-heading vs delete-section); dragging a
///          heading moves its whole section as one block via the shared
///          `CollectionOutline.applyingMove` engine; the fixed header gains compact
///          subtitle/author fields and a Front Matter disclosure (introduction rich text
///          + colophon toggle) joins Composition inside the scrolling list (respecting
///          the no-fixed-header-growth constraint), all live-autosaved
///   1.10 — Authoring Phase 4 review fix: `finishOutlineMutation` reindexes `sortOrder`
///          BEFORE `CollectionOutline.normalize` (matching iOS) — normalize linearizes
///          by `sortOrder`, so the previous order made the post-move normalization pass
///          a silent no-op and let orphan heading levels persist
///   1.11 — Authoring Phase 5 (excerpts): the structural add menu gains "Add Highlighted
///          Passages…" (`CollectionAddHighlightsSheet`); `.excerpt` entries render as
///          `CollectionExcerptRow` (inline trash; movable like prose); `MacEntryRow`'s
///          inspector gains the per-highlight "Insert as Excerpt" callback
///   1.12 — Authoring Phase 6 (generated apparatus): the structural add menu gains an
///          "Apparatus" submenu listing the five `CollectionGeneratedBlockType`s;
///          insertion honors the type's default position hint (front matter → before
///          the first entry, back matter → the end — fully movable afterwards);
///          `.generated` entries render as `CollectionGeneratedEntryRow` (inline trash;
///          movable like prose; no body-depth or inspector controls)
///   1.13 — Session 2026-07-04 (macOS UI audit B8): the per-entry inspector left its
///          modal sheet for a selection-driven trailing `.inspector` column on the
///          detail pane (each ⓘ opens/retargets/toggles it; deletions close it) —
///          coexisting with the live preview (inspector trailing-most) so override
///          edits show their effect in the preview instead of hiding it; document
///          rows (`MacEntryRow.onInspect`) and heading rows
///          (`CollectionHeadingRow.onInspect`) both route into the column. The
///          fixed-height header is untouched — the inspector is a sibling column,
///          not header content
///   1.14 — Session 2026-07-04 (macOS UI audit gaps 5 + A7): the window publishes
///          the "Collection" menu's focused-scene values — the root view publishes
///          `CollectionManagerCommandActions` (New Collection ⌥⌘N) and the detail
///          pane `CollectionDetailCommandActions` (Add Documents ⌘⇧A — the key
///          equivalent moved off the toolbar button so the menu is its single
///          owner — Add Section Heading, Add Note Block, Show Preview ⌥⌘P,
///          Export ⌘E); the outline List gains selection (A7): ↑/↓ traverse
///          entries, ↩ (and double-click on document rows) toggles the selected
///          entry's inspector column
///   1.15 — Session 2026-07-04 (UI audit A4): every entry row exposes Move Up /
///          Move Down as VoiceOver actions + context-menu items via the shared
///          `entryMoveControls`; `moveVisibleRowUp/Down` reuse the drag engine
///          (`moveVisibleRows`) in visible-row coordinates, so headings carry their
///          sections and collapsed sections are hopped whole
///   1.16 — Collections Manager M2 (D3): `MacEntryRow` became a pure report — its inline
///          note previews and multi-note picker (`noteMenu`) were removed in favor of the
///          shared read-only `entryStatusChips`; all per-document editing (body depth, note
///          selection) now lives in the trailing `CollectionEntryInspector` column, whose
///          "New Note…" opens the `InlineNoteCreateSheet` still hosted here at the pane
///          level via `noteCreateContext`
///   1.17 — 2026-09-23: #1358 — the collection picker's menu items, its label and the
///          Manage Collections rows print `Collection.documentCount`; all three counted every
///          entry, so a section heading or a prose block added one to the number
///   1.18 — 2026-09-23: #1359 — the detail pane's title goes through the iOS editor's
///          `CollectionEditorNaming.navigationTitle`: trimmed, and "Untitled Collection" localized
///   1.19 — 2026-09-24: #1359 review — the detail pane's name follow compares through the iOS
///          editor's `CollectionEditorNaming.fieldAgrees`, trimmed, instead of `!=`
///   1.20 — 2026-09-25: #1416 — the detail pane's outline follows entries another writer adds,
///          removes or moves (`CollectionEntriesModelSync`), so a document added from a document
///          window appears in the open pane, its preview and its export, and is seeded in the follow's
///          own order; appends and renumbering go through the iOS editor's `CollectionEntryOrdering`, so
///          an append no longer shares a position with one made in another window of the Mac; the
///          inline New Note sheet names its entry by id, since the outline can now change under it
///   1.21 — 2026-10-01 (MACCOL): the toolbar picker caps a long collection name at
///          `collectionNameMaxWidth`, and its counts and Manage Collections' rows' print grouped (#1446); the
///          ⚙ popover's Note rests capped in the shared editor's plain-text mode (#1449); and the detail pane
///          commits only the field the reader edits and follows every field another writer changes — the iOS
///          editor's `CollectionEditorCommit` and `FrontMatterModelSync` — where `saveMetadata()` wrote all seven
///          fields from stale copies on every edit (#1413's shape on the Mac)
///   1.22 — 2026-10-15: #1619 — a smart collection reads "Smart collection" where the picker's menu and
///          Manage Collections' rows printed its count of ignored entries, and a bolt where the picker's label
///          did; the detail pane's Contents opens with the picker's sentence, the toolbar's Add menu and the
///          Collection menu disable Add Documents, Add Section Heading, Add Note Block and Add Passages, and the
///          inspector offers no Insert as Excerpt (`SmartCollectionRule`); Add to Archives Visit… says why when the
///          search cannot run
///   1.23 — 2026-10-15: #1619 review — the ⚙ popover shows a smart collection's link with Unlink
///          (`SmartCollectionLinkRows`), whether or not its saved search can still be found: the window that refuses
///          a smart collection's hand-added entries had no way to unlink one
///   1.24 — 2026-10-16: #1619, decision 22 of the 2026-10-14 plan of record — a smart collection's Contents lists only
///          the entries it keeps (`CollectionOutline.contentsRows`), and its entries from before its link follow in a
///          section of their own under a dimmed heading, with Remove These Entries, which asks first
///          (`SmartCollectionEntriesFromBeforeLink`, the iOS editor's); its apparatus rows print no document count
///   1.25 — 2026-10-20: #1687, decision 70 of the 2026-10-14 plan of record — the ⚙ popover's Smart Collection section
///          offers Link to Saved Search… for a collection that is not linked (`SmartCollectionLinkButton`), which closes
///          the popover and opens the editor's picker on the pane (`LinkSavedSearchPicker`); on the Mac a collection
///          could be linked only while Add to Collection's New Collection created it
///   1.26 — 2026-10-25: #1791 — the window reads one copy of each note and saved search, however many are stored
///          under one id, so an entry's notes, the exports and Link to Saved Search… list each once
///   1.27 — 2026-10-27 (FRUS Explorer Light, S18b): Snapshot runs the saved search through FRUSCoreKit's
///          `SmartCollectionSnapshot.documentRefs`, at the same ceiling
///   1.28 — 2026-11-01: #1823 — the Collection menu gains Manage Collections…, Rename Collection…, Duplicate
///          Collection and Delete Collection…; Manage Collections' rows gain Rename and Delete in their right-click
///          menu, a Duplicate there selects the copy, every delete asks first, and a row's rename is trimmed and saved
///   1.29 — L58: the ⚙ popover's collection settings offer the Note on the Text where it would say something, its Add
///          putting the row at the end of the outline; the Apparatus menu lists it with the five blocks
///   1.30 — L44 (the design's §5.2, decision 153): the ⚙ popover opens on Collection settings' ten controls, each step
///          opening in place under its row (`CollectionSettingsSteps`), the colophon, the project stamp and the query log
///          step 2's (decision 170); a smart collection's outline offers Create Static Snapshot under its sentence, which
///          selects the snapshot (the design's §4.5); Snapshot runs the sequence the iOS list and editor run
///          (`SmartCollectionSnapshot.createFromLinkedSearch`); a block from the Apparatus menu goes where step 2's ticks
///          put it, the Note on the Text last
///   1.31 — L45 (the design's §5.3; J33, J34): *Show Parts*, a switch on the preview and in the View menu, kept on this
///          Mac (`collections.mac.showParts`); a click on a part selects its document's row, opens or turns the inspector
///          column to it and brings the part's control into view there (`CollectionInspectorReveal`), leaves keyboard
///          focus where the click was, and tells VoiceOver what was selected. A part of a document no row holds (a smart
///          collection's) selects nothing, and says so
///   1.32 — L47 (the design's candidates 2 and 9): a document's row offers **Same Settings for Others…** in its menu,
///          with the move items, and as a VoiceOver action; its sheet (`CollectionSameSettingsSheet`) hangs on the detail
///          pane. The ⚙ popover's step 1 holds *Your Templates* (`CollectionDocumentsStep`), and the New Collection
///          form's menu lists the saved templates (`CollectionDocumentsMenu`)
///   1.33 — L89 (#2136): a document opened from a row carries its heading and printed number, as its row shows them
///          (`CollectionEntryData.readerEntry(for:headers:numbers:)`), so its window's centre names the document as one
///          opened from Browse or Search does, where it read the row's title override, else the document's id
///   1.34 — L84 (#2131): a click on a part of the collection's own in the preview, a line of its title page or its
///          introduction, opens the ⚙ popover with the part's field in view (`point(atFrontMatter:)`,
///          `CollectionSettingsReveal`), with keyboard focus in it (`CollectionSettingsRevealFocus`,
///          `CollectionSettingsRevealEditor`), and tells VoiceOver what opened; the popover's three sections' headers
///          are `CollectionFrontMatterSection`'s
///   1.35 — L92 (the Mac sitting of 2026-12-03): the ⚙ popover's author line is labelled *Author line*, the active
///          project's name its prompt only, where the Form drew the name as the row's label (C1); the popover brings
///          the control the keyboard moves focus to into view (`CollectionSettingsFocusFollow`, C3); and a document's
///          row opens the reader from a book and history.state.gov from a globe, each named for VoiceOver by what it
///          opens (D3; answer 149)
///   1.36 — L96 (the owner's finding of R9c): the window presents the New Collection or Manage Collections sheet the
///          Collection menu asked for while it was closed or behind another (`pendingCollectionsWindowRequest`)
///   1.37 — L109 (L84's finding): the inspector column's **Done** closes the column (`onCloseColumn`), where its
///          `dismiss()` closed the whole Collections window
///   1.38 — L135 (#2220): with a collection open, the project banner is drawn inside the pane, above its columns
///          (`CollectionDetailPane.banner`), where above the view that carries `.inspector` it left a blank strip the
///          toolbar's height over the Contents label and the first row; and the banner spans the column
///   1.39 — L149: the live preview keeps a floor beside Contents (`previewMinWidth`), so the window stops narrowing
///          before the preview gives way with the inspector open
///   1.40 — L173 (the owner's answers 747 and 786): *Sort*'s two choices each say what they can do to the reader's
///          sections, the menu bar's Collection ▸ Sort by Date offers the same two, and a sort writes a line at the top
///          of Contents that says what it did, with *Undo* (`CollectionDateSort`)
///   1.41 — R14 (the owner's answer 885): the settings popover's name, subtitle and author line each hold their text
///          while the reader types (`HeldText`), as the iPhone's and iPad's do
///   1.42 — R14 (the owner's answer 887): Contents' rows are `CollectionContentsRows`, one view each with no tag, so a long
///          collection's list builds the rows it shows, where it built every row each time the pane drew
///   1.43 — L191 (#2426): with *Show Parts* on, a click on a section's heading or a note in the preview opens its row in
///          Contents for editing (`point(atRow:part:)`, `CollectionRowPointing`), and a click on a list the app makes, the
///          project's lines, the query log or the colophon opens the ⚙ popover on Apparatus, at the switch that prints it
///          (`point(atApparatus:)`)
///   1.44 — L192 (#2409): a letter typed in Collection settings no longer draws the detail pane (`CollectionDetailPane`'s own
///          comment says how), and what is typed there is saved once the reader pauses (`SaveAfterTyping`)
///   1.45 — 2026-12-31 (row L195, the owner's answer 1025): Manage Collections' rows and the Collection menu keep a collection's
///          documents as a working corpus (`savesAsWorkingCorpus(_:)`)
///   1.46 — 2026-12-31 (row L200): each row reads its entry from the copy of the outline it was listed from, so a row that has
///          gone can't read past the outline's end
struct MacCollectionManagerView: View {

    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Environment(\.openWindow) private var openWindow

    @Query(sort: \Collection.lastModified, order: .reverse) private var allCollections: [Collection]
    @Query(sort: \ResearchNote.lastModified, order: .reverse) private var allNoteCopies: [ResearchNote]
    @Query(sort: \UserTag.name) private var allTags: [UserTag]
    @Query(sort: \Project.name) private var allProjects: [Project]

    @State private var selectedId: UUID? = nil
    @State private var showNewCollection = false
    /// User override of the active-project filter, toggled from `projectFilterBanner`.
    ///
    /// Defaults to `true` (issue #213): the Collections window opens showing collections
    /// from *every* project, at parity with the iOS Collection Manager, and the user may
    /// narrow to the active project via the banner. Ephemeral `@State` — resets to the
    /// all-project default when the window is recreated.
    @State private var showAllCollections = Collection.managerDefaultShowAllCollections
    /// Drives the `.fruscollection` file importer.
    @State private var isImporting = false
    /// Non-nil to present an import-failure alert.
    @State private var importError: String? = nil
    /// Non-nil to present a smart-collection snapshot-failure alert.
    @State private var snapshotError: String? = nil
    /// Composer v2 (§B): the "Manage Collections…" sheet (rename / delete), reached from the toolbar
    /// collection picker.
    @State private var showManageCollections = false
    /// The collection Collection ▸ Rename Collection… renames; `nil` while its alert is closed (#1823).
    @State private var renaming: Collection? = nil
    /// The Rename alert's field, seeded with the collection's name as the alert opens.
    @State private var renameText = ""
    /// The collections Collection ▸ Delete Collection… is asking about; empty while it is not asking (#1823).
    @State private var pendingDeletion: [Collection] = []
    /// The collection Collection ▸ Save as Working Corpus… is asking about; `nil` while it is not asking (row L195).
    @State private var setToSave: WorkingCorpusSetRequest?
    /// The outline the pane starts from, read again when an entry changes and not each time this window is drawn, which it is
    /// at each letter typed in Collection settings (L192).
    @State private var firstOutline = KeptReading<[CollectionEntry]>()

    private var filteredCollections: [Collection] {
        Collection.visibleCollections(allCollections,
                                      activeProjectId: appState.activeProjectId,
                                      showAll: showAllCollections)
    }

    /// The `Project` named by `appState.activeProjectId`, resolved for `projectFilterBanner`.
    private var activeProject: Project? {
        guard let projectId = appState.activeProjectId else { return nil }
        return allProjects.first { $0.id == projectId }
    }

    /// Display name for `activeProject`, falling back to a localized placeholder.
    private var activeProjectDisplayName: String {
        guard let project = activeProject, !project.name.isEmpty else {
            return String(localized: "collections.filterBanner.untitledProject",
                          defaultValue: "Untitled Project")
        }
        return project.name
    }

    /// Count of collections hidden when scoped to the active project — drives whether the
    /// banner offers "Show All" and the wording of the scoped-state message.
    private var hiddenCollectionCount: Int {
        guard let projectId = appState.activeProjectId else { return 0 }
        return allCollections.filter { !$0.projectIds.contains(projectId) }.count
    }

    /// What the project banner says (L192), which the pane compares to know whether to draw it again.
    struct ProjectFilter: Equatable, Sendable {
        /// The active project's name.
        let projectName: String
        /// Whether the window lists every project's collections.
        let showsAll: Bool
        /// The collections left out where it doesn't.
        let hidden: Int
    }

    /// What ``projectFilterBanner`` says, or `nil` with no active project, when there is no banner.
    private var projectFilter: ProjectFilter? {
        guard appState.activeProjectId != nil else { return nil }
        return ProjectFilter(projectName: activeProjectDisplayName, showsAll: showAllCollections,
                             hidden: hiddenCollectionCount)
    }

    private var selectedCollection: Collection? {
        allCollections.first { $0.id == selectedId }
    }

    /// The display name for a collection: trimmed, and "Untitled Collection" for an untitled one — what every list
    /// row reads (#1464).
    private func collectionDisplayName(_ c: Collection) -> String {
        CollectionEditorNaming.listName(savedName: c.name)
    }

    /// The widest the toolbar picker draws the collection's name, in points; a longer name is cut at the tail and the
    /// picker's menu still lists it whole (#1446).
    ///
    /// The toolbar gives each item its content's own width, so the picker grew with the name, point for point, and a
    /// long name pushed Add, Sort, Collection settings, Export and the inspector toggle behind the overflow chevron. The
    /// Archives Visits window had the same defect and measured this cap (#1378). Measured in this window too (MACCOL
    /// review round 1, macOS 27: a scratch copy of the app reading `NSToolbar.visibleItems` as it widened the window
    /// 2 pt at a time): with the 77-character name #1378 used, every item shows from 1,080 pt uncapped and 828 pt capped,
    /// and from 1,102 and 854 pt with a 1,234-document count; uncapped, below 884 pt the picker itself went behind the
    /// chevron. A 13- or 33-character name, under the cap, fits from 656 or 790 pt either way. The window opens at 1,180.
    static let collectionNameMaxWidth: CGFloat = 260

    /// The narrowest the live preview is drawn beside Contents (L149). Without a floor the preview was the column that
    /// gave way when the window narrowed with the Document inspector open: at the window's narrowest, 829 points, it
    /// was 68 points wide, with *Render All* squeezed to 10 and the notice beside it to 2 (L149's walk, read from the
    /// window's accessibility frames). At 263 points, the owner's floor (answer 630), the notice keeps to two lines,
    /// *Render All* keeps its name, the collection's own paragraphs hold about 26 characters a line and the boxed
    /// contents list about 20; at 239 the notice takes three lines and the list about 17 (L149's measure, in the web
    /// view). The window's minimum grows to keep the floor: with the inspector open at its 420 and Contents at its
    /// 340, it's 1,024 points, which fits a 13-inch MacBook Air at its largest text setting, where 280 made it 1,041.
    static let previewMinWidth: CGFloat = 263

    /// Composer v2 (§B): the toolbar collection PICKER — the everyday switcher that replaces the
    /// permanent sidebar. Its label shows the current collection + document count; the menu body is
    /// an inline Picker of collections (a ✓ marks the current) plus New / Import / Manage actions.
    private var collectionPickerMenu: some View {
        Menu {
            Picker(selection: $selectedId) {
                ForEach(filteredCollections) { c in
                    // #1619: a smart collection's count is of entries everything it produces ignores.
                    let contents = c.savedSearchId == nil ? c.documentCount.formatted() : SmartCollectionRule.listLabel
                    Text(verbatim: "\(collectionDisplayName(c))  ·  \(contents)")
                        .tag(Optional(c.id))
                }
            } label: { EmptyView() }
            .pickerStyle(.inline)

            Divider()
            Button { showNewCollection = true } label: {
                Label(String(localized: "collections.picker.new", defaultValue: "New Collection…"),
                      systemImage: "plus")
            }
            Button { isImporting = true } label: {
                Label(String(localized: "collections.toolbar.import", defaultValue: "Import Collection…"),
                      systemImage: "square.and.arrow.down")
            }
            Button { showManageCollections = true } label: {
                Label(String(localized: "collections.picker.manage", defaultValue: "Manage Collections…"),
                      systemImage: "list.bullet")
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "line.3.horizontal")
                Text(selectedCollection.map(collectionDisplayName)
                     ?? String(localized: "collections.picker.title", defaultValue: "Collections"))
                    .fontWeight(.semibold)
                    // One line, cut at the tail (#1446). The maximum width is what does the cutting: a toolbar
                    // item is as wide as its content wants, so a line limit alone leaves a long name whole.
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: Self.collectionNameMaxWidth, alignment: .leading)
                if let c = selectedCollection {
                    if c.savedSearchId == nil {
                        Text(verbatim: c.documentCount.formatted())
                            .foregroundStyle(.secondary)
                    } else {
                        // #1619: a bolt rather than the words, so the toolbar keeps the width
                        // `collectionNameMaxWidth` was measured at.
                        Image(systemName: "bolt.fill")
                            .foregroundStyle(.secondary)
                            .accessibilityLabel(SmartCollectionRule.listLabel)
                    }
                }
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // #213 project-scope banner, rehomed from the removed sidebar (Composer v2 §B) — a slim
            // strip above the detail so the all-projects default and "Scope to project" survive.
            // With a collection open it is drawn INSIDE the pane, above its columns (#2220, L135): drawn
            // here, above the view that carries `.inspector`, it left that view laid out as though it began
            // under the toolbar, so while the inspector was closed a blank strip the toolbar's height covered
            // the Contents label and the top of the first row, and the banner's gray rose under the toolbar.
            if let c = selectedCollection {
                CollectionDetailPane(collection: c,
                                     firstOutline: firstOutline.value(of: [c]) { CollectionEntryOrdering.modelOrder(of: c) },
                                     allNotes: allNotes, allTags: allTags,
                                     banner: projectFilterBanner, bannerSays: projectFilter,
                                     onSnapshot: { smart in Task { await snapshotSmartCollection(smart) } })
                    // L192: this window is drawn again at each letter typed in Collection settings, and the pane isn't.
                    .equatable()
                    .id(c.id)
            } else {
                // No collection, no inspector: the banner sits under the toolbar as it should.
                projectFilterBanner
                ContentUnavailableView {
                    // Its own key: `collections.empty.title` means "you have no collections" in
                    // CollectionListView. This is the detail pane with nothing selected — the
                    // opposite situation, and it was sharing that key.
                    Label(String(localized: "collections.noSelection.title",
                                 defaultValue: "No Collection Selected"),
                          systemImage: "folder.badge.person.crop")
                } description: {
                    Text(String(localized: "collections.empty.description.picker",
                                defaultValue: "Choose a collection from the picker in the toolbar, or create a new one."))
                } actions: {
                    Button(String(localized: "collections.new.button", defaultValue: "New Collection")) {
                        showNewCollection = true
                    }
                    .buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .sheet(isPresented: $showNewCollection) {
            NewCollectionSheet { id in selectedId = id }
                .environment(appState)
        }
        // Composer v2 (§B): the "Manage Collections…" sheet — rename / delete, keeping the current
        // sort. Reached from the toolbar collection picker (which replaces the sidebar's management
        // role in Step 3).
        .sheet(isPresented: $showManageCollections) {
            MacManageCollectionsSheet(
                collections: filteredCollections,
                selectedId: $selectedId,
                onWordCloud: {
                    appState.openWordCloud(.collection(id: $0.id), from: nil)   // #338: macOS singleton window
                    // The Collections manager has no document-host provenance — clear the word
                    // cloud's binding so a spawned document open resolves via the D3 recency
                    // fallback, not a stale host.
                    appState.bindTool(.wordCloud, to: nil)
                    openWindow.fronting(id: "frus.wordcloud")            // #334: open directly, not via MainWindowView's observer
                },
                onSnapshot: { c in Task { await snapshotSmartCollection(c) } }
            )
            .environment(appState)
        }
        // Composer v2 (§B): the toolbar collection PICKER — the everyday switcher. Coexists with the
        // sidebar until Step 3 removes it; both write `selectedId`.
        .toolbar {
            ToolbarItem(placement: .navigation) {
                collectionPickerMenu
            }
        }
        .fileImporter(isPresented: $isImporting,
                      allowedContentTypes: [.fruscollection],
                      allowsMultipleSelection: false) { result in
            importCollection(from: result)
        }
        .alert(String(localized: "collections.import.error.title",
                      defaultValue: "Couldn’t Import Collection"),
               isPresented: Binding(get: { importError != nil },
                                    set: { if !$0 { importError = nil } })) {
            Button(String(localized: "collections.import.error.ok", defaultValue: "OK"),
                   role: .cancel) { importError = nil }
        } message: {
            Text(importError ?? "")
        }
        .alert(String(localized: "collection.snapshot.error.title",
                      defaultValue: "Couldn’t Create Snapshot"),
               isPresented: Binding(get: { snapshotError != nil },
                                    set: { if !$0 { snapshotError = nil } })) {
            Button(String(localized: "collections.import.error.ok", defaultValue: "OK"),
                   role: .cancel) { snapshotError = nil }
        } message: {
            Text(snapshotError ?? "")
        }
        // Select a collection handed off from another surface — today the open-with
        // `.fruscollection` import in FRUSExplorerApp, which sets the hand-off right
        // before opening this window. `.task` consumes a hand-off already pending when
        // the window is freshly created by that `openWindow(id:)`; `.onChange` consumes
        // one arriving while the window is already open. Consume-and-clear, mirroring
        // the `pendingSearch` pattern, so each hand-off fires once.
        //
        // L96: the same two for the sheet the Collection menu's New Collection… or Manage
        // Collections… asked for while this window was closed or behind another.
        .task {
            consumePendingCollectionSelection()
            consumePendingCollectionsWindowRequest()
        }
        .onChange(of: appState.pendingCollectionSelection) { _, id in
            if id != nil { consumePendingCollectionSelection() }
        }
        .onChange(of: appState.pendingCollectionsWindowRequest) { _, request in
            if request != nil { consumePendingCollectionsWindowRequest() }
        }
        // #1823: the Collection menu's Rename Collection… and Delete Collection… present here, and since row L195 its Save as
        // Working Corpus….
        .savesAsWorkingCorpus($setToSave)
        .collectionRenameAlert($renaming, name: $renameText)
        .collectionDeleteConfirmation(
            isPresented: Binding(get: { !pendingDeletion.isEmpty }, set: { if !$0 { pendingDeletion = [] } }),
            deleting: pendingDeletion
        ) { doomed in
            delete(doomed)
        }
        // "Collection" menu wiring (UI audit gap 5): New Collection is published
        // from the window root — it must work while nothing is selected — and is
        // therefore available whenever this window is key. The selection-dependent
        // authoring items are published separately by CollectionDetailPane; the
        // collection's own Rename / Duplicate / Delete (#1823) are published here,
        // where the selection and its dialogs live. Optional-typed so the Equatable
        // focusedSceneValue overload is selected.
        .focusedSceneValue(\.collectionManagerCommands, managerCommands as CollectionManagerCommandActions?)
    }

    /// The Collection menu's actions on the window's collections (#1823).
    ///
    /// While one of the window's sheets or dialogs is up, `canPresent` is `false` and no collection is named: a sheet or
    /// dialog the menu presented from here would wait behind the open one (one sheet per presenter), and Manage
    /// Collections renames and deletes from inside itself.
    private var managerCommands: CollectionManagerCommandActions {
        let isPresenting = showNewCollection || showManageCollections || isImporting
            || renaming != nil || !pendingDeletion.isEmpty || setToSave != nil
        return CollectionManagerCommandActions(
            canPresent: !isPresenting,
            selectedCollectionId: isPresenting ? nil : selectedCollection?.id,
            canSaveAsWorkingCorpus: !isPresenting && selectedCollection?.hasDocumentsForAWorkingCorpus == true,
            newCollection: { showNewCollection = true },
            manageCollections: { showManageCollections = true },
            renameCollection: {
                guard let c = selectedCollection else { return }
                renameText = c.name
                renaming = c
            },
            duplicateCollection: {
                guard let c = selectedCollection else { return }
                let copy = c.duplicate(in: modelContext)
                try? modelContext.save()
                selectedId = copy.id
            },
            saveAsWorkingCorpus: {
                guard let c = selectedCollection else { return }
                setToSave = WorkingCorpusSetRequest(set: .collection(c))
            },
            deleteCollection: {
                guard let c = selectedCollection else { return }
                pendingDeletion = [c]
            })
    }

    /// Deletes `doomed`, which the reader has just confirmed from the Collection menu, clearing the selection when it
    /// was among them.
    private func delete(_ doomed: [Collection]) {
        pendingDeletion = []
        if doomed.contains(where: { $0.id == selectedId }) { selectedId = nil }
        CollectionDeletion.delete(doomed, in: modelContext)
    }

    /// Applies a `pendingCollectionSelection` hand-off to the sidebar selection, then
    /// clears it so it fires once.
    private func consumePendingCollectionSelection() {
        guard let id = appState.pendingCollectionSelection else { return }
        appState.pendingCollectionSelection = nil
        selectedId = id
    }

    /// Presents the sheet a `pendingCollectionsWindowRequest` asks for, then clears it so it fires once (L96).
    ///
    /// A request that comes while one of this window's own sheets or dialogs is up is dropped rather than queued: a
    /// second sheet would wait behind the first, and the window comes forward showing the one that is up.
    private func consumePendingCollectionsWindowRequest() {
        guard let request = appState.pendingCollectionsWindowRequest else { return }
        appState.pendingCollectionsWindowRequest = nil
        guard managerCommands.canPresent else { return }
        switch request {
        case .newCollection: showNewCollection = true
        case .manageCollections: showManageCollections = true
        }
    }

    /// Resolves a smart collection's saved search now and materializes the results into a new
    /// static collection (D8), then selects it. Non-destructive: the smart collection is untouched.
    private func snapshotSmartCollection(_ collection: Collection) async {
        do {
            selectedId = try await SmartCollectionSnapshot.createFromLinkedSearch(of: collection, appState: appState,
                                                                                in: modelContext).id
        } catch {
            snapshotError = SmartCollectionSnapshot.sentence(for: error)
        }
    }

    /// Imports a user-picked `.fruscollection` file, then selects the reconstructed collection.
    private func importCollection(from result: Result<[URL], Error>) {
        switch result {
        case .failure(let error):
            importError = CollectionImportError.sentence(for: error)
        case .success(let urls):
            guard let url = urls.first else { return }
            do {
                // Row L198: all of it, or nothing.
                let imported = try modelContext.addingAllOrNothing {
                    let imported = try NativeCollectionSerializer.importCollection(from: url, into: modelContext)
                    // Scope the import to the active project (as new collections are) so it isn't
                    // hidden by the sidebar's active-project filter; imported files carry no projectIds.
                    if let pid = appState.activeProjectId { imported.projectIds = [pid] }
                    return imported
                } save: {
                    try modelContext.save()
                }
                // The notes it brought are searchable at once, not at the next launch.
                if let pipeline = appState.indexingPipeline {
                    let context = modelContext
                    Task {
                        await NativeCollectionSerializer.indexImportedNotes(of: imported, in: context,
                                                                            pipeline: pipeline)
                    }
                }
                selectedId = imported.id
            } catch {
                importError = CollectionImportError.sentence(for: error)
            }
        }
    }

    // MARK: - Project scope banner (rehomed from the removed sidebar, Composer v2 §B)

    /// Informs the user when the window is scoped to the active project and lets them
    /// override that scoping (and back again) — the macOS parity of the iOS
    /// `CollectionListView.projectFilterBanner`. Hidden when there is no active project.
    ///
    /// It's drawn from ``projectFilter`` alone, since the pane that holds it is drawn again only when that changes (L192).
    @ViewBuilder
    private var projectFilterBanner: some View {
        if let filter = projectFilter {
            HStack(spacing: 8) {
                Image(systemName: filter.showsAll ? "tray.full" : "line.3.horizontal.decrease.circle")
                    .foregroundStyle(.secondary)
                    .imageScale(.small)

                if filter.showsAll {
                    // The banner's sentences are the kit's, shared with iPhone and iPad (row Copy-6m).
                    Text(CollectionScreenCopy.filterBannerShowingAll(projectName: filter.projectName))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 8)
                    Button(String(localized: "collections.filterBanner.scopeToProject",
                                  defaultValue: "Scope to “\(filter.projectName)”")) {
                        showAllCollections = false
                    }
                    .font(.caption)
                } else {
                    Text(CollectionScreenCopy.filterBannerFiltered(projectName: filter.projectName, hidden: filter.hidden))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if filter.hidden > 0 {
                        Spacer(minLength: 8)
                        Button(String(localized: "collections.filterBanner.showAll",
                                      defaultValue: "Show All")) {
                            showAllCollections = true
                        }
                        .font(.caption)
                    }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            // The column's width, before the gray: with no Show All after the words (nothing hidden), the
            // banner was only as wide as its words, a gray patch centred over the pane (#2220).
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.secondary.opacity(0.1))
        }
    }

}

// MARK: - NewCollectionSheet

private struct NewCollectionSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    let onCreated: (UUID) -> Void

    @State private var name = ""

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("New Collection").font(.headline)
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 12)

            Divider()

            Form {
                Section("Name") {
                    TextField("Collection Name", text: $name)
                        .onSubmit { createAndDismiss() }
                }
            }
            .formStyle(.grouped)

            Divider()

            HStack {
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Button("Create") { createAndDismiss() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
        }
        .frame(minWidth: 360, minHeight: 150)
    }

    private func createAndDismiss() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let c = Collection(name: trimmed)
        // L43 (decisions 159 and 160): a new collection opens on the volume's heading, in the style chosen in
        // Settings ▸ Display.
        c.applyNewCollectionDefaults(citationStyle: .current)
        if let pid = appState.activeProjectId { c.projectIds = [pid] }
        modelContext.insert(c)
        try? modelContext.save()
        onCreated(c.id)
        dismiss()
    }
}

// MARK: - MacManageCollectionsSheet (Composer v2 §B)

/// The "Manage Collections…" sheet reached from the toolbar collection picker and the Collection menu — the full list
/// of collections with inline rename, duplicate and delete (keeping the current sort; no manual reorder). Takes over the
/// permanent sidebar's management role.
///
/// Every delete asks first (#1823): the right-click menu's Delete and the list's swipe (`.onDelete`, which on a Mac is a
/// trackpad swipe and VoiceOver's Delete) arm the same `collectionDeleteConfirmation`. Composer v2 rehomed the sidebar's
/// Word Cloud and Create Static Snapshot here and not its Delete Collection, so the swipe, which asked nothing, was the
/// window's only delete. The dialog hangs on the sheet: on the Mac it is window-modal, with no source to point at.
///
/// A row's right-click menu opens with Export…, which opens the export sheet for that collection over this one
/// (`CollectionListExportSheet`, L35), and VoiceOver offers the menu's items as the row's actions (#2006).
///
/// Version history:
///   1.0 — Composer v2 Phase 3: initial implementation
///   1.1 — #1823: Rename, Duplicate and Delete in a row's right-click menu; Duplicate selects the copy; deletes ask first
///   1.2 — L35: Export… first in a row's menu, the quick export of decision 156; the menu's items are the row's
///          VoiceOver actions too (#2006)
///   1.3 — 2026-12-31 (row L195): Save as Working Corpus… in a row's menu
private struct MacManageCollectionsSheet: View {
    /// The collections to manage (already project-filtered by the caller).
    let collections: [Collection]
    /// The manager's current selection, cleared if the selected collection is deleted here.
    @Binding var selectedId: UUID?
    /// Opens a word cloud for a collection (rehomed from the removed sidebar context menu).
    let onWordCloud: (Collection) -> Void
    /// Snapshots a smart collection into a static one (rehomed from the removed sidebar).
    let onSnapshot: (Collection) -> Void
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    /// The app's state, which the export sheet resolves through.
    @Environment(AppState.self) private var appState

    /// The collections the sheet is asking whether to delete; empty while it is not asking (#1823).
    @State private var deleting: [Collection] = []
    /// The collection a row's Export… is exporting; `nil` while the export sheet is closed (L35).
    @State private var exporting: Collection? = nil
    /// The collection that its row's menu asked to keep as a working corpus (row L195).
    @State private var setToSave: WorkingCorpusSetRequest?
    /// Saves a new name once the reader pauses, or as the sheet closes (L192): a save at each letter drew the window behind
    /// the sheet again.
    @State private var typing = SaveAfterTyping()

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(String(localized: "collections.manage.title", defaultValue: "Manage Collections"))
                    .font(.headline)
                Spacer()
                Button(String(localized: "common.done", defaultValue: "Done")) { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
            .padding(20)
            Divider()
            if collections.isEmpty {
                ContentUnavailableView {
                    Label(String(localized: "collections.manage.empty", defaultValue: "No Collections"),
                          systemImage: "tray")
                }
                .frame(maxHeight: .infinity)
            } else {
                List {
                    ForEach(collections) { c in
                        ManageCollectionRow(
                            collection: c,
                            typing: typing,
                            onExport: { exporting = c },
                            onDuplicate: { duplicate(c) },
                            onWordCloud: { onWordCloud(c) },
                            onSaveAsWorkingCorpus: { setToSave = WorkingCorpusSetRequest(set: .collection(c)) },
                            onSnapshot: c.savedSearchId != nil ? { onSnapshot(c) } : nil,
                            onDelete: { deleting = [c] })
                    }
                    // A trackpad swipe and VoiceOver's Delete: asks, like the right-click menu's Delete (#1823).
                    .onDelete { offsets in
                        deleting = offsets.map { collections[$0] }
                    }
                }.measuresLastRows()
            }
        }
        .frame(minWidth: 440, minHeight: 420)
        .modifier(SavesTypingAtOnce(typing: typing))
        .savesAsWorkingCorpus($setToSave)
        // L35: a row's Export… opens the export sheet over this one; one sheet presents from here at a time.
        .sheet(item: $exporting) { collection in
            CollectionListExportSheet(collection: collection)
                .environment(appState)
        }
        .collectionDeleteConfirmation(
            isPresented: Binding(get: { !deleting.isEmpty }, set: { if !$0 { deleting = [] } }),
            deleting: deleting
        ) { doomed in
            delete(doomed)
        }
    }

    /// Duplicates `collection` (`Collection.duplicate(in:)`) and selects the copy, as the Archives Visits sheet does.
    private func duplicate(_ collection: Collection) {
        let copy = collection.duplicate(in: modelContext)
        try? modelContext.save()
        selectedId = copy.id
    }

    /// Deletes `doomed`, which the reader has just confirmed, clearing the manager's selection when it was among them.
    private func delete(_ doomed: [Collection]) {
        deleting = []
        if doomed.contains(where: { $0.id == selectedId }) { selectedId = nil }
        CollectionDeletion.delete(doomed, in: modelContext)
    }
}

/// One editable row in the Manage Collections sheet: an inline rename field + the document count, with Export…, Rename,
/// Duplicate, Word Cloud, Create Static Snapshot (a smart collection's) and Delete in its right-click menu, which are its
/// VoiceOver actions too (L35, #2006).
///
/// The field commits as the reader types, through the editor's `CollectionEditorCommit.name` — trimmed, and only when
/// the name changes — and saves once they pause (#1823, L192); it was bound to `name` itself, which wrote the field
/// untrimmed and left the save to autosave. It follows a rename made elsewhere, as the detail pane's Name does.
private struct ManageCollectionRow: View {
    /// The collection the row manages.
    let collection: Collection
    /// Saves the name the reader types (L192).
    let typing: SaveAfterTyping
    @Environment(\.modelContext) private var modelContext
    /// Opens the export sheet for this collection (L35).
    let onExport: () -> Void
    /// Duplicates this collection and selects the copy.
    let onDuplicate: () -> Void
    /// Opens a word cloud for this collection (rehomed from the removed sidebar context menu).
    let onWordCloud: () -> Void
    /// Asks whether to keep this collection's documents as a working corpus (row L195).
    let onSaveAsWorkingCorpus: () -> Void
    /// Snapshots this smart collection into a static one; `nil` for a non-smart collection.
    let onSnapshot: (() -> Void)?
    /// Asks whether to delete this collection.
    let onDelete: () -> Void

    /// The rename field's text, seeded from the collection's name.
    @State private var draftName = ""
    /// Whether the rename field has focus — the right-click menu's Rename gives it focus.
    @FocusState private var isNameFocused: Bool

    var body: some View {
        HStack {
            TextField(String(localized: "collection.untitled.name", defaultValue: "Untitled Collection"),
                      text: Binding(get: { draftName }, set: { newValue in
                          draftName = newValue
                          if CollectionEditorCommit.name(newValue, to: collection) { typing.save(modelContext) }
                      }))
                .textFieldStyle(.plain)
                .focused($isNameFocused)
            Spacer()
            // #1619: a smart collection's count is of entries everything it produces ignores.
            if collection.savedSearchId == nil {
                Text(verbatim: collection.documentCount.formatted())
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Label(SmartCollectionRule.listLabel, systemImage: "bolt.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
        .task(id: collection.id) { draftName = collection.name }
        .onChange(of: collection.name) { _, saved in
            if !CollectionEditorNaming.fieldAgrees(draftName, withSavedName: saved) { draftName = saved }
        }
        .contextMenu { rowActions(forVoiceOver: false) }
        // The right-click menu is the row's VoiceOver actions too, from the one builder (#2006).
        .accessibilityActions { rowActions(forVoiceOver: true) }
    }

    /// The row's menu, and its VoiceOver actions: Export… first, the quick export (L35, decision 156), then Rename and
    /// Duplicate, Word Cloud, Save as Working Corpus… (row L195) and a smart collection's Create Static Snapshot, and Delete,
    /// which asks first.
    ///
    /// - Parameter forVoiceOver: Whether these are VoiceOver's actions rather than the menu: then with no dividers, and
    ///   without Delete, which VoiceOver already offers through the list's `.onDelete` (#1823).
    @ViewBuilder
    private func rowActions(forVoiceOver: Bool) -> some View {
        let separated = !forVoiceOver
        Button(action: onExport) {
            Label(String(localized: "collection.toolbar.export", defaultValue: "Export…"),
                  systemImage: "square.and.arrow.up")
        }
        if separated { Divider() }
        Button {
            isNameFocused = true
        } label: {
            Label(String(localized: "common.rename", defaultValue: "Rename"), systemImage: "pencil")
        }
        Button(action: onDuplicate) {
            Label(String(localized: "collection.duplicate.action", defaultValue: "Duplicate"),
                  systemImage: "plus.square.on.square")
        }
        if separated { Divider() }
        Button(action: onWordCloud) {
            Label { Text(String(localized: "collection.wordCloud", defaultValue: "Word Cloud")) }
                icon: { Image(systemName: WordCloudGlyph.symbol) }
        }
        SaveAsWorkingCorpusButton(isEnabled: collection.hasDocumentsForAWorkingCorpus, action: onSaveAsWorkingCorpus)
        if let onSnapshot {
            Button(action: onSnapshot) {
                Label(String(localized: "collection.snapshot.action",
                             defaultValue: "Create Static Snapshot"),
                      systemImage: "camera")
            }
        }
        if !forVoiceOver {
            Divider()
            Button(role: .destructive, action: onDelete) {
                Label(CollectionDeletion.action, systemImage: "trash")
            }
        }
    }
}

// MARK: - CollectionDetailPane

/// Detail pane that lets the user edit a single selected collection.
///
/// **A letter typed in Collection settings doesn't draw it** (L192, #2409). It drew two or three times for each, and each
/// time sorted the collection's entries, read every one for the preview and built the toolbar and the rows on the screen, so
/// a quick typist got ahead of it in a collection of 307 documents. Four things keep it still:
/// 1. What the reader types is held in ``CollectionPaneTexts``, which the pane's body only hands on. The fields, the window's
///    title and what follows another writer read it in views of their own (``DrawnApart``, ``CollectionPaneTitle``,
///    ``CollectionPaneFollow``). A binding to one of the texts reads the text as it's made, so the body makes none either.
/// 2. It holds no `@Query`. SwiftData draws the view that holds one again at every change to any model. The author line's
///    prompt and the saved searches are read by views of their own too.
/// 3. It's compared before it's drawn. The window above it holds queries, so the window is drawn at each letter, and hands
///    the pane new closures each time (``CollectionPaneInputs``). It makes a new pane each time too, so the outline the pane
///    starts from is read by the window and kept (`firstOutline`).
/// 4. What the reader types is saved once they pause (``SaveAfterTyping``). A save draws every view that has read a model.
///
/// An entry that iCloud brings, or another window changes, draws it as before: its body reads the entries.
private struct CollectionDetailPane<Banner: View>: View {

    let collection: Collection
    let allNotes: [ResearchNote]
    let allTags: [UserTag]
    /// The window's project-scope banner, drawn above the pane's columns, inside the view that carries `.inspector`
    /// (#2220, L135): drawn above that view, it left a blank strip over the Contents label while the inspector was closed.
    let banner: Banner
    /// What the window hands the pane, compared before the pane is drawn again (L192).
    private let inputs: CollectionPaneInputs

    @Environment(AppState.self) private var appState
    /// #755: opens a collection entry in the reader, minting a window when no host is live.
    @Environment(\.openWindow) private var openWindow
    @Environment(\.modelContext) private var modelContext

    /// The pane's copies of the collection's own texts, live-autosaved from the ⚙ popover's fields: its name, its note, and
    /// the title page's subtitle and author line (placeholder = active Project name). The body never reads them (L192).
    @State private var texts: CollectionPaneTexts
    /// Saves what the reader types in the popover once they pause (L192).
    @State private var typing = SaveAfterTyping()
    @State private var sortedEntries: [CollectionEntry]
    /// The last *Sort by Date*, for as long as the outline is the order it left (`CollectionDateSortFollow`): the line at
    /// the top of the list says what it did and holds its *Undo* (L173). It goes with the pane when another collection
    /// is chosen.
    @State private var dateSort: CollectionDateSort?
    /// Front matter: whether exports end with the colophon (default off).
    @State private var includeColophon: Bool
    /// Front matter: whether exports stamp the active project on the title page (#377 Phase 4, default off).
    @State private var includeProjectProvenance: Bool
    /// Front matter: whether exports append the project's query log as a method appendix
    /// (M-2, default off). This pane is a **parallel** implementation of
    /// `CollectionEditorView.frontMatterRows`; #617 added the toggle there and not here, so the
    /// macOS Collections window — the surface a Mac user actually reaches at ⌘⇧K — had no way to
    /// turn it on. `CollectionExportToggleParityTests` now fails if the two lists diverge again.
    @State private var includeMethodAppendix: Bool
    /// Headings whose sections are collapsed in the outline — VIEW STATE only (Phase 4):
    /// never persisted, never synced; keyed by entry id so it survives moves.
    @State private var collapsedHeadingIds: Set<UUID> = []
    @State private var showAddDocuments = false
    /// A transient "Added N documents" confirmation toast after the Add Documents sheet commits (5).
    @State private var addDocumentsToast: String?
    /// Presents the bulk "Add Highlighted Passages" sheet (Authoring Phase 5).
    @State private var showAddHighlights = false
    @State private var showExport = false
    /// #830 / Phase 3: the Add-to-Archive-Visit picker for this collection. This pane is
    /// where macOS actually edits a collection, so the control and the presenter both live here.
    @State private var planPickerRequest: PlanPickerRequest?
    /// Why Add to Archives Visit… could not resolve this smart collection's search, while its alert shows (#1619).
    @State private var addToVisitError: String?
    /// Composer v2 (§B): the ⚙ Collection settings popover — the metadata / front-matter /
    /// composition surface that replaces the fixed header + inline Composition/Front-Matter
    /// disclosures (which are gone).
    @State private var showCollectionSettingsPopover = false
    /// The Link to Saved Search picker (`LinkSavedSearchPicker`, #1687), presented on this pane once the ⚙ popover whose
    /// Link to Saved Search… asked for it has closed.
    @State private var showLinkSavedSearch = false
    /// Set by the ⚙ popover's Link to Saved Search…, which closes the popover; the popover's going presents the picker
    /// (#1687). The pane presents it, not the popover, and only once the popover has gone, so the sheet opens on the
    /// window rather than on the popover, as the pane's other sheets do.
    @State private var opensLinkPickerOnClose = false
    /// Live preview pane visibility. Defaults **on** so the manager opens with the live
    /// "exactly what exports" preview beside the outline (Composer redesign 4 — the 4-pane
    /// intent), and persists the researcher's toolbar/Collection-menu toggle across sessions.
    @AppStorage("collections.mac.showPreview") private var showPreview = true
    /// *Show Parts* (L45; the design's §5.3): whether the preview outlines and names each part of a document, so that
    /// a click on one selects its row and brings its control into view in the inspector column. Off until the reader
    /// turns it on, from the switch at the preview's foot or the View menu, and kept on this Mac, as the preview's
    /// own visibility is: a way of looking at the page, not a setting of the collection's.
    @AppStorage("collections.mac.showParts") private var showParts = false
    /// The part a click on the preview last pointed at, whose control the inspector column brings into view (L45).
    @State private var inspectorReveal: CollectionInspectorReveal?
    /// The part of the collection's own a click on the preview last pointed at, whose field the ⚙ popover brings into
    /// view as it opens (L84); `nil` when the popover is opened from its button or the Collection menu.
    @State private var settingsReveal: CollectionSettingsReveal?
    /// The heading's or the note's row that a click on the preview last pointed at (L191), which Contents brings into view
    /// and opens for editing; let go of a second later.
    @State private var rowPointing = CollectionRowPointing()
    /// The id of the entry shown in the trailing inspector column (UI audit B8), or
    /// `nil` when the column is closed. Selection-driven: each row's ⓘ sets it (a
    /// second click on the same row's ⓘ closes the column), so clicking another ⓘ
    /// retargets the open inspector. View state only — never persisted.
    @State private var inspectedEntryId: UUID? = nil
    /// The outline row selected in the entries List (UI audit A7): gives the list
    /// native ↑/↓ keyboard traversal, and ↩ toggles the selected entry's inspector.
    /// Distinct from `inspectedEntryId` — selection moves freely without opening
    /// the inspector column. View state only — never persisted.
    @State private var selectedEntryId: UUID? = nil
    /// A row's deletion waiting on its dialog, for a row that holds the reader's work (L19, MAC-2).
    @State private var pendingEntryDeletion: PendingEntryDeletion?
    /// The preview's "Render All" cap lift, hoisted here so hiding/showing the pane
    /// doesn't reset it (one detail-pane session = one lift).
    @State private var previewRenderAll = false
    /// The preview's place and chosen row (L36), hoisted with `previewRenderAll` so the pane keeps them.
    @State private var previewPlace = CollectionPreviewPlace()
    @State private var noteCreateContext: NoteCreateContext? = nil
    /// *Same settings as…*'s source while its sheet is open (L47), with the rows' names carried in the item.
    @State private var sameSettingsRequest: CollectionSameSettingsRequest?
    /// Document headers loaded asynchronously from `document_cache`.
    /// Keyed by `"volumeId/documentId"`.
    @State private var documentHeaders: [String: String] = [:]
    /// Per-document ISO-8601 dates loaded from `document_dates` for chronological sorting.
    /// Keyed by `"volumeId/documentId"`. Documents without a parseable date are absent.
    @State private var documentDates: [String: String] = [:]
    /// The printed document numbers the rows label documents with (#1406), keyed
    /// `"volumeId/documentId"`; unindexed documents are absent.
    @State private var documentNumbers: [String: String] = [:]

    /// The document an inline note-create sheet is for; `entryId` names the owning entry to link — an id, not an
    /// outline index, since the outline can change under the open sheet when another writer adds or removes an entry
    /// (#1416).
    private struct NoteCreateContext: Identifiable {
        let id = UUID()
        let documentId: String
        let volumeId: String
        let entryId: UUID
    }

    /// Makes a smart collection's static snapshot and selects it (L44; the design's §4.5), as Manage Collections' row
    /// does, from the sentence that opens a smart collection's outline.
    let onSnapshot: (Collection) -> Void

    init(collection: Collection, firstOutline: [CollectionEntry], allNotes: [ResearchNote], allTags: [UserTag], banner: Banner,
         bannerSays: MacCollectionManagerView.ProjectFilter?, onSnapshot: @escaping (Collection) -> Void) {
        self.collection = collection
        self.allNotes = allNotes
        self.allTags = allTags
        self.banner = banner
        self.onSnapshot = onSnapshot
        inputs = CollectionPaneInputs(collection: ObjectIdentifier(collection),
                                      notes: allNotes.map { ObjectIdentifier($0) },
                                      tags: allTags.map { ObjectIdentifier($0) },
                                      banner: bannerSays)
        _texts = State(initialValue: CollectionPaneTexts(of: collection))
        _includeColophon = State(initialValue: collection.includeColophon)
        _includeProjectProvenance = State(initialValue: collection.includeProjectProvenance)
        _includeMethodAppendix = State(initialValue: collection.includeMethodAppendix)
        // The follow's own order (#1416), which the window reads: its `onChange` never runs for the value it starts on, so an
        // outline seeded any other way — an entry deleted but not yet saved, a shared position — would stay until the model
        // moved.
        _sortedEntries = State(initialValue: firstOutline)
    }

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            banner
            HStack(spacing: 0) {
                // Composer v2 (§B): the single middle column is the Contents outline (bounded ~372 so the
                // live preview takes the rest). Name / note / front matter / composition all moved to the
                // ⚙ Collection popover; the editor column and control ribbon are gone.
                documentsSection
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .frame(minWidth: 340, idealWidth: 372, maxWidth: showPreview ? 460 : .infinity)

                // Live preview pane (Authoring Phase 2b) — side-by-side, toolbar-toggled.
                if showPreview {
                    Divider()
                    CollectionPreviewView(collection: collection,
                                          entries: sortedEntries,
                                          allNotes: allNotes,
                                          renderAll: $previewRenderAll, place: previewPlace,
                                          // L45: the settings are a column beside the page here, so a part can be pointed at.
                                          pointing: CollectionPreviewPointing(
                                              showsParts: $showParts,
                                              onPoint: { point(at: $0, part: $1) },
                                              onPointAtFrontMatter: { point(atFrontMatter: $0) },
                                              onPointAtRow: { point(atRow: $0, part: $1) },
                                              onPointAtApparatus: { point(atApparatus: $0) },
                                              onPointAtNumber: { pointAtNumber() }))
                        // L149: a floor, so the window stops narrowing before the preview gives way.
                        .frame(minWidth: MacCollectionManagerView.previewMinWidth, maxWidth: .infinity)
                }
            }
        }
        .modifier(CollectionPaneTitle(texts: texts))
        .toolbar { toolbarContent }
        // Each field commits ITSELF, from its own control (`committing`, `commitNote`), through the iOS editor's
        // rules (`CollectionEditorCommit`): only that field, and only when the edit changes what is saved. Before,
        // seven `onChange` handlers each ran `saveMetadata()`, which wrote all seven fields from this pane's one-time
        // `@State` copies — so any edit put stale copies back over a description, subtitle, author line or flag
        // another writer had changed (iCloud bringing an edit from another device), and following a rename from the
        // Manage Collections sheet wrote the other six back. That was #1413's shape, which the iOS editor shed.
        // Follow every field another writer changes — the Manage Collections sheet's rename (`$collection.name`), iCloud
        // — so a field the reader edits next starts from what the collection holds. `FrontMatterModelSync` only
        // writes the pane's copies, never the collection, and compares text trimmed, so the pane's own trimmed commit
        // comes back as a value the field already agrees with (the #1359 rule) and a space just typed stays put.
        // Not while the ⚙ popover is open, for its Note and Introduction: each editor reads its text once, when the
        // popover opens, so a change from another device reaches `note` (the Introduction has no copy here) and not the
        // editor on screen, and the reader's next keystroke there writes the editor's text back over it. (Before MACCOL
        // nothing followed the Note at all.)
        // L192: in a modifier of its own, since a binding to a text reads it.
        .modifier(CollectionPaneFollow(
            texts: texts,
            includeColophon: $includeColophon,
            includeProjectProvenance: $includeProjectProvenance,
            includeMethodAppendix: $includeMethodAppendix,
            collection: collection))
        // #1687: Link to Saved Search… closes the ⚙ popover, and once it has closed the picker opens on the pane. On AppKit's
        // word since L192: `onDisappear` on the popover's content didn't come where the reader had typed in the popover, so the
        // button closed it and did nothing more.
        .onReceive(NotificationCenter.default.publisher(for: NSPopover.didCloseNotification)) { _ in
            guard opensLinkPickerOnClose else { return }
            opensLinkPickerOnClose = false
            showLinkSavedSearch = true
        }
        // L192: what the reader has typed is saved at once when they close the popover, leave the app or quit it.
        .modifier(SavesTypingAtOnce(typing: typing))
        // #1416: the outline follows entries another writer adds, removes or moves — a document window's Add to
        // Collection, iCloud — so the rows, the live preview and the export sheet all see them.
        .modifier(CollectionEntriesModelSync(outline: $sortedEntries, collection: collection))
        // L173: a sort's line and its Undo go with the first change to the order the sort left.
        .modifier(CollectionDateSortFollow(sort: $dateSort, outline: sortedEntries))
        // L36: the selected row, and a row whose inspector opens, is the preview's chosen one.
        .onChange(of: selectedEntryId) { _, id in previewPlace.choose(id) }
        .onChange(of: inspectedEntryId) { _, id in previewPlace.choose(id) }
        // Reload document headers and per-document dates whenever the entry list changes.
        .task(id: sortedEntries.map(\.id)) {
            (documentHeaders, documentDates) =
                await CollectionEntryData.load(for: sortedEntries, appState: appState)
            documentNumbers =
                await CollectionEntryData.documentNumbers(for: sortedEntries, appState: appState)
        }
        .sheet(isPresented: $showAddDocuments) {
            CollectionAddDocumentsSheet(
                allTags: allTags,
                allNotes: allNotes,
                existingDocumentKeys: existingDocumentKeys
            ) { picks in
                if appendEntries(picks.map { (documentId: $0.documentId, volumeId: $0.volumeId) }) {
                    addDocumentsToast = CollectionDocumentDiscovery.addedToastMessage(picks.count)
                }
            }
            .environment(appState)
        }
        .transientToast($addDocumentsToast)
        .sheet(item: $planPickerRequest) { request in
            // Membership resolved through the ONE `TripPacketSeed.resolve` rule the iOS editor's
            // two menus use, so the three collection surfaces cannot describe different sets.
            PlanPickerSheet(request: request)
                .environment(appState)
        }
        // #1619 (#1558's reading): a smart collection whose search cannot run says why, where the item did nothing.
        .alert(
            String(localized: "archiveVisit.collection.error.title", defaultValue: "Couldn’t Add to Archives Visit"),
            isPresented: Binding(
                get: { addToVisitError != nil },
                set: { if !$0 { addToVisitError = nil } }
            ),
            presenting: addToVisitError
        ) { _ in
            Button(String(localized: "common.ok", defaultValue: "OK"), role: .cancel) {}
        } message: { msg in
            Text(msg)
        }
        .sheet(isPresented: $showAddHighlights) {
            CollectionAddHighlightsSheet(
                documentKeys: orderedDocumentKeys,
                documentLabels: documentHeaders,
                held: CollectionExcerpts.captures(in: sortedEntries)
            ) { captures in
                appendExcerpts(captures)
            }
        }
        .sheet(isPresented: $showExport) {
            ExportSheetView(
                collection: collection,
                entries: sortedEntries,
                allNotes: allNotes,
                appState: appState
            )
        }
        // #1687: the ⚙ popover's Link to Saved Search… opens the editor's picker here, and the link commits as the
        // popover's Unlink does, through the editor's rule.
        .sheet(isPresented: $showLinkSavedSearch) {
            SavedSearchesRead { allSavedSearches in
                LinkSavedSearchPicker(
                    savedSearches: allSavedSearches,
                    onLink: { searchId in
                        if CollectionEditorCommit.savedSearch(searchId, to: collection) { try? modelContext.save() }
                        showLinkSavedSearch = false
                    },
                    onCancel: { showLinkSavedSearch = false })
            }
        }
        .sheet(item: $noteCreateContext) { ctx in
            InlineNoteCreateSheet(
                documentId: ctx.documentId,
                volumeId: ctx.volumeId,
                activeProjectId: appState.activeProjectId
            ) { newNote in
                // D5: the new note is on this document, so an untouched entry (empty
                // selection = all) already includes it — do nothing. Only when the user
                // has an explicit partial selection do we append it so it's included.
                if let entry = sortedEntries.first(where: { $0.id == ctx.entryId }),
                   !entry.selectedNoteIds.isEmpty {
                    entry.selectedNoteIds.append(newNote.id)
                }
            }
            .environment(appState)
        }
        // L47: Same settings as…, from a document's row (its menu and a VoiceOver action).
        .sheet(item: $sameSettingsRequest) { request in
            CollectionSameSettingsSheet(collection: collection, request: request)
        }
        // Entry inspector (UI audit B8): a trailing `.inspector` column replacing the
        // per-row modal sheet, so the outline stays visible — and editable — while the
        // inspector's overrides and "Insert as Excerpt" act on it. It coexists with the
        // live preview pane (the inspector sits trailing-most) deliberately: the
        // inspector edits per-entry export overrides whose effect renders live in the
        // preview, which a toggle would have hidden at exactly the moment it matters.
        // `.id(entry.id)` re-creates the inspector per entry so its `@State` loads fresh.
        .inspector(isPresented: Binding(
            get: { inspectedEntryId != nil },
            set: { if !$0 { inspectedEntryId = nil } }
        )) {
            if let entry = inspectedEntry {
                CollectionEntryInspector(
                    entry: entry,
                    // #1619: no Insert as Excerpt into a smart collection, which leaves hand-added passages out of
                    // every export.
                    onInsertExcerpt: takesHandAddedEntries ? { capture in appendExcerpts([capture]) } : nil,
                    // D5: "New Note…" in the inspector's per-note list opens the same
                    // inline note-create sheet the row's note menu used to (now removed),
                    // targeting this entry so the created note links to it.
                    onNewNote: entry.entryKind == .document ? {
                        if sortedEntries.contains(where: { $0.id == entry.id }) {
                            noteCreateContext = NoteCreateContext(
                                documentId: entry.documentId,
                                volumeId: entry.volumeId,
                                entryId: entry.id)
                        }
                    } : nil,
                    // Composer v2 (§B): the row's own settings. The whole collection's are in the ⚙ popover, and
                    // since L44 the inspector shows nothing of them anywhere.
                    isInspectorColumn: true,
                    // L45: the control of the part the preview last pointed at, when it is this entry's.
                    reveal: inspectorReveal?.entryId == entry.id ? inspectorReveal : nil,
                    // L109 (L84's finding): the column's Done closes the column, where `dismiss()` closed the window.
                    onCloseColumn: { inspectedEntryId = nil }
                )
                .id(entry.id)
                .environment(appState)
            }
        }
        // "Collection" menu wiring (UI audit gap 5): the selection-dependent
        // authoring/export items act on this pane's existing controls; nil (items
        // disabled) whenever no collection is selected, since this pane then
        // doesn't exist. Optional-typed so the Equatable focusedSceneValue
        // overload is selected.
        .focusedSceneValue(\.collectionDetailCommands, detailCommands)
    }

    /// The "Collection" menu's selected-collection command surface (UI audit
    /// gap 5). Every closure routes to a control that already exists in this
    /// pane: the Add Documents / Export toolbar buttons, the structural-add
    /// menu's heading/prose items, and the Preview toolbar toggle. Equality
    /// contract (see `CollectionDetailCommandActions`): the closures capture only
    /// this pane's stable `@State` storage, so they cannot go stale while the
    /// compared identity fields are unchanged.
    private var detailCommands: CollectionDetailCommandActions? {
        CollectionDetailCommandActions(
            collectionId: collection.id,
            isPreviewShown: showPreview,
            // Mirrors the Export toolbar button's `.disabled` condition — a smart
            // collection (savedSearchId set) exports with zero static entries.
            canExport: !sortedEntries.isEmpty || collection.savedSearchId != nil,
            canSortByDate: offersDateSort,
            hasDocuments: !orderedDocumentKeys.isEmpty,
            takesHandAddedEntries: takesHandAddedEntries,
            addDocuments: { showAddDocuments = true },
            addHeading: { addStructuralEntry(kind: .heading) },
            addProse: { addStructuralEntry(kind: .prose) },
            addHighlights: { showAddHighlights = true },
            addApparatus: { addGeneratedEntry(type: $0) },
            sortByDate: { sortByDate($0) },
            togglePreview: { showPreview.toggle() },
            isPartsShown: showParts,
            toggleParts: { showParts.toggle() },
            // L84: opened from the menu, the popover brings no pointed part into view.
            toggleSettings: { settingsReveal = nil; showCollectionSettingsPopover.toggle() },
            exportCollection: { showExport = true }
        )
    }

    /// The entry targeted by the inspector column, resolved by id so deletions and
    /// reorderings never leave the inspector pointing at a stale model object.
    private var inspectedEntry: CollectionEntry? {
        inspectedEntryId.flatMap { id in sortedEntries.first { $0.id == id } }
    }

    /// Toggles `entryId` in the inspector column (each row's ⓘ): opens it, retargets
    /// an open column to another entry, or closes it when it's already showing.
    /// Opens a collection entry in this Mac's reader (#755 / audit M-19), under the document's heading
    /// and printed number as its row shows them (L89; `CollectionEntryData.readerEntry`), never the
    /// row's title override, which is the collection's name for it.
    ///
    /// Routes through the provenance chain like every other macOS list surface, which mints a
    /// standalone window when no document host is live — so the open never silently does nothing.
    private func openInReader(_ entry: CollectionEntry) {
        appState.openDocument(
            CollectionEntryData.readerEntry(for: entry, headers: documentHeaders, numbers: documentNumbers),
            from: .global,
            using: openWindow)
    }

    private func toggleInspector(for entryId: UUID) {
        inspectedEntryId = (inspectedEntryId == entryId) ? nil : entryId
    }

    // MARK: - Pointing (L45)

    /// Answers a click on a part of a document in the preview, with *Show Parts* on (L45; the design's §5.3): selects
    /// the document's row, opens the inspector column on it or turns the open column to it, and brings the part's
    /// control into view there. Keyboard focus stays where the click was, on the page: nothing here moves it, where the
    /// second form of the design moved it to the control, which for a text field could have put the next keystroke
    /// into a title. VoiceOver is told what was selected.
    ///
    /// The row's selection and the column's opening each choose the row for the preview (L36), which would bring the
    /// document's top into view; the document is in view already, where the reader clicked, so the preview's place
    /// is told first (`CollectionPreviewPlace.point(at:)`) and the page stays.
    ///
    /// A part of a document no row holds, a smart collection's, selects nothing: the click beeps, and VoiceOver says
    /// that its settings are the collection's.
    private func point(at entryId: UUID?, part: CollectionDocumentPlan.Role) {
        guard let entryId, let entry = sortedEntries.first(where: { $0.id == entryId }) else {
            NSSound.beep()
            AccessibilityNotification.Announcement(CollectionPreviewPointing.noRowAnnouncement(part: part)).post()
            return
        }
        previewPlace.point(at: entryId)
        selectedEntryId = entryId
        inspectedEntryId = entryId
        inspectorReveal = CollectionInspectorReveal(entryId: entryId, part: part,
                                                    serial: (inspectorReveal?.serial ?? 0) + 1)
        let key = "\(entry.volumeId)/\(entry.documentId)"
        let row = entry.titleOverride.flatMap { title -> String? in
            let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        } ?? CitableDocumentNumber.rowLabel(printed: documentNumbers[key], documentId: entry.documentId)
        AccessibilityNotification.Announcement(CollectionPreviewPointing.announcement(row: row, part: part)).post()
    }

    /// Answers a click on a part of the collection's own in the preview, with *Show Parts* on (L84; #2131): its title,
    /// subtitle, author line or note on the title page, or its introduction. Opens the ⚙ popover, Collection settings,
    /// with the part's field in view, as a click on a document's part brings its control into view in the inspector
    /// column, and tells VoiceOver what opened. The popover gives keyboard focus to the part's field, as a click into
    /// it would: AppKit gave it to the first field, the name, which a part lower in the popover left out of view, so
    /// that in L84's walk a key pressed then changed the name unseen. ⚙ alone leaves focus on that first field, as
    /// before.
    private func point(atFrontMatter part: CollectionFrontMatterPart) {
        settingsReveal = CollectionSettingsReveal.next(after: settingsReveal, of: part)
        showCollectionSettingsPopover = true
        AccessibilityNotification.Announcement(CollectionPreviewPointing.openedSettingsAnnouncement(
            part: part, section: CollectionFrontMatterSection.section(for: part, inMacPopover: true))).post()
    }

    /// Answers a click on a section's heading or a note in the preview, with *Show Parts* on (L191; #2426): opens the sections
    /// its row is collapsed in, brings the row into view in Contents and gives its words keyboard focus, the caret after them.
    /// As a click there does, it selects a heading's row and not a note's (`CollectionRowPart.choosesItsRow`). The inspector
    /// column stays as it is, since only those words change a heading or a note. VoiceOver is told what is open.
    private func point(atRow entryId: UUID, part: CollectionRowPart) {
        guard let index = sortedEntries.firstIndex(where: { $0.id == entryId }) else {
            // The outline has let go of the row since the page was drawn.
            NSSound.beep()
            return
        }
        collapsedHeadingIds.subtract(
            CollectionOutline.enclosingHeadingIds(of: index, in: CollectionOutline.linearize(sortedEntries)))
        if part.choosesItsRow { selectedEntryId = entryId }
        let reveal = rowPointing.point(at: entryId)
        Task {
            try? await Task.sleep(for: CollectionRowReveal.lifetime)
            rowPointing.letGo(of: reveal)
        }
        AccessibilityNotification.Announcement(CollectionPreviewPointing.editingAnnouncement(part: part)).post()
    }

    /// Answers a click on something that Apparatus prints, with *Show Parts* on (L191; #2426): a list the app makes, the
    /// project's lines, the query log or the colophon. Opens the ⚙ popover with step 2 open and the switch that prints it
    /// in view, and tells VoiceOver so. The switch takes no keyboard focus, and the popover's first field, the name, loses
    /// it (``CollectionApparatusRevealScroll``).
    private func point(atApparatus part: CollectionApparatusPart) {
        settingsReveal = CollectionSettingsReveal.next(after: settingsReveal, of: part)
        showCollectionSettingsPopover = true
        AccessibilityNotification.Announcement(CollectionPreviewPointing.openedSettingsAnnouncement(part: part)).post()
    }

    /// Answers a click on the collection's own number over a document, with *Show Parts* on (L193): opens the ⚙ popover with
    /// *Number the documents* in view, and tells VoiceOver so. The switch takes no keyboard focus, and the popover's first
    /// field, the name, loses it (``CollectionSettingsRevealScroll``). A smart collection's documents are numbered too, and it
    /// has the same switch.
    private func pointAtNumber() {
        settingsReveal = CollectionSettingsReveal.nextOfNumber(after: settingsReveal)
        showCollectionSettingsPopover = true
        AccessibilityNotification.Announcement(CollectionPreviewPointing.openedNumberSettingsAnnouncement).post()
    }

    /// Refocuses the inspector on `entryId` — but only when it is already open (#188-E). A
    /// single click while the inspector column is showing moves it to the clicked row; when the
    /// inspector is closed, single-click stays pure list selection (double-click / ↩ / the ⓘ
    /// button open it), so normal navigation is preserved.
    private func refocusInspectorIfOpen(for entryId: UUID) {
        if inspectedEntryId != nil { inspectedEntryId = entryId }
    }

    // Composer v2 (§B): the editor column and the CollectionRibbonView control ribbon are gone —
    // the middle column is the Contents outline only (see `body`), and every authoring verb moved to
    // the pane toolbar (`toolbarContent`). Name/note/front-matter/composition live in the
    // ⚙ Collection popover (`macCollectionSettingsPopover`, its form `macCollectionSettingsForm`).

    // MARK: - Collection settings popover (Composer v2 §B)

    /// The ⚙ popover's content (L84): its form (`macCollectionSettingsForm`) under a scroll reader, so that a click
    /// on a part of the collection's own in the preview opens the popover with the part's field in view
    /// (`CollectionSettingsRevealScroll`). L92: and so that the control the keyboard moves focus to is brought into view
    /// (`CollectionSettingsFocusFollow`), which the Form left below the popover's edge with Keyboard navigation on.
    private var macCollectionSettingsPopover: some View {
        ScrollViewReader { proxy in
            macCollectionSettingsForm
                .modifier(CollectionSettingsRevealScroll(reveal: $settingsReveal, proxy: proxy))
                .modifier(CollectionSettingsFocusFollow(proxy: proxy))
        }
    }

    /// The ⚙ Collection settings popover's form: Collection settings' ten controls (L44; the design's §5.2) — the
    /// name, subtitle and author line; the two steps' rows, each step opening in place under them
    /// (`CollectionSettingsSteps`); the note and the introduction; *Citation style* and *Wording*; and the linked saved
    /// search. Each control commits its own field as it is edited (`committing`, `commitNote`), step 2's three switches
    /// among them.
    ///
    /// L192: each text field is ``DrawnApart``, so that a letter in it draws the field and not the form, whose two steps
    /// read the collection's rows.
    ///
    /// L84: each field of the collection's own parts carries its part, which the popover scrolls to
    /// (`macCollectionSettingsPopover`) and gives keyboard focus (`CollectionSettingsRevealFocus`,
    /// `CollectionSettingsRevealEditor`) when a click on its line in the preview opens it; the three sections' headers
    /// are `CollectionFrontMatterSection`'s, which VoiceOver's sentence then names.
    private var macCollectionSettingsForm: some View {
        Form {
            Section {
                DrawnApart {
                    HeldText(committing($texts.name) { CollectionEditorCommit.name($0, to: collection) }) { text in
                        TextField(String(localized: "collection.editor.name.placeholder",
                                         defaultValue: "Collection Name"), text: text)
                    }
                }
                    .id(CollectionFrontMatterPart.name)
                    .modifier(CollectionSettingsRevealFocus(reveal: $settingsReveal, part: .name))
                DrawnApart {
                    HeldText(committing($texts.subtitle) { CollectionEditorCommit.text($0, to: \.subtitle, of: collection) }) { text in
                        TextField(String(localized: "collection.frontmatter.subtitle.placeholder",
                                         defaultValue: "Subtitle (title page)"), text: text)
                    }
                }
                    .id(CollectionFrontMatterPart.subtitle)
                    .modifier(CollectionSettingsRevealFocus(reveal: $settingsReveal, part: .subtitle))
                // L92 (C1): labelled by the part's name, *Author line*, as the preview's outline and VoiceOver name it;
                // the active project's name is only the prompt, which the field shows while it is empty.
                AuthorLinePrompt { authorPlaceholder in
                    HeldText(committing($texts.authorLine) { CollectionEditorCommit.text($0, to: \.authorLine, of: collection) }) { text in
                        TextField(text: text, prompt: Text(authorPlaceholder)) {
                            Text(CollectionFrontMatterPart.authorLine.partName)
                        }
                    }
                }
                .id(CollectionFrontMatterPart.authorLine)
                .modifier(CollectionSettingsRevealFocus(reveal: $settingsReveal, part: .authorLine))
            } header: {
                Text(CollectionFrontMatterSection.name.title)
            }

            // L44 (the design's §5.2): the two steps, each opening in place under its row.
            CollectionSettingsSteps(collection: collection, host: settingsHost, presentation: .inPlace,
                                    reveal: $settingsReveal)

            Section {
                // #1449: rests capped at six lines with an ellipsis, like the Introduction below it — the fixed
                // 60–140 pt `TextEditor` it replaces scrolled a long note and cut it through a line. Plain-text mode,
                // because the note is a plain `String?` on the model and a rich one would be a stored property, a
                // CloudKit schema change. Loaded from `texts.note` when the popover opens; edits commit through `commitNote`.
                CollectionSettingsRevealEditor(reveal: $settingsReveal, part: .note) { focusRequest in
                    RichTextEditor(initialRTF: nil, plainFallback: texts.note, restingCap: .noteInPopover,
                                   plainText: true, focusRequest: focusRequest) { _, plain in
                        commitNote(plain)
                    }
                }
                .id(CollectionFrontMatterPart.note)
                .modifier(CollectionSettingsEditorStop(part: .note))
            } header: {
                Text(CollectionFrontMatterSection.note.title)
            }

            Section {
                CollectionSettingsRevealEditor(reveal: $settingsReveal, part: .introduction) { focusRequest in
                    RichTextEditor(initialRTF: collection.introductionRichText,
                                   plainFallback: collection.introductionText ?? "",
                                   restingCap: .introductionInPopover, focusRequest: focusRequest) { rtf, plain in
                        saveIntroduction(rtf: rtf, plain: plain)
                    }
                }
                .id(CollectionFrontMatterPart.introduction)
                .modifier(CollectionSettingsEditorStop(part: .introduction))
            } header: {
                Text(CollectionFrontMatterSection.titlePage.title)
            }

            CollectionCitationsRows(collection: collection, presentation: .inPlace)

            // #1619 review: a smart collection takes no hand-added entry, so the window that refuses them offers the
            // way back, Unlink, whether or not the saved search can still be found. #1687 (decision 70): and a
            // collection that is not linked offers the link, which on the Mac had been made only while Add to
            // Collection's New Collection created a collection. Its picker is the editor's (`LinkSavedSearchPicker`),
            // presented on the pane once this popover has closed.
            Section {
                SavedSearchesRead { allSavedSearches in
                    if let searchId = collection.savedSearchId {
                        let linked = allSavedSearches.first(where: { $0.id == searchId })
                        SmartCollectionLinkRows(
                            savedSearchName: linked?.name,
                            savedSearchTagIds: linked?.searchParameters.userTagIds ?? [],
                            onUnlink: {
                                if CollectionEditorCommit.savedSearch(nil, to: collection) { try? modelContext.save() }
                            })
                    } else {
                        SmartCollectionLinkButton(hasSavedSearches: !allSavedSearches.isEmpty) {
                            opensLinkPickerOnClose = true
                            showCollectionSettingsPopover = false
                        }
                    }
                }
            } header: {
                Text(String(localized: "collection.editor.smart.header", defaultValue: "Smart Collection"))
            }
        }
        .formStyle(.grouped)
        .frame(minWidth: 420, idealWidth: 420, minHeight: 480, idealHeight: 560)
    }

    /// What the collection's settings need of this pane (L44): a row's name, its apparatus edits through its outline, and the
    /// three export switches, each committed as the popover's other fields are.
    private var settingsHost: CollectionSettingsHost {
        CollectionSettingsHost(
            name: { CollectionOwnSettings.rowName($0, headers: documentHeaders) },
            applyApparatus: { applyApparatus($0) },
            undoApparatus: { undoApparatus($0) },
            colophon: committing($includeColophon) { CollectionEditorCommit.flag($0, to: \.includeColophon, of: collection) },
            projectStamp: committing($includeProjectProvenance) {
                CollectionEditorCommit.flag($0, to: \.includeProjectProvenance, of: collection)
            },
            queryLog: committing($includeMethodAppendix) {
                CollectionEditorCommit.flag($0, to: \.includeMethodAppendix, of: collection)
            })
    }

    // MARK: - Documents

    @ViewBuilder
    private var documentsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Section header with inline sort control
            HStack(spacing: 8) {
                // Collections Manager M1: the region is now labeled "Contents"
                // (D1) — it holds documents plus headings, prose, excerpts, and
                // apparatus, not documents alone. All list-level authoring verbs
                // (Sort, Add-structural, Apparatus, Add Documents) moved up into
                // `CollectionRibbonView`, so this header is now just its label.
                Text(String(localized: "collection.section.documents",
                            defaultValue: "Contents"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)

                Spacer()
            }

            // Selection (UI audit A7) makes the outline rows first-class keyboard
            // citizens: click (or Tab into the list) then ↑/↓ to traverse — List
            // selection is what gives SwiftUI's NSTableView-backed list its native
            // arrow-key behavior — and ↩ toggles the selected entry's inspector
            // column. Coexists with drag reorder (`onMove` is unaffected by
            // selection) and with every in-row control (buttons/menus keep
            // receiving their own clicks; the row background click selects).
            List(selection: $selectedEntryId) {
                // #1619: a smart collection says what it is first, whatever it holds — the iOS editor's row. Untagged,
                // so selection skips it.
                if !takesHandAddedEntries {
                    Label(SmartCollectionRule.sentence, systemImage: "bolt.fill")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .padding(.top, 4)
                    // L44 (the design's §4.5): the way to a collection whose documents can be set one by one, where the
                    // reader meets the sentence, and not only in Manage Collections.
                    Button(String(localized: "collection.snapshot.action", defaultValue: "Create Static Snapshot"),
                           systemImage: "camera") {
                        onSnapshot(collection)
                    }
                    .buttonStyle(.link)
                    .accessibilityIdentifier("collection.editor.snapshot")
                }
                if sortedEntries.isEmpty {
                    if takesHandAddedEntries {
                        Text(String(localized: "collection.documents.empty",
                                    defaultValue: "No content yet. Use the Add menu in the toolbar to add documents, headings, notes, and apparatus."))
                            .font(.callout)
                            .foregroundStyle(.secondary)
                            .padding(.top, 4)
                    }
                } else {
                    // L173: what the last Sort by Date did, and its Undo, at the top of the list it sorted. Untagged, so
                    // selection skips it.
                    if let dateSort, dateSort.stands(in: sortedEntries) {
                        CollectionDateSortLine(sort: dateSort) { undoDateSort() }
                    }
                    let duplicateKeys = duplicateDocumentKeys
                    // The rows, their places and their entries are of one copy of the outline, as in the iPhone and iPad's
                    // editor (row L200).
                    let entries = sortedEntries
                    let outline = CollectionOutline.linearize(entries)
                    // #1619, decision 22: a smart collection's rows are only the entries it keeps, its apparatus; its
                    // entries from before its link are listed apart, below.
                    let rows = CollectionOutline.contentsRows(
                        in: outline, collapsedHeadingIds: collapsedHeadingIds, savedSearchId: collection.savedSearchId)
                    // One view a row and no tag, so that the list builds the rows it shows. A row is chosen by its id, by a
                    // click or by A7's ↑ and ↓.
                    CollectionContentsRows(rows: rows) { from, to in
                        moveVisibleRows(from, to: to, visible: rows.map(\.index))
                    } row: { row in
                        outlineRow(row, entry: entries[row.index], outline: outline, duplicateKeys: duplicateKeys, rows: rows)
                            .padding(.leading, outlineIndent(for: row, of: entries[row.index]))
                            // L19 (MAC-2): a row that holds the reader's work asks before its trash
                            // deletes it.
                            .collectionEntryDeleteConfirmation(for: row.id,
                                                               pending: $pendingEntryDeletion,
                                                               delete: deleteConfirmed)
                    }
                }
                // #1619, decision 22: a smart collection's entries from before its link, under a dimmed heading that
                // says why they are not part of it, with a button that removes them once the reader confirms — the iOS
                // editor's section. Its rows refuse selection (`selectionDisabled`), so ↩ and the inspector skip them.
                let fromBeforeLink = SmartCollectionRule.entriesFromBeforeLink(
                    in: sortedEntries, savedSearchId: collection.savedSearchId)
                if !fromBeforeLink.isEmpty {
                    // The heading is a row here: this inset list sets a section header on one line.
                    SmartCollectionEntriesFromBeforeLink(entries: fromBeforeLink, documentHeaders: documentHeaders,
                                                         onRemove: { removeEntriesFromBeforeLink() },
                                                         headingIsRow: true)
                }
            }.measuresLastRows()
            .listStyle(.inset)
            .modifier(CollectionDateSortReveal(sort: dateSort))
            .modifier(CollectionRowRevealScroll(reveal: rowPointing.reveal))
            // ↩ toggles the selected entry's inspector (A7) — same action as the
            // row's ⓘ button, gated to the kinds the inspector supports. Fires only
            // while focus is inside the List (an in-row text field consumes its own
            // Return before it can bubble here); `.ignored` hands anything else back
            // to the system.
            .onKeyPress(.return) {
                guard let id = selectedEntryId,
                      let entry = sortedEntries.first(where: { $0.id == id }),
                      isInspectable(entry)
                else { return .ignored }
                toggleInspector(for: id)
                return .handled
            }
            .frame(minHeight: 200, maxHeight: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Color(nsColor: .separatorColor), lineWidth: 0.5)
            )
        }
    }

    // MARK: - Outline rows (Authoring Phase 4)

    /// Builds the view for one visible outline row (see the iOS editor's counterpart).
    /// Bindings index into `sortedEntries`, kept in `sortOrder` order (reindexed 0..n
    /// after every mutation), so positions align with the linearized outline. `rows`
    /// (the full visible-row list) locates this row's visible position for the A4
    /// Move Up / Move Down actions.
    @ViewBuilder
    private func outlineRow(_ row: CollectionOutline.VisibleRow, entry: CollectionEntry,
                            outline: [CollectionOutline.OutlineItem],
                            duplicateKeys: Set<String>,
                            rows: [CollectionOutline.VisibleRow]) -> some View {
        // A4 reorder closures: nil at the outline's edges so the actions disappear
        // rather than silently no-op.
        let pos = rows.firstIndex { $0.id == row.id } ?? 0
        let moveUp: (() -> Void)? = pos > 0
            ? { moveVisibleRowUp(pos, rows: rows) } : nil
        let moveDown: (() -> Void)? = canMoveVisibleRowDown(pos, rows: rows)
            ? { moveVisibleRowDown(pos, rows: rows) } : nil
        switch entry.entryKind {
        case .document:
            let nodeKey = "\(entry.volumeId)/\(entry.documentId)"
            MacEntryRow(
                entry: $sortedEntries[row.index, or: entry],
                availableNotes: notes(for: entry),
                volumeTitle: volumeTitle(for: entry),
                documentHeader: documentHeaders[nodeKey],
                printedNumber: documentNumbers[nodeKey],
                isDuplicate: duplicateKeys.contains(nodeKey),
                onInspect: { toggleInspector(for: entry.id) },
                onOpenDocument: { openInReader(entry) },
                onDelete: { requestDelete(at: row.index) },
                onMoveUp: moveUp,
                onMoveDown: moveDown,
                onSameSettings: sameSettingsAction(for: entry)
            )
            // Double-click opens/toggles the inspector (A7), matching the ↩ key on
            // the selected row. `simultaneousGesture` so the first click still
            // reaches List selection and the in-row controls keep their own clicks.
            // Heading rows deliberately get ↩ only — their title TextField owns
            // double-click for word selection.
            .simultaneousGesture(TapGesture(count: 2).onEnded {
                toggleInspector(for: entry.id)
            })
            // Single click refocuses the inspector on this row when it's already open (#188-E),
            // matching the iPad whole-row tap; when the inspector is closed this is a no-op so
            // the click stays pure list selection.
            .simultaneousGesture(TapGesture().onEnded {
                refocusInspectorIfOpen(for: entry.id)
            })
        case .heading:
            let range = CollectionOutline.sectionRange(of: row.index, in: outline)
            CollectionHeadingRow(
                entry: $sortedEntries[row.index, or: entry],
                onDelete: { requestDelete(at: row.index) },
                showsInlineDelete: true,
                depth: row.depth,
                isCollapsed: collapsedHeadingIds.contains(row.id),
                sectionEntryCount: range.count - 1,
                onToggleCollapse: { toggleCollapse(row.id) },
                canIndent: CollectionOutline.canIndent(row.index, in: outline),
                canOutdent: CollectionOutline.canOutdent(row.index, in: outline),
                onIndent: { indentSection(at: row.index) },
                onOutdent: { outdentSection(at: row.index) },
                onDeleteSection: { deleteSection(at: row.index) },
                onInspect: { toggleInspector(for: entry.id) },
                onMoveUp: moveUp,
                onMoveDown: moveDown,
                focusRequest: rowPointing.reveal?.focusRequest(for: row.id)
            )
        case .prose:
            CollectionProseRow(entry: $sortedEntries[row.index, or: entry],
                               onDelete: { requestDelete(at: row.index) },
                               onMoveUp: moveUp,
                               onMoveDown: moveDown,
                               focusRequest: rowPointing.reveal?.focusRequest(for: row.id))
        case .excerpt:
            CollectionExcerptRow(entry: entry,
                                 volumeTitle: volumeTitle(for: entry),
                                 onDelete: { requestDelete(at: row.index) },
                                 onMoveUp: moveUp,
                                 onMoveDown: moveDown)
        case .generated:
            // No count for a smart collection's (#1619, decision 22): the block lists the saved search's documents,
            // and the ones the collection holds are entries from before its link, which it leaves out.
            CollectionGeneratedEntryRow(entry: entry,
                                        documentCount: takesHandAddedEntries
                                            ? sortedEntries.count { $0.entryKind == .document } : nil,
                                        onDelete: { requestDelete(at: row.index) },
                                        onMoveUp: moveUp,
                                        onMoveDown: moveDown)
        case .unrecognized:
            // Deliberately no reorder actions: the entry belongs to a newer build
            // (Authoring Phase 1 sync guard) and offers no controls at all.
            UnrecognizedEntryRow()
        }
    }

    /// Leading indentation for a row: headings indent by their depth above level 1;
    /// body rows indent one step inside their owning section.
    private func outlineIndent(for row: CollectionOutline.VisibleRow, of entry: CollectionEntry) -> CGFloat {
        let steps = entry.entryKind == .heading
            ? max(0, row.depth - 1)
            : row.depth
        return CGFloat(steps) * 16
    }

    /// Toggles a section's collapse chevron (view state only).
    private func toggleCollapse(_ headingId: UUID) {
        if collapsedHeadingIds.contains(headingId) {
            collapsedHeadingIds.remove(headingId)
        } else {
            collapsedHeadingIds.insert(headingId)
        }
    }

    /// Moves the dragged visible row (mapped back to full-outline coordinates) through
    /// the shared engine: a heading takes its whole section with it, a document moves
    /// alone; a section dropped into its own range is refused.
    private func moveVisibleRows(_ indices: IndexSet, to newOffset: Int, visible: [Int]) {
        guard let firstVisible = indices.min(), visible.indices.contains(firstVisible) else { return }
        let from = visible[firstVisible]
        let to = newOffset >= visible.count ? sortedEntries.count : visible[newOffset]
        guard let reordered = CollectionOutline.applyingMove(
            sortedEntries, fromIndex: from, toOffset: to) else { return }
        sortedEntries = reordered
        finishOutlineMutation()
    }

    // MARK: - Move Up / Move Down (UI audit A4)

    /// Moves the visible row at `pos` one visible position up — inserts it before the
    /// previous visible row (hopping a collapsed section whole, matching what the user
    /// sees). Drives the rows' VoiceOver/context-menu Move Up action; the same engine
    /// as drag reorder, so heading rows carry their sections.
    private func moveVisibleRowUp(_ pos: Int, rows: [CollectionOutline.VisibleRow]) {
        guard pos > 0 else { return }
        moveVisibleRows(IndexSet(integer: pos), to: pos - 1, visible: rows.map(\.index))
    }

    /// Whether the visible row at `pos` can move down: a listed row must sit past its moved
    /// block (a heading's block is its whole `sectionRange`), which `moveVisibleRowDown`
    /// moves it after. In an outline every entry after the block is listed whenever this row
    /// is (a block is followed by a same-or-shallower item whose ancestors are also this row's
    /// ancestors); a smart collection's Contents leaves out its entries from before its link
    /// (`CollectionOutline.contentsRows`, #1619), so the rows are asked rather than the entries.
    private func canMoveVisibleRowDown(_ pos: Int, rows: [CollectionOutline.VisibleRow]) -> Bool {
        guard rows.indices.contains(pos) else { return false }
        let blockEnd = movedBlockEnd(of: rows[pos].index)
        return rows[(pos + 1)...].contains { $0.index >= blockEnd }
    }

    /// Moves the visible row at `pos` one visible position down — inserts it after the
    /// first visible row past its own moved block (so an expanded heading hops its next
    /// sibling block, and a collapsed section below is hopped whole). Drives the rows'
    /// VoiceOver/context-menu Move Down action.
    private func moveVisibleRowDown(_ pos: Int, rows: [CollectionOutline.VisibleRow]) {
        let visible = rows.map(\.index)
        guard rows.indices.contains(pos) else { return }
        let blockEnd = movedBlockEnd(of: visible[pos])
        guard let nextPos = visible.indices.first(where: { visible[$0] >= blockEnd }) else { return }
        moveVisibleRows(IndexSet(integer: pos), to: nextPos + 1, visible: visible)
    }

    /// The exclusive end of the block `applyingMove` would carry for the entry at
    /// `fullIndex`: a heading's whole `sectionRange`, any other row just itself.
    private func movedBlockEnd(of fullIndex: Int) -> Int {
        guard sortedEntries.indices.contains(fullIndex) else { return sortedEntries.count }
        if sortedEntries[fullIndex].entryKind == .heading {
            let items = CollectionOutline.linearize(sortedEntries)
            return CollectionOutline.sectionRange(of: fullIndex, in: items).upperBound
        }
        return fullIndex + 1
    }

    /// A row's trash, or a heading's "Delete Heading Only": deletes the entry at once, or asks first
    /// when it holds the reader's work — a note block's text, a heading's section defaults, a
    /// document's headnote draft or settings (L19, MAC-2, ``CollectionEntryDeletion``).
    private func requestDelete(at index: Int) {
        guard sortedEntries.indices.contains(index) else { return }
        let entry = sortedEntries[index]
        if let holding = CollectionEntryDeletion.holding(entry, in: modelContext) {
            pendingEntryDeletion = PendingEntryDeletion(entryId: entry.id, holding: holding)
        } else {
            deleteEntry(at: index)
        }
    }

    /// Deletes the entry the reader confirmed in its row's dialog, wherever the outline has it now.
    private func deleteConfirmed(_ entryId: UUID) {
        guard let index = sortedEntries.firstIndex(where: { $0.id == entryId }) else { return }
        deleteEntry(at: index)
    }

    /// Deletes a single entry (a document/prose row's inline trash, or a heading's
    /// "Delete Heading Only" — its contents stay and sub-headings bubble up). Reached through
    /// ``requestDelete(at:)``, or once the reader confirms.
    private func deleteEntry(at index: Int) {
        guard sortedEntries.indices.contains(index) else { return }
        collapsedHeadingIds.remove(sortedEntries[index].id)
        if inspectedEntryId == sortedEntries[index].id { inspectedEntryId = nil }
        if selectedEntryId == sortedEntries[index].id { selectedEntryId = nil }
        GeneratedSummary.deleteHeadnoteDraft(for: sortedEntries[index], in: modelContext)
        modelContext.delete(sortedEntries[index])
        sortedEntries.remove(at: index)
        finishOutlineMutation()
    }

    /// Deletes the heading at `index` and every entry in its section range (the user
    /// confirmed in the row's dialog).
    private func deleteSection(at index: Int) {
        let items = CollectionOutline.linearize(sortedEntries)
        let range = CollectionOutline.sectionRange(of: index, in: items)
        guard range.upperBound <= sortedEntries.count else { return }
        for i in range.reversed() {
            collapsedHeadingIds.remove(sortedEntries[i].id)
            if inspectedEntryId == sortedEntries[i].id { inspectedEntryId = nil }
            if selectedEntryId == sortedEntries[i].id { selectedEntryId = nil }
            GeneratedSummary.deleteHeadnoteDraft(for: sortedEntries[i], in: modelContext)
            modelContext.delete(sortedEntries[i])
            sortedEntries.remove(at: i)
        }
        finishOutlineMutation()
    }

    /// Removes a smart collection's entries from before its link (the reader confirmed in
    /// `SmartCollectionEntriesFromBeforeLink`'s dialog; #1619, decision 22), through the rule the iOS
    /// editor calls too, then forgets any view state that named them.
    private func removeEntriesFromBeforeLink() {
        let removed = CollectionEntryOrdering.removeEntriesFromBeforeLink(
            of: collection, outline: &sortedEntries, modelContext: modelContext)
        guard !removed.isEmpty else { return }
        collapsedHeadingIds.subtract(removed)
        if let inspected = inspectedEntryId, removed.contains(inspected) { inspectedEntryId = nil }
        if let selected = selectedEntryId, removed.contains(selected) { selectedEntryId = nil }
        finishOutlineMutation()
    }

    /// Indents the section at `index` one level via the shared outline mutation.
    private func indentSection(at index: Int) {
        CollectionOutline.indentSection(at: index, in: sortedEntries)
        try? modelContext.save()
    }

    /// Outdents the section at `index` one level via the shared outline mutation.
    private func outdentSection(at index: Int) {
        CollectionOutline.outdentSection(at: index, in: sortedEntries)
        try? modelContext.save()
    }

    /// The shared tail of every outline mutation: reindex `sortOrder` 0..n, normalize
    /// heading levels (no orphan jumps persist), and save — in that order, matching the
    /// iOS editor (`CollectionEditorView.finishOutlineMutation`). Reindexing must come
    /// FIRST: `CollectionOutline.normalize` linearizes by `sortOrder`, so running it
    /// against stale pre-mutation orders would reconstruct the old arrangement and
    /// silently no-op, persisting orphan levels. The numbering is `CollectionEntryOrdering.renumber`
    /// (#1416), which also numbers, after the outline, an entry added elsewhere that the outline has
    /// not followed yet.
    private func finishOutlineMutation() {
        CollectionEntryOrdering.renumber(sortedEntries, in: collection)
        CollectionOutline.normalize(sortedEntries)
        try? modelContext.save()
    }

    /// Writes the introduction onto the model, live. An effectively empty introduction
    /// stores `nil` in both fields, so exports omit the block entirely.
    private func saveIntroduction(rtf: Data?, plain: String) {
        let trimmed = plain.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            collection.introductionText = nil
            collection.introductionRichText = nil
        } else {
            collection.introductionText = plain
            collection.introductionRichText = rtf
        }
        typing.save(modelContext)
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItemGroup {
            // Composer v2 (§B): the unified pane toolbar — ＋ Add · Sort · ⚙ Collection · Export ·
            // inspector toggle. (The everyday collection picker is a leading `.navigation` item on
            // the root view.) Lifts the authoring verbs from the deleted CollectionRibbonView.
            Menu {
                // #1619: a smart collection takes none of the four hand-added kinds (its Contents says why); the
                // Apparatus blocks stay, since its exports build them over its search's documents.
                Button { showAddDocuments = true } label: {
                    Label(String(localized: "collection.ribbon.addDocuments", defaultValue: "Add Documents…"),
                          systemImage: "plus.rectangle.on.folder")
                }
                .disabled(!takesHandAddedEntries)
                Button { addStructuralEntry(kind: .heading) } label: {
                    Label(String(localized: "collection.add.heading", defaultValue: "Add Section Heading"),
                          systemImage: "number")
                }
                .disabled(!takesHandAddedEntries)
                Button { addStructuralEntry(kind: .prose) } label: {
                    Label(String(localized: "collection.add.prose", defaultValue: "Add Note Block"),
                          systemImage: "text.alignleft")
                }
                .disabled(!takesHandAddedEntries)
                Button { showAddHighlights = true } label: {
                    Label(String(localized: "collection.ribbon.addPassages", defaultValue: "Add Passages…"),
                          systemImage: "text.quote")
                }
                .disabled(orderedDocumentKeys.isEmpty || !takesHandAddedEntries)
                Divider()
                // #830: the macOS half of the collection entry point, absent until now. Reuses the
                // iOS menus' localization key so the three surfaces cannot state different things.
                Button {
                    Task {
                        do {
                            let docs = try await TripPacketSeed.resolve(
                                collection: collection, appState: appState,
                                modelContext: modelContext)
                            planPickerRequest = PlanPickerRequest(
                                documents: docs, includeSource: true, includeExternalRefs: true,
                                // The collection as every list row names it, and the plan after its trimmed name — an
                                // unnamed one makes an untitled plan (#1464 review, round 1).
                                basis: String(format: String(
                                    localized: "archiveVisit.basis.collection %@",
                                    defaultValue: "from the collection “%@”"),
                                    CollectionEditorNaming.listName(savedName: collection.name)),
                                suggestedName: collection.name.trimmingCharacters(in: .whitespacesAndNewlines))
                        } catch {
                            addToVisitError = CollectionSearchError.sentence(for: error)
                        }
                    }
                } label: {
                    Label(String(localized: "collection.addToVisit",
                                 defaultValue: "Add to Archives Visit…"),
                          systemImage: "building.columns")
                }
                // Content or a saved search — the same rule `canExport` applies (:848) and the
                // same one the iOS editor's gates now state. Excerpts carry real document
                // provenance; a smart collection resolves at build time (Phase 0).
                .disabled(orderedDocumentKeys.isEmpty
                          && !sortedEntries.contains { $0.entryKind == .excerpt
                              && !$0.volumeId.isEmpty && !$0.documentId.isEmpty }
                          && collection.savedSearchId == nil)
                Divider()
                Menu {
                    ForEach(CollectionGeneratedBlockType.allCases) { blockType in
                        Button { addGeneratedEntry(type: blockType) } label: {
                            Label(blockType.displayName, systemImage: blockType.systemImage)
                        }
                    }
                } label: {
                    Label(String(localized: "collection.add.apparatus", defaultValue: "Apparatus"),
                          systemImage: "list.bullet.rectangle")
                }
            } label: {
                Label(String(localized: "collection.ribbon.add", defaultValue: "Add"), systemImage: "plus")
            }
            .help(String(localized: "collection.ribbon.add.help",
                         defaultValue: "Add documents, a section heading, a note block, passages, or a generated apparatus block"))

            Menu {
                CollectionDateSortItems(sort: sortByDate)
            } label: {
                // Composer v2 §Export: the trigger reads "Sort" (the menu supplies the ⌄); the two
                // date-sort scopes live inside.
                Label(String(localized: "collection.sort.short", defaultValue: "Sort"),
                      systemImage: "arrow.up.arrow.down")
            }
            .accessibilityLabel(String(localized: "collection.sort.date.accessibility",
                                       defaultValue: "Sort by date"))
            .disabled(!offersDateSort)

            // L84: opened from its button, the popover brings no pointed part into view.
            Button { settingsReveal = nil; showCollectionSettingsPopover = true } label: {
                Label(String(localized: "collection.toolbar.settings", defaultValue: "Collection"),
                      systemImage: "gearshape")
            }
            .help(String(localized: "collection.toolbar.settings.help",
                         defaultValue: "Edit this collection’s name, front matter, and composition"))
            .popover(isPresented: $showCollectionSettingsPopover, arrowEdge: .top) {
                macCollectionSettingsPopover
            }

            Button { showExport = true } label: {
                Label(String(localized: "collection.toolbar.export", defaultValue: "Export…"),
                      systemImage: "square.and.arrow.up")
            }
            .help(String(localized: "collection.toolbar.export.help",
                         defaultValue: "Export this collection as a PDF, HTML page, or Word document — includes document text and any attached research notes"))
            // A smart collection (savedSearchId set) exports with zero static entries.
            .disabled(sortedEntries.isEmpty && collection.savedSearchId == nil)

            // Document inspector toggle — opens/closes the trailing inspector on the selected (or
            // first) document/heading entry.
            Button {
                if inspectedEntryId != nil {
                    inspectedEntryId = nil
                } else {
                    // Gate the target to the kinds the inspector supports (document/heading),
                    // exactly like the ↩ handler and the per-row ⓘ. `selectedEntryId` can be any
                    // kind (every outline row is `.tag`-selectable), so a prose/apparatus selection
                    // would otherwise open a blank document-shaped inspector; fall back to the first
                    // inspectable entry when the selection isn't one.
                    let selectedInspectable = selectedEntryId.flatMap { id in
                        sortedEntries.first { $0.id == id && isInspectable($0) }?.id
                    }
                    inspectedEntryId = selectedInspectable ?? sortedEntries.first { isInspectable($0) }?.id
                }
            } label: {
                Label(String(localized: "collection.toolbar.inspector", defaultValue: "Document Inspector"),
                      systemImage: "sidebar.trailing")
            }
            // Enabled only when there is an inspectable entry — otherwise the button would be a
            // silent no-op (a collection of only prose/apparatus rows has nothing to inspect, and
            // nor has a smart collection, whose documents and headings it leaves out).
            .disabled(!sortedEntries.contains { isInspectable($0) })
        }
    }

    // MARK: - Helpers

    /// Whether the entry inspector opens on `entry` — from ↩, the toolbar's Document Inspector or its fallback: a
    /// document or a section heading that Contents lists. Not a smart collection's entries from before its link
    /// (#1619, decision 22), which Contents lists apart and nothing the collection produces reads, so their overrides
    /// would change nothing; a smart collection has nothing to inspect.
    private func isInspectable(_ entry: CollectionEntry) -> Bool {
        (entry.entryKind == .document || entry.entryKind == .heading)
            && !SmartCollectionRule.leavesOut(entry.entryKind, savedSearchId: collection.savedSearchId)
    }

    private func notes(for entry: CollectionEntry) -> [ResearchNote] {
        allNotes.filter { $0.documentId == entry.documentId && $0.volumeId == entry.volumeId }
    }

    private func volumeTitle(for entry: CollectionEntry) -> String {
        let manifest = appState.manifestStore.catalogueEntries
        return manifest.first(where: { $0.volumeId == entry.volumeId })?.displayTitle ?? entry.volumeId
    }

    /// Numbers the outline `0..<n` in its order, and after it any entry the model holds that the outline has not
    /// followed yet (`CollectionEntryOrdering.renumber`, #1416), then saves.
    private func reindexEntries() {
        CollectionEntryOrdering.renumber(sortedEntries, in: collection)
        // Persist the new sort orders immediately so they survive the next render cycle.
        try? modelContext.save()
    }

    /// Whether this collection takes documents, headings, note blocks and passages added by hand: not when it is linked
    /// to a saved search (`SmartCollectionRule`, #1619). Read from the model, so a link made on another device counts.
    private var takesHandAddedEntries: Bool {
        SmartCollectionRule.takesHandAddedEntries(savedSearchId: collection.savedSearchId)
    }

    /// Opens *Same settings as…* with `entry` as the source (L47), or `nil` where the row offers none: a smart
    /// collection's documents take no settings of their own in an export (#1619), and with no other document there is
    /// nothing to give them to.
    private func sameSettingsAction(for entry: CollectionEntry) -> (() -> Void)? {
        guard takesHandAddedEntries,
              sortedEntries.contains(where: { $0.id != entry.id && $0.entryKind == .document }) else { return nil }
        return { sameSettingsRequest = CollectionSameSettingsRequest(sourceId: entry.id, headers: documentHeaders) }
    }

    /// Appends a structural entry (a section heading or a prose block) to the collection, through the append the iOS
    /// editor shares (`CollectionEntryOrdering.appendBlock`, #1416). Heading/prose entries carry empty document
    /// identifiers and use `text` (Phase 3a). A smart collection takes neither (#1619), and its outline is not
    /// renumbered and saved for nothing: a position written, even unchanged, stamps the entry modified.
    private func addStructuralEntry(kind: CollectionEntryKind) {
        guard CollectionEntryOrdering.appendBlock(kind: kind, to: collection, outline: &sortedEntries,
                                                  modelContext: modelContext) != nil else { return }
        reindexEntries()
    }

    /// Inserts a generated apparatus entry (Authoring Phase 6) at the block type's usual place, through the rule step 2
    /// ticks by (`CollectionApparatusRows.insert`, L44): a Chronology first, the others at the end, and the Note on the
    /// Text last. The entry stores only the block TYPE; it stays fully movable and deletable like a prose block afterwards.
    private func addGeneratedEntry(type: CollectionGeneratedBlockType) {
        CollectionApparatusRows.insert(type, into: collection, outline: &sortedEntries, modelContext: modelContext)
        reindexEntries()
    }

    /// Applies a whole apparatus from step 2 (L44): its shortcuts, its ticks and the one tap on its row, through
    /// `CollectionApparatusRows`, so this pane's outline stays in step with its rows; then renumbers and saves.
    private func applyApparatus(_ target: CollectionApparatusSettings) -> CollectionApparatusRows.Undo {
        let undo = CollectionApparatusRows.apply(target, to: collection, outline: &sortedEntries,
                                                 modelContext: modelContext)
        reindexEntries()
        return undo
    }

    /// Puts one of step 2's changes back (L44), then renumbers and saves.
    private func undoApparatus(_ undo: CollectionApparatusRows.Undo) {
        CollectionApparatusRows.undo(undo, collection: collection, outline: &sortedEntries, modelContext: modelContext)
        reindexEntries()
    }

    /// Appends document entries at the end of the entry list in the given order.
    /// Duplicates are allowed (A4) — repeats get an "Also in collection" badge instead
    /// of being silently skipped.
    ///
    /// - Returns: Whether the collection took them: `false` for a smart collection (#1619), so
    ///   the Add Documents sheet's commit confirms nothing it did not add.
    @discardableResult
    private func appendEntries(_ pairs: [(documentId: String, volumeId: String)]) -> Bool {
        CollectionDocumentDiscovery.appendEntries(
            pairs, collection: collection,
            sortedEntries: &sortedEntries, modelContext: modelContext)
    }

    /// Document keys appearing on more than one entry, for the "Also in collection"
    /// badge (A4). Cheap O(n) recompute over the pane-level entry list.
    private var duplicateDocumentKeys: Set<String> {
        CollectionDocumentDiscovery.duplicateDocumentKeys(in: sortedEntries)
    }

    /// Keys of every document currently in the collection, handed to the Add Documents
    /// sheet for its "In collection" row indicator.
    private var existingDocumentKeys: Set<String> {
        Set(sortedEntries.filter { $0.entryKind == .document }
            .map { CollectionDocumentDiscovery.documentKey(volumeId: $0.volumeId,
                                                           documentId: $0.documentId) })
    }

    /// Ordered (deduplicated) keys of the collection's document entries — scopes the
    /// Add Highlighted Passages sheet to this collection's documents, in reading order.
    private var orderedDocumentKeys: [String] {
        var seen: Set<String> = []
        return sortedEntries.filter { $0.entryKind == .document }
            .map { CollectionDocumentDiscovery.documentKey(volumeId: $0.volumeId,
                                                           documentId: $0.documentId) }
            .filter { seen.insert($0).inserted }
    }

    /// Appends excerpt entries (Authoring Phase 5) at the end of the entry list via the
    /// shared `CollectionExcerpts` factory, then saves — the excerpt sibling of
    /// `appendEntries`. A smart collection takes none, and nothing is saved (#1619).
    private func appendExcerpts(_ captures: [CollectionExcerptCapture]) {
        guard CollectionExcerpts.append(captures, to: collection,
                                        sortedEntries: &sortedEntries, modelContext: modelContext) else { return }
        try? modelContext.save()
    }

    /// Whether *Sort by Date* has documents to put in order (`CollectionDateSort.isOffered(for:savedSearchId:)`, L173):
    /// the toolbar's *Sort* and the Collection menu's.
    private var offersDateSort: Bool {
        CollectionDateSort.isOffered(for: sortedEntries, savedSearchId: collection.savedSearchId)
    }

    /// Sorts `sortedEntries` in ascending chronological order in the scope the reader chose, persists the new
    /// `sortOrder` values to SwiftData, and keeps what the sort did for its line and its *Undo* (L173).
    ///
    /// **Sort key hierarchy (most precise wins):**
    /// 1. Per-document `date_iso` from `document_dates` (loaded asynchronously at pane entry).
    ///    This gives individual-document precision within a volume — e.g. memoranda from
    ///    the same subseries sort correctly relative to each other.
    /// 2. Volume `dateRange.earliest` from the manifest. Used when a document isn't indexed
    ///    or genuinely lacks a date, so all documents from a later volume still sort after
    ///    those from an earlier volume.
    /// 3. `"9999"` sentinel — documents with no date information sort to the end.
    private func sortByDate(_ scope: CollectionDateSortScope) {
        let manifest = appState.manifestStore.catalogueEntries
        dateSort = CollectionDateSort.apply(scope, to: &sortedEntries, in: collection,
                                            documentDates: documentDates, manifest: manifest, after: dateSort)
        try? modelContext.save()
    }

    /// Puts back the order the reader had before *Sort by Date* (L173), and takes its line away.
    private func undoDateSort() {
        dateSort?.undo(outline: &sortedEntries, in: collection)
        dateSort = nil
        try? modelContext.save()
    }

    // MARK: - Committing edits (#1413's shape on the Mac)

    /// A binding to one of the pane's own field copies whose setter also commits the reader's edit to the collection:
    /// `commit` — a `CollectionEditorCommit` rule — writes that one field when the edit changes what is saved (trimmed,
    /// `nil` when empty, for text) and says whether it did, and a write is then saved once the reader pauses, or at once
    /// when they close the popover, leave the app or quit it, so it survives the app being closed (``SaveAfterTyping``,
    /// L192). Only the reader's edits come through here: `FrontMatterModelSync` follows a change made elsewhere by
    /// writing the copy directly, so following never commits anything. The iOS editor's `committing` is the same
    /// shape; this one records no active project, which the Mac pane never added. A text goes into `HeldText`, never
    /// straight into a field (R14).
    private func committing<Value>(_ field: Binding<Value>,
                                   _ commit: @escaping (Value) -> Bool) -> Binding<Value> {
        Binding(get: { field.wrappedValue }, set: { newValue in
            field.wrappedValue = newValue
            if commit(newValue) { typing.save(modelContext) }
        })
    }

    /// Commits the Note the popover's editor reports (#1449) — its plain text, the note being a plain `String?` — the
    /// way `committing` commits a bound field: the pane's copy follows the editor, and the collection's note is written,
    /// and saved, only when the edit changes it.
    private func commitNote(_ plain: String) {
        texts.note = plain
        if CollectionEditorCommit.text(plain, to: \.note, of: collection) { typing.save(modelContext) }
    }
}

extension CollectionDetailPane: Equatable {
    /// Whether two of the window's panes would draw the same (L192), its closures left out: they act on the window's own
    /// state, which a new one shares with the last.
    nonisolated static func == (one: Self, other: Self) -> Bool { one.inputs == other.inputs }
}

/// What the window hands ``CollectionDetailPane`` (L192), by what it is and not by its contents, which the pane reads for
/// itself.
private struct CollectionPaneInputs: Equatable, Sendable {
    /// The collection.
    let collection: ObjectIdentifier
    /// The notes, in order.
    let notes: [ObjectIdentifier]
    /// The tags, in order.
    let tags: [ObjectIdentifier]
    /// What the project banner says.
    let banner: MacCollectionManagerView.ProjectFilter?
}

/// The pane's copies of the collection's own texts (L192). An object, so that a letter in one draws the view that reads that
/// text again. They were four `@State`s of the pane's, and a letter in any of them drew the whole pane.
@MainActor
@Observable
private final class CollectionPaneTexts {
    /// The collection's name.
    var name: String
    /// Its note, printed on the title page.
    var note: String
    /// Its subtitle.
    var subtitle: String
    /// Its author line.
    var authorLine: String

    /// Copies of `collection`'s, a text it lacks empty.
    init(of collection: Collection) {
        name = collection.name
        note = collection.note ?? ""
        subtitle = collection.subtitle ?? ""
        authorLine = collection.authorLine ?? ""
    }
}

/// The window's title, the collection's name as the reader types it (L192): the one thing over the pane that a letter there
/// changes.
private struct CollectionPaneTitle: ViewModifier {
    /// The pane's texts.
    let texts: CollectionPaneTexts

    /// `content` under the collection's name.
    func body(content: Content) -> some View {
        let name = texts.name
        content
            .navigationTitle(CollectionEditorNaming.navigationTitle(savedName: name, isNewCollection: false))
    }
}

/// Follows what another writer changes in the collection's own fields (`FrontMatterModelSync`), with the bindings to the pane's
/// texts made here (L192). A binding reads the text as it's made, so made in the pane's body the four had each letter draw the
/// pane.
private struct CollectionPaneFollow: ViewModifier {
    /// The pane's texts.
    @Bindable var texts: CollectionPaneTexts
    /// Whether exports end with the colophon.
    @Binding var includeColophon: Bool
    /// Whether exports stamp the active project on the title page.
    @Binding var includeProjectProvenance: Bool
    /// Whether exports end with the query log.
    @Binding var includeMethodAppendix: Bool
    /// The collection followed.
    let collection: Collection

    /// `content`, with the pane's copies following the collection.
    func body(content: Content) -> some View {
        content.modifier(FrontMatterModelSync(
            collectionName: $texts.name,
            collectionNote: $texts.note,
            collectionSubtitle: $texts.subtitle,
            collectionAuthorLine: $texts.authorLine,
            includeColophon: $includeColophon,
            includeProjectProvenance: $includeProjectProvenance,
            includeMethodAppendix: $includeMethodAppendix,
            collection: collection))
    }
}

/// Its content, drawn as a view of its own (L192): what `content` reads draws this again, and not the form around it.
private struct DrawnApart<Content: View>: View {
    /// The content.
    @ViewBuilder let content: () -> Content

    var body: some View { content() }
}

/// The active project's name as the author line's prompt (suggestion only — never written to the model unless the
/// user types it). L92: the prompt only. As the field's title, which a Mac `Form` draws as the row's label, it
/// labelled the row, and named the field for VoiceOver, with the project's name (the Mac sitting of 2026-12-03, C1:
/// "A3c walk | Jane Doe"). A view of its own since L192, with the projects' query, so that the pane holds none.
private struct AuthorLinePrompt<Field: View>: View {
    /// The field, given its prompt.
    @ViewBuilder let field: (String) -> Field

    @Environment(AppState.self) private var appState
    /// Projects, for the active one's name.
    @Query(sort: \Project.name) private var allProjects: [Project]

    /// The prompt: the active project's name, else *Author*.
    private var prompt: String {
        if let pid = appState.activeProjectId,
           let project = allProjects.first(where: { $0.id == pid }),
           !project.name.isEmpty {
            return project.name
        }
        return String(localized: "collection.frontmatter.author.placeholder",
                      defaultValue: "Author")
    }

    var body: some View { field(prompt) }
}

/// Every saved search, one copy of each, newest first: what Link to Saved Search… offers and what names a smart
/// collection's search in the ⚙ popover (#1619 review). A view of its own since L192, so that the pane holds no query.
private struct SavedSearchesRead<Content: View>: View {
    /// What is drawn from the saved searches.
    @ViewBuilder let content: ([SavedSearch]) -> Content

    @Query(sort: \SavedSearch.createdAt, order: .reverse) private var allSavedSearchCopies: [SavedSearch]

    var body: some View { content(SavedSearch.oneCopyEach(allSavedSearchCopies)) }
}

/// Saves what the reader has typed in Collection settings at once (L192), where ``SaveAfterTyping`` would wait: when they
/// close the popover, leave the app for another or quit it, and when the pane goes.
///
/// AppKit says that the popover is closing. SwiftUI's `onDisappear` on its content comes too late: once the reader has typed
/// there, the content of a closed popover goes only with the window's next update, and in a hidden copy of the app that was
/// the next letter typed.
private struct SavesTypingAtOnce: ViewModifier {
    /// What waits.
    let typing: SaveAfterTyping

    /// `content`, with the four moments followed.
    func body(content: Content) -> some View {
        content
            .onReceive(NotificationCenter.default.publisher(for: NSPopover.willCloseNotification)) { _ in
                typing.saveNow()
            }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.willResignActiveNotification)) { _ in
                typing.saveNow()
            }
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in
                typing.saveNow()
            }
            .onDisappear { typing.saveNow() }
    }
}

// MARK: - MacEntryRow

/// A single **document** row in the collection's outline — a pure report (Collections
/// Manager M2, D3). Displays document number, header (loaded from `document_cache`), and
/// volume title, plus the shared read-only `entryStatusChips` (body depth, note count or
/// "Notes off", override flags). All per-document editing — body depth and per-note
/// selection — lives in the trailing `CollectionEntryInspector` column, not the row; the
/// row's earlier inline note previews and multi-note picker are gone. Provides:
/// - A delete button that removes this entry from the collection
/// - A book, *Open in Reader*, and a globe, *Open on history.state.gov*, which open the document in the app's reader
///   and on the published site (L92; answer 149)
/// - An ⓘ button that shows the entry in the pane's trailing `.inspector` column
///   (UI audit B8 — previously a modal sheet that blocked the outline)
/// - Move Up / Move Down as VoiceOver actions + context-menu items (UI audit A4)
/// - **Same Settings for Others…** in the same menu and as a VoiceOver action (L47): this document's settings given
///   to others of the collection
///
/// The document number is the volume's printed one (#1406): "Document 373a" for `d373a`, which
/// used to show its raw id because only `d` + an integer read as a number.
private struct MacEntryRow: View {

    @Binding var entry: CollectionEntry
    let availableNotes: [ResearchNote]
    let volumeTitle: String
    /// Document header fetched from `document_cache` by `CollectionDetailPane`.
    let documentHeader: String?
    /// The printed document number the index stores (`document_cache.document_number`), fetched
    /// by `CollectionDetailPane`; `nil` when the document is not indexed. No default, so the
    /// row's one construction site cannot leave it out and silently show `eta_d1` and `appA`
    /// rows by their raw ids again — no test draws this macOS-only row, and the compiler is the
    /// guard (#1406 review).
    let printedNumber: String?
    /// Whether this document appears on more than one entry of the collection — shows
    /// the subtle "Also in collection" badge (A4, duplicates allowed).
    var isDuplicate: Bool = false
    /// Toggles this entry in the pane's inspector column (UI audit B8): the ⓘ button
    /// calls it, and `CollectionDetailPane` shows/retargets/closes the trailing
    /// `CollectionEntryInspector` accordingly.
    let onInspect: () -> Void
    /// Opens this entry in the app's reader (#755 / audit M-19). The external history.state.gov
    /// button beside it stays — the published text is a legitimately different destination — but it
    /// was the ONLY open on the row, which made the app's own reader unreachable from a collection.
    let onOpenDocument: () -> Void
    let onDelete: () -> Void
    /// Moves the row one visible position up (UI audit A4); `nil` omits the action.
    var onMoveUp: (() -> Void)? = nil
    /// Moves the row one visible position down (UI audit A4); `nil` omits the action.
    var onMoveDown: (() -> Void)? = nil
    /// Opens *Same settings as…* with this document as the source (L47); `nil` omits the item and the action.
    var onSameSettings: (() -> Void)? = nil

    @Environment(\.openURL) private var openURL

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            // Document info column
            VStack(alignment: .leading, spacing: 2) {
                // A title of the author's leads, with the volume's heading under it, as every export
                // prints a titled document (L34, J38); the document's number then joins the volume line.
                Text(titleOverride ?? documentLabel)
                    .font(.body)

                if let header = documentHeader, !header.isEmpty {
                    Text(header)
                        .font(.callout)
                        .foregroundStyle(titleOverride == nil ? .primary : .secondary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Text(titleOverride == nil ? volumeTitle : "\(documentLabel) · \(volumeTitle)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)

                // Duplicate marker (A4): the same document appears on another entry.
                if isDuplicate {
                    Label(String(localized: "collection.entry.duplicate",
                                 defaultValue: "Also in collection"),
                          systemImage: "doc.on.doc")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                // Read-only status chips (Collections Manager M2, D3): the row is now a
                // pure report — body depth, note count, and override flags project the
                // inspector's state so the list stays scannable. All editing is in the ⓘ
                // inspector.
                BreadcrumbFlowLayout(horizontalSpacing: 4, verticalSpacing: 4) {
                    entryStatusChips(entry: entry, availableNoteCount: availableNotes.count)
                }
                .padding(.top, 2)
            }

            Spacer()

            // Action controls
            HStack(spacing: 6) {
                // Document Configure (Composer v2 §D) — a labeled pill, not a bare ⓘ glyph; opens
                // (or retargets/closes) the trailing Document inspector column (B8).
                ConfigurePill(action: onInspect)
                    .help(String(localized: "collection.entry.inspect.help",
                                 defaultValue: "Show this document’s notes, highlights, tags, and provenance in the inspector panel — click again to close it"))

                // Open in the app's reader (#755) — placed BEFORE the external link, because the
                // in-app document (with its notes, highlights and cross-references) is what a
                // researcher reviewing their own collection almost always wants.
                // L92 (D3; the owner's "Distinct icons", answer 149): a book, and the globe beside it, where a page and
                // an arrow out of a square told the two apart only by their help, and VoiceOver read the symbols' own
                // names, "Book With Visible Pages" and "Up-Right Arrow In A Square".
                Button {
                    onOpenDocument()
                } label: {
                    Image(systemName: "book")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "collection.entry.openInApp.accessibility",
                                           defaultValue: "Open in Reader"))
                .help(String(localized: "collection.entry.openInApp.help",
                             defaultValue: "Open this document in FRUS Explorer"))

                // Open on history.state.gov
                Button {
                    if let url = URL(string:
                        "https://history.state.gov/historicaldocuments/\(entry.volumeId)/\(entry.documentId)"
                    ) {
                        openURL(url)
                    }
                } label: {
                    Image(systemName: "globe")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "collection.entry.openExternal.accessibility",
                                           defaultValue: "Open on history.state.gov"))
                .help(String(localized: "collection.entry.openExternal.help",
                             defaultValue: "Open this document on history.state.gov"))

                // Delete from collection
                Button(role: .destructive) {
                    onDelete()
                } label: {
                    Image(systemName: "trash")
                        .foregroundStyle(.red.opacity(0.6))
                }
                .buttonStyle(.plain)
                // L19 (MAC-2): the row's own words, which every row's trash now takes by its kind.
                .accessibilityLabel(CollectionEntryDeletion.trashLabel(for: .document))
                .help(CollectionEntryDeletion.trashHelp(for: .document))
            }
            .padding(.top, 2)
        }
        .padding(.vertical, 4)
        // L47: one menu, Same Settings for Others… over the move items (a second `.contextMenu` would stand over the
        // first), with each item a VoiceOver action as well.
        .contextMenu {
            if let onSameSettings {
                Button(action: onSameSettings) {
                    Label(CollectionSameSettingsSheet.actionTitle, systemImage: "square.on.square")
                }
            }
            entryMoveContextMenuItems(onMoveUp: onMoveUp, onMoveDown: onMoveDown)
        }
        .modifier(SameSettingsAccessibilityAction(action: onSameSettings))
        .entryMoveControls(onMoveUp: onMoveUp, onMoveDown: onMoveDown, includesContextMenu: false)
    }

    // MARK: - Helpers

    /// The row's document label — "Document N" with the volume's printed number, "Unnumbered (d710a-1)" for a
    /// document the volume prints without one (#1493), else the raw id (`CitableDocumentNumber.rowLabel`, #1406).
    private var documentLabel: String {
        CitableDocumentNumber.rowLabel(printed: printedNumber, documentId: entry.documentId)
    }

    /// The entry's title of the author's, trimmed, or `nil` where none is given (L34, J38).
    private var titleOverride: String? {
        let title = entry.titleOverride?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return title.isEmpty ? nil : title
    }
}

// MARK: - One copy of each note (#1791)

extension MacCollectionManagerView {
    /// Every note, one copy of each however many are stored under its id (`DuplicateCopies`),
    /// newest first: what the detail pane's entries, note pickers and exports read.
    private var allNotes: [ResearchNote] { ResearchNote.oneCopyEach(allNoteCopies) }
}

#endif
