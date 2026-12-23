// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - SeriesAnalyticsExport

/// The methods statements the four About-the-Series dashboards stamp on their exports (#790).
///
/// ## Why these are four builders and not one
/// The D3 program (#474–#479) never covered these dashboards, and cloning the corpus-analytics
/// provenance onto them would have produced two false sentences on every file:
///
/// 1. **The dating rule.** `AnalyticsProvenance`'s default describes a TEI `<date>` with a
///    volume-start-year fallback and By Month / By Day axes. Three of these four dashboards never
///    read a document's date at all — Production charts the *volume's* print and coverage years
///    from its TEI header, Geography counts *volumes* per region, Provenance buckets by the
///    *volume's* coverage decade — and the fourth, Administration, reads
///    `frus:doc-dateTime-min/-max` off each document with **no** fallback and has no month or day
///    axis. Each states its own rule through ``AnalyticsProvenance/datingRule``.
/// 2. **The corpus.** The default says counts "cover only the N volume(s) indexed on this
///    device". These four read bundled aggregates and render with **no index at all** — that is
///    the point of them, since they appear mid-onboarding. Saying otherwise would understate the
///    coverage of every figure. Each supplies a ``AnalyticsProvenance/corpusStatement`` instead.
///
/// ## What the corpus line may claim (row L118, the owner's answers 260, 261 and 263)
/// The owner's rule (answer 260): "Because the scope of the series evolves as new volumes are published, claims to
/// represent "the whole series" are only valid when accompanied with a date." So each corpus line names the day its
/// claim was true:
/// - Production and geography count the volumes FRUS Explorer offers, from the catalog that ships with it
///   (``corpusStatement(catalog:locale:timeZone:)``). They claim the whole series only with the day FRUS Explorer read
///   the live listing of published volumes, and otherwise name the volumes this version offers: answer 263's rule
///   (`AnalyticsProvenance.SeriesCatalog`).
/// - Administration profiles and source provenance come from a bundled file each, and name its count and the day it was
///   counted (``corpusStatement(documentsCounted:locale:)``, ``corpusStatement(sourceNotesCounted:locale:)``). Source
///   provenance names the volumes its notes stand in, where it called the file's 523 "all 523 cataloged volumes of the
///   series" and a scope's 27 "all 27" (Copy-1's finding 2). It says its day once, in the corpus line: the *Artifact*
///   line that said it again is gone (answer 261).
///
/// Each says its figures "come from" the series rather than "cover" it, because a scoped export goes on to say every
/// figure "is recomputed from that subset's volumes alone" (``scopeCaveat(_:)``).
///
/// Version history:
///   1.0 — Session 2026-08-09: #790
///   1.1 — 2026-11-11 (FRUS Explorer Light, S24a): moved into FRUSCoreKit, public
///   1.2 — 2026-11-26 (FRUS Explorer Light's #1973): `provenance` takes the locale its hidden categories
///          are listed in, the reader's own by default, so the app's caveat is unchanged
///   1.3 — 2026-12-06 (row L118, the owner's answers 261 and 263): each corpus line names the day its whole-series
///          claim was true, production's and geography's from the catalog and the live listing (`catalog:`), and
///          administration profiles' and source provenance's from their own file's count and day (`counted:`), where
///          `corpusStatement(volumeCount:)` said every export covered "all N cataloged volumes of the series"; source
///          provenance's *Artifact* line is gone, so it says its day once
///   1.4 — 2026-12-08 (row Copy-5; D1, written to the guide): each builder takes the chart its export draws
///          (``Figure``), and the statement carries that figure's short plate (``plate(for:corpus:scopeLabel:hiddenCategories:includesEditorialNotes:cutYears:few:locale:)``),
///          which the figure prints in place of the method block, which the CSV keeps
///   1.5 — 2026-12-19 (#2197): each corpus line, and each builder, takes where the host's volumes are (`place:`): on a
///          server, as the web edition's are, the line says that the figures do not depend on which volumes this
///          server has indexed
///   1.6 — 2026-12-21 (row L169, the owner's answer 738): a figure's scope line gives a name that ends in a period no
///          second one
///   1.7 — 2026-12-23 (row L176, the owner's answer 839): administration profiles' statement says "documents dated to a
///          span", most of them editorial notes, where it said "editorial notes"; and what counting them costs, that a
///          document can count twice, only where they are counted (`adminAttributionCaveat(countsSpans:)`, which takes
///          `adminOverlapCaveat`'s place). And the two charts of shares by decade say how few volumes their last decade
///          has, until it has five (`lastDecade:`, the owner's answer 865), and that they count whole decades where the years
///          chosen cut one (`decadesAreCut:`, answer 866)
public enum SeriesAnalyticsExport {

    // MARK: - The corpus line (row L118)

    /// Production and geography's corpus line: what the volumes this version of FRUS Explorer offers cover of the
    /// series, as FRUS Explorer last checked it (row L118, the owner's answer 263).
    ///
    /// - The live listing read, and every published volume it named offered: the whole series as checked online, with
    ///   the reader's calendar day of the check.
    /// - Not read: the volumes this version offers, and that FRUS Explorer could not check online for newer ones.
    /// - Read, and it named a published volume this version does not offer: only the volumes offered, not the entire
    ///   series as checked online that day.
    ///
    /// It names the volumes these figures count, not a data file (the owner's answer 261: "Word it for what they
    /// count"). An empty catalog, which the dashboards never export, reads as the second case with its count.
    ///
    /// - Parameters:
    ///   - catalog: The volumes the dashboard counts, which are the volumes this version offers, and the live listing
    ///     as FRUS Explorer last read it.
    ///   - locale: The locale the count and the day are written in, the reader's own by default.
    ///   - timeZone: The reader's time zone: the day named is the reader's calendar day of the check.
    public static func corpusStatement(catalog: AnalyticsProvenance.SeriesCatalog,
                                       locale: Locale = .autoupdatingCurrent,
                                       timeZone: TimeZone = .autoupdatingCurrent) -> String {
        let offered = catalog.offeredVolumeIds.count
        switch catalog.coverage(of: catalog.offeredVolumeIds) {
        case let .wholeSeries(volumes, checkedAt)?:
            return CountCopy.phrase(
                volumes,
                one: String(localized: "series.export.caveat.corpus.checked.one %@ %@",
                            defaultValue: "Corpus: these figures come from the whole FRUS series as checked online on %2$@, its %1$@ published volume. They do not depend on which volumes you have indexed on this device, and they are available before you download anything."),
                many: String(localized: "series.export.caveat.corpus.checked.many %@ %@",
                             defaultValue: "Corpus: these figures come from the whole FRUS series as checked online on %2$@, all %1$@ published volumes. They do not depend on which volumes you have indexed on this device, and they are available before you download anything."),
                then: [AnalyticsProvenance.dayText(of: checkedAt, locale: locale, timeZone: timeZone)],
                locale: locale)
        case .offeredByThisVersion?, nil:
            // The listing read and naming a volume this version does not offer; else not read.
            if let listing = catalog.listing {
                return String(format: String(
                    localized: "series.export.caveat.corpus.partial %@ %@",
                    defaultValue: "Corpus: these figures come from only the %1$@ this version of FRUS Explorer offers, not the entire FRUS series as checked online on %2$@. They do not depend on which volumes you have indexed on this device, and they are available before you download anything."),
                    CountCopy.volumes(offered, locale: locale),
                    AnalyticsProvenance.dayText(of: listing.readAt, locale: locale, timeZone: timeZone))
            }
            return CountCopy.phrase(
                offered,
                one: String(localized: "series.export.caveat.corpus.offered.one %@",
                            defaultValue: "Corpus: these figures come from the %@ volume this version of FRUS Explorer offers. FRUS Explorer could not check online for volumes published since this version. They do not depend on which volumes you have indexed on this device, and they are available before you download anything."),
                many: String(localized: "series.export.caveat.corpus.offered.many %@",
                             defaultValue: "Corpus: these figures come from all %@ volumes this version of FRUS Explorer offers. FRUS Explorer could not check online for volumes published since this version. They do not depend on which volumes you have indexed on this device, and they are available before you download anything."),
                locale: locale)
        }
    }

    /// Production and geography's corpus line where the host's volumes are (#2197). On a server, which holds every volume it serves, as the web
    /// edition's does, the line says that the figures do not depend on which volumes this server has indexed; and
    /// nothing is downloaded there, so it says nothing of downloading. `.device` gives the device's line, as the form
    /// without a place does.
    ///
    /// - Parameters:
    ///   - catalog: The volumes the dashboard counts, and the live listing as FRUS Explorer last read it.
    ///   - place: Where the host's volumes are.
    ///   - locale: The locale the count and the day are written in, the reader's own by default.
    ///   - timeZone: The reader's time zone: the day named is the reader's calendar day of the check.
    public static func corpusStatement(catalog: AnalyticsProvenance.SeriesCatalog, place: LibraryPlace,
                                       locale: Locale = .autoupdatingCurrent,
                                       timeZone: TimeZone = .autoupdatingCurrent) -> String {
        guard place == .server else { return corpusStatement(catalog: catalog, locale: locale, timeZone: timeZone) }
        let offered = catalog.offeredVolumeIds.count
        switch catalog.coverage(of: catalog.offeredVolumeIds) {
        case let .wholeSeries(volumes, checkedAt)?:
            return CountCopy.phrase(
                volumes,
                one: String(localized: "series.export.caveat.corpus.checked.one.server %@ %@",
                            defaultValue: "Corpus: these figures come from the whole FRUS series as checked online on %2$@, its %1$@ published volume. They do not depend on which volumes this server has indexed."),
                many: String(localized: "series.export.caveat.corpus.checked.many.server %@ %@",
                             defaultValue: "Corpus: these figures come from the whole FRUS series as checked online on %2$@, all %1$@ published volumes. They do not depend on which volumes this server has indexed."),
                then: [AnalyticsProvenance.dayText(of: checkedAt, locale: locale, timeZone: timeZone)],
                locale: locale)
        case .offeredByThisVersion?, nil:
            if let listing = catalog.listing {
                return String(format: String(
                    localized: "series.export.caveat.corpus.partial.server %@ %@",
                    defaultValue: "Corpus: these figures come from only the %1$@ this version of FRUS Explorer offers, not the entire FRUS series as checked online on %2$@. They do not depend on which volumes this server has indexed."),
                    CountCopy.volumes(offered, locale: locale),
                    AnalyticsProvenance.dayText(of: listing.readAt, locale: locale, timeZone: timeZone))
            }
            return CountCopy.phrase(
                offered,
                one: String(localized: "series.export.caveat.corpus.offered.one.server %@",
                            defaultValue: "Corpus: these figures come from the %@ volume this version of FRUS Explorer offers. FRUS Explorer could not check online for volumes published since this version. They do not depend on which volumes this server has indexed."),
                many: String(localized: "series.export.caveat.corpus.offered.many.server %@",
                             defaultValue: "Corpus: these figures come from all %@ volumes this version of FRUS Explorer offers. FRUS Explorer could not check online for volumes published since this version. They do not depend on which volumes this server has indexed."),
                locale: locale)
        }
    }

    /// Administration profiles' corpus line: the documents of the whole series as its bundled file counted them, how
    /// many volumes, and the day (row L118, the owner's answer 261).
    ///
    /// - Parameters:
    ///   - counted: The file's count and day (`AdministrationProfilesData.seriesCount`), or `nil` when it names none:
    ///     the line then claims no whole series (``undatedCorpusStatement``).
    ///   - locale: The locale the count and the day are written in, the reader's own by default.
    public static func corpusStatement(documentsCounted counted: AnalyticsProvenance.SeriesCount?,
                                       locale: Locale = .autoupdatingCurrent) -> String {
        guard let counted else { return undatedCorpusStatement }
        return String(format: String(
            localized: "series.export.caveat.corpus.documents %@ %@",
            defaultValue: "Corpus: these figures come from the documents of the whole published FRUS series, %1$@, as counted on %2$@. That count ships with FRUS Explorer, so the figures do not depend on which volumes you have indexed on this device, and they are available before you download anything."),
            CountCopy.volumes(counted.volumes, locale: locale), counted.dayText(locale: locale))
    }

    /// Administration profiles' corpus line where the host's volumes are (#2197). On a server, which holds every volume it serves, as the web
    /// edition's does, the line says that the figures do not depend on which volumes this server has indexed; and
    /// nothing is downloaded there, so it says nothing of downloading. `.device` gives the device's line, as the form
    /// without a place does.
    ///
    /// - Parameters:
    ///   - counted: The file's count and day, or `nil` when it names none.
    ///   - place: Where the host's volumes are.
    ///   - locale: The locale the count and the day are written in, the reader's own by default.
    public static func corpusStatement(documentsCounted counted: AnalyticsProvenance.SeriesCount?, place: LibraryPlace,
                                       locale: Locale = .autoupdatingCurrent) -> String {
        guard place == .server else { return corpusStatement(documentsCounted: counted, locale: locale) }
        guard let counted else { return undatedCorpusStatement(for: place) }
        return String(format: String(
            localized: "series.export.caveat.corpus.documents.server %@ %@",
            defaultValue: "Corpus: these figures come from the documents of the whole published FRUS series, %1$@, as counted on %2$@. That count ships with FRUS Explorer, so the figures do not depend on which volumes this server has indexed."),
            CountCopy.volumes(counted.volumes, locale: locale), counted.dayText(locale: locale))
    }

    /// Source provenance's corpus line: the source notes of the whole series as its bundled file counted them, the day,
    /// and how many volumes carry them (row L118, the owner's answer 261).
    ///
    /// The count is the file's own, the volumes whose documents carry source notes, not the series' volumes: the
    /// earliest are published correspondence and carry none. This line called them, then 523, "all 523 cataloged volumes of the
    /// series", and a scope's volumes with notes "all 27" (Copy-1's finding 2). Every number on the dashboard comes from
    /// that one file, so the day also tells two plates drawn from different generations apart, which the *Artifact*
    /// line said a second time until L118.
    ///
    /// - Parameters:
    ///   - counted: The file's count and day (`SourceProvenanceData.seriesCount`), or `nil` when it names none: the
    ///     line then claims no whole series (``undatedCorpusStatement``).
    ///   - locale: The locale the count and the day are written in, the reader's own by default.
    public static func corpusStatement(sourceNotesCounted counted: AnalyticsProvenance.SeriesCount?,
                                       locale: Locale = .autoupdatingCurrent) -> String {
        guard let counted else { return undatedCorpusStatement }
        return CountCopy.phrase(
            counted.volumes,
            one: String(localized: "series.export.caveat.corpus.sourceNotes.one %@ %@",
                        defaultValue: "Corpus: these figures come from the source notes of the whole published FRUS series, as counted on %2$@: %1$@ volume carries them. That count ships with FRUS Explorer, so the figures do not depend on which volumes you have indexed on this device, and they are available before you download anything."),
            many: String(localized: "series.export.caveat.corpus.sourceNotes.many %@ %@",
                         defaultValue: "Corpus: these figures come from the source notes of the whole published FRUS series, as counted on %2$@: %1$@ volumes carry them. That count ships with FRUS Explorer, so the figures do not depend on which volumes you have indexed on this device, and they are available before you download anything."),
            then: [counted.dayText(locale: locale)],
            locale: locale)
    }

    /// Source provenance's corpus line where the host's volumes are (#2197). On a server, which holds every volume it serves, as the web
    /// edition's does, the line says that the figures do not depend on which volumes this server has indexed; and
    /// nothing is downloaded there, so it says nothing of downloading. `.device` gives the device's line, as the form
    /// without a place does.
    ///
    /// - Parameters:
    ///   - counted: The file's count and day, or `nil` when it names none.
    ///   - place: Where the host's volumes are.
    ///   - locale: The locale the count and the day are written in, the reader's own by default.
    public static func corpusStatement(sourceNotesCounted counted: AnalyticsProvenance.SeriesCount?, place: LibraryPlace,
                                       locale: Locale = .autoupdatingCurrent) -> String {
        guard place == .server else { return corpusStatement(sourceNotesCounted: counted, locale: locale) }
        guard let counted else { return undatedCorpusStatement(for: place) }
        return CountCopy.phrase(
            counted.volumes,
            one: String(localized: "series.export.caveat.corpus.sourceNotes.one.server %@ %@",
                        defaultValue: "Corpus: these figures come from the source notes of the whole published FRUS series, as counted on %2$@: %1$@ volume carries them. That count ships with FRUS Explorer, so the figures do not depend on which volumes this server has indexed."),
            many: String(localized: "series.export.caveat.corpus.sourceNotes.many.server %@ %@",
                         defaultValue: "Corpus: these figures come from the source notes of the whole published FRUS series, as counted on %2$@: %1$@ volumes carry them. That count ships with FRUS Explorer, so the figures do not depend on which volumes this server has indexed."),
            then: [counted.dayText(locale: locale)],
            locale: locale)
    }

    /// The corpus line of an export whose file names no count or no day: it claims no whole series (row L118, the
    /// owner's answer 260). No file that ships reaches it.
    public static var undatedCorpusStatement: String {
        String(localized: "series.export.caveat.corpus.undated",
               defaultValue: "Corpus: these figures come from a data file that ships with FRUS Explorer, so they do not depend on which volumes you have indexed on this device, and they are available before you download anything.")
    }

    /// ``undatedCorpusStatement`` where the host's volumes are (#2197): on a server, as the web edition's are, the
    /// figures do not depend on which volumes this server has indexed.
    ///
    /// - Parameter place: Where the host's volumes are. `.device` gives ``undatedCorpusStatement``.
    /// - Returns: The line.
    public static func undatedCorpusStatement(for place: LibraryPlace) -> String {
        guard place == .server else { return undatedCorpusStatement }
        return String(localized: "series.export.caveat.corpus.undated.server",
                      defaultValue: "Corpus: these figures come from a data file that ships with FRUS Explorer, so they do not depend on which volumes this server has indexed.")
    }

    /// A scope narrowing, when one is active — the sentence that keeps a subset from reading as
    /// the whole series.
    public static func scopeCaveat(_ label: String?) -> String? {
        guard let label else { return nil }
        return String(format: String(
            localized: "series.export.caveat.scope %@",
            defaultValue: "Scoped to %@: every figure below is counted again from that subset’s volumes alone, so it cannot be compared with a whole-series export."),
            label)
    }

    // MARK: - Production & timeliness (SA-1b)

    /// Publication timeliness. Nothing here reads a document.
    ///
    /// - Parameters:
    ///   - catalog: The volumes the dashboard counts, which are the volumes this version offers, and the live listing
    ///     as FRUS Explorer last read it, for the corpus line (``corpusStatement(catalog:locale:timeZone:)``, row L118).
    ///   - locale: The locale the corpus line is written in, the reader's own unless a host passes one.
    ///   - timeZone: The reader's time zone, whose calendar day of the check the corpus line names.
    public static func production(figureTitle: String, axisLabel: String, scopeLabel: String?,
                           yearRange: ClosedRange<Int>, catalog: AnalyticsProvenance.SeriesCatalog,
                           extra: [String] = [], figure: Figure? = nil, locale: Locale = .autoupdatingCurrent,
                           timeZone: TimeZone = .autoupdatingCurrent) -> AnalyticsProvenance {
        production(figureTitle: figureTitle, axisLabel: axisLabel, scopeLabel: scopeLabel, yearRange: yearRange,
                   catalog: catalog, extra: extra, figure: figure, place: .device, locale: locale, timeZone: timeZone)
    }

    /// Publication timeliness's statement where the host's volumes are (#2197): on a server, as the web edition's are, its corpus line says that
    /// the figures do not depend on which volumes this server has indexed. The rest of the statement is the device's.
    /// `.device` gives the device's statement, as the form without a place does.
    public static func production(figureTitle: String, axisLabel: String, scopeLabel: String?,
                           yearRange: ClosedRange<Int>, catalog: AnalyticsProvenance.SeriesCatalog,
                           extra: [String] = [], figure: Figure? = nil, place: LibraryPlace,
                           locale: Locale = .autoupdatingCurrent,
                           timeZone: TimeZone = .autoupdatingCurrent) -> AnalyticsProvenance {
        AnalyticsProvenance(
            figureTitle: figureTitle,
            axisLabel: axisLabel,
            scopeLabel: scopeLabel,
            // Unread: the corpus statement replaces the caveat that printed it (row L118).
            indexedVolumeCount: 0,
            yearRange: yearRange,
            // The dating flag is `false` and a rule is supplied: this dashboard places VOLUMES on
            // a timeline, never documents, so the corpus-analytics sentence would be false — but
            // the year range does filter the rows, and `datingRule` keeps that line printing.
            appliesDocumentDating: false,
            valueMode: nil,
            countingUnit: String(localized: "series.export.unit.volumes", defaultValue: "Volumes"),
            datingRule: String(localized: "series.export.dating.production",
                               defaultValue: "Dating: a volume sits at its print year, from the publication details in its source file. Its lag is that print year minus the last year it covers, which is the last one in its title, or its last document’s year where that is earlier. A volume whose title gives no year takes the year in its subseries’ name."),
            corpusStatement: corpusStatement(catalog: catalog, place: place, locale: locale, timeZone: timeZone),
            extraCaveats: [scopeCaveat(scopeLabel)].compactMap { $0 } + extra,
            // Row Copy-5 (D1): the chart's figure prints its short plate in place of the method, which the CSV keeps.
            plate: figure.map { plate(for: $0, corpus: .catalog(catalog, timeZone), scopeLabel: scopeLabel,
                                      locale: locale) })
    }

    // MARK: - Geographic emphasis (SA-2)

    /// Regional emphasis, counted over volumes and their subject tags.
    ///
    /// - Parameters:
    ///   - catalog: The volumes the dashboard counts, which are the volumes this version offers, and the live listing
    ///     as FRUS Explorer last read it, for the corpus line (``corpusStatement(catalog:locale:timeZone:)``, row L118).
    ///   - locale: The locale the corpus line is written in, the reader's own unless a host passes one.
    ///   - lastDecade: For the chart by decade, the last one it draws: where that has few volumes, the plate and the CSV's
    ///     dating note say how many, as the page does (row L176, the owner's answer 865).
    ///   - decadesAreCut: Whether a decade the chart draws holds years outside `yearRange` (``SeriesDecades/holdYearsOutside``).
    ///     The statement then says that it counts whole decades (the owner's answer 866).
    ///   - timeZone: The reader's time zone, whose calendar day of the check the corpus line names.
    public static func geography(figureTitle: String, axisLabel: String, scopeLabel: String?,
                          yearRange: ClosedRange<Int>?, catalog: AnalyticsProvenance.SeriesCatalog,
                          extra: [String] = [], figure: Figure? = nil, lastDecade: LastDecade? = nil,
                          decadesAreCut: Bool = false, locale: Locale = .autoupdatingCurrent,
                          timeZone: TimeZone = .autoupdatingCurrent) -> AnalyticsProvenance {
        geography(figureTitle: figureTitle, axisLabel: axisLabel, scopeLabel: scopeLabel, yearRange: yearRange,
                  catalog: catalog, extra: extra, figure: figure, place: .device, lastDecade: lastDecade,
                  decadesAreCut: decadesAreCut, locale: locale, timeZone: timeZone)
    }

    /// Geographic emphasis's statement where the host's volumes are (#2197): on a server, as the web edition's are, its corpus line says that
    /// the figures do not depend on which volumes this server has indexed. The rest of the statement is the device's.
    /// `.device` gives the device's statement, as the form without a place does.
    public static func geography(figureTitle: String, axisLabel: String, scopeLabel: String?,
                          yearRange: ClosedRange<Int>?, catalog: AnalyticsProvenance.SeriesCatalog,
                          extra: [String] = [], figure: Figure? = nil, place: LibraryPlace, lastDecade: LastDecade? = nil,
                          decadesAreCut: Bool = false, locale: Locale = .autoupdatingCurrent,
                          timeZone: TimeZone = .autoupdatingCurrent) -> AnalyticsProvenance {
        let few = lastDecade?.note(isScoped: scopeLabel != nil, locale: locale)
        let cut = decadesAreCut ? yearRange : nil
        var statement = AnalyticsProvenance(
            figureTitle: figureTitle,
            axisLabel: axisLabel,
            scopeLabel: scopeLabel,
            // Unread: the corpus statement replaces the caveat that printed it (row L118).
            indexedVolumeCount: 0,
            yearRange: yearRange,
            appliesDocumentDating: false,
            valueMode: nil,
            countingUnit: String(localized: "series.export.unit.volumes", defaultValue: "Volumes"),
            datingRule: dating(String(localized: "series.export.dating.geography",
                                      defaultValue: "Dating: each volume counts in the decade of the middle year it covers. Its years are those in its title, narrowed to its documents’ own years where the two overlap. A volume whose title gives no year takes the year in its subseries’ name. Its regions come from the volume’s own subject tags. So these figures count volumes concerned with a region, not documents about it."), few),
            corpusStatement: corpusStatement(catalog: catalog, place: place, locale: locale, timeZone: timeZone),
            extraCaveats: [scopeCaveat(scopeLabel)].compactMap { $0 } + extra,
            // PV-1: the regions come from the volume tag taxonomy, which folds into the OH subjects.
            sources: [.frusText, .ohSubjects],
            // Row Copy-5 (D1): the chart's figure prints its short plate in place of the method, which the CSV keeps.
            plate: figure.map { plate(for: $0, corpus: .catalog(catalog, timeZone), scopeLabel: scopeLabel, cutYears: cut, few: few,
                                      locale: locale) })
        statement.wholeDecades = cut.map(WholeDecades.covering)
        return statement
    }

    /// A dating note, and after it what the chart's last decade rests on where that is few volumes: the note is what says
    /// how a volume finds its decade (``LastDecade``).
    private static func dating(_ note: String, _ few: String?) -> String {
        [note, few].compactMap { $0 }.joined(separator: " ")
    }

    // MARK: - Archival sourcing over time (SA-3b)

    /// Where the editors drew documents from, by coverage decade.
    ///
    /// - Parameter counted: The bundled artifact's own count and day (`SourceProvenanceData.seriesCount`), which the
    ///   corpus line names, once (row L118, the owner's answer 261). Every number here comes from that one aggregate, so
    ///   two plates drawn from different generations name different days. `nil` names none, and the line claims no
    ///   whole series: an absent stamp is better than a fabricated one.
    /// - Parameter hiddenCategories: Categories the reader filtered out. Their absence **re-bases
    ///   every share**, so an export that did not say so would present a re-based share as a
    ///   share of the whole.
    /// - Parameter lastDecade: For the chart by decade, the last one it draws: where that has few volumes, the plate and the
    ///   CSV's dating note say how many, as the page does (row L176, the owner's answer 865).
    /// - Parameter decadesAreCut: Whether a decade the chart draws holds years outside `yearRange`
    ///   (``SeriesDecades/holdYearsOutside``). The statement then says that it counts whole decades (the owner's answer 866).
    /// - Parameter locale: The locale the hidden categories are listed in: "A, B, and C" in the
    ///   United States, "A, B und C" in Germany, and the corpus line's count and day are written in. The reader's own by
    ///   default, which the list was joined in before, so the app's caveat is unchanged; a host pins its readers' (#1973).
    public static func provenance(figureTitle: String, axisLabel: String, scopeLabel: String?,
                           yearRange: ClosedRange<Int>?, counted: AnalyticsProvenance.SeriesCount?, noteCount: Int,
                           hiddenCategories: [String],
                           extra: [String] = [], figure: Figure? = nil, lastDecade: LastDecade? = nil,
                           decadesAreCut: Bool = false,
                           locale: Locale = .autoupdatingCurrent) -> AnalyticsProvenance {
        provenance(figureTitle: figureTitle, axisLabel: axisLabel, scopeLabel: scopeLabel, yearRange: yearRange,
                   counted: counted, noteCount: noteCount, hiddenCategories: hiddenCategories, extra: extra,
                   figure: figure, place: .device, lastDecade: lastDecade, decadesAreCut: decadesAreCut, locale: locale)
    }

    /// Archival sourcing's statement where the host's volumes are (#2197): on a server, as the web edition's are, its corpus line says that
    /// the figures do not depend on which volumes this server has indexed. The rest of the statement is the device's.
    /// `.device` gives the device's statement, as the form without a place does.
    public static func provenance(figureTitle: String, axisLabel: String, scopeLabel: String?,
                           yearRange: ClosedRange<Int>?, counted: AnalyticsProvenance.SeriesCount?, noteCount: Int,
                           hiddenCategories: [String],
                           extra: [String] = [], figure: Figure? = nil, place: LibraryPlace, lastDecade: LastDecade? = nil,
                           decadesAreCut: Bool = false,
                           locale: Locale = .autoupdatingCurrent) -> AnalyticsProvenance {
        let few = lastDecade?.note(isScoped: scopeLabel != nil, locale: locale)
        var caveats = [scopeCaveat(scopeLabel)].compactMap { $0 }
        if !hiddenCategories.isEmpty {
            caveats.append(String(format: String(
                localized: "series.export.caveat.hiddenCategories %@",
                defaultValue: "Re-based: %@ are hidden, and every share in this table is a share of the categories shown rather than of all source notes. A decade with nothing in any shown category is zero here, not absent."),
                hiddenCategories.sorted().formatted(.list(type: .and).locale(locale))))
        }
        caveats.append(String(format: String(
            localized: "series.export.caveat.provenanceNotes %@",
            defaultValue: "Unit: %@ that FRUS Explorer read. A source note is the citation naming where a document’s archival original was found. “Other Sources” marks a note FRUS Explorer could not sort, not a missing one."),
            ArchivalCounts.sourceNotes(noteCount, locale: locale)))
        let cut = decadesAreCut ? yearRange : nil
        var statement = AnalyticsProvenance(
            figureTitle: figureTitle,
            axisLabel: axisLabel,
            scopeLabel: scopeLabel,
            // Unread: the corpus statement replaces the caveat that printed it (row L118).
            indexedVolumeCount: 0,
            yearRange: yearRange,
            appliesDocumentDating: false,
            valueMode: nil,
            countingUnit: String(localized: "series.export.unit.notes",
                                 defaultValue: "Source notes"),
            datingRule: dating(String(localized: "series.export.dating.provenance",
                                      defaultValue: "Dating: each source note counts in the decade of the middle year its volume covers. A volume’s years are those in its title, narrowed to its documents’ own years where the two overlap. The trend starts in 1900. The volumes for 1906 and earlier print no source notes."), few),
            corpusStatement: corpusStatement(sourceNotesCounted: counted, place: place, locale: locale),
            extraCaveats: caveats + extra,
            // Row Copy-5 (D1): the chart's figure prints its short plate in place of the method, which the CSV keeps.
            plate: figure.map { plate(for: $0, corpus: .sourceNotes(counted), scopeLabel: scopeLabel,
                                      hiddenCategories: hiddenCategories, cutYears: cut, few: few, locale: locale) })
        statement.wholeDecades = cut.map(WholeDecades.covering)
        return statement
    }

    // MARK: - Administration profiles (SA-2b)

    /// What the year control actually does: it filters which presidents appear, and never
    /// re-counts a document.
    ///
    /// Named rather than inlined so the test that requires it can match the sentence the builder
    /// really appends. A test quoting a fragment of it instead passes for the wrong reason the
    /// first time the wording changes.
    public static var adminYearsCaveat: String {
        String(localized: "series.export.caveat.adminYears",
               defaultValue: "Year range: this selects which administrations appear, by whether the president’s term overlaps the range. It does not re-count documents. An administration shown here carries its full count even when only part of its term falls inside the range.")
    }

    /// How a document is given to an administration. With documents dated to a span counted, what that costs: such a document
    /// counts in every term its dates meet, so the counts are not exclusive and sum past the series. With them left out, as
    /// the page opens, each document has one day and counts once, and a saved table said the first all the same (row L176, the
    /// owner's answer 839).
    ///
    /// And where a document dated on the day the presidency changed counts (row L168, the owner's answer 743), which is once:
    /// the profiles count it by the list and the rule of `PresidentialHandovers`.
    ///
    /// - Parameter countsSpans: Whether documents dated to a span are counted.
    /// - Returns: The paragraph.
    public static func adminAttributionCaveat(countsSpans: Bool) -> String {
        [countsSpans
            ? String(localized: "series.export.caveat.adminOverlap",
                     defaultValue: "Attribution: a document counts toward every administration its date range overlaps. The counts therefore overlap each other and add up to more than the whole series.")
            : String(localized: "series.export.caveat.adminOnce",
                     defaultValue: "Attribution: each document counts once, for the administration in office on its date."),
         String(localized: "series.export.caveat.adminHandover",
                defaultValue: "A document dated on the day the presidency changed counts once, for the president in office when it was written. If the document does not show when that was, it counts for the president who held office for most of that working day."),
         String(localized: "series.export.caveat.adminCoverage",
                defaultValue: "These counts measure whose foreign policy the documents cover, not when the volumes were published."),
        ].joined(separator: " ")
    }

    /// Whether documents dated to a span of days are in the counts, and what most of them are. The page said "editorial notes",
    /// where a quarter of these aren't (row L176, the owner's answer 839).
    ///
    /// - Parameter counted: Whether they are counted.
    /// - Returns: The paragraph.
    static func adminSpansCaveat(counted: Bool) -> String {
        counted
            ? String(localized: "series.export.caveat.adminSpans.included",
                     defaultValue: "Documents dated to a span: included. Most of them are editorial notes.")
            : String(localized: "series.export.caveat.adminSpans.excluded",
                     defaultValue: "Documents dated to a span: excluded. Most of them are editorial notes. A volume whose only tie to an administration is such a document is left out too.")
    }

    /// Coverage by presidential administration — the one dashboard that *does* read document
    /// dates, and the one whose year control does not mean what it looks like.
    ///
    /// - Parameter includesEditorialNotes: Whether range-dated documents, most of them editorial notes, are counted. Both
    ///   charts respond to it since #791 — the documents chart in its counts, the
    ///   volumes-per-year chart in which volumes are held to cover an administration — so one
    ///   sentence is true of both. Until #791 it was not, and this builder carried a second
    ///   parameter to say so.
    /// - Parameter counted: The bundled artifact's own count and day (`AdministrationProfilesData.seriesCount`), which
    ///   the corpus line names (row L118, the owner's answer 261), or `nil`, and the line claims no whole series.
    /// - Parameter locale: The locale the corpus line's count and day are written in, the reader's own by default.
    public static func administration(figureTitle: String, axisLabel: String, scopeLabel: String?,
                               yearRange: ClosedRange<Int>, counted: AnalyticsProvenance.SeriesCount?,
                               includesEditorialNotes: Bool,
                               extra: [String] = [], figure: Figure? = nil,
                               locale: Locale = .autoupdatingCurrent) -> AnalyticsProvenance {
        administration(figureTitle: figureTitle, axisLabel: axisLabel, scopeLabel: scopeLabel, yearRange: yearRange,
                       counted: counted, includesEditorialNotes: includesEditorialNotes, extra: extra,
                       figure: figure, place: .device, locale: locale)
    }

    /// Administration profiles' statement where the host's volumes are (#2197): on a server, as the web edition's are, its corpus line says that
    /// the figures do not depend on which volumes this server has indexed. The rest of the statement is the device's.
    /// `.device` gives the device's statement, as the form without a place does.
    public static func administration(figureTitle: String, axisLabel: String, scopeLabel: String?,
                               yearRange: ClosedRange<Int>, counted: AnalyticsProvenance.SeriesCount?,
                               includesEditorialNotes: Bool,
                               extra: [String] = [], figure: Figure? = nil, place: LibraryPlace,
                               locale: Locale = .autoupdatingCurrent) -> AnalyticsProvenance {
        var caveats = [scopeCaveat(scopeLabel)].compactMap { $0 }
        caveats.append(adminYearsCaveat)
        caveats.append(adminAttributionCaveat(countsSpans: includesEditorialNotes))
        caveats.append(adminSpansCaveat(counted: includesEditorialNotes))
        return AnalyticsProvenance(
            figureTitle: figureTitle,
            axisLabel: axisLabel,
            scopeLabel: scopeLabel,
            // Unread: the corpus statement replaces the caveat that printed it (row L118).
            indexedVolumeCount: 0,
            yearRange: yearRange,
            // Substantively true — every cell was produced by reading a document's own date — but
            // the default sentence is still wrong for this surface, so a rule is supplied too.
            appliesDocumentDating: true,
            valueMode: nil,
            countingUnit: String(localized: "series.export.unit.documents",
                                 defaultValue: "Documents"),
            datingRule: String(localized: "series.export.dating.administration.v2",
                               defaultValue: "Dating: each document is placed by the date range its editors gave it. The volumes record those dates at five hours behind UTC, so where the document’s own dateline names the same moment, its day is taken from the dateline; otherwise the day at five hours behind UTC stands. There is no fallback to the volume’s start year. An undated document is attributed to no administration and drops out."),
            corpusStatement: corpusStatement(documentsCounted: counted, place: place, locale: locale),
            extraCaveats: caveats + extra,
            // Row Copy-5 (D1): the chart's figure prints its short plate in place of the method, which the CSV keeps.
            plate: figure.map { plate(for: $0, corpus: .documents(counted), scopeLabel: scopeLabel,
                                      includesEditorialNotes: includesEditorialNotes, locale: locale) })
    }

    // MARK: - A figure's short plate (row Copy-5)

    /// The chart an export draws, for its short plate (row Copy-5; D1, written to the guide). A dashboard passes its
    /// chart's; the statement serves the chart's CSV as well, which prints the method and no plate.
    public enum Figure: Sendable, Equatable {
        /// Production and timeliness: Publication lag over time, a point for each volume.
        case lag
        /// Production and timeliness: Volumes published per year, a bar for each print year.
        case perYear
        /// Production and timeliness: Cumulative volumes published, a line over the print years.
        case cumulative
        /// Geography: Regional emphasis over time, colored bands over the coverage decades.
        case regionTrend
        /// Geography: Overall regional emphasis, a bar for each region.
        case regionTotals
        /// Geography: Most-covered countries, a bar for each place.
        case topCountries
        /// Source provenance: Archival provenance over time, colored bands over the coverage decades.
        case provenanceTrend
        /// Source provenance: Overall provenance composition, a bar for each kind of archival collection.
        case composition
        /// Source provenance: The documentary base by decade, a bar for each coverage decade.
        case density
        /// Administrations: Documents per administration, a bar for each.
        case adminDocuments
        /// Administrations: Volumes per Year in Office, a bar for each.
        case adminPerYear
    }

    /// What a plate's first sentence says the figure covers, as its dashboard's corpus line says it.
    enum PlateCorpus {
        /// Production's and geography's: the volumes this version offers, against the live listing.
        case catalog(AnalyticsProvenance.SeriesCatalog, TimeZone)
        /// Source provenance's: the volumes the data file counted that carry source notes, and its day.
        case sourceNotes(AnalyticsProvenance.SeriesCount?)
        /// Administrations': the volumes the data file counted, and its day.
        case documents(AnalyticsProvenance.SeriesCount?)
    }

    /// A plate's first sentence: what the figure covers, with the day for a claim to the whole series (decision 566),
    /// in the three cases the corpus line has.
    static func plateCovers(_ corpus: PlateCorpus, figure: Figure, locale: Locale) -> String {
        switch corpus {
        case let .catalog(catalog, timeZone):
            let offered = CountCopy.volumes(catalog.offeredVolumeIds.count, locale: locale)
            switch catalog.coverage(of: catalog.offeredVolumeIds) {
            case let .wholeSeries(volumes, checkedAt)?:
                return String(format: String(localized: "series.plate.covers.checked %@ %@",
                                             defaultValue: "The figure covers the %1$@ published when FRUS Explorer checked online on %2$@."),
                              CountCopy.volumes(volumes, locale: locale),
                              AnalyticsProvenance.dayText(of: checkedAt, locale: locale, timeZone: timeZone))
            case .offeredByThisVersion?, nil:
                if let listing = catalog.listing {
                    return String(format: String(localized: "series.plate.covers.partial %@ %@",
                                                 defaultValue: "The figure covers only the %1$@ this version of FRUS Explorer offers, not every volume published when it checked online on %2$@."),
                                  offered, AnalyticsProvenance.dayText(of: listing.readAt, locale: locale, timeZone: timeZone))
                }
                return String(format: String(localized: "series.plate.covers.offered %@",
                                             defaultValue: "The figure covers the %@ this version of FRUS Explorer offers, since it could not check online for newer ones."),
                              offered)
            }
        case let .sourceNotes(counted?):
            return CountCopy.phrase(
                counted.volumes,
                one: String(localized: "series.plate.covers.sourceNotes.one %@ %@",
                            defaultValue: "The figure covers the source notes in the %1$@ volume that carries them, as FRUS Explorer counted the series on %2$@."),
                many: String(localized: "series.plate.covers.sourceNotes.many %@ %@",
                             defaultValue: "The figure covers the source notes in the %1$@ volumes that carry them, as FRUS Explorer counted the series on %2$@."),
                then: [counted.dayText(locale: locale)], locale: locale)
        case let .documents(counted?):
            let volumes = CountCopy.volumes(counted.volumes, locale: locale)
            return figure == .adminPerYear
                ? String(format: String(localized: "series.plate.covers.volumes %@ %@",
                                        defaultValue: "The figure covers the %1$@ FRUS Explorer counted in the series on %2$@."),
                         volumes, counted.dayText(locale: locale))
                : String(format: String(localized: "series.plate.covers.documents %@ %@",
                                        defaultValue: "The figure covers the documents in the %1$@ FRUS Explorer counted in the series on %2$@."),
                         volumes, counted.dayText(locale: locale))
        case .sourceNotes(nil), .documents(nil):
            return String(localized: "series.plate.covers.undated",
                          defaultValue: "The figure counts from a data file that ships with FRUS Explorer.")
        }
    }

    /// The short plate under one of the dashboards' figures (row Copy-5; D1, written to the guide).
    ///
    /// The first paragraph says what the figure covers, then how to read its marks: what places a point or a band,
    /// what a bar's length or height counts, and what its colors show. The second says how FRUS Explorer made the
    /// values: where a volume's years, regions or places come from, how a source note is sorted, how a document is
    /// given to an administration, whether documents dated to a span count, and what the years shown do. A scope adds the
    /// volumes the figure counts. The dating rule, the corpus line and the caveats stay in the CSV.
    ///
    /// `cutYears` are the years chosen where a decade drawn holds others (``SeriesDecades/holdYearsOutside``), and the plate then
    /// says that it counts whole decades. `few` says how few volumes a chart by decade ends on (``LastDecade``). It closes the first paragraph, or stands after
    /// the sentence that names the scope, since "this scope" is that one.
    static func plate(for figure: Figure, corpus: PlateCorpus, scopeLabel: String?, hiddenCategories: [String] = [],
                      includesEditorialNotes: Bool = false, cutYears: ClosedRange<Int>? = nil, few: String? = nil,
                      locale: Locale) -> AnalyticsProvenance.Plate {
        var reading = [plateCovers(corpus, figure: figure, locale: locale)]
        var making: [String] = []
        var coloring: String?
        let era = String(localized: "series.plate.coloring.era", defaultValue: "Colored by era")
        let region = String(localized: "series.plate.coloring.region", defaultValue: "Colored by region")
        let kind = String(localized: "series.plate.coloring.kind", defaultValue: "Colored by kind of collection")
        let party = String(localized: "series.plate.coloring.party", defaultValue: "Colored by party")
        let printYear = String(localized: "series.plate.printYear",
                               defaultValue: "FRUS Explorer reads a volume’s print year from its publication details, not its documents’ dates.")
        let tags = String(localized: "series.plate.tags",
                          defaultValue: "A volume’s regions and places come from the Office of the Historian’s subject tags for it.")
        let sorted = [String(localized: "series.plate.provenance.sorted",
                             defaultValue: "FRUS Explorer sorted each source note by the kind of archival collection it cites."),
                      String(localized: "series.plate.provenance.unsorted",
                             defaultValue: "“Other Sources” marks a note it could not sort, not a missing one.")]
        let hidden = hiddenCategories.sorted().formatted(.list(type: .and).locale(locale))
        let administration = String(localized: "series.plate.admin.bars",
                                    defaultValue: "Each bar is a presidential administration, in the order they served.")
        let partyColor = String(localized: "series.plate.admin.party",
                                defaultValue: "Its color marks the president’s party, as the legend shows.")
        let spans = includesEditorialNotes
            ? String(localized: "series.plate.admin.spans.included",
                     defaultValue: "Documents dated to a span of days, most of them editorial notes, are counted.")
            : String(localized: "series.plate.admin.spans.excluded",
                     defaultValue: "Documents dated to a span of days, most of them editorial notes, are left out.")
        let years = String(localized: "series.plate.admin.years",
                           defaultValue: "The years shown decide which administrations appear. An administration keeps its full count even when only part of its term falls within those years.")
        switch figure {
        case .lag:
            reading += [String(localized: "series.plate.lag.points",
                               defaultValue: "Each point is a volume, placed across by its print year and up by its lag, the years from the last year it covers to printing."),
                        String(localized: "series.plate.lag.color",
                               defaultValue: "Its color marks that year’s era, as the legend shows."),
                        String(localized: "series.plate.lag.target",
                               defaultValue: "The dashed line is the timeliness target in force at the time: 15 years under Kennedy’s 1961 directive, 20 under Nixon’s 1972 directive, and 30 under Reagan’s 1985 directive.")]
            making = [String(localized: "series.plate.lag.years",
                             defaultValue: "FRUS Explorer takes the print year from a volume’s publication details. The last year it covers is the last one in its title, or its last document’s year where that is earlier.")]
            coloring = era
        case .perYear:
            reading += [String(localized: "series.plate.perYear.bars",
                               defaultValue: "Each bar’s height is the number of volumes printed in its year."),
                        String(localized: "series.plate.perYear.color",
                               defaultValue: "Its color marks the era that year falls in, as the legend shows.")]
            making = [printYear]
            coloring = era
        case .cumulative:
            reading.append(String(localized: "series.plate.cumulative.line",
                                  defaultValue: "The line’s height at each year is the number of volumes printed by the end of that year."))
            making = [printYear]
        case .regionTrend:
            // "It" is the figure the plate's first sentence names, "The figure covers …" (`plateCovers`), which every
            // plate opens with (the owner's ruling in row 1.1's copy pass, answer 394); the provenance trend's alike.
            reading += [String(localized: "series.plate.regionTrend.decades",
                               defaultValue: "It places each volume in the decade of the middle year it covers."),
                        String(localized: "series.plate.regionTrend.bands",
                               defaultValue: "Its colored bands divide each decade’s volumes among the regions they cover, as the legend shows, so they total 100 percent."),
                        String(localized: "series.plate.regionTrend.split",
                               defaultValue: "A volume that covers several regions is split evenly among them.")]
            making = [tags]
            coloring = region
        case .regionTotals:
            reading += [String(localized: "series.plate.regionTotals.bars",
                               defaultValue: "Each bar’s length is the number of volumes that cover its region."),
                        String(localized: "series.plate.regionTotals.overlap",
                               defaultValue: "A volume that covers several regions counts in each, so the bars add up to more than the volumes.")]
            making = [tags]
            coloring = region
        case .topCountries:
            reading += [String(localized: "series.plate.countries.rank",
                               defaultValue: "It ranks the countries and other places tagged on the most volumes."),
                        String(localized: "series.plate.countries.bars",
                               defaultValue: "Each bar’s length is the number of volumes tagged with its place.")]
            making = [tags]
        case .provenanceTrend:
            reading += [String(localized: "series.plate.provenanceTrend.decades",
                               defaultValue: "It places each volume in the decade of the middle year it covers, from 1900 on."),
                        String(localized: "series.plate.provenanceTrend.bands",
                               defaultValue: "Its colored bands divide each decade’s source notes among the kinds of archival collection they cite, as the legend shows, so they total 100 percent.")]
            if !hiddenCategories.isEmpty {
                reading.append(String(format: String(localized: "series.plate.provenance.hidden.trend %@",
                                                     defaultValue: "The figure leaves out the notes that cite %@, so each decade’s shares are of the notes shown."),
                                      hidden))
            }
            making = sorted
            coloring = kind
        case .composition:
            reading.append(String(localized: "series.plate.composition.bars",
                                  defaultValue: "Each bar’s length is the number of those source notes that cite its kind of archival collection."))
            if !hiddenCategories.isEmpty {
                reading.append(String(format: String(localized: "series.plate.provenance.hidden %@",
                                                     defaultValue: "The figure leaves out the notes that cite %@."),
                                      hidden))
            }
            making = sorted
            coloring = kind
        case .density:
            reading.append(String(localized: "series.plate.density.bars",
                                  defaultValue: "Each bar’s height is the number of source notes in the volumes whose middle year falls in its decade."))
            making = [String(localized: "series.plate.density.growing",
                             defaultValue: "Volumes covering the 1970s, 1980s, and 1990s are still being published, so those decades will grow.")]
        case .adminDocuments:
            reading += [administration,
                        String(localized: "series.plate.adminDocuments.length",
                               defaultValue: "Its length counts the documents dated within that president’s term."),
                        partyColor]
            // Only a document dated to a span can count twice, so the sentence waits for the switch (row L176).
            let overlap = String(localized: "series.plate.adminDocuments.overlap",
                                 defaultValue: "A document whose dates span two terms counts in both, so the bars add up to more than the documents.")
            making = (includesEditorialNotes ? [overlap] : []) + [spans, years]
            coloring = party
        case .adminPerYear:
            reading += [administration,
                        String(localized: "series.plate.adminPerYear.length",
                               defaultValue: "Its length is the number of volumes that cover the administration, divided by the years of its term."),
                        partyColor]
            making = [String(localized: "series.plate.adminPerYear.overlap",
                             defaultValue: "A volume that covers two terms counts in both."),
                      spans, years]
            coloring = party
        }
        let scope = scopeLabel.map {
            // A name that ends in a period takes no second one (the owner's answer 738).
            [SemanticMapPlateScope.insideQuotes(String(format: String(
                localized: "series.plate.scope %@",
                defaultValue: "This figure only counts the volumes in “%@”."), $0)), few].compactMap { $0 }
        } ?? []
        if let cutYears { reading.append(AnalyticsProvenance.plateWholeDecades(cutYears)) }
        if scopeLabel == nil, let few { reading.append(few) }
        return AnalyticsProvenance.Plate(paragraphs: [reading.joined(separator: " "), making.joined(separator: " ")],
                                         scope: scope, coloring: coloring)
    }
}
