// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - SavedSearchFreshness

/// The `SavedSearch` run watermark (W-5 / #266): when the search was last run, what it
/// matched then, and how many volumes were indexed on the device that ran it.
///
/// `indexedVolumeCountAtLastRun` is context for the surfaces, not part of the verdict math:
/// a "+12 since last run" caption after six new volumes indexed is growth of the library, not
/// of the archive — a surface may choose to say so.
///
/// ## Each device's own count (#2264)
/// The mark syncs, and each device counts only the volumes it holds, so one device's count is no baseline for another's:
/// a Mac with the whole series read every match in the volumes an iPhone lacked as new after the iPhone's run, and the
/// iPhone read nothing as new under the Mac's count. ``deviceCounts`` keeps a count for each device beside the run's
/// three values, which every build reads, so iCloud's schema doesn't change. A host that names its device is answered
/// from that device's own count (``evaluation(currentCount:byPerson:device:)``); one that names none, from the run's.
///
/// Every field is optional and the decoder is hand-written per-field-tolerant (`try?` around
/// each), so a blob written by a build with more fields — or a corrupted one — degrades to
/// whatever still parses rather than discarding the whole watermark. FRUS Explorer 1.0 and 1.1 read the run's three
/// values alone, and skip the devices' counts.
///
/// Version history:
///   1.0 — W-5 (#266): initial implementation
///   1.1 — Session 2026-10-25 (FRUS Explorer Light, S17b): moved here from the app's
///          `Models/SavedSearch.swift`, public, with the rules of "+N since last run" that
///          `SavedSearchFreshnessEvaluator` applied (``evaluation(currentCount:)``,
///          ``verdict(current:baseline:)``), the mark a run writes (``run(at:matchCount:indexedVolumeCount:)``)
///          and its blob (``encoded``, ``decoded(from:)``), for the web edition's saved searches;
///          the count and the store stay the host's
///   1.2 — 2026-12-12: L124 (#2210) — ``countedByPerson``, so that a count of a person's documents is never compared
///          with one taken by the number or the id the search was saved with. The blob of a search by no person is as before
///   1.3 — 2026-12-17: L145 (#2264) — ``deviceCounts``, each device's own count since the last run, which a host that
///          names its device compares with. A run keeps only its own device's count (the owner's answer 625), and a
///          mark at most ten, the oldest let go first (627). The blob a host that names no device writes is as before
public struct SavedSearchFreshness: Codable, Equatable, Sendable {
    /// When the search was last recalled and run. `nil` never happens in a freshly-recorded
    /// mark, but survives decoding a partial blob.
    public var lastRunAt: Date?
    /// The exact match count that run reported (`searchCount` — uncapped), the baseline the
    /// "+N since last run" delta is computed against. `nil` when the last run came through a
    /// hand-off site that never learns the count; the freshness evaluator backfills it.
    public var matchCountAtLastRun: Int?
    /// How many volumes were indexed on the device at that run.
    public var indexedVolumeCountAtLastRun: Int?
    /// Whether ``matchCountAtLastRun`` counts the documents of a person whom the host found among the index's people
    /// (`PersonMentionStore.person(rollupId:name:anchor:)`, #2210).
    ///
    /// `nil` where it doesn't, and in every mark that FRUS Explorer 1.0 and 1.1 wrote, whose count was taken by the
    /// number or the id the search was saved with, and can be someone else's. The two ways of counting can be hundreds of
    /// documents apart with nothing new, so a count taken one way is no baseline for the other.
    public var countedByPerson: Bool?
    /// Each device's own count since the last run, the baseline of "+N since last run" on that device (#2264): one
    /// device's count of what it holds is no baseline for another's.
    ///
    /// A run keeps only its own device's count here, so a run on any device clears every other's, as the run's own
    /// three values always did. A device with no count of its own takes one the next time it looks, and shows nothing
    /// new that time. It holds at most ten, the oldest let go first (the owner's answer 627). `nil` in every mark FRUS
    /// Explorer 1.0 and 1.1 wrote, and in a run's whose count wasn't taken.
    public var deviceCounts: [DeviceCount]?

    public init(lastRunAt: Date?, matchCountAtLastRun: Int?, indexedVolumeCountAtLastRun: Int?,
                countedByPerson: Bool? = nil, deviceCounts: [DeviceCount]? = nil) {
        self.lastRunAt = lastRunAt
        self.matchCountAtLastRun = matchCountAtLastRun
        self.indexedVolumeCountAtLastRun = indexedVolumeCountAtLastRun
        self.countedByPerson = countedByPerson
        self.deviceCounts = deviceCounts
    }

    private enum CodingKeys: String, CodingKey {
        case lastRunAt, matchCountAtLastRun, indexedVolumeCountAtLastRun, countedByPerson, deviceCounts
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        lastRunAt = try? container.decodeIfPresent(Date.self, forKey: .lastRunAt)
        matchCountAtLastRun = try? container.decodeIfPresent(Int.self, forKey: .matchCountAtLastRun)
        indexedVolumeCountAtLastRun = try? container.decodeIfPresent(
            Int.self, forKey: .indexedVolumeCountAtLastRun)
        countedByPerson = try? container.decodeIfPresent(Bool.self, forKey: .countedByPerson)
        deviceCounts = (try? container.decodeIfPresent([TolerantDeviceCount].self, forKey: .deviceCounts))?
            .compactMap(\.count)
    }
}

// MARK: - A device's own count

extension SavedSearchFreshness {

    /// One device's count of a saved search, the baseline of "+N since last run" on that device (#2264).
    public struct DeviceCount: Codable, Equatable, Sendable {
        /// The name the device goes by, which its host gives it.
        public var device: String
        /// What the search found on that device when the count was taken.
        public var matchCount: Int
        /// Whether ``matchCount`` counts the documents of a person found among the index's people, as
        /// ``SavedSearchFreshness/countedByPerson`` says of the run's count; `nil` where it doesn't.
        public var countedByPerson: Bool?

        /// A device's count.
        ///
        /// - Parameters:
        ///   - device: The name the device goes by.
        ///   - matchCount: What the search found on it.
        ///   - countedByPerson: Whether that counts a person found among the index's people.
        public init(device: String, matchCount: Int, countedByPerson: Bool? = nil) {
            self.device = device
            self.matchCount = matchCount
            self.countedByPerson = countedByPerson
        }

        enum CodingKeys: String, CodingKey {
            case device, matchCount, countedByPerson
        }
    }

    /// A device's count as a blob holds it, or `nil` when the entry has no name or no count, so that one entry a later
    /// build or a damaged blob wrote costs its own device its count and no other device theirs.
    private struct TolerantDeviceCount: Decodable {
        let count: DeviceCount?

        init(from decoder: Decoder) {
            guard let container = try? decoder.container(keyedBy: DeviceCount.CodingKeys.self),
                  let device = try? container.decode(String.self, forKey: .device),
                  let matchCount = try? container.decode(Int.self, forKey: .matchCount) else {
                count = nil
                return
            }
            count = DeviceCount(device: device, matchCount: matchCount,
                                countedByPerson: try? container.decodeIfPresent(Bool.self, forKey: .countedByPerson))
        }
    }

    /// `device`'s own count, if the mark holds one.
    ///
    /// - Parameter device: The name the device goes by.
    /// - Returns: Its count, or `nil`.
    public func count(of device: String) -> DeviceCount? {
        deviceCounts?.first { $0.device == device }
    }

    /// The most devices' counts a mark keeps (#2264, the owner's answer 627). Each reinstall of the app is a new device,
    /// and a count stays until the search is next run, so without a limit a search never run again would keep one for
    /// every device that ever looked at it.
    static let deviceCountLimit = 10

    /// Keeps `matchCount` as `device`'s own count, in place of any it had, after every other device's. The list runs
    /// from the count taken longest ago, which goes when another device's would make the list longer than
    /// ``deviceCountLimit``. Its device, if it comes back, takes a new count and shows nothing new that time.
    ///
    /// - Parameters:
    ///   - matchCount: What the search found on the device.
    ///   - byPerson: Whether that counts a person found among the index's people.
    ///   - device: The name the device goes by.
    mutating func keep(_ matchCount: Int, byPerson: Bool, of device: String) {
        var counts = (deviceCounts ?? []).filter { $0.device != device }
        counts.append(DeviceCount(device: device, matchCount: matchCount, countedByPerson: byPerson ? true : nil))
        deviceCounts = Array(counts.suffix(Self.deviceCountLimit))
    }
}

// MARK: - The stored mark

extension SavedSearchFreshness {

    /// The mark a run of a saved search writes: `date`, the run's match count, and the device's
    /// indexed-volume count.
    ///
    /// A `nil` count, from a hand-off site that never learns it (the sidebar shortcuts), still
    /// advances `lastRunAt`, and the baseline is CLEARED, not kept: the user just saw the current
    /// results, so the old baseline would keep claiming "+N" about results already seen.
    /// ``evaluation(currentCount:byPerson:device:)`` backfills a nil baseline with the current count (showing no
    /// badge for that cycle).
    ///
    /// The mark holds no other device's count (#2264): the run's results were just seen, so every other device takes
    /// its own count afresh the next time it looks, and shows nothing new that time.
    ///
    /// - Parameters:
    ///   - date: When the search ran.
    ///   - matchCount: The exact count the run reported, or `nil` when the site never learns it.
    ///   - indexedVolumeCount: How many volumes the device had indexed.
    ///   - byPerson: Whether the count is of a person found among the index's people (``countedByPerson``).
    ///   - device: The name the device that ran it goes by, whose own count the mark keeps; `nil` for a host that names
    ///     no device.
    /// - Returns: The mark to store.
    public static func run(at date: Date, matchCount: Int?, indexedVolumeCount: Int?,
                           byPerson: Bool = false, device: String? = nil) -> SavedSearchFreshness {
        var mark = SavedSearchFreshness(lastRunAt: date,
                                        matchCountAtLastRun: matchCount,
                                        indexedVolumeCountAtLastRun: indexedVolumeCount,
                                        countedByPerson: byPerson ? true : nil)
        if let device, let matchCount {
            mark.keep(matchCount, byPerson: byPerson, of: device)
        }
        return mark
    }

    /// The mark as the record stores it (`SavedSearch.freshnessData`): JSON from a plain
    /// `JSONEncoder`, a date as seconds since 2001 and a field with no value left out, or `nil` if
    /// encoding fails, which leaves the record with no watermark, as before.
    public var encoded: Data? {
        try? JSONEncoder().encode(self)
    }

    /// The mark a stored blob holds, or `nil` when none was ever recorded or the blob does not
    /// parse — which surfaces read as "never run", showing no badge rather than a fake zero.
    ///
    /// - Parameter data: The record's `freshnessData`.
    /// - Returns: The mark, or `nil`.
    public static func decoded(from data: Data?) -> SavedSearchFreshness? {
        guard let data else { return nil }
        return try? JSONDecoder().decode(SavedSearchFreshness.self, from: data)
    }
}

// MARK: - "+N since last run"

extension SavedSearchFreshness {

    /// What one evaluation of a saved search's mark shows (W-5 / #266).
    ///
    /// ## The verdict is a count, not a guess
    /// The delta is `searchCount(now) − matchCountAtLastRun` — both EXACT, uncapped counts
    /// (`SearchService.searchCount` runs the same match expressions and filters as the search
    /// itself), which is what makes the "+N since last run" caption safe to print. There is no
    /// result-cap floor anywhere in the arithmetic.
    public enum Evaluation: Equatable, Sendable {
        /// No badge: never run, no count, nothing new, or fewer results than the baseline.
        case noBadge
        /// "+N since last run": how many results the search has gained.
        case newResults(Int)
        /// No badge this cycle, and a baseline to keep: the host stores this mark, which holds the
        /// current count with `lastRunAt` unchanged — a backfill, not a run.
        case backfill(SavedSearchFreshness)
    }

    /// Whether an evaluation counts this search at all: only once a run has stamped its time. A
    /// baseline that never existed cannot have grown, so the host need not take a count.
    public var hasRun: Bool { lastRunAt != nil }

    /// Evaluates the mark against the saved search's count now, taken by the host of the saved
    /// search's own parameters — not of a run that put rows on screen, which can be another search
    /// (`SearchParameters.runningInside(workingCorpus:)`).
    ///
    /// ## What yields no badge, and why
    /// - **Never run** (no `lastRunAt`): nothing is invented.
    /// - **No count** (the count failed, or the host has no index yet).
    /// - **Run without a count** (a sidebar hand-off stamped `lastRunAt` with a nil baseline): the
    ///   evaluation BACKFILLS the baseline with the current count and shows no badge this cycle.
    ///   The next evaluation has a baseline to compare against.
    /// - **Counted the other way** (``countedByPerson``): backfilled in the same way. A search for Adenauer saved by one
    ///   volume's id found 154 documents in 1.1 and finds 873 by the person, and none of the other 719 is new.
    /// - **A negative delta** (results went away — a volume was removed, the index rebuilt
    ///   smaller): results the user has already seen disappearing is not news the NEW capsule
    ///   should claim. No badge; the baseline stays until the search is actually re-run.
    ///
    /// ## On a device that the host names (#2264)
    /// The baseline is that device's own count, ``count(of:)``, never the run's, which can be another device's count of
    /// other volumes. A device with no count of its own since the last run, or one counted the other way, is BACKFILLED
    /// as above: the mark keeps its count, and shows no badge this cycle. The run's three values stay for FRUS Explorer
    /// 1.0 and 1.1, which read them alone; a nil baseline among them is filled in as well, since 1.0 and 1.1 backfill it
    /// themselves, and their mark keeps no device's count.
    ///
    /// - Parameters:
    ///   - currentCount: The saved search's exact count now, or `nil` when there is none.
    ///   - byPerson: Whether that count is of a person found among the index's people.
    ///   - device: The name the device that counted goes by, or `nil` for a host that names no device, whose baseline
    ///     is the run's count.
    /// - Returns: The evaluation.
    public func evaluation(currentCount: Int?, byPerson: Bool = false, device: String? = nil) -> Evaluation {
        guard hasRun, let current = currentCount else { return .noBadge }
        guard let device else {
            guard let baseline = matchCountAtLastRun, (countedByPerson ?? false) == byPerson else {
                var mark = self
                mark.matchCountAtLastRun = current
                mark.countedByPerson = byPerson ? true : nil
                return .backfill(mark)
            }
            return Self.verdict(current: current, baseline: baseline).map(Evaluation.newResults) ?? .noBadge
        }
        guard let own = count(of: device), (own.countedByPerson ?? false) == byPerson else {
            var mark = self
            mark.keep(current, byPerson: byPerson, of: device)
            if mark.matchCountAtLastRun == nil {
                mark.matchCountAtLastRun = current
                mark.countedByPerson = byPerson ? true : nil
            }
            return .backfill(mark)
        }
        return Self.verdict(current: current, baseline: own.matchCount).map(Evaluation.newResults) ?? .noBadge
    }

    /// The verdict arithmetic, factored out so it is testable without a live index:
    /// the positive growth since the baseline, or `nil` for "no badge" (nothing new, or
    /// results went AWAY — a shrunken index is not news the NEW capsule should claim).
    public static func verdict(current: Int, baseline: Int) -> Int? {
        let delta = current - baseline
        return delta > 0 ? delta : nil
    }
}
