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
// The package builds FTS5Store as a module of its own; Xcode compiles it into the app.
#if canImport(FTS5Store)
import FTS5Store
#endif

/// A phrase in any quotation marks, and a `NEAR`, mark in a row and line up in the concordance the places the search found (Q-1,
/// #1298, row L185).
///
/// Until row L185 the words to mark were taken from the typed text by a cleanup of its own, which knew the operators, the
/// quotation marks and `NEAR(…)` apart from the parser. So this suite had to hold that cleanup to each spelling: a paren or a comma
/// inside a phrase, a double prime, a distance. The words come from the search's own parse now (`KeywordAnchorsTests`), whose
/// suites hold it to all of those, and what's left here is what a reader sees.
///
/// Version history:
///   1.0 — Q-1: initial implementation
///   1.1 — #1298: typographic double quotation marks (`“ ”`, `„ “`, `« »`, fullwidth) hide a paren and a comma from
///          the scaffolding rewrite as U+0022 does, and a typographic phrase highlights and concords the words its
///          straight spelling does; a double prime and the single marks stay ordinary characters
///   1.2 — #1298 follow-up: the typographic concordance test takes its anchor oracle only from queries that negate
///          nothing
///   1.3 — 2026-12-28 (row L185): the rewrite and its tests are gone; a phrase has one line, a phrase left out none, and `NEAR`'s
///          words the places where they stand near one another
@Suite("NEAR and the snippet highlighter")
struct SearchNearHighlightTests {

    /// An index holding the phrases the typographic cases search for, and a service over it.
    private func makeService() async throws -> (dir: URL, service: SearchService) {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSQuoteHighlight-\(UUID().uuidString)", isDirectory: true)
        let volumes = dir.appendingPathComponent("volumes", isDirectory: true)
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        let xml = """
        <?xml version="1.0"?>
        <TEI><text><body>
        <div type="document" xml:id="d1">
          <head>1. Memorandum</head>
          <p>The cold war began in earnest, and war and peace were debated at length.</p>
        </div>
        <div type="document" xml:id="d2">
          <head>2. Telegram</head>
          <p>The blockade and quarantine held while a naval patrol followed.</p>
        </div>
        <div type="document" xml:id="d3">
          <head>3. Report</head>
          <p>The military guarantee finally extended to europe was debated.</p>
        </div>
        </body></text></TEI>
        """
        try Data(xml.utf8).write(to: volumes.appendingPathComponent("vol1.xml"))
        let databaseURL = dir.appendingPathComponent("test.sqlite")
        let fts5 = try FTS5Store(databaseURL: databaseURL)
        let pipeline = try IndexingPipeline(
            fts5Store: fts5, databaseURL: databaseURL, volumesDirectory: volumes, concurrencyLimit: 1)
        try await pipeline.indexVolume("vol1")
        return (dir, SearchService(fts5Store: fts5, pipeline: pipeline))
    }

    @Test("A typographic phrase highlights and concords what its straight spelling does")
    func typographicPhraseAnchorsLikeStraight() async throws {
        let (dir, service) = try await makeService()
        defer { try? FileManager.default.removeItem(at: dir) }

        // Each straight query, a typographic respelling, and what the concordance lines up for both.
        let cases: [(straight: String, typographic: String, lines: [String])] = [
            ("\"cold war\"", "\u{201C}cold war\u{201D}", ["cold war"]),
            ("\"war and peace\"", "\u{00AB}war and peace\u{00BB}", ["war and peace"]),
            // The phrase left out is marked nowhere: the second word of it was, until row L185.
            ("blockade -\"naval quarantine\"", "blockade -\u{201E}naval quarantine\u{201C}", ["blockade"]),
            ("NEAR(\"military guarantee\" europe, 5)", "NEAR(\u{FF02}military guarantee\u{FF02} europe, 5)",
             ["military guarantee", "europe"]),
        ]
        for c in cases {
            let straightParameters = SearchParameters(keywords: c.straight)
            let typographicParameters = SearchParameters(keywords: c.typographic)
            let straightResults = try await service.search(parameters: straightParameters)
            let typographicResults = try await service.search(parameters: typographicParameters)
            #expect(straightResults.count == 1, "\(c.straight)")
            #expect(straightResults.allSatisfy { $0.snippet.contains("<b>\(c.lines[0])</b>") }, "\(c.straight)")
            #expect(typographicResults.map(\.documentId) == straightResults.map(\.documentId), "\(c.typographic)")
            #expect(typographicResults.map(\.snippet) == straightResults.map(\.snippet), "\(c.typographic)")

            let straightLines = try await service.concordance(for: straightResults, parameters: straightParameters)
            let typographicLines = try await service.concordance(for: straightResults, parameters: typographicParameters)
            #expect(straightLines.lines.map(\.match) == c.lines, "\(c.straight)")
            #expect(typographicLines.lines == straightLines.lines, "\(c.typographic)")
        }
    }
}
