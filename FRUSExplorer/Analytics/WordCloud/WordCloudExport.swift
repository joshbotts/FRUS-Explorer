// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import ImageIO
import SwiftUI
import UniformTypeIdentifiers

/// Renders word-cloud artwork for export.
///
/// Image exports use SwiftUI `ImageRenderer` over a non-interactive
/// `WordCloudImageContent`, so the exported artwork matches the on-screen cloud
/// layout. All entry points run on the main actor because `ImageRenderer` does.
///
/// Since D3 Phase 4 the image entry point returns **bytes**, not a written file, so it composes with
/// `AnalyticsExportDelivery` — the macOS save panel and the per-export iOS temp directory the rest of
/// the analytics exports already use — and so a failure can be reported rather than swallowed.
///
/// Version history:
///   1.0 — Word Cloud feature: initial implementation
///   1.1 — D3 Phase 4: `csv` removed (the view builds a provenance-stamped table instead);
///          `image` returns `Data?` and takes an optional provenance caption line
///   1.2 — #1373: `collectionCloudImage` is `async` and awaits the language tagger's warm-up
///          before it tags, so a collection export made while the warm-up is still running — it
///          starts at launch, and can wait up to 30 s on its assets — does not hold the main thread;
///          and a cloud it counted as printed says so on the plate
///   1.3 — #1798: `collectionCloudImage` tags each document in an autorelease pool of its own, as
///          `WordFrequencyService` does
///   1.4 — L55: `collectionCloudImage` returns the cloud an export prints (`CollectionWordCloud`): its PNG, the terms
///          the image places, what was counted and the same count's distinctive terms, where it returned the PNG
///          alone and dropped the terms it had counted
///   1.5 — L106 (#2080): the distinctive terms' floor is the kit's rule (`KeynessCloud.minimumScopeCount(for:)`), which
///          the screen's ranking now states too; its value is the one this export passed
///   1.6 — 2026-12-08: row Copy-5 (decision 633): `imageData` writes the figure's title, method and app into the PNG's
///          text chunks and the PDF's document information (`AnalyticsFigureMetadata`), as every other analytics
///          figure's file carries them
enum WordCloudExporter {

    /// Fixed export canvas size (4:3, comfortable for slides and print).
    private static let canvas = CGSize(width: 1200, height: 900)

    /// The most words the export layout will place. The cloud can hold many more ranked terms than
    /// this — the CSV carries all of them — so anything the plate says about "terms shown" has to be
    /// counted from the placements, not from the caller's list.
    static let maxDrawnWords = 140

    /// Renders the cloud to PNG or PDF bytes.
    ///
    /// - Parameters:
    ///   - terms: The ranked terms.
    ///   - title: Scope title, drawn in the caption band.
    ///   - provenanceLine: Builds the identifying facts drawn under the title, given **the number of
    ///     words actually placed on the plate**. It takes that count rather than a finished string
    ///     because the layout draws at most `maxDrawnWords` and can drop more that do not fit, so a
    ///     caption built from the caller's term count would overstate what the reader can see. Pass
    ///     `nil` to leave the band title-only.
    ///   - format: PNG or PDF.
    ///   - palette: The colour palette to draw words with.
    ///   - sentimentColors: When `true`, words are coloured by sentiment polarity
    ///     instead of the rank palette, matching the on-screen sentiment lens.
    ///   - sentimentMarks: When `true`, words are prefixed with a polarity mark
    ///     (`+`/`−`) so the sentiment lens reads without colour (A8 —
    ///     `differentiateWithoutColor`), matching the on-screen marked terms.
    ///   - metadata: The figure's title, method and app, written into the PNG's text chunks and the PDF's document
    ///     information as every other analytics figure's are (row Copy-5, decision 633): the CSV's own statement, so
    ///     the file holds nothing its CSV does not print. `nil` writes none.
    /// - Returns: The encoded bytes, or `nil` when the renderer produced nothing (the caller turns
    ///   that into a user-visible failure).
    @MainActor
    static func imageData(
        terms: [TermCount],
        title: String,
        provenanceLine: ((Int) -> String)? = nil,
        metadata: AnalyticsFigureMetadata? = nil,
        format: AnalyticsFigureFormat,
        palette: [Color],
        sentimentColors: Bool = false,
        sentimentMarks: Bool = false
    ) -> Data? {
        // Leave a caption band at the bottom; lay words out above it. The provenance variant is
        // sized for a two-line title (FRUS volume titles routinely wrap) plus the facts line.
        let captionBand: CGFloat = provenanceLine == nil ? 56 : 92
        let layoutSize = CGSize(width: canvas.width, height: canvas.height - captionBand)
        let design = WordCloudSettings.fontDesign
        // A8: lay out the marked display terms so the polarity prefixes get the
        // width they render with, matching the on-screen path.
        let layoutTerms = sentimentMarks
            ? terms.map { TermCount(term: WordCloudLexicons.markedTerm($0.term), count: $0.count) }
            : terms
        let placements = WordCloudLayout.place(
            terms: layoutTerms, in: layoutSize, maxWords: maxDrawnWords, minFontSize: 16, maxFontSize: 96,
            spacingScale: WordCloudSettings.density.spacingScale, widthFactor: design.widthFactor
        )
        let content = WordCloudImageContent(
            placements: placements, title: title, size: canvas,
            captionBand: captionBand, palette: palette, sentimentColors: sentimentColors,
            fontDesign: design.swiftUIDesign, provenanceLine: provenanceLine?(placements.count)
        )

        let renderer = ImageRenderer(content: content)
        renderer.scale = 2

        switch format {
        case .png:
            guard let cgImage = renderer.cgImage else { return nil }
            let data = NSMutableData()
            guard let destination = CGImageDestinationCreateWithData(
                data as CFMutableData, UTType.png.identifier as CFString, 1, nil
            ) else { return nil }
            CGImageDestinationAddImage(destination, cgImage, metadata?.pngProperties)
            guard CGImageDestinationFinalize(destination) else { return nil }
            return data as Data

        case .pdf:
            let data = NSMutableData()
            var wrote = false
            renderer.render { size, draw in
                var box = CGRect(origin: .zero, size: size)
                guard let consumer = CGDataConsumer(data: data as CFMutableData),
                      let pdf = CGContext(consumer: consumer, mediaBox: &box, metadata?.pdfInfo) else { return }
                pdf.beginPDFPage(nil)
                draw(pdf)
                pdf.endPDFPage()
                pdf.closePDF()
                wrote = true
            }
            return wrote ? data as Data : nil
        }
    }

    /// Default colour palette for exported clouds — system colours, which take their light values
    /// because `WordCloudImageContent` pins its colour scheme to light (it did not until the
    /// 2026-09-28 audit, so a dark environment would give the words their dark tints).
    static let palette: [Color] = [
        .blue, .teal, .indigo, .purple, .pink, .orange, .green, .red, .cyan, .mint
    ]

    /// Builds a word-cloud image from raw document texts, for embedding in
    /// collection exports. Tokenises the texts directly (no index needed) and
    /// renders to a `CGImage` plus the cloud an export prints: its PNG, and since L55 the terms the image places, what
    /// was counted, and the same count's distinctive terms, ranked as the Word Cloud's *Distinctive* ranks a scope.
    ///
    /// - Parameters:
    ///   - texts: Document body texts to analyse.
    ///   - title: Caption drawn under the cloud.
    ///   - excludeBoilerplate: Whether to drop diplomatic-boilerplate words.
    /// - Returns: The rendered `CGImage` and the cloud an export prints, or `nil` when
    ///   there is no usable text.
    ///
    /// `async` for one reason (#1373): the tokenizing below runs on the main actor, and a tagger
    /// waits for `NaturalLanguageReadiness`'s warm-up — which starts at launch but can still be
    /// waiting on its assets, up to its 30 s budget when the lemma request does not answer. Awaiting
    /// the verdict first moves that wait off the main thread; by the time the tokenizer asks for a
    /// tagger it is settled.
    ///
    /// The cloud is All terms, which every verdict can draw — but without a lemmatiser it counts
    /// printed forms, and then the plate says so (`WordCloudDisplayState.countedAsPrintedPlateLine`)
    /// in the band under its title, which is otherwise title-only: the document it is embedded in
    /// carries its own provenance, and nothing else in it would tell this cloud from one counted in
    /// dictionary forms.
    @MainActor
    static func collectionCloudImage(
        texts: [String],
        title: String,
        excludeBoilerplate: Bool = true
    ) async -> (cgImage: CGImage, cloud: CollectionWordCloud)? {
        let languageAnalysis = await NaturalLanguageReadiness.verdictWhenReady().health
        let tuning = WordCloudSettings.tuning
        let tokenizer = WordCloudTokenizer.configured(
            tuning: tuning,
            includeDiplomatic: excludeBoilerplate,
            extraStopwords: WordCloudSettings.extraStopwords(for: .allTerms),
            // The form of the verdict the plate's method line is decided by below (#1608).
            wordForm: languageAnalysis.wordForm
        )
        var counts: [String: Int] = [:]
        // The words the tokenizer kept, as `WordCloudCount` totals a scope's: what keyness divides by (L55).
        var tokenTotal = 0
        // A pool for each document, as `WordFrequencyService.topTerms` has (#1798): this loop runs
        // in one turn of the main run loop, which drains nothing until it ends.
        for text in texts { tokenTotal += autoreleasepool { tokenizer.accumulate(from: text, into: &counts) } }
        let terms = counts
            .filter { $0.value >= tuning.minimumCount }
            .map { TermCount(term: $0.key, count: $0.value) }
            .sorted { $0.count != $1.count ? $0.count > $1.count : $0.term < $1.term }
        guard !terms.isEmpty else { return nil }
        // Built only to ask the Word Cloud's own rule, so the plate and the screen cannot disagree
        // about when a cloud was counted as printed; the token total plays no part in it.
        var counted = WordCloudResult(terms: terms, documentCount: texts.count, totalTokenCount: 0)
        counted.languageAnalysis = languageAnalysis
        let methodLine = WordCloudDisplayState.countedAsPrintedPlateLine(counted, lens: .allTerms)

        // Title-only unless there is a method line, which gets the taller band `imageData` uses.
        let captionBand: CGFloat = methodLine == nil ? 56 : 92
        let layoutSize = CGSize(width: canvas.width, height: canvas.height - captionBand)
        let design = WordCloudSettings.fontDesign
        let placements = WordCloudLayout.place(
            terms: Array(terms.prefix(maxDrawnWords)), in: layoutSize,
            maxWords: maxDrawnWords, minFontSize: 16, maxFontSize: 96,
            spacingScale: WordCloudSettings.density.spacingScale, widthFactor: design.widthFactor
        )
        let content = WordCloudImageContent(
            placements: placements, title: title, size: canvas,
            captionBand: captionBand, palette: palette,
            fontDesign: design.swiftUIDesign, provenanceLine: methodLine
        )
        let renderer = ImageRenderer(content: content)
        renderer.scale = 2
        guard let cgImage = renderer.cgImage else { return nil }

        let mutable = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            mutable as CFMutableData, UTType.png.identifier as CFString, 1, nil
        ) else { return nil }
        CGImageDestinationAddImage(destination, cgImage, nil)
        guard CGImageDestinationFinalize(destination) else { return nil }

        // L55: what an export prints under the image (the Collections design's A12). The terms the image places, in
        // its order, which are fewer than the 140 where a term did not fit; what was counted; and the same count's
        // distinctive terms, ranked as the Word Cloud's Distinctive ranks a scope, against the bundled reference for
        // the form the words were counted in, over every term kept that occurs often enough (the floor, or the
        // reader's minimum count where that is higher, so the caveat's number is the one that held).
        await BundledKeynessBaseline.prepare()
        let reading = KeynessCloud.rank(
            terms: terms, scopeTotal: tokenTotal, fetchedTermCount: terms.count, termLimit: .max,
            lens: .allTerms, tuning: tuning, includeDiplomatic: excludeBoilerplate,
            languageAnalysis: languageAnalysis,
            minimumScopeCount: KeynessCloud.minimumScopeCount(for: tuning))
        let cloud = CollectionWordCloud(
            png: mutable as Data, pixelWidth: cgImage.width, pixelHeight: cgImage.height,
            terms: placements.map { CollectionWordCloud.Term(term: $0.term, count: $0.count) },
            counting: CollectionWordCloud.Counting(documentCount: texts.count, termCount: terms.count,
                                                   dictionaryForms: languageAnalysis.wordForm == .dictionary),
            distinctive: CollectionWordCloud.Distinctive(reading))
        return (cgImage, cloud)
    }

}

/// Non-interactive word-cloud artwork used as the source for image exports — the analytics plate and the cloud a
/// collection's exports embed (`WordCloudExporter.collectionCloudImage`): PDF and HTML, which the export sheet asks
/// for it, and Word, whose exporter draws it when asked.
///
/// Version history:
///   1.0 — Word Cloud feature: initial implementation
///   1.1 — the 2026-09-28 audit: the plate pins its colour scheme to light and draws its credit in an explicit ink,
///          so it looks the same whatever appearance the device is in
///   1.2 — 2026-12-23 (row L176, the owner's answer 837): the facts under the title may take two lines, slightly smaller where
///          they need it. They name the lens and the hidden words now, and a long one was cut before its date
struct WordCloudImageContent: View {
    /// Pre-computed word placements (in the layout sub-rect above the caption).
    let placements: [PlacedWord]
    /// Scope title drawn in the caption band.
    let title: String
    /// Full canvas size.
    let size: CGSize
    /// Height of the bottom caption band.
    let captionBand: CGFloat
    /// Colour palette.
    let palette: [Color]
    /// When `true`, words are coloured by sentiment polarity instead of `palette`.
    var sentimentColors: Bool = false
    /// Typeface family for the rendered words (mirrors the user's cloud preference).
    var fontDesign: Font.Design = .rounded
    /// The identifying facts drawn beneath the title — scope, documents counted, app version, export
    /// date — or `nil` for a title-only band.
    ///
    /// Defaults to `nil` **deliberately**: the collection-embedded cloud
    /// (`WordCloudExporter.collectionCloudImage`) renders inside a document that carries its own
    /// provenance, so it keeps the title-only band it has always had — except for a cloud counted
    /// as printed, whose plate carries that one line, since the document says nothing about how its
    /// cloud was counted (#1373).
    var provenanceLine: String?

    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.white
            ForEach(placements) { word in
                Text(word.term)
                    .font(.system(size: word.fontSize, weight: .semibold, design: fontDesign))
                    .foregroundStyle(color(for: word))
                    .fixedSize()
                    .rotationEffect(.degrees(word.rotationDegrees))
                    .position(word.center)
            }
            VStack(spacing: 0) {
                Spacer()
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(title)
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(.black)
                            // FRUS volume titles are long enough to need a second line; without this
                            // a wrapped title squeezes the provenance line out of the band.
                            .lineLimit(2)
                        if let provenanceLine {
                            Text(provenanceLine)
                                .font(.system(size: 12))
                                .foregroundStyle(Color.black.opacity(0.6))
                                // Two fit in the band under a title of two lines. An ordinary caption takes one.
                                .lineLimit(2)
                                .minimumScaleFactor(0.85)
                        }
                    }
                    Spacer()
                    // An explicit ink, as the analytics plate sets its lines: `.secondary` followed the device, and
                    // in dark appearance resolved to a light grey on this near-white band.
                    Text(verbatim: "FRUS Explorer")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.black.opacity(0.55))
                }
                .padding(.horizontal, 28)
                .frame(height: captionBand)
                .background(Color(white: 0.96))
            }
        }
        .frame(width: size.width, height: size.height)
        // The plate is detached content, and nothing set its appearance: in a dark environment the system colours of
        // `WordCloudExporter.palette` and every semantic style here take their dark-mode values on the plate's fixed
        // light canvas and band. Whether the renderer's default environment follows the device was not measured; pin
        // light — as `AnalyticsFigureCanvas` does — so it does not matter (`WordCloudPlateAppearanceTests`).
        .environment(\.colorScheme, .light)
    }

    /// Colour for a word: sentiment polarity when `sentimentColors` is set,
    /// otherwise the rank palette. Neutral words use a mid grey, legible on the
    /// white export canvas.
    private func color(for word: PlacedWord) -> Color {
        guard sentimentColors else { return palette[word.colorIndex % palette.count] }
        switch WordCloudLexicons.polarity(of: word.term) {
        case .positive: return .green
        case .negative: return .red
        case .none:     return Color(white: 0.4)
        }
    }
}

// `WordCloudShareSheet` and `WordCloudExportItem` were removed in D3 Phase 4. The cloud now delivers
// through `AnalyticsExportDelivery` / `AnalyticsExportShareSheet` alongside the rest of the analytics
// exports, which gets it the macOS save panel it never had, a per-export iOS temp directory instead
// of flat writes that overwrote one another, and a reported failure instead of a silent no-op.
