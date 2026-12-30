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

/// What the app says of a chapter added to a volume that comes out in parts, and where (row L211, the owner's answers 994 and 1008 on).
///
/// `NewChapterCatalogTests` pins which chapters are news and when, and `NewVolumeStoreTests` what the app reads to know. The words here
/// are read whole, with the volumes' real chapters. The days of 2027 are made up.
///
/// Version history:
///   1.0 — 2026-12-29 (row L211): initial implementation
@Suite("New chapters: the note in Browse, the volume's page and the reader (L211)")
@MainActor
struct NewChapterNoticeTests {

    private static let american = Locale(identifier: "en_US")
    private static let xvi = "frus1981-88v16"

    private static func source(_ relative: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(relative), encoding: .utf8)
    }

    /// The bundled catalogue's entry for a volume.
    private static func entry(_ volumeId: String) throws -> VolumeManifestEntry {
        try #require(try testManifestEntries().first { $0.volumeId == volumeId })
    }

    private static func chapter(_ id: String, _ title: String?, _ published: String? = "2027-03-03") -> VolumeChapter {
        VolumeChapter(id: id, title: title, published: published)
    }

    private static let argentina = chapter("ch2", "Argentina"), brazil = chapter("ch4", "Brazil")

    // MARK: - The words

    @Test("The note names the chapter, its volume and the day, and then says what the copy here needs")
    func theNotesWords() throws {
        let volume = try Self.entry(Self.xvi)
        func sentence(_ chapters: [VolumeChapter], _ copy: VolumeCopyState = .differsFromCatalogue) -> String {
            NewChapterNotice.sentence(for: chapters, of: volume, copy: copy, locale: Self.american)
        }
        let published = "The Office of the Historian published the Argentina chapter of “1981–1988, Volume XVI, South America” on March 3, 2027. "
        #expect(sentence([Self.argentina]) == published + "Update the volume to read the chapter.")
        #expect(sentence([Self.argentina], .notOnDevice) == published + "Download the volume to read the chapter.")
        #expect(sentence([Self.argentina], .matchesCatalogue) == published + "Your copy already has the chapter.")
        #expect(sentence([Self.argentina, Self.brazil]) ==
                "The Office of the Historian published the Argentina and Brazil chapters of “1981–1988, Volume XVI, South America” on March 3, 2027. Update the volume to read the chapters.")
        #expect(sentence([Self.argentina, Self.brazil, Self.chapter("ch5", "Chile")], .notOnDevice) ==
                "The Office of the Historian published the Argentina, Brazil, and Chile chapters of “1981–1988, Volume XVI, South America” on March 3, 2027. Download the volume to read the chapters.")
        // Of two days, or of a year alone, the day isn't said.
        #expect(sentence([Self.argentina, Self.chapter("ch4", "Brazil", "2027-06-10")]) ==
                "The Office of the Historian has published the Argentina and Brazil chapters of “1981–1988, Volume XVI, South America.” Update the volume to read the chapters.")
        #expect(sentence([Self.chapter("ch2", "Argentina", "2027")]) ==
                "The Office of the Historian has published the Argentina chapter of “1981–1988, Volume XVI, South America.” Update the volume to read the chapter.")
        // A title that ends in a period keeps its own, and the sentence adds no second one.
        let ended = VolumeManifestEntry(
            volumeId: volume.volumeId, filename: volume.filename, subseries: volume.subseries,
            title: "Foreign Relations of the United States, 1981–1988, Volume XVI, Relations With the U.S.S.R.", dateRange: volume.dateRange,
            publicationDate: volume.publicationDate, status: .partiallyPublished, editors: [], generalEditor: nil, sizeBytes: volume.sizeBytes,
            tags: [])
        #expect(NewChapterNotice.sentence(for: [Self.chapter("ch2", "Argentina", "2027")], of: ended, copy: .notOnDevice, locale: Self.american) ==
                "The Office of the Historian has published the Argentina chapter of “1981–1988, Volume XVI, Relations With the U.S.S.R.” Download the volume to read the chapter.")
        // A chapter of a volume published since the app was made has no title here.
        #expect(sentence([Self.chapter("ch2", nil)]) ==
                "The Office of the Historian published another chapter of “1981–1988, Volume XVI, South America” on March 3, 2027. Update the volume to read the chapter.")
        #expect(sentence([Self.argentina, Self.chapter("ch12", nil)]) ==
                "The Office of the Historian published more chapters of “1981–1988, Volume XVI, South America” on March 3, 2027. Update the volume to read the chapters.")
    }

    @Test("The page says that the chapter came out and how to get it, and then what works and what waits")
    func thePagesWords() {
        func missing(_ chapters: [VolumeChapter]) -> String { NewChapterNotice.missingLine(chapters, locale: Self.american) }
        func page(_ chapters: [VolumeChapter]) -> String { NewChapterNotice.pageLine(chapters, locale: Self.american) }
        let june = Self.chapter("ch4", "Brazil", "2027-06-10")
        #expect(missing([Self.argentina]) == "The Argentina chapter came out on March 3, 2027. Update the volume to read the chapter.")
        #expect(missing([Self.argentina, Self.brazil]) ==
                "The Argentina and Brazil chapters came out on March 3, 2027. Update the volume to read the chapters.")
        #expect(missing([Self.argentina, june]) ==
                "The Argentina and Brazil chapters came out after you downloaded the volume. Update the volume to read the chapters.")
        #expect(missing([Self.chapter("ch2", nil)]) == "Another chapter came out on March 3, 2027. Update the volume to read the chapter.")

        let one = " You can read it, search it by keyword, and cite it now. Meaning searches, Series Maps, and Subjects will include it after an app update."
        let several = " You can read them, search them by keyword, and cite them now. Meaning searches, Series Maps, and Subjects will include them after an app update."
        #expect(page([Self.argentina]) == "The Argentina chapter came out on March 3, 2027, after your version of the app." + one)
        #expect(page([Self.argentina, Self.brazil]) == "The Argentina and Brazil chapters came out on March 3, 2027, after your version of the app." + several)
        #expect(page([Self.argentina, june]) == "The Argentina and Brazil chapters came out after your version of the app." + several)
        #expect(page([Self.chapter("ch2", nil), Self.chapter("ch4", nil)]) == "More chapters came out on March 3, 2027, after your version of the app." + several)
        // What the page of a new volume says of the volume, but for what it is.
        #expect(NewVolumeNotice.pageLine(day: PublicationDay("2027-03-03"), locale: Self.american)
                == page([Self.argentina]).replacingOccurrences(of: "The Argentina chapter", with: "This volume"))
    }

    // MARK: - Which news, and once

    /// The news to show, as what it names: a volume, or a volume's chapters.
    private static func next(volumes: [String] = [], chapters: [String: [VolumeChapter]] = [:], days: [String: String] = [:],
                             missing: Set<String> = [], done: Set<String> = []) throws -> (named: String, ids: [String])? {
        let entries = try testManifestEntries()
        let news = SeriesNews.next(volumes: entries.filter { volumes.contains($0.volumeId) }, chapters: chapters,
                                   day: { days[$0].flatMap { PublicationDay($0) } }, entry: { id in entries.first { $0.volumeId == id } },
                                   missing: { _ in missing }, done: done)
        return news.map { news in
            (news.volume.volumeId + (news.chapters.map { ": " + $0.map(\.id).joined(separator: " ") } ?? ""), news.ids)
        }
    }

    @Test("The chapters of one volume are told together, the ones this copy lacks where it lacks any, and all are done with at once")
    func chaptersTogether() throws {
        let chapters = [Self.xvi: [Self.argentina, Self.brazil]]
        let both = ["published-frus1981-88v16-ch2", "published-frus1981-88v16-ch4"]
        #expect(try Self.next(chapters: chapters, missing: ["ch2", "ch4"])?.named == "frus1981-88v16: ch2 ch4")
        #expect(try Self.next(chapters: chapters)?.named == "frus1981-88v16: ch2 ch4", "not on this device, or a copy that has them")
        // The reader has had Argentina from Check for Corrections, and Brazil came after.
        let partly = try #require(try Self.next(chapters: chapters, missing: ["ch4"]))
        #expect(partly.named == "frus1981-88v16: ch4")
        #expect(partly.ids == both, "Argentina is in the reader's copy, so it's no news once this is closed")
        #expect(try Self.next(chapters: chapters, missing: ["ch2", "ch4"], done: [both[0]])?.named == "frus1981-88v16: ch4", "closed when Argentina came")
        #expect(try Self.next(chapters: chapters, done: Set(both)) == nil)
    }

    @Test("The newest day comes first, whether it's a volume's or a chapter's")
    func theNewestFirst() throws {
        let chapters = [Self.xvi: [Self.argentina], "frus1977-80v27": [Self.chapter("ch9", "United Kingdom", "2027-06-10")]]
        let days = ["frus1989-92v31": "2027-05-01"], volumes = ["frus1989-92v31"]
        var done: Set<String> = [], told: [String] = []
        while let news = try Self.next(volumes: volumes, chapters: chapters, days: days, done: done) {
            told.append(news.named)
            done.formUnion(news.ids)
            try #require(told.count < 5)
        }
        #expect(told == ["frus1977-80v27: ch9", "frus1989-92v31", "frus1981-88v16: ch2"])
        // Two of one day go in the catalogue's order.
        #expect(try Self.next(chapters: [Self.xvi: [Self.argentina], "frus1977-80v27": [Self.chapter("ch9", "United Kingdom")]])?.named == "frus1977-80v27: ch9")
    }

    @Test("A volume that is new itself is told of whole, with the chapters it has gained by then")
    func aNewVolumeWithALaterChapter() throws {
        let news = try #require(try Self.next(volumes: [Self.xvi], chapters: [Self.xvi: [Self.argentina]], days: [Self.xvi: "2026-09-18"]))
        #expect(news.named == Self.xvi)
        #expect(news.ids == ["published-frus1981-88v16", "published-frus1981-88v16-ch2"])
        #expect(try Self.next(volumes: [Self.xvi], chapters: [Self.xvi: [Self.argentina]], days: [Self.xvi: "2026-09-18"],
                              done: ["published-frus1981-88v16"])?.named == "frus1981-88v16: ch2", "a reader told of the volume before the chapter came")
    }

    @Test("A new reader's first run marks the chapters out by then with the volumes")
    func theFirstRun() throws {
        #expect(SeriesNews.ids(volumes: [try Self.entry("frus1989-92v31")], chapters: [Self.xvi: [Self.argentina, Self.brazil], "frus1977-80v27": [Self.chapter("ch9", nil)]])
                == ["published-frus1989-92v31", "published-frus1977-80v27-ch9", "published-frus1981-88v16-ch2", "published-frus1981-88v16-ch4"])
    }

    @Test("A later version's note of the same chapters isn't shown to a reader who has been told of every one")
    func toldOnce() throws {
        let note = WhatsNewNote(id: "1.2-v16", version: "1.2", kind: .documentsAdded, volumeId: Self.xvi, chapters: ["Argentina", "Brazil"], feature: nil)
        let chapters = try Self.entry(Self.xvi).chapters ?? []
        func shows(_ done: Set<String>) -> Bool {
            WhatsNewRules.current(in: [note], done: done, isShowable: { _ in true }, chapters: { _ in chapters }) != nil
        }
        #expect(shows([]))
        #expect(shows([NewChapterNotice.id(for: "ch2", of: Self.xvi)]), "the reader hasn't heard of Brazil")
        #expect(!shows([NewChapterNotice.id(for: "ch2", of: Self.xvi), NewChapterNotice.id(for: "ch4", of: Self.xvi)]))
        #expect(shows([NewVolumeNotice.id(for: Self.xvi)]), "the volume's own news is another thing")
        // A note that names what the volume's list doesn't, such as documents restored to a whole volume, has only its own identifier.
        let restored = WhatsNewNote(id: "1.2-v13", version: "1.2", kind: .documentsAdded, volumeId: "frus1981-88v13", chapters: ["Haiti"], feature: nil)
        #expect(!WhatsNewRules.isDone(restored, done: [], chapters: { _ in [] }) && WhatsNewRules.isDone(restored, done: ["1.2-v13"]))
    }

    // MARK: - The copy on this device

    @Test("A copy lacks the chapters that are out and that it doesn't hold; one that says nothing of chapters lacks the new ones alone")
    func theCopysState() {
        let ecuador = Self.chapter("ch7", "Ecuador", "2026-09-18"), out = [Self.argentina, ecuador]
        func state(_ held: Set<String>?, new: [VolumeChapter] = [Self.argentina]) -> VolumeChapterState { .here(out: out, new: new, held: held) }
        #expect(state(["ch7"]).missingIds == ["ch2"])
        #expect(state(["ch7"]).copy(for: [Self.argentina]) == .differsFromCatalogue)
        #expect(state(["ch2", "ch7"]).missing.isEmpty)
        #expect(state(["ch2", "ch7"]).copy(for: [Self.argentina]) == .matchesCatalogue)
        #expect(state(["ch7"], new: []).missingIds == ["ch2"], "a version that has the chapter's data, over an older copy")
        for held in [nil, []] as [Set<String>?] {
            #expect(state(held).missingIds == ["ch2"])
            #expect(state(held, new: []).missing.isEmpty, "there's no telling which it lacks")
        }
        #expect(VolumeChapterState(new: [Self.argentina]).copy(for: [Self.argentina]) == .notOnDevice)
    }

    @Test("A copy's beginning is read once, and again when another copy takes its place")
    func readOnce() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("copy-\(UUID().uuidString).xml")
        defer { try? FileManager.default.removeItem(at: file) }
        let copies = ChaptersInCopies(), volume = NewChapterFixture.volumeXVI, day = Date(timeIntervalSince1970: 1_800_000_000)
        func put(_ lines: String, modified: Date) throws {
            try NewChapterFixture.header(volume, lines).write(to: file)
            try FileManager.default.setAttributes([.modificationDate: modified], ofItemAtPath: file.path)
        }
        #expect(copies.chapters(inFileAt: file) == nil)
        try put("<change corresp=\"#ch7\" status=\"published\" when=\"2026-09-18\"/>", modified: day)
        #expect(copies.chapters(inFileAt: file) == ["ch7"])
        try put("<change corresp=\"#ch8\" status=\"published\" when=\"2026-09-18\"/>", modified: day)
        #expect(copies.chapters(inFileAt: file) == ["ch7"], "a file of the same size and time is the one it read")
        try put("<change corresp=\"#ch8\" status=\"published\" when=\"2026-09-18\"/>", modified: day.addingTimeInterval(1))
        #expect(copies.chapters(inFileAt: file) == ["ch8"])
    }

    @Test("The app's state follows the copy: before the update, while the volume isn't here, and once the new file is in place")
    func theAppsState() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("new-chapters-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let kept = folder.appendingPathComponent("new-volumes.json"), file = folder.appendingPathComponent("\(Self.xvi).xml")
        let volume = NewChapterFixture.volumeXVI
        var catalogue = NewVolumeCatalog()
        let withArgentina = NewChapterFixture.header(volume, NewChapterFixture.linesOfXVI(publishing: ["ch2": "2027-03-03"]))
        catalogue.keepChapters(of: NewChapterFixture.file(volume, sizeBytes: 2_300_000), header: withArgentina, for: volume)
        catalogue.save(to: kept)

        let appState = AppState(), store = ManifestStore(bundledEntries: try NewChapterFixture.bundled())
        store.now = { NewChapterFixture.noon("2027-03-03") }
        store.openNewVolumes(keptIn: kept, volumesDirectory: folder)
        appState.manifestStore = store
        appState.downloadManager = DownloadManager(volumesDirectory: folder, onStateChanged: { _ in },
                                                   preferences: try #require(UserDefaults(suiteName: "frus.test.newChapters.\(UUID().uuidString)")))

        #expect(appState.chapterState(of: Self.xvi) == VolumeChapterState(new: [Self.argentina]))
        #expect(appState.seriesNews(done: [])?.chapters == [Self.argentina])
        #expect(NewVolumeLine.isShown(for: Self.xvi, in: appState))
        #expect(appState.documentCount(ofVolume: Self.xvi) == nil, "the app's count is of the chapters it was made with")
        let counts = appState.administrationProfilesStore, other = try #require(counts.documentCount(forVolumeId: "frus1977-80v27"))
        #expect(appState.documentCount(ofVolume: "frus1977-80v27") == other)
        #expect(appState.chapterState(of: "frus1977-80v27") == VolumeChapterState(), "not here, and nothing new in it")
        #expect(!NewVolumeLine.isShown(for: "frus1977-80v27", in: appState) && !NewVolumeLine.isShown(for: "frus1861", in: appState))

        try NewChapterFixture.header(volume, NewChapterFixture.linesOfXVI()).write(to: file)
        appState.volumeFilesDidChange()
        #expect(appState.chapterState(of: Self.xvi).missing == [Self.argentina])
        #expect(appState.chapterState(of: Self.xvi).copy(for: [Self.argentina]) == .differsFromCatalogue)

        try withArgentina.write(to: file)
        #expect(appState.chapterState(of: Self.xvi) == VolumeChapterState(new: [Self.argentina], isHere: true))
        #expect(NewVolumeLine.isShown(for: Self.xvi, in: appState), "what waits for an app update still does")
    }

    // MARK: - The reader

    /// A copy of Volume XVI in the Office's form: Argentina still to come, a published chapter that holds one document back, and front
    /// matter.
    private static let copy = Data("""
        <TEI><teiHeader/><text><front><div type="section-pending" xml:id="preface"><head>Preface</head></div></front><body>
        <div n="2" type="chapter-pending" xml:id="ch2"><head>Argentina</head>
        <div n="31" subtype="historical-document" type="document-pending" xml:id="d31"><head>Document 31</head></div>
        <div n="32" subtype="historical-document" type="document-pending" xml:id="d32"><head>Document 32</head></div></div>
        <div n="7" type="chapter" xml:id="ch7"><head>Ecuador</head>
        <div n="368" type="document" xml:id="d368"><head>368. Telegram</head></div>
        <div n="369" type="document-pending" xml:id="d369"><head>Document 369</head></div></div></body></text></TEI>
        """.utf8)

    @Test("A placeholder's chapter is the one still to come that holds it")
    func thePlaceholdersChapter() {
        func chapter(_ documentId: String, _ data: Data = Self.copy) -> String? { DocumentInCopy.chapterToCome(holding: documentId, in: data) }
        #expect(chapter("d31") == "ch2" && chapter("d32") == "ch2")
        #expect(chapter("d368") == nil, "a document the copy holds")
        #expect(chapter("d369") == nil, "one held back in a chapter that is out")
        #expect(chapter("d999") == nil)
        #expect(chapter("ch2") == nil && chapter("preface") == nil)
        #expect(chapter("d31", Data("<body><div type=\"document-pending\" xml:id=\"d31\"/></body>".utf8)) == nil)
        #expect(DocumentInCopy.chapterToCome(holding: "d31", inFileAt: URL(fileURLWithPath: "/nonexistent/v.xml")) == nil)
    }

    @Test("Once its chapter is out, the reader says that the copy is older than the document, and offers the update")
    func theReadersOutcome() async throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("copy-\(UUID().uuidString).xml")
        try Self.copy.write(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        // The catalogue's file is this very copy, so nothing but the chapter says that the document is out.
        func outcome(_ documentId: String, _ missing: Set<String>, inCopy: DocumentInCopy? = nil) async -> DocumentCopyOutcome {
            await DocumentCopyCheck.outcome(documentId: documentId, volumeId: Self.xvi, inCopy: inCopy, catalogueSize: Self.copy.count,
                                            fileURL: file, chaptersMissing: missing)
        }
        #expect(await outcome("d31", []) == .readAsUsual, "the Office's own notice, while the chapter is still to come")
        #expect(await outcome("d31", ["ch2"]) == .notInYourCopy)
        #expect(await outcome("d31", ["ch4"]) == .readAsUsual, "another chapter came out, and this one is still to come")
        #expect(await outcome("d368", ["ch2"]) == .readAsUsual)
        #expect(await outcome("d999", ["ch2"], inCopy: .absent) == .notFound)
        for page in ["FRUSExplorer/DocumentView/DocumentView.swift", "FRUSExplorer/App/MacDocumentView.swift"] {
            #expect(try Self.source(page).contains("chaptersMissing: appState.chapterState(of: entry.volumeId).missingIds)"), "\(page)")
        }
    }

    // MARK: - Where they stand

    @Test("The row offers the update, or the volume's page, and every row that counts a volume's documents leaves out a count that is no longer true")
    func whereTheyStand() throws {
        let row = try Self.source("FRUSExplorer/Browser/WhatsNewRow.swift")
        #expect(row.contains("offer: .of(.documentsAdded, copy: copy), entry: volume)"))
        #expect(WhatsNewOffer.of(.documentsAdded, copy: .differsFromCatalogue) == .update)
        // A subseries' total alone reads the data's count as it is: a sum over its volumes, short by the new chapter until an update.
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let readers = try AppSourceTree.swiftFiles(in: root).filter { file in
            try String(contentsOf: file, encoding: .utf8).split(separator: "\n").contains {
                $0.contains(".documentCount(forVolumeId: ") && !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//")
            }
        }
        #expect(Set(readers.map(\.lastPathComponent)) == ["SeriesNews.swift", "SubseriesDirectoryView.swift"])
    }
}
