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

// MARK: - OccurrenceAvailabilityTests

/// Which query shapes can be counted by occurrence — the classification that decides whether a
/// number is shown at all.
///
/// Every unavailable case is a shape where an instance-mode count would be *wrong rather than
/// missing*, so the classification is the correctness boundary, not a convenience.
@Suite("Occurrence availability")
struct OccurrenceAvailabilityTests {

    /// A stem resolver that mimics SQLite's tokenizer for the fixtures used here.
    private func resolver(_ map: [String: String] = [:]) -> (String) -> String? {
        { word in map[word.lowercased()] ?? word.lowercased() }
    }

    @Test("A single word is countable, and carries the stem the tokenizer produced")
    func singleWordIsAvailable() {
        let a = OccurrenceAvailability.classify(term: "containment",
                                                resolveStem: resolver(["containment": "contain"]))
        #expect(a == .available(stem: "contain"))
        #expect(a.isAvailable)
        #expect(a.stem == "contain")
        #expect(a.reason == nil)
    }

    @Test("Exact-word is refused, and is checked BEFORE operand shape")
    func exactWordIsRefusedFirst() {
        // `=containment` parses as an ordinary word operand, so a shape-first classifier would call
        // it available and count the stem — reintroducing the exact defect PR-A removed from the
        // document numerator. Ordering is the assertion here.
        let a = OccurrenceAvailability.classify(term: "=containment",
                                                resolveStem: resolver(["containment": "contain"]))
        #expect(a.reason == .exactWord)
        #expect(!a.isAvailable)
        #expect(a.stem == nil, "An unavailable classification must not leak a countable stem")

        // Parser 6.3 (#1297 D1): a mark is an exact filter only where every match must contain the word. In one OR
        // alternative Search ignores it, so this query is classified by its shape — two positive terms — and not
        // refused as exact-word, which would give a reason that describes a filter nothing applies.
        let alternative = OccurrenceAvailability.classify(term: "=containment OR alliance",
                                                          resolveStem: resolver(["containment": "contain"]))
        #expect(alternative.reason == .compositeQuery)

        // Parser 6.4 (#1297 round 2): read from each operand, not from the word. The unmarked required containment does
        // not make the alternative's mark apply, so the query is classified by shape; a required mark, or one an excluded
        // group makes the whole search, is exact-word. Parser 6.5 (round 3, D4): so is a word marked in every
        // alternative, and a word one alternative holds unmarked is classified by shape.
        let stems = resolver(["containment": "contain"])
        #expect(OccurrenceAvailability.classify(term: "=containment OR =containment alliance", resolveStem: stems)
                    .reason == .exactWord)
        #expect(OccurrenceAvailability.classify(term: "=containment OR containment alliance", resolveStem: stems)
                    .reason == .compositeQuery)
        #expect(OccurrenceAvailability.classify(term: "(=containment OR alliance) containment", resolveStem: stems)
                    .reason == .compositeQuery)
        #expect(OccurrenceAvailability.classify(term: "(=containment OR alliance) =containment", resolveStem: stems)
                    .reason == .exactWord)
        #expect(OccurrenceAvailability.classify(term: "-(alliance -=containment)", resolveStem: stems)
                    .reason == .exactWord)
    }

    @Test("Phrases, prefixes and proximity operands are refused as multi-term")
    func multiTermOperandsAreRefused() {
        for term in ["\"defense materials\"", "navig*", "NEAR(military europe, 5)"] {
            let a = OccurrenceAvailability.classify(term: term, resolveStem: resolver())
            #expect(a.reason == .multiTermOperand, "\(term) should be multiTermOperand, got \(String(describing: a.reason))")
        }
    }

    @Test("More than one positive operand is refused as composite, never summed")
    func compositeQueriesAreRefused() {
        for term in ["treaty alliance", "treaty OR alliance", "treaty AND alliance"] {
            let a = OccurrenceAvailability.classify(term: term, resolveStem: resolver())
            #expect(a.reason == .compositeQuery, "\(term) should be compositeQuery, got \(String(describing: a.reason))")
        }
    }

    @Test("A negated operand does not count as something to measure")
    func negationsAreNotCounted() {
        // One positive plus one negative is still a single measurable term.
        let mixed = OccurrenceAvailability.classify(term: "treaty -alliance", resolveStem: resolver())
        #expect(mixed == .available(stem: "treaty"),
                "The exclusion narrows the population but the countable term is still `treaty`")

        // Exclusions only: nothing positive exists to count.
        let onlyNegative = OccurrenceAvailability.classify(term: "-alliance", resolveStem: resolver())
        #expect(onlyNegative.reason == .noPositiveTerm)
    }

    /// Needs the #1297 parser, under which keyword `NOT` marks its operand negated exactly as `-`
    /// does. Before it, `treaty NOT alliance` counted alliance as a second positive term and was
    /// refused as composite — the same search, classified differently by how it was typed.
    @Test("NOT alliance classifies exactly like -alliance: one countable term")
    func keywordNotClassifiesLikeDash() {
        let dash = OccurrenceAvailability.classify(term: "treaty -alliance", resolveStem: resolver())
        let keyword = OccurrenceAvailability.classify(term: "treaty NOT alliance", resolveStem: resolver())
        #expect(dash == .available(stem: "treaty"), "control: the dash form counts treaty")
        #expect(keyword == dash,
                "NOT alliance must classify as the dash form does, got \(keyword)")
    }

    @Test("A word the tokenizer cannot reduce to one term is refused")
    func multiTokenWordsAreRefused() {
        let a = OccurrenceAvailability.classify(term: "U.S.S.R.", resolveStem: { _ in nil })
        #expect(a.reason == .notASingleToken)
    }

    @Test("An empty query has nothing to count")
    func emptyQueryIsRefused() {
        #expect(OccurrenceAvailability.classify(term: "", resolveStem: resolver()).reason == .noPositiveTerm)
        #expect(OccurrenceAvailability.classify(term: "   ", resolveStem: resolver()).reason == .noPositiveTerm)
    }

    @Test("Every reason states something, and no two reasons say the same thing")
    func everyReasonExplainsItself() {
        var seen: Set<String> = []
        for reason in OccurrenceAvailability.Reason.allCases {
            let text = reason.explanation
            #expect(!text.isEmpty, "\(reason) has no explanation")
            // A reason that duplicates another's wording is a reason the UI cannot distinguish, which
            // defeats the point of carrying the reason at all rather than a bare `nil`.
            #expect(seen.insert(text).inserted, "\(reason) repeats another reason's wording")
        }
    }

    /// Row L176 (the owner's answer 836): each gave a reason and left out what the chart shows in its place.
    @Test("A reason a reader meets says that the chart counts documents")
    func reasonsSayWhatTheChartCounts() {
        typealias Reason = OccurrenceAvailability.Reason
        #expect(Reason.compositeQuery.explanation
            == "The app counts occurrences for one word at a time, so this chart counts documents.")
        #expect(Reason.multiTermOperand.explanation
            == "The app can’t count the occurrences of a phrase, a wildcard, or a proximity search, so this chart counts documents.")
        #expect(Reason.notASingleToken.explanation
            == "The index splits this term into several words, so the app can’t count its occurrences. This chart counts documents.")
        #expect(Reason.comparison.explanation == "A comparison counts documents, not occurrences.")
        // The other two are never on screen: the exact-word page takes the chart's place, and a search that only
        // leaves words out finds nothing.
        #expect(Reason.allCases.count == 6)
    }
}

// MARK: - OccurrenceCountServiceTests

/// The occurrence numerator against a real index, and the population invariants that decide whether
/// its numbers can sit beside the document counts.
@Suite("Occurrence counts over a real index")
struct OccurrenceCountServiceTests {

    @Test("Occurrences per year sum to the corpus total, and exceed the document count")
    func occurrencesSumToCorpusTotalAndExceedDocuments() async throws {
        try await withAnalyticsTempDir { dir in
            let (pipeline, store) = try await makeAnalyticsPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            // "treaty" three times in one 1971 document, once in another, none in a third.
            try writeAnalyticsVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [
                    ("d1", "<head>1. Memo</head><dateline><date when=\"1971-03-01\">March 1, 1971</date></dateline><p>The treaty was signed. A second treaty clause. A third treaty note.</p>"),
                    ("d2", "<head>2. Memo</head><dateline><date when=\"1972-06-01\">June 1, 1972</date></dateline><p>A treaty draft.</p>"),
                    ("d3", "<head>3. Memo</head><dateline><date when=\"1971-09-01\">Sept 1, 1971</date></dateline><p>Economic policy only.</p>"),
                ]
            )
            try await pipeline.indexVolume("frus1969-76v01")
            let service = CorpusAnalyticsService(fts5Store: store, pipeline: pipeline)

            let occurrences = try await service.termOccurrencesByYear(term: "treaty")
            let documents = try await service.termFrequencyByYear(term: "treaty")

            // 1971 holds one document with three occurrences; 1972 one with one.
            #expect(occurrences.first { $0.year == 1971 }?.count == 3)
            #expect(occurrences.first { $0.year == 1972 }?.count == 1)
            #expect(documents.first { $0.year == 1971 }?.count == 1)

            // PARITY against the cheap row-mode scalar — the invariant that catches a population or
            // scope mistake in the numerator. Asserting the series against itself would not.
            let stem = try #require(await service.occurrenceAvailability(for: "treaty").stem)
            let profile = try #require(await store.vocabularyEntry(stem: stem))
            #expect(occurrences.reduce(0) { $0 + $1.count } == profile.occurrences,
                    "Per-year occurrences must sum to fts5vocab's corpus total; a short sum means documents were dropped")

            // The invariant that catches a body-only or wrong-population numerator: a document
            // containing a term contains it at least once, so occurrences can never be fewer.
            let docsByYear = Dictionary(uniqueKeysWithValues: documents.map { ($0.year, $0.count) })
            for entry in occurrences {
                #expect(entry.count >= (docsByYear[entry.year] ?? 0),
                        "\(entry.year): \(entry.count) occurrences < \(docsByYear[entry.year] ?? 0) documents")
            }
        }
    }

    @Test("An UNDATED document's occurrences land in the volume start year, not nowhere")
    func undatedDocumentsUseTheVolumeStartYearFallback() async throws {
        try await withAnalyticsTempDir { dir in
            let (pipeline, store) = try await makeAnalyticsPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            // One dated 1919 document and one with NO date element at all, both containing the term.
            try writeAnalyticsVolume(
                to: volDir.appendingPathComponent("frus1919Parisv13.xml"),
                volumeId: "frus1919Parisv13",
                documents: [
                    ("d1", "<head>1. Memo</head><dateline><date when=\"1919-05-01\">May 1, 1919</date></dateline><p>A mandate question. Another mandate.</p>"),
                    ("d2", "<head>2. Undated memo</head><p>A mandate discussed at length: mandate, mandate, mandate.</p>"),
                ]
            )
            try await pipeline.indexVolume("frus1919Parisv13")
            let service = CorpusAnalyticsService(fts5Store: store, pipeline: pipeline)

            let occurrences = try await service.termOccurrencesByYear(term: "mandate")
            let stem = try #require(await service.occurrenceAvailability(for: "mandate").stem)
            let profile = try #require(await store.vocabularyEntry(stem: stem))

            // This is the trap the method is written around. A SQL `GROUP BY date_iso` would drop the
            // undated document's four occurrences while its DOCUMENT stayed in the other series —
            // manufacturing an "occurrences per document fell" trend, the mirror image of the CA-4 bug.
            #expect(occurrences.reduce(0) { $0 + $1.count } == profile.occurrences,
                    "Undated documents' occurrences must be bucketed at the volume start year, not discarded")
            #expect(occurrences.count == 1 && occurrences[0].year == 1919,
                    "Both documents belong to 1919 — the dated one by its date, the undated one by the volume's start year")
        }
    }

    @Test("The volume scope filters occurrences the same way it filters documents")
    func scopeAppliesToOccurrences() async throws {
        try await withAnalyticsTempDir { dir in
            let (pipeline, store) = try await makeAnalyticsPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            try writeAnalyticsVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [("d1", "<head>1. Memo</head><dateline><date when=\"1971-03-01\">March 1, 1971</date></dateline><p>A treaty, and another treaty.</p>")]
            )
            try writeAnalyticsVolume(
                to: volDir.appendingPathComponent("frus1969-76v02.xml"),
                volumeId: "frus1969-76v02",
                documents: [("d1", "<head>1. Memo</head><dateline><date when=\"1971-06-01\">June 1, 1971</date></dateline><p>A treaty mentioned once.</p>")]
            )
            try await pipeline.indexVolume("frus1969-76v01")
            try await pipeline.indexVolume("frus1969-76v02")
            let service = CorpusAnalyticsService(fts5Store: store, pipeline: pipeline)

            let all = try await service.termOccurrencesByYear(term: "treaty")
            #expect(all.first { $0.year == 1971 }?.count == 3, "Corpus-wide: 2 + 1")

            let scoped = try await service.termOccurrencesByYear(
                term: "treaty", volumeIds: ["frus1969-76v01"])
            #expect(scoped.first { $0.year == 1971 }?.count == 2,
                    "Scoped to v01 the count must drop to that volume's 2 — an unscoped numerator beside a scoped document count is the same class of lie as an unscoped denominator")
        }
    }

    @Test("An un-countable query returns no series, and says why")
    func uncountableQueriesReturnNothingAndExplain() async throws {
        try await withAnalyticsTempDir { dir in
            let (pipeline, store) = try await makeAnalyticsPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            try writeAnalyticsVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [("d1", "<head>1. Memo</head><dateline><date when=\"1971-03-01\">March 1, 1971</date></dateline><p>The containment doctrine and a treaty.</p>")]
            )
            try await pipeline.indexVolume("frus1969-76v01")
            let service = CorpusAnalyticsService(fts5Store: store, pipeline: pipeline)

            // Control: the countable form does produce a series, so the assertions below are about
            // the query shape and not about a fixture that matches nothing.
            #expect(!(try await service.termOccurrencesByYear(term: "treaty")).isEmpty)

            for term in ["=containment", "\"containment doctrine\"", "contain*",
                         "treaty OR containment", "NEAR(containment treaty, 5)"] {
                let series = try await service.termOccurrencesByYear(term: term)
                #expect(series.isEmpty, "\(term) must yield no occurrence series")
                let availability = await service.occurrenceAvailability(for: term)
                #expect(availability.reason != nil,
                        "\(term) must carry a REASON — an empty series with no reason is indistinguishable from a zero count")
            }
        }
    }

    // MARK: - #1305: the population, and the segments the bars are drawn from

    @Test("An exclusion narrows the occurrence population, and does not share a cache entry")
    func exclusionsNarrowTheOccurrencePopulation() async throws {
        try await withAnalyticsTempDir { dir in
            let (pipeline, store) = try await makeAnalyticsPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            // d1 holds "cold" three times AND "war"; d2 holds "cold" twice and no war.
            // `cold -war` must therefore count 2, not 5: the occurrences in the document the
            // query just excluded are not occurrences in the result.
            try writeAnalyticsVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [
                    ("d1", "<head>1. Memo</head><dateline><date when=\"1971-03-01\">March 1, 1971</date></dateline><p>The cold winter. A cold peace. A cold war.</p>"),
                    ("d2", "<head>2. Memo</head><dateline><date when=\"1971-06-01\">June 1, 1971</date></dateline><p>A cold morning and a cold afternoon.</p>"),
                ]
            )
            try await pipeline.indexVolume("frus1969-76v01")
            let service = CorpusAnalyticsService(fts5Store: store, pipeline: pipeline)

            let plain = try await service.termOccurrencesByYear(term: "cold")
            let excluded = try await service.termOccurrencesByYear(term: "cold -war")
            #expect(plain.reduce(0) { $0 + $1.count } == 5, "got \(plain)")
            #expect(excluded.reduce(0) { $0 + $1.count } == 2, """
                Occurrences were counted over every document holding the stem, so the excluded \
                document's mentions were counted anyway: got \(excluded)
                """)
        }
    }

    @Test("The occurrence cache is keyed by the whole term, not by its stem")
    func occurrenceCacheIsKeyedByTerm() async throws {
        try await withAnalyticsTempDir { dir in
            let (pipeline, store) = try await makeAnalyticsPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            try writeAnalyticsVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [
                    ("d1", "<head>1. Memo</head><dateline><date when=\"1971-03-01\">March 1, 1971</date></dateline><p>The cold winter. A cold war.</p>"),
                    ("d2", "<head>2. Memo</head><dateline><date when=\"1971-06-01\">June 1, 1971</date></dateline><p>A cold morning.</p>"),
                ]
            )
            try await pipeline.indexVolume("frus1969-76v01")
            let service = CorpusAnalyticsService(fts5Store: store, pipeline: pipeline)

            // Order matters: the plain term is asked FIRST, so a stem-keyed cache would answer the
            // excluded query with the plain query's numbers.
            let plain = try await service.termOccurrencesByYear(term: "cold")
            let excluded = try await service.termOccurrencesByYear(term: "cold -war")
            #expect(plain.reduce(0) { $0 + $1.count } == 3)
            #expect(excluded.reduce(0) { $0 + $1.count } == 1, """
                `cold -war` was served the cache entry for `cold`: got \(excluded)
                """)
        }
    }

    // MARK: - #1913: the two series by (year, volume) keep caches apart

    /// A series by (year, volume), one line a segment, to compare two answers whole.
    private static func lines(_ series: [YearVolumeFrequency]) -> [String] {
        series.map { "\($0.year) \($0.volumeId) \($0.count)" }
    }

    @Test("The occurrence and document series keep caches apart: a documents query for `occ:` and a word is never served that word's occurrences, nor the word's occurrences that query's documents, scoped or not")
    func theTwoSeriesKeepCachesApart() async throws {
        try await withAnalyticsTempDir { dir in
            let (pipeline, store) = try await makeAnalyticsPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            // "treaty" three times in v01's d1, once in v02's d1 and once in v02's d2, which alone holds
            // "occ" beside it: so `occ:treaty`, its colon read as a space, matches d2 alone.
            try writeAnalyticsVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [("d1", "<head>1. Memo</head><dateline><date when=\"1971-03-01\">March 1, 1971</date></dateline><p>A treaty, a treaty, a treaty.</p>")]
            )
            try writeAnalyticsVolume(
                to: volDir.appendingPathComponent("frus1969-76v02.xml"),
                volumeId: "frus1969-76v02",
                documents: [
                    ("d1", "<head>1. Memo</head><dateline><date when=\"1971-04-01\">April 1, 1971</date></dateline><p>A treaty draft.</p>"),
                    ("d2", "<head>2. Memo</head><dateline><date when=\"1972-05-01\">May 1, 1972</date></dateline><p>The OCC treaty desk.</p>"),
                ]
            )
            try await pipeline.indexVolume("frus1969-76v01")
            try await pipeline.indexVolume("frus1969-76v02")
            let spelt = "occ:treaty"

            for scope in [nil, Set(["frus1969-76v01", "frus1969-76v02"])] as [Set<String>?] {
                // Each series as a service that has cached nothing answers it, so neither can have been
                // served from the other; they differ, so a crossing would show.
                let occurrences = try await CorpusAnalyticsService(fts5Store: store, pipeline: pipeline)
                    .termOccurrencesByYearAndVolume(term: "treaty", volumeIds: scope)
                let documents = try await CorpusAnalyticsService(fts5Store: store, pipeline: pipeline)
                    .termFrequencyByYearAndVolume(term: spelt, volumeIds: scope)
                #expect(Self.lines(occurrences) == ["1971 frus1969-76v01 3", "1971 frus1969-76v02 1", "1972 frus1969-76v02 1"])
                #expect(Self.lines(documents) == ["1972 frus1969-76v02 1"], "\(String(describing: scope))")

                // The occurrences first: the documents query asked after them is not served their entry.
                let occurrencesFirst = CorpusAnalyticsService(fts5Store: store, pipeline: pipeline)
                #expect(Self.lines(try await occurrencesFirst.termOccurrencesByYearAndVolume(term: "treaty", volumeIds: scope))
                        == Self.lines(occurrences))
                #expect(Self.lines(try await occurrencesFirst.termFrequencyByYearAndVolume(term: spelt, volumeIds: scope))
                        == Self.lines(documents), "the documents query was served the occurrence series' entry")

                // The documents first: the occurrences asked after them, and the years they sum to, are not
                // served the documents query's entry.
                let documentsFirst = CorpusAnalyticsService(fts5Store: store, pipeline: pipeline)
                #expect(Self.lines(try await documentsFirst.termFrequencyByYearAndVolume(term: spelt, volumeIds: scope))
                        == Self.lines(documents))
                #expect(Self.lines(try await documentsFirst.termOccurrencesByYearAndVolume(term: "treaty", volumeIds: scope))
                        == Self.lines(occurrences), "the occurrence series was served the documents query's entry")
                #expect(try await documentsFirst.termOccurrencesByYear(term: "treaty", volumeIds: scope).map(\.count) == [4, 1])
            }

            // The occurrence series is served from its own cache until `invalidateCache()` clears it: a volume
            // indexed after the series was cached is not in it, and is once the cache has been cleared.
            let cached = CorpusAnalyticsService(fts5Store: store, pipeline: pipeline)
            let first = Self.lines(try await cached.termOccurrencesByYearAndVolume(term: "treaty"))
            try writeAnalyticsVolume(
                to: volDir.appendingPathComponent("frus1969-76v03.xml"),
                volumeId: "frus1969-76v03",
                documents: [("d1", "<head>1. Memo</head><dateline><date when=\"1973-01-01\">January 1, 1973</date></dateline><p>The treaty, the treaty.</p>")]
            )
            try await pipeline.indexVolume("frus1969-76v03")
            #expect(Self.lines(try await cached.termOccurrencesByYearAndVolume(term: "treaty")) == first,
                    "a cached series is served until the cache is cleared")
            await cached.invalidateCache()
            #expect(Self.lines(try await cached.termOccurrencesByYearAndVolume(term: "treaty")) == first + ["1973 frus1969-76v03 2"])
        }
    }

    @Test("The bar segments are occurrences too, and sum to the year totals")
    func segmentsAreOccurrencesAndReconcile() async throws {
        try await withAnalyticsTempDir { dir in
            let (pipeline, store) = try await makeAnalyticsPipeline(dir: dir)
            let volDir = dir.appendingPathComponent("volumes")
            // Two volumes in one year, so a year really has two segments to add up.
            try writeAnalyticsVolume(
                to: volDir.appendingPathComponent("frus1969-76v01.xml"),
                volumeId: "frus1969-76v01",
                documents: [("d1", "<head>1. Memo</head><dateline><date when=\"1971-03-01\">March 1, 1971</date></dateline><p>A treaty, a treaty, a treaty.</p>")]
            )
            try writeAnalyticsVolume(
                to: volDir.appendingPathComponent("frus1969-76v02.xml"),
                volumeId: "frus1969-76v02",
                documents: [("d1", "<head>1. Memo</head><dateline><date when=\"1971-04-01\">April 1, 1971</date></dateline><p>A treaty draft.</p>")]
            )
            try await pipeline.indexVolume("frus1969-76v01")
            try await pipeline.indexVolume("frus1969-76v02")
            let service = CorpusAnalyticsService(fts5Store: store, pipeline: pipeline)

            let segments = try await service.termOccurrencesByYearAndVolume(term: "treaty")
            let years = try await service.termOccurrencesByYear(term: "treaty")
            let documents = try await service.termFrequencyByYearAndVolume(term: "treaty")

            // The defect: the bars were DOCUMENT counts under an Occurrences axis. v01's segment
            // must be 3, where the document series says 1.
            #expect(segments.first { $0.volumeId == "frus1969-76v01" }?.count == 3, "\(segments)")
            #expect(documents.first { $0.volumeId == "frus1969-76v01" }?.count == 1)
            #expect(segments.first { $0.volumeId == "frus1969-76v02" }?.count == 1)

            // The reconciliation the shared accumulator buys: bar heights and the footnote total
            // are the same numbers, not two computations that happen to agree.
            #expect(segments.reduce(0) { $0 + $1.count } == years.reduce(0) { $0 + $1.count })
            #expect(years.first { $0.year == 1971 }?.count == 4)
        }
    }
}
