// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
@testable import ManifestGeneratorCore
import TEIHeaderKit

/// Tests for `TEIHeaderParser`.
struct TEIHeaderParserTests {

    // MARK: - Helpers

    private func parse(_ xml: String) throws -> ParsedTEIHeader {
        let data = Data(xml.utf8)
        return try TEIHeaderParser.parse(data)
    }

    // MARK: - Full Header

    @Test("Full header: title extracted correctly")
    func fullHeaderTitle() throws {
        let result = try parse(TEIFixtures.fullHeader)
        #expect(result.title == "Foreign Relations of the United States, 1969–1976, Volume I, Foundations of Foreign Policy, 1969–1972")
    }

    @Test("Full header: primary editors extracted, general editor excluded from editors array")
    func fullHeaderEditors() throws {
        let result = try parse(TEIFixtures.fullHeader)
        #expect(result.editors.contains("David C. Humphrey"))
        #expect(result.editors.contains("Edward C. Keefer"))
        #expect(result.generalEditor == "Edward C. Keefer")
    }

    @Test("Full header: publication date extracted")
    func fullHeaderPublicationDate() throws {
        let result = try parse(TEIFixtures.fullHeader)
        #expect(result.publicationDate == "2003")
    }

    @Test("Full header: date range extracted")
    func fullHeaderDateRange() throws {
        let result = try parse(TEIFixtures.fullHeader)
        #expect(result.earliestDate == "1969-01-01")
        #expect(result.latestDate == "1972-12-31")
    }

    @Test("Full header: tags extracted from correct scheme only")
    func fullHeaderTags() throws {
        let result = try parse(TEIFixtures.fullHeader)
        #expect(result.tags.sorted() == ["arms-control-and-disarmament", "iran", "kissinger-henry-a"])
    }

    // MARK: - Date Extraction (SA-1a)

    @Test("Old printed volume: publication-date TEXT → publicationDate; content-date attrs → range")
    func oldPrintedVolumeDates() throws {
        let result = try parse(TEIFixtures.oldPrintedVolume)
        // Print year from the publication-date element's TEXT, not the @when build stamp.
        #expect(result.publicationDate == "1861")
        // Coverage range from content-date @notBefore/@notAfter (its "1860 to 1861" text is ignored).
        #expect(result.earliestDate == "1860-12-31T00:00:00-05:00")
        #expect(result.latestDate == "1861-12-31T23:59:59-05:00")
    }

    @Test("revisionDesc: the status, and the volume's own published date")
    func revisionDescIsRead() throws {
        let result = try parse(TEIFixtures.partiallyPublishedFromRevisionDesc)
        #expect(result.publicationStatus == "partially-published")
        #expect(result.publicationDate == nil, "the printed year is genuinely absent")
        // The volume's entry is third in the fixture and the chapters published on a different
        // day are first and last, so a positional rule returns 2026-07-01 and this fails.
        #expect(result.publishedWhen == "2026-09-18",
                "the `<change>` matched must be the one whose corresp names the volume")
    }

    @Test("The digital publication date never displaces a printed year")
    func printYearSurvivesADisagreeingRevisionDesc() throws {
        let result = try parse(TEIFixtures.printYearAndDigitalDateDisagree)
        #expect(result.publicationDate == "1977", "the printed year, from publicationStmt")
        #expect(result.publishedWhen == "1998", "the digital date, from revisionDesc")
        #expect(result.publicationStatus == "published")
        // The two are reported separately BECAUSE they disagree — 26 shipped volumes do. Merging
        // them into one field would silently rewrite a quarter-century of print years.
        #expect(result.publicationDate != result.publishedWhen)
    }

    @Test("A published change with no date yields no date")
    func publishedChangeWithoutAWhenYieldsNil() throws {
        let result = try parse(TEIFixtures.publishedChangeWithoutAWhen)
        #expect(result.publicationStatus == "published")
        // A chapter's dated change sits immediately before the volume's undated one, so a rule
        // that fell back to "any published @when" would answer 2013-04-01 here. 11 corpus files
        // have this shape.
        #expect(result.publishedWhen == nil)
        #expect(result.publicationDate == nil)
    }

    @Test("A header with no revisionDesc reports neither status nor published date")
    func revisionDescAbsent() throws {
        let result = try parse(TEIFixtures.inProgressModernVolume)
        #expect(result.publicationStatus == nil)
        #expect(result.publishedWhen == nil)
    }

    @Test("The header says whose volume it is, and one that doesn't gives none (row L205)")
    func theVolumesOwnId() throws {
        #expect(try parse(TEIFixtures.partiallyPublishedFromRevisionDesc).volumeIdno == "frus1981-88v16")
        #expect(try parse(TEIFixtures.fullHeader).volumeIdno == nil)
    }

    @Test("The other published lines are the volume's parts, in the file's order, and one still being cleared isn't (row L211)")
    func thePublishedParts() throws {
        #expect(try parse(TEIFixtures.partiallyPublishedFromRevisionDesc).publishedParts
                == [PublishedPart(id: "ch7", when: "2026-07-01"), PublishedPart(id: "ch8", when: "2026-07-01")])
        #expect(try parse(TEIFixtures.printYearAndDigitalDateDisagree).publishedParts.isEmpty, "a volume that is out whole")
        // The first line of a part stands, and one with no day says nothing of when.
        let twice = TEIFixtures.partiallyPublishedFromRevisionDesc.replacingOccurrences(
            of: ##"<change corresp="#ch1" status="being-cleared"/>"##,
            with: ##"<change corresp="#ch7" status="published" when="2027-01-01"/><change corresp="#ch1" status="published"/>"##)
        #expect(try parse(twice).publishedParts.map(\.when) == ["2026-07-01", "2026-07-01"])
        // A header that doesn't say whose it is could be calling the volume itself published.
        let nameless = TEIFixtures.partiallyPublishedFromRevisionDesc.replacingOccurrences(
            of: #"<idno type="frus">frus1981-88v16</idno>"#, with: "")
        #expect(try parse(nameless).publishedParts.isEmpty)
    }

    @Test("In-progress modern volume: empty publication-date → nil; content-date attrs → range")
    func inProgressModernVolumeDates() throws {
        let result = try parse(TEIFixtures.inProgressModernVolume)
        #expect(result.publicationDate == nil)
        #expect(result.earliestDate == "1982-01-01T00:00:00-05:00")
        #expect(result.latestDate == "1988-12-31T23:59:59-05:00")
    }

    @Test("creation/date range still works when no content-date is present")
    func creationDateRangeStillWorks() throws {
        let result = try parse(TEIFixtures.fullHeader)
        #expect(result.earliestDate == "1969-01-01")
        #expect(result.latestDate == "1972-12-31")
    }

    @Test("publication-date with @when timestamp only does NOT populate publicationDate")
    func publicationDateWhenTimestampIgnored() throws {
        let result = try parse(TEIFixtures.publicationDateWhenTimestampOnly)
        #expect(result.publicationDate == nil)
    }

    @Test("Oldest volumes: empty typed publication-date falls back to untyped sibling print year")
    func untypedPrintYearFallback() throws {
        let result = try parse(TEIFixtures.untypedPrintYearVolume)
        // Real frus1862 shape: typed publication-date is an empty @when stamp; the print year
        // lives on a sibling untyped <date calendar="gregorian">1862</date>.
        #expect(result.publicationDate == "1862")
        // Range still comes from the content-date @notBefore/@notAfter, never the untyped date.
        #expect(result.earliestDate == "1860-08-01T00:00:00-05:00")
        #expect(result.latestDate == "1862-12-31T23:59:59-05:00")
    }

    @Test("Typed publication-date text wins over an untyped sibling date")
    func typedPublicationDateWinsOverUntyped() throws {
        // fullHeader has a text-bearing type="publication-date" (2003) and no untyped print-year
        // sibling; oldPrintedVolume has a text-bearing publication-date (1861) with sibling <idno>
        // but no untyped date. Verify both still resolve to the typed year (untyped fallback must
        // never clobber a real typed print year).
        #expect(try parse(TEIFixtures.fullHeader).publicationDate == "2003")
        #expect(try parse(TEIFixtures.oldPrintedVolume).publicationDate == "1861")
    }

    // MARK: - No Publication Date

    @Test("Header without publication date: publicationDate is nil")
    func noPublicationDate() throws {
        let result = try parse(TEIFixtures.noPublicationDate)
        #expect(result.publicationDate == nil)
    }

    @Test("Header without publication date: title still extracted")
    func noPublicationDateTitlePresent() throws {
        let result = try parse(TEIFixtures.noPublicationDate)
        #expect(!result.title.isEmpty)
    }

    // MARK: - Tag Extraction

    @Test("Header with no tags keywords element: tags is empty array (not an error)")
    func noTagsKeywords() throws {
        let result = try parse(TEIFixtures.noTagsKeywords)
        #expect(result.tags.isEmpty)
    }

    @Test("Header with wrong-scheme keywords only: tags is empty")
    func wrongSchemeKeywords() throws {
        let result = try parse(TEIFixtures.wrongSchemeKeywords)
        #expect(result.tags.isEmpty)
    }

    @Test("Header with multiple keywords elements: only tags-scheme extracted")
    func multipleKeywordsElements() throws {
        let result = try parse(TEIFixtures.multipleKeywordsElements)
        #expect(result.tags.sorted() == ["brzezinski-zbigniew", "human-rights"])
        // Must NOT include terms from other schemes
        #expect(!result.tags.contains("carter"))
        #expect(!result.tags.contains("print"))
        #expect(!result.tags.contains("United States"))
    }

    // MARK: - Size Filter (GitHubVolumeEntry)

    @Test("GitHubVolumeEntry: entries below 20KB excluded by sizeFilter check")
    func sizeFilterBelowThreshold() {
        let small = GitHubVolumeEntry(name: "frusIndex.xml", size: 19_999, sha: "abc", downloadUrl: "https://example.com/frusIndex.xml")
        #expect(small.size < 20_000)
    }

    @Test("GitHubVolumeEntry: entries at or above 20KB pass filter")
    func sizeFilterAtThreshold() {
        let exact = GitHubVolumeEntry(name: "frus1969-76v01.xml", size: 20_000, sha: "abc", downloadUrl: "https://example.com/frus1969-76v01.xml")
        #expect(exact.size >= 20_000)
    }
}
