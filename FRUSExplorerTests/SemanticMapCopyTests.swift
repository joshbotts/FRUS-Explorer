// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
@testable import FRUSExplorer

// MARK: - SemanticMapCopyTests

/// The semantic map's and Browse's clusters' own sentences, with the values the owner read them with (row L176, the
/// owner's answer 831). The words are language pins (decision 9 of the plan of record from 2026-10-14): a good reason to
/// reword one is enough, with the test brought to the new text in the same change.
///
/// Version history:
///   1.0 — 2026-12-23: row L176
///   1.1 — 2026-12-29: row L189 — the names at a slice's two ends are made in one place, which measures them too
@Suite("The map says where a page has no point, where a capture stops, and why it can't be drawn (L176)")
struct SemanticMapCopyTests {

    /// A file's source, for the calls that only it makes.
    private static func source(_ path: String) throws -> String {
        try String(contentsOf: NaturalLanguageReadinessScanTests.repoRoot.appending(path: path), encoding: .utf8)
    }

    private static let map = "FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift"

    // MARK: - A page with no point

    @Test("A page with no point on the map is told what has one, as of the day the map's file was made")
    func noPoint() throws {
        let english = Locale(identifier: "en_US")
        let dated = SemanticMapCopy.noPoint(mapMadeOn: "2026-10-15", locale: english)
        #expect(dated == .init(
            title: "This page has no point on the map",
            detail: "The map has a point for each document in the series as of October 15, 2026. Front matter, chapter "
                + "openings, and other pages that aren’t documents have none."))
        #expect(SemanticMapCopy.noPoint(mapMadeOn: nil, locale: english).detail
            .hasPrefix("The map has a point for each document in the series when it was made. Front matter"))
        #expect(!dated.detail.contains("Volume"), "it names no volume: the volume's documents are all on the map")
    }

    // MARK: - A capture cut short

    /// The region *nanking shanghai chinese*, 37,899 documents in order by volume, whose 15,000th is in `frus1933v03`.
    private static func capture(kept: Int = 15_000, total: Int = 37_899, last: String = "frus1933v03/d12")
        -> SemanticMapPicking.LassoResult {
        SemanticMapPicking.LassoResult(documentKeys: Array(repeating: "frus1862/d1", count: kept - 1) + [last], total: total,
                                       regionNames: [])
    }

    /// The catalogue's name for a volume, as the views pass it.
    private static func name(_ volumeID: String) -> String {
        ["frus1933v03": "FRUS, 1933, vol. III", "frus1950v04": "FRUS, 1950, Central and Eastern Europe; The U.S.S.R."][volumeID] ?? volumeID
    }

    @Test("A corpus cut short names the volume it stops in, on a region's card, on a lasso's, and on a cluster's page")
    func capturesCutShort() {
        #expect(SemanticMapCopy.regionCutShort(Self.capture(), volumeName: Self.name)
            == "It has the first 15,000 of the region’s 37,899 documents, in order by volume, so it stops in FRUS, 1933, "
            + "vol. III. A working corpus can hold no more.")
        #expect(SemanticMapCopy.lassoCutShort(Self.capture(), volumeName: Self.name)
            == "A working corpus can hold 15,000 documents. This one would have the first 15,000 of these 37,899, in order by "
            + "volume, and stop in FRUS, 1933, vol. III.")
        let saved = SemanticMapCopy.clusterSaved("nanking shanghai chinese — Dec 22, 2026 at 9:41 AM", capture: Self.capture(),
                                                 volumeName: Self.name)
        #expect(saved == "Saved “nanking shanghai chinese — Dec 22, 2026 at 9:41 AM.” It has the first 15,000 of the cluster’s "
            + "37,899 documents, in order by volume, so it stops in FRUS, 1933, vol. III. A working corpus can hold no more.")
        // A whole cluster says that it is saved and no more.
        #expect(SemanticMapCopy.clusterSaved("salmon", capture: Self.capture(kept: 300, total: 300), volumeName: Self.name)
            == "Saved “salmon.”")
        // A volume whose name ends in a period takes no second one, in the middle of the text or at its end.
        let ussr = Self.capture(last: "frus1950v04/d1")
        #expect(SemanticMapCopy.regionCutShort(ussr, volumeName: Self.name).contains("The U.S.S.R. A working corpus"))
        #expect(SemanticMapCopy.lassoCutShort(ussr, volumeName: Self.name).hasSuffix("The U.S.S.R."))
        #expect(SemanticMapPicking.corpusCaptureLimit == 15_000)
    }

    // MARK: - The nearest documents

    @Test("With nothing to list, the card says which of three things is so")
    func nearestAbsence() {
        typealias Nearest = SemanticMapNearest
        #expect(Nearest.absence(indexedVolumes: 0, wanted: [], underWay: []) == .nothingIndexed)
        #expect(Nearest.absence(indexedVolumes: 0, wanted: ["a"], underWay: ["a"]) == .nothingIndexed,
                "with no volume indexed, no file helps")
        #expect(Nearest.absence(indexedVolumes: 3, wanted: ["a", "b"], underWay: ["b"]) == .downloading)
        #expect(Nearest.absence(indexedVolumes: 3, wanted: ["a"], underWay: []) == .filesMissing)
        // Every file was here and nothing was near: only volumes the map doesn't know are indexed.
        #expect(Nearest.absence(indexedVolumes: 1, wanted: [], underWay: []) == nil)
        #expect(Nearest.text(.nothingIndexed)
            == "This list compares the volumes you’ve indexed, and there are none on this device yet.")
        #expect(Nearest.text(.downloading)
            == "The match files this list needs are downloading. It will appear here when they arrive.")
        #expect(Nearest.text(.filesMissing)
            == "This list needs match files that aren’t on this device. You can download them under **Match Files**, in "
            + "Settings → Volumes & Storage.")
    }

    /// The card asked once for each point, so an empty list stayed empty when its files came.
    @Test("The list looks again when what it waits for has come, and a list with rows only once all of it has")
    func nearestLooksAgain() {
        func again(isEmpty: Bool, _ absence: SemanticMapNearest.Absence?, awaited: Set<String> = [], here: Set<String> = [],
                   failed: Set<String> = []) -> Bool {
            SemanticMapNearest.looksAgain(isEmpty: isEmpty, absence: absence, awaited: awaited, here: here, failed: failed)
        }
        // Empty and waiting: at the first file, or the first that can't come; not at some other volume's.
        #expect(!again(isEmpty: true, .downloading, awaited: ["a", "b"], here: ["z"]))
        #expect(again(isEmpty: true, .downloading, awaited: ["a", "b"], here: ["b", "z"]))
        #expect(again(isEmpty: true, .downloading, awaited: ["a", "b"], failed: ["a"]))
        // Empty with nothing on its way: whatever changed is worth a look.
        #expect(again(isEmpty: true, .filesMissing))
        #expect(again(isEmpty: true, .nothingIndexed))
        // With rows: not while files are still coming, and once when the last has come or failed.
        #expect(!again(isEmpty: false, nil, awaited: ["a", "b"], here: ["a"]))
        #expect(again(isEmpty: false, nil, awaited: ["a", "b"], here: ["a"], failed: ["b"]))
        #expect(!again(isEmpty: false, nil), "a whole list is left alone")
    }

    @Test("The card's task starts again when a match file or an indexed volume may have come, and the list says what it compares")
    func nearestIsWired() throws {
        let view = try Self.source(Self.map)
        #expect(view.contains("files: appState.semanticShardsGeneration"))
        #expect(view.contains("indexedVolumes: appState.indexedVolumeIds.count))"))
        #expect(view.contains("defaultValue: \"Nearest in meaning\""))
        #expect(view.contains("This list covers only volumes you’ve indexed that have a match file on this device. "
                              + "The series may hold nearer documents."))
        // Each file is asked for by the call that says whether a download is under way for it.
        #expect(view.contains("await appState.requestSemanticShardForSearch(volumeID)"))
    }

    // MARK: - A map that can't be drawn

    @Test("Every way a map's data can't be read gives one sentence, which says what to do")
    @MainActor
    func unreadable() {
        let sentence = "The app couldn’t read its data for this map. Quit the app and open it again. If the map still doesn’t "
            + "load, check for an update to the app."
        #expect(SemanticMapCopy.unreadable == sentence)
        for reason in [SemanticUnavailable.noArtifact, .provenanceMismatch(expected: "a", found: "b")] {
            #expect(SemanticMapModel.describe(reason) == sentence)
            #expect(SeriesViewsModel.describe(reason) == sentence)
        }
        #expect(SemanticMapModel.describe(.pending) == "Loading the map…", "a wait isn't a failure")
        #expect(SemanticMapCopy.unavailableTitle == "Map Unavailable")
        #expect(SemanticMapCopy.cannotDraw == "This device can’t draw the map.")
        #expect(SemanticMapCopy.clustersUnreadable.hasPrefix("The app couldn’t read its data on semantic clusters. Quit"))
    }

    // MARK: - Names and colors

    /// A slice's ends, its card and what VoiceOver says of it named two volumes by their files.
    @Test("A slice on screen names its volumes as the reader does, and the Downloaded lens asks what Open Document asks")
    func sliceNamesAndColors() throws {
        let view = try Self.source(Self.map)
        #expect(!view.contains("← \\(slice.negativeLabel)"))
        #expect(view.contains("(\"← \\(volumeName(slice.negativeLabel))\", \"\\(volumeName(slice.positiveLabel)) →\")"))
        #expect(view.contains("Text(verbatim: \"\\(volumeName(slice.negativeLabel)) → \\(volumeName(slice.positiveLabel))\")"))
        #expect(view.contains("slice: sliceNames, scale: model.sliceScale)"), "VoiceOver")
        #expect(view.components(separatedBy: "isDownloaded: isReadable,").count - 1 == 3,
                "a volume on the device and not indexed has the color of one that isn't there")
        #expect(view.contains(".onChange(of: appState.downloadQueue) { _, _ in if lens == .availability { applyLens() } }"),
                "a download that has ended isn't colored until its volume is indexed")
        #expect(view.contains("lens.caption(namesRegions: shownView == .map && model.slice == nil)"))
        #expect(view.contains("defaultValue: \"%@ (no volumes yet)\""))
    }
}
