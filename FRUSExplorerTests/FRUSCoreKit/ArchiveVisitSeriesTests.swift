// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import Foundation
import Testing
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif

// MARK: - Fixtures

/// A document's source note as a full index at version 81 stores it, with `series` its `series_name`: a National Archives series and
/// its box in one name, as every version of the app before row L182 keyed its target; a library's collection; a lot's box; or an
/// agency's files. A long note's text stops at a sentence's end.
private struct Note {
    let volume: String, document: String, repository: String?, recordGroup: String?, lot: String?, series: String?, era: String, text: String

    init(_ volume: String, _ document: String, rg: String, lot: String? = nil, series: String?, era: String = "structured", _ text: String) {
        (self.volume, self.document, repository, recordGroup) = (volume, document, "National Archives", rg)
        (self.lot, self.series, self.era, self.text) = (lot, series, era, text)
    }

    /// A library's.
    init(_ volume: String, _ document: String, library: String, collection: String, _ text: String) {
        (self.volume, self.document, repository, recordGroup) = (volume, document, library, nil)
        (lot, series, era, self.text) = (nil, collection, "structured", text)
    }

    /// One that cites a lot through the Department of State.
    init(_ volume: String, _ document: String, stateLot lot: String, series: String?, _ text: String) {
        (self.volume, self.document, repository, recordGroup) = (volume, document, "Department of State", "59")
        (self.lot, self.series, era, self.text) = (lot, series, "lot_file", text)
    }

    /// One that cites an agency's own files, which the index gives no repository.
    init(_ volume: String, _ document: String, files: String, _ text: String) {
        (self.volume, self.document, repository, recordGroup) = (volume, document, nil, nil)
        (lot, series, era, self.text) = (nil, files, "named_series", text)
    }

    /// The Central Intelligence Agency's, whose job number the index stores where it stores a lot's, as far as its first space.
    init(_ volume: String, _ document: String, job: String?, _ text: String) {
        (self.volume, self.document, repository, recordGroup) = (volume, document, "Central Intelligence Agency", nil)
        (lot, series, era, self.text) = (job, nil, "structured", text)
    }

    var key: String { "\(volume)/\(document)" }
    /// The key the document's target had in 1.1.1.
    var formerKey: String { "coll|\(repository ?? "")|\(series ?? "")" }
    var record: CollectionGeneratedBlocks.SourceRecord {
        .init(volumeId: volume, documentId: document, repository: repository, recordGroup: recordGroup, lotFile: lot,
              seriesName: series, rawText: text, citationEra: era)
    }
}

/// *Tehran Embassy Files*, in `frus1951-54Iran`: two boxes of 1950–1952 with one number, a box 10 of each of two series, a box of
/// one digit, one of a lot, and one with no years printed.
private enum Tehran {
    static let d42 = Note("frus1951-54Iran", "d42", rg: "84", series: "Tehran Embassy Files, Box 29", "Source: National Archives, RG 84, Tehran Embassy Files, 1950–1952, classified general records,Box 29. Confidential.")
    static let d72 = Note("frus1951-54Iran", "d72", rg: "84", series: "Tehran Embassy Files, Box 29", "Source: National Archives, RG 84, Tehran Embassy Files, 1950–1952, classified general records, Box 29. Secret; Security Information. Drafted by Melbourne and Henderson.")
    static let d151 = Note("frus1951-54Iran", "d151", rg: "84", series: "Tehran Embassy Files, Box 10", "Source: National Archives, RG 84, Tehran Embassy Files, 1950–1952, classified general records, Box 10. Secret; Security Information. Drafted by Melbourne. A copy was sent to Stutesman.")
    static let d215 = Note("frus1951-54Iran", "d215", rg: "84", series: "Tehran Embassy Files, Box 14", "Source: National Archives, RG 84, Tehran Embassy Files, general classified records, Box 14. Secret; Security Information. Drafted by Stutesman.")
    static let d288 = Note("frus1951-54Iran", "d288", rg: "84", lot: "60 F 86", series: "Tehran Embassy Files", "Source: National Archives, RG 84, Tehran Embassy Files, Lot 60 F 86, general records, 1953–1955, Box 7. Restricted; NIACT. Drafted by Cuomo and repeated NIACT to London.")
    static let d324 = Note("frus1951-54Iran", "d324", rg: "84", series: "Tehran Embassy Files", "Source: National Archives, RG 84, Tehran Embassy Files, 1953–1955, classified general records, Box 9. Secret; Security Information.")
    static let d357 = Note("frus1951-54Iran", "d357", rg: "84", series: "Tehran Embassy Files, Box 10", "Source: National Archives, RG 84, Tehran Embassy Files, 1953–1955, classified general files, Box 10. Secret. Drafted by Melbourne.")
    static let all = [d42, d72, d151, d215, d288, d324, d357]
    static let key = "coll|National Archives|Tehran Embassy Files"
}

/// Issue 2347's two documents, whose target was "Box 70".
private let boxSeventy = [
    Note("frus1969-76v24", "d30", rg: "330", series: "Box 70", "Source: Washington National Records Center, OSD Files: FRC 330–76–0197, Box 70, Middle East. Secret."),
    Note("frus1969-76v27", "d158", rg: "330", series: "Box 70", "Source: Washington National Records Center, OSD Files: FRC 330–79–0049, Box 70, Iran 091.112, 1976. Secret. Drafted by Glenn Blitgen and approved by Jordan. The meeting was held in Secretary Rumsfeld’s dining room at the Pentagon."),
]
private let accessionKeys = ["coll|National Archives|FRC 330–76–0197", "coll|National Archives|FRC 330–79–0049"]

/// *GTI Files* in lot 57 D 529: one note prints its box, and one prints none.
private let gti = [
    Note("frus1951-54Iran", "d105", rg: "59", lot: "57 D 529", series: "GTI Files, Box 40", "Source: National Archives, RG 59, GTI Files, Lot 57 D 529, Box 40. Top Secret; Security Information. Drafted by Stutesman."),
    Note("frus1951-54Iran", "d210", rg: "59", lot: "57 D 529", series: "GTI Files", "Source: National Archives, RG 59, GTI Files, Lot 57 D 529, Alleged British Intrigues. Top Secret. Drafted by Richards."),
]

/// *Central Files 1970–73*, whose notes seldom print a box: the first does.
private let centralFiles = [
    Note("frus1969-76ve03", "d206", rg: "59", series: "Central Files 1970–73, Box 2045", era: "subject_numeric", "Source: National Archives, RG 59, Central Files 1970–73, Box 2045, POL 13–10 Arab, 3–1–73. Secret."),
    Note("frus1969-76ve03", "d144", rg: "59", series: "Central Files 1970–73", era: "subject_numeric", "Source: National Archives, RG 59, Central Files 1970–73, SOC 11–5. Administratively Confidential. Copies were sent to Ehrlichman and Cole."),
    Note("frus1969-76ve03", "d145", rg: "59", series: "Central Files 1970–73", era: "subject_numeric", "Source: National Archives, RG 59, Central Files 1970–73, SOC 11–5. Limited Official Use."),
]

/// *JCS Files*, in `frus1964-68v23`: FRUS cites three of the six in Suitland, at the Washington National Records Center.
private let jointChiefs = [
    Note("frus1964-68v23", "d182", rg: "218", series: "JCS Files", "Source: Washington National Records Center, RG 218, JCS Files, 9111 (25 June 64). Secret."),
    Note("frus1964-68v23", "d245", rg: "218", series: "JCS Files", "Source: Washington National Records Center, RG 218, JCS Files, 9111 (25 August 64). Top Secret."),
    Note("frus1964-68v23", "d306", rg: "218", series: "JCS Files", "Source: Washington National Records Center, RG 218, JCS Files, 9111 (64). Top Secret."),
    Note("frus1964-68v23", "d376", rg: "218", series: "JCS Files", "Source: National Archives, RG 218, JCS Files, 9111 (22 Dec. 64). Secret."),
    Note("frus1964-68v23", "d389", rg: "218", series: "JCS Files", "Source: National Archives, RG 218, JCS Files, 9111 (25 October 1964). Top Secret."),
    Note("frus1964-68v23", "d408", rg: "218", series: "JCS Files", "Source: National Archives, RG 218, JCS Files, 9111 (18 Feb. 65). Secret."),
]

/// Three notes whose series the index leaves out, so that each shared 1.1.1's "National Archives" target: a name of more than 60
/// characters, and two that name nothing but a record group.
private let bergsten = Note("frus1977-80v03", "d107", rg: "56", series: nil, "Source: National Archives, RG 56, Records of Assistant Secretary of the Treasury for International Affairs C. Fred Bergsten, 1977–1979, Box 2, International Monetary. No classification marking. Drafted on February 14.")
private let intelligence = [
    Note("frus1964-68v10", "d55", rg: "263", series: nil, "Source: National Archives and Records Administration, RG 263. Top Secret; Controlled Dissem. A cover sheet, prefatory note, title page, and table of contents are not printed."),
    Note("frus1964-68v10", "d88", rg: "263", series: nil, "Source: National Archives and Records Administration, RG 263. Top Secret. A cover sheet and prefatory note are not printed."),
]

/// *National Security Affairs*, at the Carter Library, in `frus1977-80v13` (*China*): box 38 is three boxes, each of another file.
private let carter = [
    ("d9", "Brzezinski Material, Country File, Box 8, China (People’s Republic of): 1–2/77. Secret; Eyes Only."),
    ("d12", "Brzezinski Material, Country File, Box 11, China (Republic of China): 1/77–5/78. Secret; Sensitive."),
    ("d106", "Brzezinski Material, Trip File, Box 38, Brzezinski, Asia, 5/18–25/78, China, Volume I [II]. Secret."),
    ("d201", "Staff Material, Far East, Oksenberg Subject File, Box 38, Deng Xiaoping 1/79 Visit: 1/25–29/79. Secret; Eyes Only; Outside the System."),
    ("d311", "Brzezinski Material, Subject File, Box 38, Memcons: President: 6/80. Confidential. The meeting took place in the Oval Office."),
    ("d313", "Brzezinski Material, Subject File, Box 38, Memcons: President: 7/80. Secret."),
].map { Note("frus1977-80v13", $0.0, library: "Carter Library", collection: "National Security Affairs", "Source: Carter Library, National Security Affairs, " + $0.1) }

/// *National Security File*, at the Johnson Library, in `frus1964-68v11` (*Arms Control and Disarmament*), whose notes print a
/// folder's title before its box: eight lines. The last note prints no box.
private let johnson = [
    ("d5", "Subject File, Disarmament, Vol. 1, Box 10. Secret."),
    ("d7", "Subject File, Nuclear Testing, General, Vol. I, Box 27. Secret."),
    ("d11", "Head of State Correspondence File, Pen Pal Correspondence, Khrushchev (2), Box 8. No classification marking."),
    ("d19", "Subject File, Disarmament, ACDA Publications, Vol. II, Box 12. Secret."),
    ("d23", "Intelligence File, Arms Control Messages Exchanged Between President Johnson and Chairman, USSR, Vol. 1, Box 11. No classification marking."),
    ("d24", "Intelligence File, Arms Control Messages Exchanged Between President Johnson and Chairman, USSR, Vol. I, Box 11. No classification marking."),
    ("d27", "Subject File, Nuclear Testing—General, Vol. 1, Box 27. Secret."),
    ("d28", "Subject File, Disarmament, ACDA Publications, Vol. III, Box 12. Secret."),
    ("d176", "Agency File, Department of Defense, Vol. IV, June 1966. Secret."),
].map { Note("frus1964-68v11", $0.0, library: "Johnson Library", collection: "National Security File", "Source: Johnson Library, National Security File, " + $0.1) }

/// *NSC Institutional Files*, at the Ford Library, in `frus1969-76v18` (*China, 1973–1976*): two boxes in one note, printed three ways.
private let institutional = [
    ("d142", "Box H–67, NSDM 339. Top Secret."),
    ("d156", "Box H–67 and Box–68, NSDM 339. Top Secret; Umbra; Sensitive."),
    ("d158", "Boxes H–67 and H–68, NSDM 339. Top Secret; Umbra; Sensitive."),
    ("d90", "Box H–32, NSSM 212, U.S. Security Assistance to the Republic of China. Top Secret; Sensitive."),
].map { Note("frus1969-76v18", $0.0, library: "Ford Library", collection: "NSC Institutional Files", "Source: Ford Library, NSC Institutional Files (H-Files), " + $0.1) }

/// Secretary Vance's papers, lot 84 D 241, in `frus1977-80v20` (*Eastern Europe*), and a lot of `frus1969-76v04`, two of whose notes
/// print a box and two of which print none.
private let vance = [
    ("d147", "10", "unlabeled folder. Secret; Nodis."), ("d190", "9", "Vance Nodis MemCons, 1978. Secret; Priority Exdis."),
    ("d191", "10", "Vance EXDIS MemCons, 1978. Secret; Exdis."), ("d281", "3", "President’s Breakfast—1–3/80. Secret; Sensitive."),
].map { Note("frus1977-80v20", $0.0, stateLot: "84D241", series: "Box \($0.1)", "Source: Department of State, Office of the Secretariat Staff, Cyrus R. Vance, Secretary of State—1977–1980, Lot 84D241, Box \($0.1), \($0.2)") }
private let secretariat = ([
    ("d108", nil, "NSC /Misc. No classification marking."), ("d146", "Box 835", "Box 835, CIEPSM 16. Confidential."),
    ("d232", "Box 837", "Box 837, NSC / USC Memos. Confidential."), ("d369", nil, "NSC / USC Memos. No classification marking."),
] as [(String, String?, String)]).map { Note("frus1969-76v04", $0.0, stateLot: "73 D 288", series: $0.1, "Source: National Archives, RG 59, S/S Files: Lot 73 D 288, " + $0.2) }

/// *OSD Files* in `frus1969-76ve09p1` (*Documents on North Africa, 1973–1976*): two boxes 2, each of another shipment.
private let defense = [
    ("d10", "FRC 330–780002, Box 6, Libya 452. Secret; Priority; Exdis."), ("d65", "FRC 330–780011, Box 68, Morocco 1974. Secret."),
    ("d85", "FRC 330–800024, Box 2, Morocco. Secret."), ("d118", "FRC 330–800025, Box 2, Tunisia. Confidential."),
].map { Note("frus1969-76ve09p1", $0.0, files: "OSD Files", "Source: Washington National Records Center, OSD Files: " + $0.1) }
private let defenseKeys = ["330–780002", "330–780011", "330–800024", "330–800025"].map { "coll||FRC \($0)" }

/// *OSD/ISA Files* in `frus1958-60v01` (*Vietnam*): three shipments, each cited in some notes with Record Group 330 and in others
/// with none, so that the index gives seven of the fourteen no archive.
private let vietnam = [
    ("d10", false, "62 A 1698, 092 Vietnam. Secret."), ("d14", true, "62 A 1698, 200 MAAG Vietnam. Secret."),
    ("d32", true, "62 A 1698, 324.5 Vietnam. Secret."), ("d44", false, "62 A 1698, 451.2 Vietnam. Secret."),
    ("d48", false, "63 A 1672, 452.1 Vietnam. Secret."), ("d67", true, "63 A 1672, 686 Vietnam. Secret."),
    ("d70", false, "63 A 1672, 686 Vietnam. Secret."), ("d80", true, "63 A 1672, 092 Vietnam. Secret."),
    ("d146", false, "64 A 2170, 092 Vietnam. Secret."), ("d170", false, "64 A 2170, 342.5 Vietnam. Secret."),
    ("d178", false, "64 A 2170, 381 Vietnam. Secret."), ("d183", true, "64 A 2170, 092 Vietnam. Secret."),
    ("d195", true, "64 A 2170, 092 Vietnam. Secret."), ("d212", true, "64 A 2170, 092 Vietnam. Secret; Official–Informal."),
].map { document, namesGroup, text in
    let number = String(text.prefix { $0 != "," })
    return namesGroup
        ? Note("frus1958-60v01", document, rg: "330", series: "OSD/ISA Files: FRC \(number)", "Source: Washington National Records Center, RG 330, OSD/ISA Files: FRC " + text)
        : Note("frus1958-60v01", document, files: "OSD/ISA Files", "Source: Washington National Records Center, OSD/ISA Files: FRC " + text)
}
private let vietnamKeys = ["62 A 1698", "63 A 1672", "64 A 2170"].map { "coll|National Archives|OSD/ISA Files: FRC \($0)" }

/// The Mutual Security Agency's, in `frus1952-54v01p1`, whose notes print a shipment's number and name no place for it.
private let mutualSecurity = [
    ("d77", "“Technical Cooperation”"), ("d167", "box 1, “Bureau of the Budget 1953”"), ("d168", "box 8, “State Department 1953”"),
].map { Note("frus1952-54v01p1", $0.0, files: "MSA – FOA Director’s files", "MSA – FOA Director’s files, FRC 56 A 632, " + $0.1) }

/// The Central Intelligence Agency's, in `frus1951-54Iran`: one job in one box, one in two, and two notes that print no number.
private let agency = [
    Note("frus1951-54Iran", "d3", job: "79T00937A", "Source: Central Intelligence Agency, DDI Files, Job 79T00937A, Box 1, Folder 1, Staff Memoranda—1951. Secret."),
    Note("frus1951-54Iran", "d4", job: "79–01228A", "Source: Central Intelligence Agency, DDO Files, Job 79–01228A, Box 11, Folder 14. Iran 1951–1953. Secret."),
    Note("frus1951-54Iran", "d184", job: "79–01228A", "Source: Central Intelligence Agency, DDO Files, Job 79–01228A, Box 29, Folder 1, Outlines and Renewals of Projects. Secret; Eyes Only."),
    Note("frus1951-54Iran", "d214", job: nil, "Source: Central Intelligence Agency, History Staff Files, CSHP 208. Secret. 8 pages not declassified."),
    Note("frus1951-54Iran", "d189", job: nil, "Source: Central Intelligence Agency. Secret."),
]
private let agencyKeys = ["Job 79T00937A", "Job 79–01228A", "No job number"].map { "coll|Central Intelligence Agency|" + $0 }

/// One series under two names (row L214): Entry 5176 of `frus1969-76v38p2`, which two notes of the three call *Records of the Deputy
/// Secretary …*, and one leaves the first "the" out.
private let robinson = [
    Note("frus1969-76v38p2", "d186", rg: "59", series: "Records of the Deputy Secretary of State Charles W. Robinson", "Source: National Archives, RG 59, Records of the Deputy Secretary of State Charles W. Robinson, 1976–1977, Entry 5176, Box 2, D—Chron August 1976."),
    Note("frus1969-76v38p2", "d191", rg: "59", series: "Records of the Deputy Secretary of State Charles W. Robinson", "Source: National Archives, RG 59, Records of the Deputy Secretary of State Charles W. Robinson, 1976–1977, Entry 5176, Box 4, D—Chron, December 1976 and January 1977."),
    Note("frus1969-76v38p2", "d192", rg: "59", series: "Records of Deputy Secretary of State Charles W. Robinson", "Source: National Archives, RG 59, Records of Deputy Secretary of State Charles W. Robinson, 1976–1977, Entry 5176, Box 4, D—Chron, December 1976 and January 1977."),
]
private let robinsonKeys = (most: robinson[0].formerKey, one: robinson[2].formerKey)

/// One lot that a note names by its papers and two by their office, in `frus1977-80v22`: nothing in the names says that they're one.
private let muskie = [
    Note("frus1977-80v22", "d185", rg: "59", lot: "83D66", series: "Muskie Papers", "Source: National Archives, RG 59, Muskie Papers, Lot 83D66, Box 2, Memoranda 1980–1981."),
    Note("frus1977-80v22", "d221", rg: "59", lot: "83D66", series: "Office of the Secretariat Staff", "Source: National Archives, RG 59, Office of the Secretariat Staff, Records of Edmund Muskie, 1980–1981, Lot 83D66, Box 2, Memoranda 1980–1981."),
    Note("frus1977-80v22", "d222", rg: "59", lot: "83D66", series: "Office of the Secretariat Staff", "Source: National Archives, RG 59, Office of the Secretariat Staff, Records of Edmund Muskie, 1980–1981, Lot 83D66, Box 2, Memoranda 1980–1981."),
]

@MainActor
private struct Stub: TripPacketReferenceDataSource {
    var sources: [CollectionGeneratedBlocks.SourceRecord]
    func citation(volumeId: String, documentId: String, printedNumber: String?) -> String {
        "FRUS, \(volumeId), Document \(documentId.dropFirst())."
    }
    func dateMetadata(for documents: [(volumeId: String, documentId: String)]) async -> [String: DocumentDateMetadata] { [:] }
    func documentNumbers(for documents: [(volumeId: String, documentId: String)]) async -> [String: String] { [:] }
    func documentSources(for documents: [(volumeId: String, documentId: String)]) async -> [CollectionGeneratedBlocks.SourceRecord] {
        let asked = Set(documents.map { "\($0.volumeId)/\($0.documentId)" })
        return sources.filter { asked.contains("\($0.volumeId)/\($0.documentId)") }
    }
    func externalCitations(for documents: [(volumeId: String, documentId: String)]) async -> [String: [ExternalCitation]] { [:] }
    func archivalResolution(recordGroup: String?, lotFile: String?) -> CollectionGeneratedBlocks.ArchivalLink? { nil }
    func personMentions(for documents: [(volumeId: String, documentId: String)]) async -> [CollectionGeneratedBlocks.PersonMention] { [] }
    func tagRecords() async -> [CollectionGeneratedBlocks.TagRecord] { [] }
}

@MainActor
private func model(_ notes: [Note]) async -> TripPacketModel {
    let documents = notes.map { (volumeId: $0.volume, documentId: $0.document) }
    return await TripPacketBuilder.build(sourceDocuments: documents, referenceDocuments: documents, researchQuestion: nil,
                                         dataSource: Stub(sources: notes.map(\.record)), indexes: TripPacketIndexes())
}

// MARK: - ArchiveVisitSeriesTests

/// An Archives Visit lists the National Archives' records by series, and a series lists its boxes (row L182, the owner's answer
/// 930, "By series"; issue 2347). Until then each box from 10 up was a target of its own, boxes 1 to 9 were the series', and the
/// notes that name no series shared one target, or one for each box number.
///
/// Version history:
///   1.0 — 2026-12-28 (row L182)
///   1.1 — 2026-12-28 (row L182, the owner's answer 949): a library's collection lists its boxes too
///   1.2 — 2026-12-28 (row L182): and so do a lot cited through the Department of State and an agency's own files
///   1.3 — 2026-12-28 (row L182, the owner's answer 950): the Central Intelligence Agency's records go by job
///   1.4 — 2026-12-28 (row L182, the owner's answer 965): and an agency's own files at the records center, by their shipment
///   1.5 — 2026-12-31 (row L214): one series that its notes name two ways under one number
@Suite("An Archives Visit by series")
@MainActor
struct ArchiveVisitSeriesTests {

    // MARK: The targets

    @Test("A series is one target, whichever of its boxes its documents are in, and lists them apart by what their notes print")
    func aSeriesIsOneTarget() async throws {
        let visit = await model(Tehran.all)
        try #require(visit.targets.map(\.key) == [Tehran.key], "\(visit.targets.map(\.key))")
        let target = visit.targets[0]
        #expect(target.label == "Tehran Embassy Files, RG 84, National Archives")
        #expect(target.drawnFrom.count == 7)
        #expect(target.boxes == [
            .init(words: "1950–1952, classified general records", boxes: ["10", "29"]),
            .init(words: "1953–1955, classified general files", boxes: ["10"]),
            .init(words: "1953–1955, classified general records", boxes: ["9"]),
            .init(words: "general classified records", boxes: ["14"]),
        ], "\(target.boxes)")
        // The one note that cites a lot has its box with the lot.
        #expect(target.lots.map(\.lotAsPrinted) == ["60 F 86"])
        #expect(target.lots.first?.boxes == [.init(words: "general records, 1953–1955", boxes: ["7"])])
        #expect(target.documentsWithoutBox == 0)
        // Each document has its own.
        #expect(target.drawnFrom.map(\.box) == ["29", "29", "10", "14", "7", "9", "10"])
    }

    @Test("Two boxes of one number in two shipments are two targets, each named with its accession (issue 2347)")
    func boxSeventyComesApart() async throws {
        let visit = await model(boxSeventy)
        #expect(visit.targets.map(\.key).sorted() == accessionKeys)
        #expect(visit.targets.map(\.label).sorted() == ["OSD Files, FRC 330–76–0197, RG 330, National Archives",
                                                       "OSD Files, FRC 330–79–0049, RG 330, National Archives"])
        #expect(visit.targets.allSatisfy { $0.boxes == [.init(words: "", boxes: ["70"])] && $0.form == .collection })
        #expect(visit.targets.allSatisfy { $0.facility.chapterHeading == ResearchFacilityResolver.collegePark })
    }

    /// One number printed two ways, under two names of its office, in notes that name the record group and in one that doesn't.
    @Test("An accession is one target, however its notes print its number and whatever office they name")
    func oneAccessionIsOneTarget() async throws {
        let visit = await model([
            Note("frus1964-68v28", "d102", rg: "330", series: "OSD /Admin Files: FRC 69 A 7425", "Source: Washington National Records Center, RG 330, OSD /Admin Files: FRC 69 A 7425, Laos 381, Jan-June 1964. Secret. A note on the source text indicates McNamara saw it."),
            Note("frus1964-68v23", "d379", rg: "330", series: "OSD Files: FRC 69 A 7425", "Source: Washington National Records Center, RG 330, OSD Files: FRC 69 A 7425, Congo 381 (12 Aug. 64). Secret."),
            Note("frus1964-68v10", "d25", rg: "330", series: nil, "Source: Washington National Records Center, OSD Files: FRC 330 69 A 7425, A–471.61 (25 Jan 64). Top Secret; Restricted Data."),
            Note("frus1964-68v10", "d29", rg: "330", series: nil, "Source: Washington National Records Center, OSD Files: FRC 330 69 A 7425, A–471.61 (25 Jan 64). Top Secret; Restricted Data. Stamped notations indicate that Vance and Howard saw the memorandum."),
        ])
        try #require(visit.targets.count == 1, "\(visit.targets.map(\.key))")
        #expect(visit.targets[0].key == "coll|National Archives|FRC 330 69 A 7425", "the key most of its notes give")
        #expect(visit.targets[0].label == "OSD Files, FRC 330 69 A 7425, RG 330, National Archives", "the name more than half of them give")
        #expect(visit.targets[0].formerKeys == ["coll|National Archives|", "coll|National Archives|OSD Files: FRC 69 A 7425",
                                                "coll|National Archives|OSD /Admin Files: FRC 69 A 7425"])
    }

    /// The Treasury's records are under Record Group 56 by their number alone, and their office isn't a name of files.
    @Test("An accession whose notes name no files is called by all they print before its number, and by its number where they print nothing")
    func anAccessionsOffice() async {
        let visit = await model([
            Note("frus1969-76v03", "d5", rg: "56", series: nil, "Source: Washington National Records Center, Department of the Treasury, Office of the Assistant Secretary for International Affairs: FRC 56 76 108, Studies and Reports, Volume 7, 2/68-11/69. Confidential; Limdis. Drafted by Petty on January 28. Copies were sent to Under Secretaries Walker and Volcker."),
            Note("frus1969-76v03", "d8", rg: "56", series: nil, "Source: Washington National Records Center, Department of the Treasury, Office of the Assistant Secretary for International Affairs: FRC 56 76 108, Studies and Reports, Volume 7, 2/68-11/69. Confidential. Drafted by Petty on March 13 and approved by Volcker."),
            Note("frus1964-68v31", "d394", rg: "330", series: nil, "Source: Washington National Records Center, FRC 330 69 A 7425, PAN 381, Panama Crisis, January–March, 1964. Secret. A note on the memorandum reads: “Sec Def has seen.”"),
            Note("frus1969-76v02", "d157", rg: "330", series: nil, "Source: Washington National Records Center, RG 330 OASD/ISA Files: FRC 330 74 040, NSC June 1971. Confidential."),
        ])
        #expect(visit.targets.map(\.label).sorted() == [
            "Department of the Treasury, Office of the Assistant Secretary for International Affairs, FRC 56 76 108, RG 56, National Archives",
            "FRC 330 69 A 7425, RG 330, National Archives",
            "OASD/ISA Files, FRC 330 74 040, RG 330, National Archives",
        ])
    }

    @Test("A series printed two ways is one target, under the spelling most of its notes print")
    func oneSeriesTwoSpellings() async throws {
        let visit = await model([
            Note("frus1969-76v27", "d1", rg: "59", series: "Central Files 1970–73", era: "subject_numeric", "Source: National Archives, RG 59, Central Files 1970–73, POL 1 IRAN. Secret."),
            Note("frus1969-76v27", "d26", rg: "59", series: "Central Files 1970–73", era: "subject_numeric", "Source: National Archives, RG 59, Central Files 1970–73, POL 7 IRAN. Secret; Sensitive; Exdis. Prepared by Brett and approved by Hill."),
            Note("frus1969-76v27", "d29", rg: "59", series: "Central Files 1970–1973", era: "subject_numeric", "Source: National Archives, RG 59, Central Files 1970–1973, POL 7 IRAN. Secret; Sensitive. Drafted by Brett and approved by Hill."),
            Note("frus1969-76ve01", "d307", rg: "59", series: "Central Files 1970-73", era: "subject_numeric", "Source: National Archives, RG 59, Central Files 1970-73. SCI 41 ECE. Confidential."),
        ])
        #expect(visit.targets.map(\.key) == ["coll|National Archives|Central Files 1970–73"])
        #expect(visit.targets.first?.label == "Central Files 1970–73, RG 59, National Archives")
        #expect(visit.targets.first?.category == .subjectNumericFile)
    }

    @Test("A series its notes name two ways under one number is one target, by the name most of them print (L214)")
    func oneSeriesTwoNames() async throws {
        let visit = await model(robinson)
        try #require(visit.targets.map(\.key) == [robinsonKeys.most], "\(visit.targets.map(\.key))")
        let target = visit.targets[0]
        #expect(target.label == "Records of the Deputy Secretary of State Charles W. Robinson, RG 59, National Archives")
        #expect(target.drawnFrom.count == 3 && target.boxes.flatMap(\.boxes) == ["2", "4"], "\(target.boxes)")
        #expect(target.formerKeys == [robinsonKeys.most, robinsonKeys.one], "each name was a target of its own")
        // The number alone doesn't make two names one.
        #expect(await model(muskie).targets.map(\.key).sorted() == [muskie[0].formerKey, muskie[1].formerKey].sorted())
    }

    /// 1.1.1 kept a choice on each name, since each was an entry.
    @Test("A choice saved in 1.1.1 on either name of a series is the one entry's (L214)")
    func aChoiceOnEitherName() async {
        for saved in [robinsonKeys.most, robinsonKeys.one] {
            let visit = await Self.derive(robinson, [Self.stored(saved, tier: Self.dayOne, note: "Ask first")])
            #expect(visit.overlay.tier(for: robinsonKeys.most) == Self.dayOne && visit.overlay.notes[robinsonKeys.most] == "Ask first", "\(saved)")
            #expect(visit.overlay.orphanKeys.isEmpty && visit.overlay.divided.isEmpty && visit.overlay.superseded.isEmpty, "\(saved)")
        }
        // With one on each, the entry shows its own name's, and keeps the other.
        let both = await Self.derive(robinson, [Self.stored(robinsonKeys.one, tier: Self.dayTwo, note: "Second", minute: 1),
                                                Self.stored(robinsonKeys.most, tier: Self.dayOne, note: "First", minute: 2)])
        #expect(both.overlay.tier(for: robinsonKeys.most) == Self.dayOne && both.overlay.notes[robinsonKeys.most] == "First")
        #expect(both.overlay.superseded == [robinsonKeys.one: .init(targetKey: robinsonKeys.most, excluded: false)])
        #expect(both.overlay.notes[robinsonKeys.one] == "Second" && both.overlay.orphanKeys.isEmpty)
    }

    @Test("One name in two record groups is two series, and each key names its own")
    func oneNameTwoRecordGroups() async {
        let state = Note("frus1969-76v02", "d335", rg: "59", series: "Executive Secretariat", "Source: National Archives, RG 59, Executive Secretariat, Memorandums of the Executive Secretariat, 1964–1976, Box 6, S/S – S Memos, April–Sept 1971, Vol. 3. Secret.")
        let treasury = Note("frus1981-88v38", "d225", rg: "56", series: "Executive Secretariat, Box 34", "Source: Washington National Records Center, RG 56, Executive Secretariat, Congressional Files, 1987, 56–90–29, Box 34, Dept and Agen, s/ World Bank ’87. No classification marking. Copies were sent to the G–10 Finance Ministers.")
        #expect(await model([state, treasury]).targets.map(\.key).sorted()
                == ["coll|National Archives|Executive Secretariat, RG 56", "coll|National Archives|Executive Secretariat, RG 59"])
        #expect(await model([state]).targets.map(\.key) == ["coll|National Archives|Executive Secretariat"], "alone, it needs no record group")
        #expect(await model([state, treasury]).targets.map(\.label).sorted()
                == ["Executive Secretariat, RG 56, National Archives", "Executive Secretariat, RG 59, National Archives"])
    }

    /// The 601 documents of a full index at version 81 with no series stored shared one target, called "National Archives".
    @Test("Notes with no series stored are listed by what they name, and by their record group where they name nothing")
    func notesWithNoSeriesStored() async {
        let christopher = Note("frus1977-80v02", "d29", rg: "59", lot: "81D113", series: "Box 12", "Source: National Archives, RG 59, Office of the Deputy Secretary: Records of Warren Christopher, 1977–1980, Lot 81D113, Withdrawn Material, RC #1126, Box 12 of 13. Secret. Drafted by Vogelgesang on March 24.")
        let visit = await model([bergsten, christopher] + intelligence)
        #expect(Dictionary(uniqueKeysWithValues: visit.targets.map { ($0.label, $0.drawnFrom.map(\.documentId)) }) == [
            "Records of Assistant Secretary of the Treasury for International Affairs C. Fred Bergsten, RG 56, National Archives": ["d107"],
            "Office of the Deputy Secretary: Records of Warren Christopher, Lot 81D113, RG 59, National Archives": ["d29"],
            "RG 263, National Archives": ["d55", "d88"],
        ])
    }

    @Test("Boxes of one entry number, or of one lot, stand on one line however their notes word the rest")
    func oneNumberingIsOneLine() async throws {
        let entry = await model([
            Note("frus1969-76v30", "d25", rg: "59", series: "Records of Henry Kissinger, Box 10", "Source: National Archives, RG 59, Records of Henry Kissinger, 1973–1977, Entry 5403, Box 10, Nodis Memcons, 9/74. Confidential; Immediate."),
            Note("frus1969-76v30", "d95", rg: "59", series: "Records of Henry Kissinger", "Source: National Archives, RG 59, Records of Henry Kissinger, 1973–77, Entry 5403, Box 9, Nodis Memoranda of Conversations, August 1974, Folder 5. Secret; Nodis."),
            Note("frus1969-76v30", "d112", rg: "59", series: "Records of Henry Kissinger", "Source: National Archives, RG 59, Records of Henry Kissinger, Entry 5403, Box 9, July 1974 Nodis Memcons. Confidential. Drafted by John Day and cleared by Wells Stabler."),
            Note("frus1969-76v30", "d122", rg: "59", series: "Records of Henry Kissinger", "Source: National Archives, RG 59, Records of Henry Kissinger, Entry 5403, Box 3, Nodis Letters, Folder 5. Secret; Nodis."),
            Note("frus1969-76v30", "d137", rg: "59", series: "Records of Henry Kissinger", "Source: National Archives, RG 59, Records of Henry Kissinger, Box 9, Nodis Memoranda of Conversations, August 1974, Folder 5. Secret; Nodis. Drafted by Djerejian."),
        ])
        #expect(entry.targets.first?.boxes == [.init(words: "", boxes: ["9"]), .init(words: "Entry 5403", boxes: ["3", "9", "10"])],
                "a box printed with no entry number may be another's: \(entry.targets.first?.boxes ?? [])")

        // Two wordings that share an opening and an entry number, and differ between them.
        let directors = await model([
            Note("frus1917-72PubDipv06", "d32", rg: "306", series: "USIA Historical Collection, Box 21", "Source: National Archives, RG 306, USIA Historical Collection, Office of the Director, Biographic Files Relating to USIA Directors, 1953–2000, Entry A1–1069, Box 21, Edward R. Murrow, Speeches, 1961. No classification marking."),
            Note("frus1917-72PubDipv06", "d118", rg: "306", series: "USIA Historical Collection, Box 37", "Source: National Archives, RG 306, USIA Historical Collection, Office of the Director; Biographic Files Relating to USIA Directors and Other Senior Officials; 1953–2000, Entry A1–1069, Box 37, Donald M. Wilson Speeches, 1961–1969. No classification marking."),
        ])
        #expect(directors.targets.first?.boxes == [.init(words: "Office of the Director, Entry A1–1069", boxes: ["21", "37"])],
                "the number they are listed by is said: \(directors.targets.first?.boxes ?? [])")

        let lot = await model([
            Note("frus1945-50Intel", "d262", rg: "59", lot: "64 D 563", series: "Records of the Department of State, Box 11", "Source: National Archives and Records Administration, RG 59, Records of the Department of State, Policy Planning Staff Files 1947–53: Lot 64 D 563, Pol amp; Psych Warfare 1948–50, Box 11. Top Secret."),
            Note("frus1945-50Intel", "d279", rg: "59", lot: "64 D 563", series: "Records of the Department of State, Box 719", "Source: National Archives and Records Administration, RG 59, Records of the Department of State, Policy Planning Staff Files, 1947–53: Lot 64 D 563, Box 719, Pol & Psych Warfare. Top Secret."),
            Note("frus1945-50Intel", "d294", rg: "59", lot: "64 D 563", series: "Records of the Department of State, Box 11A", "Source: National Archives and Records Administration, RG 59, Records of the Department of State, Policy Planning Staff Files 1947–53: Lot 64 D 563, Box 11A. Top Secret."),
        ])
        #expect(lot.targets.first?.label == "Records of the Department of State, Lot 64 D 563, RG 59, National Archives")
        #expect(lot.targets.first?.boxes == [.init(words: "Policy Planning Staff Files 1947–53", boxes: ["11", "11A", "719"])],
                "\(lot.targets.first?.boxes ?? [])")
    }

    /// `frus1969-76v16` prints the lot where the series' name goes.
    @Test("A series its notes call by its lot alone doesn't name the lot twice")
    func aSeriesCalledByItsLot() async {
        let visit = await model([
            Note("frus1969-76v16", "d1", rg: "59", series: "Lot File 81D286", "Source: National Archives, RG 59, Lot File 81D286, Records of the Office of the Counselor, Box 8, Soviet Union, Aug–Sept 1974. Secret; Sensitive."),
        ])
        #expect(visit.targets.map(\.label) == ["Lot File 81D286, RG 59, National Archives"])
        #expect(visit.targets.first?.boxes == [.init(words: "Records of the Office of the Counselor", boxes: ["8"])])
    }

    // MARK: A library's boxes (the owner's answer 949)

    @Test("A library's collection lists its boxes under what its notes print before them, and keeps its key and its name")
    func aLibraryListsItsBoxes() async throws {
        let visit = await model(carter)
        try #require(visit.targets.map(\.key) == ["coll|Carter Library|National Security Affairs"], "\(visit.targets.map(\.key))")
        let target = visit.targets[0]
        #expect(target.label == "National Security Affairs, Carter Library")
        #expect(target.boxes == [
            .init(words: "Brzezinski Material, Country File", boxes: ["8", "11"]),
            .init(words: "Brzezinski Material, Subject File", boxes: ["38"]),
            .init(words: "Brzezinski Material, Trip File", boxes: ["38"]),
            .init(words: "Staff Material, Far East, Oksenberg Subject File", boxes: ["38"]),
        ], "\(target.boxes)")
        #expect(target.documentsWithoutBox == 0 && target.formerKeys == [] && target.documentsAtRecordsCenter == 0)
        // Each document's own is its designation, as before, so it isn't said twice.
        #expect(target.drawnFrom.map(\.box) == [nil, nil, nil, nil, nil, nil])
        #expect(target.drawnFrom.first?.fileDesignation == "Box 8")
    }

    @Test("One box printed two ways is listed once, and so are words that differ by a space at a dash")
    func oneBoxPrintedTwoWays() async {
        #expect(await model(institutional).targets.first?.boxes == [.init(words: "H-Files", boxes: ["H–32", "H–67", "H–68"])])
        let nixon = await model([
            Note("frus1969-76v10", "d2", library: "Nixon Presidential Materials", collection: "NSC Files", "Source: National Archives, Nixon Presidential Materials, NSC Files, NSC Institutional Files (H -Files), Box H –117, WSAG Meeting Minutes, Originals, 1973. Top Secret; Sensitive."),
            Note("frus1969-76v06", "d174", library: "Nixon Presidential Materials", collection: "NSC Files", "Source: National Archives, Nixon Presidential Files, NSC Files, NSC Institutional Files (H-Files), Box H–071, WSAG Meeting, Laos, January 26, 1970. Secret; Sensitive."),
        ])
        #expect(nixon.targets.first?.boxes == [.init(words: "NSC Institutional Files (H-Files)", boxes: ["H–071", "H–117"])],
                "\(nixon.targets.first?.boxes ?? [])")
    }

    /// A file's short name follows its own in parentheses, so the words before a box can open with one: 40 lines did, over every volume.
    @Test("Words that open with a pair of parentheses are listed without it")
    func wordsThatOpenInParentheses() async {
        let visit = await model([
            Note("frus1969-76ve12", "d21", library: "Ford Library", collection: "NSC Institutional Files", "Source: Ford Library, NSC Institutional Files (H-Files), Box H–40, NSSM 235, U.S. Interests and Objectives in the Asian-Pacific Region. Secret."),
            Note("frus1917-72PubDipv06", "d7", library: "Kennedy Library", collection: "United States Information Agency Records", "Source: Kennedy Library, United States Information Agency Records (RG 306), Series 1, Records, 1961–1964, Box 1, Memoranda 1961–1964 [1 of 3]. No classification marking."),
        ])
        #expect(visit.targets.map { $0.boxes.map(\.words) } == [["H-Files"], ["RG 306, Series 1, Records, 1961–1964"]], "\(visit.targets.map(\.boxes))")
    }

    @Test("A library's collection some of whose notes print no box says how many, and one whose notes print none says nothing")
    func aLibrarysDocumentsWithNoBox() async throws {
        #expect(await model(johnson).targets.first?.documentsWithoutBox == 1)
        let rows = try await Self.rows(johnson)
        #expect(rows.contains("FRUS gives no box for 1 document."), "\(rows)")
        let none = try await Self.rows([johnson[8]])
        #expect(!none.contains { $0.localizedCaseInsensitiveContains("box") }, "\(none)")
        // A collection the note calls by its box has it in its name.
        let named = try await Self.rows([Note("frus1969-76v07", "d254", library: "Nixon Presidential Materials", collection: "Box 1039",
                                              "Source: National Archives, Nixon Presidential Materials, Box 1039, Files for the President, Vietnam Negotiations, HAK II 1971. Top Secret; Sensitive; Exclusively Eyes Only.")])
        #expect(Array(named.prefix(4)) == ["### Box 1039, Nixon Presidential Materials", "", "1 document published from this file", ""], "\(named)")
    }

    @Test("The packet prints every line of a library's boxes, in the email too, where the plan opens on the first six")
    func aLibrarysPacket() async throws {
        let lines = [
            "Head of State Correspondence File, Pen Pal Correspondence, Khrushchev (2): box 8",
            "Intelligence File, Arms Control Messages Exchanged Between President Johnson and Chairman, USSR, Vol. 1: box 11",
            "Intelligence File, Arms Control Messages Exchanged Between President Johnson and Chairman, USSR, Vol. I: box 11",
            "Subject File, Disarmament, ACDA Publications, Vol. II: box 12", "Subject File, Disarmament, ACDA Publications, Vol. III: box 12",
            "Subject File, Disarmament, Vol. 1: box 10", "Subject File, Nuclear Testing, General, Vol. I: box 27", "Subject File, Nuclear Testing—General, Vol. 1: box 27",
        ]
        #expect(lines.count > ArchiveVisitCopy.boxLineLimit)
        let rows = try await Self.rows(johnson)
        #expect(Array(rows.dropFirst(3).prefix(10)) == lines + ["FRUS gives no box for 1 document.", ""], "\(rows.prefix(14))")
        #expect(rows.contains("  - FRUS, frus1964-68v11, Document 5 — Box 10."), "\(rows)")
        let email = TripPacketExporter(model: await model(johnson), projectName: "P").inquiryDrafts
        #expect(email.contains("  - National Security File, Johnson Library (9 documents published from this file)\n" + lines.map { "    " + $0 }.joined(separator: "\n")), "\(email)")
    }

    // MARK: A lot's boxes, and an agency's

    @Test("A lot cited through the Department lists its boxes, and says of how many documents its notes print none")
    func aStateLotListsItsBoxes() async throws {
        let visit = await model(vance)
        #expect(visit.targets.map(\.key) == ["lot|84D241"] && visit.targets.map(\.label) == ["Lot 84D241, RG 59, Department of State"], "\(visit.targets.map(\.label))")
        #expect(visit.targets.first?.boxes == [.init(words: "", boxes: ["3", "9", "10"])], "\(visit.targets.first?.boxes ?? [])")
        #expect(visit.targets.first?.drawnFrom.map(\.fileDesignation) == ["Box 10", "Box 9", "Box 10", "Box 3"], "each document's own, as before")
        let rows = try await Self.rows(secretariat)
        #expect(rows.first == "### S/S Files, Lot 73 D 288, RG 59, Department of State" && rows.contains("Boxes 835 and 837") && rows.contains("FRUS gives no box for 2 documents."), "\(rows)")
    }

    @Test("What a lot's notes print between its number and the box stands before the box")
    func aStateLotsWords() async {
        let visit = await model([
            Note("frus1981-88v11", "d83", stateLot: "01D127", series: "Box 2", "Source: Department of State, Bureau of Arms Control and Disarmament, Lot 01D127, 1969–1990 Subject Records of James P. Timbie, Box 2, Papers for DepSec Ken Dam, 1983–1985. Secret."),
            Note("frus1981-88v11", "d256", stateLot: "01D127", series: "Box 1", "Source: Department of State, Bureau of Arms Control and Disarmament, Lot 01D127, 1969–1990 Subject Records of James P. Timbie, Box 1, START / INF 1987. Secret."),
        ])
        #expect(visit.targets.first?.boxes == [.init(words: "1969–1990 Subject Records of James P. Timbie", boxes: ["1", "2"])], "\(visit.targets.first?.boxes ?? [])")
    }

    /// The Mutual Security Agency's note names no archive and no records center, so its files keep their name, and the number stands
    /// before their boxes.
    @Test("An agency's own files list their boxes, under a shipment's number where the notes name no place for it")
    func anAgencysFilesListTheirBoxes() async throws {
        let director = await model(mutualSecurity)
        #expect(director.targets.map(\.key) == ["coll||MSA – FOA Director’s files"], "the key it had")
        #expect(director.targets.first?.boxes == [.init(words: "FRC 56 A 632", boxes: ["1", "8"])], "\(director.targets.first?.boxes ?? [])")
        #expect(director.targets.first?.documentsWithoutBox == 1)
        #expect(Self.lines(director) == ["77 — file FRC 56 A 632.", "167 — file FRC 56 A 632, Box 1.", "168 — file FRC 56 A 632, Box 8."].map { "FRUS, frus1952-54v01p1, Document \($0)" })
        let council = await model([
            Note("frus1981-88v44p1", "d25", files: "National Security Council, National Security Council Institutional Files", "Source: National Security Council, National Security Council Institutional Files, Box SR–090, NSDD 178. Top Secret; Special Access."),
            Note("frus1981-88v44p1", "d21", files: "National Security Council, National Security Council Institutional Files", "Source: National Security Council, National Security Council Institutional Files, Box SR–088, NSDD 161. Secret; Noforn; Nocontract; Orcon; Wnintel."),
        ])
        #expect(council.targets.first?.boxes == [.init(words: "", boxes: ["SR–088", "SR–090"])])
        #expect(Self.lines(council) == ["25 — Box SR–090.", "21 — Box SR–088."].map { "FRUS, frus1981-88v44p1, Document \($0)" }, "said once: \(Self.lines(council))")
    }

    /// The parse reads a lot's file and not its box where the box stands in the lot's number, and no file at all where a box has a name.
    @Test("A document's own line says its box where the file it gives leaves it out")
    func aDocumentsLineSaysItsBox() async {
        let paris = await model([Note("frus1945v04", "d733", stateLot: "55F–139 Box 2", series: "File 631", "Paris Embassy Files: Lot 55F–139 Box 2, File 631")])
        #expect(Self.lines(paris) == ["FRUS, frus1945v04, Document 733 — file File 631, Box 2."], "\(Self.lines(paris))")
        let shultz = await model([Note("frus1981-88v24", "d322", library: "Reagan Library", collection: "George Shultz Papers", "Source: Reagan Library, George Shultz Papers, Box President’s Evening Reading, July–December 1984. Secret; Sensitive.")])
        #expect(Self.lines(shultz) == ["FRUS, frus1981-88v24, Document 322 — Box President’s Evening Reading."], "\(Self.lines(shultz))")
    }

    /// FRUS prints a hyphen, a dash, a space or nothing between a box's letters and its number, and the number with zeros before it or
    /// without. Over every volume as a visit, 12 lines of 3,707 stood out of order by the mark alone, and two listed one box twice.
    @Test("A box stands in its list by its letters and its number, whatever is printed between them, and zeros before the number make no second box")
    func aBoxStandsByItsNumber() async {
        let files = "National Security Council, National Security Council Institutional Files"
        let council = await model([
            ("d190", "SR 94, NSDD 250. Top Secret. Sent for information."), ("d146", "SR–094, NSDD 250. Secret."), ("d150", "SR–094, NSDD 250. Top Secret. Sent for action."),
            ("d21", "SR–088, NSDD 161. Secret; Noforn; Nocontract; Orcon; Wnintel."), ("d100", "SR–110, NSPG 0130. Secret. Prepared by Wright."), ("d94", "SR–91 NSDD 202. Secret; Noforn; Nocontract; Orcon; Wnintel."),
        ].map { Note("frus1981-88v44p1", $0.0, files: files, "Source: \(files), Box \($0.1)") })
        #expect(council.targets.first?.boxes == [.init(words: "", boxes: ["SR–088", "SR–91", "SR–094", "SR–110"])], "\(council.targets.first?.boxes ?? [])")
        let nixon = await model([
            ("d48", "H—113, SRG Minutes, Originals. Secret."), ("d204", "H–110, NSC Minutes, Originals. Top Secret; Sensitive; Exclusively Eyes Only."),
            ("d124", "H–085, WSAG Meeting, Vietnam, 4/17/72. Secret; Sensitive."), ("d34", "H–188, NSSM Files, NSSM 143."),
        ].map {
            Note("frus1969-76v14", $0.0, library: "Nixon Presidential Materials", collection: "NSC Files",
                 "Source: National Archives, Nixon Presidential Materials, NSC Files, NSC Institutional Files (H-Files), Box \($0.1)")
        })
        #expect(nixon.targets.first?.boxes.first?.boxes == ["H–085", "H–110", "H—113", "H–188"], "\(nixon.targets.first?.boxes ?? [])")
    }

    /// A target that shows a choice from an old key starts a row of its own when the reader changes it. On the old row, the new choice
    /// would leave the target once a document from another job, or from another shipment's Box 70, joined the visit; and an exclusion of
    /// a series would become one of its box.
    @Test("A choice made now is the target's own, and stays when a document that had the same old key joins the visit")
    func aNewChoiceStays() async throws {
        func written(_ row: ArchiveVisitPlanWrites.TargetRow) throws -> ArchiveVisitTargetExport {
            guard case .minted(let own) = row else { throw Written.toTheOldRow }
            return own
        }
        let cases: [(before: [Note], after: [Note], old: String, target: String)] = [
            ([agency[1], agency[2]], agency, "coll|Central Intelligence Agency|", agencyKeys[1]),
            ([boxSeventy[0]], boxSeventy, "coll|National Archives|Box 70", accessionKeys[0]),
            ([defense[0]], defense, "coll||OSD Files", defenseKeys[0]),
            ([vietnam[0], vietnam[1]], vietnam, "coll||OSD/ISA Files", vietnamKeys[0]),
            ([bergsten], [bergsten, intelligence[0]], "coll|National Archives|",
             "coll|National Archives|Records of Assistant Secretary of the Treasury for International Affairs C. Fred Bergsten"),
            ([Tehran.d42, Tehran.d72], Tehran.all, Tehran.d42.formerKey, Tehran.key),
        ]
        for item in cases {
            let old = Self.stored(item.old, tier: Self.dayOne, note: "Ask first")
            let opened = await Self.derive(item.before, [old])
            #expect(opened.overlay.tier(for: item.target) == Self.dayOne && opened.overlay.notes[item.target] == "Ask first", "\(item.old)")
            let excluded = try written(ArchiveVisitPlanWrites.settingIncluded(
                false, forKey: item.target, resolvedBy: opened.overlay, among: [old], planId: Self.planId))
            #expect(excluded.targetKey == item.target && excluded.tierId == Self.dayOne.id && excluded.userNote == "Ask first" && !excluded.included)
            let later = await Self.derive(item.after, [old, excluded])
            #expect(later.overlay.excludedKeys == [item.target] && later.overlay.tier(for: item.target) == Self.dayOne, "\(item.old)")
            #expect(later.overlay.notes[item.target] == "Ask first", "the reader's own words, with no box put before them")
        }
    }

    private enum Written: Error { case toTheOldRow }

    // MARK: An agency's own files at the records center, by shipment (the owner's answer 965)

    /// The visit listed four targets here: the three shipments with their record group, and *OSD/ISA Files*, which held seven documents
    /// from all three and said nothing of their numbers.
    @Test("A shipment is one target whether its notes print the record group or not, and the National Archives' where any of them does")
    func oneShipmentWithItsGroupAndWithout() async throws {
        for notes in [vietnam, vietnam.reversed()] {
            let visit = await model(notes)
            let targets = Dictionary(uniqueKeysWithValues: visit.targets.map { ($0.key, $0) })
            try #require(Set(targets.keys) == Set(vietnamKeys), "\(targets.keys)")
            #expect(vietnamKeys.map { targets[$0]?.label } == ["62 A 1698", "63 A 1672", "64 A 2170"].map { "OSD/ISA Files, FRC \($0), RG 330, National Archives" })
            #expect(vietnamKeys.map { targets[$0]?.drawnFrom.count } == [4, 4, 6])
            #expect(vietnamKeys.map { targets[$0]?.documentsAtRecordsCenter } == [4, 4, 6])
            #expect(visit.targets.allSatisfy { $0.category == .naraCollection && $0.facility.chapterHeading == ResearchFacilityResolver.collegePark })
            #expect(visit.targets.allSatisfy { $0.formerKeys == [$0.key, "coll||OSD/ISA Files"] && $0.lots.isEmpty })
        }
    }

    @Test("A shipment that only an agency's own notes cite is a target by its number, with its boxes")
    func aShipmentOfItsOwn() async throws {
        let visit = await model(defense)
        let targets = Dictionary(uniqueKeysWithValues: visit.targets.map { ($0.key, $0) })
        try #require(Set(targets.keys) == Set(defenseKeys), "\(targets.keys)")
        #expect(defenseKeys.map { targets[$0]?.label } == ["330–780002", "330–780011", "330–800024", "330–800025"].map { "OSD Files, FRC \($0)" })
        let boxes: [[TripPacketModel.BoxLine]?] = ["6", "68", "2", "2"].map { [TripPacketModel.BoxLine(words: "", boxes: [$0])] }
        #expect(defenseKeys.map { targets[$0]?.boxes } == boxes)
        #expect(visit.targets.allSatisfy { $0.form == .collection && $0.facility.chapterHeading == ResearchFacilityResolver.collegePark })
        // The file its document's line names has the number and the box in it already.
        let libya = try #require(targets[defenseKeys[0]]?.drawnFrom.first)
        #expect(TripPacketExporter.drawnFromLine(for: libya) == "FRUS, frus1969-76ve09p1, Document 10 — file FRC 330–780002, Box 6, Libya 452.")
    }

    /// The Defense Department's files on Iran and Tunisia print a comma inside the number, or the box before it, and in one volume the
    /// number has its record group.
    @Test("A shipment's number is read however it's printed, and one that no record group in the visit has goes by itself")
    func aShipmentsNumberInItsForms() async {
        let iran = ["Box 19, FRC 330–73A, 1975, Iran 000.1—, 333, 1970, 320.2, Iran", "Box 19, FRC 330–73A–1975, Iran 000.1–333, 1970, 121 Iran",
                    "FRC 330–73A, 1975, Iran, 334—1970, 400 Iran"].enumerated().map { index, text in
            Note("frus1969-76ve04", ["d79", "d88", "d90"][index], files: "OASD Files", "Source: Washington National Records Center, OASD Files, ISA Files, \(text). Secret.")
        }
        let tunisia = Note("frus1969-76ve05p2", "d149", files: "OASD/ ISA Files", "Source: Washington National Records Center, OASD/ ISA Files, Box 24, FRC 73-A-1975, Tunisia 1970, 000.1, Jan—. Secret")
        let one = await model(iran)
        #expect(one.targets.map(\.key) == ["coll||FRC 330–73A–1975"] && one.targets.first?.label == "OASD Files, ISA Files, FRC 330–73A–1975", "\(one.targets.map(\.label))")
        #expect(one.targets.first?.boxes == [.init(words: "", boxes: ["19"])] && one.targets.first?.documentsWithoutBox == 1)
        let other = await model([tunisia])
        #expect(other.targets.map(\.key) == ["coll||FRC 73-A-1975"] && other.targets.first?.label == "OASD/ISA Files, FRC 73-A-1975", "\(other.targets.map(\.label))")
        // Together, the one number is one shipment.
        let both = await model(iran + [tunisia])
        #expect(both.targets.map(\.key) == ["coll||FRC 330–73A–1975"] && both.targets.first?.boxes == [.init(words: "", boxes: ["19", "24"])])
    }

    /// No volume has two record groups with one number, so the second of these is made up.
    @Test("Where two record groups have the number, a note that prints neither stays apart from both")
    func twoGroupsWithOneNumber() async {
        let state = Note("frus1958-60v01", "d900", rg: "59", series: "S/S Files: FRC 62 A 1698", "Source: Washington National Records Center, RG 59, S/S Files: FRC 62 A 1698, Vietnam. Secret.")
        let visit = await model([vietnam[0], vietnam[1], state])
        #expect(visit.targets.map(\.key).sorted() == [vietnamKeys[0], "coll|National Archives|S/S Files: FRC 62 A 1698", "coll||FRC 62 A 1698"], "\(visit.targets.map(\.key))")
        // And one that prints another group than the target's is another's.
        let printed = Note("frus1958-60v01", "d901", files: "OSD Files", "Source: Washington National Records Center, OSD Files, FRC 330, 62 A 1698, Vietnam. Secret.")
        #expect(await model([printed, state]).targets.count == 2)
        #expect(await model([printed, vietnam[1]]).targets.map(\.key) == [vietnamKeys[0]])
    }

    @Test("A misprinted number and an embassy's files keep the files' name")
    func theFilesKeepTheirName() async {
        let visit = await model([
            Note("frus1969-76v24", "d157", files: "OASD/ISA Files", "Source: Washington National Records Center, OASD/ISA Files: FRC 330–4–083, Box 25, Saudi Arabia 1971. Confidential."),
            Note("frus1961-63v24", "d13", files: "Bangkok Embassy Files", "Source: Washington National Records Center, Bangkok Embassy Files: FRC 68 A 5612, 350 Political Affairs—Laos (C), 1961. Secret; Limited Distribution."),
        ])
        #expect(visit.targets.map(\.key).sorted() == ["coll||Bangkok Embassy Files", "coll||OASD/ISA Files"])
        #expect(visit.targets.allSatisfy { $0.formerKeys.isEmpty })
    }

    @Test("A choice saved on an agency's files follows its documents to their shipment, and to none where they are from several")
    func anAgencysFilesChoice() async {
        let old = "coll||OSD/ISA Files", own = "coll||FRC 62 A 1698"
        let row = Self.stored(old, tier: Self.dayOne, note: "Ask Suitland"), excluded = Self.stored(old, included: false)
        // One shipment, with none of the National Archives' notes, and with two of them.
        for (notes, key) in [([vietnam[0], vietnam[3]], own), (Array(vietnam[0...3]), vietnamKeys[0])] {
            let overlay = await Self.derive(notes, [row]).overlay
            #expect(overlay.tier(for: key) == Self.dayOne && overlay.notes[key] == "Ask Suitland", "\(key)")
            #expect(overlay.inheritedKeys == [key: old] && overlay.orphanKeys.isEmpty && overlay.superseded.isEmpty, "\(key)")
        }
        let several = await Self.derive(vietnam, [row]).overlay
        #expect(several.divided == [old: .init(targetKeys: vietnamKeys, excluded: false)] && several.orphanKeys == [old])
        #expect(several.tierAssignments == [old: Self.dayOne.id] && several.notes == [old: "Ask Suitland"], "kept, and on none of the three")
        // Its exclusion follows too, but takes none of the National Archives' documents out of the packet.
        #expect(await Self.derive([vietnam[0], vietnam[3]], [excluded]).overlay.excludedKeys == [own])
        let shared = await Self.derive(Array(vietnam[0...3]), [excluded]).overlay
        #expect(shared.excludedKeys.isEmpty && shared.superseded == [old: .init(targetKey: vietnamKeys[0], excluded: true)])
        // Where a note that prints no number it can go by keeps the files' name, so does the choice.
        let named = [Note("frus1969-76v24", "d157", files: "OASD/ISA Files", "Source: Washington National Records Center, OASD/ISA Files: FRC 330–4–083, Box 25, Saudi Arabia 1971. Confidential."),
                     Note("frus1969-76ve05p2", "d128", files: "OASD/ISA Files", "Source: Washington National Records Center, OASD/ISA Files, FRC 75–0125, Box 15, Morocco 000.1, 1972.")]
        let live = await Self.derive(named, [Self.stored("coll||OASD/ISA Files", tier: Self.dayTwo)]).overlay
        #expect(live.tierAssignments == ["coll||OASD/ISA Files": Self.dayTwo.id] && live.inheritedKeys.isEmpty && live.orphanKeys.isEmpty)
    }

    /// The target's key is the National Archives' once a note with the record group joins the visit, and its own again when it leaves.
    @Test("A choice made on a shipment stays with it when a note with its record group joins the visit, or leaves it")
    func aShipmentsChoiceStays() async {
        let own = "coll||FRC 62 A 1698"
        let joined = await Self.derive(Array(vietnam[0...3]), [Self.stored(own, tier: Self.dayTwo, included: false, note: "Ask first")]).overlay
        #expect(joined.tier(for: vietnamKeys[0]) == Self.dayTwo && joined.notes[vietnamKeys[0]] == "Ask first" && joined.excludedKeys == [vietnamKeys[0]])
        #expect(joined.storedKeys == [vietnamKeys[0]: own] && joined.orphanKeys.isEmpty && joined.superseded.isEmpty, "one row, whichever key the target has")
        let left = await Self.derive([vietnam[0]], [Self.stored(vietnamKeys[0], tier: Self.dayTwo)]).overlay
        #expect(left.tier(for: own) == Self.dayTwo && left.orphanKeys.isEmpty)
    }

    // MARK: The Central Intelligence Agency's records, by job (the owner's answer 950)

    @Test("Each job number is a target with its boxes, called by its files and its number, and the notes that print none share one")
    func eachJobIsATarget() async throws {
        let visit = await model(agency)
        let targets = Dictionary(uniqueKeysWithValues: visit.targets.map { ($0.key, $0) })
        try #require(Set(targets.keys) == Set(agencyKeys), "\(targets.keys)")
        #expect(agencyKeys.map { targets[$0]?.label } == ["DDI Files, Job 79T00937A, Central Intelligence Agency", "DDO Files, Job 79–01228A, Central Intelligence Agency",
                                                          "No job number, Central Intelligence Agency"])
        let boxes: [[TripPacketModel.BoxLine]?] = [[.init(words: "", boxes: ["1"])], [.init(words: "", boxes: ["11", "29"])], []]
        #expect(agencyKeys.map { targets[$0]?.boxes } == boxes)
        #expect(visit.targets.allSatisfy { $0.facility == .centralIntelligenceAgency && $0.isAtTheCIA && !$0.isUnplaced && $0.resolution == nil })
        #expect(visit.targets.allSatisfy { $0.formerKeys == ["coll|Central Intelligence Agency|"] }, "the one key they all had")
        #expect(ArchiveVisitCounts.sectionHeadings(of: visit.targets) == ["At the Central Intelligence Agency"] && visit.repositoryNames.isEmpty)
    }

    @Test("A job printed two ways is one target, under the form most of its notes print, and one the parse cut short has its whole number")
    func oneJobTwoForms() async {
        let visit = await model([
            Note("frus1951-54Iran", "d13", job: "79R01012A", "Source: Central Intelligence Agency, NIC Files, Job 79R01012A, Box 2, Folder 5, NIE –6: Iran. Secret."),
            Note("frus1969-76v07", "d9", job: "79–R01012A", "Source: Central Intelligence Agency, NIC Files: Job 79–R01012A, Box 390, SNIE 57–70, Outlook for Cambodia. Secret; Spoke."),
            Note("frus1969-76v10", "d111", job: "79–R01012A", "Source: Central Intelligence Agency, NIC Files, Job 79–R01012A, Box 469, National Intelligence Estimates, Folder 1, NIE 53/14.3–73. Secret."),
            Note("frus1961-63v19", "d29", job: "79", "Source: Central Intelligence Agency, Job 79 R 01012A, ODDI Registry of NIE and SNIE Files, Box 184. Secret."),
        ])
        #expect(visit.targets.map(\.key) == ["coll|Central Intelligence Agency|Job 79–R01012A"], "\(visit.targets.map(\.key))")
        #expect(visit.targets.first?.label == "NIC Files, Job 79–R01012A, Central Intelligence Agency")
        #expect(visit.targets.first?.boxes == [.init(words: "", boxes: ["2", "184", "390", "469"])])
        // A choice saved under another form of the number is still this job's.
        #expect(ArchiveVisitTargetKeys.sameTarget(stored: "coll|Central Intelligence Agency|Job 79R1012A", derived: "coll|Central Intelligence Agency|Job 79–R01012A"))
        #expect(!ArchiveVisitTargetKeys.sameTarget(stored: "coll|Central Intelligence Agency|Job 79R01012", derived: "coll|Central Intelligence Agency|Job 79–R01012A"))
    }

    /// `frus1964-68v10` prints McCone's files with no job number, each in a box.
    @Test("The notes that print no job number list their boxes under what they print before them")
    func boxesWithNoJob() async {
        let visit = await model([
            Note("frus1964-68v10", "d2", job: nil, "Source: Central Intelligence Agency, DCI (McCone) Files, DCI Meetings with the President, 01 January–30 April 1964, Box 6. No classification marking."),
            Note("frus1951-54Iran", "d189", job: nil, "Source: Central Intelligence Agency. Secret."),
        ])
        #expect(visit.targets.first?.boxes == [.init(words: "DCI (McCone) Files, DCI Meetings with the President, 01 January–30 April 1964", boxes: ["6"])])
        #expect(visit.targets.first?.documentsWithoutBox == 1)
    }

    /// The Agency's records had one target, so a visit that cites several jobs has nowhere to show what was saved on it.
    @Test("A choice saved on the Agency's one target follows its documents to one job, and to none where they are in several")
    func theAgencysChoice() async {
        let row = Self.stored("coll|Central Intelligence Agency|", tier: Self.dayOne, included: false, note: "File a request")
        let one = await Self.derive([agency[1], agency[2]], [row])
        #expect(one.overlay.tier(for: agencyKeys[1]) == Self.dayOne && one.overlay.notes[agencyKeys[1]] == "File a request")
        #expect(one.overlay.excludedKeys == [agencyKeys[1]] && one.overlay.orphanKeys.isEmpty)
        let several = await Self.derive(agency, [row])
        #expect(several.overlay.divided == ["coll|Central Intelligence Agency|": .init(targetKeys: agencyKeys.sorted(), excluded: true)])
        #expect(several.overlay.orphanKeys == ["coll|Central Intelligence Agency|"] && several.overlay.excludedKeys.isEmpty, "kept under Stored targets, and nothing leaves the packet")
        #expect(several.overlay.notes == ["coll|Central Intelligence Agency|": "File a request"])
        // The notes that print no number are no exception: what was saved on every record isn't theirs alone.
        let none = await Self.derive([agency[1], agency[3]], [row])
        #expect(none.overlay.divided["coll|Central Intelligence Agency|"]?.targetKeys == [agencyKeys[1], agencyKeys[2]].sorted())
        #expect(ArchiveVisitCopy.storedTargetName(forKey: "coll|Central Intelligence Agency|") == "Central Intelligence Agency")
        #expect(ArchiveVisitCopy.storedTargetName(forKey: agencyKeys[1]) == "Job 79–01228A, Central Intelligence Agency", "what a device on 1.1.1 calls a new one")
    }

    // MARK: The packet

    /// Each document's line in the packet, of the visit's first target.
    private static func lines(_ visit: TripPacketModel) -> [String] {
        (visit.targets.first?.drawnFrom ?? []).map { TripPacketExporter.drawnFromLine(for: $0) }
    }

    private static func rows(_ notes: [Note]) async throws -> [String] {
        let visit = await model(notes)
        return try TripPacketExporter(model: visit, projectName: "P").targetRows(#require(visit.targets.first))
    }

    @Test("The packet prints a series' boxes under it, and each document's own on its line")
    func thePacketPrintsTheBoxes() async throws {
        let rows = try await Self.rows(Tehran.all)
        let printed = ["### Tehran Embassy Files, RG 84, National Archives", "", "7 documents published from this file",
                       "1950–1952, classified general records: boxes 10 and 29", "1953–1955, classified general files: box 10",
                       "1953–1955, classified general records: box 9", "General classified records: box 14",
                       "Lot 60 F 86 — 1 document", "  General records, 1953–1955: box 7", "", "Published from this file:"]
        #expect(Array(rows.prefix(printed.count)) == printed, "\(rows.prefix(printed.count + 2).joined(separator: "\n"))")
        #expect(rows.contains("  - FRUS, frus1951-54Iran, Document 151 — Box 10."))
        #expect(rows.contains("  - FRUS, frus1951-54Iran, Document 324 — Box 9."))
    }

    @Test("The email's list of records gives the boxes too")
    func theEmailGivesTheBoxes() async throws {
        let visit = await model([Tehran.d42, Tehran.d151] + boxSeventy)
        let email = TripPacketExporter(model: visit, projectName: "P").inquiryDrafts
        #expect(email.contains("""
              - Tehran Embassy Files, RG 84, National Archives (2 documents published from this file)
                1950–1952, classified general records: boxes 10 and 29
            """), "\(email)")
        #expect(email.contains("""
              - OSD Files, FRC 330–76–0197, RG 330, National Archives (1 document published from this file)
                Box 70
            """), "\(email)")
    }

    @Test("A target some of whose notes print no box says how many")
    func documentsWithNoBox() async throws {
        let rows = try await Self.rows(gti)
        #expect(Array(rows.prefix(5)) == ["### GTI Files, Lot 57 D 529, RG 59, National Archives", "", "2 documents published from this file",
                                          "Box 40", "FRUS gives no box for 1 document."], "\(rows.prefix(6))")
        let none = try await Self.rows([gti[1]])
        #expect(!none.contains { $0.localizedCaseInsensitiveContains("box") }, "nothing is said of boxes where no note prints one: \(none)")
    }

    /// NARA's guidance asks that a central-file citation carry no box, and 21 notes of 5,963 print one all the same.
    @Test("A central-file series says why it has no boxes, and of which documents where some notes print one")
    func centralFilesBoxes() async throws {
        let (boxed, first, second) = (centralFiles[0], centralFiles[1], centralFiles[2])
        let why = ", because NARA's citation guidance asks that central-file citations carry none. You will need "
        #expect(try await Self.rows([first, second]).contains { $0.hasPrefix("FRUS Explorer gives no box numbers here" + why + "them") })
        let mixed = try await Self.rows([boxed, first, second])
        #expect(mixed.contains("Box 2045"))
        #expect(mixed.contains { $0.hasPrefix("FRUS Explorer gives no box number for the other 2 documents" + why + "them") }, "\(mixed)")
        #expect(!mixed.contains { $0.hasPrefix("FRUS gives no box") }, "said once")
        #expect(mixed.contains("  - FRUS, frus1969-76ve03, Document 206 — file POL 13-10 ARAB, Box 2045."), "\(mixed)")
        #expect(try await Self.rows([boxed, first]).contains { $0.hasPrefix("FRUS Explorer gives no box number for the other document" + why + "it") })
        #expect(try await !Self.rows([boxed]).contains { $0.contains(why) }, "every note prints its box")
    }

    @Test("A library's box reads as a box, and not as a file")
    func aLibrarysBox() {
        func line(_ designation: String?, box: String? = nil) -> String {
            TripPacketExporter.drawnFromLine(for: .init(volumeId: "v", documentId: "d1", citation: "FRUS, Document 1.", fileDesignation: designation,
                                                        documentDay: nil, sourceNote: "", box: box))
        }
        #expect(line("Box 4") == "FRUS, Document 1 — Box 4.")
        #expect(line("POL 27 VIET S") == "FRUS, Document 1 — file POL 27 VIET S.")
        #expect(line("788.00/3–151", box: "2045") == "FRUS, Document 1 — file 788.00/3–151, Box 2045.")
        #expect(line(nil, box: "29") == "FRUS, Document 1 — Box 29.")
        #expect(line(nil) == "FRUS, Document 1.")
    }

    // MARK: Records that FRUS cites in Suitland

    /// The index stores them as the National Archives', so a visit sent its reader to College Park and said nothing. The packet had a
    /// sentence for it that no target could reach.
    @Test("A target FRUS cites at the Washington National Records Center says so, and says of how many documents where it's of some")
    func theRecordsCenter() async throws {
        // An agency's own files, which the index gives no archive, and a lot, which it gives the Department of State.
        let latinAmerica = [
            Note("frus1961-63v10-12mSupp", "d24", stateLot: "61 D 298", series: nil, "Chilean attitude toward Cuban problem; aid to Chile Christian Democratic Party. Confidential. 2 pp. DOS, Task Force on Latin America Files: Lot 61 D 298, Chile."),
            Note("frus1961-63v10-12mSupp", "d180", stateLot: "61 D 298", series: "Box 9", "Mexican oil import problem. Secret. 3 pp. WNRC, RG 59, TFLA Subject and Chron Files: Lot 61 D 298, Box 9."),
        ], lot = "lot|61D298"
        let visit = await model(boxSeventy + jointChiefs + Tehran.all + defense + latinAmerica), jcs = "coll|National Archives|JCS Files"
        let targets = Dictionary(uniqueKeysWithValues: visit.targets.map { ($0.key, $0) })
        #expect(targets.mapValues(\.documentsAtRecordsCenter) == [accessionKeys[0]: 1, accessionKeys[1]: 1, jcs: 3, Tehran.key: 0, lot: 1,
                                                                   defenseKeys[0]: 1, defenseKeys[1]: 1, defenseKeys[2]: 1, defenseKeys[3]: 1])
        #expect(visit.targets.allSatisfy { $0.facility.chapterHeading == ResearchFacilityResolver.collegePark }, "each stays in College Park's list")
        let exporter = TripPacketExporter(model: visit, projectName: "P")
        func lines(_ key: String) throws -> [String] { try exporter.targetRows(#require(targets[key])).filter { $0.contains("Records Center") } }
        #expect(try lines(accessionKeys[0]) == ["FRUS cites these records at the Washington National Records Center in Suitland, Maryland. Ask staff where they are now."])
        #expect(try lines(jcs) == ["FRUS cites 3 of these 6 documents at the Washington National Records Center in Suitland, Maryland. Ask staff where they are now."])
        #expect(try lines(defenseKeys[0]) == lines(accessionKeys[0]))
        #expect(try lines(lot) == ["FRUS cites 1 of these 2 documents at the Washington National Records Center in Suitland, Maryland. Ask staff where they are now."])
        #expect(try lines(Tehran.key).isEmpty)
    }

    @Test("The email marks each such file it lists, and asks once where they are now")
    func theEmailAsksWhereTheyAre() async {
        func email(_ notes: [Note]) async -> String { TripPacketExporter(model: await model(notes), projectName: "P").inquiryDrafts }
        let some = await email(boxSeventy + Tehran.all)
        #expect(some.components(separatedBy: "\n    Cited at the Washington National Records Center\n").count == 3, "\(some)")
        #expect(some.contains("\n\nQuestions:\n  - FRUS cites some of the records above at the Washington National Records Center. Where are they now?"), "\(some)")
        #expect(await email(boxSeventy).contains("  - FRUS cites the records above at the Washington National Records Center. Where are they now?"))
        let none = await email(Tehran.all)
        #expect(!none.contains("Records Center") && !none.contains("Questions:"), "\(none)")
    }

    // MARK: Which files the email names (the owner's answer 966)

    /// By the alphabet, *Central Files* came first and *Tehran Embassy Files*, with seven documents, wasn't named.
    @Test("The email names the files the reader has put in a tier first, in the tiers' order, and then the ones with the most documents")
    func theEmailsTwelve() async {
        let visit = await Self.derive(
            Tehran.all + jointChiefs + vietnam + centralFiles + gti + intelligence + [bergsten] + boxSeventy + defense,
            [Self.stored(defenseKeys[3], tier: Self.dayTwo), Self.stored("coll|National Archives|GTI Files", tier: Self.dayOne)])
        #expect(visit.model.targets.count == 15)
        let named = TripPacketExporterTests.recordsOfInterest(
            in: TripPacketExporter(model: visit.model, projectName: "P", overlay: visit.overlay).inquiryDrafts)
        #expect(named == [
            "GTI Files, Lot 57 D 529, RG 59, National Archives (2 documents published from this file)",
            "OSD Files, FRC 330–800025 (1 document published from this file)",
            "Tehran Embassy Files, RG 84, National Archives (7 documents published from this file)",
            "JCS Files, RG 218, National Archives (6 documents published from this file)",
            "OSD/ISA Files, FRC 64 A 2170, RG 330, National Archives (6 documents published from this file)",
            "OSD/ISA Files, FRC 62 A 1698, RG 330, National Archives (4 documents published from this file)",
            "OSD/ISA Files, FRC 63 A 1672, RG 330, National Archives (4 documents published from this file)",
            "Central Files 1970–73, RG 59, National Archives (3 documents published from this file)",
            "RG 263, National Archives (2 documents published from this file)",
            "OSD Files, FRC 330–76–0197, RG 330, National Archives (1 document published from this file)",
            "OSD Files, FRC 330–780002 (1 document published from this file)",
            "OSD Files, FRC 330–780011 (1 document published from this file)",
            "…and 3 more targets, not listed here.",
        ], "\(named)")
    }

    // MARK: Choices saved in 1.1.1

    private static let planId = UUID(uuidString: "0B1C2D3E-4F50-4617-8293-A4B5C6D7E8F9")!
    private static let dayOne = ArchiveVisitTier(label: "Day one", order: 0), dayTwo = ArchiveVisitTier(label: "Day two", order: 1)

    private static func stored(_ key: String, tier: ArchiveVisitTier? = nil, included: Bool = true, note: String? = nil, minute: Double = 0)
        -> ArchiveVisitTargetExport {
        let day = Date(timeIntervalSince1970: 1_780_000_000 + minute * 60)
        return ArchiveVisitTargetExport(id: ArchiveVisitPlanWrites.derivedChildId(planId: planId, key: key), targetKey: key, tierId: tier?.id,
                                        included: included, userNote: note, createdAt: day, lastModified: day)
    }

    private static func derive(_ notes: [Note], _ rows: [ArchiveVisitTargetExport]) async -> ArchiveVisitDerivation.Derived {
        let day = Date(timeIntervalSince1970: 1_780_000_000)
        let plan = ArchiveVisitPlanExport(
            id: planId, name: "P", inquiryText: nil, projectIds: [], tiers: [dayOne, dayTwo], deliverables: ArchiveVisitDeliverables(),
            documents: notes.map { ArchiveVisitDocumentExport(id: UUID(), documentKey: $0.key, includeSource: true, includeExternalRefs: false,
                                                              createdAt: day, lastModified: day) },
            targets: rows, createdAt: day, lastModified: day)
        return await ArchiveVisitDerivation.derive(plan: plan, indexedVolumeIds: Set(notes.map(\.volume)), dataSource: Stub(sources: notes.map(\.record)),
                                                   indexes: TripPacketIndexes())
    }

    /// The visit whose packet `ExportProofTests` prints: a series with its boxes and a lot's, two accessions, a central file some of
    /// whose notes print a box, a series some of whose notes print none, two notes that name only a record group, two libraries'
    /// collections, one of them with a note that prints no box, a lot cited through the Department of State, a shipment that one note
    /// cites with its record group and one without, one that only an agency's own note cites, an agency's own files that name no place,
    /// and the Central Intelligence Agency's, by job; with a tier and a note saved in 1.1.1 on box 29 and on "Box 70".
    static func visitForTheProof() async -> ArchiveVisitDerivation.Derived {
        await derive(Tehran.all + gti + boxSeventy + centralFiles + intelligence + carter + [johnson[0], johnson[8]] + vance
                        + [vietnam[0], vietnam[1], defense[0]] + mutualSecurity + agency,
                     [stored(Tehran.d42.formerKey, tier: dayOne, note: "Ask for this box first"), stored("coll|National Archives|Box 70", tier: dayTwo)])
    }

    @Test("A tier and a note saved on one box show on its series")
    func aBoxsChoiceMovesToItsSeries() async {
        let visit = await Self.derive(Tehran.all, [Self.stored(Tehran.d42.formerKey, tier: Self.dayOne, note: "Ask for this one first")])
        #expect(visit.overlay.tier(for: Tehran.key) == Self.dayOne)
        #expect(visit.overlay.notes[Tehran.key] == "Box 29: Ask for this one first", "it was written of one box, and says which")
        #expect(visit.overlay.orphanKeys.isEmpty && visit.overlay.superseded.isEmpty && visit.overlay.divided.isEmpty)
        #expect(visit.overlay.inheritedKeys == [Tehran.key: Tehran.d42.formerKey] && visit.overlay.storedKeys.isEmpty)
        // One that names its box already, and one on a series with that box alone, stand as they were written.
        let named = await Self.derive(Tehran.all, [Self.stored(Tehran.d42.formerKey, note: "Start with box 29")])
        #expect(named.overlay.notes[Tehran.key] == "Start with box 29")
        let another = await Self.derive(Tehran.all, [Self.stored(Tehran.d151.formerKey, note: "After box 101")])
        #expect(another.overlay.notes[Tehran.key] == "Box 10: After box 101", "box 101 isn't box 10")
        let alone = await Self.derive([Tehran.d42, Tehran.d72], [Self.stored(Tehran.d42.formerKey, note: "Ask for this one first")])
        #expect(alone.overlay.notes[Tehran.key] == "Ask for this one first")
    }

    /// The series' own row, where 1.1.1 kept its boxes 1 to 9, is shown before a box's; without one, the first made is.
    @Test("Where two boxes of a series have their own, the series shows one and keeps the other")
    func twoBoxesChoices() async {
        let twentyNine = Self.stored(Tehran.d42.formerKey, tier: Self.dayOne, note: "First", minute: 1)
        let ten = Self.stored(Tehran.d151.formerKey, tier: Self.dayTwo, note: "Second", minute: 2)
        let both = await Self.derive(Tehran.all, [ten, twentyNine])
        #expect(both.overlay.tier(for: Tehran.key) == Self.dayOne && both.overlay.notes[Tehran.key] == "Box 29: First")
        #expect(both.overlay.superseded == [Tehran.d151.formerKey: .init(targetKey: Tehran.key, excluded: false)])
        #expect(both.overlay.tierAssignments[Tehran.d151.formerKey] == Self.dayTwo.id && both.overlay.notes[Tehran.d151.formerKey] == "Second",
                "the other keeps its tier and note")
        let withOwn = await Self.derive(Tehran.all, [ten, twentyNine, Self.stored(Tehran.key, note: "The series", minute: 3)])
        #expect(withOwn.overlay.notes[Tehran.key] == "The series" && withOwn.overlay.tier(for: Tehran.key) == nil)
        #expect(Set(withOwn.overlay.superseded.keys) == [Tehran.d42.formerKey, Tehran.d151.formerKey])
    }

    @Test("A choice saved on “Box 70” is kept, and names the two targets its documents are in now")
    func boxSeventysChoiceIsKept() async throws {
        let row = Self.stored("coll|National Archives|Box 70", tier: Self.dayOne, included: false, note: "Ask Suitland")
        let visit = await Self.derive(boxSeventy, [row])
        #expect(visit.overlay.divided == ["coll|National Archives|Box 70": .init(targetKeys: accessionKeys, excluded: true)])
        #expect(visit.overlay.orphanKeys == ["coll|National Archives|Box 70"], "listed under Stored targets")
        #expect(visit.overlay.tierAssignments == ["coll|National Archives|Box 70": Self.dayOne.id])
        #expect(visit.overlay.notes == ["coll|National Archives|Box 70": "Ask Suitland"])
        #expect(visit.overlay.excludedKeys.isEmpty, "neither target leaves the packet")
        // Where one box answers for them, both stay.
        let one = await Self.derive([boxSeventy[0]], [row])
        #expect(one.overlay.tier(for: accessionKeys[0]) == Self.dayOne && one.overlay.notes[accessionKeys[0]] == "Ask Suitland")
        #expect(one.overlay.excludedKeys == [accessionKeys[0]] && one.overlay.divided.isEmpty && one.overlay.orphanKeys.isEmpty)
        #expect(one.overlay.inheritedKeys == [accessionKeys[0]: "coll|National Archives|Box 70"] && one.overlay.storedKeys.isEmpty,
                "and a new choice goes to a row of its own")
    }

    /// 1.1.1's shared "National Archives" target.
    @Test("A choice saved on “National Archives” follows its documents to one target, and to none where they are in several")
    func theSharedTargetsChoice() async {
        let row = Self.stored("coll|National Archives|", note: "Suitland?")
        let one = await Self.derive([bergsten], [row])
        #expect(one.overlay.notes["coll|National Archives|Records of Assistant Secretary of the Treasury for International Affairs C. Fred Bergsten"] == "Suitland?")
        let several = await Self.derive([bergsten, intelligence[0]], [row])
        #expect(several.overlay.divided["coll|National Archives|"]?.targetKeys.count == 2)
        #expect(several.overlay.notes == ["coll|National Archives|": "Suitland?"])
    }

    @Test("A box's exclusion doesn't take the other boxes out of the packet")
    func aBoxsExclusion() async {
        let one = await Self.derive(Tehran.all, [Self.stored(Tehran.d42.formerKey, included: false, note: "Not this one")])
        #expect(one.overlay.excludedKeys.isEmpty, "box 29 alone was excluded")
        #expect(one.overlay.superseded == [Tehran.d42.formerKey: .init(targetKey: Tehran.key, excluded: true)])
        #expect(one.overlay.notes == [Tehran.d42.formerKey: "Not this one"], "kept, under its own name")
        // Beside a box with a tier, the tier shows, though the excluded box's row is older.
        let two = await Self.derive(Tehran.all, [Self.stored(Tehran.d42.formerKey, included: false, minute: 1),
                                                 Self.stored(Tehran.d151.formerKey, tier: Self.dayOne, minute: 2)])
        #expect(two.overlay.excludedKeys.isEmpty && two.overlay.tier(for: Tehran.key) == Self.dayOne)
        // Boxes 1 to 9 were the series' own target, and weren't excluded with box 29: in this visit, box 9.
        for (documents, box) in [([Tehran.d42, Tehran.d324], Tehran.d42.formerKey), ([Tehran.d324], "coll|National Archives|Tehran Embassy Files, Box 42")] {
            let low = await Self.derive(documents, [Self.stored(box, tier: Self.dayTwo, included: false)])
            #expect(low.overlay.excludedKeys.isEmpty, "\(box)")
            #expect(low.overlay.superseded == [box: .init(targetKey: Tehran.key, excluded: true)], "\(box)")
        }
        // A visit that reaches only that box, or whose every box was excluded, leaves the series out.
        let only = await Self.derive([Tehran.d42, Tehran.d72], [Self.stored(Tehran.d42.formerKey, included: false)])
        #expect(only.overlay.excludedKeys == [Tehran.key])
        let every = await Self.derive([Tehran.d42, Tehran.d151], [Self.stored(Tehran.d42.formerKey, included: false), Self.stored(Tehran.d151.formerKey, included: false)])
        #expect(every.overlay.excludedKeys == [Tehran.key])
    }

    /// Writes one change through the kit's rule, as the app applies it, and derives again.
    private static func writing(_ notes: [Note], _ rows: [ArchiveVisitTargetExport],
                                _ change: (ArchiveVisitOverlay, [ArchiveVisitTargetExport]) -> ArchiveVisitPlanWrites.TargetRow) async
        -> (rows: [ArchiveVisitTargetExport], overlay: ArchiveVisitOverlay) {
        var rows = rows
        switch change(await derive(notes, rows).overlay, rows) {
        case .stored(let row): rows[row.index] = row.record
        case .minted(let record): rows.append(record)
        }
        return (rows, await derive(notes, rows).overlay)
    }

    @Test("A new choice for the series is the series' own, starts from what it showed, and leaves the box's row alone")
    func aWriteMintsTheSeriesRow() async {
        let box = Self.stored(Tehran.d42.formerKey, tier: Self.dayOne, note: "Ask first")
        let excluded = await Self.writing(Tehran.all, [box]) {
            ArchiveVisitPlanWrites.settingIncluded(false, forKey: Tehran.key, resolvedBy: $0, among: $1, planId: Self.planId)
        }
        #expect(excluded.rows.map(\.targetKey) == [Tehran.d42.formerKey, Tehran.key])
        #expect(excluded.rows[0] == box, "another device still on 1.1.1 finds the box's row as it was")
        #expect(excluded.overlay.excludedKeys == [Tehran.key], "the choice takes effect")
        #expect(excluded.overlay.tier(for: Tehran.key) == Self.dayOne && excluded.overlay.notes[Tehran.key] == "Box 29: Ask first", "and changes nothing else")
        #expect(excluded.rows[1].userNote == "Box 29: Ask first", "the series' own row keeps what it showed")
        #expect(excluded.overlay.superseded.keys.sorted() == [Tehran.d42.formerKey])
        // And back again, on the series' own row.
        let included = await Self.writing(Tehran.all, excluded.rows) {
            ArchiveVisitPlanWrites.settingIncluded(true, forKey: Tehran.key, resolvedBy: $0, among: $1, planId: Self.planId)
        }
        #expect(included.rows.count == 2 && included.overlay.excludedKeys.isEmpty)
        // Including a series whose every box was excluded.
        let every = [Tehran.d42, Tehran.d151].map { Self.stored($0.formerKey, included: false) }
        let back = await Self.writing([Tehran.d42, Tehran.d151], every) {
            ArchiveVisitPlanWrites.settingIncluded(true, forKey: Tehran.key, resolvedBy: $0, among: $1, planId: Self.planId)
        }
        #expect(back.overlay.excludedKeys.isEmpty)
    }

    @Test("A choice saved on a box whose documents have left the visit still shows on its series")
    func aBoxNoLongerInTheVisit() async {
        let visit = await Self.derive([Tehran.d151], [Self.stored("coll|National Archives|Tehran Embassy Files, Box 42", tier: Self.dayTwo)])
        #expect(visit.overlay.tier(for: Tehran.key) == Self.dayTwo && visit.overlay.orphanKeys.isEmpty)
        let box = await Self.derive([Tehran.d151], [Self.stored("coll|National Archives|Box 42", tier: Self.dayTwo)])
        #expect(box.overlay.orphanKeys == ["coll|National Archives|Box 42"], "a box with no series names none")
    }

    @Test("The coverage report counts a divided target apart from one the plan no longer leads to")
    func theCoverageReportsWords() async {
        let visit = await Self.derive(boxSeventy, [Self.stored("coll|National Archives|Box 70", note: "Ask Suitland"), Self.stored("lot|99Z999", note: "Gone")])
        let report = TripPacketExporter(model: visit.model, projectName: "P", overlay: visit.overlay).coverageReport
        #expect(report.contains("This plan keeps your tiers, notes, and exclusions for 2 targets. Of these targets, 1 comes from none of the plan's indexed documents. FRUS Explorer keeps it, labeled, and never deletes it. The documents behind 1 of these targets are now in several targets. FRUS Explorer cannot tell which of them you meant, so none shows its tier or note. It keeps that one, labeled, and never deletes it."), "\(report)")
    }

    // MARK: The access line (issue 2389)

    @Test("An access line asks something of the reader where a series is restricted, or one has no recorded status", arguments: [
        ("Unrestricted", 1, 0, false), ("Restricted - Partly", 1, 0, true), ("Restricted - Possibly", 1, 0, true), ("Restricted - Fully", 1, 0, true),
        ("Undetermined", 1, 0, true), ("Unrestricted", 3, 0, false), ("Unrestricted", 3, 2, true), ("", 3, 3, true),
    ] as [(String, Int, Int, Bool)])
    func whatAnAccessLineAsks(status: String, claimants: Int, unmeasured: Int, asks: Bool) {
        let restriction = TripPacketModel.TargetRestriction(worstCoveredStatus: status, worstSeverity: .from(accessStatus: status), claimantSeriesTitle: nil,
                                                            claimantCount: claimants, unmeasuredClaimantCount: unmeasured)
        #expect(restriction.needsAsking == asks)
    }
}
