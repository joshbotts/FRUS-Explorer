// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import CoreGraphics
import Foundation
import NaturalLanguage
import SwiftData
import SwiftUI
import Testing
import os
#if canImport(UIKit)
import UIKit
#endif
@testable import FRUSExplorer

// MARK: - WordCloudTokenizerTests

/// Verifies tokenisation, lemmatisation, and stopword filtering for the word-cloud
/// pipeline.
struct WordCloudTokenizerTests {

    @Test("WordCloudTokenizer: drops stopwords and short tokens, counts the rest")
    func filtersAndCounts() {
        let tokenizer = WordCloudTokenizer(stopwords: ["the", "and", "of"])
        var counts: [String: Int] = [:]
        let added = tokenizer.accumulate(
            from: "The treaty and the negotiation of the treaty.",
            into: &counts
        )
        // "the", "and", "of" are stopped; "a"/short words none here.
        #expect(counts["treaty"] == 2)
        #expect(counts["negotiation"] == 1)
        #expect(counts["the"] == nil)
        #expect(counts["and"] == nil)
        #expect(added == 3) // treaty, negotiation, treaty
    }

    @Test("WordCloudTokenizer: case-folds identical words into one bucket")
    func caseFolds() {
        let tokenizer = WordCloudTokenizer(stopwords: [])
        var counts: [String: Int] = [:]
        // Normalisation lowercases, so differing case must not fragment a term.
        tokenizer.accumulate(from: "Treaty treaty TREATY", into: &counts)
        #expect(counts["treaty"] == 3)
        #expect(counts.count == 1)
    }

    @Test("WordCloudTokenizer: rejects numbers and punctuation-only tokens")
    func rejectsNonAlphabetic() {
        let tokenizer = WordCloudTokenizer(stopwords: [])
        var counts: [String: Int] = [:]
        tokenizer.accumulate(from: "1969 42nd —— diplomacy 12/15", into: &counts)
        #expect(counts["1969"] == nil)
        #expect(counts["diplomacy"] == 1)
        // No purely numeric or symbolic tokens survive.
        #expect(counts.keys.allSatisfy { $0.contains(where: { $0.isLetter }) })
    }

    @Test("WordCloudTokenizer: singularize folds common plurals, spares exceptions")
    func singularizeRules() {
        #expect(WordCloudTokenizer.singularize("treaties") == "treaty")
        #expect(WordCloudTokenizer.singularize("policies") == "policy")
        #expect(WordCloudTokenizer.singularize("documents") == "document")
        #expect(WordCloudTokenizer.singularize("boxes") == "box")
        #expect(WordCloudTokenizer.singularize("churches") == "church")
        // Exceptions and risky endings are left alone.
        #expect(WordCloudTokenizer.singularize("series") == "series")
        #expect(WordCloudTokenizer.singularize("crisis") == "crisis")
        #expect(WordCloudTokenizer.singularize("congress") == "congress")
        #expect(WordCloudTokenizer.singularize("analysis") == "analysis")
    }

    @Test("WordCloudTokenizer: plural fold merges singular and plural counts")
    func pluralFoldMerges() {
        let tokenizer = WordCloudTokenizer(stopwords: [])
        var counts: [String: Int] = [:]
        tokenizer.accumulate(from: "treaty treaties treaties", into: &counts)
        #expect(counts["treaty"] == 3)
        #expect(counts["treaties"] == nil)
    }

    @Test("WordCloudTokenizer: folding can be disabled")
    func pluralFoldDisabled() {
        let tokenizer = WordCloudTokenizer(stopwords: [], foldPlurals: false)
        var counts: [String: Int] = [:]
        // A nonsense plural guarantees the lemmatiser has no entry, isolating the
        // fold-disabled fallback path. (A real word like "treaties" is unreliable
        // here: whether NLTagger lemmatises a bare token varies with the OS's
        // NaturalLanguage assets, and a lemma always wins regardless of the flag.)
        tokenizer.accumulate(from: "zorbeliers", into: &counts)
        // With folding off and no lemma, the surface plural is kept.
        #expect(counts["zorbeliers"] == 1)
        #expect(counts["zorbelier"] == nil)
    }

    @Test("WordCloudTokenizer: empty text contributes nothing")
    func emptyText() {
        let tokenizer = WordCloudTokenizer(stopwords: [])
        var counts: [String: Int] = [:]
        let added = tokenizer.accumulate(from: "", into: &counts)
        #expect(added == 0)
        #expect(counts.isEmpty)
    }
}

// MARK: - WordCloudStopwordsTests

/// Verifies the bundled stopword resource loads and layers correctly.
struct WordCloudStopwordsTests {

    @Test("WordCloudStopwords: English layer is non-empty and always active")
    func englishLayerLoads() {
        #expect(!WordCloudStopwords.english.isEmpty)
        #expect(WordCloudStopwords.english.contains("the"))
    }

    @Test("WordCloudStopwords: diplomatic layer only applies when requested")
    func diplomaticLayerOptional() {
        let withoutDiplomatic = WordCloudStopwords.active(includeDiplomatic: false)
        let withDiplomatic = WordCloudStopwords.active(includeDiplomatic: true)
        #expect(!withoutDiplomatic.contains("telegram"))
        #expect(withDiplomatic.contains("telegram"))
        #expect(withDiplomatic.isSuperset(of: withoutDiplomatic))
    }
}

// MARK: - WordCloudLayoutTests

/// Verifies the spiral packing produces non-overlapping, in-bounds placements with
/// frequency-proportional sizing.
struct WordCloudLayoutTests {

    private func sampleTerms() -> [TermCount] {
        [
            TermCount(term: "diplomacy", count: 100),
            TermCount(term: "treaty", count: 60),
            TermCount(term: "embassy", count: 40),
            TermCount(term: "summit", count: 20),
            TermCount(term: "accord", count: 5)
        ]
    }

    @Test("WordCloudLayout: most frequent term gets the largest font")
    func frequencyDrivesFontSize() {
        let placed = WordCloudLayout.place(
            terms: sampleTerms(), in: CGSize(width: 800, height: 600)
        )
        let byTerm = Dictionary(uniqueKeysWithValues: placed.map { ($0.term, $0.fontSize) })
        if let top = byTerm["diplomacy"], let bottom = byTerm["accord"] {
            #expect(top > bottom)
        } else {
            Issue.record("Expected both extreme terms to be placed")
        }
    }

    @Test("WordCloudLayout: placements stay within the canvas bounds")
    func staysInBounds() {
        let size = CGSize(width: 800, height: 600)
        let placed = WordCloudLayout.place(terms: sampleTerms(), in: size)
        #expect(!placed.isEmpty)
        for word in placed {
            #expect(word.center.x >= 0 && word.center.x <= size.width)
            #expect(word.center.y >= 0 && word.center.y <= size.height)
        }
    }

    @Test("WordCloudLayout: empty input yields no placements")
    func emptyInput() {
        let placed = WordCloudLayout.place(terms: [], in: CGSize(width: 400, height: 400))
        #expect(placed.isEmpty)
    }

    @Test("WordCloudLayout: zero-area canvas yields no placements")
    func zeroCanvas() {
        let placed = WordCloudLayout.place(terms: sampleTerms(), in: .zero)
        #expect(placed.isEmpty)
    }
}

// MARK: - WordCloudDiskCacheTests

/// Removes disk-cache entries a test wrote into the host's real `Caches/WordCloud/`, and records an
/// issue for any that survives (#1373 review round 3).
///
/// An entry left behind is not inert: the Word Cloud settings bench samples the newest All-terms
/// entry it finds there (`WordCloudDiskCache.mostRecent(lens:where:)`), so a planted test cloud
/// could stand in for the reader's own. Every test that writes an entry calls this in a `defer`.
func discardWordCloudDiskEntries(_ keys: [String], sourceLocation: SourceLocation = #_sourceLocation) {
    for key in keys {
        WordCloudDiskCache.remove(key: key)
        #expect(WordCloudDiskCache.load(key: key) == nil,
                "a test left its word-cloud disk-cache entry behind", sourceLocation: sourceLocation)
    }
}

/// Verifies the on-disk word-cloud cache round-trips and is fingerprint-sensitive, and that every
/// entry these tests write is taken out again.
struct WordCloudDiskCacheTests {

    private func sampleResult() -> WordCloudResult {
        WordCloudResult(
            terms: [TermCount(term: "diplomacy", count: 9), TermCount(term: "treaty", count: 4)],
            documentCount: 3, totalTokenCount: 42
        )
    }

    @Test("WordCloudDiskCache: saves and loads a result for the same key")
    func roundTrips() {
        let key = WordCloudDiskCache.key(
            signature: "test-\(UUID().uuidString)", limit: 100,
            includeDiplomatic: true, fingerprint: "7"
        )
        defer { discardWordCloudDiskEntries([key]) }
        WordCloudDiskCache.save(sampleResult(), key: key)
        let loaded = WordCloudDiskCache.load(key: key)
        #expect(loaded?.documentCount == 3)
        #expect(loaded?.totalTokenCount == 42)
        #expect(loaded?.terms.first?.term == "diplomacy")
        #expect(loaded?.terms.first?.count == 9)
    }

    @Test("WordCloudDiskCache: a changed fingerprint misses the cache")
    func fingerprintInvalidates() {
        let signature = "test-\(UUID().uuidString)"
        let before = [IndexedVolumeFile(volumeId: "vol1", blobSHA1: Self.blob("a"), sizeBytes: 100)]
        let key1 = WordCloudDiskCache.key(signature: signature, limit: 100, includeDiplomatic: true,
                                          fingerprint: WordCloudDiskCache.fingerprint(documentCount: 3, files: before))
        defer { discardWordCloudDiskEntries([key1]) }
        WordCloudDiskCache.save(sampleResult(), key: key1)
        // Same scope/params, and an index of as many documents from another volume → different key → miss (L117).
        let after = [IndexedVolumeFile(volumeId: "vol2", blobSHA1: Self.blob("a"), sizeBytes: 100)]
        let key2 = WordCloudDiskCache.key(signature: signature, limit: 100, includeDiplomatic: true,
                                          fingerprint: WordCloudDiskCache.fingerprint(documentCount: 3, files: after))
        #expect(WordCloudDiskCache.load(key: key2) == nil)
    }

    /// A git blob SHA-1 of forty `digit`s.
    private static func blob(_ digit: Character) -> String { String(repeating: digit, count: 40) }

    @Test("WordCloudDiskCache: the fingerprint names the index's files as well as its count (L117)")
    func fingerprintNamesTheFiles() {
        let index = [IndexedVolumeFile(volumeId: "vol1", blobSHA1: Self.blob("a"), sizeBytes: 100),
                     IndexedVolumeFile(volumeId: "vol2", blobSHA1: Self.blob("b"), sizeBytes: 200)]
        let fingerprint = WordCloudDiskCache.fingerprint(documentCount: 6, files: index)
        // Bound before the expectations: the macros take no closure or key path among their arguments.
        let parts = fingerprint.split(separator: ":").map(String.init)
        let digest = parts.last ?? ""
        let isDigest = digest.count == 64 && digest.allSatisfy { $0.isHexDigit }
        let reversed = WordCloudDiskCache.fingerprint(documentCount: 6, files: Array(index.reversed()))
        #expect(parts.count == 2 && parts[0] == "6", "the count leads: \(fingerprint)")
        #expect(isDigest, "then a SHA-256 digest: \(fingerprint)")
        #expect(reversed == fingerprint, "the order the records are read in moved it")

        // Each change the count cannot see, as the index holds it: another volume of as many documents, a corrected
        // file of the same size, and the same text in a file of another size.
        let changes: [(String, [IndexedVolumeFile])] = [
            ("another volume", [index[0], IndexedVolumeFile(volumeId: "vol3", blobSHA1: Self.blob("b"), sizeBytes: 200)]),
            ("another file", [index[0], IndexedVolumeFile(volumeId: "vol2", blobSHA1: Self.blob("c"), sizeBytes: 200)]),
            ("another size", [index[0], IndexedVolumeFile(volumeId: "vol2", blobSHA1: Self.blob("b"), sizeBytes: 201)]),
            ("a volume with no record", [index[0]]),
        ]
        for (change, files) in changes {
            let changed = WordCloudDiskCache.fingerprint(documentCount: 6, files: files)
            #expect(changed != fingerprint, "\(change) left the fingerprint as it was")
        }
        #expect(WordCloudDiskCache.fingerprint(documentCount: 7, files: index) != fingerprint,
                "a document stored outside any record left the fingerprint as it was")
    }

    @Test("WordCloudDiskCache: remove takes an entry out, so a test can leave nothing behind (#1373)")
    func removeTakesTheEntryOut() {
        let key = WordCloudDiskCache.key(signature: "test-remove-\(UUID().uuidString)", limit: 100,
                                         includeDiplomatic: true, fingerprint: "7")
        WordCloudDiskCache.save(sampleResult(), key: key)
        #expect(WordCloudDiskCache.load(key: key) != nil, "control: the entry was not written")
        WordCloudDiskCache.remove(key: key)
        #expect(WordCloudDiskCache.load(key: key) == nil, "remove(key:) left the entry on disk")
    }
}

// MARK: - WordCloudScopeTests

/// Verifies scope signatures are stable and distinct.
struct WordCloudScopeTests {

    @Test("WordCloudScope: distinct scopes have distinct signatures")
    func distinctSignatures() {
        let id = UUID()
        let scopes: [WordCloudScope] = [
            .document(volumeId: "v1", documentId: "d1"),
            .volume(volumeId: "v1"),
            .subseries(subseriesId: "1969-76"),
            .corpus,
            .collection(id: id),
            .userTag(id: id),
            .savedSearch(id: id),
            .customScope(id: id),
            .subjectCategory(category: "Warfare", subcategory: nil),
            .subjectCategory(category: "Warfare", subcategory: "Vietnam Conflict")
        ]
        // The UUID-backed cases share one id on purpose: distinctness must come
        // from the signature PREFIX, so a collection and a custom scope with the
        // same underlying UUID can never collide in a cache.
        let signatures = Set(scopes.map(\.signature))
        #expect(signatures.count == scopes.count)
    }

    @Test("WordCloudScope: signature is stable for equal scopes")
    func stableSignature() {
        #expect(WordCloudScope.volume(volumeId: "v1").signature
                == WordCloudScope.volume(volumeId: "v1").signature)
        #expect(WordCloudScope.corpus.id == "corpus")
    }

    /// #1483: the corpus scope's resolved title heads the cloud, its exports and their file name,
    /// and it is the scope menu's own — the key had carried "Entire corpus" here beside the menu's
    /// capital C. Since row Copy-2a (the owner's answer 266) it is "All Indexed Volumes", which says
    /// what the cloud counts, where "Entire Corpus" read as the whole series.
    @Test("WordCloudScopeResolver: the corpus scope is titled \"All Indexed Volumes\"")
    @MainActor
    func corpusScopeTitle() async throws {
        let container = try ModelContainer.makeTestContainer()
        let resolver = WordCloudScopeResolver(manifestStore: ManifestStore(bundledEntries: []), pipeline: nil,
                                              searchService: nil, modelContext: container.mainContext)
        let resolved = try await resolver.resolve(.corpus)
        #expect(resolved.title == "All Indexed Volumes")
        #expect(resolved.isCorpus)
        withExtendedLifetime(container) {}
    }

    @Test("WordCloudScope: reconstructs from its signature (round-trip)")
    func signatureRoundTrip() {
        let id = UUID()
        let scopes: [WordCloudScope] = [
            .document(volumeId: "frus1969-76v01", documentId: "d42"),
            .volume(volumeId: "frus1969-76v01"),
            .subseries(subseriesId: "1969-76"),
            .corpus,
            .collection(id: id),
            .userTag(id: id),
            .savedSearch(id: id),
            .customScope(id: id),
            .workingCorpus(id: id),
            .dateRange(startISO: "1969-01-01", endISO: "1969-12-31"),
            .subjectCategory(category: "Warfare", subcategory: nil),
            .subjectCategory(category: "Warfare", subcategory: "Vietnam Conflict"),
            // A category label containing a colon must survive: init splits on the FIRST
            // ":" (the prefix), so the value can carry any subsequent ":" or "/".
            .subjectCategory(category: "Politico-Military: Arms", subcategory: "SALT/ABM")
        ]
        for scope in scopes {
            #expect(WordCloudScope(signature: scope.signature) == scope)
        }
    }

    @Test("WordCloudScope: rejects malformed signatures")
    func rejectsBadSignatures() {
        #expect(WordCloudScope(signature: "bogus") == nil)
        #expect(WordCloudScope(signature: "col:not-a-uuid") == nil)
        #expect(WordCloudScope(signature: "scope:not-a-uuid") == nil)
        #expect(WordCloudScope(signature: "workingcorpus:not-a-uuid") == nil)
        #expect(WordCloudScope(signature: "") == nil)
        #expect(WordCloudScope(signature: "daterange:1969-01-01") == nil)
        #expect(WordCloudScope(signature: "daterange:") == nil)
    }

    /// #258 Phase 5: the custom-scope signature encodes the RECORD id (reference,
    /// never a copied member list), so the precompute queue and result caches key on
    /// it and a deleted record simply resolves to an explicitly empty cloud.
    @Test("WordCloudScope: custom-scope signature encodes the record id")
    func customScopeSignature() {
        let id = UUID()
        let scope = WordCloudScope.customScope(id: id)
        #expect(scope.signature == "scope:\(id.uuidString)")
        #expect(WordCloudScope(signature: scope.signature) == scope)
    }

    /// #308 Phase 1 (F6): the subject-category signature carries the category and, when
    /// present, the sub-category joined by U+001F (a delimiter absent from taxonomy labels).
    /// A whole-category scope carries no delimiter; both round-trip.
    @Test("WordCloudScope: subject-category signature encodes category and optional sub-category")
    func subjectCategorySignature() {
        let whole = WordCloudScope.subjectCategory(category: "Warfare", subcategory: nil)
        #expect(whole.signature == "subject:Warfare")
        #expect(WordCloudScope(signature: whole.signature) == whole)

        let pair = WordCloudScope.subjectCategory(category: "Warfare", subcategory: "Vietnam Conflict")
        #expect(pair.signature == "subject:Warfare\u{1f}Vietnam Conflict")
        #expect(WordCloudScope(signature: pair.signature) == pair)

        // An empty trailing sub-category segment ("subject:Cat␟") decodes to the whole
        // category, never a subcategory of "".
        #expect(WordCloudScope(signature: "subject:Warfare\u{1f}")
                == .subjectCategory(category: "Warfare", subcategory: nil))
        // An empty category is rejected.
        #expect(WordCloudScope(signature: "subject:") == nil)
    }

    @Test("WordCloudScope: date-range signature encodes both ISO bounds")
    func dateRangeSignature() {
        let scope = WordCloudScope.dateRange(startISO: "1962-10-16", endISO: "1962-10-28")
        #expect(scope.signature == "daterange:1962-10-16..1962-10-28")
        // ISO day helpers round-trip through the local-calendar formatter.
        let day = WordCloudScope.day(fromISO: "1962-10-16")
        #expect(day != nil)
        if let day {
            #expect(WordCloudScope.isoDay(from: day) == "1962-10-16")
            // The parsed Date must be a *local* start of day: every consumer
            // (DatePickers, Chronology's startOfDay normalisation) works in the
            // local calendar, so a UTC-anchored Date would shift the displayed
            // and re-encoded day for non-UTC users.
            #expect(Calendar.current.startOfDay(for: day) == day)
            #expect(WordCloudScope.isoDay(from: Calendar.current.startOfDay(for: day)) == "1962-10-16")
        }
    }
}

// MARK: - WordCloudLensTests

/// Verifies the semantic-lens enum and that a part-of-speech lens narrows the
/// result to a subset of the all-terms tokens (it shares the same normalisation,
/// just adds a class filter — robust regardless of the tagger's exact accuracy).
struct WordCloudLensTests {

    @Test("WordCloudLens: entity lenses are flagged; all-cases present")
    func lensProperties() {
        #expect(WordCloudLens.people.isEntity)
        #expect(WordCloudLens.places.isEntity)
        #expect(WordCloudLens.organizations.isEntity)
        #expect(!WordCloudLens.allTerms.isEntity)
        #expect(!WordCloudLens.topics.isEntity)
        #expect(WordCloudLens.allCases.count == 9)
        for lens in WordCloudLens.allCases {
            #expect(!lens.label.isEmpty)
            #expect(!lens.systemImage.isEmpty)
        }
        // Signal-dependent lenses get an "insufficient signal" threshold; the
        // bread-and-butter lenses always display.
        #expect(WordCloudLens.concepts.isSignalDependent)
        #expect(WordCloudLens.sentiment.isSignalDependent)
        #expect(WordCloudLens.people.isSignalDependent)
        #expect(!WordCloudLens.allTerms.isSignalDependent)
        #expect(!WordCloudLens.topics.isSignalDependent)
        #expect(WordCloudLens.concepts.minimumSignalTerms > 0)
        #expect(WordCloudLens.allTerms.minimumSignalTerms == 0)
        // Only the sentiment lens recolours by polarity.
        #expect(WordCloudLens.sentiment.colorsBySentiment)
        #expect(!WordCloudLens.concepts.colorsBySentiment)
    }

    @Test("Tokenizer: concept lens keeps only lexicon terms")
    func conceptLensFiltersToLexicon() {
        let text = "The question of sovereignty and legitimacy shaped the kitchen table talk."
        var counts: [String: Int] = [:]
        WordCloudTokenizer(stopwords: [], lens: .concepts,
                           lexicon: WordCloudLexicons.concepts)
            .accumulate(from: text, into: &counts)
        // Concept words survive; ordinary nouns ("kitchen", "table") do not.
        #expect(counts["sovereignty"] != nil)
        #expect(counts["legitimacy"] != nil)
        #expect(counts["kitchen"] == nil)
        #expect(counts["table"] == nil)
        // Every surviving term is a member of the concept lexicon.
        for key in counts.keys { #expect(WordCloudLexicons.concepts.contains(key)) }
    }

    @Test("Tokenizer: sentiment lens keeps only polarity terms; lexicon polarity resolves")
    func sentimentLensFiltersAndPolarity() {
        let text = "The crisis brought conflict, but cooperation and peace offered hope."
        var counts: [String: Int] = [:]
        WordCloudTokenizer(stopwords: [], lens: .sentiment,
                           lexicon: WordCloudLexicons.sentimentAll)
            .accumulate(from: text, into: &counts)
        for key in counts.keys { #expect(WordCloudLexicons.sentimentAll.contains(key)) }
        #expect(WordCloudLexicons.polarity(of: "crisis") == .negative)
        #expect(WordCloudLexicons.polarity(of: "cooperation") == .positive)
        #expect(WordCloudLexicons.polarity(of: "kitchen") == nil)
        // The lens filter helper maps each lens to the right membership set.
        #expect(WordCloudLexicons.filter(for: .concepts) == WordCloudLexicons.concepts)
        #expect(WordCloudLexicons.filter(for: .sentiment) == WordCloudLexicons.sentimentAll)
        #expect(WordCloudLexicons.filter(for: .allTerms) == nil)
    }

    @Test("Tokenizer: entity terms are presented in Title Case")
    func entityTitleCasing() {
        // The name recogniser is best-effort; assert only that any surviving entity
        // key is title-cased (no all-lowercase words), never raw lowercase.
        var counts: [String: Int] = [:]
        WordCloudTokenizer(stopwords: [], lens: .places)
            .accumulate(from: "The delegation travelled from Washington to Geneva and back to Washington.",
                        into: &counts)
        for key in counts.keys {
            let firstWord = key.split(separator: " ").first.map(String.init) ?? key
            #expect(firstWord.first?.isUppercase == true)
        }
    }

    @Test("Tokenizer: topics (nouns) lens yields a subset of all-terms tokens, and not an empty one")
    func topicsIsSubsetOfAllTerms() {
        let text = "The diplomats negotiated a difficult treaty in Geneva."
        // All terms FIRST, on purpose: on the iOS 27.0 simulators a process whose first tagging
        // is the lemma scheme lost every noun for the rest of its life (#1373). Since the gate this
        // test is never the process's first tagging — the canary is, after the warm-up the app
        // starts at launch or first foreground — so the order no longer decides anything here; it is kept as the order
        // #1373 was found in. `taggerReadsTheVerdictBeforeItBuilds` is what pins the gate.
        var all: [String: Int] = [:]
        WordCloudTokenizer(stopwords: [], lens: .allTerms).accumulate(from: text, into: &all)
        var topics: [String: Int] = [:]
        WordCloudTokenizer(stopwords: [], lens: .topics).accumulate(from: text, into: &topics)
        // The POS filter can only remove tokens, never add or rename them.
        for key in topics.keys { #expect(all[key] != nil) }
        #expect(topics.count <= all.count)
        // Both assertions above hold for an EMPTY result, which is how #1373 passed this test.
        Self.expectKeepsSomething(topics, lens: .topics, text: text)
    }

    /// A sentence per lens, dense in what the lens keeps.
    static let obviousSentences: [(WordCloudLens, String)] = [
        (.actions, "The ministers negotiated, signed and ratified the treaty, then departed."),
        (.descriptors, "The difficult, protracted and bitter negotiations produced a fragile, temporary settlement."),
        (.people, "President Eisenhower met Prime Minister Churchill and Secretary Dulles."),
        (.places, "The delegation travelled from Washington to Geneva, then to Paris and Moscow."),
        (.organizations, "The United Nations, NATO and the World Bank debated the proposal."),
    ]

    @Test("Tokenizer: each part-of-speech and entity lens keeps something from a sentence full of it (#1373)",
          arguments: obviousSentences)
    func lensKeepsObviousMembers(lens: WordCloudLens, text: String) {
        var counts: [String: Int] = [:]
        WordCloudTokenizer(stopwords: [], lens: lens).accumulate(from: text, into: &counts)
        Self.expectKeepsSomething(counts, lens: lens, text: text)
    }

    /// #1373's assertion, stated for the device it runs on.
    ///
    /// **Where the warm-up's request for the scheme this lens reads answered `available`** — the
    /// lexical classes for Topics, Actions and Descriptors, the name recogniser for the entity
    /// lenses — the lens must keep something. That is the guard: on the pre-fix tree the same
    /// non-empty assertion failed in the app for Topics, Actions and Descriptors on both iOS 27.0
    /// simulators (iPad Pro 13-inch (M5), iPhone 17e), the process's first tagging having been a
    /// lemma. On iOS 27.0 those two requests answered `available` in every launch whose warm-up line
    /// was recorded — the first attempt's 28 and review round 1's 75 (counted from their printed
    /// lines in review round 3), all on one iPhone 17e simulator — including the 26 that lost their
    /// lemmatiser, so the guard held on every run recorded there. It cannot fail on the iOS 26
    /// simulators, where nothing tags at all and, since #1373's review round 1, the warm-up does not
    /// ask for the assets (it records `notAsked`).
    ///
    /// **Where it did not answer, or was not asked** — iOS 26 — the lens must keep something exactly
    /// when the canary says it is supported, which is what lets the Word Cloud say "unavailable on this device"
    /// instead of drawing a zero. That is a real assertion there too: a canary claiming support on
    /// iOS 26.3 would fail it.
    static func expectKeepsSomething(_ counts: [String: Int], lens: WordCloudLens, text: String) {
        let verdict = NaturalLanguageReadiness.current
        let scheme: NLTagScheme = lens.isEntity ? .nameType : .lexicalClass
        if verdict.warmUp.answeredAvailable(for: scheme) {
            #expect(!counts.isEmpty, """
                \(lens.rawValue) kept nothing from “\(text)” although the \(scheme.rawValue) request \
                answered available — canary: \(verdict.health)
                """)
        } else {
            #expect(counts.isEmpty == !verdict.health.supports(lens), """
                \(lens.rawValue): the canary says supported=\(verdict.health.supports(lens)) but the \
                tokenizer kept \(counts) — assets: \(verdict.warmUp.assetRequests)
                """)
        }
    }

    @Test("Tokenizer: all-terms path unchanged (regression)")
    func allTermsRegression() {
        var counts: [String: Int] = [:]
        WordCloudTokenizer(stopwords: ["the", "a"], lens: .allTerms)
            .accumulate(from: "The treaty and a treaty.", into: &counts)
        #expect(counts["treaty"] == 2)
        #expect(counts["the"] == nil)
    }
}

// MARK: - WordCloudLayoutRotationTests

struct WordCloudLayoutRotationTests {

    private func sampleTerms(_ n: Int) -> [TermCount] {
        (0..<n).map { TermCount(term: "term\($0)word", count: 100 - $0) }
    }

    @Test("WordCloudLayout: placements are horizontal or vertical (0/90), and some rotate")
    func rotationAssignment() {
        let placed = WordCloudLayout.place(terms: sampleTerms(30),
                                           in: CGSize(width: 1000, height: 800))
        #expect(!placed.isEmpty)
        #expect(placed.allSatisfy { $0.rotationDegrees == 0 || $0.rotationDegrees == 90 })
        #expect(placed.contains { $0.rotationDegrees == 90 })   // vertical words exist
        #expect(placed.prefix(3).allSatisfy { $0.rotationDegrees == 0 }) // largest stay horizontal
    }

    @Test("WordCloudLayout: rotation assignment is deterministic across runs")
    func rotationDeterministic() {
        let size = CGSize(width: 900, height: 700)
        let a = WordCloudLayout.place(terms: sampleTerms(25), in: size)
        let b = WordCloudLayout.place(terms: sampleTerms(25), in: size)
        let aRot = Dictionary(uniqueKeysWithValues: a.map { ($0.term, $0.rotationDegrees) })
        for word in b { #expect(aRot[word.term] == word.rotationDegrees) }
    }
}

// MARK: - WordCloudCriteriaTests

/// Covers the criteria tightening: the bundled markings layer, markings filtering in
/// both the word and entity paths, and the tunable cache token.
struct WordCloudCriteriaTests {

    @Test("Markings layer loads from the bundle")
    func markingsLayerLoads() {
        #expect(WordCloudStopwords.markings.contains("top secret"))
        #expect(WordCloudStopwords.markings.contains("confidential"))
        #expect(WordCloudStopwords.markings.contains("priority"))
    }

    @Test("Tokenizer: markings drop document-chrome words from word lenses")
    func wordMarkingsExclude() {
        var counts: [String: Int] = [:]
        WordCloudTokenizer(stopwords: [], lens: .allTerms, markings: ["secret", "confidential"])
            .accumulate(from: "secret confidential treaty treaty", into: &counts)
        #expect(counts["secret"] == nil)
        #expect(counts["confidential"] == nil)
        #expect(counts["treaty"] == 2)
    }

    @Test("Tokenizer: markings can only remove an entity, never add one")
    func entityMarkingsExclude() {
        let text = "The delegation travelled to Paris for the talks."
        var plain: [String: Int] = [:]
        WordCloudTokenizer(stopwords: [], lens: .places)
            .accumulate(from: text, into: &plain)
        var filtered: [String: Int] = [:]
        WordCloudTokenizer(stopwords: [], lens: .places, markings: ["paris"])
            .accumulate(from: text, into: &filtered)
        #expect(filtered["Paris"] == nil)
        #expect(filtered.count <= plain.count)
    }

    @Test("Tokenizer: entity terms with digits are rejected")
    func entityRejectsDigits() {
        // A pure-digit / digit-bearing token must never count as a name even if the
        // recogniser tags it.
        var counts: [String: Int] = [:]
        WordCloudTokenizer(stopwords: [], lens: .organizations)
            .accumulate(from: "Article 19 and Resolution 242 were cited.", into: &counts)
        for key in counts.keys { #expect(!key.contains(where: { $0.isNumber })) }
    }

    @Test("Tuning cache token reflects each criterion")
    func tuningCacheToken() {
        let base = WordCloudTuning.standard.cacheToken
        #expect(WordCloudTuning(minimumLength: 5).cacheToken != base)
        #expect(WordCloudTuning(minimumCount: 3).cacheToken != base)
        #expect(WordCloudTuning(foldPlurals: false).cacheToken != base)
        #expect(WordCloudTuning(filterMarkings: false).cacheToken != base)
        #expect(WordCloudTuning.standard.filterMarkings) // markings on by default
    }
}

// MARK: - WordCloudSettingsStoreTests

/// Round-trips the user-managed stop lists and verifies the revision bump that
/// drives recompute.
struct WordCloudSettingsStoreTests {

    @Test("Settings store: global and per-lens stop lists round-trip and bump revision")
    func stopListRoundTrip() {
        let global = "zzqq-global-probe"
        let lensWord = "zzqq-lens-probe"
        // Start clean in case a prior run left state.
        WordCloudSettings.removeGlobalStopword(global)
        WordCloudSettings.removeLensStopword(lensWord, lens: .people)

        let beforeRevision = WordCloudSettings.revision
        WordCloudSettings.addGlobalStopword(global)
        #expect(WordCloudSettings.globalStopwords.contains(global))
        // The global list is shared by every lens's assembled extras.
        #expect(WordCloudSettings.extraStopwords(for: .topics).contains(global))
        #expect(WordCloudSettings.revision > beforeRevision)

        WordCloudSettings.addLensStopword(lensWord, lens: .people)
        #expect(WordCloudSettings.lensStopwords(.people).contains(lensWord))
        #expect(!WordCloudSettings.lensStopwords(.places).contains(lensWord))
        #expect(WordCloudSettings.extraStopwords(for: .people).contains(lensWord))
        #expect(!WordCloudSettings.extraStopwords(for: .places).contains(lensWord))

        // Cleanup.
        WordCloudSettings.removeGlobalStopword(global)
        WordCloudSettings.removeLensStopword(lensWord, lens: .people)
        #expect(!WordCloudSettings.globalStopwords.contains(global))
        #expect(!WordCloudSettings.lensStopwords(.people).contains(lensWord))
    }

    @Test("Settings store: tuning clamps to safe minimums")
    func tuningClamps() {
        // Defaults are sane even when nothing is stored.
        let tuning = WordCloudSettings.tuning
        #expect(tuning.minimumLength >= 2)
        #expect(tuning.minimumCount >= 1)
    }
}

/// `WordCloudResult.visibleTerms(excluding:)` — the pure filter behind the #233
/// non-persistent "Hide in this word cloud" action.
struct WordCloudSessionHideTests {

    private func result() -> WordCloudResult {
        WordCloudResult(
            terms: [
                TermCount(term: "Diplomacy", count: 100),
                TermCount(term: "treaty", count: 60),
                TermCount(term: "Embassy", count: 40),
            ],
            documentCount: 5,
            totalTokenCount: 200
        )
    }

    @Test("visibleTerms: empty hidden set returns the terms unchanged (identity)")
    func emptyHiddenReturnsAll() {
        let r = result()
        let visible = r.visibleTerms(excluding: [])
        #expect(visible.map(\.term) == ["Diplomacy", "treaty", "Embassy"])
    }

    @Test("visibleTerms: hiding is case-insensitive on the bare term")
    func caseInsensitive() {
        let r = result()
        // Hidden words are stored lowercased; a differently-cased term still drops.
        let visible = r.visibleTerms(excluding: ["diplomacy", "embassy"])
        #expect(visible.map(\.term) == ["treaty"])
    }

    @Test("visibleTerms: preserves order and count of the surviving terms")
    func preservesOrderAndCount() {
        let r = result()
        let visible = r.visibleTerms(excluding: ["treaty"])
        #expect(visible.map(\.term) == ["Diplomacy", "Embassy"])
        #expect(visible.map(\.count) == [100, 40])
    }

    @Test("visibleTerms: a hidden word not present is a no-op")
    func unknownHiddenIsNoOp() {
        let r = result()
        let visible = r.visibleTerms(excluding: ["summit"])
        #expect(visible.count == r.terms.count)
    }

    @Test("visibleTerms: hiding everything visible yields an empty list")
    func hideAll() {
        let r = result()
        let visible = r.visibleTerms(excluding: ["diplomacy", "treaty", "embassy"])
        #expect(visible.isEmpty)
    }
}

// MARK: - #1373: what the Word Cloud shows when a lens keeps nothing

/// `WordCloudDisplayState.resolve` — the decision `WordCloudView`'s body renders from.
///
/// Pure, so it fails on any destination. Against the pre-#1373 decision (an empty result reached
/// the "No Terms" screen only under All terms, and fell through to the cloud canvas otherwise) the
/// first test failed for Topics, Actions and Descriptors — the three lenses that are not
/// signal-dependent, so nothing else caught their zero.
struct WordCloudDisplayStateTests {

    private func result(terms: Int, documents: Int, analysis: NaturalLanguageHealth? = .fullyWorking)
    -> WordCloudResult {
        var r = WordCloudResult(
            terms: (0..<terms).map { TermCount(term: "term\($0)word", count: 100 - $0) },
            documentCount: documents, totalTokenCount: terms * 10)
        r.languageAnalysis = analysis
        return r
    }

    private func resolve(_ result: WordCloudResult, lens: WordCloudLens,
                         analysis: NaturalLanguageHealth? = .fullyWorking,
                         service: Bool = true, loading: Bool = false,
                         error: String? = nil) -> WordCloudDisplayState {
        WordCloudDisplayState.resolve(serviceAvailable: service, isLoading: loading,
                                      errorMessage: error, result: result, lens: lens,
                                      languageAnalysis: analysis)
    }

    /// A tagger that lost its lexical classes and kept everything else.
    private static let unclassified = NaturalLanguageHealth(lemmatizes: true, classifiesWords: false,
                                                            recognizesNames: true)

    /// The decision half of the plan's view-state test; `WordCloudMainAreaRenderTests` renders it.
    @Test("Zero terms from more than zero documents is never the terms state, under any lens or verdict")
    func zeroTermsFromDocumentsIsNeverTheTermsState() {
        let verdicts: [NaturalLanguageHealth?] = [
            nil, .fullyWorking,
            NaturalLanguageHealth(lemmatizes: false, classifiesWords: true, recognizesNames: true),
            NaturalLanguageHealth(lemmatizes: true, classifiesWords: false, recognizesNames: true),
            NaturalLanguageHealth(lemmatizes: true, classifiesWords: true, recognizesNames: false),
        ]
        var checked = 0
        for lens in WordCloudLens.allCases {
            for verdict in verdicts {
                let state = resolve(result(terms: 0, documents: 4_591), lens: lens, analysis: verdict)
                #expect(state != .terms,
                        "\(lens.rawValue) under \(String(describing: verdict)) would draw an empty canvas")
                checked += 1
            }
        }
        #expect(checked == WordCloudLens.allCases.count * verdicts.count)
    }

    @Test("A working tagger's empty result from documents is 'no terms', named for the lens")
    func workingTaggerEmptyIsNoTerms() {
        for lens in WordCloudLens.allCases {
            #expect(resolve(result(terms: 0, documents: 12), lens: lens) == .noTerms(lens))
        }
    }

    @Test("No indexed documents is its own screen, under every lens")
    func noDocumentsIsNoIndexedText() {
        for lens in WordCloudLens.allCases {
            #expect(resolve(result(terms: 0, documents: 0), lens: lens) == .noIndexedText)
        }
        // Before the verdict has settled too: an empty scope is empty whatever the tagger does.
        #expect(resolve(result(terms: 0, documents: 0), lens: .topics, analysis: nil) == .noIndexedText)
    }

    @Test("A lens the tagger cannot serve says so — before the empty checks, since it was never counted")
    func unsupportedLensIsUnavailable() {
        let nameless = NaturalLanguageHealth(lemmatizes: true, classifiesWords: true, recognizesNames: false)
        let unclassified = NaturalLanguageHealth(lemmatizes: true, classifiesWords: false, recognizesNames: true)
        for lens in [WordCloudLens.people, .places, .organizations] {
            // `.empty` is what `load()` leaves for a lens it did not compute: 0 documents, which the
            // no-indexed-text check would otherwise have blamed on the scope.
            #expect(resolve(.empty, lens: lens, analysis: nameless) == .lensUnavailable(lens, nameless))
            #expect(resolve(.empty, lens: lens, analysis: unclassified) == .noIndexedText)
        }
        for lens in [WordCloudLens.topics, .actions, .descriptors] {
            #expect(resolve(.empty, lens: lens, analysis: unclassified) == .lensUnavailable(lens, unclassified))
            #expect(resolve(.empty, lens: lens, analysis: nameless) == .noIndexedText)
        }
        // No lemmatiser leaves every lens available: it counts printed forms instead.
        let unlemmatised = NaturalLanguageHealth(lemmatizes: false, classifiesWords: true, recognizesNames: true)
        for lens in WordCloudLens.allCases {
            #expect(resolve(result(terms: 30, documents: 9), lens: lens, analysis: unlemmatised) == .terms)
        }
    }

    @Test("An unavailable lens's message offers exactly the lenses the failure in hand leaves working (#1373)")
    func unavailableMessageOffersTheLensesThatStillWork() {
        // The two taggers fail independently, so which lenses still work depends on which one
        // failed: without names, Topics, Actions and Descriptors still draw; without lexical
        // classes, People, Places and Organizations do; without either, only the three lenses that
        // read neither. A fixed list — "All terms, Concepts and Sentiment" — was right only for
        // the third shape. Two lenses per shape, and each case checks every other lens both ways.
        let nameless = NaturalLanguageHealth(lemmatizes: true, classifiesWords: true, recognizesNames: false)
        let neither = NaturalLanguageHealth(lemmatizes: false, classifiesWords: false, recognizesNames: false)
        let cases: [(lens: WordCloudLens, health: NaturalLanguageHealth, working: Set<WordCloudLens>)] = [
            (.people, nameless, [.allTerms, .topics, .actions, .descriptors, .concepts, .sentiment]),
            (.organizations, nameless, [.allTerms, .topics, .actions, .descriptors, .concepts, .sentiment]),
            (.topics, Self.unclassified, [.allTerms, .people, .places, .organizations, .concepts, .sentiment]),
            (.descriptors, Self.unclassified, [.allTerms, .people, .places, .organizations, .concepts, .sentiment]),
            (.places, neither, [.allTerms, .concepts, .sentiment]),
            (.actions, neither, [.allTerms, .concepts, .sentiment]),
        ]
        for (lens, health, working) in cases {
            let message = WordCloudDisplayState.lensUnavailableDetail(for: lens, health: health)
            // The lens in hand is named once, in quotation marks; what is left is the offer.
            let quoted = "“\(lens.label)”"
            #expect(message.components(separatedBy: quoted).count == 2,
                    "\(lens.rawValue): the message must name the lens it cannot draw once — \(message)")
            let offer = message.replacingOccurrences(of: quoted, with: "")
            for other in WordCloudLens.allCases where other != lens {
                #expect(offer.contains(other.label) == working.contains(other),
                        "\(lens.rawValue) under \(health): \(other.label) \(working.contains(other) ? "still works and is not offered" : "does not work and is offered") — \(message)")
            }
            // Which tagger failed is the lens's own, so the explanation follows the lens.
            #expect(message.contains(lens.isEntity ? "recognizing names" : "nouns, verbs, and adjectives"),
                    "\(lens.rawValue): \(message)")
        }
    }

    @Test("An unknown verdict never reports a lens unavailable — it has not been measured yet")
    func unknownVerdictIsNotUnavailable() {
        for lens in WordCloudLens.allCases {
            #expect(resolve(result(terms: 30, documents: 9), lens: lens, analysis: nil) == .terms)
        }
    }

    @Test("A few terms under a signal-dependent lens is 'not enough signal'; one term elsewhere is a cloud")
    func signalThresholdStillApplies() {
        for lens in WordCloudLens.allCases {
            let state = resolve(result(terms: 1, documents: 9), lens: lens)
            #expect(state == (lens.isSignalDependent ? .insufficientSignal(lens) : .terms),
                    "\(lens.rawValue): \(state)")
        }
        #expect(resolve(result(terms: WordCloudLens.people.minimumSignalTerms, documents: 9),
                        lens: .people) == .terms)
    }

    @Test("Service, loading and failure come first, in that order")
    func wholeScreenStatesComeFirst() {
        let r = result(terms: 0, documents: 9)
        #expect(resolve(r, lens: .topics, service: false, loading: true, error: "x") == .serviceUnavailable)
        #expect(resolve(r, lens: .topics, loading: true, error: "x") == .loading)
        #expect(resolve(r, lens: .topics, error: "x") == .failed("x"))
    }

    @Test("Only the whole-screen states drop the lens chips: an empty or unavailable lens keeps them")
    func chromeFramesEveryLensState() {
        #expect(WordCloudDisplayState.lensUnavailable(.topics, Self.unclassified).showsCloudChrome)
        #expect(WordCloudDisplayState.noTerms(.topics).showsCloudChrome)
        #expect(WordCloudDisplayState.insufficientSignal(.people).showsCloudChrome)
        #expect(WordCloudDisplayState.terms.showsCloudChrome)
        #expect(!WordCloudDisplayState.serviceUnavailable.showsCloudChrome)
        #expect(!WordCloudDisplayState.loading.showsCloudChrome)
        #expect(!WordCloudDisplayState.failed("x").showsCloudChrome)
        #expect(!WordCloudDisplayState.noIndexedText.showsCloudChrome)
    }

    @Test("Every lens's 'nothing found' message is its own, and says the documents were read")
    func noTermsMessagesAreWordedForTheLens() {
        let messages = WordCloudLens.allCases.map { WordCloudDisplayState.noTermsDetail(for: $0) }
        #expect(Set(messages).count == WordCloudLens.allCases.count, "two lenses share a message")
        for message in messages {
            #expect(message.contains("were read"),
                    "a 'nothing found' message must say the documents WERE read: \(message)")
            #expect(!message.contains("no indexed text"))
        }
    }

    @Test("The header hides its count only for a lens that was never counted")
    func headerCountHiddenOnlyForUnavailableLens() {
        #expect(WordCloudDisplayState.lensUnavailable(.topics, Self.unclassified).isLensUnavailable)
        #expect(!WordCloudDisplayState.noTerms(.topics).isLensUnavailable)
        #expect(!WordCloudDisplayState.terms.isLensUnavailable)
    }

    @Test("'Counted as printed' shows exactly for a word lens whose own stamp says the lemmatiser failed")
    func countedAsPrintedConditions() {
        let unlemmatised = NaturalLanguageHealth(lemmatizes: false, classifiesWords: true, recognizesNames: true)
        // The one case that shows it…
        #expect(WordCloudDisplayState.countedAsPrinted(result(terms: 5, documents: 2, analysis: unlemmatised),
                                               lens: .allTerms))
        // …and one fixture per condition that withholds it.
        #expect(!WordCloudDisplayState.countedAsPrinted(result(terms: 5, documents: 2, analysis: unlemmatised),
                                                lens: .people),
                "entity lenses never lemmatise, so the caption would say nothing true")
        #expect(!WordCloudDisplayState.countedAsPrinted(result(terms: 5, documents: 2, analysis: .fullyWorking),
                                                lens: .allTerms))
        #expect(!WordCloudDisplayState.countedAsPrinted(result(terms: 5, documents: 2, analysis: nil),
                                                lens: .allTerms),
                "an unstamped result is unknown, not unlemmatised")
        #expect(!WordCloudDisplayState.countedAsPrinted(result(terms: 0, documents: 2, analysis: unlemmatised),
                                                lens: .allTerms),
                "nothing was counted, so there is nothing to caption")
    }

    @Test("Every surface's 'counted as printed' wording appears exactly when the rule says so, and says what it means")
    func countedAsPrintedWordingFollowsTheRule() {
        let unlemmatised = NaturalLanguageHealth(lemmatizes: false, classifiesWords: true, recognizesNames: true)
        let wordings: [(String, (WordCloudResult, WordCloudLens) -> String?)] = [
            ("header note", WordCloudDisplayState.countedAsPrintedNote),
            ("CSV caveat", WordCloudDisplayState.countedAsPrintedCaveat),
            ("image caption segment", WordCloudDisplayState.countedAsPrintedCaptionSegment),
            ("collection plate line", WordCloudDisplayState.countedAsPrintedPlateLine),
        ]
        let cases: [(WordCloudResult, WordCloudLens)] = [
            (result(terms: 5, documents: 2, analysis: unlemmatised), .allTerms),
            (result(terms: 5, documents: 2, analysis: unlemmatised), .concepts),
            (result(terms: 5, documents: 2, analysis: unlemmatised), .people),
            (result(terms: 5, documents: 2, analysis: .fullyWorking), .allTerms),
            (result(terms: 5, documents: 2, analysis: nil), .allTerms),
            (result(terms: 0, documents: 2, analysis: unlemmatised), .allTerms),
        ]
        var shown = 0
        for (name, wording) in wordings {
            for (counted, lens) in cases {
                let text = wording(counted, lens)
                #expect((text != nil) == WordCloudDisplayState.countedAsPrinted(counted, lens: lens),
                        "\(name) under \(lens.rawValue): \(String(describing: text))")
                if let text {
                    shown += 1
                    #expect(text.localizedCaseInsensitiveContains("counted as printed"),
                            "\(name) must name the method: \(text)")
                }
            }
        }
        // Two cases show it (All terms and Concepts counted without lemmas), for each of four wordings.
        #expect(shown == 8)
        // The CSV caveat is the one a reader meets without the app: it has to say what differs.
        let caveat = WordCloudDisplayState.countedAsPrintedCaveat(
            result(terms: 5, documents: 2, analysis: unlemmatised), lens: .allTerms) ?? ""
        #expect(caveat.contains("dictionary forms") && caveat.contains("cannot be compared"), "\(caveat)")
    }

    @Test("The header's count line is withheld only for a lens that was never counted")
    func headerCountLineWithheldOnlyForUnavailableLens() {
        #expect(WordCloudDisplayState.headerCountLine(for: .lensUnavailable(.topics, Self.unclassified), shownTerms: 0,
                                                      documentCount: 0) == nil)
        for state: WordCloudDisplayState in [.noTerms(.topics), .insufficientSignal(.people), .terms] {
            let line = WordCloudDisplayState.headerCountLine(for: state, shownTerms: 12, documentCount: 4_591)
            // Grouped since #1374: this case had pinned the ungrouped "4591", the defect itself.
            #expect(line == "12 terms from \(4_591.formatted()) documents",
                    "\(state): \(String(describing: line))")
        }
    }
}

// MARK: - #1373: what the main area actually draws

/// Renders `WordCloudMainArea` — the view `WordCloudView` draws its main area with — and looks at the
/// pixels, so the test sees what is drawn and not only the decision (#1373).
///
/// The terms surface is a magenta fill no system view draws. #1373's blank panel was the terms
/// surface drawn for a state with nothing to draw; here it would show as magenta. And a state that
/// drew nothing at all would be a blank panel too, so each empty state must also put ink down.
///
/// Rendered in a window of the test host's scene, through UIKit's `drawHierarchy`, not with
/// `ImageRenderer`: `ContentUnavailableView` is UIKit-backed on iOS, and `ImageRenderer` drew every
/// empty state as zero pixels — measured on the iPhone 17 (iOS 26.3) — which would have made "draws
/// its message" unassertable.
@Suite("Word cloud — what the main area draws (#1373)")
@MainActor
struct WordCloudMainAreaRenderTests {

    private static let size = CGSize(width: 320, height: 320)

    /// Renders `state` with a magenta terms surface, in light mode on a white window, and counts the
    /// magenta pixels and the inked ones (anything not the white ground).
    private func render(_ state: WordCloudDisplayState) throws -> (magenta: Int, inked: Int) {
        #if canImport(UIKit)
        let scene = try #require(
            UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
            "The test host has no window scene to render in")
        let view = WordCloudMainArea(state: state) { Color(red: 1, green: 0, blue: 1) }
            .frame(width: Self.size.width, height: Self.size.height)
            .background(Color.white)
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(origin: .zero, size: Self.size)
        window.overrideUserInterfaceStyle = .light
        window.rootViewController = UIHostingController(rootView: view)
        window.isHidden = false
        window.layoutIfNeeded()
        defer {
            window.isHidden = true
            window.rootViewController = nil
        }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(bounds: window.bounds, format: format).image { _ in
            _ = window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        let cgImage = try #require(image.cgImage, "no image for \(state)")
        let width = cgImage.width, height = cgImage.height
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let context = try #require(CGContext(
            data: &pixels, width: width, height: height, bitsPerComponent: 8,
            bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        var magenta = 0, inked = 0
        for index in stride(from: 0, to: pixels.count, by: 4) {
            let (r, g, b) = (pixels[index], pixels[index + 1], pixels[index + 2])
            if r < 235 || g < 235 || b < 235 { inked += 1 }
            if r > 240 && g < 16 && b > 240 { magenta += 1 }
        }
        return (magenta, inked)
        #else
        Issue.record("rendering needs UIKit")
        return (0, 0)
        #endif
    }

    @Test("Zero terms from more than zero documents never renders the terms surface, under any lens or verdict — and draws its message instead")
    func zeroTermsFromDocumentsNeverRendersTheCanvas() throws {
        // The control first: the terms state does draw the surface, or the render proves nothing.
        let terms = try render(.terms)
        #expect(terms.magenta > Int(Self.size.width * Self.size.height) / 2,
                "the terms state drew \(terms.magenta) magenta pixels — the surface is not reaching the render")

        let verdicts: [NaturalLanguageHealth?] = [
            nil, .fullyWorking,
            NaturalLanguageHealth(lemmatizes: false, classifiesWords: true, recognizesNames: true),
            NaturalLanguageHealth(lemmatizes: true, classifiesWords: false, recognizesNames: true),
            NaturalLanguageHealth(lemmatizes: true, classifiesWords: true, recognizesNames: false),
        ]
        var rendered = 0
        for lens in WordCloudLens.allCases {
            for verdict in verdicts {
                var empty = WordCloudResult(terms: [], documentCount: 4_591, totalTokenCount: 0)
                empty.languageAnalysis = verdict
                let state = WordCloudDisplayState.resolve(
                    serviceAvailable: true, isLoading: false, errorMessage: nil, result: empty,
                    lens: lens, languageAnalysis: verdict)
                let drawn = try render(state)
                #expect(drawn.magenta == 0,
                        "\(lens.rawValue) under \(String(describing: verdict)) → \(state) drew the terms surface")
                #expect(drawn.inked > 200,
                        "\(lens.rawValue) → \(state) drew nothing (\(drawn.inked) pixels): the reader would see a blank panel")
                rendered += 1
            }
        }
        #expect(rendered == WordCloudLens.allCases.count * verdicts.count)
    }

    @Test("A lens the tagger cannot serve, and a thin signal-dependent lens, draw their messages and not the surface")
    func unavailableAndThinLensesDrawTheirMessages() throws {
        let unclassified = NaturalLanguageHealth(lemmatizes: true, classifiesWords: false, recognizesNames: true)
        let nameless = NaturalLanguageHealth(lemmatizes: true, classifiesWords: true, recognizesNames: false)
        for state: WordCloudDisplayState in [.lensUnavailable(.topics, unclassified), .lensUnavailable(.people, nameless),
                                             .insufficientSignal(.concepts)] {
            let drawn = try render(state)
            #expect(drawn.magenta == 0, "\(state) drew the terms surface")
            #expect(drawn.inked > 200, "\(state) drew nothing")
        }
    }
}

// MARK: - #1373: the verdict travels with the result

/// A result carries the tagger verdict it was counted under, and the disk cache trusts only that.
struct WordCloudLanguageAnalysisStampTests {

    private let unlemmatised = NaturalLanguageHealth(lemmatizes: false, classifiesWords: true, recognizesNames: true)
    private let unclassified = NaturalLanguageHealth(lemmatizes: true, classifiesWords: false, recognizesNames: true)

    private func stamped(_ analysis: NaturalLanguageHealth?, lens: WordCloudLens = .topics) -> WordCloudResult {
        var r = WordCloudResult(terms: [TermCount(term: "treaty", count: 4)],
                                documentCount: 2, totalTokenCount: 9)
        r.lens = lens
        r.languageAnalysis = analysis
        return r
    }

    @Test("A stored result is reused only when its own stamp says the lens was counted as designed")
    func diskReuseNeedsAGoodStamp() {
        #expect(WordFrequencyService.isReusable(stamped(.fullyWorking), for: .topics))
        #expect(!WordFrequencyService.isReusable(stamped(nil), for: .topics),
                "an entry written before #1373 cannot say whether its tagger worked")
        #expect(!WordFrequencyService.isReusable(stamped(unclassified), for: .topics))
        #expect(!WordFrequencyService.isReusable(stamped(unlemmatised), for: .allTerms))
        // Entity lenses never lemmatise, so a lemma failure does not disqualify them.
        #expect(WordFrequencyService.isReusable(stamped(unlemmatised, lens: .people), for: .people))
    }

    /// #1421 review: the disk key fingerprints the index by its document count, which the v59
    /// re-index left unchanged while it rewrote 313,949 bodies. The index stamp is what tells a count
    /// read from the old text from one read from the new, so a result is reused only at the version
    /// it was counted at — one per conjunct: an older version, a newer one, and no stamp at all.
    @Test("A stored result is reused only at the index version it was counted at (#1421 review)")
    func diskReuseNeedsTheInstalledIndexVersion() {
        var current = stamped(.fullyWorking)
        current.indexVersion = 59
        #expect(WordFrequencyService.isReusable(current, for: .topics, indexVersion: 59),
                "control: a good tagger stamp at the installed version must be reused")
        #expect(!WordFrequencyService.isReusable(current, for: .topics, indexVersion: 60),
                "a count read from the text an older index held was reused after the re-index")
        var newer = current
        newer.indexVersion = 60
        #expect(!WordFrequencyService.isReusable(newer, for: .topics, indexVersion: 59))
        #expect(!WordFrequencyService.isReusable(stamped(.fullyWorking), for: .topics, indexVersion: 59),
                "an entry written before the index stamp cannot say which text it counted")
        var badTagger = stamped(unclassified)
        badTagger.indexVersion = 59
        #expect(!WordFrequencyService.isReusable(badTagger, for: .topics, indexVersion: 59),
                "the index stamp must not excuse a tagger that failed the lens")
    }

    @Test("A result is written to disk only when every tagger its lens reads worked")
    func diskWriteNeedsAWorkingTagger() {
        #expect(WordFrequencyService.isPersistable(countedUnder: .fullyWorking, lens: .topics))
        #expect(!WordFrequencyService.isPersistable(countedUnder: unclassified, lens: .topics))
        #expect(!WordFrequencyService.isPersistable(countedUnder: unlemmatised, lens: .allTerms))
        #expect(WordFrequencyService.isPersistable(countedUnder: unlemmatised, lens: .people))
    }

    @Test("The stamp survives the disk cache's JSON round trip, and an old entry decodes without one")
    func stampRoundTrips() throws {
        var result = stamped(unlemmatised)
        result.indexVersion = 59
        let data = try JSONEncoder().encode(result)
        let decoded = try JSONDecoder().decode(WordCloudResult.self, from: data)
        #expect(decoded.languageAnalysis == unlemmatised)
        #expect(decoded.indexVersion == 59, "the index stamp (#1421 review) must survive the disk")
        let legacy = Data(#"{"terms":[],"documentCount":1,"totalTokenCount":0}"#.utf8)
        #expect(try JSONDecoder().decode(WordCloudResult.self, from: legacy).languageAnalysis == nil)
        #expect(try JSONDecoder().decode(WordCloudResult.self, from: legacy).indexVersion == nil)
    }

    @Test("Hiding a word keeps every stamp, so the keyness gate still reads the result's own verdict")
    func hidingAWordKeepsTheStamps() {
        var counted = stamped(unlemmatised, lens: .allTerms)
        counted.indexVersion = 59
        let hidden = counted.removingTerm("TREATY")
        #expect(hidden.terms.isEmpty)
        #expect(hidden.documentCount == 2)
        #expect(hidden.totalTokenCount == 9)
        #expect(hidden.lens == .allTerms)
        #expect(hidden.languageAnalysis == unlemmatised)
        #expect(hidden.indexVersion == 59)
    }
}

// MARK: - #1373: nothing tags before the warm-up

/// Where the app gets its taggers, and when the warm-up starts.
///
/// The scans are the structural half; the runtime half is `WordCloudLensTests` on an iOS 27.0
/// simulator and `NaturalLanguageReadinessWarmUpTests` below.
struct NaturalLanguageReadinessScanTests {

    static let repoRoot = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()

    /// Every directory `project.yml` compiles into the app targets (`AppSourceTreeTests` holds the
    /// list to that file).
    private static let appSourceDirectories = AppSourceTree.compiledDirectories

    /// `source` with each line's `//` comment removed, so a comment naming a call is not a call.
    static func code(_ source: String) -> String {
        source.components(separatedBy: "\n").map { line -> String in
            guard let slashes = line.range(of: "//") else { return line }
            return String(line[..<slashes.lowerBound])
        }.joined(separator: "\n")
    }

    /// The body of the first brace block that follows `start`, braces balanced.
    static func braceBody(in text: String, after start: String.Index) -> Range<String.Index>? {
        guard let open = text[start...].firstIndex(of: "{") else { return nil }
        var depth = 0
        var index = open
        while index < text.endIndex {
            if text[index] == "{" { depth += 1 }
            if text[index] == "}" {
                depth -= 1
                if depth == 0 { return text.index(after: open)..<index }
            }
            index = text.index(after: index)
        }
        return nil
    }

    @Test("The app constructs an NLTagger in exactly one place: the gate's private factory")
    func nlTaggerIsConstructedOnlyBehindTheGate() throws {
        var filesScanned = 0
        var sites: [String] = []
        for directory in Self.appSourceDirectories {
            let root = Self.repoRoot.appending(path: directory)
            let urls = (FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil)?
                .compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" } ?? [])
            for url in urls {
                filesScanned += 1
                let text = Self.code(try String(contentsOf: url, encoding: .utf8))
                // `NLTagger(`, `NLTagger.init(` and either spelled with spaces: every way to call the
                // initialiser, not only the usual one.
                for (number, line) in text.components(separatedBy: "\n").enumerated()
                where line.range(of: #"NLTagger\s*(\.\s*init\s*)?\("#, options: .regularExpression) != nil {
                    sites.append("\(directory)/\(url.lastPathComponent):\(number + 1)")
                }
            }
        }
        #expect(filesScanned > 500, "scanned only \(filesScanned) files — the walk is not reaching the app")
        #expect(sites.count == 1 && sites.first?.hasPrefix("WordCloudKit/NaturalLanguageReadiness.swift:") == true,
                "NLTagger( constructed at \(sites) — every tagger must come from NaturalLanguageReadiness.tagger(tagSchemes:), after the warm-up")

        // …and that one place is the private factory, which only the gate and the canary call.
        let gate = Self.code(try String(contentsOf: Self.repoRoot.appending(
            path: "WordCloudKit/NaturalLanguageReadiness.swift"), encoding: .utf8))
        let declaration = try #require(gate.range(of: "private static func makeTagger("))
        let body = try #require(Self.braceBody(in: gate, after: declaration.upperBound))
        #expect(gate[body].contains("NLTagger(tagSchemes:"), "the one NLTagger( is not inside makeTagger")
    }

    @Test("The gate reads the verdict before it builds a tagger (#1373)")
    func taggerReadsTheVerdictBeforeItBuilds() throws {
        // The gate is one line — `_ = verdict` inside `tagger(tagSchemes:)` — and no runtime test
        // reliably sees it any more. The warm-up started in `FRUSExplorerApp.init` (#1373; the first
        // foreground on iOS since #1539), 1.8–3.4 s into the process on the iPhone 17e, and a test's first tagging comes 2.4–4.7 s in, so in most
        // launches the verdict has settled before any test asks for a tagger and deleting the line
        // fails nothing that tags. So the order is pinned where it is written, scoped to that
        // one function's body: a read of `verdict` (not `settledVerdict`, which does not wait), and
        // then the call to `makeTagger`.
        let gate = Self.code(try String(contentsOf: Self.repoRoot.appending(
            path: "WordCloudKit/NaturalLanguageReadiness.swift"), encoding: .utf8))
        let declaration = try #require(
            gate.range(of: "public static func tagger(tagSchemes: [NLTagScheme]) -> NLTagger"),
            "tagger(tagSchemes:) is no longer declared as expected")
        let body = String(gate[try #require(Self.braceBody(in: gate, after: declaration.upperBound))])
        let build = try #require(body.range(of: "makeTagger("),
                                 "tagger(tagSchemes:) no longer builds its tagger through makeTagger")
        let wait = try #require(body.range(of: #"\bverdict\b"#, options: .regularExpression),
                                "tagger(tagSchemes:) no longer reads the verdict, so nothing makes the warm-up precede the process's first tagging")
        #expect(wait.upperBound <= build.lowerBound,
                "tagger(tagSchemes:) builds its tagger before it reads the verdict")
    }

    @Test("An asset answer reaches its waiter under the lock that takes its scheme out of flight (#1539 review round 2)")
    func anAnswerLeavesFlightAndReachesItsWaiterTogether() throws {
        // Round 1 took the answered scheme out of flight under the engine's lock and put the answer
        // in its waiter's box after the lock, so a waiter whose deadline fell between the two found
        // the scheme out of flight and its box empty, and recorded a request that had answered as
        // timed out. No runtime test reaches that window: it lay between two statements on the
        // answering thread, with no seam between them. So the delivery is pinned where it is
        // written: the file's one `.deliver(` is inside the `state.withLock` closure of `answered`,
        // beside the removal from `inFlight`.
        let engine = Self.code(try String(contentsOf: Self.repoRoot.appending(
            path: "WordCloudKit/NaturalLanguageReadiness.swift"), encoding: .utf8))
        let deliveries = engine.components(separatedBy: ".deliver(").count - 1
        #expect(deliveries == 1, "the engine delivers an answer in \(deliveries) places; expected one, in `answered`")
        let declaration = try #require(engine.range(of: "private func answered("),
                                       "answered(_:_:into:seconds:) is no longer declared as expected")
        let body = String(engine[try #require(Self.braceBody(in: engine, after: declaration.upperBound))])
        let lock = try #require(body.range(of: "state.withLock"), "answered no longer takes the engine's lock")
        let held = String(body[try #require(Self.braceBody(in: body, after: lock.upperBound))])
        #expect(held.contains("inFlight.remove("), "answered no longer takes the scheme out of flight under the lock")
        #expect(held.contains(".deliver("),
                "answered delivers the answer outside the lock that takes its scheme out of flight")
    }

    @Test("Each app init installs the language-analysis lifecycle before anything can tag, and only the Mac's starts the warm-up (#1373, #1539)")
    func initsInstallTheLifecycleBeforeAnythingCanTag() throws {
        // #1373 started the warm-up first thing in both inits, so its wait was paid out of sight.
        // #1539: on iPhone and iPad a background launch — a CloudKit push, a background task, a
        // finished download — runs the init too, and a warm-up started there can be suspended
        // mid-wait and resumed hours later with its deadline long past. So the iOS init must not
        // start it: it installs the lifecycle first, which defers every first use to the first
        // foreground and starts the warm-up there. A Mac has no background launch, so its init starts
        // the warm-up and then installs the lifecycle, which re-checks on each activation. Each init
        // is told apart by the `#if os(...)` above it, and each platform must have exactly one.
        let app = Self.code(try String(contentsOf: Self.repoRoot.appending(
            path: "FRUSExplorer/App/FRUSExplorerApp.swift"), encoding: .utf8))
        var statements: [String: [[String]]] = [:]
        var searchFrom = app.startIndex
        while let found = app.range(of: "    init() {", range: searchFrom..<app.endIndex) {
            let platform = try #require(app[..<found.lowerBound].components(separatedBy: "\n")
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .last { $0.hasPrefix("#if os(") }, "an init() with no #if os(...) above it")
            let body = try #require(Self.braceBody(in: app, after: found.lowerBound))
            statements[platform, default: []].append(app[body].components(separatedBy: "\n")
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty })
            searchFrom = found.upperBound
        }
        #expect(statements.keys.sorted() == ["#if os(iOS)", "#if os(macOS)"]
                    && statements.values.allSatisfy { $0.count == 1 },
                "expected one iOS and one macOS init, found \(statements.mapValues(\.count))")

        let iOS = try #require(statements["#if os(iOS)"]?.first, "no init() under #if os(iOS)")
        #expect(iOS.first == "LanguageAnalysisLifecycle.install()",
                "the iOS init starts with \(iOS.first ?? "nothing"), not the lifecycle")

        let mac = try #require(statements["#if os(macOS)"]?.first, "no init() under #if os(macOS)")
        #expect(Array(mac.prefix(2)) == ["NaturalLanguageReadiness.beginWarmUp()", "LanguageAnalysisLifecycle.install()"],
                "the macOS init starts with \(Array(mac.prefix(2)))")
    }

    @Test("The Mac's init is the app's one call that starts the warm-up (#1539)")
    func onlyTheMacInitStartsTheWarmUp() throws {
        // Everything else that runs in an iOS background launch — the app delegate's callbacks (the
        // background URL-session wake-up among them), AppState's boot, the search boot — must leave
        // the warm-up to the first foreground. Fails on a `beginWarmUp()` anywhere but the macOS
        // init, in any file the app compiles; `initsInstallTheLifecycleBeforeAnythingCanTag` above
        // pins the order inside each init.
        var sites: [String] = []
        var filesScanned = 0
        for directory in Self.appSourceDirectories {
            let root = Self.repoRoot.appending(path: directory)
            let urls = (FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil)?
                .compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" } ?? [])
            for url in urls {
                filesScanned += 1
                let text = Self.code(try String(contentsOf: url, encoding: .utf8))
                for (number, line) in text.components(separatedBy: "\n").enumerated()
                where line.range(of: #"\bbeginWarmUp\s*\("#, options: .regularExpression) != nil
                    && !line.contains("func beginWarmUp(") {
                    sites.append("\(directory)/\(url.lastPathComponent):\(number + 1)")
                }
            }
        }
        #expect(filesScanned > 500, "scanned only \(filesScanned) files — the walk is not reaching the app")
        #expect(sites.count == 1, "beginWarmUp() is called at \(sites); the app's one call is the macOS init's")

        let app = Self.code(try String(contentsOf: Self.repoRoot.appending(
            path: "FRUSExplorer/App/FRUSExplorerApp.swift"), encoding: .utf8))
        var macInit: Range<String.Index>?
        var searchFrom = app.startIndex
        while let found = app.range(of: "    init() {", range: searchFrom..<app.endIndex) {
            let platform = app[..<found.lowerBound].components(separatedBy: "\n")
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .last { $0.hasPrefix("#if os(") }
            if platform == "#if os(macOS)" { macInit = Self.braceBody(in: app, after: found.lowerBound) }
            searchFrom = found.upperBound
        }
        let body = try #require(macInit, "no init() under #if os(macOS)")
        #expect(app[body].contains("NaturalLanguageReadiness.beginWarmUp()"), "the macOS init does not start the warm-up")
    }

    /// The app's two main-actor functions that tokenize, each named by its file and declaration, with
    /// what in its body first tokenizes.
    private static let mainActorTaggers: [(path: String, declaration: String, tokenizes: String)] = [
        ("FRUSExplorer/Analytics/WordCloud/WordCloudExport.swift", "static func collectionCloudImage(",
         "WordCloudTokenizer"),
        // #1608: the pass that tokenizes is `evidence`, which `sharedTerms` calls with the
        // reference it read. Both await the verdict; this pins the one that builds the tokenizer.
        // Since FRUS Explorer Light's S29b the pass is FRUSCoreKit's, which runs on its caller's actor:
        // the app's `evidence` awaits the verdict and then hands it NaturalLanguage's tagger.
        ("FRUSExplorer/RelatedDocuments/SemanticSharedTerms+App.swift", "static func evidence(",
         "NaturalLanguageWordCloudTagger()"),
    ]

    @Test("A main-actor function that tokenizes awaits the warm-up before it builds a tokenizer (#1373)",
          arguments: mainActorTaggers.map(\.path))
    func mainActorTaggersAwaitTheWarmUp(path: String) throws {
        // Tokenizing waits for the warm-up while it runs — it starts at launch or first foreground,
        // and can wait out a 30 s asset budget when the lemma request does not answer (18 of 75 launches of the one
        // iPhone 17e simulator measured launch by launch, iOS 27.0, over the half hour after it
        // booted). On the main thread that is a frozen app, so these two await the verdict first and
        // then find it settled. Deleting the await compiles, passes every other test, and freezes
        // only an export or related list opened while the warm-up waits — which is why the order is
        // pinned here.
        let entry = try #require(Self.mainActorTaggers.first { $0.path == path })
        let source = Self.code(try String(contentsOf: Self.repoRoot.appending(path: path), encoding: .utf8))
        let declaration = try #require(source.range(of: entry.declaration),
                                       "\(entry.declaration) is no longer in \(path)")
        // Its OWN attribute: the nearest non-blank line above the declaration (comments are already
        // blanked by `code`), not any `@MainActor` earlier in the file.
        let attribute = source[source.startIndex..<declaration.lowerBound]
            .components(separatedBy: "\n").dropLast()
            .last { !$0.trimmingCharacters(in: .whitespaces).isEmpty }?
            .trimmingCharacters(in: .whitespaces)
        #expect(attribute == "@MainActor",
                "\(entry.declaration) is not main-actor any more (\(attribute ?? "nil")) — drop it from this list rather than weaken the check")
        let body = try #require(Self.braceBody(in: source, after: declaration.upperBound))
        let text = String(source[body])
        let awaited = try #require(text.range(of: "await NaturalLanguageReadiness.verdictWhenReady()"),
                                   "\(path): \(entry.declaration) tokenizes without awaiting the warm-up")
        let tokenizer = try #require(text.range(of: entry.tokenizes),
                                     "\(path): \(entry.declaration) no longer builds a tokenizer")
        #expect(awaited.upperBound <= tokenizer.lowerBound,
                "\(path): the tokenizer is built before the warm-up is awaited")
    }
}

/// The warm-up as it actually ran in this test host — started on the host app's first foreground on
/// iOS (#1539), at launch on the Mac, unless a test reached a tagger first.
///
/// The printed line is the measurement record: it is how the iOS 27.0 launches in #1373's
/// DEVELOPMENT-PLAN entry were counted, and since #1539 it is the release log's own line, naming the
/// trigger, where the app was, how far into the process it began and what each request answered.
struct NaturalLanguageReadinessWarmUpTests {

    @Test("The warm-up asked for every scheme, lemma last, and each scheme whose request answered works (#1373)")
    func warmUpRanAndAnswered() {
        let verdict = NaturalLanguageReadiness.current
        // The release log's own line (#1539), so a test run's record and a device's log read alike.
        print("[#1373] \(ProcessInfo.processInfo.operatingSystemVersionString): "
              + NaturalLanguageReadiness.logLine(for: .settled(verdict)))
        // A verdict a re-check replaced (#1539) records only what the re-check asked for, so the
        // order is pinned on the warm-up's own record, which is what a test host almost always holds.
        if [.launch, .firstForeground, .firstUse].contains(verdict.warmUp.trigger) {
            #expect(verdict.warmUp.assetRequests.map(\.scheme) == ["LexicalClass", "NameType", "Lemma"])
        }
        #if os(iOS)
        // #1539: on iPhone and iPad nothing starts the warm-up before the app's first foreground —
        // not the init, which a background launch also runs, and not a first use, which waits for
        // that foreground. Fails on an iOS init that starts it (trigger `launch`).
        #expect(verdict.warmUp.trigger != .launch && verdict.warmUp.trigger != .firstUse,
                "the iOS warm-up started from \(verdict.warmUp.trigger.rawValue), not the first foreground")
        #endif
        // Per scheme, because the three are independent: on iOS 27.0 a launch can lose its lemma
        // request while the other two answer, and those two must then work. See
        // `NaturalLanguageWarmUp.answeredAvailable(for:)` for what was measured.
        let capabilities: [(NLTagScheme, Bool)] = [
            (.lexicalClass, verdict.health.classifiesWords),
            (.nameType, verdict.health.recognizesNames),
            (.lemma, verdict.health.lemmatizes),
        ]
        for (scheme, works) in capabilities where verdict.warmUp.answeredAvailable(for: scheme) {
            #expect(works, "the \(scheme.rawValue) request answered available, yet the canary found \(verdict.health)")
        }
        // The first step, kept for its side effect (it is what restored tagging on iOS 27.0). Every
        // runtime measured lists at least `Language`, `Script` and `TokenType`, so an empty record
        // means the call was dropped.
        #expect(!verdict.warmUp.schemesListed.isEmpty, "availableTagSchemes listed nothing")
        // Below 27 the requests are not made, so the warm-up does not spend its budget: on the iOS
        // 26.3 simulator it used to wait the full 30 s in every process for answers that never came.
        // The line is written out here rather than read from `asksForAssets`, so a rule that moves
        // it fails this test instead of steering it.
        if ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 27 {
            #expect(!verdict.warmUp.assetRequests.contains { $0.answer == .notAsked },
                    "a runtime from 27 on must ask for every scheme: \(verdict.warmUp.assetRequests)")
        } else {
            #expect(verdict.warmUp.assetRequests.allSatisfy { $0.answer == .notAsked },
                    "a runtime below 27 asked for assets: \(verdict.warmUp.assetRequests)")
            #expect(verdict.warmUp.seconds < 5,
                    "the warm-up took \(verdict.warmUp.seconds) s on a runtime whose assets never answer")
        }
    }
}

// MARK: - #1373: every surface a cloud reaches asks the same rules

/// Where each Word Cloud surface asks `WordCloudDisplayState`'s rules — the counted-as-printed
/// wording, the header's count line, the main area's drawing (#1373). The export's statement and
/// caption ask them in the kit's builders (`WordCloudAnalyticsExport`, row Copy-1b), and the view
/// is held to calling those.
///
/// The rules are tested above as pure functions and the main area by rendering; these pin the CALLS,
/// because a surface that stops asking compiles, passes every other test, and silently exports a
/// cloud counted as printed as though it were not. Each needle is matched inside its own
/// declaration's body with whitespace ignored, so a call moved elsewhere in the file does not count.
struct WordCloudRuleWiringTests {

    private typealias Scan = NaturalLanguageReadinessScanTests

    /// One call a surface must make: the file, the declaration whose body holds it, and the call.
    struct Site: CustomTestStringConvertible, Sendable {
        let path: String
        let declaration: String
        let needles: [String]
        var testDescription: String { "\(path.split(separator: "/").last ?? "") · \(declaration)" }
    }

    static let sites: [Site] = [
        // The export's statement and caption are the kit's builders since row Copy-1b, which ask the rules; the view
        // passes them its result, its lens and its ranking.
        Site(path: "FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift",
             declaration: "public static func provenance(title: String, result: WordCloudResult, lens: WordCloudLens, lensLabel: String,",
             needles: ["if let printed = countedAsPrintedCaveat(result, lens: lens) {\n caveats.append(printed)\n }",
                       // #1608: what a ranking of printed forms was scored against, and the axis label.
                       "if let compared = comparedAsPrintedCaveat(ranking) {\n caveats.append(compared)\n }",
                       "axisLabel: ranking != nil\n ? keynessAxisLabel(for: ranking)"]),
        Site(path: "FRUSCoreKit/Analytics/Export/WordCloudAnalyticsExport.swift",
             declaration: "public static func figureCaption(statement: AnalyticsProvenance, result: WordCloudResult, lens: WordCloudLens,",
             needles: ["printedFormsCaptionSegment(result, lens: lens, ranking: ranking),",
                       ".compactMap { $0 }.joined(separator: \" · \")"]),
        Site(path: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
             declaration: "private var cloudProvenance: AnalyticsProvenance",
             needles: ["WordCloudAnalyticsExport.provenance(\n title: title, result: result, lens: lens,",
                       "ranking: ranking, indexedVolumes: appState.indexedVolumes)"]),
        Site(path: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
             declaration: "private func cloudFigureCaption(statement: AnalyticsProvenance, drawnTerms: Int) -> String",
             needles: ["WordCloudAnalyticsExport.figureCaption(\n statement: statement, result: result, lens: lens,",
                       "ranking: ranking, host: .app)"]),
        Site(path: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
             declaration: "private var scopeHeader: some View",
             needles: ["if let count = WordCloudDisplayState.headerCountLine(\n for: displayState,",
                       "if let printed = WordCloudDisplayState.printedFormsNote(result, lens: lens,\n ranking: ranking) {\n PrintedFormsNote(text: printed)"]),
        Site(path: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift",
             declaration: "private var content: some View",
             needles: ["WordCloudMainArea(state: displayState) {"]),
        Site(path: "FRUSExplorer/Analytics/WordCloud/WordCloudComparisonView.swift",
             declaration: "private var header: some View",
             needles: ["if let printed = WordCloudDisplayState.printedFormsNote(result, lens: lens, ranking: ranking) {\n PrintedFormsNote(text: printed)"]),
        Site(path: "FRUSExplorer/Analytics/WordCloud/WordCloudExport.swift",
             declaration: "static func collectionCloudImage(",
             needles: ["let languageAnalysis = await NaturalLanguageReadiness.verdictWhenReady().health",
                       "counted.languageAnalysis = languageAnalysis",
                       "let methodLine = WordCloudDisplayState.countedAsPrintedPlateLine(counted, lens: .allTerms)",
                       "provenanceLine: methodLine"]),
    ]

    /// `text` with every whitespace character removed.
    private static func squeezed(_ text: some StringProtocol) -> String {
        String(text.unicodeScalars.filter { !CharacterSet.whitespacesAndNewlines.contains($0) }
            .map(Character.init))
    }

    @Test("Each Word Cloud surface asks the shared rule for what it shows and exports (#1373)",
          arguments: sites)
    func surfaceAsksTheRule(site: Site) throws {
        let source = Scan.code(try String(contentsOf: Scan.repoRoot.appending(path: site.path),
                                          encoding: .utf8))
        let declaration = try #require(source.range(of: site.declaration),
                                       "\(site.declaration) is no longer in \(site.path)")
        let body = Self.squeezed(source[try #require(Scan.braceBody(in: source, after: declaration.upperBound))])
        for needle in site.needles {
            #expect(body.contains(Self.squeezed(needle)),
                    "\(site.path): \(site.declaration) no longer makes the call \(needle)")
        }
    }
}

// MARK: - #1373: the disk cache's stamp rules, where the service applies them

/// `WordFrequencyService.topTerms` driven for real, over an empty index, so the disk cache's stamp
/// rules are tested where the service applies them (#1373). `WordCloudLanguageAnalysisStampTests`
/// pins the rules themselves; a service that stopped asking them would pass those.
///
/// The disk key is rebuilt here from the service's own recipe, and the stamped control proves it is
/// the key the service reads: if the recipe drifts, the control fails before anything else is
/// believed. Every entry a test writes, or makes the service write, is removed when it ends.
struct WordFrequencyServiceStampWiringTests {

    private static let limit = 50

    /// A service over a fresh, empty index in a temporary directory, whose installed index version
    /// is `installedVersion` in a defaults suite of its own (#1421 review) — the host's own stamp
    /// is whatever its last launch left, and a parallel test must not move it.
    private func withService(installedVersion: Int = IndexingPipeline.currentDateIndexVersion,
                             _ body: (WordFrequencyService, IndexingPipeline) async throws -> Void)
    async throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("FRUSWordFrequency1373-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let dbURL = dir.appendingPathComponent("test.sqlite")
        let volumes = dir.appendingPathComponent("volumes")
        try FileManager.default.createDirectory(at: volumes, withIntermediateDirectories: true)
        let store = try FTS5Store(databaseURL: dbURL)
        let suite = "FRUSWordFrequency1421.\(UUID().uuidString)"
        defer { UserDefaults.standard.removePersistentDomain(forName: suite) }
        let defaults = try #require(UserDefaults(suiteName: suite))
        defaults.set(installedVersion, forKey: IndexingPipeline.dateIndexVersionKey)
        let pipeline = try IndexingPipeline(fts5Store: store, databaseURL: dbURL,
                                            volumesDirectory: volumes, concurrencyLimit: 2,
                                            defaults: defaults)
        try await body(WordFrequencyService(pipeline: pipeline), pipeline)
    }

    /// The disk key `topTerms` builds for an All-terms cloud of `signature` with the defaults below.
    private func diskKey(_ signature: String, pipeline: IndexingPipeline) async throws -> String {
        WordCloudDiskCache.key(signature: signature, limit: Self.limit, includeDiplomatic: true,
                               extras: "", tuning: WordCloudTuning.standard.cacheToken,
                               fingerprint: try await WordCloudDiskCache.fingerprint(of: pipeline))
    }

    /// A persistent All-terms count of `signature` over no documents, kept on disk under the index's fingerprint as the
    /// service reads it (L117, answer 242).
    private func count(_ service: WordFrequencyService, _ signature: String) async throws -> WordCloudResult {
        let read = await service.indexFingerprint()
        let fingerprint = try #require(read, "the empty index's fingerprint did not read")
        return try await service.topTerms(signature: signature, keys: [], limit: Self.limit,
                                          includeDiplomaticStopwords: true, persistentUnder: fingerprint)
    }

    /// A stored All-terms cloud of one planted word, stamped with `analysis`, counted at the
    /// installed index version unless `indexVersion` says otherwise. It carries a tally of the series' documents, as
    /// every count the service makes with the series' list does (row L137, #2239), unless `withSeriesTally` is false:
    /// so a case that expects a recount gets one for its stamp alone.
    private func planted(_ word: String, analysis: NaturalLanguageHealth?,
                         indexVersion: Int? = IndexingPipeline.currentDateIndexVersion,
                         withSeriesTally: Bool = true) -> WordCloudResult {
        var stored = WordCloudResult(terms: [TermCount(term: word, count: 9)], documentCount: 3,
                                     totalTokenCount: 9)
        stored.lens = .allTerms
        stored.languageAnalysis = analysis
        stored.indexVersion = indexVersion
        if withSeriesTally {
            stored.series = WordCloudResult.Series(terms: stored.terms, documentCount: 3, totalTokenCount: 9,
                                                   holdsWholeSeries: false, holdsNoSeriesDocument: false)
        }
        return stored
    }

    @Test("A stored cloud is served back only when its own stamp says it was counted as designed, and a fresh one carries this process's verdict")
    func storedCloudServedOnlyWithAGoodStamp() async throws {
        try await withService { service, pipeline in
            // The control: a stamped entry at the rebuilt key IS served, so the key is the service's.
            let good = "test-1373-stamped-\(UUID().uuidString)"
            let old = "test-1373-unstamped-\(UUID().uuidString)"
            let goodKey = try await diskKey(good, pipeline: pipeline)
            let oldKey = try await diskKey(old, pipeline: pipeline)
            // Both keys, because the service may write its fresh count over the unstamped one.
            defer { discardWordCloudDiskEntries([goodKey, oldKey]) }
            WordCloudDiskCache.save(planted("plantedstamped", analysis: .fullyWorking), key: goodKey)
            let served = try await count(service, good)
            #expect(served.terms.map(\.term) == ["plantedstamped"],
                    "the stamped entry was not served — the rebuilt key is not the service's, so nothing below proves anything")

            // An entry written before #1373 carries no stamp: it is recounted, not served.
            WordCloudDiskCache.save(planted("plantedunstamped", analysis: nil), key: oldKey)
            let fresh = try await count(service, old)
            #expect(!fresh.terms.contains { $0.term == "plantedunstamped" },
                    "an unstamped stored cloud was served as though its tagger had worked")
            #expect(fresh.languageAnalysis == NaturalLanguageReadiness.health,
                    "a fresh count must carry the verdict it was counted under, got \(String(describing: fresh.languageAnalysis))")
        }
    }

    /// #1421 review, driven through the service: the v59 re-index rewrote 313,949 bodies and kept
    /// every `document_cache` row, so a corpus cloud counted from the v58 text sat under exactly the
    /// key the service builds after it. The stamped control at the installed version proves the key
    /// is the service's; the entry stamped one version back must be counted again, and the fresh
    /// count must carry the installed version, so the next open can reuse it.
    @Test("A stored cloud counted before a re-index is counted again, not served (#1421 review)")
    func storedCloudFromAnOlderIndexIsRecounted() async throws {
        let installed = IndexingPipeline.currentDateIndexVersion
        try await withService(installedVersion: installed) { service, pipeline in
            #expect(pipeline.installedDateIndexVersion == installed)
            let current = "test-1421-current-\(UUID().uuidString)"
            let stale = "test-1421-previous-\(UUID().uuidString)"
            let currentKey = try await diskKey(current, pipeline: pipeline)
            let staleKey = try await diskKey(stale, pipeline: pipeline)
            defer { discardWordCloudDiskEntries([currentKey, staleKey]) }
            WordCloudDiskCache.save(planted("plantedcurrent", analysis: .fullyWorking,
                                            indexVersion: installed), key: currentKey)
            #expect(try await count(service, current).terms.map(\.term) == ["plantedcurrent"],
                    "control: an entry at the installed version was not served, so the key is not the service's")

            WordCloudDiskCache.save(planted("plantedprevious", analysis: .fullyWorking,
                                            indexVersion: installed - 1), key: staleKey)
            let fresh = try await count(service, stale)
            #expect(!fresh.terms.contains { $0.term == "plantedprevious" },
                    "a cloud counted from the text of index v\(installed - 1) was served after the re-index to v\(installed)")
            #expect(fresh.indexVersion == installed,
                    "a fresh count must carry the version it read, got \(String(describing: fresh.indexVersion))")
        }
    }

    /// #1421 review, round 2: the half of the rule the test above cannot see, because it installs
    /// the build's own version. While the re-index runs, `installedDateIndexVersion` still names the
    /// previous text — the #1370 rule raises it only after the last volume — and the service must
    /// stamp and compare with IT, not with `currentDateIndexVersion`, the version this build will
    /// install. Stamped with the build's version, a cloud counted from a half-rewritten index would
    /// be served as the new text's for good. So the index here is installed one version behind the
    /// build: an entry at the installed version is served (which also proves the key is the
    /// service's), one at the build's version is counted again, and the fresh count carries the
    /// installed version.
    @Test("While a re-index runs, a cloud is stamped and reused at the installed version, not the build's (#1421 review)")
    func stampFollowsTheInstalledVersionNotTheBuilds() async throws {
        let build = IndexingPipeline.currentDateIndexVersion
        let installed = build - 1
        try await withService(installedVersion: installed) { service, pipeline in
            #expect(pipeline.installedDateIndexVersion == installed)
            let during = "test-1421-installed-\(UUID().uuidString)"
            let ahead = "test-1421-build-\(UUID().uuidString)"
            let duringKey = try await diskKey(during, pipeline: pipeline)
            let aheadKey = try await diskKey(ahead, pipeline: pipeline)
            defer { discardWordCloudDiskEntries([duringKey, aheadKey]) }
            WordCloudDiskCache.save(planted("plantedinstalled", analysis: .fullyWorking,
                                            indexVersion: installed), key: duringKey)
            #expect(try await count(service, during).terms.map(\.term) == ["plantedinstalled"],
                    "an entry counted at the installed v\(installed) was not served while v\(installed) is installed — the service compares with the build's v\(build)")

            WordCloudDiskCache.save(planted("plantedbuild", analysis: .fullyWorking,
                                            indexVersion: build), key: aheadKey)
            let fresh = try await count(service, ahead)
            #expect(!fresh.terms.contains { $0.term == "plantedbuild" },
                    "an entry stamped with the build's v\(build) was served while the index still holds v\(installed)")
            #expect(fresh.indexVersion == installed,
                    "a count read while v\(installed) is installed must say so, got \(String(describing: fresh.indexVersion))")
        }
    }

    @Test("A fresh count is written to disk exactly when this process's tagger counted its lens as designed")
    func freshCountPersistedOnlyWhenCountedAsDesigned() async throws {
        // Discriminates on a runtime whose lemmatiser fails — the iOS 26 simulators, or an iOS 27.0
        // launch that lost its lemma request — where the count must NOT be written. Where the tagger
        // works both outcomes of the rule write it, so there it is a control.
        try await withService { service, pipeline in
            let signature = "test-1373-persist-\(UUID().uuidString)"
            let key = try await diskKey(signature, pipeline: pipeline)
            defer { discardWordCloudDiskEntries([key]) }
            _ = try await count(service, signature)
            let expected = NaturalLanguageReadiness.health.countsAsDesigned(for: .allTerms)
            #expect((WordCloudDiskCache.load(key: key) != nil) == expected,
                    "written=\(WordCloudDiskCache.load(key: key) != nil) under \(NaturalLanguageReadiness.health)")
        }
    }

    // MARK: #1539: the in-memory cache, once the verdict can change

    /// A non-persistent All-terms count of `signature` over no documents — the memory cache only.
    private func countInMemory(_ service: WordFrequencyService, _ signature: String) async throws -> WordCloudResult {
        try await service.topTerms(signature: signature, keys: [], limit: Self.limit,
                                   includeDiplomaticStopwords: true)
    }

    /// Plants a one-word All-terms result stamped `analysis` in `service`'s memory cache under the key
    /// ``countInMemory(_:_:)`` reads, with the series' tally unless `withSeriesTally` is false.
    private func plantInMemory(_ service: WordFrequencyService, _ word: String, analysis: NaturalLanguageHealth,
                               signature: String, withSeriesTally: Bool = true) async {
        await service.storeInMemoryForTesting(planted(word, analysis: analysis, withSeriesTally: withSeriesTally),
                                              signature: signature, limit: Self.limit,
                                              includeDiplomaticStopwords: true)
    }

    @Test("A count this process made without its lens's tagger is counted again once the verdict has changed (#1539)")
    func memoryCountUnderAnotherVerdictIsRecounted() async throws {
        // Before #1539 a process's verdict could not change, so the memory cache served whatever it
        // held. A re-check can now adopt a better verdict, and a cloud counted as printed must then
        // be counted again rather than shown with its "Counted as printed" note. Fails on a memory
        // cache that serves every entry.
        let current = await NaturalLanguageReadiness.verdictWhenReady().health
        let other = try #require([
            NaturalLanguageHealth(lemmatizes: false, classifiesWords: true, recognizesNames: true),
            NaturalLanguageHealth(lemmatizes: false, classifiesWords: false, recognizesNames: false),
        ].first { $0 != current })
        try await withService { service, _ in
            let signature = "test-1539-other-\(UUID().uuidString)"
            await plantInMemory(service, "plantedprinted", analysis: other, signature: signature)
            let fresh = try await countInMemory(service, signature)
            #expect(!fresh.terms.contains { $0.term == "plantedprinted" },
                    "a count made under \(other) was served under \(current)")
            #expect(fresh.languageAnalysis == current)
        }
    }

    @Test("A count made as designed is served from memory whatever this process's verdict is now (#1539)")
    func memoryCountMadeAsDesignedIsServed() async throws {
        // The first clause of `isReusableInMemory`: a designed count is what any working verdict
        // would make. The stamp differs from this process's verdict, so only that clause can serve
        // it. Fails on a rule that demands the verdict be unchanged.
        let current = await NaturalLanguageReadiness.verdictWhenReady().health
        let designed = try #require([
            NaturalLanguageHealth(lemmatizes: true, classifiesWords: false, recognizesNames: true),
            NaturalLanguageHealth(lemmatizes: true, classifiesWords: true, recognizesNames: false),
        ].first { $0 != current })
        #expect(designed.countsAsDesigned(for: .allTerms), "fixture: \(designed) must count All terms as designed")
        try await withService { service, _ in
            let signature = "test-1539-designed-\(UUID().uuidString)"
            await plantInMemory(service, "planteddesigned", analysis: designed, signature: signature)
            let served = try await countInMemory(service, signature)
            #expect(served.terms.map(\.term) == ["planteddesigned"], "\(served.terms)")
        }
    }

    @Test("A count is served from memory while this process's verdict is still the one it was counted under (#1539)")
    func memoryCountUnderTheSameVerdictIsServed() async throws {
        // The second clause of `isReusableInMemory`. It is the only clause that can serve this entry
        // where this process's verdict lacks lemmas — the iOS 26 simulators, which tag nothing, and
        // an iOS 27.0 launch that lost its lemma request — and there it fails on a rule that serves
        // designed counts only. Where the verdict counts All terms as designed it is a control.
        let current = await NaturalLanguageReadiness.verdictWhenReady().health
        print("[#1539] memory-cache same-verdict fixture under \(current): "
              + (current.countsAsDesigned(for: .allTerms) ? "a control here" : "isolates the equality clause"))
        try await withService { service, _ in
            let signature = "test-1539-same-\(UUID().uuidString)"
            await plantInMemory(service, "plantedsame", analysis: current, signature: signature)
            let served = try await countInMemory(service, signature)
            #expect(served.terms.map(\.term) == ["plantedsame"], "\(served.terms)")
        }
    }

    // MARK: Row L137 (#2239): a count made with the series' list

    /// Row L137 (#2239, the owner's answer 652), driven through the service: the service counts with the series' list
    /// (`WordFrequencyService.seriesList()`, the bundled semantic index), so a count carries its own tally of the
    /// series' documents, which Distinctive ranks. A cloud kept before 1.1.1 carries none, and would leave Distinctive
    /// nothing to rank, so it is counted again once, from disk and from memory. Each half has its control: an entry
    /// with the tally, under a key built the same way, is served. Fails on a service that serves a cloud without it.
    @Test("A cloud kept without the series' tally is counted again, from disk and from memory (row L137, #2239)")
    func cloudWithoutTheSeriesTallyIsRecounted() async throws {
        let listLoaded = await WordFrequencyService.seriesList() != nil
        try #require(listLoaded, "the bundled series' list did not load, so the service counts without it")
        try await withService { service, pipeline in
            let tallied = "test-2239-tallied-\(UUID().uuidString)"
            let untallied = "test-2239-untallied-\(UUID().uuidString)"
            let talliedKey = try await diskKey(tallied, pipeline: pipeline)
            let untalliedKey = try await diskKey(untallied, pipeline: pipeline)
            // Both keys, because the service may write its fresh count over the entry without the tally.
            defer { discardWordCloudDiskEntries([talliedKey, untalliedKey]) }
            WordCloudDiskCache.save(planted("plantedtallied", analysis: .fullyWorking), key: talliedKey)
            #expect(try await count(service, tallied).terms.map(\.term) == ["plantedtallied"],
                    "control: an entry with the series' tally was not served, so the key is not the service's")
            WordCloudDiskCache.save(planted("planteduntallied", analysis: .fullyWorking, withSeriesTally: false),
                                    key: untalliedKey)
            let fresh = try await count(service, untallied)
            #expect(!fresh.terms.contains { $0.term == "planteduntallied" },
                    "a cloud kept on disk without the series' tally was served, with nothing for Distinctive to rank")
            #expect(fresh.series != nil, "a count made with the series' list carries no tally of the series' documents")

            let held = "test-2239-memory-held-\(UUID().uuidString)"
            let bare = "test-2239-memory-bare-\(UUID().uuidString)"
            await plantInMemory(service, "plantedheld", analysis: .fullyWorking, signature: held)
            #expect(try await countInMemory(service, held).terms.map(\.term) == ["plantedheld"],
                    "control: a count in memory with the series' tally was not served")
            await plantInMemory(service, "plantedbare", analysis: .fullyWorking, signature: bare,
                                withSeriesTally: false)
            let recounted = try await countInMemory(service, bare)
            #expect(!recounted.terms.contains { $0.term == "plantedbare" },
                    "a count in memory without the series' tally was served, with nothing for Distinctive to rank")
        }
    }
}

// MARK: - #1539: the lifecycle, the monitor, the Settings row and the refusals

/// `LanguageAnalysisLifecycle.install(on:handlers:)` driven on a private notification center, so
/// the test never sends the real engine — or any other observer in the host — a lifecycle report
/// (#1539).
@MainActor
struct LanguageAnalysisLifecycleTests {

    @Test("Installing defers a first use to the first foreground, and each notification the lifecycle observes reaches its own handler, once")
    func installForwardsEachNotification() throws {
        // Fails on an install that registers nothing, or that crosses two handlers. This target
        // runs on iPhone and iPad (iOS only), where the lifecycle also defers a first use and
        // observes the background.
        let center = NotificationCenter()
        let calls = OSAllocatedUnfairLock<[String]>(initialState: [])
        LanguageAnalysisLifecycle.install(on: center, handlers: .init(
            deferWarmUp: { calls.withLock { $0.append("defer") } },
            becameActive: { calls.withLock { $0.append("active") } },
            enteredBackground: { calls.withLock { $0.append("background") } },
            statusChanged: { calls.withLock { $0.append("status") } }))
        // #1539 review round 1: before observing anything, the iOS install defers a first use to the
        // first foreground, so a scene restored in a background launch cannot start the warm-up.
        // Fails on an install that leaves the first use free to start it.
        #expect(calls.withLock { $0 } == ["defer"])
        center.post(name: LanguageAnalysisLifecycle.becameActive, object: nil)
        #expect(calls.withLock { $0 } == ["defer", "active"])
        let background = try #require(LanguageAnalysisLifecycle.enteredBackground)
        center.post(name: background, object: nil)
        center.post(name: NaturalLanguageReadiness.verdictDidChangeNotification, object: nil)
        #expect(calls.withLock { $0 } == ["defer", "active", "background", "status"])
        center.post(name: Notification.Name("FRUSExplorerTests.unrelated"), object: nil)
        #expect(calls.withLock { $0 }.count == 4)
    }

    #if os(iOS)
    @Test("On iPhone and iPad the lifecycle listens to the app's own activation and background notifications")
    func iOSNamesAreTheApplicationsOwn() {
        #expect(LanguageAnalysisLifecycle.becameActive == UIApplication.didBecomeActiveNotification)
        #expect(LanguageAnalysisLifecycle.enteredBackground == UIApplication.didEnterBackgroundNotification)
    }
    #endif

    @Test("The live handlers are the engine's own calls and the monitor's refresh")
    func liveHandlersCallTheEngine() throws {
        // `.live` cannot be driven without sending the host's real engine a lifecycle report, so its
        // three calls are read where they are written, inside the one `Handlers(` call.
        let source = NaturalLanguageReadinessScanTests.code(try String(contentsOf:
            NaturalLanguageReadinessScanTests.repoRoot.appending(path: "FRUSExplorer/App/FRUSExplorerApp.swift"),
            encoding: .utf8))
        let start = try #require(source.range(of: "static let live = Handlers("), "no `static let live = Handlers(`")
        let call = try #require(LanguageAnalysisWiringScan.parenthesised(
            in: source, from: source.index(before: start.upperBound)), "the Handlers( call does not close")
        for needle in ["deferWarmUp: { NaturalLanguageReadiness.deferWarmUpToFirstForeground() }",
                       "becameActive: { NaturalLanguageReadiness.applicationDidBecomeActive() }",
                       "enteredBackground: { NaturalLanguageReadiness.applicationDidEnterBackground() }",
                       "statusChanged: { Task { @MainActor in LanguageAnalysisMonitor.shared.refresh() } }"] {
            #expect(call.contains(needle), "Handlers.live no longer makes the call \(needle)")
        }
    }

    @Test("The monitor republishes what it is given, and reads the engine by default")
    func monitorRefreshesFromTheEngine() async {
        let monitor = LanguageAnalysisMonitor()
        monitor.refresh(status: .waitingForAssets(scheme: "Lemma"), revision: 7)
        #expect(monitor.status == .waitingForAssets(scheme: "Lemma"))
        #expect(monitor.revision == 7)
        _ = await NaturalLanguageReadiness.verdictWhenReady()
        monitor.refresh()
        #expect(monitor.status == NaturalLanguageReadiness.status)
        #expect(monitor.revision == NaturalLanguageReadiness.revision)
    }
}

/// Source reads for the #1539 wiring a test cannot drive: where a view mounts or keys on something.
enum LanguageAnalysisWiringScan {

    /// The text inside the first parentheses that open at or after `index`, balanced; `nil` if they
    /// never close.
    static func parenthesised(in text: String, from index: String.Index) -> String? {
        guard let open = text[index...].firstIndex(of: "(") else { return nil }
        var depth = 0
        var cursor = open
        while cursor < text.endIndex {
            if text[cursor] == "(" { depth += 1 }
            if text[cursor] == ")" {
                depth -= 1
                if depth == 0 { return String(text[text.index(after: open)..<cursor]) }
            }
            cursor = text.index(after: cursor)
        }
        return nil
    }

    /// Every `.task(id: <Key>(` call in `path`, each read to its balanced closing parenthesis.
    static func taskKeyCalls(_ key: String, in path: String) throws -> [String] {
        let source = NaturalLanguageReadinessScanTests.code(try String(contentsOf:
            NaturalLanguageReadinessScanTests.repoRoot.appending(path: path), encoding: .utf8))
        var calls: [String] = []
        var from = source.startIndex
        while let found = source.range(of: ".task(id: \(key)(", range: from..<source.endIndex) {
            let keyOpen = source.index(before: found.upperBound)
            if let call = parenthesised(in: source, from: keyOpen) { calls.append(call) }
            from = found.upperBound
        }
        return calls
    }
}

/// The wiring behind the refusals' "updates if it recovers" and the Settings row (#1539).
struct LanguageAnalysisWiringTests {

    /// Each surface that refuses for want of language analysis, by file and the key its rebuild runs on.
    static let rebuildSites: [(path: String, key: String)] = [
        ("FRUSExplorer/Search/SearchView.swift", "CollocationRebuildKey"),
        ("FRUSExplorer/App/SearchSheet.swift", "CollocationRebuildKey"),
        ("FRUSExplorer/Analytics/WordCloud/WordCloudView.swift", "TaskKey"),
        // #1539 review round 1: a comparison column counted as printed says so in its header.
        ("FRUSExplorer/Analytics/WordCloud/WordCloudComparisonView.swift", "TaskKey"),
    ]

    @Test("Each surface that refuses or counts under the verdict rebuilds on the monitor's revision",
          arguments: rebuildSites.map(\.path))
    func refusingSurfacesRebuildOnTheRevision(path: String) throws {
        // Fails on a key without `language:`: the refusal would then say the panel updates while it
        // stays as it is until the reader runs another search or picks another lens.
        let site = try #require(Self.rebuildSites.first { $0.path == path })
        let calls = try LanguageAnalysisWiringScan.taskKeyCalls(site.key, in: path)
        #expect(calls.count == 1, "\(path): expected one .task(id: \(site.key)(…), found \(calls.count)")
        for call in calls {
            #expect(call.contains("language: LanguageAnalysisMonitor.shared.revision"),
                    "\(path): .task(id: \(site.key)(\(call)) does not rebuild on a re-check's revision")
        }
    }

    @Test("Data & Recovery's Diagnostics section shows the Language Analysis row, and the row reads the monitor")
    func dataRecoveryShowsTheRow() throws {
        let source = NaturalLanguageReadinessScanTests.code(try String(contentsOf:
            NaturalLanguageReadinessScanTests.repoRoot.appending(path: "FRUSExplorer/Settings/DataRecoveryView.swift"),
            encoding: .utf8))
        // Inside the section whose header is Diagnostics: after the Sync Log's link, before the header.
        let syncLog = try #require(source.range(of: "link(.syncLog,"))
        let header = try #require(source.range(of: "\"settings.dataRecovery.diagnostics.header\"",
                                               range: syncLog.upperBound..<source.endIndex))
        #expect(source[syncLog.upperBound..<header.lowerBound].contains("LanguageAnalysisRow()"),
                "the Diagnostics section does not show LanguageAnalysisRow()")
        let row = try #require(source.range(of: "struct LanguageAnalysisRow: View {"))
        let body = try #require(NaturalLanguageReadinessScanTests.braceBody(in: source, after: row.upperBound))
        #expect(source[body].contains("LanguageAnalysisSummary(status: LanguageAnalysisMonitor.shared.status)"),
                "LanguageAnalysisRow does not summarise the monitor's status")
    }
}

/// What the Language Analysis row says for each status (#1539).
struct LanguageAnalysisSummaryTests {

    private static func settled(_ health: NaturalLanguageHealth) -> NaturalLanguageReadiness.Status {
        .settled(NaturalLanguageReadiness.Verdict(
            warmUp: NaturalLanguageWarmUp(trigger: .firstForeground, applicationState: .active, schemesListed: [],
                                          assetRequests: [], seconds: 0, processAge: nil),
            health: health))
    }

    @Test("Before a verdict exists the row says it is checking", arguments: [
        NaturalLanguageReadiness.Status.notStarted, .warmingUp, .waitingForAssets(scheme: "Lemma"),
    ])
    func checkingBeforeAVerdict(status: NaturalLanguageReadiness.Status) {
        let summary = LanguageAnalysisSummary(status: status)
        #expect(summary.value == "Checking")
        #expect(summary.detail == "Finding out what this device’s language analysis can do.")
    }

    @Test("A fully working verdict reads Working")
    func fullyWorkingReadsWorking() {
        let summary = LanguageAnalysisSummary(status: Self.settled(.fullyWorking))
        #expect(summary.value == "Working")
        #expect(summary.detail == "Dictionary forms, parts of speech, and names all work on this device.")
    }

    @Test("A verdict missing capabilities names each one, in the canary's order, and says the app checks again",
          arguments: [
            (NaturalLanguageHealth(lemmatizes: false, classifiesWords: true, recognizesNames: true),
             "dictionary forms"),
            (NaturalLanguageHealth(lemmatizes: true, classifiesWords: false, recognizesNames: true),
             "parts of speech"),
            (NaturalLanguageHealth(lemmatizes: true, classifiesWords: true, recognizesNames: false),
             "names"),
            (NaturalLanguageHealth(lemmatizes: false, classifiesWords: false, recognizesNames: false),
             "dictionary forms, parts of speech, and names"),
          ])
    func limitedNamesWhatIsMissing(health: NaturalLanguageHealth, missing: String) {
        let summary = LanguageAnalysisSummary(status: Self.settled(health))
        #expect(summary.value == "Limited")
        #expect(summary.detail == "Not working right now: \(missing). The app checks again each time you come back to it.",
                "\(summary.detail)")
    }
}

/// What the word cloud says when it has too few words, nothing to rank, or no count at all, in the owner's words (row L176,
/// answer 837). Each was in the view, where no test could read it.
///
/// Version history:
///   1.0 — 2026-12-23 (row L176)
struct WordCloudWordsTests {

    @Test("A lens with too few words says so of names the device recognized, or of the app's own list")
    func tooFewWords() {
        let rest = " in this scope to fill a cloud. Try a broader scope or a different lens."
        let list = " list to fill a cloud. Try a broader scope or a different lens."
        let said: [WordCloudLens: String] = [
            .people: "The app recognized too few names of people" + rest,
            .places: "The app recognized too few names of places" + rest,
            .organizations: "The app recognized too few names of organizations" + rest,
            .concepts: "This scope uses too few words from the Concepts" + list,
            .sentiment: "This scope uses too few words from the Sentiment" + list,
        ]
        for lens in WordCloudLens.allCases {
            #expect(lens.isSignalDependent == (said[lens] != nil), "\(lens) can have too few words, and has no sentence for it")
            #expect(WordCloudDisplayState.insufficientDetail(for: lens) == said[lens] ?? WordCloudDisplayState.noTermsDetail(for: lens))
        }
    }

    /// Three of the names were no setting's: "plural folding differs". Collocates says the same ones.
    @Test("Distinctive names each setting that differs as Settings does, and says how it stands")
    func settingsByTheirNames() throws {
        let one = WordCloudDisplayState.distinctiveUnavailableDetail(.configurationMismatch([.foldPlurals]))
        #expect(one == "Distinctive compares this scope with the series’ word counts, and your Word Cloud settings count words "
            + "differently: “Merge plural and singular forms” is off. To use Distinctive, change that back in Settings → Word Cloud.")
        let all = WordCloudDisplayState.distinctiveUnavailableDetail(
            .configurationMismatch([.foldPlurals, .filterMarkings, .diplomaticLayer, .minimumLength]))
        #expect(all.contains(": “Merge plural and singular forms” is off; “Filter classification markings” is off; “Hide common "
            + "diplomatic words” is off; “Minimum word length” is below 3. To use Distinctive, change those back in Settings → Word Cloud."),
                "\(all)")
        // The names are the switches' own.
        let settings = try String(contentsOf: NaturalLanguageReadinessScanTests.repoRoot
            .appending(path: "FRUSExplorer/Settings/WordCloudSettingsView.swift"), encoding: .utf8)
        for name in ["Merge plural and singular forms", "Filter classification markings", "Hide common diplomatic words",
                     "Minimum word length"] {
            #expect(settings.contains("defaultValue: \"\(name)"), "Settings → Word Cloud has no “\(name)”")
        }
        // And how each stands is what a mismatch means: the bundled counts folded plurals, left out the markings and the
        // diplomatic words, and took in words of three letters and more.
        let url = try #require(appBundledURL(forResource: "keyness-baseline", withExtension: "json"))
        let reference = try KeynessBaselineFile(contentsOf: url).configuration
        #expect(reference.tuning.foldPlurals && reference.tuning.filterMarkings && reference.includeDiplomatic)
        #expect(reference.tuning.minimumLength == WordCloudSettingNames.referenceMinimumLength)
    }

    @Test("Distinctive says why it ranks nothing, in the reader's words")
    func distinctiveRanksNothing() {
        func detail(_ reason: KeynessCloud.Unavailable) -> String { WordCloudDisplayState.distinctiveUnavailableDetail(reason) }
        #expect(detail(.pending) == "Loading the series’ word counts…")
        #expect(detail(.noArtifact) == "The app couldn’t read its word counts for the series, so Distinctive has nothing to compare "
            + "this scope with. Quit the app and open it again. If Distinctive still doesn’t work, check for an update to the app.")
        for lens in [WordCloudLens.people, .places, .organizations] {
            #expect(detail(.lensNotPriced(lens)) == "Distinctive can’t rank names, because the app has no count of them for the whole "
                + "series. Choose Frequency, or a lens that doesn’t show names.")
        }
        #expect(detail(.noTermsAboveFloor(minimum: 3)) == "No word appears at least 3 times in this scope, so Distinctive ranks "
            + "nothing: a word used once or twice can top a ranking while telling you nothing about the documents.")
        #expect(detail(.noTermsAboveFloor(minimum: 1)).hasPrefix("No word appears at least 1 time in this scope, "))
        // Three of them were approved before, and stay.
        for reason in [KeynessCloud.Unavailable.nothingOverRepresented, .wholeSeries, .noSeriesDocuments] {
            #expect(!detail(reason).contains("corpus reference"), "\(detail(reason))")
        }
    }

    @Test("A count that failed says so in words")
    func failuresSaySoInWords() throws {
        #expect(WordCloudDisplayState.failedDetail == "The app couldn’t count these words, because the search index didn’t answer. "
            + "Close this word cloud and open it again.")
        let view = try String(contentsOf: NaturalLanguageReadinessScanTests.repoRoot
            .appending(path: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"), encoding: .utf8)
        #expect(!view.contains("errorMessage = error.localizedDescription"), "the system's own message is on screen again")
    }
}

// MARK: - WordCloudComparisonTests

/// A comparison of two word clouds keeps what the one it was opened from was showing (row L188, #2369 and the owner's answer
/// 956). From a cloud of people it showed two clouds of every word, and its menu said so.
///
/// Version history:
///   1.0 — 2026-12-29 (row L188): initial implementation
@Suite("L188 — a comparison keeps the kind of word and the measure (#2369)")
struct WordCloudComparisonTests {

    private typealias Reading = WordCloudComparison.Reading

    private static func comparison(_ lens: WordCloudLens, _ measure: KeynessCloudMeasure) -> WordCloudComparison {
        WordCloudComparison(primary: .volume(volumeId: "frus1961-63v14"), secondary: .corpus, lens: lens, measure: measure,
                            hidden: [])
    }

    private static let ranked = KeynessCloud.Outcome.ranked(KeynessCloud.Ranking(
        scores: [], candidateCount: 0, rankedAmongTopFrequent: false, minimumScopeCount: 3, referenceRetained: 1,
        referenceDistinct: 1, referenceTotal: 1, referenceCutoffCount: 1, generated: nil, wordForm: .dictionary))

    @Test("Distinctive is kept only once both columns have a ranking, and nothing is decided before")
    func oneMeasureForBoth() {
        let words = Self.comparison(.allTerms, .keyness)
        let berlin = Reading(title: "Berlin Crisis", outcome: Self.ranked)
        #expect(words.sizing(first: nil, second: nil) == .waiting)
        #expect(words.sizing(first: berlin, second: nil) == .waiting, "the second might have none")
        #expect(words.sizing(first: berlin, second: Reading(title: "Cuba", outcome: Self.ranked)) == .distinctive)
        #expect(words.sizing(first: berlin, second: Reading(title: "Cuba", outcome: .pending)) == .waiting)
        // One that has none decides for both, whichever it is and whether or not the other has finished.
        let whole = Reading(title: "All Indexed Volumes", outcome: .unavailable(.wholeSeries))
        let instead = WordCloudComparison.Sizing.frequencyInstead(
            "“All Indexed Volumes” holds every document in the series, so Distinctive has nothing to compare it with. "
            + "Both clouds are sized by frequency.")
        #expect(words.sizing(first: berlin, second: whole) == instead)
        #expect(words.sizing(first: whole, second: berlin) == instead)
        #expect(words.sizing(first: nil, second: whole) == instead)
    }

    @Test("A cloud sized by frequency is compared by frequency, with nothing to explain")
    func frequencyStays() {
        for lens in WordCloudLens.allCases {
            #expect(Self.comparison(lens, .frequency).sizing(first: nil, second: nil) == .frequency)
        }
    }

    @Test("Names go by frequency at once, since Distinctive can't rank them")
    func namesGoByFrequency() {
        for lens in WordCloudLens.allCases {
            let sizing = Self.comparison(lens, .keyness).sizing(first: nil, second: nil)
            #expect(sizing == (lens.isEntity
                ? .frequencyInstead("Distinctive can’t rank names, so both clouds are sized by frequency.") : .waiting), "\(lens)")
        }
    }

    @Test("Each reason has a sentence that ends by saying what both clouds are sized by")
    func eachReasonIsSaid() {
        let reasons: [KeynessCloud.Unavailable] = [
            .noArtifact, .lensNotPriced(.people), .configurationMismatch([]), .languageAnalysisUnavailable,
            .noTermsAboveFloor(minimum: 3), .nothingOverRepresented, .wholeSeries, .noSeriesDocuments,
        ]
        for reason in reasons {
            let sentence = WordCloudComparison.byFrequency(because: reason, in: "Berlin")
            #expect(sentence.hasSuffix("oth clouds are sized by frequency."), "\(sentence)")
            #expect(sentence.contains("Berlin") == [.noTermsAboveFloor(minimum: 3), .nothingOverRepresented, .wholeSeries,
                                                   .noSeriesDocuments].contains(reason), "\(sentence)")
        }
        #expect(WordCloudComparison.byFrequency(because: .nothingOverRepresented, in: "Berlin")
                == "In “Berlin” Distinctive found nothing to rank, so both clouds are sized by frequency.")
    }

    /// The hand-over from the open cloud, which no test can press: a menu's item opens a page pushed on the stack.
    @Test("The cloud hands over its kind of word, its measure and the words hidden in it, and the menu no longer says otherwise")
    func theCloudHandsOverWhatItShows() throws {
        typealias Scan = NaturalLanguageReadinessScanTests
        let folder = Scan.repoRoot.appending(path: "FRUSExplorer/Analytics/WordCloud")
        let cloud = Scan.code(try String(contentsOf: folder.appending(path: "WordCloudView.swift"), encoding: .utf8))
        #expect(cloud.contains("primary: scope, secondary: other, lens: lens, measure: measure,"))
        #expect(cloud.contains("hidden: sessionHiddenWords.union(hiddenWords)"))
        #expect(!cloud.contains("A comparison shows all terms"))
        let column = Scan.code(try String(contentsOf: folder.appending(path: "WordCloudComparisonView.swift"), encoding: .utf8))
        #expect(column.contains("limit: WordCloudLoader.standardTermLimit, lens: lens,"))
    }

    /// Two volumes of one subseries were both headed "Foreign Relations of the United States, 1961–1963,…" on every iPhone.
    @Test("The two columns are headed by what their volumes differ in, and VoiceOver reads the whole title")
    func volumesOfOneSubseriesAreToldApart() throws {
        let entries = try testManifestEntries()
        let titles = try ["frus1961-63v11", "frus1961-63v14"].map { id in
            try #require(entries.first { $0.volumeId == id }).displayTitle
        }
        let opening = "Foreign Relations of the United States, 1961–1963, "
        #expect(titles.allSatisfy { $0.hasPrefix(opening) }, "a control: the first fifty characters are the same, \(titles)")
        #expect(titles.map(VolumeBarTitle.drawnTitle(for:)).map { String($0.prefix(24)) }
                == ["1961–1963, Volume XI, Cu", "1961–1963, Volume XIV, B"])
        typealias Scan = NaturalLanguageReadinessScanTests
        let folder = Scan.repoRoot.appending(path: "FRUSExplorer/Analytics/WordCloud")
        let column = Scan.code(try String(contentsOf: folder.appending(path: "WordCloudComparisonView.swift"), encoding: .utf8))
        #expect(column.contains("Text(drawnTitle)") && column.contains(".accessibilityLabel(title)"))
        #expect(column.contains("WordCloudComparison.Reading(title: drawnTitle,"), "the sentence names a column by its heading")
    }
}

/// The four refusals that once told the reader only to quit and reopen (#1539).
struct LanguageAnalysisRefusalCopyTests {

    /// Each refusal for want of language analysis, by file and key, with what it calls the app: "the app" on the screen
    /// since row L176 (the owner's answers 836 and 837).
    static let refusals: [(path: String, key: String, app: String)] = [
        ("FRUSExplorer/Search/CollocationView.swift", "search.collocation.unavailable.languageAnalysis", "the app"),
        ("FRUSExplorer/Analytics/WordCloud/WordCloudView.swift", "wordcloud.keyness.unavailable.languageAnalysis", "the app"),
        ("FRUSExplorer/Analytics/WordCloud/WordCloudView.swift", "wordcloud.lens.unavailable.names %@ %@", "the app"),
        ("FRUSExplorer/Analytics/WordCloud/WordCloudView.swift", "wordcloud.lens.unavailable.classes %@ %@", "the app"),
    ]

    @Test("Each refusal says the app checks again when the reader comes back, and keeps quitting as the fallback",
          arguments: refusals.map(\.key))
    func refusalSaysTheAppChecksAgain(key: String) throws {
        // Fails on the copy #1373 shipped, whose only advice — "Quitting and reopening … may restore
        // it" — stopped being the whole truth once the app re-checks by itself.
        let entry = try #require(Self.refusals.first { $0.key == key })
        let source = try String(contentsOf: NaturalLanguageReadinessScanTests.repoRoot.appending(path: entry.path),
                                encoding: .utf8)
        let declared = try #require(source.range(of: "localized: \"\(key)\""), "\(key) is not declared in \(entry.path)")
        let open = try #require(source.range(of: "defaultValue: \"", range: declared.upperBound..<source.endIndex))
        let close = try #require(source.range(of: "\")", range: open.upperBound..<source.endIndex))
        let text = String(source[open.upperBound..<close.lowerBound])
        let opening = entry.app.prefix(1).uppercased() + entry.app.dropFirst()
        #expect(text.contains("\(opening) checks again each time you come back to it"), "\(key): \(text)")
        #expect(text.hasSuffix("if it doesn’t, quitting and reopening \(entry.app) may restore it."), "\(key): \(text)")
    }
}

// MARK: - WordCloudPlateAppearanceTests

/// An exported word-cloud plate looks the same whatever appearance the device is in (the 2026-09-28 audit).
///
/// The plate's band is a near-white `Color(white: 0.96)` on a white canvas, but its "FRUS Explorer" credit was drawn
/// in `.secondary` and its words in system colours, and nothing pinned the plate's colour scheme — so in a dark
/// environment the credit resolved to a light grey on that near-white band, and the words to their dark-mode tints.
/// The analytics figure canvas has pinned light since D3 (`AnalyticsFigureCanvas`). The same view renders the cloud a
/// collection's exports embed (PDF and HTML from the export sheet; Word when its exporter is asked). The test renders the real `WordCloudImageContent` under an
/// injected dark and light environment through `ImageRenderer`, as the exporter does, and compares the pixels: it
/// proves the pin holds against a dark environment. Whether the exporter's `ImageRenderer` actually handed the plate the
/// device's appearance before the pin was not measured, so the defect is a risk the pin removes, not one observed on a
/// device. Runs on any destination.
@Suite("A word-cloud plate draws the same in dark appearance as in light")
@MainActor
struct WordCloudPlateAppearanceTests {

    /// The plate's pixels when the surrounding environment is `scheme`.
    private func pixels(_ scheme: ColorScheme) throws -> Data {
        let size = CGSize(width: 480, height: 360)
        let placements = WordCloudLayout.place(
            terms: [TermCount(term: "embassy", count: 40), TermCount(term: "treaty", count: 25),
                    TermCount(term: "neutrality", count: 12), TermCount(term: "tariff", count: 9)],
            in: CGSize(width: size.width, height: size.height - 92), maxWords: 10, minFontSize: 16, maxFontSize: 64,
            spacingScale: 1, widthFactor: 0.6)
        #expect(!placements.isEmpty, "the layout placed nothing, so the words' colours are not compared")
        let content = WordCloudImageContent(
            placements: placements, title: "Berlin, 1948", size: size, captionBand: 92,
            palette: WordCloudExporter.palette, provenanceLine: "Whole corpus · FRUS Explorer")
            .environment(\.colorScheme, scheme)
        let renderer = ImageRenderer(content: content)
        renderer.scale = 1
        let image = try #require(renderer.cgImage, "the plate did not render")
        return try #require(image.dataProvider?.data as Data?, "the plate's pixels could not be read")
    }

    @Test("The plate's credit, band and words do not change with the device's appearance")
    func plateIgnoresTheAppearance() throws {
        let light = try pixels(.light)
        #expect(try pixels(.light) == light, "two light renders differ, so a difference below would mean nothing")
        #expect(try pixels(.dark) == light,
                "the plate drew differently in dark appearance: its credit or its words follow the device")
    }
}


// MARK: - LanguageAnalysisRecordCopyTests (#1608)

/// What **Copy Language Analysis Record** puts on the clipboard, and that the row's button copies
/// it (#1608).
///
/// The release log holds the language check's lines and a phone does not keep them: read from a
/// collection of 2026-10-11, the owner's iPhone held the app's own lines for about nine hours. The
/// button copies the same lines from the process itself, under the build and the system that
/// wrote them, so a tester can paste them into a report.
///
/// The text is built by ``LanguageAnalysisRecordReport`` from values, so it is tested whole here.
/// What the button does when pressed is a SwiftUI action no unit test can press: the scan below
/// holds it to the report and to both platforms' clipboards, and the press itself was made on a
/// simulator, where `simctl pbpaste` read the text back (the pull request says what it held).
///
/// Version history:
///   1.0 — 2026-10-12: #1608 — initial implementation
struct LanguageAnalysisRecordCopyTests {

    /// Four hours behind UTC, whatever the host's zone.
    private static let zone = TimeZone(secondsFromGMT: -4 * 3600)!
    /// 2026-10-12T03:44:26.875Z, a fraction a `Double` holds exactly.
    private static let start = Date(timeIntervalSince1970: 1_791_776_666.875)

    private static let iPhone = LanguageAnalysisRecordReport.Environment(
        appVersion: "0.2", appBuild: "50", system: "iOS Version 27.0.1 (Build 24A123)",
        deviceModel: "iPhone18,1")

    /// The owner's own record of 2026-10-11, to the same millisecond pattern.
    private static let started = "warm-up started; trigger=firstForeground app=active age=2897.136s"
    private static let verdict = "verdict trigger=firstForeground app=active age=2897.136s took=30.141s "
        + "listed=[Language,Script,TokenType] assets LexicalClass=available@0.105s NameType=available@0.005s "
        + "Lemma=timedOut@30.005s withheld=[Lemma]; canary lemmas=false classes=true names=true"

    @Test("The report names the build and the system, the time it was copied, and each line with its time")
    func reportText() {
        var record = NaturalLanguageReadiness.SessionRecord()
        record.append(.init(date: Self.start, text: Self.started))
        record.append(.init(date: Self.start.addingTimeInterval(30.25), text: Self.verdict))
        let text = LanguageAnalysisRecordReport.text(
            record: record, environment: Self.iPhone,
            copiedAt: Self.start.addingTimeInterval(167.125), timeZone: Self.zone)
        #expect(text == """
            FRUS Explorer — language analysis
            app: 0.2 (50)
            system: iOS Version 27.0.1 (Build 24A123)
            device: iPhone18,1
            copied: 2026-10-11T23:47:14.000-04:00
            record:
              2026-10-11T23:44:26.875-04:00 \(Self.started)
              2026-10-11T23:44:57.125-04:00 \(Self.verdict)
            """)
    }

    @Test("Each line of the record is the line the release log wrote, unchanged")
    func linesAreTheLogsOwn() {
        // Built from the real events through the real `logLine(for:)`, as `record(_:)` keeps them.
        let warmUp = NaturalLanguageWarmUp(
            trigger: .recheck, applicationState: .active, schemesListed: ["Language", "Script", "TokenType"],
            assetRequests: [.init(scheme: "Lemma", answer: .timedOut, seconds: 30.004)],
            seconds: 30.01, processAge: 3353.5, withheld: ["Lemma"])
        let events: [NaturalLanguageReadiness.Event] = [
            .started(.firstForeground, .active, processAge: 2897.136),
            .rechecked(warmUp, found: nil, adopted: false),
        ]
        var record = NaturalLanguageReadiness.SessionRecord()
        for (offset, event) in events.enumerated() {
            record.append(.init(date: Self.start.addingTimeInterval(Double(offset)),
                                text: NaturalLanguageReadiness.logLine(for: event)))
        }
        let lines = LanguageAnalysisRecordReport.text(
            record: record, environment: Self.iPhone, copiedAt: Self.start, timeZone: Self.zone)
            .components(separatedBy: "\n")
        #expect(lines.count == 8)
        #expect(lines[6] == "  2026-10-11T23:44:26.875-04:00 " + NaturalLanguageReadiness.logLine(for: events[0]))
        #expect(lines[7] == "  2026-10-11T23:44:27.875-04:00 " + NaturalLanguageReadiness.logLine(for: events[1]))
        #expect(lines[7].hasSuffix("canary not run, every missing scheme's request is unanswered; kept the earlier verdict"))
    }

    @Test("A session with no line yet copies a report that says so")
    func anEmptyRecordSaysSo() {
        let text = LanguageAnalysisRecordReport.text(
            record: .init(), environment: Self.iPhone, copiedAt: Self.start, timeZone: Self.zone)
        #expect(text.components(separatedBy: "\n") == [
            "FRUS Explorer — language analysis",
            "app: 0.2 (50)",
            "system: iOS Version 27.0.1 (Build 24A123)",
            "device: iPhone18,1",
            "copied: 2026-10-11T23:44:26.875-04:00",
            "record: no line written yet in this session",
        ])
    }

    @Test("A record that dropped lines says how many, where they were")
    func droppedLinesAreCounted() {
        typealias Record = NaturalLanguageReadiness.SessionRecord
        var record = Record()
        for index in 0..<(Record.capacity + 3) {
            record.append(.init(date: Self.start.addingTimeInterval(Double(index)), text: "line \(index)"))
        }
        let lines = LanguageAnalysisRecordReport.text(
            record: record, environment: Self.iPhone, copiedAt: Self.start, timeZone: Self.zone)
            .components(separatedBy: "\n")
        // Five lines above the record, its heading, the kept lines and the one that counts.
        #expect(lines.count == 6 + Record.capacity + 1)
        #expect(lines[6 + Record.leadingLinesKept] == "  (3 lines written between these were not kept)")
        #expect(lines.last?.hasSuffix(" line \(Record.capacity + 2)") == true)
    }

    @Test("This process's own environment names the app's build and the system it runs on")
    @MainActor
    func theCurrentEnvironment() throws {
        let environment = LanguageAnalysisRecordReport.Environment.current
        let build = try #require(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String)
        let version = try #require(
            Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String)
        #expect(environment.appBuild == build)
        #expect(environment.appVersion == version)
        #expect(environment.system.hasSuffix(ProcessInfo.processInfo.operatingSystemVersionString))
        #expect(environment.system.count > ProcessInfo.processInfo.operatingSystemVersionString.count + 1,
                "the system has a version and no name: \(environment.system)")
        #expect(!environment.deviceModel.isEmpty)
    }

    @Test("The row's button copies the session's record, on the clipboard of each platform")
    func theButtonCopiesTheRecord() throws {
        typealias Scan = NaturalLanguageReadinessScanTests
        func squeezed(_ text: some StringProtocol) -> String {
            String(text.unicodeScalars.filter { !CharacterSet.whitespacesAndNewlines.contains($0) }
                .map(Character.init))
        }
        let source = Scan.code(try String(contentsOf:
            Scan.repoRoot.appending(path: "FRUSExplorer/Settings/DataRecoveryView.swift"), encoding: .utf8))
        let row = try #require(source.range(of: "struct LanguageAnalysisRow: View {"))
        // The row's body holds the button, and the button's action is the copy.
        let body = try #require(Scan.braceBody(in: source, after: row.upperBound))
        #expect(squeezed(source[body]).contains("Button{copyRecord()}label:{Label(didCopy?Self.copiedLabel:Self.copyLabel,"),
                "LanguageAnalysisRow's body no longer holds the Copy button")
        // The copy reads the kit's record of this process and writes it where each platform pastes from.
        let declared = try #require(source.range(of: "private func copyRecord()", range: row.upperBound..<source.endIndex))
        let copy = squeezed(source[try #require(Scan.braceBody(in: source, after: declared.upperBound))])
        #expect(copy.contains("LanguageAnalysisRecordReport.text(record:NaturalLanguageReadiness.sessionRecord,environment:.current)"))
        #expect(copy.contains("UIPasteboard.general.string=text"))
        #expect(copy.contains("NSPasteboard.general.setString(text,forType:.string)"))
        #expect(copy.contains("AccessibilityNotification.Announcement(Self.copiedLabel).post()"))
    }
}
