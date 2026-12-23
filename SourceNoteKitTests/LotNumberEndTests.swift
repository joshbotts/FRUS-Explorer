// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
@testable import SourceNoteKit

// MARK: - LotNumberEndTests

/// A lot's number ends where its own form ends (the owner's answer 797, part 2, index version 81).
///
/// Some notes print the lot's title, a folder's or an office's initials after the number with no comma between. The key
/// that joins a document to its lot took those words in, so "Lot 64D563 Files of the Policy Planning Staff" was a lot of
/// its own, with one document, beside lot 64 D 563 with 248.
///
/// Every note below is copied from its volume. One marked "cut" ends before its remarks.
///
/// Version history:
///   1.0 — 2026-12-22 (L171, the owner's answer 797)
///   1.1 — 2026-12-23 (row L175): how a key reads on a screen
@Suite("A lot's number ends where its form ends")
struct LotNumberEndTests {

    /// The key of the lot a source note cites, as the index stores it.
    private func key(_ note: String) -> String? {
        switch SourceNoteParser().parse(note) {
        case .lotFile(_, let lot, _), .naraCollection(_, _, let lot?, _): return SourceNoteParser.lotFileNorm(lot)
        default:
            Issue.record("This note names no lot: \(note)")
            return nil
        }
    }

    @Test("The words after a lot's number are no part of it", arguments: [
        // frus1951v06p1 d192, cut: the lot’s title
        ("SEAC Files: Lot 53D255 Files of the Southeast Asia Aid Policy Committee, 1950–1951.", "53D255"),
        // frus1950v05 d457, cut: the lot again
        ("ON Files: Lot 60 D 641 Lot 60 D 641 is a collection of memoranda of the Press Conferences of the Secretary of State (1935–1955)", "60D641"),
        // frus1955-57v15 d159: a folder, after a semicolon
        ("Source: Department of State, NEA Files: Lot 59 D 518; Alpha— Anderson Talks w/ BG & Nasser. Outgoing Telegrams, Jan.–March 1956. Secret.", "59D518"),
        // frus1945v04 d735: a box, and the dash before the letter
        ("Paris Embassy Files: Lot 55–F139 Box 2, File 631", "55F139"),
        // frus1948v03 d288: a file’s number
        ("London Embassy Files: Lot 59 F59 File 850 Marshall Plan: Telegram", "59F59"),
        // frus1949v04 d408: a file’s number that begins with a digit, which would run on as 55F1243
        ("Madrid Embassy Files: Lot 55F124 312 SC /350 SC Spain: Circular airgram", "55F124"),
        // frus1961-63v23 d450: a folder’s number after a slash
        ("Source: Department of State, FE / SEA /Thai Files: Lot 66 D 298/19.1 US Visits to Thailand, January to July 1962. Secret. 6 pages of source text not declassified.", "66D298"),
        // frus1961-63v02 d237, cut: an accession’s letter
        ("Source: Washington National Records Center, RG 330, OSD Files: Lot 66 A 3542 Vietnam 1962, 000.1-091. Also sent to the Deputy Secretary of Defense.", "66A3542"),
        // frus1948v01p1 d206: a plain number, before the word “Lots”
        ("UNA Files: Lot 428 Lots 428 and 55D323, files of the Office of United Nations Affairs, Department of State.", "428"),
    ])
    func wordsAfterTheNumber(note: String, lot: String) {
        #expect(key(note) == lot)
    }

    @Test("The words before a lot's number are no part of it", arguments: [
        // frus1969-76v33 d173, cut
        ("Source: Department of State, RG 59, Files of Secretary of State Vance, 1977–1980, Lot File 84D241, Vance NODIS Memcons, 1977.", "84D241"),
        // frus1969-76v36 d205
        ("Source: National Archives, RG 59, S/S – NSC Files: Lot Files 80 D 212, NSSM s etc., 1/1/69–1/1/80. Secret. Drafted by Ruser.", "80D212"),
        // frus1981-88v04 d267, cut
        ("Source: Department of State, S/S, Lot Lot 92D52: Executive Secretariat, S/S, Executive Secretariat Sensitive and Super Sensitive Documents, 1984–1989, August 16–31, 1984. Secret; Sensitive.", "92D52"),
        // frus1948v09 d115: “No.” was read as the number
        ("Policy Planning Staff Files: Lot No. 64–D–563: PPS Papers", "64D563"),
    ])
    func wordsBeforeTheNumber(note: String, lot: String) {
        #expect(key(note) == lot)
    }

    /// A volume's list of sources gives its lots by the shared grammar, which took an office's first initial for the lot's own
    /// letter, so neither row met the documents that cite its lot.
    @Test("An office's initials after the number are no part of it", arguments: [
        // frus1969-76ve01’s list
        ("L/OES Files: Lot 75 D 88 L/OES Subject, Country, and Chronological files", "75D88"),
        // frus1969-76v19p2’s list
        ("S/S Files: Lot 80D212 S/S-I Files: National Security Study Memoranda (NSSMs) and related papers", "80D212"),
    ])
    func initialsAfterTheNumber(entry: String, lot: String) throws {
        #expect(SourceNoteParser.lotFileNorm(try #require(SourceNoteParser.firstLotReference(in: entry)).lotNumber) == lot)
    }

    /// The other forms the corpus prints, each as a document or a list has it: a letter that is the lot's own, a number that
    /// begins with a letter, a plain number, and the volumes' misprints, which stay as they are printed.
    @Test("Every other form keeps its key", arguments: [
        ("61 D 282A", "61D282A"), ("54 D 361 E", "54D361E"), ("57 D 2 S", "57D2S"), ("2015D608", "2015D608"), ("892 D 126", "892D126"),
        ("M–88", "M88"), ("M–88: Box 2063", "M88"), ("F–96", "F96"), ("W–1444", "W1444"), ("52–26", "5226"), ("122", "122"),
        ("6D379", "6D379"), ("6s D 366", "6SD366"), ("64 D", "64D"), ("84–83–0001", "84830001"), ("o4 D 199", "O4D199"), ("5SF7", "5SF7"),
    ])
    func otherForms(lot: String, key: String) {
        #expect(SourceNoteParser.lotFileNorm(lot) == key)
    }

    /// A screen shows a lot as FRUS prints it and not by its key (row L175, the owner's answer 807).
    @Test("A key reads as FRUS prints the lot, and one of another form as it is", arguments: [
        ("66D95", "66 D 95"), ("54F40", "54 F 40"), ("892D126", "892 D 126"), ("6D379", "6 D 379"), ("2015D608", "2015 D 608"),
        ("54D361E", "54 D 361E"), ("61D282A", "61 D 282A"),
        ("122", "122"), ("M88", "M88"), ("F132", "F132"), ("W1444", "W1444"), ("6SD366", "6SD366"), ("64D", "64D"), ("O4D199", "O4D199"), ("", ""),
    ])
    func printedForm(key: String, lot: String) {
        #expect(SourceNoteParser.printedLotNumber(ofKey: key) == lot)
        // It is the same lot either way.
        #expect(key.isEmpty || SourceNoteParser.lotFileNorm(lot) == key)
    }
}
