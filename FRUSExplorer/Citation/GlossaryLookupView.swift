// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - GlossaryLookupView

/// Corpus-wide abbreviation lookup (#265).
///
/// FRUS glossaries are per-volume, so until now the only way to learn what `S/S-S` meant was to
/// open a volume that happened to define it. This searches all of them at once — measured on a
/// full index on 2026-10-09, 10,607 distinct terms across 313 volumes.
///
/// **The editors did not standardise.** `EUR` carries 16 distinct definitions and `USUN` 14, so a
/// single answer per abbreviation would be picking one volume's wording and hiding the rest. Each
/// result shows its variants, most widely used first, with the count of volumes behind each.
///
/// Version history:
///   1.0 — Session 2026-08-10: #265 (F-11)
///   1.1 — 2026-09-25: #1374 review, round 1 — the expand link through `GlossaryLookupCopy`, and
///         a term's volume count through `CountCopy.volumes`
///   1.2 — Session 2026-10-09: #1582 — the figures above, re-measured; the count beside a term is
///         now the number of volumes that define it (`GlossaryEntry.volumeCount`)
///   1.3 — L131 (#2235): the count beside each further definition groups its digits
///   1.4 — 2026-12-30 (row L210, the owner's answer 1069): abbreviations that can't be read are said, with *Retry*, where the
///         search had no results
struct GlossaryLookupView: View {

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var query: String = ""
    @State private var entries: [GlossaryEntry] = []
    @State private var isSearching = false
    @State private var unavailable = false
    /// Whether the abbreviations couldn't be read from the index (L210).
    @State private var isUnread = false
    /// Terms the user has expanded to see every wording.
    @State private var expanded: Set<String> = []

    var body: some View {
        NavigationStack {
            List {
                if unavailable {
                    ContentUnavailableView(
                        String(localized: "glossary.unavailable.title",
                               defaultValue: "Glossary Not Available"),
                        systemImage: "character.book.closed",
                        description: Text(String(localized: "glossary.unavailable.detail",
                                                 defaultValue: "Download a volume to build the glossary index."))
                    )
                } else if isUnread {
                    UnreadListView(sentence: FailureWords.abbreviationsNotRead) { Task { await load() } }
                } else if entries.isEmpty && !isSearching && !query.isEmpty {
                    ContentUnavailableView.search(text: query)
                } else {
                    ForEach(entries) { entry in
                        entryRow(entry)
                    }
                }
            }.measuresLastRows()
            .navigationTitle(String(localized: "glossary.title", defaultValue: "Abbreviations"))
            .searchable(text: $query,
                        prompt: String(localized: "glossary.search.prompt",
                                       defaultValue: "Abbreviation or term"))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "common.done", defaultValue: "Done")) { dismiss() }
                }
            }
            .task(id: query) { await load() }
            .overlay {
                if isSearching && entries.isEmpty { ProgressView() }
            }
        }
    }

    @ViewBuilder
    private func entryRow(_ entry: GlossaryEntry) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(entry.term)
                    .font(.headline)
                Spacer(minLength: 8)
                // #1374: a term one volume defines read "1 volumes".
                Text(CountCopy.volumes(entry.volumeCount))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            if let primary = entry.primaryDefinition {
                Text(primary).font(.callout)
            }
            // Only the contested terms get a disclosure — for the 66% defined one way it would
            // be a control that never has anything behind it.
            if entry.isContested {
                if expanded.contains(entry.term) {
                    ForEach(entry.variants.dropFirst(), id: \.definition) { variant in
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(variant.definition)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                            Spacer(minLength: 4)
                            Text(verbatim: variant.volumeCount.formatted())
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.tertiary)
                        }
                    }
                }
                Button {
                    if expanded.contains(entry.term) { expanded.remove(entry.term) }
                    else { expanded.insert(entry.term) }
                } label: {
                    Text(expanded.contains(entry.term)
                         ? String(localized: "glossary.collapse", defaultValue: "Show fewer")
                         : GlossaryLookupCopy.otherDefinitions(entry.variants.count - 1))
                        .font(.caption)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.tint)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }

    private func load() async {
        guard let pipeline = appState.indexingPipeline else {
            unavailable = true
            return
        }
        unavailable = false
        isSearching = true
        defer { isSearching = false }
        do {
            entries = try await pipeline.glossaryLookup(query: query)
            isUnread = false
        } catch {
            FailureWords.note(error, "Looking up an abbreviation")
            entries = []
            isUnread = true
        }
    }
}


// MARK: - GlossaryLookupCopy

/// The lookup's count copy, outside the view so a test can call it (#1374).
///
/// A term with exactly two definitions offered "1 other definitions" beneath the first one shown,
/// because the link set a `%lld` before a fixed plural.
///
/// Version history:
///   1.0 — 2026-09-25: #1374 review, round 1
enum GlossaryLookupCopy {

    /// "1 other definition" / "29 other definitions" — the link that opens a term's remaining
    /// definitions.
    ///
    /// - Parameter count: How many definitions the term has beyond the one shown.
    /// - Returns: The link's label.
    static func otherDefinitions(_ count: Int) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "glossary.expand.one", defaultValue: "%@ other definition"),
                         many: String(localized: "glossary.expand.many", defaultValue: "%@ other definitions"))
    }
}
