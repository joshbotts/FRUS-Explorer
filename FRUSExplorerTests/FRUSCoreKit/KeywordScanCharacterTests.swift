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
// The package builds FTS5Store as a module of its own; Xcode compiles it into the app.
#if canImport(FTS5Store)
import FTS5Store
#endif

/// How the keyword scan reads a body's characters: a letter or a digit, which opens or goes on with a word; an
/// apostrophe or a hyphen, which goes on with one; anything else, which ends it.
///
/// The scan reads one ASCII character from a table, and any other character as `Character` reads it,
/// which is what it did for every character before the table. The characters here are the ones a table
/// keyed on a character's first byte would misread: those of several scalars that open with an ASCII
/// one, an apostrophe or a letter followed by a combining mark, and a letter outside ASCII that
/// lowercases into it. `SearchSnippetCostTests` holds the scan to the naive one over bodies whose
/// characters are each one scalar, so it reaches none of them. Each expectation here is what the scan
/// before the table made, but that an accent is taken off before a word is stemmed (row L172).
///
/// Version history:
///   1.0 — the scan's ASCII fast path (plan of record §5, found in L2)
///   1.1 — row L172: *résumé* is found by *resume*'s stem, as the index finds it; and the file gains
///          `KeywordRowMatchTests`
@Suite("The keyword scan's characters")
struct KeywordScanCharacterTests {

    @Test("An apostrophe or a hyphen with a combining mark ends a word, where a bare one goes on with it")
    func aMarkedApostropheOrHyphenEndsTheWord() {
        // U+0301 joins the mark before it into one character, which is neither an apostrophe nor a hyphen.
        #expect(SearchService.makeContextSnippet(body: "Re aid'\u{301}s to Bonn", stemmedTerms: ["aid"])
                == "Re <b>aid</b>'\u{301}s to Bonn")
        #expect(SearchService.makeContextSnippet(body: "Re aid-\u{301}s to Bonn", stemmedTerms: ["aid"])
                == "Re <b>aid</b>-\u{301}s to Bonn")
        // A bare one is part of the word, which is stemmed without it.
        #expect(SearchService.makeContextSnippet(body: "Re aid's to Bonn", stemmedTerms: ["aid"])
                == "Re <b>aid's</b> to Bonn")
    }

    @Test("An ASCII letter with a combining mark is one letter of its word")
    func aMarkedLetterIsALetter() {
        // "résumé" decomposed: each *e* and its accent are one character, which opens with an ASCII scalar. The
        // index holds it without its accents, by the stem *resume* has.
        #expect(SearchService.makeContextSnippet(body: "the re\u{301}sume\u{301} of the talks",
                                                 stemmedTerms: [PorterStemmer.stem("resume")])
                == "the <b>re\u{301}sume\u{301}</b> of the talks")
    }

    @Test("A word that opens with a letter outside ASCII is gated on that letter lowercased")
    func aLetterOutsideASCIIOpensAWord() {
        // The Kelvin sign, U+212A, lowercases to an ASCII k.
        #expect(SearchService.makeContextSnippet(body: "at 300 \u{212A}elvin", stemmedTerms: ["kelvin"])
                == "at 300 <b>\u{212A}elvin</b>")
    }
}

/// A keyword row shows the passage its search matched, wherever in the document's prose the index found it (row L172, the
/// owner's answer 739, Issue 13).
///
/// Each case is a search the index answers and the scan could not place, because it read the prose, or the query, by other
/// words than the index's. The row then drew its heading and dateline a second time, or its opening prose, with no word marked,
/// and gave a reader no reason for being listed. Asked through the search a reader runs, over an index of these texts, so
/// that each case is a match the index makes.
@Suite("A keyword row shows its match")
struct KeywordRowMatchTests {

    /// A search as typed, the prose of the document it should show, and the row's snippet.
    private static let cases: [(typed: String, prose: String, snippet: String)] = [
        // A part of a hyphenated word, which the index splits: the part is marked.
        ("Soviet", "Reports of the Sino-Soviet dispute reached Bonn.",
         "Reports of the Sino-<b>Soviet</b> dispute reached Bonn."),
        ("communists", "An anti-Communist league met in Taipei.", "An anti-<b>Communist</b> league met in Taipei."),
        // The word by itself where the prose has it, though a hyphenated one comes first: what the row marked before.
        ("blockade", "A counter-blockade, or a blockade.", "A counter-blockade, or a <b>blockade</b>."),
        // A word marked `=`: the word as spelled, past one that only shares its stem.
        ("=Soviet", "The Soviets replied, and a Soviet envoy left.", "The Soviets replied, and a <b>Soviet</b> envoy left."),
        ("=embargo", "One embargo followed two embargoes.", "One <b>embargo</b> followed two embargoes."),
        // A mark that applies to no result, since the other word may stand alone: a word like any other.
        ("=blockade OR xylograph", "Two blockades had failed.", "Two <b>blockades</b> had failed."),
        // The opening of a word.
        ("Khrush*", "Talks with Khrushchev went on.", "Talks with <b>Khrushchev</b> went on."),
        // The opening of a hyphenated word: its first part whole, and its last by its opening.
        ("anti-Amer*", "An anti-American crowd had formed.", "An <b>anti-American</b> crowd had formed."),
        // A number, alone and in a hyphenated word.
        ("1947", "The pact of 1947 lapsed.", "The pact of <b>1947</b> lapsed."),
        ("1956", "A post-1956 review was made.", "A post-<b>1956</b> review was made."),
        // An accent the page prints and the reader left out, and the other way about.
        ("detente", "Some spoke of détente.", "Some spoke of <b>détente</b>."),
        ("précis", "The precis was short.", "The <b>precis</b> was short."),
        // A word the index splits, typed whole: its parts side by side, whatever marks stand between them.
        ("Franco-German", "The Franco-German treaty held.", "The <b>Franco-German</b> treaty held."),
        ("Anglo-Iranian", "The Anglo–Iranian company left.", "The <b>Anglo–Iranian</b> company left."),
        ("U.N.R.R.A.", "Relief came from U.N.R.R.A. in May.", "Relief came from <b>U.N.R.R.A</b>. in May."),
        ("10,000", "Some 10,000 tons arrived.", "Some <b>10,000</b> tons arrived."),
        ("Adenauer's", "They read Adenauer’s note.", "They read <b>Adenauer’s</b> note."),
    ]

    @Test("Each shape of match the index makes is marked in its row")
    func everyShapeIsMarked() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSKeywordRowMatch-\(UUID().uuidString)", isDirectory: true)
        let volumes = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        var xml = "<?xml version=\"1.0\"?>\n<TEI><text><body>\n"
        for (index, shape) in Self.cases.enumerated() {
            xml += "<div type=\"document\" xml:id=\"d\(index + 1)\"><head>\(index + 1). Item</head>"
                + "<p>\(shape.prose)</p></div>\n"
        }
        xml += "</body></text></TEI>"
        try Data(xml.utf8).write(to: volumes.appendingPathComponent("vol1.xml"))
        let dbURL = dir.appendingPathComponent("t.sqlite")
        let fts5 = try FTS5Store(databaseURL: dbURL)
        let pipeline = try IndexingPipeline(fts5Store: fts5, databaseURL: dbURL, volumesDirectory: volumes,
                                            concurrencyLimit: 1)
        try await pipeline.indexVolume("vol1")
        let service = SearchService(fts5Store: fts5, pipeline: pipeline)

        for (index, shape) in Self.cases.enumerated() {
            let results = try await service.search(parameters: SearchParameters(keywords: shape.typed), limit: 50)
            let row = try #require(results.first { $0.documentId == "d\(index + 1)" },
                                   "the index finds no \(shape.typed) in “\(shape.prose)”")
            #expect(row.snippet == shape.snippet, "for \(shape.typed)")
        }
    }
}
