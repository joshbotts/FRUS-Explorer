// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import SwiftData

// MARK: - SubseriesDirectoryView

/// The subseries directory (`BrowserLevel.subseriesIndex`, #1051 B-1): the era hierarchy
/// that was the corpus root's whole content until root direction 2a moved it behind the
/// "Subseries" tile.
///
/// Rows keep the accessibility contract they had at the root ("Subseries <name>,
/// <n> volumes", "1 volume" at one since row L103) — several UI suites drill into a
/// subseries through that label's beginning, and the move one level deep must not also
/// change what they match. Tapping a row APPENDS
/// `.subseries` (this is a pushed level, not the root — the breadcrumb reads
/// FRUS › Subseries › <era>), and the downloaded-only filter applies exactly as it did
/// at the root.
///
/// Version history:
///   1.0 — #1051 B-1: extracted from `CorpusView` (root direction 2a); the row's dead
///          `totalDocuments` gate ("N docs" never rendered — it summed the manifest's
///          structurally-zero `documentCount`) is rewired to the R-2 accessor
///   1.1 — #1051 B-3: honours the "Browsing within" scope filter — the amber banner atop
///          the list, groups restricted at manifest grain via `ScopeAxis.scopedGroups`
///          (a live `@Query` reference, so edits reflect immediately; `.empty` and
///          `.unavailable` show the explicit nothing, never the whole corpus — #258)
///   1.2 — #1918 (L18, HCD-4 with IPA-1): with the downloaded-only filter on and nothing downloaded, the list says
///          so (`EmptyLibraryNotice`), with Download Volumes… and Show All Volumes, where it stood blank
///   1.3 — row L103: a row's VoiceOver label says its count through `CountCopy`, "1 volume" at one, where it said
///          "1 volumes" on the 40 subseries of one volume (`browser.corpus.subseries.a11y.v2`)
///   1.4 — 2026-12-28 (row L186, #2421): says at its head that the downloaded-only filter narrows it
struct SubseriesDirectoryView: View {

    let vm: BrowserViewModel

    @Environment(AppState.self) private var appState
    /// The scopes, queried live so the Q-3 reference resolves at render.
    @Query private var scopes: [CustomVolumeScope]
    /// The download browser, opened by an empty list's Download Volumes… (HCD-4).
    @State private var showDownloadVolumes = false

    var body: some View {
        let filterState = ScopeAxis.filterState(
            filterId: appState.browseScopeFilterId,
            scopes: scopes,
            manifestIds: Set(vm.allVolumes.map(\.volumeId))
        )
        List {
            let groups = ScopeAxis.scopedGroups(vm.allSubseriesGroups, state: filterState)
            BrowseScopeFilterSection(state: filterState) {
                appState.browseScopeFilterId = nil
            }
            if vm.filterDownloadedOnly, !groups.isEmpty {
                BrowseDownloadedFilterSection(line: DownloadedFilter.subseriesLine) {
                    appState.filterDownloadedOnly = false
                }
            }
            Section {
                ForEach(groups) { group in
                    Button {
                        vm.navigationPath.append(.subseries(group))
                        #if DEBUG
                        print("[BrowserView] Navigate → subseries \(group.subseries)")
                        #endif
                    } label: {
                        SubseriesRowLabel(group: group, documentCount: documentCount(for: group))
                            // See CorpusView's People row for why the frame has to precede the
                            // contentShape, and for the measurement: the label's VStack is only as
                            // wide as its longest line, so contentShape alone does not reach the
                            // rest of the row. Both modifiers, in this order.
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Self.spokenRow(subseries: group.subseries, volumes: group.totalVolumes))
                    .help(String(
                        localized: "browser.corpus.subseries.help",
                        defaultValue: "Browse the volumes and documents in this subseries"
                    ))
                }
            }
        }.measuresLastRows()
        #if os(iOS)
        .listStyle(.insetGrouped)
        #else
        .listStyle(.inset)
        #endif
        // The review's IPA-1, with HCD-4: the downloaded-only filter over a library with nothing downloaded left this
        // list blank, with no word of why.
        .overlay {
            // Once the download manager can say what is downloaded: before it boots, nothing reads as downloaded.
            if vm.filterDownloadedOnly, vm.allSubseriesGroups.isEmpty, vm.downloadManager != nil {
                EmptyLibraryNotice(reason: appState.downloadQueue.isEmpty ? .noVolumes : .preparing,
                                   context: .browse,
                                   onDownloadVolumes: downloadVolumesAction,
                                   onShowAll: { appState.filterDownloadedOnly = false })
            }
        }
        #if os(iOS)
        .sheet(isPresented: $showDownloadVolumes) {
            DownloadVolumesSheet()
                .environment(appState)
        }
        #endif
        .navigationTitle(String(localized: "browser.subseriesIndex.title", defaultValue: "Subseries"))
        #if os(iOS)
        // Inline title at this depth, like every pushed level: the breadcrumb bar is the
        // single location label (the corpus root keeps its large title).
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    /// Where an empty list's Download Volumes… goes (HCD-4): the download browser, in a sheet. `nil` on the Mac, whose
    /// Corpus Browser draws its own Subseries list.
    private var downloadVolumesAction: (() -> Void)? {
        #if os(iOS)
        return { showDownloadVolumes = true }
        #else
        return nil
        #endif
    }

    /// What VoiceOver reads for a subseries's row: "Subseries 1961-63, 27 volumes". The name stays first, since the UI
    /// suites drill into a subseries by the label's beginning ("Subseries 1961-63"). The count is `CountCopy`'s, so
    /// one volume reads "1 volume" and a count past 999 is grouped (row L103: the label read "1 volumes" on the 40
    /// subseries of one volume, "Subseries 1989-92, 1 volumes").
    ///
    /// - Parameters:
    ///   - subseries: The subseries's name, as the row prints it.
    ///   - volumes: How many volumes the row lists.
    /// - Returns: The label.
    nonisolated static func spokenRow(subseries: String, volumes: Int) -> String {
        String(localized: "browser.corpus.subseries.a11y.v2",
               defaultValue: "Subseries \(subseries), \(CountCopy.volumes(volumes))")
    }

    /// The subseries' total document count via the R-2 accessor, or `nil` when the index
    /// cannot answer (the row then simply omits its "N docs" caption).
    private func documentCount(for group: SubseriesGroup) -> Int? {
        let store = appState.administrationProfilesStore
        guard store.index != nil else { return nil }
        let total = group.volumes.reduce(0) {
            $0 + (store.documentCount(forVolumeId: $1.volumeId) ?? 0)
        }
        return total > 0 ? total : nil
    }
}

// MARK: - SubseriesRowLabel

/// Row content for one subseries in the directory (and, before 2a, the corpus root).
///
/// Version history:
///   1.0 — Session 11: initial implementation (in `CorpusView.swift`)
///   1.1 — #1051 B-1: moved here; `documentCount` is a parameter fed by the R-2 accessor
///          instead of the dead `group.totalDocuments` sum, so "N docs" renders for the
///          first time
///   1.2 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
struct SubseriesRowLabel: View {
    let group: SubseriesGroup
    /// The subseries' total document count, or `nil` to omit the caption.
    var documentCount: Int? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(group.subseries)
                .font(.headline)
            HStack(spacing: 12) {
                Text("\(group.totalVolumes) vol.")
                if let documentCount {
                    Text(CountCopy.docs(documentCount))
                }
                if let e = group.earliestDate, let l = group.latestDate {
                    Text("\(e.prefix(4))–\(l.prefix(4))")
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 3)
    }
}
