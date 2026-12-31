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

// MARK: - WorkingCorpusSetRequest

/// One of the reader's own sets, which the menu of its row asked to keep as a working corpus (row L195, the owner's answer
/// 1025). ``SwiftUI/View/savesAsWorkingCorpus(_:)`` does the rest.
///
/// It holds the row's own record and not its id: two copies of a record can stand under one id (#1791), and the reader chose
/// this one.
///
/// Version history:
///   1.0 — 2026-12-31 (row L195): initial implementation
struct WorkingCorpusSetRequest: Identifiable {

    /// The set.
    enum ReaderSet {
        /// A tag.
        case tag(UserTag)
        /// A collection, whether or not it follows a saved search.
        case collection(Collection)
        /// A saved search.
        case savedSearch(SavedSearch)
    }

    /// The request's identity, so that asking for the same set again asks again.
    let id = UUID()
    /// The set asked for.
    let set: ReaderSet

    /// Whether a saved search has to be run before there is anything to ask, which the screen says meanwhile.
    var runsASearch: Bool {
        switch set {
        case .tag: false
        case .collection(let collection): collection.savedSearchId != nil
        case .savedSearch: true
        }
    }
}

// MARK: - WorkingCorpusSetReader

/// Reads one of the reader's sets as it stands, to be kept as a working corpus (row L195).
///
/// **It holds what the maps and the charts hold of the same set** (`SemanticMapScopeReader`, `CorpusAnalyticsSetReader`): a
/// tag's documents are its assignments, a collection's are those its entries name, and a saved search's are what it finds, under
/// the filters and inside the set it was saved with (the owner's answer 1037). Two things are its own. Documents in volumes that
/// aren't indexed are kept, since a corpus may hold them. And every read can fail: the maps' reader takes a store that can't be
/// read for an empty set, and here the reader would be told that there's nothing to save.
///
/// Version history:
///   1.0 — 2026-12-31 (row L195): initial implementation
@MainActor
struct WorkingCorpusSetReader {

    /// The reader's records.
    let modelContext: ModelContext
    /// The search service that runs a saved search, or `nil` before this device has one.
    let searchService: SearchService?
    /// The index's people, among whom a saved search by person finds its person (#2210); `nil` where there are none to read.
    var personMentionStore: PersonMentionStore? = nil

    /// What a request comes to.
    enum Answer {
        /// The question to ask, and the corpus that a yes saves.
        case asks(WorkingCorpusSaveRequest)
        /// Why there is nothing to ask.
        case says(String)
    }

    /// Reads a set and words the question before its save.
    ///
    /// - Parameters:
    ///   - set: The set.
    ///   - date: When it's asked for, which the corpus is named for.
    /// - Returns: The question, or why there is none. `nil` where the task was cancelled.
    func answer(for set: WorkingCorpusSetRequest.ReaderSet, on date: Date = .now) async -> Answer? {
        do {
            let save = try await read(set)
            let capture = try save.workingCorpus(on: date) { name in
                try modelContext.fetchCount(FetchDescriptor<WorkingCorpus>(predicate: #Predicate { $0.name == name })) > 0
            }
            return .asks(WorkingCorpusSaveRequest(capture: capture, notes: save.notes()))
        } catch is CancellationError {
            return nil
        } catch {
            let failed = WorkingCorpusCapture.outcome(savedName: nil)
            // One that has words of its own is no failure, and stays out of the log.
            if let said = error as? any ReadableError { return .says(said.errorDescription ?? failed) }
            FailureWords.note(error, "Reading a set to save as a working corpus")
            return .says(failed)
        }
    }

    /// Reads a set.
    ///
    /// - Parameter set: The set.
    /// - Returns: What a corpus keeps of it.
    /// - Throws: `WorkingCorpusSetSave.Refusal` where there's nothing to keep and the screen can say why, Search's own refusal of
    ///   a query it can't run (`SearchQueryRefusal`), `CancellationError`, and what the store throws.
    func read(_ set: WorkingCorpusSetRequest.ReaderSet) async throws -> WorkingCorpusSetSave {
        switch set {
        case .tag(let tag):
            return try read(tag)
        case .collection(let collection):
            // The name is read before the search runs: iCloud can take the record away meanwhile.
            let name = SemanticMapScopeReader.name(of: collection)
            guard let searchId = collection.savedSearchId else {
                let keys = ResearchDocumentAggregation.distinctDocumentKeys(in: collection.documentEntries ?? [])
                return .collection(name: name, documentKeys: try some(keys))
            }
            let copies = try modelContext.fetch(FetchDescriptor<SavedSearch>(predicate: #Predicate { $0.id == searchId }))
            guard let followed = SavedSearch.oneCopyEach(copies).first else { throw WorkingCorpusSetSave.Refusal.followedSearchGone }
            return .smartCollection(name: name, found: try await run(followed))
        case .savedSearch(let search):
            let name = SemanticMapScopeReader.name(of: search)
            return .savedSearch(name: name, found: try await run(search))
        }
    }

    /// The documents that carry a tag, and how many more have it only on a note.
    private func read(_ tag: UserTag) throws -> WorkingCorpusSetSave {
        let id = tag.id
        func key(_ volumeId: String, _ documentId: String) -> String? {
            volumeId.isEmpty || documentId.isEmpty ? nil : "\(volumeId)/\(documentId)"
        }
        let given = try modelContext.fetch(FetchDescriptor<DocumentTagAssignment>(predicate: #Predicate { $0.tagId == id }))
        let tagged = Set(given.compactMap { key($0.volumeId, $0.documentId) })
        // SwiftData has no query for a value in a list, so each note is asked.
        let notes = try modelContext.fetch(FetchDescriptor<ResearchNote>()).filter { $0.userTagIds.contains(id) }
        let noted = Set(notes.compactMap { key($0.volumeId, $0.documentId) })
        return .tag(name: SemanticMapScopeReader.name(of: tag), documentKeys: try some(tagged),
                    onlyOnNotes: noted.subtracting(tagged).count)
    }

    /// `keys`, in order. The menu dims the item for a set that holds none, so none here is a set that lost its documents since,
    /// and the save fails.
    private func some(_ keys: Set<String>) throws -> [String] {
        struct Emptied: Error {}
        guard !keys.isEmpty else { throw Emptied() }
        return keys.sorted()
    }

    /// Runs a saved search as it was saved, its person found again among the index's people.
    private func run(_ search: SavedSearch) async throws -> WorkingCorpusSetSave.Found {
        guard let searchService else { throw WorkingCorpusSetSave.Refusal.searchFailed }
        let parameters = await search.searchParameters.findingPerson(using: personMentionStore)
        let found: WorkingCorpusSetSave.Found
        do {
            found = try await searchService.found(by: parameters, resources: .bundled, locale: .autoupdatingCurrent)
        } catch let stopped as CancellationError {
            throw stopped
        } catch {
            // A query with nothing to look for has Search's own words for it. Trying it again wouldn't help.
            if let refused = SearchQueryRefusal.readable(error, for: parameters) as? any ReadableError { throw refused }
            FailureWords.note(error, "Running a saved search to save as a working corpus")
            throw WorkingCorpusSetSave.Refusal.searchFailed
        }
        guard !found.documentKeys.isEmpty else { throw WorkingCorpusSetSave.Refusal.findsNothing }
        return found
    }
}

extension Collection {

    /// Whether *Save as Working Corpus…* has a document to keep of it: one that follows a saved search may have, and any other
    /// has where an entry names one. The menus dim the item otherwise.
    var hasDocumentsForAWorkingCorpus: Bool {
        savedSearchId != nil
            || (documentEntries ?? []).contains { !ResearchDocumentAggregation.distinctDocumentKeys(in: [$0]).isEmpty }
    }
}

// MARK: - SaveAsWorkingCorpusButton

/// *Save as Working Corpus…* in the menu of a collection's, a tag's or a saved search's row, under *Word Cloud* (row L195, the
/// owner's answer 1025).
///
/// Version history:
///   1.0 — 2026-12-31 (row L195): initial implementation
struct SaveAsWorkingCorpusButton: View {
    /// Whether the set holds a document. The item is dimmed where it holds none.
    var isEnabled = true
    /// Asks for the set.
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(String(localized: "workingCorpus.set.save", defaultValue: "Save as Working Corpus…"), systemImage: "tray.full")
        }
        .disabled(!isEnabled)
    }
}

// MARK: - The question

/// Runs what a request needs, asks the question, and says what came of it. See ``SwiftUI/View/savesAsWorkingCorpus(_:)``.
private struct SaveSetAsWorkingCorpusModifier: ViewModifier {

    @Binding var request: WorkingCorpusSetRequest?

    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext

    /// Whether a saved search is running for the request.
    @State private var isRunning = false
    /// The question, while it's up.
    @State private var question: WorkingCorpusSaveRequest?
    /// What came of it, which the line at the top says.
    @State private var outcome: String?

    func body(content: Content) -> some View {
        content
            .workingLine(isRunning ? String(localized: "workingCorpus.set.searching", defaultValue: "Running the saved search…") : nil)
            .workingCorpusSave($question, outcome: $outcome)
            .transientToast($outcome)
            .task(id: request?.id) { await answer() }
            // The request stands for as long as its question does, so that a screen knows one is up.
            .onChange(of: question?.id) { _, asked in if asked == nil { request = nil } }
    }

    private func answer() async {
        guard let asked = request, question == nil else { return }
        isRunning = asked.runsASearch
        let reader = WorkingCorpusSetReader(modelContext: modelContext, searchService: appState.searchService,
                                            personMentionStore: appState.personMentionStore)
        let answer = await reader.answer(for: asked.set)
        // Another set was asked for meanwhile, and its own run says what this one would.
        guard request?.id == asked.id else { return }
        isRunning = false
        switch Task.isCancelled ? nil : answer {
        case .asks(let question): self.question = question
        case .says(let sentence): outcome = sentence; request = nil
        case nil: request = nil
        }
    }
}

extension View {

    /// Keeps the set that `request` names as a working corpus (row L195): runs its saved search where it has one, saying so,
    /// asks what `workingCorpusSave(_:outcome:)` asks, and says at the top what the save did, or why there was nothing to save.
    ///
    /// The one way a collection's, a tag's and a saved search's rows ask. Leaving the screen stops a search that is running.
    ///
    /// - Parameter request: The set. The screen's menu sets it, and it's cleared once the question is answered.
    /// - Returns: The view, with the question.
    func savesAsWorkingCorpus(_ request: Binding<WorkingCorpusSetRequest?>) -> some View {
        modifier(SaveSetAsWorkingCorpusModifier(request: request))
    }
}
