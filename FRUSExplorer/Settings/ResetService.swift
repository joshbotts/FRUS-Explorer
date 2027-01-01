// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftData
import SwiftUI
#if os(macOS)
import AppKit
#endif

// MARK: - ResetService

/// Shared "local data" reset logic used by the Settings reset panes on both
/// platforms.
///
/// Extracted from the macOS `SettingsResetPane` in Session 153 so the iOS
/// `ResetView` can offer the same least-destructive "Reset local data" tier
/// (between "Reset iCloud Sync" and "Reset all data"), and so the
/// volume-files-and-search-index step isn't duplicated across the macOS
/// local/full and iOS full reset paths.
///
/// ## What this clears
/// - Every download, running or queued, and the saved queue (`DownloadManager.cancelAll()`, L20).
/// - Every downloaded volume `.xml` file (`DownloadManager.volumesDirectory`), and every
///   volume's figure images beside it (#1516, `FigureImageLibrary.removeAllImages()`).
/// - The full-text search index (`frus.db`), via
///   `IndexingPipeline.removeAllVolumesFromIndex()`, one that would not open at the launch included, the room its
///   file took (L173), and the marks of the volumes whose indexing was cut short (L167).
/// - `AppState.hasCompletedOnboarding`, returning the app to onboarding so a
///   fresh download/index pass can begin.
///
/// ## What this deliberately leaves untouched
/// - The local SwiftData store (research notes, projects, tags, collections,
///   summaries) — that is the *Sync* tier's concern, and the *Full* tier's.
/// - App preferences in `UserDefaults` (e.g. `SettingsKeys.citationStyle`,
///   `SettingsKeys.concurrentDownloadLimit`) — these are device settings, not
///   downloaded content or user data.
/// - The NARA Catalog API key in the Keychain — it is synchronizable via
///   iCloud Keychain (`NARAAPIKeyStore`), so deleting it here would remove it
///   from the user's other devices too.
/// - The CloudKit zone — nothing here issues a CloudKit delete. Notes,
///   collections, tags, and projects stay on this device and in iCloud, so
///   nothing has to come back on the next launch.
///
/// Version history:
///   1.0 — Session 153: extracted from `SettingsResetPane.performReset(includeCloudKit:)`
///   1.1 — Word Cloud fixes: flushes `WordFrequencyService`'s in-memory cache after
///          clearing the index, so an open session can't keep serving stale clouds
///   1.1 — Corpus Analytics cache fix: flushes `CorpusAnalyticsService`'s caches after
///          clearing the index, so an open session can't keep serving stale counts
///   1.2 — L20 (#1920, HCD-2): stops every download and empties the saved queue first
///   1.3 — L132 (#2230): says that the volumes' files are gone (`AppState.volumeFilesDidChange()`), so that
///          a view which asks `AppState.isVolumeDownloaded(_:)` is drawn again
///   1.4 — L167: leaves no volume marked as cut short. Until then *Needs Attention* went on listing one after
///          the reset had deleted its file
///   1.5 — L173: and that their match files are (`AppState.semanticShardsDidChange()`)
///   1.6 — L173: ``resetSearchIndex(appState:erasing:)``, which also empties an index that would not open at the
///          launch, with the words of the reader's notes in it. What Erase Everything deletes besides goes in its closure
///   1.7 — L173 (the owner's answer 830): and shrinks its file, which kept its size and those words
///   1.8 — 2026-12-29 (row L198, issue 2357; the owner's answer 978): says what it couldn't do (`ResetShortfall`), where it
///          wrote that in the log and ended as if everything were gone

// MARK: - ResetShortfall

/// What a reset couldn't take from the device, and what the app says about it over its welcome (row L198, issue 2357; the
/// owner's answer 978).
///
/// It's kept in `AppState` until the reader has read it, since a reset sends the app back to its welcome, and the page that
/// asked for it goes with the rest.
///
/// Version history:
///   1.0 — 2026-12-29 (row L198): initial implementation
struct ResetShortfall: Equatable, Sendable {

    /// What the reader chose.
    enum Reset: CaseIterable, Sendable {
        case eraseEverything, thisDevice
    }

    /// Something that's still on the device.
    enum Part: CaseIterable, Sendable {
        /// Text in the search index: it couldn't be emptied, or its file couldn't be written again without what it held.
        case index
        /// The reader's own records.
        case research
        /// A volume's file.
        case volumes
    }

    let reset: Reset
    let left: Set<Part>

    /// `nil` where nothing is left, and there's nothing to say.
    init?(_ reset: Reset, left: Set<Part>) {
        guard !left.isEmpty else { return nil }
        self.reset = reset
        self.left = left
    }

    /// The alert's title.
    var title: String {
        switch reset {
        case .eraseEverything:
            String(localized: "reset.shortfall.erase.title", defaultValue: "Not Everything Was Erased")
        case .thisDevice where left.contains(.index):
            String(localized: "reset.shortfall.device.title", defaultValue: "The Search Index Wasn’t Cleared")
        case .thisDevice:
            String(localized: "reset.shortfall.device.volumes.title", defaultValue: "Some Volumes Weren’t Deleted")
        }
    }

    /// What's left, a sentence each, and then what to do.
    var message: String {
        var sentences: [String] = []
        if left.contains(.index) {
            sentences.append(reset == .eraseEverything
                ? String(localized: "reset.shortfall.erase.index",
                         defaultValue: "The app couldn’t clear its search index, so text from your volumes and notes may still be on this device.")
                : String(localized: "reset.shortfall.device.index",
                         defaultValue: "Text from your volumes may still be on this device."))
        }
        if left.contains(.research) {
            sentences.append(String(localized: "reset.shortfall.research",
                                    defaultValue: "The app couldn’t erase all of your research, so some of it may still be on this device and in iCloud."))
        }
        if left.contains(.volumes) {
            sentences.append(String(localized: "reset.shortfall.volumes",
                                    defaultValue: "The app couldn’t delete all of your volumes."))
        }
        sentences.append(reset == .eraseEverything
            ? String(localized: "reset.shortfall.erase.whatToDo",
                     defaultValue: "Quit the app and open it again. Then choose Erase Everything again, in Settings → Data & Recovery.")
            : String(localized: "reset.shortfall.device.whatToDo",
                     defaultValue: "Quit the app and open it again. Then choose Reset This Device again, in Settings → Data & Recovery."))
        return sentences.joined(separator: " ")
    }
}

extension View {

    /// Says over the app's welcome what a reset couldn't take, until the reader has read it. For a main window's content.
    ///
    /// On a Mac the reader is in Settings, a window of its own that stands in front, so the main window comes forward with its
    /// message. Where no main window is open, the next one has it.
    func resetShortfallAlert(_ appState: AppState) -> some View {
        alert(appState.resetShortfall?.title ?? "",
              isPresented: Binding(get: { appState.resetShortfall != nil },
                                   set: { if !$0 { appState.resetShortfall = nil } }),
              presenting: appState.resetShortfall) { _ in
            Button(String(localized: "common.ok", defaultValue: "OK"), role: .cancel) {}
        } message: { shortfall in
            Text(shortfall.message)
        }
        #if os(macOS)
        .modifier(ComesForward(isCalled: appState.resetShortfall != nil))
        #endif
    }
}

#if os(macOS)
/// Brings the window it's in before the app's others, and out of the Dock, when it's called.
private struct ComesForward: ViewModifier {

    /// Whether there is something in the window for the reader to see now.
    let isCalled: Bool

    @State private var window: NSWindow?

    func body(content: Content) -> some View {
        content
            .background(HostWindowAccessor(onWindow: { window = $0 }, onWillClose: {}))
            .onChange(of: isCalled) { _, isCalled in
                guard isCalled else { return }
                // A window in the Dock isn't brought out of it by being ordered in front.
                if window?.isMiniaturized == true { window?.deminiaturize(nil) }
                window?.makeKeyAndOrderFront(nil)
            }
    }
}
#endif

// MARK: - ResetInventory

/// Which `@Model` types "Erase Everything" deletes, and which it deliberately keeps (#746).
///
/// ## Why this is a list and not a sequence of hand-written `delete` calls
/// `performReset` used to spell out its deletes inline, and the list fell behind the schema
/// **twice**: Wave R-2a found it reaching `ReadingHistoryEntry` alone and extended it for the
/// research trail, and the 2026-08 navigation/state audit then found five more types surviving a
/// double-confirmed erase — `SavedSearch` and `PersonClusterOverride` (never in the list at all),
/// plus `CustomVolumeScope` (#258), `ProjectLeadEntry` (#377) and `WorkingCorpus` (M-1), each
/// added to `frusModelTypes` after the last time anyone looked here. Every one of them is
/// CloudKit-synced, so they survived on the user's other devices too, under a screen that
/// promises the app "returns to onboarding as if newly installed".
///
/// A hand-written list cannot be kept honest by reviewers who are looking at a different file.
/// `ResetInventoryTests` asserts `erased + deliberatelyRetained` covers `frusModelTypes` exactly,
/// so adding a `@Model` without deciding its reset fate fails the suite with the type named.
///
/// Version history:
///   1.0 — Session 2026-08-08: extracted from `performReset` (#746)
///   1.1 — L47: `CollectionTemplate`, the templates the reader saved, erased with the rest
@MainActor
enum ResetInventory {

    /// Types "Erase Everything" deletes, **in deletion order**.
    ///
    /// Order is load-bearing and the sequence is not transactional: a dependent must be deleted
    /// BEFORE whatever it references, so an interrupted reset leaves a harmless orphaned child
    /// rather than a dangling reference to a deleted parent. Two cases are documented scars —
    /// `DocumentTagAssignment` before `UserTag`, or the boot-time `OrphanedTagRepair` resurrects
    /// deleted tags as "Recovered Tag" placeholders (#406); and `CollectionEntry` before
    /// `Collection`, whose delete rule is `.nullify`, not cascade. The three added in #746 that
    /// reference a parent by raw `UUID` — `ProjectLeadEntry.projectId`, `WorkingCorpus`,
    /// `SavedSearch` — go before `Project` on the same principle, even though no `@Relationship`
    /// makes it structural.
    static let erased: [any PersistentModel.Type] = [
        // Dependents first.
        // R-5 P3b-2: the review ledger references annotations and documents by raw id, so it goes
        // ahead of every type it names, on the same principle as the #746 additions below.
        AnnotationReview.self,
        DocumentTagAssignment.self,
        DocumentHighlight.self,
        CollectionEntry.self,
        ResearchNote.self,
        UserTag.self,
        Collection.self,
        GeneratedSummary.self,
        // The research trail (Wave R-2a): every document opened, search run, collection exported.
        ReadingHistoryEntry.self,
        SearchHistoryEntry.self,
        ExportHistoryEntry.self,
        SummarizationPrompt.self,
        // #746 additions — all CloudKit-synced user data that survived every previous reset.
        SavedSearch.self,
        PersonClusterOverride.self,
        // W-4 (#279) — the user's document-classification corrections are research data too.
        DocumentClassificationOverride.self,
        CustomVolumeScope.self,
        WorkingCorpus.self,
        ProjectLeadEntry.self,
        // Archive Visits Phase 2 — children before their plan (`.nullify` relationships), the
        // plan before Project (raw-UUID `projectIds` reference, same principle as the trio above).
        ArchiveVisitDocument.self,
        ArchiveVisitTarget.self,
        ArchiveVisitPlan.self,
        // L47 — the templates the reader saved with Save as Template…: authored content, named by no other record.
        CollectionTemplate.self,
        // Parent last.
        Project.self,
    ]

    /// Types "Erase Everything" deliberately does NOT delete, each with its reason.
    ///
    /// `SyncedPreferences` mirrors device settings — word-cloud tuning, citation style, default
    /// document mode, the research-logging toggle, and the user's own custom stopword lists — to
    /// iCloud, and holds two that no device setting mirrors: the reader's order for their lists, and
    /// their names for the highlight colors (row L207), which stay as the stopword lists do, since the
    /// screen says that the app's preferences are kept. It is retained because deleting it here would
    /// not achieve what it appears to:
    /// `ResetService.resetLocalData` clears volumes, the index and caches but **not** the
    /// `@AppStorage` keys these values mirror, so the local copies would immediately re-publish a
    /// fresh record. Erasing preferences honestly means clearing the local defaults too, which is
    /// a larger change than this reset does today. Recorded here as a decision rather than left
    /// as an omission — which is what it was until #746.
    static let deliberatelyRetained: [any PersistentModel.Type] = [
        SyncedPreferences.self,
    ]

    /// Leaves nothing unsaved in `context` before its records are deleted by type: it saves, and where the disk refuses that, it
    /// discards.
    static func settle(_ context: ModelContext) {
        guard (try? context.save()) == nil else { return }
        context.rollback()
    }

    /// Whether every record of `type` has gone from the store.
    ///
    /// Asked after each delete, because SwiftData doesn't say when one didn't work. Measured on macOS 27.3 with a store on a full
    /// disk (row L198): `delete(model:)` threw nothing, nor did a save after it, and all 300 records were still in the file.
    static func isGone<Model: PersistentModel>(_ type: Model.Type, from context: ModelContext) throws -> Bool {
        try context.fetchCount(FetchDescriptor<Model>()) == 0
    }

    /// Records of a type stayed after they were deleted.
    struct StillThere: Error {}

    /// Stable identifiers for the two lists, for tests and diagnostics.
    static var erasedNames: [String] { erased.map { String(describing: $0) } }
    /// Stable identifiers for the retained list.
    static var retainedNames: [String] { deliberatelyRetained.map { String(describing: $0) } }
}

@MainActor
struct ResetService {

    private init() {}

    /// Stops every download, deletes downloaded volume XML files and clears the search index, then
    /// returns the app to onboarding.
    ///
    /// - Parameters:
    ///   - appState: The app's state.
    ///   - erase: What else goes: Erase Everything's records, and nothing for Reset This Device. It is given the emptied
    ///     index, where there is one.
    /// - Returns: What's still on the device all the same: a volume's file, or text in the search index.
    static func resetLocalData(appState: AppState,
                               erasing erase: @MainActor (IndexingPipeline?) async throws -> Void) async rethrows
        -> Set<ResetShortfall.Part> {
        var left: Set<ResetShortfall.Part> = []
        // L20 (#1920, HCD-2): every download stops and the saved queue empties first. A reset used to
        // leave the queue, which resumed at the next launch online, so neither Reset This Device's
        // nor Erase Everything's "as if newly installed" held; and first, so that no transfer still
        // running lands a volume after the sweep below has removed the rest.
        await appState.downloadManager?.cancelAll()

        // Delete every .xml file in volumesDirectory directly via the filesystem.
        // Iterating manifest entries misses any file not in the manifest, which would
        // leave hasDownloadedVolumes() returning true and block OnboardingView.
        if let dm = appState.downloadManager {
            let dir = dm.volumesDirectory
            if let files = try? FileManager.default.contentsOfDirectory(
                at: dir, includingPropertiesForKeys: nil, options: .skipsHiddenFiles
            ) {
                for file in files where file.pathExtension.lowercased() == "xml" {
                    try? FileManager.default.removeItem(at: file)
                    if FileManager.default.fileExists(atPath: file.path) { left.insert(.volumes) }
                }
            }
            // #1516: each volume's figure images sit in a folder beside its XML, removed with it
            // by `DownloadManager.deleteVolume` — which this path does not call.
            dm.figureLibrary.removeAllImages()
            // L132 (#2230): nor does it reach `onVolumeDeleted`, which tells the views that ask
            // `isVolumeDownloaded(_:)` that a file has gone.
            appState.volumeFilesDidChange()
        }

        // Semantic shards live in their own directory and are deleted per volume by
        // `onVolumeDeleted` — which this path never fires, because it removes files directly rather
        // than through `DownloadManager.deleteVolume`. Without this call a reset would leave up to
        // 162 MB of vectors for volumes that no longer exist.
        await appState.semanticShardStore?.removeAllShards()
        appState.semanticShardsDidChange()

        let isIndexCleared = try await resetSearchIndex(appState: appState) { index in
            appState.hasCompletedOnboarding = false
            // The empty-library licence is per pass through the wizard: clearing it here means the
            // next finish is judged on its own outcome rather than inheriting an old Skip.
            appState.hasFinishedOnboardingWithoutVolumes = false
            try await erase(index)
        }
        if !isIndexCleared { left.insert(.index) }
        return left
    }

    /// Empties the search index, runs `erase`, shrinks the index's file, and starts the app's work with an index that would
    /// not open at the launch.
    ///
    /// Such an index holds the words of the reader's notes all the same (L173). It is opened again, or a new one made in
    /// its place, and emptied. Where that can't be done its files are deleted, and the next launch makes a new one.
    ///
    /// The app's work with it starts last. It copies the tags' names into the index, and makes records from what it finds
    /// there, so begun any sooner it could bring back what `erase` deletes.
    ///
    /// Until the file is written again, all that was deleted is still in it, in the pages it freed (the owner's answer 830).
    /// A reset goes on where that can't be done, on a full disk for one, and says so at its end (row L198).
    ///
    /// - Returns: Whether nothing of what the index held is left on the device.
    @discardableResult
    static func resetSearchIndex(appState: AppState,
                                 erasing erase: @MainActor (IndexingPipeline?) async throws -> Void) async rethrows -> Bool {
        var isCleared = true
        let failure = appState.searchIndexFailure
        var late = try? await failure?.file.openAgainOrReplace()
        var emptied: IndexingPipeline?
        // One bulk DELETE per table, not one call per manifest entry.
        if let pipeline = appState.indexingPipeline ?? late?.pipeline {
            do {
                try await pipeline.removeAllVolumesFromIndex()
                // The tag-name mirror is cleared HERE and deliberately not by adding `user_tags`
                // to `removeAllVolumesFromIndex`'s table list: that same call is also the
                // "Rebuild Index" wipe, which promises tags are unaffected and does not re-run
                // the boot sync that would repopulate the names. Erasing everything must take
                // the names; rebuilding the corpus must not (W-19 row L-3).
                try await pipeline.replaceUserTagNames([])
                // L197: and the list of the documents whose type the reader corrected, which is theirs as much. An index with
                // no documents holds no corrected type; a volume that comes back takes its corrections, and lists them, again.
                await pipeline.forgetWrittenCorrections()
                appState.clearIndexedVolumeIds()
                appState.indexGeneration += 1
                // Flush cached word-cloud results computed against the now-empty
                // index; unlike the disk cache, the in-memory cache key carries no
                // index fingerprint, so stale results would otherwise survive here.
                await appState.wordFrequencyService?.invalidateCache()
                // Flush Corpus Analytics results computed against the now-empty
                // index; the cache keys are bare query terms with no index
                // fingerprint, so stale counts would otherwise survive here.
                await appState.analyticsService?.invalidateCache()
                emptied = pipeline
            } catch {
                AppState.searchIndexLog.error("A reset could not empty the index: \(SearchIndexFile.reason(for: error), privacy: .public)")
                late = nil
                isCleared = false
            }
        }
        if let failure, late == nil {
            // Gone with its files, whether or not it could be emptied.
            isCleared = await failure.file.deleteIndex()
            appState.clearIndexedVolumeIds()
        }
        try await erase(appState.indexingPipeline ?? late?.pipeline)
        if let emptied {
            do {
                if !(try await emptied.vacuumIndex()) {
                    AppState.searchIndexLog.error("A reset left what the index held in its file: something was still reading it")
                    isCleared = false
                }
            } catch {
                AppState.searchIndexLog.error("A reset could not shrink the index: \(SearchIndexFile.reason(for: error), privacy: .public)")
                isCleared = false
            }
            appState.refreshReadOnlyStores()
        }
        if let failure, let late { await appState.startSearchIndex(late, after: failure) }
        return isCleared
    }
}
