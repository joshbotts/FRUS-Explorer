// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import Foundation
import Testing
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif
// The package builds FTS5Store as a module of its own; Xcode compiles it into the app. The Query Inspector's proof
// builds its terms as the parser hands them over.
#if canImport(FTS5Store)
@testable import FTS5Store
#endif

#if canImport(Darwin)

// MARK: - ScreenProofTests

/// The screens' proofs (row Copy-6m): the text a reader reads on the app's main paths, Search, the reader, Collections
/// and the first run, written as the kit builds it from a screen's values, under a fixed host, to
/// `Docs/EditableContent/Proofs/Screens/`.
///
/// Row Copy-6m moved these paths' sentences built from counts, states or conditions out of their views into FRUSCoreKit
/// (the owner's decision on #2196, answer 352), so that a proof can call the functions a view calls. A test per proof
/// builds that file's states, calls the kit as the screen does with what it passes, and compares the text with the
/// committed proof (`ScreenProof.check`). What a view draws itself, its titles, buttons and menus, is not here, and
/// neither is a sentence the row left in an app file; the row's hand-over lists those.
///
/// What a test cannot read from a bundled file it takes as given, and its proof's head says so: the device's counts,
/// and the reader's words and choices.
///
/// Version history:
///   1.0 — 2026-12-09 (row Copy-6m): initial implementation
///   1.1 — L122: section 10 builds each sentence under the zero-result heading from a counted decomposition, as the
///         view now does, quotes a one-term search's own sentence and a two-term search with one empty term, and says
///         that nothing shows between the heading and the last line before the count
///   1.2 — L129: section 10 shows the sentence for a search of exclusions alone as the refusal now shows it (#2226), and
///         the last line for a search narrowed to volumes, to a working corpus, and two ways at once, each from the scope
///         its parameters give, as the screen builds it (#2223)
///   1.3 — L130: section 2 shows Collocates' note without the definition of *unpriced*, and the definition as the row of
///         its own the list now draws above the first word marked so (#2218)
///   1.4 — L139 (#2229): section 3 shows the undated line and the two coverage lines over one match, and section 5
///         the Mac's tooltip when the checklist leaves one row of a search cut at its ceiling; `notProofed` gives the
///         reason for the three singulars the screens never draw
///   1.5 — 2026-12-21 (row L169, the owner's answer 728): section 5 no longer shows the Mac's tooltip over one row,
///         since it gives what the app loaded, and `notProofed` says why; section 6's note under Facets takes no count
///   1.6 — 2026-12-22 (row L169, the owner's answer 800): section 9 shows the line under a dimmed Save this search in the
///         iPhone's and iPad's menu, which has a string of its own now, and says that the help is the Mac's
///   1.7 — L173 (the owner's answer 747): the reader's sections 1 and 2 show the sentences for a volume the app's
///         catalogue doesn't list, where section 1 sent the reader to Browse for one
///   1.8 — 2026-12-22 (row L174, the owner's answers 787 and 811): section 10 ends with a saved search that filters by a tag
///         deleted since, its chip, its sentence and its button
///   1.9 — 2026-12-28 (row L185): section 2 no longer shows Collocates' note over a phrase and over a proximity search,
///         which say nothing of their own now, and shows a row's numbers as VoiceOver reads them (#2372)
///   1.10 — 2026-12-31 (row L195, the owner's answer 1042): section 10 shows the last line of a saved search that opened inside the
///         documents it was saved with, for many and for one
@Suite("Screen proofs: the main paths' text under a fixed host")
struct ScreenProofTests {

    // Each proof reads the strings of the files its text is built from, and no others, as an export's proof does.

    /// The kit's files whose sentences Search shows, each moved there or made there by row Copy-6m.
    static let searchFiles = ["FRUSCoreKit/Search/SearchScreenCopy.swift", "FRUSCoreKit/Search/ResultSetScope.swift",
                              "FRUSCoreKit/Search/ChecklistCopy.swift", "FRUSCoreKit/Search/CollocationCaveatCopy.swift",
                              "FRUSCoreKit/Search/ResultSelectionCopy.swift", "FRUSCoreKit/Search/SearchLayerCopy.swift"]
    /// The kit's files whose strings Search's sentences carry: the counts, a Meaning search's words, a working corpus's
    /// record and the method appendix's phrases for what narrowed a search.
    static let searchCarriedFiles = ["FRUSCoreKit/Models/CountCopy.swift", "FRUSCoreKit/Search/SemanticSearchCopy.swift",
                                     "FRUSCoreKit/Models/WorkingCorpusResolver.swift",
                                     "FRUSCoreKit/Search/SearchScopeSignature.swift"]
    /// The reader's files.
    /// The files whose strings the reader's proof shows beside its own: the counts' nouns, and the errors of the
    /// cross-reference store and of the people's (row L176), whose other strings are no sentence of the reader's.
    static let readerCarriedFiles = ["FRUSCoreKit/Models/CountCopy.swift", "FRUSCoreKit/CrossReference/CrossReferenceStore.swift",
                                     "FRUSCoreKit/Models/PersonMentionStore.swift"]
    static let readerFiles = ["FRUSCoreKit/DocumentView/ReaderCopy.swift",
                              "FRUSCoreKit/DocumentView/UserTagPickerCopy.swift"]
    /// Collections' files.
    static let collectionFiles = ["FRUSCoreKit/Collections/CollectionScreenCopy.swift",
                                  "FRUSCoreKit/Collections/CollectionPickerCopy.swift",
                                  "FRUSCoreKit/Collections/CollectionExportSentence.swift"]
    /// The first run's file.
    static let firstRunFiles = ["FRUSCoreKit/Onboarding/OnboardingCopy.swift"]

    /// Where an export's sentence joins its parts: its lead and its list, the list's items, and its end. Each part is a
    /// string of its own, and most are too short to be found inside a longer text, so the proof names them as parts.
    static let sentenceJoins = [", with ", ": ", ", and ", " and ", ", ", "."]

    /// The locale every count is grouped in.
    private static var locale: Locale { ScreenProof.locale }

    // MARK: Search

    @Test("Search: the results' count, the empty and zero states, the inspector, Facets, the checklist, a capture, a layer")
    func search() {
        ScreenProof.check(Self.searchProof(), file: "search.md")
    }

    /// Search's proof.
    static func searchProof() -> String {
        var document = ScreenProofDocument(
            title: "Search",
            intro: [
                "What a reader reads on the Search screens: the results' count, the notice over an empty library, a search that finds nothing, the Query Inspector, Facets, Checklist Mode, saving results as a working corpus, searching within results, and what VoiceOver says when a search finishes.",
                "iPhone and iPad head their results with one line (`ResultSetScope.headerDescription`), and the Mac with a count line of its own (`MacResultCountCopy.countLine`), with the rows on its page. Each is printed under its platform's name. On each, a search lists up to 15,000 results, and the app counts the whole match. The Mac shows 20 results to a page, its default.",
                "Taken as given: a device that has indexed 553 volumes, the counts its searches find, and the reader's words and choices below.",
            ],
            strings: ScreenProofStrings.strings(in: searchFiles + searchCarriedFiles))
        searchEmptyAndComplete(&document)
        searchFacetsAndInspector(&document)
        searchCappedChecklistAndCorpus(&document)
        searchMeaningAndLayers(&document)
        searchNothingSelectionAndVoiceOver(&document)
        return document.text
    }

    /// A keyword search's scope on iPhone and iPad: up to 15,000 fetched, 25 to a page, with the whole match's count,
    /// which is what was fetched unless `total` says otherwise; `counted` false where the count did not come back.
    private static func phone(loaded: Int, shown: Int? = nil, total: Int? = nil, counted: Bool = true,
                              truncation: CorpusCaptureTruncation? = nil,
                              route: ExecutedSearchRoute = .keywords, fetchLimit: Int = 15_000) -> ResultSetScope {
        let shown = shown ?? loaded
        return ResultSetScope(loaded: loaded, shown: shown, fetchLimit: fetchLimit,
                              totalMatchCount: counted && route == .keywords ? total ?? loaded : nil,
                              documentsOnPage: min(shown, 25), pageCount: max(1, (shown + 24) / 25),
                              appliedCorpusTruncation: truncation, route: route, locale: locale)
    }

    /// A keyword search's scope on the Mac: up to 15,000 fetched, 20 to a page, with the whole match's count.
    private static func mac(loaded: Int, shown: Int? = nil, total: Int?,
                            truncation: CorpusCaptureTruncation? = nil, route: ExecutedSearchRoute = .keywords,
                            fetchLimit: Int = 15_000) -> ResultSetScope {
        let shown = shown ?? loaded
        return ResultSetScope(loaded: loaded, shown: shown, fetchLimit: fetchLimit, totalMatchCount: total,
                              documentsOnPage: min(shown, 20), pageCount: max(1, (shown + 19) / 20),
                              appliedCorpusTruncation: truncation, route: route, locale: locale)
    }

    /// The Mac's count line over `scope`, for the page from `first`, 20 to a page.
    private static func macLine(_ scope: ResultSetScope, loaded: Int, total: Int?, first: Int = 1) -> String {
        MacResultCountCopy.countLine(scope: scope, loaded: loaded, total: total, firstShown: first,
                                     lastShown: min(first + 19, loaded), pageSize: 20, locale: locale)
    }

    /// The sentence under the zero-result heading once each term of `keywords` has been counted on its own, as `counts`
    /// gives them in order (L122): every case section 10 quotes has one, so an empty quote there is a case that lost it.
    private static func zeroResultSentence(_ keywords: String?, counts: [Int?]) -> String {
        let parameters = SearchParameters(keywords: keywords)
        let terms = zip(SearchService.parsedQuery(for: parameters).operands, counts).map {
            ZeroResultDecomposition.Term(operand: $0, count: $1)
        }
        return ZeroResultCopy.explanation(for: ZeroResultDecomposition(parameters: parameters, terms: terms),
                                          locale: locale) ?? ""
    }

    /// Sections 1 and 2: an empty library, and a keyword search that finds every match.
    private static func searchEmptyAndComplete(_ document: inout ScreenProofDocument) {
        document.section("1. Before any volume is on the device", [
            "The reader searches on a device that holds no volume, and then on one whose first volumes are downloading. The Subseries list, filtered to downloaded volumes, shows the same notice with a sentence of its own.",
        ])
        let reasons: [(EmptyLibraryCopy.Reason, String)] = [(.noVolumes, "no volume"), (.preparing, "volumes on their way")]
        for (reason, state) in reasons {
            document.shows({ EmptyLibraryCopy.title(for: reason, platform: $0) }, "the notice's headline, \(state)")
            document.shows({ EmptyLibraryCopy.detail(for: reason, in: .search, platform: $0) },
                           "the sentence under it in Search, \(state)")
            document.shows({ EmptyLibraryCopy.detail(for: reason, in: .browse, platform: $0) },
                           "the sentence under it in the Subseries list, \(state)")
        }

        document.section("2. A keyword search that finds every match", [
            "“Berlin” finds 412 documents, and every one is fetched. Then “Checkpoint Charlie” finds 18, and a narrower search finds one.",
        ])
        let berlin = phone(loaded: 412)
        let berlinMac = mac(loaded: 412, total: 412)
        document.shows(berlin.headerDescription, "the results' header, on iPhone and iPad")
        document.shows(macLine(berlinMac, loaded: 412, total: 412), "the count line, on the Mac")
        document.shows(macLine(berlinMac, loaded: 412, total: 412, first: 401), "the count line on the last page, on the Mac")
        for count in [18, 1] {
            document.shows(phone(loaded: count).headerDescription, "the results' header, on iPhone and iPad")
            document.shows(macLine(mac(loaded: count, total: count), loaded: count, total: count),
                           "the count line, on the Mac")
        }
        document.shows(berlin.concordanceCountDescription(occurrences: 1_268),
                       "the concordance's count, with the results on more than one page")
        document.shows(phone(loaded: 18).concordanceCountDescription(occurrences: 57),
                       "the concordance's count, with the results on one page")
        document.shows(berlin.collocationNote(occurrences: 1_268, documents: 409),
                       "the note under Collocates: what was measured, and how much of it was seen",
                       separators: Self.collocationNoteParts)
        document.shows([berlin.collocationNote(occurrences: 1, documents: 1),
                        CollocationCaveatCopy.bounded(offered: 300, inScope: 412, locale: locale)]
                        .joined(separator: " "),
                       "the note under Collocates, after a scan stopped short, with one occurrence seen",
                       separators: Self.collocationNoteParts)
        document.shows([berlin.collocationNote(occurrences: 1_268, documents: 409),
                        CollocationCaveatCopy.omitted(52, locale: locale)].joined(separator: " "),
                       "the note under Collocates, where one document held more occurrences than the scan reads in one",
                       separators: Self.collocationNoteParts)
        document.shows(CollocationCaveatCopy.score, "the note's last sentence, while the list ranks by Evidence")
        // A row of its own since #2218 (the owner's answer 618), not the note's first sentence.
        document.shows(CollocationCaveatCopy.unpriced(cutoff: 110, locale: locale),
                       "the row just above the first word Collocates marks unpriced, in the order shown, where the series' counts leave out rare words")
        document.shows(CollocationCaveatCopy.omitted(1, locale: locale), "the note's sentence on one long document, for one occurrence")
        document.shows(CollocationCaveatCopy.rowCounts(fold: "3.4", nearby: 12, seriesWide: 3_438, locale: locale),
                       "a Collocates row's numbers")
        document.shows(CollocationCaveatCopy.rowCountsUnpriced(fold: "8.0", nearby: 6, cutoff: 110, locale: locale),
                       "a Collocates row's numbers, for a word with no series-wide count")
        document.shows(CollocationCaveatCopy.spokenRow(
            score: "12.4", counts: CollocationCaveatCopy.rowCounts(fold: "3.4", nearby: 12, seriesWide: 3_438, locale: locale)),
                       "a Collocates row's numbers as VoiceOver reads them, while the list ranks by Evidence")
        document.shows(SearchScopeCopy.volumeScope(
            volumeCount: 1, title: "Foreign Relations of the United States, 1961–1963, Volume XIV, Berlin Crisis, 1961–1962"),
                       "the chip over the results, scoped to one volume, on iPhone and iPad")
        document.shows(SearchScopeCopy.volumeScope(volumeCount: 3, title: ""),
                       "the chip over the results, scoped to three volumes, on iPhone and iPad")
        document.note("Saved as a working corpus, the search warns of nothing: it holds every match. The corpus keeps a record of where its documents came from:")
        document.shows(berlin.captureProvenanceDescription, "a working corpus's record of its source")
        let narrowings: [SearchParameters] = [
            SearchParameters(keywords: "Berlin", yearKeys: ["1961"], volumeIds: ["frus1961-63v14"]),
            SearchParameters(keywords: "Berlin", volumeIds: (1...12).map { "frus1961-63v\($0)" }),
            SearchParameters(keywords: "Berlin", documentIds: (1...312).map { "frus1961-63v14/d\($0)" }),
            SearchParameters(keywords: "Berlin", documentIds: ["frus1961-63v14/d1"]),
        ]
        for parameters in narrowings {
            let narrowing = ResultSetScope.narrowing(ofRowsSignedBy: SearchScopeSignature.signature(for: parameters),
                                                     route: .keywords, askedOf: nil, resources: .none, locale: locale)
            let scope = ResultSetScope(loaded: 96, shown: 96, fetchLimit: 15_000, totalMatchCount: 96,
                                       documentsOnPage: 25, pageCount: 4, narrowing: narrowing, locale: locale)
            document.shows(scope.captureProvenanceDescription,
                           "the record, for a search narrowed beyond its words", separators: ["; ", " (", ")"])
        }
        let meaning = ResultSetScope.narrowing(
            ofRowsSignedBy: SearchScopeSignature.signature(for: SearchParameters(yearKeys: ["1961"])),
            route: .meaning, askedOf: 100, resources: .none, locale: locale)
        document.shows(ResultSetScope(loaded: 7, shown: 7, fetchLimit: 100, totalMatchCount: nil, documentsOnPage: 7,
                                      pageCount: 1, route: .meaning, narrowing: meaning, locale: locale)
                        .captureProvenanceDescription,
                       "the record, for a Meaning search with a filter", separators: ["; ", " (", ")"])
    }

    /// Sections 3 and 4: Facets and the Query Inspector.
    private static func searchFacetsAndInspector(_ document: inout ScreenProofDocument) {
        document.section("3. Facets, over the same search", [
            "The Facets panel describes the 412 documents “Berlin” finds. Its section names and controls are the view's own.",
        ])
        document.shows(FacetPanelCopy.preambleHeadline(matchCount: 412, isMeaningSearch: false, layerRoute: nil,
                                                       locale: locale), "the panel's first line")
        document.shows(FacetPanelCopy.preambleDetail(isMeaningSearch: false, layerRoute: nil), "the panel's second line")
        document.shows(FacetPanelCopy.preambleHeadline(matchCount: 1, isMeaningSearch: false, layerRoute: nil,
                                                       locale: locale), "the first line, over one match")
        document.shows(FacetPanelCopy.preambleHeadline(matchCount: nil, isMeaningSearch: false, layerRoute: nil,
                                                       locale: locale),
                       "the first line, when the whole match could not be counted")
        document.shows(FacetPanelCopy.stagedSummary(section: .years, selection: FacetSelection(included: ["1961", "1962"]),
                                                    locale: locale),
                       "a staged choice, under Years", separators: [": ", " · "])
        document.shows(FacetPanelCopy.stagedSummary(section: .volumes, selection: FacetSelection(
            included: ["frus1961-63v14"], excluded: ["frus1961-63v15"]), locale: locale),
                       "a staged choice, under Volumes", separators: [": ", " · "])
        document.shows(FacetPanelCopy.undated(7, locale: locale), "under Years")
        document.shows(FacetPanelCopy.undated(1, locale: locale), "under Years, when one match has no date")
        document.shows(FacetPanelCopy.concentration(0.62), "under Volumes, when three volumes hold most of the match")
        // *Covert action*, *Skybolt*, *Euromissiles* and "editorial methodology", as the full index counts them.
        let documentsRow = FacetBucket(key: "0", label: "Documents", count: 1_868)
        let notesRow = FacetBucket(key: "1", label: "Editorial notes", count: 57)
        let inNoRow: [(count: Int, rows: [FacetBucket], where: String)] = [
            (106, [documentsRow, notesRow], "under Document type, when some matches are the editors' own front matter"),
            (1, [documentsRow], "under Document type, when one match is"),
            (12, [notesRow], "under Document type, with no Documents row to choose"),
            (1, [notesRow], "under Document type, with no Documents row and one such match"),
            (208, [], "under Document type, when every match is"),
            (1, [], "under Document type, when the only match is"),
        ]
        for (count, types, place) in inNoRow {
            let facets = ResultSetFacets(matchCount: count + types.reduce(0) { $0 + $1.count }, years: [], undatedCount: 0,
                                         volumes: [], people: [], documentTypes: types, editorsFrontMatterCount: count,
                                         provenance: [], provenanceCoverage: ProvenanceCoverage(parsed: 0, withRecordGroup: 0,
                                                                                                matchCount: count),
                                         subjects: [], subjectCoverage: 0, subjectsPrepared: true, bounds: [:])
            guard let line = FacetPanelCopy.editorsFrontMatter(facets, locale: locale) else {
                Issue.record("no line \(place)")
                continue
            }
            document.shows(line, place)
        }
        let rows = (1...25).map { FacetBucket(key: "row\($0)", label: "Row \($0)", count: 1) }
        document.shows(FacetPanelCopy.pageRange(FacetPage(rows: rows, matchingCount: 96, totalCount: 96, pageIndex: 0,
                                                          pageCount: 4, firstRowNumber: 1), locale: locale),
                       "a section's page")
        document.shows(FacetPanelCopy.pageRange(FacetPage(rows: Array(rows.prefix(12)), matchingCount: 12,
                                                          totalCount: 96, pageIndex: 0, pageCount: 1,
                                                          firstRowNumber: 1), locale: locale),
                       "a section's page, with its filter field set")
        document.shows(FacetPanelCopy.filterMatchesNothing(totalCount: 1_240, locale: locale),
                       "a section whose filter field matches no row")
        document.shows(FacetPanelCopy.stoppedAt(FacetBound(shown: 500, total: 1_204), locale: locale),
                       "a section cut at the fetch's ceiling")
        let coverage = ProvenanceCoverage(parsed: 380, withRecordGroup: 301, matchCount: 412)
        for prepared in [true, false] {
            let facets = ResultSetFacets(matchCount: 412, years: [], undatedCount: 7, volumes: [], people: [],
                                         documentTypes: [], editorsFrontMatterCount: 0, provenance: [],
                                         provenanceCoverage: coverage, subjects: [],
                                         subjectCoverage: 371, subjectsPrepared: prepared, bounds: [:])
            document.shows(FacetPanelCopy.subjectsCoverage(facets, locale: locale),
                           prepared ? "under Subjects" : "under Subjects, while subjects are still being prepared")
        }
        let single = ProvenanceCoverage(parsed: 1, withRecordGroup: 1, matchCount: 1)
        let oneMatch = ResultSetFacets(matchCount: 1, years: [], undatedCount: 0, volumes: [], people: [],
                                       documentTypes: [], editorsFrontMatterCount: 0, provenance: [],
                                       provenanceCoverage: single, subjects: [],
                                       subjectCoverage: 1, subjectsPrepared: true, bounds: [:])
        document.shows(FacetPanelCopy.subjectsCoverage(oneMatch, locale: locale), "under Subjects, over one match")
        document.shows(FacetPanelCopy.provenanceCoverage(coverage, locale: locale), "under Provenance")
        document.shows(FacetPanelCopy.provenanceCoverage(single, locale: locale),
                       "under Provenance, over one match whose source note names a record group")
        document.shows(FacetPanelCopy.provenanceDescriptiveOnly, "under Provenance, the second line")
        let narrowed = mac(loaded: 96, total: 96)
        document.shows(macLine(narrowed, loaded: 96, total: 96),
                       "the count line after Facets narrowed the search to 1961, on the Mac")
        document.shows(MacResultCountCopy.narrowedFrom(412, locale: locale),
                       "beside it, while Facets is open, on the Mac")

        document.section("4. The Query Inspector", [
            "The reader types `Berlin negotiations -Khrushchev \"Checkpoint Charlie\"` and opens the inspector. Its tags (MATCH, EXCLUDED, EXACT, ADVANCED, NOT APPLIED) and its buttons are the view's own.",
        ])
        let berlin = InspectedOperand(
            operand: ParsedOperand(text: "Berlin", rendered: "\"berlin\"", kind: .word, isNegated: false, isExact: false),
            stem: "berlin", scopedCount: 412, corpusDocumentFrequency: 6_812, corpusOccurrences: 15_330)
        let negotiations = InspectedOperand(
            operand: ParsedOperand(text: "negotiations", rendered: "\"negotiations\"", kind: .word, isNegated: false,
                                   isExact: false),
            stem: "negoti", scopedCount: 96, corpusDocumentFrequency: 4_388, corpusOccurrences: 5_102)
        let khrushchev = InspectedOperand(
            operand: ParsedOperand(text: "Khrushchev", rendered: "\"khrushchev\"", kind: .word, isNegated: true,
                                   isExact: false),
            stem: "khrushchev", scopedCount: nil, corpusDocumentFrequency: nil, corpusOccurrences: nil)
        let phrase = InspectedOperand(
            operand: ParsedOperand(text: "Checkpoint Charlie", rendered: "\"checkpoint charlie\"", kind: .phrase,
                                   isNegated: false, isExact: false),
            stem: nil, scopedCount: nil, corpusDocumentFrequency: nil, corpusOccurrences: nil)
        document.shows(QueryInspectorCopy.countLine(for: berlin, locale: locale),
                       "a term's counts, when it is many times in each document")
        document.shows(QueryInspectorCopy.countLine(for: negotiations, locale: locale), "a term's counts")
        document.shows(QueryInspectorCopy.stemWarning(term: "negotiations", stem: "negoti"), "under a term searched by its root")
        document.shows(QueryInspectorCopy.countLine(for: khrushchev, locale: locale), "an excluded term")
        document.shows(QueryInspectorCopy.countLine(for: phrase, locale: locale), "a term with no corpus count")
        document.shows(QueryInspectorCopy.denominator(indexedVolumeCount: 553, locale: locale), "the line under the terms")
        document.shows(QueryInspectorCopy.notAppliedDetail, "a term the expression leaves out")
        document.shows(QueryInspectorCopy.approximateCaption, "under the expression, when part of the query only excludes")
        document.shows(QueryInspectorCopy.expressionsDiffer,
                       "under the expression, when documents and the reader's own text are searched differently")
        document.shows(QueryInspectorCopy.filterOnly, "in place of the expression, for a query of filters alone")
        document.shows(QueryInspectorCopy.refusedNear("NEAR(Berlin -wall, 5)"),
                       "in place of the expression, for a NEAR that holds what it cannot")
        document.shows(QueryInspectorCopy.refused, "in place of the expression, for any other query that cannot run")
    }

    /// Sections 5 to 7: a search cut at its ceiling, Checklist Mode, and a search inside a capped capture.
    private static func searchCappedChecklistAndCorpus(_ document: inout ScreenProofDocument) {
        document.section("5. A keyword search cut at its ceiling", [
            "“Soviet” matches 195,519 documents. The app lists the highest-scoring 15,000 and counts every match, or, when that count does not come back, cannot. A search that finds 15,000 documents is listed whole.",
        ])
        let limit = 15_000
        let soviet = phone(loaded: limit, total: 195_519)
        let uncountedPhone = phone(loaded: limit, counted: false)
        let sovietMac = mac(loaded: limit, total: 195_519)
        let uncounted = mac(loaded: limit, total: nil)
        document.shows(soviet.headerDescription, "the results' header, on iPhone and iPad")
        document.shows(soviet.overCapGuidance ?? "", "the advice under it, on iPhone and iPad")
        document.shows(uncountedPhone.headerDescription,
                       "the results' header when the whole match could not be counted, on iPhone and iPad")
        document.shows(phone(loaded: limit).headerDescription, "the results' header over 15,000 documents found, on iPhone and iPad")
        document.shows(macLine(sovietMac, loaded: limit, total: 195_519), "the count line, on the Mac")
        document.shows(macLine(sovietMac, loaded: limit, total: 195_519, first: limit - 19),
                       "the count line on the last page, on the Mac")
        document.shows(MacResultCountCopy.capTooltip(loaded: limit, total: 195_519, locale: locale),
                       "the tooltip of the mark beside it, on the Mac")
        document.shows(macLine(uncounted, loaded: limit, total: nil),
                       "the count line when the whole match could not be counted, on the Mac")
        document.shows(MacResultCountCopy.capTooltip(loaded: limit, total: nil, locale: locale),
                       "the tooltip of the mark beside it, on the Mac")
        document.shows(macLine(mac(loaded: limit, total: limit), loaded: limit, total: limit),
                       "the count line over 15,000 documents found, on the Mac")
        document.shows(macLine(mac(loaded: 12, total: nil), loaded: 12, total: nil),
                       "the count line of a short list whose count did not come back, on the Mac")
        document.note("The Mac also draws a banner under the count line of a search cut at its ceiling. Its sentences are still the window's own (`SearchSheet.overCapAdvisory`).")
        document.shows(soviet.timelineBiasCaption ?? "", "under the timeline")
        document.shows(soviet.collocationNote(occurrences: 4_861, documents: 1_000),
                       "the note under Collocates, its first sentences", separators: Self.collocationNoteParts)
        document.shows(soviet.captureTruncationWarning ?? "", "the warning as it is saved as a working corpus")
        document.shows(soviet.captureProvenanceDescription, "the working corpus's record")
        document.shows(uncountedPhone.captureTruncationWarning ?? "", "the warning when the whole match could not be counted")
        document.shows(uncountedPhone.captureProvenanceDescription, "the record when the whole match could not be counted")

        document.section("6. Checklist Mode", [
            "Checklist Mode is on, and the reader has marked 32 of the 412 results for “Berlin” reviewed, which it hides, and 3 of the 18 for “Checkpoint Charlie”. Its strip's buttons:",
        ])
        document.labels([("the strip's button", ChecklistCopy.markPage), ("its help", ChecklistCopy.markPageHelp),
                         ("the strip's other button", ChecklistCopy.undo), ("its help", ChecklistCopy.undoHelp)])
        let checked = phone(loaded: 412, shown: 380)
        document.shows(checked.headerDescription, "the results' header, on iPhone and iPad")
        document.shows(macLine(mac(loaded: 412, shown: 380, total: 412), loaded: 380, total: 412),
                       "the count line, on the Mac")
        document.shows(macLine(mac(loaded: 18, shown: 15, total: 18), loaded: 15, total: 18),
                       "the count line, on the Mac, over the 18 results for “Checkpoint Charlie”, 3 of them marked reviewed")
        document.shows(phone(loaded: limit, shown: limit - 32, total: 195_519).headerDescription,
                       "the results' header over a search cut at its ceiling, on iPhone and iPad")
        document.shows(ChecklistCopy.hidden(32, locale: locale), "the strip's count")
        document.shows(ChecklistCopy.nothingHidden, "the strip's count, before any result is marked")
        for count in [20, 1] {
            document.shows(ChecklistCopy.markedAnnouncement(count, locale: locale),
                           "what VoiceOver says when a page is marked reviewed")
            document.shows(ChecklistCopy.undoneAnnouncement(count, locale: locale),
                           "what VoiceOver says when the mark is undone")
        }
        document.shows(FacetPanelCopy.checklistNote, "under Facets' first two lines")
        for shown in [380, 411] {
            let scope = phone(loaded: 412, shown: shown)
            document.shows(scope.collocationNote(occurrences: 1_268, documents: 409),
                           "the note under Collocates, its first sentences", separators: Self.collocationNoteParts)
            document.shows(scope.captureChecklistWarning ?? "", "the warning as it is saved as a working corpus")
            document.shows(scope.captureProvenanceDescription, "the working corpus's record", separators: ["; "])
        }

        document.section("7. A search inside a working corpus that was itself cut", [
            "The search runs inside a working corpus saved from the search for “Soviet”, which was cut at its ceiling. The corpus records the 195,519 matches it was cut from, or, where the app could not count them, only that it was cut. Inside it, “Berlin” finds 267 of the corpus's documents, and a narrower search finds 18.",
        ])
        let cut = CorpusCaptureTruncation.truncated(total: 195_519)
        let partial = CorpusCaptureTruncation.truncated(total: nil)
        document.shows(phone(loaded: 267, truncation: cut).headerDescription,
                       "the results' header in the corpus, on iPhone and iPad")
        document.shows(macLine(mac(loaded: 267, total: 267, truncation: cut), loaded: 267, total: 267),
                       "the count line in the corpus, on the Mac")
        document.shows(macLine(mac(loaded: 18, total: 18, truncation: cut), loaded: 18, total: 18),
                       "the count line over one page, on the Mac")
        document.shows(phone(loaded: 267, truncation: partial).headerDescription,
                       "the results' header in a corpus whose match was not counted, on iPhone and iPad")
        document.shows(macLine(mac(loaded: 267, total: 267, truncation: partial), loaded: 267, total: 267),
                       "the count line in a corpus whose match was not counted, on the Mac")
        document.note("The notes under the timeline and Collocates are those of a search cut at its ceiling (section 5).")
    }

    /// Sections 8 and 9: a Meaning search, and searching within results.
    private static func searchMeaningAndLayers(_ document: inout ScreenProofDocument) {
        let question = "How did the United States respond to the Berlin Wall?"
        document.section("8. A Meaning search", [
            "A Meaning search for “\(question)” lists its 100 closest matches; a narrower one lists one.",
        ])
        let meaning = phone(loaded: 100, route: .meaning, fetchLimit: 100)
        document.shows(meaning.headerDescription, "the results' header, on iPhone and iPad")
        document.shows(macLine(mac(loaded: 100, total: nil, route: .meaning, fetchLimit: 100), loaded: 100, total: nil),
                       "the count line, on the Mac")
        document.shows(macLine(mac(loaded: 12, total: nil, route: .meaning, fetchLimit: 100), loaded: 12, total: nil),
                       "the count line of a list on one page, on the Mac")
        let one = phone(loaded: 1, route: .meaning, fetchLimit: 100)
        document.shows(one.headerDescription, "the results' header of a list of one")
        for count in [100, 1, nil] as [Int?] {
            document.shows(FacetPanelCopy.preambleHeadline(matchCount: count, isMeaningSearch: true, layerRoute: nil,
                                                           locale: locale),
                           count == nil ? "Facets' first line, when the list was not counted" : "Facets' first line")
        }
        document.shows(FacetPanelCopy.preambleDetail(isMeaningSearch: true, layerRoute: nil), "Facets' second line")
        for scope in [meaning, one] {
            document.shows(scope.captureTruncationWarning ?? "", "the warning as it is saved as a working corpus")
            document.shows(scope.captureProvenanceDescription, "the working corpus's record")
        }
        document.shows(SemanticModelOfferCopy.offerText(followsKeywordSearch: true),
                       "the offer after a keyword search that found nothing, while the model is not downloaded")
        document.shows(SemanticModelOfferCopy.offerText(followsKeywordSearch: false),
                       "the offer in place of a Meaning search's results, while the model is not downloaded")

        document.section("9. Searching within results", [
            "The reader holds a list and searches inside it with the other engine: words in a Meaning search's closest matches, or a question over keyword results. On the Mac the count line over a held list is the same line as iPhone and iPad's header.",
        ])
        document.note("**Words in a Meaning search's matches.** “Wall” is found in 7 of the 100 closest matches to “\(question)”; then in one, and in none; then inside a list of one match. The second four have filters chosen since the list was held.")
        let label = "“\(question)”"
        for narrowed in [false, true] {
            for (loaded, base) in [(7, 100), (1, 100), (0, 100), (1, 1), (0, 1)] {
                let scope = ResultSetScope(loaded: loaded, shown: loaded, fetchLimit: 100, totalMatchCount: nil,
                                           documentsOnPage: loaded, pageCount: 1, route: .wordsInMatches(base: base),
                                           layerFiltersNarrowed: narrowed, layerBaseLabel: label, locale: locale)
                document.shows(scope.headerDescription, narrowed ? "the header, under filters chosen since" : "the header")
            }
        }
        let words = ResultSetScope(loaded: 7, shown: 5, fetchLimit: 100, totalMatchCount: nil, documentsOnPage: 5,
                                   pageCount: 1, route: .wordsInMatches(base: 100), layerBaseLabel: label, locale: locale)
        document.shows(words.headerDescription, "the header while Checklist Mode hides two")
        for count in [7, 1, nil] as [Int?] {
            document.shows(FacetPanelCopy.preambleHeadline(matchCount: count, isMeaningSearch: false,
                                                           layerRoute: .wordsInMatches(base: 100), locale: locale),
                           count == nil ? "Facets' first line, when the list was not counted" : "Facets' first line")
        }
        document.shows(FacetPanelCopy.preambleDetail(isMeaningSearch: false, layerRoute: .wordsInMatches(base: 100)),
                       "Facets' second line")
        document.shows(words.timelineBiasCaption ?? "", "under the timeline")
        document.shows(words.collocationNote(occurrences: 23, documents: 7),
                       "the note under Collocates, its first sentences", separators: Self.collocationNoteParts)
        for shown in [7, 1] {
            let scope = ResultSetScope(loaded: shown, shown: shown, fetchLimit: 100, totalMatchCount: nil,
                                       documentsOnPage: shown, pageCount: 1, route: .wordsInMatches(base: 100),
                                       layerBaseLabel: shown == 7 ? label : nil, locale: locale)
            document.shows(scope.captureTruncationWarning ?? "", "the warning as it is saved as a working corpus")
            document.shows(scope.captureProvenanceDescription,
                           shown == 7 ? "the working corpus's record" : "the record, where the question is not known")
        }

        document.note("**A keyword list ranked by a question.** The 412 results for “Berlin” are ranked by “\(question)”: all of them, then under a date order, then with 12 that could not be ranked.")
        let rankings: [(unranked: Int, inRankOrder: Bool, role: String)] = [
            (0, true, "the header"), (0, false, "the header, sorted by date"), (12, true, "the header, with 12 not ranked"),
        ]
        for ranking in rankings {
            let scope = ResultSetScope(loaded: 412, shown: 412, fetchLimit: 15_000, totalMatchCount: 412,
                                       documentsOnPage: 25, pageCount: 17,
                                       route: .rankedByMeaning(unranked: ranking.unranked),
                                       listIsInRankOrder: ranking.inRankOrder, layerBaseLabel: "“Berlin”", locale: locale)
            document.shows(scope.headerDescription, ranking.role)
        }
        for count in [12, 1] {
            document.shows(SearchLayerCopy.unrankedHeader(count, locale: locale),
                           "the line over the rows that could not be ranked")
        }
        for count in [412, 1, nil] as [Int?] {
            document.shows(FacetPanelCopy.preambleHeadline(matchCount: count, isMeaningSearch: false,
                                                           layerRoute: .rankedByMeaning(unranked: 0), locale: locale),
                           count == nil ? "Facets' first line, when the list was not counted" : "Facets' first line")
        }
        for base in ["“Berlin”", nil] as [String?] {
            let scope = ResultSetScope(loaded: 412, shown: 412, fetchLimit: 15_000, totalMatchCount: 412,
                                       documentsOnPage: 25, pageCount: 17, route: .rankedByMeaning(unranked: 0),
                                       layerBaseLabel: base, locale: locale)
            document.shows(scope.captureProvenanceDescription,
                           base == nil ? "the record, where the list's words are not known" : "the working corpus's record")
        }

        document.note("**A whole match ranked by a question.** The search for “Soviet”, cut at its ceiling, is ranked by the question across all 195,519 matches, and the closest 15,000 are listed. Then a search that finds 15,400, of which 1,000 cannot be ranked: the closest 14,400 are listed, and 600 of the others after them. Then filters chosen since leave 42,100 of the matches for “Soviet” to rank; then nothing could be ranked, and the list's own rows stay, without filters and with them. Last, a cut search of 18,204 matches in which only one document could be ranked.")
        let wholeMatches: [(ranking: WholeMatchRanking, loaded: Int, unranked: Int, role: String)] = [
            (WholeMatchRanking(size: 195_519, notRanked: 0, closest: 15_000, isCut: true), 15_000, 0, "the header"),
            (WholeMatchRanking(size: 15_400, notRanked: 1_000, closest: 14_400, isCut: true), 15_000, 600,
             "the header, with 1,000 that could not be ranked"),
            (WholeMatchRanking(size: 42_100, filteredOut: 153_419, notRanked: 0, closest: 15_000, isCut: true), 15_000, 0,
             "the header, under filters chosen since"),
            (WholeMatchRanking(size: 195_519, notRanked: 195_519, closest: 0, isCut: true), 15_000, 0,
             "the header, when nothing could be ranked"),
            (WholeMatchRanking(size: 42_100, filteredOut: 153_419, notRanked: 42_100, closest: 0, isCut: true), 15_000, 0,
             "the header, when nothing that passes the filters could be ranked"),
            (WholeMatchRanking(size: 18_204, notRanked: 18_203, closest: 1, isCut: true), 1, 0,
             "the header, when one document could be ranked"),
        ]
        for whole in wholeMatches {
            let loaded = whole.loaded
            let scope = ResultSetScope(loaded: loaded, shown: loaded, fetchLimit: 15_000, totalMatchCount: whole.ranking.size,
                                       documentsOnPage: 25, pageCount: (loaded + 24) / 25,
                                       route: .rankedByMeaning(unranked: whole.unranked, wholeMatch: whole.ranking),
                                       layerBaseLabel: "“Soviet”", locale: locale)
            document.shows(scope.headerDescription, whole.role)
            document.shows(scope.captureTruncationWarning ?? "", "the warning as it is saved as a working corpus")
            document.shows(scope.captureProvenanceDescription, "the working corpus's record")
        }

        document.note("**The controls.** On the Mac, Search Within Results is a toolbar button, and Swap trades the held list's search for the layer's:")
        document.labels([("the toolbar button, on the Mac", SearchLayerCopy.searchWithinResults),
                         ("Swap's title", SearchLayerCopy.swapTitle), ("Swap's label", SearchLayerCopy.swapLabel),
                         ("the Meaning control's place while a list is held", SearchLayerCopy.closestToAQuestion)])
        let helps: [(direction: SearchLayerDirection?, holding: Bool, cutAt: Int?, role: String)] = [
            (.wordsInMatches, false, nil, "over a Meaning search's matches"),
            (.rankByMeaning, false, nil, "over keyword results"),
            (.rankByMeaning, false, 15_000, "over keyword results cut at their ceiling"),
            (nil, true, nil, "while a list is held"),
            (nil, false, nil, "when no layer can start"),
        ]
        for help in helps {
            document.shows(SearchLayerCopy.searchWithinResultsHelp(help.direction, isHolding: help.holding,
                                                                  cutAt: help.cutAt, locale: locale),
                           "the toolbar button's help, \(help.role)")
        }
        document.shows(SearchLayerCopy.swapHelp(direction: .rankByMeaning, listQuery: "Soviet", layerQuery: question),
                       "Swap's help, over a ranking")
        document.shows(SearchLayerCopy.swapHelp(direction: .wordsInMatches, listQuery: question, layerQuery: "Wall"),
                       "Swap's help, over words in matches")
        document.shows(SearchLayerCopy.heldEngineHelp(engineName: "Keywords"),
                       "the help of the label that takes the engine control's place, on the Mac")
        document.shows(SearchLayerCopy.saveSearchUnavailable, "Save Search's help while a list is held, on the Mac")
        document.shows(SearchLayerCopy.saveSearchUnavailableInMenu,
                       "the line under Save this search in the More menu, while a list is held, on iPhone and iPad")
        document.shows(SearchLayerCopy.leftAnnouncement, "what VoiceOver says when the reader stops searching within results")
    }

    /// Sections 10 to 12: a search that finds nothing, selecting results, and what VoiceOver says.
    private static func searchNothingSelectionAndVoiceOver(_ document: inout ScreenProofDocument) {
        document.section("10. A search that finds nothing", [
            "“Khrushchevism” finds nothing in the device's 553 volumes; then “Khrushchevism Berlin”; then “Khrushchevism Ulbrichtism”; then “Berlin Tonkin”, whose words each find something but never in one document; then “Berlin -wall”, every match of whose first word holds the second; then a search of filters alone. Then “-Berlin”, which excludes a word and searches for none: the app doesn't run it, and shows its sentence under the title Search Error.",
            "Until the app has counted each term on its own, the heading and the last line show alone, with no sentence between them.",
            "Then the last line for a search that something narrowed: “zog”, limited to the 27 volumes of 1961 to 1963; then limited to the working corpus “Berlin, the blockade, etc.”, to a collection, to a saved search, and to the documents that a search was saved with, 282 of them and one; then limited to those 27 volumes and a person. A search of filters alone has no last line.",
        ])
        let none = phone(loaded: 0)
        document.shows(none.headerDescription, "the results' header, on iPhone and iPad")
        document.shows(macLine(mac(loaded: 0, total: 0), loaded: 0, total: 0), "the count line, on the Mac")
        document.shows(ZeroResultCopy.title, "the heading in place of the results")
        document.shows(zeroResultSentence("Khrushchevism", counts: [0]), "the sentence under it, once its term is counted")
        document.shows(zeroResultSentence("Khrushchevism Berlin", counts: [0, 1_874]),
                       "the sentence under it, when one of two terms finds nothing")
        document.shows(zeroResultSentence("Khrushchevism Ulbrichtism", counts: [0, 0]), "the sentence under it, two terms")
        document.shows(zeroResultSentence("Berlin Tonkin", counts: [1_874, 312]),
                       "the sentence under it, when every term finds something")
        document.shows(zeroResultSentence("Berlin -wall", counts: [1_874, nil]),
                       "the sentence under it, when the one term searched for finds something and an exclusion removes all of it")
        document.shows(zeroResultSentence(nil, counts: []), "the sentence under it, for a search of filters alone")
        // L129 (#2226): the refusal of a query of exclusions alone shows the owner's sentence for one, which until then
        // nothing showed.
        document.shows(ZeroResultCopy.exclusionsOnly,
                       "under Search Error, for a search of exclusions alone, which the app doesn't run")
        document.shows(ZeroResultCopy.denominator(indexedVolumeCount: 553, locale: locale),
                       "the last line, for a search of everything indexed")

        // L129 (#2223): the last line names what narrowed the search, from the scope of the parameters that ran.
        let indexed = Set((1...553).map { "volume\($0)" })
        let early1960s = (1...27).map { "volume\($0)" }
        func lastLine(_ kind: ReaderSetRecord.Kind = .workingCorpus, inside set: String? = nil,
                      _ change: (inout SearchParameters) -> Void) -> String {
            var parameters = SearchParameters(keywords: "zog")
            change(&parameters)
            let scope = ZeroResultScope(parameters: parameters, indexedVolumeIds: indexed, set: set.map {
                NamedDocumentSet(record: ReaderSetRecord(kind: kind, id: UUID()), name: $0, documentKeys: ["volume1/d1"])
            })
            return ZeroResultCopy.denominator(for: scope, hasTextTerms: parameters.hasTextTerms,
                                              indexedVolumeCount: indexed.count, locale: locale) ?? ""
        }
        document.shows(lastLine { $0.volumeIds = early1960s }, "the last line, for a search limited to some of the volumes")
        document.shows(lastLine(inside: "Berlin, the blockade, etc.") { $0.documentIds = ["volume1/d1"] },
                       "the last line, for a search limited to a working corpus")
        // Row L194: a chart and a word cloud open Search inside a collection and inside a saved search too.
        document.shows(lastLine(.collection, inside: "The Long Telegram and Its Readers") { $0.documentIds = ["volume1/d1"] },
                       "the last line, for a search inside a collection")
        document.shows(lastLine(.savedSearch, inside: "Berlin blockade") { $0.documentIds = ["volume1/d1"] },
                       "the last line, for a search inside a saved search")
        // Row L195: a saved search opens inside the documents it was saved with, where no working corpus holds just those.
        for count in [282, 1] {
            let documents = (1...count).map { "volume1/d\($0)" }
            let scope = ZeroResultScope(parameters: SearchParameters(keywords: "zog", documentIds: documents),
                                        indexedVolumeIds: indexed, set: .savedWithASearch(documents))
            document.shows(ZeroResultCopy.denominator(for: scope, hasTextTerms: true, indexedVolumeCount: indexed.count,
                                                      locale: locale) ?? "",
                           "the last line, for a saved search inside the documents it was saved with")
        }
        document.shows(lastLine { $0.volumeIds = early1960s; $0.personRollupId = 1 },
                       "the last line, for a search narrowed any other way, or two ways at once")

        // L174 (the owner's answers 787 and 811): a filter by a deleted tag matches nothing, and the screen says that instead.
        document.note("Then a saved search that filters by a tag deleted since: by that tag alone, then by two tags, both of them deleted, then by two of which one is. Its sentence stands under the same heading, in place of the sentences and the last line above, with a button that searches again without what was deleted.")
        for (chosen, deleted) in [(1, 1), (2, 2), (2, 1)] {
            let of = "\(deleted) of \(chosen) deleted"
            document.shows(DeletedTagCopy.filterLabel(chosen: chosen, deleted: deleted, locale: locale) ?? "", "the chip over the results, \(of)")
            document.shows(DeletedTagCopy.emptyResult(deleted: deleted, locale: locale), "the sentence under the heading, \(of)")
            document.shows(DeletedTagCopy.searchWithout(deleted: deleted), "the button under it, \(of)")
        }

        document.section("11. Selecting results", [
            "The reader selects results to act on several at once. The menu's items and buttons:",
        ])
        document.labels([
            ("the toolbar button that starts selecting", ResultSelectionCopy.selectResults),
            ("a row's menu item that starts selecting", ResultSelectionCopy.selectRow),
            ("the Mac's toggle", ResultSelectionCopy.selectToggle),
            ("the button that ends selecting", ResultSelectionCopy.done),
            ("the selection menu", ResultSelectionCopy.selectMenu),
            ("its first item", ResultSelectionCopy.thisPage),
            ("its last item", ResultSelectionCopy.none),
            ("the actions menu", ResultSelectionCopy.actions),
            ("its item", ResultSelectionCopy.markReviewed),
            ("the outcome's button", ResultSelectionCopy.undo),
            ("a row's action", ResultSelectionCopy.open),
        ])
        document.shows(ResultSelectionCopy.selectToggleOnHelp, "the Mac's toggle's help, off")
        document.shows(ResultSelectionCopy.selectToggleOffHelp, "the Mac's toggle's help, on")
        document.shows(ResultSelectionCopy.rowHint, "what VoiceOver says of a row while selecting")
        for count in [12, 1] {
            document.shows(ResultSelectionCopy.selected(count, locale: locale), "the count of the selection")
            document.shows(ResultSelectionCopy.addSelectedToCollection(count, locale: locale), "an action")
            document.shows(ResultSelectionCopy.addTagsToSelected(count, locale: locale), "an action")
        }
        document.shows(ResultSelectionCopy.allShown(412, locale: locale), "the selection menu's middle item")
        document.shows(ResultSelectionCopy.overLimit(1_000, locale: locale),
                       "why the actions are off, over the limit of one action")
        let tag = ["Berlin crisis"]
        let tags = ["Berlin crisis", "Wall"]
        let outcomes: [(text: String, role: String)] = [
            (ResultSelectionCopy.tagged(12, alreadyTagged: 0, tagNames: tag, locale: locale), "after tagging"),
            (ResultSelectionCopy.tagged(9, alreadyTagged: 3, tagNames: tag, locale: locale), "after tagging"),
            (ResultSelectionCopy.tagged(12, alreadyTagged: 0, tagNames: tags, locale: locale), "after tagging with two tags"),
            (ResultSelectionCopy.tagged(9, alreadyTagged: 3, tagNames: tags, locale: locale), "after tagging with two tags"),
            (ResultSelectionCopy.tagged(0, alreadyTagged: 12, tagNames: tag, locale: locale), "after tagging"),
            (ResultSelectionCopy.tagged(0, alreadyTagged: 1, tagNames: tag, locale: locale), "after tagging"),
            (ResultSelectionCopy.tagged(0, alreadyTagged: 12, tagNames: tags, locale: locale), "after tagging with two tags"),
            (ResultSelectionCopy.tagged(0, alreadyTagged: 1, tagNames: tags, locale: locale), "after tagging with two tags"),
            (ResultSelectionCopy.untagged(12, tagNames: tag, locale: locale), "after Undo"),
            (ResultSelectionCopy.untagged(12, tagNames: tags, locale: locale), "after Undo, two tags"),
            (ResultSelectionCopy.added(12, alreadyPresent: 0, to: "Reading list", locale: locale),
             "after adding to a collection"),
            (ResultSelectionCopy.added(9, alreadyPresent: 3, to: "Reading list", locale: locale),
             "after adding to a collection"),
            (ResultSelectionCopy.added(11, alreadyPresent: 1, to: "Reading list", locale: locale),
             "after adding to a collection"),
            (ResultSelectionCopy.added(0, alreadyPresent: 12, to: "Reading list", locale: locale),
             "after adding to a collection"),
            (ResultSelectionCopy.added(0, alreadyPresent: 1, to: "Reading list", locale: locale),
             "after adding to a collection"),
            (ResultSelectionCopy.removed(12, from: "Reading list", locale: locale), "after Undo"),
            (ResultSelectionCopy.dropped(3, locale: locale), "after the list changed under the selection"),
            (ResultSelectionCopy.dropped(1, locale: locale), "after the list changed under the selection"),
            (ResultSelectionCopy.undoFailed, "after an Undo that failed"),
        ]
        for outcome in outcomes { document.shows(outcome.text, "the outcome line, \(outcome.role)") }

        document.section("12. What VoiceOver says when a search finishes", [
            "A search that finds results announces the header; one over an empty library, the notice's headline; a Meaning search that finds nothing, the model's offer where the screen shows it, or the heading over its matches in volumes not on the device.",
        ])
        let found = phone(loaded: 412).headerDescription
        document.shows(SearchFinishAnnouncement.text(header: found, rowsFound: 412, beyondLibrary: 0, needsModel: false,
                                                     emptyLibrary: nil), "after a search that found results")
        document.shows({ SearchFinishAnnouncement.text(header: "", rowsFound: 0, beyondLibrary: 0, needsModel: false,
                                                       emptyLibrary: .noVolumes, platform: $0) },
                       "after a search over an empty library")
        document.shows(SearchFinishAnnouncement.text(header: "", rowsFound: 0, beyondLibrary: 0, needsModel: true,
                                                     emptyLibrary: nil),
                       "after a Meaning search that could not run without its model")
        document.shows(SearchFinishAnnouncement.text(header: "", rowsFound: 0, beyondLibrary: 14, needsModel: false,
                                                     emptyLibrary: nil),
                       "after a Meaning search whose matches are all in volumes not on the device")
        document.shows(SearchFinishAnnouncement.text(header: phone(loaded: 0).headerDescription, rowsFound: 0,
                                                     beyondLibrary: 0, needsModel: false, emptyLibrary: nil),
                       "after a search that found nothing")
    }

    // MARK: The reader

    @Test("The reader: a missing volume, a cross-reference, a person's mentions, tagging several documents, and the graph's error")
    func reader() throws {
        ScreenProof.check(try Self.readerProof(), file: "reader.md")
    }

    /// The reader's proof.
    static func readerProof() throws -> String {
        var document = ScreenProofDocument(
            title: "The reader",
            intro: [
                "What a reader reads in a document's reader built from its state: a document whose volume is not on the device, a cross-reference into a volume not downloaded, a person's count of mentions, the tag picker as it tags several documents at once, and the cross-reference graph when it can't read the index.",
                "Taken as given: the volume, the counts and the reader's choices below.",
            ],
            strings: ScreenProofStrings.strings(in: readerFiles + readerCarriedFiles))
        document.section("1. A document whose volume is not on the device", [
            "A link, a search result or a collection opens document 42 of frus1961-63v14, and the volume is not downloaded. The sentence names the volume by its short citation. A document in a volume the app's catalogue doesn't list has a sentence of its own, since the app can't download one.",
        ])
        let v14 = try testManifestEntries().first { $0.volumeId == "frus1961-63v14" }
        #expect(v14 != nil, "the catalogue lists frus1961-63v14")
        let v14Name = ReaderCopy.volumeName("frus1961-63v14", entry: v14)
        document.shows(ReaderCopy.volumeMissingDetail(volume: v14Name), "the sentence in place of the document")
        document.shows(ReaderCopy.volumeNotListedDetail,
                       "the sentence in place of a document in a volume the app's catalogue doesn't list")
        document.section("2. A cross-reference into a volume that is not downloaded", [
            "The reader follows a cross-reference to a document in frus1961-63v14, which is not downloaded.",
        ])
        document.shows(ReaderCopy.crossReferenceDownloadMessage(volume: v14Name), "the message")
        document.shows(ReaderCopy.crossReferenceNotListedMessage(volume: "frus1961-63v99"),
                       "the message for frus1961-63v99, which the app's catalogue doesn't list")
        document.section("3. A person in the document", [
            "The people the document names, each with the count of indexed documents that mention them.",
        ])
        for count in [1, 37, 1_204] {
            document.shows(ReaderCopy.personMentionCount(count, locale: locale), "under a person's name")
        }
        document.section("4. Tagging several documents at once", [
            "The tag picker opens over 12 documents chosen in Search, and then over one. Each tag's row says how many of them already carry it.",
        ])
        for count in [12, 1] {
            document.shows(UserTagPickerCopy.addingTitle(count: count, locale: locale), "the picker's title")
        }
        document.shows(UserTagPickerCopy.addingFooter, "under the list of tags")
        let carried: [(carried: Int, total: Int)] = [(1, 1), (12, 12), (1, 12), (5, 12)]
        for row in carried {
            document.shows(UserTagPickerCopy.carried(row.carried, of: row.total, locale: locale) ?? "",
                           "a tag's row, \(row.carried) of \(row.total) carrying it")
        }
        document.labels([("the alert's title when no tag was added", UserTagPickerCopy.addFailedTitle)])
        document.shows(UserTagPickerCopy.addFailureOverLimit(count: 1_204, limit: 1_000, locale: locale),
                       "the alert's message, over the limit")
        document.shows(UserTagPickerCopy.addFailureSave,
                       "the alert's message, when the tags could not be saved")
        document.section("5. The cross-reference graph, when it can't read the index", [
            "The graph of the document's cross-references, or of its volume's, opens while the index can't be read: SQLite reports the file locked, or the index can't be opened. Its title is the view's own, *The Graph Didn’t Load*. The network of people has the same title.",
        ])
        document.shows(CrossReferenceError.queryFailed(message: "database is locked").localizedDescription,
                       "under the title, when a read fails")
        document.shows(CrossReferenceError.databaseOpenFailed(message: "unable to open database file").localizedDescription,
                       "under the title, when the index can't be opened")
        document.shows(PersonMentionError.sqliteError(code: 5, message: "database is locked").localizedDescription,
                       "under the title of the network of people")
        return document.text
    }

    // MARK: Collections

    @Test("Collections: the list, a preview, Add Documents, the picker, and an export's sentence")
    func collections() {
        ScreenProof.check(Self.collectionsProof(), file: "collections.md")
    }

    /// Collections' proof.
    static func collectionsProof() -> String {
        var document = ScreenProofDocument(
            title: "Collections",
            intro: [
                "What a reader reads in Collections built from counts and states: the list's banner and counts, a collection's preview, Add Documents, the picker that adds documents from Search or the reader, and the sentence that says what an export will hold.",
                "Taken as given: the project, the collections, their counts and the reader's choices below.",
            ],
            strings: ScreenProofStrings.strings(in: collectionFiles + ["FRUSCoreKit/Models/CountCopy.swift"]))
        document.section("1. The collections list", [
            "The active project is “Berlin Crisis, 1961”. The list shows every project's collections, then only the project's, with four others hidden, then one, then none.",
        ])
        let project = "Berlin Crisis, 1961"
        document.shows(CollectionScreenCopy.filterBannerShowingAll(projectName: project), "the banner over the list")
        for hidden in [4, 1, 0] {
            document.shows(CollectionScreenCopy.filterBannerFiltered(projectName: project, hidden: hidden, locale: locale),
                           "the banner over the list")
        }
        for count in [24, 1, 0] {
            document.shows(CollectionScreenCopy.listRowCount(count, locale: locale), "a collection's row")
        }

        document.section("2. A collection's preview", [
            "The preview of a collection of 1,250 documents, which draws the first 20 until the reader asks for all, and some of whose volumes are not on the device.",
        ])
        for count in [3, 1] {
            document.shows(CollectionScreenCopy.previewMissingVolumes(count, locale: locale), "the bar over the preview")
            document.shows(CollectionScreenCopy.previewVolumesUnavailable(count, locale: locale),
                           "the bar over the preview, for volumes no longer offered")
        }
        document.shows(CollectionScreenCopy.previewCapNotice(20, of: 1_250, locale: locale), "under the documents drawn")

        document.section("3. Add Documents", [
            "The reader adds documents to a collection from a search or a list of citations. The add button with none chosen, then 1, then 12, and what follows:",
        ])
        for count in [0, 1, 12] {
            document.shows(CollectionScreenCopy.addButton(count, locale: locale), "the add button")
        }
        for count in [1, 12] {
            document.shows(CollectionScreenCopy.addedToast(count, locale: locale), "the message after adding")
        }
        document.shows(CollectionScreenCopy.citationsResolved(9, of: 12, locale: locale),
                       "the citations' tally, 9 of 12 matched")
        document.shows(CollectionScreenCopy.citationsToReview(3, locale: locale), "beside it, with 3 to choose between")

        document.section("4. Adding to a collection from Search or the reader", [
            "The picker opens over one document, then over 12 chosen in Search, and adds them to “Reading list”.",
        ])
        document.labels([("the picker's title, over one document", CollectionPickerCopy.title),
                         ("the mark on a collection that holds the document", CollectionPickerCopy.alreadyInMark),
                         ("the alert's title when nothing was added", CollectionPickerCopy.addFailedTitle)])
        document.shows(CollectionPickerCopy.documentsTitle(count: 12, locale: locale), "the picker's title, over 12 documents")
        document.shows(CollectionPickerCopy.alreadyInMarkLabel, "what VoiceOver says of that mark")
        for outcome in [CollectionPickerOutcome.added, .alreadyIn] {
            document.shows(CollectionPickerCopy.announcement(outcome, collectionName: "Reading list"),
                           "what VoiceOver says after the choice")
        }
        document.shows(CollectionPickerCopy.addFailureSmartCollection, "the alert's message, over a smart collection")
        document.shows(CollectionPickerCopy.addFailureOverLimit(count: 1_204, limit: 1_000, locale: locale),
                       "the alert's message, over the limit")
        document.shows(CollectionPickerCopy.addFailureSave,
                       "the alert's message, when the collection could not be saved")

        document.section("5. Exporting a collection", [
            "The sentence over the export's formats says what the chosen format will hold. A collection file holds the collection itself; BibTeX and Zotero, its citations; a PDF, a web page and Word, its text.",
        ])
        var tally = CollectionExportTally()
        document.shows(CollectionExportSentence.text(for: tally, prints: .renderedText, drawsWordCloud: false,
                                                     locale: locale), "a collection with no documents",
                       separators: Self.sentenceJoins)
        for documents in [24, 1] {
            tally = CollectionExportTally()
            tally.documents = documents
            tally.asCitations = documents
            document.shows(CollectionExportSentence.text(for: tally, prints: .collectionFile, drawsWordCloud: false,
                                                         locale: locale), "a collection file",
                           separators: Self.sentenceJoins)
            document.shows(CollectionExportSentence.text(for: tally, prints: .citations, drawsWordCloud: false,
                                                         locale: locale), "BibTeX or Zotero",
                           separators: Self.sentenceJoins)
            tally.printsNotes = true
            document.shows(CollectionExportSentence.text(for: tally, prints: .citations, drawsWordCloud: false,
                                                         locale: locale), "BibTeX or Zotero, with the reader's notes",
                           separators: Self.sentenceJoins)
        }
        let rendered: [(documents: Int, full: Int, passages: Int, summaries: Int, citations: Int, role: String)] = [
            (24, 24, 0, 0, 0, "a PDF, a web page or Word, every document in full"),
            (24, 0, 24, 0, 0, "every document in chosen passages"),
            (1, 0, 1, 0, 0, "one document in chosen passages"),
            (24, 0, 0, 24, 0, "every document as a summary"),
            (1, 0, 0, 1, 0, "one document as a summary"),
            (24, 0, 0, 0, 24, "every document as a citation"),
            (24, 12, 6, 4, 2, "documents printed four ways"),
            (2, 1, 0, 1, 0, "documents printed two ways"),
            (3, 1, 0, 1, 1, "documents printed three ways, one each"),
        ]
        for row in rendered {
            tally = CollectionExportTally()
            tally.documents = row.documents
            tally.inFull = row.full
            tally.inPassages = row.passages
            tally.asSummaries = row.summaries
            tally.asCitations = row.citations
            document.shows(CollectionExportSentence.text(for: tally, prints: .renderedText, drawsWordCloud: false,
                                                         locale: locale), row.role,
                           separators: Self.sentenceJoins)
        }
        tally = CollectionExportTally()
        tally.documents = 24
        tally.inFull = 24
        tally.headnotesAsked = 24
        tally.headnotesPrinted = 20
        tally.printsNotes = true
        tally.printsHighlights = true
        document.shows(CollectionExportSentence.text(for: tally, prints: .renderedText, drawsWordCloud: true,
                                                     locale: locale),
                       "every document in full, with headnotes, notes, highlights and the word cloud",
                       separators: Self.sentenceJoins)
        for printed in [1, 0] {
            tally = CollectionExportTally()
            tally.documents = 1
            tally.inFull = 1
            tally.headnotesAsked = 1
            tally.headnotesPrinted = printed
            document.shows(CollectionExportSentence.text(for: tally, prints: .renderedText, drawsWordCloud: false,
                                                         locale: locale),
                           printed == 1 ? "one document in full, with its headnote"
                                        : "one document in full, whose headnote is not stored",
                           separators: Self.sentenceJoins)
        }
        document.note("When the device cannot write the summaries an export asks for, the sheet adds a sentence of its own; it is still in `CollectionExportSheet`, since it reads the app's Apple Intelligence state.")
        return document.text
    }

    // MARK: The first run

    @Test("The first run: welcome, what to download, ready, and offline")
    func firstRun() throws {
        ScreenProof.check(try Self.firstRunProof(), file: "first-run.md")
    }

    /// The first run's proof.
    static func firstRunProof() throws -> String {
        let bundled = try testManifestEntries().count
        var document = ScreenProofDocument(
            title: "The first run",
            intro: [
                "What a reader reads on the first run's three steps, and the banner it shows offline. Its segments' labels, Back, Skip and the step's position are the view's own.",
                "Read from the bundled files: the manifest's \(bundled.formatted(.number.locale(locale))) entries, which the whole series' caption counts. Taken as given: a subseries of 12 volumes, and then of one.",
            ],
            strings: ScreenProofStrings.strings(in: firstRunFiles + ["FRUSCoreKit/Models/CountCopy.swift"]))
        document.section("1. Welcome")
        document.shows(OnboardingCopy.welcomeTitle, "the title")
        document.shows(OnboardingCopy.welcomeBody, "the sentence under it")
        document.section("2. What to download")
        document.shows(OnboardingCopy.scopeTitle, "the title")
        document.shows(OnboardingCopy.captionCorpus(volumeCount: bundled, locale: locale), "the caption under the whole series' choice")
        document.shows(OnboardingCopy.captionSubseries, "the caption under the subseries' choice")
        document.shows(OnboardingCopy.captionVolume, "the caption under one volume's choice")
        for count in [12, 1] {
            document.shows(OnboardingCopy.subseriesVolumeCount(count, locale: locale), "a subseries' row in the list of subseries")
        }
        document.section("3. Ready")
        document.shows(OnboardingCopy.readyTitle, "the title")
        document.shows(OnboardingCopy.readyBody(hasVolumes: false, hasQueuedDownloads: true),
                       "the sentence under it, with volumes chosen")
        document.shows(OnboardingCopy.readyBody(hasVolumes: false, hasQueuedDownloads: false),
                       "the sentence under it, with nothing chosen")
        document.shows(OnboardingCopy.readyBody(hasVolumes: true, hasQueuedDownloads: false),
                       "the sentence under it, with nothing chosen on a device that already holds volumes")
        document.section("4. Offline")
        document.shows(OnboardingCopy.offlineBannerText, "the banner over the steps")
        return document.text
    }

    // MARK: The folder and the keys

    /// The proofs this suite writes.
    static let proofFiles = ["search.md", "reader.md", "collections.md", "first-run.md"]

    @Test("Every proof in the screens' folder is one this suite writes")
    func everyProofIsWritten() throws {
        let names = try FileManager.default.contentsOfDirectory(atPath: ScreenProof.folder.path)
            .filter { $0.hasSuffix(".md") }
        #expect(Set(names).subtracting(Self.proofFiles).isEmpty,
                "No test writes \(Set(names).subtracting(Self.proofFiles).sorted()): remove it, or add its test.")
    }

    /// Keys of the screens' files that no proof can name, or that the screens never draw, each with the reason.
    ///
    /// The last four are singulars row L139 (#2229) gave every count the copy scan listed, the counts that never reach
    /// one included, so that each string has both forms.
    static let notProofed: [String: String] = [
        "facets.selection.summary %@ %@": "“%1$@: %2$@” has no word of its own, so no text can be matched to it",
        "corpus.save.source.narrowed %@ %@": "“%1$@ (%2$@)” has no word of its own, so no text can be matched to it",
        "facets.bound.one": "a breakdown is cut only when it holds more rows than it fetched, and it fetches at least "
            + "one, so a cut breakdown never holds one row",
        "search.inspector.corpusOccurrences.one": "a term's occurrences are drawn only at 1.5 or more per document, so "
            + "never for one occurrence",
        "search.cap.tooltip.one": "the mark is drawn over a list cut short of its count, so a count of one would need a "
            + "list of none, which only a fetch and a count that disagree could give",
        "search.cap.tooltip.unknownTotal.one": "the mark is drawn over a list cut at the app's ceiling, and the tooltip "
            + "gives what the app loaded, whatever the checklist hides, so the count is the ceiling and never one",
    ]

    /// The marks between the Collocates note's parts: its sentences, and the occurrences its count joins to the
    /// documents (`ExportProofKeyMatcher`).
    static let collocationNoteParts = [". ", ", in "]

    /// The keys a proof must name beyond its files': the model's offer, which row Copy-6m made the kit's in a file it
    /// shares with the Meaning views, and the cross-reference graph's errors, which it wrote in the store's file (L114's
    /// finding).
    static let carriedKeys = ["search.semantic.offer.body", "search.semantic.offer.body.meaning",
                              "crossReference.error.read", "crossReference.error.open"]

    @Test("Every key of the screens' files is named in a proof, or the reason it cannot be is given")
    func everyKeyIsProofed() throws {
        let named = ScreenProof.namedKeys(in: Self.searchProof())
            .union(ScreenProof.namedKeys(in: try Self.readerProof()))
            .union(ScreenProof.namedKeys(in: Self.collectionsProof()))
            .union(ScreenProof.namedKeys(in: try Self.firstRunProof()))
        let files = Self.searchFiles + Self.readerFiles + Self.collectionFiles + Self.firstRunFiles
        let keys = ScreenProofStrings.declared(in: files).filter(\.hasKey).map(\.string.key) + Self.carriedKeys
        #expect(keys.count >= 250, "Only \(keys.count) key(s) read from the screens' files: the reader is broken.")
        let missing = Set(keys).subtracting(named).subtracting(Self.notProofed.keys).sorted()
        #expect(missing.isEmpty, """
            \(missing.count) key(s) of the screens' files are named in no proof. Show each in the proof of the screen \
            that draws it, or give the reason it cannot be in `notProofed`:
            \(missing.joined(separator: "\n"))
            """)
        let stale = Set(Self.notProofed.keys).subtracting(keys).union(Set(Self.notProofed.keys).intersection(named))
        #expect(stale.isEmpty, "`notProofed` lists \(stale.sorted()), which a proof names or no file declares now.")
    }
}

#endif
