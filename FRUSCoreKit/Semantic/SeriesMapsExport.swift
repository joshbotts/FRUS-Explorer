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
// SemanticVectorsKit is a module of its own in a package; Xcode compiles its sources into the app
// target (project.yml), where its types are already in this module and the import is compiled out.
#if canImport(SemanticVectorsKit)
import SemanticVectorsKit
#endif

/// The series' chronology and cross-reference graph in words (#2119, row L76): the labels the two
/// views draw, the line under each, and the methods statement each export carries.
///
/// **Which documents and days are labeled is counted, never chosen.** The tool that draws the website's
/// images names a decade's subject from a table written by hand (`tools/series-maps/maps_chronology.py`'s
/// `SUBJECTS`), which fits the whole series and no scope a reader picks. The timeline names what the
/// counts give: a decade's densest month and its busiest day. The graph names the most cited of any scope,
/// each by the name historians use where it has one (``SeriesDocumentNames``, the owner's answer 760), and
/// otherwise by its volume's title and its id, as the semantic map's selection card names one (decision 370).
///
/// **A day is the corpus's own**, never a moment: the files count days since 1970 on the
/// proleptic Gregorian calendar, so a day is named in UTC on that calendar, and no time zone can
/// move it, as #1326 found a zone moving the index's days.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
///   1.1 — 2026-12-01 (row L81): the line's sentence for the links crossing a scope agrees with its counts
///          (`crossingFormat(leaving:entering:)`), where *1 link leave the scope* was §5's *Found by L80*
///   1.2 — 2026-12-03 (row L93): the graph's statement says how a position is read in words of its own, not the
///          index's note for the tool's maintainers (the sitting's A1); a figure's labels name the ranks it draws
///          (`labelledRanks`, A2); and the lines under the chronology's and the cross-references' titles in the
///          window's header (`chronologySource(index:locale:)`, `graphSource(index:locale:)`; the owner's answer 146)
///   1.3 — 2026-12-04 (row L97, #2157): `scopeDescription` carries a president's term's sentence as well
///   1.4 — 2026-12-07 (row Copy-3; D1, the owner's answer 284): a figure's short plate (`AnalyticsProvenance.Plate`),
///          with `coloringLens`, the lens its facts line names; the corpus statement names the day the semantic map
///          counted the documents (decision 566) and says the scope's count once. On the owner's answer 287 the plates
///          are the owner's text, and a scope adds its sentences (`SemanticMapPlateScope`)
///   1.5 — 2026-12-08 (row Copy-4, the owner's answer 304): under a scope, the labels sentence says the ranks are
///          among the scope's documents and that their citations are counted from the whole series, on the plate
///          and in the CSV's forms for a skipped rank
///   1.6 — 2026-12-13 (row L126, #2213; the owner's answer 567): the graph's statement takes its figure's frame, so a
///          figure of part of the graph says so, on its plate and in its method, with the documents in view
///   1.7 — 2026-12-13 (row L126): under a scope, the graph's statement no longer says that every count is taken inside
///          the scope; its table says that its citations are counted from the whole series, as a figure's labels do
///   1.8 — 2026-12-19 (#2197): `chronologyProvenance(…place:locale:)` and `graphProvenance(…place:locale:)`, the
///          statements where the host's volumes are: on a server, as the web edition's are, the corpus sentence and a
///          figure's availability lens say "this server"
///   1.9 — 2026-12-21 (row L169, the owner's answer 728): under a scope, the plate of a figure that shows no label says
///          that the figure only colors the scope's documents, where it said "colors and labels"
///   1.10 — 2026-12-23 (row L176, the owner's answer 831): the lines under the two maps are whole sentences, with one for
///          each mix of none, one and many; the graph's header and its method say that only a citation that is a link in
///          the published volume is drawn; a figure of the whole series names no scope in its labels' line; the graph's
///          plate says who made its colors, as the chronology's does; and the headers need no index
///   1.11 — 2026-12-25 (row L179, the owner's answer 757): under a range of dates the chronology's plate says what it draws
///          of the range as it says it of a term, naming no first decade where the range starts in it or later
///   1.12 — 2026-12-28 (row L189, the owner's answer 760): the labels sentences say that a document goes by the name
///          historians use, or by its volume and id; and the most-cited table gives that name beside its own
public enum SeriesMapsExport {

    // MARK: - Days and months

    /// The calendar a file's days are counted on: Gregorian, in UTC.
    private static var dayCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? TimeZone(secondsFromGMT: 0)!
        return calendar
    }

    /// The moment a day starts, in UTC.
    /// - Parameter day: Days since 1 January 1970.
    /// - Returns: Midnight UTC of that day.
    private static func midnight(_ day: Int32) -> Date {
        Date(timeIntervalSince1970: TimeInterval(day) * 86_400)
    }

    /// A day in words: "22 October 1962", in the reader's locale.
    /// - Parameters:
    ///   - day: Days since 1 January 1970.
    ///   - locale: The locale that names it.
    /// - Returns: The day's name.
    public static func dayName(_ day: Int32, locale: Locale = .autoupdatingCurrent) -> String {
        midnight(day).formatted(Date.FormatStyle(locale: locale, calendar: dayCalendar,
                                                 timeZone: dayCalendar.timeZone)
            .day().month(.wide).year())
    }

    /// A day in words as the first of two in a sentence, "January 20, 1961," before "to November 22, 1963": a name
    /// the locale writes with a comma before its year takes one after it too, as American usage pairs them (the owner's
    /// ruling in row *1.1's copy pass*, answer 399), and one without ("20 January 1961") is left as it is. The method
    /// appendix's date filter follows the same rule (`SearchScopeSignature.datesPhrase(_:locale:)`).
    /// - Parameters:
    ///   - day: Days since 1 January 1970.
    ///   - locale: The locale that names it.
    /// - Returns: The day's name, with the comma where it takes one.
    public static func openingDayName(_ day: Int32, locale: Locale = .autoupdatingCurrent) -> String {
        let name = dayName(day, locale: locale)
        let year = midnight(day).formatted(Date.FormatStyle(locale: locale, calendar: dayCalendar,
                                                            timeZone: dayCalendar.timeZone).year())
        return name.hasSuffix(", " + year) ? name + "," : name
    }

    /// Two days in words as the reader's locale joins them, with the dash and the parts of its own: "October 16 – 28, 1962"
    /// (row L179). ``SemanticMapDateRange/name(locale:)`` puts "to" in the dash's place.
    /// - Parameters:
    ///   - first: The first day, as days since 1 January 1970.
    ///   - last: The last day.
    ///   - locale: The locale that names them.
    /// - Returns: The name.
    static func dayRangeName(_ first: Int32, _ last: Int32, locale: Locale) -> String {
        let formatter = DateIntervalFormatter()
        formatter.calendar = dayCalendar
        formatter.timeZone = dayCalendar.timeZone
        formatter.locale = locale
        formatter.dateTemplate = "MMMM d y"
        return formatter.string(from: midnight(first), to: midnight(last))
    }

    /// A month in words: "October 1962", in the reader's locale.
    /// - Parameters:
    ///   - year: The year.
    ///   - month: The month, 1 to 12.
    ///   - locale: The locale that names it.
    /// - Returns: The month's name.
    public static func monthName(year: Int, month: Int, locale: Locale = .autoupdatingCurrent) -> String {
        midnight(SeriesMapArtifacts.day(year: year, month: month, day: 1))
            .formatted(Date.FormatStyle(locale: locale, calendar: dayCalendar,
                                        timeZone: dayCalendar.timeZone)
                .month(.wide).year())
    }

    /// A month in words with no year: "October", as the first of two in one year's.
    /// - Parameters:
    ///   - month: The month, 1 to 12.
    ///   - locale: The locale that names it.
    /// - Returns: The month's name.
    static func monthName(_ month: Int, locale: Locale) -> String {
        midnight(SeriesMapArtifacts.day(year: 1970, month: month, day: 1))
            .formatted(Date.FormatStyle(locale: locale, calendar: dayCalendar, timeZone: dayCalendar.timeZone).month(.wide))
    }

    // MARK: - The chronology's labels

    /// The label of a decade's densest month: "Densest month: October 1962, 3,180 documents".
    /// - Parameters:
    ///   - month: The month, ``SeriesChronology/DecadeRow/densestMonth``.
    ///   - locale: The locale that names it and groups its count.
    /// - Returns: The label.
    public static func densestMonthLabel(_ month: SeriesChronology.Month,
                                         locale: Locale = .autoupdatingCurrent) -> String {
        String(format: String(localized: "seriesMaps.chronology.densestMonth %@ %@",
                              defaultValue: "Densest month: %1$@, %2$@"),
               monthName(year: month.year, month: month.month, locale: locale),
               CountCopy.documents(month.documents, locale: locale))
    }

    /// The label of a decade's busiest day, or of the days that tie for it, earliest first:
    /// "Busiest day: 22 October 1962, 81 documents".
    /// - Parameters:
    ///   - days: ``SeriesChronology/DecadeRow/busiestDays``.
    ///   - documents: The documents on each.
    ///   - locale: The locale that names them and groups the count.
    /// - Returns: The label, or `nil` for a decade with no document placed.
    public static func busiestDayLabel(days: [Int32], documents: Int,
                                       locale: Locale = .autoupdatingCurrent) -> String? {
        guard let first = days.first, documents > 0 else { return nil }
        guard days.count > 1 else {
            return String(format: String(localized: "seriesMaps.chronology.busiestDay %@ %@",
                                         defaultValue: "Busiest day: %1$@, %2$@"),
                          dayName(first, locale: locale), CountCopy.documents(documents, locale: locale))
        }
        let names = days.map { dayName($0, locale: locale) }
            .formatted(.list(type: .and).locale(locale))
        return String(format: String(localized: "seriesMaps.chronology.busiestDays %@ %@",
                                     defaultValue: "Busiest days: %1$@, each with %2$@"),
                      names, CountCopy.documents(documents, locale: locale))
    }

    /// A decade's name, as the row's own label: "1960s". A year, never a count: no grouping.
    /// - Parameter decade: The decade's first year.
    /// - Returns: The name.
    public static func decadeName(_ decade: Int) -> String {
        String(format: String(localized: "seriesMaps.chronology.decade %@", defaultValue: "%@s"),
               String(decade))
    }

    // MARK: - The lines under the views

    /// The line under the chronology: what it draws, and what it counts and does not draw.
    ///
    /// "The timeline draws 303,056 documents, each on the day it is dated. It leaves out 420 dated before 1860 and 11,140
    /// dated to a span of days, months, or years."
    /// - Parameters:
    ///   - chronology: The chronology, under the scope or of the whole series.
    ///   - isScoped: Whether a scope is applied, so the line says the counts are the scope's.
    ///   - locale: The locale that groups the counts.
    /// - Returns: The line.
    public static func chronologySummary(_ chronology: SeriesChronology, isScoped: Bool,
                                         locale: Locale = .autoupdatingCurrent) -> String {
        let draws: String = if isScoped, chronology.placed == 0 {
            String(localized: "seriesMaps.chronology.summary.scoped.none",
                   defaultValue: "The timeline draws no document in this scope.")
        } else if isScoped {
            CountCopy.phrase(chronology.placed,
                             one: String(localized: "seriesMaps.chronology.summary.scoped.one",
                                         defaultValue: "In scope: the timeline draws %@ document, on the day it is dated."),
                             many: String(localized: "seriesMaps.chronology.summary.scoped.many",
                                          defaultValue: "In scope: the timeline draws %@ documents, each on the day it is dated."),
                             locale: locale)
        } else {
            CountCopy.phrase(chronology.placed,
                             one: String(localized: "seriesMaps.chronology.summary.whole.one",
                                         defaultValue: "The timeline draws %@ document, on the day it is dated."),
                             many: String(localized: "seriesMaps.chronology.summary.whole.many",
                                          defaultValue: "The timeline draws %@ documents, each on the day it is dated."),
                             locale: locale)
        }
        // The span last of the two there usually are: its own words hold a comma.
        var unplaced: [String] = []
        if chronology.beforeFirstDecade > 0 {
            unplaced.append(early(chronology.beforeFirstDecade, before: SeriesChronology.firstDecade, locale: locale))
        }
        if chronology.span > 0 {
            unplaced.append(String(format: String(localized: "seriesMaps.chronology.unplaced.span %@",
                                                  defaultValue: "%@ dated to a span of days, months, or years"),
                                   chronology.span.formatted(.number.locale(locale))))
        }
        if chronology.undated > 0 {
            unplaced.append(undated(chronology.undated, locale: locale))
        }
        guard !unplaced.isEmpty else { return draws }
        return draws + " " + String(format: String(localized: "seriesMaps.chronology.unplaced %@",
                                                   defaultValue: "It leaves out %@."),
                                    unplaced.formatted(.list(type: .and).locale(locale)))
    }

    /// The documents dated before a year, as the chronology's line and a slice's strip count them: "420 dated before 1860".
    static func early(_ count: Int, before year: Int, locale: Locale) -> String {
        String(format: String(localized: "seriesMaps.chronology.unplaced.early %@ %@", defaultValue: "%1$@ dated before %2$@"),
               count.formatted(.number.locale(locale)), String(year))
    }

    /// The documents with no date, as the chronology's line and a slice's strip count them: "3 with no date".
    static func undated(_ count: Int, locale: Locale) -> String {
        String(format: String(localized: "seriesMaps.chronology.unplaced.undated %@", defaultValue: "%@ with no date"),
               count.formatted(.number.locale(locale)))
    }

    /// A count of links with its noun: "1 link", "146,699 links".
    /// - Parameters:
    ///   - count: How many links.
    ///   - locale: The locale that groups the number.
    /// - Returns: The phrase.
    public static func links(_ count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "seriesMaps.count.links.one", defaultValue: "%@ link"),
                         many: String(localized: "seriesMaps.count.links.many", defaultValue: "%@ links"),
                         locale: locale)
    }

    /// The line under the graph: its links, how many are in footnotes, and, under a scope, how many stay inside it and
    /// how many leave it or enter it.
    ///
    /// Whole series: "The graph draws 146,699 links between 122,545 documents. Of these links, 139,285 are in footnotes."
    /// Under a scope: "In scope: 569 links between its documents, 508 of them in footnotes. The dimmer lines are 157 links
    /// that leave the scope and 131 that enter it."
    /// - Parameters:
    ///   - links: The series' links.
    ///   - linkedDocuments: Documents with a link, ``SeriesGraph/Groups/linkedDocuments``.
    ///   - mask: The links' states under the scope, or `nil` for the whole series.
    ///   - locale: The locale that groups the counts.
    /// - Returns: The line.
    public static func graphSummary(links: SeriesLinks, linkedDocuments: Int, mask: SeriesGraph.LinkMask?,
                                    locale: Locale = .autoupdatingCurrent) -> String {
        guard let mask else {
            let draws = String(format: String(localized: "seriesMaps.graph.summary.whole %@ %@",
                                              defaultValue: "The graph draws %1$@ between %2$@."),
                               Self.links(links.linkCount, locale: locale),
                               CountCopy.documents(linkedDocuments, locale: locale))
            return draws + " " + CountCopy.phrase(
                links.footnoteCount,
                one: String(localized: "seriesMaps.graph.summary.footnotes.one",
                            defaultValue: "Of these links, %@ is in a footnote."),
                many: String(localized: "seriesMaps.graph.summary.footnotes.many",
                             defaultValue: "Of these links, %@ are in footnotes."),
                locale: locale)
        }
        return [insideSentence(mask, locale: locale), crossingSentence(mask, locale: locale)]
            .compactMap { $0 }.joined(separator: " ")
    }

    /// The links inside a scope, and how many of them are in footnotes. A small scope, such as a tag with a few documents,
    /// often has one or none.
    private static func insideSentence(_ mask: SeriesGraph.LinkMask, locale: Locale) -> String {
        switch mask.inScope {
        case 0:
            return String(localized: "seriesMaps.graph.summary.scoped.none",
                          defaultValue: "In scope: no links between its documents.")
        case 1:
            return mask.footnotesInScope == 1
                ? String(localized: "seriesMaps.graph.summary.scoped.one.footnote",
                         defaultValue: "In scope: 1 link between its documents, in a footnote.")
                : String(localized: "seriesMaps.graph.summary.scoped.one",
                         defaultValue: "In scope: 1 link between its documents, not in a footnote.")
        default:
            let inside = Self.links(mask.inScope, locale: locale)
            guard mask.footnotesInScope > 0 else {
                return String(format: String(localized: "seriesMaps.graph.summary.scoped.noFootnotes %@",
                                             defaultValue: "In scope: %@ between its documents, none of them in footnotes."),
                              inside)
            }
            return CountCopy.phrase(
                mask.footnotesInScope,
                one: String(localized: "seriesMaps.graph.summary.scoped.many.footnote",
                            defaultValue: "In scope: %2$@ between its documents, %1$@ of them in a footnote."),
                many: String(localized: "seriesMaps.graph.summary.scoped.many",
                             defaultValue: "In scope: %2$@ between its documents, %1$@ of them in footnotes."),
                then: [inside], locale: locale)
        }
    }

    /// The links crossing a scope, which the graph draws dimmer than those inside it, or `nil` where none does. A sentence
    /// for each mix of none, one and many (row L81: *1 link leave the scope* was L76's), so that each reads whole where the
    /// owner edits it.
    private static func crossingSentence(_ mask: SeriesGraph.LinkMask, locale: Locale) -> String? {
        let leaving = mask.leaving, entering = mask.entering
        if leaving == 0, entering == 0 { return nil }
        if entering == 0 {
            return CountCopy.phrase(leaving,
                                    one: String(localized: "seriesMaps.graph.summary.crossing.leaving.one",
                                                defaultValue: "The dimmer line is %@ link that leaves the scope."),
                                    many: String(localized: "seriesMaps.graph.summary.crossing.leaving.many",
                                                 defaultValue: "The dimmer lines are %@ links that leave the scope."),
                                    locale: locale)
        }
        if leaving == 0 {
            return CountCopy.phrase(entering,
                                    one: String(localized: "seriesMaps.graph.summary.crossing.entering.one",
                                                defaultValue: "The dimmer line is %@ link that enters the scope."),
                                    many: String(localized: "seriesMaps.graph.summary.crossing.entering.many",
                                                 defaultValue: "The dimmer lines are %@ links that enter the scope."),
                                    locale: locale)
        }
        let format = switch (leaving == 1, entering == 1) {
        case (true, true):
            String(localized: "seriesMaps.graph.summary.crossing.one %@ %@",
                   defaultValue: "The dimmer lines are %1$@ that leaves the scope and %2$@ that enters it.")
        case (true, false):
            String(localized: "seriesMaps.graph.summary.crossing.oneLeaves %@ %@",
                   defaultValue: "The dimmer lines are %1$@ that leaves the scope and %2$@ that enter it.")
        case (false, true):
            String(localized: "seriesMaps.graph.summary.crossing.oneEnters %@ %@",
                   defaultValue: "The dimmer lines are %1$@ that leave the scope and %2$@ that enters it.")
        case (false, false):
            String(localized: "seriesMaps.graph.summary.crossing %@ %@",
                   defaultValue: "The dimmer lines are %1$@ that leave the scope and %2$@ that enter it.")
        }
        return String(format: format, Self.links(leaving, locale: locale), entering.formatted(.number.locale(locale)))
    }

    /// A document's name, as the graph's labels and its table give it, and as the semantic map's
    /// selection card does: its volume's title and its id, or the volume's id where the title is
    /// unknown. The files carry no document's heading (decision 370).
    /// - Parameters:
    ///   - volumeTitle: The volume's title, when the host knows it.
    ///   - volumeID: The volume's id.
    ///   - documentID: The document's id.
    /// - Returns: "Volume title · d45".
    public static func documentName(volumeTitle: String?, volumeID: String, documentID: String) -> String {
        guard let volumeTitle, !volumeTitle.isEmpty else { return "\(volumeID) · \(documentID)" }
        return "\(volumeTitle) · \(documentID)"
    }

    // MARK: - Provenance

    /// The methods statement of the chronology's export, figure or table.
    ///
    /// The corpus is the whole series, from the bundle, so the statement says so in place of the
    /// default "indexed on this device", as the semantic map's does.
    /// - Parameters:
    ///   - index: The bundled series maps' index.
    ///   - chronology: The chronology exported.
    ///   - scopeLabel: The scope's name, or `nil` for the whole series.
    ///   - scopedDocumentCount: Documents in the scope on the map, or `nil` with no scope.
    ///   - lens: The colour lens's name.
    ///   - scopeDescription: The line the map's caption gives a scope of the reader's own documents
    ///     (L77) or a president's term (L97), carried after the scope's count; `nil` for any other scope.
    ///   - figureTitle: The title, which a figure and a table share.
    ///   - coloringLens: The lens a figure is colored by, which its facts line names (``SemanticMapLens/plateColoring``),
    ///     or `nil`.
    ///   - plateScope: Under a scope, what a figure's short plate calls it (``SemanticMapPlateScope``), or `nil`, which
    ///     states a scope by its label as a scope of volumes.
    ///   - locale: The locale that groups the counts.
    /// - Returns: The statement.
    public static func chronologyProvenance(index: SeriesMapArtifacts.Index,
                                            chronology: SeriesChronology,
                                            scopeLabel: String?,
                                            scopedDocumentCount: Int?,
                                            lens: String,
                                            scopeDescription: String? = nil,
                                            figureTitle: String? = nil,
                                            coloringLens: SemanticMapLens? = nil,
                                            plateScope: SemanticMapPlateScope? = nil,
                                            locale: Locale = .autoupdatingCurrent) -> AnalyticsProvenance {
        chronologyProvenance(index: index, chronology: chronology, scopeLabel: scopeLabel,
                             scopedDocumentCount: scopedDocumentCount, lens: lens, scopeDescription: scopeDescription,
                             figureTitle: figureTitle, coloringLens: coloringLens, plateScope: plateScope,
                             place: .device, locale: locale)
    }

    /// The chronology's statement above, where the host's volumes are (#2197). On a server, which holds every volume
    /// it serves, as the web edition's does, the corpus sentence says the maps are drawn whether or not a volume is on
    /// this server, and under the availability lens a figure's plate says whether each volume is on this server
    /// (`SemanticMapLens.plateColorSentence(for:)`, `plateColoring(for:)`). A host passes the lens's name in `lens`
    /// as it is named there (`SemanticMapLens.displayName(for:)`). The rest of the statement is the device's.
    ///
    /// - Parameters:
    ///   - place: Where the host's volumes are. `.device` gives the device's statement, as the form without a place
    ///     does.
    ///   - index, chronology, scopeLabel, scopedDocumentCount, lens, scopeDescription, figureTitle, coloringLens,
    ///     plateScope, locale: As the form without a place takes them.
    /// - Returns: The statement.
    public static func chronologyProvenance(index: SeriesMapArtifacts.Index,
                                            chronology: SeriesChronology,
                                            scopeLabel: String?,
                                            scopedDocumentCount: Int?,
                                            lens: String,
                                            scopeDescription: String? = nil,
                                            figureTitle: String? = nil,
                                            coloringLens: SemanticMapLens? = nil,
                                            plateScope: SemanticMapPlateScope? = nil,
                                            place: LibraryPlace,
                                            locale: Locale = .autoupdatingCurrent) -> AnalyticsProvenance {
        // The series' last single day closes the range; the last decade's end where the index's day cannot be read.
        let lastYear = dayNumber(index.dates.lastDay).map { SeriesMapArtifacts.civil($0).year }
            ?? (chronology.rows.last.map { $0.decade + 9 } ?? SeriesChronology.firstDecade)
        return AnalyticsProvenance(
            figureTitle: figureTitle ?? String(localized: "seriesMaps.chronology.export.title",
                                               defaultValue: "The series’ chronology"),
            axisLabel: String(localized: "seriesMaps.chronology.export.axis",
                              defaultValue: "Decade"),
            scopeLabel: scopeLabel,
            indexedVolumeCount: 0,
            yearRange: SeriesChronology.firstDecade...max(SeriesChronology.firstDecade, lastYear),
            appliesDocumentDating: true,
            countingUnit: String(localized: "seriesMaps.export.unit", defaultValue: "Documents"),
            // The owner's wording (row 1.1's copy pass, answer 388): no attribute names, the day month first.
            datingRule: String(format: String(
                localized: "seriesMaps.chronology.export.dating %@",
                defaultValue: "Dating: each document is drawn on the day its editors dated it, and only when that date is a single day on or after January 1, %@. A document dated earlier, or to a span of days, months, or years, is counted but not drawn."),
                String(SeriesChronology.firstDecade)),
            corpusStatement: chronologyCorpusStatement(index: index, scopedDocumentCount: scopedDocumentCount,
                                                       scopeDescription: scopeDescription, place: place,
                                                       locale: locale),
            extraCaveats: [
                chronologySummary(chronology, isScoped: scopedDocumentCount != nil, locale: locale),
                // The owner's wording (row 1.1's copy pass, answer 389), the plate's split of the same sentence
                // (answer 299); the method keeps the scale's name.
                String(localized: "seriesMaps.chronology.export.reading",
                       defaultValue: "How to read it: each decade has its own row, with a column for every day. A column’s height counts the documents dated to that day, on a square-root scale against the busiest day in the series, so that a quiet decade still shows. A column’s colors stack its documents by the color lens. Each row shades its densest month and marks its busiest day."),
                lensSentence(lens),
                artifactSentence(index, locale: locale),
            ],
            sources: [.frusText, .appModel],
            plate: chronologyPlate(index: index, chronology: chronology,
                                   scope: SemanticMapPlateScope.counted(plateScope, scopeLabel: scopeLabel,
                                                                        documents: scopedDocumentCount),
                                   coloringLens: coloringLens, place: place, locale: locale))
    }

    /// The chronology's short plate (row Copy-3; D1 and the owner's answer 287, whose text it is): one paragraph that
    /// opens with what the figure draws, then how its rows and columns read, what its colors come from and what each
    /// row marks.
    ///
    /// **The chronology over a scope counts and draws the scope's documents alone** (``SeriesChronology``), where the
    /// map and the graph draw the whole series and color the scope's, so the scope's sentence takes the opening's
    /// place rather than following the body.
    ///
    /// - Parameters:
    ///   - index: The bundled series maps' index.
    ///   - chronology: The chronology exported, whose `placed` the figure draws.
    ///   - scope: The scope and its documents on the map, or `nil` for the whole series.
    ///   - coloringLens: The lens the figure is colored by, or `nil`.
    ///   - place: Where the host's volumes are, which the availability lens's sentence names (#2197).
    ///   - locale: The locale that groups the counts and writes the days.
    /// - Returns: The plate.
    static func chronologyPlate(index: SeriesMapArtifacts.Index, chronology: SeriesChronology,
                                scope: (SemanticMapPlateScope, Int)?, coloringLens: SemanticMapLens?,
                                place: LibraryPlace, locale: Locale) -> AnalyticsProvenance.Plate {
        let sentences = [
            chronologyPlateOpening(index: index, chronology: chronology, scope: scope, locale: locale),
            String(localized: "seriesMaps.chronology.plate.rows",
                   defaultValue: "Each decade has its own row, with columns for every day."),
            String(localized: "seriesMaps.chronology.plate.columns",
                   defaultValue: "Those columns show a scaled count of the documents that were dated to that day."),
        ] + (coloringLens.map { [$0.plateColorSentence(for: place)] } ?? []) + [
            String(localized: "seriesMaps.chronology.plate.marks",
                   defaultValue: "Each row marks its densest month and busiest day."),
        ]
        return AnalyticsProvenance.Plate(paragraphs: [sentences.joined(separator: " ")],
                                         coloring: coloringLens?.plateColoring(for: place))
    }

    /// The chronology plate's opening (row Copy-3): of the documents counted, or of the scope's, the ones the figure
    /// draws, those dated to a single day from the first decade on. A term's sentence leaves out the first decade,
    /// which every day of a term follows, and so does the sentence of a range of dates that starts in it or later (L179).
    ///
    /// - Parameters:
    ///   - index: The bundled series maps' index.
    ///   - chronology: The chronology exported, whose `placed` the figure draws.
    ///   - scope: The scope and its documents on the map, or `nil` for the whole series.
    ///   - locale: The locale that groups the counts and writes the days.
    /// - Returns: The sentence.
    static func chronologyPlateOpening(index: SeriesMapArtifacts.Index, chronology: SeriesChronology,
                                       scope: (SemanticMapPlateScope, Int)?, locale: Locale) -> String {
        let firstYear = String(SeriesChronology.firstDecade)
        let placed = chronology.placed.formatted(.number.locale(locale))
        let counted = countedOn(index)
        let day = AnalyticsProvenance.dayText(ofStamp: counted, locale: locale) ?? counted
        guard case let (scope, count)? = scope else {
            return String(format: String(
                localized: "seriesMaps.chronology.plate.coverage %@ %@ %@ %@",
                defaultValue: "Of the %1$@ FRUS Explorer counted in the series on %2$@, the figure draws the %3$@ dated to a single day from %4$@ on."),
                CountCopy.documents(index.rowCount, locale: locale), day, placed, firstYear)
        }
        guard count > 0 else {
            return SemanticMapPlateScope.insideQuotes(String(format: String(
                localized: "seriesMaps.chronology.plate.scope.none %@ %@",
                defaultValue: "No document FRUS Explorer counted in the series on %1$@, is %2$@, so the figure draws none."),
                day, scope.phrase(locale: locale)))
        }
        let documents = scope.documents(count, locale: locale)
        guard chronology.placed > 0 else {
            return SemanticMapPlateScope.insideQuotes(String(format: String(
                localized: "seriesMaps.chronology.plate.scope.noneDrawn %@ %@",
                defaultValue: "Of the %1$@, none is dated to a single day from %2$@ on, so the figure draws none."),
                documents, firstYear))
        }
        let drawn = chronology.placed == 1
            ? String(localized: "seriesMaps.chronology.plate.scope.oneDrawn", defaultValue: "one")
            : placed
        /// Whether every day of a scope is in the first decade or later; of a kind shown alone, of the scope it's within (L217).
        func followsTheFirstDecade(_ scope: SemanticMapPlateScope) -> Bool {
            switch scope {
            case .term: return true
            case .range(let range): return range.firstDay >= SeriesMapArtifacts.day(year: SeriesChronology.firstDecade, month: 1, day: 1)
            case .kind(_, let within, _): return within.map(followsTheFirstDecade) ?? false
            case .set, .volumes: return false
            }
        }
        if followsTheFirstDecade(scope) {
            return SemanticMapPlateScope.insideQuotes(String(format: String(
                localized: "seriesMaps.chronology.plate.scope.term %@ %@",
                defaultValue: "Of the %1$@, the figure draws the %2$@ dated to a single day."),
                documents, drawn))
        }
        return SemanticMapPlateScope.insideQuotes(String(format: String(
            localized: "seriesMaps.chronology.plate.scope %@ %@ %@",
            defaultValue: "Of the %1$@, the figure draws the %2$@ dated to a single day from %3$@ on."),
            documents, drawn, firstYear))
    }

    /// The day the semantic map counted the documents the series maps draw (row Copy-3): the middle field of the
    /// index's `mapLayoutIdentity`, "<digest>:<yyyy-MM-dd>:<count>", which is the map's own `generated` day; the files'
    /// own day where the identity has no such field.
    static func countedOn(_ index: SeriesMapArtifacts.Index) -> String {
        let fields = index.mapLayoutIdentity.split(separator: ":", omittingEmptySubsequences: false)
        return fields.count == 3 ? String(fields[1]) : index.generated
    }

    /// The methods statement of the graph's export, figure or table.
    ///
    /// Says how many links stand in footnotes, and that those chart the editors' annotation
    /// practice and not a relation between the documents, as the website's image says.
    /// - Parameters:
    ///   - index: The bundled series maps' index.
    ///   - mask: The links' states under the scope, or `nil` for the whole series.
    ///   - linkedDocuments: Documents with a link.
    ///   - links: The series' links.
    ///   - scopeLabel: The scope's name, or `nil` for the whole series.
    ///   - scopedDocumentCount: Documents in the scope on the map, or `nil` with no scope.
    ///   - lens: The colour lens's name.
    ///   - scopeDescription: The map's line for a scope of the reader's own documents (L77) or a president's term
    ///     (L97), or `nil`.
    ///   - figureTitle: The title, which a figure and a table share.
    ///   - labelledDocumentCount: For a figure whose host names the most cited from the first down, how many it
    ///     names; `nil` for a table. ``labelledRanks`` takes its place where given.
    ///   - labelledRanks: For a figure, the ranks among the scope's most cited of the documents it names, as
    ///     ``SeriesGraph/LabelLayout`` places them (row L93); `nil` for a table.
    ///   - coloringLens: The lens a figure is colored by, which its facts line names (``SemanticMapLens/plateColoring``),
    ///     or `nil`.
    ///   - plateScope: Under a scope, what a figure's short plate calls it (``SemanticMapPlateScope``), or `nil`, which
    ///     states a scope by its label as a scope of volumes.
    ///   - frame: For a figure, its frame over the graph's layout, by which its plate and its method say whether it shows
    ///     the whole graph or a part (#2213); `nil` for a table.
    ///   - locale: The locale that groups the counts.
    /// - Returns: The statement.
    public static func graphProvenance(index: SeriesMapArtifacts.Index,
                                       mask: SeriesGraph.LinkMask?,
                                       linkedDocuments: Int,
                                       links: SeriesLinks,
                                       scopeLabel: String?,
                                       scopedDocumentCount: Int?,
                                       lens: String,
                                       scopeDescription: String? = nil,
                                       figureTitle: String? = nil,
                                       labelledDocumentCount: Int? = nil,
                                       labelledRanks: [Int]? = nil,
                                       coloringLens: SemanticMapLens? = nil,
                                       plateScope: SemanticMapPlateScope? = nil,
                                       frame: SemanticMapExport.FigureFrame? = nil,
                                       locale: Locale = .autoupdatingCurrent) -> AnalyticsProvenance {
        graphProvenance(index: index, mask: mask, linkedDocuments: linkedDocuments, links: links,
                        scopeLabel: scopeLabel, scopedDocumentCount: scopedDocumentCount, lens: lens,
                        scopeDescription: scopeDescription, figureTitle: figureTitle,
                        labelledDocumentCount: labelledDocumentCount, labelledRanks: labelledRanks,
                        coloringLens: coloringLens, plateScope: plateScope, frame: frame, place: .device,
                        locale: locale)
    }

    /// The graph's statement above, where the host's volumes are (#2197). On a server, which holds every volume it
    /// serves, as the web edition's does, the corpus sentence says the maps are drawn whether or not a volume is on
    /// this server, and under the availability lens a figure's facts line says whether each volume is on this server
    /// (`SemanticMapLens.plateColoring(for:)`). A host passes the lens's name in `lens` as it is named there
    /// (`SemanticMapLens.displayName(for:)`). The rest of the statement is the device's.
    ///
    /// - Parameters:
    ///   - place: Where the host's volumes are. `.device` gives the device's statement, as the form without a place
    ///     does.
    ///   - index, mask, linkedDocuments, links, scopeLabel, scopedDocumentCount, lens, scopeDescription, figureTitle,
    ///     labelledDocumentCount, labelledRanks, coloringLens, plateScope, frame, locale: As the form without a place
    ///     takes them.
    /// - Returns: The statement.
    public static func graphProvenance(index: SeriesMapArtifacts.Index,
                                       mask: SeriesGraph.LinkMask?,
                                       linkedDocuments: Int,
                                       links: SeriesLinks,
                                       scopeLabel: String?,
                                       scopedDocumentCount: Int?,
                                       lens: String,
                                       scopeDescription: String? = nil,
                                       figureTitle: String? = nil,
                                       labelledDocumentCount: Int? = nil,
                                       labelledRanks: [Int]? = nil,
                                       coloringLens: SemanticMapLens? = nil,
                                       plateScope: SemanticMapPlateScope? = nil,
                                       frame: SemanticMapExport.FigureFrame? = nil,
                                       place: LibraryPlace,
                                       locale: Locale = .autoupdatingCurrent) -> AnalyticsProvenance {
        var caveats = [
            graphSummary(links: links, linkedDocuments: linkedDocuments, mask: mask, locale: locale),
            // The owner dropped its first sentence, "139,285 of the 146,699 links stand in footnotes." (row 1.1's copy
            // pass, answer 390): over the whole series the line before says it, and under a scope the line before gives
            // the scope's own count, which the series' would only compete with.
            String(localized: "seriesMaps.graph.export.footnotes.v2",
                   defaultValue: "These references reflect the editors’ annotations, which capture different kinds of relationships between the documents. See each footnote for the specific substantive, operational, or archival connection that was described."),
            // L93 (the sitting's A1): the layout in words of its own. Until L93 this pasted the index's
            // `layout.method`, a note the tool writes for its maintainers, into "laid out by %1$@", which read
            // "laid out by The largest connected web laid out by igraph's DrL … (tools/series-maps/maps_graph.py)".
            // `SeriesMapsRulesTests.positionSentenceDescribesTheBundledLayout` holds the words to the bundled method.
            // Its first two sentences are the owner's (row 1.1's copy pass, answer 391), as the plate says it (answer
            // 296): what decides where a document sits, then the comparison as a cue.
            String(format: String(
                localized: "seriesMaps.graph.export.layout.v2 %@",
                defaultValue: "How to read position: documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by citation density, so that linked documents pull each other together. Each citation pulls two documents together like a spring, while every document pushes the others away. The largest group of documents joined by citations, the central web, fills the middle, turned so that its eras broadly follow the clock. The smaller groups sit around it, each at the place on the clock for its documents’ average date, the smallest nearest the rim; documents with no link stand on the rim at the place for their own date. The layout’s random seed is %@, so the same files always draw the same graph. A scope keeps the layout of the whole series and fades what it leaves out."),
                String(index.layout.seed)),
            String(localized: "seriesMaps.graph.export.links",
                   defaultValue: "Every line is a citation from one printed document to another: blue-gray in a footnote, amber in an editorial note or the text. A line that leaves or enters the scope is drawn dimmer than one inside it.")
                // Row L176: the volumes print more citations than they link. "See Document 105" is one with no link.
                + " " + String(localized: "seriesMaps.graph.export.links.unlinked",
                               defaultValue: "A citation printed without a link in the published volume is not drawn."),
            lensSentence(lens),
            artifactSentence(index, locale: locale),
        ] + (frame.map { [frameSentence($0, index: index, locale: locale)] } ?? [])
        // The ranks a figure names, which its plate states as its CSV does (row Copy-3).
        let namedRanks = labelledRanks.flatMap { $0.isEmpty ? nil : $0 }
            ?? labelledDocumentCount.flatMap { $0 > 0 ? Array(1...$0) : nil }
        if let labelledRanks, !labelledRanks.isEmpty {
            caveats.append(labelsSentence(ranks: labelledRanks, isScoped: scopedDocumentCount != nil, locale: locale))
            caveats.append(String(
                localized: "seriesMaps.graph.export.labels.placed",
                defaultValue: "A label sits above its document, or beside it if it would cover another label or document, joined to it by a line. Documents drawn on top of one another share a label, with their entries ordered by most cited."))
        } else if let labelledDocumentCount, labelledDocumentCount > 0 {
            caveats.append(labelsSentence(ranks: Array(1...labelledDocumentCount),
                                          isScoped: scopedDocumentCount != nil, locale: locale))
        }
        return AnalyticsProvenance(
            figureTitle: figureTitle ?? String(localized: "seriesMaps.graph.export.title",
                                               defaultValue: "The series’ cross-references"),
            axisLabel: String(localized: "seriesMaps.graph.export.axis",
                              defaultValue: "Documents and the editorial cross-references between them"),
            scopeLabel: scopeLabel,
            indexedVolumeCount: 0,
            appliesDocumentDating: false,
            countingUnit: String(localized: "seriesMaps.graph.export.unit", defaultValue: "Links"),
            // Each of the three is a figure's, and `nil` for a table.
            corpusStatement: graphCorpusStatement(
                index: index, scopedDocumentCount: scopedDocumentCount, scopeDescription: scopeDescription,
                isTable: labelledRanks == nil && labelledDocumentCount == nil && frame == nil, place: place,
                locale: locale),
            extraCaveats: caveats,
            sources: [.frusText, .appModel],
            plate: graphPlate(index: index, namedRanks: namedRanks,
                              scope: SemanticMapPlateScope.counted(plateScope, scopeLabel: scopeLabel,
                                                                   documents: scopedDocumentCount),
                              coloringLens: coloringLens, frame: frame, place: place, locale: locale))
    }

    /// The method's line on how much of the graph a figure shows (row L126, #2213), in the form the map's figure has
    /// taken since row L169 (``SemanticMapExport``'s frame line). A part gives its count of documents and its place on
    /// the layout's grid, by which two figures can be told to show the same part, and says the numbers do no more.
    ///
    /// - Parameters:
    ///   - frame: The figure's frame over the graph's layout.
    ///   - index: The bundled series maps' index.
    ///   - locale: The locale that groups the numbers.
    /// - Returns: The line.
    private static func frameSentence(_ frame: SemanticMapExport.FigureFrame, index: SeriesMapArtifacts.Index,
                                      locale: Locale) -> String {
        func number(_ value: Int) -> String { value.formatted(.number.locale(locale)) }
        guard !frame.inView.isWhole else {
            return String(localized: "seriesMaps.graph.export.frame.whole",
                          defaultValue: "Frame: the figure shows the whole graph.")
        }
        let visible = frame.camera.scale(aspect: SemanticMapExport.FigureFrame.aspect(of: frame.size))
        let shows = String(format: String(
            localized: "seriesMaps.graph.export.frame.part %@ %@",
            defaultValue: "Frame: the figure shows part of the graph, with %1$@ of its %2$@."),
            frame.documentsShown(locale: locale), CountCopy.documents(index.rowCount, locale: locale))
        // Three sentences after the first, joined into one line of the method.
        let place = String(format: String(
            localized: "seriesMaps.graph.export.frame.place %@ %@ %@ %@ %@ %@",
            defaultValue: "The figure is centered at %1$@ across and %2$@ up on the graph’s own grid, which runs from %3$@ to %4$@ each way. It is %5$@ units wide and %6$@ high. These numbers only record which part of the graph is shown."),
            number(Int(frame.camera.centre.x)), number(Int(frame.camera.centre.y)),
            number(-index.layout.gridExtent), number(index.layout.gridExtent),
            number(Int(visible.x * 2)), number(Int(visible.y * 2)))
        return shows + " " + place
    }

    /// The cross-references' short plate (row Copy-3; D1 and the owner's answer 287, whose text it is): what the figure
    /// covers and what its lines show, then how its documents are placed, what its labels name, and what its colors come
    /// from, in the chronology's own sentence (row L176, the owner's answer 831). A figure of part of the graph opens on
    /// that, with how many documents it shows (#2213, the owner's answer 567).
    ///
    /// **Under a scope the labels name the scope's most cited documents**, not the series', so their sentence leaves
    /// the second paragraph and follows the scope's own sentence, which says what the figure colors and labels.
    ///
    /// - Parameters:
    ///   - index: The bundled series maps' index.
    ///   - namedRanks: The ranks of the documents the figure labels, or `nil` for a figure that labels none.
    ///   - scope: The scope and its documents on the map, or `nil` for the whole series.
    ///   - coloringLens: The lens the figure is colored by, or `nil`.
    ///   - frame: The figure's frame, or `nil` for a host that gives none, whose figure is taken to show the whole graph.
    ///   - place: Where the host's volumes are, which the availability lens's fragment names (#2197).
    ///   - locale: The locale that groups the counts and writes the day.
    /// - Returns: The plate.
    static func graphPlate(index: SeriesMapArtifacts.Index, namedRanks: [Int]?, scope: (SemanticMapPlateScope, Int)?,
                           coloringLens: SemanticMapLens?, frame: SemanticMapExport.FigureFrame?,
                           place: LibraryPlace, locale: Locale) -> AnalyticsProvenance.Plate {
        let counted = AnalyticsProvenance.dayText(ofStamp: countedOn(index), locale: locale) ?? countedOn(index)
        let documents = CountCopy.documents(index.rowCount, locale: locale)
        let covers: String
        if let frame, !frame.inView.isWhole {
            covers = [
                String(format: String(
                    localized: "seriesMaps.graph.plate.covers.part %@ %@ %@",
                    defaultValue: "The figure shows part of the graph, with %1$@ of the %2$@ FRUS Explorer counted in the series on %3$@."),
                    frame.documentsShown(locale: locale), documents, counted),
                String(localized: "seriesMaps.graph.plate.lines",
                       defaultValue: "It draws lines to show the cross-references that are established in editorial annotation."),
            ].joined(separator: " ")
        } else {
            covers = String(format: String(
                localized: "seriesMaps.graph.plate.covers %@ %@",
                defaultValue: "The figure covers all %1$@ FRUS Explorer counted in the series on %2$@, and draws lines to show the cross-references between them that are established in editorial annotation."),
                documents, counted)
        }
        let labels = namedRanks.flatMap { ranks in
            ranks.isEmpty ? nil : plateLabelsSentence(ranks: ranks, isScoped: scope != nil, locale: locale)
        }
        var placement = [String(localized: "seriesMaps.graph.plate.position",
                                defaultValue: "Documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by citation density, so that linked documents pull each other together.")]
        var scopeSentences: [String] = []
        if case let (scope, count)? = scope {
            if count == 0 {
                scopeSentences = [SemanticMapPlateScope.insideQuotes(String(format: String(
                    localized: "seriesMaps.graph.plate.scope.none %@",
                    defaultValue: "None of the documents is %@, so this figure colors and labels none."),
                    scope.phrase(locale: locale)))]
            } else {
                scopeSentences = [graphScopeSentence(scope, count: count,
                                                     shown: frame?.inView.scopedDocumentCount ?? count,
                                                     showsLabels: labels != nil, locale: locale)]
                    + (labels.map { [$0] } ?? [])
            }
        } else if let labels {
            placement.append(labels)
        }
        if let coloringLens { placement.append(coloringLens.plateColorSentence(for: place)) }
        return AnalyticsProvenance.Plate(
            paragraphs: [
                [covers,
                 String(localized: "seriesMaps.graph.plate.links",
                        defaultValue: "Blue-gray lines show footnote references, while amber show in-text references (for example, those in editorial notes)."),
                ].joined(separator: " "),
                placement.joined(separator: " "),
            ],
            scope: scopeSentences,
            coloring: coloringLens?.plateColoring(for: place))
    }

    /// The scope's sentence on the graph's plate: what the figure colors and labels; and, where part of the scope lies
    /// outside the figure, how much of it is shown, or that none of it is (#2213, the owner's answer 567).
    ///
    /// A figure can show the scope's documents and none of their labels: zoomed in past the most cited, which are the
    /// ones a label names. It then says only what it colors, in the map's words (row L169, the owner's answer 728).
    ///
    /// - Parameters:
    ///   - scope: The scope.
    ///   - count: Its documents on the graph, at least one.
    ///   - shown: How many of them the figure shows.
    ///   - showsLabels: Whether the figure labels any document.
    ///   - locale: The locale that writes the scope's counts and days.
    /// - Returns: The sentence.
    private static func graphScopeSentence(_ scope: SemanticMapPlateScope, count: Int, shown: Int, showsLabels: Bool,
                                           locale: Locale) -> String {
        let documents = scope.documents(count, locale: locale)
        guard shown > 0 else {
            return SemanticMapPlateScope.insideQuotes(String(format: String(
                localized: "seriesMaps.graph.plate.scope.outside %@",
                defaultValue: "This figure does not show the %@, so it colors and labels none."), documents))
        }
        guard showsLabels else {
            return SemanticMapExport.colorsSentence(documents, count: count, shown: shown, locale: locale)
        }
        guard shown < count else {
            return SemanticMapPlateScope.insideQuotes(String(format: String(
                localized: "seriesMaps.graph.plate.scope %@",
                defaultValue: "This figure only colors and labels the %@."), documents))
        }
        return SemanticMapPlateScope.insideQuotes(String(format: String(
            localized: "seriesMaps.graph.plate.scope.part %@ %@",
            defaultValue: "This figure only colors and labels the %1$@, and shows %2$@ of them."),
            documents, shown.formatted(.number.locale(locale))))
    }

    /// What a figure's labels name, in the plate's words (row Copy-3, the owner's answer 287): the most cited across the
    /// series; under a scope, the most cited of its documents, in the sentences that follow the scope's ("these
    /// documents"); and, where they are not the first ranks, that they are the most cited that fit and which ranks they
    /// are, as ``labelsSentence(ranks:locale:)`` says them for the CSV with the rule for where a label goes. Under a
    /// scope a second sentence says that a document's citations are counted from the whole series (row Copy-4, the
    /// owner's answer 304): "ranked … by citations across the series" read as a rank in the whole series.
    ///
    /// - Parameters:
    ///   - ranks: The ranks named, from 1, in any order.
    ///   - isScoped: Whether a scope is applied.
    ///   - locale: The locale that writes the numbers and joins the list.
    /// - Returns: The sentence.
    static func plateLabelsSentence(ranks: [Int], isScoped: Bool, locale: Locale) -> String {
        let ranks = Array(Set(ranks)).sorted()
        let count = ranks.count.formatted(.number.locale(locale))
        let list = ranks.map { $0.formatted(.number.locale(locale)) }.formatted(.list(type: .and).locale(locale))
        let isFromTheFirst = ranks == Array(1...max(1, ranks.count))
        switch (isScoped, isFromTheFirst, ranks.count == 1) {
        case (false, true, true):
            return String(localized: "seriesMaps.graph.plate.labels.whole.one",
                          defaultValue: "A text label identifies the document most cited across the series.")
        case (false, true, false):
            return String(format: String(localized: "seriesMaps.graph.plate.labels.whole %@",
                                         defaultValue: "Text labels identify the %@ most cited across the series."),
                          CountCopy.documents(ranks.count, locale: locale))
        case (false, false, true):
            return String(format: String(localized: "seriesMaps.graph.plate.labels.whole.rank %@",
                                         defaultValue: "A text label identifies the most cited document that fits, ranked %@ by citations across the series."),
                          list)
        case (false, false, false):
            return String(format: String(localized: "seriesMaps.graph.plate.labels.whole.ranks %@",
                                         defaultValue: "Text labels identify the most cited documents that fit, ranked %@ by citations across the series."),
                          list)
        case (true, true, true):
            return String(localized: "seriesMaps.graph.plate.labels.one",
                          defaultValue: "A text label identifies the most cited of these documents. Its citations are counted from the whole series, not only from these documents.")
        case (true, true, false):
            return String(format: String(localized: "seriesMaps.graph.plate.labels %@",
                                         defaultValue: "Text labels identify the %@ most cited of these documents. Their citations are counted from the whole series, not only from these documents."),
                          count)
        case (true, false, true):
            return String(format: String(localized: "seriesMaps.graph.plate.labels.rank %@",
                                         defaultValue: "A text label identifies the most cited of these documents whose label fits: the one ranked %@. Its citations are counted from the whole series, not only from these documents."),
                          list)
        case (true, false, false):
            return String(format: String(localized: "seriesMaps.graph.plate.labels.ranks %@",
                                         defaultValue: "Text labels identify the most cited of these documents whose labels fit: those ranked %@. Their citations are counted from the whole series, not only from these documents."),
                          list)
        }
    }

    /// What a figure's labels name (row L93, the sitting's A2): the 10 most cited where they are the first ranks without a
    /// gap, and otherwise how many, and which ranks. Until L93 a figure said "the 3 most cited" while its three labels
    /// named ranks 1, 2 and 5. Under a scope a rank is among the scope's documents, by citations from anywhere in the
    /// series (row Copy-4, the owner's answer 304): "ranked 5 from anywhere in the series" read as a rank in the whole
    /// series. A figure of the whole series said "in the scope" as well until row L176 (the owner's answer 831).
    ///
    /// - Parameters:
    ///   - ranks: The ranks named, from 1, in any order.
    ///   - isScoped: Whether a scope is applied.
    ///   - locale: The locale that writes the numbers and joins the list.
    /// - Returns: The sentence.
    static func labelsSentence(ranks: [Int], isScoped: Bool, locale: Locale) -> String {
        let ranks = Array(Set(ranks)).sorted()
        let count = ranks.count.formatted(.number.locale(locale))
        let list = ranks.map { $0.formatted(.number.locale(locale)) }.formatted(.list(type: .and).locale(locale))
        let most = SeriesGraph.labelledDocumentLimit.formatted(.number.locale(locale))
        let isFromTheFirst = ranks == Array(1...max(1, ranks.count))
        switch (isScoped, isFromTheFirst, ranks.count == 1) {
        case (false, true, true):
            return String(localized: "seriesMaps.graph.export.labels.whole.one",
                          defaultValue: "A label names the document most cited in the series, by the name historians use or by its short form volume and id.")
        case (false, true, false):
            return String(format: String(
                localized: "seriesMaps.graph.export.labels.whole %@",
                defaultValue: "Labels name the %@ documents most cited in the series, each by the name historians use or by its short form volume and id."),
                count)
        case (false, false, true):
            return String(format: String(
                localized: "seriesMaps.graph.export.labels.whole.rank %@ %@",
                defaultValue: "A label names one of the %1$@ documents most cited in the series: the one ranked %2$@. The others are left out where a label would cover another label or a document, or where a document lies outside the frame. It names its document by the name historians use or by its short form volume and id."),
                most, list)
        case (false, false, false):
            return String(format: String(
                localized: "seriesMaps.graph.export.labels.whole.ranks %@ %@ %@",
                defaultValue: "Labels name %1$@ of the %2$@ documents most cited in the series: those ranked %3$@. The others are left out where a label would cover another label or a document, or where a document lies outside the frame. They name each document by the name historians use or by its short form volume and id."),
                count, most, list)
        case (true, true, true):
            return String(localized: "seriesMaps.graph.export.labels.one",
                          defaultValue: "A label names the document in the scope most cited from anywhere in the series, by the name historians use or by its short form volume and id.")
        case (true, true, false):
            return String(format: String(
                localized: "seriesMaps.graph.export.labels %@",
                defaultValue: "Labels name the %@ documents in the scope most cited from anywhere in the series, each by the name historians use or by its short form volume and id."),
                count)
        case (true, false, true):
            return String(format: String(
                localized: "seriesMaps.graph.export.labels.rank %@",
                defaultValue: "A label names one of the scope’s documents: the one ranked %@ among them by its citations from anywhere in the series. The others are left out where a label would cover another label or a document, or where a document lies outside the frame. It names its document by the name historians use or by its short form volume and id."),
                list)
        case (true, false, false):
            return String(format: String(
                localized: "seriesMaps.graph.export.labels.ranks %@ %@",
                defaultValue: "Labels name %1$@ of the scope’s documents: those ranked %2$@ among them by their citations from anywhere in the series. The others are left out where a label would cover another label or a document, or where a document lies outside the frame. They name each document by the name historians use or by its short form volume and id."),
                count, list)
        }
    }

    // MARK: - The headers (row L93)

    /// The line under the chronology's title in the window's header (rows L93 and L176, the owner's answers 146 and 831):
    /// which documents it draws, and where. The counts are in the line under the timeline (``chronologySummary``), which
    /// counts the 420 documents of the years before 1860 as well; this line gave the spans' count and said that every
    /// document was drawn.
    public static var chronologySource: String {
        String(format: String(localized: "seriesMaps.header.chronology.source %@",
                              defaultValue: "Each document is on the day the editors dated it, if that’s a single day from %@ on."),
               String(SeriesChronology.firstDecade))
    }

    /// The line under the cross-references' title in the window's header (rows L93 and L176, the owner's answers 146 and
    /// 831): what a line joins, and which citations have none. The counts are in the line under the graph
    /// (``graphSummary``).
    ///
    /// It said "every citation the editors printed from one document to another". The graph has the ones that are links in
    /// the published volumes, and a volume prints some with no link: `frus1961-63v08`'s "See Document 105".
    public static var graphSource: String {
        String(localized: "seriesMaps.header.graph.source",
               defaultValue: "Each line joins a document to another that it cites, where the citation is a link in the published volume. A citation printed without a link isn’t drawn.")
    }

    /// The corpus sentence both exports open with: the whole series from the bundle, on the day the semantic map counted
    /// it (row Copy-3; decision 566). On a server (#2197), which holds every volume it serves, a volume is on it or not,
    /// and none is downloaded.
    private static func corpusSentence(index: SeriesMapArtifacts.Index, place: LibraryPlace, locale: Locale) -> String {
        let counted = countedOn(index)
        let sentence = switch place {
        case .device: String(localized: "seriesMaps.export.corpus.counted %@ %@",
                             defaultValue: "Corpus: the series maps cover the %1$@ FRUS Explorer counted in the published series on %2$@, as the semantic map does. They are drawn whether or not a volume has been downloaded.")
        case .server: String(localized: "seriesMaps.export.corpus.counted.server %@ %@",
                             defaultValue: "Corpus: the series maps cover the %1$@ FRUS Explorer counted in the published series on %2$@, as the semantic map does. They are drawn whether or not a volume is on this server.")
        }
        return String(format: sentence,
            CountCopy.documents(index.rowCount, locale: locale),
            AnalyticsProvenance.dayText(ofStamp: counted, locale: locale) ?? counted)
    }

    /// The chronology's corpus statement: the corpus, and the scope, whose count is said once.
    ///
    /// It may say that every count is taken inside the scope, because every count is: the chronology over a scope places,
    /// counts and leaves out the scope's documents alone (``SeriesChronology``).
    private static func chronologyCorpusStatement(index: SeriesMapArtifacts.Index, scopedDocumentCount: Int?,
                                                  scopeDescription: String?, place: LibraryPlace,
                                                  locale: Locale) -> String {
        let whole = corpusSentence(index: index, place: place, locale: locale)
        guard let scopedDocumentCount else { return whole }
        // A scope's own sentence counts its documents (L77, L97), so the statement before it does not (row Copy-3).
        if let scopeDescription {
            return whole + " " + SemanticMapExport.scopedDescribedSentence + " " + scopeDescription
        }
        return whole + " " + String(format: String(
            localized: "seriesMaps.export.scoped %@",
            defaultValue: "The current scope covers %@ of them; every count in this export is taken inside that scope."),
            scopedDocumentCount.formatted(.number.locale(locale)))
    }

    /// The graph's corpus statement: the corpus, and the scope, whose count is said once (row L126).
    ///
    /// **It says no count is inside the scope that isn't.** A document's citations are counted from the whole series,
    /// under a scope too: the table's *Cited by*, and the number under a figure's label. Until L126 the table and the
    /// figure both said that every count was taken inside the scope. A table, whose rows are those counts, says where they
    /// come from, in the owner's words for a figure's labels (answer 304, decision 627). A figure says it in its lines on
    /// its labels (``labelsSentence(ranks:locale:)``), so its scope's count stands alone here, and where the scope's own
    /// sentence counts the documents (L77, L97) nothing is left to say before it.
    ///
    /// - Parameters:
    ///   - index: The bundled series maps' index.
    ///   - scopedDocumentCount: Documents in the scope, or `nil` with no scope.
    ///   - scopeDescription: The scope's own sentence, or `nil` for a scope of volumes.
    ///   - isTable: Whether the statement is the most-cited table's, or a figure's.
    ///   - place: Where the host's volumes are (#2197).
    ///   - locale: The locale that groups the counts.
    /// - Returns: The statement.
    private static func graphCorpusStatement(index: SeriesMapArtifacts.Index, scopedDocumentCount: Int?,
                                             scopeDescription: String?, isTable: Bool, place: LibraryPlace,
                                             locale: Locale) -> String {
        let whole = corpusSentence(index: index, place: place, locale: locale)
        guard let scopedDocumentCount else { return whole }
        if let scopeDescription {
            let sentences = isTable ? [whole, String(
                localized: "seriesMaps.graph.export.scoped.table.described",
                defaultValue: "This table lists the most cited documents in the current scope. Their citations are counted from the whole series, not only from these documents."),
                scopeDescription] : [whole, scopeDescription]
            return sentences.joined(separator: " ")
        }
        let count = scopedDocumentCount.formatted(.number.locale(locale))
        guard isTable else {
            return whole + " " + String(format: String(
                localized: "seriesMaps.graph.export.scoped %@",
                defaultValue: "The current scope covers %@ of them."), count)
        }
        return whole + " " + String(format: String(
            localized: "seriesMaps.graph.export.scoped.table %@",
            defaultValue: "The current scope covers %@ of them, and this table lists the most cited of those. Their citations are counted from the whole series, not only from these documents."),
            count)
    }

    /// The colour lens's sentence.
    private static func lensSentence(_ lens: String) -> String {
        String(format: String(
            localized: "seriesMaps.export.lens %@",
            defaultValue: "Color lens in effect when this export was taken: %@, the semantic map’s. The lens changes only how the documents are colored."),
            lens)
    }

    /// The files' own sentence: when they were made, from what, and in which order (the owner's wording in row *1.1's
    /// copy pass*, answer 387, with the day month first and no commit or digest, which the reader can't use). It says
    /// the volumes are those published on the files' day, so a run reads the Office's newest commit on that day, and
    /// the index's `corpusCommit` names it. `SeriesMapsGenerator`'s entry in `Planning/Generators-Runbook.md` says
    /// what a regeneration owes the sentence.
    ///
    /// - Parameters:
    ///   - index: The series maps' index.
    ///   - locale: The locale the day is written in.
    /// - Returns: The sentence.
    private static func artifactSentence(_ index: SeriesMapArtifacts.Index, locale: Locale) -> String {
        String(format: String(
            localized: "seriesMaps.export.artifact.v2 %@",
            defaultValue: "Files: made on %@, from the FRUS volumes as published that day, with the documents in the semantic map’s order."),
            AnalyticsProvenance.dayText(ofStamp: index.generated, locale: locale) ?? index.generated)
    }

    /// A day's number from its ISO form, "1991-11-20".
    private static func dayNumber(_ iso: String) -> Int32? {
        let parts = iso.split(separator: "-")
        guard parts.count == 3, let year = Int(parts[0]), let month = Int(parts[1]), let day = Int(parts[2]) else {
            return nil
        }
        return SeriesMapArtifacts.day(year: year, month: month, day: day)
    }

    // MARK: - Tables

    /// The chronology as a table, a row a decade: its documents, its densest month and its busiest
    /// day or days.
    /// - Parameters:
    ///   - chronology: The chronology exported.
    ///   - locale: The locale that names the months and days.
    /// - Returns: The table.
    public static func chronologyTable(_ chronology: SeriesChronology,
                                       locale: Locale = .autoupdatingCurrent) -> ChartInspectorData {
        let columns = [
            String(localized: "seriesMaps.chronology.column.decade", defaultValue: "Decade"),
            String(localized: "seriesMaps.chronology.column.documents", defaultValue: "Documents"),
            String(localized: "seriesMaps.chronology.column.month", defaultValue: "Densest month"),
            String(localized: "seriesMaps.chronology.column.monthDocuments", defaultValue: "Its documents"),
            String(localized: "seriesMaps.chronology.column.days", defaultValue: "Busiest day"),
            String(localized: "seriesMaps.chronology.column.dayDocuments", defaultValue: "Its documents"),
        ]
        let rows = chronology.rows.map { row -> [String] in
            [
                String(row.decade),
                String(row.documents),
                row.densestMonth.map { String(format: "%04d-%02d", $0.year, $0.month) } ?? "",
                row.densestMonth.map { String($0.documents) } ?? "",
                row.busiestDays.map(SeriesMapArtifacts.isoDay).joined(separator: " "),
                row.busiestDays.isEmpty ? "" : String(row.busiestDayDocuments),
            ]
        }
        return ChartInspectorData(
            id: "seriesMaps.chronology",
            title: String(localized: "seriesMaps.chronology.table.title",
                          defaultValue: "The series’ chronology, by decade"),
            columns: columns,
            rowCells: rows)
    }

    /// The most-cited documents as a table, most cited first: each by its volume and its id, and by the name historians use
    /// where it has one (row L189, the owner's answer 760).
    /// - Parameters:
    ///   - rows: The documents' rows, ``SeriesGraph/mostCited(citedBy:scope:limit:)``.
    ///   - citedBy: ``SeriesGraph/citedBy(links:)``.
    ///   - document: A row's volume and document ids, or `nil` for a row the index cannot name.
    ///   - volumeTitle: A volume's title, when the host knows it.
    /// - Returns: The table.
    public static func mostCitedTable(rows: [Int], citedBy: [UInt32],
                                      document: (Int) -> (volumeID: String, documentID: String)?,
                                      volumeTitle: (String) -> String?) -> ChartInspectorData {
        let columns = [
            String(localized: "seriesMaps.graph.column.rank", defaultValue: "Rank"),
            String(localized: "seriesMaps.graph.column.volume", defaultValue: "Volume"),
            String(localized: "seriesMaps.graph.column.document", defaultValue: "Document"),
            String(localized: "seriesMaps.graph.column.name", defaultValue: "Name"),
            String(localized: "seriesMaps.graph.column.known", defaultValue: "Known as"),
            String(localized: "seriesMaps.graph.column.citedBy", defaultValue: "Cited by"),
        ]
        let cells = rows.enumerated().compactMap { rank, row -> [String]? in
            guard let ids = document(row), row < citedBy.count else { return nil }
            return [String(rank + 1), ids.volumeID, ids.documentID,
                    documentName(volumeTitle: volumeTitle(ids.volumeID), volumeID: ids.volumeID,
                                 documentID: ids.documentID),
                    SeriesDocumentNames.name(volumeID: ids.volumeID, documentID: ids.documentID)?.title ?? "",
                    String(citedBy[row])]
        }
        return ChartInspectorData(
            id: "seriesMaps.graph.mostCited",
            title: String(localized: "seriesMaps.graph.table.title",
                          defaultValue: "The series’ most-cited documents"),
            columns: columns,
            rowCells: cells)
    }
}
