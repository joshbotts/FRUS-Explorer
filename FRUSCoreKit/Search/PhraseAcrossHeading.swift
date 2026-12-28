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
// The package builds FTS5Store as a module of its own; Xcode compiles it into the app.
#if canImport(FTS5Store)
import FTS5Store
#endif

// MARK: - PhraseAcrossHeading

/// Finds the documents that hold a phrase only across an end of their heading, which a search leaves the phrase out of
/// (#2321, decision 1142).
///
/// ## What it mends
/// `body_text` holds a document's source note, heading, dateline and text run together, and the index numbers its words in
/// order and passes over punctuation. So the last word printed before a heading and the heading's first were neighbours,
/// and so were the heading's last and the first printed after it. "Long telegram" found 13 telegrams headed *The
/// Secretary of State to Minister Long*, with *[Telegram]* printed next, and "telegram the secretary of state" 22,308
/// documents whose source note ends in *Telegram*.
///
/// ## The rule
/// A phrase counts only where it stands whole: before the heading, inside it or after it. A word that the index divides
/// (`co-operate`) is a phrase to it, and follows the rule too. A `NEAR(…)` counts the words between, and goes on
/// counting them across a heading's end; a phrase inside one follows the rule.
///
/// The rule doesn't reach a phrase that runs from one sentence into the next or into a footnote's text, or across the
/// heading of an enclosure. Nor does it reach a document whose heading can't be placed in its text
/// (``range(of:in:after:before:)``), which matches as it did.
///
/// ## How few documents are read
/// A match crosses an end of the heading only where the word at that end is one of the phrase's. So
/// ``expression(finding:)`` has the index pick the documents whose heading has one of those words. The function
/// then reads from the index alone where each match and each of those words stands: a match in a column of its own, the
/// heading's, the dateline's or the source note's, is whole, and settles it. It reads the text of the few documents that
/// are left.
///
/// The index's own tokenizer says where the heading's words begin and end, so nothing here folds or stems a word.
///
/// Version history:
///   1.0 — 2026-12-22 (row L170): initial implementation
///   1.1 — 2026-12-28 (row L185): ``crosses(_:anEndOf:)`` and ``headingWords(in:header:sourceNote:dateline:)``, by which the
///          passages, the concordance and Collocates keep the rule too
enum PhraseAcrossHeading {

    /// The SQL function's name, an auxiliary function of FTS5's.
    static let functionName = "frus_across_heading"

    /// The statement that finds the documents holding a phrase only across an end of their heading. It binds
    /// ``expression(finding:)``.
    static let statement = """
        SELECT rowid FROM frus_documents WHERE frus_documents MATCH ? AND \(functionName)(frus_documents) = 1
        """

    /// The expression that picks the documents to look at for `phrase`: those that hold it, and whose heading has a word
    /// with which a match could cross one of its ends. `nil` where none can, as for "of the".
    ///
    /// - **Across the heading's end,** the heading's last word is one of the phrase's, and not its last.
    /// - **Across its start,** the heading's first word is one of the phrase's (`^`), and not its first, and the line before
    ///   the heading ends in the word before that one.
    ///
    /// FTS5 can hold a word to the start of a column and not to its end, so the function checks which word is the last.
    ///
    /// ``register(on:)``'s function knows the terms by their order: the heading's words, and the phrase last.
    ///
    /// FTS5 keeps one list of places for a word, whatever the column, and reads it again wherever an expression repeats
    /// the word. For a phrase of common words that is most of the time. So the phrase is asked for once, in any column, and
    /// the function says which column each match is in; and *the* and the other words of ``wordsNoLineEndsIn`` are not asked
    /// for in the heading where they could tell nothing.
    ///
    /// - Parameter phrase: A phrase of the search's expression.
    /// - Returns: A MATCH expression for `frus_documents`, or `nil`.
    static func expression(finding phrase: FTS5MatchExpression.Phrase) -> String? {
        let words = phrase.words
        let last = words.count - 1
        func term(_ index: Int) -> String { "\"\(words[index])\"" + (index == last && phrase.isPrefix ? "*" : "") }
        var terms: [String] = []
        for ending in 0..<last where !wordsNoLineEndsIn.contains(words[ending].lowercased()) {
            terms.append(term(ending))
        }
        for opening in 1...last where !wordsNoLineEndsIn.contains(words[opening - 1].lowercased())
            && !wordsNoHeadingOpensWith.contains(words[opening].lowercased()) {
            terms.append("^ " + term(opening))
        }
        guard !terms.isEmpty else { return nil }
        return "{header} : (\(terms.joined(separator: " OR "))) AND \(phrase.rendered)"
    }

    /// Common words that no heading ends in, and no line before one. Counted over the full index at version 81
    /// (2026-12-22, 321,742 headings), but for six documents where a source note breaks off or a heading was cut short after
    /// *of*, *to* or *in*. A phrase that crosses there goes on matching those six.
    static let wordsNoLineEndsIn: Set<String> = [
        "an", "and", "by", "for", "from", "in", "of", "on", "or", "that", "the", "to",
    ]

    /// Common words that no heading opens with, by the same count.
    static let wordsNoHeadingOpensWith: Set<String> = ["and", "for", "of", "on", "or", "that"]

    // MARK: - The SQL function

    /// Registers ``functionName`` on `handle`.
    ///
    /// A failure isn't fatal here, as for `frus_exact_word`: the first search for a phrase then fails with "no such
    /// function" and says so, where a search that went on without the rule would give a wrong answer and say nothing.
    static func register(on handle: OpaquePointer) {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(handle, "SELECT fts5(?1)", -1, &statement, nil) == SQLITE_OK else { return }
        defer { sqlite3_finalize(statement) }
        var api: UnsafeMutablePointer<fts5_api>?
        // SQLite keeps this name's address and compares it as the statement runs, so it must be the literal's own.
        let pointerName = StaticString("fts5_api_ptr")
        withUnsafeMutablePointer(to: &api) { destination in
            pointerName.utf8Start.withMemoryRebound(to: CChar.self, capacity: pointerName.utf8CodeUnitCount + 1) { name in
                _ = sqlite3_bind_pointer(statement, 1, destination, name, nil)
                _ = sqlite3_step(statement)
            }
        }
        guard let api, let create = api.pointee.xCreateFunction else { return }
        _ = create(api, functionName, nil, { extensionAPI, cursor, context, _, _ in
            guard let extensionAPI, let cursor else {
                sqlite3_result_int(context, 0)
                return
            }
            do {
                let isAcross = try Match(api: extensionAPI.pointee, cursor: cursor).standsOnlyAcrossTheHeading()
                sqlite3_result_int(context, isAcross ? 1 : 0)
            } catch let error as Match.Failure {
                sqlite3_result_error_code(context, error.code)
            } catch {
                sqlite3_result_error_code(context, SQLITE_ERROR)
            }
        }, nil)
    }

    /// One document that ``expression(finding:)`` matched, read through FTS5's extension API.
    private struct Match {
        let api: Fts5ExtensionApi
        let cursor: OpaquePointer

        /// An error of SQLite's, which the statement then fails with.
        struct Failure: Error {
            let code: Int32
        }

        /// The columns' places in the table.
        private static let header = column(.header)
        private static let dateline = column(.dateline)
        private static let sourceNote = column(.sourceNote)
        private static let bodyText = column(.bodyText)

        private static func column(_ column: FTS5Column) -> Int32 {
            Int32(FTS5Schema.frusDocuments.columns.firstIndex(of: column) ?? 0)
        }

        /// Whether every place the phrase stands in the document's text runs across an end of its heading.
        func standsOnlyAcrossTheHeading() throws -> Bool {
            // The expression's terms: the words asked of the heading, then the phrase.
            let phrase = api.xPhraseCount(cursor) - 1
            let length = Int(api.xPhraseSize(cursor, phrase))
            guard phrase > 0, length > 1 else { return false }
            let matches = try places(of: phrase)
            // FTS5 gives a row's matches in the order of its columns, and the text is the last of those it indexes.
            guard let first = matches.first, first.column == Self.bodyText else { return false }
            // A match can cross only where a word asked of the heading is its first or its last.
            var headingLength: Int32 = 0
            try check(api.xColumnSize(cursor, Self.header, &headingLength))
            let canCross = try (0..<phrase).contains { number in
                try places(of: number).contains { $0.word == 0 || $0.word == Int(headingLength) - 1 }
            }
            guard canCross else { return false }
            // An end of the heading is crossed at most once for each of the phrase's words but one, so of more matches than
            // that at the two ends, one stands whole.
            guard matches.count <= 2 * (length - 1), let heading = try headingWords() else { return false }
            return matches.allSatisfy { PhraseAcrossHeading.crosses($0.word..<($0.word + length), anEndOf: heading) }
        }

        /// Where the expression's term `number` stands in the row: the column, and the place of its first word there.
        private func places(of number: Int32) throws -> [(column: Int32, word: Int)] {
            var found: [(column: Int32, word: Int)] = []
            var iterator = Fts5PhraseIter()
            var column: Int32 = 0
            var offset: Int32 = 0
            try check(api.xPhraseFirst(cursor, number, &iterator, &column, &offset))
            while column >= 0 {
                found.append((column, Int(offset)))
                api.xPhraseNext(cursor, &iterator, &column, &offset)
            }
            return found
        }

        /// The places of the heading's words in the document's text, or `nil` where the heading can't be placed there.
        private func headingWords() throws -> Range<Int>? {
            let text = try bytes(of: Self.bodyText)
            guard let bytes = PhraseAcrossHeading.range(
                of: String(decoding: try bytes(of: Self.header), as: UTF8.self), in: text,
                after: try bytes(of: Self.sourceNote), before: try bytes(of: Self.dateline)) else { return nil }
            var count = WordCount(heading: bytes)
            // The tokenizer reads no further than the first word after the heading, where the callback stops it.
            let code = withUnsafeMutablePointer(to: &count) { count in
                text.withMemoryRebound(to: CChar.self) { text in
                    api.xTokenize(cursor, text.baseAddress, Int32(text.count), count) { count, flags, _, _, start, end in
                        guard flags & FTS5_TOKEN_COLOCATED == 0,
                              let count = count?.assumingMemoryBound(to: WordCount.self) else { return SQLITE_OK }
                        return count.pointee.add(Int(start)..<Int(end)) ? SQLITE_OK : SQLITE_DONE
                    }
                }
            }
            if code != SQLITE_DONE { try check(code) }
            return count.headingWords
        }

        /// A column's text in the row, as UTF-8; empty for none.
        private func bytes(of column: Int32) throws -> UnsafeBufferPointer<UInt8> {
            var text: UnsafePointer<CChar>?
            var count: Int32 = 0
            try check(api.xColumnText(cursor, column, &text, &count))
            guard let text, count > 0 else { return UnsafeBufferPointer(start: nil, count: 0) }
            return UnsafeBufferPointer(start: UnsafeRawPointer(text).assumingMemoryBound(to: UInt8.self), count: Int(count))
        }

        private func check(_ code: Int32) throws {
            if code != SQLITE_OK { throw Failure(code: code) }
        }
    }

    /// Counts a text's words as the tokenizer gives them, to say which of them are the heading's.
    private struct WordCount {
        /// The heading's bytes in the text.
        let heading: Range<Int>
        private var words = 0
        private var first: Int?
        private var last: Int?
        /// Whether an end of the heading falls inside a word, so that what was found is no heading.
        private var dividesAWord = false

        init(heading: Range<Int>) { self.heading = heading }

        /// Counts the word at `bytes`, and returns whether to go on.
        mutating func add(_ bytes: Range<Int>) -> Bool {
            if bytes.lowerBound >= heading.upperBound { return false }
            if bytes.lowerBound < heading.lowerBound, bytes.upperBound > heading.lowerBound { dividesAWord = true }
            if bytes.upperBound > heading.upperBound { dividesAWord = true }
            if bytes.lowerBound >= heading.lowerBound {
                if first == nil { first = words }
                last = words
            }
            words += 1
            return true
        }

        /// The places of the heading's words, or `nil` for a heading of none.
        var headingWords: Range<Int>? {
            guard !dividesAWord, let first, let last else { return nil }
            return first..<(last + 1)
        }
    }

    // MARK: - The rule over a text

    /// Whether a phrase that stands at `phrase` runs across an end of the heading at `heading`: both in words, or both in
    /// bytes.
    static func crosses(_ phrase: Range<Int>, anEndOf heading: Range<Int>) -> Bool {
        (phrase.lowerBound < heading.lowerBound && phrase.upperBound > heading.lowerBound)
            || (phrase.lowerBound < heading.upperBound && phrase.upperBound > heading.upperBound)
    }

    /// Where a document's heading stands in its text, for a scan of the text that must leave out what the search leaves out
    /// (row L185, ``KeywordMatcher``): as UTF-8 offsets, from its first word to its last, or `nil` where the text doesn't show
    /// it for certain or an end of it falls inside a word. The function above asks the same of the index's own words.
    ///
    /// - Parameters:
    ///   - text: The document's text, as `body_text` stores it.
    ///   - header: Its heading, as `document_cache.header` stores it.
    ///   - sourceNote: Its source note, where it has one.
    ///   - dateline: Its dateline, where it has one.
    static func headingWords(in text: UnsafeBufferPointer<UInt8>, header: String, sourceNote: String?,
                             dateline: String?) -> Range<Int>? {
        var sourceNote = sourceNote ?? "", dateline = dateline ?? ""
        let heading = sourceNote.withUTF8 { sourceNote in
            dateline.withUTF8 { range(of: header, in: text, after: sourceNote, before: $0) }
        }
        guard let heading else { return nil }
        var words = IndexWords(text)
        while let word = words.next(), word.bytes.lowerBound < heading.upperBound {
            if crosses(word.bytes, anEndOf: heading) { return nil }
        }
        return heading
    }

    // MARK: - Placing the heading

    /// How far into a text, after its source note, a heading is looked for: a line or two can stand between them
    /// (*[Extract.]*, *No. 371.*, a dateline). Further on, the same words are more likely a sentence's.
    static let furthestStart = 1_000

    /// Where `heading` stands in a document's stored text, as UTF-8 offsets from its first word to its last, or `nil` where
    /// the text doesn't show it for certain.
    ///
    /// A heading is stored without the footnotes set in it, and the text has each footnote where its number is printed. So
    /// a heading can stand in the text in two parts, with a footnote between them, as it does in some 860 of the full
    /// index's 321,742. The first part is then the longest opening run of the heading that the text has. The rest is looked for
    /// between there and the dateline, and is taken only if it stands there once, since a footnote can repeat it: *Copy
    /// transmitted to the Secretary of State by…*
    ///
    /// - Parameters:
    ///   - heading: The document's heading, as `document_cache.header` stores it.
    ///   - text: The document's text, as `body_text` stores it.
    ///   - sourceNote: Its source note, which the text of most documents before 1955 opens with; empty for none.
    ///   - dateline: Its dateline, which follows the heading; empty for none.
    /// - Returns: The heading's place, or `nil`.
    static func range(of heading: String, in text: UnsafeBufferPointer<UInt8>,
                      after sourceNote: UnsafeBufferPointer<UInt8>,
                      before dateline: UnsafeBufferPointer<UInt8>) -> Range<Int>? {
        // The marks at its ends are no part of its words, and one can stand after a footnote (*…of August 20¹.*).
        let words = Array(FTS5InlineQueryParser.trimmingTokenizerSeparators(heading).utf8)
        guard let firstByte = words.first, words.count <= text.count else { return nil }
        let opening = !sourceNote.isEmpty && has(sourceNote, at: 0, of: text) ? sourceNote.count : 0
        let furthest = opening + furthestStart

        return words.withUnsafeBufferPointer { words in
            if let start = firstPlace(of: words, in: text, from: opening) {
                return start <= furthest ? start..<(start + words.count) : nil
            }
            // In two parts: its longest opening run, back to the end of a word.
            var run = 0..<0
            for start in opening..<min(furthest + 1, text.count) where text[start] == firstByte {
                var length = 0
                while length < words.count, start + length < text.count, text[start + length] == words[length] { length += 1 }
                while length > 0, length < words.count, isInsideAWord(words, at: length) { length -= 1 }
                if length > run.count { run = start..<(start + length) }
            }
            guard !run.isEmpty else { return nil }
            var rest = run.count
            while rest < words.count, words[rest] == UInt8(ascii: " ") { rest += 1 }
            guard rest < words.count else { return nil }
            let remainder = UnsafeBufferPointer(rebasing: words[rest...])
            let end = dateline.isEmpty ? nil : firstPlace(of: dateline, in: text, from: run.upperBound)
            let front = UnsafeBufferPointer(rebasing: text[..<(end ?? min(run.upperBound + 2 * furthestStart, text.count))])
            guard let place = firstPlace(of: remainder, in: front, from: run.upperBound),
                  firstPlace(of: remainder, in: front, from: place + 1) == nil else { return nil }
            return run.lowerBound..<(place + remainder.count)
        }
    }

    /// Whether `index` falls between two bytes of one word of `text`. A byte that isn't ASCII counts as a letter's.
    private static func isInsideAWord(_ text: UnsafeBufferPointer<UInt8>, at index: Int) -> Bool {
        func isWordByte(_ byte: UInt8) -> Bool {
            byte >= 0x80 || byte &- 0x30 < 10 || (byte | 0x20) &- 0x61 < 26
        }
        return isWordByte(text[index - 1]) && isWordByte(text[index])
    }

    /// Whether `piece` stands in `text` at `index`.
    private static func has(_ piece: UnsafeBufferPointer<UInt8>, at index: Int, of text: UnsafeBufferPointer<UInt8>) -> Bool {
        guard index + piece.count <= text.count, let text = text.baseAddress, let start = piece.baseAddress else { return false }
        return memcmp(text + index, start, piece.count) == 0
    }

    /// The first place `piece` stands in `text` from `index`, or `nil`.
    private static func firstPlace(of piece: UnsafeBufferPointer<UInt8>, in text: UnsafeBufferPointer<UInt8>,
                                   from index: Int) -> Int? {
        guard let first = piece.first else { return nil }
        var index = index
        while index + piece.count <= text.count {
            guard let base = text.baseAddress,
                  let found = memchr(base + index, Int32(first), text.count - piece.count - index + 1) else { return nil }
            index = UnsafeRawPointer(base).distance(to: UnsafeRawPointer(found))
            if has(piece, at: index, of: text) { return index }
            index += 1
        }
        return nil
    }
}
