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
