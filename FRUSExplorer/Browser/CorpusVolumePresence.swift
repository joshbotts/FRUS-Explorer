// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - CorpusVolumePresence

/// Where a volume stands on this device, as the Mac Corpus Browser's volume page reads it: whether its
/// download is queued, its file is here, the search index holds it, and an indexing pass over it was cut
/// short (L132, #2230); how many passes over it have finished, and how many of its downloads have been
/// cancelled, since launch (L162, #2312, #2313); and whether its last download failed (L186, #2378).
///
/// The page reads them from `AppState` (`downloadQueue`, `isVolumeDownloaded(_:)`, `isVolumeIndexed(_:)`,
/// `interruptedVolumeIds`, `finishedIndexingPasses`, `cancelledDownloads` and `downloadFailures`), each of which changes
/// whichever window changes the library, and goes where ``CorpusVolumePageFollow/follow(from:to:in:)`` says
/// when they change. Until L132 the page asked the disk and the index as it drew and heard only its own
/// download and the end of an indexing pass, so a volume removed, downloaded or indexed from another window
/// left it as it was. Until L162 it had the first four, which an update in place leaves as they were, and
/// which a cancelled download leaves as a failed attempt waiting to retry does.
///
/// Compiled on both platforms, though only the Mac's page reads it, so that the unit target, which runs
/// on iOS, tests the rule.
///
/// Version history:
///   1.0 — L132 (#2230): initial implementation
///   1.1 — L162 (#2312, #2313): `finishedPasses` and `cancelledDownloads`, and the volume they are counted for
///   1.2 — L186 (#2378): `hasFailedDownload`
struct CorpusVolumePresence: Equatable, Sendable {
    /// The volume. The window can put another volume in the page's place, whose counts are its own.
    var volumeId: String
    /// The volume's download is waiting or under way.
    var isQueued: Bool
    /// The volume's file is on this device.
    var isDownloaded: Bool
    /// The search index holds the volume's documents.
    var isIndexed: Bool
    /// An indexing pass over the volume was cut short.
    var isInterrupted: Bool
    /// How many indexing passes over the volume have finished since launch: all that moves here when an
    /// update in place has been read.
    var finishedPasses: Int
    /// How many of the volume's downloads have been cancelled since launch. The queue lets a volume go for a
    /// cancel, and for a failed attempt while it waits to retry; this moves for the first alone.
    var cancelledDownloads: Int
    /// The volume's last download failed, with its retries spent. The queue lets a volume go for each failed attempt, and
    /// this is set at the last, until the volume is queued again.
    var hasFailedDownload = false
}

extension CorpusVolumePresence {
    /// Where `volumeId` stands now, as `appState` has it. A view that reads it is drawn again when any of its
    /// facts changes, whichever window changed it.
    @MainActor
    init(of volumeId: String, in appState: AppState) {
        self.init(volumeId: volumeId,
                  isQueued: appState.downloadQueue.contains(volumeId),
                  isDownloaded: appState.isVolumeDownloaded(volumeId),
                  isIndexed: appState.isVolumeIndexed(volumeId),
                  isInterrupted: appState.interruptedVolumeIds.contains(volumeId),
                  finishedPasses: appState.finishedIndexingPasses[volumeId, default: 0],
                  cancelledDownloads: appState.cancelledDownloads[volumeId, default: 0],
                  hasFailedDownload: appState.downloadFailures[volumeId] != nil)
    }
}

// MARK: - VolumeRemovedCopy

/// What the page of a volume, and the page of one of its sections, say once the volume has been removed and the app
/// can't download it: a volume the reader added from their own file (L162, the owner's answer 738). Browse on iPhone
/// and iPad and the Mac's Corpus Browser draw the same words, with no button.
///
/// Until L162 Browse offered Download Volume for such a volume, which waited on "Downloading…" for good, and the
/// Mac's page went blank.
///
/// Version history:
///   1.0 — L162 (the owner's answer 738): initial implementation
enum VolumeRemovedCopy {
    /// The heading.
    static let title = String(localized: "browser.volume.removed", defaultValue: "Volume Removed")
    /// The sentence under it.
    static let detail = String(localized: "browser.volume.removed.detail",
                               defaultValue: "You added this volume from your own file, so the app can’t download it. To read it again, add that file in Settings → Volumes & Storage.")
    /// The symbol both platforms draw beside the heading.
    static let symbol = "book.closed"
}

extension ManifestStore {
    /// The entry to download `volumeId` by, or `nil` when the app has no address for it, which is what
    /// ``VolumeRemovedCopy`` is for: a volume the reader added from their own file.
    ///
    /// The catalogue's own entry is asked for after the entry the app lists. A volume the Office has taken out of its
    /// repository is listed as one of the reader's own once its file is here, with no address, though the reader
    /// downloaded it (``refreshLocalEntries(volumesDirectory:)``). Its page goes on offering the download, which then
    /// says that it failed.
    ///
    /// - Parameter volumeId: The volume.
    /// - Returns: An entry with an address, or `nil`.
    func downloadableEntry(forVolumeId volumeId: String) -> VolumeManifestEntry? {
        if let listed = entry(forVolumeId: volumeId), listed.downloadUrl != nil { return listed }
        return citableEntries.first { $0.volumeId == volumeId && $0.downloadUrl != nil }
    }
}

// MARK: - CorpusVolumePagePhase

/// The Mac volume page's phase as ``CorpusVolumePageFollow`` reads it: the page's own phase without the
/// volume structure or the message its cases carry.
///
/// Version history:
///   1.0 — L132 (#2230): initial implementation
enum CorpusVolumePagePhase: Equatable, Sendable {
    /// The download prompt.
    case notDownloaded
    /// "Downloading…", after the page's own Download Volume.
    case downloading
    /// The indexing progress, or the summary card after it.
    case indexing
    /// "Loading contents…".
    case loadingStructure
    /// The volume's contents.
    case ready
    /// A volume whose contents could not be read.
    case error
}

// MARK: - CorpusVolumePageFollow

/// What the Mac volume page does when where its volume stands changes (L132, #2230).
///
/// The page also records, in every phase, whether the index holds the volume and whether a pass over it was
/// cut short, for the banner over its contents. Until L132 nothing recorded it after the page's own
/// Download Volume and the indexing that follows, so Continue on the summary card led to contents under
/// *Not Indexed Yet*.
///
/// Version history:
///   1.0 — L132 (#2230): initial implementation
///   1.1 — L162: an update the index has taken in is read again (#2312), and a cancelled download takes the
///          page off "Downloading…" (#2313)
///   1.2 — row L172 (the owner's answer 857): ``afterAPass(over:onPageOf:withCardUp:)``, which keeps the page's card up
///          when another volume finishes
///   1.3 — L186 (#2378): an update that fails takes the page off "Preparing…", back to the contents of the file here, where
///          the page of a volume never indexed waited for a pass that wasn't coming
enum CorpusVolumePageFollow: Equatable, Sendable {
    /// Nothing changes on the page.
    case nothing
    /// A download has just brought the file: the page waits for the indexing the app starts after every
    /// download, as it does after its own Download Volume.
    case awaitIndexing
    /// The page opens the volume again, as it does when it appears.
    case reopen
    /// The index has just taken in the volume whose contents show, or an update to it: the page reads them
    /// again, so that they are the file's and each section lists its documents.
    case reloadContents

    /// Where the page goes when its volume's presence changes from `old` to `new` while the page is in
    /// `phase`.
    ///
    /// - The download prompt, and "Downloading…", wait for the indexing when a download the queue held
    ///   brings the file and lets the volume go, since the app indexes a volume after every download. They
    ///   open the volume instead when the index already holds it, and when its file arrives with no
    ///   download behind it: put back, or already here when Download Volume asked for it, where no
    ///   indexing follows. A download another window starts needs no step on the prompt, which draws
    ///   "Downloading…" while the queue holds the volume, as iOS's page does. The failed download of a volume that
    ///   isn't here is for the page's `downloadFailures` observer, since a failed attempt also leaves the queue while it
    ///   waits to retry. A failed update leaves the file it was to replace, and opens that (#2378).
    /// - "Downloading…" opens the volume again when its download is cancelled (#2313): at the prompt, or,
    ///   where the download was an update's, at the contents of the file already here. The queue may be heard
    ///   to let the volume go before the cancel is, and alone it says nothing, since a retry may be coming.
    /// - The indexing phase is the page's own pass, or one it waits for, and follows
    ///   `currentIndexingProgress` to the contents. A cancel opens the volume again there too, and so does a download
    ///   that has failed for good (#2378), unless the index holds it: the page took an update's download for landed when
    ///   the queue let the volume go, since the file was here all along, and no pass is coming.
    /// - The contents, the loading line and the error open the volume again when its file arrives or
    ///   goes, and read the contents again when a pass over the volume has finished, its first or one after
    ///   an update (#2312).
    /// - Another volume in the page's place is for the page's own task to open. Its presence differs from
    ///   the last volume's, and says nothing of what has happened to either.
    static func follow(from old: CorpusVolumePresence, to new: CorpusVolumePresence,
                       in phase: CorpusVolumePagePhase) -> CorpusVolumePageFollow {
        guard old.volumeId == new.volumeId, old != new else { return .nothing }
        let wasCancelled = new.cancelledDownloads != old.cancelledDownloads
        let hasJustFailed = new.hasFailedDownload && !old.hasFailedDownload
        switch phase {
        case .notDownloaded, .downloading:
            if phase == .downloading, wasCancelled { return .reopen }
            guard new.isDownloaded, !new.isQueued else { return .nothing }
            return old.isQueued && !new.isIndexed && !new.hasFailedDownload ? .awaitIndexing : .reopen
        case .indexing:
            return (wasCancelled || hasJustFailed) && !new.isIndexed ? .reopen : .nothing
        case .loadingStructure, .ready, .error:
            if old.isDownloaded != new.isDownloaded { return .reopen }
            let wasRead = new.finishedPasses != old.finishedPasses || !old.isIndexed
            return new.isIndexed && wasRead ? .reloadContents : .nothing
        }
    }

    /// What the page does when an indexing pass ends while it is in its indexing phase.
    enum PassEnd: Equatable, Sendable {
        /// The pass was over the page's volume: its summary card comes up.
        case showCard
        /// It was over another, or gave no figures, and the page has no card up: it shows its volume's contents.
        case loadContents
        /// The page's card is up. It loads the contents itself when it goes.
        case nothing
    }

    /// What the page does when a pass ends while it is in its indexing phase, which it stays in while its card is up.
    ///
    /// The app keeps the figures of one volume at a time, the last to finish. So a second volume that finishes within the
    /// card's six seconds reads as a pass that was not the page's, and until row L172 the page loaded its contents then,
    /// which took the card away.
    ///
    /// - Parameters:
    ///   - finished: The volume whose figures the app holds, or `nil` where it holds none.
    ///   - volumeId: The page's own volume.
    ///   - hasCard: Whether the page's card is up.
    /// - Returns: What the page does.
    static func afterAPass(over finished: String?, onPageOf volumeId: String, withCardUp hasCard: Bool) -> PassEnd {
        if finished == volumeId { return .showCard }
        return hasCard ? .nothing : .loadContents
    }

    /// Whether the page opens the volume again after asking for its download, because nothing is coming:
    /// the file is already here, put there from another window (#2230), or the volume was side-loaded and
    /// has no address to download from. The page waited on "Downloading…" for good in both cases until
    /// L132.
    static func reopensAfter(_ outcome: DownloadEnqueueOutcome) -> Bool {
        switch outcome {
        case .queued, .alreadyQueued: false
        case .alreadyDownloaded, .noCatalogueURL: true
        }
    }
}
