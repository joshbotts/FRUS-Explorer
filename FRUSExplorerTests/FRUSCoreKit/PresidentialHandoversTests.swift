// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif
// The package builds SemanticVectorsKit as a module of its own; Xcode compiles it into the app.
#if canImport(SemanticVectorsKit)
import SemanticVectorsKit
#endif

// MARK: - PresidentialHandoversTests

/// The days two presidents share (row L168): the bundled list, which the owner settled document by document, and the rule
/// for a document it lacks. Where each surface uses them is tested beside that surface: the Chronology's in
/// `CollectionResolutionTests.swift`, the semantic map's in `SeriesMapsRulesTests.swift`, and the administration
/// profiles' in `AdministrationProfilesIndexGeneratorTests`.
///
/// Version history:
///   1.0 — 2026-12-22: L168 — initial implementation
@Suite("L168: the days two presidents share")
struct PresidentialHandoversTests {

    /// The bundled list.
    static func bundled() throws -> PresidentialHandovers {
        try PresidentialHandovers(contentsOf: #require(
            appBundledURL(forResource: "presidential-handovers", withExtension: "json")))
    }

    /// The bundled administrations.
    private static func administrations() throws -> [AdministrationProfile] {
        try AdministrationProfilesIndex(contentsOf: #require(
            appBundledURL(forResource: "administration-profiles-index", withExtension: "json"))).administrations
    }

    /// The rule's answer for a document of one day that isn't on the list.
    private static func rule(_ list: PresidentialHandovers, _ day: String, _ printed: PrintedDate? = nil) -> String? {
        list.administrationID(volumeId: "unlisted", documentId: "d1", first: day, last: day, printed: printed)
    }

    // MARK: The list

    @Test("Every change of administration has its moment, on its own day by Washington's clock, with a source")
    func everyChangeHasItsMoment() throws {
        let list = try Self.bundled()
        let terms = try Self.administrations()
        #expect(list.handovers.map { [$0.day, $0.outgoing, $0.incoming] }
                == zip(terms, terms.dropFirst()).map { [$1.start, $0.id, $1.id] })
        #expect(terms.dropLast().map(\.end) == list.handovers.map(\.day))
        #expect(list.handovers.count == 31)
        var hours: [String: String] = [:]
        for handover in list.handovers {
            // The moment read by Washington's own clock falls on the day the file gives, at the hour it gives.
            let local = handover.moment + TimeInterval(handover.washingtonOffset)
            let formatter = ISO8601DateFormatter()
            formatter.timeZone = try #require(TimeZone(secondsFromGMT: 0))
            let written = formatter.string(from: local)
            #expect(written.hasPrefix(handover.day), "\(handover.day): \(written)")
            hours[handover.day] = String(written.dropFirst(11).prefix(5))
            #expect(!handover.source.isEmpty, "\(handover.day)")
        }
        // Noon at an inauguration (decision 1136); the death or the resignation otherwise (1137), Nixon's at 11:35 a.m.
        // (1151).
        let deaths = ["1865-04-15": "07:22", "1881-09-19": "22:23", "1901-09-14": "02:15", "1923-08-02": "22:30",
                      "1945-04-12": "16:35", "1963-11-22": "14:00", "1974-08-09": "11:35"]
        for (day, hour) in hours {
            #expect(hour == deaths[day] ?? "12:00", "\(day)")
            if deaths[day] == nil { #expect(day.hasSuffix("-03-04") || day.hasSuffix("-01-20"), "\(day)") }
        }
        #expect(Set(deaths.keys).isSubset(of: hours.keys))
    }

    /// The owner's list as they settled it (decision 1143): 146 documents, 84 with the incoming president and 62 with the
    /// outgoing one, 113 of them by evidence and 33 by default.
    @Test("The list places 146 documents, each once and with one of its day's two presidents")
    func theListIsTheOwners() throws {
        let list = try Self.bundled()
        #expect(list.documents.count == 146)
        #expect(Set(list.documents.map { "\($0.volumeId)/\($0.documentId)" }).count == 146)
        var counts: [String: Int] = [:]
        for document in list.documents {
            let handover = try #require(list.handovers.first { $0.day == document.day }, "\(document)")
            #expect([handover.outgoing, handover.incoming].contains(document.administrationID), "\(document)")
            counts["\(document.dating) \(document.administrationID == handover.outgoing ? "outgoing" : "incoming")", default: 0] += 1
            counts["\(document.basis)", default: 0] += 1
        }
        #expect(counts == ["day outgoing": 55, "day incoming": 80, "span outgoing": 7, "span incoming": 4,
                           "evidence": 113, "largerShare": 33])
    }

    /// The bundled dates of the series, which the semantic map scopes a president's term by, hold every document of the
    /// volumes, so they say whether the list is whole. When a later corpus has more documents of these days, read each
    /// and add it to `presidential-handovers.json`.
    @Test("The list has every document of the series dated on a shared day, and every short span that includes one")
    func theListIsWhole() throws {
        let list = try Self.bundled()
        let map = try SemanticMapFixture.load()
        let maps = try SeriesBundledMaps(
            indexAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.index, "json"),
            datesAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.dates, "bin"),
            linksAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.links, "bin"),
            layoutAt: SemanticMapFixture.resource(SeriesMapArtifacts.Resource.layout, "bin"),
            mapIndex: map.mapIndex)
        let days = try list.handovers.map { handover -> Int32 in
            let parts = handover.day.split(separator: "-").compactMap { Int($0) }
            try #require(parts.count == 3)
            return SeriesMapArtifacts.day(year: parts[0], month: parts[1], day: parts[2])
        }
        var unlisted: [String] = []
        var met: Set<String> = []
        maps.dates.forEachRange { row, range in
            // A span of 31 days or fewer from its first to its last, which is any month and a day more.
            guard range.isDated, range.last - range.first <= 31,
                  days.contains(where: { range.first <= $0 && $0 <= range.last }),
                  let document = map.index.document(at: row) else { return }
            let first = SeriesMapArtifacts.isoDay(range.first), last = SeriesMapArtifacts.isoDay(range.last)
            if list.listing(volumeId: document.volumeID, documentId: document.documentID, first: first, last: last) != nil {
                met.insert("\(document.volumeID)/\(document.documentID)")
            } else {
                unlisted.append("\(document.volumeID)/\(document.documentID), \(first) to \(last)")
            }
        }
        // The one other span near a month begins on the day Lincoln died and runs a day over the month, so it goes by its
        // first day. It would be Andrew Johnson's by the span's own rule too.
        #expect(unlisted == ["frus1865p4/d458, 1865-04-15 to 1865-05-16"])
        #expect(list.administrationID(volumeId: "frus1865p4", documentId: "d458", first: "1865-04-15", last: "1865-05-16") == nil)
        #expect(list.administrationID(volumeId: "frus1865p4", documentId: "d458", first: "1865-04-15", last: "1865-05-15")
                == "a-johnson")
        // The chapter that announces McKinley's death is a page of the volume and not one of its documents, so the map
        // doesn't draw it. A collection can hold it.
        #expect(list.documents.map { "\($0.volumeId)/\($0.documentId)" }.filter { !met.contains($0) } == ["frus1901/ch4"])
    }

    @Test("The list speaks only for a document still dated as it was when it was read")
    func aCorrectedDate() throws {
        let list = try Self.bundled()
        func placed(_ volume: String, _ document: String, _ first: String, _ last: String) -> String? {
            list.administrationID(volumeId: volume, documentId: document, first: first, last: last)
        }
        // The Secretary of State's telegram of 8 p.m. on April 12, 1945 is Truman's by the list. By its day alone, with
        // no hour read, the rule would give it to Roosevelt.
        #expect(placed("frus1945v05", "d973", "1945-04-12", "1945-04-12") == "truman")
        #expect(placed("unlisted", "d973", "1945-04-12", "1945-04-12") == "f-roosevelt")
        // Dated elsewhere by a later correction, it goes by its new day.
        #expect(placed("frus1945v05", "d973", "1945-04-14", "1945-04-14") == nil)
        // A span is Andrew Johnson's by the list while it includes the day, and by its first day once it doesn't.
        #expect(placed("frus1865p4", "d899", "1865-04-09", "1865-04-15") == "a-johnson")
        #expect(placed("unlisted", "d899", "1865-04-09", "1865-04-15") == "lincoln")
        #expect(placed("frus1865p4", "d899", "1865-04-16", "1865-04-26") == nil)
        // The hour is wanted only of a document of one day, on a shared day or beside it, that the list lacks.
        func needs(_ volume: String, _ document: String, _ first: String, _ last: String) -> Bool {
            list.needsPrintedDate(volumeId: volume, documentId: document, first: first, last: last)
        }
        #expect(!needs("frus1945v05", "d973", "1945-04-12", "1945-04-12"))
        #expect(needs("unlisted", "d1", "1945-04-12", "1945-04-12") && needs("unlisted", "d1", "1945-04-13", "1945-04-13"))
        #expect(!needs("unlisted", "d1", "1945-04-14", "1945-04-14") && !needs("unlisted", "d1", "1945-04-12", "1945-04-13"))
    }

    // MARK: The rule

    @Test("A document the list lacks goes by the time it prints, whichever day its own clock makes it")
    func byThePrintedTime() throws {
        let list = try Self.bundled()
        let cases: [(day: String, value: String, text: String, holder: String?)] = [
            // Three that the list has, by the same hours: `frus1945v05` d174, d973 and d58, sent from Cairo.
            ("1945-04-12", "1945-04-12T14:00:00-04:00", "April 12, 1945—2 p.m.", "f-roosevelt"),
            ("1945-04-12", "1945-04-12T20:00:00-04:00", "April 12, 1945—8 p.m.", "truman"),
            ("1945-04-12", "1945-04-12T21:00:00+02:00", "April 12, 1945—9 p.m.", "f-roosevelt"),
            // At the moment itself the incoming president holds office.
            ("1974-08-09", "1974-08-09T11:35:00-04:00", "August 9, 1974, 11:35 a.m.", "ford"),
            ("1974-08-09", "1974-08-09T15:34:00Z", "August 9, 1974, 1534Z", "nixon"),
            // East of Washington, 2 a.m. of the next day came before Roosevelt died and 11 a.m. after it. The rule speaks
            // only where it moves a document of another day.
            ("1945-04-13", "1945-04-13T02:00:00+07:00", "April 13, 1945—2 a.m.", "f-roosevelt"),
            ("1945-04-13", "1945-04-13T11:00:00+07:00", "April 13, 1945—11 a.m.", nil),
            // West of it, 11 p.m. of the day before came after McKinley died at 2:15 a.m. in Buffalo.
            ("1901-09-13", "1901-09-13T23:00:00-10:30", "September 13, 1901—11 p.m.", "t-roosevelt"),
            ("1901-09-13", "1901-09-13T15:00:00-10:30", "September 13, 1901—3 p.m.", nil),
            // Two days off, no hour can change the president.
            ("1945-04-14", "1945-04-14T00:30:00+12:00", "April 14, 1945—12:30 a.m.", nil),
        ]
        for (day, value, text, holder) in cases {
            #expect(Self.rule(list, day, PrintedDate(value: value, text: text)) == holder, "\(text)")
        }
    }

    @Test("A document that prints no time goes to the president who held office for most of the working day")
    func byTheWorkingDay() throws {
        let list = try Self.bundled()
        // By Washington's clock, where the date gives none: Garfield and Harding died after the day's work was done,
        // Roosevelt and Kennedy after more than half of it, and the rest left before noon.
        let outgoing = Set(["1881-09-19", "1923-08-02", "1945-04-12", "1963-11-22"])
        for handover in list.handovers {
            #expect(Self.rule(list, handover.day)
                    == (outgoing.contains(handover.day) ? handover.outgoing : handover.incoming), "\(handover.day)")
        }
        // By the writer's own clock where a bound of the date gives it. In Peking the working day of August 9, 1974 was
        // over before Nixon resigned.
        func day(_ day: String, offset: String) -> PrintedDate {
            PrintedDate(value: day, bounds: ["\(day)T00:00:00\(offset)", "\(day)T23:59:59\(offset)"], text: "a day alone")
        }
        #expect(Self.rule(list, "1974-08-09", day("1974-08-09", offset: "+08:00")) == "nixon")
        #expect(Self.rule(list, "1974-08-09", day("1974-08-09", offset: "-04:00")) == "ford")
        // Harding died late in the evening by Washington's clock, so most of the next working day in New Zealand was
        // still his. In Tokyo less than half of it was, and in eastern Australia exactly half, which leaves the day's own.
        #expect(Self.rule(list, "1923-08-03", day("1923-08-03", offset: "+11:30")) == "harding")
        #expect(Self.rule(list, "1923-08-03", day("1923-08-03", offset: "+09:00")) == nil)
        #expect(Self.rule(list, "1923-08-03", day("1923-08-03", offset: "+10:00")) == nil)
    }

    @Test("A span of a month or less goes to the president who held office for most of it, and a longer one by its first day")
    func spans() throws {
        let list = try Self.bundled()
        func placed(_ first: String, _ last: String) -> String? {
            list.administrationID(volumeId: "unlisted", documentId: "d1", first: first, last: last)
        }
        // Nixon held the first eight days of August 1974 and half the ninth: a span to the 17th is Ford's by 50 minutes.
        #expect(placed("1974-08-01", "1974-08-17") == "ford" && placed("1974-08-01", "1974-08-16") == "nixon")
        #expect(placed("1981-01-01", "1981-01-31") == "carter")
        #expect(placed("1976-12-23", "1977-01-20") == "ford", "a month across the new year")
        #expect(placed("1945-04-12", "1945-05-12") == "truman", "a span that begins on the day")
        // A month: the last day comes no later than the first day's own number in the next month.
        #expect(placed("1945-03-12", "1945-04-12") == "f-roosevelt" && placed("1945-03-11", "1945-04-12") == nil)
        #expect(placed("1945-04-12", "1945-07-31") == nil && placed("1945-05-01", "1945-05-31") == nil)
    }

    // MARK: The printed date

    @Test("A printed midnight ends its day, and a day's first moment is a time only where the date prints that hour")
    func theFirstMomentOfADay() throws {
        let list = try Self.bundled()
        func read(_ value: String?, _ text: String, bounds: [String?] = []) -> PrintedDate {
            PrintedDate(value: value, bounds: bounds, text: text)
        }
        func moment(_ iso: String) throws -> Date { try #require(ISO8601DateFormatter().date(from: iso)) }
        // `frus1945v03` d42, received in Washington at 8:40 p.m. on April 13.
        let moscow = read("1945-04-13T00:00:00+03:00", "April 13, 1945—midnight")
        #expect(moscow.moment == (try moment("1945-04-13T21:00:00Z")) && moscow.utcOffset == 3 * 3_600)
        #expect(Self.rule(list, "1945-04-13", moscow) == nil, "after Roosevelt died")
        // So the midnight of April 12 in Washington was Truman's, and 12 a.m., which began the day, Roosevelt's.
        let first = "1945-04-12T00:00:00-04:00"
        #expect(Self.rule(list, "1945-04-12", read(first, "April 12, 1945—Midnight.")) == "truman")
        #expect(Self.rule(list, "1945-04-12", read(first, "April 12, 1945—12 a.m.")) == "f-roosevelt")
        // On August 9, 1974 the day's own share is Ford's, so an hour read or not read tells.
        let august = "1974-08-09T00:00:00-04:00"
        for (text, holder) in [("August 9, 1974, 12 a. m.", "nixon"), ("August 9, 1974, 12:00 a.m.", "nixon"),
                               ("August 9, 1974, 0000Z", "nixon"), ("August 9, 1974", "ford"), ("undated", "ford"),
                               ("August 9, 1974—12 a.m. [noon]", "ford"), ("August 9, 1974—12 m.", "ford")] {
            #expect(Self.rule(list, "1974-08-09", read(august, text)) == holder, "\(text)")
        }
        // Any other time is the date's own, whatever it prints.
        #expect(read("1974-08-09T10:47:00-04:00", "August 9, 1974, 10:47–11:10 a.m.").moment
                == (try moment("1974-08-09T14:47:00Z")))
        // A day alone names no moment, and gives a clock only by a bound. A time with no offset names none either.
        #expect(read("1945-04-12", "April 12, 1945") == read(nil, ""))
        #expect(read("1945-07-26", "Undated", bounds: ["1945-07-26T00:00:00+03:00", nil]).utcOffset == 3 * 3_600)
        #expect(read("1958-07-27T10:00:00", "10 a.m.") == read(nil, ""))
        #expect(PrintedDate.utcOffset(of: "1865-04-15T07:22:00-05:08") == -18_480)
        #expect(PrintedDate.utcOffset(of: "1974-08-09T17:27:00Z") == 0)
    }

    /// The index stores days alone, so the hour is read from the document's own parse, from the `<date>` the index took the
    /// day from: the dateline's, and never a footnote's or an enclosure's before it.
    @Test("A document's hour is read from the date that gives its day")
    func aDocumentsOwnDate() async throws {
        let volume = """
        <TEI xmlns="http://www.tei-c.org/ns/1.0" xmlns:frus="http://history.state.gov/frus/ns/1.0"><text><body>
        <div frus:doc-dateTime-max="1945-04-12T19:00:00-05:00" frus:doc-dateTime-min="1945-04-12T19:00:00-05:00" n="973" type="document" xml:id="d973">
          <head>The Secretary of State to the Ambassador<note n="1" xml:id="d973fn1">See the telegram of <date when="1945-04-10T09:00:00-04:00">April 10, 9 a.m.</date></note></head>
          <opener><dateline rendition="#right"><placeName>Washington</placeName>, <date calendar="gregorian" when="1945-04-12T20:00:00-04:00">April 12, 1945—8 p.m.</date></dateline></opener>
          <p>Text.</p>
        </div>
        <div frus:doc-dateTime-max="1974-08-09T10:10:00-05:00" frus:doc-dateTime-min="1974-08-09T09:47:00-05:00" n="38" type="document" xml:id="d38">
          <opener><dateline>Washington, <date from="1974-08-09T10:47:00-04:00" to="1974-08-09T11:10:00-04:00">August 9, 1974, <hi rend="italic">10:47–11:10</hi> a.m.</date></dateline></opener>
        </div>
        <div frus:doc-dateTime-max="1945-04-13T16:00:00-05:00" frus:doc-dateTime-min="1945-04-12T16:00:00-05:00" n="42" type="document" xml:id="d42">
          <opener><dateline>Moscow, <date when="1945-04-13T00:00:00+03:00">April 13, 1945—midnight</date></dateline></opener>
        </div>
        <div frus:doc-dateTime-max="1981-01-20T23:59:59-05:00" frus:doc-dateTime-min="1981-01-20T00:00:00-05:00" n="20" type="document" xml:id="d20">
          <head>Editorial Note</head><p>No date of its own.</p>
        </div>
        </body></text></TEI>
        """
        let parsed = try await FRUSDocumentParser().parseVolumeFull(volumeData: Data(volume.utf8), named: "v1.xml").documents
        let dates = Dictionary(uniqueKeysWithValues: parsed.map { ($0.documentId, IndexingPipeline.printedDate(from: $0.nodes)) })
        #expect(dates.keys.sorted() == ["d20", "d38", "d42", "d973"])
        #expect(dates["d973"] == PrintedDate(value: "1945-04-12T20:00:00-04:00", text: "8 p.m."))
        #expect(dates["d38"] == PrintedDate(value: "1974-08-09T10:47:00-04:00", text: "10:47 a.m."))
        #expect(dates["d42"] == PrintedDate(value: "1945-04-13T00:00:00+03:00", text: "midnight"))
        #expect(dates["d42"] != PrintedDate(value: "1945-04-13T00:00:00+03:00", text: "12 a.m."))
        #expect(dates["d20"] == .some(nil))
    }
}
