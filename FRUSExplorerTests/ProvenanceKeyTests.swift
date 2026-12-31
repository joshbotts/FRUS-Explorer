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
@testable import FRUSExplorer

// MARK: - ProvenanceKeyTests

/// The key of a chart colored by kind of source, at the largest text sizes (row L209, from L208's fifth find).
///
/// Swift Charts gives each entry of its own key one line, and at those sizes "Presidential and Other Libraries" is wider than an iPhone: it
/// ran off the page with no mark that it was cut. Both of Your Library's charts have their key in rows under them there.
///
/// Version history:
///   1.0 — 2026-12-31 (row L209): initial implementation
@Suite("Archival analytics — Your Library's keys at the largest text sizes (L209)")
@MainActor
struct ProvenanceKeyTests {

    /// A chart of every kind of source, keyed as the library's are.
    private struct Sample: View {
        var body: some View {
            Chart(SourceProvenanceCategory.ordered, id: \.self) { category in
                BarMark(x: .value("Share", 1), y: .value("All", "All"))
                    .foregroundStyle(by: .value("Kind of source", category.displayName))
            }
            .provenanceCategoryColorScale()
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .frame(height: 120)
            .provenanceKeyUnderneath()
        }
    }

    @Test("At the largest text size every kind of source is there whole, on as many lines as its name needs")
    func atTheLargestSize() throws {
        let lines = try RenderedText.recognizedLines(in: Sample().environment(\.dynamicTypeSize, .accessibility5), width: 343)
        let text = lines.joined(separator: " ")
        for kind in SourceProvenanceCategory.ordered.map(\.displayName) {
            for word in kind.split(whereSeparator: { " -/".contains($0) }) where word.count > 3 {
                #expect(text.contains(word), "\(word), of \(kind), isn't in: \(lines)")
            }
        }
    }

    /// The modifier does nothing until the text is that large, so the pages everyone else sees stay as they were.
    @Test("At the usual size the chart has its own key, once")
    func atTheUsualSize() throws {
        let lines = try RenderedText.recognizedLines(in: Sample(), width: 700)
        #expect(lines.joined(separator: " ").components(separatedBy: "Presidential").count == 2, "\(lines)")
    }

    @Test("Both of Your Library's charts have it")
    func bothCharts() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let source = try String(contentsOf: root.appending(path: "FRUSExplorer/Analytics/ArchivalAnalyticsView.swift"), encoding: .utf8)
        #expect(source.components(separatedBy: ".provenanceKeyUnderneath()").count == 3)
    }
}
