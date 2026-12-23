// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - SemanticMapCopy

/// The semantic map's and Browse's clusters' sentences that hold a count, a day or a volume's name, or that two views
/// share, kept off the views so that a test reads them (row L176, the owner's answer 831).
///
/// The words a saved figure or table prints are the kit's (`SemanticMapExport`, `SeriesMapsExport`), and the screen takes
/// them from there where it says the same thing.
///
/// Version history:
///   1.0 — 2026-12-23: row L176
enum SemanticMapCopy {

    // MARK: - A page with no point

    /// A title and the sentences under it.
    struct Message: Equatable {
        /// The title.
        let title: String
        /// The sentences under it.
        let detail: String
    }

    /// What the map says to a reader who came from a page it has no point for.
    ///
    /// It said that chapter openers and front matter weren't there when the map was built, "so" the volume had no point to
    /// show, for any page: a document published after the map was made and one in a volume the reader added have none
    /// either, and the volume's own documents are all on the map. So the reason is the day the map was made, and what it
    /// holds a point for.
    ///
    /// - Parameters:
    ///   - stamp: The day the map's file was made (`SemanticMapArtifacts.MapIndex.generated`), or `nil` before it is read.
    ///   - locale: The locale that writes the day.
    /// - Returns: The message.
    static func noPoint(mapMadeOn stamp: String?, locale: Locale = .autoupdatingCurrent) -> Message {
        let day = stamp.flatMap { AnalyticsProvenance.dayText(ofStamp: $0, locale: locale) }
        let holds = day.map {
            String(format: String(localized: "semanticMap.reveal.noPoint.asOf %@",
                                  defaultValue: "The map has a point for each document in the series as of %@."), $0)
        } ?? String(localized: "semanticMap.reveal.noPoint.whenMade",
                    defaultValue: "The map has a point for each document in the series when it was made.")
        return Message(
            title: String(localized: "semanticMap.reveal.noPoint.title", defaultValue: "This page has no point on the map"),
            detail: holds + " " + String(
                localized: "semanticMap.reveal.noPoint.others",
                defaultValue: "Front matter, chapter openings, and other pages that aren’t documents have none."))
    }

    // MARK: - A capture cut short

    /// What a region's card adds once a region of more than 15,000 documents is saved: where the corpus stops. A capture
    /// takes documents in order by volume, so "the first" are those of the earliest volumes, and nothing said so.
    ///
    /// - Parameters:
    ///   - capture: What was saved.
    ///   - volumeName: A volume's name (`ReaderCopy.volumeName(_:entry:)`), from its id.
    /// - Returns: The sentences.
    static func regionCutShort(_ capture: SemanticMapPicking.LassoResult, volumeName: (String) -> String) -> String {
        cutShort(String(localized: "semanticMap.region.saved.cutShort %@ %@ %@",
                        defaultValue: "It has the first %1$@ of the region’s %2$@ documents, in order by volume, so it stops in %3$@. A working corpus can hold no more."),
                 capture, volumeName: volumeName)
    }

    /// What a lasso's card says before a selection of more than 15,000 documents is saved.
    static func lassoCutShort(_ capture: SemanticMapPicking.LassoResult, volumeName: (String) -> String) -> String {
        cutShort(String(localized: "semanticMap.lasso.cutShort %@ %@ %@",
                        defaultValue: "A working corpus can hold %1$@ documents. This one would have the first %1$@ of these %2$@, in order by volume, and stop in %3$@."),
                 capture, volumeName: volumeName)
    }

    /// What a cluster's page in Browse says once the cluster is saved: its corpus's name, and, for a cluster of more than
    /// 15,000 documents, where the corpus stops.
    ///
    /// - Parameters:
    ///   - name: The corpus's name.
    ///   - capture: What was saved.
    ///   - volumeName: A volume's name, from its id.
    /// - Returns: The sentences.
    static func clusterSaved(_ name: String, capture: SemanticMapPicking.LassoResult,
                             volumeName: (String) -> String) -> String {
        // The period goes inside the name's closing mark (the owner's answer 728).
        let saved = SemanticMapPlateScope.insideQuotes(String(localized: "browser.clusters.saved",
                                                              defaultValue: "Saved “\(name)”."))
        guard capture.isTruncated else { return saved }
        return saved + " " + cutShort(
            String(localized: "browser.clusters.saved.cutShort %@ %@ %@",
                   defaultValue: "It has the first %1$@ of the cluster’s %2$@ documents, in order by volume, so it stops in %3$@. A working corpus can hold no more."),
            capture, volumeName: volumeName)
    }

    /// A sentence of a capture's count, its whole and the volume it stops in, which is its last document's.
    private static func cutShort(_ format: String, _ capture: SemanticMapPicking.LassoResult,
                                 volumeName: (String) -> String) -> String {
        let volumeID = capture.documentKeys.last.flatMap { $0.split(separator: "/", maxSplits: 1).first }.map(String.init) ?? ""
        let sentence = String(format: format, capture.documentKeys.count.formatted(), capture.total.formatted(),
                              volumeName(volumeID))
        // A volume whose name ends in a period takes no second one.
        return sentence.replacingOccurrences(of: ".. ", with: ". ").replacingOccurrences(of: "..", with: ".")
    }

    // MARK: - A map that can't be drawn

    /// The title over any of the maps where it can't be drawn.
    static var unavailableTitle: String {
        String(localized: "semanticMap.unavailable", defaultValue: "Map Unavailable")
    }

    /// What to do where a map's bundled file can't be read, in the words the owner approved for Browse's pages (answer
    /// 820). There were six sentences, three a map, about builds, releases and vectors.
    static var unreadable: String {
        String(localized: "semanticMap.unreadable",
               defaultValue: "The app couldn’t read its data for this map. Quit the app and open it again. If the map still doesn’t load, check for an update to the app.")
    }

    /// What to do where Browse's clusters can't be read, on the list and on a cluster's page: the owner's words (answer
    /// 820). The page of a cluster said that its data "could not be loaded", and the list had a second sentence, on
    /// releases, for a file that belongs to another map.
    static var clustersUnreadable: String {
        String(localized: "browser.clusters.missing",
               defaultValue: "The app couldn’t read its data on semantic clusters. Quit the app and open it again. If this page still doesn’t load, check for an update to the app.")
    }

    /// Where the device has no graphics the maps can be drawn with.
    static var cannotDraw: String {
        String(localized: "semanticMap.noMetal", defaultValue: "This device can’t draw the map.")
    }
}

// MARK: - SemanticMapNearest

/// Why a point's card lists no nearest documents, and when to look again (row L176, the owner's answer 831).
///
/// The list compares match files: the chosen document's, and those of the indexed volumes nearest to it. The card said
/// that the volume itself had to be downloaded, or that its files "may still be downloading", whichever of its files was
/// missing and whether or not anything was on its way; and it asked once for each point, so the list stayed empty when
/// the files came.
///
/// Version history:
///   1.0 — 2026-12-23: row L176
enum SemanticMapNearest {

    /// Why the list has nothing in it.
    enum Absence: Equatable {
        /// No volume is indexed on this device, and the list compares those that are.
        case nothingIndexed
        /// Match files the list needs are on their way.
        case downloading
        /// Match files the list needs aren't here, and none is on its way: offline, Download With Volumes off, a download
        /// that failed, or a build without the files' list.
        case filesMissing
    }

    /// The match files one look asked for, in the order it did.
    @MainActor
    final class Requests {
        /// The volumes whose file was wanted and wasn't here.
        private(set) var volumes: [String] = []
        /// Takes a request.
        func add(_ volumeID: String) { volumes.append(volumeID) }
    }

    /// Why a look found nothing.
    ///
    /// - Parameters:
    ///   - indexedVolumes: How many volumes are indexed on this device.
    ///   - wanted: The volumes whose match file the look wanted and didn't find.
    ///   - underWay: Those of them whose file is on its way.
    /// - Returns: The reason, or `nil` where none of the three is so: every file was here, and no indexed volume is on the
    ///   map, as where the reader has only volumes of their own.
    static func absence(indexedVolumes: Int, wanted: [String], underWay: Set<String>) -> Absence? {
        if indexedVolumes == 0 { return .nothingIndexed }
        guard !wanted.isEmpty else { return nil }
        return underWay.isEmpty ? .filesMissing : .downloading
    }

    /// What the card says in place of the list. Markdown: the last names a section of Settings in bold.
    static func text(_ absence: Absence) -> String {
        switch absence {
        case .nothingIndexed:
            String(localized: "semanticMap.nearest.nothingIndexed",
                   defaultValue: "This list compares the volumes you’ve indexed, and there are none on this device yet.")
        case .downloading:
            String(localized: "semanticMap.nearest.downloading",
                   defaultValue: "The match files this list needs are downloading. It will appear here when they arrive.")
        case .filesMissing:
            String(localized: "semanticMap.nearest.filesMissing",
                   defaultValue: "This list needs match files that aren’t on this device. You can download them under **Match Files**, in Settings → Volumes & Storage.")
        }
    }

    /// Whether to look again now that a match file or an indexed volume may have come.
    ///
    /// An empty list looks again as soon as one of the files it waits for is here, or can't come. A list with something in
    /// it waits until every file it asked for has come or failed, and looks once more, so that its rows don't move under
    /// the reader's finger with each file.
    ///
    /// - Parameters:
    ///   - isEmpty: Whether the list has nothing in it.
    ///   - absence: What the card says in its place.
    ///   - awaited: The volumes whose file the last look left on its way.
    ///   - here: The volumes whose file is on this device now.
    ///   - failed: The volumes whose download failed.
    /// - Returns: Whether to look again.
    static func looksAgain(isEmpty: Bool, absence: Absence?, awaited: Set<String>, here: Set<String>,
                           failed: Set<String>) -> Bool {
        let settled = awaited.filter { here.contains($0) || failed.contains($0) }
        guard isEmpty else { return !awaited.isEmpty && settled.count == awaited.count }
        // Nothing is on its way, so what has changed is what the list was short of.
        guard absence == .downloading else { return true }
        return !settled.isEmpty
    }
}
