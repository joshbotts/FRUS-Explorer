// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif
#if canImport(FTS5Store)
import FTS5Store
#endif
#if canImport(WordCloudKit)
import WordCloudKit
#endif

/// What a word of a cloud is searched for (row L194, the owner's answers 1017 and 1024), and the table of forms over the index's
/// own stems.
///
/// Version history:
///   1.0 — 2026-12-30: row L194
@Suite("L194: a cloud's word is searched in every form that the cloud counts, and a name as it's printed")
struct CloudWordSearchTests {

    private func query(_ term: String, _ lens: WordCloudLens = .allTerms, baseForms: Bool = true) -> String {
        CloudWordSearch.query(for: term, lens: lens, countsBaseForms: baseForms)
    }

    @Test("Say is searched with said, person with people and take with both of its forms, and another word as it stands")
    func everyForm() {
        #expect(query("say") == "say OR said" && query("person") == "person OR people" && query("send") == "send OR sent")
        #expect(query("take") == "take OR taken OR took", "the commonest first")
        #expect(query("leave") == "leave OR left" && query("far") == "far OR further" && query("less") == "less OR least")
        for word in ["embargo", "treaty", "proceed", "win", "life"] { #expect(query(word) == word) }
        #expect(query("late") == "late OR latest", "later is itself more often than it's a form of late")
        // The verbs' lens and the rest count base forms as All Terms does; the cloud's word can be a capital's.
        for lens in WordCloudLens.allCases where !lens.isEntity { #expect(query("say", lens) == "say OR said") }
        // Without dictionary forms, a device counts said as said.
        #expect(query("say", baseForms: false) == "say" && query("said", baseForms: false) == "said" && query("said") == "said")
    }

    @Test("A name of several words is a phrase, and a name of one word has no other form")
    func names() {
        for lens in WordCloudLens.allCases where lens.isEntity {
            #expect(query("West Berlin", lens) == "\"West Berlin\"")
            #expect(query("J. Edgar Hoover", lens) == "\"J. Edgar Hoover\"")
            #expect(query("Moscow", lens) == "Moscow")
            #expect(query("Lay", lens) == "Lay", "a person's name, and not the verb")
        }
        #expect(query("The \"Voice\" of America", .organizations) == "\"The  Voice  of America\"", "a phrase can't hold a mark of its own")
        // Search reads each as the one phrase, or as alternatives.
        #expect(FTS5InlineQueryParser.parse(query("West Berlin", .places)) != FTS5InlineQueryParser.parse("West Berlin"))
        #expect(FTS5InlineQueryParser.parse(query("take")) != FTS5InlineQueryParser.parse("take taken took"))
    }

    /// Each entry earns its place: the index keeps the form apart, so that a search for the base form misses it, and the query
    /// finds both. A form that the index already joins to its base would only lengthen the field.
    @Test("A search for each base form misses each of its other forms, and the cloud's search finds them all")
    func theTableIsOfFormsKeptApart() async throws {
        let table = CloudWordSearch.otherForms
        #expect(table.count > 200)
        #expect(table.allSatisfy { !$0.value.isEmpty && !$0.value.contains($0.key) && Set($0.value).count == $0.value.count })
        try await withAnalyticsTempDir { dir in
            let (pipeline, store) = try await makeAnalyticsPipeline(dir: dir)
            let words = Set(table.keys).union(table.values.joined()).sorted()
            // A document to a word, each named by its place in the list.
            let documents = words.enumerated().map { "<div type=\"document\" xml:id=\"w\($0)\"><head>1.</head><p>\($1)</p></div>" }
            try Data("<?xml version=\"1.0\"?><TEI><text><body>\(documents.joined())</body></text></TEI>".utf8)
                .write(to: dir.appendingPathComponent("volumes/words.xml"))
            try await pipeline.indexVolume("words")
            let search = SearchService(fts5Store: store, pipeline: pipeline)
            let places = Dictionary(uniqueKeysWithValues: words.enumerated().map { ($1, "words/w\($0)") })
            func found(_ query: String) async throws -> Set<String> {
                Set(try await search.matchKeys(parameters: SearchParameters(keywords: query)))
            }
            for (base, others) in table.sorted(by: { $0.key < $1.key }) {
                let alone = try await found(base)
                #expect(alone.contains(places[base] ?? ""), "\(base)")
                for other in others { #expect(!alone.contains(places[other] ?? ""), "a search for \(base) finds \(other) already") }
                let every = try await found(query(base))
                #expect(([base] + others).allSatisfy { every.contains(places[$0] ?? "") }, "\(query(base))")
            }
        }
    }
}
