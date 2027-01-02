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

import SwiftUI
import SwiftData

// MARK: - AllNotesScreen

/// The whole note list (S-5b), now a Research destination rather than a Settings door (#1275).
///
/// A real `List` rather than a `Form` section, because this is the surface that has to stay
/// usable at three hundred notes. The filters the old pane crammed into a 180-point `HStack`
/// live here as labelled controls and gain a text field — the thing actually missing once the
/// list is long enough to need filtering at all.
///
/// ## Why it moved
/// It was reached through Settings ▸ Notes, a pane that held no settings at all — a list of content
/// behind a gear icon. #1275 moves the list to the Research tab, where the reader's other research
/// objects already live, and retires the pane on the precedent `SettingsPaneModel` set when
/// `.researchGuide` left for the same reason: "it is content, not a setting".
///
/// ## Two presentations, one screen
/// ``Presentation/sheet`` keeps the chrome the Settings door needed — a macOS header and a Done
/// footer, an iOS principal title — while ``Presentation/embedded`` drops all of it, because in
/// Research the surrounding split view or navigation stack supplies the title and the way back.
/// The list, its filters and its editor are identical either way.
///
/// Version history:
///   1.0 — S-5b: the Notes pane's one door
///   1.1 — #1275: moved out of `NotesSettingsView` into Research; gained ``Presentation``
///   1.2 — #1791: a delete removes every stored copy of the note
///   1.3 — Session 2026-10-25 (FRUS Explorer Light, S17b): the search field's filter is FRUSCoreKit's,
///          beside the snapshot's other filters (`NotesPaneSnapshot.filtered(project:tagId:query:)`)
///   1.4 — R6a (F4): follows the pane's snapshot while open, so another device's notes show without a
///          relaunch; its own read is kept only until the pane's next snapshot
///   1.5 — L173 (the owner's answer 794): *Delete Note?* points at the note's own row, where it pointed at the page
///   1.6 — L170 (the owner's answer 860): on iPhone and iPad each filter keeps its words whole. The two stand one under the
///          other where they don't fit side by side, and each has a label of the app's own over its menu
///   1.7 — 2027-01-01 (row L217, #2428; the owner's answer 1142): on a Mac ↑ and ↓ go from note to note, and Return opens one
///          (`ResearchRowList`)
struct AllNotesScreen: View {

    /// Where this screen is being shown, which decides only its chrome.
    enum Presentation {
        /// Presented modally with its own header/footer (the macOS Settings door; retired with the
        /// pane, kept because a sheet host may want it again).
        case sheet
        /// Embedded in a navigation container that supplies the title and the way back.
        case embedded
    }

    /// Which chrome to draw. Defaults to the historical sheet shape.
    var presentation: Presentation = .sheet

    /// The rows to browse. Passed in rather than re-fetched so the sheet and the pane behind it
    /// cannot disagree about what exists: Research re-reads it whenever its live query of the notes
    /// changes, which is how another device's notes reach this screen while it is open.
    let snapshot: NotesPaneSnapshot
    /// Called on appear and after a delete or an edit, so the pane re-reads.
    let onChanged: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState

    @State private var projectFilter: NotesPaneSnapshot.ProjectFilter = .any
    @State private var tagFilter: UUID?
    @State private var query = ""
    @State private var editingNote: ResearchNote?
    /// A snapshot this screen read itself after its own delete or edit, until the pane's next one
    /// arrives (R6a, F4).
    @State private var localSnapshot: NotesPaneSnapshot?

    /// The snapshot to render — the locally refreshed one between this screen's own delete or edit and
    /// the pane's next snapshot, otherwise the one handed in.
    private var current: NotesPaneSnapshot { localSnapshot ?? snapshot }

    /// The rows the filters and the search field leave, by FRUSCoreKit's rule
    /// (`NotesPaneSnapshot.filtered(project:tagId:query:)`).
    private var filtered: [NotesPaneSnapshot.Row] {
        current.filtered(project: projectFilter, tagId: tagFilter, query: query)
    }

    var body: some View {
        VStack(spacing: 0) {
            #if os(macOS)
            if presentation == .sheet {
                header
                Divider()
            }
            #endif
            filters
            Divider()
            list
            #if os(macOS)
            if presentation == .sheet {
                Divider()
                footer
            }
            #endif
        }
        // #1070's affordance. The field was three taps deep in Settings; #1275 makes it a top-level
        // Research destination, which is a material change in how often an iPhone reader meets a
        // search field with no way to put the keyboard away.
        .keyboardDismissBar()
        #if os(macOS)
        .frame(minWidth: presentation == .sheet ? 560 : 420,
               minHeight: presentation == .sheet ? 480 : 320)
        #else
        // Pushed, so the navigation bar carries the title and the count the macOS header block
        // draws for itself, and the system supplies the way back.
        //
        // **The principal item is sheet-only.** In the iPad two-pane Research layout the sidebar and
        // the detail are siblings inside ONE `NavigationStack`, so a `.principal` item installed
        // here writes into the same navigation bar the sidebar's own title uses — no other Research
        // detail does that, and `documentList` sets a plain `.navigationTitle` and nothing else.
        .navigationTitle(String(localized: "settings.notes.all.title", defaultValue: "All Notes"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                if presentation == .sheet {
                    VStack(spacing: 1) {
                        Text(String(localized: "settings.notes.all.title",
                                    defaultValue: "All Notes"))
                            .font(.headline)
                        Text(NotesPaneSnapshot.showingCount(shown: filtered.count,
                                                            of: current.total))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        #endif
        // R6a (F4): the pane re-reads on appear, rather than this screen reading a snapshot of its own,
        // which it drew in place of every later one: another device's notes reached Research's live
        // query and never this list, until the app was relaunched (R6, X2 and X3). And the pane's next
        // snapshot replaces the one this screen read after its own delete or edit.
        .task { onChanged() }
        .onChange(of: snapshot) { _, _ in localSnapshot = nil }
        .sheet(item: $editingNote, onDismiss: refresh) { note in
            ResearchNoteEditorView(
                documentId: note.documentId,
                volumeId: note.volumeId,
                activeProjectId: nil,
                noteToEdit: note,
                indexingPipeline: appState.indexingPipeline
            )
            .environment(appState)
        }
    }

    // MARK: - Pieces

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(String(localized: "settings.notes.all.title", defaultValue: "All Notes"))
                    .font(.headline)
                Text(NotesPaneSnapshot.showingCount(shown: filtered.count, of: current.total))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
    }

    private var filters: some View {
        #if os(macOS)
        macFilters
        #else
        // Stacked, not a row: three controls side by side do not fit an iPhone's width, and the
        // menu labels are the only thing telling the two pickers apart.
        VStack(spacing: 10) {
            // Each in the middle of its half where both are whole there, and one under the other where they aren't: at a large
            // text size, or with a long name chosen.
            LineOrColumn(line: .shares(upTo: [220, 200]), spacing: 12, rowSpacing: 10) {
                projectPicker
                tagPicker
            }
            searchField
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        #endif
    }

    #if os(macOS)
    private var macFilters: some View {
        HStack(spacing: 12) {
            projectPicker
            tagPicker
            searchField
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }
    #endif

    /// The projects to choose from, after the two choices that are no project.
    private var projectChoices: [(name: String, tag: NotesPaneSnapshot.ProjectFilter)] {
        [(String(localized: "settings.notes.filter.project.all", defaultValue: "All projects"), .any),
         (String(localized: "settings.notes.filter.project.unfiled", defaultValue: "Not in a project"), .unfiled)]
            + current.projects.map { ($0.name, .id($0.id)) }
    }

    /// The tags to choose from, after the choice that is none.
    private var tagChoices: [(name: String, tag: UUID?)] {
        [(String(localized: "settings.notes.filter.tag.all", defaultValue: "All tags"), nil)]
            + current.tags.map { ($0.name, $0.id) }
    }

    private var projectPicker: some View {
        filter(String(localized: "settings.notes.filter.project", defaultValue: "Project"),
               among: projectChoices, chosen: $projectFilter, upTo: 220)
    }

    private var tagPicker: some View {
        filter(String(localized: "settings.notes.filter.tag", defaultValue: "Tag"),
               among: tagChoices, chosen: $tagFilter, upTo: 200)
    }

    /// One of the two filters, a menu under the name chosen: a picker `width` points wide at most on the Mac, and on iPhone and
    /// iPad a menu with a label of the app's own.
    ///
    /// A picker in the menu style is a UIKit button there, which keeps the name's letters and none of its settings. In one width
    /// of four it breaks a name that fits on its line (measured on iOS 27.0): on an iPhone 17 at the usual text size, "All /
    /// projects", cut at the foot. In this label the name is SwiftUI's own text, with that button's spaces around it.
    private func filter<Choice: Hashable>(_ label: String, among choices: [(name: String, tag: Choice)],
                                          chosen: Binding<Choice>, upTo width: CGFloat) -> some View {
        let picker = Picker(label, selection: chosen) {
            ForEach(choices, id: \.tag) { choice in Text(choice.name).tag(choice.tag) }
        }
        #if os(macOS)
        return picker.frame(maxWidth: width)
        #else
        let name = choices.first { $0.tag == chosen.wrappedValue }?.name ?? ""
        return Menu {
            picker.pickerStyle(.inline).labelsHidden()
        } label: {
            HStack(spacing: 4) {
                Text(name)
                Image(systemName: "chevron.up.chevron.down").imageScale(.small)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .contentShape(Rectangle())
        }
        .accessibilityLabel(label)
        .accessibilityValue(name)
        #endif
    }

    private var searchField: some View {
        TextField(String(localized: "settings.notes.filter.search",
                         defaultValue: "Search notes…"), text: $query)
            .textFieldStyle(.roundedBorder)
            .frame(minWidth: 140)
            #if os(iOS)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            #endif
    }

    @ViewBuilder
    private var list: some View {
        if filtered.isEmpty {
            ContentUnavailableView(
                String(localized: "settings.notes.none.title", defaultValue: "No Notes"),
                systemImage: "note.text",
                description: Text(current.total == 0
                    ? String(localized: "settings.notes.empty",
                             defaultValue: "No notes yet. Notes you write from a document appear here.")
                    : String(localized: "settings.notes.none.filtered",
                             defaultValue: "No notes match the selected filters."))
            )
            .frame(maxHeight: .infinity)
        } else {
            ResearchRowList(items: filtered, open: edit) { row in
                Button { edit(row) } label: {
                    SettingsNavRow(label: row.title,
                                   detail: row.detail,
                                   value: row.lastModified.map {
                                       $0.formatted(date: .abbreviated, time: .omitted)
                                   },
                                   gray: AnyShapeStyle(ResearchRowColor(caption: .secondary)))
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .modifier(NoteRowDeletion { delete(row) })
            }
            .listStyle(.inset)
        }
    }

    private var footer: some View {
        HStack {
            Spacer()
            Button(String(localized: "settings.notes.done", defaultValue: "Done")) { dismiss() }
                .keyboardShortcut(.cancelAction)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
    }

    /// Opens a row's note in the editor, or reads the notes again where it's gone.
    private func edit(_ row: NotesPaneSnapshot.Row) {
        guard let note = NotesPaneSnapshot.note(id: row.id, in: modelContext) else {
            refresh()
            return
        }
        editingNote = note
    }

    // MARK: - Mutations

    private func delete(_ row: NotesPaneSnapshot.Row) {
        // Every stored copy of the note (#1791): deleting one would leave the note on the list,
        // shown from a copy that remains.
        guard let note = ResearchNote.copies(of: row.id, in: modelContext).first else {
            // Already gone — the snapshot is stale, so re-read instead of silently doing nothing.
            refresh()
            return
        }
        let volumeId = note.volumeId
        let documentId = note.documentId
        ResearchNote.deleteEveryCopy(of: note, in: modelContext)
        // Flush, so the cross-context @Query consumers (the Research window, Project Home)
        // see the removal promptly — the same reason ResearchNoteEditorView saves after delete.
        try? modelContext.save()
        // #1280: and tell the index. `note_text` is one column per DOCUMENT, so a deletion has to
        // rewrite it from the notes that REMAIN — or clear it when none do. Nothing else does this,
        // so before #1280 a deleted note stayed searchable indefinitely.
        pushRemainingNotesToFTS5(volumeId: volumeId, documentId: documentId)
        refresh()
    }

    /// Rewrites a document's indexed note text from the notes still on it, or clears it (#1280).
    private func pushRemainingNotesToFTS5(volumeId: String, documentId: String) {
        guard let pipeline = appState.indexingPipeline else { return }
        Task {
            await ResearchNote.reindexNoteText(volumeId: volumeId, documentId: documentId,
                                               in: modelContext, pipeline: pipeline)
        }
    }

    private func refresh() {
        localSnapshot = NotesPaneSnapshot.fetch(from: modelContext)
        onChanged()
    }
}

/// **Delete** in a note's context menu, which asks first.
///
/// The question hangs on the note's row, so that on iPhone and iPad its arrow points at the note it's about, and it
/// leaves with the row when another device deletes the note (L173, the owner's answer 794).
private struct NoteRowDeletion: ViewModifier {
    /// Deletes the row's note.
    let delete: () -> Void
    /// Whether the question is up.
    @State private var isAsking = false

    func body(content: Content) -> some View {
        content
            .contextMenu {
                Button(role: .destructive) {
                    isAsking = true
                } label: {
                    Label(NoteEditorDialogCopy.deleteAction, systemImage: "trash")
                }
            }
            .modifier(DeleteNoteConfirmation(isPresented: $isAsking, delete: delete))
    }
}
