// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - ScopeType

/// What a batch summarization run is scoped to.
///
/// Lifted out of `BackgroundSummarizationSettingsView` in S-3c so `BatchRunReadiness` — which is
/// pure, and tested without a view — can name it.
///
/// Version history:
///   1.0 — Session 21: initial implementation, private to the run form
///   1.1 — #367: `customScope`
///   1.2 — S-3c: promoted to a top-level type
///   1.3 — 2026-11-29: L65 (decision 266) — `workingCorpus`, the seventh kind, last in the form's picker
enum ScopeType: String, CaseIterable, Identifiable, Sendable {
    case volume, subseries, userTag, savedSearch, dateRange, customScope, workingCorpus
    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .volume:       return String(localized: "bg.summarizer.scope.type.volume",      defaultValue: "Volume")
        case .subseries:    return String(localized: "bg.summarizer.scope.type.subseries",   defaultValue: "Subseries")
        case .userTag:      return String(localized: "bg.summarizer.scope.type.userTag",     defaultValue: "User Tag")
        case .savedSearch:  return String(localized: "bg.summarizer.scope.type.savedSearch", defaultValue: "Saved Search")
        case .dateRange:    return String(localized: "bg.summarizer.scope.type.dateRange",   defaultValue: "Date Range")
        case .customScope:  return String(localized: "bg.summarizer.scope.type.customScope", defaultValue: "My Volume Scopes")
        case .workingCorpus: return String(localized: "bg.summarizer.scope.type.workingCorpus", defaultValue: "Working Corpus")
        }
    }
}

// MARK: - BatchRunBlocker

/// Why a batch summarization run cannot start (S-3c).
///
/// ## Why a reason and not a boolean
/// The run form used to gate Start on a `canStart: Bool` and dim the button when it was false. A
/// dimmed button with no explanation is the worst of both worlds: the reader can see that
/// something is wrong and cannot see *what*. The North Star's rule is that a start-disabled state
/// surfaces as a footer reason, so this enum carries the sentence the footer prints.
///
/// It also closes a real gap. The old boolean checked `selectedPromptId != nil`, while the start
/// path additionally required that the id still *resolve* to a prompt, that the service existed,
/// and that the download manager existed — and silently returned if any of those failed. Deleting
/// the selected prompt (which the same Settings screen lets you do) therefore left Start enabled
/// and inert. Every precondition the start path checks is now a case here.
///
/// Version history:
///   1.0 — S-3c: initial implementation, replacing `BackgroundSummarizationSettingsView.canStart`
///   1.1 — L20 (#1920, HCD-5): `.modelUnavailable` carries why, and its reason says what would help
///   1.2 — 2026-11-29: L65 — `.workingCorpusNotDownloaded`, and the working corpus's `.scopeIncomplete` reason
enum BatchRunBlocker: Equatable, Sendable {

    /// Apple Intelligence is not usable on this device, and why (L20, #1920, HCD-5).
    case modelUnavailable(AppleIntelligenceAvailability)
    /// The summarization service or the download manager has not been created yet.
    case notReady
    /// No prompts exist at all.
    case noPrompts
    /// A prompt is selected but no longer exists — it was deleted while the form was open.
    case promptMissing
    /// Nothing is downloaded, so no scope could enumerate anything.
    case nothingDownloaded
    /// The chosen scope has not been filled in yet.
    case scopeIncomplete(ScopeType)
    /// The chosen volume scope names no volume that is downloaded.
    case customScopeNotDownloaded
    /// The chosen working corpus names no document in a volume that is downloaded (L65).
    case workingCorpusNotDownloaded

    /// The footer sentence: what is wrong, and what to do about it.
    var reason: String {
        switch self {
        case .modelUnavailable(let availability):
            // L20 (#1920, HCD-5): why, where turning it on or waiting would do.
            return availability.unavailableSentence(
                notEligible: String(localized: "bg.summarizer.blocked.model",
                                    defaultValue: "Apple Intelligence isn’t available on this device, so summaries can’t be generated here."))
        case .notReady:
            return String(localized: "bg.summarizer.blocked.notReady",
                          defaultValue: "Still starting up. Try again in a moment.")
        case .noPrompts:
            return String(localized: "bg.summarizer.blocked.noPrompts",
                          defaultValue: "There are no prompts yet. Create one first — a run needs a prompt to work from.")
        case .promptMissing:
            return String(localized: "bg.summarizer.blocked.promptMissing",
                          defaultValue: "The prompt this run was set to use has been deleted. Choose another.")
        case .nothingDownloaded:
            return String(localized: "bg.summarizer.blocked.nothingDownloaded",
                          defaultValue: "No volumes are downloaded yet. Summarization reads the volume text, so there is nothing to run against.")
        case .scopeIncomplete(let scope):
            switch scope {
            case .volume:
                return String(localized: "bg.summarizer.blocked.scope.volume",
                              defaultValue: "Choose a volume to summarize.")
            case .subseries:
                return String(localized: "bg.summarizer.blocked.scope.subseries",
                              defaultValue: "Choose a subseries to summarize.")
            case .userTag:
                return String(localized: "bg.summarizer.blocked.scope.userTag",
                              defaultValue: "Choose a tag. Only documents carrying it will be summarized.")
            case .savedSearch:
                return String(localized: "bg.summarizer.blocked.scope.savedSearch",
                              defaultValue: "Choose a saved search. Its current results will be summarized.")
            case .dateRange:
                return String(localized: "bg.summarizer.blocked.scope.dateRange",
                              defaultValue: "Enter both a start and an end year.")
            case .customScope:
                return String(localized: "bg.summarizer.blocked.scope.customScope",
                              defaultValue: "Choose a volume scope to summarize.")
            case .workingCorpus:
                return String(localized: "bg.summarizer.blocked.scope.workingCorpus",
                              defaultValue: "Choose a working corpus to summarize.")
            }
        case .customScopeNotDownloaded:
            return String(localized: "bg.summarizer.blocked.customScopeNotDownloaded",
                          defaultValue: "None of this scope’s volumes are downloaded. Summarization reads the volume text, so download at least one first.")
        case .workingCorpusNotDownloaded:
            return String(localized: "bg.summarizer.blocked.workingCorpusNotDownloaded",
                          defaultValue: "None of this corpus’s documents are in a downloaded volume. Summarization requires the volume text, so download at least one of its volumes to proceed.")
        }
    }
}

// MARK: - BatchRunReadiness

/// Decides whether a batch summarization run can start, and if not, why (S-3c).
///
/// Pure and value-typed so the decision is unit-testable without a model container, an
/// `AppState`, or an on-device language model — none of which a test can reasonably stand up.
///
/// Version history:
///   1.0 — S-3c: initial implementation
///   1.1 — L20 (#1920, HCD-5): `model`, the availability with its reason, where `modelAvailable` was a Bool
///   1.2 — 2026-11-29: L65 (decision 266) — `workingCorpusDownloadedCount`, and a corpus with no document in a
///          downloaded volume refused as a volume scope with none downloaded is
struct BatchRunReadiness: Equatable, Sendable {

    /// Whether Apple Intelligence is usable here, and why not (L20, #1920, HCD-5).
    var model: AppleIntelligenceAvailability
    /// Whether the background summarization service exists.
    var serviceAvailable: Bool
    /// Whether the download manager exists.
    var downloadManagerAvailable: Bool
    /// How many prompts exist.
    var promptCount: Int
    /// Whether the selected prompt id still resolves to a prompt.
    var selectedPromptExists: Bool
    /// How many volumes are downloaded.
    var downloadedVolumeCount: Int
    /// The chosen scope kind.
    var scopeType: ScopeType
    /// Whether the chosen scope's own inputs are filled in.
    var scopeSelectionComplete: Bool
    /// For `.customScope`: how many of its member volumes are downloaded.
    var customScopeDownloadedCount: Int
    /// For `.workingCorpus`: how many of its documents are in volumes that are downloaded
    /// (``documentsInDownloadedVolumes(_:downloadedVolumeIds:)``). A run parses each volume's file and never reads
    /// the index, so this, not the corpus's indexed count, is what a run can reach.
    var workingCorpusDownloadedCount: Int = 0

    /// The first thing standing in the way, or `nil` when the run can start.
    ///
    /// Ordered by how fundamental each obstacle is: a device that cannot summarize at all is
    /// reported before a half-filled scope picker, so the reader is not sent to fix a detail that
    /// would not have helped.
    var blocker: BatchRunBlocker? {
        if !model.isAvailable { return .modelUnavailable(model) }
        if !serviceAvailable || !downloadManagerAvailable { return .notReady }
        if promptCount == 0 { return .noPrompts }
        if !selectedPromptExists { return .promptMissing }
        if downloadedVolumeCount == 0 { return .nothingDownloaded }
        if scopeType == .customScope {
            if !scopeSelectionComplete { return .scopeIncomplete(.customScope) }
            if customScopeDownloadedCount == 0 { return .customScopeNotDownloaded }
            return nil
        }
        if scopeType == .workingCorpus {
            if !scopeSelectionComplete { return .scopeIncomplete(.workingCorpus) }
            if workingCorpusDownloadedCount == 0 { return .workingCorpusNotDownloaded }
            return nil
        }
        if !scopeSelectionComplete { return .scopeIncomplete(scopeType) }
        return nil
    }

    /// Whether Start should be enabled.
    var canStart: Bool { blocker == nil }

    /// How many of a working corpus's `"volumeId/documentId"` keys name a document in a downloaded volume (L65): what a
    /// run over the corpus can summarize, since a run parses each volume's file and never reads the index.
    ///
    /// - Parameters:
    ///   - documentKeys: The corpus's keys.
    ///   - downloadedVolumeIds: The volumes whose files are on this device.
    /// - Returns: The count; a key with no `/` names no volume and is not counted.
    static func documentsInDownloadedVolumes(_ documentKeys: [String], downloadedVolumeIds: Set<String>) -> Int {
        documentKeys.reduce(0) { count, key in
            guard let slash = key.firstIndex(of: "/") else { return count }
            return downloadedVolumeIds.contains(String(key[..<slash])) ? count + 1 : count
        }
    }
}
