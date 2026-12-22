// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
@testable import SourceNoteKit

// MARK: - SourceNoteOpeningTests

/// A document is filed by where its source note begins, not by an archive that a later remark names (the owner's answer
/// 796, index version 81).
///
/// An editor's remark often says where a copy of the document is, or a related paper. The rules for the CIA, the Central
/// Foreign Policy File and the National Archives used to search the whole note, so the remark's archive became the
/// document's: 1,487 documents in 198 volumes changed archive with this rule. The box, the lot and the end of a
/// collection's name came from a remark in the same way.
///
/// Every note below is copied from its volume. One marked "cut" ends before a remark that names no archive.
///
/// Version history:
///   1.0 — 2026-12-22 (L171, the owner's answer 796)
@Suite("The opening of a source note")
struct SourceNoteOpeningTests {

    private let parser = SourceNoteParser()

    /// The box a National Archives note gives.
    private func box(_ note: String) -> String? {
        if case .naraCollection(_, _, _, let box) = parser.parse(note) { return box }
        return nil
    }

    // MARK: - The archive

    @Test("A document is filed by the archive its note opens with, whatever a remark names", arguments: [
        // frus1964-68v19 d513: filed in the Central Files until version 81
        ("Source: Johnson Library, President’s Appointment File. Secret; Exdis. The Department of State record copy of this memorandum is dated November 8 and indicates it was drafted by Battle on November 7. An attached note states that Rusk took the memorandum to the President on November 8. (National Archives and Records Administration, RG 59, Central Files 1967–69, POL 7 JORDAN) He presumably took it with him when he attended the President’s lunch meeting at 1 p.m. that day. The Middle East situation at the United Nations and plans for the meeting with Hussein were on the agenda. (Johnson Library, National Security File, Rostow Files, Meetings with the President)",
         "Johnson Library | President’s Appointment File"),
        // frus1969-76v29 d281: the same
        ("Source: National Archives, Nixon Presidential Materials, NSC Files, Box 593, Country Files, Middle East, Greece, Vol. I. Secret; Exdis. Another copy is ibid., RG 59, Central Files 1970–73, POL 15–1 GREECE.",
         "Nixon Presidential Materials | NSC Files"),
        // frus1969-76ve06 d228: filed in the Central Foreign Policy File
        ("Source: Library of Congress, Manuscript Division, Kissinger Papers, Box CL 234, Geopolitical Files, Sudan. Confidential; Exdis. Airgram A-29 from Khartoum, April 7, is located in the National Archives, RG 59, Central Policy Files, 1975, P750067–1497.",
         "Library of Congress | Manuscript Division"),
        // frus1981-88v24 d275: the same
        ("Source: Reagan Library, Frank Carlucci Papers (SecDef), Subject: Meetings 03/29/88–04/02/88. Secret. A shorter version of the meeting is in telegram ToSec 60114/104618, April 3. (Department of State, Central Foreign Policy File, Electronic Telegrams, D880284–0069)",
         "Reagan Library | Frank Carlucci Papers"),
        // frus1977-80v28 d75: filed at the CIA, whose name is a folder’s here
        ("Source: Carter Library, National Security Affairs, Brzezinski Material, Agency File, Box 2, Central Intelligence Agency, 9/77–3/78. Secret.",
         "Carter Library | National Security Affairs"),
        // frus1955-57v26 d178: filed at the CIA
        ("Source: Department of State, INR – NIE Files. Secret. According to a note on the cover sheet, NIE 11–3–56 was submitted by the Director of Central Intelligence, and the Central Intelligence Agency and the Departments of State, the Army, the Navy, and the Air Force participated in its preparation.",
         "Series | Department of State, INR – NIE Files"),
        // frus1955-57v07 d217, cut: filed at the CIA; a comma stands before the marking
        ("Source: Department of State, INR – NIE Files, Secret. National Intelligence Estimates were high-level interdepartmental reports appraising foreign policy problems. NIE s were drafted by officers from those agencies represented on the Intelligence Advisory Committee (IAC), discussed and revised by interdepartmental working groups coordinated by the Office of National Estimates of the Central Intelligence Agency (CIA), approved by the IAC,",
         "Series | Department of State, INR – NIE Files"),
        // frus1945-50Intel d29: filed at the CIA
        ("Source: National Archives and Records Administration, RG 263, Records of the Central Intelligence Agency, Troy Papers, Box 10, Folder 73. Secret.",
         "RG 263 | Records of the Central Intelligence Agency"),
        // frus1977-80v26 d33: filed at the CIA
        ("Source: National Archives, RG 59, Central Foreign Policy File, D780256–0548. Secret; Immediate; Exdis. Also sent Immediate to the National Security Council, the Secretary of Defense, the Joint Chiefs of Staff, the Central Intelligence Agency, and the National Aeronautics and Space Administration.",
         "Central Foreign Policy File | D780256–0548"),
        // frus1961-63v23 d141: filed at the CIA
        ("Source: Department of State, Central Files, POL CAMB–US. Secret; Immediate; Limit Distribution. Passed to the White House, Office of the Secretary of Defense, and the Central Intelligence Agency and repeated to CINCPAC.",
         "Central Files | POL CAMB–US"),
        // frus1961-63v07 d201: filed at the CIA
        ("Source: Department of State, Secretary’s Memoranda of Conversation: Lot 65 D 330. Secret. Drafted by Gathright and approved in S on August 16. McCone also wrote a memorandum for the record of this meeting, July 26. (Central Intelligence Agency, DCI Memos for Record 4/7/62-8/21/62) See the Supplement.",
         "Lot 65D330 | no file"),
        // frus1969-76ve12 d333: filed in the Central Foreign Policy File
        ("Source: National Archives, RG 59, Transcripts of Secretary of State Kissinger’s Staff Meetings, 1973–1977, E5177, Box 6. Secret. Telegram 1667, February 6, from Manila describes GOP weapons requests. (National Archives, Record Group 59, Central Foreign Policy Files) Telegram 2806, March 5, from Manila reports on the successful fulfillment of most of the GOP requests. (Ibid.)",
         "RG 59 | Transcripts of Secretary of State Kissinger’s Staff Meetings"),
        // frus1977-80v12 d311: the same
        ("Source: National Archives, RG 59, Office Files of Marshall D. Shulman, Special Advisor to the Secretary on Soviet Affairs, 1977–1981, Lot 81D109, untitled folder. No classification marking. Text of the letter was transmitted in telegram 228778 to Moscow, August 27. (National Archives, RG 59, Central Foreign Policy File, P910096–1978, N800009–0271)",
         "RG 59 | Office Files of Marshall D. Shulman | Lot 81D109"),
        // frus1981-88v24 d238: the same
        ("Source: Department of State, Executive Secretariat, S/S Records, 1985 Nodis Memorandums: Lot 94D92, Exdis April 1985. Confidential; Exdis. The Department transmitted the message in telegram 112936 to Rabat, April 13. (Department of State, Central Foreign Policy File, Electronic Telegrams, D850143–0695)",
         "Lot 94D92 | no file"),
        // frus1958-60v16 d187: filed in Record Group 330
        ("Source: Department of State, Central Files, 751J.5– MSP /7–2258. Secret. A copy of this letter in the Washington National Records Center, RG 330, OSD / ISA Files: FRC 62 A 1698, 334 MAAG Laos, identifies Colonel Bingham as the drafter.",
         "Central Files | 751J.5 MSP /7–2258"),
        // frus1958-60v08 d57: the same
        ("Source: Department of State, State- JCS Meetings: Lot 61 D 417, vol. VI. Top Secret. Prepared by the Department of State and not cleared with the Department of Defense. The meeting was held at the Pentagon. A less-detailed memorandum for the record of this meeting is in Washington National Records Center, RG 330, OASD/ISA Files: FRC 62 A 1698, 092 Germany.",
         "Lot 61D417 | no file"),
        // frus1969-76ve10 d106: filed in the Central Files
        ("Source: Department of State, INR/IL Historical Files, Box 19, Bolivia, 1973–1980. Secret; Sensitive; Eyes Only. Siracusa sent a letter with a similar argument to Meyer on July 14. (National Archives, RG 59, Central Files, POL 23–9 BOL)",
         "Series | Department of State, INR/IL Historical Files"),
        // frus1961-63v07 d141: filed at the Kennedy Library
        ("Source: Department of State, Central Files, 600.0012/3-162. Secret. Drafted by Spiers and approved in S on March 3. Other accounts of this meeting are in Seaborg, Journal, vol. 3, and in a memorandum for the record by Kaysen, March 1, in the Kennedy Library, National Security Files, Kaysen Series, Disarmament, Basic Memoranda 2/62-4/62.",
         "Central Files | 600.0012/3-162"),
        // frus1981-88v01 d174: filed under the lot of its remark
        ("Source: Department of State Bulletin, December 1983, pp. 26–30. All brackets are in the original. Dam spoke before the International House at the University of Chicago. In a note dictated on October 31, Dam recalled: “I was in Chicago this morning to give a speech on U.S. -Soviet affairs before the 50th Anniversary International House Conference at the University of Chicago on the Soviet Union. It was the first Administration speech on U.S. -Soviet relations since the KAL shootdown, and as a result, it was a somewhat difficult speech to craft. But a lot of work was done on it, and I imposed on the process an outline and a set of ideas which the EUR Bureau did a good job of developing into a polished speech with the help of Gary Edson, who is a superb craftsman, and Jim Timbie, who knows an enormous amount about security issues.” (Department of State, D Files, Deputy Secretary Dam’s Official Files: Lot 85D308, Personal Notes of Deputy Secretary— Kenneth W. Dam —Oct. 1983–Sept. 1984)",
         "A published source"),
    ])
    func theArchiveIsTheOpenings(note: String, place: String) {
        #expect(parser.place(note) == place)
    }

    @Test("The Nixon materials are known by the names the volumes misprint", arguments: [
        // frus1969-76v06 d174: “Files”, in 4 notes
        ("Source: National Archives, Nixon Presidential Files, NSC Files, NSC Institutional Files (H-Files), Box H–071, WSAG Meeting, Laos, January 26, 1970. Secret; Sensitive. Sent for action.",
         "Nixon Presidential Materials | NSC Files"),
        // frus1969-76v06 d201, cut: “Material”, in 12
        ("Source: National Archives, Nixon Presidential Material, NSC Files, Box 852, For the President’s File—Vietnam Negotiations, Sensitive, Camp David, Vol. III. Top Secret; Sensitive; Exclusively Eyes Only.",
         "Nixon Presidential Materials | NSC Files"),
        // frus1969-76v24 d61: “Material”, with the Joint Chiefs’ records in a remark
        ("Source: National Archives, Nixon Presidential Material, NSC Files, NSC Institutional Files (H-Files), Box H-112, Senior Review Group, SRG Minutes (Originals) 1971. Secret. The meeting was held in the White House Situation Room. The Assistant Secretary of Defence— office prepared a memorandum for the record on the SRG meeting; the memorandum and the Talking Paper prepared for Packard and Moorer are ibid., RG 218, Records of the Joint Chiefs of Staff, Records of Admiral Thomas Moorer, Box 125, Misc. File, SRG, VP Minutes.",
         "Nixon Presidential Materials | NSC Files"),
        // frus1969-76v17 d33, cut: “Presidental”
        ("Source: National Archives, Nixon Presidental Materials, NSC Files, Box 710, Country Files, Europe, USSR, Vol. V. Secret.",
         "Nixon Presidential Materials | NSC Files"),
        // frus1969-76v32 d49, cut: “President”
        ("Source: National Archives, Nixon President Materials, NSC Files, Box 840, ABM – MIRV, ABM System, Vol. III, Memos and Misc., January–March 1970. Secret.",
         "Nixon Presidential Materials | NSC Files"),
        // frus1969-76v35 d15: “NixonPresidential”
        ("Source: National Archives, NixonPresidential Materials, NSC Files, Box 1026, Presidential/HAK MemCons, MemCons—Presidential/HAK, January–March 1973. Secret; Nodis. All brackets, except for those added by the editor to indicate omissions in the text, are in the original. The meeting was held in the Cabinet Room of the White House. The memorandum of conversation incorrectly lists the date of the meeting as March 18. It was actually held on May 18, according to the President’s Daily Diary. (Ibid., White House Central Files)",
         "Nixon Presidential Materials | NSC Files"),
        // frus1969-76ve05p1 d114: “Nixon ʼs”
        ("Source: National Archives, Nixon ʼs Presidential Materials, NSC Files, Box 10, Presidentʼs Daily Briefs. Top Secret; Sensitive. Sent for information. Tab A is not published.",
         "Nixon Presidential Materials | NSC Files"),
    ])
    func aMisprintedNixonName(note: String, place: String) {
        #expect(parser.place(note) == place)
    }

    @Test("The Bush Library has one name", arguments: [
        // frus1981-88v16 d485: printed in full, and cut to “Bush Library” until version 81
        ("Source: George H.W. Bush Library, Bush Vice Presidential Records, Office of National Security Affairs, Donald P. Gregg Files, OA/ID 19874–015, Country Files, Venezuela–1988. Secret; Immediate. Printed from a copy that indicates the original was received in the White House Situation Room. An unknown hand wrote “GOOD VIBES!” in the right-hand margin.",
         "George H.W. Bush Library | Bush Vice Presidential Records"),
        // frus1981-88v24 d27: a space between the initials
        ("Source: George H. W. Bush Library, Vice Presidential Records, Vice Presidential Daily Files, OA/ID 20652. Secret; Eyes Only; Via Privacy Channel. Printed from a copy that indicates the original was received in the White House Situation Room.",
         "George H.W. Bush Library | Vice Presidential Records"),
        // frus1989-92v31 d134
        ("Source: Bush Library, George H.W. Bush Presidential Records, National Security Council, Gordon Files, Subject Files, OA/ID CF01657–027, Moscow—Follow-up—May 1990. Secret.",
         "George H.W. Bush Library | George H.W. Bush Presidential Records"),
    ])
    func theBushLibrary(note: String, place: String) {
        #expect(parser.place(note) == place)
    }

    @Test("The Army's history center has one name", arguments: [
        // frus1955-57v01 d271
        ("Source: Center of Military History, O’Daniel Papers. Secret.",
         "Center of Military History | O’Daniel Papers"),
        // frus1964-68v06 d122: unrecognized until version 81, as the next two were
        ("Source: U.S. Army Center of Military History, William C. Westmoreland Papers, Eyes Only Message File, 1 Mar-31 Mar 1968. Secret; Eyes Only; Immediate. Repeated to Sharp.",
         "Center of Military History | William C. Westmoreland Papers"),
        // frus1964-68v27 d222
        ("Source: Center for Military History, Westmoreland Papers, Message Files, COMUSMACV, 1 Dec-31 Dec 1967. Top Secret; Limit Distribution; Noforn. Repeated to CINCPAC for Admiral Sharp.",
         "Center of Military History | Westmoreland Papers"),
        // frus1964-68v07 d197
        ("Source: U.S. Army Center for Military History, DepCORDS/ MACV Papers, Pacification Program (Planning): 1968. Confidential. Copies were sent to Bunker, Abrams, and Colby.",
         "Center of Military History | DepCORDS/ MACV Papers"),
    ])
    func theArmysHistoryCenter(note: String, place: String) {
        #expect(parser.place(note) == place)
    }

    // MARK: - The series, the box, the lot and the file

    @Test("A National Archives note takes its series, its box and its lot from the opening", arguments: [
        // frus1969-76ve04 d28: Box 74 is the copy’s
        ("Source: National Archives, RG 59, Central Files 1967–69, POL 7 IRAN. Secret. The letter is a true copy of the original in the Washington National Records Center, OSD Files, FRC 330–75–089, Box 74, Iran 1969, 091.112.",
         "RG 59 | Central Files 1967–69"),
        // frus1969-76v21 d165: Box 774 is the memorandum’s
        ("Source: National Archives, RG 59, Central Files 1970–73, POL CHILE–US. Secret; Priority; Exdis. This telegram was brought to Kissinger’s attention by a memorandum from Vaky, October 28. (Ibid., Nixon Presidential Materials, NSC Files, Box 774, Country Files, Latin America, Chile, Vol. II)",
         "RG 59 | Central Files 1970–73"),
        // frus1961-63v07 d95: the lot is the other copy’s
        ("Source: Washington National Records Center, RG 330, OSD Files: FRC 65 A 3464, Atomic 400.112, 8 Apr 61 (Jun-Nov 61). Top Secret. Another copy is in Department of State, Presidential Correspondence: Lot 66 D 204, Macmillan - Kennedy 1960-1961.",
         "RG 330 | OSD Files: FRC 65 A 3464"),
        // frus1958-60v01 d240: its marking made the name too long to read
        ("Source: Washington National Records Center, RG 330, Lansdale Papers: FRC 63 A 1803; Vietnam Correspondence 1960. Secret.",
         "RG 330 | Lansdale Papers: FRC 63 A 1803; Vietnam Correspondence 1960"),
        // frus1969-76ve01 d6: “. Secret.” ran into the name
        ("Source: National Archives, RG 59, Lot File: 74D 164. Secret.",
         "RG 59 | Lot File: 74D 164"),
        // frus1969-76ve01 d307: the file number is no part of the name
        ("Source: National Archives, RG 59, Central Files 1970-73. SCI 41 ECE. Confidential.",
         "RG 59 | Central Files 1970-73"),
        // frus1951-54Iran d341, cut: nor is this one
        ("Source: National Archives, RG 59, Central Files 788.00/10–3053. Secret; Security Information. Received November 15. The despatch was drafted by Melbourne.",
         "RG 59 | Central Files"),
        // frus1964-68v10 d145: “FR 330” is a misprint for FRC 330; it was filed in Record Group 218
        ("Source: Washington National Records Center, OASD/ ISA Files: FR 330 70 A 6648, 384 1966 Jan-. Secret. Drafted by Commander Morris on November 1 and rewritten on November 16. An attached November 17 memorandum from McNamara to the JCS notes that the letter reflected the principal points made in JCSM –637–66 and offered “to discuss the draft policy with you at your convenience, if you wish.” A copy of JCSM –637–66, “Chemical and Biological Warfare Policy,” October 3, is in the National Archives and Records Administration, RG 218, JCS Files, 3260 (10 Dec 64) S.2 IR 2095.",
         "RG 330 | no series"),
        // frus1964-68v15 d141: the opening prints its record group in parentheses
        ("Source: National Archives and Records Administration, Gift Collection (Record Group 200), Papers of Robert S. McNamara, Memoranda of Conversation, Germany, vol. 2, sec 1, tab 103. Secret. Drafted by McNamara.",
         "RG 200 | no series"),
    ])
    func theSeriesTheBoxAndTheLotAreTheOpenings(note: String, place: String) {
        #expect(parser.place(note) == place)
        #expect(box(note) == nil)
    }

    /// The control for the test above: a box the opening prints is still read (`frus1945-50Intel` d29).
    @Test("A box in the opening is the document's")
    func aBoxInTheOpening() {
        #expect(box("Source: National Archives and Records Administration, RG 263, Records of the Central Intelligence Agency, Troy Papers, Box 10, Folder 73. Secret.") == "10")
    }

    @Test("A lot and its file, or a CIA job number, come from the opening", arguments: [
        // frus1955-57v05 d106: Lot 60 D 627 until version 81
        ("Source: Department of State, CFM Files, Lot M–88, Box 170. Secret. A summary of the conversation was transmitted in Secto 4 from Paris, May 7. (Ibid., Conference Files: Lot 60 D 627, CF 448)",
         "Lot M88 | Box 170"),
        // frus1958-60v08 d501: Lot 64 D 560
        ("Source: Department of State, Presidential Correspondence: Lot 66 D 204. Secret; Niact. Repeated to Bonn. A copy of the German text, classified top secret, is ibid., Conference Files: Lot 64 D 560, CF 1402.",
         "Lot 66D204 | no file"),
        // frus1969-76v29 d374: its file read “Box 592”, which is at the Nixon materials
        ("Source: Department of State, Cyprus Desk Files: Lot 75 D 41, Pol 1. Secret; Exdis. The memorandum was prepared by Boyatt. A note on the first page reads: “Hold for Sisco. Do not send.” Sisco wrote: “I agree with recds—JJS. An attached note text reads: “JJS—For your use in orally briefing the Secretary—Roger Long.” The memorandum was concurred in by Pugh, Churchill, and Davies. A summary of the information in this memorandum was forwarded to Kissinger in a July 30 memorandum from Eliot. (National Archives, Nixon Presidential Materials, NSC Files, Box 592, Country Files—Middle East, Cyprus, Vol. I Jan 1969–June 30, 1974)",
         "Lot 75D41 | no file"),
        // frus1951v02 d16: a remark follows the folder’s title with no stop between
        ("L/UNA Files, Lot 62 D 205, “Passports; Procedures & Standards” The L/UNA files are the working files of the Office of the Assistant Legal Adviser for United Nations Affairs, and are organized on an alphabetical subject basis. Documents in this compilation which carry the sole caption “L/UNA Files” are located in a folder entitled “Hdqtrs Agreement: Immigration (McCarran Act; Int. Sec. Act; Visas), Sec. 11 (secept 11 (4))—Sec. 14.”",
         "Lot 62D205 | no file"),
        // frus1977-80v24 d178: Job 80M01542R is a memorandum’s
        ("Source: Central Intelligence Agency, History Staff Files, “Brazil: Short-Term Prospects for the New Administration,” NI IIM 78-10023. Secret; [handling restriction not declassified]. Prepared in the Central Intelligence Agency; drafted under the auspices of the Acting NIO for Latin America by the Office of Regional and Political Research and the Office of Economic Research, CIA; coordinated with the Departments of State, Defense, and Treasury. Forwarded to Vance on November 20 under covering memorandum from Turner, who wrote that it “responds to the question you raised with me in our conversation on 9 November.” Turner also wrote at the bottom of the memorandum, “The one page of ‘Key Judgments’ on page 2 summarizes the policies we believe Figueiredo will follow.” (Central Intelligence Agency, Office of the Director of Central Intelligence, Job 80M01542R, Box 2, Folder 62)",
         "CIA | no job number"),
    ])
    func theLotIsTheOpenings(note: String, place: String) {
        #expect(parser.place(note) == place)
    }

    @Test("A collection's name ends where the citation ends", arguments: [
        // frus1955-57v20 d144: “. Top Secret.” ran into the name
        ("Source: Eisenhower Library, Sp. Asst. for Nat. Sec. Affairs Records. Top Secret.",
         "Eisenhower Library | Sp. Asst. for Nat. Sec. Affairs Records"),
        // frus1945-50Intel d77: the same
        ("Source: Truman Library, Papers of J. Anthony Panuch. Top Secret.",
         "Truman Library | Papers of J. Anthony Panuch"),
        // frus1955-57v02 d315, cut: “Extract.” stands before the marking
        ("Source: Eisenhower Library, Dulles Papers. Extract. Top Secret. Drafted by Bohlen.",
         "Eisenhower Library | Dulles Papers"),
        // frus1964-68v31 d490: no marking the parser knows; filed in Record Group 59 for its remark
        ("Source: Johnson Library, Tom Johnson Meeting Notes. Literally Eyes Only. Drafted by Tom Johnson. The meeting was scheduled as a substitute for the Tuesday luncheon meeting. (Rostow to Rusk, July 18, 11:25 a.m.; National Archives and Records Administration, RG 59, Rusk Files: Lot 72 D 192, Telephone Calls 7/1/67–7/24/67)",
         "Johnson Library | Tom Johnson Meeting Notes"),
        // frus1958-60v02 d188: the sentence’s stop
        ("Source: Eisenhower Library, Whitman Files. A copy was given to Goodpaster.",
         "Eisenhower Library | Whitman Files"),
    ])
    func aNameEndsWithTheCitation(note: String, place: String) {
        #expect(parser.place(note) == place)
    }

    // MARK: - What stays

    /// The opening is read alone only where it names a place. These notes open with a summary, a title or an account, and
    /// say where the document is at the end. Each is filed as it was before version 81.
    @Test("A note that opens with a summary is filed by its end", arguments: [
        // frus1958-60v03mSupp d15
        ("Source: “Continental Defense.” Top Secret. 12 pp. NARA, RG 59, S/P – NSC Files: Lot 62 D 1, Continental Defense.",
         "Lot 62D1 | no file"),
        // frus1958-60v03mSupp d155: its summary names the Department of State
        ("Source: Department of State- OCB relationship, nuclear test ban negotiations. Confidential. 2 pp. Eisenhower Library, Whitman File, DDE Diaries.",
         "Eisenhower Library | Whitman File"),
        // frus1958-60v03mSupp d1: its summary names the Department of Defense
        ("Source: State of the Union message; Department of Defense budget. Confidential. Extracts—5 pp. Eisenhower Library, Whitman File, DDE Diaries.",
         "Eisenhower Library | Whitman File"),
        // frus1958-60v03mSupp d39
        ("Source: Agenda item 1: Measures To Carry Out the Concept of Shelter; Agenda item 3: Proposed Reorganization of the Department of Defense. Top Secret; Eyes Only. Extracts—15 pp. Eisenhower Library, Whitman File, NSC Records. Drafted on March 28.",
         "Eisenhower Library | Whitman File"),
        // frus1952-54v15p1 d15: “Department of State” is in its prose
        ("Secretary’s Daily Meetings, As of Jan. 28, 1952, Secretary of State Acheson set up a dual system of staff meetings: small meetings held Monday, Wednesday, and Friday at 9:30 a.m. in his office attended by Department of State personnel he specifically designated to be present at that particular meeting (usually from 7 to 15 persons) and large staff meetings, held Tuesday and Thursday at 9:30 a.m., at which a regular group of principal officers of the Department of State (about 25 in number) or their deputies were present. This system replaced daily meetings with the Secretary of State as well as the Under Secretary’s meetings, both of which had proved unsatisfactory. The same persons who had attended the Under Secretary’s meeting now attended the Tuesday and Thursday meetings, which were officially designated “Secretary’s Staff Meetings”. After the small meetings in the Secretary’s office, the Executive Secretariat prepared short memoranda of conversation (of which the source text is one) in summary form with extremely limited distribution. The Executive Secretariat also prepared informal summary notes of the large staff meetings, which had no official status and no directive authority. These notes, often more informative than the short summaries of the small meetings, were given wider distribution. lot 58 D 609",
         "Lot 58D609 | no file"),
    ])
    func anAbstractIsFiledByItsEnd(note: String, place: String) {
        #expect(parser.place(note) == place)
    }

    /// C. D. Jackson's initials are printed "CD.", with no marking after them.
    @Test("A stop after initials doesn't cut a name")
    func initialsAreNotTheEnd() {
        #expect(parser.place("Source: Eisenhower Library, CD. Jackson Papers, Time File—Log 1955.") == "Eisenhower Library | CD. Jackson Papers")
        #expect(parser.place("Photostatic copy obtained from the Franklin D. Roosevelt Library, Hyde Park/N.Y.") == "Roosevelt Library | Hyde Park/N.Y.")
    }

    // MARK: - The opening itself

    @Test("The opening runs to the marking, or else to the end of the first sentence", arguments: [
        // frus1945-50Intel d77
        ("Source: Truman Library, Papers of J. Anthony Panuch. Top Secret.",
         "Source: Truman Library, Papers of J. Anthony Panuch."),
        // frus1969-76ve01 d112, cut: a stop inside the citation
        ("Source: National Archives. RG 59, Central Files 1970-73, POL 23-8. Confidential. Drafted by Armitage and cleared by De Palma, Bettauer, and Meyer.",
         "Source: National Archives. RG 59, Central Files 1970-73, POL 23-8."),
        // frus1955-57v02 d315, cut
        ("Source: Eisenhower Library, Dulles Papers. Extract. Top Secret. Drafted by Bohlen.",
         "Source: Eisenhower Library, Dulles Papers."),
        // frus1951v02 d16, cut
        ("L/UNA Files, Lot 62 D 205, “Passports; Procedures & Standards” The L/UNA files are the working files of the Office of the Assistant Legal Adviser for United Nations Affairs,",
         "L/UNA Files, Lot 62 D 205, “Passports; Procedures & Standards”"),
        // frus1958-60v02 d188
        ("Source: Eisenhower Library, Whitman Files. A copy was given to Goodpaster.",
         "Source: Eisenhower Library, Whitman Files."),
        // frus1946v09 d57: a stop before the lot
        ("Marshall Mission Files. Lot 54–D270",
         "Marshall Mission Files. Lot 54–D270"),
        // frus1951v02 d210: and before the box
        ("CFM Files. Lot M 88. Box 159",
         "CFM Files. Lot M 88. Box 159"),
        // frus1955-57v05 d155
        ("Source: Eisenhower Library, CD. Jackson Papers, Time File—Log 1955.",
         "Source: Eisenhower Library, CD. Jackson Papers, Time File—Log 1955."),
    ])
    func theOpening(note: String, opening: String) {
        #expect(SourceNoteParser.opening(of: note) == opening)
    }
}

extension SourceNoteParser {
    /// Where a note files its document, in one line, so that a failure shows what the parser did instead.
    func place(_ note: String) -> String {
        switch parse(note) {
        case .centralFiles(_, let file): return "Central Files | \(file ?? "no file")"
        case .cfpfFile(let film): return "Central Foreign Policy File | \(film ?? "no film number")"
        case .lotFile(_, let lot, let file): return "Lot \(SourceNoteParser.lotFileNorm(lot)) | \(file ?? "no file")"
        case .presidentialLibrary(let library, let collection, _): return "\(library) | \(collection)"
        case .naraCollection(let group, let series, let lot, _):
            return "RG \(group) | \(series ?? "no series")\(lot.map { " | Lot \(SourceNoteParser.lotFileNorm($0))" } ?? "")"
        case .ciaCollection(let job, _, _): return "CIA | \(job ?? "no job number")"
        case .namedFileSeries(let series, _): return "Series | \(series)"
        case .foreignGovernmentArchive: return "A foreign archive"
        case .previouslyPublished: return "A published source"
        case .unrecognized: return "Unrecognized"
        }
    }
}
