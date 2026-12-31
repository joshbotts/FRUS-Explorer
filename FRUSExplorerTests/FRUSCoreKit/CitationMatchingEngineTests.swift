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
#endif
// The package builds FTS5Store as a module of its own; Xcode compiles it into the app.
#if canImport(FTS5Store)
import FTS5Store
#endif
// SQLite3 is the system's on Apple platforms; on Linux the web edition supplies CSQLite.
#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

// MARK: - CitationMatchingEngineTests

@MainActor
struct CitationMatchingEngineTests {

    // MARK: - Helpers

    /// Returns a minimal `VolumeManifestEntry` for test fixtures.
    private func makeVolume(
        volumeId: String,
        subseries: String,
        title: String,
        publicationDate: String = "1969"
    ) -> VolumeManifestEntry {
        VolumeManifestEntry(
            volumeId: volumeId,
            filename: "\(volumeId).xml",
            subseries: subseries,
            title: title,
            dateRange: DateRange(earliest: "1969-01-01", latest: "1969-12-31"),
            publicationDate: publicationDate,
            status: .published,
            editors: [],
            generalEditor: nil,
            sizeBytes: 0,
            tags: []
        )
    }

    private func makeManifestStore(volumes: [VolumeManifestEntry]) -> any CitableVolumeCatalogue {
        makeTestCatalogue(volumes)
    }

    // MARK: - Era Detection Tests

    @Test("CitationMatchingEngineTest: isPreModernVolume — pre-1955 volume identified correctly")
    func preModernVolumeDetectionTest() async {
        let engine = CitationMatchingEngine(
            manifestStore: makeManifestStore(volumes: []),
            searchService: nil,
            pageRangeStore: nil,
            downloadedVolumeIds: []
        )
        let oldVol  = makeVolume(volumeId: "frus1861v01", subseries: "1861", title: "FRUS 1861")
        let newVol  = makeVolume(volumeId: "frus1969-76v01", subseries: "1969-76", title: "FRUS 1969-76 Vol I")
        let oldVol2 = makeVolume(volumeId: "frus1950v01", subseries: "1950", title: "FRUS 1950")

        await #expect(engine.isPreModernVolume(oldVol))
        await #expect(!engine.isPreModernVolume(newVol))
        await #expect(engine.isPreModernVolume(oldVol2))
    }

    @Test("CitationMatchingEngineTest: isMicroficheSupplement — microfiche volumes detected")
    func microficheDetectionTest() async {
        let engine = CitationMatchingEngine(
            manifestStore: makeManifestStore(volumes: []),
            searchService: nil,
            pageRangeStore: nil,
            downloadedVolumeIds: []
        )
        let micro  = makeVolume(volumeId: "frus1969-76v01micro", subseries: "1969-76",
                                title: "FRUS 1969-76 Vol I Microfiche Supplement")
        let normal = makeVolume(volumeId: "frus1969-76v01", subseries: "1969-76",
                                title: "FRUS 1969-76 Vol I")

        await #expect(engine.isMicroficheSupplement(micro))
        await #expect(!engine.isMicroficheSupplement(normal))
    }

    @Test("CitationMatchingEngineTest: isMicroficheSupplement — the five microfiche supplements, and not the printed 1914–1918 World War supplements (#1474 review round 3)")
    func microficheRuleIsTheMicroficheSupplementsAlone() async throws {
        let engine = manifestEngine([])
        // A printed supplement, titled as the manifest titles it: its pages are a book's.
        let worldWar = makeVolume(volumeId: "frus1917Supp01v01", subseries: "1917",
                                  title: "Papers Relating to the Foreign Relations of the United States, 1917, Supplement 1, The World War")
        await #expect(!engine.isMicroficheSupplement(worldWar))
        // A microfiche supplement whose title does not say so: the id is the only sign.
        let untitled = makeVolume(volumeId: "frus1961-63v07-09mSupp", subseries: "1961-63",
                                  title: "Foreign Relations of the United States, 1961–1963, Volumes VII, VIII, IX, Arms Control; National Security Policy; Foreign Economic Policy")
        await #expect(engine.isMicroficheSupplement(untitled))
        // The id's `msupp` is matched in any case. (A retyped link never reaches this in lower
        // case: `match(reference:)` hands it the manifest's entry, spelled `mSupp`. This row pins
        // the case-insensitive test itself.)
        let lowerCase = makeVolume(volumeId: "frus1955-57v03msupp", subseries: "1955-57", title: "China")
        await #expect(engine.isMicroficheSupplement(lowerCase))

        // Over the bundled manifest, exactly the five volumes whose facsimile page breaks, which
        // restart with every document, are interleaved with typeset breaks that run on
        // (`measure_supplement_scope.py`, round 3). A sixth volume carries facsimile breaks,
        // `frus1981-88v16`, whose 88 documents each number theirs from 1; it is not a microfiche
        // supplement, and both page rules run there.
        let entries = try testManifestEntries()
        var skipped: [String] = []
        for entry in entries {
            if await engine.isMicroficheSupplement(entry) { skipped.append(entry.volumeId) }
        }
        #expect(skipped.sorted() == ["frus1955-57v03mSupp", "frus1958-60v03mSupp", "frus1958-60v05mSupp",
                                     "frus1961-63v07-09mSupp", "frus1961-63v10-12mSupp"], "\(skipped)")
    }

    // MARK: - Volume Resolution Tests

    @Test("CitationMatchingEngineTest: resolveVolume — exact subseries match narrows candidates")
    func volumeResolutionSubseriesTest() async {
        let v1 = makeVolume(volumeId: "frus1969-76v01", subseries: "1969-76", title: "FRUS 1969-76 Vol I")
        let v2 = makeVolume(volumeId: "frus1977-80v01", subseries: "1977-80", title: "FRUS 1977-80 Vol I")
        let engine = CitationMatchingEngine(
            manifestStore: makeManifestStore(volumes: [v1, v2]),
            searchService: nil,
            pageRangeStore: nil,
            downloadedVolumeIds: []
        )

        let candidates = await engine.resolveVolume(subseries: "1969-76", volumeNumber: nil, titleFragment: nil)
        #expect(candidates.count == 1)
        #expect(candidates.first?.volumeId == "frus1969-76v01")
    }

    @Test("CitationMatchingEngineTest: resolveVolume — title fragment narrows ambiguous volume list")
    func volumeResolutionTitleFragmentTest() async {
        let v1 = makeVolume(volumeId: "frus1969-76v01", subseries: "1969-76",
                            title: "FRUS 1969-76 Vol I Foundations of Foreign Policy")
        let v2 = makeVolume(volumeId: "frus1969-76v02", subseries: "1969-76",
                            title: "FRUS 1969-76 Vol II Vietnam")
        let engine = CitationMatchingEngine(
            manifestStore: makeManifestStore(volumes: [v1, v2]),
            searchService: nil,
            pageRangeStore: nil,
            downloadedVolumeIds: []
        )

        let candidates = await engine.resolveVolume(
            subseries: "1969-76",
            volumeNumber: nil,
            titleFragment: "Vietnam"
        )
        #expect(candidates.count == 1)
        #expect(candidates.first?.volumeId == "frus1969-76v02")
    }

    // MARK: - Manifest-Only Tests

    @Test("CitationMatchingEngineTest: undownloaded volume returns requiresDownload = true")
    func undownloadedVolumeTest() async throws {
        let v1 = makeVolume(volumeId: "frus1969-76v01", subseries: "1969-76",
                            title: "FRUS 1969-76 Vol I")
        let engine = CitationMatchingEngine(
            manifestStore: makeManifestStore(volumes: [v1]),
            searchService: nil,
            pageRangeStore: nil,
            downloadedVolumeIds: []  // not downloaded
        )

        let input = CitationInput(subseries: "1969-76", volumeNumber: "I", documentNumber: "10")
        let results = try await engine.match(input: input)

        #expect(!results.isEmpty)
        let first = results.first
        #expect(first?.requiresDownload == true)
        #expect(first?.volumeManifestEntry != nil)
        #expect(first?.matchStrategy == .manifestOnly)
    }

    // MARK: - Round-trip / print-year subseries correction (#216)

    /// The six real pre-1906 "Papers Relating to Foreign Affairs" part volumes that collide on the
    /// 1864 *print* year: `frus1863p1/p2` (subseries 1863) and `frus1864p1..p4` (subseries 1864).
    /// Titles carry the embedded newlines the TEI manifest holds, so the token match is exercised
    /// against real-shaped data. They differ only by First/Second Session and Part I/II/III/IV.
    private func pre1906PartFixture() -> [VolumeManifestEntry] {
        func title(session: String, part: String) -> String {
            "Papers Relating to Foreign Affairs, Accompanying the Annual\n"
            + "                    Message of the President to the \(session) Session Thirty-eighth Congress, Part\n"
            + "                    \(part)"
        }
        return [
            makeVolume(volumeId: "frus1863p1", subseries: "1863", title: title(session: "First",  part: "I"), publicationDate: "1864"),
            makeVolume(volumeId: "frus1863p2", subseries: "1863", title: title(session: "First",  part: "II"), publicationDate: "1864"),
            makeVolume(volumeId: "frus1864p1", subseries: "1864", title: title(session: "Second", part: "I"), publicationDate: "1864"),
            makeVolume(volumeId: "frus1864p2", subseries: "1864", title: title(session: "Second", part: "II"), publicationDate: "1865"),
            makeVolume(volumeId: "frus1864p3", subseries: "1864", title: title(session: "Second", part: "III"), publicationDate: "1865"),
            makeVolume(volumeId: "frus1864p4", subseries: "1864", title: title(session: "Second", part: "IV"), publicationDate: "1866"),
        ]
    }

    @Test("CitationMatchingEngineTest: the app's own frus1863p2/d1 citation round-trips back to frus1863p2 (#216)")
    func roundTripPre1906PartVolume() async throws {
        let entries = pre1906PartFixture()
        let p2 = entries[1]

        // 1) Format the app's own citation for frus1863p2 / Document 1 (its only year is the 1864
        //    print year; the title is the sole disambiguator).
        let formatter = HistoryAtStateCitationFormatter()
        let citation = formatter.format(
            document: FRUSDocumentMetadata(documentId: "frus1863p2_d1", documentNumber: "1",
                                           header: "Mr. Seward to Mr. Adams.",
                                           dateline: "Department of State, Washington, July 6, 1863."),
            volume: FRUSVolumeMetadata(p2)
        )
        #expect(citation.contains("1864"))
        #expect(citation.contains("First Session"))
        #expect(citation.contains("Part II"))

        // 2) Parse it back and hand the engine the parse WHOLE, as CitationLookupView.performLookup
        //    does through `CitationLookupFields.input` since #1474 — title fragment, and the
        //    "Part II" the parser now reads as part 2, included. (This test used to copy four
        //    fields by hand, the pattern #1474 removed from BatchCitationRunner because it dropped
        //    every field added since; a copy without the part never ran part matching here.)
        let parsed = CitationParser().parse(citation)
        #expect(parsed.partNumber == 2)

        // 3) Match against the six real entries (index-free manifestOnly path — no SearchService).
        let engine = CitationMatchingEngine(
            manifestStore: makeManifestStore(volumes: entries),
            searchService: nil, pageRangeStore: nil, downloadedVolumeIds: []
        )
        let results = try await engine.match(input: parsed)

        // 4) It must resolve to frus1863p2 — NOT frus1863p1 (wrong part) and NOT any frus1864
        //    (the print-year subseries group).
        #expect(results.first?.volumeId == "frus1863p2")
        #expect(!results.contains { $0.volumeId == "frus1863p1" })
        #expect(!results.contains { $0.volumeId.hasPrefix("frus1864") })

        // The citation's only year is 1864, which frus1863p2's subseries is not — but it is the year
        // the volume was printed, so every cited field is met and the row keeps the plain "Volume
        // identified" label rather than #1474's best guess.
        #expect(results.first?.confidenceLabel == ConfidenceLabels.manifestOnly)
        #expect(results.first?.correctionNote == nil)
    }

    @Test("CitationMatchingEngineTest: resolveVolume lets a title fragment override a print-year subseries (#216)")
    func resolveVolumeTitleCorrectsSubseries() async {
        let engine = CitationMatchingEngine(
            manifestStore: makeManifestStore(volumes: pre1906PartFixture()),
            searchService: nil, pageRangeStore: nil, downloadedVolumeIds: []
        )
        // subseries "1864" is the wrong (print-year) group; the frus1863p2 title fragment corrects it.
        let corrected = await engine.resolveVolume(
            subseries: "1864",
            volumeNumber: nil,
            titleFragment: "Papers Relating to Foreign Affairs Accompanying the Annual Message of the President to the First Session Thirty-eighth Congress Part II"
        )
        #expect(corrected.first?.volumeId == "frus1863p2")

        // And when the title agrees with the subseries, resolution stays put (no false override).
        let agree = await engine.resolveVolume(
            subseries: "1864",
            volumeNumber: nil,
            titleFragment: "Papers Relating to Foreign Affairs Accompanying the Annual Message of the President to the Second Session Thirty-eighth Congress Part III"
        )
        #expect(agree.first?.volumeId == "frus1864p3")
    }

    // MARK: - No-Match Tests

    @Test("CitationMatchingEngineTest: completely unresolvable citation returns empty results")
    func noMatchTest() async throws {
        let engine = CitationMatchingEngine(
            manifestStore: makeManifestStore(volumes: []),
            searchService: nil,
            pageRangeStore: nil,
            downloadedVolumeIds: []
        )

        let input = CitationInput(subseries: "1999-00", volumeNumber: "XXII", documentNumber: "5")
        let results = try await engine.match(input: input)
        // Either empty or a best-guess with no real document
        let hasRealDocuments = results.contains { !$0.documentId.isEmpty && !$0.requiresDownload }
        #expect(!hasRealDocuments)
    }

    // MARK: - Non-Actionable Input Test

    @Test("CitationMatchingEngineTest: non-actionable input returns empty results without error")
    func nonActionableInputTest() async throws {
        let engine = CitationMatchingEngine(
            manifestStore: makeManifestStore(volumes: []),
            searchService: nil,
            pageRangeStore: nil,
            downloadedVolumeIds: []
        )

        let input = CitationInput()  // no fields set
        let results = try await engine.match(input: input)
        #expect(results.isEmpty)
    }

    // MARK: - Subseries Normalization Tests

    @Test("CitationMatchingEngineTest: subseries with en dash normalizes to match hyphen in manifest")
    func subseriesNormalizationTest() async {
        let v1 = makeVolume(volumeId: "frus1969-76v01", subseries: "1969-76",
                            title: "FRUS 1969-76 Vol I")
        let engine = CitationMatchingEngine(
            manifestStore: makeManifestStore(volumes: [v1]),
            searchService: nil,
            pageRangeStore: nil,
            downloadedVolumeIds: []
        )

        // En dash variant should still resolve
        let candidates = await engine.resolveVolume(subseries: "1969–76", volumeNumber: nil, titleFragment: nil)
        #expect(!candidates.isEmpty)
        #expect(candidates.first?.volumeId == "frus1969-76v01")
    }

    // MARK: - Pre-Modern Label Test

    @Test("CitationMatchingEngineTest: pre-modern volume detection returns correct era bool")
    func preModernEraTest() async {
        let v1955 = makeVolume(volumeId: "frus1955-57v01", subseries: "1955-57", title: "FRUS 1955-57 Vol I")
        let v1954 = makeVolume(volumeId: "frus1952-54v01", subseries: "1952-54", title: "FRUS 1952-54 Vol I")
        let engine = CitationMatchingEngine(
            manifestStore: makeManifestStore(volumes: []),
            searchService: nil,
            pageRangeStore: nil,
            downloadedVolumeIds: []
        )

        // 1955-57 straddles the boundary: subseries starts at 1955, not before 1955
        await #expect(!engine.isPreModernVolume(v1955))
        // 1952-54 is pre-modern
        await #expect(engine.isPreModernVolume(v1954))
    }

    // MARK: - Parts and whole-word volume numerals (#1474)

    /// Real 1952–1954 manifest rows, titles as the manifest spells them (embedded line breaks
    /// included): three part volumes beside single volumes whose numerals contain the cited ones.
    private func fiftyTwoFixture() -> [VolumeManifestEntry] {
        func title(_ rest: String) -> String { "Foreign Relations of the United States, 1952–1954, \(rest)" }
        let rows: [(String, String)] = [
            ("frus1952-54v01p1", "General:\n                    Economic and Political Matters, Volume I, Part 1"),
            ("frus1952-54v01p2", "General:\n                    Economic and Political Matters, Volume I, Part 2"),
            ("frus1952-54v02p1", "National\n                    Security Affairs, Volume II, Part 1"),
            ("frus1952-54v02p2", "National\n                    Security Affairs, Volume II, Part 2"),
            ("frus1952-54v03", "United\n                    Nations Affairs, Volume III"),
            ("frus1952-54v04", "The\n                    American Republics, Volume IV"),
            ("frus1952-54v05p1", "Western\n                    European Security, Volume V, Part 1"),
            ("frus1952-54v05p2", "Western\n                    European Security, Volume V, Part 2"),
            ("frus1952-54v06p1", "Western\n                    Europe and Canada, Volume VI, Part 1"),
            ("frus1952-54v07p1", "Germany\n                    and Austria, Volume VII, Part 1"),
            ("frus1952-54v08", "Eastern\n                    Europe; Soviet Union; Eastern Mediterranean, Volume VIII"),
        ]
        return rows.map { makeVolume(volumeId: $0.0, subseries: "1952-54", title: title($0.1)) }
    }

    /// An engine over `volumes`, none downloaded — the manifest-only path, no index needed.
    private func manifestEngine(_ volumes: [VolumeManifestEntry]) -> CitationMatchingEngine {
        CitationMatchingEngine(manifestStore: makeManifestStore(volumes: volumes),
                               searchService: nil, pageRangeStore: nil, downloadedVolumeIds: [])
    }

    @Test("CitationMatchingEngineTest: resolveVolume — a named part narrows Volume II to that part (#1474)")
    func partNarrowsResolution() async {
        let engine = manifestEngine(fiftyTwoFixture())
        let partTwo = await engine.resolveVolume(subseries: "1952-54", volumeNumber: "II",
                                                 partNumber: 2, titleFragment: nil)
        #expect(partTwo.map(\.volumeId) == ["frus1952-54v02p2"])
        let partOne = await engine.resolveVolume(subseries: "1952-54", volumeNumber: "II",
                                                 partNumber: 1, titleFragment: nil)
        #expect(partOne.map(\.volumeId) == ["frus1952-54v02p1"])
    }

    @Test("CitationMatchingEngineTest: resolveVolume — a volume numeral is a whole word: II is not III, V is not VI–VIII, I is not II–IV (#1474)")
    func volumeNumeralIsAWholeWord() async {
        let engine = manifestEngine(fiftyTwoFixture())
        let two = await engine.resolveVolume(subseries: "1952-54", volumeNumber: "II", titleFragment: nil)
        #expect(two.map(\.volumeId) == ["frus1952-54v02p1", "frus1952-54v02p2"])
        let five = await engine.resolveVolume(subseries: "1952-54", volumeNumber: "V", titleFragment: nil)
        #expect(five.map(\.volumeId) == ["frus1952-54v05p1", "frus1952-54v05p2"])
        let one = await engine.resolveVolume(subseries: "1952-54", volumeNumber: "I", titleFragment: nil)
        #expect(one.map(\.volumeId) == ["frus1952-54v01p1", "frus1952-54v01p2"])
    }

    @Test("CitationMatchingEngineTest: resolveVolume — an Arabic volume number typed in Structured Entry matches its Roman volume (#1474)")
    func arabicVolumeNumberMatches() async {
        let engine = manifestEngine(fiftyTwoFixture())
        let two = await engine.resolveVolume(subseries: "1952-54", volumeNumber: "2", titleFragment: nil)
        #expect(two.map(\.volumeId) == ["frus1952-54v02p1", "frus1952-54v02p2"])
        let eight = await engine.resolveVolume(subseries: "1952-54", volumeNumber: "8", titleFragment: nil)
        #expect(eight.map(\.volumeId) == ["frus1952-54v08"])
    }

    @Test("CitationMatchingEngineTest: resolveVolume — a part volume matches its numeral, and a VII–IX microfiche supplement is not Volume VII (#1474)")
    func partVolumeMatchesItsNumeral() async {
        // The id ends in the part, not in "vNN", and the title breaks the line between "Volume"
        // and the numeral: the old rule matched this volume to nothing.
        let korea = makeVolume(volumeId: "frus1964-68v29p1", subseries: "1964-68",
                               title: "Foreign Relations of the United States, 1964–1968, Volume\n                    XXIX, Part 1, Korea")
        let china = makeVolume(volumeId: "frus1964-68v30", subseries: "1964-68",
                               title: "Foreign Relations of the United States, 1964–1968, Volume\n                    XXX, China")
        // A range id names no single volume, so the supplement must not answer a citation of the
        // printed Volume VII beside it.
        let armsControl = makeVolume(volumeId: "frus1961-63v07", subseries: "1961-63",
                                     title: "Foreign Relations of the United States, 1961–1963, Volume\n                    VII, Arms Control and Disarmament")
        let supplement = makeVolume(volumeId: "frus1961-63v07-09mSupp", subseries: "1961-63",
                                    title: "Foreign Relations of the United States, 1961–1963, Volumes\n                    VII, VIII, IX, Arms Control; National Security Policy; Foreign Economic\n                    Policy")
        let engine = manifestEngine([korea, china, armsControl, supplement])
        let xxix = await engine.resolveVolume(subseries: "1964-68", volumeNumber: "XXIX", titleFragment: nil)
        #expect(xxix.map(\.volumeId) == ["frus1964-68v29p1"])
        let vii = await engine.resolveVolume(subseries: "1961-63", volumeNumber: "VII", titleFragment: nil)
        #expect(vii.map(\.volumeId) == ["frus1961-63v07"])
    }

    @Test("CitationMatchingEngineTest: a cited year the volume's title prints, or the year it was printed, meets the subseries (#1474)")
    func titleYearsAndPrintYearMeetTheSubseries() async throws {
        let conferences = makeVolume(volumeId: "frus1941-43", subseries: "1941-43",
                                     title: "Foreign Relations of the United States, The Conferences at\n                    Washington, 1941–1942, and Casablanca, 1943",
                                     publicationDate: "1958")
        let fortiethCongress = makeVolume(volumeId: "frus1868p1", subseries: "1868",
                                          title: "Papers Relating to Foreign Affairs, Accompanying the Annual\n                    Message of the President to the Third Session of the Fortieth Congress, Part\n                    I",
                                          publicationDate: "1869")
        let engine = manifestEngine([conferences, fortiethCongress])

        // No volume's subseries is 1941-42, but the one found prints "1941–1942" in its title.
        let titleYear = try await engine.match(input: CitationInput(subseries: "1941-42", documentNumber: "1",
                                                                    titleFragment: "Conferences Washington"))
        #expect(titleYear.first?.volumeId == "frus1941-43")
        #expect(titleYear.first?.confidenceLabel == ConfidenceLabels.manifestOnly)

        // No volume's subseries is 1869, the year frus1868p1 was printed and is cited by.
        let printYear = try await engine.match(input: CitationInput(subseries: "1869", partNumber: 1,
                                                                    documentNumber: "1"))
        #expect(printYear.first?.volumeId == "frus1868p1")
        #expect(printYear.first?.confidenceLabel == ConfidenceLabels.manifestOnly)

        // The control: a year neither carries is still a best guess.
        let neither = try await engine.match(input: CitationInput(subseries: "1870", partNumber: 1,
                                                                  documentNumber: "1"))
        #expect(neither.first?.volumeId == "frus1868p1")
        #expect(neither.first?.confidenceLabel != ConfidenceLabels.manifestOnly)
    }

    @Test("CitationMatchingEngineTest: resolveVolume — a volume that is not a numeral (E–5) matches the title that names it (#1474)")
    func nonNumeralVolumeMatchesItsTitle() async {
        let volumes = [
            makeVolume(volumeId: "frus1969-76v05", subseries: "1969-76",
                       title: "Foreign Relations of the United States, 1969–1976, Volume V, United Nations, 1969–1972"),
            makeVolume(volumeId: "frus1969-76ve05p1", subseries: "1969-76",
                       title: "Foreign Relations of the United States, 1969–1976, Volume\n                    E–5, Part 1, Documents on Sub-Saharan Africa, 1969–1972"),
            makeVolume(volumeId: "frus1969-76ve05p2", subseries: "1969-76",
                       title: "Foreign Relations of the United States, 1969–1976, Volume\n                    E–5, Part 2, Documents on North Africa, 1969–1972"),
            makeVolume(volumeId: "frus1969-76ve15p2Ed2", subseries: "1969-76",
                       title: "Foreign Relations of the United States, 1969–1976, Volume\n                    E–15, Part 2, Documents on Western Europe, 1973–1976, Second, Revised Edition"),
            makeVolume(volumeId: "frus1969-76ve01", subseries: "1969-76",
                       title: "Foreign Relations of the United States, 1969–1976, Volume\n                    E–1, Documents on Global Issues, 1969–1972"),
            makeVolume(volumeId: "frus1969-76ve10", subseries: "1969-76",
                       title: "Foreign Relations of the United States, 1969–1976, Volume\n                    E–10, Documents on American Republics, 1969–1972"),
        ]
        let engine = manifestEngine(volumes)
        // Typed with a hyphen or with the title's own en dash.
        for typed in ["E-5", "E–5", "e-5"] {
            let found = await engine.resolveVolume(subseries: "1969-76", volumeNumber: typed, titleFragment: nil)
            #expect(found.map(\.volumeId) == ["frus1969-76ve05p1", "frus1969-76ve05p2"], "\(typed)")
        }
        // And whole: a cited E-1 is a PREFIX of E–10 and E–15, so this is the case the closing
        // lookahead exists for (E-5 can never match E–15 with or without it). Without it, E-1 took
        // eleven volumes of the bundled manifest, E–10 through E–16, beside E–1's own.
        let one = await engine.resolveVolume(subseries: "1969-76", volumeNumber: "E-1", titleFragment: nil)
        #expect(one.map(\.volumeId) == ["frus1969-76ve01"])
    }

    @Test("CitationMatchingEngineTest: a volume that fails a cited field is offered as a best guess, not as the volume identified (#1474)")
    func unmetFieldRelabelsManifestOnly() async throws {
        let engine = manifestEngine(fiftyTwoFixture())
        // No 1952–54 volume is Volume XX, so every candidate is a volume the citation does not name.
        let unmet = try await engine.match(input: CitationInput(subseries: "1952-54", volumeNumber: "XX",
                                                                documentNumber: "5"))
        #expect(!unmet.isEmpty)
        for result in unmet {
            #expect(result.requiresDownload, "\(result.volumeId)")
            #expect(result.confidenceLabel != ConfidenceLabels.manifestOnly, "\(result.volumeId)")
            #expect(result.confidenceLabel.contains("XX"), "\(result.confidenceLabel)")
            #expect(result.correctionNote != nil, "\(result.volumeId)")
        }

        // A volume that meets every cited field keeps the plain label and no note.
        let met = try await engine.match(input: CitationInput(subseries: "1952-54", volumeNumber: "II",
                                                              partNumber: 2, documentNumber: "41"))
        #expect(met.map(\.volumeId) == ["frus1952-54v02p2"])
        #expect(met.first?.confidenceLabel == ConfidenceLabels.manifestOnly)
        #expect(met.first?.correctionNote == nil)
    }

    @Test("CitationMatchingEngineTest: the app's own citation of every bundled volume, in all three formats — a Chicago or Turabian note with its document's heading and with none — marked and as Copy Citation copies it, by document 1 and by a printed number that is not whole, resolves first to that volume and never as a best guess, every one of them since L104 (#1474, #1505, #1977, L43, L104)")
    func ownCitationsAreNeverBestGuesses() async throws {
        let entries = try testManifestEntries()
        #expect(entries.count > 500, "the bundled manifest decoded to \(entries.count) volumes")
        let engine = manifestEngine(entries)
        let parser = CitationParser()
        // Every volume is named: a volume that stops resolving to itself fails this by name, where
        // the floors this test held until #1505 (548, 545 and 532) let one volume trade for another.
        // Until L104 two were excused, each for a title that says less than its volume: frus1877app's
        // is frus1877's word for word, so its citation WAS frus1877's, and frus1894app2's TEI complete
        // title stops at "Foreign Relations of the United States, 1894", so its citation was how
        // anyone cites the 1894 volume. Since L104 a citation gives each the words its id names
        // ("…, December 3, 1877, Appendix", "…, 1894, Appendix II"), and the engine reads every title
        // as the citations give it (`VolumeManifestEntry.citationTitle`), so none is excused. The
        // manifest's titles are as they were: carrying the TEI's volume-number into them is not a
        // one-title change (ManifestGenerator reads the complete title, its offline overlay does not
        // re-derive titles, and a rule appending a missing volume-number would change five titles,
        // frus1873p1v1, p1v2, p2v3, frus1894app2 and frus1961-63v07-09mSupp), and it would not reach
        // frus1877app, whose volume-number is empty.
        let excused: [String] = []
        // Each format as the formatter writes it, with Markdown italics, and as Copy Citation puts
        // it on the clipboard, with them removed (`CitationPlainText.plain`, which both platforms'
        // copies call). Before #1505 the plain form was the one the fragment lost the series' name
        // from.
        // A Chicago or Turabian note opens with the document it cites (L43, decision 232): each is cited
        // by a real heading and dateline, whose words and year are no volume's — 1962 stands first in
        // the text where a pre-1918 title's transmittal date keeps the series' own year from being read
        // — and by none, as a note opens whose heading the app does not have. History at State reads
        // neither.
        let heading = "Telegram From the Embassy in France to the Department of State"
        let dateline = "Paris, October 22, 1962, 9 p.m."
        let formats: [(name: String, formatter: any CitationFormatter, header: String, dateline: String?)] = [
            ("history.state.gov", HistoryAtStateCitationFormatter(), "Header", "Dateline"),
            ("Chicago", ChicagoCitationFormatter(), heading, dateline),
            ("Chicago, no heading", ChicagoCitationFormatter(), "", nil),
            ("Turabian", TurabianCitationFormatter(), heading, dateline),
            ("Turabian, no heading", TurabianCitationFormatter(), "", nil),
        ]
        // Each volume is cited by document 1, and by each of the four kinds of printed number that is
        // not whole #1977 names: a letter, an appendix's letter, a microfiche supplement's prefix and
        // a capital letter. Until #1977 the parser took only a number's digits out of the title
        // fragment, so "Document 1190b" left a "b" in it and "Document C" the whole of itself: words
        // no title has, in the words that choose a volume. Measured on `v2` at `a17023f9`, each volume
        // cited by one of the four in turn, 71 of the 551 volumes not excused below missed their own
        // volume in history.state.gov and Chicago form, and 69 in Turabian form, marked or plain, where
        // none did by document 1. A citation by such a number must read every field as the citation by
        // document 1 does, and its number as printed: this engine, which has no index, decides from
        // those fields and the fragment alone, so it then resolves it as it resolves the first.
        let printedForms = ["1190b", "C", "GT–6", "550A"]
        var variants = 0
        for format in formats {
            for plain in [false, true] {
                let name = format.name + (plain ? " (plain)" : "")
                var misses: [String] = []
                var bestGuesses: [String] = []
                var marksLeft: [String] = []
                var misread: [String] = []
                for entry in entries {
                    let volume = FRUSVolumeMetadata(entry)
                    func citation(_ number: String) -> String {
                        let marked = format.formatter.format(
                            document: FRUSDocumentMetadata(documentId: "d1", documentNumber: number,
                                                           header: format.header, dateline: format.dateline),
                            volume: volume)
                        return plain ? CitationPlainText.plain(marked) : marked
                    }
                    let first = citation("1")
                    // The plain form is the plain form (#1505 review round 1): with its marks removed the
                    // citation holds the title's words unmarked and no `_` or `*`. Otherwise this half would
                    // silently re-run the marked half — and the prefix-stripping the fragment lost the name
                    // to could not fire on a text beginning with a mark. History at State opens with the
                    // title; a Chicago or Turabian note opens with the document, or with the series where it
                    // has no heading, and holds the series with its years apart from the volume's own title
                    // (L43, decision 232).
                    let series = FRUSVolumeTitle(title: volume.title).series
                    let opens = format.name == "history.state.gov" ? first.hasPrefix(volume.title)
                        : format.header.isEmpty ? first.hasPrefix(series) : first.contains(", in " + series)
                    if plain, !opens || first.contains(where: { "_*".contains($0) }) {
                        marksLeft.append("\(entry.volumeId): \(first.prefix(40))")
                    }
                    let parsed = parser.parse(first)
                    let results = try await engine.match(input: parsed)
                    if let answer = results.first, answer.volumeId == entry.volumeId {
                        if answer.confidenceLabel != ConfidenceLabels.manifestOnly {
                            bestGuesses.append("\(entry.volumeId): \(answer.confidenceLabel)")
                        }
                    } else {
                        misses.append("\(entry.volumeId) → \(results.prefix(3).map(\.volumeId))")
                    }
                    for number in printedForms {
                        let other = parser.parse(citation(number))
                        if other.documentNumber != number || other.subseries != parsed.subseries
                            || other.volumeNumber != parsed.volumeNumber || other.partNumber != parsed.partNumber
                            || other.titleFragment != parsed.titleFragment {
                            misread.append("\(entry.volumeId), Document \(number): \(other.documentNumber ?? "no number"), fragment \(other.titleFragment ?? "none")")
                        }
                    }
                }
                variants += 1
                print("[CitationRoundTrip] \(name): \(entries.count - misses.count) of \(entries.count) resolve first to their own volume; \(entries.count * printedForms.count - misread.count) of \(entries.count * printedForms.count) printed numbers read as document 1 is")
                #expect(bestGuesses.isEmpty, "\(name): \(bestGuesses)")
                #expect(misses.map { String($0.prefix { $0 != " " }) } == excused, "\(name): \(misses)")
                #expect(marksLeft.isEmpty, "\(name): \(marksLeft.count) not plain: \(marksLeft.prefix(3))")
                #expect(misread.isEmpty, "\(name): \(misread.count) misread: \(misread.prefix(3))")
            }
        }
        #expect(variants == 10)
    }

    @Test("CitationMatchingEngineTest: a title the citation prints whole comes first — the Iran retrospective, 1919's Volume I and Russia — and nothing else moves: not the 1915 supplement, not the 1894 appendix; and a volume printed in the cited year is not offered, a control since review round 1 (#1505)")
    func titlesPrintedWholeComeFirst() async throws {
        let entries = try testManifestEntries()
        let engine = manifestEngine(entries)
        let parser = CitationParser()
        func firstVolumes(_ text: String) async throws -> [String] {
            try await engine.match(input: parser.parse(text)).map(\.volumeId)
        }
        // The triage's headline: a scholar's citation of the 2017 Iran retrospective. Its title is
        // printed whole ("FRUS" names the series), and it carries 1952–1954 in its title though its
        // subseries is 1951–54; before #1505 only Volume X of 1952–54 carried the cited subseries,
        // and it answered alone. With the Volume X the citation names, Volume X it is.
        #expect(try await firstVolumes("FRUS, 1952–1954, Iran, 1951–1954, doc. 5").first == "frus1951-54Iran")
        #expect(try await firstVolumes("FRUS, 1952–1954, Iran, 1951–1954, vol. X, doc. 5") == ["frus1952-54v10"])
        // The corpus's own footnotes cite 1919's general volumes as `Foreign Relations, 1919, vol.
        // i`: the Paris Peace Conference's Volume I holds every word of that too, and came first
        // in manifest order. #1505 moved 230 of the 30,204 FRUS citation clauses in those footnotes
        // from a Paris volume to 1919's Volume I or II, and 6 more to 1919's Russia volume.
        #expect(try await firstVolumes("Foreign Relations, 1919, vol. i, p. 258.").first == "frus1919v01")
        // One of the six, verbatim: the words of the note around the citation ("Commission to
        // Negotiate Peace") gave the Paris volume the most shared words.
        #expect(try await firstVolumes(
            "For text of this report as received by the Commission to Negotiate Peace, see telegram No. 116 from the Chargé in Denmark, January 18, 1919, 11 p.m., Foreign Relations, 1919, Russia, p. 15."
        ).first == "frus1919Russia")
        // Nothing printed whole: the manifest's order stands. A ranking by fewest unprinted words
        // put the World War supplement first here.
        #expect(try await firstVolumes("See Foreign Relations, 1915, p. 146.").first == "frus1915")
        // A title that is nothing but the series and a year is printed by every citation of that
        // year, and never moves: frus1894app2's cut-short title would otherwise have taken these.
        // Since L104 the engine reads it with the appendix its id names, so they are controls.
        #expect(try await firstVolumes("See Foreign Relations, 1894, pp. 3–18.").first == "frus1894")
        let fullName = try await firstVolumes("Foreign Relations of the United States, 1894, doc. 5")
        #expect(fullName.first == "frus1894", "\(fullName)")
        // Nor is frus1893, printed in 1894 and first in manifest order. The full title match this
        // took on the series' name alone is gone since review round 1, so this row is a control.
        #expect(!fullName.contains("frus1893"), "\(fullName)")
    }

    @Test("CitationMatchingEngineTest: an appendix a citation names is the one it finds — 1894's Appendix II, not 1902's, and 1877's Appendix, not the 1877 volume — and the volumes beside them stay where they were (L104)")
    func appendixTheCitationNamesIsFound() async throws {
        let entries = try testManifestEntries()
        let engine = manifestEngine(entries)
        let parser = CitationParser()
        func firstVolume(_ text: String) async throws -> String? {
            try await engine.match(input: parser.parse(text)).first?.volumeId
        }
        // The manifest's title for 1894's Appendix II names no appendix, so until L104 the one title
        // holding every word of this citation was 1902's Appendix II, which answered from outside
        // the cited year.
        #expect(try await firstVolume("Foreign Relations, 1894, Appendix II, p. 5.") == "frus1894app2")
        // 1877's appendix has 1877's title, word for word: until L104 the citation's one word more
        // chose neither, and the 1877 volume came first in the manifest's order.
        #expect(try await firstVolume("Foreign Relations, 1877, Appendix, p. 5.") == "frus1877app")
        // Controls: the appendix and the volumes beside them.
        #expect(try await firstVolume("Foreign Relations, 1894, Appendix I, p. 5.") == "frus1894app1")
        #expect(try await firstVolume("Foreign Relations, 1902, Appendix II, p. 5.") == "frus1902app2")
        #expect(try await firstVolume("Foreign Relations, 1877, p. 5.") == "frus1877")
    }

    @Test("CitationMatchingEngineTest: a volume title the manifest's complete title leaves out finds its volume — 1894's Affairs in Hawaii, not Appendix I (L104, the owner's answer 209)")
    func volumeTitleLeftOutIsFound() async throws {
        let engine = manifestEngine(try testManifestEntries())
        let parser = CitationParser()
        // frus1894app2's complete title stops at the year, so until L104 the 1894 title holding most of
        // this citation's words was Appendix I's, which names "Affairs at Bluefields" and "Affairs in the
        // Samoan Islands". Its citation title names "Affairs in Hawaii", as its TEI's volume title reads.
        let first = try await engine.match(input: parser.parse("Foreign Relations, 1894, Affairs in Hawaii, p. 5."))
            .first?.volumeId
        #expect(first == "frus1894app2")
    }

    @Test("CitationMatchingEngineTest: of two titles a citation prints whole, the longer comes first, whatever the manifest's order (#1505)")
    func longerWholeTitleFirst() async {
        // Both titles hold every word of the fragment, and the citation prints every word of both
        // — the year it cites is taken out of the fragment and counted back as printed. The longer
        // names more of what the citation says. No bundled pair behaves so (the order decides none
        // of the app's own citations and none of the corpus's footnote clauses), hence a fixture.
        let shorter = makeVolume(volumeId: "frus1950Korea", subseries: "1950",
                                 title: "Foreign Relations of the United States, Korea")
        let longer = makeVolume(volumeId: "frus1950Korea1950", subseries: "1950",
                                title: "Foreign Relations of the United States, Korea, 1950")
        let engine = manifestEngine([shorter, longer])
        let found = await engine.resolveVolume(subseries: "1950", volumeNumber: nil,
                                               titleFragment: "Foreign Relations of the United States Korea")
        #expect(found.map(\.volumeId) == ["frus1950Korea1950", "frus1950Korea"])
    }

    @Test("CitationMatchingEngineTest: the series' name chooses no volume — a citation naming only the series, its years and a volume stays in the cited subseries, and one of 1861–1868 reaches that year's volumes (#1505 review round 1)")
    func seriesNameChoosesNoVolume() async throws {
        let entries = try testManifestEntries()
        let engine = manifestEngine(entries)
        let parser = CitationParser()
        func results(_ text: String) async throws -> [CitationMatch] {
            try await engine.match(input: parser.parse(text))
        }
        // Public Diplomacy's Volumes VI and VII are titled "…, 1917–1972, Volume VI, Public
        // Diplomacy, 1961–1963" and "…, Volume VII, …, 1964–1968", so they hold every word of a
        // citation naming only the series, those years and the volume, and they sort before
        // 1961–63's and 1964–68's own. Counted, the fragment's series' name sent such a citation
        // down the full title match, which kept a volume by its title's year, and Public Diplomacy
        // came first with no best-guess label. The bare "Foreign Relations" form is the corpus's
        // own (frus1964-68v06); it takes that match whatever the name counts, and only the rule
        // that such a volume must be printed whole keeps Public Diplomacy out of it.
        for (text, volume) in [("FRUS, 1961–1963, Volume VI, Document 5", "frus1961-63v06"),
                               ("Foreign Relations of the United States, 1964–1968, Volume VII, Document 5", "frus1964-68v07"),
                               ("Foreign Relations, 1964–1968, volume VII.", "frus1964-68v07")] {
            let found = try await results(text).map(\.volumeId)
            #expect(found == [volume], "\(text): \(found)")
        }
        #expect(try await results("FRUS, 1961–1963, doc. 5").first?.volumeId == "frus1961-63v01")
        // A title-year volume printed whole still comes first — the Iran retrospective is the
        // reason that match exists — and one not printed whole (its second edition) is left out.
        #expect(try await results("FRUS, 1952–1954, Iran, 1951–1954, doc. 5").map(\.volumeId)
                == ["frus1951-54Iran", "frus1952-54v10"])

        // None of the 19 volumes of 1861–1868 prints the series' name in its title ("Papers
        // Relating to Foreign Affairs", "Message of the President"). Matched against the name,
        // every `FRUS, <year>` citation of them came back as frus1870 and its neighbours,
        // labelled a best guess.
        let early = entries.filter { $0.volumeId.hasPrefix("frus186") }
        #expect(early.count == 19)
        for entry in early {
            let text = "FRUS, \(entry.subseries), p. 100"
            let first = try await results(text).first
            #expect(first?.volumeId.hasPrefix("frus\(entry.subseries)") == true
                    && first?.confidenceLabel == ConfidenceLabels.manifestOnly,
                    "\(text): \(first?.volumeId ?? "nil") \(first?.confidenceLabel ?? "")")
        }
        #expect(try await results("Foreign Relations of the United States, 1865, Part II, p. 20").map(\.volumeId)
                == ["frus1865p2"])
        // Nor does the name rank titles by shared words: 1865's Part IV, whose title alone also
        // says "of the United States", would be the only answer.
        #expect(try await results("FRUS, 1865, p. 100").map(\.volumeId)
                == ["frus1865p1", "frus1865p2", "frus1865p3"])
        // With no word left but the name, a title printed whole still comes first: 1919's
        // Volume I, not the Paris Peace Conference's.
        #expect(try await results("FRUS, 1919, vol. i, doc. 5").first?.volumeId == "frus1919v01")
        // And the lesser moves: the manifest's order in the cited subseries, as before #1505.
        #expect(try await results("FRUS, 1943, p. 5").first?.volumeId == "frus1943")
        #expect(try await results("FRUS, 1888, p. 5").first?.volumeId == "frus1888p1")

        // Control: only the series' FULL name is left out. The bare "Foreign Relations" stayed in
        // the fragment before #1505 as well, and the corpus's footnotes cite with it — this one
        // reaches the Japan volumes only by a full title match, which "Japan" and "—1941" alone
        // are too few to make (its em dash is read as no range, so it stays a best guess).
        #expect(try await results("Foreign Relations, Japan, 1931—1941, vol. i, p. 702.").map(\.volumeId)
                == ["frus1931-41v01"])
    }

    @Test("CitationMatchingEngineTest: a footnote that opens with the document's date resolves to the volume it cites, and not as a best guess, over the bundled manifest (#1474 review round 3)")
    func datedFootnoteResolvesToItsVolume() async throws {
        let entries = try testManifestEntries()
        let engine = manifestEngine(entries)
        // Read as the subseries 1962, which no volume has, this fell back to the whole manifest and
        // came back as Volume V labelled "Best guess — … the cited subseries 1962"; v2, with no
        // such label, looked up Public Diplomacy's Volume VI first.
        let results = try await engine.match(input: CitationParser().parse(
            "Memorandum of Conversation, Moscow, May 5, 1962, FRUS, 1961–1963, vol. V, doc. 84"))
        #expect(results.map(\.volumeId) == ["frus1961-63v05"])
        #expect(results.first?.confidenceLabel == ConfidenceLabels.manifestOnly,
                "\(results.first?.confidenceLabel ?? "nil")")
    }

    @Test("CitationMatchingEngineTest: a link resolves to exactly the volume it names, even one prose cannot name (#1474)")
    func linkNamesItsVolume() async throws {
        let volumes = [
            makeVolume(volumeId: "frus1969-76v01", subseries: "1969-76",
                       title: "Foreign Relations of the United States, 1969–1976, Volume I, Foundations of Foreign Policy, 1969–1972"),
            makeVolume(volumeId: "frus1969-76ve05p1", subseries: "1969-76",
                       title: "Foreign Relations of the United States, 1969–1976, Volume\n                    E–5, Part 1, Documents on Sub-Saharan Africa, 1969–1972"),
            makeVolume(volumeId: "frus1969-76ve05p2", subseries: "1969-76",
                       title: "Foreign Relations of the United States, 1969–1976, Volume\n                    E–5, Part 2, Documents on North Africa, 1969–1972"),
            makeVolume(volumeId: "frus1919Parisv01", subseries: "1919",
                       title: "Papers Relating to the Foreign Relations of the United States, The Paris Peace Conference, 1919, Volume I"),
            makeVolume(volumeId: "frus1919v01", subseries: "1919",
                       title: "Papers Relating to the Foreign Relations of the United States, 1919, Volume I"),
        ]
        let engine = manifestEngine(volumes)
        let parser = CitationParser()

        let eVolume = try await engine.match(input: parser.parse(
            FRUSCanonicalURL.string(volumeId: "frus1969-76ve05p1", documentId: "d10")))
        #expect(eVolume.map(\.volumeId) == ["frus1969-76ve05p1"])
        #expect(eVolume.first?.requiresDownload == true)
        #expect(eVolume.first?.confidenceLabel == ConfidenceLabels.manifestOnly)

        let paris = try await engine.match(input: parser.parse(
            FRUSCanonicalURL.string(volumeId: "frus1919Parisv01", documentId: "d5")))
        #expect(paris.map(\.volumeId) == ["frus1919Parisv01"])

        // A retyped, lower-cased link still reaches the manifest's own spelling.
        let lowered = try await engine.match(input: parser.parse(
            "https://history.state.gov/historicaldocuments/frus1919parisv01/d5"))
        #expect(lowered.map(\.volumeId) == ["frus1919Parisv01"])

        // An id the manifest does not have resolves to nothing, not to a sibling.
        let unknown = try await engine.match(input: parser.parse(
            FRUSCanonicalURL.string(volumeId: "frus1969-76ve99", documentId: "d10")))
        #expect(unknown.isEmpty)
    }

    @Test("CitationMatchingEngineTest: an E-volume link's fields, looked up in Structured Entry, still name that E-volume (#1474 review round 1)")
    func eVolumeLinkFieldsNameTheVolume() async throws {
        func eTitle(_ rest: String) -> String {
            "Foreign Relations of the United States, 1969–1976, Volume\n                    \(rest)"
        }
        let engine = manifestEngine([
            makeVolume(volumeId: "frus1969-76ve05p1", subseries: "1969-76",
                       title: eTitle("E–5, Part 1, Documents on Sub-Saharan Africa, 1969–1972")),
            makeVolume(volumeId: "frus1969-76ve05p2", subseries: "1969-76",
                       title: eTitle("E–5, Part 2, Documents on North Africa, 1969–1972")),
            makeVolume(volumeId: "frus1969-76ve14p1", subseries: "1969-76",
                       title: eTitle("E–14, Part 1, Documents on Arms Control and Nonproliferation, 1973–1976")),
        ])
        let parser = CitationParser()
        let url = FRUSCanonicalURL.string(volumeId: "frus1969-76ve05p1", documentId: "d10")
        let fields = CitationLookupFields().refreshed(forPaste: url, mode: .paste, parser: parser)
        #expect(fields.volume == "E-5")
        // Switched to Structured Entry, the link is not forwarded and the fields decide. Without the
        // E-number they named every 1969–76 Part 1, and a downloaded E–14 could answer as exact.
        let structured = try await engine.match(input: fields.input(mode: .structured, pasteText: url, parser: parser))
        #expect(structured.map(\.volumeId) == ["frus1969-76ve05p1"])
    }

    @Test("CitationMatchingEngineTest: an engine with no index to ask answers for a downloaded volume as it did before #1522, never as not yet indexed")
    func noSearchServiceKeepsTheDownloadedAnswer() async throws {
        // Only a test builds an engine with no search service. It has no index that could say a
        // downloaded volume is not yet indexed, so it must not claim one is: the link's volume is
        // named as holding nothing the link names, as before #1522.
        let engine = CitationMatchingEngine(
            manifestStore: makeManifestStore(volumes: [
                makeVolume(volumeId: "frus1919Parisv01", subseries: "1919",
                           title: "Papers Relating to the Foreign Relations of the United States, The Paris Peace Conference, 1919, Volume I"),
            ]),
            searchService: nil, pageRangeStore: nil, downloadedVolumeIds: ["frus1919Parisv01"])
        let matches = try await engine.match(input: CitationParser().parse(
            "https://history.state.gov/historicaldocuments/frus1919Parisv01/d12"))
        #expect(matches.map(\.confidenceLabel) == [ConfidenceLabels.linkVolumeOnly])
        #expect(matches.first?.awaitingIndex == false)
        #expect(matches.first?.requiresDownload == false)
    }
}

// MARK: - CitationLookupIndexedTests

/// Citation Lookup against a real index (#1474): the parser, the form's fields and the matching
/// engine together, over small TEI volumes indexed by the real pipeline, so the document-number,
/// page and link strategies run their production lookups rather than a stub.
@Suite("Citation Lookup — fields, parts and links against a real index (#1474)")
struct CitationLookupIndexedTests {

    /// One fixture document: its id, printed number, and the pages it carries.
    private struct Doc {
        let id: String
        let number: String
        let pages: [Int]
        /// Page breaks between the previous document and this one, outside both — the corpus's
        /// commonest place for the break a document begins after (#1474 review rounds 2 and 3:
        /// 122,637 of the page breaks of the 548 volumes the page rules check sit there), which the
        /// index records against no document at all.
        var pagesBefore: [Int] = []
        /// Whether `pages` are a microfiche supplement's facsimile pages, which restart with every
        /// document (`<pb type="facsimile">`) — the index records them as arabic pages all the
        /// same (#1474 review round 3).
        var facsimile = false
        /// Page breaks inside the document div BEFORE its heading: the document opens at the top
        /// of a fresh page, on the break it carries itself (#1503).
        var pagesAtTop: [Int] = []
        /// TEI written between the previous document and this one, ahead of `pagesBefore`, exactly
        /// as given: a break spelled as the corpus spells it — `<pb n="[31]" xml:id="pg_31"/>`, a
        /// page printed without its number, as the nineteenth-century volumes print the first page
        /// of a section (#1503) — or a section the parser promotes to a quasi-document, such as a
        /// referral stub (#1503 review round 1).
        var rawBefore = ""
        /// Extra TEI appended to the document's body, e.g. a footnote holding a page reference.
        var body = ""
        /// The document's `frus:doc-dateTime-min`, which the index stores as its day (#1509).
        var dated: String?
    }

    /// Creates a temporary directory, calls `body`, and cleans up after.
    private func withTempDir<T>(_ body: (URL) async throws -> T) async throws -> T {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSCitationTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        return try await body(dir)
    }

    /// Writes a minimal TEI volume whose documents carry `@n` and `<pb>` page breaks, with any
    /// `pagesBefore` breaks written between documents, as the corpus writes them.
    private func writeVolume(_ volumeId: String, _ docs: [Doc], to volDir: URL) throws {
        func breaks(_ pages: [Int]) -> String {
            pages.map { "<pb n=\"\($0)\" xml:id=\"pg_\($0)\"/>" }.joined()
        }
        // Facsimile pages repeat their numbers from one document to the next, so each break's id
        // is its document's.
        func facsimileBreaks(_ pages: [Int], of doc: Doc) -> String {
            pages.map { "<pb n=\"\($0)\" type=\"facsimile\" xml:id=\"\(doc.id)_pg_\($0)\"/>" }.joined()
        }
        func docBreaks(_ pages: [Int], of doc: Doc) -> String {
            doc.facsimile ? facsimileBreaks(pages, of: doc) : breaks(pages)
        }
        let divs = docs.map { doc in
            doc.rawBefore
                + docBreaks(doc.pagesBefore, of: doc)
                + "<div type=\"document\" xml:id=\"\(doc.id)\" n=\"\(doc.number)\""
                + (doc.dated.map { " frus:doc-dateTime-min=\"\($0)\"" } ?? "") + ">"
                + docBreaks(doc.pagesAtTop, of: doc)
                + "<head>\(doc.number). Memorandum \(doc.id)</head>"
                + docBreaks(doc.pages, of: doc)
                + "<p>Text of \(doc.id).</p>\(doc.body)</div>"
        }.joined(separator: "\n")
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0" xmlns:frus="http://history.state.gov/frus/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>\(volumeId)</title></titleStmt>
          <publicationStmt><date>1990</date></publicationStmt>
          <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
          <text><body><div type="compilation" xml:id="comp1">
          \(divs)
          </div></body></text>
        </TEI>
        """
        try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
        try xml.data(using: .utf8)!.write(to: volDir.appendingPathComponent("\(volumeId).xml"))
    }

    /// A manifest row for a fixture volume.
    private func entry(_ volumeId: String, _ subseries: String, _ title: String) -> VolumeManifestEntry {
        VolumeManifestEntry(
            volumeId: volumeId, filename: "\(volumeId).xml", subseries: subseries, title: title,
            dateRange: DateRange(earliest: "1961-01-01", latest: "1963-12-31"),
            publicationDate: "1990", status: .published, editors: [], generalEditor: nil,
            sizeBytes: 0, tags: [])
    }

    /// Indexes `volumes` with the real pipeline, every one downloaded, and hands `body` an engine
    /// wired the way `AppState` wires it: the search service and the page-range store over one index.
    /// The engine's catalogue is `catalogue` when one is given — the whole bundled manifest, say, as
    /// the app's is, with only `volumes` downloaded — and otherwise `volumes`' own entries.
    private func withEngine(
        _ volumes: [(entry: VolumeManifestEntry, docs: [Doc])],
        catalogue: [VolumeManifestEntry]? = nil,
        _ body: (CitationMatchingEngine) async throws -> Void
    ) async throws {
        try await withIndex(volumes, catalogue: catalogue) { engine, _ in try await body(engine) }
    }

    /// What `withEngine` builds, handed over whole: the engine, the page-range store it reads (the
    /// one the reader's page links call too), and the index's database file.
    private struct Index {
        let pages: PageRangeStore
        let databaseURL: URL
        let pipeline: IndexingPipeline
        let volumesDirectory: URL
    }

    /// `withEngine`, also handing `body` the page-range store and the database behind it.
    private func withIndex(
        _ volumes: [(entry: VolumeManifestEntry, docs: [Doc])],
        catalogue: [VolumeManifestEntry]? = nil,
        _ body: (CitationMatchingEngine, Index) async throws -> Void
    ) async throws {
        try await withTempDir { dir in
            let (pipeline, store) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            for volume in volumes {
                try writeVolume(volume.entry.volumeId, volume.docs, to: volDir)
                try await pipeline.indexVolume(volume.entry.volumeId)
            }
            let service = SearchService(fts5Store: store, pipeline: pipeline)
            let databaseURL = dir.appendingPathComponent("test.sqlite")
            let pages = try PageRangeStore(databaseURL: databaseURL)
            let entries = volumes.map(\.entry)
            let manifestStore = await makeTestCatalogue(catalogue ?? entries)
            let engine = CitationMatchingEngine(manifestStore: manifestStore, searchService: service,
                                                pageRangeStore: pages,
                                                downloadedVolumeIds: Set(entries.map(\.volumeId)))
            try await body(engine, Index(pages: pages, databaseURL: databaseURL, pipeline: pipeline,
                                         volumesDirectory: volDir))
        }
    }

    /// Volume V and Volume XIV of 1961–63, both carrying a document 84. XIV's d8 begins on page 50,
    /// below the end of d7 — its heading comes before its own first break, 51 — so page 50 is d8's
    /// (#1503; until then the page lookup answered d7, the document still running when page 50
    /// began). XIV's d84 begins at the top of page 199, on a break between documents: the fixture
    /// leaves out pages 52–198.
    private var sixtyOneVolumes: [(entry: VolumeManifestEntry, docs: [Doc])] {
        [
            (entry("frus1961-63v05", "1961-63",
                   "Foreign Relations of the United States, 1961–1963, Volume V,\n                    Soviet Union"),
             [Doc(id: "d83", number: "83", pages: [180]), Doc(id: "d84", number: "84", pages: [181]),
              Doc(id: "d85", number: "85", pages: [182])]),
            (entry("frus1961-63v14", "1961-63",
                   "Foreign Relations of the United States, 1961–1963, Volume\n                    XIV, Berlin Crisis, 1961–1962"),
             [Doc(id: "d7", number: "7", pages: [49, 50]), Doc(id: "d8", number: "8", pages: [51]),
              Doc(id: "d84", number: "84", pages: [200], pagesBefore: [199])]),
        ]
    }

    /// Whether a strategy is the best-guess one (it carries an explanation, so `==` needs one).
    private func isBestGuess(_ strategy: MatchStrategy) -> Bool {
        if case .bestGuess = strategy { return true }
        return false
    }

    @Test("The issue's sequence: a page-only citation pasted after 'vol. V, doc. 84' finds page 50, not document 84 (#1474)")
    func pageOnlyCitationAfterDocumentCitation() async throws {
        try await withEngine(sixtyOneVolumes) { engine in
            let parser = CitationParser()
            let first = "FRUS, 1961–1963, vol. V, doc. 84"
            var fields = CitationLookupFields().refreshed(forPaste: first, mode: .paste, parser: parser)
            let firstMatches = try await engine.match(input: fields.input(mode: .paste, pasteText: first, parser: parser))
            #expect(firstMatches.first?.volumeId == "frus1961-63v05")
            #expect(firstMatches.first?.documentId == "d84")
            #expect(firstMatches.first?.matchStrategy == .exactDocumentNumber)

            let second = "FRUS, 1961–1963, vol. XIV, p. 50"
            fields = fields.refreshed(forPaste: second, mode: .paste, parser: parser)
            let matches = try await engine.match(input: fields.input(mode: .paste, pasteText: second, parser: parser))
            #expect(matches.first?.volumeId == "frus1961-63v14")
            #expect(matches.first?.documentId == "d8")
            #expect(matches.first?.matchStrategy == .pageRange)
            #expect(!matches.contains { $0.documentId == "d84" })
        }
    }

    @Test("Exact match only when every cited field is met: a document found in a volume that is not the cited Volume XX is a best guess (#1474)")
    func unmetVolumeIsNotExact() async throws {
        try await withEngine(sixtyOneVolumes) { engine in
            let matches = try await engine.match(input: CitationInput(subseries: "1961-63", volumeNumber: "XX",
                                                                      documentNumber: "84"))
            #expect(!matches.isEmpty)
            #expect(matches.first?.documentId == "d84")
            for match in matches {
                #expect(isBestGuess(match.matchStrategy), "\(match.volumeId): \(match.matchStrategy)")
                #expect(match.confidenceLabel != ConfidenceLabels.exactMatch)
                #expect(match.confidenceLabel.contains("XX"), "\(match.confidenceLabel)")
                #expect(match.correctionNote != nil)
            }

            // The control: the cited volume, so an exact match.
            let met = try await engine.match(input: CitationInput(subseries: "1961-63", volumeNumber: "V",
                                                                  documentNumber: "84"))
            #expect(met.map(\.volumeId) == ["frus1961-63v05"])
            #expect(met.first?.matchStrategy == .exactDocumentNumber)
            #expect(met.first?.confidenceLabel == ConfidenceLabels.exactMatch)
        }
    }

    @Test("Exact match only when every cited field is met: a part the volume does not have makes it a best guess (#1474)")
    func unmetPartIsNotExact() async throws {
        try await withEngine(sixtyOneVolumes) { engine in
            let matches = try await engine.match(input: CitationInput(subseries: "1961-63", volumeNumber: "V",
                                                                      partNumber: 2, documentNumber: "84"))
            #expect(matches.first?.volumeId == "frus1961-63v05")
            #expect(matches.first?.documentId == "d84")
            #expect(isBestGuess(matches.first?.matchStrategy ?? .exactDocumentNumber))
            #expect(matches.first?.confidenceLabel.contains("part 2") == true)
        }
    }

    @Test("Exact match only when every cited field is met: a subseries no volume has makes it a best guess (#1474)")
    func unmetSubseriesIsNotExact() async throws {
        try await withEngine(sixtyOneVolumes) { engine in
            let matches = try await engine.match(input: CitationInput(subseries: "1999-00", volumeNumber: "V",
                                                                      documentNumber: "84"))
            #expect(matches.first?.volumeId == "frus1961-63v05")
            #expect(matches.first?.documentId == "d84")
            #expect(isBestGuess(matches.first?.matchStrategy ?? .exactDocumentNumber))
            #expect(matches.first?.confidenceLabel.contains("1999-00") == true)
        }
    }

    @Test("A page match in a volume the citation does not name is a best guess too, and a document number past the volume's last finds nothing (#1474, #1504)")
    func unmetPageIsABestGuessAndAPastNumberFindsNothing() async throws {
        try await withEngine(sixtyOneVolumes) { engine in
            let byPage = try await engine.match(input: CitationInput(subseries: "1961-63", volumeNumber: "XX",
                                                                     pageNumber: 50))
            let pageHit = try #require(byPage.first { $0.documentId == "d8" })
            #expect(isBestGuess(pageHit.matchStrategy), "\(pageHit.matchStrategy)")
            // The best guess keeps how it was found: the page-match label moves to its note
            // (#1474 review round 1), beside the warning.
            #expect(pageHit.correctionNote?.contains("pages 50–51") == true, "\(pageHit.correctionNote ?? "nil")")
            #expect(pageHit.correctionNote?.contains(ConfidenceLabels.unmetFieldsNote) == true)

            // Document 500 is past the end of both volumes, which are indexed. Until #1504 a
            // nearest-document fallback stood in for it ("nearest is document 85") — on a fixture
            // that set the manifest's document count, which every bundled row left at 0, so the
            // app never reached it. With the fallback and the count gone, nothing answers: the
            // volumes are indexed and hold no such document, in the cited volume or out of it.
            let uncited = try await engine.match(input: CitationInput(subseries: "1961-63", volumeNumber: "XX",
                                                                      documentNumber: "500"))
            #expect(uncited.isEmpty, "\(uncited.map { "\($0.volumeId)/\($0.documentId) \($0.confidenceLabel)" })")
            let cited = try await engine.match(input: CitationInput(subseries: "1961-63", volumeNumber: "V",
                                                                    documentNumber: "500"))
            #expect(cited.isEmpty, "\(cited.map { "\($0.volumeId)/\($0.documentId) \($0.confidenceLabel)" })")
        }
    }

    /// Volume II of 1952–54 in two parts, and Volume III, each with a document 41.
    private var fiftyTwoVolumes: [(entry: VolumeManifestEntry, docs: [Doc])] {
        func title(_ rest: String) -> String { "Foreign Relations of the United States, 1952–1954, \(rest)" }
        return [
            (entry("frus1952-54v02p1", "1952-54", title("National\n                    Security Affairs, Volume II, Part 1")),
             [Doc(id: "d41", number: "41", pages: [300])]),
            (entry("frus1952-54v02p2", "1952-54", title("National\n                    Security Affairs, Volume II, Part 2")),
             [Doc(id: "d41", number: "41", pages: [1050])]),
            (entry("frus1952-54v03", "1952-54", title("United\n                    Nations Affairs, Volume III")),
             [Doc(id: "d41", number: "41", pages: [90])]),
        ]
    }

    @Test("Structured Entry names Part 2 and gets Part 2's document; an unnamed part never admits Volume III (#1474)")
    func structuredPartResolvesThatPart() async throws {
        try await withEngine(fiftyTwoVolumes) { engine in
            let parser = CitationParser()
            var fields = CitationLookupFields()
            fields.subseries = "1952-54"
            fields.volume = "II"
            fields.part = "2"
            fields.document = "41"
            let structured = try await engine.match(input: fields.input(mode: .structured, pasteText: "", parser: parser))
            #expect(structured.first?.volumeId == "frus1952-54v02p2")
            #expect(!structured.contains { $0.volumeId == "frus1952-54v02p1" })

            // Pasted, the same citation lands on the same part.
            let pasted = "FRUS, 1952–1954, vol. II, pt. 2, doc. 41"
            let pastedFields = CitationLookupFields().refreshed(forPaste: pasted, mode: .paste, parser: parser)
            let fromPaste = try await engine.match(input: pastedFields.input(mode: .paste, pasteText: pasted, parser: parser))
            #expect(fromPaste.first?.volumeId == "frus1952-54v02p2")

            // No part named: both parts may answer, Volume III may not.
            fields.part = ""
            let noPart = try await engine.match(input: fields.input(mode: .structured, pasteText: "", parser: parser))
            #expect(Set(noPart.map(\.volumeId)) == ["frus1952-54v02p1", "frus1952-54v02p2"])
        }
    }

    /// frus1865p1 around its letter-suffixed document, which only a link can name.
    private var letterSuffixVolume: [(entry: VolumeManifestEntry, docs: [Doc])] {
        [(entry("frus1865p1", "1865",
                "Papers Relating to Foreign Affairs, Accompanying the Annual\n                    Message of the President to the First Session Thirty-ninth Congress, Part\n                    I"),
          [Doc(id: "d373", number: "373", pages: [410]), Doc(id: "d373a", number: "373a", pages: [411]),
           Doc(id: "d374", number: "374", pages: [412])])]
    }

    @Test("A pasted history.state.gov link opens exactly the document it names, d373a included (#1474)")
    func linkResolvesExactly() async throws {
        try await withEngine(letterSuffixVolume + sixtyOneVolumes) { engine in
            let parser = CitationParser()
            let url = FRUSCanonicalURL.string(volumeId: "frus1865p1", documentId: "d373a")
            let fields = CitationLookupFields().refreshed(forPaste: url, mode: .paste, parser: parser)
            let matches = try await engine.match(input: fields.input(mode: .paste, pasteText: url, parser: parser))
            #expect(matches.count == 1)
            #expect(matches.first?.volumeId == "frus1865p1")
            #expect(matches.first?.documentId == "d373a")
            #expect(matches.first?.confidenceLabel == ConfidenceLabels.exactMatch)

            // A page link finds the page in exactly that volume.
            let pageURL = "https://history.state.gov/historicaldocuments/frus1961-63v14/pg_50"
            let pageMatches = try await engine.match(input: parser.parse(pageURL))
            #expect(pageMatches.first?.volumeId == "frus1961-63v14")
            #expect(pageMatches.first?.documentId == "d8")
            #expect(pageMatches.first?.matchStrategy == .pageRange)

            // A document the volume does not have is not answered with a different one: the link
            // still names the volume, and that is the one answer (#1474 review round 1).
            let missing = try await engine.match(input: parser.parse(
                FRUSCanonicalURL.string(volumeId: "frus1961-63v05", documentId: "d999")))
            #expect(missing.map(\.volumeId) == ["frus1961-63v05"])
            #expect(missing.first?.documentId == "")
            #expect(missing.first?.requiresDownload == false)
        }
    }

    @Test("A link to a volume or a section, beside the document or page it cites, finds that document in the linked volume (#1474 review round 1)")
    func volumeLinkBesideProse() async throws {
        try await withEngine(sixtyOneVolumes) { engine in
            let parser = CitationParser()
            // The review's case: before this round the link overrode the prose, dropped `doc. 84`,
            // and found nothing in the downloaded volume.
            let text = "FRUS, 1961–1963, vol. V, doc. 84, https://history.state.gov/historicaldocuments/frus1961-63v05."
            let fields = CitationLookupFields().refreshed(forPaste: text, mode: .paste, parser: parser)
            let matches = try await engine.match(input: fields.input(mode: .paste, pasteText: text, parser: parser))
            #expect(matches.map(\.volumeId) == ["frus1961-63v05"])
            #expect(matches.first?.documentId == "d84")
            #expect(matches.first?.matchStrategy == .exactDocumentNumber)

            // A section link beside a page finds the document on that page, in the linked volume.
            let section = try await engine.match(input: parser.parse(
                "FRUS, 1961–1963, vol. XIV, p. 50 (https://history.state.gov/historicaldocuments/frus1961-63v14/ch3)."))
            #expect(section.map(\.documentId) == ["d8"])
            #expect(section.first?.matchStrategy == .pageRange)

            // Nothing beside it: the link still names its volume, and the one answer says so.
            for bare in ["https://history.state.gov/historicaldocuments/frus1961-63v14",
                         "https://history.state.gov/historicaldocuments/frus1961-63v14/ch3"] {
                let volumeOnly = try await engine.match(input: parser.parse(bare))
                #expect(volumeOnly.count == 1, "\(bare)")
                #expect(volumeOnly.first?.volumeId == "frus1961-63v14", "\(bare)")
                #expect(volumeOnly.first?.documentId == "", "\(bare)")
                #expect(volumeOnly.first?.requiresDownload == false, "\(bare)")
                #expect(volumeOnly.first?.volumeManifestEntry?.volumeId == "frus1961-63v14", "\(bare)")
                #expect(volumeOnly.first?.matchStrategy == .manifestOnly, "\(bare)")
                // Not "download to find the specific document": the volume is downloaded.
                #expect(volumeOnly.first?.confidenceLabel != ConfidenceLabels.manifestOnly, "\(bare)")
            }
        }
    }

    /// Volumes whose document ids are not `d` plus digits and letters, or carry a capital: 866 of
    /// the corpus's 314,571 document ids have the first shape (frus1945Berlinv02's 217 `d710a-1`,
    /// frus1958-60v05mSupp's 628 `eta_d1`, the frus1981-88 appendices), and `d550A` is the second.
    private var oddIdVolumes: [(entry: VolumeManifestEntry, docs: [Doc])] {
        [
            (entry("frus1945Berlinv02", "1945",
                   "Foreign Relations of the United States: Diplomatic Papers, The Conference of Berlin (The Potsdam Conference), 1945, Volume II"),
             [Doc(id: "d709", number: "709", pages: [1]), Doc(id: "d710a-1", number: "710a-1", pages: [2])]),
            (entry("frus1958-60v05mSupp", "1958-60",
                   "Foreign Relations of the United States, 1958–1960, American Republics, Volume V, Microfiche Supplement"),
             [Doc(id: "eta_d1", number: "1", pages: [])]),
            (entry("frus1981-88v05", "1981-88",
                   "Foreign Relations of the United States, 1981–1988, Volume V, European Security, 1981–1988"),
             [Doc(id: "d1", number: "1", pages: [10]), Doc(id: "appA", number: "A", pages: [900])]),
            (entry("frus1955-57v03mSupp", "1955-57",
                   "Foreign Relations of the United States, 1955–1957, China, Volume III, Microfiche Supplement"),
             [Doc(id: "d550", number: "550", pages: []), Doc(id: "d550A", number: "550A", pages: [])]),
        ]
    }

    @Test("A link resolves every document-id shape in the corpus, as written and retyped in lower case (#1474 review round 1)")
    func linkResolvesEveryIdShape() async throws {
        try await withEngine(oddIdVolumes) { engine in
            let parser = CitationParser()
            let links = [("frus1945Berlinv02", "d710a-1"), ("frus1958-60v05mSupp", "eta_d1"),
                         ("frus1981-88v05", "appA"), ("frus1955-57v03mSupp", "d550A")]
            for (volumeId, documentId) in links {
                let url = FRUSCanonicalURL.string(volumeId: volumeId, documentId: documentId)
                let matches = try await engine.match(input: parser.parse(url))
                #expect(matches.map(\.documentId) == [documentId], "\(url)")
                #expect(matches.first?.matchStrategy == .exactDocumentNumber, "\(url)")
            }
            // A retyped link in lower case still reaches d550A, and not its neighbour d550.
            let retyped = try await engine.match(input: parser.parse(
                "https://history.state.gov/historicaldocuments/frus1955-57v03msupp/d550a"))
            #expect(retyped.map(\.documentId) == ["d550A"])
        }
    }

    @Test("Add Documents resolves a pasted link through the manifest and the index: the ids as the volume spells them, and nothing for a document the index lacks (#1502)")
    func addDocumentsResolvesALinkThroughTheIndex() async throws {
        let paris = (entry: entry("frus1919Parisv01", "1919",
                                  "Papers Relating to the Foreign Relations of the United States, The Paris Peace Conference, 1919, Volume I"),
                     docs: [Doc(id: "d12", number: "12", pages: [30])])
        try await withEngine([paris] + oddIdVolumes) { engine in
            let parser = CitationParser()
            let resolver = CollectionCitationLineResolver(parse: { parser.parse($0) },
                                                          match: { try await engine.match(input: $0) })
            // Until #1502 the sheet lower-cased the link and added it without a lookup:
            // `frus1919parisv01/d12`, a volume id no volume has.
            let rows: [(link: String, volumeId: String, documentId: String)] = [
                ("https://history.state.gov/historicaldocuments/frus1919Parisv01/d12", "frus1919Parisv01", "d12"),
                ("https://history.state.gov/historicaldocuments/frus1919parisv01/d12", "frus1919Parisv01", "d12"),
                // Retyped in lower case, the document id takes the index's spelling.
                ("https://history.state.gov/historicaldocuments/frus1955-57v03msupp/d550a", "frus1955-57v03mSupp", "d550A"),
                ("https://history.state.gov/historicaldocuments/frus1945Berlinv02/d710a-1", "frus1945Berlinv02", "d710a-1"),
            ]
            for row in rows {
                let outcome = await resolver.resolve(line: row.link)
                #expect(outcome == .resolved(volumeId: row.volumeId, documentId: row.documentId, note: nil),
                        "\(row.link): \(outcome)")
            }
            // A document the downloaded volume's index does not hold is not added: it used to be,
            // under the lower-cased volume id.
            let missing = await resolver.resolve(line: "https://history.state.gov/historicaldocuments/frus1919Parisv01/d999")
            #expect(missing == .unresolved(reason: ConfidenceLabels.linkVolumeOnly), "\(missing)")
        }
    }

    // MARK: - Downloaded, not yet indexed (#1522)

    /// The Paris Peace Conference's Volume I, a mixed-case volume id, with one document.
    private var parisVolume: [(entry: VolumeManifestEntry, docs: [Doc])] {
        [(entry: entry("frus1919Parisv01", "1919",
                       "Papers Relating to the Foreign Relations of the United States, The Paris Peace Conference, 1919, Volume I"),
          docs: [Doc(id: "d12", number: "12", pages: [30])])]
    }

    /// What `withDownloads` builds: the engine, the pipeline behind it (a test indexes a volume
    /// through it mid-test, as a pass does), the search service the engine asks, the pipeline's
    /// interrupted-indexing tracker, the volumes directory, and the Add Documents resolver over the
    /// engine.
    private struct Downloads {
        let engine: CitationMatchingEngine
        let pipeline: IndexingPipeline
        let search: SearchService
        let tracker: IndexingStateTracker
        let volumesDirectory: URL
        let resolver: CollectionCitationLineResolver
    }

    /// Writes every volume of `indexed` and `onDiskOnly` to the volumes directory and indexes only
    /// `indexed`, with the real pipeline, and hands `body` an engine wired as `AppState` wires it:
    /// every volume in the manifest, and the volumes directory read at each lookup. An `onDiskOnly`
    /// volume is one waiting after its download, or any volume after Settings' Rebuild Index has
    /// emptied the index (#1522). The pipeline carries an interrupted-indexing tracker, on a
    /// defaults suite of its own, as the app's carries one on `.standard`, which its passes mark as
    /// the app's do.
    private func withDownloads(
        indexed: [(entry: VolumeManifestEntry, docs: [Doc])] = [],
        onDiskOnly: [(entry: VolumeManifestEntry, docs: [Doc])],
        _ body: (Downloads) async throws -> Void
    ) async throws {
        try await withTempDir { dir in
            // One suite, a fresh handle on it for each owner: `UserDefaults` is not `Sendable`, and
            // the tracker and the pipeline are actors. The package, which has no suites, gives both
            // one in-memory store (`IndexingTestSupport.swift`).
            let suiteName = "frus.test.citationIndexState.\(UUID().uuidString)"
            defer { removeIsolatedStamps(suiteName) }
            let databaseURL = dir.appendingPathComponent("test.sqlite")
            let volDir = dir.appendingPathComponent("volumes")
            try FileManager.default.createDirectory(at: volDir, withIntermediateDirectories: true)
            let store = try FTS5Store(databaseURL: databaseURL)
            #if SWIFT_PACKAGE
            let stamps = makeIsolatedStamps(suiteName)
            let tracker = IndexingStateTracker(store: stamps)
            let defaults = stamps
            #else
            let tracker = IndexingStateTracker(userDefaults: try #require(UserDefaults(suiteName: suiteName)))
            let defaults = try #require(UserDefaults(suiteName: suiteName))
            #endif
            let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: databaseURL,
                                                volumesDirectory: volDir, stateTracker: tracker,
                                                concurrencyLimit: 2, defaults: defaults)
            for volume in indexed + onDiskOnly {
                try writeVolume(volume.entry.volumeId, volume.docs, to: volDir)
            }
            for volume in indexed {
                try await pipeline.indexVolume(volume.entry.volumeId)
            }
            let entries = (indexed + onDiskOnly).map(\.entry)
            let manifestStore = await makeTestCatalogue(entries)
            let search = SearchService(fts5Store: store, pipeline: pipeline)
            let engine = CitationMatchingEngine(
                manifestStore: manifestStore,
                searchService: search,
                pageRangeStore: try PageRangeStore(databaseURL: databaseURL),
                volumesDirectory: volDir)
            let parser = CitationParser()
            let resolver = CollectionCitationLineResolver(parse: { parser.parse($0) },
                                                          match: { try await engine.match(input: $0) })
            try await body(Downloads(engine: engine, pipeline: pipeline, search: search, tracker: tracker,
                                     volumesDirectory: volDir, resolver: resolver))
        }
    }

    /// Records an issue unless `matches` is exactly one row naming `volumeId` as not yet indexed:
    /// no document, nothing to download, the manifest's entry, and the #1522 label.
    private func expectNotYetIndexed(_ matches: [CitationMatch], _ volumeId: String, _ context: String,
                                     sourceLocation: SourceLocation = #_sourceLocation) {
        #expect(matches.count == 1, "\(context): \(matches.map(\.confidenceLabel))",
                sourceLocation: sourceLocation)
        #expect(matches.first?.volumeId == volumeId, "\(context)", sourceLocation: sourceLocation)
        #expect(matches.first?.documentId == "", "\(context)", sourceLocation: sourceLocation)
        #expect(matches.first?.requiresDownload == false, "\(context)", sourceLocation: sourceLocation)
        #expect(matches.first?.awaitingIndex == true, "\(context)", sourceLocation: sourceLocation)
        #expect(matches.first?.matchStrategy == .manifestOnly, "\(context)", sourceLocation: sourceLocation)
        #expect(matches.first?.volumeManifestEntry?.volumeId == volumeId, "\(context)",
                sourceLocation: sourceLocation)
        #expect(matches.first?.confidenceLabel == ConfidenceLabels.notYetIndexed,
                "\(context): \(matches.first?.confidenceLabel ?? "no row")", sourceLocation: sourceLocation)
    }

    @Test("A link to a volume downloaded but not yet indexed says so, and Add Documents adds its numbered document by the id the link names; once the volume is indexed the same link resolves exactly (#1522)")
    func linkToAVolumeNotYetIndexed() async throws {
        try await withDownloads(onDiskOnly: parisVolume) { downloads in
            let parser = CitationParser()
            let link = "https://history.state.gov/historicaldocuments/frus1919Parisv01/d12"
            // Until #1522 each read "Volume identified — no document the citation names was found
            // in it": the file is on disk, so the engine counted the volume searchable, and its
            // index held none of it. (A link to the whole volume names nothing the index could
            // find, and keeps that answer: `citationNamingNothingTheIndexCouldFind`.)
            for line in [link,
                         "https://history.state.gov/historicaldocuments/frus1919parisv01/d12",
                         "https://history.state.gov/historicaldocuments/frus1919Parisv01/ch3"] {
                expectNotYetIndexed(try await downloads.engine.match(input: parser.parse(line)),
                                    "frus1919Parisv01", line)
            }
            // Add Documents adds the numbered document by its id, under the manifest's volume id —
            // from the link's own spelling, and from one retyped in capitals — as it adds one in a
            // volume not downloaded; until #1522 the line stayed unresolved.
            for line in [link, "https://history.state.gov/historicaldocuments/frus1919parisv01/D12"] {
                let outcome = await downloads.resolver.resolve(line: line)
                #expect(outcome == .resolved(volumeId: "frus1919Parisv01", documentId: "d12", note: nil),
                        "\(line): \(outcome)")
            }
            // A segment only the index can tell from a document stays unresolved, and says why.
            let chapter = await downloads.resolver.resolve(
                line: "https://history.state.gov/historicaldocuments/frus1919Parisv01/ch3")
            #expect(chapter == .unresolved(reason: ConfidenceLabels.notYetIndexed), "\(chapter)")

            // The volume's pass finishes. The same engine — nothing tells it — resolves the link
            // exactly, the entry added above names that document, and a document the volume lacks
            // is now reported absent: no "not yet indexed" outlives the pass.
            try await downloads.pipeline.indexVolume("frus1919Parisv01")
            let indexed = try await downloads.engine.match(input: parser.parse(link))
            #expect(indexed.map(\.documentId) == ["d12"], "\(indexed.map(\.confidenceLabel))")
            #expect(indexed.first?.volumeId == "frus1919Parisv01")
            #expect(indexed.first?.matchStrategy == .exactDocumentNumber)
            #expect(indexed.first?.confidenceLabel == ConfidenceLabels.exactMatch)
            #expect(indexed.first?.awaitingIndex == false)
            #expect(await downloads.resolver.resolve(line: link)
                    == .resolved(volumeId: "frus1919Parisv01", documentId: "d12", note: nil))
            let absentLink = "https://history.state.gov/historicaldocuments/frus1919Parisv01/d999"
            let missing = try await downloads.engine.match(input: parser.parse(absentLink))
            #expect(missing.map(\.confidenceLabel) == [ConfidenceLabels.linkVolumeOnly])
            #expect(missing.first?.awaitingIndex == false)
            let absent = await downloads.resolver.resolve(line: absentLink)
            #expect(absent == .unresolved(reason: ConfidenceLabels.linkVolumeOnly), "\(absent)")
        }
    }

    @Test("Citation Lookup's Paste, Structured Entry and Batch name a volume not yet indexed as such rather than finding nothing, and Add Documents says why a citation of it stays unresolved; a best guess on it says so in its note (#1522)")
    func citationOfAVolumeNotYetIndexed() async throws {
        try await withDownloads(onDiskOnly: sixtyOneVolumes) { downloads in
            let parser = CitationParser()
            // Paste: until #1522 no row at all — "No Matches Found".
            let pasted = "FRUS, 1961–1963, vol. V, doc. 84"
            let fields = CitationLookupFields().refreshed(forPaste: pasted, mode: .paste, parser: parser)
            expectNotYetIndexed(try await downloads.engine.match(
                input: fields.input(mode: .paste, pasteText: pasted, parser: parser)), "frus1961-63v05", pasted)
            // Structured Entry, by page.
            var structured = CitationLookupFields()
            structured.subseries = "1961-63"
            structured.volume = "XIV"
            structured.page = "50"
            expectNotYetIndexed(try await downloads.engine.match(
                input: structured.input(mode: .structured, pasteText: "", parser: parser)),
                                "frus1961-63v14", "Structured Entry, vol. XIV, p. 50")

            // Batch: until #1522 "No match".
            let entries = CitationBlockSplitter.split("1. \(pasted).")
            #expect(entries.count == 1)
            let collector = BatchRowCollector()
            await BatchCitationRunner.run(entries: entries, engine: downloads.engine, parser: parser) { row in
                collector.rows.append(row)
            }
            let rows = await collector.rows
            #expect(rows.map(\.outcome) == [.ambiguous(count: 1)])
            #expect(rows.first?.loneCandidateLabel == ConfidenceLabels.notYetIndexed,
                    "\(rows.first?.loneCandidateLabel ?? "nil")")

            // Add Documents: until #1522 "No match found in the local manifest or index".
            let line = await downloads.resolver.resolve(line: "FRUS, 1961–1963, vol. XIV, doc. 84")
            #expect(line == .unresolved(reason: ConfidenceLabels.notYetIndexed), "\(line)")

            // A volume that does not carry a cited field is a best guess, as an indexed one is. The
            // best guess takes the label, so the note says the volume is not yet indexed: no
            // button says it, as Download says a volume is not downloaded.
            let guess = try await downloads.engine.match(
                input: parser.parse("FRUS, 1961–1963, vol. V, pt. 2, doc. 84"))
            #expect(guess.map(\.volumeId) == ["frus1961-63v05"])
            #expect(guess.first?.awaitingIndex == true)
            #expect(guess.first?.matchStrategy == .manifestOnly,
                    "\(String(describing: guess.first?.matchStrategy))")
            #expect(guess.first?.confidenceLabel.contains("part 2") == true,
                    "\(guess.first?.confidenceLabel ?? "nil")")
            #expect(guess.first?.correctionNote?.components(separatedBy: "\n")
                        .contains(ConfidenceLabels.notYetIndexed) == true,
                    "\(guess.first?.correctionNote ?? "nil")")
            // Batch counts it as the best guess its label says it is (#1506 review round 1), where
            // the not-yet-indexed note above stays ambiguous.
            #expect(guess.first?.volumeIsBestGuess == true)
            let guessRows = BatchRowCollector()
            await BatchCitationRunner.run(entries: CitationBlockSplitter.split("1. FRUS, 1961–1963, vol. V, pt. 2, doc. 84."),
                                          engine: downloads.engine, parser: parser) { row in
                guessRows.rows.append(row)
            }
            #expect(await guessRows.rows.map(\.outcome) == [.bestGuess])

            // A document numbered past the volume's last: the index holds none of the volume yet,
            // so the volume's row stays (#1522 review round 1).
            let pastTheLast = "FRUS, 1961–1963, vol. V, doc. 999"
            expectNotYetIndexed(try await downloads.engine.match(input: parser.parse(pastTheLast)),
                                "frus1961-63v05", pastTheLast)

            // Volume V's pass finishes: the same lookup finds the document, exactly, and the one past
            // the last finds nothing, which the index can now say. (Until #1504 a nearest-document
            // row stood in for it on this fixture, which set the manifest's document count every
            // bundled row left at 0; the fallback and the count are gone.)
            try await downloads.pipeline.indexVolume("frus1961-63v05")
            let found = try await downloads.engine.match(
                input: fields.input(mode: .paste, pasteText: pasted, parser: parser))
            #expect(found.map(\.documentId) == ["d84"])
            #expect(found.first?.matchStrategy == .exactDocumentNumber)
            #expect(found.first?.awaitingIndex == false)
            let past = try await downloads.engine.match(input: parser.parse(pastTheLast))
            #expect(past.isEmpty, "\(past.map(\.confidenceLabel))")
        }
    }

    @Test("A citation naming nothing an index could find — the volume alone, a link to the whole volume, a microfiche supplement's page alone — is answered in a volume not yet indexed as in an indexed one, never told to look again (#1522 review round 1)")
    func citationNamingNothingTheIndexCouldFind() async throws {
        let volumeOnly = "FRUS, 1961–1963, vol. V"
        let wholeVolume = "https://history.state.gov/historicaldocuments/frus1919Parisv01"
        try await withDownloads(onDiskOnly: sixtyOneVolumes + parisVolume) { downloads in
            let parser = CitationParser()
            // Until review round 1 each read "downloaded but not yet indexed; look it up again once
            // it is", and once the volume was indexed the citation found nothing and the link read
            // `linkVolumeOnly` — the promised answer never came.
            for indexed in [false, true] {
                if indexed {
                    try await downloads.pipeline.indexVolume("frus1961-63v05")
                    try await downloads.pipeline.indexVolume("frus1919Parisv01")
                }
                let citation = try await downloads.engine.match(input: parser.parse(volumeOnly))
                #expect(citation.isEmpty, "indexed \(indexed): \(citation.map(\.confidenceLabel))")
                let link = try await downloads.engine.match(input: parser.parse(wholeVolume))
                #expect(link.map(\.confidenceLabel) == [ConfidenceLabels.linkVolumeOnly],
                        "indexed \(indexed): \(link.map(\.confidenceLabel))")
                #expect(link.first?.awaitingIndex == false, "indexed \(indexed)")
                #expect(link.first?.volumeId == "frus1919Parisv01", "indexed \(indexed)")
            }
        }
        // A microfiche supplement's page names no document (Strategy 2 skips it), indexed or not; its
        // document number does, and still gets the row until the volume is indexed.
        try await withDownloads(onDiskOnly: microficheSupplement) { downloads in
            let byPage = CitationInput(subseries: "1961-63", pageNumber: 1)
            let byNumber = CitationInput(subseries: "1961-63", documentNumber: "2")
            let page = try await downloads.engine.match(input: byPage)
            #expect(page.isEmpty, "\(page.map(\.confidenceLabel))")
            expectNotYetIndexed(try await downloads.engine.match(input: byNumber),
                                "frus1961-63v07-09mSupp", "the supplement's document 2")
            try await downloads.pipeline.indexVolume("frus1961-63v07-09mSupp")
            let pageIndexed = try await downloads.engine.match(input: byPage)
            #expect(pageIndexed.isEmpty, "\(pageIndexed.map(\.confidenceLabel))")
            #expect(try await downloads.engine.match(input: byNumber).map(\.documentId) == ["d2"])
        }
    }

    @Test("While indexVolume re-indexes a volume — its rows stored, the volume not yet marked completed — a lookup finds what it holds and reports nothing absent; once the pass completes it does, and a pass cut short by a failure leaves it not yet indexed (#1522, review round 1)")
    func unfinishedPassIsNotReportedAbsent() async throws {
        try await withDownloads(indexed: parisVolume, onDiskOnly: []) { downloads in
            let parser = CitationParser()
            let held = "https://history.state.gov/historicaldocuments/frus1919Parisv01/d12"
            let absent = "https://history.state.gov/historicaldocuments/frus1919Parisv01/d999"
            let unheld = "FRUS, 1919, vol. I, doc. 999"
            let cited = "FRUS, 1919, vol. I, doc. 12"
            // The control: a finished volume reports what it lacks.
            #expect(try await downloads.engine.match(input: parser.parse(absent)).map(\.confidenceLabel)
                    == [ConfidenceLabels.linkVolumeOnly])
            #expect(try await downloads.search.hasFinishedIndexing("frus1919Parisv01"))

            // The volume is re-indexed by the real pass, as a re-published volume is, and the
            // lookups run inside it: after it has stored the volume's rows and before it marks the
            // volume completed (`volumeStoredTestHook`). Review round 1: the mark was set by hand
            // until then, so no test saw `indexVolume` set it, or clear it only after the rows.
            let lookups = MidPassLookups()
            await downloads.pipeline.setVolumeStoredTestHook { [engine = downloads.engine, search = downloads.search] volumeId in
                await lookups.lookUp([held, absent, unheld, cited], storing: volumeId, engine: engine, search: search)
            }
            try await downloads.pipeline.indexVolume("frus1919Parisv01")
            await downloads.pipeline.setVolumeStoredTestHook(nil)
            let stored = await lookups.stored
            let errors = await lookups.errors
            #expect(stored == ["frus1919Parisv01"], "the lookups never ran inside the pass: \(stored)")
            #expect(errors.isEmpty, "\(errors)")
            let midPass = await lookups.matches["frus1919Parisv01"] ?? [:]
            #expect(await lookups.finished["frus1919Parisv01"] == false)
            // What the volume holds is found, exactly.
            #expect(midPass[held]?.map(\.documentId) == ["d12"])
            #expect(midPass[held]?.first?.matchStrategy == .exactDocumentNumber)
            #expect(midPass[cited]?.map(\.documentId) == ["d12"], "\(midPass[cited]?.map(\.confidenceLabel) ?? [])")
            // What it does not hold may be a row not written yet: not yet indexed, never absent.
            expectNotYetIndexed(midPass[absent] ?? [], "frus1919Parisv01", "mid-pass \(absent)")
            expectNotYetIndexed(midPass[unheld] ?? [], "frus1919Parisv01", "mid-pass \(unheld)")

            // The pass has completed: what the volume lacks is reported absent again.
            #expect(try await downloads.engine.match(input: parser.parse(absent)).map(\.confidenceLabel)
                    == [ConfidenceLabels.linkVolumeOnly])
            #expect(try await downloads.search.hasFinishedIndexing("frus1919Parisv01"))

            // A pass cut short: the volume no longer parses, so `indexVolume` throws after marking it
            // started and before storing anything. The last pass's rows stand, and the mark with them.
            try Data("<TEI><text>".utf8).write(
                to: downloads.volumesDirectory.appendingPathComponent("frus1919Parisv01.xml"))
            await #expect(throws: (any Error).self) {
                try await downloads.pipeline.indexVolume("frus1919Parisv01")
            }
            #expect(await downloads.tracker.interruptedVolumeIds() == ["frus1919Parisv01"])
            #expect(try await downloads.search.hasFinishedIndexing("frus1919Parisv01") == false)
            #expect(try await downloads.engine.match(input: parser.parse(held)).map(\.documentId) == ["d12"])
            expectNotYetIndexed(try await downloads.engine.match(input: parser.parse(absent)),
                                "frus1919Parisv01", "cut short, \(absent)")
        }
    }

    @Test("While indexAllVolumes re-indexes the library, each volume reads not yet indexed from its start until its rows are stored and it is marked completed, and none does after — as after Rebuild Index or build 48's date re-index (#1522 review round 1)")
    func reindexOfEveryVolumeMarksEachUntilItsRowsAreStored() async throws {
        let volumeFive = sixtyOneVolumes[0]
        try await withDownloads(indexed: parisVolume + [volumeFive], onDiskOnly: []) { downloads in
            let parser = CitationParser()
            let lines: [String: (held: String, absent: String)] = [
                "frus1919Parisv01": ("https://history.state.gov/historicaldocuments/frus1919Parisv01/d12",
                                     "https://history.state.gov/historicaldocuments/frus1919Parisv01/d999"),
                "frus1961-63v05": ("https://history.state.gov/historicaldocuments/frus1961-63v05/d84",
                                   "https://history.state.gov/historicaldocuments/frus1961-63v05/d999"),
            ]
            // A document numbered past Volume V's last (85): a finished volume finds nothing for it,
            // and one mid-pass gives the not-yet-indexed row, as for any document it does not yet
            // hold. (Until #1504 a nearest-document row stood in for it on this fixture, in both.)
            let pastTheLast = "FRUS, 1961–1963, vol. V, doc. 999"
            // The control: both volumes finished, each reports what it lacks.
            for (volumeId, line) in lines {
                #expect(try await downloads.engine.match(input: parser.parse(line.absent)).map(\.confidenceLabel)
                        == [ConfidenceLabels.linkVolumeOnly], "\(volumeId)")
            }
            #expect(try await downloads.engine.match(input: parser.parse(pastTheLast)).isEmpty)

            let lookups = MidPassLookups()
            let asked = lines.mapValues { [$0.held, $0.absent] }
            await downloads.pipeline.setVolumeStoredTestHook { [engine = downloads.engine, search = downloads.search] volumeId in
                let extra = volumeId == "frus1961-63v05" ? [pastTheLast] : []
                await lookups.lookUp((asked[volumeId] ?? []) + extra, storing: volumeId, engine: engine, search: search)
            }
            try await downloads.pipeline.indexAllVolumes()
            await downloads.pipeline.setVolumeStoredTestHook(nil)
            // Each volume once: the hook fired for every volume the pass stored.
            let stored = await lookups.stored
            let errors = await lookups.errors
            #expect(stored.sorted() == ["frus1919Parisv01", "frus1961-63v05"], "\(stored)")
            #expect(errors.isEmpty, "\(errors)")
            for (volumeId, line) in lines {
                let midPass = await lookups.matches[volumeId] ?? [:]
                #expect(await lookups.finished[volumeId] == false, "\(volumeId)")
                #expect(midPass[line.held]?.count == 1, "\(volumeId)")
                #expect(midPass[line.held]?.first?.matchStrategy == .exactDocumentNumber, "\(volumeId)")
                expectNotYetIndexed(midPass[line.absent] ?? [], volumeId, "mid-pass \(line.absent)")
            }
            expectNotYetIndexed(await lookups.matches["frus1961-63v05"]?[pastTheLast] ?? [],
                                "frus1961-63v05", "mid-pass \(pastTheLast)")

            // The pass has completed: no volume is left marked, and each reports what it lacks.
            let leftMarked = await downloads.tracker.interruptedVolumeIds()
            #expect(leftMarked.isEmpty, "\(leftMarked)")
            for (volumeId, line) in lines {
                #expect(try await downloads.search.hasFinishedIndexing(volumeId), "\(volumeId)")
                let after = try await downloads.engine.match(input: parser.parse(line.absent))
                #expect(after.map(\.confidenceLabel) == [ConfidenceLabels.linkVolumeOnly], "\(volumeId)")
                #expect(after.first?.awaitingIndex == false, "\(volumeId)")
            }
        }
    }

    @Test("Around a volume not yet indexed nothing else moves: a volume the manifest lacks is refused though its file is on disk, and a volume not downloaded is still offered for download (#1522)")
    func notYetIndexedLeavesTheOtherStatesAlone() async throws {
        try await withDownloads(onDiskOnly: parisVolume) { downloads in
            let parser = CitationParser()
            // On disk, never indexed, and not in the manifest: no row, and nothing added.
            try writeVolume("frus1999v99", [Doc(id: "d1", number: "1", pages: [1])],
                            to: downloads.volumesDirectory)
            let unknown = "https://history.state.gov/historicaldocuments/frus1999v99/d1"
            #expect(try await downloads.engine.match(input: parser.parse(unknown)).isEmpty)
            let refused = await downloads.resolver.resolve(line: unknown)
            if case .unresolved = refused {} else { Issue.record("\(unknown) must stay unresolved: \(refused)") }
        }
        // A volume in the manifest that is not on disk: the download row, and its document added by
        // the link's id, as before #1522.
        let entries = parisVolume.map(\.entry)
        try await withDownloads(indexed: [], onDiskOnly: []) { downloads in
            let manifest = await makeTestCatalogue(entries)
            let engine = CitationMatchingEngine(manifestStore: manifest, searchService: nil, pageRangeStore: nil,
                                                volumesDirectory: downloads.volumesDirectory)
            let parser = CitationParser()
            let link = "https://history.state.gov/historicaldocuments/frus1919Parisv01/d12"
            let offered = try await engine.match(input: parser.parse(link))
            #expect(offered.map(\.confidenceLabel) == [ConfidenceLabels.manifestOnly])
            #expect(offered.first?.requiresDownload == true)
            #expect(offered.first?.awaitingIndex == false)
            let resolver = CollectionCitationLineResolver(parse: { parser.parse($0) },
                                                          match: { try await engine.match(input: $0) })
            #expect(await resolver.resolve(line: link)
                    == .resolved(volumeId: "frus1919Parisv01", documentId: "d12", note: nil))
        }
    }

    #if !SWIFT_PACKAGE // AppState is the app's
    @MainActor
    @Test("The engine AppState builds reads the volumes directory and the index at each lookup: a volume on disk is not yet indexed until its pass finishes, a download that lands is no longer offered for download, and a volume whose file is gone is (#1522)")
    func appStateEngineFollowsTheDiskAndTheIndex() async throws {
        // Not `withTempDir`: its closure would carry this main-actor test's `AppState` off the
        // main actor.
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSCitationTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let (pipeline, store) = try await makeTestPipeline(dir: dir)
        let volDir = dir.appendingPathComponent("volumes")
        let appState = AppState()
        appState.databaseURL = dir.appendingPathComponent("test.sqlite")
        appState.volumesDirectory = volDir
        appState.manifestStore = ManifestStore(bundledEntries: (parisVolume + sixtyOneVolumes).map(\.entry))
        appState.searchService = SearchService(fts5Store: store, pipeline: pipeline)
        let parser = CitationParser()
        let paris = "https://history.state.gov/historicaldocuments/frus1919Parisv01/d12"
        let volumeFive = "https://history.state.gov/historicaldocuments/frus1961-63v05/d84"

        // Paris is on disk when the engine is built — as at boot, and as after a reindex or a
        // removal (`refreshReadOnlyStores`) — and Volume V is not yet.
        try writeVolume("frus1919Parisv01", parisVolume[0].docs, to: volDir)
        appState.refreshReadOnlyStores()
        let engine = try #require(appState.citationMatchingEngine)
        expectNotYetIndexed(try await engine.match(input: parser.parse(paris)), "frus1919Parisv01", paris)
        #expect(try await engine.match(input: parser.parse(volumeFive)).first?.requiresDownload == true)

        // Volume V's download lands. Nothing tells the engine, and it needs no telling. Until
        // #1522 it heard only when the pass finished, and offered a volume on disk for download.
        try writeVolume("frus1961-63v05", sixtyOneVolumes[0].docs, to: volDir)
        expectNotYetIndexed(try await engine.match(input: parser.parse(volumeFive)), "frus1961-63v05", volumeFive)

        // Both passes finish; the engine was never rebuilt, and both links resolve.
        try await pipeline.indexVolume("frus1919Parisv01")
        try await pipeline.indexVolume("frus1961-63v05")
        #expect(try await engine.match(input: parser.parse(paris)).map(\.documentId) == ["d12"])
        #expect(try await engine.match(input: parser.parse(volumeFive)).map(\.documentId) == ["d84"])

        // Erase Local Data deletes the files and empties the index, and rebuilds no engine: each
        // volume is offered for download again. Until #1522 Paris, on disk when the engine was
        // built, still counted as downloaded, and its link read "no document … was found in it".
        try FileManager.default.removeItem(at: volDir.appendingPathComponent("frus1919Parisv01.xml"))
        try FileManager.default.removeItem(at: volDir.appendingPathComponent("frus1961-63v05.xml"))
        try await pipeline.removeAllVolumesFromIndex()
        for link in [paris, volumeFive] {
            let erased = try await engine.match(input: parser.parse(link))
            #expect(erased.map(\.confidenceLabel) == [ConfidenceLabels.manifestOnly], "\(link)")
            #expect(erased.first?.requiresDownload == true, "\(link)")
            #expect(erased.first?.awaitingIndex == false, "\(link)")
        }
    }
    #endif

    #if !SWIFT_PACKAGE // reads the app's source
    @Test("Every citation engine the app builds reads the volumes directory at each lookup, never a list of volume ids taken when it is built (#1522)")
    func everyAppEngineReadsTheVolumesDirectory() throws {
        // Both of the app's source trees (#1604): the engine is the kit's, and code there that
        // built one over a list of ids would be the app's engine wherever the app called it.
        let repoRoot = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent()
        var sites: [String] = []
        var listed: [String] = []
        var scanned = 0
        for url in AppSourceTree.swiftFiles(in: repoRoot) {
            scanned += 1
            let source = try String(contentsOf: url, encoding: .utf8)
            var from = source.startIndex
            while let call = source.range(of: "CitationMatchingEngine(", range: from..<source.endIndex) {
                // The call's own arguments, matched by their parentheses — not a window of text.
                let parenthesis = source.index(before: call.upperBound)
                let arguments = try #require(WindowTargetingTests.balancedBlock(
                    in: source, from: parenthesis, open: "(", close: ")"),
                                             "unbalanced call in \(url.lastPathComponent)")
                let site = "\(url.lastPathComponent): \(arguments.prefix(160))"
                sites.append(site)
                if !arguments.contains("volumesDirectory:") || arguments.contains("downloadedVolumeIds:") {
                    listed.append(site)
                }
                from = arguments.endIndex
            }
        }
        // 508 on 2026-10-09: 459 of the app's and 49 of the kit's.
        #expect(scanned > 400, "read only \(scanned) Swift files")
        // Boot (FRUSExplorerApp) and `AppState.refreshReadOnlyStores`.
        #expect(sites.count == 2, "\(sites)")
        #expect(listed.isEmpty, "built over a list of ids: \(listed)")
    }
    #endif

    @Test("A document number the cited page contradicts is a best guess, and the document on that page follows it (#1474 review round 1)")
    func pageContradictingTheDocumentIsNotExact() async throws {
        try await withEngine(sixtyOneVolumes) { engine in
            // Volume XIV's d84 is printed on pages 199–200; page 50 is where d8 begins.
            let matches = try await engine.match(input: CitationInput(subseries: "1961-63", volumeNumber: "XIV",
                                                                      documentNumber: "84", pageNumber: 50))
            let first = try #require(matches.first)
            #expect(first.documentId == "d84")
            #expect(isBestGuess(first.matchStrategy), "\(first.matchStrategy)")
            #expect(first.confidenceLabel.contains("page 50"), "\(first.confidenceLabel)")
            #expect(first.confidenceLabel != ConfidenceLabels.exactMatch)
            #expect(first.correctionNote != nil)
            #expect(matches.contains { $0.documentId == "d8" && $0.matchStrategy == .pageRange })
            // The label shows the pages the check accepts — 199, the page d84 begins on, as well as
            // its one break, 200 — and not the break alone, "pages 200–200" (review round 2).
            #expect(first.confidenceLabel == ConfidenceLabels.bestGuess(
                ConfidenceLabels.pageOutside(page: 50, first: 199, last: 200)), "\(first.confidenceLabel)")
            #expect(first.confidenceLabel.contains("(199–200)"), "\(first.confidenceLabel)")

            // A page AFTER the document's last break is outside it too (review round 2: every miss
            // above was below the first break, so the upper bound went untested). d7 ends on page
            // 50; page 51 is d8's, which follows.
            let pastTheEnd = try await engine.match(input: CitationInput(subseries: "1961-63", volumeNumber: "XIV",
                                                                         documentNumber: "7", pageNumber: 51))
            #expect(pastTheEnd.first?.documentId == "d7")
            #expect(isBestGuess(pastTheEnd.first?.matchStrategy ?? .exactDocumentNumber),
                    "\(pastTheEnd.first?.matchStrategy as Any)")
            #expect(pastTheEnd.first?.confidenceLabel.contains("(48–50)") == true,
                    "\(pastTheEnd.first?.confidenceLabel ?? "nil")")
            #expect(pastTheEnd.contains { $0.documentId == "d8" && $0.matchStrategy == .pageRange })

            // A page the document is printed on keeps the exact match, alone.
            let agreeing = try await engine.match(input: CitationInput(subseries: "1961-63", volumeNumber: "XIV",
                                                                       documentNumber: "84", pageNumber: 200))
            #expect(agreeing.map(\.documentId) == ["d84"])
            #expect(agreeing.first?.matchStrategy == .exactDocumentNumber)

            // So does the page a document begins on part-way down, whose page break is the
            // previous document's: d8's first break is 51, and it starts on page 50 below d7.
            let startPage = try await engine.match(input: CitationInput(subseries: "1961-63", volumeNumber: "XIV",
                                                                        documentNumber: "8", pageNumber: 50))
            #expect(startPage.map(\.documentId) == ["d8"])
            #expect(startPage.first?.matchStrategy == .exactDocumentNumber)
        }
    }

    /// Volume V of 1961–63 with documents that carry no page break of their own, as a third of the
    /// corpus's documents do (#1474 review round 2). d17 sits between d16's break 40 and d18's 41,
    /// so it is printed on page 40. d19 follows a break the corpus writes BETWEEN documents — 43,
    /// after d18 closes and before d19 opens — which until #1503 the index recorded against no
    /// document: it is printed on 43, while the last break the index held before it was d18's 42.
    /// Since #1503 the index records the page each document begins on, so both are exact: d17 on
    /// 40, d19 on 43 alone. d20's heading comes before its own break, 44, so it begins on 43 too.
    private var noBreakVolume: [(entry: VolumeManifestEntry, docs: [Doc])] {
        [(entry("frus1961-63v05", "1961-63",
                "Foreign Relations of the United States, 1961–1963, Volume V,\n                    Soviet Union"),
          [Doc(id: "d16", number: "16", pages: [40]),
           Doc(id: "d17", number: "17", pages: []),
           Doc(id: "d18", number: "18", pages: [41, 42]),
           Doc(id: "d19", number: "19", pages: [], pagesBefore: [43]),
           Doc(id: "d20", number: "20", pages: [44])])]
    }

    @Test("A document with no page break of its own is checked against the cited page too (#1474 review round 2)")
    func documentWithNoPageBreakIsChecked() async throws {
        try await withEngine(noBreakVolume) { engine in
            func lookUp(_ document: Int, _ page: Int) async throws -> [CitationMatch] {
                try await engine.match(input: CitationInput(subseries: "1961-63", volumeNumber: "V",
                                                            documentNumber: String(document), pageNumber: page))
            }
            // The review's case: `vol. V, doc. 17, p. 500` was an exact match, because d17 has no
            // page break and so no page range, and no range meant no check.
            let wrongPage = try await lookUp(17, 500)
            #expect(wrongPage.first?.documentId == "d17")
            #expect(isBestGuess(wrongPage.first?.matchStrategy ?? .exactDocumentNumber),
                    "\(wrongPage.first?.matchStrategy as Any)")
            // One page between the breaks around it, so the label names that page.
            #expect(wrongPage.first?.confidenceLabel == ConfidenceLabels.bestGuess(
                ConfidenceLabels.pageOutside(page: 500, first: 40, last: 40)),
                    "\(wrongPage.first?.confidenceLabel ?? "nil")")
            #expect(wrongPage.first?.confidenceLabel.contains("(40)") == true)
            #expect(wrongPage.first?.correctionNote?.contains(ConfidenceLabels.pageOutsideNote) == true)

            // The page it is on keeps the exact match, alone.
            let rightPage = try await lookUp(17, 40)
            #expect(rightPage.map(\.documentId) == ["d17"])
            #expect(rightPage.first?.matchStrategy == .exactDocumentNumber)

            // d19 is printed on 43, a break between documents. "The last recorded break before it"
            // would say 42 and demote this correct citation; the page it begins on keeps it exact.
            let unrecordedBreak = try await lookUp(19, 43)
            #expect(unrecordedBreak.map(\.documentId) == ["d19"])
            #expect(unrecordedBreak.first?.matchStrategy == .exactDocumentNumber)

            // Page 44 is d20's: d19 is a best guess naming the one page it is on, and d20 follows by
            // page. Until #1503 the label read "(42–43)", a bound from d18's last break to the page
            // before d20's first, when d19 begins, and ends, on 43.
            let nextDocumentsPage = try await lookUp(19, 44)
            #expect(nextDocumentsPage.first?.documentId == "d19")
            #expect(isBestGuess(nextDocumentsPage.first?.matchStrategy ?? .exactDocumentNumber))
            #expect(nextDocumentsPage.first?.confidenceLabel == ConfidenceLabels.bestGuess(
                ConfidenceLabels.pageOutside(page: 44, first: 43, last: 43)),
                    "\(nextDocumentsPage.first?.confidenceLabel ?? "nil")")
            #expect(nextDocumentsPage.contains { $0.documentId == "d20" && $0.matchStrategy == .pageRange })

            // #1503: a page-only citation of page 43 is d19 AND d20, both beginning there; d19,
            // first in the volume, is listed first, and neither is vouched for.
            let pageOnly = try await engine.match(input: CitationInput(subseries: "1961-63", volumeNumber: "V",
                                                                       pageNumber: 43))
            #expect(pageOnly.map(\.documentId) == ["d19", "d20"])
            #expect(pageOnly.allSatisfy { $0.matchStrategy == .sharedPage(documents: 2) },
                    "\(pageOnly.map(\.matchStrategy))")
        }
    }

    // MARK: - The page a document begins on (#1503)

    /// Volume V of 1961–63, modelled on its d15–d21 (#1503), with each document's first page placed
    /// in one of the three ways the corpus places it:
    /// - **a break between documents**, just before the div, recorded against no document before
    ///   #1503 (in the 548 non-microfiche volumes, 98,648 arabic breaks sit outside every document
    ///   div: `rules_f.py`): d15, d16, d17 and d20 — d16 and d17 carry no break of their own;
    /// - **part-way down a page**, whose break is the previous document's: d18 begins on 48 below
    ///   d17, and d19 on 49 below d18, whose own first break is that 49 — the verifier's
    ///   frus1961-63v05 case;
    /// - **at the top of a page whose break it carries itself**, before its heading: d21. That
    ///   shape is the fixture's, not frus1961-63v05's: the real d21's heading, subject and
    ///   participants come before its `<pb n="55">`, so it begins part-way down page 54, below d20
    ///   (#1503 review round 1). The corpus prints the shape rarely: the old rule, which gave a
    ///   page to the document holding its break, gave a document its own start page for only 2 of
    ///   the printed volumes' documents at `550a8c5c5` (`tools/page-citations/rules_f.py`).
    ///
    /// d14 opens the fixture with no break before it, so only its own break, 38, places it — the
    /// case the page lookup falls back to its own breaks for. d15 holds a footnote of page
    /// references, which the index resolves to documents.
    private var startPageVolume: [(entry: VolumeManifestEntry, docs: [Doc])] {
        let references = "<note n=\"1\" xml:id=\"d15fn1\">See <ref target=\"#pg_49\">p. 49</ref>, "
            + "<ref target=\"#pg_48\">p. 48</ref>, <ref target=\"#pg_51\">p. 51</ref> and "
            + "<ref target=\"#pg_53\">p. 53</ref>.</note>"
        return [(entry("frus1961-63v05", "1961-63",
                       "Foreign Relations of the United States, 1961–1963, Volume V,\n                    Soviet Union"),
                 [Doc(id: "d14", number: "14", pages: [38]),
                  Doc(id: "d15", number: "15", pages: [40, 41, 42, 43, 44, 45, 46], pagesBefore: [39],
                      body: references),
                  Doc(id: "d16", number: "16", pages: [], pagesBefore: [47]),
                  Doc(id: "d17", number: "17", pages: [], pagesBefore: [48]),
                  Doc(id: "d18", number: "18", pages: [49]),
                  Doc(id: "d19", number: "19", pages: [50]),
                  Doc(id: "d20", number: "20", pages: [52, 53, 54], pagesBefore: [51]),
                  Doc(id: "d21", number: "21", pages: [56], pagesAtTop: [55])])]
    }

    /// A page-only citation of Volume V of 1961–63.
    private func lookUpPage(_ page: Int, _ engine: CitationMatchingEngine) async throws -> [CitationMatch] {
        try await engine.match(input: CitationInput(subseries: "1961-63", volumeNumber: "V", pageNumber: page))
    }

    @Test("A page-only citation finds the document that begins on the page: after a break between documents, part-way down a page, or at the top of one (#1503)")
    func pageCitationFindsTheDocumentThatBeginsThere() async throws {
        try await withIndex(startPageVolume) { engine, index in
            // Part-way down a page: d19 begins on 49, below the end of d18, whose own break is 49.
            // Before #1503 the page went to d18, the document still running when page 49 began.
            let midPage = try await lookUpPage(49, engine)
            #expect(midPage.map(\.documentId) == ["d19"])
            #expect(midPage.first?.matchStrategy == .pageRange)
            #expect(midPage.first?.confidenceLabel
                    == "Matched by page number — this document begins on page 49 (pages 49–50)",
                    "\(midPage.first?.confidenceLabel ?? "nil")")

            // After a break between documents, which the index recorded against no document, so
            // the page found nothing — d16 has no break of its own at all, and is printed on 47
            // alone.
            for (page, document) in [(47, "d16"), (51, "d20")] {
                let hits = try await lookUpPage(page, engine)
                #expect(hits.map(\.documentId) == [document], "p. \(page): \(hits.map(\.documentId))")
                #expect(hits.first?.matchStrategy == .pageRange, "p. \(page)")
            }
            #expect(try await lookUpPage(47, engine).first?.confidenceLabel
                    == "Matched by page number — this document begins on page 47 and ends on it")

            // At the top of a page whose break the document carries before its heading: it begins
            // on that break's page, not on the page d20 ends on.
            let topOfPage = try await lookUpPage(55, engine)
            #expect(topOfPage.map(\.documentId) == ["d21"])
            #expect(topOfPage.first?.confidenceLabel
                    == "Matched by page number — this document begins on page 55 (pages 55–56)",
                    "\(topOfPage.first?.confidenceLabel ?? "nil")")

            // The control: a page no document begins on is the document printed on it — the pages
            // it is printed on counted from the page it begins on, 51, not its first break, 52.
            let inside = try await lookUpPage(53, engine)
            #expect(inside.map(\.documentId) == ["d20"])
            #expect(inside.first?.confidenceLabel
                    == "Matched by page number — page 53 falls within this document (pages 51–54)",
                    "\(inside.first?.confidenceLabel ?? "nil")")

            // A document nothing precedes is placed by its own break alone, on one page here.
            let ownBreakOnly = try await lookUpPage(38, engine)
            #expect(ownBreakOnly.map(\.documentId) == ["d14"])
            #expect(ownBreakOnly.first?.confidenceLabel
                    == "Matched by page number — this document is printed on page 38",
                    "\(ownBreakOnly.first?.confidenceLabel ?? "nil")")

            // The reader's page links read the same store.
            #expect(try await index.pages.document(forPage: 49, inVolume: "frus1961-63v05") == "d19")
            #expect(try await index.pages.document(forPage: 51, inVolume: "frus1961-63v05") == "d20")
        }
    }

    @Test("When several documents begin on the cited page, the lookup offers every one and vouches for none — in Citation Lookup, Batch and Add Documents (#1503)")
    func sharedPageIsAmbiguous() async throws {
        try await withIndex(startPageVolume) { engine, _ in
            // d17 begins on 48 after the break before it, and d18 below it: its own first break is 49.
            let shared = try await lookUpPage(48, engine)
            #expect(shared.map(\.documentId) == ["d17", "d18"])
            for match in shared {
                #expect(match.matchStrategy != .pageRange, "\(match.documentId): \(match.matchStrategy)")
                #expect(match.matchStrategy != .exactDocumentNumber, "\(match.documentId)")
                #expect(match.confidenceLabel != ConfidenceLabels.exactMatch, "\(match.documentId)")
                #expect(match.confidenceLabel
                        == "Possible match — one of 2 documents that begin on page 48", "\(match.confidenceLabel)")
                #expect(match.correctionNote?.hasPrefix("A page alone cannot say") == true,
                        "\(match.correctionNote ?? "nil")")
            }
            #expect(BatchCitationOutcome.classify(matches: shared) == .ambiguous(count: 2))

            // In a volume the citation does not name, each is a best guess whose note keeps both
            // the count and what to do about it.
            let unnamed = try await engine.match(input: CitationInput(subseries: "1961-63", volumeNumber: "XX",
                                                                      pageNumber: 48))
            #expect(unnamed.map(\.documentId) == ["d17", "d18"])
            for match in unnamed {
                #expect(isBestGuess(match.matchStrategy), "\(match.matchStrategy)")
                #expect(match.correctionNote?.contains("one of 2 documents that begin on page 48") == true,
                        "\(match.correctionNote ?? "nil")")
                #expect(match.correctionNote?.contains("A page alone cannot say") == true,
                        "\(match.correctionNote ?? "nil")")
            }

            // Add Documents, over the real parser and engine: never bucketed "resolved".
            let parser = CitationParser()
            let resolver = CollectionCitationLineResolver(parse: { parser.parse($0) },
                                                          match: { try await engine.match(input: $0) })
            let outcome = await resolver.resolve(line: "FRUS, 1961–1963, vol. V, p. 48")
            if case .ambiguous(let volumeId, let documentId, _) = outcome {
                #expect(volumeId == "frus1961-63v05")
                #expect(documentId == "d17")
            } else {
                Issue.record("p. 48 in Add Documents should be ambiguous, got \(outcome)")
            }
            // The control: the page one document begins on resolves to it.
            #expect(await resolver.resolve(line: "FRUS, 1961–1963, vol. V, p. 49")
                    == .resolved(volumeId: "frus1961-63v05", documentId: "d19", note: nil))
        }
    }

    @Test("A page reference is stored against the document that begins on that page (#1503)")
    func pageReferenceIsStoredAgainstTheDocumentBeginningThere() async throws {
        try await withIndex(startPageVolume) { _, index in
            // d15's footnote cites pp. 49, 48, 51 and 53, in that order. Before #1503: d18 (running
            // when 49 began), `pg_48` and `pg_51` left unresolved (breaks between documents), d20.
            // Page 48 is where d17 and d18 both begin, and the first in the volume is stored.
            let targets = try crossReferenceTargets(from: "d15", in: "frus1961-63v05", databaseURL: index.databaseURL)
            #expect(targets == ["d19", "d17", "d20", "d20"])
        }
    }

    /// The `target_document_id` of every cross-reference `documentId` of `volumeId` makes, in the
    /// order the index stored them — read straight from the table the graph and analytics read.
    private func crossReferenceTargets(from documentId: String, in volumeId: String,
                                       databaseURL: URL) throws -> [String] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(databaseURL.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK,
              let handle = db else {
            sqlite3_close(db)
            throw NSError(domain: "CitationLookupIndexedTests", code: 1)
        }
        defer { sqlite3_close_v2(handle) }
        var stmt: OpaquePointer?
        let sql = """
            SELECT target_document_id FROM cross_references
            WHERE source_volume_id = ? AND source_document_id = ? ORDER BY rowid
            """
        guard sqlite3_prepare_v2(handle, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw NSError(domain: "CitationLookupIndexedTests", code: 2)
        }
        defer { sqlite3_finalize(stmt) }
        let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        sqlite3_bind_text(stmt, 1, volumeId, -1, transient)
        sqlite3_bind_text(stmt, 2, documentId, -1, transient)
        var targets: [String] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            targets.append(sqlite3_column_text(stmt, 0).map { String(cString: $0) } ?? "")
        }
        return targets
    }

    // MARK: - Which of several documents on a page a reference means (#1509)

    /// A footnote holding one page reference, in a paragraph of its own.
    private func footnote(_ id: String, _ text: String, page: Int) -> String {
        "<p>See the note.<note n=\"1\" xml:id=\"\(id)fn1\">"
            + text.replacingOccurrences(of: "{page}", with: "<ref target=\"#pg_\(page)\">\(page)</ref>")
            + "</note></p>"
    }

    /// `frus1888p1`'s pp. 682–684 as the volume prints them (#1509's type case): d495 (June 18,
    /// 1888) begins on 682 and runs onto 683; d496 (July 11) and d497 (August 17) both begin on 683,
    /// and d497 runs onto 684. Then three documents of one day each beginning on page 700 — e1
    /// (January 1, 1889), e2 (January 2), e3 (January 3) — and, from page 800 on, one citing document
    /// per cue, each with one footnote citing page 683 or 700. Under v62 every one of them stored the
    /// first document on its page.
    private var tieBreakVolume: [(entry: VolumeManifestEntry, docs: [Doc])] {
        let candidates = [
            Doc(id: "d495", number: "495", pages: [683], pagesBefore: [682], dated: "1888-06-18T00:00:00-05:00"),
            Doc(id: "d496", number: "496", pages: [], dated: "1888-07-11T00:00:00-05:00"),
            Doc(id: "d497", number: "497", pages: [684], dated: "1888-08-17T00:00:00-05:00"),
            Doc(id: "e1", number: "601", pages: [], pagesBefore: [700], dated: "1889-01-01T00:00:00-05:00"),
            Doc(id: "e2", number: "602", pages: [], dated: "1889-01-02T00:00:00-05:00"),
            Doc(id: "e3", number: "603", pages: [701], dated: "1889-01-03T00:00:00-05:00"),
        ]
        let notes: [(id: String, text: String, page: Int)] = [
            // frus1888p1 d230's footnote 1, word for word: the number and the day both name d497.
            ("c230", "Mr. Bayard to Count Arco Valley, August 17, 1888, with inclosures, printed as Doc. No. 497 <hi rend=\"italic\">post</hi>, page {page}.", 683),
            ("cNumber", "For inclosures see Doc. No. 497, <hi rend=\"italic\">post</hi>, p. {page}.", 683),
            ("cDay", "Count Arco Valley’s note of August 17, 1888, p. {page}.", 683),
            ("cAbbreviated", "Count Arco Valley’s note of Aug. 17, p. {page}.", 683),
            ("cNone", "See the memorandum by the Chief of the Division, p. {page}.", 683),
            // frus1934v01 d397's shape: "No. N" alone is a telegram's number, not a document's.
            ("cTelegram", "Telegram No. 497, July 11, 1 p.m., p. {page}.", 683),
            // A printed year that is not the document's names no document.
            ("cWrongYear", "Despatch of August 17, 1887, p. {page}.", 683),
            // Two numbers both on the page decide nothing; the day does.
            ("cTwoNumbers", "See Doc. No. 496 and Doc. No. 497, the latter of August 17, p. {page}.", 683),
            // Two days on the page, the first of the documents not among them: the first of the two.
            ("cTwoDays", "Telegrams of January 3 and January 2, p. {page}.", 700),
        ]
        let citing = notes.enumerated().map { index, note in
            Doc(id: note.id, number: "\(900 + index)", pages: [], pagesBefore: [800 + index],
                body: footnote(note.id, note.text, page: note.page))
        }
        return [(entry("frus1888p1", "1888", "Papers Relating to the Foreign Relations of the United States, 1888, Part I"),
                 candidates + citing)]
    }

    /// Where each citing document's one page reference must be stored, and what its link must open.
    private let tieBreakExpectations: [String: String] = [
        "c230": "d497", "cNumber": "d497", "cDay": "d497", "cAbbreviated": "d497", "cNone": "d496",
        "cTelegram": "d496", "cWrongYear": "d496", "cTwoNumbers": "d497", "cTwoDays": "e2",
    ]

    @Test("A page reference is stored against the document its footnote names, by number or by day, among several beginning on the page (#1509)",
          arguments: ["c230", "cNumber", "cDay", "cAbbreviated", "cNone", "cTelegram", "cWrongYear",
                      "cTwoNumbers", "cTwoDays"])
    func pageReferenceIsStoredAgainstTheDocumentItsFootnoteNames(_ citing: String) async throws {
        try await withIndex(tieBreakVolume) { _, index in
            let targets = try crossReferenceTargets(from: citing, in: "frus1888p1", databaseURL: index.databaseURL)
            #expect(targets == [tieBreakExpectations[citing]], "\(citing): \(targets)")
        }
    }

    #if !SWIFT_PACKAGE // FRUSURLSchemeHandler is the app's (WebKit)
    /// The reader's page link, driven the way a tap is: the citing document parsed, converted and
    /// serialized as the reader renders it, its page link's href dispatched through
    /// `FRUSURLSchemeHandler`, and what the handler hands back asked of `PageLink`, which the
    /// readers' `resolvePageReference` asks (#1766). It must open the document the index stored the
    /// edge against, from the store with the volume on the device, and from a page map built from
    /// the same index, as `ResolvedEdgeIndexGenerator` builds the bundled one, with it not.
    @Test("The reader's page link opens the document the stored edge names, for every cue, with its volume on the device or not (#1509, #1766)")
    func readersPageLinkOpensTheStoredDocument() async throws {
        try await withIndex(tieBreakVolume) { _, index in
            let url = index.volumesDirectory.appendingPathComponent("frus1888p1.xml")
            let map = try await pageMap(of: "frus1888p1", pages: [683, 700], from: index.pages)
            var checked = 0
            for (citing, expected) in tieBreakExpectations.sorted(by: { $0.key < $1.key }) {
                let ast = try #require(try await FRUSDocumentParser().parseDocument(documentId: citing, volumeURL: url))
                var converter = ASTToRenderNodeConverter()
                let html = FRUSRenderNodeHTMLSerializer().serialize(converter.convert(ast))
                let start = try #require(html.range(of: "href=\"frusexplorer://doc/"), "\(citing): no page link")
                let end = try #require(html[start.upperBound...].firstIndex(of: "\""))
                let href = "frusexplorer://doc/" + html[start.upperBound..<end]
                    .replacingOccurrences(of: "&amp;", with: "&")
                let link = try #require(URL(string: href))
                let tapped = await MainActor.run { () -> (String, String?, PageCitationHint?)? in
                    let handler = FRUSURLSchemeHandler()
                    var received: (String, String?, PageCitationHint?)?
                    handler.onCrossRefTap = { received = ($0, $1, $2) }
                    handler.dispatch(url: link)
                    return received
                }
                let tap = try #require(tapped, "\(citing): the link dispatched nothing")
                guard case .page(_, let page) = FRUSURLSchemeHandler.resolveCrossRefTarget(tap.0, volumeId: tap.1) else {
                    Issue.record("\(citing): \(tap.0) is not a page link"); continue
                }
                let onDevice = await PageLink.destination(page: page, volumeId: "frus1888p1", citing: tap.2,
                                                          onDevice: true, store: index.pages, map: { nil })
                let fromMap = await PageLink.destination(page: page, volumeId: "frus1888p1", citing: tap.2,
                                                         onDevice: false, store: nil, map: { map })
                let stored = try crossReferenceTargets(from: citing, in: "frus1888p1", databaseURL: index.databaseURL)
                let opened: PageLink = .document(volumeId: "frus1888p1", documentId: expected)
                #expect(onDevice == opened, "\(citing): the link opened \(String(describing: onDevice))")
                #expect(fromMap == opened, "\(citing): through the map the link opened \(String(describing: fromMap))")
                #expect(stored == [expected], "\(citing): the link and the stored edge disagree: \(stored)")
                checked += 1
            }
            #expect(checked == tieBreakExpectations.count)
            // A page the map does not list opens the volume, naming the page; with the volume on the
            // device, a page that names no document opens the volume's page in Browse, naming it (#2075,
            // L72), where from #1766 until L72 it opened nothing.
            #expect(await PageLink.destination(page: 800, volumeId: "frus1888p1", citing: nil, onDevice: false,
                                               store: nil, map: { map }) == .volume(volumeId: "frus1888p1", page: 800))
            #expect(await PageLink.destination(page: 5, volumeId: "frus1888p1", citing: nil, onDevice: true,
                                               store: index.pages, map: { map })
                    == .unopenedPage(volumeId: "frus1888p1", page: "5"))
            // On the device with no page index to answer — a volume downloaded and not yet indexed
            // reads the same — the map answers as for a volume not on the device.
            #expect(await PageLink.destination(page: 683, volumeId: "frus1888p1", citing: nil, onDevice: true,
                                               store: nil, map: { map }) == .document(volumeId: "frus1888p1", documentId: "d496"))
        }
    }

    /// `pages` of `volumeId` as the bundled page map lists them (#1766): each page's documents and
    /// claim as `store` answers them, and the printed number and day of every document on a page
    /// that names several, read through the reader's own query — what `ResolvedEdgeIndexGenerator`
    /// reads from its full index for `cited-page-map.json`.
    private func pageMap(of volumeId: String, pages: [Int], from store: PageRangeStore) async throws -> CitedPageMap {
        var listed: [(page: Int, claimants: PageSpanResolver.PageClaimants)] = []
        for page in pages {
            listed.append((page, try #require(try await store.documents(forPage: page, inVolume: volumeId),
                                              "p. \(page) names no document")))
        }
        let vocabulary = Set(listed.flatMap { $0.claimants.documents.map(\.documentId) }).sorted()
        func position(_ id: String) throws -> Int { try #require(vocabulary.firstIndex(of: id)) }
        let rows = try listed.map { entry in
            try [entry.page, CitedPageMap.claimCode(entry.claimants.claim)]
                + entry.claimants.documents.map { try position($0.documentId) }
        }
        let known = try await store.citedDocumentFacts(inVolume: volumeId)
        let several = Set(listed.filter { $0.claimants.isAmbiguous }.flatMap { $0.claimants.documents.map(\.documentId) })
        let facts = try several.sorted().compactMap { id -> CitedPageMap.Fact? in
            guard let fact = known[id] else { return nil }
            let day = fact.day.map { String(format: "%04d-%02d-%02d", $0.year ?? 0, $0.month, $0.day) } ?? ""
            return CitedPageMap.Fact(document: try position(id), printedNumber: fact.printedNumber ?? "", day: day)
        }
        return try CitedPageMap(schemaVersion: 1, generated: "2026-10-22", indexVersion: 71, volumes: [volumeId],
                                documents: [vocabulary], pages: [rows], facts: [facts])
    }
    #endif

    #if !SWIFT_PACKAGE // reads the app's source
    /// Each reader view hands a page link's footnote hint on at every step from the web view to
    /// `PageLink` (#1509 review round 1, #1766). `readersPageLinkOpensTheStoredDocument` drives the
    /// converter, the serializer, the scheme handler and `PageLink`, which asks the store or the
    /// bundled page map with the hint, but not the views' own closures, which no unit test can host,
    /// and a view that dropped the hint at any of its three steps would still build while its page
    /// links opened the first document on the page. Neither view's `handleCrossRefTap` nor
    /// `resolvePageReference` defaults its `citing`, so a call that leaves the argument out does not
    /// build; this reads each step's own call, by its balanced parentheses, for the forms that would:
    /// a closure that ignores or replaces the hint, a default put back, and a `PageLink` call without
    /// it. Until #1766 the third step was the view's own store call
    /// (`PageRangeStore.document(forPage:inVolume:citing:)`, which keeps its default for callers
    /// outside a footnote); both views now ask `PageLink.destination`, the one rule they share.
    @Test("Both reader views pass a page link's footnote hint from the web view to PageLink (#1509 review round 1, #1766)",
          arguments: ["DocumentView/DocumentView.swift", "App/MacDocumentView.swift"])
    func readerViewsPassTheHintThrough(_ path: String) throws {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().appendingPathComponent("FRUSExplorer").appendingPathComponent(path)
        let source = try String(contentsOf: url, encoding: .utf8)
        /// The argument list of every call of `function` inside `scope`.
        func calls(of function: String, in scope: Substring) throws -> [Substring] {
            var found: [Substring] = []
            var from = scope.startIndex
            while let call = source.range(of: function + "(", range: from..<scope.endIndex) {
                let arguments = try #require(WindowTargetingTests.balancedBlock(
                    in: source, from: source.index(before: call.upperBound), open: "(", close: ")"),
                                             "\(path): unbalanced call of \(function)")
                found.append(arguments)
                from = arguments.endIndex
            }
            return found
        }
        /// `function`'s parameter list and body.
        func declaration(of function: String) throws -> (parameters: Substring, body: Substring) {
            let name = try #require(source.range(of: "func \(function)("), "\(path): no \(function)")
            let parameters = try #require(WindowTargetingTests.balancedBlock(
                in: source, from: source.index(before: name.upperBound), open: "(", close: ")"))
            let body = try #require(WindowTargetingTests.balancedBlock(in: source, from: parameters.endIndex))
            return (parameters, body)
        }

        // 1. The web view's callback binds the hint and hands it to `handleCrossRefTap`.
        let tap = try #require(source.range(of: "onCrossRefTap: {"), "\(path): no onCrossRefTap closure")
        let closure = try #require(WindowTargetingTests.balancedBlock(in: source, from: tap.lowerBound))
        let header = closure.prefix { $0 != "\n" }.trimmingCharacters(in: .whitespaces)
        #expect(header.hasSuffix(", citing in"), "\(path): the callback does not bind the hint: \(header)")
        let handed = try calls(of: "handleCrossRefTap", in: closure)
        #expect(handed.count == 1 && handed.allSatisfy { $0.contains("citing: citing") },
                "\(path): the callback does not hand the hint on: \(handed)")

        // 2. `handleCrossRefTap` takes it with no default and hands it to `resolvePageReference`.
        let handler = try declaration(of: "handleCrossRefTap")
        #expect(handler.parameters.contains("citing: PageCitationHint?") && !handler.parameters.contains("="),
                "\(path): handleCrossRefTap(\(handler.parameters))")
        let resolved = try calls(of: "resolvePageReference", in: handler.body)
        #expect(resolved.count == 1 && resolved.allSatisfy { $0.contains("citing: citing") },
                "\(path): the page case does not hand the hint on: \(resolved)")

        // 3. `resolvePageReference` takes it with no default and asks `PageLink` with it, which asks
        //    the store and the map with it (`readersPageLinkOpensTheStoredDocument`). No other call
        //    in it asks the store.
        let resolver = try declaration(of: "resolvePageReference")
        #expect(resolver.parameters.contains("citing: PageCitationHint?") && !resolver.parameters.contains("="),
                "\(path): resolvePageReference(\(resolver.parameters))")
        let asked = try calls(of: "PageLink.destination", in: resolver.body)
        #expect(asked.count == 1 && asked.allSatisfy { $0.contains("citing: citing") },
                "\(path): PageLink is not asked with the hint: \(asked)")
        #expect(!resolver.body.contains("document(forPage:"), "\(path): resolvePageReference asks the store itself")
    }
    #endif

    // MARK: - Another pagination's breaks (#1511)

    /// `frus1871`'s shape: the President's message (d1) opens on `[19]` of its own pagination and
    /// carries `pg-seq1_20` and `pg-seq1_23`; d7 begins on the volume's page 21 and runs onto 22. A
    /// footnote in d9 cites the volume's page 22. Until #1511 the message's breaks read as the
    /// volume's pages 20–23, so page 22 named d1 beside d7, and d1 first.
    private var otherPaginationVolume: [(entry: VolumeManifestEntry, docs: [Doc])] {
        [(entry("frus1871", "1871", "Papers Relating to the Foreign Relations of the United States, 1871"),
          [Doc(id: "d1", number: "1", pages: [], rawBefore: "<pb n=\"[19]\" xml:id=\"pg-seq1_19\"/>",
               body: "<p>The message<pb n=\"20\" xml:id=\"pg-seq1_20\"/>continues<pb n=\"23\" xml:id=\"pg-seq1_23\"/>to its end.</p>"),
           Doc(id: "d7", number: "7", pages: [22], pagesBefore: [21]),
           Doc(id: "d9", number: "9", pages: [], pagesBefore: [30],
               body: footnote("d9", "See p. {page}.", page: 22))])]
    }

    @Test("A page of the volume's other pagination answers no page of the volume, and is still stored (#1511)")
    func anotherPaginationAnswersNoVolumePage() async throws {
        try await withIndex(otherPaginationVolume) { _, index in
            let page22 = try await index.pages.documents(forPage: 22, inVolume: "frus1871")
            #expect(page22?.documents.map(\.documentId) == ["d7"], "\(String(describing: page22))")
            #expect(try await index.pages.documents(forPage: 20, inVolume: "frus1871") == nil)
            #expect(try crossReferenceTargets(from: "d9", in: "frus1871", databaseURL: index.databaseURL) == ["d7"])
            #expect(try pageRows(of: "d1", in: "frus1871", databaseURL: index.databaseURL)
                    == ["unparseable:[19]", "other-pagination:20", "other-pagination:23"])
        }
    }

    /// `type:raw` for every `page_ranges` row of `documentId`, in stored order.
    private func pageRows(of documentId: String, in volumeId: String, databaseURL: URL) throws -> [String] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(databaseURL.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK,
              let handle = db else {
            sqlite3_close(db)
            throw NSError(domain: "CitationLookupIndexedTests", code: 3)
        }
        defer { sqlite3_close_v2(handle) }
        var stmt: OpaquePointer?
        let sql = """
            SELECT page_number_type, page_number_raw FROM page_ranges
            WHERE volume_id = ? AND document_id = ? ORDER BY rowid
            """
        guard sqlite3_prepare_v2(handle, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw NSError(domain: "CitationLookupIndexedTests", code: 4)
        }
        defer { sqlite3_finalize(stmt) }
        let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
        sqlite3_bind_text(stmt, 1, volumeId, -1, transient)
        sqlite3_bind_text(stmt, 2, documentId, -1, transient)
        var rows: [String] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            let type = sqlite3_column_text(stmt, 0).map { String(cString: $0) } ?? ""
            let raw = sqlite3_column_text(stmt, 1).map { String(cString: $0) } ?? ""
            rows.append("\(type):\(raw)")
        }
        return rows
    }

    // MARK: - Containers (#1510)

    /// A synthetic shape, both kinds of container in one tree, modelled on `frus1919Parisv13`'s comp3
    /// but not that volume's data. As in the volume, comp3 holds only its heading and its breaks
    /// `[56]` and 57 before ch9 (the Preamble) begins on 57, and 69 before ch10. Unlike it, ch10 here
    /// holds text of its own on 69 and, after it, the break 72 its subchapter begins on: the real
    /// ch10 (Part I, the Covenant) holds only its heading and is left out too, and the 69 before it
    /// goes to ch10subch1. The real narrowed container is ch12, whose own text is on 134 and whose
    /// trailing 135 goes to ch12subch1. `RealTEIPageCitationsV63Tests.parisv13Containers` checks both
    /// pages against the volume; `ContainerTests.proseContainerIsNarrowedToItsOwnText` holds ch12's
    /// shape on a fixture. No document anywhere.
    private let partOne = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>frus1919Parisv13</title></titleStmt>
          <publicationStmt><date>1947</date></publicationStmt>
          <sourceDesc><p>Test fixture</p></sourceDesc></fileDesc></teiHeader>
          <text><body>
            <pb n="[55]" xml:id="pg_55"/>
            <div type="compilation" xml:id="comp3">
              <head>I: The Treaty of Peace</head>
              <pb n="[56]" xml:id="pg_56"/>
              <pb n="57" xml:id="pg_57"/>
              <div subtype="editorial-note" type="chapter" xml:id="ch9"><head>Preamble</head>
                <p>The United States of America.</p><pb n="58" xml:id="pg_58"/><p>More treaty text.</p></div>
              <pb n="69" xml:id="pg_69"/>
              <div type="chapter" xml:id="ch10"><head>Part II</head><p>Notes to Part II.</p>
                <pb n="72" xml:id="pg_72"/>
                <div type="subchapter" xml:id="ch10subch1"><head>The Covenant</head><p>Article 1.</p>
                  <pb n="73" xml:id="pg_73"/><p>Article 2.</p></div>
              </div>
            </div>
          </body></text>
        </TEI>
        """

    @Test("A heading-only container is not indexed, a page names the section beginning on it, and a prose container answers only its own pages (#1510)")
    func containersAndTheirPages() async throws {
        try await withTempDir { dir in
            let (pipeline, _) = try await makeTestPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            try partOne.data(using: .utf8)!.write(to: volDir.appendingPathComponent("frus1919Parisv13.xml"))
            try await pipeline.indexVolume("frus1919Parisv13")
            let databaseURL = dir.appendingPathComponent("test.sqlite")
            let pages = try PageRangeStore(databaseURL: databaseURL)
            func answer(_ page: Int) async throws -> [String] {
                try await pages.documents(forPage: page, inVolume: "frus1919Parisv13")?.documents.map(\.documentId) ?? []
            }
            // Under v62 comp3 was indexed too, printed on 56–69 by its own breaks.
            #expect(try indexedDocumentIds(in: "frus1919Parisv13", databaseURL: databaseURL)
                    == ["ch10", "ch10subch1", "ch9"])
            // Under v62: comp3 alone on 56, 57 and 69, and comp3 beside ch9 on 58.
            #expect(try await answer(56) == ["ch9"])
            #expect(try await answer(57) == ["ch9"])
            #expect(try await answer(58) == ["ch9"])
            #expect(try await answer(69) == ["ch10"])
            // Under v62: ch10, whose own text ends before the break 72 it held.
            #expect(try await answer(72) == ["ch10subch1"])
            #expect(try await answer(73) == ["ch10subch1"])
        }
    }

    /// Every `document_cache` id of `volumeId`, sorted.
    private func indexedDocumentIds(in volumeId: String, databaseURL: URL) throws -> [String] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(databaseURL.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK,
              let handle = db else {
            sqlite3_close(db)
            throw NSError(domain: "CitationLookupIndexedTests", code: 5)
        }
        defer { sqlite3_close_v2(handle) }
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(handle, "SELECT document_id FROM document_cache WHERE volume_id = ? ORDER BY document_id",
                                 -1, &stmt, nil) == SQLITE_OK else {
            throw NSError(domain: "CitationLookupIndexedTests", code: 6)
        }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, volumeId, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
        var ids: [String] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            ids.append(sqlite3_column_text(stmt, 0).map { String(cString: $0) } ?? "")
        }
        return ids
    }

    /// Volume E–2 of 1969–76, numbering its pages per document as 14 of the 22 E-volumes and
    /// frus1981-88v16 do (#1503), in ONE of the two shapes they print: each document's facsimile
    /// page 1 breaks just before it, between documents, and its later pages break inside it. That
    /// is ve04's and ve05p1's commoner shape; ve10, ve14p1 and frus1981-88v16 put every page 1
    /// inside the div after the heading, and ve04, ve05p1, ve06, ve07, ve08, ve13 and ve15p1 mix
    /// the two (#1503 review round 1) — `mixedPerDocumentVolume` holds both, and a document with no
    /// break. Twelve documents, two more than a lookup lists.
    private var perDocumentVolume: [(entry: VolumeManifestEntry, docs: [Doc])] {
        [(entry("frus1969-76ve02", "1969-76",
                "Foreign Relations of the United States, 1969–1976, Volume\n                    E–2, Documents on Global Issues, 1969–1972"),
          (1...12).map { Doc(id: "d\($0)", number: "\($0)", pages: [2, 3], pagesBefore: [1], facsimile: true) })]
    }

    @Test("A volume that numbers its pages per document answers a page-only citation as ambiguous, listing ten of the documents printed on the page and naming how many there are (#1503)")
    func perDocumentPaginationIsAmbiguous() async throws {
        try await withEngine(perDocumentVolume) { engine in
            func lookUp(page: Int, document: Int? = nil) async throws -> [CitationMatch] {
                try await engine.match(input: CitationInput(subseries: "1969-76", volumeNumber: "E-2",
                                                            documentNumber: document.map(String.init), pageNumber: page))
            }
            // Page 1, which every document begins on, and page 2, which every document is printed on.
            for page in [1, 2] {
                let hits = try await lookUp(page: page)
                #expect(hits.map(\.documentId) == (1...10).map { "d\($0)" }, "p. \(page)")
                for match in hits {
                    #expect(match.matchStrategy != .pageRange, "p. \(page), \(match.documentId)")
                    #expect(match.confidenceLabel.contains("12 documents"), "\(match.confidenceLabel)")
                }
                // Batch counts every document on the page, not the ten listed.
                #expect(BatchCitationOutcome.classify(matches: hits) == .ambiguous(count: 12), "p. \(page)")
            }
            // In a volume the citation does not name each is a best guess, whose strategy no longer
            // says how many documents the page names — and Batch still counts every one (#1503
            // review round 1: it counted the ten listed).
            let unnamed = try await engine.match(input: CitationInput(subseries: "1969-76", volumeNumber: "E-9",
                                                                      pageNumber: 2))
            #expect(unnamed.count == 10)
            #expect(unnamed.allSatisfy { isBestGuess($0.matchStrategy) }, "\(unnamed.map(\.matchStrategy))")
            #expect(BatchCitationOutcome.classify(matches: unnamed) == .ambiguous(count: 12))
            // Add Documents' note gives one count, every document on the page — not "one of 12
            // documents … — top of 10 candidates" (#1503 review round 1).
            let resolver = CollectionCitationLineResolver(
                parse: { _ in CitationInput(subseries: "1969-76", volumeNumber: "E-2", pageNumber: 2) },
                match: { try await engine.match(input: $0) })
            if case .ambiguous(_, let documentId, let note) = await resolver.resolve(line: "FRUS, 1969–1976, vol. E–2, p. 2") {
                #expect(documentId == "d1")
                #expect(note == "Possible match — one of 12 documents printed on page 2", "\(note)")
            } else {
                Issue.record("p. 2 of a per-document volume should be ambiguous in Add Documents")
            }
            // The control: a document number names one document, and its page is checked.
            let named = try await lookUp(page: 3, document: 5)
            #expect(named.map(\.documentId) == ["d5"])
            #expect(named.first?.matchStrategy == .exactDocumentNumber)
            let wrongPage = try await lookUp(page: 9, document: 5)
            #expect(wrongPage.first?.documentId == "d5")
            #expect(isBestGuess(wrongPage.first?.matchStrategy ?? .exactDocumentNumber))
        }
    }

    @Test("A document a republication inserts is checked against the page it is printed on (#1503)")
    func insertedDocumentIsCheckedAgainstItsPage() async throws {
        let volume = entry("frus1961-63v06", "1961-63",
                           "Foreign Relations of the United States, 1961–1963, Volume\n                    VI, Kennedy-Khrushchev Exchanges")
        let first = [Doc(id: "d1", number: "1", pages: [11], pagesBefore: [10]),
                     Doc(id: "d3", number: "3", pages: [13], pagesBefore: [12])]
        // The republication inserts d2, with no break of its own, below d1 on page 11.
        let republished = [first[0], Doc(id: "d2", number: "2", pages: []), first[1]]
        try await withIndex([(volume, first)]) { engine, index in
            try writeVolume(volume.volumeId, republished, to: index.volumesDirectory)
            try await index.pipeline.indexVolume(volume.volumeId)
            func lookUp(document: Int?, page: Int) async throws -> [CitationMatch] {
                try await engine.match(input: CitationInput(subseries: "1961-63", volumeNumber: "VI",
                                                            documentNumber: document.map(String.init), pageNumber: page))
            }
            // Its page is checked: page 13 is d3's. Before #1503 the check read the order documents
            // entered the index, in which d2 comes last, found no break after it, and checked nothing.
            let wrongPage = try await lookUp(document: 2, page: 13)
            #expect(wrongPage.first?.documentId == "d2")
            #expect(isBestGuess(wrongPage.first?.matchStrategy ?? .exactDocumentNumber),
                    "\(wrongPage.first?.matchStrategy as Any)")
            #expect(wrongPage.first?.confidenceLabel.contains("(11)") == true,
                    "\(wrongPage.first?.confidenceLabel ?? "nil")")
            // The control: the page it is printed on.
            let rightPage = try await lookUp(document: 2, page: 11)
            #expect(rightPage.map(\.documentId) == ["d2"])
            #expect(rightPage.first?.matchStrategy == .exactDocumentNumber)
            // And a page-only citation of page 11 is d2, which begins there, not d1.
            #expect(try await lookUp(document: nil, page: 11).map(\.documentId) == ["d2"])
        }
    }

    @Test("A document that begins on a page printed without its number — [31] — is found by that page (#1503)")
    func unnumberedPageIsAPage() async throws {
        let volume = entry("frus1861", "1861",
                           "Papers Relating to Foreign Affairs, Accompanying the Annual Message of the President to the Second Session Thirty-seventh Congress")
        try await withEngine([(volume, [Doc(id: "d1", number: "1", pages: [30], pagesBefore: [29]),
                                        Doc(id: "d2", number: "2", pages: [32],
                                            rawBefore: "<pb n=\"[31]\" xml:id=\"pg_31\"/>")])]) { engine in
            let byPage = try await engine.match(input: CitationInput(subseries: "1861", pageNumber: 31))
            #expect(byPage.map(\.documentId) == ["d2"])
            #expect(byPage.first?.confidenceLabel.contains("begins on page 31") == true,
                    "\(byPage.first?.confidenceLabel ?? "nil")")
            // The control: its document number with that page is not a best guess, d2 being printed
            // on 31–32.
            let named = try await engine.match(input: CitationInput(subseries: "1861", documentNumber: "2",
                                                                    pageNumber: 31))
            #expect(named.first?.documentId == "d2")
            #expect(named.first?.matchStrategy == .superimposedDocumentNumber)
        }
    }

    // MARK: - What a page names, and what it does not (#1503 review round 1)

    /// `frus1905` pp. 236–239 as the volume prints them: d1 begins on 236 and runs to 238; the
    /// referral chapter `ch45`, a stub reading only "[Printed under Russia, p. 807.]" that the
    /// parser promotes to a quasi-document, begins at the foot of 238, below the end of d1, with no
    /// break of its own; d2 begins on 239 and cites p. 238 in a footnote. Five more documents
    /// follow, one to a page, as the volume's do.
    private var referralVolume: [(entry: VolumeManifestEntry, docs: [Doc])] {
        let referral = "<div subtype=\"referral\" type=\"chapter\" xml:id=\"ch45\">"
            + "<head>Peace negotiations between Russia and Japan</head><p rend=\"center\">[Printed under "
            + "Russia, <ref target=\"#pg_807\">p. 807</ref>.]</p></div>"
        let reference = "<note n=\"1\" xml:id=\"d2fn1\">See <ref target=\"#pg_238\">p. 238</ref>.</note>"
        return [(entry("frus1905", "1905",
                       "Papers Relating to the Foreign Relations of the United States, With the Annual Message of the President Transmitted to Congress December 5, 1905"),
                 [Doc(id: "d1", number: "1", pages: [237, 238], pagesBefore: [236]),
                  Doc(id: "d2", number: "2", pages: [], pagesBefore: [239], rawBefore: referral, body: reference)]
                 + (3...7).map { Doc(id: "d\($0)", number: "\($0)", pages: [], pagesBefore: [237 + $0]) })]
    }

    @Test("A referral stub the parser promotes begins on a page but names none: the page is the document printed there (#1503 review round 1)")
    func aReferralStubNamesNoPage() async throws {
        try await withIndex(referralVolume) { engine, index in
            // Before this round the stub, the one thing that BEGAN on 238, was the page's answer,
            // "this document begins on page 238 and ends on it".
            let hits = try await engine.match(input: CitationInput(subseries: "1905", pageNumber: 238))
            #expect(hits.map(\.documentId) == ["d1"])
            #expect(hits.first?.matchStrategy == .pageRange)
            #expect(hits.first?.confidenceLabel
                    == "Matched by page number — page 238 falls within this document (pages 236–238)",
                    "\(hits.first?.confidenceLabel ?? "nil")")
            // The reader's page link, and d2's footnote reference, go to d1 too.
            #expect(try await index.pages.document(forPage: 238, inVolume: "frus1905") == "d1")
            #expect(try crossReferenceTargets(from: "d2", in: "frus1905", databaseURL: index.databaseURL) == ["d1"])
        }
    }

    /// `frus1865p1` as it prints the President's message: under a pagination of its own, whose
    /// first break is `<pb n="[3]" xml:id="pg-seq-3"/>` — page 3 of the MESSAGE — ahead of the
    /// documents, whose own page 3, `pg_3`, is inside d2. The parser promotes the message, a
    /// `historical-document` section, to a quasi-document. d3–d5 follow, one to a page.
    private var messageVolume: [(entry: VolumeManifestEntry, docs: [Doc])] {
        let message = "<pb n=\"[3]\" xml:id=\"pg-seq-3\"/>"
            + "<div subtype=\"historical-document\" type=\"section\" xml:id=\"message\">"
            + "<head>Message of the President</head><p>Fellow-citizens of the Senate.</p>"
            + "<pb n=\"4\" xml:id=\"pg-seq-4\"/><p>The Union is restored.</p></div>"
        return [(entry("frus1865p1", "1865",
                       "Papers Relating to Foreign Affairs, Accompanying the Annual Message of the President to the First Session Thirty-ninth Congress, Part I"),
                 [Doc(id: "d1", number: "1", pages: [2], pagesBefore: [1], rawBefore: message),
                  Doc(id: "d2", number: "2", pages: [3])]
                 + (3...5).map { Doc(id: "d\($0)", number: "\($0)", pages: [], pagesBefore: [1 + $0]) })]
    }

    @Test("A section printed under a pagination of its own does not take the documents' page of the same number (#1503 review round 1)")
    func aSectionOfAnotherPaginationNamesNoPage() async throws {
        try await withIndex(messageVolume) { engine, index in
            // Page 3 is d2's, which begins on 2 and whose own break is pg_3. Before this round the
            // message, whose first break reads "[3]", began on it and was the page's answer.
            let hits = try await engine.match(input: CitationInput(subseries: "1865", pageNumber: 3))
            #expect(hits.map(\.documentId) == ["d2"])
            #expect(hits.first?.matchStrategy == .pageRange)
            #expect(try await index.pages.document(forPage: 3, inVolume: "frus1865p1") == "d2")
        }
    }

    /// `frus1871`'s d1, s1 here, begins on `<pb n="[19]" xml:id="pg-seq1_19"/>`, page 19 of its own
    /// pagination. The volume's `pg_19` is in a table row of its list of papers (`frus1871.xml`
    /// ~:17655), where no document begins, so its p. 19 now resolves to nothing; here d1 does.
    private var secondPaginationVolume: [(entry: VolumeManifestEntry, docs: [Doc])] {
        [(entry("frus1871", "1871",
                "Papers Relating to the Foreign Relations of the United States, Transmitted to Congress, With the Annual Message of the President, December 4, 1871"),
          [Doc(id: "s1", number: "1", pages: [20], rawBefore: "<pb n=\"[19]\" xml:id=\"pg-seq1_19\"/>"),
           Doc(id: "d1", number: "2", pages: [20], pagesBefore: [19])]
          + (2...4).map { Doc(id: "d\($0)", number: "\($0 + 1)", pages: [], pagesBefore: [19 + $0]) })]
    }

    @Test("A document that begins on another pagination's unnumbered page does not begin on the volume's page of that number (#1503 review round 1)")
    func aDocumentOfAnotherPaginationDoesNotBeginOnThePage() async throws {
        try await withEngine(secondPaginationVolume) { engine in
            // "[19]" is page 19 only when its break is the volume's own pg_19. Before this round s1
            // began on page 19 beside d1, and the page named both.
            let hits = try await engine.match(input: CitationInput(subseries: "1871", pageNumber: 19))
            #expect(hits.map(\.documentId) == ["d1"])
            #expect(hits.first?.matchStrategy == .pageRange)
        }
    }

    /// Volume E–4 of 1969–76 laid out each way the volumes that number their pages per document
    /// place their breaks. At `550a8c5c5`, page-1 breaks outside every document div against
    /// documents holding one of their own (`tools/page-citations/rules_f.py`, #1503 review round 1):
    /// ve10 0 and 657, ve14p1 0 and 113, `frus1981-88v16` 0 and 88; ve04 221 and 108, ve05p1 177 and
    /// 143, ve06 202 and 34, ve07 317 and 91, ve08 140 and 69, ve13 109 and 65, ve15p1 50 and 47.
    /// - d1: page 1 between documents, pages 2–3 inside;
    /// - d2: page 1 inside, after its heading, so the page in effect before it is d1's 3;
    /// - d3: no break of its own, as `frus1969-76ve05p1`'s d239 has none — the page in effect
    ///   before it is d2's 2;
    /// - d4: one page, its page 1 inside;
    /// - d5: pages 1–5 inside, after the one-page d4, so the page in effect before it is d4's 1;
    /// - d6: one page, its page 1 between documents and nothing inside;
    /// - d7: pages 1–7 inside, the only document with a page 6 or 7.
    private var mixedPerDocumentVolume: [(entry: VolumeManifestEntry, docs: [Doc])] {
        [(entry("frus1969-76ve04", "1969-76",
                "Foreign Relations of the United States, 1969–1976, Volume\n                    E–4, Documents on Iran and Iraq, 1969–1972"),
          [Doc(id: "d1", number: "1", pages: [2, 3], pagesBefore: [1], facsimile: true),
           Doc(id: "d2", number: "2", pages: [1, 2], facsimile: true),
           Doc(id: "d3", number: "3", pages: [], facsimile: true),
           Doc(id: "d4", number: "4", pages: [1], facsimile: true),
           Doc(id: "d5", number: "5", pages: [1, 2, 3, 4, 5], facsimile: true),
           Doc(id: "d6", number: "6", pages: [], pagesBefore: [1], facsimile: true),
           Doc(id: "d7", number: "7", pages: [1, 2, 3, 4, 5, 6, 7], facsimile: true)])]
    }

    @Test("In a volume that numbers its pages per document, a page-only citation lists every document printed on that page number, never one as a match, and a start from another document's numbering places nothing (#1503 review round 1)")
    func perDocumentPageListsEveryDocumentPrintedThere() async throws {
        try await withEngine(mixedPerDocumentVolume) { engine in
            func lookUp(page: Int, document: Int? = nil) async throws -> [CitationMatch] {
                try await engine.match(input: CitationInput(subseries: "1969-76", volumeNumber: "E-4",
                                                            documentNumber: document.map(String.init), pageNumber: page))
            }
            let note = "This volume numbers its pages afresh in every document"
            // Page 1: every document with a page 1, wherever its break sits. Before this round the
            // four that "began" on it — d1, d5, d6, d7 — hid d2 and d4.
            let one = try await lookUp(page: 1)
            #expect(one.map(\.documentId) == ["d1", "d2", "d4", "d5", "d6", "d7"])
            #expect(one.allSatisfy { $0.matchStrategy == .sharedPage(documents: 6) }, "\(one.map(\.matchStrategy))")
            #expect(one.first?.confidenceLabel == "Possible match — one of 6 documents printed on page 1",
                    "\(one.first?.confidenceLabel ?? "nil")")
            #expect(one.first?.correctionNote?.hasPrefix(note) == true, "\(one.first?.correctionNote ?? "nil")")
            // Page 2: the documents printed on it — not d3 alone, which has no page break of its own
            // and "began" on the page d2 was printed on when it opened. Before this round it was the
            // page's one answer, a match by page.
            let two = try await lookUp(page: 2)
            #expect(two.map(\.documentId) == ["d1", "d2", "d5", "d7"])
            #expect(two.allSatisfy { $0.matchStrategy == .sharedPage(documents: 4) }, "\(two.map(\.matchStrategy))")
            // Page 7: one document has a page 7, and it is still not a match — the page number alone
            // names no document here, so nothing vouches for it.
            let seven = try await lookUp(page: 7)
            #expect(seven.map(\.documentId) == ["d7"])
            #expect(seven.first?.matchStrategy == .sharedPage(documents: 1), "\(seven.first?.matchStrategy as Any)")
            #expect(seven.first?.confidenceLabel == "Possible match — page 7 is printed only in this document",
                    "\(seven.first?.confidenceLabel ?? "nil")")
            #expect(seven.first?.correctionNote?.hasPrefix(note) == true, "\(seven.first?.correctionNote ?? "nil")")
            #expect(BatchCitationOutcome.classify(matches: seven) == .ambiguous(count: 1))
            let resolver = CollectionCitationLineResolver(
                parse: { _ in CitationInput(subseries: "1969-76", volumeNumber: "E-4", pageNumber: 7) },
                match: { try await engine.match(input: $0) })
            if case .ambiguous(_, let documentId, _) = await resolver.resolve(line: "FRUS, 1969–1976, vol. E–4, p. 7") {
                #expect(documentId == "d7")
            } else {
                Issue.record("p. 7 of a per-document volume should be ambiguous in Add Documents")
            }
            // The page check: d3 has no page of its own, so a cited page is not checked against it.
            // Before this round it was placed on d2's page 2, and "doc. 3, p. 1" was a best guess.
            let d3 = try await lookUp(page: 1, document: 3)
            #expect(d3.map(\.documentId) == ["d3"])
            #expect(d3.first?.matchStrategy == .exactDocumentNumber, "\(d3.first?.matchStrategy as Any)")
            // The control: d6's page 1 is its own break, before its div, so d6 is printed on page 1
            // and a citation of its page 2 is a best guess.
            #expect(try await lookUp(page: 1, document: 6).first?.matchStrategy == .exactDocumentNumber)
            let d6 = try await lookUp(page: 2, document: 6)
            #expect(d6.first?.documentId == "d6")
            #expect(isBestGuess(d6.first?.matchStrategy ?? .exactDocumentNumber), "\(d6.first?.matchStrategy as Any)")
        }
    }

    /// `frus1948v04` as it prints d192 and d193: d192 begins on 268 and breaks to 269 and 270, then
    /// d193 carries a break numbered 269 — below 270, a break out of order, one of 20 such in the
    /// printed volumes of 1948–51. So page 269 is printed in both and neither begins on it. Three
    /// more documents follow, one to a page.
    private var outOfOrderVolume: [(entry: VolumeManifestEntry, docs: [Doc])] {
        [(entry("frus1948v04", "1948",
                "Foreign Relations of the United States, 1948, Eastern Europe; The Soviet Union, Volume IV"),
          [Doc(id: "d192", number: "192", pages: [269, 270], pagesBefore: [268]),
           Doc(id: "d193", number: "193", pages: [269])]
          + (194...196).map { Doc(id: "d\($0)", number: "\($0)", pages: [], pagesBefore: [77 + $0]) })]
    }

    @Test("Several documents printed on a page no document begins on are labelled as printed there, not as beginning there (#1503 review round 1)")
    func sharedPrintedPageIsLabelledPrinted() async throws {
        try await withEngine(outOfOrderVolume) { engine in
            let hits = try await engine.match(input: CitationInput(subseries: "1948", volumeNumber: "IV",
                                                                   pageNumber: 269))
            #expect(hits.map(\.documentId) == ["d192", "d193"])
            for match in hits {
                #expect(match.matchStrategy == .sharedPage(documents: 2), "\(match.matchStrategy)")
                #expect(match.confidenceLabel == "Possible match — one of 2 documents printed on page 269",
                        "\(match.confidenceLabel)")
            }
        }
    }

    @Test("A link's fallback checks the page too: a volume link beside a document number the cited page contradicts is a best guess (#1474 review round 2)")
    func linkFallbackChecksThePage() async throws {
        try await withEngine(sixtyOneVolumes) { engine in
            let parser = CitationParser()
            // Volume XIV's d84 is printed on pages 199–200; page 50 is where d8 begins. The link
            // names the volume, or a chapter, and the prose the document and the page.
            for link in ["https://history.state.gov/historicaldocuments/frus1961-63v14",
                         "https://history.state.gov/historicaldocuments/frus1961-63v14/ch3"] {
                let text = "FRUS, 1961–1963, vol. XIV, doc. 84, p. 50, \(link)"
                let matches = try await engine.match(input: parser.parse(text))
                #expect(matches.map(\.documentId) == ["d84", "d8"], "\(text)")
                #expect(isBestGuess(matches.first?.matchStrategy ?? .exactDocumentNumber),
                        "\(matches.first?.matchStrategy as Any)")
                #expect(matches.first?.confidenceLabel.contains("page 50") == true, "\(text)")
                #expect(matches.last?.matchStrategy == .pageRange, "\(text)")
            }
        }
    }

    @Test("A link's fallback checks the volume the prose names: vol. XIV beside a Volume V link is a best guess (#1474 review round 2)")
    func linkFallbackChecksTheProseVolume() async throws {
        try await withEngine(sixtyOneVolumes) { engine in
            let parser = CitationParser()
            // The link decides the volume — V — and the prose the document, 84; but the prose also
            // names Volume XIV, which V is not. Both volumes hold a document 84, so this is exactly
            // the citation whose writer may have meant the other one.
            let text = "FRUS, 1961–1963, vol. XIV, doc. 84, https://history.state.gov/historicaldocuments/frus1961-63v05"
            let fields = CitationLookupFields().refreshed(forPaste: text, mode: .paste, parser: parser)
            let matches = try await engine.match(input: fields.input(mode: .paste, pasteText: text, parser: parser))
            #expect(matches.map(\.volumeId) == ["frus1961-63v05"])
            #expect(matches.first?.documentId == "d84")
            #expect(isBestGuess(matches.first?.matchStrategy ?? .exactDocumentNumber),
                    "\(matches.first?.matchStrategy as Any)")
            #expect(matches.first?.confidenceLabel == ConfidenceLabels.bestGuess(
                ConfidenceLabels.unmetFields([ConfidenceLabels.cited(.volume("XIV"))])),
                    "\(matches.first?.confidenceLabel ?? "nil")")
            // The volume IS one the citation names — in its link — so the note says what happened
            // rather than "a volume the citation does not name".
            #expect(matches.first?.correctionNote == ConfidenceLabels.linkProseNote)

            // The same for a document the prose finds by page: vol. V's page beside a XIV link.
            let byPage = try await engine.match(input: parser.parse(
                "FRUS, 1961–1963, vol. V, p. 50, https://history.state.gov/historicaldocuments/frus1961-63v14"))
            #expect(byPage.map(\.documentId) == ["d8"])
            #expect(isBestGuess(byPage.first?.matchStrategy ?? .pageRange), "\(byPage.first?.matchStrategy as Any)")
            #expect(byPage.first?.confidenceLabel.contains("volume V") == true,
                    "\(byPage.first?.confidenceLabel ?? "nil")")

            // The control: prose that agrees with its link stays exact (`volumeLinkBesideProse`
            // pins the page case), and a link naming the document by its own id decides alone.
            let agreeing = try await engine.match(input: parser.parse(
                "FRUS, 1961–1963, vol. V, doc. 84, https://history.state.gov/historicaldocuments/frus1961-63v05"))
            #expect(agreeing.first?.matchStrategy == .exactDocumentNumber)
            let byId = try await engine.match(input: parser.parse(
                "FRUS, 1961–1963, vol. XIV, doc. 12, https://history.state.gov/historicaldocuments/frus1961-63v05/d84"))
            #expect(byId.map(\.documentId) == ["d84"])
            #expect(byId.first?.matchStrategy == .exactDocumentNumber)
        }
    }

    @Test("A footnote that opens with the document's date finds the document it cites as an exact match, beside a link or not (#1474 review round 3)")
    func datedFootnoteIsExact() async throws {
        try await withEngine(sixtyOneVolumes) { engine in
            let parser = CitationParser()
            let dated = "Memorandum of Conversation, Moscow, May 5, 1962, FRUS, 1961–1963, vol. V, doc. 84"
            // Read as the subseries 1962, both of these were Volume V's document 84 labelled
            // "Best guess — this volume does not match the cited subseries 1962", and the linked one
            // carried a note saying the citation's text named a different volume, which it does not.
            for text in [dated, dated + ", https://history.state.gov/historicaldocuments/frus1961-63v05"] {
                let fields = CitationLookupFields().refreshed(forPaste: text, mode: .paste, parser: parser)
                let matches = try await engine.match(input: fields.input(mode: .paste, pasteText: text, parser: parser))
                #expect(matches.map(\.volumeId) == ["frus1961-63v05"], "\(text)")
                #expect(matches.first?.documentId == "d84", "\(text)")
                #expect(matches.first?.matchStrategy == .exactDocumentNumber,
                        "\(text): \(matches.first?.matchStrategy as Any)")
                #expect(matches.first?.confidenceLabel == ConfidenceLabels.exactMatch,
                        "\(text): \(matches.first?.confidenceLabel ?? "nil")")
            }

            // The control: text beside the link that really names another subseries is still told so.
            let other = try await engine.match(input: parser.parse(
                "FRUS, 1964–1968, vol. V, doc. 84, https://history.state.gov/historicaldocuments/frus1961-63v05"))
            #expect(other.map(\.documentId) == ["d84"])
            #expect(other.first?.confidenceLabel == ConfidenceLabels.bestGuess(
                ConfidenceLabels.unmetFields([ConfidenceLabels.cited(.subseries("1964-68"))])),
                    "\(other.first?.confidenceLabel ?? "nil")")
            #expect(other.first?.correctionNote == ConfidenceLabels.linkProseNote)
        }
    }

    /// Volume X of 1952–54, whose title prints "Iran, 1951–1954": a year before its subseries, in
    /// which 149 of its document divs are dated — 122 historical documents and 27 editorial notes
    /// (`frus:doc-dateTime-min`, corpus `550a8c5c5`; #1474 review rounds 4 and 5). A pre-1955
    /// volume, so a document found by its number is labelled as one whose number was assigned
    /// digitally.
    private var iranVolume: (entry: VolumeManifestEntry, docs: [Doc]) {
        (entry("frus1952-54v10", "1952-54",
               "Foreign Relations of the United States, 1952–1954, Iran,\n                    1951–1954, Volume X"),
         [Doc(id: "d5", number: "5", pages: [10])])
    }

    /// The volumes #1474 review round 5 cites beside links, titled as the manifest titles them:
    /// Volume V of 1961–63, whose document 1 is a National Intelligence Estimate dated December 1,
    /// 1960; `sixtyOneVolumes`' Volume XIV; Volume XXIII of 1964–68, Congo, whose title prints
    /// 1960–1968; Volume I of Japan, 1931–1941; and the Iran volume.
    private var linkedVolumes: [(entry: VolumeManifestEntry, docs: [Doc])] {
        [
            (entry("frus1961-63v05", "1961-63",
                   "Foreign Relations of the United States, 1961–1963, Volume V,\n                    Soviet Union"),
             [Doc(id: "d1", number: "1", pages: [1]), Doc(id: "d84", number: "84", pages: [181])]),
            sixtyOneVolumes[1],
            (entry("frus1964-68v23", "1964-68",
                   "Foreign Relations of the United States, 1964–1968, Volume\n                    XXIII, Congo, 1960–1968"),
             [Doc(id: "d5", number: "5", pages: [7])]),
            (entry("frus1931-41v01", "1931-41",
                   "Papers Relating to the Foreign Relations of the United\n                    States, Japan, 1931–1941, Volume I"),
             [Doc(id: "d12", number: "12", pages: [40])]),
            iranVolume,
        ]
    }

    @Test("Beside a link, the text's year is checked against the link's volume only when it follows the series' name: a dated note naming the series only in its link is an exact match, and FRUS with another subseries is a best guess (#1474 review rounds 4 and 5)")
    func linkProseYearIsCheckedOnlyAfterTheSeriesName() async throws {
        try await withEngine(linkedVolumes) { engine in
            let parser = CitationParser()
            let v05 = "https://history.state.gov/historicaldocuments/frus1961-63v05"
            // The link is the note's only "frus", so its text reads its first year: the document's
            // date, which names no volume and is not checked. The fourth row names the series with
            // no year after it. The third gives a range too, which it reads before the date since
            // #1507, and which Volume V carries. Round 3 made all four "Best guess — this volume
            // does not match the cited subseries …" under a note saying the text named a different
            // volume; round 4, which met a year inside the years the volume covers, still did so
            // to the two dated 1960 — Volume V's document 1 is dated December 1, 1960, before its
            // 1961–63.
            let exact: [(text: String, document: String)] = [
                ("National Intelligence Estimate, December 1, 1960, vol. V, doc. 1, \(v05)", "d1"),
                ("Memorandum of Conversation, Moscow, May 5, 1962, vol. V, doc. 84, \(v05)", "d84"),
                ("Memorandum of Conversation, Moscow, May 5, 1962, 1961–1963, vol. V, doc. 84, \(v05)", "d84"),
                ("National Intelligence Estimate, December 1, 1960, FRUS, vol. V, doc. 1, \(v05)", "d1"),
            ]
            for row in exact {
                let fields = CitationLookupFields().refreshed(forPaste: row.text, mode: .paste, parser: parser)
                let matches = try await engine.match(input: fields.input(mode: .paste, pasteText: row.text,
                                                                         parser: parser))
                #expect(matches.map(\.documentId) == [row.document], "\(row.text)")
                #expect(matches.first?.volumeId == "frus1961-63v05", "\(row.text)")
                #expect(matches.first?.matchStrategy == .exactDocumentNumber,
                        "\(row.text): \(matches.first?.matchStrategy as Any)")
                #expect(matches.first?.confidenceLabel == ConfidenceLabels.exactMatch,
                        "\(row.text): \(matches.first?.confidenceLabel ?? "nil")")
                #expect(matches.first?.correctionNote == nil, "\(row.text)")
            }

            // A document the text finds by page is held to the same rule.
            let byPage = try await engine.match(input: parser.parse(
                "Memorandum, Berlin, May 5, 1962, vol. XIV, p. 50, https://history.state.gov/historicaldocuments/frus1961-63v14"))
            #expect(byPage.map(\.documentId) == ["d8"])
            #expect(byPage.first?.matchStrategy == .pageRange, "\(byPage.first?.matchStrategy as Any)")

            // The Iran volume's 1951, a year before its subseries that its documents carry: a plain
            // match, with no warning — labelled "Match — document number assigned digitally"
            // (`.superimposedDocumentNumber`), as a pre-1955 volume's document found by number
            // always is, where this comment said "exact" until #1507 — because the text reads
            // 1951 as its first year, a date; not, as round 4 had it, because the title's span
            // covers it.
            let iran = try await engine.match(input: parser.parse(
                "Telegram, Tehran, August 19, 1951, vol. X, doc. 5, https://history.state.gov/historicaldocuments/frus1952-54v10"))
            #expect(iran.map(\.documentId) == ["d5"])
            #expect(iran.first?.matchStrategy == .superimposedDocumentNumber, "\(iran.first?.matchStrategy as Any)")
            #expect(iran.first?.correctionNote == nil)

            // A year after the series' name names a volume of the series, and is checked strictly,
            // as round 3 checked it. `FRUS, 1961–1963, vol. XXIII` is Southeast Asia, not the Congo
            // volume of 1964–68 the link names, though that volume's title prints 1960–1968; and
            // `FRUS, 1933, vol. I` is 1933's General volume, not Volume I of Japan, 1931–1941.
            // Round 4 made both exact matches, because each year falls inside the linked volume's.
            // The Japan volume is pre-1955, so its best guess keeps how its document was found,
            // after the note.
            let digitally = ConfidenceLabels.linkProseNote + "\n" + ConfidenceLabels.superimposedDocumentNumber
            let bestGuesses: [(text: String, document: String, cited: String, note: String)] = [
                ("FRUS, 1961–1963, vol. XXIII, doc. 5, https://history.state.gov/historicaldocuments/frus1964-68v23",
                 "d5", "1961-63", ConfidenceLabels.linkProseNote),
                ("FRUS, 1933, vol. I, doc. 12, https://history.state.gov/historicaldocuments/frus1931-41v01",
                 "d12", "1933", digitally),
                ("FRUS, 1964–1968, vol. V, doc. 84, \(v05)", "d84", "1964-68", ConfidenceLabels.linkProseNote),
            ]
            for row in bestGuesses {
                let matches = try await engine.match(input: parser.parse(row.text))
                #expect(matches.map(\.documentId) == [row.document], "\(row.text)")
                #expect(matches.first?.confidenceLabel == ConfidenceLabels.bestGuess(
                    ConfidenceLabels.unmetFields([ConfidenceLabels.cited(.subseries(row.cited))])),
                        "\(row.text): \(matches.first?.confidenceLabel ?? "nil")")
                #expect(matches.first?.correctionNote == row.note,
                        "\(row.text): \(matches.first?.correctionNote ?? "nil")")
            }

            // Batch shows the note dated 1960 as resolved, and the Southeast Asia citation as the
            // best guess it is.
            let entries = CitationBlockSplitter.split(
                "1. National Intelligence Estimate, December 1, 1960, vol. V, doc. 1, \(v05)\n"
                    + "2. FRUS, 1961–1963, vol. XXIII, doc. 5, https://history.state.gov/historicaldocuments/frus1964-68v23")
            #expect(entries.count == 2)
            let collector = BatchRowCollector()
            await BatchCitationRunner.run(entries: entries, engine: engine, parser: parser) { row in
                collector.rows.append(row)
            }
            let rows = await collector.rows
            #expect(rows.count == 2)
            #expect(rows.first?.outcome == .resolved, "\(rows.first?.outcome as Any)")
            // A best guess at a document is counted on its own since #1506 (owner decision D17).
            #expect(rows.last?.outcome == .bestGuess, "\(rows.last?.outcome as Any)")
        }
    }

    @Test("A range of years the text gives without naming the series is checked against a link's volume, and a date after the series' name is not; with no link, the range decides the volume (#1507)")
    func yearsWithoutTheSeriesName() async throws {
        try await withEngine(linkedVolumes) { engine in
            let parser = CitationParser()
            let v05 = "https://history.state.gov/historicaldocuments/frus1961-63v05"
            // Issue #1507's second shape: FRUS 1964–68 has a Volume V, and this text cites it, but
            // it was read as the note's first year and never checked — an exact match on the
            // linked Volume V of 1961–63.
            let range = try await engine.match(input: parser.parse("1964–68, vol. V, doc. 84, \(v05)"))
            #expect(range.map(\.documentId) == ["d84"])
            #expect(range.first?.confidenceLabel == ConfidenceLabels.bestGuess(
                ConfidenceLabels.unmetFields([ConfidenceLabels.cited(.subseries("1964-68"))])),
                    "\(range.first?.confidenceLabel ?? "nil")")
            #expect(range.first?.correctionNote == ConfidenceLabels.linkProseNote)
            // …and the range the linked volume does carry keeps the exact match.
            let carried = try await engine.match(input: parser.parse("1961–63, vol. V, doc. 84, \(v05)"))
            #expect(carried.map(\.documentId) == ["d84"])
            #expect(carried.first?.confidenceLabel == ConfidenceLabels.exactMatch,
                    "\(carried.first?.confidenceLabel ?? "nil")")

            // Its third shape: the year after "FRUS", or after a committee's "Foreign Relations",
            // is the note's date, behind a document number or a day. Each was checked as the
            // series' year and came back a best guess saying the text named a different volume.
            for text in ["FRUS, vol. V, doc. 84, Memorandum, May 5, 1962, \(v05)",
                         "Senate Committee on Foreign Relations, May 5, 1962, vol. V, doc. 84, \(v05)"] {
                let matches = try await engine.match(input: parser.parse(text))
                #expect(matches.map(\.documentId) == ["d84"], "\(text)")
                #expect(matches.first?.confidenceLabel == ConfidenceLabels.exactMatch,
                        "\(text): \(matches.first?.confidenceLabel ?? "nil")")
                #expect(matches.first?.correctionNote == nil, "\(text)")
            }

            // Its first shape, with no link: the note's date came first and was read as the
            // subseries 1962, so Volume V's document 84 came back "Best guess — … the cited
            // subseries 1962" under a note saying the citation did not name its volume.
            let dated = try await engine.match(input: parser.parse("Memorandum, May 5, 1962, 1961–1963, vol. V, doc. 84"))
            #expect(dated.map(\.volumeId) == ["frus1961-63v05"])
            #expect(dated.first?.documentId == "d84")
            #expect(dated.first?.confidenceLabel == ConfidenceLabels.exactMatch,
                    "\(dated.first?.confidenceLabel ?? "nil")")
            // With no range, the date is all the text gives, and the answer stays a best guess.
            let dateOnly = try await engine.match(input: parser.parse("Memorandum, May 5, 1962, vol. V, doc. 84"))
            #expect(dateOnly.first.map { isBestGuess($0.matchStrategy) } == true,
                    "\(dateOnly.first?.confidenceLabel ?? "nil")")
        }
    }

    /// A printed 1914–1918 World War supplement, titled as the manifest titles one. d2 has no page
    /// break of its own, between d1's 2 and d3's 3, so it is printed on page 2.
    private var worldWarSupplement: [(entry: VolumeManifestEntry, docs: [Doc])] {
        [(entry("frus1917Supp01v01", "1917",
                "Papers Relating to the Foreign Relations of the United States, 1917, Supplement 1, The World War"),
          [Doc(id: "d1", number: "1", pages: [1, 2]),
           Doc(id: "d2", number: "2", pages: []),
           Doc(id: "d3", number: "3", pages: [3, 4])])]
    }

    @Test("A printed World War supplement is looked up and checked by page, and a range never starts at page 0 (#1474 review round 3)")
    func worldWarSupplementIsCheckedByPage() async throws {
        try await withEngine(worldWarSupplement) { engine in
            // The page check: d3 is printed on pages 2–4, not 50. Before round 3 the word
            // "Supplement" in the title turned the check off, and this was a plain match.
            let wrongPage = try await engine.match(input: CitationInput(subseries: "1917", documentNumber: "3", pageNumber: 50))
            #expect(wrongPage.first?.documentId == "d3")
            #expect(isBestGuess(wrongPage.first?.matchStrategy ?? .superimposedDocumentNumber),
                    "\(wrongPage.first?.matchStrategy as Any)")
            #expect(wrongPage.first?.confidenceLabel.contains("(2–4)") == true,
                    "\(wrongPage.first?.confidenceLabel ?? "nil")")

            // d1's first break is page 1: no page comes before it, so the label reads 1–2, not 0–2.
            let firstDocument = try await engine.match(input: CitationInput(subseries: "1917", documentNumber: "1", pageNumber: 50))
            #expect(firstDocument.first?.confidenceLabel == ConfidenceLabels.bestGuess(
                ConfidenceLabels.pageOutside(page: 50, first: 1, last: 2)),
                    "\(firstDocument.first?.confidenceLabel ?? "nil")")
            #expect(firstDocument.first?.confidenceLabel.contains("(0–") == false)

            // The page strategy: a page-only citation finds the document printed there. Before
            // round 3 it found nothing in this volume.
            let byPage = try await engine.match(input: CitationInput(subseries: "1917", pageNumber: 4))
            #expect(byPage.map(\.documentId) == ["d3"])
            #expect(byPage.first?.matchStrategy == .pageRange)

            // The control: a page the document is on keeps its plain label. (A document number
            // assigned digitally does not stop the lookup, so the page's documents follow: d2 and
            // d3 both begin on page 2 — #1503; before it, d1, whose own break page 2 is, followed.
            // d2, already listed by its number, is not listed again — #1503 review round 1 — so
            // Batch counts the two documents there are, not three rows.)
            let agreeing = try await engine.match(input: CitationInput(subseries: "1917", documentNumber: "2", pageNumber: 2))
            #expect(agreeing.first?.documentId == "d2")
            #expect(agreeing.first?.matchStrategy == .superimposedDocumentNumber,
                    "\(agreeing.first?.matchStrategy as Any)")
            #expect(agreeing.dropFirst().map(\.documentId) == ["d3"])
            #expect(agreeing.last?.matchStrategy == .sharedPage(documents: 2), "\(agreeing.map(\.matchStrategy))")
            #expect(BatchCitationOutcome.classify(matches: agreeing) == .ambiguous(count: 2))
        }
    }

    /// A microfiche supplement whose title does not say so — `frus1961-63v07-09mSupp`'s does not —
    /// with facsimile pages restarting at 1 in every document.
    private var microficheSupplement: [(entry: VolumeManifestEntry, docs: [Doc])] {
        [(entry("frus1961-63v07-09mSupp", "1961-63",
                "Foreign Relations of the United States, 1961–1963, Volumes VII, VIII, IX, Arms Control; National Security Policy; Foreign Economic Policy"),
          [Doc(id: "d1", number: "1", pages: [1, 2], facsimile: true),
           Doc(id: "d2", number: "2", pages: [1], facsimile: true),
           Doc(id: "d3", number: "3", pages: [1, 2, 3], facsimile: true)])]
    }

    @Test("A microfiche supplement is neither looked up nor checked by page, though its title does not name the microfiche (#1474 review round 3)")
    func microficheSupplementIsNotCheckedByPage() async throws {
        try await withEngine(microficheSupplement) { engine in
            // d2's one facsimile page is page 1 of the document, not a page of a book: page 3 says
            // nothing about it. Before round 3 this was "page 3 is outside the pages this document
            // may be printed on (0–1)".
            let matches = try await engine.match(input: CitationInput(subseries: "1961-63", documentNumber: "2", pageNumber: 3))
            #expect(matches.map(\.documentId) == ["d2"])
            #expect(matches.first?.matchStrategy == .exactDocumentNumber, "\(matches.first?.matchStrategy as Any)")

            // Every document has a page 1, so a page-only citation names none of them. Before round 3
            // it returned whichever one the page table offered first, as a match by page.
            let byPage = try await engine.match(input: CitationInput(subseries: "1961-63", pageNumber: 1))
            #expect(byPage.isEmpty, "\(byPage.map(\.documentId))")
        }
    }

    @Test("A best guess does not stop the lookup: a later volume carrying every cited field still answers (#1474 review round 1)")
    func bestGuessDoesNotHideTheCitedVolume() async throws {
        try await withEngine(sixtyOneVolumes) { engine in
            // No volume's subseries is 1961-62, so the fallback keeps both. Volume XIV's title
            // prints "1961–1962", so it carries the cited year and Volume V does not — and V comes
            // first. Stopping at V's hit, whose strategy was exact before it was qualified, would
            // hide XIV's own document 84.
            let matches = try await engine.match(input: CitationInput(subseries: "1961-62", documentNumber: "84"))
            #expect(matches.map(\.volumeId) == ["frus1961-63v05", "frus1961-63v14"])
            #expect(isBestGuess(matches.first?.matchStrategy ?? .exactDocumentNumber))
            #expect(matches.last?.matchStrategy == .exactDocumentNumber)
            #expect(matches.last?.confidenceLabel == ConfidenceLabels.exactMatch)
        }
    }

    @Test("Batch triage shows a lone best guess as one, not as resolved (#1474 review round 1)")
    func batchRowShowsALoneBestGuess() async throws {
        try await withEngine(sixtyOneVolumes) { engine in
            let entries = CitationBlockSplitter.split(
                "1. FRUS, 1961–1963, vol. V, pt. 2, doc. 84.\n2. FRUS, 1961–1963, vol. V, doc. 84.")
            #expect(entries.count == 2)
            let collector = BatchRowCollector()
            await BatchCitationRunner.run(entries: entries, engine: engine, parser: CitationParser()) { row in
                collector.rows.append(row)
            }
            let rows = await collector.rows
            #expect(rows.count == 2)
            // Volume V has no part 2, so its document 84 is the one candidate and a best guess —
            // which Paste mode calls it, and which this row drew as a green "Resolved" — counted in
            // a bucket of its own since #1506 (owner decision D17), where it was counted ambiguous.
            #expect(rows.first?.outcome == .bestGuess)
            #expect(rows.first?.loneCandidateLabel?.contains("part 2") == true,
                    "\(rows.first?.loneCandidateLabel ?? "nil")")
            // The control: the cited volume's own document 84.
            #expect(rows.last?.outcome == .resolved)
            #expect(rows.last?.loneCandidateLabel == nil)
        }
    }

    /// #1474's own example with Volume V not downloaded — what most readers, who hold only some of
    /// the 553 volumes, get: the one row is the volume, offered for download, and the engine labels
    /// it a best guess because Volume V has no part 2. Until #1506 review round 1 Batch counted it
    /// as ambiguous, so the table drew "Best guess — this volume does not match the cited part 2"
    /// above a summary reading "1 ambiguous · 0 best guesses". The control is the same volume cited
    /// without the part: a plain download row, which stays ambiguous.
    @Test("Batch counts a lone volume row the engine labels a best guess as a best guess, and a plain download row as ambiguous (#1506 review round 1)")
    func batchCountsAVolumeBestGuessAsOne() async throws {
        let volumes = sixtyOneVolumes.map(\.entry)
        let manifest = await makeTestCatalogue(volumes)
        let engine = CitationMatchingEngine(manifestStore: manifest, searchService: nil, pageRangeStore: nil,
                                            downloadedVolumeIds: [])
        let entries = CitationBlockSplitter.split(
            "1. FRUS, 1961–1963, vol. V, pt. 2, doc. 84.\n2. FRUS, 1961–1963, vol. V, doc. 84.")
        #expect(entries.count == 2)
        let collector = BatchRowCollector()
        await BatchCitationRunner.run(entries: entries, engine: engine, parser: CitationParser()) { row in
            collector.rows.append(row)
        }
        let rows = await collector.rows
        #expect(rows.count == 2)
        let guess = try #require(rows.first?.primaryMatch)
        // The row the engine gives: the volume to download, under its best-guess label, keeping
        // `.manifestOnly` — it names no document to guess at.
        #expect(guess.volumeId == "frus1961-63v05" && guess.documentId.isEmpty && guess.requiresDownload)
        #expect(guess.matchStrategy == .manifestOnly, "\(guess.matchStrategy)")
        #expect(guess.volumeIsBestGuess && guess.isBestGuess)
        #expect(rows.first?.outcome == .bestGuess, "\(String(describing: rows.first?.outcome))")
        #expect(rows.first?.loneCandidateLabel?.hasPrefix("Best guess") == true,
                "\(rows.first?.loneCandidateLabel ?? "nil")")
        #expect(rows.first?.loneCandidateLabel?.contains("part 2") == true,
                "\(rows.first?.loneCandidateLabel ?? "nil")")
        // The control: Volume V carries every field this citation names.
        #expect(rows.last?.outcome == .ambiguous(count: 1), "\(String(describing: rows.last?.outcome))")
        #expect(rows.last?.primaryMatch?.isBestGuess == false)
        #expect(rows.last?.loneCandidateLabel == ConfidenceLabels.manifestOnly,
                "\(rows.last?.loneCandidateLabel ?? "nil")")
        #expect(BatchCitationOutcome.summary(of: rows.map(\.outcome), locale: Locale(identifier: "en_US"))
                == "2 citations · 0 resolved · 1 ambiguous · 1 best guess · 0 unresolved")
    }

    @Test("Batch triage forwards a pasted link, so its row resolves to the linked document (#1474)")
    func batchRowResolvesALink() async throws {
        try await withEngine(letterSuffixVolume) { engine in
            let entries = CitationBlockSplitter.split(
                FRUSCanonicalURL.string(volumeId: "frus1865p1", documentId: "d373a"))
            #expect(entries.count == 1)
            let collector = BatchRowCollector()
            await BatchCitationRunner.run(entries: entries, engine: engine, parser: CitationParser()) { row in
                collector.rows.append(row)
            }
            let rows = await collector.rows
            #expect(rows.count == 1)
            #expect(rows.first?.outcome == .resolved)
            #expect(rows.first?.primaryMatch?.volumeId == "frus1865p1")
            #expect(rows.first?.primaryMatch?.documentId == "d373a")
        }
    }

    // MARK: - Printed numbers that are not whole (#1977)

    /// The four kinds of printed number #1977 names, each under its volume's own row in the bundled
    /// manifest and numbered as its div's `@n` prints it — what the index stores and Cite cites.
    /// Measured over the index at version 76, 722 of the corpus's 314,646 numbered documents print a
    /// number that is not whole:
    /// - `frus1898`'s 1190a and 1190b, after its 1190: 82 documents in 22 volumes print a number and
    ///   a lower-case letter, and every one's number without the letter is another document of its
    ///   volume;
    /// - `frus1955-57v03mSupp`'s 550A, after its 550: the one capital letter;
    /// - `frus1981-88v05`'s appendices A to C, after its documents: 11 single letters in 3 volumes;
    /// - `frus1958-60v05mSupp`'s GT–5, GT–6 and BL–6: 628 numbers in 17 series, a capital prefix, an
    ///   en dash and a number, all in this microfiche supplement, where no document prints a plain
    ///   number.
    private func printedNumberVolumes(in catalogue: [VolumeManifestEntry]) throws
        -> [(entry: VolumeManifestEntry, docs: [Doc])] {
        func row(_ volumeId: String) throws -> VolumeManifestEntry {
            try #require(catalogue.first { $0.volumeId == volumeId }, "\(volumeId) is not in the bundled manifest")
        }
        return [
            (try row("frus1898"),
             [Doc(id: "d1189", number: "1189", pages: [1101]), Doc(id: "d1190", number: "1190", pages: [1102]),
              Doc(id: "d1190a", number: "1190a", pages: [1103]), Doc(id: "d1190b", number: "1190b", pages: [1104]),
              Doc(id: "d1191", number: "1191", pages: [1105])]),
            (try row("frus1955-57v03mSupp"),
             [Doc(id: "d550", number: "550", pages: []), Doc(id: "d550A", number: "550A", pages: [])]),
            (try row("frus1981-88v05"),
             [Doc(id: "d1", number: "1", pages: [3]), Doc(id: "appA", number: "A", pages: [1101]),
              Doc(id: "appB", number: "B", pages: [1102]), Doc(id: "appC", number: "C", pages: [1103])]),
            (try row("frus1958-60v05mSupp"),
             [Doc(id: "bl_d6", number: "BL–6", pages: []), Doc(id: "gt_d5", number: "GT–5", pages: []),
              Doc(id: "gt_d6", number: "GT–6", pages: [])]),
        ]
    }

    /// A lookup's rows as `volume/document — label`, for a failure message.
    private func described(_ matches: [CitationMatch]) -> String {
        matches.isEmpty ? "nothing"
            : matches.map { "\($0.volumeId)/\($0.documentId) — \($0.confidenceLabel)" }.joined(separator: "; ")
    }

    /// #1977's own case: Cite writes the printed number as printed, and until #1977 the parser read
    /// only its digits. So the citation of d1190b came back as d1190 and of d550A as d550 — the
    /// second labelled an exact match — and "Document C" and "Document GT–6" named no number at
    /// all, and found nothing. Each citation here is the app's own, made as Copy Citation makes it,
    /// from the index's row, and looked up against the whole bundled manifest with only these four
    /// volumes downloaded, as a reader's library is.
    @Test("The app's own citation of a document whose printed number is not whole finds that document: 1190b and 1190a, 550A, an appendix's C, a microfiche supplement's GT–6, in all three formats, marked and as Copy Citation copies it; and 1190 and 550 still find theirs (#1977)")
    func ownCitationOfAPrintedNumberFindsItsDocument() async throws {
        let catalogue = try testManifestEntries()
        let volumes = try printedNumberVolumes(in: catalogue)
        try await withIndex(volumes, catalogue: catalogue) { engine, index in
            let parser = CitationParser()
            let formatters: [any CitationFormatter] = [HistoryAtStateCitationFormatter(),
                                                      ChicagoCitationFormatter(), TurabianCitationFormatter()]
            let cited = [("frus1898", "d1190b"), ("frus1898", "d1190a"), ("frus1898", "d1190"),
                         ("frus1955-57v03mSupp", "d550A"), ("frus1955-57v03mSupp", "d550"),
                         ("frus1981-88v05", "appC"), ("frus1958-60v05mSupp", "gt_d6")]
            var citations = 0
            for (volumeId, documentId) in cited {
                let entry = try #require(volumes.first { $0.entry.volumeId == volumeId }?.entry)
                // The document as the index stores it, cited as Copy Citation cites it: its stored
                // number through `CitableDocumentNumber.resolve`.
                let stored = try #require(try await index.pipeline.document(forDocumentId: documentId,
                                                                            inVolume: volumeId))
                let document = FRUSDocumentMetadata(citing: stored, printedNumber: stored.documentNumber)
                for formatter in formatters {
                    let marked = formatter.format(document: document, volume: FRUSVolumeMetadata(entry))
                    for citation in [marked, CitationPlainText.plain(marked)] {
                        citations += 1
                        let matches = try await engine.match(input: parser.parse(citation))
                        #expect(matches.first?.volumeId == volumeId && matches.first?.documentId == documentId,
                                "\(citation) → \(described(matches))")
                        #expect(matches.first?.isBestGuess == false, "\(citation) → \(described(matches))")
                    }
                }
            }
            #expect(citations == 42)
        }
    }

    /// The same numbers as a reader may type them, where #1977's parse read only digits: a letter
    /// in the other case (the index stores `1190b` and `550A`), a hyphen for the en dash a supplement
    /// prints, Structured Entry's Document field, whose `Int` reading dropped every one of them, and
    /// Batch, whose rows the parser reads one by one.
    @Test("A printed number is read as a reader may type it: a letter in either case, a hyphen for the en dash, in Structured Entry's Document field and in Batch (#1977)")
    func typedPrintedNumbersFindTheirDocuments() async throws {
        let catalogue = try testManifestEntries()
        let volumes = try printedNumberVolumes(in: catalogue)
        try await withEngine(volumes, catalogue: catalogue) { engine in
            let parser = CitationParser()
            let pasted = [
                ("FRUS, 1898, Document 1190B", "frus1898", "d1190b"),
                ("FRUS, 1898, doc. 1190a", "frus1898", "d1190a"),
                ("FRUS, 1955–1957, vol. III, Microfiche Supplement, China, doc. 550a", "frus1955-57v03mSupp", "d550A"),
                ("FRUS, 1958–1960, vol. V, Microfiche Supplement, American Republics, Document GT-6",
                 "frus1958-60v05mSupp", "gt_d6"),
                ("FRUS, 1981–1988, vol. V, Document C", "frus1981-88v05", "appC"),
            ]
            for (text, volumeId, documentId) in pasted {
                let fields = CitationLookupFields().refreshed(forPaste: text, mode: .paste, parser: parser)
                let matches = try await engine.match(input: fields.input(mode: .paste, pasteText: text, parser: parser))
                #expect(matches.first?.volumeId == volumeId && matches.first?.documentId == documentId,
                        "\(text) → \(described(matches))")
            }

            // Structured Entry's Document field, typed.
            for (subseries, volume, document, volumeId, documentId) in [
                ("1898", "", "1190b", "frus1898", "d1190b"),
                ("1981-88", "V", "c", "frus1981-88v05", "appC"),
                ("1981-88", "V", "1", "frus1981-88v05", "d1"),
            ] {
                var fields = CitationLookupFields()
                fields.subseries = subseries
                fields.volume = volume
                fields.document = document
                let matches = try await engine.match(input: fields.input(mode: .structured, pasteText: "", parser: parser))
                #expect(matches.first?.volumeId == volumeId && matches.first?.documentId == documentId,
                        "Structured Entry \(subseries) \(volume) \(document) → \(described(matches))")
            }

            // Batch: each note's own number.
            let entries = CitationBlockSplitter.split("""
                1. FRUS, 1898, Document 1190b.
                2. FRUS, 1981–1988, vol. V, Document C.
                3. FRUS, 1958–1960, vol. V, Microfiche Supplement, American Republics, Document GT–6.
                """)
            #expect(entries.count == 3)
            let collector = BatchRowCollector()
            await BatchCitationRunner.run(entries: entries, engine: engine, parser: parser) { row in
                collector.rows.append(row)
            }
            let rows = await collector.rows
            #expect(rows.map { $0.primaryMatch.map { "\($0.volumeId)/\($0.documentId)" } ?? "-" }
                    == ["frus1898/d1190b", "frus1981-88v05/appC", "frus1958-60v05mSupp/gt_d6"])
            #expect(rows.map(\.outcome) == [.resolved, .resolved, .resolved])
        }
    }

    /// The fallback #1977 asks for: a number with a letter that the volume does not print is looked
    /// up by its digits. The document so found is not the one cited, so it is a best guess that names
    /// the number (the owner's choice, 2026-11-26), where the parse that read the digits alone called
    /// it a match. Nothing else falls back: a history.state.gov link to an id the volume lacks is
    /// answered with the volume (#1474 review round 1), and a prefix or a single letter the volume
    /// does not print finds nothing, though the volume prints a document 1.
    @Test("A number with a letter the volume does not print finds the document of its digits as a best guess that says so; a link to such an id, and a prefix or a single letter the volume does not print, find no other document (#1977)")
    func aLetterTheVolumeDoesNotPrintIsABestGuess() async throws {
        let catalogue = try testManifestEntries()
        let volumes = try printedNumberVolumes(in: catalogue)
        try await withEngine(volumes, catalogue: catalogue) { engine in
            let parser = CitationParser()
            let guess = try await engine.match(input: parser.parse("FRUS, 1898, Document 1190c"))
            #expect(guess.map(\.documentId) == ["d1190"], "\(described(guess))")
            #expect(guess.first?.isBestGuess == true, "\(described(guess))")
            #expect(guess.first?.confidenceLabel.contains("1190c") == true, "\(described(guess))")
            #expect(guess.first?.correctionNote != nil, "\(described(guess))")
            // The label names the number; the note says why, and keeps how the document was found.
            #expect(guess.first?.confidenceLabel
                    == ConfidenceLabels.bestGuess(ConfidenceLabels.numberNotPrinted("1190c")))
            #expect(guess.first?.correctionNote
                    == [ConfidenceLabels.numberNotPrintedNote, ConfidenceLabels.superimposedDocumentNumber]
                        .joined(separator: "\n"))

            // After 1955, where the digits' document would be an exact match.
            let later = try await engine.match(input: parser.parse(
                "FRUS, 1955–1957, vol. III, Microfiche Supplement, China, doc. 550b"))
            #expect(later.map(\.documentId) == ["d550"], "\(described(later))")
            #expect(later.first?.confidenceLabel
                    == ConfidenceLabels.bestGuess(ConfidenceLabels.numberNotPrinted("550b")), "\(described(later))")
            #expect(later.first?.correctionNote == ConfidenceLabels.numberNotPrintedNote)

            // Batch counts it as one.
            let collector = BatchRowCollector()
            await BatchCitationRunner.run(entries: CitationBlockSplitter.split("FRUS, 1898, Document 1190c."),
                                          engine: engine, parser: parser) { row in
                collector.rows.append(row)
            }
            let rows = await collector.rows
            #expect(rows.map(\.outcome) == [.bestGuess])

            // A link names its document by id: one the volume lacks is answered with the volume.
            let link = try await engine.match(input: parser.parse(
                FRUSCanonicalURL.string(volumeId: "frus1898", documentId: "d1190c")))
            #expect(link.map(\.documentId) == [""], "\(described(link))")
            #expect(link.first?.volumeId == "frus1898")

            // A prefix or a single letter the volume does not print finds nothing.
            var fields = CitationLookupFields()
            fields.subseries = "1981-88"
            fields.volume = "V"
            for document in ["GT–1", "D"] {
                fields.document = document
                let none = try await engine.match(input: fields.input(mode: .structured, pasteText: "", parser: parser))
                #expect(none.isEmpty, "Document \(document) → \(described(none))")
            }
        }
    }

    /// "Only when the token finds nothing", as #1977 puts it: before 1955 the lookup reads every
    /// candidate volume past a hit, so a fallback decided volume by volume would answer a number
    /// one volume prints with another volume's document of its digits, ranked above it.
    @Test("A number with a letter one volume prints is not answered from another by its digits: 1951's document 663a is Volume III, Part 1's alone, though Volume I prints a 663; a letter neither prints falls back in each (#1977)")
    func aPrintedLetterIsNotAnsweredFromAnotherVolume() async throws {
        let volumes: [(entry: VolumeManifestEntry, docs: [Doc])] = [
            (entry("frus1951v01", "1951",
                   "Foreign Relations of the United States, 1951, National Security Affairs; Foreign Economic Policy, Volume I"),
             [Doc(id: "d662", number: "662", pages: [1499]), Doc(id: "d663", number: "663", pages: [1500])]),
            (entry("frus1951v03p1", "1951",
                   "Foreign Relations of the United States, 1951, European Security and the German Question, Volume III, Part 1"),
             [Doc(id: "d663", number: "663", pages: [1200]), Doc(id: "d663a", number: "663a", pages: [1201])]),
        ]
        try await withEngine(volumes) { engine in
            let parser = CitationParser()
            var fields = CitationLookupFields()
            fields.subseries = "1951"
            fields.document = "663a"
            let printed = try await engine.match(input: fields.input(mode: .structured, pasteText: "", parser: parser))
            #expect(printed.map { "\($0.volumeId)/\($0.documentId)" } == ["frus1951v03p1/d663a"], "\(described(printed))")
            #expect(printed.first?.isBestGuess == false)

            fields.document = "663c"
            let fallback = try await engine.match(input: fields.input(mode: .structured, pasteText: "", parser: parser))
            #expect(fallback.map { "\($0.volumeId)/\($0.documentId)" } == ["frus1951v01/d663", "frus1951v03p1/d663"],
                    "\(described(fallback))")
            // Read before `#expect`, whose expansion of a rethrows call over a key path does not compile.
            let allBestGuesses = fallback.allSatisfy { $0.isBestGuess }
            #expect(allBestGuesses, "\(described(fallback))")
        }
    }

    /// The fallback's label says a volume prints no document with the number, which only an index
    /// that can say what the volume holds can say (#1522). A volume whose re-index was cut short
    /// keeps its last pass's rows and cannot say it: a number with a letter is answered there as
    /// not yet indexed, never with the document of its digits, and a number it holds is found.
    @Test("A volume whose index cannot yet say what it holds is not told it prints no document 1190c: the lookup reads not yet indexed there, and 1190b is still found (#1977, #1522)")
    func noFallbackWhereTheIndexCannotAnswer() async throws {
        let catalogue = try testManifestEntries()
        let volume = try #require(try printedNumberVolumes(in: catalogue).first { $0.entry.volumeId == "frus1898" })
        try await withDownloads(indexed: [volume], onDiskOnly: []) { downloads in
            let parser = CitationParser()
            let unprinted = "FRUS, 1898, Document 1190c"
            // The control: an index that answers for the volume falls back.
            let answered = try await downloads.engine.match(input: parser.parse(unprinted))
            #expect(answered.map(\.documentId) == ["d1190"], "\(described(answered))")
            #expect(answered.first?.isBestGuess == true, "\(described(answered))")

            // A re-index cut short: the volume no longer parses, so `indexVolume` throws after
            // marking it started and before storing anything, and the last pass's rows stand.
            try Data("<TEI><text>".utf8).write(
                to: downloads.volumesDirectory.appendingPathComponent("frus1898.xml"))
            await #expect(throws: (any Error).self) {
                try await downloads.pipeline.indexVolume("frus1898")
            }
            #expect(try await downloads.search.hasFinishedIndexing("frus1898") == false)
            expectNotYetIndexed(try await downloads.engine.match(input: parser.parse(unprinted)),
                                "frus1898", "cut short, \(unprinted)")
            let held = try await downloads.engine.match(input: parser.parse("FRUS, 1898, Document 1190b"))
            #expect(held.map(\.documentId) == ["d1190b"], "\(described(held))")
        }
    }

    /// Issues 2403 and 2407. A pasted block gave the error's own text beside the citation, "The operation couldn’t be completed.
    /// (FRUSCoreKit.IndexingError error 0.)", and Add Documents put "No match —" before it, which isn't so.
    @Test("A citation that the index couldn't answer for says that it wasn't looked up, in a block and in Add Documents")
    func aCitationThatWasNotLookedUp() async throws {
        try await withIndex(linkedVolumes) { engine, index in
            let parser = CitationParser(), cited = "FRUS, 1961–1963, vol. V, doc. 84"
            let resolver = CollectionCitationLineResolver(parse: { parser.parse($0) }, match: { try await engine.match(input: $0) })
            let before = await resolver.resolve(text: cited)
            #expect(before.map(\.outcome) == [.resolved(volumeId: "frus1961-63v05", documentId: "d84", note: nil)])
            #expect(before.map(\.wasLookedUp) == [true])

            try DamagedIndexFile.rows("DROP TABLE document_cache", in: index.databaseURL)
            // The first read after it can end as if nothing were there, and the next one fails.
            _ = await resolver.resolve(text: cited)
            let reason = "Not looked up: the app couldn’t read its index."
            let collector = BatchRowCollector()
            await BatchCitationRunner.run(entries: CitationBlockSplitter.split("1. \(cited)."), engine: engine, parser: parser) { row in
                collector.rows.append(row)
            }
            #expect(await collector.rows.map(\.outcome) == [.failed(reason: reason)])
            let after = await resolver.resolve(text: cited)
            #expect(after.map(\.outcome) == [.unresolved(reason: reason)])
            #expect(after.map(\.wasLookedUp) == [false], "the sheet puts “No match —” before the reason")
            #expect(await resolver.resolve(line: cited) == .unresolved(reason: reason))
            // A line with nothing to look for is answered without the index, and was.
            #expect(await resolver.resolve(text: "ibid.").map(\.wasLookedUp) == [true])
        }
    }
}

/// Collects batch rows on the main actor, where `BatchCitationRunner` delivers them.
@MainActor
private final class BatchRowCollector {
    /// The rows delivered so far, in delivery order.
    var rows: [BatchCitationRow] = []
}

/// Citation lookups a test makes from inside an indexing pass, through
/// `IndexingPipeline.setVolumeStoredTestHook(_:)`: after the pass has stored a volume's rows and
/// before it marks the volume completed (#1522 review round 1). Each is recorded under the volume
/// the pass had just stored, beside whether the index said then that it could answer for that
/// volume, so the test can assert what a reader saw at that moment of the real pass.
private actor MidPassLookups {
    /// Every volume the hook fired for, in the order the pass stored them.
    private(set) var stored: [String] = []
    /// The rows each lookup returned, by the volume just stored and then by the citation looked up.
    private(set) var matches: [String: [String: [CitationMatch]]] = [:]
    /// `SearchService.hasFinishedIndexing(_:)` for each volume just stored, asked in the hook.
    private(set) var finished: [String: Bool] = [:]
    /// Each lookup that threw, as text: the hook cannot throw, so the test reports these.
    private(set) var errors: [String] = []

    /// Looks up each of `lines` with `engine`, and asks `search` whether it can answer for
    /// `volumeId`, recording both under `volumeId`.
    func lookUp(_ lines: [String], storing volumeId: String,
                engine: CitationMatchingEngine, search: SearchService) async {
        stored.append(volumeId)
        let parser = CitationParser()
        do {
            finished[volumeId] = try await search.hasFinishedIndexing(volumeId)
            for line in lines {
                matches[volumeId, default: [:]][line] = try await engine.match(input: parser.parse(line))
            }
        } catch {
            errors.append("\(volumeId): \(error)")
        }
    }
}

