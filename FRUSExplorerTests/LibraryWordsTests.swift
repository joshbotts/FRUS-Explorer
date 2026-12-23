// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftUI
import Testing
@testable import FRUSExplorer

// MARK: - LibraryWordsTests (L174)

/// Texts of Settings → Library that state a figure, or depend on what the app knows, so that a change to either is seen
/// (the owner's answers 801 and 803).
///
/// Version history:
///   1.0 — L174: initial implementation
@Suite("Library's texts hold what they say (L174)")
struct LibraryWordsTests {

    private func source(_ path: String) throws -> String { try DebugStoreSeparationTests.appSource(path) }

    /// VoiceOver's hint for **Allow Cellular Downloads** gives a match file's size, a mean over the published files. A new
    /// set of files whose mean reads otherwise fails here.
    @Test("Match files are about 294 KB each, as the cellular switch says")
    func matchFileSize() throws {
        let sizes = try #require(SemanticShardFetcher.bundledExpectations()).values.map(\.bytes)
        let mean = Int64(sizes.reduce(0, +) / sizes.count)
        #expect(ByteCountFormatter.string(fromByteCount: mean, countStyle: .file) == "294 KB")
        #expect(try source("FRUSExplorer/Settings/VolumesStorageHubView.swift").contains("Match files, about 294 KB each,"))
    }

    /// The same provenance covers a volume the reader added from a file and one the Office has withdrawn since they
    /// downloaded it. Only the first was added by them.
    @Test("A citation's note says that the reader added the volume only where the app has a record of it")
    func citationNote() throws {
        let rest = " The app can’t confirm it’s published, so the citation has no history.state.gov link. Check the citation before you use it."
        #expect(DocumentViewModel.provenanceNote(readerAddedIt: true)
                == "You added this volume from a file; it wasn’t downloaded from the published catalog." + rest)
        #expect(DocumentViewModel.provenanceNote(readerAddedIt: false) == "The app’s catalog doesn’t list this volume." + rest)

        let suite = "frus.tests.sideloadRecord.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { UserDefaults.standard.removePersistentDomain(forName: suite) }
        #expect(!DownloadManager.recordsSideload(of: "frus1969-76v19p1", in: defaults))
        defaults.set(["frus1969-76v19p1"], forKey: "frus.sideloadedVolumeIds")
        #expect(DownloadManager.recordsSideload(of: "frus1969-76v19p1", in: defaults))
        #expect(!DownloadManager.recordsSideload(of: "frus1969-76v20", in: defaults))
    }

    @Test("A file the app can't add says why in plain words")
    func sideloadErrors() {
        #expect(SideloadError.notFRUSVolume(reason: "unexpected root element html").errorDescription
                == "This file doesn’t appear to be a FRUS volume.", "the first element's name is for a log")
        #expect(SideloadError.duplicateVolume(volumeId: "frus1969-76v19p1").errorDescription
                == "You already have frus1969-76v19p1. To replace it, remove it first.")
        struct Full: LocalizedError { var errorDescription: String? { "The disk is full." } }
        #expect(SideloadError.copyFailed(underlying: Full()).errorDescription == "The app couldn’t copy the file: The disk is full.")
    }

    @Test("The search model's download says how far it got, and the server's error")
    @MainActor
    func modelErrors() {
        #expect(AppState.describeModelError(.wrongLength(expected: 309_855_456, found: 121_634_816))
                == "The download stopped early, at 121.6 MB of 309.9 MB. Try again.")
        #expect(AppState.describeModelError(.httpStatus(404)) == "The server refused the download (error 404).")
    }

    /// The index's status had its format version under it, and called every pass a rebuild.
    @Test("The index's status names no format version")
    func indexStatus() throws {
        let view = try source("FRUSExplorer/Settings/IndexHealthView.swift")
        #expect(view.contains("An earlier version of the app built this index. The app updates it by itself."))
        #expect(!view.contains("ormat version %"))
        #expect(!view.contains("Rebuilding to"))
    }
}

#if os(iOS)

// MARK: - IndexHealthRowTests (L174)

/// The index's status and its two buttons, under Advanced in Volumes & Storage (the owner's answer 852).
///
/// ## The defect it stops
/// All three stood on one line at any width. An iPhone's row has room for two at most, so each button was squeezed into a
/// tall capsule and its words broke every two or three letters: "Ch / ec / k / In- / teg / rity".
///
/// ## What it measures
/// The view's own height at a width, against one button's, which is what the row is as tall as where all three share a line.
///
/// Version history:
///   1.0 — L174: initial implementation
@Suite("The index's two buttons stand whole (L174)")
@MainActor
struct IndexHealthRowTests {

    /// The row's height in `width`.
    private func height(in width: CGFloat, at size: DynamicTypeSize = .large, of appState: AppState = AppState()) -> CGFloat {
        let row = IndexHealthView().environment(appState).dynamicTypeSize(size)
        return UIHostingController(rootView: row).sizeThatFits(in: CGSize(width: width, height: 10_000)).height
    }

    /// 338 points is what an iPhone 17 gives a row, inside the list's margins and its own.
    @Test("On an iPhone the status keeps a line, and each button has one of its own")
    func onAnIPhone() {
        let button = height(in: 2_000), iPhone = height(in: 338)
        #expect(button < 50, "the row is \(button) points tall where all three share a line")
        #expect(iPhone > 2 * button, "the buttons aren't one below the other: \(iPhone) points, against \(button) for a button")
        #expect(iPhone <= 3 * button + 20, "a button's words break: \(iPhone) points, against \(button) for a button")
    }

    /// An iPad's row, upright, and the Mac's pane, whose width the same view has.
    @Test("Where there's room, all three share a line", arguments: [992, 700] as [CGFloat])
    func withRoom(_ width: CGFloat) {
        #expect(height(in: width) == height(in: 2_000))
    }

    @Test("A narrow window and a large text size have no room either")
    func withoutRoom() {
        #expect(height(in: 480) > 2 * height(in: 2_000), "half an iPad's screen")
        #expect(height(in: 992, at: .accessibility5) > 2 * height(in: 5_000, at: .accessibility5), "an iPad at the largest text size")
    }

    /// An index that an earlier version built has a sentence under its status, longer than the row's other words together.
    @Test("The sentence under the status wraps, and doesn't send the buttons under it where there's room")
    func aPendingUpdate() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("IndexHealthRow-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder.appendingPathComponent("volumes"), withIntermediateDirectories: true)
        let suite = "IndexHealthRowTests.\(UUID().uuidString)", defaults = try #require(UserDefaults(suiteName: suite))
        defer {
            defaults.removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: folder)
        }
        let database = folder.appendingPathComponent("frus.db")
        let appState = AppState()
        appState.indexingPipeline = try IndexingPipeline(fts5Store: try FTS5Store(databaseURL: database), databaseURL: database,
                                                         volumesDirectory: folder.appendingPathComponent("volumes"),
                                                         concurrencyLimit: 1, defaults: defaults)
        try #require(appState.indexingPipeline?.needsDateReindex == true, "precondition: the update is pending")
        #expect(height(in: 700, of: appState) < 2 * height(in: 2_000), "the buttons went under it")
        #expect(height(in: 338, of: appState) > 2 * height(in: 2_000), "an iPhone still has no room")
    }
}
#endif
