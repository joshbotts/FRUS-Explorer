// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
@testable import SourceNoteKit

// MARK: - ArchivalPlaceTests

/// Where a National Archives note says its document is, as an Archives Visit lists it (`ArchivalPlace`). Every note is the
/// corpus's own, as a full index at version 81 stores it.
///
/// Version history:
///   1.0 — 2026-12-28 (row L182, the owner's answer 930)
///   1.1 — 2026-12-28 (row L182, the owner's answer 950): the Central Intelligence Agency's jobs
///   1.2 — 2026-12-28 (row L182, the owner's answer 965): the shipment an agency's own files are cited in
///   1.3 — 2026-12-31 (row L214, the owner's answer 1100): a series that a visit's notes name two ways
@Suite("Where a National Archives note puts its document (row L182)")
struct ArchivalPlaceTests {

    private static func place(_ note: String) throws -> ArchivalPlace {
        try #require(SourceNoteParser.place(of: note, parsed: SourceNoteParser().parse(note)), "\(note)")
    }

    // MARK: What an entry goes by

    @Test("A series is the note's own name for it, and the box and the words before it stand apart", arguments: [
        ("Source: National Archives, RG 84, Tehran Embassy Files, 1950–1952, classified general records, Box 10. Secret; Security Information. Drafted by Melbourne.",
         "Tehran Embassy Files", "10", "1950–1952, classified general records"),          // frus1951-54Iran d151
        ("Source: National Archives, RG 84, Tehran Embassy Files, 1950–1952, classified general records,Box 29. Confidential.",
         "Tehran Embassy Files", "29", "1950–1952, classified general records"),          // d42, with no space before the box
        ("Source: National Archives, RG 84, Tehran Embassy Files, 1953–1955, classified general records, Box 9. Secret; Security Information.",
         "Tehran Embassy Files", "9", "1953–1955, classified general records"),           // d324, a box of one digit
        ("Source: National Archives, RG 59, GTI Files, Lot 57 D 529, Alleged British Intrigues. Top Secret. Drafted by Richards.",
         "GTI Files", nil, ""),                                                           // d210
        ("Source: National Archives, RG 59, Executive Secretariat, Office Files of William P. Rogers: Lot 73 D 443, Box 22, WPR —White House Correspondence. Secret. Drafted by Kissinger.",
         "Executive Secretariat", "22", "Office Files of William P. Rogers: Lot 73 D 443"), // frus1969-76v02 d174
    ] as [(String, String, String?, String)])
    func aSeries(note: String, name: String, box: String?, words: String) throws {
        let place = try Self.place(note)
        #expect(place.unit == .series(name))
        #expect(place.box == box)
        #expect(place.wordsBeforeBox == words)
    }

    /// The parse stops a series' name at 60 characters, and finds none where the record group isn't followed by a comma.
    @Test("A series' whole name is read where the parse gives none", arguments: [
        ("Source: National Archives, RG 56, Records of Assistant Secretary of the Treasury for International Affairs C. Fred Bergsten, 1977–1979, Box 2, International Monetary. No classification marking. Drafted on February 14.",
         "Records of Assistant Secretary of the Treasury for International Affairs C. Fred Bergsten", "2", "1977–1979"),  // frus1977-80v03 d107
        ("Source: National Archives, RG 59, Office of the Deputy Secretary: Records of Warren Christopher, 1977–1980, Lot 81D113, Box 8, Memoranda to the Secretary—1978. No classification marking.",
         "Office of the Deputy Secretary: Records of Warren Christopher", "8", "1977–1980, Lot 81D113"),                 // frus1977-80v02 d144
        ("Source: National Archives, RG 59, Lot 72 D 320: Presidential and Secretary of State Correspondence with Heads of State, 1969–1971. No classification marking. Lleras Restrepo’s April 14 letter is ibid.",
         "Presidential and Secretary of State Correspondence with Heads of State", nil, ""),                             // frus1969-76ve10 d161
        ("Source: National Archives, RG 364, Office of the Special Representative for Trade Negotiations: Lot 78 B 1, Nonrubber Footwear—Options Papers by Agencies Other Than STR. No classification marking.",
         "Office of the Special Representative for Trade Negotiations", nil, ""),                                        // frus1969-76v04 d212
        ("Source: National Archives and Records Administration, RG59, Central Files 1964–66, POL JAPAN–US. Secret. Drafted by Wickel and approved in the White House on February 2.",
         "Central Files 1964–66", nil, ""),                                                                              // frus1964-68v29p2 d41
        ("Source: National Archives, Record Group 59, State Archiving System. Secret; Priority; Limdis. Repeated for information to Bangkok, Paris, and CINCPAC.",
         "State Archiving System", nil, ""),                                                                             // frus1969-76ve12 d66
        ("Policy guidance on plans for central war. Top Secret; Restricted Data. 7 pp. National Archives and Records Administration, Record Group 218, JCS Records, JMF 3001, BNSP (5 May 1961), Sec. 2.",
         "JCS Records", nil, ""),                                                                                        // frus1961-63v07-09mSupp d236
        ("Source: National Archives and Records Administration, Gift Collection (Record Group 200), Papers of Robert S. McNamara, Memoranda of Conversation, Germany, vol. 2, sec 1, tab 103. Secret.",
         "Papers of Robert S. McNamara", nil, ""),                                                                       // frus1964-68v15 d141
    ] as [(String, String, String?, String)])
    func aWholeName(note: String, name: String, box: String?, words: String) throws {
        guard case .naraCollection(_, let series, _, _) = SourceNoteParser().parse(note) else { Issue.record("\(note)"); return }
        #expect(series == nil, "the fixture is of a name the parse leaves out")
        let place = try Self.place(note)
        #expect(place.unit == .series(name))
        #expect(place.box == box)
        #expect(place.wordsBeforeBox == words)
    }

    @Test("A note that names only a record group goes by it")
    func aRecordGroupAlone() throws {
        // frus1964-68v10 d55
        let place = try Self.place("Source: National Archives and Records Administration, RG 263. Top Secret; Controlled Dissem. A cover sheet, prefatory note, title page, and table of contents are not printed.")
        #expect(place.unit == .recordGroup)
        #expect(place.recordGroup == "263")
        #expect(place.identity == "group|263")
    }

    @Test("Only a National Archives note with a record group, or the Central Intelligence Agency's, has a place", arguments: [
        "Source: Department of State, Central Files, 788.00/4–855. Confidential. Repeated to London, Meshed, Isfahan, and Tabriz.",     // frus1955-57v12 d304
        "Source: Eisenhower Library, Whitman File, NSC Series, Box 4, 135th Meeting of the National Security Council. Top Secret; Security Information; Eyes Only. Drafted by Gleason on March 5.",  // frus1951-54Iran d171
        "Source: Department of State, Office of the Secretariat Staff, Cyrus R. Vance, Secretary of State—1977–1980, Lot 84D241, Box 10, unlabeled folder. Secret; Nodis.",  // frus1977-80v20 d147
    ])
    func otherNotes(note: String) {
        #expect(SourceNoteParser.place(of: note, parsed: SourceNoteParser().parse(note)) == nil)
    }

    // MARK: The Central Intelligence Agency's jobs

    @Test("A note of the Agency's goes by its job number, with its box and the files it names first", arguments: [
        ("Source: Central Intelligence Agency, DDO Files, Job 79–01228A, Box 11, Folder 14. Iran 1951–1953. Secret.", "79--1228-A", "79–01228A", "11", "DDO Files"), // frus1951-54Iran d4
        // The parse stops at a space, and the index has "80" and "79" for these two (frus1958-60v19 d368, frus1961-63v19 d29).
        ("Source: Central Intelligence Agency, DCI (Dulles) Files: Job 80 M 01009 A, Box 9, Folder 11, Dulles Correspondence with White House, Jan–June 1959. Secret.",
         "80-M-1009-A", "80 M 01009 A", "9", "DCI (Dulles) Files"),
        ("Source: Central Intelligence Agency, Job 79 R 01012A, ODDI Registry of NIE and SNIE Files, Box 184. Secret.", "79-R-1012-A", "79 R 01012A", "184", ""),
        ("Source: Central Intelligence Agency, Job Number 79–T00830A, Office of Current Intelligence, Box 4, Colombia, The ANAPO: What is it? No. 0505/70. Secret; No Foreign Dissem.",
         "79-T-830-A", "79–T00830A", "4", ""),                                                  // frus1969-76ve10 d159
        ("Source: Central Intelligence Agency, DDO Files, Job 78–5505, Box 4/4, Folder 79. Secret.", "78--5505-", "78–5505", "4/4", "DDO Files"), // frus1964-68v32 d163
        ("Source: Central Intelligence Agency, Job-01025A, Box 8, Folder 12. Secret; Routine; RYBAT; JMSWAG.", "--1025-A", "01025A", "8", ""), // frus1952-54Guat d142
        // An abstract prints its citation last (frus1961-63v07-09mSupp d150 and d135).
        ("Meeting with Dr. Teller on nuclear testing program. Top Secret. 2 pp. CIA Files, JOB 80B01285A, DCI Memos for the Record, 9/24/62–12/31/62.", "80-B-1285-A", "80B01285A", nil, "Files"),
        ("Discussion of Soviet refusal to allow on-site inspections and Geneva negotiating strategy. Secret. 2 pp. CIA Files, Job 01676R, DCI Files, ER Subject Files, NSC etc, 7/1/62–7/31/62.",
         "--1676-R", "01676R", nil, "Files"),
        // A parenthesis that never closes hides nothing (frus1969-76ve14p2 d196), and a number can stand with no "Job" (frus1969-76ve04 d31).
        ("Source: Central Intelligence Agency, OP 10 (Executive Registry Subject Files (DCI Area), Job 79M00467A, Box 25, Folder 472, NSC Under Secretaries Committee, 010176–311276. Secret.",
         "79-M-467-A", "79M00467A", "25", "OP 10 (Executive Registry Subject Files (DCI Area)"),
        ("Source: Central Intelligence Agency, 80 B 01285 A, Box 11, Folder 9, DCI (Helms), Memo for the Record, 01 January 1965–31 December 1972. Secret.", "80-B-1285-A", "80 B 01285 A", "11", ""),
        // A number in none of the Agency's forms is a job by itself (frus1961-63v07-09mSupp d261).
        ("Background and genesis of the “Counter-Guerrilla Warfare Task Force Report.” Secret. 3 pp. CIA Files, Job 8300D30R.", "8300d30r", "8300D30R", nil, "Files"),
    ] as [(String, String, String, String?, String)])
    func aJob(note: String, identity: String, printed: String, box: String?, files: String) throws {
        let place = try Self.place(note)
        #expect(place.unit == .job(IntelligenceJob(identity: identity, printed: printed)), "\(place.unit)")
        #expect(place.box == box && place.wordsBeforeNumber == files && place.recordGroup.isEmpty, "\(place)")
    }

    @Test("One job is one, however its number is printed", arguments: [
        ["79R01012A", "79-R01012A", "79–R01012A", "79 R 01012A", "79–R 01012A", "79R–01012A", "79R1012A"],
        ["80–B01285A", "80 B 01285A", "80–B 1285A", "80 BO 1285A", "80–BO1285A"], ["83–00036", "83–0036"], ["79–207A", "79–00207A"],
    ])
    func oneJobInSeveralForms(numbers: [String]) {
        #expect(Set(numbers.map { IntelligenceJob.first(in: "Job \($0), Box 3")?.job.identity }).count == 1, "\(numbers.map { IntelligenceJob.first(in: "Job \($0)")?.job.identity ?? "none" })")
        for number in numbers { #expect(ArchivalPlace.namesOneEntry("Job \(numbers[0])", "Job \(number)"), "a stored key in either form") }
    }

    @Test("Numbers that differ in a letter or a digit are different jobs", arguments: [
        ("80B01285A", "80B01285"), ("80–R01731R", "80–B01731R"), ("83–00036", "83–00036R"), ("79–01025A", "79–01228A"), ("80–01795R", "80B01795R"),
    ])
    func differentJobs(one: String, other: String) {
        #expect(IntelligenceJob.first(in: "Job \(one)")?.job.identity != IntelligenceJob.first(in: "Job \(other)")?.job.identity)
        #expect(!ArchivalPlace.namesOneEntry("Job \(one)", "Job \(other)"))
    }

    @Test("A note of the Agency's with no job number has none, and keeps its box and the words before it", arguments: [
        ("Source: Central Intelligence Agency, History Staff Files, CSHP 208. Secret. 8 pages not declassified.", nil, ""),                       // frus1951-54Iran d214
        ("Source: Central Intelligence Agency, DCI (McCone) Files, DCI Meetings with the President, 01 January–30 April 1964, Box 6. No classification marking.",
         "6", "DCI (McCone) Files, DCI Meetings with the President, 01 January–30 April 1964"),   // frus1964-68v10 d2
    ] as [(String, String?, String)])
    func noJob(note: String, box: String?, words: String) throws {
        #expect(try Self.place(note) == ArchivalPlace(unit: .agency, recordGroup: "", box: box, wordsBeforeBox: words))
    }

    // MARK: Accessions

    private static func accession(_ note: String) throws -> RecordsCenterAccession {
        guard case .accession(let accession) = try place(note).unit else { throw NotAnAccession(note: note) }
        return accession
    }
    private struct NotAnAccession: Error { let note: String }

    /// Issue 2347's two boxes: the index stores "Box 70" as the series of both.
    @Test("Two boxes of one number in two shipments are two places")
    func twoBoxesSeventy() throws {
        let one = try Self.place("Source: Washington National Records Center, OSD Files: FRC 330–76–0197, Box 70, Middle East. Secret.")          // frus1969-76v24 d30
        let other = try Self.place("Source: Washington National Records Center, OSD Files: FRC 330–79–0049, Box 70, Iran 091.112, 1976. Secret.") // frus1969-76v27 d158
        #expect(one.box == "70" && other.box == "70")
        #expect(one.identity == "accession|330-76-197")
        #expect(other.identity == "accession|330-79-49")
        #expect(one.wordsBeforeBox.isEmpty && other.wordsBeforeBox.isEmpty)
    }

    /// The forms one number is printed in, each pair or more read together: the same office's files, of the same years.
    @Test("One accession is one, however its number is printed", arguments: [
        ("330-76-197", ["Source: Washington National Records Center, OSD Files: FRC 330–76–0197, Box 70, Middle East. Secret.",                    // frus1969-76v24 d30
                        "Source: Washington National Records Center, OSD Files: FRC 330–76–197, 77, USSR 092, 1971. Secret; No Foreign Dissem; Background Use Only.",  // frus1969-76v13 d325
                        "Source: Washington National Records Center, RG 330, OSD Files: FRC 330 76 197, 020 NSA 1971. Secret."]),                    // frus1969-76v02 d260
        ("56-79-15", ["Source: Washington National Records Center, Department of the Treasury, Files of Under Secretary Volcker: FRC 56 79 15, 1971 Contingency Planning Papers. Confidential; Limdis.", // frus1969-76v03 d150
                      "Source: Washington National Records Center, Department of the Treasury, Files of Under Secretary Volcker: FRC 56 79 A 15, IFI s. No classification marking. Drafted by E.J. Finkel."]), // frus1969-76v04 d102
        ("383-98-4", ["Source: Washington National Records Center, Office of Director, Subject Files of the Former Executive Director Office, December 1969–December 1970: FRC 383–98–0004, Chemical Biological and Radiological Warfare (CBW), Laser Technology and U.S. Position on Toxins, February 1970. Secret. Drafted by Van Doren (ACDA / GC).", // frus1969-76ve02 d186
                      "Source: Washington National Records Center, Office of the Director, Subject Files of the Former Executive Director Office, December 1969–December 1970: FRC 383–98–4, Chemical Biological and Radiological Warfare (CBW), Laser Technology and U.S. Position on Toxins, August–December 1970. Secret. Drafted by C.I. Bevans."]), // d203
        ("330-71-3470", ["Source: Washington National Records Center, OSD Files: FRC 330 71 A 3470, ABM Memo and JCS View Folder 103. Top Secret.", // frus1964-68v10 d155
                         "Recommendations on implementation of Army reorganization proposal. Secret. 4 pp. Washington National Records Center, Record Group 330, OSD Files: FRC 71 A 3470.", // frus1961-63v07-09mSupp d251
                         "Source: Washington National Records Center, RG 330, McNamara Files: FRC 71-A-3470, Back Up Documents and Notes 9/25/63-Trip to SVN. Secret."]),  // frus1961-63v04 d154
        ("330-82-217-B", ["Source: Washington National Records Center, OSD Files, FRC 330–82–0217B, Egypt (May–July) 1980. Secret.",                // frus1977-80v09Ed2 d395
                          "Source: Washington National Records Center, OSD Files, FRC: 330–82–0217–B, Panama 1980. Confidential."]),                 // frus1977-80v29 d273
        ("330-80-17", ["Source: Washington National Records Center, OSD Files, FRC: 330–80–0017, Panama 821 (Mar-15 July 1977). Secret.",           // frus1977-80v29 d40
                       "Source: Washington National Records Center, OSD Files: FRC 330–80–0017, Panama 821 (Sept 1–26, 1977). Confidential."]),      // d93
    ] as [(String, [String])])
    func oneNumberInSeveralForms(identity: String, notes: [String]) throws {
        for note in notes { #expect(try Self.accession(note).identity == identity, "\(note)") }
    }

    /// `frus1969-76v08` d1 prints the number after the record group, and no "FRC". No other of the National Archives' notes does.
    @Test("A number printed after RG is one too, and a box is not read with a record group alone")
    func anAccessionAfterTheRecordGroup() throws {
        let place = try Self.place("Source: National Archives, RG 330–75–0014, OSD Files, International Security Affairs, Vietnam Task Force, Box 3, File of Meetings, Senior Review Group. Top Secret; Immediate; Exclusive; Specat. Repeated to Moorer.")
        #expect(place.identity == "accession|330-75-14")
        #expect(place.box == "3")
        #expect(place.wordsBeforeNumber.isEmpty)
        for text in ["RG 59, Entry 5403, Box 9", "RG 59, Central Files 1970–73, POL 7 IRAN", "RG 84, Lot 59 F 59"] {
            #expect(RecordsCenterAccession.first(in: text, recordGroup: "59") == nil, "\(text)")
        }
    }

    @Test("What a note prints before the number stands apart, past the archive and the record group", arguments: [
        ("Source: Washington National Records Center, Department of the Treasury, Office of the Assistant Secretary for International Affairs: FRC 56 76 108, Studies and Reports, Volume 7, 2/68-11/69. Confidential; Limdis. Drafted by Petty on January 28.",
         "Department of the Treasury, Office of the Assistant Secretary for International Affairs"),                                    // frus1969-76v03 d5
        ("Source: Washington National Records Center, RG 330, OASD/ ISA Files: FRC 69 A 7425, Vietnam 381. Top Secret.", "OASD/ ISA Files"),  // frus1964-68v01 d199
        ("Source: Washington National Records Center, FRC 330 69 A 7425, PAN 381, Panama Crisis, January–March, 1964. Secret. A note on the memorandum reads: “Sec Def has seen.”", ""),  // frus1964-68v31 d394
        // An abstract's own words are no part of its citation (frus1961-63v07-09mSupp d251).
        ("Recommendations on implementation of Army reorganization proposal. Secret. 4 pp. Washington National Records Center, Record Group 330, OSD Files: FRC 71 A 3470.", "OSD Files"),
    ])
    func wordsBeforeTheNumber(note: String, words: String) throws {
        #expect(try Self.place(note).wordsBeforeNumber == words)
    }

    @Test("A number is kept as its note prints it", arguments: [
        ("OSD Files: FRC 330–76–0197, Box 70", "330–76–0197"), ("OSD Files, FRC: 330–82–0217–B, Panama 1980", "330–82–0217–B"),
        ("OSD Files: FRC 330 69 A 7425, A–471.61 (25 Jan 64)", "330 69 A 7425"), ("ACDA Files, FRC 330 383–97–0010, Box 1", "383–97–0010"),
        ("Saigon: FRC 67A677, USIS 1962", "67A677"), ("OSD Files: FRC 77–0075, Box 1", "77–0075"),
        ("OSD Files: FRC 70 A 5127, 381 Vietnam Sensitive", "70 A 5127"),
    ])
    func printed(text: String, number: String) throws {
        let found = try #require(RecordsCenterAccession.first(in: text, recordGroup: "330"))
        #expect(found.accession.printed == number)
        #expect(text[..<found.range.upperBound].hasSuffix(number))
    }

    /// The notes print each of these apart, and nothing in them says that two are one.
    @Test("Numbers that differ in their letter, their part or a digit are different accessions")
    func differentNumbers() throws {
        let numbers = ["60 A 1339", "60 B 1339", "69 G 1866", "69 A 1866", "330–82–0217", "330–82–0217B", "330–83–008", "330–87–0008",
                       "77-01131", "77-0131"]
        let identities = try numbers.map { try #require(RecordsCenterAccession.first(in: "OSD Files: FRC \($0), 1", recordGroup: "330"), "\($0)").accession.identity }
        #expect(Set(identities).count == numbers.count, "\(identities)")
    }

    @Test("No accession is read from a parenthesis, from what records had before, or from less than a number", arguments: [
        "RG 59, Central Files 1970–73, POL 7 IRAN (Washington National Records Center, OSD Files: FRC 330–78–0002, Box 6)",
        "RG 84, Djakarta Embassy Files [formerly FRC 69 A 6509], Box 116",
        "OASD/ISA Files: FRC 330–4, 1974", "OSD Files: FRC 330 76, 1971", "Saigon Embassy Files: FRC 66 A 33s, Program Direction",
    ])
    func noAccession(text: String) {
        #expect(RecordsCenterAccession.first(in: text, recordGroup: "330") == nil)
    }

    /// Accession 66 A 878 holds the files of two embassies (`frus1958-60v16` d125 and d92).
    @Test("An embassy's files go by the embassy, though an accession follows")
    func anEmbassysFiles() throws {
        let saigon = try Self.place("Source: Washington National Records Center, RG 84, Saigon Embassy Files: FRC 66 A 878, International Political Affairs, Vietnam (GVN /Cambodia, July to Dec. 1959). Secret; Limited Distribution.")
        let cambodia = try Self.place("Source: Washington National Records Center, RG 84, Cambodia Embassy Files, FRC 66 A 878, 350 Cambodia 1956–58, Classified. Secret; Official/Informal.")
        #expect(saigon.unit == .series("Saigon Embassy Files: FRC 66 A 878"))
        #expect(cambodia.unit == .series("Cambodia Embassy Files"))
        #expect(saigon.identity != cambodia.identity)
    }

    /// `frus1969-76ve02` d72 prints the box before the number.
    @Test("A box printed before the accession has no words before it")
    func aBoxBeforeTheNumber() throws {
        let place = try Self.place("Source: Washington National Records Center, OSD Files, Box 7, FRC 330–75–103, 388.3 (August 1969). Top Secret.")
        #expect(place.identity == "accession|330-75-103")
        #expect(place.box == "7")
        #expect(place.wordsBeforeBox.isEmpty)
    }

    // MARK: In Suitland

    /// The index gives the first four and the last three the National Archives as their repository, and the others the Department of
    /// State or none.
    @Test("A note puts its document at the records center where its own citation opens with the center's name", arguments: [
        ("Source: Washington National Records Center, OSD Files: FRC 330–76–0197, Box 70, Middle East. Secret.", true),                 // frus1969-76v24 d30
        ("Source: Washington Federal Records Center, RG 330, McNamara Files: FRC 71-A-3470, Back Up Documents and Notes, 9/25/63-Trip to SVN. Secret.", true), // frus1961-63v04 d146
        ("Source: Washington National Record Center, RG 330, McNamara Files: FRC 71-A-3470, Back-up Documents and Notes, 9/25/63—Trip to SVN. Secret.", true), // d150
        // An abstract prints its citation last (frus1961-63v07-09mSupp d251).
        ("Recommendations on implementation of Army reorganization proposal. Secret. 4 pp. Washington National Records Center, Record Group 330, OSD Files: FRC 71 A 3470.", true),
        // A lot's, an agency's own files', and one the parse reads nothing in (frus1961-63v10-12mSupp d180, frus1969-76ve09p1 d10, frus1958-60v04 d176).
        ("Mexican oil import problem. Secret. 3 pp. WNRC, RG 59, TFLA Subject and Chron Files: Lot 61 D 298, Box 9.", true),
        ("Source: Washington National Records Center, OSD Files: FRC 330–780002, Box 6, Libya 452. Secret; Priority; Exdis.", true),
        ("Source: Washington National Records Center, Current Economic Developments: FRC 72 A 6248. Secret.", true),
        ("Source: National Archives, RG 84, Tehran Embassy Files, 1950–1952, classified general records,Box 29. Confidential.", false),  // frus1951-54Iran d42
        // A copy that is there, and another record that is (frus1964-68v31 d86, frus1969-76v27 d29).
        ("Source: National Archives and Records Administration, RG 59, Central Files 1964–66, PER 2–1. Secret. Also in Washington National Records Center, RG 84: FRC 71 A 2420, Guatemala Embassy Files, 1966, POL Guatemala, Jan–June 1966.", false),
        ("Source: National Archives, RG 59, Central Files 1970–1973, POL 7 IRAN. Secret; Sensitive. Drafted by Brett and approved by Hill. The meeting was held in Secretary Schlesinger’s office in the Pentagon. Hill provided the Secretary with a briefing memorandum prior to the meeting on July 26. (Washington National Records Center, OSD Files: FRC 330–78–0002, Box 6, Iran 091.112, 1973) The memorandum of conversation was sent to the Department of State on August 8 by Major General John A. Wickham, Jr. of the Office of the Secretary of Defense under a covering memorandum.", false),
    ])
    func isAtTheRecordsCenter(note: String, isThere: Bool) {
        #expect(SourceNoteParser.isAtRecordsCenter(note) == isThere)
    }

    /// The index gives these no archive, since they name the center and no record group (the owner's answer 965). Two of the numbers have
    /// a comma inside them, which a label's own commas would hide.
    @Test("An agency's own files at the records center are in the shipment their note prints", arguments: [
        ("Source: Washington National Records Center, OSD/ISA Files: FRC 62 A 1698, 092 Vietnam. Secret. Notes on the source text indicate Sprague and Byers saw this memorandum.",
         "-62-1698", "62 A 1698", nil, "OSD/ISA Files"),                                                                               // frus1958-60v01 d10
        ("Source: Washington National Records Center, OSD Files: FRC 330–780002, Box 6, Libya 452. Secret; Priority; Exdis.",
         "330-78-2", "330–780002", "6", "OSD Files"),                                                                                  // frus1969-76ve09p1 d10
        ("Source: Washington National Records Center, OSD Files, FRC 330, 69 A 7425, Cuba 381, May–July 1964. Secret.",
         "330-69-7425", "330 69 A 7425", nil, "OSD Files"),                                                                            // frus1964-68v32 d263
        ("Source: Washington National Records Center, OASD Files, ISA Files, Box 19, FRC 330–73A, 1975, Iran 000.1—, 333, 1970, 320.2, Iran. Secret.",
         "330-73-1975", "330–73A–1975", "19", "OASD Files, ISA Files"),                                                                // frus1969-76ve04 d79
        ("Source: Washington National Records Center, OASD Files, ISA Files, Box 19, FRC 330–73A–1975, Iran 000.1–333, 1970, 121 Iran. Secret.",
         "330-73-1975", "330–73A–1975", "19", "OASD Files, ISA Files"),                                                                // d88
        ("Source: Washington National Records Center, OSD Files: FRC 330\u{2212}78-0058, Box 70, Middle East 381, 1975. Confidential.",
         "330-78-58", "330\u{2212}78-0058", "70", "OSD Files"),                                                                        // frus1969-76v37 d52
        ("Source: Washington National Records Center, OASD/ ISA Files: FRC 60 b 1339, 400 Laos. Top Secret.",
         "-60-B-1339", "60 b 1339", nil, "OASD/ ISA Files"),                                                                           // frus1955-57v21 d351
        ("U.S. courses of action in case of a revolt in Cuba. Top Secret. 3 pp. WNRC, OASD / ISA Files: FRC 69 A 0926, Cuba Sensitive 1963, 38/1–35752/63 15 June 63.",
         "-69-926", "69 A 0926", nil, "OASD / ISA Files"),                                                                             // frus1961-63v10-12mSupp d688
    ] as [(String, String, String, String?, String)])
    func anAgencysShipment(note: String, identity: String, printed: String, box: String?, files: String) throws {
        let place = try #require(SourceNoteParser.shipment(of: note, parsed: SourceNoteParser().parse(note)), "\(note)")
        guard case .accession(let accession) = place.unit else { throw NotAnAccession(note: note) }
        #expect(accession.identity == identity && accession.printed == printed, "\(accession)")
        #expect("\(accession.recordGroup)-\(accession.number)" == identity)
        #expect(place.box == box && place.wordsBeforeNumber == files && place.wordsBeforeBox.isEmpty && place.recordGroup.isEmpty, "\(place)")
    }

    @Test("Any other note is in none: one with a misprinted number, an embassy's, one that names no center, and one the index gives an archive", arguments: [
        "Source: Washington National Records Center, OASD/ISA Files: FRC 330–4–083, Box 25, Saudi Arabia 1971. Confidential.",           // frus1969-76v24 d157
        "Source: Washington National Records Center, Bangkok Embassy Files: FRC 68 A 5612, 350 Political Affairs—Laos (C), 1961. Secret; Limited Distribution.", // frus1961-63v24 d13
        "MSA – FOA Director’s files, FRC 56 A 632, box 1, “Bureau of the Budget 1953”",                                                 // frus1952-54v01p1 d167
        "Source: Department of Defense, OASD/ISA Files, NESA Records, Pakistan. Secret.",                                              // frus1955-57v08 d206
        "Source: Washington National Records Center, RG 330, OSD/ISA Files: FRC 62 A 1698, 200 MAAG Vietnam. Secret.",                   // frus1958-60v01 d14
        "Source: Washington National Records Center, OSD Files: FRC 330–76–0197, Box 70, Middle East. Secret.",                          // frus1969-76v24 d30
    ])
    func noShipment(note: String) {
        #expect(SourceNoteParser.shipment(of: note, parsed: SourceNoteParser().parse(note)) == nil)
    }

    // MARK: Comparing names

    @Test("Two spellings of one series are one", arguments: [
        ("Central Files 1970–73", "Central Files 1970-73"), ("Central Files 1970–73", "Central Files1970-73"),
        ("Central Files 1970–73", "Central files 1970—73"), ("Central Files 1970–73", "Central Files 1970–1973"),
        ("Records of Henry Kissinger", "Records of Henry Kissinger:"), ("USAID/O/ADMIN/ExecSec", "USAID /O/Admin/ExecSec"),
        ("Saigon Embassy Files: FRC 67 A 677", "Saigon Embassy Files: FRC 67A677"),
    ])
    func oneName(one: String, other: String) {
        #expect(ArchivalPlace.compared(one) == ArchivalPlace.compared(other))
        #expect(ArchivalPlace.namesOneEntry(one, other))
    }

    @Test("Names that say something else are apart", arguments: [
        ("Central Files 1967–69", "Central Files 1970–73"), ("Central Files", "Central Files 1970–73"),
        ("Records of Henry Kissinger", "Records of Secretary of State Henry Kissinger"), ("56–10–1", "56–101"),
        ("Executive Secretariat, RG 59", "Executive Secretariat, RG 56"), ("OSD Files: FRC 69 A 7425", "OSD Files: FRC 69 A 7426"),
        ("Saigon Embassy Files: FRC 66 A 878", "Cambodia Embassy Files: FRC 66 A 878"), ("RG 263", "RG 26"),
    ])
    func twoNames(one: String, other: String) {
        #expect(!ArchivalPlace.namesOneEntry(one, other))
    }

    @Test("A name is one entry's with or without its record group", arguments: [
        ("Executive Secretariat", "Executive Secretariat, RG 59"), ("FRC 330 69 A 7425", "OSD Files: FRC 69 A 7425"),
        ("OSD /Admin Files: FRC 69 A 7425", "OASD/ISA Files: FRC 69 A 7425"), ("FRC 330–780002", "OSD Files: FRC 330–78–0002"),
    ])
    func aNameWithItsRecordGroup(one: String, other: String) {
        #expect(ArchivalPlace.namesOneEntry(one, other))
        #expect(ArchivalPlace.namesOneEntry(other, one))
    }

    @Test("The Treasury's Executive Secretariat is not the State Department's")
    func oneNameInTwoRecordGroups() throws {
        let state = try Self.place("Source: National Archives, RG 59, Executive Secretariat, Memorandums of the Executive Secretariat, 1964–1976, Box 6, S/S – S Memos, April–Sept 1971, Vol. 3. Secret.")
        let treasury = try Self.place("Source: Washington National Records Center, RG 56, Executive Secretariat, Congressional Files, 1987, 56–90–29, Box 34, Dept and Agen, s/ World Bank ’87. No classification marking. Copies were sent to the G–10 Finance Ministers.")
        #expect(state.unit == treasury.unit)
        #expect(state.identity != treasury.identity)
    }

    // MARK: Which boxes are numbered together

    @Test("An entry number is read in each form the notes print it", arguments: [
        ("1973–1977, Entry 5403", "5403"), ("Entry 5403", "5403"), ("1973–1977, E5177", "5177"), ("Entry No. 5000", "5000"),
        ("1968–1972, Entry A1–42", "a1-42"), ("Subject Files, 1953–2000, Entry A–1 1066", "a1-1066"), ("Subject Files, 1953–2000, Entry A1–1066", "a1-1066"),
        ("1953–1969, Entry UD WW 266", "udww266"), ("Entry 5403, Lot 78D217", "5403"), ("1966–1972, Entry 3051B: Lot 70 D 387", "3051b"),
        ("1950–1952, classified general records", nil),
    ] as [(String, String?)])
    func entryNumbers(words: String, number: String?) {
        #expect(ArchivalPlace(unit: .recordGroup, recordGroup: "59", box: "1", wordsBeforeBox: words).entryNumber == number)
    }

    @Test("An entry number is kept as printed too", arguments: [
        ("1973–1977, Entry 5403", "Entry 5403"), ("1973–1977, E5177", "E5177"),
        ("Office of the Director; Biographic Files Relating to USIA Directors and Other Senior Officials; 1953–2000, Entry A1–1069", "Entry A1–1069"),
    ])
    func entriesAsPrinted(words: String, printed: String) throws {
        #expect(try #require(ArchivalPlace.entry(in: words)).printed == printed)
    }

    @Test("The lot leaves the words, and nothing else does", arguments: [
        ("Subject Files, 1961–1962: Lot 63D135, Entry A1–5072", "63D135", "Subject Files, 1961–1962, Entry A1–5072"),
        ("Records of Warren Christopher, 1977–1980, Lot 81D113", "81D113", "Records of Warren Christopher, 1977–1980"),
        ("Lot File 91D414, 1973–77", "91D414", "1973–77"), ("Lot 57 D 529", "57 D 529", ""),
        ("Office of Iran Affairs, Lot File, 76D470", "76D470", "Office of Iran Affairs"),
        ("Assistant Secretary John Richardson, 1968–1976, Lots 76D186 and 78D184, Entry P–242", nil,
         "Assistant Secretary John Richardson, 1968–1976, Lots 76D186 and 78D184, Entry P–242"),
    ] as [(String, String?, String)])
    func wordsWithoutTheLot(words: String, lot: String?, left: String) {
        #expect(ArchivalPlace(unit: .recordGroup, recordGroup: "59", box: "1", wordsBeforeBox: words).wordsBeforeBox(withoutLot: lot) == left)
    }

    @Test("Boxes numbered together stand under the words more than half of their notes open with", arguments: [
        // Lot 64 D 563, frus1945-50Intel: a folder's title follows in one note.
        (["Policy Planning Staff Files 1947–53", "Policy Planning Staff Files, 1947–53", "Policy Planning Staff Files 1947–53, Pol & Psych Warfare 1948–50",
          "Policy Planning Staff Files 1947–53"], "Policy Planning Staff Files 1947–53"),
        // Lot 85D389, frus1977-80v20: two wordings of one name share their first part.
        (["Office of Eastern Europe and Yugoslavia, Hungarian Holy Crown—Crown Follow Up 1979 and Prior Years 1945–1980",
          "Office of Eastern Europe and Yugoslavia, Hungarian Holy Crown—Crown Follow Up and Prior Years 1945–1980"], "Office of Eastern Europe and Yugoslavia"),
        (["Entry 5403", "Entry 5403", "1973–1977, Entry 5403"], "Entry 5403"),
        (["1973–77, Entry 5403", "1973–1977, Entry 5403"], "1973–1977, Entry 5403"),
        (["Records of Admiral Moorer", "Records of the Chairman"], ""), (["", "1973–1977"], ""), ([], ""),
    ] as [([String], String)])
    func sharedWords(wordings: [String], shared: String) {
        #expect(ArchivalPlace.sharedWords(of: wordings) == shared)
        #expect(ArchivalPlace.sharedWords(of: wordings.reversed()) == shared, "whatever order the notes come in")
    }

    // MARK: One series under two names (row L214)

    /// How many series a set of notes is, by the rule: each note with the lot the index stores for it.
    private static func series(_ notes: [(String, String?)]) throws -> Int {
        let placed = try notes.map { (place: try place($0.0), lot: $0.1) }, one = ArchivalPlace.namedTwoWays(placed)
        return Set(placed.map { one[$0.place.identity] ?? $0.place.identity }).count
    }

    /// Each of the ways the 29 numbers' names differ: a word that says nothing, a plural, a misplaced apostrophe, a shortening, the years,
    /// one more word, the office before the records, and the lot's own number for a name.
    @Test("Two names of one series under one number are one series", arguments: [
        [("Source: National Archives, RG 59, Records of the Deputy Secretary of State Charles W. Robinson, 1976–1977, Entry 5176, Box 2, D—Chron August 1976.", nil),
         ("Source: National Archives, RG 59, Records of Deputy Secretary of State Charles W. Robinson, 1976–1977, Entry 5176, Box 4, D—Chron, December 1976 and January 1977.", nil)],
        [("Source: National Archives, RG 59, General Administrative Correspondence Files of the Deputy Under Secretary for Management, 1968–75: Lot 78 D 295, 1973–74 EEO . No classification marking.", "78 D 295"),
         ("Source: National Archives, RG 59, General Correspondence Files of the Deputy Under Secretary for Management 1968–1975: Lot 78 D 295, Box 1, M Chron September 1974.", "78 D 295")],
        [("Source: National Archives, RG 306, Director’s Subject Files, 1967–1967, Entry UD WW 108, Box 7, IOP —Research, 1967.", nil),
         ("Source: National Archives, RG 306, Director Subject’s Files, 1967–1967, Entry UD WW 108, Box 5, Government Agencies—White House—General, 1967.", nil)],
        [("Source: National Archives, RG 306, DIRCTR Sub Files, 1963–69, Bx 6–29 63–69: Acc: #72A5121, Entry UD WW 257, Box 8, FIELD—Far East (IAF) 1963.", nil),
         ("Source: National Archives, RG 306, DIRCTR Subj Files, 1963–69, Bx 6–29 63–69: Acc: #72A5121, Entry UD WW 257, Box 8, Field—Far East (IAF) 1963.", nil)],
        [("Source: National Archives, RG 306, Policy Guidance Files, 1953–1969, Entry UD WW 266, Box 315, Cuba (one 1960) 1962–1965.", nil),
         ("Source: National Archives, RG 306, Policy Guidance Files: 1953–1969, Entry UD WW 266, Box 315, Berlin (to 1964).", nil)],
        [("Source: National Archives, RG 59, Office of the Deputy Secretary, Records of Warren Christopher, 1977–1980, Lot 81D113, Box 11, Beagle Channel.", "81D113"),
         ("Source: National Archives, RG 59, Office of the Deputy Secretary: Records of Warren Christopher, 1977–1980, Lot 81D113, Box 27, Human Rights—Argentina III.", "81D113")],
        [("Source: National Archives, RG 84, American Embassy, Panama, Panama Canal Treaty Negotiation Files, Lot 81F1, Box 126, POL 33.3–2/Treaty Negotiations, July–Dec 1976.", "81F1"),
         ("Source: National Archives, RG 84, American Embassy Panama, Panama Canal Treaty Negotiations, Department of State, Lot 81F1, Box 125, POL 33.3–2/Canal Treaty Negotiations/General, July–Dec 1975.", "81F1"),
         ("Source: National Archives, RG 84, Lot 81F1, American Embassy, Panama, Panama Canal Treaty Negotiations Files, Box 125, POL 33.3–2/Jurisdiction, 1975.", "81F1")],
    ] as [[(String, String?)]])
    func oneSeriesUnderTwoNames(_ notes: [(String, String?)]) throws {
        #expect(try Self.series(notes) == 1, "\(notes.map(\.0))")
    }

    /// An office and one of its series, two offices, or a man's papers and the office that kept them: the number says that they're one, and the
    /// names don't, so a reader would look for each.
    @Test("Two names with a word of their own each stay two, whatever number they share", arguments: [
        [("Source: National Archives, RG 59, Muskie Papers, Lot 83D66, Box 2, Memoranda 1980–1981.", "83D66"),
         ("Source: National Archives, RG 59, Office of the Secretariat Staff, Records of Edmund Muskie, 1980–1981, Lot 83D66, Box 2, Memoranda 1980–1981.", "83D66")],
        [("Source: National Archives, RG 306, Office of Plans, Subject Files, 1955–1971, Entry UD WW 148, Box 263, Youth Policy.", nil),
         ("Source: National Archives, RG 306, Subject Files 1955–1971, Acc. #68–J–1415, Entry UD WW 148, Box 261, Replies to CA–4402. Confidential.", nil)],
        [("Source: National Archives, RG 59, Office of the Executive Secretariat, Official Working Papers of S/P Director Anthony Lake, 1977–January 1981, Lot 82D298, Box 3, S/P - Lake Papers—10/16–31/77.", "82D298"),
         ("Source: National Archives, RG 59, Office of the Secretariat Staff, Official Working Papers of S/P Director Anthony Lake, 1977–January 1981, Lot 82D298, Box 5, S/P - Lake Papers—3/1–15/79.", "82D298")],
    ] as [[(String, String?)]])
    func twoSeriesOfOneNumber(_ notes: [(String, String?)]) throws {
        #expect(try Self.series(notes) == 2, "\(notes.map(\.0))")
    }

    /// The same words under another number, or in another record group, are another series'.
    @Test("Names that say the same stay apart without a number in common")
    func noNumberInCommon() throws {
        let robinson = "Source: National Archives, RG 59, Records of the Deputy Secretary of State Charles W. Robinson, 1976–1977, Entry 5176, Box 2, D—Chron August 1976."
        let other = "Source: National Archives, RG 59, Records of Deputy Secretary of State Charles W. Robinson, 1976–1977, Entry 5177, Box 4, D—Chron, December 1976 and January 1977."
        #expect(try Self.series([(robinson, nil), (other, nil)]) == 2)
        #expect(try Self.series([(robinson, nil), (other.replacingOccurrences(of: "RG 59", with: "RG 84").replacingOccurrences(of: "5177", with: "5176"), nil)]) == 2)
        #expect(try Self.series([(robinson, nil), (other.replacingOccurrences(of: "5177", with: "5176"), nil)]) == 1, "the control")
    }
}

// MARK: - PrintedBoxesTests

/// The boxes a note prints, and the words before them (`PrintedBoxes`; row L182, the owner's answer 949): a library's, a lot's cited
/// through the Department of State, and an agency's own files'. Every note is the corpus's own, as a full index at version 81
/// stores it, cut at a sentence's end.
///
/// Version history:
///   1.0 — 2026-12-28 (row L182)
@Suite("The boxes a note prints (row L182)")
struct PrintedBoxesTests {

    private static func boxes(_ note: String) throws -> PrintedBoxes {
        try #require(SourceNoteParser.boxes(of: note, parsed: SourceNoteParser().parse(note)), "\(note)")
    }

    @Test("A box stands apart from the words between it and its collection", arguments: [
        ("Source: Carter Library, National Security Affairs, Brzezinski Material, Trip File, Box 38, Brzezinski, Asia, 5/18–25/78, China, Volume I [II]. Secret.",
         "38", "Brzezinski Material, Trip File"),                                              // frus1977-80v13 d106
        ("Source: Carter Library, National Security Affairs, Staff Material, Far East, Oksenberg Subject File, Box 38, Deng Xiaoping 1/79 Visit: 1/25–29/79. Secret; Eyes Only; Outside the System.",
         "38", "Staff Material, Far East, Oksenberg Subject File"),                            // d201
        ("Source: Eisenhower Library, Whitman File, Box 32, Iran 1953–59(9). Secret; Security Information.", "32", ""),                   // frus1951-54Iran d211
        ("Source: Eisenhower Library, Whitman File, Iran, 1953–58(8), Box 32. Secret.", "32", "Iran, 1953–58(8)"),                         // d295
        ("Source: Johnson Library, National Security File, Subject File, Nuclear Testing, General, Vol. I, Box 27. Secret.",
         "27", "Subject File, Nuclear Testing, General, Vol. I"),                              // frus1964-68v11 d7
        ("Eisenhower Library, Dulles papers, Korea file, box 54", "54", "Korea file"),         // frus1952-54v15p2 d714
        // What follows the number is no part of it.
        ("Source: Carter Library, National Security Affairs, Staff Material, North/South, Pastor Files, Country Files, Box 35: Nicaragua: 6/29–30/79. Secret.",
         "35", "Staff Material, North/South, Pastor Files, Country Files"),                    // frus1977-80v15 d252
        ("Source: Carter Library, National Security Affairs, Staff Material, Office, Box 1 NSC Meetings. Top Secret; Sensitive.", "1", "Staff Material, Office"), // frus1969-76v33 d198
        ("Source: Carter Library, National Security Affairs, Staff Material, Office, Presidential Advisory Board, Box 74, Agency: Box 3. Secret; Nodis.",
         "74", "Staff Material, Office, Presidential Advisory Board"),                         // frus1977-80v13 d37
    ])
    func aBoxAndItsWords(note: String, number: String, words: String) throws {
        #expect(try Self.boxes(note) == PrintedBoxes(numbers: [number], wordsBefore: words))
    }

    @Test("A number is kept as its note prints it, with no space at a dash", arguments: [
        ("Source: Library of Congress, Manuscript Division, Kissinger Papers, Box CL 344, Department of State, Memoranda, Memoranda of Conversations, External, June–July 1976. Secret; Nodis.", "CL 344"),
        ("Source: Library of Congress, Kissinger Papers, Box TS –64, Memoranda to the President, 1969 February–April. Top Secret.", "TS–64"),
        ("Source: Library of Congress, Manuscripts Division, Kissinger Papers, Box TS SCI 17, Memoranda to the President, Jan–April 1970. Secret.", "TS SCI 17"),
        ("Source: Library of Congress, Manuscript Division, Kissinger Papers, Box CL 2 04, Panama Chronological File, Sept 1973–June 1973. Secret; Nodis; Stadis.", "CL 2 04"),
        ("Source: Library of Congress, Harriman Papers, Box 17 cl, Rusk, Dean, 1964. Personal & Confidential.", "17 cl"),
        ("Source: National Archives, Nixon Presidential Materials, NSC Files, NSC Institutional Files (H -Files), Box H –117, WSAG Meeting Minutes, Originals, 1973. Top Secret; Sensitive.", "H–117"),
        ("Source: Ford Library, National Security Adviser, Kissinger - Scowcroft West Wing Office Files, Box A4, Cyprus 3. Secret.", "A4"),
        ("Source: George H.W. Bush Library, Bush Presidential Records, Brent Scowcroft Collection, Scowcroft Close-Hold Files, Box WI–13, NSC Original Files—IF— Brent Scowcroft Folder #3 [8920647–8921233]. Secret.", "WI–13"),
        // A span is one entry of a list, since the note says no more of which box it is.
        ("Source: National Archives, Nixon Presidential Materials, NSC Files, Indo-Pak Crisis, Withdrawn Files, Boxes 570–573. No classification marking.", "570–573"),
        ("Source: Johnson Library, White House Central Files, Confidential File, FO 4–1, Balance of Payments (1963–1965), Box 32–39. Confidential.", "32–39"),
        // One box in the series has a name in place of a number.
        ("Source: Reagan Library, George Shultz Papers, Box President’s Evening Reading, July–December 1984. Secret; Sensitive.", "President’s Evening Reading"),
    ])
    func aNumberAsPrinted(note: String, number: String) throws {
        #expect(try Self.boxes(note).numbers == [number])
    }

    @Test("Boxes joined by “and” are each a box, and one printed without its letters has the first one's", arguments: [
        ("Source: Ford Library, NSC Institutional Files (H-Files), Boxes H–67 and H–68, NSDM 339. Top Secret; Umbra; Sensitive.", ["H–67", "H–68"]),
        ("Source: Ford Library, NSC Institutional Files (H-Files), Box H–67 and Box–68, NSDM 339. Top Secret; Umbra; Sensitive.", ["H–67", "H–68"]),
        ("Source: National Archives, Nixon Presidential Materials, NSC Files, NSC Institutional Files (H-Files), Boxes H–176 and 177, NSSM Files, NSSM 106. Secret; Sensitive.", ["H–176", "H–177"]),
        ("Source: Johnson Library, National Security File, Name File, Rostow Memos, Boxes 7 and 8. Secret.", ["7", "8"]),
    ])
    func twoBoxes(note: String, numbers: [String]) throws {
        #expect(try Self.boxes(note).numbers == numbers)
    }

    /// The supplements of 1961 to 1963 print an abstract first, and their citation after its page count.
    @Test("An abstract's box is the one its closing citation prints", arguments: [
        ("Third report on balance of payments and Treasury actions. Confidential. 4 pp. Kennedy Library, President’s Office Files, Treasury, Balance of Payments, 10/61–12/61, Box 94E.",
         "94E", "Treasury, Balance of Payments, 10/61–12/61"),                                 // frus1961-63v07-09mSupp d312
        ("Comments on most recent draft of Clay Report. Secret. 1 p. Draft report not attached. Kennedy Library, National Security Files, Subjects Series, Foreign Aid, Clay Committee, Drafts of Report, Box 297.",
         "297", "Subjects Series, Foreign Aid, Clay Committee, Drafts of Report"),             // d428
    ])
    func anAbstract(note: String, number: String, words: String) throws {
        #expect(try Self.boxes(note) == PrintedBoxes(numbers: [number], wordsBefore: words))
    }

    @Test("A copy's box is not the document's")
    func aCopysBox() throws {
        // frus1969-76v20 d18 and frus1969-76v01 d119
        #expect(try Self.boxes("Source: Library of Congress, Manuscript Division, Kissinger Papers, Box CL 105, Geopolitical File, Asian Trips, July–Aug. 1969. Another copy is in the National Archives, Nixon Presidential Materials, NSC Files, Box 1048, Staff Files, Tony Lake Chron File, [June 1969–May 1970], [4 of 6]. Secret; Sensitive.")
                == PrintedBoxes(numbers: ["CL 105"], wordsBefore: "Kissinger Papers"))
        #expect(try Self.boxes("Source: National Archives, Nixon Presidential Materials, White House Special Files, President’s Office Files, B Series Documents, Box 7 (“B” Box 59, Folder 14). Confidential.")
                == PrintedBoxes(numbers: ["7"], wordsBefore: "President’s Office Files, B Series Documents"))
        // The same note with its own box left out: the copy's, in parentheses, doesn't take its place.
        #expect(try Self.boxes("Source: National Archives, Nixon Presidential Materials, White House Special Files, President’s Office Files, B Series Documents (“B” Box 59, Folder 14). Confidential.").numbers.isEmpty)
    }

    /// `frus1969-76v06` prints the Nixon Presidential Materials' name three ways.
    @Test("A library is found under the names the volumes misprint it by")
    func aMisprintedLibrary() throws {
        #expect(try Self.boxes("Source: National Archives, Nixon Presidential Files, NSC Files, NSC Institutional Files (H-Files), Box H–071, WSAG Meeting, Laos, January 26, 1970. Secret; Sensitive.")
                == PrintedBoxes(numbers: ["H–071"], wordsBefore: "NSC Institutional Files (H-Files)"))
        #expect(try Self.boxes("Source: National Archives, Nixon Presidential Material, NSC Files, Box 588, Cambodian Operations, Clandestine Psychological Campaign on Cambodia. Secret; Sensitive.")
                == PrintedBoxes(numbers: ["588"], wordsBefore: ""))
    }

    @Test("A note that prints no box has none, and so has one whose collection is the box", arguments: [
        "Source: Kennedy Library, National Security Files, Bundy Memoranda to the President, 1/61–2/61. No classification marking.",  // frus1961-63v25 d7
        "Source: National Archives, Nixon Presidential Materials, Box 1039, Files for the President, Vietnam Negotiations, HAK II 1971. Top Secret; Sensitive; Exclusively Eyes Only.", // frus1969-76v07 d254
    ])
    func noBox(note: String) throws {
        #expect(try Self.boxes(note) == PrintedBoxes(numbers: [], wordsBefore: ""))
    }

    @Test("A lot cited through the Department has its box read after its number", arguments: [
        ("Source: Department of State, Office of the Secretariat Staff, Cyrus R. Vance, Secretary of State—1977–1980, Lot 84D241, Box 10, unlabeled folder. Secret; Nodis.", "10", ""), // frus1977-80v20 d147
        ("Source: Department of State, Bureau of Arms Control and Disarmament, Lot 01D127, 1969–1990 Subject Records of James P. Timbie, Box 1, START / INF 1987. Secret.",
         "1", "1969–1990 Subject Records of James P. Timbie"),                                  // frus1981-88v11 d256
        ("C.F.M. Files: Lot M–88: Box 2061: CFM Documents", "2061", ""),                        // frus1946v02 d115
        ("RSC Lot 60–D 224, Box 96: US Cr Min 23", "96", ""),                                   // frus1945v01 d193
        ("ECA message files, lot 53 A 278, box 30, Paris Repto: Telegram", "30", ""),           // frus1951v03p2 d144
        // The parse has the box in the lot's number, and stops short of a misprinted one's end.
        ("Paris Embassy Files: Lot 55F–139 Box 2, File 631", "2", ""),                          // frus1945v04 d733
        ("International Trade Flies, Lot 57D2S4, Box 111", "111", ""),                          // frus1950v01 d246
    ])
    func aLotsBox(note: String, number: String, words: String) throws {
        #expect(try Self.boxes(note) == PrintedBoxes(numbers: [number], wordsBefore: words))
    }

    @Test("An agency's own files have their box read after their name, under the accession a note prints first", arguments: [
        ("Source: National Security Council, National Security Council Institutional Files, Box SR–090, NSDD 178. Top Secret; Special Access.", "SR–090", ""), // frus1981-88v44p1 d25
        ("Source: Department of Defense, Afghan War Collection, Box 5, PRC Support for Insurgents. Secret; [handling restriction not declassified].", "5", ""), // frus1977-80v12 d205
        ("Source: National Security Council, Nixon Intelligence Files, Subject Files, Box 8, Iraqi Kurds, 7 April 1969–12 June 1974. Secret; Sensitive; Eyes Only; Outside System.",
         "8", "Subject Files"),                                                                 // frus1969-76v27 d233
        ("MSA – FOA Director’s files, FRC 56 A 632, box 9, “Treaties Bricker Resolution”", "9", "FRC 56 A 632"), // frus1952-54v01p2 d319
    ])
    func anAgencysBox(note: String, number: String, words: String) throws {
        #expect(try Self.boxes(note) == PrintedBoxes(numbers: [number], wordsBefore: words))
    }

    @Test("The National Archives' notes, the CIA's and a central file's are read by other rules, or by none", arguments: [
        "Source: National Archives, RG 84, Tehran Embassy Files, 1950–1952, classified general records, Box 10. Secret; Security Information.",
        "Source: Central Intelligence Agency, DDI Files, Job 79T00937A, Box 1, Folder 1, Staff Memoranda—1951. Secret.",
        "Source: National Archives, RG 59, Central Foreign Policy File, P850106–1825. Secret; Immediate; Nodis.",
    ])
    func otherNotes(note: String) {
        #expect(SourceNoteParser.boxes(of: note, parsed: SourceNoteParser().parse(note)) == nil)
    }
}
