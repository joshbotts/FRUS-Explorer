// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftData
import SwiftUI

// MARK: - DeleteQuestion

/// What the app asks before it deletes a tag, a project, a summary prompt, a working corpus or a saved search: a title
/// that names it, and a message that says what goes, what stays, and that the delete reaches the reader's other devices
/// (L174, the owner's answers 788 and 813).
///
/// Until L174 a swipe deleted each of these at once on iPhone and iPad, and so did the row menus that had a Delete, though
/// the same Delete on a tag's or a project's own page asked first. A delete syncs and can't be undone, so every way to it
/// asks now, with the same words. Collections, Archives Visits and volume scopes already asked (`CollectionDeletion`).
///
/// It holds words alone, read from the record as the question is asked. An import from iCloud can delete the record while
/// the question is up, and nothing here reads it again.
///
/// Version history:
///   1.0 — L174: initial implementation
struct DeleteQuestion: Equatable, Sendable {

    /// The question: "Delete “détente”?"
    let title: String
    /// What goes with it and what stays.
    let message: String

    // MARK: The five questions

    /// A tag: what it's taken off, and the saved searches that will find nothing without it (answer 787).
    ///
    /// - Parameters:
    ///   - name: The tag's name.
    ///   - tally: How many notes and documents carry it.
    ///   - searches: The names of the saved searches that filter by it, one copy of each.
    static func tag(named name: String, tally: ResearchItemCounts.TagTally, searches: [String]) -> DeleteQuestion {
        var parts = [tagUse(tally)]
        if searches.count == 1, let search = searches.first {
            // The name is the reader's, and the comma after it goes inside its quotation mark.
            parts.append(SemanticMapPlateScope.insideQuotes(String(format: String(
                localized: "tag.delete.savedSearch %@",
                defaultValue: "This tag is a filter in the saved search “%@”, which will find nothing without it."), search)))
        } else if searches.count > 1 {
            parts.append(CountCopy.phrase(
                searches.count,
                one: String(localized: "tag.delete.savedSearches.one",
                            defaultValue: "This tag is a filter in %@ saved search, which will find nothing without it."),
                many: String(localized: "tag.delete.savedSearches.many",
                             defaultValue: "This tag is a filter in %@ saved searches, which will find nothing without it.")))
        }
        return DeleteQuestion(title: title(naming: name, unnamed: String(localized: "tag.editor.delete.title",
                                                                         defaultValue: "Delete Tag?")),
                              message: parts.joined(separator: " "))
    }

    /// What a tag is taken off: its notes, its documents or both.
    private static func tagUse(_ tally: ResearchItemCounts.TagTally) -> String {
        let notes = ResearchItemCounts.notesPhrase(tally.notes)
        let documents = CountCopy.documents(tally.documents)
        switch (tally.notes > 0, tally.documents > 0) {
        case (false, false):
            return String(localized: "tag.editor.delete.message.unused",
                          defaultValue: "This tag isn’t applied to anything.")
        case (true, true):
            return String(format: String(localized: "tag.delete.message.both %@ %@",
                                         defaultValue: "The app removes it from %1$@ and %2$@, on your other devices too once they sync. It deletes nothing else."),
                          notes, documents)
        case (true, false), (false, true):
            return String(format: String(localized: "tag.delete.message.one %@",
                                         defaultValue: "The app removes it from %@, on your other devices too once they sync. It deletes nothing else."),
                          tally.notes > 0 ? notes : documents)
        }
    }

    /// A project: its question and focus go, and what was filed under it stays.
    ///
    /// - Parameter name: The project's name.
    static func project(named name: String) -> DeleteQuestion {
        DeleteQuestion(
            title: title(naming: name, unnamed: String(localized: "settings.projects.delete.title",
                                                       defaultValue: "Delete Project?")),
            message: String(localized: "project.delete.message",
                            defaultValue: "Its research question and focus settings go with it, on your other devices too once they sync. Your notes, collections, Archives Visits, summaries, and history stay, but they no longer belong to this project."))
    }

    /// A summary prompt: the summaries it wrote stay.
    ///
    /// - Parameters:
    ///   - name: The prompt's name.
    ///   - summaries: How many summaries it has written (`PromptSummaryTally.count(for:)`).
    static func prompt(named name: String, summaries: Int) -> DeleteQuestion {
        var parts = [syncs]
        if summaries > 0 {
            parts.append(CountCopy.phrase(
                summaries,
                one: String(localized: "prompt.delete.summaries.one", defaultValue: "Its summary stays."),
                many: String(localized: "prompt.delete.summaries.many", defaultValue: "Its %@ summaries stay.")))
        }
        return DeleteQuestion(title: title(naming: name, unnamed: String(localized: "prompt.delete.title",
                                                                         defaultValue: "Delete Prompt?")),
                              message: parts.joined(separator: " "))
    }

    /// One working corpus or several: the corpora made from them stay as they are.
    ///
    /// - Parameter names: The names as the lists show them (`CorporaAxis.displayName(_:)`), in the list's order.
    static func corpora(named names: [String]) -> DeleteQuestion {
        guard names.count != 1, !names.isEmpty else {
            return DeleteQuestion(
                title: title(naming: names.first ?? "", unnamed: String(localized: "corpora.delete.title",
                                                                        defaultValue: "Delete Working Corpus?")),
                message: String(localized: "corpora.delete.message.one",
                                defaultValue: "The app deletes it on your other devices too, once they sync. Any corpora you made from it stay as they are."))
        }
        return DeleteQuestion(
            title: CountCopy.phrase(names.count,
                                    one: String(localized: "corpora.delete.title.one %@",
                                                defaultValue: "Delete %@ Working Corpus?"),
                                    many: String(localized: "corpora.delete.title.many %@",
                                                 defaultValue: "Delete %@ Working Corpora?")),
            message: String(localized: "corpora.delete.message.many",
                            defaultValue: "The app deletes them on your other devices too, once they sync. Any corpora you made from them stay as they are."))
    }

    /// A saved search, and the smart collections it supplies.
    ///
    /// - Parameters:
    ///   - name: The search's name.
    ///   - smartCollections: The names of the collections linked to it, as the lists show them.
    static func savedSearch(named name: String, smartCollections: [String]) -> DeleteQuestion {
        var parts = [syncs]
        if smartCollections.count == 1, let collection = smartCollections.first {
            parts.append(SemanticMapPlateScope.insideQuotes(String(format: String(
                localized: "savedSearches.delete.smartCollection %@",
                defaultValue: "This search supplies the documents for the smart collection “%@”, which will have none without it."), collection)))
        } else if smartCollections.count > 1 {
            parts.append(CountCopy.phrase(
                smartCollections.count,
                one: String(localized: "savedSearches.delete.smartCollections.one",
                            defaultValue: "This search supplies the documents for %@ smart collection, which will have none without it."),
                many: String(localized: "savedSearches.delete.smartCollections.many",
                             defaultValue: "This search supplies the documents for %@ smart collections, which will have none without it.")))
        }
        return DeleteQuestion(title: title(naming: name, unnamed: String(localized: "savedSearches.delete.title",
                                                                         defaultValue: "Delete Saved Search?")),
                              message: parts.joined(separator: " "))
    }

    // MARK: Their shared parts

    /// The sentence a prompt's and a saved search's question open with.
    private static var syncs: String {
        String(localized: "settings.delete.message.syncs",
               defaultValue: "The app deletes it on your other devices too, once they sync.")
    }

    /// "Delete “Berlin”?", or `unnamed` for a record whose name is empty, which a rename can leave.
    private static func title(naming name: String, unnamed: String) -> String {
        let shown = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !shown.isEmpty else { return unnamed }
        return String(format: String(localized: "settings.delete.title.named %@", defaultValue: "Delete “%@”?"), shown)
    }
}

// MARK: - What a question reads from the store

extension DeleteQuestion {

    /// `tag(named:tally:searches:)` for a stored tag, with the saved searches that filter by it.
    ///
    /// - Parameters:
    ///   - tag: The tag.
    ///   - tally: How many notes and documents carry it.
    ///   - context: The context to read the saved searches from.
    @MainActor
    static func about(_ tag: UserTag, tally: ResearchItemCounts.TagTally, in context: ModelContext) -> DeleteQuestion {
        let id = tag.id
        let searches = SavedSearch.oneCopyEach((try? context.fetch(FetchDescriptor<SavedSearch>())) ?? [])
            .filter { $0.searchParameters.userTagIds.contains { UUID(uuidString: $0) == id } }
        return .tag(named: tag.name, tally: tally, searches: searches.map(\.name))
    }

    /// `savedSearch(named:smartCollections:)` for a stored search, with the collections linked to it.
    ///
    /// - Parameters:
    ///   - search: The saved search.
    ///   - context: The context to read the collections from.
    @MainActor
    static func about(_ search: SavedSearch, in context: ModelContext) -> DeleteQuestion {
        let id = search.id
        let linked = (try? context.fetch(FetchDescriptor<Collection>(predicate: #Predicate { $0.savedSearchId == id }))) ?? []
        return .savedSearch(named: search.name,
                            smartCollections: linked.map { CollectionEditorNaming.listName(savedName: $0.name) })
    }
}

// MARK: - RowDeleteQuestion

/// The question a list is asking about one of its rows.
///
/// The words stay after the question closes, since a dialog is drawn once more as it goes. The row's id says which row
/// asks, so a row that leaves the list, deleted on another device, takes its question with it.
///
/// Version history:
///   1.0 — L174: initial implementation
struct RowDeleteQuestion: Equatable {
    /// The row asking now, or `nil` while none is.
    private(set) var row: UUID?
    /// What was last asked, and of which row.
    private(set) var last: (row: UUID, question: DeleteQuestion)?

    /// Asks `question` of `row`.
    mutating func ask(_ question: DeleteQuestion, of row: UUID) {
        self.row = row
        last = (row, question)
    }

    /// Closes the question.
    mutating func close() { row = nil }

    /// The words for `row`, or `nil` where it was never asked about.
    func question(for row: UUID) -> DeleteQuestion? { last?.row == row ? last?.question : nil }

    static func == (a: RowDeleteQuestion, b: RowDeleteQuestion) -> Bool {
        a.row == b.row && a.last?.row == b.last?.row && a.last?.question == b.last?.question
    }
}

// MARK: - Asking

extension View {

    /// Asks `question` before `onDelete` runs, with **Delete** and **Cancel**. Hang it where the delete was asked: on an
    /// iPhone and an iPad the question is a popover whose arrow points at the view that carries it (#1357).
    ///
    /// - Parameters:
    ///   - question: What to ask; its words are drawn only while `isPresented` is true.
    ///   - isPresented: Whether it's being asked.
    ///   - onDelete: Deletes the thing, once the reader confirms.
    func asksToDelete(_ question: DeleteQuestion?, isPresented: Binding<Bool>,
                      onDelete: @escaping () -> Void) -> some View {
        confirmationDialog(question?.title ?? "", isPresented: isPresented, titleVisibility: .visible) {
            Button(String(localized: "common.delete", defaultValue: "Delete"), role: .destructive, action: onDelete)
            Button(String(localized: "common.cancel", defaultValue: "Cancel"), role: .cancel) {}
        } message: {
            Text(question?.message ?? "")
        }
    }

    /// Asks a list's question of `row` before `onDelete` runs, from the row itself.
    ///
    /// - Parameters:
    ///   - row: The row's id.
    ///   - asking: The list's question.
    ///   - onDelete: Deletes the row's record, once the reader confirms.
    func asksToDelete(row: UUID, _ asking: Binding<RowDeleteQuestion>, onDelete: @escaping () -> Void) -> some View {
        asksToDelete(asking.wrappedValue.question(for: row),
                     isPresented: Binding(get: { asking.wrappedValue.row == row },
                                          set: { if !$0, asking.wrappedValue.row == row { asking.wrappedValue.close() } }),
                     onDelete: onDelete)
    }

    /// A row's swipe to **Delete**, which only asks: a full swipe opens the action and doesn't take it.
    ///
    /// Red by tint, not `role: .destructive`, which animates the row out as if it were deleted and takes the row's question
    /// with it (R6a, F10). Hidden from VoiceOver, which offers a swipe as an action of the row of itself, so that it reads
    /// Delete once (#2085); ``drawnAnewForVoiceOver()`` covers a row drawn before VoiceOver was turned on.
    ///
    /// - Parameter ask: Asks the question.
    func swipesToDelete(_ ask: @escaping () -> Void) -> some View {
        swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(action: ask) {
                Label(String(localized: "common.delete", defaultValue: "Delete"), systemImage: "trash")
            }
            .tint(.red)
            .accessibilityHidden(true)
        }
    }

    /// Draws a list anew when VoiceOver turns on or off, on iPhone and iPad. A row drawn while VoiceOver was off can keep a
    /// swipe button's own action beside the system's, though the button is hidden from it (measured by L110, #2085).
    /// Put it on the list, inside anything that must not be drawn anew with it: a title, a sheet, a task.
    func drawnAnewForVoiceOver() -> some View { modifier(DrawnAnewForVoiceOver()) }
}

/// `drawnAnewForVoiceOver()`'s modifier, which reads whether VoiceOver is on.
private struct DrawnAnewForVoiceOver: ViewModifier {
    #if os(iOS)
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverIsOn
    #endif

    func body(content: Content) -> some View {
        #if os(iOS)
        content.id(voiceOverIsOn)
        #else
        content
        #endif
    }
}
