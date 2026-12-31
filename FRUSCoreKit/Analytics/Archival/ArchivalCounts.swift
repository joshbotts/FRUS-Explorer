// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - ArchivalCounts

/// Count phrases the Archival Analytics screen and its export both print (#1374).
///
/// The sentences that carry a count live here rather than on `ArchivalAnalyticsView`, because a
/// view's statics are main-actor isolated and a `private func` on it has no caller a test can
/// reach: the ranking caption and the umbrella caveat were each left printing an ungrouped number
/// once while their neighbours were fixed, and nothing could see it.
///
/// Version history:
///   1.0 — 2026-09-25: #1374
///   1.1 — 2026-09-25: #1374 review, round 1 — the ranking caption, its VoiceOver value, the
///         umbrella caveat on screen and the gloss's "and N others", moved here from the views
///   1.2 — 2026-10-12: #1643 — the Network dock's three count sentences, each with a form for one
///   1.3 — 2026-11-12 (FRUS Explorer Light, S24c): moved into FRUSCoreKit, public
///   1.4 — 2026-12-05 (row Copy-1): `sourceNotes(_:locale:)`, `units(_:lens:locale:)` and
///         `ArchivalWeight.countPhrase(_:locale:)` take the locale their count is grouped in, the reader's own by
///         default, so an export's proof writes them under its fixed host
///   1.5 — 2026-12-21 (row L169, the owner's answer 738): the Network's group card, `networkGroup`, a sentence for each
///         state a wedge can hold, out of `ArchivalNetworkView`, which had one for all of them
///   1.6 — 2026-12-23 (row L176, the owner's answer 834): the ranking's sentences say which volumes an era holds and how a
///         volume gets its era, name the page's own controls, and give a reason for the hidden Central Files only where it
///         holds; the line of source notes, the group's list and the full list's words came here from the view. And the
///         Network's: `networkSummary`, in place of the dock's four separate sentences, and `networkNothingToDraw`. And Your
///         Library's two, `libraryIntro` and `libraryCollections`, which gave three of their counts twice
///   1.7 — 2026-12-29 (row L188, #2400): `libraryCollectionsListed`, the first sentence of Your Library's collections by
///         itself, which their saved table begins with, on a device or on a server
///   1.8 — 2026-12-31 (row L209, the owner's answer 985): `tableLabel`, how a ranking's tables name a unit, a central file with what
///         its number means
///   1.9 — 2026-12-31 (row L214, the owner's answer 1102): `alsoNames`, what else a file's number names, for "and 1 other"
public enum ArchivalCounts {

    /// "1 source note" / "59,973 source notes" — an era's denominator.
    ///
    /// It went through a `%lld`, so every band printed ungrouped: #1374 measured 150,764 / 59,973 /
    /// 22,737 / 18,381 / 12,697 notes across the five.
    ///
    /// - Parameters:
    ///   - count: How many source notes.
    ///   - locale: The locale the count is grouped in, the reader's own by default.
    /// - Returns: The phrase.
    public static func sourceNotes(_ count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "archival.count.sourceNotes.one",
                                     defaultValue: "%@ source note"),
                         many: String(localized: "archival.count.sourceNotes.many",
                                      defaultValue: "%@ source notes"),
                         locale: locale)
    }

    /// "1 collection" / "5,893 classes" — how many units an era's ranking reaches, in the unit
    /// lens's own noun.
    ///
    /// - Parameters:
    ///   - count: How many units carry a non-zero value in the band, before the row cap and less a withheld umbrella.
    ///   - lens: Named collections or central-file classes.
    ///   - locale: The locale the count is grouped in, the reader's own by default.
    /// - Returns: The phrase.
    public static func units(_ count: Int, lens: ArchivalUnitLens,
                             locale: Locale = .autoupdatingCurrent) -> String {
        switch lens {
        case .namedCollections:
            return CountCopy.phrase(count,
                                    one: String(localized: "archival.ranking.caption.units.collections.one",
                                                defaultValue: "%@ collection"),
                                    many: String(localized: "archival.ranking.caption.units.collections.many",
                                                 defaultValue: "%@ collections"),
                                    locale: locale)
        case .centralFileClasses:
            return CountCopy.phrase(count,
                                    one: String(localized: "archival.ranking.caption.units.classes.one",
                                                defaultValue: "%@ class"),
                                    many: String(localized: "archival.ranking.caption.units.classes.many",
                                                 defaultValue: "%@ classes"),
                                    locale: locale)
        }
    }

    /// The line above the ranking: how many source notes the era's volumes have, and how much of them the bars drawn
    /// account for.
    ///
    /// "The volumes for 1948–1960 have 59,736 source notes. The 12 bars below account for 9.8% of them." It read "59,736
    /// source notes in 1948–1960", and "in Through 1947" (row L176, the owner's answer 834).
    ///
    /// - Parameters:
    ///   - band: The era.
    ///   - volumeCount: The volumes the era holds, within the scope when there is one.
    ///   - noteCount: Their source notes.
    ///   - barCount: The bars drawn.
    ///   - share: The bars' share of the source notes (``ArchivalRanking/shownShare(weight:)``), or `nil` where the weight has none,
    ///     which leaves the second sentence out.
    ///   - scopeLabel: The scope's name, or `nil` for the whole series.
    ///   - locale: The locale the counts are written in, the reader's own by default.
    /// - Returns: The line.
    public static func sourceNoteLine(band: ArchivalEraBand, volumeCount: Int, noteCount: Int, barCount: Int, share: Double?,
                                      scopeLabel: String?, locale: Locale = .autoupdatingCurrent) -> String {
        let notes = sourceNotes(noteCount, locale: locale)
        let one = 1.formatted(.number.locale(locale))
        // The comma after the scope's name goes inside its quotation marks (the owner's answer 738).
        let volumes = if let scopeLabel {
            SemanticMapPlateScope.insideQuotes(volumeCount == 1
                ? String(format: String(localized: "archival.ranking.notes.scoped.one %@ %@ %@ %@",
                                        defaultValue: "In “%1$@”, the %2$@ volume for %3$@ has %4$@."),
                         scopeLabel, one, band.inSentence, notes)
                : String(format: String(localized: "archival.ranking.notes.scoped.many %@ %@ %@",
                                        defaultValue: "In “%1$@”, the volumes for %2$@ have %3$@."),
                         scopeLabel, band.inSentence, notes))
        } else {
            volumeCount == 1
                ? String(format: String(localized: "archival.ranking.notes.one %@ %@ %@",
                                        defaultValue: "The %1$@ volume for %2$@ has %3$@."), one, band.inSentence, notes)
                : String(format: String(localized: "archival.ranking.notes.many %@ %@",
                                        defaultValue: "The volumes for %1$@ have %2$@."), band.inSentence, notes)
        }
        guard let share else { return volumes }
        let bars = CountCopy.phrase(
            barCount,
            one: String(localized: "archival.ranking.notes.bars.one",
                        defaultValue: "The %1$@ bar below accounts for %2$@ of them."),
            many: String(localized: "archival.ranking.notes.bars.many",
                         defaultValue: "The %1$@ bars below account for %2$@ of them."),
            then: [shareText(share, locale: locale)], locale: locale)
        return "\(volumes) \(bars)"
    }

    /// A share, never rounded to a number that reads as nothing.
    ///
    /// `fractionLength` has a *minimum* of zero, so a plain percent style renders the class
    /// lens's 1977–1992 share — 3 documents in 12,697 notes — as "0%", which states that the
    /// rows below account for none of the era while three bars sit under it. Anything below a
    /// percent says so in words instead. Flows' card says a flow's share the same way (row L176), and Browse ▸
    /// Archives' volume lists a volume's (row L175).
    ///
    /// - Parameters:
    ///   - share: The share, from 0 to 1.
    ///   - locale: The locale the percentage is written in, the reader's own by default.
    /// - Returns: "under 1%", "9.8%", "44%".
    public static func shareText(_ share: Double, locale: Locale = .autoupdatingCurrent) -> String {
        guard share >= 0.01 else {
            return String(localized: "archival.denominator.underOnePercent",
                          defaultValue: "under 1%")
        }
        return share.formatted(.percent.precision(.fractionLength(share < 0.1 ? 1 : 0)).locale(locale))
    }

    /// Where to look when far more of an era's source notes name the other kind of unit: the ranking's choice of what to
    /// show, by the names its menu gives (row L176, the owner's answer 834). It carries Markdown, for the names.
    ///
    /// - Parameter lens: The kind to switch to.
    /// - Returns: The sentences.
    public static func switchLens(to lens: ArchivalUnitLens) -> String {
        switch lens {
        case .centralFileClasses:
            String(localized: "archival.denominator.tryClasses",
                   defaultValue: "Far more of these source notes name a central-file number than a collection. To rank those, set **Show** to **Central-file classes**.")
        case .namedCollections:
            String(localized: "archival.denominator.tryCollections",
                   defaultValue: "Far more of these source notes name a collection than a central-file number. To rank those, set **Show** to **Named collections**.")
        }
    }

    /// The ranking card's caption: which volumes the era holds, how many units they reach, and how a volume gets its era.
    ///
    /// Until row L176 it read "Volumes covering 1948–1960 — 122 of them — draw on 698 collections", which said nothing of
    /// the volumes with documents from two eras (the owner's answer 834). The sentence on colors is the named collections'
    /// alone, since a class's bars are all one color.
    ///
    /// **"Draw on" is false above a pointers chart.** The other two weights rank where documents
    /// came from; the pointers weight ranks what footnotes pointed at and FRUS did not print, so the
    /// sentence branches rather than being reused with a different number in it.
    ///
    /// - Parameters:
    ///   - band: The era.
    ///   - bandVolumeCount: The volumes the era holds, within the scope when there is one.
    ///   - unitsReached: Units with a non-zero value in the band, before the row cap and less a withheld umbrella.
    ///   - lens: Named collections or central-file classes.
    ///   - measuresPrintedMaterial: `false` for the unprinted-pointers weight.
    ///   - locale: The locale the counts are grouped in, the reader's own by default.
    /// - Returns: The caption.
    public static func rankingCaption(band: ArchivalEraBand, bandVolumeCount: Int, unitsReached: Int,
                                      lens: ArchivalUnitLens, measuresPrintedMaterial: Bool,
                                      locale: Locale = .autoupdatingCurrent) -> String {
        let units = units(unitsReached, lens: lens, locale: locale)
        let volumes = CountCopy.volumes(bandVolumeCount, locale: locale)
        let single = bandVolumeCount == 1
        let format = if !measuresPrintedMaterial {
            String(localized: "archival.ranking.caption.pointers.v2 %@ %@ %@",
                   defaultValue: "Footnotes in the %1$@ for %2$@ cite unprinted material in %3$@.")
        } else if single {
            String(localized: "archival.ranking.caption.v2.one %@ %@ %@", defaultValue: "The %1$@ for %2$@ draws on %3$@.")
        } else {
            String(localized: "archival.ranking.caption.v2.many %@ %@ %@", defaultValue: "The %1$@ for %2$@ draw on %3$@.")
        }
        var sentences = [String(format: format, volumes, band.inSentence, units)]
        sentences.append(single
            ? String(localized: "archival.ranking.caption.era.one",
                     defaultValue: "It counts in this era by the middle year it covers.")
            : String(localized: "archival.ranking.caption.era.many",
                     defaultValue: "Each volume counts in one era, by the middle year it covers."))
        if lens == .namedCollections {
            sentences.append(String(localized: "archival.ranking.caption.colors",
                                    defaultValue: "Bars are colored by who holds the records."))
        }
        return sentences.joined(separator: " ")
    }

    /// A ranking bar's VoiceOver value: "12,067 documents, Presidential library".
    ///
    /// It read the value through a `%lld` before the weight's lower-cased title, which VoiceOver
    /// spoke as "12067 documents" and, at one, "1 volumes".
    ///
    /// - Parameters:
    ///   - value: The bar's value under the weight.
    ///   - weight: The Count-by weight.
    ///   - custodian: Who holds the records, as the legend names them.
    /// - Returns: The value.
    public static func rankingAccessibilityValue(_ value: Int, weight: ArchivalWeight,
                                                 custodian: String) -> String {
        String(format: String(localized: "archival.ranking.a11y %@ %@",
                              defaultValue: "%1$@, %2$@"),
               weight.countPhrase(value), custodian)
    }

    /// What the ranking leaves out while *Central Files* is hidden: the Central Files cited without years, with their count
    /// in the weight's own words. The screen, the figure and the full list's file say it (row L176, the owner's answer 834).
    ///
    /// The reason, that their bar would flatten the scale, stands only where it would (``ArchivalRanking/hiddenUmbrellaFlattensScale``).
    /// Until row L176 the screen gave it in every era, over 43 documents in 1969–1976 whose longest bar is 7,398.
    ///
    /// - Parameters:
    ///   - hidden: The withheld record's value in the era.
    ///   - weight: The Count-by weight.
    ///   - flattensScale: Whether its bar would be at least twice the longest one drawn.
    ///   - locale: The locale the count is grouped in, the reader's own by default.
    /// - Returns: The sentence.
    public static func umbrellaLeftOut(_ hidden: Int, weight: ArchivalWeight, flattensScale: Bool,
                                       locale: Locale = .autoupdatingCurrent) -> String {
        if flattensScale {
            return String(format: String(localized: "archival.plate.ranking.umbrella %@",
                                         defaultValue: "The ranking leaves out the Central Files cited without years, since a bar of %@ would flatten the scale."),
                          weight.countPhrase(hidden, locale: locale))
        }
        if weight == .volumes {
            return CountCopy.phrase(
                hidden,
                one: String(localized: "archival.ranking.umbrella.volumes.one",
                            defaultValue: "The ranking leaves out the Central Files cited without years, which %@ of these volumes names."),
                many: String(localized: "archival.ranking.umbrella.volumes.many",
                             defaultValue: "The ranking leaves out the Central Files cited without years, which %@ of these volumes name."),
                locale: locale)
        }
        let format = hidden == 1
            ? String(localized: "archival.ranking.umbrella.counted.one %@",
                     defaultValue: "The ranking leaves out the Central Files cited without years, which %@ names.")
            : String(localized: "archival.ranking.umbrella.counted.many %@",
                     defaultValue: "The ranking leaves out the Central Files cited without years, which %@ name.")
        return String(format: format, weight.countPhrase(hidden, locale: locale))
    }

    /// The same under the chart on screen, with where to include them. It carries Markdown, for the control's names.
    public static func umbrellaCaveat(_ ranking: ArchivalRanking, weight: ArchivalWeight,
                                      locale: Locale = .autoupdatingCurrent) -> String? {
        guard let hidden = ranking.hiddenUmbrellaValue else { return nil }
        let leftOut = umbrellaLeftOut(hidden, weight: weight, flattensScale: ranking.hiddenUmbrellaFlattensScale, locale: locale)
        let include = String(localized: "archival.ranking.umbrella.include",
                             defaultValue: "To include them, set **Central Files** to **Shown**.")
        return "\(leftOut) \(include)"
    }

    // MARK: The files in a group

    /// What the list under the chart says of the groups it opens (row L176, the owner's answer 834). A group's files add up
    /// to its bar under every weight but Volumes, where a volume that cites two of them counts once.
    ///
    /// - Parameter weight: The Count-by weight.
    /// - Returns: The caption.
    public static func groupsCaption(weight: ArchivalWeight) -> String {
        weight == .volumes
            ? String(localized: "archival.families.caption.volumes",
                     defaultValue: "The chart ranks related files together, so POL 27 VIET S and POL 27 ARAB-ISR both count under POL 27. Open a group for each file’s full number, which a pull slip needs. Their counts don’t add up to the group’s bar, because a volume that cites two of its files counts once for the group.")
            : String(localized: "archival.families.caption.documents",
                     defaultValue: "The chart ranks related files together, so POL 27 VIET S and POL 27 ARAB-ISR both count under POL 27. Open a group for each file’s full number, which a pull slip needs. Their counts add up to the group’s bar.")
    }

    /// "52 files": how many of a group's files have a line under the weight on screen.
    public static func files(_ count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "archival.families.count.one", defaultValue: "%@ file"),
                         many: String(localized: "archival.families.count.many", defaultValue: "%@ files"),
                         locale: locale)
    }

    // MARK: The full list

    /// The button under the chart that opens every unit the era reaches: "Show all 698 collections in this era".
    public static func showAll(_ count: Int, lens: ArchivalUnitLens, locale: Locale = .autoupdatingCurrent) -> String {
        String(format: count == 1
                ? String(localized: "archival.allUnits.button.v2.one %@", defaultValue: "Show the %@ in this era")
                : String(localized: "archival.allUnits.button.v2.many %@", defaultValue: "Show all %@ in this era"),
               units(count, lens: lens, locale: locale))
    }

    /// The full list's own name.
    public static func fullListTitle(lens: ArchivalUnitLens) -> String {
        lens == .namedCollections
            ? String(localized: "archival.allUnits.title.collections", defaultValue: "All Collections")
            : String(localized: "archival.allUnits.title.classes", defaultValue: "All Classes")
    }

    /// What the full list is ranked by, and what it leaves out as the chart does.
    ///
    /// - Parameters:
    ///   - weight: The Count-by weight.
    ///   - leavesOutUmbrella: Whether the chart withholds a Central Files record that has a value in this era.
    /// - Returns: The footer.
    public static func fullListFooter(weight: ArchivalWeight, leavesOutUmbrella: Bool) -> String {
        let ranked = String(format: String(localized: "archival.allUnits.footer.v2 %@",
                                           defaultValue: "Ranked by %@, as in the chart."), weight.title.lowercased())
        guard leavesOutUmbrella else { return ranked }
        let leftOut = String(localized: "archival.allUnits.footer.umbrella",
                             defaultValue: "This list leaves out the Central Files cited without years, as the chart does.")
        return "\(ranked) \(leftOut)"
    }

    // MARK: The Network's dock (#1643)

    /// What the Network's dock says while nothing is selected: how many partners the graph draws of those it could, what
    /// distance and the rings mark, how many collections there are to link, what a link is, and what stands for the Central
    /// Files (row L176, the owner's answer 834).
    ///
    /// It spoke of nodes, a threshold, volume-grain links and affinity, and never said what the strongest link is a share
    /// of. Each count agrees with its words at one (#1643).
    ///
    /// The numbers written in words are the graph's own: six circles for each custodian
    /// (``ArchivalNetworkGraph/sectorCap``), six squares (``ArchivalNetworkGraph/classCap``), two volumes
    /// (``ArchivalNetworkBuilder/minimumSharedVolumes``), and the rings' three shares
    /// (``ArchivalNetworkBuilder/ringFractions``).
    ///
    /// - Parameters:
    ///   - graph: The whole graph, with a partner in it.
    ///   - locale: The locale that writes the numbers, the reader's own by default.
    /// - Returns: The dock's sentences.
    public static func networkSummary(_ graph: ArchivalNetworkGraph, locale: Locale = .autoupdatingCurrent) -> String {
        func number(_ count: Int) -> String { count.formatted(.number.locale(locale)) }
        var sentences: [String] = []
        // Counted over one population: the squares of the Central Files' classes are partners on both sides.
        sentences.append(graph.isCapped
            ? String(format: String(localized: "archival.network.dock.draws.some %@ %@",
                                    defaultValue: "The graph draws %1$@ of the %2$@ partners whose link is strong enough to show, six circles at most for each custodian."),
                     number(graph.nodes.count), number(graph.nodesAboveThreshold))
            : CountCopy.phrase(graph.nodes.count,
                               one: String(localized: "archival.network.dock.draws.all.one",
                                           defaultValue: "The graph draws the %@ partner whose link is strong enough to show."),
                               many: String(localized: "archival.network.dock.draws.all.many",
                                            defaultValue: "The graph draws the %@ partners whose link is strong enough to show."),
                               locale: locale))
        let strongest: String
        switch graph.measure {
        case .sharedVolumes:
            strongest = graph.strongestMeasureValue.formatted(.percent.precision(.fractionLength(0)).locale(locale))
            sentences.append(String(localized: "archival.network.dock.distance.volumes",
                                    defaultValue: "Distance from the center shows link strength: of all the volumes that cite either collection, the share that cite both."))
        case .sharedDocuments:
            strongest = number(Int(graph.strongestMeasureValue))
            sentences.append(String(localized: "archival.network.dock.distance.documents",
                                    defaultValue: "Distance from the center shows link strength: for each volume that cites both collections, the app takes the smaller of their two document counts, and adds these up."))
        }
        sentences.append(String(format: String(localized: "archival.network.dock.rings %@",
                                               defaultValue: "The dashed rings mark three quarters, one half, and one quarter of the strongest link here (%@)."),
                                strongest))
        sentences.append(CountCopy.phrase(graph.partnersTotal,
                                          one: String(localized: "archival.network.dock.partners.one",
                                                      defaultValue: "In all, %@ collection shares two or more volumes with this one."),
                                          many: String(localized: "archival.network.dock.partners.many",
                                                       defaultValue: "In all, %@ collections share two or more volumes with this one."),
                                          locale: locale))
        sentences.append(String(localized: "archival.network.dock.link",
                                defaultValue: "A link means that the same volumes cite both, not that the same documents do."))
        if graph.classNodeCount > 0 {
            sentences.append(CountCopy.phrase(graph.classNodeCount,
                                              one: String(localized: "archival.network.dock.squares.one",
                                                          defaultValue: "The %@ square is a class of the Central Files, drawn in place of their circle."),
                                              many: String(localized: "archival.network.dock.squares.many",
                                                           defaultValue: "The %@ squares are classes of the Central Files, drawn in place of their circle, six at most."),
                                              locale: locale))
        }
        switch graph.expansionNotDrawn {
        case .collapsed:
            break
        case .decimalClasses:
            sentences.append(String(localized: "archival.network.dock.noClass.decimal",
                                    defaultValue: "No decimal class has a link strong enough to show."))
        case .subjectNumeric:
            sentences.append(String(localized: "archival.network.dock.noClass.subjectNumeric",
                                    defaultValue: "No subject-numeric class has a link strong enough to show."))
        }
        return sentences.joined(separator: " ")
    }

    /// Why the Network has nothing to draw around a collection, and where the reader sees its partners all the same
    /// (row L176, the owner's answer 834). It carries Markdown, for the names of the page's menu and its choice.
    ///
    /// It said that no other collection shares two or more volumes with the one chosen, and to lower the threshold. For
    /// INR–NIE Files 260 do, and what is missing is documents: the app matched none to those files. Lowering the slider
    /// never helps, since it is a share of the strongest link, which always passes.
    ///
    /// - Parameters:
    ///   - focus: The collection chosen.
    ///   - partners: How many collections share two or more volumes with it (``ArchivalNetworkGraph/partnersTotal``).
    ///   - isMatched: Whether the app matched a document to it (`CollectionUsageIndex.hasRow(forCollectionId:)`).
    ///   - locale: The locale that groups the count, the reader's own by default.
    /// - Returns: The sentences.
    public static func networkNothingToDraw(_ focus: AuthorityCollectionRecord, partners: Int, isMatched: Bool,
                                            locale: Locale = .autoupdatingCurrent) -> String {
        guard partners > 0 else {
            return String(format: String(localized: "archival.network.none.partners %@",
                                         defaultValue: "No other collection is cited in two or more of the same volumes as %@."),
                          ArchivalNetworkBuilder.sentenceName(focus.name, endsSentence: true))
        }
        let name = ArchivalNetworkBuilder.sentenceName(focus.name)
        return isMatched
            ? CountCopy.phrase(partners,
                               one: String(localized: "archival.network.none.shared.one",
                                           defaultValue: "The app counts no shared documents between %2$@ and the %1$@ collection cited in two or more of the same volumes. To see it, set **Link strength** to **Shared volumes**."),
                               many: String(localized: "archival.network.none.shared.many",
                                            defaultValue: "The app counts no shared documents between %2$@ and the %1$@ collections cited in two or more of the same volumes. To see them, set **Link strength** to **Shared volumes**."),
                               then: [name], locale: locale)
            : CountCopy.phrase(partners,
                               one: String(localized: "archival.network.none.unmatched.one",
                                           defaultValue: "The app matched no document to %2$@, so it has no shared documents to count. To see the %1$@ collection cited in two or more of the same volumes, set **Link strength** to **Shared volumes**."),
                               many: String(localized: "archival.network.none.unmatched.many",
                                            defaultValue: "The app matched no document to %2$@, so it has no shared documents to count. To see the %1$@ collections cited in two or more of the same volumes, set **Link strength** to **Shared volumes**."),
                               then: [name], locale: locale)
    }

    /// The Network's card for a selected wedge (#825f): how many of the graph's partners its custodian holds, and which
    /// of those shares the most volumes with the focus.
    ///
    /// Each state has a sentence of its own, in the owner's words (row L169, answer 738). One sentence for all of them
    /// picked out a strongest partner where every one shares the same number, said "6 partners, 6 of them", and gave a
    /// group's strongest as though it were the graph's: "Of those 5" says which it is. A partner is any node the whole
    /// graph draws, a class square included.
    ///
    /// - Parameters:
    ///   - category: The custodian whose wedge is selected.
    ///   - graph: The whole graph, not the one group that "Show Only This Group" leaves drawn.
    ///   - canLowerThreshold: Whether the slider "Show links above" can go lower, which may bring a partner in.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The card's sentence.
    public static func networkGroup(_ category: ArchivalRepositoryCategory, in graph: ArchivalNetworkGraph,
                                    canLowerThreshold: Bool, locale: Locale = .autoupdatingCurrent) -> String {
        let group = graph.nodes.filter { $0.category == category }
        let most = group.map(\.sharedVolumeCount).max() ?? 0
        // The nodes come strongest first by the measure on screen, so of several that tie, the one drawn nearest the focus
        // is named.
        guard let first = group.first(where: { $0.sharedVolumeCount == most }) else {
            return canLowerThreshold
                ? String(localized: "archival.network.group.sentence.none.lower",
                         defaultValue: "No partner in this group has a link strong enough to show. Lower “Show links above” to look for weaker ones.")
                : String(localized: "archival.network.group.sentence.none",
                         defaultValue: "No partner in this group has a link strong enough to show.")
        }
        func number(_ count: Int) -> String { count.formatted(.number.locale(locale)) }
        let sharing = group.count { $0.sharedVolumeCount == most }
        // Cut like every name inside a panel sentence (#1468), and without the mark its volume printed after it.
        let name = ArchivalNetworkBuilder.sentenceName(first.label)
        let volumes = CountCopy.phrase(most,
                                       one: String(localized: "archival.network.group.sharedVolumes.one",
                                                   defaultValue: "%@ shared volume"),
                                       many: String(localized: "archival.network.group.sharedVolumes.many",
                                                    defaultValue: "%@ shared volumes"),
                                       locale: locale)
        if group.count == graph.nodes.count {
            switch (group.count, sharing) {
            case (1, _):
                return String(format: String(
                    localized: "archival.network.group.sentence.only %@ %@",
                    defaultValue: "The full graph shows 1 partner, and it’s in this group: %1$@, with %2$@."),
                    name, volumes)
            case (2, 2):
                return String(format: String(
                    localized: "archival.network.group.sentence.both.same %@",
                    defaultValue: "The full graph shows 2 partners, both in this group, with %@ each."), volumes)
            case (2, _):
                return String(format: String(
                    localized: "archival.network.group.sentence.both.leader %@ %@",
                    defaultValue: "The full graph shows 2 partners, both in this group. %1$@ shares the most volumes: %2$@."),
                    name, number(most))
            case (_, group.count):
                return String(format: String(
                    localized: "archival.network.group.sentence.all.same %@ %@",
                    defaultValue: "The full graph shows %1$@ partners, all in this group, with %2$@ each."),
                    number(group.count), volumes)
            case (_, 1):
                return String(format: String(
                    localized: "archival.network.group.sentence.all.leader %@ %@ %@",
                    defaultValue: "The full graph shows %1$@ partners, all in this group. %2$@ shares the most volumes: %3$@."),
                    number(group.count), name, number(most))
            default:
                return String(format: String(
                    localized: "archival.network.group.sentence.all.tie %@ %@ %@ %@",
                    defaultValue: "The full graph shows %1$@ partners, all in this group. %2$@ is one of %3$@ that share the most volumes: %4$@ each."),
                    number(group.count), name, number(sharing), number(most))
            }
        }
        let partners = number(graph.nodes.count)
        switch (group.count, sharing) {
        case (1, _):
            return String(format: String(
                localized: "archival.network.group.sentence.one %@ %@ %@",
                defaultValue: "The full graph shows %1$@ partners, 1 of them in this group: %2$@, with %3$@."),
                partners, name, volumes)
        case (_, group.count):
            return String(format: String(
                localized: "archival.network.group.sentence.several.same %@ %@ %@",
                defaultValue: "The full graph shows %1$@ partners, %2$@ of them in this group, with %3$@ each."),
                partners, number(group.count), volumes)
        case (_, 1):
            return String(format: String(
                localized: "archival.network.group.sentence.several.leader %@ %@ %@ %@",
                defaultValue: "The full graph shows %1$@ partners, %2$@ of them in this group. Of those %2$@, %3$@ shares the most volumes: %4$@."),
                partners, number(group.count), name, number(most))
        default:
            return String(format: String(
                localized: "archival.network.group.sentence.several.tie %@ %@ %@ %@ %@",
                defaultValue: "The full graph shows %1$@ partners, %2$@ of them in this group. Of those %2$@, %3$@ is one of %4$@ that share the most volumes: %5$@ each."),
                partners, number(group.count), name, number(sharing), number(most))
        }
    }

    // MARK: Your Library

    /// What Your Library counts, over its charts: the reader's source notes, in how many of their volumes, and how many
    /// volumes the series has besides (row L176, the owner's answer 834). It carries Markdown, for "your".
    ///
    /// The page said that it was "not from the bundled corpus-wide aggregates", and gave three of its counts again at its
    /// foot.
    ///
    /// - Parameters:
    ///   - notes: The source notes in the reader's index.
    ///   - volumes: The volumes that have one.
    ///   - indexed: The volumes the reader has indexed.
    ///   - others: The volumes of the series that they haven't, or `nil` while that isn't known.
    ///   - locale: The locale that groups the counts, the reader's own by default.
    /// - Returns: The sentences.
    public static func libraryIntro(notes: Int, volumes: Int, indexed: Int, others: Int?,
                                    locale: Locale = .autoupdatingCurrent) -> String {
        func number(_ count: Int) -> String { count.formatted(.number.locale(locale)) }
        let noted = sourceNotes(notes, locale: locale)
        let counted = volumes < indexed
            ? String(format: String(localized: "archival.library.counts.some %@ %@ %@",
                                    defaultValue: "These charts count **your** library: %1$@, in %2$@ of the %3$@ volumes you’ve indexed."),
                     noted, number(volumes), number(indexed))
            : CountCopy.phrase(volumes,
                               one: String(localized: "archival.library.counts.all.one",
                                           defaultValue: "These charts count **your** library: %2$@, in the %1$@ volume you’ve indexed."),
                               many: String(localized: "archival.library.counts.all.many",
                                            defaultValue: "These charts count **your** library: %2$@, in the %1$@ volumes you’ve indexed."),
                               then: [noted], locale: locale)
        guard let others else { return counted }
        let rest = others == 0
            ? String(localized: "archival.library.others.none", defaultValue: "The series has no other volumes.")
            : CountCopy.phrase(others,
                               one: String(localized: "archival.library.others.one", defaultValue: "The series has %@ more volume."),
                               many: String(localized: "archival.library.others.many", defaultValue: "The series has %@ more volumes."),
                               locale: locale)
        return "\(counted) \(rest)"
    }

    /// Which of the collections in the reader's source notes Your Library lists, of how many: what the screen says first, and
    /// what the saved table says of its rows (#2400).
    ///
    /// - Parameters:
    ///   - profile: The library's profile, with a collection in it.
    ///   - place: Where the volumes are indexed (#2197): on a server, as the web edition's are, the notes are the server's.
    ///   - locale: The locale that groups the counts, the reader's own by default.
    /// - Returns: The sentence.
    public static func libraryCollectionsListed(_ profile: ArchivalLibraryProfile, place: LibraryPlace = .device,
                                                locale: Locale = .autoupdatingCurrent) -> String {
        func number(_ count: Int) -> String { count.formatted(.number.locale(locale)) }
        let listed = profile.collections.count, onServer = place == .server
        guard profile.collectionCount <= listed else {
            return String(format: onServer
                ? String(localized: "archival.library.collections.first.server %@ %@",
                         defaultValue: "These are the %1$@ collections this server’s source notes name most, of %2$@.")
                : String(localized: "archival.library.collections.first %@ %@",
                         defaultValue: "These are the %1$@ collections your source notes name most, of %2$@."),
                number(listed), number(profile.collectionCount))
        }
        return CountCopy.phrase(
            listed,
            one: onServer
                ? String(localized: "archival.library.collections.all.one.server",
                         defaultValue: "This is the %@ collection this server’s source notes name.")
                : String(localized: "archival.library.collections.all.one",
                         defaultValue: "This is the %@ collection your source notes name."),
            many: onServer
                ? String(localized: "archival.library.collections.all.many.server",
                         defaultValue: "These are the %@ collections this server’s source notes name.")
                : String(localized: "archival.library.collections.all.many",
                         defaultValue: "These are the %@ collections your source notes name."),
            locale: locale)
    }

    /// What Your Library's list of collections has, of how many, and which source notes it can't list (row L176, the owner's
    /// answer 834).
    ///
    /// - Parameters:
    ///   - profile: The library's profile.
    ///   - locale: The locale that groups the counts, the reader's own by default.
    /// - Returns: The sentences.
    public static func libraryCollections(_ profile: ArchivalLibraryProfile, locale: Locale = .autoupdatingCurrent) -> String {
        let list = profile.collections.isEmpty
            ? String(localized: "archival.library.collections.empty",
                     defaultValue: "None of your volumes’ source notes names a collection the app recognizes.")
            : libraryCollectionsListed(profile, locale: locale)
        let central = profile.centralFileNoteCount, unknown = profile.unresolvedCollectionNoteCount
        guard central + unknown > 0 else { return list }
        let centralFiles = CountCopy.phrase(central,
                                            one: String(localized: "archival.library.collections.apart.central.one",
                                                        defaultValue: "%@ note that cites the central files, which are filing systems, not collections"),
                                            many: String(localized: "archival.library.collections.apart.central.many",
                                                         defaultValue: "%@ notes that cite the central files, which are filing systems, not collections"),
                                            locale: locale)
        let apart: String
        if central > 0, unknown > 0 {
            apart = CountCopy.phrase(unknown,
                                     one: String(localized: "archival.library.collections.apart.both.one",
                                                 defaultValue: "%2$@, and %1$@ that names something the app doesn’t recognize"),
                                     many: String(localized: "archival.library.collections.apart.both.many",
                                                  defaultValue: "%2$@, and %1$@ that name something the app doesn’t recognize"),
                                     then: [centralFiles], locale: locale)
        } else if central > 0 {
            apart = centralFiles
        } else {
            apart = CountCopy.phrase(unknown,
                                     one: String(localized: "archival.library.collections.apart.unknown.one",
                                                 defaultValue: "%@ note that names something the app doesn’t recognize"),
                                     many: String(localized: "archival.library.collections.apart.unknown.many",
                                                  defaultValue: "%@ notes that name something the app doesn’t recognize"),
                                     locale: locale)
        }
        // With no collection listed there is no "them" for the notes to be left out of.
        let lead = profile.collections.isEmpty
            ? String(localized: "archival.library.collections.apart.alone %@", defaultValue: "Not counted: %@.")
            : String(localized: "archival.library.collections.apart %@", defaultValue: "Not counted among them: %@.")
        return "\(list) \(String(format: lead, apart))"
    }

    // MARK: Shared class codes (#1257)

    /// The link under a file whose country's number other places have too: "61 also names Russia", "11F also names 4 other places".
    ///
    /// It stood after the name and said "and 1 other", which read as one more subject once names had a subject at their end: "Cuba —
    /// Financial conditions and 1 other" (the owner's answer 1102). Three such files in four have one other place, so the line names it.
    ///
    /// - Parameters:
    ///   - number: The country's number, as the file's prints it.
    ///   - places: The other places, one or more.
    /// - Returns: The line.
    public static func alsoNames(number: String, places: [String]) -> String {
        guard places.count > 1 else {
            return String(format: String(localized: "archival.gloss.alsoNames.one %@ %@", defaultValue: "%1$@ also names %2$@"),
                          number, places.first ?? "")
        }
        return String(format: String(localized: "archival.gloss.alsoNames.many %@ %@", defaultValue: "%1$@ also names %2$@ other places"),
                      number, places.count.formatted())
    }

    /// ``alsoNames(number:places:)`` for a ranked file, or `nil` for a row whose name is one place's.
    public static func alsoNames(_ row: ArchivalRankingRow) -> String? {
        row.glossAlternates.isEmpty ? nil : alsoNames(number: row.countryNumber ?? row.label, places: row.glossAlternates)
    }

    /// A name as a saved table writes it: alone, or with what else its number names, since a spreadsheet can't open a list: "Union of
    /// Soviet Socialist Republics — Railway (61 also names Russia)".
    ///
    /// - Parameters:
    ///   - gloss: The name.
    ///   - others: ``alsoNames(number:places:)``, or `nil`.
    /// - Returns: The cell's reading.
    public static func exportReading(gloss: String, others: String?) -> String {
        guard let others else { return gloss }
        return String(format: String(localized: "archival.export.alsoNames %@ %@", defaultValue: "%1$@ (%2$@)"), gloss, others)
    }

    /// A ranked unit as a table names it, in the chart's own table and in the full list's: a collection by its name, and a central
    /// file by its number and what that means, "793.94 — China and Japan" (rows L188 and L209, the owner's answer 985). Where the name has
    /// its years, since another file has the number too, what else the number names goes in with them: "861.00 — Union of Soviet Socialist
    /// Republics — Political affairs (1910–1949; 61 also names Russia)" (row L215).
    ///
    /// - Parameter row: The ranked row.
    /// - Returns: The cell.
    public static func tableLabel(of row: ArchivalRankingRow) -> String {
        guard let gloss = row.gloss else { return row.label }
        var name = gloss, also = alsoNames(row)
        if let years = row.years, let others = also {
            let ending = DecimalClassLabelTable.dated("", years)
            if name.hasSuffix(ending) {
                name.removeLast(ending.count)
                also = "\(DecimalClassLabelTable.inWords(years)); \(others)"
            }
        }
        return "\(row.label) — \(exportReading(gloss: name, others: also))"
    }
}

// MARK: - ArchivalWeight count phrases

extension ArchivalWeight {

    /// `count` of this weight as a phrase — "12,067 documents", "1 volume" — in the segment's own
    /// words, for the umbrella caveat on screen and in the export (#1374).
    ///
    /// Those sentences set a `%lld` beside the lower-cased segment title, which printed "accounts
    /// for 12067 documents in the 1948–1960 volumes"; and since the title is plural, a count of one
    /// could not be said at all.
    ///
    /// - Parameters:
    ///   - count: How many.
    ///   - locale: The locale the count is grouped in, the reader's own by default (row Copy-1).
    /// - Returns: The phrase, grouped and singular at one.
    public func countPhrase(_ count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        switch self {
        case .documents:
            return CountCopy.documents(count, locale: locale)
        case .volumes:
            return CountCopy.volumes(count, locale: locale)
        case .unprintedPointers:
            return CountCopy.phrase(count,
                                    one: String(localized: "archival.weight.count.unprintedPointers.one",
                                                defaultValue: "%@ unprinted pointer"),
                                    many: String(localized: "archival.weight.count.unprintedPointers.many",
                                                 defaultValue: "%@ unprinted pointers"),
                                    locale: locale)
        }
    }
}
