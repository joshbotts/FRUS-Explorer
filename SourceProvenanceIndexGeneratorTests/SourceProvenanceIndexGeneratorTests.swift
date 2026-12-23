// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
@testable import SourceProvenanceIndexGeneratorCore
import SourceNoteKit

// MARK: - ProvenanceCategory.from exhaustive mapping

@Suite("ProvenanceCategory.from maps every ParsedSourceNote case")
struct ProvenanceCategoryMappingTests {

    @Test("centralFiles → centralDecimalFile")
    func centralFiles() {
        #expect(ProvenanceCategory.from(.centralFiles(recordGroup: "RG-59", fileIdentifier: "1"), note: "") == .centralDecimalFile)
    }

    @Test("cfpfFile → centralForeignPolicyFile")
    func cfpf() {
        #expect(ProvenanceCategory.from(.cfpfFile(fileIdentifier: "P840114–1808"), note: "") == .centralForeignPolicyFile)
    }

    @Test("lotFile → lotFile")
    func lot() {
        #expect(ProvenanceCategory.from(.lotFile(recordGroup: "59", lotNumber: "60 D 627", fileIdentifier: nil), note: "") == .lotFile)
    }

    @Test("presidentialLibrary → presidentialLibrary")
    func presidential() {
        #expect(ProvenanceCategory.from(.presidentialLibrary(library: "Eisenhower Library", collection: "Dulles Papers", fileIdentifier: nil), note: "") == .presidentialLibrary)
    }

    @Test("naraCollection → naraCollection")
    func nara() {
        #expect(ProvenanceCategory.from(.naraCollection(recordGroup: "59", series: nil, lotFile: nil, box: nil), note: "") == .naraCollection)
    }

    @Test("ciaCollection → intelligence")
    func cia() {
        #expect(ProvenanceCategory.from(.ciaCollection(jobNumber: "80-01795R", box: nil, description: "CIA"), note: "") == .intelligence)
    }

    @Test("namedFileSeries → namedFileSeries")
    func named() {
        #expect(ProvenanceCategory.from(.namedFileSeries(seriesName: "IO Files", fileIdentifier: nil), note: "") == .namedFileSeries)
    }

    @Test("foreignGovernmentArchive → foreignArchive")
    func foreign() {
        #expect(ProvenanceCategory.from(.foreignGovernmentArchive(description: "PRO"), note: "") == .foreignArchive)
    }

    @Test("previouslyPublished → previouslyPublished")
    func published() {
        #expect(ProvenanceCategory.from(.previouslyPublished(citation: "Treaty Series No. 762"), note: "") == .previouslyPublished)
    }

    @Test("unrecognized → unrecognized")
    func unrecognized() {
        #expect(ProvenanceCategory.from(.unrecognized(rawText: "???"), note: "") == .unrecognized)
    }

    @Test("orderedCases covers every case exactly once")
    func orderedCasesComplete() {
        #expect(Set(ProvenanceCategory.orderedCases) == Set(ProvenanceCategory.allCases))
        #expect(ProvenanceCategory.orderedCases.count == ProvenanceCategory.allCases.count)
    }

    /// #1543: eleven categories, the Subject-Numeric File second. The declaration order is pinned
    /// with the artifact order because the app's map lens colours by position in `allCases`.
    @Test("There are eleven categories, in one order, with the Subject-Numeric File second")
    func elevenCategoriesInOrder() {
        #expect(ProvenanceCategory.orderedCases.count == 11)
        #expect(ProvenanceCategory.orderedCases == ProvenanceCategory.allCases)
        #expect(ProvenanceCategory.orderedCases.map(\.rawValue) == [
            "centralDecimalFile", "subjectNumericFile", "centralForeignPolicyFile", "lotFile",
            "presidentialLibrary", "naraCollection", "intelligence", "namedFileSeries",
            "foreignArchive", "previouslyPublished", "unrecognized",
        ])
    }
}

// MARK: - Full SourceNoteParser → ProvenanceCategory pipeline

@Suite("Real source-note strings through the full parser pipeline")
struct PipelineTests {

    private func category(_ note: String) -> ProvenanceCategory {
        ProvenanceCategory.from(SourceNoteParser().parse(note), note: note)
    }

    // MARK: #1543 — a central-files citation is placed by its form

    @Test("A Subject-Numeric citation is subjectNumericFile in either wording")
    func subjectNumericBothWordings() {
        // frus1964-68v01/d5 — Department-led; `.centralFiles` before #1543 made it centralDecimalFile.
        #expect(category("Source: Department of State, Central Files, POL 27 VIET S. Secret.") == .subjectNumericFile)
        // frus1964-68v14/d93 — National-Archives-led; `.naraCollection` made it naraCollection.
        #expect(category("Source: National Archives and Records Administration, RG 59, Central Files 1964–66, POL 27 VIET S. Secret; Immediate; Exdis.")
                == .subjectNumericFile)
        // frus1969-76ve09p2/d78 — cited under the Central Foreign Policy File's name.
        #expect(category("Source: National Archives, RG 59, Central Foreign Policy File, 1970–73, POL 27–14 Arab-Israeli. Confidential.")
                == .subjectNumericFile)
    }

    @Test("A decimal number cited through the National Archives is centralDecimalFile")
    func decimalThroughTheNationalArchives() {
        // frus1961-63v25/d494
        #expect(category("Source: National Archives and Records Administration, RG 59, Central Files 1960–63, 399.731/7–2561. Confidential.")
                == .centralDecimalFile)
        // frus1951-54Iran/d86 — a class spaced after its dot, which the class grammar reads from index
        // version 77 (#2079: `888. 10` is `888.10`), where it was this test's number it could not read.
        #expect(category("Source: National Archives, RG 59, Central Files 1950–1954, 888. 10/7–1852. Top Secret; Priority; NIACT.")
                == .centralDecimalFile)
        // Constructed, on the personnel files' form (`123 Clark, Lewis`, 647 notes worded through the
        // Department): a number the class grammar cannot read stays where it was.
        #expect(category("Source: National Archives, RG 59, Central Files 1950–1954, 123 Clark, Lewis. Secret.")
                == .naraCollection)
    }

    @Test("A film number and a Department-led decimal number keep their categories")
    func unchangedCentralCategories() {
        // The control: the form rule is running — the same heading over a Subject-Numeric file
        // (frus1969-76ve07/d110) is placed by it — so what follows is kept by the rule, not by
        // its absence.
        #expect(category("Source: National Archives, RG 59, Central Files 1970–73, AID (US) INDIA. Secret.")
                == .subjectNumericFile)
        // frus1969-76v22/d17
        #expect(category("Source: National Archives, RG 59, Central Foreign Policy File, P840114–1808. Confidential; Priority; Nodis; Stadis.")
                == .centralForeignPolicyFile)
        // frus1969-76v31/d37 — by name alone.
        #expect(category("Source: National Archives, RG 59, Central Foreign Policy Files. Secret; Limdis.")
                == .centralForeignPolicyFile)
        // frus1961-63v11/d301 — a decimal number dated March 1963.
        #expect(category("Source: Department of State, Central Files, 611.61/3-2763. Secret; Operational Immediate.")
                == .centralDecimalFile)
        // frus1958-60v05mSupp/co_d36 — no form at all: the v2 category.
        #expect(category("Source: Department of State, Central Files. Secret; Official-Informal.") == .centralDecimalFile)
        // frus1969-76ve08/d15 — an office file under the heading stays a NARA collection.
        #expect(category("Source: National Archives, RG 59, Central Files 1970–73, Entry 5463, Records of Henry Kissinger, Box 5, Nodis Memoranda of Conversations, November 1974 (2). Secret; Nodis.")
                == .naraCollection)
    }

    @Test("Decimal central-file note → centralDecimalFile")
    func decimal() {
        #expect(category("763.72110/8937: Telegram") == .centralDecimalFile)
    }

    @Test("Bare File No. note → centralDecimalFile")
    func fileNo() {
        #expect(category("File No. 3767/5.") == .centralDecimalFile)
    }

    @Test("Lot-file note → lotFile")
    func lot() {
        #expect(category("Source: Department of State, S/S Files: Lot 60 D 627, Box 12") == .lotFile)
    }

    @Test("Central Foreign Policy File / P-reel note → centralForeignPolicyFile")
    func cfpf() {
        #expect(category("Source: National Archives, RG 59, Central Foreign Policy File, P840114–1808") == .centralForeignPolicyFile)
        #expect(category("Part of the on-line Access to Archival Databases: Electronic Telegrams, P-Reel") == .centralForeignPolicyFile)
    }

    @Test("Presidential-library note → presidentialLibrary")
    func presidential() {
        #expect(category("Eisenhower Library, Dulles Papers, White House Memoranda Series") == .presidentialLibrary)
    }

    @Test("Empty / whitespace note → unrecognized")
    func empty() {
        #expect(category("") == .unrecognized)
        #expect(category("   \n\t  ") == .unrecognized)
    }
}

// MARK: - Coverage-decade bucketing

@Suite("coverageDecade bucketing")
struct DecadeBucketingTests {

    private func entry(_ earliest: String?, _ latest: String?, title: String? = nil, subseries: String? = nil)
        -> ManifestVolumeEntry {
        ManifestVolumeEntry(volumeId: "v", title: title, subseries: subseries,
                            dateRange: .init(earliest: earliest, latest: latest))
    }

    @Test("A volume counts in the decade of the middle year it covers, by the years in its title")
    func theTitlesYears() {
        let series = "Foreign Relations of the United States, "
        // By its documents, whose last is from 1975, this one stood in the 1960s.
        #expect(coverageDecade(for: entry("1952-01-11T00:00:00-05:00", "1975-05-12T23:59:59-05:00",
                                          title: series + "1952–1954, Guatemala", subseries: "1952-54")) == 1950)
        #expect(coverageDecade(for: entry("1974-08-13", "1981-01-13",
                                          title: series + "1969–1976, Volume XXXVII, Energy Crisis, 1974–1980",
                                          subseries: "1969-76")) == 1970)
        #expect(coverageDecade(for: entry("1861-01-21", "1864-11-27", title: "Papers Relating to Foreign Affairs",
                                          subseries: "1864")) == 1860)
    }

    @Test("Where neither the title nor the subseries gives a year, the documents' years do")
    func theDocumentsYears() {
        #expect(coverageDecade(for: entry("1918-01-01T00:00:00-05:00", "1922-12-31T23:59:59-05:00")) == 1920)
        #expect(coverageDecade(for: entry("1955-01-01T00:00:00Z", "1957-12-31T00:00:00Z")) == 1950)
        #expect(coverageDecade(for: entry("1933-01-01T00:00:00Z", nil)) == 1930)
        #expect(coverageDecade(for: entry(nil, "1948-01-01T00:00:00Z")) == 1940)
        #expect(coverageDecade(for: entry(nil, nil)) == nil)
        #expect(coverageDecade(for: ManifestVolumeEntry(volumeId: "v", title: nil, subseries: nil, dateRange: nil)) == nil)
    }
}

// MARK: - Source-note extraction

@Suite("SourceNoteExtractor")
struct SourceNoteExtractorTests {

    @Test("Collects type=source notes across note/seg/p, ignores others, collapses whitespace")
    func extract() {
        let xml = Data("""
        <TEI xmlns="http://www.tei-c.org/ns/1.0">
          <text><body>
            <div type="document">
              <head>Doc 1<note type="source">763.72110/8937:
                    Telegram</note></head>
              <p>Body text that is not a source note.</p>
            </div>
            <div type="document">
              <note type="source">Source: Department of State, S/S Files: Lot 60 D 627</note>
            </div>
            <div type="document">
              <seg type="source">File No. 3767/5.</seg>
            </div>
          </body></text>
        </TEI>
        """.utf8)
        let notes = SourceNoteExtractor.extract(fromXML: xml, volumeId: "frus1952-54v01")
        #expect(notes.count == 3)
        #expect(notes[0] == "763.72110/8937: Telegram")
        #expect(notes[1] == "Source: Department of State, S/S Files: Lot 60 D 627")
        #expect(notes[2] == "File No. 3767/5.")
    }

    @Test("A source element wrapping an inner typed element yields one note")
    func nested() {
        let xml = Data("""
        <TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>
          <note type="source">Source: <hi type="source">RG 59</hi>, Central Files</note>
        </body></text></TEI>
        """.utf8)
        let notes = SourceNoteExtractor.extract(fromXML: xml, volumeId: "frus1961-63v01")
        #expect(notes.count == 1)
        #expect(notes[0] == "Source: RG 59, Central Files")
    }

    /// Two divisions as `frus1981-88v16` prints them: document 1, whose chapter waits for clearance, and
    /// document 393, which is published.
    @Test("The notice of a document not yet released isn't a source note (decision 906)")
    func skipsTheNoticeOfADocumentNotYetReleased() {
        let xml = Data("""
        <TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>
          <div n="1" subtype="historical-document" type="document-pending" xml:id="d1">
            <head>Document 1</head>
            <note rend="inline" type="source">[This document will be published once its chapter has been cleared \
        for publication. For more information, see <ref target="#about-the-digital-edition">About the Digital \
        Edition</ref>.]</note>
          </div>
          <div n="393" subtype="historical-document" type="document" xml:id="d393">
            <head>393. Paper Prepared in the Central Intelligence Agency<note n="1" type="source" \
        xml:id="d393fn1">Source: Central Intelligence Agency, Office of Support Services (DI), Job 90T00114R: \
        Intelligence Publications Files (1986–1987), Box 1, Folder 38. Secret; Noforn.</note></head>
          </div>
        </body></text></TEI>
        """.utf8)
        let notes = SourceNoteExtractor.extract(fromXML: xml, volumeId: "frus1981-88v16")
        #expect(notes == ["""
            Source: Central Intelligence Agency, Office of Support Services (DI), Job 90T00114R: Intelligence \
            Publications Files (1986–1987), Box 1, Folder 38. Secret; Noforn.
            """], "What is counted as a source note: \(notes)")
    }

    /// The British Treasury's own number over `frus1864p1` d201, as its volume tags it and as the same number would be read in
    /// `frus1907p1`.
    @Test("A number in a volume of 1906 or earlier isn't a source note (the owner's answer 795)")
    func anEarlyVolumeHasNone() {
        let xml = Data("""
        <TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>
          <div type="document" n="201" xml:id="d201"><note rend="inline" type="source">57013/1.</note>
          <head>Her Majesty’s Treasury to Laird Brothers.</head></div>
        </body></text></TEI>
        """.utf8)
        #expect(SourceNoteExtractor.extract(fromXML: xml, volumeId: "frus1864p1") == [])
        #expect(SourceNoteExtractor.extract(fromXML: xml, volumeId: "frus1907p1") == ["57013/1."])
    }

    /// `frus1955-57v15` d105 as it's tagged: its source note, then a mark over the attachment, which a footnote of its own
    /// classifies.
    @Test("A mark over an attachment isn't a source note, with a footnote inside it or not (the owner's answer 795)")
    func aMarkIsNone() {
        let xml = Data("""
        <TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>
          <div type="document" n="105" xml:id="d105"><head>105. Memorandum From the Secretary of State’s Special Assistant
            (<persName>Russell</persName>)<note n="1" type="source" xml:id="d105fn1">Source: Department of State, <gloss>NEA</gloss>
            Files: Lot 59 D 518, Cost of Arab-Israel Settlement: FHR’s memo to S, with Spec. Assistant’s reply (Feb 14 and
            15). Top Secret; Alpha.</note></head>
          <note rend="inline" type="source"><hi rend="strong">[Attachment]</hi><note n="3" xml:id="d105fn3">Top Secret;
            Alpha.</note></note></div>
        </body></text></TEI>
        """.utf8)
        #expect(SourceNoteExtractor.extract(fromXML: xml, volumeId: "frus1955-57v15")
                == ["Source: Department of State, NEA Files: Lot 59 D 518, Cost of Arab-Israel Settlement: FHR’s memo to S, with Spec. "
                    + "Assistant’s reply (Feb 14 and 15). Top Secret; Alpha."])
    }
}

// MARK: - VolumeBucketTests

/// The per-volume table schema 2 adds (#267), driven over a fixture corpus.
///
/// The decade table was already covered; nothing exercised `byVolume`, and a mutation sweep
/// confirmed it — dropping the field entirely, and dropping its per-category counting, both left
/// the suite green. These run the real scan so the parse, the category mapping and the bucketing
/// are the shipping ones.
///
/// Version history:
///   1.0 — Session 2026-08-08: #267
@Suite("Source provenance — per-volume buckets")
struct VolumeBucketTests {

    /// A volume whose documents carry `notes` as their source notes.
    private func volume(_ id: String, notes: [String], in directory: URL) throws -> URL {
        let body = notes.map { "<note type=\"source\">\($0)</note>" }.joined(separator: "\n")
        let xml = "<TEI><text><body>\n\(body)\n</body></text></TEI>"
        let url = directory.appendingPathComponent("\(id).xml")
        try Data(xml.utf8).write(to: url)
        return url
    }

    private func corpus() throws -> (files: [URL], decades: [String: Int]) {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("prov-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let files = [
            try volume("frus1952-54v01", notes: [
                "Source: Department of State, Central Files, 611.41/3–553. Secret.",
                "Source: Department of State, Central Files, 788.5/9–1361. Top Secret.",
                "Source: Department of State, Conference Files: Lot 64 D 199, CF 100.",
            ], in: root),
            try volume("frus1952-54v02", notes: [
                "Source: Department of State, Conference Files: Lot 64 D 199, CF 200.",
            ], in: root),
            try volume("frus1964-68v01", notes: [
                "Source: Johnson Library, National Security File, Country File, Vietnam.",
            ], in: root),
            // Has a decade but no notes — must be skipped, not emitted as an empty bucket.
            try volume("frus1969-76v01", notes: [], in: root),
        ]
        return (files, ["frus1952-54v01": 1950, "frus1952-54v02": 1950,
                        "frus1964-68v01": 1960, "frus1969-76v01": 1970])
    }

    /// A volume none of whose documents is released yet has no source note to count, so it has no bucket and no
    /// place in its decade.
    @Test("A volume of documents not yet released is counted as one with no notes (decision 906)")
    func aVolumeNotYetReleasedHasNoBucket() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("prov-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let pending = root.appendingPathComponent("frus1981-88v16.xml")
        try Data("""
            <TEI><text><body><div type="document-pending" xml:id="d1"><head>Document 1</head><note rend="inline" \
            type="source">[This document will be published once its chapter has been cleared for \
            publication.]</note></div></body></text></TEI>
            """.utf8).write(to: pending)
        let scan = SourceProvenanceIndexRunner.build(
            xmls: [pending], decadeByVolume: ["frus1981-88v16": 1980], generated: "2026-12-22")
        #expect(scan.index.totalSourceNotes == 0)
        #expect(scan.index.byDecade.isEmpty)
        #expect(scan.skippedNoNotes == 1)
    }

    @Test("Every scanned volume with notes gets a bucket carrying its own counts")
    func perVolumeCounts() throws {
        let (files, decades) = try corpus()
        let index = SourceProvenanceIndexRunner
            .build(xmls: files, decadeByVolume: decades, generated: "2026-08-08").index
        let volumes = try #require(index.byVolume, "schema 2 must emit byVolume")

        #expect(volumes.map(\.volumeId) == ["frus1952-54v01", "frus1952-54v02", "frus1964-68v01"],
                "a volume with no source notes must not appear as an empty bucket")
        let first = try #require(volumes.first)
        #expect(first.decade == 1950)
        #expect(first.totalNotes == 3)
        #expect(first.counts["centralDecimalFile"] == 2, """
            The volume's own category counts are wrong: \(first.counts). A bucket that carried \
            the decade's counts, or none at all, would still pass every decade-level assertion.
            """)
        #expect(first.counts["lotFile"] == 1)
        #expect(first.counts["presidentialLibrary"] == nil, "zero counts are omitted")
    }

    @Test("The per-volume table sums to the decade table it ships beside")
    func volumesRollUpToDecades() throws {
        let (files, decades) = try corpus()
        let index = SourceProvenanceIndexRunner
            .build(xmls: files, decadeByVolume: decades, generated: "2026-08-08").index
        let volumes = try #require(index.byVolume)

        for bucket in index.byDecade {
            let members = volumes.filter { $0.decade == bucket.decade }
            #expect(members.reduce(0) { $0 + $1.totalNotes } == bucket.totalNotes,
                    "\(bucket.decade): volumes and decade disagree on the note total")
            #expect(members.count == bucket.volumeCount,
                    "\(bucket.decade): \(members.count) volume buckets vs volumeCount \(bucket.volumeCount)")
            var summed: [String: Int] = [:]
            for member in members {
                for (category, count) in member.counts { summed[category, default: 0] += count }
            }
            #expect(summed == bucket.counts, "\(bucket.decade): category counts disagree")
        }
        #expect(volumes.reduce(0) { $0 + $1.totalNotes } == index.totalSourceNotes)
        #expect(volumes.count == index.volumesCovered)
    }

    @Test("Buckets are sorted by volume id whatever order the scan saw them in")
    func bucketsAreSorted() throws {
        let (files, decades) = try corpus()
        let index = SourceProvenanceIndexRunner
            .build(xmls: files.reversed(), decadeByVolume: decades, generated: "2026-08-08").index
        let volumes = try #require(index.byVolume)
        #expect(volumes.map(\.volumeId) == volumes.map(\.volumeId).sorted(), """
            Reversing the scan order changed the output order, so the artifact's determinism \
            depends on the directory listing rather than on the writer.
            """)
    }

    /// #1543, through the real scan: a volume's two Subject-Numeric notes — one worded through the
    /// Department, one through the National Archives — land in the new slug's row, and the
    /// decimal number cited through the National Archives lands with the decimal file.
    @Test("A volume's Subject-Numeric notes are counted under subjectNumericFile")
    func subjectNumericNotesGetTheirOwnRow() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("prov-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let file = try volume("frus1964-68v14", notes: [
            "Source: Department of State, Central Files, POL 27 VIET S. Secret.",
            "Source: National Archives and Records Administration, RG 59, Central Files 1964–66, POL 27 VIET S. Secret; Immediate; Exdis.",
            "Source: National Archives and Records Administration, RG 59, Central Files 1960–63, 399.731/7–2561. Confidential.",
            "Source: National Archives, RG 59, Central Foreign Policy File, P840114–1808. Confidential.",
        ], in: root)
        let index = SourceProvenanceIndexRunner
            .build(xmls: [file], decadeByVolume: ["frus1964-68v14": 1960], generated: "2026-10-02").index
        let bucket = try #require(index.byVolume?.first)
        #expect(bucket.totalNotes == 4)
        #expect(bucket.counts == ["subjectNumericFile": 2, "centralDecimalFile": 1,
                                  "centralForeignPolicyFile": 1], """
            Before #1543 these four notes were 1 centralDecimalFile, 2 naraCollection and 1 \
            centralForeignPolicyFile. Got \(bucket.counts).
            """)
        #expect(index.categories.count == 11)
        #expect(index.categories.firstIndex(of: "subjectNumericFile") == 1)
        #expect(index.byDecade.first?.counts["subjectNumericFile"] == 2)
    }

    @Test("The artifact declares schema 2")
    func schemaVersion() throws {
        let (files, decades) = try corpus()
        let index = SourceProvenanceIndexRunner
            .build(xmls: files, decadeByVolume: decades, generated: "2026-08-08").index
        #expect(index.schemaVersion == 2)
    }
}
