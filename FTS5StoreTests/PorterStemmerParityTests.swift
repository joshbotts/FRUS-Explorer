// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif
@testable import FTS5Store

/// The Swift stemmer gives SQLite's answer, word for word, asked of SQLite's own tokenizer as the tests run (row L185).
///
/// `PorterStemmer` finds, in a document's text, the words that a search found, so it has to read a word as the index did. Until
/// row L185 it was a version of its own, and gave 3,520 of the 337,565 different words of FRUS another stem: *statement* had
/// *state*'s, so a search for one highlighted the other. Nothing compared the two over more than a dozen words.
///
/// Version history:
///   1.0 — 2026-12-28 (row L185): initial implementation
@Suite("The Swift stemmer is SQLite's (row L185)")
struct PorterStemmerParityTests {

    // MARK: - SQLite's tokenizer

    /// SQLite's `porter unicode61`, which builds the index and reads every query, asked directly.
    private final class IndexTokenizer {
        private var database: OpaquePointer?
        private var tokenizer = fts5_tokenizer()
        private var instance: OpaquePointer?

        init() throws {
            try #require(sqlite3_open(":memory:", &database) == SQLITE_OK)
            var statement: OpaquePointer?
            try #require(sqlite3_prepare_v2(database, "SELECT fts5(?1)", -1, &statement, nil) == SQLITE_OK)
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
            let found = try #require(api)
            let find = try #require(found.pointee.xFindTokenizer)
            var userData: UnsafeMutableRawPointer?
            try #require(find(found, "porter", &userData, &tokenizer) == SQLITE_OK)
            let create = try #require(tokenizer.xCreate)
            var instance: OpaquePointer?
            let created = "unicode61".withCString { under -> Int32 in
                var arguments: [UnsafePointer<CChar>?] = [under]
                return arguments.withUnsafeMutableBufferPointer { create(userData, $0.baseAddress, 1, &instance) }
            }
            try #require(created == SQLITE_OK)
            self.instance = instance
        }

        deinit {
            tokenizer.xDelete?(instance)
            sqlite3_close(database)
        }

        /// The stems the index would hold `text` by, in order.
        func stems(of text: String) -> [String] {
            var found: [String] = []
            var text = text
            withUnsafeMutablePointer(to: &found) { found in
                text.withUTF8 { bytes in
                    bytes.withMemoryRebound(to: CChar.self) { characters in
                        _ = tokenizer.xTokenize?(instance, found, FTS5_TOKENIZE_DOCUMENT, characters.baseAddress,
                                                 Int32(characters.count)) { found, _, token, count, _, _ in
                            guard let found, let token else { return SQLITE_ERROR }
                            let bytes = UnsafeRawBufferPointer(start: token, count: Int(count))
                            found.assumingMemoryBound(to: [String].self).pointee.append(String(decoding: bytes, as: UTF8.self))
                            return SQLITE_OK
                        }
                    }
                }
            }
            return found
        }
    }

    /// The words of `words` that the two read differently, as sentences for a failure.
    private static func differences(over words: some Sequence<String>) throws -> [String] {
        let index = try IndexTokenizer()
        return words.compactMap { word in
            let mine = PorterStemmer.stem(word), theirs = index.stems(of: word)
            return theirs == [mine] ? nil : "\(word): \(mine) here, \(theirs.joined(separator: " ")) in the index"
        }
    }

    // MARK: - The tests

    @Test("The words that were read as others have stems of their own, and their own forms share them")
    func theWordsThatWereReadAsOthers() throws {
        for (word, other) in [("statement", "state"), ("alliance", "allied"), ("settlement", "settle"), ("movement", "move"),
                              ("argument", "argue"), ("creation", "create"), ("element", "el"), ("appeal", "app"),
                              ("goes", "go"), ("does", "do")] {
            #expect(PorterStemmer.stem(word) != PorterStemmer.stem(other), "\(word) is read as \(other) again")
        }
        for (word, form) in [("statement", "statements"), ("alliance", "alliances"), ("document", "documentation"),
                             ("possible", "possibly"), ("receive", "received"), ("special", "specially")] {
            #expect(PorterStemmer.stem(word) == PorterStemmer.stem(form), "\(form) is no form of \(word) any more")
        }
        #expect(PorterStemmer.stem("alliance") == "allianc" && PorterStemmer.stem("statement") == "statement")
    }

    /// Every ending the steps look for, on beginnings of each kind that their conditions tell apart: with no vowel, with one
    /// and none after it, with a *y* in each place, and with one, two and three measures. Then each pair of endings, since what one
    /// step leaves is what the next reads.
    @Test("Every ending, and every two of them, on beginnings of every kind")
    func everyEnding() throws {
        let beginnings = ["", "a", "b", "y", "tr", "be", "ay", "by", "eye", "syz", "cat", "hop", "box", "tow", "play", "agree", "fall",
                          "hiss", "fizz", "relat", "motor", "happi", "communic", "controll", "univers", "oao"]
        let endings = ["s", "es", "ies", "sses", "ss", "eed", "ed", "ing", "at", "bl", "iz", "ll", "ss", "zz", "tt", "y", "e", "l",
                       "ational", "tional", "enci", "anci", "izer", "logi", "bli", "abli", "alli", "entli", "eli", "ousli", "ization",
                       "ation", "ator", "alism", "iveness", "fulness", "ousness", "aliti", "iviti", "biliti",
                       "ical", "ness", "icate", "iciti", "ful", "ative", "alize",
                       "al", "ance", "ence", "er", "ic", "able", "ible", "ant", "ement", "ment", "ent", "ion", "sion", "tion", "ou",
                       "ism", "ate", "iti", "ous", "ive", "ize"]
        var words = Set<String>()
        for beginning in beginnings {
            for ending in endings {
                words.insert(beginning + ending)
                for second in endings { words.insert(beginning + ending + second) }
            }
        }
        #expect(words.count > 100_000, "only \(words.count) words: the sweep is no longer broad")
        let differences = try Self.differences(over: words)
        #expect(differences.isEmpty, "\(differences.count) of \(words.count) words: \(differences.sorted().prefix(20))")
        // Each ending is taken off or changed in some word, so that none of them is in the list for nothing. The ones left out
        // are what *-ed* and *-ing* leave behind, which the next pair of endings reaches.
        for ending in endings where !["ss", "zz", "tt", "at", "bl", "iz", "ll", "l"].contains(ending) {
            #expect(beginnings.contains { !PorterStemmer.stem($0 + ending).hasSuffix(ending) }, "no beginning loses -\(ending)")
        }
    }

    @Test("Words too short or too long for the steps, numbers, and words with letters that aren't English")
    func wordsTheStepsPassBy() throws {
        let long = String(repeating: "abab", count: 20)
        var words = ["a", "is", "as", "by", "us", "ass", "yes", "1947", "38th", "84s", "f84s", "10ed", "gomułka", "łodzing", "søknads"]
        for length in 60...68 { words += [String(long.prefix(length - 3)) + "ing", String(long.prefix(length - 1)) + "s"] }
        let differences = try Self.differences(over: words)
        #expect(differences.isEmpty, "\(differences)")
    }

    /// The words the app's own word counts are made of: the series' commonest.
    @Test("The commonest words of the series, from the app's own files")
    func wordsOfTheSeries() throws {
        let resources = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("FRUSExplorer/Resources")
        let file = try JSONSerialization.jsonObject(
            with: Data(contentsOf: resources.appendingPathComponent("keyness-baseline-printed.json"))) as? [String: Any]
        let lenses = try #require(file?["lenses"] as? [String: [String: Any]])
        let terms = lenses.values.compactMap { $0["terms"] as? [String: Any] }.flatMap(\.keys)
        // As the tokenizer hands each on: one word, lowercased, with no accent.
        let words = Set(terms.flatMap(ExactWordMatcher.tokens(in:)))
        #expect(words.count > 10_000, "only \(words.count) words of the series: has the file's shape changed?")
        let differences = try Self.differences(over: words)
        #expect(differences.isEmpty, "\(differences.count) of \(words.count) words: \(differences.sorted().prefix(20))")
    }
}
