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
/// short (L132, #2230).
///
/// The page reads the four from `AppState` (`downloadQueue`, `isVolumeDownloaded(_:)`,
/// `isVolumeIndexed(_:)` and `interruptedVolumeIds`), each of which changes whichever window changes the
/// library, and goes where ``CorpusVolumePageFollow/follow(from:to:in:)`` says when they change. Until
/// L132 the page asked the disk and the index as it drew and heard only its own download and the end of
/// an indexing pass, so a volume removed, downloaded or indexed from another window left it as it was.
///
/// Compiled on both platforms, though only the Mac's page reads it, so that the unit target, which runs
/// on iOS, tests the rule.
///
/// Version history:
///   1.0 — L132 (#2230): initial implementation
struct CorpusVolumePresence: Equatable, Sendable {
    /// The volume's download is waiting or under way.
    var isQueued: Bool
    /// The volume's file is on this device.
    var isDownloaded: Bool
    /// The search index holds the volume's documents.
    var isIndexed: Bool
    /// An indexing pass over the volume was cut short.
    var isInterrupted: Bool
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
enum CorpusVolumePageFollow: Equatable, Sendable {
    /// Nothing changes on the page.
    case nothing
    /// A download has just brought the file: the page waits for the indexing the app starts after every
    /// download, as it does after its own Download Volume.
    case awaitIndexing
    /// The page opens the volume again, as it does when it appears.
    case reopen
    /// The index has just taken in the volume whose contents show: the page reads them again, so that each
    /// section lists its documents.
    case reloadContents

    /// Where the page goes when its volume's presence changes from `old` to `new` while the page is in
    /// `phase`.
    ///
    /// - The download prompt, and "Downloading…", wait for the indexing when a download the queue held
    ///   brings the file and lets the volume go, since the app indexes a volume after every download. They
    ///   open the volume instead when the index already holds it, and when its file arrives with no
    ///   download behind it: put back, or already here when Download Volume asked for it, where no
    ///   indexing follows. A download another window starts needs no step on the prompt, which draws
    ///   "Downloading…" while the queue holds the volume, as iOS's page does. A failed download is for the
    ///   page's `downloadFailures` observer, since a failed attempt also leaves the queue while it waits
    ///   to retry.
    /// - The indexing phase is the page's own pass, or one it waits for, and follows
    ///   `currentIndexingProgress` to the contents.
    /// - The contents, the loading line and the error open the volume again when its file arrives or
    ///   goes, and read the contents again when the index has just taken the volume in.
    static func follow(from old: CorpusVolumePresence, to new: CorpusVolumePresence,
                       in phase: CorpusVolumePagePhase) -> CorpusVolumePageFollow {
        guard old != new else { return .nothing }
        switch phase {
        case .notDownloaded, .downloading:
            guard new.isDownloaded, !new.isQueued else { return .nothing }
            return old.isQueued && !new.isIndexed ? .awaitIndexing : .reopen
        case .indexing:
            return .nothing
        case .loadingStructure, .ready, .error:
            if old.isDownloaded != new.isDownloaded { return .reopen }
            return new.isIndexed && !old.isIndexed ? .reloadContents : .nothing
        }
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
