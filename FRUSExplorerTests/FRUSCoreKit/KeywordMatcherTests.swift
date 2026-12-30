// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
// The system's SQLite on Apple platforms; on Linux the web edition supplies the same API as CSQLite.
#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif
import Testing
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif
// The package builds FTS5Store and WordCloudKit as modules of their own; Xcode compiles them into the app.
#if canImport(FTS5Store)
import FTS5Store
#endif
#if canImport(WordCloudKit)
import WordCloudKit
#endif

// The one matcher behind a result's passage, the concordance and Collocates (row L185): what a search looks for, where it
// stands in a text, and that the three pages show the same places, which are the ones the index counts.
//
// Version history:
//   1.0 — 2026-12-28 (row L185): initial implementation

// MARK: - KeywordAnchorsTests

/// What a search looks for, read from the parse it runs.
@Suite("What a search looks for in a text (row L185)")
struct KeywordAnchorsTests {

    private static func anchors(_ keywords: String) -> [KeywordAnchor] {
        SearchService.keywordAnchors(from: SearchParameters(keywords: keywords))
    }

    @Test("A phrase is one thing, whatever marks quote it, with its small words in it")
    func aPhraseIsOne() {
        for phrase in ["\"missile crisis\"", "“missile crisis”", "«missile crisis»", "„missile crisis“"] {
            #expect(Self.anchors(phrase) == [.sequence(["missil", "crisi"])], "\(phrase)")
        }
        #expect(Self.anchors("\"Secretary of State\"") == [.sequence(["secretari", "of", "state"])])
        // *And* is a word inside a phrase, and no operator.
        #expect(Self.anchors("\"war and peace\"") == [.sequence(["war", "and", "peac"])])
        #expect(Self.anchors("cuba \"missile crisis\"") == [.stem("cuba"), .sequence(["missil", "crisi"])])
        // One word in quotation marks is a word, and a `*` inside them is ignored, as the search ignores it.
        #expect(Self.anchors("\"crisis\"") == [.stem("crisi")])
        #expect(Self.anchors("\"the Soviet un* now\"") == [.sequence(["the", "soviet", "un", "now"])])
        #expect(SearchService.keywordAnchors(from: SearchParameters(keywords: "cuba", phrase: "missile crisis"))
                == [.stem("cuba"), .sequence(["missil", "crisi"])])
    }

    @Test("Words near one another are one thing, by the distance the search uses")
    func wordsNearOneAnother() {
        #expect(Self.anchors("NEAR(military europe, 5)") == [.near([.stem("militari"), .stem("europ")], within: 5)])
        // FTS5's own ten where none is typed, and the older spelling.
        #expect(Self.anchors("near(military europe)") == [.near([.stem("militari"), .stem("europ")], within: 10)])
        #expect(Self.anchors("NEAR/20(military europe)") == [.near([.stem("militari"), .stem("europ")], within: 20)])
        #expect(Self.anchors("NEAR(\"military guarantee\" europ* 1948, 30)")
                == [.near([.sequence(["militari", "guarante"]), .prefix("europ"), .stem("1948")], within: 30)])
        // Of one term it asks nothing more, and a distance past any text is still a distance.
        #expect(Self.anchors("NEAR(\"missile crisis\", 5)") == [.sequence(["missil", "crisi"])])
        #expect(Self.anchors("NEAR(a b, 99999999999999999999)") == [.near([.stem("a"), .stem("b")], within: 214_748_363)])
        // An `=` inside one is ignored, as the search ignores it.
        #expect(Self.anchors("NEAR(=military europe, 5)") == [.near([.stem("militari"), .stem("europ")], within: 5)])
    }

    /// Until row L185 the terms were taken from the typed text by its spaces, so the second word of a phrase left out, and
    /// every word but the first of a group left out, were marked as though they'd been asked for.
    @Test("What the search leaves out is nothing it looks for")
    func whatIsLeftOut() {
        #expect(Self.anchors("blockade -\"naval quarantine\"") == [.stem("blockad")])
        #expect(Self.anchors("blockade NOT \"naval quarantine\"") == [.stem("blockad")])
        #expect(Self.anchors("cold -(korea OR vietnam)") == [.stem("cold")])
        #expect(Self.anchors("aid NOT NEAR(military europe, 5)") == [.stem("aid")])
        // A minus sign before one already left out brings it back.
        #expect(Self.anchors("NOT (cold OR -korea)") == [.stem("korea")])
        #expect(Self.anchors("NOT (war OR -=cold)") == [.literal("cold")])
        // What runs nothing looks for nothing: only exclusions, or no words.
        for keywords in ["-korea", "NOT korea", "—", "", "cold NEAR(a OR b, 5)"] {
            #expect(Self.anchors(keywords).isEmpty, "\(keywords)")
        }
        #expect(SearchService.keywordAnchors(from: SearchParameters(personRef: "p_1")).isEmpty)
    }

    @Test("The words Collocates leaves out of its ranking are the search's own, a phrase's among them, and none it leaves out")
    func searchedWords() {
        func words(_ keywords: String) -> [String] {
            SearchService.searchedWords(from: SearchParameters(keywords: keywords))
        }
        #expect(words("\"Missile Crisis\" Cuba -blockade") == ["missile", "crisis", "cuba"])
        #expect(words("NEAR(\"military guarantee\" Europe, 30)") == ["military", "guarantee", "europe"])
        #expect(words("=Containment negoti*") == ["containment", "negoti"])
    }
}

// MARK: - The matches a page counts

private extension KeywordMatcher {
    /// The matches in `text` as the concordance and Collocates count them, none inside another.
    func matches(in text: UnsafeBufferPointer<UInt8>, heading: Range<Int>? = nil) -> [Match] {
        Self.outermost(of: read(text, heading: heading).matches)
    }
}

// MARK: - KeywordMatcherTests

/// Where what a search looks for stands in a text.
@Suite("The keyword matcher finds what the index counts (row L185)")
struct KeywordMatcherTests {

    /// `text` with ⟦ and ⟧ round each match of the search `keywords`.
    private static func marked(_ keywords: String, in text: String, heading: Range<Int>? = nil) -> String {
        let matcher = KeywordMatcher(SearchService.keywordAnchors(from: SearchParameters(keywords: keywords)))
        var copy = text
        return copy.withUTF8 { bytes in
            marks(matcher.matches(in: bytes, heading: heading).map(\.bytes), in: bytes)
        }
    }

    /// `text` with ⟦ and ⟧ round each of `places`, two that overlap or touch as one.
    fileprivate static func marks(_ places: [Range<Int>], in text: UnsafeBufferPointer<UInt8>) -> String {
        var merged: [Range<Int>] = []
        for place in places {
            if let last = merged.last, place.lowerBound < last.upperBound {
                merged[merged.count - 1] = last.lowerBound..<max(last.upperBound, place.upperBound)
            } else {
                merged.append(place)
            }
        }
        var out = "", from = 0
        for place in merged {
            out += String(decoding: text[from..<place.lowerBound], as: UTF8.self)
            out += "⟦" + String(decoding: text[place], as: UTF8.self) + "⟧"
            from = place.upperBound
        }
        return out + String(decoding: text[from...], as: UTF8.self)
    }

    @Test("Each kind of search finds its words, and nothing that isn't them", arguments: [
        // A phrase, whole, whatever stands between its words, and none of them apart from it.
        ("\"missile crisis\"", "The missile crisis was a crisis. One missile; crisis upon crisis.",
         "The ⟦missile crisis⟧ was a crisis. One ⟦missile; crisis⟧ upon crisis."),
        ("\"Secretary of State\"", "The Secretary of State, a Secretary of the State.",
         "The ⟦Secretary of State⟧, a Secretary of the State."),
        // A word marked `=`, and not its other forms.
        ("=containment", "Containment contains. A container; “containment.”", "⟦Containment⟧ contains. A container; “⟦containment⟧.”"),
        // An `=` that applies to no result: a word like any other.
        ("=cold OR war", "Colds in wartime wars.", "⟦Colds⟧ in wartime ⟦wars⟧."),
        // The opening of a word, and of one the index divides.
        ("negoti*", "They negotiated a negotiation, not a negation.", "They ⟦negotiated⟧ a ⟦negotiation⟧, not a negation."),
        ("anti-Amer*", "An anti-American, anti–Americans, an antiamerican.", "An ⟦anti-American⟧, ⟦anti–Americans⟧, an antiamerican."),
        // An accent the page prints and the reader left out, and the other way about, one of them in two characters.
        ("detente", "Détente, detente and de\u{301}tente.", "⟦Détente⟧, ⟦detente⟧ and ⟦de\u{301}tente⟧."),
        ("précis", "A precis.", "A ⟦precis⟧."),
        // A word the index divides, whatever divides it, and never its parts apart or run together.
        ("co-operate", "To co-operate, co operated, to cooperate; a co. to operate.",
         "To ⟦co-operate⟧, ⟦co operated⟧, to cooperate; a co. to operate."),
        ("U.S.S.R.", "The U.S.S.R. and the USSR, U. S. S. R.", "The ⟦U.S.S.R⟧. and the USSR, ⟦U. S. S. R⟧."),
        // A word inside a longer one that the index divides.
        ("Soviet", "Sino-Soviet, Sovietology, the Soviets’ view.", "Sino-⟦Soviet⟧, Sovietology, the ⟦Soviets⟧’ view."),
        // What's left out isn't marked.
        ("blockade -\"naval quarantine\"", "A blockade, a quarantine.", "A ⟦blockade⟧, a quarantine."),
        // A word inside a phrase that's also the search's own is the phrase's.
        ("\"cold war\" war", "The cold war, a hot war.", "The ⟦cold war⟧, a hot ⟦war⟧."),
        ("\"cold war\" \"the cold war\"", "In the cold war.", "In ⟦the cold war⟧."),
        // Words that once shared a stem with others by mistake.
        ("statement", "The State Department stated its statements.", "The State Department stated its ⟦statements⟧."),
        ("alliance", "The Allied powers, allies in an alliance.", "The Allied powers, allies in an ⟦alliance⟧."),
        ("document", "The documentation of a document.", "The ⟦documentation⟧ of a ⟦document⟧."),
        // Nothing to find, and nothing to find it in.
        ("zanzibar", "The missile crisis.", "The missile crisis."),
        ("crisis", "", ""),
    ])
    func eachKindOfSearch(keywords: String, text: String, marked: String) {
        #expect(Self.marked(keywords, in: text) == marked)
    }

    @Test("Two phrases that share a word are two matches, and one inside another is none")
    func overlappingPhrases() {
        func words(_ keywords: String, _ text: String) -> [Range<Int>] {
            var text = text
            let matcher = KeywordMatcher(SearchService.keywordAnchors(from: SearchParameters(keywords: keywords)))
            return text.withUTF8 { matcher.matches(in: $0).map(\.words) }
        }
        #expect(words("\"cold war\" \"war crimes\"", "no cold war crimes") == [1..<3, 2..<4])
        #expect(words("\"war war\"", "war war war") == [0..<2, 1..<3])
        #expect(words("\"cold war\" cold war", "cold war, war") == [0..<2, 2..<3])
    }

    // MARK: Near one another

    /// The index's own count of words: how many stand between the end of one and the start of the other.
    @Test("Words near one another are found where they stand so, and nowhere else", arguments: [
        ("NEAR(military europe, 2)", "Military aid to Europe. The military of a Europe. They gave their military aid to all of Europe.",
         "⟦Military⟧ aid to ⟦Europe⟧. The ⟦military⟧ of a ⟦Europe⟧. They gave their military aid to all of Europe."),
        // In either order, and each time it's near.
        ("NEAR(military europe, 1)", "Europe and military and military Europe", "⟦Europe⟧ and ⟦military⟧ and ⟦military⟧ ⟦Europe⟧"),
        // Of three, each needs both of the others.
        ("NEAR(aid military europe, 2)", "Military aid. Europe, aid, x x x military aid to Europe.",
         "⟦Military⟧ ⟦aid⟧. ⟦Europe⟧, ⟦aid⟧, x x x ⟦military⟧ ⟦aid⟧ to ⟦Europe⟧."),
        // A phrase and an opening among them.
        ("NEAR(\"military guarantee\" europ*, 3)", "A guarantee to Europe was no military one; the military guarantee for all Europeans.",
         "A guarantee to Europe was no military one; the ⟦military guarantee⟧ for all ⟦Europeans⟧."),
        // A word given twice is near itself, so each one is found, as the index finds it.
        ("NEAR(war war, 5)", "One war.", "One ⟦war⟧."),
        // One of the two is nowhere.
        ("NEAR(military europe, 5)", "Military aid.", "Military aid."),
    ])
    func nearOneAnother(keywords: String, text: String, marked: String) throws {
        #expect(Self.marked(keywords, in: text) == marked)
        // The words between are easily miscounted by hand, so what is written here is asked of the index too.
        let expression = try #require(SearchService.parsedQuery(for: SearchParameters(keywords: keywords)).expression)
        #expect(try Index([text]).marked(by: expression)[0] ?? text == marked)
    }

    // MARK: Against the index

    /// A small index of texts, and FTS5's own marks on them.
    private final class Index {
        private var database: OpaquePointer?

        init(_ texts: [String]) throws {
            try #require(sqlite3_open(":memory:", &database) == SQLITE_OK)
            try #require(sqlite3_exec(database, "CREATE VIRTUAL TABLE t USING fts5(body, tokenize = 'porter unicode61')",
                                      nil, nil, nil) == SQLITE_OK)
            var statement: OpaquePointer?
            try #require(sqlite3_prepare_v2(database, "INSERT INTO t(rowid, body) VALUES (?, ?)", -1, &statement, nil) == SQLITE_OK)
            defer { sqlite3_finalize(statement) }
            for (row, text) in texts.enumerated() {
                sqlite3_reset(statement)
                sqlite3_bind_int64(statement, 1, Int64(row))
                sqlite3_bind_text(statement, 2, text, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
                try #require(sqlite3_step(statement) == SQLITE_DONE)
            }
        }

        deinit { sqlite3_close(database) }

        /// Each text that `expression` matches, as FTS5 marks it: `highlight` puts its marks round the places the index itself
        /// counted for the match, those of a `NEAR` that stand near one another alone.
        func marked(by expression: String) throws -> [Int: String] {
            var statement: OpaquePointer?
            try #require(sqlite3_prepare_v2(database, "SELECT rowid, highlight(t, 0, '⟦', '⟧') FROM t WHERE t MATCH ?", -1,
                                            &statement, nil) == SQLITE_OK)
            defer { sqlite3_finalize(statement) }
            sqlite3_bind_text(statement, 1, expression, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
            var found: [Int: String] = [:]
            var code = sqlite3_step(statement)
            while code == SQLITE_ROW {
                found[Int(sqlite3_column_int64(statement, 0))] = String(cString: sqlite3_column_text(statement, 1))
                code = sqlite3_step(statement)
            }
            try #require(code == SQLITE_DONE, "\(String(cString: sqlite3_errmsg(database)))")
            return found
        }
    }

    /// Texts made of a few words over and over, so that every way two or three of them can stand comes up.
    private static let shuffled: [String] = {
        // A generator of its own, so that each run asks the same.
        var state: UInt64 = 185
        func next(_ below: Int) -> Int {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return Int((state >> 33) % UInt64(below))
        }
        let words = ["military", "Europe", "aid", "guarantees", "of", "European", "militarily", "x", "x", "x", "a", "détente", "co-operate"]
        let marks = [" ", " ", " ", " ", ", ", ". ", "—", "-", "’", " (", "; “"]
        return (0..<400).map { _ in
            (0..<(5 + next(30))).map { _ in words[next(words.count)] + marks[next(marks.count)] }.joined()
        }
    }()

    @Test("Over 400 shuffled texts, it marks what FTS5 marks, for phrases, openings and words near one another", arguments: [
        "military", "europ*", "detente", "co-operate", "\"military aid\"", "\"aid of military\"", "\"military military\"",
        "\"a a a\"", "militar*", "\"of\" aid", "\"military aid\" aid \"aid of\"", "co-op*", "\"x co-operate\"",
        "NEAR(military europe, 0)", "NEAR(military europe, 1)", "NEAR(military europe, 4)", "NEAR(aid aid, 0)",
        "NEAR(military europe aid, 1)", "NEAR(military europe aid, 3)", "NEAR(military europe aid of, 5)",
        "NEAR(\"military aid\" europe, 2)", "NEAR(\"military aid\" \"aid of\", 1)", "NEAR(militar* europ* detente, 6)",
        "NEAR(aid aid europe, 2)", "NEAR(co-operate aid, 3)", "NEAR(military europe, 1) aid", "NEAR/2(a x)",
        "\"military aid\" OR NEAR(europe detente, 1)",
    ])
    func agreesWithTheIndex(keywords: String) throws {
        let index = try Index(Self.shuffled)
        let expression = try #require(SearchService.parsedQuery(for: SearchParameters(keywords: keywords)).expression)
        let theirs = try index.marked(by: expression)
        #expect(!theirs.isEmpty, "the texts hold nothing of this search, so it tests nothing")
        for (row, text) in theirs {
            #expect(Self.marked(keywords, in: Self.shuffled[row]) == text, "in: \(Self.shuffled[row])")
        }
    }

    // MARK: Words

    @Test("A text's words are divided where the index divides them, and counted as it counts them")
    func wordsAreTheIndexs() {
        func words(_ text: String) -> [String] {
            var text = text
            return text.withUTF8 { bytes in IndexWords(bytes).map { $0.spelling(in: bytes) } }
        }
        #expect(words("The U.S.S.R.’s F-84s (No. 1,000½) — naïve café’s; x\u{301}y") // the last a letter with an accent of its own
                == ["the", "u", "s", "s", "r", "s", "f", "84s", "no", "1", "000½", "naive", "cafe", "s", "xy"])
        #expect(words("") == [] && words(" — “”") == [])
        #expect(words("Gomułka’s Straße") == ["gomułka", "s", "strasse"])
        // Places run on from one word to the next.
        var text = "one—two, three"
        #expect(text.withUTF8 { IndexWords($0).map(\.place) } == [0, 1, 2])
    }

    @Test("Bytes that are no character divide a word and stop nothing")
    func brokenBytes() {
        let bytes: [UInt8] = Array("aid ".utf8) + [0xE2, 0x80] + Array("aid".utf8) + [0xFF] + Array("aids".utf8) + [0xC3]
        let matcher = KeywordMatcher([.stem("aid")])
        #expect(bytes.withUnsafeBufferPointer { matcher.matches(in: $0).map(\.bytes) } == [0..<3, 6..<9, 10..<14])
    }
}

// MARK: - KeywordMatcherHeadingTests

/// A phrase stops at the ends of a document's heading in the text as it does in the search (#2321, row L170).
///
/// A document's stored text runs its source note, heading, dateline and prose together, so a plain look for a run of words
/// would find "long telegram" in a heading that ends *to Minister Long* with *[Telegram]* printed after it, where the search
/// finds none. The documents are `PhraseAcrossHeadingTests`', which are the series' own.
@Suite("The keyword matcher keeps a phrase on one side of the heading (row L185)")
struct KeywordMatcherHeadingTests {

    @Test("Over every document of the volume, a phrase stands in the text exactly where the search finds the document", arguments: [
        "\"long telegram\"", "\"long telegrams\"", "\"minister long\"", "\"817.812/237a\"", "\"telegram the ambassador\"",
        "\"state secret\"", "\"the printer protocol whereas\"", "\"to the printer\"", "\"lot 53 memorandum washington\"",
        "\"memorandum washington\"", "long-telegram", "long-tele*", "\"of the\"", "\"state copy\"", "\"cowen had returned\"",
        "NEAR(\"long telegram\" salvador, 20)", "NEAR(long telegram, 5)", "\"secretary of state\"",
    ])
    func thePhraseStandsWhereTheSearchFindsIt(keywords: String) async throws {
        let fixture = try await PhraseAcrossHeadingTests.makeFixture()
        defer { fixture.remove() }
        let parameters = SearchParameters(keywords: keywords)
        let found = Set(try await fixture.service.matchKeys(parameters: parameters))
        // Every document of the volume, by a word each of them holds or doesn't.
        let ids = PhraseAcrossHeadingTests.documents.map(\.id)
        let bodies = try await fixture.pipeline.documentBodyTextsByKey(forKeys: ids.map {
            WordCloudDocumentKey(volumeId: PhraseAcrossHeadingTests.volume, documentId: $0)
        })
        let rows = try await fixture.service.semanticResultRows(forKeys: ids.map { (PhraseAcrossHeadingTests.volume, $0) })
        let matcher = KeywordMatcher(SearchService.keywordAnchors(from: parameters))
        #expect(rows.count == ids.count && bodies.count == ids.count)
        for (key, row) in rows {
            var body = try #require(bodies[key])
            let matches = body.withUTF8 { text in
                matcher.matches(in: text, heading: PhraseAcrossHeading.headingWords(
                    in: text, header: row.header, sourceNote: row.sourceNote, dateline: row.dateline))
            }
            #expect(!matches.isEmpty == found.contains(key), "\(key): \(matches) in “\(body)”")
        }
    }

    /// Without the heading's place the same look finds the phrase across it: the rule, and not the fixture, keeps it out.
    @Test("With no heading to stop at, the phrase is found across it")
    func withNoHeading() async throws {
        let fixture = try await PhraseAcrossHeadingTests.makeFixture()
        defer { fixture.remove() }
        let key = WordCloudDocumentKey(volumeId: PhraseAcrossHeadingTests.volume, documentId: "d1")
        var body = try #require(try await fixture.pipeline.documentBodyTextsByKey(forKeys: [key]).values.first)
        let matcher = KeywordMatcher(SearchService.keywordAnchors(from: SearchParameters(keywords: "\"long telegram\"")))
        #expect(body.withUTF8 { matcher.matches(in: $0).count } == 1)
        #expect(body.withUTF8 { text in
            matcher.matches(in: text, heading: PhraseAcrossHeading.headingWords(
                in: text, header: "The Secretary of State to Minister Long", sourceNote: "File No. 817.812/237a", dateline: nil)).count
        } == 0)
    }

    @Test("A heading whose end falls inside a word of the text is no heading")
    func aHeadingInsideAWord() {
        func heading(_ header: String, in text: String) -> Range<Int>? {
            var text = text
            return text.withUTF8 { PhraseAcrossHeading.headingWords(in: $0, header: header, sourceNote: nil, dateline: nil) }
        }
        #expect(heading("Memorandum", in: "Memorandum Washington") == 0..<10)
        #expect(heading("Memorandum", in: "Memorandums of talks") == nil)
        // A mark after it that isn't ASCII is no part of the word.
        #expect(heading("Memorandum", in: "Memorandum” of talks") == 0..<10)
        #expect(heading("Memorandum", in: "Talks") == nil)
    }
}

// MARK: - OneSetOfMatchesTests

/// The three places a reader meets a search's words, over one index: the passage in a result's row, the lines of the
/// concordance, and the places Collocates reads around (row L185).
///
/// Until this row the last two looked for each word as it was typed, by its stem alone. The concordance of *=containment* was
/// empty, and Collocates had nothing to rank; so with some wildcards, and with a word that has a hyphen or was typed without
/// its accent. A phrase's words were taken one by one, wherever each stood.
@Suite("The passages, the concordance and Collocates show one set of places (row L185)")
struct OneSetOfMatchesTests {

    /// Each document's prose, under the heading *Item*.
    private static let prose: [String] = [
        "Kennan wrote of containment. The policy of containment was to contain a rival, and the containers were unloaded.",
        "The missile crisis passed. Each crisis has its missile, and no missile is a crisis; the Missile Crisis, they said.",
        "Khrushchev spoke. Khrushchev’s aides, and a Khrushchevite, had heard it.",
        "Détente began. The détente of the day was no detente of theirs.",
        "They would co-operate, and co-operated; the Anglo-American staff would cooperate too.",
        "The military aid to Europe was late. Nothing military was said of anyone at all by those who had left for all of Europe.",
        "The State Department issued a statement. State and defense had stated their views, and the statements agreed.",
    ]

    /// A search, and the words of the concordance's lines, in order.
    private static let cases: [(typed: String, lines: [String])] = [
        ("=containment", ["containment", "containment"]),
        ("contain", ["containment", "containment", "contain", "containers"]),
        ("\"missile crisis\"", ["missile crisis", "Missile Crisis"]),
        ("Khrushch*", ["Khrushchev", "Khrushchev", "Khrushchevite"]),
        ("detente", ["Détente", "détente", "detente"]),
        ("co-operate", ["co-operate", "co-operated"]),
        ("NEAR(military europe, 2)", ["military", "Europe"]),
        ("statement", ["statement", "statements"]),
        // An `=` beside an OR applies to no result, so the search finds the word's other forms and each has its line.
        ("\"missile crisis\" OR =containment",
         ["containment", "containment", "contain", "containers", "missile crisis", "Missile Crisis"]),
    ]

    private static func withService(_ body: (SearchService) async throws -> Void) async throws {
        try await withIndex { service, _ in try await body(service) }
    }

    /// The same, with the index's file, for a test that damages it.
    private static func withIndex(_ body: (SearchService, URL) async throws -> Void) async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSOneSet-\(UUID().uuidString)", isDirectory: true)
        let volumes = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let divisions = prose.enumerated().map { index, text in
            "<div type=\"document\" xml:id=\"d\(index + 1)\"><head>\(index + 1). Item</head><p>\(text)</p></div>"
        }
        try Data("<?xml version=\"1.0\"?>\n<TEI><text><body>\(divisions.joined(separator: "\n"))</body></text></TEI>".utf8)
            .write(to: volumes.appendingPathComponent("vol1.xml"))
        let database = dir.appendingPathComponent("t.sqlite")
        let store = try FTS5Store(databaseURL: database)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: database, volumesDirectory: volumes,
                                            resources: .none, defaults: InMemoryIndexingStampStore())
        try await pipeline.indexVolume("vol1")
        try await body(SearchService(fts5Store: store, pipeline: pipeline), database)
    }

    @Test("The concordance has a line for each place, and the passage starts at one of them")
    func theConcordanceAndThePassages() async throws {
        try await Self.withService { service in
            for shape in Self.cases {
                let parameters = SearchParameters(keywords: shape.typed)
                let results = try await service.search(parameters: parameters, limit: 50)
                let found = try await service.concordance(for: results, parameters: parameters)
                let lines = KWICSort.volume.apply(to: found.lines)
                #expect(lines.map(\.match) == shape.lines, "\(shape.typed)")
                #expect(found.documentsWithoutLines == 0 && found.omittedCount == 0, "\(shape.typed)")
                // Each row marks a place of its document's that has a line.
                for result in results {
                    let mark = try #require(result.snippet.range(of: "<b>.*?</b>", options: .regularExpression),
                                            "\(shape.typed): \(result.snippet)")
                    let marked = result.snippet[mark].dropFirst(3).dropLast(4)
                    #expect(lines.contains { $0.documentId == result.documentId && $0.match == marked }, "\(shape.typed): \(marked)")
                }
            }
        }
    }

    @Test("Collocates reads around the places the concordance lines up, and no others")
    func collocates() async throws {
        try await Self.withService { service in
            for shape in Self.cases {
                let parameters = SearchParameters(keywords: shape.typed)
                let results = try await service.search(parameters: parameters, limit: 50)
                guard case .ranked(let ranking) = try await Self.collocates(of: results, parameters, windowSize: 5, by: service)
                else { Issue.record("\(shape.typed) ranks nothing"); continue }
                // Each result is read three times (``collocates(of:_:windowSize:by:)``).
                #expect(ranking.anchorCount == 3 * shape.lines.count, "\(shape.typed)")
                #expect(ranking.documentsScanned == 3 * results.count)
            }
        }
    }

    /// A phrase's words stand apart from it near it as well, and so does what an opening finds: each is the search's own.
    @Test("The search's own words are never ranked, a phrase's apart from it among them")
    func ownWordsAreNotRanked() async throws {
        try await Self.withService { service in
            for (typed, own) in [("\"missile crisis\"", ["missile", "crisis"]), ("NEAR(militar* europe, 2)", ["military", "europe"]),
                                 ("Khrushch*", ["khrushchev", "khrushchevite"])] {
                let parameters = SearchParameters(keywords: typed)
                let results = try await service.search(parameters: parameters, limit: 50)
                guard case .ranked(let ranking) = try await Self.collocates(of: results, parameters, windowSize: 20, by: service)
                else { Issue.record("\(typed) ranks nothing"); continue }
                #expect(!ranking.scores.isEmpty)
                #expect(!ranking.scores.contains { own.contains($0.term) }, "\(typed): \(ranking.scores.map(\.term))")
            }
        }
    }

    /// The ranking of `results`' neighbours, counted as printed, with a floor of one and nothing in the series' counts, so that
    /// every word read is ranked.
    private static func collocates(of results: [SearchResult], _ parameters: SearchParameters, windowSize: Int,
                                   by service: SearchService) async throws -> CollocationAnalysis.Outcome {
        _ = await WordCloudTestTagging.readyHealth()
        let configuration = CollocationConfiguration.configured(
            tuning: .standard, includeDiplomatic: false,
            languageAnalysis: NaturalLanguageHealth(lemmatizes: false, classifiesWords: true, recognizesNames: true),
            stopwords: .empty, lexicons: .empty)
        let reference = KeynessReference(terms: ["the": 1_000_000], totalTokens: 1_000_000, cutoffCount: 1, wordForm: .printed,
                                         distinctTerms: 1, generated: "2026-12-28")
        // Each result three times over, so that a word read once clears the floor of three.
        return try await service.collocation(for: results + results + results, parameters: parameters, windowSize: windowSize,
                                             configuration: configuration, reference: reference,
                                             tagger: WordCloudTestTagging.tagger)
    }

    /// A search only the reader's own note answers: the document's text has nothing to show.
    @Test("A document that only the reader's own note found has no line")
    func aNoteAlone() async throws {
        try await Self.withService { service in
            try await service.pipeline.updateNoteText(volumeId: "vol1", documentId: "d3", bodyText: "Compare the missile crisis.")
            let parameters = SearchParameters(keywords: "\"missile crisis\"")
            let results = try await service.search(parameters: parameters, limit: 50)
            #expect(Set(results.map(\.documentId)) == ["d2", "d3"])
            let found = try await service.concordance(for: results, parameters: parameters)
            #expect(found.documentsWithoutLines == 1 && found.lines.count == 2)
        }
    }

    /// The page says of a document with no line that only the reader's note or summary has the words, which isn't so of one whose
    /// text is gone.
    @Test("Nothing is said of a document whose volume was removed after the search ran")
    func aRemovedVolume() async throws {
        try await Self.withService { service in
            let parameters = SearchParameters(keywords: "=containment")
            let results = try await service.search(parameters: parameters, limit: 50)
            #expect(results.count == 1)
            try await service.pipeline.removeVolume("vol1")
            #expect(try await service.concordance(for: results, parameters: parameters)
                    == ConcordanceResult(lines: [], omittedCount: 0, documentsWithoutLines: 0))
        }
    }

    /// Another connection takes the table away, so the pipeline's own finds out at the first step of its next read and not where
    /// that is prepared. Until row L198 the read ended there as one with no more to give: the concordance came back with no line
    /// and no failure, and Collocates said that it couldn't find the words in the text of these results.
    @Test("Text that the index can't give is a failure, and not documents without any")
    func textThatCannotBeRead() async throws {
        let parameters = SearchParameters(keywords: "=containment")
        try await Self.withIndex { service, database in
            let results = try await service.search(parameters: parameters, limit: 50)
            try DamagedIndexFile.rows("DROP TABLE document_cache", in: database)
            await #expect(throws: IndexingError.self) { try await service.concordance(for: results, parameters: parameters) }
        }
        try await Self.withIndex { service, database in
            let results = try await service.search(parameters: parameters, limit: 50)
            try DamagedIndexFile.rows("DROP TABLE document_cache", in: database)
            await #expect(throws: IndexingError.self) {
                try await Self.collocates(of: results, parameters, windowSize: 5, by: service)
            }
        }
    }
}
