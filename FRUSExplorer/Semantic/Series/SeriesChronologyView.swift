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
/// it, both computed from the counts (decision 366: no subject written by hand). The
/// line under it says what it places and what it counts and does not draw.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
struct SeriesChronologyView: View {

    /// The views' model, which holds the strips.
    let model: SeriesViewsModel

    /// The strips' width on screen, which places the busiest day's marker.
    @State private var stripWidth: CGFloat = 0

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
                    ScrollView(.vertical) {
                        SeriesChronologyRows(strips: strips, chronology: chronology, stripWidth: stripWidth)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .onGeometryChange(for: CGFloat.self) { proxy in
                                SeriesChronologyRows.stripWidth(forRowsWidth: proxy.size.width - 32)
                            } action: { stripWidth = $0 }
                    }
                } else if let message = model.unavailable {
                    ContentUnavailableView(
                        String(localized: "seriesMaps.unavailable", defaultValue: "Series maps unavailable"),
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
            if let chronology = model.chronology {
                Text(verbatim: SeriesMapsExport.chronologySummary(chronology, isScoped: model.scopeFlags != nil))
                    .font(.caption2)
                    .foregroundStyle(chronology.placed == 0 ? Color.orange : Color.secondary)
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

/// The chronology's rows: a decade's name, the line naming its densest month and busiest day, and
/// its strip, with the busiest day marked. Shared by the view and the figure, so the figure is a
/// picture of what the reader saw.
///
/// Version history:
///   1.0 — 2026-12-01 (row L76, #2119): initial implementation
struct SeriesChronologyRows: View {

    /// The decades' strips.
    let strips: SeriesChronologyRaster.Strips
    /// The chronology they were drawn from.
    let chronology: SeriesChronology
    /// A strip's width in points, for the busiest day's marker; `0` before it is measured.
    let stripWidth: CGFloat

    /// The decade names' column.
    nonisolated static let labelColumn: CGFloat = 52
    /// The space between the names and the strips.
    nonisolated static let spacing: CGFloat = 8
    /// A strip's height in points.
    nonisolated static let stripHeight: CGFloat = 48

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

    /// The rows' height, for a figure.
    /// - Parameter rows: The decades.
    /// - Returns: The height in points.
    nonisolated static func height(rows: Int) -> CGFloat {
        CGFloat(rows) * (stripHeight + 34) + 8
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(zip(chronology.rows.indices, strips.images)), id: \.0) { index, image in
                row(chronology.rows[index], image: image)
            }
        }
    }

    /// One decade.
    private func row(_ row: SeriesChronology.DecadeRow, image: CGImage) -> some View {
        HStack(alignment: .bottom, spacing: Self.spacing) {
            Text(verbatim: SeriesMapsExport.decadeName(row.decade))
                .font(.caption.monospacedDigit().weight(.medium))
                .foregroundStyle(Self.text)
                .frame(width: Self.labelColumn, alignment: .trailing)
                .padding(.bottom, 2)
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: labels(row).joined(separator: "  ·  "))
                    .font(.caption2)
                    .foregroundStyle(Self.dimText)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Image(decorative: image, scale: 1)
                    .resizable()
                    .interpolation(.medium)
                    .frame(height: Self.stripHeight)
                    .overlay(alignment: .topLeading) { busiestDayMarkers(row) }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel(row))
    }

    /// The row's labels: its densest month and its busiest day, or that it has none.
    private func labels(_ row: SeriesChronology.DecadeRow) -> [String] {
        var labels: [String] = []
        if let month = row.densestMonth { labels.append(SeriesMapsExport.densestMonthLabel(month)) }
        if let day = SeriesMapsExport.busiestDayLabel(days: row.busiestDays, documents: row.busiestDayDocuments) {
            labels.append(day)
        }
        if labels.isEmpty {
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
                    .font(.system(size: 6))
                    .foregroundStyle(Self.text)
                    .position(x: offset / CGFloat(SeriesChronologyRaster.stripWidth) * stripWidth, y: -3)
            }
        }
    }

    /// What the row says to VoiceOver: its decade, its documents and its two labels.
    private func accessibilityLabel(_ row: SeriesChronology.DecadeRow) -> String {
        ([SeriesMapsExport.decadeName(row.decade) + ": " + CountCopy.documents(row.documents)]
            + labels(row)).joined(separator: ". ")
    }
}
