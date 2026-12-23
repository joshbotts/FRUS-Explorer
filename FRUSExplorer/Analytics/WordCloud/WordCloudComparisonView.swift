// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import SwiftData

/// Side-by-side comparison of two word clouds.
///
/// Renders two `ComparativeCloudColumn`s — laid out horizontally when there's room
/// and stacked vertically on a narrow (iPhone) width. Pushed onto `WordCloudView`'s
/// navigation stack via its "Compare with…" menu.
///
/// Version history:
///   1.0 — Word Cloud feature: Phase 4 comparative clouds
struct WordCloudComparisonView: View {

    /// The originating scope (left/top column).
    let primary: WordCloudScope
    /// The scope being compared against (right/bottom column).
    let secondary: WordCloudScope

    /// Shared with `WordCloudView` so the comparison honours the same stopword policy.
    @AppStorage("frus.wordcloud.excludeBoilerplate") private var excludeBoilerplate = true

    var body: some View {
        GeometryReader { geo in
            let horizontal = geo.size.width > geo.size.height && geo.size.width > 700
            Group {
                if horizontal {
                    HStack(spacing: 0) {
                        ComparativeCloudColumn(scope: primary, excludeBoilerplate: excludeBoilerplate)
                        Divider()
                        ComparativeCloudColumn(scope: secondary, excludeBoilerplate: excludeBoilerplate)
                    }
                } else {
                    VStack(spacing: 0) {
                        ComparativeCloudColumn(scope: primary, excludeBoilerplate: excludeBoilerplate)
                        Divider()
                        ComparativeCloudColumn(scope: secondary, excludeBoilerplate: excludeBoilerplate)
                    }
                }
            }
        }
        .navigationTitle(String(localized: "wordcloud.compare.title", defaultValue: "Compare"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

/// One column of a word-cloud comparison: a compact, read-only spiral cloud with a
/// header. Loads its own result via `WordCloudLoader`.
///
/// Version history:
///   1.0 — Word Cloud feature: Phase 4 comparative clouds
///   1.1 — #1373: a column counted as printed says so under its count, as the Word Cloud's header
///          does. Its neighbour may have come from the disk cache, counted in dictionary forms by a
///          process whose lemmatiser worked, and side by side the two would otherwise look alike.
///   1.2 — #1539 review round 1: the column loads again when a re-check adopts a better
///          language-analysis verdict (`TaskKey.language`), so that note does not outlive its cause.
///   1.3 — 2026-11-29: L65 — a working corpus's column says how many of its documents are indexed on this device,
///          under its count, as the Word Cloud's header does
///   1.4 — L131 (#2235): the list VoiceOver reads in place of the cloud groups each word's count
///   1.5 — 2026-12-22: L172 — the column asks for the count the Word Cloud asks for and shows its first 80 words, so the
///          cloud a comparison is opened from is not counted again: a date range now counts every document in it; and a
///          saved search counted in part says so under its count, as the Word Cloud's header does
struct ComparativeCloudColumn: View {

    /// The scope this column visualises.
    let scope: WordCloudScope
    /// Whether the diplomatic stopword layer is active.
    let excludeBoilerplate: Bool

    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext

    // Device-local appearance, shared with the main word-cloud view.
    @AppStorage(WordCloudSettings.Keys.fontDesign) private var fontDesignRaw = WordCloudFontDesign.rounded.rawValue
    @AppStorage(WordCloudSettings.Keys.density) private var densityRaw = WordCloudDensity.balanced.rawValue

    @State private var result: WordCloudResult = .empty
    @State private var title: String = ""
    /// What a working corpus amounts to on this device (L65); `nil` for every other scope.
    @State private var coverage: WorkingCorpusResolution?
    /// How much of a saved search is counted (L172); `nil` for every other scope, and for a search counted whole.
    @State private var searchCut: SavedSearchCut?
    @State private var isLoading = false
    @State private var placements: [PlacedWord] = []

    /// The resolved typeface family for the column.
    private var fontDesign: WordCloudFontDesign { WordCloudFontDesign(rawValue: fontDesignRaw) ?? .rounded }
    /// The resolved packing density for the column.
    private var density: WordCloudDensity { WordCloudDensity(rawValue: densityRaw) ?? .balanced }

    /// Fewer words than the full view — these columns are smaller.
    private static let termLimit = 80
    /// The words the column shows, the first ``termLimit`` of the count. The count itself is the Word Cloud's, of
    /// `WordCloudLoader.standardTermLimit` terms: the number asked for is part of what a count is kept under, in memory
    /// and on disk, so a column that asked for 80 had the scope counted again from its first document (L172).
    private var shownTerms: [TermCount] { Array(result.terms.prefix(Self.termLimit)) }

    private static let palette: [Color] = [
        .blue, .teal, .indigo, .purple, .pink, .orange, .green, .red, .cyan, .mint
    ]

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            if isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if result.terms.isEmpty {
                ContentUnavailableView(
                    String(localized: "wordcloud.compare.empty", defaultValue: "No Terms"),
                    systemImage: WordCloudGlyph.symbol
                )
            } else {
                cloud
            }
        }
        .task(id: TaskKey(signature: scope.signature, exclude: excludeBoilerplate,
                          language: LanguageAnalysisMonitor.shared.revision)) {
            await load()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
            // The Word Cloud's own count line, so the two say it the same way (#1374).
            Text(WordCloudDisplayState.countLine(terms: shownTerms.count,
                                                 documents: result.documentCount))
            .font(.caption2)
            .foregroundStyle(.secondary)
            // A working corpus's own sentence, both numbers always (L65), in the colour its rows give it.
            if let coverage {
                Text(coverage.coverageDescription)
                    .font(.caption2)
                    .foregroundStyle(coverage.isComplete ? Color.secondary : FRUSTheme.warningText)
            }
            if let searchCut {
                Text(searchCut.sentence())
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            // The column is always All terms (`WordCloudLoader.load`'s default lens).
            if let printed = WordCloudDisplayState.countedAsPrintedNote(result, lens: .allTerms) {
                PrintedFormsNote(text: printed)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private var cloud: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(placements) { word in
                    Text(word.term)
                        .font(.system(size: word.fontSize, weight: .semibold, design: fontDesign.swiftUIDesign))
                        .foregroundStyle(Self.palette[word.colorIndex % Self.palette.count])
                        .fixedSize()
                        .rotationEffect(.degrees(word.rotationDegrees))
                        .position(word.center)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .task(id: LayoutKey(width: geo.size.width, height: geo.size.height,
                                signature: scope.signature, termCount: shownTerms.count,
                                fontDesign: fontDesign, density: density)) {
                placements = WordCloudLayout.place(
                    terms: shownTerms, in: geo.size,
                    maxWords: Self.termLimit, minFontSize: 11, maxFontSize: 46,
                    spacingScale: density.spacingScale, widthFactor: fontDesign.widthFactor
                )
            }
        }
        .accessibilityRepresentation {
            List(Array(shownTerms.enumerated()), id: \.element.id) { index, term in
                Text(verbatim: "\(index + 1). \(term.term) — \(term.count.formatted())")
            }.measuresLastRows()
        }
    }

    private func load() async {
        isLoading = true
        let hidden = WordCloudOverrides.hidden(for: scope.signature)
        do {
            let (computed, loadedTitle, loadedCoverage, loadedCut) = try await WordCloudLoader.load(
                scope: scope, excludeBoilerplate: excludeBoilerplate,
                hiddenWords: hidden, limit: WordCloudLoader.standardTermLimit,
                appState: appState, modelContext: modelContext
            )
            if Task.isCancelled { return }
            title = loadedTitle
            coverage = loadedCoverage
            searchCut = loadedCut
            result = computed
        } catch {
            result = .empty
        }
        isLoading = false
    }

    /// Drives a reload when the scope or stopword policy changes — or when a re-check adopts a better
    /// language-analysis verdict (`language`, #1539), so a column counted as printed is counted again
    /// and its "Counted as printed" note goes.
    private struct TaskKey: Equatable {
        let signature: String
        let exclude: Bool
        let language: Int
    }

    private struct LayoutKey: Equatable {
        let width: CGFloat
        let height: CGFloat
        let signature: String
        let termCount: Int
        let fontDesign: WordCloudFontDesign
        let density: WordCloudDensity
    }
}
