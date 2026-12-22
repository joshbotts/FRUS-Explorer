// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
@testable import SourceNoteKit

/// The box a source note of the National Archives or the CIA prints (the owner's answer 797, 2026-12-22). A box of one digit
/// was never read, because the rule wanted a character before the last digit: 1,085 documents of the National Archives and
/// 1,114 of the CIA print one. Every note here is a volume's own, but for the one that says otherwise.
@Suite("The box a note prints")
struct BoxNumberTests {

    /// A volume, a document, the opening of its source note, and the box it prints.
    struct BoxCase: Sendable, CustomTestStringConvertible {
        let document: String, note: String, box: String?
        var testDescription: String { document }
    }

    /// The box `note` gives, where the National Archives or the CIA holds its document.
    private static func box(of note: String) -> String? {
        switch SourceNoteParser().parse(note) {
        case .naraCollection(_, _, _, let box): return box
        case .ciaCollection(_, let box, _): return box
        case let other:
            Issue.record("The note is read as \(other)")
            return nil
        }
    }

    @Test("A box of one digit is read", arguments: [
        BoxCase(document: "frus1917-72PubDip appendix-6", note: """
            Source: National Archives, RG 63, Entry 105, Director's Office of the Foreign Section, General Correspondence, Box 4, \
            Bjorkman—August 1–20.
            """, box: "4"),
        BoxCase(document: "frus1977-80v02 d132", note: """
            Source: National Archives, RG 59, Office of the Deputy Secretary: Records of Warren Christopher, 1977–1980, Lot \
            81D113, Withdrawn Material, RC # 1126, Box 3 of 9. Confidential.
            """, box: "3"),
        BoxCase(document: "frus1945-50Intel d202", note: """
            Source: Central Intelligence Agency Records, Job 90–00610R, Box 1, Folder 3. Secret.
            """, box: "1"),
        BoxCase(document: "frus1945-50Intel d260", note: """
            Source: Central Intelligence Agency Historical Files, HS/CSG-2154, Job 83–00739R, Box 3, Folder 19. Secret. On \
            February 24 Office of Special Operations Personnel Order No. 25 announced the designation of Thomas G. Cassady as \
            Chief of the Special Procedures Branch. (Ibid., HS/CSG-2155, Job 83–00739R, Box 3, Folder 20) See the Supplement.
            """, box: "3"),
    ])
    func oneDigit(_ sample: BoxCase) {
        #expect(Self.box(of: sample.note) == sample.box)
    }

    @Test("A letter after the number, or a number after a slash, is part of it", arguments: [
        // Read as 11 and 88 until version 81, which are other boxes.
        BoxCase(document: "frus1945-50Intel d294", note: """
            Source: National Archives and Records Administration, RG 59, Records of the Department of State, Policy Planning \
            Staff Files 1947–53: Lot 64 D 563, Box 11A. Top Secret.
            """, box: "11A"),
        BoxCase(document: "frus1945-50Intel d52", note: """
            Source: National Archives and Records Administration, RG 353, Records of Interdepartmental and Intradepartmental \
            Committees—State Department, Lot File No. 122, Records of the Secretary’s Staff Committee, 1944–47, Box 88H. Top Secret.
            """, box: "88H"),
        BoxCase(document: "frus1969-76v32 d23", note: """
            Source: Washington National Records Center, RG 330, OSD Files: FRC 330–75–103, Box 1b, USSR, 388.3. Top Secret.
            """, box: "1b"),
        BoxCase(document: "frus1964-68v32 d163", note: """
            Source: Central Intelligence Agency, DDO Files, Job 78–5505, Box 4/4, Folder 79. Secret.
            """, box: "4/4"),
        BoxCase(document: "frus1969-76v20 d122", note: """
            Source: National Archives, RG 59, Conference Files, 1966–1972: Lot 73 D 323, Withdrawn Box 14/15, Folder 943. Secret; \
            Nodis.
            """, box: "14/15"),
    ])
    func letterOrSlash(_ sample: BoxCase) {
        #expect(Self.box(of: sample.note) == sample.box)
    }

    @Test("A longer box is read as it was, and a remark's box is not the document's", arguments: [
        // The stop ends the sentence.
        BoxCase(document: "frus1945-50Intel d136", note: """
            Source: National Archives and Records Administration, RG 59, Records of the Department of State, Records of the Office \
            of the Assistant Secretary for Administration—Subject Files, 1944–47: Lot 53 D 28, Special Assistant for Research and \
            Intelligence, Box 19. Secret.
            """, box: "19"),
        BoxCase(document: "frus1945-50Intel d12", note: """
            Source: National Archives and Records Administration, RG 80, General Records of the Department of the Navy, Records of \
            Secretary of the Navy James Forrestal 1940–1947, General Correspondence 1944–1947, 80–1–19, Box 129. No classification \
            marking.
            """, box: "129"),
        BoxCase(document: "frus1969-76ve04 d28", note: """
            Source: National Archives, RG 59, Central Files 1967–69, POL 7 IRAN. Secret. The letter is a true copy of the original \
            in the Washington National Records Center, OSD Files, FRC 330–75–089, Box 74, Iran 1969, 091.112.
            """, box: nil),
        // Constructed: no volume prints an ordinal after the word.
        BoxCase(document: "an ordinal", note: """
            Source: National Archives, RG 84, Moscow Embassy Files, Box 3rd drawer. Secret.
            """, box: nil),
    ])
    func longerBoxes(_ sample: BoxCase) {
        #expect(Self.box(of: sample.note) == sample.box)
    }
}
