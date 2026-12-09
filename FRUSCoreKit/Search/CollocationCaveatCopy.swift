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

/// Two of Collocates' sentences about how much the scan saw, apart from the view so that a test can read them (#1683).
///
/// Both printed their counts through `%lld`, which `String(format:)` formats with no locale, so 6,387 read "6387"
/// beside the grouped counts of every other line on the screen.
///
/// Version history:
///   1.0 — #1683: the two sentences of `CollocationView.caveat(_:)`, their counts grouped
public enum CollocationCaveatCopy {

    /// "6,387 matches, in 1,512 documents that had indexed text.": what the scan read.
    ///
    /// Both counts go through `CountCopy`, so they are grouped and singular at one.
    ///
    /// - Parameters:
    ///   - matches: The matches the windows centred on (`CollocationResult.anchorCount`).
    ///   - documents: The documents that had indexed text (`CollocationResult.documentsScanned`).
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The sentence.
    public static func scanned(matches: Int, documents: Int, locale: Locale = .autoupdatingCurrent) -> String {
        String(format: String(localized: "search.collocation.caveat.scope.v3 %@ %@",
                              defaultValue: "%1$@, in %2$@ that had indexed text."),
               CountCopy.phrase(matches,
                                one: String(localized: "search.collocation.caveat.matches.one",
                                            defaultValue: "%@ match"),
                                many: String(localized: "search.collocation.caveat.matches.many",
                                             defaultValue: "%@ matches"),
                                locale: locale),
               CountCopy.documents(documents, locale: locale))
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
