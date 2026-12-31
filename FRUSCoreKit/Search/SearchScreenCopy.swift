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
#if canImport(FTS5Store)
import FTS5Store
#endif

// MARK: - ScreenPlatform

/// Which app a screen's sentence is for, where iPhone and iPad say one thing and the Mac another (row Copy-6m).
///
/// A sentence the kit builds for a screen chooses no platform itself: the host passes ``current``, so one run can
/// print both platforms' words, which a screen's proof under `Docs/EditableContent/Proofs/` does.
///
/// Version history:
///   1.0 — 2026-12-09 (row Copy-6m): initial implementation
public enum ScreenPlatform: Sendable, CaseIterable {
    /// iPhone and iPad.
    case iOS
    /// The Mac.
    case macOS

    /// The platform this build runs on: the Mac's on macOS, iPhone and iPad's everywhere else.
    public static var current: ScreenPlatform {
        #if os(macOS)
        .macOS
        #else
        .iOS
        #endif
    }
}

// MARK: - EmptyLibraryCopy

/// What a search shows, and the Subseries list filtered to downloaded volumes, while no volume on the device can be
/// searched or listed: the library is the cause, not the words (the review's HCD-4, with IPA-1 and MAC-12).
///
/// The sentences of the app's `EmptyLibraryNotice`, which forwards to these.
///
/// Version history:
///   1.0 — #1918 (L18, HCD-4): initial implementation, as `EmptyLibraryNotice`'s statics
///   1.1 — 2026-12-09 (row Copy-6m): moved into FRUSCoreKit unchanged, each platform's words chosen by a
///         ``ScreenPlatform`` the host passes
public enum EmptyLibraryCopy {

    /// Why nothing can be searched or listed.
    public enum Reason: Equatable, Sendable {
        /// No volume is on the device, and none is on its way.
        case noVolumes
        /// Volumes are downloading or being indexed, and none is ready yet.
        case preparing
    }

    /// Where the notice is shown, which decides what its sentence says the library is for.
    public enum Context: Equatable, Sendable {
        /// A search that found nothing.
        case search
        /// The Subseries list, filtered to downloaded volumes.
        case browse
    }

    /// The reason a search over `indexedVolumeCount` volumes finds nothing because of the library, or `nil` when
    /// some volume is indexed and the search's own words and filters are what found nothing.
    ///
    /// - Parameters:
    ///   - indexedVolumeCount: How many volumes the index holds.
    ///   - isPreparing: Whether volumes are downloading or being indexed.
    /// - Returns: The reason, or `nil`.
    public static func reason(indexedVolumeCount: Int, isPreparing: Bool) -> Reason? {
        guard indexedVolumeCount == 0 else { return nil }
        return isPreparing ? .preparing : .noVolumes
    }

    /// The notice's headline, which a finished search also says to VoiceOver (A11Y-2).
    ///
    /// - Parameters:
    ///   - reason: Why nothing can be searched or listed.
    ///   - platform: The app the words are for.
    /// - Returns: The headline.
    public static func title(for reason: Reason, platform: ScreenPlatform = .current) -> String {
        switch reason {
        case .noVolumes:
            switch platform {
            case .macOS:
                return String(localized: "library.empty.title.mac", defaultValue: "No volumes on this Mac yet")
            case .iOS:
                return String(localized: "library.empty.title", defaultValue: "No volumes on this device yet")
            }
        case .preparing:
            return String(localized: "library.preparing.title", defaultValue: "No volumes ready yet")
        }
    }

    /// The sentence under the headline.
    ///
    /// - Parameters:
    ///   - reason: Why nothing can be searched or listed.
    ///   - context: Where the notice is shown.
    ///   - platform: The app the words are for.
    /// - Returns: The sentence.
    public static func detail(for reason: Reason, in context: Context,
                              platform: ScreenPlatform = .current) -> String {
        switch (reason, context) {
        case (.noVolumes, .search):
            switch platform {
            case .macOS:
                return String(localized: "library.empty.search.mac",
                              defaultValue: "Search reads only the volumes downloaded to this Mac, so it can’t find anything yet. Download some, and search them here.")
            case .iOS:
                return String(localized: "library.empty.search",
                              defaultValue: "Search reads only the volumes downloaded to this device, so it can’t find anything yet. Download some, and search them here.")
            }
        case (.noVolumes, .browse):
            return String(localized: "library.empty.browse",
                          defaultValue: "This list shows downloaded volumes only, and none is downloaded yet. Download some, or show every volume in the series.")
        case (.preparing, .search):
            return String(localized: "library.preparing.search",
                          defaultValue: "Search finds the volumes you’re downloading once each one is indexed.")
        case (.preparing, .browse):
            return String(localized: "library.preparing.browse",
                          defaultValue: "The volumes you’re downloading appear here as each one arrives.")
        }
    }
}

// MARK: - MacResultCountCopy

/// The count line over the Mac's search results, with the tooltip of its over-cap mark and the clause it adds while
/// Facets has narrowed the search.
///
/// The two search surfaces do not share a count line: iPhone and iPad render `ResultSetScope.headerDescription`, and
/// the Mac renders this, its own settled "loaded · total" grammar with page ranges, because the Mac holds a real
/// whole-query count. Where the two must not word one fact differently, this reads the scope's own clause: a layer's
/// header, a Meaning search's closest matches and a capped corpus's capture.
///
/// The sentences of the app's `SearchSheet.resultCountLabel`, which reads them here.
///
/// Version history:
///   1.0 — 2026-12-09 (row Copy-6m): moved into FRUSCoreKit unchanged from `SearchSheet.resultCountLabel`
///   1.1 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`, and a
///      verb or pronoun a count governs agrees with it (the owner's answer 668)
///   1.2 — 2026-12-21 (row L169, the owner's answer 728): the tooltip says how many results the app loaded, where it said
///      it was showing them: Checklist Mode can leave fewer on screen
public enum MacResultCountCopy {

    /// The count line.
    ///
    /// - Parameters:
    ///   - scope: The results' scope.
    ///   - loaded: How many results are shown: the checklist's count while Checklist Mode is on, else the fetched set.
    ///   - total: The whole query's count, or `nil` when the concurrent count did not come back.
    ///   - firstShown: The number of the first row on the page.
    ///   - lastShown: The number of the last row on the page.
    ///   - pageSize: How many rows a page holds.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The line.
    public static func countLine(scope: ResultSetScope, loaded: Int, total: Int?, firstShown start: Int,
                                 lastShown end: Int, pageSize: Int,
                                 locale: Locale = .autoupdatingCurrent) -> String {
        // Inside a corpus that was itself a capped capture, BOTH `loaded` and `total` describe
        // the corpus-scoped query — so the ordinary "267 loaded · 267 total" reads as a complete
        // set, which is the claim #607 removed on iOS and left standing here. The corpus branch
        // drops both figures rather than qualifying them: neither is the denominator a reader
        // would want, and the corpus's own capture total is.
        let corpusClause = scope.corpusCaptureClause
        if scope.route.isLayer {
            // The layers' sentences, shared with iPhone and iPad (#1577 lane 5).
            return scope.headerDescription
        } else if loaded == 0 {
            return String(localized: "No results")
        } else if let corpusClause, loaded <= pageSize {
            return String(localized: "\(loaded.formatted(.number.locale(locale))) in this corpus · \(corpusClause)")
        } else if let corpusClause {
            return String(localized: "\(start.formatted(.number.locale(locale)))–\(end.formatted(.number.locale(locale))) of \(loaded.formatted(.number.locale(locale))) in this corpus · \(corpusClause)")
        } else if let total, loaded >= total, loaded <= pageSize {
            // Every match loaded, on one page: the count, once (row Copy-6m; it read "18 of 18 results").
            return CountCopy.phrase(total,
                                    one: String(localized: "search.count.one", defaultValue: "1 result"),
                                    many: String(localized: "search.count %@", defaultValue: "%@ results"),
                                    locale: locale)
        } else if let total, loaded >= total {
            // Every match loaded, over pages: the page and the count, once (row Copy-6m; it read
            // "1–20 of 412 loaded · 412 total").
            return String(format: String(localized: "search.count.page %1$@ %2$@ %3$@",
                                         defaultValue: "%1$@–%2$@ of %3$@ results"),
                          start.formatted(.number.locale(locale)), end.formatted(.number.locale(locale)),
                          total.formatted(.number.locale(locale)))
        } else if let total, loaded <= pageSize {
            return String(format: String(localized: "search.count.ofTotal %1$@ %2$@",
                                         defaultValue: "%1$@ of %2$@ results"),
                          loaded.formatted(.number.locale(locale)), total.formatted(.number.locale(locale)))
        } else if let total {
            return String(localized: "\(start.formatted(.number.locale(locale)))–\(end.formatted(.number.locale(locale))) of \(loaded.formatted(.number.locale(locale))) loaded · \(total.formatted(.number.locale(locale))) total")
        } else if scope.isMeaningSearch, loaded <= pageSize {
            // A similarity search has no total to be unavailable — see
            // `ResultSetScope.isMeaningSearch`. The clause is shared with iOS so the two
            // platforms cannot word the same fact differently.
            return scope.closestMatchesClause
        } else if scope.isMeaningSearch {
            return String(localized: "\(start.formatted(.number.locale(locale)))–\(end.formatted(.number.locale(locale))) of \(scope.closestMatchesClause)")
        } else if loaded <= pageSize {
            return String(localized: "\(loaded.formatted(.number.locale(locale))) loaded · total unavailable")
        } else {
            return String(localized: "\(start.formatted(.number.locale(locale)))–\(end.formatted(.number.locale(locale))) of \(loaded.formatted(.number.locale(locale))) loaded · total unavailable")
        }
    }

    /// "· narrowed from N" (R-1), which the Mac shows after the count line only while the facet panel is open, because
    /// that is when the pre-narrowing figure is on screen to be narrowed *from*.
    ///
    /// - Parameters:
    ///   - count: The count before Facets narrowed the search.
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    /// - Returns: The clause.
    public static func narrowedFrom(_ count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        String(localized: "search.narrowedFrom",
               defaultValue: "· narrowed from \(count.formatted(.number.locale(locale)))")
    }

    /// The tooltip of the mark beside a count line whose fetch stopped at its ceiling.
    ///
    /// - Parameters:
    ///   - loaded: How many results the search loaded, whatever Checklist Mode leaves of them on screen.
    ///   - total: The whole query's count, or `nil` when it could not be counted.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The tooltip.
    public static func capTooltip(loaded: Int, total: Int?, locale: Locale = .autoupdatingCurrent) -> String {
        total.map {
            CountCopy.phrase(
                $0,
                one: String(localized: "search.cap.tooltip.one",
                            defaultValue: "The app loaded %2$@ of %1$@ match. Narrow your search with a date range, volume filter, or more specific terms to see every result."),
                many: String(localized: "search.cap.tooltip.many",
                             defaultValue: "The app loaded %2$@ of %1$@ matches. Narrow your search with a date range, volume filter, or more specific terms to see every result."),
                then: [loaded.formatted(.number.locale(locale))], locale: locale)
        } ?? CountCopy.phrase(
            loaded,
            one: String(localized: "search.cap.tooltip.unknownTotal.one",
                        defaultValue: "The app loaded the first %@ match. It couldn’t count the total, so there may be many more. Narrow your search with a date range, volume filter, or more specific terms."),
            many: String(localized: "search.cap.tooltip.unknownTotal.many",
                         defaultValue: "The app loaded the first %@ matches. It couldn’t count the total, so there may be many more. Narrow your search with a date range, volume filter, or more specific terms."),
            locale: locale)
    }
}

// MARK: - SearchScopeCopy

/// The chip over iPhone and iPad's results that says which volumes a search is scoped to.
///
/// The sentence of the app's `SearchView.volumeScopeLabel`, which reads it here.
///
/// Version history:
///   1.0 — 2026-12-09 (row Copy-6m): moved into FRUSCoreKit unchanged from `SearchView.volumeScopeLabel`
public enum SearchScopeCopy {

    /// The chip's label: the volume's title when the scope is one volume, otherwise a count of the volumes (the
    /// individually selected volumes and every volume in the selected subseries).
    ///
    /// - Parameters:
    ///   - volumeCount: How many volumes the scope holds.
    ///   - title: The one volume's title, read only when `volumeCount` is 1.
    /// - Returns: The label.
    public static func volumeScope(volumeCount: Int, title: String) -> String {
        if volumeCount == 1 {
            return String(format: String(localized: "search.volumeScope.single %@",
                                         defaultValue: "Scoped to %@"), title)
        }
        return String(format: String(localized: "search.volumeScope.multiple %@",
                                     defaultValue: "Scoped to %@"),
                      CountCopy.volumes(volumeCount))
    }
}

// MARK: - ZeroResultCopy

/// What a keyword search that found nothing says instead of "Try different keywords": the reason the query is empty
/// (Q-2b).
///
/// The sentences of the app's `QueryZeroResultView`, which reads them here.
///
/// Version history:
///   1.0 — Q-2b: initial implementation, in `QueryZeroResultView`
///   1.1 — #1918 (L18, HCD-4): the denominator line counts its volumes through `CountCopy`
///   1.2 — 2026-12-09 (row Copy-6m): moved into FRUSCoreKit unchanged
///   1.3 — L122: `explanation(for:)` reads what the decomposition counted, in place of `explanation(emptyTerms:hasOperands:)`,
///         whose empty list meant both "not yet counted" and "every term matches on its own"; it says nothing about the
///         terms before the count finishes, gives a one-term search its blame alone (`search.empty.onlyTerm`) and never
///         the combination sentence, and says nothing a failed count would have had to measure
///   1.4 — L129: ``exclusionsOnly`` is a property of its own, which the refusal of a query of exclusions alone shows
///         too (#2226); and ``denominator(for:hasTextTerms:indexedVolumeCount:locale:)`` gives the last line for the
///         scope a search ran over, naming what a filter or a working corpus left to search, or giving no line where the
///         sentence above already says it (#2223). Until then the last line counted every indexed volume whatever
///         narrowed the search
///   1.5 — 2026-12-21 (row L169, the owner's answer 738): the list of terms that match nothing has its commas inside
///         their quotation marks
public enum ZeroResultCopy {

    /// The view's heading.
    public static var title: String {
        String(localized: "search.empty.title", defaultValue: "No Results")
    }

    /// The sentence for a search of exclusions alone, the owner's (decision 753, answer 406): shown under the heading for
    /// a decomposition that holds nothing else, and by the refusal of such a query, which the search refuses before it
    /// runs (`SearchQueryRefusal.exclusionsOnly`, L129, #2226).
    public static var exclusionsOnly: String {
        String(localized: "search.empty.exclusionsOnly",
               defaultValue: "A search can’t run on exclusions alone. Add a term to search for.")
    }

    /// The sentence under the heading, from what the decomposition of the search on screen counted, or `nil` for none.
    ///
    /// Worded by the owner in row *1.1's copy pass* (answers 404 to 406), which settled L122's choices (decision 711) for
    /// these strings. The reader's terms are quoted as they typed them, and several are joined as a list.
    ///
    /// - Before that decomposition finishes (`nil`): no sentence. Nothing has counted the terms yet, and until L122 the
    ///   view said that each of them matches on its own (Copy-6m's census).
    /// - A search of filters alone: that no document passes all of them, and what the reader can change.
    /// - A search of exclusions alone: that a search needs a term to search for (``exclusionsOnly``). The search refuses
    ///   such a query before it runs, with the same sentence (`SearchQueryRefusal.exclusionsOnly`, L129), so this is for
    ///   a decomposition that holds nothing else.
    /// - One term that matches nothing on its own: that term, and, where the reader searched for another term and every
    ///   count came back, that each of the others matches documents on its own. Several: each of them.
    /// - Every term counted and none empty: in a search for two terms or more, that each matches documents on its own
    ///   but no document matches the whole query; in a search for one term beside exclusions, that every document it
    ///   matches also contains a term the reader excluded. A search for one term alone can't come to nothing when that
    ///   term matches, and a term whose count failed may match nothing, so neither is given a sentence.
    ///
    /// - Parameters:
    ///   - decomposition: What the decomposition of the search on screen counted, or `nil` before it finishes.
    ///   - locale: The locale that joins several terms as a list; the user's own unless a test passes one.
    /// - Returns: The sentence, or `nil` for none.
    public static func explanation(for decomposition: ZeroResultDecomposition?,
                                   locale: Locale = .autoupdatingCurrent) -> String? {
        guard let decomposition else { return nil }
        guard !decomposition.terms.isEmpty else {
            return String(localized: "search.empty.detail",
                          defaultValue: "No document passes all of your filters. Try changing or removing one.")
        }
        let searchedFor = decomposition.terms.filter { !$0.operand.isNegated }
        guard let onlyTerm = searchedFor.first else { return exclusionsOnly }
        let emptyTerms = decomposition.emptyOperands.map { quoted($0.text) }
        if let first = emptyTerms.first {
            if emptyTerms.count > 1 {
                // The list's commas go inside the quotation marks (the owner's answer 738).
                return String(localized: "search.empty.severalEmpty",
                              defaultValue: "\(SemanticMapPlateScope.quotedList(emptyTerms, locale: locale)) match no document in your current scope.")
            }
            // The others are cleared only where the reader searched for another term and every count came back.
            return searchedFor.count > 1 && decomposition.countedEveryTerm
                ? String(localized: "search.empty.oneEmpty",
                         defaultValue: "\(first) matches no document in your current scope. Each of the other terms you searched for matches documents on its own.")
                : String(localized: "search.empty.onlyTerm",
                         defaultValue: "\(first) matches no document in your current scope.")
        }
        guard decomposition.countedEveryTerm else { return nil }
        if searchedFor.count > 1 {
            return String(localized: "search.empty.combination",
                          defaultValue: "Each term you searched for matches documents on its own, but no document matches your whole query.")
        }
        // One term searched for, which matches, beside the exclusions that left nothing of it.
        guard decomposition.terms.count > 1 else { return nil }
        return String(localized: "search.empty.everyMatchExcluded",
                      defaultValue: "\(quoted(onlyTerm.operand.text)) matches documents on its own, but every one of them also contains a term you excluded.")
    }

    /// A term as the reader typed it, between quotation marks. A phrase's own marks are not part of its text
    /// (`ParsedOperand.text`), so it is quoted once.
    private static func quoted(_ term: String) -> String {
        "\u{201C}\(term)\u{201D}"
    }

    /// The last line for a search of everything indexed, which says what the zero counts (decision 754). A search with
    /// no volume indexed shows the empty-library notice (``EmptyLibraryCopy``) instead, so it never reads "0 volumes"
    /// here. A search that a filter or a working corpus narrowed reads
    /// ``denominator(for:hasTextTerms:indexedVolumeCount:locale:)``.
    ///
    /// - Parameters:
    ///   - indexedVolumeCount: How many volumes the index holds.
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    /// - Returns: The line.
    public static func denominator(indexedVolumeCount: Int, locale: Locale = .autoupdatingCurrent) -> String {
        String(format: String(localized: "search.empty.denominator %@",
                              defaultValue: "No results here means none in what you’ve indexed: the %@ on this device."),
               CountCopy.volumes(indexedVolumeCount, locale: locale))
    }

    /// The last line for the scope a search ran over, which says what the zero counts, or `nil` for no line (L129, #2223).
    ///
    /// Until L129 every search was given ``denominator(indexedVolumeCount:locale:)``, whose words decision 754 gave a
    /// search of everything indexed: *zog* limited to the 27 volumes of 1961 to 1963 read "No results here means none in
    /// what you’ve indexed: the 553 volumes on this device.", while 50 documents in the other volumes hold the word.
    ///
    /// - ``ZeroResultScope/everything``: decision 754's sentence, unchanged.
    /// - ``ZeroResultScope/volumes(searched:indexed:)``: the volumes searched, of those indexed.
    /// - ``ZeroResultScope/workingCorpus(name:)``, ``ZeroResultScope/collection(name:)`` and
    ///   ``ZeroResultScope/savedSearch(name:)``: the set, by its name.
    /// - ``ZeroResultScope/savedDocuments(count:)``: how many documents the search was saved with.
    /// - ``ZeroResultScope/workingCorpusNotIndexed(name:)``: that none of its volumes is indexed, and what to do, in the words
    ///   that Filters has for one.
    /// - ``ZeroResultScope/filters``: the documents that pass the reader's filters; and no line for a search of filters
    ///   alone, with no words, whose sentence above already says that no document passes all of them (decision 753).
    ///
    /// The three sentences for a narrowed search are L129's drafts, which the owner kept (answer 599).
    ///
    /// - Parameters:
    ///   - scope: What the search ran over (``ZeroResultScope/init(parameters:indexedVolumeIds:set:)``).
    ///   - hasTextTerms: Whether the search held text to match: a keyword, a phrase, a prefix or an exclusion
    ///     (`SearchParameters.hasTextTerms`). Without any, the search ran on its filters alone.
    ///   - indexedVolumeCount: How many volumes the index holds, for a search of everything.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The line, or `nil` for none.
    public static func denominator(for scope: ZeroResultScope, hasTextTerms: Bool, indexedVolumeCount: Int,
                                   locale: Locale = .autoupdatingCurrent) -> String? {
        switch scope {
        case .everything:
            return denominator(indexedVolumeCount: indexedVolumeCount, locale: locale)
        case .volumes(let searched, let indexed):
            return String(format: String(localized: "search.empty.denominator.volumes %@ %@",
                                         defaultValue: "No results here means none in what you searched: %1$@ of the %2$@ on this device."),
                          searched.formatted(.number.locale(locale)), CountCopy.volumes(indexed, locale: locale))
        case .workingCorpus(let name):
            // The name is the reader's, quoted; a period goes inside the closing mark, and none follows a name that ends
            // in a period, a question mark or an exclamation point (“Berlin, the blockade, etc.”, “Who Lost China?”).
            return SemanticMapPlateScope.insideQuotes(String(format: String(
                localized: "search.empty.denominator.workingCorpus %@",
                defaultValue: "No results here means none in what you searched: the working corpus “%@”."), name))
        case .collection(let name):
            return SemanticMapPlateScope.insideQuotes(String(format: String(
                localized: "search.empty.denominator.collection %@",
                defaultValue: "No results here means none in what you searched: the collection “%@”."), name))
        case .savedSearch(let name):
            return SemanticMapPlateScope.insideQuotes(String(format: String(
                localized: "search.empty.denominator.savedSearch %@",
                defaultValue: "No results here means none in what you searched: the saved search “%@”."), name))
        case .savedDocuments(let count):
            return CountCopy.phrase(
                count,
                one: String(localized: "search.empty.denominator.savedWith.one %@",
                            defaultValue: "No results here means none in what you searched: the %@ document saved with this search."),
                many: String(localized: "search.empty.denominator.savedWith %@",
                             defaultValue: "No results here means none in what you searched: the %@ documents saved with this search."),
                locale: locale)
        case .workingCorpusNotIndexed(let name):
            return DocumentSetCopy.noneIndexed(name)
        case .filters:
            guard hasTextTerms else { return nil }
            return String(localized: "search.empty.denominator.filters",
                          defaultValue: "No results here means none in what you searched: the documents that pass all of your filters.")
        }
    }
}

// MARK: - DeletedTagCopy

/// What a search says when it filters by a tag that has been deleted (L174, the owner's answers 787 and 811).
///
/// Tags combine with "and", so such a search finds nothing, and until L174 the filter read "1 tag" while the sentences
/// under *No Results* blamed the reader's words or their filters (``ZeroResultCopy``). A host decides which tags have been
/// deleted, since only its store knows (the app's `DeletedSearchTags`).
///
/// Version history:
///   1.0 — L174: initial implementation
public enum DeletedTagCopy {

    /// The filter's label over the results, or `nil` where no tag it holds has been deleted.
    ///
    /// - Parameters:
    ///   - chosen: How many tags the search filters by, the deleted ones among them.
    ///   - deleted: How many of them have been deleted.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: "Deleted tag", "2 deleted tags", or "2 tags, 1 deleted".
    public static func filterLabel(chosen: Int, deleted: Int, locale: Locale = .autoupdatingCurrent) -> String? {
        guard deleted > 0 else { return nil }
        guard deleted < chosen else {
            return CountCopy.phrase(deleted,
                                    one: String(localized: "search.deletedTag.filter.one", defaultValue: "Deleted tag"),
                                    many: String(localized: "search.deletedTag.filter.many",
                                                 defaultValue: "%@ deleted tags"),
                                    locale: locale)
        }
        // At least one is left beside the deleted ones, so the tags are never one here.
        return String(format: String(localized: "search.deletedTag.filter.some %@ %@",
                                     defaultValue: "%1$@ tags, %2$@ deleted"),
                      chosen.formatted(.number.locale(locale)), deleted.formatted(.number.locale(locale)))
    }

    /// The sentence under *No Results*, in place of both of ``ZeroResultCopy``'s, and of a Meaning search's own.
    ///
    /// - Parameters:
    ///   - deleted: How many of the search's tags have been deleted; at least one.
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    /// - Returns: The sentence.
    public static func emptyResult(deleted: Int, locale: Locale = .autoupdatingCurrent) -> String {
        CountCopy.phrase(deleted,
                         one: String(localized: "search.deletedTag.empty.one",
                                     defaultValue: "This search filters by a tag that has been deleted, here or on another device, so it finds nothing."),
                         many: String(localized: "search.deletedTag.empty.many",
                                      defaultValue: "This search filters by %@ tags that have been deleted, here or on another device, so it finds nothing."),
                         locale: locale)
    }

    /// The button under it, which runs the search again without them and leaves the saved search as it was saved.
    ///
    /// - Parameter deleted: How many of the search's tags have been deleted; at least one.
    /// - Returns: The button's title.
    public static func searchWithout(deleted: Int) -> String {
        CountCopy.phrase(deleted,
                         one: String(localized: "search.deletedTag.searchWithout.one", defaultValue: "Search Without It"),
                         many: String(localized: "search.deletedTag.searchWithout.many",
                                      defaultValue: "Search Without Them"))
    }
}

// MARK: - ZeroResultScope

/// What a keyword search that found nothing ran over, which the last line under *No Results* names (L129, #2223).
///
/// Read from the parameters that ran, never from the controls on screen, with the indexed volumes and the set the search ran
/// inside, whose name no parameter holds:
/// - ``everything``: nothing narrowed which documents were searched;
/// - ``volumes(searched:indexed:)``: a volume selection alone (volumes, a subseries, a volume scope, or a project's Focus
///   volumes) that holds some of the indexed volumes and not all of them;
/// - ``workingCorpus(name:)``, ``collection(name:)`` and ``savedSearch(name:)``: one of the reader's sets alone;
/// - ``savedDocuments(count:)`` and ``workingCorpusNotIndexed(name:)``: the documents a search was saved with, alone, and a
///   corpus it was saved inside, none of which is indexed here;
/// - ``filters``: anything else, or two of these at once. That is a date range, a set of years, a person, a subject area
///   or a subject, tags, the kind of document, front matter left out, a project's History scope or the documents its
///   Focus leaves out, and a volume selection that holds no indexed volume.
///
/// Not read, because each leaves which documents were searched as it was:
/// - the content scope (document text, summaries, research notes), which says where in a document the words are looked
///   for;
/// - `subjectTagIds`, inert since Session 09, and `projectId`, which chooses the tags a tag filter offers;
/// - the query's own exclusions, phrase and prefix, which are terms of the search.
///
/// A held list's documents gate the search as a working corpus does, but a search inside one that finds nothing shows the
/// held list's own empty state on both platforms (`SearchLayerEmptyState`), never *No Results*; a host passes no set then, so
/// the scope is ``filters``. It's that too inside documents that another search looked in, which have no record to name.
///
/// Version history:
///   1.0 — L129 (#2223): initial implementation
///   1.1 — 2026-12-30 (row L194, the owner's answer 1023): a collection and a saved search, which a chart and a word cloud
///          open Search inside
///   1.2 — 2026-12-31 (row L195, the owner's answer 1042): the documents a search was saved with, and a corpus with none indexed,
///          which a saved search now opens inside
public enum ZeroResultScope: Equatable, Sendable {
    /// Every indexed volume, with nothing narrowing which documents were searched.
    case everything
    /// Some of the indexed volumes and not all: `searched` of the `indexed`.
    case volumes(searched: Int, indexed: Int)
    /// The working corpus the search ran inside, by the name the reader gave it.
    case workingCorpus(name: String)
    /// The collection it ran inside.
    case collection(name: String)
    /// The saved search whose results it ran inside.
    case savedSearch(name: String)
    /// The documents that the search was saved with, where no corpus holds just those.
    case savedDocuments(count: Int)
    /// The working corpus the search was saved inside, where none of its documents is in a volume indexed here.
    case workingCorpusNotIndexed(name: String)
    /// The documents that pass the reader's filters: any other narrowing, or several at once.
    case filters

    /// The scope a search ran over.
    ///
    /// - Parameters:
    ///   - parameters: The parameters that ran: the host's submitted parameters, never the live ones.
    ///   - indexedVolumeIds: The volumes the index holds.
    ///   - set: The set the search ran inside, only where it is the one thing that gates the search's documents: `nil`
    ///     when there is none, and when a project's History or Focus scope or a held list gates them as well. A set with no
    ///     document gate in `parameters` is not read.
    public init(parameters: SearchParameters, indexedVolumeIds: Set<String>, set: NamedDocumentSet?) {
        // Every narrowing of which documents were searched, but for volumes and a document gate.
        let otherFilters = parameters.dateRange != nil
            || parameters.yearKeys != nil
            || !parameters.userTagIds.isEmpty
            || parameters.personRef != nil || parameters.personRollupId != nil
            || parameters.subjectBucket != nil || parameters.subjectBucketKey != nil || parameters.subjectRef != nil
            || parameters.documentTypeFilter != .all
            || !parameters.includeFrontMatter
            || !(parameters.excludeDocumentIds ?? []).isEmpty
        // The indexed volumes a volume selection holds, or `nil` for none: an empty selection is no filter
        // (`SearchParameters.volumeIds`), and one that holds every indexed volume narrows nothing.
        let searchedVolumes: Int? = parameters.volumeIds.flatMap { ids in
            guard !ids.isEmpty else { return nil }
            let held = Set(ids).intersection(indexedVolumeIds).count
            return held == indexedVolumeIds.count ? nil : held
        }
        let named: ZeroResultScope? = set.flatMap { set in
            if set.isWhatASearchWasSavedWith { return .savedDocuments(count: set.documentKeys.count) }
            guard !set.name.isEmpty, let kind = set.record?.kind else { return nil }
            return switch kind {
            case .workingCorpus:
                set.documentKeys.isEmpty ? .workingCorpusNotIndexed(name: set.name) : .workingCorpus(name: set.name)
            case .collection: .collection(name: set.name)
            case .savedSearch: .savedSearch(name: set.name)
            // A tag is one of the search's filters, and never the set it runs inside.
            case .tag: nil
            }
        }
        guard !otherFilters else {
            self = .filters
            return
        }
        switch (searchedVolumes, parameters.documentIds, named) {
        case (nil, nil, _):
            self = .everything
        case (let searched?, nil, _) where searched > 0:
            self = .volumes(searched: searched, indexed: indexedVolumeIds.count)
        case (nil, _?, let named?):
            self = named
        default:
            self = .filters
        }
    }
}

// MARK: - QueryInspectorCopy

/// The Query Inspector's sentences: what the query became, why there is no expression, and what each term's count is
/// over (Q-2b).
///
/// The sentences of the app's `QueryInspectorView`, which reads them here; its tags (MATCH, EXCLUDED, EXACT,
/// ADVANCED, NOT APPLIED) and its buttons stay in the view.
///
/// Version history:
///   1.0 — Q-2b: initial implementation, in `QueryInspectorView`
///   1.1 — 2026-12-09 (row Copy-6m): moved into FRUSCoreKit unchanged
///   1.2 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`, and a
///      verb or pronoun a count governs agrees with it (the owner's answer 668)
///   1.3 — 2026-12-21 (row L169, the owner's answer 728): the stem's warning has no comma after the root, which inside the
///      quotation mark would read as part of it
public enum QueryInspectorCopy {

    /// Under the expression, when part of the query was left out because it only excludes.
    public static var approximateCaption: String {
        String(localized: "search.inspector.approximateCaption",
               defaultValue: "Narrower than typed: part of this query only excludes terms, and a search needs something to find, so that part was left out.")
    }

    /// Under the expression, when documents and the reader's own text are searched with different expressions.
    public static var expressionsDiffer: String {
        String(localized: "search.inspector.expressionsDiffer",
               defaultValue: "Documents and your own summaries and notes are searched with different expressions, because only some of them are in scope.")
    }

    /// In place of the expression, for a query of filters alone.
    public static var filterOnly: String {
        String(localized: "search.inspector.filterOnly",
               defaultValue: "No text search: this query is filters only, so there’s no expression to show.")
    }

    /// In place of the expression, for a NEAR that holds something it cannot (#1304).
    ///
    /// - Parameter proximity: The NEAR as the reader typed it.
    /// - Returns: The sentence.
    public static func refusedNear(_ proximity: String) -> String {
        String(format: String(
            localized: "search.inspector.refused.near %@",
            defaultValue: "No expression. %@ holds something a NEAR can’t: AND, OR, NOT, a minus sign, parentheses, or a distance that isn’t a whole number. The app refused the query rather than run it as something else."),
            proximity)
    }

    /// In place of the expression, for any other query that cannot run.
    public static var refused: String {
        String(localized: "search.inspector.refused",
               defaultValue: "No expression. This query can’t run: nothing is left to search for once its exclusions apply, or its parentheses nest more than \(FTS5InlineQueryParser.maximumGroupDepth) deep.")
    }

    /// A term's count line. Every count names its scope, because a bare number is the thing the inspector exists to
    /// stop producing.
    ///
    /// - Parameters:
    ///   - item: The term, with its counts.
    ///   - locale: The locale that writes the occurrences per document; the user's own unless a test passes one.
    /// - Returns: The line.
    public static func countLine(for item: InspectedOperand, locale: Locale = .autoupdatingCurrent) -> String {
        if item.operand.isNegated {
            // v2 (#1297): v1 said "documents containing this are removed", a removal from the
            // whole result set that was never true across OR — `cold -korea OR war` keeps war
            // documents that mention korea. Nor is "the terms typed with it" always the scope:
            // `NOT (cold OR -korea)` renders `"korea" NOT "cold"`, so cold is removed from korea's
            // matches across the OR it was typed in. The expression shown above is the one
            // statement that holds in every shape, so the line points at it.
            return String(localized: "search.inspector.excludedDetail.v2",
                          defaultValue: "excluded: documents containing this are removed wherever the expression above applies it")
        }
        var parts: [String] = []
        if let scoped = item.scopedCount {
            parts.append(String(localized: "search.inspector.scopedCount",
                                defaultValue: "\(scoped.formatted(.number.locale(locale))) in your current scope"))
        }
        if let corpus = item.corpusDocumentFrequency {
            parts.append(String(localized: "search.inspector.corpusCount",
                                defaultValue: "\(corpus.formatted(.number.locale(locale))) across everything you’ve indexed"))
        }
        // Occurrences, and only when they say something the document count does not.
        //
        // The two numbers can point in opposite directions: on this corpus "Article 43" appears in
        // 34 documents in 1948 and 11 in 1949, while its occurrences RISE 77 → 92, because one 1949
        // document carries 54 of them. A document count alone reads that as a topic disappearing.
        //
        // Shown only above 1.5 per document, because at 1.0-1.1 — which is most words — the ratio
        // is noise and a second number per pill would cost more attention than it returns. The
        // threshold is a display choice, not a claim about the data, so the number itself is always
        // exact when shown. Both figures are corpus-wide; the denominator line carries that.
        if let occurrences = item.corpusOccurrences,
           let perDocument = item.corpusOccurrencesPerDocument, perDocument >= 1.5 {
            parts.append(CountCopy.phrase(
                occurrences,
                one: String(localized: "search.inspector.corpusOccurrences.one",
                            defaultValue: "%1$@ occurrence, %2$@ per document"),
                many: String(localized: "search.inspector.corpusOccurrences.many",
                             defaultValue: "%1$@ occurrences, %2$@ per document"),
                then: [perDocument.formatted(.number.precision(.fractionLength(1)).locale(locale))], locale: locale))
        }
        if parts.isEmpty {
            // A phrase, a prefix or a NEAR: the row beside it says "6,812 across everything you’ve indexed" for a word
            // (row 1.1's copy pass, answer 419).
            return String(localized: "search.inspector.noCount",
                          defaultValue: "no count across everything you’ve indexed, since the index counts single words only")
        }
        return parts.joined(separator: " · ")
    }

    /// The warning under a term whose stem matches other words with the same root: the reader's word and its root in
    /// quotation marks (row 1.1's copy pass, answer 419). The root is a string of letters to be read exactly, so no comma
    /// follows it (row L169).
    ///
    /// - Parameters:
    ///   - term: The term as typed, without the quotation marks of a phrase.
    ///   - stem: The stem it is searched as.
    /// - Returns: The warning.
    public static func stemWarning(term: String, stem: String) -> String {
        String(localized: "search.inspector.stemWarning",
               defaultValue: "\u{201C}\(term)\u{201D} is searched as \u{201C}\(stem)\u{201D} and finds other words with that root too")
    }

    /// Why a term the expression leaves out was not searched. Not "an OR alternative": `-(war -korea)` leaves war out
    /// with no OR typed, because pushing the negation inward makes `NOT war` a part of its own beside `korea`.
    public static var notAppliedDetail: String {
        String(localized: "search.inspector.notAppliedDetail",
               defaultValue: "not searched: this part of the query only excludes, and a search needs something to find, so it was left out")
    }

    /// The line under the terms, which says what every count is over. The count goes through `CountCopy` (the
    /// review's HCD-4): it read "the 1 volumes".
    ///
    /// - Parameters:
    ///   - indexedVolumeCount: How many volumes the index holds.
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    /// - Returns: The line.
    public static func denominator(indexedVolumeCount: Int, locale: Locale = .autoupdatingCurrent) -> String {
        String(format: String(localized: "search.inspector.denominator %@",
                              defaultValue: "Counts are over the %@ indexed on this device, not the whole published series."),
               CountCopy.volumes(indexedVolumeCount, locale: locale))
    }
}

// MARK: - FacetPanelCopy

/// The Facets panel's sentences: what it describes, counted, what a staged choice holds, and what each section's
/// counts are over.
///
/// The sentences of the app's `FacetPanelView`, which reads them here; its section names, controls and buttons stay
/// in the view.
///
/// Version history:
///   1.0 — 2026-12-09 (row Copy-6m): moved into FRUSCoreKit unchanged from `FacetPanelView`
///   1.1 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`, and a
///      verb or pronoun a count governs agrees with it (the owner's answer 668)
///   1.2 — 2026-12-21 (row L169, the owner's answer 728): the second line and the checklist's note say what the counts
///      cover. They said the facets describe "the whole match, before any narrowing", but narrowing by a facet counts
///      the narrowed search, and over a list Facets counts the list. The note, which gave the rows shown, takes no count
///   1.3 — 2026-12-21 (row L169, the owner's answer 738): where the total couldn't be counted, the first line says the
///      panel describes every match, which it does, and not the results loaded
///   1.4 — 2026-12-22 (row L170, the owner's answer 832): `editorsFrontMatter(_:locale:)`, the line under Document type
public enum FacetPanelCopy {

    /// The preamble's first line: what the panel describes, counted.
    ///
    /// A layer says what its list is (#1577 lane 4), and a list of one has its singular (#1683: "Describing all 1
    /// matches", "Describing the 1 closest matches").
    ///
    /// - Parameters:
    ///   - matchCount: The count the panel heads, or `nil` when it is not known.
    ///   - isMeaningSearch: Whether the rows are a Meaning search's.
    ///   - layerRoute: The layer's route, or `nil` for a search through one engine.
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    /// - Returns: The line.
    public static func preambleHeadline(matchCount: Int?, isMeaningSearch: Bool,
                                        layerRoute: ExecutedSearchRoute?,
                                        locale: Locale = .autoupdatingCurrent) -> String {
        switch layerRoute {
        case .wordsInMatches:
            guard let matchCount else {
                return String(localized: "facets.preamble.wordsInMatches.unknown",
                              defaultValue: "Describing the closest matches that contain your words")
            }
            return matchCount == 1
                ? String(localized: "facets.preamble.wordsInMatches.one",
                         defaultValue: "Describing the closest match that contains your words")
                : String(format: String(localized: "facets.preamble.wordsInMatches %@",
                                        defaultValue: "Describing the %@ closest matches that contain your words"),
                         matchCount.formatted(.number.locale(locale)))
        case .rankedByMeaning:
            guard let matchCount else {
                return String(localized: "facets.preamble.rankedByMeaning.unknown",
                              defaultValue: "Describing these results, ranked by your question")
            }
            return matchCount == 1
                ? String(localized: "facets.preamble.rankedByMeaning.one",
                         defaultValue: "Describing this result, ranked by your question")
                : String(format: String(localized: "facets.preamble.rankedByMeaning %@",
                                        defaultValue: "Describing these %@ results, ranked by your question"),
                         matchCount.formatted(.number.locale(locale)))
        case .keywords, .meaning, nil:
            break
        }
        guard let matchCount else {
            return isMeaningSearch
                ? String(localized: "facets.preamble.meaning.unknown", defaultValue: "Describing the closest matches")
                // The counts read every match, not only the results loaded (the owner's answer 738).
                : String(localized: "facets.preamble.unknown",
                         defaultValue: "Describing all the matches. Their total couldn’t be counted.")
        }
        if isMeaningSearch {
            return matchCount == 1
                ? String(localized: "facets.preamble.meaning.one", defaultValue: "Describing the closest match")
                : String(format: String(localized: "facets.preamble.meaning %@",
                                        defaultValue: "Describing the %@ closest matches"),
                         matchCount.formatted(.number.locale(locale)))
        }
        return CountCopy.phrase(matchCount,
                                one: String(localized: "facets.preamble.one", defaultValue: "Describing the 1 match"),
                                many: String(localized: "facets.preamble", defaultValue: "Describing all %@ matches"),
                                locale: locale)
    }

    /// The preamble's second line: what the counts are over.
    ///
    /// A Meaning search's counts, and a layer's, cover the results themselves, and a row's count is what narrowing to it
    /// returns, because the backend takes the global top N and filters afterwards. A keyword search's facets read past
    /// the list's cap, so they count every result, including any the list leaves out. Narrowing by a facet searches again,
    /// and they count what that finds.
    ///
    /// - Parameters:
    ///   - isMeaningSearch: Whether the rows are a Meaning search's.
    ///   - layerRoute: The layer's route, or `nil` for a search through one engine.
    /// - Returns: The line.
    public static func preambleDetail(isMeaningSearch: Bool, layerRoute: ExecutedSearchRoute?) -> String {
        isMeaningSearch || layerRoute != nil
            ? String(localized: "facets.preamble.detail.meaning",
                     defaultValue: "Counted over the results themselves, not the whole corpus. Narrowing to a row shows exactly its documents.")
            : String(localized: "facets.preamble.detail",
                     defaultValue: "These counts cover every result your search found, including any the list doesn’t show.")
    }

    /// The note under the preamble while Checklist Mode hides reviewed results. It is true over a keyword match and over
    /// a list, since Checklist Mode takes rows off the screen and off no count.
    public static var checklistNote: String {
        String(localized: "facets.checklistNote.v2",
               defaultValue: "Checklist Mode hides the results you’ve reviewed. These facets still count them.")
    }

    /// "Years: 2 included", "Volumes: 1 included · 1 excluded": one section's staged choice, named by its section.
    ///
    /// - Parameters:
    ///   - section: The section, Years or Volumes.
    ///   - selection: Its staged selection.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The line.
    public static func stagedSummary(section: FacetSection, selection: FacetSelection,
                                     locale: Locale = .autoupdatingCurrent) -> String {
        let name = section == .years
            ? String(localized: "facets.years", defaultValue: "Years")
            : String(localized: "facets.volumes", defaultValue: "Volumes")
        return String(format: String(localized: "facets.selection.summary %@ %@",
                                     defaultValue: "%1$@: %2$@"),
                      name, selectionSummary(selection, locale: locale))
    }

    /// "2 included · 1 excluded", omitting whichever half is zero.
    private static func selectionSummary(_ selection: FacetSelection, locale: Locale) -> String {
        var parts: [String] = []
        if !selection.included.isEmpty {
            parts.append(String(format: String(localized: "facets.selection.included %@",
                                               defaultValue: "%@ included"),
                                selection.included.count.formatted(.number.locale(locale))))
        }
        if !selection.excluded.isEmpty {
            parts.append(String(format: String(localized: "facets.selection.excluded %@",
                                               defaultValue: "%@ excluded"),
                                selection.excluded.count.formatted(.number.locale(locale))))
        }
        return parts.joined(separator: " · ")
    }

    /// A section's line when its filter field matches no row: it names the filter as the cause rather than letting the
    /// section look like it holds nothing.
    ///
    /// - Parameters:
    ///   - totalCount: The section's rows in all.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The line.
    public static func filterMatchesNothing(totalCount: Int, locale: Locale = .autoupdatingCurrent) -> String {
        String(localized: "facets.filter.noMatches",
               defaultValue: "No row matches your filter. Clear it to see all \(totalCount.formatted(.number.locale(locale))).")
    }

    /// Under Years, the matched documents that carry no date: reported, not dropped, since otherwise the bars sum to
    /// less than the match with nothing explaining the gap.
    ///
    /// - Parameters:
    ///   - undatedCount: The matched documents with no date.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The line.
    public static func undated(_ undatedCount: Int, locale: Locale = .autoupdatingCurrent) -> String {
        CountCopy.phrase(undatedCount,
                         one: String(localized: "facets.undated.one",
                                     defaultValue: "%@ matched document carries no date and appears in no year above."),
                         many: String(localized: "facets.undated.many",
                                      defaultValue: "%@ matched documents carry no date and appear in no year above."),
                         locale: locale)
    }

    /// Under Document type, the matches in neither of its rows: front matter that the volumes' editors wrote, which is
    /// neither a document nor an editorial note, and which choosing *Documents* leaves out (the owner's answers 822 and
    /// 832). Where every match is such a page it is the whole of the section, in place of *Nothing to break down here.*
    ///
    /// - Parameters:
    ///   - facets: The panel's facets.
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    /// - Returns: The line, or `nil` where every match is in a row.
    public static func editorsFrontMatter(_ facets: ResultSetFacets, locale: Locale = .autoupdatingCurrent) -> String? {
        let count = facets.editorsFrontMatterCount
        guard count > 0 else { return nil }
        guard !facets.documentTypes.isEmpty else {
            return CountCopy.phrase(
                count,
                one: String(localized: "facets.type.editorsFrontMatter.all.one",
                            defaultValue: "The one match is front matter that a volume’s editors wrote, such as a preface."),
                many: String(localized: "facets.type.editorsFrontMatter.all.many",
                             defaultValue: "All %@ matches are front matter that the volumes’ editors wrote, such as prefaces."),
                locale: locale)
        }
        // With no *Documents* row there is nothing to choose that would leave them out.
        guard facets.documentTypes.contains(where: { $0.key == "0" }) else {
            return CountCopy.phrase(
                count,
                one: String(localized: "facets.type.editorsFrontMatter.one",
                            defaultValue: "Another match is front matter that a volume’s editors wrote, such as a preface."),
                many: String(localized: "facets.type.editorsFrontMatter.many",
                             defaultValue: "Another %@ matches are front matter that the volumes’ editors wrote, such as prefaces."),
                locale: locale)
        }
        return CountCopy.phrase(
            count,
            one: String(localized: "facets.type.editorsFrontMatter.leftOut.one",
                        defaultValue: "Another match is front matter that a volume’s editors wrote, such as a preface. Choosing Documents leaves it out."),
            many: String(localized: "facets.type.editorsFrontMatter.leftOut.many",
                         defaultValue: "Another %@ matches are front matter that the volumes’ editors wrote, such as prefaces. Choosing Documents leaves them out."),
            locale: locale)
    }

    /// A section cut at the fetch's ceiling: the house rule is no silent truncation.
    ///
    /// - Parameters:
    ///   - bound: The section's bound.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The line.
    public static func stoppedAt(_ bound: FacetBound, locale: Locale = .autoupdatingCurrent) -> String {
        CountCopy.phrase(bound.total,
                         one: String(localized: "facets.bound.one",
                                     defaultValue: "This breakdown stops at %2$@ of its %1$@ row."),
                         many: String(localized: "facets.bound.many",
                                      defaultValue: "This breakdown stops at %2$@ of its %1$@ rows."),
                         then: [bound.shown.formatted(.number.locale(locale))], locale: locale)
    }

    /// Under Volumes, how much of the match the three largest volumes hold, said only when it is a concentration.
    ///
    /// - Parameter share: The three volumes' share of the match, from 0 to 1.
    /// - Returns: The line.
    public static func concentration(_ share: Double) -> String {
        String(localized: "facets.concentration",
               defaultValue: "The top three volumes hold \(Int((share * 100).rounded()))% of the match.")
    }

    /// What a section's page is showing: its rows' numbers, of the rows the filter matches, and of the section's rows
    /// in all when a filter is set (#586).
    ///
    /// - Parameters:
    ///   - page: The page shown.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The line.
    public static func pageRange(_ page: FacetPage, locale: Locale = .autoupdatingCurrent) -> String {
        page.isFiltered
            ? String(localized: "facets.page.rangeFiltered",
                     defaultValue: "\(page.firstRowNumber)–\(page.firstRowNumber + page.rows.count - 1) of \(page.matchingCount.formatted(.number.locale(locale))) matching, \(page.totalCount.formatted(.number.locale(locale))) in all")
            : String(localized: "facets.page.range",
                     defaultValue: "Showing \(page.firstRowNumber)–\(page.firstRowNumber + page.rows.count - 1) of \(page.matchingCount.formatted(.number.locale(locale)))")
    }

    /// Under Subjects, how many of the matches the subject data covers, or that it is still being prepared (#308).
    ///
    /// - Parameters:
    ///   - facets: The panel's facets.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The line.
    public static func subjectsCoverage(_ facets: ResultSetFacets, locale: Locale = .autoupdatingCurrent) -> String {
        if facets.subjectsPrepared {
            return CountCopy.phrase(facets.matchCount,
                                    one: String(localized: "facets.subjects.coverage.one",
                                                defaultValue: "Subject data covers %2$@ of %1$@ match."),
                                    many: String(localized: "facets.subjects.coverage.many",
                                                 defaultValue: "Subject data covers %2$@ of %1$@ matches."),
                                    then: [facets.subjectCoverage.formatted(.number.locale(locale))], locale: locale)
        }
        // NOT "0 of 1,234" — that would state as a fact about the corpus what is really
        // the backfill not having finished.
        return String(localized: "facets.subjects.preparing",
                      defaultValue: "The app is still preparing subjects for your library, so this breakdown isn’t complete yet.")
    }

    /// Under Provenance, two denominators, because "parsed at all" and "named a record group" are different numbers.
    ///
    /// - Parameters:
    ///   - coverage: The source notes' coverage of the matches.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The line.
    public static func provenanceCoverage(_ coverage: ProvenanceCoverage, locale: Locale = .autoupdatingCurrent) -> String {
        CountCopy.phrase(coverage.matchCount,
                         one: String(localized: "facets.provenance.coverage.one",
                                     defaultValue: "The app read the source notes of %2$@ of %1$@ match. %3$@"),
                         many: String(localized: "facets.provenance.coverage.many",
                                      defaultValue: "The app read the source notes of %2$@ of %1$@ matches. %3$@"),
                         then: [coverage.parsed.formatted(.number.locale(locale)), CountCopy.phrase(coverage.withRecordGroup,
                                                 one: String(localized: "facets.provenance.coverage.recordGroup.one",
                                                             defaultValue: "Of those, %@ names a record group."),
                                                 many: String(localized: "facets.provenance.coverage.recordGroup.many",
                                                              defaultValue: "Of those, %@ name a record group."),
                                                 locale: locale)], locale: locale)
    }

    /// Under Provenance, that the section describes and cannot narrow.
    public static var provenanceDescriptiveOnly: String {
        String(localized: "facets.provenance.descriptiveOnly",
               defaultValue: "These rows describe the match but can’t narrow it: Search has no provenance filter.")
    }
}
