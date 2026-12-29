// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - CollectionSummaryPromptOrigin

/// Where the summary prompt a document follows was chosen: the nearest of the three that sets one (L174, the owner's
/// answer 789). It says which setting to change when the prompt is gone.
///
/// Version history:
///   1.0 — L174: initial implementation
public enum CollectionSummaryPromptOrigin: Hashable, Sendable {
    /// The collection's own setting.
    case collection
    /// A heading's Section Defaults: its place in the collection's order, which tells two sections of one title apart, and
    /// its title.
    case section(sortOrder: Int, title: String)
    /// The document's own settings.
    case document
}

// MARK: - CollectionMissingPrompts

/// The summary prompts an export needs and can't find, by where each was chosen (L174, the owner's answers 789 and 813).
///
/// An export prints a stored summary whatever has become of its prompt. It needs the prompt only to write a summary that
/// isn't stored, and stops when it can't be found. Until L174 it stopped with "The export could not be rendered."; and on a
/// device without Apple Intelligence it gave that as the reason, since it asked about it first. Now it says which setting
/// names the prompt, and the export sheet says so before Export too.
///
/// A prompt "can't be found", and isn't said to have been deleted: a research import can name one that was never on this
/// device, as a collection file from someone else could until L191.
///
/// Version history:
///   1.0 — L174: initial implementation
///   1.1 — L191 (#2373): `isNoneChosen`, a document that prints a summary under no prompt at all, which stops an export as a
///          prompt that's gone does; the export sheet, which says these sentences before **Export**, now says that one too
public struct CollectionMissingPrompts: Equatable, Sendable {

    /// A document whose own settings name a prompt that's gone.
    public struct Document: Equatable, Sendable {
        /// Its volume.
        public let volumeId: String
        /// Its id in the volume.
        public let documentId: String
        /// What the sentence calls it: the title the reader gave it, else its heading as the volume prints it, else its
        /// citation. `nil` where the resolve read none of them, as the export sheet's count does; the host fills it in.
        public var name: String?
    }

    /// Whether a document prints a summary with no prompt chosen for it, for its section or for the collection (#2373).
    public private(set) var isNoneChosen = false
    /// Whether the collection's own setting names one.
    public private(set) var isTheCollections = false
    /// The titles of the sections whose Section Defaults name one, in the collection's order. One may be empty.
    public private(set) var sections: [String] = []
    /// The documents whose own settings name one, each once, in the collection's order.
    public var documents: [Document] = []

    /// None.
    public init() {}

    /// Reads which of the prompts that `documents` follow can't be found.
    ///
    /// - Parameters:
    ///   - documents: The documents an export has to write a summary for: printed as a summary, with none stored.
    ///   - collectionPromptId: The collection's own prompt, or `nil` where none is chosen: a document that follows it then
    ///     has none (``isNoneChosen``).
    ///   - holds: Whether the researcher's store holds the prompt with an id.
    public init(needing documents: [CollectionExportDocument], collectionPromptId: UUID?, holds: (UUID) -> Bool) {
        var gone: [UUID: Bool] = [:]
        var seenSections = Set<Int>(), seenDocuments = Set<String>()
        for document in documents {
            guard let id = document.summaryPromptIdOverride ?? collectionPromptId else {
                isNoneChosen = true
                continue
            }
            let isGone = gone[id] ?? !holds(id)
            gone[id] = isGone
            guard isGone else { continue }
            switch document.summaryPromptOrigin {
            case .collection:
                isTheCollections = true
            case .section(let sortOrder, let title):
                if seenSections.insert(sortOrder).inserted {
                    sections.append(title.trimmingCharacters(in: .whitespacesAndNewlines))
                }
            case .document:
                if seenDocuments.insert("\(document.volumeId)/\(document.documentId)").inserted {
                    self.documents.append(Document(volumeId: document.volumeId, documentId: document.documentId,
                                                   name: Self.name(of: document)))
                }
            }
        }
    }

    /// Whether every document has a prompt, and every prompt was found.
    public var isEmpty: Bool { !isNoneChosen && namesNoneGone }

    /// Whether no setting names a prompt that's gone, whatever is said of one that was never chosen.
    var namesNoneGone: Bool { !isTheCollections && sections.isEmpty && documents.isEmpty }

    /// What the export sheet and the stopped export say: that no prompt is chosen, then each setting that names a prompt
    /// that's gone, and where to choose one, a paragraph each; `nil` where every document has its prompt.
    ///
    /// None chosen and the collection's own gone are never both said: a document follows the collection's prompt or has none.
    public var sentences: String? {
        guard !isEmpty else { return nil }
        var said: [String] = []
        if isNoneChosen, let chooseOne = CollectionResolveError.summaryPromptMissing.errorDescription { said.append(chooseOne) }
        if isTheCollections {
            said.append(String(localized: "export.promptNotFound.collection",
                               defaultValue: "The app can’t find this collection’s summary prompt, which may have been deleted. Choose another in the collection’s settings, under Documents, to export summaries."))
        }
        if sections.count == 1, let section = sections.first {
            // The period after the reader's words goes inside their quotation mark.
            said.append(SemanticMapPlateScope.insideQuotes(String(format: String(
                localized: "export.promptNotFound.section.one %@",
                defaultValue: "The app can’t find the summary prompt chosen for the section “%@”. Choose another in its Section Defaults to export summaries."),
                section.isEmpty ? CollectionEditorNaming.untitledSection : section)))
        } else if sections.count > 1 {
            said.append(CountCopy.phrase(
                sections.count,
                one: String(localized: "export.promptNotFound.section.counted",
                            defaultValue: "The app can’t find the summary prompt chosen for %@ section. Choose another in its Section Defaults to export summaries."),
                many: String(localized: "export.promptNotFound.section.many",
                             defaultValue: "The app can’t find the summary prompts chosen for %@ sections. Choose others in their Section Defaults to export summaries.")))
        }
        if documents.count == 1, let document = documents.first {
            said.append(SemanticMapPlateScope.insideQuotes(String(format: String(
                localized: "export.promptNotFound.document.one %@",
                defaultValue: "The app can’t find the summary prompt for “%@”. Choose another in the document’s settings to export its summary."),
                document.name ?? "\(document.volumeId) \(document.documentId)")))
        } else if documents.count > 1 {
            said.append(CountCopy.phrase(
                documents.count,
                one: String(localized: "export.promptNotFound.document.counted",
                            defaultValue: "The app can’t find the summary prompt for %@ document. Choose another in the document’s settings to export its summary."),
                many: String(localized: "export.promptNotFound.document.many",
                             defaultValue: "The app can’t find the summary prompts for %@ documents. Choose others in the documents’ settings to export their summaries.")))
        }
        return said.joined(separator: "\n\n")
    }

    /// What a sentence calls a document, from what the resolve read of it.
    private static func name(of document: CollectionExportDocument) -> String? {
        [document.titleOverride ?? "", document.header, document.citation]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }
    }
}
