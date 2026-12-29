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

import SwiftUI

/// The series' chronology beside the semantic map (#2119, row L76): every document dated to a single
/// day, on its day, a row a decade, coloured by the map's lens and scoped by the map's scope.
///
/// It is what `tools/series-maps/` draws for the website, drawn in the app for any scope the map
/// takes: each row names its densest month, shaded in the strip, and its busiest day, marked above
/// it, both computed from the counts (decision 370: no subject written by hand). The
/// line under it says what it places and what it counts and does not draw.
///
/// **A tap picks a day** (row L79; the owner's answer of 2026-12-01), the nearest day within a
/// fingertip's reach that carries a document, marked on its strip, and its card lists the day's
/// documents and opens Analytics' Chronology around it (`SeriesDayCard`).
///
/// **The chosen day's decade comes into view** (row L147): whenever the day changes, and when the strips first show
/// with a day already chosen, they scroll as little as it takes to show its row whole. Until L147 only a tap on a strip
/// chose a day, on a row the reader could see. *On the Map* now holds its document's day for the Timeline, often before
/// the strips are drawn, and the card's step to the next or previous day can cross into a decade out of view: in L147's
/// pictures the card named November 9, 1960, over strips that still showed the 1860s.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
///   1.1 — 2026-12-01 (row L79): a tap picks a day, marked on its strip, and its card is a sibling of
///          the strips, as the map's card is of the map
///   1.2 — 2026-12-04 (row L100): the day's card is the strips' bottom inset, so every decade scrolls above it, where
///          laid over the strips it hid the last ones for good; at a compact width the map's window draws the card
///          under the view instead (`showsCard`)
///   1.3 — 2026-12-18 (row L147): the strips scroll to the chosen day's decade
///   1.4 — 2026-12-25 (row L179): and to the first decade of a range of dates the maps are scoped to
///   1.5 — 2026-12-25 (R14): the line under the strips answers Increase Contrast (`StatusLineStyle`)
///   1.6 — 2026-12-28 (row L189, #2380): the line can be the page's to show (`showsLine`)
struct SeriesChronologyView: View {

    /// The views' model, which holds the strips.
    let model: SeriesViewsModel
    /// The window's doors, which the day's card opens.
    let actions: SeriesCardActions
    /// Whether the view draws the day's card at its scroll's foot: at a regular width. At a compact width the map's
    /// window draws it under the view, in the controls' place, so it covers none of the strips (row L100).
    var showsCard = true
    /// Whether the line that says how many documents the strips hold stands under them. Where the page folds what stands
    /// under a map, it is in the sheet that the folded line opens (row L189, #2380).
    var showsLine = true

    /// The strips' width on screen, which places the busiest day's marker.
    @State private var stripWidth: CGFloat = 0
    /// Whether the reader asked for less motion: the strips then jump to the chosen day's decade instead of gliding.
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The view's identifier, which the UI tests find it by.
    static let identifier = "seriesMaps.chronology"
    /// The line under it.
    static let captionIdentifier = "seriesMaps.chronology.caption"

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Color(red: Double(SeriesChronologyRaster.ground.x), green: Double(SeriesChronologyRaster.ground.y),
                      blue: Double(SeriesChronologyRaster.ground.z))
                if let strips = model.strips, let chronology = model.chronology {
                    ScrollViewReader { scroller in
                        ScrollView(.vertical) {
                            SeriesChronologyRows(
                                strips: strips, chronology: chronology, stripWidth: stripWidth,
                                selectedDay: model.selectedDay,
                                onTap: { decade, x in model.selectDay(decade: decade, x: x, stripWidth: stripWidth) },
                                onSelectDay: { model.selectDay($0) })
                                .padding(.horizontal, 16)
                                .padding(.vertical, 12)
                                .onGeometryChange(for: CGFloat.self) { proxy in
                                    SeriesChronologyRows.stripWidth(forRowsWidth: proxy.size.width - 32)
                                } action: { stripWidth = $0 }
                        }
                        // Outside the strips, as the map's card is a sibling of the map, so its buttons take their own
                        // taps; and their bottom inset (row L100), so the strips scroll on under it and every decade
                        // can be brought above it. As a sibling laid over them, the card hid the last decades for good.
                        // The strips still draw beside and beneath it. At a compact width the card is not here
                        // (`showsCard`).
                        .safeAreaInset(edge: .bottom, alignment: .leading, spacing: 0) {
                            if showsCard {
                                SeriesDayCard(model: model, actions: actions)
                            }
                        }
                        // The chosen day's decade into view (row L147): at once when the strips first show with a day
                        // chosen, so they open on its decade, and animated at each new day. The first call is the one
                        // whose day is unchanged. Measured on the Mac with its screen locked, an animated scroll did not
                        // run, and the strips opened on the 1860s. With no anchor the strips move as little as it takes
                        // to show the row whole, so a tap on a row already in view moves nothing. A turn later, so the
                        // rows are laid out to scroll to.
                        .onChange(of: model.selectedDay, initial: true) { previous, day in
                            guard let decade = SeriesChronologyRows.decade(holding: day, in: chronology) else { return }
                            let animation: Animation? = previous == day || reduceMotion ? nil : .default
                            Task { @MainActor in
                                withAnimation(animation) { scroller.scrollTo(decade, anchor: nil) }
                            }
                        }
                        // The first decade of a range of dates, at the top (row L179): over October 1962 the strips opened
                        // on the 1860s, and each row an iPhone could show said that it had none of the scope's documents.
                        // Where the strips first show with a day already chosen, that day's decade keeps its place.
                        .onChange(of: model.rangeFirstDay, initial: true) { previous, day in
                            guard previous != day || model.selectedDay == nil,
                                  let decade = SeriesChronologyRows.decade(holding: day, in: chronology) else { return }
                            let animation: Animation? = previous == day || reduceMotion ? nil : .default
                            Task { @MainActor in
                                withAnimation(animation) { scroller.scrollTo(decade, anchor: .top) }
                            }
                        }
                    }
                } else if let message = model.unavailable {
                    ContentUnavailableView(
                        SemanticMapCopy.unavailableTitle,
                        systemImage: "calendar",
                        description: Text(message))
                    .background(.regularMaterial)
                } else {
                    ProgressView {
                        Text(String(localized: "seriesMaps.pending", defaultValue: "Loading the series maps…"))
                    }
                    .controlSize(.large)
                    .padding(24)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                }
            }
            if showsLine, let chronology = model.chronology {
                Text(verbatim: SeriesMapsExport.chronologySummary(chronology, isScoped: model.scopeFlags != nil))
                    .font(.caption2)
                    .foregroundStyle(StatusLineStyle(isWarning: chronology.placed == 0))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 4)
                    .accessibilityIdentifier(Self.captionIdentifier)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Self.identifier)
    }
}

/// The chronology's rows: a decade's name, its strip, with the busiest day marked above it, and under the strip the
/// line naming its densest month and busiest day. Shared by the view and the figure, so the figure is a
/// picture of what the reader saw; the figure passes no selection and no taps.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
///   1.1 — 2026-12-01 (row L79): the selected day's mark, a strip's tap, and VoiceOver's way to a
///          decade's busiest day
///   1.2 — 2026-12-03 (row L93): the busiest day's mark has a lane of its own between the row's line and its
///          strip (`labelSpacing`), where it sat on the line's words, on screen and in the figure (the sitting's A4)
///   1.3 — 2026-12-04 (row L100): a row's labels stack, each whole, where their one line does not fit, as on a phone
///   1.4 — 2026-12-17 (row L137, #2245, the owner's answer 651): a row's line sits under its own strip, as its
///          caption (``lineGap``); over the strip it sat as near the strip above, and read as that one's. The mark's
///          lane stays over the strip (``markerLane``, once `labelSpacing`), and under a scope a decade with none of
///          the scope's documents says so (``labels(_:isScoped:)``)
///   1.5 — 2026-12-18 (row L147): the rows are keyed by their decade, which the view scrolls to, and
///          ``decade(holding:in:)`` finds the row that holds a day
///   1.6 — 2026-12-25 (R14, the owner's answer 901): a decade's name is whole in its column at every text size
struct SeriesChronologyRows: View {

    /// The decades' strips.
    let strips: SeriesChronologyRaster.Strips
    /// The chronology they were drawn from.
    let chronology: SeriesChronology
    /// A strip's width in points, for the busiest day's marker; `0` before it is measured.
    let stripWidth: CGFloat
    /// The selected day, marked on its strip, or `nil`.
    var selectedDay: Int32? = nil
    /// A tap on a strip: its decade, and where the tap landed in points from the strip's left edge.
    var onTap: ((Int, CGFloat) -> Void)? = nil
    /// Selects a day directly: VoiceOver's way to a decade's busiest day, since a column is narrower
    /// than a point and cannot be found by touch.
    var onSelectDay: ((Int32) -> Void)? = nil

    /// The decade names' column.
    nonisolated static let labelColumn: CGFloat = 52
    /// The space between the names and the strips.
    nonisolated static let spacing: CGFloat = 8
    /// A strip's height in points.
    nonisolated static let stripHeight: CGFloat = 48
    /// The busiest day's mark's lane above each strip (row L93, the sitting's A4). Until row L137 it was the space
    /// between the row's line and its strip, and before L93 it was 4 points, where the mark, centred 3 points above
    /// the strip and 6 tall, sat on the line's last points: "16▼7 documents" in the 1900s row.
    nonisolated static let markerLane: CGFloat = 10
    /// The space between a strip and its row's line under it (row L137, #2245, the owner's answer 651).
    nonisolated static let lineGap: CGFloat = 4
    /// The space between a row's line and the next row's lane, which sets the next decade apart from this one.
    nonisolated static let rowSpacing: CGFloat = 10
    /// How far above the strip's top the busiest day's mark is centred: the middle of its lane.
    nonisolated static let markerLift: CGFloat = 5
    /// The busiest day's mark's size, its frame pinned to it so the lane holds it whatever the glyph's own bounds.
    nonisolated static let markerSize: CGFloat = 6

    /// The text's colours, fixed: the rows are drawn on the map's dark ground in either appearance.
    private static let text = Color(white: 0.92)
    /// The quieter text.
    private static let dimText = Color(white: 0.66)

    /// A strip's width, given the rows' own. Nonisolated, as the constants it reads are, since the view's geometry
    /// closure calls it off the main actor.
    /// - Parameter width: The rows' width.
    /// - Returns: The strips' width.
    nonisolated static func stripWidth(forRowsWidth width: CGFloat) -> CGFloat {
        max(0, width - labelColumn - spacing)
    }

    /// The rows' height, for a figure: 88 points a row. That holds a row of 85.5, its mark's lane, its strip, the
    /// line under it and the space before the next (row L137, #2245), as it held the 81 a row took with its line above.
    /// - Parameter rows: The decades.
    /// - Returns: The height in points.
    nonisolated static func height(rows: Int) -> CGFloat {
        CGFloat(rows) * (markerLane + stripHeight + 30) + 8
    }

    /// The decade whose row holds a day: what the view scrolls to when the day is chosen (row L147).
    /// - Parameters:
    ///   - day: The day (``SeriesMapArtifacts/day(year:month:day:)``), or `nil`.
    ///   - chronology: The rows.
    /// - Returns: The decade's first year, which is its row's identity, or `nil` for no day or a day outside every
    ///   row: before 1860, or after the series' last decade.
    nonisolated static func decade(holding day: Int32?, in chronology: SeriesChronology) -> Int? {
        guard let day else { return nil }
        return chronology.rows.first { holds($0, day: day) }?.decade
    }

    /// Whether a row's days include a day, as the selected day's mark and the view's scroll both ask.
    /// - Parameters:
    ///   - row: The decade.
    ///   - day: The day.
    /// - Returns: `true` when the day falls in the decade.
    nonisolated static func holds(_ row: SeriesChronology.DecadeRow, day: Int32) -> Bool {
        day >= row.firstDay && Int(day - row.firstDay) < row.dayCount
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Self.rowSpacing) {
            // Keyed by the decade, which the view scrolls to when a day of it is chosen (row L147): a
            // `ScrollViewReader` finds a row by its `ForEach` key. Keyed by position, with the decade as each row's
            // `.id`, the scroll found no row, and the strips stayed on the 1860s.
            ForEach(Array(zip(chronology.rows, strips.images)), id: \.0.decade) { decadeRow, image in
                row(decadeRow, image: image)
            }
        }
    }

    /// One decade: its name at its strip's foot, the strip under the busiest day's mark's lane, and under the strip
    /// the line, its caption.
    private func row(_ row: SeriesChronology.DecadeRow, image: CGImage) -> some View {
        let labels = Self.labels(row, isScoped: strips.isScoped)
        return VStack(alignment: .leading, spacing: Self.lineGap) {
            HStack(alignment: .bottom, spacing: Self.spacing) {
                Text(verbatim: SeriesMapsExport.decadeName(row.decade))
                    .font(.caption.monospacedDigit().weight(.medium))
                    .foregroundStyle(Self.text)
                    // Whole in its column at any text size: at the largest it was set a digit to a line, and stood in the
                    // place of the strip.
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                    .frame(width: Self.labelColumn, alignment: .trailing)
                    .padding(.bottom, 2)
                Image(decorative: image, scale: 1)
                    .resizable()
                    .interpolation(.medium)
                    .frame(height: Self.stripHeight)
                    .overlay(alignment: .topLeading) { busiestDayMarkers(row) }
                    .overlay(alignment: .topLeading) { selectedDayMarker(row) }
                    .contentShape(Rectangle())
                    .onTapGesture(coordinateSpace: .local) { location in onTap?(row.decade, location.x) }
                    // The mark's lane, over the strip whose day it points to.
                    .padding(.top, Self.markerLane)
            }
            // Under its own strip, as its caption (row L137, #2245, the owner's answer 651). Over it, the line sat as
            // near the strip above as its own, 10 points from each, and read as the strip above's.
            //
            // One line where it fits, as on an iPad, the Mac and every figure, whose height counts one
            // (``height(rows:)``); else the labels one under another, each whole (row L100). At a phone's
            // width the line held about 55 of its 90 characters, and cut the busiest day from nearly every row.
            ViewThatFits(in: .horizontal) {
                Text(verbatim: labels.joined(separator: "  ·  "))
                    .lineLimit(1)
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(labels, id: \.self) { label in
                        Text(verbatim: label)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .font(.caption2)
            .foregroundStyle(Self.dimText)
            .padding(.leading, Self.labelColumn + Self.spacing)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel(row))
        .accessibilityActions {
            if let onSelectDay, let day = row.busiestDays.first {
                Button(String(localized: "seriesMaps.chronology.a11y.busiestDay",
                              defaultValue: "Show the busiest day")) { onSelectDay(day) }
            }
        }
    }

    /// A line through the selected day's column, when the day is in this decade.
    @ViewBuilder
    private func selectedDayMarker(_ row: SeriesChronology.DecadeRow) -> some View {
        if stripWidth > 0, let day = selectedDay, Self.holds(row, day: day) {
            let offset = CGFloat(day - row.firstDay) + 0.5
            Rectangle()
                .fill(Color.white)
                .frame(width: 1.5, height: Self.stripHeight + 6)
                .shadow(color: .black.opacity(0.8), radius: 2)
                .position(x: offset / CGFloat(SeriesChronologyRaster.stripWidth) * stripWidth, y: Self.stripHeight / 2)
                .allowsHitTesting(false)
        }
    }

    /// A row's labels: its densest month and its busiest day, or that it has none.
    ///
    /// Under a scope a strip still draws the whole series' documents, in gray beneath the scope's, so a decade with
    /// none of the scope's says that, and not that it has none at all (row L137, #2245, the owner's answer 651).
    /// - Parameters:
    ///   - row: The decade.
    ///   - isScoped: Whether the row counts a scope's documents (``SeriesChronologyRaster/Strips/isScoped``).
    /// - Returns: The labels, in the order the line gives them.
    nonisolated static func labels(_ row: SeriesChronology.DecadeRow, isScoped: Bool) -> [String] {
        var labels: [String] = []
        if let month = row.densestMonth { labels.append(SeriesMapsExport.densestMonthLabel(month)) }
        if let day = SeriesMapsExport.busiestDayLabel(days: row.busiestDays, documents: row.busiestDayDocuments) {
            labels.append(day)
        }
        if labels.isEmpty, isScoped {
            labels.append(String(localized: "seriesMaps.chronology.emptyDecade.scoped",
                                 defaultValue: "No document in scope placed in this decade"))
        } else if labels.isEmpty {
            labels.append(String(localized: "seriesMaps.chronology.emptyDecade",
                                 defaultValue: "No document placed in this decade"))
        }
        return labels
    }

    /// A small mark above each of the row's busiest days.
    @ViewBuilder
    private func busiestDayMarkers(_ row: SeriesChronology.DecadeRow) -> some View {
        if stripWidth > 0 {
            ForEach(row.busiestDays, id: \.self) { day in
                let offset = CGFloat(day - row.firstDay) + 0.5
                Image(systemName: "arrowtriangle.down.fill")
                    .resizable()
                    .scaledToFit()
                    .frame(width: Self.markerSize, height: Self.markerSize)
                    .foregroundStyle(Self.text)
                    .position(x: offset / CGFloat(SeriesChronologyRaster.stripWidth) * stripWidth, y: -Self.markerLift)
            }
        }
    }

    /// What the row says to VoiceOver: its decade, its documents and its two labels.
    private func accessibilityLabel(_ row: SeriesChronology.DecadeRow) -> String {
        ([SeriesMapsExport.decadeName(row.decade) + ": " + CountCopy.documents(row.documents)]
            + Self.labels(row, isScoped: strips.isScoped)).joined(separator: ". ")
    }
}
