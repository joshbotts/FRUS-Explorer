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
@testable import FRUSExplorer

// MARK: - Fixture Helpers

private func makeDocumentFixture(documentId: String = "d1", bodyText: String = "The document body.") throws -> URL {
    let xml = """
    <?xml version="1.0" encoding="UTF-8"?>
    <TEI xmlns="http://www.tei-c.org/ns/1.0">
      <teiHeader><fileDesc><titleStmt><title>Test Volume</title></titleStmt></fileDesc></teiHeader>
      <text><body>
        <div type="document" xml:id="\(documentId)">
          <head>1. Memorandum of Conversation</head>
          <dateline>Washington, January 20, 1969.</dateline>
          <p>\(bodyText)</p>
        </div>
      </body></text>
    </TEI>
    """
    let url = FileManager.default.temporaryDirectory
        .appendingPathComponent("frus-docview-test-\(UUID().uuidString).xml")
    try xml.write(to: url, atomically: true, encoding: .utf8)
    return url
}

/// Writes a one-document volume whose document div carries `attributes` and holds `head` and
/// `dateline`, each its element's content and omitted when `nil` — the shapes #1361's
/// reading-history tests and L165's citation tests load through the real parser.
private func makeVolumeFixture(documentId: String, attributes: String = "", head: String?,
                               dateline: String? = nil) throws -> URL {
    let headElement = head.map { "<head>\($0)</head>" } ?? ""
    let opener = dateline.map { "<opener><dateline>\($0)</dateline></opener>" } ?? ""
    let xml = """
    <?xml version="1.0" encoding="UTF-8"?>
    <TEI xmlns="http://www.tei-c.org/ns/1.0">
      <teiHeader><fileDesc><titleStmt><title>Test Volume</title></titleStmt></fileDesc></teiHeader>
      <text><body>
        <div type="document" xml:id="\(documentId)" \(attributes)>
          \(headElement)
          \(opener)
          <p>The document body.</p>
        </div>
      </body></text>
    </TEI>
    """
    let url = FileManager.default.temporaryDirectory
        .appendingPathComponent("frus-docview-history-\(UUID().uuidString).xml")
    try xml.write(to: url, atomically: true, encoding: .utf8)
    return url
}

/// The Cuban Missile Crisis volume's title — what the `frusexplorer://` handler hands a document
/// open as its header (#1361), and so what every such visit used to be recorded under. Since L119
/// the handler hands the title a screen shows, which for this volume is the manifest's word for word.
private let cubaVolumeTitle =
    "Foreign Relations of the United States, 1961–1963, Volume XI, Cuban Missile Crisis and Aftermath"

/// An entry shaped the way `navigateToDocument` builds one: no number, no dateline, and the
/// volume's title as the header.
private func deepLinkEntry(documentId: String, volumeId: String = "frus1961-63v11",
                           header: String = cubaVolumeTitle) -> DocumentBrowserEntry {
    DocumentBrowserEntry(documentId: documentId, volumeId: volumeId, header: header)
}

/// A way into Document 34 of 1961–1963, Volume VI, and the entry it opens the document with: what each of the app's
/// doors has to pass (L165, the owner's answer 742).
struct DocumentWayIn: Sendable, CustomTestStringConvertible {

    /// The door, and what it passes for the heading.
    let testDescription: String

    /// The entry the reader is opened with.
    let entry: DocumentBrowserEntry

    /// A door that passes `heading`, and the number and dateline where it has them.
    init(_ door: String, heading: String, number: String? = nil, dateline: String? = nil) {
        testDescription = door
        entry = DocumentBrowserEntry(documentId: "d34", volumeId: "frus1961-63v06", documentNumber: number,
                                     header: heading, dateline: dateline)
    }

    /// The document's heading and dateline, as the volume prints them and the index stores them.
    static let heading = "34. Letter From President Kennedy to Chairman Khrushchev"
    static let dateline = "Washington, February 15, 1962."

    /// The doors. The first passes everything, and the others are held to what it gives.
    static let all = [
        DocumentWayIn("Browse, Search or Chronology: all of it", heading: heading, number: "34", dateline: dateline),
        DocumentWayIn("Citation Lookup on an iPhone or iPad, until L165: the match's label", heading: "Exact match"),
        DocumentWayIn("Citation Lookup on the Mac, until L165: the two ids", heading: "frus1961-63v06 — d34"),
        DocumentWayIn("Citation Lookup, or a collection whose headings aren't loaded: none", heading: ""),
        DocumentWayIn("a cross-reference, or Source Explorer's list: the document's id", heading: "d34"),
        DocumentWayIn("a frusexplorer:// link: the volume's title",
                      heading: "Foreign Relations of the United States, 1961–1963, Volume VI, Kennedy-Khrushchev Exchanges"),
        DocumentWayIn("a visit with no title, from History: the two ids",
                      heading: ReadingHistoryTitle.identifier(volumeId: "frus1961-63v06", documentId: "d34")),
        DocumentWayIn("History, Research, a collection or Continue Reading: the heading, and no dateline", heading: heading),
    ]

    /// Writes the document as its volume encodes its heading and dateline.
    fileprivate static func volumeFixture() throws -> URL {
        try makeVolumeFixture(
            documentId: "d34", attributes: #"n="34""#, head: heading,
            dateline: #"<placeName>Washington</placeName>, <date when="1962-02-15">February 15, 1962</date>."#)
    }
}

private func makeEntry(documentId: String = "d1", volumeId: String = "frus1969-76v01") -> DocumentBrowserEntry {
    DocumentBrowserEntry(
        documentId: documentId,
        volumeId: volumeId,
        documentNumber: "1",
        header: "Memorandum of Conversation",
        dateline: "Washington, January 20, 1969.",
        sourceNote: nil
    )
}

// MARK: - DocumentViewTests

@MainActor
struct DocumentViewTests {

    // MARK: - Render Model

    @Test("DocumentViewModel renders model after loading a fixture document")
    func renderModelPopulatedAfterLoad() async throws {
        let url = try makeDocumentFixture()
        defer { try? FileManager.default.removeItem(at: url) }

        let vm = DocumentViewModel(
            entry: makeEntry(),
            volumeEntry: nil,
            parser: FRUSDocumentParser()
        )
        await vm.load(volumeURL: url)

        #expect(vm.renderModel != nil)
        #expect(vm.loadError == nil)
        #expect(!vm.isLoading)
    }

    // MARK: - Source Explorer's year (#2071)

    /// The reader opens Source Explorer and Related Documents with the parse's year, by the rule the index's
    /// hydration and the export read it by (#2071, the owner's answer 210). `frus1949v09` d28's dateline prints
    /// *Lisbon, May 19, 1919*, thirty years before the telegram the Office dates 19 May 1949, so its year is 1949,
    /// where the dateline the route holds says 1919; printed right, it is the year printed.
    @Test("The reader's routes read the parse's year, the Office's where the dateline misprints its own (#2071)")
    func sourceExplorerYearIsTheParsesYear() async throws {
        func year(printing printed: String) async throws -> (parse: Int?, route: Int?) {
            let xml = """
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0" xmlns:frus="http://history.state.gov/frus/ns/1.0">
              <teiHeader><fileDesc><titleStmt><title>Test Volume</title></titleStmt></fileDesc></teiHeader>
              <text><body>
                <div type="document" xml:id="d28" n="28" frus:doc-dateTime-min="1949-05-19T12:00:00-05:00"
                     frus:doc-dateTime-max="1949-05-19T12:00:00-05:00">
                  <head>The Ambassador in Portugal (MacVeagh) to the Secretary of State</head>
                  <opener><dateline><placeName>Lisbon</placeName>, <date calendar="gregorian"
                    when="1949-05-19T18:00:00+01:00">May 19, \(printed)—6 p. m.</date></dateline></opener>
                  <p>187. In conversation with Foreign Minister yesterday.</p>
                </div>
              </body></text>
            </TEI>
            """
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent("frus-docview-year-\(UUID().uuidString).xml")
            try xml.write(to: url, atomically: true, encoding: .utf8)
            defer { try? FileManager.default.removeItem(at: url) }
            let dateline = "Lisbon, May 19, \(printed)—6 p. m."
            let entry = DocumentBrowserEntry(documentId: "d28", volumeId: "frus1949v09", documentNumber: "28",
                                             header: "The Ambassador in Portugal (MacVeagh) to the Secretary of State",
                                             dateline: dateline, sourceNote: nil)
            let vm = DocumentViewModel(entry: entry, volumeEntry: nil, parser: FRUSDocumentParser())
            await vm.load(volumeURL: url)
            #expect(vm.renderModel != nil && vm.loadError == nil)
            return (vm.sourceExplorerYear, CentralFilesClassifier.documentYear(fromDateline: dateline))
        }
        let misprinted = try await year(printing: "1919")
        #expect(misprinted.parse == 1949 && misprinted.route == 1919, "\(misprinted)")
        let printed = try await year(printing: "1949")
        #expect(printed.parse == 1949 && printed.route == 1949, "\(printed)")
    }

    // MARK: - Source Explorer's note (L173)

    /// A letter of 1861 prints "[Extract.]" under its heading, which its file tags as a source note. The page draws the
    /// words and has no note to hand on, so Source Explorer says there's none (the owner's answer 795). A despatch of 1909
    /// prints its file's number there, which is its source, and a later letter's mark is its enclosure's, not its own.
    @Test("The page hands Source Explorer a document's real source note, and none for words of the book's own (L173)")
    func sourceNoteHandedOn() async throws {
        for document in PrintedMarkFixtures.marked + [PrintedMarkFixtures.despatch] {
            let xml = """
            <?xml version="1.0" encoding="UTF-8"?>
            <TEI xmlns="http://www.tei-c.org/ns/1.0" xmlns:frus="http://history.state.gov/frus/ns/1.0">
              <teiHeader><fileDesc><titleStmt><title>Test Volume</title></titleStmt></fileDesc></teiHeader>
              <text><body>\(document.xml)</body></text>
            </TEI>
            """
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("frus-docview-\(UUID().uuidString).xml")
            try xml.write(to: url, atomically: true, encoding: .utf8)
            defer { try? FileManager.default.removeItem(at: url) }
            let vm = DocumentViewModel(entry: makeEntry(documentId: document.id, volumeId: document.volume), volumeEntry: nil,
                                       parser: FRUSDocumentParser())
            await vm.load(volumeURL: url)
            #expect(vm.renderModel != nil && vm.loadError == nil)
            #expect(vm.sourceNote == document.sourceNote, "\(document.volume): \(vm.sourceNote ?? "none")")
        }
    }

    // MARK: - Reading History

    @Test("recordReadingHistory inserts a ReadingHistoryEntry with the correct projectId")
    func recordReadingHistoryInsertsEntry() throws {
        let container = try ModelContainer.makeTestContainer()
        let ctx = container.mainContext
        let projectId = UUID()

        let vm = DocumentViewModel(
            entry: makeEntry(documentId: "d42", volumeId: "frus1969-76v01"),
            volumeEntry: nil,
            parser: FRUSDocumentParser()
        )
        vm.recordReadingHistory(projectId: projectId, in: ctx)

        let all = try ctx.fetch(FetchDescriptor<ReadingHistoryEntry>())
        #expect(all.count == 1)
        let record = try #require(all.first)
        #expect(record.documentId == "d42")
        #expect(record.volumeId == "frus1969-76v01")
        #expect(record.projectId == projectId)
    }

    // MARK: - Reading History: what a visit is called (#1361)

    /// **The test that stops the class.** A document opened from a `frusexplorer://` link arrives
    /// with its VOLUME's title as the header, because that is the only title the handler has. The
    /// writer used to store that header, so every such visit was listed under the volume's name —
    /// 17 of 17 rows on the four capture simulators — while the reader's own bar showed the
    /// document's heading. Driven through the real load, so the title stored is the one the parse
    /// produced, not a value the test set.
    @Test("A visit is recorded under the parsed title, not the opener's header (#1361)")
    func recordReadingHistoryStoresTheParsedTitle() async throws {
        let heading = "21. Telegram From the Department of State to the Embassy in the Soviet Union"
        let url = try makeVolumeFixture(documentId: "d21", attributes: #"n="21""#, head: heading)
        defer { try? FileManager.default.removeItem(at: url) }
        let container = try ModelContainer.makeTestContainer()
        let ctx = container.mainContext

        let vm = DocumentViewModel(entry: deepLinkEntry(documentId: "d21"), volumeEntry: nil,
                                   parser: FRUSDocumentParser())
        await vm.load(volumeURL: url)
        #expect(vm.renderModel != nil)
        let parsed = try #require(vm.documentTitle)
        #expect(parsed == heading)

        vm.recordReadingHistory(projectId: nil, in: ctx)

        let record = try #require(try ctx.fetch(FetchDescriptor<ReadingHistoryEntry>()).first)
        #expect(record.displayTitle == parsed)
        #expect(record.displayTitle != cubaVolumeTitle)
    }

    /// **An editorial note is recorded under the name its reader shows.** Since #1372 a note whose
    /// printed head only says *Editorial Note* is titled with its number, so the load produces a
    /// title for it, and that title — not the volume's name the link supplied — is what the visit
    /// is called. This is the BARE-head shape (2,477 in the corpus); the commoner numbered head,
    /// *N. Editorial Note* (5,078), is a printed head like any other and is recorded as printed.
    /// The volume id is only a label here — that volume's own notes all carry numbered heads.
    @Test("A bare-headed editorial note's visit is recorded as Editorial Note N (#1361, #1372)")
    func recordReadingHistoryNamesAnEditorialNote() async throws {
        let url = try makeVolumeFixture(documentId: "d245",
                                        attributes: #"n="245" subtype="editorial-note""#,
                                        head: "Editorial Note")
        defer { try? FileManager.default.removeItem(at: url) }
        let container = try ModelContainer.makeTestContainer()
        let ctx = container.mainContext

        let vm = DocumentViewModel(entry: deepLinkEntry(documentId: "d245", volumeId: "frus1964-68v02"),
                                   volumeEntry: nil, parser: FRUSDocumentParser())
        await vm.load(volumeURL: url)
        // The fixture really is the wrapped note shape the #1372 rule names. (A plain document
        // headed "Editorial Note" would keep that head, and the next expectation would fail.)
        #expect(vm.parsedIsEditorialNote == true)
        #expect(vm.documentTitle == "Editorial Note 245")

        vm.recordReadingHistory(projectId: nil, in: ctx)

        let record = try #require(try ctx.fetch(FetchDescriptor<ReadingHistoryEntry>()).first)
        #expect(record.displayTitle == "Editorial Note 245")
    }

    /// **The fallback, through the real load.** A document with no head and no note flag — seven
    /// in the corpus — leaves `documentTitle` unset, and the opener's header is then the only name
    /// there is: the navigation bar shows it, and the visit is recorded under it.
    @Test("A headless document's visit falls back to the opener's header (#1361)")
    func recordReadingHistoryFallsBackToTheHeader() async throws {
        let url = try makeVolumeFixture(documentId: "d7", head: nil)
        defer { try? FileManager.default.removeItem(at: url) }
        let container = try ModelContainer.makeTestContainer()
        let ctx = container.mainContext

        let vm = DocumentViewModel(entry: deepLinkEntry(documentId: "d7", header: "Memorandum for the Record"),
                                   volumeEntry: nil, parser: FRUSDocumentParser())
        await vm.load(volumeURL: url)
        #expect(vm.renderModel != nil, "the load succeeded, so the view would record the visit")
        #expect(vm.documentTitle == nil)

        vm.recordReadingHistory(projectId: nil, in: ctx)

        let record = try #require(try ctx.fetch(FetchDescriptor<ReadingHistoryEntry>()).first)
        #expect(record.displayTitle == "Memorandum for the Record")
    }

    /// **The navigation bar's other conjunct: an empty parsed title is no title.** `documentTitle`
    /// is settable, and the bar skips an empty one; so does the writer.
    @Test("An empty parsed title falls back to the opener's header (#1361)")
    func recordReadingHistoryIgnoresAnEmptyParsedTitle() throws {
        let container = try ModelContainer.makeTestContainer()
        let ctx = container.mainContext

        let vm = DocumentViewModel(entry: deepLinkEntry(documentId: "d7", header: "Memorandum for the Record"),
                                   volumeEntry: nil, parser: FRUSDocumentParser())
        vm.documentTitle = ""
        vm.recordReadingHistory(projectId: nil, in: ctx)

        let record = try #require(try ctx.fetch(FetchDescriptor<ReadingHistoryEntry>()).first)
        #expect(record.displayTitle == "Memorandum for the Record")
    }

    /// **And with neither, nothing is stored** — `nil`, so History draws the identifiers rather
    /// than an empty line.
    @Test("With no parsed title and an empty header, no title is stored (#1361)")
    func recordReadingHistoryStoresNilWithoutAnyTitle() throws {
        let container = try ModelContainer.makeTestContainer()
        let ctx = container.mainContext

        let vm = DocumentViewModel(entry: deepLinkEntry(documentId: "d7", header: ""),
                                   volumeEntry: nil, parser: FRUSDocumentParser())
        vm.recordReadingHistory(projectId: nil, in: ctx)

        let record = try #require(try ctx.fetch(FetchDescriptor<ReadingHistoryEntry>()).first)
        #expect(record.displayTitle == nil)
    }

    /// **A failed load records no volume title — the macOS path until L173.** `MacDocumentView`
    /// recorded a visit whatever the load's outcome, and a `frusexplorer://` link, Handoff or History
    /// reopen into a volume that is not on the Mac fails with no parsed title, leaving the header —
    /// for a link, the volume's title — as the only candidate. Neither platform records one now, and
    /// the writer's rule stands for a document with no head. Driven through the real load of a file
    /// that does not exist, with the volume's real manifest entry, as `MacDocumentView.loadDocument`
    /// passes it. The control beside it — the same failed load reopened from a visit that has a real
    /// title, as a row synced from another device has — keeps that title, so the rule refuses the
    /// volume's title and not every failed load.
    @Test("A failed load does not record the volume's title as the visit's (#1361)")
    func recordReadingHistoryRefusesTheVolumeTitleAfterAFailedLoad() async throws {
        let volumeEntry = try #require(ManifestStore().entry(forVolumeId: "frus1961-63v11"))
        #expect(volumeEntry.title == cubaVolumeTitle, "the link's header is the manifest's own title")
        #expect(volumeEntry.displayTitle == cubaVolumeTitle, "and the title a screen shows it by (L119)")
        let missing = FileManager.default.temporaryDirectory
            .appendingPathComponent("frus-docview-missing-\(UUID().uuidString).xml")
        let container = try ModelContainer.makeTestContainer()
        let ctx = container.mainContext

        let linked = DocumentViewModel(entry: deepLinkEntry(documentId: "d21"), volumeEntry: volumeEntry,
                                       parser: FRUSDocumentParser())
        await linked.load(volumeURL: missing)
        #expect(linked.renderModel == nil)
        #expect(linked.loadError != nil, "the load failed, as it does for a volume not on this Mac")
        #expect(linked.documentTitle == nil)
        linked.recordReadingHistory(projectId: nil, in: ctx)

        let heading = "22. Telegram From the Department of State to the Embassy in the Soviet Union"
        let reopened = DocumentViewModel(entry: deepLinkEntry(documentId: "d22", header: heading),
                                         volumeEntry: volumeEntry, parser: FRUSDocumentParser())
        await reopened.load(volumeURL: missing)
        #expect(reopened.renderModel == nil)
        reopened.recordReadingHistory(projectId: nil, in: ctx)

        let visits = try ctx.fetch(FetchDescriptor<ReadingHistoryEntry>())
        let linkedVisit = try #require(visits.first { $0.documentId == "d21" })
        #expect(linkedVisit.displayTitle == nil, "the volume's title was stored as the visit's")
        let reopenedVisit = try #require(visits.first { $0.documentId == "d22" })
        #expect(reopenedVisit.displayTitle == heading)
    }

    /// **A failed load records no volume title in its shown form either (L119).** Since L119 the
    /// `frusexplorer://` handler hands a document open the title a screen shows
    /// (`VolumeManifestEntry.displayTitle`) as its header. For `frus1894app2` that title adds
    /// "Appendix II, Affairs in Hawaii" to the manifest's "Foreign Relations of the United States,
    /// 1894", and the writer compares the header with the manifest's title. Driven through the same
    /// failed load as the Cuba visit above, so it is the writer, not the rule alone, that refuses it.
    @Test("A failed load from a link does not record the volume's shown title as the visit's (L119)")
    func recordReadingHistoryRefusesTheShownVolumeTitle() async throws {
        let volumeEntry = try #require(ManifestStore().entry(forVolumeId: "frus1894app2"))
        try #require(volumeEntry.displayTitle != volumeEntry.title,
                     "the shown title must say more than the manifest's, or this test is vacuous")
        let missing = FileManager.default.temporaryDirectory
            .appendingPathComponent("frus-docview-missing-\(UUID().uuidString).xml")
        let container = try ModelContainer.makeTestContainer()
        let ctx = container.mainContext

        let linked = DocumentViewModel(entry: deepLinkEntry(documentId: "d1", volumeId: "frus1894app2",
                                                            header: volumeEntry.displayTitle),
                                       volumeEntry: volumeEntry, parser: FRUSDocumentParser())
        await linked.load(volumeURL: missing)
        #expect(linked.loadError != nil, "the load failed, as it does for a volume not on this Mac")
        linked.recordReadingHistory(projectId: nil, in: ctx)

        let visit = try #require(try ctx.fetch(FetchDescriptor<ReadingHistoryEntry>()).first)
        #expect(visit.displayTitle == nil, "the volume's shown title was stored as the visit's")
    }

    /// **The identifier pair is never stored as a title.** The History list reopens an untitled
    /// visit with the line it drew — `volumeId · documentId` — as the header, and when the reopened
    /// document has no head (seven in the corpus) the writer used to store that pair, which the row
    /// then drew twice, as its title and as its caption. Through the real load of a headless
    /// document, with the volume's real manifest entry present, so the volume-title conjunct is live
    /// and cannot be what refuses it.
    @Test("A header that is only the identifier pair is not recorded as the title (#1361)")
    func recordReadingHistoryRefusesTheIdentifierPair() async throws {
        let volumeEntry = try #require(ManifestStore().entry(forVolumeId: "frus1961-63v11"))
        let url = try makeVolumeFixture(documentId: "d7", head: nil)
        defer { try? FileManager.default.removeItem(at: url) }
        let container = try ModelContainer.makeTestContainer()
        let ctx = container.mainContext

        // The header History's list passes for an untitled row: the line it drew.
        let header = ReadingHistoryTitle.identifier(volumeId: "frus1961-63v11", documentId: "d7")
        let vm = DocumentViewModel(entry: deepLinkEntry(documentId: "d7", header: header),
                                   volumeEntry: volumeEntry, parser: FRUSDocumentParser())
        await vm.load(volumeURL: url)
        #expect(vm.renderModel != nil, "the load succeeded, so either platform records the visit")
        #expect(vm.documentTitle == nil)

        vm.recordReadingHistory(projectId: nil, in: ctx)

        let record = try #require(try ctx.fetch(FetchDescriptor<ReadingHistoryEntry>()).first)
        #expect(record.displayTitle == nil, "the identifier pair was stored as the visit's title")
    }

    // MARK: - The document as read (L165)

    /// **Whatever a route in passed, a document that's been read goes by its own heading and number** (the owner's
    /// answer 732). A cross-reference passes its target's id as the heading, Citation Lookup the volume's id and the
    /// document's, a `frusexplorer://` link its volume's title, and none of the three a number. Until L165 the Mac
    /// drew whichever it was handed for as long as the document was open. Driven through the real load, so the
    /// heading and the number are the parse's, not values the test set.
    @Test("A document that's been read goes by its own heading and number, whoever opened it (L165)",
          arguments: ["d34", "frus1961-63v06 — d34", "Foreign Relations of the United States, 1961–1963, Volume VI, Kennedy-Khrushchev Exchanges", ""])
    func theDocumentReadNamesItself(passed: String) async throws {
        let heading = "34. Letter From President Kennedy to Chairman Khrushchev"
        let url = try makeVolumeFixture(documentId: "d34", attributes: #"n="34""#, head: heading)
        defer { try? FileManager.default.removeItem(at: url) }
        let entry = DocumentBrowserEntry(documentId: "d34", volumeId: "frus1961-63v06", header: passed,
                                         footnoteAnchor: "d34fn2")
        let vm = DocumentViewModel(entry: entry, volumeEntry: ManifestStore().entry(forVolumeId: "frus1961-63v06"),
                                   parser: FRUSDocumentParser())
        #expect(vm.entryAsRead == entry, "until it's read, what the route in passed is all there is")

        await vm.load(volumeURL: url)

        #expect(vm.renderModel != nil)
        #expect(vm.entryAsRead.header == heading)
        #expect(vm.entryAsRead.documentNumber == "34")
        #expect(vm.entryAsRead.id == entry.id, "the same document, under its own name")
        #expect(vm.entryAsRead.footnoteAnchor == "d34fn2", "and the rest of what was passed")
    }

    /// The heading handed on is the one the volume prints, not the name a list shows. A note headed only *Editorial
    /// Note* is listed as *Editorial Note 245* (#1372), and Research passes that name; a citation prints the heading,
    /// and names the document's number itself.
    @Test("A note opened from a list goes by its printed heading, not by the list's name for it (L165)")
    func theNoteReadGoesByItsPrintedHeading() async throws {
        let url = try makeVolumeFixture(documentId: "d245", attributes: #"n="245" subtype="editorial-note""#,
                                        head: "Editorial Note")
        defer { try? FileManager.default.removeItem(at: url) }
        let volume = try #require(ManifestStore().entry(forVolumeId: "frus1964-68v02"))
        let vm = DocumentViewModel(entry: deepLinkEntry(documentId: "d245", volumeId: "frus1964-68v02",
                                                        header: "Editorial Note 245"),
                                   volumeEntry: volume, parser: FRUSDocumentParser())
        await vm.load(volumeURL: url)
        #expect(vm.documentTitle == "Editorial Note 245", "the name a list and the iPhone's bar show")
        #expect(vm.entryAsRead.header == "Editorial Note")
        #expect(vm.entryAsRead.documentNumber == "245")
        // Its exports: the heading once, and Zotero's line for a note, which the door passed no flag for.
        #expect(vm.bibtexCitation?.contains("  title     = {Editorial Note},") == true, "\(vm.bibtexCitation ?? "-")")
        let item = try #require(vm.zoteroItem(tags: [], notes: []))
        #expect(item.title == "Document 245: Editorial Note")
        #expect(item.extra == "Editorial note")
    }

    /// A page with neither a heading nor a number keeps a real heading that was passed, and takes none from a stand-in:
    /// the bare id, the volume's title or History's pair of ids. No page in the 553 volumes is one (index version 79),
    /// so this is the rule for a copy of the reader's own. The places that draw a heading then show the id by their own
    /// rule, the Mac's toolbar in its monospaced face (`MacDocumentTitle.isFallback`).
    @Test("A page with no heading and no number keeps a real heading that was passed, and no stand-in (L165)")
    func theHeadlessPageTakesNoStandIn() async throws {
        let volume = try #require(ManifestStore().entry(forVolumeId: "frus1961-63v11"))
        let url = try makeVolumeFixture(documentId: "d7", head: nil)
        defer { try? FileManager.default.removeItem(at: url) }
        var headings: [String: String] = [:]
        for passed in ["Memorandum for the Record", "d7", volume.displayTitle,
                       ReadingHistoryTitle.identifier(volumeId: "frus1961-63v11", documentId: "d7")] {
            let vm = DocumentViewModel(entry: deepLinkEntry(documentId: "d7", header: passed),
                                       volumeEntry: volume, parser: FRUSDocumentParser())
            await vm.load(volumeURL: url)
            #expect(vm.renderModel != nil && vm.printedHeading == nil)
            headings[passed] = vm.entryAsRead.header
        }
        #expect(headings.removeValue(forKey: "Memorandum for the Record") == "Memorandum for the Record")
        #expect(headings.count == 3 && headings.values.allSatisfy(\.isEmpty), "\(headings)")
    }

    /// A load that failed read nothing, so the document keeps the name it came with: for a link into a volume that
    /// isn't on this Mac, the volume's title, over the page that offers to download it.
    @Test("A document that couldn't be read keeps the name it was opened under (L165)")
    func theUnreadDocumentKeepsItsName() async throws {
        let missing = FileManager.default.temporaryDirectory
            .appendingPathComponent("frus-docview-missing-\(UUID().uuidString).xml")
        let entry = deepLinkEntry(documentId: "d21")
        let vm = DocumentViewModel(entry: entry, volumeEntry: ManifestStore().entry(forVolumeId: "frus1961-63v11"),
                                   parser: FRUSDocumentParser())
        await vm.load(volumeURL: missing)
        #expect(vm.loadError != nil)
        #expect(vm.entryAsRead == entry)
    }

    // MARK: - The document as cited (L165, the owner's answer 742)

    /// **Whichever way a document was opened, its exports and its citation say the same.** In 1.1 each printed what the
    /// door had passed. Document 34, opened from Citation Lookup, went into BibTeX, RIS and Zotero under the title
    /// *Exact match*, and a Chicago note for it opened *Exact match, in…*; from a cross-reference the title was *d34*,
    /// and from a link the volume's. And from every door that passes no dateline, which is most, a Chicago or Turabian
    /// note left out the place and the date, and Zotero's item its document date. Handoff sent the same stand-ins.
    ///
    /// Driven through the real load with the volume's real catalogue entry, one case for each door, the first holding
    /// what the rest must give.
    @Test("A document is cited and exported the same whichever way it was opened (L165)", arguments: DocumentWayIn.all)
    func everyDoorCitesTheDocumentAlike(_ door: DocumentWayIn) async throws {
        let volume = try #require(ManifestStore().entry(forVolumeId: "frus1961-63v06"))
        let url = try DocumentWayIn.volumeFixture()
        defer { try? FileManager.default.removeItem(at: url) }
        let vm = DocumentViewModel(entry: door.entry, volumeEntry: volume, parser: FRUSDocumentParser())
        await vm.load(volumeURL: url)
        try #require(vm.renderModel != nil, "the fixture did not load")

        let bibtex = try #require(vm.bibtexCitation)
        #expect(bibtex.contains("\n  title     = {\(DocumentWayIn.heading)},\n"), "\(bibtex)")
        let ris = try #require(vm.risCitation)
        #expect(ris.contains("\nTI  - \(DocumentWayIn.heading)\n"), "\(ris)")
        let zotero = try #require(vm.zoteroItem(tags: [], notes: []))
        #expect(zotero.title == "Document 34: Letter From President Kennedy to Chairman Khrushchev")
        #expect(zotero.extra == "Document date: Washington, February 15, 1962.")

        // Each style formats the document itself, never by way of `CitationStyle.current`, which another suite may be
        // switching meanwhile.
        let volumeCited = FRUSVolumeMetadata(volume)
        func note(_ style: CitationStyle, _ document: FRUSDocumentMetadata) -> String {
            style.makeFormatter().format(document: document, volume: volumeCited)
        }
        for style in [CitationStyle.chicago, .turabian] {
            let words = note(style, vm.citedDocument)
            #expect(words.hasPrefix("President Kennedy to Chairman Khrushchev, letter, Washington, February 15, 1962, in "),
                    "\(style): \(words)")
        }
        // The history.state.gov style, the one a new reader has, names a document by its number alone, so it was right
        // from every door in 1.1 too.
        #expect(note(.historyAtState, vm.citedDocument)
                == note(.historyAtState, FRUSDocumentMetadata(citing: door.entry, printedNumber: "34")))

        #expect(DocumentView.title(of: vm.entryAsRead) == DocumentWayIn.heading, "the title Handoff sends")
    }

    /// **A chapter opened as a page of its own is cited by its heading, with no document number** (row L171, the owner's
    /// answer 747). Chapter 7 of the Cairo and Tehran conferences' volume was cited as Document 7, which is a message
    /// from Stalin. Search and Browse passed the number the index held, and a window that 1.1 left open on the chapter
    /// passes it still.
    @Test("A chapter is cited with no document number, whatever number was passed (L171)", arguments: ["7", nil])
    func theChapterIsCitedWithNoNumber(passed: String?) async throws {
        let heading = "7. The President’s Log at Tehran, November 27–December 2, 1943"
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>Test Volume</title></titleStmt></fileDesc></teiHeader>
          <text><body>
            <div type="chapter" xml:id="ch7">
              <head>\(heading)<note n="1" xml:id="ch7fn1">For the Log before November 27, see <ref target="#pg_293">p. 293</ref>.</note></head>
              <div type="document" xml:id="d353" n="353"><head>Log of the Trip</head><p>Saturday, November 27th.</p></div>
            </div>
          </body></text>
        </TEI>
        """
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("frus-docview-chapter-\(UUID().uuidString).xml")
        try xml.write(to: url, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: url) }
        let volume = try #require(ManifestStore().entry(forVolumeId: "frus1943CairoTehran"))
        let entry = DocumentBrowserEntry(documentId: "ch7", volumeId: "frus1943CairoTehran", documentNumber: passed,
                                         header: heading, dateline: nil)
        let vm = DocumentViewModel(entry: entry, volumeEntry: volume, parser: FRUSDocumentParser())
        await vm.load(volumeURL: url)
        try #require(vm.renderModel != nil, "the chapter did not load")

        #expect(vm.resolvedDocumentNumber == nil && vm.entryAsRead.documentNumber == nil)
        #expect(vm.entryAsRead.header == heading, "the heading keeps the chapter's number")
        #expect(vm.documentTitle == heading)
        let volumeCited = FRUSVolumeMetadata(volume)
        for style in CitationStyle.allCases {
            let words = style.makeFormatter().format(document: vm.citedDocument, volume: volumeCited)
            #expect(!words.contains("Document 7"), "\(style): \(words)")
        }
        #expect(vm.bibtexCitation?.contains("Document 7") == false, "\(vm.bibtexCitation ?? "-")")
        #expect(vm.risCitation?.contains("Document 7") == false, "\(vm.risCitation ?? "-")")
        let zotero = try #require(vm.zoteroItem(tags: [], notes: []))
        #expect(!zotero.title.hasPrefix("Document 7"), "\(zotero.title)")
    }

    /// The seven documents that print no heading are all numbered, and each is cited by its id, whatever was passed. A
    /// visit to one is recorded under the heading its door passed (``DocumentViewModel/readingHistoryTitle``), so
    /// History can hold *Exact match* for one, stored by 1.1, and hand it back.
    @Test("A numbered document that prints no heading is cited by its id, whatever was passed (L165)",
          arguments: ["Exact match", "frus1946v04 — d93", "frus1946v04 · d93", "d93", "Memorandum for the Record", ""])
    func theHeadlessDocumentIsCitedByItsId(passed: String) async throws {
        let volume = try #require(ManifestStore().entry(forVolumeId: "frus1946v04"))
        let url = try makeVolumeFixture(documentId: "d93", attributes: #"n="93""#, head: nil,
                                        dateline: "<date>undated</date>")
        defer { try? FileManager.default.removeItem(at: url) }
        let vm = DocumentViewModel(entry: deepLinkEntry(documentId: "d93", volumeId: "frus1946v04", header: passed),
                                   volumeEntry: volume, parser: FRUSDocumentParser())
        await vm.load(volumeURL: url)
        #expect(vm.renderModel != nil && vm.printedHeading == nil)
        #expect(vm.entryAsRead.header.isEmpty, "\(vm.entryAsRead.header)")
        #expect(vm.bibtexCitation?.contains("\n  title     = {d93},\n") == true, "\(vm.bibtexCitation ?? "-")")
        #expect(vm.risCitation?.contains("\nTI  - d93\n") == true, "\(vm.risCitation ?? "-")")
        #expect(vm.zoteroItem(tags: [], notes: [])?.title == "Document 93: d93")
        #expect(DocumentView.title(of: vm.entryAsRead) == "d93")
    }

    /// The dateline is read from the parse before the reader's own classification reshapes it: a document wrapped as a
    /// note gives none of its own (`IndexingPipeline.ownFieldNodes(of:)`). The classification is the reader's, so
    /// Zotero is told the document is a note.
    @Test("A document the reader has called an editorial note keeps its heading and dateline in a citation (L165)")
    func theDatelineOutlivesTheReadersClassification() async throws {
        let url = try DocumentWayIn.volumeFixture()
        defer { try? FileManager.default.removeItem(at: url) }
        let vm = DocumentViewModel(entry: deepLinkEntry(documentId: "d34", volumeId: "frus1961-63v06", header: "d34"),
                                   volumeEntry: ManifestStore().entry(forVolumeId: "frus1961-63v06"),
                                   parser: FRUSDocumentParser())
        vm.effectiveClassificationLookup = { _, _ in true }
        await vm.load(volumeURL: url)
        #expect(vm.parsedIsEditorialNote == false && vm.effectiveIsEditorialNote == true,
                "the classification did not take effect, or this test is vacuous")
        #expect(vm.citedDocument.header == DocumentWayIn.heading)
        #expect(vm.citedDocument.dateline == DocumentWayIn.dateline)
        #expect(vm.zoteroItem(tags: [], notes: [])?.extra == "Editorial note\nDocument date: Washington, February 15, 1962.")
    }

    /// Handoff's title is set in a view modifier, which no unit test can reach, so its source is read: the document goes
    /// as read, under `DocumentView.title(of:)`, whose words the test above holds. The Mac's reader sends `shown`, the
    /// same value (`MacChromeHonestyTests`).
    @Test("Handoff sends a document under its own heading once it's read (L165)")
    func handoffSendsTheDocumentAsRead() throws {
        let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/DocumentView/DocumentView.swift")
        let source = try String(contentsOf: file, encoding: .utf8)
        let activity = try #require(CitationLookupViewWiringTests.body(
            after: ".userActivity(AppActivityTypes.document, element: vm?.entryAsRead ?? entry)", in: source),
            "Handoff no longer sends the document as read")
        #expect(activity.hasPrefix("{ document, activity in activity.title = Self.title(of: document) "), "\(activity)")
    }

    /// Citation Lookup hands a document the heading its row shows (L173), and none where the index holds none. In 1.1 it
    /// handed the match's label, so the iPhone's bar said *Exact match* while the document loaded, and for good where the
    /// document prints no heading of its own; L165 had it hand over none at all, while a row knew none.
    @Test("Citation Lookup opens a result under its document's heading, and under no stand-in where it has none (L165, L173)")
    func citationLookupPassesNoStandIn() throws {
        let match = CitationMatch(documentId: "d34", volumeId: "frus1961-63v06", rank: 1,
                                  matchStrategy: .exactDocumentNumber, confidenceLabel: "Exact match")
        let heading = "34. Letter From President Kennedy to Chairman Khrushchev"
        let named = try #require(CitationLookupView.entry(for: match, heading: heading))
        #expect(named.header == heading && named.documentId == "d34" && named.volumeId == "frus1961-63v06")
        #expect(DocumentView.title(of: named) == heading, "the bar's name for it until it's read")
        let entry = try #require(CitationLookupView.entry(for: match, heading: nil))
        #expect(entry.header.isEmpty && entry.documentId == "d34" && entry.volumeId == "frus1961-63v06")
        #expect(DocumentView.title(of: entry) == "d34", "the bar's name for it until it's read")
        let volumeOnly = CitationMatch(documentId: "", volumeId: "frus1961-63v06", rank: 1,
                                       matchStrategy: .manifestOnly, confidenceLabel: "Volume found")
        #expect(CitationLookupView.entry(for: volumeOnly, heading: nil) == nil)

        // The Mac's half is not in this target's build, so its source is read.
        let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/Citation/CitationLookupView.swift")
        let open = try #require(CitationLookupViewWiringTests.body(
            after: "private func openMatch(_ match: CitationMatch)", in: try String(contentsOf: file, encoding: .utf8)))
        #expect(open.contains("header: name(of: match).heading ?? "
                              + "ReadingHistoryTitle.identifier(volumeId: match.volumeId, documentId: match.documentId)"),
                "\(open)")
        #expect(open.contains("Self.entry(for: match, heading: name(of: match).heading)"), "\(open)")
        #expect(!open.contains("confidenceLabel"))
    }

    // MARK: - Cross-Project Note Indicator

    @Test("refreshCrossProjectNoteCount counts notes not belonging to the active project")
    func crossProjectNoteCountReflectsOtherProjectNotes() throws {
        let container = try ModelContainer.makeTestContainer()
        let ctx = container.mainContext
        let activeProjectId = UUID()
        let otherProjectId = UUID()

        // Note belonging to active project — should not count
        let ownNote = ResearchNote(documentId: "d1", volumeId: "frus1969-76v01")
        ownNote.projectIds = [activeProjectId]
        ctx.insert(ownNote)

        // Two notes belonging to a different project — should count
        for _ in 0..<2 {
            let foreignNote = ResearchNote(documentId: "d1", volumeId: "frus1969-76v01")
            foreignNote.projectIds = [otherProjectId]
            ctx.insert(foreignNote)
        }

        let vm = DocumentViewModel(
            entry: makeEntry(documentId: "d1", volumeId: "frus1969-76v01"),
            volumeEntry: nil,
            parser: FRUSDocumentParser()
        )
        vm.refreshCrossProjectNoteCount(activeProjectId: activeProjectId, context: ctx)

        #expect(vm.crossProjectNoteCount == 2)
    }
}

// MARK: - PersonMentionBadgeTests

@MainActor
struct PersonMentionBadgeTests {

    // MARK: - MentionCountLoadedFromStore

    @Test("loadPersonMentionCount populates selectedPersonMentionCount from the store")
    func mentionCountLoadedFromStore() async throws {
        let (dir, dbURL, personStore) = try makePersonMentionStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        // Insert two documents that mention the same person ref
        try insertPersonMention(dbURL: dbURL, volumeId: "vol1", documentId: "d1", personRef: "kissinger-henry-a")
        try insertPersonMention(dbURL: dbURL, volumeId: "vol1", documentId: "d2", personRef: "kissinger-henry-a")
        try insertPersonMention(dbURL: dbURL, volumeId: "vol1", documentId: "d3", personRef: "nixon-richard-m")

        let entry = DocumentBrowserEntry(
            documentId: "d1", volumeId: "vol1",
            documentNumber: "1", header: "Test", dateline: nil, sourceNote: nil
        )
        let vm = DocumentViewModel(
            entry: entry,
            volumeEntry: nil,
            parser: FRUSDocumentParser(),
            personMentionStore: personStore
        )

        let person = PersonEntry(ref: "kissinger-henry-a", name: "Kissinger, Henry A.", description: nil)
        await vm.loadPersonMentionCount(for: person)

        #expect(vm.selectedPersonMentionCount == 2)
    }

    // MARK: - MentionCountZeroWithoutStore

    @Test("loadPersonMentionCount sets count to 0 when personMentionStore is nil")
    func mentionCountZeroWithoutStore() async throws {
        let entry = DocumentBrowserEntry(
            documentId: "d1", volumeId: "vol1",
            documentNumber: "1", header: "Test", dateline: nil, sourceNote: nil
        )
        let vm = DocumentViewModel(
            entry: entry,
            volumeEntry: nil,
            parser: FRUSDocumentParser(),
            personMentionStore: nil
        )

        let person = PersonEntry(ref: "kissinger-henry-a", name: "Kissinger, Henry A.", description: nil)
        await vm.loadPersonMentionCount(for: person)

        #expect(vm.selectedPersonMentionCount == 0)
    }
}

// MARK: - PersonMentionBadge Fixture Helpers

private func makePersonMentionStore() throws -> (dir: URL, dbURL: URL, store: PersonMentionStore) {
    let dir = FileManager.default.temporaryDirectory
        .appendingPathComponent("FRUSPersonBadge-\(UUID().uuidString)", isDirectory: true)
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    let dbURL = dir.appendingPathComponent("test.sqlite")

    let fts5 = try FTS5Store(databaseURL: dbURL)
    let volDir = dir.appendingPathComponent("volumes")
    try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
    _ = try IndexingPipeline(
        fts5Store: fts5,
        databaseURL: dbURL,
        volumesDirectory: volDir,
        concurrencyLimit: 1
    )
    let store = try PersonMentionStore(databaseURL: dbURL)
    return (dir, dbURL, store)
}

private func insertPersonMention(
    dbURL: URL,
    volumeId: String,
    documentId: String,
    personRef: String
) throws {
    var db: OpaquePointer?
    let rc = sqlite3_open_v2(dbURL.path, &db, SQLITE_OPEN_READWRITE | SQLITE_OPEN_FULLMUTEX, nil)
    guard rc == SQLITE_OK, let db else {
        throw PersonMentionError.databaseOpenFailed(message: "insertPersonMention: cannot open")
    }
    defer { sqlite3_close_v2(db) }
    let TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
    var stmt: OpaquePointer?
    sqlite3_prepare_v2(db,
        "INSERT OR IGNORE INTO person_mentions (volume_id, document_id, person_ref) VALUES (?, ?, ?)",
        -1, &stmt, nil)
    defer { sqlite3_finalize(stmt) }
    sqlite3_bind_text(stmt, 1, volumeId,   -1, TRANSIENT)
    sqlite3_bind_text(stmt, 2, documentId, -1, TRANSIENT)
    sqlite3_bind_text(stmt, 3, personRef,  -1, TRANSIENT)
    sqlite3_step(stmt)
}

// MARK: - SummarizationErrorSurfacingTests

/// A provider that always fails — used to verify that generation failures reach
/// `DocumentViewModel.summarizationError` instead of being silently logged.
private actor FailingSummarizationProvider: SummarizationProvider {
    var isAvailable: Bool = true
    var contextWindowTokenLimit: Int = 3_072

    func summarize(
        request: SummarizationRequest,
        prompt: SummarizationPromptSnapshot
    ) async throws -> SummarizationResult {
        throw SummarizationError.providerUnavailable
    }
}

@Suite("DocumentViewModel — summarization error surfacing")
@MainActor
struct SummarizationErrorSurfacingTests {

    @Test("A failed generation sets summarizationError; a new attempt clears it first")
    func failureSetsError() async throws {
        let schema = Schema([
            ResearchNote.self, UserTag.self, Collection.self, GeneratedSummary.self,
            SummarizationPrompt.self, Project.self, ReadingHistoryEntry.self,
            SearchHistoryEntry.self, DocumentHighlight.self, DocumentTagAssignment.self,
            SavedSearch.self,
        ])
        let container = try ModelContainer(
            for: schema,
            configurations: ModelConfiguration(schema: schema, isStoredInMemoryOnly: true,
                                               cloudKitDatabase: .none)
        )
        let context = ModelContext(container)

        let vm = DocumentViewModel(
            entry: DocumentBrowserEntry(
                documentId: "d1", volumeId: "frus1969-76v01", header: "Memo"),
            volumeEntry: nil,
            parser: FRUSDocumentParser()
        )
        vm.documentPlainText = "Some document text to summarize."

        let prompt = SummarizationPrompt(
            name: "Test", promptText: "Summarize: {document_text}")
        context.insert(prompt)

        let service = SummarizationService(modelContainer: container)
        await vm.generateSummary(
            prompt: prompt,
            provider: FailingSummarizationProvider(),
            service: service,
            activeProjectId: nil,
            context: context
        )

        #expect(vm.summarizationError != nil,
                "generation failure must surface to the UI, not just the console")
        #expect(vm.isSummarizing == false)
    }
}

// MARK: - EnvironmentSelfReferenceTests

/// A view may not READ an environment key whose value it also INSTALLS, when that value is a
/// closure-wrapping action.
///
/// ## The hang this prevents
/// `DocumentView` installs an `OpenURLAction` to route `frusexplorer://` links
/// (`.environment(\.openURL, OpenURLAction { … })`) and *also* declared
/// `@Environment(\.openURL)`, which its own action's `.external` branch then called.
/// `OpenURLAction` wraps a closure and — confirmed against the SDK interface — conforms only to
/// `Sendable`, never `Equatable`. SwiftUI therefore cannot prove a freshly-built one equal to the
/// last, so **every body evaluation published a "new" `\.openURL`, invalidating the view that read
/// it, which rebuilt the action.** Self-sustaining.
///
/// Measured on an iPad with a body counter armed: **750+ `DocumentView.body` evaluations for one
/// document open, accelerating 3/s → 31/s**, `_printChanges` naming `_openURL` nearly every time.
/// Downstream that was 90s of CPU in 101s, SwiftUI's "Update NavigationRequestObserver tried to
/// update multiple times per frame", and a `0x8BADF00D` scene-update watchdog kill — the app
/// showing a stale spinner and accepting no touches while the document had in fact loaded.
///
/// ## Why a source audit
/// There is no runtime coverage of the reader: `UIObstructionTests` Scenario 7 was written for
/// this surface and withdrawn because every XCUI query over the document reader times out after
/// ~180s (the WKWebView's accessibility tree defeats the query engine). A source rule is what is
/// available, and the declaration it forbids reads as entirely ordinary — which is exactly why it
/// survived review.
///
/// Version history:
///   1.0 — build 38: the iPad document-reader render loop
@Suite("Environment self-reference")
struct EnvironmentSelfReferenceTests {

    private static func documentViewSource() throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
        let text = try String(
            contentsOf: root.appending(path: "FRUSExplorer/DocumentView/DocumentView.swift"),
            encoding: .utf8)
        #expect(text.count > 10_000, "DocumentView moved?")
        return text
    }

    /// The `DocumentView` struct's own source — from its declaration to the next top-level type.
    ///
    /// Scoped to the struct on purpose: `DocumentShareMenu`, further down the same file, reads
    /// `\.openURL` legitimately. It is a CHILD of the installed action, which is the whole point of
    /// installing one. Only the installing view must not also read it.
    private static func documentViewStruct(in text: String) throws -> Substring {
        let start = try #require(text.range(of: "\nstruct DocumentView: View {")).lowerBound
        let after = text.index(start, offsetBy: 30)
        let end = text.range(of: "\nstruct ", range: after..<text.endIndex)?.lowerBound
            ?? text.range(of: "\nprivate struct ", range: after..<text.endIndex)?.lowerBound
            ?? text.endIndex
        return text[start..<end]
    }

    @Test("DocumentView does not read the openURL action it installs")
    func documentViewDoesNotReadItsOwnOpenURL() throws {
        let text = try Self.documentViewSource()
        let view = try Self.documentViewStruct(in: text)

        // Anti-vacuity: if the install ever moves, this test is checking nothing and must say so
        // rather than passing.
        //
        // NON-COMMENT LINES ONLY, and that is not fussiness — the first version of this check was
        // a plain `contains`, and it passed with the install deleted, because the comment beside
        // the fix QUOTES `.environment(\.openURL, OpenURLAction { … })` while explaining it. A
        // guard satisfied by prose about the thing it guards is worse than no guard.
        let installs = view.split(separator: "\n").contains { line in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            return !trimmed.hasPrefix("//") && !trimmed.hasPrefix("///")
                && trimmed.contains(".environment(\\.openURL, OpenURLAction")
        }
        #expect(installs,
                """
                DocumentView no longer installs an OpenURLAction. If frusexplorer:// routing moved, \
                move this guard with it — as written it now proves nothing.
                """)

        let reads = view.split(separator: "\n").first { line in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            return trimmed.hasPrefix("@Environment(\\.openURL)") && !trimmed.hasPrefix("//")
        }
        #expect(reads == nil,
                """
                DocumentView declares `@Environment(\\.openURL)` while also installing an \
                `OpenURLAction`. OpenURLAction is not Equatable, so each body evaluation publishes \
                a value SwiftUI must treat as new — invalidating this view, which rebuilds the \
                action. That loop hung the iPad reader until the watchdog killed it. External links \
                go to `UIApplication.shared.open`. Offending line: \(reads.map(String.init) ?? "")
                """)
    }

    /// The replacement has to still open external links, or the guard above is satisfied by a
    /// regression that simply drops the behaviour.
    @Test("External cross-reference links still reach the system opener")
    func externalLinksStillOpen() throws {
        let text = try Self.documentViewSource()
        let handler = try #require(text.range(of: "func handleCrossRefTap")).lowerBound
        // Slice to the NEXT declaration, not a fixed prefix. A fixed 1,600-character window was
        // the first thing written here and it failed immediately: the comment explaining why
        // `UIApplication.shared.open` replaced `openURL` is itself long enough to push the call
        // out of the window. A test whose reach depends on how much prose sits above the line it
        // checks is a test that will start lying the next time someone documents something.
        let after = text.index(handler, offsetBy: 40)
        let end = text.range(of: "\n    private func ", range: after..<text.endIndex)?.lowerBound
            ?? text.endIndex
        let body = text[handler..<end]
        #expect(body.contains("case .external"), "the external branch is gone")
        #expect(body.contains("UIApplication.shared.open"),
                "the .external branch no longer opens the URL — links now go nowhere")
    }
}

// MARK: - The rail through a rebuild (L37, F11) and a return (L109, #2043)

/// *Open Documents In* is applied when a document opens, and not when its reader is built again by a layout that
/// changed with width (L37, F11) or comes back to its document, its tab chosen again or Back gone to it (L109, #2043):
/// `DocumentView.readerStart(builtAgain:openedHere:document:arrivedByBack:)`,
/// `DocumentView.railSetting(for:isPhone:start:)` and `ReaderRebuildLedger`.
///
/// The UI halves are `RailAtCompactWidthTests.testUnderReadAResizeAcrossBrowsesTwoPaneWidthKeepsTheRail`, which
/// resizes a window across Browse's two-pane width under Read, and
/// `RailAtCompactWidthTests.testUnderReadReturningToTheReadersTabKeepsTheRail`, which leaves Browse's tab and chooses
/// it again. These pin the rules and the ledger, both orders SwiftUI may stop and start the two readers in among them.
///
/// Version history:
///   1.0 — L37 (F11): initial implementation
///   1.1 — L109 (#2043): a reader's return writes nothing (`readerStart`, the rule's `start:`), and a later open of
///          the document is named as the ledger reads it, no rebuild, since going back to it is the reader's return
@Suite("The rail through a reader's rebuild and its return")
@MainActor
struct RailThroughRebuildTests {

    private static let scene = "4D3C2B1A-0000-4000-8000-000000000037"
    private static let document = ReaderRebuildLedger.Key(scene: scene, document: "frus1961-63v06/d1")
    private static let otherDocument = ReaderRebuildLedger.Key(scene: scene, document: "frus1961-63v06/d2")

    // MARK: The rule

    @Test("An iPad's open applies the mode: Read closes the rail, Research opens it, Remember Last leaves it")
    func anOpenAppliesTheMode() {
        #expect(DocumentView.railSetting(for: .read, isPhone: false, start: .opened) == false)
        #expect(DocumentView.railSetting(for: .research, isPhone: false, start: .opened) == true)
        #expect(DocumentView.railSetting(for: .rememberLast, isPhone: false, start: .opened) == nil)
    }

    @Test("An iPad reader built again or come back to its document writes nothing, under every mode (F11, #2043)",
          arguments: DefaultDocumentMode.allCases, [DocumentView.ReaderStart.builtAgain, .returned])
    func aRebuildOrAReturnWritesNothing(mode: DefaultDocumentMode, start: DocumentView.ReaderStart) {
        #expect(DocumentView.railSetting(for: mode, isPhone: false, start: start) == nil)
    }

    @Test("An iPhone closes the rail at every start (#404)",
          arguments: DefaultDocumentMode.allCases, [DocumentView.ReaderStart.opened, .builtAgain, .returned])
    func anIPhoneAlwaysCloses(mode: DefaultDocumentMode, start: DocumentView.ReaderStart) {
        #expect(DocumentView.railSetting(for: mode, isPhone: true, start: start) == false)
    }

    // MARK: How a start came about (L109, #2043)

    @Test("A reader's first run is an open, and another document in place is one, a link's or a page turn's")
    func aFirstRunAndANewDocumentAreOpens() {
        #expect(DocumentView.readerStart(builtAgain: false, openedHere: nil, document: Self.document.document,
                                         arrivedByBack: false) == .opened)
        #expect(DocumentView.readerStart(builtAgain: false, openedHere: Self.otherDocument.document,
                                         document: Self.document.document, arrivedByBack: false) == .opened)
    }

    @Test("A run for the document the reader last ran for is a return: its tab chosen again, or Back uncovering it")
    func aRunForItsOwnDocumentIsAReturn() {
        #expect(DocumentView.readerStart(builtAgain: false, openedHere: Self.document.document,
                                         document: Self.document.document, arrivedByBack: false) == .returned)
    }

    @Test("A document Back went to in Browse's two-pane layout is a return, though the reader last showed another")
    func aDocumentBackWentToIsAReturn() {
        #expect(DocumentView.readerStart(builtAgain: false, openedHere: Self.otherDocument.document,
                                         document: Self.document.document, arrivedByBack: true) == .returned)
        // A reader the pane builds for it, as Back from a level that is no document builds one, returns too.
        #expect(DocumentView.readerStart(builtAgain: false, openedHere: nil, document: Self.document.document,
                                         arrivedByBack: true) == .returned)
    }

    @Test("A rebuild is a rebuild, whatever else is true of the run",
          arguments: [nil, "frus1961-63v06/d1", "frus1961-63v06/d2"] as [String?], [false, true])
    func aRebuildIsARebuild(openedHere: String?, arrivedByBack: Bool) {
        #expect(DocumentView.readerStart(builtAgain: true, openedHere: openedHere, document: Self.document.document,
                                         arrivedByBack: arrivedByBack) == .builtAgain)
    }

    // MARK: The ledger

    @Test("A first reader of a document is an open")
    func aFirstReaderIsAnOpen() {
        let ledger = ReaderRebuildLedger()
        #expect(ledger.readerStarts(showing: Self.document, at: .now) == false)
    }

    @Test("A reader started just after another of its document stopped is a rebuild")
    func aStartJustAfterAStopIsARebuild() {
        let ledger = ReaderRebuildLedger()
        let t0 = ContinuousClock.now
        _ = ledger.readerStarts(showing: Self.document, at: t0)
        ledger.readerStops(showing: Self.document, at: t0.advanced(by: .seconds(30)))
        #expect(ledger.readerStarts(showing: Self.document, at: t0.advanced(by: .seconds(30) + .milliseconds(16))))
    }

    @Test("A reader started while another of its document still shows it is a rebuild, whose stop comes after")
    func aStartBeforeTheStopIsARebuild() {
        let ledger = ReaderRebuildLedger()
        let t0 = ContinuousClock.now
        _ = ledger.readerStarts(showing: Self.document, at: t0)
        #expect(ledger.readerStarts(showing: Self.document, at: t0.advanced(by: .seconds(30))))
        ledger.readerStops(showing: Self.document, at: t0.advanced(by: .seconds(30) + .milliseconds(16)))
        // The rebuilt reader leaves in its turn, and a reader of the document much later opens it.
        ledger.readerStops(showing: Self.document, at: t0.advanced(by: .seconds(60)))
        #expect(ledger.readerStarts(showing: Self.document, at: t0.advanced(by: .seconds(90))) == false)
    }

    @Test("A document opened again after the window is no rebuild")
    func aLaterStartIsAnOpen() {
        let ledger = ReaderRebuildLedger()
        let t0 = ContinuousClock.now
        _ = ledger.readerStarts(showing: Self.document, at: t0)
        ledger.readerStops(showing: Self.document, at: t0.advanced(by: .seconds(5)))
        let later = t0.advanced(by: .seconds(5) + ReaderRebuildLedger.window + .milliseconds(1))
        #expect(ledger.readerStarts(showing: Self.document, at: later) == false)
    }

    @Test("Another document is an open, however near its start comes to a stop")
    func anotherDocumentIsAnOpen() {
        let ledger = ReaderRebuildLedger()
        let t0 = ContinuousClock.now
        _ = ledger.readerStarts(showing: Self.document, at: t0)
        ledger.readerStops(showing: Self.document, at: t0.advanced(by: .seconds(5)))
        #expect(ledger.readerStarts(showing: Self.otherDocument, at: t0.advanced(by: .seconds(5))) == false)
    }

    @Test("A reader of the same document in another scene is an open")
    func anotherSceneIsAnOpen() {
        let ledger = ReaderRebuildLedger()
        let t0 = ContinuousClock.now
        _ = ledger.readerStarts(showing: Self.document, at: t0)
        let elsewhere = ReaderRebuildLedger.Key(scene: "4D3C2B1A-0000-4000-8000-000000000038",
                                                document: Self.document.document)
        #expect(ledger.readerStarts(showing: elsewhere, at: t0.advanced(by: .milliseconds(16))) == false)
    }

    @Test("A stop with no start counted changes nothing")
    func anUncountedStopChangesNothing() {
        let ledger = ReaderRebuildLedger()
        let t0 = ContinuousClock.now
        ledger.readerStops(showing: Self.document, at: t0)
        #expect(ledger.readerStarts(showing: Self.document, at: t0.advanced(by: .milliseconds(16))) == false)
    }
}
