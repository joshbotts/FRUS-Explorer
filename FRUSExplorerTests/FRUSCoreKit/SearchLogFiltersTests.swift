// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif

// MARK: - SearchLogFiltersTests

/// The search log names every filter a search used (the owner's answer 833), in every kind of row it holds: a Meaning
/// search with filters, with none and inside a set of documents, a question that ranked a keyword list, or its whole match, a
/// keyword search for one subject and one for a subject area, and the rows that 1.0 and 1.1 wrote, which say that their
/// filters were not recorded.
///
/// Version history:
///   1.0 — 2026-12-22 (row L170, the owner's answer 833): initial implementation
@Suite("FRUSCoreKit — the search log names every filter a search used")
struct SearchLogFiltersTests {

    private static let english = Locale(identifier: "en_US")
    #if SWIFT_PACKAGE
    private static let resources = testIndexingResources
    #else
    private static let resources = IndexingResources.bundled
    #endif

    /// How every Meaning row begins.
    private static let method = "ranked by meaning, not by keywords; the search’s words did not have to appear"
    /// How a keyword row begins whose search looked in every field.
    private static let fields = "searched document text, summaries, research notes, and front matter"
    /// What *Documents only* left out of a search that could find front matter.
    private static let documentsOnly =
        "documents only, leaving out editorial notes and the front matter that the volumes’ editors wrote"

    /// A row's scope, as the log prints it.
    private static func prose(_ signature: String) throws -> String {
        try #require(SearchScopeSignature.describe(signature, resources: resources, locale: english)).joined(separator: "; ")
    }

    /// The signature of a Meaning search for `parameters`, whose filters were applied to `askedOf` of the closest matches.
    private static func meaning(_ parameters: SearchParameters, askedOf: Int? = 100) -> String {
        SearchScopeSignature.semanticSignature(for: parameters, route: .meaning, askedOf: askedOf)
    }

    /// The signature of a question that ranked a held list under `parameters`.
    private static func ranking(_ parameters: SearchParameters) -> String {
        SearchScopeSignature.semanticSignature(for: parameters, route: .rankedByMeaning(unranked: 3), askedOf: nil)
    }

    // MARK: A Meaning search

    @Test("A Meaning search names its filters, and how many of the closest matches they were applied to")
    func aSearchWithFilters() throws {
        let search = SearchParameters(keywords: "why did the talks fail", yearKeys: ["1973"],
                                      documentTypeFilter: .documentsOnly)
        #expect(Self.meaning(search)
                == "route=semantic;engine=on-device;filters=set;years=1973;type=documents;top=100")
        #expect(try Self.prose(Self.meaning(search))
                == "\(Self.method); years 1973; documents only, leaving out editorial notes; filters applied only to the 100 closest matches")
    }

    @Test("A Meaning search with no filter says no more than it did, and its key says that there was none")
    func aSearchWithNone() throws {
        #expect(Self.meaning(SearchParameters(keywords: "why did the talks fail"))
                == "route=semantic;engine=on-device;filters=none")
        #expect(try Self.prose(Self.meaning(SearchParameters(keywords: "why did the talks fail"))) == Self.method)
    }

    @Test("Inside a set the row names the set, then the filters, and counts the matches only where the ranking held more")
    func aSearchInsideASet() throws {
        let search = SearchParameters(keywords: "q", yearKeys: ["1973"], documentIds: (1...212).map { "v/d\($0)" })
        let set = "ranked inside a set of 212 documents, not across the whole series"
        #expect(try Self.prose(Self.meaning(search))
                == "\(Self.method); \(set); years 1973; filters applied only to the 100 closest matches")
        #expect(try Self.prose(Self.meaning(search, askedOf: nil)) == "\(Self.method); \(set); years 1973")
        #expect(try Self.prose(Self.meaning(SearchParameters(documentIds: search.documentIds), askedOf: 100))
                == "\(Self.method); \(set)", "a set is what was ranked, and no filter")
    }

    @Test("The count of matches is the run's own, grouped, and has a singular")
    func theCountOfMatches() throws {
        let search = SearchParameters(yearKeys: ["1973"])
        #expect(try Self.prose(Self.meaning(search, askedOf: 1_000)).hasSuffix("; filters applied only to the 1,000 closest matches"))
        #expect(try Self.prose(Self.meaning(search, askedOf: 1)).hasSuffix("; filters applied only to the closest match"))
    }

    // MARK: A question over a keyword list

    /// A held list keeps its front matter, last, so what became of it is recorded. A plain Meaning search finds none.
    @Test("A question that ranked a keyword list names its filters, front matter among them, and counts no matches",
          arguments: [
            (SearchParameters(documentTypeFilter: .documentsOnly), "; \(documentsOnly)"),
            (SearchParameters(documentTypeFilter: .documentsOnly, includeFrontMatter: false),
             "; documents only, leaving out editorial notes and all front matter"),
            (SearchParameters(includeFrontMatter: false), "; leaving out all front matter"),
            (SearchParameters(documentTypeFilter: .editorialNotesOnly, includeFrontMatter: false),
             "; editorial notes only; leaving out all front matter"),
            (SearchParameters(yearKeys: ["1973"]), "; years 1973"),
            (SearchParameters(), ""),
          ])
    func aQuestionOverAList(search: SearchParameters, filters: String) throws {
        let list = (1...212).map { "v/d\($0)" }
        let base = "base=keywords:212:%22wheat%20shipments%22"
        let row = "\(Self.method); ranked inside a set of 212 documents, not across the whole series\(filters)"
            + "; inside the results of a keyword search for “wheat shipments” (212 documents)"
        var gated = search
        gated.documentIds = list
        let ranked = try #require(SearchScopeSignature.layered(Self.ranking(gated), parameters: gated, basePart: base))
        #expect(try Self.prose(ranked) == row)
        // A list cut at its ceiling is ranked whole, inside the filters, and its row reads the same.
        let whole = SearchScopeSignature.semanticSignature(rankingInside: list, filteredBy: search)
        #expect(try Self.prose(#require(SearchScopeSignature.layered(whole, parameters: search, basePart: base))) == row)
        #expect(whole == Self.ranking(gated))
    }

    @Test("A Meaning search across the series says nothing of front matter, which it never finds")
    func frontMatterIsNoFilterOfASearch() throws {
        #expect(Self.meaning(SearchParameters(includeFrontMatter: false)) == Self.meaning(SearchParameters()))
        #expect(try Self.prose(Self.meaning(SearchParameters(documentTypeFilter: .documentsOnly, includeFrontMatter: false),
                                            askedOf: nil))
                == "\(Self.method); documents only, leaving out editorial notes")
    }

    // MARK: A keyword search

    @Test("A keyword row names one subject, or a subject area, or both, each as what it is")
    func oneSubjectAndAnArea() throws {
        let area = "Arms Control and Disarmament\u{1F}Collective Security"
        let subject = SearchParameters(keywords: "x", subjectRef: "collective-security", subjectName: "Collective Security")
        #expect(try Self.prose(SearchScopeSignature.signature(for: subject)) == "\(Self.fields); subject Collective Security")
        #expect(try Self.prose(SearchScopeSignature.signature(for: SearchParameters(keywords: "x", subjectBucketKey: area)))
                == "\(Self.fields); subject area Collective Security")
        var both = subject
        both.subjectBucketKey = area
        #expect(try Self.prose(SearchScopeSignature.signature(for: both))
                == "\(Self.fields); subject area Collective Security; subject Collective Security")
        #expect(try Self.prose(Self.meaning(both, askedOf: nil))
                == "\(Self.method); subject area Collective Security; subject Collective Security")
    }

    @Test("A subject is recorded by its ref and its name, whatever is in them, and only where one is set")
    func theSubjectsPart() throws {
        // The key's own punctuation in a name neither ends a part nor starts one: 1.0 and 1.1 give up on a keyword key with
        // a part that has no "=", and print it raw.
        let name = "SALT; arms = talks: 50% & “parity”"
        let search = SearchParameters(keywords: "x", subjectRef: "salt;a=b:c", subjectName: name)
        let key = SearchScopeSignature.signature(for: search)
        #expect(key.contains(";subj=any;topic=salt%3Ba%3Db%3Ac:SALT%3B%20arms%20%3D%20talks%3A%2050%25"), "\(key)")
        for signature in [key, Self.meaning(search)] {
            #expect(signature.split(separator: ";").allSatisfy { $0.filter { $0 == "=" }.count == 1 }, "\(signature)")
            #expect(try Self.prose(signature).contains("; subject \(name)"))
        }
        // Without a name it is the vocabulary's, and a ref the vocabulary lacks is printed as it is.
        #expect(try Self.prose(SearchScopeSignature.signature(for: SearchParameters(subjectRef: "collective-security")))
                == "\(Self.fields); subject Collective Security")
        #expect(try Self.prose(SearchScopeSignature.signature(for: SearchParameters(subjectRef: "no-such-subject")))
                == "\(Self.fields); subject no-such-subject")
        #expect(!SearchScopeSignature.signature(for: SearchParameters(keywords: "x")).contains("topic"))
    }

    // MARK: Rows of 1.0 and 1.1

    /// Each key is one that 1.0 or 1.1 wrote, or that a device still on 1.1 writes into the same trail today.
    @Test("A row 1.0 or 1.1 wrote keeps its words, and a Meaning row says that its filters were not recorded",
          arguments: [
            ("route=semantic;engine=on-device", "\(method); its filters, if any, were not recorded"),
            ("route=semantic;engine=on-device;docs=212/0123456789ab",
             "\(method); ranked inside a set of 212 documents, not across the whole series; its filters, if any, were not recorded"),
            ("route=semantic;engine=on-device;docs=212/0123456789ab;base=keywords:212:wheat%20shipments",
             "\(method); ranked inside a set of 212 documents, not across the whole series; its filters, if any, were not recorded; inside the results of a keyword search for “wheat shipments” (212 documents)"),
            // A keyword row has always had every filter but one subject, which nothing in it can say was on.
            ("mode=and;dates=none;years=1973;vols=none;docs=none;exdocs=none;subj=Arms Control and Disarmament\u{1F}Collective Security;stags=empty;utags=empty;type=documents;person=none;phrase=0;prefix=0;excl=0;text=1;summ=1;notes=1;front=1;proj=none",
             "\(fields); years 1973; subject area Collective Security; documents only, leaving out editorial notes"),
          ])
    func rowsOfEarlierVersions(key: String, row: String) throws {
        #expect(try Self.prose(key) == row)
    }

    // MARK: Every filter

    /// A search for each filter there is, with the words a row has for it.
    private static let each: [(SearchParameters, String)] = [
        (SearchParameters(dateRange: DateRange(earliest: "1948-06-01", latest: "1949-05-31")), "dated June 1, 1948, to May 31, 1949"),
        (SearchParameters(yearKeys: ["1974", "1973"]), "years 1973, 1974"),
        (SearchParameters(yearKeys: []), "no years selected"),
        (SearchParameters(volumeIds: ["v1", "v2"]), "2 volumes"),
        (SearchParameters(excludeDocumentIds: ["v1/d1"]), "1 document excluded"),
        (SearchParameters(subjectBucket: 0), "subject area \(resources.documentSubjects()?.bucketVocabulary.label(at: 0) ?? "?")"),
        (SearchParameters(subjectRef: "collective-security", subjectName: "Collective Security"), "subject Collective Security"),
        (SearchParameters(userTagIds: ["t1", "t2"]), "2 of your tags"),
        (SearchParameters(documentTypeFilter: .editorialNotesOnly), "editorial notes only"),
        (SearchParameters(personRollupId: 7), "filtered to one person"),
        (SearchParameters(personRef: "p_1"),
         "filtered by one volume’s code for a person, which can miss that person in other volumes and include other people"),
    ]

    @Test("Each filter reads alike in a keyword row and a Meaning row, and all of them together in one order")
    func eachFilterReadsAlike() throws {
        for (search, words) in Self.each {
            #expect(try Self.prose(SearchScopeSignature.signature(for: search)) == "\(Self.fields); \(words)")
            #expect(try Self.prose(Self.meaning(search, askedOf: nil)) == "\(Self.method); \(words)")
            #expect(try Self.prose(Self.ranking(search)) == "\(Self.method); \(words)")
        }
        let all = SearchParameters(dateRange: DateRange(earliest: "1973-01-01", latest: "1973-12-31"), yearKeys: ["1973"],
                                   userTagIds: ["t1", "t2"], volumeIds: ["v1", "v2"], excludeDocumentIds: ["v1/d1"],
                                   documentTypeFilter: .editorialNotesOnly, personRollupId: 7, subjectBucket: 0,
                                   subjectRef: "collective-security", subjectName: "Collective Security")
        #expect(try Self.prose(Self.meaning(all, askedOf: nil)).dropFirst(Self.method.count)
                == Self.prose(SearchScopeSignature.signature(for: all)).dropFirst(Self.fields.count))
    }

    /// What a Meaning search reads none of, and what narrows neither search.
    @Test("What narrows no Meaning search is not recorded as a filter of one",
          arguments: [
            SearchParameters(phrase: "wheat shipments"), SearchParameters(booleanMode: .or),
            SearchParameters(excludedTerms: ["corn"]), SearchParameters(prefixWildcard: "negoti"),
            SearchParameters(includeDocumentText: false, includeSummaries: false), SearchParameters(includeNotes: false),
            SearchParameters(projectId: UUID()), SearchParameters(subjectTagIds: ["retired"]),
            SearchParameters(volumeIds: []), SearchParameters(excludeDocumentIds: []),
          ])
    func whatIsNoFilter(search: SearchParameters) {
        #expect(Self.meaning(search) == "route=semantic;engine=on-device;filters=none")
        #expect(Self.ranking(search) == "route=semantic;engine=on-device;filters=none")
    }

    /// A filter added to a search later is recorded in both keys, or named here as none.
    @Test("Every field of a search is one the log names, or is known to be no filter of a Meaning search")
    func everyFieldIsAccountedFor() {
        let named: Set = ["dateRange", "yearKeys", "volumeIds", "documentIds", "excludeDocumentIds", "subjectBucket",
                          "subjectBucketKey", "subjectRef", "subjectName", "userTagIds", "documentTypeFilter", "personRef",
                          "personRollupId", "personAnchor", "includeFrontMatter"]
        // `personLabel` is a name to show for the filter, and a row names no person.
        let others: Set = ["keywords", "phrase", "booleanMode", "excludedTerms", "prefixWildcard", "includeDocumentText",
                           "includeSummaries", "includeNotes", "projectId", "subjectTagIds", "personLabel"]
        #expect(Set(Mirror(reflecting: SearchParameters()).children.compactMap(\.label)) == named.union(others))
    }

    // MARK: A corpus saved from the list

    /// What a corpus saved from a list found by `route` records beside what the list is.
    private static func corpus(_ search: SearchParameters, route: ExecutedSearchRoute, askedOf: Int?) -> String {
        ResultSetScope.narrowing(ofRowsSignedBy: SearchScopeSignature.signature(for: search), route: route, askedOf: askedOf,
                                 resources: resources, locale: english).joined(separator: "; ")
    }

    @Test("A corpus saved from a Meaning list says what the log says of it, and names no field a keyword search looks in")
    func aCorpusFromAMeaningList() {
        var search = SearchParameters(keywords: "why did the talks fail", yearKeys: ["1973"], includeNotes: false,
                                      documentTypeFilter: .documentsOnly)
        #expect(Self.corpus(search, route: .meaning, askedOf: 100)
                == "years 1973; documents only, leaving out editorial notes; filters applied only to the 100 closest matches")
        // The same rows found by words keep a keyword list's record, the field left out among it.
        #expect(Self.corpus(search, route: .keywords, askedOf: nil)
                == "searched document text, summaries, and front matter; years 1973; \(Self.documentsOnly)")
        // A Meaning list with a field turned off, and nothing else, was narrowed by nothing.
        #expect(Self.corpus(SearchParameters(includeNotes: false), route: .meaning, askedOf: 100).isEmpty)
        #expect(Self.corpus(SearchParameters(volumeIds: [], includeFrontMatter: false), route: .meaning, askedOf: 100).isEmpty)
        // A volume filter is one of those applied to the closest matches. A set of documents is what was ranked.
        search = SearchParameters(volumeIds: ["v1", "v2"], documentIds: ["v1/d1", "v2/d1", "v3/d1"])
        #expect(Self.corpus(search, route: .meaning, askedOf: 100)
                == "within 2 volumes; filters applied only to the 100 closest matches; within a set of 3 documents")
        #expect(Self.corpus(search, route: .meaning, askedOf: nil) == "within 2 volumes; within a set of 3 documents")
        #expect(Self.corpus(SearchParameters(documentIds: ["v1/d1"]), route: .meaning, askedOf: 100) == "within a set of 1 document")
    }

    @Test("For every filter but the volumes, a corpus from a Meaning list has the log's own words")
    func theCorpusAndTheLogAgree() throws {
        for (search, words) in Self.each where search.volumeIds == nil {
            #expect(Self.corpus(search, route: .meaning, askedOf: 100)
                    == "\(words); filters applied only to the 100 closest matches")
            #expect(try Self.prose(Self.meaning(search))
                    == "\(Self.method); \(Self.corpus(search, route: .meaning, askedOf: 100))")
        }
    }

    // MARK: How many matches the filters were applied to

    @Test("The filters were applied to the matches listed wherever the ranking held more, and to all of it otherwise",
          arguments: [
            // Across the series, which always holds more; with few match files on the device a list is shorter.
            (listed: 100, ranked: nil, askedOf: 100), (listed: 37, ranked: nil, askedOf: 37),
            // Inside a set: more ranked than listed, as many, and fewer.
            (listed: 100, ranked: 120, askedOf: 100), (listed: 100, ranked: 100, askedOf: nil), (listed: 80, ranked: 80, askedOf: nil),
            // Nothing listed is nothing to filter.
            (listed: 0, ranked: nil, askedOf: nil), (listed: 0, ranked: 0, askedOf: nil),
          ] as [(listed: Int, ranked: Int?, askedOf: Int?)])
    func theReachOfTheFilters(listed: Int, ranked: Int?, askedOf: Int?) {
        #expect(SemanticSearchBackend.Disclosure.filtersAskedOf(listed: listed, ranked: ranked) == askedOf)
    }
}
