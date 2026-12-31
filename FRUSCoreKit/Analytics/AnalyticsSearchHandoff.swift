// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - AnalyticsSearchHandoff

/// The search Corpus Analytics' "View N documents ↗" link opens, and the count the link shows
/// (#1756).
///
/// ## One value, both counted and opened
/// The link used to print the chart's own sum: the documents its bars place in the chosen years,
/// each at the year it begins, with an undated document at its volume's first year. The search it
/// opened read the same years by Search's rule — a document whose dates overlap them, and nothing
/// undated — so the two parted wherever a document's dates crossed the range's edge or a volume
/// held undated matches. Over a full index (553 volumes, index v71), *Berlin* over Eisenhower's
/// years read **2,803** on the link, 2,775 documents beginning in 1953–1961 and 28 undated ones in
/// volumes beginning then, and **2,833** in Search: the 2,775 and the 58 that begin before 1953
/// and run into it.
///
/// So the link now prints Search's own count of the very parameters it opens, taken through
/// ``SearchService/matchKeys(parameters:)``, the whole match the result count counts, and the
/// dispersion line beside it is computed from the same keys, so it describes the documents the
/// link opens. The chart's footnote still sums its bars, which can differ from the link by the
/// documents the two rules place differently; Corpus Analytics' ⓘ and the manuals say why.
///
/// ## Years only when the reader narrowed them
/// The years go to Search only on a date-based axis whose range leaves out years that the chart's
/// scope has (`AnalyticsYears.areNarrowed`). At the scope's own years the reader has narrowed nothing, and a date range would have dropped
/// every undated match from the search: *Berlin* across the whole corpus counted 16,126 documents
/// that way, of its 16,273.
///
/// ## The set goes with it
/// A chart of one of the reader's sets opens Search inside the same set, and Search names it over its
/// results (``Destination/set``, row L194). A tag alone goes as Search's own tag filter, which reads the tag as it
/// stands and has its own place on the screen. A working corpus that the reader applied in Search still narrows a search that brings no set
/// of its own, under Search's banner (#1646): the link counts the parameters it hands over, which never carry one.
///
/// Version history:
///   1.0 — 2026-10-22: #1756 — initial implementation
///   1.1 — 2026-11-11 (FRUS Explorer Light, S24a): out of `AnalyticsView.swift`, a SwiftUI file, into
///          FRUSCoreKit, public
///   1.2 — 2026-12-30 (row L194, the owner's answers 748, 749 and 1019): ``Destination``, what the link opens with the set
///          it opens it inside; and ``chart(of:inside:tagName:volumesName:)``, the other way: the chart that a search's
///          *Visualize in Corpus Analytics* opens, which counts the documents that the search looked in
public enum AnalyticsSearchHandoff {

    /// What a link of the chart's opens: the search, and the set it runs inside.
    public struct Destination: Equatable, Sendable {
        /// The search, as it's handed over. A set isn't among its filters, but for a tag.
        public let parameters: SearchParameters
        /// The set it runs inside, which Search names over its results, or `nil`.
        public let set: NamedDocumentSet?
        /// The documents that the link's count is taken in, or `nil` for a chart of volumes or of everything. They're the
        /// ones that the chart counted. For a chart of a tag, which has no ``set`` to name, they stand in for the filter,
        /// since a tag's document is on the chart a moment before the index, which the filter reads, has been told of it.
        let chartedKeys: [String]?

        /// What the link opens, for a chart of volumes or of everything.
        init(parameters: SearchParameters) {
            self.init(parameters: parameters, set: nil, chartedKeys: nil)
        }

        /// What the link opens.
        init(parameters: SearchParameters, set: NamedDocumentSet?, chartedKeys: [String]?) {
            self.parameters = parameters
            self.set = set
            self.chartedKeys = chartedKeys
        }

        /// The search as the link counts it: as Search runs it, inside its set.
        public var counted: SearchParameters {
            guard let chartedKeys else { return parameters }
            var counted = parameters
            // A search inside a set can have a tag among its own filters too, and that one narrows the count.
            if set == nil { counted.userTagIds = [] }
            counted.documentIds = chartedKeys
            return counted
        }
    }

    /// The set a chart counts, as a link of the chart's hands it over.
    public enum ChartedSet: Equatable, Sendable {
        /// One of the reader's sets, with its name, as it was read for the chart.
        case record(ReaderSetRecord, name: String, reading: CorpusAnalyticsSetReading)
        /// The documents a search looked in, with the set that the search was inside, if any.
        case search(AnalyticsSearchScope, inside: NamedDocumentSet?)
    }

    /// What a link of the chart's opens: the term, in the documents that the chart counts.
    ///
    /// - Parameters:
    ///   - term: The committed term, Search's keywords.
    ///   - years: The years to ask for, or `nil` for a chart whose years leave none of its scope's out, and for one that isn't
    ///     by date.
    ///   - volumeIds: The volumes to keep to: a tapped bar's, or a scope of volumes', or `nil`.
    ///   - set: The set that the chart counts, or `nil` for volumes or everything.
    /// - Returns: The search, over the documents' own text, as the chart reads it (#1306).
    public static func destination(term: String, years: ClosedRange<Int>?, volumeIds: [String]?,
                                   set: ChartedSet?) -> Destination {
        let range = years.map { DateRange(earliest: String(format: "%04d-01-01", $0.lowerBound),
                                          latest: String(format: "%04d-12-31", $0.upperBound)) }
        switch set {
        case nil:
            return Destination(parameters: SearchParameters(keywords: term, dateRange: range, volumeIds: volumeIds,
                                                            includeSummaries: false, includeNotes: false))
        case let .record(record, name, reading):
            let isTag = record.kind == .tag
            return Destination(
                parameters: SearchParameters(keywords: term, dateRange: range, userTagIds: isTag ? [record.id.uuidString] : [],
                                             volumeIds: volumeIds, includeSummaries: false, includeNotes: false),
                set: isTag ? nil : NamedDocumentSet(record: record, name: name, documentKeys: reading.documentKeys),
                chartedKeys: reading.documentKeys)
        case let .search(scope, inside):
            // The search again, with the chart's term for its words, and narrowed further by a bar or by years.
            var parameters = scope.filters
            parameters.keywords = term
            if let range {
                parameters.dateRange = DateRange(
                    earliest: [range.earliest, parameters.dateRange?.earliest].compactMap(\.self).max(),
                    latest: [range.latest, parameters.dateRange?.latest].compactMap(\.self).min())
            }
            if let volumeIds {
                // A bar's volumes always have some of the search's among them, or there would be no bar. Were there none, an
                // empty list would be no filter at all.
                let both = parameters.volumeIds.map { Set($0).intersection(volumeIds).sorted() } ?? volumeIds
                parameters.volumeIds = both.isEmpty ? volumeIds : both
            }
            let kept = scope.documents.map {
                NamedDocumentSet(record: nil, name: searchScopeName, documentKeys: $0.documentKeys)
            } ?? inside
            return Destination(parameters: parameters, set: kept, chartedKeys: kept?.documentKeys)
        }
    }

    /// The search that a chart of volumes, or of everything, opens: ``destination(term:years:volumeIds:set:)`` with no set.
    ///
    /// - Parameters:
    ///   - term: The committed term, Search's keywords.
    ///   - axis: The chart's axis; only a date-based axis passes years.
    ///   - startYear: The first year of the chart's range.
    ///   - endYear: The last year of the chart's range.
    ///   - yearsNarrowed: Whether the range leaves out years that the scope has.
    ///   - scopeVolumeIds: The chart's volume scope, or `nil` for the whole corpus.
    /// - Returns: The parameters, over document text only.
    public static func parameters(term: String, axis: AnalyticsChartAxis, startYear: Int, endYear: Int,
                                  yearsNarrowed: Bool, scopeVolumeIds: [String]?) -> SearchParameters {
        destination(term: term, years: axis.isDateBased && yearsNarrowed ? startYear...endYear : nil,
                    volumeIds: scopeVolumeIds, set: nil).parameters
    }

    /// The name of the scope that is the documents a search looked in: its button's, over the chart.
    public static var searchScopeName: String {
        String(localized: "analytics.scope.search", defaultValue: "Your search")
    }

    // MARK: - The chart a search opens (the owner's answer 1019)

    /// The chart that *Visualize in Corpus Analytics* opens over a search's results: the search's words, in the documents
    /// that the search looked in.
    ///
    /// Until row L194 it took the words and the years, and dropped every other filter without a word. A search inside a
    /// working corpus of 282 documents found *withdraw* in 68 of them, and its chart counted 26,600, in every volume.
    ///
    /// The chart takes one scope, so a search in volumes, or inside one set, or on one tag, opens it on those. Any other
    /// filter, or two of these at once, opens it on the search itself (``AnalyticsSearchScope``). Dates that are whole years
    /// are the chart's years, beside volumes or a set; with other filters they stay among them, so that the scope is exactly
    /// what the search looked in.
    ///
    /// - Parameters:
    ///   - parameters: The search whose results are on screen, as it ran.
    ///   - set: The set it ran inside, as Search names it, or `nil`.
    ///   - tagName: A tag's name by its id, or `nil` for one the reader no longer has.
    ///   - volumesName: What to call a choice of volumes: a volume's title, a subseries, or how many there are.
    /// - Returns: The chart, or `nil` for a search with no words, which has nothing to chart.
    public static func chart(of parameters: SearchParameters, inside set: NamedDocumentSet?,
                             tagName: (UUID) -> String?, volumesName: ([String]) -> String) -> AnalyticsParameters? {
        let term = words(of: parameters)
        guard !term.isEmpty else { return nil }
        let years = wholeYears(parameters.dateRange)
        let volumes = parameters.volumeIds ?? []
        let isInSet = set?.record != nil && parameters.documentIds == set?.documentKeys
        let tag = parameters.userTagIds.count == 1 ? parameters.userTagIds.first.flatMap(UUID.init(uuidString:)) : nil
        let name = tag.flatMap(tagName)

        // Whatever else keeps a document out of the search.
        let hasOtherFilters = (parameters.dateRange != nil && years == nil)
            || parameters.yearKeys != nil
            || (parameters.documentIds != nil && !isInSet)
            || !(parameters.excludeDocumentIds ?? []).isEmpty
            || (!parameters.userTagIds.isEmpty && name == nil)
            || parameters.subjectBucket != nil || parameters.subjectBucketKey != nil || parameters.subjectRef != nil
            || parameters.personRef != nil || parameters.personRollupId != nil
            || parameters.documentTypeFilter != .all
            || !parameters.includeFrontMatter
        let scopes = (volumes.isEmpty ? 0 : 1) + (isInSet ? 1 : 0) + (name == nil ? 0 : 1)
        guard !hasOtherFilters, scopes <= 1 else {
            return AnalyticsParameters(term: term, scopeLabel: searchScopeName,
                                       scopeSearch: AnalyticsSearchScope(parameters, inside: set))
        }
        var chart = AnalyticsParameters(term: term, yearRangeStart: years?.first, yearRangeEnd: years?.last)
        if !volumes.isEmpty {
            chart.scopeVolumeIds = volumes
            chart.scopeLabel = volumesName(volumes)
        } else if isInSet, let set {
            chart.scopeRecord = set.record
            chart.scopeLabel = set.name
        } else if let tag, let name {
            chart.scopeRecord = ReaderSetRecord(kind: .tag, id: tag)
            chart.scopeLabel = name
        }
        return chart
    }

    /// A search's words as one line of the syntax that Search and the chart both read: what's typed in the field, with the
    /// phrase, the prefix and the left-out words that a search saved by an early version can also hold.
    static func words(of parameters: SearchParameters) -> String {
        func trimmed(_ text: String?) -> String {
            (text ?? "").replacingOccurrences(of: "\"", with: " ").trimmingCharacters(in: .whitespaces)
        }
        let typed = (parameters.keywords ?? "").trimmingCharacters(in: .whitespaces)
        var parts: [String] = []
        let phrase = trimmed(parameters.phrase), prefix = trimmed(parameters.prefixWildcard)
        if !phrase.isEmpty { parts.append("\"\(phrase)\"") }
        if !prefix.isEmpty { parts.append("\(prefix)*") }
        parts += parameters.excludedTerms.map(trimmed).filter { !$0.isEmpty }.map { $0.contains(" ") ? "-\"\($0)\"" : "-\($0)" }
        guard !parts.isEmpty, !typed.isEmpty else { return ([typed] + parts).filter { !$0.isEmpty }.joined(separator: " ") }
        // The others are asked for as well as all that's typed, and not only as well as its last alternative.
        return ([typed.contains(" OR ") ? "(\(typed))" : typed] + parts).joined(separator: " ")
    }

    /// The years of a date filter that begins on a January 1 and ends on a December 31, or `nil` for any other. An end left
    /// open is `nil` in turn.
    static func wholeYears(_ range: DateRange?) -> (first: Int?, last: Int?)? {
        guard let range else { return nil }
        guard range.earliest?.hasSuffix("-01-01") ?? true, range.latest?.hasSuffix("-12-31") ?? true else { return nil }
        return (range.earliest.flatMap { Int($0.prefix(4)) }, range.latest.flatMap { Int($0.prefix(4)) })
    }

    // MARK: - The count

    /// Search's count of one hand-off search.
    public struct Match: Equatable, Sendable {
        /// The search counted.
        public let parameters: SearchParameters
        /// How many documents it lists.
        public let count: Int
        /// How many of them each volume holds, largest first: the dispersion line's input.
        public let volumeCounts: [Int]
    }

    /// Counts `parameters` as Search counts them.
    ///
    /// - Parameters:
    ///   - parameters: The search the link opens.
    ///   - service: The app's search service.
    /// - Returns: The count, and the count in each volume.
    /// - Throws: What ``SearchService/matchKeys(parameters:)`` throws: `CancellationError` when the
    ///   task is cancelled, and `FTS5Error.emptyQuery` for a search Search would refuse.
    public static func match(for parameters: SearchParameters, in service: SearchService) async throws -> Match {
        let keys = try await service.matchKeys(parameters: parameters)
        var perVolume: [Substring: Int] = [:]
        for key in keys {
            perVolume[key.prefix { $0 != "/" }, default: 0] += 1
        }
        return Match(parameters: parameters, count: keys.count,
                     volumeCounts: perVolume.values.sorted(by: >))
    }
}
