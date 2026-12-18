// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - IndexingSummaryCard

/// Post-indexing success card shown after a volume finishes indexing.
///
/// Renders in two layout modes depending on platform:
/// - **iOS** (`.banner`): compact two-row strip above the tab bar, matching the height of
///   `IndexingBannerView`. Wraps itself in a `VStack + Divider + .bar` background.
/// - **macOS** (`.sheet`): full-size centred card for use inside `CorpusVolumeDetailView`.
///
/// Auto-dismisses after 6 seconds via a `.task` modifier; the task is cancelled automatically
/// when the card disappears (e.g. when the caller clears `completedIndexingMetadata`), so
/// `onDismiss` is never called twice.
///
/// ## Navigation
/// "Search this volume →" constructs a `SearchParameters` scoped to the volume ID and
/// calls `onSearchVolume`. The caller is responsible for setting `AppState.pendingSearch`
/// and switching to the Search tab / window. `onDismiss` is also called so the card
/// clears before the navigation completes.
///
/// Version history:
///   1.0 — Session 114: initial implementation
///   1.1 — Dynamic Type pass 2026-07-04: iOS banner caption fonts scale via
///          `FRUSTheme.captionFont` / `captionSmallFont`; the macOS sheet hero
///          glyph scales via `@ScaledMetric` (capped at accessibility3).
///   1.2 — Dynamic Type review 2026-07-04: glyph cap enforced in code via
///          `FRUSTheme.cappedGlyphSize` (the `.dynamicTypeSize` cap was inert
///          on a `.system(size:)` font).
///   1.3 — `queueVolumeCount`: the card now fires once per indexing QUEUE rather than
///          once per volume, so it can say how many volumes became searchable.
///   1.4 — 2026-11-29 (L72, #2046): the date range's two days printed through the kit's
///          `DateRange.monthLabel(ofDay:in:locale:)`.
///   1.5 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
struct IndexingSummaryCard: View {

    /// Aggregate metrics from the completed indexing pass.
    let metadata: VolumeMetadataDiscovered
    /// Human-readable volume title resolved from `ManifestStore`, or `nil` to fall back
    /// to `metadata.volumeId`.
    let volumeTitle: String?
    /// Volumes made searchable by the queue that just finished, when it held more than
    /// one. `nil` — the default, and what every per-volume caller passes — keeps the
    /// original single-volume wording.
    ///
    /// The card fires once per *queue* now rather than once per volume, so after a
    /// subseries download the honest headline is "27 volumes ready to search", not the
    /// name of whichever volume happened to finish last.
    var queueVolumeCount: Int?
    /// Called when the user taps "Search this volume". The caller sets `pendingSearch`
    /// and switches to Search, then calls `onDismiss` to clear the card.
    let onSearchVolume: (String) -> Void
    /// Called when the card should be dismissed: after auto-dismiss or on action tap.
    let onDismiss: () -> Void

    #if os(macOS)
    /// Point size of the macOS sheet's success glyph, scaled with Dynamic Type
    /// relative to `.largeTitle` so it tracks the `.headline` title beside it.
    @ScaledMetric(relativeTo: .largeTitle) private var successGlyphSize: CGFloat = 48
    #endif

    var body: some View {
        #if os(iOS)
        bannerBody
        #else
        sheetBody
        #endif
    }

    /// The banner headline: queue-grained when a multi-volume queue just finished,
    /// per-volume otherwise.
    private var headlineText: String {
        if let count = queueVolumeCount, count > 1 { return queueHeadline(count) }
        return String(
            localized: "indexing.summary.banner.title",
            defaultValue: "Indexed \(volumeTitle ?? metadata.volumeId)"
        )
    }

    /// "27 volumes ready to search" — the thing the user was actually waiting to learn.
    private func queueHeadline(_ count: Int) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "indexing.summary.queue.title.one",
                                     defaultValue: "%@ volume ready to search",
                                     comment: "Shown when a whole download queue finishes indexing; count is always > 1"),
                         many: String(localized: "indexing.summary.queue.title.many",
                                      defaultValue: "%@ volumes ready to search",
                                      comment: "Shown when a whole download queue finishes indexing; count is always > 1"))
    }

    // MARK: - iOS Banner Layout

    #if os(iOS)
    private var bannerBody: some View {
        VStack(spacing: 0) {
            Divider()
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(FRUSTheme.captionFont)
                        .foregroundStyle(.green)

                    Text(headlineText)
                    .font(FRUSTheme.captionFont)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)

                    Spacer()

                    Button {
                        onSearchVolume(metadata.volumeId)
                        onDismiss()
                    } label: {
                        Text(String(localized: "indexing.summary.search", defaultValue: "Search →"))
                            .font(FRUSTheme.captionFont.weight(.medium))
                    }
                    .buttonStyle(.borderless)
                }

                if let summary = statsSummaryLine {
                    Text(summary)
                        .font(FRUSTheme.captionSmallFont)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
            }
            .padding(.horizontal, FRUSTheme.documentHorizontalPadding)
            .padding(.vertical, 5)
            .background(.bar)
        }
        .task {
            try? await Task.sleep(for: .seconds(6))
            onDismiss()
        }
    }
    #endif

    // MARK: - macOS Sheet Layout

    #if os(macOS)
    private var sheetBody: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: FRUSTheme.cappedGlyphSize(successGlyphSize, base: 48)))
                .foregroundStyle(.green)

            VStack(spacing: 6) {
                Text(queueVolumeCount.map { queueHeadline($0) } ?? (volumeTitle ?? metadata.volumeId))
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)

                if let summary = statsSummaryLine {
                    Text(summary)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }

                if let dateRange = formattedDateRange {
                    Text(dateRange)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }
            .frame(maxWidth: 380)
            .multilineTextAlignment(.center)

            Button {
                onSearchVolume(metadata.volumeId)
                onDismiss()
            } label: {
                Label(
                    String(localized: "indexing.summary.searchVolume",
                           defaultValue: "Search this volume"),
                    systemImage: "magnifyingglass"
                )
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
        .task {
            try? await Task.sleep(for: .seconds(6))
            onDismiss()
        }
    }
    #endif

    // MARK: - Shared Helpers

    private var statsSummaryLine: String? {
        var segments: [String] = []
        if metadata.totalDocuments > 0 {
            segments.append(CountCopy.phrase(metadata.totalDocuments,
                                             one: String(localized: "indexing.summary.docs.one",
                                                         defaultValue: "%@ document"),
                                             many: String(localized: "indexing.summary.docs.many",
                                                          defaultValue: "%@ documents")))
        }
        if metadata.uniquePersonCount > 0 {
            segments.append(CountCopy.phrase(metadata.uniquePersonCount,
                                             one: String(localized: "indexing.summary.persons.one",
                                                         defaultValue: "%@ person"),
                                             many: String(localized: "indexing.summary.persons.many",
                                                          defaultValue: "%@ persons")))
        }
        if metadata.crossReferenceCount > 0 {
            segments.append(CountCopy.phrase(metadata.crossReferenceCount,
                                             one: String(localized: "indexing.summary.links.one",
                                                         defaultValue: "%@ link"),
                                             many: String(localized: "indexing.summary.links.many",
                                                          defaultValue: "%@ links")))
        }
        return segments.isEmpty ? nil : segments.joined(separator: " · ")
    }

    private var formattedDateRange: String? {
        guard let minISO = metadata.dateRangeMin,
              let maxISO = metadata.dateRangeMax else { return nil }
        let minStr = formatISODate(minISO) ?? minISO
        let maxStr = formatISODate(maxISO) ?? maxISO
        return String(
            localized: "indexing.summary.dateRange",
            defaultValue: "\(minStr) – \(maxStr)"
        )
    }

    /// The range's day as its month and year in the device's zone and words, through the kit's helper (#2046).
    private func formatISODate(_ iso: String) -> String? {
        DateRange.monthLabel(ofDay: iso, in: .current, locale: .current)
    }
}
