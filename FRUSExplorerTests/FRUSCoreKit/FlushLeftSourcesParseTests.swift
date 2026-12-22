// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif

// MARK: - FlushLeftSourcesParseTests

/// The app's side of #668: a front-matter Sources list encoded as paragraphs.
///
/// ## The bug
/// The early-1950s volumes alternate a `<p rend="flushleft">` collection heading with an
/// ordinary description paragraph and use no `<list>`/`<item>` at all:
///
/// ```xml
/// <p rend="flushleft"><gloss target="#t_CFM1">CFM</gloss> Files, Lot M 88</p>
/// <p>Consolidated master collection of the records of conferences of heads of state…</p>
/// ```
///
/// Every one became `.prose`, so 14 volumes produced **zero** collection rows. Measured over
/// all 552 manifest volumes, the promotion adds **526 collection rows and removes none**.
///
/// ## Why this suite exists alongside the generator's
/// `SourcesParserDelegate` (here) and `VolumeSourcesExtractor` (the generator that builds
/// `volume-sources-index.json`) are **two separate implementations of one grammar**. The app
/// parses at index time; the generator builds the bundle the corpus browser reads. A volume
/// that resolves in one and not the other is exactly the split #668 reported, so the same
/// four fixtures are pinned on both sides. `VolumeSourcesIndexGeneratorTests`'
/// `FlushLeftSourcesTests` is the twin — change one, change both.
///
/// Version history:
///   1.0 — Session 2026-08-07: #668
///   1.1 — FRUSCoreKit, part 1: compiled by the package's FRUSCoreKitTests too, against FRUSCoreKit
///          alone; the index-version check, which reads `IndexingPipeline`, runs in the app's test
///          target only
@Suite("Paragraph-encoded front-matter sources (#668)")
struct FlushLeftSourcesParseTests {

    /// Parses a front-matter body through the **real** `parseVolumeFull` entry point, so the
    /// section detection, the delegate, and the promotion are all exercised together.
    private func rows(_ front: String) async throws -> [VolumeSourceEntry] {
        let dir = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("frus668-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = dir.appendingPathComponent("frus1951v05.xml")
        try """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>fixture</title></titleStmt>
          <publicationStmt><date when="1979">1979</date></publicationStmt>
          <sourceDesc><p>fixture</p></sourceDesc></fileDesc></teiHeader>
          <text><front>
        \(front)
          </front><body></body></text>
        </TEI>
        """.write(to: url, atomically: true, encoding: .utf8)
        return try await FRUSDocumentParser().parseVolumeFull(volumeURL: url).volumeSources
    }

    /// frus1951v05, reduced. The `<gloss>` in the first heading and the `xml:id` spelled
    /// `source` rather than `sources` are both verbatim from the volume.
    private let frus1951v05Shape = """
    <div type="section" subtype="sources" xml:id="source">
      <head>List of sources</head>
      <p>The principal source of documentation for this volume was the indexed central
         (decimal) files of the Department of State.</p>
      <p rend="flushleft"><gloss target="#t_CFM1">CFM</gloss> Files, Lot M 88</p>
      <p>Consolidated master collection of the records of conferences of heads of state.</p>
      <p rend="flushleft">PPS Files, Lot 64 D 563</p>
      <p>Files of the Policy Planning Staff.</p>
      <p rend="flushleft">S/S–NSC Files, Lot 63 D 351</p>
      <p>Serial and subject master file of National Security Council documents.</p>
    </div>
    """

    @Test("Flushleft headings become collection rows when the section has no items")
    func flushLeftHeadingsArePromoted() async throws {
        let items = try await rows(frus1951v05Shape).filter { $0.kind == .item }
        #expect(items.map(\.rawText) == ["CFM Files, Lot M 88",
                                         "PPS Files, Lot 64 D 563",
                                         "S/S–NSC Files, Lot 63 D 351"],
                Comment(rawValue: "got \(items.map(\.rawText))"))
    }

    /// The promoted rows must carry keys, or the promotion buys nothing — a collection row
    /// with no lot number resolves to nothing in Source Explorer, and `lotFileNorm` is what
    /// the archival-neighbour matcher joins on.
    @Test("Promoted rows carry their lot keys in canonical form")
    func promotedRowsCarryKeys() async throws {
        let items = try await rows(frus1951v05Shape).filter { $0.kind == .item }
        #expect(items.contains { $0.lotFileNorm == "64D563" },
                Comment(rawValue: "norms: \(items.map { $0.lotFileNorm ?? "-" })"))
    }

    /// The `<gloss>` wrapping `CFM` must not truncate the name.
    @Test("A <gloss> inside the heading keeps the collection name whole")
    func glossDoesNotTruncateTheName() async throws {
        let items = try await rows(frus1951v05Shape).filter { $0.kind == .item }
        #expect(items.first?.rawText.hasPrefix("CFM Files") == true,
                Comment(rawValue: "got \(items.first?.rawText ?? "no rows")"))
    }

    // MARK: - What must not be promoted

    /// The guard that leaves the 240 already-working volumes untouched **by construction**
    /// rather than by measurement: a section that emits any item row promotes nothing.
    @Test("A section with an item outline promotes no paragraph")
    func sectionWithItemsPromotesNothing() async throws {
        let all = try await rows("""
        <div type="section" subtype="sources" xml:id="sources">
          <head>Sources</head>
          <p rend="flushleft">A flushleft paragraph that is not a collection.</p>
          <list><item>RG 59, Central Files, Lot 70 D 150</item></list>
        </div>
        """)
        let items = all.filter { $0.kind == .item }
        #expect(items.count == 1, Comment(rawValue: "got \(items.map(\.rawText))"))
        #expect(items[0].rawText.contains("RG 59"))
        #expect(all.contains { $0.kind == .prose && $0.rawText.contains("not a collection") })
    }

    /// frus1950v07: 39 of its flushleft paragraphs are **books** under a `Published Sources`
    /// pseudo-heading. Promoting them would file a memoir as an archival collection. That
    /// volume spells the heading `<hi rend="smallcaps">`, not the usual `strong` — the
    /// heading test reads the paragraph's *text*, so both are caught.
    @Test("Books under a published pseudo-heading stay bibliography")
    func publishedSubtreeIsNotPromoted() async throws {
        let all = try await rows("""
        <div type="section" subtype="sources" xml:id="sources">
          <head>Note on sources</head>
          <p rend="flushleft">Korean Conflict Files, Lot 55 D 128</p>
          <p>A special historical collection.</p>
          <p rend="center"><hi rend="smallcaps">Published Sources</hi></p>
          <p rend="flushleft">Dean Acheson, Present at the Creation (New York, Norton, 1969).</p>
          <p rend="flushleft">John M. Allison, Ambassador from the Prairie (Boston, 1973).</p>
        </div>
        """)
        let items = all.filter { $0.kind == .item }
        #expect(items.count == 1, Comment(rawValue: "promoted: \(items.map(\.rawText))"))
        #expect(items[0].rawText.contains("Korean Conflict"))
        #expect(all.contains { $0.kind == .bibliography && $0.rawText.contains("Acheson") },
                "the memoir lost its bibliography kind")
    }

    /// frus1969-76v34/v36: a whole section whose `<head>` marks it a bibliography, its books
    /// encoded as flushleft paragraphs with no `<item>` in sight. Promotion there would turn
    /// the volume's whole reading list into archival collections.
    @Test("A whole published-sources section promotes nothing")
    func publishedSectionHeadIsNotPromoted() async throws {
        let items = try await rows("""
        <div type="section" subtype="sources" xml:id="published">
          <head>Published sources</head>
          <p rend="flushleft">Henry Kissinger, White House Years (Boston, Little Brown, 1979).</p>
          <p rend="flushleft">Richard Nixon, RN: The Memoirs of Richard Nixon (New York, 1978).</p>
        </div>
        """).filter { $0.kind == .item }
        #expect(items.isEmpty, Comment(rawValue: "promoted books: \(items.map(\.rawText))"))
    }

    /// The series' boilerplate section titles, which three volumes write as flushleft
    /// paragraphs. Measured over the promoted corpus: **6 of 30,920 item rows begin
    /// `Sources for `, and all six are these titles** — the exclusion is exact rather than
    /// approximate, and costs no real collection.
    @Test("Boilerplate section titles are not collections")
    func sectionTitlesAreNotPromoted() async throws {
        let items = try await rows("""
        <div type="section" subtype="sources" xml:id="sources">
          <head>Sources</head>
          <p rend="flushleft">Sources for the Foreign Relations Series</p>
          <p>The Foreign Relations statute requires that the published record …</p>
          <p rend="flushleft">Sources for Foreign Relations, 1952–1954, Guatemala</p>
          <p>This retrospective volume is a documentary history of PBSUCCESS.</p>
          <p rend="flushleft">Guatemala Collection, Job 79–01025A</p>
          <p>Records of the Directorate of Operations.</p>
        </div>
        """).filter { $0.kind == .item }
        #expect(items.map(\.rawText) == ["Guatemala Collection, Job 79–01025A"],
                Comment(rawValue: "got \(items.map(\.rawText))"))
    }

    /// The index version must move with the parse output, or the owner's store keeps the
    /// old empty rows and none of this is visible.
    @Test("The change is carried by an index-version bump")
    func indexVersionMovedWithTheParse() {
        #expect(IndexingPipeline.currentDateIndexVersion >= 34,
                "parse output changed without bumping currentDateIndexVersion")
    }
}

// MARK: - #668 follow-up: the owner's report against the shipped v34

/// The two defects the owner found after #725 shipped, both reproduced from the live index.
///
/// ## 1. A long book citation closed the published subtree
/// `proseKind`'s narrative-exit rule ends a published-works run when a paragraph runs past
/// 200 characters, on the reasoning that a volume can resume narrative after its book list.
/// **frus1950v07's `S. L. A. Marshall, The River and the Gauntlet …` is 208 characters** —
/// eight over — so the run closed there and the **16 books after it were promoted to
/// archival collections**, each with a catalog-resolution affordance. frus1952-54Guat lost
/// its last published row the same way, at 207.
///
/// Before #725 those rows were merely misfiled as prose; the promotion turned a cosmetic
/// misclassification into a wrong archival claim, which is this project's worst defect
/// class. A **flushleft paragraph is a list entry by definition** and can never be the
/// narrative that ends the list, so it no longer triggers the exit.
///
/// This also restores parity with `VolumeSourcesExtractor`, which has no narrative-exit rule
/// and therefore never had the bug: measured over all 552 volumes it promoted 0 rows in
/// frus1950v07 while the app promoted 16.
///
/// ## 2. Descriptions were divorced from their collections
/// The browser groups rows by `kind`, so a promoted collection landed under "Archival
/// Collections" and its description paragraph under "About These Sources" — the two halves
/// of one entry in different sections of the screen. `note` carries the description on the
/// collection row.
///
/// Version history:
///   1.0 — Session 2026-08-07: #668 follow-up
///   1.1 — FRUSCoreKit, part 1: compiled by the package's FRUSCoreKitTests too, against FRUSCoreKit
///          alone; the index-version check, which reads `IndexingPipeline`, runs in the app's test
///          target only
@Suite("Paragraph-encoded sources — owner report on v34 (#668)")
struct FlushLeftSourcesFollowUpTests {

    private func rows(_ front: String) async throws -> [VolumeSourceEntry] {
        let dir = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("frus668b-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = dir.appendingPathComponent("frus1950v07.xml")
        try """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>fixture</title></titleStmt>
          <publicationStmt><date when="1976">1976</date></publicationStmt>
          <sourceDesc><p>fixture</p></sourceDesc></fileDesc></teiHeader>
          <text><front>
        \(front)
          </front><body></body></text>
        </TEI>
        """.write(to: url, atomically: true, encoding: .utf8)
        return try await FRUSDocumentParser().parseVolumeFull(volumeURL: url).volumeSources
    }

    /// The 208-character citation, verbatim from frus1950v07, and the two books that
    /// followed it into the wrong section.
    private let longBookShape = """
    <div type="section" subtype="sources" xml:id="sources">
      <head>Note on sources</head>
      <p rend="center"><hi rend="smallcaps">Published Sources</hi></p>
      <p rend="flushleft">Douglas MacArthur, Reminiscences (New York, McGraw-Hill Book Company, 1964).</p>
      <p rend="flushleft">S. L. A. Marshall, The River and the Gauntlet: Defeat of the Eighth Army by the \
    Chinese Communist Forces, November, 1950, in the Battle of the Chongchon River, Korea (New York, \
    William Morrow and Company, 1953).</p>
      <p rend="flushleft">David Rees, Korea: The Limited War (New York, St. Martin's Press, 1964).</p>
      <p rend="flushleft">Matthew Ridgway, The Korean War (Garden City, N.Y., Doubleday, 1967).</p>
    </div>
    """

    @Test("A long book citation does not close the published list")
    func longCitationDoesNotEndTheBookList() async throws {
        let all = try await rows(longBookShape)
        // Fixture guard: the citation really is over the 200 characters that ended the list until
        // index version 81, or this test passes for the wrong reason.
        let marshall = try #require(all.first { $0.rawText.hasPrefix("S. L. A. Marshall") })
        #expect(marshall.rawText.count > 200,
                Comment(rawValue: "fixture no longer trips the threshold: \(marshall.rawText.count)"))

        #expect(all.allSatisfy { $0.kind != .item },
                Comment(rawValue: "books promoted: \(all.filter { $0.kind == .item }.map(\.rawText))"))
        #expect(all.filter { $0.kind == .bibliography }.count == 4,
                Comment(rawValue: "kinds: \(all.map { "\($0.kind)" })"))
    }

    /// A volume that goes on to something else after its book list gives it a division of its own, as
    /// frus1964-68v06 gives its note on covert actions, and that ends the list. Until index version 81 a
    /// paragraph over 200 characters ended it, whatever it was (decision 1154).
    @Test("A division of its own ends the published list, and a long paragraph doesn't")
    func aDivisionOfItsOwnEndsTheList() async throws {
        let narrative = "The Department of State also drew on a substantial body of covert-action documentation for "
            + "this volume, which is described at length in the paragraphs that follow and which does not form part of "
            + "the published bibliography above; the editors have noted its provenance wherever it bears on the record."
        #expect(narrative.count > 200)
        func kinds(_ body: String) async throws -> [String] {
            try await rows("""
            <div type="section" subtype="sources" xml:id="sources">
              <head>Sources</head>
              <p>Published Sources</p>
              <p rend="flushleft">David Rees, Korea: The Limited War (New York, St. Martin's Press, 1964).</p>
              \(body)
            </div>
            """).map { "\($0.kind): \($0.rawText.prefix(17))" }
        }
        let after = "<p>\(narrative)</p><p rend=\"flushleft\">Conference Files, Lot 59 D 95</p>"
        #expect(try await kinds(after)
                == ["prose: Published Sources", "bibliography: David Rees, Korea", "bibliography: The Department of",
                    "bibliography: Conference Files,"])
        #expect(try await kinds("<div type=\"section\" subtype=\"note-on-covert-actions\">\(after)</div>")
                == ["prose: Published Sources", "bibliography: David Rees, Korea", "prose: The Department of",
                    "item: Conference Files,"])
    }

    // MARK: - The description belongs to its collection

    private let frus1951v05Shape = """
    <div type="section" subtype="sources" xml:id="source">
      <head>List of sources</head>
      <p>The principal source of documentation for this volume was the indexed central files.</p>
      <p rend="flushleft"><gloss target="#t_CFM1">CFM</gloss> Files, Lot M 88</p>
      <p>Consolidated master collection of the records of conferences of heads of state.</p>
      <p rend="flushleft">PPS Files, Lot 64 D 563</p>
      <p>Files of the Policy Planning Staff.</p>
    </div>
    """

    @Test("Each collection carries the description that follows it")
    func descriptionsRideOnTheirCollection() async throws {
        let items = try await rows(frus1951v05Shape).filter { $0.kind == .item }
        #expect(items.count == 2)
        #expect(items.first?.note == "Consolidated master collection of the records of conferences of heads of state.",
                Comment(rawValue: "note: \(items.first?.note ?? "nil")"))
        #expect(items.last?.note == "Files of the Policy Planning Staff.")
    }

    /// Absorbed descriptions must leave the prose list, or the volume shows each one twice —
    /// once on its collection and once under "About These Sources".
    @Test("An absorbed description is no longer a separate prose row")
    func absorbedDescriptionsLeaveTheProseList() async throws {
        let all = try await rows(frus1951v05Shape)
        let prose = all.filter { $0.kind == .prose }
        #expect(prose.count == 1, Comment(rawValue: "prose rows: \(prose.map(\.rawText))"))
        #expect(prose[0].rawText.hasPrefix("The principal source"))
        #expect(all.map { "\($0.kind)" } == ["prose", "item", "item"],
                Comment(rawValue: "kinds: \(all.map { "\($0.kind)" })"))
    }

    /// The description must not reach the key extraction: `rawText` is what the lot and
    /// record-group grammars read, and a paragraph of narrative would both bury the
    /// collection name and hand them spurious matches.
    @Test("The description stays out of the collection's keys")
    func descriptionDoesNotPolluteKeys() async throws {
        let items = try await rows(frus1951v05Shape).filter { $0.kind == .item }
        #expect(items.first?.rawText == "CFM Files, Lot M 88")
        #expect(items.last?.lotFileNorm == "64D563")
    }

    /// Consecutive headings have no description between them, and must not absorb each
    /// other — the book-list shape, where every row is flushleft.
    @Test("A heading does not absorb the next heading")
    func consecutiveHeadingsDoNotAbsorb() async throws {
        let items = try await rows("""
        <div type="section" subtype="sources" xml:id="sources">
          <head>List of sources</head>
          <p rend="flushleft">CFM Files, Lot M 88</p>
          <p rend="flushleft">Conference Files, Lot 59 D 95</p>
        </div>
        """).filter { $0.kind == .item }
        #expect(items.map(\.rawText) == ["CFM Files, Lot M 88", "Conference Files, Lot 59 D 95"])
        #expect(items.allSatisfy { $0.note == nil },
                Comment(rawValue: "notes: \(items.map { $0.note ?? "nil" })"))
    }

    @Test("The follow-up is carried by its own index-version bump")
    func indexVersionMovedAgain() {
        #expect(IndexingPipeline.currentDateIndexVersion >= 35,
                "parse output changed again without bumping currentDateIndexVersion")
    }
}

// MARK: - #668 follow-up 2: repository headings and the library route

/// The owner's second report against the reindexed store: frus1952-54Guat's Eisenhower Library
/// collections did not resolve, though the #681 harvest holds them.
///
/// Two independent gaps, both measured before either was written:
///
/// 1. **The repository never reached the rows that need it.** `repository` is inherited from
///    ancestor *items* in a `<list>` outline; promoted paragraphs are all depth 0 with no
///    ancestors, so only the row naming the library in its own text carried one. Measured over
///    the reindexed store, **541 keyless promoted rows across 8 volumes** sit under a repository
///    heading (frus1969-76ve13 266, v34 51, frus1981-88v10 50, frus1950-55Intel 50, …).
/// 2. **`frontMatterResolution` never asked the library catalogue.** It consulted the lot index
///    and the record-group headers and nothing else; the presidential-library bundle was wired
///    into Source Explorer's document route in #710 and no further.
///
/// Version history:
///   1.0 — Session 2026-08-07: #668 follow-up 2
///   1.1 — FRUSCoreKit, part 1: compiled by the package's FRUSCoreKitTests too, against FRUSCoreKit
///          alone; the library route's five tests, which call the app's `ArchivalResolver`, run in
///          the app's test target only
@Suite("Repository headings in a flat sources list (#668)")
struct FlatSourcesRepositoryHeadingTests {

    private func rows(_ front: String) async throws -> [VolumeSourceEntry] {
        let dir = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("frus668c-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = dir.appendingPathComponent("frus1952-54Guat.xml")
        try """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>fixture</title></titleStmt>
          <publicationStmt><date when="2003">2003</date></publicationStmt>
          <sourceDesc><p>fixture</p></sourceDesc></fileDesc></teiHeader>
          <text><front>
        \(front)
          </front><body></body></text>
        </TEI>
        """.write(to: url, atomically: true, encoding: .utf8)
        return try await FRUSDocumentParser().parseVolumeFull(volumeURL: url).volumeSources
    }

    /// frus1952-54Guat's unpublished list, reduced — two repository headings and their children.
    private let guatShape = """
    <div type="section" subtype="sources" xml:id="sources">
      <head>Sources</head>
      <p>Unpublished Sources</p>
      <p rend="flushleft">Central Intelligence Agency, Langley, Virginia</p>
      <p rend="flushleft">Guatemala Collection, Job 79–01025A</p>
      <p rend="flushleft">Dwight D. Eisenhower Library, Abilene, Kansas</p>
      <p rend="flushleft">John Foster Dulles Papers</p>
      <p rend="flushleft">Ann Whitman File</p>
      <p rend="flushleft">James C. Hagerty Papers</p>
    </div>
    """

    @Test("A repository row becomes the heading for the rows after it")
    func repositoryRowsBecomeHeadings() async throws {
        let items = try await rows(guatShape).filter { $0.kind == .item }
        #expect(items.map(\.isHeading) == [true, false, true, false, false, false],
                Comment(rawValue: "headings: \(items.map { "\($0.rawText.prefix(24)):\($0.isHeading)" })"))
        #expect(items.map(\.depth) == [0, 1, 0, 1, 1, 1],
                Comment(rawValue: "depths: \(items.map(\.depth))"))
    }

    /// The point of the heading: its children inherit the repository, which is what a library
    /// collection needs before it can resolve at all.
    @Test("Children inherit their repository from the heading")
    func childrenInheritTheRepository() async throws {
        let items = try await rows(guatShape).filter { $0.kind == .item }
        let dulles = try #require(items.first { $0.rawText == "John Foster Dulles Papers" })
        #expect(dulles.repository == "Eisenhower Library",
                Comment(rawValue: "got \(dulles.repository ?? "nil")"))
        let guatemala = try #require(items.first { $0.rawText.hasPrefix("Guatemala Collection") })
        #expect(guatemala.repository == "Central Intelligence Agency")
    }

    /// A lot-bearing row is a collection even when its text contains a repository keyword, or
    /// every `Department of State … Files, Lot 57 D 688` row would become a heading and swallow
    /// the lots after it.
    @Test("A lot-bearing row is never a repository heading")
    func lotRowsAreNotHeadings() async throws {
        let items = try await rows("""
        <div type="section" subtype="sources" xml:id="source">
          <head>List of sources</head>
          <p rend="flushleft">Department of State Atomic Energy Files, Lot 57 D 688</p>
          <p rend="flushleft">PPS Files, Lot 64 D 563</p>
        </div>
        """).filter { $0.kind == .item }
        #expect(items.allSatisfy { !$0.isHeading },
                Comment(rawValue: "headings: \(items.map { "\($0.rawText.prefix(30)):\($0.isHeading)" })"))
        #expect(items.allSatisfy { $0.depth == 0 })
        #expect(items.last?.lotFileNorm == "64D563")
    }

    // MARK: - The library route

    /// The two collections the owner's harvest holds, resolved through the **real** bundled
    /// catalogue and the **real** matcher.
    @Test("An Eisenhower Library collection resolves to its catalog record")
    func libraryCollectionsResolve() async throws {
        try #require(PresidentialLibraryIndexStore.shared != nil,
                     "presidential-library-catalog.json must be bundled")
        let dulles = try #require(ArchivalResolver.libraryResolution(
            repository: "Eisenhower Library", entryText: "John Foster Dulles Papers",
            index: PresidentialLibraryIndexStore.shared))
        #expect(dulles.naId == "580942", Comment(rawValue: "got \(dulles.naId)"))
        #expect(dulles.matchType == "library")

        let hagerty = try #require(ArchivalResolver.libraryResolution(
            repository: "Eisenhower Library", entryText: "James C. Hagerty Papers",
            index: PresidentialLibraryIndexStore.shared))
        #expect(hagerty.naId == "581740", Comment(rawValue: "got \(hagerty.naId)"))
    }

    /// **The trap this route exists to avoid.** `Ann Whitman File` is the common name for the
    /// Eisenhower Papers as President; the catalogue separately holds `Ann C. Whitman Papers`
    /// (NAID 643447), a different body of records. A looser title rule would hand a researcher
    /// a real NARA record for the wrong papers — the worst defect class this project has.
    @Test("Ann Whitman File does not resolve to Ann C. Whitman Papers")
    func annWhitmanFileIsNotAnnWhitmanPapers() async throws {
        let hit = ArchivalResolver.libraryResolution(
            repository: "Eisenhower Library", entryText: "Ann Whitman File",
            index: PresidentialLibraryIndexStore.shared)
        #expect(hit == nil, Comment(rawValue: "resolved to \(hit?.title ?? "-") (\(hit?.naId ?? "-"))"))
    }

    /// The row names a **collection**, so the match is asked for a collection and nothing else.
    ///
    /// Asking it to match the same text as a *series* as well looks harmless and is not:
    /// **57 collections in the bundled catalogue carry a series of their own name** — `Evelyn
    /// Wight Allen Papers` is collection 1137 and series 187083 — and for every one of them the
    /// match would answer `.series`, which this route refuses, so the row would resolve to
    /// nothing instead of to its collection record. Found by a surviving mutation; the fixture
    /// below is one of the 57.
    @Test("A collection whose own name is also one of its series still resolves")
    func collectionSharingASeriesNameStillResolves() {
        let hit = ArchivalResolver.libraryResolution(
            repository: "Hoover Library", entryText: "Evelyn Wight Allen Papers",
            index: PresidentialLibraryIndexStore.shared)
        #expect(hit?.naId == "1137", Comment(rawValue: "got \(hit?.naId ?? "nil")"))
    }

    /// Without a repository the route cannot run, which is exactly why gap 1 had to be fixed
    /// before gap 2 could pay off.
    @Test("No repository, no library resolution")
    func repositoryIsRequired() {
        #expect(ArchivalResolver.libraryResolution(
            repository: nil, entryText: "John Foster Dulles Papers",
            index: PresidentialLibraryIndexStore.shared) == nil)
        #expect(ArchivalResolver.libraryResolution(
            repository: "", entryText: "John Foster Dulles Papers",
            index: PresidentialLibraryIndexStore.shared) == nil)
    }

    /// End to end: the parse gives the row its repository, and the resolver turns it into a
    /// catalog record. Neither half is useful alone.
    @Test("A parsed front-matter row resolves through the front-matter entry point")
    func endToEndFromParseToResolution() async throws {
        let items = try await rows(guatShape).filter { $0.kind == .item }
        let dulles = try #require(items.first { $0.rawText == "John Foster Dulles Papers" })
        let resolution = ArchivalResolver.frontMatterResolution(
            recordGroup: dulles.recordGroup, lotFile: dulles.lotFile,
            entryText: dulles.rawText, repository: dulles.repository,
            centralFiles: CentralFilesIndexStore.shared, volumeSources: VolumeSourcesIndexStore.shared,
            claimants: LotClaimantsIndexStore.shared, presidentialLibrary: PresidentialLibraryIndexStore.shared)
        #expect(resolution?.naId == "580942",
                Comment(rawValue: "got \(resolution?.naId ?? "nil")"))
    }
}

// MARK: - SiblingHeadingAndApparatusParseTests

/// The app's side of #1466 and #1469: an `<item>` Sources list whose repository is printed as a
/// childless item BEFORE its collections, and a Sources division that encloses the volume's List of
/// Abbreviations and List of Persons.
///
/// ## Why the app parser changes too
/// #1466 was filed against the authority generator, but the app's `SourcesParserDelegate` had the
/// same ancestors-only inheritance, so the Whitman File row in frus1952-54v12p1 stored no
/// repository. With the regenerated authority's repository-less duplicate gone, that row's lookup
/// would have had no `txt:|whitman file` to land on; carrying the heading here keys it to the
/// Eisenhower Library record instead, the one the generator now files the same row under. #1469's
/// nested lists were stored as source rows (bold headings for frus1955-57v13, bibliography for
/// frus1964-68v06). Both change stored `volume_sources` rows, so both ride index v60.
///
/// `CollectionAuthorityGeneratorTests`' `SiblingHeadingExtractorTests` and
/// `NestedApparatusExtractorTests` pin the generator's port on the same shapes — change one,
/// change both.
///
/// Version history:
///   1.0 — 2026-09-25: #1466, #1469
///   1.1 — 2026-09-25 (review round 1): `headingClauses` pins the lot clause and
///          `takesSiblingHeading`'s repository exclusion with rows that fail without them
///   1.2 — FRUSCoreKit, part 1: compiled by the package's FRUSCoreKitTests too, against FRUSCoreKit
///          alone
@Suite("Front-matter sources — sibling headings and nested apparatus (#1466, #1469)")
struct SiblingHeadingAndApparatusParseTests {

    /// Parses a front-matter body through the real `parseVolumeFull` entry point.
    private func rows(_ front: String) async throws -> [VolumeSourceEntry] {
        let dir = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("frus1466-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = dir.appendingPathComponent("frus1952-54v12p1.xml")
        try """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>fixture</title></titleStmt>
          <publicationStmt><date when="1984">1984</date></publicationStmt>
          <sourceDesc><p>fixture</p></sourceDesc></fileDesc></teiHeader>
          <text><front>
        \(front)
          </front><body></body></text>
        </TEI>
        """.write(to: url, atomically: true, encoding: .utf8)
        return try await FRUSDocumentParser().parseVolumeFull(volumeURL: url).volumeSources
    }

    /// The repository stored for the row whose text is `text`.
    private func repository(_ text: String, in front: String) async throws -> String? {
        let row = try #require(try await rows(front).first { $0.rawText == text },
                               "no row \(text)")
        return row.repository
    }

    /// frus1952-54v12p1, lines 9421–9445, cut to one child per collection, with a State lot
    /// placed BEFORE the first heading.
    private let v12p1Shape = """
    <div type="section" subtype="sources" xml:id="sources">
      <list>
        <item>Lot 58 D 776, Records of the Bureau of Far Eastern Affairs</item>
        <item><hi rend="italic">Dwight D. Eisenhower Library, Abilene, Kansas</hi></item>
        <item>Dulles Papers <list><item>Chronological Series</item></list></item>
        <item>Whitman File <list><item>NSC Series</item></list></item>
        <item><hi rend="italic">National Archives, Washington, D.C.</hi></item>
        <item>JCS Records <list><item>CCS 092 Asia (6–25–48)</item></list></item>
      </list>
    </div>
    """

    @Test("A collection after a childless heading, and its children, take the heading's repository")
    func siblingTakesTheHeading() async throws {
        #expect(try await repository("Whitman File", in: v12p1Shape) == "Eisenhower Library")
        #expect(try await repository("NSC Series", in: v12p1Shape) == "Eisenhower Library")
        #expect(try await repository("JCS Records", in: v12p1Shape) == "National Archives")
        // The carry runs forward only.
        #expect(try await repository("Lot 58 D 776, Records of the Bureau of Far Eastern Affairs",
                                     in: v12p1Shape) == nil)
    }

    @Test("A heading with its own list stops the carry, and the carry ends with its list")
    func carryStops() async throws {
        let front = """
        <div type="sources"><list>
          <item><hi rend="italic">Eisenhower Library, Abilene, Kansas</hi></item>
          <item>Whitman File</item>
          <item><hi rend="italic">Johnson Library, Austin, Texas</hi> <list><item>National Security File</item></list></item>
          <item>Dean Rusk Papers</item>
          <item>Other Collections <list>
            <item><hi rend="italic">Truman Library, Independence, Missouri</hi></item>
            <item>Acheson Papers</item>
          </list></item>
          <item>Harriman Papers</item>
        </list></div>
        """
        #expect(try await repository("Whitman File", in: front) == "Eisenhower Library")
        #expect(try await repository("Dean Rusk Papers", in: front) == nil)
        #expect(try await repository("Acheson Papers", in: front) == "Truman Library")
        #expect(try await repository("Harriman Papers", in: front) == nil)
    }

    /// One fixture per clause of the heading rule the carry consults:
    /// - an item naming its own repository later in its text is not a heading, so the carry
    ///   continues past it;
    /// - a PLAIN row the heading test reads as a record group or a full-name library takes no
    ///   sibling heading (`takesSiblingHeading`'s repository exclusion, through its record-group and
    ///   library clauses) and, being plain, does not end the carry;
    /// - a styled full-name library heading with its own list ends the carry for its children;
    /// - a record-group heading carries its record group;
    /// - a lot row is not a heading: a plain one naming a record group still takes the heading, and
    ///   a styled childless one opens no scope for the row after it.
    @Test("The heading rule's clauses, one fixture each")
    func headingClauses() async throws {
        let front = """
        <div type="sources"><list>
          <item><hi rend="italic">Eisenhower Library, Abilene, Kansas</hi></item>
          <item>Ball Papers, Johnson Library</item>
          <item>Record Group 218, Records of the Joint Chiefs of Staff</item>
          <item>Yale University Library, New Haven, Connecticut</item>
          <item>Whitman File</item>
          <item><hi rend="italic">Princeton University Library, Princeton, New Jersey</hi> <list><item>Dulles Papers</item></list></item>
          <item>Mudd Manuscripts</item>
          <item><hi rend="italic">Record Group 84, Records of the Foreign Service Posts</hi></item>
          <item>Tokyo Embassy Files</item>
        </list></div>
        """
        let all = try await rows(front)
        func row(_ text: String) throws -> VolumeSourceEntry {
            try #require(all.first { $0.rawText == text }, "no row \(text)")
        }
        #expect(try row("Ball Papers, Johnson Library").repository == "Johnson Library")
        #expect(try row("Record Group 218, Records of the Joint Chiefs of Staff").repository == nil)
        #expect(try row("Record Group 218, Records of the Joint Chiefs of Staff").recordGroup == "218")
        #expect(try row("Yale University Library, New Haven, Connecticut").repository == nil)
        #expect(try row("Whitman File").repository == "Eisenhower Library")
        // The full-name heading's own child takes its name (#1514's fold-in): the keyword list
        // reads no repository in `Princeton University Library`, and the row stored none.
        #expect(try row("Dulles Papers").repository == "Princeton University")
        #expect(try row("Mudd Manuscripts").repository == nil)
        #expect(try row("Tokyo Embassy Files").recordGroup == "84")

        let lots = """
        <div type="sources"><list>
          <item><hi rend="italic">National Archives, College Park, Maryland</hi></item>
          <item>RG 59, Records of the Policy Planning Staff: Lot 64 D 563</item>
          <item><hi rend="strong">Department of State, Lot 64 D 199</hi></item>
          <item>Records of the Executive Secretariat</item>
        </list></div>
        """
        #expect(try await repository("RG 59, Records of the Policy Planning Staff: Lot 64 D 563",
                                     in: lots) == "National Archives")
        #expect(try await repository("Records of the Executive Secretariat", in: lots) == nil,
                "a styled lot row ends the scope and opens none")
    }

    /// Only a row printed as a heading opens a scope: frus1964-68v20's plain class leaf `POL 15-1
    /// US/NIXON: …` names `Nixon`, and the first cut filed the class leaves after it under the
    /// Nixon materials. A plain repository-shaped row neither opens a scope nor ends one.
    @Test("A plain row naming a repository neither opens nor ends a scope")
    func plainRowDoesNotOpenAScope() async throws {
        let front = """
        <div type="sources"><list>
          <item><hi rend="italic">Eisenhower Library, Abilene, Kansas</hi></item>
          <item>POL 15-1 US/NIXON: Head of State, Executive Branch, Pres.-elect Richard M. Nixon</item>
          <item>Whitman File</item>
          <item>Johnson Library, Austin, Texas</item>
          <item>Ann Whitman Diaries</item>
        </list></div>
        """
        #expect(try await repository("Whitman File", in: front) == "Eisenhower Library")
        #expect(try await repository("Ann Whitman Diaries", in: front) == "Eisenhower Library",
                "an unstyled Johnson Library row does not take over the scope")
        let plain = """
        <div type="sources"><list>
          <item>Eisenhower Library, Abilene, Kansas</item>
          <item>Hagerty Papers</item>
        </list></div>
        """
        #expect(try await repository("Hagerty Papers", in: plain) == nil,
                "an unstyled repository row opens no scope")
    }

    /// The heading a styled row opens is its styled LEAD: frus1964-68v06's `<hi>Central Files.</hi>
    /// See National Archives and Records Administration below.`, read whole, refiled the State lots
    /// after it under the National Archives.
    @Test("A styled row opens a scope only when its styled lead names the repository")
    func styledLeadDecides() async throws {
        let front = """
        <div type="sources"><list>
          <item>Department of State, Washington, D.C. <list>
            <item><hi rend="strong">Central Files.</hi> See National Archives and Records Administration below.</item>
            <item>INR/EAP Files: Lot 90 D 99</item>
          </list></item>
          <item><hi rend="italic">Eisenhower Library</hi>, Abilene, Kansas</item>
          <item>Whitman File</item>
        </list></div>
        """
        #expect(try await repository("INR/EAP Files: Lot 90 D 99", in: front) == "Department of State")
        #expect(try await repository("Whitman File", in: front) == "Eisenhower Library")
    }

    /// frus1964-68v26's shape: a row printed as a heading (`<hi>` opens its text) that names no
    /// repository the rule reads ends the carry and does not take it. Without that stop the
    /// childless Johnson Library heading reached the Djakarta Embassy's lot through two such rows.
    @Test("A row printed as a heading ends the carry")
    func styledRowEndsTheCarry() async throws {
        let front = """
        <div type="sources"><list>
          <item><hi rend="strong"> Johnson Library, Austin, Texas</hi></item>
          <item>Tom Johnson’s Notes of Meetings</item>
          <item><hi rend="strong">National Security Council</hi>
            <list><item>Special Group/303 Committee Files</item></list></item>
          <item>Special Group Minutes</item>
          <item><hi rend="strong">Washington Federal Records Center, Suitland, Maryland</hi>
            <list><item>Record Group 84, Records of U.S. Embassies and Posts
              <list><item>Djakarta Embassy Files: Lot 69 F 42</item></list></item></list></item>
        </list></div>
        """
        let all = try await rows(front)
        func row(_ text: String) throws -> VolumeSourceEntry {
            try #require(all.first { $0.rawText == text }, "no row \(text)")
        }
        #expect(try row("Tom Johnson’s Notes of Meetings").repository == "Johnson Library")
        #expect(try row("National Security Council").repository == nil)
        #expect(try row("Special Group/303 Committee Files").repository == nil)
        #expect(try row("Special Group Minutes").repository == nil,
                "an unstyled row after the styled one is past the end of the scope")
        #expect(try row("Djakarta Embassy Files: Lot 69 F 42").repository == nil)
        #expect(try row("Djakarta Embassy Files: Lot 69 F 42").recordGroup == "84")
    }

    /// frus1955-57v13's shape, with frus1964-68v06's covert-actions note and a terms list BESIDE the
    /// division (the control): only the real rows are sources, and reading resumes after the nested
    /// lists.
    @Test("Nested persons and abbreviations lists are not sources")
    func nestedApparatusIsSkipped() async throws {
        let front = """
        <div type="section" subtype="sources" xml:id="sources">
          <list><item>Lot 61 D 233, Records of the Office of the Secretary</item></list>
          <div type="section" subtype="index" xml:id="terms">
            <list><item><hi rend="strong">Deptel</hi>, Department of State telegram</item></list>
          </div>
          <div type="section" subtype="index" xml:id="persons">
            <list><item><hi rend="strong">Cabell, Lt. Gen. C.P.</hi>, USAF</item></list>
          </div>
          <div type="section" subtype="note-on-covert-actions" xml:id="actionsstatement">
            <list><item>Special Group Files</item></list>
          </div>
          <list><item>Kevin McCann Records</item></list>
        </div>
        <div type="section" subtype="index" xml:id="abbreviations-beside">
          <list><item><hi rend="strong">NIACT</hi>, night action</item></list>
        </div>
        """
        let texts = try await rows(front).map(\.rawText)
        #expect(texts == ["Lot 61 D 233, Records of the Office of the Secretary",
                          "Special Group Files", "Kevin McCann Records"],
                Comment(rawValue: "got \(texts)"))
    }

    /// One clause of the apparatus rule per case.
    @Test("Each clause of the apparatus rule is enough on its own", arguments: [
        #"<div type="section" subtype="index" xml:id="glossary"><list><item>ARAMCO, Arabian–American Oil Company</item></list></div>"#,
        #"<div type="section" xml:id="terms"><list><item>AmEmb, American Embassy</item></list></div>"#,
        #"<div type="section" xml:id="persons"><list><item>Allen, Francis O., Officer in Charge</item></list></div>"#,
        #"<div type="listofabbreviations"><list><item>FYI, for your information</item></list></div>"#,
    ])
    func eachApparatusClause(_ nested: String) async throws {
        let texts = try await rows("""
        <div type="section" subtype="sources" xml:id="sources">
          <list><item>Lot 61 D 233, Records of the Office of the Secretary</item></list>
          \(nested)
        </div>
        """).map(\.rawText)
        #expect(texts == ["Lot 61 D 233, Records of the Office of the Secretary"],
                Comment(rawValue: "got \(texts)"))
    }
}

// MARK: - Published works are not collections (decision 1154)

/// A volume's published works, which its Sources page prints under a heading of their own. Fourteen volumes filed theirs
/// as archival collections, and three more as narrative, because of how the heading is encoded or worded, or because the
/// part was taken to end at its first long paragraph.
///
/// `SourcesParserDelegate` (the app), `FrontMatterSourcesExtractor` (`collection-authority.json`) and
/// `VolumeSourcesExtractor` (`volume-sources-index.json`) follow one rule, `CollectionKeying.PublishedSourcesPart`, and the
/// same fixtures are pinned on all three sides: change one suite, change the other two.
///
/// Version history:
///   1.0 — 2026-12-22: L171 (index version 81, decision 1154)
@Suite("Published works leave the archival collections (decision 1154)")
struct PublishedSourcesPartTests {

    /// One volume's way of printing its published part, cut to a few rows, and the rows it should give.
    struct Shape: Sendable, CustomTestStringConvertible {
        /// The volume the encoding is copied from.
        let volume: String
        /// The Sources division's content after its `<head>`.
        let front: String
        /// Every row in order, as `kind: text`.
        let rows: [String]
        /// The volume, so a failure names it.
        var testDescription: String { volume }
    }

    /// The encodings and the wordings a published part opens with that index version 80 did not read.
    static let shapes: [Shape] = [
        // The heading is an item, bold.
        Shape(volume: "frus1969-76v18", front: """
        <list>
          <item><hi rend="strong">Library of Congress, Washington, DC</hi>
            <list><item>Manuscript Division Kissinger Papers</item></list></item>
          <item><hi rend="strong">Published Sources</hi>
            <list><item>Burr, Bill, ed., <hi rend="italic">The Kissinger Transcripts</hi> (New York: The New Press, 1999)</item></list></item>
        </list>
        """, rows: ["item: Library of Congress, Washington, DC", "item: Manuscript Division Kissinger Papers",
                    "prose: Published Sources",
                    "bibliography: Burr, Bill, ed., The Kissinger Transcripts (New York: The New Press, 1999)"]),
        // The heading is an item, plain.
        Shape(volume: "frus1969-76ve05p1", front: """
        <list>
          <item>Published Sources <list>
            <item>Richard M. Nixon, <hi rend="italic">U.S. Foreign Policy for the 1970ʼs: Building for Peace</hi></item>
          </list></item>
        </list>
        """, rows: ["prose: Published Sources",
                    "bibliography: Richard M. Nixon, U.S. Foreign Policy for the 1970ʼs: Building for Peace"]),
        // The heading is a paragraph that opens an item, as the volume's Unpublished Sources is.
        Shape(volume: "frus1977-80v04", front: """
        <list>
          <item><p rend="center"><hi rend="strong">Unpublished Sources</hi></p>
            <list><item>Department of State</item></list></item>
          <item><p rend="center"><hi rend="strong">Published Sources</hi></p>
            <list><item>Keefer, Edward. <hi rend="italic">Harold Brown</hi>, Washington: Government Printing Office, 2017.</item></list></item>
        </list>
        """, rows: ["item: Unpublished Sources", "item: Department of State", "prose: Published Sources",
                    "bibliography: Keefer, Edward. Harold Brown, Washington: Government Printing Office, 2017."]),
        // The heading is a paragraph after the collections, inside the item that holds them all.
        Shape(volume: "frus1977-80v22", front: """
        <list>
          <item><hi rend="strong">National Archives and Records Administration, College Park, Maryland</hi>
            <list><item>East Asia and Pacific Affairs, 1972–1980</item></list>
            <p rend="center"><hi rend="strong">Published Sources</hi></p>
            <list><item>Carter, Jimmy. <hi rend="italic">Keeping Faith.</hi> New York: Bantam Books, 1982.</item></list>
          </item>
        </list>
        """, rows: ["item: National Archives and Records Administration, College Park, Maryland",
                    "item: East Asia and Pacific Affairs, 1972–1980", "prose: Published Sources",
                    "bibliography: Carter, Jimmy. Keeping Faith. New York: Bantam Books, 1982."]),
        // The list of books sits inside the heading's own paragraph.
        Shape(volume: "frus1969-76v07", front: """
        <list><item>Melvin Laird Papers</item></list>
        <p rend="center"><hi rend="strong">Published Sources</hi>
          <list><item>Kissinger, Henry A. <hi rend="italic">White House Years</hi>. Boston: Little, Brown, 1979.</item></list></p>
        """, rows: ["item: Melvin Laird Papers", "prose: Published Sources",
                    "bibliography: Kissinger, Henry A. White House Years. Boston: Little, Brown, 1979."]),
        // Other words.
        Shape(volume: "frus1969-76v40", front: """
        <list><item>Appointment Books</item></list>
        <p rend="center"><hi rend="strong">Documentary Collections and Memoirs</hi></p>
        <list type="sources"><item>Bahr, Egon. <hi rend="italic">Zu meiner Zeit</hi>. Munich: Karl Blessing, 1996.</item></list>
        """, rows: ["item: Appointment Books", "prose: Documentary Collections and Memoirs",
                    "bibliography: Bahr, Egon. Zu meiner Zeit. Munich: Karl Blessing, 1996."]),
        Shape(volume: "frus1964-68v27", front: """
        <list><item>Rusk Files: Lot 72 D 192</item></list>
        <p rend="center"><hi rend="strong">Published Documentary Collections</hi></p>
        <list><item>U.S. Department of State. <hi rend="italic">American Foreign Policy: Current Documents, 1964</hi>.</item></list>
        """, rows: ["item: Rusk Files: Lot 72 D 192", "prose: Published Documentary Collections",
                    "bibliography: U.S. Department of State. American Foreign Policy: Current Documents, 1964."]),
        Shape(volume: "frus1961-63v01", front: """
        <p rend="center">A. Unpublished Sources</p>
        <list><item>Staley Papers</item></list>
        <p rend="center">B. Published Sources (with short titles in parentheses)</p>
        <list><item><hi rend="strong">Memoirs, Diaries, and Reminiscences</hi>
          <list><item>Taylor, Maxwell D., <hi rend="italic">Swords and Plowshares</hi>. New York: W. W. Norton, 1972.</item></list></item></list>
        """, rows: ["prose: A. Unpublished Sources", "item: Staley Papers",
                    "prose: B. Published Sources (with short titles in parentheses)",
                    "bibliography: Memoirs, Diaries, and Reminiscences",
                    "bibliography: Taylor, Maxwell D., Swords and Plowshares. New York: W. W. Norton, 1972."]),
        // Books printed as flush-left paragraphs, in a division with no item of its own.
        Shape(volume: "frus1952-54v04", front: """
        <p rend="center"><hi rend="smallcaps">Part B. Published Works</hi></p>
        <p>The following publications, including secondary accounts, were consulted in the preparation of this volume.</p>
        <p rend="flushleft">Sherman Adams, <hi rend="italic">First-Hand Report</hi> (New York, Harper &amp; Row, 1951).</p>
        """, rows: ["prose: Part B. Published Works",
                    "bibliography: The following publications, including secondary accounts, were consulted in the preparation of this volume.",
                    "bibliography: Sherman Adams, First-Hand Report (New York, Harper & Row, 1951)."]),
        // A long introduction to the second half of the part, which used to end it.
        Shape(volume: "frus1951v03p1", front: """
        <p rend="center"><hi rend="smallcaps">Published Sources</hi></p>
        <p rend="center"><hi rend="smallcaps">a. official</hi></p>
        <p rend="flushleft">United States, Department of State, <hi rend="italic">Germany 1947–1949: The Story in Documents</hi>, Washington, 1950.</p>
        <p rend="center"><hi rend="smallcaps">b. unofficial</hi></p>
        <p>\(unofficialIntroduction)</p>
        <p rend="flushleft">Konrad Adenauer, <hi rend="italic">Memoirs 1945–1953</hi> (Chicago: Henry Regnery Company, 1966).</p>
        """, rows: ["prose: Published Sources", "bibliography: a. official",
                    "bibliography: United States, Department of State, Germany 1947–1949: The Story in Documents, Washington, 1950.",
                    "bibliography: b. unofficial", "bibliography: \(unofficialIntroduction)",
                    "bibliography: Konrad Adenauer, Memoirs 1945–1953 (Chicago: Henry Regnery Company, 1966)."]),
        // A long citation in an ordinary paragraph, which used to end it.
        Shape(volume: "frus1969-76v08", front: """
        <list><item>Creighton W. Abrams Papers</item></list>
        <p rend="center"><hi rend="strong">Published Sources</hi></p>
        <p>Bui Diem, and David Chanoff. <hi rend="italic">In the Jaws of History</hi>. Boston: Houghton Mifflin, 1987.</p>
        <p>\(longCitation)</p>
        <p>Kimball, Jeffrey. <hi rend="italic">Nixon’s Vietnam War</hi>. Lawrence: University Press of Kansas, 1998.</p>
        """, rows: ["item: Creighton W. Abrams Papers", "prose: Published Sources",
                    "bibliography: Bui Diem, and David Chanoff. In the Jaws of History. Boston: Houghton Mifflin, 1987.",
                    "bibliography: \(longCitation)",
                    "bibliography: Kimball, Jeffrey. Nixon’s Vietnam War. Lawrence: University Press of Kansas, 1998."]),
    ]

    /// The first half of frus1951v03p1's introduction to its unofficial publications, over 200 characters.
    static let unofficialIntroduction = "Much authoritative information is to be found in unofficial publications "
        + "written by those who participated in the events documented in this volume or by authors who compiled "
        + "documentary histories based on already published official and unofficial materials."

    /// The citation in frus1969-76v08 that ended its list of books, over 200 characters.
    static let longCitation = "Doan Huyen. “Defeating the Americans: Fighting and Talking.” In The Diplomatic Front "
        + "during the Paris Peace Talks on Vietnam. Edited by Vu Son Thuy. Translated by Merle Pribbenow. "
        + "Hanoi: National Political Publishing House, 2004."

    /// A part opened inside an item ends with it, and *Unpublished Sources* ends any part, printed as a
    /// paragraph or as an item.
    static let endings: [Shape] = [
        Shape(volume: "the item that holds the part closes", front: """
        <list>
          <item>Published Sources <list><item>Acheson, Dean. <hi rend="italic">Present at the Creation</hi>.</item></list></item>
          <item>Conference Files: Lot 59 D 95</item>
        </list>
        """, rows: ["prose: Published Sources", "bibliography: Acheson, Dean. Present at the Creation.",
                    "item: Conference Files: Lot 59 D 95"]),
        Shape(volume: "an unpublished heading, as a paragraph", front: """
        <p>Part A. Published Works</p>
        <list><item>Acheson, Dean. <hi rend="italic">Present at the Creation</hi>.</item></list>
        <p>Part B. Unpublished Sources</p>
        <list><item>Conference Files: Lot 59 D 95</item></list>
        """, rows: ["prose: Part A. Published Works", "bibliography: Acheson, Dean. Present at the Creation.",
                    "prose: Part B. Unpublished Sources", "item: Conference Files: Lot 59 D 95"]),
        Shape(volume: "an unpublished heading, as an item", front: """
        <p>Documentary Collections and Memoirs</p>
        <list>
          <item>Acheson, Dean. <hi rend="italic">Present at the Creation</hi>.</item>
          <item>Unpublished Sources <list><item>Conference Files: Lot 59 D 95</item></list></item>
        </list>
        """, rows: ["prose: Documentary Collections and Memoirs", "bibliography: Acheson, Dean. Present at the Creation.",
                    "item: Unpublished Sources", "item: Conference Files: Lot 59 D 95"]),
        // frus1964-68v06, whose note on covert actions is a division of its own inside the Sources division.
        Shape(volume: "a division of its own (frus1964-68v06)", front: """
        <p rend="center"><hi rend="strong">Published Sources</hi></p>
        <list><item>Johnson, Lyndon B. <hi rend="italic">The Vantage Point</hi>. New York: Holt, Rinehart and Winston, 1971.</item></list>
        <div type="section" subtype="note-on-covert-actions" xml:id="actionsstatement">
          <head>Note on U.S. Covert Actions</head>
          <p>Management of Covert Actions in the Truman Presidency</p>
        </div>
        """, rows: ["prose: Published Sources",
                    "bibliography: Johnson, Lyndon B. The Vantage Point. New York: Holt, Rinehart and Winston, 1971.",
                    "prose: Management of Covert Actions in the Truman Presidency"]),
    ]

    /// The rows a Sources division gives through `parseVolumeFull`, as `kind: text`.
    private func rows(_ front: String) async throws -> [String] {
        let dir = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("frus1154-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = dir.appendingPathComponent("frus1969-76v18.xml")
        try """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>fixture</title></titleStmt>
          <publicationStmt><date when="2007">2007</date></publicationStmt>
          <sourceDesc><p>fixture</p></sourceDesc></fileDesc></teiHeader>
          <text><front><div type="section" subtype="sources" xml:id="sources"><head>Sources</head>
        \(front)
          </div></front><body></body></text>
        </TEI>
        """.write(to: url, atomically: true, encoding: .utf8)
        return try await FRUSDocumentParser().parseVolumeFull(volumeURL: url).volumeSources
            .map { "\($0.kind): \($0.rawText)" }
    }

    @Test("Each way a volume prints its published part gives books, not collections", arguments: shapes)
    func publishedPartIsRead(_ shape: Shape) async throws {
        #expect(try await rows(shape.front) == shape.rows)
    }

    @Test("The published part ends where the volume ends it", arguments: endings)
    func publishedPartEnds(_ shape: Shape) async throws {
        #expect(try await rows(shape.front) == shape.rows)
    }

    /// The two paragraphs that used to end the part are over the 200 characters the old rule counted, or the two
    /// fixtures that carry them would pass without the mend.
    @Test("The two long paragraphs are longer than the length that ended a part")
    func theLongParagraphsAreLong() {
        #expect(Self.unofficialIntroduction.count > 200)
        #expect(Self.longCitation.count > 200)
    }
}

// MARK: - Rows as printed (the owner's answer 797)

/// A row of a volume's list of sources is joined as its page prints it, by the one rule of the three readers,
/// `CollectionKeying.printedRow`, whose own suite is `PrintedRowTests`. The same rows are pinned for the two generators'
/// readers, `FrontMatterSourcesExtractor` and `VolumeSourcesExtractor` (`RowsAsPrintedTests` in each one's suite): change
/// one, change the other two.
///
/// Version history:
///   1.0 — 2026-12-22: L171 (index version 81, the owner's answer 797)
@Suite("A volume's list of sources is stored as printed")
struct SourcesRowsAsPrintedTests {

    /// Rows of `frus1955-57v12`, `frus1964-68v31`, `frus1961-63v01`, `frus1969-76ve13`, and, the last two, `frus1969-76ve01`.
    static let front = """
        <list>
          <item><gloss target="#t_INR1">INR</gloss>–<gloss target="#t_NIE1">NIE</gloss>Files</item>
          <item>
            <gloss target="#t_AID1">AID</gloss>(US) ARG: U.S.
              economic assistance to Argentina</item>
          <item>OASD/<gloss target="#t_ISA1">ISA</gloss> Files:<gloss target="#t_FRC1">FRC</gloss> 64 A 2382</item>
          <item>National Security Decision Memoranda (<gloss target="#t_NSDM1">NSDM</gloss>s), 1969–1977</item>
          <item>L/<gloss target="#t_OES1">OES</gloss> Files: Lot 75 D
              88<lb/>L/<gloss target="#t_OES1">OES</gloss> Subject, Country, and Chronological files</item>
          <item><gloss target="#t_INCO1">INCO</gloss>–DRUGS TUR: general policy, drugs in Turkey</item>
        </list>
        """

    /// The same rows as the volumes' pages print them.
    static let printed = [
        "INR–NIE Files", "AID (US) ARG: U.S. economic assistance to Argentina", "OASD/ISA Files: FRC 64 A 2382",
        "National Security Decision Memoranda (NSDMs), 1969–1977",
        "L/OES Files: Lot 75 D 88 L/OES Subject, Country, and Chronological files",
        "INCO–DRUGS TUR: general policy, drugs in Turkey",
    ]

    @Test("Each row's text, series and class are read from the text as printed")
    func rowsAsPrinted() async throws {
        let dir = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("frus797-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let url = dir.appendingPathComponent("frus1969-76ve01.xml")
        try """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><titleStmt><title>fixture</title></titleStmt>
          <publicationStmt><date when="2005">2005</date></publicationStmt>
          <sourceDesc><p>fixture</p></sourceDesc></fileDesc></teiHeader>
          <text><front><div type="section" subtype="sources" xml:id="sources"><head>Sources</head>
        \(Self.front)
          </div></front><body></body></text>
        </TEI>
        """.write(to: url, atomically: true, encoding: .utf8)
        let rows = try await FRUSDocumentParser().parseVolumeFull(volumeURL: url).volumeSources
        #expect(rows.map(\.rawText) == Self.printed)
        // The class of Argentina's file, which read `AID(US) ARG`, and the two that no space touches.
        #expect(rows.map(\.decimalClass) == [nil, "AID (US) ARG", nil, nil, nil, "INCO-DRUGS TUR"])
        #expect(rows.map(\.lotFileNorm) == [nil, nil, nil, nil, "75D88", nil])
    }
}
