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

/// The map's other layout: the corpus laid along a semantic axis, with time up the side.
///
/// The rules `SemanticMapModel.setSlice(axis:yearForVolume:reapplyLens:)` lays a slice out by, and the
/// scale, the ticks and the caveat `SemanticMapSpikeView` labels it with, out of the app, so that a host
/// that draws the slice elsewhere lays it out and labels it as the app does.
///
/// **x is the projection, y is the document's own date** (row L179, the owner's answer 758) — the design's "drive the
/// x-axis with it while y stays date". The dates are `series-dates.bin`'s, which has every document of the series, downloaded
/// or not, so the height means one thing for every row:
/// - a document dated to a day sits at that day, and one dated to a span at the middle of its span;
/// - the axis starts on January 1, 1860, as the series' chronology does (``SeriesChronology/firstDecade``). The series has
///   455 documents dated before then, the oldest of 1620, and an axis that reached them would leave 36% of the height to the
///   other 314,161 (the owner's answer 896). They sit in a strip below the axis, whose label says what it holds, and so
///   would a document with no date, of which the bundled file has none;
/// - a span is before 1860 when all of it is, as a range of dates counts it (``SemanticMapDateRange/holds(_:)``), so the
///   strip's label and that scope give one number. Seven spans begin before 1860 and end after it: they are on the axis,
///   and the five whose middle is earlier than its first day stand at its foot.
///
/// **Until L179 the height was the middle year the document's volume covers** (``SemanticMapVolumes/coverageYear(of:)``),
/// from a time when a document's own date was known only once its volume was indexed. That put the whole series on 123
/// lines: *Japan, 1931–1941*, volume I, has 679 documents of eleven years, and all of them stood at 1936. That layout stays
/// for a host whose dates can't be read (``layout(along:map:index:corpus:yearForVolume:)``), with sentences that say what
/// it is, since each reads the layout's own scale (``Scale/height``).
///
/// Version history:
///   1.0 — 2026-11-24: FRUS Explorer Light's S28a — out of `SemanticMapModel` (the layout, its scale,
///          the gutter and a year's place) and `SemanticMapSpikeView` (the ticks and the caveat), which
///          call it
///   1.1 — 2026-11-27: row L32 of the plan of record from 2026-11-25 (#1986) — the layout's year span is
///          taken from the dated volumes alone, so a slice with none lays out rather than trapping; the
///          scale says whether any volume is dated (`Scale.hasDatedYears`), and its ticks are none
///          without one (`tickYears(for:)`)
///   1.2 — 2026-12-23: row L176 (the owner's answer 831) — the caveat is the figure's own two sentences, so the screen
///          and the file say one thing, and no longer gives the artifact's width in bits
///   1.3 — 2026-12-25: row L179 (the owner's answer 758) — each document at its own date
///          (``layout(along:map:corpus:dates:)``), on a scale of days (``Scale/Height/documentDates(_:)``) whose ticks are
///          closer together, with the documents of before 1860 in the strip; ``stripContents(_:locale:)`` says what the
///          strip holds
public enum SemanticMapSlice {

    /// What a slice's height measures, the years it spans, and how many documents fell outside them.
    ///
    /// **This is what makes the slice a labelled chart** (UI review X-5 / MR-13): the ticks, the
    /// gutter note and the caveat all read these rather than re-deriving them, so the scale on
    /// screen is the scale the layout used — the same one-source rule the scope mask follows.
    public struct Scale: Equatable, Sendable {

        /// What up and down is on a slice (row L179). Every label and sentence of a slice reads it, so none says the one of
        /// a layout by the other.
        public enum Height: Equatable, Sendable {
            /// Each document's own date, on an axis from the first of these days to the last.
            case documentDates(ClosedRange<Int32>)
            /// The middle year each document's volume covers, for a host whose documents' dates can't be read.
            case volumeYears
        }

        /// The first year on the axis: of the days' first, or the earliest coverage-midpoint year among dated volumes; 0
        /// when nothing is dated.
        public let minYear: Int
        /// The last, or 0 when nothing is dated.
        public let maxYear: Int
        /// Documents laid out in the gutter for want of a date: their own, or a parseable coverage year of their volume's.
        public let undatedCount: Int
        /// Whether anything on the slice is dated: a document on the axis, or a volume with a coverage year.
        ///
        /// **Without one there is no year range to label** (#1986): every row is in the gutter, and
        /// the scale's 0 and 0 are a convention, not years. The ticks read it
        /// (``SemanticMapSlice/tickYears(for:)``), so such a slice is not labelled with a year 0.
        public let hasDatedYears: Bool
        /// What up and down is.
        public let height: Height
        /// On a slice by each document's own date, the documents dated before the axis's first day, which the gutter holds
        /// with the undated ones; 0 on a slice by the volumes' years.
        public let earlyCount: Int

        /// Creates a scale of the volumes' years.
        /// - Parameters:
        ///   - minYear: The earliest coverage-midpoint year among dated volumes, or 0 when none is dated.
        ///   - maxYear: The latest, or 0 when none is dated.
        ///   - undatedCount: Documents whose volume has no parseable coverage year.
        ///   - hasDatedYears: Whether any volume is dated.
        public init(minYear: Int, maxYear: Int, undatedCount: Int, hasDatedYears: Bool = true) {
            self.minYear = minYear
            self.maxYear = maxYear
            self.undatedCount = undatedCount
            self.hasDatedYears = hasDatedYears
            height = .volumeYears
            earlyCount = 0
        }

        /// Creates a scale of the documents' own dates (row L179).
        /// - Parameters:
        ///   - days: The axis's first day and its last.
        ///   - hasDatedYears: Whether any document is on the axis.
        ///   - earlyCount: Documents dated before the first day.
        ///   - undatedCount: Documents with no date.
        public init(days: ClosedRange<Int32>, hasDatedYears: Bool, earlyCount: Int, undatedCount: Int) {
            minYear = hasDatedYears ? SeriesMapArtifacts.civil(days.lowerBound).year : 0
            maxYear = hasDatedYears ? SeriesMapArtifacts.civil(days.upperBound).year : 0
            self.undatedCount = undatedCount
            self.hasDatedYears = hasDatedYears
            height = .documentDates(days)
            self.earlyCount = earlyCount
        }
    }

    /// A slice, laid out: where each row goes, and the scale that put it there.
    public struct Layout: Equatable, Sendable {
        /// Each row's grid position, in row order: x the projection, y the year.
        public let positions: [SIMD2<Int16>]
        /// The scale the positions were laid out at.
        public let scale: Scale
    }

    /// The normalised y of the gutter, the strip that holds what the axis can't: below every dated year, with a visible gap.
    public static let gutterY: Float = -0.96

    /// Where a dated year lands on the slice's normalised vertical axis.
    ///
    /// One function shared by the tick overlay and the tests, so the ticks cannot drift from the
    /// points they label; the layout places a row by the same arithmetic.
    /// On a slice by each document's own date a year lands on its January 1, so the documents of a year stand between its
    /// tick and the next year's place.
    /// - Parameters:
    ///   - year: The coverage-midpoint year, or the year that begins there.
    ///   - scale: The slice's recorded scale.
    /// - Returns: Normalised y in the dated band [-0.82, 1].
    public static func y(forYear year: Int, scale: Scale) -> Float {
        if case .documentDates(let days) = scale.height {
            return y(forDay: Double(SeriesMapArtifacts.day(year: year, month: 1, day: 1)), in: days)
        }
        let span = Float(max(1, scale.maxYear - scale.minYear))
        return -0.82 + (Float(year - scale.minYear) / span) * 1.82
    }

    /// Where a day lands on a slice by each document's own date (row L179): the layout's own arithmetic, and the ticks'.
    /// - Parameters:
    ///   - day: The day, as the series counts days; a half for a span whose middle falls between two.
    ///   - days: The axis's first day and its last.
    /// - Returns: Normalised y, in the dated band [-0.82, 1] for a day on the axis.
    static func y(forDay day: Double, in days: ClosedRange<Int32>) -> Float {
        let first = Double(days.lowerBound)
        let span = max(1, Double(days.upperBound) - first)
        return Float(-0.82 + (day - first) / span * 1.82)
    }

    /// Lays the corpus out along a semantic axis, each document at its own date (row L179, the owner's answer 758).
    ///
    /// Each row's x is its place along the axis, as the layout by the volumes' years has it. Its y is its date: its day, or
    /// the middle of its span, on an axis from January 1, 1860 (``SeriesChronology/firstDecade``) to the last date on the
    /// map. A row dated before then, all its days, or with no date, is in the gutter, and the scale counts each. A span that
    /// reaches the axis from before it, and whose middle doesn't, is at the axis's foot.
    ///
    /// - Parameters:
    ///   - axis: The axis to slice along.
    ///   - map: The mapped placements, for the row count.
    ///   - vectors: The bundled corpus tier, whose sign bits are projected.
    ///   - dates: Each row's days, in the map's row order: `series-dates.bin`, which the series maps hold to the map's
    ///     rows when they load.
    /// - Returns: One position per row, and the scale.
    public static func layout(along axis: SemanticAxis, map: SemanticMapVectors, corpus vectors: SemanticCorpusVectors,
                              dates: SeriesDates) -> Layout {
        let firstDay = SeriesMapArtifacts.day(year: SeriesChronology.firstDecade, month: 1, day: 1)
        // Each row's date, or `nil` for a row of the gutter. A row the dates don't reach has none.
        var middles = [Double?](repeating: nil, count: map.documentCount)
        var lastDay = firstDay
        var early = 0, onAxis = 0
        dates.forEachRange { row, days in
            guard row < middles.count, days.isDated else { return }
            guard days.last >= firstDay else { early += 1; return }
            let middle = max((Double(days.first) + Double(days.last)) / 2, Double(firstDay))
            middles[row] = middle
            onAxis += 1
            lastDay = max(lastDay, Int32(middle.rounded(.up)))
        }
        let days = firstDay...lastDay
        return Layout(
            positions: positions(along: axis, map: map, corpus: vectors) { row in
                middles[row].map { y(forDay: $0, in: days) }
            },
            scale: Scale(days: days, hasDatedYears: onAxis > 0, earlyCount: early,
                         undatedCount: map.documentCount - onAxis - early))
    }

    /// Lays the corpus out along a semantic axis by its volumes' years, for a host whose documents' dates can't be read; the
    /// app's slice since row L179 is ``layout(along:map:corpus:dates:)``.
    ///
    /// Each row's x is its sign bits' projection onto the axis, scaled to the band the corpus actually
    /// spans, and its y its volume's coverage year, with undated volumes in a gutter below every dated
    /// year. The grid is ``SemanticAxis/sliceExtent`` on each side.
    ///
    /// - Parameters:
    ///   - axis: The axis to slice along.
    ///   - map: The mapped placements, for the row count.
    ///   - index: The vector index, for each volume's rows.
    ///   - corpus: The bundled corpus tier, whose sign bits are projected.
    ///   - yearForVolume: A volume's coverage midpoint year, as ``SemanticMapVolumes/coverageYear(of:)``
    ///     gives it.
    /// - Returns: One position per row, and the scale.
    public static func layout(along axis: SemanticAxis, map: SemanticMapVectors,
                              index: SemanticVectorIndex, corpus vectors: SemanticCorpusVectors,
                              yearForVolume: (String) -> Int?) -> Layout {
        // Year per ROW, resolved once per volume rather than once per document: 553 lookups instead
        // of 314,616.
        var yearByRow = [Int16](repeating: 0, count: map.documentCount)
        var minYear = Int.max, maxYear = Int.min
        for volume in index.volumes {
            guard let rows = index.rows(forVolume: volume.volumeID),
                  let year = yearForVolume(volume.volumeID) else { continue }
            minYear = min(minYear, year); maxYear = max(maxYear, year)
            for row in rows where row < yearByRow.count { yearByRow[row] = Int16(clamping: year) }
        }
        // **The span is the dated volumes' alone** (#1986). With none dated the sentinels are still
        // `Int.max` and `Int.min`, and their difference trapped: never in the app while the manifest
        // dates all 553 volumes, and at once in a host whose catalogue gives no coverage year. No row
        // then has a year, so every one goes to the gutter and the span is never read.
        let hasDatedYears = minYear <= maxYear
        let yearSpan = Float(hasDatedYears ? max(1, maxYear - minYear) : 1)
        // Dated years occupy the upper band; undated volumes go to a GUTTER below it, separated by
        // a gap no dated year can occupy. The first version plotted them at the exact vertical
        // centre — an unknown date drawn *as* a mid-century date, on the surface whose header
        // exists to say what is and is not a measurement (UI review X-5, filed independently on
        // all three platforms).
        let positions = positions(along: axis, map: map, corpus: vectors) { row in
            let year = Int(yearByRow[row])
            guard year != 0 else { return nil }
            // Dated band: [-0.82, 1], leaving [-1, -0.9] to the gutter.
            let t = Float(year - minYear) / yearSpan
            return -0.82 + t * 1.82
        }
        return Layout(positions: positions,
                      scale: Scale(minYear: hasDatedYears ? minYear : 0,
                                   maxYear: hasDatedYears ? maxYear : 0,
                                   undatedCount: yearByRow.reduce(0) { $0 + ($1 == 0 ? 1 : 0) },
                                   hasDatedYears: hasDatedYears))
    }

    /// Each row's grid position on a slice: its place along the axis, and the height a layout gives it, or the gutter's.
    ///
    /// - Parameters:
    ///   - axis: The axis to slice along.
    ///   - map: The mapped placements, for the row count.
    ///   - vectors: The bundled corpus tier, whose sign bits are projected.
    ///   - height: A row's normalised y in the dated band, or `nil` for a row of the gutter.
    /// - Returns: One position per row, in row order.
    private static func positions(along axis: SemanticAxis, map: SemanticMapVectors,
                                  corpus vectors: SemanticCorpusVectors,
                                  height: (Int) -> Float?) -> [SIMD2<Int16>] {
        let extent = Float(SemanticAxis.sliceExtent)

        // Project first, then scale to what was actually observed. A sign-bit cosine against a
        // difference-of-centroids axis concentrates near zero — most of the corpus is unrelated to
        // both poles — so the true range is a narrow band and an unscaled slice is a vertical smear.
        // The ORDER along the axis is the content; the absolute magnitude of a sign-bit cosine is not
        // interpretable on its own, so filling the width costs no meaning. The caveat says it.
        var projections = [Float](repeating: 0, count: map.documentCount)
        var lowest = Float.greatestFiniteMagnitude
        var highest = -Float.greatestFiniteMagnitude
        vectors.withSignBits { base, count in
            for row in 0..<min(count, map.documentCount) {
                let value = axis.project(signBitsAt: base, row: row,
                                         bytesPerRow: vectors.bytesPerRow)
                projections[row] = value
                lowest = min(lowest, value)
                highest = max(highest, value)
            }
        }
        let spread = max(1e-6, highest - lowest)

        return (0..<map.documentCount).map { row in
            let x = ((projections[row] - lowest) / spread) * 2 - 1
            return SIMD2<Int16>(Int16(clamping: Int(x * extent)),
                                Int16(clamping: Int((height(row) ?? gutterY) * extent)))
        }
    }

    /// At most five round tick years spanning the observed range.
    /// - Parameters:
    ///   - min: Earliest dated year.
    ///   - max: Latest.
    /// - Returns: Rounded tick years within the range, ascending.
    public static func tickYears(min: Int, max: Int) -> [Int] {
        guard max > min else { return [min] }
        let span = max - min
        // A step that yields <= 5 ticks, rounded to decades where the span allows.
        let rough = Swift.max(1, span / 4)
        let step = rough <= 5 ? 5 : rough <= 10 ? 10 : rough <= 20 ? 20 : rough <= 25 ? 25 : 50
        let first = ((min + step - 1) / step) * step
        return Array(stride(from: first, through: max, by: step))
    }

    /// The tick years a slice's scale is labelled with: ``tickYears(min:max:)`` over its dated years,
    /// and none when no volume is dated (#1986), where the scale's 0 and 0 are no years.
    ///
    /// On a slice by each document's own date they are as close together as five allow (``dateTickYears(from:to:)``): every
    /// 25 years over the series, where the volumes' years had two ticks, 1900 and 1950.
    ///
    /// - Parameter scale: The slice's recorded scale.
    /// - Returns: Rounded tick years within the dated range, ascending, or none.
    public static func tickYears(for scale: Scale) -> [Int] {
        guard scale.hasDatedYears else { return [] }
        guard case .documentDates(let days) = scale.height else {
            return tickYears(min: scale.minYear, max: scale.maxYear)
        }
        return dateTickYears(from: days.lowerBound, to: days.upperBound)
    }

    /// The years to tick between two days (row L179): each year's January 1 that lies on the axis, at the smallest round step
    /// that gives five or fewer.
    ///
    /// - Parameters:
    ///   - first: The axis's first day.
    ///   - last: Its last.
    /// - Returns: The years, ascending; none where no January 1 lies between them.
    static func dateTickYears(from first: Int32, to last: Int32) -> [Int] {
        let opening = SeriesMapArtifacts.civil(first).year
        let earliest = SeriesMapArtifacts.day(year: opening, month: 1, day: 1) >= first ? opening : opening + 1
        let latest = SeriesMapArtifacts.civil(last).year
        guard earliest <= latest else { return [] }
        for step in [1, 2, 5, 10, 25, 50, 100, 250] {
            let years = Array(stride(from: (earliest + step - 1) / step * step, through: latest, by: step))
            if years.count <= 5 { return years }
        }
        return [earliest]
    }

    /// The caveat a slice carries on screen: what left to right is, how far to trust it, and what up and down is. The
    /// first two sentences are a slice's figure's (``SemanticMapExport/sliceAcross(from:to:)``,
    /// ``SemanticMapExport/sliceApproximate(_:)``).
    ///
    /// It gave the width of the artifact's signatures, first as a literal that #933 left at half its size, then read from
    /// the index, until row L176 (the owner's answer 831). A number of bits tells a reader nothing; that a small gap means
    /// little is what they need.
    ///
    /// - Parameters:
    ///   - negative: The volume at the low end, as ``SemanticMapExport/sliceVolumeNames(negative:positive:)`` names it.
    ///   - positive: The volume at the high end.
    ///   - height: What up and down is on the slice drawn, by its scale (``Scale/height``).
    /// - Returns: The sentences.
    public static func caveat(from negative: String, to positive: String, height: Scale.Height = .volumeYears) -> String {
        let vertical = switch height {
        case .documentDates:
            String(localized: "semanticMap.caveat.slice.vertical.dates",
                   defaultValue: "Up and down is each document’s date, with later dates higher. One dated to a span sits at the middle of its span.")
        case .volumeYears:
            String(localized: "semanticMap.caveat.slice.vertical.v2",
                   defaultValue: "Up and down is the middle year each document’s volume covers, with later years higher, not the document’s own date.")
        }
        return [SemanticMapExport.sliceAcross(from: negative, to: positive),
                SemanticMapExport.sliceApproximate(height), vertical].joined(separator: " ")
    }

    /// What a slice's strip holds, on its label and in the sentences that speak of it (row L179): "455 dated before 1860", in
    /// the words the chronology uses for what it leaves out, or `nil` when the strip is empty.
    ///
    /// - Parameters:
    ///   - scale: The slice's recorded scale, by the documents' own dates.
    ///   - locale: The locale that groups the counts.
    /// - Returns: The phrase.
    public static func stripContents(_ scale: Scale, locale: Locale = .autoupdatingCurrent) -> String? {
        guard case .documentDates(let days) = scale.height else { return nil }
        let held = [
            scale.earlyCount > 0
                ? SeriesMapsExport.early(scale.earlyCount, before: SeriesMapArtifacts.civil(days.lowerBound).year, locale: locale)
                : nil,
            scale.undatedCount > 0 ? SeriesMapsExport.undated(scale.undatedCount, locale: locale) : nil,
        ].compactMap { $0 }
        return held.isEmpty ? nil : held.formatted(.list(type: .and).locale(locale))
    }
}

/// The two ends of a slice's axis, and the three ways a pair of them is refused.
///
/// The rule `SemanticMapModel.setPole(volumeID:isPositive:yearForVolume:reapplyLens:)` applies, out of
/// the model, so that a host offering poles refuses them as the app does and in its words. Poles are
/// volumes, not the documents tapped: an axis runs between two volume centroids from the bundled tier
/// (``SemanticAxis/centroid(forVolume:index:corpus:)``).
///
/// **Refusing silently is what the app used to do, and it read as a broken button.** An axis needs two
/// volumes, so two documents from the same volume have no direction between them and drawing one would
/// be rounding error. That is a real constraint and worth stating, but the surface said nothing at all
/// — the reader chose "…to here" and the map simply did not change. The refusal stands; it explains
/// itself. And **two causes, two messages**: a volume the artifact carries no summary for was once
/// reported as two volumes being "too alike", a confident diagnosis of the wrong thing. A missing
/// centroid is a property of the build; a cancelling difference is a property of the two volumes.
///
/// Version history:
///   1.0 — 2026-11-24: FRUS Explorer Light's S28a — out of `SemanticMapModel.setPole`, which applies it
public enum SemanticMapPoles {

    /// Why a pair of poles drew no slice.
    public enum Refusal: String, CaseIterable, Sendable {
        /// Both ends are in one volume.
        case sameVolume
        /// The build carries no centroid for one of the two volumes.
        case noSummary
        /// The two volumes' centroids cancel, so there is no direction between them.
        case tooAlike

        /// What the reader is told, naming the cause and what to do.
        public var notice: String {
            switch self {
            case .sameVolume:
                return String(
                    localized: "semanticMap.axis.sameVolume",
                    defaultValue: "An axis runs between two volumes, and both of these documents are in the same one. Pick a document from a different volume as the second end.")
            case .noSummary:
                return String(
                    localized: "semanticMap.axis.noSummary",
                    defaultValue: "This version of the app has no language summary for one of these volumes, so it cannot place an axis between them. Try a different volume as that end.")
            case .tooAlike:
                return String(
                    localized: "semanticMap.axis.tooAlike",
                    defaultValue: "These two volumes were measured as so similar that there is no direction between them to lay the corpus along. Try two volumes you expect to differ.")
            }
        }
    }

    /// What a pair of poles comes to.
    public enum Resolution: Equatable, Sendable {
        /// One end or neither is set: a normal intermediate state, not a failure.
        case incomplete
        /// The pair is refused, for the reason given.
        case refused(Refusal)
        /// The pair is complete but the artifact is not loaded yet, so a centroid is missing because
        /// nothing has loaded and every refusal would name a cause it cannot know: remember the pair
        /// and ask again once the artifact is ready (W-2).
        case deferred(negative: String, positive: String)
        /// The axis to slice along.
        case axis(SemanticAxis)
    }

    /// Resolves a pair of poles.
    ///
    /// The same-volume refusal comes before the readiness gate on purpose: it is index-independent,
    /// and deferring it would swallow the one refusal a reader can meet before the load ends.
    ///
    /// - Parameters:
    ///   - negative: The low end's volume, if set.
    ///   - positive: The high end's volume, if set.
    ///   - isReady: Whether the bundled tier is loaded.
    ///   - centroid: A volume's centroid, as ``SemanticAxis/centroid(forVolume:index:corpus:)`` gives it.
    /// - Returns: What the pair comes to. A caller that set one end clears that end on a refusal, so the
    ///   reader's earlier choice survives.
    public static func resolve(negative: String?, positive: String?, isReady: Bool,
                               centroid: (String) -> [Float]?) -> Resolution {
        guard let negativeID = negative, let positiveID = positive else { return .incomplete }
        guard negativeID != positiveID else { return .refused(.sameVolume) }
        guard isReady else { return .deferred(negative: negativeID, positive: positiveID) }
        guard let negativeVector = centroid(negativeID),
              let positiveVector = centroid(positiveID) else { return .refused(.noSummary) }
        guard let axis = SemanticAxis.between(
            negative: negativeVector, negativeLabel: negativeID,
            positive: positiveVector, positiveLabel: positiveID) else { return .refused(.tooAlike) }
        return .axis(axis)
    }
}
