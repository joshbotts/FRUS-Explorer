// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
@testable import FTS5Store

/// What ``FTS5MatchExpression`` reads in an expression as the parser renders it, and how it takes a phrase out (#2321).
///
/// Version history:
///   1.0 — 2026-12-22 (row L170): initial implementation
@Suite("FTS5MatchExpression — an expression's phrases, and the expression without them")
struct FTS5MatchExpressionTests {

    private func phrases(_ query: String, structured: StructuredQueryParts = .none) throws -> [String] {
        let expression = try #require(FTS5InlineQueryParser.parse(query, structured: structured))
        return FTS5MatchExpression.phrases(in: expression).map { "\($0.rendered) \($0.words)" }
    }

    @Test("Each phrase is found once, wherever the query has it, and a word of one part is none")
    func findsThePhrases() throws {
        #expect(try phrases("telegram") == [])
        #expect(try phrases("telegram OR negoti* -kennan") == [])
        #expect(try phrases("\"long telegram\"") == [#""long telegram" ["long", "telegram"]"#])
        #expect(try phrases("\"long telegram\" kennan OR \"long telegram\" -(\"x article\" OR moscow)")
                == [#""long telegram" ["long", "telegram"]"#, #""x article" ["x", "article"]"#])
        #expect(try phrases("NEAR(\"military guarantee\" europe, 30)") == [#""military guarantee" ["military", "guarantee"]"#])
        // The index divides these as it divides a phrase.
        #expect(try phrases("co-operate U.S.S.R.") == [#""co-operate" ["co", "operate"]"#, #""u.s.s.r" ["u", "s", "s", "r"]"#])
        #expect(try phrases("co-oper*") == [#""co-oper"* ["co", "oper"]"#])
        #expect(try phrases("chargé d’affaires") == [#""d’affaires" ["d", "affaires"]"#])
        #expect(try phrases("kennan", structured: StructuredQueryParts(phrase: "cold war", excludedTerms: ["hot war"]))
                == [#""cold war" ["cold", "war"]"#, #""hot war" ["hot", "war"]"#])
        #expect(FTS5MatchExpression.phrases(in: "{summary_text}:\"a b\" AND \"say \"\"no\"\" now\"").map(\.words)
                == [["a", "b"], ["say", "no", "now"]])
        #expect(FTS5MatchExpression.phrases(in: "\"never closed").isEmpty)
    }

    @Test("A phrase taken out leaves the rest of the expression as it was, in every place it stood")
    func takesAPhraseOut() throws {
        let nowhere = "\"\(FTS5MatchExpression.wordInNoDocument)\""
        let expression = try #require(FTS5InlineQueryParser.parse("\"long telegram\" kennan OR NEAR(\"long telegram\" moscow, 5) -\"x article\""))
        let found = FTS5MatchExpression.phrases(in: expression)
        #expect(found.count == 2)
        let first = FTS5MatchExpression.expression(expression, withNoDocumentHolding: [found[0]])
        #expect(first == expression.replacingOccurrences(of: "\"long telegram\"", with: nowhere))
        #expect(FTS5MatchExpression.expression(expression, withNoDocumentHolding: Set(found))
                == first.replacingOccurrences(of: "\"x article\"", with: nowhere))
        #expect(FTS5MatchExpression.expression(expression, withNoDocumentHolding: []) == expression)
        #expect(FTS5MatchExpression.expression("\"co-oper\"* OR \"co-oper\"", withNoDocumentHolding: [
            FTS5MatchExpression.Phrase(text: "co-oper", isPrefix: true, words: ["co", "oper"]),
        ]) == nowhere + "* OR \"co-oper\"", "the same words with and without a star are two phrases")
    }

    /// The database decides what a phrase's absence means, so what it says of each kind of expression is held here.
    @Test("With a phrase true of no document, AND and NEAR find nothing, OR rests on its other side, and NOT leaves nothing out")
    func whatTheDatabaseMakesOfIt() async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FTS5MatchExpression-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = try FTS5Store(databaseURL: dir.appendingPathComponent("test.db"), schema: FTS5Schema(
            tableName: "texts", columns: [.documentId, .volumeId, .documentNumber, .header, .dateline, .sourceNote, .bodyText,
                                          .subjectTagIds, .userTagIds, .isEditorialNote]))
        for (id, text) in [("d1", "the long telegram from kennan"), ("d2", "a note from kennan"), ("d3", "the long telegram again")] {
            try await store.insert(document: FTS5Document(id: id, volumeId: "v", header: id, bodyText: text))
        }
        func found(_ query: String) async throws -> [String] {
            let expression = try #require(FTS5InlineQueryParser.parse(query))
            let without = FTS5MatchExpression.expression(expression, withNoDocumentHolding: Set(FTS5MatchExpression.phrases(in: expression)))
            return try await store.search(query: FTS5Query(keywordExpression: without), limit: 10, offset: 0).map(\.documentId).sorted()
        }
        #expect(try await found("\"long telegram\"") == [])
        #expect(try await found("\"long telegram\" kennan") == [])
        #expect(try await found("\"long telegram\" OR kennan") == ["d1", "d2"])
        #expect(try await found("kennan -\"long telegram\"") == ["d1", "d2"])
        #expect(try await found("NEAR(\"long telegram\" kennan, 10)") == [])
        #expect(try await found("kennan -(\"long telegram\" OR note)") == ["d1"])
        #expect(try await found("long-tele*") == [])
    }
}
