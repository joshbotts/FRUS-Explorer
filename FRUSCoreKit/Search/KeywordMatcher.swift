// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
// The package builds FTS5Store as a module of its own; Xcode compiles it into the app.
#if canImport(FTS5Store)
import FTS5Store
#endif

// MARK: - KeywordAnchor

/// One of the things a search looks for, as the index reads it (rows L172 and L185).
///
/// The index splits a text at everything but letters and digits, takes off case and accents, and keeps each word's Porter
/// stem. What a search found can only be shown by comparing a text's words with the search's in the same way.
///
/// Version history:
///   1.0 — row L172: a word by its stem, as it's spelled or by its opening, and a word the index splits, for the passage a
///          result's row shows
///   1.1 — row L185: a phrase is one of these and not each of its words, words near one another are too, and each comes from
///          the parse the search itself runs; moved here from `SearchService`
enum KeywordAnchor: Hashable, Sendable, ExpressibleByStringLiteral {
    /// A word, by its stem: a search for *negotiated* finds *negotiate*, and *Soviet* finds *Sino-Soviet*.
    case stem(String)
    /// A word every result holds as it is spelled, under an `=` mark the search applies
    /// (`SearchService.exactTerms(from:)`), as the exact-word filter reads it (`ExactWordMatcher`): `=Soviet` finds
    /// *Soviet*, and not *Soviets*.
    case literal(String)
    /// The opening of a word, typed with a `*`, by its stem, which the search finds every stem that opens with.
    case prefix(String)
    /// Words the search finds side by side, by their stems: a phrase, or a word the index splits into several, as
    /// *Sino-Soviet* and *U.S.S.R.* Any mark or space may stand between them, as the index reads none. Typed with a `*`,
    /// as *anti-Amer\**, its last word `opens` another, as a ``prefix(_:)`` does.
    case sequence([String], opens: Bool = false)
    /// Words, openings and phrases the search finds near one another, with at most `within` words between the end of each
    /// and the start of the last (`NEAR(…)`).
    case near([KeywordAnchor], within: Int)

    /// A stem.
    init(stringLiteral value: String) { self = .stem(value) }

    /// What `operand`, a term of the search's own parse, looks for; `nil` where the index holds no word of it, as for a mark
    /// alone.
    ///
    /// Read from the expression the search runs (`ParsedOperand.rendered`) and not from what was typed, so that a phrase in
    /// any quotation marks, one in Advanced Search's field, and a word in parentheses are each what the search takes them for.
    /// An `=` mark the search doesn't apply, as in `=cold OR war`, leaves a word like any other, since a result need not hold
    /// it as it's spelled.
    init?(_ operand: ParsedOperand) {
        let parts = FTS5MatchExpression.terms(in: operand.rendered).compactMap { term -> KeywordAnchor? in
            let words = ExactWordMatcher.tokens(in: term.text)
            guard let word = words.first else { return nil }
            if words.count > 1 { return .sequence(words.map(PorterStemmer.stem), opens: term.isPrefix) }
            if term.isPrefix { return .prefix(PorterStemmer.stem(word)) }
            return operand.isExactApplied ? .literal(word) : .stem(PorterStemmer.stem(word))
        }
        guard let first = parts.first else { return nil }
        // `NEAR(…)` round one term asks nothing more of it.
        guard operand.kind == .proximity, parts.count > 1 else { self = first; return }
        // The parser always writes the distance: `NEAR("military guarantee" "europe", 30)`.
        let digits = operand.rendered.dropLast().reversed().prefix { $0.isNumber }
        self = .near(parts, within: min(Int(String(digits.reversed())) ?? .max, Self.furthest))
    }

    /// The most words FTS5 can be asked to look across, which is more than any text holds.
    private static let furthest = 214_748_363

    /// The stems it is made of, whose rarest says how rare it is.
    var stems: [String] {
        switch self {
        case .stem(let stem), .prefix(let stem): [stem]
        case .literal(let word): [PorterStemmer.stem(word)]
        case .sequence(let stems, _): stems
        case .near(let parts, _): parts.flatMap(\.stems)
        }
    }

    /// Whether it says nothing about a document on its own (`SearchService.functionWordStems`).
    var isFunctionWord: Bool {
        switch self {
        case .stem, .literal: SearchService.functionWordStems.contains(stems[0])
        case .prefix, .sequence, .near: false
        }
    }
}

// MARK: - KeywordMatcher

/// Finds what a search looks for in a text, wherever the index counts it: the one matcher behind the passage in a result's
/// row, the lines of the concordance, and the places Collocates reads around (row L185).
///
/// Until this row the last two looked for each word of a search as it was typed, by its stem alone. So they found nothing for
/// a word marked `=`, one with a `*` or a hyphen, or one typed without its accent, and they took each word of a phrase
/// wherever it stood.
///
/// ## What a match is
/// - **A word** the index has by the same stem, as it's spelled under an `=`, or by its opening under a `*`.
/// - **A phrase, whole,** from its first word to its last, whatever marks stand between them. One that runs across an end of
///   the document's heading is no match, as the search itself leaves it out (``PhraseAcrossHeading``, decision 1142).
/// - **Words near one another,** each where it stands so, by FTS5's own rule and its own count of words (``near(_:within:)``).
///   So of three words each needs both of the others, and a word given twice is near itself.
///
/// ## Agreeing with the index
/// ``IndexWords`` divides a text where the `unicode61` tokenizer does, `ExactWordMatcher` takes off case and accents, and
/// `PorterStemmer` gives the tokenizer's own stems. Over the 225 million words of the full index the first two differ from
/// SQLite's in 134, each with a Greek or Cyrillic letter in it, and the stems in none (2026-12-28).
///
/// ## What it costs
/// It reads a text's bytes where they are and keeps only the words that are the search's own, so a scan holds no copy of the
/// text. Most words are turned away by their first letters (``Gates``), and each different word is stemmed once in a text.
///
/// Version history:
///   1.0 — row L185: from `SearchService`'s keyword scan (A10b, #1760, L2 and L172), which found the first match alone and read
///          characters
struct KeywordMatcher: Sendable {

    /// One place in a text where one of the search's anchors stands.
    struct Match: Equatable, Sendable {
        /// Which of ``KeywordMatcher/anchors`` it is, by its place among them.
        let anchor: Int
        /// The places of its words among the text's own, counted from 0 as the index counts them.
        let words: Range<Int>
        /// Where it stands in the text's UTF-8: from its first word's first byte to its last word's last.
        let bytes: Range<Int>
    }

    /// What the search looks for (`SearchService.keywordAnchors(from:)`).
    let anchors: [KeywordAnchor]

    /// The different tests of one word that the anchors are made of, each a stem, a spelling or an opening.
    private let tests: [KeywordAnchor]

    /// Each anchor as ``tests``, by their places among them.
    private let shapes: [Shape]

    /// The gate every word passes before it's read.
    private let gates: Gates

    /// How an anchor's words must stand.
    private enum Shape {
        /// Side by side, each passing its own test; one test for a word.
        case run([Int])
        /// Runs near one another.
        case near([[Int]], within: Int)
    }

    /// Makes a matcher of `anchors`.
    init(_ anchors: [KeywordAnchor]) {
        var tests: [KeywordAnchor] = []
        func test(_ test: KeywordAnchor) -> Int {
            if let known = tests.firstIndex(of: test) { return known }
            tests.append(test)
            return tests.count - 1
        }
        func run(_ anchor: KeywordAnchor) -> [Int] {
            guard case .sequence(let stems, let opens) = anchor else { return [test(anchor)] }
            return stems.enumerated().map { place, stem in
                test(opens && place == stems.count - 1 ? .prefix(stem) : .stem(stem))
            }
        }
        shapes = anchors.map { anchor in
            guard case .near(let parts, let distance) = anchor else { return .run(run(anchor)) }
            return .near(parts.map(run), within: distance)
        }
        self.anchors = anchors
        self.tests = tests
        gates = Gates(tests)
    }

    /// Whether any anchor holds several words side by side, so that a document's heading matters to it.
    var readsPhrases: Bool {
        shapes.contains { shape in
            switch shape {
            case .run(let tests): tests.count > 1
            case .near(let parts, _): parts.contains { $0.count > 1 }
            }
        }
    }

    // MARK: Finding

    /// What ``read(_:heading:)`` finds in a text.
    struct Reading {
        /// Each anchor's matches, in the order they stand, a word inside a phrase among them.
        var matches: [Match] = []
        /// The words of the text that pass one of the search's tests and stand in no match, as the index spells them: a *crisis*
        /// apart from the phrase *missile crisis*. Empty for a search of single words, whose every such word is a match.
        var strayWords: Set<String> = []
    }

    /// The places in `text` where the search's anchors stand, and the words of the search's that stand apart from them.
    ///
    /// - Parameters:
    ///   - text: The text, as UTF-8.
    ///   - heading: Where the document's heading stands in it (``PhraseAcrossHeading/headingWords(in:header:sourceNote:dateline:)``),
    ///     which no phrase is matched across; `nil` for a text with none.
    /// - Returns: What was found.
    func read(_ text: UnsafeBufferPointer<UInt8>, heading: Range<Int>? = nil) -> Reading {
        guard !tests.isEmpty else { return Reading() }
        let words = searchedWords(in: text)
        guard !words.found.isEmpty else { return Reading() }
        var reading = Reading()
        for (index, shape) in shapes.enumerated() {
            let runs: [Run]
            switch shape {
            case .run(let tests):
                runs = words.runs(passing: tests, heading: heading)
            case .near(let parts, let distance):
                runs = Self.near(parts.map { words.runs(passing: $0, heading: heading) }, within: distance)
            }
            reading.matches += runs.map { Match(anchor: index, words: $0.words, bytes: $0.bytes) }
        }
        if !isOneRun {
            // As they stand: of two that start together the longer first, and of the same words the anchor typed first.
            reading.matches.sort {
                ($0.words.lowerBound, -$0.words.upperBound, $0.anchor) < ($1.words.lowerBound, -$1.words.upperBound, $1.anchor)
            }
        }
        if holdsSeveralWords { reading.strayWords = words.spellings(outside: reading.matches) }
        return reading
    }

    /// Whether the matcher is of one anchor that is one run, whose matches come in order.
    private var isOneRun: Bool {
        guard shapes.count == 1, case .run = shapes[0] else { return false }
        return true
    }

    /// Whether a word can pass one of the tests and be no match: where an anchor is of several words.
    private var holdsSeveralWords: Bool {
        shapes.contains { shape in
            guard case .run(let tests) = shape else { return true }
            return tests.count > 1
        }
    }

    /// `matches`, in the order ``read(_:heading:)`` gives them, each part of the text once: a word inside a phrase that's also a
    /// match of the search's is part of the phrase, and not a second match.
    static func outermost(of matches: [Match]) -> [Match] {
        var end = 0
        return matches.filter { match in
            defer { end = max(end, match.words.upperBound) }
            return match.words.upperBound > end
        }
    }

    // MARK: Its words

    /// A word of a text that passes one of the search's tests.
    private struct Word {
        /// Its place among the text's words.
        let place: Int
        /// Where it stands in the text.
        let bytes: Range<Int>
        /// Which of ``SearchedWords/spellings`` it is.
        let spelling: Int
    }

    /// Words side by side in a text.
    struct Run: Equatable {
        /// Their places among the text's words.
        let words: Range<Int>
        /// From the first one's first byte to the last one's last.
        let bytes: Range<Int>
    }

    /// The words of one text that pass a test of the search's.
    private struct SearchedWords {
        /// The words, in order.
        var found: [Word] = []
        /// Each different one, as the index spells it before it's stemmed.
        var spellings: [String] = []
        /// Which tests each of ``spellings`` passes.
        var passes: [[Bool]] = []

        /// Where words stand side by side that pass `tests` in order, none of them across an end of the text's heading.
        func runs(passing tests: [Int], heading: Range<Int>?) -> [Run] {
            var runs: [Run] = []
            for index in found.indices where passes[found[index].spelling][tests[0]] {
                let last = index + tests.count - 1
                guard last < found.count, found[last].place == found[index].place + tests.count - 1 else { continue }
                guard tests.indices.dropFirst().allSatisfy({ passes[found[index + $0].spelling][tests[$0]] }) else { continue }
                let bytes = found[index].bytes.lowerBound..<found[last].bytes.upperBound
                if tests.count > 1, let heading, PhraseAcrossHeading.crosses(bytes, anEndOf: heading) { continue }
                runs.append(Run(words: found[index].place..<(found[last].place + 1), bytes: bytes))
            }
            return runs
        }

        /// The different words that stand in none of `matches`, which come in order.
        func spellings(outside matches: [Match]) -> Set<String> {
            var strays = Set<Int>()
            var next = 0, end = 0
            for word in found {
                while next < matches.count, matches[next].words.lowerBound <= word.place {
                    end = max(end, matches[next].words.upperBound)
                    next += 1
                }
                if word.place >= end { strays.insert(word.spelling) }
            }
            return Set(strays.map { spellings[$0] })
        }
    }

    /// The words of `text` that pass one of ``tests``.
    private func searchedWords(in text: UnsafeBufferPointer<UInt8>) -> SearchedWords {
        var searched = SearchedWords()
        // Each different word that gets past the gates, and which of the text's searched spellings it is, if it's one.
        var known: [String: Int?] = [:]
        var words = IndexWords(text)
        while let word = words.next() {
            guard gates.admit(word, of: text) else { continue }
            let spelling = word.spelling(in: text)
            let index: Int?
            if let seen = known[spelling] {
                index = seen
            } else {
                let passes = passes(spelling)
                if passes.contains(true) {
                    index = searched.spellings.count
                    searched.spellings.append(spelling)
                    searched.passes.append(passes)
                } else {
                    index = nil
                }
                known[spelling] = .some(index)
            }
            if let index { searched.found.append(Word(place: word.place, bytes: word.bytes, spelling: index)) }
        }
        return searched
    }

    /// Which of ``tests`` the word `spelling` passes, as the index would.
    private func passes(_ spelling: String) -> [Bool] {
        let stem = PorterStemmer.stem(spelling)
        return tests.map { test in
            switch test {
            case .stem(let searched): stem == searched
            case .literal(let word): spelling == word
            case .prefix(let opening): stem.hasPrefix(opening)
            case .sequence, .near: false
            }
        }
    }

    // MARK: Near one another

    /// The runs of `parts` that stand near one another, by the rule FTS5's `NEAR` goes by.
    ///
    /// Some of each part must stand together, so that no more than `distance` words lie between the end of any of them and the
    /// start of the one that starts last. Every run that is in such a group is kept. This goes through the parts as
    /// `fts5ExprNearIsMatch` does, so each run it keeps is one that FTS5 would keep.
    ///
    /// - Parameters:
    ///   - parts: Where each part stands in the text, in order.
    ///   - distance: How many words may lie between them.
    /// - Returns: The runs, a run that answers for two parts once.
    static func near(_ parts: [[Run]], within distance: Int) -> [Run] {
        guard parts.allSatisfy({ !$0.isEmpty }) else { return [] }
        var kept: [Run] = []
        var at = [Int](repeating: 0, count: parts.count)
        func start(_ part: Int) -> Int { parts[part][at[part]].words.lowerBound }
        while true {
            // On to a group: each part no further back than the distance allows from the one that starts last.
            var last = start(0)
            var isGroup = false
            while !isGroup {
                isGroup = true
                for part in parts.indices {
                    let first = last - parts[part][at[part]].words.count - distance
                    guard start(part) < first || start(part) > last else { continue }
                    isGroup = false
                    while start(part) < first {
                        at[part] += 1
                        if at[part] == parts[part].count { return kept.uniqued() }
                    }
                    last = max(last, start(part))
                }
            }
            for part in parts.indices { kept.append(parts[part][at[part]]) }
            // Then on by one, in the part whose next run starts soonest.
            let next = parts.indices.filter { at[$0] + 1 < parts[$0].count }.min {
                parts[$0][at[$0] + 1].words.lowerBound < parts[$1][at[$1] + 1].words.lowerBound
            }
            guard let next else { return kept.uniqued() }
            at[next] += 1
        }
    }

    // MARK: The gate

    /// What a word must open like to be any of the search's, asked before it's copied or stemmed.
    ///
    /// The Porter stemmer rewrites a word's end alone, and no further back than its stem's last two characters. So a word can
    /// have a stem only if it opens with all of that stem but those two (decision 74), and, before that, with its first
    /// letter. On a search across the corpus this turns away about 24 words in 25 for the cost of a comparison.
    /// `SearchSnippetCostTests` holds the stemmer to both.
    ///
    /// A word with a letter outside ASCII is let through: it may lose an accent, and few words have one.
    private struct Gates {
        /// A bit for each letter and digit, set where one of the openings starts with it.
        private let firstLetters: UInt64
        /// Each test's word less its last two characters, and never less than its first.
        private let openings: [[UInt8]]

        /// The gates for words that could pass one of `tests`.
        init(_ tests: [KeywordAnchor]) {
            var openings: [[UInt8]] = []
            for test in tests {
                let word: String
                switch test {
                case .stem(let stem), .prefix(let stem): word = stem
                case .literal(let spelling): word = spelling
                case .sequence, .near: continue
                }
                let opening = Array(word.prefix(max(1, word.count - 2)).utf8)
                if !opening.isEmpty, !openings.contains(opening) { openings.append(opening) }
            }
            self.openings = openings
            firstLetters = openings.reduce(0) { $0 | Self.bit(of: $1[0]) }
        }

        /// The bit of a lowercased ASCII letter or a digit, and none for any other byte.
        @inline(__always)
        private static func bit(of byte: UInt8) -> UInt64 {
            if byte &- 0x61 < 26 { return 1 << UInt64(byte &- 0x61) }
            return byte &- 0x30 < 10 ? 1 << UInt64(byte &- 0x30 + 26) : 0
        }

        /// Whether `word` opens as one of the search's could.
        @inline(__always)
        func admit(_ word: IndexWords.Word, of text: UnsafeBufferPointer<UInt8>) -> Bool {
            guard word.isASCII else { return true }
            let start = word.bytes.lowerBound
            guard firstLetters & Self.bit(of: IndexWords.lowercased(text[start])) != 0 else { return false }
            let length = word.bytes.count
            return openings.contains { opening in
                guard opening.count <= length else { return false }
                for index in opening.indices where IndexWords.lowercased(text[start + index]) != opening[index] { return false }
                return true
            }
        }
    }
}

// MARK: - In a document a search found

extension KeywordMatcher {

    /// The places in one of a search's documents where what it looks for stands, and the text they stand in.
    ///
    /// That's the document's own text, which holds its heading, dateline and source note as well. In 883 of the series' 321,749
    /// documents a footnote set inside the heading parts its words there, so a phrase that runs across that place, or words that
    /// are near one another only without it, stand in the heading alone, where the index keeps it whole. Where the text has
    /// nothing of the search's, the heading is what's read. So every document that a search found by its own words, and not by
    /// the reader's, has a place to show.
    ///
    /// - Parameters:
    ///   - body: The document's text, as `body_text` stores it.
    ///   - result: The document's row, for its heading, dateline and source note.
    /// - Returns: The text that was read, and what was found in it.
    func read(_ body: String, of result: SearchResult) -> (text: String, reading: Reading) {
        var body = body
        let reading = body.withUTF8 { text in
            read(text, heading: readsPhrases ? PhraseAcrossHeading.headingWords(
                in: text, header: result.header, sourceNote: result.sourceNote, dateline: result.dateline) : nil)
        }
        guard reading.matches.isEmpty else { return (body, reading) }
        var header = result.header
        let inHeading = header.withUTF8 { read($0) }
        return inHeading.matches.isEmpty ? (body, reading) : (header, inHeading)
    }
}

// MARK: - The match a passage shows

extension KeywordMatcher {

    /// What a result's row shows of its document (`SearchService.keywordSnippet(body:header:dateline:sourceNote:stemTiers:)`).
    enum Passage: Equatable {
        /// The match at these bytes of the text.
        case match(Range<Int>)
        /// The opening of the prose, since the only matches stand before it.
        case beforeTheProse
    }

    /// The match a row's passage starts at: of those in the document's prose, one of the best tier, and of these the first that
    /// stands by itself, or else the first that's part of a longer word. So *Soviet* is taken before *Sino-Soviet*, wherever each
    /// stands (decision 1370). A word written with an apostrophe or a hyphen counts by itself where it's the search's read
    /// without it (``undividedWords(in:from:)``).
    ///
    /// - Parameters:
    ///   - text: The document's text, as UTF-8.
    ///   - prose: The byte its prose starts at, after its heading, source note and dateline.
    ///   - tiers: Each of ``anchors``' tier, 0 the most telling (`SearchService.keywordAnchorTiers(_:)`).
    ///   - heading: Where the document's heading stands, which no phrase is matched across.
    /// - Returns: The match, or that the only ones stand before the prose; `nil` where the text holds none.
    func passage(in text: UnsafeBufferPointer<UInt8>, from prose: Int, tiers: [Int], heading: Range<Int>?) -> Passage? {
        /// How a match ranks: by tier, then by itself or a part of a word, then as they stand, the longer first.
        typealias Rank = (tier: Int, isPart: Int, start: Int, end: Int)
        var best: (rank: Rank, bytes: Range<Int>)?
        func consider(_ bytes: Range<Int>, of anchor: Int, isPart: Bool) {
            let rank = Rank(tiers[anchor], isPart ? 1 : 0, bytes.lowerBound, -bytes.upperBound)
            if best.map({ rank < $0.rank }) ?? true { best = (rank, bytes) }
        }
        let matches = read(text, heading: heading).matches
        for match in matches where match.bytes.lowerBound >= prose {
            // They come as they stand, so one by itself is passed only by a match of a better tier.
            if let best, best.rank.isPart == 0, tiers[match.anchor] >= best.rank.tier { continue }
            consider(match.bytes, of: match.anchor, isPart: Self.isPartOfAWord(match.bytes, in: text, from: prose))
        }
        for word in undividedWords(in: text, from: prose) { consider(word.bytes, of: word.anchor, isPart: false) }
        if let best { return .match(best.bytes) }
        // A phrase that starts in the dateline and ends in the prose; then a match in those fields alone.
        if let across = matches.filter({ $0.bytes.upperBound > prose }).min(by: { tiers[$0.anchor] < tiers[$1.anchor] }) {
            return .match(across.bytes)
        }
        return matches.isEmpty && (prose == 0 || undividedWords(in: text, from: 0).isEmpty) ? nil : .beforeTheProse
    }

    /// Whether the match at `bytes` is part of a longer word: *Soviet* in *Sino-Soviet*, and *aid* in *aid's*. The word is read
    /// from the byte at `start` on.
    private static func isPartOfAWord(_ bytes: Range<Int>, in text: UnsafeBufferPointer<UInt8>, from start: Int) -> Bool {
        var before = bytes.lowerBound
        while before > start, isJoiner(text[before - 1]) { before -= 1 }
        if before < bytes.lowerBound, before > start {
            // Back to the first byte of the character there.
            var lead = before - 1
            while lead > start, text[lead] & 0xC0 == 0x80 { lead -= 1 }
            if IndexWords.kind(in: text, at: lead) != .other { return true }
        }
        var after = bytes.upperBound
        while after < text.count, isJoiner(text[after]) { after += 1 }
        return after > bytes.upperBound && after < text.count && IndexWords.kind(in: text, at: after) == .letter
    }

    /// Whether `byte` is an apostrophe or a hyphen, which can stand inside a written word that the index divides.
    @inline(__always)
    private static func isJoiner(_ byte: UInt8) -> Bool { byte == UInt8(ascii: "'") || byte == UInt8(ascii: "-") }

    /// The words of `text` from the byte at `start` on that hold an apostrophe or a hyphen and are one of the search's when
    /// they're read without it: *aid's*, which is *aids*, and *co-operation*, which is *cooperation*.
    ///
    /// The index divides such a word, so this is no match of the search's, and neither the concordance nor Collocates counts it.
    /// A row's passage looks for them to mark *aid's* whole, and because a reader who typed *cooperation* is glad of a
    /// *co-operation*, as rows have been marked since L172 (decision 1370).
    private func undividedWords(in text: UnsafeBufferPointer<UInt8>, from start: Int) -> [(anchor: Int, bytes: Range<Int>)] {
        let stems = anchors.enumerated().compactMap { index, anchor -> (anchor: Int, stem: String)? in
            if case .stem(let stem) = anchor { (index, stem) } else { nil }
        }
        guard !stems.isEmpty else { return [] }
        var found: [(anchor: Int, bytes: Range<Int>)] = []
        func read(_ word: Range<Int>) {
            // The marks after its last letter are its own too, but for one that carries an accent and so is another character.
            var end = word.upperBound
            while end < text.count, Self.isJoiner(text[end]),
                  end + 1 == text.count || IndexWords.kind(in: text, at: end + 1) != .accent { end += 1 }
            guard end > word.upperBound || text[word].contains(where: Self.isJoiner) else { return }
            guard text[word.lowerBound] >= 0x80 || stems.contains(where: { $0.stem.utf8.first == IndexWords.lowercased(text[word.lowerBound]) })
            else { return }
            let letters = String(decoding: text[word].filter { !Self.isJoiner($0) }, as: UTF8.self)
            let stem = PorterStemmer.stem(letters.utf8.contains { $0 >= 0x80 } ? ExactWordMatcher.tokens(in: letters).joined()
                                                                               : letters.lowercased())
            if let match = stems.first(where: { $0.stem == stem }) { found.append((match.anchor, word.lowerBound..<end)) }
        }
        var words = IndexWords(text, from: start)
        var written: Range<Int>?
        while let word = words.next() {
            if let open = written, open.upperBound < word.bytes.lowerBound,
               text[open.upperBound..<word.bytes.lowerBound].allSatisfy(Self.isJoiner) {
                written = open.lowerBound..<word.bytes.upperBound
            } else {
                written.map(read)
                written = word.bytes
            }
        }
        written.map(read)
        return found
    }
}

private extension Array where Element == KeywordMatcher.Run {
    /// The runs, each once, in order.
    func uniqued() -> [KeywordMatcher.Run] {
        let inOrder = sorted { ($0.words.lowerBound, $0.words.upperBound) < ($1.words.lowerBound, $1.words.upperBound) }
        return inOrder.indices.filter { $0 == 0 || inOrder[$0] != inOrder[$0 - 1] }.map { inOrder[$0] }
    }
}

// MARK: - IndexWords

/// A text's words as the index's tokenizer divides them, one after another, read from its UTF-8.
///
/// `unicode61` keeps letters, numbers and private-use characters in a word, with the accents that follow them, and divides a
/// text at everything else. So *co-operate* is two words, *U.S.S.R.* four, and *F-84s* two.
///
/// Version history:
///   1.0 — row L185: initial implementation
struct IndexWords: Sequence, IteratorProtocol {

    /// One word of a text.
    struct Word: Equatable {
        /// Its place among the text's words, from 0.
        let place: Int
        /// Where it stands in the text.
        let bytes: Range<Int>
        /// Whether every letter of it is ASCII, as nearly every word of FRUS is.
        let isASCII: Bool

        /// The word as the index spells it before it's stemmed: lowercased, with its accents taken off.
        func spelling(in text: UnsafeBufferPointer<UInt8>) -> String {
            guard isASCII else {
                return ExactWordMatcher.tokens(in: String(decoding: text[bytes], as: UTF8.self)).joined()
            }
            return String(unsafeUninitializedCapacity: bytes.count) { letters in
                for index in 0..<bytes.count { letters[index] = IndexWords.lowercased(text[bytes.lowerBound + index]) }
                return bytes.count
            }
        }
    }

    private let text: UnsafeBufferPointer<UInt8>
    private var index: Int
    private var place = 0

    /// The words of `text`, from the byte at `start`, which must not fall inside a word.
    init(_ text: UnsafeBufferPointer<UInt8>, from start: Int = 0) {
        self.text = text
        index = start
    }

    /// The next word, or `nil` after the last.
    mutating func next() -> Word? {
        // On to a character that a word can open with.
        while true {
            guard index < text.count else { return nil }
            let byte = text[index]
            if byte < 0x80 {
                if Self.isASCIILetter(byte) { break }
                index += 1
            } else {
                let scalar = Self.scalar(in: text, at: index)
                if Self.kind(of: scalar.value) == .letter { break }
                index += scalar.length
            }
        }
        let start = index
        var isASCII = true
        while index < text.count {
            let byte = text[index]
            if byte < 0x80 {
                guard Self.isASCIILetter(byte) else { break }
                index += 1
            } else {
                let scalar = Self.scalar(in: text, at: index)
                guard Self.kind(of: scalar.value) != .other else { break }
                isASCII = false
                index += scalar.length
            }
        }
        defer { place += 1 }
        return Word(place: place, bytes: start..<index, isASCII: isASCII)
    }

    // MARK: Characters

    /// Whether `byte` is an ASCII letter or digit.
    @inline(__always)
    static func isASCIILetter(_ byte: UInt8) -> Bool { byte &- 0x30 < 10 || (byte | 0x20) &- 0x61 < 26 }

    /// `byte`, or its lowercase for an ASCII capital.
    @inline(__always)
    static func lowercased(_ byte: UInt8) -> UInt8 { byte &- 0x41 < 26 ? byte | 0x20 : byte }

    /// What the tokenizer makes of a character.
    enum Kind: Equatable {
        /// It opens a word or goes on with one: a letter, a number or a private-use character.
        case letter
        /// It goes on with a word, and opens none: an accent that follows its letter.
        case accent
        /// It ends a word.
        case other
    }

    /// The kinds of the characters up to the end of the CJK symbols, which hold nearly every character of the corpus that
    /// isn't ASCII, asked of each once.
    private static let kinds: [Kind] = (0..<0x3000).map { probedKind(of: $0) }

    /// What the tokenizer makes of the character `value`.
    static func kind(of value: UInt32) -> Kind {
        value < 0x3000 ? kinds[Int(value)] : probedKind(of: value)
    }

    /// What the tokenizer makes of the character that starts at the byte `index` of `text`.
    static func kind(in text: UnsafeBufferPointer<UInt8>, at index: Int) -> Kind {
        text[index] < 0x80 ? (isASCIILetter(text[index]) ? .letter : .other) : kind(of: scalar(in: text, at: index).value)
    }

    /// ``kind(of:)`` by the character's own category.
    private static func probedKind(of value: UInt32) -> Kind {
        switch Unicode.Scalar(value)?.properties.generalCategory {
        case .uppercaseLetter, .lowercaseLetter, .titlecaseLetter, .modifierLetter, .otherLetter, .decimalNumber, .letterNumber,
             .otherNumber, .privateUse:
            .letter
        case .nonspacingMark, .spacingMark, .enclosingMark:
            .accent
        default:
            .other
        }
    }

    /// The character that starts at `index`, whose first byte isn't ASCII, and how many bytes it has. A sequence that's no
    /// character is one byte of none.
    static func scalar(in text: UnsafeBufferPointer<UInt8>, at index: Int) -> (value: UInt32, length: Int) {
        let lead = UInt32(text[index])
        func continuation(_ offset: Int) -> UInt32? {
            guard index + offset < text.count, text[index + offset] & 0xC0 == 0x80 else { return nil }
            return UInt32(text[index + offset] & 0x3F)
        }
        if (0xC2...0xDF).contains(lead), let second = continuation(1) { return ((lead & 0x1F) << 6 | second, 2) }
        if (0xE0...0xEF).contains(lead), let second = continuation(1), let third = continuation(2) {
            return ((lead & 0x0F) << 12 | second << 6 | third, 3)
        }
        if (0xF0...0xF4).contains(lead), let second = continuation(1), let third = continuation(2), let fourth = continuation(3) {
            return ((lead & 0x07) << 18 | second << 12 | third << 6 | fourth, 4)
        }
        return (0xFFFD, 1)
    }
}
