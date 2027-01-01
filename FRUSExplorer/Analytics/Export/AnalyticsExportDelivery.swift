// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import UniformTypeIdentifiers
#if os(macOS)
import AppKit
#endif

// MARK: - AnalyticsExportFile

/// A file produced for export, ready to be shared (D3).
///
/// A fresh `id` per instance so `.sheet(item:)` re-presents when the same chart is exported twice.
///
/// Version history:
///   1.0 — D3 Phase 0: initial implementation
///   1.1 — 2026-12-31 (row L195): `systemImage`, since a list of citations isn't always a table
struct AnalyticsExportFile: Identifiable, Hashable {
    let id = UUID()
    /// The written file.
    let url: URL
    /// The file's display name.
    let filename: String
    /// The symbol that the share sheet shows over the name.
    var systemImage = "tablecells"
}

// MARK: - AnalyticsExportOutcome

/// What happened when an export was delivered (D3).
///
/// Unlike the word-cloud exporter — which returns `nil` on failure, so a write error silently
/// presents nothing — every outcome here is explicit, so a caller can surface a failure.
///
/// Version history:
///   1.0 — D3 Phase 0: initial implementation
enum AnalyticsExportOutcome {
    /// iOS: the file is written and should be presented in a share sheet.
    case share(AnalyticsExportFile)
    /// macOS: the file was written to the destination the user chose.
    case saved(URL)
    /// The user dismissed the save panel.
    case cancelled
    /// The export failed; the payload is a human-readable reason.
    case failed(String)
}

// MARK: - AnalyticsExportDelivery

/// Writes an analytics export to disk and hands it to the platform's delivery affordance (D3).
///
/// - **macOS** presents `NSSavePanel` and writes straight to the chosen destination, matching the
///   Collections exporters — a historian saving a figure wants a filename and a folder, and a
///   temp-directory file can be purged out from under them.
/// - **iOS** writes into a per-export subdirectory of the temporary directory (so two exports of the
///   same chart cannot overwrite each other) and returns it for a `ShareLink` sheet.
///
/// Version history:
///   1.0 — D3 Phase 0: initial implementation
///   1.1 — the 2026-09-28 audit, beside #1498: `filenameStem` cuts a title too long for a file name
///   1.2 — 2026-12-13 (row L126): a file is named for the reader's own day, at the moment its statement prints, not
///         for the day in UTC
///   1.3 — 2026-12-29 (row L198, the owner's answer 977): a save that fails says why and what to do in the app's words
///   1.4 — 2026-12-31 (row L195): `deliverWritten`, for a file that took a moment to write, whose save panel leaves the rest of
///          the app's work going; a CSV begins with the mark that Excel needs (the owner's answer 1038)
@MainActor
enum AnalyticsExportDelivery {

    /// Delivers UTF-8 text (a provenance-stamped CSV) as `filename`. A CSV begins with the mark that Excel needs to read it as
    /// UTF-8 (`ChartInspectorData.csvFile(_:)`, the owner's answer 1038), and text of another kind doesn't.
    ///
    /// - Parameters:
    ///   - text: The file's contents.
    ///   - filename: The suggested name, extension included.
    ///   - contentType: The file's type, for the macOS save panel.
    /// - Returns: What happened — a file to share, a saved destination, a cancellation, or a failure.
    static func deliver(text: String, filename: String, contentType: UTType = .commaSeparatedText) -> AnalyticsExportOutcome {
        deliver(data: contentType == .commaSeparatedText ? ChartInspectorData.csvFile(text) : Data(text.utf8),
                filename: filename, contentType: contentType)
    }

    /// Delivers raw bytes (an image or PDF) as `filename`. See `deliver(text:filename:contentType:)`.
    ///
    /// - Parameters:
    ///   - data: The file's contents.
    ///   - filename: The suggested name, extension included.
    ///   - contentType: The file's type, for the macOS save panel.
    /// - Returns: What happened — a file to share, a saved destination, a cancellation, or a failure.
    static func deliver(data: Data, filename: String, contentType: UTType) -> AnalyticsExportOutcome {
        #if os(macOS)
        let panel = NSSavePanel()
        panel.nameFieldStringValue = filename
        panel.allowedContentTypes = [contentType]
        panel.canCreateDirectories = true
        panel.isExtensionHidden = false
        guard panel.runModal() == .OK, let url = panel.url else { return .cancelled }
        do {
            try data.write(to: url, options: .atomic)
            return .saved(url)
        } catch {
            return .failed(ExportDestinationWriter.failedLine(error, savingIn: url.deletingLastPathComponent(), over: url))
        }
        #else
        // A per-export subdirectory keeps same-named exports from clobbering one another, which the
        // word-cloud exporter's flat temp-directory writes do.
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("analytics-export", isDirectory: true)
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let url = directory.appendingPathComponent(filename)
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try data.write(to: url, options: .atomic)
            return .share(AnalyticsExportFile(url: url, filename: filename))
        } catch {
            return .failed(FailureWords.sentence(for: error, "Making a file to share", otherwise: ExportError.fileNotMade))
        }
        #endif
    }

    /// Delivers raw bytes that took a moment to write, for a caller that has awaited them (row L195).
    ///
    /// The save panel is opened from the run loop, as a button's action opens one, and not from the caller's task. A task's code
    /// is one job of the main queue, and nothing else on the main actor runs until that job ends: a download's progress, or a
    /// search in another window, would stand still for as long as the panel is open. See ``fromTheRunLoop(_:)``.
    ///
    /// - Parameters:
    ///   - data: The file's contents.
    ///   - filename: The suggested name, extension included.
    ///   - contentType: The file's type, for the macOS save panel.
    ///   - systemImage: The symbol of its kind, for the share sheet.
    /// - Returns: What happened, as `deliver(data:filename:contentType:)` says it.
    static func deliverWritten(_ data: Data, filename: String, contentType: UTType, systemImage: String) async -> AnalyticsExportOutcome {
        let outcome = await fromTheRunLoop { deliver(data: data, filename: filename, contentType: contentType) }
        guard case .share(var file) = outcome else { return outcome }
        file.systemImage = systemImage
        return .share(file)
    }

    /// Runs `work` from the main run loop, between two jobs of the main queue, so that a panel which nests the run loop leaves the
    /// main queue free. Measured on 2026-12-31 with a run loop nested for 0.6 seconds: another main-actor task ran 0 times when it
    /// was nested inside a task, and 23 times this way.
    ///
    /// - Parameter work: What to run.
    /// - Returns: What it gives.
    static func fromTheRunLoop<Value: Sendable>(_ work: @escaping @MainActor @Sendable () -> Value) async -> Value {
        await withCheckedContinuation { continuation in
            RunLoop.main.perform { MainActor.assumeIsolated { continuation.resume(returning: work()) } }
        }
    }

    /// A filesystem-safe filename stem built from a chart title, with a date stamp so repeat exports
    /// of the same chart are distinguishable in a download folder.
    ///
    /// The date is the day on the reader's own clock, as the file's plate and its method give it, written year first so
    /// names sort. Until row L126 it was the day in UTC, so a chart exported in the evening in Washington was named for
    /// the next day. `date` has no default, so that a caller passes the moment its statement prints.
    ///
    /// The title's part is cut, on a whole character, so the prefix, the date and an extension of up
    /// to 8 characters fit the file system (`ExportFileName`; every caller appends 4, `.csv`, `.png` or
    /// `.pdf`). Uncut, a word cloud of the manifest's longest volume title (`frus1865p4`) made a
    /// 515-byte PNG name, and the iOS share sheet's write failed (the 2026-09-28 audit, beside #1498).
    ///
    /// - Parameters:
    ///   - title: The chart's title.
    ///   - prefix: The filename family, so a word cloud is not filed as a chart.
    ///   - date: The moment the file's statement prints (`AnalyticsProvenance.exportDate`).
    ///   - timeZone: The zone the day is read in: the reader's own, unless a test names one.
    /// - Returns: A sanitized stem, e.g. `FRUS-Analytics-sovereignty-by-Year-2026-07-24`.
    nonisolated static func filenameStem(title: String,
                                         prefix: String = "FRUS-Analytics",
                                         date: Date,
                                         timeZone: TimeZone = .current) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_ "))
        let cleaned = title.unicodeScalars.map { allowed.contains($0) ? Character($0) : " " }
        var stem = String(cleaned)
            .trimmingCharacters(in: .whitespaces)
            .replacingOccurrences(of: " +", with: " ", options: .regularExpression)
            .replacingOccurrences(of: " ", with: "-")
        let stamp = date.formatted(Date.ISO8601FormatStyle(timeZone: timeZone).year().month().day().dateSeparator(.dash))
        // The prefix, the date, the two hyphens joining them, and the extension a caller appends.
        let extensionAllowance = 8
        let fitted = ExportFileName.fitting(
            stem, reserving: ExportFileName.length(of: prefix) + ExportFileName.length(of: stamp) + 2
                + extensionAllowance)
        if fitted.count < stem.count {
            stem = fitted
            while stem.hasSuffix("-") { stem.removeLast() }
        }
        if stem.isEmpty { stem = "chart" }
        return "\(prefix)-\(stem)-\(stamp)"
    }
}

// MARK: - AnalyticsSectionExportControl

/// The per-chart export control for the multi-chart analytics views (D3).
///
/// Person Analytics and Cross-Reference Analytics each show several charts at once, so a single
/// view-level export button would be ambiguous about which chart it acts on — the ambiguity #209
/// already moved controls into their sections to fix. This sits in a section's `controls` strip,
/// never in the collapsible header (that header is itself a `Button`, so nesting a control inside it
/// is a hit-test hazard).
///
/// Version history:
///   1.0 — D3 Phase 0b: initial implementation
struct AnalyticsSectionExportControl: View {
    /// Whether this chart currently has data to export.
    var isEnabled: Bool = true
    /// Writes and delivers this chart's provenance-stamped CSV.
    let exportCSV: () -> Void
    /// Renders and delivers this chart as a figure, or `nil` for a data-only chart (a table, or a
    /// visual this wave does not rasterize).
    var exportFigure: ((AnalyticsFigureFormat) -> Void)?

    var body: some View {
        Menu {
            Button {
                exportCSV()
            } label: {
                Label(String(localized: "analytics.export.csv", defaultValue: "Chart data (CSV)…"),
                      systemImage: "tablecells")
            }
            if let exportFigure {
                Button {
                    exportFigure(.png)
                } label: {
                    Label(String(localized: "analytics.export.png", defaultValue: "Figure (PNG)…"),
                          systemImage: "photo")
                }
                Button {
                    exportFigure(.pdf)
                } label: {
                    Label(String(localized: "analytics.export.pdf", defaultValue: "Figure (PDF)…"),
                          systemImage: "doc.richtext")
                }
            }
        } label: {
            Label(String(localized: "analytics.export.section.button", defaultValue: "Export"),
                  systemImage: "square.and.arrow.up")
        }
        .menuStyle(.button)
        .buttonStyle(.bordered)
        .controlSize(.small)
        .disabled(!isEnabled)
        .help(String(localized: "analytics.export.section.help",
                     defaultValue: "Save this chart or its numbers, with how they were counted."))
    }
}

// MARK: - AnalyticsExportShareSheet

/// The iOS delivery sheet: names the written file and offers the system share sheet (D3).
///
/// Version history:
///   1.0 — D3 Phase 0: initial implementation
///   1.1 — 2026-12-31 (row L195): the symbol is the file's own
struct AnalyticsExportShareSheet: View {
    /// The file to share.
    let item: AnalyticsExportFile
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Image(systemName: item.systemImage)
                    .font(.largeTitle)
                    .foregroundStyle(.secondary)
                Text(item.filename)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                ShareLink(item: item.url) {
                    Label(String(localized: "analytics.export.share.button", defaultValue: "Share"),
                          systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
            .navigationTitle(String(localized: "analytics.export.share.title", defaultValue: "Export"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "common.done", defaultValue: "Done")) { dismiss() }
                }
            }
        }
    }
}
