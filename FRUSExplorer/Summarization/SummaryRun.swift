// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Observation
import SwiftUI

// MARK: - SummaryRun

/// One document's summary while it's being made: which part it's on, and the way to stop it (L197, #2422).
///
/// A document too long for one call is read in parts. Three took 23 seconds on a Mac, and the series' longest document has
/// more than 60. The reader saw a spinner for all of it, with no way to stop. The service reports each part already
/// (`SummarizationStep`), and nothing asked for it; and each button started the work in a task that nothing kept, so there
/// was nothing to stop.
///
/// ## It outlives the page that started it
/// A reader who turns the page while a long summary is being made gets the summary all the same, and it's saved. So a run
/// belongs to its document, in ``SummaryRuns``, and not to the page: a page opened again finds it, says which part it's on
/// and can stop it.
///
/// ## Stopping
/// ``stop()`` ends the run for the reader at once, and cancels the work. The model's own call ends within a hundredth of a
/// second (measured on the on-device model, macOS 27.3, 2026-12-29, 0.3 to 6.4 seconds into a part), and throws a
/// `CancellationError`. A call that didn't heed the cancel would change nothing: the service looks for it before each part
/// and before it saves. The summaries that were there stay as they were.
///
/// Version history:
///   1.0 — L197 (#2422): initial implementation
///   1.1 — L193: a run can be the draft of a collection's headnote (``SummaryRuns/startHeadnote(of:volumeId:documentId:documentText:prompt:provider:service:save:)``)
@MainActor
@Observable
final class SummaryRun: Identifiable {

    /// How a run ended.
    enum End: Equatable, Sendable {
        /// The summary is written and saved.
        case finished
        /// The reader stopped it, and nothing of it is kept.
        case stopped
        /// It failed, for the reason the words give, which are the app's own (`SummarizationError.sentence(for:)`, row L198).
        case failed(String)
    }

    /// What ``SummaryRuns`` keeps it under: its document, or a collection's entry for a headnote's draft (L193).
    fileprivate let key: String
    /// The volume the document is in.
    let volumeId: String
    /// The document being summarized.
    let documentId: String

    /// Where the work has got to, or `nil` until the service first says.
    private(set) var step: SummarizationStep?
    /// How the run ended, or `nil` while it goes on.
    private(set) var end: End?

    /// The work itself. Cancelling it ends the model's call, and stops the service between two parts.
    @ObservationIgnored private(set) var work: Task<Void, Never>?
    /// Those who wait for the end, with what each does the moment it comes.
    @ObservationIgnored private var waiting: [(take: (End) -> Void, turn: CheckedContinuation<End, Never>)] = []

    fileprivate init(key: String, volumeId: String, documentId: String) {
        self.key = key
        self.volumeId = volumeId
        self.documentId = documentId
    }

    /// Starts the work: `summarize` is handed the way to report each step.
    ///
    /// The steps come through one stream, which keeps their order. They're reported from the service's own actor, and a
    /// task of its own for each could reach the main actor after the next one's.
    fileprivate func start(_ summarize: @escaping @Sendable (@escaping @Sendable (SummarizationStep) -> Void) async throws -> Void) {
        let (steps, report) = AsyncStream.makeStream(of: SummarizationStep.self)
        Task { for await step in steps where end == nil { self.step = step } }
        work = Task {
            do {
                try await summarize { report.yield($0) }
                finish(.finished)
            } catch {
                // A stop reaches here as whatever error the cancelled call threw, and has ended the run already.
                finish(Task.isCancelled ? .stopped : .failed(SummarizationError.sentence(for: error)))
            }
            report.finish()
        }
    }

    /// Stops the run. The reader's page is free at once, whether or not the model's call has ended.
    func stop() {
        work?.cancel()
        finish(.stopped)
    }

    /// Waits for the run to end, and says how it did.
    ///
    /// - Parameter take: What to do with the end the moment it comes, before the run leaves ``SummaryRuns``. A page takes its
    ///   new summary here, so that it's never drawn with neither the line nor the summary.
    func ended(_ take: @escaping (End) -> Void = { _ in }) async -> End {
        if let end {
            take(end)
            return end
        }
        return await withCheckedContinuation { waiting.append((take, $0)) }
    }

    /// Ends the run once; what comes after the first end is ignored.
    private func finish(_ how: End) {
        guard end == nil else { return }
        end = how
        for one in waiting { one.take(how) }
        SummaryRuns.shared.remove(self)
        for one in waiting { one.turn.resume(returning: how) }
        waiting = []
    }
}

// MARK: - SummaryRuns

/// The single documents being summarized now, by document (L197, #2422), whichever page or sheet started each; and the
/// headnotes being drafted, by the collection's entry each is for (L193).
///
/// Version history:
///   1.0 — L197 (#2422): initial implementation
///   1.1 — L193: a headnote's draft, which its collection keeps
@MainActor
@Observable
final class SummaryRuns {

    /// The app's one register.
    static let shared = SummaryRuns()

    /// Each document's run, under its `volumeId/documentId`, and each headnote's, under its entry (``headnoteKey(_:)``).
    private var running: [String: SummaryRun] = [:]

    private init() {}

    /// The run for a document, or `nil` when no summary of it is being made.
    func run(volumeId: String, documentId: String) -> SummaryRun? {
        running["\(volumeId)/\(documentId)"]
    }

    /// Starts a document's summary, or answers the run that is going on for it already.
    ///
    /// - Parameters:
    ///   - volumeId: The volume the document is in.
    ///   - documentId: The document.
    ///   - documentText: What the model reads (`SummarizationService.documentText(from:)`).
    ///   - prompt: The prompt, as a snapshot taken on the main actor.
    ///   - provider: The model.
    ///   - service: The service that reads the parts and saves the summary.
    ///   - activeProjectId: The project the summary is filed under.
    func start(volumeId: String, documentId: String, documentText: String, prompt: SummarizationPromptSnapshot,
               provider: any SummarizationProvider, service: SummarizationService,
               activeProjectId: UUID?) -> SummaryRun {
        if let run = run(volumeId: volumeId, documentId: documentId) { return run }
        let run = SummaryRun(key: "\(volumeId)/\(documentId)", volumeId: volumeId, documentId: documentId)
        running[run.key] = run
        run.start { report in
            try await service.summarizeDiscarding(
                documentId: documentId, volumeId: volumeId, documentText: documentText, prompt: prompt,
                provider: provider, activeProjectId: activeProjectId, onStep: report)
        }
        return run
    }

    // MARK: A headnote's draft (L193)

    /// What a headnote's draft is kept under. No document's key begins so, since a volume's id is `frus…`.
    private static func headnoteKey(_ entryId: UUID) -> String { "headnote/\(entryId)" }

    /// The run drafting a collection entry's headnote, or `nil` when none is.
    func headnoteRun(of entryId: UUID) -> SummaryRun? { running[Self.headnoteKey(entryId)] }

    /// Starts the draft of a collection entry's headnote, or answers the run that is going on for it already (L193; the
    /// owner's answer 981). It's kept under the entry and not under the document, since the document may be summarized in its
    /// own page at the same time.
    ///
    /// **`save` writes what comes back**, since a headnote is its collection's and never among the document's summaries. It's
    /// called on the main actor right after the run is asked whether it was stopped, so nothing is saved of a stopped one.
    ///
    /// - Parameters:
    ///   - entryId: The collection's entry whose headnote it is.
    ///   - volumeId: The volume the document is in.
    ///   - documentId: The document.
    ///   - documentText: What the model reads.
    ///   - prompt: The prompt, as a snapshot taken on the main actor.
    ///   - provider: The model.
    ///   - service: The service that reads the parts.
    ///   - save: Keeps the draft. What it throws is the run's failure.
    func startHeadnote(of entryId: UUID, volumeId: String, documentId: String, documentText: String,
                       prompt: SummarizationPromptSnapshot, provider: any SummarizationProvider,
                       service: SummarizationService,
                       save: @escaping @MainActor @Sendable (String) throws -> Void) -> SummaryRun {
        if let run = headnoteRun(of: entryId) { return run }
        let run = SummaryRun(key: Self.headnoteKey(entryId), volumeId: volumeId, documentId: documentId)
        running[run.key] = run
        run.start { report in
            let text = try await service.generateSummaryText(
                documentText: documentText, prompt: prompt, provider: provider,
                documentId: documentId, volumeId: volumeId, onStep: report).text
            try await MainActor.run {
                try Task.checkCancellation()
                try save(text)
            }
        }
        return run
    }

    /// Takes a run that has ended off the register.
    fileprivate func remove(_ run: SummaryRun) {
        if running[run.key] === run { running[run.key] = nil }
    }
}

// MARK: - SummaryRunCopy

/// What the app says while one document is being summarized (L197, #2422).
///
/// Version history:
///   1.0 — L197 (#2422): initial implementation
enum SummaryRunCopy {

    /// The line beside the spinner: *Summarizing part 2 of 5…*, then *Combining the 5 parts…*. A document that fits one
    /// call has no parts, and is only *Summarizing…*.
    ///
    /// - Parameter step: Where the run has got to, or `nil` before the service first says.
    static func line(for step: SummarizationStep?) -> String {
        switch step {
        case nil, .singleCall:
            return String(localized: "panel.summary.generating", defaultValue: "Summarizing…")
        case .chunk(let index, let total):
            return String(format: String(localized: "summary.run.part %@ %@",
                                         defaultValue: "Summarizing part %1$@ of %2$@…"),
                          index.formatted(), total.formatted())
        case .synthesizing(let parts):
            return String(format: String(localized: "summary.run.combining %@",
                                         defaultValue: "Combining the %@ parts…"),
                          parts.formatted())
        }
    }

    /// The longest line a run will show from here on, whose room ``SummaryRunRow`` keeps, so that the row doesn't change its
    /// shape between two parts and drop the focus from *Stop*.
    ///
    /// - Parameter step: Where the run has got to.
    static func widestLine(from step: SummarizationStep?) -> String {
        switch step {
        case nil, .singleCall: return line(for: step)
        case .chunk(_, let total): return line(for: .chunk(index: total, of: total))
        case .synthesizing(let parts): return line(for: .chunk(index: parts, of: parts))
        }
    }

    /// The button that stops it.
    static var stop: String {
        String(localized: "summary.run.stop", defaultValue: "Stop")
    }

    /// The button's name for VoiceOver, which reads it apart from the line.
    static var stopLabel: String {
        String(localized: "summary.run.stop.a11y", defaultValue: "Stop summarizing")
    }
}

// MARK: - SummaryRunRow

/// The line a document's summary shows while it's being made, with its *Stop* (L197, #2422): one row for the rail on every
/// device, the strip over the page, and the review of a changed document; and since L193 for a headnote being drafted, in a
/// collection.
///
/// VoiceOver reads the line when it's asked, and isn't told of each part, since the longest document has more than 60.
///
/// Version history:
///   1.0 — L197 (#2422): initial implementation
///   1.1 — 2027-01-01 (row L217): *Stop* has 44 points to touch by a twin behind it, which the shape on its label didn't give it
struct SummaryRunRow: View {

    /// The run it shows.
    let run: SummaryRun

    var body: some View {
        // The line is set smaller where it doesn't fit beside its button, as in an iPad's rail. Where that isn't enough, as
        // at the largest text sizes, the button goes under it. The line wraps there and is never cut, because the strip over
        // the page is given too little height at those sizes, and the part is at the end.
        ViewThatFits(in: .horizontal) {
            sideBySide(.callout)
            sideBySide(.footnote)
            VStack(alignment: .leading, spacing: 8) {
                line(.callout, keepsRoom: false).fixedSize(horizontal: false, vertical: true)
                stopButton
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// The line, with the button at its trailing side. In an iPad's rail, 252 points across, *Summarizing part 12 of 12…*
    /// and *Stop* take 251 at the smaller font.
    ///
    /// - Parameter font: The line's font.
    private func sideBySide(_ font: Font) -> some View {
        HStack(spacing: 0) {
            line(font, keepsRoom: true).fixedSize(horizontal: true, vertical: false)
            Spacer(minLength: 4)
            stopButton
        }
    }

    /// The spinner and what the run is doing.
    ///
    /// - Parameters:
    ///   - font: The line's font.
    ///   - keepsRoom: Whether the line is as wide as the longest one to come (``SummaryRunCopy/widestLine(from:)``).
    private func line(_ font: Font, keepsRoom: Bool) -> some View {
        HStack(spacing: 8) {
            ProgressView().controlSize(.small)
            ZStack(alignment: .leading) {
                if keepsRoom {
                    Text(SummaryRunCopy.widestLine(from: run.step)).hidden().accessibilityHidden(true)
                }
                Text(SummaryRunCopy.line(for: run.step)).foregroundStyle(.secondary)
            }
            .font(font.monospacedDigit())
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("summary.run.line")
    }

    /// The button that stops it.
    private var stopButton: some View {
        Button {
            run.stop()
        } label: {
            Text(SummaryRunCopy.stop)
                .fixedSize()
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
        .accessibilityLabel(SummaryRunCopy.stopLabel)
        .accessibilityIdentifier("summary.run.stop")
        .hitTwin { run.stop() }
    }
}
