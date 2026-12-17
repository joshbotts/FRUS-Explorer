// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - DateBucket

/// Granularity used to aggregate documents in `IndexingPipeline.dateBucketCounts` and
/// to group sections in the Chronology view.
///
/// `prefixLength` is the number of leading characters of an ISO `yyyy-MM-dd` string that
/// identify the bucket — 4 for the year, 7 for the month, 10 for the full day.
///
/// Version history:
///   1.0 — Session 163: initial implementation
public enum DateBucket: Sendable {
    case day
    case month
    case year

    /// Leading-character count of `date_iso` that identifies this bucket.
    public var prefixLength: Int {
        switch self {
        case .day:   return 10
        case .month: return 7
        case .year:  return 4
        }
    }
}

// MARK: - ChronologyRow

/// One document row returned by `IndexingPipeline.documentsInDateRange`, carrying the
/// fields the Chronology view needs to render without a second query.
///
/// `summary` is the generated AI summary when present (preferred snippet); the view falls
/// back to `header` otherwise. `dateISO`/`dateISOMax` are the normalized interval bounds;
/// `precision`/`certainty` are the original TEI metadata (`nil` for documents indexed
/// before date-index version 9).
///
/// Version history:
///   1.0 — Session 163: initial implementation
///   1.1 — 2026-11-27 (L56): `spanDays(dateISO:dateISOMax:)`, the rule `spanDays` reads, for two dates without a row
///          (Chronology's save of a range); unchanged
///   1.2 — 2026-12-17 (L148): a span is measured in UTC, the zone `isoDayFormatter` reads its days in, so it no longer
///          depends on the device's zone, and it is the whole days SQLite's `julianday` gives the capped chart's count
public struct ChronologyRow: Sendable, Identifiable {
    public let volumeId: String
    public let documentId: String
    public let header: String
    public let dateline: String?
    public let summary: String?
    public let dateISO: String
    public let dateISOMax: String?
    public let precision: DatePrecision?
    public let certainty: DateCertainty?
    public let isEditorialNote: Bool
    public let isFrontMatter: Bool
    public let documentNumber: String?

    public var id: String { "\(volumeId)/\(documentId)" }

    public init(
        volumeId: String,
        documentId: String,
        header: String,
        dateline: String?,
        summary: String?,
        dateISO: String,
        dateISOMax: String?,
        precision: DatePrecision?,
        certainty: DateCertainty?,
        isEditorialNote: Bool,
        isFrontMatter: Bool,
        documentNumber: String?
    ) {
        self.volumeId = volumeId
        self.documentId = documentId
        self.header = header
        self.dateline = dateline
        self.summary = summary
        self.dateISO = dateISO
        self.dateISOMax = dateISOMax
        self.precision = precision
        self.certainty = certainty
        self.isEditorialNote = isEditorialNote
        self.isFrontMatter = isFrontMatter
        self.documentNumber = documentNumber
    }

    /// `true` when the document's stored interval spans more than one day — i.e. an
    /// explicit multi-day range or an imprecise (month/year-only) date.
    public var isSpan: Bool {
        guard let max = dateISOMax else { return false }
        return max != dateISO
    }

    /// Number of days between the interval's start and end (0 when single-day or
    /// missing a max). Used to separate documents whose date interval is too wide to be
    /// placed on a specific day — chiefly editorial notes, which FRUS stamps with the
    /// whole span of dates they discuss (often the entire volume, sometimes decades).
    public var spanDays: Int { Self.spanDays(dateISO: dateISO, dateISOMax: dateISOMax) }

    /// ``spanDays`` for any document's two dates, as Chronology's save reads them without a row
    /// (`ChronologyRangeEntry`, L56), so both are measured by one rule.
    ///
    /// - Parameters:
    ///   - dateISO: The first day of the document's dates.
    ///   - dateISOMax: The last day, or `nil` for a single day.
    /// - Returns: The days between them, 0 when either does not read as a day.
    public static func spanDays(dateISO: String, dateISOMax: String?) -> Int {
        guard let maxISO = dateISOMax,
              let start = day(from: dateISO),
              let end = day(from: maxISO)
        else { return 0 }
        return max(0, dayCalendar.dateComponents([.day], from: start, to: end).day ?? 0)
    }

    private static let isoDayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        return f
    }()

    private static func day(from iso: String) -> Date? {
        isoDayFormatter.date(from: String(iso.prefix(10)))
    }

    /// The Gregorian calendar in UTC, the zone ``isoDayFormatter`` reads a day in, which measures a span (L148). In the
    /// device's own zone a span from summer or war time into standard time lost the hour the clocks went back, and a
    /// day with it: in a US or British zone, November 11, 1944 to November 13, 1945, 367 days, read as 366, so the list
    /// placed it while the capped chart's count, by SQLite's `julianday`, set it apart.
    private static let dayCalendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }()
}

// MARK: - Chart aggregation

/// Series key used for the long tail of volumes folded together in the distribution
/// chart once the distinct-volume count exceeds the colour budget.
public let chronologyOtherSeriesKey = "__other__"

/// One stacked segment of a chart bar: the per-series document count within a date bucket.
///
/// Version history:
///   1.0 — Session 163: initial implementation
public struct ChronologyChartSegment: Sendable, Identifiable {
    /// Volume ID, or `chronologyOtherSeriesKey` for the folded long tail.
    public let seriesKey: String
    public let count: Int
    public var id: String { seriesKey }

    public init(seriesKey: String, count: Int) {
        self.seriesKey = seriesKey
        self.count = count
    }
}

/// One bar of the distribution chart — a date bucket (matching a list section) plus its
/// per-volume breakdown, so the chart and the list stay perfectly in step.
///
/// Version history:
///   1.0 — Session 163: initial implementation
public struct ChronologyChartBucket: Sendable, Identifiable {
    /// Matches the `bucketKey` of the corresponding `ChronologyDateGroup`.
    public let bucketKey: String
    /// Human-readable bucket label (e.g. "October 22, 1962").
    public let label: String
    /// Start instant of the bucket in the zone it was made in (L106), used as the temporal x-position.
    public let date: Date
    public let segments: [ChronologyChartSegment]
    public var id: String { bucketKey }
    public var total: Int { segments.reduce(0) { $0 + $1.count } }

    public init(bucketKey: String, label: String, date: Date, segments: [ChronologyChartSegment]) {
        self.bucketKey = bucketKey
        self.label = label
        self.date = date
        self.segments = segments
    }
}

/// A chart series (one coloured volume, or the folded "Other" group) and its total count,
/// in legend display order (largest first). The view resolves `key` to a volume title and
/// a colour.
///
/// Version history:
///   1.0 — Session 163: initial implementation
public struct ChronologyChartSeries: Sendable, Identifiable {
    public let key: String
    public let total: Int
    public var id: String { key }

    public init(key: String, total: Int) {
        self.key = key
        self.total = total
    }
}

// MARK: - ChronologyMagnifierBar

/// One mini-bar in the macOS hover magnifier: a finer-grained slice of a hovered chart
/// bucket (a month within a year, a day within a month, or a volume within a day).
///
/// `seriesKey` is the volume ID for the day-level (per-volume) breakdown so the view can
/// tint the mini-bar with the matching series colour; it is `nil` for the month/day
/// date breakdowns, which use the accent colour.
///
/// Version history:
///   1.0 — Session 165: macOS hover magnifier
public struct ChronologyMagnifierBar: Sendable, Identifiable {
    public let label: String
    public let count: Int
    public let seriesKey: String?
    public var id: String { label }

    public init(label: String, count: Int, seriesKey: String? = nil) {
        self.label = label
        self.count = count
        self.seriesKey = seriesKey
    }
}

// MARK: - ChronologyParameters

/// Lightweight, `Sendable`/`Equatable` handoff value placed on
/// `AppState.pendingChronology` to open the Chronology browser seeded with a date range.
///
/// Mirrors the role `AnalyticsParameters` plays for `pendingAnalytics`.
///
/// The range is two days, `yyyy-MM-dd`, which are the same days in every zone (L102). Until then it was two dates, each
/// the first moment of its day in the zone of the device that made it, and the screen read their days in the zone it
/// was in when it read them. So a value kept across a change of zone named other days west of where it was made: the
/// iPad's window, whose value SwiftUI stores and decodes again when it rebuilds the window, opened on the day before.
///
/// Version history:
///   1.0 — Session 163: initial implementation
///   1.1 — CW-9b: `Codable & Hashable`, so the same value can key the iOS `chronologyScene` window
///   1.2 — L102: two days (`startDay`, `endDay`) where it held two dates (`rangeStart`, `rangeEnd`). A value stored as
///          two dates, as a window left open under an earlier build keeps it, decodes as the days its dates fall on in
///          the zone it is decoded in
public struct ChronologyParameters: Sendable, Equatable, Codable, Hashable {
    /// The range's first day, as `yyyy-MM-dd`. `nil` keeps the view's own.
    public var startDay: String?
    /// The range's last day, as `yyyy-MM-dd`. `nil` keeps the view's own.
    public var endDay: String?

    /// A value naming the range's two days, either of which may be left to the view.
    ///
    /// - Parameters:
    ///   - startDay: The range's first day, as `yyyy-MM-dd`, or `nil`.
    ///   - endDay: The range's last day, as `yyyy-MM-dd`, or `nil`.
    public init(startDay: String? = nil, endDay: String? = nil) {
        self.startDay = startDay
        self.endDay = endDay
    }

    /// The keys of the two days, and of the two dates a value stored before L102 holds.
    private enum CodingKeys: String, CodingKey {
        case startDay, endDay
        case rangeStart, rangeEnd
    }

    /// Decodes the two days. A value stored before L102 holds two dates instead, and decodes as the days they fall on in
    /// the zone the device is in now: the days they were made for, unless the zone has changed since.
    ///
    /// - Parameter decoder: The decoder to read from.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if container.contains(.startDay) || container.contains(.endDay) {
            startDay = try container.decodeIfPresent(String.self, forKey: .startDay)
            endDay = try container.decodeIfPresent(String.self, forKey: .endDay)
        } else {
            startDay = try container.decodeIfPresent(Date.self, forKey: .rangeStart)
                .map { DateRange.day(of: $0, in: .current) }
            endDay = try container.decodeIfPresent(Date.self, forKey: .rangeEnd)
                .map { DateRange.day(of: $0, in: .current) }
        }
    }

    /// Encodes the two days, under their own keys.
    ///
    /// - Parameter encoder: The encoder to write to.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encodeIfPresent(startDay, forKey: .startDay)
        try container.encodeIfPresent(endDay, forKey: .endDay)
    }
}
