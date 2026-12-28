// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

// MARK: - FTS5MatchExpression

/// Reads the phrases of a rendered MATCH expression, and renders the expression again with some of them true of no
/// document (#2321).
///
/// It reads the expression and not the query a reader typed, so it finds a phrase wherever the parser put it: typed in
/// quotation marks, carried in a structured field, inside a `NEAR(…)` or a group, or under `OR` or `NOT`. Every term the
/// parser and ``FTS5Query`` render is a quoted string, so a scan for those is the whole of it.
///
/// Version history:
///   1.0 — 2026-12-22 (row L170, #2321): initial implementation
///   1.1 — 2026-12-28 (row L185): ``terms(in:)``, every quoted term, for the scan that finds a search's words in a text
public enum FTS5MatchExpression {

    /// A quoted term that the index reads as two words or more, and so matches where they stand one after another: a
    /// phrase, and a word the tokenizer divides, such as `co-operate` or `U.S.S.R.`.
    public struct Phrase: Hashable, Sendable {
        /// The term as the expression quotes it, between its quotation marks.
        public let text: String
        /// Whether a `*` follows it, so that its last word is only the beginning of one.
        public let isPrefix: Bool
        /// Its words, as the tokenizer divides them. Each can be quoted as a term of its own.
        public let words: [String]

        /// The phrase as an expression writes it, its `*` included.
        public var rendered: String { "\"\(text)\"" + (isPrefix ? "*" : "") }
    }

    /// A word that stands in no document: four private-use characters, which the tokenizer keeps in a word as it keeps
    /// letters.
    static let wordInNoDocument = "\u{E000}\u{E001}\u{E002}\u{E003}"

    /// The quoted terms of `expression`, in the order it has them: a phrase's words, or a word by itself.
    ///
    /// - Parameter expression: A MATCH expression, or one operand of it (`ParsedOperand.rendered`).
    /// - Returns: Its terms, one it gives twice both times.
    public static func terms(in expression: String) -> [Phrase] {
        terms(of: expression).map { $0.phrase(in: expression) }
    }

    /// The phrases of `expression`, each once, in the order it has them.
    ///
    /// - Parameter expression: A MATCH expression, as `FTS5InlineQueryParser` or ``FTS5Query`` renders one.
    /// - Returns: Its phrases; none for an expression of single words.
    public static func phrases(in expression: String) -> [Phrase] {
        var found: [Phrase] = []
        var seen = Set<Phrase>()
        for term in terms(of: expression) {
            let phrase = term.phrase(in: expression)
            if phrase.words.count > 1, seen.insert(phrase).inserted { found.append(phrase) }
        }
        return found
    }

    /// `expression` with each of `phrases` replaced by a word that stands in no document, so that each of them is false of
    /// every document and the rest of the expression means what it did.
    ///
    /// The database still decides what follows from that, by its own rules: an `AND` with the phrase then matches
    /// nothing, an `OR` rests on its other side, a `NOT` leaves nothing out, and a `NEAR(…)` that names it finds nothing.
    /// A row's `bm25` loses what the phrase gave it and keeps the rest, since a word with no occurrence adds nothing.
    ///
    /// - Parameters:
    ///   - expression: The expression.
    ///   - phrases: Phrases of it, as ``phrases(in:)`` gives them.
    /// - Returns: The expression, which is `expression` itself when it holds none of them.
    public static func expression(_ expression: String, withNoDocumentHolding phrases: Set<Phrase>) -> String {
        var rendered = ""
        var copied = expression.startIndex
        for term in terms(of: expression) where phrases.contains(term.phrase(in: expression)) {
            rendered += expression[copied..<term.text.lowerBound] + wordInNoDocument
            copied = term.text.upperBound
        }
        return rendered + expression[copied...]
    }

    // MARK: - Scanning

    /// One quoted string of an expression.
    private struct Term {
        /// What stands between its quotation marks.
        let text: Range<String.Index>
        /// Whether a `*` follows its closing mark.
        let isPrefix: Bool

        func phrase(in expression: String) -> Phrase {
            let text = String(expression[self.text])
            return Phrase(text: text, isPrefix: isPrefix, words: FTS5InlineQueryParser.indexWords(of: text))
        }
    }

    /// The quoted strings of `expression`, in order. Two marks together inside one stand for a mark, as SQL writes it.
    private static func terms(of expression: String) -> [Term] {
        var found: [Term] = []
        var index = expression.startIndex
        while let opening = expression[index...].firstIndex(of: "\"") {
            let start = expression.index(after: opening)
            var end = start
            while let mark = expression[end...].firstIndex(of: "\"") {
                let next = expression.index(after: mark)
                guard next < expression.endIndex, expression[next] == "\"" else {
                    end = mark
                    break
                }
                end = expression.index(after: next)
            }
            // An unclosed string, which no renderer writes and SQLite refuses, ends the scan.
            guard end < expression.endIndex, expression[end] == "\"" else { return found }
            let after = expression.index(after: end)
            let star = expression[after...].first { $0 != " " } == "*"
            found.append(Term(text: start..<end, isPrefix: star))
            index = after
        }
        return found
    }
}
