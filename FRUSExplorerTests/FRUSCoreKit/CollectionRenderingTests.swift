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
// SHA-256 is CryptoKit's on Apple platforms; on Linux the web edition supplies swift-crypto's Crypto.
#if canImport(CryptoKit)
import CryptoKit
#else
import Crypto
#endif

// MARK: - CollectionRenderingFixtures

/// Collections as values, for the suites below: every item kind the exporters render, every
/// composition option, the publication frame, figures and a word cloud.
///
/// Everything an export reads is in the values, its date included: a day fixed in a calendar
/// fixed, so the Word cover and the colophon print "October 25, 2026" wherever the suite runs.
///
/// Version history:
///   1.0 — 2026-10-25 (FRUS Explorer Light, S18a): initial implementation, with the exporters'
///          move into the kit
///   1.1 — 2026-10-31: the everything collection holds a structured summary (`d11`, `meeting`), at
///          summary depth with a structured headnote
///   1.2 — L55: the word cloud carries the terms it places, what was counted and two distinctive terms, as the app's
///          drawing hands them to the exporters
enum CollectionRenderingFixtures {

    /// The Meeting Record template's fields, as `SummarizationPromptSeeder` seeds them.
    static let meeting = StructuredSummarySchema(fields: [
        .init(name: "KeyParticipants", description: "Principal speakers"),
        .init(name: "Topics", description: "Main subjects discussed"),
        .init(name: "Agreements", description: "Points of consensus"),
        .init(name: "Disagreements", description: "Points of divergence"),
    ])

    /// A headnote's fields.
    static let headnoteFields = StructuredSummarySchema(fields: [
        .init(name: "Subject", description: ""), .init(name: "Outcome", description: ""),
    ])

    /// 2026-10-25 at noon UTC, written in `en_US`, read in UTC.
    static let exportDate = CollectionExportDate(
        date: Date(timeIntervalSince1970: 1_792_929_600),
        locale: Locale(identifier: "en_US"),
        timeZone: TimeZone(identifier: "UTC"))

    /// A 3×2 PNG, a figure's image.
    static let figurePNG = Data(base64Encoded:
        "iVBORw0KGgoAAAANSUhEUgAAAAMAAAACCAIAAAASFvFNAAAAEElEQVR42mM4IScHQQxwFgBBAAYZ1ETuGQAAAABJRU5ErkJggg==")!

    /// A 4×1 PNG, the word cloud, with the terms it places, what was counted and two distinctive terms, one of them
    /// unpriced (L55): what the app hands an exporter.
    static let cloud = CollectionWordCloud(
        png: cloudPNG, pixelWidth: 4, pixelHeight: 1,
        terms: [.init(term: "quarantine", count: 1_204), .init(term: "ambassador", count: 7),
                .init(term: "line", count: 7), .init(term: "minister", count: 3)],
        counting: .init(documentCount: 5, termCount: 212, dictionaryForms: true),
        distinctive: .ranked(.init(
            rows: [.init(term: "quarantine", keyness: 1_240.46, fold: 38.2, count: 1_204, corpusCount: 2_411),
                   .init(term: "babelsberg", keyness: 80.1, fold: 6.44, count: 4, corpusCount: nil)],
            overRepresentedCount: 2, minimumCount: 3, rankedAmongTopFrequent: false, candidateCount: 40,
            referenceCutoffCount: 20, comparedAsPrinted: false,
            countedOn: "2026-10-12")))

    /// The word cloud's image, a 4×1 PNG.
    static let cloudPNG = Data(base64Encoded:
        "iVBORw0KGgoAAAANSUhEUgAAAAQAAAABCAIAAAB2XpiaAAAADUlEQVR42mOQszkBRwAa2QSJDqOG5AAAAABJRU5ErkJggg==")!

    /// Every figure's image is the same three-by-two PNG, whatever its volume.
    struct FixedFigureImages: FigureImageSource {
        func data(for image: FigureImageName) -> Data? { image.graphic == "fig1" ? CollectionRenderingFixtures.figurePNG : nil }
    }

    /// A telegram with a source note and a footnote, italics and bold, a labelled list with a head,
    /// a table, a figure with a head and a closer.
    static let telegramXML = """
    <div type="document" subtype="historical-document" n="7" xml:id="d7">
      <head>7. Telegram From the Embassy in France to the Department of State<note n="0" type="source" xml:id="d7fn0">Source: Department of State, Central Files, 611.3722/10–2262. Secret; Niact.</note></head>
      <opener><dateline rendition="#right"><placeName>Paris</placeName>, <date calendar="gregorian" when="1962-10-22">October 22, 1962</date>, 5 p.m.</dateline></opener>
      <p>The Ambassador saw the Foreign Minister <hi rend="italic">this morning</hi> and spoke of <hi rend="strong">the quarantine</hi>.<note n="1" xml:id="d7fn1">See Document 6.</note></p>
      <list>
        <head>Points made:</head>
        <label>1.</label>
        <item>The line would hold.</item>
        <label>2.</label>
        <item>The allies had been told.</item>
      </list>
      <table cols="2">
        <row><cell>Ship</cell><cell>Position</cell></row>
        <row><cell>Alpha</cell><cell>North of the line</cell></row>
      </table>
      <figure>
        <head>The quarantine line</head>
        <graphic url="fig1"/>
      </figure>
      <closer><signed><persName corresp="#p_GJ1">Gavin</persName></signed></closer>
    </div>
    """

    /// A memorandum with small capitals and a footnote in the middle of a paragraph.
    static let memorandumXML = """
    <div type="document" subtype="historical-document" n="8" xml:id="d8">
      <head>8. Memorandum From the President’s Special Assistant (<persName corresp="#p_BMG1">Bundy</persName>) to President Kennedy</head>
      <opener><dateline rendition="#right"><placeName>Washington</placeName>, <date calendar="gregorian" when="1962-10-23">October 23, 1962</date>.</dateline></opener>
      <p rend="center"><hi rend="smallcaps">Subject</hi></p>
      <p>The Executive Committee met at 10 a.m.<note n="1" xml:id="d8fn1">No record of the meeting has been found.</note> It agreed on the text of the proclamation.</p>
    </div>
    """

    /// `text`'s UTF-16 range in `flat`, as a highlight stores it.
    static func highlight(_ text: String, in flat: String, color: HighlightColor) throws -> ExportHighlight {
        let range = try #require(flat.range(of: text), "the flat text has no \(text.debugDescription)")
        let start = flat.utf16.distance(from: flat.utf16.startIndex, to: range.lowerBound)
        return ExportHighlight(startOffset: start, endOffset: start + text.utf16.count, color: color)
    }

    static func span(_ text: String, bold: Bool = false, italic: Bool = false, underline: Bool = false,
                     color: String? = nil, link: String? = nil) -> ProseFormattedSpan {
        ProseFormattedSpan(text: text, bold: bold, italic: italic, underline: underline, colorHex: color,
                           linkURL: link)
    }

    static func zoteroItem(_ title: String, volume: String, document: String, note: String) -> ZoteroJSONExporter.Item {
        ZoteroJSONExporter.Item(
            itemType: "bookSection", title: title,
            creators: [ZoteroJSONExporter.Creator(creatorType: "editor", name: "Edward C. Keefer")],
            bookTitle: "Foreign Relations of the United States, 1961–1963, Volume XI, Cuban Missile Crisis and Aftermath",
            date: "1996", publisher: "United States Government Printing Office", place: "Washington",
            url: "https://history.state.gov/historicaldocuments/\(volume)/\(document)",
            extra: "Document 7", tags: [ZoteroJSONExporter.Tag(tag: "Quarantine")],
            notes: [ZoteroJSONExporter.Note(note: note)])
    }

    /// A document's citation record as the assembly builds it, through `ZoteroJSONExporter.makeItem` (L34), so
    /// that the BibTeX and RIS pins hold the record's title rule (decision 165) and its date line (198): the
    /// fixture's records were written by hand until L34 and held neither. The access date, the day it is
    /// built, is left out, as the hand-written records left it.
    static func record(header: String, number: String, dateline: String?, volume: String, document: String,
                       note: String) -> ZoteroJSONExporter.Item {
        var item = ZoteroJSONExporter.makeItem(
            document: FRUSDocumentMetadata(documentId: document, documentNumber: number, header: header, dateline: dateline),
            volume: FRUSVolumeMetadata(
                title: "Foreign Relations of the United States, 1961–1963, Volume XI, Cuban Missile Crisis and Aftermath",
                editors: ["Edward C. Keefer"], generalEditor: nil, publicationDate: "1996", publicationPlace: "Washington",
                publisher: "United States Government Printing Office"),
            year: "1996", url: "https://history.state.gov/historicaldocuments/\(volume)/\(document)",
            isEditorialNote: false, tags: ["Quarantine"], notes: [note])
        item.accessDate = nil
        return item
    }

    /// The everything collection: every item kind, at every body depth, with every per-document
    /// override, under the full publication frame, its word cloud and its figures.
    static func everything() async throws -> (metadata: CollectionExportMetadata, items: [CollectionExportItem],
                                              options: CollectionExportOptions) {
        let telegram = try await ListShapeFixtures.renderModel(telegramXML)
        let memorandum = try await ListShapeFixtures.renderModel(memorandumXML)
        let flat = buildFlatText(from: telegram)
        let volume = "frus1961-63v11"
        let metadata = CollectionExportMetadata(
            name: "  The Crisis: A Reader  ", note: "Cables and memoranda of _October 1962_.",
            subtitle: "A _documentary_ record", authorLine: "Compiled by A. Researcher",
            projectName: "Crisis Diplomacy", projectResearchQuestion: "How did _quarantine_ become the word?",
            includeColophon: true,
            methodAppendixLines: ["Method", "Searched “quarantine” in 3 volumes.", "", "Read 12 documents."],
            exportDate: exportDate)
        let items: [CollectionExportItem] = [
            .prose([
                [span("An "), span("introduction", bold: true), span(" with "),
                 span("a link", link: "https://history.state.gov/"), span(".")],
                [span("A second paragraph,\nwith a line break, in "), span("colour", color: "CC1919"),
                 span(" and "), span("underlined italics", italic: true, underline: true), span(".")],
            ]),
            .heading("Part I: _The Discovery_", level: 1),
            .document(CollectionExportDocument(
                documentId: "d7", volumeId: volume, sortOrder: 1, bodyDepth: .full,
                title: "Cuban Missile Crisis — d7", date: "1962-10-22", bodyText: flat,
                noteTexts: ["Compare the _Paris_ reading\n\nwith London's.", "A second note."],
                citation: "Foreign Relations of the United States, 1961–1963, _Volume XI_, Document 7.",
                historyStateGovURL: "https://history.state.gov/historicaldocuments/\(volume)/d7",
                renderModel: telegram, header: "7. Telegram From the Embassy in France",
                dateline: "Paris, October 22, 1962, 5 p.m.",
                highlights: [try highlight("this morning", in: flat, color: .yellow),
                             try highlight("the quarantine", in: flat, color: .blue)],
                sourceNoteText: "Source: Department of State, Central Files, 611.3722/10–2262. Secret; Niact.",
                includeHeadnote: true, headnoteText: "The Embassy reports the Foreign Minister's view.",
                headnoteAuthorship: .aiGenerated,
                relatedDocumentCitations: ["Foreign Relations of the United States, 1961–1963, _Volume XI_, Document 8."],
                zoteroItem: record(header: "7. Telegram From the Embassy in France", number: "7",
                                   dateline: "Paris, October 22, 1962, 5 p.m.", volume: volume, document: "d7",
                                   note: "Compare the Paris reading."))),
            .heading("Section A", level: 2),
            .excerpt(CollectionExportExcerpt(
                text: "First paragraph of the quotation.\n\nSecond paragraph, \"quoted\" <verbatim> & kept.",
                documentId: "d7", volumeId: volume,
                citation: "Foreign Relations of the United States, 1961–1963, _Volume XI_, Document 7.",
                colorTag: "yellow")),
            .heading("Subsection i", level: 3),
            .document(CollectionExportDocument(
                documentId: "d8", volumeId: volume, sortOrder: 2, bodyDepth: .summaryOnly,
                title: "Cuban Missile Crisis — d8", bodyText: "", noteText: "A note on the summary.",
                citation: "Foreign Relations of the United States, 1961–1963, _Volume XI_, Document 8.",
                historyStateGovURL: "https://history.state.gov/historicaldocuments/\(volume)/d8",
                renderModel: memorandum, header: "8. Memorandum", summaryText: "Bundy reports.\n\nThe text is agreed.",
                includeHeadnote: true, headnoteText: "An edited headnote.", headnoteAuthorship: .aiEdited,
                zoteroItem: record(header: "8. Memorandum", number: "8", dateline: nil, volume: volume,
                                   document: "d8", note: "On the proclamation."))),
            .document(CollectionExportDocument(
                documentId: "d9", volumeId: volume, sortOrder: 3, bodyDepth: .index,
                title: "Cuban Missile Crisis — d9", bodyText: "Not printed at index depth.",
                noteTexts: ["An index entry's note."], citation: "",
                historyStateGovURL: "")),
            .document(CollectionExportDocument(
                documentId: "d10", volumeId: "frus1958-60v06", sortOrder: 4, bodyDepth: .full,
                title: "Cuba — d10", titleOverride: "The _Havana_ despatch",
                bodyText: "The first paragraph of a body with no model.\n\nThe second, on two\nlines.",
                noteTexts: ["Not printed: the override turns notes off."],
                citation: "Foreign Relations of the United States, 1958–1960, Volume VI, Document 10.",
                historyStateGovURL: "https://history.state.gov/historicaldocuments/frus1958-60v06/d10",
                header: "10. Despatch From the Embassy in Cuba to the Department of State",
                dateline: "Havana, January 2, 1959.",
                includeHeadnote: true, headnoteText: "A headnote written by hand.",
                headnoteAuthorship: .userWritten, includeNotesOverride: false,
                // Since L29 (#2000) the notes-off document has a record too, whose note BibTeX and RIS leave out.
                // Its record is titled from the volume's heading, never from the author's title (L34).
                zoteroItem: record(header: "10. Despatch From the Embassy in Cuba to the Department of State", number: "10",
                                   dateline: "Havana, January 2, 1959.", volume: "frus1958-60v06", document: "d10",
                                   note: "Not sent: the override turns notes off."))),
            .document(CollectionExportDocument(
                documentId: "d7", volumeId: "frus1961-63v11b", sortOrder: 5, bodyDepth: .full,
                title: "Cuban Missile Crisis — d7 again", bodyText: flat,
                citation: "Foreign Relations of the United States, 1961–1963, Volume XI, Document 7, again.",
                historyStateGovURL: "https://history.state.gov/historicaldocuments/frus1961-63v11b/d7",
                renderModel: telegram,
                highlights: [try highlight("this morning", in: flat, color: .green)],
                includeHeadnote: true, headnoteText: nil,
                applyHighlightsOverride: false, includeFootnotesOverride: false)),
            // A structured summary and headnote, stored as their JSON: members out of the schema's
            // order, an empty field, and text the page and the package escape.
            .document(CollectionExportDocument(
                documentId: "d11", volumeId: volume, sortOrder: 6, bodyDepth: .summaryOnly,
                title: "Cuban Missile Crisis — d11", bodyText: "",
                citation: "Foreign Relations of the United States, 1961–1963, _Volume XI_, Document 11.",
                historyStateGovURL: "https://history.state.gov/historicaldocuments/\(volume)/d11",
                summaryText: #"{"Disagreements": "", "Topics": "The quarantine & its <terms>", "KeyParticipants": "The President; Bundy"}"#,
                summaryFormat: .structured(schema: meeting),
                includeHeadnote: true, headnoteText: #"{"Outcome": "Agreed.", "Subject": "The \"quarantine\""}"#,
                headnoteFormat: .structured(schema: headnoteFields), headnoteAuthorship: .aiGenerated)),
            .excerpt(CollectionExportExcerpt(text: "An unattributed passage.", documentId: "", volumeId: "",
                                             citation: "", colorTag: nil)),
            .generated(CollectionGeneratedBlock(type: .archivalSources, title: "Sources & Archives", rows: [
                CollectionGeneratedRow(text: "Record Group 59"),
                CollectionGeneratedRow(text: "Central Files", secondaryText: "Documents 7, 8",
                                       url: "https://catalog.archives.gov/id/302021", indentLevel: 1),
                CollectionGeneratedRow(text: "_Lot_ 66 D 110", indentLevel: 2),
            ])),
            .generated(CollectionGeneratedBlock(type: .bibliography, title: "Bibliography", rows: [
                CollectionGeneratedRow(text: "Foreign Relations of the United States, 1961–1963, _Volume XI_, Document 7."),
            ])),
        ]
        var options = CollectionExportOptions()
        options.includeSourceNote = true
        options.applyHighlights = true
        options.includeWordCloud = true
        return (metadata, items, options)
    }

    /// The plain collection: no frame, no heading, no prose; contents by header and dateline, no
    /// footnotes, highlights or notes, and no word cloud.
    static func plain() async throws -> (metadata: CollectionExportMetadata, items: [CollectionExportItem],
                                         options: CollectionExportOptions) {
        let telegram = try await ListShapeFixtures.renderModel(telegramXML)
        let memorandum = try await ListShapeFixtures.renderModel(memorandumXML)
        let metadata = CollectionExportMetadata(name: "", note: nil, exportDate: exportDate)
        let items: [CollectionExportItem] = [
            .document(CollectionExportDocument(
                documentId: "d7", volumeId: "frus1961-63v11", sortOrder: 0, title: "Cuban Missile Crisis — d7",
                bodyText: buildFlatText(from: telegram), noteText: "Hidden by the options.",
                citation: "Foreign Relations of the United States, 1961–1963, Volume XI, Document 7.",
                historyStateGovURL: "https://history.state.gov/historicaldocuments/frus1961-63v11/d7",
                renderModel: telegram, header: "7. Telegram From the Embassy in France to the Department of State",
                dateline: "Paris, October 22, 1962, 5 p.m.")),
            .document(CollectionExportDocument(
                documentId: "d8", volumeId: "frus1961-63v11", sortOrder: 1, title: "Cuban Missile Crisis — d8",
                bodyText: buildFlatText(from: memorandum), renderModel: memorandum, header: "",
                dateline: nil)),
        ]
        let options = CollectionExportOptions(tocStyle: .headerAndDateline, includeFootnotes: false,
                                              applyHighlights: false, includeNotes: false)
        return (metadata, items, options)
    }

    static func sha256(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}

// MARK: - CollectionRenderingPinTests

/// What the kit's exporters write for the collections above, pinned by SHA-256 and length: the HTML
/// page, the Word package, the BibTeX and the RIS. The suite runs in Xcode, in `swift test` on a Mac
/// and on Linux in FRUS Explorer Light's CI, so passing everywhere is the claim that the same values
/// render the same bytes on every platform the kit is built for.
///
/// The pins were taken at the exporters' move into the kit (2026-10-25), which the app's own
/// exports, compared byte for byte before and after the move, showed changes no byte. A change to
/// what an export prints moves them: re-take each from the failure message, and say why here.
///
/// Re-taken 2026-10-31 for `everything.html` and `everything.docx`, because the everything collection
/// gained `d11`, a structured summary at summary depth with a structured headnote, which the exporters
/// print as its fields from that day. Rendered by the new code with `d11` taken out, both matched their
/// 2026-10-25 pins (42,639 and 36,190 bytes), so no byte of the documents already pinned moved; BibTeX
/// and RIS print no summary, and `d11` has no Zotero item, so their pins hold.
///
/// Re-taken by L29 for `everything.bib` and `everything.ris` (#2000), because `d10`, the document whose
/// override turns its notes off, gained a Zotero item with a note: its record now prints, without the
/// note, which until #2000 BibTeX and RIS would have printed. Rendered by the new code with `d10` taken
/// out, both matched their 2026-10-25 pins (1,061 and 810 bytes), so no byte of the records already
/// pinned moved. The page and the package read no Zotero item, so their pins hold.
///
/// Re-taken by L34 for all seven, because the exporters draw one plan of each document's lines
/// (`CollectionExportPlan`, the design's §3.8), and the fixture's records are built as the assembly builds
/// them:
/// - **The three pages** (47,670 to 49,089 bytes, 32,009 to 33,044, 30,872 to 32,446): the contents list
///   numbers the documents alone, in a list that keeps its role (#1993); a document opens as its plan has
///   it, a title of the author's over the citation as a line and *As published:* inside the volume's
///   heading (#1998, J46); each heading takes its level in the collection's outline (J32); a call whose
///   note does not print is the volume's number as text (#2007), and the source note prints once (#1991);
///   and the layer's rules for the rows, the levels and the *As published:* words.
/// - **The two packages** (38,622 to 42,856 bytes, 14,952 to 16,110): the contents list is the plan's
///   rows, each linked to its entry, where it was one `TOC` field over the heading styles; a note's mark is
///   the volume's number (#2001); and the section styles are one outline level down (J32).
/// - **BibTeX and RIS** (1,529 to 1,603 bytes, 1,163 to 1,248): the records are built through
///   `ZoteroJSONExporter.makeItem`, so their titles name the number once (decision 165), "Document 7:
///   Telegram From the Embassy in France", which the old rule would print "Document 7: 7. Telegram…", and
///   they carry their *Document date:* line (198). `d10`'s record is titled from the volume's heading,
///   never from the author's title.
///
/// Version history:
///   1.0 — 2026-10-25 (FRUS Explorer Light, S18a): initial implementation
///   1.1 — 2026-10-31: `structuredSummaryFields`; the page and the package re-pinned for `d11`
///   1.2 — 2026-11-08: the three HTML pages re-pinned for the index entry's arrival wash (Lane 2 of
///          the editors' annotations follow-ups plan): each page embeds the reader's stylesheet
///          (`CollectionItemHTMLRenderer.embeddedCSS`) and each grew by its 707 bytes, the block
///          `ReaderPageTests` names; the Word, BibTeX and RIS pins hold, and no fixture list item
///          carries an `xml:id`, so no `id="ix-…"` entered a page
///   1.3 — 2026-11-11 (FRUS Explorer Light, S21b's follow-up): the three HTML pages re-pinned for
///          the rule that boxes the links of a list item of links alone on screen (WCAG 2.2's 2.5.8):
///          each grew by its 1,683 bytes, the block `ReaderPageTests` names; the Word, BibTeX and
///          RIS pins hold, and no fixture list item holds links alone, so no `class="links-only"`
///          entered a page
///   1.4 — 2026-11-12 (FRUS Explorer Light, S21b's follow-up): the three HTML pages re-pinned for the
///          gloss links, named lists and footnote markers that rule now boxes: each grew by 1,346
///          bytes, the block `ReaderPageTests` names; the Word, BibTeX and RIS pins hold
///   1.5 — R6a (F6): the three HTML pages re-pinned for the stylesheet's comment on an index entry's
///          landing, which now says the script brings the entry's first line into view: each grew by
///          the 7 bytes `ReaderPageTests` names; the Word, BibTeX and RIS pins hold
///   1.6 — L29 (#2000): the BibTeX and RIS pins re-taken, because the everything collection's `d10`, the
///          document whose override turns its notes off, gained a Zotero item with a note: its record now
///          prints, without the note. The page and the package read no Zotero item, so their pins hold
///   1.7 — L34: all seven pins re-taken, for the one plan the exporters draw, and the records built through
///          `ZoteroJSONExporter.makeItem` (`record(…)`), where they were written by hand
///   1.8 — L58: the everything collection's page and package re-pinned, for two changes of wording and nothing
///          else, measured byte for byte: a headnote's line names its writer (decision 194), so d7's and d11's
///          Apple Intelligence headnotes read "Headnote by Apple Intelligence (on-device)" (12 bytes shorter each)
///          and d8's edited one "Headnote drafted by Apple Intelligence and edited" (14 longer), where they read
///          "AI-generated summary · …" and "…, edited by you"; and, d10 having a title of the compiler's, the
///          statement of sources ends with the collection's own sentence (#2005), a 215-byte paragraph in the page
///          (+205 in all, 49,089 to 49,294) and a 326-byte one in the stored package (+316, 42,856 to 43,172). The
///          other five pins hold
///   1.9 — L52: the everything and plain collections' pages re-pinned, because a person's name on a collection's web page
///          links to its row in the Persons Index where the collection has one, and is plain text elsewhere (decision 202),
///          as a term is (decision 174): neither collection has a Persons Index, so the telegram's Gavin (`p_GJ1`) and the
///          memorandum's Bundy (`p_BMG1`), which were `frusexplorer://person/` links no browser follows, are text. Each page is
///          shorter by exactly those links' markup: 120 bytes in the everything collection's (49,294 to 49,174), Gavin's
///          link twice at 60, where d8 prints its summary and not its heading; 121 in the plain collection's (33,044 to
///          32,923), Gavin's 60 and Bundy's 61. The preview's page holds no name its text prints, and Word, BibTeX and RIS
///          print names as text already, so their five pins hold
///   1.10 — L55: the everything collection's page and package re-pinned, because its word cloud carries the terms its
///          image places, what was counted and two distinctive terms, as the app's drawing hands them over from L55
///          (the Collections design's A12), and both print them under the image as two tables. The page grows by 2,642
///          bytes (49,174 to 51,816): the two tables, the lines under them, the stylesheet layer that comes with them,
///          and the image's description, which names the cloud's largest terms where every collection had one
///          sentence. The package grows by 6,267 (43,172 to 49,439): the two tables with their captions and header rows,
///          their notes, and the drawing's description. Rendered by the new code with the cloud's terms taken out, both
///          matched their 1.9 pins byte for byte, so nothing else moved. The plain and preview pages, the plain package,
///          BibTeX and RIS draw no cloud, and their five pins hold
///   1.11 — L68: the everything collection's page re-pinned, because its word cloud now follows its contents list, where
///          Word and the PDF print it (#2089, decision 321): the same 51,816 bytes in another order, the cloud's figure,
///          its two tables and their notes after the `<nav>` where they stood before it. With the cloud moved back before
///          the list, the page matched its 1.10 pin byte for byte, so nothing else moved. The fixtures hold no
///          cross-reference, so the addresses L68 writes for one change none of the seven outputs, and the other six pins
///          hold
///   1.12 — L88: the everything and plain packages re-pinned, because each table names its width and a grid of its
///          columns (#2135, R9b's B3): Word's own width, `w:tblW` `auto`, opens its properties, 31 bytes, and a
///          `w:tblGrid` follows them on a line of its own. The everything package grows by 495 bytes (49,439 to
///          49,934): 106 for each of the telegram's two tables, in d7 and in its second edition's d7 (columns of 816
///          and 2,256 twips), 107 for the cloud's *Terms in the word cloud* (1,416 and 1,536) and 176 for *Distinctive
///          terms*, five columns scaled to the text's 9,360; the plain package by 106 (16,110 to 16,216), the
///          telegram's table once. Each growth is those elements' bytes exactly, so nothing else moved. The pages,
///          BibTeX and RIS hold no Word table, and their five pins hold
///   1.13 — L95: the everything collection's page and package re-pinned for the owner's words from the EditableContent
///          review of 2026-12-03 (decision 9), in three sentences each: the word cloud's two notes (words "hidden by the
///          user", ranked "against corpus reference data bundled with FRUS Explorer") and the statement of sources'
///          line for the compiler's own titles, now "set by the collection's author". Each shrinks by 11 bytes (51,816
///          to 51,805 and 49,934 to 49,923), the three sentences' change exactly: rendered with v2's kit strings, both
///          matched their 1.12 pins byte for byte, and a diff of old and new holds those three sentences alone. The
///          plain and preview pages, the plain package, BibTeX and RIS print none of them, and their five pins hold
///   1.14 — L107: the three pages re-pinned for their print rules (#2015). On paper a note's popover is now hidden
///          and its call printed, so each note prints once, in the list under its document's text; until L107 a rule
///          meant to set each popover in its text instead stacked them all over the first page in WebKit and over every
///          page in Chromium. Each page shrinks by 192 bytes (51,805 to 51,613, 32,923 to 32,731 and
///          32,446 to 32,254), the print rules' change exactly. The packages, BibTeX and RIS hold no stylesheet, and
///          their four pins hold
///   1.15 — L112: the three pages re-pinned. A section's and a block's contents rows link to their headings, as a
///          document's does (#2109), and each heading carries its row's anchor: 40 bytes for a section
///          (`<a href="#section-1">`, its `</a>` and the heading's ` id="section-1"`) and 36 for a block. A new rule
///          keeps those rows looking as they did, 147 bytes with its comment. Printed, the new page falls after each
///          document's section, its notes with it, and no longer after its text, and the list of notes may break across
///          pages, its heading kept with its first note (L107's finding (a)): the print layer grows by 153 bytes, 30 for
///          the moved break, 52 for the list's rule and 71 for its heading's. The everything page grows by 492 (51,613
///          to 52,105: three sections, two blocks and the stylesheet's 300), the plain page by 300 (32,731 to 33,031:
///          the stylesheet alone) and the preview by 340 (32,254 to 32,594: a section and the stylesheet), those
///          changes' bytes exactly. The packages hold no label row and no two tables printed together, and with BibTeX
///          and RIS their four pins hold
///   1.16 — Copy-5: the everything collection's page and package re-pinned, because the colophon's "Where this came
///          from" lines are rewritten to the voice guide, each naming FRUS Explorer as the one that read, matched or
///          computed, with no dash (decision 9: this pin says the text moved). Both grow by the same 123 bytes (page
///          52,105 to 52,228, package 49,923 to 50,046), the same sentences in each; the other pins hold
///   1.17 — L134: the three pages re-pinned for a print rule (#2219). Printed, a section's heading and a block of the
///          reader's own text are kept with what follows them (`.section-heading, .prose-block`, `break-after: avoid`),
///          so that Chromium leaves neither alone at the foot of a page or on a page of its own. Each page grows by 82
///          bytes (52,228 to 52,310, 33,031 to 33,113 and 32,594 to 32,676), the rule's line exactly. The fixtures'
///          generated blocks are two, Sources & Archives and the Bibliography, given as rows, so L134's links in
///          Documents Cited, Not Included (#2277) and the Persons Index's row (#2228) reach none of the seven outputs.
///          The packages, BibTeX and RIS hold no stylesheet, and their four pins hold
///   1.18 — L146: the three pages re-pinned for two faults FRUS Explorer Light's accessibility audit found. The
///          reader's stylesheet, which each page embeds, draws the classification chip at its note's size, wrapping,
///          with corners 1em round, and gains `.visually-hidden`, the words a screen reader says before the chip
///          (#2275): 949 bytes, which `ReaderPageTests.heads` says line by line. The preview's own layer draws a
///          section with no title in #555, 7.46:1 on the page and 6.95:1 in its contents, where `opacity: 0.55` gave
///          3.55:1 and 3.51:1 (#2274): 102 bytes, the rule's colour and the comment that says why, in `previewCSS`,
///          which only the preview embeds. The everything and plain pages grow by 949 (52,310 to 53,259 and 33,113 to
///          34,062) and the preview by 1,051 (32,676 to 33,727), those changes' bytes exactly. An export draws no chip,
///          which only the reader's serializers turn on (`ReaderRendering`), so no markup moves. The packages, BibTeX
///          and RIS hold no stylesheet, and their four pins hold
///   1.19 — L171: the everything collection's page and package re-pinned, because the sentence on the source notes that
///          the app could not read is the owner's new one (answer 829): it gives the notes counted in the index, how many
///          could not be read, and the day. Both grow by the same 55 bytes (page 53,259 to 53,314, package 50,046 to
///          50,101), the sentence's change exactly. No other output prints it, and the other five pins hold
///   1.20 — L176: the everything collection's page and package re-pinned, because "Where this came from" is in the owner's
///          new words (answer 836). The volumes' sentence loses 36 bytes and the catalog's 5. What the app computed is said
///          once, where the model's line and the word lists' said it twice: one sentence of 203 bytes goes with its
///          paragraph, and the one left is 52 shorter. The page shrinks by 306 (53,314 to 53,008), 10 of them the
///          paragraph's marks, and the package by 417 (50,101 to 49,684), 121 of them its marks. The other five pins hold
///   1.21 — L191: the three pages re-pinned for their stylesheets alone (#2395, #2397). Each grows by the same 1,417 bytes
///          (53,008 to 54,425, 34,062 to 35,479 and 33,727 to 35,144), those rules' bytes exactly, so no markup moves. The
///          page's own layer has 392 of them, by which a document's side margins close up where the page is under 600 px
///          wide. The print layer has 1,025. One rule keeps every kind of heading with what follows it, where two named a
///          section's, the notes' and a text block (29 more bytes); a document closes on one margin, and the page's last
///          element has none (224); and in WebKit, which reads that first rule and doesn't keep it, a heading asks for room
///          under itself (772). The marks of *Show Parts* (#2426) are in no export, and the preview's page here is drawn
///          without them. No fixture document prints its source note above its heading, so neither package held the empty
///          paragraph that #2396 takes away, and with BibTeX and RIS their four pins hold
///   1.22 — 2026-12-29 (row L198): the everything collection's page and package re-pinned for the owner's words under
///          *Distinctive terms* (#2404, their answer 978): what a word is compared with is the whole FRUS series, with the day
///          it was counted, where it was "corpus reference data". The ranking's sentence grows by 39 bytes and the unpriced
///          words' by 11, and two straight apostrophes in "Where this came from" are curled, 2 bytes each. Both grow by those
///          54 bytes exactly (page 54,425 to 54,479, package 49,684 to 49,738). The other five pins hold
///   1.23 — L193 (L191's finding 9): the everything and plain pages re-pinned, because a table stands in a box that scrolls
///          sideways, where a wide one made a phone's whole page scroll. The box's style is 322 bytes, on a page that has a
///          table alone, and each box is 45. The everything page has four, the word cloud's two among them, and grows by 502
///          (54,479 to 54,981); the plain page has one, and grows by 367 (35,479 to 35,846). The preview's page has no table.
///          Neither collection numbers its documents, and with the packages, BibTeX and RIS the other five pins hold
///   1.24 — 2026-12-31 (row L207; the owner's answers 963 and 1062): the three pages and the everything collection's package
///          re-pinned for the seven highlight colors. Each page's stylesheet grows by 337 bytes: the reader's by 330, its
///          three new tints, and the export's own highlight rules by 7, seven tints as the reader has them and one rule for
///          the text over them, where there were four paler tints and a rule for links. The everything page grows by 153 more
///          for the bars beside a quotation, seven where there were four, each in its color at full strength. No markup
///          moves. So the pages go from 54,981 to 55,471, 35,846 to 36,183 and 35,144 to 35,481. The package grows by 256
///          (49,738 to 49,994): each of its two highlighted runs is shaded in the reader's color, 24 bytes more for the yellow
///          and 26 for the blue, and names Word's automatic color for its words, 23; and each of a yellow quotation's two
///          paragraphs names its own bar, 80. The plain package has neither, and with BibTeX and RIS its pin holds
///   1.25 — L212: the three pages re-pinned for their print rules alone. Each grows by the same 1,620 bytes (55,471 to 57,091,
///          36,183 to 37,803 and 35,481 to 37,101), those rules' bytes exactly, so no markup moves. In every engine a document's
///          number, citation and address stay with what follows them, and its *Source:* line and *See also* with what they
///          close (309). In WebKit, which reads that first rule and doesn't keep it, a document's first line asks for the room
///          of them all, or a section's heading over it does, and the signature or the last note holds the *Source:* line
///          (1,258). And a document that ends the page has no margin after it, where WebKit could print a blank page (53).
///          The packages, BibTeX and RIS hold no stylesheet, and their four pins hold
@Suite("A collection renders the same HTML, Word, BibTeX and RIS from the same values")
struct CollectionRenderingPinTests {

    typealias F = CollectionRenderingFixtures

    /// Each output's SHA-256 and byte count.
    static let pins: [String: (sha256: String, bytes: Int)] = [
        "everything.html": ("fea322a983d10a7df0fe6a4e42277943a972c6a0371496634cff1a855b149081", 57_091),
        "everything.docx": ("d31f31af06eb6e6768916d0fbee3966679a83dd62952d3d4e55dd0dd09d8f18e", 49_994),
        "everything.bib": ("89e6a475b67d7f9c3bce812c6dea70b17c0a03e911d93239eeb009932b255fd9", 1_603),
        "everything.ris": ("7f1ea461453a301c8238c2cdaecbccc72fbfee73af058bb8215048dd110cacb5", 1_248),
        "plain.html": ("913fbd3d0fe392772f081c3e44e92f4da966fa9133c6ca05acb633ff1ef5f8ef", 37_803),
        "plain.docx": ("65b61c7ef828bff3bec94ffd39bea7f579aa93a1e78f391cfb138e37307e891b", 16_216),
        "preview.html": ("a4a915ae41fd724debbc8965bfa7d417e78b8b33bdf6f10a78011d27ec935b01", 37_101),
    ]

    static func expectPin(_ name: String, _ data: Data, sourceLocation: SourceLocation = #_sourceLocation) {
        let pin = Self.pins[name]
        let actual = (F.sha256(data), data.count)
        #expect(pin?.sha256 == actual.0 && pin?.bytes == actual.1,
                "\(name) is \(actual.1) bytes, SHA-256 \(actual.0); its pin is \(pin.map { "\($0.bytes) bytes, \($0.sha256)" } ?? "missing")",
                sourceLocation: sourceLocation)
    }

    @Test("The everything collection's HTML page")
    func everythingHTML() async throws {
        let (metadata, items, options) = try await F.everything()
        var renderer = CollectionItemHTMLRenderer(options: options)
        renderer.figureImages = F.FixedFigureImages()
        let html = renderer.pageHTML(metadata: metadata, items: items, wordCloud: F.cloud)
        // What the pin holds, in part.
        #expect(html.contains("<title>The Crisis: A Reader</title>"))
        // L55: the cloud's two tables, under its image.
        #expect(html.contains("<caption class=\"table-caption\">Terms in the word cloud</caption>")
                && html.contains("<caption class=\"table-caption\">Distinctive terms</caption>"))
        #expect(html.contains("· October 25, 2026</p>"), "the colophon is not dated by the export's date")
        #expect(html.contains("src=\"data:image/png;base64,\(F.figurePNG.base64EncodedString())\""), "the figure is not embedded")
        #expect(html.contains("<a href=\"https://history.state.gov/\">a link</a>"))
        #expect(html.contains("<span style=\"color:#CC1919\">colour</span>"))
        #expect(html.contains("<h4 class=\"section-heading\" id=\"section-3\">Subsection i</h4>"))
        // L207: a highlight's words and a quotation's bar are in the reader's own colors, each rule in the page once.
        #expect(html.contains("<mark class=\"hl-yellow\">this morning</mark>") && html.contains("<figure class=\"excerpt-block excerpt-yellow\">"))
        for color in HighlightColor.allCases {
            #expect(html.components(separatedBy: "mark.hl-\(color.rawValue) { background: \(color.tint.css); }").count == 2)
            #expect(html.components(separatedBy: "figure.excerpt-\(color.rawValue) { border-left-color: #\(color.tint.solidHex); }").count == 2)
        }
        // L52 (decision 202): with no Persons Index, a name is text, never an app's link.
        #expect(!html.contains("frusexplorer://person/") && !html.contains("class=\"pers-name\""))
        Self.expectPin("everything.html", Data(html.utf8))
    }

    @Test("The everything collection's Word package")
    func everythingDocx() async throws {
        let (metadata, items, options) = try await F.everything()
        let data = DocxCollectionExporter(figureImages: F.FixedFigureImages())
            .documentData(metadata: metadata, items: items, options: options, wordCloud: F.cloud)
        let package = String(decoding: data, as: UTF8.self)
        #expect(package.contains("Exported October 25, 2026"), "the cover is not dated by the export's date")
        #expect(package.contains("word/media/wordcloud.png") && package.contains("word/media/figure1.png"))
        // L207: the words are shaded in the color that the reader's page makes on white, and never by the highlighter, whose
        // blue is a cyan. A quotation's bar is its highlight's color, and one made from no highlight keeps the style's gray.
        #expect(package.contains("<w:color w:val=\"auto\"/><w:shd w:val=\"clear\" w:color=\"auto\" w:fill=\"FFEF99\"/></w:rPr>"
                                 + "<w:t xml:space=\"preserve\">this morning</w:t>"))
        #expect(package.contains("w:fill=\"99CAFF\"/>") && !package.contains("<w:highlight"))
        #expect(package.components(separatedBy: "<w:pStyle w:val=\"ExcerptQuote\"/><w:pBdr><w:left w:val=\"single\" w:sz=\"12\" "
                                   + "w:space=\"8\" w:color=\"FFD600\"/></w:pBdr></w:pPr>").count == 3)
        #expect(package.components(separatedBy: "<w:pStyle w:val=\"ExcerptQuote\"/></w:pPr>").count == 2)
        // L55: the cloud's two tables, under its drawing.
        #expect(package.contains("<w:tblCaption w:val=\"Terms in the word cloud\"/>")
                && package.contains("<w:tblCaption w:val=\"Distinctive terms\"/>"))
        Self.expectPin("everything.docx", data)
    }

    /// L207 (the owner's answer 1062): the words over a tint are black in every export. Word's *Dateline* style is gray, and a
    /// highlight there kept it, at 3.47:1 on purple, 4.19 on pink and 4.35 on blue. In 1.1.1 it was 2.38 on the pink.
    @Test("A highlighted dateline is in Word's automatic color, and the rest of the line keeps its style's gray",
          arguments: HighlightColor.allCases)
    func aHighlightedDatelineInWord(color: HighlightColor) async throws {
        let telegram = try await ListShapeFixtures.renderModel(F.telegramXML)
        let flat = buildFlatText(from: telegram)
        let document = CollectionExportDocument(
            documentId: "d7", volumeId: "frus1961-63v11", sortOrder: 0, bodyDepth: .full, title: "Cuban Missile Crisis — d7",
            bodyText: flat, renderModel: telegram, header: "7. Telegram From the Embassy in France", dateline: nil,
            highlights: [try F.highlight("October 22, 1962", in: flat, color: color)])
        let package = String(decoding: DocxCollectionExporter().documentData(
            metadata: CollectionExportMetadata(name: "", note: nil, exportDate: F.exportDate), items: [.document(document)],
            options: CollectionExportOptions(applyHighlights: true)), as: UTF8.self)
        let line = try #require(package.components(separatedBy: "</w:p>").first {
            $0.contains("<w:pStyle w:val=\"Dateline\"/>") && $0.contains("October 22, 1962")
        }, "the package prints no dateline")
        #expect(line.contains("<w:color w:val=\"auto\"/><w:shd w:val=\"clear\" w:color=\"auto\" w:fill=\"\(color.tint.onWhiteHex)\"/></w:rPr>"
                              + "<w:t xml:space=\"preserve\">October 22, 1962</w:t>"))
        #expect(line.components(separatedBy: "<w:color ").count == 2 && line.contains("5 p.m."))
    }

    /// A structured summary was printed as its stored JSON until 2026-10-31; the readers showed its
    /// fields from that day, and the exports print them as the readers do: a paragraph a field, in the
    /// schema's order, each opening with its label in bold, the headnote's in italics as well.
    @Test("A structured summary and headnote print as their fields, in the page and the package")
    func structuredSummaryFields() async throws {
        let (metadata, items, options) = try await F.everything()
        let html = CollectionItemHTMLRenderer(options: options).pageHTML(metadata: metadata, items: items)
        for paragraph in ["<p><strong>Key Participants:</strong> The President; Bundy</p>",
                          "<p><strong>Topics:</strong> The quarantine &amp; its &lt;terms&gt;</p>",
                          "<p><strong>Disagreements:</strong></p>",
                          "<p><em><strong>Subject:</strong> The &quot;quarantine&quot;</em></p>",
                          "<p><em><strong>Outcome:</strong> Agreed.</em></p>"] {
            #expect(html.contains(paragraph), "\(paragraph)")
        }
        let subject = try #require(html.range(of: "<strong>Subject:</strong>"))
        let outcome = try #require(html.range(of: "<strong>Outcome:</strong>"))
        #expect(subject.lowerBound < outcome.lowerBound, "the headnote's fields are not in the schema's order")
        #expect(!html.contains("{&quot;"), "a stored JSON object is printed")

        let package = String(decoding: DocxCollectionExporter().documentData(metadata: metadata, items: items,
                                                                              options: options),
                             as: UTF8.self)
        let bold = #"<w:r><w:rPr><w:b/></w:rPr><w:t xml:space="preserve">"#
        let boldItalic = #"<w:r><w:rPr><w:b/><w:i/></w:rPr><w:t xml:space="preserve">"#
        for runs in [bold + #"Key Participants:</w:t></w:r><w:r><w:t xml:space="preserve"> The President; Bundy</w:t></w:r>"#,
                     bold + "Disagreements:</w:t></w:r>\n",
                     boldItalic + #"Subject:</w:t></w:r><w:r><w:rPr><w:i/></w:rPr><w:t xml:space="preserve"> The &quot;quarantine&quot;</w:t></w:r>"#] {
            #expect(package.contains(runs), "\(runs)")
        }
        #expect(!package.contains("{&quot;") && !package.contains(#"{"Outcome""#), "a stored JSON object is printed")
    }

    /// L197 (the owner's answer 982): the on-device model writes a list with its labels in bold now and then, and the exports
    /// printed its asterisks and signs. No pin moved for it: neither collection's plain summary has a mark.
    @Test("The words a model set in bold in a plain summary and headnote print in bold, and none of its marks prints")
    func theModelsBold() throws {
        let stored = "## Vienna\n1. **Key participants:** The President & the Chairman.\n2. **Topics:** Laos."
        let items: [CollectionExportItem] = [.document(CollectionExportDocument(
            documentId: "d87", volumeId: "frus1961-63v05", sortOrder: 0, bodyDepth: .summaryOnly, title: "Vienna — d87", bodyText: "",
            citation: "", historyStateGovURL: "", summaryText: stored, includeHeadnote: true, headnoteText: stored))]
        let metadata = CollectionExportMetadata(name: "Vienna", note: nil), options = CollectionExportOptions()

        let html = CollectionItemHTMLRenderer(options: options).pageHTML(metadata: metadata, items: items)
        let page = String(html[try #require(html.range(of: "<body")).lowerBound...])
        let printed = "<strong>Vienna</strong>\n1. <strong>Key participants:</strong> The President &amp; the Chairman.\n"
            + "2. <strong>Topics:</strong> Laos."
        #expect(page.contains("<p>\(printed)</p>"), "the summary: \(page)")
        #expect(page.contains("<p><em>\(printed)</em></p>"), "the headnote: \(page)")
        #expect(!page.contains("**") && !page.contains("## "), "a mark prints on the page")

        let package = String(decoding: DocxCollectionExporter().documentData(metadata: metadata, items: items, options: options),
                             as: UTF8.self)
        let bold = #"<w:r><w:rPr><w:b/></w:rPr><w:t xml:space="preserve">"#
        let boldItalic = #"<w:r><w:rPr><w:b/><w:i/></w:rPr><w:t xml:space="preserve">"#
        for runs in [bold + #"Key participants:</w:t></w:r><w:r><w:t xml:space="preserve"> The President &amp; the Chairman."#,
                     // A headnote's line breaks print as spaces, and its heading is still a line of its own to the reading.
                     boldItalic + #"Vienna</w:t></w:r><w:r><w:rPr><w:i/></w:rPr><w:t xml:space="preserve"> 1. </w:t></w:r>"#
                        + boldItalic + "Key participants:</w:t></w:r>"] {
            #expect(package.contains(runs), "\(runs)")
        }
        #expect(!package.contains("**") && !package.contains("## "), "a mark prints in the package")
    }

    @Test("The everything collection's BibTeX and RIS")
    func everythingReferences() async throws {
        let (_, items, options) = try await F.everything()
        let bib = BibTeXCollectionExporter().bibTeX(for: items, options: options)
        let ris = ZoteroCollectionExporter().ris(for: items, options: options)
        #expect(bib.components(separatedBy: "@incollection{").count - 1 == 3)
        #expect(ris.components(separatedBy: "TY  - CHAP").count - 1 == 3)
        // d10's record is there, without the note its override turns off (#2000).
        #expect(bib.contains("frus1958-60v06") && ris.contains("frus1958-60v06/d10"))
        #expect(!bib.contains("Not sent") && !ris.contains("Not sent"), "d10's note went out")
        Self.expectPin("everything.bib", Data(bib.utf8))
        Self.expectPin("everything.ris", Data(ris.utf8))
    }

    @Test("The plain collection's HTML page and Word package")
    func plain() async throws {
        let (metadata, items, options) = try await F.plain()
        let html = CollectionItemHTMLRenderer(options: options).pageHTML(metadata: metadata, items: items)
        #expect(html.contains("<title>Untitled Collection</title>"))
        #expect(!html.contains("footer class=\"colophon\""))
        // L52 (decision 202): Bundy, in d8's heading, and Gavin, in d7's closer, are text, with no Persons Index.
        #expect(html.contains("Special Assistant (Bundy) to President Kennedy") && !html.contains("frusexplorer://person/"))
        Self.expectPin("plain.html", Data(html.utf8))
        let data = DocxCollectionExporter().documentData(metadata: metadata, items: items, options: options)
        Self.expectPin("plain.docx", data)
    }

    /// The live preview's affordances, which only the preview sets: a citation card for a volume
    /// not on the device, the placeholder for a summary to come, and an untitled section.
    @Test("The preview's page")
    func preview() async throws {
        let telegram = try await ListShapeFixtures.renderModel(F.telegramXML)
        let metadata = CollectionExportMetadata(name: "Preview", note: nil, exportDate: F.exportDate)
        let items: [CollectionExportItem] = [
            .heading("  ", level: 1),
            .document(CollectionExportDocument(
                documentId: "d7", volumeId: "frus1961-63v11", sortOrder: 0, title: "Cuban Missile Crisis — d7",
                bodyText: "", citation: "Foreign Relations of the United States, 1961–1963, Volume XI, Document 7.")),
            .document(CollectionExportDocument(
                documentId: "d7", volumeId: "frus1961-63v11b", sortOrder: 1, bodyDepth: .summaryOnly,
                title: "Cuban Missile Crisis — d7", bodyText: "", renderModel: telegram)),
        ]
        var renderer = CollectionItemHTMLRenderer()
        renderer.citationOnlyVolumeIds = ["frus1961-63v11"]
        renderer.showsSummaryPlaceholders = true
        let html = renderer.pageHTML(metadata: metadata, items: items)
        #expect(html.contains("Untitled section"))
        // The elements, not the class names, which the preview's stylesheet holds as well.
        #expect(html.contains("<div class=\"citation-card\">"))
        #expect(html.contains("<div class=\"summary-placeholder\">"))
        Self.expectPin("preview.html", Data(html.utf8))
    }

    /// The export's date as the app leaves it, `nil`: the device's calendar, as the exporters'
    /// own formatters were. A named one is written in its locale and read in its time zone.
    @Test("An export is dated in the device's calendar unless the host names one")
    func exportDate() {
        let now = CollectionExportDate()
        #expect(now.locale == nil && now.timeZone == nil)
        let device = DateFormatter(); device.dateStyle = .long; device.timeStyle = .none
        #expect(now.formatter.string(from: F.exportDate.date) == device.string(from: F.exportDate.date))
        #expect(F.exportDate.formatter.string(from: F.exportDate.date) == "October 25, 2026")
        // 03:00 UTC on the 26th is the evening of the 25th in Los Angeles: the zone decides the day.
        let moment = Date(timeIntervalSince1970: 1_792_983_600)
        let utc = CollectionExportDate(date: moment, locale: Locale(identifier: "en_US"),
                                       timeZone: TimeZone(identifier: "UTC"))
        let pacific = CollectionExportDate(date: moment, locale: Locale(identifier: "en_US"),
                                           timeZone: TimeZone(identifier: "America/Los_Angeles"))
        #expect(utc.formatter.string(from: moment) == "October 26, 2026")
        #expect(pacific.formatter.string(from: moment) == "October 25, 2026")
        #expect(CollectionColophon.text(for: [], dated: F.exportDate)
                == "Compiled with FRUS Explorer · 0 documents from 0 volumes · October 25, 2026")
    }
}

// MARK: - CollectionNotesSettingTests

/// A document's research-notes setting holds in every export that carries notes as text (#2000).
///
/// The PDF, the web page and Word print a document's notes by its own setting or its section's, which
/// the assembly hands on as one value, else by the collection's. Until #2000 the four exports that
/// carry notes as text did not: BibTeX and RIS read the collection's switch alone, the Zotero send
/// read no setting at all, and a shared `.fruscollection` file carried every document's notes once
/// the export sheet's *Include my research notes* was on. So a note its author had turned off for a
/// document or a section went into a `.bib` or `.ris` file, a Zotero library or a colleague's copy.
/// The references' test and the shared file's failed on the code before the fix. The records the
/// send posts are `ZoteroCollectionExporter.records(for:options:)`, held here too; that the sheet's
/// send posts them is the app's test, which reads the sheet (`CollectionZoteroSendNotesTests`).
///
/// Version history:
///   1.0 — L29 (#2000): initial implementation
@Suite("A document's research-notes setting holds in BibTeX, RIS, the Zotero send and a shared file (#2000)")
struct CollectionNotesSettingTests {

    typealias F = CollectionRenderingFixtures
    typealias R = CollectionResolutionFixtures

    /// Three documents, each with one note and a Zotero item that carries it: `d1` follows the
    /// collection, `d2` has its notes off and `d3` has them on.
    static func documents() -> [CollectionExportItem] {
        let settings: [(id: String, notes: Bool?)] = [("d1", nil), ("d2", false), ("d3", true)]
        return settings.enumerated().map { index, document -> CollectionExportItem in
            let (id, notes) = document
            return .document(CollectionExportDocument(
                documentId: id, volumeId: "frus1961-63v11", sortOrder: index, title: id, bodyText: "",
                noteTexts: ["The note on \(id)."], citation: "Document \(id).",
                includeNotesOverride: notes,
                zoteroItem: F.zoteroItem("Document \(id)", volume: "frus1961-63v11", document: id,
                                         note: "The note on \(id).")))
        }
    }

    /// The documents whose note `text` holds, in order.
    static func carried(_ text: String) -> [String] {
        ["d1", "d2", "d3"].filter { text.contains("The note on \($0).") }
    }

    @Test("BibTeX and RIS carry a document's notes where the page prints them, and only there",
          arguments: [true, false])
    func referencesFollowThePage(collectionNotes: Bool) {
        var options = CollectionExportOptions()
        options.includeNotes = collectionNotes
        let items = Self.documents()
        let page = CollectionItemHTMLRenderer(options: options).pageHTML(
            metadata: CollectionExportMetadata(name: "Notes", note: nil, exportDate: F.exportDate), items: items)
        let bib = BibTeXCollectionExporter().bibTeX(for: items, options: options)
        let ris = ZoteroCollectionExporter().ris(for: items, options: options)
        // The page prints d1's note by the collection's switch, d2's never and d3's always.
        let printed = collectionNotes ? ["d1", "d3"] : ["d3"]
        #expect(Self.carried(page) == printed)
        #expect(Self.carried(bib) == printed, "\(bib)")
        #expect(Self.carried(ris) == printed, "\(ris)")
        // Every record stays, with its tags: only the notes are left out.
        #expect(bib.components(separatedBy: "@incollection{").count - 1 == 3)
        #expect(ris.components(separatedBy: "TY  - CHAP").count - 1 == 3)
        #expect(ris.components(separatedBy: "KW  - Quarantine").count - 1 == 3)
    }

    @Test("The Zotero send's records are the RIS file's, each with its notes where they print and its tags always",
          arguments: [true, false])
    func zoteroSendRecords(collectionNotes: Bool) {
        var options = CollectionExportOptions()
        options.includeNotes = collectionNotes
        let records = ZoteroCollectionExporter.records(for: Self.documents(), options: options)
        #expect(records.map { $0.notes?.map(\.note) ?? [] }
                == [collectionNotes ? ["The note on d1."] : [], [], ["The note on d3."]])
        #expect(records.allSatisfy { $0.tags?.map(\.tag) == ["Quarantine"] })
        let exporter = RISExporter()
        #expect(records.map { exporter.export(zoteroItem: $0) }.joined(separator: "\n\n")
                == ZoteroCollectionExporter().ris(for: Self.documents(), options: options))
    }

    @Test("A shared file with notes included carries a document's notes where its notes print, and only there")
    func sharedFileFollowsTheSettings() {
        func collection(notes: Bool) -> CollectionExport {
            CollectionExport(
                id: UUID(), name: "Notes", projectIds: [],
                entries: [
                    R.entry(0, kind: .document, document: "d1"),
                    R.entry(1, kind: .document, document: "d2") { $0.includeNotesOverride = false },
                    R.entry(2, kind: .heading, text: "Part") { $0.includeNotesOverride = false },
                    R.entry(3, kind: .document, document: "d3"),
                    R.entry(4, kind: .document, document: "d4") { $0.includeNotesOverride = true },
                    R.entry(5, kind: .heading, text: "Another part"),
                    R.entry(6, kind: .document, document: "d5"),
                ],
                defaultBodyDepth: "full", footnoteStyle: "all", tocStyle: "citation", applyHighlights: false,
                includeNotes: notes, includeWordCloud: false, defaultIncludeHeadnote: false)
        }
        func carried(_ value: CollectionExport, sheetSwitch: Bool = true) -> [String] {
            NativeCollectionSerializer.makeFile(from: value, includeNotes: sheetSwitch) {
                ["The note on \($0.documentId)."]
            }.entries.filter { $0.notes != nil }.compactMap(\.documentId)
        }
        // d2's own setting and d3's section's turn them off; d4's own turns them on under the
        // section; "Another part" closes the section, so d5 follows the collection again.
        #expect(carried(collection(notes: true)) == ["d1", "d4", "d5"])
        #expect(carried(collection(notes: false)) == ["d4"])
        // The sheet's switch still comes first: off, no document's notes travel.
        #expect(carried(collection(notes: true), sheetSwitch: false) == [])
    }
}

// MARK: - CollectionOutlineCoreTests

/// The outline's value core, which the resolver runs and a host's collections nest by: three levels
/// deep, over `StructuralRef`s alone.
///
/// Version history:
///   1.0 — 2026-10-25 (FRUS Explorer Light, S18a): initial implementation, with the core's move into
///          the kit
@Suite("A collection's outline, three levels deep, over values")
struct CollectionOutlineCoreTests {

    static func heading(_ level: Int, bodyDepth: String? = nil) -> CollectionOutline.StructuralRef {
        CollectionOutline.StructuralRef(isHeading: true, level: level, bodyDepthOverride: bodyDepth)
    }
    static let entry = CollectionOutline.StructuralRef(isHeading: false, level: 1, bodyDepthOverride: nil)

    @Test("Depths clamp to three, an orphan jump lifts to one below its predecessor, and an entry takes its heading's")
    func depths() {
        let refs = [Self.entry, Self.heading(1), Self.entry, Self.heading(3), Self.entry,
                    Self.heading(3), Self.heading(7), Self.entry, Self.heading(0), Self.entry]
        #expect(CollectionOutline.maxLevel == 3)
        #expect(CollectionOutline.resolvedDepths(refs) == [0, 1, 1, 2, 2, 3, 3, 3, 1, 1])
    }

    @Test("An export leaves out an untitled heading and lifts what it owns one level")
    func exportLevels() {
        let refs = [Self.heading(1), Self.heading(2), Self.heading(3), Self.entry, Self.heading(2), Self.entry]
        let untitled = [false, true, false, false, false, false]
        #expect(CollectionOutline.exportLevels(refs, untitled: untitled) == [1, nil, 2, 2, 2, 2])
    }

    @Test("A heading owns everything to the next heading at its level or shallower")
    func sectionRanges() {
        let refs = [Self.heading(1), Self.heading(2), Self.entry, Self.heading(3), Self.entry,
                    Self.heading(2), Self.entry, Self.heading(1)]
        #expect(CollectionOutline.sectionRange(of: 1, refs: refs) == 1..<5)
        #expect(CollectionOutline.sectionRange(of: 0, refs: refs) == 0..<7)
        #expect(CollectionOutline.sectionRange(of: 2, refs: refs) == 2..<3, "an entry owns itself")
    }

    @Test("A heading moves with its section, and a drop into it is refused")
    func moves() {
        let refs = [Self.heading(1), Self.entry, Self.heading(2), Self.entry, Self.heading(1), Self.entry]
        #expect(CollectionOutline.movedOrder(refs, fromIndex: 2, toOffset: 6) == [0, 1, 4, 5, 2, 3])
        #expect(CollectionOutline.movedOrder(refs, fromIndex: 0, toOffset: 2) == nil)
        #expect(CollectionOutline.movedOrder(refs, fromIndex: 5, toOffset: 0) == [5, 0, 1, 2, 3, 4])
    }

    @Test("A collapsed heading hides its section but itself")
    func collapse() {
        let refs = [Self.heading(1), Self.heading(2), Self.entry, Self.heading(3), Self.entry, Self.heading(1)]
        #expect(CollectionOutline.visibleIndices(refs, collapsedHeadingIndices: [1]) == [0, 1, 5])
        #expect(CollectionOutline.visibleIndices(refs, collapsedHeadingIndices: [2]) == [0, 1, 2, 3, 4, 5],
                "an entry cannot collapse")
    }

    @Test("A deeper heading's default shadows its ancestors', and a sibling without one resets")
    func cascades() {
        let refs = [Self.heading(1, bodyDepth: "index"), Self.entry, Self.heading(2, bodyDepth: "full"), Self.entry,
                    Self.heading(2), Self.entry, Self.heading(1), Self.entry]
        #expect(CollectionOutline.sectionBodyDepthOverrides(refs)
                == ["index", "index", "full", "full", "index", "index", nil, nil])
        let flags: [Bool?] = [true, nil, nil, nil, false, nil, nil, nil]
        #expect(CollectionOutline.sectionOverrideValues(refs, headingValues: flags)
                == [true, true, true, true, false, false, nil, nil])
    }
}

// MARK: - CollectionProseSpanTests

/// The rules a prose block's runs become spans by, which every host's reader of the stored RTF calls.
///
/// Version history:
///   1.0 — 2026-10-25 (FRUS Explorer Light, S18a): initial implementation, with the rules' move into
///          the kit
@Suite("A prose block's runs become paragraphs of spans")
struct CollectionProseSpanTests {

    @Test("A blank line starts a paragraph, and an empty part makes no span")
    func paragraphs() {
        var paragraphs: [[ProseFormattedSpan]] = [[]]
        CollectionProse.append(text: "One\n\nTwo, ", bold: false, italic: false, underline: false,
                               colorHex: nil, linkURL: nil, to: &paragraphs)
        CollectionProse.append(text: "bold\n\n\n\nThree", bold: true, italic: false, underline: false,
                               colorHex: "CC1919", linkURL: nil, to: &paragraphs)
        #expect(paragraphs.map { $0.map(\.text) } == [["One"], ["Two, ", "bold"], [], ["Three"]])
        #expect(paragraphs[1][1].bold && paragraphs[1][1].colorHex == "CC1919")
    }

    /// L192's finding 9: a bold title, a Return, Bold turned off, and another Return is a run that ends in a break and a run
    /// that begins with one, and the export made one paragraph of the title and the text under it.
    @Test("A blank line whose two breaks are in two runs starts a paragraph, wherever the formatting changes")
    func aBlankLineBetweenRuns() {
        /// The paragraphs of `text`, its runs split at `cuts`, each run bold or not in turn.
        func paragraphs(_ text: String, cutAt cuts: [Int]) -> [String] {
            var paragraphs: [[ProseFormattedSpan]] = [[]]
            let characters = Array(text), edges = [0] + cuts + [characters.count]
            for (index, (start, end)) in zip(edges, edges.dropFirst()).enumerated() {
                CollectionProse.append(text: String(characters[start..<end]), bold: index.isMultiple(of: 2), italic: false,
                                       underline: false, colorHex: nil, linkURL: nil, to: &paragraphs)
            }
            #expect(paragraphs.joined().allSatisfy { !$0.text.isEmpty }, "an empty span")
            return paragraphs.map { $0.map(\.text).joined() }
        }
        #expect(paragraphs("A title\n\nIts text.", cutAt: [8]) == ["A title", "Its text."])
        // A text's paragraphs are its own, whatever runs it's in: every cut of every one of these gives what no cut gives.
        for text in ["A\n\nB", "A\n\n\nB", "A\n\n\n\nB", "\n\nA\n", "A\nB\n\nC\n\n", "\n\n\n"] {
            let whole = paragraphs(text, cutAt: [])
            for first in 1..<text.count {
                #expect(paragraphs(text, cutAt: [first]) == whole, "\(text.debugDescription) cut at \(first)")
                for second in (first + 1)..<max(text.count, first + 1) {
                    #expect(paragraphs(text, cutAt: [first, second]) == whole,
                            "\(text.debugDescription) cut at \(first) and \(second)")
                }
            }
        }
    }

    @Test("A colour is uppercase RRGGBB, and near-black is none")
    func hex() {
        #expect(CollectionProse.hex(r: 0.079, g: 0.0, b: 0.07) == nil)
        #expect(CollectionProse.hex(r: 1, g: 0, b: 0) == "FF0000")
        #expect(CollectionProse.hex(r: 0.5, g: 0.08, b: 0.999) == "7F14FE")
    }
}

// MARK: - CollectionWordCloudTableTests (L55)

/// The word cloud's terms as tables (L55; the Collections design's A12): what the web page and the Word package print
/// under the image, from the values the app's drawing hands an exporter, and the words the tables carry. Compiled
/// twice, as the suites above are, so the page and the package print the same bytes in `swift test` and on Linux.
///
/// The PDF, which the app draws, prints the same rows as lines; `WordCloudTableGapTests` and the export parity suite
/// (`CollectionTests.swift`, Xcode's) hold it to them.
///
/// Version history:
///   1.0 — L55: initial implementation
@Suite("The word cloud's terms print as tables under its image, in the web page and in Word (L55)")
struct CollectionWordCloudTableTests {

    typealias F = CollectionRenderingFixtures

    /// One document, exported with the word cloud on.
    static func collection() -> (CollectionExportMetadata, [CollectionExportItem], CollectionExportOptions) {
        let metadata = CollectionExportMetadata(name: "Cloud", note: nil, exportDate: F.exportDate)
        let items: [CollectionExportItem] = [.document(CollectionExportDocument(
            documentId: "d7", volumeId: "frus1961-63v11", sortOrder: 0, title: "Telegram", bodyText: "The quarantine.",
            citation: "Foreign Relations of the United States, 1961–1963, Volume XI, Document 7."))]
        var options = CollectionExportOptions()
        options.includeWordCloud = true
        return (metadata, items, options)
    }

    /// The page from its word cloud's figure to the first item after it, a document's section. Until L68 the cloud stood
    /// before the contents list and this cut to `<nav>`; since #2089 (L68, decision 321) the list comes first, and the
    /// cut ends where the cloud's tables do.
    static func cloudSection(_ page: String) throws -> String {
        let start = try #require(page.range(of: "<figure class=\"word-cloud\">"), "the page draws no word cloud")
        let end = try #require(page.range(of: "<section", range: start.upperBound..<page.endIndex))
        return String(page[start.lowerBound..<end.lowerBound])
    }

    /// The description the fixture's cloud gives its image: its first three terms listed as the export's locale lists
    /// them, `en_US`'s with a comma before *and*.
    static let description = "Word cloud of this collection’s most frequent terms, led by quarantine, ambassador, and line. "
        + "The table after it lists every term it shows, with its count."

    @Test("The web page prints the terms the image places as a table with a header for each column, then the distinctive terms")
    func webPage() throws {
        let (metadata, items, options) = Self.collection()
        let page = CollectionItemHTMLRenderer(options: options).pageHTML(metadata: metadata, items: items, wordCloud: F.cloud)
        let section = try Self.cloudSection(page)
        #expect(section.contains("<img alt=\"\(Self.description)\" src=\"data:image/png;base64,\(F.cloudPNG.base64EncodedString())\""))
        #expect(section.contains("""
            </figure>
            <div class="table-scroll" tabindex="0"><table class="frus-table word-cloud-table">
              <caption class="table-caption">Terms in the word cloud</caption>
              <thead><tr><th scope="col">Term</th><th scope="col" class="num">Occurrences</th></tr></thead>
              <tbody>
                <tr><td>quarantine</td><td class="num">1,204</td></tr>
                <tr><td>ambassador</td><td class="num">7</td></tr>
                <tr><td>line</td><td class="num">7</td></tr>
                <tr><td>minister</td><td class="num">3</td></tr>
              </tbody>
            </table></div>
            <p class="word-cloud-note">Counted in the full text of this collection’s 5 documents, notes included, whatever this export prints: each word in its dictionary form, leaving out common words and those hidden by the user on the device that made the export.</p>
            <p class="word-cloud-note">The cloud shows 4 of the 212 terms counted, the most frequent that fit it.</p>
            <div class="table-scroll" tabindex="0"><table class="frus-table word-cloud-table">
              <caption class="table-caption">Distinctive terms</caption>
              <thead><tr><th scope="col">Term</th><th scope="col" class="num">Keyness (G²)</th><th scope="col" class="num">More often here</th><th scope="col" class="num">In this collection</th><th scope="col" class="num">In the series</th></tr></thead>
              <tbody>
                <tr><td>quarantine</td><td class="num">1,240.5</td><td class="num">38×</td><td class="num">1,204</td><td class="num">2,411</td></tr>
                <tr><td>babelsberg</td><td class="num">80.1</td><td class="num">6.4×</td><td class="num">4</td><td class="num">fewer than 20 (unpriced)</td></tr>
              </tbody>
            </table></div>
            <p class="word-cloud-note">Ranked by keyness (log-likelihood): how clearly each word that occurs at least 3 times in this collection stands out against the whole FRUS series, as FRUS Explorer counted it on October 12, 2026. A word is listed only where this collection uses it more often than the series does.</p>
            <p class="word-cloud-note">A word that occurs fewer than 20 times in the whole series is unpriced: it has no series-wide count, so it scores as if the series never used it.</p>

            """), "the page does not print the cloud's two tables under its image")
        // The tables' styles come with them, once.
        #expect(page.components(separatedBy: "The word cloud's terms (L55)").count - 1 == 1)
        #expect(page.contains("table.word-cloud-table .num { text-align: right;"))
        // L193: each in the box that a wide table scrolls in, with the box's style. The second is 473 points wide in the owner's
        // own export, and a phone's page went sideways with it.
        #expect(page.contains(".table-scroll { overflow-x: auto;"), "the tables' box has no style")
    }

    @Test("The Word package prints them as tables whose first row is a header row, under the drawing it describes")
    func wordPackage() throws {
        let (metadata, items, options) = Self.collection()
        let package = String(decoding: DocxCollectionExporter().documentData(metadata: metadata, items: items,
                                                                              options: options, wordCloud: F.cloud),
                             as: UTF8.self)
        let drawing = try #require(package.range(of: "descr=\"\(Self.description)\""), "the drawing is not described as the collection's own")
        let pageBreak = try #require(package.range(of: "<w:br w:type=\"page\"/>", range: drawing.upperBound..<package.endIndex))
        let tables = String(package[drawing.upperBound..<pageBreak.lowerBound])
        let header = "<w:tc><w:p><w:pPr><w:spacing w:after=\"0\"/></w:pPr><w:r><w:rPr><w:b/></w:rPr>"
            + "<w:t xml:space=\"preserve\">Term</w:t></w:r></w:p></w:tc>"
        // L88: the table's grid follows its properties, before its header row, each column set for its longest text
        // (the term's 10 characters and the count's header, 11) at 120 twips a character, with 216 of margins.
        #expect(tables.contains("<w:tblCaption w:val=\"Terms in the word cloud\"/></w:tblPr>\n"
                                + "      <w:tblGrid><w:gridCol w:w=\"1416\"/><w:gridCol w:w=\"1536\"/></w:tblGrid>\n"
                                + "      <w:tr><w:trPr><w:tblHeader/></w:trPr>" + header))
        #expect(tables.contains("<w:tc><w:p><w:pPr><w:spacing w:after=\"0\"/><w:jc w:val=\"right\"/></w:pPr><w:r><w:rPr><w:b/></w:rPr>"
                                + "<w:t xml:space=\"preserve\">Occurrences</w:t></w:r></w:p></w:tc></w:tr>"),
                "the count's header is not bold and to the right")
        #expect(tables.contains("<w:tr><w:tc><w:p><w:pPr><w:spacing w:after=\"0\"/></w:pPr><w:r><w:t xml:space=\"preserve\">quarantine</w:t></w:r></w:p></w:tc>"
                                + "<w:tc><w:p><w:pPr><w:spacing w:after=\"0\"/><w:jc w:val=\"right\"/></w:pPr><w:r><w:t xml:space=\"preserve\">1,204</w:t></w:r></w:p></w:tc></w:tr>"))
        #expect(tables.contains("<w:tblCaption w:val=\"Distinctive terms\"/>"))
        #expect(tables.contains("<w:t xml:space=\"preserve\">fewer than 20 (unpriced)</w:t>"))
        // Each table's caption precedes it, kept with it, and its notes follow it.
        let caption = try #require(tables.range(of: "<w:t xml:space=\"preserve\">Terms in the word cloud</w:t>"))
        let table = try #require(tables.range(of: "<w:tbl>"))
        let note = try #require(tables.range(of: "The cloud shows 4 of the 212 terms counted, the most frequent that fit it."))
        #expect(caption.lowerBound < table.lowerBound && table.lowerBound < note.lowerBound)
        #expect(tables.contains("<w:pPr><w:pStyle w:val=\"Normal\"/><w:keepNext/><w:spacing w:before=\"240\"/></w:pPr>"))
        #expect(tables.components(separatedBy: "<w:tbl>").count - 1 == 2, "the package does not print the cloud's two tables")
    }

    @Test("A cloud with no terms prints the image alone, as every export did before L55")
    func noTerms() throws {
        let (metadata, items, options) = Self.collection()
        let bare = CollectionWordCloud(png: F.cloudPNG, pixelWidth: 4, pixelHeight: 1)
        let renderer = CollectionItemHTMLRenderer(options: options)
        let page = renderer.pageHTML(metadata: metadata, items: items, wordCloud: bare)
        #expect(try Self.cloudSection(page) == """
            <figure class="word-cloud">
              <img alt="Word cloud of the most frequent terms in this collection" src="data:image/png;base64,\(F.cloudPNG.base64EncodedString())" style="max-width:100%;height:auto;" />
              <figcaption>Most frequent terms in this collection</figcaption>
            </figure>


            """)
        #expect(!page.contains("word-cloud-table") && !page.contains("The word cloud's terms (L55)"))
        // A host that hands the page the image alone gets the same page.
        #expect(renderer.pageHTML(metadata: metadata, items: items, wordCloudPNGBase64: F.cloudPNG.base64EncodedString()) == page)
        let package = String(decoding: DocxCollectionExporter().documentData(metadata: metadata, items: items,
                                                                              options: options, wordCloud: bare),
                             as: UTF8.self)
        #expect(package.contains("descr=\"Word cloud of the most frequent terms in this collection\""))
        #expect(!package.contains("<w:tbl>") && !package.contains("Terms in the word cloud"))
    }

    @Test("The tables say what was counted, and the distinctive terms what their ranking could see")
    func words() {
        func notes(_ cloud: CollectionWordCloud) -> [[String]] { cloud.tables(locale: Locale(identifier: "en_US")).map(\.notes) }
        func cloud(termCount: Int = 212, dictionaryForms: Bool = true,
                   distinctive: CollectionWordCloud.Distinctive? = nil) -> CollectionWordCloud {
            CollectionWordCloud(png: F.cloudPNG, pixelWidth: 4, pixelHeight: 1,
                                terms: [.init(term: "quarantine", count: 9), .init(term: "line", count: 2)],
                                counting: .init(documentCount: 1, termCount: termCount, dictionaryForms: dictionaryForms),
                                distinctive: distinctive)
        }
        // What was counted: in the form the device counted in, and how many of the terms the cloud shows.
        #expect(notes(cloud(termCount: 2, dictionaryForms: false)) == [[
            "Counted in the full text of this collection’s one document, notes included, whatever this export prints: each word as printed, which another device may count differently, leaving out common words and those hidden by the user on the device that made the export.",
            "The cloud shows every term counted."]])
        // A host that says nothing of its count prints no lines.
        #expect(CollectionWordCloud(png: F.cloudPNG, pixelWidth: 4, pixelHeight: 1, terms: [.init(term: "line", count: 2)])
            .tables().map(\.notes) == [[]])
        // The ranking, among the most frequent words alone, priced throughout, compared as printed, and cut short.
        let ranked = CollectionWordCloud.Distinctive.ranked(.init(
            rows: [.init(term: "quarantine", keyness: 9.04, fold: 12.5, count: 9, corpusCount: 1_000)],
            overRepresentedCount: 1_500, minimumCount: 3, rankedAmongTopFrequent: true, candidateCount: 220,
            referenceCutoffCount: 1, comparedAsPrinted: true))
        #expect(notes(cloud(distinctive: ranked)).last == [
            "Ranked by keyness (log-likelihood): how clearly each of this collection’s 220 most frequent words stands out against the whole FRUS series. A word is listed only where this collection uses it more often than the series does.",
            "Counted and compared as printed on this device; another device may count and compare differently.",
            "The table lists the 1 most distinctive of the 1,500 words this collection uses more often than the series does."])
        // No ranking: the caption and the sentence that says why, and no columns.
        let reasons: [(CollectionWordCloud.Distinctive.Unavailable, String)] = [
            (.noTermsAboveFloor(minimum: 3), "None is listed: no word occurs at least 3 times in this collection, too few to rank."),
            (.noTermsAboveFloor(minimum: 1), "None is listed: no word occurs at least once in this collection, too few to rank."),
            (.nothingOverRepresented, "None is listed: this collection uses no word more often than the FRUS series does."),
            (.settingsDiffer, "None is listed: the Word Cloud’s settings on the device that made this export count words differently from FRUS Explorer’s count of the whole FRUS series, so the two cannot be compared."),
            (.noReference, "None is listed: the device that made this export could not compare its count with the whole FRUS series."),
        ]
        for (reason, sentence) in reasons {
            let table = cloud(distinctive: .unavailable(reason)).tables().last
            #expect(table?.caption == "Distinctive terms" && table?.columns == [] && table?.rows == [] && table?.notes == [sentence],
                    "\(reason)")
        }
        // No distinctive reading at all prints one table; no terms prints none.
        #expect(cloud().tables().count == 1)
        #expect(CollectionWordCloud(png: F.cloudPNG, pixelWidth: 4, pixelHeight: 1, distinctive: ranked).tables().isEmpty)
    }
}

// MARK: - L88: the Word package's tables name a width and a grid

/// The Word package's tables, as the schema asks and Pages needs (L88; #2135, R9b's B3): each `<w:tbl>` names its width
/// in its properties (`w:tblW`) and follows them with its grid (`w:tblGrid`), a `w:gridCol` of a positive width for
/// each column its rows span. The exporter wrote neither, and Pages, given no widths, drew each column at its
/// narrowest. Read over the everything collection's package, which holds a volume's own table twice (the telegram's two
/// columns, `tableToDocxXML`, in d7 and in its second edition's d7) and the word cloud's two (`cloudTablesXML`).
///
/// Version history:
///   1.0 — L88: initial implementation, shown first (decision 183)
///   1.1 — L88: the fix's values: the width Word's own, the grid each column's content fit, and Word's layout left to
///          it; and the scan reads the package's last table, which it left out where no table followed it
@Suite("L88: each table in the Word package names a width and a grid of its columns")
struct DocxTableGridTests {

    typealias F = CollectionRenderingFixtures

    /// A table of the package, as written.
    struct Table {
        /// The text of its `w:tblPr`.
        let properties: String
        /// The widths of its grid's columns, or `nil` where no `w:tblGrid` follows its properties.
        let gridWidths: [Int]?
        /// The columns its widest row spans: each cell's `w:gridSpan`, else one.
        let columns: Int
    }

    /// The tables in `package`, in order, each read without the tables nested in its cells.
    static func tables(in package: String) -> [Table] {
        var tables: [Table] = []
        var searchFrom = package.startIndex
        while let start = package.range(of: "<w:tbl>", range: searchFrom..<package.endIndex) {
            searchFrom = start.upperBound
            // Its end, past the tables nested in it.
            var depth = 1, cursor = start.upperBound, own = ""
            while depth > 0 {
                // The package's last table has no table after it: its close alone ends it.
                guard let close = package.range(of: "</w:tbl>", range: cursor..<package.endIndex) else { return tables }
                if let open = package.range(of: "<w:tbl>", range: cursor..<close.lowerBound) {
                    if depth == 1 { own += package[cursor..<open.lowerBound] }
                    depth += 1; cursor = open.upperBound
                } else {
                    if depth == 1 { own += package[cursor..<close.lowerBound] }
                    depth -= 1; cursor = close.upperBound
                }
            }
            guard let propertiesStart = own.range(of: "<w:tblPr>"),
                  let propertiesEnd = own.range(of: "</w:tblPr>") else { continue }
            let properties = String(own[propertiesStart.upperBound..<propertiesEnd.lowerBound])
            let rest = own[propertiesEnd.upperBound...].drop { $0.isWhitespace }
            var gridWidths: [Int]?
            if rest.hasPrefix("<w:tblGrid>"), let gridEnd = rest.range(of: "</w:tblGrid>") {
                gridWidths = rest[..<gridEnd.lowerBound].matches(of: /<w:gridCol w:w="(\d+)"\/>/)
                    .compactMap { Int($0.1) }
            }
            let columns = own.components(separatedBy: "<w:tr>").dropFirst().map { row in
                row.components(separatedBy: "<w:tc>").dropFirst().reduce(0) { sum, cell in
                    sum + (cell.firstMatch(of: /<w:gridSpan w:val="(\d+)"\/>/).flatMap { Int($0.1) } ?? 1)
                }
            }.max() ?? 0
            tables.append(Table(properties: properties, gridWidths: gridWidths, columns: columns))
        }
        return tables
    }

    /// The everything collection's Word package, as text: its parts are stored, not compressed.
    static func everythingPackage() async throws -> String {
        let (metadata, items, options) = try await F.everything()
        let data = DocxCollectionExporter(figureImages: F.FixedFigureImages())
            .documentData(metadata: metadata, items: items, options: options, wordCloud: F.cloud)
        return String(decoding: data, as: UTF8.self)
    }

    @Test("Each table names its width, and a grid follows its properties with a column for each column it spans")
    func everyTableHasAWidthAndAGrid() async throws {
        let tables = Self.tables(in: try await Self.everythingPackage())
        #expect(tables.map(\.columns).sorted() == [2, 2, 2, 5],
                "the tables' columns, \(tables.map(\.columns)), are not the telegram's 2, twice, and the cloud's")
        for (index, table) in tables.enumerated() {
            #expect(table.properties.contains("<w:tblW "), "table \(index + 1) names no width")
            let grid = try #require(table.gridWidths, "table \(index + 1) has no grid after its properties")
            #expect(grid.count == table.columns && grid.allSatisfy { $0 > 0 },
                    "table \(index + 1)'s grid is \(grid) for \(table.columns) columns")
        }
    }

    @Test("Each table's width is Word's own, auto, first in its properties, and its grid fits the text's width")
    func eachTableKeepsWordsWidth() async throws {
        let textWidth = DocxCollectionExporter.textWidthInTwips(paperSize: nil)
        #expect(textWidth == 9_360 && DocxCollectionExporter.textWidthInTwips(paperSize: .a4) == 9_026)
        for (index, table) in Self.tables(in: try await Self.everythingPackage()).enumerated() {
            #expect(table.properties.hasPrefix("<w:tblW w:w=\"0\" w:type=\"auto\"/><w:tblBorders>"),
                    "table \(index + 1)'s width is not Word's own, first in its properties")
            #expect((table.gridWidths?.reduce(0, +) ?? .max) <= textWidth, "table \(index + 1)'s grid passes the text")
        }
    }

    @Test("The grid sets each column for its longest text, from the floor to the ceiling, within the text's width")
    func theGridFitsEachColumnsText() {
        typealias D = DocxCollectionExporter
        // 10 and 11 characters at 120 twips each, with 216 of margins.
        #expect(D.tableWidthAndGridXML(columnLengths: [10, 11], textWidth: 9_360).grid
                == "<w:tblGrid><w:gridCol w:w=\"1416\"/><w:gridCol w:w=\"1536\"/></w:tblGrid>")
        // A column of one-digit numbers is set for the floor, 4 characters, and a paragraph for the ceiling, 40.
        #expect(D.tableWidthAndGridXML(columnLengths: [1, 400], textWidth: 9_360).grid
                == "<w:tblGrid><w:gridCol w:w=\"696\"/><w:gridCol w:w=\"5016\"/></w:tblGrid>")
        // Columns that would pass the text's width are scaled together to it.
        #expect(D.tableWidthAndGridXML(columnLengths: [40, 40, 40], textWidth: 9_360).grid
                == "<w:tblGrid><w:gridCol w:w=\"3120\"/><w:gridCol w:w=\"3120\"/><w:gridCol w:w=\"3120\"/></w:tblGrid>")
        #expect(D.tableWidthAndGridXML(columnLengths: [], textWidth: 9_360).grid == "<w:tblGrid/>")
        // A cell spanning columns counts for none of them, and a column only spanned counts nothing.
        let cell = { (text: String, span: Int) in TableCell(colSpan: span, children: [.plainText(text)]) }
        #expect(D.columnLengths(of: [[cell("ab", 1), cell("abcdef", 2)], [cell("x", 1), cell("yy", 1), cell("zzz", 1)]])
                == [2, 2, 3])
        #expect(D.columnLengths(of: [[cell("ab", 1), cell("abcdef", 2)]]) == [2, 0, 0])
    }

    @Test("Word lays the tables out as before: no table's layout is fixed, and no cell names a width")
    func wordsLayoutIsLeftToIt() async throws {
        let package = try await Self.everythingPackage()
        #expect(!package.contains("<w:tblLayout") && !package.contains("<w:tcW"))
    }
}

// MARK: - L94: a heading before a long table is kept with its first rows

/// A heading before a table several pages long is not kept with the whole table (L94; D6 of the owner's Mac sitting of
/// 2026-12-03, answer 150, "Keep with first rows"). The word cloud's *Distinctive terms*, a caption the exporter marked
/// `<w:keepNext/>` before a table several pages long, opened in Pages 16 alone at the top of a new page, and the table
/// began on the page after: Pages reads keep-with-next before a table as the whole table. A volume's own table, under
/// its printed caption, was written the same way.
///
/// Read over a collection whose word cloud lists 60 terms and 60 distinctive terms, and whose document prints a table
/// of 60 rows under its caption.
///
/// The fix: a table that may run past a page has its heading as its first row, a header row kept with the row after it,
/// which Pages 16 kept with the first rows and repeated on each page in L94's probes, and which Word keeps with the
/// next row; a short table keeps its heading paragraph, kept with it, as before.
///
/// Version history:
///   1.0 — L94: initial implementation, shown first (decision 183)
///   1.1 — L94: the fix's shape, the long table's rule and the short table's control
@Suite("L94: a heading before a long table in the Word package is not kept with the whole table")
struct DocxLongTableHeadingTests {

    typealias F = CollectionRenderingFixtures

    /// How many rows each long table holds, more than any page holds.
    static let rowCount = 60

    /// A telegram whose table, under its caption, holds a header row and ``rowCount`` rows.
    static var longTableXML: String {
        let rows = (1...rowCount).map { "<row><cell>Ship \($0)</cell><cell>Position \($0)</cell></row>" }
            .joined(separator: "\n        ")
        return """
        <div type="document" subtype="historical-document" n="7" xml:id="d7">
          <head>7. Telegram From the Embassy in France to the Department of State</head>
          <p>The ships sighted.</p>
          <table cols="2">
            <head>Ships sighted on October 22</head>
            <row role="label"><cell>Ship</cell><cell>Position</cell></row>
            \(rows)
          </table>
          <p>The quarantine holds.</p>
        </div>
        """
    }

    /// A word cloud that lists ``rowCount`` terms and as many distinctive terms.
    static var longCloud: CollectionWordCloud {
        CollectionWordCloud(
            png: F.cloudPNG, pixelWidth: 4, pixelHeight: 1,
            terms: (1...rowCount).map { .init(term: "term\($0)", count: 1_000 - $0) },
            counting: .init(documentCount: 1, termCount: 400, dictionaryForms: true),
            distinctive: .ranked(.init(
                rows: (1...rowCount).map { .init(term: "term\($0)", keyness: 900 - Double($0), fold: 4.5,
                                                 count: 1_000 - $0, corpusCount: 2_000) },
                overRepresentedCount: rowCount, minimumCount: 3, rankedAmongTopFrequent: false,
                candidateCount: 400, referenceCutoffCount: 20, comparedAsPrinted: false,
                countedOn: "2026-10-12")))
    }

    /// The collection's Word package, as text: its parts are stored, not compressed.
    static func package() async throws -> String {
        let model = try await ListShapeFixtures.renderModel(longTableXML)
        let metadata = CollectionExportMetadata(name: "Long tables", note: nil, exportDate: F.exportDate)
        let items: [CollectionExportItem] = [.document(CollectionExportDocument(
            documentId: "d7", volumeId: "frus1961-63v11", sortOrder: 0, title: "Telegram",
            bodyText: buildFlatText(from: model),
            citation: "Foreign Relations of the United States, 1961–1963, Volume XI, Document 7.",
            renderModel: model))]
        var options = CollectionExportOptions()
        options.includeWordCloud = true
        let data = DocxCollectionExporter().documentData(metadata: metadata, items: items, options: options,
                                                          wordCloud: longCloud)
        return String(decoding: data, as: UTF8.self)
    }

    /// A table of the package and the paragraph written just before it.
    struct TableAndHeading {
        /// The text of the paragraph before the table: its runs' text, joined.
        let headingText: String
        /// That paragraph's properties, `<w:pPr>…</w:pPr>`, or `""` where it has none.
        let headingProperties: String
        /// The table, `<w:tbl>` to `</w:tbl>`, the tables nested in its cells included.
        let table: String
        /// Its own rows, `<w:tr>` to `</w:tr>`, without those of the tables nested in its cells.
        let rows: [String]
    }

    /// Each table of `package` at the body's own level, with the paragraph written just before it.
    static func tables(in package: String) -> [TableAndHeading] {
        var found: [TableAndHeading] = []
        var searchFrom = package.startIndex
        while let start = package.range(of: "<w:tbl>", range: searchFrom..<package.endIndex) {
            var depth = 1, cursor = start.upperBound
            var rows: [String] = []
            while depth > 0, let close = package.range(of: "</w:tbl>", range: cursor..<package.endIndex) {
                let open = package.range(of: "<w:tbl>", range: cursor..<close.lowerBound)
                let segmentEnd = open?.lowerBound ?? close.lowerBound
                if depth == 1 {
                    // `<w:tr>` whole: `<w:tr` alone would split each row again at its `<w:trPr>`.
                    rows += package[cursor..<segmentEnd].components(separatedBy: "<w:tr>").dropFirst()
                        .map { "<w:tr>" + ($0.components(separatedBy: "</w:tr>").first ?? "") + "</w:tr>" }
                }
                if let open { depth += 1; cursor = open.upperBound } else { depth -= 1; cursor = close.upperBound }
            }
            let before = package[package.startIndex..<start.lowerBound]
            let paragraphStart = [before.range(of: "<w:p>", options: .backwards),
                                  before.range(of: "<w:p ", options: .backwards)]
                .compactMap { $0?.lowerBound }.max() ?? before.startIndex
            let paragraph = String(before[paragraphStart...])
            let properties = paragraph.range(of: "<w:pPr>").flatMap { open in
                paragraph.range(of: "</w:pPr>").map { String(paragraph[open.lowerBound..<$0.upperBound]) }
            } ?? ""
            let text = paragraph.matches(of: /<w:t(?: [^>]*)?>([^<]*)<\/w:t>/).map { String($0.1) }.joined()
            found.append(TableAndHeading(headingText: text, headingProperties: properties,
                                         table: String(package[start.lowerBound..<cursor]), rows: rows))
            searchFrom = cursor
        }
        return found
    }

    /// The three tables' headings: the paragraph before each on the code before L94, its first row since.
    static let headings = ["Distinctive terms", "Ships sighted on October 22", "Terms in the word cloud"]

    /// The text of a row's cells, joined.
    static func text(of row: String) -> String {
        row.matches(of: /<w:t(?: [^>]*)?>([^<]*)<\/w:t>/).map { String($0.1) }.joined()
    }

    @Test("No heading before a table of 60 rows is kept with the next block, which Pages reads as the whole table")
    func noKeepNextBeforeALongTable() async throws {
        let tables = Self.tables(in: try await Self.package())
        #expect(tables.count == 3, "the package's tables are not the volume's own and the cloud's two")
        for table in tables {
            #expect(table.rows.count > Self.rowCount, "a table holds \(table.rows.count) rows")
            #expect(!table.headingProperties.contains("<w:keepNext/>"),
                    "“\(table.headingText)” is kept with the whole table: \(table.headingProperties)")
        }
    }

    @Test("Each long table's heading is its first row, a header row kept with the rows after it, across every column")
    func theHeadingIsTheFirstRow() async throws {
        let tables = Self.tables(in: try await Self.package())
        #expect(tables.compactMap { $0.rows.first.map(Self.text(of:)) }.sorted() == Self.headings,
                "each long table's first row is not its heading")
        for table in tables {
            let heading = try #require(table.rows.first)
            let name = Self.text(of: heading)
            #expect(!Self.headings.contains(table.headingText), "“\(name)” is printed before its table as well")
            #expect(heading.hasPrefix("<w:tr><w:trPr><w:cantSplit/><w:tblHeader/></w:trPr><w:tc><w:tcPr>"),
                    "“\(name)” is not a header row that keeps together: \(heading.prefix(120))")
            #expect(heading.contains("<w:tcBorders><w:top w:val=\"nil\"/><w:left w:val=\"nil\"/><w:right w:val=\"nil\"/></w:tcBorders>"),
                    "“\(name)” is ruled as a cell, not drawn as a heading over the table")
            #expect(heading.contains("<w:keepNext/>") && heading.contains("<w:i/>"),
                    "“\(name)” is not kept with the next row, in italics")
            let columns = table.table.firstMatch(of: /<w:tblGrid>(.*?)<\/w:tblGrid>/)
                .map { $0.1.components(separatedBy: "<w:gridCol ").count - 1 } ?? 0
            #expect(heading.contains("<w:gridSpan w:val=\"\(columns)\"/>"), "“\(name)” does not span its \(columns) columns")
            #expect(heading.components(separatedBy: "<w:tc>").count - 1 == 1, "“\(name)” is more than one cell")
        }
        // The cloud's column headers repeat under the heading, kept with the first term; the volume's table has none.
        for table in tables where table.table.contains("<w:tblCaption ") {
            let header = try #require(table.rows.dropFirst().first)
            #expect(header.hasPrefix("<w:tr><w:trPr><w:tblHeader/></w:trPr>"), "the column headers do not repeat")
            #expect(header.components(separatedBy: "<w:keepNext/>").count - 1 == header.components(separatedBy: "<w:tc>").count - 1,
                    "the column headers are not kept with the first row under them")
        }
    }

    @Test("A table is long where its rows' lines, at its columns' widths in the grid, pass a page's worth")
    func whatIsLong() {
        typealias D = DocxCollectionExporter
        #expect(D.longTableLines == 20)
        // A row is as many lines as its fullest cell needs at its column's width: 1,416 twips hold 10 characters.
        #expect(D.estimatedLines(ofRows: [[(length: 10, span: 1), (length: 3, span: 1)]], gridWidths: [1_416, 696]) == 1)
        #expect(D.estimatedLines(ofRows: [[(length: 25, span: 1), (length: 3, span: 1)]], gridWidths: [1_416, 696]) == 3)
        // A cell across two columns has both widths, and an empty cell still takes its row's one line.
        #expect(D.estimatedLines(ofRows: [[(length: 15, span: 2)], [(length: 0, span: 1)]], gridWidths: [1_416, 696]) == 2)
        // Twenty one-line rows are kept whole with their heading; twenty-one are not.
        let row = [(length: 6, span: 1)]
        #expect(D.estimatedLines(ofRows: Array(repeating: row, count: 20), gridWidths: [1_416]) == 20)
        #expect(D.estimatedLines(ofRows: Array(repeating: row, count: 21), gridWidths: [1_416]) > D.longTableLines)
    }

    @Test("A short table keeps its heading as the paragraph before it, kept with it, as before L94")
    func aShortTableKeepsItsHeadingParagraph() async throws {
        let model = try await ListShapeFixtures.renderModel("""
            <div type="document" subtype="historical-document" n="7" xml:id="d7">
              <head>7. Telegram</head>
              <table cols="2"><head>Ships sighted</head><row><cell>Ship</cell><cell>Position</cell></row>
                <row><cell>Alpha</cell><cell>North of the line</cell></row></table>
            </div>
            """)
        let metadata = CollectionExportMetadata(name: "Short table", note: nil, exportDate: F.exportDate)
        let items: [CollectionExportItem] = [.document(CollectionExportDocument(
            documentId: "d7", volumeId: "frus1961-63v11", sortOrder: 0, title: "Telegram",
            bodyText: buildFlatText(from: model), renderModel: model))]
        let package = String(decoding: DocxCollectionExporter().documentData(metadata: metadata, items: items,
                                                                              options: CollectionExportOptions()),
                             as: UTF8.self)
        let table = try #require(Self.tables(in: package).first)
        #expect(table.headingText == "Ships sighted" && table.headingProperties.contains("<w:keepNext/>"))
        #expect(!table.table.contains("<w:tblHeader/>") && table.rows.count == 2)
    }
}
