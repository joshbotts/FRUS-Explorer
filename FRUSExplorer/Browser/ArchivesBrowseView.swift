// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftUI

// MARK: - ArchivesAxis

/// The Archives browse axis's pure logic (#1051 B-5, A-9): the provenance-type doors,
/// their R-1 drill specs, and the honesty captions — computed from the LIVE artifact
/// coverage block, never copied from doc comments (several in-code figures are stale).
///
/// ## The settled shape (owner decision, 2026-08-22): SIBLING LENSES, never nested
/// The axis offers two ways in side by side — eleven provenance-type doors drilling straight
/// to volume lists, and the collection index (grouped by repository, record group, or not at all) — because **no shipped
/// data maps a collection to a provenance category**. The join was measured many-to-many
/// against the export sample (decimal-file parses land on `txt:` records 76×), the
/// id-prefix + repository heuristic was refuted there, and the schema-2 generator field
/// that nesting would need was explicitly not taken. Do not nest one lens under the other.
///
/// ## Which universe the numbers describe
/// Everything here counts DOCUMENT SOURCE NOTES from `collection-usage-index.json` —
/// the note printed under each document — with `volumeNoteCounts` as the per-volume share
/// denominator. It is NOT `source-provenance-index.json`'s universe (raw `type="source"`
/// elements; a 4,690-note gap, two questions, neither wrong), and never the corpus's
/// 314,616 document divs. The captions say so.
///
/// Version history:
///   1.0 — #1051 B-5: initial implementation
///   1.1 — 2026-10-12: #1643 — `volumeAccessory(documents:sourcedDocuments:locale:)`, the one
///         "N docs · P%" both drills show, singular at one
///   1.2 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`, and a
///         verb or pronoun a count governs agrees with it (the owner's answer 668)
///   1.3 — 2026-12-23 (row L175, the owner's answer 820): the caption says how many of the notes cite the central files, and no
///         longer that 51 volumes "print no notes"; a type's page says what its percentages are; and a share under 1% says so
enum ArchivesAxis {

    /// One provenance-type door: a category and its series-wide reach.
    struct CategoryDoor: Identifiable {
        /// The artifact's category slug (also `SourceProvenanceCategory`'s raw value).
        let slug: String
        /// The localized display name.
        let name: String
        /// Volumes the category reaches.
        let volumeCount: Int
        /// Documents attributed to the category.
        let docCount: Int

        var id: String { slug }
    }

    /// The display name for a category slug, through the shipped localized vocabulary.
    ///
    /// - Parameter slug: The artifact slug.
    /// - Returns: The `SourceProvenanceCategory` display name, or the slug itself for an
    ///   unknown future category (skipped gracefully, never trapped — the enum's rule).
    static func displayName(forCategory slug: String) -> String {
        SourceProvenanceCategory(rawValue: slug)?.displayName ?? slug
    }

    /// The doors, one per provenance category the artifact carries (eleven since #1543), in the
    /// artifact's own display order, with live counts.
    ///
    /// - Parameter usage: The bundled usage index.
    /// - Returns: One door per category the artifact carries.
    static func categoryDoors(usage: CollectionUsageIndex) -> [CategoryDoor] {
        usage.categories.map { slug in
            let byVolume = usage.documentsByVolume(forCategory: slug)
            return CategoryDoor(
                slug: slug,
                name: displayName(forCategory: slug),
                volumeCount: byVolume.count,
                docCount: byVolume.values.reduce(0, +)
            )
        }
    }

    /// The axis's top caption: the population, its reach, and how much of it the first three doors hold, which is what a
    /// reader of this list needs first — every figure from the artifact.
    ///
    /// - Parameter usage: The bundled usage index.
    /// - Returns: The caption.
    static func indexCaption(usage: CollectionUsageIndex) -> String {
        let coverage = usage.coverage
        let noteless = coverage.volumesScanned - coverage.volumesWithNotes
        let caption = CountCopy.phrase(
            coverage.noteCount,
            one: String(localized: "browser.archives.coverage.one",
                        defaultValue: "FRUS’s editors printed a source note with %1$@ document, in %2$@ of the series’ %3$@ volumes. About %4$@%% of those notes cite the Department of State’s central files, which are the first three types below."),
            many: String(localized: "browser.archives.coverage.many",
                         defaultValue: "FRUS’s editors printed a source note with %1$@ documents, in %2$@ of the series’ %3$@ volumes. About %4$@%% of those notes cite the Department of State’s central files, which are the first three types below."),
            then: [coverage.volumesWithNotes.formatted(), coverage.volumesScanned.formatted(),
                   centralFilesSharePercent(usage: usage).formatted()])
        guard noteless > 0 else { return caption }
        return caption + " " + CountCopy.phrase(
            noteless,
            one: String(localized: "browser.archives.coverage.noteless.one",
                        defaultValue: "The other volume has no source notes, so nothing here comes from it."),
            many: String(localized: "browser.archives.coverage.noteless.many",
                         defaultValue: "The other %@ volumes have no source notes, so nothing here comes from them. They include every volume from 1906 or earlier."))
    }

    /// The three categories the central files make, which the artifact lists first, in the order the filing systems replaced one
    /// another.
    static let centralFileCategories: [SourceProvenanceCategory] = [.centralDecimalFile, .subjectNumericFile, .centralForeignPolicyFile]

    /// The share of the notes that cite the central files, as a whole percent.
    ///
    /// - Parameter usage: The bundled usage index.
    /// - Returns: 0–100.
    static func centralFilesSharePercent(usage: CollectionUsageIndex) -> Int {
        guard usage.coverage.noteCount > 0 else { return 0 }
        let documents = centralFileCategories.reduce(0) {
            $0 + usage.documentsByVolume(forCategory: $1.rawValue).values.reduce(0, +)
        }
        return Int((Double(documents) / Double(usage.coverage.noteCount) * 100).rounded())
    }

    /// The share of notes that resolve to a named collection, as a whole percent.
    ///
    /// - Parameter coverage: The artifact's coverage block.
    /// - Returns: 0–100.
    static func collectionSharePercent(coverage: CollectionUsageIndex.Coverage) -> Int {
        guard coverage.noteCount > 0 else { return 0 }
        return Int((Double(coverage.notesInACollection) / Double(coverage.noteCount) * 100)
            .rounded())
    }

    /// A volume's accessory in a drill list: "12 docs · 40%", its documents from the door or
    /// class and their share of the volume's own sourced documents, or "12 docs" alone where the
    /// volume has no sourced-document count to divide by (#1643).
    ///
    /// The provenance-type drill and the class drill (`ArchivesClassAxis.spec(for:era:usage:)`)
    /// each wrote both strings by interpolation, which has no form for one: a volume with one
    /// such document read "1 docs · 3%". The count now comes from `CountCopy.docs`, and both
    /// drills ask here.
    ///
    /// A share under 1% is given in words, as Archival Analytics gives it. Rounded, it read "1 doc · 0%" on 61% of the classes'
    /// rows, for volumes that do cite the class (row L175, the owner's answer 820).
    ///
    /// - Parameters:
    ///   - documents: The volume's documents drawn from the door or citing the class.
    ///   - sourcedDocuments: The volume's sourced-document count, or `nil` when the usage index
    ///     has none for it.
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    /// - Returns: The accessory.
    static func volumeAccessory(documents: Int, sourcedDocuments: Int?,
                                locale: Locale = .autoupdatingCurrent) -> String {
        let count = CountCopy.docs(documents, locale: locale)
        guard let sourcedDocuments, sourcedDocuments > 0 else { return count }
        let share = Double(documents) / Double(sourcedDocuments)
        guard share >= 0.01 else {
            return String(format: String(localized: "browser.archives.door.counts %@ %@", defaultValue: "%1$@ · %2$@"),
                          count, ArchivalCounts.shareText(share))
        }
        return String(format: String(localized: "browser.archives.accessory.share %@ %@",
                                     defaultValue: "%1$@ · %2$@%%"),
                      count, Int((share * 100).rounded()).formatted(.number.locale(locale)))
    }

    /// The R-1 drill spec for one provenance-type door: volumes largest-count first, a
    /// "N docs · P%" accessory whose denominator is the volume's own sourced-document
    /// count, and the caption that names both universes.
    ///
    /// - Parameters:
    ///   - slug: The category slug.
    ///   - usage: The bundled usage index.
    /// - Returns: The spec.
    static func spec(forCategory slug: String, usage: CollectionUsageIndex) -> VolumeListSpec {
        let byVolume = usage.documentsByVolume(forCategory: slug)
        let ordered = byVolume.sorted {
            if $0.value != $1.value { return $0.value > $1.value }
            return $0.key < $1.key
        }
        var accessories: [String: String] = [:]
        for (volumeId, docs) in byVolume {
            accessories[volumeId] = volumeAccessory(
                documents: docs, sourcedDocuments: usage.noteCount(forVolumeId: volumeId))
        }
        let name = displayName(forCategory: slug)
        return VolumeListSpec(
            axisKey: "archives:category:\(slug)",
            title: name,
            volumeIds: ordered.map(\.key),
            caption: CountCopy.phrase(byVolume.count,
                                      one: String(localized: "browser.archives.drill.caption.one",
                                                  defaultValue: "Source notes in %@ volume cite this type of source. The percentage is the share of the volume’s source notes that cite this type."),
                                      many: String(localized: "browser.archives.drill.caption.many",
                                                   defaultValue: "Source notes in %@ volumes cite this type of source. The volume with the most documents comes first. Each percentage is the share of a volume’s source notes that cite this type.")),
            accessories: accessories,
            // As a class's page: its caption says "this type of source."
            namesItselfInPage: true
        )
    }
}

// MARK: - ArchivesIndexView

/// The Archives axis (#1051 B-5, A-9): two SIBLING lenses — the eleven provenance-type
/// doors, and the collection index (the shipped
/// `CollectionBrowserView`, mounted through its B-5 `onSelect` seam so one list serves
/// Source Explorer and Browse without a third being born).
///
/// Shared across both platforms behind two closures, and an optional binding for the reader's
/// state (``readerState``).
///
/// Version history:
///   1.0 — #1051 B-5: initial implementation
///   1.1 — #1363: the lens, closed eras and groups, and the collection search are one
///          ``ReaderState``, which a host may keep (Browse keeps it in its per-level memory, so the
///          iPad two-pane's Back returns to it); a lens switch still empties the collection search
///   1.2 — 2026-10-12: #1643 — a class row's count is `CountCopy.docs`, singular at one
///   1.3 — 2026-12-23 (row L175, the owner's answer 820): the class list says how many documents no section lists, and
///         VoiceOver hears a type's documents as well as its volumes
///   1.4 — 2026-12-29 (row L188, #2382): the three lenses are a menu on a screen narrower than an iPhone 17
struct ArchivesIndexView: View {

    /// The volume universe, for the class lens's era buckets.
    let entries: [VolumeManifestEntry]
    /// A provenance-type door's drill.
    let onSelectCategory: @MainActor (VolumeListSpec) -> Void
    /// A collection row's drill (the push-hosted detail).
    let onSelectCollection: @MainActor (AuthorityCollectionRecord) -> Void

    /// The three sibling lenses. Internal, not private, because ``ReaderState`` carries the one the
    /// reader chose (#1363).
    enum Lens: String, CaseIterable, Identifiable {
        case types, collections, classes
        var id: String { rawValue }

        var label: String {
            switch self {
            case .types:
                return String(localized: "browser.archives.lens.types",
                              defaultValue: "Provenance Types")
            case .collections:
                return String(localized: "browser.archives.lens.collections",
                              defaultValue: "Collections")
            case .classes:
                return String(localized: "browser.archives.lens.classes",
                              defaultValue: "Classes")
            }
        }
    }

    /// What the reader has set on the axis (#1363): the lens, the eras and collection groups they
    /// closed, and the Collections lens's search — one value, so a host can keep it past the life of
    /// this view (``readerState``).
    struct ReaderState: Equatable {
        /// The lens on screen. Changed through ``show(_:)``, which keeps the search's rule.
        var lens: Lens = .types
        /// Eras the reader has closed, by id. Held on the axis rather than in the Classes list, so a
        /// lens switch does not reopen them.
        var collapsedEras: Set<String> = []
        /// The collection list's closed groups, held here for the same reason. A lens switch tears
        /// the list down; left to keep its own, it reopened every group while the eras beside it
        /// stayed shut — two rules on one screen, found by the review.
        var collapsedCollectionGroups: Set<String> = []
        /// The collection list's search. Held here so that Browse can keep it past Back (#1363) —
        /// but, unlike the closed groups, emptied by a lens switch, as it always was.
        var collectionSearch = ""

        /// Shows `newLens`, emptying the collection search unless it is Collections.
        ///
        /// **The search keeps the lifetime it had** when the list held it: a lens switch tore the
        /// list down and the search went with it, on every platform and in both Browse layouts.
        /// #1363 moves the search out of the list so that Back can return it, not to change what a
        /// lens switch does — and a search kept across one would be the only thing the phone's
        /// stack path does differently after this change.
        ///
        /// - Parameter newLens: The lens the reader chose.
        mutating func show(_ newLens: Lens) {
            if newLens != .collections { collectionSearch = "" }
            lens = newLens
        }
    }

    /// The host's reader state, when it must outlive this view (#1363). Browse passes its view
    /// model's per-level memory, because the iPad two-pane builds a NEW Archives on Back and on
    /// crossing its gate. `nil` keeps the state in ``ownReaderState`` — the macOS Corpus Browser,
    /// whose detail column is a real navigation stack that keeps this view alive under a pushed
    /// collection.
    var readerState: Binding<ReaderState>? = nil

    /// The reader state when the host passes none.
    @State private var ownReaderState = ReaderState()

    /// The reader state, wherever it is kept.
    private var state: Binding<ReaderState> { readerState ?? $ownReaderState }

    /// The lens on screen.
    private var lens: Lens { state.wrappedValue.lens }

    /// The lens picker's selection: every choice goes through ``ReaderState/show(_:)``.
    private var lensSelection: Binding<Lens> {
        Binding(get: { state.wrappedValue.lens }, set: { state.wrappedValue.show($0) })
    }

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// The class lens's eras and rows, built off `body` — the sweep is over ten thousand class
    /// keys and is not work for a view update. Held in the order ``classSectionsSort`` names.
    @State private var classSections: [(era: ArchivesClassAxis.FilingEra,
                                        rows: [ArchivesClassAxis.ClassRow])] = []
    /// The sort `classSections` is currently in, so a task that re-runs for another reason — a lens
    /// switch, a re-appearance — does not re-sort 9,908 rows into the order they are already in.
    @State private var classSectionsSort: ArchivesArrangement.Sort? = nil
    /// The documents that cite a class and that no section lists, counted with the sections.
    @State private var unlistedClasses = ArchivesClassAxis.Unlisted()

    // The class sort, device-local and persistent — the catalogue's rule: browse state lives in
    // UserDefaults, never on a synced model. The collection list stores its own choices, under
    // `ArchivesArrangement.CollectionListHost.browseArchives`, because "Name" means a collection's
    // name there and a class number here.
    @AppStorage("browse.archives.classes.sortKey")
    private var classSortKeyRaw = ArchivesArrangement.Sort.standard.key.rawValue
    @AppStorage("browse.archives.classes.ascending")
    private var classAscending = ArchivesArrangement.Sort.standard.ascending

    private var classSort: Binding<ArchivesArrangement.Sort> {
        Binding(
            get: {
                ArchivesArrangement.Sort(
                    key: ArchivesArrangement.SortKey(rawValue: classSortKeyRaw) ?? .documents,
                    ascending: classAscending)
            },
            set: { classSortKeyRaw = $0.key.rawValue; classAscending = $0.ascending })
    }

    var body: some View {
        VStack(spacing: 0) {
            lensControl
                .padding(.horizontal)
                .padding(.vertical, 8)

            // Pinned above the list rather than scrolled with it: the 1910–49 era alone is 6,118
            // rows, and a control a reader has to scroll back to find is a control they stop using.
            arrangementControls

            switch lens {
            case .types:
                typesList
            case .collections:
                collectionsLens
            case .classes:
                classesLens
            }
        }
        .navigationTitle(String(localized: "browser.archives.title", defaultValue: "Archives"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        // On the whole axis, not on the Classes list, and keyed on the sort. The stored choice is
        // shared by every window, so on iPad a sort changed in one window while another shows a
        // different lens must still reorder that other window's classes — an `.onChange` hung on
        // the list only fires while the list is mounted, and left the rows in the old order under
        // a menu naming the new one.
        .task(id: ClassesTaskKey(volumes: entries.count, sort: classSort.wrappedValue,
                                 showing: lens == .classes)) {
            arrangeClassSections()
        }
    }

    /// The three lenses: segments where each name is whole, and a menu on a screen narrower than an iPhone 17, which cut
    /// *Provenance Types* (#2382).
    private var lensControl: some View {
        let title = String(localized: "browser.archives.lens.picker", defaultValue: "Browse By")
        return ViewThatFits(in: .horizontal) {
            Picker(title, selection: lensSelection) {
                ForEach(Lens.allCases) { lens in
                    Text(lens.label).tag(lens)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(minWidth: 0, idealWidth: SegmentedNames.width(Lens.allCases.map(\.label)), maxWidth: .infinity)
            ChoiceMenu(label: title, choices: Lens.allCases.map { (name: $0.label, tag: $0) }, chosen: lensSelection)
        }
    }

    /// What the class sections depend on.
    private struct ClassesTaskKey: Equatable {
        let volumes: Int
        let sort: ArchivesArrangement.Sort
        /// Whether the Classes lens is on screen. The first build waits for it, so a reader who
        /// never opens that lens never pays for ten thousand gloss lookups.
        let showing: Bool
    }

    /// Builds the class sections the first time the Classes lens is shown, in the stored order, and
    /// re-sorts them whenever that order changes afterwards.
    private func arrangeClassSections() {
        let sort = classSort.wrappedValue
        if classSections.isEmpty {
            guard lens == .classes, let usage = CollectionUsageIndexStore.shared else { return }
            let coverage = ArchivalVolumeCoverage.map(from: entries)
            unlistedClasses = ArchivesClassAxis.unlisted(usage: usage, coverage: coverage)
            classSections = ArchivesClassAxis.eras().map { era in
                (era: era, rows: ArchivesArrangement.sortedClassRows(
                    ArchivesClassAxis.rows(inEra: era, usage: usage, coverage: coverage), by: sort))
            }
            classSectionsSort = sort
        } else if classSectionsSort != sort {
            // A re-sort, not a rebuild: the rows and their glosses are already made, and the order
            // is total, so sorting from any previous order gives the same list.
            classSections = classSections.map {
                (era: $0.era, rows: ArchivesArrangement.sortedClassRows($0.rows, by: sort))
            }
            classSectionsSort = sort
        }
    }

    // MARK: Arrangement

    /// The controls for the lens on screen. Provenance Types has none: its eleven doors are the
    /// artifact's own display order, and there are only eleven. Collections draws its controls INSIDE
    /// `CollectionBrowserView`, which renders the same row in Source Explorer — one implementation for
    /// three hosts rather than three to drift apart.
    @ViewBuilder
    private var arrangementControls: some View {
        switch lens {
        case .types, .collections:
            EmptyView()
        case .classes:
            // At accessibility text sizes the row scrolls with the list instead — for the reason
            // `CollectionBrowserView` gives.
            if !dynamicTypeSize.isAccessibilitySize {
                classControls
                    .padding(.horizontal)
                    .padding(.bottom, 6)
            }
        }
    }

    /// The Classes lens's Sort and Expand All / Collapse All row.
    private var classControls: some View {
        ArchivesControlsRow(expansion: ArchivesExpansion(
            sectionIDs: classSections.map(\.era.id),
            collapsed: state.collapsedEras,
            isDisabled: classSections.isEmpty)) {
            ArchivesSortMenu(sort: classSort, label: \.classLabel)
        }
    }

    // MARK: Central-file classes

    /// The classes, divided by filing era.
    ///
    /// The division is the point rather than a tidying: a class key means different things under
    /// different schedules — `POL 24` is *SUBVERSION. ESPIONAGE.* in 1963 and *SANCTIONS* from
    /// 1964, and the 1950 decimal renumbering moved class 7 outright — so one flat list would have
    /// to pick a reading and be wrong for the other era. Here the same designator appears in two
    /// sections saying two different things.
    @ViewBuilder
    private var classesLens: some View {
        List {
            if dynamicTypeSize.isAccessibilitySize {
                Section { classControls }
            }
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(ArchivesClassAxis.caption(unlisted: unlistedClasses), id: \.self) { paragraph in
                        Text(paragraph).fixedSize(horizontal: false, vertical: true)
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            ForEach(classSections, id: \.era.id) { section in
                let expanded = !state.wrappedValue.collapsedEras.contains(section.era.id)
                Section {
                    if expanded {
                        if section.rows.isEmpty {
                            Text(String(localized: "browser.archives.classes.empty",
                                        defaultValue: "No volumes fall inside this schedule."))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                        ForEach(section.rows) { row in
                            classRow(row, era: section.era)
                        }
                    }
                } header: {
                    ArchivesSectionHeader(
                        title: section.era.title,
                        detail: ArchivesArrangement.classCountLabel(section.rows.count),
                        isExpanded: expanded,
                        onToggle: {
                            state.wrappedValue.collapsedEras = ArchivesArrangement.toggling(
                                section.era.id, collapsed: state.wrappedValue.collapsedEras)
                        })
                }
            }
        }.measuresLastRows()
    }

    /// One class row: the key, its reading under this era's schedule, and its document count.
    private func classRow(_ row: ArchivesClassAxis.ClassRow,
                          era: ArchivesClassAxis.FilingEra) -> some View {
        Button {
            guard let usage = CollectionUsageIndexStore.shared else { return }
            onSelectCategory(ArchivesClassAxis.spec(for: row, era: era, usage: usage))
        } label: {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(row.key)
                        .font(.body.monospaced())
                    if let gloss = row.gloss {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(gloss)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                            // #1257: one code, several places.
                            GlossAlternatesLink(alternates: row.glossAlternates, key: row.key)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                // #1643: a class one document cites read "1 docs".
                Text(CountCopy.docs(row.documents))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: Provenance types

    @ViewBuilder
    private var typesList: some View {
        if let usage = CollectionUsageIndexStore.shared {
            List {
                Section {
                    Text(ArchivesAxis.indexCaption(usage: usage))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Section {
                    ForEach(ArchivesAxis.categoryDoors(usage: usage)) { door in
                        Button {
                            onSelectCategory(ArchivesAxis.spec(forCategory: door.slug, usage: usage))
                            #if DEBUG
                            print("[ArchivesIndexView] Navigate → category \(door.slug)")
                            #endif
                        } label: {
                            HStack(alignment: .firstTextBaseline) {
                                Text(door.name)
                                    .font(.body)
                                Spacer(minLength: 8)
                                // #1374: grouped already, but singular at one only through
                                // `CountCopy`, like the Collections rows one screen down.
                                Text(String(format: String(localized: "browser.archives.door.counts %@ %@",
                                                           defaultValue: "%1$@ · %2$@"),
                                            CountCopy.vols(door.volumeCount),
                                            CountCopy.docs(door.docCount)))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 2)
                            // Both modifiers, in this order — the #312 idiom.
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        // #1374 review, round 1: VoiceOver's twin of the counts beside it,
                        // singular at one like the Editors row's.
                        .accessibilityLabel(
                            String(localized: "browser.archives.door.a11y.v3",
                                   defaultValue: "\(door.name), \(CountCopy.volumes(door.volumeCount)), \(CountCopy.documents(door.docCount))")
                        )
                        .help(String(localized: "browser.archives.door.help",
                                     defaultValue: "Show the volumes whose source notes cite this type of source"))
                    }
                }
            }.measuresLastRows()
            #if os(iOS)
            .listStyle(.insetGrouped)
            #else
            .listStyle(.inset)
            #endif
        } else {
            // The lazy store is nil only when the bundled artifact is missing or
            // malformed — an explicit state, never a silent blank axis.
            ContentUnavailableView(
                String(localized: "browser.archives.unavailable.title",
                       defaultValue: "Archives Unavailable"),
                systemImage: "archivebox",
                description: Text(String(
                    localized: "browser.archives.unavailable.detail",
                    defaultValue: "The app couldn’t read its data on FRUS’s source notes. Quit the app and open it again. If this page still doesn’t load, check for an update to the app."))
            )
        }
    }

    // MARK: Collections

    private var collectionsLens: some View {
        // The lens's ceiling, handed to the list so it sits under the list's own controls: most
        // sourced documents cite a central-file number, not a named collection — the Classes lens
        // lists them by it.
        CollectionBrowserView(
            host: .browseArchives,
            leadingCaption: CollectionUsageIndexStore.shared.map { usage in
                String(format: String(localized: "browser.archives.collections.ceiling %@",
                                      defaultValue: "About %@%% of FRUS’s source notes name a collection, and their documents are counted here. Most of the rest cite the Department of State’s central files by number. Look for those under Classes."),
                       ArchivesAxis.collectionSharePercent(coverage: usage.coverage).formatted())
            },
            collapsed: state.collapsedCollectionGroups,
            search: state.collectionSearch,
            onSelect: onSelectCollection)
    }
}

// MARK: - iOS mounts

#if os(iOS)

/// The iOS mount of the Archives axis (`BrowserLevel.archives`).
///
/// The reader's lens, closed eras and groups, and collection search are the view model's per-level
/// memory for `.archives` (#1363), so the axis the iPad two-pane builds again on Back — and on
/// crossing its gate — shows what the reader left.
///
/// Version history:
///   1.0 — #1051 B-5: initial implementation
///   1.1 — #1363: the reader state is bound to the view model's per-level memory
struct BrowseArchivesLevel: View {
    let vm: BrowserViewModel

    var body: some View {
        ArchivesIndexView(
            entries: vm.allVolumes,
            onSelectCategory: { [vm] spec in vm.navigationPath.append(.volumeList(spec)) },
            onSelectCollection: { [vm] record in
                vm.navigationPath.append(.archivalCollection(id: record.id, name: record.name))
            },
            readerState: vm.memoryBinding(for: .archives, \.archives)
        )
    }
}

/// The iOS mount of a pushed collection detail (`BrowserLevel.archivalCollection`):
/// the shared `CollectionDetailView`, with citing-volume rows routed IN PLACE so the
/// axis back-stack survives (the B-5 seam). The NAID/catalog-link trust gate stays
/// inside the shared detail — this axis never renders `record.naId` itself.
///
/// The lists the reader expanded are the view model's per-level memory for this level (#1363
/// review round 1): a citing volume opened in place is pushed above the detail, so the iPad
/// two-pane builds the detail again on Back, and it shows those lists as the reader left them.
///
/// Version history:
///   1.0 — #1051 B-5: initial implementation
///   1.1 — #1363 review round 1: the detail's expansions are bound to the view model's per-level
///          memory
struct BrowseArchivalCollectionLevel: View {
    let vm: BrowserViewModel
    let collectionId: String

    @Environment(AppState.self) private var appState

    var body: some View {
        if let record = CollectionAuthorityStore.shared?.record(id: collectionId) {
            // The detail carries its OWN List and navigation title — mounted directly,
            // never wrapped in another List.
            CollectionDetailView(record: record, onOpenVolumeInPlace: { [vm] volumeId in
                if let entry = appState.manifestStore.entry(forVolumeId: volumeId) {
                    vm.navigationPath.append(.volume(entry))
                    #if DEBUG
                    print("[BrowseArchivalCollectionLevel] In-place volume push: \(volumeId)")
                    #endif
                }
            }, expansions: vm.memoryBinding(
                for: .archivalCollection(id: collectionId, name: record.name), \.collectionDetail))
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
    }
}

#endif // os(iOS)
