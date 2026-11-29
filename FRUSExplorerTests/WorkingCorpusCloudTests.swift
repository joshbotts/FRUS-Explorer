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

// MARK: - How a corpus resolves

/// `WordCloudScopeResolver` over a working corpus: the record by its id, its name as the title, its documents those
/// this device has indexed, and what it amounts to here.
@Suite("L65 — a working corpus's cloud: how it resolves")
@MainActor
struct WorkingCorpusCloudResolutionTests {

    private func resolver(_ context: ModelContext, indexed: Set<String>) -> WordCloudScopeResolver {
        WordCloudScopeResolver(manifestStore: ManifestStore(bundledEntries: []), pipeline: nil, searchService: nil,
                               modelContext: context, indexedVolumeIds: indexed)
    }

    @Test("A corpus half indexed resolves to its indexed documents, titled by its name, with both numbers")
    func halfIndexed() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let corpus = WorkingCorpus(name: "Berlin, 1961",
                                   documentKeys: ["frus1961-63v14/d1", "frus1961-63v14/d2",
                                                  "frus1961-63v15/d9", "frus1961-63v15/d10"])
        context.insert(corpus)
        try context.save()

        let resolved = try await resolver(context, indexed: ["frus1961-63v14", "frus1969-76v01"])
            .resolve(.workingCorpus(id: corpus.id))
        #expect(resolved.title == "Berlin, 1961")
        #expect(!resolved.isCorpus, "never the whole series")
        #expect(resolved.keys == [WordCloudDocumentKey(volumeId: "frus1961-63v14", documentId: "d1"),
                                  WordCloudDocumentKey(volumeId: "frus1961-63v14", documentId: "d2")])
        let coverage = try #require(resolved.coverage)
        #expect(coverage.indexedCount == 2 && coverage.totalCount == 4)
        #expect(coverage.missingVolumeIds == ["frus1961-63v15"])
        #expect(coverage.coverageDescription == "2 of 4 documents indexed on this device")
        withExtendedLifetime(container) {}
    }

    @Test("A corpus whose record has gone gives the generic title and no documents, never the whole series")
    func recordGone() async throws {
        let container = try ModelContainer.makeTestContainer()
        let resolved = try await resolver(container.mainContext, indexed: ["frus1961-63v14"])
            .resolve(.workingCorpus(id: UUID()))
        #expect(resolved.title == "Working Corpus")
        #expect(resolved.keys.isEmpty)
        #expect(!resolved.isCorpus)
        #expect(resolved.coverage == nil)
        withExtendedLifetime(container) {}
    }

    @Test("A corpus none of whose documents is indexed resolves to no documents, and says so with both numbers")
    func noneIndexed() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let corpus = WorkingCorpus(name: "", documentKeys: ["frus1961-63v15/d9", "frus1961-63v15/d10"])
        context.insert(corpus)
        try context.save()
        let resolved = try await resolver(context, indexed: ["frus1961-63v14"]).resolve(.workingCorpus(id: corpus.id))
        #expect(resolved.title == "Untitled Corpus", "named as its rows name an unnamed corpus")
        #expect(resolved.keys.isEmpty)
        #expect(resolved.coverage?.coverageDescription == "0 of 2 documents indexed on this device")
        withExtendedLifetime(container) {}
    }

    @Test("A corpus's keys are split at the first slash, and a key with none is skipped")
    func keysSplit() {
        #expect(WordCloudScopeResolver.documentKeys(["frus1961-63v14/d1", "malformed", "frus1961-63v14/d2/x"])
                == [WordCloudDocumentKey(volumeId: "frus1961-63v14", documentId: "d1"),
                    WordCloudDocumentKey(volumeId: "frus1961-63v14", documentId: "d2/x")])
    }
}

// MARK: - The menus' row

/// A corpus as the scope menu and *Compare with…* offer it, and as its rows offer *Word Cloud*.
@Suite("L65 — a working corpus in the cloud's menus")
struct WorkingCorpusCloudChoiceTests {

    private let english = Locale(identifier: "en_US")

    @Test("A corpus with none indexed is listed, says so, and cannot be chosen")
    func noneIndexed() {
        let coverage = WorkingCorpusResolver(indexedVolumeIds: []).resolve(documentKeys: ["frus1961-63v15/d9"])
        let choice = WorkingCorpusCloudChoice(name: "Berlin, 1961", coverage: coverage, locale: english)
        #expect(choice.title == "Berlin, 1961 — none indexed yet")
        #expect(!choice.isEnabled)
    }

    @Test("A corpus with some indexed is chosen, with both counts grouped")
    func someIndexed() {
        let keys = (1...7_500).map { "frus1961-63v\($0 <= 1_204 ? 14 : 15)/d\($0)" }
        let coverage = WorkingCorpusResolver(indexedVolumeIds: ["frus1961-63v14"]).resolve(documentKeys: keys)
        let choice = WorkingCorpusCloudChoice(name: "Berlin, 1961", coverage: coverage, locale: english)
        #expect(choice.title == "Berlin, 1961 (1,204 of 7,500 indexed)")
        #expect(choice.isEnabled)
    }
}

// MARK: - The count's memory

/// `WordCloudLoader.cacheSignature(for:keys:)`: what a count is kept under, which since L65 names the documents of a
/// scope the reader builds.
@Suite("L65 — the cloud's memory names the documents of a scope the reader builds")
@MainActor
struct WordCloudCacheSignatureTests {

    private let one = [WordCloudDocumentKey(volumeId: "vol1", documentId: "d1")]
    private let two = [WordCloudDocumentKey(volumeId: "vol1", documentId: "d1"),
                       WordCloudDocumentKey(volumeId: "vol1", documentId: "d2")]

    @Test("A scope the reader builds is kept under its signature and its set, which a change of set changes",
          arguments: [WordCloudScope.collection(id: UUID()), .userTag(id: UUID()), .savedSearch(id: UUID()),
                      .customScope(id: UUID()), .workingCorpus(id: UUID())])
    func readerScopesNameTheirSet(scope: WordCloudScope) {
        let first = WordCloudLoader.cacheSignature(for: scope, keys: one)
        let second = WordCloudLoader.cacheSignature(for: scope, keys: two)
        #expect(first.hasPrefix(scope.signature + "|set="), "still named by the record's id")
        #expect(first != second, "a document added is another count")
        #expect(WordCloudLoader.cacheSignature(for: scope, keys: two.reversed()) == second,
                "the same set in another order is the same count")
    }

    @Test("The series and the scopes the index alone decides keep their own signatures, and so their disk entries",
          arguments: [WordCloudScope.corpus, .volume(volumeId: "vol1"), .subseries(subseriesId: "1961-63"),
                      .document(volumeId: "vol1", documentId: "d1"),
                      .dateRange(startISO: "1961-01-01", endISO: "1961-12-31")])
    func indexScopesKeepTheirSignatures(scope: WordCloudScope) {
        #expect(WordCloudLoader.cacheSignature(for: scope, keys: two) == scope.signature)
    }

    @Test("A subject's cloud keeps the bundle's stamp, as before")
    func subjectKeepsTheBundleStamp() {
        let scope = WordCloudScope.subjectCategory(category: "Warfare", subcategory: nil)
        #expect(WordCloudLoader.cacheSignature(for: scope, keys: one).hasPrefix(scope.signature + "|vsp="))
    }

    @Test("Two sets have two digests, and no set is told by its count alone")
    func digests() {
        #expect(WordCloudLoader.setDigest(one).count == 32)
        #expect(WordCloudLoader.setDigest(one) != WordCloudLoader.setDigest(two))
        #expect(WordCloudLoader.setDigest([WordCloudDocumentKey(volumeId: "vol1", documentId: "d2")])
                != WordCloudLoader.setDigest(one))
        #expect(WordCloudLoader.setDigest([]) == WordCloudLoader.setDigest([]))
    }
}

// MARK: - What the cloud says it counted

/// The corpus's own sentence where the cloud states its count, and in what an export says of it.
@Suite("L65 — a working corpus's cloud says how much of the corpus it counted")
struct WorkingCorpusCloudCoverageWordingTests {

    @Test("The CSV's caveat is the corpus's sentence, and says what is left out while some is")
    func csvCaveat() throws {
        let whole = WorkingCorpusResolver(indexedVolumeIds: ["vol1"]).resolve(documentKeys: ["vol1/d1", "vol1/d2"])
        #expect(WordCloudDisplayState.coverageCaveat(whole) == "Coverage: 2 of 2 documents indexed on this device.")

        let half = WorkingCorpusResolver(indexedVolumeIds: ["vol1"]).resolve(documentKeys: ["vol1/d1", "vol2/d1"])
        let caveat = try #require(WordCloudDisplayState.coverageCaveat(half))
        #expect(caveat.hasPrefix("Coverage: 1 of 2 documents indexed on this device."))
        #expect(caveat.contains("These counts cover those documents alone."))

        #expect(WordCloudDisplayState.coverageCaveat(nil) == nil, "no other scope carries one")
    }
}

// MARK: - A corpus's cloud, loaded

/// A corpus's cloud as the Word Cloud loads it, over ``PrintedFormFixture``'s index of three documents.
@Suite("L65 — a working corpus's cloud, loaded", .serialized)
@MainActor
struct WorkingCorpusCloudLoadTests {

    /// The progress a count reports, gathered from whichever thread reports it.
    private final class ProgressCalls: @unchecked Sendable {
        private let lock = NSLock()
        private var calls: [(processed: Int, total: Int)] = []
        func record(_ processed: Int, _ total: Int) { lock.withLock { calls.append((processed, total)) } }
        var all: [(processed: Int, total: Int)] { lock.withLock { calls } }
    }

    @Test("The cloud counts the corpus's indexed documents, titled by its name, and hands back its coverage")
    func countsTheIndexedDocuments() async throws {
        try await PrintedFormFixture.withIndex { pipeline, search in
            let container = try ModelContainer.makeTestContainer()
            let context = container.mainContext
            let state = AppState()
            state.indexingPipeline = pipeline
            state.searchService = search
            state.wordFrequencyService = WordFrequencyService(pipeline: pipeline)
            state.markVolumeIndexed("vol1")
            let corpus = WorkingCorpus(name: "Treaty talks", documentKeys: ["vol1/d1", "vol1/d3", "vol9/d1"])
            context.insert(corpus)
            try context.save()

            let calls = ProgressCalls()
            let loaded = try await WordCloudLoader.load(
                scope: .workingCorpus(id: corpus.id), excludeBoilerplate: true, hiddenWords: [], limit: 50,
                appState: state, modelContext: context, progress: { calls.record($0, $1) })
            #expect(loaded.title == "Treaty talks")
            #expect(loaded.result.documentCount == 2, "d1 and d3; vol9 is not indexed here")
            #expect(loaded.result.terms.contains { $0.term == "treaty" })
            #expect(loaded.coverage?.coverageDescription == "2 of 3 documents indexed on this device")
            #expect(calls.all.last.map { $0.processed == $0.total && $0.total == 2 } == true,
                    "a corpus's count reports its progress, as a subseries' does: \(calls.all)")

            // A volume removed from this device's index is a smaller count, though nothing was indexed.
            state.markVolumeUnindexed("vol1")
            let after = try await WordCloudLoader.load(
                scope: .workingCorpus(id: corpus.id), excludeBoilerplate: true, hiddenWords: [], limit: 50,
                appState: state, modelContext: context)
            #expect(after.result.documentCount == 0)
            #expect(after.coverage?.coverageDescription == "0 of 3 documents indexed on this device")
            withExtendedLifetime(container) {}
        }
    }
}
