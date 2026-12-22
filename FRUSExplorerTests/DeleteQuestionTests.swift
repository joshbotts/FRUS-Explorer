// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftData
import Testing
@testable import FRUSExplorer

// MARK: - DeleteQuestionTests (L174)

/// What the app asks before it deletes a tag, a project, a summary prompt, a working corpus or a saved search (the owner's
/// answers 788 and 813). A swipe deleted each at once on iPhone and iPad, and so did the row menus. Idiom-agnostic;
/// `SettingsDeleteQuestionTests` asks each one on an iPhone and an iPad.
///
/// Version history:
///   1.0 — L174: initial implementation
@Suite("The app asks before five deletes, and names what goes (L174)")
@MainActor
struct DeleteQuestionTests {

    private let tally = ResearchItemCounts.TagTally(notes: 12, documents: 3)

    // MARK: The words

    @Test("A tag: what it comes off, in every state")
    func tagWords() {
        let both = DeleteQuestion.tag(named: "détente", tally: tally, searches: [])
        #expect(both.title == "Delete “détente”?")
        #expect(both.message == "The app removes it from 12 notes and 3 documents, on your other devices too once they sync. It deletes nothing else.")
        #expect(DeleteQuestion.tag(named: "x", tally: .init(notes: 1, documents: 0), searches: []).message
                == "The app removes it from 1 note, on your other devices too once they sync. It deletes nothing else.")
        #expect(DeleteQuestion.tag(named: "x", tally: .init(notes: 0, documents: 1), searches: []).message
                == "The app removes it from 1 document, on your other devices too once they sync. It deletes nothing else.")
        #expect(DeleteQuestion.tag(named: "x", tally: .init(), searches: []).message
                == "This tag isn’t applied to anything.")
    }

    /// Tags combine with "and", so a search that filters by a deleted tag finds nothing (answer 787).
    @Test("A tag: the saved searches that will find nothing without it")
    func tagSearches() {
        let one = DeleteQuestion.tag(named: "x", tally: .init(notes: 2, documents: 0), searches: ["Berlin, 1961"])
        #expect(one.message.hasSuffix(" It deletes nothing else. This tag is a filter in the saved search “Berlin, 1961,” which will find nothing without it."))
        let asked = DeleteQuestion.tag(named: "x", tally: .init(), searches: ["Who lost China?"])
        #expect(asked.message == "This tag isn’t applied to anything. This tag is a filter in the saved search “Who lost China?” which will find nothing without it.")
        let three = DeleteQuestion.tag(named: "x", tally: .init(), searches: ["a", "b", "c"])
        #expect(three.message.hasSuffix("This tag is a filter in 3 saved searches, which will find nothing without it."))
    }

    @Test("A project: what goes with it and what stays")
    func projectWords() {
        let question = DeleteQuestion.project(named: "Berlin")
        #expect(question.title == "Delete “Berlin”?")
        #expect(question.message == "Its research question and focus settings go with it, on your other devices too once they sync. Your notes, collections, Archives Visits, summaries, and history stay, but they no longer belong to this project.")
    }

    @Test("A prompt: its summaries stay", arguments: [
        (0, ""), (1, " Its summary stays."), (14, " Its 14 summaries stay."),
    ])
    func promptWords(summaries: Int, ending: String) {
        let question = DeleteQuestion.prompt(named: "Key Points", summaries: summaries)
        #expect(question.title == "Delete “Key Points”?")
        #expect(question.message == "The app deletes it on your other devices too, once they sync." + ending)
    }

    @Test("Working corpora: one is named, several are counted")
    func corporaWords() {
        let one = DeleteQuestion.corpora(named: ["Berlin 1961"])
        #expect(one.title == "Delete “Berlin 1961”?")
        #expect(one.message == "The app deletes it on your other devices too, once they sync. Any corpora you made from it stay as they are.")
        let three = DeleteQuestion.corpora(named: ["a", "b", "c"])
        #expect(three.title == "Delete 3 Working Corpora?")
        #expect(three.message == "The app deletes them on your other devices too, once they sync. Any corpora you made from them stay as they are.")
    }

    @Test("A saved search: the smart collections it supplies")
    func savedSearchWords() {
        let alone = DeleteQuestion.savedSearch(named: "Berlin, 1961", smartCollections: [])
        #expect(alone.title == "Delete “Berlin, 1961”?")
        #expect(alone.message == "The app deletes it on your other devices too, once they sync.")
        #expect(DeleteQuestion.savedSearch(named: "x", smartCollections: ["Berlin Crisis"]).message
                == "The app deletes it on your other devices too, once they sync. This search supplies the documents for the smart collection “Berlin Crisis,” which will have none without it.")
        #expect(DeleteQuestion.savedSearch(named: "x", smartCollections: ["a", "b", "c"]).message
                .hasSuffix("This search supplies the documents for 3 smart collections, which will have none without it."))
    }

    /// Settings lets a saved search be renamed to nothing, and a file can hold a record with no name.
    @Test("A record with no name is asked about by what it is")
    func unnamed() {
        #expect(DeleteQuestion.tag(named: " ", tally: .init(), searches: []).title == "Delete Tag?")
        #expect(DeleteQuestion.project(named: "").title == "Delete Project?")
        #expect(DeleteQuestion.prompt(named: "", summaries: 0).title == "Delete Prompt?")
        #expect(DeleteQuestion.corpora(named: [""]).title == "Delete Working Corpus?")
        #expect(DeleteQuestion.savedSearch(named: "", smartCollections: []).title == "Delete Saved Search?")
    }

    // MARK: What a question reads

    @Test("A tag's question finds the searches that filter by it, one copy of each")
    func readsTheSearches() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let tag = UserTag(name: "détente"), other = UserTag(name: "other")
        context.insert(tag)
        context.insert(other)
        func save(_ name: String, _ ids: [String], id: UUID = UUID()) {
            let search = SavedSearch(name: name, parameters: SearchParameters(keywords: "x", userTagIds: ids))
            search.id = id
            context.insert(search)
        }
        let id = UUID()
        save("Berlin", [tag.id.uuidString.lowercased()], id: id)
        save("Berlin", [tag.id.uuidString], id: id)
        save("Other", [other.id.uuidString])
        save("None", [])
        #expect(DeleteQuestion.about(tag, tally: .init(), in: context)
                == .tag(named: "détente", tally: .init(), searches: ["Berlin"]))
        withExtendedLifetime(container) {}
    }

    @Test("A saved search's question finds the collections linked to it, by the names their rows print")
    func readsTheCollections() throws {
        let container = try ModelContainer.makeTestContainer()
        let context = ModelContext(container)
        let search = SavedSearch(name: "Berlin", parameters: SearchParameters(keywords: "x"))
        context.insert(search)
        let linked = Collection(name: " Berlin Crisis "), unlinked = Collection(name: "Other")
        linked.savedSearchId = search.id
        context.insert(linked)
        context.insert(unlinked)
        try context.save()
        #expect(DeleteQuestion.about(search, in: context)
                == .savedSearch(named: "Berlin", smartCollections: ["Berlin Crisis"]))
        withExtendedLifetime(container) {}
    }

    // MARK: The list's question

    /// The dialog is drawn once more as it closes, so its words outlast the asking; and only the row that asked shows them.
    @Test("One row asks at a time, and its words stay until the next question")
    func oneRowAsks() {
        let first = UUID(), second = UUID()
        var asking = RowDeleteQuestion()
        #expect(asking.row == nil && asking.question(for: first) == nil)
        let question = DeleteQuestion.project(named: "Berlin")
        asking.ask(question, of: first)
        #expect(asking.row == first && asking.question(for: first) == question && asking.question(for: second) == nil)
        asking.close()
        #expect(asking.row == nil && asking.question(for: first) == question)
        asking.ask(.project(named: "Cuba"), of: second)
        #expect(asking.row == second && asking.question(for: first) == nil)
    }

    // MARK: Every way to delete asks

    private func source(_ path: String) throws -> String {
        try DebugStoreSeparationTests.appSource(path)
    }

    /// A list deletes only from the closure its question runs. The scan reads the code with comments and strings masked:
    /// each call that deletes one of the five sits inside an `.asksToDelete(…) { … }`, or is the shared function that a
    /// question runs.
    @Test("Every delete of the five runs from a question", arguments: [
        ("FRUSExplorer/Settings/SettingsView.swift", ["UserTagAdmin.deleteCascading(", "ProjectAdminService.delete(", "modelContext.delete(prompt)"]),
        ("FRUSExplorer/Settings/FRUSSettingsView.swift", ["modelContext.delete(prompt)"]),
        ("FRUSExplorer/Settings/TagEditorView.swift", ["UserTagAdmin.deleteCascading("]),
        ("FRUSExplorer/ProjectContext/ProjectEditorView.swift", ["ProjectAdminService.delete("]),
        ("FRUSExplorer/Search/SavedSearchesView.swift", ["SavedSearch.deleteEveryCopy("]),
    ])
    func deletesRunFromAQuestion(path: String, calls: [String]) throws {
        let code = String(decoding: CodingStandardsAuditTests.maskedCode(try source(path)), as: UTF8.self)
        // The modifier, and not a page's own `onDeleted`.
        #expect(code.range(of: #"\.onDelete\b"#, options: .regularExpression) == nil,
                "\(path) deletes on a swipe again, with no question")
        var questions = ""
        var from = code.startIndex
        while let at = code.range(of: ".asksToDelete(", range: from..<code.endIndex) {
            var depth = 0, index = code.index(before: at.upperBound)
            while index < code.endIndex {
                if code[index] == "(" { depth += 1 } else if code[index] == ")" { depth -= 1; if depth == 0 { break } }
                index = code.index(after: index)
            }
            guard let open = code[index...].firstIndex(of: "{") else { break }
            depth = 0
            index = open
            while index < code.endIndex {
                if code[index] == "{" { depth += 1 } else if code[index] == "}" { depth -= 1; if depth == 0 { break } }
                index = code.index(after: index)
            }
            questions += code[open...index]
            from = index
        }
        for call in calls {
            let all = code.components(separatedBy: call).count - 1
            #expect(all > 0, "\(path) no longer calls \(call): the scan would read nothing")
            #expect(questions.components(separatedBy: call).count - 1 == all,
                    "\(path) calls \(call) outside a question")
        }
    }

    /// A corpus is deleted by the lists' shared modifier alone, from the button of its one question, and the request no
    /// longer says whether to ask.
    @Test("Every delete of a working corpus goes through the lists' one question")
    func corporaAsk() throws {
        let actions = String(decoding: CodingStandardsAuditTests.maskedCode(
            try source("FRUSExplorer/Settings/WorkingCorpusActions.swift")), as: UTF8.self)
        #expect(actions.contains("case delete([WorkingCorpus])"))
        #expect(actions.components(separatedBy: "modelContext.delete(corpus)").count == 2)
        for path in ["FRUSExplorer/Settings/WorkingCorporaView.swift", "FRUSExplorer/Browser/CorpusBrowseView.swift"] {
            let code = String(decoding: CodingStandardsAuditTests.maskedCode(try source(path)), as: UTF8.self)
            #expect(!code.contains("modelContext.delete("), "\(path) deletes a corpus itself")
            #expect(!code.contains(".onDelete"), "\(path)")
            #expect(code.contains("WorkingCorpusListRequest(action: .delete([corpus]))"), "\(path)")
        }
    }
}
