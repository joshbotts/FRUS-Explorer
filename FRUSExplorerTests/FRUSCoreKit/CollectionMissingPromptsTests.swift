// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif

// MARK: - CollectionMissingPromptsTests (L174)

/// Which of the prompts an export needs can't be found, and what the app says of each (the owner's answers 789 and 813).
/// Compiled twice, as the folder's suites are; `CollectionMissingPromptExportTests`, in the app's target, runs the export
/// and the sheet's count over a store.
///
/// Version history:
///   1.0 — L174: initial implementation
///   1.1 — L191 (#2373): none chosen is said too, where 1.0 held that it isn't a missing prompt and left it to the export
@Suite("An export says which setting names a summary prompt that's gone (L174)")
struct CollectionMissingPromptsTests {

    private let here = UUID(), gone = UUID(), alsoGone = UUID()

    /// A document an export has to write a summary for, under `prompt`, or the collection's where it has none.
    private func document(_ id: String, prompt: UUID? = nil, from origin: CollectionSummaryPromptOrigin = .collection,
                          title: String? = nil, header: String = "", citation: String = "") -> CollectionExportDocument {
        CollectionExportDocument(documentId: id, volumeId: "frus1961-63v06", sortOrder: 0, bodyDepth: .summaryOnly,
                                 title: id, titleOverride: title, bodyText: "", citation: citation, header: header,
                                 summaryPromptIdOverride: prompt, summaryPromptOrigin: origin)
    }

    private func missing(_ documents: [CollectionExportDocument], collection: UUID?) -> CollectionMissingPrompts {
        CollectionMissingPrompts(needing: documents, collectionPromptId: collection, holds: { $0 == here })
    }

    private let collectionSentence = "The app can’t find this collection’s summary prompt, which may have been deleted. Choose another in the collection’s settings, under Documents, to export summaries."

    @Test("Nothing is said where every document has a prompt that's there")
    func nothingMissing() {
        #expect(missing([document("d1"), document("d2", prompt: here, from: .document)], collection: here).sentences == nil)
        #expect(missing([document("d1", prompt: here, from: .document)], collection: nil).isEmpty,
                "the document's own prompt is enough, where the collection has none")
        for prompt in [gone, nil] {
            #expect(missing([], collection: prompt).isEmpty, "no document needs a summary written")
        }
        #expect(CollectionMissingPrompts().isEmpty)
    }

    /// The export sheet reads these sentences before **Export**. Until L191 a prompt never chosen wasn't among them, so a
    /// collection of summaries with none looked ready, and its export started and stopped (#2373).
    @Test("None chosen is said once, in the words the export stops with, before any that's gone (#2373)")
    func noneChosen() {
        let chooseOne = "Choose a summary prompt in the collection’s settings, under Documents, to export summaries."
        #expect(CollectionResolveError.summaryPromptMissing.errorDescription == chooseOne)
        let none = missing([document("d1"), document("d2")], collection: nil)
        #expect(none.isNoneChosen && !none.isEmpty)
        #expect(none.sentences == chooseOne)
        // Beside one that's gone, both are said, a paragraph each, so the reader puts both right at once.
        let both = missing([document("d1", prompt: gone, from: .document, header: "Memorandum of Conversation"), document("d2")],
                           collection: nil)
        #expect(both.sentences?.components(separatedBy: "\n\n") == [
            chooseOne,
            "The app can’t find the summary prompt for “Memorandum of Conversation.” Choose another in the document’s settings to export its summary.",
        ])
    }

    @Test("The collection's own prompt, once however many documents follow it")
    func theCollections() {
        #expect(missing([document("d1"), document("d2")], collection: gone).sentences == collectionSentence)
    }

    @Test("A section's prompt is said by the section's title; several sections are counted")
    func sections() {
        let one = CollectionSummaryPromptOrigin.section(sortOrder: 3, title: "Berlin, 1961")
        #expect(missing([document("d1", prompt: gone, from: one), document("d2", prompt: gone, from: one)], collection: here).sentences
                == "The app can’t find the summary prompt chosen for the section “Berlin, 1961.” Choose another in its Section Defaults to export summaries.")
        // Two sections of one title are two.
        let two = CollectionSummaryPromptOrigin.section(sortOrder: 7, title: "Berlin, 1961")
        let three = CollectionSummaryPromptOrigin.section(sortOrder: 9, title: "Cuba")
        #expect(missing([document("d1", prompt: gone, from: one), document("d2", prompt: gone, from: two),
                         document("d3", prompt: alsoGone, from: three)], collection: here).sentences
                == "The app can’t find the summary prompts chosen for 3 sections. Choose others in their Section Defaults to export summaries.")
        // A question's mark takes no period after it, and an untitled section goes by the name the editor gives it.
        #expect(missing([document("d1", prompt: gone, from: .section(sortOrder: 1, title: "Who lost China?"))], collection: here).sentences?
            .hasPrefix("The app can’t find the summary prompt chosen for the section “Who lost China?” Choose") == true)
        #expect(missing([document("d1", prompt: gone, from: .section(sortOrder: 1, title: " "))], collection: here).sentences?
            .contains("the section “\(CollectionEditorNaming.untitledSection).” Choose") == true)
    }

    @Test("A document's own prompt is said by the document's name; several documents are counted")
    func documents() {
        func sentence(_ document: CollectionExportDocument) -> String? { missing([document], collection: here).sentences }
        #expect(sentence(document("d1", prompt: gone, from: .document, header: "Memorandum of Conversation"))
                == "The app can’t find the summary prompt for “Memorandum of Conversation.” Choose another in the document’s settings to export its summary.")
        // The reader's own title wins; then the heading, the citation, and last the volume and number.
        #expect(sentence(document("d1", prompt: gone, from: .document, title: "The Vienna talks", header: "Memorandum"))?
            .contains("“The Vienna talks.”") == true)
        #expect(sentence(document("d1", prompt: gone, from: .document, citation: "FRUS, 1961–1963, vol. VI, doc. 1"))?
            .contains("“FRUS, 1961–1963, vol. VI, doc. 1.”") == true)
        #expect(sentence(document("d1", prompt: gone, from: .document))?.contains("“frus1961-63v06 d1.”") == true)
        // The same document entered twice is one.
        #expect(missing([document("d1", prompt: gone, from: .document), document("d1", prompt: alsoGone, from: .document)],
                        collection: here).documents.count == 1)
        #expect(missing((1...12).map { document("d\($0)", prompt: gone, from: .document) }, collection: here).sentences
                == "The app can’t find the summary prompts for 12 documents. Choose others in the documents’ settings to export their summaries.")
    }

    @Test("Where more than one kind of setting names one, each is said, the collection's first")
    func eachIsSaid() {
        let all = missing([document("d3", prompt: gone, from: .document, header: "Memorandum"),
                           document("d2", prompt: gone, from: .section(sortOrder: 1, title: "Cuba")), document("d1")],
                          collection: alsoGone)
        let paragraphs = all.sentences?.components(separatedBy: "\n\n") ?? []
        #expect(paragraphs.count == 3)
        #expect(paragraphs.first == collectionSentence)
        #expect(paragraphs.dropFirst().first?.contains("section “Cuba.”") == true)
        #expect(paragraphs.last?.contains("“Memorandum.”") == true)
        #expect(CollectionResolveError.summaryPromptsNotFound(all).errorDescription == all.sentences)
    }

    /// A summary attached to the document leaves where its prompt came from as it was.
    @Test("A document keeps its prompt's origin when its summary is attached")
    func originSurvivesTheSummary() {
        let section = CollectionSummaryPromptOrigin.section(sortOrder: 2, title: "Laos")
        #expect(document("d1", prompt: here, from: section).withSummary("x").summaryPromptOrigin == section)
        #expect(document("d1").summaryPromptOrigin == .collection)
    }
}
