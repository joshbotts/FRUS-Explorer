// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - IndexingStateTracker

/// Persists a `[volumeId: startDate]` sentinel dictionary to `UserDefaults` so
/// interrupted indexing passes are detectable across app restarts.
///
/// ## Sentinel lifecycle
/// `markStarted(volumeId:)` records a start timestamp under `"frus.indexingInProgress"`.
/// `markCompleted(volumeId:)` removes the entry. If the app is killed between those
/// two calls, or the pass fails, the entry survives, and `interruptedVolumeIds(withFilesIn:)`
/// returns it on the next launch.
///
/// A volume taken off the device loses its entry too (L167): with its index rows
/// (`IndexingPipeline.removeVolume(_:)`), with the whole index
/// (`IndexingPipeline.removeAllVolumesFromIndex()`), or at the next read of the entries whose files
/// are still there.
///
/// ## Purge policy
/// The dictionary is capped at `maxEntries` (50). When `markStarted` would push the count
/// over the cap, the oldest entry (by start timestamp) is removed first to prevent
/// unbounded `UserDefaults` growth in pathological cases.
///
/// ## Testability
/// The stamp store is injected at init time, so tests never pollute the app's own: the app's
/// initialiser (`IndexingStateTracker+App.swift`) takes a `UserDefaults` suite, `.standard` by
/// default, and a host without one passes an `InMemoryIndexingStampStore`.
///
/// Version history:
///   1.0 — Session 115: initial implementation
///   1.1 — FRUSCoreKit, part 2: moved into the kit; it keeps the sentinel in an
///          `IndexingStampStore`, which `UserDefaults` satisfies
///   1.2 — L167: `interruptedVolumeIds(withFilesIn:)`, which leaves out and forgets a volume whose file
///          has gone, and `forgetAll()`
public actor IndexingStateTracker {

    // MARK: - Configuration

    static let userDefaultsKey = "frus.indexingInProgress"
    static let maxEntries = 50

    // MARK: - Dependencies

    private let userDefaults: any IndexingStampStore

    // MARK: - Init

    /// A tracker that keeps its sentinel in `store`.
    public init(store: any IndexingStampStore) {
        self.userDefaults = store
    }

    // MARK: - API

    /// Records that indexing has begun for `volumeId`.
    ///
    /// If the dictionary already contains `maxEntries`, the entry with the oldest
    /// start timestamp is removed before the new entry is written.
    public func markStarted(volumeId: String) {
        var dict = loadDict()
        if dict.count >= Self.maxEntries,
           let oldest = dict.min(by: { $0.value < $1.value }) {
            dict.removeValue(forKey: oldest.key)
        }
        dict[volumeId] = Date()
        save(dict)
    }

    /// Records that indexing completed successfully for `volumeId`.
    ///
    /// Removes the sentinel entry so the volume is no longer treated as interrupted.
    public func markCompleted(volumeId: String) {
        var dict = loadDict()
        dict.removeValue(forKey: volumeId)
        save(dict)
    }

    /// Returns the volume IDs of any indexing passes that started but never completed, those running
    /// now among them.
    public func interruptedVolumeIds() -> [String] {
        Array(loadDict().keys)
    }

    /// The volumes `interruptedVolumeIds()` names whose files are in `directory`. The entry of any other
    /// is removed (L167).
    ///
    /// A volume with no file has nothing left to index, so its entry would ask the reader at every
    /// launch to index what is not there. Removing a volume takes its entry with it; this finds one left
    /// by a build that did not, or by a file deleted outside the app.
    ///
    /// The app calls it at launch, to seed `AppState.interruptedVolumeIds`, and `IndexingPipeline`
    /// for `volumesCutShort()`.
    func interruptedVolumeIds(withFilesIn directory: URL) -> Set<String> {
        let entries = loadDict()
        let here = entries.filter { volumeId, _ in
            FileManager.default.fileExists(atPath: directory.appendingPathComponent("\(volumeId).xml").path)
        }
        if here.count < entries.count { save(here) }
        return Set(here.keys)
    }

    /// Removes every entry, once the index holds no volume, whole or in part (L167).
    func forgetAll() {
        save([:])
    }

    // MARK: - Persistence (private)

    private func loadDict() -> [String: Date] {
        guard let data = userDefaults.data(forKey: Self.userDefaultsKey),
              let decoded = try? JSONDecoder().decode([String: Date].self, from: data) else {
            return [:]
        }
        return decoded
    }

    private func save(_ dict: [String: Date]) {
        guard let data = try? JSONEncoder().encode(dict) else { return }
        userDefaults.set(data, forKey: Self.userDefaultsKey)
    }
}
