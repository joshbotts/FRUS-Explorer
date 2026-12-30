// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
@testable import FRUSExplorer

// MARK: - The Office's repository, as a test sets it

/// Answers GitHub's listing of the Office of the Historian's repository, and the volumes' files in it, as a test sets them, and
/// counts what is asked for.
///
/// It holds one test's repository at a time: only `NewVolumeStoreTests` uses it, and that suite is serialized.
private final class OfficeRepository: URLProtocol, @unchecked Sendable {

    /// A file in the repository.
    struct File: Sendable {
        var name: String
        var sha: String
        var size: Int
        var contents = Data()
    }

    /// Why a request brings nothing back.
    enum Failure: Sendable, Equatable {
        /// The host answers with a status that is no success.
        case status(Int)
        /// There is no network.
        case offline
    }

    private struct Holdings: Sendable {
        var files: [File] = []
        var failures: [String: Failure] = [:]
        var asked: [String: Int] = [:]
    }

    /// What the listing is asked for by: the last part of its address.
    static let listing = "volumes"

    private static let lock = NSLock()
    nonisolated(unsafe) private static var holdings = Holdings()

    /// Runs `body` on what the repository holds.
    private static func with<T>(_ body: (inout Holdings) -> T) -> T {
        lock.lock(); defer { lock.unlock() }
        return body(&holdings)
    }

    /// Begins a test: the repository holds `files`, nothing fails, and nothing has been asked for.
    static func open(with files: [File]) { with { $0 = Holdings(files: files) } }

    /// Puts `file` in the place of the one with its name.
    static func replace(_ file: File) {
        with { holdings in holdings.files = holdings.files.map { $0.name == file.name ? file : $0 } }
    }

    /// Has requests for `name` fail, or answers them again.
    static func fail(_ name: String, _ failure: Failure?) { with { $0.failures[name] = failure } }

    /// How often each file, and the listing, has been asked for.
    static var asked: [String: Int] { with { $0.asked } }

    /// A session whose requests this answers.
    static func session() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [OfficeRepository.self]
        return URLSession(configuration: configuration)
    }

    /// The answer to a request for `name`: a status and a body, or no answer at all.
    private static func answer(_ name: String) -> (status: Int, body: Data)? {
        with { holdings in
            holdings.asked[name, default: 0] += 1
            switch holdings.failures[name] {
            case .offline: return nil
            case .status(let status): return (status, Data())
            case nil: break
            }
            if name == listing {
                let entries: [[String: Any]] = holdings.files.map {
                    ["name": $0.name, "size": $0.size, "sha": $0.sha,
                     "download_url": "https://raw.githubusercontent.com/HistoryAtState/frus/master/volumes/\($0.name)"]
                }
                return (200, (try? JSONSerialization.data(withJSONObject: entries)) ?? Data())
            }
            guard let file = holdings.files.first(where: { $0.name == name }) else { return (404, Data()) }
            return (200, file.contents)
        }
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let url = request.url else { return }
        guard let answer = Self.answer(url.lastPathComponent),
              let response = HTTPURLResponse(url: url, statusCode: answer.status, httpVersion: nil, headerFields: nil) else {
            client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
            return
        }
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: answer.body)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

// MARK: - A reader's device

/// A reader's device: its volumes' folder, what it keeps of the new volumes, and its clock.
@MainActor
private final class ReadersDevice {

    /// The volumes' folder.
    let volumes: URL
    /// The file that keeps what the app has read of the new volumes.
    let kept: URL
    /// The time, which a test moves.
    var now: Date
    private let folder: URL

    init(at moment: String) throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent("new-volumes-\(UUID().uuidString)", isDirectory: true)
        volumes = folder.appendingPathComponent("volumes", isDirectory: true)
        kept = folder.appendingPathComponent("new-volumes.json")
        now = NewVolumeFixture.moment(moment)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
    }

    deinit { try? FileManager.default.removeItem(at: folder) }

    /// Opens an app built with `catalogue`, as its launch does (`FRUSExplorerApp.bootDownloadManager`): first what the device kept
    /// of the new volumes, and then the files on disk.
    func launch(_ catalogue: [VolumeManifestEntry]) -> ManifestStore {
        let store = ManifestStore(bundledEntries: catalogue)
        store.now = { self.now }
        store.openNewVolumes(keptIn: kept, volumesDirectory: volumes)
        store.refreshLocalEntries(volumesDirectory: volumes)
        return store
    }

    /// Opens it, and reads the Office's list, as a launch does online.
    func launchOnline(_ catalogue: [VolumeManifestEntry]) async -> ManifestStore {
        let store = launch(catalogue)
        await store.fetchLiveManifest(session: OfficeRepository.session())
        return store
    }

    /// Puts a volume's file on the device.
    func put(_ file: Data, as volumeId: String) throws {
        try file.write(to: volumes.appendingPathComponent("\(volumeId).xml"))
    }

    /// The volumes marked to be indexed once more (`IndexingPipeline.markFileReplaced(_:in:)`).
    var marked: [String] {
        (try? FileManager.default.contentsOfDirectory(atPath: volumes.appendingPathComponent(".awaiting-index").path)) ?? []
    }
}

/// How often something happened, for a closure that has to be sent elsewhere.
@MainActor
private final class Tally {
    var count = 0
}

/// The copy of a volume that a device holds, as the corrections check asks for it.
private struct CopyOnTheDevice: DownloadedVolumeFiles {
    let volumeId: String
    let sha: String
    let sizeBytes: Int

    func isVolumeDownloaded(_ volumeId: String) -> Bool { volumeId == self.volumeId }
    func localVolumeInfo(for volumeId: String) async -> LocalVolumeInfo? {
        volumeId == self.volumeId ? LocalVolumeInfo(sha: sha, sizeBytes: sizeBytes) : nil
    }
    func isSideloaded(_ volumeId: String) async -> Bool { false }
}

// MARK: - NewVolumeStoreTests

/// The app's catalogue around the day the Office of the Historian publishes a volume the app was not built with (row L205, the
/// owner's answer 933).
///
/// The app here is one made before `frus1981-88v16` was out: the bundled 553-volume manifest less that volume. The repository is the
/// Office's as it stood from September 9, 2026: every volume of the manifest, that one's file as it landed nine days ahead of its
/// day (`NewVolumeFixture.volumeXVI`), and a placeholder for a volume that is still being cleared.
///
/// ## What these pin
/// - **The day.** Every list the app reads leaves the volume out until midnight in Washington, and has it from then on, in the place
///   a later build's manifest gives it, with nothing further asked of the network.
/// - **What is asked for:** the beginning of the file once for each copy of it, across launches.
/// - **A launch with no network,** one on a device whose reader had added the file themselves, and one after an update of the app whose
///   own data covers the volume, which has it indexed once more and once only.
/// - **What can't be read:** nothing is listed, and only what could come right by itself is asked for again.
/// - **What follows from the list:** an export's claim to the whole series, Citation Lookup, and the corrections check.
/// - **When the app looks again** while it stays open.
/// - **A chapter added to a volume the app was built with** (row L211), told from its own day, by an app built with the whole manifest.
///
/// Version history:
///   1.0 — 2026-12-29 (row L205): initial implementation
///   1.1 — 2026-12-29 (row L211): new chapters
@Suite("New volumes: the app's catalogue around a volume's day (L205)", .serialized)
@MainActor
struct NewVolumeStoreTests {

    private static let xvi = "frus1981-88v16"
    private static let file = "frus1981-88v16.xml"

    /// The manifest this version ships with, and the same as a version made before Volume XVI was out had it.
    private static func manifests() throws -> (whole: [VolumeManifestEntry], before: [VolumeManifestEntry]) {
        let whole = try testManifestEntries()
        let before = whole.filter { $0.volumeId != xvi }
        try #require(before.count == whole.count - 1, "the manifest lacks Volume XVI, which these tests take out of it")
        return (whole, before)
    }

    /// Volume XVI's file as it landed on September 9, 2026, or another copy of it.
    private static func copy(_ sha: String = "02760009def8c6fe92aed204591ef6139336cc5d", size: Int = 1_275_611,
                             header: Data = NewVolumeFixture.header()) -> OfficeRepository.File {
        OfficeRepository.File(name: file, sha: sha, size: size, contents: header)
    }

    /// Opens the Office's repository, with `xvi` as Volume XVI's file.
    private static func openRepository(of whole: [VolumeManifestEntry], xvi: OfficeRepository.File = copy()) {
        OfficeRepository.open(with: whole.map {
            $0.filename == file ? xvi : OfficeRepository.File(name: $0.filename, sha: "sha-\($0.volumeId)", size: $0.sizeBytes)
        } + [OfficeRepository.File(name: "frus1981-88v28.xml", sha: "placeholder", size: 2_501)])
    }

    private func ids(_ entries: [VolumeManifestEntry]) -> [String] { entries.map(\.volumeId) }

    // MARK: The day

    @Test("Volume XVI is in no list until midnight in Washington, and from then on in every one, in its place, with nothing more asked for")
    func fromItsDay() async throws {
        let (whole, before) = try Self.manifests()
        Self.openRepository(of: whole)
        let device = try ReadersDevice(at: "2026-09-17T16:00:00Z")
        let store = await device.launchOnline(before)
        #expect(store.liveFetchError == nil)

        for moment in ["2026-09-17T16:00:00Z", "2026-09-18T03:59:59Z"] {
            device.now = NewVolumeFixture.moment(moment)
            store.listNewVolumesDue()
            #expect(store.newVolumes.isEmpty, "\(moment)")
            for list in [store.catalogueEntries, store.browsableEntries, store.citableEntries] {
                #expect(ids(list) == ids(before), "\(moment)")
            }
            #expect(store.entry(forVolumeId: Self.xvi) == nil, "\(moment)")
            #expect(store.publicationDay(ofNewVolume: Self.xvi) == nil, "\(moment)")
            #expect(store.publishedVolumeIds == Set(ids(before)), "\(moment): a file that waits is no published volume")
        }
        for moment in ["2026-09-18T04:00:00Z", "2026-09-19T16:00:00Z"] {
            device.now = NewVolumeFixture.moment(moment)
            store.listNewVolumesDue()
            #expect(ids(store.newVolumes) == [Self.xvi], "\(moment)")
            for list in [store.catalogueEntries, store.browsableEntries, store.citableEntries] {
                #expect(ids(list) == ids(whole), "\(moment): the volumes, or their order, aren't a later build's")
            }
            #expect(store.publicationDay(ofNewVolume: Self.xvi) == PublicationDay("2026-09-18"), "\(moment)")
            #expect(store.publishedVolumeIds == Set(ids(whole)), "\(moment)")
        }
        #expect(store.publicationDay(ofNewVolume: "frus1861") == nil, "a volume the app was made with is no new one")
        #expect(OfficeRepository.asked == [OfficeRepository.listing: 1, Self.file: 1])
    }

    @Test("Its entry says what the one a later build was made with says")
    func theEntryALaterBuildHas() async throws {
        let (whole, before) = try Self.manifests()
        Self.openRepository(of: whole)
        let store = await (try ReadersDevice(at: "2026-09-18T16:00:00Z")).launchOnline(before)
        let entry = try #require(store.entry(forVolumeId: Self.xvi)), later = try #require(whole.first { $0.volumeId == Self.xvi })
        #expect(entry.title == later.title && entry.subseries == later.subseries && entry.filename == later.filename)
        #expect(entry.editors == later.editors && entry.generalEditor == later.generalEditor)
        #expect(entry.dateRange == later.dateRange && entry.publicationDate == later.publicationDate)
        #expect(entry.status == later.status && entry.provenance == later.provenance)
        #expect(entry.downloadUrl != nil && entry.downloadUrl == later.downloadUrl)
        #expect(entry.sizeBytes == 1_275_611, "the size is of the file that would be downloaded now")
    }

    // MARK: What is asked for

    @Test("The beginning of the file is asked for once for each copy of it, launch after launch")
    func onceForEachCopy() async throws {
        let (whole, before) = try Self.manifests()
        Self.openRepository(of: whole)
        let device = try ReadersDevice(at: "2026-09-18T16:00:00Z")
        _ = await device.launchOnline(before)
        let second = device.launch(before)
        #expect(ids(second.newVolumes) == [Self.xvi], "the second launch has to be told of it again")
        await second.fetchLiveManifest(session: OfficeRepository.session())
        #expect(ids(second.catalogueEntries) == ids(whole))
        #expect(OfficeRepository.asked == [OfficeRepository.listing: 2, Self.file: 1])

        // The Office changes the file, and moves the day.
        OfficeRepository.replace(Self.copy("a-later-copy", size: 1_278_768, header: NewVolumeFixture.header(when: "2026-09-21")))
        let third = await device.launchOnline(before)
        #expect(third.newVolumes.isEmpty)
        #expect(OfficeRepository.asked == [OfficeRepository.listing: 3, Self.file: 2])
        device.now = NewVolumeFixture.moment("2026-09-21T04:00:00Z")
        let fourth = await device.launchOnline(before)
        #expect(fourth.entry(forVolumeId: Self.xvi)?.sizeBytes == 1_278_768)
        #expect(OfficeRepository.asked == [OfficeRepository.listing: 4, Self.file: 2])
    }

    @Test("Where the file can't be fetched nothing is kept, and the next read of the list asks for it again",
          arguments: [.status(503), .status(404), .status(403), .offline] as [OfficeRepository.Failure])
    private func notFetched(failure: OfficeRepository.Failure) async throws {
        let (whole, before) = try Self.manifests()
        Self.openRepository(of: whole)
        OfficeRepository.fail(Self.file, failure)
        let device = try ReadersDevice(at: "2026-09-18T16:00:00Z")
        let store = await device.launchOnline(before)
        #expect(store.liveFetchError == nil && store.diffResult != nil, "the list itself was read")
        #expect(store.newVolumes.isEmpty && ids(store.catalogueEntries) == ids(before))
        #expect(store.publishedVolumeIds == Set(ids(whole)), "it may be out, so the volumes here can't be called the whole series")
        #expect(!FileManager.default.fileExists(atPath: device.kept.path))

        OfficeRepository.fail(Self.file, nil)
        await store.fetchLiveManifest(session: OfficeRepository.session())
        #expect(ids(store.newVolumes) == [Self.xvi])
        #expect(OfficeRepository.asked[Self.file] == 2)
    }

    @Test("A file with no header, another volume's, or no day isn't listed, and isn't asked for again until it changes", arguments: [
        Data("<TEI><text/></TEI>".utf8), NewVolumeFixture.header("frus1981-88v17"), NewVolumeFixture.header(when: nil),
    ])
    func notToBeListed(header: Data) async throws {
        let (whole, before) = try Self.manifests()
        Self.openRepository(of: whole, xvi: Self.copy("slip", header: header))
        let device = try ReadersDevice(at: "2026-09-19T16:00:00Z")
        for _ in 1...2 {
            let store = await device.launchOnline(before)
            #expect(store.newVolumes.isEmpty && ids(store.browsableEntries) == ids(before))
            #expect(store.publishedVolumeIds == Set(ids(whole)), "it may be out, so the volumes here can't be called the whole series")
        }
        #expect(OfficeRepository.asked == [OfficeRepository.listing: 2, Self.file: 1])

        OfficeRepository.replace(Self.copy("mended"))
        #expect(ids(await device.launchOnline(before).newVolumes) == [Self.xvi])
        #expect(OfficeRepository.asked[Self.file] == 2)
    }

    // MARK: A launch with no network, and a file the reader added

    @Test("A launch with no network has it all the same, and takes the reader's copy for the Office's volume, not for a file of their own")
    func aLaunchWithNoNetwork() async throws {
        let (whole, before) = try Self.manifests()
        Self.openRepository(of: whole)
        let device = try ReadersDevice(at: "2026-09-18T16:00:00Z")
        _ = await device.launchOnline(before)
        try device.put(NewVolumeFixture.header(), as: Self.xvi)

        OfficeRepository.fail(OfficeRepository.listing, .offline)
        let store = await device.launchOnline(before)
        #expect(store.diffResult == nil && store.liveFetchError != nil, "precondition: this launch read no list")
        #expect(store.localEntries.isEmpty)
        #expect(ids(store.browsableEntries) == ids(whole))
        let entry = try #require(store.entry(forVolumeId: Self.xvi))
        #expect(entry.provenance == .publishedCatalogue && entry.downloadUrl != nil)

        // What the same launch made of the file before the app kept what it had read. (Last, since it writes the reader's file down.)
        let unread = ManifestStore(bundledEntries: before)
        unread.refreshLocalEntries(volumesDirectory: device.volumes)
        #expect(unread.entry(forVolumeId: Self.xvi)?.provenance == .sideloaded && unread.entry(forVolumeId: Self.xvi)?.downloadUrl == nil)
    }

    @Test("A reader who had added the file themselves keeps it, and the Office's entry takes over from it")
    func addedFromAFileBefore() async throws {
        let (whole, before) = try Self.manifests()
        Self.openRepository(of: whole)
        let device = try ReadersDevice(at: "2026-09-18T16:00:00Z")
        try device.put(NewVolumeFixture.header(), as: Self.xvi)
        let store = device.launch(before)
        #expect(store.entry(forVolumeId: Self.xvi)?.provenance == .sideloaded, "precondition: it's a file of the reader's own")
        #expect(!ids(store.citableEntries).contains(Self.xvi))

        await store.fetchLiveManifest(session: OfficeRepository.session())
        #expect(store.entry(forVolumeId: Self.xvi)?.provenance == .publishedCatalogue)
        #expect(ids(store.browsableEntries) == ids(whole), "listed once, and in its place")
        #expect(ids(store.citableEntries) == ids(whole))
        store.refreshLocalEntries(volumesDirectory: device.volumes)
        #expect(store.entry(forVolumeId: Self.xvi)?.provenance == .publishedCatalogue, "and it stays the Office's when the files are matched again")
        #expect(ids(store.browsableEntries) == ids(whole))
        #expect(try Data(contentsOf: device.volumes.appendingPathComponent(Self.file)) == NewVolumeFixture.header())
        #expect(LocalVolumeCatalog.load(from: device.volumes).map(\.volumeId) == [Self.xvi],
                "what was read of the reader's file stays beside it: the launch after an update that covers the volume goes by it")
        #expect(device.marked.isEmpty, "the app's data doesn't cover it yet, so there's nothing to index it again for")
    }

    // MARK: Once the app's data covers it

    @Test("After an update that covers it the bundled entry stands, what was kept goes, and the volume is indexed once more, and once only")
    func covered() async throws {
        let (whole, before) = try Self.manifests()
        Self.openRepository(of: whole)
        let device = try ReadersDevice(at: "2026-09-18T16:00:00Z")
        _ = await device.launchOnline(before)
        try device.put(NewVolumeFixture.header(), as: Self.xvi)

        let updated = device.launch(whole)
        #expect(updated.newVolumes.isEmpty && updated.publicationDay(ofNewVolume: Self.xvi) == nil)
        #expect(updated.entry(forVolumeId: Self.xvi) == whole.first { $0.volumeId == Self.xvi })
        #expect(ids(updated.browsableEntries) == ids(whole))
        #expect(device.marked == [Self.xvi])
        #expect(NewVolumeCatalog.load(from: device.kept).records.isEmpty)

        // The launch's pass takes the mark away, and no later launch makes another.
        IndexingPipeline.clearReplacedFileMark(Self.xvi, in: device.volumes)
        OfficeRepository.replace(Self.copy("the app's own", size: try #require(whole.first { $0.volumeId == Self.xvi }).sizeBytes))
        _ = await device.launchOnline(whole)
        #expect(device.marked.isEmpty)
        #expect(OfficeRepository.asked[Self.file] == 1, "a file the app was made with needs no reading")
    }

    @Test("So is one that the reader added from a file while no version listed it, and one that isn't here is only let go of")
    func coveredThoughAddedFromAFile() async throws {
        let (whole, before) = try Self.manifests()
        let device = try ReadersDevice(at: "2026-10-01T16:00:00Z")
        try device.put(NewVolumeFixture.header(), as: Self.xvi)
        // A version before L205 kept no record of it but the one beside the file.
        ManifestStore(bundledEntries: before).refreshLocalEntries(volumesDirectory: device.volumes)
        _ = device.launch(whole)
        #expect(device.marked == [Self.xvi])
        IndexingPipeline.clearReplacedFileMark(Self.xvi, in: device.volumes)
        _ = device.launch(whole)
        #expect(device.marked.isEmpty)

        Self.openRepository(of: whole)
        let other = try ReadersDevice(at: "2026-09-18T16:00:00Z")
        _ = await other.launchOnline(before)
        _ = other.launch(whole)
        #expect(other.marked.isEmpty)
        #expect(NewVolumeCatalog.load(from: other.kept).records.isEmpty)
    }

    @Test("The launch's pass then indexes it from the file it was indexed from, and tells the reader of no change")
    func indexedOnceMore() async throws {
        let library = try DocumentRevisionsTests.Harness()
        try library.write(Self.xvi, [.init(id: "d1", head: "1. Memorandum", body: "The talks adjourned.", number: "1")])
        _ = try await library.index(Self.xvi)
        try #require(try library.pipeline.volumesAwaitingIndex(excluding: []).isEmpty, "precondition: it's indexed, and whole")
        var catalog = NewVolumeCatalog()
        catalog.keep(NewVolumeRecord(of: NewVolumeFixture.file(), header: NewVolumeFixture.header()), at: Date())
        let kept = library.dir.appendingPathComponent("new-volumes.json")
        catalog.save(to: kept)

        ManifestStore(bundledEntries: try Self.manifests().whole).openNewVolumes(keptIn: kept, volumesDirectory: library.volumesDir)
        let waiting = try library.pipeline.volumesAwaitingIndex(excluding: [])
        #expect(waiting == [Self.xvi])
        #expect(await library.pipeline.finishIndexing(of: waiting) == [Self.xvi])
        #expect(try library.pipeline.volumesAwaitingIndex(excluding: []).isEmpty)
        #expect(try await library.pipeline.newDocuments().isEmpty)
        #expect(try await library.pipeline.unreviewedDocumentRevisions().isEmpty)
    }

    // MARK: New chapters (row L211)

    /// Volume XVI's file once the Office has published `chapters` of those still to come, each on a day.
    private static func copy(publishing chapters: [String: String], sha: String = "with-new-chapters",
                             size: Int = 2_300_000) -> OfficeRepository.File {
        copy(sha, size: size, header: NewChapterFixture.header(NewChapterFixture.volumeXVI, NewChapterFixture.linesOfXVI(publishing: chapters)))
    }

    /// The manifest of a version that has taken Argentina in, from the file of `size` bytes.
    private static func manifestWithArgentina(_ whole: [VolumeManifestEntry], size: Int) -> [VolumeManifestEntry] {
        whole.map { entry in
            guard entry.volumeId == xvi else { return entry }
            return NewChapterFixture.made(from: entry, sizeBytes: size, chapters: entry.chapters?.map {
                $0.id == "ch2" ? VolumeChapter(id: "ch2", title: $0.title, published: "2027-03-03") : $0
            })
        }
    }

    @Test("Argentina is news from midnight in Washington on its day, by our own list's title, and no list of volumes changes for it")
    func aNewChapter() async throws {
        let whole = try NewChapterFixture.bundled()
        Self.openRepository(of: whole, xvi: Self.copy(publishing: ["ch2": "2027-03-03"]))
        let device = try ReadersDevice(at: "2027-03-02T17:00:00Z")
        let store = await device.launchOnline(whole)
        let before = ["Ecuador", "Paraguay", "Uruguay", "Venezuela"]
        for moment in ["2027-03-02T17:00:00Z", "2027-03-03T04:59:59Z"] {
            device.now = NewVolumeFixture.moment(moment)
            store.listNewVolumesDue()
            #expect(store.newChapters.isEmpty, "\(moment)")
            #expect(store.publishedChapters(of: Self.xvi).map(\.title) == before, "\(moment)")
        }
        device.now = NewVolumeFixture.moment("2027-03-03T05:00:00Z")
        store.listNewVolumesDue()
        #expect(store.newChapters == [Self.xvi: [VolumeChapter(id: "ch2", title: "Argentina", published: "2027-03-03")]])
        #expect(store.publishedChapters(of: Self.xvi).map(\.title) == ["Argentina"] + before)
        #expect(store.newVolumes.isEmpty)
        for list in [store.catalogueEntries, store.browsableEntries, store.citableEntries] { #expect(ids(list) == ids(whole)) }
        #expect(store.publishedVolumeIds == Set(ids(whole)), "an export's claim to the whole series is of volumes, and no file is new")
        #expect(OfficeRepository.asked == [OfficeRepository.listing: 1, Self.file: 1])
    }

    @Test("Of the files that have changed only one of a volume that comes out in parts is read, once for each copy, and a correction is no news")
    func whichChangedFilesAreRead() async throws {
        let whole = try NewChapterFixture.bundled()
        Self.openRepository(of: whole, xvi: Self.copy("the app's own", size: try #require(whole.first { $0.volumeId == Self.xvi }).sizeBytes))
        OfficeRepository.replace(OfficeRepository.File(name: "frus1981-88v13.xml", sha: "corrected", size: 9_000_000))
        let device = try ReadersDevice(at: "2026-12-29T17:00:00Z")
        #expect(await device.launchOnline(whole).newChapters.isEmpty)
        #expect(OfficeRepository.asked == [OfficeRepository.listing: 1], "nothing that could hold a chapter has changed")

        OfficeRepository.replace(Self.copy(publishing: [:], sha: "a-correction", size: 1_295_600))
        for _ in 1...2 { #expect(await device.launchOnline(whole).newChapters.isEmpty) }
        #expect(OfficeRepository.asked == [OfficeRepository.listing: 3, Self.file: 1])

        OfficeRepository.replace(Self.copy(publishing: ["ch2": "2026-12-29"]))
        #expect(await device.launchOnline(whole).newChapters[Self.xvi]?.map(\.id) == ["ch2"])
        #expect(OfficeRepository.asked == [OfficeRepository.listing: 4, Self.file: 2])
    }

    @Test("A launch with no network has the news all the same; where the file can't be fetched nothing is kept, and the next read asks again",
          arguments: [.status(503), .offline] as [OfficeRepository.Failure])
    private func aNewChapterWithNoNetwork(failure: OfficeRepository.Failure) async throws {
        let whole = try NewChapterFixture.bundled()
        Self.openRepository(of: whole, xvi: Self.copy(publishing: ["ch2": "2027-03-03"]))
        OfficeRepository.fail(Self.file, failure)
        let device = try ReadersDevice(at: "2027-03-03T17:00:00Z")
        let store = await device.launchOnline(whole)
        #expect(store.liveFetchError == nil && store.newChapters.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: device.kept.path))

        OfficeRepository.fail(Self.file, nil)
        await store.fetchLiveManifest(session: OfficeRepository.session())
        #expect(store.newChapters[Self.xvi]?.map(\.title) == ["Argentina"])
        #expect(OfficeRepository.asked[Self.file] == 2)
        #expect(device.launch(whole).newChapters[Self.xvi]?.map(\.title) == ["Argentina"], "a launch that reads no list")
    }

    @Test("After an update that has the chapter it's news no more, and a copy that holds it is indexed once more, once only")
    func aCoveredChapter() async throws {
        let whole = try NewChapterFixture.bundled()
        let file = Self.copy(publishing: ["ch2": "2027-03-03"])
        Self.openRepository(of: whole, xvi: file)
        let later = Self.manifestWithArgentina(whole, size: file.size)
        for (copy, isMarked) in [(file.contents, true), (NewChapterFixture.header(NewChapterFixture.volumeXVI, NewChapterFixture.linesOfXVI()), false)] {
            let device = try ReadersDevice(at: "2027-03-20T17:00:00Z")
            try device.put(copy, as: Self.xvi)
            #expect(await device.launchOnline(whole).newChapters[Self.xvi]?.count == 1)
            #expect(device.marked.isEmpty)
            let updated = device.launch(later)
            #expect(updated.newChapters.isEmpty)
            #expect(updated.publishedChapters(of: Self.xvi).count == 5, "it's out all the same, for a copy that lacks it")
            #expect(device.marked == (isMarked ? [Self.xvi] : []))
            IndexingPipeline.clearReplacedFileMark(Self.xvi, in: device.volumes)
            let asked = OfficeRepository.asked[Self.file]
            _ = await device.launchOnline(later)
            #expect(device.marked.isEmpty && OfficeRepository.asked[Self.file] == asked, "the file is the one this version was made with")
        }
    }

    // MARK: What follows from the list

    @Test("An export claims the whole series without it until its day, and only with it from then on")
    func theWholeSeries() async throws {
        let (whole, before) = try Self.manifests()
        Self.openRepository(of: whole)
        let device = try ReadersDevice(at: "2026-09-17T16:00:00Z")
        let appState = AppState()
        appState.manifestStore = await device.launchOnline(before)
        let checkedAt = device.now
        func claim(with indexed: [VolumeManifestEntry]) -> AnalyticsProvenance.SeriesCoverage? {
            AnalyticsProvenance.IndexedVolumes(indexedVolumeIds: Set(ids(indexed)), catalog: appState.seriesCatalog).coverage
        }
        #expect(claim(with: before) == .wholeSeries(volumes: before.count, checkedAt: checkedAt))

        device.now = NewVolumeFixture.moment("2026-09-18T04:00:00Z")
        appState.manifestStore.listNewVolumesDue()
        #expect(claim(with: before) == nil)
        #expect(claim(with: whole) == .wholeSeries(volumes: whole.count, checkedAt: checkedAt))
        #expect(appState.catalogedVolumeIds == Set(ids(whole)))

        // With no network, all that this version offers, the new volume among them, and no claim to the series.
        appState.manifestStore = device.launch(before)
        #expect(claim(with: whole) == .offeredByThisVersion(volumes: whole.count))
        #expect(claim(with: before) == nil)
    }

    @Test("Citation Lookup and Add Documents answer its link and its citation from its day, before it's downloaded")
    func citedFromItsDay() async throws {
        let (whole, before) = try Self.manifests()
        Self.openRepository(of: whole)
        let device = try ReadersDevice(at: "2026-09-17T16:00:00Z")
        let store = await device.launchOnline(before)
        let engine = CitationMatchingEngine(manifestStore: store, searchService: nil, pageRangeStore: nil, downloadedVolumeIds: [])
        let parser = CitationParser()
        let addDocuments = CollectionCitationLineResolver(parse: { parser.parse($0) }, match: { try await engine.match(input: $0) })
        let link = "https://history.state.gov/historicaldocuments/frus1981-88v16/d5"
        let citation = HistoryAtStateCitationFormatter().format(
            document: FRUSDocumentMetadata(documentId: "d5", documentNumber: "5", header: "Memorandum of Conversation", dateline: nil),
            volume: FRUSVolumeMetadata(try #require(whole.first { $0.volumeId == Self.xvi })))
        #expect(try await engine.match(input: parser.parse(link)).isEmpty)
        #expect(try await !engine.match(input: parser.parse(citation)).contains { $0.volumeId == Self.xvi })

        device.now = NewVolumeFixture.moment("2026-09-18T04:00:00Z")
        store.listNewVolumesDue()
        for cited in [link, citation] {
            let match = try #require(try await engine.match(input: parser.parse(cited)).first, "\(cited)")
            #expect(match.volumeId == Self.xvi && match.requiresDownload, "\(cited)")
            #expect(match.volumeManifestEntry?.downloadUrl != nil, "\(cited): it's offered for download with no address")
        }
        #expect(await addDocuments.resolve(line: link) == .resolved(volumeId: Self.xvi, documentId: "d5", note: nil))
    }

    @Test("The corrections check finds the Office's later copy of it, as of any volume")
    func corrected() async throws {
        let (whole, before) = try Self.manifests()
        Self.openRepository(of: whole)
        let device = try ReadersDevice(at: "2026-09-18T16:00:00Z")
        let store = await device.launchOnline(before)
        let copy = CopyOnTheDevice(volumeId: Self.xvi, sha: Self.copy().sha, sizeBytes: Self.copy().size)
        func updatable() async throws -> [String] {
            let diff = try #require(store.diffResult)
            return await VolumeUpdateChecker.updatableVolumes(known: diff.known, liveInfoByVolumeId: diff.liveInfoByVolumeId,
                                                              downloadManager: copy).map(\.id)
        }
        #expect(try await updatable().isEmpty)
        OfficeRepository.replace(Self.copy("4b4202a98cb9f68cf8d1b986d2389789e8daea90", size: 1_278_768))
        await store.fetchLiveManifest(session: OfficeRepository.session())
        #expect(try await updatable() == [Self.xvi])
    }

    // MARK: Looking again

    @Test("The app may ask for the list again by itself a day after it last did, whatever came of it")
    func onceADay() async throws {
        let (whole, before) = try Self.manifests()
        Self.openRepository(of: whole)
        let device = try ReadersDevice(at: "2026-09-18T16:00:00Z")
        let store = device.launch(before)
        #expect(store.asksAgain, "an app that opened with no network hasn't asked")
        OfficeRepository.fail(OfficeRepository.listing, .status(503))
        await store.fetchLiveManifest(session: OfficeRepository.session())
        #expect(!store.asksAgain, "a host in trouble would be asked each time the app comes to the front")
        device.now += ManifestStore.askingInterval - 1
        #expect(!store.asksAgain)
        device.now += 1
        #expect(store.asksAgain)
    }

    @Test("A look on a volume's day lists it, and asks for nothing with no network or within a day of the last read")
    func aLookOnItsDay() async throws {
        let (whole, before) = try Self.manifests()
        Self.openRepository(of: whole)
        for isOnline in [false, true] {
            let device = try ReadersDevice(at: "2026-09-17T16:00:00Z")
            let appState = AppState()
            appState.manifestStore = await device.launchOnline(before)
            appState.isOnline = isOnline
            device.now = NewVolumeFixture.moment("2026-09-18T04:00:00Z")
            #expect(!appState.manifestStore.asksAgain)
            appState.lookForNewVolumes()
            #expect(ids(appState.manifestStore.newVolumes) == [Self.xvi], "online: \(isOnline)")
            await Task.yield()
            #expect(!appState.manifestStore.isFetchingLive, "online: \(isOnline)")
        }
        #expect(OfficeRepository.asked == [OfficeRepository.listing: 2, Self.file: 2], "each device's one read, and no more")
    }

    @Test("The app looks as it comes to the front and as a day begins, whatever thread says so, until it's told to stop")
    func theWatch() async throws {
        let center = NotificationCenter(), looks = Tally()
        let watch = NewVolumeWatch(center: center) { looks.count += 1 }
        func looked(_ times: Int) async -> Bool {
            for _ in 0..<500 where looks.count < times { try? await Task.sleep(for: .milliseconds(10)) }
            return looks.count == times
        }
        center.post(name: LanguageAnalysisLifecycle.becameActive, object: nil)
        #expect(await looked(1))
        await Task.detached { center.post(name: .NSCalendarDayChanged, object: nil) }.value
        #expect(await looked(2))
        watch.stop()
        center.post(name: LanguageAnalysisLifecycle.becameActive, object: nil)
        center.post(name: .NSCalendarDayChanged, object: nil)
        try await Task.sleep(for: .milliseconds(50))
        #expect(looks.count == 2)
    }
}

// MARK: - CatalogueListsTests

/// Which of the store's lists each part of the app reads (row L205).
///
/// Until L205, 51 places outside the store each wrote `diffResult?.known ?? bundledEntries` for themselves, and two of them had an empty
/// list in place of the bundled one, so that with no network they took every volume for one that isn't here. A place that reads the
/// bundled list, or the listing's own, leaves out a volume the Office has published since the app was made.
///
/// Version history:
///   1.0 — 2026-12-29 (row L205): initial implementation
@Suite("Which list of volumes each part of the app reads (L205)")
struct CatalogueListsTests {

    /// The places that read the volumes the app was built with, each with what it asks of them.
    private static let readTheBuildsOwn = [
        "FRUSExplorer/App/AppState.swift": "the tags that ship with the app, which it matches to the volumes they were made for",
        "FRUSExplorer/App/FRUSExplorerApp.swift": "a UI test's download queue, which has to be the same on every day",
        "FRUSExplorer/Browser/SubjectIndexView.swift": "how many volumes the subject data that ships with the app was made from",
    ]

    /// Each Swift file of the app and the kit with its code, comments cut, by its path in the repository.
    private static func code() throws -> [(path: String, code: String)] {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let files = AppSourceTree.swiftFiles(in: root)
        try #require(files.count > 500, "the scan reads \(files.count) files")
        return try files.map { file in
            let code = try String(contentsOf: file, encoding: .utf8).components(separatedBy: "\n")
                .map { line in line.range(of: "//").map { String(line[..<$0.lowerBound]) } ?? line }
                .joined(separator: "\n")
            return (String(file.path.dropFirst(root.path.count + 1)), code)
        }
    }

    @Test("The bundled list is read at three places outside the store, for what ships with the app")
    func theBundledList() throws {
        let readers = try Self.code().filter { $0.path != "FRUSExplorer/Models/Manifest/ManifestStore.swift" }
            .compactMap { file -> (String, Int)? in
                let uses = file.code.ranges(of: "bundledEntries").count
                return uses == 0 ? nil : (file.path, uses)
            }
        for (path, uses) in readers {
            #expect(Self.readTheBuildsOwn[path] != nil && uses == 1, """
                \(path) reads the volumes the app was built with, which leaves out one the Office has published since. A list or a \
                count of the volumes a reader can open is `catalogueEntries`, and what a citation can name `citableEntries`. If it \
                speaks of data that ships with the app, name it here with its reason.
                """)
        }
        #expect(Set(readers.map(\.0)) == Set(Self.readTheBuildsOwn.keys))
    }

    @Test("The listing's own list is read by the corrections check alone, and by the store")
    func theListingsOwnList() throws {
        let readers = Set(try Self.code().filter { $0.code.contains("diffResult") }.map(\.path))
        #expect(readers == ["FRUSExplorer/Models/Manifest/ManifestStore.swift", "FRUSExplorer/Settings/KeepingCurrentModel.swift"], """
            With no network there is no listing, so a place that reads it lists nothing, or takes every volume for one that isn't here. \
            Read `catalogueEntries`.
            """)
    }
}
