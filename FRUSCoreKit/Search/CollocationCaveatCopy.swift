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

// MARK: - CollocationCaveatCopy

/// Collocates' sentences about how much the scan saw, and its rows' numbers, apart from the view so that a test and a
/// proof can read them (#1683).
///
/// Both printed their counts through `%lld`, which `String(format:)` formats with no locale, so 6,387 read "6387"
/// beside the grouped counts of every other line on the screen.
///
/// Version history:
///   1.0 — #1683: the two sentences of `CollocationView.caveat(_:)`, their counts grouped
///   1.1 — 2026-12-10 (row 1.1's copy pass, answers 414 and 415): the scan's count as a phrase the note joins, in
///         occurrences; the line on one document, the note's *unpriced* and the rows' numbers, from `CollocationView`,
///         grouped and worded by the owner
///   1.2 — #2218: the app draws *unpriced*'s sentence as a row of its own, just above the first word its list marks so,
///         and no longer as the note's first sentence (the owner's answer 618); the words are unchanged
///   1.3 — 2026-12-23 (row L176, the owner's answer 836): that each word of a phrase counts on its own, and what the
///         score beside each word measures
public enum CollocationCaveatCopy {

    /// "1,268 occurrences of your terms, in 409 documents that had indexed text": what the scan read, as the note under
    /// Collocates gives it after the scope's opening clause (`ResultSetScope.collocationNote(occurrences:documents:wordsSoughtTogether:)`),
    /// which closes the sentence. Occurrences, as the Concordance counts them, and not matches, which Facets counts in
    /// documents (row *1.1's copy pass*, answer 414).
    ///
    /// Both counts go through `CountCopy`, so they are grouped and singular at one.
    ///
    /// - Parameters:
    ///   - occurrences: The occurrences the windows centred on (`CollocationResult.anchorCount`).
    ///   - documents: The documents that had indexed text (`CollocationResult.documentsScanned`).
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The phrase, with no closing period.
    public static func counted(occurrences: Int, documents: Int, locale: Locale = .autoupdatingCurrent) -> String {
        String(format: String(localized: "search.collocation.caveat.counted %@ %@",
                              defaultValue: "%1$@, in %2$@ that had indexed text"),
               CountCopy.phrase(occurrences,
                                one: String(localized: "search.collocation.caveat.occurrences.one",
                                            defaultValue: "%@ occurrence of your terms"),
                                many: String(localized: "search.collocation.caveat.occurrences.many",
                                             defaultValue: "%@ occurrences of your terms"),
                                locale: locale),
               CountCopy.documents(documents, locale: locale))
    }

    /// That a phrase's words, or a proximity search's, are each counted wherever they stand in the documents found: the
    /// sentence the note adds for a search that asked for its words together (row L176, the owner's answer 836).
    ///
    /// - Parameter together: How the search asked for its words to stand together
    ///   (`CollocationResult.wordsSoughtTogether`).
    /// - Returns: The sentence.
    public static func eachWordCounts(_ together: WordsSoughtTogether) -> String {
        switch together {
        case .inPhrase:
            String(localized: "search.collocation.caveat.eachWord.phrase",
                   defaultValue: "Each of your words counts wherever it stands in those documents, not only in the phrase.")
        case .nearOneAnother:
            String(localized: "search.collocation.caveat.eachWord.near",
                   defaultValue: "Each of your words counts wherever it stands in those documents, not only near the others.")
        }
    }

    /// What the number at the end of each row measures while the list ranks by *Evidence* (row L176, the owner's answer
    /// 836). Under *Concentration* that number is the row's multiple, which carries its "×".
    public static var score: String {
        String(localized: "search.collocation.caveat.score",
               defaultValue: "The score on the right, log-likelihood (G²), measures how strong the evidence is that a word is used more near your matches than across the series.")
    }

    /// The line a scan adds when it left out occurrences beyond the most it reads in one document (row *1.1's copy
    /// pass*, answer 414).
    ///
    /// - Parameters:
    ///   - count: The occurrences left out (`CollocationResult.omittedAnchorCount`).
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    /// - Returns: The sentence.
    public static func omitted(_ count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "search.collocation.caveat.omitted.one",
                                     defaultValue: "The app left out %@ more occurrence, so that no single document dominates the ranking."),
                         many: String(localized: "search.collocation.caveat.omitted.many",
                                      defaultValue: "The app left out %@ more occurrences, so that no single document dominates the ranking."),
                         locale: locale)
    }

    /// The sentence that says what the rows' label *unpriced* means (row *1.1's copy pass*, answer 415). "Series-wide":
    /// the counts that ship with the app, which "corpus-wide" read as the reader's own index (the owner's answer 266).
    ///
    /// The app draws it as a row of its own, just above the first word Collocates' list marks so in the order shown, and
    /// not at all in a list with no such word (#2218, the owner's answer 618). Until then it opened the note whenever the
    /// series' counts left out rare words.
    ///
    /// - Parameters:
    ///   - cutoff: The fewest uses a word needs to have a series-wide count (`CollocationResult.referenceCutoffCount`),
    ///     more than one wherever the app gives the sentence.
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    /// - Returns: The sentence.
    public static func unpriced(cutoff: Int, locale: Locale = .autoupdatingCurrent) -> String {
        String(format: String(localized: "search.collocation.caveat.unpriced %@",
                              defaultValue: "Unpriced: a word used fewer than %@ times in the whole series has no series-wide count, so it scores as if the series never used it."),
               cutoff.formatted(.number.locale(locale)))
    }

    /// A row's numbers: how many times more often the word sits near the search's terms than in the series, how often
    /// it does, and its series-wide count (row *1.1's copy pass*, answer 415).
    ///
    /// - Parameters:
    ///   - fold: The first figure as the row prints it, before its "×".
    ///   - nearby: The word's occurrences near the terms.
    ///   - seriesWide: The word's count in the whole series.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The row's line.
    public static func rowCounts(fold: String, nearby: Int, seriesWide: Int,
                                 locale: Locale = .autoupdatingCurrent) -> String {
        String(format: String(localized: "search.collocation.row.counts %@ %@ %@",
                              defaultValue: "%1$@× more often here · %2$@ nearby · %3$@ series-wide"),
               fold, nearby.formatted(.number.locale(locale)), seriesWide.formatted(.number.locale(locale)))
    }

    /// A row's numbers for a word with no series-wide count, which keeps the label *unpriced* that the row above the
    /// list's first such word explains.
    ///
    /// - Parameters:
    ///   - fold: The first figure as the row prints it, before its "×".
    ///   - nearby: The word's occurrences near the terms.
    ///   - cutoff: The fewest uses a word needs to have a series-wide count.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The row's line.
    public static func rowCountsUnpriced(fold: String, nearby: Int, cutoff: Int,
                                         locale: Locale = .autoupdatingCurrent) -> String {
        String(format: String(localized: "search.collocation.row.unpriced %@ %@ %@",
                              defaultValue: "%1$@× more often here · %2$@ nearby · fewer than %3$@ series-wide (unpriced)"),
               fold, nearby.formatted(.number.locale(locale)), cutoff.formatted(.number.locale(locale)))
    }

    /// "The scan stopped at 500 of your 1,204 results…": the scan read fewer of the results than there are.
    ///
    /// Names BOTH numbers. The first version printed the scanned count twice and never the total, so "the first N of
    /// them" read as though N were the whole set. A scan that stopped short of its results had at least two, so the
    /// noun has no form for one.
    ///
    /// - Parameters:
    ///   - offered: The results the scan was given (`CollocationResult.documentsOffered`).
    ///   - inScope: The results there are (`CollocationResult.documentsInScope`).
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The sentence.
    public static func bounded(offered: Int, inScope: Int, locale: Locale = .autoupdatingCurrent) -> String {
        String(format: String(
            localized: "search.collocation.caveat.bounded.v3 %@ %@",
            defaultValue: "The scan stopped at %1$@ of your %2$@ results, so this ranking covers part of them, not all."),
            offered.formatted(.number.locale(locale)), inScope.formatted(.number.locale(locale)))
    }
}
