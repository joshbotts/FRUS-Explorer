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

// MARK: - PageTextFixtures

/// Documents shaped as their volumes print them, whose openings, closings and source notes Word and the PDF had printed a node
/// to a line (L193).
///
/// Version history:
///   1.0 — L193: initial implementation
enum PageTextFixtures {

    /// Three parts of `frus1946v06`: d58's head, the file's number over the heading and the heading's own note 80 at its end; an
    /// opening of two segments with a break between them; and the closing of d453, two names and two titles in one.
    static let numbered = """
    <div type="document" subtype="historical-document" n="58" xml:id="d58">
      <note rend="inline" type="source">740.00119 Control (Bulgaria)/3–2546: Telegram</note>
      <head><hi rend="italic">The Chargé in the Soviet Union</hi> (<persName type="from"><hi rend="italic">Kennan</hi></persName>) <hi rend="italic">to the Secretary of State</hi><note n="80" xml:id="d58fn80">Telegram 939, March 25, 1946, from Moscow.</note></head>
      <opener><seg>secret</seg><lb/> <seg>No. 959</seg> <dateline rendition="#right"><placeName>Moscow</placeName>, <date calendar="gregorian" when="1946-03-25">March 25, 1946—3 p.m.</date></dateline></opener>
      <p>I have received a letter from Vyshinski.</p>
      <closer>Approved by:<lb/><signed><hi rend="smallcaps">Burton Y.
          Berry</hi></signed><lb/><hi rend="italic">United States Representative in Rumania</hi><lb/>Prepared by:<lb/><signed><hi rend="smallcaps">Charles E. Hulick, Jr.</hi></signed><lb/><hi rend="italic">Foreign Service Officer</hi><lb/></closer>
    </div>
    """

    /// The signature of a letter of `frus1914-20v01`, three pieces of one name, after a dateline and a break.
    static let gerard = """
    <div type="document" subtype="historical-document" n="1" xml:id="d1">
      <head><hi rend="italic">The Ambassador in Germany</hi> (<hi rend="italic">Gerard</hi>) <hi rend="italic">to the Secretary of State</hi></head>
      <p>I am sending this by messenger.</p>
      <closer><dateline>Berlin, <date when="1915-02-08">February 8, 1915</date>.</dateline><lb/><signed>J. W. G[<hi rend="smallcaps">erard</hi>]</signed></closer>
    </div>
    """

    /// The file's number under the heading, as four documents of 1908 to 1917 print it, and a table with another in a cell.
    static let under = """
    <div type="document" subtype="historical-document" n="32" xml:id="d32">
      <head>The Secretary of State to the Chargé</head>
      <note rend="inline" type="source">File No. 14867/7.</note>
      <p>The figures follow.</p>
      <table><head>Exports</head><row><cell>Year</cell><cell><table><row><cell>Coal</cell><cell>Iron</cell></row></table></cell></row></table>
    </div>
    """

    /// The head of `frus1947v01`'s d36: the archive's file and the volume's own note 1 over the heading, which its note 2 ends.
    static let numberOver = """
    <div type="document" subtype="historical-document" n="36" xml:id="d36">
      <note rend="inline" type="source">L/T Files</note>
      <note n="1" xml:id="d36fn1">In folder entitled “United Nations Headquarters.”</note>
      <head><hi rend="italic">Draft of Note to the Secretary-General of the United Nations</hi><note n="2" xml:id="d36fn2"><p>A chit over this draft.</p></note></head>
      <p>I have the honor to refer to Section 28 of the Agreement.</p>
    </div>
    """

    /// `xml`'s render model.
    static func model(_ xml: String) async throws -> FRUSDocumentRenderModel {
        try await ListShapeFixtures.renderModel(xml)
    }

    /// The lines Word prints of `xml`, a line for each paragraph, "⏎" for a break inside one: the document's own, between its
    /// address and the end of the body.
    static func wordLines(_ xml: String, id: String, options: CollectionExportOptions = CollectionExportOptions(),
                          sourceNote: String? = nil) async throws -> [String] {
        let document = try await PlanFixtures.document(xml, id: id, volume: "frus1946v06", sourceNote: sourceNote)
        let package = PlanFixtures.package([.document(document)], options: options)
        let start = try #require(package.range(of: "<w:body>")), end = try #require(package.range(of: "</w:body>"))
        let lines = package[start.upperBound..<end.lowerBound].components(separatedBy: "<w:p>").dropFirst().map { paragraph in
            paragraph.replacingOccurrences(of: "<w:br/>", with: "⏎")
                .replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
                .replacingOccurrences(of: "\n *", with: "", options: .regularExpression)
        }
        let address = try #require(lines.lastIndex { $0.hasPrefix("https://history.state.gov/") })
        return Array(lines[(address + 1)...])
    }
}

// MARK: - CollectionPageTextTests

/// What Word and the PDF make of a document's nodes before they draw them (L193): a source note's call at the heading's end
/// (the owner's answer 1050), and an opening or a closing as the volume's lines (L191's finding 7). `CollectionTests` holds the
/// PDF to the same.
///
/// Version history:
///   1.0 — L193: initial implementation
@Suite("L193: a source note's call at the heading's end, and a letter's opening and closing as its lines")
struct CollectionPageTextTests {

    typealias F = PageTextFixtures

    /// `nodes` as a line of words, each call as its number or a dot.
    static func words(_ nodes: [FRUSRenderNode]) -> String {
        nodes.map { node -> String in
            switch node {
            case .plainText(let text): return text
            case .footnoteMarker(_, _, _, let label): return label ?? "•"
            case .elementSpace: return " "
            case .lineBreak: return "⏎"
            case .italicText(let c), .smallCapsText(let c), .unknown(_, let c), .heading(let c), .persNameLink(_, let c, _):
                return words(c)
            default: return ""
            }
        }.joined()
    }

    @Test("The dot goes to the heading's end, a space after the heading's own number, and nothing else moves")
    func atTheHeadingsEnd() async throws {
        let model = try await F.model(F.numbered)
        guard case .footnoteMarker = model.bodyNodes.first else {
            Issue.record("the fixture's source note is not over its heading: \(model.bodyNodes.prefix(2))")
            return
        }
        let moved = CollectionPageText.callsAtTheHeading(model.bodyNodes, notes: .all)
        guard case .heading(let heading)? = moved.first else {
            Issue.record("the heading is not first: \(moved.prefix(2))")
            return
        }
        #expect(Self.words(heading).hasSuffix("to the Secretary of State80 •"), "\(Self.words(heading))")
        #expect(moved.count == model.bodyNodes.count - 1)
        // No highlight moves: the flat text is what it was.
        let flat = FRUSDocumentRenderModel(documentId: model.documentId, bodyNodes: moved, footnotes: model.footnotes)
        #expect(buildFlatText(from: flat) == buildFlatText(from: model))
        // Where the note prints in the *Source:* line its call draws nothing, and stays where it is.
        let unprinted = CollectionPageText.callsAtTheHeading(model.bodyNodes, notes: .none)
        #expect(unprinted.count == model.bodyNodes.count)
        guard case .footnoteMarker? = unprinted.first else { Issue.record("a call that draws nothing was moved"); return }
    }

    @Test("A file number under the heading, and one inside an editorial note, give the heading their dots too")
    func theOtherPlaces() async throws {
        let under = CollectionPageText.callsAtTheHeading(try await F.model(F.under).bodyNodes, notes: .all)
        guard case .heading(let heading)? = under.first else { Issue.record("\(under.prefix(2))"); return }
        #expect(Self.words(heading) == "The Secretary of State to the Chargé•")
        #expect(!under.dropFirst().contains { if case .footnoteMarker = $0 { return true }; return false })
        let call = FRUSRenderNode.footnoteMarker(id: nil, type: .source, sequentialNumber: 1, displayLabel: nil)
        let note = CollectionPageText.callsAtTheHeading(
            [.editorialNoteBlock([call, .heading([.plainText("Editorial Note")]), .paragraph([.plainText("On May 1")])])], notes: .all)
        guard case .editorialNoteBlock(let inside)? = note.first, case .heading(let words)? = inside.first else {
            Issue.record("\(note)")
            return
        }
        #expect(Self.words(words) == "Editorial Note•" && inside.count == 2)
        // Two notes over one heading, as 509 documents have: over this one, `frus1872p2v5`'s d146, “No. 7.” and “(Extract.)”.
        let second = FRUSRenderNode.footnoteMarker(id: nil, type: .source, sequentialNumber: 2, displayLabel: nil)
        let two = CollectionPageText.callsAtTheHeading([call, second, .heading([.plainText("Mr. Bancroft to Mr. Fish.")])], notes: .all)
        guard case .heading(let both)? = two.first else { Issue.record("\(two)"); return }
        #expect(Self.words(both) == "Mr. Bancroft to Mr. Fish.• •" && two.count == 1)
        // A number over the heading goes before the heading's own, as the volume counts them, and the dot after both.
        let over = CollectionPageText.callsAtTheHeading(try await F.model(F.numberOver).bodyNodes, notes: .all)
        guard case .heading(let draft)? = over.first else { Issue.record("\(over.prefix(2))"); return }
        #expect(Self.words(draft) == "Draft of Note to the Secretary-General of the United Nations1 2 •", "\(Self.words(draft))")
        // A numbered note's call elsewhere is the volume's, and stays; and with no heading nothing moves.
        let numbered = FRUSRenderNode.footnoteMarker(id: "d1fn3", type: .unclassified, sequentialNumber: 3, displayLabel: "3")
        #expect(CollectionPageText.callsAtTheHeading([.heading([.plainText("H")]), numbered], notes: .all).count == 2)
        #expect(CollectionPageText.callsAtTheHeading([call, .paragraph([.plainText("P")])], notes: .all).count == 2)
    }

    @Test("In Word no dot stands alone, a signature is the volume's lines, and no line is a break alone")
    func inWord() async throws {
        let lines = try await F.wordLines(F.numbered, id: "d58")
        #expect(lines == ["The Chargé in the Soviet Union (Kennan) to the Secretary of State80 •", "secret⏎No. 959",
                          "Moscow, March 25, 1946—3 p.m.", "I have received a letter from Vyshinski.",
                          "Approved by:⏎Burton Y. Berry⏎United States Representative in Rumania⏎Prepared by:⏎"
                            + "Charles E. Hulick, Jr.⏎Foreign Service Officer"], "\(lines)")
        let gerard = try await F.wordLines(F.gerard, id: "d1")
        #expect(gerard.suffix(2) == ["Berlin, February 8, 1915.", "J. W. G[erard]"], "\(gerard)")
    }

    @Test("A highlight in a signature shades the words it was made on")
    func highlightsInASignature() async throws {
        let model = try await F.model(F.numbered), flat = buildFlatText(from: model) as NSString
        let words = flat.range(of: "Burton Y. Berry")
        let plain = try await PlanFixtures.document(F.numbered, id: "d58", volume: "frus1946v06")
        let marked = CollectionExportDocument(
            documentId: plain.documentId, volumeId: plain.volumeId, sortOrder: 0, title: plain.title, bodyText: plain.bodyText,
            citation: plain.citation, historyStateGovURL: plain.historyStateGovURL, renderModel: plain.renderModel,
            header: plain.header, dateline: plain.dateline,
            highlights: [ExportHighlight(startOffset: words.location, endOffset: NSMaxRange(words), color: .yellow)])
        let package = PlanFixtures.package([.document(marked)], options: CollectionExportOptions(applyHighlights: true))
        let shaded = package.components(separatedBy: "<w:r>").filter { $0.contains("w:fill=\"\(HighlightColor.yellow.tint.onWhiteHex)\"") }
            .map { $0.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
                .trimmingCharacters(in: .whitespacesAndNewlines) }.joined()
        #expect(shaded == "Burton Y. Berry", "\(shaded)")
    }

    @Test("On a collection's page a table stands in one box that scrolls, a table in its cell in none, and the reader's in none")
    func tablesInABox() async throws {
        let model = try await F.model(F.under)
        let reader = FRUSRenderNodeHTMLSerializer().serialize(model, footnotes: .all, highlights: [])
        #expect(!reader.contains("table-scroll") && reader.components(separatedBy: "<table ").count == 3)
        let document = try await PlanFixtures.document(F.under, id: "d32", volume: "frus1909")
        let page = PlanFixtures.page([.document(document)], options: CollectionExportOptions())
        #expect(page.components(separatedBy: "<div class=\"table-scroll\" tabindex=\"0\"><table class=\"frus-table\">").count == 2)
        #expect(page.components(separatedBy: "<table ").count == 3, "the table in the cell is written without a box of its own")
        #expect(page.contains(".table-scroll { overflow-x: auto;"), "the page has a box and not its style")
        // A page with no table keeps its stylesheet.
        let plain = try await PlanFixtures.document(F.gerard, id: "d1")
        #expect(!PlanFixtures.page([.document(plain)], options: CollectionExportOptions()).contains("table-scroll"))
    }
}
