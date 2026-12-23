// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
@testable import AdministrationProfilesIndexGeneratorCore
// The kit has an `AdministrationProfilesIndex` of its own, which this suite names by its module.
@testable import FRUSCoreKit

/// The days two presidents share, as the administration profiles count them (row L168): each document of such a day once,
/// for the president in office when it was written, by the bundled list and the rule the app's Chronology uses. The list
/// and the rule have their own suite in the kit, `PresidentialHandoversTests`.
///
/// Version history:
///   1.0 — 2026-12-22: L168 — initial implementation
@Suite("L168: the days two presidents share, in the administration profiles")
struct SharedDaysTests {

    /// A file the app bundles, in the repository.
    private static func resource(_ name: String) -> URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/Resources/\(name)")
    }

    /// The bundled list and administrations.
    private static func bundled() throws -> (list: PresidentialHandovers, administrations: [Administration]) {
        (try PresidentialHandovers(contentsOf: resource("presidential-handovers.json")),
         try AdministrationsTable.load(from: resource("administrations.json")).administrations)
    }

    /// Four telegrams of `frus1945v05`, trimmed to their datelines: one of 11 April 1945; the Secretary of State's of
    /// 2 p.m. and of 8 p.m. on the 12th, either side of Roosevelt's death; and one printed with no hour, which no list has.
    private static let volume = """
    <TEI xmlns="http://www.tei-c.org/ns/1.0" xmlns:frus="http://history.state.gov/frus/ns/1.0"><text><body>
      <div frus:doc-dateTime-max="1945-04-11T23:59:59-05:00" frus:doc-dateTime-min="1945-04-11T00:00:00-05:00" type="document" xml:id="d173">
        <opener><dateline><date when="1945-04-11">April 11, 1945</date></dateline></opener></div>
      <div frus:doc-dateTime-max="1945-04-12T13:00:00-05:00" frus:doc-dateTime-min="1945-04-12T13:00:00-05:00" type="document" xml:id="d174">
        <opener><dateline><placeName>Washington</placeName>, <date when="1945-04-12T14:00:00-04:00">April 12, 1945—2 <hi rend="italic">p.m.</hi></date></dateline></opener></div>
      <div frus:doc-dateTime-max="1945-04-12T19:00:00-05:00" frus:doc-dateTime-min="1945-04-12T19:00:00-05:00" type="document" xml:id="d973">
        <opener><dateline><date when="1945-04-12T20:00:00-04:00">April 12, 1945—8 p.m.</date></dateline></opener></div>
      <div frus:doc-dateTime-max="1945-04-12T23:59:59-05:00" frus:doc-dateTime-min="1945-04-12T00:00:00-05:00" type="document" xml:id="d9000">
        <opener><dateline><date when="1945-04-12">April 12, 1945</date></dateline></opener></div>
      <div frus:doc-dateTime-max="1945-04-30T23:59:59-05:00" frus:doc-dateTime-min="1945-04-01T00:00:00-05:00" type="document" xml:id="d9001">
        <opener><dateline><date when="1945-04">April 1945</date></dateline></opener></div>
    </body></text></TEI>
    """

    /// Each administration's documents of one day, by its id, for the volume under `volumeId`.
    private static func counts(_ volumeId: String, handovers: PresidentialHandovers?,
                               _ administrations: [Administration]) -> [String: Int] {
        let index = ProfileAggregator.aggregate(
            administrations: administrations,
            volumes: [.init(volumeId: volumeId, documents: DocumentDateExtractor.extractDocuments(fromXML: Data(volume.utf8)))],
            handovers: handovers, schemaVersion: 1, generated: "2026-12-22")
        return Dictionary(uniqueKeysWithValues: index.administrations.filter { $0.pointDocCount > 0 }.map { ($0.id, $0.pointDocCount) })
    }

    @Test("A document dated on the day the presidency changed counts once, for the president in office when it was written")
    func aSharedDayCountsByTheHour() throws {
        let (list, administrations) = try Self.bundled()
        // By the list, d174 is Roosevelt's and d973 Truman's; d9000 prints no hour and goes with most of the working day.
        #expect(Self.counts("frus1945v05", handovers: list, administrations) == ["f-roosevelt": 3, "truman": 1])
        // In a volume the list has never seen, the hours the documents print say the same.
        #expect(Self.counts("frus1945v99", handovers: list, administrations) == ["f-roosevelt": 3, "truman": 1])
        // The day alone gave all three to Truman, as every run before L168 did.
        #expect(Self.counts("frus1945v05", handovers: nil, administrations) == ["f-roosevelt": 1, "truman": 3])
    }

    @Test("A document dated to a span still counts in every term it meets")
    func aSpanCountsInEveryTerm() throws {
        let (list, administrations) = try Self.bundled()
        // The list gives this span to Andrew Johnson, which the app's Chronology follows and the profiles don't.
        let dates = DocumentDate.range(start: "1865-04-09", end: "1865-04-15")
        let index = ProfileAggregator.aggregate(
            administrations: administrations,
            volumes: [.init(volumeId: "frus1865p4", documents: [DatedDocument(id: "d899", date: dates)])],
            handovers: list, schemaVersion: 1, generated: "2026-12-22")
        #expect(index.administrations.filter { $0.rangeDocCount == 1 }.map(\.id) == ["lincoln", "a-johnson"])
        #expect(list.administrationID(volumeId: "frus1865p4", documentId: "d899", first: "1865-04-09", last: "1865-04-15")
                == "a-johnson")
    }

    @Test("A run reports each document of a shared day that the list lacks, and each listed one it doesn't find")
    func theReport() throws {
        let (list, _) = try Self.bundled()
        let documents = DocumentDateExtractor.extractDocuments(fromXML: Data(Self.volume.utf8))
        let report = ProfileAggregator.handoverReport(
            volumes: [.init(volumeId: "frus1945v05", documents: documents)], handovers: list)
        #expect(report.placedByList == 2 && report.placedWithOutgoing == 1)
        #expect(report.placedByRule == ["frus1945v05 d9000, dated 1945-04-12: f-roosevelt",
                                        "frus1945v05 d9001, dated 1945-04-01 to 1945-04-30: truman"])
        #expect(report.unmet.count == 144 && report.unmet.contains("frus1901 ch4") && !report.unmet.contains("frus1945v05 d174"))
        // Two telegrams of the next day in Chungking, sent before Roosevelt died and after: the first moved, so it's said.
        let chungking = [("d1", "2 a.m.", "02"), ("d2", "11 a.m.", "11")].map { id, text, hour in
            DatedDocument(id: id, date: .point("1945-04-13"), printedValue: "1945-04-13T\(hour):00:00+07:00", printedText: text)
        }
        #expect(ProfileAggregator.handoverReport(volumes: [.init(volumeId: "v", documents: chungking)], handovers: list)
            .placedByRule == ["v d1, dated 1945-04-13: f-roosevelt"])
    }

    @Test("The list and the administrations agree, and a run refuses to write when they don't")
    func theTwoFilesAgree() throws {
        let (list, administrations) = try Self.bundled()
        #expect(ProfileAggregator.disagreements(between: list, and: administrations) == [])
        // An administration the list has never heard of, and a document given to a president of another day.
        let next = administrations.dropLast() + [
            Administration(id: "trump-2", number: 47, president: "Donald J. Trump", party: "Republican", start: "2025-01-20",
                           end: "2029-01-20"),
            Administration(id: "next", number: 48, president: "Someone Else", party: "Other", start: "2029-01-20", end: nil),
        ]
        #expect(ProfileAggregator.disagreements(between: list, and: Array(next))
                == ["no handover for 2029-01-20: trump-2 to next"])
        let wrong = PresidentialHandovers(handovers: list.handovers, documents: [
            .init(volumeId: "v", documentId: "d1", day: "1945-04-12", dating: .day, administrationID: "lincoln", basis: .evidence)])
        #expect(ProfileAggregator.disagreements(between: wrong, and: administrations)
                == ["v d1 is given to lincoln, who didn't hold office on 1945-04-12"])
    }

    /// The generator reads each volume with a pass of its own, and the app's Chronology a document's parse, so the two
    /// readings of the hour are held to one another.
    @Test("The generator reads a document's hour as the app does")
    func theTwoReadingsAgree() async throws {
        let xml = Self.volume.replacingOccurrences(of: "</body>", with: """
            <div type="document" xml:id="d1">
              <head>Letter<note xml:id="d1fn1">See <date when="1945-04-01T09:00:00-04:00">April 1, 9 a.m.</date></note></head>
              <opener><dateline>Potsdam, <date notAfter="1945-07-26T23:59:59-04:00" notBefore="1945-07-26T00:00:00+03:00" when="1945-07-26">Undated</date></dateline></opener></div>
            <div type="document" xml:id="d2"><opener><dateline>Moscow, <date when="1945-04-13T00:00:00+03:00">April 13, 1945—<hi>midnight</hi></date></dateline></opener></div>
            <div type="document" xml:id="d3"><opener><dateline><date from="1974-08-09T10:47:00-04:00" to="1974-08-09T11:10:00-04:00">10:47–11:10 a.m.</date></dateline></opener></div>
            <div type="document" xml:id="d4"><opener><dateline><date notBefore="1869-03-04T00:00:00-05:08" notAfter="1869-03-04T23:59:59-05:08">undated</date></dateline></opener></div>
            <div type="document" xml:id="d5"><p>Nothing dates it.</p></div>
            </body>
            """)
        let parsed = try await FRUSDocumentParser().parseVolumeFull(volumeData: Data(xml.utf8), named: "v.xml").documents
        let theApps = Dictionary(uniqueKeysWithValues: parsed.map { ($0.documentId, IndexingPipeline.printedDate(from: $0.nodes)) })
        let own = DocumentDateExtractor.extractDocuments(fromXML: Data(xml.utf8))
        #expect(own.count == 10 && parsed.count == 10)
        for document in own {
            #expect(document.printed == (theApps[document.id] ?? nil) ?? PrintedDate(value: nil, text: ""), "\(document.id)")
        }
        #expect(own.first { $0.id == "d2" }?.printed.moment == ISO8601DateFormatter().date(from: "1945-04-13T21:00:00Z"))
        #expect(own.first { $0.id == "d4" }?.printed == PrintedDate(value: nil, bounds: ["1869-03-04T00:00:00-05:08"], text: ""))
    }
}
