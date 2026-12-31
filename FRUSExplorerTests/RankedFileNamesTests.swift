// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Charts
import SwiftUI
import Testing
import Vision
@testable import FRUSExplorer

// MARK: - RankedFileNamesTests

/// What Archival Analytics' ranking of central files writes beside each number (row L209, the owner's answers 985 and 1056): over the bars
/// where the page is narrow, under the number in a column where it isn't, and in rows of their own at the largest text sizes.
///
/// Each is drawn by `ImageRenderer` and read back, since no property of a view says what it drew.
///
/// Version history:
///   1.0 — 2026-12-31 (row L209): initial implementation
@Suite("Archival analytics — central files' names on the ranking (L209)")
@MainActor
struct RankedFileNamesTests {

    private static func file(_ key: String, _ name: String?, _ value: Int) -> ArchivalRankingRow {
        ArchivalRankingRow(id: key, label: key, name: key, category: .stateDepartment, value: value, gloss: name)
    }
    private static let short = file("740.00119", "World War II — Termination of war", 2_774)
    private static let long = file("724.3415", "Bolivia and Paraguay — Boundary questions. Composition of differences", 1_188)
    private static let files = [file("793.94", "China and Japan", 4_959), short, long, file("501.BB", nil, 900)]

    // MARK: Where they stand

    @Test("The rows are as tall as their type: a line and a bar under it, or the number and one line of name, or two where one needs them")
    func placing() {
        func place(_ rows: [ArchivalRankingRow], width: CGFloat = 1_144, over: Bool = false, at size: DynamicTypeSize = .large) -> RankedFileNames {
            .placing(rows.compactMap(\.gloss), chartWidth: width, overBars: over, at: size)
        }
        let line = RankedFileNames.measured("8", at: .large).height
        #expect((12...15).contains(line))
        let over = place(Self.files, width: 343, over: true)
        #expect(over.areOverBars && over.rowHeight == line + RankedFileNames.barHeight + 11)
        #expect(over.chartHeight(rows: 12) == over.rowHeight * 12 + 60)
        // A row is its name, two points and its bar, so its middle is over the bar's by half of the name and the two points.
        #expect(over.middleOverBar == (line + 2) / 2)

        let one = place([Self.short]), two = place(Self.files)
        #expect(!one.areOverBars && one.columnWidth == RankingChartAxis.maximumLabelWidth)
        #expect(one.rowHeight == line * 2 + 8 && two.rowHeight == line * 3 + 8, "the long name takes two lines in the widest column")
        #expect(one.middleOverBar == 0)
        // In a narrower window the column is narrower, and the shorter name needs its second line too.
        #expect(place([Self.short], width: 400).rowHeight == line * 3 + 8)
        #expect(place([Self.short], width: 0) == one, "before the chart is measured it's read as a wide one, so that its rows don't jump")
        // With Bold Text on a name is up to 7% wider, so one that only just fits has its second line already.
        let tight = RankedFileNames.measured(Self.short.gloss ?? "", at: .large).width + 2
        #expect(place([Self.short], width: tight / RankingChartAxis.labelShare).rowHeight == line * 3 + 8)
        // The reader's text size makes a row taller, and a saved picture passes the standard one.
        #expect(place(Self.files, over: true, at: .xxxLarge).rowHeight > over.rowHeight)
        #expect(place(Self.files, at: .xxxLarge).rowHeight > two.rowHeight)
    }

    // MARK: Over the bars

    /// The ranking's own axis and titles, over bars a color no text has.
    private struct OverBars: View {
        let rows: [ArchivalRankingRow]
        let names: RankedFileNames
        var body: some View {
            Chart(rows) { row in
                BarMark(x: .value("Documents", row.value), y: .value("File", row.label), height: .fixed(RankedFileNames.barHeight))
                    .foregroundStyle(Color.accentColor)
            }
            .chartYAxis(.hidden)
            .chartOverlay { proxy in
                CategoryAxisTitles(chart: proxy, categories: rows.map(\.label), placement: .overBars(clearance: RankedFileNames.clearance)) { label in
                    if let row = rows.first(where: { $0.label == label }) { RankedFileTitle(row: row, names: names) }
                }
            }
            .frame(height: names.chartHeight(rows: rows.count))
        }
    }

    @Test("On an iPhone each number and name stand over their own bar, and clear of the one before it")
    func overItsOwnBar() throws {
        let names = RankedFileNames.placing(Self.files.compactMap(\.gloss), chartWidth: 343, overBars: true, at: .large)
        let scale: CGFloat = 4
        let image = try RenderedText.image(of: OverBars(rows: Self.files, names: names).padding(8), width: 359, scale: scale)
        let pixels = try RenderedText.pixels(of: image)
        // The bars, by their color in a column that every bar crosses.
        let column = Int(20 * scale)
        var bars: [ClosedRange<CGFloat>] = [], start: Int?
        for y in 0..<image.height {
            let i = (y * image.width + column) * 4
            let isBar = pixels[i] < 40 && pixels[i + 1] > 100 && pixels[i + 1] < 145 && pixels[i + 2] > 235
            if isBar { start = start ?? y } else if let first = start { bars.append(CGFloat(first) / scale...CGFloat(y) / scale); start = nil }
        }
        try #require(bars.count == Self.files.count, "found \(bars.count) bars")
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        try VNImageRequestHandler(cgImage: image).perform([request])
        let lines = (request.results ?? []).compactMap { found in
            found.topCandidates(1).first.map { (text: $0.string, middle: (1 - found.boundingBox.midY) * CGFloat(image.height) / scale) }
        }
        for (index, file) in Self.files.enumerated() {
            let line = try #require(lines.first { $0.text.contains(file.label.prefix(5)) }, "no line has \(file.label): \(lines.map(\.text))")
            let above = bars[index].lowerBound - line.middle
            #expect(above > 4 && above < 12, "\(file.label) is \(above) points over the top of its bar")
            if index > 0 { #expect(line.middle - bars[index - 1].upperBound > 6, "\(file.label) touches the bar before it") }
        }
        #expect(lines.contains { $0.text.contains("Termination of war") }, "a name that fits is whole: \(lines.map(\.text))")
        #expect(!lines.contains { $0.text.contains("of differences") }, "one that doesn't is cut at its end, and doesn't take a second line")
    }

    // MARK: Beside the bars

    @Test("In the column a name stands under its number, on two lines where it needs them, and whole")
    func besideTheBars() throws {
        let names = RankedFileNames.placing(Self.files.compactMap(\.gloss), chartWidth: 688, overBars: false, at: .large)
        func drawn(_ row: ArchivalRankingRow) throws -> [String] {
            try RenderedText.recognizedLines(in: RankedFileTitle(row: row, names: names).font(.caption2).frame(maxWidth: .infinity, alignment: .leading), width: 340)
        }
        let long = try drawn(Self.long)
        #expect(long.count == 3 && long.first == "724.3415" && long.last?.hasSuffix("differences") == true, "\(long)")
        let short = try drawn(Self.short)
        #expect(short.count == 2 && short.last?.contains("Termination of war") == true, "\(short)")
        #expect(try drawn(Self.file("501.BB", nil, 1)).count == 1, "a file with no name is its number alone")
    }

    // MARK: At the largest text sizes

    @Test("At the largest text size each file has a row of its own, with its whole name on as many lines as it needs")
    func rowsAtTheLargestSize() throws {
        let rows = RankedFileRows(rows: Self.files, unit: "Documents", spoken: { (name: $0.label, value: "\($0.value)") }, open: { _ in })
            .environment(\.dynamicTypeSize, .accessibility5)
        let text = try RenderedText.recognizedLines(in: rows, width: 343).joined(separator: " ")
        for word in ["793.94", "China and Japan", "740.00119", "Bolivia", "Boundary", "Composition", "differences", "501.BB", "1,188", "Documents"] {
            #expect(text.contains(word), "\(word) isn't in: \(text)")
        }
    }

    // MARK: Which the page draws

    /// The ranking's chart is a member of the page, so what it passes is read from the source.
    @Test("The page puts the names over the bars where it is narrow, and a picture saved from the chart never does")
    func whatThePagePasses() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let source = try String(contentsOf: root.appending(path: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift"), encoding: .utf8)
        #expect(source.contains(".placing(names, chartWidth: rankingWidth, overBars: horizontalSizeClass == .compact, at: dynamicTypeSize)"))
        #expect(source.contains(".placing(names, chartWidth: AnalyticsFigureExporter.defaultWidth, overBars: false, at: .large)"))
        let export = try #require(source.range(of: "exportControl(table: table, provenance: provenance) { format in\n                    let names"))
        let figure = try #require(WindowTargetingTests.balancedBlock(in: source, from: export.lowerBound))
        #expect(figure.contains("fileNames(on: ranking, forFigure: true)") && figure.contains("rankingChart(ranking, names: names)"), "\(figure)")
        #expect(source.contains("} else if unitLens == .centralFileClasses, dynamicTypeSize.isAccessibilitySize {\n                RankedFileRows("))
        // A tap on a name opens its own file, though the chart's band for the file is centered on the bar under it.
        #expect(source.contains("proxy.value(atY: location.y - plot.origin.y + (names?.middleOverBar ?? 0),"))
    }
}
