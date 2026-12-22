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

// MARK: - QueryMethodAppendixFixtureTests

/// A fixture trail's method appendix, held to the byte in each of its three formats (S17b).
///
/// The appendix is rendered for a host that fixes the locale (`en_US`), the calendar (Gregorian) and
/// the time zone (UTC), with the app's version passed in and no data files. With those fixed it is the
/// same file on every platform the kit compiles for, which is what lets FRUS Explorer Light write a
/// researcher's appendix as the app does: this suite runs in Xcode on iOS, in `swift test` on macOS and
/// in the web edition's Linux CI, against the one set of literals below.
///
/// The trail holds one row of each kind the appendix reads differently: an exact count, a floor inside
/// a working corpus of 1,200 documents (whose counts must be grouped as Foundation groups `%lld`), a
/// keyword zero, three Meaning rows (a question that ranked a held keyword list under a filter; a zero, which is no
/// term's absence, whose filters were applied only to the closest matches; and one that 1.0 or 1.1 wrote, whose filters
/// were not recorded), a count complete without a total, for a search by one subject, and a row written before M-2 with no
/// time, which sorts last. Its one searched corpus was captured short of its matches, and research logging is off.
///
/// Version history:
///   1.0 — Session 2026-10-25 (FRUS Explorer Light, S17b): initial implementation, with the appendix's
///          move into the kit
///   1.1 — 2026-12-22 (row L170, the owner's answers 832 and 833): a Meaning row names its filters, one of 1.0 or 1.1 says
///          that its were not recorded, and a search by one subject names it
@Suite("The method appendix of a fixture trail, the same file on every platform")
struct QueryMethodAppendixFixtureTests {

    // MARK: - The trail

    static let projectOne = UUID(uuidString: "00000000-0000-0000-0000-00000000F001")!
    static let projectTwo = UUID(uuidString: "00000000-0000-0000-0000-00000000F002")!
    static let grainCorpus = UUID(uuidString: "00000000-0000-0000-0000-00000000C001")!
    static let otherCorpus = UUID(uuidString: "00000000-0000-0000-0000-00000000C002")!

    /// The corpus's 1,200 documents, in the order they were captured.
    static let corpusKeys = (1...1_200).map { "frus1948v04/d\($0)" }

    /// What the question that ranked the 212 results for "wheat shipments" ran under: the list, and *Documents only*.
    static let heldList = SearchParameters(documentIds: Array(corpusKeys.prefix(212)), documentTypeFilter: .documentsOnly)

    static func row(_ number: Int) -> UUID {
        UUID(uuidString: String(format: "00000000-0000-0000-0000-%012lld", Int64(number)))!
    }

    static func date(_ iso: String) -> Date {
        ISO8601DateFormatter().date(from: iso)!
    }

    /// The host every rendering here uses: an app version, no data files, and a fixed locale,
    /// calendar and time zone.
    static let host = QueryMethodAppendix.Host(
        appVersion: "1.0", resources: .none, locale: Locale(identifier: "en_US"),
        calendar: Calendar(identifier: .gregorian), timeZone: TimeZone(identifier: "UTC")!)

    /// The trail, in an order that is not the appendix's: the kit sorts it oldest first.
    static func searches() -> [RecordedSearch] {
        [
            RecordedSearch(
                id: row(5), queryText: "Kennan", resultCount: 41),
            RecordedSearch(
                id: row(3), queryText: "\"offset agreement\"", resultCount: 0, projectId: projectOne,
                executedAt: date("2026-10-22T11:05:00Z"), loadedCount: 0, matchCount: 0, fetchLimit: 7_500,
                indexedVolumeCount: 553,
                scopeSignature: SearchScopeSignature.signature(for: SearchParameters(
                    phrase: "offset agreement", yearKeys: ["1953", "1951"], userTagIds: ["t1", "t2"],
                    volumeIds: ["frus1952-54v05p2", "frus1952-54v05p1"], projectId: projectOne,
                    documentTypeFilter: .documentsOnly, personRef: "p_ACH_1"))),
            RecordedSearch(
                id: row(1), queryText: "Berlin airlift", resultCount: 212, projectId: projectOne,
                executedAt: date("2026-10-20T09:15:00Z"), loadedCount: 212, matchCount: 212, fetchLimit: 7_500,
                indexedVolumeCount: 553,
                scopeSignature: SearchScopeSignature.signature(for: SearchParameters(
                    keywords: "Berlin airlift", dateRange: DateRange(earliest: "1948-06-01", latest: "1949-05-31"))),
                renderedExpression: "\"berlin\" AND \"airlift\""),
            RecordedSearch(
                id: row(7), queryText: "a question nobody asked", resultCount: 0, projectId: projectOne,
                executedAt: date("2026-10-23T08:30:00Z"), loadedCount: 0, matchCount: 0, fetchLimit: 100,
                indexedVolumeCount: 553,
                scopeSignature: SearchScopeSignature.semanticSignature(
                    for: SearchParameters(yearKeys: ["1973"], documentTypeFilter: .documentsOnly),
                    route: .meaning, askedOf: 100)),
            // As 1.0 and 1.1 record it, whatever filters were set.
            RecordedSearch(
                id: row(8), queryText: "why did the price of wheat rise", resultCount: 100, projectId: projectOne,
                executedAt: date("2026-10-23T09:10:00Z"), loadedCount: 100, matchCount: 100, fetchLimit: 100,
                indexedVolumeCount: 553, scopeSignature: "route=semantic;engine=on-device"),
            RecordedSearch(
                id: row(2), queryText: "wheat | embargo", resultCount: 7_500, projectId: projectOne,
                executedAt: date("2026-10-21T16:40:00Z"), loadedCount: 7_500, matchCount: nil, fetchLimit: 7_500,
                indexedVolumeCount: 553,
                scopeSignature: SearchScopeSignature.signature(for: SearchParameters(
                    keywords: "wheat | embargo", booleanMode: .or, documentIds: corpusKeys,
                    includeSummaries: false, includeNotes: false, includeFrontMatter: false)),
                appliedCorpusId: grainCorpus),
            RecordedSearch(
                id: row(6), queryText: "Bevin", resultCount: 37, projectId: projectTwo,
                executedAt: date("2026-10-24T13:20:00Z"), loadedCount: 37, matchCount: nil, fetchLimit: 1_000,
                indexedVolumeCount: 12,
                scopeSignature: SearchScopeSignature.signature(for: SearchParameters(
                    keywords: "Bevin", excludedTerms: ["Attlee"], prefixWildcard: "negoti",
                    includeSummaries: false, includeNotes: false,
                    subjectRef: "collective-security", subjectName: "Collective Security")),
                renderedExpression: "\"bevin\" negoti* NOT \"attlee\""),
            RecordedSearch(
                id: row(4), queryText: "how did the embassy respond to the embargo", resultCount: 100,
                projectId: projectOne, executedAt: date("2026-10-23T08:00:00Z"), loadedCount: 100, matchCount: nil,
                fetchLimit: 100, indexedVolumeCount: 553,
                scopeSignature: SearchScopeSignature.layered(
                    SearchScopeSignature.semanticSignature(for: heldList, route: .rankedByMeaning(unranked: 0), askedOf: nil),
                    parameters: heldList, basePart: "base=keywords:212:%22wheat%20shipments%22")),
        ]
    }

    /// The searched corpus's coverage, gathered and partitioned by the kit's rules: 43 opened, 12
    /// annotated and 5 collected of its 1,200, 45 in all, with logging off; and a corpus no row
    /// searched, which the appendix must leave out.
    static func coverage() -> [QueryMethodAppendix.CorpusCoverage] {
        let keys = DocumentEngagementService.GatheredKeys(
            opened: Set(corpusKeys[0..<43]), annotated: Set(corpusKeys[29..<41]),
            collected: Set(corpusKeys[40..<45]))
        return [
            QueryMethodAppendix.CorpusCoverage(
                corpusId: otherCorpus, corpusName: "Unsearched corpus",
                coverage: DocumentEngagementService.partition(corpusKeys: ["v1/d1"], keys: keys,
                                                              isOpenedComplete: false)),
            QueryMethodAppendix.CorpusCoverage(
                corpusId: grainCorpus, corpusName: "Grain diplomacy",
                coverage: DocumentEngagementService.partition(corpusKeys: corpusKeys, keys: keys,
                                                              isOpenedComplete: false),
                truncation: CorpusCaptureTruncation(wasTruncated: true, totalMatchCount: 40_000)),
        ]
    }

    static func appendix() -> QueryMethodAppendix {
        QueryMethodAppendix.make(
            recordedSearches: searches(),
            corpusNames: [grainCorpus: "Grain diplomacy", otherCorpus: "Unsearched corpus"],
            projectName: "Grain and the Cold War",
            researchQuestion: "How did grain shipments shape alliance politics, 1948–1955?",
            generatedAt: date("2026-10-25T14:30:00Z"),
            corpusCoverage: coverage())
    }

    // MARK: - The files

    /// `frus-query-log.md`, as the app's Settings ▸ Data & Recovery writes it.
    static let markdown = #"""
        # Method appendix: the search log

        **Project:** Grain and the Cold War
        **Research question:** How did grain shipments shape alliance politics, 1948–1955?
        **Generated:** FRUS Explorer 1.0, October 25, 2026 at 2:30\#u{202F}PM
        **Searches:** 8

        | Executed | Query | Results | Volumes indexed | Scope |
        | --- | --- | ---: | ---: | --- |
        | 10/20/2026, 9:15\#u{202F}AM | Berlin airlift | 212 | 553 | searched document text, summaries, research notes, and front matter; dated June 1, 1948, to May 31, 1949 |
        | 10/21/2026, 4:40\#u{202F}PM | wheat \| embargo | at least 7,500 | 553 | in the working corpus “Grain diplomacy”; searched document text; any term matches; 1,200 documents |
        | 10/22/2026, 11:05\#u{202F}AM | "offset agreement" | 0 | 553 | searched document text, summaries, research notes, and front matter; years 1951, 1953; 2 volumes; 2 of your tags; documents only, leaving out editorial notes and the front matter that the volumes’ editors wrote; filtered by one volume’s code for a person, which can miss that person in other volumes and include other people; phrase search; your tags limited to one project |
        | 10/23/2026, 8:00\#u{202F}AM | how did the embassy respond to the embargo | 100 | 553 | ranked by meaning, not by keywords; the search’s words did not have to appear; ranked inside a set of 212 documents, not across the whole series; documents only, leaving out editorial notes and the front matter that the volumes’ editors wrote; inside the results of a keyword search for “wheat shipments” (212 documents) |
        | 10/23/2026, 8:30\#u{202F}AM | a question nobody asked | 0 | 553 | ranked by meaning, not by keywords; the search’s words did not have to appear; years 1973; documents only, leaving out editorial notes; filters applied only to the 100 closest matches |
        | 10/23/2026, 9:10\#u{202F}AM | why did the price of wheat rise | 100 | 553 | ranked by meaning, not by keywords; the search’s words did not have to appear; its filters, if any, were not recorded |
        | 10/24/2026, 1:20\#u{202F}PM | Bevin | 37 | 12 | searched document text and front matter; subject Collective Security; words matched by their beginnings; with excluded terms |
        | — | Kennan | 41 (as reported) | — | not recorded |

        ## How much of each working corpus you examined
        - Coverage counts the documents in each working corpus that you opened, annotated, or placed in a collection in this project. It does not count what the searches found.
        - Grain diplomacy: 45 of 1,200 documents worked on · 43 opened · 12 annotated · 5 collected · 1,155 untouched
        - Grain diplomacy: Saved 1,200 of 40,000 matches
        - Research logging is off, so the count of documents opened may be lower than the number you opened.

        ## How to read this table
        - Each count is what the search found when it ran, in the volumes downloaded to that device at the time. FRUS Explorer does not run the search again. Run today, in other volumes or a newer version of FRUS Explorer, the same search may give a different count.
        - One of these searches found nothing. No document in the volumes downloaded at the time matched it, which does not mean that the FRUS series holds none.
        - Of these searches, 3 ran by meaning rather than by keywords. An AI model on the device ranked documents by how closely they match each search, so each count is the length of a ranked list, not a number of matches. A zero there does not mean that any term is absent.
        - One search reached the limit on how many documents FRUS Explorer lists for a search. Its count, shown as “at least N,” is a lower bound, not a total. Do not add it to the other counts.
        - One search was run in an earlier version of FRUS Explorer, which saved only its count. It did not save the search’s scope, the limit on its list, or how many volumes were indexed. Its count is marked “as reported” and cannot be checked against the others.

        ## Where this came from
        - FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
        - FRUS Explorer computed this rather than reading it from a source. An AI model or a scoring rule stands between the volumes and the result. Cite it as FRUS Explorer's output, not as the historical record.

        Text from Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

        """#

    /// `frus-query-log.csv`, with `count_basis`, as the app's Settings ▸ Data & Recovery writes it.
    static let csv = #"""
        #,"Method appendix: the search log"
        #
        #,"Project: Grain and the Cold War"
        #,"Research question: How did grain shipments shape alliance politics, 1948–1955?"
        #,"Generated: FRUS Explorer 1.0, October 25, 2026 at 2:30\#u{202F}PM"
        #,"Searches: 8"
        #
        #,"How much of each working corpus you examined"
        #,"Coverage counts the documents in each working corpus that you opened, annotated, or placed in a collection in this project. It does not count what the searches found."
        #,"Grain diplomacy: 45 of 1,200 documents worked on · 43 opened · 12 annotated · 5 collected · 1,155 untouched"
        #,"Grain diplomacy: Saved 1,200 of 40,000 matches"
        #,"Research logging is off, so the count of documents opened may be lower than the number you opened."
        #
        #,"How to read this table"
        #,"Each count is what the search found when it ran, in the volumes downloaded to that device at the time. FRUS Explorer does not run the search again. Run today, in other volumes or a newer version of FRUS Explorer, the same search may give a different count."
        #,"One of these searches found nothing. No document in the volumes downloaded at the time matched it, which does not mean that the FRUS series holds none."
        #,"Of these searches, 3 ran by meaning rather than by keywords. An AI model on the device ranked documents by how closely they match each search, so each count is the length of a ranked list, not a number of matches. A zero there does not mean that any term is absent."
        #,"One search reached the limit on how many documents FRUS Explorer lists for a search. Its count, shown as “at least N,” is a lower bound, not a total. Do not add it to the other counts."
        #,"One search was run in an earlier version of FRUS Explorer, which saved only its count. It did not save the search’s scope, the limit on its list, or how many volumes were indexed. Its count is marked “as reported” and cannot be checked against the others."
        #
        #,"Where this came from"
        #,"FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it."
        #,"FRUS Explorer computed this rather than reading it from a source. An AI model or a scoring rule stands between the volumes and the result. Cite it as FRUS Explorer's output, not as the historical record."
        #
        #,"Text from Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain)."
        executed_at,query,count_basis,match_count,loaded_count,fetch_limit,reported_count,indexed_volume_count,working_corpus,project_id,scope_signature,rendered_expression
        2026-10-20T09:15:00Z,"Berlin airlift",exact,212,212,,,553,"",00000000-0000-0000-0000-00000000F001,"mode=and;dates=1948-06-01..1949-05-31;years=any;vols=none;docs=none;exdocs=none;subj=any;stags=empty;utags=empty;type=all;person=none;phrase=0;prefix=0;excl=0;text=1;summ=1;notes=1;front=1;proj=none","""berlin"" AND ""airlift"""
        2026-10-21T16:40:00Z,"wheat | embargo",floor,,7500,7500,,553,"Grain diplomacy",00000000-0000-0000-0000-00000000F001,"mode=or;dates=none;years=any;vols=none;docs=1200/fa817d16ee49;exdocs=none;subj=any;stags=empty;utags=empty;type=all;person=none;phrase=0;prefix=0;excl=0;text=1;summ=0;notes=0;front=0;proj=none",""
        2026-10-22T11:05:00Z,"""offset agreement""",exact,0,0,,,553,"",00000000-0000-0000-0000-00000000F001,"mode=and;dates=none;years=1951,1953;vols=2/3b84192e2ca1;docs=none;exdocs=none;subj=any;stags=empty;utags=2/56b91a1c7d24;type=documents;person=ref:c3d6e9883529;phrase=1;prefix=0;excl=0;text=1;summ=1;notes=1;front=1;edfront=0;proj=00000000-0000-0000-0000-00000000F001",""
        2026-10-23T08:00:00Z,"how did the embassy respond to the embargo",exact,100,100,,,553,"",00000000-0000-0000-0000-00000000F001,"route=semantic;engine=on-device;docs=212/24278308390c;filters=set;type=documents;edfront=0;base=keywords:212:%22wheat%20shipments%22",""
        2026-10-23T08:30:00Z,"a question nobody asked",exact,0,0,,,553,"",00000000-0000-0000-0000-00000000F001,"route=semantic;engine=on-device;filters=set;years=1973;type=documents;top=100",""
        2026-10-23T09:10:00Z,"why did the price of wheat rise",exact,100,100,,,553,"",00000000-0000-0000-0000-00000000F001,"route=semantic;engine=on-device",""
        2026-10-24T13:20:00Z,"Bevin",complete,37,37,,,12,"",00000000-0000-0000-0000-00000000F002,"mode=and;dates=none;years=any;vols=none;docs=none;exdocs=none;subj=any;topic=collective-security:Collective%20Security;stags=empty;utags=empty;type=all;person=none;phrase=0;prefix=1;excl=1;text=1;summ=0;notes=0;front=1;proj=none","""bevin"" negoti* NOT ""attlee"""
        ,"Kennan",unrecorded,,,,41,,"",,"",""

        """#

    /// The lines a collection's PDF, HTML and Word exports print.
    static let plainTextLines = [
        "Method appendix: the search log",
        "— Each count is what the search found when it ran, in the volumes downloaded to that device at the time. FRUS Explorer does not run the search again. Run today, in other volumes or a newer version of FRUS Explorer, the same search may give a different count.",
        "— One of these searches found nothing. No document in the volumes downloaded at the time matched it, which does not mean that the FRUS series holds none.",
        "— Of these searches, 3 ran by meaning rather than by keywords. An AI model on the device ranked documents by how closely they match each search, so each count is the length of a ranked list, not a number of matches. A zero there does not mean that any term is absent.",
        "— One search reached the limit on how many documents FRUS Explorer lists for a search. Its count, shown as “at least N,” is a lower bound, not a total. Do not add it to the other counts.",
        "— One search was run in an earlier version of FRUS Explorer, which saved only its count. It did not save the search’s scope, the limit on its list, or how many volumes were indexed. Its count is marked “as reported” and cannot be checked against the others.",
        "",
        "How much of each working corpus you examined",
        "Coverage counts the documents in each working corpus that you opened, annotated, or placed in a collection in this project. It does not count what the searches found.",
        "Grain diplomacy: 45 of 1,200 documents worked on · 43 opened · 12 annotated · 5 collected · 1,155 untouched",
        "Grain diplomacy: Saved 1,200 of 40,000 matches",
        "Research logging is off, so the count of documents opened may be lower than the number you opened.",
        "",
        "Where this came from",
        "FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.",
        "FRUS Explorer computed this rather than reading it from a source. An AI model or a scoring rule stands between the volumes and the result. Cite it as FRUS Explorer's output, not as the historical record.",
        "",
        "10/20/2026, 9:15\u{202F}AM · “Berlin airlift” · 212 results · 553 volumes indexed · searched document text, summaries, research notes, and front matter; dated June 1, 1948, to May 31, 1949",
        "10/21/2026, 4:40\u{202F}PM · “wheat | embargo” · at least 7,500 results · 553 volumes indexed · in the working corpus “Grain diplomacy”; searched document text; any term matches; 1,200 documents",
        "10/22/2026, 11:05\u{202F}AM · “\"offset agreement\"” · 0 results · 553 volumes indexed · searched document text, summaries, research notes, and front matter; years 1951, 1953; 2 volumes; 2 of your tags; documents only, leaving out editorial notes and the front matter that the volumes’ editors wrote; filtered by one volume’s code for a person, which can miss that person in other volumes and include other people; phrase search; your tags limited to one project",
        "10/23/2026, 8:00\u{202F}AM · “how did the embassy respond to the embargo” · 100 results · 553 volumes indexed · ranked by meaning, not by keywords; the search’s words did not have to appear; ranked inside a set of 212 documents, not across the whole series; documents only, leaving out editorial notes and the front matter that the volumes’ editors wrote; inside the results of a keyword search for “wheat shipments” (212 documents)",
        "10/23/2026, 8:30\u{202F}AM · “a question nobody asked” · 0 results · 553 volumes indexed · ranked by meaning, not by keywords; the search’s words did not have to appear; years 1973; documents only, leaving out editorial notes; filters applied only to the 100 closest matches",
        "10/23/2026, 9:10\u{202F}AM · “why did the price of wheat rise” · 100 results · 553 volumes indexed · ranked by meaning, not by keywords; the search’s words did not have to appear; its filters, if any, were not recorded",
        "10/24/2026, 1:20\u{202F}PM · “Bevin” · 37 results · 12 volumes indexed · searched document text and front matter; subject Collective Security; words matched by their beginnings; with excluded terms",
        "— · “Kennan” · 41 results (as reported) · not recorded",
    ]

    // MARK: - Tests

    /// The first line on which two texts differ, for a failure message that shows it.
    static func firstDifference(_ actual: String, _ expected: String) -> String {
        let a = actual.components(separatedBy: "\n"), e = expected.components(separatedBy: "\n")
        for index in 0..<max(a.count, e.count) {
            let left = index < a.count ? a[index] : "<none>"
            let right = index < e.count ? e[index] : "<none>"
            if left != right {
                return "line \(index + 1)\n  actual:   \(left.debugDescription)\n  expected: \(right.debugDescription)"
            }
        }
        return "none"
    }

    @Test("The Markdown is the fixture's, byte for byte")
    func markdownIsTheFixtures() {
        let markdown = Self.appendix().markdown(for: Self.host)
        #expect(markdown == Self.markdown, "first difference: \(Self.firstDifference(markdown, Self.markdown))")
    }

    @Test("The CSV, with count_basis, is the fixture's, byte for byte")
    func csvIsTheFixtures() {
        let csv = Self.appendix().csv(for: Self.host)
        #expect(csv == Self.csv, "first difference: \(Self.firstDifference(csv, Self.csv))")
    }

    /// The method lines were bare `#` lines, which a spreadsheet splits at their commas (#2216), and a project's name and
    /// its research question are the reader's own text: the question's editor takes a line break, which left the rest
    /// of the question on a line with no mark, where a script that skips `#` lines reads it as the table's header.
    @Test("A spreadsheet gets each method line in one cell after its mark, whatever the reader typed")
    func methodLinesAreOneCellEach() throws {
        let csv = QueryMethodAppendix.make(
            recordedSearches: Self.searches(), corpusNames: [Self.grainCorpus: "Grain diplomacy"],
            projectName: "Grain, \"wheat\" and the Cold War",
            researchQuestion: "How did shipments shape policy, 1948–1955?\nAnd whose?",
            generatedAt: Self.date("2026-10-25T14:30:00Z"), corpusCoverage: Self.coverage()).csv(for: Self.host)
        let records = try StrictCSV.records(csv)
        let header = try #require(records.firstIndex { $0.first == "executed_at" })
        let method = records.prefix(header)
        #expect(method.allSatisfy { $0 == ["#"] || ($0.count == 2 && $0[0] == "#") },
                "split: \(method.first { $0.count > 2 || $0[0] != "#" } ?? [])")
        for line in ["Method appendix: the search log", "Project: Grain, \"wheat\" and the Cold War",
                     "Research question: How did shipments shape policy, 1948–1955? And whose?",
                     "Grain diplomacy: Saved 1,200 of 40,000 matches"] {
            #expect(method.contains(["#", line]), "\(line)")
        }
        #expect(records.dropFirst(header).allSatisfy { $0.count == 12 })
        // A script that skips the marked lines gets the table alone.
        let kept = csv.split(separator: "\n").filter { !$0.hasPrefix("#") }
        #expect(kept.first?.hasPrefix("executed_at,query,") == true && kept.count == records.count - header)
    }

    @Test("The plain-text lines a collection export prints are the fixture's")
    func plainTextLinesAreTheFixtures() {
        let lines = Self.appendix().plainTextLines(for: Self.host)
        #expect(lines == Self.plainTextLines, """
            first difference: \(Self.firstDifference(lines.joined(separator: "\n"),
                                                     Self.plainTextLines.joined(separator: "\n")))
            """)
    }

    @Test("The trail is read as the appendix states it: oldest first, undated last, each count by its kind")
    func theTrailIsReadByItsRules() {
        let appendix = Self.appendix()
        #expect(appendix.rows.map(\.queryText) == [
            "Berlin airlift", "wheat | embargo", "\"offset agreement\"", "how did the embassy respond to the embargo",
            "a question nobody asked", "why did the price of wheat rise", "Bevin", "Kennan",
        ])
        #expect(appendix.rows.map(\.count.basisToken)
                == ["exact", "floor", "exact", "exact", "exact", "exact", "complete", "unrecorded"])
        #expect(appendix.floorRowCount == 1 && appendix.unrecordedRowCount == 1)
        #expect(appendix.zeroResultRowCount == 2 && appendix.keywordZeroResultRowCount == 1)
        #expect(appendix.semanticRowCount == 3)
        #expect(appendix.applicableCoverage.map(\.corpusName) == ["Grain diplomacy"])
        #expect(appendix.corpusCoverage.map(\.corpusName) == ["Grain diplomacy", "Unsearched corpus"])
    }

    @Test("Scoped to a project, the appendix keeps that project's rows and the corpora they searched")
    func scopedToAProject() {
        let scoped = Self.appendix().scoped(toProject: Self.projectTwo)
        #expect(scoped.rows.map(\.queryText) == ["Bevin"])
        #expect(scoped.corpusCoverage.isEmpty && scoped.coverageLines(locale: Locale(identifier: "en_US")).isEmpty)
        #expect(Self.appendix().scoped(toProject: nil).rows.isEmpty)
    }

    @Test("A host's locale and time zone are the ones its dates and numbers are written in")
    func aHostsLocaleIsTheFiles() {
        let german = QueryMethodAppendix.Host(
            appVersion: nil, locale: Locale(identifier: "de_DE"), calendar: Calendar(identifier: .gregorian),
            timeZone: TimeZone(identifier: "Europe/Berlin")!)
        let markdown = Self.appendix().markdown(for: german)
        #expect(markdown.contains("**Generated:** FRUS Explorer, "), "no version, the name alone")
        #expect(markdown.contains("| at least 7.500 | 553 |"), "a German grouping")
        #expect(markdown.contains("Saved 1.200 of 40.000 matches"), "Foundation's %lld, grouped in German")
        #expect(markdown.contains("11:15") && !markdown.contains("9:15"), "the time in Berlin")
    }
}
