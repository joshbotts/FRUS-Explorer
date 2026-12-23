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

// MARK: - SemanticScoreCopy

/// The semantic score as a percentage, and as the words an accessibility value says (#1577 lane 3).
///
/// Outside the chip's view so that a row can say its score without drawing a chip: on iPhone and
/// iPad a result row is one accessibility element whose label replaces what it draws (the heading
/// alone until #1684), so the chip inside it was silent to VoiceOver and invisible to a UI test.
///
/// Version history:
///   1.0 — #1577 lane 3: initial implementation
///   1.1 — 2026-11-24: FRUS Explorer Light's S27a — moved into FRUSCoreKit from `SemanticSearchSharedViews.swift`,
///         with the chip's words, ``chipLabel(for:)``, which `SemanticScoreChip` draws
///   1.2 — row L172 (the owner's answer 744): what the percentage means, ``explanation(insideASet:)``, and the list it is
///         said over, ``listNote(inMeaningMode:route:page:rankedWithin:showsAPercentage:)``
public enum SemanticScoreCopy {

    /// The chip's words: "Semantic match · 65%".
    ///
    /// - Parameter score: The calibrated cosine.
    /// - Returns: The words.
    public static func chipLabel(for score: Double) -> String {
        String(format: String(
            localized: "search.semantic.row.score %lld",
            defaultValue: "Semantic match · %lld%%"), Int64(percent(for: score)))
    }

    /// The score as a whole percentage on the chip's scale: clamped to 0…1, then rounded.
    public static func percent(for score: Double) -> Int {
        Int((min(1.0, max(0.0, score)) * 100).rounded())
    }

    /// What a row's accessibility value says of its score: "Semantic match 65 percent".
    public static func accessibilityValue(for score: Double) -> String {
        String(format: String(localized: "search.semantic.row.score.a11y %lld",
                              defaultValue: "Semantic match %lld percent"),
               Int64(percent(for: score)))
    }

    // MARK: - What the percentage means (row L172)

    /// What the percentage on a Meaning search's matches means, in the owner's words (answer 744): the first row of a Meaning
    /// list, and part of the caption over the matches under a keyword search that found nothing.
    ///
    /// ## Where the two ranges come from
    /// `Planning/semantic-vectors/eg2-b4-move-2026-10-15/calibration.json` has the best match, over the whole series, of
    /// each of 90 questions, and the build's offset for a question (`ScoreCalibration.queryOffset`, 0.47) turns it into the
    /// percentage the app shows. The series covers the subject of 69: their best match reads 47% to 74%, and 50% to 70% for
    /// 59 of them. It doesn't cover the subject of 21: 21% to 52%, and 20% to 40% for 19. Another model or another offset
    /// owes another reading. `SemanticScoreCopyTests` takes it again through the offset the build ships.
    ///
    /// - Parameter insideASet: Whether the question ranked a set of documents and not the series: a working corpus, a
    ///   History scope, or a list held on screen. The ranges are left out there, since the set may hold nothing on a subject
    ///   the series covers.
    /// - Returns: The sentences.
    public static func explanation(insideASet: Bool) -> String {
        let meaning = String(
            localized: "search.semantic.score.meaning",
            defaultValue: "The percentage is how close a match’s meaning is to your question, not a probability.")
        guard !insideASet else { return meaning }
        // Joined to the sentence before it by a space.
        return meaning + " " + String(
            localized: "search.semantic.score.ranges",
            defaultValue: "The best match is usually 50% to 70% if the series covers your subject, and 20% to 40% if it doesn’t.")
    }

    /// ``explanation(insideASet:)`` where a result list says it, as its first row, or `nil` where it doesn't: only over rows
    /// that a question ranked, on their first page, and with a percentage on one of them. A keyword list held for a question
    /// to rank shows its own rows until the question has run, and they have none.
    ///
    /// - Parameters:
    ///   - inMeaningMode: Whether the search field asks for a question. Words looked for in a held Meaning list keep its rows
    ///     and their percentages, under the word search's own header.
    ///   - route: What produced the rows on screen.
    ///   - page: The page on screen, counted from 0.
    ///   - rankedWithin: The size of the document set the question ranked inside (`Disclosure.rankedWithin`), or `nil` for
    ///     the series.
    ///   - showsAPercentage: Whether a row on the page, or a match in a volume not downloaded, has a score. Asked last.
    /// - Returns: The sentences, or `nil`.
    public static func listNote(inMeaningMode: Bool, route: ExecutedSearchRoute, page: Int, rankedWithin: Int?,
                                showsAPercentage: @autoclosure () -> Bool) -> String? {
        guard inMeaningMode, page == 0 else { return nil }
        let ranksASet: Bool
        switch route {
        case .keywords, .wordsInMatches: return nil
        case .meaning: ranksASet = rankedWithin != nil
        case .rankedByMeaning: ranksASet = true
        }
        return showsAPercentage() ? explanation(insideASet: ranksASet) : nil
    }
}

// MARK: - SemanticModeStripCopy

/// What the Meaning mode's strip and its empty state say, every count a Meaning search owes the reader
/// (V-5 hybrid page; #1577 lane 1): the sentences `SemanticModeStrip` and `SemanticMeaningEmptyState` draw, which a
/// test pins case by case.
///
/// Version history:
///   1.0 — 2026-11-24: FRUS Explorer Light's S27a — moved into FRUSCoreKit unchanged from the two views' statics in
///          `SemanticMeaningModeViews.swift`, which forward to these
public enum SemanticModeStripCopy {

    /// The strip's sentences — a pure function so a test can pin every disclosure.
    ///
    /// - Parameters:
    ///   - disclosure: The last run's disclosure, or `nil` before the first Meaning run.
    ///   - beyondCount: Beyond-library hits shown under the list.
    ///   - pendingSetSize: The live document set's size, read only when `disclosure` is `nil`.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The sentences, joined by a space.
    public static func caption(disclosure: SemanticSearchBackend.Disclosure?, beyondCount: Int,
                               pendingSetSize: Int? = nil,
                               locale: Locale = .autoupdatingCurrent) -> String {
        parts(disclosure: disclosure, beyondCount: beyondCount, pendingSetSize: pendingSetSize, locale: locale)
            .joined(separator: " ")
    }

    /// The caption's parts, in order: the opening, then each thing the run owes the reader, one or two
    /// sentences apiece. The strip joins them; the sheet the strip's ⓘ opens shows each as a paragraph.
    ///
    /// - Parameters:
    ///   - disclosure: The last run's disclosure, or `nil` before the first Meaning run.
    ///   - beyondCount: Beyond-library hits shown under the list.
    ///   - pendingSetSize: The live document set's size, read only when `disclosure` is `nil`.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The parts.
    public static func parts(disclosure: SemanticSearchBackend.Disclosure?, beyondCount: Int,
                             pendingSetSize: Int? = nil,
                             locale: Locale = .autoupdatingCurrent) -> [String] {
        // The run's own record where there is one, a corpus-wide run's `nil` included; the next
        // run's set otherwise.
        let setSize = disclosure.map(\.rankedWithin) ?? pendingSetSize
        var parts: [String] = [opening(setSize: setSize, locale: locale)]
        guard let disclosure else { return parts }
        if disclosure.filtersApplied, disclosure.filteredOut > 0 {
            // Grouped, and singular at one (row *1.1's copy pass*, answer 416).
            parts.append(CountCopy.phrase(
                disclosure.filteredOut,
                one: String(localized: "search.meaning.strip.filtered.one",
                            defaultValue: "Your filters removed %@ match."),
                many: String(localized: "search.meaning.strip.filtered.many",
                             defaultValue: "Your filters removed %@ matches."),
                locale: locale))
        }
        if disclosure.beyondUncheckedByFilters, beyondCount > 0 {
            parts.append(String(
                localized: "search.meaning.strip.beyondUnchecked",
                defaultValue: "Matches in volumes you haven’t downloaded are checked against your volume scope only, not your other filters."))
        }
        if disclosure.notIndexedHere > 0 {
            parts.append(SemanticUnscoredCopy.notIndexedHere(disclosure.notIndexedHere, locale: locale))
        }
        if disclosure.withoutVector > 0 {
            parts.append(SemanticUnscoredCopy.withoutVector(disclosure.withoutVector, locale: locale))
        }
        if disclosure.unscoredCandidates > 0 {
            // Inside a set the unscored are the reader's own documents, not candidates, and the
            // control that fetches their files is a different one.
            parts.append(disclosure.rankedWithin == nil
                ? SemanticUnscoredCopy.unscored(
                    candidates: disclosure.unscoredCandidates, volumes: disclosure.unscoredVolumes,
                    downloading: disclosure.downloadingVolumes, locale: locale)
                : SemanticUnscoredCopy.unranked(
                    members: disclosure.unscoredCandidates, volumes: disclosure.unscoredVolumes,
                    downloading: disclosure.downloadingVolumes, locale: locale))
        }
        return parts
    }

    /// The strip's first sentences: what a meaning search is, and where this one ranks.
    ///
    /// - Parameters:
    ///   - setSize: The size of the document set ranked inside, or `nil` for the whole series.
    ///   - locale: The locale that groups the count.
    /// - Returns: The sentences.
    public static func opening(setSize: Int?, locale: Locale = .autoupdatingCurrent) -> String {
        guard let setSize else {
            return String(
                localized: "search.meaning.strip.base",
                defaultValue: "Meaning search (experimental): ranked by what an AI model detects your question to mean, across the whole series — your exact words may not appear. Front matter and chapter headings aren’t reachable this way.")
        }
        guard setSize > 0 else {
            return String(
                localized: "search.meaning.strip.base.emptySet",
                defaultValue: "Meaning search (experimental): the set you’re searching within holds no documents on this device, so there is nothing to rank.")
        }
        return String(format: String(
            localized: "search.meaning.strip.base.within %@",
            defaultValue: "Meaning search (experimental): ranked by what an AI model detects your question to mean, inside the %@ you’re searching within — your exact words may not appear. Front matter and chapter headings aren’t reachable this way."),
            CountCopy.documents(setSize, locale: locale))
    }

    /// The heading over a Meaning search's matches in volumes not on this device, which a finished search also says to
    /// VoiceOver when they are all it found (#1918, A11Y-2).
    ///
    /// - Parameter count: How many such matches.
    /// - Returns: The heading.
    public static func beyondHeader(count: Int) -> String {
        String(format: String(localized: "search.meaning.beyond.header %@",
                              defaultValue: "In volumes you haven’t downloaded (%@)"),
               count.formatted())
    }

    /// The heading over ``emptyStatement(disclosure:locale:)``: "No semantic matches yet" where match files are what's
    /// missing, since a search with them may find some, and otherwise a keyword search's own "No Results" (L174, the owner's
    /// answer 800).
    ///
    /// - Parameter disclosure: The run's disclosure, or `nil` when it has none.
    /// - Returns: The heading.
    public static func emptyTitle(disclosure: SemanticSearchBackend.Disclosure?) -> String {
        guard let disclosure, disclosure.isEmptyForWantOfMatchFiles else { return ZeroResultCopy.title }
        return String(localized: "search.semantic.empty.title", defaultValue: "No semantic matches yet")
    }

    /// The sentence under that heading, which says why nothing is listed — a pure function so a test can pin each case.
    ///
    /// Nothing is ever too far from a search to be listed: the closest candidates are ranked with no threshold, inside a
    /// document set (#1577 lane 1) and across the series alike. So an empty list never means that nothing was close, which
    /// "Nothing in the scorable corpus reads close to this search." said here until L174, under a strip that read "Your
    /// filters removed 14 matches." Across the series the sentence names the first of these that holds:
    /// - the filters removed matches. A filter of volumes also drops the ones in volumes that aren't on the device, which
    ///   the disclosure doesn't count, so with nothing else to blame a filtered search says this too;
    /// - match files are missing for some of the closest candidates;
    /// - this device's index doesn't hold the matches.
    ///
    /// - Parameters:
    ///   - disclosure: The run's disclosure, or `nil` when it has none.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The sentence, or `nil` where the run leaves no reason to give.
    public static func emptyStatement(disclosure: SemanticSearchBackend.Disclosure?,
                                      locale: Locale = .autoupdatingCurrent) -> String? {
        guard let disclosure else { return nil }
        if let setSize = disclosure.rankedWithin {
            return SemanticUnscoredCopy.emptyInsideSet(
                setSize: setSize, ranked: disclosure.rankedCount ?? 0,
                filteredOut: disclosure.filteredOut,
                volumes: disclosure.unscoredVolumes, downloading: disclosure.downloadingVolumes,
                locale: locale)
        }
        if disclosure.isEmptyForWantOfMatchFiles {
            return SemanticUnscoredCopy.warming(volumes: disclosure.unscoredVolumes,
                                                downloading: disclosure.downloadingVolumes, locale: locale)
        }
        if disclosure.filteredOut == 0, disclosure.notIndexedHere > 0 {
            return String(localized: "search.semantic.empty.notIndexed",
                          defaultValue: "None of the matches the app found is in this device’s index.")
        }
        guard disclosure.filtersApplied else { return nil }
        return String(localized: "search.semantic.empty.filtered",
                      defaultValue: "None of the matches the app found passes all of your filters. Try changing or removing one.")
    }
}

extension SemanticSearchBackend.Disclosure {
    /// Whether missing match files are why the run listed nothing. It's read only of a run that did.
    ///
    /// Inside a document set they are when no member could be ranked and some of them want a file. Across the series they
    /// are unless the filters removed a match, which is a reason the reader can act on at once.
    var isEmptyForWantOfMatchFiles: Bool {
        guard unscoredVolumes > 0 else { return false }
        return rankedWithin.map { $0 > 0 && rankedCount == 0 } ?? (filteredOut == 0)
    }
}

// MARK: - SemanticUnscoredCopy

/// What a meaning search says about the candidates it could not score, in the variant the match
/// files' state makes true (#1527). Both search surfaces — the Meaning mode and the keyword
/// fallback — read it, so the two cannot disagree about whether anything is downloading.
///
/// "Downloading" is claimed only when every unscored volume has a download under way: the searcher
/// asked for each volume's file (it asks only for its top candidates' volumes) and
/// `AppState.requestSemanticShardForSearch` answered that a fetch started or is running. Otherwise
/// the sentence points to **Download Match Files for Every Volume** in Settings: a meaning search ranks
/// the whole series, so the volumes it could not score are usually ones the reader has not
/// downloaded, and that is the one control that fetches their files. **Download Missing Match Files**
/// fetches files only for downloaded volumes, and is not on screen when every downloaded volume has
/// its file, which with Download With Volumes on is the ordinary state (review round 1).
///
/// ## Inside a document set the pair is a different one (#1577 lane 1)
///
/// A search inside a working corpus or a History scope ranks the reader's own documents, so what
/// went unscored there is so many *documents*, not possible matches, and the files wanted are for
/// volumes the reader has: **Download Missing Match Files** is the control, where the corpus-wide
/// sentences rightly name Download Match Files for Every Volume.
/// ``unranked(members:volumes:downloading:locale:)`` and
/// ``emptyInsideSet(setSize:ranked:filteredOut:volumes:downloading:locale:)`` word that case,
/// and the pair above stays as it is for the corpus-wide search and the keyword fallback.
/// ``withoutVector(_:locale:)`` is the third thing a set can hold: a member no search can rank.
/// ``notIndexedHere(_:locale:)`` is for either kind of search: a close match that was ranked and
/// that this device's index has no row to list.
///
/// Version history:
///   1.0 — Session 2026-09-30: #1527, the owner's two variants
///   1.1 — Session 2026-09-30, review round 1: the not-downloading pair names Download Vectors for
///         Every Volume, and the downloading pair counts through `CountCopy` (`.v2` keys)
///   1.2 — #1577 lane 1: the sentences for a search inside a document set
///   1.3 — 2026-11-24: FRUS Explorer Light's S27a — moved into FRUSCoreKit unchanged from
///         `SemanticMeaningModeViews.swift`, with the strip that says them
public enum SemanticUnscoredCopy {

    /// Whether the "downloading" variant is true: something is unscored and every unscored volume
    /// has a download under way.
    ///
    /// - Parameters:
    ///   - volumes: Distinct volumes whose candidates went unscored.
    ///   - downloading: Of those, the ones with a download under way.
    /// - Returns: `true` for the downloading variant.
    public static func isDownloading(volumes: Int, downloading: Int) -> Bool {
        volumes > 0 && downloading >= volumes
    }

    /// The results caption's unscored sentence.
    ///
    /// - Parameters:
    ///   - candidates: Candidate documents dropped for want of a match file.
    ///   - volumes: Distinct volumes those came from.
    ///   - downloading: Of those volumes, the ones with a download under way.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The sentence.
    public static func unscored(candidates: Int, volumes: Int, downloading: Int,
                                locale: Locale = .autoupdatingCurrent) -> String {
        if isDownloading(volumes: volumes, downloading: downloading) {
            return String(format: String(
                localized: "search.semantic.results.unscored.v2 %@ %@",
                defaultValue: "The app couldn’t rank %1$@ in %2$@ yet; their match files are downloading."),
                possibleMatches(candidates, locale: locale), CountCopy.volumes(volumes, locale: locale))
        }
        return String(format: String(
            localized: "search.semantic.results.unscored.notFetching %@ %@",
            defaultValue: "The app couldn’t rank %1$@ in %2$@. Download Match Files for Every Volume in Settings fetches their match files."),
            possibleMatches(candidates, locale: locale), CountCopy.volumes(volumes, locale: locale))
    }

    /// The empty state's sentence when nothing could be scored.
    ///
    /// - Parameters:
    ///   - volumes: Distinct volumes whose candidates went unscored.
    ///   - downloading: Of those volumes, the ones with a download under way.
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    /// - Returns: The sentence.
    public static func warming(volumes: Int, downloading: Int,
                               locale: Locale = .autoupdatingCurrent) -> String {
        if isDownloading(volumes: volumes, downloading: downloading) {
            return String(format: String(
                localized: "search.semantic.empty.warming.v2 %@",
                defaultValue: "Match files for %@ are still downloading in the background. Searching again in a moment may find more."),
                CountCopy.volumes(volumes, locale: locale))
        }
        return String(format: String(
            localized: "search.semantic.empty.notFetching %@",
            defaultValue: "Match files for %@ are required. Use Download Match Files for Every Volume in Settings to get the data needed to run this search."),
            CountCopy.volumes(volumes, locale: locale))
    }

    /// The strip's sentence for members of a document set whose match files are not on the device.
    ///
    /// - Parameters:
    ///   - members: Members of the set not ranked for want of a match file.
    ///   - volumes: Distinct volumes those are in.
    ///   - downloading: Of those volumes, the ones with a download under way.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The sentence.
    public static func unranked(members: Int, volumes: Int, downloading: Int,
                                locale: Locale = .autoupdatingCurrent) -> String {
        if isDownloading(volumes: volumes, downloading: downloading) {
            return String(format: String(
                localized: "search.meaning.strip.unranked.downloading %@ %@",
                defaultValue: "The app couldn’t rank %1$@ in %2$@ yet; their match files are downloading."),
                CountCopy.documents(members, locale: locale), CountCopy.volumes(volumes, locale: locale))
        }
        return String(format: String(
            localized: "search.meaning.strip.unranked.notFetching %@ %@",
            defaultValue: "The app couldn’t rank %1$@ in %2$@: their match files aren’t on this device. Download Missing Match Files in Settings fetches the files for volumes you’ve downloaded."),
            CountCopy.documents(members, locale: locale), CountCopy.volumes(volumes, locale: locale))
    }

    /// The strip's sentence for close matches this device's index holds no row for, in a search
    /// of the series and inside a set alike.
    ///
    /// It names no cause, because the app cannot tell which applies: the volume here is older
    /// than the build's match data, or newer, or its indexing was cut short.
    ///
    /// - Parameters:
    ///   - count: Ranked hits in indexed volumes with no row in the index.
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    /// - Returns: The sentence.
    public static func notIndexedHere(_ count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        CountCopy.phrase(
            count,
            one: String(localized: "search.meaning.strip.notIndexed.one",
                        defaultValue: "Of the close matches, %@ isn’t listed: this device’s index doesn’t hold that document."),
            many: String(localized: "search.meaning.strip.notIndexed.many",
                         defaultValue: "Of the close matches, %@ aren’t listed: this device’s index doesn’t hold those documents."),
            locale: locale)
    }

    /// The strip's sentence for members of a document set that have no vector at all.
    ///
    /// Short on purpose. It follows the opening, which has just said that front matter and
    /// chapter headings are not reachable this way, and the strip sits in the top inset of an
    /// iPhone, above the results it describes.
    ///
    /// - Parameters:
    ///   - count: Members the bundled vectors hold no row for.
    ///   - locale: The locale that groups the count; the user's own unless a test passes one.
    /// - Returns: The sentence.
    public static func withoutVector(_ count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        CountCopy.phrase(
            count,
            one: String(localized: "search.meaning.strip.withoutVector.one",
                        defaultValue: "Of the documents in the set, %@ has no match data and can’t be ranked."),
            many: String(localized: "search.meaning.strip.withoutVector.many",
                         defaultValue: "Of the documents in the set, %@ have no match data and can’t be ranked."),
            locale: locale)
    }

    /// The empty state's sentence when a search inside a document set has no row to show.
    ///
    /// A set is ranked whole and with no threshold, so an empty list never means that nothing
    /// was close. It has one of five causes, and the sentence names the one that applies: the set
    /// is empty on this device; none of its members was ranked because match files are missing;
    /// none was ranked because none has a vector; members were ranked and the other filters then
    /// removed the closest of them; or members were ranked, no filter removed any, and none of
    /// the closest is in this device's index. The app never blames a filter that removed nothing.
    ///
    /// - Parameters:
    ///   - setSize: The size of the set the search ran inside.
    ///   - ranked: Members scored, before the list was cut to its length and filtered.
    ///   - filteredOut: Ranked hits the other filters removed (`Disclosure.filteredOut`).
    ///   - volumes: Distinct volumes whose members went unranked for want of a match file.
    ///   - downloading: Of those volumes, the ones with a download under way.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The sentence.
    public static func emptyInsideSet(setSize: Int, ranked: Int, filteredOut: Int,
                                      volumes: Int, downloading: Int,
                                      locale: Locale = .autoupdatingCurrent) -> String {
        guard setSize > 0 else {
            return String(localized: "search.semantic.empty.set.none",
                          defaultValue: "The set you are searching within holds no documents on this device, so there is nothing to rank.")
        }
        guard ranked == 0 else {
            return filteredOut > 0
                ? String(localized: "search.semantic.empty.set.filtered",
                         defaultValue: "None of the closest matches inside the documents you are searching within passes your other filters.")
                : String(localized: "search.semantic.empty.set.notIndexed",
                         defaultValue: "None of the closest matches inside the documents you are searching within is indexed on this device.")
        }
        guard volumes > 0 else {
            return String(localized: "search.semantic.empty.set.noVectors",
                          defaultValue: "None of the documents you are searching within can be ranked by meaning: the app has no match data for them. Front matter and chapter headings never have any.")
        }
        if isDownloading(volumes: volumes, downloading: downloading) {
            return String(format: String(
                localized: "search.semantic.empty.set.warming %@",
                defaultValue: "Match files for %@ are still downloading in the background. Searching again in a moment may rank the documents you are searching within."),
                CountCopy.volumes(volumes, locale: locale))
        }
        return String(format: String(
            localized: "search.semantic.empty.set.notFetching %@",
            defaultValue: "The documents you are searching within could not be ranked: match files for %@ are not on this device. Download Missing Match Files in Settings fetches the files for volumes you have downloaded."),
            CountCopy.volumes(volumes, locale: locale))
    }

    /// "1 possible match", "1,204 possible matches" — the count both caption variants lead with.
    private static func possibleMatches(_ count: Int, locale: Locale) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "search.semantic.possibleMatches.one",
                                     defaultValue: "%@ possible match"),
                         many: String(localized: "search.semantic.possibleMatches.many",
                                      defaultValue: "%@ possible matches"),
                         locale: locale)
    }
}

// MARK: - SemanticFallbackCopy

/// What the keyword fallback says over its results (V-5 s3): that they are ranked by meaning, across the whole
/// series and not under the filters, and what it could not score (#1527).
///
/// Version history:
///   1.0 — 2026-11-24: FRUS Explorer Light's S27a — moved into FRUSCoreKit unchanged from
///          `SemanticSearchFallbackView.disclosureCaption`, which calls it
///   1.1 — row L172 (the owner's answer 744): and what the percentage on each match means
public enum SemanticFallbackCopy {

    /// The honesty block: meaning-based, what the percentage means, filter-blind, and what was dropped.
    ///
    /// - Parameters:
    ///   - unscored: Candidates dropped for want of a match file.
    ///   - unscoredVolumes: Distinct volumes those came from.
    ///   - downloadingVolumes: Of those, the ones with a download under way.
    ///   - filtersActive: Whether the keyword search had filters, which the fallback does not apply.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The caption.
    public static func caption(unscored: Int, unscoredVolumes: Int, downloadingVolumes: Int, filtersActive: Bool,
                               locale: Locale = .autoupdatingCurrent) -> String {
        var parts: [String] = [String(
            localized: "search.semantic.results.caption",
            defaultValue: "Ranked by meaning, not keywords, across the whole series, so your exact words may not appear.")]
        // Beside the sentence that says how the matches are ranked, and before the two that say what this list leaves out.
        parts.append(SemanticScoreCopy.explanation(insideASet: false))
        if filtersActive {
            parts.append(String(localized: "search.semantic.results.filters",
                                defaultValue: "Your filters aren’t applied here."))
        }
        if unscored > 0 {
            parts.append(SemanticUnscoredCopy.unscored(
                candidates: unscored, volumes: unscoredVolumes, downloading: downloadingVolumes, locale: locale))
        }
        return parts.joined(separator: " ")
    }
}

// MARK: - SemanticModelOfferCopy

/// The paragraph of the card that offers the Meaning search's model, for the surface that mounts it.
///
/// The words of the app's `SemanticModelOfferCard`, whose `offerText(followsKeywordSearch:)` forwards here.
///
/// Version history:
///   1.0 — 2026-12-09 (row Copy-6m): moved into FRUSCoreKit unchanged from `SemanticModelOfferCard.offerText`
public enum SemanticModelOfferCopy {

    /// The card's paragraph.
    ///
    /// - Parameter followsKeywordSearch: Whether the card stands under a keyword search that found nothing (the
    ///   zero-result fallback), or in Meaning mode's own empty state, where no keyword search ran.
    /// - Returns: The sentence, ending in both cases with the size of the download and where the model runs.
    public static func offerText(followsKeywordSearch: Bool) -> String {
        followsKeywordSearch
            ? String(
                localized: "search.semantic.offer.body",
                defaultValue: "Keyword search found nothing, but the app can also search by what an AI model detects your question to mean — including questions whose words never appear in the documents. The model is a one-time 310 MB download and runs entirely on this device.")
            : String(
                localized: "search.semantic.offer.body.meaning",
                defaultValue: "A Meaning search ranks documents by what an AI model detects your question to mean, including questions whose words never appear in the documents. The model is a one-time 310 MB download and runs entirely on this device.")
    }
}
