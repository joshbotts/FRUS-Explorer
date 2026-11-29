// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - HTMLCollectionExporter

/// Exports a collection's metadata and documents to a self-contained HTML file with embedded CSS.
///
/// Receives a `CollectionExportMetadata` snapshot (name, optional note) together with
/// pre-resolved `CollectionExportDocument` payloads so no SwiftData access is needed
/// during rendering.
///
/// The output is a single `.html` file — no external resources required.
/// Structure:
///   - `<header>` — collection title and optional note
///   - `<nav>` — table of contents with anchor links to each document section
///   - One `<section>` per document, with an optional research-note callout
///
/// All HTML construction lives in the shared `CollectionItemHTMLRenderer` (also consumed
/// by the live collection preview); this type only adds the export-specific concerns:
/// the optional word-cloud figure image and writing the assembled page to disk.
///
/// ## File location
/// Output is written to `FileManager.default.temporaryDirectory`.
///
/// Version history:
///   1.0 — Session 22: initial implementation
///   1.1 — Session 32: replaced `Collection` parameter with `CollectionExportMetadata`
///   1.2 — Session 73: citation headings link to history.state.gov (target=_blank);
///          URL displayed as `.doc-url` paragraph; body text split on "\n\n" into `<p>` tags;
///          research note split into paragraphs; new CSS for `.doc-ext-link` and `.doc-url`
///   1.3 — Session 81: rich rendering via `FRUSDocumentRenderModel` when available;
///          `renderModelToHTML` walks render nodes emitting semantic HTML; flat-text
///          fallback preserved; new CSS for headings, datelines, footnotes, attachments
///   1.4 — Session 83: `markdownItalics(_:)` applies `_text_` → `<em>text</em>`
///          conversion to the collection note field
///   1.5 — Session 128: `markdownItalics(_:)` now applied to citation labels in ToC and
///          section headings, and to research note paragraphs; `options: CollectionExportOptions`
///          parameter controls ToC label style; `noteTexts: [String]` and `includeDocumentBody`
///          respected for per-entry content selection
///   1.6 — Session 146: document body rendered via `FRUSRenderNodeHTMLSerializer` (replaces
///          private `renderModelToHTML` / `blockNodeToHTML` / `inlineNodeToHTML`); CSS replaced
///          by shared `HTMLTemplate.documentCSS` + `FRUSTheme.cssVariables` + print overrides
///   1.7 — Session 2026-07-02 data-loss fix: `proseHTML` no longer silently drops a prose
///          block whose payload predates the RTF storage format — the shared
///          `CollectionProse.paragraphs(fromRTF:)` now decodes legacy Phase 3b JSON
///          `AttributedString` blobs (bold/italic preserved) instead of returning `[]`
///   1.8 — Authoring Phase 2b: all HTML construction (`buildHTML`, embedded CSS, prose /
///          escaping / anchor helpers) extracted verbatim into the shared
///          `CollectionItemHTMLRenderer`; this type is now a thin assemble-and-write wrapper
///   1.9 — #1373: awaits `WordCloudExporter.collectionCloudImage`, which now waits for the
///          language tagger's warm-up off the main thread
///   1.10 — #1463: the file is named through `CollectionExportNaming`, so an unnamed collection
///          writes `Untitled Collection.html` rather than a hidden `.html`
///   1.11 — #1516: a figure's image is embedded in the page (`figureImages`, handed to the renderer)
///   1.12 — 2026-10-25 (FRUS Explorer Light, S18a): moved to FRUSCoreKit, public. The host passes in
///          where figures come from and how the word cloud is drawn (`wordCloud`), which the exporter
///          took from the app's `FigureImageStore.shared` and `WordCloudExporter`: the app's
///          `ExportFormat.makeExporter()` passes both, and an exporter given none draws no cloud
///   1.13 — L55: hands the renderer the whole cloud, its terms with its image, which it prints under the image as
///          tables (`CollectionWordCloud.tables(locale:)`)
public final class HTMLCollectionExporter: CollectionExporter {

    /// Where figure images come from (#1516): the app's store, which `ExportFormat.makeExporter()`
    /// passes, a test's own, or none, which prints each figure's placeholder.
    public var figureImages: any FigureImageSource

    /// How the collection's word cloud is drawn when the options ask for one: the app draws it with
    /// its tokenizer and renderer (`CollectionWordCloud.drawnByTheApp`); `nil` draws none.
    public var wordCloud: CollectionWordCloudDrawing?

    /// Creates an exporter.
    ///
    /// - Parameters:
    ///   - figureImages: Where figure images come from; none by default.
    ///   - wordCloud: How the word cloud is drawn; none by default.
    public init(figureImages: any FigureImageSource = NoFigureImages(),
                wordCloud: CollectionWordCloudDrawing? = nil) {
        self.figureImages = figureImages
        self.wordCloud = wordCloud
    }

    // MARK: - CollectionExporter

    @MainActor
    public func export(
        metadata: CollectionExportMetadata,
        items: [CollectionExportItem],
        options: CollectionExportOptions
    ) async throws -> URL {
        var cloud: CollectionWordCloud?
        if options.includeWordCloud, let wordCloud {
            cloud = await wordCloud(items.documents.map(\.bodyText), metadata.name)
        }
        var renderer = CollectionItemHTMLRenderer(options: options)
        renderer.figureImages = figureImages
        let html = renderer.pageHTML(metadata: metadata, items: items, wordCloud: cloud)
        let url = CollectionExportNaming.temporaryFileURL(savedName: metadata.name, suffix: ".html")
        do {
            try html.write(to: url, atomically: true, encoding: .utf8)
        } catch {
            throw ExportError.writeFailure(underlying: error)
        }
        return url
    }
}
