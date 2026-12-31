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

// MARK: - SearchRunLedger

/// The searches a screen has sent, numbered, so that a run a later one replaced writes nothing when
/// it comes back (#1648).
///
/// A run's rows could come back however long ago the reader moved on. Until #1680 nothing under a
/// search checked for cancellation. The kit now stops a keyword search when the task running it is
/// cancelled, which iPhone and iPad do as a later run starts and the Mac's window does when its search
/// task is replaced, and a cancelled keyword search gets no rows; but the Meaning engine stops only
/// between the steps of a search inside a set (#1577 lane 6), and a search across the series runs to
/// its end. Two runs that overlapped landed in the order they finished, so the older one could take the
/// list: a Meaning search still under way when the reader switched to Keywords and searched landed
/// over the keyword rows.
///
/// So each run takes a number as it starts and, once its last wait is over, asks whether it is still
/// the latest. A run that is not writes nothing more: no rows, count or error, no trail entry, and
/// not `isSearching`, which is the later run's to clear. Emptying the list without a search replaces
/// the runs under way too (``replaceRunsUnderWay()``), so a run cannot put rows back under a field the
/// reader has just cleared.
///
/// Both search view models hold one, so iPhone, iPad and the Mac drop a run by one rule.
///
/// Version history:
///   1.0 — #1648: initial implementation
///   1.1 — #1680: the kit stops a cancelled keyword search; this still drops every Meaning run a later
///          one replaced, and is the one rule both screens drop a replaced run by, whatever its engine
public struct SearchRunLedger: Equatable, Sendable {

    /// The number of the latest run, or of the latest replacement of the runs under way.
    public private(set) var latest = 0

    /// Starts a run, which replaces every run still under way, and returns its number.
    public mutating func startRun() -> Int {
        latest &+= 1
        return latest
    }

    /// Replaces every run still under way without starting another, for a list emptied with no
    /// search.
    public mutating func replaceRunsUnderWay() {
        latest &+= 1
    }

    /// Whether `run` is still the latest: `false` once another run has started, or the runs under
    /// way have been replaced, since it did.
    public func isLatest(_ run: Int) -> Bool {
        run == latest
    }
}

// MARK: - ResultSetScope

/// Which set a search surface is actually looking at, and the sentences that say so.
///
/// ## The problem this exists to fix
/// The search screen used the word **"results"** for three different sets, on adjacent lines,
/// without ever naming which:
///
/// - `"%lld results"` renders `resultCount`, which is `displayedResults.count` — the
///   checklist-**filtered** set.
/// - `"Showing the first 1,000 results"` rendered `searchHardLimit` — the **fetched** set.
/// - the collocation caveat's `"your %lld results"` is `displayedResults` again.
///
/// So with checklist mode hiding thirteen documents, iOS renders **"987 results"** directly above
/// **"Showing the first 1,000 results."** Two numbers, two sets, one word, no label.
///
/// The surfaces behind the examine menu then compound it, because they genuinely do run over
/// different sets — the timeline and collocates over the retained set, the concordance over one
/// page, the facets over the whole match in SQL. Most of those differences are **correct**: facets
/// that described only the fetched 1,000 could not be used to narrow, and a collocation over
/// twenty-five documents cannot clear its own significance floor. What was missing was never
/// uniformity. It was that no surface said which set it had been handed.
///
/// ## The vocabulary, which is the actual fix
/// One word per set, fixed here and used everywhere:
///
/// | Word | Means | Member |
/// |---|---|---|
/// | **loaded** | what the fetch returned, capped | ``loaded`` |
/// | **shown** | loaded, minus checklist-hidden | ``shown`` |
/// | **match** | every document matching the query | ``totalMatchCount`` |
///
/// Because the sentences are computed properties on this type rather than string literals at four
/// call sites, it is not possible to write "loaded" over a `shown` number — which is exactly the
/// error that kept recurring while this was being designed. It also makes every sentence testable
/// with no search service, no fixture, and no simulator.
///
/// The precedent is ``WorkingCorpusResolution``, a non-view value type that emits a sentence and
/// carries the note "always states both numbers, even when complete".
///
/// ## What must NOT go in a panel
/// On macOS `overCapAdvisory` renders above the branch into every analysis panel, so it is already
/// on screen inside all of them saying "Showing 15,000 of 195,519 matches". Panel copy therefore
/// states only its own narrowing and never restates the cap. The capture sheet is the exception:
/// it is a modal with nothing visible behind it, so it states the whole chain.
///
/// ## Who builds one
/// The two search view models, as `SearchViewModel.resultSetScope` and `MacSearchViewModel.resultSetScope`, from what
/// they recorded when the rows on screen arrived: the ceiling that fetch ran under and the route that produced them
/// (``ExecutedSearchRoute``).
/// Until #1584 each search view built its own from a constant and from the Keywords | Meaning picker, so a complete
/// browse of 3,000 documents was measured against the 1,000-row keyword ceiling and read as truncated, and a browse's
/// rows read "closest matches" as soon as the picker moved (#1597).
///
/// Version history:
///   1.0 — Q wave: initial implementation
///   1.1 — #1584, #1595, #1597, #1598: ``fetchLimit`` is the ceiling the fetch recorded; a Meaning search never
///         reads as a fetch that hit one; the capture sentences and ``isCapturePartial`` have a Meaning branch
///   1.2 — #1577 lane 2: ``route`` in place of the `isMeaningSearch` flag, with the header and capture sentences of
///         the two layered routes
///   1.3 — #1577 lane 4: ``layerFiltersNarrowed``, ``listIsInRankOrder`` and ``layerBaseLabel``, what the two layers'
///         sentences owed, and ``layerBaseWasCut`` and ``layerBaseHiddenByChecklist``, so that a ranking with fewer
///         rows than its list is not read as cut; #1683: a Meaning capture of one document, and a single reviewed
///         document, have their singular
///   1.4 — #1577 lane 5: both view models set the layer's five members by one rule,
///         `describingLayer(over:filtersNarrowed:sortOrder:)` (`SearchLayering.swift`), and the Mac's count line
///         renders ``headerDescription`` over a layer
///   1.5 — #1577 lane 6: a ranking of a whole match (`WholeMatchRanking`): its header ("Closest 1,000 of 35,275
///         results", "… of the 4,012 results that pass your filters", "None of the 24 results could be ranked"), its
///         cut, and its capture's warning and record, each counted from the rows the ranking ranked
///   1.6 — #1758: ``narrowing``, what narrowed the list beyond its words, which the capture sheet shows and
///         ``captureProvenanceDescription`` records ("Search results (year 1945)")
///   1.7 — Session 2026-10-25 (FRUS Explorer Light, S17b): the Meaning search's provenance sentence and the rule
///         that reads it back (`isMeaningCaptureProvenance(_:)`) are FRUSCoreKit's `WorkingCorpusProvenance`
///   1.8 — 2026-12-09 (row Copy-6m): moved into FRUSCoreKit word for word, with `SearchRunLedger` and
///         `SearchFinishAnnouncement`, public with a public initialiser; ``appliedCorpusTruncation`` names the kit's
///         `CorpusCaptureTruncation`, which the app's `WorkingCorpus.CaptureTruncation` already was; and
///         `narrowing(ofRowsSignedBy:)` takes the data files and the locale the appendix's phrases are read with, which
///         the app's overload passes
///   1.9 — 2026-12-21 (row L169, the owner's answer 738): the record of a keyword list ranked by a question sets its
///         comma inside the query's quotation marks
///   2.0 — 2026-12-22 (row L170, the owner's answer 833): `narrowing(ofRowsSignedBy:route:askedOf:resources:locale:)` is
///         told the route, so that a corpus saved from a Meaning list says what the log says of that search, and names no
///         field that a keyword search looks in
///   2.1 — 2026-12-23 (row L176, the owner's answer 836): the note under Collocates says that each word of a phrase, or
///         of a proximity search, counts wherever it stands
///   2.2 — 2026-12-23 (row L178): a list that holds every document its search matches is whole, though it fills its
///         ceiling (``didHitFetchLimit``)
///   2.3 — 2026-12-28 (row L185): the note no longer says that each word of a phrase counts, since a phrase counts as one
///   2.4 — 2026-12-31 (row L195): what narrowed a list, and how much of its match it is, are said by two functions that a
///         saved search kept as a corpus says them by too
public struct ResultSetScope: Equatable, Sendable {

    // MARK: - The sets

    /// What the fetch returned. Capped at ``fetchLimit``.
    public let loaded: Int
    /// ``loaded`` minus documents checklist mode is hiding. What the user can see.
    public let shown: Int
    /// The ceiling this fetch ran under, as the view model recorded it with the rows (`lastFetchLimit`).
    ///
    /// 15,000 for every search since row L178; until then 1,000 on iPhone and iPad for a search with text in it, and
    /// 7,500 for a browse with none and on the Mac. Never a constant here all the same: passing the keyword ceiling for
    /// every search is what made a complete browse of 1,000 to 7,499 documents read as cut off (#1584). After a Meaning
    /// search it is that engine's list length, and ``didHitFetchLimit`` does not read it.
    public let fetchLimit: Int
    /// Every document matching the query, or `nil` where the platform does not compute one.
    ///
    /// iOS is `nil` today: it has never held a whole-query count, and reporting the fetched count
    /// as a total would be the lie `totalMatchCountForFacets` already refuses to tell.
    public let totalMatchCount: Int?

    // MARK: - The page

    /// Documents on the page currently displayed.
    public let documentsOnPage: Int
    /// How many pages the shown set divides into.
    public let pageCount: Int

    // MARK: - The corpus this search is inside

    /// What is known about the truncation of the applied working corpus, or `nil` when the search
    /// is not scoped to one.
    ///
    /// This is the member that makes the sentences correct inside a corpus. Without it every
    /// truncation question on this type is about **this fetch**, and a fetch inside a corpus never
    /// caps — the corpus is already smaller than the ceiling — so each one silently answered
    /// "complete" about a set that was frozen from a capped capture.
    public var appliedCorpusTruncation: CorpusCaptureTruncation? = nil

    // MARK: - The route that produced it

    /// The route that produced these rows: the view models record it where they assign the rows
    /// (`executedRoute`), so it is never the mode the picker shows.
    public var route: ExecutedSearchRoute = .keywords

    // MARK: - A layer (#1577 lane 4)

    /// Whether a layer ran under filters other than the ones its held list was found under, so that
    /// they narrowed the layer as well as the words or the question did.
    ///
    /// Recorded with the layer's rows. Words found in a Meaning list are counted against the list
    /// ("7 of your 100 closest matches contain these words"), which is true only while every one of the
    /// 100 that holds the words is listed; a date range or a tag chosen since the list was held can
    /// remove some, and the header then says that they pass the filters too. A filter the list was
    /// already found under removes none of its rows, so it narrows nothing here.
    public var layerFiltersNarrowed = false

    /// Whether the list is shown in its own order: the relevance sort, where a ranked layer is closest
    /// first. Under a date order "closest first" would be false, so the ranked header leaves it out.
    public var listIsInRankOrder = true

    /// The held list a layer ran inside, as a capture names it: the question or the words in quotation
    /// marks, or a browse's name (`PinnedResultBase.captureLabel`). `nil` outside a layer.
    ///
    /// A working corpus saved from a layer records both layers (the assessment's record, item 7): its
    /// `sourceQuery` is the layer's text, and its description names the list that text ran inside.
    public var layerBaseLabel: String? = nil

    /// For a held list ranked by a question, whether that list was itself cut at its fetch
    /// (`PinnedResultBase.wasCut`), which ``didHitFetchLimit`` then reads in place of the row counts.
    ///
    /// A ranking's rows can be fewer than its list's with no cut at all: the rows Checklist Mode hid
    /// when the list was held are not ranked, and a filter chosen since removes more. Read against the
    /// list's total, those read as a fetch cut short, and a working corpus saved from the ranking was
    /// recorded as partial (the review's finding). `nil` keeps lane 2's rule. Both view models set it
    /// through `describingLayer(over:filtersNarrowed:sortOrder:)` since lane 5.
    public var layerBaseWasCut: Bool? = nil

    /// For a held list ranked by a question, the rows Checklist Mode was hiding when the list was held,
    /// which the ranking leaves out and so a capture of it does too. Counted beside ``hiddenByChecklist``
    /// by the capture's warning and its record, and by nothing else: the header counts the ranking's own.
    public var layerBaseHiddenByChecklist = 0

    // MARK: - What narrowed it (#1758)

    /// What narrowed the list beyond its words, as phrases a working corpus saved from it records:
    /// ``narrowing(ofRowsSignedBy:route:askedOf:resources:locale:)`` of the filters the rows were found under. Empty when
    /// nothing did.
    ///
    /// A corpus saved from *"long telegram"* narrowed by Facets to 1945 recorded the query alone, so
    /// neither the sheet nor the corpus said how its five documents had been chosen (#1758).
    public var narrowing: [String] = []

    /// The locale that groups the counts these sentences write: the reader's own, unless a test passes one, as the
    /// screens' proofs do (row Copy-6m).
    public var locale: Locale = .autoupdatingCurrent

    /// A scope from what a search recorded: the memberwise initialiser, public since the type moved into FRUSCoreKit
    /// (row Copy-6m), with each property's default where it has one.
    ///
    /// - Parameters:
    ///   - loaded: ``loaded``.
    ///   - shown: ``shown``.
    ///   - fetchLimit: ``fetchLimit``.
    ///   - totalMatchCount: ``totalMatchCount``.
    ///   - documentsOnPage: ``documentsOnPage``.
    ///   - pageCount: ``pageCount``.
    ///   - appliedCorpusTruncation: ``appliedCorpusTruncation``.
    ///   - route: ``route``.
    ///   - layerFiltersNarrowed: ``layerFiltersNarrowed``.
    ///   - listIsInRankOrder: ``listIsInRankOrder``.
    ///   - layerBaseLabel: ``layerBaseLabel``.
    ///   - layerBaseWasCut: ``layerBaseWasCut``.
    ///   - layerBaseHiddenByChecklist: ``layerBaseHiddenByChecklist``.
    ///   - narrowing: ``narrowing``.
    ///   - locale: ``locale``.
    public init(loaded: Int, shown: Int, fetchLimit: Int, totalMatchCount: Int?, documentsOnPage: Int, pageCount: Int,
                appliedCorpusTruncation: CorpusCaptureTruncation? = nil, route: ExecutedSearchRoute = .keywords,
                layerFiltersNarrowed: Bool = false, listIsInRankOrder: Bool = true, layerBaseLabel: String? = nil,
                layerBaseWasCut: Bool? = nil, layerBaseHiddenByChecklist: Int = 0, narrowing: [String] = [],
                locale: Locale = .autoupdatingCurrent) {
        self.loaded = loaded
        self.shown = shown
        self.fetchLimit = fetchLimit
        self.totalMatchCount = totalMatchCount
        self.documentsOnPage = documentsOnPage
        self.pageCount = pageCount
        self.appliedCorpusTruncation = appliedCorpusTruncation
        self.route = route
        self.layerFiltersNarrowed = layerFiltersNarrowed
        self.listIsInRankOrder = listIsInRankOrder
        self.layerBaseLabel = layerBaseLabel
        self.layerBaseWasCut = layerBaseWasCut
        self.layerBaseHiddenByChecklist = layerBaseHiddenByChecklist
        self.narrowing = narrowing
        self.locale = locale
    }

    /// Whether these results are a Meaning search's: ranked by MEANING, not matched by keyword.
    ///
    /// **A similarity search has no total, and "total unavailable" says the opposite** (#1193). The
    /// keyword grammar above is built on a match that exists and a fetch that may not have reached
    /// all of it, so "unavailable" means *there is a number and we could not get it*. A meaning
    /// search returns the N nearest neighbours: every document in the corpus is a match at some
    /// distance, so N is the answer's shape rather than a ceiling it ran into. Reported as
    /// "100 loaded · total unavailable" beside a facet panel counting 471.
    ///
    /// `MacSearchViewModel.performMeaningSearch` sets `totalMatchCount = nil` deliberately — a
    /// semantic number there would mint phantom deltas in the SavedSearch freshness watermark —
    /// so the nil is correct and it is the *sentence* that was wrong.
    public var isMeaningSearch: Bool { route == .meaning }

    /// The header clause for a meaning search: the shape of the answer, not a count of a match.
    ///
    /// Shared so the two platforms cannot word it differently — `headerDescription` renders it on
    /// iOS and `SearchSheet.resultCountLabel` on macOS, which is the same division of labour the
    /// corpus clause above already uses.
    ///
    /// One row is "1 closest match" since #1577 lane 2, which gave the keyword header its singular: a Meaning search
    /// that filters leave one row of, or one inside a set of one document, read "1 closest matches".
    public var closestMatchesClause: String {
        shown == 1
            ? String(localized: "search.count.closest.one", defaultValue: "1 closest match")
            : String(format: String(localized: "search.count.closest %@",
                                    defaultValue: "%@ closest matches"), grouped(shown))
    }

    // MARK: - Derived

    /// Whether more documents match the query than were loaded.
    ///
    /// By the search's total where it's known: the list is cut when more match than were loaded, at the
    /// ceiling or below it. Without a total, by the ceiling alone: a fetch that filled it may have left some out.
    ///
    /// Until row L178 a fetch that filled its ceiling was cut whatever the total said, so a search that found exactly as
    /// many documents as a list holds read "1,000 loaded · 1,000 total", with advice to narrow it, and a corpus saved
    /// from it was recorded as partial.
    ///
    /// Always `false` for a Meaning search (#1595). Its list is the nearest documents of a ranking of the whole
    /// series, so there is no larger match the list stopped short of, and narrowing loads nothing more: filters are
    /// applied to the ranked list and can only remove rows. What a Meaning list is, the header and the capture say in
    /// their own words (``closestMatchesClause``, ``captureTruncationWarning``).
    ///
    /// By route (#1577 lane 2): words found inside a Meaning list are a subset of that list, so the same holds for
    /// them; a keyword list reordered by a question is still the keyword fetch, cut where that fetch was cut.
    public var didHitFetchLimit: Bool {
        switch route {
        case .meaning, .wordsInMatches: return false
        // A ranking of a whole match is cut where it listed fewer of the match than there are (#1577 lane 6); a
        // ranking of the rows held, where the list it ranked was (lane 4).
        case .rankedByMeaning(_, let wholeMatch?): return wholeMatch.isCut
        case .rankedByMeaning: if let layerBaseWasCut { return layerBaseWasCut }
        case .keywords: break
        }
        if let totalMatchCount { return totalMatchCount > loaded }
        return loaded >= fetchLimit
    }

    /// Whether what is on screen is a subset of the answer to the question — for **either** reason:
    /// this fetch stopped short, or the corpus it is inside was itself a capped capture.
    ///
    /// Distinct from ``didHitFetchLimit``, which is only ever about this fetch. Every sentence
    /// that warns a reader about partial evidence keys on this; anything describing the mechanics
    /// of *this* fetch keys on the other.
    ///
    /// `unrecorded` does **not** count. A corpus captured before the app recorded truncation might
    /// have been complete, and captioning every legacy corpus as partial would be a different
    /// false claim rather than a repair of the first one.
    ///
    /// Words found inside a Meaning list always count (#1577 lane 2): they are some of a ranking's nearest documents,
    /// and no reading taken over them is a reading of every document that holds the words.
    public var isPartialEvidence: Bool {
        if didHitFetchLimit { return true }
        if case .truncated = appliedCorpusTruncation { return true }
        if case .wordsInMatches = route { return true }
        return false
    }

    /// How many documents checklist mode is withholding.
    public var hiddenByChecklist: Int { max(0, loaded - shown) }

    /// How many documents checklist mode keeps out of a capture of these results: those it hides here,
    /// and for a ranking of a held list those it hid when the list was held (``layerBaseHiddenByChecklist``).
    public var capturedHiddenByChecklist: Int {
        guard case .rankedByMeaning = route else { return hiddenByChecklist }
        return hiddenByChecklist + layerBaseHiddenByChecklist
    }

    /// Whether the shown set fits on one page, in which case "on this page" says nothing.
    public var isSinglePage: Bool { pageCount <= 1 }

    /// A count grouped for ``locale``: with the reader's thousands separators, unless a test passes a locale.
    ///
    /// `String(format: "%lld", …)` never groups, so a truncated capture read "the highest-scoring
    /// 7500 of 195519 matches". macOS's `resultCountLabel` and `overCapAdvisory` have always used
    /// `.formatted()`; these sentences now match. Caught by a test of this type's own that had
    /// hedged `"1000" || "1,000"` — the hedge was the tell.
    private func grouped(_ value: Int) -> String { value.formatted(.number.locale(locale)) }

    // MARK: - The results header

    /// The clause naming the applied corpus's OWN capture, for whichever count grammar a
    /// platform uses around it.
    ///
    /// The two search surfaces do not share a count line — iOS renders ``headerDescription`` and
    /// macOS renders `SearchSheet.resultCountLabel`, which has its own settled "loaded · total"
    /// dialect with page ranges. Importing one platform's phrasing into the other would give the
    /// app a third grammar for the same facts. Sharing the *clause* instead keeps the wording in
    /// one place, testable, and unable to drift, while each surface keeps its own sentence.
    ///
    /// `nil` unless the corpus was a truncated capture — including when no corpus is applied, and
    /// when the capture predates the fields (`unrecorded`), which must stay silent.
    public var corpusCaptureClause: String? {
        guard case .truncated(let capturedTotal) = appliedCorpusTruncation else { return nil }
        if let capturedTotal {
            return String(format: String(localized: "search.corpus.capturedFrom %@",
                                         defaultValue: "captured from %@ matches"),
                          grouped(capturedTotal))
        }
        return String(localized: "search.corpus.partialCapture",
                      defaultValue: "a partial capture")
    }

    /// "1 result" or "412 results": the count the plain keyword header and the ranked header share.
    ///
    /// The header read "1 results" for a search that found one document until #1577 lane 2: its one string had no
    /// singular. The Mac's count label has had one all along.
    private func resultsPhrase(_ count: Int) -> String {
        count == 1
            ? String(localized: "search.count.one", defaultValue: "1 result")
            : String(format: String(localized: "search.count %@", defaultValue: "%@ results"), grouped(count))
    }

    /// The header clause of the two layered routes (#1577 lane 2), or `nil` for a search through one engine and for a
    /// ranked list of no rows.
    ///
    /// Shared for the reason ``closestMatchesClause`` is: iPhone and iPad render it through ``headerDescription``,
    /// and since lane 5 the Mac's count label renders the same sentence over a layer.
    ///
    /// - Words in matches: how many of the held Meaning list's rows hold the words, with the list's size, and a
    ///   sentence of its own when none does.
    /// - Ranked by meaning: the count the keyword list had, said to be closest first, and split into ranked and
    ///   not ranked when some rows could not be scored.
    public var layeredHeaderClause: String? {
        switch route {
        case .keywords, .meaning:
            return nil
        case .wordsInMatches(let base):
            if layerFiltersNarrowed { return wordsInMatchesClauseWithFilters(base: base) }
            if base == 1 {
                return loaded == 0
                    ? String(localized: "search.count.wordsInMatches.single.none",
                             defaultValue: "Your closest match does not contain these words")
                    : String(localized: "search.count.wordsInMatches.single",
                             defaultValue: "Your closest match contains these words")
            }
            switch loaded {
            case 0:
                return String(format: String(localized: "search.count.wordsInMatches.none %@",
                                             defaultValue: "None of your %@ closest matches contains these words"),
                              grouped(base))
            case 1:
                return String(format: String(localized: "search.count.wordsInMatches.one %@",
                                             defaultValue: "1 of your %@ closest matches contains these words"),
                              grouped(base))
            default:
                return String(format: String(localized: "search.count.wordsInMatches %@ %@",
                                             defaultValue: "%1$@ of your %2$@ closest matches contain these words"),
                              grouped(loaded), grouped(base))
            }
        case .rankedByMeaning(let unranked, let wholeMatch):
            guard loaded > 0 else { return nil }
            // A whole match ranked and cut (#1577 lane 6): the closest rows, and the match they were chosen from.
            if let wholeMatch, wholeMatch.isCut { return wholeMatchClause(wholeMatch) }
            guard unranked > 0 else {
                // "Closest first" is the order's claim, and a date sort is another order (#1577 lane 4).
                guard listIsInRankOrder else { return resultsPhrase(loaded) }
                return String(format: String(localized: "search.count.rankedByMeaning %@",
                                             defaultValue: "%@, closest first"), resultsPhrase(loaded))
            }
            return String(format: String(localized: "search.count.rankedByMeaning.partial %@ %@ %@",
                                         defaultValue: "%1$@ · %2$@ ranked · %3$@ not ranked"),
                          resultsPhrase(loaded), grouped(max(0, loaded - unranked)), grouped(unranked))
        }
    }

    /// The header clause of a ranking of a whole match that listed the closest of it (#1577 lane 6): "Closest 1,000 of
    /// 35,275 results", with how many of the documents it ranked inside no ranking could place.
    ///
    /// The first figure is a claim about a set, which is true whatever order the list is shown in, so a date sort
    /// leaves it, where it drops lane 4's "closest first". Filters chosen since narrowed the match before the ranking
    /// (``WholeMatchRanking/filteredOut``), so the second figure is of the documents that pass them, and the clause
    /// says so: the row above names the whole match. Where nothing could be ranked, the rows are the list's own, under
    /// the line that counts them, and the clause says only that.
    ///
    /// - Parameter wholeMatch: What the ranking ranked.
    /// - Returns: The clause.
    private func wholeMatchClause(_ wholeMatch: WholeMatchRanking) -> String {
        let filtered = wholeMatch.filteredOut > 0
        guard wholeMatch.closest > 0 else {
            return filtered
                ? String(format: String(localized: "search.count.rankedWholeMatch.noneRanked.filtered %@",
                                        defaultValue: "None of the %@ results that pass your filters could be ranked"),
                         grouped(wholeMatch.size))
                : String(format: String(localized: "search.count.rankedWholeMatch.noneRanked %@",
                                        defaultValue: "None of the %@ results could be ranked"),
                         grouped(wholeMatch.size))
        }
        var parts = [filtered
            ? String(format: String(localized: "search.count.rankedWholeMatch.filtered %@ %@",
                                    defaultValue: "Closest %1$@ of the %2$@ results that pass your filters"),
                     grouped(wholeMatch.closest), grouped(wholeMatch.size))
            : String(format: String(localized: "search.count.rankedWholeMatch %@ %@",
                                    defaultValue: "Closest %1$@ of %2$@ results"),
                     grouped(wholeMatch.closest), grouped(wholeMatch.size))]
        if wholeMatch.notRanked > 0 {
            parts.append(String(format: String(localized: "search.count.rankedWholeMatch.notRanked %@",
                                               defaultValue: "%@ not ranked"),
                                grouped(wholeMatch.notRanked)))
        }
        return parts.joined(separator: " · ")
    }

    /// The words-in-matches clause when filters chosen since the list was held narrowed the layer too
    /// (``layerFiltersNarrowed``): the count is then of the matches that hold the words AND pass the
    /// filters, and saying "contain these words" alone would put the filters' removals down to the words.
    ///
    /// - Parameter base: The held Meaning list's size.
    /// - Returns: The clause.
    private func wordsInMatchesClauseWithFilters(base: Int) -> String {
        if base == 1 {
            return loaded == 0
                ? String(localized: "search.count.wordsInMatches.single.none.filtered",
                         defaultValue: "Your closest match does not both contain these words and pass your filters")
                : String(localized: "search.count.wordsInMatches.single.filtered",
                         defaultValue: "Your closest match contains these words and passes your filters")
        }
        switch loaded {
        case 0:
            return String(format: String(localized: "search.count.wordsInMatches.none.filtered %@",
                                         defaultValue: "None of your %@ closest matches both contains these words and passes your filters"),
                          grouped(base))
        case 1:
            return String(format: String(localized: "search.count.wordsInMatches.one.filtered %@",
                                         defaultValue: "1 of your %@ closest matches contains these words and passes your filters"),
                          grouped(base))
        default:
            return String(format: String(localized: "search.count.wordsInMatches.filtered %@ %@",
                                         defaultValue: "%1$@ of your %2$@ closest matches contain these words and pass your filters"),
                          grouped(loaded), grouped(base))
        }
    }

    /// The results-count header — the line where the three-way collision lived.
    ///
    /// It read `"%lld results"` over the checklist-**filtered** count while the line beneath read
    /// `"Showing the first 1,000 results"` over the **fetched** count, so a filtered capped search
    /// rendered "987 results" directly above "Showing the first 1,000 results".
    ///
    /// Now every number is labelled, and only the numbers that mean something appear: an ordinary
    /// complete search still reads "412 results", because when nothing is hidden and nothing is
    /// truncated one number does mean one thing, and labelling it would be noise. The grammar
    /// follows macOS's existing `resultCountLabel` — "loaded", "total", "total unavailable" —
    /// rather than inventing a third dialect for the same facts.
    public var headerDescription: String {
        // The layered routes first. A layer that found nothing says what it looked in, which "No results" would not.
        // And its clause counts what was loaded, so what the checklist hides is said beside it, down to "0 shown":
        // finds that are all hidden are still finds.
        if let layered = layeredHeaderClause {
            guard hiddenByChecklist > 0 else { return layered }
            return [String(format: String(localized: "search.count.shown %@", defaultValue: "%@ shown"),
                           grouped(shown)),
                    layered].joined(separator: " · ")
        }
        if shown == 0 {
            return String(localized: "search.count.none", defaultValue: "No results")
        }
        // Before every keyword branch: none of them can describe this set. See ``isMeaningSearch``.
        if isMeaningSearch { return closestMatchesClause }
        if !didHitFetchLimit, hiddenByChecklist == 0 {
            // Inside a corpus that was itself a capped capture, a bare count is the very claim
            // this type exists to stop: the number is exact for the corpus and says nothing about
            // the question the corpus was an answer to. The corpus's own total is the honest
            // second figure — not this fetch's, which has none.
            if let clause = corpusCaptureClause {
                return String(format: String(
                    localized: "search.count.inTruncatedCorpus %@ %@",
                    defaultValue: "%1$@ in this corpus · %2$@"),
                    grouped(shown), clause)
            }
            return resultsPhrase(shown)
        }
        if !didHitFetchLimit {
            return String(format: String(localized: "search.count.shownOf %@ %@",
                                         defaultValue: "%1$@ shown of %2$@ results"),
                          grouped(shown), grouped(loaded))
        }
        var parts: [String] = []
        if hiddenByChecklist > 0 {
            parts.append(String(format: String(localized: "search.count.shown %@",
                                               defaultValue: "%@ shown"), grouped(shown)))
        }
        parts.append(String(format: String(localized: "search.count.loaded %@",
                                           defaultValue: "%@ loaded"), grouped(loaded)))
        parts.append(totalMatchCount.map {
            String(format: String(localized: "search.count.total %@",
                                  defaultValue: "%@ total"), grouped($0))
        } ?? String(localized: "search.count.total.unavailable",
                    defaultValue: "total unavailable"))
        return parts.joined(separator: " · ")
    }

    /// The advice under a truncated result set — advice only, with no number of its own.
    ///
    /// It used to carry `searchHardLimit`, which is what put a second unlabelled "results" count
    /// on screen. ``headerDescription`` states the numbers now, once, with labels.
    ///
    /// None for a keyword list ranked by a question (#1577 lane 2). It was cut where the keyword fetch was cut, and the
    /// field now holds the question, so advice to add keywords is not advice the reader can take there.
    public var overCapGuidance: String? {
        guard didHitFetchLimit else { return nil }
        if case .rankedByMeaning = route { return nil }
        return String(localized: "search.capped.guidance",
                      defaultValue: "Add more keywords or filters to see more specific results.")
    }

    // MARK: - Capture (the modal — states the whole chain)

    /// Why the captured set may not be the whole answer to the query.
    ///
    /// `nil` when the fetch did not hit its ceiling, because then the loaded set *is* every
    /// matching document and a caveat would be noise.
    ///
    /// This is the one place in the app where getting it wrong becomes a wrong published claim:
    /// a working corpus is durable, synced, and cited, and the same query captured on an iPhone
    /// and a Mac at the same instant against the same index yields 1,000 keys and 7,500.
    ///
    /// **Never `nil` for a Meaning search** (#1598). Its list is not a match at all, so no count of rows makes it
    /// "every matching document". The sentence carries no number: the sheet's Documents row is one line above it.
    ///
    /// Each warning ends "Counts you take inside this corpus cover only these documents.", or "this document" where
    /// its first sentence speaks of one (row 1.1's copy pass, answer 420).
    public var captureTruncationWarning: String? {
        if isMeaningSearch {
            // The capture is of what is shown, so the number agrees with that (#1683: a list of one
            // read "These documents").
            return shown == 1
                ? String(localized: "corpus.save.meaning.one",
                         defaultValue: "This document is the closest match a Meaning search found, not every document on your subject. Counts you take inside this corpus cover only this document.")
                : String(localized: "corpus.save.meaning",
                         defaultValue: "These documents are the closest matches a Meaning search found, not every document on your subject. Counts you take inside this corpus cover only these documents.")
        }
        // Never `nil` for words found in a Meaning list either: they are some of that list (#1577 lane 2).
        if case .wordsInMatches = route {
            // The capture is of what is shown, so the number agrees with that.
            return shown == 1
                ? String(localized: "corpus.save.wordsInMatches.one",
                         defaultValue: "This document is the one among a Meaning search’s closest matches that contains your words, not every document that contains them. Counts you take inside this corpus cover only this document.")
                : String(localized: "corpus.save.wordsInMatches",
                         defaultValue: "These documents are the ones among a Meaning search’s closest matches that contain your words, not every document that contains them. Counts you take inside this corpus cover only these documents.")
        }
        guard didHitFetchLimit else { return nil }
        // The closest of a whole match, not its highest-scoring rows (#1577 lane 6), counted from what the ranking
        // ranked: the rows listed after the closest, which it could not rank, are not the closest of anything.
        if case .rankedByMeaning(let unranked, let wholeMatch?) = route {
            // Nothing ranked: the rows are the list's own inside the set, which are the highest-scoring of the set by
            // the keyword engine's measure, since any document of the set the list did not hold scored below them all.
            guard wholeMatch.closest > 0 else { return highestScoringWarning(of: wholeMatch.size) }
            guard unranked > 0 else {
                return wholeMatch.closest == 1
                    ? String(format: String(
                        localized: "corpus.save.rankedWholeMatch.one %@",
                        defaultValue: "This document is the closest to your question of %@ matching documents, not all of them. Counts you take inside this corpus cover only this document."),
                        grouped(wholeMatch.size))
                    : String(format: String(
                        localized: "corpus.save.rankedWholeMatch %@ %@",
                        defaultValue: "These %1$@ documents are the closest to your question of %2$@ matching documents, not all of them. Counts you take inside this corpus cover only these documents."),
                        grouped(wholeMatch.closest), grouped(wholeMatch.size))
            }
            return String(format: String(
                localized: "corpus.save.rankedWholeMatch.unranked %@ %@ %@ %@",
                defaultValue: "These %1$@ documents are the %2$@ closest to your question of %3$@ matching documents, and %4$@ that it could not rank. Counts you take inside this corpus cover only these documents."),
                grouped(loaded), grouped(wholeMatch.closest), grouped(wholeMatch.size), grouped(unranked))
        }
        if let totalMatchCount { return highestScoringWarning(of: totalMatchCount) }
        return String(format: String(
            localized: "corpus.save.truncated.unknown %@",
            defaultValue: "These %@ documents are the highest-scoring of a larger match, not all of it. Counts you take inside this corpus cover only these documents."),
            grouped(loaded))
    }

    /// "These 1,000 documents are the highest-scoring of 35,275 matching documents": the warning over a keyword list
    /// cut at its ceiling, and over a ranking of a whole match that could rank none of it, whose rows are then the
    /// list's own (#1577 lane 6).
    ///
    /// - Parameter total: The documents the rows are the highest-scoring of.
    /// - Returns: The warning.
    private func highestScoringWarning(of total: Int) -> String {
        String(format: String(
            localized: "corpus.save.truncated.total %@ %@",
            defaultValue: "These %1$@ documents are the highest-scoring of %2$@ matching documents. Counts you take inside this corpus cover only these documents."),
            grouped(loaded), grouped(total))
    }

    /// " — the highest-scoring 1,000 of 35,275 matches": the record's clause for the rows of
    /// ``highestScoringWarning(of:)``.
    ///
    /// - Parameter total: The documents the rows are the highest-scoring of.
    /// - Returns: The clause, with its leading dash.
    private func highestScoringClause(of total: Int) -> String {
        Self.highestScoringClause(kept: loaded, of: total, locale: locale)
    }

    /// The same clause for a saved search that finds more than a corpus holds (row L195, `WorkingCorpusSetSave`).
    ///
    /// - Parameters:
    ///   - kept: The documents kept.
    ///   - total: The documents they are the highest-scoring of.
    ///   - locale: The locale that groups the counts.
    /// - Returns: The clause, with its leading dash.
    static func highestScoringClause(kept: Int, of total: Int, locale: Locale) -> String {
        String(format: String(
            localized: "corpus.save.source.truncated.total %@ %@",
            defaultValue: " — the highest-scoring %1$@ of %2$@ matches"),
            kept.formatted(.number.locale(locale)), total.formatted(.number.locale(locale)))
    }

    /// What a set is, with what narrowed the search that found it beside it: “Search results (year 1945)”.
    ///
    /// - Parameters:
    ///   - description: What the set is.
    ///   - narrowing: The phrases (``narrowing(ofRowsSignedBy:route:askedOf:resources:locale:)``).
    /// - Returns: The description, as it was given where nothing narrowed the search.
    static func description(_ description: String, narrowedBy narrowing: [String]) -> String {
        guard !narrowing.isEmpty else { return description }
        return String(format: String(localized: "corpus.save.source.narrowed %@ %@", defaultValue: "%1$@ (%2$@)"),
                      description, narrowing.joined(separator: "; "))
    }

    /// What checklist mode is keeping out of the capture.
    ///
    /// The capture deliberately takes the checklist-filtered set — what you see is what you save —
    /// which is defensible and silent. Saying so at the moment of capture is what makes it a
    /// choice rather than a surprise.
    public var captureChecklistWarning: String? {
        guard capturedHiddenByChecklist > 0 else { return nil }
        // #1683: one hidden document read "1 reviewed documents".
        return CountCopy.phrase(
            capturedHiddenByChecklist,
            one: String(localized: "corpus.save.checklistHiding.one",
                        defaultValue: "Checklist Mode is hiding %@ reviewed document. It won’t be in this corpus."),
            many: String(localized: "corpus.save.checklistHiding %@",
                         defaultValue: "Checklist Mode is hiding %@ reviewed documents. They won’t be in this corpus."),
            locale: locale)
    }

    /// The provenance sentence stored on the corpus itself.
    ///
    /// Goes into `WorkingCorpus.sourceDescription`, an **existing** stored property — so the record
    /// becomes self-describing at zero CloudKit schema cost, which is what makes this affordable.
    /// A corpus read on another device, or a year later, carries its own truncation with it.
    ///
    /// A Meaning search names its engine instead of "Search results" (#1598), as a lasso reads "Semantic map
    /// selection" and a cluster "Semantic cluster, browsed": the screen it was saved from said "closest matches", and
    /// the record that outlives the screen has to say so too.
    public var captureProvenanceDescription: String {
        var description: String
        if isMeaningSearch {
            description = loaded == 1
                ? String(localized: "corpus.save.source.meaning.one",
                         defaultValue: "Meaning search — the closest match")
                : String(format: Self.meaningProvenance, grouped(loaded))
        } else if case .wordsInMatches(let base) = route {
            // Named for what it is, as a Meaning list is: the record outlives the screen that said so.
            // With the list's question where it is known (#1577 lane 4), so the record names both
            // layers: the words are the corpus's `sourceQuery`.
            if let label = layerBaseLabel {
                description = String(format: String(
                    localized: "corpus.save.source.wordsInMatches.within %@ %@ %@",
                    defaultValue: "Words found in a Meaning search’s closest matches to %3$@ — %1$@ of %2$@"),
                    grouped(loaded), grouped(base), label)
            } else {
                description = String(format: String(
                    localized: "corpus.save.source.wordsInMatches %@ %@",
                    defaultValue: "Words found in a Meaning search’s closest matches — %1$@ of %2$@"),
                    grouped(loaded), grouped(base))
            }
        } else if case .rankedByMeaning = route {
            // A corpus stores a set and not an order, but the record says the list was ranked, and what
            // it was a list of: the question is the corpus's `sourceQuery` (#1577 lane 4). The comma goes inside a
            // query's quotation marks (the owner's answer 738); a browse's name comes without any.
            description = layerBaseLabel.map {
                SemanticMapPlateScope.insideQuotes(String(format: String(
                    localized: "corpus.save.source.rankedByMeaning %@",
                    defaultValue: "Search results for %@, ranked by a question"), $0))
            } ?? String(localized: "corpus.save.source.rankedByMeaning.unlabelled",
                        defaultValue: "Search results, ranked by a question")
        } else {
            // A keyword list: a corpus stores a set and not an order.
            description = String(localized: "corpus.save.source.search", defaultValue: "Search results")
        }
        // What narrowed the list, beside what it is (#1758): after a Meaning search's count, so
        // that the record still begins as `isMeaningCaptureProvenance(_:)` reads it.
        description = Self.description(description, narrowedBy: narrowing)
        if didHitFetchLimit, case .rankedByMeaning(let unranked, let wholeMatch?) = route {
            // The closest of a whole match, which is not the highest-scoring slice of it (#1577 lane 6), counted as
            // the warning counts them.
            if wholeMatch.closest == 0 {
                description += highestScoringClause(of: wholeMatch.size)
            } else if unranked > 0 {
                description += String(format: String(
                    localized: "corpus.save.source.rankedWholeMatch.unranked %@ %@ %@",
                    defaultValue: " — the closest %1$@ of %2$@ matches, and %3$@ not ranked"),
                    grouped(wholeMatch.closest), grouped(wholeMatch.size), grouped(unranked))
            } else {
                description += String(format: String(
                    localized: "corpus.save.source.rankedWholeMatch %@ %@",
                    defaultValue: " — the closest %1$@ of %2$@ matches"),
                    grouped(wholeMatch.closest), grouped(wholeMatch.size))
            }
        } else if didHitFetchLimit {
            if let totalMatchCount {
                description += highestScoringClause(of: totalMatchCount)
            } else {
                description += String(format: String(
                    localized: "corpus.save.source.truncated.unknown %@",
                    defaultValue: " — the highest-scoring %@ of a larger match"),
                    grouped(loaded))
            }
        }
        if capturedHiddenByChecklist > 0 {
            // #1683: one excluded document read "1 reviewed documents".
            description += CountCopy.phrase(
                capturedHiddenByChecklist,
                one: String(localized: "corpus.save.source.checklist.one",
                            defaultValue: "; %@ reviewed document excluded"),
                many: String(localized: "corpus.save.source.checklist %@",
                             defaultValue: "; %@ reviewed documents excluded"),
                locale: locale)
        }
        return description
    }

    /// What narrowed a list beyond its words, from the scope signature of the filters its rows were
    /// found under (`SearchScopeSignature.signature(for:)`), as ``narrowing`` holds it (#1758).
    ///
    /// In the method appendix's words for a search's scope (`SearchScopeSignature.describe(_:)`), so a
    /// corpus and the trail's row for the search it came from describe one scope alike: "year 1945",
    /// "dated January 1, 1945, to December 31, 1945", "editorial notes only", "filtered to one person". The fields searched
    /// are said only when they are not every field, since every field narrows nothing. And two phrases are
    /// the capture's own: a set of volumes or of documents (an applied working corpus, a project's
    /// History) is "within 12 volumes" or "within a set of 312 documents", where the appendix's bare
    /// "12 volumes" and "312 documents" would read, after "Search results", as counts of the corpus
    /// itself, and its "1 volumes" has no singular. Like the appendix it names no person and no volume,
    /// which the signature keeps as digests.
    ///
    /// **A Meaning list is described as the log describes it** (the owner's answer 833), from the same signature, since the
    /// rows' filters are signed one way whatever the engine: by its filters alone, and by how far they reached. Until
    /// 1.1.1 it was described as a keyword list, so a corpus saved from one named the fields a keyword search looks in, which
    /// a Meaning search reads none of. A ranking of a held list keeps the words of the keyword list it ranked.
    ///
    /// The app's overload with no `resources` or `locale` passes its bundled data files and the reader's locale
    /// (`ResultSetScope+App.swift`).
    ///
    /// - Parameters:
    ///   - signature: The rows' filter signature, or `nil` when no rows have arrived.
    ///   - route: The route that produced the rows.
    ///   - askedOf: How many of a Meaning search's closest matches the filters were applied to, where the ranking held more
    ///     (`SemanticSearchBackend.Disclosure.filtersAskedOf`). Read for a Meaning list alone.
    ///   - resources: The host's data files, whose subject vocabulary names a `subj=` part
    ///     (`SearchScopeSignature.describe(_:resources:locale:)`).
    ///   - locale: The locale that formats the appendix's counts and its list of fields.
    /// - Returns: The phrases, in the appendix's order with the sets last, or none when nothing narrowed
    ///   the list or the signature does not decode.
    public static func narrowing(ofRowsSignedBy signature: String?, route: ExecutedSearchRoute, askedOf: Int?,
                                 resources: IndexingResources, locale: Locale) -> [String] {
        guard let signature else { return [] }
        var parts: [String: String] = [:]
        for part in signature.split(separator: ";") {
            guard let split = part.firstIndex(of: "=") else { return [] }
            parts[String(part[..<split])] = String(part[part.index(after: split)...])
        }
        /// A set the signature counts (`count/digest`), which this says in its own words.
        func counted(_ key: String) -> Int? {
            guard let component = parts[key], let slash = component.firstIndex(of: "/") else { return nil }
            return Int(component[..<slash])
        }
        let volumes = counted("vols")
        let documents = counted("docs")
        // The appendix's phrases with those two left out ("none" is no set).
        var phrases: [String]
        if route == .meaning {
            // What narrows no Meaning list, and so is in no key the log has for one: what became of front matter, which a
            // Meaning search never finds, the retired subject tags, and an empty set of volumes.
            for part in ["front", "edfront", "stags"] { parts[part] = nil }
            if volumes != nil || parts["vols"] == "empty" { parts["vols"] = nil }
            phrases = SearchScopeSignature.meaningFilterPhrases(parts, resources: resources, locale: locale)
        } else {
            let others = signature.split(separator: ";").map { part -> String in
                if part.hasPrefix("vols="), volumes != nil { return "vols=none" }
                if part.hasPrefix("docs="), documents != nil { return "docs=none" }
                return String(part)
            }.joined(separator: ";")
            guard let described = SearchScopeSignature.describe(others, resources: resources, locale: locale),
                  !described.isEmpty else { return [] }
            phrases = described
            if ["text", "summ", "notes", "front"].allSatisfy({ parts[$0] == "1" }) {
                phrases.removeFirst()
            }
        }
        if let volumes {
            phrases.append(CountCopy.phrase(
                volumes,
                one: String(localized: "corpus.save.narrowing.volumes.one", defaultValue: "within %@ volume"),
                many: String(localized: "corpus.save.narrowing.volumes %@", defaultValue: "within %@ volumes"),
                locale: locale))
        }
        // After the filters, the volumes among them, and before the set, which was ranked and is no filter.
        if route == .meaning, !phrases.isEmpty, let askedOf {
            phrases.append(SearchScopeSignature.askedOfPhrase(askedOf, locale: locale))
        }
        if let documents {
            phrases.append(CountCopy.phrase(
                documents,
                one: String(localized: "corpus.save.narrowing.documents.one",
                            defaultValue: "within a set of %@ document"),
                many: String(localized: "corpus.save.narrowing.documents %@",
                             defaultValue: "within a set of %@ documents"),
                locale: locale))
        }
        return phrases
    }

    /// A Meaning search's provenance sentence, with `%@` where the count of its closest matches goes: FRUSCoreKit's
    /// `WorkingCorpusProvenance.meaningSearch` since S17b (FRUS Explorer Light), which reads it back.
    private static var meaningProvenance: String {
        WorkingCorpusProvenance.meaningSearch
    }

    /// Whether `description` is the provenance ``captureProvenanceDescription`` stores for a Meaning search (#1688).
    ///
    /// A corpus records no route, and a field for one would be a CloudKit schema change, so the sentence the capture
    /// stored is what says the set was a Meaning search's. Both of its forms, "Meaning search — the 100 closest
    /// matches" and "Meaning search — the closest match", begin with the words the plural form prints before its
    /// count, and no other capture's sentence does: a keyword list's is "Search results", words found in a Meaning
    /// list's "Words found in…", a lasso's and a cluster's the semantic map's. A corpus saved from a Meaning list
    /// before #1598 was recorded as "Search results" and is not recognised, since nothing on its record tells it
    /// from a keyword capture.
    ///
    /// FRUSCoreKit's `WorkingCorpusProvenance.isMeaningCapture(_:)` since S17b (FRUS Explorer Light), so the web
    /// edition's method appendix reads a corpus's provenance by the same rule.
    ///
    /// - Parameter description: `WorkingCorpus.sourceDescription`.
    /// - Returns: `true` for a Meaning search's provenance.
    public static func isMeaningCaptureProvenance(_ description: String?) -> Bool {
        WorkingCorpusProvenance.isMeaningCapture(description)
    }

    /// What a capture of these results stores as `WorkingCorpus.wasTruncatedAtCapture`.
    ///
    /// ``isPartialEvidence``, and not ``didHitFetchLimit``, for a keyword search: a capture made inside a corpus that
    /// was itself cut short is partial for a reason this fetch cannot see.
    ///
    /// **Always `true` for a Meaning search** (#1598). The stored flag has two recorded values, and `false` reads back
    /// as `WorkingCorpus.CaptureTruncation.complete`, "the capture was every matching document", which a ranking's
    /// nearest documents are not. `true` with no total is the value every reader of the flag already treats with care:
    /// the corpus lists and the method appendix print a line under the corpus, and a search run inside the corpus is
    /// captioned as partial evidence. Since #1688 that line names a Meaning search's closest matches, in grey
    /// (``isMeaningCaptureProvenance(_:)``), where a keyword capture cut short gets the amber one.
    ///
    /// Words found inside a Meaning list are partial too, through ``isPartialEvidence``. A keyword list reordered by a
    /// question is as whole as the keyword fetch was.
    public var isCapturePartial: Bool { isMeaningSearch || isPartialEvidence }

    // MARK: - Panels (state only their own narrowing — never restate the cap)

    /// The concordance's occurrence count, qualified by the set it came from.
    ///
    /// A bare "214 occurrences" travels out of context in a screenshot or a quotation, with nothing
    /// to say that 214 came from twenty-five documents rather than a thousand. Unqualified when
    /// there is only one page, where "on this page" would be a distinction without a difference.
    public func concordanceCountDescription(occurrences: Int) -> String {
        guard !isSinglePage else {
            return String(format: String(localized: "search.kwic.count %@",
                                         defaultValue: "%@ occurrences"), grouped(occurrences))
        }
        return String(format: String(
            localized: "search.kwic.count.paged %@ %@",
            defaultValue: "%1$@ occurrences in the %2$@ documents on this page"),
            grouped(occurrences), grouped(documentsOnPage))
    }

    /// The note under Collocates: what the collocation measured over and how much of it the scan read, then which results
    /// those are where the search was cut or kept its rows for their words, and the documents Checklist Mode left out.
    ///
    /// The count follows the scope's opening clause after a colon, as the owner worded the note over a search that loaded
    /// every match (row *1.1's copy pass*, answer 414): "Measured over every result this search loaded, which is every
    /// matching document: 1,268 occurrences of your terms, in 409 documents that had indexed text." A cut search and
    /// words found in a Meaning list take the count in the same place and say which results those are after it, so no
    /// sentence opens on a count's digits (rule 19, answer 400).
    ///
    /// Names **no count of results**: on macOS the over-cap advisory sits two lines above with the loaded and total
    /// figures, and the sort bar's result count is a third. The distinction this draws, the whole loaded set and not the
    /// page, is the one nothing else on screen states.
    ///
    /// - Parameters:
    ///   - occurrences: The occurrences the windows centred on (`CollocationResult.anchorCount`).
    ///   - documents: The documents that had indexed text (`CollocationResult.documentsScanned`).
    /// - Returns: The note's first sentences.
    public func collocationNote(occurrences: Int, documents: Int) -> String {
        let counted = CollocationCaveatCopy.counted(occurrences: occurrences, documents: documents, locale: locale)
        var note: String
        if case .wordsInMatches = route {
            // Not "the highest-scoring matches": these rows were chosen by a question, and kept for their words.
            note = String(format: String(localized: "search.collocation.caveat.measured.wordsInMatches %@",
                                         defaultValue: "Measured over every result this search loaded, not the page on screen: %@. Those are the closest matches that contain your words, not every document that contains them."),
                          counted)
        } else if isPartialEvidence {
            note = String(format: String(localized: "search.collocation.caveat.measured.capped %@",
                                         defaultValue: "Measured over every result this search loaded, not the page on screen: %@. Those are the highest-scoring matches, not a sample of all of them."),
                          counted)
        } else {
            note = String(format: String(localized: "search.collocation.caveat.measured.complete %@",
                                         defaultValue: "Measured over every result this search loaded, which is every matching document: %@."),
                          counted)
        }
        if hiddenByChecklist > 0 {
            // #1683: one excluded document read "1 reviewed documents are excluded."
            note += CountCopy.phrase(
                hiddenByChecklist,
                one: String(localized: "search.collocation.caveat.scope.checklist.one",
                            defaultValue: " %@ reviewed document is excluded."),
                many: String(localized: "search.collocation.caveat.scope.checklist %@",
                             defaultValue: " %@ reviewed documents are excluded."),
                locale: locale)
        }
        return note
    }

    /// That the timeline's **shape** is skewed, not merely its size.
    ///
    /// The highest-value sentence here, and it appears nowhere in the app today. Every other capped
    /// surface reports a number a reader can mentally discount. A timeline is read as a
    /// distribution, and a BM25 top-1,000 is not date-neutral — so a caveat about *size* cannot
    /// correct a *shape*. `nil` when the fetch did not hit its ceiling: an uncapped "plotting all
    /// 412 results" caption is chrome carrying no information.
    ///
    /// Words found in a Meaning list have a caption of their own (#1577 lane 2): they are not the highest-scoring of a
    /// larger keyword match, they are the rows of a ranking that hold the words.
    public var timelineBiasCaption: String? {
        guard isPartialEvidence else { return nil }
        if case .wordsInMatches = route {
            return String(localized: "search.timeline.bias.wordsInMatches",
                          defaultValue: "These are the closest matches that contain your words, not a sample across time, so the whole match may fall differently over the years.")
        }
        return String(localized: "search.timeline.bias",
                      defaultValue: "These are the highest-scoring matches, not a sample across time, so the whole match may fall differently over the years.")
    }
}

// MARK: - SearchFinishAnnouncement

/// What VoiceOver hears when a search finishes, on iPhone, iPad and the Mac (the review's A11Y-2).
///
/// Until A11Y-2 a finished search was announced only inside a held list (#1577 lanes 4 and 5), so a VoiceOver
/// reader heard nothing when a list arrived or came back empty. Every search runs on the reader's own act (a
/// submitted field, a filter, a facet, a chip), so saying each one's outcome adds no noise. A search that fails says
/// its error, which both hosts announce as the error appears, since a refused query finishes no search.
///
/// Version history:
///   1.0 — #1918 (L18, A11Y-2): initial implementation
///   1.1 — #1918 (L18, A11Y-2 follow-up): a Meaning search that found no rows says the model's offer or the heading
///          over its matches beyond the library, where the screen shows them, not "No results"
///   1.2 — 2026-12-09 (row Copy-6m): moved into FRUSCoreKit with `ResultSetScope`; it reads the notice's headline, the
///          model's offer and the beyond-library heading from the kit, and takes the platform the headline is for
public enum SearchFinishAnnouncement {

    /// The words for a finished search that did not fail: what the screen then shows at its head.
    ///
    /// - Parameters:
    ///   - header: What the results header says of the rows (`ResultSetScope.headerDescription`): "412 results",
    ///     "No results", a layer's own sentence.
    ///   - rowsFound: How many rows the search found.
    ///   - beyondLibrary: How many Meaning matches it found in volumes not on this device.
    ///   - needsModel: Whether a Meaning search could not run for want of its model.
    ///   - emptyLibrary: Why the empty-library notice stands in for the zero-result state, or `nil` when it does not
    ///     (HCD-4).
    ///   - platform: The app the notice's headline is for: the one this build runs on unless a test passes one.
    /// - Returns: The notice's headline where it is shown; for a search that found no rows, the model's offer where
    ///   the screen shows it, or the heading over the matches beyond the library; the header's words otherwise.
    public static func text(header: String, rowsFound: Int, beyondLibrary: Int, needsModel: Bool,
                            emptyLibrary: EmptyLibraryCopy.Reason?, platform: ScreenPlatform = .current) -> String {
        if let emptyLibrary { return EmptyLibraryCopy.title(for: emptyLibrary, platform: platform) }
        guard rowsFound == 0 else { return header }
        if needsModel { return SemanticModelOfferCopy.offerText(followsKeywordSearch: false) }
        if beyondLibrary > 0 { return SemanticModeStripCopy.beyondHeader(count: beyondLibrary) }
        return header
    }
}
