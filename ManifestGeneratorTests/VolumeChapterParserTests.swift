// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
import TEIHeaderKit
@testable import ManifestGeneratorCore

/// The chapters of a volume that comes out in parts, as the manifest gives them (row L211): the parser, both modes of the
/// generator, and the file that ships.
///
/// Version history:
///   1.0 — 2026-12-29 (row L211): initial implementation
@Suite("Manifest — the chapters of a volume that comes out in parts (L211)")
struct VolumeChapterParserTests {

    // MARK: A volume in the Office's own form

    /// A file in the form of `frus1981-88v16`'s: one chapter out, one the header and the text both hold back, and one that the
    /// header leaves out, as `frus1977-80v27`'s does *United Kingdom*.
    ///
    /// - Parameter status: `revisionDesc`'s own.
    static func volume(status: String = "partially-published") -> Data {
        Data(#"""
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
            <teiHeader>
                <fileDesc>
                    <titleStmt><title type="complete">Foreign Relations of the United States, 1981–1988, Volume XVI</title></titleStmt>
                    <publicationStmt>
                        <date calendar="gregorian" type="publication-date">2026</date>
                        <idno type="frus">frus1981-88v16</idno>
                    </publicationStmt>
                </fileDesc>
                <revisionDesc status="\#(status)">
                    <change corresp="#frus1981-88v16" status="published" when="2026-09-18"/>
                    <change corresp="#ch2" from="2022" status="being-cleared" to="2026"/>
                    <change corresp="#ch7" status="published" when="2026-09-18"/>
                </revisionDesc>
            </teiHeader>
            <text>
                <front>
                    <div subtype="preface" type="section-pending" xml:id="preface"><head>Preface</head></div>
                    <div type="terms" xml:id="terms"><head>Abbreviations and Terms</head></div>
                </front>
                <body>
                    <div n="2" type="chapter-pending" xml:id="ch2">
                        <head>Argentina</head>
                        <note rend="inline">[This chapter will be published once all documents have been cleared.]</note>
                        <div n="31" subtype="historical-document" type="document-pending" xml:id="d31"><head>Document 31</head></div>
                    </div>
                    <div n="7" type="chapter" xml:id="ch7">
                        <head>Ecuador<note n="1" xml:id="ch7fn1">A footnote to the
                            heading.</note> and<lb/>the
                            Galápagos</head>
                        <div n="368" type="document" xml:id="d368"><head>368. Telegram From Quito</head></div>
                    </div>
                    <div n="9" type="chapter-pending" xml:id="ch9"><head>United Kingdom</head></div>
                    <div type="chapter"><head>A chapter with no identifier</head></div>
                </body>
            </text>
        </TEI>
        """#.utf8)
    }

    @Test("The text gives each chapter its title, whole and on one line, and says whether it's still to come")
    func theTextsChapters() throws {
        #expect(try VolumeChapterParser.chapters(in: Self.volume()) == [
            .init(id: "ch2", title: "Argentina", isPending: true),
            .init(id: "ch7", title: "Ecuador and the Galápagos", isPending: false),
            .init(id: "ch9", title: "United Kingdom", isPending: true),
        ])
    }

    @Test("A chapter has the header's day, and one the header leaves out is there without one")
    func theHeadersDays() throws {
        let volume = Self.volume()
        #expect(try VolumeChapterParser.chapters(of: TEIHeaderParser.parse(volume), in: volume, volumeId: "frus1981-88v16") == [
            VolumeChapter(id: "ch2", title: "Argentina", published: nil),
            VolumeChapter(id: "ch7", title: "Ecuador and the Galápagos", published: "2026-09-18"),
            VolumeChapter(id: "ch9", title: "United Kingdom", published: nil),
        ])
    }

    @Test("A volume that is out whole has none, whatever its text holds")
    func aWholeVolume() throws {
        let volume = Self.volume(status: "published")
        #expect(try VolumeChapterParser.chapters(of: TEIHeaderParser.parse(volume), in: volume, volumeId: "frus1981-88v16") == nil)
    }

    @Test("Where the header and the text disagree the header's word stands, and a part that is no chapter is left out")
    func aDisagreement() throws {
        let volume = Data(String(decoding: Self.volume(), as: UTF8.self)
            .replacingOccurrences(of: ##"<change corresp="#ch2" from="2022" status="being-cleared" to="2026"/>"##,
                                  with: ##"<change corresp="#ch2" status="published" when="2027-03-03"/><change corresp="#comp1" status="published" when="2027"/>"##)
            .utf8)
        let chapters = try #require(try VolumeChapterParser.chapters(of: TEIHeaderParser.parse(volume), in: volume, volumeId: "v"))
        #expect(chapters.map(\.id) == ["ch2", "ch7", "ch9"])
        #expect(chapters.first?.published == "2027-03-03", "the text still holds the chapter back")
    }

    // MARK: Both modes of the generator

    /// A folder of its own, taken away after `body`.
    private static func withFolder(_ body: (URL) async throws -> Void) async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("VolumeChapterParserTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try await body(folder)
    }

    /// The manifest at `url`.
    private static func manifest(at url: URL) throws -> [String: VolumeManifestEntry] {
        let entries = try JSONDecoder().decode([VolumeManifestEntry].self, from: Data(contentsOf: url))
        return Dictionary(uniqueKeysWithValues: entries.map { ($0.volumeId, $0) })
    }

    @Test("The overlay gives them to the volume that comes out in parts, and takes them away once it's whole")
    func theOverlay() async throws {
        try await Self.withFolder { folder in
            let manifest = folder.appendingPathComponent("manifest.json"), file = folder.appendingPathComponent("frus1981-88v16.xml")
            try ManifestWriter.write(entries: [VolumeManifestEntry(
                volumeId: "frus1981-88v16", filename: "frus1981-88v16.xml", subseries: "1981-88", title: "Volume XVI",
                dateRange: DateRange(earliest: nil, latest: nil), publicationDate: nil, status: .published, editors: [],
                generalEditor: nil, sizeBytes: 0, tags: [])], to: manifest.path)
            #expect(!String(decoding: try Data(contentsOf: manifest), as: UTF8.self).contains("chapters"),
                    "a volume without them says nothing of chapters, so the other volumes' entries stand as they were")

            try Self.volume().write(to: file)
            ManifestGeneratorRunner.runLocalOverlay(outputPath: manifest.path, volumesDirectory: folder.path)
            #expect(try Self.manifest(at: manifest)["frus1981-88v16"]?.chapters?.map(\.id) == ["ch2", "ch7", "ch9"])
            #expect(try Self.manifest(at: manifest)["frus1981-88v16"]?.status == .partiallyPublished)

            try Self.volume(status: "published").write(to: file)
            ManifestGeneratorRunner.runLocalOverlay(outputPath: manifest.path, volumesDirectory: folder.path)
            #expect(try Self.manifest(at: manifest)["frus1981-88v16"]?.chapters == nil)
        }
    }

    /// The files an online run asked for whole.
    private actor Whole {
        private(set) var asked: [String] = []
        func ask(_ url: URL) { asked.append(url.lastPathComponent) }
    }

    /// An online run over Volume XVI and a volume that is out whole, whose files are read whole through `fetchVolume`.
    private static func online(
        into output: URL, whole: Whole, fetchVolume: @escaping @Sendable (URL) async throws -> Data
    ) async throws {
        let listing = ["frus1969-76v01.xml", "frus1981-88v16.xml"].map {
            GitHubVolumeEntry(name: $0, size: 1_000_000, sha: String(repeating: "a", count: 40),
                              downloadUrl: "https://raw.githubusercontent.com/HistoryAtState/frus/master/volumes/\($0)")
        }
        try await ManifestGeneratorRunner.runOnline(
            outputPath: output.path, concurrencyLimit: 2, listing: { listing },
            fetchHeader: { url in
                url.lastPathComponent == "frus1981-88v16.xml"
                    ? try #require(TEIHeaderFetcher.header(of: Self.volume())) : Data(TEIFixtures.fullHeader.utf8)
            },
            fetchVolume: { url in await whole.ask(url); return try await fetchVolume(url) },
            pause: { _ in })
    }

    @Test("The online run reads whole only the file of the volume that comes out in parts")
    func theOnlineRun() async throws {
        try await Self.withFolder { folder in
            let output = folder.appendingPathComponent("manifest.json"), whole = Whole()
            try await Self.online(into: output, whole: whole) { _ in Self.volume() }
            #expect(await whole.asked == ["frus1981-88v16.xml"])
            let entries = try Self.manifest(at: output)
            #expect(entries["frus1981-88v16"]?.chapters?.map(\.title) == ["Argentina", "Ecuador and the Galápagos", "United Kingdom"])
            #expect(entries["frus1969-76v01"]?.chapters == nil)
        }
    }

    @Test("A run that can't read them writes nothing and names the volume, having tried a busy host four times")
    func theOnlineRunRefuses() async throws {
        try await Self.withFolder { folder in
            let output = folder.appendingPathComponent("manifest.json"), whole = Whole()
            let thrown = await #expect(throws: ManifestGeneratorRunner.RunError.self) {
                try await Self.online(into: output, whole: whole) { _ in throw TEIHeaderFetcherError.badHTTPStatus(503) }
            }
            #expect(String(describing: thrown).contains("frus1981-88v16.xml"))
            #expect(await whole.asked.count == 4)
            #expect(!FileManager.default.fileExists(atPath: output.path))
        }
    }

    // MARK: The file that ships

    /// What this holds is what the app tells a reader's new chapters by: a chapter that the file calls still to come, and the Office's
    /// calls published, is news. It fails, as it should, when a release takes a chapter in.
    @Test("The manifest that ships gives the three volumes' chapters, 14 of them still to come, each with its title")
    func theShippedManifest() throws {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/Resources/manifest.json")
        let entries = try Self.manifest(at: url)
        #expect(Set(entries.values.filter { $0.chapters != nil }.map(\.volumeId))
                == Set(entries.values.filter { $0.status == .partiallyPublished }.map(\.volumeId)))
        func toCome(_ volumeId: String) -> [String?]? { entries[volumeId]?.chapters?.filter { $0.published == nil }.map(\.title) }
        #expect(toCome("frus1981-88v16") == ["South America Region", "Argentina", "Bolivia", "Brazil", "Chile", "Colombia", "Peru"])
        #expect(toCome("frus1977-80v27")
                == ["Western Europe Region", "France", "Italy", "Portugal", "Spain", "United Kingdom"])
        #expect(toCome("frus1969-76ve10") == ["Uruguay"])
        #expect(entries["frus1981-88v16"]?.chapters?.filter { $0.published != nil } == [
            VolumeChapter(id: "ch7", title: "Ecuador", published: "2026-09-18"),
            VolumeChapter(id: "ch8", title: "Paraguay", published: "2026-09-18"),
            VolumeChapter(id: "ch10", title: "Uruguay", published: "2026-09-18"),
            VolumeChapter(id: "ch11", title: "Venezuela", published: "2026-09-18"),
        ])
        #expect(entries["frus1969-76ve10"]?.chapters?.first { $0.id == "ch3" }
                == VolumeChapter(id: "ch3", title: "Bolivia", published: "2010-02-19"),
                "the one chapter the Office has added to a volume so far, seven months after it")
    }
}
