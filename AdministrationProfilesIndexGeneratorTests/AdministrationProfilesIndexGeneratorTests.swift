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

/// Unit tests for the administration-profiles index generator: half-open point
/// attribution, any-overlap range attribution, aggregation, undated handling, and
/// determinism.
struct AdministrationProfilesIndexGeneratorTests {

    // MARK: - Fixture administrations (a slice of the real table)

    /// FDR → Truman boundary, Nixon, Ford, plus the two Cleveland terms and the current
    /// null-end administration — enough to exercise every rule.
    private static let admins: [Administration] = [
        Administration(id: "cleveland-1", number: 22, president: "Grover Cleveland",
                       party: "Democratic", start: "1885-03-04", end: "1889-03-04"),
        Administration(id: "cleveland-2", number: 24, president: "Grover Cleveland",
                       party: "Democratic", start: "1893-03-04", end: "1897-03-04"),
        Administration(id: "f-roosevelt", number: 32, president: "Franklin D. Roosevelt",
                       party: "Democratic", start: "1933-03-04", end: "1945-04-12"),
        Administration(id: "truman", number: 33, president: "Harry S. Truman",
                       party: "Democratic", start: "1945-04-12", end: "1953-01-20"),
        Administration(id: "nixon", number: 37, president: "Richard M. Nixon",
                       party: "Republican", start: "1969-01-20", end: "1974-08-09"),
        Administration(id: "ford", number: 38, president: "Gerald R. Ford",
                       party: "Republican", start: "1974-08-09", end: "1977-01-20"),
        Administration(id: "trump-2", number: 47, president: "Donald J. Trump",
                       party: "Republican", start: "2025-01-20", end: nil),
    ]

    private func admin(_ id: String) -> Administration {
        Self.admins.first { $0.id == id }!
    }

    // MARK: - Half-open point attribution

    @Test func startInclusiveEndExclusive() {
        let truman = admin("truman")
        // Start day is inclusive.
        #expect(truman.contains(day: "1945-04-12"))
        // Day before start is not.
        #expect(!truman.contains(day: "1945-04-11"))
        // End day is exclusive (belongs to the successor).
        #expect(!truman.contains(day: "1953-01-20"))
        // Day before end is inclusive.
        #expect(truman.contains(day: "1953-01-19"))
    }

    @Test func successionDayGoesToSuccessor() {
        // 1945-04-12 is FDR's death / Truman's accession. Half-open => Truman, not FDR.
        #expect(!admin("f-roosevelt").contains(day: "1945-04-12"))
        #expect(admin("truman").contains(day: "1945-04-12"))
    }

    @Test func nixonFordBoundaryDistinct() {
        // Nixon resigns 1974-08-09; that day is Ford's.
        #expect(!admin("nixon").contains(day: "1974-08-09"))
        #expect(admin("ford").contains(day: "1974-08-09"))
        #expect(admin("nixon").contains(day: "1974-08-08"))
    }

    @Test func clevelandTermsDisambiguatedByYear() {
        // 1886 → first term; 1895 → second term; the gap year 1891 → neither.
        #expect(admin("cleveland-1").contains(day: "1886-06-01"))
        #expect(!admin("cleveland-2").contains(day: "1886-06-01"))
        #expect(admin("cleveland-2").contains(day: "1895-06-01"))
        #expect(!admin("cleveland-1").contains(day: "1895-06-01"))
        #expect(!admin("cleveland-1").contains(day: "1891-06-01"))
        #expect(!admin("cleveland-2").contains(day: "1891-06-01"))
    }

    @Test func nullEndCurrentAdminMatchesAnyLaterDate() {
        let trump2 = admin("trump-2")
        #expect(trump2.contains(day: "2025-01-20"))
        #expect(trump2.contains(day: "2027-12-31"))
        #expect(!trump2.contains(day: "2025-01-19"))
    }

    // MARK: - Any-overlap range attribution

    @Test func rangeSpanningTwoAdminsHitsBoth() {
        // A range 1944-06-01 … 1945-08-01 straddles the FDR→Truman boundary.
        let start = "1944-06-01", end = "1945-08-01"
        #expect(admin("f-roosevelt").rangeOverlaps(rangeStart: start, rangeEnd: end))
        #expect(admin("truman").rangeOverlaps(rangeStart: start, rangeEnd: end))
        // But not Nixon, decades later.
        #expect(!admin("nixon").rangeOverlaps(rangeStart: start, rangeEnd: end))
    }

    @Test func rangeTouchingStartBoundaryOverlaps() {
        // A range ending exactly on an admin's start day overlaps (start is inclusive).
        #expect(admin("truman").rangeOverlaps(rangeStart: "1945-01-01", rangeEnd: "1945-04-12"))
        // A range ending on the day before start does not.
        #expect(!admin("truman").rangeOverlaps(rangeStart: "1945-01-01", rangeEnd: "1945-04-11"))
    }

    @Test func rangeTouchingEndBoundaryHalfOpen() {
        // A range starting exactly on an admin's exclusive end day does NOT overlap it
        // (that day belongs to the successor).
        #expect(!admin("f-roosevelt").rangeOverlaps(rangeStart: "1945-04-12", rangeEnd: "1945-05-01"))
        // A range starting the day before the end does overlap.
        #expect(admin("f-roosevelt").rangeOverlaps(rangeStart: "1945-04-11", rangeEnd: "1945-05-01"))
    }

    @Test func rangeIntoNullEndAdmin() {
        #expect(admin("trump-2").rangeOverlaps(rangeStart: "2024-01-01", rangeEnd: "2026-01-01"))
        #expect(!admin("trump-2").rangeOverlaps(rangeStart: "2020-01-01", rangeEnd: "2025-01-19"))
    }

    // MARK: - DocumentDate classification (mirrors extractDateRange)

    @Test func classifyPointWhenMinEqualsMaxDay() {
        let d = DocumentDateExtractor.classify(
            min: "1945-04-12T00:00:00-05:00", max: "1945-04-12T23:59:59-05:00")
        #expect(d == .point("1945-04-12"))
    }

    @Test func classifyRangeWhenDaysDiffer() {
        let d = DocumentDateExtractor.classify(
            min: "1967-07-29T00:00:00-05:00", max: "1972-11-04T23:59:59-05:00")
        #expect(d == .range(start: "1967-07-29", end: "1972-11-04"))
    }

    @Test func classifyUndatedWhenBothMissing() {
        #expect(DocumentDateExtractor.classify(min: nil, max: nil) == .undated)
    }

    @Test func classifyYearOnlyPadsToJan1() {
        // A bare year (early-volume dateline style) pads to Jan 1, still a point date.
        #expect(DocumentDateExtractor.classify(min: "1861", max: "1861") == .point("1861-01-01"))
    }

    @Test func extractParsesDocumentDivsFromXML() {
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0"
             xmlns:frus="http://history.state.gov/frus/ns/1.0">
          <text><body>
            <div frus:doc-dateTime-min="1945-04-12T00:00:00-05:00"
                 frus:doc-dateTime-max="1945-04-12T23:59:59-05:00"
                 subtype="historical-document" type="document" xml:id="d1"><p>x</p></div>
            <div frus:doc-dateTime-min="1967-07-29T00:00:00-05:00"
                 frus:doc-dateTime-max="1972-11-04T23:59:59-05:00"
                 subtype="editorial-note" type="document" xml:id="d2"><p>y</p></div>
            <div type="section"><p>not a document</p></div>
          </body></text>
        </TEI>
        """
        let dates = DocumentDateExtractor.extract(fromXML: Data(xml.utf8))
        #expect(dates == [.point("1945-04-12"), .range(start: "1967-07-29", end: "1972-11-04")])
    }

    /// The attribute is an instant at −05:00, not a day (#1326).
    ///
    /// This generator read `prefix(10)` off it with no `<date>` fallback, so the shipped artifact
    /// carried the same shift as the app's index — including two documents attributed to the wrong
    /// presidential administration, both across a half-open boundary where one day is enough:
    /// `frus1923v02/d954` (Harding → Coolidge) and `frus1945v07/d55` (Roosevelt → Truman).
    @Test func sameInstantDatelineDecidesTheDay() {
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0"
             xmlns:frus="http://history.state.gov/frus/ns/1.0">
          <text><body>
            <div frus:doc-dateTime-min="1945-04-11T21:00:00-05:00"
                 frus:doc-dateTime-max="1945-04-11T21:00:00-05:00"
                 type="document" xml:id="d55">
              <dateline><date when="1945-04-12T09:00:00+07:00">Chungking, April 12, 1945</date></dateline>
              <p>x</p>
            </div>
            <div frus:doc-dateTime-min="1971-06-30T15:15:00-04:00"
                 frus:doc-dateTime-max="1971-06-30T15:15:00-04:00"
                 type="document" xml:id="d170">
              <dateline><date when="1971-06-28">June 28, 1971</date></dateline>
              <p>y</p>
            </div>
            <div frus:doc-dateTime-min="1962-10-21T23:17:00-05:00"
                 frus:doc-dateTime-max="1962-10-21T23:17:00-05:00"
                 type="document" xml:id="d7"><p>no dateline</p></div>
          </body></text>
        </TEI>
        """
        let dates = DocumentDateExtractor.extract(fromXML: Data(xml.utf8))
        #expect(dates == [.point("1945-04-12"),   // same instant: the dateline's day wins
                          .point("1971-06-30"),   // different instant: the attribute still wins
                          .point("1962-10-21")],  // no dateline: unchanged
                "got \(dates)")
    }

    /// A `<date>` outside the document's own dateline must not decide its day.
    @Test func aDateInAnotherDocumentDoesNotLeak() {
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0"
             xmlns:frus="http://history.state.gov/frus/ns/1.0">
          <text><body>
            <div frus:doc-dateTime-min="1945-04-11T21:00:00-05:00" type="document" xml:id="d1">
              <dateline><date when="1945-04-12T09:00:00+07:00">April 12</date></dateline><p>x</p>
            </div>
            <div frus:doc-dateTime-min="1950-01-01T23:00:00-05:00" type="document" xml:id="d2">
              <p>No dateline of its own.</p>
            </div>
          </body></text>
        </TEI>
        """
        let dates = DocumentDateExtractor.extract(fromXML: Data(xml.utf8))
        #expect(dates == [.point("1945-04-12"), .point("1950-01-01")], """
            The second document has no dateline; if the first one's date leaked it would read \
            1945-04-12. Got \(dates).
            """)
    }

    /// One moment is one day (#2071, the owner's answer 212), as `IndexingPipeline.extractDateRange` reads it.
    ///
    /// `frus1981-88v13` d322's two values are one moment, which its Paris dateline names at +01:00: 4 June 1982.
    /// An attachment's dateline names another moment by `notAfter`, so the end fell back to the value's −05:00
    /// day, the 3rd, and the document was a range across both days, counted among Reagan's ranges where it is one
    /// document of one day. Two values that are two moments stay a range.
    @Test func oneMomentIsOneDay() {
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0"
             xmlns:frus="http://history.state.gov/frus/ns/1.0">
          <text><body>
            <div frus:doc-dateTime-max="1982-06-03T18:00:00-05:00"
                 frus:doc-dateTime-min="1982-06-03T18:00:00-05:00"
                 type="document" xml:id="d322">
              <opener><dateline><placeName>Paris</placeName>, <date
                  ana="#date_undated-inferred-from-document-content-and-sibling-dates"
                  calendar="gregorian" when="1982-06-04T00:00:00+01:00">undated</date></dateline></opener>
              <p>x</p>
              <div type="attachment">
                <opener><dateline><date ana="#date_undated-inferred-from-document-content"
                    calendar="gregorian" notAfter="1982-06-02T23:59:59-04:00"
                    notBefore="1982-06-01T00:00:00-04:00">Undated</date></dateline></opener>
                <p>y</p>
              </div>
            </div>
            <div frus:doc-dateTime-max="1982-06-02T23:59:59-04:00"
                 frus:doc-dateTime-min="1982-06-01T00:00:00-04:00"
                 type="document" xml:id="d323"><p>two days</p></div>
          </body></text>
        </TEI>
        """
        let dates = DocumentDateExtractor.extract(fromXML: Data(xml.utf8))
        #expect(dates == [.point("1982-06-04"), .range(start: "1982-06-01", end: "1982-06-02")], "got \(dates)")
    }

    /// A `<date>` that gives a year or a day alone names no moment, but its own bound can (#2257, index version 79), as
    /// `IndexingPipeline.extractDateRange` reads it. `frus1872p2v5` d108 prints *[1862]*, whose `notBefore` begins the
    /// year in Washington's mean time, and `frus1945Berlinv02` d936 prints *Undated* under July 26, whose `notBefore`
    /// is Potsdam's midnight. Each value is that moment at −05:00, the day before, so d108's year began on December 31,
    /// 1861, and d936 was a range across two days. A bound naming another moment leaves the value's day, as in
    /// `frus1862` d578, whose winning `<date>` is an attachment's *July, 1862*.
    @Test func aBoundNamingTheMomentGivesItsDay() {
        let xml = """
        <?xml version="1.0" encoding="UTF-8"?>
        <TEI xmlns="http://www.tei-c.org/ns/1.0"
             xmlns:frus="http://history.state.gov/frus/ns/1.0">
          <text><body>
            <div frus:doc-dateTime-max="1862-12-31T23:55:59-05:00"
                 frus:doc-dateTime-min="1861-12-31T23:56:00-05:00" n="108"
                 subtype="historical-document" type="document" xml:id="d108">
              <dateline>[<date ana="#date_undated-inferred-from-document-content"
                  calendar="gregorian" notAfter="1862-12-31T23:59:59-04:56"
                  notBefore="1862-01-01T00:00:00-04:56" when="1862">1862</date>]</dateline>
              <p>x</p>
            </div>
            <div frus:doc-dateTime-max="1945-07-26T22:59:59-05:00"
                 frus:doc-dateTime-min="1945-07-25T16:00:00-05:00" n="936"
                 subtype="historical-document" type="document" xml:id="d936">
              <dateline rendition="#right">[<date ana="#date_undated-inferred-from-sibling-dates"
                  calendar="gregorian" notAfter="1945-07-26T23:59:59-04:00"
                  notBefore="1945-07-26T00:00:00+03:00" when="1945-07-26">Undated</date>.]</dateline>
              <p>y</p>
            </div>
            <div frus:doc-dateTime-max="1862-08-23T23:31:59-05:00"
                 frus:doc-dateTime-min="1862-07-23T23:32:00-05:00" n="578"
                 subtype="historical-document" type="document" xml:id="d578">
              <dateline>Petropolis, <date ana="#date_imprecise-inferred-from-sibling-dates" calendar="gregorian"
                  notAfter="1862-07-24T23:59:59-04:32" notBefore="1862-07-01T00:00:00-04:32"
                  when="1862-07">July, 1862</date></dateline>
              <p>z</p>
            </div>
          </body></text>
        </TEI>
        """
        let dates = DocumentDateExtractor.extract(fromXML: Data(xml.utf8))
        #expect(dates == [.range(start: "1862-01-01", end: "1862-12-31"),  // the year's bound names the moment
                          .point("1945-07-26"),                            // the day's bound names it too
                          .range(start: "1862-07-23", end: "1862-08-23")], // another moment: the value's day
                "got \(dates)")
    }

    // MARK: - Aggregation

    /// Two synthetic volumes exercising point/range/undated, per-(admin,volume) tallies,
    /// distinct-volume counts, and the volumeCount vs volumeCountPointOnly distinction.
    private func sampleIndex() -> AdministrationProfilesIndex {
        let volA = ProfileAggregator.VolumeDates(volumeId: "volA", dates: [
            .point("1945-04-12"),                              // Truman
            .point("1946-01-01"),                              // Truman
            .range(start: "1944-06-01", end: "1945-08-01"),    // FDR + Truman
            .undated,
        ])
        let volB = ProfileAggregator.VolumeDates(volumeId: "volB", dates: [
            .range(start: "1944-01-01", end: "1944-12-31"),    // FDR only (range, no point)
            .point("1972-05-01"),                              // Nixon
        ])
        return ProfileAggregator.aggregate(
            administrations: Self.admins, volumes: [volA, volB],
            schemaVersion: 1, generated: "2026-07-05")
    }

    private func profile(_ index: AdministrationProfilesIndex, _ id: String)
        -> AdministrationProfilesIndex.AdministrationProfile {
        index.administrations.first { $0.id == id }!
    }

    @Test func aggregatesPerAdminCounts() {
        let index = sampleIndex()
        let truman = profile(index, "truman")
        #expect(truman.pointDocCount == 2)          // volA two points
        #expect(truman.rangeDocCount == 1)          // volA straddling range
        let fdr = profile(index, "f-roosevelt")
        #expect(fdr.pointDocCount == 0)
        #expect(fdr.rangeDocCount == 2)             // volA straddling range + volB range
        let nixon = profile(index, "nixon")
        #expect(nixon.pointDocCount == 1)
        #expect(nixon.rangeDocCount == 0)
    }

    @Test func volumeCountVsPointOnly() {
        let index = sampleIndex()
        // FDR sees range docs from both volumes but a POINT doc from neither.
        let fdr = profile(index, "f-roosevelt")
        #expect(fdr.volumeCount == 2)
        #expect(fdr.volumeCountPointOnly == 0)
        // Truman sees only volA, and it has point docs there.
        let truman = profile(index, "truman")
        #expect(truman.volumeCount == 1)
        #expect(truman.volumeCountPointOnly == 1)
    }

    @Test func perAdminVolumeBreakdown() {
        let index = sampleIndex()
        let truman = profile(index, "truman")
        #expect(truman.volumes.count == 1)
        #expect(truman.volumes[0].volumeId == "volA")
        #expect(truman.volumes[0].pointDocs == 2)
        #expect(truman.volumes[0].rangeDocs == 1)
    }

    @Test func coverageEarliestLatestFromPointsOnly() {
        let index = sampleIndex()
        let truman = profile(index, "truman")
        #expect(truman.coverageEarliest == 1945)
        #expect(truman.coverageLatest == 1946)
        // FDR has no point docs → nil coverage.
        let fdr = profile(index, "f-roosevelt")
        #expect(fdr.coverageEarliest == nil)
        #expect(fdr.coverageLatest == nil)
    }

    @Test func volumeTotalsAndUndated() {
        let index = sampleIndex()
        let a = index.volumeTotals["volA"]!
        #expect(a.pointDocs == 2)
        #expect(a.rangeDocs == 1)
        #expect(a.undatedDocs == 1)
        let b = index.volumeTotals["volB"]!
        #expect(b.pointDocs == 1)
        #expect(b.rangeDocs == 1)
        #expect(b.undatedDocs == 0)
    }

    @Test func globalTotalsReconcileWithVolumeTotals() {
        let index = sampleIndex()
        let sumPoint = index.volumeTotals.values.reduce(0) { $0 + $1.pointDocs }
        let sumRange = index.volumeTotals.values.reduce(0) { $0 + $1.rangeDocs }
        let sumUndated = index.volumeTotals.values.reduce(0) { $0 + $1.undatedDocs }
        #expect(sumPoint == index.totalDocumentsPointDated)
        #expect(sumRange == index.totalDocumentsRangeDated)
        #expect(sumUndated == index.totalDocumentsUndated)
        #expect(index.totalDocumentsPointDated == 3)
        #expect(index.totalDocumentsRangeDated == 2)
        #expect(index.totalDocumentsUndated == 1)
        #expect(index.volumesCovered == 2)
    }

    // MARK: - Determinism

    @Test func deterministicByteIdenticalRerun() throws {
        let a = sampleIndex()
        let b = sampleIndex()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let da = try encoder.encode(a)
        let db = try encoder.encode(b)
        #expect(da == db)
    }

    @Test func volumeBreakdownSortedByPointDocsDescending() {
        // A volume with more point docs sorts ahead of one with fewer, in the same admin.
        let v1 = ProfileAggregator.VolumeDates(volumeId: "zzz", dates: [
            .point("1946-01-01"), .point("1946-02-01"), .point("1946-03-01"),
        ])
        let v2 = ProfileAggregator.VolumeDates(volumeId: "aaa", dates: [
            .point("1946-04-01"),
        ])
        let index = ProfileAggregator.aggregate(
            administrations: Self.admins, volumes: [v1, v2],
            schemaVersion: 1, generated: "2026-07-05")
        let truman = profile(index, "truman")
        #expect(truman.volumes.map(\.volumeId) == ["zzz", "aaa"])
    }
}
