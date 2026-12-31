// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import Testing
import Foundation
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif
// The package builds SourceNoteKit as a module of its own; Xcode compiles it into the app.
#if canImport(SourceNoteKit)
import SourceNoteKit
#endif

// MARK: - TripPacketBuilderTests

/// Pins the documents → packet bridge (#830 T-2; two channels since Archive Visits Phase 1).
///
/// Drives a stub `TripPacketReferenceDataSource`, because that protocol IS the seam the
/// scope doc names ("both entry points feed the same aggregation") and a test that bypassed it
/// would prove nothing about the surfaces that will use it.
///
/// Version history:
///   1.0 — Session 2026-08-22: #830 T-2
///   2.0 — Archive Visits Phase 1: the stub grows the refs-channel query; the shared-key test
///          becomes the form-aware key tests (§2b — the packet's keys now deliberately diverge
///          from the Sources block's document-grain key); the A4 flag tests left with their
///          chapter
///   2.1 — #1392 review: a central-file designation is the file number alone
///   2.2 — Build 48: a drawn-from line names a file only when the note names one — the three
///          real frus1961-63v06 notes the lane-X1 probe found printing "— file Files." and
///          "— file 1961.", one test each, and one control per clause of the rule
///   2.3 — #1407 review, round 1: a drawn-from row carries its document's own day, and the crib
///          built from it prints no band for a year that misprints that day
///   2.4 — #1489: a central-file note's drawn-from line names the file after an era label, and
///          none for a withheld-pages remark, a volume number, a U.N. symbol or a URL
///   2.5 — #1514, #1515: an INR/IL note's line names its folder with the volume, and a
///          designation ending in `U.S.` keeps the abbreviation's stop; review round 1: a Department
///          series' group is placed nowhere, and one naming no holder still at College Park
///   2.6 — index version 69: a Subject-Numeric note whose class is now read keys on it and
///          prints the class key, and the note that still keys on its text is one whose
///          designation the grammar does not read
///   2.7 — #1692: a divided lot cited through the National Archives prints its claimant line; a
///          collection whose documents cite several lots names none and states each apart; its
///          label names what every document shares; a lot's spellings fold as the lookups fold
///          them; and a lot is answered under the record group its note names
///   2.8 — 2026-11-23 (FRUS Explorer Light, S30a): moved into FRUSCoreKit's suites with the packet,
///          so the package runs it too
///   2.9 — 2026-11-28 (L63): every central-file class a seed's footnotes cite is a target, over the
///          eight documents behind `frus1952-54v02p1` d16's class nodes at three hops
///   2.10 — 2026-12-05 (L105, #2073): a class its documents print two ways is one target, over the rows of
///          three volumes whose visit listed a class twice at index version 77, and a stored row on either
///          spelling answers for it
///   2.11 — L167 (the owner's answer 741): a lot is called by the name FRUS prints just before its number, by its
///          number alone where its notes print none or don't agree on one, and a CIA job is called a job
///   2.12 — 2026-12-23 (row L175, the owner's answer 816): a document of the Central Foreign Policy File that the Department
///          of State still holds is neither at College Park nor unplaced, its file is named in full, and the counts of what was
///          read leave out a volume this device hasn't indexed
///   2.13 — 2026-12-28 (row L182, the owner's answer 930, "By series"): a lot cited through the National Archives goes by the
///          series its note names and lists its boxes, where each box was a target of its own; and a label names only what
///          every document shares, over a series cited with its lot and without it. `ArchiveVisitSeriesTests` has the rest
///   2.14 — 2026-12-30 (row L208, the owner's answer 1066): papers cited by name alone are listed at their library
@Suite("Trip packet builder (#830 T-2)")
struct TripPacketBuilderTests {

    /// A stub vending exactly what the builder consumes.
    @MainActor
    private struct Stub: TripPacketReferenceDataSource {
        var sources: [CollectionGeneratedBlocks.SourceRecord] = []
        var dates: [String: DocumentDateMetadata] = [:]
        var citations: [String: [ExternalCitation]] = [:]

        func citation(volumeId: String, documentId: String, printedNumber: String?) -> String {
            "\(volumeId)/\(documentId)"
        }
        func dateMetadata(for documents: [(volumeId: String, documentId: String)])
            async -> [String: DocumentDateMetadata] { dates }
        func documentNumbers(for documents: [(volumeId: String, documentId: String)])
            async -> [String: String] { [:] }
        func documentSources(for documents: [(volumeId: String, documentId: String)])
            async -> [CollectionGeneratedBlocks.SourceRecord] { sources }
        func externalCitations(for documents: [(volumeId: String, documentId: String)])
            async -> [String: [ExternalCitation]] { citations }
        func archivalResolution(recordGroup: String?, lotFile: String?)
            -> CollectionGeneratedBlocks.ArchivalLink? { nil }
        func personMentions(for documents: [(volumeId: String, documentId: String)])
            async -> [CollectionGeneratedBlocks.PersonMention] { [] }
        func tagRecords() async -> [CollectionGeneratedBlocks.TagRecord] { [] }
    }

    private func record(_ volume: String, _ document: String, era: String?,
                        repository: String? = nil, lot: String? = nil,
                        series: String? = nil, rg: String? = "59",
                        rawText: String = "note")
        -> CollectionGeneratedBlocks.SourceRecord {
        .init(volumeId: volume, documentId: document, repository: repository,
              recordGroup: rg, lotFile: lot, seriesName: series,
              rawText: rawText, citationEra: era)
    }

    private func date(_ iso: String) -> DocumentDateMetadata {
        DocumentDateMetadata(dateISO: iso, dateISOMax: nil, precision: nil, certainty: nil)
    }

    /// The parser's own classification decides the facility — never a second classifier derived
    /// from the parsed fields.
    @MainActor
    @Test("The citation era becomes the provenance category, and places the group")
    func citationEraPlacesTheGroup() async {
        let stub = Stub(sources: [record("v1", "d1", era: "decimal", series: "762.00",
                                         rawText: "Department of State, Central Files, 762.00/2-148")])
        let model = await TripPacketBuilder.build(
            documents: [("v1", "d1")], researchQuestion: nil, dataSource: stub)
        #expect(model.groups.count == 1)
        #expect(model.groups[0].facility
            == .servedAt(facility: ResearchFacilityResolver.collegePark,
                         provenance: "Department of State"))
        #expect(model.groups[0].canHeadChapter)
    }

    /// A record with no `citation_era` — legacy rows, and rows the parser could not classify —
    /// must not crash or be silently placed. It has no category, so it falls to `unknown`.
    @MainActor
    @Test("A record with no citation era is unplaced, not misplaced")
    func missingCitationEraIsUnplaced() async {
        let stub = Stub(sources: [record("v1", "d1", era: nil, rg: nil)])
        let model = await TripPacketBuilder.build(
            documents: [("v1", "d1")], researchQuestion: nil, dataSource: stub)
        #expect(model.groups[0].facility == .unknown)
        #expect(model.needingConfirmation.count == 1, """
            An unclassifiable citation must be REPORTED as needing confirmation, not quietly \
            placed at whichever facility happens to be commonest.
            """)
    }

    /// Documents with no indexed source note are counted, never dropped.
    @MainActor
    @Test("Documents with no source note are reported as unresolved")
    func documentsWithoutSourceNotesAreCounted() async {
        let stub = Stub(sources: [record("v1", "d1", era: "decimal")])
        let model = await TripPacketBuilder.build(
            documents: [("v1", "d1"), ("v1", "d2"), ("v1", "d3")],
            researchQuestion: nil, dataSource: stub)
        #expect(model.triage.unresolvedDocumentCount == 2, """
            Two of three documents have no indexed source note and must be reported. A packet \
            silently covering part of a reading list reads as a clean bill of health for the rest.
            """)
    }

    /// The indexed dates feed the coverage report's pre-1946 flag — the wiring, driven
    /// through the real builder (the rule itself is pinned in `TripPacketModelTests`).
    @MainActor
    @Test("Document years reach the pre-1946 flag")
    func documentYearsReachThePreWarFlag() async {
        let stub = Stub(sources: [record("v1", "d1", era: "decimal"),
                                  record("v1", "d2", era: "decimal")],
                        dates: ["v1/d1": date("1914-06-24"), "v1/d2": date("1915-02-21")])
        let model = await TripPacketBuilder.build(
            documents: [("v1", "d1"), ("v1", "d2")], researchQuestion: nil, dataSource: stub)
        #expect(model.seededSpanPredates1946)
    }

    /// An unresolved lot is still PLACED at College Park, because not knowing its series is
    /// not the same as not knowing its building.
    ///
    /// **The fixture lot is synthetic on purpose.** This first used `71 D 483`, checked against
    /// `central-files-index.json` with a Python string compare that found no match — but the app
    /// resolves it to NAID 56190687, because `lotFile(forRawLot:)` applies the shared
    /// fold-normalisation that compare did not. A real lot number is a fixture whose truth depends
    /// on a bundled artifact and on tokenisation; a synthetic one cannot resolve by construction.
    @MainActor
    @Test("An unresolved lot is still placed")
    func unresolvedLotIsPlaced() async {
        let stub = Stub(sources: [record("v1", "d1", era: "lot_file", lot: "99 Z 999")])
        let model = await TripPacketBuilder.build(
            documents: [("v1", "d1")], researchQuestion: nil, dataSource: stub)
        #expect(model.groups[0].canHeadChapter, """
            An unresolved lot was filed as unplaceable. It is an RG 59 record: its series is \
            unknown, its building is not.
            """)
        #expect(model.groups[0].resolution == nil)
    }

    /// #1514, review round 1, through the real builder: a Department series is stored as a named
    /// series with no repository and no record group, so the builder's group label is its stored
    /// name, and that is what the facility rule reads. The INR/IL group is placed nowhere and asks
    /// for confirmation; a named series naming no holder stays at College Park (the control).
    @MainActor
    @Test("A Department series' group is not placed at College Park")
    func departmentSeriesGroupIsUnplaced() async {
        let inr = "Department of State, Bureau of Intelligence and Research, INR/IL Historical Files"
        let stub = Stub(sources: [
            // frus1969-76v21/d43, as the index stores it
            record("v1", "d1", era: "named_series", series: inr, rg: nil,
                   rawText: "Source: Department of State, Bureau of Intelligence and Research, INR/IL Historical Files, Chile Chronology 1970. Secret; Immediate; Roger Channel."),
            record("v1", "d2", era: "named_series", series: "IO Files", rg: nil,
                   rawText: "Source: IO Files, US/A/M(SR)/1. Confidential."),
        ])
        let model = await TripPacketBuilder.build(
            documents: [("v1", "d1"), ("v1", "d2")], researchQuestion: nil, dataSource: stub)
        let facilities = Dictionary(uniqueKeysWithValues: model.groups.map { ($0.label, $0.facility) })
        #expect(facilities[inr] == .unknown, "the INR/IL group resolved to \(String(describing: facilities[inr]))")
        #expect(facilities["IO Files"] == .servedAt(facility: ResearchFacilityResolver.collegePark,
                                                    provenance: "Department of State"))
        #expect(model.needingConfirmation.map(\.label) == [inr])
    }

    /// Row L208 (the owner's answer 1066), through the real builder: papers cited by name alone are listed at the library that
    /// holds them, and their key is still made of the note's words, so a saved visit's priorities and notes stay with them.
    @MainActor
    @Test("The Roosevelt Papers' group is at the Roosevelt Library, and its key is the one a saved visit has")
    func papersGroupIsAtItsLibrary() async {
        let stub = Stub(sources: [
            record("v1", "d1", era: "named_series", series: "Roosevelt Papers", rg: nil, rawText: "Roosevelt Papers"),
            record("v1", "d2", era: "named_series", series: "Hull Papers", rg: nil, rawText: "Hull Papers"),
            record("v1", "d3", era: "named_series", series: "J.C.S. Files", rg: nil, rawText: "J.C.S. Files"),
        ])
        let model = await TripPacketBuilder.build(
            documents: [("v1", "d1"), ("v1", "d2"), ("v1", "d3")], researchQuestion: nil, dataSource: stub)
        let targets = Dictionary(uniqueKeysWithValues: model.targets.map { ($0.label, $0) })
        #expect(targets["Roosevelt Papers"]?.facility == .curated(repository: "Franklin D. Roosevelt Presidential Library"))
        #expect(targets["Roosevelt Papers"]?.key == "coll||Roosevelt Papers")
        #expect(targets["J.C.S. Files"]?.facility.chapterHeading == ResearchFacilityResolver.collegePark, "Record Group 218")
        #expect(model.targets.filter(\.isUnplaced).map(\.label) == ["Hull Papers"], "the Library of Congress has no page in a visit")
        #expect(model.repositoryNames == ["Franklin D. Roosevelt Presidential Library", ResearchFacilityResolver.collegePark])
    }

    // MARK: - Form-aware keys (§2b)

    /// Central files key on the CLASS, not the per-document file number: the Sources block's
    /// key rides the file identifier and minted one "target" per document for the corpus's
    /// commonest citation form.
    @MainActor
    @Test("Decimal citations fold to one class target")
    func decimalCitationsFoldToTheClass() async {
        let stub = Stub(sources: [
            record("v1", "d1", era: "decimal",
                   rawText: "Department of State, Central Files, 762.00/2-148"),
            record("v1", "d2", era: "decimal",
                   rawText: "Department of State, Central Files, 762.00/3-548"),
        ])
        let model = await TripPacketBuilder.build(
            documents: [("v1", "d1"), ("v1", "d2")], researchQuestion: nil, dataSource: stub)
        #expect(model.targets.count == 1, """
            Two file numbers in one class must be ONE target — the class is what a researcher \
            consults; the file number is the seeding's detail.
            """)
        #expect(model.targets[0].key == "class|762.00")
        #expect(model.targets[0].form == .decimalClass)
        #expect(model.targets[0].drawnFrom.count == 2)
    }

    /// Lots fold by `lotFileNorm`, so the corpus's spelling variants land on one target —
    /// the same normalizer `external_citations.lot_file_norm` stores.
    @MainActor
    @Test("Lot spelling variants fold to one normalized target")
    func lotVariantsFoldByNorm() async {
        let stub = Stub(sources: [
            record("v1", "d1", era: "lot_file", lot: "64 D 199"),
            record("v1", "d2", era: "lot_file", lot: "64D199"),
            record("v1", "d3", era: "lot_file", lot: "64-D-199"),
        ])
        let model = await TripPacketBuilder.build(
            documents: [("v1", "d1"), ("v1", "d2"), ("v1", "d3")],
            researchQuestion: nil, dataSource: stub)
        #expect(model.targets.count == 1, "three spellings of one lot must be one target")
        #expect(model.targets[0].key == "lot|64D199")
        #expect(model.targets[0].form == .lotFile)
        #expect(model.targets[0].drawnFrom.count == 3)
    }

    /// The builder's key prefixes and the model's form detection are two switch statements
    /// that must agree — this is the round trip.
    @MainActor
    @Test("targetKey and the model's form detection agree for every form")
    func targetKeyRoundTripsThroughFormDetection() async {
        let stub = Stub(sources: [
            record("v1", "d1", era: "decimal",
                   rawText: "Department of State, Central Files, 611.51/4-750"),
            record("v1", "d2", era: "lot_file", lot: "60 D 627"),
            record("v1", "d3", era: "structured", repository: "Truman Library",
                   series: "President's Secretary's Files", rg: nil),
            record("v1", "d4", era: nil, rg: nil),
        ])
        let model = await TripPacketBuilder.build(
            documents: [("v1", "d1"), ("v1", "d2"), ("v1", "d3"), ("v1", "d4")],
            researchQuestion: nil, dataSource: stub)
        let formsByKey = Dictionary(uniqueKeysWithValues: model.targets.map { ($0.key, $0.form) })
        #expect(formsByKey["class|611.51"] == .decimalClass)
        #expect(formsByKey["lot|60D627"] == .lotFile)
        #expect(formsByKey["coll|Truman Library|President's Secretary's Files"] == .collection)
        #expect(formsByKey["r|note"] == .raw)
    }

    // MARK: - Subject-Numeric rows keep their keys (#1543)

    /// #1543, owner decision 8: no stored Archive Visit key moves. A Subject-Numeric citation
    /// worded through the National Archives was stored `structured` and keyed
    /// `coll|National Archives|<series>`; it is stored `subject_numeric` now, its key is the same,
    /// its target is still a collection-form target, and each document on it carries the file
    /// designation its note gives — which the `.naraCollection` parse never held.
    @MainActor
    @Test("A National-Archives-led Subject-Numeric row keeps its key and gains its designation")
    func nationalArchivesLedSubjectNumericKeepsItsKey() async throws {
        let stub = Stub(sources: [
            // frus1969-76ve07/d110, as index v65 stores it.
            record("v1", "d1", era: "subject_numeric", repository: "National Archives",
                   series: "Central Files 1970–73",
                   rawText: "Source: National Archives, RG 59, Central Files 1970–73, AID (US) INDIA. Secret. Drafted on January 26 by Quainton."),
            // A class-keyed note in the same block (constructed from frus1964-68v14/d93's shape).
            record("v1", "d2", era: "subject_numeric", repository: "National Archives",
                   series: "Central Files 1970–73",
                   rawText: "Source: National Archives, RG 59, Central Files 1970–73, POL 27 VIET S. Secret."),
        ])
        let model = await TripPacketBuilder.build(
            documents: [("v1", "d1"), ("v1", "d2")], researchQuestion: nil, dataSource: stub)
        #expect(model.targets.map(\.key) == ["coll|National Archives|Central Files 1970–73"], """
            Both notes must stay on the block's key, the one v2 gave them. Re-keying the \
            class-keyed note to class|POL 27 VIET S would leave a stored tier or note on a \
            shrunken target. Got \(model.targets.map(\.key)).
            """)
        let target = try #require(model.targets.first)
        #expect(target.form == .collection)
        #expect(target.category == .subjectNumericFile)
        #expect(target.drawnFrom.map(\.fileDesignation) == ["AID (US) INDIA", "POL 27 VIET S"])
        #expect(target.facility == .servedAt(facility: ResearchFacilityResolver.collegePark,
                                             provenance: "Department of State"))
    }

    /// The other two origins of a Subject-Numeric row: a Department-led note keys on its class,
    /// and a note the parser read as `.cfpfFile` on its class or, without one, on its raw text.
    ///
    /// **Index version 69 reads more classes, so some of these keys moved.** d3's designation is
    /// printed in title case, which the class grammar refused, and its key was its raw text; it
    /// is its class now. That is one of 410 notes whose key went from `r|` to `class|`
    /// (`ArchiveVisitTargetKeys` has the count, and what a stored row on the old key does). d4
    /// is what still keys on its text: a designation the grammar does not read.
    @MainActor
    @Test("Department-led and CFPF-origin Subject-Numeric rows key on the class they give, and on their text when they give none; the National Archives' on its collection")
    func otherSubjectNumericOriginsKeyOnTheirClass() async throws {
        let cfpfRaw = "Source: National Archives, RG 59, Central Foreign Policy File, 1970–73, POL 27–14 Arab-Israeli. Confidential."
        let unreadRaw = "Source: Department of State, Central Files, UN 6 ChiCom. Secret; Priority; Exdis."
        let stub = Stub(sources: [
            // frus1964-68v01/d5 — Department-led.
            record("v1", "d1", era: "subject_numeric", repository: "Department of State",
                   series: "POL 27 VIET S", rg: "RG-59",
                   rawText: "Source: Department of State, Central Files, POL 27 VIET S. Secret."),
            // frus1969-76ve11p1/d429 — led by the National Archives, so its key is its collection's (#1543, owner decision
            // 8). Index version 80 stored it as the CFPF's, for its remark, and its key was its class.
            record("v1", "d2", era: "subject_numeric", repository: "National Archives", series: "Central Files", rg: "59",
                   rawText: "Source: National Archives, RG 59, Central Files, 1970–1973, POL 15–1 JAM. Confidential. (Ibid., Central Foreign Policy File, [no film number])"),
            // frus1969-76ve09p2/d78 — `.cfpfFile`, a designation in title case.
            record("v1", "d3", era: "subject_numeric", repository: "Department of State", series: "CFPF",
                   rawText: cfpfRaw),
            // frus1964-68v30/d170 — Department-led, neither capitals nor title case.
            record("v1", "d4", era: "subject_numeric", repository: "Department of State",
                   series: "UN 6 ChiCom", rg: "RG-59", rawText: unreadRaw),
        ])
        let model = await TripPacketBuilder.build(
            documents: [("v1", "d1"), ("v1", "d2"), ("v1", "d3"), ("v1", "d4")], researchQuestion: nil,
            dataSource: stub)
        let byKey = Dictionary(uniqueKeysWithValues: model.targets.map { ($0.key, $0) })
        #expect(Set(byKey.keys) == ["class|POL 27 VIET S", "coll|National Archives|Central Files",
                                    "class|POL 27-14 ARAB-ISRAELI", "r|\(unreadRaw)"],
                "got \(byKey.keys.sorted())")
        #expect(byKey["class|POL 27 VIET S"]?.form == .decimalClass)
        #expect(byKey["class|POL 27 VIET S"]?.label == "Subject-Numeric File POL 27 VIET S")
        #expect(byKey["coll|National Archives|Central Files"]?.form == .collection)
        #expect(byKey["class|POL 27-14 ARAB-ISRAELI"]?.form == .decimalClass)
        #expect(byKey["class|POL 27-14 ARAB-ISRAELI"]?.label == "Subject-Numeric File POL 27-14 ARAB-ISRAELI")
        #expect(byKey["r|\(unreadRaw)"]?.form == .raw)
        #expect(model.targets.allSatisfy { $0.category == .subjectNumericFile })
        // Each row names its file: the stored identifier, the class key, the read designation.
        #expect(byKey["class|POL 27 VIET S"]?.drawnFrom.first?.fileDesignation == "POL 27 VIET S")
        #expect(byKey["coll|National Archives|Central Files"]?.drawnFrom.first?.fileDesignation == "POL 15-1 JAM",
                "its parse carries no designation, so the central-files rule reads one from the note, and writes a hyphen")
        #expect(byKey["class|POL 27-14 ARAB-ISRAELI"]?.drawnFrom.first?.fileDesignation == "POL 27-14 ARAB-ISRAELI",
                "a row keyed on its class prints the class key; through version 68 this one printed “POL 27–14 Arab-Israeli”")
        #expect(byKey["r|\(unreadRaw)"]?.drawnFrom.first?.fileDesignation == "UN 6 ChiCom")
        // The key the builds through version 68 minted for d3, which a stored row may still
        // carry, is not one the builder mints any more.
        #expect(byKey["r|\(cfpfRaw)"] == nil)
    }

    /// A decimal number cited through the National Archives is stored `decimal` since #1543. It
    /// was `structured`, keyed on its series; the key stays, and the row gains the file number.
    @MainActor
    @Test("A National-Archives-led decimal row keeps its series key and gains its file number")
    func nationalArchivesLedDecimalKeepsItsKey() async throws {
        let stub = Stub(sources: [
            // frus1961-63v25/d494
            record("v1", "d1", era: "decimal", repository: "National Archives",
                   series: "Central Files 1960–63",
                   rawText: "Source: National Archives and Records Administration, RG 59, Central Files 1960–63, 399.731/7–2561. Confidential."),
            // The control: the same number worded through the Department keys on its class.
            record("v1", "d2", era: "decimal", repository: "Department of State", series: "399.731/7–2561",
                   rg: "RG-59", rawText: "Source: Department of State, Central Files, 399.731/7–2561. Confidential."),
        ])
        let model = await TripPacketBuilder.build(
            documents: [("v1", "d1"), ("v1", "d2")], researchQuestion: nil, dataSource: stub)
        let byKey = Dictionary(uniqueKeysWithValues: model.targets.map { ($0.key, $0) })
        #expect(Set(byKey.keys) == ["coll|National Archives|Central Files 1960–63", "class|399.731"],
                "got \(byKey.keys.sorted())")
        let block = try #require(byKey["coll|National Archives|Central Files 1960–63"])
        #expect(block.form == .collection)
        #expect(block.category == .centralDecimalFile)
        #expect(block.drawnFrom.first?.fileDesignation == "399.731/7–2561")
        #expect(byKey["class|399.731"]?.form == .decimalClass)
    }

    /// A central-file row with neither a class nor a National Archives repository keys on its raw
    /// text and is a raw-form target, in each of the three central categories — the model's
    /// third arm (`TripPacketModel.build`).
    @MainActor
    @Test("A central-file row with no class and no series is a raw target", arguments: [
        "decimal", "subject_numeric", "cfpf",
    ])
    func classlessCentralRowIsRaw(era: String) async throws {
        let raw = "Source: Department of State, Central Files. Secret."
        let stub = Stub(sources: [record("v1", "d1", era: era, repository: "Department of State", rawText: raw)])
        let model = await TripPacketBuilder.build(
            documents: [("v1", "d1")], researchQuestion: nil, dataSource: stub)
        let target = try #require(model.targets.first)
        #expect(target.key == "r|\(raw)")
        #expect(target.form == .raw)
    }

    // MARK: - What the Department of State still holds (row L175)

    /// Four documents of the Central Foreign Policy File, as the index stores them: one of 1982, two of 1979 on film shot from
    /// 1980 on, one of 1979 with no film number, and one of 1977 on that year's film. The first three are the
    /// Department's, and the packet put all of them at College Park.
    @MainActor
    @Test("A document the Department of State still holds is not placed at College Park", arguments: [
        ("frus1981-88v13", "d80", "1982-04-13", "CFPF",
         "Source: Department of State, Central Foreign Policy File, [no film number]. Secret; Immediate; Nodis.", true,
         "Central Foreign Policy File, RG 59, Department of State"),
        ("frus1977-80v19", "d479", "1979-12-12", "CFPF P800005–0443",
         "Source: National Archives, RG 59, Central Foreign Policy File, P800005–0443. Confidential.", true,
         "Central Foreign Policy File, film P800005–0443, RG 59, Department of State"),
        ("frus1977-80v18", "d12", "1979-01-15", "CFPF P890025–2682",
         "Source: National Archives, RG 59, Central Foreign Policy File, P890025–2682. Confidential.", true,
         "Central Foreign Policy File, film P890025–2682, RG 59, Department of State"),
        ("frus1977-80v09Ed2", "d282", "1979-08-16", "CFPF",
         "Source: National Archives, RG 59, Central Foreign Policy File, [no film number]. Secret; Cherokee; Immediate; Nodis.", false,
         "Central Foreign Policy File, RG 59, Department of State"),
        ("frus1977-80v08", "d35", "1977-05-18", "CFPF D770176–0415",
         "Source: National Archives, RG 59, Central Foreign Policy File, D770176–0415. Limited Official Use; Immediate.", false,
         "Central Foreign Policy File, film D770176–0415, RG 59, Department of State"),
    ] as [(String, String, String, String, String, Bool, String)])
    func foreignPolicyFileCustody(_ volume: String, _ document: String, _ day: String, _ series: String, _ note: String,
                                  _ stillAtState: Bool, _ label: String) async throws {
        let stub = Stub(sources: [record(volume, document, era: "cfpf", repository: "Department of State", series: series, rawText: note)],
                        dates: ["\(volume)/\(document)": date(day)])
        let model = await TripPacketBuilder.build(documents: [(volume, document)], researchQuestion: nil, dataSource: stub)
        let target = try #require(model.targets.first)
        #expect(target.label == label)
        #expect(target.key == "r|\(note)", "no stored key moves")
        #expect(target.isStillAtState == stillAtState, "\(target.facility)")
        #expect(target.canHeadChapter == !stillAtState, "\(target.facility)")
        #expect(model.repositoryNames == (stillAtState ? [] : [ResearchFacilityResolver.collegePark]))
        #expect(model.needingConfirmation.isEmpty, "where the records are is known: \(model.needingConfirmation.map(\.label))")
    }

    /// A plan syncs to every device, and each has its own volumes. The builder is handed the plan's documents whole, and it
    /// counted those of a volume this device hasn't indexed as documents with no source note whose footnotes it had read.
    @MainActor
    @Test("What was read is counted over the volumes this device has indexed")
    func countsCoverIndexedVolumesAlone() async {
        let stub = Stub(sources: [record("v1", "d1", era: "decimal", rawText: "Department of State, Central Files, 762.00/2-148")])
        let documents = [("v1", "d1"), ("v1", "d2"), ("v2", "d1"), ("v2", "d2"), ("v2", "d3")]
        func model(indexed: Set<String>?) async -> TripPacketModel {
            await TripPacketBuilder.build(sourceDocuments: documents, referenceDocuments: documents, researchQuestion: nil,
                                          dataSource: stub, indexes: .bundled, indexedVolumeIds: indexed)
        }
        let one = await model(indexed: ["v1"])
        #expect(one.triage.unresolvedDocumentCount == 1, "v1's d2 prints no source note; the app can't tell of v2's three")
        #expect(one.referenceCoverage.documentsScanned == 2)
        let both = await model(indexed: ["v1", "v2"])
        #expect(both.triage.unresolvedDocumentCount == 4)
        #expect(both.referenceCoverage.documentsScanned == 5)
        let unstated = await model(indexed: nil)
        #expect(unstated.triage.unresolvedDocumentCount == 4 && unstated.referenceCoverage.documentsScanned == 5,
                "a caller that names no volumes gives only what it has read")
    }

    // MARK: - The refs channel

    /// The pointed-at channel: a class citation is a target of its own, keyed as a source note's
    /// class is (the anchor #784 deferred, taken in by L63), lot citations merge onto the drawn-from
    /// target by the shared norm, and the coverage pair counts documents with a RELEVANT reference
    /// over documents scanned.
    @MainActor
    @Test("The refs channel keys a class citation and merges lots by norm")
    func refsChannelFiltersAndMerges() async {
        let lotCitation = ExternalCitation(
            anchor: "lotFile", repository: "Department of State", collection: nil,
            lotFile: "64 D 199", lotFileNorm: "64D199", fileId: "CF 1", inherited: false,
            rawText: "Not printed. (Lot 64 D 199, CF 1)", noteOrdinal: 2, noteLabel: "6")
        let classCitation = ExternalCitation(
            anchor: "centralFileClass", repository: "Department of State", collection: nil,
            lotFile: nil, lotFileNorm: nil, fileId: nil, inherited: false,
            rawText: "740.00119 Control (Germany)/6-2447", noteOrdinal: 3,
            decimalClass: "740.00119", noteLabel: "7")
        let stub = Stub(
            sources: [record("v1", "d1", era: "lot_file", lot: "64D199")],
            citations: ["v1/d1": [lotCitation],
                        "v1/d2": [classCitation]])
        let model = await TripPacketBuilder.build(
            documents: [("v1", "d1"), ("v1", "d2")], researchQuestion: nil, dataSource: stub)
        // Two targets: the drawn-from lot, with the footnote merged onto it by norm, and the class.
        #expect(Set(model.targets.map(\.key)) == ["lot|64D199", "class|740.00119"], """
            The lot citation must merge onto the drawn-from target, not duplicate it, and the class \
            citation is a target of its own (L63): \(model.targets.map(\.key))
            """)
        let lot = model.targets.first { $0.key == "lot|64D199" }
        #expect(lot?.drawnFrom.count == 1)
        #expect(lot?.pointedAt.count == 1)
        #expect(lot?.pointedAt.first?.rawText == "Not printed. (Lot 64 D 199, CF 1)")
        #expect(lot?.pointedAt.first?.footnoteLabel == "6", """
            The packet must cite the number the VOLUME printed, stored beside the ordinal at \
            harvest (#1322). This stub's note sits at ordinal 2 and prints "6", so the old \
            `noteOrdinal + 1` gives 3 and `+ 2` gives 4 — both wrong, and both plausible.
            """)
        let decimalClass = model.targets.first { $0.key == "class|740.00119" }
        #expect(decimalClass?.form == .decimalClass)
        #expect(decimalClass?.label == "Central Decimal File 740.00119")
        #expect(decimalClass?.category == .centralDecimalFile)
        #expect(decimalClass?.drawnFrom.isEmpty == true)
        #expect(decimalClass?.pointedAt.map(\.footnoteLabel) == ["7"])
        // d2's only reference is a class citation, which counts since L63; both were scanned.
        #expect(model.referenceCoverage.documentsWithReferences == 2)
        #expect(model.referenceCoverage.documentsScanned == 2)
    }

    /// The footnote a citation is in is carried from the index, so two citations in one footnote are counted as one (row L175).
    @MainActor
    @Test("The refs channel carries which footnote each citation is in")
    func refsChannelCarriesTheFootnote() async throws {
        func cites(_ ordinal: Int, _ words: String) -> ExternalCitation {
            ExternalCitation(anchor: "lotFile", repository: "Department of State", collection: nil, lotFile: "64 D 199",
                             lotFileNorm: "64D199", fileId: nil, inherited: false, rawText: words, noteOrdinal: ordinal, noteLabel: "2")
        }
        let stub = Stub(citations: ["v1/d1": [cites(1, "Lot 64 D 199, CF 1"), cites(1, "Lot 64 D 199, CF 2"), cites(3, "Lot 64 D 199, CF 3")]])
        let model = await TripPacketBuilder.build(documents: [("v1", "d1")], researchQuestion: nil, dataSource: stub)
        let lot = try #require(model.targets.first)
        #expect(lot.pointedAt.map(\.noteOrdinal) == [1, 1, 3])
        #expect(lot.footnoteCount == 2)
    }

    /// Decision 191 (index version 76) gives the pointed-at table two kinds of row more. A
    /// subject-numeric class has the class anchor, and is a target since L63, under the
    /// Subject-Numeric File's label and category; a Central Foreign Policy File citation names no
    /// collection, so every one would key to a single "Department of State" target, and the packet
    /// still leaves it out.
    @MainActor
    @Test("The refs channel takes subject-numeric classes and leaves out the Central Foreign Policy File")
    func refsChannelLeavesOutThePostwarCentralFiles() async {
        let subjectNumeric = ExternalCitation(
            anchor: "centralFileClass", repository: "Department of State", collection: nil,
            lotFile: nil, lotFileNorm: nil, fileId: nil, inherited: false,
            rawText: "Department of State, Central Files, POL 27 VIET S", noteOrdinal: 0,
            decimalClass: "POL 27 VIET S", noteLabel: "1")
        let foreignPolicyFile = ExternalCitation(
            anchor: "centralForeignPolicyFile", repository: "Department of State", collection: nil,
            lotFile: nil, lotFileNorm: nil, fileId: "D780382–0612", inherited: false,
            rawText: "National Archives, RG 59, Central Foreign Policy File, D780382–0612",
            noteOrdinal: 1, noteLabel: "2")
        let stub = Stub(sources: [], citations: ["v1/d1": [subjectNumeric, foreignPolicyFile]])
        let model = await TripPacketBuilder.build(
            documents: [("v1", "d1")], researchQuestion: nil, dataSource: stub)
        #expect(model.targets.map(\.key) == ["class|POL 27 VIET S"], """
            The class is a target and the Central Foreign Policy File is not: \(model.targets.map(\.key)). \
            The packet's pointed-at channel takes lots, libraries and classes (`ExternalCitation.isInPacketChannel`).
            """)
        let target = model.targets.first
        #expect(target?.label == "Subject-Numeric File POL 27 VIET S")
        #expect(target?.category == .subjectNumericFile)
        #expect(target?.facility.chapterHeading == ResearchFacilityResolver.collegePark)
        #expect(model.referenceCoverage.documentsWithReferences == 1)
        #expect(model.referenceCoverage.documentsScanned == 1)

        let onlyTheFile = await TripPacketBuilder.build(
            documents: [("v1", "d1")], researchQuestion: nil,
            dataSource: Stub(sources: [], citations: ["v1/d1": [foreignPolicyFile]]))
        #expect(onlyTheFile.targets.isEmpty, "\(onlyTheFile.targets.map(\.key))")
        #expect(onlyTheFile.referenceCoverage.documentsWithReferences == 0)
    }

    /// `referenceKey` speaks the same vocabulary as `targetKey` — the merge above depends
    /// on it, so the mapping is pinned directly too.
    @MainActor
    @Test("referenceKey mints the same key vocabulary")
    func referenceKeyMatchesVocabulary() {
        let lot = ExternalCitation(
            anchor: "lotFile", repository: "Department of State", collection: nil,
            lotFile: "60 D 627", lotFileNorm: "60D627", fileId: nil, inherited: false,
            rawText: "x", noteOrdinal: 0)
        let lotKey = TripPacketBuilder.referenceKey(for: lot)
        #expect(lotKey.key == "lot|60D627")
        #expect(lotKey.form == .lotFile)
        #expect(lotKey.lotAsPrinted == "60 D 627")

        let library = ExternalCitation(
            anchor: "presidentialLibrary", repository: "Truman Library",
            collection: "President's Secretary's Files", lotFile: nil, lotFileNorm: nil,
            fileId: nil, inherited: false, rawText: "x", noteOrdinal: 0)
        let libraryKey = TripPacketBuilder.referenceKey(for: library)
        #expect(libraryKey.key == "coll|Truman Library|President's Secretary's Files")
        #expect(libraryKey.form == .collection)

        // A class keys and labels as a source note's does (L63), so a class cited both ways is one target.
        // frus1964-68v01/d5's note for the subject-numeric one, as `otherSubjectNumericOriginsKeyOnTheirClass` has it.
        for (decimalClass, note, era) in [("611.61", "Source: Department of State, Central Files, 611.61/3–554. Secret.",
                                           "decimal"),
                                          ("POL 27 VIET S", "Source: Department of State, Central Files, POL 27 VIET S. Secret.",
                                           "subject_numeric")] {
            let citation = ExternalCitation(
                anchor: "centralFileClass", repository: "Department of State", collection: nil,
                lotFile: nil, lotFileNorm: nil, fileId: nil, inherited: false, rawText: "x", noteOrdinal: 0,
                decimalClass: decimalClass)
            let source = record("v1", "d1", era: era, repository: "Department of State", rawText: note)
            let sourceKey = TripPacketBuilder.targetKey(
                for: source, category: SourceProvenanceCategory.from(citationEra: era, repository: source.repository))
            let classKey = TripPacketBuilder.referenceKey(for: citation)
            #expect(classKey.key == "class|\(decimalClass)")
            #expect(classKey.key == sourceKey.key, "the two channels key \(decimalClass) apart")
            #expect(classKey.label == sourceKey.label)
            #expect(classKey.form == .decimalClass)
            #expect(classKey.lotAsPrinted == nil)
        }
    }

    // MARK: - A footnote's central-file class (L63)

    /// `frus1952-54v02p1` d16's cross-reference graph at three hops, cut to the eight documents its nine
    /// class nodes hang off: each one's own source note and its footnotes' class rows, as a full index at
    /// version 76 stores them (`document_sources`, `external_citations`, read 2026-11-28). The eight carry no
    /// other footnote row. Over the graph's 145 documents a visit listed five of its eight classes before
    /// L63, the five a citing document's own source note names (L42's measure, reproduced on `v2` at
    /// `d9b86ae2`), and these eight documents give the same five.
    private enum D16 {
        static func source(_ volume: String, _ document: String, era: String, lot: String? = nil,
                           series: String? = nil, note: String) -> CollectionGeneratedBlocks.SourceRecord {
            .init(volumeId: volume, documentId: document, repository: "Department of State",
                  recordGroup: "59", lotFile: lot, seriesName: series, rawText: note, citationEra: era)
        }

        static func cites(_ decimalClass: String, _ rawText: String, ordinal: Int, label: String,
                          index: Int = 0) -> ExternalCitation {
            ExternalCitation(anchor: "centralFileClass", repository: "Department of State", collection: nil,
                             lotFile: nil, lotFileNorm: nil, fileId: nil, inherited: false, rawText: rawText,
                             noteOrdinal: ordinal, decimalClass: decimalClass, noteLabel: label,
                             citationIndex: index)
        }

        static let sources: [CollectionGeneratedBlocks.SourceRecord] = [
            source("frus1950v03", "d372", era: "decimal", series: "840.00R/12–2150",
                   note: "840.00R/12–2150: Telegram"),
            source("frus1950v04", "d816", era: "decimal", series: "768.5/6–1250", note: "768.5/6–1250: Telegram"),
            source("frus1951v03p1", "d112", era: "decimal", series: "740.5/6–2051", note: "740.5/6–2051"),
            source("frus1952-54v07p1", "d152", era: "decimal", series: "762A.0221/8–2852",
                   note: "762A.0221/8–2852: Telegram"),
            source("frus1952-54v07p1", "d78", era: "decimal", series: "662.001/3–2252",
                   note: "662.001/3–2252: Telegram"),
            source("frus1952-54v07p2", "d563", era: "decimal", series: "762.0221/9–1752",
                   note: "762.0221/9–1752: Telegram"),
            source("frus1952-54v07p2", "d774", era: "lot_file", lot: "62 D 430",
                   note: "OCB files, lot 62 D 430, “Germany I”"),
            source("frus1955-57v09", "d190", era: "lot_file", lot: "63 D 351",
                   note: "Source: Department of State, S/S – NSC Files: Lot 63 D 351, NSC 5525. Secret. This paper "
                       + "is a collection of reports prepared by various executive agencies. Part 6, dated August "
                       + "11, was prepared by USIA."),
        ]

        static let citations: [String: [ExternalCitation]] = [
            "frus1950v03/d372": [cites("840.00R", "840.00R/12–2250", ordinal: 3, label: "4")],
            "frus1950v04/d816": [cites("768.5", "768.5/6–1250", ordinal: 0, label: "1")],
            "frus1951v03p1/d112": [cites("740.5", "740.5/8–1351", ordinal: 0, label: "1")],
            "frus1952-54v07p1/d152": [cites("120.4341", "Telegram 855 to Bonn, 120.4341/8–2252",
                                            ordinal: 0, label: "2")],
            "frus1952-54v07p1/d78": [cites("662.001", "662.001/3–2252", ordinal: 0, label: "2")],
            "frus1952-54v07p2/d563": [
                cites("762.0221", "762.0221/9–552", ordinal: 4, label: "6"),
                cites("762.0221", "762.0221/9–552", ordinal: 5, label: "7"),
                cites("662.001", "Telegram 1595 from London, 662.001/9–1952", ordinal: 7, label: "9"),
                cites("662.001", "Telegram 2008, 662.001/9–1852", ordinal: 7, label: "9", index: 1),
            ],
            "frus1952-54v07p2/d774": [cites("862B.49", "862B.49/6–454", ordinal: 0, label: "2")],
            "frus1955-57v09/d190": [
                cites("511.00", "Department of State, Central Files, 511.00/6–3055", ordinal: 3, label: "5"),
                cites("511.00", "Ibid., 511.00/5–2755 and 511.00/6–655", ordinal: 4, label: "6"),
                cites("511.00", "Department of State, Central Files, 511.00/4–2455", ordinal: 6, label: "8"),
            ],
        ]

        static var documents: [(volumeId: String, documentId: String)] {
            sources.map { ($0.volumeId, $0.documentId) }
        }
    }

    /// L63 (the owner's "Change it in 1.1", 2026-11-28): every central-file class a seed's footnotes cite is
    /// a target, as the cross-reference graph draws a class node for it. A class the document's own source
    /// note names too is one target with both claims; one only a footnote names is a target of its own, a
    /// central file served at College Park. The source notes' other files keep their targets.
    @MainActor
    @Test("Every class d16's graph draws for a footnote is a target of a visit (L63)")
    func footnoteClassesOfD16AreTargets() async throws {
        let authority = try CollectionAuthorityIndex(contentsOf: sourceExplorerShippedFile("collection-authority"))
        let nodes = CrossReferenceGraphDisplay.unitNodes(rowsByDocument: D16.citations, authority: authority)
        let graphClasses = Set(nodes.values.joined().compactMap(\.centralFileClassKey))
        #expect(nodes.values.joined().count == 9, "fixture guard: one class node per document and class")
        #expect(graphClasses == ["840.00R", "768.5", "740.5", "120.4341", "662.001", "762.0221", "862B.49",
                                 "511.00"], "fixture guard: the graph's eight classes for d16")

        let stub = Stub(sources: D16.sources, citations: D16.citations)
        let model = await TripPacketBuilder.build(documents: D16.documents, researchQuestion: nil,
                                                  dataSource: stub)
        let keys = Set(model.targets.map(\.key))
        let unlisted = graphClasses.filter { !keys.contains("class|\($0)") }.sorted()
        #expect(unlisted.isEmpty, """
            A visit of these documents lists \(graphClasses.count - unlisted.count) of the graph's \
            \(graphClasses.count) classes, not \(unlisted): its footnote channel leaves the class out.
            """)
        let capture = CrossReferenceGraphCapture(
            documentKeys: D16.documents.map { "\($0.volumeId)/\($0.documentId)" }, pageCount: 0,
            documentsWithArchivalNodes: nodes.keys.sorted(), unitIds: [], classKeys: graphClasses.sorted(),
            depth: 3, dateWindow: nil)
        let preview = CrossReferenceGraphVisitPreview(model: model, capture: capture,
                                                      indexedVolumeIds: Set(D16.sources.map(\.volumeId)))
        #expect(preview.classesListed == 8, "the picker's line counts \(preview.classesListed) of the 8")
        #expect(keys == ["class|840.00R", "class|768.5", "class|740.5", "class|762A.0221", "class|662.001",
                         "class|762.0221", "lot|62D430", "lot|63D351",
                         "class|120.4341", "class|862B.49", "class|511.00"], "got \(keys.sorted())")

        // A class a document's own source note names and a footnote cites: one target, both claims.
        let both = try #require(model.targets.first { $0.key == "class|662.001" })
        #expect(both.drawnFrom.map(\.documentId) == ["d78"])
        #expect(both.pointedAt.map { "\($0.documentId) fn \($0.footnoteLabel ?? "-")" }
                == ["d78 fn 2", "d563 fn 9", "d563 fn 9"])
        // A class only a footnote names: a central file of its own, at College Park.
        let footnoteOnly = try #require(model.targets.first { $0.key == "class|120.4341" })
        #expect(footnoteOnly.form == .decimalClass)
        #expect(footnoteOnly.label == "Central Decimal File 120.4341")
        #expect(footnoteOnly.category == .centralDecimalFile)
        #expect(footnoteOnly.facility.chapterHeading == ResearchFacilityResolver.collegePark)
        #expect(footnoteOnly.drawnFrom.isEmpty)
        #expect(footnoteOnly.pointedAt.map(\.rawText) == ["Telegram 855 to Bonn, 120.4341/8–2252"])
        #expect(TripPacketExporter.isCentralFileTarget(footnoteOnly), "so its row says central files carry no box")
        #expect(model.referenceCoverage.documentsWithReferences == 8)
    }

    // MARK: - Central-file designations (#1392 review)

    /// A central-file designation is the file number alone, because the packet continues it
    /// mid-sentence — on the drawn-from line and inside the citation appendix's NARA template,
    /// which printed "file 611.93/12–854. Secret., …".
    ///
    /// Every note is real corpus text, parsed by the real `SourceNoteParser`, one fixture per
    /// branch of `centralFileDesignation(_:)` and one per shape it must leave alone:
    ///
    /// - the classification-marking cut, alone (a subject-numeric designator has no slash), and
    ///   taking precedence (DEF 1-4 INDIA's remark holds a slash, "S/S", and a later abbreviation
    ///   a slash-only rule would cut at, leaving "…Drafted in S/S by Grant G");
    /// - the after-the-last-slash cut, alone ("Drafted by" and "Personal and Secret" are not
    ///   markings to the frus-sources test);
    /// - the closing period with no boundary at all;
    /// - three shapes a plain first-sentence cut would break: an abbreviation before the item
    ///   ("E. W."), a first slash inside the infix ("Douglas/52 … Co. Inc./5"), and a personnel
    ///   file with no slash and no marking ("J. Leighton").
    @MainActor
    @Test("A central-file designation keeps its file number and drops the note's next sentences")
    func centralFileDesignationIsTheFileNumber() {
        let parser = SourceNoteParser()
        let cases: [(note: String, designation: String)] = [
            // frus1964-68v01/d123 — the marking cut, alone.
            ("Source: Department of State, Central Files, POL 15 VIET S. Secret; Limdis. "
                + "Repeated to CINCPAC.", "POL 15 VIET S"),
            // frus1955-57v01/d51 — the commonest tail: 882 designations run on "Secret. Drafted".
            ("Source: Department of State, Central Files, 751G.00/3–155. Secret. Drafted by "
                + "Young and Kidder.", "751G.00/3–155"),
            // frus1961-63v19/d303 — the marking cut takes precedence.
            ("Source: Department of State, Central Files, DEF 1-4 INDIA. Secret. Drafted in S/S "
                + "by Grant G. Hilliker, cleared by McGeorge Bundy, and approved by Hilliker. "
                + "Repeated to Karachi and New Delhi.", "DEF 1-4 INDIA"),
            // frus1955-57v01/d168 — the after-the-slash cut, alone.
            ("Source: Department of State, Central Files, 751G.00/5–355. Drafted by Young and "
                + "cleared by Robertson, MacArthur, Dulles, and with Tyler and Murphy in "
                + "substance. Sent also priority to Paris.", "751G.00/5–355"),
            // frus1955-57v01/d27 — "Personal and Secret" opens with no marking level.
            ("Source: Department of State, Central Files, 751G.00/2–155. Personal and Secret.",
             "751G.00/2–155"),
            // frus1955-57v03/d166 — only the closing period.
            ("Source: Department of State, Central Files, 761.00/4–956.", "761.00/4–956"),
            // frus1942v02/d392, frus1938v01/d367, frus1946v09/d711 — left whole.
            ("740.0011 (E. W.)/11–742: Telegram", "740.0011 (E. W.)/11–742"),
            ("711.00111 Lic. Douglas/52 Aircraft Co. Inc./5: Telegram",
             "711.00111 Lic. Douglas/52 Aircraft Co. Inc./5"),
            ("123 Stuart, J. Leighton: Telegram", "123 Stuart, J. Leighton"),
        ]
        for (note, designation) in cases {
            let parsed = parser.parse(note)
            // The parser's identifier must still begin with the designation (a fixture-drift
            // check); since #1460 it is usually the designation itself, so the cut's own teeth
            // are the raw shape held after this loop.
            let raw = TripPacketBuilder.centralFileIdentifier(from: parsed)
            #expect(raw?.hasPrefix(designation) == true,
                    "fixture drift: the parser no longer reads this as a central file: \(note)")
            #expect(TripPacketBuilder.fileDesignation(from: parsed) == designation, """
                expected "\(designation)", got "\(TripPacketBuilder.fileDesignation(from: parsed) ?? "nil")" \
                from the parser's "\(raw ?? "nil")"
                """)
        }
        // Since #1460 the parser itself stops at the citation sentence's full stop, so its raw
        // identifier no longer carries the marking; the builder's cut stays as the second line,
        // and is held on the raw shape the parser used to store.
        #expect(TripPacketBuilder.centralFileIdentifier(from: parser.parse(cases[1].note))
                == "751G.00/3–155")
        #expect(TripPacketBuilder.fileDesignation(from: .centralFiles(
            recordGroup: "RG-59",
            fileIdentifier: "751G.00/3–155. Secret. Drafted by Young and Kidder.")) == "751G.00/3–155")
        // #1856: the marking cut tests sentence 2 alone. The index's reading also reads later
        // sentences, and finds "Secret" past the infix's "E." — so a cut at the FIRST boundary on
        // that reading would leave "740.0011 (E", as it would leave "…China, Vol" of a note ending
        // "China, Vol. I. Secret.". The slash rule cuts this one where the item ends.
        let infixed = "740.0011 (E. W.)/11–742. Secret."
        #expect(SourceNoteParser.classificationMarking(fromSourceNote: infixed) == "Secret",
                "fixture drift: the index's reading no longer finds the marking past the infix")
        #expect(SourceNoteParser.secondSentenceClassificationMarking(fromSourceNote: infixed) == nil)
        #expect(TripPacketBuilder.centralFileDesignation(infixed) == "740.0011 (E. W.)/11–742")
    }

    // MARK: - A drawn-from line names a file only when the note names one (build 48)

    /// frus1961-63v06 d3's source note, verbatim. The parser read Lot 66 D 204 and handed over,
    /// as the lot's folder, the word "Files" — found in "National Security Files", a sentence
    /// about ANOTHER copy. Since index version 81 it hands over none, for two reasons: the lot is read
    /// from the note's opening (the owner's answer 796), and the word alone is no file (answer 810).
    private static let v06d3Note = "Source: Department of State, Presidential Correspondence: "
        + "Lot 66 D 204. No classification marking. The source text is a Department of State "
        + "translation of a commercial telegram from Moscow. Another copy of this message is in "
        + "the Kennedy Library, National Security Files, Countries Series, USSR, Khrushchev "
        + "Correspondence. This message is also printed in Public Papers of the Presidents of the "
        + "United States:John F. Kennedy, 1961, p. 3, and American Foreign Policy: Current "
        + "Documents, 1961, p. 559."

    /// frus1961-63v06 d4's source note, verbatim. Before #1460 the parser's identifier ran on
    /// past the citation and the packet printed "— file 1961.", a year from the note's last
    /// sentence.
    private static let v06d4Note = "Source: Department of State, Central Files, 711.11-KE/1-2161. "
        + "Unclassified; Niact. Drafted by McSweeney and Veliotes (SOV) and cleared by "
        + "Goodpaster, Kretzmann, and Rusk. Another copy of this message is in the Kennedy "
        + "Library, National Security Files, Countries Series, USSR, Khrushchev Correspondence. "
        + "Also printed in Public Papers of the Presidents of the United States:John F. Kennedy, "
        + "1961, p. 3, and American Foreign Policy: Current Documents, 1961, p. 560."

    /// frus1961-63v06 d15's source note, verbatim; d22's opens the same way. The parser handed
    /// over the "Files" of the collection's own name, "National Security Files", until index version 81
    /// (the owner's answer 810).
    private static let v06d15Note = "Source: Kennedy Library, National Security Files, Countries "
        + "Series, USSR, Khrushchev Correspondence. Secret; Niact; Verbatim Text. Repeated to "
        + "Moscow. Another copy is in Department of State, Central Files, 761.13/5-1661. A copy of "
        + "the Russian-language text is ibid., Presidential Correspondence: Lot 66 D 204."
    private static let v06d22Note = "Source: Kennedy Library, National Security Files, Countries "
        + "Series, USSR, Khrushchev Correspondence. Top Secret. No drafting information appears on "
        + "the source text. Another copy is in Department of State, Presidential Correspondence: "
        + "Lot 77 D 163."

    /// The "Published from this file" line the packet prints for a note, through the real parser,
    /// the builder's designation and the exporter's line.
    @MainActor
    private static func drawnFromLine(for note: String) -> String {
        TripPacketExporter.drawnFromLine(for: .init(
            volumeId: "frus1961-63v06", documentId: "d1",
            citation: "FRUS 1961–1963 VI, Document 1.",
            fileDesignation: TripPacketBuilder.fileDesignation(from: SourceNoteParser().parse(note)),
            documentDay: nil,
            sourceNote: note))
    }

    @MainActor
    @Test("frus1961-63v06 d3: a lot note that names no folder prints no file, not \"— file Files.\"")
    func lotNoteNamingNoFolderPrintsNoFile() {
        let parsed = SourceNoteParser().parse(Self.v06d3Note)
        guard case .lotFile(_, let lot, let identifier) = parsed else {
            Issue.record("fixture drift: the parser no longer reads d3 as a lot file: \(parsed)")
            return
        }
        #expect(lot == "66 D 204", "fixture drift: d3's lot is \(lot)")
        #expect(identifier == nil, "the parser hands over \(identifier ?? "") as d3's folder again")
        #expect(TripPacketBuilder.fileDesignation(from: parsed) == nil)
        #expect(Self.drawnFromLine(for: Self.v06d3Note) == "FRUS 1961–1963 VI, Document 1.")
    }

    @MainActor
    @Test("frus1961-63v06 d4: a central-file note prints its file number, not \"— file 1961.\"")
    func centralNotePrintsItsFileNumber() {
        let parsed = SourceNoteParser().parse(Self.v06d4Note)
        #expect(TripPacketBuilder.fileDesignation(from: parsed) == "711.11-KE/1-2161")
        #expect(Self.drawnFromLine(for: Self.v06d4Note)
                == "FRUS 1961–1963 VI, Document 1 — file 711.11-KE/1-2161.")
    }

    @MainActor
    @Test("frus1961-63v06 d15 and d22: a library note that names no box prints no file, not \"— file Files.\"")
    func libraryNoteNamingNoBoxPrintsNoFile() {
        for note in [Self.v06d15Note, Self.v06d22Note] {
            let parsed = SourceNoteParser().parse(note)
            guard case .presidentialLibrary(let library, let collection, let identifier) = parsed else {
                Issue.record("fixture drift: the parser no longer reads this as a library note: \(parsed)")
                continue
            }
            #expect(library == "Kennedy Library" && collection == "National Security Files",
                    "fixture drift: \(library), \(collection)")
            #expect(identifier == nil, "the parser hands over \(identifier ?? "") as the file again")
            #expect(TripPacketBuilder.fileDesignation(from: parsed) == nil, "\(note)")
            #expect(Self.drawnFromLine(for: note) == "FRUS 1961–1963 VI, Document 1.")
        }
    }

    /// #1489: a central-file note's drawn-from line names the file the note cites, or none — never
    /// a segment of the citation that holds a digit and names no file. Real corpus notes through
    /// the real parser, builder and exporter, one per shape the parser now passes over or refuses:
    /// the era label (frus1964-68v06 d141, which printed "— file Central Files 1967–69." for POL 27
    /// VIET S), a Central Files label run on in front of the file (frus1958-60v12 d57), a count of
    /// withheld pages (frus1958-60v05mSupp bl_d27), a volume number (frus1964-68v32 d422), a U.N.
    /// document symbol (frus1950v07 d130, filed as RG 59 until now) and a URL (frus1969-76v39
    /// d301) — and the INR folder title it keeps, whole (frus1964-68v32 d423, cut at its comma to
    /// "Guyana 1969" until now). Since #1514 d422 and d423 are INR/IL named series, whose file is
    /// the folder after the series — for d422 WITH its volume, which #1515 asked for — and d301 is
    /// the FOIA reading room, a publication, which names no file.
    @MainActor
    @Test("#1489: the drawn-from line names the cited file, never an era label, a remark or a U.N. symbol")
    func drawnFromLineNamesTheCitedFile() {
        let cases: [(note: String, line: String)] = [
            ("Source: National Archives and Records Administration, Central Files 1967–69, POL 27 VIET S. "
                + "Secret; Nodis. A copy was sent to Katzenbach.",
             "FRUS 1961–1963 VI, Document 1 — file POL 27 VIET S."),
            ("Source: Department of State, Central Files. 611.80/3–559. Top Secret. Drafted by Newsom and "
                + "cleared with Furnas.",
             "FRUS 1961–1963 VI, Document 1 — file 611.80/3–559."),
            ("Source: Department of State, Central Files. 3 pages not declassified.",
             "FRUS 1961–1963 VI, Document 1."),
            ("Source: Department of State, INR/IL Historical Files, Carlson –Department Messages, Vol. 4, "
                + "1965–69. Secret. The date is handwritten on the bottom of page 1 of the telegram.",
             "FRUS 1961–1963 VI, Document 1 — file Carlson –Department Messages, Vol. 4, 1965–69."),
            ("U.N. document S/1511. This resolution was adopted shortly before 11:50 p. m., at which time "
                + "the meeting rose.",
             "FRUS 1961–1963 VI, Document 1."),
            ("Source: Department of State, Electronic Reading Room, Kissinger Transcripts of Telephone "
                + "Conversations, http://foia.state.gov/documents/ kissinger /0000C042.pdf. No "
                + "classification marking.",
             "FRUS 1961–1963 VI, Document 1."),
            ("Source: Department of State, INR/IL Historical Files, Guyana 1969, 1970. Secret.",
             "FRUS 1961–1963 VI, Document 1 — file Guyana 1969, 1970."),
        ]
        for (note, line) in cases {
            #expect(Self.drawnFromLine(for: note) == line, """
                for \(note.prefix(80))… the packet printed "\(Self.drawnFromLine(for: note))"
                """)
        }
    }

    /// #1515: a designation ending in an abbreviation of initials keeps its stop, because the
    /// citation crib continues it mid-sentence ("file DEF 15–3 IRAN-U.S., ⟨years⟩ Subject-Numeric
    /// File"). frus1964-68v22 d59 prints the stop twice; d63 once. The drawn-from line ends the
    /// sentence with one stop either way. A designation not ending in initials loses its stop.
    @MainActor
    @Test("#1515: a designation ending in U.S. keeps its stop")
    func abbreviationStopIsKeptInTheDesignation() {
        let parser = SourceNoteParser()
        let cases: [(note: String, designation: String)] = [
            ("Source: Department of State, Central Files, DEF 15–3 IRAN-U.S.. Confidential. Repeated to "
                + "CINCSTRIKE and CINCSTRIKE for POLAD.", "DEF 15–3 IRAN-U.S."),
            ("Source: Department of State, Central Files, POL IRAN-U.S. Confidential. Drafted by Tiger "
                + "and John G. Oliver in FSE.", "POL IRAN-U.S."),
            ("Source: Department of State, Central Files, 761.00/4–956.", "761.00/4–956"),
        ]
        for (note, designation) in cases {
            #expect(TripPacketBuilder.fileDesignation(from: parser.parse(note)) == designation,
                    "for \(note.prefix(70))…")
        }
        #expect(Self.drawnFromLine(for: cases[0].note)
                == "FRUS 1961–1963 VI, Document 1 — file DEF 15–3 IRAN-U.S.")
    }

    /// The rule refuses only the parser's landing on a WORD, so every other designation must
    /// survive it — one real note per clause of `folderDesignation(_:)`, each chosen so that
    /// dropping that clause changes its answer.
    @MainActor
    @Test("A box, a folder title and a named series' folder survive; a bare \"File\" or \"Files of …\" does not")
    func folderDesignationKeepsWhatTheNoteNames() {
        let cases: [(note: String, designation: String?)] = [
            // A number in the first sentence: "Box 1" opens with a keyword and is kept for its digit.
            ("Lot 60–D 137: Box 1", "Box 1"),                                     // frus1946v05
            ("Copy of telegram obtained from the Franklin D. Roosevelt Library, Hyde Park, N.Y. "
                + "A paraphrase of this telegram is in the Department of State files under "
                + "741.6111/10–1144.", "files under 741.6111/10–1144."),          // frus1944v04
            // No keyword: a named series' folder is kept though it carries no number.
            ("Source: USUN Files, IO, Membership. Secret.", "IO, Membership"),   // frus1955-57v11
            // A keyword that introduces a title — a colon, a dash, an opening quote.
            ("Executive Secretariat Files: Lot 53D444: File—Secretary’s Memoranda",
             "File—Secretary’s Memoranda"),                                      // frus1950v06
            ("U.S. Delegation Files: Lot 53–D407: Folder “Delegation Working Papers and "
                + "Documents”", "Folder “Delegation Working Papers and Documents”"), // frus1946v01
            ("Source: Reagan Library, Executive Secretariat, NSC: Country File: USSR, "
                + "(04/09/1981–07/13/1981). Secret. Reagan wrote “OK RR” in the top right corner "
                + "of the memorandum.", "File: USSR"),                           // frus1981-88v03
            // Refused: a keyword followed by prose, from a collection's own name.
            ("Source: Johnson Library, Office Files of Harry McPherson, Memoranda for the "
                + "President, 1967. No classification marking.", nil),           // frus1964-68v05
            // None from the parser: the note's opening ends on "Whitman File", and the word alone is no file (the
            // owner's answers 796 and 810). Until index version 81 it was "File. Secret. Drafted on July 13 …", which
            // this rule refused by its first sentence.
            ("Source: Eisenhower Library, Whitman File. Secret. Drafted on July 13 by "
                + "Goodpaster.", nil),                                           // frus1955-57v05
        ]
        let parser = SourceNoteParser()
        for (note, designation) in cases {
            let parsed = parser.parse(note)
            #expect(TripPacketBuilder.fileDesignation(from: parsed) == designation, """
                expected \(designation ?? "nil"), got \(TripPacketBuilder.fileDesignation(from: parsed) ?? "nil") \
                for \(parsed)
                """)
        }
    }

    /// Each drawn-from row carries its document's own day, from the dates the build already reads
    /// (#1407 review) — at day grain only, since the index pads a coarser date to a first of the
    /// month. Built through the real builder and rendered through the real crib: frus1943/d394,
    /// dated 20 August 1943, prints `740.0011 EW/8–2045`, its own day under 1945, and the crib
    /// must not name 1945–1949 for it.
    @MainActor
    @Test("A drawn-from row carries its document's day, and the crib checks the file year against it")
    func drawnFromCarriesTheDocumentsDay() async throws {
        let note = "Source: Department of State, Central Files, 740.0011 EW/8–2045. Secret."
        let stub = Stub(
            sources: [record("frus1943", "d394", era: "decimal", rawText: note),
                      record("frus1943", "d395", era: "decimal", rawText: note)],
            dates: ["frus1943/d394": date("1943-08-20"),
                    "frus1943/d395": DocumentDateMetadata(dateISO: "1943-08-01", dateISOMax: nil,
                                                          precision: .month, certainty: nil)])
        let model = await TripPacketBuilder.build(
            documents: [("frus1943", "d394"), ("frus1943", "d395")],
            researchQuestion: nil, dataSource: stub)
        let rows = try #require(model.targets.first?.drawnFrom)
        try #require(rows.count == 2, "both documents are drawn from one class target")
        #expect(rows[0].documentDay == .init(year: 1943, month: 8, day: 20), "\(rows[0])")
        #expect(rows[1].documentDay == nil, "a month-precision date is no day: \(rows[1])")

        var withCrib = TripPacketExporter(model: model, projectName: "P")
        withCrib.deliverables.includeCitationCrib = true
        let prefill = withCrib.export().components(separatedBy: "\n")
            .filter { $0.hasPrefix("  ⟨Sender⟩") && $0.contains("Central Decimal File") }
        try #require(prefill.count == 1, "one decimal template line, got \(prefill)")
        #expect(prefill[0].contains("file 740.0011 EW/8–2045, Central Decimal File, RG 59"),
                "the misprinted 1945 must not reach the template as a band: \(prefill[0])")
    }

    /// D8: the research question reaches the topic sentence.
    @MainActor
    @Test("The project's research question seeds the topic sentence")
    func researchQuestionSeedsTheTopic() async {
        let model = await TripPacketBuilder.build(
            documents: [], researchQuestion: "US policy toward Berlin, 1948",
            dataSource: Stub())
        #expect(model.topicSentence.forExport == "US policy toward Berlin, 1948")
        #expect(!model.topicSentence.needsAttention)
    }

    // MARK: - A lot by the name FRUS prints for it (L167)

    /// A note that cites a lot, and what a visit of its document alone calls the lot. The fields are those a full index
    /// at version 80 stores for the document; a long note is cut after the sentence that cites the lot.
    struct LotNote: Sendable, CustomTestStringConvertible {
        /// The volume's id, a space and the document's.
        let place: String
        /// The lot's number as the note prints it.
        let lot: String
        /// What the index stores as the series: a box, a folder, a bare word, or nothing.
        var series: String?
        /// The record group.
        var rg = "59"
        /// The note.
        let text: String
        /// The label, without the record group and the Department that end every one.
        let label: String

        var testDescription: String { "\(place): \(label)" }

        /// The stored row.
        var record: CollectionGeneratedBlocks.SourceRecord {
            let ids = place.split(separator: " ").map(String.init)
            return .init(volumeId: ids[0], documentId: ids[1], repository: "Department of State", recordGroup: rg,
                         lotFile: lot, seriesName: series, rawText: text, citationEra: "lot_file")
        }
    }

    /// The labels a visit gives its targets, by key.
    @MainActor
    private static func labels(_ sources: [CollectionGeneratedBlocks.SourceRecord],
                               citing footnotes: [String: [ExternalCitation]] = [:]) async -> [String: String] {
        var documents: [(volumeId: String, documentId: String)] = sources.map { ($0.volumeId, $0.documentId) }
        for place in footnotes.keys.sorted() {
            let ids = place.split(separator: "/").map(String.init)
            documents.append((ids[0], ids[1]))
        }
        let model = await TripPacketBuilder.build(documents: documents, researchQuestion: nil,
                                                  dataSource: Stub(sources: sources, citations: footnotes))
        return Dictionary(uniqueKeysWithValues: model.targets.map { ($0.key, $0.label) })
    }

    /// A footnote that cites a lot, as the index stores one.
    private static func footnote(_ lot: String, _ words: String) -> ExternalCitation {
        ExternalCitation(anchor: "lotFile", repository: "Department of State", collection: nil, lotFile: lot,
                         lotFileNorm: SourceNoteParser.lotFileNorm(lot), fileId: nil, inherited: false,
                         rawText: words, noteOrdinal: 1, noteLabel: "2")
    }

    /// The owner's four examples first; then what the rule reads past or mends, one note each.
    @MainActor
    @Test("A lot is called by the name FRUS prints just before its number", arguments: [
        LotNote(place: "frus1944v06 d162", lot: "54–D270", text: "Marshall Mission Files, Lot 54–D270: Telegram",
                label: "Marshall Mission Files, Lot 54–D270"),
        // The index stores the box.
        LotNote(place: "frus1944v01 d167", lot: "M–88", series: "Box 2057",
                text: "CFM Files: Lot M–88: Box 2057: Matthews Files", label: "CFM Files, Lot M–88"),
        LotNote(place: "frus1958-60v15 d548", lot: "62 D 430",
                text: "Source: Department of State, OCB Files: Lot 62 D 430, Thailand. Secret.", label: "OCB Files, Lot 62 D 430"),
        LotNote(place: "frus1948v03 d270", lot: "59 F59", series: "File 850 Marshall Plan", rg: "84",
                text: "London Embassy Files: Lot 59 F59: File 850 Marshall Plan", label: "London Embassy Files, Lot 59 F59"),
        // The index stores a bare "Files", and a space at the slash and the dash that the volume doesn't print.
        LotNote(place: "frus1961-63v18 d165", lot: "72 D 316", series: "Files",
                text: "Source: Department of State, S/S – NSC Files: Lot 72 D 316, NSAM 227. Secret. An earlier draft of this NSAM is ibid., NEA/NE Files: Lot 66 D 116, POL Saudi Arabia–United States.",
                label: "S/S–NSC Files, Lot 72 D 316"),
        // An initial's stop, and "Jr."'s comma, end nothing.
        LotNote(place: "frus1946v02 d100", lot: "M–88", series: "Box 2063",
                text: "C.F.M. Files: Lot M–88: Box 2063: US Delegation Minutes", label: "C.F.M. Files, Lot M–88"),
        // The years the files cover are read past.
        LotNote(place: "frus1981-88v13 d101", lot: "82D370",
                text: "Source: Department of State, Executive Secretariat, Files of Alexander M. Haig, Jr., 1981–1982, Lot 82D370, (2) Falklands Crisis—1982. Secret; Nodis.",
                label: "Files of Alexander M. Haig, Jr., Lot 82D370"),
        // Letters, and briefing books, are kinds of record.
        LotNote(place: "frus1951v05 d151", lot: "56 D 459", text: "Secretary’s Letters: Lot 56 D 459: “Defense”",
                label: "Secretary’s Letters, Lot 56 D 459"),
        LotNote(place: "frus1969-76v21 d327", lot: "74 D 416", series: "Box 172",
                text: "Source: Department of State, Executive Secretariat, Briefing Books, 1958–1976, Lot 74 D 416, Box 172. Secret; Immediate; Nodis.",
                label: "Briefing Books, Lot 74 D 416"),
        // The volume's misprint.
        LotNote(place: "frus1947v02 d319", lot: "M–88", series: "Box 104",
                text: "CFM Flies: Lot M–88: Box 104: Anglo-US-French Conversations", label: "CFM Files, Lot M–88"),
        // A name inside a sentence.
        LotNote(place: "frus1946v06 d34", lot: "F–96", series: "Box 369", rg: "84",
                text: "The source text is located in the Moscow Embassy Files for 1946, Lot F–96, Acc. No. 59 A 543, Part 6, Box 369, File 710 Bulgaria.",
                label: "Moscow Embassy Files for 1946, Lot F–96"),
        LotNote(place: "frus1946v10 d564", lot: "52–M45",
                text: "Copy of this telegram furnished by the Department of Defense (SWNCC Files, Lot 52–M45).",
                label: "SWNCC Files, Lot 52–M45"),
        // An "in" inside a name.
        LotNote(place: "frus1945v06 d791", lot: "57–F103", rg: "84",
                text: "Records of the Office of the Political Adviser in Japan, Lot 57–F103, 800 Korea–Soviet: Telegram",
                label: "Records of the Office of the Political Adviser in Japan, Lot 57–F103"),
        // An "and" inside a name, after its years: they are no citation of another file.
        LotNote(place: "frus1977-80v02 d10", lot: "80D177",
                text: "Source: Department of State, Bureau of Human Rights and Humanitarian Affairs, 1976–1977 Human Rights Subject Files and Country Files, Lot 80D177, SHUM —Policies. Confidential. Drafted by Wilson. A copy was sent to Derian.",
                label: "1976–1977 Human Rights Subject Files and Country Files, Lot 80D177"),
        // The index stores a number that runs on into the words after it; a later version may store the number alone.
        LotNote(place: "frus1950v06 d461", lot: "64D563 Files of the Policy Planning Staff",
                text: "Policy Planning Staff Files: Lot 64D563 Files of the Policy Planning Staff, Department of State, 1947–1953.",
                label: "Policy Planning Staff Files, Lot 64D563 Files of the Policy Planning Staff"),
        LotNote(place: "frus1950v06 d461", lot: "64D563",
                text: "Policy Planning Staff Files: Lot 64D563 Files of the Policy Planning Staff, Department of State, 1947–1953.",
                label: "Policy Planning Staff Files, Lot 64D563"),
    ])
    func aLotTakesTheNamePrintedBeforeIt(_ note: LotNote) async {
        let labels = await Self.labels([note.record])
        #expect(labels == ["lot|\(SourceNoteParser.lotFileNorm(note.lot))": "\(note.label), RG \(note.rg), Department of State"])
    }

    /// A box, a bare "File", a folder and another body of records open no label.
    @MainActor
    @Test("A lot whose note prints no name for it is called by its number alone", arguments: [
        LotNote(place: "frus1944v05 d1187", lot: "122", series: "Box 53", text: "Lot 122, Box 53", label: "Lot 122"),
        LotNote(place: "frus1964-68v04 d142", lot: "70 D 102", series: "File",
                text: "Source: Department of State, EA/VN -Vietnam Working Group: Lot 70 D 102, POL 7, Bui Diem Visit. Secret; Limdis.",
                label: "Lot 70 D 102"),
        LotNote(place: "frus1950v02 d358", lot: "53 D 26", series: "Folder “Policy”", text: "Lot 53 D 26: Folder “Policy”",
                label: "Lot 53 D 26"),
        LotNote(place: "frus1955-57v03mSupp d76", lot: "72D415",
                text: "Source: Department of State, Central Files, Lot 72D415. Secret; Official–Informal. The enclosure is not printed.",
                label: "Lot 72D415"),
        LotNote(place: "frus1946v01 d724", lot: "60D–137",
                text: "Department of State National Advisory Council Files This file comprises a substantially complete record of the minutes and documents of the National Advisory Council on International Monetary and Financial Problems (the NAC) and its committees. This collection is located in Department of State Lot Files 60D–137.",
                label: "Lot 60D–137"),
    ])
    func aLotWithNoPrintedNameHasItsNumberAlone(_ note: LotNote) async {
        let labels = await Self.labels([note.record])
        #expect(labels == ["lot|\(SourceNoteParser.lotFileNorm(note.lot))": "\(note.label), RG \(note.rg), Department of State"])
    }

    /// Four of the five notes that cite lot 72 D 316 in `frus1961-63v18` print one name, in two spellings, and the first
    /// of them stores a bare "Files".
    @MainActor
    @Test("A lot takes the name more than half of its notes agree on, in its commonest spelling, and no name where they don't agree")
    func aLotTakesTheNameItsNotesAgreeOn() async {
        func note(_ document: String, _ series: String?, _ name: String, _ rest: String) -> CollectionGeneratedBlocks.SourceRecord {
            LotNote(place: "frus1961-63v18 \(document)", lot: "72 D 316", series: series,
                    text: "Source: Department of State, \(name): Lot 72 D 316, \(rest)", label: "").record
        }
        let nsam = note("d192", nil, "NSAM Files", "NSAM 228. Secret.")
        let five = [note("d165", "Files", "S/S – NSC Files", "NSAM 227. Secret."), nsam,
                    note("d212", "Box 891", "S/S - NSC Files", "Box 891, NSAM 228. Secret."),
                    note("d218", nil, "S/S - NSC Files", "NSAM 228. Secret."),
                    note("d337", "Files", "S/S - NSC Files", "NSAM 262. Secret.")]
        #expect(await Self.labels(five) == ["lot|72D316": "S/S-NSC Files, Lot 72 D 316, RG 59, Department of State"])
        #expect(await Self.labels([five[0], nsam]) == ["lot|72D316": "Lot 72 D 316, RG 59, Department of State"])
    }

    /// The two notes of `frus1950v06` that cite lot 53 D 250 print two names for it. The source notes decide first, then
    /// the footnotes.
    @MainActor
    @Test("Footnotes name a lot whose source notes don't agree, and never outvote source notes that do")
    func footnotesSettleWhatSourceNotesDoNot() async {
        let executive = LotNote(place: "frus1950v06 d82", lot: "53D250",
                                text: "Executive Secretariat Files: Lot 53D250: Under Secretary’s Meetings", label: "").record
        let meetings = LotNote(place: "frus1950v06 d848", lot: "53 D 250", series: "File—UM Minutes—Memos",
                               text: "Under Secretary’s Meetings Files: Lot 53 D 250: File—UM Minutes—Memos", label: "").record
        let footnotes = ["frus1950v06/d68": [Self.footnote(
            "53D250", "Executive Secretariat Files: Lot 53D250: Under Secretary’s Meetings")]]
        #expect(await Self.labels([executive, meetings]) == ["lot|53D250": "Lot 53D250, RG 59, Department of State"])
        #expect(await Self.labels([executive, meetings], citing: footnotes)
                == ["lot|53D250": "Executive Secretariat Files, Lot 53D250, RG 59, Department of State"])
        #expect(await Self.labels([meetings], citing: footnotes)
                == ["lot|53D250": "Under Secretary’s Meetings Files, Lot 53 D 250, RG 59, Department of State"])
    }

    /// `frus1944v01` d311's footnote; and four that cite another file before an "and": by a box, by a number of the central
    /// files (`frus1951v05` d116's with a "the" after it), and in words the index leaves out, as `frus1955-57v12` d91's.
    @MainActor
    @Test("A lot only footnotes cite takes the name they print, and its number alone where they print none")
    func aLotOnlyFootnotesCiteTakesTheirName() async {
        let labels = await Self.labels([], citing: [
            "frus1944v01/d311": [Self.footnote("55D374", "Hickerson files, Lot 55D374, Box 5339")],
            "frus1964-68v14/d84": [Self.footnote("73 D 154", "Memoranda of their conversations […] are in the Department of State, S/S–I Miscellaneous Files: Lot 79 D 246, Microfilm Box 50 and S/S–I Miscellaneous Files: Lot 73 D 154, S/AL")],
            "frus1961-63v22/d81": [Self.footnote("65 D 93", "Further documentation on this proposal is ibid., 811.0093 and FE / EA Files: Lot 65 D 93, Trade with Communist China, 1961")],
            "frus1951v05/d116": [Self.footnote("59 F 17", "Documentation is in Department of State file 880.2553 and the Tehran Embassy Files: Lot 59 F 17")],
            "frus1955-57v12/d91": [Self.footnote("62 D 187", "and Conference Files: Lot 62 D 187, CF 647")],
            "v1/d1": [Self.footnote("64 D 199", "Not printed. (Lot 64 D 199, CF 1)")],
        ])
        #expect(labels == ["lot|55D374": "Hickerson files, Lot 55D374",
                           "lot|73D154": "S/S–I Miscellaneous Files, Lot 73 D 154",
                           "lot|65D93": "FE/EA Files, Lot 65 D 93",
                           "lot|59F17": "Tehran Embassy Files, Lot 59 F 17",
                           "lot|62D187": "Conference Files, Lot 62 D 187",
                           "lot|64D199": "Lot 64 D 199"])
    }

    /// 68 notes cite a lot through the National Archives with a box as their series. Each box was a target of its own, called "Box
    /// 12, Lot 81D113", and a note with a box of one digit or none was in the shared "National Archives". The records go by series
    /// since row L182 (the owner's answer 930): the one the note names, which the parse leaves out for its length.
    @MainActor
    @Test("A lot cited through the National Archives goes by the series its notes name, and lists its boxes")
    func aNationalArchivesLotGoesByItsSeries() async throws {
        func christopher(_ document: String, _ stored: String?, _ rest: String) -> CollectionGeneratedBlocks.SourceRecord {
            .init(volumeId: "frus1977-80v02", documentId: document, repository: "National Archives", recordGroup: "59",
                  lotFile: "81D113", seriesName: stored,
                  rawText: "Source: National Archives, RG 59, Office of the Deputy Secretary: Records of Warren Christopher, 1977–1980, Lot 81D113, \(rest)",
                  citationEra: "structured")
        }
        let notes = [christopher("d12", nil, "Memoranda to the Secretary—1977. No classification marking."),
                     christopher("d28", "Box 16", "Box 16, Human Rights—Early Efforts. Limited Official Use."),
                     christopher("d29", "Box 12", "Withdrawn Material, RC #1126, Box 12 of 13. Secret."),
                     christopher("d37", nil, "Box 7, Memoranda to the Secretary—1977. No classification marking.")]
        #expect(await Self.labels(notes)
                == ["coll|National Archives|Office of the Deputy Secretary: Records of Warren Christopher":
                        "Office of the Deputy Secretary: Records of Warren Christopher, Lot 81D113, RG 59, National Archives"])
        let model = await TripPacketBuilder.build(
            documents: notes.map { ($0.volumeId, $0.documentId) }, researchQuestion: nil, dataSource: Stub(sources: notes))
        let target = try #require(model.targets.first)
        #expect(target.boxes == [.init(words: "1977–1980", boxes: ["7", "12", "16"])], "one lot is one line: \(target.boxes)")
        #expect(target.documentsWithoutBox == 1)
        #expect(target.formerKeys == ["coll|National Archives|", "coll|National Archives|Box 12", "coll|National Archives|Box 16"])
    }

    /// The index keeps the Central Intelligence Agency's job number where it keeps a lot's.
    @MainActor
    @Test("A CIA job number is called a job")
    func aJobIsCalledAJob() async {
        let note = CollectionGeneratedBlocks.SourceRecord(
            volumeId: "frus1945-50Intel", documentId: "d97", repository: "Central Intelligence Agency", recordGroup: nil,
            lotFile: "83–00036", seriesName: nil,
            rawText: "Source: Central Intelligence Agency Records, Job 83–00036, Box 3, Folder 16. Secret; American Eyes.",
            citationEra: "structured")
        // Its target goes by the job since row L182 (the owner's answer 950). "Records" alone names no files.
        #expect(await Self.labels([note])
                == ["coll|Central Intelligence Agency|Job 83–00036": "Job 83–00036, Central Intelligence Agency"])
    }

    // MARK: - A lot cited through the National Archives (#1692)

    /// A note of `frus1969-76v41` worded through the National Archives, as the index stores it: the
    /// parser keeps the office as the series, so the volume's four lots of the Executive
    /// Secretariat share one key.
    private static func executiveSecretariat(_ document: String, lot: String,
                                             raw: String) -> CollectionGeneratedBlocks.SourceRecord {
        .init(volumeId: "frus1969-76v41", documentId: document, repository: "National Archives",
              recordGroup: "59", lotFile: lot, seriesName: "Executive Secretariat",
              rawText: raw, citationEra: "structured")
    }

    /// `frus1969-76v41` d34, the issue's own note: `80D212`, which NARA divides.
    private static let d34 = executiveSecretariat("d34", lot: "80D212", raw: "Source: National Archives, RG 59, Executive Secretariat, Files on Select National Security Study Memorandums, 1969–70, Lot 80D212, NSSM 91. Confidential.")
    /// `frus1969-76v41` d293: `83D305`, also divided.
    private static let d293 = executiveSecretariat("d293", lot: "83D305", raw: "Source: National Archives, RG 59, Executive Secretariat, National Security Council National Security Decision Memorandums, 1969–1977, Lot 83D305, NSDM –43. Secret. The memorandum was cleared in the Departments of State, Commerce, and Defense and by the Joint Chiefs of Staff and the Export-Import Bank.")
    /// `frus1969-76v41` d156: `73D288`.
    private static let d156 = executiveSecretariat("d156", lot: "73D288", raw: "Source: National Archives, RG 59, Executive Secretariat, General Files on National Security Council Matters, 1969–1972, Lot 73D288, NSC/USC Memos. Top Secret; Sensitive; Nodis. A copy was sent to the Chairman of the NSC Under Secretaries Committee.")

    /// The claimants the shipped index lists for `lot`, which the builder reads through.
    private static func shippedClaimants(_ lot: String) -> [LotClaimant]? {
        LotClaimantsIndexStore.shared?.claimants(forRawLot: lot)
    }

    /// The issue's own case: a divided lot cited through the National Archives is keyed on its
    /// series, as before, and now prints the claimant line and asks the inquiry's question. Until
    /// #1692 only a lot file's target read its claimants, so this target printed neither an
    /// access line nor the question.
    @MainActor
    @Test("A divided lot cited through the National Archives prints its claimant line")
    func dividedLotThroughTheNationalArchivesPrintsItsClaimants() async throws {
        let claimants = try #require(Self.shippedClaimants("80D212"),
                                     "fixture guard: the shipped index must still divide 80D212")
        let model = await TripPacketBuilder.build(
            documents: [("frus1969-76v41", "d34")], researchQuestion: nil,
            dataSource: Stub(sources: [Self.d34]))
        let target = try #require(model.targets.first)
        #expect(target.key == "coll|National Archives|Executive Secretariat", "the key must not move")
        #expect(target.form == .collection)
        #expect(target.label == "Executive Secretariat, Lot 80D212, RG 59, National Archives")
        #expect(target.resolution == nil, "a divided lot has no one series")
        let restriction = try #require(target.restriction, """
            No access line: the claimant line is still read for a lot file's target alone.
            """)
        #expect(restriction.claimantCount == claimants.count)
        #expect(target.lots.isEmpty, "one lot that every document cites is the target's own")

        let exporter = TripPacketExporter(model: model, projectName: "P")
        let rows = exporter.targetRows(target)
        #expect(rows.contains { $0.hasPrefix("Access: ") && $0.contains("\(claimants.count) series") },
                "got \(rows)")
        #expect(exporter.inquiryDrafts.contains(
            "NARA's catalog lists \(claimants.count) series that claim Executive Secretariat, Lot 80D212"))
    }

    /// The adjacent defect: the target took its label and series from its first document, so a
    /// plan holding three of the volume's lots printed the first lot over documents citing the
    /// other two. The target now names no lot, and states each lot apart in placed order.
    @MainActor
    @Test("A collection whose documents cite several lots names none, and states each apart")
    func severalLotsAreStatedApart() async throws {
        let model = await TripPacketBuilder.build(
            documents: [("frus1969-76v41", "d34"), ("frus1969-76v41", "d293"),
                        ("frus1969-76v41", "d156")],
            researchQuestion: nil, dataSource: Stub(sources: [Self.d34, Self.d293, Self.d156]))
        try #require(model.targets.count == 1, "the three notes share one key")
        let target = model.targets[0]
        #expect(target.label == "Executive Secretariat, RG 59, National Archives", """
            The label named the first document's lot over documents citing two others: \
            «\(target.label)».
            """)
        #expect(target.resolution == nil && target.restriction == nil, """
            The target's own lines would speak for one lot over documents citing another.
            """)
        #expect(target.lots.map(\.lotAsPrinted) == ["80D212", "83D305", "73D288"])
        #expect(target.lots.map(\.documentCount) == [1, 1, 1])
        let first = try #require(target.lots.first, "no lot was stated apart")
        #expect(first.restriction?.claimantCount == Self.shippedClaimants("80D212")?.count)
        // Each lot's own lines: what the shipped bundle holds for it, under its own number.
        for lot in target.lots {
            let resolution = ArchivalResolver.documentResolution(lotFile: lot.lotAsPrinted,
                                                                 indexes: TripPacketIndexes.bundled.archival)
            #expect(lot.resolution == resolution, "Lot \(lot.lotAsPrinted)")
        }

        let exporter = TripPacketExporter(model: model, projectName: "P")
        let rows = exporter.targetRows(target)
        #expect(rows.first == "### Executive Secretariat, RG 59, National Archives")
        for lot in ["80D212", "83D305", "73D288"] {
            #expect(rows.contains("Lot \(lot) — 1 document"), "got \(rows)")
        }
        let questions = exporter.inquiryDrafts.components(separatedBy: "\n")
            .filter { $0.hasPrefix("  - NARA's catalog lists") }
        #expect(questions.contains { $0.contains("that claim Lot 80D212 (Executive Secretariat, RG 59, National Archives)") },
                "got \(questions)")
        // The plan-level counts read the lots too: the two divided lots in the coverage report,
        // and 73D288's one series in the triage. The citation crib's example takes that series,
        // the target having none of its own.
        let resolved = try #require(target.lots.last?.resolution,
                                    "fixture guard: the shipped index must still resolve 73D288")
        let recordsLine = try #require(target.lots.last?.recordsLine)
        #expect(exporter.inquiryDrafts.contains("    Lot 73D288: \(recordsLine)"),
                "the records of interest must name each lot with its series")
        #expect(model.triage.rows.map(\.naId).contains(resolved.naId), "\(model.triage.rows)")
        #expect(exporter.coverageReport.contains("2 lot files that NARA divides across several series."),
                "\(exporter.coverageReport)")
        var withCrib = exporter
        withCrib.deliverables.includeCitationCrib = true
        #expect(withCrib.export().contains(
            "For Lot 73D288 (Executive Secretariat, RG 59, National Archives): "))
    }

    /// Two documents that cite a lot beside one that doesn't, of one series: the label names what all three share, and the one
    /// lot is stated apart. Two notes of two record groups under the key with no series said so until row L182, which gives each
    /// a target of its own.
    @MainActor
    @Test("A collection's label names only what all its documents share")
    func labelNamesWhatEveryDocumentShares() async throws {
        // Three notes of frus1977-80v22, as the index stores them.
        func secretariat(_ document: String, lot: String?, _ rest: String) -> CollectionGeneratedBlocks.SourceRecord {
            .init(volumeId: "frus1977-80v22", documentId: document, repository: "National Archives", recordGroup: "59", lotFile: lot,
                  seriesName: "Office of the Secretariat Staff",
                  rawText: "Source: National Archives, RG 59, Office of the Secretariat Staff, Records of Edmund Muskie, 1980–1981, \(rest)",
                  citationEra: "structured")
        }
        let notes = [
            secretariat("d222", lot: "83D66", "Lot 83D66, Box 2, Memoranda 1980–1981. Confidential; Immediate; Exdis. Sent for information to Bangkok, Beijing, Canberra, Jakarta, Manila, Moscow, Singapore, and Tokyo."),
            secretariat("d277", lot: nil, "Box 2, Memoranda 1980–1981. Secret; Nodis. Drafted by Frank C. Bennett (EA/ANZ) on June 16 and concurred in by Holbrooke."),
            secretariat("d279", lot: "83D66", "Lot 83D66, Box 3, Memcons: October–December 1980. Secret; Exdis. Drafted by Bennett (EA/ANZ) on October 8; concurred in by Holbrooke, Newsom, McCall, and Bartholomew."),
        ]
        let model = await TripPacketBuilder.build(
            documents: notes.map { ($0.volumeId, $0.documentId) }, researchQuestion: nil, dataSource: Stub(sources: notes))
        try #require(model.targets.count == 1)
        let target = model.targets[0]
        #expect(target.key == "coll|National Archives|Office of the Secretariat Staff")
        #expect(target.label == "Office of the Secretariat Staff, RG 59, National Archives", "got «\(target.label)»")
        #expect(target.lots.map(\.lotAsPrinted) == ["83D66"])
        #expect(target.lots.first?.resolution != nil, "fixture guard: the shipped index must still resolve 83D66")
        #expect(target.lots.first?.resolution
                == ArchivalResolver.documentResolution(lotFile: "83D66", indexes: TripPacketIndexes.bundled.archival))
        #expect(target.resolution == nil, "a lot two of three documents cite is not the target's own")
        // The boxes stand with what their notes cite: a box 2 of the lot, and one of a note that names no lot.
        #expect(target.lots.first?.boxes == [.init(words: "Records of Edmund Muskie, 1980–1981", boxes: ["2", "3"])])
        #expect(target.boxes == [.init(words: "Records of Edmund Muskie, 1980–1981", boxes: ["2"])])
    }

    /// The lot's spellings fold as the bundled lookups fold them, so `83D066` and `83D66` are one
    /// lot, and every document citing it makes it the target's own.
    @MainActor
    @Test("Two spellings of one lot are one lot")
    func lotSpellingsFoldAsTheLookupsFold() async throws {
        func muskie(_ volume: String, _ document: String, lot: String, raw: String)
            -> CollectionGeneratedBlocks.SourceRecord {
            .init(volumeId: volume, documentId: document, repository: "National Archives",
                  recordGroup: "59", lotFile: lot, seriesName: "Subject Files of Edmund S. Muskie",
                  rawText: raw, citationEra: "structured")
        }
        let stub = Stub(sources: [
            muskie("frus1977-80v21", "d152", lot: "83D66", raw: "Source: National Archives, RG 59, Subject Files of Edmund S. Muskie, 1963–1981, Lot 83D66, Box 2, unlabeled folder. Secret; Immediate; Exdis.Sent for information to Athens, Bonn, Nicosia, Madrid, USNATO, USNMR SHAPE, USDOCOSouth Naples, and USUN. In a covering note to L. Paul Bremer, III (S/S), John H. Kelly (S/S–S) commented: “The Secretary said we would look into what could be done on Turkish debt rescheduling.” (Ibid.) Muskie was in Ankara June 24–26 for the NATO Ministerial meeting."),
            muskie("frus1977-80v29", "d271", lot: "83D066", raw: "Source: National Archives, RG 59, Subject Files of Edmund S. Muskie, 1963–1981, Lot 83D066, Box 2, Memoranda 1980–1981. Confidential; Priority. Drafted by Wyrough, cleared by Bremer, and approved by Bowdler."),
        ])
        let model = await TripPacketBuilder.build(
            documents: [("frus1977-80v21", "d152"), ("frus1977-80v29", "d271")],
            researchQuestion: nil, dataSource: stub)
        let target = try #require(model.targets.first)
        #expect(target.lots.isEmpty, "two spellings were read as two lots: \(target.lots.map(\.lotAsPrinted))")
        #expect(target.label == "Subject Files of Edmund S. Muskie, Lot 83D66, RG 59, National Archives")
        #expect(target.resolution
                == ArchivalResolver.documentResolution(lotFile: "83D66", indexes: TripPacketIndexes.bundled.archival))
        #expect(target.resolution != nil, "fixture guard: the shipped index must still resolve 83D66")
    }

    /// Source Explorer's record-group rule (#1589), one fixture each way: a Washington National
    /// Records Center note of RG 330 that names a State lot as another copy prints no State series,
    /// and an RG 59 note of the same lot does.
    @MainActor
    @Test("A lot cited through the National Archives is answered under the record group its note names")
    func lotIsAnsweredUnderTheCitedRecordGroup() async throws {
        let rg330 = CollectionGeneratedBlocks.SourceRecord(
            volumeId: "frus1961-63v07", documentId: "d95", repository: "National Archives",
            recordGroup: "330", lotFile: "66 D 204", seriesName: "OSD Files: FRC 65 A 3464",
            rawText: "Source: Washington National Records Center, RG 330, OSD Files: FRC 65 A 3464, Atomic 400.112, 8 Apr 61 (Jun-Nov 61). Top Secret. Another copy is in Department of State, Presidential Correspondence: Lot 66 D 204, Macmillan - Kennedy 1960-1961.",
            citationEra: "structured")
        let rg59 = CollectionGeneratedBlocks.SourceRecord(
            volumeId: "frus1964-68v12", documentId: "d229", repository: "National Archives",
            recordGroup: "59", lotFile: "66 D 204", seriesName: "Presidential Correspondence:",
            rawText: "Source: National Archives and Records Administration, RG 59, Presidential Correspondence: Lot 66 D 204. Confidential. The message was transmitted by the British Embassy on June 23.",
            citationEra: "structured")
        let shipped = try #require(ArchivalResolver.documentResolution(lotFile: "66 D 204",
                                                                       indexes: TripPacketIndexes.bundled.archival),
                                   "fixture guard: the shipped index must still resolve 66 D 204")
        try #require(shipped.recordGroup == "59")
        for (record, answered) in [(rg330, false), (rg59, true)] {
            let model = await TripPacketBuilder.build(
                documents: [(record.volumeId, record.documentId)], researchQuestion: nil,
                dataSource: Stub(sources: [record]))
            let target = try #require(model.targets.first)
            #expect((target.resolution != nil) == answered, """
                \(record.volumeId)/\(record.documentId), RG \(record.recordGroup ?? ""): \
                «\(target.recordsLine ?? "no records line")»
                """)
        }
    }

    /// The rule's conjuncts, one fixture each, against injected claimants.
    @Test("A lot's claimants are read under the record group its notes name")
    func claimantsAreReadUnderTheCitedRecordGroup() {
        let claimants: (String) -> [LotClaimant]? = { lot in
            guard lot == "80D212" else { return nil }
            return [LotClaimant(naId: "1", title: "Files on Select NSSMs", recordGroup: "59",
                                hmsMlrEntryNumbers: nil, dateRange: nil, evidence: "controlNumber"),
                    LotClaimant(naId: "2", title: "NSSM Files", recordGroup: "RG 59",
                                hmsMlrEntryNumbers: nil, dateRange: nil, evidence: "controlNumber")]
        }
        func line(_ cited: Set<String>) -> TripPacketModel.TargetRestriction? {
            TripPacketModel.restriction(resolution: nil, lotAsPrinted: "80D212",
                                        citedRecordGroups: cited, facts: { _ in nil },
                                        claimants: claimants)
        }
        #expect(line([])?.claimantCount == 2, "a lot file's notes name no record group")
        #expect(line(["59"])?.claimantCount == 2)
        #expect(line(["330"]) == nil, "a note of another record group naming a State lot")
        #expect(line(["59", "330"]) == nil, "one series is never held under two record groups")
        typealias M = TripPacketModel
        #expect(M.lotFact(heldUnder: "RG-59", answers: ["59"]))
        #expect(M.lotFact(heldUnder: nil, answers: []))
        #expect(!M.lotFact(heldUnder: nil, answers: ["59"]), "a fact of no stated record group")
    }

    /// The Commission to Negotiate Peace's own file, Record Group 256, by class (L72, the owner's answer of 2026-11-29,
    /// "By class"): one target per class, keyed with its record group, `rg256|184.01102`, named "Paris Peace Conference
    /// Records, 184.01102 (RG 256)", answered by RG 256's General Records (NAID 638859), with their Index (NAID 638858)
    /// and microfilm M820 named in its row. Until 77 each note was a target of its own, keyed on its text; and the
    /// Commission's `861.00` is a target apart from the Department's.
    @MainActor
    @Test("The Paris Peace Conference's own file is a target per class, keyed with RG 256 (L72)")
    func parisPeaceConferenceTargetsByClass() async throws {
        func paris(_ document: String, _ number: String) -> CollectionGeneratedBlocks.SourceRecord {
            record("frus1919Parisv01", document, era: "decimal", repository: "Department of State",
                   series: "Paris Peace Conf. \(number)", rg: "256", rawText: "Paris Peace Conf. \(number): Telegram")
        }
        let stub = Stub(sources: [
            paris("d200", "184.01102/146"), paris("d201", "184.01102/147"), paris("d107", "184/17"),
            paris("d300", "861.00/52"),
            record("frus1919Russia", "d10", era: "decimal", repository: "Department of State", series: "861.00/4567",
                   rawText: "Department of State, Central Files, 861.00/4567"),
        ])
        let model = await TripPacketBuilder.build(
            documents: stub.sources.map { ($0.volumeId, $0.documentId) }, researchQuestion: nil, dataSource: stub)
        let byKey = Dictionary(model.targets.map { ($0.key, $0) }, uniquingKeysWith: { first, _ in first })
        #expect(Set(byKey.keys) == ["rg256|184.01102", "rg256|184", "rg256|861.00", "class|861.00"],
                "\(byKey.keys.sorted())")
        let target = try #require(byKey["rg256|184.01102"])
        #expect(target.label == "Paris Peace Conference Records, 184.01102 (RG 256)")
        #expect(target.form.rawValue == "parisPeaceConference")
        #expect(target.drawnFrom.count == 2)
        #expect(target.resolution?.naId == "638859" && target.resolution?.recordGroup == "256")
        #expect(target.recordsLine == "RG 256 · General Records · NAID 638859 · 1918–1931")
        #expect(byKey["class|861.00"]?.label == "Central Decimal File 861.00")
        let rows = TripPacketExporter(model: model, projectName: "Paris").targetRows(target).joined(separator: "\n")
        #expect(rows.contains("638858") && rows.contains("M820"), "\(rows)")
    }

    /// The Numerical File's case numbers (L72, the owner's answer of 2026-11-29, "Take L72's picks", D): one target per
    /// case, `nf|4478`, "Numerical File, case 4478", answered by the Numerical File's series (NAID 654171). Until 77 each
    /// note was a target of its own, keyed on its text.
    @MainActor
    @Test("The Numerical File's case numbers are a target per case (L72)")
    func numericalFileCaseTargets() async throws {
        let stub = Stub(sources: [
            record("frus1907p1", "d10", era: "decimal", repository: "Department of State", series: "4478/1",
                   rawText: "File No. 4478/1."),
            record("frus1907p1", "d11", era: "decimal", repository: "Department of State", series: "4478/2",
                   rawText: "File No. 4478/2."),
        ])
        let model = await TripPacketBuilder.build(
            documents: stub.sources.map { ($0.volumeId, $0.documentId) }, researchQuestion: nil, dataSource: stub)
        #expect(model.targets.map(\.key) == ["nf|4478"], "\(model.targets.map(\.key))")
        let target = try #require(model.targets.first)
        #expect(target.label == "Numerical File, case 4478")
        #expect(target.form.rawValue == "numericalFileCase")
        #expect(target.drawnFrom.count == 2)
        #expect(target.resolution?.naId == "654171")
        // The whole line, which gave the years twice once the series' facts had them (row L175). 2,431 documents of 1907 to 1911
        // have such a target.
        #expect(target.recordsLine == "RG 59 · Numerical File, 1906–1910 · NAID 654171")
        #expect(model.groups.map(\.recordsLine) == [target.recordsLine], "a group's line is the target's")
    }

    /// The years are left off only where the title ends with them. A host that has no facts for the series gives none, and the title
    /// still has its own.
    @MainActor
    @Test("A records line gives a series' years once")
    func recordsLineGivesTheYearsOnce() {
        let numerical = TripPacketBuilder.numericalFileResolution
        let line = "RG 59 · Numerical File, 1906–1910 · NAID 654171"
        #expect(TripPacketModel.recordsLine(resolution: numerical, seriesYears: "1906–1910") == line)
        #expect(TripPacketModel.recordsLine(resolution: numerical, seriesYears: nil) == line)
        // Years other than the title's are worth saying, and so are those of a title that has none.
        #expect(TripPacketModel.recordsLine(resolution: numerical, seriesYears: "1906–1912") == line + " · 1906–1912")
        #expect(TripPacketModel.recordsLine(resolution: ParisPeaceRecords.generalRecordsResolution, seriesYears: "1918–1931")
                == "RG 256 · General Records · NAID 638859 · 1918–1931")
        #expect(TripPacketModel.recordsLine(resolution: nil, seriesYears: "1906–1910") == nil)
    }

    /// A plan row stored on a class's old spelling answers for the class's one spelling (L72, the owner's answer of
    /// 2026-11-29, "As proposed", for the 264 classes stored two or three ways): the row's tier, note and exclusion
    /// follow the class, as a row on a class that got its dash back does (index version 69).
    @Test("A stored row on a class's old spelling answers for its one spelling (L72)")
    func storedSpellingFollowsTheClass() {
        typealias K = ArchiveVisitTargetKeys
        #expect(K.sameTarget(stored: "class|760d.61", derived: "class|760D.61"))
        #expect(K.sameTarget(stored: "class|462.00-R", derived: "class|462.00R"))
        #expect(K.sameTarget(stored: "class|740.0011EW", derived: "class|740.0011-EW"))
        #expect(K.sameTarget(stored: "class|740.00.119", derived: "class|740.00119"))
        #expect(!K.sameTarget(stored: "class|760d.61", derived: "class|760D.62"))
        // L72 left a word's letters as printed, and this line held the stored row apart too. L105 (#2073) joins a
        // class's spellings whatever their case: `710.Tec` and `710.TEC` were two targets of `frus1945v09`'s visit.
        #expect(K.sameTarget(stored: "class|710.Consultation", derived: "class|710.CONSULTATION"))
    }

    // MARK: - A class spelled two ways (L105, #2073)

    /// A note of one of `volume`'s documents, worded through the Department, as a full index at version 77 stores
    /// it (`document_sources`, read 2026-12-05).
    private func departmentNote(_ volume: String, _ document: String, era: String, series: String,
                                _ rawText: String) -> CollectionGeneratedBlocks.SourceRecord {
        .init(volumeId: volume, documentId: document, repository: "Department of State", recordGroup: "59",
              lotFile: nil, seriesName: series, rawText: rawText, citationEra: era)
    }

    /// A footnote's central-file class, as a full index at version 77 stores it (`external_citations`, read
    /// 2026-12-05).
    private func citesClass(_ decimalClass: String, _ rawText: String, label: String) -> ExternalCitation {
        ExternalCitation(anchor: "centralFileClass", repository: "Department of State", collection: nil,
                         lotFile: nil, lotFileNorm: nil, fileId: nil, inherited: false, rawText: rawText,
                         noteOrdinal: 0, decimalClass: decimalClass, noteLabel: label)
    }

    /// `frus1964-68v01`'s Subject-Numeric file on South Vietnam's politics: d5's note prints `POL 27 VIET S`, as 105
    /// other notes and 89 footnote citations of the volume do, d93's prints `POL 27 VIET–S`, which the index stores
    /// as `POL 27 VIET-S`, and d10's footnote cites it as d5 does. A visit of the volume listed the file twice.
    @MainActor
    @Test("A Subject-Numeric file printed with a dash and with a space is one target (#2073)")
    func subjectNumericFileSpelledTwoWaysIsOneTarget() async throws {
        let stub = Stub(sources: [
            departmentNote("frus1964-68v01", "d5", era: "subject_numeric", series: "POL 27 VIET S",
                           "Source: Department of State, Central Files, POL 27 VIET S. Secret. A copy was sent to "
                               + "McGeorge Bundy. Rusk’s initials appear on the source text."),
            departmentNote("frus1964-68v01", "d93", era: "subject_numeric", series: "POL 27 VIET–S",
                           "Source: Department of State, Central Files, POL 27 VIET–S. Top Secret; Exdis. Transmitted "
                               + "as telegram 1803 from Saigon, which is the source text. Passed to the White House on "
                               + "receipt in the Department of State."),
        ], citations: [
            "frus1964-68v01/d10": [citesClass("POL 27 VIET S", "Department of State, Central Files, POL 27 VIET S",
                                              label: "2")],
        ])
        let model = await TripPacketBuilder.build(
            documents: [("frus1964-68v01", "d5"), ("frus1964-68v01", "d93"), ("frus1964-68v01", "d10")],
            researchQuestion: nil, dataSource: stub)
        #expect(model.targets.map(\.key) == ["class|POL 27 VIET S"], "\(model.targets.map(\.key))")
        let target = try #require(model.targets.first)
        #expect(target.label == TripPacketModel.Target.classLabel("POL 27 VIET S"))
        #expect(target.drawnFrom.map(\.documentId) == ["d5", "d93"])
        #expect(target.pointedAt.map(\.documentId) == ["d10"])
    }

    /// `frus1946v11`'s file on the European War's economic warfare, `740.00112A EW`: nine notes print it so, which
    /// the index stores as `740.00112A-EW`; d249's note prints `740.00112AEW` and d738's footnote 67
    /// `740.00112A.EW`, which it stores as `740.00112-AEW`. One target, under the spelling more of its rows print,
    /// with the footnote's claim inside it.
    @MainActor
    @Test("A decimal class whose dash falls in two places is one target, as most of its rows print it (#2073)")
    func decimalClassSpelledTwoWaysIsOneTarget() async throws {
        let stub = Stub(sources: [
            departmentNote("frus1946v11", "d53", era: "decimal", series: "740.00112A EW/2–1146",
                           "740.00112A EW/2–1146: Circular telegram"),
            departmentNote("frus1946v11", "d59", era: "decimal", series: "740.00112A EW/6–2246",
                           "740.00112A EW/6–2246"),
            departmentNote("frus1946v11", "d249", era: "decimal", series: "740.00112AEW/8–1646",
                           "740.00112AEW/8–1646: Airgram"),
            departmentNote("frus1946v11", "d257", era: "decimal", series: "740.00112A EW/8–1646",
                           "740.00112A EW/8–1646: Airgram"),
        ], citations: [
            "frus1946v11/d738": [citesClass("740.00112-AEW", "740.00112A.EW/5–1546", label: "67")],
        ])
        let documents = ["d53", "d59", "d249", "d257", "d738"].map { ("frus1946v11", $0) }
        let model = await TripPacketBuilder.build(documents: documents, researchQuestion: nil, dataSource: stub)
        #expect(model.targets.map(\.key) == ["class|740.00112A-EW"], "\(model.targets.map(\.key))")
        let target = try #require(model.targets.first)
        #expect(target.label == "Central Decimal File 740.00112A-EW")
        #expect(target.drawnFrom.map(\.documentId) == ["d53", "d59", "d249", "d257"])
        #expect(target.pointedAt.map { "\($0.documentId) fn \($0.footnoteLabel ?? "-")" } == ["d738 fn 67"])
    }

    /// `frus1937v02`'s personnel file `123.En3`, which two notes print so and d532's as `123EN3`: one class whatever
    /// its letters' case. The index keeps two letters together as printed (L72's one spelling), so it stores both.
    @MainActor
    @Test("A decimal class printed in two cases is one target (#2073)")
    func decimalClassInTwoCasesIsOneTarget() async throws {
        let stub = Stub(sources: [
            departmentNote("frus1937v02", "d465", era: "decimal", series: "123En3/560", "123En3/560: Telegram"),
            departmentNote("frus1937v02", "d532", era: "decimal", series: "123EN3/523", "123EN3/523: Telegram"),
            departmentNote("frus1937v02", "d570", era: "decimal", series: "123En3/568", "123En3/568: Telegram"),
        ])
        let model = await TripPacketBuilder.build(
            documents: ["d465", "d532", "d570"].map { ("frus1937v02", $0) }, researchQuestion: nil, dataSource: stub)
        #expect(model.targets.map(\.key) == ["class|123.En3"], "\(model.targets.map(\.key))")
        #expect(model.targets.first?.drawnFrom.map(\.documentId) == ["d465", "d532", "d570"])
    }

    /// The fold reads a class's case, and a dash or a space anywhere but between two digits, as printing: a stored
    /// row on either spelling answers for the one target, and a subdivision's number stays its own file.
    @Test("A stored row on another spelling of a class answers for its target, and a subdivision does not (#2073)")
    func storedRowOnAnotherSpellingAnswers() {
        typealias K = ArchiveVisitTargetKeys
        #expect(K.sameTarget(stored: "class|123.EN3", derived: "class|123.En3"))
        #expect(K.sameTarget(stored: "class|740.00112-AEW", derived: "class|740.00112A-EW"))
        #expect(K.sameTarget(stored: "class|POL 27 VIET-S", derived: "class|POL 27 VIET S"))
        #expect(K.sameTarget(stored: "class|POL CAMB-SVIET", derived: "class|POL CAMB-S VIET"))
        #expect(K.sameTarget(stored: "class|FT 13 2 US", derived: "class|FT 13-2 US"))
        #expect(!K.sameTarget(stored: "class|POL 1-2 THAI", derived: "class|POL 12 THAI"))
        #expect(!K.sameTarget(stored: "class|POL 2-3 INDON", derived: "class|POL 23 INDON"))
        #expect(!K.sameTarget(stored: "class|POL 1 US.USSR", derived: "class|POL 1 US-USSR"))
        #expect(!K.sameTarget(stored: "r|123.EN3", derived: "r|123.En3"), "a key on a note's text is the text")
        #expect(K.resolve(storedKeys: ["class|123.EN3", "class|740.00112-AEW"],
                          derivedKeys: ["class|123.En3", "class|740.00112A-EW", "class|123.En4"])
                == ["class|123.EN3": "class|123.En3", "class|740.00112-AEW": "class|740.00112A-EW"])
        #expect(K.classFold("POL 27 VIET–S") == K.classFold("POL 27 VIET S"), "an en dash is a dash")
    }

    /// The cross-reference graph's picker counts a class it draws under one spelling among a visit's targets when the
    /// visit lists it under the other.
    @MainActor
    @Test("The graph's picker counts a class a visit lists under its other spelling (#2073)")
    func graphPreviewCountsAClassUnderItsOtherSpelling() async {
        let stub = Stub(sources: [
            departmentNote("frus1937v02", "d465", era: "decimal", series: "123En3/560", "123En3/560: Telegram"),
            departmentNote("frus1937v02", "d570", era: "decimal", series: "123En3/568", "123En3/568: Telegram"),
        ])
        let documents = ["d465", "d570"].map { ("frus1937v02", $0) }
        let model = await TripPacketBuilder.build(documents: documents, researchQuestion: nil, dataSource: stub)
        let capture = CrossReferenceGraphCapture(
            documentKeys: documents.map { "\($0.0)/\($0.1)" }, pageCount: 0, documentsWithArchivalNodes: [],
            unitIds: [], classKeys: ["123.EN3"], depth: 1, dateWindow: nil)
        let preview = CrossReferenceGraphVisitPreview(model: model, capture: capture, indexedVolumeIds: ["frus1937v02"])
        #expect(preview.classesListed == 1)
    }
}
