// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
@testable import VolumeSourcesIndexGeneratorCore

@Suite("VolumeSourcesExtractor")
struct VolumeSourcesExtractorTests {

    /// A minimal front-matter Sources section: one narrative paragraph, then a two-level
    /// collection outline with a bold heading.
    private let xml = Data("""
    <TEI xmlns="http://www.tei-c.org/ns/1.0">
      <text><front>
        <div type="section" subtype="preface" xml:id="preface">
          <head>Preface</head><p>Prefatory remarks that must NOT become source rows.</p>
        </div>
        <div type="section" subtype="sources" xml:id="sources">
          <head>Sources</head>
          <p>The sources for this volume are drawn from a diffuse base of records.</p>
          <list>
            <item><hi rend="strong">Department of State</hi>
              <list>
                <item>RG 59, Central Files 1969 POL 1, Lot File 70 D 150</item>
              </list>
            </item>
          </list>
        </div>
      </front></text>
    </TEI>
    """.utf8)

    @Test("Separates prose from items; only sources-section content is captured")
    func proseAndItems() {
        let rows = VolumeSourcesExtractor.extract(fromXML: xml)
        let prose = rows.filter { $0.kind == .prose }
        let items = rows.filter { $0.kind == .item }
        #expect(prose.count == 1)
        #expect(prose[0].text.contains("diffuse base"))
        // The preface paragraph (outside the sources section) is never captured.
        #expect(!rows.contains { $0.text.contains("Prefatory remarks") })
        #expect(items.count == 2)
    }

    @Test("Bold heading preserved at depth 0; RG record nested at depth 1")
    func headingsAndNesting() {
        let rows = VolumeSourcesExtractor.extract(fromXML: xml)
        let heading = try! #require(rows.first { $0.isHeading })
        #expect(heading.text.contains("Department of State"))
        #expect(heading.depth == 0)
        let rg = try! #require(rows.first { $0.text.contains("RG 59") })
        #expect(rg.depth == 1)
        #expect(rg.recordGroup == "59")
        #expect(rg.lotFile != nil)
    }

    @Test("Rows are emitted in document (pre-order) order: parent before child")
    func preOrder() {
        let rows = VolumeSourcesExtractor.extract(fromXML: xml)
        let hIdx = try! #require(rows.firstIndex { $0.isHeading })
        let rgIdx = try! #require(rows.firstIndex { $0.text.contains("RG 59") })
        #expect(hIdx < rgIdx)
    }

    @Test("Cross-volume authority dedups a heading recurring across volumes")
    func authorityDedup() {
        let rows = VolumeSourcesExtractor.extract(fromXML: xml)
        let items = rows.filter { $0.kind == .item }
        var index = 0
        let tree = VolumeSourcesIndexRunner.buildTree(items, &index, depth: 0)
        var authority: [String: MajorCollection] = [:]
        VolumeSourcesIndexRunner.accumulateAuthority(tree, volumeId: "frusA", into: &authority)
        VolumeSourcesIndexRunner.accumulateAuthority(tree, volumeId: "frusB", into: &authority)
        let dept = try! #require(authority.values.first { $0.text.contains("Department of State") })
        #expect(dept.volumeIds.sorted() == ["frusA", "frusB"])
        #expect(dept.occurrences == 2)
    }

    @Test("Schema v2 output carries the resolution maps and drops per-volume trees")
    func schemaV2RoundTrips() throws {
        let index = VolumeSourcesIndex(
            schemaVersion: 2, generated: "2026-07-01",
            recordGroups: ["59": ResolvedNAID(naId: "388",
                                              catalogURL: "https://catalog.archives.gov/id/388",
                                              title: "General Records of the Department of State",
                                              recordGroup: "59", matchType: "api")],
            lots: ["80D212": ResolvedNAID(naId: "1", catalogURL: "https://catalog.archives.gov/id/1",
                                          title: "Lot 80 D 212", recordGroup: "59", matchType: "lot")],
            majorCollections: [])
        let encoded = try JSONEncoder().encode(index)
        let decoded = try JSONDecoder().decode(VolumeSourcesIndex.self, from: encoded)
        #expect(decoded.schemaVersion == 2)
        #expect(decoded.recordGroups["59"]?.naId == "388")
        #expect(decoded.lots["80D212"]?.naId == "1")
        // The trimmed schema exposes only the resolution maps + authority — no `volumes` key.
        let json = try #require(String(data: encoded, encoding: .utf8))
        #expect(!json.contains("\"volumes\""))
    }

    @Test("Lot files inherit the ancestor record group when gathering resolution keys")
    func ancestorRecordGroupInference() {
        let rows = VolumeSourcesExtractor.extract(fromXML: xml)
        var index = 0
        let tree = VolumeSourcesIndexRunner.buildTree(rows.filter { $0.kind == .item }, &index, depth: 0)
        var lotKeys: [String: String] = [:]
        var rgHeadings: [String: String] = [:]
        VolumeSourcesIndexRunner.gatherKeys(tree, inheritedRG: nil, lotKeys: &lotKeys, rgHeadings: &rgHeadings)
        // The RG-59 record nested under "Department of State" carries a lot file; its key
        // is gathered with the record group parsed from its own text ("RG 59").
        #expect(lotKeys.values.contains("59"))
        #expect(!lotKeys.isEmpty)
    }
}

// MARK: - #668: the Sources list encoded as paragraphs

/// The early-1950s encoding: a `<p rend="flushleft">` collection heading followed by an
/// ordinary description paragraph, with no `<list>`/`<item>` anywhere.
///
/// ## Why this needed its own suite
/// Every paragraph used to become `.prose`, so 14 volumes produced **zero** collection rows
/// and contributed nothing to `volume-sources-index.json` — `frus1951v05` appeared in it 0
/// times. Measured with this extractor over all 552 manifest volumes, the promotion adds
/// **526 collection rows across 14 volumes and takes a row away from none.**
///
/// The fixtures below are the four shapes the corpus actually writes, all reduced from real
/// volumes. Three of them are cases where a flushleft paragraph must **not** become a
/// collection, and they are the reason this is not a one-line change.
///
/// Version history:
///   1.0 — Session 2026-08-07: #668
@Suite("VolumeSourcesExtractor — paragraph-encoded sources (#668)")
struct FlushLeftSourcesTests {

    private func rows(_ body: String) -> [SourceRow] {
        VolumeSourcesExtractor.extract(fromXML: Data("""
        <TEI xmlns="http://www.tei-c.org/ns/1.0"><text><front>
        \(body)
        </front></text></TEI>
        """.utf8))
    }

    /// frus1951v05, reduced. Note the `<gloss>` inside the first heading and the `xml:id`
    /// spelled `source` rather than `sources` — both verbatim from the volume.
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
    func flushLeftHeadingsArePromoted() {
        let items = rows(frus1951v05Shape).filter { $0.kind == .item }
        #expect(items.count == 3, Comment(rawValue: "got \(items.count) collection rows"))
        #expect(items.map(\.text) == ["CFM Files, Lot M 88",
                                      "PPS Files, Lot 64 D 563",
                                      "S/S–NSC Files, Lot 63 D 351"])
    }

    /// The `<gloss>` element wrapping `CFM` must not truncate the collection name — the
    /// characters arrive through `foundCharacters` like any other text.
    @Test("A <gloss> inside the heading keeps the collection name whole")
    func glossDoesNotTruncateTheName() {
        let items = rows(frus1951v05Shape).filter { $0.kind == .item }
        #expect(items.first?.text.hasPrefix("CFM Files") == true,
                Comment(rawValue: "got \(items.first?.text ?? "no rows")"))
    }

    /// The promoted rows must carry keys, or the promotion buys nothing: a collection row
    /// with no lot number resolves to nothing in Source Explorer.
    @Test("Promoted rows carry their lot numbers")
    func promotedRowsCarryKeys() {
        let items = rows(frus1951v05Shape).filter { $0.kind == .item }
        #expect(items.contains { $0.lotFile == "64 D 563" },
                Comment(rawValue: "lots: \(items.map { $0.lotFile ?? "-" })"))
    }

    /// The description paragraph after each heading stays prose, in document order beneath
    /// its heading. Folding it into the heading would bury the collection name in narrative
    /// and corrupt the key extraction that reads that text.
    @Test("The description paragraph stays prose, and stays in order")
    func descriptionsStayProse() {
        let all = rows(frus1951v05Shape)
        let kinds = all.map(\.kind)
        #expect(kinds == [.prose, .item, .prose, .item, .prose, .item, .prose],
                Comment(rawValue: "got \(kinds)"))
    }

    // MARK: - What must not be promoted

    /// The guard that leaves the 240 already-working volumes untouched **by construction**:
    /// a section that emits any item row promotes nothing.
    @Test("A section with an item outline promotes no paragraph")
    func sectionWithItemsPromotesNothing() {
        let all = rows("""
        <div type="section" subtype="sources" xml:id="sources">
          <head>Sources</head>
          <p rend="flushleft">A flushleft paragraph that is not a collection.</p>
          <list><item>RG 59, Central Files, Lot 70 D 150</item></list>
        </div>
        """)
        let items = all.filter { $0.kind == .item }
        #expect(items.count == 1)
        #expect(items[0].text.contains("RG 59"))
        #expect(all.contains { $0.kind == .prose && $0.text.contains("not a collection") })
    }

    /// frus1950v07, reduced: 39 of its flushleft paragraphs are **books** sitting under a
    /// `Published Sources` pseudo-heading. Promoting them would file a memoir as an archival
    /// collection. The heading test reads the paragraph's text, so the volume's `smallcaps`
    /// spelling is caught as readily as the usual `strong`.
    @Test("Books under a published pseudo-heading are not promoted")
    func publishedPartIsNotPromoted() {
        let all = rows("""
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
        #expect(items.count == 1, Comment(rawValue: "promoted: \(items.map(\.text))"))
        #expect(items[0].text.contains("Korean Conflict"))
        #expect(all.filter { $0.kind == .bibliography }.map { $0.text.prefix(12) } == ["Dean Acheson", "John M. Alli"])
    }

    /// An `Unpublished Sources` heading reopens the archival run, so a collection listed
    /// after the books is still promoted.
    @Test("An unpublished heading reopens promotion")
    func unpublishedHeadingReopensPromotion() {
        let items = rows("""
        <div type="section" subtype="sources" xml:id="sources">
          <head>Sources</head>
          <p>Published Sources</p>
          <p rend="flushleft">Dean Acheson, Present at the Creation (New York, Norton, 1969).</p>
          <p>Unpublished Sources</p>
          <p rend="flushleft">Conference Files, Lot 59 D 95</p>
        </div>
        """).filter { $0.kind == .item }
        #expect(items.map(\.text) == ["Conference Files, Lot 59 D 95"],
                Comment(rawValue: "got \(items.map(\.text))"))
    }

    /// frus1969-76v34/v36's shape: a whole section whose `<head>` marks it a bibliography,
    /// with its books as flushleft paragraphs and no `<item>` in sight. Promotion there
    /// would turn every book in the volume's reading list into an archival collection.
    @Test("A whole published-sources section promotes nothing")
    func publishedSectionHeadIsNotPromoted() {
        let items = rows("""
        <div type="section" subtype="sources" xml:id="published">
          <head>Published sources</head>
          <p rend="flushleft">Henry Kissinger, White House Years (Boston, Little Brown, 1979).</p>
          <p rend="flushleft">Richard Nixon, RN: The Memoirs of Richard Nixon (New York, 1978).</p>
        </div>
        """).filter { $0.kind == .item }
        #expect(items.isEmpty, Comment(rawValue: "promoted books: \(items.map(\.text))"))
    }

    /// The series' own boilerplate section titles, which three volumes write as flushleft
    /// paragraphs. Measured over the promoted corpus: **6 of 30,920 item rows begin
    /// `Sources for `, and all six are these titles** — so the exclusion is exact rather
    /// than approximate, and costs no real collection.
    @Test("Boilerplate section titles are not collections")
    func sectionTitlesAreNotPromoted() {
        let items = rows("""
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
        #expect(items.map(\.text) == ["Guatemala Collection, Job 79–01025A"],
                Comment(rawValue: "got \(items.map(\.text))"))
        #expect(VolumeSourcesExtractor.isSectionTitle("Sources for the Foreign Relations Series"))
        #expect(!VolumeSourcesExtractor.isSectionTitle("Conference Files, Lot 59 D 95"))
    }

    // MARK: - Nested apparatus lists (#1469)

    /// frus1955-57v13's shape, with frus1964-68v06's covert-actions note: a List of Abbreviations and
    /// a List of Persons nested INSIDE the sources division. Their bold entries used to reach
    /// `majorCollections` as headings — the regeneration removed 948 of them (3,418 → 2,470): 504
    /// citing only v13, 416 citing only v06 and 28 citing both ("NSC, National Security Council",
    /// "Deptel, Department of State telegram"). Of the 505 and 419 records that cited only one of
    /// the two on `v2`, 1 and 3 are real collections and stay. Only the real
    /// rows survive, harvesting resumes after the nested lists, the non-apparatus note stays, and
    /// a terms list BESIDE the division (the control) is still not read.
    @Test("Nested persons and abbreviations lists are not sources (#1469)")
    func nestedApparatusIsSkipped() {
        let items = rows("""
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
        """).filter { $0.kind == .item }
        #expect(items.map(\.text) == ["Lot 61 D 233, Records of the Office of the Secretary",
                                      "Special Group Files", "Kevin McCann Records"],
                Comment(rawValue: "got \(items.map(\.text))"))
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

    /// The rows the extractor reads from a Sources division, as `kind: text`.
    private func rows(_ front: String) -> [String] {
        VolumeSourcesExtractor.extract(fromXML: Data("""
        <TEI xmlns="http://www.tei-c.org/ns/1.0"><text><front>
        <div type="section" subtype="sources" xml:id="sources"><head>Sources</head>
        \(front)
        </div></front></text></TEI>
        """.utf8)).map { "\($0.kind): \($0.text)" }
    }

    @Test("Each way a volume prints its published part gives books, not collections", arguments: shapes)
    func publishedPartIsRead(_ shape: Shape) {
        #expect(rows(shape.front) == shape.rows)
    }

    @Test("The published part ends where the volume ends it", arguments: endings)
    func publishedPartEnds(_ shape: Shape) {
        #expect(rows(shape.front) == shape.rows)
    }
}

// MARK: - Rows as printed (the owner's answer 797)

/// A row of a volume's list of sources is joined as its page prints it, by the one rule of the three readers,
/// `CollectionKeying.printedRow`, whose own suite is `PrintedRowTests`. The same rows are pinned for the app's reader
/// (`SourcesRowsAsPrintedTests`) and for `FrontMatterSourcesExtractor`: change one suite, change the other two.
///
/// Version history:
///   1.0 — 2026-12-22: L171 (index version 81, the owner's answer 797)
@Suite("VolumeSourcesExtractor — a volume's list of sources is read as printed")
struct RowsAsPrintedTests {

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

    @Test("Each row's text is as printed, and the lot before a line break is read whole")
    func textAsPrinted() {
        let rows = VolumeSourcesExtractor.extract(fromXML: Data("""
        <TEI xmlns="http://www.tei-c.org/ns/1.0"><text><front>
        <div type="section" subtype="sources" xml:id="sources"><head>Sources</head>
        \(Self.front)
        </div></front></text></TEI>
        """.utf8))
        #expect(rows.map(\.text) == Self.printed)
        #expect(rows.compactMap(\.lotFile) == ["75 D 88"])
    }
}
