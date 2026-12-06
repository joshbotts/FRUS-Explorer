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

    /// Source provenance's corpus line: the source notes of the whole series as its bundled file counted them, the day,
    /// and how many volumes carry them (row L118, the owner's answer 261).
    ///
    /// The count is the file's own, the volumes whose documents carry source notes, not the series' volumes: the
    /// earliest are published correspondence and carry none. This line called them "all 523 cataloged volumes of the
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

    /// The corpus line of an export whose file names no count or no day: it claims no whole series (row L118, the
    /// owner's answer 260). No file that ships reaches it.
    public static var undatedCorpusStatement: String {
        String(localized: "series.export.caveat.corpus.undated",
               defaultValue: "Corpus: these figures come from a data file that ships with FRUS Explorer, so they do not depend on which volumes you have indexed on this device, and they are available before you download anything.")
    }

    /// A scope narrowing, when one is active — the sentence that keeps a subset from reading as
    /// the whole series.
    public static func scopeCaveat(_ label: String?) -> String? {
        guard let label else { return nil }
        return String(format: String(
            localized: "series.export.caveat.scope %@",
            defaultValue: "Scoped to %@ — every figure below is recomputed from that subset’s volumes alone and is not comparable with a whole-series export."),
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
                           extra: [String] = [], locale: Locale = .autoupdatingCurrent,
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
                               defaultValue: "Dating: no document date is read. A volume sits at its print year, taken from the publication-date in its TEI header. Its publication lag is that print year minus the last year of the coverage range in the same header. Neither figure is derived from the dates of the volume’s own documents."),
            corpusStatement: corpusStatement(catalog: catalog, locale: locale, timeZone: timeZone),
            extraCaveats: [scopeCaveat(scopeLabel)].compactMap { $0 } + extra)
    }

    // MARK: - Geographic emphasis (SA-2)

    /// Regional emphasis, counted over volumes and their subject tags.
    ///
    /// - Parameters:
    ///   - catalog: The volumes the dashboard counts, which are the volumes this version offers, and the live listing
    ///     as FRUS Explorer last read it, for the corpus line (``corpusStatement(catalog:locale:timeZone:)``, row L118).
    ///   - locale: The locale the corpus line is written in, the reader's own unless a host passes one.
    ///   - timeZone: The reader's time zone, whose calendar day of the check the corpus line names.
    public static func geography(figureTitle: String, axisLabel: String, scopeLabel: String?,
                          yearRange: ClosedRange<Int>?, catalog: AnalyticsProvenance.SeriesCatalog,
                          extra: [String] = [], locale: Locale = .autoupdatingCurrent,
                          timeZone: TimeZone = .autoupdatingCurrent) -> AnalyticsProvenance {
        AnalyticsProvenance(
            figureTitle: figureTitle,
            axisLabel: axisLabel,
            scopeLabel: scopeLabel,
            // Unread: the corpus statement replaces the caveat that printed it (row L118).
            indexedVolumeCount: 0,
            yearRange: yearRange,
            appliesDocumentDating: false,
            valueMode: nil,
            countingUnit: String(localized: "series.export.unit.volumes", defaultValue: "Volumes"),
            datingRule: String(localized: "series.export.dating.geography",
                               defaultValue: "Dating: no document date is read. A volume is placed by the coverage range declared in its TEI header. Its regions come from the volume’s own subject tags. So these figures count volumes concerned with a region, not documents about it."),
            corpusStatement: corpusStatement(catalog: catalog, locale: locale, timeZone: timeZone),
            extraCaveats: [scopeCaveat(scopeLabel)].compactMap { $0 } + extra,
            // PV-1: the regions come from the volume tag taxonomy, which folds into the OH subjects.
            sources: [.frusText, .ohSubjects])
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
    /// - Parameter locale: The locale the hidden categories are listed in: "A, B, and C" in the
    ///   United States, "A, B und C" in Germany, and the corpus line's count and day are written in. The reader's own by
    ///   default, which the list was joined in before, so the app's caveat is unchanged; a host pins its readers' (#1973).
    public static func provenance(figureTitle: String, axisLabel: String, scopeLabel: String?,
                           yearRange: ClosedRange<Int>?, counted: AnalyticsProvenance.SeriesCount?, noteCount: Int,
                           hiddenCategories: [String],
                           extra: [String] = [],
                           locale: Locale = .autoupdatingCurrent) -> AnalyticsProvenance {
        var caveats = [scopeCaveat(scopeLabel)].compactMap { $0 }
        if !hiddenCategories.isEmpty {
            caveats.append(String(format: String(
                localized: "series.export.caveat.hiddenCategories %@",
                defaultValue: "Re-based: %@ are hidden, and every share in this table is a share of the categories shown rather than of all source notes. A decade with nothing in any shown category is zero here, not absent."),
                hiddenCategories.sorted().formatted(.list(type: .and).locale(locale))))
        }
        caveats.append(String(format: String(
            localized: "series.export.caveat.provenanceNotes %lld",
            defaultValue: "Unit: %lld parsed source notes. A source note is the citation naming where a document’s archival original was found. “Other / Unclassified” means a citation the parser could not classify, not a missing note."),
            Int64(noteCount)))
        return AnalyticsProvenance(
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
            datingRule: String(localized: "series.export.dating.provenance",
                               defaultValue: "Dating: no document date is read. Each source note sits in the coverage decade of the volume that printed it, taken from that volume’s declared date range. The trend starts around 1900. Earlier volumes are published correspondence and carry no archival source notes."),
            corpusStatement: corpusStatement(sourceNotesCounted: counted, locale: locale),
            extraCaveats: caveats + extra)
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

    /// What any-overlap attribution costs: the per-administration counts are not exclusive, so
    /// they sum past the corpus.
    public static var adminOverlapCaveat: String {
        String(localized: "series.export.caveat.adminOverlap",
               defaultValue: "Attribution: a document counts toward every administration its date range overlaps. The counts therefore overlap each other and add up to more than the whole series. A term ends on the day the next president takes office. A document dated on a succession day therefore belongs to the incoming president. These counts measure whose foreign policy the documents cover, not when the volumes were published.")
    }

    /// Coverage by presidential administration — the one dashboard that *does* read document
    /// dates, and the one whose year control does not mean what it looks like.
    ///
    /// - Parameter includesEditorialNotes: Whether range-dated documents are counted. Both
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
                               extra: [String] = [],
                               locale: Locale = .autoupdatingCurrent) -> AnalyticsProvenance {
        var caveats = [scopeCaveat(scopeLabel)].compactMap { $0 }
        caveats.append(adminYearsCaveat)
        caveats.append(adminOverlapCaveat)
        caveats.append(String(format: String(
            localized: "series.export.caveat.adminNotes.v2 %@",
            defaultValue: "Editorial notes: %@. Editorial-note documents carry a span of dates rather than a single date; excluding them also withholds a volume whose only tie to an administration is such a note."),
            includesEditorialNotes
                ? String(localized: "series.export.included", defaultValue: "included")
                : String(localized: "series.export.excluded", defaultValue: "excluded")))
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
                               defaultValue: "Dating: each document is placed by its own editorial date bounds, the frus:doc-dateTime-min and -max attributes on the document element. Those attributes are instants normalised to −05:00, so where the document’s own dateline names the same instant its day is taken from the dateline instead — otherwise the day at −05:00 stands. There is no fallback to the volume’s start year. An undated document is attributed to no administration and drops out."),
            corpusStatement: corpusStatement(documentsCounted: counted, locale: locale),
            extraCaveats: caveats + extra)
    }
}
