// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import SwiftData

// Same settings as… (L47; the Collections design's candidate 9, decision 164): a document's settings given to other
// documents of its collection, from the document's row in the outline — its menu, and a VoiceOver action, **Same
// Settings for Others…**, on the iPhone, the iPad and the Mac. The rule over values, which eight choices travel and that
// nothing else does, is FRUSCoreKit's (`CollectionEntryChoices`); the writes to the SwiftData entries, *Undo* and the
// sheet are here.

// MARK: - CollectionEntry's choices

extension CollectionEntry {

    /// The document's own choices for the eight settings *Same settings as…* gives (L47), as stored: the kit's rule over
    /// the entry's values (`CollectionEntryChoices(of:)`).
    var sameSettingsChoices: CollectionEntryChoices {
        CollectionEntryChoices(of: CollectionEntryExport(self))
    }

    /// Writes `choices` in place of the document's own eight, and nothing else: never its title, its date line, which
    /// of its notes and highlights print, or its headnote's text (the third review's J1). A choice that follows clears
    /// the document's own value for that setting, so it follows too.
    ///
    /// - Parameter choices: The choices to take.
    func takeSameSettings(_ choices: CollectionEntryChoices) {
        bodyDepthOverride = choices.bodyDepth
        summaryPromptIdOverride = choices.summaryPromptId
        includeFootnotesOverride = choices.footnotes
        includeSourceNoteOverride = choices.sourceNote
        includeRelatedDocuments = choices.seeAlso
        includeNotesOverride = choices.notes
        applyHighlightsOverride = choices.highlights
        includeHeadnote = choices.headnote
    }
}

// MARK: - CollectionSameSettings's writes

/// *Same settings as…*'s writes over the SwiftData entries (L47), and their *Undo*.
///
/// Version history:
///   1.0 — L47: initial implementation
@MainActor
enum CollectionSameSettingsWrite {

    /// What *Undo* writes back: each target's own eight as they were, by its id.
    struct Undo {
        /// Each target's choices before the copy.
        let before: [UUID: CollectionEntryChoices]
    }

    /// Gives `targets` `source`'s eight choices (`CollectionEntryChoices`), and returns what *Undo* needs and how many
    /// of the targets had another choice for one of the eight. The caller saves.
    ///
    /// - Parameters:
    ///   - source: The document whose settings are given.
    ///   - targets: The documents that take them; the source itself, if among them, is left as it is.
    /// - Returns: *Undo*, and how many targets changed.
    static func apply(from source: CollectionEntry, to targets: [CollectionEntry]) -> (undo: Undo, changed: Int) {
        let choices = source.sameSettingsChoices
        var before: [UUID: CollectionEntryChoices] = [:]
        var changed = 0
        for target in targets where target.id != source.id && target.entryKind == .document {
            let own = target.sameSettingsChoices
            before[target.id] = own
            if !own.differences(from: choices).isEmpty { changed += 1 }
            target.takeSameSettings(choices)
        }
        return (Undo(before: before), changed)
    }

    /// Writes back each target's choices as they were before the copy, for those `entries` still holds.
    static func undo(_ undo: Undo, in entries: [CollectionEntry]) {
        for entry in entries {
            if let choices = undo.before[entry.id] { entry.takeSameSettings(choices) }
        }
    }
}

// MARK: - CollectionSameSettingsRequest

/// What the outline hands *Same settings as…*'s sheet (L47): the document whose settings are given and the names its
/// rows go by, carried in the item so that the sheet never reads a stale copy of the editor's state (the
/// `.sheet(item:)` trap of #862).
struct CollectionSameSettingsRequest: Identifiable {
    /// The source document's entry id, which identifies the request.
    let sourceId: UUID
    /// The editor's indexed headers, keyed `"volumeId/documentId"`, for the rows' names.
    let headers: [String: String]

    var id: UUID { sourceId }
}

// MARK: - CollectionSameSettingsSheet

/// **Same settings as…** (L47): one document's settings given to other documents of its collection.
///
/// It says what is given, each of the eight with the source's choice as its settings show it, and what never is; lists
/// the collection's other documents, each chosen with a tap, with *Choose All*; and gives the chosen ones the settings,
/// saying where it did so how many changed, with *Undo*, while the sheet is open, the line brought into view. The
/// direction is the source's: the sheet opens from the document whose settings are given, and the documents chosen take
/// them.
///
/// Version history:
///   1.0 — L47: initial implementation
///   1.1 — 2026-12-21 (row L169, the owner's answer 728): a mark that follows a quotation goes inside its closing
///         quotation mark
struct CollectionSameSettingsSheet: View {
    /// The collection the documents are in.
    let collection: Collection
    /// The source and the rows' names.
    let request: CollectionSameSettingsRequest

    @Environment(\.dismiss) private var dismiss
    @Query(sort: \SummarizationPrompt.createdAt) private var allPrompts: [SummarizationPrompt]

    /// The documents chosen to take the settings.
    @State private var chosen: Set<UUID> = []
    /// The last copy made while the sheet is open, for its line and *Undo*.
    @State private var lastCopy: (sentence: String, undo: CollectionSameSettingsWrite.Undo)?
    /// How many copies the sheet has made, which brings each one's line into view.
    @State private var copies = 0

    /// The id of the line a copy writes, which the sheet scrolls to: under *Give*, it can fall below the fold of the
    /// iPad's form sheet, and the line and its *Undo* stand in view where the choice was made (the third review's J17,
    /// as step 1's line does).
    static let changeLineID = "collection.sameSettings.change"

    var body: some View {
        #if os(macOS)
        VStack(spacing: 0) {
            scrollingForm
            Divider()
            HStack {
                Spacer()
                Button(String(localized: "common.done", defaultValue: "Done")) { dismiss() }
                    .keyboardShortcut(.defaultAction)
                    .accessibilityIdentifier("collection.sameSettings.done")
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .frame(minWidth: 460, minHeight: 520)
        #else
        NavigationStack {
            scrollingForm
                .navigationTitle(Self.title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(String(localized: "common.done", defaultValue: "Done")) { dismiss() }
                            .accessibilityIdentifier("collection.sameSettings.done")
                    }
                }
        }
        #endif
    }

    /// The sheet's form, which brings the line a copy writes into view.
    private var scrollingForm: some View {
        ScrollViewReader { proxy in
            Form { content }
                .formStyle(.grouped)
                .onChange(of: copies) { _, _ in
                    // A turn later, so the line the copy adds is in the list to scroll to.
                    Task { @MainActor in withAnimation { proxy.scrollTo(Self.changeLineID, anchor: .bottom) } }
                }
        }
    }

    /// The sheet's title, its action's name without the ellipsis.
    static var title: String {
        String(localized: "collection.sameSettings.title", defaultValue: "Same Settings for Others")
    }

    /// The action's name on a document's row and to VoiceOver, on every platform.
    static var actionTitle: String {
        String(localized: "collection.sameSettings.action", defaultValue: "Same Settings for Others…")
    }

    // MARK: Content

    @ViewBuilder
    private var content: some View {
        if let source {
            let targets = targets(of: source)
            Section {
                ForEach(CollectionEntryChoices.settings, id: \.self) { setting in
                    LabeledContent(setting.displayName, value: choiceWords(setting, of: source))
                        .accessibilityIdentifier("collection.sameSettings.setting.\(setting.rawValue)")
                }
            } header: {
                Text(String(format: String(localized: "collection.sameSettings.source.header %@",
                                           defaultValue: "The settings of %@"), name(of: source)))
            } footer: {
                Text(String(localized: "collection.sameSettings.source.footer",
                            defaultValue: "Gives the eight settings above, as they are here. A setting on “Follow” stays “Follow,” so a document elsewhere in the collection may get a different value. Titles, date lines, selected notes and highlights, and headnote text are never changed."))
            }

            Section {
                if targets.isEmpty {
                    Text(String(localized: "collection.sameSettings.none",
                                defaultValue: "This collection has no other document to give these settings to."))
                        .foregroundStyle(.secondary)
                }
                ForEach(targets, id: \.id) { target in
                    targetRow(target)
                }
                if targets.count > 1 {
                    Button(chosen.count == targets.count
                           ? String(localized: "collection.setting.own.chooseNone", defaultValue: "Choose None")
                           : String(localized: "collection.setting.own.chooseAll", defaultValue: "Choose All")) {
                        chosen = chosen.count == targets.count ? [] : Set(targets.map(\.id))
                    }
                    .accessibilityIdentifier("collection.sameSettings.chooseAll")
                }
            } header: {
                Text(String(localized: "collection.sameSettings.targets.header", defaultValue: "Give them to"))
            }

            Section {
                Button {
                    give(from: source, to: targets.filter { chosen.contains($0.id) })
                } label: {
                    Text(chosen.isEmpty
                         ? String(localized: "collection.sameSettings.give.none", defaultValue: "Give These Settings")
                         : CountCopy.phrase(
                            chosen.count,
                            one: String(localized: "collection.sameSettings.give.one",
                                        defaultValue: "Give %@ Document These Settings"),
                            many: String(localized: "collection.sameSettings.give.many",
                                         defaultValue: "Give %@ Documents These Settings")))
                }
                .disabled(chosen.isEmpty)
                .accessibilityIdentifier("collection.sameSettings.give")
                if let lastCopy {
                    CollectionChangeLine(sentence: lastCopy.sentence, identifier: Self.changeLineID) {
                        CollectionSameSettingsWrite.undo(lastCopy.undo, in: documentEntries)
                        try? collection.modelContext?.save()
                        self.lastCopy = nil
                    }
                    .id(Self.changeLineID)
                }
            }
        } else {
            // The source was deleted, on another device or in another window, while the sheet was open.
            Text(String(localized: "collection.sameSettings.gone",
                        defaultValue: "This document is no longer in the collection."))
                .foregroundStyle(.secondary)
        }
    }

    /// One document that can take the settings: its name and volume, chosen with a tap.
    private func targetRow(_ target: CollectionEntry) -> some View {
        let isChosen = chosen.contains(target.id)
        return Button {
            if isChosen { chosen.remove(target.id) } else { chosen.insert(target.id) }
        } label: {
            HStack(spacing: 10) {
                Image(systemName: isChosen ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isChosen ? Color.accentColor : .secondary)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(name(of: target))
                    Text(verbatim: "\(target.volumeId) · \(target.documentId)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isChosen ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("collection.sameSettings.target")
    }

    // MARK: The model

    /// The collection's live entries, deleted ones left out.
    private var documentEntries: [CollectionEntry] {
        guard !collection.isDeleted, collection.modelContext != nil else { return [] }
        return (collection.documentEntries ?? []).filter { !$0.isDeleted && $0.modelContext != nil }
    }

    /// The source's entry, while the collection holds it.
    private var source: CollectionEntry? {
        documentEntries.first { $0.id == request.sourceId }
    }

    /// The documents that can take the source's settings, in the outline's order: the kit's rule over the entries'
    /// values (`CollectionSameSettings.targets`), mapped back to the entries.
    private func targets(of source: CollectionEntry) -> [CollectionEntry] {
        let byId = Dictionary(documentEntries.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return CollectionSameSettings.targets(for: source.id, in: documentEntries.map(CollectionEntryExport.init))
            .compactMap { byId[$0.id] }
    }

    /// A row's name, as the outline's list of the rows that set their own names it.
    private func name(of entry: CollectionEntry) -> String {
        CollectionOwnSettings.rowName(entry, headers: request.headers)
    }

    /// The source's choice for `setting`, in the words its settings show: its own value, or what it follows.
    private func choiceWords(_ setting: CollectionSetting, of source: CollectionEntry) -> String {
        if CollectionOwnSettings.ownValue(setting, of: source) != nil {
            return CollectionOwnSettings.valueName(setting, of: source, promptName: promptName)
        }
        return CollectionOwnSettings.followedWords(setting, by: source, promptName: promptName)
    }

    /// A prompt's name by its id, or *None* where no prompt has it.
    private func promptName(_ id: UUID) -> String {
        allPrompts.first { $0.id == id }?.name
            ?? String(localized: "collection.inspector.override.prompt.none", defaultValue: "None")
    }

    /// Gives `targets` the source's settings, saves, and writes the line with *Undo*.
    private func give(from source: CollectionEntry, to targets: [CollectionEntry]) {
        guard !targets.isEmpty else { return }
        let result = CollectionSameSettingsWrite.apply(from: source, to: targets)
        try? collection.modelContext?.save()
        lastCopy = (CollectionSameSettings.doneSentence(count: targets.count, changed: result.changed,
                                                        source: name(of: source)),
                    result.undo)
        copies += 1
    }
}
