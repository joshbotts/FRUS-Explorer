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

/// What the app says of a volume the Office of the Historian has published since the app was made (row L205): the note in Browse, and
/// the line on the volume's page.
///
/// ## What these pin
/// - **The words,** joined as the row and the page show them, with the bundled entries of two volumes: one that came out in parts,
///   and one that came out whole. They are the owner's (answer 988 for the note). A change to them is a reason to bring these to the
///   new text (plan of record decision 9), not a reason to keep the old.
/// - **Which volume the note tells of,** and that it's told once: not again on this device, nor by a later version's own note of the
///   same volume, nor to a reader who has just met the app.
/// - **Where they stand:** the note before a version's own, and the line on both platforms' page of a volume, for a new volume alone.
///
/// Version history:
///   1.0 — 2026-12-29 (row L205): initial implementation
@Suite("New volumes: the note in Browse, and the line on the volume's page (L205)")
struct NewVolumeNoticeTests {

    private static let american = Locale(identifier: "en_US")

    private static func source(_ relative: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent(relative), encoding: .utf8)
    }

    /// The bundled catalogue's entry for a volume.
    private static func entry(_ volumeId: String) throws -> VolumeManifestEntry {
        try #require(try testManifestEntries().first { $0.volumeId == volumeId })
    }

    // MARK: - The words

    @Test("The note's words, joined, for a volume that came out in parts and one that came out whole")
    func theNotesWords() throws {
        let xvi = try Self.entry("frus1981-88v16"), start = try Self.entry("frus1989-92v31")
        #expect(NewVolumeNotice.title == "New in the series")
        func sentence(_ volume: VolumeManifestEntry, _ day: String?, isHere: Bool = false) -> String {
            NewVolumeNotice.sentence(for: volume, day: day.flatMap { PublicationDay($0) }, isHere: isHere, locale: Self.american)
        }
        #expect(sentence(xvi, "2026-09-18") ==
                "The Office of the Historian published part of “1981–1988, Volume XVI, South America” on September 18, 2026. Download the volume to read it.")
        #expect(sentence(start, "2025-09-30") ==
                "The Office of the Historian published “1989–1992, Volume XXXI, START I, 1989–1991” on September 30, 2025. Download the volume to read it.")
        // A reader who has the file already isn't told to download it.
        #expect(sentence(xvi, "2026-09-18", isHere: true) ==
                "The Office of the Historian published part of “1981–1988, Volume XVI, South America” on September 18, 2026.")
        // An older volume that comes to the Office's repository late, whose file gives its year alone.
        #expect(sentence(start, "2025") ==
                "The Office of the Historian has published “1989–1992, Volume XXXI, START I, 1989–1991.” Download the volume to read it.")
        #expect(sentence(start, nil, isHere: true) ==
                "The Office of the Historian has published “1989–1992, Volume XXXI, START I, 1989–1991.”")
        // A title that ends in a period keeps its own, and the sentence adds no second one.
        let ended = VolumeManifestEntry(
            volumeId: start.volumeId, filename: start.filename, subseries: start.subseries,
            title: "Foreign Relations of the United States, 1989–1992, Volume VII, Relations With the U.S.S.R.", dateRange: start.dateRange,
            publicationDate: start.publicationDate, status: .published, editors: [], generalEditor: nil, sizeBytes: start.sizeBytes, tags: [])
        #expect(sentence(ended, nil) ==
                "The Office of the Historian has published “1989–1992, Volume VII, Relations With the U.S.S.R.” Download the volume to read it.")
        #expect(WhatsNewCopy.button(for: .showVolume) == "View Volume")
    }

    @Test("The page's words, with the day and without")
    func thePagesWords() {
        #expect(NewVolumeNotice.pageLine(day: PublicationDay("2026-09-18"), locale: Self.american) ==
                "This volume came out on September 18, 2026, after your version of the app. You can read it, search it by keyword, and cite it now. Meaning searches, Series Maps, and Subjects will include it after an app update.")
        for day in [PublicationDay("2026"), nil] {
            #expect(NewVolumeNotice.pageLine(day: day, locale: Self.american) ==
                    "This volume is newer than your version of the app. You can read it, search it by keyword, and cite it now. Meaning searches, Series Maps, and Subjects will include it after an app update.")
        }
    }

    // MARK: - Which volume, and once

    @Test("The volume with the newest day comes first, then the others, each until the device is done with it")
    func whichVolume() throws {
        let volumes = try ["frus1977-80v27", "frus1981-88v16", "frus1989-92v31"].map(Self.entry)
        let days = ["frus1977-80v27": "2025-08-22", "frus1981-88v16": "2026-09-18", "frus1989-92v31": "2025-09-30"]
        func next(_ done: Set<String> = [], of volumes: [VolumeManifestEntry] = volumes, days: [String: String] = days) -> String? {
            SeriesNews.next(volumes: volumes, chapters: [:], day: { days[$0].flatMap { PublicationDay($0) } }, entry: { _ in nil },
                            missing: { _ in [] }, done: done)?.volume.volumeId
        }
        #expect(next() == "frus1981-88v16")
        #expect(next(["published-frus1981-88v16"]) == "frus1989-92v31")
        #expect(next(["published-frus1981-88v16", "published-frus1989-92v31"]) == "frus1977-80v27")
        #expect(next(Set(volumes.map { NewVolumeNotice.id(for: $0.volumeId) })) == nil)
        #expect(next(["frus1981-88v16"]) == "frus1981-88v16", "a version's note can have any identifier but one of these")
        // Two on one day go in the catalogue's order, and one with no day comes last.
        #expect(next(days: ["frus1981-88v16": "2026-09-18", "frus1989-92v31": "2026-09-18"]) == "frus1981-88v16")
        #expect(next(["published-frus1981-88v16"], days: ["frus1989-92v31": "2025-09-30"]) == "frus1989-92v31")
        #expect(next(of: []) == nil)
    }

    @Test("A later version's note of the same volume isn't shown to a reader who has been told of it, and its note of new chapters is")
    func toldOnce() {
        func note(_ id: String, _ kind: WhatsNewNote.Kind, _ volume: String) -> WhatsNewNote {
            WhatsNewNote(id: id, version: "1.2", kind: kind, volumeId: volume, chapters: kind == .documentsAdded ? ["Chile"] : nil, feature: nil)
        }
        let added = note("1.2-v16", .volumeAdded, "frus1981-88v16"), chapters = note("1.2-v16-chile", .documentsAdded, "frus1981-88v16"),
            other = note("1.2-v28", .volumeAdded, "frus1981-88v28")
        let done: Set<String> = [NewVolumeNotice.id(for: "frus1981-88v16")]
        func current(_ notes: [WhatsNewNote], _ done: Set<String>) -> String? {
            WhatsNewRules.current(in: notes, done: done, isShowable: { _ in true })?.id
        }
        #expect(current([added, chapters, other], []) == "1.2-v16")
        #expect(current([added, chapters, other], done) == "1.2-v16-chile")
        #expect(current([added, other], done) == "1.2-v28")
        #expect(current([added], done) == nil)
    }

    @Test("A new reader's first run marks the volumes it already lists, so none shows them as news")
    func theFirstRun() throws {
        let onboarding = try Self.source("FRUSExplorer/Onboarding/OnboardingView.swift")
        let completion = try #require(onboarding.range(of: "private func completeOnboarding()"))
        #expect(onboarding[completion.upperBound...].prefix(2_200).contains(
            "WhatsNewLedger.markDone(SeriesNews.ids(volumes: appState.manifestStore.newVolumes, chapters: appState.manifestStore.newChapters))"))
        #expect(SeriesNews.ids(volumes: [try Self.entry("frus1981-88v16")], chapters: [:]) == [NewVolumeNotice.id(for: "frus1981-88v16")])
    }

    // MARK: - Where they stand

    @Test("The row shows a new volume before what a version brings, and offers its page")
    func beforeAVersionsNotes() throws {
        let row = try Self.source("FRUSExplorer/Browser/WhatsNewRow.swift")
        let volume = try #require(row.range(of: "if let news = appState.seriesNews(done: done) {")), version = try #require(row.range(of: "WhatsNewRules.current("))
        #expect(volume.lowerBound < version.lowerBound)
        #expect(row[volume.upperBound..<version.lowerBound].contains("offer: .showVolume"))
        #expect(row.range(of: "guard !Self.isHidden, appState.isBootComplete").map { $0.lowerBound < volume.lowerBound } == true,
                "a UI test or a capture would show a volume published since the build was made")
    }

    @Test("Both platforms' page of a volume has the line, for a new volume alone")
    @MainActor
    func onBothPages() throws {
        for page in ["FRUSExplorer/Browser/VolumeView.swift", "FRUSExplorer/App/MacCorpusBrowserWindow.swift"] {
            let text = try Self.source(page)
            #expect(text.contains("if NewVolumeLine.isShown(for: volume.volumeId, in: appState) {"), "\(page)")
            #expect(text.contains("NewVolumeLine(volumeId: volume.volumeId)"), "\(page)")
        }
        let store = ManifestStore(bundledEntries: try testManifestEntries().filter { $0.volumeId != "frus1981-88v16" })
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("new-volume-line-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        var catalog = NewVolumeCatalog()
        catalog.keep(NewVolumeRecord(of: NewVolumeFixture.file(), header: NewVolumeFixture.header()), at: Date())
        catalog.save(to: folder.appendingPathComponent("new-volumes.json"))
        store.now = { NewVolumeFixture.moment("2026-09-18T16:00:00Z") }
        store.openNewVolumes(keptIn: folder.appendingPathComponent("new-volumes.json"), volumesDirectory: folder)
        let appState = AppState()
        appState.manifestStore = store
        #expect(NewVolumeLine.isShown(for: "frus1981-88v16", in: appState))
        #expect(!NewVolumeLine.isShown(for: "frus1981-88v41", in: appState))
    }
}
