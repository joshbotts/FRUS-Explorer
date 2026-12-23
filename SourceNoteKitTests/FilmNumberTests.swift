// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
@testable import SourceNoteKit

// MARK: - FilmNumberTests

/// The film number of a document in the Central Foreign Policy File, and the file number of three in the Central Files (the
/// owner's answer 797, part 4, index version 81).
///
/// Every note is copied from its volume, but for one that says it was constructed. One marked "cut" loses the text shown as
/// " … " or ends before the volume's note does.
///
/// Version history:
///   1.0 — 2026-12-22 (L171, the owner's answer 797)
@Suite("Film numbers and file numbers")
struct FilmNumberTests {

    private func film(_ note: String) -> String?? {
        guard case .cfpfFile(let number) = SourceNoteParser().parse(note) else { return .none }
        return .some(number)
    }

    // MARK: The number of the note's own citation

    /// The number was looked for in the whole note, so a document whose citation gives none showed the first one that its
    /// remarks cite.
    @Test("A document whose citation gives no film number shows none, whatever its remarks cite", arguments: [
        // frus1969-76ve14p1 d177
        "Source: National Archives, RG 59, Central Foreign Policy Files. Limited Official Use. Repeated to USUN. USUN’s April 25 reply, telegram 1374, is ibid., D750146–0695.",
        // frus1969-76ve09p1 d79, cut
        "Source: National Archives, RG 59, Central Foreign Policy Files. Secret; Immediate. Drafted by Escudero; cleared by Atherton and MacFarlane; and approved by Sisco. … Kissinger’s response was “absolutely not.” (Ibid., P840086–2238).",
        // frus1981-88v05 d5, cut: the citation says that there is none
        "Source: Department of State, Central Foreign Policy File, Electronic Telegrams, [no N number]. Secret; Immediate; Nodis. In telegram Tosec 50092/77674 to Shultz’s aircraft, March 14, the Department repeated the text of telegram 3137. (Department of State, Central Foreign Policy File, Electronic Telegrams, N850004–0009)",
        // frus1969-76ve09p2 d84, cut: a Subject-Numeric file's note
        "Source: National Archives, RG 59, Central Foreign Policy File, 1970–73, POL Iran-Saudi Arabia. Secret. Drafted by Brooks Wrampelmeier (NEA/ARP); cleared in NEA/IRN, NEA/ARP, and NEA; approved by Atherton. … (Ibid., [no film number] and D760430–0677)",
    ])
    func remarksGiveNoNumber(note: String) {
        #expect(film(note) == .some(nil))
        #expect(SourceNoteParser().parse(note).archivalNeighborKey == nil)
    }

    /// A number with a digit too few or too many is a misprint, and which digit is wrong isn't in the volume. It isn't
    /// replaced by a remark's number either.
    @Test("A misprinted film number is none", arguments: [
        // frus1969-76ve11p1 d142, cut: five digits before the dash
        "Source: National Archives, RG 59, Central Foreign Policy File, D76015–0911. Secret; Niact; Immediate; Exdis; Stadis. All brackets are in the original except those indicating text omitted by the editors. In telegram 2301 from San José, May 8, the Embassy reported that it had secretly gained access to portions of Wilkins’s alleged statement, which apparently indicated that Wilkins had come to Costa Rica to kidnap or murder Vesco. (Ibid., D760179–0217)",
        // frus1977-80v18 d32, cut: seven
        "Source: National Archives, RG 59, Central Foreign Policy File, D7900502–0072. Secret. … Benson approved the telegram on October 29. (National Archives, RG 59, Central Foreign Policy File, P790179–0863)",
    ])
    func misprintsAreNone(note: String) {
        #expect(film(note) == .some(nil))
    }

    // MARK: The forms the volumes print

    @Test("A film number is read in each form the volumes print, and stored in the usual one", arguments: [
        // frus1977-80v24 d173, cut: the usual form, with a hyphen, which it keeps
        ("Source: National Archives, RG 59, Central Foreign Policy File, N780004-0260. Secret; Immediate; Cherokee; Nodis.", "N780004-0260"),
        // frus1969-76v26 d292: a dash after the letter
        ("Source: National Archives, RG 59, Central Foreign Policy Files, P–860122–0281. Secret. The meeting was held at Ambassador Helms’s residence.", "P860122–0281"),
        // frus1969-76ve09p1 d36: a space after it
        ("Source: National Archives, RG 59, Central Foreign Policy Files, D 750010–1075. Secret; Niact Immediate; Exdis.", "D750010–1075"),
        // frus1969-76ve12 d222: spaces around both dashes
        ("Source: National Archives, RG 59, Central Foreign Policy Files, P –820117 – 1955. Confidential; Nodis. Drafted by Sherman and approved by Collums.", "P820117–1955"),
        // frus1969-76ve09p2 d52: a long dash
        ("Source: National Archives, RG 59, Central Foreign Policy File, D750134—1067. Confidential; Priority; Limdis. Also sent to the Department of Defense. Repeated Priority to Jidda and Sana’a.", "D750134–1067"),
        // frus1969-76ve09p2 d55, cut: a long dash in its own number, where the remark's telegram has the usual one
        ("Source: National Archives, RG 59, Central Foreign Policy File, D750190—1087. Secret. Drafted by G. Quincy Lumsden, Jr. (NEA/ARP); … Telegrams 104007 to Doha, May 3, and 546 from Doha, May 12, are ibid., D7501156–0366 and D750165–0498, respectively.", "D750190–1087"),
    ] as [(String, String)])
    func everyPrintedForm(note: String, number: String) {
        #expect(film(note) == .some(number))
    }

    @Test("A footnote's film number is read in the same forms", arguments: [
        // frus1969-76v37 d9 note 6's second citation, in the footnote's own parentheses
        ("(Telegram 7300 from Brussels, September 20; National Archives, RG 59, Central Foreign Policy Files, D740265– 0526)", "D740265–0526"),
        // frus1981-88v03 d83 note 3
        ("In telegram 12507 from Moscow, September 5, the Embassy reported on Gromyko’s meeting with a congressional delegation led by Senator Alan Cranston. (Department of State, Central Foreign Policy File, N810007—0630)", "N810007–0630"),
    ] as [(String, String)])
    func footnotes(note: String, number: String) {
        var scanner = FootnoteCitationScanner()
        #expect(scanner.scan(note: note).map(\.parsed) == [.cfpfFile(fileIdentifier: number)])
    }

    /// Constructed from frus1969-76v37 d9's number, since no *Ibid.* of the corpus prints one so: the number has to come out of
    /// the clause as it is printed, or its digits would look like a unit the clause names for itself.
    @Test("An Ibid. whose film number isn't in the usual form is the file still")
    func ibid() {
        var scanner = FootnoteCitationScanner()
        _ = scanner.scan(note: "National Archives, RG 59, Central Foreign Policy Files, D740265– 0526.")
        let citations = scanner.scan(note: "Ibid., D740265– 0530.")
        #expect(citations.map(\.parsed) == [.cfpfFile(fileIdentifier: "D740265–0530")])
        #expect(citations.first?.inherited == true)
    }

    // MARK: The N-Reels

    @Test("An N-Reel is a film like the others", arguments: [
        ("N850001–0117", "N850001"), // frus1981-88v04 d354
        ("N780004-0260", "N780004"), // frus1977-80v24 d173
        ("P820123–1320", "P820123"),
        ("D780225–0373", "D780225"),
    ])
    func filmOfANumber(number: String, film: String) {
        #expect(ParsedSourceNote.cfpfFilmPrefix(of: number) == film)
        #expect(ParsedSourceNote.cfpfFile(fileIdentifier: number).archivalNeighborKey == "Central Foreign Policy File, film \(film)")
    }

    @Test("Another letter, or another count of digits, is no film", arguments: ["R850001–0117", "N85001–0117", "N8500011–0117", "NATO"])
    func noFilm(text: String) {
        #expect(ParsedSourceNote.cfpfFilmPrefix(of: text) == nil)
    }

    // MARK: A sentence in lower case after a file number

    /// A citation ends at a stop only before a capital. These three notes go on in lower case.
    @Test("A file number ends before a sentence in lower case", arguments: [
        // frus1955-57v17 d127
        ("Source: Department of State, Central Files, 320/2–1157. a marginal notation indicates the letter was delivered to Johnson on February 22.", "320/2–1157"),
        // frus1955-57v17 d83, whose sentence was short enough to be stored with the number
        ("Source: Department of State, Central Files, 320/2–1157. a copy is in the Eisenhower Library, Dulles – Herter Series.", "320/2–1157"),
        // frus1958-60v06 d321
        ("Source: Department of State, Central Files, 033.3711/6–2259. a typewritten notation on the source text indicates it is a translation from Spanish.", "033.3711/6–2259"),
    ] as [(String, String)])
    func lowerCaseSentence(note: String, file: String) {
        #expect(SourceNoteParser().parse(note) == .centralFiles(recordGroup: "RG-59", fileIdentifier: file))
    }
}
