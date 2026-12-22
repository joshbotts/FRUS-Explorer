// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
@testable import SourceNoteKit

// MARK: - ForeignArchiveTests

/// A foreign government's archive is known by its own name, and a National Archives note with no record group is a series
/// that archive holds (the owner's answer 796, index version 81).
///
/// The rule for foreign archives looked for "Archiv" in any word, so "National Archives" matched it wherever a note printed
/// no record group. Of the 74 documents it filed under a foreign archive, 67 cite an American one.
///
/// Every note below is copied from its volume. One marked "cut" ends before more of its remarks.
///
/// Version history:
///   1.0 — 2026-12-22 (L171, the owner's answer 796)
@Suite("Foreign archives, and series the National Archives holds")
struct ForeignArchiveTests {

    private let parser = SourceNoteParser()

    /// What must stay: the notes that do cite one, by each of the three names the volumes print.
    @Test("A foreign archive is known by its own name", arguments: [
        // frus1951-54Iran d181, cut
        ("Source: British National Archives, General Correspondence of the Foreign Office, FO 371/104565. Secret; Security Information.",
         "A foreign archive"),
        // frus1951-54Iran d281, cut
        ("Source: British National Archives, FO 371/104570. Secret; Security Information.",
         "A foreign archive"),
        // frus1961-63v06 d93, cut
        ("Source: Russian Ministry of Foreign Affairs, Department of History and Records. Secret. The Department of History and Records made the Russian text available to the Department of State in September 1995; the text was translated by Senior Foreign Service Officer Michael Joyce.",
         "A foreign archive"),
        // frus1961-63v13 d315
        ("Source: Italian Foreign Ministry Files. Secret. The source text is a 1993 Italian Foreign Ministry translation. A similar Department of State translation is in Department of State, Presidential Correspondence: Lot 66 D 204, Italy.",
         "A foreign archive"),
    ])
    func aForeignArchive(note: String, place: String) {
        #expect(parser.place(note) == place)
    }

    @Test("A National Archives note with no record group is a series that archive holds", arguments: [
        // frus1955-57v12 d306
        ("Source: National Archives and Records Administration, JCS Records, CCS.092 Iran (4–23–48). Top Secret.",
         "Series | National Archives, JCS Records"),
        // frus1955-57v13 d127, cut
        ("Source: National Archives and Records Service, JCS Records, CCS 092 (8–22–46)(2) Sec. 29. Secret. Transmitted by the Joint Strategic Plans Committee to the Joint Chiefs of Staff on May 8.",
         "Series | National Archives, JCS Records"),
        // frus1958-60v01 d103
        ("Source: National Archives and Records Services, JCS Records, CCS 99, 9155.3/4060 (15 Feb 60). Secret. Repeated for information to JCS, DA, CINCUSARPAC, CHMAAG Vietnam, and the Embassy in Vietnam.",
         "Series | National Archives, JCS Records"),
        // frus1961-63v07-09mSupp d239: an abstract, whose citation is at its end
        ("JCS recommendations on “Central War Offensive Forces, Program Package I.” Top Secret. 3 pp. National Archives and Records Administration, JCS Records, JMF 7000 General (6 May 61), Sec. 3.",
         "Series | National Archives, JCS Records"),
        // frus1955-57v13 d238: the Central Files’ file is a copy’s
        ("Source: National Archives and Records Service, JCS Records, CCS 381 Saudi Arabia (2–7–41) Sec. 11. Top Secret. A copy of the memorandum is in Department of State, Central Files, 711.56386A/7–656.",
         "Series | National Archives, JCS Records"),
        // frus1981-88v11 d134
        ("Source: National Archives, PROFS system, Reagan Administration. Secret. Copied to Mahley, Brooks, and Kraemer.",
         "Series | National Archives, PROFS system"),
        // frus1981-88v41 d218
        ("Source: National Archives, Collection RR– NSC, Numbered National Security Policy Papers 1981–1989, National Security Study Directives (NSSDs), 01/20/1981–1/20/1989 (accessed online). Secret.",
         "Series | National Archives, Collection RR– NSC"),
        // frus1969-76ve05p1 d312
        ("Source: National Archives, NSC Institutional Files, NSSM Files, NSSM 115. Secret. Prepared by the NSC Interdepartmental Group for Africa. Pages 1–11 only are published.",
         "Series | National Archives, NSC Institutional Files"),
        // frus1969-76v27 d154, cut
        ("Source: National Archives, National Security Adviser, Presidential Country Files for Middle East and South Asia, Box 14, Iran—State Department Telegrams, To SECSTATE–EXDIS (2). Secret; Immediate; Exdis.",
         "Series | National Archives, National Security Adviser"),
        // frus1952-54v01p2 d343: no “Source:”
        ("National Archives, SFRC Records, Bricker Amendment Working File",
         "Series | National Archives, SFRC Records"),
    ])
    func aSeriesTheNationalArchivesHolds(note: String, place: String) {
        #expect(parser.place(note) == place)
    }

    /// Source Explorer names the holder. The shared list has no collection for such a series, since its leading words are the
    /// holder's name, and every one would join a collection called "National Archives".
    @Test("Such a series names its holder and keys no collection")
    func itsHolder() {
        let note = "Source: National Archives, PROFS system, Reagan Administration. Secret. Copied to Mahley, Brooks, and Kraemer." // frus1981-88v11 d134
        #expect(SourceNoteParser.namedSeriesHolder(ofSeriesName: "National Archives, PROFS system") == "National Archives")
        #expect(CollectionKeying.identity(of: parser.parse(note), note: note) == nil)
    }

    @Test("An American archive that isn't the National Archives keeps its own name", arguments: [
        // frus1969-76ve11p2 d1: the National Archives is in its remark
        ("Source: National Security Council, Nixon Administration Intelligence Files, Subject Files A–I, 5 February 1973. Secret; Sensitive; Eyes Only. A copy was sent to Meyer. Forwarded to Jorden by Ratliff under a covering memorandum, February 5, in which Ratliff suggested that CIA’s memorandum be placed in the 40 Committee files and not forwarded to Kissinger. Jorden concurred. In a March 2 letter to the President, Ambassador Lodge stated he had “steadfastly remained aloof” in the election. (National Archives, Nixon Presidential Materials, NSC Files, Box 769, Country Files, Latin America, Argentina, 1 September 1971–31 December 1973)",
         "Series | National Security Council, Nixon Administration Intelligence Files"),
        // frus1969-76v28 d137
        ("Source: National Security Council, Ford Administration Intelligence Files, 40 Committee Meetings. Secret; Eyes Only. Prepared on November 15. Ingersoll’s handwritten notes from the meeting are in the National Archives, RG 59, Records of Robert S. Ingersoll, 1972–1976, Lot 76D329, 40 Committee/ HAK Meetings.",
         "Series | National Security Council, Ford Administration Intelligence Files"),
        // frus1964-68v19 d319
        ("Source: National Security Agency, NSA Archives, Accession No. 45981, U.S.S. Liberty Correspondence and Messages, 1965–1968. Secret; Savin.",
         "Series | National Security Agency, NSA Archives"),
        // frus1964-68v19 d285
        ("Source: NSA Archives, PCG, ACC 33824, USS Liberty Incident. Top Secret; Trine.",
         "Series | NSA Archives"),
        // frus1964-68v34 d136: “Archives” alone names no series; a remark’s lot was the document’s
        ("Source: Department of Energy, Archives, Records of the Atomic Energy Commission, Secretariat Files, RD–1 Desalination Program. No classification marking. According to a December 10 memorandum from Pollack to Komer, Rusk sent an identical letter to the Department of the Interior and letters excluding the second paragraph to AID, Bureau of the Budget, and OST. (Department of State, SCI Files: Lot 67 D 132) The State Department position on this issue is discussed in a memorandum from Kretzmann to Llewellyn Thompson plus enclosures, October 28, ibid.: Lot 78 D 483.",
         "Series | Department of Energy, Records of the Atomic Energy Commission"),
        // frus1969-76ve02 d21
        ("Source: Department of Energy Archives, Records of the U.S Atomic Energy Commission, Job 65–42, Seaborg Diary, pp. 101003–101010. Confidential 5/1/69–3",
         "Series | Department of Energy, Records of the U.S Atomic Energy Commission"),
        // frus1964-68v19 d206
        ("Source: Naval Security Group Files, Box 896, USS Liberty Pre-76 Inactive Files, Box 1, U.S.S. Liberty, 5750/4, Chronological Message File. Confidential; Flash. The message was repeated at 1349Z from COMSIXTHFLT to CNO, CINCUSNAVEUR, and CTF 60. Received in the Navy Department at 1402Z. A handwritten note on the telegram states that the message was cancelled by COMSIXTHFLT 081609Z. Prior to that, however, telegram 081440Z from COMSIXTHFLT to the America and the Saratoga directed: “Recall all strikes.” (Naval Historical Center, Operational Archives Branch, U.S.S. Liberty Incident, Message File) Telegram 081645Z from COMSIXTHFLT to USCINCEUR reported that all aircraft from the America and the Saratoga had been recalled and were accounted for. (Ibid.)",
         "Series | Naval Security Group Files"),
        // frus1969-76v40 d140, cut
        ("Source: Dean Gooderham Acheson Papers, Manuscripts and Archives, Yale University Library, Box 68, Folder 173. No classification marking. Drafted by Acheson. No official record of the meeting has been found.",
         "Series | Dean Gooderham Acheson Papers"),
        // frus1969-76v06 d37
        ("Source: Washington National Records Center, OASD/ISA Files, FRC 330 75–0013, Vietnam Task Force, Joint Staff Memos. Top Secret; Sensitive. Laird sent this memorandum to Nixon on March 13, indicating that it contained Wheeler’s observations and recommendations of the trip he and Laird made to Vietnam, March 5–12. (National Archives, Nixon Presidential Materials, NSC Files, Box 70, Vietnam Subject Files, Secretary Laird’s Trip to S. Vietnam, March 5–12, 1969) See Document 38 for Laird’s impressions.",
         "Series | OASD/ISA Files"),
        // frus1955-57v23p2 d230
        ("Source: Washington National Records Center, OASD/ISA Files: FRC 61 B 1672, 471.6 Korea. Top Secret. A covering note to Admiral Radford from General Wentworth, Secretary to the JCS, attached to a copy of this memorandum, indicates that it was derived from JCS 1776/578, “Introduction of 280mm Gun and Honest John into Korea.” (National Archives and Records Administration, RG 218, JCS Records, CCS 383.21 Korea (3–19–45)(2); JCS 1776/578 attached thereto)",
         "Series | OASD/ISA Files"),
        // frus1955-57v01 d392
        ("Source: Michigan State University Archives and Historical Collections, Fishel Papers, Subject Files: VN Pol Leadership. Extracts. Drafted by Fishel.",
         "Michigan State University Archives and Historical Collections | Fishel Papers"),
        // frus1958-60v01 d200
        ("Source: Michigan State University Archives, Hannah Papers, H, Viet Pr. 1960. Personal and Confidential (not a U.S. Government classification).",
         "Michigan State University Archives | Hannah Papers"),
        // frus1969-76v07 d38
        ("Source: National Archives, RG -218, Records of the Chairman, Moorer Diary, July 1970–July 1974. Top Secret.",
         "RG 218 | Records of the Chairman"),
    ])
    func anAmericanArchive(note: String, place: String) {
        #expect(parser.place(note) == place)
    }

    /// The document was printed from a book, a Congressional document or a published diary. The archive in the remark holds
    /// something else.
    @Test("A printed source isn't filed under an archive that a remark names", arguments: [
        // frus1955-57v05 d184
        ("Source: Merchant, Recollections, pp. 29–32. The U.S. Delegation verbatim minutes, USDEL /Verb/2, and the records of decision, CF/DOC /RD/2, for the second plenary are in Department of State, Conference Files: Lot 63 D 123, CF 510.",
         "Unrecognized"),
        // frus1961-63v06 d120
        ("Source: William Manchester, The Death of a President, November 20-November 25, 1963 (New York, 1963), pp. 653-654. No classification marking. The original letter has not been located. The authenticity of the text printed here has been verified by comparing it to the Russian translation in the Department of History and Records of the Russian Ministry of Foreign Affairs. Mrs. Kennedy wrote the following note on a folder in which she presumably put the letter but which is now empty: “Important: Mrs. Lincoln /This is my letter to Khrushchev to be delivered to him by Ambassador Thompson.” (Kennedy Library, President’s Office Files, Countries Series, USSR, Khrushchev Correspondence) According to Manchester, the handwritten letter was forwarded to Khrushchev by McGeorge Bundy after clearance at the Department of State by U. Alexis Johnson. Two undated typed drafts of the letter are at the Johnson Library. On one draft Bundy crossed out several words and added several other words in his hand. These revisions were incorporated in the second typed draft. (Bundy Files, Chron) In the final version, one phrase in the second typed draft was reworded and one sentence added.",
         "Unrecognized"),
        // frus1964-68v11 d1
        ("Source: Glenn T. Seaborg, Journal of Glenn T. Seaborg, Chairman, U.S. Atomic Energy Commission, 1961-1971, Vol. 7, pp. 187-188. No classification marking. Seaborg kept a handwritten journal that he edited into a typescript in 1985. It is the edited, typed version that appears in the published Journal. Of the 25 volumes, plus 3 volumes of appendices, Volumes 7-17 cover the Johnson presidency. Copies of the Journal are available through research libraries and institutions, including the Library of Congress, the National Archives, the Presidential Libraries of Kennedy and Johnson, and the libraries of the University of California at Berkeley and Los Angeles.",
         "Unrecognized"),
        // frus1969-76v14 d3: Haldeman’s diaries
        ("Source: The Haldeman Diaries: Multimedia Edition. No classification marking. The diary is based on Haldeman’s handwritten notes, portions of which are inserted below. The time of the meeting is from the President’s Daily Diary. (National Archives, Nixon Presidential Materials, White House Central Files) Special Assistant to the President, Raymond K. Price, Jr., also prepared notes of this meeting. (Ibid., White House Special Files, President’s Office Files, Box 86, Memoranda for the President, Beginning, October 10, 1971)",
         "Unrecognized"),
        // frus1917-72PubDipv08 d3: a House document
        ("Source: Sixth Annual Report of the U.S. Advisory Commission on International Educational and Cultural Affairs, Letter From the Chairman, the U.S. Advisory Commission on International Educational and Cultural Affairs Transmitting The Sixth Annual Report of the Commission, Pursuant to the Provisions of Public Law 87–256, 91st Congress, 1st Session, House Document No. 91–66, Washington: Government Printing Office, 1969. Additional copies are in the National Archives, Nixon Presidential Materials, NSC Files, Box 405, Subject Files, The United States Advisory Commission on International Educational and Cultural Affairs [Jan.–Mar. ‛69] and ibid., RG 306, Office of Research and Assessment, Library, Archives, Office of the Archivist/Historian, Records Relating to the Advisory Commission on International Educational and Cultural Affairs, 1962–1978, Entry P–138, Box 1. All brackets are in the original. The report is entitled “Is Anyone Listening?” The members of the Commission in 1968 were Smiley, Babbidge, Adams, Moody, Picker, Robinson, Sachar, Scalapino, and Tompkins.",
         "Unrecognized"),
        // frus1969-76v02 d188
        ("Source: 34 Federal Register 5535. Documentation on the formulation of the executive order—including the draft executive order prepared by PFIAB member Frank Lincoln, revisions urged by PFIAB Chairman Maxwell Taylor, and objections raised by Laird and Helms —is in the National Archives, Nixon Presidential Materials, NSC Files, Agency Files, Box 274, President’s Foreign Intelligence Advisory Board—Vol. 1 [1969]. Also see Document 186. Significant differences in E.O. 11460 from E.O. 10938 of May 4, 1961, which it replaced, are footnoted below. E.O. 10938 is in 26 Federal Register 3951.",
         "Unrecognized"),
    ])
    func aPrintedSource(note: String, place: String) {
        #expect(parser.place(note) == place)
    }
}
