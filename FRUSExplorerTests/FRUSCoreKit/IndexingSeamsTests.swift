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
#if canImport(UIKit)
import UIKit
#endif
#endif
// SQLite3 is the system's on Apple platforms; on Linux the web edition supplies CSQLite.
#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif
// The package builds FTS5Store as a module of its own; Xcode compiles it into the app.
#if canImport(FTS5Store)
import FTS5Store
#endif

// MARK: - IndexingSeamsTests

/// What the pipeline is given by its host (`IndexingSeams.swift`): the stamp store, the data files,
/// the donor, what the reader has written, and the passes after indexing.
///
/// Version history:
///   1.0 — FRUSCoreKit, part 2: initial implementation
///   1.1 — #1604: the pipeline the app builds is given the Spotlight donor
///   1.2 — 2026-11-12 (FRUS Explorer Light, S23d's follow-up): a host reads the subject index the
///          providers decoded once
///   1.3 — 2026-12-22 (L173, decision 1165): a pass puts back what the host's reader wrote
///   1.4 — 2026-12-22 (L173, answer 799): a pipeline that is not made holds nothing of its index
@Suite("FRUSCoreKit — the indexer's seams")
struct IndexingSeamsTests {

    /// A pipeline over a new database in `dir`, with no data files, its own in-memory stamps, `donor`
    /// and `userContent`, built through the kit's initialiser, which both compilers have.
    private func makePipeline(dir: URL, donor: (any IndexedDocumentDonor)? = nil,
                              userContent: (any DocumentUserContentSource)? = nil) throws -> IndexingPipeline {
        let database = dir.appendingPathComponent("seams.sqlite")
        let volumes = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        return try IndexingPipeline(fts5Store: try FTS5Store(databaseURL: database), databaseURL: database,
                                    volumesDirectory: volumes, resources: .none,
                                    defaults: InMemoryIndexingStampStore(), donor: donor,
                                    userContent: userContent)
    }

    /// A temporary directory for `body`, removed after it.
    private func withTempDir<T>(_ body: (URL) async throws -> T) async throws -> T {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSSeams-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        return try await body(dir)
    }

    /// Writes a volume of `count` documents, `d1` to `d<count>`, to the pipeline's volumes folder.
    private func writeVolume(_ volumeId: String, documents count: Int, in dir: URL) throws {
        let documents = (1...count).map { n in
            "<div type=\"document\" xml:id=\"d\(n)\" n=\"\(n)\"><head>\(n). Telegram</head><p>Text \(n).</p></div>"
        }.joined(separator: "\n")
        let xml = """
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0">
              <teiHeader><fileDesc><titleStmt><title>\(volumeId)</title></titleStmt>
              <publicationStmt><date>1970</date></publicationStmt>
              <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
              <text><body><div type="compilation" xml:id="comp1">\(documents)</div></body></text>
            </TEI>
            """
        try Data(xml.utf8).write(to: dir.appendingPathComponent("volumes/\(volumeId).xml"))
    }

    /// A host may make a new index in place of one that would not open. A connection the failed pipeline left open would
    /// keep the old file, and the room it takes, until the host quit.
    @Test("A pipeline that can't be made closes its connection to the index")
    func aPipelineThatIsNotMadeClosesItsConnection() async throws {
        try await withTempDir { dir in
            let database = dir.appendingPathComponent("damaged.sqlite")
            /// The first value `question` gives after `statements`, on a connection of its own, or what SQLite says is wrong.
            func answer(to question: String, after statements: String = "") -> String {
                var handle: OpaquePointer?
                var statement: OpaquePointer?
                defer { sqlite3_finalize(statement); sqlite3_close(handle) }
                guard sqlite3_open(database.path, &handle) == SQLITE_OK,
                      sqlite3_exec(handle, statements, nil, nil, nil) == SQLITE_OK,
                      sqlite3_prepare_v2(handle, question, -1, &statement, nil) == SQLITE_OK,
                      sqlite3_step(statement) == SQLITE_ROW, let text = sqlite3_column_text(statement, 0) else {
                    return String(cString: sqlite3_errmsg(handle))
                }
                return String(cString: text)
            }
            // A view under a table's name stands in for the damage: SQLite takes it for the table until the pipeline
            // asks for an index on it, which a view can't have.
            #expect(answer(to: "SELECT name FROM sqlite_master", after: """
                PRAGMA journal_mode = WAL; CREATE VIEW cross_references AS SELECT 1 AS source_volume_id
                """) == "cross_references")
            let stopped = #expect(throws: IndexingError.self) {
                try IndexingPipeline(fts5Store: try FTS5Store(databaseURL: dir.appendingPathComponent("other.sqlite")),
                                     databaseURL: database, volumesDirectory: dir, resources: .none,
                                     defaults: InMemoryIndexingStampStore())
            }
            guard case .sqliteError(let code, _)? = stopped, code == SQLITE_ERROR else {
                Issue.record("precondition: the pipeline stops at its schema, and it stopped at \(String(describing: stopped))")
                return
            }
            // A file leaves write-ahead logging only for the one connection that is open to it.
            #expect(answer(to: "PRAGMA journal_mode = DELETE") == "delete", "the failed pipeline is still connected to its index")
        }
    }

    @Test("The in-memory stamp store answers as UserDefaults does for the values the pipeline stores")
    func inMemoryStampsAnswerAsUserDefaults() {
        let store = InMemoryIndexingStampStore()
        #expect(store.integer(forKey: "absent") == 0)
        #expect(store.string(forKey: "absent") == nil)
        #expect(store.data(forKey: "absent") == nil)
        store.set(65, forKey: "version")
        #expect(store.integer(forKey: "version") == 65)
        #expect(store.string(forKey: "version") == "65")
        store.set("2026-09-09", forKey: "applied")
        #expect(store.string(forKey: "applied") == "2026-09-09")
        #expect(store.integer(forKey: "applied") == 0)
        store.set("12", forKey: "numeric")
        #expect(store.integer(forKey: "numeric") == 12)
        store.set(Data([1, 2]), forKey: "data")
        #expect(store.data(forKey: "data") == Data([1, 2]))
        store.set(nil, forKey: "version")
        #expect(store.integer(forKey: "version") == 0)
        store.removeObject(forKey: "applied")
        #expect(store.string(forKey: "applied") == nil)
    }

    @Test("A folder that lacks one of the five index files is refused, and each lacking file is named")
    func loadingRefusesAnIncompleteFolder() async throws {
        try await withTempDir { dir in
            try Data("{}".utf8).write(to: dir.appendingPathComponent("broken-refs-index.json"))
            // A18b: the cited-page map is the fifth, since an index built without it keeps every
            // page of another volume on the volume.
            #expect(throws: IndexingResources.LoadError.missing(
                directory: dir.path,
                names: ["person-authority-index", "document-subject-index", "decimal-class-labels",
                        "cited-page-map"])) {
                try IndexingResources.loading(fromDirectory: dir)
            }
        }
    }

    @Test("A data file is decoded once, on first use, and one that will not decode answers nil")
    func aResourceIsDecodedOnceOnFirstUse() async throws {
        try await withTempDir { dir in
            let url = dir.appendingPathComponent("broken-refs-index.json")
            try Data("not json".utf8).write(to: url)
            let resource = LazyResource<BrokenRefsIndex>(dir, "broken-refs-index")
            #expect(resource.value() == nil)
            // Replacing the file with a valid one does not matter after the first use: the answer
            // is kept. A new resource over the same file decodes it.
            try Data(#"{"schemaVersion": 1, "generated": "2026-10-04", "totalBroken": 0, "fullDetail": false, "records": []}"#.utf8)
                .write(to: url)
            #expect(resource.value() == nil)
            #expect(LazyResource<BrokenRefsIndex>(dir, "broken-refs-index").value()?.generated == "2026-10-04")
        }
    }

    /// A host reads the document subject index through `documentSubjects`, public since FRUS Explorer
    /// Light's S23d follow-up, so that its Related Documents and the kit's search share one decode of
    /// the 6 MB file, as the app's `DocumentSubjectStore.shared` serves both. The provider that
    /// `loading(fromDirectory:)` makes decodes the file on first use and keeps what it decoded.
    @Test("The subject index a host reads from loading(fromDirectory:) is the one decode search reads: asked again with its file gone, the provider answers the same index")
    func aHostReadsTheSubjectIndexsOneDecode() async throws {
        try await withTempDir { dir in
            let bundled = URL(fileURLWithPath: #filePath)
                .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
                .appendingPathComponent("FRUSExplorer/Resources/document-subject-index.json")
            let copy = dir.appendingPathComponent("document-subject-index.json")
            try FileManager.default.copyItem(at: bundled, to: copy)
            // The other four need only be there: nothing here asks for them.
            for name in IndexingResources.indexResourceNames where name != "document-subject-index" {
                try Data("{}".utf8).write(to: dir.appendingPathComponent("\(name).json"))
            }
            let resources = try IndexingResources.loading(fromDirectory: dir)
            let first = try #require(resources.documentSubjects(), "the bundled subject index did not decode")
            try FileManager.default.removeItem(at: copy)
            let second = try #require(resources.documentSubjects(), "the provider read the file again, and it was gone")
            #expect(second.generated == first.generated)
            #expect(second.bucketVocabulary.digest == first.bucketVocabulary.digest)
            #expect(IndexingPipeline.documentSubjectsStamp(for: second) == IndexingPipeline.documentSubjectsStamp(for: first))
            // A new provider over the folder refuses it now.
            #expect(throws: IndexingResources.LoadError.self) { try IndexingResources.loading(fromDirectory: dir) }
        }
    }

    @Test("runPostIndexPasses reports a rebuilt rollup, and calls back only then")
    func postIndexPassesReportTheRollup() async throws {
        try await withTempDir { dir in
            let pipeline = try makePipeline(dir: dir)
            let calls = CallCount()
            // A new stamp store holds no rollup version, so the first run rebuilds.
            #expect(await pipeline.runPostIndexPasses { await calls.increment() } == true)
            #expect(await calls.value == 1)
            // Nothing changed since, so the second run rebuilds nothing and does not call back.
            #expect(await pipeline.runPostIndexPasses { await calls.increment() } == false)
            #expect(await calls.value == 1)
        }
    }

    /// Row L176. The app's lists of people say that people are still being gathered until this call. A grouping that was
    /// current, or that failed, owes it to them as well.
    @Test("runPostIndexPasses says when the people's pass is over, whether or not it rebuilt them, and after a rebuild is published")
    func postIndexPassesSayWhenThePeoplesIsOver() async throws {
        try await withTempDir { dir in
            let pipeline = try makePipeline(dir: dir)
            let calls = CallLog()
            #expect(await pipeline.runPostIndexPasses(afterRollupRebuild: { await calls.add("rebuilt") },
                                                      afterRollup: { await calls.add("over") }))
            #expect(await calls.names == ["rebuilt", "over"])
            #expect(await pipeline.runPostIndexPasses(afterRollupRebuild: { await calls.add("rebuilt") },
                                                      afterRollup: { await calls.add("over") }) == false)
            #expect(await calls.names == ["rebuilt", "over", "over"])
        }
    }

    /// Row L176. An app that's quit in the middle of a download launches with such an index.
    @Test("An index with a volume's people stored and none of them grouped says so, until they are")
    func peopleNotGroupedYet() async throws {
        try await withTempDir { dir in
            let pipeline = try makePipeline(dir: dir)
            #expect(await !pipeline.hasUngroupedPeople(), "an empty index has no one to group")
            try Data("""
                <?xml version="1.0" encoding="UTF-8"?>
                <TEI xmlns="http://www.tei-c.org/ns/1.0">
                  <teiHeader><fileDesc><titleStmt><title>People</title></titleStmt><publicationStmt><date>1970</date></publicationStmt>
                  <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
                  <text>
                    <front><div type="section" subtype="index" xml:id="persons"><head>Persons</head>
                      <list><item><persName xml:id="p_NRM1">Nixon, Richard M.</persName>, President of the United States</item></list></div></front>
                    <body><div type="document" xml:id="d1" n="1"><head>1. Letter</head>
                      <p><persName corresp="#p_NRM1">Nixon</persName> wrote.</p></div></body>
                  </text>
                </TEI>
                """.utf8).write(to: dir.appendingPathComponent("volumes/frus1970vpeople.xml"))
            try await pipeline.indexVolume("frus1970vpeople")
            #expect(await pipeline.hasUngroupedPeople())
            #expect(try await pipeline.consolidatePersonRollupIfNeeded())
            #expect(await !pipeline.hasUngroupedPeople())
        }
    }

    @Test("The indexed documents are read for a donor page by page, in rowid order")
    func donatedDocumentsPageThroughTheCache() async throws {
        try await withTempDir { dir in
            let pipeline = try makePipeline(dir: dir)
            try writeVolume("frus1970v01", documents: 3, in: dir)
            try await pipeline.indexVolume("frus1970v01")
            let first = try await pipeline.donatedDocuments(afterRowId: 0, limit: 2)
            #expect(first.documents.map(\.documentId) == ["d1", "d2"])
            #expect(first.documents.allSatisfy { $0.volumeId == "frus1970v01" })
            let second = try await pipeline.donatedDocuments(afterRowId: first.lastRowId, limit: 2)
            #expect(second.documents.map(\.documentId) == ["d3"])
            let third = try await pipeline.donatedDocuments(afterRowId: second.lastRowId, limit: 2)
            #expect(third.documents.isEmpty)
            #expect(third.lastRowId == second.lastRowId)
        }
    }

    @Test("A donor is offered a volume's documents when it is indexed, and asked to withdraw them when it is removed")
    func aDonorHearsOfEachVolume() async throws {
        try await withTempDir { dir in
            let donor = RecordingDonor()
            let pipeline = try makePipeline(dir: dir, donor: donor)
            try writeVolume("frus1970v02", documents: 2, in: dir)
            try await pipeline.indexVolume("frus1970v02")
            #expect(donor.donated == ["frus1970v02": ["d1", "d2"]])
            try await pipeline.removeVolume("frus1970v02")
            #expect(await donor.withdrawn() == ["frus1970v02"])
        }
    }

    /// A pass writes a volume's rows from its file, and the words and tags the index carries for Search
    /// are the host's, so the pipeline asks for them as it finishes each volume, whichever way the volume
    /// is stored. What the host leaves out is not cleared: one volume says nothing of whether the host's
    /// store has all loaded.
    @Test("A pass puts back what the reader wrote about each volume it stores, and clears nothing the host leaves out")
    func aPassPutsBackWhatTheReaderWrote() async throws {
        try await withTempDir { dir in
            let host = StubUserContent()
            let pipeline = try makePipeline(dir: dir, userContent: host)
            let search = SearchService(
                fts5Store: try FTS5Store(databaseURL: dir.appendingPathComponent("seams.sqlite")), pipeline: pipeline)
            func found(_ word: String) async throws -> [String] {
                let parameters = SearchParameters(keywords: word, includeDocumentText: false)
                return try await search.search(parameters: parameters, limit: 10).map { "\($0.volumeId)/\($0.documentId)" }
            }
            func tags() throws -> [String] {
                try pipeline.documentsWithUserTagIds().map { "\($0.volumeId)/\($0.documentId): \($0.userTagIds)" }
            }
            for volumeId in ["frus1970v03", "frus1970v04"] { try writeVolume(volumeId, documents: 2, in: dir) }
            host.hold([
                // A document the file does not have: the volume's others are written all the same.
                DocumentUserContent(documentId: "d9", noteText: "lugubrious", summaryText: nil, userTagIds: nil),
                DocumentUserContent(documentId: "d1", noteText: "quixotic", summaryText: nil, userTagIds: "A B"),
                DocumentUserContent(documentId: "d2", noteText: nil, summaryText: "obstreperous", userTagIds: nil),
            ], for: "frus1970v03")

            // One volume by itself, then the whole library over an empty index: the two store paths.
            try await pipeline.indexVolume("frus1970v03")
            #expect(host.asked == ["frus1970v03"])
            for path in ["a volume indexed by itself", "a pass over the library"] {
                #expect(try await found("quixotic") == ["frus1970v03/d1"], "\(path) left Search without the note")
                #expect(try await found("obstreperous") == ["frus1970v03/d2"], "\(path) left Search without the summary")
                #expect(try tags() == ["frus1970v03/d1: A B"], "\(path) left the index without the tags")
                #expect(try await found("lugubrious").isEmpty)
                guard host.asked.count == 1 else { break }
                try await pipeline.removeAllVolumesFromIndex()
                #expect(try await found("quixotic").isEmpty, "precondition: the wipe took the reader's words")
                try await pipeline.indexAllVolumes()
                #expect(host.asked.sorted() == ["frus1970v03", "frus1970v03", "frus1970v04"],
                        "a pass asks once for each volume it stores")
            }

            // The host has nothing to say of the volume now, and what the rows hold stays.
            host.hold([], for: "frus1970v03")
            try await pipeline.indexVolume("frus1970v03")
            #expect(try await found("quixotic") == ["frus1970v03/d1"], "a pass over one volume cleared a note")
            #expect(try tags() == ["frus1970v03/d1: A B"], "a pass over one volume cleared a document's tags")
        }
    }

    #if !SWIFT_PACKAGE // UIKit's notification name and the app's bundled stores are the app's
    #if canImport(UIKit)
    @Test("The memory-warning observer listens for UIKit's notification by its name")
    func memoryWarningNameIsUIKits() {
        #expect(UIApplication.didReceiveMemoryWarningNotification.rawValue
                == "UIApplicationDidReceiveMemoryWarningNotification")
    }
    #endif

    @Test("The app's data files reach the pipeline through its existing stores")
    func bundledResourcesAreTheAppsStores() {
        let resources = IndexingResources.bundled
        #expect(resources.personAuthority()?.generated == PersonAuthorityIndexStore.shared?.generated)
        #expect(resources.personAuthority() != nil)
        #expect(resources.documentSubjects()?.bucketVocabulary.digest
                == DocumentSubjectStore.shared?.bucketVocabulary.digest)
        #expect(resources.documentSubjects() != nil)
        #expect((resources.decimalClassLabels() != nil) == (DecimalClassLabelStore.shared != nil))
        #expect(resources.brokenRefs()?.generated == BrokenRefsIndexStore.shared?.generated)
        #expect(resources.brokenRefs() != nil)
    }

    /// The app builds its one pipeline through the initialiser in `IndexingPipeline+App.swift`
    /// (`FRUSExplorerApp`'s boot passes no `resources:`, which the kit's own initialiser requires).
    /// That initialiser is where the Spotlight donor is passed, and the kit's `donor:` defaults to
    /// `nil`: dropping the argument there compiles, indexes as before, and donates nothing to
    /// Spotlight for any reader. `aDonorHearsOfEachVolume` covers what a pipeline does with the
    /// donor it has; this covers that the app's has one. The stamps go to a suite of the test's
    /// own, removed after it.
    @Test("The pipeline the app builds is given the Spotlight donor (#1604)")
    func theAppsPipelineHasTheSpotlightDonor() async throws {
        try await withTempDir { dir in
            let database = dir.appendingPathComponent("seams.sqlite")
            let volumes = dir.appendingPathComponent("volumes")
            try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
            let suite = "frus.test.\(UUID().uuidString)"
            let defaults = try #require(UserDefaults(suiteName: suite))
            defer { defaults.removePersistentDomain(forName: suite) }
            let pipeline = try IndexingPipeline(fts5Store: try FTS5Store(databaseURL: database),
                                                databaseURL: database, volumesDirectory: volumes,
                                                defaults: defaults)
            #expect(pipeline.donor is SpotlightDonor,
                    "the app's pipeline was built with \(String(describing: pipeline.donor)) for a donor")
            // The same call hands it the app's data files, by the same argument list.
            #expect(pipeline.resources.personAuthority() != nil)
        }
    }

    /// The donor reaches Spotlight everywhere but a unit test's host, which is this suite's. There
    /// every removal through a pipeline the app's initialiser built waited on the simulator's
    /// Spotlight daemon, which on CI's runner first answered 7 to 86 minutes after the host launched
    /// (2026-11-27). A UI test's app is launched without `XCTestConfigurationFilePath`, so it donates.
    @Test("The Spotlight donor reaches Spotlight in the app, and not in a unit test's host")
    func theSpotlightDonorStaysOffSpotlightInATestHost() {
        #expect(SpotlightDonor.reachesSpotlight([:]), "the app a reader launches")
        #expect(SpotlightDonor.reachesSpotlight(["FRUS_UI_TEST_MODE": "1"]), "a UI test's app")
        #expect(!SpotlightDonor.reachesSpotlight(["XCTestConfigurationFilePath": "/tmp/run.xctestconfiguration"]))
        #expect(!SpotlightDonor.reachesSpotlight(ProcessInfo.processInfo.environment),
                "this suite runs in a unit test's host, whose pipelines must not wait on Spotlight")
    }
    #endif
}

/// The calls made, in order.
private actor CallLog {
    private(set) var names: [String] = []
    func add(_ name: String) { names.append(name) }
}

/// Counts the calls of a callback across actors.
private actor CallCount {
    /// The calls so far.
    private(set) var value = 0
    /// Records a call.
    func increment() { value += 1 }
}

/// A host's store of what its reader wrote, which records the volumes it is asked for.
private final class StubUserContent: DocumentUserContentSource, @unchecked Sendable {
    /// Guards the two records.
    private let lock = NSLock()
    /// What the reader wrote, by volume.
    private var written: [String: [DocumentUserContent]] = [:]
    /// The volumes asked for, in order.
    private var requests: [String] = []

    /// The volumes asked for so far, in order.
    var asked: [String] { lock.withLock { requests } }

    /// Replaces what the reader wrote about the documents of `volumeId`.
    func hold(_ documents: [DocumentUserContent], for volumeId: String) {
        lock.withLock { written[volumeId] = documents }
    }

    func userContent(inVolume volumeId: String) -> [DocumentUserContent] {
        lock.withLock {
            requests.append(volumeId)
            return written[volumeId] ?? []
        }
    }
}

/// Records what the pipeline offers and withdraws.
private final class RecordingDonor: IndexedDocumentDonor, @unchecked Sendable {
    /// Guards the two records.
    private let lock = NSLock()
    /// The document ids offered, by volume.
    private var offered: [String: [String]] = [:]
    /// The volumes withdrawn, in order.
    private var removed: [String] = []

    /// The document ids offered so far, by volume.
    var donated: [String: [String]] {
        lock.lock()
        defer { lock.unlock() }
        return offered
    }

    /// The volumes withdrawn so far.
    func withdrawn() async -> [String] {
        lock.withLock { removed }
    }

    func donate(volumeId: String, documents: [DonatedDocument]) {
        lock.lock()
        defer { lock.unlock() }
        offered[volumeId, default: []] += documents.map(\.documentId)
    }

    func withdraw(volumeId: String) async {
        lock.withLock { removed.append(volumeId) }
    }
}

// MARK: - WrittenCorrectionsTests

/// The list of the corrected types an index was given (`IndexingPipeline.writtenCorrections`; L197, #2375), which a host
/// compares with what its reader's store holds. What the app does with it is `CorrectionUndoneElsewhereTests`'.
///
/// Version history:
///   1.0 — L197 (#2375): initial implementation
@Suite("FRUSCoreKit — the corrections an index was given")
struct WrittenCorrectionsTests {

    /// A stamp store that counts what is written to it.
    private final class CountingStamps: IndexingStampStore, @unchecked Sendable {
        private let kept = InMemoryIndexingStampStore()
        private(set) var writes = 0
        func integer(forKey defaultName: String) -> Int { kept.integer(forKey: defaultName) }
        func string(forKey defaultName: String) -> String? { kept.string(forKey: defaultName) }
        func data(forKey defaultName: String) -> Data? { kept.data(forKey: defaultName) }
        func set(_ value: Any?, forKey defaultName: String) {
            if defaultName == IndexingPipeline.writtenCorrectionsKey { writes += 1 }
            kept.set(value, forKey: defaultName)
        }
        func removeObject(forKey defaultName: String) { kept.removeObject(forKey: defaultName) }
    }

    private static func correction(_ documentId: String, isNote: Bool = true) -> DocumentClassificationOverrideData {
        DocumentClassificationOverrideData(volumeId: "frus-a", documentId: documentId, isEditorialNote: isNote,
                                           parsedIsEditorialNote: !isNote)
    }

    /// Runs `body` with a way to open one index again and again, as launches do, over the same stamps.
    private func withIndex(_ body: (_ open: () throws -> IndexingPipeline, _ stamps: CountingStamps) async throws -> Void) async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("FRUSWritten-\(UUID().uuidString)", isDirectory: true)
        let volumes = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let xml = """
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0">
              <teiHeader><fileDesc><titleStmt><title>A</title></titleStmt><publicationStmt><date>1970</date></publicationStmt>
              <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
              <text><body><div type="compilation" xml:id="comp1">
                <div type="document" xml:id="d1" n="1"><head>1. Telegram</head><p>One.</p></div>
                <div type="document" xml:id="d2" n="2"><head>2. Letter</head><p>Two.</p></div>
              </div></body></text>
            </TEI>
            """
        try Data(xml.utf8).write(to: volumes.appendingPathComponent("frus-a.xml"))
        let database = dir.appendingPathComponent("written.sqlite"), stamps = CountingStamps()
        try await body({
            try IndexingPipeline(fts5Store: try FTS5Store(databaseURL: database), databaseURL: database,
                                 volumesDirectory: volumes, resources: .none, defaults: stamps)
        }, stamps)
    }

    @Test("The list lasts from one launch to the next, and a document leaves it only when its type is put back")
    func theListOutlivesTheLaunch() async throws {
        try await withIndex { open, _ in
            let first = try open()
            try await first.indexVolume("frus-a")
            try await first.applyClassificationOverrides([Self.correction("d1"), Self.correction("d2")])
            #expect(await first.writtenCorrections == [Self.correction("d1"), Self.correction("d2")])

            // The next launch's store holds one of the two.
            let second = try open()
            try await second.applyClassificationOverrides([Self.correction("d2")])
            #expect(await second.classificationOverrides == [Self.correction("d2")])
            #expect(await second.writtenCorrections == [Self.correction("d1"), Self.correction("d2")])
            #expect(try await second.effectiveIsEditorialNote(volumeId: "frus-a", documentId: "d1") == true)

            try await second.applyClassificationOverrides([Self.correction("d1", isNote: false)], volumeId: "frus-a")
            #expect(try await second.effectiveIsEditorialNote(volumeId: "frus-a", documentId: "d1") == false)
            #expect(await second.writtenCorrections == [Self.correction("d2")])
            #expect(try await open().writtenCorrections == [Self.correction("d2")])
        }
    }

    /// Every launch gives the index the whole set again.
    @Test("The same corrections given again store nothing")
    func givenAgainStoresNothing() async throws {
        try await withIndex { open, stamps in
            let pipeline = try open()
            try await pipeline.applyClassificationOverrides([Self.correction("d1")])
            #expect(stamps.writes == 1)
            try await pipeline.applyClassificationOverrides([Self.correction("d1")])
            try await pipeline.applyClassificationOverrides([])
            #expect(stamps.writes == 1)
            #expect(await pipeline.writtenCorrections == [Self.correction("d1")], "an empty set takes nothing back")
        }
    }

    /// A reset empties the index and its list, and the reader's store can keep its corrections; a volume that comes back in
    /// the same session takes them from its own pass.
    @Test("A volume's pass lists the corrections it puts back")
    func aPassListsWhatItPutsBack() async throws {
        try await withIndex { open, _ in
            let pipeline = try open()
            try await pipeline.applyClassificationOverrides([Self.correction("d1")])
            await pipeline.forgetWrittenCorrections()
            #expect(await pipeline.writtenCorrections.isEmpty)
            try await pipeline.indexVolume("frus-a")
            #expect(try await pipeline.effectiveIsEditorialNote(volumeId: "frus-a", documentId: "d1") == true)
            #expect(await pipeline.writtenCorrections == [Self.correction("d1")])
        }
    }
}
