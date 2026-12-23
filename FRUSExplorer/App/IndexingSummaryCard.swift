// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - IndexingSummaryCard

/// Post-indexing success card shown after a volume, or a queue of several, finishes indexing.
///
/// **Everything on it is about one thing, its `Subject`** (row L172, the owner's answer 857): the headline, the counts
/// under it, and what its button searches. Until then a queue's card gave the queue's number of volumes over the last
/// volume's counts, and its button searched that volume alone.
///
/// Renders in two layout modes depending on platform:
/// - **iOS** (`.banner`): compact two-row strip above the tab bar, matching the height of
///   `IndexingBannerView`. Wraps itself in a `VStack + Divider + .bar` background.
/// - **macOS** (`.sheet`): full-size centred card for use inside `CorpusVolumeDetailView`.
///
/// Auto-dismisses after 6 seconds via a `.task` modifier. On iPhone and iPad the seconds count only
/// while the card can be seen (`isCovered`, row L172), and a count that is cut short takes nothing
/// down: the keyboard or a newer banner can take the card's place, and the card comes back after it.
///
/// ## Navigation
/// Its button calls `onSearch` with the subject's volumes: the one volume, or all of the
/// queue's. The caller is responsible for setting `AppState.pendingSearch`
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
///   1.6 — 2026-12-23 (row L172, the owner's answer 857): `Subject`. A queue's card gives the queue's documents and
///          searches the queue's volumes, where it gave the last volume's counts and searched that volume alone. It waits
///          while another screen is over it (`isCovered`): the first queue of several volumes after a launch opens the
///          Research Guide, and the card's seconds ran out behind it
struct IndexingSummaryCard: View {

    /// What the card is about: its headline, its counts and what its button searches all come from here.
    enum Subject {
        /// One volume just indexed, with its title from `ManifestStore`, or `nil` to give its id.
        case volume(VolumeMetadataDiscovered, title: String?)
        /// A queue of several volumes that has ended. After a subseries download the honest headline is
        /// "27 volumes ready to search", not the name of whichever volume happened to finish last.
        case queue(FinishedIndexingQueue)

        /// The volumes the card's button searches.
        var volumeIds: [String] {
            switch self {
            case .volume(let metadata, _): [metadata.volumeId]
            case .queue(let queue): queue.volumeIds
            }
        }
    }

    /// What the card is about.
    let subject: Subject
    #if os(iOS)
    /// Whether the reader can't see the card just now, so that its seconds wait: another screen is over its window, the
    /// Research Guide or any other, or the app is in the background. It's asked twice a second while the card is up, and
    /// not handed over as a value, which the card's task would never see change once it has begun.
    var isCovered: @MainActor () -> Bool = { false }
    /// How long the card stays in sight.
    var stays: Duration = .seconds(6)
    #endif
    /// Called when the user taps the card's button, with the volumes to search. The caller sets
    /// `pendingSearch` and switches to Search, then calls `onDismiss` to clear the card.
    let onSearch: ([String]) -> Void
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
    static func bannerHeadline(for subject: Subject) -> String {
        switch subject {
        case .queue(let queue):
            queueHeadline(queue.volumeIds.count)
        case .volume(let metadata, let title):
            String(localized: "indexing.summary.banner.title",
                   defaultValue: "Indexed \(title ?? metadata.volumeId)")
        }
    }

    /// "27 volumes ready to search" — the thing the user was actually waiting to learn.
    private static func queueHeadline(_ count: Int) -> String {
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

                    Text(Self.bannerHeadline(for: subject))
                    .font(FRUSTheme.captionFont)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)

                    Spacer()

                    Button {
                        onSearch(subject.volumeIds)
                        onDismiss()
                    } label: {
                        Text(String(localized: "indexing.summary.search", defaultValue: "Search →"))
                            .font(FRUSTheme.captionFont.weight(.medium))
                    }
                    .buttonStyle(.borderless)
                }

                if let summary = Self.countLine(for: subject) {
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
            // Half a second at a time, and only the time in sight counts.
            var left = stays
            while left > .zero {
                let step = min(left, .milliseconds(500))
                try? await Task.sleep(for: step)
                guard !Task.isCancelled else { return }
                if !isCovered() { left -= step }
            }
            onDismiss()
        }
    }
    #endif

    // MARK: - macOS Sheet Layout

    #if os(macOS)
    /// The sheet's headline: the volume's title, under a mark that says it's done.
    private var sheetHeadline: String {
        switch subject {
        case .queue(let queue): Self.queueHeadline(queue.volumeIds.count)
        case .volume(let metadata, let title): title ?? metadata.volumeId
        }
    }

    private var sheetBody: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: FRUSTheme.cappedGlyphSize(successGlyphSize, base: 48)))
                .foregroundStyle(.green)

            VStack(spacing: 6) {
                Text(sheetHeadline)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)

                if let summary = Self.countLine(for: subject) {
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
                onSearch(subject.volumeIds)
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

    /// The counts under the headline: a volume's documents, persons and links, or a queue's documents.
    ///
    /// - Parameters:
    ///   - subject: What the card is about.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The line, or `nil` where there is nothing to count.
    static func countLine(for subject: Subject, locale: Locale = .autoupdatingCurrent) -> String? {
        let metadata: VolumeMetadataDiscovered
        switch subject {
        case .queue(let queue):
            return queue.documentCount > 0 ? CountCopy.documents(queue.documentCount, locale: locale) : nil
        case .volume(let volume, _):
            metadata = volume
        }
        var segments: [String] = []
        if metadata.totalDocuments > 0 {
            segments.append(CountCopy.phrase(metadata.totalDocuments,
                                             one: String(localized: "indexing.summary.docs.one",
                                                         defaultValue: "%@ document"),
                                             many: String(localized: "indexing.summary.docs.many",
                                                          defaultValue: "%@ documents"),
                                             locale: locale))
        }
        if metadata.uniquePersonCount > 0 {
            segments.append(CountCopy.phrase(metadata.uniquePersonCount,
                                             one: String(localized: "indexing.summary.persons.one",
                                                         defaultValue: "%@ person"),
                                             many: String(localized: "indexing.summary.persons.many",
                                                          defaultValue: "%@ persons"),
                                             locale: locale))
        }
        if metadata.crossReferenceCount > 0 {
            segments.append(CountCopy.phrase(metadata.crossReferenceCount,
                                             one: String(localized: "indexing.summary.links.one",
                                                         defaultValue: "%@ link"),
                                             many: String(localized: "indexing.summary.links.many",
                                                          defaultValue: "%@ links"),
                                             locale: locale))
        }
        return segments.isEmpty ? nil : segments.joined(separator: " · ")
    }

    /// The first and last months of a volume's documents; a queue's card has none.
    private var formattedDateRange: String? {
        guard case .volume(let metadata, _) = subject, let minISO = metadata.dateRangeMin,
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

// MARK: - The Mac's status bar

extension StatusBarCopy {

    /// The Mac status bar's line once indexing stops: a volume's title and counts, or a queue's volumes and documents
    /// (row L172).
    ///
    /// The bar is Mac-only (`SupportingViews.swift`); its words are here so that the iPhone's test host can ask for them.
    ///
    /// - Parameters:
    ///   - finished: What was indexed.
    ///   - locale: The locale that groups the counts; the user's own unless a test passes one.
    /// - Returns: The line, its parts joined by middle dots.
    static func indexedSummary(of finished: IndexingSummaryCard.Subject,
                               locale: Locale = .autoupdatingCurrent) -> String {
        switch finished {
        case .queue(let queue):
            indexedSummary(title: CountCopy.volumes(queue.volumeIds.count, locale: locale),
                           documents: queue.documentCount, persons: 0, links: 0, locale: locale)
        case .volume(let metadata, let title):
            indexedSummary(title: title ?? metadata.volumeId, documents: metadata.totalDocuments,
                           persons: metadata.uniquePersonCount, links: metadata.crossReferenceCount, locale: locale)
        }
    }
}
