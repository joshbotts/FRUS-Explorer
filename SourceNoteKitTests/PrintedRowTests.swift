// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
@testable import SourceNoteKit

/// The spaces in a row of a volume's list of sources (the owner's answer 797, 2026-12-22): `CollectionKeying.rowEdge(of:)` and
/// `CollectionKeying.printedRow(_:)`, the one rule of the three readers. Each reader has a test of its own on whole rows:
/// `SourcesRowsAsPrintedTests` for the app's, and `RowsAsPrintedTests` in both generators' suites.
///
/// Every piece of encoding here is a volume's own, with the attributes left out.
@Suite("The spaces in a row of a volume's list of sources")
struct PrintedRowTests {

    /// A piece of a volume's file, and how its page prints it.
    struct Piece: Sendable, CustomTestStringConvertible {
        let volume: String, encoded: String, printed: String
        var testDescription: String { "\(volume): \(printed)" }
    }

    /// The row that a reader makes of `encoded`: its characters, with what each tag leaves.
    private static func row(_ encoded: String) -> String {
        var text = "", rest = encoded[...]
        while let open = rest.firstIndex(of: "<"), let close = rest[open...].firstIndex(of: ">") {
            let tag = rest[rest.index(after: open)..<close].drop { $0 == "/" }
            text += rest[..<open] + CollectionKeying.rowEdge(of: String(tag.prefix { $0.isLetter }))
            rest = rest[rest.index(after: close)...]
        }
        return CollectionKeying.printedRow(text + rest)
    }

    @Test("A space stays between two words", arguments: [
        Piece(volume: "frus1955-57v12", encoded: "<gloss>INR</gloss>–<gloss>NIE</gloss>Files", printed: "INR–NIE Files"),
        // A capital alone is a word where another capital follows it.
        Piece(volume: "frus1961-63v03", encoded: "<gloss>POL</gloss><gloss>S</gloss> VIET, containing background material",
              printed: "POL S VIET, containing background material"),
    ])
    func betweenTwoWords(_ piece: Piece) {
        #expect(Self.row(piece.encoded) == piece.printed)
    }

    @Test("A space stays between a word and an opening parenthesis")
    func beforeAParenthesis() {
        // frus1964-68v31
        #expect(Self.row("<gloss>AID</gloss>(<gloss>AFP</gloss>): economic assistance") == "AID (AFP): economic assistance")
    }

    @Test("A space stays between a stop, or a closing parenthesis, and a word", arguments: [
        Piece(volume: "frus1961-63v01", encoded: "OASD/<gloss>ISA</gloss> Files:<gloss>FRC</gloss> 64 A 2382",
              printed: "OASD/ISA Files: FRC 64 A 2382"),
        Piece(volume: "frus1969-76v39", encoded: "<gloss>TOHAK</gloss>/<gloss>HAKTO</gloss>;<gloss>HAK</gloss> Trip, Bonn",
              printed: "TOHAK/HAKTO; HAK Trip, Bonn"),
        Piece(volume: "frus1964-68v15", encoded: "<persName>John McCone</persName>,<gloss>CIA</gloss> intelligence reports",
              printed: "John McCone, CIA intelligence reports"),
        Piece(volume: "frus1961-63v08", encoded: "<persName>Taylor, Maxwell D.</persName><hi>Swords and Plowshares: A Memoir</hi>",
              printed: "Taylor, Maxwell D. Swords and Plowshares: A Memoir"),
        Piece(volume: "frus1969-76v29", encoded: "<gloss>AID</gloss> 15 (<gloss>US</gloss>)<gloss>POL</gloss>, aid to Turkey",
              printed: "AID 15 (US) POL, aid to Turkey"),
    ])
    func afterAStop(_ piece: Piece) {
        #expect(Self.row(piece.encoded) == piece.printed)
    }

    @Test("Anywhere else a tag inside a line adds nothing", arguments: [
        Piece(volume: "frus1969-76ve01", encoded: "<gloss>INR</gloss>/GGI Files: Lot 00 D 221", printed: "INR/GGI Files: Lot 00 D 221"),
        Piece(volume: "frus1961-63v08", encoded: "<gloss>S</gloss>/<gloss>S</gloss> Files: Lot 66 D 147", printed: "S/S Files: Lot 66 D 147"),
        Piece(volume: "frus1969-76ve01", encoded: "<gloss>INCO</gloss>–DRUGS TUR: general policy", printed: "INCO–DRUGS TUR: general policy"),
        // Neither a plural's "s" nor a possessive's is a word.
        Piece(volume: "frus1969-76ve13", encoded: "National Security Decision Memoranda (<gloss>NSDM</gloss>s), 1969–1977",
              printed: "National Security Decision Memoranda (NSDMs), 1969–1977"),
        Piece(volume: "frus1950-55Intel", encoded: "<persName>Eisenhower</persName>’s personal assistant <persName>Ann Whitman</persName>",
              printed: "Eisenhower’s personal assistant Ann Whitman"),
        // A page ends inside a word.
        Piece(volume: "frus1951-54Iran", encoded: "generally episodic in char<pb/>acter.", printed: "generally episodic in character."),
    ])
    func nothingElsewhere(_ piece: Piece) {
        #expect(Self.row(piece.encoded) == piece.printed)
    }

    @Test("A possessive with the letter-like apostrophe isn't a word")
    func modifierApostrophe() {
        // frus1961-63v10. U+02BC is a letter to Unicode.
        #expect(Self.row("<persName>McCone</persName>\u{02BC}s memoranda of conversation") == "McCone\u{02BC}s memoranda of conversation")
    }

    @Test("A tag that begins a line, or a footnote, is a space", arguments: [
        Piece(volume: "frus1969-76ve01", encoded: "Lot 00 D 221<lb/>Office of the Geographer", printed: "Lot 00 D 221 Office of the Geographer"),
        Piece(volume: "frus1969-76ve07", encoded: "Lot 72 D 70<p>Pakistan political files</p>", printed: "Lot 72 D 70 Pakistan political files"),
        Piece(volume: "frus1964-68v06", encoded: "deception for military operations.”<note>NSC 10/2, June 18, 1948</note>",
              printed: "deception for military operations.” NSC 10/2, June 18, 1948"),
    ])
    func atALine(_ piece: Piece) {
        #expect(Self.row(piece.encoded) == piece.printed)
    }

    @Test("White space in the file is one space, with a tag beside it or not")
    func whiteSpaceInTheFile() {
        #expect(Self.row("\n   <gloss>CFM</gloss>\n      Files,<hi> Lot</hi>  M 88 ") == "CFM Files, Lot M 88")
        #expect(Self.row(" <hi> </hi> ").isEmpty)
        #expect(Self.row("").isEmpty)
    }

    // MARK: - Names from documents' notes

    @Test("A name from a document's note loses a space that a tag left", arguments: [
        ("DDO –IMS Files", "DDO–IMS Files"),                                            // frus1951-54Iran d14
        ("NSAM s", "NSAMs"),                                                            // frus1964-68v24
        ("Memos to the President— McGeorge Bundy", "Memos to the President—McGeorge Bundy"),
        ("NSC Institutional (H -Files)", "NSC Institutional (H-Files)"),
        // As printed: a dash with a space on each side, a capital S, an initial.
        ("Kissinger – Scowcroft West Wing Office Files", "Kissinger – Scowcroft West Wing Office Files"),
        ("POL CAMB–VIET S", "POL CAMB–VIET S"),
        ("Papers of Charles S. Murphy", "Papers of Charles S. Murphy"),
        ("National Security File", "National Security File"),
    ])
    func namesFromNotes(_ given: String, _ printed: String) {
        #expect(CollectionKeying.withoutTagSpaces(given) == printed)
    }

    @Test("Two names are typed alike where only their spaces, their quotation marks, or the kind of a dash or an apostrophe differ")
    func typedAlike() {
        func alike(_ one: String, _ other: String) -> Bool { CollectionKeying.typing(of: one) == CollectionKeying.typing(of: other) }
        #expect(alike("INR – NIE Files", "INR-NIE files"))
        #expect(alike("Central Files 1964–66", "Central Files 1964-66"))
        #expect(alike("President\u{2019}s Office Files", "President\u{02BC}s Office Files"))
        #expect(alike("Project “Clean Up” Records", "Project Clean Up Records"))
        // Another file, another word, and a mark that a citation goes on from.
        #expect(!alike("National Security File", "National Security Files"))
        #expect(!alike("C. D. Jackson Papers", "C. D. Jackson Records"))
        #expect(!alike("Central Files 1964–66", "Central Files 1967–69"))
        #expect(!alike("Presidential Correspondence:", "Presidential Correspondence"))
    }

    /// A stored key is read again by whatever checks a list against the rules (`CollectionAuthorityStoreTests`), and the rule for
    /// a parted plural reads capitals, which a key has none of: it took the initial of "harry s. truman" for a plural.
    @Test("A key read again is the same key", arguments: [
        "Papers of Harry S. Truman as President", "Charles S. Murphy Files", "E VIET S", "ODDI Registry of NIE s and SNIE s",
        "J. C. S. Files", "DCI ( McCone ) Files", "Central Files1970-73",
    ])
    func aKeyIsAFixedPoint(_ name: String) {
        let key = CollectionKeying.segmentNorm(name)
        #expect(CollectionKeying.segmentNorm(key) == key)
    }

    @Test("A plural that a tag has parted from its word is the same name")
    func partedPlural() {
        #expect(CollectionKeying.segmentNorm("ODDI Registry of NIE s and SNIE s") == CollectionKeying.segmentNorm("ODDI Registry of NIEs and SNIEs"))
        // South Vietnam's file is not Vietnam's.
        #expect(CollectionKeying.segmentNorm("POL CAMB–VIET S") == "pol camb-viet s")
        #expect(CollectionKeying.segmentNorm("POL CAMB–VIET S") != CollectionKeying.segmentNorm("POL CAMB–VIET"))
    }
}
