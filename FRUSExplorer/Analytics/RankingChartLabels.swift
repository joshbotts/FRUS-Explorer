// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Charts
import CoreGraphics
import Foundation
import SwiftUI

// MARK: - Heat-matrix column codes

/// Builds compact, horizontal, collision-free **column codes** for the cross-volume citation heat
/// matrix (`CrossReferenceAnalyticsView`), so its column axis can read left-to-right inside a narrow
/// cell instead of a rotated, truncated volume id.
///
/// Each code is the volume's coverage span in apostrophe form plus a distinguisher:
///  - a volume's number, taken **verbatim** from its manifest title — a Roman numeral, e.g.
///    `'55–57 II`, or a 1969–76 E-volume's E-number, e.g. `'69–76 E–13` (#1472);
///  - or, when the title carries no "Volume <N>" number, its first distinctive topic word
///    truncated to ≤6 characters — e.g. `'58–60 Wester`;
///  - a bare span/year when neither is available (the early annual volumes) — e.g. `'63`.
///
/// Two columns whose base codes would collide are escalated: first by appending more topic words
/// (`'61–63 Berlin`, or the two parts of an E-volume, `'69–76 E–5 Sub` and `'69–76 E–5 North`),
/// then — as a guaranteed-unique last resort — by appending the volume-id suffix (`'63 p1` vs
/// `'63 p2`), so no two columns ever render the same code. The full title still rides in each
/// label's `.help()`/VoiceOver text (supplied by the caller); this is only the visible glyph.
///
/// - Parameter columns: each column's stable `id` (e.g. `"frus1955-57v2"`), its `subseries` span
///   (`"1955-57"` or a single `"1861"`), the full manifest `title` (source of the volume number),
///   and its distilled `topic` (empty for the early annual "Papers Relating…" volumes). The view
///   builds each through `HeatMatrixColumnAxis.column(volumeId:entry:)`.
/// - Returns: a map from volume id to its rendered column code.
func matrixColumnCodes(
    _ columns: [(id: String, subseries: String, title: String, topic: String)]
) -> [String: String] {
    typealias Column = (id: String, subseries: String, title: String, topic: String)

    // Level-0 base code: span + (Roman numeral | first topic word | nothing).
    func base(_ c: Column) -> String {
        let years = matrixYearCode(c.subseries)
        if let numeral = firstVolumeNumeral(in: c.title) { return "\(years) \(numeral)" }
        if let word = matrixTopicWords(c.topic).first { return "\(years) \(String(word.prefix(6)))" }
        return years
    }
    // Escalated code: append the *next* distinctive token beyond what the base used, ≤6 chars so it
    // stays short enough for a narrow column. A numeral base ("years numeral") gains the first topic
    // word (two 1945 conference "Volume II"s → "'45 II Confer" / "'45 II Genera"); a topic-word base
    // ("years firstWord") gains the second topic word ("'58–60 Wester Europe" vs "…Hemisp").
    func expanded(_ c: Column) -> String {
        let years = matrixYearCode(c.subseries)
        let words = matrixTopicWords(c.topic)
        if let numeral = firstVolumeNumeral(in: c.title) {
            guard let first = words.first else { return "\(years) \(numeral)" }
            return "\(years) \(numeral) \(String(first.prefix(6)))"
        }
        var s = years
        if let first = words.first { s += " \(String(first.prefix(6)))" }
        if let second = words.dropFirst().first { s += " \(String(second.prefix(6)))" }
        return s
    }

    // Pass 1 — base codes.
    var baseCounts: [String: Int] = [:]
    let bases = columns.map { (id: $0.id, code: base($0)) }
    for b in bases { baseCounts[b.code, default: 0] += 1 }

    // Pass 2 — expand any shared base with topic words.
    var provisional: [String: String] = [:]
    var provisionalCounts: [String: Int] = [:]
    for (c, b) in zip(columns, bases) {
        let code = (baseCounts[b.code] ?? 0) > 1 ? expanded(c) : b.code
        provisional[c.id] = code
        provisionalCounts[code, default: 0] += 1
    }

    // Pass 3 — guaranteed-unique id-suffix fallback for anything still shared (e.g. two Part-only
    // annual volumes of the same year with no topic and no numeral).
    var result: [String: String] = [:]
    for c in columns {
        let code = provisional[c.id] ?? base(c)
        if (provisionalCounts[code] ?? 0) > 1 {
            var suffix = c.id
            if suffix.hasPrefix("frus") { suffix = String(suffix.dropFirst(4)) }
            if suffix.hasPrefix(c.subseries) { suffix = String(suffix.dropFirst(c.subseries.count)) }
            suffix = suffix.trimmingCharacters(in: CharacterSet(charactersIn: "-_ "))
            let years = matrixYearCode(c.subseries)
            result[c.id] = suffix.isEmpty ? years : "\(years) \(suffix)"
        } else {
            result[c.id] = code
        }
    }
    return result
}

/// The apostrophe-form coverage span for a subseries: `"1955-57"` → `"'55–57"`, `"1861"` → `"'61"`.
/// (Subseries spans use a hyphen with an already-2-digit end; the code uses an en-dash.)
private func matrixYearCode(_ subseries: String) -> String {
    // The elision mark is a RIGHT single quote (U+2019), matching the matrix caption in
    // `FRUSTheme` that explains these labels by example. A naive smart-quote pass turns a leading
    // `'` into a LEFT quote — `‘55` reads as an opening quotation mark, `’55` as the elided `19`.
    let parts = subseries.split(separator: "-", maxSplits: 1)
    if parts.count == 2 {
        return "\u{2019}\(parts[0].suffix(2))–\(parts[1].suffix(2))"
    }
    return "\u{2019}\(subseries.suffix(2))"
}

/// The first "Volume <N>" number in a manifest title, verbatim (`"…, Volume II"` → `"II"`), or
/// `nil` when the title carries none (the early annual "Papers Relating…" volumes). Matches the
/// singular or plural token and captures the first Roman run only (`"Volumes II/III"` → `"II"`).
///
/// A 1969–76 E-volume's number is an E-designator, `"…, Volume E–13, Documents on China…"` →
/// `"E–13"`, kept with its own dash (#1472). `E` is not a Roman digit, so until #1472 these 22
/// titles matched nothing, and their codes fell back to the topic's first word — which was
/// "Volume", since the topic kept the designator: every E-volume read `'69–76 Volume`.
private func firstVolumeNumeral(in title: String) -> String? {
    guard let regex = try? NSRegularExpression(pattern: "Volumes?\\s+(E[–-][0-9]+|[IVXLCDM]+)\\b") else { return nil }
    let ns = title as NSString
    guard let m = regex.firstMatch(in: title, range: NSRange(location: 0, length: ns.length)),
          m.numberOfRanges > 1 else { return nil }
    return ns.substring(with: m.range(at: 1))
}

/// The distinctive words of a distilled topic — dropping leading articles/prepositions and any
/// trailing ellipsis — so the first word chosen for a column code is meaningful
/// (`"The Far East…"` → `["Far", "East"]`).
///
/// A leading "Documents on" is dropped too, when a word follows it (#1472). Every 1969–76
/// E-volume's topic opens with it — "Documents on Sub-Saharan Africa", "Documents on North
/// Africa" — and no other bundled title does, so as a first word it tells two parts of one
/// E-volume apart no better than their shared number: both read `'69–76 E–5 Docume`, and the
/// id-suffix fallback took over. Without it they read `'69–76 E–5 Sub` and `'69–76 E–5 North`.
///
/// - Parameter topic: A distilled volume topic, possibly ending in "…".
/// - Returns: Its words of two characters or more, from the first distinctive one.
func matrixTopicWords(_ topic: String) -> [String] {
    let stop: Set<String> = ["the", "of", "and", "to", "a", "an", "in", "on", "for"]
    let tokens = topic
        .replacingOccurrences(of: "…", with: " ")
        .components(separatedBy: CharacterSet.alphanumerics.inverted)
        .filter { $0.count >= 2 }
    let words = Array(tokens.drop { stop.contains($0.lowercased()) })
    guard words.count >= 2, words[0].lowercased() == "documents", words[1].lowercased() == "on" else {
        return words
    }
    // "Documents on the United Nations" → "United": the words after "on", less their own articles.
    let rest = Array(words.dropFirst(2).drop { stop.contains($0.lowercased()) })
    return rest.isEmpty ? words : rest
}

/// The heat matrix's column axis: what `matrixColumnCodes` is given for each volume (#1472).
///
/// The view used to build this inline, so a test could reach `matrixColumnCodes` only with
/// hand-written titles and topics, and none of them was an E-volume's. Factored out, it is what
/// `MatrixColumnCodeTests` sweeps over every bundled manifest entry.
///
/// Version history:
///   1.0 — #1472: initial implementation, moved out of `CrossReferenceAnalyticsView.matrixLabels`
///   1.1 — #1472 review round 1: `column`'s doc states what a code reads of the cut topic, as
///          measured with "Documents on" skipped, and a test pins it
enum HeatMatrixColumnAxis {

    /// One column's input to `matrixColumnCodes`.
    typealias Column = (id: String, subseries: String, title: String, topic: String)

    /// A volume's column, from its manifest entry.
    ///
    /// The topic is the joined `distilledVolumeLabel`'s topic half, as the matrix has always read
    /// it, so it is cut to 40 characters, and no code reads as far as the cut. A code reads at most
    /// two of the topic's distinctive words (`matrixTopicWords`, which skips a leading "Documents
    /// on"), and six characters of each: two words in a column with no volume number, one after a
    /// numeral, when `matrixColumnCodes` escalates a collision. Measured over the bundled manifest
    /// on 2026-10-01: those characters end by the topic's 23rd in every topic ("United", in the
    /// E-volume "Documents on the United Nations", is among the last), each of the 71 cut topics
    /// keeps at least 28, and even two words in every column read the same from the cut topic as
    /// from the whole one, which `MatrixColumnCodeTests.codesReadTheSameFromTheCutTopic` pins. A
    /// volume the manifest lacks is titled by its id, as before.
    ///
    /// - Parameters:
    ///   - volumeId: The volume's id.
    ///   - entry: The volume's manifest entry, or `nil` when the manifest lacks it.
    /// - Returns: The column's id, subseries, title and topic.
    static func column(volumeId: String, entry: VolumeManifestEntry?) -> Column {
        let subseries = entry?.subseries ?? ""
        let title = entry?.displayTitle ?? volumeId
        let distilled = ChronologyViewModel.distilledVolumeLabel(volumeId: volumeId, subseries: subseries, title: title)
        let topic = distilled.contains(" · ") ? String(distilled.components(separatedBy: " · ").first ?? "") : ""
        return (id: volumeId, subseries: subseries, title: title, topic: topic)
    }
}

// MARK: - Heat-matrix row axis (#1379)

/// The heat matrix's row axis: what each row's label reads, and how wide the label column is.
///
/// ## Why the label comes apart (#1379)
/// A row label used to be `distilledVolumeLabel` — "topic · tag" joined, the topic already cut to
/// 40 characters — set on one line in a fixed 150 pt column and truncated at the HEAD, to keep the
/// tag. So the topic lost its first words, which are usually the ones that identify it ("…chev
/// Exchanges · 1961-63 v6"), and a topic over 40 characters was cut at both ends: the two Potsdam
/// volumes read "…rlin (The Potsdam… · 1945 v1" and "…rlin (The Potsdam… · 1945 v2". The label is
/// now the two halves apart — the topic whole, from `distilledVolumeLabelParts`, and the tag — and
/// the view cuts only the topic, at its tail, beside a tag that is never cut.
///
/// ## Why the column follows the window
/// The column was 150 pt at every width, while the exported figure gave the same labels 320 pt and
/// two lines. On an iPad or a Mac the grid ended halfway across the window with the rest of it
/// empty. The column now takes what the window leaves beside the cells, from the old 150 pt up to
/// the figure's 320 pt.
///
/// ## Why the tag can drop below the topic (XREF fold-in, 2026-10-01)
/// Beside a long tag in a narrow column the topic had a sliver of its own, and its first word
/// broke mid-word over its two lines: at a phone's 150 pt the microfiche supplement read "Microfi"
/// over "che S…", and the Potsdam volume "The" over "Conference o…". The tag now sits beside the
/// topic only where ``tagSitsBesideTopic(columnWidth:tagWidth:firstWordWidth:)`` says it leaves
/// the topic room; elsewhere the topic takes the column's whole width on the first line and the
/// tag the second.
///
/// Version history:
///   1.0 — #1379: initial implementation
///   1.1 — #1379 review round 1: doc comments only — the minimum width's reach, and the identifier
///          pin, stated as they are
///   1.2 — XREF fold-in: ``tagSitsBesideTopic(columnWidth:tagWidth:firstWordWidth:)`` and
///          ``firstWord(of:)``, the rule for when a row label's tag drops below its topic
enum HeatMatrixRowAxis {

    /// The label column's width in the exported figure, and the widest it gets on screen. Sized so
    /// the figure's grid fits its plate: 15 columns × 45 pt + 320 pt ≈ 995 pt, inside the canvas's
    /// 1,144 pt content width.
    static let figureLabelWidth: CGFloat = 320

    /// The narrowest the label column gets — the width it had at every window size before #1379,
    /// kept where the cells already need more than the window has: a window under 707 pt, which is
    /// every phone in portrait. A phone in landscape can leave more than that inside its safe area,
    /// and then gives the labels more.
    static let minimumLabelWidth: CGFloat = 150

    /// The lines a row label's topic may take, on screen and in the figure. A row is one 34 pt cell
    /// tall on screen (44 pt in the figure), and two lines of the labels' 10 pt type fit in it.
    static let labelLines = 2

    /// The accessibility identifier of a row label's button, less the volume id that ends it. The UI
    /// suite `CrossReferenceMatrixScrollTests` finds the rows by it and cannot import this type, so
    /// it spells the prefix itself; `HeatMatrixRowAxisTests.identifierPrefixesArePinned` reads that
    /// suite's source and holds both prefixes here to its spelling.
    static let rowLabelIdentifierPrefix = "crossRefAnalytics.matrix.row."

    /// The accessibility identifier of a column code's button, less the volume id that ends it. A
    /// column code and its row label carry the same accessibility LABEL — the volume's full title —
    /// so only the identifier tells them apart.
    static let columnCodeIdentifierPrefix = "crossRefAnalytics.matrix.column."

    /// The label column's width for a window that leaves `availableWidth` for the whole matrix.
    ///
    /// The cells take what they need first — each column is one cell plus its 1 pt spacing (the
    /// spacing before the first column is the gap between the labels and the cells) — and the
    /// labels take the rest, between ``minimumLabelWidth`` and ``figureLabelWidth``. At or above
    /// the minimum the grid fits the window and nothing scrolls sideways; below it the cells scroll
    /// sideways beside a column that stays where it is.
    ///
    /// - Parameters:
    ///   - availableWidth: The width the matrix lays out in: the page's width less its side padding.
    ///   - columnCount: The number of volumes, which is the number of columns.
    ///   - cellSize: The square cell's edge.
    /// - Returns: The label column's width.
    static func labelWidth(availableWidth: CGFloat, columnCount: Int, cellSize: CGFloat) -> CGFloat {
        let cells = CGFloat(columnCount) * (cellSize + 1)
        return min(max(availableWidth - cells, minimumLabelWidth), figureLabelWidth)
    }

    /// A volume's row label, as its topic and its tag.
    ///
    /// The topic is whole — `distilledVolumeLabelParts` does not pre-cut it to
    /// `ChronologyViewModel.volumeTopicMaxLength` — because the view cuts it to its own width, and a
    /// topic that arrived already ending in "…" would be cut at both ends once the view cut it
    /// again. A volume the manifest does not describe has no title to take a topic from, so its
    /// label is the tag alone, which reads the id less its `frus` prefix. (The joined label, given
    /// the id as its title, took the id for a topic as well and read "frus1969-76v20 · 1969-76v20".)
    ///
    /// - Parameters:
    ///   - volumeId: The volume's id.
    ///   - entry: The volume's manifest entry, or `nil` when the manifest lacks it.
    /// - Returns: The label's topic (`""` for a volume with none) and its tag.
    static func label(volumeId: String, entry: VolumeManifestEntry?) -> VolumeLabelParts {
        // No entry, no title: an empty title yields an empty topic, and the tag reads the id alone.
        ChronologyViewModel.distilledVolumeLabelParts(volumeId: volumeId, subseries: entry?.subseries ?? "",
                                                      title: entry?.displayTitle ?? "")
    }

    /// Whether a row label's tag sits beside its topic — on the baseline of the topic's last line —
    /// rather than on a line of its own below it.
    ///
    /// Beside the tag the topic has two lines of the width the tag leaves; below it, one line of the
    /// whole column. So the tag sits beside the topic only when both hold:
    ///  - the room it leaves is at least half the column, so the topic's two lines beside it hold at
    ///    least as much as one line across — at 150 pt the Potsdam volume's tag left it less than
    ///    half, and it read "The" over "Conference o…";
    ///  - the room it leaves holds the topic's first word, so that word is never broken across the
    ///    lines — the microfiche supplement read "Microfi" over "che S…".
    ///
    /// - Parameters:
    ///   - columnWidth: The label column's width.
    ///   - tagWidth: The tag's width, with the separator that joins it to the topic.
    ///   - firstWordWidth: The width of the topic's first word (``firstWord(of:)``).
    /// - Returns: `true` to set the tag beside the topic, `false` to set it on a line below.
    static func tagSitsBesideTopic(columnWidth: CGFloat, tagWidth: CGFloat, firstWordWidth: CGFloat) -> Bool {
        let room = columnWidth - tagWidth
        return room >= columnWidth / 2 && room >= firstWordWidth
    }

    /// A topic's first word: what precedes its first space, or the whole topic when it has none.
    ///
    /// - Parameter topic: A row label's topic.
    /// - Returns: The first word, `""` for an empty topic.
    static func firstWord(of topic: String) -> String {
        String(topic.split(separator: " ", maxSplits: 1, omittingEmptySubsequences: true).first ?? "")
    }
}

// MARK: - Ranking chart axis (#1473)

/// The y-axis label column of a horizontal ranking bar chart — Cross-Reference Analytics'
/// Most-Referenced Documents.
///
/// ## Why the column has a width (#1473)
/// A row's axis label is the document's full title — its printed head, or "Document N — <volume
/// title>" for a document not downloaded — and it was set as a bare `Text`, which Swift Charts lays
/// out at its whole one-line width. The label column took that, and the plot got what was left: at
/// the Mac window's 720 pt minimum and its default ~820 pt, nothing, so the chart drew only titles
/// running off its right edge and no bars. Now a label is at most ``labelWidth(chartWidth:)`` wide
/// and wraps to ``labelLines`` lines, cut at its tail; the full title stays in the table display
/// and in each bar's VoiceOver label.
///
/// Version history:
///   1.0 — #1473: initial implementation
///   1.1 — #1473 review round 1: ``maximumLabelWidth`` is `HeatMatrixRowAxis.figureLabelWidth`, not
///          a second 320; ``chartHeight(rows:)``, which the chart and its exported figure share
enum RankingChartAxis {

    /// The share of the chart's width a label may take before the floor and the cap.
    static let labelShare: CGFloat = 0.4

    /// The narrowest the label column gets while the plot keeps ``minimumPlotWidth``.
    static let minimumLabelWidth: CGFloat = 120

    /// The widest the label column gets, so a wide window gives its width to the bars and not to the
    /// titles — the heat matrix's widest row-label column (`HeatMatrixRowAxis.figureLabelWidth`).
    static let maximumLabelWidth: CGFloat = HeatMatrixRowAxis.figureLabelWidth

    /// The width the plot — the bars and their counts — keeps, which the label gives way to.
    static let minimumPlotWidth: CGFloat = 160

    /// The lines a label may take. A row is ``rowHeight`` tall, and two lines of axis type fit in it at
    /// the default text size: drawn at 720 pt, all fifteen titles of a ranking show both their lines
    /// (`RankingChartAxisTests.everyTitleIsDrawn`).
    static let labelLines = 2

    /// The height of one ranked row.
    static let rowHeight: CGFloat = 30

    /// The chart's height for `rows` ranked rows: ``rowHeight`` each, and 40 pt for the x-axis.
    ///
    /// The chart frames itself at this height, and its exported figure gives it the same. Until
    /// #1473's review the figure gave it 26 pt a row, so a 15-row chart framed itself 490 pt tall
    /// in the plate's 430 pt chart area, whose frame does not clip it.
    ///
    /// - Parameter rows: The number of ranked rows.
    /// - Returns: The chart's height.
    static func chartHeight(rows: Int) -> CGFloat {
        CGFloat(rows) * rowHeight + 40
    }

    /// The label column's width for a chart `chartWidth` points wide.
    ///
    /// ``labelShare`` of the width, raised to ``minimumLabelWidth`` and capped at
    /// ``maximumLabelWidth`` — and then lowered, if it must be, so the plot keeps
    /// ``minimumPlotWidth``. The plot's minimum wins over the label's: a label can be read in the
    /// table and from VoiceOver, and a bar cannot. Never negative.
    ///
    /// - Parameter chartWidth: The width the chart lays out in: its labels and its plot together.
    /// - Returns: The widest a label may be.
    static func labelWidth(chartWidth: CGFloat) -> CGFloat {
        let share = min(max(chartWidth * labelShare, minimumLabelWidth), maximumLabelWidth)
        return max(min(share, chartWidth - minimumPlotWidth), 0)
    }
}

// MARK: - Category axis titles (R5, decision 141)

/// A bar chart's category titles, each drawn centred on its own bar.
///
/// Four charts name their bars on a categorical y-axis: Cross-Reference Analytics' Most-Referenced
/// Documents, Person Analytics' ranking, About the Series' Most-covered countries and Archival
/// Analytics' ranking. Swift Charts drew those names as the axis's labels, and iOS 27.2 and
/// macOS 27.2 moved them: a label of `AxisMarks(preset: .aligned)` or `.extended` is centred on
/// its band's top edge, half a row above its bar, where 27.0 centred it on the bar. So every name
/// sat on the line between two bars, and the top one's first line fell above the chart.
/// `AxisValueLabel(centered: true)` changed neither system's drawing; an explicit `anchor:` drew
/// alike on both, but centred a label only when its box was its band's height, which the x-axis
/// leaves at a fraction of a row more than the chart's row height. Measured in `ImageRenderer`
/// drawings on iOS 27.0 and 27.2 and on macOS 27.2.1.
///
/// So each chart keeps its axis's labels, hidden, for the label column's width, and draws its titles
/// with this in `.chartBackground`, each at `ChartProxy.position(forY:)`, its bar's own centre,
/// in the font and colour Swift Charts gives an axis label. Under iOS 27.0 the Most-Referenced
/// chart drawn so is the chart drawn by Swift Charts, pixel for pixel. A title is hidden from
/// VoiceOver: each chart's bar says its name.
///
/// Version history:
///   1.0 — R5 (1.0 (1823)): initial implementation, for the four charts
///   1.1 — 2026-12-31 (row L209, the owner's answer 1056): a title can stand over its bar, for the central files' names on an iPhone
struct CategoryAxisTitles<Title: View>: View {

    /// The chart's proxy.
    let chart: ChartProxy

    /// The y-axis's categories, as the bars are keyed.
    let categories: [String]

    /// Where a title sits across the label column.
    let placement: CategoryAxisTitlePlacement

    /// A category's title, as the chart's hidden axis label draws it.
    @ViewBuilder let title: (String) -> Title

    var body: some View {
        GeometryReader { geometry in
            if let anchor = chart.plotFrame {
                let plot = geometry[anchor]
                ForEach(Array(categories.enumerated()), id: \.offset) { _, category in
                    if let y = chart.position(forY: category) {
                        placed(title(category), plot: plot, y: plot.minY + y)
                    }
                }
            }
        }
    }

    /// One title at its bar's height, its trailing edge before the plot or its leading edge at the
    /// chart's, or over its bar.
    @ViewBuilder
    private func placed(_ title: Title, plot: CGRect, y: CGFloat) -> some View {
        switch placement {
        case .beforePlot(let spacing):
            beside(title, column: max(plot.minX - spacing, 0), alignment: .trailing, y: y)
        case .atLeadingEdge:
            beside(title, column: max(plot.minX, 0), alignment: .leading, y: y)
        case .overBars(let clearance):
            // One line across the plot, cut at its end. The frame is taller than any line, and the line stands on its bottom edge.
            let room: CGFloat = 60
            title
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                // The grid's lines pass behind the words.
                .background(.background)
                .frame(width: plot.width, height: room, alignment: .bottomLeading)
                .position(x: plot.midX, y: y - clearance - room / 2)
                .accessibilityHidden(true)
        }
    }

    /// A title in the column before the plot. It takes its own width: the hidden axis label made the column that wide.
    private func beside(_ title: Title, column: CGFloat, alignment: Alignment, y: CGFloat) -> some View {
        title
            .font(.caption2)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: true, vertical: false)
            .frame(width: column, alignment: alignment)
            .position(x: column / 2, y: y)
            .accessibilityHidden(true)
    }
}

/// Where ``CategoryAxisTitles`` sets a title across its chart's label column.
///
/// Version history:
///   1.0 — R5 (1.0 (1823)): initial implementation
///   1.1 — 2026-12-31 (row L209): ``overBars(clearance:)``
enum CategoryAxisTitlePlacement {

    /// Its trailing edge `spacing` points before the plot.
    case beforePlot(spacing: CGFloat)

    /// Its leading edge at the chart's, where `AxisMarks(preset: .extended)` sets a label.
    case atLeadingEdge

    /// Over its bar, from the plot's leading edge, `clearance` points above the bar's middle.
    case overBars(clearance: CGFloat)

    /// Where `AxisMarks(preset: .aligned)` sets a label: 4 pt before the plot, Swift Charts' own
    /// spacing, measured against its drawing under iOS 27.0 and macOS 27.2.1.
    static var aligned: CategoryAxisTitlePlacement { .beforePlot(spacing: 4) }
}

// MARK: - Central files' names on the ranking (row L209)

/// Where Archival Analytics' ranking of central files puts each file's name, and how tall its rows are for it (the owner's answers
/// 985 and 1056).
///
/// Beside the bars, a name stands under its number, in a column that takes its width from them. On an iPhone "World War II —
/// Termination of war" took half of the chart. So where the page is narrow, the number and the name stand over the bar on one line, and
/// both have the whole width. An iPad, a Mac, and a picture saved from the chart have room for the column. At the largest text
/// sizes neither has room for a name, and ``RankedFileRows`` lists the files instead.
///
/// A row is as tall as its lines of type, measured in the system's own font at the reader's text size.
///
/// Version history:
///   1.0 — 2026-12-31 (row L209)
struct RankedFileNames: Equatable {

    /// Whether the names stand over the bars, and not in a column beside them.
    let areOverBars: Bool
    /// The widest that the column may be. It is as wide as its widest name, up to this.
    let columnWidth: CGFloat
    /// One row's height.
    let rowHeight: CGFloat

    /// A bar's height under its name.
    static let barHeight: CGFloat = 14
    /// How far over the middle of its bar a name stands: half the bar, and two points.
    static let clearance: CGFloat = barHeight / 2 + 2
    /// The space between a bar and the next file's name.
    private static let gap: CGFloat = 9

    /// How far over its bar's middle a row's own middle is, since its name stands over the bar; zero beside the bars. The chart's band for a
    /// file is centered on the bar, so a tap is read this much lower, or one at the top of a name would open the file before it.
    var middleOverBar: CGFloat { areOverBars ? (rowHeight - Self.barHeight - Self.gap) / 2 : 0 }

    /// The chart's height for `rows` rows, with 60 points for its axis and what that counts, as the ranking of collections has.
    func chartHeight(rows: Int) -> CGFloat { CGFloat(rows) * rowHeight + 60 }

    /// Places the names of one ranking.
    ///
    /// Beside the bars a name may take two lines, so the rows are as tall as three where one needs its second, and as tall as two where
    /// none does.
    ///
    /// - Parameters:
    ///   - names: The files' names, without the numbers.
    ///   - chartWidth: The chart's width, or zero before it is known, which is read as a wide one.
    ///   - overBars: Whether the page is narrow.
    ///   - size: The reader's text size, or the standard one for a saved picture.
    @MainActor
    static func placing(_ names: [String], chartWidth: CGFloat, overBars: Bool, at size: DynamicTypeSize) -> RankedFileNames {
        let line = measured("8", at: size).height
        guard !overBars else { return RankedFileNames(areOverBars: true, columnWidth: 0, rowHeight: line + clearance + barHeight / 2 + gap) }
        let column = chartWidth > 0 ? RankingChartAxis.labelWidth(chartWidth: chartWidth) : RankingChartAxis.maximumLabelWidth
        // Bold Text makes a name up to 7% wider than it's measured, and a line that wrapped unseen would run into the next row.
        let needsTwoLines = names.contains { measured($0, at: size).width * 1.08 > column }
        return RankedFileNames(areOverBars: false, columnWidth: column, rowHeight: line * (needsTwoLines ? 3 : 2) + 8)
    }

    /// A text on one line of the chart's label type, in whole points.
    @MainActor
    static func measured(_ text: String, at size: DynamicTypeSize) -> CGSize {
        #if os(macOS)
        let font = NSFont.preferredFont(forTextStyle: .caption2)
        let height = font.ascender - font.descender + font.leading
        #else
        let font = UIFont.preferredFont(forTextStyle: .caption2, compatibleWith: UITraitCollection(
            preferredContentSizeCategory: UIContentSizeCategory(size)))
        let height = font.lineHeight
        #endif
        return CGSize(width: ceil((text as NSString).size(withAttributes: [.font: font]).width), height: ceil(height))
    }
}

/// A central file's number and name as the ranking's chart draws them: on one line over the bar, or one under the other beside it, where
/// the name wraps to a second line. A file with no name is its number alone.
///
/// Version history:
///   1.0 — 2026-12-31 (row L209)
struct RankedFileTitle: View {

    /// The ranked file.
    let row: ArchivalRankingRow
    /// Where the chart puts its names.
    let names: RankedFileNames

    var body: some View {
        if names.areOverBars {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                number.fixedSize()
                if let name = row.gloss { Text(name) }
            }
            .padding(.trailing, 3)
        } else {
            RankingAxisLabelLayout(maximumWidth: names.columnWidth) {
                VStack(alignment: .leading, spacing: 0) {
                    number
                    if let name = row.gloss { Text(name).lineLimit(2).multilineTextAlignment(.leading) }
                }
            }
        }
    }

    /// The number, which a pull slip needs, darker than what it means.
    private var number: some View { Text(row.label).foregroundStyle(Color.primary) }
}

/// The ranking of central files at the largest text sizes: each file's number, its name, and its bar, one file under another, and each
/// as tall as its name needs (the owner's answer 1056).
///
/// A chart's rows are all of one height, and at those sizes "Bolivia and Paraguay — Boundary questions. Composition of differences" takes
/// six lines. A row is a button, which opens what its bar in the chart opens.
///
/// Version history:
///   1.0 — 2026-12-31 (row L209)
struct RankedFileRows: View {

    /// The ranked files, the largest first.
    let rows: [ArchivalRankingRow]
    /// What is counted, which stands under the rows as it does under the chart's axis.
    let unit: String
    /// What VoiceOver calls a file, and what it says of it.
    let spoken: (ArchivalRankingRow) -> (name: String, value: String)
    /// Opens a file.
    let open: (ArchivalRankingRow) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// A bar's height, which grows with the text beside it.
    @ScaledMetric(relativeTo: .caption2) private var barHeight: CGFloat = 7
    /// The list's width, which the bars and the longest of their counts share.
    @State private var width: CGFloat = 0

    var body: some View {
        let most = max(rows.map(\.value).max() ?? 1, 1)
        // The digits are drawn at one width each, a little wider than they are measured.
        let bars = max(width - RankedFileNames.measured(most.formatted(), at: dynamicTypeSize).width * 1.1 - 6, 1)
        VStack(alignment: .leading, spacing: barHeight * 1.3) {
            ForEach(rows) { row in
                Button { open(row) } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(row.label)
                        if let name = row.gloss {
                            Text(name).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        }
                        HStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(row.category.color)
                                .frame(width: max(bars * CGFloat(row.value) / CGFloat(most), 1), height: barHeight)
                            Text(row.value, format: .number).monospacedDigit().foregroundStyle(.secondary).fixedSize()
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(spoken(row).name)
                .accessibilityValue(spoken(row).value)
            }
            Text(unit).foregroundStyle(.secondary)
        }
        .font(.caption2)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }
}
