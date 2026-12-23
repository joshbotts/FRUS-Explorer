// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
@testable import SourceNoteKit

/// Which notes are only a mark of the book's own, by their words: the rule the index and the page share for the volumes
/// after 1906 (`SourceNoteParser.isPrintedMark(_:)`).
///
/// The first three lists hold every wording the catalogue's volumes print (corpus `e971439bc`): the rule takes 1,930 of
/// their 267,249 source-tagged notes, in these 178 wordings.
@Suite("Which notes are only a mark of the book's own")
struct PrintedMarkTests {

    @Test("A note is handed on where its volume has source notes and it isn't a mark, or where its volume isn't known")
    func theNoteHandedOn() {
        #expect(SourceNoteParser.sourceNote("Appendix “A”", inVolume: "frus1948v02") == nil)
        #expect(SourceNoteParser.sourceNote("886A.2553/4–1654", inVolume: "frus1952-54v09p1") == "886A.2553/4–1654")
        #expect(SourceNoteParser.sourceNote("[Translation.]", inVolume: "frus1865p4") == nil)
        #expect(SourceNoteParser.sourceNote("File No. 14867/7.", inVolume: "frus1909") == "File No. 14867/7.")
        #expect(SourceNoteParser.sourceNote("File No. 14867/7.", inVolume: nil) == "File No. 14867/7.")
        #expect(SourceNoteParser.sourceNote(nil, inVolume: "frus1909") == nil)
    }

    /// The marks at the head of an enclosure, an attachment or an extract: 1,923 notes, 172 wordings.
    static let marks = [
        "Annex", "[Annex]", "(Annex 1)", "Annex 1", "[Annex 1]", "[Annex 1—Tab A]", "Annex 2", "[Annex 2]",
        "[Annex 2—Tab D]", "[Annex 2—Tab II]", "[Annex 3]", "Annex 4", "[Annex 4]", "Annex 6", "Annex A",
        "[Annex A]", "Annex B", "[Annex B]", "Annex C", "[Annex C]", "Annex D", "[Annex D]", "Annex E",
        "[Annex] “E”", "Annex I", "Annex II", "Annex III", "Annex No. 1", "[Annex—Tab A]", "[Annex—Tab I]",
        "APPENDIX", "Appendix", "[Appendix]", "Appendix 1", "Appendix 2", "[Appendix 2]", "Appendix A",
        "Appendix “A”", "Appendix B", "Appendix “B”", "Appendix C", "Appendix “C”", "Appendix D", "Appendix E",
        "Appendix F", "Appendix G", "[Appendix G]", "Appendix I", "Appendix II", "Appendix III",
        "Appendix to Enclosure “B”", "Attachment", "Attachment:", "[Attachment]", "Attachment 1", "[Attachment 1]",
        "[Attachment 1—Draft]", "Attachment 2", "[Attachment 2]", "[Attachment 2—Translation]", "[Attachment 3]",
        "[Attachment 4]", "[Attachment 5]", "[Attachment 6]", "[Attachment 7]", "[Attachment 8]", "Attachment A",
        "[Attachment A]", "[Attachment] “A”", "[Attachment] Annex A", "Attachment B", "[Attachment B]",
        "[Attachment] “B”", "[Attachment C]", "[Attachment] “C”", "Attachment D", "[Attachment] “D”",
        "[Attachment] “E”", "[Attachment—Extract]", "[Attachment I]", "[Attachment II]", "[Attachment l]",
        "[Attachment—Tab B]", "[Attachments]", "(Enclosure)", "Enclosure", "Enclosure:", "[Enclosure]",
        "Enclosure 1", "[Enclosure 1]", "[Enclosure 1—Document 1]", "Enclosure 2", "[Enclosure 2]",
        "[Enclosure 2—Document 2]", "Enclosure 3", "[Enclosure 3]", "[Enclosure 3—Document 3]", "[Enclosure 4]",
        "[Enclosure 4—Document 4]", "[Enclosure 5—Document 5]", "[Enclosure 6—Document 6]", "Enclosure A",
        "Enclosure “A”", "[Enclosure a]", "Enclosure B", "Enclosure “B”", "[Enclosure b]", "Enclosure C",
        "[Enclosure c]", "Enclosure D", "[Enclosure—Extracts]", "[Enclosure I]", "[Enclosure II]",
        "[Enclosure—Memorandum]", "Enclosure No. 4", "[Enclosure—Telegram]", "[Enclosure-Translation]",
        "[Enclosure—Translation]", "Exhibit 1", "Exhibit 2", "Exhibit “A”", "Exhibit “B”", "Exhibit “D”", "Extract",
        "[Extract]", "[Extracts]", "Inclosure I", "[Inclosure.—Memorandum.—Translation.]", "[Part A]",
        "[Postscript]", "Section V — Annex A", "Section VI—Annex A", "Section VI—Annex B", "Section VII—Annex A",
        "Section VII—Annex B", "[Sub enclosure]", "[Subattachment]", "[Subenclosure]", "[Subenclosure 1]",
        "[Subenclosure 2]", "[Subenclosure—Memorandum—Translation]", "[Subenclosure—Translation]", "Tab 1",
        "[Tab 1]", "[Tab 2]", "Tab 3", "[Tab 3]", "[Tab 4]", "[Tab 5]", "[Tab 6]", "[Tab 7]", "[Tab 8]", "Tab A",
        "Tab “A”", "[TAB A]", "[Tab A]", "Tab B", "Tab “B”", "[Tab B]", "Tab C", "[Tab C]", "Tab D", "[Tab D]",
        "[Tab E]", "[Tab G]", "Tab I", "[Tab II]", "(Telegram—Paraphrase)", "(Translation)", "Translation",
        "[Translation]", "[Unnumbered]",
    ]

    /// A despatch's number, printed above it: 4 notes.
    static let despatchNumbers = ["No. 1315.]", "No. 1364", "No. 2285"]

    /// What `frus1977-80v04` prints in place of three attachments that are withheld.
    static let withheldAttachments = [
        "[Secret. 8 pages not declassified]", "[Top Secret. 13 pages not declassified]",
        "[Top Secret. 2 pages not declassified]",
    ]

    @Test("A mark is only a mark, in each wording the volumes print", arguments: marks)
    func marksAreMarks(words: String) {
        #expect(SourceNoteParser.isPrintedMark(words))
    }

    @Test("A despatch's number is only a mark", arguments: despatchNumbers)
    func despatchNumbersAreMarks(words: String) {
        #expect(SourceNoteParser.isPrintedMark(words))
    }

    @Test("A notice for a withheld attachment that names no source is only a mark", arguments: withheldAttachments)
    func withheldAttachmentsAreMarks(words: String) {
        #expect(SourceNoteParser.isPrintedMark(words))
    }

    /// Notes as the volumes print them, each with a word or a number that no mark holds.
    @Test("A note that names a source, or says there is none to name, is no mark", arguments: [
        // A withheld document's own source note
        "[Source: Central Intelligence Agency, History Staff Files, CSHP 208. Secret. 8 pages not declassified.]",
        "[Source: Department of State, Central Files, 375.75611/3–662. Secret; Niact. 2 pages of source text not declassified.]",
        "[Text not declassified. Secret. 1 p. Kennedy Library, National Security Files, Countries Series, Chile, November–December 1962.]",
        "[Text not declassified. Secret. 2 pp. DOS, CF, POL 12 CHILE.]",
        // A document not yet released, and one whose number the editors didn't find
        "[This document will be published once its chapter has been cleared for publication. For more information, see About the Digital Edition.]",
        "(No file number found.)",
        // Files and papers whose names hold a mark's word, and one that is a number
        "Roosevelt Papers: Telegram (paraphrase)", "Roosevelt Papers: Telegram", "File No. 1166.", "CF–28",
        "Treaty Series No. 64", "Annex 2953b", "No. 77. General Instruction Consular.",
        "Extract of McCone’s February 8 conversation with President Kennedy passed for information and necessary action. Top Secret; Eyes Only. 1 p. CIA Files, Job 80B01285A, Mtgs w/President, 12/1/61–6/30/62.",
        // Numbered footnotes that give only a classification
        "Secret.", "Personal and Confidential.",
        // No words
        "", "[]",
    ])
    func sourcesAreNotMarks(words: String) {
        #expect(!SourceNoteParser.isPrintedMark(words))
    }

    /// `frus1955-57v15` d105 prints "[Attachment]" with a footnote, "Top Secret; Alpha.", inside the same note. The mark
    /// is judged without it, so a caller that passes the two as one string would call it a source.
    @Test("A footnote inside a mark is not part of its words")
    func aFootnoteInsideIsNotItsWords() {
        #expect(SourceNoteParser.isPrintedMark("[Attachment]"))
        #expect(!SourceNoteParser.isPrintedMark("[Attachment] Top Secret; Alpha."))
    }

    @Test("Capitals, spaces and line breaks don't change a mark")
    func caseAndSpacesDontMatter() {
        #expect(SourceNoteParser.isPrintedMark("  [ENCLOSURE\n—  Translation]  "))
    }
}
