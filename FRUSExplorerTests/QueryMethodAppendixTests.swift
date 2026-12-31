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
@testable import FRUSExplorer

// MARK: - QueryMethodAppendixTests

/// The appendix's one non-negotiable property: **a floor never renders as a total.**
///
/// Everything else here supports that. A methods section whose counts cannot be trusted is worse
/// than no methods section, because it invites a reader to check an assertion against a number that
/// was never a measurement.
///
/// Version history:
///   1.0 — M-2 commit 3: initial implementation
///   1.1 — 2026-12-31 (row L195): the first bytes of its two files
@Suite("Query method appendix")
struct QueryMethodAppendixTests {

    /// A search that hit the ceiling: 7,500 loaded against a 7,500 limit, with no total recorded.
    private func cappedSearch(query: String = "petroleum") -> SearchHistoryEntry {
        SearchHistoryEntry(queryText: query, resultCount: 7_500, executedAt: Date(timeIntervalSince1970: 100),
                           loadedCount: 7_500, fetchLimit: 7_500, indexedVolumeCount: 552,
                           scopeSignature: SearchScopeSignature.signature(for: SearchParameters(keywords: query)))
    }

    /// A search whose true total was counted: 41 matches, all 41 loaded.
    private func countedSearch(query: String = "tanganyika") -> SearchHistoryEntry {
        SearchHistoryEntry(queryText: query, resultCount: 41, executedAt: Date(timeIntervalSince1970: 200),
                           loadedCount: 41, matchCount: 41, fetchLimit: 7_500, indexedVolumeCount: 552,
                           scopeSignature: SearchScopeSignature.signature(for: SearchParameters(keywords: query)))
    }

    /// A row written before M-2 — a headline number and nothing else.
    private func legacySearch(query: String = "ambassador") -> SearchHistoryEntry {
        SearchHistoryEntry(queryText: query, resultCount: 1_000, executedAt: Date(timeIntervalSince1970: 50))
    }

    private func appendix(_ searches: [SearchHistoryEntry],
                          corpusNames: [UUID: String] = [:],
                          projectName: String? = nil,
                          researchQuestion: String? = nil) -> QueryMethodAppendix {
        QueryMethodAppendix.make(searches: searches, corpusNames: corpusNames,
                                 projectName: projectName, researchQuestion: researchQuestion,
                                 generatedAt: Date(timeIntervalSince1970: 1_000))
    }

    // MARK: - Its two files

    /// Row L195 (the owner's answer 1038). The screen writes what this gives, under these names.
    @Test("The log's CSV begins with the mark that Excel needs, and its Markdown doesn't")
    @MainActor
    func theTwoFiles() throws {
        let log = appendix([countedSearch(query: "“chargé d’affaires”")])
        let files = ResearchDataExporter.appendixFiles(of: log)
        #expect(files.map(\.name) == ["frus-query-log.md", "frus-query-log.csv"])
        #expect(files.map(\.data) == [Data(log.markdown.utf8), Data([0xEF, 0xBB, 0xBF]) + Data(log.csv.utf8)])
        #expect(files.first?.data.first == UInt8(ascii: "#"))
        let screen = try String(contentsOf: URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/Export/ResearchDataExportView.swift"), encoding: .utf8)
        #expect(screen.contains("for file in ResearchDataExporter.appendixFiles(of: appendix) {"))
        #expect(!screen.contains("appendix.csv"), "the screen writes the log in a second way")
    }

    // MARK: - A floor is not a total

    @Test("A capped search renders as a floor, never as a bare number")
    func floorIsNotATotal() {
        let markdown = appendix([cappedSearch()]).markdown
        #expect(markdown.contains("at least \(7_500.formatted())"),
                "a ceiling-capped fetch is a lower bound and has to say so")
        // The anti-vacuity half: the bare number must not appear as the whole cell. A cell reading
        // "| 7,500 |" is the defect — the phrase above contains the digits, so asserting only on
        // the digits would pass either way.
        #expect(!markdown.contains("| \(7_500.formatted()) |"))
    }

    @Test("A counted search renders its match count, not what was loaded")
    func exactRendersTheMatch() {
        // 41 of 41: the two happen to agree here. The case that matters is where they do not —
        // a total of 12,884 fetched down to 7,500 must print 12,884.
        let wide = SearchHistoryEntry(queryText: "trade", resultCount: 12_884,
                                      loadedCount: 7_500, matchCount: 12_884, fetchLimit: 7_500)
        let markdown = appendix([wide]).markdown
        #expect(markdown.contains(12_884.formatted()))
        #expect(!markdown.contains("at least"), "a counted total is not a floor")
        #expect(!markdown.contains("| \(7_500.formatted()) |"),
                "the fetch size is not the answer and must not appear as one")
    }

    @Test("A complete fetch renders bare")
    func completeRendersBare() {
        let markdown = appendix([countedSearch()]).markdown
        #expect(markdown.contains("| 41 |"))
        #expect(!markdown.contains("at least"))
    }

    @Test("A pre-M-2 row is printed but marked")
    func legacyRowIsMarked() {
        let markdown = appendix([legacySearch()]).markdown
        #expect(markdown.contains("ambassador"), "dropping the row would silently shorten the log")
        #expect(markdown.contains("as reported"))
        #expect(markdown.contains("not recorded"), "it recorded no scope and must not be given one")
    }

    // MARK: - The CSV keeps the distinction a spreadsheet would erase

    @Test("count_basis discriminates, and a floor writes no match_count")
    func csvSeparatesFloorsFromTotals() {
        let csv = appendix([legacySearch(), cappedSearch(), countedSearch()]).csv
        let rows = csv.split(separator: "\n").filter { !$0.hasPrefix("#") }
        #expect(rows.count == 4, "header plus three rows, got \(rows.count)")

        let byBasis = Dictionary(uniqueKeysWithValues: ["unrecorded", "floor", "exact"].compactMap { basis in
            rows.first { $0.contains(",\(basis),") }.map { (basis, String($0)) }
        })
        #expect(byBasis.count == 3, "each row must carry a distinct basis token")

        // The floor row: loaded and limit, but the match column empty. A `7500` there is exactly
        // what a reader summing `match_count` would turn into a false total.
        let floor = byBasis["floor"] ?? ""
        #expect(floor.contains("floor,,7500,7500,"),
                "expected empty match_count between the basis and the loaded count: \(floor)")

        // The legacy row: only the reported number, and no denominator invented for it.
        let legacy = byBasis["unrecorded"] ?? ""
        #expect(legacy.contains("unrecorded,,,,1000,,"),
                "expected match/loaded/limit empty and reported=1000: \(legacy)")
    }

    @Test("Query text survives quotes, commas and pipes")
    func escaping() {
        let awkward = SearchHistoryEntry(queryText: #"oil, "gas" | coal"#, resultCount: 3,
                                         loadedCount: 3, matchCount: 3, fetchLimit: 1_000)
        let built = appendix([awkward])

        // CSV: one field, so the row still has the column count the header promises.
        let csv = built.csv
        let dataRow = csv.split(separator: "\n").first { !$0.hasPrefix("#") && !$0.hasPrefix("executed_at") }
        #expect(dataRow?.contains(#""oil, ""gas"" | coal""#) == true, "got: \(dataRow ?? "none")")

        // Markdown: the pipe is escaped, or it splits the row into extra cells.
        #expect(built.markdown.contains(#"oil, "gas" \| coal"#))
    }

    // MARK: - Caveats describe this log, not every possible log

    @Test("The floor caveat appears only when a floor row does")
    func floorCaveatIsConditional() {
        #expect(!appendix([countedSearch()]).markdown.contains("the limit on how many documents FRUS Explorer lists"))
        #expect(appendix([cappedSearch()]).markdown.contains("the limit on how many documents FRUS Explorer lists"))
    }

    @Test("The legacy caveat appears only when a legacy row does")
    func legacyCaveatIsConditional() {
        #expect(!appendix([countedSearch()]).markdown.contains("this app version"))
        // One legacy row, so the singular form — the plural spelling would read "1 searches".
        #expect(appendix([legacySearch()]).markdown.contains("One search was run in an earlier version of FRUS Explorer"))
    }

    @Test("The zero caveat appears only when a zero row does")
    func zeroCaveatIsConditional() {
        #expect(!appendix([countedSearch()]).markdown.contains("A zero is a finding"))
    }

    @Test("Zero-result searches are counted and named")
    func zerosAreCounted() {
        let nothing = SearchHistoryEntry(queryText: "chryselephantine", resultCount: 0,
                                         loadedCount: 0, matchCount: 0, fetchLimit: 7_500)
        let built = appendix([nothing, countedSearch()])
        #expect(built.zeroResultRowCount == 1)
        #expect(built.markdown.contains("One of these searches found nothing"))
        // Plural agreement is spelled out, not interpolated — "1 searches" in a methods section
        // undercuts the document's whole claim to care.
        #expect(!built.markdown.contains("1 of these searches"))
    }

    // MARK: - Ordering and header

    @Test("Rows run oldest first, with undated rows last")
    func ordering() {
        let undated = SearchHistoryEntry(queryText: "migrated", resultCount: 5)
        undated.executedAt = nil
        let rows = appendix([countedSearch(), undated, legacySearch()]).rows
        #expect(rows.map(\.queryText) == ["ambassador", "tanganyika", "migrated"])
    }

    @Test("The project heads the appendix in both formats")
    func projectHeader() {
        let built = appendix([countedSearch()], projectName: "Suez",
                             researchQuestion: "Who knew what, and when?")
        #expect(built.markdown.contains("Suez"))
        #expect(built.markdown.contains("Who knew what, and when?"))
        // The CSV carries it too — the two files travel separately and each must stand alone.
        #expect(built.csv.contains("#,\"Project: Suez\"\n"))
    }

    @Test("A working corpus is named in the scope cell")
    func corpusIsNamed() {
        let id = UUID()
        let inCorpus = SearchHistoryEntry(queryText: "minerals", resultCount: 12,
                                          loadedCount: 12, matchCount: 12, fetchLimit: 7_500,
                                          scopeSignature: SearchScopeSignature.signature(
                                            for: SearchParameters(keywords: "minerals")),
                                          appliedCorpusId: id)
        #expect(appendix([inCorpus], corpusNames: [id: "planning"]).markdown.contains("planning"))
        // A corpus deleted since the search: the row still prints, without inventing a name.
        #expect(!appendix([inCorpus]).markdown.contains("planning"))
    }
}

// MARK: - SearchScopeSignatureDecodingTests

/// The decoder `SearchScopeSignature`'s overview promised and M-2 commit 3 supplied.
///
/// Version history:
///   1.0 — M-2 commit 3: initial implementation
@Suite("Scope signature decoding")
struct SearchScopeSignatureDecodingTests {

    private func describe(_ parameters: SearchParameters) -> [String] {
        let signature = SearchScopeSignature.signature(for: parameters)
        guard let phrases = SearchScopeSignature.describe(signature) else {
            Issue.record("a signature this type wrote failed to decode: \(signature)")
            return []
        }
        return phrases
    }

    @Test("A default search states which fields it searched")
    func defaultScope() {
        let phrases = describe(SearchParameters(keywords: "oil"))
        #expect(phrases.contains { $0.contains("document text") })
        // Nothing was narrowed, so nothing else should be claimed.
        #expect(phrases.count == 1, "got \(phrases)")
    }

    @Test("A volume list is described by its size, not its digest")
    func volumeCount() {
        let scoped = SearchParameters(keywords: "oil", volumeIds: ["a", "b", "c"])
        #expect(describe(scoped).contains { $0.contains("3") && $0.contains("volume") })
        // The digest must not leak into prose — it is a comparison key, not a description.
        #expect(!describe(scoped).contains { $0.contains("/") })
    }

    /// The distinction the signature is careful to preserve has to survive the decoder too: `nil`
    /// is no constraint, `[]` is a scope that matches nothing.
    @Test("An empty document list is described; an absent one is not")
    func emptyIsNotNone() {
        let absent = describe(SearchParameters(keywords: "oil"))
        let empty = describe(SearchParameters(keywords: "oil", documentIds: []))
        #expect(!absent.contains { $0.contains("document") && $0.contains("selected") })
        #expect(empty.contains { $0.contains("no documents selected") })
    }

    @Test("Boolean mode, date range and document type are described")
    func narrowings() {
        var parameters = SearchParameters(keywords: "oil")
        parameters.booleanMode = .or
        parameters.dateRange = DateRange(earliest: "1949-01-01", latest: "1952-12-31")
        parameters.documentTypeFilter = .editorialNotesOnly
        let phrases = describe(parameters)
        #expect(phrases.contains { $0.contains("any term") })
        #expect(phrases.contains { $0.contains("January 1, 1949") }, "a day month first (row 1.1's copy pass)")
        #expect(phrases.contains { $0.contains("editorial") })
    }

    @Test("A string this type did not write does not decode")
    func refusesForeignInput() {
        #expect(SearchScopeSignature.describe("") == nil)
        #expect(SearchScopeSignature.describe("just some words") == nil)
        // Well-formed pairs but not a signature — no `mode`, so it must not be paraphrased.
        #expect(SearchScopeSignature.describe("colour=blue;size=3") == nil)
    }

    @Test("A search with fields switched off says so rather than staying silent")
    func noFields() {
        var parameters = SearchParameters(keywords: "oil")
        parameters.includeDocumentText = false
        parameters.includeSummaries = false
        parameters.includeNotes = false
        parameters.includeFrontMatter = false
        #expect(describe(parameters).contains { $0.contains("no fields searched") })
    }
}

// MARK: - CollectionMethodAppendixTests

/// The collection-export route: opt-in, narrowed to the project, and inert when off.
///
/// The risk this route carries and the Settings route does not: a collection export is an artifact
/// the researcher may publish, and the appendix contains the text of every search they ran.
///
/// Version history:
///   1.0 — M-2 commit 4: initial implementation
@Suite("Collection method appendix")
struct CollectionMethodAppendixTests {

    private let projectA = UUID()
    private let projectB = UUID()

    private func appendix() -> QueryMethodAppendix {
        QueryMethodAppendix.make(
            searches: [
                SearchHistoryEntry(queryText: "in-project", resultCount: 4, projectId: projectA,
                                   executedAt: Date(timeIntervalSince1970: 10),
                                   loadedCount: 4, matchCount: 4, fetchLimit: 7_500),
                SearchHistoryEntry(queryText: "other-project", resultCount: 9, projectId: projectB,
                                   executedAt: Date(timeIntervalSince1970: 20),
                                   loadedCount: 9, matchCount: 9, fetchLimit: 7_500),
                SearchHistoryEntry(queryText: "global-context", resultCount: 2,
                                   executedAt: Date(timeIntervalSince1970: 30),
                                   loadedCount: 2, matchCount: 2, fetchLimit: 7_500)
            ],
            corpusNames: [:], projectName: "Suez", researchQuestion: nil,
            generatedAt: Date(timeIntervalSince1970: 100))
    }

    @Test("Narrowing keeps only the export's project")
    func narrowsToProject() {
        let scoped = appendix().scoped(toProject: projectA)
        #expect(scoped.rows.map(\.queryText) == ["in-project"])
    }

    /// In global context there is no project whose method this would be stating. Falling back to
    /// the whole trail would put every search the researcher has ever run — across every project —
    /// into a document they are about to share.
    @Test("Global context narrows to nothing, never to everything")
    func globalContextYieldsNothing() {
        #expect(appendix().scoped(toProject: nil).rows.isEmpty)
    }

    @Test("The caveat counts describe the narrowed rows")
    func caveatsFollowTheNarrowing() {
        let capped = SearchHistoryEntry(queryText: "wide", resultCount: 7_500, projectId: projectB,
                                        loadedCount: 7_500, fetchLimit: 7_500)
        let built = QueryMethodAppendix.make(searches: [capped], corpusNames: [:],
                                             projectName: nil, researchQuestion: nil,
                                             generatedAt: Date(timeIntervalSince1970: 100))
        #expect(built.floorRowCount == 1)
        // Narrowed away, so the appendix must not still claim a floor it is not showing.
        #expect(built.scoped(toProject: projectA).floorRowCount == 0)
    }

    // MARK: - The gate

    @Test("Off means no lines at all")
    func disabledEmitsNothing() {
        let scoped = appendix().scoped(toProject: projectA)
        #expect(CollectionExportMetadata.methodAppendix(enabled: false, appendix: scoped).isEmpty)
        #expect(!CollectionExportMetadata.methodAppendix(enabled: true, appendix: scoped).isEmpty)
    }

    /// A heading and four caveats about zero searches is a methods section describing a method
    /// nobody used. Better to emit nothing than a section that says nothing.
    @Test("On with no rows also means no lines")
    func enabledButEmptyEmitsNothing() {
        let empty = appendix().scoped(toProject: UUID())
        #expect(CollectionExportMetadata.methodAppendix(enabled: true, appendix: empty).isEmpty)
        #expect(CollectionExportMetadata.methodAppendix(enabled: true, appendix: nil).isEmpty)
    }

    // MARK: - What the renderers receive

    @Test("Each line carries the query, how to read its count, and the scope")
    func lineShape() throws {
        let capped = SearchHistoryEntry(queryText: "petroleum", resultCount: 7_500,
                                        projectId: projectA, executedAt: Date(timeIntervalSince1970: 10),
                                        loadedCount: 7_500, fetchLimit: 7_500, indexedVolumeCount: 552,
                                        scopeSignature: SearchScopeSignature.signature(
                                            for: SearchParameters(keywords: "petroleum")))
        let lines = QueryMethodAppendix.make(searches: [capped], corpusNames: [:],
                                             projectName: nil, researchQuestion: nil,
                                             generatedAt: Date(timeIntervalSince1970: 100))
            .scoped(toProject: projectA).plainTextLines
        let searchLine = try #require(lines.last)
        #expect(searchLine.contains("petroleum"))
        #expect(searchLine.contains("at least \(7_500.formatted())"),
                "the floor rule holds in the collection route too: \(searchLine)")
        #expect(searchLine.contains("552"), "the denominator travels with the count")
        #expect(searchLine.contains("document text"))
    }
}

// MARK: - MethodAppendixRenderingTests

/// The three collection renderers actually emit the lines they are handed.
///
/// HTML is rendered for real — `pageHTML` is pure. PDF and DOCX draw into a graphics context and a
/// zip archive, so those two are source audits: the alternative is a feature that is wired
/// everywhere except the place it is read, which is the exact shape of the bug #606 shipped. The
/// PDF's page is also read back, for the order its lines are drawn in, by
/// `CollectionPagePDFTests.queryLogReadsDown` (L107).
///
/// Version history:
///   1.0 — M-2 commit 4: initial implementation
///   1.1 — #1463: the preview-and-export agreement is checked against the one builder both call,
///          `CollectionExportMetadata.forExport`, rather than against a copy in each view
///   1.2 — L107: names the PDF's read-back test
@Suite("Method appendix rendering")
struct MethodAppendixRenderingTests {

    private func metadata(lines: [String]) -> CollectionExportMetadata {
        CollectionExportMetadata(name: "Suez", note: nil, methodAppendixLines: lines)
    }

    private static func source(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
        let text = try String(contentsOf: root.appending(path: path), encoding: .utf8)
        #expect(text.count > 1_000, "\(path) is implausibly small — did it move?")
        return text
    }

    @Test("HTML emits a section, with the heading as a heading")
    func htmlRenders() {
        let html = CollectionItemHTMLRenderer().pageHTML(
            metadata: metadata(lines: ["Method appendix: the search log", "", "“oil” · 4 results"]),
            items: [])
        #expect(html.contains("<section class=\"method-appendix\">"))
        #expect(html.contains("<h2>Method appendix: the search log</h2>"))
        #expect(html.contains("<p>“oil” · 4 results</p>"))
        // The stylesheet has to come with it, or the section renders unstyled.
        #expect(html.contains("section.method-appendix {"))
    }

    /// The other half of the contract: a collection that never opts in must export the same bytes
    /// it did before M-2 — including the stylesheet, which is gated separately.
    @Test("An empty appendix changes nothing about the page")
    func htmlUnchangedWhenEmpty() {
        let with = CollectionItemHTMLRenderer().pageHTML(metadata: metadata(lines: []), items: [])
        let without = CollectionItemHTMLRenderer().pageHTML(
            metadata: CollectionExportMetadata(name: "Suez", note: nil), items: [])
        #expect(with == without)
        #expect(!with.contains("method-appendix"))
    }

    @Test("A blank spacer line is skipped rather than emitted as an empty paragraph")
    func htmlSkipsBlanks() {
        let html = CollectionItemHTMLRenderer().pageHTML(
            metadata: metadata(lines: ["Heading", "", "line"]), items: [])
        #expect(!html.contains("<p></p>"))
    }

    @Test("PDF and DOCX read the lines too")
    func otherRenderersReadTheLines() throws {
        let pdf = try Self.source("FRUSExplorer/Collections/PDFCollectionExporter.swift")
        #expect(pdf.contains("collection.methodAppendixLines"),
                "the PDF exporter never read the field")
        let docx = try Self.source("FRUSCoreKit/Collections/DocxCollectionExporter.swift")
        #expect(docx.contains("collection.methodAppendixLines"),
                "the DOCX exporter never read the field")
    }

    /// Both surfaces that build metadata must agree, or the researcher approves a preview that is
    /// not what ships. Since #1463 they agree by construction: the export sheet and the preview
    /// both call `CollectionExportMetadata.forExport`, which computes the lines and passes them,
    /// and neither computes lines of its own. Comment lines are dropped before looking, so a doc
    /// comment naming the builder cannot stand in for a call to it.
    @Test("The preview and the export build the appendix the same way")
    func previewAndExportAgree() throws {
        let sheetPath = "FRUSExplorer/Collections/CollectionExportSheet.swift"
        let sheet = Self.code(try Self.source(sheetPath))
        let builder = try #require(Self.braceBody(after: "static func forExport(", in: sheet),
                                   "\(sheetPath) no longer declares CollectionExportMetadata.forExport")
        #expect(builder.contains("ResearchDataExporter.collectionMethodAppendixLines"),
                "the builder does not compute the lines")
        #expect(builder.contains("methodAppendixLines: appendixLines"),
                "the builder computed the lines and did not pass them")
        for path in [sheetPath, "FRUSExplorer/Collections/CollectionPreviewView.swift"] {
            var text = Self.code(try Self.source(path))
            #expect(text.components(separatedBy: "CollectionExportMetadata.forExport(").count - 1 >= 1,
                    "\(path) does not build its metadata through CollectionExportMetadata.forExport")
            if path == sheetPath { text = text.replacingOccurrences(of: builder, with: "") }
            #expect(!text.contains("collectionMethodAppendixLines"),
                    "\(path) computes the lines itself, outside the builder, and could silently disagree")
        }
    }

    /// `source` without its comment lines — every line whose first non-space characters are `//`.
    private static func code(_ source: String) -> String {
        source.split(separator: "\n", omittingEmptySubsequences: false)
            .filter { !$0.trimmingCharacters(in: .whitespaces).hasPrefix("//") }
            .joined(separator: "\n")
    }

    /// The text between the braces that open after `marker` in `source` and the one that balances
    /// them, or `nil` when `marker` is absent.
    private static func braceBody(after marker: String, in source: String) -> String? {
        guard let hit = source.range(of: marker),
              let open = source.range(of: "{", range: hit.upperBound..<source.endIndex) else { return nil }
        var depth = 0
        var index = open.lowerBound
        while index < source.endIndex {
            switch source[index] {
            case "{": depth += 1
            case "}":
                depth -= 1
                if depth == 0 { return String(source[open.upperBound..<index]) }
            default: break
            }
            index = source.index(after: index)
        }
        return nil
    }

    /// A `.frusco` file that loses the flag would silently turn the appendix off on re-import.
    ///
    /// Since FRUS Explorer Light's S18b the writer and the importer work on a collection's values in
    /// FRUSCoreKit (`NativeCollectionFormat.swift` there), where the flag is a `Bool?`, and the app's half
    /// (`NativeCollectionFormat+App.swift`) inserts what the importer read.
    @Test("The native format round-trips the flag")
    func nativeFormatRoundTrips() throws {
        let native = try Self.source("FRUSCoreKit/Collections/NativeCollectionFormat.swift")
        #expect(native.contains("includeMethodAppendix: collection.includeMethodAppendix == true ? true : nil"))
        #expect(native.contains("includeMethodAppendix: file.includeMethodAppendix ?? false"))
        // v2-only, like its two siblings — a v1 reader must not see a field it cannot represent.
        #expect(native.contains("|| collection.includeMethodAppendix == true"))
        let app = try Self.source("FRUSExplorer/Collections/NativeCollectionFormat+App.swift")
        #expect(app.contains("collection.includeMethodAppendix = values.includeMethodAppendix ?? collection.includeMethodAppendix"))
    }
}
