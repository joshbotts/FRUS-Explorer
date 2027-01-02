// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Observation

// MARK: - ChronologyViewModel

/// Drives the corpus-wide Chronology browser: holds the selected date range, loads the
/// overlapping documents from `IndexingPipeline.documentsInDateRange`, and groups them
/// into date sections (auto-coarsening day → month → year as the range widens, and never
/// rendering a document finer than its own stored precision).
///
/// Mirrors the data-loading shape of `DocumentTimelineView` but is a standalone,
/// corpus-wide browser rather than a visualization of a supplied result set.
///
/// Version history:
///   1.0 — Session 163: initial implementation
///   1.1 — Word Cloud fixes: `isoDay(_:)` formats in the local timezone (was UTC),
///          matching `reload()`'s local `startOfDay` bounds
///   1.2 — #1388: `volumeTag` reads the whole id suffix, so every bundled volume's tag is unique
///          (11 were shared by 29 volumes); `distilledVolumeLabelParts` returns the uncut topic and
///          the tag apart, so a surface can truncate the topic and never the tag
///   1.3 — #1387: `overflowCounts` splits the overflow rows three ways that do not overlap (begins
///          before only, ends after only, reaches past both ends); the view had counted a row that
///          encloses the range as both "before" and "after"
///   1.4 — #1387 review: `overflowCounts` takes the locale its counts are grouped in;
///          `spanningChipTitle` / `spanningChipAccessibilityLabel` give the spanning chip the
///          overflow chip's singular-at-one and grouping rule
///   1.5 — #1422: the spanning chip counts "documents", not "editorial notes", and says they "span
///          more than a year" — the rule `partition` applies — not "this whole period", which an
///          overlap query cannot promise; `spanningSectionHeader` gives the section the same words
///   1.6 — #1472: `volumeTopic` removes an E-volume's "Volume E–N" as it does a Roman "Volume N",
///          so the 22 E-volumes' labels no longer say their number twice
///   1.7 — #1761: `volumeTopic` trims a colon left at either end, so frus1961-63v23's label reads
///          "Southeast Asia · 1961-63 v23", not ": Southeast Asia · 1961-63 v23"
///   1.8 — 2026-11-10 (FRUS Explorer Light, S23b): the volume label's grammar (`volumeTag`, `volumeTopic`
///          and the rest of Volume Labelling) and `VolumeLabelParts` moved into FRUSCoreKit
///          (`VolumeLabels`, `FRUSCoreKit/Chronology/VolumeLabels.swift`), unchanged; the three names
///          the app calls stay here as forwarders
///   1.9 — 2026-11-12 (FRUS Explorer Light, S24b): `ChronologyDateGroup`, `ChronologyOverflowCounts`,
///          the four constants and every static rule moved into FRUSCoreKit (`ChronologyGrouping`,
///          `FRUSCoreKit/Chronology/ChronologyGrouping.swift`), line for line; their names here forward
///          there, and the state and `reload()` stay
///   1.10 — 2026-11-22 (FRUS Explorer Light, #1912): two doc comments name the kit's calls as they now
///          read, each with a `locale` the app leaves at the reader's own; the calls are unchanged
///   1.11 — 2026-11-26 (#1971): the magnifier's two forwarders name the kit's calls as they now read, each
///          with a `locale` the app leaves at the reader's own, which names a year's months; the calls are unchanged
///   1.12 — 2026-11-27 (#2012, L56): `loadedRange`, the two days the screen loaded, which both hand-offs pass on
///   1.13 — 2026-11-27 (L56): `rangeSavePlan()`, what a save of the loaded range as a working corpus does, and
///          `loadedRangeHoldsDocuments`, when it is offered
///   1.14 — L73: `setRange(start:end:)` and `rangeRevision`: code's sets of the range raise a count that the screen's
///          two date pickers are keyed by, so each is made again with its day and its bound together
///   1.15 — L102: the range holds its two days as days (`rangeStartDay`, `rangeEndDay`), which `reload()` loads and
///          `loadedRange` passes on; `rangeStart` and `rangeEnd` are the dates the pickers hold for them, made in
///          `rangeTimeZone` at each read, so a day picked stays that day when the device's zone changes, where the date
///          held read as another day. `setRange(startDay:endDay:)` takes a hand-off's days, `setRange(start:end:)` the
///          days its dates fall on now, and `deviceTimeZoneChanged()` makes the pickers again
///   1.16 — L106: the chart's dates, its domain and its sections' and bars' first moments, are made in `rangeTimeZone`,
///          and `deviceTimeZoneChanged()` makes them again in the zone the device is in now, from the loaded days, keys
///          and granularity (`loadedViewBucket`, `chartDomain(startISO:endISO:bucket:in:)`), where they stood in the
///          zone of the load and a bar could stand in the slot before its own until the next Show; the chart bins its
///          bars in `chartCalendar`, a calendar of that zone
///   1.17 — L106 (answer 214): `chartUnit`, the unit the chart draws its bars at, the granularity of the last load,
///          which the pickers do not change until Show; the screen read it from the pickers' dates
///   1.18 — L117: `chartBucket(at:)`, the bar a point over the chart picks, moved here unchanged from
///          `ChronologyView.bucket(near:proxy:geo:)`, so that a test reaches the rule the tap and the Mac's magnifier use
///   1.19 — L117 (answer 225): a point picks the bar whose slot holds it (`chartBucket(at:among:unit:calendar:)`), where
///          it picked the bucket whose first moment is nearest, which past a bar's middle is the next bar's
///   1.20 — L117 (answer 242): `magnifierAnchor(for:)`, the date the Mac's magnifier card is centred on, moved here
///          unchanged from `ChronologyView.magnifierOffsetX(forBucketKey:proxy:geo:)`, so that a test reaches it
///   1.21 — L117 (answer 242): the card is centred on the middle of its bar's slot, where it was centred on the slot's
///          first moment, the bar's left edge
///   1.22 — L131 (#2237): `magnifierSeriesKey(for:)`, the series whose colour a bar of the Mac's magnifier card takes,
///          moved here from `ChronologyView.magnifierBarColor(_:)` so that a test reaches it; a volume the chart folds
///          into Other volumes takes Other's gray on the card, where it took the accent colour
///   1.23 — L148 (answer 623): over the cap, `reload()` reads the two sections the list sets apart, `spanningRows` and
///          `overflowRows`, each whole by a query of its own (`IndexingPipeline.documentsInDateRange`'s `kind`), where
///          they held what of their kinds the 5,000 rows loaded held; under the cap nothing changes
///   1.24 — 2026-12-31 (row L217): `chartStops`, what VoiceOver reads along the chart, and `chartGraph(xLabel:yLabel:volumeTitle:)`,
///          what its audio graph plays
@Observable
@MainActor
final class ChronologyViewModel {

    // MARK: - Inputs

    /// The range's first day, `yyyy-MM-dd`, inclusive: the day From shows and ``reload()`` loads from.
    private(set) var rangeStartDay: String
    /// The range's last day, `yyyy-MM-dd`, inclusive: the day To shows and ``reload()`` loads to.
    private(set) var rangeEndDay: String

    /// From's date, as its picker holds it: the first moment of ``rangeStartDay`` in ``rangeTimeZone``, made at each
    /// read, so the picker shows the day the range holds in the zone the device is in. A date a pick sets is held as the
    /// day it falls on in that zone, whatever its time of day, which is the day the picker showed: a pick keeps the time
    /// of day of the date the picker held (L57).
    var rangeStart: Date {
        get { Self.pickerDate(ofDay: rangeStartDay, in: rangeTimeZone) }
        set { rangeStartDay = DateRange.day(of: newValue, in: rangeTimeZone) }
    }
    /// To's date, as its picker holds it, made from ``rangeEndDay`` and set as ``rangeStart`` is.
    var rangeEnd: Date {
        get { Self.pickerDate(ofDay: rangeEndDay, in: rangeTimeZone) }
        set { rangeEndDay = DateRange.day(of: newValue, in: rangeTimeZone) }
    }

    /// How many times the screen's two date pickers must be made again with the dates that stand for the range's days:
    /// each time code, not the reader, moves the days (``setRange(startDay:endDay:)``: the seed, a hand-off, a UI test's
    /// range), and each time the device's zone changes (``deviceTimeZoneChanged()``), which moves the dates that stand
    /// for the same days (L102). The pickers are keyed by it (`.id`), so each is made again with its day and its bound
    /// together. On the Mac a compact picker bounded by its partner's day drew the day clamped to the partner's old day
    /// when code moved both at once, *12/31/1969* on every fresh open while the range held the latest year (L73). A
    /// reader's edit moves one day through its own picker and leaves the count as it is.
    private(set) var rangeRevision = 0

    /// The zone the two date pickers show and set the range's days in, and the chart's dates are made in, its domain and
    /// its bars' first moments (L106): the device's, at the time of each read (`ChronologyView.rangeBar` puts the pickers
    /// in it, and the chart bins its bars in it, through ``chartCalendar``). Until L102 the range held two dates and read
    /// their days in this zone at each read, so a change of the device's zone moved them. The tests set it, to read and
    /// write in a zone of their own and to change it under a live view model; nothing else does.
    @ObservationIgnored var rangeTimeZone: TimeZone = .autoupdatingCurrent

    /// The calendar the chart bins each bar in: Gregorian, in ``rangeTimeZone``, the zone the bars' dates are made in
    /// (L106). `ChronologyView.distributionChart` passes it with each bar's date and unit, so a bar's slot is the day,
    /// month or year its key names in that zone. Passed none, Swift Charts bins a bar in the process's own calendar,
    /// whatever calendar the environment holds (a probe for L106), and that need not be the zone the dates are made in.
    var chartCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = rangeTimeZone
        return calendar
    }

    /// The unit the chart draws its bars at: the granularity the last load bucketed them by (L106, answer 214), so a
    /// range moved in the pickers redraws nothing until *Show* loads it. Before a load, the pickers' range's, by the
    /// sections' own rule (`ChronologyGrouping.bucket(forDaysBetween:and:calendar:)`); there are no bars then.
    var chartUnit: Calendar.Component {
        let bucket = loadedViewBucket ?? Self.bucket(forDaysBetween: min(rangeStart, rangeEnd),
                                                     and: max(rangeStart, rangeEnd), calendar: chartCalendar)
        switch bucket {
        case .day: return .day
        case .month: return .month
        case .year: return .year
        }
    }

    /// What VoiceOver reads along the chart (row L217): how many documents its days, weeks, months or years have, by how much of the
    /// series it shows (``DatedStop``). Swift Charts' own stops were two weeks long over a chart of days, and gave the least and the
    /// most that a bar has. The volumes each bar is stacked by are in the legend, and in the list under it.
    var chartStops: [DatedStop] {
        let calendar = chartCalendar
        func day(_ date: Date) -> Int {
            let day = calendar.dateComponents([.year, .month, .day], from: date)
            return Int(SeriesMapArtifacts.day(year: day.year ?? 1970, month: day.month ?? 1, day: day.day ?? 1))
        }
        let marks: DatedStop.Length = switch chartUnit {
        case .day: .day
        case .month: .month
        default: .year
        }
        let bars = chartBuckets.map { (day: day($0.date), count: $0.total) }
        let first = day(chartDomainStart), last = day(chartDomainEnd)
        guard first <= last else { return [] }
        return DatedStop.stops(over: first...last, marks: marks) { days in
            let count = bars.filter { days.contains($0.day) }.reduce(0) { $0 + $1.count }
            return count > 0 ? CountCopy.documents(count) : nil
        }
    }

    /// What VoiceOver's audio graph plays of the chart (row L217): all the documents of each bar, and then each volume's, in the order
    /// of the legend. Swift Charts gave it the volumes, by their ids, and with stops of its own (``chartStops``) the chart lost that.
    ///
    /// - Parameters:
    ///   - xLabel: The name of the axis that the bars stand along.
    ///   - yLabel: The name of what they count, which is also what all of them together are called.
    ///   - volumeTitle: What the legend calls the volume of a series (``chartSeries``).
    func chartGraph(xLabel: String, yLabel: String, volumeTitle: (String) -> String) -> ChartAudioGraph {
        func series(_ name: String, _ count: (ChronologyChartBucket) -> Int?) -> ChartAudioGraph.Series {
            .init(name: name, points: chartBuckets.compactMap { bar in
                count(bar).map { AXChartPoint(label: bar.label, x: nil, y: Double($0)) }
            })
        }
        let volumes = chartSeries.map { volume in
            series(volumeTitle(volume.key)) { bar in bar.segments.first { $0.seriesKey == volume.key }?.count }
        }
        // The whole comes first, so that the axis has every day in its order whichever volumes have documents on it.
        return ChartAudioGraph(xLabel: xLabel, yLabel: yLabel, series: volumes.count == 1 ? volumes : [series(yLabel, \.total)] + volumes,
                               namesEverySeries: true)
    }

    /// The bar a point over the chart picks, from the date the chart reads at the point (`ChartProxy.value(atX:)`):
    /// ``chartBucket(at:among:unit:calendar:)`` over the chart's bars, at the unit and in the calendar they are drawn by.
    /// The tap that scrolls the list to a section and the Mac's magnifier both ask it, through
    /// `ChronologyView.bucket(near:proxy:geo:)` (L117).
    ///
    /// - Parameter date: The date the chart reads at the point.
    /// - Returns: The bar's bucket, or `nil` when the chart has no bars.
    func chartBucket(at date: Date) -> ChronologyChartBucket? {
        Self.chartBucket(at: date, among: chartBuckets, unit: chartUnit, calendar: chartCalendar)
    }

    /// The bar a date over the chart picks (L117): the bar whose slot holds the date, from its bucket's first moment to
    /// the next bucket's; over the space between bars, the bar whose slot is nearest, the earlier on a tie.
    ///
    /// Swift Charts draws a bar of a date and a unit over the whole of the unit that holds the date, in the calendar it
    /// is passed (`ChronologyView.distributionChart` passes ``chartCalendar``), so the slot is where the bar stands. Until
    /// L117 the rule took the bucket whose first moment is nearest the date. Past the middle of a bar that is the next
    /// bucket's, so wherever the next slot held a bar, a tap there scrolled the list to the next section and the Mac's
    /// magnifier showed the next bucket's breakdown.
    ///
    /// A slot is the calendar's own (`Calendar.dateInterval(of:for:)`). A day of 23 or 25 hours, or one that begins at
    /// 1 a.m. because its midnight was skipped, is as long as the bar drawn over it.
    ///
    /// - Parameters:
    ///   - date: The date the chart reads at the point.
    ///   - buckets: The chart's bars, in any order.
    ///   - unit: The unit the bars are drawn at (``chartUnit``).
    ///   - calendar: The calendar the bars are binned in (``chartCalendar``).
    /// - Returns: The bar's bucket, or `nil` when there are no bars.
    static func chartBucket(at date: Date, among buckets: [ChronologyChartBucket], unit: Calendar.Component,
                            calendar: Calendar) -> ChronologyChartBucket? {
        var nearest: (bucket: ChronologyChartBucket, distance: TimeInterval)?
        for bucket in buckets {
            let slot = calendar.dateInterval(of: unit, for: bucket.date) ?? DateInterval(start: bucket.date, duration: 0)
            if slot.start <= date && date < slot.end { return bucket }
            let distance = date < slot.start ? slot.start.timeIntervalSince(date) : date.timeIntervalSince(slot.end)
            if let best = nearest,
               best.distance < distance || (best.distance == distance && best.bucket.date <= bucket.date) {
                continue
            }
            nearest = (bucket, distance)
        }
        return nearest?.bucket
    }

    /// The date the Mac's magnifier card is centred on, over the bar of `bucket`: ``magnifierAnchor(for:unit:calendar:)``
    /// at the unit and in the calendar the bars are drawn by. `ChronologyView.magnifierOffsetX(forBucketKey:proxy:geo:)`
    /// places the card at it (L117, answer 242).
    ///
    /// - Parameter bucket: The bar the pointer is over.
    /// - Returns: The date at the card's middle.
    func magnifierAnchor(for bucket: ChronologyChartBucket) -> Date {
        Self.magnifierAnchor(for: bucket.date, unit: chartUnit, calendar: chartCalendar)
    }

    /// The date a magnifier card over a bar is centred on (L117, answer 242): the middle of the bar's slot, the `unit`
    /// of `calendar` that holds `date`, which the bar fills. `ChronologyView.magnifierOffsetX(forBucketKey:proxy:geo:)`
    /// took the bar's own date, its slot's first moment, so the card's middle stood over the bar's left edge.
    ///
    /// The slot is the calendar's own (`dateInterval(of:for:)`), so a month is its own length and a day whose midnight
    /// was skipped is the hours it has, as the bars are drawn. A date no slot holds gives itself.
    ///
    /// - Parameters:
    ///   - date: The bar's date, its bucket's first moment.
    ///   - unit: The unit the bars are drawn at (``chartUnit``).
    ///   - calendar: The calendar the bars are binned in (``chartCalendar``).
    /// - Returns: The date at the card's middle.
    static func magnifierAnchor(for date: Date, unit: Calendar.Component, calendar: Calendar) -> Date {
        guard let slot = calendar.dateInterval(of: unit, for: date) else { return date }
        return slot.start.addingTimeInterval(slot.duration / 2)
    }

    /// The series of ``chartSeries`` whose colour a bar of the Mac's magnifier card takes, or `nil` for the accent
    /// colour: ``magnifierSeriesKey(for:among:)`` over the chart's series. `ChronologyView.magnifierBarColor(_:)` colours
    /// the bar by it (L131, #2237).
    ///
    /// - Parameter bar: A bar of the card.
    /// - Returns: The key of the series whose colour the bar takes, or `nil` for the accent colour.
    func magnifierSeriesKey(for bar: ChronologyMagnifierBar) -> String? {
        Self.magnifierSeriesKey(for: bar, among: chartSeries)
    }

    /// The series whose colour a bar of the Mac's magnifier card takes (L131, #2237): a volume's bar takes the colour
    /// of its own series, a volume the chart folds into *Other volumes* takes Other's gray, as the chart and the legend
    /// draw it, and a month's or a day's bar the accent colour. Moved here from `ChronologyView.magnifierBarColor(_:)`
    /// so that a test reaches it, where a folded volume took the accent colour, the colour of no series on the chart.
    ///
    /// - Parameters:
    ///   - bar: A bar of the card: a volume's, which carries the volume as its series key, or a month's or a day's,
    ///     which carries none.
    ///   - series: The chart's series (``chartSeries``).
    /// - Returns: The key of the series whose colour the bar takes (`chronologyOtherSeriesKey` for a folded volume), or
    ///   `nil` for the accent colour.
    nonisolated static func magnifierSeriesKey(for bar: ChronologyMagnifierBar,
                                               among series: [ChronologyChartSeries]) -> String? {
        guard let key = bar.seriesKey else { return nil }
        return series.contains { $0.key == key } ? key : chronologyOtherSeriesKey
    }

    /// Sort oldest-first when `true`.
    var ascending: Bool = true

    // MARK: - Output

    /// Loaded, date-bucketed sections in display order. Contains only **placed**
    /// documents (those whose date interval is narrow enough to sit on a day/period).
    var groups: [ChronologyDateGroup] = []

    /// Documents whose date interval is too wide to place on a specific day — chiefly
    /// editorial notes that FRUS stamps with the whole span of dates they discuss
    /// (often years). Surfaced in a separate "Spans more than a year" section rather than
    /// smeared across the day-level list and chart. Sorted by start date. Every one in the range, over the
    /// list's cap too, where `reload()` reads them by a query of their own (L148, answer 623).
    var spanningRows: [ChronologyRow] = []

    /// Day-placeable documents whose date interval is **not fully contained** in the
    /// picked range — their uncertainty extends before (`leading`) or after (`trailing`)
    /// the range. Kept off the range-anchored chart and reported in a dedicated list
    /// section instead. Sorted by start date. Every one in the range, over the list's cap too, where `reload()`
    /// reads them by a query of their own (L148, answer 623).
    var overflowRows: [ChronologyRow] = []

    /// Inclusive chart x-domain, the picked range rounded **out** to whole buckets at the
    /// view granularity. Anchors the distribution chart to the user's range rather than to
    /// the uncertainty bounds of overlapping documents. Set on every `reload()`, in ``rangeTimeZone``,
    /// and made again there when the device's zone changes (``deviceTimeZoneChanged()``, L106).
    var chartDomainStart: Date
    var chartDomainEnd: Date

    /// Inclusive `yyyy-MM-dd` bounds of the range that produced the current results — used to
    /// classify overflow direction consistently even if the pickers change before the next
    /// load. Set on every `reload()`.
    var loadedStartISO: String = ""
    var loadedEndISO: String = ""

    /// The range the screen shows, as a date filter: the two days `reload()` last loaded, which the
    /// list, the chips and the chart are drawn from, and which the hand-offs pass on (#2012). They are
    /// the days the range held at the load (L102), so no hand-off formats a day of its own, and the
    /// pickers, which a reader can move without pressing Show, are not read. `nil` before a load.
    var loadedRange: DateRange? {
        guard !loadedStartISO.isEmpty, !loadedEndISO.isEmpty else { return nil }
        return DateRange(earliest: loadedStartISO, latest: loadedEndISO)
    }

    /// Whether the loaded range holds a document of any of the three kinds, which is when its save as
    /// a working corpus is offered (L56). The hand-offs need one dated inside it.
    var loadedRangeHoldsDocuments: Bool {
        !groups.isEmpty || !overflowRows.isEmpty || !spanningRows.isEmpty
    }

    /// Per-bucket, per-volume counts backing the distribution chart (placed docs only).
    var chartBuckets: [ChronologyChartBucket] = []

    /// Chart legend series (coloured volumes + an optional folded "Other"), largest first.
    var chartSeries: [ChronologyChartSeries] = []

    /// Per-chart-bucket finer breakdown for the hover magnifier, keyed by chart `bucketKey`.
    /// Populated only in the full-distribution state (`chartShowsFullDistribution`), where the
    /// document list is capped and the row-based breakdown would be incomplete; the magnifier
    /// reads these aggregate counts instead so it still works on wide ranges.
    var aggregatedMagnifierBars: [String: [ChronologyMagnifierBar]] = [:]

    /// Total **placed** documents currently shown across all sections.
    var totalShown: Int = 0
    /// `true` once a load has completed (drives the prompt vs results state).
    var hasLoaded: Bool = false
    var isLoading: Bool = false
    /// Whether the last load failed. The screen says what to do about it (`ChronologyCopy.failedDetail`); it printed the
    /// system's own message, a code included, until row L176.
    var loadFailed: Bool = false
    /// `true` when the result set hit `loadLimit` and was truncated.
    var isCapped: Bool = false

    /// `true` when the distribution chart reflects the full range via aggregate counts
    /// while the document list below is capped at `loadLimit`. Drives the summary wording
    /// and disables the row-based hover magnifier (whose rows aren't fully loaded).
    var chartShowsFullDistribution: Bool = false

    // MARK: - Dependencies

    /// Set by the view before the first `reload()`.
    var pipeline: IndexingPipeline?

    /// Hard cap on rows materialised per load: the kit's `ChronologyGrouping.loadLimit`, under the
    /// name it had here.
    static let loadLimit = ChronologyGrouping.loadLimit

    /// Days above which day-grouping coarsens to month, and (×8) to year: the kit's
    /// `ChronologyGrouping.dayGroupingMaxDays` and `monthGroupingMaxDays`.
    nonisolated static let dayGroupingMaxDays = ChronologyGrouping.dayGroupingMaxDays
    nonisolated static let monthGroupingMaxDays = ChronologyGrouping.monthGroupingMaxDays

    /// The span above which a document is "spanning", not placed on a day: the kit's
    /// `ChronologyGrouping.maxSpanDaysForPlacement`, under the name it had here.
    nonisolated static let maxSpanDaysForPlacement = ChronologyGrouping.maxSpanDaysForPlacement

    /// Maximum distinct chart series (coloured volumes). Beyond this the smallest
    /// volumes fold into a single "Other" series so the legend and palette stay legible.
    /// Seeded from the global default (`ChartSeriesPalette`) and overridable per view via
    /// `applySeriesCount(_:)`.
    var seriesCount: Int = ChartSeriesPalette.defaultCount

    /// Cached chart inputs so `applySeriesCount(_:)` can rebuild the distribution chart
    /// when the series count changes, without re-running the (potentially large) date
    /// query. The aggregate counts are set on the capped path; otherwise the loaded
    /// `groups` are reused.
    private var cachedChartCounts: [(bucketKey: String, volumeId: String, count: Int)]?
    private var cachedViewBucket: DateBucket?

    /// The granularity the last load bucketed its sections by, at which ``deviceTimeZoneChanged()`` makes the chart's
    /// domain again (L106). `nil` before a load.
    private var loadedViewBucket: DateBucket?

    // MARK: - Init

    /// A view model holding the range `startDay`…`endDay`, whose first moments the chart's domain holds until a load.
    ///
    /// - Parameters:
    ///   - startDay: The range's first day, as `yyyy-MM-dd`.
    ///   - endDay: The range's last day, as `yyyy-MM-dd`.
    init(startDay: String, endDay: String) {
        self.rangeStartDay = startDay
        self.rangeEndDay = endDay
        self.chartDomainStart = ChronologyViewModel.pickerDate(ofDay: startDay, in: .autoupdatingCurrent)
        self.chartDomainEnd = ChronologyViewModel.pickerDate(ofDay: endDay, in: .autoupdatingCurrent)
    }

    /// Moves the range from code to the days `start` and `end` fall on in ``rangeTimeZone`` now, a `nil` keeping a day
    /// (``setRange(startDay:endDay:)``). The seed's dates come through here, made a moment before in the device's zone,
    /// so their days are the days they were made for; a value that is kept, as a hand-off's is, names days (L102).
    ///
    /// - Parameters:
    ///   - start: A moment of the range's new first day, or `nil` to keep it.
    ///   - end: A moment of the range's new last day, or `nil` to keep it.
    func setRange(start: Date?, end: Date?) {
        setRange(startDay: start.map { DateRange.day(of: $0, in: rangeTimeZone) },
                 endDay: end.map { DateRange.day(of: $0, in: rangeTimeZone) })
    }

    /// Moves the range from code: a day given replaces the one held and a `nil` keeps it, and ``rangeRevision`` rises
    /// where either day moved, so the date pickers are made again with the new days (L73). The seed, a hand-off and a
    /// UI test's range come through here; a reader's edit goes straight to ``rangeStart`` or ``rangeEnd``. A string that
    /// names no day (`1962-02-30`) keeps its day as `nil` does. A day the device's zone skips whole, as Samoa's skipped
    /// 30 December 2011, is held as any other, and its picker stands at its first moment in GMT (L102).
    ///
    /// - Parameters:
    ///   - startDay: The range's new first day, as `yyyy-MM-dd`, or `nil` to keep it.
    ///   - endDay: The range's new last day, as `yyyy-MM-dd`, or `nil` to keep it.
    func setRange(startDay: String?, endDay: String?) {
        let newStart = Self.dayToHold(startDay) ?? rangeStartDay
        let newEnd = Self.dayToHold(endDay) ?? rangeEndDay
        guard newStart != rangeStartDay || newEnd != rangeEndDay else { return }
        rangeStartDay = newStart
        rangeEndDay = newEnd
        rangeRevision += 1
    }

    /// Makes the two date pickers again, with the dates that stand for the range's days in the zone the device is in
    /// now. `ChronologyView` calls it when the system's zone changes (`NSSystemTimeZoneDidChange`): a picker made before
    /// the change shows the first moment of its day in the old zone, which falls on the day before or after in the new
    /// one, until it is given the new zone's date (L102). The days themselves do not change.
    ///
    /// The chart's dates are moments too, and are made again with the pickers, from the loaded days, keys and
    /// granularity, in the new zone: the domain (``chartDomain(startISO:endISO:bucket:in:)``) and each section's and
    /// bar's first moment (`ChronologyDateGroup.redated(in:)`, `ChronologyChartBucket.redated(in:)`). The chart bins a
    /// bar at its date in ``chartCalendar``, in the device's zone now, so a bar made in a zone east of the new one would
    /// stand in the slot before its own, a day, a month or a year early, and the old domain would cut the first or the
    /// last bar, until the next Show (L106). Nothing is loaded again, and the list's sections keep their order.
    func deviceTimeZoneChanged() {
        rangeRevision += 1
        guard let viewBucket = loadedViewBucket else { return }
        let zone = rangeTimeZone
        let domain = Self.chartDomain(startISO: loadedStartISO, endISO: loadedEndISO, bucket: viewBucket, in: zone)
        chartDomainStart = domain.start
        chartDomainEnd = domain.end
        groups = groups.map { $0.redated(in: zone) }
        chartBuckets = chartBuckets.map { $0.redated(in: zone) }
    }

    /// `day`, when it names a day, read in GMT, which skips no day: a day code may set the range to. `nil` for no day
    /// and for a string that names none (`1962-02-30`), so that the range keeps its own.
    nonisolated private static func dayToHold(_ day: String?) -> String? {
        guard let day, DateRange.firstMoment(ofDay: day, in: .gmt) != nil else { return nil }
        return day
    }

    /// The date a picker holds for `day` in `timeZone`: the day's first moment there (the kit's
    /// `DateRange.firstMoment(ofDay:in:)`). A day the zone's clocks skip whole, as Samoa's skipped 30 December 2011, has
    /// no moment there, and stands at its first moment in GMT, which skips no day; the range still holds the day, and
    /// loads it.
    nonisolated private static func pickerDate(ofDay day: String, in timeZone: TimeZone) -> Date {
        DateRange.firstMoment(ofDay: day, in: timeZone) ?? DateRange.firstMoment(ofDay: day, in: .gmt) ?? .distantPast
    }

    /// The chart's x-domain for the days `startISO` to `endISO` at `bucket` in `timeZone`: from the first moment of the
    /// first day's bucket to the last moment of the last day's, so it rounds out to the whole buckets the chart bins its
    /// bars in, in that zone (L106). Each day stands at the date its picker holds (``pickerDate(ofDay:in:)``).
    ///
    /// - Parameters:
    ///   - startISO: The range's first day, `yyyy-MM-dd`.
    ///   - endISO: The range's last day, `yyyy-MM-dd`.
    ///   - bucket: The granularity the sections were bucketed by.
    ///   - timeZone: The zone the chart is drawn in.
    /// - Returns: The domain's first and last moments.
    nonisolated static func chartDomain(startISO: String, endISO: String, bucket: DateBucket,
                                        in timeZone: TimeZone) -> (start: Date, end: Date) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return (startOfBucket(pickerDate(ofDay: startISO, in: timeZone), bucket: bucket, calendar: calendar),
                endOfBucket(pickerDate(ofDay: endISO, in: timeZone), bucket: bucket, calendar: calendar))
    }

    // MARK: - Loading

    /// Loads documents overlapping the current range and rebuilds the grouped sections.
    func reload() async {
        guard let pipeline else { return }
        isLoading = true
        loadFailed = false
        defer { isLoading = false }

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = rangeTimeZone
        // The two days the range holds, in order (`yyyy-MM-dd` sorts as its days do), and their first moments in the
        // zone the device is in now, whose distance chooses the sections' granularity (L102).
        let startISO = min(rangeStartDay, rangeEndDay)
        let endISO = max(rangeStartDay, rangeEndDay)
        let startDay = Self.pickerDate(ofDay: startISO, in: rangeTimeZone)
        let endDay = Self.pickerDate(ofDay: endISO, in: rangeTimeZone)
        let range = DateRange(earliest: startISO, latest: endISO)

        do {
            let rows = try await pipeline.documentsInDateRange(
                range,
                scopeVolumeIds: nil,
                ascending: ascending,
                limit: Self.loadLimit
            )
            isCapped = rows.count >= Self.loadLimit

            // Separate wide-span documents (multi-year editorial notes) from the
            // day-placeable set before grouping, so they neither pollute the date
            // sections nor the distribution chart.
            let (placed, spanning) = Self.partition(rows)

            // Among the day-placeable documents, peel off those whose interval pokes
            // outside the picked range (dates to a span). They are reported in a list
            // section rather than stretching the range-anchored chart.
            let (inRange, overflow) = Self.splitOverflow(placed, startISO: startISO, endISO: endISO)
            if isCapped {
                // Over the cap the rows are the range's first or last `loadLimit` by date, and the two sections held
                // only what of their kinds those rows held: newest first, 53 of the 760 documents that span more than a
                // year from March 15, 1961, to June 15, 1963, over a 553-volume index. Each is read whole, by the
                // list's own rules, in the order the sort below puts a load's in (L148, answer 623).
                spanningRows = try await pipeline.documentsInDateRange(range, scopeVolumeIds: nil, ascending: true,
                                                                       limit: .max, kind: .spansMoreThanAYear)
                overflowRows = try await pipeline.documentsInDateRange(range, scopeVolumeIds: nil, ascending: true,
                                                                       limit: .max, kind: .extendsBeyond)
            } else {
                spanningRows = spanning.sorted { $0.dateISO < $1.dateISO }
                overflowRows = overflow.sorted { $0.dateISO < $1.dateISO }
            }
            loadedStartISO = startISO
            loadedEndISO = endISO
            totalShown = inRange.count

            let viewBucket = Self.bucket(forDaysBetween: startDay, and: endDay, calendar: cal)
            loadedViewBucket = viewBucket
            // The chart's dates are moments, made in the zone the device is in as each is made; a change of zone makes
            // them again (`deviceTimeZoneChanged()`, L106).
            let domain = Self.chartDomain(startISO: startISO, endISO: endISO, bucket: viewBucket, in: rangeTimeZone)
            chartDomainStart = domain.start
            chartDomainEnd = domain.end
            groups = Self.group(inRange, viewBucket: viewBucket, ascending: ascending, timeZone: rangeTimeZone)

            if isCapped {
                // The list is truncated to `loadLimit`, but the distribution chart should
                // still reflect the whole range. Rebuild it from an aggregate COUNT query
                // (no row materialisation) and report the true total above the capped list.
                let counts = await FailureWords.passingOver("Counting a long Chronology’s documents") {
                    try await pipeline.dateBucketVolumeCounts(range, bucket: viewBucket, scopeVolumeIds: nil) } ?? []
                if !counts.isEmpty {
                    cachedChartCounts = counts
                    cachedViewBucket = viewBucket
                    let chart = Self.makeChart(fromCounts: counts,
                                               viewBucket: viewBucket,
                                               maxSeries: seriesCount,
                                               timeZone: rangeTimeZone)
                    chartBuckets = chart.buckets
                    chartSeries = chart.series
                    totalShown = counts.reduce(0) { $0 + $1.count }
                    chartShowsFullDistribution = true
                    // Precompute the hover magnifier's finer breakdown from aggregates, so it
                    // still works even though the document list (its usual source) is capped.
                    aggregatedMagnifierBars = await magnifierBars(
                        pipeline: pipeline, range: range, viewBucket: viewBucket, dayCounts: counts)
                } else {
                    // Defensive fallback: keep the row-derived chart if the aggregate
                    // query returned nothing (e.g. only spanning documents).
                    cachedChartCounts = nil
                    cachedViewBucket = nil
                    let chart = Self.makeChart(from: groups, maxSeries: seriesCount)
                    chartBuckets = chart.buckets
                    chartSeries = chart.series
                    chartShowsFullDistribution = false
                    aggregatedMagnifierBars = [:]
                }
            } else {
                cachedChartCounts = nil
                cachedViewBucket = nil
                let chart = Self.makeChart(from: groups, maxSeries: seriesCount)
                chartBuckets = chart.buckets
                chartSeries = chart.series
                chartShowsFullDistribution = false
                aggregatedMagnifierBars = [:]
            }
            hasLoaded = true
        } catch {
            #if DEBUG
            print("[ChronologyViewModel] the load failed: \(error)")
            #endif
            loadFailed = true
            groups = []
            spanningRows = []
            overflowRows = []
            chartBuckets = []
            chartSeries = []
            totalShown = 0
            chartShowsFullDistribution = false
            aggregatedMagnifierBars = [:]
            hasLoaded = true
        }
    }

    /// What a save of the loaded range as a working corpus does (decisions 184 and 185, L56): every
    /// document whose dates overlap it, read by `IndexingPipeline.documentDatesInDateRange(_:)`,
    /// which the list's limit does not cut, through the kit's rule
    /// (`ChronologyRangeSave.plan(entries:startISO:endISO:limit:)`), which cuts a range over the
    /// record's budget at the last whole day that fits. The rule runs off the main actor, since a
    /// range of the whole series reads every dated document. `nil` before a load, or when the read
    /// fails.
    func rangeSavePlan() async -> ChronologyRangeSave.Plan? {
        guard let pipeline, loadedRange != nil else { return nil }
        let startISO = loadedStartISO
        let endISO = loadedEndISO
        do {
            let entries = try await pipeline.documentDatesInDateRange(DateRange(earliest: startISO, latest: endISO))
            return await Task.detached(priority: .userInitiated) {
                ChronologyRangeSave.plan(entries: entries, startISO: startISO, endISO: endISO)
            }.value
        } catch {
            #if DEBUG
            print("[ChronologyViewModel] The range's documents could not be read for its save: \(error)")
            #endif
            return nil
        }
    }

    /// Re-folds the distribution chart for a new colored-series count without re-running
    /// the date query, by reusing the cached aggregate counts (capped path) or loaded
    /// `groups`. A no-op when the count is unchanged or no chart has been built yet.
    func applySeriesCount(_ count: Int) {
        guard count != seriesCount else { return }
        seriesCount = count
        if let counts = cachedChartCounts, let viewBucket = cachedViewBucket {
            let chart = Self.makeChart(fromCounts: counts, viewBucket: viewBucket, maxSeries: count,
                                       timeZone: rangeTimeZone)
            chartBuckets = chart.buckets
            chartSeries = chart.series
        } else if !groups.isEmpty {
            let chart = Self.makeChart(from: groups, maxSeries: count)
            chartBuckets = chart.buckets
            chartSeries = chart.series
        }
    }

    /// Builds the hover-magnifier breakdown for every chart bucket from aggregate counts,
    /// one granularity finer than the chart (year → months, month → days, day → volumes).
    /// Runs the finer query off the same range as the chart; reuses `dayCounts` for the
    /// day-bucket case so no extra query is needed.
    private func magnifierBars(
        pipeline: IndexingPipeline,
        range: DateRange,
        viewBucket: DateBucket,
        dayCounts: [(bucketKey: String, volumeId: String, count: Int)]
    ) async -> [String: [ChronologyMagnifierBar]] {
        switch viewBucket {
        case .year:
            let months = await FailureWords.passingOver("Counting a Chronology’s months") {
                try await pipeline.dateBucketVolumeCounts(range, bucket: .month, scopeVolumeIds: nil) } ?? []
            return Self.magnifierBarsByBucket(counts: months,
                                              parentPrefix: DateBucket.year.prefixLength,
                                              volumeBreakdown: false)
        case .month:
            let days = await FailureWords.passingOver("Counting a Chronology’s days") {
                try await pipeline.dateBucketVolumeCounts(range, bucket: .day, scopeVolumeIds: nil) } ?? []
            return Self.magnifierBarsByBucket(counts: days,
                                              parentPrefix: DateBucket.month.prefixLength,
                                              volumeBreakdown: false)
        case .day:
            return Self.magnifierBarsByBucket(counts: dayCounts,
                                              parentPrefix: DateBucket.day.prefixLength,
                                              volumeBreakdown: true)
        }
    }

    // MARK: - Grouping

    // The grouping, partition, overflow and chart rules are FRUSCoreKit's `ChronologyGrouping`, where
    // they moved line for line (FRUS Explorer Light, S24b); these are the names `reload()`, the view and
    // the suites call.

    /// Buckets `rows` into date sections: `ChronologyGrouping.group(_:viewBucket:ascending:locale:timeZone:)`, in the
    /// reader's own locale, each section's first moment in `timeZone` (L106).
    nonisolated private static func group(
        _ rows: [ChronologyRow],
        viewBucket: DateBucket,
        ascending: Bool,
        timeZone: TimeZone
    ) -> [ChronologyDateGroup] {
        ChronologyGrouping.group(rows, viewBucket: viewBucket, ascending: ascending, timeZone: timeZone)
    }

    /// Splits loaded rows into day-placeable and spanning documents: `ChronologyGrouping.partition(_:)`.
    nonisolated static func partition(
        _ rows: [ChronologyRow]
    ) -> (placed: [ChronologyRow], spanning: [ChronologyRow]) {
        ChronologyGrouping.partition(rows)
    }

    /// Splits day-placeable rows into those inside the range and those reaching past it:
    /// `ChronologyGrouping.splitOverflow(_:startISO:endISO:)`.
    nonisolated static func splitOverflow(
        _ placed: [ChronologyRow],
        startISO: String,
        endISO: String
    ) -> (inRange: [ChronologyRow], overflow: [ChronologyRow]) {
        ChronologyGrouping.splitOverflow(placed, startISO: startISO, endISO: endISO)
    }

    /// Whether a row reaches before or after the range: `ChronologyGrouping.overflowDirection(_:startISO:endISO:)`.
    nonisolated static func overflowDirection(
        _ row: ChronologyRow,
        startISO: String,
        endISO: String
    ) -> (leading: Bool, trailing: Bool) {
        ChronologyGrouping.overflowDirection(row, startISO: startISO, endISO: endISO)
    }

    /// The overflow chip's three counts: `ChronologyGrouping.overflowCounts(_:startISO:endISO:locale:)`.
    nonisolated static func overflowCounts(
        _ rows: [ChronologyRow],
        startISO: String,
        endISO: String,
        locale: Locale = .autoupdatingCurrent
    ) -> ChronologyOverflowCounts {
        ChronologyGrouping.overflowCounts(rows, startISO: startISO, endISO: endISO, locale: locale)
    }

    /// The spanning chip's headline: `ChronologyGrouping.spanningChipTitle(_:locale:)`.
    nonisolated static func spanningChipTitle(_ count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        ChronologyGrouping.spanningChipTitle(count, locale: locale)
    }

    /// The spanning chip's VoiceOver label: `ChronologyGrouping.spanningChipAccessibilityLabel(_:locale:)`.
    nonisolated static func spanningChipAccessibilityLabel(_ count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        ChronologyGrouping.spanningChipAccessibilityLabel(count, locale: locale)
    }

    /// The spanning section's header: `ChronologyGrouping.spanningSectionHeader`.
    nonisolated static var spanningSectionHeader: String {
        ChronologyGrouping.spanningSectionHeader
    }

    /// A date group's own rows one granularity finer: `ChronologyGrouping.magnifierBreakdown(for:locale:)`, in the
    /// reader's own locale.
    nonisolated static func magnifierBreakdown(for group: ChronologyDateGroup) -> [ChronologyMagnifierBar] {
        ChronologyGrouping.magnifierBreakdown(for: group)
    }

    /// The hover magnifier's bars from aggregate counts:
    /// `ChronologyGrouping.magnifierBarsByBucket(counts:parentPrefix:volumeBreakdown:locale:)`, in the reader's own locale.
    nonisolated static func magnifierBarsByBucket(
        counts: [(bucketKey: String, volumeId: String, count: Int)],
        parentPrefix: Int,
        volumeBreakdown: Bool
    ) -> [String: [ChronologyMagnifierBar]] {
        ChronologyGrouping.magnifierBarsByBucket(counts: counts, parentPrefix: parentPrefix,
                                                 volumeBreakdown: volumeBreakdown)
    }

    /// Start instant of the bucket containing `date`: `ChronologyGrouping.startOfBucket(_:bucket:calendar:)`.
    nonisolated static func startOfBucket(_ date: Date, bucket: DateBucket, calendar: Calendar) -> Date {
        ChronologyGrouping.startOfBucket(date, bucket: bucket, calendar: calendar)
    }

    /// End instant of the bucket containing `date`: `ChronologyGrouping.endOfBucket(_:bucket:calendar:)`.
    nonisolated static func endOfBucket(_ date: Date, bucket: DateBucket, calendar: Calendar) -> Date {
        ChronologyGrouping.endOfBucket(date, bucket: bucket, calendar: calendar)
    }

    /// The distribution chart from the placed date groups: `ChronologyGrouping.makeChart(from:maxSeries:)`.
    nonisolated static func makeChart(
        from groups: [ChronologyDateGroup],
        maxSeries: Int
    ) -> (buckets: [ChronologyChartBucket], series: [ChronologyChartSeries]) {
        ChronologyGrouping.makeChart(from: groups, maxSeries: maxSeries)
    }

    /// The distribution chart from aggregate counts:
    /// `ChronologyGrouping.makeChart(fromCounts:viewBucket:maxSeries:locale:timeZone:)`, in the reader's own locale,
    /// each bar's first moment in `timeZone`: the process's by default, as before (L106).
    nonisolated static func makeChart(
        fromCounts counts: [(bucketKey: String, volumeId: String, count: Int)],
        viewBucket: DateBucket,
        maxSeries: Int,
        timeZone: TimeZone = .current
    ) -> (buckets: [ChronologyChartBucket], series: [ChronologyChartSeries]) {
        ChronologyGrouping.makeChart(fromCounts: counts, viewBucket: viewBucket, maxSeries: maxSeries, timeZone: timeZone)
    }

    // MARK: - Volume Labelling

    /// The kit's `VolumeLabels.volumeTopicMaxLength`, under the name it had here.
    nonisolated static let volumeTopicMaxLength = VolumeLabels.volumeTopicMaxLength

    /// A concise, distinct, descriptive label for a volume: the kit's
    /// `VolumeLabels.distilledVolumeLabel(volumeId:subseries:title:)`, where the label's grammar and
    /// its history moved (FRUS Explorer Light, S23b), under the name every call site uses.
    nonisolated static func distilledVolumeLabel(volumeId: String, subseries: String, title: String) -> String {
        VolumeLabels.distilledVolumeLabel(volumeId: volumeId, subseries: subseries, title: title)
    }

    /// The label's two halves, apart, the topic uncut and the tag: the kit's
    /// `VolumeLabels.distilledVolumeLabelParts(volumeId:subseries:title:)`, under the name every call
    /// site uses.
    nonisolated static func distilledVolumeLabelParts(volumeId: String, subseries: String,
                                                      title: String) -> VolumeLabelParts {
        VolumeLabels.distilledVolumeLabelParts(volumeId: volumeId, subseries: subseries, title: title)
    }

    /// The view's grouping granularity for a range: `ChronologyGrouping.bucket(forDaysBetween:and:calendar:)`.
    nonisolated private static func bucket(forDaysBetween start: Date, and end: Date, calendar: Calendar) -> DateBucket {
        ChronologyGrouping.bucket(forDaysBetween: start, and: end, calendar: calendar)
    }
}
