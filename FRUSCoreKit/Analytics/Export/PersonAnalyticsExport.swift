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

// MARK: - PersonAnalyticsExport

/// The methods statement Person Analytics stamps on each chart's export.
///
/// The view passes each chart's title, the period grain and value mode it shows, and what its screen holds: the scope,
/// the volumes indexed and the year range.
///
/// Version history:
///   1.0 — 2026-12-05 (row Copy-1b): moved out of `PersonAnalyticsView` (`personProvenance` and
///          `decadeShareCaveat`) into FRUSCoreKit, public, so the export proofs call the builder the view calls (the
///          owner's answer 232)
///   1.1 — 2026-12-06 (row L118, the owner's answer 237): takes the device's volumes set against the catalog
///          (`AnalyticsProvenance.IndexedVolumes`) where it took their count, so the corpus caveat says the counts
///          cover the whole series on a device that has indexed every cataloged volume
///   1.2 — 2026-12-06 (row L118, the owner's answer 263, "Date online check"): passes what the device's volumes
///          cover of the series (`AnalyticsProvenance.IndexedVolumes.coverage`), so the corpus caveat claims the whole
///          series only with the day the app checked it online, and otherwise names the volumes this version offers
///   1.3 — 2026-12-08 (row Copy-5; D1): the ranking's and the trajectories' figures print a short plate (`Figure`,
///          `plate(...)`) in place of the method block, which the CSV keeps
///   1.4 — 2026-12-21 (row L169, the owner's answer 738): a figure's scope line gives a name that ends in a period no
///          second one
///   1.5 — 2026-12-23 (row L176, the owner's answer 838): says that few volumes tag people for the years before 1952,
///          where the years reach back that far; `decadeShareCaveat` is gone, since a decade's share is its own now and
///          the table's columns give it. A chart by decade whose years cut one says that it counts whole decades
///          (`decadesAreCut`)
///   1.6 — 2026-12-29 (row L206, the owner's answers 954, 960 and 961): a share is of the dated documents in volumes whose
///          editors tagged people, and the trajectories' table and figure say so. For the years before 1952 a chart of
///          shares says that one can rest on a volume or two, in place of saying that people are undercounted, and that a
///          year with fewer than 15 such documents has none, where one was left out
///   1.7 — 2026-12-30 (row L194, the owner's answer 1022): ``entryAddresses(of:people:structures:)``, for the last column of
///          the two tables, and the statement says what that column gives. The relationship's statement no longer speaks of a
///          column that its table hasn't
///   1.8 — 2026-12-30 (row L210): ``entryAddresses(of:people:structures:)`` throws where the index can't be read, and gave no
///          addresses, so that a table was saved with its last column empty
public enum PersonAnalyticsExport {

    /// Which of Person Analytics' two charts a statement is of, with what it says of that chart. Its picture and its table
    /// pass the same one, so the two can't say different things. The relationship's export is a CSV alone and passes none.
    public enum Figure: Sendable, Equatable {
        /// Most-Mentioned People: a bar for each person, the longest first.
        case ranking
        /// Mention Trajectories: a line for each person chosen, by year or by decade, as counts or as shares of the
        /// period's dated documents in volumes whose editors tagged people. `leavesOutShares` is whether someone chosen is
        /// named in a period with too few of those documents for a share (`PersonAnalyticsMath.leavesOutShares`), which a
        /// chart of shares then says.
        case trajectories(byDecade: Bool, isNormalized: Bool, leavesOutShares: Bool = false)
    }

    /// The methods statement for a Person Analytics export.
    ///
    /// Carries the caveat that distinguishes this view from Corpus Analytics: it counts **dated documents only**, where
    /// Corpus Analytics counts a page with no date in the first year its volume covers, so a Person figure and a Corpus
    /// figure are drawn from different document populations and their counts are not directly comparable.
    ///
    /// - Parameters:
    ///   - figureTitle: The chart's title.
    ///   - periodGrain: The period grain shown (`Year` or `Decade`), or `nil` for the ranking.
    ///   - valueMode: The value mode, or `nil` where normalization does not apply.
    ///   - scopeLabel: The scope the counts are narrowed to, or `nil` for the whole index.
    ///   - indexedVolumes: The volumes indexed on the device, set against the series as the host last checked it:
    ///     the corpus caveat names their count, or says they cover the whole series as checked online, with the
    ///     reader's day of the check, or every volume this version offers when the host has not checked (row L118).
    ///   - yearRange: The year range set on screen.
    ///   - decadesAreCut: Whether the chart is by decade and the reader's years start or end partway through one
    ///     (`WholeDecades.areCut(by:)`): it counts all ten years of each, and the statement says so.
    ///   - extra: Any further chart-specific caveats.
    ///   - figure: The chart the statement is of, for its picture and for its table alike, or `nil` for the relationship's
    ///     CSV, which draws no figure. The statement carries the chart's short plate, which a table doesn't print. A table of
    ///     shares needs it too: what it says of the years before 1952, and of a share left out, comes from it.
    ///   - locale: The locale the short plate writes its counts and the day of an online check in.
    ///   - timeZone: The reader's time zone, in which the short plate names the day of an online check.
    /// - Returns: The provenance to stamp on the export.
    public static func provenance(figureTitle: String, periodGrain: String?, valueMode: String?, scopeLabel: String?,
                                  indexedVolumes: AnalyticsProvenance.IndexedVolumes, yearRange: ClosedRange<Int>,
                                  decadesAreCut: Bool = false,
                                  extra: [String] = [], figure: Figure? = nil,
                                  locale: Locale = .autoupdatingCurrent,
                                  timeZone: TimeZone = .autoupdatingCurrent) -> AnalyticsProvenance {
        let cut = decadesAreCut ? yearRange : nil
        var statement = AnalyticsProvenance(
            figureTitle: figureTitle,
            axisLabel: periodGrain ?? String(localized: "personAnalytics.export.axis.ranking",
                                             defaultValue: "Ranked by documents that name them"),
            scopeLabel: scopeLabel,
            indexedVolumeCount: indexedVolumes.count,
            seriesCoverage: indexedVolumes.coverage,
            yearRange: yearRange,
            // People are counted over DATED documents only — no fallback to the volume's years.
            // `appliesDocumentDating` defaults to `true`, so every Person export has been carrying
            // `AnalyticsProvenance.datingCaveat`, which describes that fallback as applying here. The
            // very next caveat below then says it does not. A methods block that contradicts itself
            // one line later is worse than one that says nothing.
            appliesDocumentDating: false,
            valueMode: valueMode,
            extraCaveats: [
                String(localized: "personAnalytics.export.caveat.dated",
                       defaultValue: "Population: each count is of the dated documents that name the person. Corpus Analytics counts a document with no date in the first year its volume covers, and these charts leave it out. So counts from the two cannot be compared directly."),
                identity(of: figure),
            ] + earlyYears(in: yearRange, of: figure) + extra,
            // PV-1: a person is a `person_rollup` cluster, consolidated through the Office of the Historian's people
            // register (`person-authority-index.json`) — the join is the app's, as PV-5 badges it on screen.
            sources: [.frusText, .ohPeopleRegister],
            // Row Copy-5 (D1): the short plate a figure prints in place of the method, which the CSV keeps.
            plate: figure.map { plate(for: $0, scopeLabel: scopeLabel, indexedVolumes: indexedVolumes,
                                      yearRange: yearRange, cutYears: cut, locale: locale, timeZone: timeZone) }
        )
        statement.wholeDecades = cut.map(WholeDecades.covering)
        // The trajectories alone have a value mode, so what a share is of is said whether or not the caller names the chart.
        if let valueMode {
            let share = String(format: String(localized: "personAnalytics.export.caveat.values %@",
                                              defaultValue: "Values: %@. A share is the period’s dated documents that name the person, divided by all of its dated documents in volumes whose editors tagged people. So a person does not seem to rise only because there are more documents."),
                               valueMode)
            statement.valuesStatement = ([share] + leftOutLater(in: yearRange, of: figure)).joined(separator: " ")
        }
        return statement
    }

    /// Who is who in the counts: how the forms of a name are one person, and, for the ranking and the trajectories, what their
    /// tables' last column gives. The relationship's table has no such column.
    private static func identity(of figure: Figure?) -> String {
        let people = String(localized: "personAnalytics.export.caveat.identity.v2",
                            defaultValue: "Identity: FRUS Explorer groups mentions by its list of people, so the spellings and forms of one person’s name count as one person.")
        guard figure != nil else { return people }
        return people + " " + String(localized: "personAnalytics.export.caveat.identity.entry",
                                     defaultValue: "The last column gives the address of the person’s entry in one volume’s list of persons on history.state.gov, the entry that most documents name the person by.")
    }

    /// Where each of `numbers` is on history.state.gov: the address of their main entry in a volume's list of persons, for the
    /// last column of the two tables (row L194, the owner's answer 1022).
    ///
    /// - Parameters:
    ///   - numbers: The people, by the numbers the index gives them now.
    ///   - people: The index's people.
    ///   - structures: The index's volumes, whose outlines say where each prints its list; `nil` gives a volume's own address.
    /// - Returns: The addresses by number. Someone the index doesn't have is left out.
    /// - Throws: What the index throws when it can't say who they are, or where a volume prints its list (row L210). A table
    ///   saved without them would have nothing in its last column, or the volumes' addresses, under a method that says it gives
    ///   each person's entry.
    public static func entryAddresses(of numbers: [Int], people: PersonMentionStore,
                                      structures: IndexingPipeline?) async throws -> [Int: String] {
        let entries = try await people.mainEntries(of: numbers)
        var sections: [String: String?] = [:]
        for volumeId in Set(entries.values.map(\.volumeId)) {
            sections[volumeId] = try await structures?.cachedVolumeStructure(forVolumeId: volumeId)?.personsSectionId
        }
        return entries.mapValues { FRUSCanonicalURL.personEntry($0, inSection: sections[$0.volumeId] ?? nil) }
    }

    /// What a statement says of the years before 1952, for which FRUS's editors tagged people in few volumes, where `years`
    /// reach back that far (``PersonTagging``); nothing for later years.
    ///
    /// Counts of those years leave people out. A share is worked out from the few volumes there are, so it isn't too low,
    /// but it can rest on one or two of them (row L206).
    private static func earlyYears(in years: ClosedRange<Int>, of figure: Figure?) -> [String] {
        guard PersonTagging.isSparse(in: years) else { return [] }
        guard case let .trajectories(byDecade, true, _)? = figure else {
            return [String(localized: "personAnalytics.export.sparseTagging",
                           defaultValue: "FRUS editors tagged people in few volumes for the years before 1952, so people from those years are missing from these counts, or undercounted.")]
        }
        let few = byDecade
            ? String(localized: "personAnalytics.export.fewVolumes.decade",
                     defaultValue: "FRUS editors tagged people in few volumes for the years before 1952, so a decade’s share can rest on one or two of them.")
            : String(localized: "personAnalytics.export.fewVolumes.year",
                     defaultValue: "FRUS editors tagged people in few volumes for the years before 1952, so a year’s share can rest on one or two of them.")
        return [([few] + leftOut(of: figure)).joined(separator: " ")]
    }

    /// That a year, or a decade, with fewer than 15 documents has no share (``PersonTagging/leastForAShare``), where the
    /// chart left one out; nothing for a chart of counts. "In such volumes" are those that the sentence before it names.
    private static func leftOut(of figure: Figure?) -> [String] {
        guard case let .trajectories(byDecade, true, true)? = figure else { return [] }
        return [byDecade
            ? String(localized: "personAnalytics.export.noShare.decade",
                     defaultValue: "A decade with fewer than 15 dated documents in such volumes has no share.")
            : String(localized: "personAnalytics.export.noShare.year",
                     defaultValue: "A year with fewer than 15 dated documents in such volumes has no share.")]
    }

    /// ``leftOut(of:)`` for years that all come after the editors began to tag people widely, as in a scope of one small
    /// volume. With no sentence on the earlier years for it to end, it follows the one that says what a share is of.
    private static func leftOutLater(in years: ClosedRange<Int>, of figure: Figure?) -> [String] {
        PersonTagging.isSparse(in: years) ? [] : leftOut(of: figure)
    }

    /// The short plate under one of Person Analytics' figures (row Copy-5; D1, written to the guide).
    ///
    /// The first paragraph says what the figure counts and in which volumes (named as the corpus line names them), and
    /// how to read its bars or its lines. The second says how FRUS Explorer makes one person of a name's forms, which
    /// the Office of the Historian's records of people decide, and that a document with no date is left out, which is
    /// why these counts differ from Corpus Analytics'; and, for years before 1952, that few volumes tag people then, and
    /// what follows for a count or for a share. A scope adds what the figure counts of it.
    static func plate(for figure: Figure, scopeLabel: String?, indexedVolumes: AnalyticsProvenance.IndexedVolumes,
                      yearRange: ClosedRange<Int>, cutYears: ClosedRange<Int>? = nil, locale: Locale,
                      timeZone: TimeZone) -> AnalyticsProvenance.Plate {
        let volumes = AnalyticsProvenance.plateVolumes(indexedVolumes, locale: locale, timeZone: timeZone)
        var reading: [String]
        switch figure {
        case .ranking:
            reading = [
                String(format: String(localized: "personAnalytics.plate.ranking %@",
                                      defaultValue: "The figure ranks the people named most often in the dated documents %@."),
                       volumes),
                String(localized: "personAnalytics.plate.ranking.bars",
                       defaultValue: "Each bar’s length is the number of those documents that name the person, as the editors marked the name."),
            ]
        case let .trajectories(byDecade, isNormalized, _):
            reading = [
                String(format: String(localized: "personAnalytics.plate.trajectories %@",
                                      defaultValue: "For each person in the legend, the figure counts the dated documents that name them %@."),
                       volumes),
                String(localized: "personAnalytics.plate.trajectories.lines",
                       defaultValue: "Each person has a line, colored and marked as the legend shows."),
            ]
            switch (byDecade, isNormalized) {
            case (false, false):
                reading.append(String(localized: "personAnalytics.plate.trajectories.year",
                                      defaultValue: "A line’s height at each year is the number of those documents dated in it."))
            case (true, false):
                reading.append(String(localized: "personAnalytics.plate.trajectories.decade",
                                      defaultValue: "A line’s height at each decade is the number of those documents dated in it."))
            case (false, true):
                reading.append(String(localized: "personAnalytics.plate.trajectories.year.share",
                                      defaultValue: "A line’s height at each year is the share of that year’s dated documents that name the person, counting only the volumes whose editors tagged people."))
            case (true, true):
                reading.append(String(localized: "personAnalytics.plate.trajectories.decade.share",
                                      defaultValue: "A line’s height at each decade is the share of that decade’s dated documents that name the person, counting only the volumes whose editors tagged people."))
            }
            reading += leftOutLater(in: yearRange, of: figure)
            if let cutYears { reading.append(AnalyticsProvenance.plateWholeDecades(cutYears)) }
        }
        let making = [
            String(localized: "personAnalytics.plate.identity",
                   defaultValue: "FRUS Explorer counts the forms of a person’s name as one person, by matching each volume’s list of persons to the Office of the Historian’s records of people."),
            String(localized: "personAnalytics.plate.undated",
                   defaultValue: "A document with no date is left out, so these counts differ from Corpus Analytics’."),
        ] + earlyYears(in: yearRange, of: figure)
        let scope = scopeLabel.flatMap { $0.isEmpty ? nil : $0 }.map {
            // A name that ends in a period takes no second one (the owner's answer 738).
            [SemanticMapPlateScope.insideQuotes(String(format: String(
                localized: "personAnalytics.plate.scope %@",
                defaultValue: "This figure only counts the documents in “%@”."), $0))]
        } ?? []
        return AnalyticsProvenance.Plate(paragraphs: [reading.joined(separator: " "), making.joined(separator: " ")],
                                         scope: scope)
    }
}
