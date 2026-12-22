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

// MARK: - SideloadImportTests (L174)

/// What the app says of the files a reader chose in **Sideload XML File…** (the owner's answer 801). A file that was added
/// and couldn't be indexed read "Import failed" until L174, with the parser's error code under it, though its volume was on
/// the device and in the list.
///
/// Version history:
///   1.0 — L174: initial implementation
@Suite("A file that was added but couldn't be indexed says so (L174)")
@MainActor
struct SideloadImportTests {

    /// Files in a folder of their own, and a library beside it.
    private struct Harness {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("sideload-\(UUID().uuidString)", isDirectory: true)
        var volumes: URL { root.appendingPathComponent("Volumes", isDirectory: true) }

        init() throws { try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true) }

        func file(_ name: String, _ text: String) throws -> URL {
            let url = root.appendingPathComponent(name)
            try Data(text.utf8).write(to: url)
            return url
        }

        func destroy() { try? FileManager.default.removeItem(at: root) }
    }

    /// The validator reads a file's first element and no more, so one cut off further in is added, and only the indexing
    /// pass finds out.
    @Test("Each file is added, indexed or skipped on its own, and a damaged one counts as added")
    func eachFileStandsAlone() async throws {
        let harness = try Harness()
        defer { harness.destroy() }
        let urls = [
            try harness.file("frus1961-63v06.xml", "<TEI><text/></TEI>"),
            try harness.file("frus1969-76v19p1.xml", "<TEI><text><body><div"),   // cut off further in
            try harness.file("page.xml", "<html/>"),
            try harness.file("frus1961-63v06 copy.xml", "<TEI/>"),
        ]
        struct Damaged: Error {}
        var marked: [String] = [], indexed: [String] = []
        let result = await SideloadImport.run(
            urls, into: harness.volumes, markSideloaded: { marked.append($0) },
            index: { id in
                if id == "frus1969-76v19p1" { throw Damaged() }
                indexed.append(id)
            })
        #expect(result.added == ["frus1961-63v06", "frus1969-76v19p1", "frus1961-63v06 copy"])
        #expect(result.notIndexed == ["frus1969-76v19p1"])
        #expect(result.skipped.count == 1 && result.skipped[0].hasPrefix("page.xml: "))
        #expect(marked == result.added, "each volume added is recorded as the reader's own, indexed or not")
        #expect(indexed == ["frus1961-63v06", "frus1961-63v06 copy"])
        for id in result.added {
            #expect(FileManager.default.fileExists(atPath: harness.volumes.appendingPathComponent("\(id).xml").path))
        }
        // The notice about a volume the app's catalog doesn't list counts the one that couldn't be indexed.
        #expect(SideloadCatalogueNotice.applies(importedVolumeIds: result.added,
                                                citableVolumeIds: ["frus1961-63v06", "frus1961-63v06 copy"]))

        // The same file again: it's here already, whether or not it was indexed.
        let again = await SideloadImport.run([urls[1]], into: harness.volumes, markSideloaded: { _ in }, index: { _ in })
        #expect(again.added.isEmpty && again.skipped.count == 1)
    }

    // MARK: The words

    private static let onePiece = "Searches can’t find the documents in frus1969-76v19p1 yet. To try again, choose Index Remaining, under Storage & Index. If that fails too, remove the volume and add a fresh copy of its file."

    @Test("Everything added and indexed, some skipped, or nothing added: as before")
    func theThreeThatWere() {
        let done = SideloadResult(added: ["a", "b"])
        #expect(done.title == "Imported 2 volumes" && done.detail == "Indexed and ready to search." && done.state == .ok)
        let partial = SideloadResult(added: ["a"], skipped: ["x.xml: why", "y.xml: why"])
        #expect(partial.title == "Imported 1 volume; some files were skipped")
        #expect(partial.detail == "x.xml: why\ny.xml: why" && partial.state == .warning)
        let failed = SideloadResult(skipped: ["x.xml: why"])
        #expect(failed.title == "Import failed" && failed.detail == "x.xml: why" && failed.state == .error)
    }

    @Test("Added but not indexed: one, some of several, and all of several")
    func addedButNotIndexed() {
        let one = SideloadResult(added: ["frus1969-76v19p1"], notIndexed: ["frus1969-76v19p1"])
        #expect(one.title == "Imported 1 volume, but couldn’t index it")
        #expect(one.detail == Self.onePiece && one.state == .warning)

        let some = SideloadResult(added: ["a", "b", "frus1969-76v19p1"], notIndexed: ["frus1969-76v19p1"])
        #expect(some.title == "Imported 3 volumes, but couldn’t index 1 of them")
        #expect(some.detail == Self.onePiece)

        let all = SideloadResult(added: ["frus1969-76v19p1", "frus1969-76v19p2"],
                                 notIndexed: ["frus1969-76v19p1", "frus1969-76v19p2"])
        #expect(all.title == "Imported 2 volumes, but couldn’t index them")
        #expect(all.detail == "Searches can’t find the documents in frus1969-76v19p1 and frus1969-76v19p2 yet. To try again, choose Index Remaining, under Storage & Index. If that fails too, remove the volumes and add fresh copies of their files.")

        // A file that wasn't added at all still has its line, below.
        let both = SideloadResult(added: ["frus1969-76v19p1"], notIndexed: ["frus1969-76v19p1"], skipped: ["x.xml: why"])
        #expect(both.title == "Imported 1 volume, but couldn’t index it")
        #expect(both.detail == Self.onePiece + "\nx.xml: why")
    }

    /// The two hubs are hand-maintained twins: each imports, and says what came of it, through this one path.
    @Test("Both storage hubs import through the one path", arguments: ["MacVolumesStorageHub", "VolumesStorageHubView"])
    func bothHubsShareIt(hub: String) throws {
        let code = String(decoding: CodingStandardsAuditTests.maskedCode(
            try DebugStoreSeparationTests.appSource("FRUSExplorer/Settings/\(hub).swift")), as: UTF8.self)
        #expect(code.contains("await SideloadImport.run("))
        #expect(code.contains("SideloadResultRow(result: sideloadResult)"))
        #expect(code.contains("importedVolumeIds: result.added"))
        #expect(!code.contains("SideloadValidator()"), "\(hub) imports a file by itself")
    }
}
