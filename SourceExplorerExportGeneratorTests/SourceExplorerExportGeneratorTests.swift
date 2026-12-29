// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
@testable import SourceExplorerExportGeneratorCore
import CollectionAuthorityGeneratorCore
import CentralFilesIndexGeneratorCore
import SourceNoteKit
import VolumeSourcesIndexGeneratorCore

// MARK: - AuthorityLookupParityTests

/// Fixture table locking `AuthorityLookup` to the app's `CollectionAuthorityIndex` lookup
/// contract (`FRUSCoreKit/SourceExplorer/CollectionAuthority.swift:143-167`, the documented
/// 4-step order, and `:242-285`, the lookup implementations). One case per branch — if either
/// copy drifts, a case here fails (the CrossRefKit parity pattern).
struct AuthorityLookupParityTests {

    /// Records covering every lookup branch.
    private func fixtureLookup() -> AuthorityLookup {
        AuthorityLookup(collections: [
            AuthorityCollection(id: "lot:64D199", name: "Conference Files",
                                lotFileNorm: "64D199", naId: "1000",
                                catalogURL: "https://catalog.archives.gov/id/1000"),
            AuthorityCollection(id: "txt:johnson library|national security file",
                                name: "National Security File",
                                repository: "Johnson Library", naId: "2000"),
            // The sole unattributed text record carrying its segment (step 3's bridge target).
            AuthorityCollection(id: "txt:|conference dossiers", name: "Conference Dossiers"),
            // A uniquely-aliased record (step 4).
            AuthorityCollection(id: "txt:truman library|psf",
                                name: "President's Secretary's Files",
                                aliases: ["PSF Chronological File"]),
            // Two records sharing an alias — ambiguous, must never resolve via step 4.
            AuthorityCollection(id: "txt:ford library|shared name", name: "Shared Name"),
            AuthorityCollection(id: "txt:reagan library|shared name two", name: "Shared Name Two",
                                aliases: ["Shared Name"]),
        ])
    }

    @Test("step 1: the lot key always wins")
    func lotKeyWins() {
        let lookup = fixtureLookup()
        #expect(lookup.record(forLotNorm: "64D199")?.name == "Conference Files")
        // Via the parsed-note entry point: a lot-carrying parse resolves through its lot.
        let parsed = SourceNoteParser().parse("Department of State, Conference Files: Lot 64 D 199, CF 100.")
        #expect(lookup.record(forParsed: parsed, note: "Department of State, Conference Files: Lot 64 D 199, CF 100.")?.id == "lot:64D199")
    }

    @Test("step 2: the repository-scoped text key resolves")
    func repoScopedKey() {
        let lookup = fixtureLookup()
        #expect(lookup.record(repository: "Johnson Library",
                              leadingSegment: "National Security File")?.naId == "2000")
    }

    @Test("step 3: the guarded unattributed bucket bridges a sole, non-generic segment")
    func unattributedBridge() {
        let lookup = fixtureLookup()
        // A repository the fixture doesn't key ("Kennedy Library") + a segment carried only
        // by the unattributed record → the guard bridges.
        #expect(lookup.record(repository: "Kennedy Library",
                              leadingSegment: "Conference Dossiers")?.id == "txt:|conference dossiers")
        // A GENERIC lead segment must never bridge, even for a keyed repository — the
        // guard's first condition (mirrors the app's isGenericLead gate; "Subject Files"
        // plural-folds to the listed "subject file" generic).
        #expect(CollectionKeying.isGenericLead(CollectionKeying.segmentNorm("Subject Files")))
        #expect(lookup.record(repository: "Kennedy Library",
                              leadingSegment: "Subject Files") == nil)
    }

    @Test("step 4: a unique alias resolves; a shared alias never does")
    func aliasResolution() {
        let lookup = fixtureLookup()
        #expect(lookup.record(repository: "Truman Library",
                              leadingSegment: "PSF Chronological File")?.id == "txt:truman library|psf")
        // "Shared Name" is carried by two records — ambiguous, resolves to neither.
        #expect(lookup.uniqueRecord(forAliasNorm: CollectionKeying.segmentNorm("Shared Name")) == nil)
    }

    /// N-4 step 1 parity: step 4's alias map is global, so an unambiguous alias owned by
    /// one manuscript repository is reachable from a citation naming a different one.
    /// Measured on the shipped artifact, seven corpus citations did exactly that.
    @Test("step 4 guard: an alias never bridges between two manuscript repositories")
    func crossRepositoryAliasGuard() {
        let lookup = AuthorityLookup(collections: [
            AuthorityCollection(id: "txt:carter library|records of the office of the staff secretary",
                                name: "Records of the Office of the Staff Secretary",
                                repository: "Carter Library", naId: "3000"),
            AuthorityCollection(id: "txt:department of state|bandow file",
                                name: "Bandow Files", repository: "Department of State"),
        ])
        // Precondition: the raw alias hit exists, so the guard is what refuses it.
        #expect(lookup.uniqueRecord(forAliasNorm: CollectionKeying
            .segmentNorm("Records of the Office of the Staff Secretary"))?.naId == "3000")
        #expect(lookup.record(repository: "Eisenhower Library",
                              leadingSegment: "Records of the Office of the Staff Secretary") == nil,
                "an Eisenhower citation must not reach the Carter Library's cluster")
        // The owning repository still resolves.
        #expect(lookup.record(repository: "Carter Library",
                              leadingSegment: "Records of the Office of the Staff Secretary")?
            .naId == "3000")
        // A creating-agency record is not a rival building — deliberately untouched.
        #expect(lookup.record(repository: "Reagan Library",
                              leadingSegment: "Bandow Files")?.id
                == "txt:department of state|bandow file")
        // A citation naming no repository still resolves through the alias step.
        #expect(lookup.record(repository: nil,
                              leadingSegment: "Records of the Office of the Staff Secretary")?
            .naId == "3000")
    }

    @Test("no identity → no record (foreign archives, previously published, unrecognized)")
    func noIdentityCases() {
        let lookup = fixtureLookup()
        let parsed = SourceNoteParser().parse("Printed from a copy that was released by the British Foreign Office.")
        #expect(lookup.record(forParsed: parsed, note: "Printed from a copy…") == nil)
    }

    /// #351 domain guard parity: a presidential-library note must never resolve to a State
    /// lot-file cluster, matching the app's `CollectionAuthorityIndex.domainFiltered`.
    @Test("#351 domain guard: a presidential-library note never resolves to a lot cluster")
    func presidentialLibraryDomainGuard() {
        let lookup = AuthorityLookup(collections: [
            AuthorityCollection(id: "lot:66D204", name: "Presidential Correspondence",
                                lotFileNorm: "66D204", aliases: ["Presidential Files"]),
        ])
        // Precondition: the raw alias bridge to the lot exists (keeps the test non-vacuous).
        #expect(lookup.uniqueRecord(
            forAliasNorm: CollectionKeying.segmentNorm("Presidential Files"))?.id == "lot:66D204")
        let libParse = ParsedSourceNote.presidentialLibrary(
            library: "Carter Library", collection: "Presidential Files", fileIdentifier: nil)
        #expect(lookup.record(forParsed: libParse,
                              note: "Carter Library, Presidential Files, Box 1.")?
            .id.hasPrefix("lot:") != true,
            "a library note must never land on a State lot cluster")
        // domainFiltered isolates the rule: lot record rejected for a library note, kept for a lot note.
        let lotRec = AuthorityCollection(id: "lot:66D204", name: "x", lotFileNorm: "66D204")
        #expect(AuthorityLookup.domainFiltered(lotRec, for: libParse) == nil)
        let lotParse = ParsedSourceNote.lotFile(recordGroup: nil, lotNumber: "66 D 204",
                                                fileIdentifier: nil)
        #expect(AuthorityLookup.domainFiltered(lotRec, for: lotParse)?.id == "lot:66D204")
    }
}

// MARK: - DocumentYearExtractorTests

/// Verifies the id-keyed year extraction from `frus:doc-dateTime-min` attributes.
struct DocumentYearExtractorTests {

    @Test("years keyed by xml:id; undated and id-less divs omitted; nesting safe")
    func extraction() async throws {
        let xml = """
        <TEI xmlns:frus="http://history.state.gov/frus/ns/1.0">
          <div type="chapter">
            <div type="document" xml:id="d1" frus:doc-dateTime-min="1946-03-05T00:00:00">
              <div type="section"><p>nested non-document div</p></div>
            </div>
            <div type="document" xml:id="d2">undated</div>
            <div type="document" frus:doc-dateTime-min="1950-01-01T00:00:00">no id</div>
            <div type="document" xml:id="d3" frus:doc-dateTime-min="1907-11-20T00:00:00"/>
          </div>
        </TEI>
        """
        let years = try await DocumentYearExtractor.extract(fromXML: Data(xml.utf8), volumeId: nil)
        #expect(years["d1"] == 1946)
        #expect(years["d2"] == nil, "a document with no dateline and no date has no year")
        #expect(years["d3"] == 1907)
        #expect(years[""] == nil, "a document with no id is keyed by none")
    }

    /// The export read the attribute alone, where Source Explorer reads the dateline: 8,175 documents of the
    /// catalogue had another year in the export than on screen (#1976). Each document here is one way the two
    /// differed: a dateline of another year than the TEI's date, none at all, a time group misread as a year,
    /// and an original's slip the editors correct in brackets.
    @Test("the dateline's year comes first and the document's date after it, as Source Explorer reads them (#1976)")
    func datelineFirst() async throws {
        let xml = """
        <TEI xmlns:frus="http://history.state.gov/frus/ns/1.0"><text><body>
          <div type="document" xml:id="d1" frus:doc-dateTime-min="1910-05-01T00:00:00-05:00">
            <head>A despatch</head><opener><dateline>Washington, May 1, 1914.</dateline></opener>
            <note type="source">File No. 697/43.</note>
          </div>
          <div type="document" xml:id="d2" frus:doc-dateTime-min="1908-03-02T00:00:00-05:00">
            <head>A memorandum</head><note type="source">File No. 697/43.</note>
          </div>
          <div type="document" xml:id="d3" frus:doc-dateTime-min="1972-10-22T00:00:00-05:00">
            <head>A telegram</head><opener><dateline>Saigon, October 22, 1515Z.</dateline></opener>
          </div>
          <div type="document" xml:id="d4" frus:doc-dateTime-min="1924-10-22T00:00:00-05:00">
            <head>A despatch</head>
            <opener><dateline>Habana, October 22, 1924 [1925]. [Received October 27.]</dateline></opener>
          </div>
        </body></text></TEI>
        """
        let years = try await DocumentYearExtractor.extract(fromXML: Data(xml.utf8), volumeId: nil)
        #expect(years == ["d1": 1914, "d2": 1908, "d3": 1972, "d4": 1925])
    }

    /// A dateline that misprints its year is filed under the Office of the Historian's (#2071, the owner's answer
    /// 210), as the views hydrate it: where the Office marks the dateline's date as an apparent typo (`frus1910`
    /// d91's shape, a second opener whose `<date>` carries the mark over *February 5, 1914*), and where the printed
    /// year is ten or more years outside the volume's and the Office's is inside them. A slip of seven years stays as
    /// printed, as `frus1914` d602's *February 11, 1907* does, which its neighbour confirms; and with no volume only
    /// the mark tells a misprint.
    @Test("a misprinted dateline is filed under the Office's year, as the views read it (#2071)")
    func misprintedDateline() async throws {
        let xml = """
        <TEI xmlns:frus="http://history.state.gov/frus/ns/1.0"><text><body>
          <div type="document" xml:id="d91" frus:doc-dateTime-min="1910-02-05T00:00:00-05:00">
            <head>A telegram</head>
            <opener><seg rendition="#center">[Telegram—Paraphrase.]</seg></opener>
            <opener><dateline><placeName>Bucharest</placeName>, <date
              ana="#date_apparent-typo-based-on-document-content" calendar="gregorian"
              when="1910-02-05"><hi rend="italic">February 5, 1914</hi></date>.</dateline></opener>
          </div>
          <div type="document" xml:id="d28" frus:doc-dateTime-min="1910-05-19T00:00:00-05:00">
            <head>A telegram</head><opener><dateline>Lisbon, May 19, 1880.</dateline></opener>
          </div>
          <div type="document" xml:id="d602" frus:doc-dateTime-min="1910-02-11T00:00:00-05:00">
            <head>A note</head><opener><dateline>Washington, February 11, 1903.</dateline></opener>
          </div>
        </body></text></TEI>
        """
        let years = try await DocumentYearExtractor.extract(fromXML: Data(xml.utf8), volumeId: "frus1910")
        #expect(years == ["d91": 1910, "d28": 1910, "d602": 1903])
        let unplaced = try await DocumentYearExtractor.extract(fromXML: Data(xml.utf8), volumeId: nil)
        #expect(unplaced == ["d91": 1910, "d28": 1880, "d602": 1903], "with no volume, only the mark tells a misprint")
    }
}

// MARK: - ExportRecordTests

/// Verifies record construction per strategy against synthetic bundled artifacts.
struct ExportRecordTests {

    /// A minimal central-files index: one clean lot, one flagged lot, one numerical roll.
    private func fixtureCentralFiles() throws -> (CentralFilesIndexGeneratorCore.CentralFilesIndex, URL) {
        let json = """
        {
          "schemaVersion": 1, "generated": "2026-07-17",
          "numericalFile": {
            "seriesNaId": "654171", "microfilm": "M862",
            "rolls": [
              { "naId": "19779400", "title": "Numerical File: 500-599", "caseStart": 500,
                "caseEnd": 599, "catalogURL": "https://catalog.archives.gov/id/19779400" },
              { "naId": "19779414", "title": "Numerical File: 600-720", "caseStart": 600,
                "caseEnd": 720, "catalogURL": "https://catalog.archives.gov/id/19779414" },
              { "naId": "19779415", "title": "Numerical File: 721-760", "caseStart": 721,
                "caseEnd": 760, "catalogURL": "https://catalog.archives.gov/id/19779415" }
            ]
          },
          "countrySeries": [],
          "lotFiles": [
            { "lotNumber": "64D199", "recordGroup": "RG 59", "naId": "1000",
              "title": "Conference Files, 1949-1963", "catalogURL": "https://catalog.archives.gov/id/1000",
              "matchType": "control" },
            { "lotNumber": "32D66", "recordGroup": "RG 59", "naId": "9999",
              "title": "Ford Library staff file", "catalogURL": "https://catalog.archives.gov/id/9999",
              "matchType": "control", "ancestryLacksRecordGroup": true }
          ]
        }
        """
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("cfi-\(UUID().uuidString).json")
        try Data(json.utf8).write(to: url)
        let index = try JSONDecoder().decode(
            CentralFilesIndexGeneratorCore.CentralFilesIndex.self, from: Data(json.utf8))
        return (index, url)
    }

    private func fixtureVolumeSources() throws -> VolumeSourcesIndex {
        let json = """
        {
          "schemaVersion": 2, "generated": "2026-07-17",
          "recordGroups": {
            "59": { "naId": "302021", "catalogURL": "https://catalog.archives.gov/id/302021",
                    "title": "General Records of the Department of State", "recordGroup": "59",
                    "matchType": "manual" }
          },
          "lots": {
            "70D48": { "naId": "3000", "catalogURL": "https://catalog.archives.gov/id/3000",
                       "title": "Subject Files of the Office of X", "recordGroup": "59",
                       "matchType": "api" }
          },
          "majorCollections": []
        }
        """
        return try JSONDecoder().decode(VolumeSourcesIndex.self, from: Data(json.utf8))
    }

    private func makeRecord(note: String, year: Int?,
                            volumeId: String = "frusTEST") throws -> SourceExplorerExportRecord {
        let (centralFiles, url) = try fixtureCentralFiles()
        defer { try? FileManager.default.removeItem(at: url) }
        let lotResolver = try BundledLotResolver(indexURL: url)
        return SourceExplorerExportRunner.exportRecord(
            volumeId: volumeId, documentId: "d1", rawNote: note, documentYear: year,
            parser: SourceNoteParser(), lotResolver: lotResolver, centralFiles: centralFiles,
            volumeSources: try fixtureVolumeSources(),
            authority: AuthorityLookup(collections: []))
    }

    @Test("a clean lot resolves through the bundle → resolvedLotBundle")
    func lotResolves() throws {
        let record = try makeRecord(
            note: "Department of State, Conference Files: Lot 64 D 199, CF 100.", year: 1961)
        #expect(record.strategy == "lotFile")
        #expect(record.resolution.lotBundle?.naId == "1000")
        #expect(record.resolution.lotBundleMiss == nil)
        #expect(record.offlineOutcome == "resolvedLotBundle")
        #expect(record.derived.lotFileNorm == "64D199")
    }

    @Test("a flagged lot is excluded by the #321 guard and says why")
    func flaggedLotExcluded() throws {
        let record = try makeRecord(
            note: "Department of State, Staff Files: Lot 32 D 66, Box 1.", year: 1975)
        #expect(record.resolution.lotBundle == nil)
        #expect(record.resolution.lotBundleMiss == "flaggedAncestryLacksRecordGroup")
        // Still live-queryable (lotFile has a catalog route), so the outcome is liveRouteOnly.
        #expect(record.offlineOutcome == "liveRouteOnly")
    }

    @Test("an unknown lot reports notInBundle")
    func unknownLot() throws {
        let record = try makeRecord(
            note: "Department of State, Files: Lot 99 D 999.", year: 1960)
        #expect(record.resolution.lotBundleMiss == "notInBundle")
    }

    @Test("a File No. citation in the 1906–1910 window resolves numerical rolls")
    func numericalFileResolves() throws {
        let record = try makeRecord(note: "File No. 697/43.", year: 1907)
        #expect(record.strategy == "centralDecimalFile")
        #expect(record.resolution.numericalFileRolls?.first?.naId == "19779414")
        #expect(record.offlineOutcome == "resolvedNumericalFile")
    }

    @Test("a File No. outside roll coverage reports the gap")
    func numericalCoverageGap() throws {
        let record = try makeRecord(note: "File No. 5000/1.", year: 1908)
        #expect(record.resolution.numericalFileRolls == nil)
        #expect(record.resolution.numericalFileCoverageGap == true)
    }

    /// The fixture's rolls hold cases 511 and 723, so a decimal citation read as a case would list them: the
    /// export did, for about 335 records, while the app's views have refused the case since #722 (#1974).
    @Test("a decimal-era citation in the 1906–1910 window gets no roll, and a numerical one still does (#1974)")
    func decimalCitationInTheWindowGetsNoRoll() throws {
        for note in ["File No. 723.2515/110.", "File No. 511. 4A1/914."] {
            let record = try makeRecord(note: note, year: 1908)
            #expect(record.strategy == "centralDecimalFile", "\(note): \(record.parsed)")
            #expect(record.resolution.numericalFileRolls == nil, "\(note)")
            #expect(record.resolution.numericalFileCoverageGap == true, "\(note)")
            #expect(record.offlineOutcome != "resolvedNumericalFile", "\(note)")
        }
        let numerical = try makeRecord(note: "File No. 697/43.", year: 1908)
        #expect(numerical.resolution.numericalFileRolls?.map(\.naId) == ["19779414"])
        #expect(numerical.offlineOutcome == "resolvedNumericalFile")
    }

    /// The decimal file opened in the middle of 1910, so a decimal number of that year was never in the Numerical File, and the rolls
    /// have no gap for it. A case cited in a document from before the file began was filed later, and its roll is looked for (#2430).
    @Test("the number says which file a document of 1910 or before is in, as it does in the app (#2430)")
    func theNumberSaysWhichFile() throws {
        let decimal = try makeRecord(note: "File No. 893.77/800.", year: 1910)
        #expect(decimal.strategy == "centralDecimalFile")
        #expect(decimal.resolution.numericalFileRolls == nil)
        #expect(decimal.resolution.numericalFileCoverageGap == nil, "a decimal number is reported as a gap in the Numerical File")
        for year in [1905, 1910] {
            let record = try makeRecord(note: "File No. 697/43.", year: year)
            #expect(record.resolution.numericalFileRolls?.map(\.naId) == ["19779414"], "\(year)")
            #expect(record.offlineOutcome == "resolvedNumericalFile", "\(year)")
        }
    }

    @Test("a File No. outside the year window never consults the rolls")
    func numericalYearGate() throws {
        let record = try makeRecord(note: "File No. 697/43.", year: 1912)
        #expect(record.resolution.numericalFileRolls == nil)
        #expect(record.resolution.numericalFileCoverageGap == nil)
    }

    @Test("volume-sources resolves a lot the central-files bundle misses")
    func volumeSourcesLot() throws {
        let record = try makeRecord(
            note: "Department of State, Subject Files: Lot 70 D 48.", year: 1969)
        #expect(record.resolution.lotBundleMiss == "notInBundle")
        #expect(record.resolution.volumeSources?.naId == "3000")
        #expect(record.resolution.volumeSourcesKey == "lot:70D48")
        #expect(record.offlineOutcome == "resolvedVolumeSources")
    }

    @Test("a bare decimal citation resolves RG 59 through volume-sources")
    func centralFilesRG() throws {
        // The era-2 stored shape: the note STARTS with the citation (the decimal grammar is
        // ^-anchored). En-dash in "2–1548" per the FRUS convention.
        let record = try makeRecord(note: "611.61/2–1548.", year: 1948)
        #expect(record.strategy == "centralDecimalFile")
        #expect(record.parsed.kind == "centralFiles")
        #expect(record.resolution.volumeSourcesKey == "rg:59")
        #expect(record.derived.decimalClass == "611.61")
    }

    /// #1543: the app shows a Subject-Numeric citation its own panel and runs no keyed catalog
    /// search for it, whichever parse case the wording took, so the recorded route is the static
    /// link. The parse itself is unchanged — `kind` still says how the note was worded.
    @Test("a National-Archives-led Subject-Numeric citation takes the static series link")
    func subjectNumericRoute() throws {
        // frus1964-68v14/d93
        let record = try makeRecord(
            note: "Source: National Archives and Records Administration, RG 59, Central Files 1964–66, POL 27 VIET S. Secret; Immediate; Exdis.",
            year: 1965)
        #expect(record.strategy == "subjectNumericFile")
        #expect(record.parsed.kind == "naraCollection")
        #expect(record.resolution.liveLookupRoute == "staticSeriesLink")
        #expect(record.derived.decimalClass == "POL 27 VIET S")

        // frus1969-76ve09p2/d78 — the `.cfpfFile` wording takes the same route, not the CFPF guidance.
        let underCFPFName = try makeRecord(
            note: "Source: National Archives, RG 59, Central Foreign Policy File, 1970–73, POL 27–14 Arab-Israeli. Confidential.",
            year: 1973)
        #expect(underCFPFName.strategy == "subjectNumericFile")
        #expect(underCFPFName.parsed.kind == "cfpfFile")
        #expect(underCFPFName.resolution.liveLookupRoute == "staticSeriesLink")
    }

    /// The other side of the same rule: a decimal number cited through the National Archives is
    /// counted with the decimal file, and keeps the keyed search the app still runs for it.
    @Test("a National-Archives-led decimal citation is centralDecimalFile and keeps its keyed route")
    func nationalArchivesDecimalRoute() throws {
        // frus1961-63v25/d494
        let record = try makeRecord(
            note: "Source: National Archives and Records Administration, RG 59, Central Files 1960–63, 399.731/7–2561. Confidential.",
            year: 1961)
        #expect(record.strategy == "centralDecimalFile")
        #expect(record.parsed.kind == "naraCollection")
        #expect(record.resolution.liveLookupRoute == "catalogRecordGroupKeywordQuery")

        // frus1969-76v22/d17 — a film number keeps the CFPF guidance.
        let film = try makeRecord(
            note: "Source: National Archives, RG 59, Central Foreign Policy File, P840114–1808. Confidential; Priority; Nodis; Stadis.",
            year: 1973)
        #expect(film.strategy == "centralForeignPolicyFile")
        #expect(film.resolution.liveLookupRoute == "staticCFPFGuidance")
    }

    /// The app's index reads a note's class by its volume's year (index version 77), and the record reads it the same
    /// way since 2026-12-13 (L128): a labelled three-digit number is a class from the volumes of 1912 and a case
    /// number before them, and a number of 1864 is no class at all.
    @Test("a note's class is read by its volume's year, as the index stores it")
    func decimalClassNeedsTheVolumesYear() throws {
        // frus1915Supp/d1277
        let passports = try makeRecord(note: "File No. 138/55", year: 1915, volumeId: "frus1915Supp")
        #expect(passports.derived.decimalClass == "138")
        let caseNumber = try makeRecord(note: "File No. 138/55", year: 1909, volumeId: "frus1909")
        #expect(caseNumber.derived.decimalClass == nil)
        // frus1864p1/d201
        let civilWar = try makeRecord(note: "57013/1.", year: 1864, volumeId: "frus1864p1")
        #expect(civilWar.derived.decimalClass == nil)
    }

    @Test("PINNED: the synthetic prefixed central-files shape classifies as namedFileSeries")
    func prefixedCentralFilesQuirk() throws {
        // "Department of State, Central Files, 611.61/2–1548." — no "Source:" prefix (so the
        // narrative path never runs) and the ^-anchored decimal grammar cannot match past the
        // prefix, so the parser lands on .namedFileSeries. Pins the grammar's behavior on
        // this SYNTHETIC shape. NOTE (2026-07-17 audit): the corpus-wide export shows ZERO
        // real records with this exact shape — the corpus's prefixed decimal citations are
        // mid-note abstract styles that DO parse centralDecimalFile — so this is a grammar
        // edge, not a live corpus defect (Planning/Completed/335-Source-Explorer-Audit.md).
        let record = try makeRecord(
            note: "Department of State, Central Files, 611.61/2–1548.", year: 1948)
        #expect(record.strategy == "namedFileSeries")
    }

    @Test("an unrecognized note has no route and no resolution")
    func unrecognizedNote() throws {
        let record = try makeRecord(note: "A note the grammar has never met.", year: nil)
        #expect(record.strategy == "unrecognized")
        #expect(record.resolution.liveLookupRoute == "noCatalogRoute")
        #expect(record.offlineOutcome == "noResolution")
    }
}

// MARK: - RunnerEndToEndTests

/// End-to-end run over a synthetic two-volume corpus: record content, summary counts,
/// sample stride, and byte-stable determinism.
struct RunnerEndToEndTests {

    /// Builds a corpus dir + bundled artifacts + manifest in a temp sandbox.
    private func makeSandbox() throws -> (volumes: URL, manifest: String, cfi: String,
                                          vsi: String, authority: String, out: URL, root: URL) {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("se-export-\(UUID().uuidString)", isDirectory: true)
        let volumes = root.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)

        let vol1 = """
        <TEI xmlns:frus="http://history.state.gov/frus/ns/1.0">
          <div type="document" xml:id="d1" frus:doc-dateTime-min="1961-06-03T00:00:00">
            <note type="source">Department of State, Conference Files: Lot 64 D 199, CF 100. Secret.</note>
            <p>Body.</p>
          </div>
          <div type="document" xml:id="d2" frus:doc-dateTime-min="1961-07-01T00:00:00">
            <note type="source">A note the grammar has never met.</note>
          </div>
        </TEI>
        """
        let vol2 = """
        <TEI xmlns:frus="http://history.state.gov/frus/ns/1.0">
          <div type="document" xml:id="d1" frus:doc-dateTime-min="1907-11-20T00:00:00">
            <note type="source">File No. 697/43.</note>
          </div>
        </TEI>
        """
        try Data(vol1.utf8).write(to: volumes.appendingPathComponent("frusTESTa.xml"))
        try Data(vol2.utf8).write(to: volumes.appendingPathComponent("frusTESTb.xml"))
        // A corpus volume OUTSIDE the manifest, which must be skipped.
        try Data(vol2.utf8).write(to: volumes.appendingPathComponent("frusOUTSIDE.xml"))

        let manifest = root.appendingPathComponent("manifest.json")
        try Data("""
        [{"volumeId":"frusTESTa"},{"volumeId":"frusTESTb"}]
        """.utf8).write(to: manifest)

        let cfi = root.appendingPathComponent("central-files-index.json")
        try Data("""
        {
          "schemaVersion": 1, "generated": "2026-07-17",
          "numericalFile": { "seriesNaId": "654171", "microfilm": "M862", "rolls": [
            { "naId": "19779414", "title": "Numerical File: 600-720", "caseStart": 600,
              "caseEnd": 720, "catalogURL": "https://catalog.archives.gov/id/19779414" } ] },
          "countrySeries": [],
          "lotFiles": [
            { "lotNumber": "64D199", "recordGroup": "RG 59", "naId": "1000",
              "title": "Conference Files, 1949-1963",
              "catalogURL": "https://catalog.archives.gov/id/1000", "matchType": "control" } ]
        }
        """.utf8).write(to: cfi)

        let vsi = root.appendingPathComponent("volume-sources-index.json")
        try Data("""
        { "schemaVersion": 2, "generated": "2026-07-17",
          "recordGroups": {}, "lots": {}, "majorCollections": [] }
        """.utf8).write(to: vsi)

        let authority = root.appendingPathComponent("collection-authority.json")
        try Data("""
        { "schemaVersion": 1, "generated": "2026-07-17", "collections": [] }
        """.utf8).write(to: authority)

        return (volumes, manifest.path, cfi.path, vsi.path, authority.path,
                root.appendingPathComponent("out", isDirectory: true), root)
    }

    private func runOnce(_ sandbox: (volumes: URL, manifest: String, cfi: String,
                                     vsi: String, authority: String, out: URL, root: URL)) async throws {
        try await SourceExplorerExportRunner.run(
            volumesDir: sandbox.volumes, manifestPath: sandbox.manifest,
            centralFilesIndexPath: sandbox.cfi, volumeSourcesIndexPath: sandbox.vsi,
            collectionAuthorityPath: sandbox.authority,
            outputDir: sandbox.out, generated: "2026-07-17")
    }

    @Test("end-to-end: records, summary counts, manifest filter, valid JSON")
    func endToEnd() async throws {
        let sandbox = try makeSandbox()
        defer { try? FileManager.default.removeItem(at: sandbox.root) }
        try await runOnce(sandbox)

        let exportData = try Data(contentsOf: sandbox.out
            .appendingPathComponent("source-explorer-export.json"))
        struct Export: Decodable {
            let schemaVersion: Int
            let generated: String
            let records: [SourceExplorerExportRecord]
        }
        let export = try JSONDecoder().decode(Export.self, from: exportData)
        #expect(export.records.count == 3)
        #expect(export.records.map(\.id).sorted()
                == ["frusTESTa/d1", "frusTESTa/d2", "frusTESTb/d1"])
        let lot = export.records.first { $0.id == "frusTESTa/d1" }
        #expect(lot?.offlineOutcome == "resolvedLotBundle")
        #expect(lot?.documentYear == 1961)
        #expect(lot?.derived.classificationMarking == "Secret")
        let numerical = export.records.first { $0.id == "frusTESTb/d1" }
        #expect(numerical?.offlineOutcome == "resolvedNumericalFile")

        let summaryData = try Data(contentsOf: sandbox.out
            .appendingPathComponent("source-explorer-export-summary.json"))
        let summary = try JSONDecoder().decode(SourceExplorerExportSummary.self, from: summaryData)
        #expect(summary.recordCount == 3)
        #expect(summary.volumeCount == 2)
        #expect(summary.volumesOutsideManifest == 1)
        #expect(summary.byStrategy["lotFile"] == 1)
        #expect(summary.byStrategy["unrecognized"] == 1)
        #expect(summary.byOutcome["resolvedLotBundle"] == 1)
        #expect(summary.byDecade["1960"] == 2)
        #expect(summary.byDecade["1900"] == 1)

        // Sample: stride 200 over 3 records → exactly the first record.
        let sampleData = try Data(contentsOf: sandbox.out
            .appendingPathComponent("source-explorer-export-sample.json"))
        let sample = try JSONDecoder().decode([SourceExplorerExportRecord].self, from: sampleData)
        #expect(sample.count == 1)
    }

    @Test("byte-stable determinism across runs")
    func deterministic() async throws {
        let sandbox = try makeSandbox()
        defer { try? FileManager.default.removeItem(at: sandbox.root) }
        try await runOnce(sandbox)
        let first = try Data(contentsOf: sandbox.out
            .appendingPathComponent("source-explorer-export.json"))
        let firstSummary = try Data(contentsOf: sandbox.out
            .appendingPathComponent("source-explorer-export-summary.json"))
        try await runOnce(sandbox)
        #expect(try Data(contentsOf: sandbox.out
            .appendingPathComponent("source-explorer-export.json")) == first)
        #expect(try Data(contentsOf: sandbox.out
            .appendingPathComponent("source-explorer-export-summary.json")) == firstSummary)
    }
}
