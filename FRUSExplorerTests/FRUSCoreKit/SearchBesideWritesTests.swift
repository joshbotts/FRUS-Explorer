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
// The package builds FTS5Store as a module of its own; Xcode compiles it into the app.
#if canImport(FTS5Store)
import FTS5Store
#endif
// SQLite3 is the system's on Apple platforms; on Linux the web edition supplies CSQLite.
#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

// MARK: - Hold

/// Keeps whatever comes to it waiting, for as long as a test needs something of the pipeline's held half way.
///
/// It lets go by itself after ten seconds, unless it's given another time, so that a search which does wait for what is held comes
/// back, and the test that says it shouldn't can say so.
private final class Hold: @unchecked Sendable {

    private let lock = NSLock()
    private var hasLetGo = false
    private let reached = DispatchSemaphore(value: 0)
    private let go = DispatchSemaphore(value: 0)
    private let limit: TimeInterval

    init(limit: TimeInterval = 10) {
        self.limit = limit
    }

    /// What is held calls this, and waits in it. The second to come isn't held.
    func hold() {
        guard isHolding else { return }
        reached.signal()
        _ = go.wait(timeout: .now() + limit)
        lock.lock()
        hasLetGo = true
        lock.unlock()
    }

    /// Whether nothing has been let go yet.
    var isHolding: Bool {
        lock.lock()
        defer { lock.unlock() }
        return !hasLetGo
    }

    /// Lets go.
    func letGo() {
        lock.lock()
        hasLetGo = true
        lock.unlock()
        go.signal()
    }

    /// Returns once something is held.
    func untilHeld() async {
        await withCheckedContinuation { goOn in
            DispatchQueue.global().async { [reached] in
                reached.wait()
                goOn.resume()
            }
        }
    }
}

/// Something that happened, or didn't, noted on whatever thread it happens on.
private final class Flag: @unchecked Sendable {
    private let lock = NSLock()
    private var raised = false

    /// Notes it.
    func raise() {
        lock.lock()
        raised = true
        lock.unlock()
    }

    /// Whether it happened.
    var isRaised: Bool {
        lock.lock()
        defer { lock.unlock() }
        return raised
    }
}

/// Waits for `condition`, and throws where it hasn't come true in five seconds.
private func until(_ what: String, _ condition: @Sendable () async throws -> Bool) async throws {
    let deadline = ContinuousClock.now + .seconds(5)
    while try await !condition() {
        try #require(ContinuousClock.now < deadline, "never: \(what)")
        try await Task.sleep(for: .milliseconds(5))
    }
}

// MARK: - SearchBesideWritesTests

/// A search reads the index beside the pipeline that writes it (row L199, #2410; `IndexingPipeline.openReader()`,
/// `SearchService(…reader:)`), as the app's does.
///
/// ## What broke
/// The app groups the people in its index after volumes are indexed or removed, and after a reader joins two of them. The pipeline
/// does it in one call, about five seconds long over the whole series, and a search was another call of the same actor. So
/// the first search after indexing stood still until the grouping was over.
///
/// ## What these drive
/// The grouping itself, held half way: it asks its host for the file of people before it writes, and the host here keeps it
/// waiting. With it held, each question the service asks must be answered; one that asks the pipeline, as every one did, isn't.
///
/// The rest is what a second connection could get wrong. The answers must be the ones the pipeline gives, row for row. A note
/// saved before the search must be in it, though its write stands behind the grouping. A question of several statements must
/// read one state of the index. And no statement of a pass may leave a volume's dates, people or sources out while it writes them
/// again, which the actor hid until now.
///
/// Serialized, since a held grouping keeps one of the few threads that Swift's tasks share.
///
/// Version history:
///   1.0 — 2026-12-31 (row L199): initial implementation
///   1.1 — 2026-12-31 (row L195): what a list of citations reads
///   1.2 — 2026-12-31 (row L199): a search is answered while the index is compacted, as the app says since
@Suite("FRUSCoreKit — a search reads beside the pipeline (L199)", .serialized)
struct SearchBesideWritesTests {

    // MARK: The index

    private static let volume = "frus1961-63v14"
    private static let second = "frus1961-63v15"
    /// How many documents each volume has. Each has a date, a source note, and the name of a person in the volume's list.
    private static let documents = 24
    private static let tag = "7C9E6679-7425-40DE-944B-E07FC1F90AE7"

    /// Writes a volume whose documents all say `word`.
    private static func write(_ volumeId: String, saying word: String = "containment", documents count: Int = documents,
                              in volumes: URL) throws {
        let documents = (1...count).map { n in
            let day = n % 28 + 1
            return """
                <div type="document" xml:id="d\(n)" n="\(n)"><head>\(n). Memorandum of Conversation</head>
                  <opener><dateline>Washington, <date when="1961-08-\(day < 10 ? "0" : "")\(day)">August \(day), 1961</date>.</dateline></opener>
                  <note n="1" xml:id="d\(n)fn1" type="source">Source: Department of State, Central Files, 762.00/8–\(n)61. Secret.</note>
                  <p><persName corresp="#p_KHA1">Kissinger</persName> spoke of \(word) in Berlin, \(n).</p></div>
                """
        }.joined(separator: "\n")
        let xml = """
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0">
              <teiHeader><fileDesc><titleStmt><title>\(volumeId)</title></titleStmt>
              <publicationStmt><date>1993</date></publicationStmt>
              <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
              <text>
                <front><div type="section" subtype="index" xml:id="persons"><head>Persons</head><list>
                  <item><persName xml:id="p_KHA1">Kissinger, Henry A.</persName>, Consultant to the President</item>
                  <item><persName xml:id="p_RD1">Rusk, Dean</persName>, Secretary of State</item>
                </list></div></front>
                <body><div type="compilation" xml:id="comp1">\(documents)</div></body>
              </text>
            </TEI>
            """
        try Data(xml.utf8).write(to: volumes.appendingPathComponent("\(volumeId).xml"))
    }

    /// An index of one volume, with its people grouped; its pipeline; and two services over it: one whose searches read beside
    /// the pipeline, as the app's do, and one whose searches ask the pipeline, as the app's did.
    private final class Library {
        let folder: URL
        let volumes: URL
        let index: URL
        let store: FTS5Store
        let pipeline: IndexingPipeline
        let reader: IndexingPipeline
        let beside: SearchService
        let through: SearchService
        /// Holds a grouping made by ``holdAGrouping()``.
        let grouping = Hold()

        init(tracker: IndexingStateTracker? = nil, documents: Int = SearchBesideWritesTests.documents) async throws {
            let volume = SearchBesideWritesTests.volume, grouping = grouping
            let folder = FileManager.default.temporaryDirectory
                .appendingPathComponent("beside-\(UUID().uuidString)", isDirectory: true)
            let volumes = folder.appendingPathComponent("volumes", isDirectory: true)
            let index = folder.appendingPathComponent("frus.db")
            try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
            try SearchBesideWritesTests.write(volume, documents: documents, in: volumes)
            // The people are grouped once by a pipeline of its own, since this one is held at the first grouping it makes.
            let first = try IndexingPipeline(fts5Store: try FTS5Store(databaseURL: index), databaseURL: index,
                                             volumesDirectory: volumes, resources: .none, defaults: InMemoryIndexingStampStore())
            try await first.indexVolume(volume)
            try await first.consolidatePersonRollup()

            let resources = IndexingResources(personAuthority: { grouping.hold(); return nil }, documentSubjects: { nil },
                                              decimalClassLabels: { nil }, brokenRefs: { nil })
            let store = try FTS5Store(databaseURL: index)
            let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: index, volumesDirectory: volumes, resources: resources,
                                                stateTracker: tracker, defaults: InMemoryIndexingStampStore())
            let reader = try #require(pipeline.openReader(), "the index can't be opened a second time")
            // The reader's words, tag and corrected type, each on a document of its own.
            try await pipeline.updateNoteText(volumeId: volume, documentId: "d2", bodyText: "The Zanzibar cable")
            try await pipeline.updateSummaryText(volumeId: volume, documentId: "d3", responseText: "A quixotic plan")
            try await pipeline.updateUserTagIds(volumeId: volume, documentId: "d4", userTagIds: SearchBesideWritesTests.tag)
            try await pipeline.applyClassificationOverrides([DocumentClassificationOverrideData(
                volumeId: volume, documentId: "d5", isEditorialNote: true, parsedIsEditorialNote: false)])

            self.folder = folder
            self.volumes = volumes
            self.index = index
            self.store = store
            self.pipeline = pipeline
            self.reader = reader
            beside = SearchService(fts5Store: store, pipeline: pipeline, reader: reader)
            through = SearchService(fts5Store: store, pipeline: pipeline)
        }

        deinit { try? FileManager.default.removeItem(at: folder) }

        /// Starts a grouping of the index's people, and returns once it's held half way. ``grouping`` lets it go.
        func holdAGrouping() async -> Task<Void, any Error> {
            let task = Task { [pipeline] in try await pipeline.consolidatePersonRollup() }
            await grouping.untilHeld()
            return task
        }

        /// The number `sql` answers with, over a connection of its own.
        func number(_ sql: String) throws -> Int { try #require(Int(try DamagedIndexFile.rows(sql, in: index).first ?? "")) }
    }

    @Test("The fixture has what the tests below are about: a date, a source and a person for each document, and its people grouped")
    func theFixtureHoldsWhatItSays() async throws {
        let library = try await Library()
        for table in ["document_dates", "document_sources", "person_mentions"] {
            #expect(try library.number("SELECT COUNT(DISTINCT document_id) FROM \(table)") == Self.documents, "\(table)")
        }
        #expect(try library.number("SELECT COUNT(*) FROM person_rollup") == 2)
        #expect(library.beside.readsBesideThePipeline && !library.through.readsBesideThePipeline)
    }

    // MARK: A search doesn't wait

    /// One question the service asks the index, and a number that says what it answered.
    struct Question: Sendable, CustomTestStringConvertible {
        let testDescription: String
        let ask: @Sendable (SearchService) async throws -> Int
    }

    private static let words = SearchParameters(keywords: "containment")
    private static let keys = [(volumeId: volume, documentId: "d1"), (volumeId: volume, documentId: "d4")]

    /// Every question it asks, but Collocates', which reads its documents' text by the concordance's.
    static let questions: [Question] = [
        Question(testDescription: "a search") { try await $0.search(parameters: words, limit: 50).count },
        Question(testDescription: "a list's rows") { try await $0.searchRows(parameters: words, limit: 50).count },
        Question(testDescription: "the lines under its rows") {
            try await $0.snippets(for: try await $0.searchRows(parameters: words, limit: 50), parameters: words).count },
        Question(testDescription: "how many it finds") { try await $0.searchCount(parameters: words) },
        Question(testDescription: "every document it finds") { try await $0.matchKeys(parameters: words).count },
        Question(testDescription: "what its filters admit") {
            try await $0.filterKeySet(parameters: SearchParameters(volumeIds: [volume]))?.count ?? -1 },
        Question(testDescription: "its facets") {
            try await $0.resultSetFacets(parameters: words, request: FacetRequest(sections: Set(FacetSection.allCases))).matchCount },
        Question(testDescription: "how many of them have a tag") {
            try await $0.userTagCounts(parameters: words, tagIds: [tag])[tag] ?? -1 },
        Question(testDescription: "the rows of a question's documents") { try await $0.semanticResultRows(forKeys: keys).count },
        Question(testDescription: "its concordance") {
            try await $0.concordance(for: try await $0.searchRows(parameters: words, limit: 50), parameters: words).lines.count },
        Question(testDescription: "a timeline's dates") { try await $0.datesByDocumentKey(keys).count },
        Question(testDescription: "the documents a question finds where words found none") {
            try await $0.candidateRecords(forKeys: keys.map { DocumentKey(volumeId: $0.volumeId, documentId: $0.documentId) }).count },
        Question(testDescription: "what a list of citations says of its documents") {
            try await $0.citedDocuments(keys.map { DocumentKey(volumeId: $0.volumeId, documentId: $0.documentId) }).count },
        Question(testDescription: "a document by its number") { try await $0.document(byNumber: "7", inVolume: volume) == nil ? -1 : 1 },
        Question(testDescription: "a document by its id") { try await $0.document(withId: "d7", inVolume: volume) == nil ? -1 : 1 },
        Question(testDescription: "whether a volume is whole") { try await $0.hasFinishedIndexing(volume) ? 1 : -1 },
    ]

    @Test("While the index's people are being grouped each of the service's questions is answered, and one put to the pipeline isn't")
    func noQuestionWaitsForAGrouping() async throws {
        let library = try await Library()
        let beside = library.beside, through = library.through
        let grouping = await library.holdAGrouping()
        // As every search was: it stands behind the grouping in the actor's line.
        let behind = Task { try await through.searchCount(parameters: Self.words) }
        for question in Self.questions {
            let answer = try await question.ask(beside)
            #expect(library.grouping.isHolding, "\(question.testDescription) waited until the grouping was let go")
            #expect(answer > 0, "\(question.testDescription) finds nothing, so it shows nothing")
        }
        #expect(library.grouping.isHolding, "the grouping let go by itself, so nothing above was asked while it ran")
        library.grouping.letGo()
        #expect(try await behind.value == Self.documents)
        try await grouping.value
    }

    /// *Compact Database* says that you can go on searching while it runs. SQLite writes the smaller index in one statement, and
    /// lets other connections read meanwhile. So what could hold a search up is the pipeline's line, or a wait of the kit's own,
    /// and the compaction is held here as that statement begins.
    @Test("While the index is made smaller each of the service's questions is answered, and one put to the pipeline isn't")
    func noQuestionWaitsForACompaction() async throws {
        let library = try await Library()
        let pipeline = library.pipeline, beside = library.beside, through = library.through, compacting = Hold()
        await pipeline.setStatementTraceForTesting(StatementTraceForTesting { if $0 == "VACUUM" { compacting.hold() } })
        let compaction = Task { try await pipeline.vacuumIndex() }
        await compacting.untilHeld()
        // As every search was: it stands behind the compaction in the actor's line.
        let behind = Task { try await through.searchCount(parameters: Self.words) }
        for question in Self.questions {
            let answer = try await question.ask(beside)
            #expect(compacting.isHolding, "\(question.testDescription) waited until the compaction was let go")
            #expect(answer > 0, "\(question.testDescription) finds nothing, so it shows nothing")
        }
        #expect(compacting.isHolding, "the compaction let go by itself, so nothing above was asked while it ran")
        compacting.letGo()
        #expect(try await behind.value == Self.documents)
        #expect(try await compaction.value, "the log wasn't written back")
        await pipeline.setStatementTraceForTesting(nil)
    }

    /// Read from the source, so that the next question is asked as these are: one put to the pipeline by name would wait again.
    @Test("The service puts no question to the pipeline by itself")
    func everyQuestionGoesTheSameWay() throws {
        let folder = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSCoreKit/Search")
        for file in ["SearchService.swift", "SearchService+Collocation.swift"] {
            let lines = try String(contentsOf: folder.appendingPathComponent(file), encoding: .utf8).components(separatedBy: "\n")
            let code = lines.map { line in line.range(of: "//").map { String(line[..<$0.lowerBound]) } ?? line }
            #expect(code.contains { $0.contains("asking {") }, "\(file) asks nothing, so this reads the wrong file")
            let direct = code.enumerated().filter { _, line in
                line.contains("pipeline.") && !line.contains("pipeline.resources") && !line.contains("pipeline.awaitedWrites")
            }.map { "\($0.offset + 1): \($0.element.trimmingCharacters(in: .whitespaces))" }
            #expect(direct.isEmpty, "\(file) asks the pipeline itself, and so waits for whatever it's doing: \(direct)")
        }
    }

    // MARK: The same answers

    /// Searches of each kind: words, a phrase that stands across a heading, an exact word, a person, a date, the reader's own
    /// words, a tag, a type, filters alone, and words that nothing holds.
    private static let searches: [SearchParameters] = [
        words,
        SearchParameters(keywords: "\"conversation washington\" OR berlin"),
        SearchParameters(keywords: "=containment -nothing"),
        SearchParameters(keywords: "containment", personRollupId: 1),
        SearchParameters(personRollupId: 1),
        SearchParameters(keywords: "berlin", dateRange: DateRange(earliest: "1961-08-10", latest: "1961-08-13")),
        SearchParameters(keywords: "Zanzibar"),
        SearchParameters(keywords: "quixotic OR berlin"),
        SearchParameters(keywords: "berlin", userTagIds: [tag]),
        SearchParameters(keywords: "berlin", documentTypeFilter: .editorialNotesOnly),
        SearchParameters(keywords: "nowhere"),
    ]

    /// What a service answers to one search.
    private struct Answer: Equatable {
        /// Each row, with its score to the last bit, its date, its marks and its lines.
        var rows: [String]
        var count: Int
        /// Its whole match, in no order of its own.
        var keys: Set<String>
        /// What its filters let it look in, which a chart of it counts (row L194): every document, where it has none.
        var allowed: Set<String>
        var facets: ResultSetFacets
        var tags: [String: Int]
    }

    /// What a service answers to each of ``searches``.
    private func answers(_ service: SearchService) async throws -> [Answer] {
        var answers: [Answer] = []
        for parameters in Self.searches {
            let rows = try await service.search(parameters: parameters, limit: 100).map {
                "\($0.id) \(String($0.bm25Score.bitPattern, radix: 16)) \($0.dateISO ?? "-") \($0.isEditorialNote) \($0.userTagIds) \($0.snippet)"
            }
            answers.append(Answer(
                rows: rows, count: try await service.searchCount(parameters: parameters),
                keys: Set(try await service.matchKeys(parameters: parameters)),
                allowed: Set(try await service.documentKeysAllowed(by: parameters)),
                facets: try await service.resultSetFacets(parameters: parameters,
                                                          request: FacetRequest(sections: Set(FacetSection.allCases))),
                tags: try await service.userTagCounts(parameters: parameters, tagIds: [Self.tag])))
        }
        return answers
    }

    @Test("Beside the pipeline a search answers as the pipeline does: rows, scores, count, facets and tags")
    func theAnswersAreTheSame() async throws {
        let library = try await Library()
        let beside = try await answers(library.beside), through = try await answers(library.through)
        for (index, pair) in zip(beside, through).enumerated() {
            #expect(pair.0 == pair.1, "\(Self.searches[index])")
        }
        #expect(try await library.beside.searchCount(parameters: Self.searches[6]) == 1, "the fixture's note isn't found")
        #expect(try await library.beside.searchCount(parameters: Self.searches[9]) == 1, "the fixture's corrected type isn't found")
    }

    @Test("It goes on answering as the pipeline does, whatever is done to the index, and is never opened again")
    func theReaderFollowsTheIndex() async throws {
        let library = try await Library()
        let pipeline = library.pipeline, volumes = library.volumes
        let steps: [(name: String, finds: Int, step: () async throws -> Void)] = [
            ("a volume is indexed", 2 * Self.documents, {
                try Self.write(Self.second, in: volumes)
                try await pipeline.indexVolume(Self.second)
            }),
            ("a volume is updated", Self.documents, {
                try Self.write(Self.volume, saying: "rollback", in: volumes)
                try await pipeline.indexVolume(Self.volume)
            }),
            ("a volume is removed", 0, { try await pipeline.removeVolume(Self.second) }),
            // The log can be written back only where no connection is in the middle of reading.
            ("the file is made smaller", 0, {
                let isWrittenBack = try await pipeline.vacuumIndex()
                #expect(isWrittenBack, "the reader is still reading")
            }),
            ("the index is emptied", 0, { try await pipeline.removeAllVolumesFromIndex() }),
            ("and filled again", 2 * Self.documents, {
                try Self.write(Self.volume, in: volumes)
                try await pipeline.indexAllVolumes()
            }),
        ]
        for (name, finds, step) in steps {
            try await step()
            #expect(try await library.beside.searchCount(parameters: Self.words) == finds, "after \(name)")
            let beside = try await answers(library.beside), through = try await answers(library.through)
            #expect(beside == through, "after \(name)")
        }
    }

    /// Rebuild From Scratch over an index that is damaged inside writes a new one over it, page by page (L173).
    @Test("It reads the new index that is written over a damaged one", arguments: ["document_cache", "frus_documents_data", "document_dates"])
    func theReaderFollowsANewIndexOverADamagedOne(ruined table: String) async throws {
        let library = try await Library()
        let damaged = library.folder.appendingPathComponent("damaged.db")
        try DamagedIndexFile.make(from: library.index, at: damaged, ruining: table)
        let store = try FTS5Store(databaseURL: damaged)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: damaged, volumesDirectory: library.volumes,
                                            resources: .none, defaults: InMemoryIndexingStampStore())
        let reader: IndexingPipeline = try #require(pipeline.openReader())
        let service = SearchService(fts5Store: store, pipeline: pipeline, reader: reader)
        // Read before the wipe, so that the connection holds pages of the old index.
        _ = try? await service.search(parameters: Self.words, limit: 50)
        try await pipeline.removeAllVolumesFromIndex()
        #expect(try await service.searchCount(parameters: Self.words) == 0)
        try await pipeline.indexAllVolumes()
        #expect(try await service.search(parameters: Self.words, limit: 50).count == Self.documents)
        #expect(try await service.searchCount(parameters: Self.searches[5]) == 4, "its dates are the new index's")
    }

    // MARK: What the reader has just written

    /// Something a reader writes, and the search that looks for it.
    enum OwnWrite: String, CaseIterable, Sendable {
        case note, summary, tag, type

        /// The document it's written on.
        var documentId: String { "d1\(Self.allCases.firstIndex(of: self)!)" }

        /// Writes it, as the app does.
        func write(to pipeline: IndexingPipeline, isReplay: Bool = false) async throws {
            let volume = SearchBesideWritesTests.volume
            switch self {
            case .note: try await pipeline.updateNoteText(volumeId: volume, documentId: documentId, bodyText: "Ask about Samarkand", isReplay: isReplay)
            case .summary: try await pipeline.updateSummaryText(volumeId: volume, documentId: documentId, responseText: "Samarkand, in short", isReplay: isReplay)
            case .tag: try await pipeline.updateUserTagIds(volumeId: volume, documentId: documentId, userTagIds: "5B0D7B9C-0000-4000-8000-000000000001", isReplay: isReplay)
            case .type: try await pipeline.applyClassificationOverrides([DocumentClassificationOverrideData(
                volumeId: volume, documentId: documentId, isEditorialNote: true, parsedIsEditorialNote: false)], isReplay: isReplay)
            }
        }

        /// The search that finds the document by it, and by nothing else.
        var search: SearchParameters {
            switch self {
            case .note, .summary: SearchParameters(keywords: "Samarkand")
            case .tag: SearchParameters(keywords: "berlin", userTagIds: ["5B0D7B9C-0000-4000-8000-000000000001"])
            case .type: SearchParameters(keywords: "berlin", dateRange: DateRange(earliest: "1961-08-12", latest: "1961-08-20"),
                                         documentTypeFilter: .editorialNotesOnly)
            }
        }
    }

    @Test("A search sent after a note, a summary, a tag or a type was saved finds it, though a grouping stands before its write",
          arguments: OwnWrite.allCases)
    func whatWasJustWrittenIsFound(_ kind: OwnWrite) async throws {
        let library = try await Library()
        let pipeline = library.pipeline, beside = library.beside
        #expect(try await beside.searchCount(parameters: kind.search) == 0, "precondition: it isn't there yet")
        let grouping = await library.holdAGrouping()
        let write = Task { try await kind.write(to: pipeline) }
        try await until("the write is asked for") { pipeline.awaitedWrites.underWayForTesting == 1 }
        let search = Task { try await beside.search(parameters: kind.search, limit: 50).map(\.documentId) }
        try await until("the search waits for it") { pipeline.awaitedWrites.waitingForTesting == 1 }
        #expect(library.grouping.isHolding, "the grouping let go by itself, so the write never stood behind it")
        library.grouping.letGo()
        #expect(try await search.value == [kind.documentId])
        try await write.value
        try await grouping.value
        #expect(pipeline.awaitedWrites.underWayForTesting == 0 && pipeline.awaitedWrites.waitingForTesting == 0,
                "a write or a search is left counted")
    }

    @Test("A search sent after a volume was removed lists nothing of it, though a grouping stands before the removal")
    func whatWasJustRemovedIsNotFound() async throws {
        let library = try await Library()
        let pipeline = library.pipeline, beside = library.beside
        let grouping = await library.holdAGrouping()
        let removal = Task { try await pipeline.removeVolume(Self.volume) }
        try await until("the removal is asked for") { pipeline.awaitedWrites.underWayForTesting == 1 }
        let search = Task { try await beside.search(parameters: Self.words, limit: 50).count }
        try await until("the search waits for it") { pipeline.awaitedWrites.waitingForTesting == 1 }
        #expect(library.grouping.isHolding, "the grouping let go by itself, so the removal never stood behind it")
        library.grouping.letGo()
        #expect(try await search.value == 0)
        try await removal.value
        try await grouping.value
        #expect(pipeline.awaitedWrites.underWayForTesting == 0)
    }

    @Test("What a launch writes again holds no search up, whatever stands before it", arguments: OwnWrite.allCases)
    func aReplayHoldsNoSearchUp(_ kind: OwnWrite) async throws {
        let library = try await Library()
        let pipeline = library.pipeline
        let grouping = await library.holdAGrouping()
        let replay = Task { try await kind.write(to: pipeline, isReplay: true) }
        try await Task.sleep(for: .milliseconds(100))
        #expect(pipeline.awaitedWrites.underWayForTesting == 0)
        #expect(try await library.beside.searchCount(parameters: Self.words) == Self.documents)
        #expect(library.grouping.isHolding, "the search waited until the grouping was let go")
        library.grouping.letGo()
        try await replay.value
        try await grouping.value
        #expect(try await library.beside.searchCount(parameters: kind.search) == 1, "and it was written all the same")
    }

    @Test("A search waits for the writes before it and for none after, one that fails among them")
    func aSearchWaitsForWhatCameBeforeIt() async throws {
        let writes = AwaitedWrites()
        // Nothing under way: it doesn't wait.
        await writes.wait()
        let before = writes.begin(), alsoBefore = writes.begin()
        let search = Task { await writes.wait() }
        try await until("it waits") { writes.waitingForTesting == 1 }
        let after = writes.begin()
        writes.end(alsoBefore)
        #expect(writes.waitingForTesting == 1, "one of the two before it is still under way")
        writes.end(before)
        await search.value
        #expect(writes.underWayForTesting == 1, "the one after it is still under way")
        writes.end(after)

        let library = try await Library()
        _ = try? await library.pipeline.updateNoteText(volumeId: "nowhere", documentId: "d1", bodyText: "Lost")
        #expect(library.pipeline.awaitedWrites.underWayForTesting == 0, "a write that changes nothing is over too")
    }

    /// The text index is empty from the moment it's made to the end of this, so a search that didn't wait would find nothing.
    @Test("A search sent while the text index is made again waits for it, as it always did")
    func aSearchWaitsForTheTextIndex() async throws {
        let library = try await Library()
        let pipeline = library.pipeline, beside = library.beside
        try DamagedIndexFile.rows("INSERT INTO frus_documents(frus_documents) VALUES('delete-all')", in: library.index)
        #expect(try await beside.searchCount(parameters: Self.words) == 0, "precondition: the text index is empty")
        let hold = Hold()
        await pipeline.setStatementTraceForTesting(StatementTraceForTesting { if $0.contains("VALUES('rebuild')") { hold.hold() } })
        let rebuild = Task { try await pipeline.rebuildSearchIndexFromCache() }
        await hold.untilHeld()
        let search = Task { try await beside.searchCount(parameters: Self.words) }
        try await until("the search waits for it") { pipeline.awaitedWrites.waitingForTesting == 1 }
        hold.letGo()
        #expect(try await search.value == Self.documents)
        try await rebuild.value
        await pipeline.setStatementTraceForTesting(nil)
    }

    /// The wipe empties one table after another, the dates before the documents.
    @Test("A search sent while the index is emptied waits until it is, as it always did, and lists no document without its date")
    func aSearchWaitsForAWipe() async throws {
        let library = try await Library()
        let pipeline = library.pipeline, beside = library.beside, wiping = Hold()
        // For a person and with no words, since the text index is emptied first and would find nothing.
        let person = try library.number("SELECT rollup_id FROM person_rollup_member WHERE ref = 'p_KHA1'")
        let named = SearchParameters(personRollupId: person)
        func dates() async throws -> [String] {
            try await beside.search(parameters: named, limit: 50).map { $0.dateISO ?? "no date" }
        }
        let before = try await dates()
        #expect(before.count == Self.documents && !before.contains("no date"), "precondition: \(before)")
        await pipeline.setStatementTraceForTesting(StatementTraceForTesting {
            if $0 == "DELETE FROM document_cache" { wiping.hold() }
        })
        let wipe = Task { try await pipeline.removeAllVolumesFromIndex() }
        await wiping.untilHeld()
        #expect(try library.number("SELECT COUNT(*) FROM document_cache") == Self.documents
                && library.number("SELECT COUNT(*) FROM document_dates") == 0, "it isn't held between the two")
        let search = Task { try await dates() }
        try await until("the search waits for it") { pipeline.awaitedWrites.waitingForTesting == 1 }
        wiping.letGo()
        #expect(try await search.value.isEmpty)
        try await wipe.value
        await pipeline.setStatementTraceForTesting(nil)
    }

    /// The index numbers a subject by its place in the app's list of them, so with another list the old numbers mean other subjects.
    @Test("A search sent while the documents' subjects are numbered again waits for them, as it always did")
    func aSearchWaitsForTheSubjectsOfANewList() async throws {
        let library = try await Library()
        let pipeline = library.pipeline, beside = library.beside, writing = Hold()
        let rows: @Sendable (String) -> [(documentId: String, buckets: [Int], subjects: [Int])] = { _ in
            (1...Self.documents).map { (documentId: "d\($0)", buckets: [1], subjects: [2]) }
        }
        let subject = SearchParameters(keywords: "containment", subjectBucket: 1)
        try await pipeline.applyDocumentSubjects(rows: rows, digest: "the old list", volumeIds: [Self.volume])
        #expect(try await beside.searchCount(parameters: subject) == Self.documents, "precondition: it finds them by their subject")
        #expect(pipeline.awaitedWrites.underWayForTesting == 0)
        await pipeline.setStatementTraceForTesting(StatementTraceForTesting {
            if $0.contains("INTO document_subjects (") { writing.hold() }
        })
        let write = Task { try await pipeline.applyDocumentSubjects(rows: rows, digest: "the new list", volumeIds: [Self.volume]) }
        await writing.untilHeld()
        #expect(try library.number("SELECT COUNT(*) FROM document_subjects") == 0, "the old rows are still there")
        let search = Task { try await beside.searchCount(parameters: subject) }
        try await until("the search waits for it") { pipeline.awaitedWrites.waitingForTesting == 1 }
        writing.letGo()
        #expect(try await search.value == Self.documents)
        #expect(try await write.value == 1)
        await pipeline.setStatementTraceForTesting(nil)
    }

    /// A volume's own subjects are written at the end of its pass, by the list the index has. No search waits for those.
    @Test("The subjects of a volume that's indexed again come as its old ones go, and hold no search up")
    func aVolumesSubjectsAreNeverMissing() async throws {
        let library = try await Library()
        let pipeline = library.pipeline
        let rows: @Sendable (String) -> [(documentId: String, buckets: [Int], subjects: [Int])] = { _ in
            (1...Self.documents).map { (documentId: "d\($0)", buckets: [1], subjects: [2]) }
        }
        try await pipeline.applyDocumentSubjects(rows: rows, digest: "the list", volumeIds: [Self.volume])
        try DamagedIndexFile.rows("DELETE FROM document_subject_volumes", in: library.index)
        let seen = try await watching(library, ["document_subjects", "document_subject_refs"].map { "SELECT COUNT(*) FROM \($0)" }) {
            let populated = try await $0.applyDocumentSubjects(rows: rows, digest: "the list", volumeIds: [Self.volume])
            #expect(populated == 1 && $0.awaitedWrites.underWayForTesting == 0)
        }
        #expect(Set(seen) == [[Self.documents, Self.documents]], "\(Set(seen).map(\.description).sorted())")
    }

    /// What empties the write-ahead log.
    enum Emptying: String, CaseIterable, CustomTestStringConvertible {
        case pass = "a pass that has left it long"
        case reset = "a reset, which promises that what it deleted leaves the file"

        var testDescription: String { rawValue }
    }

    /// SQLite can't empty the log while something reads what is in it, and behind one search after another nothing would ever let
    /// it. So the next search waits, for as long as the one being answered takes.
    @Test("The log is emptied though a search is reading, and the next search waits until it is", arguments: Emptying.allCases)
    func theLogIsEmptiedThoughASearchReads(_ emptying: Emptying) async throws {
        let library = try await Library()
        let pipeline = library.pipeline, beside = library.beside, reading = Hold(limit: 40)
        func log() throws -> Int {
            try #require(try FileManager.default.attributesOfItem(atPath: library.index.path + "-wal")[.size] as? Int)
        }
        try await pipeline.indexVolume(Self.volume)
        #expect(try log() > 0, "precondition: a short log is left as it is")

        await pipeline.setLogLimitForTesting(bytes: 0, patience: 10_000)
        // Held between a search's first statement, by which it has begun to read, and its second.
        await library.reader.setSearchStatementTestHook { if $0 == .prepared { reading.hold() } }
        let search = Task { try await beside.search(parameters: Self.words, limit: 50).count }
        await reading.untilHeld()
        let work = Task { () async throws -> Bool in
            guard emptying == .pass else { return try await pipeline.vacuumIndex() }
            try await pipeline.indexVolume(Self.volume)
            return true
        }
        try await until("it comes to empty the log") { pipeline.awaitedWrites.underWayForTesting == 1 }
        let next = Task { try await beside.searchCount(parameters: Self.words) }
        try await until("the next search waits") { pipeline.awaitedWrites.waitingForTesting == 1 }
        // A search can take longer than the five seconds that SQLite is given to wait where nothing reads beside the pipeline.
        if emptying == .reset { try await Task.sleep(for: .milliseconds(5_500)) }
        let during = try log()
        #expect(reading.isHolding && during > 0, "the log was emptied under the search that reads it")
        reading.letGo()
        #expect(try await search.value == Self.documents)
        #expect(try await work.value, "what was deleted is still in the file")
        #expect(try log() == 0, "the log is as long as it was")
        #expect(try await next.value == Self.documents)
        #expect(pipeline.awaitedWrites.underWayForTesting == 0 && pipeline.awaitedWrites.waitingForTesting == 0)
    }

    // MARK: A search that is left

    @Test("A search that is cancelled while it waits for a write stops waiting")
    func aCancelledSearchStopsWaiting() async throws {
        let library = try await Library()
        let pipeline = library.pipeline, beside = library.beside
        let grouping = await library.holdAGrouping()
        let write = Task { try await OwnWrite.note.write(to: pipeline) }
        try await until("the write is asked for") { pipeline.awaitedWrites.underWayForTesting == 1 }
        let search = Task { try await beside.searchCount(parameters: Self.words) }
        try await until("the search waits for it") { pipeline.awaitedWrites.waitingForTesting == 1 }
        search.cancel()
        await #expect(throws: CancellationError.self) { try await search.value }
        #expect(library.grouping.isHolding, "it waited until the grouping was let go")
        #expect(pipeline.awaitedWrites.underWayForTesting == 1 && pipeline.awaitedWrites.waitingForTesting == 0)
        library.grouping.letGo()
        try await write.value
        try await grouping.value

        // And one whose task is cancelled before it comes to wait.
        let writes = AwaitedWrites(), wentOn = Flag()
        _ = writes.begin()
        Task {
            withUnsafeCurrentTask { $0?.cancel() }
            await writes.wait()
            wentOn.raise()
        }
        try await until("it goes on without waiting") { wentOn.isRaised }
    }

    /// A search's own statements stop where their task is cancelled. Nothing else does: the facets are counted all the same, and the
    /// panel drops them. Had the wait thrown, the panel would say that its count had failed.
    @Test("A question whose task is cancelled ends beside the pipeline as it does when the pipeline answers it", arguments: questions)
    func aQuestionThatIsLeftEndsAsItDid(_ question: Question) async throws {
        let library = try await Library()
        func ending(_ service: SearchService) async -> String {
            await Task { () async -> String in
                withUnsafeCurrentTask { $0?.cancel() }
                do { return "\(try await question.ask(service))" } catch { return "\(error)" }
            }.value
        }
        let beside = await ending(library.beside), through = await ending(library.through)
        #expect(beside == through)
    }

    @Test("A search that is cancelled while its statement runs stops there, and leaves the connection as it was")
    func aCancelledStatementStops() async throws {
        // As many documents as `SearchCancellationTests` has, so that the statement is long enough for SQLite to ask whether to
        // go on with it.
        let library = try await Library(documents: 400)
        let beside = library.beside, ranToItsEnd = Flag()
        await library.reader.setSearchStatementTestHook { moment in
            switch moment {
            case .prepared: withUnsafeCurrentTask { $0?.cancel() }
            case .ranToItsEnd: ranToItsEnd.raise()
            }
        }
        let search = Task { try await beside.search(parameters: Self.words, limit: 100).count }
        await #expect(throws: CancellationError.self) { try await search.value }
        #expect(!ranToItsEnd.isRaised, "the statement ran to its end")
        await library.reader.setSearchStatementTestHook(nil)
        #expect(await !library.reader.isInTransactionForTesting(), "its read is still open")
        #expect(try await beside.search(parameters: Self.words, limit: 100).count == 100)
    }

    // MARK: One state of the index

    @Test("A question reads the index as it stood at its first statement, and the next one reads what was written since")
    func aQuestionReadsOneState() async throws {
        let library = try await Library()
        let index = library.index
        // Between a search's first statement, which asks whether a note holds its words, and the one that lists its rows.
        await library.reader.setSearchStatementTestHook { moment in
            guard moment == .prepared else { return }
            _ = try? DamagedIndexFile.rows("UPDATE document_dates SET date_iso = '1999-01-01'", in: index)
        }
        let words = SearchParameters(keywords: "containment OR zanzibar")
        let during = try await library.beside.search(parameters: words, limit: 50).compactMap(\.dateISO)
        await library.reader.setSearchStatementTestHook(nil)
        #expect(during.count == Self.documents && !during.contains("1999-01-01"), "its rows are of two states: \(during)")
        #expect(try await library.beside.search(parameters: words, limit: 50).allSatisfy { $0.dateISO == "1999-01-01" })
    }

    @Test("A facet panel's statements read one state, though a volume goes between two of them")
    func aFacetPanelReadsOneState() async throws {
        let library = try await Library()
        let index = library.index
        let request = FacetRequest(sections: Set(FacetSection.allCases))
        let before = try await library.beside.resultSetFacets(parameters: Self.words, request: request)
        #expect(!before.years.isEmpty)
        let taken = Flag()
        await library.reader.setStatementTraceForTesting(StatementTraceForTesting { statement in
            // After the match has been gathered, and before anything is counted of it.
            guard statement.contains("substr(dd.date_iso, 1, 4) AS k"), !taken.isRaised else { return }
            taken.raise()
            _ = try? DamagedIndexFile.rows("DELETE FROM document_dates", in: index)
        })
        let during = try await library.beside.resultSetFacets(parameters: Self.words, request: request)
        await library.reader.setStatementTraceForTesting(nil)
        #expect(taken.isRaised, "the dates were never taken out, so this shows nothing")
        #expect(during == before)
        #expect(try await library.beside.resultSetFacets(parameters: Self.words, request: request).years.isEmpty)
    }

    /// Row L195: a document's date and its title are two statements.
    @Test("A list of citations has each document's date and title of one moment, though its volume is stored again between the two")
    func aListOfCitationsReadsOneState() async throws {
        let library = try await Library()
        let index = library.index, asked = Self.keys.map { DocumentKey(volumeId: $0.volumeId, documentId: $0.documentId) }
        let before = try await library.beside.citedDocuments(asked)
        #expect(before.count == asked.count && before.values.allSatisfy { $0.firstDay != nil })
        let stored = Flag()
        await library.reader.setStatementTraceForTesting(StatementTraceForTesting { statement in
            // After the dates have been read, and before the rows are.
            guard statement.contains("SELECT volume_id, document_id, header, dateline"), !stored.isRaised else { return }
            stored.raise()
            _ = try? DamagedIndexFile.rows("UPDATE document_cache SET header = 'Stored again'", in: index)
        })
        let during = try await library.beside.citedDocuments(asked)
        await library.reader.setStatementTraceForTesting(nil)
        #expect(stored.isRaised, "nothing was stored between the two, so this shows nothing")
        #expect(during == before)
        #expect(try await library.beside.citedDocuments(asked).values.allSatisfy { $0.header == "Stored again" })
    }

    @Test("No question leaves a read open, one that fails among them", arguments: questions)
    func nothingIsLeftOpen(_ question: Question) async throws {
        let library = try await Library()
        _ = try await question.ask(library.beside)
        #expect(await !library.reader.isInTransactionForTesting())
        // A statement SQLite can't run, after the read has begun.
        await #expect(throws: IndexingError.self) {
            try await library.reader.searchDocuments(corpusMatch: "\"unfinished", userContentMatch: "words", filters: SearchSQLFilters(),
                                                     limit: 5, offset: 0)
        }
        #expect(await !library.reader.isInTransactionForTesting())
        _ = try await question.ask(library.beside)
    }

    // MARK: Without a reader, or with one that can't read

    #if canImport(Darwin)
    /// On a Mac and in the simulator, where a test runs as someone a file can be closed to. A container's root can open any.
    @Test("Where the index can't be opened a second time there is no reader, and searches ask the pipeline")
    func withoutAReaderThePipelineAnswers() async throws {
        let library = try await Library()
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: library.index.path)
        let reader = library.pipeline.openReader()
        #expect(reader == nil)
        let service = SearchService(fts5Store: library.store, pipeline: library.pipeline, reader: reader)
        #expect(!service.readsBesideThePipeline)
        #expect(try await service.searchCount(parameters: Self.words) == Self.documents)
    }
    #endif

    @Test("A question the reader can't answer is put to the pipeline, and one the index can't answer fails as it did")
    func aReaderThatCantReadIsPassedOver() async throws {
        let library = try await Library()
        let damaged = library.folder.appendingPathComponent("damaged.db")
        try DamagedIndexFile.make(from: library.index, at: damaged, ruining: "document_cache", withItsIndexes: true)
        let ruined = try IndexingPipeline(readingIndexAt: damaged, fts5Store: library.store, resources: .none)
        let alone = SearchService(fts5Store: library.store, pipeline: ruined)
        await #expect(throws: IndexingError.self) { try await alone.search(parameters: Self.words, limit: 50) }
        let service = SearchService(fts5Store: library.store, pipeline: library.pipeline, reader: ruined)
        #expect(try await service.search(parameters: Self.words, limit: 50).count == Self.documents)
        let nowhere = SearchService(fts5Store: library.store, pipeline: ruined, reader: ruined)
        await #expect(throws: IndexingError.self) { try await nowhere.search(parameters: Self.words, limit: 50) }
    }

    @Test("The reader refuses every write, and knows of a volume that was cut short")
    func theReaderWritesNothing() async throws {
        let tracker = IndexingStateTracker(store: InMemoryIndexingStampStore())
        let library = try await Library(tracker: tracker)
        library.grouping.letGo()
        let reader = library.reader
        await #expect(throws: IndexingError.self) { try await reader.indexVolume(Self.volume) }
        await #expect(throws: IndexingError.self) { try await reader.consolidatePersonRollup() }
        await #expect(throws: IndexingError.self) { try await OwnWrite.note.write(to: reader) }
        #expect(try await library.beside.searchCount(parameters: Self.words) == Self.documents)

        await tracker.markCompleted(volumeId: Self.volume)
        #expect(try await library.beside.hasFinishedIndexing(Self.volume))
        await tracker.markStarted(volumeId: Self.volume)
        #expect(try await !library.beside.hasFinishedIndexing(Self.volume), "the sentinel names it, and the reader wasn't told")
    }

    // MARK: A volume that is being written

    /// What another connection finds of a volume in the tables a search reads, looked at as each of the pipeline's statements
    /// begins: what every statement before it had committed.
    private final class Onlooker: @unchecked Sendable {
        private var db: OpaquePointer?
        private let questions: [String]
        /// What it found, each time it looked. Written on the pipeline's thread, and read once that's done.
        private(set) var seen: [[Int]] = []

        init(_ index: URL, _ questions: [String]) throws {
            self.questions = questions
            try #require(sqlite3_open_v2(index.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK)
        }

        deinit { sqlite3_close(db) }

        /// Looks.
        func look() {
            seen.append(questions.map { sql in
                var statement: OpaquePointer?
                defer { sqlite3_finalize(statement) }
                guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK, sqlite3_step(statement) == SQLITE_ROW else { return -1 }
                return Int(sqlite3_column_int64(statement, 0))
            })
        }
    }

    /// How many of the volume's documents a search finds, and finds by a date, by a person and by its source.
    private static let whatASearchReads = ["document_cache", "document_dates", "person_mentions", "document_sources"]
        .map { "SELECT COUNT(DISTINCT document_id) FROM \($0) WHERE volume_id = '\(volume)'" }

    /// Has `work` done with an onlooker at each statement, and gives what it saw.
    private func watching(_ library: Library, _ questions: [String], _ work: (IndexingPipeline) async throws -> Void) async throws -> [[Int]] {
        let onlooker = try Onlooker(library.index, questions)
        await library.pipeline.setStatementTraceForTesting(StatementTraceForTesting { _ in onlooker.look() })
        try await work(library.pipeline)
        await library.pipeline.setStatementTraceForTesting(nil)
        return onlooker.seen
    }

    @Test("A volume that is indexed again never loses its documents, their dates, people or sources to a search meanwhile")
    func aVolumeIndexedAgainStaysWhole() async throws {
        let library = try await Library()
        let seen = try await watching(library, Self.whatASearchReads) { try await $0.indexVolume(Self.volume) }
        #expect(seen.count > 100, "it looked \(seen.count) times")
        let whole = Array(repeating: Self.documents, count: 4)
        #expect(Set(seen) == [whole], "documents, dates, people and sources, of \(Self.documents): \(Set(seen).map(\.description).sorted())")
    }

    @Test("A volume that is removed goes at once")
    func aRemovedVolumeGoesWhole() async throws {
        let library = try await Library()
        let seen = try await watching(library, Self.whatASearchReads) {
            try await $0.removeVolume(Self.volume)
            _ = try $0.isVolumeIndexed(Self.volume)
        }
        #expect(Set(seen) == [Array(repeating: Self.documents, count: 4), [0, 0, 0, 0]],
                "documents, dates, people and sources: \(Set(seen).map(\.description).sorted())")
    }
}
