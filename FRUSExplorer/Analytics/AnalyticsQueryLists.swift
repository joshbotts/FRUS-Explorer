// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - AnalyticsQueryLists

/// The two lists of queries Corpus Analytics keeps, in this device's `UserDefaults` and not in iCloud: the last ten it
/// ran, and those the reader saved with the star.
///
/// **The recent ones are a record of what the reader did**, so *Log Research Sessions* covers them with the documents they
/// opened, the searches they ran and the collections they exported (L174, the owner's answer 812). Until then the list was
/// kept with the switch off too, and nothing in the app could delete it. Now, with the switch off, a query is not recorded;
/// **Delete Recorded Sessions…** empties the list; and it is emptied once where the switch was off already. Turning the
/// switch off later empties nothing, as Settings says: what was recorded before stays until the reader deletes it.
///
/// **The saved ones are the reader's own work**, which neither the switch nor that delete touches. **Erase Everything**
/// empties both lists (answer 815).
///
/// An open Corpus Analytics holds the lists in its own state. It reads them again when `AppState.clearAnalyticsQueries(_:in:)`
/// clears one, so clear them through that.
///
/// Version history:
///   1.0 — L174: moved here from `AnalyticsView`, with the switch, the delete and the one-time emptying
enum AnalyticsQueryLists {

    /// One of the two lists, by the key it is stored under, as JSON (plain data, not a `RawRepresentable` `@AppStorage`,
    /// which crashes when `rawValue` encodes `self`).
    enum List: String, CaseIterable, Sendable {
        /// What the reader ran, the newest first.
        case recent = "frus.analytics.recentQueries"
        /// What the reader saved, the newest first.
        case saved = "frus.analytics.savedQueries"
    }

    /// The most the recent list holds.
    static let maxRecent = 10

    /// The queries `list` holds, or none where it was never written or this version can't read it.
    static func queries(in list: List, of defaults: UserDefaults = .standard) -> [SavedAnalyticsQuery] {
        guard let data = defaults.data(forKey: list.rawValue) else { return [] }
        return (try? JSONDecoder().decode([SavedAnalyticsQuery].self, from: data)) ?? []
    }

    /// Writes `queries` over `list`. Each list has its own key, so writing one never rewrites the other.
    static func store(_ queries: [SavedAnalyticsQuery], in list: List, of defaults: UserDefaults = .standard) {
        guard let data = try? JSONEncoder().encode(queries) else { return }
        defaults.set(data, forKey: list.rawValue)
    }

    /// Records `query` as the most recent, with any earlier copy of it dropped, unless *Log Research Sessions* is off.
    ///
    /// It reads the stored list first, so that a query another window ran since stays.
    ///
    /// - Returns: The list as it stands.
    static func recordRecent(_ query: SavedAnalyticsQuery,
                             in defaults: UserDefaults = .standard) -> [SavedAnalyticsQuery] {
        var recent = queries(in: .recent, of: defaults)
        guard AppState.isResearchLoggingEnabled(in: defaults) else { return recent }
        recent.removeAll { $0.matchesQuery(query) }
        recent.insert(query, at: 0)
        recent = Array(recent.prefix(maxRecent))
        store(recent, in: .recent, of: defaults)
        return recent
    }

    /// Whether anything is stored in the recent list, readable by this version or not, so that the reader can delete it.
    static func hasRecent(in defaults: UserDefaults = .standard) -> Bool {
        defaults.object(forKey: List.recent.rawValue) != nil
    }

    /// Marks that ``emptyRecentOnceWhereLoggingIsOff(in:)`` has run on this device.
    static let recentFollowsLoggingKey = "frus.analytics.recentQueries.followsLogging"

    /// Empties the recent list on a device whose *Log Research Sessions* is already off, the first time a version that
    /// covers it runs there: the app should not have kept it. It runs once, since what is recorded before the reader turns
    /// the switch off stays.
    static func emptyRecentOnceWhereLoggingIsOff(in defaults: UserDefaults = .standard) {
        guard !defaults.bool(forKey: recentFollowsLoggingKey) else { return }
        defaults.set(true, forKey: recentFollowsLoggingKey)
        guard !AppState.isResearchLoggingEnabled(in: defaults) else { return }
        defaults.removeObject(forKey: List.recent.rawValue)
    }
}

// MARK: - Clearing them

extension AppState {

    /// Empties `lists` on this device, here and in every open Corpus Analytics.
    ///
    /// - Parameters:
    ///   - lists: Which of the two to empty.
    ///   - defaults: Where they are stored; a test passes its own.
    func clearAnalyticsQueries(_ lists: [AnalyticsQueryLists.List], in defaults: UserDefaults = .standard) {
        for list in lists { defaults.removeObject(forKey: list.rawValue) }
        analyticsQueryClears += 1
    }
}
