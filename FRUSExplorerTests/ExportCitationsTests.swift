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
import SwiftData
import Testing
#if canImport(UIKit)
import UIKit
#endif
@testable import FRUSExplorer

// MARK: - ExportCitationsTests

/// Row L195, the owner's answers 1032 and 1042: a working corpus's list of citations as the app writes it, saves it and records
/// it. What the file says is `CitationListTests`' subject, in FRUSCoreKit.
///
/// Version history:
///   1.0 — 2026-12-31 (row L195): initial implementation
@Suite("L195: a working corpus's citations are written from the app's catalogue and index, saved and recorded", .serialized)
@MainActor
struct ExportCitationsTests {

    private static let corpus = WorkingCorpusSource(
        id: UUID(), name: "Embargo", documentKeys: ["\(ScopeFixture.second)/d1", "\(ScopeFixture.first)/d2", "frus9999v01/d3"], capturedAt: nil,
        sourceQuery: "embargo", sourceDescription: "Search results", truncation: .complete)

    private static func volume(_ id: String, _ title: String) -> VolumeManifestEntry {
        VolumeManifestEntry(volumeId: id, filename: "\(id).xml", subseries: "1946", title: title, dateRange: DateRange(earliest: nil, latest: nil),
                            publicationDate: "1970", status: .published, editors: ["Ralph R. Goodwin"], generalEditor: nil, sizeBytes: 0, tags: [])
    }

    private static let catalogue = [
        volume(ScopeFixture.first, "Foreign Relations of the United States, 1946, General; the United Nations, Volume I"),
        volume(ScopeFixture.second, "Foreign Relations of the United States, 1948, Germany and Austria, Volume II"),
    ]

    // MARK: Writing

    @Test("The file has the volumes as the catalogue describes them and the documents as the index has them, under the corpus's name")
    func written() async throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("FRUSCitations-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: dir.appendingPathComponent("volumes"), withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        let (_, search) = try await ScopeFixture.make(in: dir)
        let writer = CitationListWriter(manifestStore: ManifestStore(bundledEntries: Self.catalogue), searchService: search)
        let file = try await writer.file(of: Self.corpus, as: .csv, style: .historyAtState)
        #expect(file.name == "Embargo.csv" && file.count == 3)
        let lines = String(decoding: file.data.dropFirst(3), as: UTF8.self).split(separator: "\n").map(String.init)
        #expect(lines.contains("#,\"From: Search results for “embargo”\"") && lines.contains("#,\"Documents: 3, in 3 volumes\""))
        #expect(lines.contains { $0.hasPrefix("#,\"Not indexed on this device: 1 of these documents. ") })
        let rows = lines.drop { $0.hasPrefix("#") }.dropFirst()
        #expect(rows.count == 3)
        #expect(rows.first == "\"FRUS, 1946, vol. I\",d2. Memo,2,1946-02-01,,\"Foreign Relations of the United States, 1946, General; the United Nations, Volume I, ed. Ralph R. Goodwin (Washington, D.C.: Government Printing Office, 1970), Document 2.\",https://history.state.gov/historicaldocuments/frus1946v01/d2")
        #expect(rows.last?.hasPrefix("frus9999v01,,3,,,") == true, "a volume that neither has is named by its id")
        for (format, name) in [(CitationList.Format.bibTeX, "Embargo.bib"), (.ris, "Embargo.ris")] {
            #expect(try await writer.file(of: Self.corpus, as: format, style: .historyAtState).name == name)
        }
    }

    /// A file written with no index open would call every document one that isn't indexed.
    @Test("With no index open there is no file, and the sentence is the one every export gives")
    func noIndex() async throws {
        let writer = CitationListWriter(manifestStore: ManifestStore(bundledEntries: Self.catalogue), searchService: nil)
        for format in CitationList.Format.allCases {
            await #expect(throws: CitationListWriter.NoIndex.self) { _ = try await writer.file(of: Self.corpus, as: format) }
        }
        let said = FailureWords.sentence(for: CitationListWriter.NoIndex(), "A test", otherwise: ExportError.fileNotMade)
        #expect(said == ExportError.fileNotMade(.other))
    }

    // MARK: Saving

    /// On the Mac a save panel nests the main run loop until the reader answers. Opened inside a task, it would hold every other
    /// main-actor task still for that long. Here the nested loop is run by hand.
    @Test("What nests the run loop after a wait leaves the rest of the app's work going")
    func thePanelHoldsNothingUp() async {
        final class Count { var turns = 0 }
        let count = Count()
        let other = Task { @MainActor in
            while !Task.isCancelled {
                count.turns += 1
                try? await Task.sleep(for: .milliseconds(5))
            }
        }
        try? await Task.sleep(for: .milliseconds(20))
        let during = await AnalyticsExportDelivery.fromTheRunLoop {
            let before = count.turns, end = Date(timeIntervalSinceNow: 10)
            while count.turns < before + 3, Date() < end { _ = RunLoop.main.run(mode: .default, before: Date(timeIntervalSinceNow: 0.01)) }
            return count.turns - before
        }
        other.cancel()
        #expect(during >= 3, "another task ran \(during) times in ten seconds")
    }

    #if os(iOS)
    /// The symbol is the one in the menu. The sheet was made for charts' tables, and showed a table over a file for Zotero.
    @Test("On iPhone and iPad the file that's shared has the corpus's name, its kind's symbol and the bytes that were written",
          arguments: CitationList.Format.allCases)
    func shared(_ format: CitationList.Format) async throws {
        let data = ChartInspectorData.csvFile("a,b\n"), name = "Embargo.\(format.fileExtension)"
        guard case .share(let item) = await AnalyticsExportDelivery.deliverWritten(data, filename: name, contentType: format.contentType,
                                                                                   systemImage: format.systemImage) else {
            Issue.record("nothing to share")
            return
        }
        defer { try? FileManager.default.removeItem(at: item.url.deletingLastPathComponent()) }
        #expect(item.filename == name && item.url.lastPathComponent == name)
        #expect(item.systemImage == format.systemImage)
        #expect(UIImage(systemName: item.systemImage) != nil, "\(item.systemImage) isn't a symbol, and would be drawn as nothing")
        #expect(try Data(contentsOf: item.url) == data)
        // The sheet draws what the file says, and the export gives it the kind that was asked for.
        #expect(try Self.source("Analytics/Export/AnalyticsExportDelivery.swift").contains("Image(systemName: item.systemImage)"))
        #expect(try Self.source("Citation/ExportCitations.swift").contains("systemImage: asked.format.systemImage) {"))
    }
    #endif

    @Test("Each kind of file has its own type, so the save panel keeps its extension")
    func contentTypes() {
        for format in CitationList.Format.allCases {
            #expect(format.contentType.preferredFilenameExtension == format.fileExtension, "\(format)")
        }
    }

    // MARK: History

    @Test("History keeps the kind, the corpus's name and the number of documents, and a search of it finds each")
    func recorded() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = container.mainContext
        for format in CitationList.Format.allCases {
            #expect(ExportFormat(rawValue: format.rawValue) == nil, "a collection's formats have this name too")
            context.insert(ExportHistoryEntry(format: format.rawValue, documentCount: 15_000, collectionName: "Embargo"))
        }
        context.insert(ExportHistoryEntry(format: "pdf", documentCount: 12, collectionName: "Détente Reader"))
        try context.save()
        let snapshot = HistoryPaneSnapshot.fetch(from: context, manifest: ManifestStore(bundledEntries: []))
        #expect(snapshot.totalExports == 4)
        let lists = snapshot.exports.filter { $0.format != "pdf" }
        #expect(Set(lists.map(\.formatDisplayName)) == ["Citations (CSV)", "Citations (BibTeX)", "Citations (RIS)"])
        #expect(lists.allSatisfy { $0.title == "Embargo" && $0.documentCount == 15_000 })
        #expect(snapshot.filteredExports(matching: "citations").count == 3 && snapshot.filteredExports(matching: "bibtex").count == 1)
        withExtendedLifetime(container) {}
    }

    // MARK: The menus

    private static func source(_ path: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return try String(contentsOf: root.appendingPathComponent("FRUSExplorer/\(path)"), encoding: .utf8)
    }

    /// Read from the sources: a menu can't be opened from a unit test.
    @Test("A corpus's menu offers it right under Word Cloud in Browse and in Settings, and so does the toolbar over its documents")
    func menus() throws {
        for (file, places) in [("Browser/CorpusBrowseView.swift", 2), ("Settings/WorkingCorporaView.swift", 1)] {
            let parts = try Self.source(file).components(separatedBy: "ExportCitationsMenu(corpus: corpus, request: $request)")
            #expect(parts.count == places + 1, "\(file)")
            for before in parts.dropLast() {
                let cloud = try #require(before.range(of: "WorkingCorpusWordCloudButton(", options: .backwards), "\(file) has no Word Cloud before it")
                #expect(!before[cloud.upperBound...].contains("Button {"), "\(file) has an item between the two")
            }
        }
        // Each kind's purpose stands beside its label. Inside it, a menu would drop the line (L169).
        let menu = try Self.source("Citation/ExportCitations.swift")
        #expect(menu.contains("Label(format.menuTitle, systemImage: format.systemImage)\n                    Text(format.purpose)\n                }"))
        // The one path of the three ends in the one modifier.
        let actions = try Self.source("Settings/WorkingCorpusActions.swift")
        #expect(actions.contains("case .exportCitations(let corpus, let format):") && actions.contains(".exportsCitations($citations)"))
    }

    /// Only a file that was saved or handed over is recorded, and one that the reader cancels isn't.
    @Test("A list is recorded once it's saved or shared, and not when the reader cancels")
    func recordedWhenSaved() throws {
        let source = try Self.source("Citation/ExportCitations.swift")
        #expect(source.contains("case .share(let item): shared = item; record(file, as: asked)"))
        #expect(source.contains("case .saved: record(file, as: asked)"))
        #expect(source.contains("case .cancelled: break"))
        #expect(source.components(separatedBy: "record(file, as: asked)").count == 3)
    }
}
