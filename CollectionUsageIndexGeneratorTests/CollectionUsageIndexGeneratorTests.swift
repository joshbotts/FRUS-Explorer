// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
@testable import CollectionUsageIndexGeneratorCore
import CollectionAuthorityGeneratorCore
import SourceExplorerExportGeneratorCore

// MARK: - CollectionUsageIndexGeneratorTests

/// The aggregation behind `collection-usage-index.json` (#763), driven over a fixture corpus.
///
/// The fixtures are real TEI shapes with real citation grammar, not hand-built accumulator
/// dictionaries: the whole value of this generator is that it runs the *app's* parser, class
/// gate, and authority lookup, so a test that skipped them would pin nothing that matters.
///
/// Version history:
///   1.0 — Session 2026-08-08: #763
///   1.1 — 2026-12-13 (L128): a labelled three-digit class, which is read by the volume's year
@Suite("Collection usage index — generator")
struct CollectionUsageIndexGeneratorTests {

    // MARK: - Fixtures

    /// Two collections the fixture notes resolve to, by two different lookup steps.
    private func fixtureAuthority() -> AuthorityLookup {
        AuthorityLookup(collections: [
            AuthorityCollection(id: "lot:64D199", name: "Conference Files",
                                lotFileNorm: "64D199", naId: "1000"),
            AuthorityCollection(id: "txt:johnson library|national security file",
                                name: "National Security File",
                                repository: "Johnson Library", naId: "2000"),
        ])
    }

    /// One volume whose documents carry `notes` as their source notes.
    private func volume(_ id: String, notes: [String], in directory: URL) throws -> URL {
        let documents = notes.enumerated().map { index, note in
            """
              <div type="document" xml:id="d\(index + 1)">
                <head>Document \(index + 1)</head>
                <note type="source">\(note)</note>
                <p>Body.</p>
              </div>
            """
        }.joined(separator: "\n")
        let xml = """
        <TEI xmlns:frus="http://history.state.gov/frus/ns/1.0">
          <text><body>
        \(documents)
          </body></text>
        </TEI>
        """
        let url = directory.appendingPathComponent("\(id).xml")
        try Data(xml.utf8).write(to: url)
        return url
    }

    /// A corpus directory holding the three fixture volumes, plus its file list in scan order.
    private func fixtureCorpus() throws -> [URL] {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("usage-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        return [
            try volume("frus1952-54v01", notes: [
                "Source: Department of State, Conference Files: Lot 64 D 199, CF 100.",
                "Source: Department of State, Conference Files: Lot 64 D 199, CF 101.",
                // The exact decimal shape SourceNoteParserGrammarTests pins, en dash and all.
                "Source: Department of State, Central Files, 611.41/3–553. Secret.",
            ], in: root),
            try volume("frus1964-68v02", notes: [
                "Source: Johnson Library, National Security File, Country File, Vietnam.",
                "Source: Department of State, Conference Files: Lot 64 D 199, CF 200.",
            ], in: root),
            // A volume with no source notes at all — 51 shippable volumes are like this.
            try volume("frus1969-76v03", notes: [], in: root),
        ]
    }

    private func build(_ files: [URL]) throws -> CollectionUsageIndex {
        try CollectionUsageIndexRunner.build(files: files, authority: fixtureAuthority(),
                                             authorityCollectionCount: 2,
                                             generated: "2026-08-08")
    }

    // MARK: - Aggregation

    @Test("Documents are counted per collection and per volume, through the app's own lookup")
    func aggregatesByCollectionAndVolume() throws {
        let index = try build(try fixtureCorpus())

        let conference = try #require(row(index.collections, forKey: "lot:64D199",
                                          in: index.collectionIds))
        #expect(total(conference) == 3, "three documents cite Lot 64 D 199 across two volumes")
        #expect(volumeIds(conference, in: index) == ["frus1952-54v01", "frus1964-68v02"])
        #expect(conference.counts == [2, 1])

        let nsf = try #require(row(index.collections,
                                   forKey: "txt:johnson library|national security file",
                                   in: index.collectionIds))
        #expect(total(nsf) == 1)
        #expect(volumeIds(nsf, in: index) == ["frus1964-68v02"])
    }

    @Test("A central-file citation contributes its class, and a lot citation does not")
    func aggregatesClasses() throws {
        let index = try build(try fixtureCorpus())
        #expect(index.classKeys == ["611.41"], """
            The class vocabulary should hold exactly the one decimal class in the fixture. \
            Lot-file citations must not contribute a class — the gate is central-files-shaped \
            parses only (CollectionKeying.centralFilesClass). Got: \(index.classKeys)
            """)
        let cls = try #require(index.classes.first)
        #expect(cls.counts == [1])
        #expect(volumeIds(cls, in: index) == ["frus1952-54v01"])
    }

    @Test("Every scanned volume appears with its note total, including the ones with none")
    func volumeDenominatorsAreComplete() throws {
        let index = try build(try fixtureCorpus())
        #expect(index.volumes == ["frus1952-54v01", "frus1964-68v02", "frus1969-76v03"])
        #expect(index.volumeNoteCounts == [3, 2, 0], """
            A volume with no source notes must still appear, with zero. Dropping it would make \
            every per-volume share silently exclude it from the denominator.
            """)
        #expect(index.coverage.volumesScanned == 3)
        #expect(index.coverage.volumesWithNotes == 2)
        #expect(index.coverage.noteCount == 5)
    }

    @Test("Categories are counted for every note, including notes that resolve to nothing")
    func categoriesCoverEveryNote() throws {
        let index = try build(try fixtureCorpus())
        let counted = index.volumeCategories.reduce(0) { $0 + total($1) }
        #expect(counted == index.coverage.noteCount, """
            Every note has exactly one provenance category, so the category table must total the \
            note count — \(counted) vs \(index.coverage.noteCount). A note that resolved to no \
            collection and no class still belongs to a category, and that is the only table that \
            can carry it.
            """)
        #expect(index.coverage.notesInACollection == 4)
        #expect(index.coverage.notesWithAClassKey == 1)
    }

    /// A three-digit class printed after a label (`File No. 138/55`) is a class in the volumes of 1912 to 1918 and a
    /// case number in those of 1907 to 1911, so the reading needs the volume's year. The scan read every note without
    /// it until 2026-12-13, and left 42 documents of eight classes out of the bundled file (L128).
    @Test("A labelled three-digit class is counted in the years that print one, as the index stores it")
    func labelledThreeDigitClassNeedsTheVolumesYear() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("usage-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let index = try build([
            // The Numerical File's years: a case and its item, and no class.
            try volume("frus1909", notes: ["File No. 138/55"], in: root),
            // The decimal file's: the two documents `frus1915Supp` prints this way, and one that keeps the build from
            // refusing a corpus that joins to nothing.
            try volume("frus1915Supp", notes: [
                "File No. 138/55", "File No. 138/87",
                "Source: Department of State, Conference Files: Lot 64 D 199, CF 100.",
            ], in: root),
        ])
        #expect(index.classKeys == ["138"], "Got \(index.classKeys)")
        let passports = try #require(row(index.classes, forKey: "138", in: index.classKeys))
        #expect(volumeIds(passports, in: index) == ["frus1915Supp"])
        #expect(total(passports) == 2)
    }

    /// #1543, through the real scan at the document grain: both wordings of a Subject-Numeric
    /// citation land in the new slug's row, the class they share is still one class, and the
    /// decimal number cited through the National Archives is counted with the decimal file.
    @Test("A volume's Subject-Numeric notes are counted under subjectNumericFile")
    func subjectNumericNotesGetTheirOwnRow() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("usage-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let files = [
            try volume("frus1964-68v14", notes: [
                "Source: Department of State, Central Files, POL 27 VIET S. Secret.",
                "Source: National Archives and Records Administration, RG 59, Central Files 1964–66, POL 27 VIET S. Secret; Immediate; Exdis.",
                "Source: National Archives and Records Administration, RG 59, Central Files 1960–63, 399.731/7–2561. Confidential.",
                // Keeps the build from refusing a corpus that joins to nothing.
                "Source: Department of State, Conference Files: Lot 64 D 199, CF 100.",
            ], in: root),
        ]
        let index = try build(files)

        #expect(index.categories.count == 11)
        #expect(index.categories.firstIndex(of: "subjectNumericFile") == 1)
        func count(_ slug: String) throws -> Int {
            let key = try #require(index.categories.firstIndex(of: slug))
            return index.volumeCategories.first { $0.key == key }.map(total) ?? 0
        }
        #expect(try count("subjectNumericFile") == 2, """
            Before #1543 the Department-led note was centralDecimalFile and the \
            National-Archives-led one naraCollection.
            """)
        #expect(try count("centralDecimalFile") == 1)
        #expect(try count("naraCollection") == 0)
        #expect(try count("lotFile") == 1)
        // The class lens does not move: one Subject-Numeric class carrying both documents, and
        // the decimal class.
        #expect(index.classKeys == ["399.731", "POL 27 VIET S"])
        let subjectNumeric = try #require(row(index.classes, forKey: "POL 27 VIET S", in: index.classKeys))
        #expect(total(subjectNumeric) == 2)
    }

    @Test("Coverage reports what the scan reached, not what exists")
    func coverageIsHonest() throws {
        let index = try build(try fixtureCorpus())
        #expect(index.coverage.authorityCollectionCount == 2)
        #expect(index.coverage.authorityCollectionsReached == 2)
        #expect(index.coverage.notesInACollection < index.coverage.noteCount,
                "the fixture includes a note that resolves to no collection — the gap is the point")
    }

    // MARK: - Shape and determinism

    @Test("Rows are sorted, volume indices ascend, and the parallel arrays agree")
    func shapeInvariants() throws {
        let index = try build(try fixtureCorpus())
        for (label, rows) in [("collections", index.collections), ("classes", index.classes),
                              ("categories", index.volumeCategories)] {
            #expect(rows.map(\.key) == rows.map(\.key).sorted(),
                    "\(label) rows are not sorted by key — the diff would churn on every rebuild")
            for row in rows {
                #expect(row.volumes.count == row.counts.count, "\(label) row \(row.key) is ragged")
                #expect(row.volumes == row.volumes.sorted(), "\(label) row \(row.key) is unsorted")
                #expect(!row.volumes.isEmpty, "\(label) row \(row.key) is empty and should be absent")
                #expect(row.counts.allSatisfy { $0 > 0 }, "\(label) row \(row.key) stores a zero")
            }
        }
        #expect(index.volumes == index.volumes.sorted())
        #expect(index.collectionIds == index.collectionIds.sorted())
        #expect(index.classKeys == index.classKeys.sorted())
        #expect(index.volumeNoteCounts.count == index.volumes.count)
    }

    @Test("Vocabularies come out sorted even when the accumulator fills in reverse")
    func vocabulariesAreSortedNotHashOrdered() throws {
        // The three-volume fixture above cannot see this: with two collection ids, an unsorted
        // dictionary order is sorted half the time, and two builds inside one process share a hash
        // seed so the determinism test agrees with itself either way (measured — the sweep's M4
        // survived both). Twenty-four ids inserted in descending order make hash order and sorted
        // order coincide only by accident that will not happen.
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("usage-wide-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let lots = (10...33).reversed().map { "\($0)D100" }
        let authority = AuthorityLookup(collections: lots.map {
            AuthorityCollection(id: "lot:\($0)", name: "Lot \($0)", lotFileNorm: $0)
        })
        let notes = lots.map { "Source: Department of State, Files: Lot \($0), CF 1." }
            + ["Source: Department of State, Central Files, 611.41/3–553. Secret."]
        let file = try volume("frus1955-57v01", notes: notes, in: root)

        let index = try CollectionUsageIndexRunner.build(
            files: [file], authority: authority, authorityCollectionCount: lots.count,
            generated: "2026-08-08")

        #expect(index.collectionIds.count > 20, "fixture did not resolve — the guard would be vacuous")
        #expect(index.collectionIds == index.collectionIds.sorted(), """
            The collection vocabulary is in hash order, not sorted order. Every rebuild would then \
            renumber every row key and produce a whole-file diff nobody can review.
            """)
        // …and the row keys must still name the right collections after that ordering.
        for row in index.collections {
            let id = index.collectionIds[row.key]
            #expect(id.hasPrefix("lot:"), "row \(row.key) points at \(id)")
        }
    }

    @Test("The same corpus in a different file order produces the same bytes")
    func buildIsDeterministic() throws {
        let files = try fixtureCorpus()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        let forward = try encoder.encode(try build(files))
        let reversed = try encoder.encode(try build(files.reversed()))
        #expect(forward == reversed, """
            Scan order changed the artifact. Every rebuild would then produce a diff nobody can \
            review, and two machines would disagree about the same corpus.
            """)
    }

    @Test("A ragged row is refused on decode rather than read short")
    func raggedRowIsRefused() throws {
        let json = """
        {"categories":[],"classKeys":[],"classes":[],"collectionIds":["a"],
         "collections":[{"k":0,"n":[1],"v":[0,1]}],
         "coverage":{"authorityCollectionCount":1,"authorityCollectionsReached":1,
           "noteCount":1,"notesInACollection":1,"notesWithAClassKey":0,
           "volumesScanned":1,"volumesWithNotes":1},
         "generated":"2026-08-08","schemaVersion":1,"volumeCategories":[],
         "volumeNoteCounts":[1,1],"volumes":["v1","v2"]}
        """
        #expect(throws: (any Error).self) {
            _ = try JSONDecoder().decode(CollectionUsageIndex.self, from: Data(json.utf8))
        }
    }

    // MARK: - The refusal

    @Test("A corpus that joins to nothing throws instead of writing an index of zeroes")
    func brokenJoinThrows() throws {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("usage-empty-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        // Notes that parse, but resolve to no collection in this authority and carry no class.
        let file = try volume("frus1950v01", notes: [
            "Printed from an unsigned copy.", "The original is in an unnamed private collection.",
        ], in: root)
        #expect(throws: CollectionUsageError.self) {
            _ = try CollectionUsageIndexRunner.build(
                files: [file], authority: self.fixtureAuthority(),
                authorityCollectionCount: 2, generated: "2026-08-08")
        }
    }

    // MARK: - Helpers

    private func row(_ rows: [CollectionUsageIndex.UsageRow], forKey key: String,
                     in vocabulary: [String]) -> CollectionUsageIndex.UsageRow? {
        guard let index = vocabulary.firstIndex(of: key) else { return nil }
        return rows.first { $0.key == index }
    }

    private func total(_ row: CollectionUsageIndex.UsageRow) -> Int { row.counts.reduce(0, +) }

    private func volumeIds(_ row: CollectionUsageIndex.UsageRow,
                           in index: CollectionUsageIndex) -> [String] {
        row.volumes.map { index.volumes[$0] }
    }
}
