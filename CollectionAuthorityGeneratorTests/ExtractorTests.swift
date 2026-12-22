// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
@testable import CollectionAuthorityGeneratorCore

/// TEI extraction parity: the front-matter Phase-3 keys and the document source-note
/// locator chain.
@Suite struct ExtractorTests {

    // MARK: Front matter

    /// Index version 70 (A18): the generator keys a list-of-sources row through the kit's
    /// `frontMatterClassKey`, as the app's delegate does, so a file with no subject number and one
    /// continued after a slash are class leaves of the authority and not records named by their text.
    @Test func frontMatterReadsAFileWithNoNumberAndOneContinuedAfterASlash() {
        let xml = """
        <TEI><text><body>
        <div type="section" subtype="sources" xml:id="sources">
          <head>Sources</head>
          <p>The editors made use of the following collections.</p>
          <list>
            <item><hi rend="strong">Department of State</hi>
              <list>
                <item>POL US–USSR: general U.S.-Soviet relations</item>
                <item>POL 7 US/Harriman: Visits and meetings of W. Averell Harriman</item>
                <item>DEF 6–8 US/NATO: Defense affairs between United States and NATO</item>
                <item>E Files: Lot 60 D 136</item>
                <item>DEF 18–4 Defense Affairs, Arms Control and Disarmament</item>
              </list>
            </item>
          </list>
        </div>
        </body></text></TEI>
        """
        let items = FrontMatterSourcesExtractor.extract(fromXML: Data(xml.utf8)).filter { $0.kind == .item }
        func classOf(_ fragment: String) -> String? { items.first { $0.text.contains(fragment) }?.decimalClass }
        #expect(classOf("POL US") == "POL US-USSR")
        #expect(classOf("Harriman") == "POL 7 US")
        #expect(classOf("NATO") == "DEF 6-8 US")
        #expect(classOf("E Files") == nil, "a lot is a lot")
        #expect(items.first { $0.text.contains("E Files") }?.lotFileNorm == "60D136")
        #expect(classOf("Defense Affairs") == nil, "a subject title is not a country")
    }

    @Test func frontMatterKeysMatchThePhase3Grammar() {
        let xml = """
        <TEI><text><body>
        <div type="section" subtype="sources" xml:id="sources">
          <head>Sources</head>
          <p>The editors made use of the following collections.</p>
          <list>
            <item><hi rend="strong">Record Group 59, General Records of the Department of State</hi>
              <list>
                <item>Lot Files
                  <list>
                    <item>Lot 64 D 199, Records of the Policy Planning Staff</item>
                    <item>Lot 71–D 440, Records of the Executive Secretariat</item>
                  </list>
                </item>
                <item>Central Files 1967–69: POL 27 ARAB–ISR</item>
              </list>
            </item>
            <item><hi rend="strong">Johnson Library, Austin, Texas</hi>
              <list><item>National Security File</item></list>
            </item>
          </list>
        </div>
        </body></text></TEI>
        """
        let rows = FrontMatterSourcesExtractor.extract(fromXML: Data(xml.utf8))
        let items = rows.filter { $0.kind == .item }
        #expect(rows.first?.kind == .prose)

        let lot1 = items.first { $0.lotFileNorm == "64D199" }
        #expect(lot1 != nil)
        #expect(lot1?.recordGroup == "59")           // inherited from the RG heading
        #expect(lot1?.repository == "Department of State")

        // En-dash lot normalizes identically to the doc side.
        #expect(items.contains { $0.lotFileNorm == "71D440" })

        // Class leaf keyed in the shared canonical form (en-dash → hyphen).
        let classLeaf = items.first { $0.decimalClass != nil }
        #expect(classLeaf?.decimalClass == "POL 27 ARAB-ISR")

        // Library child inherits the library repository keyword.
        let nsf = items.first { $0.text == "National Security File" }
        #expect(nsf?.repository == "Johnson Library")
    }

    @Test func bibliographyRowsCarryNoKeys() {
        let xml = """
        <TEI><text><body>
        <div type="section" subtype="sources" xml:id="sources">
          <head>Sources</head>
          <p><hi rend="strong">Published Sources</hi></p>
          <list>
            <item>Acheson, Dean. Present at the Creation. Lot 64 D 199 mentioned in passing.</item>
          </list>
        </div>
        </body></text></TEI>
        """
        let rows = FrontMatterSourcesExtractor.extract(fromXML: Data(xml.utf8))
        let bib = rows.filter { $0.kind == .bibliography }
        #expect(!bib.isEmpty)
        #expect(bib.allSatisfy { $0.lotFileNorm == nil && $0.decimalClass == nil })
    }

    // MARK: Document notes — locator chain

    @Test func headNestedSourceNoteWithSourcePrefixWins() {
        let xml = """
        <TEI><text><body>
        <div type="document" xml:id="d1">
          <head>1. Telegram<note n="1" type="source">
            <p>Source: Johnson Library, National Security File, Country File, Vietnam.</p>
          </note></head>
          <p>Body text.</p>
        </div>
        </body></text></TEI>
        """
        let notes = DocumentNoteExtractor.extract(fromXML: Data(xml.utf8))
        #expect(notes.count == 1)
        #expect(notes[0].documentId == "d1")
        #expect(notes[0].note.hasPrefix("Source: Johnson Library"))
    }

    @Test func segSourceSegmentBeatsTheWholeNote() {
        let xml = """
        <TEI><text><body>
        <div type="document" xml:id="d2">
          <head>2. Memo<note n="1">
            <p><seg type="summary">Summary of the memo.</seg>
            <seg type="source">Source: Ford Library, National Security Adviser Files.</seg></p>
          </note></head>
          <p>Body.</p>
        </div>
        </body></text></TEI>
        """
        let notes = DocumentNoteExtractor.extract(fromXML: Data(xml.utf8))
        #expect(notes.count == 1)
        #expect(notes[0].note == "Source: Ford Library, National Security Adviser Files.")
    }

    @Test func topLevelInlineNoteIsExtractedAndBracketWrapperNormalized() {
        let xml = """
        <TEI><text><body>
        <div type="document" xml:id="d3">
          <note rend="inline" type="source">[Source: 711.00/11–552. Telegram.]</note>
          <head>3. Note</head>
          <p>Body.</p>
        </div>
        </body></text></TEI>
        """
        let notes = DocumentNoteExtractor.extract(fromXML: Data(xml.utf8))
        #expect(notes.count == 1)
        #expect(notes[0].note == "Source: 711.00/11–552. Telegram.")
    }

    @Test func nonPrefixedHeadNoteIsDeferredBehindTopLevelNote() {
        let xml = """
        <TEI><text><body>
        <div type="document" xml:id="d4">
          <head>4. Memo<note n="1" type="source"><p>Dictated on Nov. 13.</p></note></head>
          <note rend="inline" type="source">711.00/11–552. Telegram.</note>
          <p>Body.</p>
        </div>
        <div type="document" xml:id="d5">
          <head>5. Memo<note n="1" type="source"><p>Eisenhower Library, Dulles papers.</p></note></head>
          <p>Body.</p>
        </div>
        </body></text></TEI>
        """
        let notes = DocumentNoteExtractor.extract(fromXML: Data(xml.utf8))
        #expect(notes.count == 2)
        // d4: the top-level note wins over the non-prefixed head remark.
        #expect(notes[0].note == "711.00/11–552. Telegram.")
        // d5: no top-level alternative — the deferred head note serves.
        #expect(notes[1].note == "Eisenhower Library, Dulles papers.")
    }

    @Test func unrecognizedNoteTypesFollowTheAppsUnclassifiedSemantics() {
        // The app's FootnoteType maps an absent OR unrecognized `type` to
        // .unclassified, and its seg-source path accepts .source or .unclassified.
        // The extractor must mirror that (adversarial review 2026-07-04 finding 6):
        // type="summary" (unrecognized) is seg-visible; type="footnote" /
        // "editorial" (recognized non-source) are not.
        let xml = """
        <TEI><text><body>
        <div type="document" xml:id="d7">
          <head>7. Memo<note n="1" type="summary">
            <p><seg type="source">Source: Kennedy Library, President's Office Files.</seg></p>
          </note></head>
          <p>Body.</p>
        </div>
        <div type="document" xml:id="d8">
          <head>8. Memo<note n="1" type="footnote">
            <p><seg type="source">Not a provenance note in the app's chain.</seg></p>
          </note></head>
          <p>Body.</p>
        </div>
        </body></text></TEI>
        """
        let notes = DocumentNoteExtractor.extract(fromXML: Data(xml.utf8))
        #expect(notes.count == 1)
        #expect(notes.first?.documentId == "d7")
        #expect(notes.first?.note == "Source: Kennedy Library, President's Office Files.")
        #expect(DocumentNoteExtractor.isUnclassified(nil))
        #expect(DocumentNoteExtractor.isUnclassified("summary"))
        #expect(!DocumentNoteExtractor.isUnclassified("footnote"))
        #expect(!DocumentNoteExtractor.isUnclassified("editorial"))
        #expect(!DocumentNoteExtractor.isUnclassified("source"))
    }

    @Test func onlyDirectHeadChildrenAreHeadNested() {
        // The app scans direct .footnote children of the head AST node; a note
        // wrapped deeper inside the head must be invisible to the extractor too
        // (adversarial review 2026-07-04 finding 6).
        let xml = """
        <TEI><text><body>
        <div type="document" xml:id="d9">
          <head>9. Memo<hi rend="italic"><note n="1" type="source">
            <p>Source: Wrapped note the app never sees.</p>
          </note></hi></head>
          <p>Body.</p>
        </div>
        </body></text></TEI>
        """
        #expect(DocumentNoteExtractor.extract(fromXML: Data(xml.utf8)).isEmpty)
    }

    @Test func elementBoundariesJoinWithASpaceLikeTheAppsPlainText() {
        // FRUSASTNode.plainText joins runs as the page prints them (#1421), and a slash is in
        // neither of its sets, so the pipeline still stores "MSP /3–1952" for
        // `<gloss>MSP</gloss>/3–1952` — the extractor must produce the identical text (pinned
        // corpus-wide by RealTEINoteParityTests).
        let xml = """
        <TEI><text><body>
        <div type="document" xml:id="d10">
          <note rend="inline" type="source">700.5 <gloss target="#t_MSP1">MSP</gloss>/3–1952</note>
          <head>10. Note</head>
          <p>Body.</p>
        </div>
        </body></text></TEI>
        """
        let notes = DocumentNoteExtractor.extract(fromXML: Data(xml.utf8))
        #expect(notes.count == 1)
        #expect(notes[0].note == "700.5 MSP /3–1952")
    }

    @Test func editorialWrappedDocumentsYieldTheirOwnNotes() {
        // The app wraps `subtype="editorial-note"` documents (and
        // `type="editorialNote"` divs) in a single .editorialNote AST node. Until index
        // version 76 extractSourceNote read no note under it, and this test held the
        // extractor to yielding nothing (real case: frus1952-54v01p1 d108). Since 76 the
        // app runs the chain over the wrapper's children where they hold a source note of
        // their own (#1854: 138 such documents in the 553 catalogue volumes, 119 of them
        // memoranda, telegrams and letters with a dateline), so the extractor yields the
        // same note; one with no note of its own still yields nothing.
        let xml = """
        <TEI><text><body>
        <div type="document" subtype="editorial-note" xml:id="d11">
          <note rend="inline" type="source">Eisenhower Library, Randall Commission records</note>
          <head>11. Editorial Note</head>
          <p>Body.</p>
        </div>
        <div type="editorialNote" xml:id="d12">
          <note rend="inline" type="source">Truman Library, PSF</note>
          <head>12. Editorial Note</head>
          <p>Body.</p>
        </div>
        <div type="document" subtype="editorial-note" xml:id="d13">
          <head>13. Editorial Note<note n="1"><p>See Document 12.</p></note></head>
          <p>Body.</p>
        </div>
        </body></text></TEI>
        """
        let notes = DocumentNoteExtractor.extract(fromXML: Data(xml.utf8))
        #expect(notes.map(\.documentId) == ["d11", "d12"])
        #expect(notes.map(\.note) == ["Eisenhower Library, Randall Commission records",
                                      "Truman Library, PSF"])
    }

    @Test func documentsWithoutSourceNotesYieldNothing() {
        let xml = """
        <TEI><text><body>
        <div type="document" xml:id="d6">
          <head>6. Editorial Note<note n="1"><p>For text of the treaty, see p. 4.</p></note></head>
          <p>Body.</p>
        </div>
        </body></text></TEI>
        """
        #expect(DocumentNoteExtractor.extract(fromXML: Data(xml.utf8)).isEmpty)
    }
}

// MARK: - Printed join (#1421)

/// `PrintedTextMirror` replays the app's printed join over SAX events, so each of the parser
/// behaviours it depends on gets a fixture of its own: a mutation that drops one fails the test
/// named for it. The app-side `PrintedJoinMirrorParityTests` compares the two on real shapes, and
/// `PrintedEdgeRuleTests` on every element kind and every character of the two sets, which this
/// package cannot do: it cannot see the app's `PrintedText`.
@Suite struct PrintedTextMirrorTests {

    /// One document's source note, through the note extractor.
    private func note(_ body: String) -> String? {
        let xml = "<TEI><text><body><div type=\"document\" xml:id=\"d1\">\(body)</div></body></text></TEI>"
        return DocumentNoteExtractor.extract(fromXML: Data(xml.utf8)).first?.note
    }

    /// One document's body footnotes, through the footnote extractor.
    private func footnotes(_ body: String) -> [String] {
        let xml = "<TEI><text><body><div type=\"document\" xml:id=\"d1\">\(body)</div></body></text></TEI>"
        return DocumentFootnoteExtractor.extract(fromXML: Data(xml.utf8)).first?.footnotes ?? []
    }

    @Test("No space is invented inside brackets and quotes or before a stop")
    func printedRule() {
        #expect(note(#"<note type="source">Countries Series, <gloss>USSR</gloss>, a (<persName>Kennan</persName>) “<hi>NSC</hi>” file.</note>"#)
                == "Countries Series, USSR, a (Kennan) “NSC” file.")
    }

    @Test("Where neither side carries a space or a stop, one is inserted")
    func insertedSpace() {
        #expect(note(#"<note type="source">States:<persName>John F. Kennedy</persName></note>"#)
                == "States: John F. Kennedy")
    }

    @Test("A persName's own edge whitespace is trimmed, as the parser trims it")
    func persNameTrim() {
        #expect(note("<note type=\"source\">(<persName>\n Kennan\n</persName>)</note>") == "(Kennan)")
        // A gloss is not trimmed by the parser, so its edge space survives.
        #expect(note("<note type=\"source\">(<gloss>\n NSC\n</gloss>)</note>") == "( NSC )")
    }

    @Test("A whitespace-only run between two elements is dropped, as the parser drops it")
    func whitespaceOnlyRunDropped() {
        #expect(note("<note type=\"source\">Filed <hi>(</hi>\n  <hi>Kennan</hi></note>") == "Filed (Kennan")
    }

    // The two block-edge lines are separate code (`start` and `end`), so each has a fixture where
    // its edge is the ONLY one between the two pieces (#1421 review). The earlier fixture,
    // `<p>One.</p><p>. Two.</p>`, put a closing AND an opening edge there, and either line alone
    // still produced its space, so deleting one of them passed.

    @Test("A paragraph's opening edge keeps its space, even after an opening bracket")
    func blockOpeningEdgeKeepsItsSpace() {
        #expect(footnotes("<p>Text.<note n=\"1\">Filed (<p>One.</p></note></p>") == ["Filed ( One."])
    }

    @Test("A paragraph's closing edge keeps its space, even before a stop")
    func blockClosingEdgeKeepsItsSpace() {
        #expect(footnotes("<p>Text.<note n=\"1\"><p>One.</p>. Two.</note></p>") == ["One. . Two."])
    }

    @Test("After a nested footnote closes, the text resumes by the printed rule")
    func footnoteCloseEdge() {
        #expect(footnotes("<p>Text.<note n=\"1\">See (Aisoo<note n=\"2\">Kioto.</note>) and Todo.</note></p>")
                == ["See (Aisoo Kioto.) and Todo."])
    }

    @Test("A line break is a space")
    func lineBreak() {
        #expect(footnotes("<p>Text.<note n=\"1\">One<lb/>Two</note></p>") == ["One Two"])
    }
}

// MARK: - Child-join boundary (#832a)

/// A source entry whose text is interrupted by a child element must not run its two halves together.
///
/// It did, because `FrontMatterSourcesExtractor` accumulated `foundCharacters` into the open item and
/// nothing marked the seam. The mend put a space at every element's start and end, which index version 81
/// narrowed to the places where the page has one (`CollectionKeying.printedRow`, the owner's answer 797;
/// `RowsAsPrintedTests` below). The three cases here hold under both.
///
/// Measured over the shipped `collection-authority.json` before the fix: **35 concatenated names
/// and 38 aliases across 37 records**, detected as a digit immediately followed by an uppercase
/// letter beginning a word (`70Pakistan`), a shape a legitimate lot designator like `00D471`
/// cannot produce.
struct FrontMatterSourcesBoundaryTests {

    /// The type case, transcribed from `frus1969-76ve07.xml`.
    @Test("A child element inside an item does not fuse the text on either side of it")
    func childJoinDoesNotFuseText() {
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>
        <div type="sources">
          <list>
            <item><hi rend="strong">Department of State</hi>
              <list>
                <item>NEA/PAF Files: Lot 72 D 70<p>Pakistan political files for 1969</p></item>
              </list>
            </item>
          </list>
        </div>
        </body></text></TEI>
        """
        let rows = FrontMatterSourcesExtractor.extract(fromXML: Data(xml.utf8))
        let row = rows.first { $0.lotFileNorm == "72D70" }
        let text = try! #require(row?.text)
        #expect(!text.contains("70Pakistan"), "the child join fused two phrases: \(text)")
        #expect(text.contains("70 Pakistan") || text.contains("70  Pakistan"),
                "expected a separator at the child boundary; got: \(text)")
    }

    /// The closing edge matters on its own: text that RESUMES after a child must not fuse either.
    /// A start-only hook would leave `</p>Text` run together.
    @Test("Text resuming after a child element is separated too")
    func closingEdgeSeparates() {
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>
        <div type="sources">
          <list>
            <item><hi rend="strong">Department of State</hi>
              <list>
                <item>Lot 72 D 70<hi rend="italic">Pakistan</hi>Political files</item>
              </list>
            </item>
          </list>
        </div>
        </body></text></TEI>
        """
        let rows = FrontMatterSourcesExtractor.extract(fromXML: Data(xml.utf8))
        let text = try! #require(rows.first { $0.lotFileNorm == "72D70" }?.text)
        #expect(!text.contains("PakistanPolitical"), "the closing edge fused two phrases: \(text)")
    }

    /// The separator must not break the parses that already work.
    @Test("A lot number printed with a space or a dash still gives its one key")
    func lotNormalisationUnchanged() {
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>
        <div type="sources">
          <list>
            <item><hi rend="strong">Department of State</hi>
              <list>
                <item>Lot 64 D 199, Records of the Policy Planning Staff</item>
                <item>Lot 71–D 440, Records of the Executive Secretariat</item>
              </list>
            </item>
          </list>
        </div>
        </body></text></TEI>
        """
        let rows = FrontMatterSourcesExtractor.extract(fromXML: Data(xml.utf8))
        #expect(rows.contains { $0.lotFileNorm == "64D199" })
        #expect(rows.contains { $0.lotFileNorm == "71D440" })
    }
}

// MARK: - Rows as printed (the owner's answer 797)

/// A row of a volume's list of sources is joined as its page prints it, by the one rule of the three readers,
/// `CollectionKeying.printedRow`, whose own suite is `PrintedRowTests`. The same rows are pinned for the app's reader
/// (`SourcesRowsAsPrintedTests`) and for `VolumeSourcesExtractor`: change one suite, change the other two.
///
/// Version history:
///   1.0 — 2026-12-22: L171 (index version 81, the owner's answer 797)
@Suite("A volume's list of sources is read as printed, for the shared list")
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

    /// The rows of a Sources division.
    private func rows(_ front: String) -> [FrontSourceRow] {
        FrontMatterSourcesExtractor.extract(fromXML: Data("""
        <TEI xmlns="http://www.tei-c.org/ns/1.0"><text><front>
        <div type="section" subtype="sources" xml:id="sources"><head>Sources</head>
        \(front)
        </div></front></text></TEI>
        """.utf8))
    }

    @Test("Each row's text is as printed")
    func textAsPrinted() {
        #expect(rows(Self.front).map(\.text) == Self.printed)
    }

    @Test("A file class is read as the documents' notes give it, with a space at the tag")
    func classAsInTheNotes() {
        // Fourteen documents of frus1969-76ve01 are filed under `INCO DRUGS TUR`, from "INCO –DRUGS TUR", and none under
        // `INCO-DRUGS TUR`, which the printed text would give.
        #expect(rows(Self.front).map(\.decimalClass) == [nil, "AID (US) ARG", nil, nil, nil, "INCO DRUGS TUR"])
    }

    @Test("A bare file class is no collection, once its space is gone")
    func bareClassIsNoCollection() {
        // frus1969-76ve01. With a space at the tag, "INCO –DRUGS 17 US" didn't read as a class alone, and the list had it as
        // a collection of the Department's.
        let front = """
        <list><item><hi rend="strong">Department of State</hi> <list>
          <item><gloss target="#t_INCO1">INCO</gloss>–DRUGS 17 <gloss target="#t_US1">US</gloss>: United States drug laws and
              regulations</item>
        </list></item></list>
        """
        #expect(ReferenceBuilder.references(volumeId: "frus1969-76ve01", frontRows: rows(front)).isEmpty)
    }

    @Test("The heading a row opens with is joined as the row is, so it can still name a long row")
    func headingAsTheRow() throws {
        // frus1955-57v21. The heading was read with no space at its tag and the row with one, so the row didn't seem to open
        // with it (`ReferenceBuilder.printedTitle(of:)`).
        let row = try #require(rows("""
        <list><item><hi rend="italic">Agency for International Development (<gloss target="#t_RG1">RG</gloss> 286)</hi> (includes files of
            predecessor agencies, the Foreign Operations Administration and the International Cooperation Administration): </item></list>
        """).first)
        #expect(row.styledLead == "Agency for International Development (RG 286)")
        #expect(ReferenceBuilder.printedTitle(of: row) == "Agency for International Development (RG 286)")
    }
}

// MARK: - Nested apparatus lists (#1469)

/// A persons or abbreviations list nested INSIDE the Sources division is not a list of sources.
///
/// frus1955-57v13's sources division does not close before its List of Abbreviations and List of
/// Persons, so both sit inside it; the extractor harvested every `<item>` until the section's own
/// end tag and the authority shipped 309 records that were people and abbreviations ("Deptel,
/// Department of State telegram", "Cabell, Lt. Gen. C.P., …"). frus1964-68v06 nests the same two
/// lists after its Published Sources heading. Each fixture below exercises one clause of the
/// rule, so a mutation that drops any one of them fails exactly one test.
///
/// Version history:
///   1.0 — 2026-09-25: #1469
@Suite("Front matter — nested apparatus lists are not sources")
struct NestedApparatusExtractorTests {

    /// Every fixture also closes the sources division and prints a terms division BESIDE it — the
    /// control the issue asks for (a sibling list was never read, and must still not be), carried
    /// in every case rather than in a test of its own that would pass on the unfixed code.
    private func texts(_ nested: String) -> [String] {
        let xml = """
        <TEI><text><front>
        <div type="section" subtype="sources" xml:id="sources">
          <head>Sources</head>
          <list><item>Lot 61 D 233, Records of the Office of the Secretary</item></list>
          \(nested)
          <list><item>Kevin McCann Records</item></list>
        </div>
        <div type="section" subtype="index" xml:id="abbreviations-beside">
          <list><item>NIACT, night action</item></list>
        </div>
        </front></text></TEI>
        """
        return FrontMatterSourcesExtractor.extract(fromXML: Data(xml.utf8))
            .filter { $0.kind == .item }.map(\.text)
    }

    /// The frus1955-57v13 shape: terms and persons nested, both `subtype="index"`, and — the
    /// frus1964-68v06 half — a nested division that is NOT apparatus, the covert-actions note the
    /// parsers deliberately keep. Only the real rows survive, and the one AFTER the nested lists
    /// proves harvesting resumes.
    @Test("The v13 shape: nested terms and persons lists yield nothing, and harvesting resumes")
    func v13Shape() {
        let rows = texts("""
          <div type="section" subtype="index" xml:id="terms">
            <head>Abbreviations</head>
            <list><item><hi rend="strong">Deptel</hi>, Department of State telegram</item></list>
          </div>
          <div type="section" subtype="index" xml:id="persons">
            <head>Persons</head>
            <list><item><hi rend="strong"><persName xml:id="p_CCP1">Cabell, Lt. Gen. C.P.</persName></hi>, USAF</item></list>
          </div>
          <div type="section" subtype="note-on-covert-actions" xml:id="actionsstatement">
            <list><item>Special Group Files</item></list>
          </div>
        """)
        #expect(rows == ["Lot 61 D 233, Records of the Office of the Secretary",
                         "Special Group Files", "Kevin McCann Records"])
    }

    /// One clause each: `subtype="index"` alone (neutral id), `xml:id="terms"` alone,
    /// `xml:id="persons"` alone, `type="listofabbreviations"` alone.
    @Test("Each clause of the apparatus rule is enough on its own", arguments: [
        #"<div type="section" subtype="index" xml:id="glossary"><list><item>ARAMCO, Arabian–American Oil Company</item></list></div>"#,
        #"<div type="section" xml:id="terms"><list><item>AmEmb, American Embassy</item></list></div>"#,
        #"<div type="section" xml:id="persons"><list><item>Allen, Francis O., Officer in Charge</item></list></div>"#,
        #"<div type="listofabbreviations"><list><item>FYI, for your information</item></list></div>"#,
    ])
    func eachClause(_ nested: String) {
        #expect(texts(nested) == ["Lot 61 D 233, Records of the Office of the Secretary", "Kevin McCann Records"])
    }
}

// MARK: - Childless repository headings (#1466)

/// A repository printed as an `<item>` of its own, with its collections as the items AFTER it.
///
/// frus1952-54v12p1 (and frus1955-57v20, frus1958-60v06 — the issue's scan finds the shape in 53
/// volumes) lays its Sources list out this way. The extractor took a repository only from an item's
/// ancestors, so every collection after such a heading had none, and `Whitman File` shipped twice —
/// once under the Eisenhower Library and once under no repository at all. These fixtures drive the
/// extractor on the real shape; `ReferenceBuilderTests` drives the same XML through to references.
///
/// Version history:
///   1.0 — 2026-09-25: #1466
///   1.1 — 2026-09-25 (review round 1): the lot clause and `takesSiblingHeading`'s repository
///          exclusion get fixtures that fail without them
@Suite("Front matter — a childless repository heading scopes the items after it")
struct SiblingHeadingExtractorTests {

    /// frus1952-54v12p1, lines 9421–9445, cut to one child per collection and with a State lot
    /// placed BEFORE the first heading.
    static let v12p1Shape = """
    <TEI><text><front>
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
    </front></text></TEI>
    """

    private func row(_ text: String, in xml: String) -> FrontSourceRow? {
        FrontMatterSourcesExtractor.extract(fromXML: Data(xml.utf8)).first { $0.text == text }
    }

    /// The carry runs FORWARD only: the State lot printed before the heading keeps no repository.
    @Test("A collection after a childless heading takes the heading's repository")
    func siblingTakesTheHeading() throws {
        #expect(try #require(row("Whitman File", in: Self.v12p1Shape)).repository == "Eisenhower Library")
        #expect(try #require(row("Dulles Papers", in: Self.v12p1Shape)).repository == "Eisenhower Library")
        let lot = try #require(row("Lot 58 D 776, Records of the Bureau of Far Eastern Affairs",
                                   in: Self.v12p1Shape))
        #expect(lot.repository == nil)
    }

    @Test("A child of such a collection inherits the heading through its parent")
    func childOfASiblingInherits() throws {
        #expect(try #require(row("NSC Series", in: Self.v12p1Shape)).repository == "Eisenhower Library")
    }

    @Test("The next childless heading takes over from the first")
    func nextHeadingTakesOver() throws {
        #expect(try #require(row("JCS Records", in: Self.v12p1Shape)).repository == "National Archives")
        #expect(try #require(row("CCS 092 Asia (6–25–48)", in: Self.v12p1Shape)).repository
                == "National Archives")
    }

    /// A repository heading WITH a nested list scopes its own children, and stops a childless
    /// heading's carry: the collection after it is not the earlier heading's.
    @Test("A heading with its own list stops the carry")
    func headingWithChildrenStopsTheCarry() throws {
        let xml = """
        <TEI><text><front><div type="sources"><list>
          <item><hi rend="italic">Eisenhower Library, Abilene, Kansas</hi></item>
          <item>Whitman File</item>
          <item><hi rend="italic">Johnson Library, Austin, Texas</hi> <list><item>National Security File</item></list></item>
          <item>Dean Rusk Papers</item>
        </list></div></front></text></TEI>
        """
        #expect(try #require(row("Whitman File", in: xml)).repository == "Eisenhower Library")
        #expect(try #require(row("National Security File", in: xml)).repository == "Johnson Library")
        #expect(try #require(row("Dean Rusk Papers", in: xml)).repository == nil)
    }

    /// The carry belongs to one list: when the list closes, the item after its parent is not
    /// scoped by a heading printed inside it.
    @Test("The carry ends with its list")
    func carryEndsWithItsList() throws {
        let xml = """
        <TEI><text><front><div type="sources"><list>
          <item>Other Collections <list>
            <item><hi rend="italic">Eisenhower Library, Abilene, Kansas</hi></item>
            <item>Whitman File</item>
          </list></item>
          <item>Dean Rusk Papers</item>
        </list></div></front></text></TEI>
        """
        #expect(try #require(row("Whitman File", in: xml)).repository == "Eisenhower Library")
        #expect(try #require(row("Dean Rusk Papers", in: xml)).repository == nil)
    }

    /// An item naming its own repository keeps it, whatever heading precedes it — and, not being a
    /// heading itself (its FIRST segment names no repository), it does not end the carry.
    @Test("An item that names its own repository keeps it")
    func ownRepositoryWins() throws {
        let xml = """
        <TEI><text><front><div type="sources"><list>
          <item><hi rend="italic">Eisenhower Library, Abilene, Kansas</hi></item>
          <item>Ball Papers, Johnson Library</item>
          <item>Whitman File</item>
        </list></div></front></text></TEI>
        """
        #expect(try #require(row("Ball Papers, Johnson Library", in: xml)).repository
                == "Johnson Library")
        #expect(try #require(row("Whitman File", in: xml)).repository == "Eisenhower Library")
    }

    /// frus1964-68v26's shape. A row printed as a heading (its text opens with `<hi>`) that names no
    /// repository the rule can read ends the carry, and does not take it: the first cut of #1466
    /// carried `Johnson Library, Austin, Texas` through `National Security Council` and
    /// `Washington Federal Records Center` and filed the Djakarta Embassy's lot under the library.
    @Test("A row printed as a heading ends the carry")
    func styledRowEndsTheCarry() throws {
        let xml = """
        <TEI><text><front><div type="sources"><list>
          <item><hi rend="strong"> Johnson Library, Austin, Texas</hi></item>
          <item>Tom Johnson’s Notes of Meetings</item>
          <item><hi rend="strong">National Security Council</hi>
            <list><item>Special Group/303 Committee Files</item></list></item>
          <item>Special Group Minutes</item>
          <item><hi rend="strong">Washington Federal Records Center, Suitland, Maryland</hi>
            <list><item>Record Group 84, Records of U.S. Embassies and Posts
              <list><item>Djakarta Embassy Files: Lot 69 F 42</item></list></item></list></item>
        </list></div></front></text></TEI>
        """
        #expect(try #require(row("Tom Johnson’s Notes of Meetings", in: xml)).repository
                == "Johnson Library")
        #expect(try #require(row("National Security Council", in: xml)).repository == nil)
        #expect(try #require(row("Special Group/303 Committee Files", in: xml)).repository == nil)
        #expect(try #require(row("Special Group Minutes", in: xml)).repository == nil,
                "an unstyled row after the styled one is past the end of the scope")
        let lot = try #require(row("Djakarta Embassy Files: Lot 69 F 42", in: xml))
        #expect(lot.repository == nil)
        #expect(lot.recordGroup == "84")
    }

    /// Only a row printed as a heading opens a scope. frus1964-68v20's class leaf `POL 15-1
    /// US/NIXON: …` names `Nixon` in its first segment, and the first cut of #1466 filed the class
    /// leaves after it under the Nixon materials; a plain repository-shaped row neither opens a
    /// scope nor ends one.
    @Test("A plain row naming a repository neither opens nor ends a scope")
    func plainRowDoesNotOpenAScope() throws {
        let xml = """
        <TEI><text><front><div type="sources"><list>
          <item><hi rend="italic">Eisenhower Library, Abilene, Kansas</hi></item>
          <item>POL 15-1 US/NIXON: Head of State, Executive Branch, Pres.-elect Richard M. Nixon</item>
          <item>Whitman File</item>
          <item>Johnson Library, Austin, Texas</item>
          <item>Ann Whitman Diaries</item>
        </list></div></front></text></TEI>
        """
        #expect(try #require(row("Whitman File", in: xml)).repository == "Eisenhower Library")
        #expect(try #require(row("Ann Whitman Diaries", in: xml)).repository == "Eisenhower Library",
                "an unstyled Johnson Library row does not take over the scope")
        let plain = """
        <TEI><text><front><div type="sources"><list>
          <item>Eisenhower Library, Abilene, Kansas</item>
          <item>Whitman File</item>
        </list></div></front></text></TEI>
        """
        #expect(try #require(row("Whitman File", in: plain)).repository == nil,
                "an unstyled repository row opens no scope")
    }

    /// The heading a styled row opens is its styled LEAD, not the whole row. frus1964-68v06 prints
    /// `<hi>Central Files.</hi> See National Archives and Records Administration below.` inside its
    /// Department of State list; read whole, its first segment names the National Archives and the
    /// State lots after it were refiled there.
    @Test("A styled row opens a scope only when its styled lead names the repository")
    func styledLeadDecides() throws {
        let xml = """
        <TEI><text><front><div type="sources"><list>
          <item>Department of State, Washington, D.C. <list>
            <item><hi rend="strong">Central Files.</hi> See National Archives and Records Administration below.</item>
            <item>INR/EAP Files: Lot 90 D 99</item>
          </list></item>
          <item><hi rend="italic">Eisenhower Library</hi>, Abilene, Kansas</item>
          <item>Whitman File</item>
        </list></div></front></text></TEI>
        """
        #expect(try #require(row("INR/EAP Files: Lot 90 D 99", in: xml)).repository
                == "Department of State")
        #expect(try #require(row("Whitman File", in: xml)).repository == "Eisenhower Library",
                "a lead naming the repository opens the scope even with the place after it")
    }

    /// A lot row is a collection even when it names a record group or a repository — the lot
    /// clause of the heading rule (`isRepositoryHeading`'s first guard) — and each half of that is
    /// pinned here on the row that shows it:
    /// - a PLAIN lot row naming a record group still takes the heading in force (without the clause
    ///   the record group makes it a heading, and a heading takes none — it would keep no
    ///   repository);
    /// - a STYLED, childless lot row opens no scope of its own (without the clause its lead names the
    ///   Department and opens one, filing the row after it under the Department of State).
    @Test("A lot row is never a heading")
    func lotRowIsNotAHeading() throws {
        let xml = """
        <TEI><text><front><div type="sources"><list>
          <item><hi rend="italic">National Archives, College Park, Maryland</hi></item>
          <item>RG 59, Records of the Policy Planning Staff: Lot 64 D 563</item>
          <item><hi rend="strong">Department of State, Lot 64 D 199</hi></item>
          <item>Records of the Executive Secretariat</item>
        </list></div></front></text></TEI>
        """
        #expect(try #require(row("RG 59, Records of the Policy Planning Staff: Lot 64 D 563", in: xml))
                .repository == "National Archives")
        #expect(try #require(row("Records of the Executive Secretariat", in: xml)).repository == nil,
                "a styled lot row ends the scope and opens none")
    }

    /// A PLAIN row the heading test reads as a repository or record group never takes the sibling
    /// heading (`takesSiblingHeading`'s `!isRepositoryHeading` conjunct), and — being plain — does
    /// not end it either. One row per clause of the test it consults: a record group, and a
    /// full-name library the keyword list cannot read. Without the conjunct both rows would be filed
    /// under the Eisenhower Library.
    @Test("A plain repository or record-group row takes no heading")
    func plainRepositoryRowTakesNoHeading() throws {
        let xml = """
        <TEI><text><front><div type="sources"><list>
          <item><hi rend="italic">Eisenhower Library, Abilene, Kansas</hi></item>
          <item>Record Group 218, Records of the Joint Chiefs of Staff</item>
          <item>Yale University Library, New Haven, Connecticut</item>
          <item>Whitman File</item>
        </list></div></front></text></TEI>
        """
        let rg = try #require(row("Record Group 218, Records of the Joint Chiefs of Staff", in: xml))
        #expect(rg.repository == nil)
        #expect(rg.recordGroup == "218")
        #expect(try #require(row("Yale University Library, New Haven, Connecticut", in: xml))
                .repository == nil)
        #expect(try #require(row("Whitman File", in: xml)).repository == "Eisenhower Library",
                "a plain row does not end the scope")
    }

    /// A childless record-group heading carries its record group, the same channel a nested one
    /// uses (the record-group clause of the heading rule).
    @Test("A childless record-group heading carries its record group")
    func recordGroupHeadingCarries() throws {
        let xml = """
        <TEI><text><front><div type="sources"><list>
          <item><hi rend="italic">Record Group 84, Records of the Foreign Service Posts</hi></item>
          <item>Tokyo Embassy Files</item>
        </list></div></front></text></TEI>
        """
        #expect(try #require(row("Tokyo Embassy Files", in: xml)).recordGroup == "84")
    }

    /// A full-name library heading the keyword list cannot read still ENDS the previous heading's
    /// carry: Princeton's Dulles Papers are not the Eisenhower Library's. What ends it here is the
    /// rule that every styled row ends a scope — the heading test's library clause is not needed
    /// for that, and is pinned by `plainRepositoryRowTakesNoHeading` and by
    /// `ReferenceBuilderTests.fullNameHeadingIsBridged`, where it decides the outcome. Since the
    /// 2026-09-28 audit's fold-in into #1514 the row stores the bridged name itself (`Princeton
    /// University`, `CollectionKeying.bridgedRepository(ofHeading:)`), as the app's parser does;
    /// before, it stored none and only `ReferenceBuilder` bridged it.
    @Test("A full-name library heading ends the previous heading's carry and names its own")
    func fullNameLibraryHeadingStopsTheCarry() throws {
        let xml = """
        <TEI><text><front><div type="sources"><list>
          <item><hi rend="italic">Eisenhower Library, Abilene, Kansas</hi></item>
          <item>Whitman File</item>
          <item><hi rend="italic">Princeton University Library, Princeton, New Jersey</hi></item>
          <item>John Foster Dulles Papers</item>
        </list></div></front></text></TEI>
        """
        #expect(try #require(row("Whitman File", in: xml)).repository == "Eisenhower Library")
        #expect(try #require(row("John Foster Dulles Papers", in: xml)).repository == "Princeton University")
    }

    /// A heading never takes a sibling heading — neither for itself nor for the collections nested
    /// under it. Princeton's heading, printed with its own list after the Eisenhower Library's,
    /// names no keyword; without this rule the Eisenhower heading reached both it and its Dulles
    /// Papers through the ancestor walk. The Dulles Papers take their OWN heading's full name since
    /// #1514's fold-in: frus1958-60v07p1 prints this shape inside a list the National Archives
    /// heads, and its Dulles Papers row was keyed under the National Archives until then.
    @Test("A heading takes no sibling heading, for itself or for its children")
    func headingIsNotScopedByAnEarlierHeading() throws {
        let xml = """
        <TEI><text><front><div type="sources"><list>
          <item><hi rend="italic">Eisenhower Library, Abilene, Kansas</hi></item>
          <item>Whitman File</item>
          <item><hi rend="italic">Princeton University Library, Princeton, New Jersey</hi> <list><item>Dulles Papers</item></list></item>
        </list></div></front></text></TEI>
        """
        #expect(try #require(row("Whitman File", in: xml)).repository == "Eisenhower Library")
        #expect(try #require(row("Princeton University Library, Princeton, New Jersey", in: xml))
                .repository == nil)
        #expect(try #require(row("Dulles Papers", in: xml)).repository == "Princeton University")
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
        FrontMatterSourcesExtractor.extract(fromXML: Data("""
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

// MARK: - The volume decides (the owner's answer 795)

/// What a generator reads of a volume of 1906 or earlier: no source notes (plan of record row L171, the owner's answer
/// 795), as the app's index stores none. The letter is `frus1865p4` d3's, whose mark is *[Translation.]*.
///
/// Version history:
///   1.0 — 2026-12-22 (L171): initial implementation
@Suite("A volume of 1906 or earlier has no source notes (the owner's answer 795)")
struct EarlyVolumeNoteTests {

    /// A letter with `note` as its one source-tagged note.
    private static func letter(_ note: String) -> Data {
        Data("""
        <TEI><text><body><div type="chapter">
          <div type="document" n="201" subtype="historical-document" xml:id="d201">
            <note rend="inline" type="source">\(note)</note>
            <head><persName type="from">Her Majesty’s Treasury</persName> to <persName type="to">Laird Brothers</persName>.</head>
            <p><hi rend="smallcaps">Gentlemen:</hi> In reply to your letter of the 12th instant, I am commanded by the lords.</p>
          </div>
        </div></body></text></TEI>
        """.utf8)
    }

    @Test("The Treasury's number gives no note in frus1864p1, whose letter it is, and one in frus1907p1")
    func theVolumeDecides() {
        #expect(DocumentNoteExtractor.extract(fromXML: Self.letter("57013/1."), volumeId: "frus1864p1").map(\.note) == [])
        let later = DocumentNoteExtractor.extract(fromXML: Self.letter("57013/1."), volumeId: "frus1907p1")
        #expect(later.map(\.note) == ["57013/1."])
        #expect(later.map(\.documentId) == ["d201"])
    }

    @Test("A mark of the book's own gives no note in any volume", arguments: [
        // frus1865p4 d3, frus1948v02 d260 and frus1948v01p2 d34, each of which has no other note
        ("frus1865p4", "[Translation.]"), ("frus1948v02", "Appendix “A”"), ("frus1948v01p2", "Enclosure"),
    ])
    func aMarkIsNoNote(_ volume: String, _ mark: String) {
        #expect(DocumentNoteExtractor.extract(fromXML: Self.letter(mark), volumeId: volume).isEmpty)
        #expect(DocumentNoteExtractor.extract(fromXML: Self.letter(mark), volumeId: "frus1948v02").isEmpty)
    }
}
