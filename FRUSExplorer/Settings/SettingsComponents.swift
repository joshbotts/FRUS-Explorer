// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import SwiftData

// MARK: - StorageUsageBreakdown

/// The proportional split of managed storage, ready to draw (S-2).
///
/// Pure value type with no SwiftUI in it, so the arithmetic that decides how a usage bar looks —
/// including the awkward cases — is unit-testable. `SettingsUsageBar` renders it.
///
/// Version history:
///   1.0 — S-2a: initial implementation
///   1.1 — #1516: a Figures segment, the volumes' figure images, beside the XML
///   1.2 — L174 (the owner's answers 801 and 804): a Search Model segment, which the index's held; *Volumes* and *Match
///          Files*, where the key read *XML* and *Vectors*
struct StorageUsageBreakdown: Equatable, Sendable {

    /// One labelled slice of the bar.
    struct Segment: Equatable, Sendable, Identifiable {
        /// Stable identity for `ForEach`; also the legend key.
        let id: String
        /// The legend label, already localized.
        let label: String
        /// Bytes this segment accounts for.
        let bytes: Int
        /// Fraction of the total, `0...1`. Zero when the total is zero.
        let share: Double
    }

    /// The segments, in draw order, **excluding** any that measure zero bytes.
    ///
    /// A zero-byte segment is dropped rather than drawn at zero width: a summaries figure of 0 is
    /// the normal state before any summary is generated, and a hairline artifact there reads as a
    /// rendering bug. Dropping it also keeps the legend honest — a legend entry for something
    /// occupying none of the bar is noise.
    let segments: [Segment]

    /// Total bytes across every segment, zero included.
    let totalBytes: Int

    /// Whether there is anything to draw. False on a fresh install, where the bar should be
    /// replaced by an empty state rather than rendered as an empty track.
    var isEmpty: Bool { totalBytes <= 0 }

    /// Builds the breakdown from the figures `StorageReport` measures.
    ///
    /// - Parameters:
    ///   - volumeBytes: Downloaded volume XML.
    ///   - indexBytes: The FTS5 search index.
    ///   - summaryBytes: Stored AI summaries.
    ///   - vectorBytes: Semantic-vector files.
    ///   - figureBytes: The volumes' figure images (#1516), drawn after the XML they belong to.
    ///   - modelBytes: The search model (L174).
    /// - Returns: The breakdown, with zero-byte segments omitted and shares summing to 1 (or all
    ///   zero when nothing is stored).
    static func make(volumeBytes: Int, indexBytes: Int, summaryBytes: Int,
                     vectorBytes: Int = 0, figureBytes: Int = 0, modelBytes: Int = 0) -> StorageUsageBreakdown {
        // The vectors segment exists only since the walk stopped double-counting
        // (#926 item 2): #925 deliberately declined to add it while the index figure
        // silently contained the same bytes, because a segment then would have drawn
        // the same storage twice. Count once, draw once.
        let raw: [(id: String, label: String, bytes: Int)] = [
            ("xml", String(localized: "settings.storage.segment.xml", defaultValue: "Volumes"), max(0, volumeBytes)),
            ("figures", String(localized: "settings.storage.segment.figures", defaultValue: "Figures"), max(0, figureBytes)),
            ("index", String(localized: "settings.storage.segment.index", defaultValue: "Index"), max(0, indexBytes)),
            ("summaries", String(localized: "settings.storage.segment.summaries", defaultValue: "Summaries"), max(0, summaryBytes)),
            ("vectors", String(localized: "settings.storage.segment.vectors", defaultValue: "Match Files"), max(0, vectorBytes)),
            ("model", String(localized: "settings.storage.segment.model", defaultValue: "Search Model"), max(0, modelBytes)),
        ]
        let total = raw.reduce(0) { $0 + $1.bytes }
        let segments = raw.filter { $0.bytes > 0 }.map { entry in
            Segment(id: entry.id,
                    label: entry.label,
                    bytes: entry.bytes,
                    share: total > 0 ? Double(entry.bytes) / Double(total) : 0)
        }
        return StorageUsageBreakdown(segments: segments, totalBytes: total)
    }
}

// MARK: - LibraryStatusSummary

/// The hub hero's one-line state of the library (S-2).
///
/// Pure so the sentence can be tested; the hero card just renders `text`. The clauses are ordered
/// most-actionable-last, so the eye lands on the thing that needs doing.
///
/// It describes a MEASURED library. Before the first measurement lands, or after one fails, the
/// hero says so instead (`DownloadedVolumesListModel.heroContent(catalogCount:interruptedCount:)`,
/// #1476): built from no report, this would read "0 of 553 downloaded · nothing indexed yet".
///
/// Version history:
///   1.0 — S-2a: initial implementation
///   1.1 — S-2b: the attention clause agrees in number ("1 needs" / "2 need"), which the single
///          `%lld needs attention` form got wrong for every count but one
///   1.2 — #1476: ``removingCount`` and its clause — a volume being removed is counted in neither
///          the downloaded nor the not-yet-indexed figure
struct LibraryStatusSummary: Equatable, Sendable {

    /// Volumes downloaded to this device, not counting any being removed.
    let downloadedCount: Int
    /// Volumes the manifest knows about.
    let catalogCount: Int
    /// Downloaded volumes that carry a search index, not counting any being removed.
    let indexedCount: Int
    /// Volumes whose indexing was interrupted and needs re-running.
    let interruptedCount: Int
    /// Downloaded volumes whose removal is under way (#1476).
    var removingCount: Int = 0

    /// The rendered summary, e.g. `"12 of 540 downloaded · all indexed · nothing needs attention"`.
    ///
    /// Reads its facts in a fixed order — how much of the corpus is here, whether it is
    /// searchable, what is being removed, and whether anything is broken — so the line's shape is
    /// stable enough to scan even as the numbers change.
    var text: String {
        var clauses: [String] = [
            String(format: String(localized: "settings.hub.summary.downloaded %lld %lld",
                                  defaultValue: "%lld of %lld downloaded"),
                   Int64(downloadedCount), Int64(catalogCount))
        ]

        if downloadedCount == 0 {
            // Nothing downloaded: an index clause would be vacuous ("0 of 0 indexed").
            clauses.append(String(localized: "settings.hub.summary.nothingYet",
                                  defaultValue: "nothing indexed yet"))
        } else if indexedCount >= downloadedCount {
            clauses.append(String(localized: "settings.hub.summary.allIndexed",
                                  defaultValue: "all indexed"))
        } else {
            clauses.append(String(format: String(localized: "settings.hub.summary.someIndexed %lld",
                                                 defaultValue: "%lld not yet indexed"),
                                  Int64(downloadedCount - indexedCount)))
        }

        // #1476: after the index clause and before the attention clause. Counted in neither figure
        // above: the volume's rows are being deleted, and its file is about to go.
        if removingCount == 1 {
            clauses.append(String(localized: "settings.hub.summary.removing.one",
                                  defaultValue: "1 being removed"))
        } else if removingCount > 1 {
            clauses.append(String(format: String(localized: "settings.hub.summary.removing %lld",
                                                 defaultValue: "%lld being removed"),
                                  Int64(removingCount)))
        }

        if interruptedCount == 1 {
            clauses.append(String(localized: "settings.hub.summary.needsAttention.one",
                                  defaultValue: "1 needs attention"))
        } else if interruptedCount > 1 {
            clauses.append(String(format: String(localized: "settings.hub.summary.needsAttention %lld",
                                                 defaultValue: "%lld need attention"),
                                  Int64(interruptedCount)))
        } else if downloadedCount > 0 {
            clauses.append(String(localized: "settings.hub.summary.allWell",
                                  defaultValue: "nothing needs attention"))
        }

        return clauses.joined(separator: " · ")
    }

    /// Whether the library is in a state the user should act on — drives the hero's tint.
    var needsAttention: Bool { interruptedCount > 0 }
}

// MARK: - SettingsUsageBar

/// A proportional, segmented storage bar (S-2).
///
/// The app had no stacked bar of any kind before this; the nearest thing was the single-value
/// `influenceBar` in Cross-Reference Analytics. Draws nothing when the breakdown is empty, so a
/// fresh install shows no empty track.
///
/// Accessibility: the bar itself is one element speaking the whole breakdown, because a VoiceOver
/// user gains nothing from three separately-focusable coloured rectangles.
///
/// Version history:
///   1.0 — S-2a: initial implementation
struct SettingsUsageBar: View {

    /// What to draw.
    let breakdown: StorageUsageBreakdown
    /// Bar thickness.
    var height: CGFloat = 8

    /// Segment tints, keyed by `Segment.id`. Semantic colors so light/dark is the OS's problem.
    private func color(for id: String) -> Color {
        switch id {
        case "xml":       return .accentColor
        case "figures":   return .orange
        case "index":     return .teal
        case "summaries": return .purple
        case "model":     return .pink
        default:          return .secondary
        }
    }

    var body: some View {
        if !breakdown.isEmpty {
            GeometryReader { geo in
                HStack(spacing: 0) {
                    ForEach(breakdown.segments) { segment in
                        Rectangle()
                            .fill(color(for: segment.id))
                            .frame(width: max(0, geo.size.width * segment.share))
                    }
                }
            }
            .frame(height: height)
            .clipShape(Capsule())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(accessibilityDescription))
        }
    }

    /// The spoken breakdown — label and size per segment.
    private var accessibilityDescription: String {
        breakdown.segments
            .map { "\($0.label) \(ByteCountFormatter.string(fromByteCount: Int64($0.bytes), countStyle: .file))" }
            .joined(separator: ", ")
    }
}

// MARK: - SettingsUsageLegend

/// The swatch-and-size legend that sits under a `SettingsUsageBar` (S-2).
///
/// Version history:
///   1.0 — S-2a: initial implementation
struct SettingsUsageLegend: View {

    /// What to describe.
    let breakdown: StorageUsageBreakdown

    var body: some View {
        // ViewThatFits, not a size-class check: this legend appears inside an iPad sheet as well
        // as a phone, and a sheet reports compact width at ~540 pt.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) { entries }
            VStack(alignment: .leading, spacing: 4) { entries }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .accessibilityHidden(true)   // the bar already speaks this
    }

    @ViewBuilder
    private var entries: some View {
        ForEach(breakdown.segments) { segment in
            HStack(spacing: 4) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(SettingsUsageBar(breakdown: breakdown).legendColor(for: segment.id))
                    .frame(width: 8, height: 8)
                Text("\(segment.label) \(ByteCountFormatter.string(fromByteCount: Int64(segment.bytes), countStyle: .file))")
            }
        }
    }
}

extension SettingsUsageBar {
    /// The segment tint, exposed so the legend draws matching swatches.
    func legendColor(for id: String) -> Color { color(for: id) }
}

// MARK: - SettingsHeroCard

/// The status-first card that heads a settings destination (S-2).
///
/// The North Star's cross-cutting rule is *status first, then the primary action* — the reader
/// should learn where they stand before being offered a button. This renders a title, an optional
/// visual (the usage bar), the status line, and one trailing action.
///
/// Version history:
///   1.0 — S-2a: initial implementation
struct SettingsHeroCard<Visual: View, Action: View>: View {

    /// Small uppercase label above the headline figure.
    let title: String
    /// The headline value — a formatted size, a count.
    let value: String
    /// What VoiceOver reads for ``value`` instead of the value itself, or `nil` to read the value.
    /// For a placeholder such as Volumes & Storage's "—", which means a sentence (#1476).
    var valueAccessibilityLabel: String? = nil
    /// The state-of-play sentence beneath the visual.
    let status: String
    /// Whether `status` describes something the user should act on.
    var needsAttention: Bool = false
    /// Optional visual between the headline and the status line (the usage bar and its legend).
    @ViewBuilder var visual: () -> Visual
    /// The card's single primary action.
    @ViewBuilder var action: () -> Action

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(value)
                    .font(.title3.weight(.semibold))
                    .monospacedDigit()
                    .accessibilityLabel(Text(valueAccessibilityLabel ?? value))
            }
            visual()
            HStack(alignment: .center, spacing: 12) {
                Label {
                    Text(status)
                        .font(.caption)
                        .foregroundStyle(needsAttention ? .primary : .secondary)
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    if needsAttention {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(FRUSTheme.warningText)
                    }
                }
                .labelStyle(.titleAndIcon)
                Spacer(minLength: 8)
                action()
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(FRUSTheme.settingsCardFill,
                    in: RoundedRectangle(cornerRadius: FRUSTheme.settingsCardCornerRadius))
        .accessibilityElement(children: .contain)
    }
}

extension SettingsHeroCard where Visual == EmptyView {
    /// A hero with no visual — a title, a value, a status line, and an action.
    init(title: String,
         value: String,
         status: String,
         needsAttention: Bool = false,
         @ViewBuilder action: @escaping () -> Action) {
        self.init(title: title, value: value, status: status, needsAttention: needsAttention,
                  visual: { EmptyView() }, action: action)
    }
}

// MARK: - MeasuresAgainAfterDownloads

/// Has Volumes & Storage measure the library again after a download (L173, the owner's answer 761).
///
/// The page measured as it opened and after its own removals, imports and indexing, and at no other time. A volume that
/// arrived while it was open was in neither its count nor its list until the page was opened again: "5 of 553
/// downloaded", 35 seconds after the sixth had arrived. Both hubs carry this, and so does the list of every volume that
/// iPhone and iPad push over theirs, because a page behind another one hears nothing until the reader comes back to it.
///
/// ## When it measures
/// A measurement reads the size of every file in the library, so there are two for a queue of downloads, however many
/// volumes it holds:
/// - **when the queue empties.** Each volume's file is in place before the volume leaves the queue. A queue the reader
///   cancelled and one whose last download failed are measured too, since what had landed by then is here.
/// - **when the indexing they started has ended** (`AppState.indexingBatch`), which settles the index's size. Until
///   then each row and the hero's "not yet indexed" follow their own volume's pass, with no measurement
///   (`DownloadedVolumesListModel.noteIndexed(_:)`).
///
/// A volume's match file lands after both. The Match Files section counts those itself, and tells the hero.
///
/// Version history:
///   1.0 — L173: initial implementation
struct MeasuresAgainAfterDownloads: ViewModifier {

    /// The page's own measurement: its `loadReport()`.
    let measure: @MainActor () async -> Void

    @Environment(AppState.self) private var appState

    func body(content: Content) -> some View {
        content
            .onChange(of: appState.downloadQueue.isEmpty) { _, isEmpty in
                if isEmpty { Task { await measure() } }
            }
            .onChange(of: appState.indexingBatch == nil) { _, hasEnded in
                if hasEnded { Task { await measure() } }
            }
    }
}

// MARK: - OneMeasurementAtATime

/// Runs a page's measurement once at a time, however many things ask for it (L173).
///
/// A run of downloads can bring ten match files a second, and each measurement reads the size of every one on the device.
/// So one that is asked for while another is running doesn't run for itself: the one that is running finishes, and one
/// more counts everything that has come since. A file that lands waits a second for the next, since a measurement can be
/// quicker than a download, and one for each file is what this is to prevent. The reader's own press ends that wait.
///
/// Version history:
///   1.0 — L173: initial implementation
@MainActor
final class OneMeasurementAtATime {

    /// How long a measurement waits for what else is on its way.
    private let pause: Duration
    /// Whether a measurement is running, or is waiting to.
    private var isUnderWay = false
    /// Whether something has asked since the last one began.
    private var isWanted = false
    /// Whether the reader is one of those that asked.
    private var isWantedAtOnce = false
    /// The wait before the next one, while it lasts: a task of its own, so that a page's task that SwiftUI cancels, as
    /// it does at the reader's press, doesn't end it.
    private var wait: Task<Void, Never>?

    /// - Parameter pause: The wait before a measurement that isn't wanted at once: a second, and another in a test.
    init(pause: Duration = .seconds(1)) { self.pause = pause }

    /// Runs `measure`, or leaves it to the one under way, which then runs it once more.
    ///
    /// - Parameters:
    ///   - atOnce: Whether to measure without waiting, as a page does when it opens or its reader presses a button.
    ///   - measure: The page's measurement, the same one each time.
    func ask(atOnce: Bool, _ measure: @MainActor () async -> Void) async {
        isWanted = true
        if atOnce {
            isWantedAtOnce = true
            wait?.cancel()
        }
        guard !isUnderWay else { return }
        isUnderWay = true
        defer { isUnderWay = false }
        while isWanted {
            if !isWantedAtOnce {
                let wait = Task { [pause] in _ = try? await Task.sleep(for: pause) }
                self.wait = wait
                await wait.value
                self.wait = nil
            }
            isWanted = false
            isWantedAtOnce = false
            await measure()
        }
    }
}

// MARK: - SettingsStatusRow

/// A row that states a condition and offers its remedy (S-2).
///
/// Replaces roughly ten hand-rolled "green check + label" constructions that had drifted to four
/// different fonts across the two settings surfaces.
///
/// The control stands at the row's end, and under the words at the accessibility text sizes, as ``SettingsNavRow``'s value
/// does. At the end there, it left an iPhone's words so narrow that they broke inside, and it broke the same way (L186).
///
/// Version history:
///   1.0 — S-2a: initial implementation
///   1.1 — 2026-12-28 (row L186): the control goes under the words at the accessibility text sizes
struct SettingsStatusRow<Action: View>: View {

    /// What the row is about.
    let label: String
    /// The current state, in a sentence.
    let detail: String
    /// How the state reads.
    var state: State = .ok
    /// Optional control.
    @ViewBuilder var action: () -> Action

    /// The reader's text size, which says where the control stands.
    @Environment(\.dynamicTypeSize) private var textSize

    /// The three states a settings condition can be in.
    enum State {
        /// Nothing to do.
        case ok
        /// Worth the user's attention, but not broken.
        case warning
        /// Broken; needs action.
        case error

        /// SF Symbol for the state.
        var systemImage: String {
            switch self {
            case .ok:      return "checkmark.circle.fill"
            case .warning: return "exclamationmark.triangle.fill"
            case .error:   return "xmark.octagon.fill"
            }
        }

        /// Tint for the state.
        var tint: Color {
            switch self {
            case .ok:      return .green
            case .warning: return FRUSTheme.warningText
            case .error:   return .red
            }
        }
    }

    var body: some View {
        let isUnderWords = textSize.isAccessibilitySize
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: state.systemImage)
                .foregroundStyle(state.tint)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if isUnderWords { action().padding(.top, 8) }
            }
            Spacer(minLength: 8)
            if !isUnderWords { action() }
        }
        .accessibilityElement(children: .combine)
    }
}

extension SettingsStatusRow where Action == EmptyView {
    /// A status row with no trailing control.
    init(label: String, detail: String, state: State = .ok) {
        self.init(label: label, detail: detail, state: state, action: { EmptyView() })
    }
}

extension SearchIndexToRebuild {

    /// The line under Rebuild From Scratch where asking left nothing to rebuild, in both storage hubs (L173).
    @MainActor @ViewBuilder
    var statusRow: some View {
        switch self {
        case .notMade:
            SettingsStatusRow(
                label: String(localized: "settings.hub.rebuild.notMade",
                              defaultValue: "The app couldn’t build a new search index"),
                detail: String(localized: "settings.hub.rebuild.notMade.detail",
                               defaultValue: "Nothing was deleted. Make sure this device has free space, then choose Rebuild From Scratch again."),
                state: .error)
        case .kept:
            SettingsStatusRow(
                label: String(localized: "settings.hub.rebuild.kept",
                              defaultValue: "The search index opened this time, so the app kept it"),
                detail: String(localized: "settings.hub.rebuild.kept.detail",
                               defaultValue: "Nothing was deleted or rebuilt."))
        case .ready, .starting:
            EmptyView()
        }
    }
}

// MARK: - SettingsNewItemRow

/// The "New …" row that ends every settings list (S-3b).
///
/// The North Star's list grammar puts creation at the *end of the list it creates into*, not in a
/// toolbar. A "+" in the navigation bar is invisible to anyone who has never gone looking for it,
/// and on macOS it had drifted into a bordered button in a pane header — a different control, in a
/// different place, doing the same job. One row, both platforms, always last.
///
/// Version history:
///   1.0 — S-3b: initial implementation
struct SettingsNewItemRow: View {

    /// The row's title, e.g. "New Project…".
    let label: String
    /// SF Symbol; defaults to a plus.
    var systemImage: String = "plus.circle"
    /// What creating does.
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(label, systemImage: systemImage)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(Color.accentColor)
    }
}

// MARK: - SettingsNavRow

/// Label · optional detail line · optional trailing value (S-2).
///
/// The settled list grammar: a row states what it is, what it will do, and its current value. Used
/// as a `NavigationLink` label on iOS and as a plain row on macOS.
///
/// The value stands at the title's side, and under it at the accessibility text sizes, as in the system's own rows: at its
/// side there, it left the title half an iPhone's row or less, and the words broke (L174, the owner's answer 854).
///
/// Version history:
///   1.0 — S-2a: initial implementation
///   1.1 — L174: the value goes under the title at the accessibility text sizes
///   1.2 — 2027-01-02 (row L217): another gray can be given (`gray`), for *All Notes* in the Mac's Research window
struct SettingsNavRow: View {

    /// Row title.
    let label: String
    /// Optional SF Symbol.
    var systemImage: String? = nil
    /// Optional consequence/explanation line. The North Star rule is that a detail line is
    /// content, never a tooltip.
    var detail: String? = nil
    /// Optional trailing value.
    var value: String? = nil
    /// The gray of the symbol, the detail line and the value. In a list that draws a row on its blue it's one that gives way there
    /// (``ResearchRowColor``).
    var gray = AnyShapeStyle(CaptionStyle.secondary)

    /// The reader's text size, which says where the value stands.
    @Environment(\.dynamicTypeSize) private var textSize

    /// What VoiceOver reads of the row: the title, the detail line and the value, in that order at every text size.
    var spoken: String { [label, detail, value].compactMap { $0 }.joined(separator: ", ") }

    var body: some View {
        if textSize.isAccessibilitySize, value != nil {
            columns(valueIsUnderTitle: true)
                .accessibilityElement(children: .combine)
                .accessibilityLabel(spoken)
        } else {
            columns(valueIsUnderTitle: false)
                .accessibilityElement(children: .combine)
        }
    }

    /// The row, with its value under the title or at its side.
    private func columns(valueIsUnderTitle: Bool) -> some View {
        HStack(alignment: .top, spacing: 10) {
            if let systemImage {
                Image(systemName: systemImage)
                    .foregroundStyle(gray)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                if let value, valueIsUnderTitle { valueText(value) }
                if let detail {
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(gray)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            if let value, !valueIsUnderTitle {
                Spacer(minLength: 8)
                valueText(value)
            }
        }
    }

    /// The value, in the gray and the even digits it has in either place.
    private func valueText(_ value: String) -> some View {
        Text(value)
            .foregroundStyle(gray)
            .monospacedDigit()
    }
}

// MARK: - IndexCompaction

/// Whether to offer compacting the search index, and what to say about it.
///
/// SQLite does not return deleted pages to the filesystem — they go on a freelist and wait to be
/// reused — so the index file can be substantially larger than the data in it. Reindexing is the
/// main producer: it deletes and reinserts every row for a volume, and nothing on that path
/// compacts afterwards. Measured on the author's 552-volume store: **6.29 GiB on disk, 2.75 GiB
/// live, 3.53 GiB reclaimable.**
///
/// The decision lives here, in one shared place, rather than in either platform's storage hub.
/// This app has a documented history of a control shipping to one platform and not the other
/// (#617 hid a collection toggle from every Mac user), and a hub-local `if` would be exactly that
/// shape again.
///
/// Pure value logic with no SwiftUI, so every branch — including the two that decline — is
/// unit-testable without a store, a device, or a gigabyte of disk.
///
/// Version history:
///   1.0 — build 37: initial implementation
enum IndexCompaction {

    /// Below this, compacting is not worth a progress sheet and an exclusive write lock.
    ///
    /// A freelist of a few megabytes is ordinary SQLite behaviour, not a problem to solve, and an
    /// offer that appears permanently teaches the reader to ignore it.
    static let minimumWorthwhileBytes = 200 * 1024 * 1024

    /// Headroom above the live size before compaction is offered.
    ///
    /// `VACUUM` writes a fully-packed copy of the database **before** replacing the original, so
    /// it transiently needs free space of roughly the live size. The margin covers the WAL and the
    /// fact that free space measured a moment ago is not free space now.
    static let freeSpaceSafetyMargin = 1.15

    /// What the storage hub should do about compaction right now.
    enum Availability: Equatable {

        /// Nothing worth reclaiming — do not show the control at all.
        case notWorthwhile

        /// Worth reclaiming, but there is not enough room to do it safely.
        ///
        /// Shown rather than hidden: a reader whose index is half wasted space should learn that,
        /// and learn what would let them fix it, instead of being shown nothing.
        case insufficientSpace(reclaimable: Int, required: Int, available: Int)

        /// Offer it.
        case available(reclaimable: Int, fraction: Double)
    }

    /// Decides whether to offer compaction.
    ///
    /// - Parameters:
    ///   - statistics: From `IndexingPipeline.indexPageStatistics()`. `nil` (the pragmas could not
    ///     be read) declines rather than guessing — an offer that fails is worse than no offer.
    ///   - availableBytes: Free space on the volume holding the index; `nil` also declines.
    static func availability(statistics: IndexPageStatistics?, availableBytes: Int?) -> Availability {
        guard let statistics, statistics.reclaimableBytes >= minimumWorthwhileBytes else {
            return .notWorthwhile
        }
        let required = Int(Double(statistics.liveBytes) * freeSpaceSafetyMargin)
        guard let availableBytes, availableBytes >= required else {
            return .insufficientSpace(reclaimable: statistics.reclaimableBytes,
                                      required: required,
                                      available: availableBytes ?? 0)
        }
        return .available(reclaimable: statistics.reclaimableBytes,
                          fraction: statistics.reclaimableFraction)
    }

    /// The line under the index size, or `nil` when there is nothing to say.
    ///
    /// Deliberately states the reclaimable figure even when the space to act on it is missing —
    /// that is the case where the number explains the most.
    static func subtitle(for availability: Availability) -> String? {
        switch availability {
        case .notWorthwhile:
            return nil
        case .insufficientSpace(let reclaimable, let required, _):
            return String(format: String(localized: "settings.storage.compact.blocked %@ %@",
                                         defaultValue: "%@ could be reclaimed, but compacting needs about %@ of free space first."),
                          formatted(reclaimable), formatted(required))
        case .available(let reclaimable, let fraction):
            return String(format: String(localized: "settings.storage.compact.available %@ %lld",
                                         defaultValue: "%@ of this is free space left by reindexing — %lld%% of the file."),
                          formatted(reclaimable), Int64((fraction * 100).rounded()))
        }
    }

    /// The row under the button once a compaction has failed (row L198, the owner's answer 977). SQLite writes the smaller copy
    /// apart and only then replaces the index, so a failure loses nothing.
    ///
    /// Until then an iPhone and an iPad said "Could not measure storage" over the system's sentence, and the Mac kept the error
    /// and drew nothing.
    @MainActor static var failedRow: SettingsStatusRow<EmptyView> {
        SettingsStatusRow(
            label: String(localized: "settings.storage.compact.failed", defaultValue: "Couldn’t compact the database"),
            detail: String(localized: "settings.storage.compact.failed.detail",
                           defaultValue: "Nothing was lost, and searches work as before. Make sure this device has free space, then try again."),
            state: .error)
    }

    /// Byte formatting matching the rest of the storage hub.
    private static func formatted(_ bytes: Int) -> String {
        ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)
    }
}

// MARK: - List order controls

/// The localized titles for the commands that move a row in a list the reader orders themselves.
///
/// These keys are the list order's own (`settings.listOrder.*`), not the collection editor's, so the
/// two cannot collide.
@MainActor
enum ListOrderMoveTitle {
    /// "Move to Top".
    static var toTop: String {
        String(localized: "settings.listOrder.moveToTop", defaultValue: "Move to Top")
    }
    /// "Move Up".
    static var up: String {
        String(localized: "settings.listOrder.moveUp", defaultValue: "Move Up")
    }
    /// "Move Down".
    static var down: String {
        String(localized: "settings.listOrder.moveDown", defaultValue: "Move Down")
    }
}

/// Context-menu items for moving one row of a list the reader orders themselves (#1275).
///
/// The macOS Settings rows splice these into the context menu they already carry, because a second
/// `.contextMenu` would replace the first. A `nil` command omits its item.
///
/// - Parameters:
///   - onMoveToTop: Moves the row to the head of the list.
///   - onMoveUp: Moves the row one place up.
///   - onMoveDown: Moves the row one place down.
@MainActor @ViewBuilder
func listOrderMoveMenuItems(onMoveToTop: (@MainActor () -> Void)?,
                            onMoveUp: (@MainActor () -> Void)?,
                            onMoveDown: (@MainActor () -> Void)?) -> some View {
    if let onMoveToTop {
        Button(action: onMoveToTop) {
            Label(ListOrderMoveTitle.toTop, systemImage: "arrow.up.to.line")
        }
    }
    if let onMoveUp {
        Button(action: onMoveUp) {
            Label(ListOrderMoveTitle.up, systemImage: "arrow.up")
        }
    }
    if let onMoveDown {
        Button(action: onMoveDown) {
            Label(ListOrderMoveTitle.down, systemImage: "arrow.down")
        }
    }
}

/// Named accessibility actions, and optionally a context menu, for moving one row of a list the
/// reader orders themselves (#1275).
///
/// Drag handles and `onMove` are invisible to VoiceOver. That is the UI audit's A4 finding, which
/// `EntryMoveControls` answers for collections. So a drag alone would leave the order out of a
/// VoiceOver reader's reach. iOS rows carry only swipe actions, so they take the context menu here;
/// macOS rows already have one and splice `listOrderMoveMenuItems` into it instead.
///
/// Version history:
///   1.0 — initial implementation
private struct ListOrderMoveControls: ViewModifier {
    /// Moves the row to the head of the list; `nil` when it is already there.
    let onMoveToTop: (@MainActor () -> Void)?
    /// Moves the row one place up; `nil` when it is first.
    let onMoveUp: (@MainActor () -> Void)?
    /// Moves the row one place down; `nil` when it is last.
    let onMoveDown: (@MainActor () -> Void)?
    /// Whether to attach a context menu with the same commands.
    let includesContextMenu: Bool

    func body(content: Content) -> some View {
        withMenu(content)
            .accessibilityActions {
                if let onMoveToTop {
                    Button(ListOrderMoveTitle.toTop, action: onMoveToTop)
                }
                if let onMoveUp {
                    Button(ListOrderMoveTitle.up, action: onMoveUp)
                }
                if let onMoveDown {
                    Button(ListOrderMoveTitle.down, action: onMoveDown)
                }
            }
    }

    /// Attaches the context menu when requested.
    @ViewBuilder
    private func withMenu(_ content: Content) -> some View {
        if includesContextMenu {
            content.contextMenu {
                listOrderMoveMenuItems(onMoveToTop: onMoveToTop, onMoveUp: onMoveUp,
                                       onMoveDown: onMoveDown)
            }
        } else {
            content
        }
    }
}

extension View {
    /// Move to Top, Move Up and Move Down for one row of a list the reader orders themselves, as
    /// named accessibility actions and optionally a context menu. See `ListOrderMoveControls`.
    ///
    /// - Parameters:
    ///   - id: The row's id.
    ///   - displayed: Every row's id, in the order shown.
    ///   - list: Which stored order the commands write.
    ///   - context: The SwiftData context holding the preferences record.
    ///   - includesContextMenu: Pass `false` when the row already has a context menu and splices
    ///     `listOrderMoveMenuItems` into it.
    @MainActor
    func listOrderMoveControls(for id: UUID, displayed: [UUID], list: ListOrderPreferences.List,
                               in context: ModelContext, includesContextMenu: Bool) -> some View {
        modifier(ListOrderMoveControls(
            onMoveToTop: ListOrderPreferences.moveCommand(for: id, .toTop, displayed: displayed,
                                                          list: list, in: context),
            onMoveUp: ListOrderPreferences.moveCommand(for: id, .up, displayed: displayed,
                                                       list: list, in: context),
            onMoveDown: ListOrderPreferences.moveCommand(for: id, .down, displayed: displayed,
                                                         list: list, in: context),
            includesContextMenu: includesContextMenu))
    }
}

#if os(iOS)
/// The "Reorder" / "Done" toolbar control for a settings list the reader orders themselves (#1275).
///
/// It is a control of its own rather than `EditButton` for two reasons. The edit mode it drives is the
/// view's own state, bound on its `Form` and not on a `Section`: bound on the section holding the rows,
/// it flipped this button while SwiftUI never entered editing, and no drag handle appeared (measured on
/// iPad mini). And "Edit" promises deletion, which these lists do not offer in edit mode. While it is
/// on, the form's navigation rows are dimmed until Done.
///
/// Version history:
///   1.0 — initial implementation
struct SettingsReorderButton: View {
    /// The edit mode of the list holding the orderable rows — bound on the Form, never a Section.
    @Binding var editMode: EditMode

    var body: some View {
        Button {
            withAnimation { editMode = editMode.isEditing ? .inactive : .active }
        } label: {
            Text(editMode.isEditing
                 ? String(localized: "settings.listOrder.done", defaultValue: "Done")
                 : String(localized: "settings.listOrder.reorder", defaultValue: "Reorder"))
        }
    }
}
#endif

// MARK: - Touches in a list's row (L174)

extension View {

    /// The buttons in here answer for themselves alone, where they stand in a list's or a form's row on an iPhone or an iPad.
    ///
    /// There a button with no style of its own answers for its whole row, and one touch presses every such button in it. In
    /// Connections a touch on **Cancel** saved the NARA key that was typed, in place of the one that was there, and in Volumes &
    /// Storage a touch on any word of the storage card ran **Compact Database** (L174, the owner's answer 855). With a style they
    /// look as they did, since `AnswersAloneButtonStyle` keeps a long label's lines at the left. A Mac's buttons answer for
    /// themselves already, and keep their look.
    func buttonsAnswerAlone() -> some View {
        #if os(iOS)
        buttonStyle(AnswersAloneButtonStyle())
        #else
        self
        #endif
    }

    /// These words take the touches that land on them and do nothing with them, where they stand right above or under a button
    /// in such a row: iOS gives a button the touches that land within about 12 points of it, whatever its style (L173).
    func takesItsOwnTouches() -> some View {
        #if os(iOS)
        contentShape(Rectangle())
            .gesture(TapGesture())
            .accessibilityRespondsToUserInteraction(false)
        #else
        self
        #endif
    }
}

#if os(iOS)
/// iOS's borderless button, whose label starts each of its lines at the left, as it does in a row with no style.
///
/// `.borderless` alone centers them. It sets that inside the button, so an alignment set around the button does nothing, and the label
/// has to say it. A letter's films in Source Explorer have long titles, one of ten lines on an iPhone, and every line was centered
/// beside their icon (seen on iOS 27.0, row L175).
///
/// Version history:
///   1.0 — 2026-12-23 (row L175): initial implementation, for `buttonsAnswerAlone()`
struct AnswersAloneButtonStyle: PrimitiveButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button(role: configuration.role) {
            configuration.trigger()
        } label: {
            configuration.label.multilineTextAlignment(.leading)
        }
        .buttonStyle(.borderless)
    }
}
#endif

// MARK: - A menu that is a list's row (L192)

/// A menu that is a row of a list or a form. A tap anywhere in the row opens it, as a button's row answers anywhere (#2398).
///
/// On iPhone and iPad a `Menu` in a row answers on its label alone, which is as wide as its words. In a collection's *Actions*
/// a tap beside *Sort by Date* did nothing, and one beside *Export…* under it opened the export sheet. The label takes the
/// row's width here. What's left of the row, the margins that the list keeps round the label, is taken by a second menu of the
/// same items behind it. A menu's label takes no touch outside its own frame (L18), and the second one's frame is larger than the row,
/// whose cell lets no touch through beyond its own edges.
///
/// On the Mac a menu in a form is a button of its own, and stays one.
///
/// Version history:
///   1.0 — L192 (#2398): initial implementation, for a collection's *Sort by Date* and *Suggested for…*, and *Add Volumes
///          By…* in a volume scope's editor
struct MenuRow<Items: View, RowLabel: View>: View {
    /// The menu's items.
    @ViewBuilder let items: () -> Items
    /// The row's words, and its icon.
    @ViewBuilder let label: () -> RowLabel

    /// How far the second menu reaches past the label: more than a list keeps clear on any side.
    private static var reach: CGFloat { 40 }

    var body: some View {
        #if os(iOS)
        Menu(content: items) {
            label()
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
        }
        .background {
            Menu(content: items) {
                Color.clear
                    .contentShape(Rectangle())
            }
            .padding(-Self.reach)
            .accessibilityHidden(true)
        }
        #else
        Menu(content: items, label: label)
        #endif
    }
}
