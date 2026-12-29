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

#if canImport(WordCloudKit)
import WordCloudKit
#endif

// MARK: - WordCloudAnalyticsExport

/// The methods statement the Word Cloud stamps on a CSV export, the caption under an exported image's title, and the
/// sentences and rules they are built from.
///
/// The view passes what its screen holds: the scope's title, the loaded result and its lens with the lens's name, a
/// working corpus's coverage, the Word Cloud's settings (its tuning, the boilerplate switch and the sizes of the
/// reader's stop lists, which the app reads from its settings), the words hidden by hand, the Distinctive ranking, and
/// the volumes indexed. Its old names on `WordCloudDisplayState` forward here.
///
/// Version history:
///   1.0 — 2026-12-05 (row Copy-1b): moved out of `WordCloudView` (`cloudProvenance` and
///          `cloudFigureCaption(drawnTerms:)`) and `WordCloudDisplayState` (the Population, coverage and stop-lists
///          caveats, the caption's drawn-terms segment, the counted-as-printed and compared-as-printed rules with
///          the sentences they decide, and the keyness axis label) into FRUSCoreKit, public, so the export proofs call
///          the builders the view calls (the owner's answer 232); the counts are grouped in a locale a host passes, the
///          reader's own by default
///   1.1 — 2026-12-06 (row L118, the owner's answer 237): takes the device's volumes set against the catalog
///          (`AnalyticsProvenance.IndexedVolumes`) where it took their count, so the corpus caveat says the counts
///          cover the whole series on a device that has indexed every cataloged volume
///   1.2 — 2026-12-06 (row L118, the owner's answer 263, "Date online check"): passes what the device's volumes
///          cover of the series (`AnalyticsProvenance.IndexedVolumes.coverage`), so the corpus caveat claims the whole
///          series only with the day the app checked it online, and otherwise names the volumes this version offers
///   1.3 — 2026-12-17 (row L137, #2239, the owner's answer 652): under a Distinctive ranking the Population caveat and
///          the caption count the series' documents the ranking counted, and the caveats say what it leaves out
///   1.4 — 2026-12-18 (row L139, #2229): the keyness candidates' caveat says *at least 1 time* at one, through
///          `CountCopy.phrase`
///   1.5 — 2026-12-19 (#2197): where the host's volumes are: the coverage caveat takes a place
///          (`coverageCaveat(_:place:)`), the statement reads its indexed volumes' and the caption its host's; on a
///          server, as the web edition's are, a working corpus's documents are indexed on this server
///   1.6 — 2026-12-22 (row L172, the owner's answer 837): the reference's coverage says that a rarer word has an empty
///          cell in the table, as it now has, where it said that the word was marked
///   1.7 — 2026-12-22 (row L172, the owner's answers 740 and 786): a saved search's cloud says that it counts the search's
///          first results alone (``SavedSearchCut``), in the CSV's caveats and in the image's caption
///   1.8 — 2026-12-23 (row L176, the owner's answer 837): a saved table says that its counts take in each document's
///         heading, source note and footnotes, what its lens is, and, for Distinctive words, the two totals its scores are
///         worked out from in place of a share column it hasn't got; and a picture's caption names the lens, the colors of
///         Sentiment, and the words hidden by hand
public enum WordCloudAnalyticsExport {

    // MARK: The statement

    /// The methods statement for a word-cloud export.
    ///
    /// `appliesDocumentDating` is **false**: a cloud counts tokens across whatever documents its scope resolves to and
    /// never reads a date, so the shared dating rule and the year-range line would both describe work this export did
    /// not do.
    ///
    /// The caveats disclose what the picture cannot: **every** filter that removed a word before it could be counted,
    /// and — the ones that most affect a reader's trust — the user's own hand hides and personal stop lists.
    ///
    /// Getting this list complete matters more than usual, because a word never counted is also absent from
    /// `totalTokenCount`, which is the share column's denominator. A caveat that names only some of the filters
    /// therefore mis-describes the numbers themselves, not just the selection.
    ///
    /// - Parameters:
    ///   - title: The scope's title, which names the figure and is the statement's scope.
    ///   - result: The loaded result: the documents and the words it counted, and how its words were counted. Under a
    ///     Distinctive ranking the Population caveat states its count of the series' documents, which the ranking
    ///     counted (row L137, #2239).
    ///   - lens: The lens in force.
    ///   - lensLabel: The lens's name, as its chip names it.
    ///   - coverage: What a working corpus amounts to on the device, or `nil` for a scope that is not one.
    ///   - searchCut: How much of a saved search is counted, or `nil` for any other scope and for a search counted whole.
    ///   - tuning: The Word Cloud's tuning, as the scope was counted with it.
    ///   - excludeBoilerplate: Whether FRUS boilerplate was removed.
    ///   - hiddenByHand: The words hidden by hand in this cloud, for good or for this session.
    ///   - globalStops: The words on the reader's global stop list.
    ///   - lensStops: The words on the reader's stop list for the lens.
    ///   - ranking: The Distinctive ranking, or `nil` when the cloud is ranked by frequency.
    ///   - indexedVolumes: The volumes indexed on the device, set against the series as the host last checked it:
    ///     the corpus caveat names their count, or says they cover the whole series as checked online, with the
    ///     reader's day of the check, or every volume this version offers when the host has not checked (row L118).
    ///   - locale: The locale that groups the counts; the reader's own unless a host passes one.
    /// - Returns: The statement.
    public static func provenance(title: String, result: WordCloudResult, lens: WordCloudLens, lensLabel: String,
                                  coverage: WorkingCorpusResolution?, searchCut: SavedSearchCut? = nil,
                                  tuning: WordCloudTuning,
                                  excludeBoilerplate: Bool, hiddenByHand: Int, globalStops: Int, lensStops: Int,
                                  ranking: KeynessCloud.Ranking?, indexedVolumes: AnalyticsProvenance.IndexedVolumes,
                                  locale: Locale = .autoupdatingCurrent) -> AnalyticsProvenance {
        // Under a Distinctive ranking, the series' documents the ranking counted (row L137, #2239).
        let counted = ranking == nil ? nil : result.series
        var caveats: [String] = [
            // The total is LENS-SCOPED: under every lens but "All terms" the tokenizer only
            // counts words that pass the lens gate, so this total — and every share computed from
            // it — describes that lens's vocabulary, not the scope's whole text.
            populationCaveat(documentCount: counted?.documentCount ?? result.documentCount,
                             totalTokens: counted?.totalTokenCount ?? result.totalTokenCount,
                             lens: lens, seriesTokens: ranking?.referenceTotal, locale: locale),
        ]
        // A working corpus's coverage (L65), beside the Population caveat it qualifies: the counts are of the documents
        // indexed here, which may be fewer than the corpus names.
        if let coverageLine = coverageCaveat(coverage, place: indexedVolumes.place) {
            caveats.append(coverageLine)
        }
        // And how much of a saved search was counted (L172), which the scope's name does not say.
        if let searchCut {
            caveats.append(searchCut.exportSentence(countingDocuments: counted?.documentCount, locale: locale))
        }
        caveats += [
            String(format: String(localized: "wordcloud.export.caveat.stopwords %@ %@",
                                  defaultValue: "Stopwords: common English words are always removed. FRUS boilerplate (telegram, department, embassy…) is %@; classification markings, months, and weekdays (secret, confidential, january…) are %@."),
                   excludeBoilerplate
                   ? String(localized: "wordcloud.export.caveat.stopwords.excluded", defaultValue: "also removed")
                   : String(localized: "wordcloud.export.caveat.stopwords.kept", defaultValue: "kept"),
                   tuning.filterMarkings
                   ? String(localized: "wordcloud.export.caveat.stopwords.excluded", defaultValue: "also removed")
                   : String(localized: "wordcloud.export.caveat.stopwords.kept", defaultValue: "kept")),
            tuningCaveat(tuning, locale: locale),
        ]
        // Two distinct kinds of user curation, and they act at different points, so they are stated
        // separately rather than added together:
        //  - the SESSION hide removes a word from an already-counted result, so it leaves the
        //    total alone;
        //  - a personal stop list removes the word BEFORE counting, so it also shrinks the
        //    total. Nothing else in the file reveals either one.
        if hiddenByHand > 0 {
            // #1374 review, round 1: the verb and pronouns agree with the count, so each form is
            // a whole sentence.
            caveats.append(CountCopy.phrase(
                hiddenByHand,
                one: String(localized: "wordcloud.export.caveat.hidden.one",
                            defaultValue: "Hidden words: %@ word was hidden by hand in this cloud and is absent from this export. It was counted before being hidden, so it remains in the total above."),
                many: String(localized: "wordcloud.export.caveat.hidden.many",
                             defaultValue: "Hidden words: %@ words were hidden by hand in this cloud and are absent from this export. They were counted before being hidden, so they remain in the total above."),
                locale: locale))
        }
        if let stopLists = stopListsCaveat(globalStops: globalStops,
                                           lensStops: lensStops,
                                           lensLabel: lensLabel,
                                           locale: locale) {
            caveats.append(stopLists)
        }
        if let ranking {
            // The owner's wording (row 1.1's copy pass, answer 452): "series" for "corpus", the counts grouped and the
            // day month first. A reference with no day drops the clause, where it read "was generated unknown".
            let retained = ranking.referenceRetained.formatted(.number.locale(locale))
            let distinct = ranking.referenceDistinct.formatted(.number.locale(locale))
            if let stamp = ranking.generated {
                caveats.append(String(format: String(
                    localized: "wordcloud.export.caveat.keyness %@ %@ %@",
                    defaultValue: "Keyness: each word is scored against a built-in reference for the whole FRUS series. That reference covers %1$@ of the series’ %2$@ distinct words for this lens, and was made on %3$@. Only words used more here than in the series are listed. A word this scope conspicuously avoids is a real finding, and this table does not carry it."),
                    retained, distinct, AnalyticsProvenance.dayText(ofStamp: stamp, locale: locale) ?? stamp))
            } else {
                caveats.append(String(format: String(
                    localized: "wordcloud.export.caveat.keyness.undated %@ %@",
                    defaultValue: "Keyness: each word is scored against a built-in reference for the whole FRUS series. That reference covers %1$@ of the series’ %2$@ distinct words for this lens. Only words used more here than in the series are listed. A word this scope conspicuously avoids is a real finding, and this table does not carry it."),
                    retained, distinct))
            }
            // What Distinctive counts, as the reference does (row L137, #2239, the owner's answer 652).
            caveats.append(String(localized: "wordcloud.export.caveat.keyness.documents",
                                  defaultValue: "Distinctive counts the scope’s documents alone, as the reference does. It leaves out each volume’s front matter and the editors’ notes that open its chapters."))
            // The floor is the one the ranking held (`KeynessCloud.minimumScopeCount(for:)`, #2080), which the ranking
            // carries; it is not restated here.
            caveats.append(ranking.rankedAmongTopFrequent
                ? String(format: String(
                    localized: "wordcloud.export.caveat.keyness.truncated %@",
                    defaultValue: "Keyness candidates: only this scope’s %@ most frequent words were scored, so a word that is rare here but unique to it is outside this ranking."),
                    ranking.candidateCount.formatted(.number.locale(locale)))
                : CountCopy.phrase(
                    ranking.minimumScopeCount,
                    one: String(localized: "wordcloud.export.caveat.keyness.complete.one",
                                defaultValue: "Keyness candidates: every word occurring at least %@ time in this scope was scored."),
                    many: String(localized: "wordcloud.export.caveat.keyness.complete.many",
                                 defaultValue: "Keyness candidates: every word occurring at least %@ times in this scope was scored."),
                    locale: locale))
            if ranking.referenceCutoffCount > 1 {
                caveats.append(String(format: String(
                    localized: "wordcloud.export.caveat.keyness.cutoff.v2 %@",
                    defaultValue: "Reference coverage: the reference counts only words occurring at least %@ times across the series. A rarer word has an empty cell in the last column. It is scored as though the series never used it. Treat a high score on a rare word with care."),
                    ranking.referenceCutoffCount.formatted(.number.locale(locale))))
            }
        }
        // How the words were counted, when it was not in dictionary forms (#1373): a CSV that leaves
        // the app has no header above it to say so.
        if let printed = countedAsPrintedCaveat(result, lens: lens) {
            caveats.append(printed)
        }
        // And what they were scored against, when that was the reference counted as printed (#1608).
        if let compared = comparedAsPrintedCaveat(ranking) {
            caveats.append(compared)
        }
        if let kind = kindOfWordCaveat(lens) {
            caveats.append(kind)
        }
        return AnalyticsProvenance(
            // Named rather than reusing the bare scope title, which is also the Scope: line — a
            // preamble that prints the same long volume title twice reads like a bug.
            figureTitle: String(format: String(localized: "wordcloud.export.figureTitle %@",
                                               defaultValue: "Word Cloud — %@"), title),
            // Not a constant: under keyness the ranking is not by frequency, and a plate or CSV
            // that says it is would be a positive assertion of the wrong method — the one thing an
            // exported research artefact must never do. Driven by whether a ranking EXISTS, not by
            // the measure picked: an export taken while keyness is picked but unavailable has
            // frequency rows.
            axisLabel: ranking != nil
                ? keynessAxisLabel(for: ranking)
                : String(localized: "wordcloud.export.axis",
                         defaultValue: "Ranked by frequency across the scope’s documents"),
            scopeLabel: title,
            indexedVolumeCount: indexedVolumes.count,
            seriesCoverage: indexedVolumes.coverage,
            yearRange: nil,
            appliesDocumentDating: false,
            // Deliberately nil in BOTH measures. `AnalyticsProvenance.valueModeCaveat` appends a
            // fixed sentence explaining that "a share is that period's matching documents divided by
            // all indexed documents in the same period" — true of the Corpus Analytics charts it was
            // written for, and nonsense above a word cloud, which has no periods and (under keyness)
            // no share column at all. The measure travels in `axisLabel` and the caveats instead.
            valueMode: nil,
            extraCaveats: caveats,
            // PV-1: the volumes' words, counted through this app's lexicons and stopwords — and, for keyness, scored
            // against its bundled reference (`keyness-baseline.json`, or `keyness-baseline-printed.json`
            // for a cloud counted as printed; both `.appWordLists`).
            sources: [.frusText, .appWordLists]
        )
    }

    // MARK: The image's caption

    /// The identifying facts printed under the cloud's title in an exported image.
    ///
    /// Deliberately **not** the shared `captionLines`, whose second line leads with the scope — on a cloud the scope is
    /// already the heading directly above, so repeating it wasted the line and pushed the export date off the end.
    /// These are the facts the picture itself cannot carry.
    ///
    /// - Parameters:
    ///   - statement: The cloud's statement (``provenance(title:result:lens:lensLabel:coverage:tuning:excludeBoilerplate:hiddenByHand:globalStops:lensStops:ranking:indexedVolumes:locale:)``),
    ///     whose export date the caption prints.
    ///   - result: The loaded result. Under a Distinctive ranking the caption counts its series' documents, which the
    ///     ranking counted (row L137, #2239).
    ///   - lens: The lens in force.
    ///   - lensLabel: The lens's name, as its chip names it. The caption gives it for every lens but All terms, since two
    ///     pictures of one scope under two lenses had the same caption (row L176, the owner's answer 837).
    ///   - hiddenByHand: The words hidden by hand in this cloud, for good or for this session.
    ///   - coverage: What a working corpus amounts to on the device, or `nil` for a scope that is not one.
    ///   - searchCut: How much of a saved search is counted, or `nil` for any other scope and for a search counted whole.
    ///   - drawnTerms: How many words the layout actually placed. The cloud can rank many more than the plate draws,
    ///     so this is counted from the placements — a caption built from the cloud's words would claim words the
    ///     reader cannot find.
    ///   - offeredTerms: How many words the layout was offered.
    ///   - ranking: The Distinctive ranking the cloud is sized by, or `nil` when it is sized by frequency.
    ///   - host: The host the counts, the credit and the date are written for.
    /// - Returns: The caption line.
    public static func figureCaption(statement: AnalyticsProvenance, result: WordCloudResult, lens: WordCloudLens,
                                     lensLabel: String, hiddenByHand: Int,
                                     coverage: WorkingCorpusResolution?, searchCut: SavedSearchCut? = nil,
                                     drawnTerms: Int, offeredTerms: Int,
                                     ranking: KeynessCloud.Ranking?, host: AnalyticsProvenance.Host) -> String {
        [
            // Through `CountCopy` (#1374): the ungrouped number reached the exported PNG. Under a Distinctive ranking,
            // the series' documents it counted (row L137, #2239).
            CountCopy.documents((ranking == nil ? nil : result.series?.documentCount) ?? result.documentCount,
                                locale: host.locale),
            // A working corpus's own sentence (L65): how many of its documents this device had indexed when the
            // plate was made, or the server where the host's volumes are on one (#2197). `nil`, and so absent, for
            // every other scope.
            coverage?.coverageDescription(for: host.place),
            // How much of a saved search was counted (L172), as a segment: the sentence without its period.
            searchCut.map {
                String($0.exportSentence(countingDocuments: ranking == nil ? nil : result.series?.documentCount,
                                         locale: host.locale).dropLast())
            },
            lensCaptionSegment(lens, label: lensLabel),
            hiddenByHand > 0
                ? CountCopy.phrase(hiddenByHand,
                                   one: String(localized: "wordcloud.export.caption.hidden.one",
                                               defaultValue: "%@ word hidden by hand"),
                                   many: String(localized: "wordcloud.export.caption.hidden.many",
                                                defaultValue: "%@ words hidden by hand"),
                                   locale: host.locale)
                : nil,
            figureCaptionTerms(drawn: drawnTerms, of: offeredTerms, locale: host.locale),
            // Without this a keyness plate and a frequency plate are indistinguishable once they
            // leave the app, and they are answers to different questions.
            ranking != nil
                ? String(localized: "wordcloud.export.caption.keyness",
                         defaultValue: "sized by how clearly each word stands out against the whole FRUS series")
                : String(localized: "wordcloud.export.caption.frequency",
                         defaultValue: "sized by frequency"),
            // The same holds for a plate counted as printed beside one counted in dictionary
            // forms (#1373), and for one whose Distinctive sizing compared printed forms (#1608).
            // `nil`, and so absent, for every other cloud.
            printedFormsCaptionSegment(result, lens: lens, ranking: ranking),
            AnalyticsProvenance.appCredit(for: host),
            statement.formattedDate(for: host),
        ].compactMap { $0 }.joined(separator: " · ")
    }

    /// The caption's segment for the lens: its name, or for Sentiment what its two colors mean, which a picture had
    /// nothing to say of. `nil` under All terms.
    ///
    /// - Parameters:
    ///   - lens: The lens in force.
    ///   - label: Its name, as its chip names it.
    /// - Returns: The segment, or `nil`.
    public static func lensCaptionSegment(_ lens: WordCloudLens, label: String) -> String? {
        switch lens {
        case .allTerms:
            nil
        case .sentiment:
            String(localized: "wordcloud.export.caption.sentiment",
                   defaultValue: "Sentiment: positive words in green, negative in red")
        case .people, .places, .organizations, .topics, .actions, .descriptors, .concepts:
            label
        }
    }

    /// "40 of 1,204 terms drawn" — the exported image's caption segment for what the plate placed.
    ///
    /// The drawn count went through a `%lld` (#1374). The scan flags only a count set before a noun, so it saw the
    /// second figure and never this one; this function is its guard.
    ///
    /// - Parameters:
    ///   - drawn: How many words the layout placed on the plate.
    ///   - total: How many words the layout was offered.
    ///   - locale: The locale that groups the counts; the reader's own unless a host passes one.
    /// - Returns: The caption segment.
    public static func figureCaptionTerms(drawn: Int, of total: Int, locale: Locale = .autoupdatingCurrent) -> String {
        String(format: String(localized: "wordcloud.export.caption.terms %@ %@",
                              defaultValue: "%1$@ of %2$@"),
               drawn.formatted(.number.locale(locale)),
               CountCopy.phrase(total,
                                one: String(localized: "wordcloud.export.caption.terms.one",
                                            defaultValue: "%@ term drawn"),
                                many: String(localized: "wordcloud.export.caption.terms.many",
                                             defaultValue: "%@ terms drawn"),
                                locale: locale))
    }

    // MARK: The caveats

    /// The export's Population caveat: which documents the counts cover and what of them is counted, then what the share
    /// column divides by, or for a Distinctive ranking, whose table has no share column, the two totals its scores are
    /// worked out from (row L176, the owner's answer 837).
    ///
    /// A count reads everything printed with a document. In the Berlin volume, *source* is counted 391 times, 336 of them
    /// in source notes, and nothing said so.
    ///
    /// Both figures went through `%lld`s under a hedged "document(s)" (#1374 review, round 1), so a scope's document
    /// count and its token total — which runs to six figures for one volume — printed ungrouped. The token total has no
    /// noun after it; this function is its guard.
    ///
    /// - Parameters:
    ///   - documentCount: Documents in the scope.
    ///   - totalTokens: Every word counted under the lens after the filters.
    ///   - lens: The lens in force, which says whether the words counted are all of them or of one kind.
    ///   - seriesTokens: Every word the reference counted across the series under the lens, for a Distinctive ranking, or
    ///     `nil` for a table by frequency.
    ///   - locale: The locale that groups the counts; the reader's own unless a host passes one.
    /// - Returns: The caveat.
    public static func populationCaveat(documentCount: Int, totalTokens: Int, lens: WordCloudLens, seriesTokens: Int? = nil,
                                        locale: Locale = .autoupdatingCurrent) -> String {
        let population = CountCopy.phrase(
            documentCount,
            one: String(localized: "wordcloud.export.caveat.population.one",
                        defaultValue: "Population: these counts cover the %@ document in this scope, with its heading, source note, and footnotes."),
            many: String(localized: "wordcloud.export.caveat.population.many",
                         defaultValue: "Population: these counts cover the %@ documents in this scope, with their headings, source notes, and footnotes."),
            locale: locale)
        let words = totalTokens.formatted(.number.locale(locale)), isEveryKind = lens == .allTerms
        let total: String
        if let seriesTokens {
            let series = seriesTokens.formatted(.number.locale(locale))
            total = isEveryKind
                ? CountCopy.phrase(
                    documentCount,
                    one: String(localized: "wordcloud.export.caveat.totals.all.one",
                                defaultValue: "The %1$@ document holds %2$@ words, counted after the filters below. The whole series holds %3$@, counted the same way."),
                    many: String(localized: "wordcloud.export.caveat.totals.all.many",
                                 defaultValue: "The %1$@ documents hold %2$@ words, counted after the filters below. The whole series holds %3$@, counted the same way."),
                    then: [words, series], locale: locale)
                : CountCopy.phrase(
                    documentCount,
                    one: String(localized: "wordcloud.export.caveat.totals.kind.one",
                                defaultValue: "The %1$@ document holds %2$@ words of this kind, counted after the filters below. The whole series holds %3$@, counted the same way."),
                    many: String(localized: "wordcloud.export.caveat.totals.kind.many",
                                 defaultValue: "The %1$@ documents hold %2$@ words of this kind, counted after the filters below. The whole series holds %3$@, counted the same way."),
                    then: [words, series], locale: locale)
        } else {
            total = String(format: isEveryKind
                ? String(localized: "wordcloud.export.caveat.share.all %@",
                         defaultValue: "The share column divides by %@, which is every word counted after the filters below. That is not the scope’s total word count.")
                : String(localized: "wordcloud.export.caveat.share.kind %@",
                         defaultValue: "The share column divides by %@, which is every word of this kind counted after the filters below. That is not the scope’s total word count, and these shares cannot be compared with those of another kind."),
                words)
        }
        return "\(population) \(total)"
    }

    /// What kind of word a table under a lens holds, and who says which words are of that kind: the device's language
    /// analysis for names and parts of speech, and FRUS Explorer's own lists for Concepts and Sentiment (row L176, the
    /// owner's answer 837). The file said of every lens that it is a "word list", which six of the eight are not.
    ///
    /// - Parameter lens: The lens in force.
    /// - Returns: The line, or `nil` under All terms.
    public static func kindOfWordCaveat(_ lens: WordCloudLens) -> String? {
        switch lens {
        case .allTerms:
            nil
        case .topics:
            String(localized: "wordcloud.export.caveat.kind.topics",
                   defaultValue: "Kind of word: only nouns, as the device’s language analysis picked them out.")
        case .actions:
            String(localized: "wordcloud.export.caveat.kind.actions",
                   defaultValue: "Kind of word: only verbs, as the device’s language analysis picked them out.")
        case .descriptors:
            String(localized: "wordcloud.export.caveat.kind.descriptors",
                   defaultValue: "Kind of word: only adjectives, as the device’s language analysis picked them out.")
        case .people:
            String(localized: "wordcloud.export.caveat.kind.people",
                   defaultValue: "Kind of word: only the names of people that the device’s language analysis picked out.")
        case .places:
            String(localized: "wordcloud.export.caveat.kind.places",
                   defaultValue: "Kind of word: only the names of places that the device’s language analysis picked out.")
        case .organizations:
            String(localized: "wordcloud.export.caveat.kind.organizations",
                   defaultValue: "Kind of word: only the names of organizations that the device’s language analysis picked out.")
        case .concepts:
            String(localized: "wordcloud.export.caveat.kind.concepts",
                   defaultValue: "Kind of word: only words on FRUS Explorer’s own list of concepts, such as “sovereignty” and “deterrence.”")
        case .sentiment:
            String(localized: "wordcloud.export.caveat.kind.sentiment",
                   defaultValue: "Kind of word: only words on FRUS Explorer’s own lists of positive and negative words, such as “peace” and “war.”")
        }
    }

    /// The CSV's tuning line: how short a word may be, how rarely it may occur, and whether a plural counts with its
    /// singular (the owner's wording in row *1.1's copy pass*, answer 395). The occurrence threshold is named only above
    /// one, since a minimum of one occurrence leaves nothing out; the length threshold is always at least two
    /// (`WordCloudTuning`), so it always leaves something out. Each threshold is a count and its noun, singular at one
    /// (#1374).
    ///
    /// - Parameters:
    ///   - tuning: The thresholds the cloud was counted with.
    ///   - locale: The locale that groups the counts; the reader's own unless a host passes one.
    /// - Returns: The caveat.
    public static func tuningCaveat(_ tuning: WordCloudTuning, locale: Locale = .autoupdatingCurrent) -> String {
        let length = CountCopy.phrase(tuning.minimumLength,
                                      one: String(localized: "wordcloud.export.caveat.tuning.characters.one",
                                                  defaultValue: "%@ character"),
                                      many: String(localized: "wordcloud.export.caveat.tuning.characters.many",
                                                   defaultValue: "%@ characters"),
                                      locale: locale)
        guard tuning.minimumCount > 1 else {
            return tuning.foldPlurals
                ? String(format: String(
                    localized: "wordcloud.export.caveat.tuning.folded %@",
                    defaultValue: "Tuning: words shorter than %@ are left out, and plurals are counted with their singulars."),
                    length)
                : String(format: String(
                    localized: "wordcloud.export.caveat.tuning.apart %@",
                    defaultValue: "Tuning: words shorter than %@ are left out, and plurals are counted apart from their singulars."),
                    length)
        }
        let rare = CountCopy.phrase(tuning.minimumCount,
                                    one: String(localized: "wordcloud.export.caveat.tuning.times.one",
                                                defaultValue: "%@ time"),
                                    many: String(localized: "wordcloud.export.caveat.tuning.times.many",
                                                 defaultValue: "%@ times"),
                                    locale: locale)
        return tuning.foldPlurals
            ? String(format: String(
                localized: "wordcloud.export.caveat.tuning.rare.folded %@ %@",
                defaultValue: "Tuning: words shorter than %1$@ and words occurring fewer than %2$@ are left out, and plurals are counted with their singulars."),
                length, rare)
            : String(format: String(
                localized: "wordcloud.export.caveat.tuning.rare.apart %@ %@",
                defaultValue: "Tuning: words shorter than %1$@ and words occurring fewer than %2$@ are left out, and plurals are counted apart from their singulars."),
                length, rare)
    }

    // A working corpus's coverage (L65). A corpus may name documents in volumes this device has not indexed, and the
    // count reads the index, so a corpus's cloud is of the documents indexed here. It says so in the corpus's own
    // sentence, both numbers always (`WorkingCorpusResolution.coverageDescription`): under the count on screen and in a
    // comparison column, in the CSV's caveats (``coverageCaveat(_:)``) and in an exported image's caption, where the
    // sentence is a segment.

    /// The CSV's coverage caveat for a working corpus's cloud (L65), or `nil` for any other scope: the corpus's own
    /// sentence, and, while some of its documents are not indexed here, that the counts leave those out.
    ///
    /// - Parameter coverage: What the corpus amounts to on this device, or `nil` for a scope that is not one.
    /// - Returns: The caveat, or `nil`.
    public static func coverageCaveat(_ coverage: WorkingCorpusResolution?) -> String? {
        guard let coverage else { return nil }
        if coverage.isComplete {
            return String(format: String(localized: "wordcloud.export.caveat.coverage %@",
                                         defaultValue: "Coverage: %@."), coverage.coverageDescription)
        }
        return String(format: String(localized: "wordcloud.export.caveat.coverage.partial %@",
                                     defaultValue: "Coverage: %@. These counts cover those documents alone. The working corpus’s other documents are in volumes this device has not indexed."),
                      coverage.coverageDescription)
    }

    /// The coverage caveat where the host's volumes are (#2197): on a server, which holds every volume it serves, as
    /// the web edition's does, the corpus's documents are indexed on this server, and its other documents are in
    /// volumes this server has not indexed.
    ///
    /// - Parameters:
    ///   - coverage: What the corpus amounts to where the host's volumes are, or `nil` for a scope that is not one.
    ///   - place: Where the host's volumes are. `.device` gives ``coverageCaveat(_:)``.
    /// - Returns: The caveat, or `nil`.
    public static func coverageCaveat(_ coverage: WorkingCorpusResolution?, place: LibraryPlace) -> String? {
        guard place == .server else { return coverageCaveat(coverage) }
        guard let coverage else { return nil }
        if coverage.isComplete {
            return String(format: String(localized: "wordcloud.export.caveat.coverage %@",
                                         defaultValue: "Coverage: %@."), coverage.coverageDescription(for: place))
        }
        return String(format: String(localized: "wordcloud.export.caveat.coverage.partial.server %@",
                                     defaultValue: "Coverage: %@. These counts cover those documents alone. The working corpus’s other documents are in volumes this server has not indexed."),
                      coverage.coverageDescription(for: place))
    }

    /// The export's personal stop-lists caveat: how many words each of the reader's own lists took out before
    /// counting, naming only the lists that took something out (#1478).
    ///
    /// It was one sentence for both lists, "%lld word(s) from your global hidden-word list and %lld from your list for
    /// the “%@” lens", which hedged at every count, printed "0" for a list holding nothing, and set both counts
    /// ungrouped. The owner chose to name only the lists that removed something, so there are three shapes: the global
    /// list alone and the lens's list alone agree with their one count ("1 word … was", "3 words … were"), and the two
    /// together take "were" at every count, since two phrases joined by "and" are a plural subject.
    ///
    /// Each count is the size of a list, as it always was: every word on it is removed before counting, whether or not
    /// this scope uses it, and a word on both lists is counted in both.
    ///
    /// - Parameters:
    ///   - globalStops: Words on the reader's global hidden-word list.
    ///   - lensStops: Words on the reader's list for this lens.
    ///   - lensLabel: The lens's name.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The caveat, or `nil` when neither list holds a word.
    public static func stopListsCaveat(globalStops: Int, lensStops: Int, lensLabel: String,
                                       locale: Locale = .autoupdatingCurrent) -> String? {
        switch (globalStops > 0, lensStops > 0) {
        case (false, false):
            return nil
        case (true, false):
            return CountCopy.phrase(
                globalStops,
                one: String(localized: "wordcloud.export.caveat.stopLists.global.one",
                            defaultValue: "Your stop lists: %@ word from your global hidden-word list was removed before counting. Stop-listed words are in neither this table nor its total. You can edit both lists in Settings → Word Cloud."),
                many: String(localized: "wordcloud.export.caveat.stopLists.global.many",
                             defaultValue: "Your stop lists: %@ words from your global hidden-word list were removed before counting. Stop-listed words are in neither this table nor its total. You can edit both lists in Settings → Word Cloud."),
                locale: locale)
        case (false, true):
            return CountCopy.phrase(
                lensStops,
                one: String(localized: "wordcloud.export.caveat.stopLists.lens.one %@ %@",
                            defaultValue: "Your stop lists: %1$@ word from your list for the “%2$@” lens was removed before counting. Stop-listed words are in neither this table nor its total. You can edit both lists in Settings → Word Cloud."),
                many: String(localized: "wordcloud.export.caveat.stopLists.lens.many %@ %@",
                             defaultValue: "Your stop lists: %1$@ words from your list for the “%2$@” lens were removed before counting. Stop-listed words are in neither this table nor its total. You can edit both lists in Settings → Word Cloud."),
                then: [lensLabel],
                locale: locale)
        case (true, true):
            let words = { (count: Int) in
                CountCopy.phrase(count,
                                 one: String(localized: "wordcloud.export.caveat.stopLists.words.one",
                                             defaultValue: "%@ word"),
                                 many: String(localized: "wordcloud.export.caveat.stopLists.words.many",
                                              defaultValue: "%@ words"),
                                 locale: locale)
            }
            return String(format: String(
                localized: "wordcloud.export.caveat.stopLists.both %@ %@ %@",
                defaultValue: "Your stop lists: %1$@ from your global hidden-word list and %2$@ from your list for the “%3$@” lens were removed before counting. Stop-listed words are in neither this table nor its total. You can edit both lists in Settings → Word Cloud."),
                words(globalStops), words(lensStops), lensLabel)
        }
    }

    // MARK: Counted, and compared, as printed (#1373, #1608)
    //
    // A cloud counted as printed is a true count of a different thing, so every surface that shows or exports one
    // says so. The rule is decided once, here (``countedAsPrinted(_:lens:)``, ``comparedAsPrinted(_:)``), and each
    // sentence below, like the app's notes on screen, is `nil` exactly when its rule is false. The examples are verbs
    // on purpose (#1608): under the default settings a printed count still folds a regular plural by rule, so
    // "negotiation" and "negotiations" are one word in it, as in a dictionary-form count.

    /// Whether `result` was counted as printed: a word lens (the entity lenses never lemmatise) whose own stamp says
    /// the lemmatiser did not work. Read from the RESULT, because a cloud from the disk cache was counted by another
    /// process (#1373).
    ///
    /// - Parameters:
    ///   - result: The loaded result.
    ///   - lens: The lens in force.
    /// - Returns: Whether its words were counted as printed.
    public static func countedAsPrinted(_ result: WordCloudResult, lens: WordCloudLens) -> Bool {
        !lens.isEntity && result.languageAnalysis?.lemmatizes == false && !result.terms.isEmpty
    }

    /// Whether `ranking` compared printed forms with the reference counted as printed.
    ///
    /// - Parameter ranking: The Distinctive ranking, or `nil`.
    /// - Returns: Whether its word form is `.printed`.
    public static func comparedAsPrinted(_ ranking: KeynessCloud.Ranking?) -> Bool {
        ranking?.wordForm == .printed
    }

    /// The methods caveat a CSV export carries for a cloud counted as printed, or `nil` when
    /// ``countedAsPrinted(_:lens:)`` is false. Lemmatisation is a counting rule rather than a filter, but it changes
    /// the numbers as a filter does, so a caveat list without it mis-describes them.
    ///
    /// - Parameters:
    ///   - result: The loaded result.
    ///   - lens: The lens in force.
    /// - Returns: The caveat, or `nil`.
    public static func countedAsPrintedCaveat(_ result: WordCloudResult, lens: WordCloudLens) -> String? {
        guard countedAsPrinted(result, lens: lens) else { return nil }
        return String(localized: "wordcloud.export.caveat.countedAsPrinted",
                      defaultValue: "Counting: these words were counted as printed. When this cloud was made, the device’s language analysis was not reducing words to their dictionary forms, so “negotiate” and “negotiated” are two words here where a device whose language analysis works counts one. These counts and shares cannot be compared with a cloud counted in dictionary forms.")
    }

    /// The methods caveat a CSV export carries for a Distinctive ranking that compared printed forms, or `nil` for any
    /// other. It follows ``countedAsPrintedCaveat(_:lens:)`` in the list, which says how the words were counted; this
    /// says what they were scored against.
    ///
    /// - Parameter ranking: The Distinctive ranking, or `nil`.
    /// - Returns: The caveat, or `nil`.
    public static func comparedAsPrintedCaveat(_ ranking: KeynessCloud.Ranking?) -> String? {
        guard comparedAsPrinted(ranking) else { return nil }
        return String(localized: "wordcloud.export.caveat.keyness.comparedAsPrinted",
                      defaultValue: "Keyness reference: because these words were counted as printed, each was scored against a reference for the whole FRUS series that was counted as printed too. A device whose language analysis reduces words to their dictionary forms (a Mac, or another iPhone or iPad) scores dictionary forms against a reference counted in dictionary forms, so its keyness table for this scope can differ from this one.")
    }

    /// The axis label of a Distinctive export: the reference it was ranked against, and that both were counted as
    /// printed when they were.
    ///
    /// - Parameter ranking: The Distinctive ranking, or `nil`.
    /// - Returns: The axis label.
    public static func keynessAxisLabel(for ranking: KeynessCloud.Ranking?) -> String {
        comparedAsPrinted(ranking)
            ? String(localized: "wordcloud.export.axis.keyness.printed",
                     defaultValue: "Ranked by keyness (log-likelihood): how clearly each word stands out here against the whole FRUS series, with both counted as printed.")
            : String(localized: "wordcloud.export.axis.keyness",
                     defaultValue: "Ranked by keyness (log-likelihood): how clearly each word stands out here against the whole FRUS series.")
    }

    // The device caveat (decision 38 of the 2026-10-14 plan of record). Until then an exported image and a collection's
    // plate said only that a cloud was counted, or counted and compared, as printed, where the screen and the CSV also
    // say that another device can count differently. The owner's sentence, "Counted as printed on this device; another
    // device may count differently.", is the plate's line; the image's caption carries it as a segment, and the same in
    // the counted-and-compared form.

    /// The segment an exported image's caption carries about printed forms: that they were counted and compared as
    /// printed on this device under such a Distinctive ranking, that they were counted as printed under Frequency,
    /// each with the device caveat, and `nil` for a cloud counted in dictionary forms.
    ///
    /// - Parameters:
    ///   - result: The loaded result.
    ///   - lens: The lens in force.
    ///   - ranking: The Distinctive ranking, or `nil`.
    /// - Returns: The segment, or `nil`.
    public static func printedFormsCaptionSegment(_ result: WordCloudResult, lens: WordCloudLens,
                                                  ranking: KeynessCloud.Ranking?) -> String? {
        guard comparedAsPrinted(ranking) else {
            return countedAsPrintedCaptionSegment(result, lens: lens)
        }
        return String(localized: "wordcloud.export.caption.comparedAsPrinted",
                      defaultValue: "counted and compared as printed on this device; another device may count and compare differently")
    }

    /// The segment an exported image's caption carries for a cloud counted as printed, with the device caveat, or
    /// `nil` when ``countedAsPrinted(_:lens:)`` is false.
    ///
    /// - Parameters:
    ///   - result: The loaded result.
    ///   - lens: The lens in force.
    /// - Returns: The segment, or `nil`.
    public static func countedAsPrintedCaptionSegment(_ result: WordCloudResult, lens: WordCloudLens) -> String? {
        guard countedAsPrinted(result, lens: lens) else { return nil }
        return String(localized: "wordcloud.export.caption.countedAsPrinted",
                      defaultValue: "counted as printed on this device; another device may count differently")
    }
}

// MARK: - SavedSearchCut

/// How much of a saved search a word cloud counts, where it doesn't count all of it (row L172, the owner's answers 740
/// and 786).
///
/// A saved search's cloud counts the search's first 1,000 results, in the search's own order, which is by how well each
/// matches. It carried the search's name and said nothing of the rest, where the semantic map says of the same search
/// that only its first 1,000 results are in scope. The cloud says so now under its title, in the CSV's caveats and in an
/// exported image's caption, and a search with no more results than that says nothing.
///
/// Version history:
///   1.0 — 2026-12-22 (row L172): initial implementation
///   1.1 — 2026-12-29 (row L188, #2406): under Distinctive, how many of those results are documents, which is what it counts
public struct SavedSearchCut: Equatable, Sendable {

    /// The most of a saved search's results its word cloud counts, and the semantic map places: 1,000. It was the length of
    /// Search's own list on iPhone and iPad, which row L178 raised to 15,000. This stayed (the owner's answer 862).
    public static let limit = 1_000

    /// How many of the search's results the cloud counts, its first.
    public let counted: Int
    /// How many results the search has.
    public let total: Int

    /// The cut, or `nil` where the cloud counts every result.
    ///
    /// - Parameters:
    ///   - counted: How many of the search's results the cloud counts.
    ///   - total: How many results the search has.
    public init?(counted: Int, total: Int) {
        guard total > counted else { return nil }
        self.counted = counted
        self.total = total
    }

    /// Under the cloud's title: "Counts the first 1,000 of this search’s 6,987 results."
    ///
    /// Distinctive leaves out the results that are front matter, so its count of documents stood lower than the 1,000 this
    /// sentence gave (#2406). Told how many it counts, the sentence says so: "Counts the 968 documents among the first 1,000
    /// of this search’s 6,987 results."
    ///
    /// - Parameters:
    ///   - documents: How many documents Distinctive counts, or `nil` under Frequency, which counts every result.
    ///   - locale: The locale that groups the counts; the reader's own unless a test or a host passes one.
    /// - Returns: The sentence.
    public func sentence(countingDocuments documents: Int? = nil, locale: Locale = .autoupdatingCurrent) -> String {
        let first = counted.formatted(.number.locale(locale)), all = total.formatted(.number.locale(locale))
        guard let documents, documents < counted else {
            return String(format: String(localized: "wordcloud.scope.searchCut %@ %@",
                                         defaultValue: "Counts the first %1$@ of this search’s %2$@ results."), first, all)
        }
        return CountCopy.phrase(
            documents,
            one: String(localized: "wordcloud.scope.searchCut.documents.one",
                        defaultValue: "Counts the %1$@ document among the first %2$@ of this search’s %3$@ results."),
            many: String(localized: "wordcloud.scope.searchCut.documents.many",
                         defaultValue: "Counts the %1$@ documents among the first %2$@ of this search’s %3$@ results."),
            then: [first, all], locale: locale)
    }

    /// In a file, whose reader has no search on screen: "Counts the first 1,000 of the saved search’s 6,987 results."
    ///
    /// - Parameters:
    ///   - documents: How many documents Distinctive counts, or `nil` under Frequency, as for the sentence on screen.
    ///   - locale: The locale that groups the counts; the reader's own unless a test or a host passes one.
    /// - Returns: The sentence.
    public func exportSentence(countingDocuments documents: Int? = nil, locale: Locale = .autoupdatingCurrent) -> String {
        let first = counted.formatted(.number.locale(locale)), all = total.formatted(.number.locale(locale))
        guard let documents, documents < counted else {
            return String(format: String(localized: "wordcloud.export.caveat.searchCut %@ %@",
                                         defaultValue: "Counts the first %1$@ of the saved search’s %2$@ results."), first, all)
        }
        return CountCopy.phrase(
            documents,
            one: String(localized: "wordcloud.export.caveat.searchCut.documents.one",
                        defaultValue: "Counts the %1$@ document among the first %2$@ of the saved search’s %3$@ results."),
            many: String(localized: "wordcloud.export.caveat.searchCut.documents.many",
                         defaultValue: "Counts the %1$@ documents among the first %2$@ of the saved search’s %3$@ results."),
            then: [first, all], locale: locale)
    }
}
