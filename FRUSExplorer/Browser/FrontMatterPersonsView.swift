// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - FrontMatterPersonsView

/// Shows the persons list from a volume's front-matter `<div type="persons">` section.
///
/// Persons are loaded from `PersonMentionStore.allPersons(forVolumeId:)`, which queries the
/// `persons` SQLite table populated during indexing. Each row shows the person's name and
/// optional biographical description. Tapping a row opens `PersonIndexDetailSheet` with the
/// full-corpus mention count and a "Find all mentions" action.
///
/// The view is embedded inside `CompilationView` when the browser navigates to a
/// `<div type="persons">` structural section.
///
/// ## It is drawn once the index has the list
/// The persons table is filled at the end of an indexing pass. Until the index has the volume's list, the page says that the
/// volume has one and asks for the index (`SectionNeedsIndex`, row L175), and this view isn't drawn.
///
/// ## The empty state (#736)
/// **266 of the 553 volumes have no editor-published person list at all** — every volume from the 1860s
/// and 1880s, 42 of 58 from the 1900s, 67 of 72 from the 1920s — and no Persons section either. Every
/// Persons section that the series has, 284 at index version 81, has a list. So the state is for a volume
/// of the reader's own, whose section has no list that the index reads.
///
/// The count moved at #1321 (2026-09-19) and not because OH published anything: 36 volumes whose
/// lists are grouped by initial letter parsed to zero entries and showed this empty state, so the
/// figure read 268 of 552 while the true one was 266 of 553. Measured with the real parser over
/// the whole corpus, volumes with at least one row go 251 -> 287.
///
/// Version history:
///   1.0 — Session 2026-06-08: initial implementation
///   1.1 — Session 2026-07-03: `selectedPerson` hoisted to a `@Binding`; the detail
///          sheet anchors on the parent's List (presentation modifiers in section-
///          emitting list content apply per row — the Archival Neighbors loop class)
///   1.2 — 2026-12-23 (row L175, the owner's answer 820): drawn only once the index has the list, so it no longer asks for the
///          index itself
///   1.3 — 2026-12-28 (row L186, #2368): reads the list again when an indexing pass over its volume ends, as after an
///          update, where it kept the old one until it was opened again
///   1.4 — 2026-12-30 (row L210, the owner's answer 1069): a list that can't be read says so, with *Retry*, where it said that
///          the volume's editors published none
struct FrontMatterPersonsView: View {

    /// The volume whose persons list is being shown.
    let volumeId: String

    @Environment(AppState.self) private var appState

    @State private var persons: [PersonEntry] = []
    @State private var isLoading = true
    /// What the list says where it couldn't be read from the index (L210), or `nil` where it was.
    @State private var unread: String?
    /// How many indexing passes over the volume had ended when the list was last read, or `nil` before the first read.
    ///
    /// Guards `loadPersons(after:)` against duplicate runs: `.task` is attached to the body's
    /// `Group`, and `Group` modifiers apply to each child — the task re-fires when the
    /// loading branch swaps to the loaded section, issuing a second identical query.
    @State private var loadedPasses: Int?
    @State private var searchText: String = ""
    /// When set by a row tap, the PARENT presents `PersonIndexDetailSheet`. Hoisted for
    /// the same reason as `VolumeSourcesView`'s targets: this view emits list sections,
    /// and presentation modifiers attached to `Group`/`Section` in `List` content apply
    /// per child/row — multiple presenters over one binding ping-pong after dismissal.
    @Binding var selectedPerson: PersonIndexEntry?

    /// Persons filtered by `searchText` (case-insensitive name or description match).
    private var displayPersons: [PersonEntry] {
        guard !searchText.isEmpty else { return persons }
        let q = searchText.lowercased()
        return persons.filter {
            $0.name.lowercased().contains(q)
            || ($0.description?.lowercased().contains(q) ?? false)
        }
    }

    var body: some View {
        Group {
            if isLoading {
                Section {
                    HStack {
                        ProgressView()
                        Text(String(localized: "browser.persons.loading",
                                    defaultValue: "Loading persons…"))
                            .foregroundStyle(.secondary)
                            .font(.callout)
                    }
                    .padding(.vertical, 4)
                }
            } else if let unread {
                Section {
                    UnreadListRow(sentence: unread) {
                        isLoading = true
                        loadedPasses = nil
                        Task { await loadPersons(after: finishedPasses) }
                    }
                }
            } else if displayPersons.isEmpty {
                Section {
                    if persons.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(String(localized: "browser.persons.empty.title",
                                        defaultValue: "No Persons Listed"))
                                .font(.headline)
                            Text(String(localized: "browser.persons.empty.noEditorList",
                                        defaultValue: "This volume’s editors did not publish a list of persons. Roughly half the corpus has none — they are most common from 1940 onward."))
                                .font(.callout)
                                .foregroundStyle(.secondary)
                            // The people the volume DOES name are still reachable; the front
                            // matter is just not where they are.
                            Text(String(localized: "browser.persons.empty.stillSearchable",
                                        defaultValue: "People named in its documents are still found by searching."))
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 6)
                    } else {
                        Text(String(localized: "browser.persons.noResults",
                                    defaultValue: "No persons match your search."))
                            .foregroundStyle(.secondary)
                            .font(.callout)
                    }
                }
            } else {
                Section(header: Text(String(
                    localized: "browser.persons.count.header",
                    defaultValue: "Persons (\(displayPersons.count))"
                ))) {
                    ForEach(displayPersons, id: \.ref) { person in
                        PersonVolumeRow(person: person) {
                            // Per-volume entry: the detail sheet resolves the cross-corpus rollup
                            // (count + identity) from this volume + the person's ref.
                            selectedPerson = PersonIndexEntry(
                                entry: person, mentionCount: 0, sourceVolumeId: volumeId
                            )
                        }
                    }
                }
            }
        }
        // As the list opens, and again each time an indexing pass over its volume ends (#2368).
        .task(id: finishedPasses) { await loadPersons(after: finishedPasses) }
        // NO .sheet here — presentation anchors once on the parent's List (see the
        // `selectedPerson` binding doc).
    }

    // MARK: - Data Loading

    /// How many indexing passes over the volume have ended since launch.
    private var finishedPasses: Int { appState.finishedIndexingPasses[volumeId, default: 0] }

    /// Reads the volume's persons. A list on screen stays until the new one takes its place, row for row, so the reader's
    /// place in it stays too, and so does what they typed to filter it.
    ///
    /// - Parameter passes: How many passes had ended when this was asked for.
    private func loadPersons(after passes: Int) async {
        guard loadedPasses != passes else { return }
        loadedPasses = passes
        guard let store = appState.personMentionStore else {
            isLoading = false
            return
        }
        let entries: [PersonEntry], failure: String?
        do {
            entries = try await store.allPersons(forVolumeId: volumeId)
            failure = nil
        } catch {
            entries = []
            failure = FailureWords.peopleNotRead(error, "Reading a volume’s persons")
        }
        // A pass that has ended meanwhile reads its own.
        guard loadedPasses == passes else { return }
        persons = entries
        unread = failure
        isLoading = false
        #if DEBUG
        print("[FrontMatterPersonsView] Loaded \(entries.count) persons for \(volumeId)")
        #endif
    }
}

// MARK: - PersonVolumeRow

/// A single row in the volume persons list.
///
/// Shows name (primary) and an optional `role · era` subtitle (secondary). No mention count
/// badge — those are cross-corpus counts loaded in the detail sheet after tap.
private struct PersonVolumeRow: View {
    let person: PersonEntry
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(person.name)
                        .font(.body)
                        .foregroundStyle(.primary)
                    if let subtitle = person.roleEraSubtitle {
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            // #312 follow-up: no frame needed — the Spacer already makes this HStack full width.
            // contentShape is what makes the gap between the text and the chevron tappable, since
            // `.buttonStyle(.plain)` hit-tests only opaque content.
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.vertical, 2)
    }
}
