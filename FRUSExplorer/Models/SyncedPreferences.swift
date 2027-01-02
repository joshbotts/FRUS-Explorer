// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftData

/// A single CloudKit-synced record holding the user preferences that are worth
/// carrying across devices: word-cloud filtering criteria and stop lists, the
/// citation style, the default document mode, and the research-logging toggle.
///
/// This is conceptually a singleton, but SwiftData + CloudKit cannot enforce a
/// unique constraint, so two offline devices may each create one. `SettingsSyncCoordinator`
/// resolves that by treating the earliest-created record as canonical and deleting
/// the rest — the same strategy `DuplicateRecordCleanup` uses for other models.
///
/// Whether a device actually reads from or writes to this record is governed by a
/// **device-local** toggle (never synced), so a user can keep distinct settings on
/// different devices simply by leaving sync off there. The record itself always
/// participates in container-wide CloudKit sync; sync-off devices just ignore it.
///
/// All properties have defaults (a CloudKit requirement). The two stop lists are
/// stored as JSON strings so the shape matches regardless of platform array support.
///
/// > Important: Adding this model type means the CloudKit schema must be redeployed
/// > to Production before an App Store build can sync it (see `frusModelTypes`).
///
/// Version history:
///   1.0 — Optional iCloud settings sync
///   1.1 — #1275: `listOrderJSON`, the reader's own order for the tag and project lists
///   1.2 — 2026-12-31 (row L207; the owner's answers 963 and 1061): `highlightNamesJSON`, what the reader calls the
///          highlight colors; and ``canonical(in:create:)``, from `ListOrderPreferences`, which both read the record by
@Model
final class SyncedPreferences {

    /// Creation timestamp; the earliest record wins when duplicates exist.
    var createdAt: Date = Date.now
    /// Last write timestamp, bumped on every push (informational / future merge use).
    var updatedAt: Date = Date.now

    // MARK: - Word cloud criteria

    /// Minimum surviving token length.
    var wcMinLength: Int = 3
    /// Minimum total occurrence count.
    var wcMinCount: Int = 1
    /// Whether plural-folding is enabled.
    var wcFoldPlurals: Bool = true
    /// Whether classification markings are filtered.
    var wcFilterMarkings: Bool = true
    /// Whether diplomatic boilerplate is hidden.
    var wcExcludeBoilerplate: Bool = true
    /// JSON-encoded `[String]` of global custom stopwords.
    var wcGlobalStopwordsJSON: String = ""
    /// JSON-encoded `[lensRawValue: [String]]` of per-lens custom stopwords.
    var wcLensStopwordsJSON: String = ""

    // MARK: - Other synced preferences

    /// Persisted citation-style raw value (empty means "unset / use default").
    var citationStyleRaw: String = ""
    /// Persisted default-document-mode raw value (empty means "unset / use default").
    var defaultDocumentModeRaw: String = ""
    /// Whether research sessions are logged.
    var researchLoggingEnabled: Bool = true

    /// The reader's own order for the tag and project lists, as JSON (#1275).
    ///
    /// One property rather than two, holding `{"tags": [uuid…], "projects": [uuid…]}` — the
    /// `wcGlobalStopwordsJSON` shape, and one CloudKit identifier instead of two. Empty means "no
    /// custom order", which is not the same as an empty order: a reader who has never reordered
    /// gets the alphabetical baseline, and so does one whose stored order no longer names anything
    /// that exists.
    ///
    /// **Synced rather than device-local, by owner decision.** "My current research priorities" is
    /// a property of the research, not of the iPad — a reorder on one device should follow the
    /// reader to the other. That choice is what made this identifier need a
    /// CloudKit Production deploy (the tenth promotion, 2026-09-13); a device-local `@AppStorage`
    /// would have cost nothing and synced nothing.
    ///
    /// IDs are stored rather than positions, so a tag renamed, merged or deleted elsewhere does not
    /// renumber the rest — `ListOrderPreferences` drops unknown ids on read and appends unordered
    /// newcomers at the end.
    var listOrderJSON: String = ""

    /// What the reader calls the highlight colors, as JSON: `{"blue": "Policy"}`, by the words that a highlight stores for its
    /// color (row L207). Empty where they have given none. ``HighlightColorNames`` reads and writes it.
    ///
    /// Here for the reason that ``listOrderJSON`` is: what a set of passages is for belongs to the research and not to the
    /// iPad, so it follows the reader to their other devices, whether or not they sync their settings.
    ///
    /// > Important: CloudKit's Production has held this field since the fourteenth promotion (2027-01-01), with L193's
    /// > `CD_Collection.CD_numbersDocuments`. Production keeps a field for good, so its name and its type are fixed.
    var highlightNamesJSON: String = ""

    /// Creates an empty preferences record with default values.
    init() {}
}

// MARK: - The one record

extension SyncedPreferences {

    /// The one preferences record: the earliest made, so that two devices that each made one before syncing agree on which
    /// is real.
    ///
    /// The same RULE as `SettingsSyncCoordinator.resolveCanonical`, but not the same behaviour — that
    /// one also deletes the duplicates it passes over, which is its job as the sync owner and not
    /// this one's. Reading a list's order, or a color's name, is not the moment to delete a record.
    ///
    /// - Parameters:
    ///   - context: The SwiftData context holding the record.
    ///   - create: Whether to make one where there is none.
    /// - Returns: The record, or `nil` where there is none and none was to be made.
    @MainActor
    static func canonical(in context: ModelContext, create: Bool) -> SyncedPreferences? {
        let descriptor = FetchDescriptor<SyncedPreferences>(sortBy: [SortDescriptor(\.createdAt)])
        if let existing = (try? context.fetch(descriptor))?.first { return existing }
        guard create else { return nil }
        // **Seeded from this device's own settings, not left at type defaults.**
        // `SettingsSyncCoordinator` decides between seeding the cloud and adopting from it purely on
        // whether a record EXISTS: enabling "Sync Settings Across Devices" pulls when one does and
        // pushes when it does not. Before the lists' order, the only creator was that coordinator, always
        // under the reader's explicit opt-in. A reorder is not that opt-in, nor is a color's name — so a record
        // minted here at stock defaults would silently convert the reader's next "turn sync on" from "publish my
        // settings" into "adopt these blanks", overwriting their word-cloud thresholds, stop lists
        // and research-logging switch with type defaults. Seeding makes the adopt a no-op instead.
        let fresh = SyncedPreferences()
        SettingsSyncCoordinator.seedFromDeviceDefaults(fresh)
        context.insert(fresh)
        return fresh
    }
}
