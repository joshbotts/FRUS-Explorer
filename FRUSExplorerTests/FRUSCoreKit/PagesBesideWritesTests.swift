// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif
// The package builds FTS5Store and SourceNoteKit as modules of their own; Xcode compiles them into the app.
#if canImport(FTS5Store)
import FTS5Store
#endif
#if canImport(SourceNoteKit)
import SourceNoteKit
#endif

// MARK: - PageQuestion

/// One of the reads a page asks the index for, as a page asks it, and a text that says what it answered.
struct PageQuestion: Sendable, CustomTestStringConvertible {

    /// The read, by its name and its labels.
    let testDescription: String
    /// Asks it. The text is empty where the answer holds nothing.
    let ask: @Sendable (IndexingPipeline) async throws -> String

    init(_ name: String, _ ask: @escaping @Sendable (IndexingPipeline) async throws -> String) {
        testDescription = name
        self.ask = ask
    }

    private static let documents = [(volumeId: "v1", documentId: "d1"), (volumeId: "v1", documentId: "d2")]
    private static let keys = documents.map { WordCloudDocumentKey(volumeId: $0.volumeId, documentId: $0.documentId) }
    private static let spring = DateRange(earliest: "1970-01-01", latest: "1970-12-31")

    /// A list, one entry to a line.
    private static func said(_ list: [some Any]) -> String { list.map { "\($0)" }.joined(separator: "\n") }

    /// A dictionary's entries by their keys, since two with the same entries can list them in two orders.
    private static func said<Key>(_ entries: [Key: some Any]) -> String {
        entries.map { "\($0.key): \($0.value)" }.sorted().joined(separator: "\n")
    }

    /// A value, or nothing for none.
    private static func said(_ value: (some Any)?) -> String { value.map { "\($0)" } ?? "" }

    /// Every read that has a twin for pages, each asked of ``IndexWithEverything`` so that it finds something.
    static let all: [PageQuestion] = [
        // A volume
        PageQuestion("cachedVolumeStructure(forVolumeId:)") { said(try await $0.cachedVolumeStructure(forVolumeId: "v1")?.volumeId) },
        PageQuestion("documents(forVolume:)") { said(try await $0.documents(forVolume: "v1").map { "\($0.documentId) \($0.isEditorialNote)" }) },
        PageQuestion("readingSequence(forVolume:)") { said(try await $0.readingSequence(forVolume: "v1").map(\.documentId)) },
        PageQuestion("volumeSources(forVolumeId:)") { said(try await $0.volumeSources(forVolumeId: "v1").map(\.rawText)) },
        PageQuestion("holder(ofPageBreak:inVolume:)") { said(try await $0.holder(ofPageBreak: "pg-seq-1-chart-1", inVolume: "v1")) },
        // A document
        PageQuestion("effectiveIsEditorialNote(volumeId:documentId:)") {
            said(try await $0.effectiveIsEditorialNote(volumeId: "v1", documentId: "d2")) },
        PageQuestion("documentHeader(volumeId:documentId:)") { said(try await $0.documentHeader(volumeId: "v1", documentId: "d1")) },
        PageQuestion("documentNumber(volumeId:documentId:)") { said(try await $0.documentNumber(volumeId: "v1", documentId: "d1")) },
        PageQuestion("documentDay(volumeId:documentId:)") { said(try await $0.documentDay(volumeId: "v1", documentId: "d1")) },
        PageQuestion("storedClassification(volumeId:documentId:)") { said(try await $0.storedClassification(volumeId: "v1", documentId: "d1")) },
        PageQuestion("fetchDocumentBodyText(volumeId:documentId:)") { said(try await $0.fetchDocumentBodyText(volumeId: "v1", documentId: "d1")) },
        PageQuestion("fetchDocumentSourceNote(volumeId:documentId:)") {
            said(try await $0.fetchDocumentSourceNote(volumeId: "v1", documentId: "d1")) },
        PageQuestion("sourceExplorerFacts(volumeId:documentId:)") { said(try await $0.sourceExplorerFacts(volumeId: "v1", documentId: "d1")) },
        PageQuestion("externalCitations(volumeId:documentId:)") {
            said(try await $0.externalCitations(volumeId: "v1", documentId: "d1").map(\.rawText)) },
        // Documents by their keys
        PageQuestion("documentDates(for:)") { said(try await $0.documentDates(for: documents)) },
        PageQuestion("datesByDocumentKey(_:)") { said(try await $0.datesByDocumentKey(documents)) },
        PageQuestion("dateMetadataByDocumentKey(_:)") { said(try await $0.dateMetadataByDocumentKey(documents)) },
        PageQuestion("documentSourcesByKey(_:)") { said(try await $0.documentSourcesByKey(documents)) },
        PageQuestion("externalCitationsByKey(_:)") { said(try await $0.externalCitationsByKey(documents).mapValues { $0.map(\.rawText) }) },
        PageQuestion("documentNumbersByKey(_:)") { said(try await $0.documentNumbersByKey(documents)) },
        PageQuestion("documentHeadingsByKey(_:)") { said(try await $0.documentHeadingsByKey(documents)) },
        PageQuestion("candidateRecords(forKeys:)") {
            said(try await $0.candidateRecords(forKeys: documents.map { DocumentKey(volumeId: $0.volumeId, documentId: $0.documentId) })) },
        PageQuestion("documentSnippets(forKeys:maxLength:userSource:)") { said(try await $0.documentSnippets(forKeys: documents)) },
        PageQuestion("documentBodyTexts(forKeys:)") { said(try await $0.documentBodyTexts(forKeys: keys)) },
        PageQuestion("documentBodyTextsByKey(forKeys:)") { said(try await $0.documentBodyTextsByKey(forKeys: keys)) },
        PageQuestion("numberedPageKeys(among:)") { said(try await $0.numberedPageKeys(among: keys).map { "\($0)" }.sorted()) },
        // Documents by their days
        PageQuestion("documentsInDateRange(_:scopeVolumeIds:ascending:limit:userSource:kind:)") {
            said(try await $0.documentsInDateRange(spring, scopeVolumeIds: nil, ascending: true, limit: 10)) },
        PageQuestion("documentDatesInDateRange(_:)") { said(try await $0.documentDatesInDateRange(spring)) },
        PageQuestion("dateBucketVolumeCounts(_:bucket:scopeVolumeIds:)") {
            said(try await $0.dateBucketVolumeCounts(spring, bucket: .month, scopeVolumeIds: nil)) },
        // Every document
        PageQuestion("documentCacheCount()") { let count = try await $0.documentCacheCount(); return count == 0 ? "" : "\(count)" },
        PageQuestion("allDocumentKeys()") { said(try await $0.allDocumentKeys()) },
        PageQuestion("allDocumentDates()") { said(try await $0.allDocumentDates()) },
        PageQuestion("allDocumentRowidKeys()") { said(try await $0.allDocumentRowidKeys()) },
        PageQuestion("allDocumentKeysWithDates()") { said(try await $0.allDocumentKeysWithDates()) },
        PageQuestion("documentKeys(forUserTagId:userSource:)") { said(try await $0.documentKeys(forUserTagId: IndexWithEverything.tag)) },
        PageQuestion("documentKeysMatching(corpusMatch:userContentMatch:filters:)") {
            said(try await $0.documentKeysMatching(corpusMatch: "berlin", userContentMatch: nil, filters: SearchSQLFilters())) },
        // Where documents are kept
        PageQuestion("relatedDocuments(for:limit:documentYear:excludingVolumeId:excludingDocumentId:scopeVolumeIds:rawCitation:ordering:)") {
            let note = SourceNoteParser().parse("Source: Department of State, Central Files, 611.61/1–2450. Secret.")
            return said(try await $0.relatedDocuments(for: note).documents) },
        PageQuestion("archivalNeighbors(forVolumeId:documentId:documentYear:limit:scopeVolumeIds:)") {
            said(try await $0.archivalNeighbors(forVolumeId: "v1", documentId: "d1").documents) },
        PageQuestion("archivalNeighbors(forLotFile:recordGroup:series:repository:decimalClass:jobNumber:aliasFallback:limit:scopeVolumeIds:)") {
            said(try await $0.archivalNeighbors(forLotFile: "Lot 64 D 199", recordGroup: nil, series: nil).documents) },
        PageQuestion("archivalNeighborsWithCohort(forVolumeId:documentId:documentYear:limit:scopeVolumeIds:)") {
            said(try await $0.archivalNeighborsWithCohort(forVolumeId: "v1", documentId: "d1").documents) },
        PageQuestion("archivalNeighborsEmptyState(forVolumeId:documentId:)") {
            "\(try await $0.archivalNeighborsEmptyState(forVolumeId: "v1", documentId: "d1"))" },
        PageQuestion("archivalNeighborCounts(forKeys:)") { said(try await $0.archivalNeighborCounts(forKeys: [.lotFile(norm: "64D199")])) },
        PageQuestion("collectionNeighbors(lotFileNorm:repository:recordGroup:names:limit:scopeVolumeIds:)") {
            said(try await $0.collectionNeighbors(lotFileNorm: "64D199", repository: nil, recordGroup: nil, names: []).documents) },
        PageQuestion("localCollectionStats(lotFileNorm:repository:recordGroup:names:)") {
            let stats = try await $0.localCollectionStats(lotFileNorm: "64D199", repository: nil, recordGroup: nil, names: [])
            return stats.documentCount == 0 ? "" : "\(stats)" },
        PageQuestion("archivalLibraryGroups()") { said(try await $0.archivalLibraryGroups()) },
        PageQuestion("archivalLibraryCollectionGroups()") { said(try await $0.archivalLibraryCollectionGroups()) },
        PageQuestion("externalCitationSparsity()") {
            let sparsity = try await $0.externalCitationSparsity()
            return sparsity.documentsWithReferences == 0 ? "" : "\(sparsity)" },
        // What an update changed
        PageQuestion("documentRevision(volumeId:documentId:)") { said(try await $0.documentRevision(volumeId: "v1", documentId: "d1")) },
        PageQuestion("documentRevisions(forVolumeId:)") { said(try await $0.documentRevisions(forVolumeId: "v1")) },
        PageQuestion("unreviewedDocumentRevisions()") { said(try await $0.unreviewedDocumentRevisions()) },
        PageQuestion("newDocuments()") { said(try await $0.newDocuments()) },
        PageQuestion("vanishedDocumentKeys()") { said(try await $0.vanishedDocumentKeys()) },
        // The rest
        PageQuestion("glossaryLookup(query:limit:)") { said(try await $0.glossaryLookup(query: "NSC")) },
        PageQuestion("indexPageStatistics()") { said(try await $0.indexPageStatistics()) },
    ]
}

// MARK: - PagesBesideWritesTests

/// The app's pages read the index beside the pipeline that writes it (row L213; `IndexingPipeline+Pages.swift`).
///
/// ## What broke
/// The app groups the people in its index after a download and after a reader joins two of them, in one call of the pipeline's,
/// and each page asked the same actor. So a document opened meanwhile stayed at *Opening document…* until it was over, and
/// Browse, Chronology, Corpus Analytics and the word clouds stood still.
///
/// ## What these drive
/// The grouping itself, held in the middle of its writes, with some of its rows gone and none of the new ones in. Each read that
/// a page asks for must be answered meanwhile, and as it was before. So must the small questions the main thread asks as it
/// draws, which wait for no turn of the actor's and yet stood behind whatever statement its connection was running.
///
/// The rest is what the actor's line had promised: that what a reader has just done is there, that an answer is of one moment,
/// that none is older than a write that has ended, and that a volume being stored again keeps what it had until the new takes its
/// place. And that a page waits for no more than what it reads.
///
/// Serialized, since a held grouping keeps one of the few threads that Swift's tasks share.
///
/// Version history:
///   1.0 — 2026-12-31 (row L213): initial implementation
@Suite("FRUSCoreKit — a page reads beside the pipeline (L213)", .serialized)
struct PagesBesideWritesTests {

    /// An index with a row in every table, and the pipeline that writes it.
    private final class Library {
        let folder: URL
        let index: URL
        let store: FTS5Store
        let pipeline: IndexingPipeline

        /// - Parameter opensPagesReaders: Whether its pages read beside it, as the app's do.
        init(opensPagesReaders: Bool = true) throws {
            folder = FileManager.default.temporaryDirectory.appendingPathComponent("pages-\(UUID().uuidString)", isDirectory: true)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            index = try IndexWithEverything.make(in: folder)
            store = try FTS5Store(databaseURL: index)
            pipeline = try IndexingPipeline(fts5Store: store, databaseURL: index, volumesDirectory: PagesBesideWritesTests.volumes(in: folder),
                                            resources: .none, defaults: InMemoryIndexingStampStore())
            if opensPagesReaders { pipeline.openPagesReaders() }
        }

        deinit { try? FileManager.default.removeItem(at: folder) }

        /// What a page's question is put to.
        func reader() throws -> IndexingPipeline { try #require(pipeline.pagesReaders.forQuestions, "the pages have no reader") }

        /// Starts a grouping of the index's people, and returns once `hold` holds it: its old rows are gone from the table of people,
        /// in a commit it hasn't come to the end of, and none of the new ones are in.
        func holdAGrouping(_ hold: Hold) async -> Task<Void, any Error> {
            await pipeline.setStatementTraceForTesting(StatementTraceForTesting {
                if $0.contains("DELETE FROM person_cluster_candidate") { hold.hold() }
            })
            let task = Task { [pipeline] in try await pipeline.consolidatePersonRollup() }
            await hold.untilHeld()
            return task
        }
    }

    /// The folder of volumes in `folder`.
    private static func volumes(in folder: URL) -> URL { folder.appendingPathComponent("volumes", isDirectory: true) }

    // MARK: No page waits for a grouping

    @Test("While the index's people are being grouped each read a page asks for is answered, as it was before, and what's not a page's waits")
    func noPageWaitsForAGrouping() async throws {
        let library = try Library(), pipeline = library.pipeline, hold = Hold()
        defer { hold.letGo() }
        var before: [String] = []
        for question in PageQuestion.all { before.append(try await question.ask(pipeline)) }
        let grouping = await library.holdAGrouping(hold)
        // What the app reads to decide what to index next stands in the actor's line, as all of them did.
        let answered = Flag()
        let behind = Task { let volumes = try await pipeline.unindexedDownloadedVolumeIds(); answered.raise(); return volumes }
        for (question, before) in zip(PageQuestion.all, before) {
            #expect(!before.isEmpty, "\(question.testDescription) finds nothing, so it shows nothing")
            let during = try await question.ask(pipeline)
            try #require(hold.isHolding, "\(question.testDescription) waited until the grouping was let go")
            #expect(during == before, "\(question.testDescription)")
        }
        #expect(!answered.isRaised, "the grouping doesn't hold the actor, so nothing above was asked while it ran")
        hold.letGo()
        try await grouping.value
        #expect(try await behind.value.isEmpty)
    }

    /// Held inside a statement, a connection answers nobody else. A question put to it would come back only once the hold has let
    /// go by itself.
    @Test("A small question that the main thread asks waits for no statement of the pipeline's")
    func aSmallQuestionWaitsForNoStatement() async throws {
        let library = try Library(), pipeline = library.pipeline, hold = Hold()
        defer { hold.letGo() }
        let grouping = await library.holdAGrouping(hold)
        #expect(try pipeline.isVolumeIndexed("v1") && !pipeline.isVolumeIndexed("v4"))
        #expect(try pipeline.isStoreUnfinished("v3") && !pipeline.isStoreUnfinished("v1"))
        #expect(try pipeline.canShow(.sources, of: "v1") && pipeline.canShow(.persons, of: "v1") && !pipeline.canShow(.sources, of: "v3"))
        #expect(hold.isHolding, "one of them waited until the statement was let go")
        hold.letGo()
        try await grouping.value
    }

    @Test("Beside the pipeline each read answers as the pipeline does", arguments: PageQuestion.all)
    func theAnswersAreTheSame(_ question: PageQuestion) async throws {
        let beside = try Library(), through = try Library(opensPagesReaders: false)
        #expect(through.pipeline.pagesReaders.forQuestions == nil)
        let asked = Flag()
        await beside.pipeline.setStatementTraceForTesting(StatementTraceForTesting { _ in asked.raise() })
        #expect(try await question.ask(beside.pipeline) == question.ask(through.pipeline))
        #expect(!asked.isRaised, "it was put to the pipeline")
        let reader = try beside.reader()
        #expect(await !reader.isInTransactionForTesting(), "it left its read open")
    }

    // MARK: What a page waits for

    /// The statements that a connection has begun, however each was prepared.
    private final class BegunStatements: @unchecked Sendable {
        private let lock = NSLock()
        private var text = ""

        /// Adds one.
        func add(_ statement: String) {
            lock.lock()
            defer { lock.unlock() }
            text += statement + "\n"
        }

        /// All of them, a line after another.
        var all: String {
            lock.lock()
            defer { lock.unlock() }
            return text
        }
    }

    /// What `question` reads that a reader of the app can change, or that is made again now and then, by the columns and the tables
    /// its statements name. By every statement that its connection begins: a trace keeps the text of those alone that `auxPrepare`
    /// made, and a read can prepare one by itself, as `archivalNeighborsEmptyState(forVolumeId:documentId:)` does. One of them,
    /// `indexPageStatistics()`, asks SQLite about the file itself, and names no table.
    private func whatItReads(_ question: PageQuestion) async throws -> AwaitedWrites.Change {
        // As a search does, whatever its filters are.
        if question.testDescription.hasPrefix("documentKeysMatching(") { return .all }
        // Each reads a document's whole row, for its text or its number alone.
        if question.testDescription.hasPrefix("fetchDocumentBodyText(") || question.testDescription.hasPrefix("documentNumber(") { return .documents }
        let library = try Library(opensPagesReaders: false), begun = BegunStatements()
        await library.pipeline.setStatementTraceForTesting(StatementTraceForTesting { begun.add($0) })
        _ = try await question.ask(library.pipeline)
        let statements = begun.all
        try #require(statements.contains("SELECT") || statements.contains("PRAGMA"), "it ran nothing that reads: \(statements)")
        let named: [(String, AwaitedWrites.Change)] = [
            ("is_editorial_note", .types), ("note_text", .notes), ("summary_text", .summaries), ("user_tag_ids", .tags),
            ("frus_documents", .text), ("user_content", .text), ("document_subject", .subjects),
        ]
        return named.reduce(.documents) { statements.contains($1.0) ? $0.union($1.1) : $0 }
    }

    @Test("A page waits for a write that changes what it reads, and for no other", arguments: PageQuestion.all)
    func aPageWaitsForWhatItReads(_ question: PageQuestion) async throws {
        let library = try Library(), pipeline = library.pipeline, writes = pipeline.awaitedWrites
        let reads = try await whatItReads(question)
        let others = AwaitedWrites.Change.all.subtracting(reads)
        if !others.isEmpty {
            let other = writes.begin(others), answered = Flag()
            let task = Task { let answer = try await question.ask(pipeline); answered.raise(); return answer }
            defer { writes.end(other) }
            try await until("it's answered, though what it doesn't read is being written") { answered.isRaised }
            #expect(try await !task.value.isEmpty)
        }
        for change in [AwaitedWrites.Change.documents, .types, .notes, .summaries, .tags, .text, .subjects] where reads.contains(change) {
            let write = writes.begin(change)
            let task = Task { try await question.ask(pipeline) }
            do {
                try await until("it waits for a write of \(change)") { writes.waitingForTesting == 1 }
            } catch {
                writes.end(write)
                throw error
            }
            writes.end(write)
            #expect(try await !task.value.isEmpty)
        }
    }

    @Test("What a reader has just done is there, though a grouping stands before it: a corrected type, a tag, a volume removed")
    func whatWasJustDoneIsThere() async throws {
        let library = try Library(), pipeline = library.pipeline, hold = Hold()
        defer { hold.letGo() }
        #expect(try await pipeline.effectiveIsEditorialNote(volumeId: "v1", documentId: "d1") == false)
        let grouping = await library.holdAGrouping(hold)
        let correction = Task {
            try await pipeline.applyClassificationOverrides([DocumentClassificationOverrideData(
                volumeId: "v1", documentId: "d1", isEditorialNote: true, parsedIsEditorialNote: false)])
        }
        let tagging = Task { try await pipeline.updateUserTagIds(volumeId: "v2", documentId: "d1", userTagIds: IndexWithEverything.tag) }
        let removal = Task { try await pipeline.removeVolume("v3") }
        try await until("each is asked for") { pipeline.awaitedWrites.underWayForTesting == 3 }
        let type = Task { try await pipeline.effectiveIsEditorialNote(volumeId: "v1", documentId: "d1") }
        let tagged = Task { try await pipeline.documentKeys(forUserTagId: IndexWithEverything.tag).count }
        let removed = Task { try await pipeline.documents(forVolume: "v3").count }
        try await until("each question waits") { pipeline.awaitedWrites.waitingForTesting == 3 }
        #expect(hold.isHolding, "the grouping let go by itself, so nothing stood behind it")
        hold.letGo()
        #expect(try await type.value == true)
        #expect(try await tagged.value == 2)
        #expect(try await removed.value == 0)
        try await correction.value
        try await tagging.value
        try await removal.value
        try await grouping.value
        #expect(pipeline.awaitedWrites.underWayForTesting == 0 && pipeline.awaitedWrites.waitingForTesting == 0)
    }

    @Test("A page that is left while it waits for a write stops waiting")
    func aPageThatIsLeftStopsWaiting() async throws {
        let library = try Library(), pipeline = library.pipeline, writes = pipeline.awaitedWrites
        let write = writes.begin(.documents)
        defer { writes.end(write) }
        let page = Task { try await pipeline.documentCacheCount() }
        try await until("it waits") { writes.waitingForTesting == 1 }
        page.cancel()
        // It has no stop of its own, so it's answered, and whoever asked drops the answer.
        #expect(try await page.value == 6)
        #expect(writes.underWayForTesting == 1 && writes.waitingForTesting == 0)
    }

    // MARK: No answer is older than a write that has ended

    /// Something that ends while a page's question is being answered.
    enum Ending: String, CaseIterable, Sendable {
        case removal, pass, wipe
    }

    @Test("A question that's being answered while a volume is stored or removed is asked again", arguments: Ending.allCases)
    func aQuestionIsAskedAgain(_ ending: Ending) async throws {
        let library = try Library(), pipeline = library.pipeline, hold = Hold(), asked = Counter()
        defer { hold.letGo() }
        let question = Task {
            try await pipeline.beside { index in
                asked.count()
                let volumes = try index.allDocumentKeys().map(\.volumeId)
                // It has read, and hasn't answered.
                hold.hold()
                return Set(volumes)
            }
        }
        await hold.untilHeld()
        switch ending {
        case .removal: try await pipeline.removeVolume("v2")
        case .pass:
            try Data(VolumeWithSources.xml("v4").utf8).write(to: Self.volumes(in: library.folder).appendingPathComponent("v4.xml"))
            try await pipeline.indexVolume("v4")
        case .wipe: try await pipeline.removeAllVolumesFromIndex()
        }
        #expect(hold.isHolding, "the question let go by itself, so nothing ended while it was being answered")
        hold.letGo()
        let expected: Set<String> = switch ending {
        case .removal: ["v1", "v3"]
        case .pass: ["v1", "v2", "v3", "v4"]
        case .wipe: []
        }
        #expect(try await question.value == expected)
        #expect(asked.value == 2)
    }

    /// A pass that stores one short volume after another, and a question that takes longer than any of them.
    @Test("One that is overtaken three times stands in the pipeline's line, where nothing can end meanwhile")
    func afterThreeItStandsInLine() async throws {
        let library = try Library(), pipeline = library.pipeline, asked = Counter()
        let answeredBy = try await pipeline.beside { index in
            asked.count()
            pipeline.awaitedWrites.noteEnd(of: .documents)
            return index.isReadOnly ? "its reader" : "the pipeline"
        }
        #expect(answeredBy == "the pipeline" && asked.value == 4)
    }

    @Test("One that doesn't read what a write has changed isn't asked again")
    func whatItDoesntReadIsNothingToIt() async throws {
        let library = try Library(), pipeline = library.pipeline, asked = Counter()
        try await pipeline.beside(reading: .types) { _ in
            asked.count()
            pipeline.awaitedWrites.noteEnd(of: .notes)
        }
        #expect(asked.value == 1)
        try await pipeline.beside(reading: .types) { _ in
            asked.count()
            if asked.value == 2 { pipeline.awaitedWrites.noteEnd(of: .types) }
        }
        #expect(asked.value == 3)
    }

    /// Whoever keeps answers is told to forget them once a volume is gone. One read before that and given after it was kept: each
    /// chart by year went on counting the volume until the app was opened again.
    @Test("Corpus Analytics keeps no count from before a volume was removed")
    func aKeptCountIsNoOlderThanARemoval() async throws {
        let library = try Library(), pipeline = library.pipeline, hold = Hold()
        defer { hold.letGo() }
        let analytics = CorpusAnalyticsService(fts5Store: library.store, pipeline: pipeline)
        #expect(try await analytics.documentTotalsByYear().values.reduce(0, +) == 4, "the fixture's four dated documents")
        await analytics.invalidateCache()
        // Held as its read ends: its rows are read, and it hasn't answered.
        await (try library.reader()).setStatementTraceForTesting(StatementTraceForTesting { if $0 == "COMMIT" { hold.hold() } })
        let counting = Task { try await analytics.documentTotalsByYear() }
        await hold.untilHeld()
        // As the storage screen does it.
        try await pipeline.removeVolume("v2")
        await analytics.invalidateCache()
        #expect(hold.isHolding, "the count let go by itself, so it was over before the volume was removed")
        hold.letGo()
        _ = try await counting.value
        #expect(try await analytics.documentTotalsByYear().values.reduce(0, +) == 2)
    }

    // MARK: An answer is of one moment

    @Test("A question reads the index as it stood at its first statement, one that begins a read of its own among them")
    func aQuestionReadsOneMoment() async throws {
        let library = try Library(), pipeline = library.pipeline, index = library.index
        let (dates, keys, after) = try await pipeline.beside { reader in
            let count = try reader.documentCacheCount()
            try #require(count == 6)
            // Another connection, so that nothing is counted as having ended.
            try DamagedIndexFile.rows("DELETE FROM document_dates", in: index)
            try DamagedIndexFile.rows("DELETE FROM document_cache WHERE volume_id = 'v2'", in: index)
            let dates = try reader.allDocumentDates().count
            // What a search asks, which begins a read and ends it. The first goes on.
            let keys = try reader.documentKeysMatching(corpusMatch: "berlin", userContentMatch: nil, filters: SearchSQLFilters()).count
            return (dates, keys, try reader.documentCacheCount())
        }
        #expect(dates == 4 && keys == 3 && after == 6, "its statements read \(dates) dates, \(keys) matches and \(after) documents")
        #expect(try await pipeline.documentCacheCount() == 4)
        #expect(try await pipeline.allDocumentDates().isEmpty)
        let reader = try library.reader()
        #expect(await !reader.isInTransactionForTesting())
    }

    // MARK: Without readers, or with ones that can't read

    @Test("A question its reader can't answer is put to the pipeline, and leaves no read open")
    func aReaderThatCantReadIsPassedOver() async throws {
        let library = try Library(), pipeline = library.pipeline
        let damaged = library.folder.appendingPathComponent("damaged.db")
        try DamagedIndexFile.make(from: library.index, at: damaged, ruining: "document_cache", withItsIndexes: true)
        let ruined = try IndexingPipeline(readingLiveIndexAt: damaged, fts5Store: library.store, resources: .none)
        await #expect(throws: IndexingError.self) { try await ruined.documents(forVolume: "v1") }
        #expect(throws: IndexingError.self) { try ruined.isVolumeIndexed("v1") }
        pipeline.pagesReaders.open(forQuestions: ruined, forSmallQuestions: ruined)
        #expect(try await pipeline.documents(forVolume: "v1").count == 3)
        #expect(try pipeline.isVolumeIndexed("v1"))
        #expect(await !ruined.isInTransactionForTesting())
    }

    /// SQLite writes the log back into the file as the last connection to it closes, and one that can only read writes nothing.
    @Test("An index that's let go of has its log written back, though its pages read beside it")
    func theLogIsWrittenBackAtTheEnd() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("pages-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let index = try IndexWithEverything.make(in: folder)
        @Sendable func log() -> Int { (try? FileManager.default.attributesOfItem(atPath: index.path + "-wal")[.size] as? Int) ?? 0 }
        do {
            let pipeline = try IndexingPipeline(fts5Store: try FTS5Store(databaseURL: index), databaseURL: index,
                                                volumesDirectory: Self.volumes(in: folder), resources: .none, defaults: InMemoryIndexingStampStore())
            pipeline.openPagesReaders()
            try await pipeline.updateNoteText(volumeId: "v1", documentId: "d1", bodyText: "The last word")
            #expect(try await pipeline.documentCacheCount() == 6)
            #expect(try pipeline.isVolumeIndexed("v1"))
            #expect(log() > 0, "precondition: the note is in the log")
        }
        try await until("the log is written back") { log() == 0 }
        #expect(try DamagedIndexFile.rows("SELECT note_text FROM document_cache WHERE note_text IS NOT NULL", in: index) == ["The last word"])
    }

    // MARK: A volume that is being stored again

    @Test("A volume that's indexed again keeps its list of sources, what its notes cite and the types its reader corrected, all the while")
    func aVolumeIndexedAgainKeepsWhatItHad() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("pages-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let volumes = Self.volumes(in: folder), index = folder.appendingPathComponent("frus.db"), volume = "frus1961-63v14"
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        try Data(VolumeWithSources.xml(volume).utf8).write(to: volumes.appendingPathComponent("\(volume).xml"))
        let pipeline = try IndexingPipeline(fts5Store: try FTS5Store(databaseURL: index), databaseURL: index, volumesDirectory: volumes,
                                            resources: .none, defaults: InMemoryIndexingStampStore())
        // As an iPhone stores them, a few at a time.
        await pipeline.setTestBatchSize(4)
        try await pipeline.indexVolume(volume)
        try await pipeline.applyClassificationOverrides([
            DocumentClassificationOverrideData(volumeId: volume, documentId: "d2", isEditorialNote: true, parsedIsEditorialNote: false),
            DocumentClassificationOverrideData(volumeId: volume, documentId: "d12", isEditorialNote: true, parsedIsEditorialNote: false),
        ])
        let questions = ["SELECT COUNT(*) FROM volume_sources", "SELECT COUNT(DISTINCT document_id) FROM external_citations",
                         "SELECT SUM(is_editorial_note) FROM document_cache", "SELECT COUNT(*) FROM document_cache"]
        let before = try questions.map { try #require(Int(try DamagedIndexFile.rows($0, in: index).first ?? "")) }
        #expect(before == [VolumeWithSources.sources, VolumeWithSources.documents, 2, VolumeWithSources.documents], "the fixture")
        let seen = try await Onlooker.watching(pipeline, of: index, questions) { try await $0.indexVolume(volume) }
        #expect(seen.count > 100, "it looked \(seen.count) times")
        #expect(Set(seen) == [before],
                "sources, documents that cite a file, corrected types and documents: \(Set(seen).map(\.description).sorted())")
    }

    // MARK: The twins

    /// The file of a kit source, for the tests that read one.
    private static func source(_ file: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent("FRUSCoreKit/Search/\(file)"), encoding: .utf8)
    }

    /// A function's name with its labels, and its parameters with their types and defaults, spaced alike.
    private struct Signature: Hashable, CustomStringConvertible {
        let name: String
        let parameters: String
        let result: String
        var description: String { "\(name) (\(parameters)) → \(result)" }
    }

    /// The signature of each function that `head` opens in `source`.
    private static func signatures(in source: String, opening head: some RegexComponent) -> [Signature] {
        source.matches(of: head).map { match in
            let name = String(source[match.range].split(separator: " ").last!.dropLast())
            var depth = 1, at = match.range.upperBound
            while depth > 0 {
                if source[at] == "(" { depth += 1 } else if source[at] == ")" { depth -= 1 }
                at = source.index(after: at)
            }
            let spaced = { (text: Substring) in text.split(whereSeparator: \.isWhitespace).joined(separator: " ") }
            let parameters = spaced(source[match.range.upperBound..<source.index(before: at)])
            let end = source[at...].firstIndex(of: "{")!
            let result = spaced(source[at..<end]).replacingOccurrences(of: "async ", with: "").replacingOccurrences(of: "throws -> ", with: "")
            // The labels: what stands before each parameter's colon, at no depth of its own.
            var labels: [String] = [], part = "", inner = 0
            for character in parameters + "," {
                if "([<{".contains(character) { inner += 1 } else if ")]>}".contains(character) { inner -= 1 }
                if character == ",", inner == 0 {
                    if let label = part.split(separator: ":").first?.split(separator: " ").first { labels.append("\(label):") }
                    part = ""
                } else { part.append(character) }
            }
            return Signature(name: "\(name)(\(labels.joined()))", parameters: parameters, result: result)
        }
    }

    /// A twin whose default isn't the original's would ask another question of pages, and nothing would say so.
    @Test("Each twin has the name, the arguments, the defaults and the answer of the read it stands for, and is asked above")
    func eachTwinIsTheSameQuestion() throws {
        let twins = Self.signatures(in: try Self.source("IndexingPipeline+Pages.swift"), opening: /\ \ \ \ nonisolated func [A-Za-z]+\(/)
            .filter { $0.name != "openPagesReaders()" }
        let originals = Set(Self.signatures(in: try Self.source("IndexingPipeline.swift"), opening: /\ \ \ \ (public )?func [A-Za-z]+\(/))
        #expect(twins.count == PageQuestion.all.count)
        for twin in twins { #expect(originals.contains(twin), "\(twin)") }
        #expect(Set(twins.map(\.name)) == Set(PageQuestion.all.map(\.testDescription)))
    }
}

// MARK: - VolumeWithSources

/// A volume with a list of sources, whose documents each cite a file in a footnote.
enum VolumeWithSources {
    static let documents = 12
    static let sources = 3

    static func xml(_ volumeId: String) -> String {
        let documents = (1...documents).map { n in """
            <div type="document" xml:id="d\(n)" n="\(n)"><head>\(n). Memorandum of Conversation</head>
              <opener><dateline>Washington, <date when="1961-08-\(n < 10 ? "0" : "")\(n)">August \(n), 1961</date>.</dateline></opener>
              <p>The Secretary spoke of Berlin.<note n="1" xml:id="d\(n)fn1">Not printed. (S/S–OCB files, lot 62 D 430, “Rio Conference”)</note></p></div>
            """ }.joined(separator: "\n")
        return """
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0">
              <teiHeader><fileDesc><titleStmt><title>\(volumeId)</title></titleStmt>
              <publicationStmt><date>1993</date></publicationStmt>
              <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
              <text>
                <front><div type="section" subtype="sources" xml:id="sources"><head>Sources</head><list>
                  <item><hi rend="strong">Central Intelligence Agency</hi><list>
                    <item>Job 79–R01012A (Registry of National Intelligence Estimates)</item>
                    <item>DDO/DDP Files: Job 64–00352R</item></list></item>
                </list></div></front>
                <body><div type="compilation" xml:id="comp1">\(documents)</div></body>
              </text>
            </TEI>
            """
    }
}
