// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - SideloadResult

/// What became of the files a reader chose in **Sideload XML File…**.
///
/// A file can be added and still not be indexed: `SideloadValidator` reads its first element, and the indexing pass reads
/// the rest. Until L174 (the owner's answer 801) such a file was reported as "Import failed", though its volume was on the
/// device and in the list, with the parser's error code under it; and the notice about a volume the app's catalog doesn't
/// list never counted it.
///
/// Version history:
///   1.0 — L174: initial implementation, from the two storage hubs' own outcomes
struct SideloadResult: Equatable {

    /// The volumes that are on the device now, indexed or not, in the order their files were chosen.
    var added: [String] = []
    /// Those of ``added`` that the app couldn't index.
    var notIndexed: [String] = []
    /// A line for each file that wasn't added: its name, and why.
    var skipped: [String] = []

    /// How the row reads: done, done in part, or not at all.
    var state: SettingsStatusRow<EmptyView>.State {
        if added.isEmpty { return .error }
        return notIndexed.isEmpty && skipped.isEmpty ? .ok : .warning
    }

    /// What happened, in a line.
    var title: String {
        let volumes = CountCopy.volumes(added.count)
        guard !added.isEmpty else {
            return String(localized: "settings.hub.sideload.failed", defaultValue: "Import failed")
        }
        guard !notIndexed.isEmpty else {
            return skipped.isEmpty
                ? String(localized: "settings.hub.sideload.done", defaultValue: "Imported \(volumes)")
                : String(localized: "settings.hub.sideload.partial",
                         defaultValue: "Imported \(volumes); some files were skipped")
        }
        if added.count == 1 {
            return String(localized: "settings.hub.sideload.notIndexed.one",
                          defaultValue: "Imported 1 volume, but couldn’t index it")
        }
        if notIndexed.count == added.count {
            return String(format: String(localized: "settings.hub.sideload.notIndexed.all %@",
                                         defaultValue: "Imported %@, but couldn’t index them"), volumes)
        }
        return String(format: String(localized: "settings.hub.sideload.notIndexed.some %@ %@",
                                     defaultValue: "Imported %1$@, but couldn’t index %2$@ of them"),
                      volumes, notIndexed.count.formatted())
    }

    /// What it means for the reader's searches and what to do, then each file that wasn't added.
    var detail: String {
        guard !added.isEmpty, !notIndexed.isEmpty || !skipped.isEmpty else {
            return added.isEmpty ? skipped.joined(separator: "\n")
                : String(localized: "settings.hub.sideload.done.detail", defaultValue: "Indexed and ready to search.")
        }
        guard !notIndexed.isEmpty else { return skipped.joined(separator: "\n") }
        let advice = notIndexed.count == 1
            ? String(localized: "settings.hub.sideload.notIndexed.detail.one %@",
                     defaultValue: "Searches can’t find the documents in %@ yet. To try again, choose Index Remaining, under Storage & Index. If that fails too, remove the volume and add a fresh copy of its file.")
            : String(localized: "settings.hub.sideload.notIndexed.detail.many %@",
                     defaultValue: "Searches can’t find the documents in %@ yet. To try again, choose Index Remaining, under Storage & Index. If that fails too, remove the volumes and add fresh copies of their files.")
        return ([String(format: advice, notIndexed.formatted(.list(type: .and)))] + skipped).joined(separator: "\n")
    }
}

// MARK: - SideloadImport

/// Adds the reader's own volume files to the library and indexes each one, for both storage hubs.
///
/// Version history:
///   1.0 — L174: moved here from the two hubs, which had a copy each
@MainActor
enum SideloadImport {

    /// Adds each file through `SideloadValidator`, then indexes it. Each is on its own: one that can't be added or indexed
    /// doesn't stop the rest.
    ///
    /// - Parameters:
    ///   - urls: The files the reader chose.
    ///   - volumesDirectory: Where the app keeps its volumes.
    ///   - markSideloaded: Records that a volume came from the reader's own file, so that Keeping Current says what Update
    ///     would replace (#1660).
    ///   - index: Indexes one volume.
    /// - Returns: What became of them.
    static func run(_ urls: [URL], into volumesDirectory: URL,
                    markSideloaded: (String) async -> Void,
                    index: (String) async throws -> Void) async -> SideloadResult {
        var result = SideloadResult()
        let validator = SideloadValidator()
        for url in urls {
            let accessed = url.startAccessingSecurityScopedResource()
            defer { if accessed { url.stopAccessingSecurityScopedResource() } }
            let volumeId: String
            do {
                volumeId = try validator.validate(url: url, volumesDirectory: volumesDirectory)
            } catch {
                let why = FailureWords.sentence(for: error, "Adding a volume’s file") { _ in FailureWords.fileNotOpened }
                result.skipped.append("\(url.lastPathComponent): \(why)")
                continue
            }
            result.added.append(volumeId)
            await markSideloaded(volumeId)
            do {
                try await index(volumeId)
            } catch {
                #if DEBUG
                print("[SideloadImport] \(volumeId) was added and not indexed — \(error)")
                #endif
                result.notIndexed.append(volumeId)
            }
        }
        return result
    }
}

// MARK: - SideloadResultRow

/// The row under **Sideload XML File…** that says what became of the files, in both storage hubs.
///
/// Version history:
///   1.0 — L174: initial implementation, from the two hubs' own rows
struct SideloadResultRow: View {

    /// What became of the files.
    let result: SideloadResult

    var body: some View {
        SettingsStatusRow(label: result.title, detail: result.detail, state: result.state)
    }
}
