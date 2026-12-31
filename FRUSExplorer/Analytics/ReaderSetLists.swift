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

import SwiftUI
import SwiftData

// MARK: - ReaderSetLists

/// The reader's own sets as a menu's items: *Tag*, *Collection*, *Working Corpus* and *Saved Search*, each opening its list,
/// and each only where the reader has one.
///
/// The maps' *Your Research* (L77) and the section of the same name in Corpus Analytics' scope menu (row L194) draw this one
/// view, so that a set has one name, one place and one order in both. The lists are named as the word cloud's scope menu names
/// them (`SemanticMapScopeReader.kindName(_:)`), and their sets are named and ordered as the word cloud's are.
///
/// Version history:
///   1.0 — 2026-12-30 (row L194): out of `SemanticMapReaderSetsMenu`
struct ReaderSetLists: View {

    /// The reader's tags, by name.
    let tags: [UserTag]
    /// Their collections.
    let collections: [Collection]
    /// Their working corpora, by name.
    let corpora: [WorkingCorpus]
    /// Their saved searches, each once (`SavedSearch.oneCopyEach`).
    let savedSearches: [SavedSearch]
    /// The set chosen, which its item marks.
    let chosen: ReaderSetRecord?
    /// The volumes this device has indexed, for a host that counts text: a working corpus then says how much of it is
    /// indexed, and one with nothing indexed can't be chosen, as in the word cloud's menu. `nil` for the maps, which draw
    /// every document that a record names.
    var indexedVolumeIds: Set<String>?
    /// Chooses a set, under the name its item shows.
    let choose: (ReaderSetRecord, String) -> Void

    /// Whether the reader has no set of any kind.
    var isEmpty: Bool { tags.isEmpty && collections.isEmpty && corpora.isEmpty && savedSearches.isEmpty }

    var body: some View {
        if !tags.isEmpty {
            Menu(SemanticMapScopeReader.kindName(.tag)) {
                ForEach(tags) { tag in
                    item(ReaderSetRecord(kind: .tag, id: tag.id), name: SemanticMapScopeReader.name(of: tag))
                }
            }
        }
        if !collections.isEmpty {
            Menu(SemanticMapScopeReader.kindName(.collection)) {
                ForEach(CollectionEditorNaming.sortedByListName(collections)) { collection in
                    item(ReaderSetRecord(kind: .collection, id: collection.id), name: SemanticMapScopeReader.name(of: collection))
                }
            }
        }
        if !corpora.isEmpty {
            Menu(SemanticMapScopeReader.kindName(.workingCorpus)) {
                ForEach(corpora) { corpus in
                    let choice = indexedVolumeIds.map { WorkingCorpusCloudChoice(corpus, indexedVolumeIds: $0) }
                    item(ReaderSetRecord(kind: .workingCorpus, id: corpus.id), name: SemanticMapScopeReader.name(of: corpus),
                         title: choice?.title)
                        .disabled(choice?.isEnabled == false)
                }
            }
        }
        if !savedSearches.isEmpty {
            Menu(SemanticMapScopeReader.kindName(.savedSearch)) {
                ForEach(savedSearches) { search in
                    item(ReaderSetRecord(kind: .savedSearch, id: search.id), name: SemanticMapScopeReader.name(of: search))
                }
            }
        }
    }

    /// One set's item: its name, marked when it's the one chosen.
    ///
    /// - Parameters:
    ///   - record: The set.
    ///   - name: Its name.
    ///   - title: What the item reads, where that is more than the name.
    /// - Returns: The item.
    private func item(_ record: ReaderSetRecord, name: String, title: String? = nil) -> some View {
        Button {
            choose(record, name)
        } label: {
            if record == chosen {
                Label(title ?? name, systemImage: "checkmark")
            } else {
                Text(verbatim: title ?? name)
            }
        }
    }
}

// MARK: - ReaderSetsSection

/// *Your Research*, at the end of Corpus Analytics' scope menu (the owner's answer 1015): the reader's own sets, which a chart
/// can count in place of volumes. Nothing, for a reader with none.
///
/// A view of its own so that its four queries are live in this one menu. The scope's bar is shared with three charts and the
/// maps, which have no such section.
///
/// Version history:
///   1.0 — 2026-12-30 (row L194): initial implementation
struct ReaderSetsSection: View {

    /// What a host that offers the section does with it.
    struct Choice {
        /// The set that the chart counts, or `nil`.
        let chosen: ReaderSetRecord?
        /// Has the chart count a set, under its name.
        let choose: (ReaderSetRecord, String) -> Void
    }

    /// The host's choice.
    let choice: Choice
    /// The volumes this device has indexed.
    let indexedVolumeIds: Set<String>

    @Query(sort: \UserTag.name) private var tags: [UserTag]
    @Query(sort: \Collection.name) private var collections: [Collection]
    @Query(sort: \WorkingCorpus.name) private var corpora: [WorkingCorpus]
    @Query(sort: \SavedSearch.createdAt, order: .reverse) private var savedSearchCopies: [SavedSearch]

    var body: some View {
        let lists = ReaderSetLists(tags: tags, collections: collections, corpora: corpora,
                                   savedSearches: SavedSearch.oneCopyEach(savedSearchCopies), chosen: choice.chosen,
                                   indexedVolumeIds: indexedVolumeIds, choose: choice.choose)
        if !lists.isEmpty {
            Section(String(localized: "semanticMap.scope.research", defaultValue: "Your Research")) { lists }
        }
    }
}
