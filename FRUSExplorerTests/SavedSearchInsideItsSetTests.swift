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

import Foundation
import SwiftData
import Testing
@testable import FRUSExplorer

// MARK: - SavedSearchInsideItsSetTests

/// Row L195, the owner's answer 1037: "Yes, everywhere. Opening it in Search puts you back inside the corpus."
///
/// ## What it stops
/// A search saved inside a working corpus gave two answers. Its word cloud, the maps, its *NEW* and a smart collection that
/// follows it counted what it finds in the corpus, and Search, opening it, dropped the corpus and searched everything.
///
/// ## What it measures
/// iPhone and iPad's view model over a real index of two volumes (`ScopeFixture`), beside the readers those surfaces have: each
/// finds the same documents. The Mac's view model is the Mac's alone (`MacSearchViewModelTests`), and its lines are read here.
///
/// Version history:
///   1.0 — 2026-12-31 (row L195): initial implementation
@Suite("L195: a saved search opens inside the set it was saved in", .serialized)
@MainActor
struct SavedSearchInsideItsSetTests {

    private static let first = ScopeFixture.first, second = ScopeFixture.second
    private static let indexed: Set<String> = [first, second]
    /// Four documents, one of them in a volume that isn't indexed. Two of the three that are have the word *embargo*.
    private static let airlift = ["\(first)/d1", "\(first)/d3", "\(second)/d1", "frus9999v01/d1"]

    /// Search and the reader's records, over the fixture.
    @MainActor
    private struct Screen {
        let search: SearchService
        let context: ModelContext

        /// Search, as it is when the app starts.
        func opened() -> SearchViewModel {
            let vm = SearchViewModel(searchService: search)
            vm.documentTypeFilter = .all
            return vm
        }

        /// Runs `words` with the filters as they stand, and saves the search, as *Save this search* does.
        func save(_ words: String, on vm: SearchViewModel) async throws -> SavedSearch {
            vm.keywords = words
            await vm.search()
            let saved = SavedSearch(name: words, parameters: vm.parametersToSave(in: context))
            context.insert(saved)
            try context.save()
            return saved
        }

        /// Opens a saved search, as Saved Searches does.
        func open(_ saved: SavedSearch, on vm: SearchViewModel) async {
            let gates = saved.gates(in: context, indexedVolumeIds: indexed)
            vm.applyParameters(saved.searchParameters, savedSearch: saved.id, inside: gates.set, leavingOut: gates.leftOut)
            await vm.search()
        }

        func corpus(_ name: String, _ keys: [String]) throws -> WorkingCorpus {
            let corpus = WorkingCorpus(name: name, documentKeys: keys)
            context.insert(corpus)
            try context.save()
            return corpus
        }
    }

    private static func found(_ vm: SearchViewModel) -> Set<String> { Set(vm.results.map { "\($0.volumeId)/\($0.documentId)" }) }

    private func with(_ body: @MainActor (Screen) async throws -> Void) async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("FRUSInsideItsSet-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir.appendingPathComponent("volumes"), withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let (_, search) = try await ScopeFixture.make(in: dir)
        let container = try ModelContainer.makeTestContainer()
        try await body(Screen(search: search, context: container.mainContext))
        withExtendedLifetime(container) {}
    }

    // MARK: A working corpus

    @Test("Search, its count of new results, its cloud, its maps and a corpus saved from it all find the same documents")
    func everywhereTheSame() async throws {
        try await with { screen in
            let corpus = try screen.corpus("Berlin airlift", Self.airlift)
            let vm = screen.opened()
            #expect(vm.apply(corpus, indexedVolumeIds: Self.indexed))
            let saved = try await screen.save("embargo", on: vm)
            let inside: Set<String> = ["\(Self.first)/d1", "\(Self.second)/d1"]
            #expect(Self.found(vm) == inside, "precondition: two of the corpus's documents have the word")
            // Every document of the corpus, and not only the three that are indexed.
            #expect(saved.searchParameters.documentIds == corpus.documentKeys && corpus.documentKeys.count == 4)

            let again = screen.opened()
            await screen.open(saved, on: again)
            #expect(Self.found(again) == inside, "Search opened it outside its corpus")
            #expect(again.isApplied(corpus) && again.appliedSet?.documentKeys.count == 3 && again.appliedSetAlone != nil)
            #expect(again.appliedSet.map { DocumentSetCopy.banner($0) } == "Inside “Berlin airlift”")

            let parameters = saved.searchParameters
            #expect(try await screen.search.searchCount(parameters: parameters) == inside.count, "NEW counts others")
            let maps = SemanticMapScopeReader(modelContext: screen.context, searchService: screen.search, indexedVolumeCount: 2)
            #expect(Set(await maps.read(.savedSearch, id: saved.id).documentKeys) == inside)
            let clouds = WordCloudScopeResolver(manifestStore: ManifestStore(bundledEntries: []), pipeline: nil, searchService: screen.search,
                                                modelContext: screen.context)
            #expect(Set(try await clouds.resolve(.savedSearch(id: saved.id)).keys.map { "\($0.volumeId)/\($0.documentId)" }) == inside)
            let kept = try await WorkingCorpusSetReader(modelContext: screen.context, searchService: screen.search).read(.savedSearch(saved))
            #expect(Set(kept.documentKeys) == inside)
            #expect(kept.sourceDescription() == "The saved search “embargo” (within a set of 4 documents)")
        }
    }

    @Test("A corpus renamed since is named by its new name, and one deleted since leaves its documents, all of them")
    func renamedAndDeleted() async throws {
        try await with { screen in
            let corpus = try screen.corpus("Berlin airlift", Self.airlift)
            let vm = screen.opened()
            #expect(vm.apply(corpus, indexedVolumeIds: Self.indexed))
            let saved = try await screen.save("embargo", on: vm)
            let inside = Self.found(vm)
            corpus.rename(to: "The airlift")
            await screen.open(saved, on: vm)
            #expect(vm.appliedSet?.name == "The airlift" && Self.found(vm) == inside)
            // On a device that has indexed the fourth volume, it's searched too.
            #expect(saved.gates(in: screen.context, indexedVolumeIds: Self.indexed.union(["frus9999v01"])).set?.documentKeys.count == 4)

            screen.context.delete(corpus)
            try screen.context.save()
            await screen.open(saved, on: vm)
            #expect(vm.appliedSet == .savedWithASearch(Self.airlift.sorted()) && Self.found(vm) == inside)
            #expect(vm.appliedSet.map { DocumentSetCopy.banner($0) } == "Inside 4 documents saved with this search")
            // Saved again from there, it keeps all four.
            #expect(vm.parametersToSave(in: screen.context).documentIds == Self.airlift.sorted())
            // Its ✕ leaves them.
            vm.leaveAppliedSet()
            await vm.search()
            #expect(vm.results.count == 7 && !vm.hasActiveFilters)
        }
    }

    @Test("It takes the place of the corpus applied, one saved outside any set runs inside that corpus, and the next search isn't held by it")
    func whichSetGoes() async throws {
        try await with { screen in
            let airlift = try screen.corpus("Berlin airlift", Self.airlift)
            let other = try screen.corpus("Other", ["\(Self.second)/d3", "\(Self.second)/d4"])
            let vm = screen.opened()
            let outside = try await screen.save("embargo", on: vm)
            #expect(outside.searchParameters.documentIds == nil)
            #expect(vm.apply(airlift, indexedVolumeIds: Self.indexed))
            let inside = try await screen.save("embargo", on: vm)

            // The corpus the reader has applied, then a search saved outside any: inside that corpus, as before.
            #expect(vm.apply(other, indexedVolumeIds: Self.indexed))
            await screen.open(outside, on: vm)
            #expect(vm.isApplied(other) && Self.found(vm) == ["\(Self.second)/d3", "\(Self.second)/d4"])
            // One saved inside another corpus takes its place, and goes with the next search.
            await screen.open(inside, on: vm)
            #expect(vm.isApplied(airlift) && vm.results.count == 2)
            await screen.open(outside, on: vm)
            #expect(vm.appliedSet == nil && vm.results.count == 7, "the second search was held by the first one's corpus")
            await screen.open(inside, on: vm)
            #expect(vm.applyHandoff(SearchParameters(keywords: "coal")))
            #expect(vm.appliedSet == nil, "a chart's link was held by the saved search's corpus")
        }
    }

    @Test("Where two corpora hold the same documents, a search saved in either opens inside the one saved last")
    func twoWithTheSame() async throws {
        try await with { screen in
            let newer = try screen.corpus("The airlift", Self.airlift), older = try screen.corpus("Berlin airlift", Self.airlift)
            older.capturedAt = .now.addingTimeInterval(-86_400)
            try screen.context.save()
            let vm = screen.opened()
            #expect(vm.apply(older, indexedVolumeIds: Self.indexed))
            let saved = try await screen.save("embargo", on: vm)
            await screen.open(saved, on: vm)
            #expect(vm.isApplied(newer) && vm.appliedSet?.name == "The airlift")
        }
    }

    // MARK: A project's scope

    @Test("One saved in a project's History keeps to the documents there that day, and a corpus with it is no longer that corpus")
    func history() async throws {
        try await with { screen in
            let vm = screen.opened()
            vm.projectEngagedDocumentKeys = ["\(Self.first)/d1", "\(Self.first)/d2", "\(Self.first)/d3"]
            vm.projectScope = .history
            let saved = try await screen.save("embargo", on: vm)
            vm.projectEngagedDocumentKeys.append("\(Self.second)/d1")
            let again = screen.opened()
            await screen.open(saved, on: again)
            #expect(again.projectScope == .off && again.appliedSet == .savedWithASearch(["\(Self.first)/d1", "\(Self.first)/d2", "\(Self.first)/d3"]))
            #expect(Self.found(again) == ["\(Self.first)/d1", "\(Self.first)/d2"])

            // Inside a corpus as well, what was searched is what both hold, and that is what's kept. The corpus's fourth document
            // isn't indexed here and isn't the project's, though every other one is.
            #expect(vm.apply(try screen.corpus("Berlin airlift", Self.airlift), indexedVolumeIds: Self.indexed))
            let both = try await screen.save("embargo", on: vm)
            #expect(both.searchParameters.documentIds.map(Set.init) == ["\(Self.first)/d1", "\(Self.first)/d3", "\(Self.second)/d1"])
            await screen.open(both, on: again)
            #expect(again.appliedSet?.isWhatASearchWasSavedWith == true)
            // Once the project has that one too, the whole corpus is kept, and the search opens inside it by name.
            vm.projectEngagedDocumentKeys.append("frus9999v01/d1")
            let all = try await screen.save("embargo", on: vm)
            #expect(all.searchParameters.documentIds.map(Set.init) == Set(Self.airlift))
            await screen.open(all, on: again)
            #expect(again.appliedSet?.name == "Berlin airlift")
            // Of a project that has less of the corpus, what both hold is kept, the document that isn't indexed here among them.
            vm.projectEngagedDocumentKeys = ["\(Self.first)/d1", "frus9999v01/d1"]
            let less = try await screen.save("embargo", on: vm)
            #expect(less.searchParameters.documentIds.map(Set.init) == ["\(Self.first)/d1", "frus9999v01/d1"])
        }
    }

    @Test("One saved with Only new to this project leaves out the documents the project had, says so, and puts them back")
    func onlyNew() async throws {
        try await with { screen in
            let vm = screen.opened()
            vm.projectEngagedDocumentKeys = ["\(Self.first)/d1"]
            vm.projectFocusVolumeIds = [Self.first]
            vm.projectScope = .focus
            vm.projectOnlyNew = true
            let saved = try await screen.save("embargo", on: vm)
            let new = Self.found(vm)
            #expect(new.count == 3 && !new.contains("\(Self.first)/d1"), "precondition: \(new)")

            let again = screen.opened()
            let before = again.advancedFilterSignature
            await screen.open(saved, on: again)
            #expect(Self.found(again) == new && again.projectScope == .off && again.appliedSet == nil)
            #expect(again.leftOut == ProjectDocumentsLeftOut(documentKeys: ["\(Self.first)/d1"], asOf: saved.createdAt))
            #expect(again.hasActiveFilters && again.advancedFilterSignature != before)
            again.includeLeftOut()
            await again.search()
            #expect(Self.found(again) == new.union(["\(Self.first)/d1"]) && again.searchParameters.excludeDocumentIds == nil)

            // A project's scope chosen in Filters takes its place, Clear Filters clears it, and the next search ends it.
            let ways: [(String, () -> Void)] = [
                ("a project's scope", { again.projectScope = .history }), ("Clear Filters", { again.clearFilters() }),
                ("another search", { _ = again.applyHandoff(SearchParameters(keywords: "coal")) }),
            ]
            for (name, way) in ways {
                await screen.open(saved, on: again)
                #expect(again.leftOut != nil)
                way()
                #expect(again.leftOut == nil, "\(name)")
            }
            #expect(!again.hasActiveFilters)
        }
    }

    // MARK: The iPad's sidebar

    @Test("A search opened from the iPad's sidebar goes to Search with its set and with what it leaves out")
    func fromTheSidebar() async throws {
        try await with { screen in
            let appState = AppState()
            let set = NamedDocumentSet.savedWithASearch(["\(Self.first)/d1", "\(Self.first)/d2"])
            let leftOut = ProjectDocumentsLeftOut(documentKeys: ["\(Self.first)/d2"], asOf: .now)
            let id = UUID()
            appState.openSearch(SearchParameters(keywords: "embargo"), savedSearch: id, inside: set, leavingOut: leftOut, from: nil)
            // On an iPad any window takes it. On a Mac, where this suite can run with no simulator, the Search window does.
            let window = appState.pendingSearch?.target == .macSearch ? SceneID.macSearch : SceneID("this window")
            let handoff = try #require(appState.consumeHandoff(\.pendingSearch, for: window, orAnyWindow: true))
            #expect(handoff.savedSearch == id && handoff.set == set && handoff.leftOut == leftOut)
            let vm = screen.opened()
            #expect(vm.applyHandoff(handoff.parameters, savedSearch: handoff.savedSearch, inside: handoff.set, leavingOut: handoff.leftOut))
            await vm.search()
            #expect(Self.found(vm) == ["\(Self.first)/d1"])
        }
        // Each of the three places reads the same rule, and both that save a search keep the whole corpus.
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        for (path, saves) in [("App/SidebarShortcuts.swift", nil), ("Search/SearchView.swift", "vm.parametersToSave(in: modelContext)"),
                              ("App/SearchSheet.swift", ".savedInsideAll(of: searchVM.appliedSet, projectGate: searchVM.filterVM?.projectDocumentGate, in: modelContext)")]
            as [(String, String?)] {
            let source = try String(contentsOf: root.appendingPathComponent("FRUSExplorer/\(path)"), encoding: .utf8)
            #expect(source.contains("saved.gates(in: modelContext, indexedVolumeIds: appState.indexedVolumeIds)"), "\(path)")
            if let saves { #expect(source.contains(saves), "\(path) saves the part of the corpus that is indexed here") }
        }
    }
}
