// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
import SQLite3
import SwiftData
import notify
@testable import FRUSExplorer

// MARK: - UITestVolumeSeederTests

/// The seeding harness the UI suites stand on (#1301 round 2).
///
/// ## Why a harness gets its own tests
/// `contentChanged` is the signal `FRUSExplorerApp` re-indexes a changed fixture on, and it cost
/// #1301 a full red/green cycle to discover it was needed: the volumes directory **and the search
/// index** both survive between simulator runs, and `BrowserViewModel.loadVolumeStructure` prefers
/// the `volume_structures` row persisted at index time over parsing the file. So a warm simulator
/// served the OLD structure from a NEW fixture, and the iPhone control failed at "The nested
/// chapter row is absent from the compilation's Sections list" — for a reason it was not about.
///
/// Nothing pinned it. A mutation sweep replaced the comparison with `false` and every suite in
/// both targets stayed green, because the harm is invisible *within* a run: the run that breaks is
/// the next one, on a machine where the fixture last changed. That is the shape of bug that comes
/// back weeks later as a mystery UI failure, so it is pinned here.
///
/// ## The volume id is a parameter for exactly this reason
/// `seedIfRequested(in:)` reads `FRUS_UI_TEST_SEED_VOLUME` from the process environment, and a
/// Swift Testing run cannot set its own environment. ``UITestVolumeSeeder/seed(volumeId:in:)`` is
/// the same function with that one lookup lifted out — the launch-gated wrapper keeps the
/// environment read, and the part with the logic in it takes an argument.
///
/// ## What round 3 added: the decisions the app makes FROM these signals
/// `contentChanged` was pinned three ways and its only consumer was not, and the cold seam's two
/// boot stand-downs were two independent `if`s of which only one is observable from a UI run. Both
/// are values now — `UITestBrowseSeams.SeedPreparation.plan(cold:contentChanged:)` and
/// `UITestBrowseSeams.bootIndexingStandDown(coldVolumeRequested:)` — with one assertion per input,
/// so deleting an arm is a unit failure rather than an environment-dependent UI one.
///
/// Version history:
///   1.0 — #1301 round 2: initial implementation
///   1.1 — #1301 round 3: the seeded-fixture preparation plan and the two boot stand-downs
///   1.2 — 2026-10-11: `BrowseSeamSignalTests`, for the signal two Browse seams now wait for
///   1.3 — R6a (F4): `BrowseSeamSignalTests` reads All Notes' two signals, which
///          `AllNotesFollowsOtherDevicesTests` sends, and the key that arms them
///   1.4 — row L175: `UITestVisitSeederTests`, for the Archives Visit that `ArchivesVisitPlanTests` opens
@Suite("The UI-test fixture seeder reports whether it changed anything")
struct UITestVolumeSeederTests {

    private static let volumeId = "frus1961-63v06"

    /// A temp volumes directory. Callers remove it.
    private func makeVolumesDirectory() throws -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("frus-seeder-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    @Test("Seeding over an older fixture reports the change, and writes the new bytes")
    func seedingOverAnOlderFixtureReportsTheChange() throws {
        let dir = try makeVolumesDirectory()
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = dir.appendingPathComponent("\(Self.volumeId).xml")
        // The shape the fixture had before #1301 added its nested branch: enough to stand in for
        // "a previous revision left a file here and the index describes THAT file".
        try """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>
          <div type="compilation" xml:id="uitestcomp"><head>UI Test Compilation</head></div>
        </body></text></TEI>
        """.write(to: url, atomically: true, encoding: .utf8)

        let result = try #require(UITestVolumeSeeder.seed(volumeId: Self.volumeId, in: dir))

        #expect(result.volumeId == Self.volumeId)
        #expect(result.contentChanged, """
            A fixture whose bytes changed must say so. `FRUSExplorerApp` re-indexes that one \
            volume on this signal, and without it the app goes on serving the persisted \
            `volume_structures` row for the file it just overwrote.
            """)
        #expect(try String(contentsOf: url, encoding: .utf8)
                    == UITestVolumeSeeder.fixtureXML(volumeId: Self.volumeId),
                "and the new fixture is what is on disk")
    }

    @Test("Seeding the same fixture twice reports no change the second time, and rewrites it anyway")
    func seedingTwiceReportsNoChangeButStillWrites() throws {
        let dir = try makeVolumesDirectory()
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = dir.appendingPathComponent("\(Self.volumeId).xml")

        _ = UITestVolumeSeeder.seed(volumeId: Self.volumeId, in: dir)
        let second = try #require(UITestVolumeSeeder.seed(volumeId: Self.volumeId, in: dir))

        #expect(second.contentChanged == false, """
            An unchanged fixture must NOT claim a change: every warm launch would then re-index \
            the volume, which is work nobody asked for on every run of every UI suite.
            """)
        #expect(try String(contentsOf: url, encoding: .utf8)
                    == UITestVolumeSeeder.fixtureXML(volumeId: Self.volumeId), """
            The write is unconditional either way — the comparison decides what is REPORTED, not \
            whether the file is refreshed.
            """)
    }

    @Test("A fixture that was not there at all counts as changed")
    func anAbsentFixtureCountsAsChanged() throws {
        let dir = try makeVolumesDirectory()
        defer { try? FileManager.default.removeItem(at: dir) }

        let result = try #require(UITestVolumeSeeder.seed(volumeId: Self.volumeId, in: dir))

        #expect(result.contentChanged, """
            An absent file is "changed", and that is deliberate rather than incidental: on a \
            simulator that has never seen this fixture there is nothing indexed to describe it, \
            and the re-index this reports is what makes the FIRST run of a suite behave like \
            every later one.
            """)
    }

    // MARK: - What the app DOES with those signals (#1301 round 3)

    @Test("The seeded fixture's preparation plan, over all four inputs")
    func seedPreparationPlansEveryCombination() {
        #expect(UITestBrowseSeams.SeedPreparation.plan(cold: false, contentChanged: true)
                == .reindex, """
            THE BRANCH ROUND 2 LEFT UNPINNED, and the one that cost #1301 a full red/green cycle. \
            `contentChanged` is pinned three ways above and its only consumer was not: deleting \
            `else if seeded.contentChanged { try await pipeline.indexVolume(…) }` left 31 tests in \
            four suites and every UI suite green, because the run it breaks is the NEXT one, on a \
            machine where the fixture last changed.
            """)
        #expect(UITestBrowseSeams.SeedPreparation.plan(cold: false, contentChanged: false)
                == .none, "an unchanged fixture on a warm run needs nothing")
        #expect(UITestBrowseSeams.SeedPreparation.plan(cold: true, contentChanged: false)
                == .unindex, "and a cold run strips the index rows the seam exists to remove")
        #expect(UITestBrowseSeams.SeedPreparation.plan(cold: true, contentChanged: true)
                == .unindex, """
            COLD WINS OVER CHANGED, and the order is the whole content of this case: a fixture \
            whose bytes changed on a cold run must NOT be re-indexed, because the cold seam's \
            purpose is a volume with no index rows and `requireIndexNow` turns a volume that has \
            them into a failure.
            """)
    }

    @Test("Both boot indexing passes stand down together, or neither does")
    func bothBootPassesStandDownForAColdRun() throws {
        let armed = try #require(UITestBrowseSeams.bootIndexingStandDown(coldVolumeRequested: true),
                                 "an armed cold seam must answer for both passes")
        #expect(armed.dateReindexNeeded == false, """
            THE ARM NO UI RUN CAN SEE. `FRUSExplorerApp` runs two boot passes that each index every \
            downloaded volume they find, and both must stand down or the cold seam's \
            `removeVolume(_:)` is undone before Browse can be walked. They are NOT equally \
            observable: on a simulator that has run this suite before, a date-index version is \
            recorded, `needsDateReindex` is already false, and deleting this arm leaves the cold \
            UI test PASSING (measured: 1 test, 0 failures, 21.5 s, Index Now included) while \
            deleting the other fails it at :262 in 39.2 s. Which half is pinned depended on the \
            machine's history until this assertion existed.
            """)
        #expect(armed.reconcileUnindexedDownloads == false,
                "and the reconcile pass beside it, which is the half a UI run does catch")
        #expect(UITestBrowseSeams.bootIndexingStandDown(coldVolumeRequested: false) == nil, """
            And with the seam unarmed boot decides for itself — `nil` rather than `(true, true)`, \
            because this is not a policy about indexing, only a stand-down while a test needs one \
            volume left alone.
            """)
    }
}

// MARK: - UITestStorageRowsSeederTests

/// The five side-loaded rows `VolumeRemovalTests` stands on (#1356, #1357), and their removal on
/// every launch that did not ask for them.
///
/// The removal arm is the one that matters and the one no UI run can see: three suites launch with
/// `-frus.filterDownloadedOnly YES` counting on exactly one downloaded volume, and a sweep that
/// silently stopped working would leave five more files on every simulator that ever ran the
/// removal suite, each listed under Browse's `sideloaded` group.
///
/// The index half is driven against a real pipeline: the table of what to do
/// (`storageRowIndexPlanCoversEveryInput`) says nothing about whether the dispatch that reads it
/// does it.
///
/// Version history:
///   1.0 — #1356/#1357: initial implementation
///   1.1 — #1356 review, round 1: the index dispatch against a real pipeline; the removal hold
struct UITestStorageRowsSeederTests {

    /// A temp volumes directory. Callers remove it.
    private func makeVolumesDirectory() throws -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("frus-storage-rows-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    /// The `.xml` files in `dir`, sorted.
    private func xmlFiles(in dir: URL) throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: dir.path).filter { $0.hasSuffix(".xml") }.sorted()
    }

    @Test("A launch that asks for the rows writes all five")
    func requestedWritesTheFiveRows() throws {
        let dir = try makeVolumesDirectory()
        defer { try? FileManager.default.removeItem(at: dir) }

        let written = UITestVolumeSeeder.prepareStorageRows(requested: true, in: dir)

        #expect(written == UITestVolumeSeeder.storageRowVolumeIds)
        #expect(try xmlFiles(in: dir) == UITestVolumeSeeder.storageRowVolumeIds.map { "\($0).xml" })
        let third = dir.appendingPathComponent("uitest-storage-03.xml")
        #expect(try String(contentsOf: third, encoding: .utf8)
                    == UITestVolumeSeeder.storageRowXML(volumeId: "uitest-storage-03"))
    }

    @Test("A launch that does not ask removes the rows, and nothing else")
    func unrequestedRemovesOnlyTheRows() throws {
        let dir = try makeVolumesDirectory()
        defer { try? FileManager.default.removeItem(at: dir) }
        UITestVolumeSeeder.prepareStorageRows(requested: true, in: dir)
        // The browse fixture and a real volume sit beside them, as on a developer's simulator.
        _ = UITestVolumeSeeder.seed(volumeId: "frus1961-63v06", in: dir)
        try "<TEI/>".write(to: dir.appendingPathComponent("frus1969-76v01.xml"),
                           atomically: true, encoding: .utf8)

        let removed = UITestVolumeSeeder.prepareStorageRows(requested: false, in: dir)

        #expect(removed == UITestVolumeSeeder.storageRowVolumeIds, """
            Every row a previous launch left must go, or Browse lists them under `sideloaded` in \
            every later suite on this simulator.
            """)
        #expect(try xmlFiles(in: dir) == ["frus1961-63v06.xml", "frus1969-76v01.xml"],
                "only the five fixed names are ever removed")
    }

    @Test("A launch with no rows to remove removes nothing and says so")
    func unrequestedWithNothingThereIsANoOp() throws {
        let dir = try makeVolumesDirectory()
        defer { try? FileManager.default.removeItem(at: dir) }
        try "<TEI/>".write(to: dir.appendingPathComponent("frus1969-76v01.xml"),
                           atomically: true, encoding: .utf8)

        #expect(UITestVolumeSeeder.prepareStorageRows(requested: false, in: dir).isEmpty)
        #expect(try xmlFiles(in: dir) == ["frus1969-76v01.xml"])
    }

    @Test("The rows read as side-loaded volumes with a title, outside every catalogue subseries")
    func rowsAreSideloadedAndTitled() throws {
        let dir = try makeVolumesDirectory()
        defer { try? FileManager.default.removeItem(at: dir) }
        UITestVolumeSeeder.prepareStorageRows(requested: true, in: dir)

        for volumeId in UITestVolumeSeeder.storageRowVolumeIds {
            let url = dir.appendingPathComponent("\(volumeId).xml")
            let entry = try #require(LocalVolumeCatalog.entry(volumeId: volumeId, url: url, sizeBytes: 1),
                                     "the side-load catalogue cannot read \(volumeId)'s header")
            #expect(entry.title == "UI Test Storage Row \(volumeId.suffix(2))")
            #expect(entry.provenance == .sideloaded)
            #expect(LocalVolumeCatalog.subseries(for: volumeId) == LocalVolumeCatalog.sideloadedSubseries, """
                A row id that parses as a FRUS era would join that era's Browse subseries — among \
                the catalogue volumes three suites count on being alone.
                """)
            let xml = try String(contentsOf: url, encoding: .utf8)
            #expect(xml.components(separatedBy: "type=\"document\"").count == 2, """
                Exactly one document: with none, the row never gains a `document_cache` row, so \
                the boot reconcile pass indexes it on every launch and its banner opens the \
                education sheet over the test.
                """)
            for fixtureTitle in UITestVolumeSeeder.documentTitles + UITestVolumeSeeder.nestedDocumentTitles
                + [UITestVolumeSeeder.compilationTitle, UITestVolumeSeeder.twinDocumentTitle] {
                #expect(!xml.localizedCaseInsensitiveContains(fixtureTitle),
                        "a browse suite matching \"\(fixtureTitle)\" could land on \(volumeId)")
            }
        }
    }

    @Test("Each row's index rows follow the launch: indexed when asked for, removed when not")
    func storageRowIndexPlanCoversEveryInput() {
        typealias Action = UITestVolumeSeeder.StorageRowIndexAction
        #expect(Action.plan(requested: true, indexed: false) == .index,
                "asked for and not yet indexed: index it before the pipeline is published")
        #expect(Action.plan(requested: true, indexed: true) == .none,
                "asked for and already indexed: re-indexing on every launch is work nobody asked for")
        #expect(Action.plan(requested: false, indexed: true) == .unindex,
                "not asked for: the file is gone, so its index rows go too")
        #expect(Action.plan(requested: false, indexed: false) == .none,
                "not asked for and not indexed: nothing to do — the case on every ordinary launch")
    }

    @Test("The index dispatch indexes the rows a launch asks for, and takes their index rows out on the next launch that does not")
    func indexDispatchDrivesARealPipeline() async throws {
        let dir = try makeVolumesDirectory()
        defer { try? FileManager.default.removeItem(at: dir) }
        let volumes = dir.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        let dbURL = dir.appendingPathComponent("frus.db")
        let pipeline = try IndexingPipeline(fts5Store: try FTS5Store(databaseURL: dbURL),
                                            databaseURL: dbURL, volumesDirectory: volumes,
                                            concurrencyLimit: 1)
        let rows = UITestVolumeSeeder.storageRowVolumeIds

        // A launch that asks: boot writes the files, then brings their index rows in.
        UITestVolumeSeeder.prepareStorageRows(requested: true, in: volumes)
        await UITestVolumeSeeder.prepareStorageRowIndex(pipeline: pipeline, requested: true)
        for volumeId in rows {
            #expect(try pipeline.isVolumeIndexed(volumeId), """
                \(volumeId) is on disk and not indexed after a launch that asked for it, so the boot \
                reconcile pass indexes it AFTER the pipeline is published — banner, education sheet \
                over the test.
                """)
        }

        // The next launch does not ask: boot sweeps the files, then takes their index rows out.
        UITestVolumeSeeder.prepareStorageRows(requested: false, in: volumes)
        await UITestVolumeSeeder.prepareStorageRowIndex(pipeline: pipeline, requested: false)
        for volumeId in rows {
            #expect(try !pipeline.isVolumeIndexed(volumeId), """
                \(volumeId)'s file was swept but its index rows were left, and every later suite on \
                this simulator searches a volume that is not there.
                """)
        }
    }

    @Test("The removal hold is a whole, positive number of seconds or nothing")
    func removalHoldReadsWholeSeconds() {
        let key = UITestVolumeSeeder.storageRemovalHoldEnvironmentKey
        #expect(UITestVolumeSeeder.storageRemovalHold(in: [key: "25"]) == .seconds(25))
        #expect(UITestVolumeSeeder.storageRemovalHold(in: [:]) == nil,
                "every launch but one test's leaves it unset, and must not be held")
        #expect(UITestVolumeSeeder.storageRemovalHold(in: [key: "0"]) == nil)
        #expect(UITestVolumeSeeder.storageRemovalHold(in: [key: "-5"]) == nil)
        #expect(UITestVolumeSeeder.storageRemovalHold(in: [key: "2.5"]) == nil)
        #expect(UITestVolumeSeeder.storageRemovalHold(in: [key: "yes"]) == nil)
    }
}

// MARK: - UITestVisitSeederTests

/// The Archives Visit that `ArchivesVisitPlanTests` opens leads to the targets it reads.
///
/// The two documents of 1915 first had their file number inside an `<opener>`, where no volume prints one. The index stored no source
/// for either, so the plan listed no file class, and only a look at the Mac app showed it. This indexes the seeded volume through the
/// real pipeline and derives the seeded plan as the editor does.
///
/// Version history:
///   1.0 — 2026-12-23 (row L175): initial implementation
///   1.1 — 2026-12-28 (row L182): a library's collection, with more lines of boxes than a target opens on
@Suite("The seeded Archives Visit leads to the targets its UI suite reads (row L175)")
@MainActor
struct UITestVisitSeederTests {

    @Test("It has the lot of twelve documents, the lot in twelve footnotes, a file class with one digitized document of two, and a library's boxes")
    func theSeededPlansTargets() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("frus-visit-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let volumes = dir.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        let volumeId = UITestVolumeSeeder.visitVolumeId
        try UITestVolumeSeeder.visitVolumeXML()
            .write(to: volumes.appendingPathComponent("\(volumeId).xml"), atomically: true, encoding: .utf8)
        let dbURL = dir.appendingPathComponent("frus.db")
        let pipeline = try IndexingPipeline(fts5Store: try FTS5Store(databaseURL: dbURL),
                                            databaseURL: dbURL, volumesDirectory: volumes,
                                            concurrencyLimit: 1)
        try await pipeline.indexVolume(volumeId)

        let container = try ModelContainer.makeTestContainer()
        UITestVisitSeeder.seed(in: container.mainContext)
        let plans = try container.mainContext.fetch(FetchDescriptor<ArchiveVisitPlan>())
        #expect(Set(plans.map(\.name)) == [UITestVisitSeeder.planName, UITestVisitSeeder.otherPlanName])
        let plan = try #require(plans.first { $0.name == UITestVisitSeeder.planName })
        let derived = await ArchiveVisitDerivation.derive(plan: plan, indexedVolumeIds: [volumeId],
                                                          dataSource: TripPacketDataSource(pipeline: pipeline))

        let targets = Dictionary(uniqueKeysWithValues: derived.model.targets.map { ($0.key, $0) })
        let library = "coll|Reagan Library|Executive Secretariat Records"
        #expect(Set(targets.keys) == ["lot|63D351", "lot|66D95", "class|763.72", library])
        let boxes = UITestVolumeSeeder.visitLibraryFiles.enumerated().map { TripPacketModel.BoxLine(words: $0.element, boxes: ["\($0.offset + 1)"]) }
        #expect(targets[library]?.boxes == boxes, "\(targets[library]?.boxes ?? [])")
        #expect(targets[library]?.documentsWithoutBox == 1)
        #expect(UITestVolumeSeeder.visitLibraryFiles.count > ArchiveVisitCopy.boxLineLimit, "or no button stands under them")
        #expect(derived.model.targets.last?.key == library, "its section comes last, so the others stay where they were")
        #expect(targets["lot|63D351"]?.drawnFrom.map(\.documentId) == (1...UITestVolumeSeeder.visitDocumentCount).map { "d\($0)" },
                "every one, in the volume's order")
        #expect(targets["lot|66D95"]?.pointedAt.count == UITestVolumeSeeder.visitDocumentCount)
        #expect(Set(targets["class|763.72"]?.drawnFrom.map(\.id) ?? []) == ["\(volumeId)/d13", "\(volumeId)/d14"])
        #expect(Set(derived.model.substitutes.matchesByDocument.keys) == ["\(volumeId)/d13"],
                "the first of the two has a digitized copy, and the second has none")
        #expect(derived.overlay.orphanKeys == ["lot|54D423"], "the stored target that none of the documents leads to")
    }

    @Test("Seeding a store that has the plan adds nothing")
    func seedsOnce() throws {
        let container = try ModelContainer.makeTestContainer()
        UITestVisitSeeder.seed(in: container.mainContext)
        UITestVisitSeeder.seed(in: container.mainContext)
        #expect(try container.mainContext.fetchCount(FetchDescriptor<ArchiveVisitPlan>()) == 2)
    }
}

// MARK: - UITestCrossReferenceMatrixSeederTests

/// The citations `CrossReferenceMatrixScrollTests` stands on (#1379), and their sweep on every
/// launch that did not ask for them.
///
/// The fill is driven through the queries the heat matrix itself runs —
/// `CrossReferenceStore.volumeLevelConnections` and `CrossReferenceStats.topVolumesByTotalDegree` —
/// against a database a real `IndexingPipeline` made, because "fifteen rows" is a property of
/// those two, not of the table. The sweep matters more and no UI run can see it: rows it left
/// would sit in every later Cross-Reference Analytics on that simulator, beside the reader's own.
///
/// Version history:
///   1.0 — #1379: initial implementation
///   1.1 — #1379 review round 1: the fixture's label shapes are pinned by name — the five long
///          topics beyond Potsdam, the two the seeder names, the corpus's longest tag, the
///          topic-less annual
struct UITestCrossReferenceMatrixSeederTests {

    /// A temp directory holding a database a real pipeline made, and that database's URL. Callers
    /// remove the directory.
    private func makeIndex() throws -> (dir: URL, db: URL) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("frus-matrix-rows-\(UUID().uuidString)", isDirectory: true)
        let volumes = dir.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        let dbURL = dir.appendingPathComponent("frus.db")
        _ = try IndexingPipeline(fts5Store: try FTS5Store(databaseURL: dbURL),
                                 databaseURL: dbURL, volumesDirectory: volumes, concurrencyLimit: 1)
        return (dir, dbURL)
    }

    /// Writes one citation the way the indexer would, for a row the sweep must leave alone.
    private func insertCitation(_ db: URL, from source: (String, String), to target: (String, String)) throws {
        var handle: OpaquePointer?
        try #require(sqlite3_open_v2(db.path, &handle, SQLITE_OPEN_READWRITE, nil) == SQLITE_OK)
        defer { sqlite3_close(handle) }
        let sql = """
            INSERT INTO cross_references (source_volume_id, source_document_id, target_volume_id, target_document_id)
            VALUES ('\(source.0)', '\(source.1)', '\(target.0)', '\(target.1)')
            """
        try #require(sqlite3_exec(handle, sql, nil, nil, nil) == SQLITE_OK)
    }

    /// The volume-to-volume edges the heat matrix reads, as `source→target: count`.
    private func edges(_ db: URL) async throws -> [String: Int] {
        let store = try CrossReferenceStore(databaseURL: db)
        let edges = try await store.volumeLevelConnections()
        return Dictionary(uniqueKeysWithValues: edges.map { ("\($0.sourceVolumeId)→\($0.targetVolumeId)", $0.count) })
    }

    @Test("The fifteen volumes are real, and cover the label shapes #1379 is about")
    @MainActor
    func fixtureVolumesCoverTheLabelShapes() throws {
        let ids = UITestVolumeSeeder.crossReferenceMatrixVolumeIds
        #expect(ids.count == 15, "the matrix is full at fifteen volumes")
        #expect(Set(ids).count == ids.count, "a volume is listed twice")
        let entries = ManifestStore().bundledEntries
        try #require(entries.count > 500, "the bundled manifest must load — an empty one makes this vacuous")
        let byId = Dictionary(entries.map { ($0.volumeId, $0) }, uniquingKeysWith: { first, _ in first })
        var parts: [String: VolumeLabelParts] = [:]
        for id in ids {
            let entry = try #require(byId[id], """
                \(id) is not in the bundled manifest, so its row would be labelled from its id and \
                say nothing about how a real title is cut
                """)
            parts[id] = ChronologyViewModel.distilledVolumeLabelParts(
                volumeId: id, subseries: entry.subseries, title: entry.title)
        }
        // Each shape the seeder's doc names, by name.
        #expect(ids.contains("frus1945Berlinv01") && ids.contains("frus1945Berlinv02"),
                "the two Potsdam volumes are #1379's own example of a label cut at both ends")
        let long = parts.filter { $0.value.topic.count > ChronologyViewModel.volumeTopicMaxLength }
        #expect(long.count >= 7, """
            fewer than the two Potsdam topics and five more that the joined label would cut to 40 \
            characters: \(long.keys.sorted())
            """)
        for id in ["frus1945Berlinv01", "frus1945Berlinv02", "frus1945v03", "frus1961-63v25"] {
            #expect(long[id] != nil, "\(id)'s topic is not over 40 characters: '\(parts[id]?.topic ?? "")'")
        }
        #expect(parts["frus1864p1"]?.topic == "", "frus1864p1 no longer draws the tag-only label")
        // The longest tag in the bundled corpus, so the row that leaves its topic the least room.
        let longestTag = entries.map {
            ChronologyViewModel.distilledVolumeLabelParts(volumeId: $0.volumeId, subseries: $0.subseries,
                                                          title: $0.title).tag.count
        }.max() ?? 0
        #expect(parts["frus1969-76ve15p2Ed2"]?.tag.count == longestTag, """
            frus1969-76ve15p2Ed2's tag '\(parts["frus1969-76ve15p2Ed2"]?.tag ?? "(not in the fixture)")' \
            is not the corpus's longest, \(longestTag) characters
            """)
        #expect(!ids.contains("frus1961-63v06"), """
            The browse fixture's volume: seven suites index a synthetic file under that id, and \
            indexing a volume deletes the citations it is the source of.
            """)
    }

    @Test("A launch that asks fills all fifteen rows of the matrix, through the queries the matrix runs")
    func requestedFillsTheMatrix() async throws {
        let (dir, db) = try makeIndex()
        defer { try? FileManager.default.removeItem(at: dir) }

        let prepared = UITestVolumeSeeder.prepareCrossReferenceMatrix(requested: true, databaseURL: db)

        #expect(prepared == UITestVolumeSeeder.CrossReferenceMatrixPreparation(removed: 0, written: 422))
        let store = try CrossReferenceStore(databaseURL: db)
        let connections = try await store.volumeLevelConnections()
        let top = CrossReferenceStats.topVolumesByTotalDegree(connections, limit: 15)
        #expect(Set(top) == Set(UITestVolumeSeeder.crossReferenceMatrixVolumeIds), "the matrix would show \(top)")
        #expect(top.count == 15)
        // Every volume cites every other, so no cell in the grid is empty for want of a row.
        #expect(connections.count == 15 * 14)
        #expect(Set(connections.map(\.count)) == [1, 2, 3], "the cells should shade three ways")
        // One bar of the ranking is the longest, so the counts of the others have room past them (R14).
        let ranking = try await store.topDocumentsByInDegree(limit: 15)
        #expect(ranking.first.map { "\($0.volumeId)/\($0.documentId)" } == "frus1864p1/d2")
        #expect(ranking.map(\.inDegree) == [12] + Array(repeating: 10, count: 14))
    }

    @Test("A second launch that asks replaces the rows rather than adding a second set")
    func requestedAgainReplaces() async throws {
        let (dir, db) = try makeIndex()
        defer { try? FileManager.default.removeItem(at: dir) }
        UITestVolumeSeeder.prepareCrossReferenceMatrix(requested: true, databaseURL: db)

        let again = UITestVolumeSeeder.prepareCrossReferenceMatrix(requested: true, databaseURL: db)

        #expect(again == UITestVolumeSeeder.CrossReferenceMatrixPreparation(removed: 422, written: 422))
        #expect(try await edges(db).values.reduce(0, +) == 422, "the counts doubled")
    }

    @Test("A launch that does not ask removes the rows, and leaves every other citation")
    func unrequestedRemovesOnlyTheFixture() async throws {
        let (dir, db) = try makeIndex()
        defer { try? FileManager.default.removeItem(at: dir) }
        UITestVolumeSeeder.prepareCrossReferenceMatrix(requested: true, databaseURL: db)
        // A real citation FROM a fixture volume, and one between two other volumes.
        try insertCitation(db, from: ("frus1945Berlinv01", "d5"), to: ("frus1961-63v07", "d9"))
        try insertCitation(db, from: ("frus1969-76v20", "d12"), to: ("frus1969-76v19", "d3"))

        let swept = UITestVolumeSeeder.prepareCrossReferenceMatrix(requested: false, databaseURL: db)

        #expect(swept == UITestVolumeSeeder.CrossReferenceMatrixPreparation(removed: 422, written: 0))
        #expect(try await edges(db) == ["frus1945Berlinv01→frus1961-63v07": 1, "frus1969-76v20→frus1969-76v19": 1],
                "the sweep must take the fixture's rows and nothing the index wrote")
    }

    @Test("A launch that does not ask, with nothing to sweep, changes nothing")
    func unrequestedWithNothingThere() async throws {
        let (dir, db) = try makeIndex()
        defer { try? FileManager.default.removeItem(at: dir) }
        try insertCitation(db, from: ("frus1969-76v20", "d12"), to: ("frus1969-76v19", "d3"))

        #expect(UITestVolumeSeeder.prepareCrossReferenceMatrix(requested: false, databaseURL: db)
                == UITestVolumeSeeder.CrossReferenceMatrixPreparation(removed: 0, written: 0))
        #expect(try await edges(db) == ["frus1969-76v20→frus1969-76v19": 1])
    }

    @Test("A path with no database is refused, and no database is made there")
    func aMissingDatabaseIsNotCreated() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("frus-matrix-none-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let db = dir.appendingPathComponent("frus.db")

        #expect(UITestVolumeSeeder.prepareCrossReferenceMatrix(requested: true, databaseURL: db) == nil)
        #expect(!FileManager.default.fileExists(atPath: db.path),
                "an empty database would hide a boot that failed before the pipeline made one")
    }

    @Test("A database without the table is refused, and left as it was")
    func aDatabaseWithoutTheTableIsLeftAlone() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("frus-matrix-bare-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let db = dir.appendingPathComponent("frus.db")
        var handle: OpaquePointer?
        try #require(sqlite3_open_v2(db.path, &handle, SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE, nil) == SQLITE_OK)
        try #require(sqlite3_exec(handle, "CREATE TABLE other (x TEXT); INSERT INTO other VALUES ('kept')", nil, nil, nil) == SQLITE_OK)
        sqlite3_close(handle)

        #expect(UITestVolumeSeeder.prepareCrossReferenceMatrix(requested: true, databaseURL: db) == nil)

        try #require(sqlite3_open_v2(db.path, &handle, SQLITE_OPEN_READONLY, nil) == SQLITE_OK)
        defer { sqlite3_close(handle) }
        var statement: OpaquePointer?
        try #require(sqlite3_prepare_v2(handle, "SELECT count(*) FROM sqlite_master WHERE name = 'cross_references'",
                                        -1, &statement, nil) == SQLITE_OK)
        defer { sqlite3_finalize(statement) }
        try #require(sqlite3_step(statement) == SQLITE_ROW)
        #expect(sqlite3_column_int(statement, 0) == 0, "the refusal created the table it was refused for")
    }
}

// MARK: - BrowseSeamSignalTests

/// The signal two Browse seams wait for (`UITestBrowseSeams.Signal`).
///
/// `BrowseNestedSectionTests` holds a pipeline back, or leaves a download unfinished, until it has
/// walked to a compilation and seen the state it came for, and then releases the seam with a
/// Darwin notification. Until 2026-10-11 each seam fired a fixed time after launch, and the walk
/// had come to take longer than both. These tests hold the two halves a UI run cannot tell apart
/// when it fails: that the app runs the action when the signal arrives, and that the UI suite
/// sends the names and sets the keys the app reads.
@Suite("Browse seams released by a signal from the test")
@MainActor
struct BrowseSeamSignalTests {

    /// How often an action has run.
    @MainActor
    private final class Counter {
        var count = 0
    }

    /// Waits until `condition` holds, for thirty seconds at most; a wait that is met returns at
    /// once. A Darwin notification is delivered through the main queue, so the wait has to give
    /// the main actor up.
    private func wait(until condition: () -> Bool) async throws {
        for _ in 0..<600 where !condition() {
            try await Task.sleep(for: .milliseconds(50))
        }
    }

    @Test("An action runs when its signal is posted: once, and not for the other signal")
    func anActionRunsOnItsOwnSignalOnce() async throws {
        let attached = Counter(), finished = Counter()
        #expect(UITestBrowseSeams.onSignal(.attachPipeline) { attached.count += 1 })
        #expect(UITestBrowseSeams.onSignal(.finishSeededDownload) { finished.count += 1 })

        #expect(notify_post(UITestBrowseSeams.Signal.attachPipeline.rawValue) == NOTIFY_STATUS_OK)
        try await wait { attached.count > 0 }
        #expect(attached.count == 1, "the pipeline's signal did not run the pipeline's action")
        #expect(finished.count == 0, "the pipeline's signal ran the download's action")

        // A second post must do nothing: a seam attaches a pipeline, or finishes a download, once.
        #expect(notify_post(UITestBrowseSeams.Signal.attachPipeline.rawValue) == NOTIFY_STATUS_OK)
        #expect(notify_post(UITestBrowseSeams.Signal.finishSeededDownload.rawValue) == NOTIFY_STATUS_OK)
        try await wait { finished.count > 0 }
        #expect(finished.count == 1)
        // The download's action has run, so the main queue has delivered what was posted before it.
        #expect(attached.count == 1, "a second signal ran the action again")
    }

    @Test("The UI suites send the signals, and set the launch keys, the app listens for")
    func theUISuiteSendsTheSignalsTheAppListensFor() throws {
        let repoRoot = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let suite = try String(
            contentsOf: repoRoot.appendingPathComponent("FRUSExplorerUITests/BrowseNestedSectionTests.swift"),
            encoding: .utf8)
        // #1918 (A11Y-2): the search signal is the VoiceOver suite's, which names it as a constant.
        let spoken = try String(
            contentsOf: repoRoot.appendingPathComponent("FRUSExplorerUITests/SearchResultVoiceOverTests.swift"),
            encoding: .utf8)
        // #1920 (L20, HCD-3): the start-download signal is the failed download's VoiceOver suite's, in
        // the volume page's file, which names it as a constant too.
        let failing = try String(
            contentsOf: repoRoot.appendingPathComponent("FRUSExplorerUITests/VolumeAnnotationsSectionTests.swift"),
            encoding: .utf8)
        // R6a (F4): the note signals are All Notes' suite's, in the research reading file, which names them as
        // constants.
        let notes = try String(
            contentsOf: repoRoot.appendingPathComponent("FRUSExplorerUITests/ResearchReadingStaysInTabTests.swift"),
            encoding: .utf8)

        // Row L200: the start-indexing signal is sent by the suite of lists that are edited while the app indexes, in the
        // visits' file, which names it as a constant.
        let editing = try String(
            contentsOf: repoRoot.appendingPathComponent("FRUSExplorerUITests/ArchivesVisitPlanTests.swift"),
            encoding: .utf8)
        // L212: the collection signals are those of the suite on another device's changes, in the collection editor's file.
        let collections = try String(
            contentsOf: repoRoot.appendingPathComponent("FRUSExplorerUITests/CollectionEditorTitleTests.swift"),
            encoding: .utf8)

        #expect(UITestBrowseSeams.Signal.allCases.count == 9)
        let elsewhere: Set<UITestBrowseSeams.Signal> = [.search, .startDownload, .addNote, .deleteNote, .startIndexing, .changeCollection,
                                                        .answerCollection]
        for signal in UITestBrowseSeams.Signal.allCases where !elsewhere.contains(signal) {
            #expect(suite.contains("case \(signal) = \"\(signal.rawValue)\""),
                    "the UI suite has no `\(signal)` signal named \(signal.rawValue)")
        }
        #expect(notes.contains("addSignal = \"\(UITestBrowseSeams.Signal.addNote.rawValue)\""),
                "All Notes' suite does not send the add-note signal by its name")
        #expect(notes.contains("deleteSignal = \"\(UITestBrowseSeams.Signal.deleteNote.rawValue)\""),
                "All Notes' suite does not send the delete-note signal by its name")
        #expect(notes.contains("\"\(UITestResearchSeeder.notesOnSignalKey)\""),
                "All Notes' suite no longer arms \(UITestResearchSeeder.notesOnSignalKey)")
        for line in ["changeSignal = \"\(UITestBrowseSeams.Signal.changeCollection.rawValue)\"",
                     "answerSignal = \"\(UITestBrowseSeams.Signal.answerCollection.rawValue)\"",
                     "\"\(UITestProjectSeeder.collectionOnSignalKey)\"", "collectionName = \"\(UITestProjectSeeder.partsCollectionName)\"",
                     "otherHeading = \"\(UITestProjectSeeder.otherDeviceHeading)\"", "otherNote = \"\(UITestProjectSeeder.otherDeviceNote)\"",
                     "otherRow = \"\(UITestProjectSeeder.otherDeviceRow)\""] {
            #expect(collections.contains(line), "the collection's suite on another device's changes does not have \(line)")
        }
        #expect(spoken.contains("searchSignal = \"\(UITestBrowseSeams.Signal.search.rawValue)\""),
                "the VoiceOver suite does not send the search signal by its name")
        #expect(spoken.contains("\"\(UITestBrowseSeams.searchOnSignalKey)\""),
                "the VoiceOver suite no longer arms \(UITestBrowseSeams.searchOnSignalKey)")
        #expect(failing.contains("startDownloadSignal = \"\(UITestBrowseSeams.Signal.startDownload.rawValue)\""),
                "the failed download's VoiceOver suite does not send the start-download signal by its name")
        #expect(failing.contains("\"\(UITestBrowseSeams.downloadOnSignalKey)\""),
                "the failed download's VoiceOver suite no longer arms \(UITestBrowseSeams.downloadOnSignalKey)")
        #expect(editing.contains("startIndexing = \"\(UITestBrowseSeams.Signal.startIndexing.rawValue)\""),
                "the suite of lists being edited does not send the start-indexing signal by its name")
        #expect(editing.contains("\"\(UITestBrowseSeams.busyIndexKey)\""),
                "the suite of lists being edited no longer arms \(UITestBrowseSeams.busyIndexKey)")
        // #2013 (L57): the date filter's hand-off suite, in the Filters suites' file, sends the search signal by its name
        // and arms the seam's words and its two days. It is a second sender of a signal counted above, so it stays out
        // of the count below.
        let dated = try String(
            contentsOf: repoRoot.appendingPathComponent("FRUSExplorerUITests/MeaningResultsSeamTests.swift"),
            encoding: .utf8)
        #expect(dated.contains("searchSignal = \"\(UITestBrowseSeams.Signal.search.rawValue)\""),
                "the date filter's hand-off suite does not send the search signal by its name")
        #expect(dated.contains("\"\(UITestBrowseSeams.searchOnSignalKey)\""),
                "the date filter's hand-off suite no longer arms \(UITestBrowseSeams.searchOnSignalKey)")
        #expect(dated.contains("\"\(UITestBrowseSeams.searchOnSignalDatesKey)\""),
                "the date filter's hand-off suite no longer arms \(UITestBrowseSeams.searchOnSignalDatesKey)")
        // And no other name the app would never hear.
        let named = (suite + spoken + failing + notes + editing + collections)
            .components(separatedBy: " = \"bottsywattsy.FRUS-Explorer.uitest.").count - 1
        #expect(named == UITestBrowseSeams.Signal.allCases.count)

        // Each seam is armed by its own key, and released by its own signal after it.
        for (key, signal) in [(UITestBrowseSeams.holdPipelineKey, "attachPipeline"),
                              (UITestBrowseSeams.finishSeededDownloadKey, "finishSeededDownload")] {
            let armed = try #require(suite.range(of: "\"\(key)\": \"1\""),
                                     "the UI suite no longer arms \(key)")
            let sent = try #require(suite.range(of: "send(.\(signal))", range: armed.upperBound..<suite.endIndex),
                                    "the test that arms \(key) never sends .\(signal)")
            #expect(suite[armed.upperBound..<sent.lowerBound].contains("XCTAssertTrue("),
                    "\(signal) is sent before the test has asserted the state the seam holds")
        }
    }

    /// The search seam's two days (#2013, L57): two `yyyy-MM-dd` days joined by a slash, passed on as they are written,
    /// and nothing else.
    @Test("The search seam's hand-off carries the two days its key names, and none for a value that names other than two")
    func theSearchSeamsTwoDays() {
        #expect(UITestBrowseSeams.handOffDateRange(from: "1962-10-01/1962-10-31")
                == DateRange(earliest: "1962-10-01", latest: "1962-10-31"))
        for value in ["", "1962-10-01", "1962-10-01/", "/1962-10-31", "1962-10-01/1962-10-31/1962-11-30"] {
            #expect(UITestBrowseSeams.handOffDateRange(from: value) == nil, "\"\(value)\" names two days")
        }
    }
}
