// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import SwiftData

// MARK: - PersonIndexView

/// Alphabetical index of all persons mentioned across the indexed FRUS corpus.
///
/// Loads from `PersonMentionStore.allPersonsSortedByName()` and groups results by
/// the first letter of each person's name. Tapping a row opens `PersonIndexDetailSheet`
/// which shows the name, description, mention count, and a "Find all mentions" action.
///
/// ## Platform placement
/// - **iOS**: Navigation destination pushed from `CorpusView` ("People" row).
/// - **macOS**: Hosted by the "People" window (`frus.people`, via `PeopleWindowView`),
///   opened from the Corpus Browser toolbar "People" button.
///
/// Version history:
///   1.0 — Session 87
///   1.1 — Session 2026-07-04 (macOS UI audit B5): the macOS presentation moved from a
///          Corpus Browser sheet (which stacked the person-detail sheet on top of
///          itself) to the frus.people window — the detail sheet is now a single
///          window-level modal; this view is unchanged apart from placement
///   1.2 — Session 4 / #243: "Corrections" toolbar entry opening `PersonCorrectionsSheet`
///          (undo merges/separations); `PersonIndexRow` reads as one combined VoiceOver
///          element with a labeled mention count and a hidden decorative chevron
///   1.3 — Session 4 review: row context-menu "Merge with another person…" shortcut
///          (auto-opens the picker in the detail sheet); the list reloads reactively on
///          `AppState.personRollupGeneration` so corrections applied from surfaces
///          without an `onCorrection` closure (front-matter/compilation sheets) refresh it
///   1.4 — #1367: `pinsInlineTitle`, which Browse's iPad two-pane sets — a large title there
///          moved and cut the one bar it shares with the corpus list whenever the search ran
///   1.5 — 2026-11-06: the editors' annotations design, lane D — `PeopleTaggingCaption` over the
///          list and in the empty state, its link opening People tagged's page on the axis
///   1.6 — 2026-12-05: row L110 — a row's VoiceOver label says its mentions through `CountCopy`
///          (`spokenMentionCount(_:)`), "1 mention" at one, where it said "1 mentions"
///   1.7 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
///   1.8 — L173 (the owner's answer 799): the list waits for an index, or says that it would not open, where it read
///          "No People Indexed"
///   1.9 — 2026-12-23 (row L176, the owner's answer 866): while volumes are being indexed or their people grouped, a list
///          with no one in it says so (`StillGatheringPeople`), where it read "No People Indexed"
///   1.10 — 2026-12-28 (row L183, #2350): the search field finds a person by any name the volumes print for them, with or
///          without its accents, and the row says which. It looked at the name in the row alone, so "Chou En-lai" found no
///          one
///   1.11 — 2026-12-30 (row L210, the owner's answer 1069): a list that can't be read says so, with *Retry*, where it read
///          "No People Indexed"
struct PersonIndexView: View {

    /// Whether the title is pinned `.inline` instead of this view's usual `.large` (#1367).
    ///
    /// `true` only in Browse's iPad two-pane, where one navigation bar spans the corpus list and
    /// the detail pane. A large title misbehaved there on both iPadOS 26.5 and 27.0 (the B0
    /// probe): on 26.5 nothing was drawn on arrival, and once the search had been activated and
    /// cancelled a large "People" sat at the list pane's leading edge with the research question
    /// cut at the divider; on 27.0 a fragment of the question strayed into the list pane during
    /// the search. Every such anomaly the probe found was under a large title, and pinned inline
    /// the title and the question kept their frames throughout. Everywhere else — the stack on
    /// iPhone and on a narrow iPad — People keeps its large title (`UIObstructionTests`
    /// scenario 15b checks that on iPhone; scenario 15 checks the pin on an iPad).
    ///
    /// **It has to be set here, not around the level.** A `.navigationBarTitleDisplayMode(.inline)`
    /// applied to this view from outside loses to the `.large` inside it — the innermost display
    /// mode wins. That was measured, not assumed.
    var pinsInlineTitle: Bool = false

    @Environment(AppState.self) private var appState
    /// #338 step 4: this window's scene, threaded into PersonIndexDetailSheet → its nested cross-volume
    /// sheet, so a volume-open hand-off from a person's subject-affinity row targets THIS window.
    @Environment(\.sceneID) private var sceneID
    #if os(macOS)
    /// Opens the Search window directly for "Find all mentions" (the MainWindowView
    /// relay is retired — provenance PR 2).
    @Environment(\.openWindow) private var openWindow
    #endif

    @State private var sections: [PersonIndexSection] = []
    /// Every name the volumes print for the people listed, which the search field looks through (#2350).
    @State private var spellings = PersonSpellings()
    @State private var isLoading = true
    /// What the page says where the people couldn't be read from the index (L210), or `nil` where they were.
    @State private var unread: String?
    @State private var searchText: String = ""
    @State private var selectedIndexEntry: PersonIndexEntry?
    /// Rollup ids with a pending "possibly the same" suggestion, loaded once for row hints.
    @State private var candidateRollupIds: Set<Int> = []
    /// Presents the corrections/undo manager (#243).
    @State private var showCorrections = false
    /// When `true`, the next presented detail sheet auto-opens the merge picker — set by
    /// the row context-menu "Merge with another person…" shortcut (#243 plan item 2).
    @State private var autoOpenMergePicker = false

    /// The grouping that the list was last read from (`AppState.personRollupGeneration`), or `nil` before the first read.
    @State private var readGeneration: Int?

    /// Whether the list has no one and a newer grouping has: it's about to be read again. Without this, the page said "No
    /// People Indexed" for a moment between the end of the grouping and the read that follows it.
    private var isBehind: Bool { sections.isEmpty && readGeneration != appState.personRollupGeneration }

    /// The people that a typed name finds, under their own letters and in the list's order.
    private func sectionsShown(_ found: PersonNameFilter) -> [PersonIndexSection] {
        guard found != .everyone else { return sections }
        return sections.compactMap { s in
            let filtered = s.entries.filter(found.includes)
            return filtered.isEmpty ? nil : PersonIndexSection(letter: s.letter, entries: filtered)
        }
    }

    var body: some View {
        let found = spellings.matching(searchText)
        let displaySections = sectionsShown(found)
        Group {
            if isLoading || isBehind {
                ProgressView(String(localized: "people.loading", defaultValue: "Loading people\u{2026}"))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .givesWayToIndexFailure(in: appState)
            } else if let unread {
                UnreadListView(sentence: unread) {
                    isLoading = true
                    Task { await loadPeople() }
                }
            } else if displaySections.isEmpty {
                if searchText.isEmpty, appState.isGatheringPeople {
                    StillGatheringPeople()
                } else if searchText.isEmpty {
                    // A reader whose volumes tag no one lands here, so the caption says why (lane D).
                    ContentUnavailableView {
                        Label(String(localized: "people.empty.title", defaultValue: "No People Indexed"),
                              systemImage: "person.2")
                    } description: {
                        Text(String(
                            localized: "people.empty.detail",
                            defaultValue: "Index some volumes to see people mentioned across the corpus."))
                    } actions: {
                        PeopleTaggingCaption(onOpen: openTaggedVolumes, isCentered: true)
                    }
                } else {
                    ContentUnavailableView.search(text: searchText)
                }
            } else {
                List {
                    // How many volumes tag their people, before a reader concludes someone is missing
                    // (the editors' annotations design, lane D).
                    Section {
                        PeopleTaggingCaption(onOpen: openTaggedVolumes)
                    }
                    ForEach(displaySections) { section in
                        Section(section.letter) {
                            ForEach(section.entries) { indexEntry in
                                PersonIndexRow(
                                    indexEntry: indexEntry,
                                    printedSpelling: found.printedSpelling(of: indexEntry),
                                    hasCandidate: indexEntry.rollupId.map { candidateRollupIds.contains($0) } ?? false
                                ) {
                                    selectedIndexEntry = indexEntry
                                }
                                .contextMenu {
                                    mentionsButton(for: indexEntry)
                                    // #243 plan item 2: per-row shortcut into the manual-merge
                                    // flow — opens the detail sheet with the picker pre-opened.
                                    if indexEntry.rollupId != nil {
                                        Button {
                                            autoOpenMergePicker = true
                                            selectedIndexEntry = indexEntry
                                        } label: {
                                            Label(String(localized: "people.detail.mergeManual",
                                                         defaultValue: "Merge with another person…"),
                                                  systemImage: "person.2.badge.gearshape")
                                        }
                                    }
                                }
                                #if os(iOS)
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    mentionsButton(for: indexEntry).tint(.accentColor)
                                }
                                #endif
                            }
                        }
                    }
                }.measuresLastRows()
                #if os(iOS)
                .listStyle(.insetGrouped)
                #else
                .listStyle(.inset)
                #endif
            }
        }
        .navigationTitle(String(localized: "people.title", defaultValue: "People"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(pinsInlineTitle ? .inline : .large)
        #endif
        .searchable(
            text: $searchText,
            prompt: String(localized: "people.search.prompt", defaultValue: "Search people")
        )
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showCorrections = true
                } label: {
                    Label(String(localized: "people.corrections.toolbar", defaultValue: "Corrections"),
                          systemImage: "arrow.uturn.backward.circle")
                }
                .help(String(localized: "people.corrections.toolbar.help",
                             defaultValue: "Review and undo your merge and separate corrections"))
            }
        }
        // Again once there is a store, for a page open since before there was one (L173).
        .task(id: appState.personMentionStore == nil) { await loadPeople() }
        // Live corrections signal: reload whenever ANY surface applies or undoes a
        // person correction (detail sheets launched from front-matter/compilation views
        // don't hold an onCorrection closure into this list — the app-wide generation
        // counter covers them, and any other open People surface, reactively).
        .onChange(of: appState.personRollupGeneration) { _, _ in
            Task { await loadPeople() }
        }
        .sheet(item: $selectedIndexEntry, onDismiss: { autoOpenMergePicker = false }) { indexEntry in
            PersonIndexDetailSheet(indexEntry: indexEntry,
                                   openMergePickerOnAppear: autoOpenMergePicker,
                                   onCorrection: {
                Task { await loadPeople() }
            })
            // #338 step 4: thread this window's scene into the detail sheet (and its nested sheets).
            .environment(\.sceneID, sceneID)
        }
        .sheet(isPresented: $showCorrections) {
            PersonCorrectionsSheet(onChange: { Task { await loadPeople() } })
        }
    }

    // MARK: - Data Loading

    private func loadPeople() async {
        // With no store the page goes on loading, or says that the index would not open. Until L173 it said "No People
        // Indexed" in both cases.
        guard let store = appState.personMentionStore else { return }
        let generation = appState.personRollupGeneration
        let entries: [PersonIndexEntry]
        do {
            entries = try await store.allPersonsSortedByName()
            unread = nil
        } catch {
            // The people of an earlier read don't stay: a new grouping numbers everyone again, so a row could open another
            // person's page.
            entries = []
            unread = FailureWords.peopleNotRead(error, "Reading the people")
        }
        // Where the volumes' own names can't be read, the field goes on finding people by the names in the rows.
        spellings = await FailureWords.passingOver("Reading people’s other names") { try await store.spellings() } ?? PersonSpellings(of: entries)
        sections = PersonIndexSection.makeSections(from: entries)
        candidateRollupIds = await FailureWords.passingOver("Reading who may be one person") { try await store.rollupIdsWithCandidates() } ?? []
        readGeneration = generation
        isLoading = false
    }

    /// Opens People tagged's page on the Editors’ Annotations axis (lane D): on iPhone and iPad in
    /// this Browse, whose `BrowserView` consumes the hand-off; on the Mac in the Corpus Browser, which
    /// comes forward.
    private func openTaggedVolumes() {
        appState.openAnnotationLayer(.people, from: sceneID)
        #if os(macOS)
        openWindow.fronting(id: "frus.corpusBrowser")
        #endif
    }

    /// A "Find all mentions" action for a cluster, used in the row context menu and iOS swipe.
    /// macOS opens the Search window directly, binding it to this People window's own
    /// provenance so result clicks land where the People browser's opens do.
    @ViewBuilder
    private func mentionsButton(for indexEntry: PersonIndexEntry) -> some View {
        Button {
            appState.openSearch(SearchParameters(personRollupId: indexEntry.rollupId,
                                                      personLabel: indexEntry.entry.name), from: sceneID)
            #if os(macOS)
            appState.bindTool(.search, to: appState.provenance(of: .people))
            openWindow.fronting(id: "frus.search")
            #else
            appState.openTab(.search, from: sceneID)
            #endif
        } label: {
            Label(String(localized: "people.row.findMentions", defaultValue: "Find all mentions"),
                  systemImage: "magnifyingglass")
        }
        .disabled(indexEntry.mentionCount == 0)
    }
}

extension PersonIndexView {

    /// How many documents name a person, as VoiceOver reads the row's number: "12 documents". The count is `CountCopy`'s,
    /// so one reads "1 document" and a count past 999 is grouped (row L110, from L103's §5). It said "mentions" until row
    /// L176: the index counts a document once for each person it names, however often it names them (the owner's answer
    /// 838).
    ///
    /// - Parameter count: How many indexed documents name the person.
    /// - Returns: The phrase.
    nonisolated static func spokenMentionCount(_ count: Int) -> String {
        CountCopy.documents(count)
    }
}

// MARK: - PersonIndexSection

struct PersonIndexSection: Identifiable {
    let letter: String
    let entries: [PersonIndexEntry]
    var id: String { letter }

    static func makeSections(from entries: [PersonIndexEntry]) -> [PersonIndexSection] {
        var dict: [String: [PersonIndexEntry]] = [:]
        for e in entries {
            let letter = e.entry.name.isEmpty
                ? "#"
                : String(e.entry.name.prefix(1).uppercased())
            dict[letter, default: []].append(e)
        }
        return dict.keys.sorted().map { PersonIndexSection(letter: $0, entries: dict[$0]!) }
    }
}

// MARK: - PersonIndexRow

private struct PersonIndexRow: View {
    let indexEntry: PersonIndexEntry
    /// The spelling a volume prints that the typed name found, where the person's own name hasn't its words (#2350).
    let printedSpelling: String?
    /// Whether this rollup has a pending "possibly the same" suggestion (Phase 4 hint).
    let hasCandidate: Bool
    let onTap: () -> Void

    /// `role · era · N volumes`, omitting whichever parts are absent.
    private var subtitle: String? {
        var parts: [String] = []
        if let roleEra = indexEntry.entry.roleEraSubtitle { parts.append(roleEra) }
        if indexEntry.volumeCount > 1 {
            parts.append(CountCopy.phrase(indexEntry.volumeCount,
                                          one: String(localized: "people.row.volumeCount.one",
                                                      defaultValue: "%@ volume"),
                                          many: String(localized: "people.row.volumeCount.many",
                                                       defaultValue: "%@ volumes")))
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    /// One combined VoiceOver label — name, subtitle, labeled mention count, and the
    /// possible-duplicate hint — so the row reads as a single stop instead of four elements.
    private var accessibilityLabelText: String {
        var parts: [String] = [indexEntry.entry.name]
        if let printedSpelling { parts.append(PrintedSpelling.line(printedSpelling)) }
        if let subtitle { parts.append(subtitle) }
        if indexEntry.mentionCount > 0 {
            parts.append(PersonIndexView.spokenMentionCount(indexEntry.mentionCount))
        }
        if hasCandidate {
            parts.append(String(localized: "people.row.candidate.a11y", defaultValue: "Possible duplicate"))
        }
        return parts.joined(separator: ", ")
    }

    var body: some View {
        Button(action: onTap) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(indexEntry.entry.name)
                        .font(.body)
                        .foregroundStyle(.primary)
                    if let printedSpelling {
                        Text(PrintedSpelling.line(printedSpelling))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if let subtitle {
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                Spacer()
                if hasCandidate {
                    Image(systemName: "person.crop.circle.badge.questionmark")
                        .font(.caption)
                        .foregroundStyle(.tint)
                        .help(String(localized: "people.row.candidate.help",
                                     defaultValue: "May be the same as another person — open to review"))
                }
                if indexEntry.mentionCount > 0 {
                    Text("\(indexEntry.mentionCount)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.secondary.opacity(0.12))
                        .clipShape(Capsule())
                }
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            // #312 follow-up: no frame needed — the Spacer already makes this HStack full width.
            // contentShape is what makes the gaps around the name, count capsule and chevron
            // tappable, since `.buttonStyle(.plain)` hit-tests only opaque content.
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabelText)
    }
}

// MARK: - PersonIndexDetailSheet

/// Sheet shown when a person row is tapped in `PersonIndexView` or `FrontMatterPersonsView`.
///
/// Displays name, biographical description, and mention count. The mention count is loaded
/// asynchronously on appear so callers can pass any initial value (including 0) without a
/// blocking actor call at the tap site. The "Find all mentions" button triggers a
/// person-filtered search and dismisses the sheet.
///
/// ## Platform layout
/// iOS keeps `NavigationStack` + toolbar Done. The macOS body follows the codebase's
/// documented sheet pattern (UI audit gap 11): plain `VStack` with a header row, the
/// shared list, and a bottom-right Done button — no `NavigationStack` chrome, which
/// renders sidebar-style artifacts inside macOS sheets.
///
/// Version history:
///   1.0 — Person rollup program: initial implementation (merge/split corrections added
///          across Phases 2–5)
///   1.1 — Session 2026-07-04 (macOS UI audit gap 11): macOS body normalized to
///          VStack + bottom-right Done; shared `detailList` extracted
///   1.2 — Session 4 / #243: manual "Merge with another person…" (searchable picker +
///          confirmation with a differing-authority warning); the merge/split/manual
///          paths share one `applyCorrection` tail (persist → consolidate → announce →
///          refresh → dismiss); per-person Merge/Separate a11y labels
///   1.3 — Session 4 review: reentrancy guard raised before the representative-member
///          awaits; in-progress + completion VoiceOver announcements; the correction tail
///          delegates to `PersonClusterOverrideStore.saveAndReconsolidate` and bumps the
///          app-wide corrections generation; `openMergePickerOnAppear` context-menu entry
///   1.4 — #264: volume-level person↔subject affinity chips — the person's per-volume
///          mention counts (new `volumeMentionCounts(forRollupId:)`) joined against the
///          bundled volume subject profiles; chips reuse the Session-9 styling and pivot
///          to the shared `VolumeSubjectVolumesSheet`; the caption states the volume
///          grain explicitly (doc-level tags stay retired until #261 clears)
///   1.5 — #1370: the sheet's one lifespan line sits in the header beside the register's role,
///          under the register's chip (`PersonLifespan`: the authority's years, POCOM's filling
///          a gap); the Career footer no longer prints POCOM's lifespan; the Active row reads
///          the rollup's corrected span, which no longer holds the authority's life years
///   1.6 — 2026-11-14 (FRUS Explorer Light, S21g's follow-up): `PersonSubjectAffinity` and
///          `PersonLifespan`, which sat between this comment and the sheet, are FRUSCoreKit's, public
///          and unchanged (`Browser/VolumeSubjectProfiles.swift`, `Models/POCOMIndex.swift`)
///   1.7 — 2026-11-15: #1905 (L15) — the Subjects note is followed by the subject data's caption
///   1.8 — 2026-12-22 (row L173): a post in Career says what the register says of it, how it ended
///          without the register's loose "on" and then the register's own note, both at the dates' size
///          and gray; 64 posts were listed as though the person had held them. And the section's line says
///          that some of the register's titles and countries' names are later ones (the owner's answer 777)
///   1.9 — 2026-12-28 (row L183, #2349; decision 1580, the owner's answer 932): the Office's own role shows only where no
///          volume says the same for the person. It was compared with the one line shown, so Kennedy's page would have read
///          "Democratic Senator from Massachusetts" under "President of the United States"
///   1.10 — 2026-12-30 (row L210): someone from a volume's list whose documents can't be read isn't given "0 documents", and a
///          merge of two people who can't be read says so, where it did nothing
struct PersonIndexDetailSheet: View {

    let indexEntry: PersonIndexEntry
    /// When `true`, the merge picker opens as soon as this sheet's rollup id is resolved —
    /// the row context-menu "Merge with another person…" shortcut (#243 plan item 2).
    var openMergePickerOnAppear: Bool = false
    /// Called after a correction (merge) changes the rollup, so the caller can reload its list.
    var onCorrection: (() -> Void)? = nil

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    /// #338 step 4: this window's scene (received from the presenter), re-injected into the nested
    /// cross-volume sheet so its volume-open hand-off targets THIS window.
    @Environment(\.sceneID) private var sceneID
    #if os(macOS)
    /// Opens the Search window directly for "Find all mentions" (the MainWindowView
    /// relay is retired — provenance PR 2).
    @Environment(\.openWindow) private var openWindow
    #endif

    /// Cross-corpus mention count loaded asynchronously on appear.
    /// Already correct for rollup entries from `PersonIndexView`; resolved here for the per-volume
    /// front-matter case (`FrontMatterPersonsView` passes 0 + a `sourceVolumeId`).
    @State private var resolvedMentionCount: Int?
    /// Rollup id resolved for a per-volume front-matter entry, used by "Find all mentions".
    @State private var resolvedRollupId: Int?
    /// Authority id / VIAF id resolved for a per-volume front-matter entry (Phase 5).
    @State private var resolvedAuthorityId: Int?
    @State private var resolvedViafId: String?
    /// Presents the searchable person picker for a manual merge (#243).
    @State private var showMergePicker = false
    /// The person chosen in the picker, awaiting merge confirmation.
    @State private var pendingMergeTarget: PersonIndexEntry?

    /// "Possibly the same person" suggestions for this rollup (Phase 2 candidates).
    @State private var candidates: [PersonMergeCandidate] = []
    /// The per-volume records folded into this rollup (Phase 4 drill-in).
    @State private var members: [PersonRollupMember] = []
    /// What the Office's people data says of the person, where no volume says it (``registerRole(_:besides:)``). It's worked
    /// out once the records above are read, so that it never shows and then goes.
    @State private var registerRole: String?
    /// True while a correction (merge or separate) is being applied + the rollup re-consolidated.
    @State private var isMerging = false
    /// What the page says in place of the person's documents, where they couldn't be looked up in the index (row L210): it
    /// gave "0 documents", and said that only a volume's list names them.
    @State private var unread: String?
    /// What it says under the button that merges, where the two people couldn't be read, and nothing was merged (row L210).
    @State private var mergeUnread: String?

    /// Volume-level subject affinities (#264): subjects characteristic of the volumes where
    /// this person is mentioned, weighted by the person's footprint in each volume. Empty when
    /// the person has no indexed mentions or the bundled profiles are absent.
    @State private var subjectAffinities: [PersonSubjectAffinity.Ranked] = []
    /// The affinity chip whose cross-volume pivot sheet is open, or `nil`.
    @State private var selectedAffinitySubject: VolumeSubjectProfiles.ResolvedSubject?

    private var displayCount: Int { resolvedMentionCount ?? indexEntry.mentionCount }
    private var effectiveRollupId: Int? { indexEntry.rollupId ?? resolvedRollupId }
    private var effectiveAuthorityId: Int? { indexEntry.authorityId ?? resolvedAuthorityId }
    private var effectiveViafId: String? { indexEntry.viafId ?? resolvedViafId }

    /// The bundled authority entry for this person, when they are reconciled (#736).
    ///
    /// Read straight from the bundled index rather than the rollup row, because the rollup stores
    /// only `authority_id`/`viaf_id` — the schema-v2 additions (POCOM slug, Wikidata, role text)
    /// live in the JSON and adding three columns to the rollup would force a reindex to show a
    /// subtitle.
    private var authorityEntry: PersonAuthorityIndex.AuthorityEntry? {
        guard let id = effectiveAuthorityId else { return nil }
        return PersonAuthorityIndexStore.shared?.entry(for: id)
    }

    /// This person's POCOM career, when the authority entry names a slug and the register has
    /// appointments for it (#736).
    private var career: POCOMCareer? {
        guard let slug = authorityEntry?.s, !slug.isEmpty else { return nil }
        return POCOMIndexStore.shared?.career(forSlug: slug)
    }

    var body: some View {
        Group {
            #if os(macOS)
            macBody
            #else
            iOSBody
            #endif
        }
        .task {
            await readPerson()
            // Context-menu shortcut: jump straight into the merge picker once the rollup
            // id is known (immediate for People-browser rows; resolved above for
            // front-matter entries).
            if openMergePickerOnAppear && effectiveRollupId != nil {
                showMergePicker = true
            }
        }
    }

    /// Reads what the index has of the person: as the page opens, and again where *Retry* asks for it (row L210).
    private func readPerson() async {
        // Browser rollup entries already carry the correct count + rollup id. A per-volume
        // front-matter entry resolves its rollup here for the cross-corpus count and search.
        if indexEntry.rollupId == nil,
           let volumeId = indexEntry.sourceVolumeId,
           let store = appState.personMentionStore {
            do {
                let resolved = try await store.rollupEntry(forVolumeId: volumeId, ref: indexEntry.entry.ref)
                resolvedRollupId = resolved?.rollupId
                resolvedMentionCount = resolved?.mentionCount ?? 0
                resolvedAuthorityId = resolved?.authorityId
                resolvedViafId = resolved?.viafId
                unread = nil
            } catch {
                unread = FailureWords.peopleNotRead(error, "Looking up a person whom a volume lists")
            }
        }
        await loadCorrectionContext()
        registerRole = Self.registerRole(
            authorityEntry?.r, besides: [indexEntry.entry.description] + members.map(\.entry.description))
        await loadSubjectAffinities()
    }

    /// The role that the Office's people data gives a person, to show under the volumes' own line: `nil` where a volume says
    /// the same for them, in whichever of its words (`PersonLine.isSaid(_:in:)`).
    ///
    /// Over the whole series 12,749 people have such a role, and it shows for 1,083. Compared with the one line shown, as it
    /// was until #2349, it showed for 5,786.
    ///
    /// - Parameters:
    ///   - role: The role, if the data has one.
    ///   - descriptions: What the volumes' lists say of the person, the line shown among them.
    nonisolated static func registerRole(_ role: String?, besides descriptions: [String?]) -> String? {
        guard let role, !role.isEmpty, !PersonLine.isSaid(role, in: descriptions.compactMap(\.self)) else { return nil }
        return role
    }

    // MARK: - Platform bodies

    #if os(macOS)
    /// macOS-native sheet layout (UI audit gap 11): header row + shared list +
    /// bottom-right Done — no `NavigationStack` chrome inside the sheet.
    private var macBody: some View {
        VStack(spacing: 0) {
            HStack {
                Text(indexEntry.entry.name)
                    .font(.headline)
                    .lineLimit(1)
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 12)

            Divider()

            detailList

            Divider()

            HStack {
                Spacer()
                Button(String(localized: "common.done", defaultValue: "Done")) { dismiss() }
                    .keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
        }
        .frame(minWidth: 360, minHeight: 320)
    }
    #else
    /// iOS sheet layout — `NavigationStack` with an inline title and toolbar Done.
    private var iOSBody: some View {
        NavigationStack {
            detailList
                .navigationTitle(indexEntry.entry.name)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(String(localized: "common.done", defaultValue: "Done")) { dismiss() }
                    }
                }
        }
    }
    #endif

    // MARK: - Career (#736)

    /// The person's posts, from the Principal Officers and Chiefs of Mission register.
    ///
    /// ## A list of rows, not a drawn timeline
    /// A visual timeline would have to choose pixel positions for dates that are frequently
    /// partial — the register records "1935" with no month for a great many early appointments —
    /// and would need its own Dynamic Type and VoiceOver handling. Rows in document order get
    /// both for free and never imply a precision the source does not have.
    ///
    /// The dates are printed exactly as the register writes them for the same reason: a formatter
    /// would have to invent the missing month and day.
    @ViewBuilder
    private func careerSection(_ career: POCOMCareer) -> some View {
        WrappingFooterSection {
            ForEach(career.a) { assignment in
                VStack(alignment: .leading, spacing: 2) {
                    Text(assignment.titleText)
                        .font(.subheadline)
                    if let range = assignment.dateRangeText {
                        Text(range)
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    // How the post ended, then the register's note on the post itself. Both are often
                    // the only thing here that tells a rotation from an incident ("Died at post"), or a
                    // post held from one that wasn't ("Declined appointment."), so they're as easy to
                    // read as the dates.
                    if let ending = assignment.endNoteText {
                        Text(ending)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if let note = assignment.pn {
                        Text(note)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 1)
                .accessibilityElement(children: .combine)
            }
        } header: {
            Text(String(localized: "people.detail.career", defaultValue: "Career"))
        } footer: {
            VStack(alignment: .leading, spacing: 2) {
                // No life years here (#1370): the header prints the sheet's one lifespan, the
                // authority's years with POCOM's filling a gap, so this footer would repeat it — or
                // contradict it, for the two people the sources disagree on.
                // Named, because these are the Department's own appointment records and a reader
                // should know this is not something the app inferred from the documents. And what it
                // does to a title (L173; the owner's answer 777): it keeps one title for a post and
                // one name for a country, usually the latest, so George Kennan's embassy of 1952
                // is listed under Russia.
                Text(String(localized: "people.detail.career.source",
                            defaultValue: "From the Department’s Principal Officers and Chiefs of Mission register. The register lists some older posts under a later title, and some countries under a later name. Check a title in the volumes before you cite it."))
                // **The chip adds the half the sentence leaves out.** The sentence says whose
                // records these are; it does not say that *attaching this career to this person*
                // is a join the app made. The chip's method sentence does — "the join is this
                // app's; a record it could not match is absent rather than wrong" — which is what
                // a reader needs before concluding from an empty Career section that somebody held
                // no post. This is also the footer grain the row had to compose in, beside the
                // inline grain above.
                ProvenanceChip(source: .ohPeopleRegister)
            }
            .font(.caption2)
        }
    }

    /// The sectioned person detail shared by both platform bodies.
    private var detailList: some View {
        List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(indexEntry.entry.name)
                            .font(.title2.bold())
                        // **The wave's clearest case, and the reason PV-5 badges per claim rather
                        // than per screen.** The two lines below are both secondary-styled prose
                        // about the same person, sitting one above the other — and they come from
                        // different places. The description is the volumes' own words; the role is
                        // the Office of the Historian's register. Nothing on screen distinguished
                        // them, so a reader writing "FRUS describes him as…" had no way to know
                        // which of the two they were quoting.
                        if let desc = indexEntry.entry.description, !desc.isEmpty {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(desc)
                                    .font(.body)
                                    .foregroundStyle(.secondary)
                                ProvenanceChip(source: .frusText)
                            }
                        }
                        // The register's two claims about the person, under its one chip: life
                        // years (#1370) and role text (#736). Life years come from the authority,
                        // gaps filled from POCOM, and are the sheet's only lifespan — the Career
                        // footer no longer prints a second, and the Active row below is the
                        // volumes' years, not these. The role is shown only where no volume says it:
                        // upstream took most of its wording from the editors' lists, and one volume's
                        // words under another's look like a second opinion.
                        let lifespan = PersonLifespan.text(authority: authorityEntry, career: career)
                        if lifespan != nil || registerRole != nil {
                            VStack(alignment: .leading, spacing: 3) {
                                if let lifespan {
                                    Text(lifespan)
                                        .font(.subheadline.monospacedDigit())
                                        .foregroundStyle(.secondary)
                                }
                                if let registerRole {
                                    Text(registerRole)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                ProvenanceChip(source: .ohPeopleRegister)
                            }
                        }
                        if effectiveAuthorityId != nil {
                            Label(
                                String(localized: "people.detail.reconciled",
                                       defaultValue: "Reconciled identity"),
                                systemImage: "checkmark.seal"
                            )
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .help(String(localized: "people.detail.reconciled.help",
                                         defaultValue: "Matched to the bundled name-authority data"))
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section {
                    if let unread {
                        UnreadListRow(sentence: unread) { Task { await readPerson() } }
                    } else {
                        LabeledContent(
                            String(localized: "people.detail.mentions", defaultValue: "Mentions")
                        ) {
                            if indexEntry.rollupId == nil && resolvedMentionCount == nil && indexEntry.mentionCount == 0 {
                                // Per-volume front-matter entry still resolving its cross-corpus count.
                                HStack(spacing: 6) {
                                    ProgressView().controlSize(.mini)
                                    Text(String(localized: "people.detail.mentions.loading",
                                                defaultValue: "Loading…"))
                                        .foregroundStyle(.secondary)
                                }
                            } else {
                                Text("\(displayCount) document\(displayCount == 1 ? "" : "s")")
                            }
                        }
                    }
                    // The volumes' years, never the life years in the header (#1370): for a People
                    // identity, its persons-list entries and the dated body documents mentioning
                    // it; for one volume's list entry, the years that entry prints.
                    if let era = indexEntry.entry.eraText {
                        LabeledContent(
                            String(localized: "people.detail.active", defaultValue: "Active"),
                            value: era
                        )
                    }
                }

                // #264: person↔subject affinity chips — volume-level, mirroring the volume
                // detail's "Top subjects" chips (Session 9) including the cross-volume pivot.
                if !subjectAffinities.isEmpty {
                    Section {
                        #if os(macOS)
                        let showsIndicators = true
                        #else
                        let showsIndicators = false
                        #endif
                        ScrollView(.horizontal, showsIndicators: showsIndicators) {
                            HStack(spacing: 6) {
                                ForEach(subjectAffinities) { affinity in
                                    affinityChip(affinity)
                                }
                            }
                            .padding(.vertical, 1)
                        }
                        Text(SubjectDataCaption.trailing(String(localized: "people.detail.subjects.note",
                                    defaultValue: "Volume-level: subjects characteristic of the volumes where this person is mentioned — not per-document tags.")))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    } header: {
                        Text(String(localized: "people.detail.subjects.header",
                                    defaultValue: "Subjects"))
                    }
                }

                Section {
                    Button {
                        appState.openSearch(SearchParameters(personRollupId: effectiveRollupId,
                                                                  personLabel: indexEntry.entry.name), from: sceneID)
                        #if os(macOS)
                        // Direct open (the MainWindowView relay is retired — provenance
                        // PR 2), bound to the People window's own provenance.
                        appState.bindTool(.search, to: appState.provenance(of: .people))
                        openWindow.fronting(id: "frus.search")
                        #else
                        appState.openTab(.search, from: sceneID)
                        #endif
                        dismiss()
                    } label: {
                        Label(
                            String(localized: "people.detail.findMentions",
                                   defaultValue: "Find all mentions"),
                            systemImage: "magnifyingglass"
                        )
                    }
                    .rowIconDims()
                    .disabled(displayCount == 0)
                    .help(String(localized: "people.detail.findMentions.help",
                                 defaultValue: "Open Search filtered to documents that mention this person"))

                    if displayCount == 0
                        && !(indexEntry.rollupId == nil && resolvedMentionCount == nil && indexEntry.mentionCount == 0) {
                        Text(String(localized: "people.detail.findMentions.noMentions",
                                    defaultValue: "This person has no indexed document mentions to open — they appear only in a volume’s front-matter person list."))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }

                    if let viaf = effectiveViafId, !viaf.isEmpty,
                       let url = URL(string: "https://viaf.org/viaf/\(viaf)") {
                        Link(destination: url) {
                            Label(String(localized: "people.detail.viaf", defaultValue: "View on VIAF"),
                                  systemImage: "link")
                        }
                        .help(String(localized: "people.detail.viaf.help",
                                     defaultValue: "Open this person’s VIAF authority record"))
                        .accessibilityHint(String(localized: "people.detail.viaf.a11y",
                                                  defaultValue: "Opens in your browser"))
                    }
                    // Wikidata (#736). The overlay's ids are taken only where the identifier rule
                    // corroborates them (#1767): 1,855 of the bundle's 12,841 records carry one,
                    // about one reconciled person in seven.
                    if let url = authorityEntry?.wikidataURL {
                        Link(destination: url) {
                            Label(String(localized: "people.detail.wikidata",
                                         defaultValue: "View on Wikidata"),
                                  systemImage: "link")
                        }
                        .help(String(localized: "people.detail.wikidata.help",
                                     defaultValue: "Open this person’s Wikidata item"))
                        .accessibilityHint(String(localized: "people.detail.wikidata.a11y",
                                                  defaultValue: "Opens in your browser"))
                    }
                }

                if let career, !career.a.isEmpty { careerSection(career) }

                if effectiveRollupId != nil {
                    WrappingFooterSection {
                        Button {
                            showMergePicker = true
                        } label: {
                            Label(String(localized: "people.detail.mergeManual",
                                         defaultValue: "Merge with another person…"),
                                  systemImage: "person.2.badge.gearshape")
                        }
                        .rowIconDims()
                        .disabled(isMerging)
                        .help(String(localized: "people.detail.mergeManual.help",
                                     defaultValue: "Combine this identity with another person you choose"))
                        if let mergeUnread {
                            Text(mergeUnread).font(.callout).foregroundStyle(.secondary)
                        }
                    } footer: {
                        Text(String(localized: "people.detail.mergeManual.footer",
                                    defaultValue: "Use this when one person appears under different names and the app kept them apart. The change syncs across your devices and can be undone from Corrections."))
                    }
                }

                if !candidates.isEmpty {
                    WrappingFooterSection {
                        ForEach(candidates) { candidate in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(candidate.name)
                                        .font(.body)
                                    if let reason = candidate.reason {
                                        Text(reason)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                Button {
                                    Task { await merge(with: candidate) }
                                } label: {
                                    Text(String(localized: "people.detail.merge", defaultValue: "Merge"))
                                }
                                .buttonStyle(.borderless)
                                .disabled(isMerging)
                                .accessibilityLabel(String(format: String(
                                    localized: "people.detail.merge.a11y %@",
                                    defaultValue: "Merge %@ into this person"), candidate.name))
                            }
                        }
                    } header: {
                        Text(String(localized: "people.detail.possiblySame.header",
                                    defaultValue: "Possibly the Same Person"))
                    } footer: {
                        Text(String(localized: "people.detail.possiblySame.footer",
                                    defaultValue: "Merge if these records refer to the same person. The change syncs across your devices."))
                    }
                }

                if members.count > 1 {
                    WrappingFooterSection {
                        ForEach(members) { member in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(member.entry.name)
                                        .font(.body)
                                    Text(member.volumeId)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button(role: .destructive) {
                                    Task { await separate(member) }
                                } label: {
                                    Text(String(localized: "people.detail.separate", defaultValue: "Separate"))
                                }
                                .buttonStyle(.borderless)
                                .disabled(isMerging)
                                .accessibilityLabel(String(format: String(
                                    localized: "people.detail.separate.a11y %@",
                                    defaultValue: "Separate %@ into its own identity"), member.entry.name))
                            }
                        }
                    } header: {
                        Text(String(localized: "people.detail.records.header",
                                    defaultValue: "Records in This Identity (\(members.count))"))
                    } footer: {
                        Text(String(localized: "people.detail.records.footer",
                                    defaultValue: "Separate a record if it refers to a different person."))
                    }
                }
        }.measuresLastRows()
        .sheet(isPresented: $showMergePicker) {
            PersonMergePickerSheet(excludingRollupId: effectiveRollupId) { picked in
                pendingMergeTarget = picked
            }
        }
        // #264 chip pivot: the same cross-volume sheet the volume detail's subject chips
        // open. `excluding: ""` excludes nothing — every covering volume is relevant here.
        // `onNavigate` dismisses THIS detail sheet too: a row tap hands off to the browse
        // surface, and leaving the person sheet up would cover the navigation it triggered.
        .sheet(item: $selectedAffinitySubject) { subject in
            VolumeSubjectVolumesSheet(subject: subject, currentVolumeId: "",
                                      onNavigate: { dismiss() })
                .environment(\.sceneID, sceneID)
        }
        .alert(
            String(localized: "people.detail.mergeConfirm.title", defaultValue: "Merge these identities?"),
            isPresented: Binding(get: { pendingMergeTarget != nil },
                                 set: { if !$0 { pendingMergeTarget = nil } }),
            presenting: pendingMergeTarget
        ) { target in
            Button(String(localized: "people.detail.mergeConfirm.action", defaultValue: "Merge"),
                   role: .destructive) {
                Task { await manualMerge(with: target) }
            }
            Button(String(localized: "common.cancel", defaultValue: "Cancel"), role: .cancel) {}
        } message: { target in
            Text(mergeConfirmMessage(for: target))
        }
    }

    // MARK: - Corrections (Phase 3 merge / Phase 4 split)

    /// One affinity chip (#264) — the volume-detail chip styling (Session 9), pivoting to the
    /// shared cross-volume subject sheet on tap.
    @ViewBuilder
    private func affinityChip(_ affinity: PersonSubjectAffinity.Ranked) -> some View {
        Button {
            selectedAffinitySubject = affinity.subject
        } label: {
            Text(affinity.subject.name)
                .font(.caption)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.accentColor.opacity(0.12))
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(affinity.subject.name)
        .accessibilityValue(String(
            localized: "people.detail.subjectChip.a11yValue",
            defaultValue: "\(affinity.subject.category), in \(affinity.volumeCount) volume\(affinity.volumeCount == 1 ? "" : "s") mentioning this person"))
        .accessibilityHint(String(localized: "browser.volume.subjectChip.hint",
                                  defaultValue: "Shows other volumes covering this subject"))
        .help(String(localized: "people.detail.subjectChip.help",
                     defaultValue: "Subject of volumes where this person is mentioned — click to see all volumes covering it"))
    }

    /// Computes the volume-level person↔subject affinities (#264).
    ///
    /// Join: the person's per-volume distinct-document mention counts
    /// (`PersonMentionStore.volumeMentionCounts(forRollupId:)`, one GROUP-BY query) × the
    /// bundled volume subject profiles (`topSubjects(forVolumeId:)`, an in-memory dict hit per
    /// volume). Affinity weight = Σ (person's doc count in volume × subject's score in that
    /// volume), so a subject scores high when it characterizes the volumes where the person
    /// appears MOST — not merely any volume they brush. Top 8 by weight; name-tiebroken for
    /// determinism.
    private func loadSubjectAffinities() async {
        guard let rollupId = effectiveRollupId,
              let store = appState.personMentionStore,
              let profiles = VolumeSubjectProfilesStore.shared,
              let counts = await FailureWords.passingOver("Reading a person’s volumes", { try await store.volumeMentionCounts(forRollupId: rollupId) }),
              !counts.isEmpty else { return }
        subjectAffinities = PersonSubjectAffinity.rank(
            mentionCounts: counts,
            topSubjectsByVolume: profiles.topSubjects(forVolumeId:),
            limit: 8)
    }

    private func loadCorrectionContext() async {
        guard let rollupId = effectiveRollupId, let store = appState.personMentionStore else { return }
        let raw = await FailureWords.passingOver("Reading who a person may be") { try await store.candidates(forRollupId: rollupId) } ?? []
        candidates = raw.map { PersonMergeCandidate(rollupId: $0.rollupId, name: $0.name, reason: $0.reason) }
        members = await FailureWords.passingOver("Reading a person’s entries") { try await store.members(forRollupId: rollupId) } ?? []
    }

    /// The shared tail of every correction (merge, manual merge, separate): persist the override
    /// just inserted by `insert` and re-consolidate the rollup live (via the store's shared
    /// `saveAndReconsolidate`), announce progress and completion for VoiceOver (re-consolidation
    /// takes seconds on a large corpus), bump the app-wide corrections signal, refresh the
    /// launching list via `onCorrection`, and dismiss. `insert` performs the SwiftData mutation
    /// on the main-actor context and runs only once the pipeline is confirmed available.
    ///
    /// - Parameters:
    ///   - announcement: The localized VoiceOver completion announcement.
    ///   - insert: The override insertion (a `PersonClusterOverrideStore.merge`/`split` call).
    private func applyCorrection(announcement: String, _ insert: (ModelContext) -> Void) async {
        guard let pipeline = appState.indexingPipeline else { return }
        isMerging = true
        defer { isMerging = false }
        AccessibilityNotification.Announcement(
            String(localized: "people.detail.correction.inProgress",
                   defaultValue: "Applying correction…")).post()
        insert(modelContext)
        await PersonRollupRefresh.afterCorrection(context: modelContext, pipeline: pipeline,
                                                  appState: appState)
        AccessibilityNotification.Announcement(announcement).post()
        onCorrection?()
        dismiss()
    }

    /// Records a "split" correction detaching `member` into its own identity, re-consolidates so it
    /// takes effect immediately, then dismisses.
    private func separate(_ member: PersonRollupMember) async {
        guard !isMerging else { return }
        await applyCorrection(
            announcement: String(format: String(localized: "people.detail.separate.done %@",
                                                 defaultValue: "Separated %@"), member.entry.name)
        ) { context in
            PersonClusterOverrideStore.split((volumeId: member.volumeId, ref: member.entry.ref),
                                             context: context)
        }
    }

    /// Records a "merge" correction from a candidate suggestion.
    private func merge(with candidate: PersonMergeCandidate) async {
        await mergeRollup(candidate.rollupId, named: candidate.name)
    }

    /// Records a "merge" correction from an arbitrary person chosen in the merge picker (#243).
    private func manualMerge(with entry: PersonIndexEntry) async {
        guard let rollupId = entry.rollupId else { return }
        await mergeRollup(rollupId, named: entry.entry.name)
    }

    /// Resolves this rollup and `otherRollupId` to their stable `(volumeId, ref)` member anchors and
    /// records a must-link merge override between them. Shared by the candidate and manual paths.
    /// `isMerging` is raised BEFORE the representative-member lookups so a double-tap cannot enter
    /// twice during those awaits (the buttons disable on it).
    private func mergeRollup(_ otherRollupId: Int, named otherName: String) async {
        guard !isMerging else { return }
        isMerging = true
        defer { isMerging = false }
        guard let store = appState.personMentionStore, let myRollup = effectiveRollupId else { return }
        mergeUnread = nil
        let mine: (volumeId: String, ref: String), theirs: (volumeId: String, ref: String)
        do {
            guard let first = try await store.representativeMember(forRollupId: myRollup),
                  let second = try await store.representativeMember(forRollupId: otherRollupId) else { return }
            (mine, theirs) = (first, second)
        } catch {
            let sentence = FailureWords.peopleNotRead(error, "Reading two people to merge")
            mergeUnread = sentence
            AccessibilityNotification.Announcement(sentence).post()
            return
        }
        await applyCorrection(
            announcement: String(format: String(localized: "people.detail.merge.done %1$@ %2$@",
                                                 defaultValue: "Merged %1$@ into %2$@"),
                                 otherName, indexEntry.entry.name)
        ) { context in
            PersonClusterOverrideStore.merge((volumeId: mine.volumeId, ref: mine.ref),
                                             (volumeId: theirs.volumeId, ref: theirs.ref),
                                             context: context)
        }
    }

    /// The merge-confirmation body: names both identities, explains the transitive union, and warns
    /// when both are already matched to *different* Office-of-the-Historian authority records
    /// (advisory — the historian may know better, so the merge is allowed to proceed).
    private func mergeConfirmMessage(for target: PersonIndexEntry) -> String {
        var message = String(format: String(localized: "people.detail.mergeConfirm.message %1$@ %2$@",
            defaultValue: "“%1$@” and “%2$@” will become a single identity. Merging is transitive — if you later merge a third record with either one, all three become one identity. You can undo this from Corrections."),
            target.entry.name, indexEntry.entry.name)
        if let mine = effectiveAuthorityId, let theirs = target.authorityId, mine != theirs {
            message += "\n\n" + String(localized: "people.detail.mergeConfirm.authorityWarning",
                defaultValue: "These records match different entries in the bundled name-authority data, so they may be distinct. Merge only if you’re sure.")
        }
        return message
    }
}

// MARK: - PersonMergeCandidate

/// A "possibly the same person" suggestion shown in `PersonIndexDetailSheet`.
private struct PersonMergeCandidate: Identifiable {
    let rollupId: Int
    let name: String
    let reason: String?
    var id: Int { rollupId }
}

#if os(macOS)

// MARK: - PeopleWindowView

/// Root content for the "People" macOS window scene (`frus.people`, UI audit B5).
///
/// Wraps `PersonIndexView` in a `NavigationStack` so its title and search field
/// anchor to the window toolbar. Replaces the Corpus Browser's People *sheet*, which
/// stacked the person-detail sheet on top of itself — as a window, the index stays
/// browsable beside documents and `PersonIndexView`'s own detail presentation becomes
/// a single window-level modal (no sheet-on-sheet).
///
/// ## Boot guard (copied from the S6 Archival Neighbors pattern)
/// `PersonIndexView.loadPeople()` renders the definitive "No People Indexed" empty
/// state when `appState.personMentionStore` is nil — but the store is only assigned
/// once `bootDownloadManager()` finishes, and a window restored at app launch races
/// that boot. While the store is nil this view shows a "Preparing your index…"
/// placeholder instead, or says that the index would not open; reading the `@Observable` property in `body`
/// re-evaluates the
/// view (and creates `PersonIndexView`, firing its load) once the store appears.
///
/// Version history:
///   1.0 — Session 2026-07-04 (macOS UI audit B5)
///   1.1 — L173 (the owner's answer 799): an index that would not open is said
struct PeopleWindowView: View {

    @Environment(AppState.self) private var appState

    /// Whether the person mention store exists to query; `false` while the app boots.
    private var storeReady: Bool { appState.personMentionStore != nil }

    var body: some View {
        Group {
            if storeReady {
                NavigationStack {
                    PersonIndexView()
                }
            } else {
                ProgressView(String(localized: "people.window.preparing",
                                    defaultValue: "Preparing your index…"))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .givesWayToIndexFailure(in: appState)
            }
        }
        .frame(minWidth: 440, minHeight: 480)
    }
}

#endif // os(macOS)
