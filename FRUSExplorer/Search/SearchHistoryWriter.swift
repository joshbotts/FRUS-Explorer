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
import SwiftData

// MARK: - SearchHistoryWriter

/// The one place a `SearchHistoryEntry` is written, for both platforms (M-2).
///
/// ## Why one writer
/// `SearchViewModel` and `MacSearchViewModel` had two copies of this logic, forty near-identical
/// lines apart. That is how #612 happened — iOS recorded a capped count for two builds while macOS
/// recorded the true one, inside a trail that *syncs*, so one project's log carried an iPhone's
/// "1,000" beside a Mac's "195,519" for the same query. A trail exists to make a count citable.
/// Two platforms disagreeing inside it is the worst possible version of that.
///
/// ## The stale-scope problem this fixes
/// The old rule was "one row per distinct submitted query, skip a re-run". It exists because both
/// search screens re-run on *every* filter change — macOS especially, where `searchTrigger` carries
/// `parametersVersion`, so clearing a volume scope or tapping a tag chip re-enters this function.
/// Without the rule, building one scope out of eight checkbox taps would write eight rows and the
/// trail would read as eight searches nobody ran.
///
/// But since #613 the row also carries the **scope** it ran under, and skipping froze that at
/// whatever the first re-run happened to use. A researcher who searched, then narrowed to a working
/// corpus, then read the appendix would find their corpus-wide scope printed against a search that
/// ran inside a corpus. The appendix would be stating a method that was not used — the precise
/// defect M-2 exists to remove.
///
/// So a repeat no longer skips: it **refreshes** the row it already wrote. One row per query, whose
/// scope and counts are the ones it *finally* ran under. Intermediate half-built scopes are not
/// searches the researcher meant to run, and are not recorded; a genuine later re-run of the same
/// query — after other queries in between — is a new row, because the anchor has moved on.
///
/// ## The same words, asked of both engines
/// Words looked for and the same words asked as a question are two searches with two answers, and each keeps its row (the
/// owner's answer 938). The Keywords | Meaning control asks the words on screen of the other engine, so until then one turn of
/// it wrote *berlin*, the 100 closest matches, over *berlin*, 292 results. The anchor holds a row for each engine, so turning
/// back brings the first row up to date and writes no third.
///
/// ## Quotation marks
/// A typographic and a straight spelling of one query — `“cold war”` typed with Smart Punctuation or pasted from a
/// volume, `"cold war"` typed without — parse to the same keyword query (#1298), so they are compared after
/// `FTS5InlineQueryParser.normalizingQuotationMarks(_:)` folds them, and re-running one in the other spelling refreshes
/// the row. A Meaning run embeds the typed text verbatim, so its two spellings can rank differently, yet they still
/// name one query. The row then keeps the spelling of the run it now describes, as it keeps that run's scope, counts
/// and date: the text a method appendix prints beside a count is the text that produced it. A double prime or a single
/// quotation mark is not folded, so it still spells another query. The comparison is `isSameQuery(_:_:)`, which the
/// macOS checklist's re-anchor calls too, so the two agree on what a re-run is.
///
/// ## What never ran is not kept
/// A search that failed has always been left out. A question asked on a device with no search model doesn't fail: it is
/// offered the model in place of results, and nothing runs. Until #2348 that was written down as a search that found nothing,
/// and since the words were often the ones just searched as keywords, it was written over that search's row: *berlin*, 292
/// results, became *berlin*, 0. How a run ended is ``Ending``, one rule for both view models.
///
/// Version history:
///   1.0 — M-2 commit 5: initial implementation, extracted from the two view models
///   1.1 — #1298: a re-run is recognised by the query text with its typographic double quotation marks folded to U+0022,
///          and a refresh writes the re-run's spelling to the row and the anchor. At 55464a46 `“cold war”` then
///          `"cold war"` wrote two rows.
///   1.2 — #1298 follow-up: the comparison is `isSameQuery(_:_:)`, shared with `MacSearchViewModel`'s checklist gates,
///          which compared the raw text and so wiped the reviewed marks when one spelling was re-run as the other.
///   1.3 — 2026-12-28 (row L184, #2348): `Reading.ending` in place of `hasError`. A search that never ran, for want of the
///          search model, writes no row and leaves the one before it as it was.
///   1.4 — 2026-12-28 (row L184, the owner's answer 938): the same words asked of both engines keep a row each.
enum SearchHistoryWriter {

    /// What the last write left behind, so the next call can tell a re-run from a new query.
    ///
    /// The ids are held as well as the text because a refresh has to find the row it wrote. Held by
    /// the view model rather than derived from a fetch: "the row *this screen* last wrote" is not
    /// recoverable from the table, which is shared across windows, devices and projects.
    struct Anchor: Equatable, Sendable {
        /// The trimmed query text this screen last recorded, in the spelling of its latest run.
        var queryText: String
        /// The entry each engine wrote for it, where that engine has run it. Re-fetched on a refresh,
        /// because the user can delete one from the History pane between two re-runs of the same query.
        var entryIDs: [SearchMode: UUID]
    }

    /// What a call did, for the caller's debug log and for tests that must distinguish an insert
    /// from a refresh without reading timestamps.
    enum Outcome: Equatable, Sendable {
        /// Research logging is off.
        case suppressed
        /// Nothing to record: an empty query, or a search that failed or never ran.
        case skipped
        /// A new row.
        case inserted(UUID)
        /// The anchored row, brought up to date with this re-run.
        case refreshed(UUID)
    }

    /// How a run ended, which decides whether the trail keeps it (#2348).
    ///
    /// Each view model asks this rule of the state its run left behind. A copy of it in each would be the two copies that
    /// this type was made to end.
    enum Ending: Equatable, Sendable {
        /// It ran. What it found is on screen, or that it found nothing.
        case ran
        /// It failed, or was refused, and the screen says why.
        case failed
        /// It never ran. A question asked with no search model on the device is one, which is offered the download in place
        /// of results. In the Mac's window, words sent before the index has opened are another.
        case neverRan

        /// Reads how a run ended from what it left on its view model.
        ///
        /// - Parameters:
        ///   - hasSearched: whether a search's outcome is on screen: `hasSearched`, on both.
        ///   - hasError: whether the outcome is an error.
        ///   - needsModel: whether the outcome is that the search model isn't on the device: `semanticNeedsModel`, on both.
        init(hasSearched: Bool, hasError: Bool, needsModel: Bool) {
            if hasError {
                self = .failed
            } else if needsModel || !hasSearched {
                self = .neverRan
            } else {
                self = .ran
            }
        }
    }

    /// Everything a row needs, gathered by the caller from its own executed state.
    ///
    /// A struct rather than eleven parameters because both call sites fill it from view-model
    /// properties whose names differ by platform, and a positional argument list is where those
    /// quietly get crossed.
    struct Reading: Sendable {
        /// The submitted query, already trimmed.
        var queryText: String
        /// The engine that ran it: which of the query's rows this run is for.
        var engine: SearchMode
        /// The headline number both platforms display — the true total when there is one.
        var resultCount: Int
        /// What the fetch returned, capped at `fetchLimit`.
        var loadedCount: Int
        /// Every matching document, or `nil` when no count was available.
        var matchCount: Int?
        /// The fetch ceiling in force on this platform.
        var fetchLimit: Int
        /// How many volumes this device had indexed.
        var indexedVolumeCount: Int?
        /// The **executed** parameters — not the live filter state, which may have moved since.
        var parameters: SearchParameters
        /// The working corpus applied, if any.
        var appliedCorpusId: UUID?
        /// The FTS5 expression the query compiled to.
        var renderedExpression: String?
        /// A route-specific scope signature to record INSTEAD of deriving one from
        /// `parameters` — the Meaning mode's escape from being described as a keyword scope.
        /// `nil` (the default, and every FTS caller) derives as before.
        var signatureOverride: String? = nil
        /// The project active at execution.
        var projectId: UUID?
        /// How the search ended. Only one that ran is recorded.
        var ending: Ending
    }

    /// Whether `query` is the query `anchored` names, so that running it re-runs that query rather than starting another.
    ///
    /// Two texts are one query when they are equal once `FTS5InlineQueryParser.normalizingQuotationMarks(_:)` has folded
    /// their typographic double quotation marks (#1298): `“cold war”`, `«cold war»` and `"cold war"` parse to the same
    /// keyword query. A Meaning run embeds the typed text, so there the spellings can rank differently, but they
    /// still name one query.
    /// Nothing else is folded, so case, spacing, a double prime and a single quotation mark still spell another query,
    /// and `nil` — nothing anchored — matches no query. `record(_:anchor:in:defaults:)` asks it whether a run refreshes
    /// the anchored row, and `MacSearchViewModel` whether a run keeps the checklist's reviewed marks, so the checklist's
    /// "mirrors the history anchor" is one rule rather than two copies of one.
    ///
    /// - Parameters:
    ///   - anchored: the trimmed query text last anchored, or `nil` when nothing is.
    ///   - query: the trimmed query text of the run being recorded.
    /// - Returns: `true` when the two are one query.
    static func isSameQuery(_ anchored: String?, _ query: String) -> Bool {
        guard let anchored else { return false }
        return FTS5InlineQueryParser.normalizingQuotationMarks(anchored)
            == FTS5InlineQueryParser.normalizingQuotationMarks(query)
    }

    /// Records `reading`, inserting a new row or refreshing the anchored one.
    ///
    /// - Parameters:
    ///   - reading: the executed search.
    ///   - anchor: the caller's anchor, updated in place.
    ///   - context: the context to write to.
    ///   - defaults: where the research-logging switch is read from. Checked **before** the anchor
    ///     is touched, so turning logging off mid-session cannot leave a stale anchor that
    ///     suppresses the next real search.
    /// - Returns: what happened.
    @discardableResult
    static func record(_ reading: Reading,
                       anchor: inout Anchor?,
                       in context: ModelContext,
                       defaults: UserDefaults = .standard) -> Outcome {
        guard AppState.isResearchLoggingEnabled(in: defaults) else { return .suppressed }
        // Before the anchor is touched, so that the row it names stays as the last search that ran left it.
        guard !reading.queryText.isEmpty, reading.ending == .ran else { return .skipped }

        let signature = reading.signatureOverride
            ?? SearchScopeSignature.signature(for: reading.parameters)

        // A re-run of the anchored query through the same engine: bring the row it wrote up to date
        // rather than adding a second one. Re-fetched by id, because the user can delete it from the
        // History pane between two re-runs — in which case this falls through and inserts. The same
        // query in other quotation marks is a re-run (#1298), compared as the parser reads it.
        var entryIDs = isSameQuery(anchor?.queryText, reading.queryText) ? (anchor?.entryIDs ?? [:]) : [:]
        if let id = entryIDs[reading.engine], let row = entry(id, in: context) {
            // The spelling of this run, like everything else the refresh writes.
            row.queryText = reading.queryText
            anchor?.queryText = reading.queryText
            row.resultCount = reading.resultCount
            row.loadedCount = reading.loadedCount
            row.matchCount = reading.matchCount
            row.fetchLimit = reading.fetchLimit
            row.indexedVolumeCount = reading.indexedVolumeCount
            row.scopeSignature = signature
            row.appliedCorpusId = reading.appliedCorpusId
            row.renderedExpression = reading.renderedExpression
            row.projectId = reading.projectId
            // The row now describes the search that just ran, so it is dated by that run. Leaving
            // the original time would put a scope and a count against a moment they did not
            // belong to, which is the same class of error as the stale scope.
            row.executedAt = .now
            return .refreshed(row.id)
        }

        let record = SearchHistoryEntry(
            queryText: reading.queryText,
            resultCount: reading.resultCount,
            projectId: reading.projectId,
            loadedCount: reading.loadedCount,
            matchCount: reading.matchCount,
            fetchLimit: reading.fetchLimit,
            indexedVolumeCount: reading.indexedVolumeCount,
            scopeSignature: signature,
            appliedCorpusId: reading.appliedCorpusId,
            renderedExpression: reading.renderedExpression
        )
        context.insert(record)
        // Beside the other engine's row for the same words, if it wrote one; another query's rows are let go.
        entryIDs[reading.engine] = record.id
        anchor = Anchor(queryText: reading.queryText, entryIDs: entryIDs)
        return .inserted(record.id)
    }

    /// Fetches one entry by id, or `nil` if it is gone.
    private static func entry(_ id: UUID, in context: ModelContext) -> SearchHistoryEntry? {
        var descriptor = FetchDescriptor<SearchHistoryEntry>(
            predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return (try? context.fetch(descriptor))?.first
    }
}
