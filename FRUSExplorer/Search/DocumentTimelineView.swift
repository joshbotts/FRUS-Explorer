// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import Charts

// MARK: - DocumentTimelineView

/// Chronological visualisation of a document set using Swift Charts.
///
/// Displays documents grouped by year in two switchable modes:
/// - **Chart**: bar chart with year on the x-axis and document count on the y-axis.
/// - **List**: scrollable list with year-section headers; each row is tappable when
///   an `onSelect` handler is provided.
///
/// Documents without a machine-readable date in `document_dates` are excluded from
/// both modes. An undated-count footnote appears at the bottom when any documents
/// are excluded.
///
/// Date data is loaded asynchronously via `AppState.indexingPipeline`
/// (`IndexingPipeline.datesByDocumentKey(_:)`). The view automatically reloads
/// when the `items` array changes identity (first-10-ID fingerprint).
///
/// ## Platform placement
/// - **Search**: replaces the results list when the timeline toolbar button is active.
/// - **Collections**: presented as a sheet from the Documents section header button.
///
/// Version history:
///   1.0 — Session 88
///   1.1 — 2026-12-29 (row L188, #2401): VoiceOver stops at each year of the chart, or at each decade where it shows more than ten
///   1.2 — 2026-12-30 (row L210, the owner's answer 1069): dates that can't be read are said, with *Retry*, where none of the
///         documents was said to have one
///   1.3 — 2026-12-31 (row L199, #2410): the dates come through the search service, as the list did
///   1.4 — 2026-12-31 (row L200): a host can keep whether it's a chart or a list (`mode`), as Search does for a phone that is
///         turned, and the list says when it comes up, to be put back where the reader had it (`ComesUpInReading`)
///   1.5 — 2027-01-02 (row L217): the chart has an audio graph, which its stops had left it without
struct DocumentTimelineView: View {

    // MARK: - Item Model

    /// Minimal document info required for timeline display.
    struct Item: Identifiable, Equatable {
        let volumeId: String
        let documentId: String
        let header: String
        var id: String { "\(volumeId)/\(documentId)" }
    }

    // MARK: - Display Mode

    /// The two presentations the mode picker switches between.
    enum DisplayMode {
        /// Bar chart of documents per year.
        case chart
        /// Year-sectioned list of the documents.
        case list

        /// Localised name of the mode: its segment's title, and the segment's accessibility label.
        var label: String {
            switch self {
            case .chart: return String(localized: "timeline.mode.chart", defaultValue: "Chart")
            case .list: return String(localized: "timeline.mode.list", defaultValue: "List")
            }
        }
    }

    // MARK: - Internal Year Grouping

    private struct YearSection: Identifiable {
        let year: Int
        let items: [Item]
        var id: Int { year }
        var count: Int { items.count }
    }

    // MARK: - Inputs

    let items: [Item]
    /// Called when the user taps a document row in list mode. Pass `nil` to disable tapping.
    var onSelect: ((Item) -> Void)? = nil
    /// Chart or list, where the host keeps it for a view made in this one's place (row L200). It's this view's own otherwise.
    var mode: Binding<DisplayMode>? = nil

    // MARK: - State

    @Environment(AppState.self) private var appState
    @State private var yearSections: [YearSection] = []
    @State private var undatedCount: Int = 0
    @State private var isLoading = true
    /// Whether the documents' dates couldn't be read from the index (L210).
    @State private var isUnread = false
    @State private var ownMode: DisplayMode = .chart

    /// Chart or list: the host's, where it keeps one.
    private var displayMode: DisplayMode { mode?.wrappedValue ?? ownMode }

    // MARK: - Body

    var body: some View {
        Group {
            if isLoading {
                ProgressView(String(localized: "timeline.loading",
                                    defaultValue: "Loading timeline\u{2026}"))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if isUnread {
                UnreadListView(title: ChronologyCopy.failedTitle, sentence: FailureWords.documentDatesNotRead) {
                    Task { await loadTimeline() }
                }
            } else if yearSections.isEmpty {
                ContentUnavailableView(
                    String(localized: "timeline.empty.title",
                           defaultValue: "No Dated Documents"),
                    systemImage: "calendar.badge.exclamationmark",
                    description: Text(
                        String(localized: "timeline.empty.detail",
                               defaultValue: "None of these documents have machine-readable dates."))
                )
            } else {
                mainContent
            }
        }
        .task(id: itemsFingerprint) { await loadTimeline() }
    }

    // MARK: - Main Content

    @ViewBuilder
    private var mainContent: some View {
        VStack(spacing: 0) {
            // Mode picker
            Picker(String(localized: "timeline.modePicker", defaultValue: "View mode"),
                   selection: mode ?? $ownMode) {
                // Each segment carries its name as its accessibility label (#1381). The Mac named the
                // Word Cloud's unlabelled segments by their symbols' descriptions; these were not read.
                Label(DisplayMode.chart.label, systemImage: "chart.bar")
                    .tag(DisplayMode.chart)
                    .accessibilityLabel(DisplayMode.chart.label)
                Label(DisplayMode.list.label, systemImage: "list.bullet")
                    .tag(DisplayMode.list)
                    .accessibilityLabel(DisplayMode.list.label)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal)
            .padding(.top, 8)
            .padding(.bottom, 4)

            switch displayMode {
            case .chart: chartView
            case .list:  listView
            }

            if undatedCount > 0 { undatedNote }
        }
    }

    // MARK: - Chart Mode

    /// Earliest year present in the current result set, or `nil` when there's no
    /// dated data. Drives `chartXScale(domain:)` below so the axis always reflects
    /// the actual span of the displayed results rather than Swift Charts' default
    /// "nice round number" auto-scaling (which can pad the domain well past the
    /// real min/max and make a handful of results look lost in a mostly-empty chart).
    private var yearRange: ClosedRange<Int>? {
        guard let first = yearSections.first?.year, let last = yearSections.last?.year else {
            return nil
        }
        // yearSections is sorted ascending (built from `yearToItems.keys.sorted()`),
        // so first/last are the true min/max — no need to scan the whole array.
        return first...last
    }

    @ViewBuilder
    private var chartView: some View {
        Chart {
            ForEach(yearSections) { section in
                BarMark(
                    x: .value(String(localized: "timeline.x", defaultValue: "Year"),
                              section.year),
                    y: .value(String(localized: "timeline.y", defaultValue: "Documents"),
                              section.count)
                )
                .foregroundStyle(Color.accentColor)
            }
        }
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: min(yearSections.count, 10))) { value in
                AxisGridLine()
                AxisTick()
                AxisValueLabel {
                    if let year = value.as(Int.self) {
                        Text(verbatim: "\(year)").font(.caption2)
                    }
                }
            }
        }
        .chartYAxis {
            AxisMarks {
                AxisGridLine()
                AxisValueLabel()
            }
        }
        // Pin the x-axis domain to the actual earliest…latest year span of the
        // current results — not Swift Charts' automatic "nice number" padding,
        // which previously made the axis look like a fixed/generic range that
        // didn't track what was actually being displayed. When there's only a
        // single distinct year, widen by one on each side so the lone bar isn't
        // rendered edge-to-edge across the whole plot area.
        .chartXScale(domain: chartXDomain)
        .chartStops([stops], byDecade: false)
        .axChartDescriptor(graph: ChartAudioGraph(
            xLabel: String(localized: "timeline.x", defaultValue: "Year"),
            yLabel: String(localized: "timeline.y", defaultValue: "Documents"),
            series: [.init(name: String(localized: "timeline.sheet.title", defaultValue: "Timeline"), points: yearSections.map {
                AXChartPoint(label: String($0.year), x: Double($0.year), y: Double($0.count))
            })]
        ), title: String(localized: "timeline.sheet.title", defaultValue: "Timeline"))
        // Fill all available width — replaces the previous fixed-width
        // ScrollView(.horizontal) sizing (`max(300, count * 22pt)`), which left
        // the chart looking cramped and scrollable even when the window had
        // plenty of room to show every bar at once.
        .frame(maxWidth: .infinity, minHeight: 220, idealHeight: 220, maxHeight: .infinity)
        .padding()
    }

    /// What VoiceOver reads along the bars: each year with a document, or each decade of a longer chart, and how many it has.
    private var stops: [ChartStop] {
        guard let yearRange else { return [] }
        return ChartStop.stops(over: yearRange, byDecade: false) { years in
            let count = yearSections.filter { years.contains($0.year) }.reduce(0) { $0 + $1.count }
            return count == 0 ? nil : CountCopy.documents(count)
        }
    }

    /// The domain passed to `chartXScale(domain:)` — `yearRange` widened by one
    /// year on each side when the result set spans a single year, so a lone bar
    /// renders with visible margins instead of filling the entire plot area edge
    /// to edge. Falls back to a narrow placeholder range when there's no dated data
    /// (the chart shows `EmptyView`/the "no dated documents" message in that case,
    /// so this value is never actually plotted against).
    private var chartXDomain: ClosedRange<Int> {
        guard let range = yearRange else { return 0...1 }
        guard range.lowerBound != range.upperBound else {
            return (range.lowerBound - 1)...(range.upperBound + 1)
        }
        return range
    }

    // MARK: - List Mode

    @ViewBuilder
    private var listView: some View {
        List {
            ForEach(yearSections) { section in
                Section(String(section.year)) {
                    ForEach(section.items) { item in
                        Button {
                            onSelect?(item)
                        } label: {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.header.isEmpty ? item.documentId : item.header)
                                    .font(.body)
                                    .foregroundStyle(.primary)
                                    .lineLimit(2)
                                Text(item.volumeId)
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(.vertical, 1)
                            // #312 follow-up: full-row tap target — both modifiers, in this order
                            // (the frame widens this VStack to the row; contentShape makes the
                            // widened area hit-testable under `.buttonStyle(.plain)`).
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(onSelect == nil)
                    }
                }
            }
        }.measuresLastRows()
        .modifier(ComesUpInReading())
        #if os(iOS)
        .listStyle(.insetGrouped)
        #else
        .listStyle(.inset)
        #endif
    }

    // MARK: - Undated Note

    private var undatedNote: some View {
        let s = undatedCount == 1 ? "" : "s"
        return Text(
            String(localized: "timeline.undated",
                   defaultValue: "\(undatedCount) document\(s) without a reliable date excluded from the timeline.")
        )
        .font(.caption)
        .foregroundStyle(.secondary)
        .padding(.horizontal)
        .padding(.vertical, 6)
    }

    // MARK: - Data Loading

    private var itemsFingerprint: String {
        "\(items.count):\(items.prefix(10).map { $0.id }.joined(separator: ","))"
    }

    private func loadTimeline() async {
        isLoading = true
        isUnread = false
        yearSections = []
        undatedCount = 0
        guard let index = appState.searchService, !items.isEmpty else {
            isLoading = false
            return
        }
        let pairs = items.map { (volumeId: $0.volumeId, documentId: $0.documentId) }
        let dates: [String: String]
        do {
            dates = try await index.datesByDocumentKey(pairs)
        } catch {
            FailureWords.note(error, "Reading the dates of a timeline’s documents")
            isUnread = true
            isLoading = false
            return
        }

        var yearToItems: [Int: [Item]] = [:]
        var undated = 0
        for item in items {
            if let iso = dates[item.id], let year = Self.parseYear(iso) {
                yearToItems[year, default: []].append(item)
            } else {
                undated += 1
            }
        }
        yearSections = yearToItems.keys.sorted().map {
            YearSection(year: $0, items: yearToItems[$0]!)
        }
        undatedCount = undated
        isLoading = false
    }

    private static func parseYear(_ iso: String) -> Int? {
        guard iso.count >= 4 else { return nil }
        return Int(iso.prefix(4))
    }
}
