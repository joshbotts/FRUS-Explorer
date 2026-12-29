// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif

// MARK: - NewChapterFixture

/// Volumes that come out in parts, and what the beginnings of their files say of their chapters, for the suites of row L211.
enum NewChapterFixture {

    /// `frus1981-88v16` as `manifest.json` gives it: four chapters of eleven out, all on the volume's own day.
    static let volumeXVI = volume("frus1981-88v16", sizeBytes: 1_295_502, chapters: [
        ("ch1", "South America Region", nil), ("ch2", "Argentina", nil), ("ch3", "Bolivia", nil), ("ch4", "Brazil", nil),
        ("ch5", "Chile", nil), ("ch6", "Colombia", nil), ("ch7", "Ecuador", "2026-09-18"), ("ch8", "Paraguay", "2026-09-18"),
        ("ch9", "Peru", nil), ("ch10", "Uruguay", "2026-09-18"), ("ch11", "Venezuela", "2026-09-18"),
    ])

    /// `frus1977-80v27` as `manifest.json` gives it. Its ninth chapter is in its text, and in no line of its header.
    static let volumeXXVII = volume("frus1977-80v27", sizeBytes: 1_925_322, chapters: [
        ("ch1", "Western Europe Region", nil), ("ch2", "Canada", "2025-08-22"), ("ch3", "Federal Republic of Germany", "2025-08-22"),
        ("ch4", "France", nil), ("ch5", "Italy", nil), ("ch6", "Nordic Countries", "2025-08-22"), ("ch7", "Portugal", nil),
        ("ch8", "Spain", nil), ("ch9", "United Kingdom", nil),
    ])

    /// The bundled list with Volume XVI as it stood before the Office added any chapter to it, so that a suite that adds one stands
    /// when a release has taken it in. `VolumeChapterParserTests` alone pins what the list that ships says.
    static func bundled() throws -> [VolumeManifestEntry] {
        try testManifestEntries().map { entry in
            guard entry.volumeId == volumeXVI.volumeId else { return entry }
            return made(from: entry, sizeBytes: volumeXVI.sizeBytes, chapters: volumeXVI.chapters)
        }
    }

    /// `entry` with other chapters, in a file of another size.
    static func made(from entry: VolumeManifestEntry, sizeBytes: Int, chapters: [VolumeChapter]?) -> VolumeManifestEntry {
        VolumeManifestEntry(
            volumeId: entry.volumeId, filename: entry.filename, subseries: entry.subseries, title: entry.title, dateRange: entry.dateRange,
            publicationDate: entry.publicationDate, status: .partiallyPublished, editors: entry.editors, generalEditor: entry.generalEditor,
            sizeBytes: sizeBytes, tags: entry.tags, chapters: chapters)
    }

    /// A volume that comes out in parts, or one that is out whole where `chapters` is `nil`.
    static func volume(_ volumeId: String, sizeBytes: Int,
                       chapters: [(id: String, title: String?, published: String?)]?) -> VolumeManifestEntry {
        VolumeManifestEntry(
            volumeId: volumeId, filename: "\(volumeId).xml", subseries: frusSubseries(from: "\(volumeId).xml") ?? "",
            title: "Foreign Relations of the United States, \(volumeId)", dateRange: DateRange(earliest: nil, latest: nil),
            publicationDate: "2026", status: chapters == nil ? .published : .partiallyPublished, editors: [], generalEditor: nil,
            sizeBytes: sizeBytes, tags: [],
            chapters: chapters?.map { VolumeChapter(id: $0.id, title: $0.title, published: $0.published) })
    }

    /// A copy of a volume's file, as the listing names it: its size in the place of its hash too, since no two here are alike.
    static func file(_ volume: VolumeManifestEntry, sizeBytes: Int) -> NewlyAvailableVolume {
        NewVolumeFixture.file(volume.volumeId, sha: "copy-\(sizeBytes)", sizeBytes: sizeBytes)
    }

    /// The same copy as an entry of the listing.
    static func listed(_ volume: VolumeManifestEntry, sizeBytes: Int) -> GitHubLiveEntry {
        GitHubLiveEntry(name: volume.filename, size: sizeBytes, downloadUrl: file(volume, sizeBytes: sizeBytes).downloadUrl,
                        sha: "copy-\(sizeBytes)")
    }

    /// The beginning of a volume's file whose publication lines are `lines`.
    static func header(_ volume: VolumeManifestEntry, _ lines: String, status: String = "partially-published") -> Data {
        Data("""
            <TEI><teiHeader><fileDesc><titleStmt><title type="complete">\(volume.title)</title></titleStmt>
            <publicationStmt><idno type="frus">\(volume.volumeId)</idno></publicationStmt></fileDesc>
            <revisionDesc status="\(status)">\(lines)</revisionDesc></teiHeader></TEI>
            """.utf8)
    }

    /// Volume XVI's publication lines as they stand, with the lines of `changed` chapters in the Office's own form for one it has
    /// published.
    static func linesOfXVI(publishing changed: [String: String] = [:]) -> String {
        let published = ["ch7", "ch8", "ch10", "ch11"]
        return "<change corresp=\"#frus1981-88v16\" status=\"published\" when=\"2026-09-18\"/>" + (1...11).map { number in
            let id = "ch\(number)"
            if let when = changed[id] ?? (published.contains(id) ? "2026-09-18" : nil) {
                return "<change corresp=\"#\(id)\" status=\"published\" when=\"\(when)\"/>"
            }
            return "<change corresp=\"#\(id)\" from=\"2022\" status=\"being-cleared\"\(id == "ch2" ? " to=\"2026\"" : "")/>"
        }.joined()
    }

    /// A noon in Washington on a day.
    static func noon(_ day: String) -> Date { NewVolumeFixture.moment("\(day)T17:00:00Z") }
}

// MARK: - NewChapterCatalogTests

/// When the app has a new chapter to tell of (row L211, the owner's answer 994): never for a correction, and for a chapter from the
/// Office of the Historian's own day.
///
/// The days of 2027 are made up. Everything the Office has published so far is as its files say.
///
/// Version history:
///   1.0 — 2026-12-29 (row L211): initial implementation
@Suite("New chapters: what a changed file says, and what is news (L211)")
struct NewChapterCatalogTests {

    private typealias Fixture = NewChapterFixture

    /// A day long after every one here.
    private let muchLater = Fixture.noon("2029-01-02")

    /// A catalogue that has read one changed file of `volume`.
    private func catalogue(_ volume: VolumeManifestEntry, _ lines: String, sizeBytes: Int = 2_300_000) -> NewVolumeCatalog {
        var catalogue = NewVolumeCatalog()
        catalogue.keepChapters(of: Fixture.file(volume, sizeBytes: sizeBytes), header: Fixture.header(volume, lines), for: volume)
        return catalogue
    }

    // MARK: Corrections

    /// The publication lines of the two volumes the Office has begun since August 2025, in each form they have had, with the size of
    /// the first copy of the file that had them (the corpus's history to `e971439bc`): every one of the 17 copies had one of these.
    static let everyFormSoFar: [(volume: VolumeManifestEntry, sizeBytes: Int, lines: String)] = [
        (NewChapterFixture.volumeXVI, 1_275_611, """
            <change corresp="#frus1981-88v16" status="published" when="2026-09-18"/> <change corresp="#ch1" status="being-cleared"/>
            <change corresp="#ch2" status="being-cleared"/> <change corresp="#ch3" status="being-cleared"/>
            <change corresp="#ch4" status="being-cleared"/> <change corresp="#ch5" status="being-cleared"/>
            <change corresp="#ch6" status="being-cleared"/> <change corresp="#ch7" status="published" when="2026-09-18"/>
            <change corresp="#ch8" status="published" when="2026-09-18"/> <change corresp="#ch9" status="being-cleared"/>
            <change corresp="#ch10" status="published" when="2026-09-18"/> <change corresp="#ch11" status="published" when="2026-09-18"/>
            """),
        (NewChapterFixture.volumeXVI, 1_277_991, """
            <change corresp="#frus1981-88v16" status="published" when="2026-09-18"/> <change corresp="#ch1" status="being-cleared" from="2022"/>
            <change corresp="#ch2" status="being-cleared" from="2022" to="2026"/> <change corresp="#ch3" status="being-cleared" from="2022"/>
            <change corresp="#ch4" status="being-cleared" from="2022"/> <change corresp="#ch5" status="being-cleared" from="2022"/>
            <change corresp="#ch6" status="being-cleared" from="2022"/> <change corresp="#ch7" status="published" when="2026-09-18"/>
            <change corresp="#ch8" status="published" when="2026-09-18"/> <change corresp="#ch9" status="being-cleared" from="2022"/>
            <change corresp="#ch10" status="published" when="2026-09-18"/> <change corresp="#ch11" status="published" when="2026-09-18"/>
            """),
        (NewChapterFixture.volumeXVI, 1_282_327, NewChapterFixture.linesOfXVI()),
        (NewChapterFixture.volumeXXVII, 1_925_461, """
            <change corresp="#frus1977-80v27" status="published" when="2025-08-22"/> <change corresp="#ch1" from="2013" status="being-cleared"/>
            <change corresp="#ch2" status="published" when="2025-08-22"/> <change corresp="#ch3" status="published" when="2025-08-22"/>
            <change corresp="#ch4" from="2013" status="being-cleared"/> <change corresp="#ch5" from="2013" status="being-cleared"/>
            <change corresp="#ch6" status="published" when="2025-08-22"/> <change corresp="#ch7" from="2013" status="being-cleared"/>
            <change corresp="#ch8" from="2013" status="being-cleared"/>
            """),
    ]

    @Test("No correction the Office has made to a volume that comes out in parts looks like a new chapter", arguments: 0..<4)
    func aCorrectionIsNoNews(form: Int) {
        let (volume, sizeBytes, lines) = Self.everyFormSoFar[form]
        var catalogue = NewVolumeCatalog()
        let listed = [Fixture.listed(volume, sizeBytes: sizeBytes)]
        let toRead = catalogue.unreadParts(of: [volume], among: listed)
        #expect(toRead.map(\.filename) == [volume.filename], "its size isn't the manifest's, so its beginning is read")
        for file in toRead { catalogue.keepChapters(of: file, header: Fixture.header(volume, lines), for: volume) }
        #expect(catalogue.newChapters(in: volume, by: muchLater).isEmpty)
        #expect(catalogue.unreadParts(of: [volume], among: listed).isEmpty, "and once only, though nothing in it was new")
    }

    // MARK: A new chapter

    @Test("A chapter whose line the Office turns to published is news from midnight in Washington on its day, by our list's title")
    func argentina() {
        let volume = Fixture.volumeXVI, catalogue = catalogue(volume, Fixture.linesOfXVI(publishing: ["ch2": "2027-03-03"]))
        #expect(catalogue.newChapters(in: volume, by: NewVolumeFixture.moment("2027-03-03T04:59:59Z")).isEmpty)
        let news = [VolumeChapter(id: "ch2", title: "Argentina", published: "2027-03-03")]
        #expect(catalogue.newChapters(in: volume, by: NewVolumeFixture.moment("2027-03-03T05:00:00Z")) == news)
        #expect(catalogue.newChapters(in: volume, by: muchLater) == news)
        #expect(catalogue.newChapters(in: Fixture.volumeXXVII, by: muchLater).isEmpty, "it's no other volume's")
    }

    @Test("Several chapters come in the volume's order, each from its own day")
    func severalChapters() {
        let volume = Fixture.volumeXVI
        let catalogue = catalogue(volume, Fixture.linesOfXVI(publishing: ["ch9": "2027-03-03", "ch4": "2027-06-10", "ch2": "2027-03-03"]))
        func titles(_ day: String) -> [String?] { catalogue.newChapters(in: volume, by: Fixture.noon(day)).map(\.title) }
        #expect(titles("2027-03-02").isEmpty)
        #expect(titles("2027-03-03") == ["Argentina", "Peru"])
        #expect(titles("2027-06-10") == ["Argentina", "Brazil", "Peru"])
    }

    @Test("A chapter that only the volume's text had named has its title, one nothing named comes last without one, and a part of another kind isn't a chapter")
    func whatTheHeaderLeftOut() {
        let volume = Fixture.volumeXXVII, lines = Self.everyFormSoFar[3].lines
        let news = catalogue(volume, """
            <change corresp="#ch10" status="published" when="2027-03-03"/><change corresp="#appendix1" status="published" when="2027-03-03"/>
            """ + lines + "<change corresp=\"#ch9\" status=\"published\" when=\"2027-03-03\"/>").newChapters(in: volume, by: muchLater)
        #expect(news == [VolumeChapter(id: "ch9", title: "United Kingdom", published: "2027-03-03"),
                         VolumeChapter(id: "ch10", title: nil, published: "2027-03-03")])
    }

    @Test("A day on a chapter still being cleared, as the third volume's file once had, publishes nothing")
    func aDayThatPublishesNothing() {
        let volume = Fixture.volume("frus1969-76ve10", sizeBytes: 8_817_153,
                                    chapters: [("ch3", "Bolivia", "2010-02-19"), ("ch21", "Uruguay", nil)])
        #expect(catalogue(volume, """
            <change corresp="#frus1969-76ve10" status="published" when="2009-07-10"/><change corresp="#ch3" status="published" when="2010-02-19"/>
            <change corresp="#ch21" status="being-cleared" when="2004"/>
            """).newChapters(in: volume, by: muchLater).isEmpty)
    }

    @Test("A line with no day, or with something that is none, isn't out")
    func noDay() {
        let volume = Fixture.volumeXVI
        #expect(catalogue(volume, "<change corresp=\"#ch2\" status=\"published\"/>").newChapters(in: volume, by: muchLater).isEmpty)
        #expect(catalogue(volume, "<change corresp=\"#ch2\" status=\"published\" when=\"soon\"/>").newChapters(in: volume, by: muchLater).isEmpty)
    }

    // MARK: Reading the files

    @Test("Only the changed file of a volume that comes out in parts is read, and once for each copy of it")
    func whatIsRead() {
        let inParts = Fixture.volumeXVI, whole = Fixture.volume("frus1981-88v13", sizeBytes: 2_000_000, chapters: nil)
        var catalogue = NewVolumeCatalog()
        func toRead(_ sizes: [(VolumeManifestEntry, Int)]) -> [NewlyAvailableVolume] {
            catalogue.unreadParts(of: [whole, inParts], among: sizes.map { Fixture.listed($0.0, sizeBytes: $0.1) })
        }
        #expect(toRead([(whole, 2_000_001), (inParts, inParts.sizeBytes)]).isEmpty,
                "a correction to a volume that is out whole, and the very file the app was made with")
        #expect(toRead([(whole, 2_000_000)]).isEmpty, "a file the listing doesn't name")
        let changed = toRead([(whole, 2_000_000), (inParts, 2_300_000)])
        #expect(changed.map(\.volumeId) == ["frus1981-88v16"])
        #expect(changed.first?.downloadUrl == inParts.downloadUrl)
        for file in changed { catalogue.keepChapters(of: file, header: Data(), for: inParts) }
        #expect(toRead([(inParts, 2_300_000)]).isEmpty, "a file with no header in it is recorded too")
        #expect(toRead([(inParts, 2_300_001)]).count == 1, "the Office's next copy")
    }

    @Test("A copy that can't be read, or is another volume's, takes no chapter away; one that takes a chapter back does")
    func laterCopies() {
        let volume = Fixture.volumeXVI, argentina = Fixture.linesOfXVI(publishing: ["ch2": "2027-03-03"])
        var catalogue = catalogue(volume, argentina)
        for (sizeBytes, header) in [(2_300_001, Data("no header".utf8)), (2_300_002, Fixture.header(Fixture.volumeXXVII, Fixture.linesOfXVI()))] {
            catalogue.keepChapters(of: Fixture.file(volume, sizeBytes: sizeBytes), header: header, for: volume)
            #expect(catalogue.newChapters(in: volume, by: muchLater).map(\.id) == ["ch2"])
        }
        #expect(catalogue.chapterRecords.map(\.sizeBytes) == [2_300_002], "one record a volume, of the copy read last")
        catalogue.keepChapters(of: Fixture.file(volume, sizeBytes: 2_300_003), header: Fixture.header(volume, Fixture.linesOfXVI()), for: volume)
        #expect(catalogue.newChapters(in: volume, by: muchLater).isEmpty)
    }

    @Test("A file the Office takes away is let go of")
    func aWithdrawnVolume() {
        var catalogue = catalogue(Fixture.volumeXVI, Fixture.linesOfXVI(publishing: ["ch2": "2027-03-03"]))
        catalogue.keepOnly(listedIn: [])
        #expect(catalogue.chapterRecords.count == 1, "a listing that names nothing is no evidence of that")
        catalogue.keepOnly(listedIn: ["frus1861.xml"])
        #expect(catalogue.chapterRecords.isEmpty)
    }

    // MARK: A volume that is new itself

    @Test("A volume published in parts since the app was made has news in the chapters that came after it, and not in the ones it came with")
    func aNewVolumesLaterChapter() throws {
        var catalogue = NewVolumeCatalog()
        catalogue.keep(NewVolumeRecord(of: Fixture.file(Fixture.volumeXVI, sizeBytes: 1_275_611),
                                       header: Data(NewVolumeFixture.volumeXVI.utf8)), at: Fixture.noon("2026-09-19"))
        let volume = try #require(catalogue.published(by: muchLater, besides: []).first)
        #expect(catalogue.newChapters(in: volume, by: muchLater).isEmpty)
        #expect(catalogue.publishedChapters(in: volume, by: muchLater).map(\.id) == ["ch7", "ch8", "ch10", "ch11"])

        let later = NewVolumeFixture.volumeXVI.replacingOccurrences(
            of: "<change corresp=\"#ch2\" status=\"being-cleared\"/>", with: "<change corresp=\"#ch2\" status=\"published\" when=\"2027-03-03\"/>")
        catalogue.keep(NewVolumeRecord(of: Fixture.file(Fixture.volumeXVI, sizeBytes: 2_300_000), header: Data(later.utf8)), at: muchLater)
        let changed = try #require(catalogue.published(by: muchLater, besides: []).first)
        #expect(catalogue.newChapters(in: changed, by: Fixture.noon("2027-03-02")).isEmpty)
        #expect(catalogue.newChapters(in: changed, by: Fixture.noon("2027-03-03"))
                == [VolumeChapter(id: "ch2", title: nil, published: "2027-03-03")], "a file's beginning has no title for it")
    }

    // MARK: Every chapter that is out

    @Test("The chapters out by a day are the ones the app was made with and the ones since, in the volume's order")
    func everythingOut() {
        let volume = Fixture.volumeXVI, catalogue = catalogue(volume, Fixture.linesOfXVI(publishing: ["ch9": "2027-03-03"]))
        #expect(catalogue.publishedChapters(in: volume, by: Fixture.noon("2027-03-02")).map(\.id) == ["ch7", "ch8", "ch10", "ch11"])
        #expect(catalogue.publishedChapters(in: volume, by: Fixture.noon("2027-03-03")).map(\.title)
                == ["Ecuador", "Paraguay", "Peru", "Uruguay", "Venezuela"])
        #expect(catalogue.publishedChapters(in: Fixture.volume("frus1861", sizeBytes: 1, chapters: nil), by: muchLater).isEmpty)
        // An app made between a chapter's landing and its day says nothing of it before the day either.
        let early = Fixture.volume("frus1981-88v16", sizeBytes: 1, chapters: [("ch2", "Argentina", "2027-03-03")])
        #expect(NewVolumeCatalog().publishedChapters(in: early, by: Fixture.noon("2027-03-02")).isEmpty)
    }

    // MARK: Once the app's data covers a chapter

    /// Volume XVI in the manifest of a version that has taken Argentina in.
    private static func withArgentina(sizeBytes: Int) -> VolumeManifestEntry {
        NewChapterFixture.made(from: NewChapterFixture.volumeXVI, sizeBytes: sizeBytes, chapters: NewChapterFixture.volumeXVI.chapters?.map {
            $0.id == "ch2" ? VolumeChapter(id: "ch2", title: "Argentina", published: "2027-03-03") : $0
        })
    }

    @Test("A chapter the app's data covers now is no news, and a copy that has it is indexed once more, once only")
    func covered() {
        let lines = Fixture.linesOfXVI(publishing: ["ch2": "2027-03-03", "ch4": "2027-06-10"])
        var catalogue = catalogue(Fixture.volumeXVI, lines, sizeBytes: 2_300_000)
        let updated = Self.withArgentina(sizeBytes: 2_200_000)
        #expect(catalogue.coverChapters(with: [updated], chaptersInCopy: { _ in ["ch2", "ch7"] }) == ["frus1981-88v16"])
        #expect(catalogue.newChapters(in: updated, by: muchLater).map(\.title) == ["Brazil"], "what the version doesn't have is news still")
        #expect(catalogue.unreadParts(of: [updated], among: [Fixture.listed(updated, sizeBytes: 2_300_000)]).isEmpty,
                "the file is the one read before the update, so it isn't read again")
        #expect(catalogue.coverChapters(with: [updated], chaptersInCopy: { _ in ["ch2", "ch7"] }).isEmpty, "the next launch")
    }

    @Test("A copy without the chapter isn't indexed again, nor is a volume that isn't here", arguments: [["ch7"], nil] as [Set<String>?])
    func coveredElsewhere(copy: Set<String>?) {
        var catalogue = catalogue(Fixture.volumeXVI, Fixture.linesOfXVI(publishing: ["ch2": "2027-03-03"]))
        #expect(catalogue.coverChapters(with: [Self.withArgentina(sizeBytes: 2_200_000)], chaptersInCopy: { _ in copy }).isEmpty)
    }

    @Test("The record goes once the app was made with that very file, or with the volume whole, or without the volume")
    func theRecordGoes() {
        let read = catalogue(Fixture.volumeXVI, Fixture.linesOfXVI(publishing: ["ch2": "2027-03-03"]), sizeBytes: 2_300_000)
        for (bundled, isKept) in [([Self.withArgentina(sizeBytes: 2_300_000)], false), ([Fixture.volume("frus1981-88v16", sizeBytes: 1, chapters: nil)], false),
                                  ([], false), ([Fixture.volumeXVI], true)] as [([VolumeManifestEntry], Bool)] {
            var catalogue = read
            _ = catalogue.coverChapters(with: bundled, chaptersInCopy: { _ in nil })
            #expect(catalogue.chapterRecords.isEmpty == !isKept)
        }
    }

    // MARK: On the device

    @Test("What the device keeps is read back whole, and what a version before kept has no chapters")
    func keptOnTheDevice() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("new-chapters-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: file) }
        let catalogue = catalogue(Fixture.volumeXVI, Fixture.linesOfXVI(publishing: ["ch2": "2027-03-03"]))
        catalogue.save(to: file)
        #expect(NewVolumeCatalog.load(from: file) == catalogue)

        try Data(#"{"indexedAgain":["frus1981-88v16"],"records":[]}"#.utf8).write(to: file)
        let before = NewVolumeCatalog.load(from: file)
        #expect(before.indexedAgain == ["frus1981-88v16"], "the rest of it stands")
        #expect(before.chapterRecords.isEmpty)
    }

    @Test("A copy on the device says itself which chapters it holds, from its beginning alone")
    func theCopysOwnChapters() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("copy-\(UUID().uuidString).xml")
        defer { try? FileManager.default.removeItem(at: file) }
        #expect(VolumeChapter.published(inFileAt: file) == nil, "no copy")
        let header = Fixture.header(Fixture.volumeXVI, Fixture.linesOfXVI(publishing: ["ch2": "2027-03-03"]))
        try (header.dropLast("</TEI>".utf8.count) + Data("<text>not well formed from here on".utf8)).write(to: file)
        #expect(VolumeChapter.published(inFileAt: file) == ["ch2", "ch7", "ch8", "ch10", "ch11"])
        try Fixture.header(Fixture.volumeXVI, "", status: "published").write(to: file)
        #expect(VolumeChapter.published(inFileAt: file) == [], "a volume that is out whole has no parts")
        try Data("<TEI><text/></TEI>".utf8).write(to: file)
        #expect(VolumeChapter.published(inFileAt: file) == nil)
    }

    @Test("The manifest's chapters are decoded, and a volume it says nothing of has none")
    func decoded() throws {
        let rest = """
            "dateRange":{},"editors":[],"filename":"v.xml","sizeBytes":1,"subseries":"1981-88","tags":[],"title":"V","volumeId":"v"
            """
        let entries = try JSONDecoder().decode([VolumeManifestEntry].self, from: Data("""
            [{"chapters":[{"id":"ch2","title":"Argentina"},{"id":"ch7","published":"2026-09-18","title":"Ecuador"}],"status":"partiallyPublished",\(rest)},
             {"status":"published",\(rest)}]
            """.utf8))
        #expect(entries.first?.chapters == [VolumeChapter(id: "ch2", title: "Argentina", published: nil),
                                            VolumeChapter(id: "ch7", title: "Ecuador", published: "2026-09-18")])
        #expect(entries.last?.chapters == nil)
        #expect(entries.first?.chapters?.last?.day == PublicationDay("2026-09-18"))
        // Written again, a volume without them says nothing of chapters: the side-loaded volumes' own files are as they were.
        #expect(!String(decoding: try JSONEncoder().encode(entries.last), as: UTF8.self).contains("chapters"))
    }
}
