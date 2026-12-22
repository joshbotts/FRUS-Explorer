// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
@testable import SourceNoteKit

/// A lot whose number is called one, "Lot No. 58 F 10" or "Lot File No. 122" (the owner's answer 797, 2026-12-22). Until index
/// version 81 the "No." hid the lot: four documents stored no source at all, and ten notes of the National Archives stored no lot.
/// Every note and footnote here is a volume's own.
@Suite("A lot given as a number")
struct NumberedLotTests {

    @Test("A note that gives its lot as a number is filed by that lot", arguments: [
        ("frus1944v02 d242", "Lot File No. 122, Box 50, CLAC, Documents 1–15", "122", "RG-59"),
        ("frus1945v01 d77", "RSC Lot No. 122 (Rev): SC–79", "122", "RG-59"),
        ("frus1945v07 d110", "Nanking Embassy Files, Lot No. F–73: Telegram", "F73", "RG-84"),
        ("frus1950v02 d361", "Buenos Aires Post File 510.1, 1950–52, Lot No. 58 F 10", "58F10", "RG-84"),
        ("frus1948v09 d115", "Policy Planning Staff Files: Lot No. 64–D–563: PPS Papers", "64D563", "RG-59"),
    ])
    func documents(_ document: String, _ note: String, _ lot: String, _ group: String) {
        guard case .lotFile(let recordGroup, let number, _) = SourceNoteParser().parse(note) else {
            Issue.record("\(document) is read as \(SourceNoteParser().parse(note))")
            return
        }
        #expect(SourceNoteParser.lotFileNorm(number) == lot, "\(document)")
        #expect(recordGroup == group, "\(document)")
    }

    @Test("The box beside such a lot is kept")
    func box() {
        #expect(SourceNoteParser().parse("Lot File No. 122, Box 50, CLAC, Documents 1–15")
                == .lotFile(recordGroup: "RG-59", lotNumber: "122", fileIdentifier: "Box 50"))
    }

    @Test("A note of the National Archives has its lot, with its box and its record group as they were")
    func nationalArchives() {
        // frus1945-50Intel d153, one of ten.
        #expect(SourceNoteParser().parse("""
            Source: National Archives and Records Administration, RG 353, Records of Interdepartmental and Intradepartmental \
            Committees—State Department, Lot File No. 122, Box 94. Restricted. Transmitted by a covering note.
            """) == .naraCollection(recordGroup: "353", series: nil, lotFile: "122", box: "94"))
    }

    @Test("A footnote that gives a lot as a number cites it", arguments: [
        ("frus1944v02 d243", "In a memorandum of November 14, CCAC advised of its, concurrence in the procedure outlined in the memorandum "
            + "of October 26 (CLAC 8/3, November 15, Lot File No. 122, Box 50, CLAC Docs. 1–15).", "122"),
        ("frus1950v01 d239", "A master file of TAC minutes and documents for the years 1934–1953 is found in Department of State Lot File "
            + "No. 59D599.", "59D599"),
    ])
    func footnotes(_ document: String, _ text: String, _ lot: String) {
        var scanner = FootnoteCitationScanner()
        scanner.beginDocument(sourceNote: nil)
        let lots = scanner.scan(note: text).compactMap { citation -> String? in
            guard case .lotFile(_, let number, _) = citation.parsed else { return nil }
            return SourceNoteParser.lotFileNorm(number)
        }
        #expect(lots == [lot], "\(document)")
    }

    @Test("A word after “Lot” is no lot", arguments: [
        // frus1917-72PubDipv06 d93 and frus1917-72PubDipv07 d38
        "“We have been concerned that a lot of basic agency material does not reflect even what",
        "“I believe a bit of deft prodding by the President would help a lot in these areas.”",
        // Made by hand: the word "No." with no number after it.
        "The Lot No. and the box are given in the list.", "Lot Files Nos. and titles",
    ])
    func words(_ text: String) {
        #expect(SourceNoteParser.firstLotReference(in: text) == nil)
        #expect(FootnoteCitationScanner.lotCitations(inClause: text).isEmpty)
    }
}
