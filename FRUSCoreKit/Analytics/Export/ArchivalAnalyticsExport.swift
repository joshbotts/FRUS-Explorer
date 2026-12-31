// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - ArchivalExportRequest

/// One archival chart's data plus the methods statement that must travel with it (#787).
///
/// Bundled as a value so the two `Canvas` modes, which own their own state, can hand an export
/// up to the shell that holds the share sheet without also inheriting its plumbing.
struct ArchivalExportRequest: Identifiable, Equatable {
    /// The table to write.
    let table: ChartInspectorData
    /// The methods statement to stamp above it.
    let provenance: AnalyticsProvenance

    var id: String { table.id }
}

// MARK: - ArchivalAnalyticsExport

/// The provenance statements the archival surfaces stamp on their exports.
///
/// ## Why these are not the analytics dashboards' provenance
/// Every field the three older dashboards fill is about a term searched over a dated corpus. None
/// of the archival figures is either: they count **source notes**, they are scoped by an era band
/// or by the reader's own library rather than by a year range, and not one of them reads a
/// document's date. So `appliesDocumentDating` is `false` throughout — the word cloud set that
/// precedent for exactly this reason, and printing "each document is placed at its TEI `<date>`…"
/// above a table that never looked at a date is a methods statement about work the export did not
/// do.
///
/// ## What the caveats have to carry
/// The archival numbers are the ones in this app that most need their method attached, because
/// they are honest but counter-intuitive: the three weights count **different populations** —
/// Documents and Volumes measure where documents were drawn from, Unprinted pointers measures
/// where readers were sent, and it is never added to the other two — and the default view
/// **withholds** the Central Files umbrella. A CSV that stated neither would be read as a
/// complete ranking.
///
/// Version history:
///   1.0 — Session 2026-08-09: #787
///   1.1 — Session 2026-08-10: #832 — `lifecycles` retired with its card, `collectionTimeline`
///          added for the collection record's Cited Over Time chart
///   1.2 — Session 2026-08-10: #826 — the ranking states its class grain and its denominator
///   1.3 — Session 2026-08-11: #827 — the ranking's scope reaches the label and the caveats
///   1.4 — 2026-09-30: #1478 — the ranking's Scope sentence counts in the unit lens's own noun,
///          and the timeline's states its buckets as the code draws them, with no era count
///   1.5 — PV-1 (the 2026-09-28 audit): a class ranking states the State Department's schedule
///          where it reads it (`rankingSources`)
///   1.6 — index version 69: the grain caveat says a designator with no number is grouped
///          under its category alone (`archival.export.caveat.grain.v2`)
///   1.7 — 2026-11-12 (FRUS Explorer Light, S24c): moved into FRUSCoreKit, public
///   1.8 — 2026-11-26 (L26, decision 191): the Flows export's Scope caveat names the Subject-Numeric file
///          beside the decimal number
///   1.9 — 2026-12-05 (row Copy-1): `ranking` and `flows` take the locale their counts and shares are written in,
///          the reader's own by default, so an export's proof writes them under its fixed host
///   2.0 — 2026-12-06 (row L118, the owner's answer 237): the ranking, the network, the flows and the timeline
///          state the whole published series (`wholeSeriesCorpusStatement`) and take no count of the device's,
///          where each said its counts covered "only the N volumes indexed on this device"; `library` takes the
///          device's volumes set against the catalog (`AnalyticsProvenance.IndexedVolumes`)
///   2.1 — 2026-12-06 (row L118, the owner's answer 260): a whole-series export names how many volumes its data
///          file counted and the day (``corpusStatement(counted:locale:)``, which replaces
///          `wholeSeriesCorpusStatement`), or claims no whole series; the ranking, the network and the timeline take
///          the file's `counted`, the flows read theirs from `ArchivalFlowsData.seriesCount`; and the timeline's Scope
///          line and the flows' Coverage, Excluded and unprinted Scope lines claim the series no more
///   2.2 — 2026-12-06 (row L118, the owner's answer 263, "Date online check"): `library` passes what the device's
///          volumes cover of the series (`AnalyticsProvenance.IndexedVolumes.coverage`), so its corpus caveat claims the
///          whole series only with the day the app checked it online; its Scope sentence counts the volumes FRUS Explorer
///          offers where it said "volumes in the series", takes the locale its counts are written in, and groups them
///          (`archival.export.caveat.library.offered.one` and `.many`)
///   2.3 — 2026-12-08 (row Copy-5): `library` says that its figures change as you index more volumes only while the
///          device lacks a volume FRUS Explorer offers (`archival.export.caveat.library.partial`, L118's second
///          finding); and the ranking carries a short plate (``rankingPlate(band:lens:weight:hiddenUmbrella:bandVolumeCount:scopeLabel:counted:locale:)``;
///          D1), which its figure prints in place of the method block, which the CSV keeps
///   2.4 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`, and a
///          verb or pronoun a count governs agrees with it (the owner's answer 668)
///   2.5 — 2026-12-19 (#2197): where the host's volumes are: the corpus line and each builder that prints it take a
///          `place:`, and `library` reads its indexed volumes' (`AnalyticsProvenance.IndexedVolumes.place`); on a
///          server, as the web edition's are, they say "this server" where they said "you have indexed on this device"
///   2.6 — 2026-12-21 (row L169, the owner's answer 738): the ranking's scope line gives a name that ends in a period no
///          second one
///   2.7 — 2026-12-23 (row L176, the owner's answer 834): a saved ranking says what its own count is, and not what all three
///          are; whose source notes name what it ranks, and what its rows leave out of them; and each table is grouped by
///          what a row is. `network` takes the graph itself, for how strong a link it needed; a table of unprinted material
///          counts the volumes it can draw from; and a timeline's rows are eras, each volume in one by the years in its title
///   2.8 — 2026-12-29 (row L188): `flows` states the layer between central files (the owner's answer 947), whose references a
///          table of collections no longer calls left out; and `library`'s table of collections says of how many (#2400)
///   2.9 — 2026-12-30 (row L208, the owner's answer 1013): a table between collections and central files, which says which of
///          the two a document counts under where its note gives both
///   2.10 — 2026-12-31 (row L209, the owner's answers 985 and 1057): the chart's own table of central files has what each number
///          means, so it states the filing manuals too; and the line on names says what 00 is, and that a World War's files are
///          named for the war. 2.11 — the same day (row L215, answer 1113): and by which years a file is named, and what has no name
public enum ArchivalAnalyticsExport {

    /// What a whole-series export covers, and when its data was counted: the ranking's, the network's, the flows' and
    /// a collection's timeline's (row L118, the owner's answers 237 and 260).
    ///
    /// Each reads bundled files made from the whole published series (the collection authority, the usage and
    /// pointer indexes, the flow index), and none reads this device's index. Until L118 none passed a statement, so
    /// `AnalyticsProvenance.corpusCaveat(for:)` said their counts covered "only the N volumes indexed on this
    /// device, not the entire FRUS series" (Copy-1's finding 1). `library`, which counts what the device has indexed,
    /// keeps the device's caveat.
    ///
    /// **The claim names its count and its day** (the owner's answer 260: "Because the scope of the series evolves as
    /// new volumes are published, claims to represent "the whole series" are only valid when accompanied with a
    /// date."). The count is the volumes the export's own data file counted and the day is the day it counted them
    /// (`AnalyticsProvenance.SeriesCount`), which is not a date of the series: a file counted on October 20 says
    /// nothing of a volume published on the 21st. An export whose file names no count or no day claims no whole
    /// series.
    ///
    /// The count is the file's own. About the Series' corpus line wrote one population's count into a sentence about
    /// another until L118 took Copy-1's finding 2 (the owner's answer 261, `SeriesAnalyticsExport`).
    ///
    /// - Parameters:
    ///   - counted: The count and the day of the file the export's figures came from, or `nil` when it has none.
    ///   - locale: The locale the count and the day are written in, the reader's own by default.
    public static func corpusStatement(counted: AnalyticsProvenance.SeriesCount?,
                                       locale: Locale = .autoupdatingCurrent) -> String {
        guard let counted else {
            return String(localized: "archival.export.caveat.corpus.undated",
                          defaultValue: "Corpus: these figures come from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device.")
        }
        return String(format: String(
            localized: "archival.export.caveat.corpus.counted %@ %@",
            defaultValue: "Corpus: these figures cover the whole published FRUS series, %1$@, as counted on %2$@. They come from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device."),
            CountCopy.volumes(counted.volumes, locale: locale), counted.dayText(locale: locale))
    }

    /// The corpus line above, where the host's volumes are (#2197): on a server, which holds every volume it serves,
    /// as the web edition's does, the figures do not come from the volumes this server has indexed.
    ///
    /// - Parameters:
    ///   - counted: The count and the day of the file the export's figures came from, or `nil` when it has none.
    ///   - place: Where the host's volumes are. `.device` gives ``corpusStatement(counted:locale:)``.
    ///   - locale: The locale the count and the day are written in, the reader's own by default.
    public static func corpusStatement(counted: AnalyticsProvenance.SeriesCount?, place: LibraryPlace,
                                       locale: Locale = .autoupdatingCurrent) -> String {
        guard place == .server else { return corpusStatement(counted: counted, locale: locale) }
        guard let counted else {
            return String(localized: "archival.export.caveat.corpus.undated.server",
                          defaultValue: "Corpus: these figures come from data files that ship with FRUS Explorer, not from the volumes this server has indexed.")
        }
        return String(format: String(
            localized: "archival.export.caveat.corpus.counted.server %@ %@",
            defaultValue: "Corpus: these figures cover the whole published FRUS series, %1$@, as counted on %2$@. They come from data files that ship with FRUS Explorer, not from the volumes this server has indexed."),
            CountCopy.volumes(counted.volumes, locale: locale), counted.dayText(locale: locale))
    }

    /// The caveat every archival export carries: what the figures are parsed from, and what they
    /// are not.
    public static var baseCaveat: String {
        String(localized: "archival.export.caveat.base",
               defaultValue: "Method: these figures come from the source note on each published FRUS document. That note is the citation naming where the editors found the archival original. They record where the editors drew documents from, not what the archives themselves hold. Collections are grouped across volumes by name. When two spellings of one name fail to merge, a single body of records appears twice under nearby names.")
    }

    /// What the class lens's one grain is, and what it costs.
    ///
    /// The corpus cites two filing systems through one grammar, and until #826 the ranking mixed
    /// them: a decimal row was a whole class, a subject-numeric row one country's slice of one.
    /// Folding to category+number is owner decision **D-3**'s grain and the one the co-citation
    /// network already used — but it hides the designator a reader writes on a pull slip, so the
    /// export says the fold happened and the app offers the leaves.
    public static var grainCaveat: String {
        String(localized: "archival.export.caveat.grain.v2",
               defaultValue: "Grain: the chart groups central files one level deep. A decimal file number, such as 763.72, counts as itself. A subject-numeric file counts under its category and number, so POL 27 VIET S and POL 27 ARAB-ISR both count under POL 27. A file with no number counts under its category alone, so POL US-USSR counts under POL. FRUS Explorer lists the files in each group, with their counts, under the chart. A volume that cites two files in one group counts once for that group.")
    }

    /// The Collections ranking's statement.
    ///
    /// - Parameters:
    ///   - band: The era band on screen.
    ///   - lens: Named collections or central-file classes.
    ///   - weight: Documents or volumes.
    ///   - hiddenUmbrella: What the umbrella filter withheld in this band, when it withheld
    ///     anything. Stated as a number, because a ranking missing its largest member without
    ///     saying so is the defect this whole caveat block exists to prevent.
    ///   - umbrellaFlattensScale: Whether the withheld record's bar would flatten the others
    ///     (`ArchivalRanking.hiddenUmbrellaFlattensScale`), which the figure then gives as the reason (row L176).
    ///   - unitsReached: Units the ranking ranks: every unit with a value above zero under the
    ///     weight, before the row cap, less a withheld umbrella (`ArchivalRanking.unitsReached`).
    ///   - bandVolumeCount: Volumes covering the era, within the scope when there is one.
    ///   - glossesWritten: Whether the table writes what a class means beside its number: the full list's does, and the chart's
    ///     since row L209 (see `rankingSources`).
    ///   - counted: The count and the day of the file the ranking read under its lens and weight
    ///     (`ArchivalRanking.seriesCount`), which the corpus line names (row L118, answer 260).
    ///   - locale: The locale the counts are grouped in, the reader's own by default (row Copy-1).
    public static func ranking(band: ArchivalEraBand, lens: ArchivalUnitLens, weight: ArchivalWeight,
                               hiddenUmbrella: Int?, unitsReached: Int, bandVolumeCount: Int,
                               noteCount: Int = 0,
                               shownValue: Int = 0, rowCapApplied: Bool = true,
                               scopeLabel: String? = nil, glossesWritten: Bool = false,
                               counted: AnalyticsProvenance.SeriesCount? = nil,
                               umbrellaFlattensScale: Bool = false,
                               locale: Locale = .autoupdatingCurrent) -> AnalyticsProvenance {
        ranking(band: band, lens: lens, weight: weight, hiddenUmbrella: hiddenUmbrella, unitsReached: unitsReached,
                bandVolumeCount: bandVolumeCount, noteCount: noteCount, shownValue: shownValue,
                rowCapApplied: rowCapApplied, scopeLabel: scopeLabel, glossesWritten: glossesWritten, counted: counted,
                umbrellaFlattensScale: umbrellaFlattensScale, place: .device, locale: locale)
    }

    /// The ranking's statement where the host's volumes are (#2197): on a server, as the web edition's are, its corpus
    /// line says that its figures do not come from the volumes this server has indexed, and a scope's sentence that
    /// its volumes count whether or not they are on this server. The rest of the statement is the device's.
    /// `.device` gives the device's statement, as the form without a place does.
    public static func ranking(band: ArchivalEraBand, lens: ArchivalUnitLens, weight: ArchivalWeight,
                               hiddenUmbrella: Int?, unitsReached: Int, bandVolumeCount: Int,
                               noteCount: Int = 0,
                               shownValue: Int = 0, rowCapApplied: Bool = true,
                               scopeLabel: String? = nil, glossesWritten: Bool = false,
                               counted: AnalyticsProvenance.SeriesCount? = nil,
                               umbrellaFlattensScale: Bool = false,
                               place: LibraryPlace,
                               locale: Locale = .autoupdatingCurrent) -> AnalyticsProvenance {
        var caveats = [weight.measuresPrintedMaterial ? baseCaveat : pointerBaseCaveat,
                       countedCaveat(lens: lens, weight: weight)]
        // Made from source notes, so a ranking of unprinted pointers, which isn't, leaves it out (row L176).
        if weight.measuresPrintedMaterial { caveats.append(coverageCaveat) }
        if let hiddenUmbrella {
            caveats.append(withheldCaveat(hiddenUmbrella, weight: weight, locale: locale))
        }
        // The rows this table has: the ranking's first twelve, or every one of them.
        let listed = rowCapApplied ? min(unitsReached, ArchivalCollectionsData.rowCap) : unitsReached
        caveats.append(scopeCaveat(band: band, lens: lens, weight: weight, unitsReached: unitsReached, listed: listed,
                                   bandVolumeCount: bandVolumeCount, locale: locale))
        if lens == .centralFileClasses {
            caveats.append(grainCaveat)
        }
        if let scopeLabel {
            let scoped = switch place {
            case .device: String(localized: "archival.export.caveat.scope.volumes %@",
                                 defaultValue: "Scope: only the volumes in “%@” are counted, and all of them are, whether or not they are on this device.")
            case .server: String(localized: "archival.export.caveat.scope.volumes.server %@",
                                 defaultValue: "Scope: only the volumes in “%@” are counted, and all of them are, whether or not they are on this server.")
            }
            caveats.append(String(format: scoped, scopeLabel))
        }
        // Only under the documents weight: a "rows account for N of M" sentence over a volume
        // count and a note total is the units error `ArchivalRanking.shownShare(weight:)`
        // refuses on screen, and a CSV outlives the screen that produced it.
        if noteCount > 0, weight == .documents {
            caveats.append(sourceNotesCaveat(lens: lens, noteCount: noteCount, shownValue: shownValue,
                                             bandVolumeCount: bandVolumeCount, leavesOutUmbrella: hiddenUmbrella != nil,
                                             leavesOutUnits: listed < unitsReached, locale: locale))
        }
        return AnalyticsProvenance(
            figureTitle: String(format: String(localized: "archival.export.title.ranking %@ %@",
                                               defaultValue: "%1$@ by era — %2$@"),
                                lens.title, band.title),
            axisLabel: lens == .namedCollections
                ? collectionAxis
                : String(localized: "archival.export.axis.class", defaultValue: "Central-file class"),
            // The scope, when there is one: a CSV headed only with an era would be read as the
            // whole series' era, which is a different and much larger population.
            scopeLabel: scopeLabel.map {
                String(format: String(localized: "archival.export.scope %@ %@",
                                      defaultValue: "%1$@ — %2$@"), $0, band.title)
            } ?? band.title,
            // Unread: the corpus statement replaces the caveat that printed it (row L118).
            indexedVolumeCount: 0,
            yearRange: band.startYear...band.endYear,
            // Nothing here reads a document's date: the era comes from the VOLUME's coverage
            // span, and the counts are of source notes.
            appliesDocumentDating: false,
            valueMode: nil,
            countingUnit: weight.title,
            corpusStatement: corpusStatement(counted: counted, place: place, locale: locale),
            extraCaveats: caveats,
            sources: rankingSources(lens: lens, weight: weight, glossesWritten: glossesWritten),
            // Row Copy-5 (D1): the short plate the ranking's figure prints in place of the method, which the CSV keeps.
            plate: rankingPlate(band: band, lens: lens, weight: weight, hiddenUmbrella: hiddenUmbrella,
                                umbrellaFlattensScale: umbrellaFlattensScale,
                                bandVolumeCount: bandVolumeCount, scopeLabel: scopeLabel, counted: counted,
                                locale: locale))
    }

    /// What each row of a table of collections is, as its file's *Grouped by* line names it (row L176, the owner's answer
    /// 834): the ranking's, the network's, one collection's flows' and Your Library's.
    public static var collectionAxis: String {
        String(localized: "archival.export.axis.collection", defaultValue: "Collection")
    }

    /// What each row of a table between central files is, where one file is chosen (row L188).
    public static var centralFileAxis: String {
        String(localized: "archival.export.axis.centralFile", defaultValue: "Central file")
    }

    /// What each row of the whole series' table between central files is (row L188).
    public static var centralFilePairAxis: String {
        String(localized: "archival.export.axis.centralFilePair", defaultValue: "Pair of central files")
    }

    /// What each row of the whole series' table between collections and central files is (row L208).
    public static var collectionAndFilePairAxis: String {
        String(localized: "archival.export.axis.collectionFilePair", defaultValue: "Pair of a collection and a central file")
    }

    /// What a saved ranking counts, in one line for the count it holds (row L176, the owner's answer 834). One line of 82
    /// words explained all three.
    ///
    /// A class is only ever named in a source note, where a collection may be named in a volume's front matter too, so the
    /// Volumes line isn't the same for both.
    static func countedCaveat(lens: ArchivalUnitLens, weight: ArchivalWeight) -> String {
        switch (lens, weight) {
        case (.namedCollections, .documents):
            String(localized: "archival.export.caveat.counted.documents.collections",
                   defaultValue: "What is counted: the documents whose own source note names the collection.")
        case (.centralFileClasses, .documents):
            String(localized: "archival.export.caveat.counted.documents.classes",
                   defaultValue: "What is counted: the documents whose own source note names the class.")
        case (.namedCollections, .volumes):
            String(localized: "archival.export.caveat.counted.volumes.collections",
                   defaultValue: "What is counted: the volumes whose front matter or source notes name the collection. A collection can have volumes and no documents.")
        case (.centralFileClasses, .volumes):
            String(localized: "archival.export.caveat.counted.volumes.classes",
                   defaultValue: "What is counted: the volumes whose source notes name the class.")
        case (.namedCollections, .unprintedPointers):
            String(localized: "archival.export.caveat.counted.pointers.collections",
                   defaultValue: "What is counted: citations, in the editors’ footnotes, to material in the collection that FRUS did not print. One footnote can make several.")
        case (.centralFileClasses, .unprintedPointers):
            String(localized: "archival.export.caveat.counted.pointers.classes",
                   defaultValue: "What is counted: citations, in the editors’ footnotes, to material in the class that FRUS did not print. One footnote can make several.")
        }
    }

    /// What a saved ranking leaves out while *Central Files* is hidden, with its count in the weight's own words.
    private static func withheldCaveat(_ hidden: Int, weight: ArchivalWeight, locale: Locale) -> String {
        if weight == .volumes {
            return CountCopy.phrase(
                hidden,
                one: String(localized: "archival.export.caveat.withheld.volumes.one",
                            defaultValue: "Withheld: the Central Files cited without years, which %@ of these volumes names. Central Files cited with their years, such as Central Files 1964–66, are ranked like any other collection."),
                many: String(localized: "archival.export.caveat.withheld.volumes.many",
                             defaultValue: "Withheld: the Central Files cited without years, which %@ of these volumes name. Central Files cited with their years, such as Central Files 1964–66, are ranked like any other collection."),
                locale: locale)
        }
        let format = hidden == 1
            ? String(localized: "archival.export.caveat.withheld.counted.one %@",
                     defaultValue: "Withheld: the Central Files cited without years, which %@ in these volumes names. Central Files cited with their years, such as Central Files 1964–66, are ranked like any other collection.")
            : String(localized: "archival.export.caveat.withheld.counted.many %@",
                     defaultValue: "Withheld: the Central Files cited without years, which %@ in these volumes name. Central Files cited with their years, such as Central Files 1964–66, are ranked like any other collection.")
        return String(format: format, weight.countPhrase(hidden, locale: locale))
    }

    /// Which volumes a saved ranking covers, what they reach, and how many of those the table has: "Scope: the 122 volumes
    /// whose middle year falls in 1948–1960. Their source notes name 698 collections, and this table has the 12 with the
    /// most documents."
    ///
    /// It read "122 volumes in this era, and 698 collections ranked in all under the current weight" (row L176, the owner's
    /// answer 834).
    private static func scopeCaveat(band: ArchivalEraBand, lens: ArchivalUnitLens, weight: ArchivalWeight, unitsReached: Int,
                                    listed: Int, bandVolumeCount: Int, locale: Locale) -> String {
        let single = bandVolumeCount == 1
        let volumes = String(format: String(localized: "archival.export.caveat.scope.v3 %@ %@",
                                            defaultValue: "Scope: the %1$@ whose middle year falls in %2$@."),
                             CountCopy.volumes(bandVolumeCount, locale: locale), band.inSentence)
        let units = ArchivalCounts.units(unitsReached, lens: lens, locale: locale)
        let reach = switch (weight, single) {
        case (.documents, true):
            String(localized: "archival.export.caveat.scope.notes.one %@", defaultValue: "Its source notes name %@")
        case (.documents, false):
            String(localized: "archival.export.caveat.scope.notes.many %@", defaultValue: "Their source notes name %@")
        // A class is only ever named in a source note (``countedCaveat(lens:weight:)``).
        case (.volumes, true) where lens == .centralFileClasses:
            String(localized: "archival.export.caveat.scope.notes.one %@", defaultValue: "Its source notes name %@")
        case (.volumes, false) where lens == .centralFileClasses:
            String(localized: "archival.export.caveat.scope.notes.many %@", defaultValue: "Their source notes name %@")
        case (.volumes, true):
            String(localized: "archival.export.caveat.scope.matter.one %@",
                   defaultValue: "Its front matter and source notes name %@")
        case (.volumes, false):
            String(localized: "archival.export.caveat.scope.matter.many %@",
                   defaultValue: "Their front matter and source notes name %@")
        case (.unprintedPointers, true):
            String(localized: "archival.export.caveat.scope.footnotes.one %@",
                   defaultValue: "Its footnotes cite unprinted material in %@")
        case (.unprintedPointers, false):
            String(localized: "archival.export.caveat.scope.footnotes.many %@",
                   defaultValue: "Their footnotes cite unprinted material in %@")
        }
        let has: String
        if listed >= unitsReached {
            has = unitsReached == 1
                ? String(localized: "archival.export.caveat.scope.has.it", defaultValue: "this table has it")
                : String(localized: "archival.export.caveat.scope.has.all", defaultValue: "this table has them all")
        } else {
            let first = switch weight {
            case .documents:
                String(localized: "archival.export.caveat.scope.has.documents %@", defaultValue: "this table has the %@ with the most documents")
            case .volumes:
                String(localized: "archival.export.caveat.scope.has.volumes %@", defaultValue: "this table has the %@ that the most volumes name")
            case .unprintedPointers:
                String(localized: "archival.export.caveat.scope.has.pointers %@", defaultValue: "this table has the %@ cited most")
            }
            has = String(format: first, listed.formatted(.number.locale(locale)))
        }
        return String(format: String(localized: "archival.export.caveat.scope.v3.joined %@ %@ %@", defaultValue: "%1$@ %2$@, and %3$@."),
                      volumes, String(format: reach, units), has)
    }

    /// How many of the era's source notes a saved ranking's rows account for, and what the rest name (row L176, the
    /// owner's answer 834). "The rest" left out the Central Files, which the line before says are withheld.
    private static func sourceNotesCaveat(lens: ArchivalUnitLens, noteCount: Int, shownValue: Int, bandVolumeCount: Int,
                                          leavesOutUmbrella: Bool, leavesOutUnits: Bool, locale: Locale) -> String {
        let account = String(format: bandVolumeCount == 1
                                ? String(localized: "archival.export.caveat.notes.account.one %@ %@",
                                         defaultValue: "Of the %1$@ in this volume, this table’s rows account for %2$@.")
                                : String(localized: "archival.export.caveat.notes.account.many %@ %@",
                                         defaultValue: "Of the %1$@ in these volumes, this table’s rows account for %2$@."),
                             ArchivalCounts.sourceNotes(noteCount, locale: locale), shownValue.formatted(.number.locale(locale)))
        guard shownValue < noteCount else { return account }
        var rest: [String] = []
        if leavesOutUmbrella {
            rest.append(String(localized: "archival.export.caveat.notes.rest.umbrella",
                               defaultValue: "the Central Files left out above"))
        }
        let further = switch lens {
        case .namedCollections: String(localized: "archival.export.caveat.notes.rest.collection.further",
                                       defaultValue: "a collection further down the ranking")
        case .centralFileClasses: String(localized: "archival.export.caveat.notes.rest.class.further",
                                         defaultValue: "a central-file class further down the ranking")
        }
        if leavesOutUnits { rest.append(further) }
        rest.append(lens == .namedCollections
            ? String(localized: "archival.export.caveat.notes.rest.class", defaultValue: "a central-file class")
            : String(localized: "archival.export.caveat.notes.rest.collection", defaultValue: "a collection"))
        rest.append(String(localized: "archival.export.caveat.notes.rest.nothing",
                           defaultValue: "nothing FRUS Explorer recognizes"))
        let names = String(format: String(localized: "archival.export.caveat.notes.rest %@", defaultValue: "The rest name %@."),
                           rest.formatted(.list(type: .or).locale(locale)))
        return "\(account) \(names)"
    }

    /// The short plate under the era ranking's figure (row Copy-5; D1, written to the guide).
    ///
    /// The first paragraph says which volumes the figure covers, by the middle year each covers, with the day FRUS
    /// Explorer counted the series when a data file gave one (decision 566); what a bar's length counts under the
    /// weight; under the named collections, what its color shows (a class's bars are one color); and, when the Central
    /// Files cited without years are withheld, their count, and the reason where it holds. The second says what the counts show, and how FRUS
    /// Explorer groups a unit: a collection by its name, a subject-numeric file by its category and number. A scope adds
    /// which volumes it counts. The era is named once in the facts line (``AnalyticsProvenance/Plate/yearsInScope``).
    /// The ranking's place among the units, how many it ranks and the source notes' denominator stay in the CSV.
    static func rankingPlate(band: ArchivalEraBand, lens: ArchivalUnitLens, weight: ArchivalWeight,
                             hiddenUmbrella: Int?, umbrellaFlattensScale: Bool, bandVolumeCount: Int, scopeLabel: String?,
                             counted: AnalyticsProvenance.SeriesCount?, locale: Locale) -> AnalyticsProvenance.Plate {
        let era = band.inSentence
        let volumes = CountCopy.volumes(bandVolumeCount, locale: locale)
        let covers = counted.map {
            String(format: String(localized: "archival.plate.ranking.covers.series %@ %@ %@ %@",
                                  defaultValue: "The figure covers the %1$@ whose middle year falls in %2$@, of the %3$@ FRUS Explorer counted in the series on %4$@."),
                   volumes, era, CountCopy.volumes($0.volumes, locale: locale), $0.dayText(locale: locale))
        } ?? String(format: String(localized: "archival.plate.ranking.covers %@ %@",
                                   defaultValue: "The figure covers the %1$@ whose middle year falls in %2$@."),
                    volumes, era)
        // Joins the length sentences below, after "its".
        let unit = lens == .namedCollections
            ? String(localized: "archival.plate.unit.collection", defaultValue: "collection")
            : String(localized: "archival.plate.unit.class", defaultValue: "central-file class")
        var reading = [covers]
        switch weight {
        case .documents:
            reading.append(String(format: String(localized: "archival.plate.ranking.length.documents %@",
                                                 defaultValue: "A bar’s length is the number of documents whose source note names its %@."),
                                  unit))
        case .volumes:
            reading.append(String(format: String(localized: "archival.plate.ranking.length.volumes %@",
                                                 defaultValue: "A bar’s length is the number of these volumes that name its %@."),
                                  unit))
        case .unprintedPointers:
            reading.append(String(format: String(localized: "archival.plate.ranking.length.pointers %@",
                                                 defaultValue: "A bar’s length is the number of times these volumes’ footnotes cite material in its %@ that the volumes do not print."),
                                  unit))
        }
        if lens == .namedCollections {
            reading.append(String(localized: "archival.plate.ranking.color",
                                  defaultValue: "A bar’s color marks its collection’s custodian, as the legend shows."))
        }
        if let hiddenUmbrella {
            reading.append(ArchivalCounts.umbrellaLeftOut(hiddenUmbrella, weight: weight, flattensScale: umbrellaFlattensScale,
                                                          locale: locale))
        }
        let making = [
            weight == .unprintedPointers
                ? String(localized: "archival.plate.ranking.shows.pointers",
                         defaultValue: "These counts show how the editors annotated the volumes, not what an archive holds.")
                : String(localized: "archival.plate.ranking.shows",
                         defaultValue: "These counts show where the editors drew documents from, not what an archive holds."),
            lens == .namedCollections
                ? String(localized: "archival.plate.ranking.grouping",
                         defaultValue: "FRUS Explorer matches collections by name, so two spellings can make two bars.")
                : String(localized: "archival.plate.ranking.grain",
                         defaultValue: "FRUS Explorer counts a subject-numeric file under its category and number, so POL 27 VIET S counts as POL 27."),
        ]
        let scope = scopeLabel.map {
            // A name that ends in a period takes no second one (the owner's answer 738).
            [SemanticMapPlateScope.insideQuotes(String(format: String(
                localized: "archival.plate.ranking.scope %@",
                defaultValue: "This figure only counts the volumes in “%@”."), $0))]
        } ?? []
        return AnalyticsProvenance.Plate(
            paragraphs: [reading.joined(separator: " "), making.joined(separator: " ")], scope: scope,
            coloring: lens == .namedCollections
                ? String(localized: "archival.plate.coloring.custodian", defaultValue: "Colored by custodian")
                : nil,
            yearsInScope: true)
    }

    /// What a ranking's figures drew on (PV-1): the volumes alone, and the State Department's schedule where the
    /// ranking reads it.
    ///
    /// The usage counts behind Documents and Volumes are authority clusters read by identity, all FRUS-derived
    /// (`BundledArtifactProvenance`'s §1a case), and so is the pointers index's named-collections axis. Two things
    /// join the schedule: the pointers index's CLASS axis, which admits a decimal key only when it composes under the
    /// schedule (`external-citation-index.json` is `.stateDeptSchedule`, as Source Explorer badges a class citation),
    /// and what a class means, which the chart and both tables write beside its number (`decimal-class-labels.json`,
    /// `subject-numeric-labels.json`).
    public static func rankingSources(lens: ArchivalUnitLens, weight: ArchivalWeight,
                                      glossesWritten: Bool) -> Set<ProvenanceSource> {
        lens == .centralFileClasses && (weight == .unprintedPointers || glossesWritten)
            ? [.frusText, .stateDeptSchedule]
            : [.frusText]
    }

    /// One collection's Cited Over Time statement (#832b).
    ///
    /// This is the surface that inherited the removed corpus-wide lifecycle card's question — when
    /// did a body of records enter the published series, and how long did the editors keep
    /// returning to it — and it answers it per collection, which is the grain the question actually
    /// has. Two things therefore have to be said that the lifecycle caveat never had to say: from
    /// 1955 the buckets are **FRUS's own subseries**, not decades (a decade axis splits the
    /// 66-volume `1969-76` subseries in half), while before 1941 they are decades and 1941–1954 is
    /// grouped as 1941–1947, 1948–1950 and 1951–1954 (`CollectionRelations.coverageEras`); and a
    /// bar counts **volumes**, not documents, so a volume that cites the collection once and a
    /// volume built on it stand equally tall.
    ///
    /// The sentence states no number of eras (#1478): the table beside it has one row per era, and
    /// a chart is drawn only across two or more (`CollectionRelations.citedOverTime`).
    ///
    /// Its bars count the authority's volume lists, so the corpus line names the authority's count and day (row L118,
    /// answer 260). The Scope line that said "the whole published series, not this device's library" no longer says
    /// it, with no day, a line after the corpus line said it with one.
    ///
    /// - Parameters:
    ///   - collectionName: The collection whose record this chart sits on.
    ///   - counted: The authority's count and day (`CollectionAuthorityIndex.seriesCount(countedWith:)`).
    ///   - locale: The locale the count and the day are written in, the reader's own by default.
    public static func collectionTimeline(collectionName: String, counted: AnalyticsProvenance.SeriesCount? = nil,
                                          locale: Locale = .autoupdatingCurrent) -> AnalyticsProvenance {
        collectionTimeline(collectionName: collectionName, counted: counted, place: .device, locale: locale)
    }

    /// A collection's timeline's statement where the host's volumes are (#2197): on a server, as the web edition's are, its corpus line says that
    /// its figures do not come from the volumes this server has indexed. The rest of the statement is the device's.
    /// `.device` gives the device's statement, as the form without a place does.
    public static func collectionTimeline(collectionName: String, counted: AnalyticsProvenance.SeriesCount? = nil,
                                          place: LibraryPlace,
                                          locale: Locale = .autoupdatingCurrent) -> AnalyticsProvenance {
        AnalyticsProvenance(
            figureTitle: String(format: String(
                localized: "archival.export.title.timeline %@",
                defaultValue: "%@ — cited over time"), collectionName),
            axisLabel: String(localized: "archival.export.axis.timeline",
                              defaultValue: "Era"),
            scopeLabel: collectionName,
            // Unread: the corpus statement replaces the caveat that printed it (row L118).
            indexedVolumeCount: 0,
            yearRange: nil,
            appliesDocumentDating: false,
            valueMode: nil,
            countingUnit: String(localized: "archival.weight.volumes", defaultValue: "Volumes"),
            corpusStatement: corpusStatement(counted: counted, place: place, locale: locale),
            extraCaveats: [
                baseCaveat,
                String(
                    localized: "archival.export.caveat.timeline.v3",
                    defaultValue: "What each row counts: the volumes of one era whose front matter or source notes name this collection. Each volume is in one era, by the years in its title. It counts volumes, not documents, so a volume citing it once counts the same as a volume built on it. Every era from the first that cites it to the last has a row, so an empty one means that no volume of that era cites it. From 1955 on, the eras are FRUS’s own subseries. Earlier years are grouped: by decade before 1941, then 1941–1947, 1948–1950, and 1951–1954."),
            ])
    }

    /// A Your Library card's statement.
    ///
    /// The one archival export counted from this device's index, so the one that keeps the device's corpus
    /// caveat: it says the counts cover the whole series as checked online, with the reader's day of the check, once
    /// the device has indexed every published volume the live listing named, and every volume this version offers
    /// when the app has not checked (row L118, the owner's answers 237 and 263).
    ///
    /// The Scope sentence counts the volumes FRUS Explorer offers, never "the volumes in the series": a volume
    /// published after this version is in the series and not in its catalog (answer 263).
    ///
    /// - Parameters:
    ///   - title: The card's own title.
    ///   - axisLabel: What the figure is ranked or divided by.
    ///   - profile: The library being described, for its two denominators.
    ///   - indexedVolumes: The volumes indexed on this device, set against the series as the host last checked it.
    ///     Its `catalogedCount` is the volumes FRUS Explorer offers, which the Scope sentence names. Where its `place`
    ///     is a server, as the web edition's is (#2197), the scope and its sentences say what this server has indexed.
    ///   - listsCollections: Whether the table lists the library's collections, which then says of how many (#2400).
    ///   - locale: The locale the Scope sentence's counts are grouped in, the reader's own unless a host passes one.
    public static func library(title: String, axisLabel: String, profile: ArchivalLibraryProfile,
                               indexedVolumes: AnalyticsProvenance.IndexedVolumes, listsCollections: Bool = false,
                               locale: Locale = .autoupdatingCurrent) -> AnalyticsProvenance {
        // #2197: where the volumes are indexed. On a server, as the web edition's are, the scope is that server's
        // volumes, and its sentences say what this server has indexed; the corpus caveat reads the host's place.
        let onServer = indexedVolumes.place == .server
        return AnalyticsProvenance(
            figureTitle: title,
            axisLabel: axisLabel,
            scopeLabel: onServer
                ? String(localized: "archival.export.scope.library.server",
                         defaultValue: "This server’s indexed volumes")
                : String(localized: "archival.export.scope.library",
                         defaultValue: "Your indexed volumes"),
            indexedVolumeCount: indexedVolumes.count,
            seriesCoverage: indexedVolumes.coverage,
            yearRange: nil,
            appliesDocumentDating: false,
            valueMode: nil,
            countingUnit: String(localized: "archival.export.unit.notes",
                                 defaultValue: "Source notes"),
            // The table of collections has the first twelve, and says of how many, as the page does (#2400).
            extraCaveats: (listsCollections && !profile.collections.isEmpty
                ? [ArchivalCounts.libraryCollectionsListed(profile, place: indexedVolumes.place, locale: locale)] : [])
            + [
                baseCaveat,
                onServer
                    ? CountCopy.phrase(
                        profile.volumeCount,
                        one: String(localized: "archival.export.caveat.library.offered.one.server %@ %@ %@",
                                    defaultValue: "Scope: counted from what this server has indexed. That is %2$@ in the %1$@ indexed volume that carries any, out of the %3$@ FRUS Explorer offers."),
                        many: String(localized: "archival.export.caveat.library.offered.many.server %@ %@ %@",
                                     defaultValue: "Scope: counted from what this server has indexed. That is %2$@ across the %1$@ indexed volumes that carry them, out of the %3$@ FRUS Explorer offers."),
                        then: [ArchivalCounts.sourceNotes(profile.noteCount, locale: locale),
                               CountCopy.volumes(indexedVolumes.catalogedCount, locale: locale)],
                        locale: locale)
                    : CountCopy.phrase(
                        profile.volumeCount,
                        one: String(localized: "archival.export.caveat.library.offered.one %@ %@ %@",
                                    defaultValue: "Scope: counted from what you have indexed on this device. That is %2$@ in the %1$@ indexed volume that carries any, out of the %3$@ FRUS Explorer offers."),
                        many: String(localized: "archival.export.caveat.library.offered.many %@ %@ %@",
                                     defaultValue: "Scope: counted from what you have indexed on this device. That is %2$@ across the %1$@ indexed volumes that carry them, out of the %3$@ FRUS Explorer offers."),
                        then: [ArchivalCounts.sourceNotes(profile.noteCount, locale: locale),
                               CountCopy.volumes(indexedVolumes.catalogedCount, locale: locale)],
                        locale: locale),
            ]
            // Row Copy-5 (L118's second finding): a device that has indexed every volume FRUS Explorer offers has a
            // corpus line that says its counts cover the whole series, so these two sentences are said only where they
            // are true. Until Copy-5 they ended the Scope sentence on every device.
            + (indexedVolumes.coverage == nil
                ? [onServer
                    ? String(localized: "archival.export.caveat.library.partial.server",
                             defaultValue: "These figures change as this server indexes more volumes. Do not compare them with the figures for the whole series.")
                    : String(localized: "archival.export.caveat.library.partial",
                             defaultValue: "These figures change as you index more volumes. Do not compare them with the figures for the whole series.")]
                : [])
            + [
                String(localized: "archival.export.caveat.notes",
                       defaultValue: "Unit: a source note is not a document. Only documents whose editors recorded where the original was found are counted, so this total is smaller than the indexed document count."),
            ])
    }

    /// The Network mode's statement.
    ///
    /// - Parameters:
    ///   - counted: The authority's count and day (`CollectionAuthorityIndex.seriesCount(countedWith:)`), row L118,
    ///     answer 260. The table writes both measures, the volumes two collections share in the authority's lists and
    ///     their shared documents from the usage index's, and the authority has a count only when it was
    ///     counted on the usage index's day, so the one count covers both columns.
    ///   - locale: The locale the count and the day are written in, the reader's own by default.
    public static func network(_ graph: ArchivalNetworkGraph, counted: AnalyticsProvenance.SeriesCount? = nil,
                               locale: Locale = .autoupdatingCurrent) -> AnalyticsProvenance {
        network(graph, counted: counted, place: .device, locale: locale)
    }

    /// The network's statement where the host's volumes are (#2197): on a server, as the web edition's are, its corpus line says that
    /// its figures do not come from the volumes this server has indexed. The rest of the statement is the device's.
    /// `.device` gives the device's statement, as the form without a place does.
    public static func network(_ graph: ArchivalNetworkGraph, counted: AnalyticsProvenance.SeriesCount? = nil,
                               place: LibraryPlace, locale: Locale = .autoupdatingCurrent) -> AnalyticsProvenance {
        AnalyticsProvenance(
            figureTitle: networkTitle(graph),
            axisLabel: collectionAxis,
            scopeLabel: nil,
            // Unread: the corpus statement replaces the caveat that printed it (row L118).
            indexedVolumeCount: 0,
            yearRange: nil,
            appliesDocumentDating: false,
            valueMode: nil,
            countingUnit: graph.measure.title,
            corpusStatement: corpusStatement(counted: counted, place: place, locale: locale),
            extraCaveats: [
                baseCaveat,
                String(localized: "archival.export.caveat.network.link",
                       defaultValue: "What a link means: the same volumes cite both collections. It does not mean that the same documents do, since FRUS Explorer counts each document under one collection. Shared documents takes, for each volume that cites both, the smaller of the two collections’ document counts, and adds these up. A blank cell means that the count is not known, because FRUS Explorer matched no document to one of the two, or could not read its counts."),
                networkScopeCaveat(graph, locale: locale),
            ])
    }

    /// The network's table by name, over the file and in its statement alike. It names the focus by its label, which gives
    /// its repository when a partner has the same name (#1437).
    public static func networkTitle(_ graph: ArchivalNetworkGraph) -> String {
        String(format: String(localized: "archival.export.title.network.v2 %@",
                              defaultValue: "Collections cited in the same volumes as %@"), graph.focusLabel)
    }

    /// What a saved network lists: the partners the graph drew, how strong a link they needed, and how many collections
    /// share volumes with the one at its center (row L176, the owner's answer 834).
    ///
    /// The classes of the Central Files are partners when the graph draws them in place of the circle, and are none of the
    /// collections counted in all, so a table with a class in it counts the two apart.
    ///
    /// - Parameters:
    ///   - graph: The graph, whose partners are the table's rows.
    ///   - locale: The locale the numbers are written in.
    /// - Returns: The line.
    private static func networkScopeCaveat(_ graph: ArchivalNetworkGraph, locale: Locale) -> String {
        func number(_ count: Int) -> String { count.formatted(.number.locale(locale)) }
        let share = graph.minimumRelativeStrength.formatted(.percent.precision(.fractionLength(0)).locale(locale))
        let drawn = graph.nodes.count
        let nameAtTheEnd = ArchivalNetworkBuilder.sentenceName(graph.focusLabel, endsSentence: true)
        guard graph.isCapped else {
            let lists = CountCopy.phrase(
                drawn,
                one: String(localized: "archival.export.caveat.network.scope.all.one",
                            defaultValue: "Scope: this table lists the %1$@ partner that the graph drew, which is all that had a link at least %2$@ as strong as the strongest."),
                many: String(localized: "archival.export.caveat.network.scope.all.many",
                             defaultValue: "Scope: this table lists the %1$@ partners that the graph drew, which are all that had a link at least %2$@ as strong as the strongest."),
                then: [share], locale: locale)
            let inAll = CountCopy.phrase(
                graph.partnersTotal,
                one: String(localized: "archival.export.caveat.network.inAll.one",
                            defaultValue: "In all, %1$@ collection shares two or more volumes with %2$@."),
                many: String(localized: "archival.export.caveat.network.inAll.many",
                             defaultValue: "In all, %1$@ collections share two or more volumes with %2$@."),
                then: [nameAtTheEnd], locale: locale)
            return "\(lists) \(inAll)"
        }
        guard graph.classNodeCount == 0 else {
            return CountCopy.phrase(
                graph.partnersTotal,
                one: String(localized: "archival.export.caveat.network.scope.classes.one",
                            defaultValue: "Scope: this table lists the %2$@ partners that the graph drew, six at most for each custodian and six at most of the Central Files’ classes. In all, %3$@ partners had a link at least %4$@ as strong as the strongest, and %1$@ collection shares two or more volumes with %5$@."),
                many: String(localized: "archival.export.caveat.network.scope.classes.many",
                             defaultValue: "Scope: this table lists the %2$@ partners that the graph drew, six at most for each custodian and six at most of the Central Files’ classes. In all, %3$@ partners had a link at least %4$@ as strong as the strongest, and %1$@ collections share two or more volumes with %5$@."),
                then: [number(drawn), number(graph.nodesAboveThreshold), share, nameAtTheEnd], locale: locale)
        }
        return String(format: String(
            localized: "archival.export.caveat.network.scope.some %@ %@ %@ %@ %@",
            defaultValue: "Scope: this table lists the %1$@ partners that the graph drew, six at most for each custodian. Of the %2$@ collections that share two or more volumes with %3$@, %4$@ had a link at least %5$@ as strong as the strongest."),
            number(drawn), number(graph.partnersTotal), ArchivalNetworkBuilder.sentenceName(graph.focusLabel),
            number(graph.nodesAboveThreshold), share)
    }

    /// The Flows mode's statement — the one that owes the footnote sentence.
    ///
    /// The corpus line names the count and the day of the layer's own file (`ArchivalFlowsData.seriesCount`), and the
    /// lines below it count "the volumes counted", where three said "the series" with no day (row L118, answer 260).
    ///
    /// - Parameter locale: The locale the counts, the shares and the day are written in, the reader's own by default
    ///   (row Copy-1).
    public static func flows(title: String, axisLabel: String, data: ArchivalFlowsData,
                             locale: Locale = .autoupdatingCurrent) -> AnalyticsProvenance {
        flows(title: title, axisLabel: axisLabel, data: data, place: .device, locale: locale)
    }

    /// The flows' statement where the host's volumes are (#2197): on a server, as the web edition's are, its corpus line says that
    /// its figures do not come from the volumes this server has indexed. The rest of the statement is the device's.
    /// `.device` gives the device's statement, as the form without a place does.
    public static func flows(title: String, axisLabel: String, data: ArchivalFlowsData, place: LibraryPlace,
                             locale: Locale = .autoupdatingCurrent) -> AnalyticsProvenance {
        // #784: the two layers are different bodies of evidence and owe different disclosures.
        // An export that carried the printed layer's caveats over unprinted-material rows would
        // state a footnote share of 0.0% and a class exclusion that never applied — a methods
        // statement describing a measurement the table is not.
        var caveats: [String]
        if let facts = data.externalFacts {
            caveats = [
                String(format: String(
                    localized: "archival.export.caveat.flows.unprinted.claim %@ %@",
                    defaultValue: "Read this first: each row counts citations, in the editors’ footnotes, to archival material FRUS did not print. A row says the editors, working on material from one collection, told the reader that something unprinted is in another. It is not a relationship between the archives and not a count of documents held anywhere. FRUS Explorer found %1$@ citations, and matched %2$@ of them to a known collection."),
                    facts.referencesFound.formatted(.number.locale(locale)),
                    facts.referencesJoined.formatted(.number.locale(locale))),
                unprintedScopeCaveat(facts, volumesScanned: data.volumesScanned, locale: locale),
                String(format: String(
                    localized: "archival.export.caveat.flows.unprinted.ibid %@",
                    defaultValue: "Method: of these citations, %@ come from an “Ibid.” that refers back to an archive named earlier. FRUS Explorer follows that back as a reader would, so the result is a reading, not a quotation."),
                    facts.inheritedShare.formatted(.percent.precision(.fractionLength(1)).locale(locale))),
            ]
        } else if data.layer == .betweenCentralFiles {
            caveats = centralFileCaveats(data, locale: locale)
        } else if data.layer == .betweenCollectionsAndFiles {
            caveats = crossingCaveats(data, locale: locale)
        } else {
            caveats = [
                String(format: String(
                    localized: "archival.export.caveat.flows.footnotes %@",
                    defaultValue: "Read this first: of these references, %@ are footnotes. A row describes how the editors annotated. While annotating material from one collection, they pointed the reader to material from another. It is not a relationship between the archives themselves."),
                    data.footnoteShare.formatted(.percent.precision(.fractionLength(1)).locale(locale))),
            ]
            // Of the volumes the table draws from, and not of all that have a cross-reference (the owner's answer 798).
            if let volumes = data.volumesBetweenCollections {
                caveats.insert(CountCopy.phrase(
                    volumes,
                    one: String(localized: "archival.export.caveat.flows.coverage.v3.one",
                                defaultValue: "Coverage: of the %2$@ counted, %1$@ has a reference from one collection to another. Most volumes that cover the years before 1945 have none, because their source notes name no collection. The figures carry no document dates: the stored data is a pair of archival units and a count. You cannot narrow this view to a period."),
                    many: String(localized: "archival.export.caveat.flows.coverage.v3.many",
                                 defaultValue: "Coverage: of the %2$@ counted, %1$@ have a reference from one collection to another. Most volumes that cover the years before 1945 have none, because their source notes name no collection. The figures carry no document dates: the stored data is a pair of archival units and a count. You cannot narrow this view to a period."),
                    then: [CountCopy.volumes(data.volumesScanned, locale: locale)], locale: locale), at: 1)
            }
        }
        // A table between central files has said so already, in its own words.
        if data.sameUnitReferences > 0, data.layer != .betweenCentralFiles {
            caveats.append(data.layer == .toUnprinted
                ? CountCopy.phrase(
                    data.sameUnitReferences,
                    one: String(localized: "archival.export.caveat.flows.sameUnit.unprinted.one",
                                defaultValue: "Excluded: %@ citation to unprinted material in this collection itself. This table counts only citations from one collection to another."),
                    many: String(localized: "archival.export.caveat.flows.sameUnit.unprinted.many",
                                 defaultValue: "Excluded: %@ citations to unprinted material in this collection itself. This table counts only citations from one collection to another."),
                    locale: locale)
                : CountCopy.phrase(
                    data.sameUnitReferences,
                    one: String(localized: "archival.export.caveat.flows.sameUnit.one",
                                defaultValue: "Excluded: %@ reference from one document in this collection to another. This table counts only references between collections."),
                    many: String(localized: "archival.export.caveat.flows.sameUnit.many",
                                 defaultValue: "Excluded: %@ references from one document in this collection to another. This table counts only references between collections."),
                    locale: locale))
        }
        return AnalyticsProvenance(
            figureTitle: title,
            axisLabel: axisLabel,
            scopeLabel: data.focusTitle,
            // Unread: the corpus statement replaces the caveat that printed it (row L118).
            indexedVolumeCount: 0,
            yearRange: nil,
            appliesDocumentDating: false,
            valueMode: nil,
            countingUnit: String(localized: "archival.export.unit.references",
                                 defaultValue: "References"),
            corpusStatement: corpusStatement(counted: data.seriesCount, place: place, locale: locale),
            extraCaveats: caveats)
    }

    /// What a table between central files owes (row L188, the owner's answer 947): what a row says, the volumes it covers, the
    /// references left out because they stay inside one file, and where the files' names come from.
    private static func centralFileCaveats(_ data: ArchivalFlowsData, locale: Locale) -> [String] {
        var caveats = [String(format: String(
            localized: "archival.export.caveat.flows.files.footnotes %@",
            defaultValue: "Read this first: of all the references between printed documents, %@ are footnotes. A row describes how the editors annotated. While annotating a document from one central file, they pointed the reader to a document from another. It is not a relationship between the files themselves."),
            data.footnoteShare.formatted(.percent.precision(.fractionLength(1)).locale(locale)))]
        if let volumes = data.volumesBetweenFiles {
            caveats.append(CountCopy.phrase(
                volumes,
                one: String(localized: "archival.export.caveat.flows.files.coverage.one",
                            defaultValue: "Coverage: of the %2$@ counted, %1$@ has a reference from one of the State Department’s central files to another. A file is a number of the decimal file, such as 793.94, or a designation of the Subject-Numeric File that replaced it in 1963, such as POL 27 VIET S. The figures carry no document dates: the stored data is a pair of files and a count. You cannot narrow this view to a period."),
                many: String(localized: "archival.export.caveat.flows.files.coverage.many",
                             defaultValue: "Coverage: of the %2$@ counted, %1$@ have a reference from one of the State Department’s central files to another. A file is a number of the decimal file, such as 793.94, or a designation of the Subject-Numeric File that replaced it in 1963, such as POL 27 VIET S. The figures carry no document dates: the stored data is a pair of files and a count. You cannot narrow this view to a period."),
                then: [CountCopy.volumes(data.volumesScanned, locale: locale)], locale: locale))
        }
        if data.isFocused, data.sameUnitReferences > 0 {
            caveats.append(CountCopy.phrase(
                data.sameUnitReferences,
                one: String(localized: "archival.export.caveat.flows.files.sameFile.one",
                            defaultValue: "Excluded: %@ reference from one document in this file to another. This table counts only references between files."),
                many: String(localized: "archival.export.caveat.flows.files.sameFile.many",
                             defaultValue: "Excluded: %@ references from one document in this file to another. This table counts only references between files."),
                locale: locale))
        } else if !data.isFocused, let inside = data.classSameUnitReferences, inside > 0 {
            caveats.append(CountCopy.phrase(
                inside,
                one: String(localized: "archival.export.caveat.flows.files.inside.one",
                            defaultValue: "Excluded: %@ reference from one document to another in the same file. This table counts only references between files."),
                many: String(localized: "archival.export.caveat.flows.files.inside.many",
                             defaultValue: "Excluded: %@ references from one document to another in the same file. This table counts only references between files."),
                locale: locale))
        }
        caveats.append(fileNamesCaveat)
        return caveats
    }

    /// What a table between collections and central files owes (row L208, the owner's answer 1013): what a row says, the volumes it
    /// covers, which end a document counts under where its note gives both, and where the files' names come from.
    private static func crossingCaveats(_ data: ArchivalFlowsData, locale: Locale) -> [String] {
        var caveats = [String(format: String(
            localized: "archival.export.caveat.flows.crossing.footnotes %@",
            defaultValue: "Read this first: of all the references between printed documents, %@ are footnotes. A row describes how the editors annotated. While annotating a document from a collection, they pointed the reader to a document from a central file, or the other way around. It is not a relationship between the records themselves."),
            data.footnoteShare.formatted(.percent.precision(.fractionLength(1)).locale(locale)))]
        if let facts = data.crossingFacts {
            caveats.append(CountCopy.phrase(
                facts.volumes,
                one: String(localized: "archival.export.caveat.flows.crossing.coverage.one",
                            defaultValue: "Coverage: of the %2$@ counted, %1$@ has a reference between a collection and one of the State Department’s central files. A file is a number of the decimal file, such as 793.94, or a designation of the Subject-Numeric File that replaced it in 1963, such as POL 27 VIET S. The figures carry no document dates: the stored data is a collection, a file, and a count. You cannot narrow this view to a period."),
                many: String(localized: "archival.export.caveat.flows.crossing.coverage.many",
                             defaultValue: "Coverage: of the %2$@ counted, %1$@ have a reference between a collection and one of the State Department’s central files. A file is a number of the decimal file, such as 793.94, or a designation of the Subject-Numeric File that replaced it in 1963, such as POL 27 VIET S. The figures carry no document dates: the stored data is a collection, a file, and a count. You cannot narrow this view to a period."),
                then: [CountCopy.volumes(data.volumesScanned, locale: locale)], locale: locale))
        }
        caveats.append(String(
            localized: "archival.export.caveat.flows.crossing.counted",
            defaultValue: "Counted: a document counts under a central file where its source note gives the file’s number, and under its collection where the note gives no number. Many notes name the State Department’s Central Files and give a number too. The table of references between collections counts those documents under the Central Files."))
        caveats.append(fileNamesCaveat)
        return caveats
    }

    /// Where the names of the central files come from, on each table that has files in it.
    private static var fileNamesCaveat: String {
        String(localized: "archival.export.caveat.flows.files.names",
               defaultValue: "Names: FRUS Explorer reads what a file’s number means from the State Department’s filing manuals, for the years of the volumes that cite the file. The number 00 is The World, for a file that is not about one particular country. FRUS Explorer names the files of the two World Wars for the war. Where the manuals for those years differ, a number counts as two files, each with its own years and name. FRUS Explorer also names the files on countries’ political relations, trade, claims, and internal affairs, on extradition, and on the protection of citizens abroad. From 1950 on, it names those of conferences, organizations, embassies, official visits, and the Department itself, too. Most files with no name are from before 1950, on conferences, embassies, and the U.S. government’s own offices. For some, the manuals disagree or do not list the file.")
    }

    /// What a saved table of the unprinted layer covers: the two kinds of citation it draws, and the volumes with one that
    /// FRUS Explorer matched, with the years they cover (row L176, the owner's answer 834).
    ///
    /// Two lines said that central-file numbers were in it, and counted the volumes that cite only those: 438 of them, from
    /// 1900, where 287 from 1939 have a citation the table can hold.
    private static func unprintedScopeCaveat(_ facts: ArchivalFlowsData.ExternalFacts, volumesScanned: Int,
                                             locale: Locale) -> String {
        let scope = String(localized: "archival.export.caveat.flows.unprinted.scope.v3",
                           defaultValue: "Scope: citations to State Department lot files and to collections in the presidential libraries, two ways of filing that emerged after 1945. Citations to central-file numbers are not in this table.")
        let scanned = CountCopy.volumes(volumesScanned, locale: locale)
        let volumes = if let span = facts.eraSpan {
            CountCopy.phrase(
                facts.volumesMatched,
                one: String(localized: "archival.export.caveat.flows.unprinted.volumes.one",
                            defaultValue: "Of the %2$@ counted, %1$@ has a citation that FRUS Explorer matched, and it covers %3$@ to %4$@."),
                many: String(localized: "archival.export.caveat.flows.unprinted.volumes.many",
                             defaultValue: "Of the %2$@ counted, %1$@ have a citation that FRUS Explorer matched, and they cover %3$@ to %4$@."),
                then: [scanned, String(span.lowerBound), String(span.upperBound)], locale: locale)
        } else {
            CountCopy.phrase(
                facts.volumesMatched,
                one: String(localized: "archival.export.caveat.flows.unprinted.volumes.undated.one",
                            defaultValue: "Of the %2$@ counted, %1$@ has a citation that FRUS Explorer matched."),
                many: String(localized: "archival.export.caveat.flows.unprinted.volumes.undated.many",
                             defaultValue: "Of the %2$@ counted, %1$@ have a citation that FRUS Explorer matched."),
                then: [scanned], locale: locale)
        }
        return "\(scope) \(volumes)"
    }

    // MARK: - Shared caveats

    /// The methods statement a **pointers** export needs instead of `baseCaveat`.
    ///
    /// **A separate base, not an appended sentence**, following `flows(...)`'s precedent in this
    /// file. `baseCaveat` says the figures come from the source note on each published document and
    /// record where the editors drew documents from — a description of work a pointers export did
    /// not do. Leaving it in place and adding a correction underneath would put two contradictory
    /// methods statements in one file, and the first one is the one a reader trusts.
    public static var pointerBaseCaveat: String {
        String(localized: "archival.export.caveat.base.pointers",
               defaultValue: "These figures are parsed from the editorial footnotes of published FRUS documents, not from the source notes that record where those documents came from, and not from an archive’s catalog. They count references pointing at material the editors did not print. A reference is an annotation practice, so the figures describe how FRUS annotated its volumes rather than a relation between archives.")
    }

    /// The era asymmetry, which decides whether a reader should have switched lenses.
    ///
    /// Counted again on 2026-12-23 (row L176): through 1947, 138,092 of 150,020 source notes name a class and 6,062 a
    /// collection. After 1976 none of 12,697 names a class, and about half name a presidential library, by the kind of
    /// source each cites (`source-provenance-index.json`). It said that the libraries "carry" the record after 1976.
    static var coverageCaveat: String {
        String(localized: "archival.export.caveat.coverage",
               defaultValue: "Coverage is uneven by era. Through 1947, nine in ten source notes name a central-file class, and few name a collection. After 1976 almost none names a class, and about half name a presidential library. A short table usually means that the era’s source notes name the other kind.")
    }
}
