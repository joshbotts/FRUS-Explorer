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

// MARK: - KWICBuilderTests

/// The concordance line builder: every occurrence, aligned, with windows that never split a word.
///
/// Version history:
///   1.0 — R-3b: initial implementation
///   1.1 — 2026-12-28 (row L185): the lines are of what the search found: a phrase whole, and the words that had none
@Suite("KWIC builder")
struct KWICBuilderTests {

    private func build(_ body: String, _ stems: [String], radius: Int = 20) -> KWICBuilder.DocumentScan {
        build(body, matching: stems.map { .stem($0) }, radius: radius)
    }

    private func build(_ body: String, matching anchors: [KeywordAnchor], radius: Int = 20,
                       header: String = "1. Memo") -> KWICBuilder.DocumentScan {
        KWICBuilder.build(body: body, of: SearchResult(documentId: "d1", volumeId: "frus1969-76v01", header: header,
                                                       dateISO: "1971-03-01", snippet: "", bm25Score: 0),
                          matcher: KeywordMatcher(anchors), radius: radius)
    }

    @Test("Every occurrence produces a line, not just the first")
    func everyOccurrenceIsALine() {
        // The whole reason the concordance does not reuse `makeContextSnippet`, which stops at the
        // first match. A document that says a thing three times is a different finding from one that
        // says it once.
        let scan = build("The treaty was signed. A second treaty followed. A third treaty lapsed.",
                         ["treati"])
        #expect(scan.lines.count == 3)
        #expect(scan.lines.map(\.match) == ["treaty", "treaty", "treaty"])
        // Offsets ascend and differ, which is what makes each line individually addressable.
        #expect(scan.lines.map(\.offset) == scan.lines.map(\.offset).sorted())
        #expect(Set(scan.lines.map(\.id)).count == 3, "Lines within one document must have distinct ids")
    }

    @Test("The match is the document's word, not the stem and not the query")
    func matchIsTheSurfaceForm() {
        let scan = build("Their alliances were reaffirmed.", ["alli"])
        #expect(scan.lines.count == 1)
        // `alli`, not `allianc`: the app's Swift PorterStemmer and SQLite's `porter unicode61`
        // disagree on this very word.
        #expect(scan.lines[0].match == "alliances",
                "A concordance shows what the document says; substituting the stem would misquote it")
        // A phrase's line has the marks and spaces that stand between its words in the document.
        #expect(build("The Secretary, of State", matching: [.sequence(["secretari", "of", "state"])]).lines.map(\.match)
                == ["Secretary, of State"])
    }

    /// Until row L185 a phrase had a line for each of its words, wherever they stood.
    @Test("A phrase has one line, with the words on either side of the whole of it")
    func aPhraseIsOneLine() throws {
        let scan = build("In a crisis, the missile crisis was worst. A missile is a missile.",
                         matching: [.sequence(["missil", "crisi"])], radius: 12)
        let line = try #require(scan.lines.first)
        #expect(scan.lines.count == 1)
        #expect(line.match == "missile crisis" && line.offset == 17)
        #expect(line.left == "crisis, the")
        #expect(line.right == "was worst. A")
    }

    /// The issue's own case, and the others that had no line at all (row L185).
    @Test("An exact word, an opening, a word with a hyphen and one with an accent each have their lines")
    func everyKindHasLines() {
        #expect(build("Containment contained containment.", matching: [.literal("containment")]).lines.map(\.match)
                == ["Containment", "containment"])
        #expect(build("Khrushchev and Khrushchevites", matching: [.prefix("khrushch")]).lines.map(\.match)
                == ["Khrushchev", "Khrushchevites"])
        #expect(build("to co-operate with détente", matching: [.sequence(["co", "oper"]), .stem("detent")]).lines.map(\.match)
                == ["co-operate", "détente"])
    }

    @Test("A phrase that runs across the end of the document's heading has no line, as the search finds none there")
    func thePhraseStopsAtTheHeading() {
        let header = "The Secretary of State to Minister Long"
        let body = "\(header) [Telegram] Your two long telegrams of the 3d received."
        let phrase: [KeywordAnchor] = [.sequence(["long", "telegram"])]
        #expect(build(body, matching: phrase, header: header).lines.map(\.match) == ["long telegrams"])
        // The rule and not the text: with another heading it's there.
        #expect(build(body, matching: phrase, header: "Item").lines.map(\.match) == ["Long [Telegram", "long telegrams"])
    }

    /// `frus1947v05` d570's shape: the index keeps a heading whole, and the text has its footnote where the number is printed.
    @Test("A phrase that a footnote parts in the text has its line from the heading, where the search found it")
    func aHeadingWithAFootnoteInIt() {
        let header = "Mr. Mark F. Ethridge to the Secretary of State"
        let body = "501.BC Greece/3–147: Telegram Mr. Mark F. Ethridge United States Representative on the Commission. to the Secretary of State secret Salonika. The Commission met."
        let phrase: [KeywordAnchor] = [.sequence(["ethridg", "to", "the", "secretari"])]
        let line = build(body, matching: phrase, radius: 30, header: header).lines
        #expect(line.map(\.match) == ["Ethridge to the Secretary"] && line.map(\.left) == ["Mr. Mark F."] && line.map(\.right) == ["of State"])
        // Where the text has the words, the heading adds no line of its own.
        #expect(build(body, matching: [.stem("ethridg")], header: header).lines.count == 1)
        // Words near one another in the heading, which the footnote sets far apart in the text.
        #expect(build(body, matching: [.near([.stem("ethridg"), .stem("secretari")], within: 2)], header: header).lines.map(\.match)
                == ["Ethridge", "Secretary"])
    }

    @Test("Each line's place is counted in characters, whatever letters come before it")
    func offsetsAreInCharacters() {
        let body = "“Détente”—naïve détente, de\u{301}tente"
        let scan = build(body, ["detent"])
        #expect(scan.lines.map(\.match) == ["Détente", "détente", "de\u{301}tente"])
        #expect(scan.lines.map(\.offset) == [1, 16, 25])
        for line in scan.lines { #expect(Array(body)[line.offset...].starts(with: line.match)) }
    }

    @Test("Context windows never begin or end mid-word")
    func windowsSnapToWordBoundaries() throws {
        //                       0123456789...
        let body = "extraordinary circumstances the treaty determined subsequent negotiations"
        let scan = build(body, ["treati"], radius: 8)
        let line = try #require(scan.lines.first)
        // A raw ±8 window would cut "circumstances" and "determined" in half.
        #expect(!line.left.isEmpty)
        #expect(!line.right.isEmpty)
        #expect(!body.contains(line.left + "x"), "sanity: left is a substring of the body")
        for fragment in [line.left, line.right] {
            for word in fragment.split(separator: " ") {
                #expect(body.contains(String(word)),
                        "\"\(word)\" is a partial word — the window did not snap to a boundary")
            }
        }
    }

    @Test("A match at the very start or end of a document still yields a line")
    func matchesAtTheEdges() {
        let atStart = build("Treaty obligations were reviewed at length.", ["treati"], radius: 30)
        #expect(atStart.lines.count == 1)
        #expect(atStart.lines[0].left.isEmpty, "Nothing precedes a leading match")
        #expect(!atStart.lines[0].right.isEmpty)

        let atEnd = build("The parties reviewed the treaty", ["treati"], radius: 30)
        #expect(atEnd.lines.count == 1)
        #expect(atEnd.lines[0].right.isEmpty, "Nothing follows a trailing match")
        #expect(!atEnd.lines[0].left.isEmpty)
    }

    @Test("Adjacent occurrences do not swallow one another")
    func adjacentMatches() {
        // Windows overlap heavily here; each match must still be its own line with its own offset.
        let scan = build("treaty treaty treaty", ["treati"], radius: 50)
        #expect(scan.lines.count == 3)
        #expect(Set(scan.lines.map(\.offset)).count == 3)
        // The middle line sees its neighbours as context.
        #expect(scan.lines[1].left == "treaty")
        #expect(scan.lines[1].right == "treaty")
    }

    @Test("Several query terms all produce lines, in document order")
    func multipleStems() {
        let scan = build("The alliance preceded the treaty by a decade.", ["alli", "treati"])
        #expect(scan.lines.map(\.match) == ["alliance", "treaty"])
    }

    @Test("A word whose stem does not match is not a line")
    func nonMatchingWordsAreSkipped() {
        let scan = build("The treatment was described.", ["treati"])
        #expect(scan.lines.isEmpty,
                "\"treatment\" stems to `treatment`, not `treati` — matching it would put a word the search never found into the concordance")
    }

    @Test("Truncation is bounded and REPORTED, never silent")
    func truncationIsReported() {
        let body = Array(repeating: "treaty", count: KWICBuilder.maxLinesPerDocument + 25)
            .joined(separator: " and ")
        let scan = build(body, ["treati"], radius: 10)
        #expect(scan.lines.count == KWICBuilder.maxLinesPerDocument)
        #expect(scan.omittedCount == 25,
                "The bound has to be visible: a concordance that quietly drops 25 occurrences misrepresents the document it is summarising")
    }

    @Test("An empty body or an empty stem set yields nothing, not a crash")
    func degenerateInputs() {
        #expect(build("", ["treati"]).lines.isEmpty)
        #expect(build("The treaty was signed.", []).lines.isEmpty)
        #expect(build("", []).omittedCount == 0)
    }
}

// MARK: - KWICSortTests

/// The four orderings, and the property that makes a concordance readable: a total order.
@Suite("KWIC sort")
struct KWICSortTests {

    private func line(_ left: String, _ match: String, _ right: String,
                      volume: String = "frus1969-76v01", document: String = "d1",
                      date: String? = "1971-03-01", offset: Int = 0) -> KWICLine {
        KWICLine(volumeId: volume, documentId: document, header: "h", dateISO: date,
                 left: left, match: match, right: right, offset: offset)
    }

    @Test("Left-context sort groups lines by the word immediately before the match")
    func leftContextGroupsByPrecedingWord() throws {
        // The fixture is built so the two orderings DISAGREE, which the first version of this test
        // failed to do — an un-reversed sort key survived it, because with only one unrelated line
        // both orderings happened to produce the same arrangement.
        //
        // Un-reversed, these sort alpha < beta < zebra, which puts the unrelated "beta" line BETWEEN
        // the two that share "responsibility for". Reversed, both matching lines begin
        // "rof ytilibisnopser" and must land adjacent.
        let lines = [
            line("zebra responsibility for", "military", "security"),
            line("beta unrelated words here", "military", "aircraft"),
            line("alpha responsibility for", "military", "planning"),
        ]
        let sorted = KWICSort.leftContext.apply(to: lines)
        let matchingPositions = sorted.enumerated()
            .filter { $0.element.left.hasSuffix("responsibility for") }
            .map(\.offset)
        #expect(matchingPositions.count == 2)
        #expect(abs(matchingPositions[0] - matchingPositions[1]) == 1,
                "The two \"responsibility for\" lines must be ADJACENT — they landed at \(matchingPositions). Sorting on the un-reversed left context orders by the window's arbitrary start and separates them.")
    }

    @Test("Right-context sort orders by what follows, as it reads")
    func rightContextSorts() {
        let lines = [line("x", "treaty", "zulu"), line("y", "treaty", "alpha"), line("z", "treaty", "mike")]
        #expect(KWICSort.rightContext.apply(to: lines).map(\.right) == ["alpha", "mike", "zulu"])
    }

    @Test("Undated lines sort LAST, not first")
    func undatedSortsLast() {
        let lines = [
            line("a", "treaty", "a", date: nil, offset: 1),
            line("b", "treaty", "b", date: "1949-01-01", offset: 2),
            line("c", "treaty", "c", date: "1971-01-01", offset: 3),
        ]
        let sorted = KWICSort.date.apply(to: lines)
        #expect(sorted.map(\.dateISO) == ["1949-01-01", "1971-01-01", nil],
                "A nil date sorted as the empty string would come FIRST and read as the earliest document")
    }

    @Test("Volume sort follows the corpus's own order, down to position in the document")
    func volumeSortIsCorpusOrder() {
        let lines = [
            line("a", "treaty", "a", volume: "frus1969-76v02", document: "d1", offset: 5),
            line("b", "treaty", "b", volume: "frus1969-76v01", document: "d2", offset: 0),
            line("c", "treaty", "c", volume: "frus1969-76v01", document: "d1", offset: 90),
            line("d", "treaty", "d", volume: "frus1969-76v01", document: "d1", offset: 10),
        ]
        let sorted = KWICSort.volume.apply(to: lines)
        #expect(sorted.map(\.left) == ["d", "c", "b", "a"],
                "v01/d1@10, v01/d1@90, v01/d2, then v02 — volume, then document, then position")
    }

    /// The corpus's order is by number. Until row L175 the lines went by the letters of the ids, so a volume read 1, 10, 100, 2.
    @Test("Volume sort puts document 2 before document 10 (row L175)")
    func volumeSortGoesByNumber() {
        let ids = ["d1", "d2", "d9", "d10", "d100", "d373", "d373a"]
        let lines = ids.sorted().map { line($0, "treaty", "", volume: "frus1914Supp", document: $0) }
        #expect(lines.map(\.left) != ids, "the fixture's text order is its number order: it tests nothing")
        #expect(KWICSort.volume.apply(to: lines).map(\.left) == ids)
        #expect(KWICSort.volume.apply(to: lines.reversed()).map(\.left) == ids)
    }

    @Test("Every sort is TOTAL, so the order cannot change between renders")
    func everySortIsTotal() {
        // Three lines identical in every sort dimension except identity. Without the id fallback the
        // comparator would call them equal, and `sorted(by:)` gives no stability guarantee — the
        // concordance could reshuffle under the reader on a redraw.
        let lines = [
            line("same", "treaty", "same", document: "d3", offset: 7),
            line("same", "treaty", "same", document: "d1", offset: 7),
            line("same", "treaty", "same", document: "d2", offset: 7),
        ]
        for sort in KWICSort.allCases {
            let first = sort.apply(to: lines)
            let second = sort.apply(to: lines.reversed())
            #expect(first.map(\.id) == second.map(\.id),
                    "\(sort) is not total: the same set in a different input order produced a different output order")
        }
    }

    @Test("Every sort has a label, and no two share one")
    func labelsAreDistinct() {
        var seen: Set<String> = []
        for sort in KWICSort.allCases {
            #expect(!sort.pickerLabel.isEmpty)
            #expect(seen.insert(sort.pickerLabel).inserted, "\(sort) repeats another sort's label")
        }
    }
}
