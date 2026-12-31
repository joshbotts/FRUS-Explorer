// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Combine
import SwiftUI
import SwiftData

// MARK: - SearchFilterView

/// Sheet presenting all advanced search filters.
///
/// Extracted from `SearchView.filterPanel` in Session 62 (F-002) to support
/// the `.searchable`-based search bar. All filter logic and bindings are identical;
/// the presentation model changes from an inline expandable VStack to a sheet.
///
/// ## Presentation
/// - **iOS**: sheet with `.medium, .large` detents. The fields are the search's own, so the chips above the
///   results change as they are edited; the search on screen runs again when the sheet closes, by Done or a
///   swipe, if they changed (`SearchView.filterSheetDismissed()`, the review's IPS-1). Until then "filters apply
///   on dismiss" was this comment's claim alone: nothing ran
/// - **macOS**: live popover anchored to the Search window's "Advanced…" button
///   (UI audit C4) — edits apply to the result list immediately (the presenter
///   observes `SearchViewModel.advancedFilterSignature`); Done just closes the
///   popover, as does clicking anywhere outside it
///
/// ## Person
/// A name typed here offers people, as the People window lists them, and a pick filters to that person in every volume
/// (`SearchViewModel.filterByPerson(_:)`). Until #2210 it offered each volume's own entry for the name and filtered by
/// that entry's id, which other volumes give to other people. What is typed and what it finds (`personSearchText`,
/// `foundPeople`) are this view's alone.
///
/// ## Toolbar
/// - **Done** (confirmationAction) — always visible; dismisses the sheet, and on iOS the host then runs a
///   search on screen again if the filters changed
/// - **Clear** (cancellationAction) — visible only when `vm.hasActiveFilters(in:)` says a filter this search reads is set;
///   clears all filter fields and the person search text
///
/// ## Removed Advanced-Text Controls (Session 2026-06-08)
/// The Phrase, Prefix-wildcard, Excluded-terms fields and the Keyword-mode (AND/OR)
/// picker were removed from this sheet — `FTS5InlineQueryParser` now lets users
/// express all four directly in the main search box (`"phrase"`, `term*`, `-word`,
/// `OR`). The underlying `SearchViewModel` properties they bound to (`phrase`,
/// `prefixWildcard`, `excludedTermsText`, `booleanMode`) are retained, but only as
/// legacy/backward-compatibility state restored from `SavedSearch`/`pendingSearch`
/// snapshots created before this change — they are no longer user-editable here.
///
/// Version history:
///   1.0 — Session 62: extracted from SearchView.filterPanel (F-002)
///   1.1 — Session 2026-06-08: removed Advanced Text section (Phrase, Prefix
///          wildcard, Excluded terms, Keyword-mode picker) — superseded by
///          `FTS5InlineQueryParser` inline syntax in the main search box
///   1.2 — Session 163: added the Volume & Subseries scope section — two combining
///          multi-select pickers (iOS push-in `NavigationLink` lists; macOS inline
///          `DisclosureGroup` checkboxes) writing `vm.selectedSubseriesIds` /
///          `vm.selectedVolumeIds`. Shown only when `vm.availableVolumes` is non-empty.
///   1.3 — Session 2026-07-04 (macOS UI audit C4): macOS presentation changed from a
///          modal sheet to a live popover (view content unchanged — the popover host
///          drives live application; `dismiss()` closes the popover)
///   1.4 — 2026-11-15: #1905 (L15) — *By Subject*, *Filter by subject…*; both subject footers lead with the caption
///   1.5 — 2026-11-15: #1918 (L18, IPS-1) — the header says what the iOS sheet's closing does; the view is unchanged
///   1.6 — 2026-11-29: L66 — the working corpora's footer names Browse beside Settings, where corpora are combined
///   1.7 — 2026-11-29: L73 — the two date pickers are keyed by `SearchViewModel.dateRangeRevision`, each under a key of
///          its own, since in the Mac's `Form` two rows under one key drew the second as the first; so a hand-off with the
///          popover open draws the days the filter holds, where From drew a day of the range before
///   1.8 — 2026-12-04: #2160 (L99) — the date section is in the view model's zone (`dateRangeTimeZone`), and a change
///          of the system's zone makes its two pickers again (`deviceTimeZoneChanged()`), so each shows the day the filter
///          holds, which a change of zone no longer moves
///   1.9 — 2026-12-12: L124 — *Person* offers people rather than one volume's entry for a name (#2210), and *My Volume
///          Scopes* says how many scopes it holds, where it called them selected (#2242)
///   1.10 — 2026-12-13: L124 — on iPhone and iPad, *Person*'s field comes to the top of the form over the people it finds,
///          which the keyboard covered
///   1.11 — L131 (#2235): a subseries' count of volumes groups its digits
///   1.12 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
///   1.13 — 2026-12-21 (row L169, the owner's answer 728): the period after a name no list holds goes inside its
///         closing quotation mark
///   1.14 — 2026-12-22 (row L170, the owner's answer 789): Search Scope is here for a Keywords search alone, the only one
///         that reads it, by the engine the host passes (`searchMode`)
///   1.15 — 2026-12-22 (row L170, the owner's answers 822 and 832): *Document Type* says what *Documents only* leaves out
///   1.16 — 2026-12-23 (row L170, the owner's answer 857): the help under the two days says what they find. It said that a
///         month or a year is treated as January 1, which the index hasn't done since its version 5
///   1.17 — 2026-12-23 (row L170, the owner's answers 860 and 865): *Document Type* is a menu on an iPhone and in a narrow iPad window,
///         where three segments cut *Editorial notes only* short, and a list of its three names there at the largest text sizes
///   1.18 — 2026-12-28 (row L184, #2371): a question asked of a held list that words found has *Include front matter*, under
///         *Search Scope*'s heading, and what *Documents only* leaves out. Since 1.14 it had neither, though both change that list
///   1.19 — 2026-12-30 (row L194): a working corpus is told from another by its record, so of two with one name only the one
///         applied has the check mark, its source and the warning. A collection or a saved search that a chart or a word cloud
///         opened Search inside is named, over a button that leaves it
///   1.20 — 2026-12-31 (row L195, the owner's answer 1042): so are the documents that a search was saved with, and the ones it
///         leaves out
struct SearchFilterView: View {

    @Bindable var vm: SearchViewModel

    /// The engine the host's search runs on, which decides whether the panel has its *Search Scope* section: a Keywords
    /// search reads those choices, and a Meaning search reads none of them (the owner's answer 789).
    ///
    /// The host's, never `vm`'s: on the Mac `vm` is the panel's own view model, whose `searchMode` nothing sets. While a
    /// list is held it is the engine the field runs (`SearchLayerDirection.fieldEngine`), so words looked for in a held
    /// Meaning list have the section, and a question asked of a held keyword list has one switch of it, front matter
    /// (``frontMatterSection``).
    let searchMode: SearchMode

    /// Whether the window that Filters opened over is a narrow one: an iPhone's, or an iPad's too narrow for two columns.
    ///
    /// The host says so, because Filters can't tell. It's a sheet, and on an iPad a sheet reports a compact width over the widest
    /// window. The Mac's panel has no *Document Type*, the only section that asks.
    var windowIsCompact = false

    /// The query to count user tags against, or `nil` to show no counts.
    ///
    /// Supplied by the host because on macOS `vm` is the filter sheet's own view model and
    /// does not carry the search's keywords — see `SearchViewModel.loadUserTagCounts`.
    /// Which set the My Tags counts describe, or `nil` for none (#1310).
    ///
    /// Frozen by the host when its search completed. The panel neither derives it nor reads the
    /// live query: deriving it here is how the counts came to describe a keyword AND of a question
    /// the reader asked the semantic route.
    var tagCountScope: UserTagCountScope? = nil

    /// The host's `executedSearchVersion`, so the counts recount when a SEARCH runs (#1310).
    ///
    /// Keyed into the task beside the tag count: the Mac's popover stays open across a new search,
    /// and without this it kept the previous query's numbers.
    var tagCountVersion: Int = 0
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    /// The reader's text size, which decides whether *Document Type* can be a menu (``documentTypeSection``).
    @Environment(\.dynamicTypeSize) private var textSize
    /// Where a saved search keeps the person the reader chose for it.
    @Environment(\.modelContext) private var modelContext

    /// User-defined volume scopes (#258), live via @Query so newly created/synced scopes
    /// appear in the picker without plumbing. (Per the sketch's corrected §4 contract this
    /// re-renders the MENU only — an applied scope is a seeded snapshot.)
    @Query(sort: \CustomVolumeScope.name) private var customScopes: [CustomVolumeScope]
    @Query(sort: \WorkingCorpus.name) private var workingCorpora: [WorkingCorpus]
    /// The corpus that refused to apply, so the refusal is visible rather than a dead tap.
    @State private var refusedCorpusId: UUID?
    /// Name of the scope whose apply attempt found no indexed members (the inline warning),
    /// or `nil`. Cleared on a successful apply. Shared by the custom-scope and subject-facet
    /// rows — both seed the volume picker through the same #258 indexed-resolution guard.
    @State private var scopeWarningName: String?

    /// Whether the two-level subject-category facet picker is presented (#308 Phase 1).
    @State private var showSubjectFacet = false
    /// The label of the currently-applied subject facet (category or "category · sub-category"),
    /// or `nil`. Snapshot semantics like custom scopes: a label, not a live query field.
    @State private var subjectFacetLabel: String?
    /// The exact volume selection the subject facet seeded, or `nil` when no facet is applied.
    /// Lets the stale-clear `onChange` distinguish the facet's OWN seeding (which must not clear
    /// the label it just set — `onChange` fires after the whole apply transaction) from a manual
    /// picker edit / Clear Filters / custom-scope apply (which must clear it: the label would
    /// otherwise keep describing a selection that no longer matches it).
    @State private var subjectFacetSeededIds: [String]?

    /// The name typed in the Person field.
    @State private var personSearchText = ""
    /// The people a typed name finds, and what to say under them; `nil` until a name has been looked up.
    @State private var foundPeople: (people: [PersonNameMatch], note: String?)?
    /// Whether the Person field has the keyboard.
    @FocusState private var personFieldIsFocused: Bool

    /// This surface's persisted snippet-length override (#189-C); `0` follows the global default.
    @AppStorage(SearchDefaults.snippetLineCountMainOverrideKey) private var mainSnippetOverride = 0

    /// Sort direction for the *unselected* portion of the volume/subseries pickers (#377).
    /// Volume/subseries ids are year-prefixed, so ascending = oldest first. Selected items
    /// always float to the top (in chronological order) regardless.
    @State private var volumeSortAscending = true

    var body: some View {
        #if os(macOS)
        macBody
        #else
        iOSBody
        #endif
    }

    // MARK: - macOS Body
    // NavigationStack inside a macOS sheet can push Form content outside the visible
    // bounds. Use a plain VStack with explicit button bar instead.

    #if os(macOS)
    private var macBody: some View {
        VStack(spacing: 0) {
            HStack {
                Text(String(localized: "search.filters.title", defaultValue: "Filters"))
                    .font(.headline)
                Spacer()
                if vm.hasActiveFilters(in: searchMode) {
                    Button(String(localized: "search.filters.clear", defaultValue: "Clear"),
                           role: .destructive) {
                        clearAllFilters()
                    }
                    .foregroundStyle(.red)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 12)

            Divider()

            Form {
                if showProjectScopeSection          { projectScopeSection }
                dateRangeSection
                // Working corpora ABOVE volume scopes: it is the section users could not find,
                // and with only the project picker and a collapsed date row above it, its header
                // clears the fold in every configuration. Person ABOVE document type because it
                // is the sole editor of its filter on macOS (the Type chip in the search bar is
                // not), and because it holds this Form's ONLY TextField — keeping it high limits
                // how far an initial first responder can scroll the panel.
                appliedSetSection
                if showVolumeScopeSections          { workingCorpusSection }
                if showVolumeScopeSections          { customScopeSection }
                if showVolumeScopeSections          { subjectFacetSection }
                if showVolumeScopeSections          { volumeScopeSectionMac }
                personSection
                // `documentTypeSection` is DELIBERATELY ABSENT on macOS (M-4 §5). The Search
                // window's token row is now the editor for document type, and the comment above —
                // "the Type chip in the search bar is not [the editor]" — describes the state
                // before it: three chips that set the filter but explained nothing. The token's
                // menu carries the same three options and the same three tooltips.
                //
                // This is the one intentional divergence between the two bodies, and
                // `FilterPanelCollapseTests` is updated to say so rather than being worked around.
                if !vm.availableUserTags.isEmpty    { userTagsSection }
                if searchMode == .keywords          { scopeSection }
                resultPreviewSection
            }
            .formStyle(.grouped)
            .sheet(isPresented: $showSubjectFacet) {
                SubjectCategoryFacetPicker { ids, label in applySubjectFacet(ids, label: label) }
            }
            // Stale-clear on the Form (not inside a gated section) so it runs for every user.
            .onChange(of: vm.selectedVolumeIds) { _, newIds in clearStaleScopeState(newVolumeIds: newIds) }
            .onChange(of: vm.selectedSubseriesIds) { _, newIds in
                scopeWarningName = nil
                // A manual subseries pick means the facet label no longer describes the filter;
                // the facet's own apply only ever CLEARS subseries (newIds empty), so skip that.
                if !newIds.isEmpty { subjectFacetLabel = nil; subjectFacetSeededIds = nil }
            }

            Divider()

            HStack {
                Spacer()
                Button(String(localized: "search.filters.done", defaultValue: "Done")) {
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
        }
        .frame(minWidth: 420, minHeight: 480)
    }
    #endif

    // MARK: - iOS Body

    private var iOSBody: some View {
        NavigationStack {
            Form {
                if showProjectScopeSection          { projectScopeSection }
                dateRangeSection
                // Working corpora ABOVE volume scopes: it is the section users could not find,
                // and with only the project picker and a collapsed date row above it, its header
                // clears the fold in every configuration. Person ABOVE document type because it
                // is the sole editor of its filter on macOS (the Type chip in the search bar is
                // not), and because it holds this Form's ONLY TextField — keeping it high limits
                // how far an initial first responder can scroll the panel.
                appliedSetSection
                if showVolumeScopeSections          { workingCorpusSection }
                if showVolumeScopeSections          { customScopeSection }
                if showVolumeScopeSections          { subjectFacetSection }
                if showVolumeScopeSections          { volumeScopeSectioniOS }
                personSection
                documentTypeSection
                if !vm.availableUserTags.isEmpty    { userTagsSection }
                if searchMode == .keywords          { scopeSection }
                #if os(iOS)
                if searchMode == .meaning, vm.listCanHoldFrontMatter(in: .meaning) { frontMatterSection }
                #endif
                resultPreviewSection
                if vm.hasActiveFilters(in: searchMode) { clearSection }
            }
            .modifier(PersonFieldAboveItsPeople(isListing: foundPeople != nil))
            .sheet(isPresented: $showSubjectFacet) {
                SubjectCategoryFacetPicker { ids, label in applySubjectFacet(ids, label: label) }
            }
            // Stale-clear on the Form (not inside a gated section) so it runs for every user.
            .onChange(of: vm.selectedVolumeIds) { _, newIds in clearStaleScopeState(newVolumeIds: newIds) }
            .onChange(of: vm.selectedSubseriesIds) { _, newIds in
                scopeWarningName = nil
                // A manual subseries pick means the facet label no longer describes the filter;
                // the facet's own apply only ever CLEARS subseries (newIds empty), so skip that.
                if !newIds.isEmpty { subjectFacetLabel = nil; subjectFacetSeededIds = nil }
            }
            .navigationTitle(
                String(localized: "search.filters.title", defaultValue: "Filters")
            )
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "search.filters.done",
                                  defaultValue: "Done")) {
                        dismiss()
                    }
                }
                if vm.hasActiveFilters(in: searchMode) {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(String(localized: "search.filters.clear",
                                      defaultValue: "Clear"),
                               role: .destructive) {
                            clearAllFilters()
                        }
                    }
                }
            }
        }
        // iOS sheet sizing only — macOS sizes `macBody` via `.frame(...)`. Guarded for
        // consistency with the other detent sheets (and to keep the iOS-only modifier
        // out of the macOS build, where `iOSBody` is compiled but never presented).
        #if os(iOS)
        .presentationDetents([.medium, .large])
        #endif
    }

    // MARK: - Result Preview (#189-C)

    /// Per-surface snippet-length override for the main search results — "Follow global" defers
    /// to the Settings default.
    private var resultPreviewSection: some View {
        Section {
            SnippetLengthOverridePicker(override: $mainSnippetOverride)
        } header: {
            Text(String(localized: "search.filter.resultPreview.header", defaultValue: "Result Preview"))
        } footer: {
            Text(String(localized: "search.filter.resultPreview.footer",
                        defaultValue: "How many lines of a document’s text each result on this screen shows."))
        }
    }

    // MARK: - Date Range

    // MARK: - Project Scope (#377 Phase 2)

    /// Whether the **History** scope option is offered — the active project has engaged
    /// documents, or History is currently selected (so the control never vanishes while it
    /// is the reason results are gated).
    private var showHistoryOption: Bool {
        !vm.projectEngagedDocumentKeys.isEmpty || vm.projectScope == .history
    }

    /// Whether the **Focus** scope option is offered — the active project has focus subjects
    /// that resolve to volumes, or Focus is currently selected (#377 Phase 2b).
    private var showFocusOption: Bool {
        !vm.projectFocusVolumeIds.isEmpty || vm.projectScope == .focus
    }

    /// Whether to show the project-scope picker at all: whenever either project mode is
    /// available, or a non-`off` scope is active (so the way back to "Entire corpus" is
    /// always in reach).
    private var showProjectScopeSection: Bool {
        showHistoryOption || showFocusOption || vm.projectScope != .off
    }

    /// Whether the manual volume-scoping sections (custom scope, subject facet, volume/
    /// subseries pickers) show. They appear in every scope, including **Focus** — a manual
    /// volume selection (or an applied custom scope) *overrides* the subject-derived Focus
    /// scope, so the researcher can steer discovery by their own volumes instead of the
    /// project's subjects (#377 Phase 2b, owner refinement).
    private var showVolumeScopeSections: Bool {
        !vm.availableVolumes.isEmpty
    }

    /// Scopes the search to the active project — **History** (its engaged documents) or
    /// **Focus** (the volumes its subjects define, optionally excluding already-engaged
    /// documents). See the `show*Option` helpers for which modes are offered.
    private var projectScopeSection: some View {
        Section {
            Picker(
                String(localized: "search.projectscope.label", defaultValue: "Scope"),
                selection: $vm.projectScope
            ) {
                Text(String(localized: "search.projectscope.off",
                            defaultValue: "Entire corpus"))
                    .tag(ProjectSearchScope.off)
                if showHistoryOption {
                    Text(String(localized: "search.projectscope.history", defaultValue: "History"))
                        .tag(ProjectSearchScope.history)
                }
                if showFocusOption {
                    Text(String(localized: "search.projectscope.focus", defaultValue: "Focus"))
                        .tag(ProjectSearchScope.focus)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityLabel(
                String(localized: "search.projectscope.a11y", defaultValue: "Project search scope")
            )

            if vm.projectScope == .focus {
                Toggle(
                    String(localized: "search.projectscope.onlynew",
                           defaultValue: "Only new to this project"),
                    isOn: $vm.projectOnlyNew
                )
            }
        } header: {
            Text(vm.projectScopeName
                 ?? String(localized: "search.section.projectscope", defaultValue: "Project"))
        } footer: {
            projectScopeFooter
        }
    }

    /// A scope-specific explanation under the picker.
    @ViewBuilder
    private var projectScopeFooter: some View {
        switch vm.projectScope {
        case .history:
            let n = vm.projectEngagedDocumentKeys.count
            Text(CountCopy.phrase(n,
                                  one: String(localized: "search.projectscope.footer.history.one",
                                              defaultValue: "History limits results to the 1 document you’ve collected, annotated, or opened in this project."),
                                  many: String(localized: "search.projectscope.footer.history.other",
                                               defaultValue: "History limits results to the %@ documents you’ve collected, annotated, or opened in this project.")))
        case .focus:
            // A manual volume selection overrides the subject-derived scope (owner
            // refinement); the footer names whichever is driving the search.
            let usingManual = !vm.effectiveVolumeIds.isEmpty
            let count = usingManual ? vm.effectiveVolumeIds.count : vm.projectFocusVolumeIds.count
            let volumesClause: String = usingManual
                ? (CountCopy.phrase(count,
                                    one: String(localized: "search.projectscope.focus.manual.one",
                                                defaultValue: "your 1 selected volume"),
                                    many: String(localized: "search.projectscope.focus.manual.other",
                                                 defaultValue: "your %@ selected volumes")))
                : (CountCopy.phrase(count,
                                    one: String(localized: "search.projectscope.focus.subjects.one",
                                                defaultValue: "the 1 volume your project’s subjects define"),
                                    many: String(localized: "search.projectscope.focus.subjects.other",
                                                 defaultValue: "the %@ volumes your project’s subjects define")))
            Text(vm.projectOnlyNew
                 ? String(localized: "search.projectscope.footer.focus.onlynew",
                          defaultValue: "Focus searches \(volumesClause), excluding documents you’ve already engaged.")
                 : String(localized: "search.projectscope.footer.focus",
                          defaultValue: "Focus searches \(volumesClause)."))
        case .off:
            Text(String(localized: "search.projectscope.footer.off",
                        defaultValue: "Choose History to search only what you’ve engaged, or Focus to discover across the volumes your project’s subjects define."))
        }
    }

    /// What the two days find, which stands under them. A document has a first day and a last in the index, and the filter
    /// asks for one whose first is no later than *To* and whose last is no earlier than *From*.
    static var dateRangeNote: String {
        String(localized: "search.daterange.help.v2",
               defaultValue: "Documents with no date the app can read are left out. One dated to a span is found when any of its days is in your range. Most editorial notes have a span, often all the years their volume covers.")
    }

    private var dateRangeSection: some View {
        Section {
            Toggle(
                String(localized: "search.daterange.toggle",
                       defaultValue: "Limit by date"),
                isOn: $vm.dateRangeEnabled
            )
            // A picker made before the system's zone changed shows its old date in the new zone, the day before or after
            // the day the filter holds, so both are made again (#2160). On the main queue: the action is the view's.
            .onReceive(NotificationCenter.default.publisher(for: .NSSystemTimeZoneDidChange)
                .receive(on: DispatchQueue.main)) { _ in
                vm.deviceTimeZoneChanged()
            }
            if vm.dateRangeEnabled {
                DatePicker(
                    String(localized: "search.daterange.start",
                           defaultValue: "From"),
                    selection: $vm.dateRangeStart,
                    in: ...vm.dateRangeEnd,
                    displayedComponents: .date
                )
                .id("from \(vm.dateRangeRevision)")
                DatePicker(
                    String(localized: "search.daterange.end",
                           defaultValue: "To"),
                    selection: $vm.dateRangeEnd,
                    in: vm.dateRangeStart...,
                    displayedComponents: .date
                )
                .id("to \(vm.dateRangeRevision)")
                Text(Self.dateRangeNote)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text(String(localized: "search.section.daterange",
                        defaultValue: "Date Range"))
        }
        // The pickers show and set their days in the zone the view model makes their dates in, so the two never differ.
        .environment(\.timeZone, vm.dateRangeTimeZone)
    }

    // MARK: - Document Type

    /// The three choices, with what *Documents only* leaves out under them in a Keywords search, whichever is chosen, so
    /// that a reader sees it before choosing. A Meaning search finds no front matter, so there is less to say there.
    ///
    /// They're segments where the window is wide, and a menu where it's narrow. *Editorial notes only* needs 119 points, and a
    /// third of the row on an iPhone 17 is 113, so as a segment it read "Editorial notes…".
    ///
    /// At the accessibility text sizes a narrow window has each name on a row of its own, with a checkmark at the one chosen. The
    /// name wraps there, and a form's row has no room for a menu whose choice does (iOS 27.0): in its own style the choice is cut
    /// in the middle, "Editoria…tes only", and in the menu style the row is a line too short, so the letters lose their edges.
    private var documentTypeSection: some View {
        Section {
            if windowIsCompact, textSize.isAccessibilitySize {
                documentTypePicker.pickerStyle(.inline).labelsHidden()
            } else if windowIsCompact {
                // A menu, as *Preview length* is below it, in the style a form gives a picker. Its own name and choice are what
                // VoiceOver reads. A label added here, as the segments have, takes the place of both.
                documentTypePicker.pickerStyle(.automatic)
            } else {
                documentTypePicker
                    .pickerStyle(.segmented)
                    .accessibilityLabel(
                        String(localized: "search.doctype.a11y",
                               defaultValue: "Document type filter")
                    )
            }
        } header: {
            Text(String(localized: "search.section.doctype",
                        defaultValue: "Document Type"))
        } footer: {
            // What *Documents only* leaves out besides editorial notes, wherever the list can hold it.
            if vm.listCanHoldFrontMatter(in: searchMode) { Text(DocumentTypeFilter.documentsOnlyNote) }
        }
    }

    /// The choice itself, in whichever style ``documentTypeSection`` gives it.
    private var documentTypePicker: some View {
        Picker(
            String(localized: "search.doctype.label",
                   defaultValue: "Document type"),
            selection: $vm.documentTypeFilter
        ) {
            ForEach([DocumentTypeFilter.all, .documentsOnly, .editorialNotesOnly], id: \.self) { choice in
                Text(choice.searchName).tag(choice)
            }
        }
    }

    // MARK: - Person

    private var personSection: some View {
        Section {
            TextField(
                String(localized: "search.personref.placeholder",
                       defaultValue: "Search by person name…"),
                text: $personSearchText
            )
            .autocorrectionDisabled()
            #if os(iOS)
            .textInputAutocapitalization(.never)
            #endif
            .accessibilityLabel(
                String(localized: "search.personref.a11y",
                       defaultValue: "Person name search")
            )
            .focused($personFieldIsFocused)
            // A name left in the field is looked up again when the index gathers its people afresh.
            .task(id: [personSearchText, String(appState.personRollupGeneration)]) { await findPeople() }
            #if os(iOS)
            .id(PersonFieldAboveItsPeople.fieldID)
            #endif

            if let foundPeople {
                ForEach(foundPeople.people) { match in
                    PersonMatchRow(match: match) { pick(match) }
                }
                if let note = foundPeople.note {
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            // Whom the search is filtered to, wherever the filter came from: a pick here, Facets' People, the People
            // window's Find all mentions, or a saved search.
            if let name = vm.personFilterLabel {
                HStack(spacing: 4) {
                    Image(systemName: "person.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(name)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button {
                        vm.clearPersonFilter()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(
                        String(localized: "search.personref.clear.a11y",
                               defaultValue: "Clear person filter")
                    )
                }
            }

            // A search saved by 1.0 or 1.1 with one volume's id in place of a person, which several people have (#2210).
            if foundPeople == nil, !vm.peopleToChooseFrom.isEmpty {
                Text(choiceNote)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ForEach(vm.peopleToChooseFrom) { match in
                    PersonMatchRow(match: match, isChosen: match.anchor == vm.personChoices?.chosen) { pick(match) }
                }
            }

            Text(String(localized: "search.personref.help",
                        defaultValue: "Type a person’s name to filter results to documents that mention them."))
                .font(.caption)
                .foregroundStyle(.secondary)
        } header: {
            Text(String(localized: "search.section.personref",
                        defaultValue: "Person"))
        }
    }

    /// Looks up the typed name once the reader pauses: each letter cancels the task of the one before it.
    private func findPeople() async {
        let name = personSearchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return foundPeople = nil }
        try? await Task.sleep(for: .milliseconds(150))
        guard !Task.isCancelled, let store = appState.personMentionStore else { return }
        var found: (people: [PersonNameMatch], note: String?)?
        do {
            let matches = try await store.peopleMatchingName(name)
            found = (matches.people, note(on: matches, for: name))
        } catch PersonMentionError.noPeople {
            found = ([], String(localized: "search.personref.matches.notYet",
                                defaultValue: "People appear here once the app finishes indexing your volumes."))
        } catch {
            #if DEBUG
            print("[SearchFilterView] could not look up a name: \(error)")
            #endif
        }
        guard !Task.isCancelled else { return }
        foundPeople = found
    }

    /// Filters to the person picked, and empties the field, so that the list it found makes way for the filter.
    ///
    /// A pick that says whom the saved search is for, from the list of those it can't tell apart or by typing their name,
    /// goes into that search, as ``choiceNote`` promises.
    private func pick(_ match: PersonNameMatch) {
        personSearchText = ""
        foundPeople = nil
        personFieldIsFocused = false
        // One deleted since it was opened keeps nothing, and then this is a pick like any other.
        guard let savedSearch = vm.savedSearch(toKeep: match),
              !SavedSearch.copies(of: savedSearch, in: modelContext).isEmpty else { return vm.filterByPerson(match) }
        vm.choosePerson(match)
        Task {
            await SavedSearchFreshnessEvaluator.keepPerson(
                PersonFilterBinding(match), in: savedSearch, service: appState.searchService,
                people: appState.personMentionStore, indexedVolumeCount: appState.indexedVolumeIds.count,
                context: modelContext)
        }
    }

    /// What stands above the people to choose from: why they are listed, and then what became of the choice.
    private var choiceNote: String {
        guard vm.personChoices?.chosen == nil else {
            return String(localized: "search.personref.chosen",
                          defaultValue: "The app updated your saved search with the person you chose. If you meant someone else, choose them from this list.")
        }
        return String(
            localized: "search.personref.choose",
            defaultValue: "This search was saved with a filter that can’t tell \(CountCopy.people(vm.peopleToChooseFrom.count)) apart. Choose the one you meant, and the search finds every document that mentions them. The app updates your saved search with your choice.")
    }

    /// What the rows leave unsaid: that there are more people, or that there is no one. `nil` when the rows are all.
    private func note(on matches: PersonNameMatches, for name: String) -> String? {
        if matches.people.isEmpty {
            return SemanticMapPlateScope.insideQuotes(String(
                localized: "search.personref.matches.none",
                defaultValue: "No name in your volumes’ lists of persons matches “\(name)”."))
        }
        guard matches.isCut else { return nil }
        return String(
            localized: "search.personref.matches.cut",
            defaultValue: "These are \(matches.people.count.formatted()) of the \(CountCopy.people(matches.total)) whose names match. Type more of the name to see the others.")
    }

    // MARK: - User Tags

    private var userTagsSection: some View {
        collapsibleSection(
            .userTags,
            title: String(localized: "search.section.usertags", defaultValue: "My Tags"),
            summary: selectionSummary(vm.selectedUserTagIds.count),
            footer: vm.hasUserTagCounts ? Text(countFooterText) : Text("")
        ) {
            ForEach(vm.availableUserTags) { tag in
                Toggle(
                    isOn: Binding(
                        get: { vm.selectedUserTagIds.contains(tag.id) },
                        set: { on in
                            if on { vm.selectedUserTagIds.insert(tag.id) }
                            else  { vm.selectedUserTagIds.remove(tag.id) }
                        }
                    )
                ) {
                    HStack {
                        Text(tag.name)
                        Spacer()
                        tagCountLabel(for: tag)
                    }
                }
                .accessibilityLabel(tagAccessibilityLabel(for: tag))
            }
        }
        // On demand, when the sheet opens — never eagerly. One SQL pass over the match set,
        // measured at parity with a facet section and flat in tag count.
        .task(id: TagCountKey(tags: vm.availableUserTags.count, version: tagCountVersion)) {
            guard let tagCountScope else { return }
            await vm.loadUserTagCounts(
                scope: tagCountScope, tags: vm.availableUserTags,
                service: appState.searchService, pipeline: appState.indexingPipeline)
        }
    }

    /// What makes the tag counts recount: the tag list changing, or a search running (#1310).
    private struct TagCountKey: Equatable {
        let tags: Int
        let version: Int
    }

    /// The trailing count for one tag, or a placeholder while counting.
    @ViewBuilder
    private func tagCountLabel(for tag: UserTag) -> some View {
        if vm.isCountingUserTags {
            ProgressView().controlSize(.small)
        } else if vm.hasUserTagCounts {
            // Zero is an answer worth showing — "this tag is not in these results" is exactly
            // what a researcher wants to know before toggling it on.
            Text((vm.userTagCounts[tag.id.uuidString] ?? 0).formatted())
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }

    /// What the counts describe, worded for the route that produced them (#1310).
    ///
    /// The keyword wording stays as it shipped. A meaning search's counts describe the results on
    /// screen — deliberately NOT "what turning this tag on returns": the model's top hits can
    /// change between runs as shards arrive, and on iPhone a toggle takes effect at the next
    /// submit, so the honest claim is about the list the reader is looking at.
    private var countFooterText: String {
        if case .resultKeys = tagCountScope {
            return String(localized: "search.usertags.countFooter.meaning",
                          defaultValue: "Counts are how many of your closest matches carry that tag.")
        }
        return String(localized: "search.usertags.countFooter",
                      defaultValue: "Counts are documents in your current results carrying that tag.")
    }

    /// The whole fact, for VoiceOver, rather than a name and an unexplained number.
    private func tagAccessibilityLabel(for tag: UserTag) -> String {
        guard vm.hasUserTagCounts else { return tag.name }
        let count = vm.userTagCounts[tag.id.uuidString] ?? 0
        if case .resultKeys = tagCountScope {
            return String(localized: "search.usertags.a11y.meaning",
                          defaultValue: "\(tag.name): \(count) of your closest matches")
        }
        return CountCopy.phrase(count,
                                one: String(localized: "search.usertags.a11y.one",
                                            defaultValue: "%2$@: %1$@ document in your current results"),
                                many: String(localized: "search.usertags.a11y.many",
                                             defaultValue: "%2$@: %1$@ documents in your current results"),
                                then: [tag.name])
    }

    // MARK: - Custom Scopes (#258 Phase 1)

    /// User-defined named volume scopes, applied by SEEDING the two pickers below —
    /// snapshot semantics by design (the reviewed sketch's §4 v1 contract): picking a
    /// scope copies its currently-indexed members into `selectedVolumeIds`; later edits
    /// to the scope do not retroactively change this search until it is re-picked.
    ///
    /// The `IndexedResolution` invariant is enforced here: a scope with no indexed
    /// members shows a warning and seeds NOTHING — it must never fall through to an
    /// unscoped (whole-corpus) search under the scope's label.
    // MARK: - Collapsible groups

    /// Which of the collapsible groups the user has opened this session.
    ///
    /// View state only — never persisted. A filter panel that remembered its disclosure state
    /// across launches would open differently for the same collection of filters depending on
    /// history, which is the opposite of the predictability this change is for.
    @State private var expandedGroups: Set<FilterGroup> = []

    /// The groups that collapse. Deliberately a closed set: the panel's cheap sections
    /// (date, type, person, the field toggles) stay open, because collapsing a one-row section
    /// costs a click and saves nothing.
    private enum FilterGroup: Hashable {
        case workingCorpus, customScope, subjectFacet, userTags
    }

    /// A binding that is `true` whenever the group is open **or** must be.
    ///
    /// The force term is what makes collapsing safe here. `customScopeSection` hosts
    /// `scopeWarningName` and `subjectFacetSection` is its fallback host, so a warning inside a
    /// collapsed group would be a silent no-op — precisely the failure this file already fixed
    /// once (see the fallback comment in `subjectFacetSection`). A group holding a refusal, or an
    /// applied corpus whose coverage is partial, opens itself and cannot be shut while that
    /// remains true.
    private func groupExpansion(_ group: FilterGroup, forced: Bool) -> Binding<Bool> {
        Binding(
            get: { forced || expandedGroups.contains(group) },
            set: { open in
                if open { expandedGroups.insert(group) } else { expandedGroups.remove(group) }
            }
        )
    }

    /// A section whose rows collapse behind a disclosure carrying the group's own summary.
    ///
    /// The summary is the whole point. A collapsed group that showed only its title would trade
    /// "scroll to find it" for "click to find out", which is not an improvement; a collapsed group
    /// that says *Inside "planning" · 7,500 of 67,034 matches* answers the question without the
    /// click. `Section` keeps the footer, so the explanatory prose still sits under the group.
    private func collapsibleSection<Content: View>(
        _ group: FilterGroup,
        title: String,
        summary: String?,
        forced: Bool = false,
        footer: Text,
        @ViewBuilder content: () -> Content
    ) -> some View {
        // `content()` is evaluated eagerly rather than passed through as a closure: the parameter
        // is non-escaping, and `DisclosureGroup`'s content builder escapes. Eager evaluation is
        // also what SwiftUI does with a Section's body anyway — the disclosure controls
        // visibility, not construction.
        let rows = content()
        return Section {
            DisclosureGroup(isExpanded: groupExpansion(group, forced: forced)) {
                rows
            } label: {
                HStack(alignment: .firstTextBaseline) {
                    Text(title)
                    Spacer()
                    if let summary, !summary.isEmpty {
                        Text(summary)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                            .multilineTextAlignment(.trailing)
                    }
                }
            }
        } footer: {
            footer
        }
    }

    /// What the collapsed working-corpus group says without being opened.
    ///
    /// Carries the applied corpus's name **and** its capture provenance, because
    /// `workingCorpusRow`'s own comment states this is the moment the truncation has to be
    /// legible — so the collapsed form has to carry that fact too, not just a count.
    private var workingCorpusSummary: String {
        guard let set = vm.appliedSet, let corpus = workingCorpora.first(where: vm.isApplied) else {
            return selectionSummary(0)
        }
        let applied = DocumentSetCopy.banner(set)
        guard let source = corpus.sourceDescription, !source.isEmpty else { return applied }
        return "\(applied) · \(source)"
    }

    /// `true` when the working-corpus group holds something the user must not have to click for:
    /// a refusal warning, or an applied corpus this device can only partly reach.
    private var workingCorpusNeedsAttention: Bool {
        if refusedCorpusId != nil { return true }
        guard let corpus = workingCorpora.first(where: vm.isApplied) else { return false }
        let resolution = WorkingCorpusResolver(
            indexedVolumeIds: Set(vm.availableVolumes.map(\.volumeId))).resolve(corpus)
        return !resolution.isComplete
    }

    @ViewBuilder
    private var customScopeSection: some View {
        if !customScopes.isEmpty {
            // Forced open by a refusal: this section is `scopeWarningName`'s primary host, and a
            // warning nobody can see is the same bug as no warning at all.
            collapsibleSection(
                .customScope,
                title: String(localized: "search.section.customScopes",
                              defaultValue: "My Volume Scopes"),
                // What the group holds, and not what is applied, as its neighbours say (#2242): applying a scope fills
                // the volume picker, whose own row then counts the volumes.
                summary: String(localized: "search.scope.custom.saved",
                                defaultValue: "\(customScopes.count.formatted()) saved"),
                forced: scopeWarningName != nil,
                footer: Text(String(localized: "search.scope.custom.footer",
                                    defaultValue: "Applying a scope fills the volume picker with its indexed members. Manage scopes in Settings."))
            ) {
                ForEach(customScopes) { scope in
                    customScopeRow(scope)
                }
                if let warning = scopeWarningName {
                    noneIndexedWarning(warning)
                }
            }
            // The stale-clear onChange handlers moved to the Form (both bodies): attached here
            // they only ran when the user HAD custom scopes, so a no-scopes user's facet state
            // never stale-cleared (cumulative-review fix).
        }
    }

    /// The set of documents that searches run inside, where no row below can show it: a collection or a saved search that a
    /// chart or a word cloud opened Search inside, the documents another search looked in or was saved with, or a working corpus
    /// that has been deleted since (row L194). And the documents that a saved search leaves out (row L195), which no other row
    /// shows.
    ///
    /// Its own section and not a row of the working corpora's, which a reader with none of them doesn't have: Filters would
    /// then hold nothing that says what gates every search, and nothing that takes it off.
    @ViewBuilder
    private var appliedSetSection: some View {
        if let set = vm.appliedSet, !workingCorpora.contains(where: vm.isApplied) {
            Section {
                Text(DocumentSetCopy.banner(set))
                Button(role: .destructive) {
                    vm.leaveAppliedSet()
                } label: {
                    Label(DocumentSetCopy.leave(set), systemImage: "xmark.circle")
                }.destructiveRowColor()
            }
        }
        if let leftOut = vm.leftOut {
            Section {
                Text(DocumentSetCopy.onlyNew(leftOut))
                Button {
                    vm.includeLeftOut()
                } label: {
                    Label(DocumentSetCopy.includeLeftOut, systemImage: "xmark.circle")
                }
            }
        }
    }

    /// Working corpora — the document-grain scope (M-1).
    ///
    /// Separate from "My Volume Scopes" rather than folded in with it, because the two are different
    /// grains and mixing them would make a list where tapping one row narrows to a set of volumes
    /// and the next narrows to a set of documents, with nothing saying which.
    @ViewBuilder
    private var workingCorpusSection: some View {
        if !workingCorpora.isEmpty {
            collapsibleSection(
                .workingCorpus,
                title: String(localized: "search.section.workingCorpora",
                              defaultValue: "My Working Corpora"),
                summary: workingCorpusSummary,
                forced: workingCorpusNeedsAttention,
                footer: Text(String(localized: "search.corpus.footer",
                                    defaultValue: "A working corpus is a fixed set of documents. Applying one searches only inside it. Manage them in Settings or in Browse, where corpora can be combined into new ones."))
            ) {
                ForEach(workingCorpora) { corpus in
                    workingCorpusRow(corpus)
                }
                if workingCorpora.contains(where: vm.isApplied) {
                    Button(role: .destructive) {
                        vm.leaveAppliedSet()
                    } label: {
                        Label(String(localized: "search.corpus.clear",
                                     defaultValue: "Clear working corpus"),
                              systemImage: "xmark.circle")
                    }.destructiveRowColor()
                }
            }
        }
    }

    /// One corpus row: name, and how much of it this device can actually reach.
    @ViewBuilder
    private func workingCorpusRow(_ corpus: WorkingCorpus) -> some View {
        let indexed = Set(vm.availableVolumes.map(\.volumeId))
        let resolution = WorkingCorpusResolver(indexedVolumeIds: indexed).resolve(corpus)
        let isApplied = vm.isApplied(corpus)
        Button {
            // Refuses rather than degrading, exactly as an unindexed volume scope does.
            refusedCorpusId = vm.apply(corpus, indexedVolumeIds: indexed) ? nil : corpus.id
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(corpus.name)
                    Text(resolution.coverageDescription)
                        .font(.caption)
                        .foregroundStyle(resolution.isComplete ? Color.secondary : FRUSTheme.warningText)
                    // What the set IS, beneath what this device can reach of it. These are two
                    // different facts and both matter here: coverage is about this device, while
                    // `sourceDescription` says whether the corpus was ever the whole answer to its
                    // query. This is the moment the researcher decides to work inside it, so it is
                    // the moment the truncation has to be legible.
                    if let source = corpus.sourceDescription, !source.isEmpty {
                        Text(source)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer()
                if isApplied {
                    Image(systemName: "checkmark").foregroundStyle(.tint)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isApplied ? [.isSelected] : [])
        if refusedCorpusId == corpus.id {
            Label(String(format: String(
                localized: "search.corpus.noneIndexed %@",
                defaultValue: "None of “%@” is indexed on this device yet — download and index its volumes first."),
                corpus.name), systemImage: "exclamationmark.triangle")
                .font(.caption)
                .foregroundStyle(FRUSTheme.warningText)
        }
    }

    /// The shared "no indexed members" refusal warning, rendered by whichever section owns the
    /// refusing control: the custom-scopes section when the user has scopes, else the subject
    /// facet section — so the #258 warn+refuse is never a silent no-op (cumulative-review fix:
    /// it previously rendered ONLY inside the `!customScopes.isEmpty` gate).
    private func noneIndexedWarning(_ name: String) -> some View {
        Label(DocumentSetCopy.noneIndexed(name), systemImage: "exclamationmark.triangle")
            .font(.caption)
            .foregroundStyle(FRUSTheme.warningText)
    }

    /// One scope row: name + "N of M indexed", applying on tap per the invariant above.
    @ViewBuilder
    private func customScopeRow(_ scope: CustomVolumeScope) -> some View {
        let indexedSet = Set(vm.availableVolumes.map(\.volumeId))
        let resolution = CustomScopeResolver.indexedResolution(
            memberVolumeIds: scope.volumeIds, indexed: indexedSet)
        Button {
            switch resolution {
            case .resolved(let ids):
                vm.selectedVolumeIds = ids.sorted()
                vm.selectedSubseriesIds = []
                scopeWarningName = nil
                // A scope apply supersedes any applied subject facet — clear its provenance
                // explicitly rather than via the selection onChange, which never fires when
                // the scope resolves to the byte-identical volume set the facet seeded.
                subjectFacetLabel = nil
                subjectFacetSeededIds = nil
            case .noIndexedMembers, .scopeUnavailable:
                scopeWarningName = scope.name
            }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(scope.name)
                    Group {
                        if case .resolved(let ids) = resolution {
                            Text(CountCopy.phrase(scope.volumeIds.count,
                                                  one: String(localized: "search.scope.custom.indexed.one",
                                                              defaultValue: "%2$@ of %1$@ volume indexed"),
                                                  many: String(localized: "search.scope.custom.indexed.many",
                                                               defaultValue: "%2$@ of %1$@ volumes indexed"),
                                                  then: [ids.count.formatted()]))
                        } else {
                            Text(String(localized: "search.scope.custom.none",
                                        defaultValue: "No indexed volumes"))
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "arrow.down.circle")
                    .foregroundStyle(Color.accentColor)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(String(localized: "search.scope.custom.hint",
                                  defaultValue: "Fills the volume picker with this scope’s indexed volumes"))
    }

    // MARK: - Subject Category Facet (#308 Phase 1)

    /// The "By Subject" facet: the top two taxonomy levels (category, sub-category) as a
    /// volume-scope filter, from the bundled volume-subject profiles. Volume-grain — a
    /// "characteristic subjects" filter, not a document-level tag (that grain is gated on
    /// #261). Applies by seeding the volume picker through the same indexed-resolution guard
    /// as custom scopes. Shown only when the profiles are bundled (visibility-gate).
    @ViewBuilder
    private var subjectFacetSection: some View {
        if VolumeSubjectProfilesStore.shared != nil {
            // Forced open when it is hosting the refusal warning — which happens exactly when the
            // user has no custom scopes, so the primary host does not render.
            collapsibleSection(
                .subjectFacet,
                title: String(localized: "search.section.subject",
                              defaultValue: "By Subject"),
                summary: subjectFacetLabel ?? selectionSummary(0),
                forced: customScopes.isEmpty && scopeWarningName != nil,
                footer: Text(SubjectDataCaption.leading(String(localized: "search.subject.facet.footer",
                                    defaultValue: "Choose a sub-category: categories themselves are headings, because each one reaches most of the series. The volume count beside each row says how many it selects, and the volume picker then fills with the matches you have indexed.")))
            ) {
                Button {
                    showSubjectFacet = true
                } label: {
                    HStack {
                        Label(String(localized: "search.subject.facet.button",
                                     defaultValue: "Filter by subject…"),
                              systemImage: "text.book.closed")
                        Spacer()
                        if let subjectFacetLabel {
                            Text(subjectFacetLabel)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    .contentShape(Rectangle())
                }
                // Fallback surface for the refusal warning: with zero custom scopes the
                // custom-scopes section (the warning's primary home) does not render at all,
                // which used to make the facet's warn+refuse a silent no-op.
                if customScopes.isEmpty, let warning = scopeWarningName {
                    noneIndexedWarning(warning)
                }
            }
        }
    }

    /// Applies a subject facet's manifest volume set through the #258 indexed-resolution guard
    /// (review F5): a category with no indexed members warns and seeds nothing (never falls
    /// through to a whole-corpus search); otherwise it seeds `selectedVolumeIds` and clears the
    /// subseries selection, exactly like `customScopeRow`.
    private func applySubjectFacet(_ volumeIds: Set<String>, label: String) {
        let indexedSet = Set(vm.availableVolumes.map(\.volumeId))
        switch CustomScopeResolver.indexedResolution(
            memberVolumeIds: Array(volumeIds), indexed: indexedSet) {
        case .resolved(let hit):
            vm.selectedVolumeIds = hit.sorted()
            vm.selectedSubseriesIds = []
            subjectFacetLabel = label
            subjectFacetSeededIds = hit.sorted()
            scopeWarningName = nil
        case .noIndexedMembers, .scopeUnavailable:
            scopeWarningName = label
            subjectFacetLabel = nil
            subjectFacetSeededIds = nil
        }
    }

    /// The single Clear Filters action shared by all three clear controls (macOS header, iOS
    /// toolbar, iOS clear section): resets the view model AND this view's local facet/warning
    /// state directly — the `onChange` stale-clears alone miss the case where the selection was
    /// already empty when Clear was pressed (no change event fires), which would leave a facet
    /// refusal warning or label displayed over a cleared filter set.
    private func clearAllFilters() {
        vm.clearFilters()
        personSearchText = ""
        foundPeople = nil
        scopeWarningName = nil
        subjectFacetLabel = nil
        subjectFacetSeededIds = nil
    }

    /// The stale-state clears shared by both bodies, attached to the Form so they run
    /// regardless of which sections are visible (they previously lived inside the
    /// custom-scopes section's `!customScopes.isEmpty` gate and never ran for no-scope users).
    /// The facet label survives only the facet's OWN seeding (`subjectFacetSeededIds`); any
    /// other selection change — manual picker edits, Clear Filters, a custom-scope apply —
    /// means the label no longer describes the active filter.
    private func clearStaleScopeState(newVolumeIds: [String]) {
        scopeWarningName = nil
        if newVolumeIds != (subjectFacetSeededIds ?? []) {
            subjectFacetLabel = nil
            subjectFacetSeededIds = nil
        }
    }

    // MARK: - Volume & Subseries Scope

    /// Indexed volumes grouped by subseries, sorted chronologically (subseries IDs
    /// begin with a year, so a string sort is chronological). Drives both the iOS
    /// push-in pickers and the macOS disclosure pickers.
    private var subseriesGroups: [(subseries: String, volumes: [VolumeManifestEntry])] {
        Dictionary(grouping: vm.availableVolumes, by: { $0.subseries })
            .map { (subseries: $0.key, volumes: $0.value.sorted { $0.volumeId < $1.volumeId }) }
            .sorted { $0.subseries < $1.subseries }
    }

    /// Subseries ordered for the picker (#377): selected first (chronological), then
    /// unselected in the current sort direction — so the volumes you've chosen are always at
    /// the top, easy to review or remove.
    private var orderedSubseries: [(subseries: String, volumes: [VolumeManifestEntry])] {
        let groups = subseriesGroups   // already chronological
        let selected = groups.filter { vm.selectedSubseriesIds.contains($0.subseries) }
        let unselected = groups.filter { !vm.selectedSubseriesIds.contains($0.subseries) }
        return selected + (volumeSortAscending ? unselected : unselected.reversed())
    }

    /// Volumes ordered for the picker (#377), flattened across subseries: selected first
    /// (chronological), then unselected in the current sort direction. Floating the selected
    /// volumes to the top makes a large scope (e.g. a just-applied custom scope) reviewable
    /// without scrolling the whole indexed corpus.
    private var orderedVolumes: [VolumeManifestEntry] {
        let all = vm.availableVolumes.sorted { $0.volumeId < $1.volumeId }
        let selected = all.filter { vm.selectedVolumeIds.contains($0.volumeId) }
        let unselected = all.filter { !vm.selectedVolumeIds.contains($0.volumeId) }
        return selected + (volumeSortAscending ? unselected : unselected.reversed())
    }

    /// A compact control flipping the picker sort direction (oldest ⇄ newest first).
    private var volumeSortControl: some View {
        Picker(
            String(localized: "search.scope.sort.label", defaultValue: "Order"),
            selection: $volumeSortAscending
        ) {
            Text(String(localized: "search.scope.sort.oldest", defaultValue: "Oldest first")).tag(true)
            Text(String(localized: "search.scope.sort.newest", defaultValue: "Newest first")).tag(false)
        }
        .pickerStyle(.segmented)
        .accessibilityLabel(String(localized: "search.scope.sort.a11y",
                                   defaultValue: "Sort order for unselected volumes"))
    }

    /// "<n> selected" / "Any" trailing summary for a picker row.
    private func selectionSummary(_ count: Int) -> String {
        count == 0
            ? String(localized: "search.scope.any", defaultValue: "Any")
            : String(format: String(localized: "search.scope.selectedCount %lld",
                                    defaultValue: "%lld selected"), Int64(count))
    }

    /// Explanatory footer shared by both platforms: the two pickers combine as a union.
    private var volumeScopeFooter: Text {
        Text(String(localized: "search.scope.volume.footer",
                    defaultValue: "Subseries and volumes combine: results include every document in the chosen subseries plus any individually chosen volumes. Only indexed volumes are listed."))
    }

    // MARK: iOS — push-in pickers

    /// iOS volume-scope section: two `NavigationLink` rows that push multi-select
    /// lists. Idiomatic for the iOS filter sheet's `NavigationStack`.
    private var volumeScopeSectioniOS: some View {
        Section {
            NavigationLink {
                subseriesSelectionList
            } label: {
                HStack {
                    Text(String(localized: "search.section.subseries", defaultValue: "Subseries"))
                    Spacer()
                    Text(selectionSummary(vm.selectedSubseriesIds.count))
                        .foregroundStyle(.secondary)
                }
            }
            NavigationLink {
                volumeSelectionList
            } label: {
                HStack {
                    Text(String(localized: "search.section.volumes", defaultValue: "Volumes"))
                    Spacer()
                    Text(selectionSummary(vm.selectedVolumeIds.count))
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text(String(localized: "search.section.volumeScope", defaultValue: "Limit to Volumes"))
        } footer: {
            volumeScopeFooter
        }
    }

    /// Pushed multi-select list of subseries (each toggles a whole subseries). Selected
    /// subseries float to the top; the rest follow the sort control (#377).
    private var subseriesSelectionList: some View {
        List {
            Section { volumeSortControl }
            ForEach(orderedSubseries, id: \.subseries) { group in
                Button {
                    toggleSubseries(group.subseries)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(group.subseries)
                                .foregroundStyle(.primary)
                            Text(CountCopy.phrase(group.volumes.count,
                                                  one: String(localized: "search.scope.volumeCount.one",
                                                              defaultValue: "%@ volume"),
                                                  many: String(localized: "search.scope.volumeCount.many",
                                                               defaultValue: "%@ volumes")))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if vm.selectedSubseriesIds.contains(group.subseries) {
                            Image(systemName: "checkmark")
                                .foregroundStyle(Color.accentColor)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(group.subseries)
                .accessibilityAddTraits(
                    vm.selectedSubseriesIds.contains(group.subseries) ? .isSelected : []
                )
            }
        }.measuresLastRows()
        .navigationTitle(String(localized: "search.section.subseries", defaultValue: "Subseries"))
    }

    /// Pushed multi-select list of individual volumes (#377): selected volumes float to the
    /// top, the rest follow the sort control. Flattened across subseries (each row captions
    /// its subseries) so the chosen volumes are always reviewable without hunting through the
    /// whole indexed corpus.
    private var volumeSelectionList: some View {
        List {
            Section { volumeSortControl }
            ForEach(orderedVolumes) { volume in
                Button {
                    toggleVolume(volume.volumeId)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(volume.displayTitle)
                                .foregroundStyle(.primary)
                                .lineLimit(2)
                            Text(volume.subseries)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if vm.selectedVolumeIds.contains(volume.volumeId) {
                            Image(systemName: "checkmark")
                                .foregroundStyle(Color.accentColor)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(volume.displayTitle)
                .accessibilityAddTraits(
                    vm.selectedVolumeIds.contains(volume.volumeId) ? .isSelected : []
                )
            }
        }.measuresLastRows()
        .navigationTitle(String(localized: "search.section.volumes", defaultValue: "Volumes"))
    }

    // MARK: macOS — disclosure pickers

    /// macOS volume-scope section: two `DisclosureGroup`s of checkbox toggles. The
    /// macOS filter sheet deliberately avoids `NavigationStack`, so selection stays
    /// inline within the fixed-frame sheet instead of pushing.
    private var volumeScopeSectionMac: some View {
        Section {
            volumeSortControl

            DisclosureGroup {
                ForEach(orderedSubseries, id: \.subseries) { group in
                    Toggle(isOn: subseriesBinding(group.subseries)) {
                        Text(verbatim: "\(group.subseries) (\(group.volumes.count.formatted()))")
                    }
                }
            } label: {
                HStack {
                    Text(String(localized: "search.section.subseries", defaultValue: "Subseries"))
                    Spacer()
                    Text(selectionSummary(vm.selectedSubseriesIds.count))
                        .foregroundStyle(.secondary)
                }
            }

            DisclosureGroup {
                ForEach(orderedVolumes) { volume in
                    Toggle(isOn: volumeBinding(volume.volumeId)) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(volume.displayTitle)
                            Text(volume.subseries)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            } label: {
                HStack {
                    Text(String(localized: "search.section.volumes", defaultValue: "Volumes"))
                    Spacer()
                    Text(selectionSummary(vm.selectedVolumeIds.count))
                        .foregroundStyle(.secondary)
                }
            }
        } header: {
            Text(String(localized: "search.section.volumeScope", defaultValue: "Limit to Volumes"))
        } footer: {
            volumeScopeFooter
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: Selection mutation helpers

    /// Toggles a subseries in/out of `vm.selectedSubseriesIds`.
    private func toggleSubseries(_ id: String) {
        if vm.selectedSubseriesIds.contains(id) {
            vm.selectedSubseriesIds.remove(id)
        } else {
            vm.selectedSubseriesIds.insert(id)
        }
    }

    /// Toggles an individual volume in/out of `vm.selectedVolumeIds`.
    private func toggleVolume(_ id: String) {
        if let index = vm.selectedVolumeIds.firstIndex(of: id) {
            vm.selectedVolumeIds.remove(at: index)
        } else {
            vm.selectedVolumeIds.append(id)
        }
    }

    /// Checkbox binding for a subseries toggle (macOS disclosure picker).
    private func subseriesBinding(_ id: String) -> Binding<Bool> {
        Binding(
            get: { vm.selectedSubseriesIds.contains(id) },
            set: { isOn in
                if isOn { vm.selectedSubseriesIds.insert(id) }
                else    { vm.selectedSubseriesIds.remove(id) }
            }
        )
    }

    /// Checkbox binding for an individual-volume toggle (macOS disclosure picker).
    private func volumeBinding(_ id: String) -> Binding<Bool> {
        Binding(
            get: { vm.selectedVolumeIds.contains(id) },
            set: { isOn in
                if isOn {
                    if !vm.selectedVolumeIds.contains(id) { vm.selectedVolumeIds.append(id) }
                } else {
                    vm.selectedVolumeIds.removeAll { $0 == id }
                }
            }
        )
    }

    // MARK: - Search Scope

    /// What a Keywords search reads: the document text, the summaries, the research notes and, on iPhone and iPad, front
    /// matter. Each body leaves it out of a Meaning search, which reads none of them (``searchMode``), but for the front
    /// matter of a held list (``frontMatterSection``). The choices keep what they held, and come back with the next
    /// Keywords search.
    private var scopeSection: some View {
        Section {
            Toggle(
                String(localized: "search.scope.documentText",
                       defaultValue: "Include document text"),
                isOn: $vm.includeDocumentText
            )
            Toggle(
                String(localized: "search.scope.summaries",
                       defaultValue: "Include summaries"),
                isOn: $vm.includeSummaries
            )
            Toggle(
                String(localized: "search.scope.notes",
                       defaultValue: "Include research notes"),
                isOn: $vm.includeNotes
            )
            // iOS only (M-4). On macOS front matter is a token in the Search window's filter row,
            // where it is visible whenever it is narrowing — this toggle was buried three sections
            // down in a popover, which is why an excluded-front-matter saved search could be in
            // force with nothing on screen saying so.
            #if os(iOS)
            frontMatterToggle
            #endif
            if !vm.includeDocumentText {
                Text(String(localized: "search.scope.documentText.help",
                            defaultValue: "Document text is excluded. Results will match only in summaries and/or research notes."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        } header: {
            scopeHeading
        }
    }

    /// The heading over *Search Scope*, whichever of its switches are there.
    private var scopeHeading: some View {
        Text(String(localized: "search.section.scope",
                    defaultValue: "Search Scope"))
    }

    #if os(iOS)
    /// The one switch of *Search Scope* that a question reads: whether the list it ranks keeps its front matter (#2371).
    ///
    /// A question asked of a list that words found ranks that list, and the front matter in it stays, unranked and last. Row
    /// L170 left the whole section out of a Meaning search, and with it the only way to leave that front matter out, or to
    /// bring it back. The Mac has the **Front matter** filter beside its field.
    private var frontMatterSection: some View {
        Section { frontMatterToggle } header: { scopeHeading }
    }

    /// Whether the list keeps front matter.
    private var frontMatterToggle: some View {
        Toggle(
            String(localized: "search.scope.frontMatter",
                   defaultValue: "Include front matter"),
            isOn: $vm.includeFrontMatter
        )
    }
    #endif

    // MARK: - Clear Filters

    private var clearSection: some View {
        Section {
            Button(role: .destructive) {
                clearAllFilters()
            } label: {
                Label(
                    String(localized: "search.clearfilters",
                           defaultValue: "Clear Filters"),
                    systemImage: "xmark.circle"
                )
            }.destructiveRowColor()
            .accessibilityLabel(
                String(localized: "search.clearfilters.a11y",
                       defaultValue: "Clear all filters")
            )
        }
    }
}

// MARK: - SubjectCategoryFacetPicker (#308 Phase 1)

/// A two-level subject-category picker for the search filter (#308 — the top two taxonomy
/// levels as facets, subject level reserved for a later drill-down). Categories are the outer
/// level; each expands to its sub-categories. Applying a category or a (category, sub-category)
/// hands its manifest-wide volume set back through `onApply`; the caller runs the
/// indexed-resolution guard. Volume-grain, from the bundled profiles — "characteristic
/// subjects," not document-level tags.
///
/// Platform-split chrome (the #332 rule): a `NavigationStack`/`.searchable` inside a macOS
/// sheet renders sidebar artifacts, so macOS gets a plain VStack; the list is shared.
private struct SubjectCategoryFacetPicker: View {

    /// Applies the chosen facet: its manifest volume set + a human-readable label.
    let onApply: (Set<String>, String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""

    /// #308 Phase 3: the COMPLETE volume-grain map when the document index is bundled.
    ///
    /// The profile map is top-15 per volume, so a category's volume set was the union of volumes
    /// where one of its subjects happened to RANK — measured, 10.8% of real memberships. Falls back
    /// to the profiles when the index is absent, which is the pre-Phase-3 behaviour unchanged.
    ///
    /// Cheap to read: `DocumentSubjectIndex.subjectsByVolume` is a stored map, so this is a
    /// dictionary load however many times the body evaluates.
    ///
    /// It did not used to be. This comment previously reasoned that the map was "computed per
    /// access and not cached ... a cached copy would be a second thing to invalidate for a saving
    /// nobody would notice" — and both halves were wrong. The saving was 278 ms per read, which
    /// `categories` multiplied by thirteen inside a `filter` closure into a **3.6-second main-actor
    /// freeze per keystroke**; and there was nothing to invalidate, because the index decodes once
    /// from a bundled artifact and every field on it is a `let`.
    private var resolvedByVolume: [String: [VolumeSubjectProfiles.ResolvedSubject]] {
        DocumentSubjectStore.shared?.subjectsByVolume
            ?? VolumeSubjectProfilesStore.shared?.resolvedByVolume
            ?? [:]
    }

    /// Categories, filtered by the search text (matches the category or any of its sub-categories).
    private var categories: [ScopeFacets.CategoryEntry] {
        // Only categories with something under them that narrows (#1040) — see
        // `ScopeFacets.narrowingCategories`.
        let all = ScopeFacets.narrowingCategories(resolvedByVolume: resolvedByVolume)
        guard !searchText.isEmpty else { return all }
        return all.filter { cat in
            cat.label.localizedCaseInsensitiveContains(searchText)
                || ScopeFacets.subCategoryCatalog(forCategory: cat.label, resolvedByVolume: resolvedByVolume)
                    .contains { $0.subcategory.localizedCaseInsensitiveContains(searchText) }
        }
    }

    private var pickerTitle: String {
        String(localized: "search.subject.facet.title", defaultValue: "Filter by Subject")
    }
    private var searchPrompt: String {
        String(localized: "search.subject.facet.prompt", defaultValue: "Search categories")
    }

    var body: some View {
        #if os(macOS)
        VStack(spacing: 0) {
            HStack { Text(pickerTitle).font(.headline); Spacer() }
                .padding(.horizontal, 20).padding(.top, 18).padding(.bottom, 12)
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField(searchPrompt, text: $searchText).textFieldStyle(.plain)
            }
            .padding(.horizontal, 20).padding(.bottom, 12)
            Divider()
            catalogList.listStyle(.inset)
            Divider()
            HStack {
                Spacer()
                Button(String(localized: "common.cancel", defaultValue: "Cancel")) { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, 20).padding(.vertical, 14)
        }
        .frame(minWidth: 420, minHeight: 500)
        #else
        NavigationStack {
            catalogList
                .searchable(text: $searchText, prompt: searchPrompt)
                .navigationTitle(pickerTitle)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(String(localized: "common.cancel", defaultValue: "Cancel")) { dismiss() }
                    }
                }
        }
        #endif
    }

    /// The two-level list, shared by both chromes: a `DisclosureGroup` per category whose first
    /// child applies the whole category and whose remaining children apply each sub-category.
    private var catalogList: some View {
        List {
            WrappingFooterSection {
                ForEach(categories) { category in
                    DisclosureGroup {
                        // NO "All of <category>" row (#1040): a category is a heading here, not a
                        // selectable scope. Seven of thirteen selected all 552 volumes.
                        // Sub-categories — where the facet actually discriminates (F3).
                        ForEach(ScopeFacets.subCategoryCatalog(forCategory: category.label,
                                                              resolvedByVolume: resolvedByVolume)) { sub in
                            facetButton(
                                title: sub.subcategory,
                                reach: sub.volumeCount,
                                volumeIds: ScopeFacets.volumeIds(forCategory: sub.category,
                                                                subcategory: sub.subcategory,
                                                                resolvedByVolume: resolvedByVolume),
                                label: "\(sub.category) · \(sub.subcategory)")
                        }
                    } label: {
                        reachRow(category.label, category.volumeCount, emphasize: true)
                    }
                }
            } footer: {
                Text(SubjectDataCaption.leading(String(localized: "search.subject.facet.picker.footer",
                            defaultValue: "A volume appears when any document in it carries the subject — mentioned is enough. Categories are headings, not filters — every one of them reaches most of the series — so open a category and choose a sub-category, and check the volume count beside each. For finer subjects, browse the Subject index.")))
                    // #361's fixedSize did not stop the Mac's List footer cutting it to one line; the
                    // WrappingFooterSection draws it as a row there, where it wraps (#1475).
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }.measuresLastRows()
    }

    /// One applying row: title + reach; taps hand the volume set back and dismiss.
    @ViewBuilder
    private func facetButton(title: String, reach: Int,
                             volumeIds: Set<String>, label: String) -> some View {
        Button {
            onApply(volumeIds, label)
            dismiss()
        } label: {
            reachRow(title, reach, emphasize: false)
        }
        .buttonStyle(.plain)
        .accessibilityHint(String(localized: "search.subject.facet.row.hint",
                                  defaultValue: "Filters the search to this subject’s volumes"))
    }

    /// A label + "in N volumes" reach caption (the honest-reach surfacing, F3).
    private func reachRow(_ title: String, _ reach: Int, emphasize: Bool) -> some View {
        HStack {
            Text(title).font(emphasize ? .body.weight(.medium) : .callout)
            Spacer()
            Text(CountCopy.phrase(reach,
                                  one: String(localized: "search.subject.facet.reach.one",
                                              defaultValue: "%@ vol"),
                                  many: String(localized: "search.subject.facet.reach.many",
                                               defaultValue: "%@ vols")))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
        .contentShape(Rectangle())
    }
}

// MARK: - PersonFieldAboveItsPeople

/// Brings a field for a person's name to the top of its form, or its page, when it has people to list: the Person field here,
/// and Person Analytics' (#2350). On an iPhone the keyboard otherwise leaves the field the last thing in view, and covers
/// everyone it found.
struct PersonFieldAboveItsPeople: ViewModifier {
    /// The field, by which its form or page finds it. Only iOS gives a field this id, so a Mac's never moves.
    static let fieldID = "search.person.field"
    /// Whether a typed name has been looked up. It turns true once for a name typed, whose later letters only change the
    /// list, so a reader who has moved down the list stays there.
    let isListing: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        ScrollViewReader { proxy in
            content.onChange(of: isListing) { _, isListing in
                guard isListing else { return }
                // A turn later, so that the people are in the form to make room for.
                Task { @MainActor in
                    withAnimation(reduceMotion ? nil : .default) { proxy.scrollTo(Self.fieldID, anchor: .top) }
                }
            }
        }
    }
}

// MARK: - PrintedSpelling

/// What a list of people says under a name that another spelling found: “Also printed as “Chou En-lai”” for Zhou Enlai. Every
/// list that looks people up by the names the volumes print says it so (#2210, #2350).
enum PrintedSpelling {
    /// The line, for the spelling that matched what was typed.
    static func line(_ spelling: String) -> String {
        String(localized: "search.personref.match.printed", defaultValue: "Also printed as “\(spelling)”")
    }
}

// MARK: - PersonMatchRow

/// One person the Person filter offers (#2210): who they are, so that two people of one name can be told apart, and how
/// many documents mention them, which is how many a pick finds.
private struct PersonMatchRow: View {
    let match: PersonNameMatch
    /// Whether this is the one the reader chose for their saved search, whose list stays up.
    var isChosen = false
    /// Filters to the person.
    let pick: () -> Void

    /// The person's role, as their volumes' lists give it.
    private var role: String? { match.person.entry.role ?? match.person.entry.description }

    /// The person's years and documents. A line of their own, since a role can run to hundreds of characters.
    private var yearsAndDocuments: String {
        [match.person.entry.eraText, CountCopy.documents(match.person.mentionCount)]
            .compactMap(\.self).joined(separator: " · ")
    }

    /// The spelling that matched, where the person's own name does not.
    private var spelling: String? { match.printedSpelling.map(PrintedSpelling.line) }

    var body: some View {
        Button(action: pick) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(match.person.entry.name)
                        .font(.body)
                    Group {
                        if let spelling { Text(spelling) }
                        if let role { Text(role).lineLimit(2) }
                        Text(yearsAndDocuments)
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                if isChosen {
                    Spacer()
                    Image(systemName: "checkmark")
                        .font(.caption)
                        .foregroundStyle(.tint)
                }
            }
            // #312 follow-up: full-row tap target, both modifiers in this order. A name is short, so without the frame
            // the row answers a tap only on its letters under `.buttonStyle(.plain)`.
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel([match.person.entry.name, spelling, role, yearsAndDocuments]
            .compactMap(\.self).joined(separator: ", "))
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}
