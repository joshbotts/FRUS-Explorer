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

// MARK: - CitationListTests

/// Row L195, the owner's answers 1032 to 1034: a working corpus's documents as a CSV, a BibTeX file and an RIS file.
///
/// Three real files made from a corpus of 282 documents were the owner's to approve. The writer gives them back byte for byte
/// (`l195/cite2` on the Mac that made them). Here a fixture of seven documents has each case the three hold: a numbered document, a
/// note over a year, a page with no number, two in a volume that isn't indexed, and one in a volume the catalogue doesn't have.
///
/// Version history:
///   1.0 — 2026-12-31 (row L195): initial implementation
@Suite("L195: a working corpus as a list of citations")
struct CitationListTests {

    // MARK: Fixture

    private static let english = Locale(identifier: "en_US")
    private static let utc = TimeZone(identifier: "UTC") ?? .gmt

    private static func volume(_ id: String, _ title: String, _ editors: [String], _ year: String) -> VolumeManifestEntry {
        VolumeManifestEntry(volumeId: id, filename: "\(id).xml", subseries: "1948", title: title, dateRange: DateRange(earliest: nil, latest: nil),
                            publicationDate: year, status: .published, editors: editors, generalEditor: nil, sizeBytes: 0, tags: [])
    }

    private static let volumes = [
        "frus1948v02": volume("frus1948v02", "Foreign Relations of the United States, 1948, Germany and Austria, Volume II",
                              ["William Slany", "S. Everett Gleason"], "1973"),
        "frus1949v03": volume("frus1949v03", "Foreign Relations of the United States, 1949, Council of Foreign Ministers; Germany and Austria, Volume III",
                              ["Charles S. Sampson"], "1975"),
    ]

    /// In no order. The last three aren't in the index.
    private static let keys = ["frus2099v01/d7", "frus1949v03/d45", "frus1948v02/ch4", "frus1948v02/d10", "frus1948v02/d9", "frus1948v02/d516",
                               "frus1949v03/ch2"]

    private static let index: [DocumentKey: CitationList.Document] = [
        DocumentKey("frus1948v02", "d9"): .init(
            header: "9. The Chargé in the “Soviet” Union (Kohler) to the Secretary of State, #12", dateline: "Moscow, July 1, 1948—3 p.m.",
            printedNumber: "9", isEditorialNote: false, firstDay: "1948-07-01", lastDay: "1948-07-01"),
        DocumentKey("frus1948v02", "d10"): .init(header: "Memorandum", dateline: nil, printedNumber: "10", isEditorialNote: false, firstDay: nil, lastDay: nil),
        DocumentKey("frus1948v02", "d516"): .init(header: "Editorial Note", dateline: nil, printedNumber: "516", isEditorialNote: true,
                                                  firstDay: "1948-01-03", lastDay: "1948-12-31"),
        DocumentKey("frus1948v02", "ch4"): .init(header: "IV. The blockade", dateline: nil, printedNumber: nil, isEditorialNote: false,
                                                 firstDay: "1948-06-01", lastDay: "1949-05-12"),
    ]

    private static func list(name: String = "Berlin @ “work”", keys: [String] = keys, from description: String? = "Search results (year 1948)",
                             query: String? = "berlin", saved: Bool = true, style: CitationStyle = .historyAtState) throws -> CitationList {
        let day = try Date("2026-10-21T12:00:00Z", strategy: .iso8601), today = try Date("2026-12-31T12:00:00Z", strategy: .iso8601)
        let corpus = WorkingCorpusSource(id: UUID(), name: name, documentKeys: keys, capturedAt: saved ? day : nil, sourceQuery: query,
                                         sourceDescription: description, truncation: .complete)
        return CitationList(of: corpus, style: style, volumes: volumes, appVersion: "1.2", date: today, locale: english, timeZone: utc)
    }

    private static func text(_ format: CitationList.Format, _ list: CitationList) async throws -> String {
        let file = try await list.file(format) { keys in index.filter { keys.contains($0.key) } }
        return String(decoding: format == .csv ? file.dropFirst(3) : file, as: UTF8.self)
    }

    // MARK: The three files

    @Test("The CSV has its heading on lines that can be left out, and a row for each document by volume and then by number")
    func csv() async throws {
        // A corpus that holds a document twice, as one from another device may, lists it once.
        let list = try Self.list(keys: Self.keys + ["frus1948v02/d9"])
        let file = try await list.file(.csv) { keys in Self.index.filter { keys.contains($0.key) } }
        #expect(Array(file.prefix(3)) == [0xEF, 0xBB, 0xBF], "Excel reads the accents by this mark")
        #expect(list.count == 7)
        let slany = "\"Foreign Relations of the United States, 1948, Germany and Austria, Volume II, eds. William Slany and S. Everett Gleason (Washington, D.C.: Government Printing Office, 1973)"
        let sampson = "\"Foreign Relations of the United States, 1949, Council of Foreign Ministers; Germany and Austria, Volume III, ed. Charles S. Sampson (Washington, D.C.: Government Printing Office, 1975)"
        let site = "https://history.state.gov/historicaldocuments"
        #expect(try await Self.text(.csv, list) == """
            #,"Working corpus: Berlin @ “work”"
            #,"From: Search results for “berlin” (year 1948)"
            #,"Saved: October 21, 2026"
            #,"Documents: 7, in 3 volumes"
            #,"Not indexed on this device: 3 of these documents, in 2 volumes. They are cited by volume and number, with no title or date."
            #,"Made with FRUS Explorer 1.2 on December 31, 2026"
            Volume,Title,Document,Date,Last date,Citation,Address
            "FRUS, 1948, vol. II","The Chargé in the “Soviet” Union (Kohler) to the Secretary of State, #12",9,1948-07-01,,\(slany), Document 9.",\(site)/frus1948v02/d9
            "FRUS, 1948, vol. II",Memorandum,10,,,\(slany), Document 10.",\(site)/frus1948v02/d10
            "FRUS, 1948, vol. II",Editorial Note,516,1948-01-03,1948-12-31,\(slany), Document 516.",\(site)/frus1948v02/d516
            "FRUS, 1948, vol. II",IV. The blockade,,1948-06-01,1949-05-12,\(slany).",\(site)/frus1948v02/ch4
            "FRUS, 1949, vol. III",,45,,,\(sampson), Document 45.",\(site)/frus1949v03/d45
            "FRUS, 1949, vol. III",,,,,\(sampson).",\(site)/frus1949v03/ch2
            frus2099v01,,7,,,frus2099v01/d7,\(site)/frus2099v01/d7

            """)
    }

    @Test("The BibTeX file has the same heading in comments, with no at sign, and the records a collection's file has")
    func bibTeX() async throws {
        let text = try await Self.text(.bibTeX, Self.list())
        let parts = text.components(separatedBy: "\n\n")
        #expect(parts[0] == """
            % Working corpus: Berlin (at) “work”
            % From: Search results for “berlin” (year 1948)
            % Saved: October 21, 2026
            % Documents: 7, in 3 volumes
            % Not indexed on this device: 3 of these documents, in 2 volumes. They are cited by volume and number, with no title or date.
            % Made with FRUS Explorer 1.2 on December 31, 2026
            """)
        // BibTeX begins an entry at an at sign wherever one stands, a comment included, so there are as many as documents.
        #expect(parts.count == 8 && text.filter { $0 == "@" }.count == 7 && text.hasSuffix("}\n"))
        #expect(parts[1] == """
            @incollection{frus1948v02_d9,
              title     = {Document 9: The Chargé in the “Soviet” Union (Kohler) to the Secretary of State, #12},
              booktitle = {Foreign Relations of the United States, 1948, Germany and Austria, Volume II},
              editor    = {William Slany and S. Everett Gleason},
              publisher = {Government Printing Office},
              address   = {Washington, D.C.},
              year      = {1973},
              note      = {Document date: Moscow, July 1, 1948---3 p.m.},
              url       = {https://history.state.gov/historicaldocuments/frus1948v02/d9}
            }
            """)
        // A page with no number is titled by its heading. With no heading either, by the last part of its address.
        #expect(parts[4].contains("title     = {IV. The blockade}") && parts[5].contains("title     = {Document 45}") && parts[6].contains("title     = {ch2}"))
        // A volume the catalogue doesn't have is named by its id, and what isn't known of it isn't written.
        #expect(parts[7] == """
            @incollection{frus2099v01_d7,
              title     = {Document 7},
              booktitle = {frus2099v01},
              url       = {https://history.state.gov/historicaldocuments/frus2099v01/d7}
            }

            """)
    }

    @Test("The RIS file begins with its first record, since Zotero refuses one with more than four lines before it, and has no tags or notes")
    func ris() async throws {
        let text = try await Self.text(.ris, Self.list())
        let records = text.components(separatedBy: "\n\n")
        #expect(records.count == 7 && text.hasPrefix("TY  - CHAP\nTI  - Document 9: The Chargé"))
        #expect(records[2] == """
            TY  - CHAP
            TI  - Document 516: Editorial Note
            T2  - Foreign Relations of the United States, 1948, Germany and Austria, Volume II
            A3  - William Slany
            A3  - S. Everett Gleason
            PB  - Government Printing Office
            CY  - Washington, D.C.
            PY  - 1973
            UR  - https://history.state.gov/historicaldocuments/frus1948v02/d516
            M2  - Editorial note
            ER  -\u{20}
            """)
        #expect(records[6] == "TY  - CHAP\nTI  - Document 7\nT2  - frus2099v01\nUR  - https://history.state.gov/historicaldocuments/frus2099v01/d7\nER  - \n")
        #expect(!text.contains("KW  -") && !text.contains("N1  -"))
    }

    // MARK: The order

    /// A number the volume prints decides, and not the document's id: an appendix can be `appA` and print 331.
    @Test("A volume's documents go by the number they print, with a letter after its number, and pages without one last")
    func order() async throws {
        let printed = ["d2": "2", "d10": "10", "appA": "331", "d330": "330", "d710a": "710a", "d710": "710", "eta_d1": "ETA–1", "eta_d2": "ETA–2"]
        let documents = Array(printed.keys) + ["ch12", "ch4", "d710a-1"]
        let list = try Self.list(keys: documents.map { "frus1948v02/\($0)" })
        let file = try await list.file(.csv) { keys in
            Dictionary(keys.map { key in
                (key, CitationList.Document(header: "H", dateline: nil, printedNumber: printed[key.documentId], isEditorialNote: false, firstDay: nil, lastDay: nil))
            }, uniquingKeysWith: { first, _ in first })
        }
        let order = String(decoding: file, as: UTF8.self).split(separator: "\n").filter { $0.contains("history.state.gov") }
            .compactMap { $0.split(separator: "/").last.map(String.init) }
        #expect(order == ["d2", "d10", "d330", "appA", "d710", "d710a", "eta_d1", "eta_d2", "ch4", "ch12", "d710a-1"])
    }

    // MARK: The heading

    @Test("Where a corpus came from is said with a search's words in their place, and a saved search isn't named twice")
    func origin() throws {
        func from(_ description: String?, _ query: String?) throws -> String? {
            try Self.list(from: description, query: query).heading(missing: 0, inVolumes: 0).first { $0.hasPrefix("From: ") }
        }
        let cases: [(String?, String?, String?)] = [
            ("Search results", "Berlin airlift", "From: Search results for “Berlin airlift”"),
            ("Search results", "\"long telegram\"", "From: Search results for “long telegram”"),
            ("Search results — the highest-scoring 15,000 of 16,273 matches", "Berlin",
             "From: Search results for “Berlin” — the highest-scoring 15,000 of 16,273 matches"),
            ("Meaning search — the 100 closest matches", "Why did it work?", "From: Meaning search for “Why did it work?” — the 100 closest matches"),
            ("Search results for “berlin,” ranked by a question", "Why?", "From: Search results for “berlin,” ranked by a question for “Why?”"),
            ("The saved search “Berlin blockade” (year 1948)", "berlin blockade", "From: The saved search “Berlin blockade” (year 1948)"),
            ("The smart collection “Berlin”", "berlin", "From: The smart collection “Berlin”"),
            ("The tag “Containment”", nil, "From: The tag “Containment”"),
            ("Combined from 2 working corpora, each document once: “A” and “B”", nil, "From: Combined from 2 working corpora, each document once: “A” and “B”"),
            (nil, "berlin", "From: “berlin”"), (nil, nil, nil),
        ]
        for (description, query, line) in cases { #expect(try from(description, query) == line) }
    }

    @Test("One of each is said as one, and what isn't known isn't said")
    func singulars() throws {
        let one = try Self.list(name: "One", keys: ["frus1948v02/d9"], from: nil, query: nil, saved: false).heading(missing: 1, inVolumes: 1)
        #expect(one == [
            "Working corpus: One", "Documents: 1, in 1 volume",
            "Not indexed on this device: 1 of these documents. It is cited by volume and number, with no title or date.",
            "Made with FRUS Explorer 1.2 on December 31, 2026",
        ])
        #expect(try !Self.list().heading(missing: 0, inVolumes: 0).contains { $0.hasPrefix("Not indexed") })
        let many = try Self.list(keys: (1...1_204).map { "frus1948v02/d\($0)" }).heading(missing: 1_203, inVolumes: 1)
        #expect(many.contains("Documents: 1,204, in 1 volume"))
        #expect(many.contains("Not indexed on this device: 1,203 of these documents, in 1 volume. They are cited by volume and number, with no title or date."))
    }

    @Test("The CSV's citation is in the reader's style, with no marks for italics")
    func style() async throws {
        let chicago = try await Self.text(.csv, Self.list(keys: ["frus1948v02/d9", "frus1949v03/d45"], style: .chicago))
        #expect(!chicago.contains("*") && !chicago.contains("_"))
        #expect(chicago.contains("The Chargé in the “Soviet” Union (Kohler) to the Secretary of State, #12, Moscow, July 1, 1948, in Foreign Relations of the United States, 1948"))
        #expect(chicago.contains("\"Foreign Relations of the United States, 1949, vol. 3, Council of Foreign Ministers; Germany and Austria"), "one with no heading begins at the series")
    }

    // MARK: Reading the index

    @Test("A read that fails makes no file, and neither does one that was stopped")
    func aFailedRead() async throws {
        struct Unread: Error {}
        let list = try Self.list()
        for format in CitationList.Format.allCases {
            await #expect(throws: Unread.self) { _ = try await list.file(format) { _ in throw Unread() } }
        }
        let run = Task { try await list.file(.csv) { _ in [:] } }
        run.cancel()
        await #expect(throws: CancellationError.self) { _ = try await run.value }
    }

    @Test("The index gives each document's heading, dateline, number, days and whether it's a note, and nothing for one it doesn't have")
    func fromTheIndex() async throws {
        try await withAnalyticsTempDir { dir in
            let (_, search) = try await ScopeFixture.make(in: dir)
            let first = ScopeFixture.first, second = ScopeFixture.second
            let asked = [DocumentKey(first, "d1"), DocumentKey(first, "d4"), DocumentKey(first, "preface"), DocumentKey(second, "d1"), DocumentKey(second, "d99"),
                         DocumentKey("frus9999v01", "d1")]
            let given = try await search.pipeline.citedDocuments(asked)
            #expect(Set(given.keys) == Set(asked.prefix(4)))
            #expect(given[DocumentKey(first, "d1")]?.firstDay == "1945-12-01" && given[DocumentKey(first, "d1")]?.lastDay == "1945-12-01")
            #expect(given[DocumentKey(first, "d4")]?.firstDay == nil, "it has no date")
            #expect(given[DocumentKey(second, "d1")]?.header.contains("Memo") == true)
            let list = CitationList(of: WorkingCorpusSource(id: UUID(), name: "N", documentKeys: asked.map(\.compositeString), capturedAt: nil, sourceQuery: nil,
                                                            sourceDescription: nil, truncation: .complete),
                                    style: .historyAtState, volumes: [:], appVersion: "1.2", date: .now, locale: Self.english, timeZone: Self.utc)
            let file = try await list.file(.csv) { try await search.pipeline.citedDocuments($0) }
            #expect(String(decoding: file, as: UTF8.self).contains("Not indexed on this device: 2 of these documents, in 2 volumes."))
        }
    }

    // MARK: Names

    /// The log of exports keeps the kind's raw value, and a version of the app that doesn't know it shows it as it is.
    @Test("Each kind has its extension and its words, and its record reads as it is")
    func formats() {
        #expect(CitationList.Format.allCases.map(\.rawValue) == ["Citations (CSV)", "Citations (BibTeX)", "Citations (RIS)"])
        #expect(CitationList.Format.allCases.map(\.recordedName) == CitationList.Format.allCases.map(\.rawValue))
        #expect(CitationList.Format.allCases.map(\.fileExtension) == ["csv", "bib", "ris"])
        #expect(CitationList.Format.allCases.map(\.menuTitle) == ["CSV…", "BibTeX…", "RIS…"])
        #expect(CitationList.Format.allCases.map(\.purpose) == ["For a spreadsheet", "For LaTeX or a reference manager", "For Zotero or EndNote"])
    }

    /// The file's name is what Zotero calls its new collection.
    @Test("The file is named for the corpus, by the rule of a collection's")
    func fileNames() {
        func name(_ title: String) -> String { CollectionExportNaming.fileName(title: title, untitled: "Untitled Corpus", suffix: ".ris") }
        #expect(name("Berlin airlift") == "Berlin airlift.ris")
        #expect(name("Berlin: 1948/49 — “why?”") == "Berlin- 1948-49 — “why-”.ris")
        #expect(name("...") == "Untitled Corpus.ris" && name("") == "Untitled Corpus.ris")
        #expect(CollectionExportNaming.fileName(savedName: "...", suffix: ".ris") == "Untitled Collection.ris", "a collection's is as it was")
        #expect(ExportFileName.length(of: name(String(repeating: "é", count: 300))) <= ExportFileName.maxLength)
    }
}
