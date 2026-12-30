// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

import Foundation

// MARK: - OnboardingCopy

/// The first run's words: the welcome, the choice of what to download with each choice's caption, and the Ready step
/// (row Copy-6m).
///
/// Verbatim from the design hand-off (4a/4b/4c), as `OnboardingView` carried them; the view reads them here, and keeps
/// its buttons' and its segments' labels.
///
/// Version history:
///   1.0 — 2026-12-09 (row Copy-6m): moved into FRUSCoreKit word for word from `OnboardingView`, with the Ready step's
///         choice of sentence (`readyBody(nothingDownloading:)`) and the subseries sheet's count
///         (``subseriesVolumeCount(_:)``)
///   1.1 — L135 (#2240): a third Ready sentence, ``readyBodyHeld``, for a finish that queued nothing on a device that
///         already holds volumes, where the line about volumes that will download was shown; the choice reads both
///         facts (``readyBody(hasVolumes:hasQueuedDownloads:)``), where it read one flag
public enum OnboardingCopy {

    public static let welcomeTitle = String(localized: "onboarding.welcome.title",
        defaultValue: "Welcome to FRUS Explorer")
    public static let welcomeBody = String(localized: "onboarding.welcome.body",
        defaultValue: "The official documentary record of U.S. foreign policy since 1861, searchable and enriched on your device.")

    public static let scopeTitle = String(localized: "onboarding.scope.title",
        defaultValue: "What would you like to download?")
    /// The whole-series caption, with the count read from the bundled manifest.
    ///
    /// R-3 (New-Volume-Release-Plan §7.1): this was the one `552` literal that stayed *true* after
    /// a 553rd volume — the `+` made it a floor — and it is the model for the other eight. Deriving
    /// it makes the floor exact instead of merely honest. The `+` stays because the Office can have published a volume
    /// the app hasn't heard of: the first run may finish before GitHub's listing is read, or with no network.
    ///
    /// L20 (#1920, HCD-1): the caption also gives what the series takes on the device once it is
    /// indexed, since Continue starts the whole download from here. **About 7 GB** is measured, not
    /// estimated: two full libraries at index version 74, kept from the retake sittings (an iPad Pro
    /// 13-inch simulator's and the Mac check copy's), each held 3.34 GB of volume XML, 0.14 GB of
    /// figure images, 0.16 GB of match files and a 3.57 GB index (2.88 GB as first built; a re-index
    /// leaves the rest as free pages until Compact Database), 6.5 to 7.2 GB in all (2026-11-16).
    /// The review proposed 13 GB from the storage hub's figures of 2026-05-31, when the index was
    /// 8.8 to 10.1 GB; the owner chose the measured figure, with the hub's brought to it. Its last sentence gives the
    /// reason to choose it that the reader can check (row *1.1's copy pass*, answer 401).
    ///
    /// - Parameter volumeCount: The volumes the app's catalogue lists (`ManifestStore.catalogueEntries.count`).
    public static func captionCorpus(volumeCount: Int, locale: Locale = .autoupdatingCurrent) -> String {
        String(format: String(localized: "onboarding.scope.caption.corpus.v3 %@",
                              defaultValue: "%@+ volumes · about 3.5 GB to download and 7 GB once indexed. The entire series, fully offline. Recommended, so that Search reads every volume."),
               volumeCount.formatted(.number.locale(locale)))
    }
    /// What a subseries holds, with a period as the catalogue's list under it writes one (row *1.1's copy pass*, answer
    /// 402).
    public static let captionSubseries = String(localized: "onboarding.scope.caption.subseries",
        defaultValue: "The volumes for one period, such as 1961-63. Recommended if you want to start smaller.")
    public static let captionVolume = String(localized: "onboarding.scope.caption.volume",
        defaultValue: "One volume to explore, typically a few MB.")

    public static let readyTitle = String(localized: "onboarding.ready.title",
        defaultValue: "You’re all set")
    public static let readyBody = String(localized: "onboarding.ready.body",
        defaultValue: "Your volumes will download and index automatically. You can start searching in minutes. If you don’t have a project yet, one named \u{201C}My Research\u{201D} is ready.")

    /// The Ready step's copy when nothing is being downloaded.
    ///
    /// The line above promises volumes are downloading and that searching can start in minutes. On a
    /// Skip — or any finish that enqueued nothing — both halves are false, and the reader would
    /// wait for a search that never arrives. What IS true is that the corpus is browsable and
    /// downloadable from inside the app, which is where Finish now lands them.
    public static let readyBodyEmpty = String(localized: "onboarding.ready.body.empty",
        defaultValue: "Nothing is downloading yet. Browse the corpus and add volumes whenever you like. If you don’t have a project yet, one named \u{201C}My Research\u{201D} is ready.")

    /// The Ready step's copy when nothing is being downloaded and the device already holds volumes (#2240, L135).
    ///
    /// A reader meets the first run again on a device that kept its library after Settings' Fix iCloud Sync, which
    /// leaves the volumes and the search index where they are. Skip there showed ``readyBody``, whose volumes that will
    /// download and searching that can start in minutes were both false; ``readyBodyEmpty``'s "Nothing is downloading
    /// yet" and its advice to add volumes would be false too, since the volumes are already there.
    public static let readyBodyHeld = String(localized: "onboarding.ready.body.held",
        defaultValue: "Nothing new is downloading. You can search the volumes already on this device. If you don’t have a project yet, one named \u{201C}My Research\u{201D} is ready.")

    /// What happens to the reader's choice while the device is offline: the download manager keeps it and starts it
    /// when the device is back online (`DownloadManager.resumeQueuedDownloads()`; row *1.1's copy pass*, answer 403).
    public static let offlineBannerText = String(localized: "onboarding.offline.banner",
        defaultValue: "You’re offline. The volumes you choose will download once you’re back online.")

    /// The Ready step's sentence: ``readyBody`` when the finish queued volumes to download; when it queued nothing (a
    /// Skip among them), ``readyBodyHeld`` on a device that already holds volumes and ``readyBodyEmpty`` on one that
    /// holds none.
    ///
    /// Until L135 the choice read one flag, whether the finish would leave the reader with nothing to read, so a Skip on
    /// a device that held volumes was told its volumes would download (#2240).
    ///
    /// - Parameters:
    ///   - hasVolumes: Whether the device holds downloaded volumes.
    ///   - hasQueuedDownloads: Whether the finish queued volumes to download.
    /// - Returns: The sentence.
    public static func readyBody(hasVolumes: Bool, hasQueuedDownloads: Bool) -> String {
        if hasQueuedDownloads { return readyBody }
        return hasVolumes ? readyBodyHeld : readyBodyEmpty
    }

    /// A row's detail in the subseries sheet: how many volumes an era contains.
    ///
    /// - Parameter count: The era's volumes.
    /// - Returns: The detail.
    public static func subseriesVolumeCount(_ count: Int, locale: Locale = .autoupdatingCurrent) -> String {
        CountCopy.volumes(count, locale: locale)
    }
}
