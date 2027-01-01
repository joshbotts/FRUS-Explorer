// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import SwiftData
import SwiftUI

// MARK: - WorkingCorporaView

/// Manages named working corpora — the document-grain scope (M-1).
///
/// The sibling of `CustomScopesView`, and deliberately its twin in shape: a `@Query`-driven list,
/// rename in place, swipe or menu to delete. The two are one family in Settings because they are
/// the same idea at two grains, and a researcher who has learned one should not have to learn the
/// other.
///
/// There is **no "new" button**. A working corpus is captured from a result set or, since row L195, from a collection, a tag or a
/// saved search — a name with no documents is not a corpus, and offering to create an empty one would invite exactly that. The
/// empty state says where they come from instead. Since L66 (decision 265) the list makes a corpus
/// from corpora: those chosen combined, the documents they hold in common, or one without another,
/// each a new corpus that leaves its sources as they were. It still never makes an empty one.
///
/// Corpora are chosen with *Select* and the bar it pins over the list on iPhone and iPad, and by click on
/// the Mac, whose context menu holds the same actions for the corpora selected (L66).
///
/// Version history:
///   1.0 — M-1: initial implementation
///   1.1 — #1761: the provenance line quotes a query that is one phrase once, without its own marks
///   1.2 — 2026-11-29: L65 — a row's menu has *Word Cloud*, as a volume scope's row has (`WorkingCorpusWordCloudButton`)
///   1.3 — 2026-11-29: L66 — corpora chosen several at a time, combined, in common, subtracted or deleted
///          (`WorkingCorpusActions.swift`); rename and delete through the same questions as Browse's list
///   1.4 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
///   1.5 — L174 (the owner's answer 788): every delete asks first, the row's swipe and its menu included
///   1.6 — 2026-12-31 (row L195, the owner's answers 1032 and 1039): a row's menu exports the corpus's citations, and the empty
///          list's words are Browse's
struct WorkingCorporaView: View {

    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WorkingCorpus.name) private var corpora: [WorkingCorpus]

    /// The corpora chosen, by id (L66).
    @State private var selection = Set<UUID>()
    /// The action asked for, which `workingCorpusActions(_:onFinished:)` asks about and does (L66).
    @State private var request: WorkingCorpusListRequest?
    #if os(iOS)
    /// Whether corpora are being chosen (L66): the List's own selection, as Edit is in Collections (#1823).
    @State private var isSelecting = false
    #endif

    var body: some View {
        corpusList
            .navigationTitle(String(localized: "corpora.title", defaultValue: "Working Corpora"))
            #if os(iOS)
            .toolbar {
                // While choosing, the bar's Done ends it.
                if !isSelecting && !corpora.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        WorkingCorpusSelectButton(isSelecting: $isSelecting) { selection = [] }
                    }
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                if isSelecting {
                    WorkingCorpusSelectionBar(count: chosen.count, done: endSelecting) {
                        WorkingCorpusSelectionMenu(chosen: chosen, request: $request)
                    }
                }
            }
            #endif
            .workingCorpusActions($request, onFinished: endSelecting)
    }

    /// The list: chosen in by *Select* on iPhone and iPad, and by click on the Mac, whose context menu acts on the
    /// corpora selected.
    @ViewBuilder
    private var corpusList: some View {
        #if os(iOS)
        List(selection: isSelecting ? $selection : nil) { listContent }
            .drawnAnewForVoiceOver()
            // On the List, constant: a row's swipe must not turn choosing on (Collections' rule, #1823).
            .environment(\.editMode, .constant(isSelecting ? .active : .inactive))
        #else
        List(selection: $selection) { listContent }.measuresLastRows()
            .contextMenu(forSelectionType: UUID.self) { ids in
                selectionMenu(for: ids)
            }
        #endif
    }

    /// The corpora chosen, in the list's order: only those the list still shows.
    private var chosen: [WorkingCorpus] {
        corpora.filter { selection.contains($0.id) }
    }

    /// Ends choosing and forgets what was chosen.
    private func endSelecting() {
        #if os(iOS)
        withAnimation { isSelecting = false }
        #endif
        selection = []
    }

    #if os(macOS)
    /// The Mac's context menu: a corpus's own actions where one is selected, the selection's where several are (L66).
    @ViewBuilder
    private func selectionMenu(for ids: Set<UUID>) -> some View {
        let picked = corpora.filter { ids.contains($0.id) }
        if picked.count == 1, let corpus = picked.first {
            rowActions(corpus)
        } else if picked.count > 1 {
            WorkingCorpusSelectionMenu(chosen: picked, request: $request)
        }
    }
    #endif

    @ViewBuilder
    private var listContent: some View {
        if corpora.isEmpty {
            Section {
                ContentUnavailableView(
                    String(localized: "corpora.empty.title", defaultValue: "No Working Corpora"),
                    systemImage: "tray.full",
                    description: Text(String(
                        localized: "corpora.empty.detail",
                        defaultValue: "A working corpus is a set of documents that stays as you save it, so you can search inside it later. Run a search, then choose “Save as Working Corpus,” or choose it in the menu of a collection, a tag, or a saved search."))
                )
            }
        } else {
            Section {
                ForEach(corpora) { corpus in
                    row(corpus).chosenInList(selection.contains(corpus.id)).tag(corpus.id)
                        // It was `.onDelete`, where one long swipe deleted a corpus with no question and no undo (L174).
                        .swipesToDelete { request = WorkingCorpusListRequest(action: .delete([corpus])) }
                }
            }

            Section {
                Text(String(localized: "corpora.footer",
                            defaultValue: "A working corpus is a fixed set of documents, captured once. The whole set syncs to your other devices. A search inside it finds only the documents indexed on this device, so a count can be lower where fewer of its volumes are indexed. Combining corpora, or taking one from another, makes a new corpus and leaves each of its seeds as it was."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - Rows

    private func row(_ corpus: WorkingCorpus) -> some View {
        rowLabel(corpus, WorkingCorpusResolver(indexedVolumeIds: appState.indexedVolumeIds).resolve(corpus))
        #if os(iOS)
            // The Mac's menu is the list's, for the corpora selected (`selectionMenu(for:)`).
            .contextMenu { rowActions(corpus) }
        #endif
    }

    /// What a row says: the corpus's name, how much of the corpus is indexed on this device, and where it came from.
    func rowLabel(_ corpus: WorkingCorpus, _ resolution: WorkingCorpusResolution) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(corpus.name).font(.body)
            Text(resolution.coverageDescription)
                .font(.caption)
                .foregroundStyle(RowStatusStyle(isWarning: !resolution.isComplete))
            if let provenance = Self.provenanceLine(corpus) {
                Text(provenance).font(.caption2).foregroundStyle(.tertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 2)
    }

    /// A corpus's own actions: its word cloud, of its documents indexed here (L65), disabled while none is; its documents as a
    /// list of citations (row L195); a new name; and a delete, which asks first, as every delete does since L174 (the owner's
    /// answer 788).
    @ViewBuilder
    private func rowActions(_ corpus: WorkingCorpus) -> some View {
        let resolution = WorkingCorpusResolver(
            indexedVolumeIds: Set(appState.indexedVolumeIds)).resolve(corpus)
        WorkingCorpusWordCloudButton(corpusId: corpus.id,
                                     isEnabled: resolution.indexedCount > 0)
        ExportCitationsMenu(corpus: corpus, request: $request)
        Button {
            request = WorkingCorpusListRequest(action: .rename(corpus))
        } label: {
            Label(String(localized: "common.rename", defaultValue: "Rename"),
                  systemImage: "pencil")
        }
        Button(role: .destructive) {
            request = WorkingCorpusListRequest(action: .delete([corpus]))
        } label: {
            Label(String(localized: "common.delete", defaultValue: "Delete"), systemImage: "trash")
        }
    }

    /// Where the corpus came from and when — the part that makes it citable.
    ///
    /// `sourceDescription` leads, because it is the part that says what the set IS: "Search
    /// results", or "Search results — the highest-scoring 1,000 of a larger match". It is composed
    /// at capture by `ResultSetScope.captureProvenanceDescription` and, until now, was written and
    /// never read — the truncation was recorded correctly and shown to nobody.
    ///
    /// Static, so a test can drive it (#1761).
    ///
    /// - Parameter corpus: The corpus.
    /// - Returns: The line, or `nil` when the corpus records none of its parts.
    static func provenanceLine(_ corpus: WorkingCorpus) -> String? {
        var parts: [String] = []
        if let source = corpus.sourceDescription, !source.isEmpty {
            parts.append(source)
        }
        if let captured = corpus.capturedAt {
            parts.append(String(format: String(localized: "corpora.captured %@",
                                               defaultValue: "Captured %@"),
                                captured.formatted(date: .abbreviated, time: .omitted)))
        }
        if let query = corpus.sourceQuery, !query.isEmpty {
            // A query that is one phrase is quoted once, without its own marks (#1761, the rule of #1726).
            parts.append(String(format: String(localized: "corpora.fromQuery %@",
                                               defaultValue: "from “%@”"), PinnedResultBase.quotable(query)))
        }
        if let indexed = corpus.indexedVolumeCountAtCapture {
            parts.append(CountCopy.phrase(indexed,
                                          one: String(localized: "corpora.againstVolumes.one",
                                                      defaultValue: "with %@ volume indexed"),
                                          many: String(localized: "corpora.againstVolumes.many",
                                                       defaultValue: "with %@ volumes indexed")))
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}
