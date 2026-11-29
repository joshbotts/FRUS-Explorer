// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftData
import SwiftUI

/// Presentation mode for the word cloud.
///
/// Version history:
///   1.0 — Word Cloud feature: initial implementation
enum WordCloudViewMode: String, CaseIterable {
    /// Spiral tag cloud.
    case cloud
    /// Ranked term/count list (also the accessibility representation of the cloud).
    case list

    /// Localised name of the mode, which its segment also carries as its accessibility label.
    var label: String {
        switch self {
        case .cloud: return String(localized: "wordcloud.mode.cloud", defaultValue: "Cloud")
        case .list:  return String(localized: "wordcloud.mode.list", defaultValue: "List")
        }
    }

    /// SF Symbol for the segmented control.
    var systemImage: String {
        switch self {
        case .cloud: return "cloud"
        case .list:  return "list.number"
        }
    }
}

/// Observable progress holder for long-running (corpus/subseries) computation.
///
/// Main-actor isolated so the service's `@Sendable` progress callback can update
/// it from a hop to the main actor and SwiftUI observes the change.
///
/// Version history:
///   1.0 — Word Cloud feature: Phase 3 progress reporting
@MainActor @Observable final class WordCloudProgressModel {
    /// Fraction complete in `0...1`, or `nil` when indeterminate / idle.
    var fraction: Double?
}

/// What the Word Cloud's main area shows, decided from its loaded state alone.
///
/// A pure decision rather than an `if` chain in the view body, so a test can walk every lens
/// through it (#1373). The chain it replaced sent an empty result to the "No Terms" screen only
/// under All terms; under any other lens an empty result fell through to the cloud canvas, which
/// drew nothing under a header reading "0 terms from 4,591 documents" (Topics, Actions and
/// Descriptors) or to "Not Enough Signal", which blamed a thin scope (the signal-dependent lenses).
/// `WordCloudMainArea` draws what it decides.
///
/// Version history:
///   1.0 — #1373: initial implementation
///   1.1 — #1373 review round 1: the counted-as-printed wording for every surface a cloud reaches,
///          and the header's count line
///   1.2 — #1373 review round 3: ``lensUnavailable(_:_:)`` carries the verdict, and
///          ``lensUnavailableDetail(for:health:)`` offers the lenses it leaves working
///   1.3 — 2026-09-25: #1374 review, round 1 — the exported caption's drawn-term segment and the
///          Population caveat, moved off `WordCloudView` so a test can call them
///   1.4 — 2026-09-30: #1478 — the personal stop-lists caveat, in the owner's wording, naming only
///          the lists that removed something
///   1.5 — 2026-10-12: #1608 — the wording for a Distinctive ranking that compared printed forms,
///          on screen and in each export; the counted-as-printed note says counts can differ on
///          another device; the CSV caveat's example is one the plural fold leaves apart
///   1.6 — 2026-10-16: #1608, decision 38 of the 2026-10-14 plan of record — an exported image's
///          caption segments and a collection's plate line carry the device caveat in the owner's words
enum WordCloudDisplayState: Equatable {
    /// The index could not be opened, so there is no word-frequency service.
    case serviceUnavailable
    /// A cloud is being computed.
    case loading
    /// Computing failed; the associated value is the message to show.
    case failed(String)
    /// The scope holds no indexed documents, so no lens has anything to read.
    case noIndexedText
    /// This process's language tagger cannot serve the lens — no names, or no lexical classes —
    /// so it was not computed (#1373). The verdict travels with the lens because it is the failure
    /// in hand, and it decides which other lenses the message can offer instead.
    case lensUnavailable(WordCloudLens, NaturalLanguageHealth)
    /// Documents were read and the lens kept none of their words.
    case noTerms(WordCloudLens)
    /// A signal-dependent lens kept some words, but too few to fill a cloud.
    case insufficientSignal(WordCloudLens)
    /// There are terms to draw: the cloud, the ranked list, or the keyness reading.
    case terms

    /// Whether the scope header, lens chips and measure picker frame this state — the body's
    /// first branch. Everything except the whole-screen states: a reader looking at an
    /// unavailable or empty lens needs the chips to pick another one.
    var showsCloudChrome: Bool {
        switch self {
        case .lensUnavailable, .noTerms, .insufficientSignal, .terms: return true
        case .serviceUnavailable, .loading, .failed, .noIndexedText: return false
        }
    }

    /// Decides the state, in precedence order.
    ///
    /// The tagger check comes before the empty checks because an unavailable lens is not computed —
    /// its result is empty by construction, and reporting that as "no indexed text" would blame the
    /// scope for the device. An empty result is then split on `documentCount`: nothing to read is
    /// a different fact from reading documents and keeping nothing, and each gets its own words.
    ///
    /// - Parameters:
    ///   - serviceAvailable: Whether the word-frequency service exists.
    ///   - isLoading: Whether a computation is in flight.
    ///   - errorMessage: The last computation's failure, if any.
    ///   - result: The loaded result.
    ///   - lens: The lens in force.
    ///   - languageAnalysis: This process's tagger verdict, or `nil` before it has settled.
    static func resolve(serviceAvailable: Bool,
                        isLoading: Bool,
                        errorMessage: String?,
                        result: WordCloudResult,
                        lens: WordCloudLens,
                        languageAnalysis: NaturalLanguageHealth?) -> WordCloudDisplayState {
        guard serviceAvailable else { return .serviceUnavailable }
        if isLoading { return .loading }
        if let errorMessage { return .failed(errorMessage) }
        if let languageAnalysis, !languageAnalysis.supports(lens) {
            return .lensUnavailable(lens, languageAnalysis)
        }
        if result.terms.isEmpty {
            return result.documentCount == 0 ? .noIndexedText : .noTerms(lens)
        }
        if lens.isSignalDependent && result.terms.count < lens.minimumSignalTerms {
            return .insufficientSignal(lens)
        }
        return .terms
    }

    /// Whether this is ``lensUnavailable(_:_:)``, whose lens was never counted — so the header must
    /// not print a count for it.
    var isLensUnavailable: Bool {
        if case .lensUnavailable = self { return true }
        return false
    }

    /// Whether `result` was counted as printed: a word lens (the entity lenses never lemmatise)
    /// whose own stamp says the lemmatiser did not work. Read from the RESULT, because a cloud from
    /// the disk cache was counted by another process (#1373).
    static func countedAsPrinted(_ result: WordCloudResult, lens: WordCloudLens) -> Bool {
        !lens.isEntity && result.languageAnalysis?.lemmatizes == false && !result.terms.isEmpty
    }

    // MARK: Saying so on every surface a cloud reaches (#1373)
    //
    // A cloud counted as printed is a true count of a different thing, so every surface that shows
    // or exports one says so: the on-screen header and a comparison column (`countedAsPrintedNote`),
    // the CSV's methods caveats (`countedAsPrintedCaveat`), an exported image's caption
    // (`countedAsPrintedCaptionSegment`) and a collection export's plate (`countedAsPrintedPlateLine`).
    // Each is `nil` exactly when `countedAsPrinted` is false, so the rule is decided once. They are
    // separate strings because they are read at different times: the screen is read now, and an
    // exported file after the device that made it has moved on.
    //
    // The examples are verbs on purpose (#1608). Under the default settings a printed count still
    // folds a regular plural by rule, so "negotiation" and "negotiations" are one word in it, as in
    // a dictionary-form count; the caveat gave that pair as its example until #1608, and it was
    // false with plural folding on.

    /// The line the Word Cloud's header and a comparison column print under a cloud counted as
    /// printed, or `nil` when ``countedAsPrinted(_:lens:)`` is false. Since #1608 it also says the
    /// counts can differ on another device, which the owner's condition for the fallback asks of the
    /// clouds' counts as of the three surfaces that compare.
    static func countedAsPrintedNote(_ result: WordCloudResult, lens: WordCloudLens) -> String? {
        guard countedAsPrinted(result, lens: lens) else { return nil }
        return String(localized: "wordcloud.countedAsPrinted",
                      defaultValue: "Counted as printed: this device isn’t reducing words to their dictionary forms right now. Counts can differ on a device that does: a Mac, or another iPhone or iPad.")
    }

    /// The methods caveat a CSV export carries for a cloud counted as printed, or `nil` when
    /// ``countedAsPrinted(_:lens:)`` is false. Lemmatisation is a counting rule rather than a
    /// filter, but it changes the numbers as a filter does, so a caveat list without it
    /// mis-describes them.
    static func countedAsPrintedCaveat(_ result: WordCloudResult, lens: WordCloudLens) -> String? {
        guard countedAsPrinted(result, lens: lens) else { return nil }
        return String(localized: "wordcloud.export.caveat.countedAsPrinted",
                      defaultValue: "Counting: these words were counted as printed. When this cloud was made, the device’s language analysis was not reducing words to their dictionary forms, so “negotiate” and “negotiated” are two words here where a device whose language analysis works counts one. These counts and shares cannot be compared with a cloud counted in dictionary forms.")
    }

    // MARK: Saying that Distinctive compared printed forms (#1608)
    //
    // A cloud counted as printed used to have no Distinctive ranking. It has one now, against the
    // corpus reference counted as printed, and the owner's condition is that every surface showing
    // or exporting it says that it fell back, why, and that the result can differ from a device
    // whose language analysis reduces words to their dictionary forms. Each is `nil` exactly when
    // the ranking's `wordForm` is not `.printed`, so a ranking of dictionary forms says what it
    // always said.

    /// Whether `ranking` compared printed forms with the reference counted as printed.
    static func comparedAsPrinted(_ ranking: KeynessCloud.Ranking?) -> Bool {
        ranking?.wordForm == .printed
    }

    /// The line the Word Cloud's header prints under a Distinctive ranking that compared printed
    /// forms, or `nil` for any other ranking and for none.
    static func comparedAsPrintedNote(_ ranking: KeynessCloud.Ranking?) -> String? {
        guard comparedAsPrinted(ranking) else { return nil }
        return String(localized: "wordcloud.keyness.comparedAsPrinted",
                      defaultValue: "Counted and compared as printed: this device isn’t reducing words to their dictionary forms right now, so “negotiate” and “negotiated” are two words, here and in the corpus reference. A device that does reduce them (a Mac, or another iPhone or iPad) can rank these words differently.")
    }

    /// The one line the header prints about printed forms: the ranking's when Distinctive compared
    /// them, and otherwise the count's. `nil` for a cloud counted in dictionary forms.
    ///
    /// - Parameters:
    ///   - result: The loaded result.
    ///   - lens: The lens in force.
    ///   - ranking: The Distinctive ranking on screen, or `nil` under Frequency or with none.
    static func printedFormsNote(_ result: WordCloudResult, lens: WordCloudLens,
                                 ranking: KeynessCloud.Ranking?) -> String? {
        comparedAsPrintedNote(ranking) ?? countedAsPrintedNote(result, lens: lens)
    }

    /// The methods caveat a CSV export carries for a Distinctive ranking that compared printed
    /// forms, or `nil` for any other. It follows ``countedAsPrintedCaveat(_:lens:)`` in the list,
    /// which says how the words were counted; this says what they were scored against.
    static func comparedAsPrintedCaveat(_ ranking: KeynessCloud.Ranking?) -> String? {
        guard comparedAsPrinted(ranking) else { return nil }
        return String(localized: "wordcloud.export.caveat.keyness.comparedAsPrinted",
                      defaultValue: "Keyness reference: because these words were counted as printed, each was scored against a reference for the whole FRUS corpus that was counted as printed too. A device whose language analysis reduces words to their dictionary forms (a Mac, or another iPhone or iPad) scores dictionary forms against a reference counted in dictionary forms, so its keyness table for this scope can differ from this one.")
    }

    /// The axis label of a Distinctive export: the reference it was ranked against, and that both
    /// were counted as printed when they were.
    static func keynessAxisLabel(for ranking: KeynessCloud.Ranking?) -> String {
        comparedAsPrinted(ranking)
            ? String(localized: "wordcloud.export.axis.keyness.printed",
                     defaultValue: "Ranked by keyness (log-likelihood) against the bundled FRUS corpus reference, both counted as printed")
            : String(localized: "wordcloud.export.axis.keyness",
                     defaultValue: "Ranked by keyness (log-likelihood) against the bundled FRUS corpus reference")
    }

    // The device caveat (decision 38 of the 2026-10-14 plan of record). Until then an exported image
    // and a collection's plate said only that a cloud was counted, or counted and compared, as
    // printed, where the screen and the CSV also say that another device can count differently.
    // The owner's sentence, "Counted as printed on this device; another device may count
    // differently.", is the plate's line; the image's caption carries it as a segment, and the same
    // in the counted-and-compared form.

    /// The segment an exported image's caption carries about printed forms: that they were counted
    /// and compared as printed on this device under such a Distinctive ranking, that they were
    /// counted as printed under Frequency, each with the device caveat, and `nil` for a cloud
    /// counted in dictionary forms.
    static func printedFormsCaptionSegment(_ result: WordCloudResult, lens: WordCloudLens,
                                           ranking: KeynessCloud.Ranking?) -> String? {
        guard comparedAsPrinted(ranking) else {
            return countedAsPrintedCaptionSegment(result, lens: lens)
        }
        return String(localized: "wordcloud.export.caption.comparedAsPrinted",
                      defaultValue: "counted and compared as printed on this device; another device may count and compare differently")
    }

    /// The segment an exported image's caption carries for a cloud counted as printed, with the
    /// device caveat, or `nil` when ``countedAsPrinted(_:lens:)`` is false.
    static func countedAsPrintedCaptionSegment(_ result: WordCloudResult, lens: WordCloudLens) -> String? {
        guard countedAsPrinted(result, lens: lens) else { return nil }
        return String(localized: "wordcloud.export.caption.countedAsPrinted",
                      defaultValue: "counted as printed on this device; another device may count differently")
    }

    /// The line a collection export's cloud plate carries for a cloud counted as printed, the device
    /// caveat in the owner's words, or `nil` when ``countedAsPrinted(_:lens:)`` is false. That plate
    /// has no other caption, so the caption segment above would read as a fragment there. A
    /// collection's cloud is sized by frequency, so the plate has no counted-and-compared form.
    static func countedAsPrintedPlateLine(_ result: WordCloudResult, lens: WordCloudLens) -> String? {
        guard countedAsPrinted(result, lens: lens) else { return nil }
        return String(localized: "wordcloud.export.collection.countedAsPrinted",
                      defaultValue: "Counted as printed on this device; another device may count differently.")
    }

    /// The count line under the Word Cloud's title, or `nil` for a lens that was never counted.
    ///
    /// The caller passes how many terms are ACTUALLY shown: under keyness the cloud draws only the
    /// over-represented terms, so the frequency count would name words the reader cannot find on
    /// screen. `nil` for ``lensUnavailable(_:_:)``: that lens was not computed, and "0 terms from 0
    /// documents" would describe a count that never ran (#1373).
    ///
    /// - Parameters:
    ///   - state: The state the main area is showing.
    ///   - shownTerms: How many terms the main area shows.
    ///   - documentCount: How many documents the result was counted from.
    static func headerCountLine(for state: WordCloudDisplayState, shownTerms: Int,
                                documentCount: Int) -> String? {
        guard !state.isLensUnavailable else { return nil }
        return countLine(terms: shownTerms, documents: documentCount)
    }

    /// "12 terms from 4,591 documents" — the Word Cloud's count line, and the comparison view's
    /// column header.
    ///
    /// Both counts go through `CountCopy` (#1374). The line had gone through a `%lld`, which read
    /// "4591 documents" for the six-volume scope #1373 describes, and "1 terms" for a cloud of one.
    ///
    /// - Parameters:
    ///   - terms: How many terms.
    ///   - documents: How many documents they were counted from.
    /// - Returns: The line.
    static func countLine(terms: Int, documents: Int) -> String {
        String(format: String(localized: "wordcloud.provenance %@ %@",
                              defaultValue: "%1$@ from %2$@"),
               CountCopy.phrase(terms,
                                one: String(localized: "wordcloud.count.terms.one", defaultValue: "%@ term"),
                                many: String(localized: "wordcloud.count.terms.many", defaultValue: "%@ terms")),
               CountCopy.documents(documents))
    }

    /// "40 of 1,204 terms drawn" — the exported image's caption segment for what the plate placed.
    ///
    /// The drawn count went through a `%lld` (#1374). The scan flags only a count set before a
    /// noun, so it saw the second figure and never this one; this function is its guard.
    ///
    /// - Parameters:
    ///   - drawn: How many words the layout placed on the plate.
    ///   - total: How many words the layout was offered.
    /// - Returns: The caption segment.
    static func figureCaptionTerms(drawn: Int, of total: Int) -> String {
        String(format: String(localized: "wordcloud.export.caption.terms %@ %@",
                              defaultValue: "%1$@ of %2$@"),
               drawn.formatted(),
               CountCopy.phrase(total,
                                one: String(localized: "wordcloud.export.caption.terms.one",
                                            defaultValue: "%@ term drawn"),
                                many: String(localized: "wordcloud.export.caption.terms.many",
                                             defaultValue: "%@ terms drawn")))
    }

    /// The export's Population caveat: which documents the counts cover, and what the share column
    /// divides by.
    ///
    /// Both figures went through `%lld`s under a hedged "document(s)" (#1374 review, round 1), so a
    /// scope's document count and its token total — which runs to six figures for one volume —
    /// printed ungrouped. The token total has no noun after it; this function is its guard.
    ///
    /// - Parameters:
    ///   - documentCount: Documents in the scope.
    ///   - totalTokens: Every word counted under the lens after the filters — the share
    ///     column's denominator.
    ///   - lensLabel: The lens's name.
    /// - Returns: The caveat.
    static func populationCaveat(documentCount: Int, totalTokens: Int, lensLabel: String) -> String {
        String(format: String(localized: "wordcloud.export.caveat.population %@ %@ %@",
                              defaultValue: "Population: these counts cover the %1$@ in this scope. The share column divides by %2$@, which is every word counted under the “%3$@” lens after the filters below. That is not the scope’s total word count. Shares from two different lenses cannot be compared."),
               CountCopy.documents(documentCount), totalTokens.formatted(), lensLabel)
    }

    // MARK: A working corpus's coverage (L65)
    //
    // A corpus may name documents in volumes this device has not indexed, and the count reads the index, so a corpus's
    // cloud is of the documents indexed here. It says so in the corpus's own sentence, both numbers always
    // (`WorkingCorpusResolution.coverageDescription`): under the count on screen and in a comparison column, in the
    // CSV's caveats (``coverageCaveat(_:)``) and in an exported image's caption, where the sentence is a segment.

    /// The CSV's coverage caveat for a working corpus's cloud (L65), or `nil` for any other scope: the corpus's own
    /// sentence, and, while some of its documents are not indexed here, that the counts leave those out.
    ///
    /// - Parameter coverage: What the corpus amounts to on this device, or `nil` for a scope that is not one.
    /// - Returns: The caveat, or `nil`.
    static func coverageCaveat(_ coverage: WorkingCorpusResolution?) -> String? {
        guard let coverage else { return nil }
        if coverage.isComplete {
            return String(format: String(localized: "wordcloud.export.caveat.coverage %@",
                                         defaultValue: "Coverage: %@."), coverage.coverageDescription)
        }
        return String(format: String(localized: "wordcloud.export.caveat.coverage.partial %@",
                                     defaultValue: "Coverage: %@. These counts cover those documents alone. The working corpus’s other documents are in volumes this device has not indexed."),
                      coverage.coverageDescription)
    }

    /// The export's personal stop-lists caveat: how many words each of the reader's own lists took
    /// out before counting, naming only the lists that took something out (#1478).
    ///
    /// It was one sentence for both lists, "%lld word(s) from your global hidden-word list and %lld
    /// from your list for the “%@” lens", which hedged at every count, printed "0" for a list
    /// holding nothing, and set both counts ungrouped. The owner chose to name only the lists that
    /// removed something, so there are three shapes: the global list alone and the lens's list alone
    /// agree with their one count ("1 word … was", "3 words … were"), and the two together take
    /// "were" at every count, since two phrases joined by "and" are a plural subject.
    ///
    /// Each count is the size of a list, as it always was: every word on it is removed before
    /// counting, whether or not this scope uses it, and a word on both lists is counted in both.
    ///
    /// - Parameters:
    ///   - globalStops: Words on the reader's global hidden-word list.
    ///   - lensStops: Words on the reader's list for this lens.
    ///   - lensLabel: The lens's name.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The caveat, or `nil` when neither list holds a word.
    static func stopListsCaveat(globalStops: Int, lensStops: Int, lensLabel: String,
                                locale: Locale = .autoupdatingCurrent) -> String? {
        switch (globalStops > 0, lensStops > 0) {
        case (false, false):
            return nil
        case (true, false):
            return CountCopy.phrase(
                globalStops,
                one: String(localized: "wordcloud.export.caveat.stopLists.global.one",
                            defaultValue: "Your stop lists: %@ word from your global hidden-word list was removed before counting. Stop-listed words are in neither this table nor its denominator. You can edit both lists in Settings → Word Cloud."),
                many: String(localized: "wordcloud.export.caveat.stopLists.global.many",
                             defaultValue: "Your stop lists: %@ words from your global hidden-word list were removed before counting. Stop-listed words are in neither this table nor its denominator. You can edit both lists in Settings → Word Cloud."),
                locale: locale)
        case (false, true):
            return CountCopy.phrase(
                lensStops,
                one: String(localized: "wordcloud.export.caveat.stopLists.lens.one %@ %@",
                            defaultValue: "Your stop lists: %1$@ word from your list for the “%2$@” lens was removed before counting. Stop-listed words are in neither this table nor its denominator. You can edit both lists in Settings → Word Cloud."),
                many: String(localized: "wordcloud.export.caveat.stopLists.lens.many %@ %@",
                             defaultValue: "Your stop lists: %1$@ words from your list for the “%2$@” lens were removed before counting. Stop-listed words are in neither this table nor its denominator. You can edit both lists in Settings → Word Cloud."),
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
                defaultValue: "Your stop lists: %1$@ from your global hidden-word list and %2$@ from your list for the “%3$@” lens were removed before counting. Stop-listed words are in neither this table nor its denominator. You can edit both lists in Settings → Word Cloud."),
                words(globalStops), words(lensStops), lensLabel)
        }
    }

    /// The per-lens explanation the Word Cloud shows for ``noTerms(_:)``. Exhaustive, so a new lens
    /// has to say what finding nothing means for it.
    ///
    /// Here rather than on `WordCloudView`, whose statics are main-actor-isolated like the rest of a
    /// `View`: a rule a test reads belongs on a nonisolated type.
    static func noTermsDetail(for lens: WordCloudLens) -> String {
        switch lens {
        case .allTerms:
            return String(localized: "wordcloud.lens.noTerms.allTerms",
                          defaultValue: "This scope’s documents were read, but none of their words passed the Word Cloud’s filters: the stopword lists, your hidden words, the minimum word length and the minimum count. You can change them in Settings → Word Cloud.")
        case .people:
            return String(localized: "wordcloud.lens.noTerms.people",
                          defaultValue: "This scope’s documents were read, but no person’s name in them passed the Word Cloud’s filters. Try a broader scope or a different lens.")
        case .places:
            return String(localized: "wordcloud.lens.noTerms.places",
                          defaultValue: "This scope’s documents were read, but no place name in them passed the Word Cloud’s filters. Try a broader scope or a different lens.")
        case .organizations:
            return String(localized: "wordcloud.lens.noTerms.organizations",
                          defaultValue: "This scope’s documents were read, but no organization’s name in them passed the Word Cloud’s filters. Try a broader scope or a different lens.")
        case .topics:
            return String(localized: "wordcloud.lens.noTerms.topics",
                          defaultValue: "This scope’s documents were read, but none of their nouns passed the Word Cloud’s filters. Try a broader scope or a different lens.")
        case .actions:
            return String(localized: "wordcloud.lens.noTerms.actions",
                          defaultValue: "This scope’s documents were read, but none of their verbs passed the Word Cloud’s filters. Try a broader scope or a different lens.")
        case .descriptors:
            return String(localized: "wordcloud.lens.noTerms.descriptors",
                          defaultValue: "This scope’s documents were read, but none of their adjectives passed the Word Cloud’s filters. Try a broader scope or a different lens.")
        case .concepts:
            return String(localized: "wordcloud.lens.noTerms.concepts",
                          defaultValue: "This scope’s documents were read, but none of them uses a word from the Concepts list. Try a broader scope or a different lens.")
        case .sentiment:
            return String(localized: "wordcloud.lens.noTerms.sentiment",
                          defaultValue: "This scope’s documents were read, but none of them uses a word from the Sentiment list. Try a broader scope or a different lens.")
        }
    }

    /// The lenses `health` can still draw, in the lens picker's order — what an unavailable lens's
    /// message offers instead (#1373 review round 3).
    ///
    /// Read from the verdict rather than listed, because the two taggers fail independently:
    /// without names, Topics, Actions and Descriptors still draw; without lexical classes, People,
    /// Places and Organizations do; without either, only the three lenses that read neither. The
    /// fixed "All terms, Concepts and Sentiment" this replaced was right only for the last.
    static func lensesStillWorking(under health: NaturalLanguageHealth) -> [WordCloudLens] {
        WordCloudLens.allCases.filter { health.supports($0) }
    }

    /// The message ``lensUnavailable(_:_:)`` shows: which tagger failed, so `lens` cannot be drawn,
    /// and the lenses that failure leaves working, named as the lens chips name them.
    ///
    /// Two messages because two taggers fail independently, and the lens decides which one it
    /// needed: the entity lenses read the name recogniser and the part-of-speech lenses the lexical
    /// classes. Since #1539 the app re-checks on every return to the foreground and the cloud reloads
    /// when a re-check adopts a better verdict; quitting stays as the fallback because on the iOS 27.0
    /// simulators the failure was sticky within a process and only the next process restored it.
    static func lensUnavailableDetail(for lens: WordCloudLens, health: NaturalLanguageHealth) -> String {
        let working = lensesStillWorking(under: health).map(\.label).formatted(.list(type: .and))
        return lens.isEntity
            ? String(format: String(
                localized: "wordcloud.lens.unavailable.names %@ %@",
                defaultValue: "This device’s language analysis isn’t recognizing names right now, so the “%1$@” lens can’t be drawn. %2$@ still work. FRUS Explorer checks again each time you come back to it, and the cloud updates if it recovers; if it doesn’t, quitting and reopening FRUS Explorer may restore it."),
                lens.label, working)
            : String(format: String(
                localized: "wordcloud.lens.unavailable.classes %@ %@",
                defaultValue: "This device’s language analysis isn’t telling nouns, verbs and adjectives apart right now, so the “%1$@” lens can’t be drawn. %2$@ still work. FRUS Explorer checks again each time you come back to it, and the cloud updates if it recovers; if it doesn’t, quitting and reopening FRUS Explorer may restore it."),
                lens.label, working)
    }
}

/// What the Word Cloud's main area draws under its chrome, for a ``WordCloudDisplayState`` (#1373).
///
/// A view of its own, rather than a `switch` inside `WordCloudView.body`, so a test can render it and
/// look at what is drawn: #1373's blank panel was a view that drew the cloud canvas for a state that
/// had nothing to draw, which a test of the decision alone cannot see. The empty and unavailable
/// states are drawn here; the terms surface — the cloud canvas, the ranked list or the keyness
/// reading — is the caller's, and is drawn for ``WordCloudDisplayState/terms`` and nothing else.
/// Exhaustive with no `default`, so a new state has to say what it draws.
///
/// Version history:
///   1.0 — #1373: initial implementation
struct WordCloudMainArea<TermsSurface: View>: View {
    /// The state to draw.
    let state: WordCloudDisplayState
    /// The terms surface, built only when ``state`` is ``WordCloudDisplayState/terms``.
    @ViewBuilder let termsSurface: () -> TermsSurface

    var body: some View {
        switch state {
        case .lensUnavailable(let lens, let health):
            Self.lensUnavailableView(lens, health: health)
        case .noTerms(let lens):
            Self.noTermsView(lens)
        case .insufficientSignal(let lens):
            Self.insufficientSignalView(lens)
        case .terms:
            termsSurface()
        case .serviceUnavailable, .loading, .failed, .noIndexedText:
            // Whole-screen states: `WordCloudView` draws them without the chrome
            // (`showsCloudChrome`), so they never reach the main area. Drawn as nothing rather than
            // as the terms surface, which has nothing to draw for them.
            EmptyView()
        }
    }

    /// Shown when a signal-dependent lens (entities, concepts, sentiment) finds too
    /// few matching terms in the current scope to be worth displaying.
    static func insufficientSignalView(_ lens: WordCloudLens) -> some View {
        ContentUnavailableView(
            String(localized: "wordcloud.lens.insufficient.title", defaultValue: "Not Enough Signal"),
            systemImage: lens.systemImage,
            description: Text(String(
                format: String(localized: "wordcloud.lens.insufficient.detail %@",
                               defaultValue: "There aren’t enough %@ in this scope to fill a cloud. Try a broader scope or a different lens."),
                lens.label.lowercased()
            ))
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// Shown when this process's language tagger cannot serve `lens`, instead of a cloud of zero
    /// (#1373). The words are ``WordCloudDisplayState/lensUnavailableDetail(for:health:)``'s, so a
    /// test can read them; `health` is the failure in hand, which decides which lenses they offer.
    static func lensUnavailableView(_ lens: WordCloudLens, health: NaturalLanguageHealth) -> some View {
        ContentUnavailableView(
            String(localized: "wordcloud.lens.unavailable.title", defaultValue: "Lens Unavailable on This Device"),
            systemImage: "exclamationmark.triangle",
            description: Text(WordCloudDisplayState.lensUnavailableDetail(for: lens, health: health))
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// Shown when the scope's documents were read and the lens kept none of their words — worded
    /// for the lens, because "no nouns passed the filters" and "there is no indexed text here" are
    /// different facts, and the second has its own screen (`WordCloudView`'s `emptyView`) (#1373).
    ///
    /// The header above still reads the document count, which is what tells the two apart at a
    /// glance.
    static func noTermsView(_ lens: WordCloudLens) -> some View {
        ContentUnavailableView(
            String(localized: "wordcloud.lens.noTerms.title", defaultValue: "Nothing Found for This Lens"),
            systemImage: lens.systemImage,
            description: Text(WordCloudDisplayState.noTermsDetail(for: lens))
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Displays a word cloud for a `WordCloudScope` — the most frequent meaningful
/// terms across the document(s) the scope resolves to.
///
/// Two modes share one data set: a spiral tag **cloud** (font size ∝ √count) and
/// a ranked **list**. The list doubles as the cloud's `accessibilityRepresentation`,
/// since a scattered cloud is opaque to VoiceOver. Tapping any term hands off to
/// **Corpus Analytics** (`pendingAnalytics`) for a **corpus-wide** frequency view of
/// that term across the series — the same for every cloud scope, since seeing a term's
/// arc across the whole FRUS run is the feature's point. For volume- and
/// subseries-scoped clouds the word context menu adds an "analyze within this
/// volume/subseries" option, and a direct "Search for this term" shortcut is always
/// offered. The view can be exported as PNG, PDF, or CSV.
///
/// Version history:
///   1.0 — Word Cloud feature: initial implementation
///   1.1 — Session 164: word taps hand off to Corpus Analytics rather than Search,
///          corpus-wide by default; volume/subseries clouds get an optional scoped
///          handoff via the word context menu; Search stays on the context menu
///   1.2 — Word Cloud fixes: `load()` no longer cancels `loadTask` (a self-cancel
///          when running inside it left the spinner stuck after "Show hidden words");
///          call sites cancel the previous load instead
///   1.3 — Session 2026-07-04 (UI audit A8): the sentiment lens honors Differentiate
///          Without Color — polarised words gain +/− prefixes (in the layout input,
///          so packing stays overlap-free), the legend swaps its dots for the same
///          glyphs, and image exports carry the marks through
///   1.4 — Session 2 / #233: a word's menu can "Hide in this word cloud" — a
///          non-persistent, per-open-cloud hide (`sessionHiddenWords`) applied at the
///          display layer via `visibleTerms`, so it is instant, backfills from the fetched
///          surplus, and evaporates when the cloud closes; "Show N hidden words" now also
///          restores it
///   1.5 — #258 Phase 5: `.customScope` clouds — the scope bar gains a "My Volume
///          Scopes" section (FTS-grain Menu idiom), and custom-scope clouds join the
///          volume-aligned scoped-Analytics handoff (offered only when the resolved
///          indexed set is non-empty — never hand Analytics a bare empty set)
///   1.6 — Q wave: the index-unavailable placeholder named `cloud.slash`, which does not
///          exist — it had been rendering as a blank. `SymbolNameAuditTests` now gates every
///          literal symbol name in the app.
///   1.7 — #1368: Done and the Analyze / Search / View in Chronology hand-offs close through
///          `AuxWindowClose`, so the iPad Word Cloud window brings a main window forward as it
///          closes instead of leaving the reader on the Home Screen
///   1.8 — #1373: what the main area shows is `WordCloudDisplayState.resolve`. Every lens now has
///          an empty state — no indexed text, or documents read and nothing kept, each worded for
///          the case — where only All terms had one: an empty result fell through to a blank canvas
///          under Topics, Actions and Descriptors and to "Not Enough Signal" under the five
///          signal-dependent lenses; a lens this process's tagger cannot serve says so and is not
///          computed; Distinctive is withheld for terms counted without the lemmatiser; and a cloud
///          counted without it says it was counted as printed.
///   1.9 — #1373 review round 1: the main area is drawn by `WordCloudMainArea`, which a test
///          renders; the header's count line and the counted-as-printed wording come from
///          `WordCloudDisplayState`; and the CSV's caveats and the exported image's caption say
///          when a cloud was counted as printed, as the header does.
///   1.10 — #1373 review round 3: a lens this device cannot draw offers the lenses the failure in
///          hand leaves working, read from the verdict the state now carries, where it named a fixed
///          three whichever tagger had failed.
///   1.11 — 2026-10-01: #1518 — a word's context menu comes before `.position`, so on iOS a long
///          press lifts the word where it sits rather than the whole cloud, and its preview draws
///          the word level (`cloudWord(_:)`), so a vertical word is not cut to its unrotated frame.
///   1.12 — 2026-11-15: #1905 (L15) — a subject scope's fallback title is *Subject*; *Analyze within this subject*
///   1.13 — 2026-11-23 (FRUS Explorer Light, S29a): Distinctive names a reference counted by another tokenizer
///          (`Mismatch.tokenizer`), which the app's own counts, all NaturalLanguage's, never meet
///   1.14 — 2026-11-29: L65 — a working corpus's cloud: its coverage under the count, in the CSV's caveats and on the
///          exported image; *Compare with…* lists the corpora; *Analyze within…* is not offered, as for a collection

struct WordCloudView: View {

    /// The body of material to visualise.
    let scope: WordCloudScope

    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    /// Done's close and the three hand-offs': the sheet's dismissal, or — at the root of the iPad
    /// Word Cloud window the Research rail opens — the window's close, which brings a main window
    /// forward first (#1368). On macOS the plain dismissal, as before.
    @AuxWindowClose private var closeWindow
    /// Differentiate Without Color (UI audit A8): when set, the sentiment lens adds
    /// +/− prefixes to polarised words (cloud, list, legend, and image exports) so
    /// polarity is never conveyed by hue alone.
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor
    /// #338 step 3: the scene (window) this cloud renders in, so its Analyze / Chronology hand-offs
    /// address the same window. Injected into the iOS word-cloud sheet by `MainTabView`; nil on macOS,
    /// where the helper targets the singleton analytics / chronology windows.
    @Environment(\.sceneID) private var sceneID
    #if os(macOS)
    @Environment(\.openWindow) private var openWindow
    #endif

    /// Excludes FRUS-boilerplate words ("telegram", "department", …) in addition
    /// to the always-on English stopwords. Persisted; defaults on.
    @AppStorage(WordCloudSettings.Keys.excludeBoilerplate) private var excludeBoilerplate = true

    /// Whether the cloud ranks by raw frequency or by keyness against the bundled corpus reference.
    /// `@AppStorage`, not `@State`: the macOS window applies `.id(scope.signature)` to this view, so
    /// view state is destroyed whenever the window is retargeted — a `@State` measure would revert
    /// to frequency on the Mac while surviving the same action on iOS.
    @AppStorage(WordCloudSettings.Keys.measure) private var measureRaw = KeynessCloudMeasure.frequency.rawValue

    // Word-cloud criteria mirrored from Settings so changing any of them recomputes
    // an open cloud. The list-based stop lists are covered by `settingsRevision`.
    @AppStorage(WordCloudSettings.Keys.filterMarkings) private var filterMarkings = true
    @AppStorage(WordCloudSettings.Keys.foldPlurals) private var foldPlurals = true
    @AppStorage(WordCloudSettings.Keys.minLength) private var minLength = WordCloudSettings.defaultMinLength
    @AppStorage(WordCloudSettings.Keys.minCount) private var minCount = WordCloudSettings.defaultMinCount
    @AppStorage(WordCloudSettings.Keys.revision) private var settingsRevision = 0

    // Device-local appearance: typeface and packing density. Changing either restyles
    // and re-lays out an open cloud (both feed `LayoutKey`).
    @AppStorage(WordCloudSettings.Keys.fontDesign) private var fontDesignRaw = WordCloudFontDesign.rounded.rawValue
    @AppStorage(WordCloudSettings.Keys.density) private var densityRaw = WordCloudDensity.balanced.rawValue

    /// The resolved typeface family for the cloud.
    private var fontDesign: WordCloudFontDesign { WordCloudFontDesign(rawValue: fontDesignRaw) ?? .rounded }
    /// The resolved packing density for the cloud.
    private var density: WordCloudDensity { WordCloudDensity(rawValue: densityRaw) ?? .balanced }

    @State private var viewMode: WordCloudViewMode = .cloud
    @State private var result: WordCloudResult = .empty
    @State private var title: String = ""
    /// What a working corpus amounts to on this device (L65): the sentence the cloud states beside its count and in
    /// its exports. `nil` for every other scope.
    @State private var coverage: WorkingCorpusResolution?
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var placements: [PlacedWord] = []
    @State private var loadTask: Task<Void, Never>?
    /// The written export awaiting an iOS share sheet; always `nil` on macOS, which saves directly.
    @State private var exportShareItem: AnalyticsExportFile?
    /// A human-readable export failure, surfaced in an alert.
    @State private var exportError: String?
    @State private var progressModel = WordCloudProgressModel()
    @State private var hiddenWords: Set<String> = []
    /// Words hidden **only** for this open cloud (#233): non-persistent, per-view-instance,
    /// lowercased bare terms. Because it is `@State` on the sheet/window-scoped view it
    /// resets automatically when the cloud closes (iOS sheet dismissal) or is retargeted
    /// (the macOS window applies `.id(scope.signature)` to this view). Applied at the
    /// display layer via `visibleTerms`, so a hide is instant and never triggers a recompute.
    @State private var sessionHiddenWords: Set<String> = []
    @State private var comparisonScope: WordCloudScope?
    @State private var lens: WordCloudLens = .allTerms
    /// The keyness reading of the current result, or why there isn't one.
    ///
    /// Recomputed by a `.task(id:)` rather than in a body-computed property: the reference is a
    /// 20,000-entry dictionary and the score is a pass over every term, and a view body may be
    /// evaluated many times per frame.
    @State private var keyness: KeynessCloud.Outcome?
    /// What this process's language tagger can do (#1373) — awaited at the start of every load, so
    /// `nil` only before the first load reaches it. A lens it cannot serve is not computed.
    @State private var languageHealth: NaturalLanguageHealth?

    @Query(sort: \Collection.name) private var collections: [Collection]
    @Query(sort: \UserTag.name) private var tags: [UserTag]
    /// The reader's working corpora, which *Compare with…* lists (L65).
    @Query(sort: \WorkingCorpus.name) private var corpora: [WorkingCorpus]

    /// Maximum terms requested from the service (the cloud places a subset).
    /// Shared with the background precompute so their cache keys match.
    private static let termLimit = WordCloudLoader.standardTermLimit

    #if DEBUG
    /// Test seam: the limit this view requests, so an audit can prove it matches the precompute's.
    static var termLimitForTesting: Int { termLimit }
    #endif

    /// Colour palette — all system colours so the cloud adapts to light/dark mode.
    private static let palette: [Color] = [
        .blue, .teal, .indigo, .purple, .pink, .orange, .green, .red, .cyan, .mint
    ]

    var body: some View {
        NavigationStack {
            Group {
                let state = displayState
                if state.showsCloudChrome {
                    content
                } else {
                    switch state {
                    case .serviceUnavailable: unavailablePlaceholder
                    case .loading: loadingView
                    case .failed(let message): errorView(message)
                    default: emptyView  // `.noIndexedText`, the one whole-screen state left
                    }
                }
            }
            .navigationTitle(String(localized: "wordcloud.title", defaultValue: "Word Cloud"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { toolbarContent }
            .navigationDestination(item: $comparisonScope) { secondary in
                WordCloudComparisonView(primary: scope, secondary: secondary)
            }
        }
        #if os(macOS)
        .frame(minWidth: 640, minHeight: 520)
        #endif
        .task(id: TaskKey(signature: scope.signature, exclude: excludeBoilerplate, lens: lens,
                          settings: settingsToken, language: LanguageAnalysisMonitor.shared.revision)) {
            // Supersede any manual reload (e.g. "Show hidden words") still in
            // flight; this criteria-driven load owns the view state from here.
            loadTask?.cancel()
            loadTask = nil
            await load()
        }
        // Keyed on everything that changes the ANSWER, including the live settings the availability
        // check reads: flipping "Hide common diplomatic words" in this view's own Options menu is
        // one tap, and it is the exact case the reference's configuration guard exists for — a
        // verdict cached against the lens alone would go stale on that tap. `result` is fingerprinted
        // rather than compared, since `WordCloudResult` is not Equatable.
        .task(id: KeynessKey(measure: measureRaw, lens: lens, exclude: excludeBoilerplate,
                             settings: settingsToken, termCount: result.terms.count,
                             tokenTotal: result.totalTokenCount, hidden: sessionHiddenWords,
                             referenceReady: BundledKeynessBaseline.isAvailable,
                             languageAnalysis: keynessLanguageAnalysis)) {
            // The reference decodes off the main actor during launch, so a keyness read taken
            // before it lands verdicts `.noArtifact` — and without `referenceReady` in the key,
            // nothing would ever re-evaluate it. The mode would stay dark for the whole session
            // with a message blaming a missing bundle resource that is present.
            await BundledKeynessBaseline.prepare()
            recomputeKeyness()
        }
        .sheet(item: $exportShareItem) { item in
            AnalyticsExportShareSheet(item: item)
        }
        // D3 Phase 4: a failed export used to be a silent no-op — the exporter returned nil, the
        // sheet never presented, and the menu click simply did nothing.
        .alert(String(localized: "analytics.export.error.title", defaultValue: "Export Failed"),
               isPresented: Binding(get: { exportError != nil },
                                    set: { if !$0 { exportError = nil } })) {
            Button(String(localized: "common.ok", defaultValue: "OK"), role: .cancel) { exportError = nil }
        } message: {
            Text(exportError ?? "")
        }
    }

    // MARK: - Content

    private var content: some View {
        VStack(spacing: 0) {
            scopeHeader
            lensBar
            measureBar
            if lens.colorsBySentiment { sentimentLegend }
            Divider()
            // The state decides what is drawn, in a view a test renders (#1373): the terms surface
            // below is built for `.terms` only, never for an empty or unavailable lens.
            WordCloudMainArea(state: displayState) {
                if measure == .keyness, case .unavailable(let reason) = keyness ?? .pending {
                    // `.pending` is NOT `.noArtifact`: before the first recompute lands there is no
                    // verdict yet, and rendering "the bundled corpus reference could not be loaded"
                    // for that frame states a failure that has not happened.
                    keynessUnavailableView(reason)
                } else {
                    switch viewMode {
                    case .cloud: cloudCanvas
                    case .list:  measure == .keyness ? AnyView(keynessList) : AnyView(rankedList)
                    }
                }
            }
        }
    }

    /// What the main area shows — see ``WordCloudDisplayState/resolve(serviceAvailable:isLoading:errorMessage:result:lens:languageAnalysis:)``.
    ///
    /// Keyed to the *unfiltered* `result`, so per-cloud session hides can never tip the cloud into
    /// an empty or "Not Enough Signal" state; and to THIS process's tagger verdict, since the lens
    /// is computed here.
    private var displayState: WordCloudDisplayState {
        WordCloudDisplayState.resolve(
            serviceAvailable: appState.wordFrequencyService != nil,
            isLoading: isLoading, errorMessage: errorMessage, result: result, lens: lens,
            languageAnalysis: languageHealth)
    }

    /// The tagger verdict the keyness reading must be judged by: the result's own stamp — a cloud
    /// read back from the disk cache was counted by another process — and this process's verdict
    /// only for a result that carries none. `nil` until one of them exists, which keeps keyness
    /// pending rather than guessing (#1373).
    private var keynessLanguageAnalysis: NaturalLanguageHealth? {
        result.languageAnalysis ?? languageHealth
    }

    /// The terms actually shown — `result.terms` minus this cloud's session hides (#233).
    /// The layout, ranked list, header count, and exports all read this so what the user
    /// sees, curates, and exports agree; the empty-state / signal-threshold / Options-menu
    /// checks deliberately keep reading the full `result` so a user can't hide into a dead end.
    private var visibleTerms: [TermCount] {
        result.visibleTerms(excluding: sessionHiddenWords)
    }

    /// The active measure.
    private var measure: KeynessCloudMeasure {
        KeynessCloudMeasure(rawValue: measureRaw) ?? .frequency
    }

    /// The keyness ranking, when one is available and the user has asked for it.
    private var ranking: KeynessCloud.Ranking? {
        guard measure == .keyness, case .ranked(let ranking) = keyness else { return nil }
        return ranking
    }

    /// The terms handed to the layout.
    ///
    /// Under keyness these are **scaled scores, not counts** — layout input only. Nothing that
    /// renders a number reads them; the keyness list builds its own rows from `KeynessScore`, which
    /// is what stops a G² of 1,240 being printed under the "occurrences" label.
    private var layoutInputTerms: [TermCount] {
        guard let ranking else { return visibleTerms }
        return KeynessCloud.layoutTerms(ranking.scores)
    }

    /// Horizontally-scrolling lens selector. A scrolling chip bar rather than a
    /// fixed segmented control because there are more lenses than fit a phone width.
    private var lensBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(WordCloudLens.allCases) { option in
                    lensChip(option)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
        }
        .accessibilityLabel(String(localized: "wordcloud.lens.label", defaultValue: "Show"))
    }

    /// One selectable lens chip.
    private func lensChip(_ option: WordCloudLens) -> some View {
        let selected = option == lens
        return Button {
            lens = option
        } label: {
            Label(option.label, systemImage: option.systemImage)
                .font(.caption.weight(selected ? .semibold : .regular))
                .labelStyle(.titleAndIcon)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    Capsule().fill(selected
                                   ? Color.accentColor
                                   : Color.secondary.opacity(0.15))
                )
                .foregroundStyle(selected ? Color.white : Color.primary)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }

    /// Chooses what the cloud is measuring. A segmented picker rather than a menu item because it
    /// changes what every word on screen means, and that should be visible without opening anything.
    private var measureBar: some View {
        VStack(alignment: .leading, spacing: 2) {
            Picker(selection: $measureRaw) {
                ForEach(KeynessCloudMeasure.allCases, id: \.rawValue) {
                    Text($0.pickerLabel).tag($0.rawValue)
                }
            } label: {
                Text(String(localized: "wordcloud.measure.label", defaultValue: "Size words by"))
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            #if os(macOS)
            // Unbounded, a segmented picker stretches the full window width on a wide Mac window.
            .frame(maxWidth: 320, alignment: .leading)
            #endif
            if let ranking {
                // NOT `.fixedSize(vertical:)`: a fixed-size multi-line Text above a greedy List in a
                // non-scrolling VStack pushes content out of view — the shape that blanked the
                // macOS corpus browser. Bounded instead, with the full text available to VoiceOver
                // and as a hover/long-press tooltip.
                Text(keynessCaveat(ranking))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
                    .help(keynessCaveat(ranking))
            }
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 4)
    }

    /// What the keyness ranking can and cannot see, stated on screen.
    ///
    /// Two facts a reader needs and cannot infer. The ranking covers only the terms the cloud
    /// fetched, so a word that is rare here but unique to this scope is out of reach — and that is
    /// only true when the fetch was actually cut short, which `rankedAmongTopFrequent` computes
    /// rather than assumes. And the reference prices a truncated head of the corpus vocabulary, so a
    /// term rarer than its cutoff is *unpriced*, not absent — a distinction that decides whether a
    /// word at the top of this list is a finding or an artefact.
    private func keynessCaveat(_ ranking: KeynessCloud.Ranking) -> String {
        var parts: [String] = []
        if ranking.rankedAmongTopFrequent {
            parts.append(String(format: String(
                localized: "wordcloud.keyness.caveat.truncated %lld",
                defaultValue: "Ranked among this scope’s %lld most frequent words."),
                Int64(ranking.candidateCount)))
        } else {
            parts.append(String(format: String(
                localized: "wordcloud.keyness.caveat.complete %lld",
                defaultValue: "Ranked over every word occurring at least %lld times here."),
                Int64(ranking.minimumScopeCount)))
        }
        if ranking.referenceCutoffCount > 1 {
            parts.append(String(format: String(
                localized: "wordcloud.keyness.caveat.reference %lld",
                defaultValue: "Words occurring fewer than %lld times corpus-wide are unpriced and score as if new."),
                Int64(ranking.referenceCutoffCount)))
        }
        return parts.joined(separator: " ")
    }

    /// The keyness reading as a list: the term, how distinctive it is, and both raw counts.
    ///
    /// A separate list from ``rankedList`` rather than a re-sort of it, because the numbers differ in
    /// kind. Printing a G² of 1,240 under the existing "%lld occurrences" label would be a plain
    /// falsehood, and that label is also what VoiceOver announces.
    private var keynessList: some View {
        let scores = ranking?.scores ?? []
        let maxScore = scores.first?.logLikelihood ?? 1
        return List {
            ForEach(Array(scores.enumerated()), id: \.element.id) { index, score in
                Button { analyze(for: score.term) } label: {
                    HStack(spacing: 10) {
                        Text("\(index + 1)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.tertiary)
                            .frame(minWidth: 28, alignment: .trailing)
                        VStack(alignment: .leading, spacing: 1) {
                            // A8 parity with `rankedList`: under Differentiate Without Color the
                            // sentiment lens conveys polarity with +/− marks rather than hue, and a
                            // keyness list that dropped them would convey polarity by colour alone.
                            Text(useSentimentMarks
                                 ? WordCloudLexicons.markedTerm(score.term) : score.term)
                                .font(.body)
                                .foregroundStyle(lens.colorsBySentiment
                                                 ? wordColor(term: score.term, colorIndex: index)
                                                 : Color.primary)
                            Text("\(foldDifference(score)) · \(countsCaption(for: score))")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                                .monospacedDigit()
                                .lineLimit(2)
                        }
                        Spacer()
                        keynessBar(score: score.logLikelihood, maxScore: maxScore)
                        Text(Self.keynessFormatter.string(from: NSNumber(value: score.logLikelihood))
                             ?? "")
                            .font(.callout.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 56, alignment: .trailing)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: score.term))
                // Announced as what it IS. Reusing the frequency row's "%lld occurrences" would read
                // a log-likelihood aloud as an occurrence count.
                .accessibilityValue(Text(String(format: String(
                    localized: "wordcloud.keyness.row.a11y %@ %@ %@",
                    defaultValue: "keyness %@; %@; %@"),
                    Self.keynessFormatter.string(from: NSNumber(value: score.logLikelihood)) ?? "",
                    foldDifference(score), countsCaption(for: score))))
                .accessibilityHint(String(localized: "wordcloud.tap.hint",
                                          defaultValue: "Charts this term in Corpus Analytics"))
                .accessibilityAction(named: Text(String(localized: "wordcloud.word.search",
                                                        defaultValue: "Search for this term"))) {
                    search(for: score.term)
                }
                .contextMenu { wordContextMenu(term: score.term) }
            }
        }
        .listStyle(.plain)
    }

    /// The effect size, as a fold difference — "38×" rather than "5.26".
    ///
    /// `KeynessScore.logRatio` is log₂ of the two relative frequencies, which is the corpus-linguistics
    /// convention and is what the CSV export carries for citation. On screen it is raised back to a
    /// plain multiple, because that is the number a reader can act on: `stalin` at log₂ 5.26 and
    /// `babelsberg` at 8.32 are "38× more often here" and "320× more often here", and the second is
    /// a far stronger claim than the two logs make it look.
    ///
    /// This sits beside G², not instead of it, because they answer different questions and the list is
    /// ranked on G². G² conflates effect size with sample size: in *The Conference of Berlin*,
    /// `germany` scores 3,244 on 1,787 uses at 6× while `babelsberg` scores 3,806 on 429 uses at 320×.
    /// Ranking on G² alone therefore ranks partly by how much text a scope contains, which is exactly
    /// what misleads when comparing a small collection with a large volume.
    private func foldDifference(_ score: KeynessScore) -> String {
        let fold = score.foldOverRepresentation
        guard fold.isFinite, fold > 0 else { return "" }
        let formatted = fold >= 10
            ? fold.formatted(.number.precision(.fractionLength(0)))
            : fold.formatted(.number.precision(.fractionLength(1)))
        return String(format: String(localized: "wordcloud.keyness.row.fold %@",
                                     defaultValue: "%@× more often here"), formatted)
    }

    /// The two raw counts under a keyness row — with "unpriced" said plainly.
    ///
    /// A reference count of zero means one of two very different things: the corpus genuinely never
    /// used the word, or the word is rarer corpus-wide than the reference's truncation cutoff and
    /// was never priced. A bare "0 corpus-wide" asserts the first. It is also the row a high keyness
    /// score will have floated to the very top, so it is the one most likely to be read as a finding.
    private func countsCaption(for score: KeynessScore) -> String {
        if ranking?.isUnpriced(score) == true, let cutoff = ranking?.referenceCutoffCount {
            return String(format: String(
                localized: "wordcloud.keyness.row.counts.unpriced %lld %lld",
                defaultValue: "%lld here · fewer than %lld corpus-wide (unpriced)"),
                Int64(score.scopeCount), Int64(cutoff))
        }
        return String(format: String(
            localized: "wordcloud.keyness.row.counts %lld %lld",
            defaultValue: "%lld here · %lld corpus-wide"),
            Int64(score.scopeCount), Int64(score.referenceCount))
    }

    /// One decimal place: G² spans single digits to thousands, and a bare Int would show the whole
    /// bottom of the list as the same number.
    private static let keynessFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = 1
        f.minimumFractionDigits = 1
        return f
    }()

    /// A proportional bar over the keyness score. Separate from ``weightBar(count:maxCount:)``,
    /// which takes Ints and would produce a negative frame width from a signed score.
    private func keynessBar(score: Double, maxScore: Double) -> some View {
        let fraction = maxScore > 0 ? CGFloat(max(0, min(1, score / maxScore))) : 0
        return RoundedRectangle(cornerRadius: 2)
            .fill(Color.accentColor.opacity(0.55))
            .frame(width: 60 * fraction, height: 6)
            .frame(width: 60, alignment: .leading)
    }

    /// Why there is no keyness reading — always with the reason, and with the fix when there is one.
    ///
    /// The three unavailable reasons are NOT interchangeable. A configuration mismatch is the only
    /// one the user can act on, so it names the setting; the others explain a structural limit so the
    /// reader stops looking for a control that does not exist.
    private func keynessUnavailableView(_ reason: KeynessCloud.Unavailable) -> some View {
        let detail: String
        switch reason {
        case .pending:
            detail = String(localized: "wordcloud.keyness.unavailable.pending",
                            defaultValue: "Loading the bundled corpus reference…")
        case .noArtifact:
            detail = String(localized: "wordcloud.keyness.unavailable.noArtifact",
                            defaultValue: "The bundled corpus reference could not be loaded, so there is nothing to measure this scope against.")
        case .lensNotPriced(let lens):
            detail = String(format: String(
                localized: "wordcloud.keyness.unavailable.lens %@",
                defaultValue: "The “%@” lens has no corpus reference. Names of people, places, and organizations are not counted across the whole corpus, so there is nothing to compare this scope against. Switch to another lens, or size words by frequency."),
                lens.label)
        case .configurationMismatch(let mismatches):
            detail = String(format: String(
                localized: "wordcloud.keyness.unavailable.mismatch %@",
                defaultValue: "Your settings count words differently from the bundled corpus reference, so the two can’t be compared: %@. Restore that setting to compare this scope with the corpus."),
                Self.mismatchDescription(mismatches))
        case .languageAnalysisUnavailable:
            detail = String(localized: "wordcloud.keyness.unavailable.languageAnalysis",
                            defaultValue: "These words were counted as printed, because this device’s language analysis wasn’t reducing them to their dictionary forms. The corpus reference was counted in dictionary forms, so the two can’t be compared. Size words by frequency instead. FRUS Explorer checks again each time you come back to it, and the cloud is counted again if it recovers; if it doesn’t, quitting and reopening FRUS Explorer may restore it.")
        case .noTermsAboveFloor(let minimum):
            detail = String(format: String(
                localized: "wordcloud.keyness.unavailable.floor %lld",
                defaultValue: "No word occurs at least %lld times in this scope. A word appearing once or twice can top a keyness ranking without saying anything about the documents, so nothing is ranked."),
                Int64(minimum))
        case .nothingOverRepresented:
            detail = String(localized: "wordcloud.keyness.unavailable.nothingDistinctive",
                            defaultValue: "Nothing here is used more than it is across the corpus. This scope’s vocabulary is typical of the series.")
        }
        return ContentUnavailableView(
            String(localized: "wordcloud.keyness.unavailable.title", defaultValue: "No Distinctiveness Ranking"),
            systemImage: "chart.bar.doc.horizontal",
            description: Text(detail)
        )
    }

    /// Names the mismatched settings in the user's own vocabulary — the Settings labels, not the
    /// enum cases.
    private static func mismatchDescription(
        _ mismatches: [KeynessBaselineFile.Configuration.Mismatch]
    ) -> String {
        mismatches.map { mismatch in
            switch mismatch {
            case .diplomaticLayer:
                String(localized: "wordcloud.keyness.mismatch.boilerplate",
                       defaultValue: "“Hide common diplomatic words” is off")
            case .foldPlurals:
                String(localized: "wordcloud.keyness.mismatch.plurals",
                       defaultValue: "plural folding differs")
            case .filterMarkings:
                String(localized: "wordcloud.keyness.mismatch.markings",
                       defaultValue: "classification-marking filtering differs")
            case .minimumLength:
                String(localized: "wordcloud.keyness.mismatch.length",
                       defaultValue: "your minimum word length is shorter")
            case .lexicons, .stopwords:
                String(localized: "wordcloud.keyness.mismatch.payload",
                       defaultValue: "the bundled word lists have changed since the reference was built")
            case .tokenizer:
                String(localized: "wordcloud.keyness.mismatch.tokenizer",
                       defaultValue: "the reference was counted by another tokenizer")
            }
        }
        // Duplicates are possible: `.lexicons` and `.stopwords` share one description.
        .reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
        .joined(separator: "; ")
    }

    /// Colour key shown under the lens bar while the sentiment lens is active.
    private var sentimentLegend: some View {
        HStack(spacing: 14) {
            // A8: under Differentiate Without Color the legend swaps its color dots
            // for the +/− glyphs the cloud prefixes words with.
            Label(String(localized: "wordcloud.sentiment.positive", defaultValue: "Positive"),
                  systemImage: differentiateWithoutColor ? "plus.circle.fill" : "circle.fill")
                .foregroundStyle(.green)
            Label(String(localized: "wordcloud.sentiment.negative", defaultValue: "Negative"),
                  systemImage: differentiateWithoutColor ? "minus.circle.fill" : "circle.fill")
                .foregroundStyle(.red)
            Spacer()
        }
        .font(.caption2)
        .labelStyle(.titleAndIcon)
        .padding(.horizontal, 14)
        .padding(.bottom, 4)
    }

    /// Whether the +/− no-color sentiment marks are active (UI audit A8): the
    /// sentiment lens is on AND the user asked for Differentiate Without Color.
    private var useSentimentMarks: Bool {
        differentiateWithoutColor && lens.colorsBySentiment
    }

    // MARK: - Research-grade export (D3 Phase 4)

    /// The methods statement for a word-cloud export.
    ///
    /// `appliesDocumentDating` is **false**: a cloud counts tokens across whatever documents its
    /// scope resolves to and never reads a date, so the shared dating rule and the year-range line
    /// would both describe work this export did not do.
    ///
    /// The caveats disclose what the picture cannot: **every** filter that removed a word before it
    /// could be counted, and — the ones that most affect a reader's trust — the user's own hand
    /// hides and personal stop lists.
    ///
    /// Getting this list complete matters more than usual, because a word never counted is also
    /// absent from `totalTokenCount`, which is the share column's denominator. A caveat that names
    /// only some of the filters therefore mis-describes the numbers themselves, not just the
    /// selection.
    private var cloudProvenance: AnalyticsProvenance {
        let tuning = WordCloudSettings.tuning
        let globalStops = WordCloudSettings.globalStopwords.count
        let lensStops = WordCloudSettings.lensStopwords(lens).count
        var caveats: [String] = [
            // The denominator is LENS-SCOPED: under every lens but "All terms" the tokenizer only
            // counts words that pass the lens gate, so this total — and every share computed from
            // it — describes that lens's vocabulary, not the scope's whole text.
            WordCloudDisplayState.populationCaveat(documentCount: result.documentCount,
                                                   totalTokens: result.totalTokenCount,
                                                   lensLabel: lens.label),
        ]
        // A working corpus's coverage (L65), beside the Population caveat it qualifies: the counts are of the documents
        // indexed here, which may be fewer than the corpus names.
        if let coverageCaveat = WordCloudDisplayState.coverageCaveat(coverage) {
            caveats.append(coverageCaveat)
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
            // #1374 review, round 1: each threshold is a count and its noun, singular at one.
            String(format: String(localized: "wordcloud.export.caveat.tuning %@ %@ %@",
                                  defaultValue: "Tuning: words shorter than %1$@ and words occurring fewer than %2$@ are excluded; plural folding is %3$@."),
                   CountCopy.phrase(tuning.minimumLength,
                                    one: String(localized: "wordcloud.export.caveat.tuning.characters.one",
                                                defaultValue: "%@ character"),
                                    many: String(localized: "wordcloud.export.caveat.tuning.characters.many",
                                                 defaultValue: "%@ characters")),
                   CountCopy.phrase(tuning.minimumCount,
                                    one: String(localized: "wordcloud.export.caveat.tuning.times.one",
                                                defaultValue: "%@ time"),
                                    many: String(localized: "wordcloud.export.caveat.tuning.times.many",
                                                 defaultValue: "%@ times")),
                   tuning.foldPlurals
                   ? String(localized: "common.on", defaultValue: "on")
                   : String(localized: "common.off", defaultValue: "off")),
        ]
        // Two distinct kinds of user curation, and they act at different points, so they are stated
        // separately rather than added together:
        //  - the SESSION hide removes a word from an already-counted result, so it leaves the
        //    denominator alone;
        //  - a personal stop list removes the word BEFORE counting, so it also shrinks the
        //    denominator. Nothing else in the file reveals either one.
        let handHidden = hiddenWords.union(sessionHiddenWords).count
        if handHidden > 0 {
            // #1374 review, round 1: the verb and pronouns agree with the count, so each form is
            // a whole sentence.
            caveats.append(CountCopy.phrase(
                handHidden,
                one: String(localized: "wordcloud.export.caveat.hidden.one",
                            defaultValue: "Hidden words: %@ word was hidden by hand in this cloud and is absent from this export. It was counted before being hidden, so it remains in the denominator above."),
                many: String(localized: "wordcloud.export.caveat.hidden.many",
                             defaultValue: "Hidden words: %@ words were hidden by hand in this cloud and are absent from this export. They were counted before being hidden, so they remain in the denominator above.")))
        }
        if let stopLists = WordCloudDisplayState.stopListsCaveat(globalStops: globalStops,
                                                                 lensStops: lensStops,
                                                                 lensLabel: lens.label) {
            caveats.append(stopLists)
        }
        if let ranking {
            caveats.append(String(format: String(
                localized: "wordcloud.export.caveat.keyness %lld %lld %@",
                defaultValue: "Keyness: each word is scored against a built-in reference for the whole FRUS corpus. That reference covers %lld of the corpus’s %lld distinct words for this lens, and was generated %@. Only words used more here than in the corpus are listed. A word this scope conspicuously avoids is a real finding, and this table does not carry it."),
                Int64(ranking.referenceRetained), Int64(ranking.referenceDistinct),
                ranking.generated ?? String(localized: "common.unknown", defaultValue: "unknown")))
            caveats.append(ranking.rankedAmongTopFrequent
                ? String(format: String(
                    localized: "wordcloud.export.caveat.keyness.truncated %lld",
                    defaultValue: "Keyness candidates: only this scope’s %lld most frequent words were scored, so a word that is rare here but unique to it is outside this ranking."),
                    Int64(ranking.candidateCount))
                : String(format: String(
                    localized: "wordcloud.export.caveat.keyness.complete %lld",
                    defaultValue: "Keyness candidates: every word occurring at least %lld times in this scope was scored."),
                    Int64(ranking.minimumScopeCount)))
            if ranking.referenceCutoffCount > 1 {
                caveats.append(String(format: String(
                    localized: "wordcloud.export.caveat.keyness.cutoff %lld",
                    defaultValue: "Reference coverage: the reference counts only words occurring at least %lld times across the corpus. A rarer word is marked unpriced rather than absent. It is scored as though the corpus never used it. Treat a high score on a rare word with care."),
                    Int64(ranking.referenceCutoffCount)))
            }
        }
        // How the words were counted, when it was not in dictionary forms (#1373): a CSV that leaves
        // the app has no header above it to say so.
        if let printed = WordCloudDisplayState.countedAsPrintedCaveat(result, lens: lens) {
            caveats.append(printed)
        }
        // And what they were scored against, when that was the reference counted as printed (#1608).
        if let compared = WordCloudDisplayState.comparedAsPrintedCaveat(ranking) {
            caveats.append(compared)
        }
        if lens != .allTerms {
            caveats.append(String(format: String(localized: "wordcloud.export.caveat.lens %@",
                                                 defaultValue: "Lens: the cloud is filtered to the “%@” word list, so this is a subset of the scope’s vocabulary, not its whole frequency ranking."),
                                  lens.label))
        }
        return AnalyticsProvenance(
            // Named rather than reusing the bare scope title, which is also the Scope: line — a
            // preamble that prints the same long volume title twice reads like a bug.
            figureTitle: String(format: String(localized: "wordcloud.export.figureTitle %@",
                                               defaultValue: "Word Cloud — %@"), title),
            // Not a constant: under keyness the ranking is not by frequency, and a plate or CSV
            // that says it is would be a positive assertion of the wrong method — the one thing an
            // exported research artefact must never do.
            axisLabel: ranking != nil
                ? WordCloudDisplayState.keynessAxisLabel(for: ranking)
                : String(localized: "wordcloud.export.axis",
                         defaultValue: "Ranked by frequency across the scope’s documents"),
            scopeLabel: title,
            indexedVolumeCount: appState.indexedVolumeIds.count,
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

    /// Exports the cloud's terms as a provenance-stamped CSV.
    private func exportCSV() {
        let table: ChartInspectorData
        if let ranking {
            table = AnalyticsChartTables.wordCloudKeynessTable(
                title: title,
                scores: ranking.scores.map {
                    (term: $0.term, logLikelihood: $0.logLikelihood, logRatio: $0.logRatio,
                     scopeCount: $0.scopeCount, referenceCount: $0.referenceCount)
                })
        } else {
            table = AnalyticsChartTables.wordCloudTable(
                title: title,
                terms: visibleTerms.map { (term: $0.term, count: $0.count) },
                totalTokens: result.totalTokenCount)
        }
        let filename = AnalyticsExportDelivery.filenameStem(title: title, prefix: Self.filenamePrefix) + ".csv"
        report(AnalyticsExportDelivery.deliver(text: table.provenancedCSV(cloudProvenance),
                                               filename: filename))
    }

    /// The identifying facts printed under the cloud's title in an exported image.
    ///
    /// Deliberately **not** the shared `captionLines`, whose second line leads with the scope — on a
    /// cloud the scope is already the heading directly above, so repeating it wasted the line and
    /// pushed the export date off the end. These are the facts the picture itself cannot carry.
    ///
    /// - Parameter drawnTerms: How many words the layout actually placed. The cloud can rank many
    ///   more than the plate draws, so this is counted from the placements — a caption built from
    ///   `visibleTerms.count` would claim words the reader cannot find.
    /// - Returns: The caption line.
    private func cloudFigureCaption(drawnTerms: Int) -> String {
        [
            // Through `CountCopy` (#1374): the ungrouped number reached the exported PNG.
            CountCopy.documents(result.documentCount),
            // A working corpus's own sentence (L65): how many of its documents this device had indexed when the
            // plate was made. `nil`, and so absent, for every other scope.
            coverage?.coverageDescription,
            WordCloudDisplayState.figureCaptionTerms(drawn: drawnTerms, of: layoutInputTerms.count),
            // Without this a keyness plate and a frequency plate are indistinguishable once they
            // leave the app, and they are answers to different questions.
            ranking != nil
                ? String(localized: "wordcloud.export.caption.keyness",
                         defaultValue: "sized by keyness vs. the FRUS corpus")
                : String(localized: "wordcloud.export.caption.frequency",
                         defaultValue: "sized by frequency"),
            // The same holds for a plate counted as printed beside one counted in dictionary
            // forms (#1373), and for one whose Distinctive sizing compared printed forms (#1608).
            // `nil`, and so absent, for every other cloud.
            WordCloudDisplayState.printedFormsCaptionSegment(result, lens: lens, ranking: ranking),
            AnalyticsProvenance.appCredit,
            cloudProvenance.formattedDate,
        ].compactMap { $0 }.joined(separator: " · ")
    }

    /// Exports the cloud artwork as a PNG or PDF.
    private func exportImage(_ format: AnalyticsFigureFormat) {
        guard let data = WordCloudExporter.imageData(
            terms: layoutInputTerms, title: title,
            provenanceLine: { cloudFigureCaption(drawnTerms: $0) },
            format: format, palette: Self.palette,
            sentimentColors: lens.colorsBySentiment, sentimentMarks: useSentimentMarks
        ) else {
            exportError = String(localized: "analytics.export.error.render",
                                 defaultValue: "The figure could not be rendered.")
            return
        }
        let filename = AnalyticsExportDelivery.filenameStem(title: title, prefix: Self.filenamePrefix)
            + "." + format.pathExtension
        report(AnalyticsExportDelivery.deliver(data: data, filename: filename,
                                               contentType: format.contentType))
    }

    /// Surfaces an export outcome: present the iOS share sheet, or report a failure.
    private func report(_ outcome: AnalyticsExportOutcome) {
        switch outcome {
        case .share(let item): exportShareItem = item
        case .saved, .cancelled: break
        case .failed(let reason): exportError = reason
        }
    }

    /// Word-cloud exports are filed under their own name, not as analytics charts.
    private static let filenamePrefix = "FRUS-WordCloud"

    /// A placed word drawn level, at its size and in its colour: the cloud rotates it into place,
    /// and its context menu's preview draws it as it is (#1518).
    /// - Parameter word: The placed word.
    /// - Returns: The styled word.
    private func cloudWord(_ word: PlacedWord) -> some View {
        Text(word.term)
            .font(.system(size: word.fontSize, weight: .semibold, design: fontDesign.swiftUIDesign))
            .foregroundStyle(wordColor(term: WordCloudLexicons.bareTerm(word.term),
                                       colorIndex: word.colorIndex))
            .fixedSize()
    }

    /// The colour for a word: sentiment polarity under the sentiment lens, otherwise
    /// the rank-based palette.
    private func wordColor(term: String, colorIndex: Int) -> Color {
        if lens.colorsBySentiment {
            switch WordCloudLexicons.polarity(of: term) {
            case .positive: return .green
            case .negative: return .red
            case .none:     return .secondary
            }
        }
        return Self.palette[colorIndex % Self.palette.count]
    }

    private var scopeHeader: some View {
        HStack(spacing: 8) {
            Image(systemName: WordCloudGlyph.symbol)
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .accessibilityIdentifier("wordcloud.header.title")
                // Counts what is ACTUALLY shown: under keyness, the ranking's size. Absent for a lens
                // the tagger cannot serve, which was never counted (#1373).
                if let count = WordCloudDisplayState.headerCountLine(
                    for: displayState, shownTerms: ranking?.scores.count ?? visibleTerms.count,
                    documentCount: result.documentCount) {
                    Text(count)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                // A working corpus's own sentence, where the cloud states its count (L65): both numbers always, in
                // amber while some of its documents are not indexed here, as the corpus's rows draw it.
                if let coverage {
                    Text(coverage.coverageDescription)
                        .font(.caption)
                        .foregroundStyle(coverage.isComplete ? Color.secondary : Color.orange)
                        // The cloud's own line, which a UI test tells from the row's same sentence under the sheet.
                        .accessibilityIdentifier("wordcloud.header.coverage")
                }
                // A word lens counted without the lemmatiser counts printed forms, so
                // "negotiate" and "negotiated" are two words here and one on a device whose
                // lemmatiser works. True, but different, and the reader cannot see why (#1373).
                // Under Distinctive the line is the ranking's: it compared printed forms (#1608).
                if let printed = WordCloudDisplayState.printedFormsNote(result, lens: lens,
                                                                        ranking: ranking) {
                    PrintedFormsNote(text: printed)
                }
            }
            Spacer()
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }

    /// The spiral tag cloud, with each word an individually tappable, accessible element.
    private var cloudCanvas: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(placements) { word in
                    // A8: under the no-color sentiment encoding `word.term` is the
                    // marked display form (the marks were part of the layout input,
                    // so packing accounts for their width); hand-offs and polarity
                    // lookups use the bare term.
                    cloudWord(word)
                        .rotationEffect(.degrees(word.rotationDegrees))
                        // Before `.position`, so on iOS a long press lifts the word where it sits
                        // and opens the menu beside it; written after, the menu's view was the
                        // whole cloud, and the lifted word was drawn away from its place (#1518).
                        // After `.rotationEffect`, so a long press anywhere on a vertical word
                        // finds it (written before, only the unrotated box at its centre did),
                        // with the word drawn level as the preview: iOS lifts a view inside its
                        // unrotated frame, which cut a vertical word to a fragment.
                        .contextMenu {
                            wordContextMenu(term: WordCloudLexicons.bareTerm(word.term))
                        } preview: {
                            cloudWord(word).padding(12)
                        }
                        .position(word.center)
                        .onTapGesture { analyze(for: WordCloudLexicons.bareTerm(word.term)) }
                        .accessibilityHidden(true)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .contentShape(Rectangle())
            // Re-ranking leaves `termCount` untouched, so without the measure (and the ranking's
            // own size) the spiral would keep the frequency arrangement while the list re-ordered
            // underneath it.
            .task(id: LayoutKey(measure: measureRaw, rankedCount: ranking?.scores.count ?? 0,
                                width: geo.size.width, height: geo.size.height,
                                signature: scope.signature, exclude: excludeBoilerplate,
                                lens: lens, termCount: result.terms.count,
                                fontDesign: fontDesign, density: density,
                                sentimentMarks: useSentimentMarks,
                                hidden: sessionHiddenWords)) {
                // A8: lay out the marked display terms so the +/− prefixes get the
                // width they render with. Filter this cloud's session hides first (#233),
                // before the mark mapping, so hidden words don't reappear under the
                // sentiment lens (where the layout term carries a +/− prefix).
                let base = layoutInputTerms
                let layoutTerms = useSentimentMarks
                    ? base.map { TermCount(term: WordCloudLexicons.markedTerm($0.term),
                                           count: $0.count) }
                    : base
                placements = WordCloudLayout.place(
                    terms: layoutTerms, in: geo.size,
                    spacingScale: density.spacingScale, widthFactor: fontDesign.widthFactor
                )
            }
        }
        // The representation must follow the MEASURE. `KeynessCloud` drops under-represented terms
        // specifically because this list is what VoiceOver reads instead of the canvas, so leaving
        // it on the frequency list would hand a VoiceOver reader a different set of words, in a
        // different order, announced as occurrence counts — the exact invariant that design note
        // claims to preserve.
        .accessibilityRepresentation {
            measure == .keyness && ranking != nil ? AnyView(keynessList) : AnyView(rankedList)
        }
    }

    /// Ranked term list — also the accessibility representation of the cloud.
    private var rankedList: some View {
        let maxCount = visibleTerms.first?.count ?? 1
        return List {
            ForEach(Array(visibleTerms.enumerated()), id: \.element.id) { index, term in
                Button { analyze(for: term.term) } label: {
                    HStack(spacing: 10) {
                        Text("\(index + 1)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.tertiary)
                            .frame(minWidth: 28, alignment: .trailing)
                        // A8: the list shows the same +/− marks as the cloud under
                        // the no-color sentiment encoding.
                        Text(useSentimentMarks ? WordCloudLexicons.markedTerm(term.term) : term.term)
                            .font(.body)
                            .foregroundStyle(lens.colorsBySentiment
                                             ? wordColor(term: term.term, colorIndex: index)
                                             : Color.primary)
                        Spacer()
                        weightBar(count: term.count, maxCount: maxCount)
                        Text("\(term.count)")
                            .font(.callout.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 44, alignment: .trailing)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: term.term))
                .accessibilityValue(Text(String(
                    format: String(localized: "wordcloud.occurrences %lld",
                                   defaultValue: "%lld occurrences"),
                    Int64(term.count)
                )))
                // The row's tap (its default VoiceOver action) charts the term in Corpus
                // Analytics — not a search (the stale "Search for this term" hint predated
                // the analyze hand-off).
                .accessibilityHint(String(localized: "wordcloud.tap.hint",
                                          defaultValue: "Charts this term in Corpus Analytics"))
                // Mirror the word menu into the VoiceOver actions rotor so hide/search are
                // reachable without opening the context menu (which VoiceOver surfaces
                // inconsistently across platforms).
                .accessibilityAction(named: Text(String(localized: "wordcloud.word.hide.session",
                                                        defaultValue: "Hide in this word cloud"))) {
                    hideWordInThisCloud(term.term)
                }
                .accessibilityAction(named: Text(String(localized: "wordcloud.word.search",
                                                        defaultValue: "Search for this term"))) {
                    search(for: term.term)
                }
                .contextMenu { wordContextMenu(term: term.term) }
            }
        }
        .listStyle(.plain)
    }

    /// A proportional bar visualising a term's share of the top count.
    private func weightBar(count: Int, maxCount: Int) -> some View {
        let fraction = maxCount > 0 ? CGFloat(count) / CGFloat(maxCount) : 0
        return RoundedRectangle(cornerRadius: 2)
            .fill(Color.accentColor.opacity(0.55))
            .frame(width: 60 * fraction, height: 6)
            .frame(width: 60, alignment: .leading)
    }

    // MARK: - States
    /// What to say while a cloud builds, sized to what the scope actually costs.
    ///
    /// Three tiers rather than two: the corpus is the one that takes minutes and is worth warning
    /// about explicitly; a subseries is heavy enough to deserve more than "building"; everything
    /// else is quick and should not be made to sound slow. A working corpus can hold as many
    /// documents as a large subseries (L65): measured at its budget of 7,500, its count took 19 s
    /// on the Mac and 136 s in the iPhone 17 simulator, so it is told as a subseries is.
    private var loadingMessage: String {
        switch scope {
        case .corpus:
            return String(localized: "wordcloud.loading.corpus.v2",
                          defaultValue: "Processing every indexed document. On a full library this takes about twenty minutes, and longer on an older device; the finished cloud is kept, but closing this screen before then stops it.")
        case .subseries:
            return String(localized: "wordcloud.loading.subseries",
                          defaultValue: "Reading this subseries’ documents. This can take a minute or two.")
        case .workingCorpus:
            return String(localized: "wordcloud.loading.workingCorpus",
                          defaultValue: "Reading this working corpus’s documents. A large corpus can take a few minutes.")
        default:
            return String(localized: "wordcloud.loading", defaultValue: "Building word cloud…")
        }
    }


    private var loadingView: some View {
        VStack(spacing: 12) {
            if let fraction = progressModel.fraction {
                ProgressView(value: fraction)
                    .progressViewStyle(.linear)
                    .frame(maxWidth: 240)
                Text(verbatim: "\(Int(fraction * 100))%")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            } else {
                ProgressView()
            }
            // **"A moment" was never true, and there is no longer a precompute to make it true.**
            // A corpus cloud runs the on-device language tagger over every indexed document —
            // hundreds of thousands of them — which is minutes, not moments. The background
            // precompute that was supposed to hide this cost was removed: it ran the same work
            // until iOS terminated the app for CPU use, and any result it did write was
            // invalidated by the next volume indexed. So the honest thing is to say the cost up
            // front. The progress bar above is determinate for exactly these scopes, so the
            // reader can see it moving rather than trusting a spinner.
            Text(loadingMessage)
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }

    private var emptyView: some View {
        ContentUnavailableView(
            String(localized: "wordcloud.empty.title", defaultValue: "No Terms"),
            systemImage: WordCloudGlyph.symbol,
            description: Text(String(
                localized: "wordcloud.empty.detail",
                defaultValue: "There’s no indexed text in this scope yet. Download and index the relevant volumes, then try again."
            ))
        )
    }

    private func errorView(_ message: String) -> some View {
        ContentUnavailableView(
            String(localized: "wordcloud.error.title", defaultValue: "Couldn’t Build Word Cloud"),
            systemImage: "exclamationmark.triangle",
            description: Text(message)
        )
    }

    private var unavailablePlaceholder: some View {
        ContentUnavailableView(
            String(localized: "wordcloud.unavailable.title", defaultValue: "Word Cloud Unavailable"),
            systemImage: "exclamationmark.magnifyingglass",
            description: Text(String(
                localized: "wordcloud.unavailable.detail",
                defaultValue: "The search index could not be opened, so word clouds are unavailable."
            ))
        )
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        // In the iPad Word Cloud window `closeWindow` brings a main window forward before closing
        // it, where a bare `dismiss()` left the Home Screen (#1368); over the tab shell it is the
        // sheet's dismissal.
        #if os(iOS)
        ToolbarItem(placement: .topBarLeading) {
            Button(String(localized: "common.done", defaultValue: "Done")) { closeWindow() }
        }
        #endif
        ToolbarItem(placement: .principal) {
            Picker(String(localized: "wordcloud.mode.label", defaultValue: "View"),
                   selection: $viewMode) {
                ForEach(WordCloudViewMode.allCases, id: \.self) { mode in
                    // Named for VoiceOver: without it the Mac read the segments by their symbols'
                    // own descriptions, "Mostly Cloudy" and "Numbered List" (#1381).
                    Label(mode.label, systemImage: mode.systemImage)
                        .tag(mode)
                        .accessibilityLabel(mode.label)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
        }
        ToolbarItem(placement: .primaryAction) {
            FeatureInfoButton(
                heading: String(localized: "wordcloud.info.heading", defaultValue: "About the Word Cloud"),
                items: [
                    FeatureInfoItem(
                        title: String(localized: "wordcloud.info.shows.title", defaultValue: "What you’re seeing"),
                        detail: String(localized: "wordcloud.info.shows.detail.v2",
                                       defaultValue: "The meaningful terms in the chosen scope — a document, volume, subseries, collection, tag, saved search, custom volume scope, working corpus, or the whole corpus. “Size words by” chooses what the sizes mean.")),
                    FeatureInfoItem(
                        title: String(localized: "wordcloud.info.measure.title", defaultValue: "Frequency vs. Distinctive"),
                        detail: String(localized: "wordcloud.info.measure.detail",
                                       defaultValue: "Frequency sizes each word by how often it appears here. That tends to surface the vocabulary every FRUS volume shares. Distinctive compares this scope with bundled reference data for the whole corpus. It sizes each word by how much more it is used here than across the series, measured by log-likelihood keyness, the corpus-linguistics standard. Distinctive lists only words used more here than in the corpus.")),
                    FeatureInfoItem(
                        title: String(localized: "wordcloud.info.keyness.numbers.title",
                                      defaultValue: "Reading the Distinctive list"),
                        detail: String(localized: "wordcloud.info.keyness.numbers.detail",
                                       defaultValue: "Each row carries two numbers, and they answer different questions. The score on the right is log-likelihood (G²). It measures how strong the evidence is that the difference is real, and the list is ranked on it. “38× more often here” is the effect size: how much more often the word is used here than across the corpus, per word of text. G² grows with the amount of text, so a long volume scores higher than a short collection for the same effect. When you compare two scopes, compare the multiples. A word marked “unpriced” occurs too rarely across the corpus to be counted in the reference, so its multiple is an upper bound.")),
                    FeatureInfoItem(
                        title: String(localized: "wordcloud.info.lenses.title", defaultValue: "Lenses"),
                        detail: String(localized: "wordcloud.info.lenses.detail",
                                       defaultValue: "The lens chips narrow the cloud to a kind of term — People, Places, Organizations, Topics, Actions, Descriptors, Concepts, or Sentiment — using on-device language analysis.")),
                    FeatureInfoItem(
                        title: String(localized: "wordcloud.info.filters.title", defaultValue: "What’s filtered out"),
                        detail: String(localized: "wordcloud.info.filters.detail",
                                       defaultValue: "Common stopwords are always removed. A word’s own menu can hide it from this cloud only, which lasts until you next open it. The same menu can add it to a hidden-word list, either global or for one lens. You manage those lists in Settings → Word Cloud. You can also hide diplomatic boilerplate. Use “Show hidden words” in the Options menu to bring hidden words back.")),
                    FeatureInfoItem(
                        title: String(localized: "wordcloud.info.tap.title", defaultValue: "Selecting a word"),
                        detail: String(localized: "wordcloud.info.tap.detail",
                                       defaultValue: "Charts how often that term appears across the whole corpus in Corpus Analytics; the word’s menu also offers a scoped chart and a direct Search.")),
                ]
            )
        }
        ToolbarItem(placement: .primaryAction) {
            Menu {
                if isDateRangeScope {
                    Button {
                        viewInChronology()
                    } label: {
                        Label(String(localized: "wordcloud.viewInChronology",
                                     defaultValue: "View in Chronology"),
                              systemImage: "calendar.day.timeline.left")
                    }
                    Divider()
                }
                Toggle(String(localized: "wordcloud.filter.boilerplate",
                              defaultValue: "Hide common diplomatic words"),
                       isOn: $excludeBoilerplate)
                if !hiddenWords.isEmpty || !sessionHiddenWords.isEmpty {
                    Button {
                        resetHiddenWords()
                    } label: {
                        // Union of the persistent per-scope hides and this cloud's session
                        // hides, de-duplicated so a word hidden both ways is counted once.
                        Label(String(format: String(localized: "wordcloud.filter.showHidden %lld",
                                                     defaultValue: "Show %lld hidden words"),
                                     Int64(hiddenWords.union(sessionHiddenWords).count)),
                              systemImage: "eye")
                    }
                }
                Divider()
                compareMenu
                Divider()
                Section(String(localized: "wordcloud.export.section", defaultValue: "Export")) {
                    Button {
                        exportCSV()
                    } label: {
                        Label(String(localized: "wordcloud.export.csv", defaultValue: "CSV…"),
                              systemImage: "tablecells")
                    }
                    Button {
                        exportImage(.png)
                    } label: {
                        Label(String(localized: "wordcloud.export.png", defaultValue: "Image (PNG)…"),
                              systemImage: "photo")
                    }
                    Button {
                        exportImage(.pdf)
                    } label: {
                        Label(String(localized: "wordcloud.export.pdf", defaultValue: "PDF…"),
                              systemImage: "doc.richtext")
                    }
                }
                // Gated on isLoading too: during a recompute `result` still holds the PREVIOUS
                // criteria's terms and totals, while the provenance reads settings live — so an
                // export taken mid-reload would stamp the new method onto the old numbers.
                // Also gated on the keyness verdict: with Distinctive selected but no ranking, the
                // data would be frequency rows while the user believes they are exporting keyness.
                // Gating the provenance alone is not enough — the FILE would be honest and the
                // ACTION still surprising.
                .disabled(visibleTerms.isEmpty || isLoading || (measure == .keyness && ranking == nil))
            } label: {
                Label(String(localized: "wordcloud.menu", defaultValue: "Options"),
                      systemImage: "ellipsis.circle")
            }
            .disabled(result.terms.isEmpty)
        }
    }

    /// "Compare with…" submenu: pick a second scope (corpus, a collection, a
    /// tag, or a working corpus, L65) to view side by side with the current one.
    @ViewBuilder
    private var compareMenu: some View {
        Menu {
            // `ComparativeCloudColumn` is a separate host with its own loader and no measure of its
            // own, so a side-by-side comparison is always by frequency. Offering it unlabelled two
            // rows under a keyness cloud would put two contradictory answers to one question in one
            // menu. Out of scope to unify here; stated rather than left to be discovered.
            if measure == .keyness {
                Section(String(localized: "wordcloud.compare.frequencyOnly",
                               defaultValue: "Side-by-side compares by frequency")) { EmptyView() }
            }
            if scope != .corpus {
                Button(String(localized: "wordcloud.compare.corpus", defaultValue: "Corpus")) {
                    comparisonScope = .corpus
                }
            }
            if !collections.isEmpty {
                Menu(String(localized: "wordcloud.compare.collections", defaultValue: "Collection")) {
                    ForEach(CollectionEditorNaming.sortedByListName(collections)) { collection in
                        let candidate = WordCloudScope.collection(id: collection.id)
                        if candidate != scope {
                            // Named and ordered as every list row reads it, and as the scope's heading titles it (#1464).
                            Button(CollectionEditorNaming.listName(savedName: collection.name)) {
                                comparisonScope = candidate
                            }
                        }
                    }
                }
            }
            if !tags.isEmpty {
                Menu(String(localized: "wordcloud.compare.tags", defaultValue: "Tag")) {
                    ForEach(tags) { tag in
                        let candidate = WordCloudScope.userTag(id: tag.id)
                        if candidate != scope {
                            Button(tag.name) { comparisonScope = candidate }
                        }
                    }
                }
            }
            // L65: the corpora, so a corpus is compared with another, or with the series. Each says how much of it
            // this device has indexed, and one with none cannot be chosen, as in the Mac's scope menu.
            if corpora.contains(where: { WordCloudScope.workingCorpus(id: $0.id) != scope }) {
                Menu(String(localized: "wordcloud.compare.workingCorpora", defaultValue: "Working Corpus")) {
                    ForEach(corpora) { corpus in
                        let candidate = WordCloudScope.workingCorpus(id: corpus.id)
                        if candidate != scope {
                            let choice = WorkingCorpusCloudChoice(corpus, indexedVolumeIds: appState.indexedVolumeIds)
                            Button(choice.title) { comparisonScope = candidate }
                                .disabled(!choice.isEnabled)
                        }
                    }
                }
            }
        } label: {
            Label(String(localized: "wordcloud.compare.menu", defaultValue: "Compare with…"),
                  systemImage: "rectangle.split.2x1")
        }
    }

    // MARK: - Loading & Actions

    /// Resolves the scope and computes its top terms.
    ///
    /// Runs inside either the criteria-driven `.task(id:)` or a manual reload task
    /// (`loadTask`). Callers cancel any previous load *before* starting a new one;
    /// `load()` itself must never cancel `loadTask`, because when it runs inside
    /// `loadTask` a self-cancel aborts the load it is performing — the early
    /// cancellation return then skips `isLoading = false` and the spinner never clears.
    /// Re-ranks the loaded terms by keyness, or records why it cannot.
    ///
    /// Reads `WordCloudSettings.tuning` rather than this view's four raw `@AppStorage` mirrors: the
    /// static accessor CLAMPS (`max(2, minLength)`, `max(1, minCount)`) and is the value
    /// `WordCloudLoader` actually counted the scope with. Checking availability against the
    /// unclamped mirrors would describe a tokenisation that did not produce the numbers on screen.
    ///
    /// `includeDiplomatic:` is `excludeBoilerplate` **verbatim**. The two names sound opposite and
    /// are not: `WordCloudLoader.load` passes `includeDiplomaticStopwords: excludeBoilerplate`
    /// straight through. Negating it here would compile, read plausibly, and invert the one guard
    /// that stops `department`/`telegram`/`washington` — reference count zero — from being ranked as
    /// the corpus's most distinctive vocabulary.
    private func recomputeKeyness() {
        guard measure == .keyness else { keyness = nil; return }
        // No verdict for how these terms were counted yet: stay pending rather than assume the
        // tagger worked (#1373).
        guard let languageAnalysis = keynessLanguageAnalysis else { keyness = .pending; return }
        keyness = KeynessCloud.rank(
            terms: visibleTerms,
            scopeTotal: result.totalTokenCount,
            // The FETCHED count, not `visibleTerms.count`: a single session hide would otherwise
            // take a full 220-term fetch to 219 and flip the caveat to a claim of completeness.
            fetchedTermCount: result.terms.count,
            termLimit: Self.termLimit,
            lens: lens,
            tuning: WordCloudSettings.tuning,
            includeDiplomatic: excludeBoilerplate,
            languageAnalysis: languageAnalysis
        )
    }

    /// Resolves the scope and computes its top terms.
    ///
    /// Runs inside either the criteria-driven `.task(id:)` or a manual reload task
    /// (`loadTask`). Callers cancel any previous load *before* starting a new one;
    /// `load()` itself must never cancel `loadTask`, because when it runs inside
    /// `loadTask` a self-cancel aborts the load it is performing — the early
    /// cancellation return then skips `isLoading = false` and the spinner never clears.
    private func load() async {
        guard appState.wordFrequencyService != nil else { return }
        isLoading = true
        errorMessage = nil
        progressModel.fraction = nil
        hiddenWords = WordCloudOverrides.hidden(for: scope.signature)

        // The tagger's verdict first (#1373), awaited on every load: the warm-up may still be
        // waiting on its assets. A lens the tagger cannot serve is not computed; tokenising
        // a scope to count what it cannot find would take the full time and yield zero. The last
        // lens's result is cleared so nothing downstream (keyness, exports) reads it as this one's.
        let health = await NaturalLanguageReadiness.verdictWhenReady().health
        if Task.isCancelled { return }
        languageHealth = health
        guard health.supports(lens) else {
            result = .empty
            progressModel.fraction = nil
            isLoading = false
            return
        }

        // Heavy scopes (corpus, subseries) report determinate progress and persist
        // their result to disk. The handler hops to the main actor to update state.
        let model = progressModel
        let handler: WordCloudProgress = { processed, total in
            Task { @MainActor in
                model.fraction = total > 0 ? Double(processed) / Double(total) : nil
            }
        }

        do {
            let (computed, loadedTitle, loadedCoverage) = try await WordCloudLoader.load(
                scope: scope, excludeBoilerplate: excludeBoilerplate,
                hiddenWords: hiddenWords, limit: Self.termLimit, lens: lens,
                appState: appState, modelContext: modelContext, progress: handler
            )
            if Task.isCancelled { return }
            title = loadedTitle
            coverage = loadedCoverage
            result = computed
        } catch is CancellationError {
            return
        } catch {
            errorMessage = error.localizedDescription
        }
        progressModel.fraction = nil
        isLoading = false
    }

    /// Shared context-menu actions for a word (cloud glyph or list row).
    @ViewBuilder
    private func wordContextMenu(term: String) -> some View {
        // Default handoff — corpus-wide frequency of the term across the whole series,
        // matching a plain tap.
        Button {
            analyze(for: term)
        } label: {
            Label(String(localized: "wordcloud.word.analyze", defaultValue: "Analyze in Corpus Analytics"),
                  systemImage: "chart.bar.xaxis")
        }
        // Optional scoped handoff — only offered for volume/subseries clouds, where
        // Analytics can restrict the chart to the cloud's own volumes.
        if let scopedLabel = scopedAnalyzeMenuLabel {
            Button {
                analyze(for: term, scoped: true)
            } label: {
                Label(scopedLabel, systemImage: "chart.bar.xaxis.ascending")
            }
        }
        Button {
            search(for: term)
        } label: {
            Label(String(localized: "wordcloud.word.search", defaultValue: "Search for this term"),
                  systemImage: "magnifyingglass")
        }
        // Hide actions, narrowest → broadest scope: this cloud (non-persistent, until it
        // closes) → this lens (persists) → all word clouds (persists, broadest) (#233).
        Button(role: .destructive) {
            hideWordInThisCloud(term)
        } label: {
            Label(String(localized: "wordcloud.word.hide.session",
                         defaultValue: "Hide in this word cloud"),
                  systemImage: "eye.slash.fill")
        }
        Button(role: .destructive) {
            hideWordInLens(term)
        } label: {
            Label(String(localized: "wordcloud.word.hide.lens",
                         defaultValue: "Hide this word in this lens"),
                  systemImage: "eye.slash.circle")
        }
        Button(role: .destructive) {
            hideWordGlobally(term)
        } label: {
            Label(String(localized: "wordcloud.word.hide.global",
                         defaultValue: "Hide this word in all word clouds"),
                  systemImage: "eye.slash")
        }
    }

    /// Hides `term` from **this open cloud only** (#233): non-persistent, no recompute.
    /// Inserting into `sessionHiddenWords` updates `visibleTerms` and the `LayoutKey`, so the
    /// cloud, ranked list, header count, and exports all drop the word and the cloud backfills
    /// from the fetched surplus instantly. Reversible via the Options menu's "Show N hidden
    /// words"; evaporates when the cloud closes.
    private func hideWordInThisCloud(_ term: String) {
        sessionHiddenWords.insert(term.lowercased())
        AccessibilityNotification.Announcement(
            String(format: String(localized: "wordcloud.word.hidden.a11y",
                                   defaultValue: "%@ hidden from this word cloud"),
                   term)
        ).post()
    }

    /// Hides `term` from **every** word cloud by adding it to the global custom stop
    /// list (`WordCloudSettings`), and removes it from the current result immediately
    /// for instant feedback. Persisting bumps the settings revision, so any open cloud
    /// recomputes from the authoritative list on the next pass. Manage/un-hide these in
    /// Settings → Word Cloud.
    private func hideWordGlobally(_ term: String) {
        WordCloudSettings.addGlobalStopword(term)
        removeTermFromResult(term)
    }

    /// Hides `term` only under the currently-selected lens (its per-lens custom stop
    /// list), so it stays visible under other lenses. Removes it from the current
    /// result immediately.
    private func hideWordInLens(_ term: String) {
        WordCloudSettings.addLensStopword(term, lens: lens)
        removeTermFromResult(term)
    }

    /// Removes `term` from the displayed result without a recompute, so a hide takes
    /// effect instantly. Case-insensitive because the stop lists store lowercased words.
    private func removeTermFromResult(_ term: String) {
        result = result.removingTerm(term)
    }

    /// Restores every word hidden from this cloud — both the non-persistent session hides
    /// (#233) and this scope's persistent `WordCloudOverrides`.
    ///
    /// Session hides clear with a pure state change (no recompute — `visibleTerms` and the
    /// `LayoutKey` update immediately). Only when persistent overrides were also in play does
    /// the cloud reload from the pipeline. The previous manual load (if any) is cancelled
    /// *before* the new task is created — never from inside `load()`, which would self-cancel
    /// (see `load()`).
    private func resetHiddenWords() {
        sessionHiddenWords.removeAll()
        // `hiddenWords` mirrors the persisted per-scope overrides (set in `load()`); when it
        // is empty only session hides were active, so skip the pipeline recompute entirely.
        guard !hiddenWords.isEmpty else { return }
        WordCloudOverrides.reset(for: scope.signature)
        loadTask?.cancel()
        loadTask = Task { await load() }
    }

    /// Primary word-tap action: hands off to Corpus Analytics seeded with `term`.
    ///
    /// By default the handoff is **corpus-wide**, regardless of the cloud's own scope —
    /// the point of the feature is to see how a term that caught the user's eye appears
    /// across the whole FRUS series, which is more revealing than a scope-local count.
    /// Pass `scoped: true` (the volume/subseries-only context-menu action) to instead
    /// restrict Analytics to the cloud's volumes via `analyticsScope()`. From Analytics
    /// the researcher reaches the matching documents through its built-in "View in
    /// Search" gateway.
    private func analyze(for term: String, scoped: Bool = false) {
        let volumeIds: [String]?
        let label: String?
        if scoped {
            (volumeIds, label) = analyticsScope()
        } else {
            (volumeIds, label) = (nil, nil)
        }
        // The window this close brings forward (#1368) — in the iPad window, the launcher while it
        // is open, so the same window as before; once it has closed, another main window.
        let target = closeWindow.handOffTarget(from: sceneID)
        appState.openAnalytics(
            AnalyticsParameters(term: term, scopeVolumeIds: volumeIds, scopeLabel: label),
            from: target
        )
        #if DEBUG
        print("[WordCloudView] Handoff to Corpus Analytics — term: \"\(term)\", scope: \(label ?? "corpus"), volumes: \(volumeIds?.count ?? 0)")
        #endif
        #if os(macOS)
        // Open the Analytics window DIRECTLY (the MainWindowView relay is retired —
        // provenance PR 2); it inherits this word cloud's provenance (transitive bind).
        appState.bindTool(.analytics, to: appState.provenance(of: .wordCloud))
        openWindow.fronting(id: "frus.analytics")
        #else
        // Corpus Analytics is presented from the Browse tab on iOS; bring it forward
        // so the analytics sheet (opened by `BrowserView` on `pendingAnalytics`) is visible.
        appState.openTab(.browse, from: target)
        #endif
        closeWindow(frontingHandOffTo: target)
    }

    /// Label for the optional scoped-analytics context-menu action, or `nil` when the
    /// cloud's scope only supports a corpus-wide handoff. Only the volume-aligned
    /// scopes — volume, subseries, and custom volume scopes — can meaningfully
    /// restrict Analytics to their own volumes; corpus, document, collection, tag,
    /// saved-search and working-corpus clouds offer just the corpus-wide handoff
    /// (a working corpus is documents, not whole volumes, L65).
    private var scopedAnalyzeMenuLabel: String? {
        switch scope {
        case .volume:
            return String(localized: "wordcloud.word.analyze.volume",
                          defaultValue: "Analyze within this volume")
        case .subseries:
            return String(localized: "wordcloud.word.analyze.subseries",
                          defaultValue: "Analyze within this subseries")
        case .customScope:
            // Offered only when the handoff would be non-empty (#258 invariant:
            // Analytics reads an empty volume set as "no filter", so handing it a
            // bare empty set would silently invert to the whole corpus).
            guard customScopeAnalyticsIds() != nil else { return nil }
            return String(localized: "wordcloud.word.analyze.customScope",
                          defaultValue: "Analyze within this scope")
        case .subjectCategory:
            // Volume-aligned like the others (#308 F6); same #258 empty-set guard.
            guard subjectCategoryAnalyticsIds() != nil else { return nil }
            return String(localized: "wordcloud.word.analyze.subject",
                          defaultValue: "Analyze within this subject")
        case .corpus, .document, .collection, .userTag, .savedSearch, .workingCorpus, .dateRange:
            return nil
        }
    }

    /// The custom scope's indexed volume ids for the scoped Analytics handoff, or
    /// `nil` when the cloud is not a custom-scope cloud, the record is dangling, or
    /// no member volume is indexed (`.noIndexedMembers`/`.scopeUnavailable` — never
    /// pass an empty set through to Analytics).
    private func customScopeAnalyticsIds() -> [String]? {
        guard case let .customScope(id) = scope else { return nil }
        var descriptor = FetchDescriptor<CustomVolumeScope>(
            predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        guard let record = try? modelContext.fetch(descriptor).first else { return nil }
        guard case let .resolved(ids) = CustomScopeResolver.indexedResolution(
            memberVolumeIds: record.volumeIds, indexed: appState.indexedVolumeIds)
        else { return nil }
        return ids.sorted()
    }

    /// The subject-category cloud's volume ids for the scoped Analytics handoff, or `nil`
    /// when the cloud isn't a subject cloud or the resolved volume set is empty (the
    /// profiles index is unavailable, or the category/sub-category tags no volume). Never
    /// returns a bare empty set — Analytics reads that as "no filter" (#258 invariant).
    private func subjectCategoryAnalyticsIds() -> [String]? {
        guard case let .subjectCategory(category, subcategory) = scope else { return nil }
        // #308 Phase 3: the COMPLETE volume-grain map when the document index is bundled — the
        // profile map is top-15 per volume (10.8% of memberships). Falls back to profiles.
        let resolved = DocumentSubjectStore.shared?.subjectsByVolume
            ?? VolumeSubjectProfilesStore.shared?.resolvedByVolume ?? [:]
        let ids: Set<String>
        if let subcategory {
            ids = ScopeFacets.volumeIds(forCategory: category, subcategory: subcategory,
                                        resolvedByVolume: resolved)
        } else {
            ids = ScopeFacets.volumeIds(forCategory: category, resolvedByVolume: resolved)
        }
        return ids.isEmpty ? nil : ids.sorted()
    }

    /// Translates `scope` into the volume-ID scope Corpus Analytics understands, for
    /// the optional scoped context-menu handoff.
    ///
    /// Analytics buckets by whole volumes, so only the volume-aligned scopes carry
    /// through: `.volume` → that volume, `.subseries` → the subseries' volumes,
    /// `.customScope` → the scope's *indexed* members. The remaining scopes —
    /// `.corpus`, plus the sub-volume / document-set scopes `.document`,
    /// `.collection`, `.userTag`, `.savedSearch` and `.workingCorpus`, which Analytics cannot express
    /// at volume granularity — return `(nil, nil)` (corpus-wide); these scopes never
    /// reach this method because `scopedAnalyzeMenuLabel` hides the scoped action
    /// for them.
    ///
    /// - Returns: The volume-ID scope and its display label, or `(nil, nil)` for a
    ///   corpus-wide query.
    private func analyticsScope() -> (volumeIds: [String]?, label: String?) {
        switch scope {
        case let .volume(volumeId):
            return ([volumeId], title.isEmpty ? volumeId : title)
        case let .subseries(subseriesId):
            let volumeIds = appState.manifestStore.bundledEntries
                .filter { $0.subseries == subseriesId }
                .map(\.volumeId)
            guard !volumeIds.isEmpty else { return (nil, nil) }
            return (volumeIds, title.isEmpty ? subseriesId : title)
        case .customScope:
            guard let ids = customScopeAnalyticsIds() else { return (nil, nil) }
            return (ids, title.isEmpty
                    ? String(localized: "wordcloud.scope.customScope",
                             defaultValue: "Volume Scope")
                    : title)
        case .subjectCategory:
            guard let ids = subjectCategoryAnalyticsIds() else { return (nil, nil) }
            return (ids, title.isEmpty
                    ? String(localized: "wordcloud.scope.subject",
                             defaultValue: "Subject")
                    : title)
        case .corpus, .document, .collection, .userTag, .savedSearch, .workingCorpus, .dateRange:
            return (nil, nil)
        }
    }

    /// Secondary action: hands off to Search pre-filled with `term`, mirroring the
    /// Analytics → Search handoff. Still offered in the word context menu for users
    /// who want to jump straight to the documents rather than via Analytics.
    private func search(for term: String) {
        // The window this close brings forward (#1368), as in `analyze(for:scoped:)`.
        let target = closeWindow.handOffTarget(from: sceneID)
        appState.openSearch(SearchParameters(keywords: term), from: target)
        #if DEBUG
        print("[WordCloudView] Handoff to Search — term: \"\(term)\"")
        #endif
        #if os(macOS)
        // Open the Search window DIRECTLY (the MainWindowView relay is retired —
        // provenance PR 2); it inherits this word cloud's provenance (transitive bind).
        appState.bindTool(.search, to: appState.provenance(of: .wordCloud))
        openWindow.fronting(id: "frus.search")
        #else
        // #369 BUG-10: bring the Search tab forward on iOS. Without this the query runs invisibly on
        // the backgrounded Search tab and the user is dropped back on the word cloud's prior tab —
        // every sibling hand-off (Analyze/Chronology, :844) sets `pendingTab`; this one didn't.
        appState.openTab(.search, from: target)
        #endif
        closeWindow(frontingHandOffTo: target)
    }

    /// Whether this cloud is scoped to a date range, gating the "View in Chronology"
    /// handoff (only a date-range cloud maps cleanly back onto the Chronology browser).
    private var isDateRangeScope: Bool {
        if case .dateRange = scope { return true }
        return false
    }

    /// Opens the Chronology browser for this cloud's date range — the inverse of the
    /// "Word Cloud for this range" handoff from Chronology. Only meaningful for a
    /// `.dateRange` scope.
    private func viewInChronology() {
        guard case let .dateRange(startISO, endISO) = scope else { return }
        // The window this close brings forward (#1368), as in `analyze(for:scoped:)`.
        let target = closeWindow.handOffTarget(from: sceneID)
        appState.openChronology(
            ChronologyParameters(
                rangeStart: WordCloudScope.day(fromISO: startISO),
                rangeEnd: WordCloudScope.day(fromISO: endISO)
            ),
            from: target
        )
        #if DEBUG
        print("[WordCloudView] Handoff to Chronology — range: \(startISO)…\(endISO)")
        #endif
        #if os(macOS)
        // Chronology inherits this word cloud's provenance (transitive bind).
        appState.bindTool(.chronology, to: appState.provenance(of: .wordCloud))
        openWindow.fronting(id: "frus.chronology")
        #else
        // Chronology is presented from the Browse tab on iOS; surface it and close this
        // sheet or window so `BrowserView` can present it on the `pendingChronology` change.
        appState.openTab(.browse, from: target)
        closeWindow(frontingHandOffTo: target)
        #endif
    }

    // MARK: - Recompute Keys

    /// A token summarising the Settings-driven criteria; changing any of them (or a
    /// custom stop list, via the revision) recomputes the cloud.
    private var settingsToken: String {
        "m\(filterMarkings ? 1 : 0)f\(foldPlurals ? 1 : 0)l\(minLength)c\(minCount)r\(settingsRevision)"
    }

    /// Drives a reload when the scope, stopword policy, lens, or criteria change.
    /// Everything that changes a keyness verdict.
    ///
    /// `exclude` and `settings` are members because the availability check reads the LIVE tokenisation
    /// — not the defaults — and both are reachable without leaving this view.
    private struct KeynessKey: Equatable {
        let measure: String
        let lens: WordCloudLens
        let exclude: Bool
        let settings: String
        let termCount: Int
        let tokenTotal: Int
        let hidden: Set<String>
        /// Whether the bundled reference has finished decoding, so a verdict taken before it landed
        /// is re-evaluated rather than cached as a permanent failure.
        let referenceReady: Bool
        /// The tagger verdict the terms are judged by (#1373). In the key for the same reason as
        /// `referenceReady`: it arrives after the first render, and a verdict taken before it would
        /// stay pending for the rest of the session.
        let languageAnalysis: NaturalLanguageHealth?
    }

    /// Drives a reload when the scope, stopword policy, lens, or criteria change — or when a
    /// re-check adopts a better language-analysis verdict (`language`, #1539).
    private struct TaskKey: Equatable {
        let signature: String
        let exclude: Bool
        let lens: WordCloudLens
        let settings: String
        let language: Int
    }

    /// Drives a spiral relayout when the canvas size, scope, policy, or lens changes.
    private struct LayoutKey: Equatable {
        /// The active measure, so switching frequency↔keyness re-lays out.
        let measure: String
        /// How many terms the keyness ranking kept, which the raw term count does not track.
        let rankedCount: Int
        let width: CGFloat
        let height: CGFloat
        let signature: String
        let exclude: Bool
        let lens: WordCloudLens
        let termCount: Int
        let fontDesign: WordCloudFontDesign
        let density: WordCloudDensity
        /// Whether the A8 +/− marks are in the layout input (re-lays out when the
        /// Differentiate Without Color setting or the lens flips).
        let sentimentMarks: Bool
        /// The words hidden just for this open cloud (#233). Included so hiding/un-hiding a
        /// word re-runs the spiral packer — the placed set backfills from the fetched
        /// surplus rather than relying on a term-count change.
        let hidden: Set<String>
    }
}

#if os(macOS)
/// Content for the macOS `frus.wordcloud` window.
///
/// Seeds its scope from `appState.pendingWordCloud` (set by whichever surface opened
/// the window) and tracks subsequent hand-offs, but also hosts a `WordCloudScopeBar`
/// so the user can retarget the cloud to any available scope — corpus, subseries,
/// volume, collection, tag, saved search, custom volume scope or working corpus — directly from
/// this app-level window.
///
/// `pendingWordCloud` is cleared here after each consumption (mirroring how
/// `MacSearchWindowView` consumes `pendingSearch`). Leaving it set would make
/// `.onChange` — which only fires on an `Equatable` change — silently drop the
/// next hand-off whenever it targets the *same* scope (e.g. reopening the same
/// volume's word cloud after closing this window).
///
/// Version history:
///   1.0 — Word Cloud feature: initial implementation
///   2.0 — Word Cloud: in-window scope picker
///   2.1 — Word Cloud fixes: consume-and-clear `pendingWordCloud` so repeating a
///          hand-off for an identical scope reopens the window
///   2.2 — L73: `scopeRevision`, raised where a hand-off or *Date Range* moves the scope, keys the scope bar's two date
///          pickers, so a range handed to the open window draws its own days, where From drew a day of the range before
struct WordCloudWindowContent: View {
    @Environment(AppState.self) private var appState

    /// The scope currently displayed; `nil` until one is chosen or handed off.
    @State private var scope: WordCloudScope?
    /// How many times code, not the reader, has moved ``scope``: a hand-off that changes it, or the scope menu's *Date
    /// Range*. The scope bar's two date pickers are keyed by it, so each is made again with its day and its bound
    /// together: a compact picker bounded by its partner's day drew the day clamped to the partner's old one when a
    /// hand-off moved both, *10/31/1962* for a range of November 1963 (L73).
    @State private var scopeRevision = 0

    var body: some View {
        VStack(spacing: 0) {
            WordCloudScopeBar(scope: $scope, scopeRevision: $scopeRevision)
            Divider()
            if let scope {
                WordCloudView(scope: scope)
                    .id(scope.signature)
            } else {
                ContentUnavailableView(
                    String(localized: "wordcloud.window.empty.title", defaultValue: "No Word Cloud"),
                    systemImage: WordCloudGlyph.symbol,
                    description: Text(String(
                        localized: "wordcloud.window.empty.detail",
                        defaultValue: "Pick a scope above, or open a word cloud from a document, volume, collection, tag, saved search, volume scope, working corpus, or the corpus."
                    ))
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .onAppear {
            // Consume any hand-off that arrived while this window didn't exist —
            // the one that opened it, or one made while it was closed. A pending
            // scope is always fresher than any state this window carries, because
            // every consumption clears it.
            // #338 step 2: consume the hand-off addressed to this singleton window.
            if let handoff = appState.pendingWordCloud, handoff.target == .macWordCloud {
                if scope != handoff.payload { scopeRevision += 1 }
                scope = handoff.payload
                appState.pendingWordCloud = nil
            }
        }
        .onChange(of: appState.pendingWordCloud) { _, handoff in
            // A hand-off arriving while the window is already open retargets it.
            guard let handoff, handoff.target == .macWordCloud else { return }
            if scope != handoff.payload { scopeRevision += 1 }
            scope = handoff.payload
            appState.pendingWordCloud = nil
        }
    }
}

/// A compact scope selector for the macOS word-cloud window.
///
/// Presents a single menu listing every scope the cloud can target: the whole
/// corpus, a subseries, a specific volume (grouped under its subseries), a user
/// collection / tag / saved search, a custom volume scope, or a working corpus. The button shows a
/// readable label for the current scope so the window always says what it's
/// analysing.
///
/// Version history:
///   1.0 — Word Cloud: in-window scope picker
///   1.1 — #258 Phase 5: "My Volume Scopes" section — the FTS-grain Menu idiom
///          (enabled with the honest indexed count, disabled when no member is
///          indexed; a zero-indexed scope could only ever render an empty cloud)
///   1.2 — #1791: the saved-search section offers each saved search once, however many copies of
///          it are stored
///   1.3 — 2026-11-15: #1905 (L15) — *By Subject*, *Subjects — experimental*, *Browse all subjects…*
///   1.4 — 2026-11-29: L65 — *Working Corpus*, after *Saved Search*: each corpus with how much of it is indexed here,
///          one with none listed and not chosen (`WorkingCorpusCloudChoice`); the label names the corpus in force
///   1.5 — L73: the two date pickers are keyed by `scopeRevision`, each under a key of its own, which a hand-off and
///          *Date Range* raise where the scope moves, so each draws the day the range holds
private struct WordCloudScopeBar: View {

    /// The scene this bar renders in, so the hand-off addresses the presenting window (#338) —
    /// for the Topic-index door (#1040). `appState` is already declared below.
    @Environment(\.sceneID) private var sceneID
    #if os(macOS)
    @Environment(\.openWindow) private var openWindow
    #endif
    /// The scope binding shared with `WordCloudWindowContent`.
    @Binding var scope: WordCloudScope?
    /// The count of code's moves of the scope, shared with `WordCloudWindowContent`: the two date pickers are keyed by
    /// it (L73).
    @Binding var scopeRevision: Int

    @Environment(AppState.self) private var appState
    @Query(sort: \Collection.name) private var collections: [Collection]
    @Query(sort: \UserTag.name) private var tags: [UserTag]
    @Query(sort: \SavedSearch.createdAt, order: .reverse) private var savedSearchCopies: [SavedSearch]
    @Query(sort: \CustomVolumeScope.name) private var customScopes: [CustomVolumeScope]
    /// The reader's working corpora, which the menu lists after the saved searches (L65).
    @Query(sort: \WorkingCorpus.name) private var corpora: [WorkingCorpus]

    /// The known volume manifest entries (diffed if available, else bundled).
    private var entries: [VolumeManifestEntry] {
        appState.manifestStore.diffResult?.known ?? appState.manifestStore.bundledEntries
    }

    /// The distinct subseries names, in manifest order.
    private var subseriesList: [String] {
        var seen = Set<String>()
        var all: [String] = []
        for entry in entries where seen.insert(entry.subseries).inserted { all.append(entry.subseries) }
        return all
    }

    /// The volumes belonging to a subseries.
    private func volumes(in subseries: String) -> [VolumeManifestEntry] {
        entries.filter { $0.subseries == subseries }
    }

    /// The bundled volume-subject profiles, `volumeId → [ResolvedSubject]`, or empty when
    /// the index isn't present in the bundle (the "By Detected Topic" menu then hides).
    private var resolvedByVolume: [String: [VolumeSubjectProfiles.ResolvedSubject]] {
        // #308 Phase 3: the COMPLETE volume-grain map when the document index is bundled — the
        // profile map is top-15 per volume (10.8% of memberships). Falls back to profiles.
        DocumentSubjectStore.shared?.subjectsByVolume
            ?? VolumeSubjectProfilesStore.shared?.resolvedByVolume ?? [:]
    }

    /// The "By Detected Topic" scope menu (#308 F6): a two-level drill-down over the bundled
    /// detected-topic taxonomy. The whole-category item scopes the coarse level; sub-categories
    /// discriminate (`subCategoryCatalog` hides the folded "General" bucket, still reachable via
    /// the whole-category item). Framed "experimental" — these are automatically detected topics,
    /// not editorial subject headings, and may include mistags.
    @ViewBuilder
    private func subjectScopeMenu(
        _ resolved: [String: [VolumeSubjectProfiles.ResolvedSubject]]
    ) -> some View {
        Menu(String(localized: "wordcloud.scope.bySubject", defaultValue: "By Subject")) {
          Section(String(localized: "wordcloud.scope.subject.experimental",
                         defaultValue: "Subjects — experimental")) {
            // A category is a HEADING, not a scope (#1040) — see `narrowingCategories`.
            ForEach(ScopeFacets.narrowingCategories(resolvedByVolume: resolved)) { category in
                Menu(category.label) {
                    ForEach(ScopeFacets.subCategoryCatalog(forCategory: category.label,
                                                          resolvedByVolume: resolved)) { sub in
                        Button(sub.subcategory) {
                            scope = .subjectCategory(category: sub.category,
                                                     subcategory: sub.subcategory)
                        }
                    }
                }
            }

            // #1040: where a reader goes when no topic AREA narrows enough. Subject grain does, and
            // since #1023 there is a surface for it. After the categories — the finer alternative,
            // not the headline.
            Divider()
            Button(String(localized: "wordcloud.scope.subject.browseIndex",
                          defaultValue: "Browse all subjects…")) {
                appState.openSubjectExplorer(.all, from: sceneID)
                #if os(macOS)
                openWindow.fronting(id: "frus.subjects")
                #endif
            }
          }
        }
    }

    var body: some View {
        HStack(spacing: 8) {
            Text(String(localized: "wordcloud.scopeBar.label", defaultValue: "Scope"))
                .font(.caption)
                .foregroundStyle(.secondary)
            Menu {
                Button(String(localized: "wordcloud.scope.corpus", defaultValue: "Entire Corpus")) {
                    scope = .corpus
                }
                Menu(String(localized: "wordcloud.scope.subseries", defaultValue: "Subseries")) {
                    ForEach(subseriesList, id: \.self) { sub in
                        Button(sub) { scope = .subseries(subseriesId: sub) }
                    }
                }
                Menu(String(localized: "wordcloud.scope.volume", defaultValue: "Volume")) {
                    ForEach(subseriesList, id: \.self) { sub in
                        Menu(sub) {
                            ForEach(volumes(in: sub)) { vol in
                                Button(vol.title.isEmpty ? vol.volumeId : vol.title) {
                                    scope = .volume(volumeId: vol.volumeId)
                                }
                            }
                        }
                    }
                }
                if !collections.isEmpty {
                    Menu(String(localized: "wordcloud.scope.collection", defaultValue: "Collection")) {
                        ForEach(CollectionEditorNaming.sortedByListName(collections)) { collection in
                            // Named and ordered as every list row reads it, and as the scope's heading titles it (#1464).
                            Button(CollectionEditorNaming.listName(savedName: collection.name)) {
                                scope = .collection(id: collection.id)
                            }
                        }
                    }
                }
                if !tags.isEmpty {
                    Menu(String(localized: "wordcloud.scope.tag", defaultValue: "Tag")) {
                        ForEach(tags) { tag in
                            Button(tag.name) { scope = .userTag(id: tag.id) }
                        }
                    }
                }
                if !savedSearches.isEmpty {
                    Menu(String(localized: "wordcloud.scope.savedSearch", defaultValue: "Saved Search")) {
                        ForEach(savedSearches) { search in
                            Button(search.name.isEmpty
                                   ? String(localized: "wordcloud.scope.untitled", defaultValue: "Untitled")
                                   : search.name) {
                                scope = .savedSearch(id: search.id)
                            }
                        }
                    }
                }
                // L65: the reader's working corpora, each with how much of it this device has indexed.
                if !corpora.isEmpty {
                    Menu(String(localized: "wordcloud.scope.workingCorpus", defaultValue: "Working Corpus")) {
                        ForEach(corpora) { corpus in
                            workingCorpusItem(corpus)
                        }
                    }
                }
                if !customScopes.isEmpty {
                    Menu(String(localized: "analytics.scope.customScopes",
                                defaultValue: "My Volume Scopes")) {
                        ForEach(customScopes) { record in
                            customScopeItem(record)
                        }
                    }
                }
                let resolved = resolvedByVolume
                if !resolved.isEmpty {
                    subjectScopeMenu(resolved)
                }
                Divider()
                Button(String(localized: "wordcloud.scope.dateRange", defaultValue: "Date Range")) {
                    let range = defaultDateRangeScope()
                    if scope != range { scopeRevision += 1 }
                    scope = range
                }
            } label: {
                Text(currentLabel)
                    .font(.subheadline.weight(.semibold))
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            if case let .dateRange(startISO, endISO) = scope {
                DatePicker("", selection: Binding(
                    get: { WordCloudScope.day(fromISO: startISO) ?? .distantPast },
                    set: { scope = .dateRange(startISO: WordCloudScope.isoDay(from: $0), endISO: endISO) }
                ), in: ...(WordCloudScope.day(fromISO: endISO) ?? .now), displayedComponents: .date)
                .datePickerStyle(.compact)
                .labelsHidden()
                .accessibilityLabel(String(localized: "wordcloud.scope.dateRange.from", defaultValue: "Range start"))
                .id("from \(scopeRevision)")
                Text(verbatim: "–").foregroundStyle(.tertiary)
                DatePicker("", selection: Binding(
                    get: { WordCloudScope.day(fromISO: endISO) ?? .now },
                    set: { scope = .dateRange(startISO: startISO, endISO: WordCloudScope.isoDay(from: $0)) }
                ), in: (WordCloudScope.day(fromISO: startISO) ?? .distantPast)..., displayedComponents: .date)
                .datePickerStyle(.compact)
                .labelsHidden()
                .accessibilityLabel(String(localized: "wordcloud.scope.dateRange.to", defaultValue: "Range end"))
                .id("to \(scopeRevision)")
            }
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
    }

    /// One custom-scope menu item (#258 Phase 5): the FTS-grain Menu idiom shared
    /// with `AnalyticsScopeBar` — enabled with its honest indexed count, disabled
    /// when no member volume is indexed (the cloud reads indexed text, so a
    /// zero-indexed scope could only ever render an empty cloud).
    @ViewBuilder
    private func customScopeItem(_ record: CustomVolumeScope) -> some View {
        switch CustomScopeResolver.indexedResolution(memberVolumeIds: record.volumeIds,
                                                     indexed: appState.indexedVolumeIds) {
        case .resolved(let ids):
            Button {
                scope = .customScope(id: record.id)
            } label: {
                Text(String(format: String(
                    localized: "analytics.scope.customScope %@ %lld %lld",
                    defaultValue: "%@ (%lld of %lld indexed)"),
                    record.name, Int64(ids.count), Int64(record.volumeIds.count)))
            }
        case .noIndexedMembers, .scopeUnavailable:
            Button {
                // Unreachable: disabled below. Present for the shared Button shape.
            } label: {
                Text(String(format: String(
                    localized: "analytics.scope.customScope.none %@",
                    defaultValue: "%@ — none indexed yet"), record.name))
            }
            .disabled(true)
        }
    }

    /// One working corpus's menu item (L65), as a volume scope's is drawn above: enabled with how many of its
    /// documents are indexed here, and listed but disabled when none is, since the cloud reads indexed text.
    @ViewBuilder
    private func workingCorpusItem(_ corpus: WorkingCorpus) -> some View {
        let choice = WorkingCorpusCloudChoice(corpus, indexedVolumeIds: appState.indexedVolumeIds)
        Button(choice.title) {
            scope = .workingCorpus(id: corpus.id)
        }
        .disabled(!choice.isEnabled)
    }

    /// A sensible default date-range scope when the user first picks "Date Range":
    /// the corpus's most recent year, mirroring the Chronology browser's default.
    private func defaultDateRangeScope() -> WordCloudScope {
        let corpus = appState.manifestStore.corpusDateRange
        let cal = Calendar(identifier: .gregorian)
        let end = corpus.upperBound
        let start = cal.date(byAdding: .year, value: -1, to: end) ?? corpus.lowerBound
        return .dateRange(startISO: WordCloudScope.isoDay(from: start),
                          endISO: WordCloudScope.isoDay(from: end))
    }

    /// A readable label for the current scope, resolved against the manifest and
    /// the user's SwiftData records.
    private var currentLabel: String {
        guard let scope else {
            return String(localized: "wordcloud.scope.choose", defaultValue: "Choose scope…")
        }
        switch scope {
        case .corpus:
            return String(localized: "wordcloud.scope.corpus", defaultValue: "Entire Corpus")
        case let .subseries(subseriesId):
            return subseriesId
        case let .volume(volumeId):
            return entries.first { $0.volumeId == volumeId }?.title ?? volumeId
        case let .document(_, documentId):
            return String(format: String(localized: "wordcloud.scope.document %@",
                                          defaultValue: "Document %@"), documentId)
        case let .collection(id):
            return collections.first { $0.id == id }?.name
                ?? String(localized: "wordcloud.scope.collection", defaultValue: "Collection")
        case let .userTag(id):
            return tags.first { $0.id == id }?.name
                ?? String(localized: "wordcloud.scope.tag", defaultValue: "Tag")
        case let .savedSearch(id):
            return savedSearches.first { $0.id == id }?.name
                ?? String(localized: "wordcloud.scope.savedSearch", defaultValue: "Saved Search")
        case let .customScope(id):
            return customScopes.first { $0.id == id }?.name
                ?? String(localized: "wordcloud.scope.customScope", defaultValue: "Volume Scope")
        case let .workingCorpus(id):
            // The corpus's name as its rows read it (`CorporaAxis.displayName`), and the scope's own fallback for one
            // that has gone (L65).
            return corpora.first { $0.id == id }.map(CorporaAxis.displayName)
                ?? String(localized: "wordcloud.scope.workingCorpus", defaultValue: "Working Corpus")
        case let .subjectCategory(category, subcategory):
            return subcategory.map { "\(category) · \($0)" } ?? category
        case let .dateRange(startISO, endISO):
            return WordCloudScope.dateRangeTitle(startISO: startISO, endISO: endISO)
        }
    }
}

// MARK: - One copy of each saved search (#1791)

extension WordCloudScopeBar {
    /// The saved searches, one copy of each however many are stored under its id
    /// (`DuplicateCopies`), newest first, so the menu offers each once.
    private var savedSearches: [SavedSearch] { SavedSearch.oneCopyEach(savedSearchCopies) }
}
#endif
