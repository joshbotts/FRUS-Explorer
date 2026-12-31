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

import SwiftData
import SwiftUI
import UniformTypeIdentifiers

// MARK: - CitationListWriter

/// Writes a working corpus's list of citations with the app's catalogue, its index and the reader's citation style (row L195, the
/// owner's answers 755 and 1032 to 1034). The file is FRUSCoreKit's (`CitationList`).
///
/// Version history:
///   1.0 — 2026-12-31 (row L195): initial implementation
@MainActor
struct CitationListWriter {

    /// The catalogue, which describes the volumes.
    let manifestStore: ManifestStore
    /// The app's search, which reads the titles and the dates from the index and doesn't wait while the app groups its people
    /// (row L199), or `nil` where no index is open.
    let searchService: SearchService?

    /// The index isn't open, so nothing can be said of any document: a file written then would call them all not indexed.
    struct NoIndex: Error {}

    /// A file, before it's saved.
    struct File {
        /// The name it's offered under: the corpus's, which Zotero gives to its new collection.
        let name: String
        /// Its bytes.
        let data: Data
        /// How many documents it lists.
        let count: Int
    }

    /// Writes the file. The index is read and the text is made off the main actor.
    ///
    /// - Parameters:
    ///   - corpus: The corpus.
    ///   - format: The kind of file.
    ///   - style: The style of the CSV's citations.
    ///   - date: When it's made.
    /// - Returns: The file.
    /// - Throws: ``NoIndex``, what the index throws, and `CancellationError`.
    func file(of corpus: WorkingCorpusSource, as format: CitationList.Format, style: CitationStyle = .current, on date: Date = .now) async throws -> File {
        guard let searchService else { throw NoIndex() }
        var volumes: [String: VolumeManifestEntry] = [:]
        for id in CitationList.volumeIds(of: corpus) { volumes[id] = manifestStore.entry(forVolumeId: id) }
        let list = CitationList(of: corpus, style: style, volumes: volumes, appVersion: AnalyticsProvenance.Host.app.appVersion ?? "", date: date)
        let data = try await list.file(format) { try await searchService.citedDocuments($0) }
        return File(name: CollectionExportNaming.fileName(title: corpus.name, untitled: CorporaAxis.untitled, suffix: ".\(format.fileExtension)"),
                    data: data, count: list.count)
    }
}

extension CitationList.Format {

    /// The item's symbol.
    var systemImage: String {
        switch self {
        case .csv: "tablecells"
        case .bibTeX: "curlybraces"
        case .ris: "books.vertical"
        }
    }

    /// The file's type, for the Mac's save panel.
    var contentType: UTType { UTType(filenameExtension: fileExtension) ?? .plainText }
}

// MARK: - ExportCitationsMenu

/// *Export Citations*, with its three kinds of file: in a working corpus's menu, in Browse and in Settings, and in the toolbar over
/// its documents (row L195, the owner's answer 1032).
///
/// Each kind says under its name what it's for. The line stands beside the item's label and not in it, or a menu drops it (L169).
///
/// Version history:
///   1.0 — 2026-12-31 (row L195): initial implementation
struct ExportCitationsMenu: View {
    /// The corpus.
    let corpus: WorkingCorpus
    /// Where the kind chosen goes (`workingCorpusActions(_:onFinished:)`).
    @Binding var request: WorkingCorpusListRequest?

    var body: some View {
        Menu {
            ForEach(CitationList.Format.allCases) { format in
                Button {
                    request = WorkingCorpusListRequest(action: .exportCitations(corpus, format))
                } label: {
                    Label(format.menuTitle, systemImage: format.systemImage)
                    Text(format.purpose)
                }
            }
        } label: {
            Label(String(localized: "corpora.exportCitations", defaultValue: "Export Citations"), systemImage: "square.and.arrow.up")
        }
        .help(String(localized: "corpora.exportCitations.help",
                     defaultValue: "Export this corpus’s documents as a list of citations"))
    }
}

// MARK: - Writing and saving it

/// A working corpus's documents asked for as a list of citations.
struct CitationExportRequest: Identifiable {
    /// The request's identity, so that asking again asks again.
    let id = UUID()
    /// The corpus, as values: it can be deleted while its list is written.
    let corpus: WorkingCorpusSource
    /// The kind of file.
    let format: CitationList.Format
}

/// Writes the list, says so where it takes a moment, saves or shares the file, and records it. See
/// ``SwiftUI/View/exportsCitations(_:)``.
private struct ExportCitationsModifier: ViewModifier {

    @Binding var request: CitationExportRequest?

    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext

    /// The file to share, on iPhone and iPad.
    @State private var shared: AnalyticsExportFile?
    /// Why there is no file.
    @State private var failure: String?

    func body(content: Content) -> some View {
        content
            .workingLine(request.map { Self.writing($0.corpus.documentCount) })
            .sheet(item: $shared) { AnalyticsExportShareSheet(item: $0) }
            .alert(String(localized: "analytics.export.error.title", defaultValue: "Export Failed"),
                   isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })) {
                Button(String(localized: "common.ok", defaultValue: "OK"), role: .cancel) { failure = nil }
            } message: {
                Text(failure ?? "")
            }
            .task(id: request?.id) { await export() }
    }

    /// Writing 15,000 citations…
    private static func writing(_ count: Int) -> String {
        CountCopy.phrase(count,
                         one: String(localized: "corpora.exportCitations.writing.one %@", defaultValue: "Writing %@ citation…"),
                         many: String(localized: "corpora.exportCitations.writing %@", defaultValue: "Writing %@ citations…"))
    }

    private func export() async {
        guard let asked = request else { return }
        let writer = CitationListWriter(manifestStore: appState.manifestStore, searchService: appState.searchService)
        let written: Result<CitationListWriter.File, any Error>
        do { written = .success(try await writer.file(of: asked.corpus, as: asked.format)) } catch { written = .failure(error) }
        // Another list was asked for meanwhile.
        guard request?.id == asked.id else { return }
        request = nil
        // The reader has left the screen.
        guard !Task.isCancelled else { return }
        switch written {
        case .success(let file):
            switch await AnalyticsExportDelivery.deliverWritten(file.data, filename: file.name, contentType: asked.format.contentType,
                                                                systemImage: asked.format.systemImage) {
            case .share(let item): shared = item; record(file, as: asked)
            case .saved: record(file, as: asked)
            case .cancelled: break
            case .failed(let sentence): failure = sentence
            }
        case .failure(let error):
            failure = FailureWords.sentence(for: error, "Writing a list of citations", otherwise: ExportError.fileNotMade)
        }
    }

    /// Records the export in History, as a collection's is.
    private func record(_ file: CitationListWriter.File, as asked: CitationExportRequest) {
        ExportHistoryRecorder.record(format: asked.format.rawValue, documentCount: file.count, collectionName: asked.corpus.name,
                                     projectId: appState.activeProjectId, in: modelContext)
    }
}

extension View {

    /// Writes the list of citations that `request` names, and saves it where the reader says on the Mac, or hands it to the share
    /// sheet on iPhone and iPad (row L195). A long list says that it's being written. Leaving the screen stops it.
    ///
    /// - Parameter request: The corpus and the kind of file. It's cleared once the file is written.
    /// - Returns: The view, with the sheet and the alert.
    func exportsCitations(_ request: Binding<CitationExportRequest?>) -> some View {
        modifier(ExportCitationsModifier(request: request))
    }
}
