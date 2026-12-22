// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
@testable import SourceNoteKit

/// The record group of a lot (the owner's answer 797, 2026-12-22): the one its own citation prints, and its letter's where the
/// citation prints none. Until index version 81 the letter decided for every document filed by a lot, and ten were filed under
/// Record Group 59 against their own citation. Every note and footnote here is a volume's own.
@Suite("The record group of a lot")
struct LotRecordGroupTests {

    /// A volume and a document, the opening of its source note or a footnote's text, and the record group of the lot it cites.
    struct LotCase: Sendable, CustomTestStringConvertible {
        let document: String, text: String, group: String
        var testDescription: String { document }
    }

    /// The record group of a note that is filed by its lot.
    private static func group(ofNote note: String) -> String? {
        guard case .lotFile(let group, _, _) = SourceNoteParser().parse(note) else {
            Issue.record("The note is read as \(SourceNoteParser().parse(note))")
            return nil
        }
        return group
    }

    /// The record groups of the lots a footnote cites, in order.
    private static func groups(inFootnote text: String) -> [String?] {
        var scanner = FootnoteCitationScanner()
        scanner.beginDocument(sourceNote: nil)
        return scanner.scan(note: text).compactMap { citation -> String?? in
            guard case .lotFile(let group, _, _) = citation.parsed else { return nil }
            return .some(group)
        }
    }

    @Test("A document's lot has the record group its citation prints", arguments: [
        LotCase(document: "frus1958-60v03mSupp d268", text: """
            Source: Record of October 6 NSC meeting on limited war. Top Secret. 2 pp. WNRC, RG 330, OASD/ ISA Files: Lot 64 A \
            2710. Drafted on October 10.
            """, group: "RG-330"),
        LotCase(document: "frus1958-60v06 d95", text: """
            Source: Washington National Records Center, RG 330, OSD Files: Lot 63 A 1770, McElroy Letters. Top Secret.
            """, group: "RG-330"),
        LotCase(document: "frus1961-63v02 d277", text: """
            Source: Washington National Records Center, RG 84, Saigon Embassy Files: Lot 68 A 5159, Sgn(62)42 Taylor Visit. Top \
            Secret.
            """, group: "RG-84"),
        LotCase(document: "frus1961-63v25 d373", text: """
            Source: National Archives and Records Administration, RG 383, ACDA/DD Files: Lot 69 D 396, Outer Space. Secret.
            """, group: "RG-383"),
        LotCase(document: "frus1969-76v27 d231", text: """
            Source: National Archives, RG 84, Baghdad Post Files: Lot 76D453, Iraq, 1973–75, Box 1, POL 13. Secret; \
            Official–Informal.
            """, group: "RG-84"),
    ])
    func printedGroup(_ sample: LotCase) {
        #expect(Self.group(ofNote: sample.text) == sample.group)
    }

    @Test("A footnote's lot has the record group its own citation prints", arguments: [
        LotCase(document: "frus1969-76v27 d243", text: """
            Saddam Hussein gave the Kurds until March 26 to accept the proposal, but the Kurds objected because it excluded \
            oil-rich Kirkuk from the autonomous region and granted insufficient internal autonomy. (National Archives, RG 84, \
            Baghdad Post Files: Lot 76D452, Iraq, 1973–75, Box 1, POL 13)
            """, group: "RG-84"),
        LotCase(document: "frus1964-68v11 d87", text: """
            “Position Paper on a Non-Proliferation Agreement.” (Washington National Records Center, RG 330, OSD Files: Lot 70 A \
            1266, 388.3 (2 Feb. 65), 7 July 65-31 July 65)
            """, group: "RG-330"),
    ])
    func printedGroupInAFootnote(_ sample: LotCase) {
        #expect(Self.groups(inFootnote: sample.text) == [sample.group])
    }

    @Test("Another paper's record group is not the lot's", arguments: [
        // A sentence ends between them.
        LotCase(document: "frus1964-68v02 d242", text: """
            A memorandum of the former conversation is in Washington National Records Center, RG 84, Saigon Embassy Files: FRC 68 \
            A 5612, POL VIET. A memorandum of the latter conversation is in Department of State, Bundy Files: Lot 85 D 240, WPB \
            Chron.
            """, group: "RG-59"),
        // A parenthesis does, and another pair stands inside the lot's own name.
        LotCase(document: "frus1961-63v24 d165", text: """
            Draft entitled “Plan of Action for Southeast Asia Covering Thailand, Cambodia, South Vietnam, and Laos,” August 25. \
            (Washington National Records Center, RG 330, OASD/ ISA Files: FRC 64 A 2382, Asia 000.1) The first draft, August 14, \
            is in Department of State, FE / SEA (Laos) Files: Lot 69 D 169, Task Force on Laos, 1961, Jan-Aug.
            """, group: "RG-59"),
    ])
    func anotherPapersGroup(_ sample: LotCase) {
        #expect(Self.groups(inFootnote: sample.text) == [sample.group])
        // The lookup sheet asks with the whole passage, up to the lot.
        let hit = SourceNoteParser.firstLotReference(in: sample.text)
        #expect(hit.map { SourceNoteParser.lotFileRecordGroup($0.lotNumber, citedIn: sample.text[..<$0.matchRange.upperBound]) }
                == sample.group)
    }

    @Test("A post's lot stays in Record Group 84 where its citation prints 59")
    func aPostsLot() {
        // `frus1969-76ve06` d113 and d105, which cite one lot, and `frus1964-68v31` d517.
        for note in ["Source: National Archives, RG 59, Addis Ababa Embassy Files: Lot 77 F 121, MAP Level 1974. Confidential; Priority.",
                     "Source: National Archives, RG 84, Addis Ababa Embassy Files: Lot 77 F 121, MAP Level 1974. Secret."] {
            #expect(Self.group(ofNote: note) == "RG-84")
        }
        #expect(Self.groups(inFootnote: """
            A copy of the aide-mémoire is in the National Archives and Records Administration, RG 59, Lima Embassy Files, Subject \
            Case File on the International Petroleum Company: Lot 71 F 154, Sep–Dec 1963.
            """) == ["RG-84"])
    }

    @Test("A lot whose citation prints no record group has its letter's")
    func theLettersGroup() {
        // `frus1969-76ve06` d110 and `frus1946v01` d307.
        #expect(Self.group(ofNote: "Source: Department of State, Addis Ababa Embassy Files: Lot 77 F 121, MAP Level 1974. Confidential; Priority.")
                == "RG-84")
        #expect(Self.group(ofNote: "SPA Files: Lot 61–D 146, Box 4581") == "RG-59")
        #expect(SourceNoteParser.lotFileRecordGroup("63 A 1770", citedIn: "OSD Files: Lot 63 A 1770") == "RG-59")
    }
}
