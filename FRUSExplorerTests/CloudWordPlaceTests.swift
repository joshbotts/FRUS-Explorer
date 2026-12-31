// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
import SwiftData
@testable import FRUSExplorer

/// A cloud's word, charted and searched inside the cloud's own documents (row L194, the owner's answer 1016): what each kind of
/// cloud offers, in which words, and what each item hands over.
///
/// Version history:
///   1.0 — 2026-12-30: row L194
@Suite("L194: a cloud's word can be looked for inside the cloud's own documents")
@MainActor
struct CloudWordPlaceTests {

    private static let id = UUID()

    /// Every kind of cloud, with its two items as the owner approved them.
    private static let kinds: [(scope: WordCloudScope, analyze: String?, search: String?)] = [
        (.workingCorpus(id: id), "Analyze within this corpus", "Search within this corpus"),
        (.userTag(id: id), "Analyze within this tag", "Search within this tag"),
        (.collection(id: id), "Analyze within this collection", "Search within this collection"),
        (.savedSearch(id: id), "Analyze within this saved search", "Search within this saved search"),
        (.volume(volumeId: "v1"), "Analyze within this volume", "Search within this volume"),
        (.subseries(subseriesId: "1948"), "Analyze within this subseries", "Search within this subseries"),
        (.customScope(id: id), "Analyze within this scope", "Search within this scope"),
        (.subjectCategory(category: "Warfare", subcategory: nil), "Analyze within this subject", "Search within this subject"),
        (.dateRange(startISO: "1948-06-24", endISO: "1949-05-12"), nil, "Search within these dates"),
        (.corpus, nil, nil),
        (.document(volumeId: "v1", documentId: "d1"), nil, nil),
    ]

    private static func place(_ scope: WordCloudScope, _ context: ModelContext, indexed: Set<String> = ["v1", "v2"]) -> CloudWordPlace? {
        CloudWordPlace(scope, volumeIdsOfSubseries: { $0 == "1948" ? ["v1", "v2", "v3"] : [] }, in: context, indexedVolumeIds: indexed)
    }

    @Test("Each kind of cloud has its two items in its own words; one of every volume and one of a document have neither, and one of dates no chart")
    func theWords() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let scope = CustomVolumeScope(name: "Germany", volumeIds: ["v2", "v9"])
        context.insert(scope)
        try context.save()
        for (cloud, analyze, search) in Self.kinds {
            #expect(CloudWordPlace.analyzeLabel(for: cloud) == analyze && CloudWordPlace.searchLabel(for: cloud) == search, "\(cloud)")
            // What offers an item has something to hand over, but for a volume scope and a subject whose volumes can't be told.
            guard cloud != .customScope(id: Self.id), cloud != .subjectCategory(category: "Warfare", subcategory: nil) else { continue }
            let place = Self.place(cloud, context)
            #expect((place == nil) == (search == nil), "\(cloud)")
            #expect((place?.chart(of: "say", title: "It") == nil) == (analyze == nil), "\(cloud)")
        }
        #expect(Self.place(.customScope(id: scope.id), context) == .volumes(["v2"]), "the volumes that are indexed")
        #expect(Self.place(.customScope(id: scope.id), context, indexed: ["v1"]) == nil, "never none, which would be every volume (#258)")
        #expect(Self.place(.customScope(id: Self.id), context) == nil, "a scope that has been deleted")
        #expect(Self.place(.subseries(subseriesId: "1900"), context) == nil)
        withExtendedLifetime(container) {}
    }

    @Test("Volumes go as a filter, a tag as Search's own, days as dates, and any other set beside the search")
    func whatIsHandedOver() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        let indexed: Set<String> = ["v1", "v2"]
        func place(_ scope: WordCloudScope) throws -> CloudWordPlace { try #require(Self.place(scope, context)) }

        // The cloud counted the volumes that are indexed; the chart says how many of the scope's those are.
        let subseries = try place(.subseries(subseriesId: "1948"))
        #expect(subseries.search(for: "say OR said", indexedVolumeIds: indexed) == SearchParameters(keywords: "say OR said", volumeIds: ["v1", "v2"]))
        #expect(subseries.chart(of: "say OR said", title: "1948") == AnalyticsParameters(term: "say OR said", scopeVolumeIds: ["v1", "v2", "v3"], scopeLabel: "1948"))
        #expect(subseries.setToSearchInside == nil)

        let tag = try place(.userTag(id: Self.id))
        #expect(tag.search(for: "treaty", indexedVolumeIds: indexed) == SearchParameters(keywords: "treaty", userTagIds: [Self.id.uuidString]))
        #expect(tag.setToSearchInside == nil)
        #expect(tag.chart(of: "treaty", title: "Containment")?.scopeRecord == ReaderSetRecord(kind: .tag, id: Self.id))

        for (scope, kind) in [(WordCloudScope.workingCorpus(id: Self.id), ReaderSetRecord.Kind.workingCorpus), (.collection(id: Self.id), .collection), (.savedSearch(id: Self.id), .savedSearch)] {
            let set = try place(scope)
            #expect(set.search(for: "treaty", indexedVolumeIds: indexed) == SearchParameters(keywords: "treaty"))
            #expect(set.setToSearchInside == ReaderSetRecord(kind: kind, id: Self.id))
            #expect(set.chart(of: "treaty", title: "It") == AnalyticsParameters(term: "treaty", scopeLabel: "It", scopeRecord: ReaderSetRecord(kind: kind, id: Self.id)))
        }

        let days = try place(.dateRange(startISO: "1948-06-24", endISO: "1949-05-12"))
        #expect(days.search(for: "treaty", indexedVolumeIds: indexed)
            == SearchParameters(keywords: "treaty", dateRange: DateRange(earliest: "1948-06-24", latest: "1949-05-12")))
        #expect(days.setToSearchInside == nil && days.chart(of: "treaty", title: "It") == nil)
        withExtendedLifetime(container) {}
    }

    /// The menu and VoiceOver's actions are the view's own, so its source is read: every way out of a cloud by a word goes through
    /// the one query, and each list has the two items as actions.
    @Test("Every item, a tap and VoiceOver's actions look for the word as the cloud counts it")
    func everyWayOutAsksForTheForms() throws {
        typealias Scan = NaturalLanguageReadinessScanTests
        let view = Scan.code(try String(contentsOf: Scan.repoRoot.appending(path: "FRUSExplorer/Analytics/WordCloud/WordCloudView.swift"), encoding: .utf8))
        #expect(view.components(separatedBy: "let query = query(for: term)").count - 1 == 2, "the chart and the search")
        #expect(view.contains("CloudWordSearch.query(for: term, lens: lens,"))
        for stray in ["AnalyticsParameters(term: term", "SearchParameters(keywords: term"] { #expect(!view.contains(stray), "\(stray)") }
        #expect(view.components(separatedBy: ".accessibilityActions { withinActions(term:").count - 1 == 2, "both lists")
        #expect(view.components(separatedBy: "within: place)").count - 1 == 4, "two in the menu and two for VoiceOver")
        #expect(view.contains("countsBaseForms: (result.languageAnalysis ?? languageHealth)?.lemmatizes ?? true)"))
        // A set with nothing to look in is said by the cloud, and nothing else opens Search inside one.
        #expect(view.contains("case .nothing(let why)?: whyNoSearch = why") && view.contains(#".alert(whyNoSearch ?? "", isPresented:"#))
        #expect(!view.contains("NamedDocumentSet(record:"))
    }
}
