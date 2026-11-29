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

// The app's half of L65 (plan of record of 2026-11-25, decisions 263 and 266): a working corpus as a scope of the
// word cloud and of a batch summarization run, and the owner's answer of 2026-11-29 on the cloud's memory, "Fix it in
// L65".
//
// Version history:
//   1.0 — 2026-11-29 (L65): initial implementation, the gap first (decision 183)

// MARK: - The gap, shown first

/// What L65 changes, as `v2` @ `8fd6faf5` does it, through the calls the app makes.
///
/// The first two are the defect the owner had fixed in L65: the cloud's count is kept in memory under the scope's
/// signature, the lens, the limit and the settings, and not under its documents, and it is emptied when a volume
/// finishes indexing and at a reset, at nothing else. So a collection's cloud, opened again in the same launch after a
/// document is added, gave the first count; so did a tag's. The other two are the gap: no batch summarization run
/// was scoped to a working corpus, and no request for one could be read back.
@Suite("L65 — the gap, shown first", .serialized)
@MainActor
struct WorkingCorpusCloudGapTests {

    /// An app state whose word cloud reads ``PrintedFormFixture``'s index of three documents.
    private func appState(over pipeline: IndexingPipeline, search: SearchService) -> AppState {
        let state = AppState()
        state.indexingPipeline = pipeline
        state.searchService = search
        state.wordFrequencyService = WordFrequencyService(pipeline: pipeline)
        return state
    }

    /// The cloud of `scope`, as the Word Cloud loads it.
    private func cloud(_ scope: WordCloudScope, _ state: AppState,
                       _ context: ModelContext) async throws -> WordCloudResult {
        try await WordCloudLoader.load(scope: scope, excludeBoilerplate: true, hiddenWords: [], limit: 50,
                                       appState: state, modelContext: context).result
    }

    @Test("A collection's cloud, counted earlier in a launch, counts again after a document is added")
    func collectionCloudCountsItsDocumentsAgain() async throws {
        try await PrintedFormFixture.withIndex { pipeline, search in
            let container = try ModelContainer.makeTestContainer()
            let context = container.mainContext
            let state = appState(over: pipeline, search: search)
            let collection = Collection(name: "L65")
            context.insert(collection)
            func add(_ documentId: String, at order: Int) {
                let entry = CollectionEntry(collectionId: collection.id, documentId: documentId,
                                            volumeId: "vol1", sortOrder: order)
                entry.collection = collection
                context.insert(entry)
            }
            add("d1", at: 0)
            try context.save()
            let first = try await cloud(.collection(id: collection.id), state, context)
            #expect(first.documentCount == 1, "control: the collection holds one document")

            add("d2", at: 1)
            try context.save()
            let second = try await cloud(.collection(id: collection.id), state, context)
            #expect(second.documentCount == 2, "the second cloud is the first count, from memory")
            withExtendedLifetime(container) {}
        }
    }

    @Test("A tag's cloud, counted earlier in a launch, counts again after another document is tagged")
    func tagCloudCountsItsDocumentsAgain() async throws {
        try await PrintedFormFixture.withIndex { pipeline, search in
            let container = try ModelContainer.makeTestContainer()
            let context = container.mainContext
            let state = appState(over: pipeline, search: search)
            let tagId = UUID()
            try await pipeline.updateUserTagIds(volumeId: "vol1", documentId: "d1", userTagIds: tagId.uuidString)
            let first = try await cloud(.userTag(id: tagId), state, context)
            #expect(first.documentCount == 1, "control: one document carries the tag")

            try await pipeline.updateUserTagIds(volumeId: "vol1", documentId: "d2", userTagIds: tagId.uuidString)
            let second = try await cloud(.userTag(id: tagId), state, context)
            #expect(second.documentCount == 2, "the second cloud is the first count, from memory")
            withExtendedLifetime(container) {}
        }
    }

    @Test("A batch summarization run can be scoped to a working corpus")
    func runOffersAWorkingCorpus() {
        #expect(ScopeType(rawValue: "workingCorpus") != nil, "the run's form offers six kinds of scope")
    }

    @Test("A run's request over a working corpus's documents is read back")
    func requestOverACorpusReadsBack() {
        let json = #"{"scope":{"workingCorpus":{"documentKeys":["vol1/d1"]}},"promptId":"\#(UUID().uuidString)"}"#
        let request = try? JSONDecoder().decode(BackgroundSummarizationRequest.self, from: Data(json.utf8))
        #expect(request != nil, "no request is scoped to a working corpus")
    }
}
