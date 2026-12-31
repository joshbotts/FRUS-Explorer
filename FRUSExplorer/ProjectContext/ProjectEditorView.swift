// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import SwiftData

// MARK: - ProjectEditorView

/// Sheet for creating a new `Project` or editing an existing one.
///
/// Pass `projectToEdit: nil` to create a new project. Pass a `Project` instance
/// to edit it in place. The `onSaved` callback is invoked after the save so the
/// caller can reload its project list.
///
/// ## Toolbar (iOS) / button bar (macOS)
/// - Cancel: dismisses without saving
/// - Save: disabled when name is empty; persists and dismisses
///
/// ## Platform layout
/// iOS keeps `NavigationStack` + toolbar. The macOS body follows the codebase's
/// documented sheet pattern (UI audit gap 11): plain `VStack` with a header row,
/// the shared `Form`, and a bottom Cancel/Save button bar — `NavigationStack`
/// inside a macOS sheet can push Form content outside the visible bounds.
///
/// ## Accessibility
/// - Name field labeled "Project name"
/// - Research question editor labeled "Research question"
///
/// Version history:
///   1.0 — Session 15: initial implementation
///   1.1 — Session 2026-07-04 (macOS UI audit gap 11): macOS body normalized to
///          VStack + bottom button bar; shared `editorForm` extracted
///   1.2 — S-3b: a "Manage" section carries Merge and Delete as visible rows, so the two
///          destructive project actions stop being swipe- and long-press-only on iOS and
///          ellipsis-menu-only on macOS. The host still presents the merge picker.
///   1.3 — L174 (the owner's answers 788, 794 and 813): Delete Project's question names the project, says what goes with
///          it and what stays, and hangs on the button, so its arrow points there
///   1.4 — L212: Save writes only what the reader changed in the form, and the rest follows the project while the form stands
///          open (``FormText``)
struct ProjectEditorView: View {

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState
    /// The window this editor is presented in — the second-project nudge is addressed to it
    /// (F-20), so a multi-window iPad shows the alert once, where the user just acted.
    @Environment(\.sceneID) private var sceneID
    /// The once-ever gate for the second-project nudge (#377 Phase 5), read here so the signal is
    /// set ONLY when the nudge would actually show — never left stale after it has already fired.
    @AppStorage("frus.hasShownSecondProjectNudge") private var hasShownSecondProjectNudge = false

    let projectToEdit: Project?
    let onSaved: (() -> Void)?
    /// Whether the macOS layout shows its own inline title row. True for sheet presentations (the
    /// Settings pane); the macOS New Project *window* (#377 Phase 5) passes false because its window
    /// titlebar already reads "New Project", so an inline headline would duplicate it.
    let showsInlineHeader: Bool
    /// Asked to merge this project into another (S-3b). The editor dismisses first and the host
    /// presents the picker — a sheet presented from inside a sheet is a layout hazard on macOS, and
    /// the host already owns `MergeProjectSheet`. `nil` hides the row.
    let onMergeRequested: ((Project) -> Void)?
    /// Called after the project has been deleted, so the host can clear its selection (S-3b).
    /// `nil` hides the Delete row.
    let onDeleted: (() -> Void)?
    /// How many projects exist, so Merge can disable itself when there is nothing to merge into.
    let peerProjectCount: Int

    @State private var name: FormText
    @State private var researchQuestion: FormText
    /// The question Delete Project asks (`DeleteQuestion`, L174), written as it is asked.
    @State private var deleteQuestion: DeleteQuestion?
    @State private var showDeleteConfirmation = false

    init(projectToEdit: Project? = nil,
         onSaved: (() -> Void)? = nil,
         showsInlineHeader: Bool = true,
         onMergeRequested: ((Project) -> Void)? = nil,
         onDeleted: (() -> Void)? = nil,
         peerProjectCount: Int = 0) {
        self.projectToEdit = projectToEdit
        self.onSaved = onSaved
        self.showsInlineHeader = showsInlineHeader
        self.onMergeRequested = onMergeRequested
        self.onDeleted = onDeleted
        self.peerProjectCount = peerProjectCount
        _name = State(initialValue: FormText(projectToEdit?.name ?? ""))
        _researchQuestion = State(initialValue: FormText(projectToEdit?.researchQuestion ?? ""))
    }

    /// Localized sheet title — "New Project" or "Edit Project".
    private var editorTitle: String {
        projectToEdit == nil
            ? String(localized: "project.editor.title.new",
                     defaultValue: "New Project")
            : String(localized: "project.editor.title.edit",
                     defaultValue: "Edit Project")
    }

    /// The project's two texts as they're stored now, or `nil` for a new project, or for one that's gone: a deleted record's values
    /// may no longer be read, and the form is drawn once more while its sheet closes.
    private var stored: [String]? {
        guard let project = projectToEdit, !project.isDeleted, project.modelContext != nil else { return nil }
        return [project.name, project.researchQuestion ?? ""]
    }

    /// Whether Save is disabled (empty project name).
    private var saveDisabled: Bool {
        name.trimmed.isEmpty
    }

    var body: some View {
        #if os(macOS)
        macBody
        #else
        iOSBody
        #endif
    }

    // MARK: - Platform bodies

    #if os(macOS)
    /// macOS-native sheet layout (UI audit gap 11): header row + shared form +
    /// bottom Cancel/Save bar — no `NavigationStack` chrome inside the sheet.
    private var macBody: some View {
        VStack(spacing: 0) {
            if showsInlineHeader {
                HStack {
                    Text(editorTitle)
                        .font(.headline)
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 12)

                Divider()
            }

            editorForm
                .formStyle(.grouped)

            Divider()

            HStack {
                Button(String(localized: "project.editor.cancel",
                              defaultValue: "Cancel")) {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Spacer()

                Button(String(localized: "project.editor.save",
                              defaultValue: "Save")) {
                    saveProject()
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(saveDisabled)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
        }
        .frame(minWidth: 420, minHeight: 300)
    }
    #else
    /// iOS sheet layout — `NavigationStack` with an inline title and toolbar.
    private var iOSBody: some View {
        NavigationStack {
            editorForm
                .navigationTitle(editorTitle)
                // #861: the Research Question editor is multi-line, so Return inserts a newline.
                .keyboardDismissBar()
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(String(localized: "project.editor.cancel",
                                      defaultValue: "Cancel")) {
                            dismiss()
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button(String(localized: "project.editor.save",
                                      defaultValue: "Save")) {
                            saveProject()
                            dismiss()
                        }
                        .disabled(saveDisabled)
                    }
                }
        }
        .presentationDetents([.medium, .large])
    }
    #endif

    /// The name + research-question form shared by both platform bodies.
    private var editorForm: some View {
        Form {
            Section(String(localized: "project.editor.name.header",
                           defaultValue: "Name")) {
                TextField(
                    String(localized: "project.editor.name.placeholder",
                           defaultValue: "Project name"),
                    text: $name.text
                )
                .accessibilityLabel(
                    String(localized: "project.editor.name.a11y",
                           defaultValue: "Project name")
                )
            }

            Section(String(localized: "project.editor.question.header",
                           defaultValue: "Research Question")) {
                TextEditor(text: $researchQuestion.text)
                    .frame(minHeight: 100)
                    .accessibilityLabel(
                        String(localized: "project.editor.question.a11y",
                               defaultValue: "Research question")
                    )
            }

            manageSection
        }
        // L212: what another device changes in the project comes in, where the reader hasn't changed it here.
        .onChange(of: stored) { _, stored in
            guard let stored else { return }
            name.follow(stored[0])
            researchQuestion.follow(stored[1])
        }
    }

    /// Merge and Delete, as visible rows rather than a swipe or a context menu (S-3b).
    ///
    /// Before this, deleting a project on iOS meant knowing to swipe a row, and merging meant
    /// knowing to touch and hold it; the list's own footer had to explain both gestures. An action
    /// a footer has to teach is an action nobody finds. Shown only when editing an existing
    /// project — there is nothing to merge or delete while creating one.
    @ViewBuilder
    private var manageSection: some View {
        if let project = projectToEdit, onMergeRequested != nil || onDeleted != nil {
            Section {
                if let onMergeRequested {
                    Button {
                        dismiss()
                        onMergeRequested(project)
                    } label: {
                        Label(String(localized: "project.editor.merge",
                                     defaultValue: "Merge into Another Project…"),
                              systemImage: "arrow.triangle.merge")
                    }
                    .rowIconDims()
                    .disabled(peerProjectCount < 2)
                }
                if onDeleted != nil {
                    Button(role: .destructive) {
                        deleteQuestion = .project(named: project.name)
                        showDeleteConfirmation = true
                    } label: {
                        Label(String(localized: "project.editor.delete",
                                     defaultValue: "Delete Project"),
                              systemImage: "trash")
                    }.destructiveRowColor()
                    // On the button, so that an iPhone's and an iPad's question points at it (L174, answers 788 and 794).
                    .asksToDelete(deleteQuestion, isPresented: $showDeleteConfirmation) {
                        ProjectAdminService.delete(project, context: modelContext, appState: appState)
                        onDeleted?()
                        dismiss()
                    }
                }
            } header: {
                Text(String(localized: "project.editor.manage.header", defaultValue: "Manage"))
            } footer: {
                Text(peerProjectCount < 2
                     ? String(localized: "project.editor.manage.footer.only",
                              defaultValue: "Merging needs a second project to merge into. Deleting keeps your notes, collections, and history — it only unlinks them from this project.")
                     : String(localized: "project.editor.manage.footer",
                              defaultValue: "Merging moves everything filed here into the project you choose. Deleting keeps your notes, collections, and history — it only unlinks them from this project."))
            }
        }
    }

    // MARK: - Save

    /// Writes onto `project` what the reader changed in the form, and nothing else (L212).
    static func write(name: FormText, researchQuestion: FormText, to project: Project) {
        if name.isChanged { project.name = name.trimmed }
        if researchQuestion.isChanged { project.researchQuestion = researchQuestion.trimmed.isEmpty ? nil : researchQuestion.trimmed }
    }

    private func saveProject() {
        let trimmedName = name.trimmed
        let trimmedQ = researchQuestion.trimmed
        if let project = projectToEdit {
            Self.write(name: name, researchQuestion: researchQuestion, to: project)
        } else {
            let project = Project(
                name: trimmedName,
                researchQuestion: trimmedQ.isEmpty ? nil : trimmedQ
            )
            modelContext.insert(project)
            // #377 Phase 5 follow-up: make the newly created project the active one — creating a
            // project is an act of switching to it (most visible from the macOS Research ▸ New Project
            // command, which sits beside Switch Project). Only the create branch activates; editing an
            // existing project leaves the active project unchanged, and onboarding's default project
            // is created on a separate path.
            appState.activeProjectId = project.id
            // #377 Phase 5: on reaching a 2nd project (and only if the nudge hasn't already been
            // shown), signal the one-time "open Project Home?" nudge, carrying the new project's id.
            // The local-context fetch reflects the just-inserted, pre-autosave project. `shouldNudge`
            // is the single, unit-tested decision; checking `hasShown` here means the signal is never
            // left set after the nudge has fired.
            let projectCount = (try? modelContext.fetch(FetchDescriptor<Project>()).count) ?? 0
            if SecondProjectNudge.shouldNudge(projectCount: projectCount,
                                              alreadyShown: hasShownSecondProjectNudge) {
                // F-20: addressed to the window this editor is in, so a Stage-Manager setup
                // shows the alert once, where the user just acted — not in every open window.
                appState.pendingSecondProjectNudge = Handoff(target: sceneID ?? .anyWindow,
                                                             payload: project.id)
            }
        }
        onSaved?()
        #if DEBUG
        print("[ProjectContext] Saved project '\(trimmedName)'")
        #endif
    }
}

// MARK: - FormText

/// A text that a form holds until Save, with what it was when the form took it (L212).
///
/// Save writes it only where the reader has changed it. A form that wrote all its texts put back a project's name that another
/// device had changed while the form stood open, when only the question was edited here.
///
/// Version history:
///   1.0 — L212: initial implementation
struct FormText: Equatable {

    /// The text as it is in the form.
    var text: String
    /// What it was when the form took it.
    private(set) var opening: String

    /// Takes `text` from what is stored.
    init(_ text: String) {
        self.text = text
        opening = text
    }

    /// Takes what another device has made of it since, where the reader hasn't changed it here.
    mutating func follow(_ stored: String) {
        if !isChanged { text = stored }
        opening = stored
    }

    /// Whether the reader has changed it here.
    var isChanged: Bool { trimmed != opening.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// The text as it's stored: without spaces or empty lines at either end.
    var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
}
