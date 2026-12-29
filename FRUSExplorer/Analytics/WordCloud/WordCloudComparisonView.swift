// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import SwiftData

// MARK: - WordCloudComparison

/// A comparison of two word clouds, as it was asked for from the first (row L188, #2369): the two scopes, and what the open
/// cloud was showing. It's one value, so that the page it opens has every part of it as it stood at the tap.
///
/// Both clouds keep the kind of word that the open one had, and its measure where it can be kept (the owner's answer 956).
/// Until row L188 a comparison of two clouds of people showed two clouds of every word, by frequency.
///
/// Version history:
///   1.0 — 2026-12-29 (row L188, #2369)
struct WordCloudComparison: Hashable {

    /// The scope of the cloud it was opened from.
    let primary: WordCloudScope
    /// The scope it's compared with.
    let secondary: WordCloudScope
    /// The kind of word both show.
    let lens: WordCloudLens
    /// What the open cloud sized its words by.
    let measure: KeynessCloudMeasure
    /// The words hidden from the open cloud, which are left out of both. One left out of the first alone would look like a
    /// word that only the second uses.
    let hidden: Set<String>

    /// What one column has found: its scope's name, and its Distinctive ranking or why it has none.
    struct Reading: Equatable {
        /// The scope's name, as its column gives it.
        let title: String
        /// The ranking, or the reason.
        let outcome: KeynessCloud.Outcome
    }

    /// What both clouds are sized by.
    enum Sizing: Equatable {
        /// Distinctive was asked for, and a column hasn't found out yet.
        case waiting
        /// Frequency, which the open cloud had.
        case frequency
        /// Frequency, since Distinctive can't rank one of the two, with the sentence that says so.
        case frequencyInstead(String)
        /// Distinctive, in both.
        case distinctive
    }

    /// What both clouds are sized by, from what the two columns found. One measure for both, since a word's size in one is
    /// read against its size in the other.
    ///
    /// - Parameters:
    ///   - first: What the first column found, or `nil` while it counts.
    ///   - second: The second's.
    /// - Returns: The sizing.
    func sizing(first: Reading?, second: Reading?) -> Sizing {
        guard measure == .keyness else { return .frequency }
        // Names have no counts for the series, so this is known before anything is counted.
        guard !lens.isEntity else { return .frequencyInstead(Self.byFrequency(because: .lensNotPriced(lens), in: "")) }
        for reading in [first, second] {
            if let reading, case .unavailable(let reason) = reading.outcome, reason != .pending {
                return .frequencyInstead(Self.byFrequency(because: reason, in: reading.title))
            }
        }
        guard case .ranked = first?.outcome, case .ranked = second?.outcome else { return .waiting }
        return .distinctive
    }

    /// Why both clouds are sized by frequency though the open one was sized by Distinctive.
    ///
    /// - Parameters:
    ///   - reason: Why Distinctive has no ranking of one of the two.
    ///   - title: That scope's name.
    /// - Returns: The sentence.
    static func byFrequency(because reason: KeynessCloud.Unavailable, in title: String) -> String {
        switch reason {
        case .lensNotPriced:
            String(localized: "wordcloud.compare.frequency.names",
                   defaultValue: "Distinctive can’t rank names, so both clouds are sized by frequency.")
        case .wholeSeries:
            String(format: String(localized: "wordcloud.compare.frequency.wholeSeries %@",
                                  defaultValue: "“%@” holds every document in the series, so Distinctive has nothing to compare it with. Both clouds are sized by frequency."),
                   title)
        case .configurationMismatch:
            String(localized: "wordcloud.compare.frequency.settings",
                   defaultValue: "Your Word Cloud settings count words differently from the series’ word counts, so Distinctive can’t rank them. Both clouds are sized by frequency.")
        case .pending, .noArtifact, .languageAnalysisUnavailable:
            String(localized: "wordcloud.compare.frequency.noCounts",
                   defaultValue: "The app couldn’t read its word counts for the series, so both clouds are sized by frequency.")
        case .noTermsAboveFloor, .nothingOverRepresented, .noSeriesDocuments:
            String(format: String(localized: "wordcloud.compare.frequency.nothing %@",
                                  defaultValue: "In “%@” Distinctive found nothing to rank, so both clouds are sized by frequency."),
                   title)
        }
    }
}

// MARK: - WordCloudComparisonView

/// Side-by-side comparison of two word clouds.
///
/// Renders two `ComparativeCloudColumn`s — laid out horizontally when there's room
/// and stacked vertically on a narrow (iPhone) width. Pushed onto `WordCloudView`'s
/// navigation stack via its "Compare with…" menu.
///
/// Version history:
///   1.0 — Word Cloud feature: Phase 4 comparative clouds
///   1.1 — 2026-12-29 (row L188, #2369 and the owner's answer 956): both clouds keep the kind of word and the measure of the
///         one it was opened from, and the page says what they show
struct WordCloudComparisonView: View {

    /// What to compare, and how.
    let comparison: WordCloudComparison

    /// Shared with `WordCloudView` so the comparison honours the same stopword policy.
    @AppStorage("frus.wordcloud.excludeBoilerplate") private var excludeBoilerplate = true
    /// What each column has found.
    @State private var first: WordCloudComparison.Reading?
    @State private var second: WordCloudComparison.Reading?
    /// The reader's text size. At the five largest the page scrolls (``largeClouds``).
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        let sizing = comparison.sizing(first: first, second: second)
        Group {
            if textSize.isAccessibilitySize {
                largeClouds(sizing)
            } else {
                VStack(spacing: 0) {
                    shows(sizing)
                    Divider()
                    GeometryReader { geo in
                        let horizontal = geo.size.width > geo.size.height && geo.size.width > 700
                        let columns = horizontal ? AnyLayout(HStackLayout(spacing: 0)) : AnyLayout(VStackLayout(spacing: 0))
                        columns {
                            column(comparison.primary, sizing: sizing) { first = $0 }
                            Divider()
                            column(comparison.secondary, sizing: sizing) { second = $0 }
                        }
                    }
                }
            }
        }
        .navigationTitle(String(localized: "wordcloud.compare.title", defaultValue: "Compare"))
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    /// The page at the accessibility text sizes, where the words over the clouds take most of a phone: it scrolls, and each cloud
    /// keeps a height it can be read at.
    private func largeClouds(_ sizing: WordCloudComparison.Sizing) -> some View {
        ScrollView {
            VStack(spacing: 0) {
                shows(sizing)
                Divider()
                column(comparison.primary, sizing: sizing, cloudHeight: 340) { first = $0 }
                Divider()
                column(comparison.secondary, sizing: sizing, cloudHeight: 340) { second = $0 }
            }
        }
    }

    private func column(_ scope: WordCloudScope, sizing: WordCloudComparison.Sizing, cloudHeight: CGFloat? = nil,
                        found: @escaping (WordCloudComparison.Reading?) -> Void) -> some View {
        ComparativeCloudColumn(scope: scope, comparison: comparison, sizing: sizing, excludeBoilerplate: excludeBoilerplate,
                               cloudHeight: cloudHeight, found: found)
    }

    /// The kind of word and the measure, by the names their controls have, and why it's frequency where the reader had chosen
    /// Distinctive.
    private func shows(_ sizing: WordCloudComparison.Sizing) -> some View {
        let measure: KeynessCloudMeasure = switch sizing {
        case .waiting, .distinctive: .keyness
        case .frequency, .frequencyInstead: .frequency
        }
        return VStack(alignment: .leading, spacing: 2) {
            Text(String(format: String(localized: "wordcloud.compare.shows %@ %@", defaultValue: "%1$@ · %2$@"),
                        comparison.lens.label, measure.pickerLabel))
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("wordcloud.compare.shows")
            if case .frequencyInstead(let why) = sizing {
                // Whole where there's room, and in a strip that scrolls at the largest text sizes, as the printed-forms note
                // is: this page doesn't scroll.
                ViewThatFits(in: .vertical) {
                    whyFrequency(why).fixedSize(horizontal: false, vertical: true)
                    ScrollView { whyFrequency(why) }.frame(maxHeight: PrintedFormsNote.scrollingHeight)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private func whyFrequency(_ why: String) -> some View {
        Text(why).font(.caption).foregroundStyle(.secondary).accessibilityIdentifier("wordcloud.compare.why")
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
///   1.6 — 2026-12-29 (row L188, #2369): the column counts the comparison's kind of word, ranks it where Distinctive was
///          asked for and tells the page what it found, and says how far its count has come. It draws Sentiment's two colors,
///          and says what the Word Cloud says where a scope has none of that kind of word. A volume's heading leaves out the
///          series' name, and at the accessibility text sizes the page scrolls
struct ComparativeCloudColumn: View {

    /// The scope this column visualises.
    let scope: WordCloudScope
    /// What it is part of: the kind of word, the measure asked for, and the words left out by hand.
    let comparison: WordCloudComparison
    /// What both columns are sized by.
    let sizing: WordCloudComparison.Sizing
    /// Whether the diplomatic stopword layer is active.
    let excludeBoilerplate: Bool
    /// How tall the cloud is, or `nil` for the height its column leaves it.
    var cloudHeight: CGFloat?
    /// Tells the page what this column found, and `nil` while it counts again.
    let found: (WordCloudComparison.Reading?) -> Void

    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    /// Sentiment marks its words with + and − for a reader who asks not to be told by color, as the Word Cloud does.
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor

    // Device-local appearance, shared with the main word-cloud view.
    @AppStorage(WordCloudSettings.Keys.fontDesign) private var fontDesignRaw = WordCloudFontDesign.rounded.rawValue
    @AppStorage(WordCloudSettings.Keys.density) private var densityRaw = WordCloudDensity.balanced.rawValue

    @State private var result: WordCloudResult = .empty
    @State private var title: String = ""
    /// What a working corpus amounts to on this device (L65); `nil` for every other scope.
    @State private var coverage: WorkingCorpusResolution?
    /// How much of a saved search is counted (L172); `nil` for every other scope, and for a search counted whole.
    @State private var searchCut: SavedSearchCut?
    /// It counts as soon as it's shown, so it begins as counting: it drew "No Terms" for a moment first.
    @State private var isLoading = true
    @State private var placements: [PlacedWord] = []
    /// The scope's Distinctive ranking, or why there is none; `nil` where it wasn't asked for.
    @State private var outcome: KeynessCloud.Outcome?
    /// What this device's language analysis can do, which decides whether the kind of word can be found.
    @State private var languageHealth: NaturalLanguageHealth?
    /// How far the count has come.
    @State private var progress = WordCloudProgressModel()

    /// The kind of word shown.
    private var lens: WordCloudLens { comparison.lens }
    /// The ranking, while the page sizes both columns by it.
    private var ranking: KeynessCloud.Ranking? {
        guard sizing == .distinctive, case .ranked(let ranking) = outcome else { return nil }
        return ranking
    }

    /// The resolved typeface family for the column.
    private var fontDesign: WordCloudFontDesign { WordCloudFontDesign(rawValue: fontDesignRaw) ?? .rounded }
    /// The resolved packing density for the column.
    private var density: WordCloudDensity { WordCloudDensity(rawValue: densityRaw) ?? .balanced }

    /// Fewer words than the full view — these columns are smaller.
    private static let termLimit = 80
    /// The words the column shows, the first ``termLimit`` of the count. The count itself is the Word Cloud's, of
    /// `WordCloudLoader.standardTermLimit` terms: the number asked for is part of what a count is kept under, in memory
    /// and on disk, so a column that asked for 80 had the scope counted again from its first document (L172).
    private var shownTerms: [TermCount] { Array(result.visibleTerms(excluding: comparison.hidden).prefix(Self.termLimit)) }
    /// The ranking's rows, as many as the column has room for.
    private var shownScores: [KeynessScore] { Array((ranking?.scores ?? []).prefix(Self.termLimit)) }
    /// The scope's name as the column's heading and the page's sentences give it: a volume's without the series' name, which both
    /// columns began with, so that two volumes of one subseries were headed alike (`VolumeBarTitle`, the owner's answer 614).
    private var drawnTitle: String { VolumeBarTitle.drawnTitle(for: title) }
    /// What the column's main part shows, by the Word Cloud's own rule.
    private var state: WordCloudDisplayState {
        WordCloudDisplayState.resolve(serviceAvailable: true, isLoading: isLoading || sizing == .waiting, errorMessage: nil,
                                      result: result, lens: lens, languageAnalysis: languageHealth)
    }
    /// Whether words carry + or − (``differentiateWithoutColor``).
    private var marksSentiment: Bool { differentiateWithoutColor && lens.colorsBySentiment }

    private static let palette: [Color] = [
        .blue, .teal, .indigo, .purple, .pink, .orange, .green, .red, .cyan, .mint
    ]

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            Group {
                switch state {
                case .loading, .serviceUnavailable, .failed:
                    WordCloudLoadingView(fraction: progress.fraction, message: WordCloudView.loadingMessage(for: scope))
                case .noIndexedText:
                    ContentUnavailableView(
                        String(localized: "wordcloud.compare.empty", defaultValue: "No Terms"),
                        systemImage: WordCloudGlyph.symbol
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                case .lensUnavailable, .noTerms, .insufficientSignal, .terms:
                    WordCloudMainArea(state: state) { cloud }
                }
            }
            .frame(height: cloudHeight)
        }
        .task(id: TaskKey(signature: scope.signature, exclude: excludeBoilerplate, lens: lens,
                          measure: comparison.measure, language: LanguageAnalysisMonitor.shared.revision)) {
            await load()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(drawnTitle)
                .font(.subheadline.weight(.semibold))
                .lineLimit(cloudHeight == nil ? 2 : nil)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityLabel(title)
            // The Word Cloud's own count line, so the two say it the same way (#1374): the ranking's, of the documents it
            // counted, where the page is sized by Distinctive.
            if let count = WordCloudDisplayState.headerCountLine(
                for: state, shownTerms: ranking == nil ? shownTerms.count : shownScores.count,
                documentCount: rankedDocuments ?? result.documentCount) {
                Text(count)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            // A working corpus's own sentence, both numbers always (L65), in the colour its rows give it.
            if let coverage {
                Text(coverage.coverageDescription)
                    .font(.caption2)
                    .foregroundStyle(coverage.isComplete ? Color.secondary : FRUSTheme.warningText)
            }
            if let searchCut {
                Text(searchCut.sentence(countingDocuments: rankedDocuments))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let printed = WordCloudDisplayState.printedFormsNote(result, lens: lens, ranking: ranking) {
                PrintedFormsNote(text: printed)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    /// The documents Distinctive counted, or `nil` where the page is sized by frequency.
    private var rankedDocuments: Int? { ranking == nil ? nil : result.series?.documentCount }

    private var cloud: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(placements) { word in
                    Text(word.term)
                        .font(.system(size: word.fontSize, weight: .semibold, design: fontDesign.swiftUIDesign))
                        .foregroundStyle(lens.colorsBySentiment
                            ? WordCloudDisplayState.sentimentColor(of: WordCloudLexicons.bareTerm(word.term))
                            : Self.palette[word.colorIndex % Self.palette.count])
                        .fixedSize()
                        .rotationEffect(.degrees(word.rotationDegrees))
                        .position(word.center)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .task(id: LayoutKey(width: geo.size.width, height: geo.size.height,
                                signature: scope.signature, termCount: shownTerms.count, ranked: shownScores.count,
                                fontDesign: fontDesign, density: density, marks: marksSentiment)) {
                let terms = ranking == nil ? shownTerms : KeynessCloud.layoutTerms(shownScores)
                placements = WordCloudLayout.place(
                    terms: marksSentiment
                        ? terms.map { TermCount(term: WordCloudLexicons.markedTerm($0.term), count: $0.count) } : terms,
                    in: geo.size,
                    maxWords: Self.termLimit, minFontSize: 11, maxFontSize: 46,
                    spacingScale: density.spacingScale, widthFactor: fontDesign.widthFactor
                )
            }
        }
        .accessibilityRepresentation {
            // Sized by Distinctive, a word's number is how much more often it is used here, and not how often.
            if ranking == nil {
                List(Array(shownTerms.enumerated()), id: \.element.id) { index, term in
                    Text(verbatim: "\(index + 1). \(term.term) — \(term.count.formatted())")
                }.measuresLastRows()
            } else {
                List(Array(shownScores.enumerated()), id: \.element.id) { index, score in
                    Text(verbatim: "\(index + 1). \(score.term) — \(WordCloudDisplayState.foldDifference(score))")
                }.measuresLastRows()
            }
        }
    }

    private func load() async {
        isLoading = true
        outcome = nil
        found(nil)
        let health = await NaturalLanguageReadiness.verdictWhenReady().health
        if Task.isCancelled { return }
        languageHealth = health
        let hidden = WordCloudOverrides.hidden(for: scope.signature), model = progress
        do {
            let (computed, loadedTitle, loadedCoverage, loadedCut) = try await WordCloudLoader.load(
                scope: scope, excludeBoilerplate: excludeBoilerplate,
                hiddenWords: hidden, limit: WordCloudLoader.standardTermLimit, lens: lens,
                appState: appState, modelContext: modelContext,
                progress: { counted, total in
                    Task { @MainActor in model.fraction = total > 0 ? Double(counted) / Double(total) : nil }
                }
            )
            if Task.isCancelled { return }
            title = loadedTitle
            coverage = loadedCoverage
            searchCut = loadedCut
            result = computed
        } catch {
            if Task.isCancelled { return }
            result = .empty
        }
        if comparison.measure == .keyness {
            await BundledKeynessBaseline.prepare()
            if Task.isCancelled { return }
            let ranked = KeynessCloud.rank(
                distinctiveOf: result, hiding: comparison.hidden, termLimit: WordCloudLoader.standardTermLimit, lens: lens,
                tuning: WordCloudSettings.tuning, includeDiplomatic: excludeBoilerplate,
                languageAnalysis: result.languageAnalysis ?? health)
            outcome = ranked
            found(WordCloudComparison.Reading(title: drawnTitle, outcome: ranked))
        }
        progress.fraction = nil
        isLoading = false
    }

    /// Drives a reload when the scope or stopword policy changes — or when a re-check adopts a better
    /// language-analysis verdict (`language`, #1539), so a column counted as printed is counted again
    /// and its "Counted as printed" note goes.
    private struct TaskKey: Equatable {
        let signature: String
        let exclude: Bool
        let lens: WordCloudLens
        let measure: KeynessCloudMeasure
        let language: Int
    }

    private struct LayoutKey: Equatable {
        let width: CGFloat
        let height: CGFloat
        let signature: String
        let termCount: Int
        let ranked: Int
        let fontDesign: WordCloudFontDesign
        let density: WordCloudDensity
        let marks: Bool
    }
}
