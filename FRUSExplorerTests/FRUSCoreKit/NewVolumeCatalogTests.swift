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

// MARK: - NewVolumeFixture

/// The beginnings of the Office of the Historian's own files, for the suites of row L205.
enum NewVolumeFixture {

    /// `frus1981-88v16`'s header as the file landed on September 9, 2026, nine days before its day (corpus commit `652391159`), but
    /// for its table of typefaces. It prints no year yet, and the volume comes out in parts: four of its eleven chapters first.
    static let volumeXVI = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xml:id="frus1981-88v16" xmlns="http://www.tei-c.org/ns/1.0"
            xmlns:frus="http://history.state.gov/frus/ns/1.0" xmlns:xi="http://www.w3.org/2001/XInclude">
            <teiHeader>
                <fileDesc>
                    <titleStmt>
                        <title type="complete">Foreign Relations of the United States, 1981–1988, Volume
                            XVI, South America</title>
                        <title type="series">Foreign Relations of the United States</title>
                        <title type="sub-series">1981–1988</title>
                        <title type="volume-number">Volume XVI</title>
                        <title type="volume">South America</title>
                        <editor role="primary">Nathaniel L. Smith</editor>
                        <editor role="general">Kathleen B. Rasmussen</editor>
                    </titleStmt>
                    <publicationStmt>
                        <publisher>Department of State</publisher>
                        <pubPlace>Washington</pubPlace>
                        <date calendar="gregorian" type="publication-date"/>
                        <idno type="frus">frus1981-88v16</idno>
                        <idno type="isbn-10"/>
                        <idno type="isbn-13"/>
                        <date calendar="gregorian" notAfter="1988-12-30T15:35:00-05:00"
                            notBefore="1981-02-05T11:07:00-05:00" type="content-date">1981 to 1988</date>
                    </publicationStmt>
                    <notesStmt>
                        <note>Converted from the frus-apex source for staging; page images and associated
                            files are not yet published.</note>
                    </notesStmt>
                    <sourceDesc>
                        <p>Born digital</p>
                    </sourceDesc>
                </fileDesc>
                <revisionDesc status="partially-published">
                    <change corresp="#frus1981-88v16" status="published" when="2026-09-18"/>
                    <change corresp="#ch1" status="being-cleared"/>
                    <change corresp="#ch2" status="being-cleared"/>
                    <change corresp="#ch7" status="published" when="2026-09-18"/>
                    <change corresp="#ch8" status="published" when="2026-09-18"/>
                    <change corresp="#ch9" status="being-cleared"/>
                    <change corresp="#ch10" status="published" when="2026-09-18"/>
                    <change corresp="#ch11" status="published" when="2026-09-18"/>
                </revisionDesc>
            </teiHeader></TEI>
        """

    /// The file as the listing names it, with the hash and the size it had when it landed.
    static func file(_ volumeId: String = "frus1981-88v16", sha: String? = "02760009def8c6fe92aed204591ef6139336cc5d",
                     sizeBytes: Int = 1_275_611) -> NewlyAvailableVolume {
        NewlyAvailableVolume(filename: "\(volumeId).xml", sizeBytes: sizeBytes,
                             downloadUrl: "https://raw.githubusercontent.com/HistoryAtState/frus/master/volumes/\(volumeId).xml",
                             subseries: frusSubseries(from: "\(volumeId).xml"), sha: sha)
    }

    /// The same header for another volume, with another day or none.
    static func header(_ volumeId: String = "frus1981-88v16", when: String? = "2026-09-18") -> Data {
        let day = when.map { " when=\"\($0)\"" } ?? ""
        return Data(volumeXVI
            .replacingOccurrences(of: "<change corresp=\"#frus1981-88v16\" status=\"published\" when=\"2026-09-18\"/>",
                                  with: "<change corresp=\"#\(volumeId)\" status=\"published\"\(day)/>")
            .replacingOccurrences(of: "frus1981-88v16", with: volumeId).utf8)
    }

    /// A moment, from its text in Coordinated Universal Time.
    static func moment(_ text: String) -> Date {
        guard let moment = try? Date(text, strategy: .iso8601) else { preconditionFailure("\(text) is no moment") }
        return moment
    }
}

// MARK: - PublicationDayTests

/// Whose midnight a volume's day starts at, and what a file that gives less than a day means (row L205).
///
/// Version history:
///   1.0 — 2026-12-29 (row L205): initial implementation
@Suite("New volumes: the Office's own day (L205)")
struct PublicationDayTests {

    @Test("A day starts at midnight in Washington, in summer's time and in winter's", arguments: [
        // Four hours behind Greenwich in September, and five in December.
        ("2026-09-18", "2026-09-18T03:59:59Z", "2026-09-18T04:00:00Z"),
        ("2026-12-18", "2026-12-18T04:59:59Z", "2026-12-18T05:00:00Z"),
        // A reader in Tokyo is in the 18th for thirteen hours before it.
        ("2025-08-22", "2025-08-22T03:59:59Z", "2025-08-22T04:00:00Z"),
    ])
    func theDayStartsInWashington(when: String, before: String, from: String) throws {
        let day = try #require(PublicationDay(when))
        #expect(!day.hasCome(by: NewVolumeFixture.moment(before)))
        #expect(day.hasCome(by: NewVolumeFixture.moment(from)))
        #expect(day.moment == NewVolumeFixture.moment(from))
    }

    @Test("A year alone has come once the year is over, and a month once the month is", arguments: [
        ("2026", "2027-01-01T04:59:59Z", "2027-01-01T05:00:00Z"),
        ("2026-08", "2026-09-01T03:59:59Z", "2026-09-01T04:00:00Z"),
        ("2026-12", "2027-01-01T04:59:59Z", "2027-01-01T05:00:00Z"),
        ("1992", "1993-01-01T04:59:59Z", "1993-01-01T05:00:00Z"),
    ])
    func lessThanADay(when: String, before: String, from: String) throws {
        let day = try #require(PublicationDay(when))
        #expect(!day.hasCome(by: NewVolumeFixture.moment(before)))
        #expect(day.hasCome(by: NewVolumeFixture.moment(from)))
        #expect(day.dayText(locale: Locale(identifier: "en_US")) == nil, "a file that gives no day has none to write")
    }

    @Test("A day with a time after it is that day")
    func aTimeAfterTheDay() {
        #expect(PublicationDay("2026-09-18T10:00:00-04:00") == PublicationDay("2026-09-18"))
    }

    @Test("What is no day is read as none", arguments: [
        "", "soon", "2026-9-18", "26-09-18", "2026-13-01", "2026-02-30", "2026-00-10", "2026-09-00", "2026-09-18-01", "2026-", "-2026",
        "2026-09-1x", "２０２６",
    ])
    func whatIsNoDay(when: String) {
        #expect(PublicationDay(when) == nil)
    }

    @Test("The day is written as the Office's, and kept as the file gives it")
    func writtenAndKept() throws {
        let day = try #require(PublicationDay("2026-09-18"))
        #expect(day.dayText(locale: Locale(identifier: "en_US")) == "September 18, 2026")
        for text in ["2026-09-18", "2026-09", "1861"] {
            let day = try #require(PublicationDay(text))
            #expect(day.text == text)
            let kept = try JSONEncoder().encode([day])
            #expect(String(decoding: kept, as: UTF8.self) == "[\"\(text)\"]")
            #expect(try JSONDecoder().decode([PublicationDay].self, from: kept) == [day])
        }
        #expect(throws: DecodingError.self) { try JSONDecoder().decode([PublicationDay].self, from: Data("[\"soon\"]".utf8)) }
    }
}

// MARK: - NewVolumeCatalogTests

/// What the app takes from the beginning of a new volume's file, and which volumes it lists by it (row L205).
///
/// Version history:
///   1.0 — 2026-12-29 (row L205): initial implementation
@Suite("New volumes: what a file says, and what is listed (L205)")
struct NewVolumeCatalogTests {

    private typealias Fixture = NewVolumeFixture

    /// A noon in Washington on the 17th, the 18th and the 19th of September 2026.
    private let dayBefore = Fixture.moment("2026-09-17T16:00:00Z"), theDay = Fixture.moment("2026-09-18T16:00:00Z"),
                dayAfter = Fixture.moment("2026-09-19T16:00:00Z")

    /// A catalogue that has read `volumes`, each with its day.
    private func catalogue(_ volumes: [(id: String, when: String?)]) -> NewVolumeCatalog {
        var catalogue = NewVolumeCatalog()
        for volume in volumes {
            catalogue.keep(NewVolumeRecord(of: Fixture.file(volume.id), header: Fixture.header(volume.id, when: volume.when)), at: dayAfter)
        }
        return catalogue
    }

    // MARK: Reading a file

    @Test("Volume XVI's own header, as it landed, gives the entry the app would have been built with")
    func theHeaderAsItLanded() throws {
        let record = NewVolumeRecord(of: Fixture.file(), header: Data(Fixture.volumeXVI.utf8))
        let entry = try #require(record.entry)
        #expect(entry.volumeId == "frus1981-88v16")
        #expect(entry.filename == "frus1981-88v16.xml")
        #expect(entry.title == "Foreign Relations of the United States, 1981–1988, Volume XVI, South America")
        #expect(entry.subseries == "1981-88")
        #expect(entry.editors == ["Nathaniel L. Smith"])
        #expect(entry.generalEditor == "Kathleen B. Rasmussen")
        #expect(entry.dateRange == DateRange(earliest: "1981-02-05T11:07:00-05:00", latest: "1988-12-30T15:35:00-05:00"))
        #expect(entry.status == .partiallyPublished)
        #expect(entry.sizeBytes == 1_275_611)
        #expect(entry.publicationDate == "2026", "the file printed no year yet, so it's its day's")
        #expect(entry.downloadUrl == "https://raw.githubusercontent.com/HistoryAtState/frus/master/volumes/frus1981-88v16.xml",
                "a volume the Office published has an address, where one of the reader's own files has none")
        #expect(record.day == PublicationDay("2026-09-18"))
    }

    @Test("A file that isn't the volume it's named for, has no title or no header gives no entry, and no day", arguments: [
        Data(NewVolumeFixture.volumeXVI.replacingOccurrences(of: "<idno type=\"frus\">frus1981-88v16", with: "<idno type=\"frus\">frus1981-88v15").utf8),
        Data(NewVolumeFixture.volumeXVI.replacingOccurrences(of: "<idno type=\"frus\">frus1981-88v16</idno>", with: "").utf8),
        Data(##"<TEI><teiHeader><fileDesc><publicationStmt><idno type="frus">frus1981-88v16</idno></publicationStmt></fileDesc><revisionDesc><change corresp="#frus1981-88v16" status="published" when="2026-09-18"/></revisionDesc></teiHeader></TEI>"##.utf8),
        Data("not a header".utf8), Data(),
    ])
    func whatGivesNoEntry(header: Data) {
        let record = NewVolumeRecord(of: Fixture.file(), header: header)
        #expect(record.entry == nil)
        #expect(record.day == nil)
        var catalogue = NewVolumeCatalog()
        catalogue.keep(record, at: dayAfter)
        #expect(catalogue.published(by: dayAfter, besides: []).isEmpty)
        #expect(catalogue.unread(among: [Fixture.file()]).isEmpty, "it's recorded, so it isn't asked for again")
    }

    @Test("A day that only a chapter has isn't the volume's")
    func aChaptersDay() throws {
        let header = Fixture.volumeXVI.replacingOccurrences(
            of: "<change corresp=\"#frus1981-88v16\" status=\"published\" when=\"2026-09-18\"/>",
            with: "<change corresp=\"#frus1981-88v16\" status=\"being-cleared\"/>")
        let record = NewVolumeRecord(of: Fixture.file(), header: Data(header.utf8))
        #expect(record.entry != nil)
        #expect(record.day == nil)
    }

    // MARK: Which volumes are out

    @Test("A volume waits for its day, is listed on it, and stays")
    func itsDay() {
        let catalogue = catalogue([("frus1981-88v16", "2026-09-18")])
        #expect(catalogue.published(by: dayBefore, besides: []).isEmpty)
        #expect(catalogue.waiting(at: dayBefore) == ["frus1981-88v16"])
        for moment in [theDay, dayAfter] {
            #expect(catalogue.published(by: moment, besides: []).map(\.volumeId) == ["frus1981-88v16"])
            #expect(catalogue.waiting(at: moment).isEmpty)
        }
        #expect(catalogue.day(of: "frus1981-88v16") == PublicationDay("2026-09-18"))
        #expect(catalogue.day(of: "frus1981-88v17") == nil)
    }

    @Test("A file that gives no day is never listed, and isn't said to be waiting for one")
    func noDay() {
        let catalogue = catalogue([("frus1981-88v16", nil)])
        #expect(catalogue.published(by: dayAfter, besides: []).isEmpty)
        #expect(catalogue.waiting(at: dayAfter).isEmpty)
    }

    @Test("The bundled entry wins, and the rest are in the catalogue's order")
    func besideTheBundled() {
        let catalogue = catalogue([("frus1981-88v28", "2026-09-18"), ("frus1977-80v14", "2026-09-18"), ("frus1981-88v16", "2026-09-18")])
        #expect(catalogue.published(by: theDay, besides: []).map(\.volumeId) == ["frus1977-80v14", "frus1981-88v16", "frus1981-88v28"])
        #expect(catalogue.published(by: theDay, besides: ["frus1981-88v16"]).map(\.volumeId) == ["frus1977-80v14", "frus1981-88v28"])
    }

    @Test("A new volume takes its place among the others, and not the end")
    func itsPlace() {
        func entries(_ ids: [String]) -> [VolumeManifestEntry] {
            catalogue(ids.map { ($0, "2020-01-01") }).published(by: theDay, besides: [])
        }
        let bundled = entries(["frus1977-80v13", "frus1977-80v15", "frus1981-88v41"])
        #expect(bundled.including(entries(["frus1977-80v14"])).map(\.volumeId)
                == ["frus1977-80v13", "frus1977-80v14", "frus1977-80v15", "frus1981-88v41"])
        #expect(bundled.including(entries(["frus1861", "frus1989-92v31"])).map(\.volumeId)
                == ["frus1861", "frus1977-80v13", "frus1977-80v15", "frus1981-88v41", "frus1989-92v31"])
        #expect([VolumeManifestEntry]().including(bundled) == bundled)
        #expect(bundled.including([]) == bundled)
    }

    // MARK: Which files to read

    @Test("Each copy of a file is read once: again when its hash changes, or its size where the listing gives no hash")
    func readOnce() {
        var catalogue = NewVolumeCatalog()
        #expect(catalogue.unread(among: [Fixture.file()]).map(\.filename) == ["frus1981-88v16.xml"])
        catalogue.keep(NewVolumeRecord(of: Fixture.file(), header: Fixture.header()), at: dayAfter)
        #expect(catalogue.unread(among: [Fixture.file()]).isEmpty)
        #expect(catalogue.unread(among: [Fixture.file(sha: "4b4202a98cb9f68cf8d1b986d2389789e8daea90", sizeBytes: 1_278_768)]).count == 1)
        #expect(catalogue.unread(among: [Fixture.file(), Fixture.file("frus1981-88v28")]).map(\.volumeId) == ["frus1981-88v28"])

        catalogue.keep(NewVolumeRecord(of: Fixture.file(sha: nil), header: Fixture.header()), at: dayAfter)
        #expect(catalogue.unread(among: [Fixture.file(sha: nil)]).isEmpty)
        #expect(catalogue.unread(among: [Fixture.file(sha: nil, sizeBytes: 1_278_768)]).count == 1)
    }

    @Test("A later copy of a file takes the last one's place: its day, and what it says")
    func aLaterCopy() {
        var catalogue = catalogue([("frus1981-88v16", "2026-09-18")])
        catalogue.keep(NewVolumeRecord(of: Fixture.file(sha: "later"), header: Fixture.header(when: "2026-09-25")), at: dayAfter)
        #expect(catalogue.records.count == 1)
        #expect(catalogue.published(by: theDay, besides: []).isEmpty, "the Office moved the day")
        #expect(catalogue.published(by: Fixture.moment("2026-09-25T04:00:00Z"), besides: []).count == 1)
    }

    @Test("A later copy that gives no day takes back one that hasn't come, and not one that has")
    func aLaterCopyWithNoDay() {
        let undated = NewVolumeRecord(of: Fixture.file(sha: "undated"), header: Fixture.header(when: nil))
        var waiting = catalogue([("frus1981-88v16", "2026-09-18")]), out = waiting
        waiting.keep(undated, at: dayBefore)
        #expect(waiting.published(by: dayAfter, besides: []).isEmpty, "the Office took the day back, and the app would announce it all the same")
        out.keep(undated, at: theDay)
        #expect(out.published(by: dayAfter, besides: []).map(\.volumeId) == ["frus1981-88v16"])
        #expect(out.day(of: "frus1981-88v16") == PublicationDay("2026-09-18"))
        #expect(out.unread(among: [Fixture.file(sha: "undated")]).isEmpty)
    }

    @Test("A later copy that can't be read takes nothing away, and isn't asked for again")
    func anUnreadableCopy() {
        var catalogue = catalogue([("frus1981-88v16", "2026-09-18")])
        let broken = Fixture.file(sha: "broken")
        catalogue.keep(NewVolumeRecord(of: broken, header: Data("<TEI>".utf8)), at: dayAfter)
        #expect(catalogue.published(by: theDay, besides: []).map(\.volumeId) == ["frus1981-88v16"])
        #expect(catalogue.unread(among: [broken]).isEmpty)
    }

    @Test("A file the Office takes away is let go of, but a listing that names nothing is no evidence of that")
    func takenAway() {
        var catalogue = catalogue([("frus1981-88v16", "2026-09-18"), ("frus1981-88v28", "2026-09-18")])
        catalogue.keepOnly(listedIn: [])
        #expect(catalogue.records.count == 2)
        catalogue.keepOnly(listedIn: ["frus1981-88v28.xml", "frus1861.xml"])
        #expect(catalogue.records.map(\.filename) == ["frus1981-88v28.xml"])
    }

    // MARK: Once the app's data covers a volume

    @Test("A volume the app's data covers now is let go of, and one on the device is indexed once more, once")
    func covered() {
        var catalogue = catalogue([("frus1981-88v16", "2026-09-18"), ("frus1981-88v28", "2026-09-18"), ("frus1977-80v14", "2026-09-18")])
        let bundled: Set<String> = ["frus1981-88v16", "frus1981-88v28", "frus1861"]
        // XVI is on the device, and XXVIII isn't.
        #expect(catalogue.cover(with: bundled, isHere: { $0 == "frus1981-88v16" }) == ["frus1981-88v16"])
        #expect(catalogue.records.map(\.filename) == ["frus1977-80v14.xml"])
        #expect(catalogue.cover(with: bundled, isHere: { _ in true }).isEmpty, "a second launch indexes nothing again")
        // One whose file couldn't be read goes too, and gives nothing to index: nothing was listed by it.
        catalogue.keep(NewVolumeRecord(of: Fixture.file("frus1861"), header: Data()), at: dayAfter)
        #expect(catalogue.cover(with: bundled, isHere: { _ in true }).isEmpty)
        #expect(catalogue.records.map(\.filename) == ["frus1977-80v14.xml"])
    }

    @Test("So is a volume the reader added from a file before any version listed it, and once only")
    func coveredThoughAddedFromAFile() {
        var catalogue = NewVolumeCatalog()
        let bundled: Set<String> = ["frus1981-88v16"]
        #expect(catalogue.cover(with: bundled, addedFromFiles: ["frus1981-88v16", "my-own"], isHere: { _ in true }) == ["frus1981-88v16"])
        // Its record of the reader's file stays on the device beside the file, so each launch finds it again.
        #expect(catalogue.cover(with: bundled, addedFromFiles: ["frus1981-88v16", "my-own"], isHere: { _ in true }).isEmpty)
    }

    @Test("While the app's data covers none of them, nothing is indexed again and nothing let go of")
    func notCoveredYet() {
        var catalogue = catalogue([("frus1981-88v16", "2026-09-18")])
        let before = catalogue
        #expect(catalogue.cover(with: ["frus1861"], addedFromFiles: ["frus1981-88v16"], isHere: { _ in true }).isEmpty)
        #expect(catalogue == before)
    }

    // MARK: On the device

    @Test("What the device keeps is read back whole, with each volume's address")
    func keptOnTheDevice() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("new-volumes-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("new-volumes.json")
        #expect(NewVolumeCatalog.load(from: file) == NewVolumeCatalog())

        var catalogue = catalogue([("frus1981-88v16", "2026-09-18"), ("frus1981-88v28", nil)])
        _ = catalogue.cover(with: ["frus1977-80v14"], addedFromFiles: ["frus1977-80v14"], isHere: { _ in true })
        catalogue.save(to: file)
        let kept = NewVolumeCatalog.load(from: file)
        #expect(kept == catalogue)
        #expect(kept.indexedAgain == ["frus1977-80v14"])
        #expect(kept.published(by: theDay, besides: []).first?.downloadUrl?.hasSuffix("/frus1981-88v16.xml") == true)

        try Data("{\"records\":".utf8).write(to: file)
        #expect(NewVolumeCatalog.load(from: file) == NewVolumeCatalog(), "a damaged file is as good as none: each new file is read again")
    }

    @Test("The listing gives each new file its hash, its size and its volume")
    func theListing() throws {
        let listing = Data("""
            [{"name":"frus1861.xml","size":2000000,"sha":"a","download_url":"https://example.com/frus1861.xml"},
             {"name":"frus1981-88v16.xml","size":1275611,"sha":"02760009def8c6fe92aed204591ef6139336cc5d","download_url":"https://example.com/frus1981-88v16.xml"},
             {"name":"frus1981-88v28.xml","size":2501,"sha":"c","download_url":"https://example.com/frus1981-88v28.xml"}]
            """.utf8)
        let bundled = NewVolumeRecord(of: Fixture.file("frus1861"), header: Fixture.header("frus1861")).entry
        let diff = ManifestDiffResult.diff(bundled: [try #require(bundled)], live: try GitHubLiveEntry.volumes(inListing: listing))
        let new = try #require(diff.newlyAvailable.first)
        #expect(diff.newlyAvailable.count == 1, "a placeholder of 2,501 bytes for a volume still being cleared is no volume")
        #expect((new.volumeId, new.sizeBytes, new.subseries) == ("frus1981-88v16", 1_275_611, "1981-88"))
        #expect(new.sha == "02760009def8c6fe92aed204591ef6139336cc5d")
        #expect(diff.listedVolumeIds == ["frus1861", "frus1981-88v16"])
    }
}
