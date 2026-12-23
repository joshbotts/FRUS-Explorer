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

// MARK: - CrossReferenceAnalyticsExport

/// The methods statement Cross-Reference Analytics stamps on each chart's export, and the caveats two of its charts
/// add: the heat matrix's selection and axes, and the landmarks' score.
///
/// The view passes each chart's title and axis label, which it names on screen, and what its screen holds: the
/// unresolvable references its index excluded, the scope, the volumes indexed and the year range.
///
/// Version history:
///   1.0 — 2026-12-05 (row Copy-1b): moved out of `CrossReferenceAnalyticsView` (`crossRefProvenance`,
///          `matrixCaveats` and the landmarks' score caveat) into FRUSCoreKit, public, so the export proofs call the
///          builder the view calls (the owner's answer 232); the excluded count is grouped in a locale a host passes,
///          the reader's own by default
///   1.1 — 2026-12-06 (row L118, the owner's answer 237): takes the device's volumes set against the catalog
///          (`AnalyticsProvenance.IndexedVolumes`) where it took their count, so the corpus caveat says the counts
///          cover the whole series on a device that has indexed every cataloged volume
///   1.2 — 2026-12-06 (row L118, the owner's answer 263, "Date online check"): passes what the device's volumes
///          cover of the series (`AnalyticsProvenance.IndexedVolumes.coverage`), so the corpus caveat claims the whole
///          series only with the day the app checked it online, and otherwise names the volumes this version offers
///   1.3 — 2026-12-08 (row Copy-5; D1): the ranking's, the distribution's and the matrix's figures print a short
///          plate (`Figure`, `plate(...)`) in place of the method block, which the CSV keeps
///   1.4 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
///   1.5 — 2026-12-21 (row L169, the owner's answer 738): a figure's scope line gives a name that ends in a period no
///          second one
///   1.6 — 2026-12-23 (row L176, the owner's answer 838): a statement says what its own chart counts (``Population``),
///          with the references to no one document that a document chart leaves out, and names the years only once they
///          are narrowed
public enum CrossReferenceAnalyticsExport {

    /// What a chart counts, which its statement says.
    public enum Population: Sendable, Equatable {
        /// References from one document to another, in the same volume or a different one: the ranking's, the
        /// distribution's and the landmarks'. `unmatched` more point to a page, a chapter or a whole volume, which the
        /// index can match to no one document (`CrossReferenceStore.referencesToNoDocumentCount`).
        case documents(unmatched: Int)
        /// Every reference from one volume to another: the heat matrix's.
        case volumes
    }

    /// Which of Cross-Reference Analytics' three figures a statement is printed under, with what its short plate says
    /// of it (row Copy-5). The landmarks' export is a CSV alone and passes none.
    public enum Figure: Sendable, Equatable {
        /// Most-Referenced Documents: a bar for each document, the longest first.
        case ranking
        /// References per Document: documents grouped by the references that point to them, with a second bar for the
        /// references they make when the screen shows it.
        case distribution(showsOutbound: Bool)
        /// The volume citation heat matrix, over the `volumes` it shows.
        case matrix(volumes: Int)
    }

    /// The methods statement for a Cross-Reference Analytics export.
    ///
    /// Always discloses the unresolvable-reference exclusion: on screen that caption appears only when the count is
    /// non-zero, but "none were excluded" is itself a fact a reader needs.
    ///
    /// - Parameters:
    ///   - figureTitle: The chart's title.
    ///   - axisLabel: What the chart is ranked or grouped by.
    ///   - population: What the chart counts.
    ///   - excludedCount: The cross-references excluded because they point to a document, page or volume not in the
    ///     corpus, over the scope and the year range.
    ///   - scopeLabel: The scope the counts are narrowed to, or `nil` for the whole index.
    ///   - indexedVolumes: The volumes indexed on the device, set against the series as the host last checked it:
    ///     the corpus caveat names their count, or says they cover the whole series as checked online, with the
    ///     reader's day of the check, or every volume this version offers when the host has not checked (row L118).
    ///   - yearRange: The years the counts are narrowed to, or `nil` where they aren't: every reference counts then,
    ///     whether or not the document that makes it has a date.
    ///   - extra: Any further chart-specific caveats.
    ///   - locale: The locale that groups the counts; the reader's own unless a host passes one.
    ///   - figure: The figure the statement is printed under, whose short plate it carries, or `nil` for a CSV alone.
    ///   - timeZone: The reader's time zone, in which the short plate names the day of an online check.
    /// - Returns: The provenance to stamp on the export.
    public static func provenance(figureTitle: String, axisLabel: String, counting population: Population,
                                  excludedCount: Int, scopeLabel: String?,
                                  indexedVolumes: AnalyticsProvenance.IndexedVolumes, yearRange: ClosedRange<Int>?,
                                  extra: [String] = [],
                                  locale: Locale = .autoupdatingCurrent, figure: Figure? = nil,
                                  timeZone: TimeZone = .autoupdatingCurrent) -> AnalyticsProvenance {
        // #1374 review, round 1: the hedged "cross-reference(s) are" went through a `%lld`, so a
        // large count printed ungrouped; the verb agrees with the count, so each form is a sentence.
        let excluded = CountCopy.phrase(
            excludedCount,
            one: String(localized: "crossRefAnalytics.export.caveat.excluded.one",
                        defaultValue: "Unresolvable references: %@ cross-reference in the printed volumes is left out, because it points to a document, page, or volume these volumes do not hold."),
            many: String(localized: "crossRefAnalytics.export.caveat.excluded.many",
                         defaultValue: "Unresolvable references: %@ cross-references in the printed volumes are left out, because they point to a document, page, or volume these volumes do not hold."),
            locale: locale)
        var statement = AnalyticsProvenance(
            figureTitle: figureTitle,
            axisLabel: axisLabel,
            scopeLabel: scopeLabel,
            indexedVolumeCount: indexedVolumes.count,
            seriesCoverage: indexedVolumes.coverage,
            yearRange: yearRange,
            // Cross-reference dating is an inner join with `date_iso IS NOT NULL` — dated documents
            // only, no volume-start-year fallback. Same defaulted-to-true bug as the Person export:
            // these CSVs have been describing a fallback that never ran.
            appliesDocumentDating: false,
            valueMode: nil,
            extraCaveats: [excluded, populationCaveat(population, locale: locale)] + extra,
            // Row Copy-5 (D1): the short plate a figure prints in place of the method, which the CSV keeps.
            plate: figure.map { plate(for: $0, counting: population, excludedCount: excludedCount, scopeLabel: scopeLabel,
                                      isDated: yearRange != nil, indexedVolumes: indexedVolumes, locale: locale,
                                      timeZone: timeZone) }
        )
        if yearRange == nil {
            statement.everyYear = String(localized: "crossRefAnalytics.export.range.every",
                                         defaultValue: "every year, and documents with no date")
        }
        return statement
    }

    /// What a chart counts, for its CSV, with how many references a document chart leaves out when there are any.
    private static func populationCaveat(_ population: Population, locale: Locale) -> String {
        switch population {
        case .volumes:
            return String(localized: "crossRefAnalytics.export.caveat.population.volumes",
                          defaultValue: "Population: this table counts every reference from one volume to another, and leaves out references within a volume.")
        case let .documents(unmatched):
            let counted = String(localized: "crossRefAnalytics.export.caveat.population.documents",
                                 defaultValue: "Population: this table counts references from one document to another, in the same volume or a different one.")
            guard unmatched > 0 else { return counted }
            return counted + " " + CountCopy.phrase(
                unmatched,
                one: String(localized: "crossRefAnalytics.export.caveat.unmatched.one",
                            defaultValue: "It leaves out %@ that points to a page, a chapter, or a whole volume, which FRUS Explorer could not match to one document."),
                many: String(localized: "crossRefAnalytics.export.caveat.unmatched.many",
                             defaultValue: "It leaves out %@ that point to a page, a chapter, or a whole volume, which FRUS Explorer could not match to one document."),
                locale: locale)
        }
    }

    /// The short plate under one of Cross-Reference Analytics' figures (row Copy-5; D1, written to the guide).
    ///
    /// The first paragraph says what the figure counts, in the volumes the corpus line names, and how to read its bars
    /// or its cells. The second says which references count: where the years are narrowed, those made in a document dated
    /// within them (the year is the citing document's, as the store filters it), and not the ones that point to what these
    /// volumes don't hold, nor, for a chart of documents, those that name no one document. It gives each count left out.
    /// A scope adds what the figure counts of it.
    static func plate(for figure: Figure, counting population: Population, excludedCount: Int, scopeLabel: String?,
                      isDated: Bool, indexedVolumes: AnalyticsProvenance.IndexedVolumes, locale: Locale,
                      timeZone: TimeZone) -> AnalyticsProvenance.Plate {
        let volumes = AnalyticsProvenance.plateVolumes(indexedVolumes, locale: locale, timeZone: timeZone)
        var reading: [String]
        switch figure {
        case .ranking:
            reading = [
                String(format: String(localized: "crossRefAnalytics.plate.ranking %@",
                                      defaultValue: "The figure ranks the documents that the editors’ cross-references point to most often, counting the references %@."),
                       volumes),
                String(localized: "crossRefAnalytics.plate.ranking.bars",
                       defaultValue: "Each bar’s length is the number of those references that point to the document."),
            ]
        case let .distribution(showsOutbound):
            reading = [
                String(format: String(localized: "crossRefAnalytics.plate.distribution %@",
                                      defaultValue: "The figure groups documents by how many of the editors’ cross-references point to them, counting the references %@."),
                       volumes),
                String(localized: "crossRefAnalytics.plate.distribution.bars",
                       defaultValue: "Each bar is one such group. Its height is the number of documents in the group."),
            ]
            if showsOutbound {
                reading.append(String(localized: "crossRefAnalytics.plate.distribution.outbound",
                                      defaultValue: "A second bar in each group counts documents by the references they make, as the legend shows."))
            }
        case let .matrix(count):
            reading = [
                String(format: String(localized: "crossRefAnalytics.plate.matrix %@ %@",
                                      defaultValue: "The figure counts the cross-references from one volume to another %1$@, for the %2$@ with the most references in and out."),
                       volumes, CountCopy.volumes(count, locale: locale)),
                String(localized: "crossRefAnalytics.plate.matrix.grid",
                       defaultValue: "Rows are the citing volumes, and columns the volumes they cite."),
                String(localized: "crossRefAnalytics.plate.matrix.cells",
                       defaultValue: "A cell’s number counts the row volume’s references to the column volume. Darker cells hold more."),
                String(localized: "crossRefAnalytics.plate.matrix.diagonal",
                       defaultValue: "Same-volume references are left out, so the diagonal is gray."),
            ]
        }
        // The dates are read only once the years are narrowed, so until then the figure prints no years and says nothing of
        // them (row L176). A count of references left out is said only when there is one. The figure is the subject, so the
        // sentence doesn't open on the count's digits (rule 19, row *1.1's copy pass*, answer 400).
        let making = (isDated ? [
            String(localized: "crossRefAnalytics.plate.dated",
                   defaultValue: "A reference counts when the document that makes it is dated within the years shown."),
        ] : []) + (excludedCount == 0 ? [] : [
            CountCopy.phrase(
                excludedCount,
                one: String(localized: "crossRefAnalytics.plate.excluded.one",
                            defaultValue: "The figure leaves out %@ reference that points to a document, page, or volume these volumes do not hold."),
                many: String(localized: "crossRefAnalytics.plate.excluded.many",
                             defaultValue: "The figure leaves out %@ references that point to a document, page, or volume these volumes do not hold."),
                locale: locale),
        ]) + unmatchedSentence(population, followsAnother: excludedCount > 0, locale: locale)
        let scope = scopeLabel.flatMap { $0.isEmpty ? nil : $0 }.map {
            // A name that ends in a period takes no second one (the owner's answer 738).
            [SemanticMapPlateScope.insideQuotes(String(format: String(
                localized: "crossRefAnalytics.plate.scope %@",
                defaultValue: "This figure only counts the references in “%@”."), $0))]
        } ?? []
        return AnalyticsProvenance.Plate(paragraphs: [reading.joined(separator: " "), making.joined(separator: " ")]
                                             .filter { !$0.isEmpty },
                                         scope: scope)
    }

    /// How many references a figure of documents leaves out because they name no one document, or nothing where there are
    /// none, or for the heat matrix, which counts them.
    ///
    /// - Parameter followsAnother: Whether the sentence on the references these volumes don't hold comes before it, which
    ///   it then continues ("It also leaves out …").
    private static func unmatchedSentence(_ population: Population, followsAnother: Bool, locale: Locale) -> [String] {
        guard case let .documents(unmatched) = population, unmatched > 0 else { return [] }
        return [followsAnother
            ? CountCopy.phrase(unmatched,
                               one: String(localized: "crossRefAnalytics.plate.unmatched.also.one",
                                           defaultValue: "It also leaves out %@ that points to a page, a chapter, or a whole volume, not to one document."),
                               many: String(localized: "crossRefAnalytics.plate.unmatched.also.many",
                                            defaultValue: "It also leaves out %@ that point to a page, a chapter, or a whole volume, not to one document."),
                               locale: locale)
            : CountCopy.phrase(unmatched,
                               one: String(localized: "crossRefAnalytics.plate.unmatched.one",
                                           defaultValue: "The figure leaves out %@ reference that points to a page, a chapter, or a whole volume, not to one document."),
                               many: String(localized: "crossRefAnalytics.plate.unmatched.many",
                                            defaultValue: "The figure leaves out %@ references that point to a page, a chapter, or a whole volume, not to one document."),
                               locale: locale)]
    }

    /// The caveats every heat-matrix export carries, CSV and figure alike.
    ///
    /// Shared rather than duplicated because the two artifacts represent the same selection differently — the CSV is
    /// an edge list that simply omits zero pairs, the figure draws the full grid and leaves them blank — and a reader
    /// holding both must not be told two different things. Only `csvPreambleLines` renders these today; the figure's
    /// caption strip is deliberately two lines and points at the CSV for the rest.
    ///
    /// - Parameter volumeLimit: How many volumes the matrix covers: those with the most references in and out.
    /// - Returns: The selection caveat, then the axes caveat.
    public static func matrixCaveats(volumeLimit: Int) -> [String] {
        [
            CountCopy.phrase(volumeLimit,
                             one: String(localized: "crossRefAnalytics.export.caveat.matrixLimit.one",
                                         defaultValue: "Selection: the matrix covers the %@ volume with the most references in and out. The CSV lists only pairs with at least one reference between them. The figure draws the whole grid and leaves the rest of the cells blank."),
                             many: String(localized: "crossRefAnalytics.export.caveat.matrixLimit.many",
                                          defaultValue: "Selection: the matrix covers the %@ volumes with the most references in and out. The CSV lists only pairs with at least one reference between them. The figure draws the whole grid and leaves the rest of the cells blank.")),
            String(localized: "crossRefAnalytics.export.caveat.matrixAxes",
                   defaultValue: "Axes: rows cite columns. In the figure the column headings are abbreviated volume codes and the row labels are shortened descriptive labels; both volumes’ full titles appear in this CSV.")
        ]
    }

    /// The caveat the landmarks' export carries: what its PageRank score measures, and what it does not claim.
    public static var pageRankCaveat: String {
        String(localized: "crossRefAnalytics.export.caveat.pageRank",
               defaultValue: "Score: PageRank over the citations FRUS Explorer could match, a structural measure of how often a document is cited by other well-cited documents. It is a measure of editorial handling, not a claim of historical importance.")
    }
}
