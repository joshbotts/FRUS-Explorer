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
import SwiftUI
import Testing
#if canImport(UIKit)
import UIKit
#endif
@testable import FRUSExplorer

// The app's half of L65 (plan of record of 2026-11-25, decisions 263 and 266): a working corpus as a scope of the
// word cloud and of a batch summarization run, and the owner's answer of 2026-11-29 on the cloud's memory, "Fix it in
// L65".
//
// Version history:
//   1.0 — 2026-11-29 (L65): initial implementation, the gap first (decision 183)
//   1.1 — 2026-11-30 (L77): the semantic map's reading of the same four sets (`SemanticMapScopeReaderTests`)
//   1.2 — L106 (#2104): a volume removed in Volumes & Storage, and the clouds of the series and of a volume opened again
//          (`WordCloudMemoryAfterRemovalTests`), shown first
//   1.3 — L106 (answer 213): Corpus Analytics' counts after the same removal (`CorpusAnalyticsMemoryAfterRemovalTests`),
//          shown first; the two suites' index is `TwoVolumeRemovalFixture`'s, lifted from the first
//   1.4 — L117 (answer 226): the series' cloud kept on disk, after a change that keeps the index's count
//          (`WordCloudDiskAfterIndexChangeTests`), shown first; `TwoVolumeRemovalFixture.runOverFolder(_:)` hands a case
//          the volumes' folder
//   1.5 — L117 (answer 226): after the fix, the disk keys the two cloud suites read and take out are built by the
//          fingerprint as it now reads (`WordCloudDiskCache.fingerprint(of:)`)
//   1.6 — L117 (answer 242): a store pass between a count's reading of the documents and its end
//          (`aStorePassDuringTheCount`), and the order the callers read in, from their source, shown first
//   1.7 — 2026-12-17 (row L137, #2239): the series' cloud planted on disk carries the tally of the series' documents
//          that a count made with the series' list carries, so that only the index's change has it counted again
//   1.8 — 2026-12-22 (row L172, the owner's answers 740 and 786): a date range's cloud counts every document dated in it
//          (`DateRangeCloudTests`), and a saved search's says how much of the search it counts (`SavedSearchCloudTests`)
//   1.9 — 2026-12-30 (row L194): a collection linked to a saved search has the search's cloud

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

// MARK: - A date range's cloud (L172)

/// A cloud for a range of dates counts every document dated in it (row L172, the owner's answer 740). It read the
/// earliest 5,000 and carried the whole range's title: a cloud of 1961 to 1963, which holds 10,892 documents, stopped at
/// April 14, 1962, and one of World War II at July 11, 1940.
///
/// Over an index of one volume, `vol1`, with 5,020 documents dated two to a day from January 1, 1945 on. The last 20
/// alone hold *armistice*.
@Suite("L172 — a date range's cloud counts every document in it", .serialized)
@MainActor
struct DateRangeCloudTests {

    /// How many documents the volume holds, and how many of them, the last, hold *armistice*.
    private static let documents = 5_020, late = 20

    /// The range the volume's documents are dated in, and more.
    nonisolated private static let range = WordCloudScope.dateRange(startISO: "1945-01-01", endISO: "1955-12-31")

    /// The progress a count reports, gathered from whichever thread reports it.
    private final class ProgressCalls: @unchecked Sendable {
        private let lock = NSLock()
        private var calls: [(processed: Int, total: Int)] = []
        func record(_ processed: Int, _ total: Int) { lock.withLock { calls.append((processed, total)) } }
        var all: [(processed: Int, total: Int)] { lock.withLock { calls } }
    }

    /// The day document `number` is dated, two documents to a day.
    private static func day(_ number: Int) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let first = calendar.date(from: DateComponents(year: 1945, month: 1, day: 1))!
        let parts = calendar.dateComponents([.year, .month, .day],
                                            from: calendar.date(byAdding: .day, value: (number - 1) / 2, to: first)!)
        return String(format: "%04d-%02d-%02d", parts.year!, parts.month!, parts.day!)
    }

    /// `body` over an app state whose word cloud reads the volume's index.
    fileprivate static func withIndex(
        _ body: @MainActor (AppState, ModelContext, IndexingPipeline) async throws -> Void
    ) async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSDateRangeCloud-\(UUID().uuidString)", isDirectory: true)
        let volumes = dir.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let documents = (1...documents).map { number in
            """
            <div type="document" xml:id="d\(number)"><head>\(number). Telegram</head>
            <dateline><date when="\(day(number))">\(day(number))</date></dateline>
            <p>The \(number > Self.documents - late ? "armistice" : "treaty") holds.</p></div>
            """
        }
        try Data("<?xml version=\"1.0\"?><TEI><text><body>\(documents.joined())</body></text></TEI>".utf8)
            .write(to: volumes.appendingPathComponent("vol1.xml"))
        let databaseURL = dir.appendingPathComponent("test.sqlite")
        let store = try FTS5Store(databaseURL: databaseURL)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: databaseURL,
                                            volumesDirectory: volumes, concurrencyLimit: 1)
        try await pipeline.indexVolume("vol1")
        let state = AppState()
        state.indexingPipeline = pipeline
        state.searchService = SearchService(fts5Store: store, pipeline: pipeline)
        state.wordFrequencyService = WordFrequencyService(pipeline: pipeline)
        let container = try ModelContainer.makeTestContainer()
        try await body(state, container.mainContext, pipeline)
        withExtendedLifetime(container) {}
    }

    @Test("Every document dated in the range is counted, the latest among them, and the count says how far it has come")
    func everyDocumentIsCounted() async throws {
        try await Self.withIndex { state, context, pipeline in
            let calls = ProgressCalls()
            let loaded = try await WordCloudLoader.load(
                scope: Self.range, excludeBoilerplate: true, hiddenWords: [], limit: 50,
                appState: state, modelContext: context, progress: { calls.record($0, $1) })
            #expect(loaded.result.documentCount == Self.documents)
            let counts = Dictionary(uniqueKeysWithValues: loaded.result.terms.map { ($0.term, $0.count) })
            #expect(counts["armistice"] == Self.late, "the range's last documents were left out: \(counts)")
            #expect(counts["treaty"] == Self.documents - Self.late)
            #expect(calls.all.count > 10, "a range of \(Self.documents) documents reported \(calls.all.count) steps")
            #expect(calls.all.last.map { $0.processed == Self.documents && $0.total == Self.documents } == true)

            // The count this made is on disk where a launch with a working tagger keeps one (#1373), so it is taken out.
            WordCloudDiskCache.remove(key: WordCloudDiskCache.key(
                signature: Self.range.signature, limit: 50, includeDiplomatic: true,
                extras: WordCloudSettings.extraStopwords(for: .allTerms).sorted().joined(separator: ","),
                tuning: WordCloudSettings.tuning.cacheToken,
                fingerprint: try await WordCloudDiskCache.fingerprint(of: pipeline)))

            // A narrower range is its own documents, as before.
            let day = try await WordCloudLoader.load(
                scope: .dateRange(startISO: "1945-01-02", endISO: "1945-01-03"), excludeBoilerplate: true,
                hiddenWords: [], limit: 50, appState: state, modelContext: context)
            #expect(day.result.documentCount == 4)
        }
    }

    @Test("Leaving the cloud stops the count: a load whose task is cancelled ends at its next step and gives no cloud")
    func leavingStopsTheCount() async throws {
        try await Self.withIndex { state, context, _ in
            let calls = ProgressCalls()
            let load = Task { @MainActor in
                try await WordCloudLoader.load(
                    scope: Self.range, excludeBoilerplate: true, hiddenWords: [], limit: 50,
                    appState: state, modelContext: context,
                    progress: { processed, total in
                        calls.record(processed, total)
                        // As `.task(id:)` cancels it when the cloud's page goes.
                        withUnsafeCurrentTask { $0?.cancel() }
                    })
            }
            await #expect(throws: CancellationError.self) { _ = try await load.value }
            #expect(calls.all.count == 1, "the count went on for \(calls.all.count) steps after its task was cancelled")
        }
    }

    /// Which counts outlive the launch, and which show the bar: the two the loader asks of every scope.
    @Test("A date range's count is kept on disk and shows its progress, as a subseries' and a subject's do")
    func whichCountsAreKept() {
        let id = UUID()
        let kept: [WordCloudScope] = [.subseries(subseriesId: "1961–1963"), Self.range,
                                      .subjectCategory(category: "Arms Control", subcategory: nil)]
        let held: [WordCloudScope] = [.document(volumeId: "vol1", documentId: "d1"), .volume(volumeId: "vol1"),
                                      .collection(id: id), .userTag(id: id), .savedSearch(id: id), .customScope(id: id)]
        for scope in kept {
            #expect(WordCloudLoader.keepsOnDisk(scope) && WordCloudLoader.reportsProgress(scope), "\(scope)")
        }
        for scope in held {
            #expect(!WordCloudLoader.keepsOnDisk(scope) && !WordCloudLoader.reportsProgress(scope), "\(scope)")
        }
        // A working corpus shows its progress and is held in memory (L65).
        #expect(WordCloudLoader.reportsProgress(.workingCorpus(id: id)) && !WordCloudLoader.keepsOnDisk(.workingCorpus(id: id)))
    }

    /// A long range takes minutes, and the text under its bar said "Building word cloud…", as a volume's does.
    @Test("While a range of dates is counted, the cloud says how long that can take, and that closing it stops the count")
    func aRangeSaysWhatItsCountTakes() {
        let sentence = WordCloudView.loadingMessage(for: Self.range)
        #expect(sentence.hasPrefix("Processing the documents dated in this range. "))
        #expect(sentence.contains("a few minutes"))
        #expect(sentence.hasSuffix("closing this screen before it’s finished stops the count."))
        #expect(WordCloudView.loadingMessage(for: .volume(volumeId: "vol1")) == "Building word cloud…",
                "a volume's cloud, which is quick, is made to sound slow")
    }

    #if canImport(UIKit)
    /// On an iPhone at the largest text size the sentences are taller than the screen, which cut them off at "older device.
    /// Th…": before the one on closing the screen. The whole series' own were cut too.
    @Test("At the largest text size, what a long count takes can be read to its end", arguments: [range, .corpus])
    func theSentencesScrollWhereTheyDontFit(scope: WordCloudScope) async throws {
        let message = WordCloudView.loadingMessage(for: scope), room = CGSize(width: 402, height: 700)
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
                                 "the test host has no window scene to lay out in")
        /// The height of what scrolls where the bar and `message` are drawn at `size`, and `nil` where nothing scrolls.
        func scrollingHeight(at size: DynamicTypeSize) async throws -> CGFloat? {
            let window = UIWindow(windowScene: scene)
            window.frame = CGRect(origin: .zero, size: room)
            window.rootViewController = UIHostingController(
                rootView: WordCloudLoadingView(fraction: 0.05, message: message).dynamicTypeSize(size))
            window.isHidden = false
            defer {
                window.isHidden = true
                window.rootViewController = nil
            }
            for _ in 0..<25 {
                window.layoutIfNeeded()
                var views: [UIView] = [window]
                while let view = views.popLast() {
                    if let scroll = view as? UIScrollView, scroll.contentSize.height > 0 { return scroll.contentSize.height }
                    views += view.subviews
                }
                try await Task.sleep(for: .milliseconds(20))
            }
            return nil
        }
        let sentences = UIHostingController(rootView: Text(message).font(.callout).padding(.horizontal)
            .dynamicTypeSize(.accessibility5)).sizeThatFits(in: CGSize(width: room.width, height: .greatestFiniteMagnitude)).height
        try #require(sentences > room.height, "precondition: at the largest size the sentences are taller than the screen")
        let height = try #require(try await scrollingHeight(at: .accessibility5), "the sentences are cut off, and nothing scrolls")
        #expect(height > sentences, "what scrolls, \(height) points, ends before the sentences do, at \(sentences)")
        #expect(try await scrollingHeight(at: .large) == nil, "at the standard size they fit, and stand still")
    }
    #endif

    /// The number of terms asked for is part of what a count is kept under, so the two have to ask for one number.
    @Test("A comparison asks for the count the Word Cloud asks for, so the cloud it is opened from is not counted twice")
    func aComparisonReusesTheCount() throws {
        typealias Scan = NaturalLanguageReadinessScanTests
        let folder = Scan.repoRoot.appending(path: "FRUSExplorer/Analytics/WordCloud")
        let comparison = Scan.code(try String(contentsOf: folder.appending(path: "WordCloudComparisonView.swift"), encoding: .utf8))
        let cloud = Scan.code(try String(contentsOf: folder.appending(path: "WordCloudView.swift"), encoding: .utf8))
        #expect(comparison.contains("limit: WordCloudLoader.standardTermLimit,"))
        #expect(cloud.contains("private static let termLimit = WordCloudLoader.standardTermLimit"))
        #expect(cloud.contains("limit: Self.termLimit, lens: lens,"))
        #expect(comparison.contains("Array(result.visibleTerms(excluding: comparison.hidden).prefix(Self.termLimit))"),
                "the column shows the count's words past its first 80, or none")
        #expect(!comparison.contains("result.terms"), "or one that was hidden from the cloud it was opened from")
    }
}

// MARK: - A saved search's cloud (L172)

/// A saved search's cloud counts the search's first 1,000 results, and says so where there are more (row L172, the
/// owner's answers 740 and 786). It carried the search's name and said nothing of the rest.
///
/// Over ``DateRangeCloudTests``' volume, whose 5,000 documents of *treaty* are more than that and whose 20 of
/// *armistice* are fewer.
@Suite("L172 — a saved search's cloud says how much of the search it counts", .serialized)
@MainActor
struct SavedSearchCloudTests {

    @Test("A search with more results than the cloud counts says how many it counts and how many there are; one with fewer says nothing")
    func theCutIsSaid() async throws {
        try await DateRangeCloudTests.withIndex { state, context, _ in
            let long = SavedSearch(name: "Treaties", parameters: SearchParameters(keywords: "treaty"))
            let short = SavedSearch(name: "Armistices", parameters: SearchParameters(keywords: "armistice"))
            context.insert(long)
            context.insert(short)
            try context.save()
            @MainActor func cloud(_ scope: WordCloudScope) async throws -> (documents: Int, cut: SavedSearchCut?) {
                let loaded = try await WordCloudLoader.load(
                    scope: scope, excludeBoilerplate: true, hiddenWords: [], limit: 50,
                    appState: state, modelContext: context)
                return (loaded.result.documentCount, loaded.searchCut)
            }
            let cut = try await cloud(.savedSearch(id: long.id))
            #expect(cut.documents == SavedSearchCut.limit)
            #expect(cut.cut == SavedSearchCut(counted: 1_000, total: 5_000))
            let whole = try await cloud(.savedSearch(id: short.id))
            #expect(whole.documents == 20 && whole.cut == nil)
            // No other scope says it, whatever its size, and neither does a search whose record has gone.
            #expect(try await cloud(.volume(volumeId: "vol1")).cut == nil)
            #expect(try await cloud(.savedSearch(id: UUID())).cut == nil)
        }
    }

    /// A collection linked to a saved search prints that search's results and nothing added to it by hand. Its cloud read the
    /// entries, so it was empty, or was of the few documents that the collection leaves out (row L194; in 1.1.1 too).
    @Test("A collection linked to a saved search has the search's cloud, and says as it does how much it counts")
    func aLinkedCollection() async throws {
        try await DateRangeCloudTests.withIndex { state, context, _ in
            let long = SavedSearch(name: "Treaties", parameters: SearchParameters(keywords: "treaty"))
            let short = SavedSearch(name: "Armistices", parameters: SearchParameters(keywords: "armistice"))
            context.insert(long); context.insert(short)
            @MainActor func linked(to search: UUID, _ name: String) -> Collection {
                let collection = Collection(name: name)
                collection.savedSearchId = search
                context.insert(collection)
                // From before it was linked: a linked collection leaves it out, and so does its cloud.
                let entry = CollectionEntry(collectionId: collection.id, documentId: "nowhere", volumeId: "vol1", sortOrder: 0)
                entry.collection = collection
                context.insert(entry)
                return collection
            }
            let treaties = linked(to: long.id, "Treaties, linked"), armistices = linked(to: short.id, "Armistices, linked")
            let orphan = linked(to: UUID(), "Orphan")
            try context.save()
            @MainActor func cloud(_ scope: WordCloudScope) async throws -> (documents: Int, title: String, cut: SavedSearchCut?) {
                let loaded = try await WordCloudLoader.load(
                    scope: scope, excludeBoilerplate: true, hiddenWords: [], limit: 50,
                    appState: state, modelContext: context)
                return (loaded.result.documentCount, loaded.title, loaded.searchCut)
            }
            let whole = try await cloud(.collection(id: armistices.id))
            #expect(whole.documents == 20, "the search's twenty results, and not the collection's own entry")
            #expect(whole.title == "Armistices, linked"); #expect(whole.cut == nil)
            let cut = try await cloud(.collection(id: treaties.id))
            #expect(cut.documents == SavedSearchCut.limit); #expect(cut.cut == SavedSearchCut(counted: 1_000, total: 5_000))
            #expect(try await cloud(.collection(id: orphan.id)).documents == 0, "its search has been deleted")
        }
    }

    /// Both hosts of a cloud draw the sentence, and the cloud's two files are given what they say it from.
    @Test("The cloud and a comparison's column draw the sentence under the count, and the exports are given the cut")
    func theSentenceIsDrawn() throws {
        typealias Scan = NaturalLanguageReadinessScanTests
        let folder = Scan.repoRoot.appending(path: "FRUSExplorer/Analytics/WordCloud")
        for (file, loads) in [("WordCloudView.swift", 2), ("WordCloudComparisonView.swift", 0)] {
            let code = Scan.code(try String(contentsOf: folder.appending(path: file), encoding: .utf8))
            #expect(code.contains("Text(searchCut.sentence(countingDocuments: "), "\(file) draws no sentence")
            #expect(code.contains("searchCut = loadedCut"), "\(file) drops what the load hands back")
            #expect(code.components(separatedBy: "searchCut: searchCut").count - 1 == loads, "\(file)")
        }
    }
}

// MARK: - A volume removed, and the cloud's memory (L106)

/// Two volumes of ``PrintedFormFixture``'s three documents each, indexed, behind an `AppState` holding the services a
/// removal in Volumes & Storage and a read of the counts use: the pipeline, the search, the word counts, Corpus
/// Analytics and a download manager over the volumes' files (L106: #2104, and answer 213).
@MainActor
private enum TwoVolumeRemovalFixture {

    /// `body` over the index of `vol1` and `vol2`, with a model container for the removal's context.
    static func run(
        _ body: @MainActor (AppState, ModelContext, IndexingPipeline) async throws -> Void
    ) async throws {
        try await runOverFolder { state, context, pipeline, _ in try await body(state, context, pipeline) }
    }

    /// ``run(_:)``, with the folder of the volumes' files too, which a case writes another volume into or corrects one
    /// in (L117).
    static func runOverFolder(
        _ body: @MainActor (AppState, ModelContext, IndexingPipeline, URL) async throws -> Void
    ) async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSCloudRemoval2104-\(UUID().uuidString)", isDirectory: true)
        let volumes = dir.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        for volumeId in ["vol1", "vol2"] {
            try Data(PrintedFormFixture.volumeXML.utf8).write(to: volumes.appendingPathComponent("\(volumeId).xml"))
        }
        let databaseURL = dir.appendingPathComponent("test.sqlite")
        let store = try FTS5Store(databaseURL: databaseURL)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: databaseURL,
                                            volumesDirectory: volumes, concurrencyLimit: 1)
        try await pipeline.indexVolume("vol1")
        try await pipeline.indexVolume("vol2")
        let suite = "frus.test.l106.\(UUID().uuidString)"
        let preferences = try #require(UserDefaults(suiteName: suite))
        defer { UserDefaults.standard.removePersistentDomain(forName: suite) }
        let state = AppState()
        state.indexingPipeline = pipeline
        state.searchService = SearchService(fts5Store: store, pipeline: pipeline)
        state.wordFrequencyService = WordFrequencyService(pipeline: pipeline)
        state.analyticsService = CorpusAnalyticsService(fts5Store: store, pipeline: pipeline)
        state.downloadManager = DownloadManager(volumesDirectory: volumes,
                                                downloadTask: { _ in throw URLError(.cancelled) },
                                                onStateChanged: { _ in }, preferences: preferences)
        state.markVolumeIndexed("vol1")
        state.markVolumeIndexed("vol2")
        let container = try ModelContainer.makeTestContainer()
        try await body(state, container.mainContext, pipeline, volumes)
        withExtendedLifetime(container) {}
    }
}

/// #2104: the cloud's count is kept in memory under the scope's signature, the lens, the limit and the settings
/// (`WordFrequencyService`), and the memory is emptied when a volume finishes indexing and at a reset. L65 put the
/// documents into the signature of a scope the reader builds. The whole series, a volume, a subseries and a date range
/// keep their bare signatures, and a removal in Volumes & Storage (`DownloadedVolumesListModel.removeVolumes(_:in:context:
/// remeasure:)`, the routing both hubs call) emptied nothing: a cloud opened again in the same launch gave the count from
/// before the removal, the documents the device no longer has among them.
///
/// Over ``TwoVolumeRemovalFixture``'s two volumes. The series' cloud is also kept on disk, under a fingerprint of the
/// index (`WordCloudDiskCache.fingerprint(of:)`), so its entries are taken out after the test, as every test that writes
/// one does.
@Suite("L106 — a volume removed in Volumes & Storage is not counted from memory (#2104)", .serialized)
@MainActor
struct WordCloudMemoryAfterRemovalTests {

    /// The cloud's term limit in these cases.
    private static let limit = 50

    /// The cloud of `scope` as the Word Cloud loads it.
    private func cloud(_ scope: WordCloudScope, _ state: AppState,
                       _ context: ModelContext) async throws -> WordCloudResult {
        try await WordCloudLoader.load(scope: scope, excludeBoilerplate: true, hiddenWords: [], limit: Self.limit,
                                       appState: state, modelContext: context).result
    }

    /// The disk key of the series' cloud over the index `pipeline` holds now, as the loader's count builds it.
    private func seriesDiskKey(_ pipeline: IndexingPipeline) async throws -> String {
        let extras = WordCloudSettings.extraStopwords(for: .allTerms)
        return WordCloudDiskCache.key(signature: WordCloudScope.corpus.signature, limit: Self.limit,
                                      includeDiplomatic: true,
                                      extras: extras.isEmpty ? "" : extras.sorted().joined(separator: ","),
                                      tuning: WordCloudSettings.tuning.cacheToken,
                                      fingerprint: try await WordCloudDiskCache.fingerprint(of: pipeline))
    }

    @Test("The series' cloud and a volume's, opened again after a volume is removed, count what the device has")
    func aRemovedVolumeIsNotCountedFromMemory() async throws {
        try await TwoVolumeRemovalFixture.run { state, context, pipeline in
            var diskKeys = [try await seriesDiskKey(pipeline)]
            defer { discardWordCloudDiskEntries(diskKeys) }
            // Each cloud opened once before the removal, as a reader would have: its count is in memory now.
            #expect(try await cloud(.corpus, state, context).documentCount == 6)
            #expect(try await cloud(.volume(volumeId: "vol1"), state, context).documentCount == 3)
            #expect(try await cloud(.volume(volumeId: "vol2"), state, context).documentCount == 3)

            await DownloadedVolumesListModel().removeVolumes(["vol2"], in: state, context: context, remeasure: {})
            #expect(!state.indexedVolumeIds.contains("vol2"), "the removal did not reach the index")
            #expect(try await pipeline.documentCacheCount() == 3, "the removal left the volume's documents in the index")
            diskKeys.append(try await seriesDiskKey(pipeline))

            #expect(try await cloud(.corpus, state, context).documentCount == 3,
                    "the series' cloud counted the removed volume's three documents from memory")
            #expect(try await cloud(.volume(volumeId: "vol2"), state, context).documentCount == 0,
                    "the removed volume's cloud gave its count from before the removal")
            // The control: a volume the removal did not touch counts as it did.
            #expect(try await cloud(.volume(volumeId: "vol1"), state, context).documentCount == 3)
        }
    }
}

// MARK: - A volume removed, and Corpus Analytics' memory (L106, answer 213)

/// L106's finding (a), which the owner had the row take (answer 213): Corpus Analytics keeps its counts in memory under
/// the term and the volumes asked for (`CorpusAnalyticsService`), and the memory is emptied when a volume finishes
/// indexing and at a reset. Its own doc says to empty it after a volume is "indexed or deleted", but a removal in
/// Volumes & Storage emptied the word cloud's memory alone (#2104), so a term's chart, read again in the same launch,
/// gave its counts from before the removal, the removed volume's documents among them.
///
/// Over ``TwoVolumeRemovalFixture``'s two volumes, counted by volume, the axis that needs no date: *admirals* is in two
/// documents of each.
@Suite("L106 — a volume removed in Volumes & Storage is not counted from Corpus Analytics' memory", .serialized)
@MainActor
struct CorpusAnalyticsMemoryAfterRemovalTests {

    /// The documents holding `term` in each volume, as Corpus Analytics counts them by volume over `volumeIds`.
    private func counts(_ term: String, _ state: AppState,
                        in volumeIds: Set<String>? = nil) async throws -> [String: Int] {
        let service = try #require(state.analyticsService)
        let rows = try await service.termFrequencyByVolume(term: term, scope: .init(volumeIds: volumeIds ?? []))
        return Dictionary(uniqueKeysWithValues: rows.map { ($0.volumeId, $0.count) })
    }

    @Test("A term's counts over the series and over a volume, read again after a volume is removed, count what the device has")
    func aRemovedVolumeIsNotCountedFromMemory() async throws {
        // Each count is read into a constant before it is compared. A closure whose only `try`s sit inside `#expect`
        // is inferred not to throw, since the macros expand after that inference, and the build then fails on each.
        try await TwoVolumeRemovalFixture.run { state, context, pipeline in
            // Each read once before the removal, as a chart would have: its counts are in memory now.
            let seriesBefore = try await counts("admirals", state)
            let removedBefore = try await counts("admirals", state, in: ["vol2"])
            let keptBefore = try await counts("admirals", state, in: ["vol1"])
            #expect(seriesBefore == ["vol1": 2, "vol2": 2])
            #expect(removedBefore == ["vol2": 2])
            #expect(keptBefore == ["vol1": 2])

            await DownloadedVolumesListModel().removeVolumes(["vol2"], in: state, context: context, remeasure: {})
            #expect(!state.indexedVolumeIds.contains("vol2"), "the removal did not reach the index")
            let documents = try await pipeline.documentCacheCount()
            #expect(documents == 3, "the removal left the volume's documents in the index")

            let series = try await counts("admirals", state)
            let removed = try await counts("admirals", state, in: ["vol2"])
            let kept = try await counts("admirals", state, in: ["vol1"])
            #expect(series == ["vol1": 2], "the series' counts held the removed volume's two documents from memory")
            #expect(removed == [:], "the removed volume's counts were given from before the removal")
            // The control: a volume the removal did not touch counts as it did.
            #expect(kept == ["vol1": 2])
        }
    }
}

// MARK: - The series' cloud on disk, after a change that keeps the index's count (L117)

/// L106's finding (c), which the owner had L117 take (answer 226). The series' cloud is kept on disk
/// (`WordCloudDiskCache`) under a key that named the index by its count of documents alone (`documentCacheCount()`), and
/// an entry is read back while its own stamps say its tagger counted as designed at the installed index version. So a
/// change that left the count as it was left the key as it was: a volume removed and another of as many documents
/// indexed, or a corrected volume indexed again with as many documents, and the series' cloud, read from disk, gave the
/// words of the index as it had been.
///
/// Over ``TwoVolumeRemovalFixture``'s two volumes. The cloud stored before each change is planted, stamped as a count
/// made as designed at the installed index version, so a case does not hang on this launch's tagger, which writes
/// nothing to disk when it cannot lemmatise (#1373). A launch with an empty memory reads it back first: the control,
/// which shows that the key built here is the one the count reads. Each launch after the change is a service with an
/// empty memory too; in the app the removal (#2104) and the volume's indexing each empty the memory, so the same launch
/// reads the disk as a new one does.
///
/// L117's own finding, which the owner had it take (answer 242): a count kept on disk read the index's fingerprint for
/// its key after its caller had read the documents to count. A store pass that finished between the two, keeping the
/// count, had the documents from before it counted and kept under the index after it, and a new launch's cloud was read
/// from that. The race is staged in that order, through the service's own count under a verdict that keeps it on disk
/// (`topTerms(…persistentUnder:countedUnder:…)`); the callers' order is read from their source.
@Suite("L117 — the series' cloud kept on disk is the index's as it is, after a change that keeps its count", .serialized)
@MainActor
struct WordCloudDiskAfterIndexChangeTests {

    /// The cloud's term limit in these cases.
    private static let limit = 50

    /// The one word of the cloud planted for the index before the change, which no volume of the fixture prints.
    private static let plantedWord = "plantedbeforethechange"

    /// The disk key the series' cloud is kept under over the index as it is now, as the loader's count builds it.
    private func seriesDiskKey(_ pipeline: IndexingPipeline) async throws -> String {
        let extras = WordCloudSettings.extraStopwords(for: .allTerms)
        return WordCloudDiskCache.key(signature: WordCloudScope.corpus.signature, limit: Self.limit,
                                      includeDiplomatic: true,
                                      extras: extras.isEmpty ? "" : extras.sorted().joined(separator: ","),
                                      tuning: WordCloudSettings.tuning.cacheToken,
                                      fingerprint: try await WordCloudDiskCache.fingerprint(of: pipeline))
    }

    /// The series' cloud of the index before the change, as a count made as designed at `indexVersion` stores it, with
    /// the tally of the series' documents that a count made with the series' list carries (row L137, #2239).
    private func planted(indexVersion: Int) -> WordCloudResult {
        var stored = WordCloudResult(terms: [TermCount(term: Self.plantedWord, count: 12)], documentCount: 6,
                                     totalTokenCount: 12)
        stored.lens = .allTerms
        stored.languageAnalysis = .fullyWorking
        stored.indexVersion = indexVersion
        stored.series = WordCloudResult.Series(terms: stored.terms, documentCount: 6, totalTokenCount: 12,
                                               holdsWholeSeries: false, holdsNoSeriesDocument: false)
        return stored
    }

    /// The words of the series' cloud as the Word Cloud loads it in a launch that has counted nothing yet.
    private func seriesCloudInANewLaunch(_ state: AppState, _ context: ModelContext,
                                         _ pipeline: IndexingPipeline) async throws -> [String] {
        state.wordFrequencyService = WordFrequencyService(pipeline: pipeline)
        let loaded = try await WordCloudLoader.load(scope: .corpus, excludeBoilerplate: true, hiddenWords: [],
                                                    limit: Self.limit, appState: state, modelContext: context)
        return loaded.result.terms.map(\.term)
    }

    /// The series' count as the loader's makes it, over `keys`, kept on disk under `fingerprint`, and counted as designed
    /// whatever this launch's tagger can do, so that it is kept (#1373).
    private func seriesCount(_ service: WordFrequencyService, keys: [WordCloudDocumentKey],
                             under fingerprint: String?) async throws -> WordCloudResult {
        try await service.topTerms(signature: WordCloudScope.corpus.signature, keys: keys, limit: Self.limit,
                                   includeDiplomaticStopwords: true,
                                   extraStopwords: WordCloudSettings.extraStopwords(for: .allTerms),
                                   lens: .allTerms, tuning: WordCloudSettings.tuning,
                                   persistentUnder: fingerprint, countedUnder: .fullyWorking)
    }

    /// The body of the declaration `start` begins in the source file at `url`, its comments removed.
    private static func body(of start: String, in url: URL) throws -> Substring {
        let source = NaturalLanguageReadinessScanTests.code(try String(contentsOf: url, encoding: .utf8))
        let found = source.range(of: start)
        let declaration = try #require(found, "\(start) is not in \(url.lastPathComponent)")
        let body = NaturalLanguageReadinessScanTests.braceBody(in: source, after: declaration.upperBound)
        return source[try #require(body, "\(start) has no body in \(url.lastPathComponent)")]
    }

    /// ``PrintedFormFixture/volumeXML`` with each of its six *treaty*s printed as `word`: three documents, as many as
    /// the fixture's volumes hold.
    private static func volumeXML(treatyPrintedAs word: String) -> Data {
        Data(PrintedFormFixture.volumeXML.replacingOccurrences(of: "treaty", with: word).utf8)
    }

    @Test("A volume removed and another of as many documents indexed: the series' cloud read from disk is the new index's")
    func aVolumeReplacedByOneOfAsManyDocuments() async throws {
        try await TwoVolumeRemovalFixture.runOverFolder { state, context, pipeline, volumes in
            let before = try await seriesDiskKey(pipeline)
            var diskKeys = [before]
            defer { discardWordCloudDiskEntries(diskKeys) }
            let version = pipeline.installedDateIndexVersion
            WordCloudDiskCache.save(planted(indexVersion: version), key: before)
            let control = try await seriesCloudInANewLaunch(state, context, pipeline)
            #expect(control.contains(Self.plantedWord),
                    "the planted cloud was not read back, so the key built here is not the count's and nothing below shows anything: \(control)")

            await DownloadedVolumesListModel().removeVolumes(["vol2"], in: state, context: context, remeasure: {})
            try Self.volumeXML(treatyPrintedAs: "embargo").write(to: volumes.appendingPathComponent("vol3.xml"))
            try await pipeline.indexVolume("vol3")
            state.markVolumeIndexed("vol3")
            let documents = try await pipeline.documentCacheCount()
            try #require(documents == 6, "the change keeps the index's count of six documents, and left \(documents)")
            try #require(pipeline.installedDateIndexVersion == version,
                         "the installed index version moved, and its stamp alone would have the planted cloud counted again")
            diskKeys.append(try await seriesDiskKey(pipeline))

            let after = try await seriesCloudInANewLaunch(state, context, pipeline)
            #expect(!after.contains(Self.plantedWord),
                    "the series' cloud was read from disk as the index was before vol2 was removed and vol3 indexed: \(after)")
            #expect(after.contains("embargo"), "vol3's words are not in the series' cloud: \(after)")
        }
    }

    @Test("A corrected volume indexed again with as many documents: the series' cloud read from disk is the corrected text's")
    func aCorrectedVolumeOfAsManyDocuments() async throws {
        try await TwoVolumeRemovalFixture.runOverFolder { state, context, pipeline, volumes in
            let before = try await seriesDiskKey(pipeline)
            var diskKeys = [before]
            defer { discardWordCloudDiskEntries(diskKeys) }
            let version = pipeline.installedDateIndexVersion
            WordCloudDiskCache.save(planted(indexVersion: version), key: before)
            let control = try await seriesCloudInANewLaunch(state, context, pipeline)
            #expect(control.contains(Self.plantedWord),
                    "the planted cloud was not read back, so the key built here is not the count's and nothing below shows anything: \(control)")

            // The correction prints *accord* where vol2 printed *treaty*, a word of as many letters, so the file keeps
            // its size as well as its three documents.
            let corrected = Self.volumeXML(treatyPrintedAs: "accord")
            let file = volumes.appendingPathComponent("vol2.xml")
            let size = try FileManager.default.attributesOfItem(atPath: file.path)[.size] as? Int
            try #require(size == corrected.count, "the corrected file is to keep the size of the one it replaces")
            try corrected.write(to: file)
            try await pipeline.indexVolume("vol2")
            let documents = try await pipeline.documentCacheCount()
            try #require(documents == 6, "the correction keeps the index's count of six documents, and left \(documents)")
            try #require(pipeline.installedDateIndexVersion == version,
                         "the installed index version moved, and its stamp alone would have the planted cloud counted again")
            diskKeys.append(try await seriesDiskKey(pipeline))

            let after = try await seriesCloudInANewLaunch(state, context, pipeline)
            #expect(!after.contains(Self.plantedWord),
                    "the series' cloud was read from disk as the index was before vol2 was corrected: \(after)")
            #expect(after.contains("accord"), "the corrected text's words are not in the series' cloud: \(after)")
        }
    }

    // MARK: A store pass during a count (answer 242)

    @Test("A store pass between a count's reading of the documents and its end: the count is kept under neither index")
    func aStorePassDuringTheCount() async throws {
        try await TwoVolumeRemovalFixture.runOverFolder { state, context, pipeline, volumes in
            let before = try await seriesDiskKey(pipeline)
            var diskKeys = [before]
            defer { discardWordCloudDiskEntries(diskKeys) }
            discardWordCloudDiskEntries([before])
            let service = WordFrequencyService(pipeline: pipeline)
            let version = pipeline.installedDateIndexVersion

            // The control: with nothing changed between the reads and the count, the count is kept under the key built
            // here.
            let controlFingerprint = await service.indexFingerprint()
            let controlKeys = try await pipeline.allDocumentKeys()
            _ = try await seriesCount(service, keys: controlKeys, under: controlFingerprint)
            let kept = WordCloudDiskCache.load(key: before)
            #expect(kept != nil,
                    "the control's count was not kept under the key built here, so nothing below shows anything")
            discardWordCloudDiskEntries([before])

            // The race, in the order the app can meet it: the fingerprint and the documents read, then a store pass
            // that keeps the index's count, then the count. The pass empties the count's memory, as a volume's
            // indexing does in the app.
            let fingerprint = await service.indexFingerprint()
            let keys = try await pipeline.allDocumentKeys()
            await DownloadedVolumesListModel().removeVolumes(["vol2"], in: state, context: context, remeasure: {})
            try Self.volumeXML(treatyPrintedAs: "embargo").write(to: volumes.appendingPathComponent("vol3.xml"))
            try await pipeline.indexVolume("vol3")
            state.markVolumeIndexed("vol3")
            await service.invalidateCache()
            let documents = try await pipeline.documentCacheCount()
            try #require(documents == 6, "the change keeps the index's count of six documents, and left \(documents)")
            try #require(pipeline.installedDateIndexVersion == version,
                         "the installed index version moved, and its stamp alone would have the count made again")
            let after = try await seriesDiskKey(pipeline)
            diskKeys.append(after)
            discardWordCloudDiskEntries([after])

            _ = try await seriesCount(service, keys: keys, under: fingerprint)
            let keptAfter = WordCloudDiskCache.load(key: after)?.terms.map(\.term)
            let keptBefore = WordCloudDiskCache.load(key: before)?.terms.map(\.term)
            let wordsAfter = keptAfter ?? []
            let wordsBefore = keptBefore ?? []
            #expect(keptAfter == nil,
                    "the count of the documents read before the store pass was kept under the index after it: \(wordsAfter)")
            #expect(keptBefore == nil,
                    "a count read across the store pass was kept under the index before it: \(wordsBefore)")

            let cloud = try await seriesCloudInANewLaunch(state, context, pipeline)
            #expect(cloud.contains("embargo"),
                    "a new launch's series' cloud is not the index's as it is, vol3's words missing: \(cloud)")
        }
    }

    /// The callers' half, read from their source: the series' count (`WordFrequencyService.corpusTopTerms`) and a
    /// subseries' or a subject category's (`WordCloudLoader.load`) read the index's fingerprint before the documents
    /// they count, the order the race above is staged in.
    @Test("The counts kept on disk read the index's fingerprint before the documents they count")
    func theFingerprintIsReadBeforeTheDocuments() throws {
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "FRUSExplorer/Analytics/WordCloud")
        let series = try Self.body(of: "func corpusTopTerms(",
                                   in: folder.appending(path: "WordFrequencyService.swift"))
        let scope = try Self.body(of: "static func load(", in: folder.appending(path: "WordCloudLoader.swift"))
        let seriesFingerprintFound = series.range(of: "indexFingerprint()")
        let seriesDocumentsFound = series.range(of: "allDocumentKeys()")
        let scopeFingerprintFound = scope.range(of: "indexFingerprint()")
        let scopeDocumentsFound = scope.range(of: "resolver.resolve(")
        let seriesFingerprint = try #require(seriesFingerprintFound, "the series' count reads no fingerprint: \(series)")
        let seriesDocuments = try #require(seriesDocumentsFound, "the series' count reads no documents: \(series)")
        let scopeFingerprint = try #require(scopeFingerprintFound, "the loader reads no fingerprint: \(scope)")
        let scopeDocuments = try #require(scopeDocumentsFound, "the loader resolves no documents: \(scope)")
        #expect(seriesFingerprint.lowerBound < seriesDocuments.lowerBound,
                "the series' count reads the index's fingerprint after its documents: \(series)")
        #expect(scopeFingerprint.lowerBound < scopeDocuments.lowerBound,
                "a subseries' or a subject category's count reads the index's fingerprint after its documents: \(scope)")
    }
}

// MARK: - The semantic map's reading of the reader's sets (L77)

/// `SemanticMapScopeReader` (row L77 of the plan of record from 2026-11-25, #2120), beside the word cloud's resolver: the
/// documents of a tag, a collection, a working corpus and a saved search, read for the map, and a record that has gone.
///
/// The map reads no text, so where the cloud keeps only what this device has indexed, the map keeps every document a
/// record names; only a search is bounded by the device. The saved-search cases run a real search over
/// ``PrintedFormFixture``'s index of three documents, where *admirals* is in `d2` and `d3`.
@Suite("L77 — the semantic map's reading of the reader's sets")
@MainActor
struct SemanticMapScopeReaderTests {

    private func reader(_ context: ModelContext, search: SearchService? = nil,
                        indexed: Int = 0) -> SemanticMapScopeReader {
        SemanticMapScopeReader(modelContext: context, searchService: search, indexedVolumeCount: indexed)
    }

    @Test("A tag reads its assignments, those of volumes not on this device among them, each document once")
    func aTagReadsItsAssignments() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let tag = UserTag(name: "Berlin crisis")
        context.insert(tag)
        for (volume, document) in [("frus1961-63v14", "d2"), ("frus1961-63v14", "d1"), ("frus1961-63v14", "d1"),
                                   ("frus1969-76v12", "d5")] {
            context.insert(DocumentTagAssignment(volumeId: volume, documentId: document, tagId: tag.id))
        }
        context.insert(DocumentTagAssignment(volumeId: "frus1961-63v14", documentId: "d9", tagId: UUID()))
        try context.save()

        let reading = try #require(reader(context).readWithoutSearching(.tag, id: tag.id))
        #expect(reading == SemanticMapScopeReading(
            kind: .tag, documentKeys: ["frus1961-63v14/d1", "frus1961-63v14/d2", "frus1969-76v12/d5"], source: .record))
        #expect(reader(context).name(of: .tag, id: tag.id) == "Berlin crisis")
        withExtendedLifetime(container) {}
    }

    @Test("A collection reads the documents its document and passage entries name, once each, and nothing else")
    func aCollectionReadsItsDocuments() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let collection = Collection(name: "")
        context.insert(collection)
        let entries: [(CollectionEntryKind, String, String)] = [
            (.heading, "", ""), (.document, "frus1961-63v14", "d3"), (.prose, "", ""),
            (.excerpt, "frus1961-63v14", "d3"), (.excerpt, "frus1946v06", "d660"), (.generated, "", ""),
            (.document, "frus1969-76v12", "d5")]
        for (order, (kind, volume, document)) in entries.enumerated() {
            let entry = CollectionEntry(collectionId: collection.id, documentId: document, volumeId: volume,
                                        sortOrder: order)
            entry.entryKind = kind
            entry.collection = collection
            context.insert(entry)
        }
        try context.save()

        let reading = try #require(reader(context).readWithoutSearching(.collection, id: collection.id))
        #expect(reading.documentKeys == ["frus1946v06/d660", "frus1961-63v14/d3", "frus1969-76v12/d5"])
        #expect(reading.source == .record)
        #expect(reader(context).name(of: .collection, id: collection.id) == "Untitled Collection")
        withExtendedLifetime(container) {}
    }

    @Test("A working corpus reads every key it holds, where the word cloud keeps the indexed ones")
    func aCorpusReadsEveryKey() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let corpus = WorkingCorpus(name: "Berlin, 1961",
                                   documentKeys: ["frus1961-63v14/d1", "frus1961-63v15/d9", "frus1961-63v14/d2"])
        context.insert(corpus)
        try context.save()

        let reading = try #require(reader(context).readWithoutSearching(.workingCorpus, id: corpus.id))
        #expect(reading.documentKeys == corpus.documentKeys)
        #expect(reading.source == .record)
        // The control: the cloud's resolver, beside it, keeps only the documents this device has indexed.
        let cloud = try await WordCloudScopeResolver(manifestStore: ManifestStore(bundledEntries: []), pipeline: nil,
                                                     searchService: nil, modelContext: context,
                                                     indexedVolumeIds: ["frus1961-63v14"])
            .resolve(.workingCorpus(id: corpus.id))
        #expect(cloud.keys.count == 2)
        #expect(reader(context).name(of: .workingCorpus, id: corpus.id) == "Berlin, 1961")
        withExtendedLifetime(container) {}
    }

    @Test("A saved search, and a collection linked to one, are read by the search, over this device's index")
    func aSearchReadsItsResults() async throws {
        try await PrintedFormFixture.withIndex { pipeline, search in
            let container = try ModelContainer.makeTestContainer()
            let context = container.mainContext
            let saved = SavedSearch(name: "Admirals", parameters: SearchParameters(keywords: "admirals"))
            context.insert(saved)
            let smart = Collection(name: "Admirals, linked")
            smart.savedSearchId = saved.id
            context.insert(smart)
            // An entry from before the link, which a linked collection does not print, and which the map does not read.
            let earlier = CollectionEntry(collectionId: smart.id, documentId: "d1", volumeId: "vol1", sortOrder: 0)
            earlier.collection = smart
            context.insert(earlier)
            try context.save()
            let reader = self.reader(context, search: search, indexed: 1)

            #expect(reader.readWithoutSearching(.savedSearch, id: saved.id) == nil, "a saved search is never read unsearched")
            #expect(reader.readWithoutSearching(.collection, id: smart.id) == nil, "a linked collection is searched")
            let bySearch = await reader.read(.savedSearch, id: saved.id)
            #expect(Set(bySearch.documentKeys) == ["vol1/d2", "vol1/d3"])
            #expect(bySearch.source == .search(searchedVolumes: 1, keptFirst: nil))
            let byCollection = await reader.read(.collection, id: smart.id)
            #expect(Set(byCollection.documentKeys) == ["vol1/d2", "vol1/d3"], "the entry from before the link was read")
            #expect(byCollection.kind == .collection)
            #expect(byCollection.source == .search(searchedVolumes: 1, keptFirst: nil))
            withExtendedLifetime(container) {}
            _ = pipeline
        }
    }

    @Test("A record that has gone reads as no documents, never the whole series; a search that cannot run says so")
    func goneRecordsReadAsNothing() async throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let reader = self.reader(context)
        for kind in SemanticMapScopeRecord.Kind.allCases {
            let reading = await reader.read(kind, id: UUID())
            #expect(reading == SemanticMapScopeReading(kind: kind, documentKeys: [], source: .gone), "\(kind)")
            #expect(reader.name(of: kind, id: UUID()) == nil)
        }
        // A collection whose saved search has gone.
        let orphan = Collection(name: "Orphan")
        orphan.savedSearchId = UUID()
        context.insert(orphan)
        // A saved search with no search service to run it.
        let saved = SavedSearch(name: "", parameters: SearchParameters(keywords: "treaty"))
        context.insert(saved)
        try context.save()
        #expect(await reader.read(.collection, id: orphan.id).source == .linkedSearchGone)
        let unrun = await reader.read(.savedSearch, id: saved.id)
        #expect(unrun == SemanticMapScopeReading(kind: .savedSearch, documentKeys: [], source: .searchFailed))
        #expect(reader.name(of: .savedSearch, id: saved.id) == "Untitled")
        withExtendedLifetime(container) {}
    }
}
