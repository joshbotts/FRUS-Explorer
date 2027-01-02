// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Charts
import SwiftUI
#if canImport(Accessibility)
import Accessibility
#endif

// MARK: - SeriesChartCard

/// A titled, captioned container for a single Series-analytics chart, keeping the
/// four "About the Series" dashboards visually consistent.
///
/// Extracted from the identical private `chartCard` helper that lived in all four
/// dashboards (#236). When `inspector` is non-nil the header gains a trailing "View
/// as table" button; tapping it calls `onInspect(inspector)`, letting each dashboard
/// keep ownership of its `inspectorData` sheet state. An optional `controls` slot sits
/// between the caption and the chart for any per-chart controls (empty by default —
/// this session's scope pickers live at the dashboard level, not per chart).
///
/// Version history:
///   1.0 — Session 3 / #236: extracted the shared chart card; title carries the
///          `.isHeader` accessibility trait
///   1.1 — Session 2026-08-10: #832(b) — the Audio Graph descriptor gains a
///          `View.axChartDescriptor` entry point for charts this card cannot host
///   1.2 — 2026-10-09: #1587 — a table that carries its chart's numbers
///          (`ChartInspectorData.audioGraph`) gives the descriptor from them; the column
///          parameters remain for a table that does not
///   1.3 — 2026-10-11: #1616 — the Corpus Analytics series and the mention trajectories state
///          their graphs too, so the modifier reads no cell of theirs
///   1.4 — 2026-12-23 (row L176, the owner's answer 865): optional lines under the chart (`notes`); and a chart's height
///          grows with the reader's text (`seriesChartHeight(_:)`), so that its legend no longer covers what follows it; and
///          the marks of the charts by decade (``SeriesDecadeChart``), a bar where there's one decade (answer 866)
///   1.5 — 2026-12-29 (row L188, #2401): what VoiceOver reads along a chart of shares, a decade at a time
///          (``SeriesDecadeChart/stops(_:in:)``)
struct SeriesChartCard<Controls: View, Content: View>: View {

    /// The chart's title, shown in the header and exposed as a VoiceOver heading.
    let title: String
    /// A one-line explanatory caption below the title.
    let caption: String
    /// Lines under the chart, for what a reader should know of the marks just seen. They are the card's and not the chart's,
    /// which is drawn again in the saved figure, over a plate that says the same.
    var notes: [String] = []
    /// The chart's tabular representation; when non-nil, a "View as table" button
    /// appears in the header and invokes `onInspect` with this value.
    let inspector: ChartInspectorData?
    /// Which inspector columns feed the Audio Graph descriptor — see
    /// `AXChartDescriptorModifier`. Read only for a table that states no graph of its own
    /// (`ChartInspectorData.audioGraph`), which since #1587 is the archival cards alone: the
    /// defaults fitted five of the eleven About the Series tables, gave the Publication lag chart
    /// its publication years as the series, and refused the other five, whose column 1 is a name.
    /// The archival ranking and bands tables carry their category NAME at column 1 and their
    /// count at column 2, so the default silently refused there for as long as the card has
    /// hosted them (#268: adopted in source, nothing delivered at runtime).
    var axLabelColumn: Int = 0
    var axValueColumn: Int = 1
    /// Invoked with `inspector` when the user taps "View as table" — the host opens
    /// its own `.sheet` from the value.
    let onInspect: (ChartInspectorData) -> Void
    /// Per-chart controls pinned between the caption and the chart (empty by default).
    @ViewBuilder let controls: () -> Controls
    /// The chart body.
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                if let inspector {
                    Button {
                        onInspect(inspector)
                    } label: {
                        Label(
                            String(localized: "series.inspector.viewTable", defaultValue: "View as table"),
                            systemImage: "tablecells"
                        )
                    }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)
                    .accessibilityLabel(Text(String(
                        localized: "series.inspector.viewTable.a11y",
                        defaultValue: "View \(title) as a table"
                    )))
                }
            }
            Text(caption)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            controls()
            // #268: the Audio Graph descriptor, derived from the same table the "View as table"
            // button shows — one adoption point for every Series chart rather than one per
            // dashboard. Charts whose inspector cells are not numeric get no descriptor rather
            // than a wrong one; see `AXChartDescriptorBuilder.points(from:)`.
            content()
                .modifier(AXChartDescriptorModifier(inspector: inspector, title: title,
                                                    labelColumn: axLabelColumn,
                                                    valueColumn: axValueColumn))
            ForEach(notes, id: \.self) { note in
                Text(note)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - SeriesChartHeight

/// A chart's height, which grows with the reader's text.
///
/// The axis's labels and the legend are text inside the chart's height, and grow when the reader's text does. In a height of
/// fixed points they took all of it at the largest size: the plot was a line across the page, and the legend was drawn on
/// over whatever followed, the next card's title until row L176 and then the line under the chart (``SeriesChartCard/notes``).
///
/// The scale is read where the chart is drawn. A saved figure is drawn at the standard text size, whatever the reader's is,
/// so its chart keeps the height its plate gives it.
private struct SeriesChartHeight: ViewModifier {
    /// The height at the standard text size.
    let height: CGFloat
    /// What 100 points come to at the reader's text size, which the labels and the legend grow by.
    @ScaledMetric(relativeTo: .caption) private var hundred: CGFloat = 100

    func body(content: Content) -> some View {
        content.frame(height: height * max(1, hundred / 100))
    }
}

extension View {
    /// The height of one of the *About the Series* charts, `height` at the standard text size and more where the reader's
    /// text is larger (``SeriesChartHeight``).
    func seriesChartHeight(_ height: CGFloat) -> some View {
        modifier(SeriesChartHeight(height: height))
    }
}

// MARK: - SeriesDecadeChart

/// The marks and the x-axis that the charts by decade share (`SeriesDecades`).
@MainActor
enum SeriesDecadeChart {

    /// A decade's share: a point of its band, or its part of the one bar that a chart draws for one decade. Swift Charts stacks
    /// either in the order the shares come.
    ///
    /// - Parameters:
    ///   - share: The share, from 0 to 1.
    ///   - decade: The decade's first year.
    ///   - x: The x-axis's name.
    ///   - y: The y-axis's name.
    ///   - decades: The decades the chart draws.
    @ChartContentBuilder
    static func share(_ share: Double, of decade: Int, x: String, y: String, in decades: SeriesDecades) -> some ChartContent {
        if decades.isOne {
            BarMark(x: .value(x, WholeDecades.bar(decade)), y: .value(y, share))
        } else {
            AreaMark(x: .value(x, decade), y: .value(y, share))
        }
    }

    /// A decade's count, a bar on its first year, and as wide as the bar of shares where it's the only one.
    ///
    /// - Parameters:
    ///   - count: The count.
    ///   - decade: The decade's first year.
    ///   - x: The x-axis's name.
    ///   - y: The y-axis's name.
    ///   - decades: The decades the chart draws.
    @ChartContentBuilder
    static func count(_ count: Int, of decade: Int, x: String, y: String, in decades: SeriesDecades) -> some ChartContent {
        if decades.isOne {
            BarMark(x: .value(x, WholeDecades.bar(decade)), y: .value(y, count))
        } else {
            BarMark(x: .value(x, decade), y: .value(y, count))
        }
    }

    /// What VoiceOver reads along a chart of shares: a stop for each decade, with its parts from the largest, "Central Decimal
    /// File 61%, Lot Files 12%". A part too small to be a percent is in the chart's table, and not here.
    ///
    /// - Parameters:
    ///   - parts: Each decade's parts, by name and as a share from 0 to 1, in any order.
    ///   - decades: The decades the chart draws.
    static func stops(_ parts: [(decade: Int, name: String, share: Double)], in decades: SeriesDecades) -> [ChartStop] {
        ChartStop.stops(over: years(decades), byDecade: true) { years in
            let shown = parts.filter { years.contains($0.decade) && $0.share >= 0.005 }.sorted { $0.share > $1.share }
            return shown.isEmpty ? nil : shown.map {
                "\($0.name) \($0.share.formatted(FloatingPointFormatStyle<Double>.Percent.percent.precision(.fractionLength(0))))"
            }.joined(separator: ", ")
        }
    }

    /// The years of the decades drawn, the first to the last, each of them whole.
    static func years(_ decades: SeriesDecades) -> ClosedRange<Int> {
        guard let first = decades.drawn.first, let last = decades.drawn.last else { return decades.years }
        return first...(last + 9)
    }

    /// The x-axis's lines and labels: where Swift Charts puts them, or at the one decade's first year, under its bar.
    @AxisContentBuilder
    static func axis(_ decades: SeriesDecades) -> some AxisContent {
        if decades.isOne {
            AxisMarks(values: decades.drawn) { _ in
                AxisGridLine()
                AxisTick()
                AxisValueLabel(format: SeriesChartKind.yearAxisFormat)
            }
        } else {
            AxisMarks { _ in
                AxisGridLine()
                AxisTick()
                AxisValueLabel(format: SeriesChartKind.yearAxisFormat)
            }
        }
    }
}

// MARK: - AXChartDescriptorModifier

/// Attaches an `AXChartDescriptor` when the chart's inspector table can supply one (#268).
///
/// A modifier rather than an inline `.accessibilityChartDescriptor` so the `canImport` guard and
/// the "no descriptor is better than a wrong one" refusal live in one place, and so charts with no
/// inspector — or with a non-numeric one — are simply untouched.
///
/// ``SeriesChartCard`` applies it for every chart it hosts. Charts that cannot be hosted by the
/// card — one inside a `List` section, where the section header is already the chart's heading and
/// the card's own title would render a second one — reach it through
/// ``SwiftUI/View/axChartDescriptor(inspector:title:)``.
struct AXChartDescriptorModifier: ViewModifier {
    let inspector: ChartInspectorData?
    let title: String
    /// The numbers of a chart that has no table, which is then made from them and from nothing else.
    var graph: ChartAudioGraph? = nil
    /// Which table column holds the x label / plotted value. The defaults (0, 1) fit the
    /// Series tables this shipped with. THEY DO NOT FIT the corpus analytics tables — there
    /// column 0 is the term and column 1 the period, and "1969" PARSES, so the default would
    /// have sonified years as values without a sound of complaint. Every adoption states its
    /// columns; `AXChartDescriptorTests` pins each table's indices against the real builders.
    ///
    /// **Read only for a table that states no graph.** The Corpus Analytics series table and the
    /// mention-trajectory table have stated theirs since #1616, because their Plotted column
    /// holds a share written for the reader's region, and `12,4` read back by column is 124. The
    /// columns their charts name here are the ones each graph is held to
    /// (`AnalyticsAudioGraphTests`), and no cell of theirs is read.
    var labelColumn: Int = 0
    var valueColumn: Int = 1
    /// Set for an interleaved multi-series table (a compare table, the trajectory table):
    /// rows split into one audio series per distinct value of this column. Without it such a
    /// table would flatten into one zig-zag series crossing every term — which parses cleanly
    /// and is wrong.
    var splitBySeriesColumn: Int? = nil

    func body(content: Content) -> some View {
        #if canImport(Accessibility)
        if let descriptor = builtDescriptor {
            content.accessibilityChartDescriptor(FixedChartDescriptor(descriptor))
        } else {
            content
        }
        #else
        content
        #endif
    }

    #if canImport(Accessibility)
    private var builtDescriptor: AXChartDescriptor? {
        if let graph { return AXChartDescriptorBuilder.descriptor(title: title, graph: graph) }
        guard let inspector else { return nil }
        // #1587: a table that carries the numbers its chart plots is read from them, never from
        // its formatted cells.
        if let graph = inspector.audioGraph {
            return AXChartDescriptorBuilder.descriptor(title: title, graph: graph)
        }
        let xLabel = inspector.columns.indices.contains(labelColumn)
            ? inspector.columns[labelColumn] : ""
        let yLabel = inspector.columns.indices.contains(valueColumn)
            ? inspector.columns[valueColumn] : ""
        if let seriesColumn = splitBySeriesColumn {
            guard let split = AXChartDescriptorBuilder.seriesSplit(
                from: inspector, seriesColumn: seriesColumn,
                labelColumn: labelColumn, valueColumn: valueColumn) else { return nil }
            return AXChartDescriptorBuilder.descriptor(
                title: title, xLabel: xLabel, yLabel: yLabel, namedSeries: split)
        }
        guard let points = AXChartDescriptorBuilder.points(
            from: inspector, labelColumn: labelColumn, valueColumn: valueColumn)
        else { return nil }
        return AXChartDescriptorBuilder.descriptor(
            title: title, xLabel: xLabel, yLabel: yLabel, points: points)
    }
    #endif
}

extension View {

    /// Attaches the Audio Graph descriptor to a chart that ``SeriesChartCard`` does not host (#268).
    ///
    /// Same refusal as the card's: a chart whose inspector table has no numeric value column gets
    /// **no** descriptor rather than a wrong one, because an audio graph missing points still
    /// sounds complete.
    ///
    /// - Parameters:
    ///   - inspector: The chart's tabular form — the same value its "View as table" button shows,
    ///     so the sonified series and the readable one cannot drift apart.
    ///   - title: The descriptor's title, normally the chart's own heading.
    func axChartDescriptor(
        inspector: ChartInspectorData?,
        title: String,
        labelColumn: Int = 0,
        valueColumn: Int = 1,
        splitBySeriesColumn: Int? = nil
    ) -> some View {
        modifier(AXChartDescriptorModifier(inspector: inspector, title: title,
                                           labelColumn: labelColumn, valueColumn: valueColumn,
                                           splitBySeriesColumn: splitBySeriesColumn))
    }

    /// The same for a chart that has no table, from the numbers it draws (row L217). One with stops of its own (`chartStops`) can need
    /// it: with them Chronology's chart lost the audio graph that Swift Charts makes.
    ///
    /// - Parameters:
    ///   - graph: The names of the axes, and what's drawn.
    ///   - title: The descriptor's title, normally the chart's own heading.
    func axChartDescriptor(graph: ChartAudioGraph, title: String) -> some View {
        modifier(AXChartDescriptorModifier(inspector: nil, title: title, graph: graph))
    }
}

#if canImport(Accessibility)
/// Wraps a prebuilt descriptor in the representable SwiftUI wants.
private struct FixedChartDescriptor: AXChartDescriptorRepresentable {
    let descriptor: AXChartDescriptor
    init(_ descriptor: AXChartDescriptor) { self.descriptor = descriptor }
    func makeChartDescriptor() -> AXChartDescriptor { descriptor }
    func updateChartDescriptor(_ descriptor: AXChartDescriptor) {}
}
#endif

extension SeriesChartCard where Controls == EmptyView {
    /// Convenience for a card with no per-chart controls.
    ///
    /// - Parameters:
    ///   - title: The chart title.
    ///   - caption: The explanatory caption.
    ///   - inspector: The chart's tabular representation, or `nil`.
    ///   - onInspect: Invoked with `inspector` when "View as table" is tapped.
    ///   - content: The chart body.
    init(
        title: String,
        caption: String,
        inspector: ChartInspectorData?,
        onInspect: @escaping (ChartInspectorData) -> Void,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.init(title: title, caption: caption, inspector: inspector,
                  onInspect: onInspect, controls: { EmptyView() }, content: content)
    }
}
