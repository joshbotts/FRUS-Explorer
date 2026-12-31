// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import SwiftData

// MARK: - NewPromptRequest

/// What a New Prompt sheet opens with: the copy Use as Template or Duplicate made, or nothing,
/// for New Prompt… (#1590).
///
/// The item both Summarization panes present the editor from, with `.sheet(item:)`. Each used to
/// keep the copy in one `@State` and a Bool for the sheet in another, and read the copy only
/// inside the sheet's content closure. Their bodies had never read it, so setting it did not
/// re-run them, and the sheet was built from the closure made before the tap: the first Use as
/// Template or Duplicate of a visit opened a blank New Prompt under Choose a Template, and the
/// second worked. An item carries the copy to the sheet as its argument. `BrowserView`'s
/// `SemanticMapSheetItem` records the same measurement, and #862 the `.sheet(item:)` form of it.
///
/// Version history:
///   1.0 — 2026-10-09: #1590 — initial implementation
struct NewPromptRequest: Identifiable {
    /// A new identity for each request, so two requests in a row are two presentations.
    let id = UUID()
    /// The copy the editor opens filled in from, or `nil` for a blank prompt, which opens under
    /// Choose a Template.
    let template: PromptTemplate?
}

// MARK: - PromptEditorView

/// Sheet-based editor for creating or editing a user `SummarizationPrompt`.
///
/// ## Modes
/// - Create: `promptToEdit == nil`. Template picker shown on first appear.
/// - Edit: `promptToEdit` is an existing user prompt. Fields pre-populated.
///
/// Standard prompts (`isStandard == true`) are read-only and cannot be opened
/// in this editor.
///
/// ## Template Picker
/// A "Use Template" button opens `TemplatePickerSheet`, which pre-populates
/// the prompt text and schema fields from one of the seven standard templates.
/// In edit mode the button is available as a "Reset to Template" action.
///
/// ## Schema Builder
/// When Output Format is set to Structured, a `SchemaBuilderSection` appears
/// allowing the user to add, remove, and rename fields.
///
/// ## Another device (L212)
/// Save writes only what was changed here: the name, or the instructions, which are the text with its format and fields. It wrote
/// all four, so a name that another device had given the prompt while the sheet stood open went back when only the text was
/// edited. What nobody has changed here follows the prompt.
///
/// Version history:
///   1.0 — Session 20: initial implementation
///   1.1 — L212: what is saved is what was changed, and the rest follows the prompt. A prompt that was deleted while its form stood
///          open is kept where something was changed
struct PromptEditorView: View {

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let promptToEdit: SummarizationPrompt?
    /// When set and `promptToEdit == nil`, pre-populates the editor from this template
    /// without showing the template picker sheet (used by "Use as Template" flows).
    let initialTemplate: PromptTemplate?

    // MARK: - Editor State

    @State private var name = FormText("")
    @State private var promptText: String = ""
    @State private var isStructured: Bool = false
    @State private var schemaFields: [EditableField] = []

    /// What a prompt asks for and in what form, which are one thing: its text speaks of its fields by name.
    struct Instructions: Equatable {
        /// The prompt's text.
        var text: String
        /// Prose, or a set of fields.
        var format: ResponseFormat

        /// The fields, or `nil` for prose.
        var schema: StructuredSummarySchema? {
            if case .structured(let schema) = format { schema } else { nil }
        }
    }

    /// The prompt's instructions when the form took them, beside which what was changed here is told.
    @State private var opening: Instructions?
    /// The stored prompt that the form was opened on, by what is told of it once it's gone, or `nil` for a new one.
    @State private var opened: (id: UUID, createdAt: Date?)?

    @State private var showTemplatePicker: Bool = false

    // MARK: - Init

    init(promptToEdit: SummarizationPrompt? = nil, initialTemplate: PromptTemplate? = nil) {
        self.promptToEdit = promptToEdit
        self.initialTemplate = initialTemplate
    }

    var body: some View {
        #if os(macOS)
        macBody
        #else
        iOSBody
        #endif
    }

    // MARK: - macOS Body
    // NavigationStack inside a macOS sheet can push Form content outside the visible
    // bounds. Use a plain VStack with explicit button bar instead.

    #if os(macOS)
    private var macBody: some View {
        VStack(spacing: 0) {
            HStack {
                Text(promptToEdit == nil
                     ? String(localized: "prompt.editor.title.new", defaultValue: "New Prompt")
                     : String(localized: "prompt.editor.title.edit", defaultValue: "Edit Prompt"))
                    .font(.headline)
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 12)

            Divider()

            Form {
                nameSection
                templateSection
                promptTextSection
                outputFormatSection
                if isStructured {
                    SchemaBuilderSection(fields: $schemaFields)
                }
            }
            .formStyle(.grouped)

            Divider()

            HStack {
                Button(String(localized: "prompt.editor.toolbar.cancel", defaultValue: "Cancel")) {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)

                Spacer()

                Button(String(localized: "prompt.editor.toolbar.save", defaultValue: "Save")) {
                    save()
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(name.trimmed.isEmpty
                          || promptText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
        }
        .frame(minWidth: 560, minHeight: 460)
        .sheet(isPresented: $showTemplatePicker) {
            TemplatePickerSheet(onSelect: applyTemplate)
        }
        .onAppear {
            if let p = promptToEdit {
                opened = (p.id, p.createdAt)
                name = FormText(p.name)
                take(Instructions(text: p.promptText, format: p.responseFormat))
            } else if let template = initialTemplate {
                applyTemplate(template)
            } else {
                showTemplatePicker = true
            }
        }
        .onChange(of: storedName) { _, stored in follow(name: stored) }
        .onChange(of: storedInstructions) { _, stored in follow(stored) }
    }
    #endif

    // MARK: - iOS Body

    private var iOSBody: some View {
        NavigationStack {
            Form {
                nameSection
                templateSection
                promptTextSection
                outputFormatSection
                if isStructured {
                    SchemaBuilderSection(fields: $schemaFields)
                }
            }
            .navigationTitle(
                promptToEdit == nil
                    ? String(localized: "prompt.editor.title.new",
                             defaultValue: "New Prompt")
                    : String(localized: "prompt.editor.title.edit",
                             defaultValue: "Edit Prompt")
            )
            .keyboardDismissBar()
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { editorToolbar }
            .sheet(isPresented: $showTemplatePicker) {
                TemplatePickerSheet(onSelect: applyTemplate)
            }
        }
        .onAppear {
            if let p = promptToEdit {
                opened = (p.id, p.createdAt)
                name = FormText(p.name)
                take(Instructions(text: p.promptText, format: p.responseFormat))
            } else if let template = initialTemplate {
                applyTemplate(template)
            } else {
                showTemplatePicker = true
            }
        }
        .onChange(of: storedName) { _, stored in follow(name: stored) }
        .onChange(of: storedInstructions) { _, stored in follow(stored) }
    }

    // MARK: - Another device (L212)

    /// The prompt's name as it's stored now, or `nil` for a new prompt, or for one that's gone.
    private var storedName: String? { promptToEdit?.whileReadable?.name }

    /// Its instructions, likewise.
    private var storedInstructions: Instructions? {
        promptToEdit?.whileReadable.map { Instructions(text: $0.promptText, format: $0.responseFormat) }
    }

    /// Takes the name that another device gave the prompt, unless it was changed here.
    private func follow(name stored: String?) {
        if let stored { name.follow(stored) }
    }

    /// Takes the instructions that another device gave the prompt, unless they were changed here.
    private func follow(_ stored: Instructions?) {
        guard let stored else { return }
        if instructions == opening { take(stored) } else { opening = stored }
    }

    /// Puts `stored`, the prompt's own instructions, into the form.
    private func take(_ stored: Instructions) {
        let fields = (stored.schema?.fields ?? []).map { EditableField(name: $0.name, description: $0.description) }
        promptText = stored.text
        isStructured = stored.schema != nil
        schemaFields = fields
        // Worked out, and not read back from the form, whose own values may be the old ones until it's drawn again.
        opening = Self.instructions(text: stored.text, fields: stored.schema == nil ? nil : fields)
    }

    /// The instructions as the form has them, and as Save stores them.
    private var instructions: Instructions { Self.instructions(text: promptText, fields: isStructured ? schemaFields : nil) }

    /// What the form stores of `text` and `fields`, or of the text alone where it asks for prose: no space at either end of a text,
    /// and no field without a name.
    static func instructions(text: String, fields: [EditableField]?) -> Instructions {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let fields else { return Instructions(text: text, format: .general) }
        let named = fields
            .filter { !$0.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .map { StructuredSummarySchema.Field(name: $0.name.trimmingCharacters(in: .whitespacesAndNewlines),
                                                 description: $0.description.trimmingCharacters(in: .whitespacesAndNewlines)) }
        return Instructions(text: text, format: .structured(schema: StructuredSummarySchema(fields: named)))
    }

    /// Writes onto `prompt` what the reader changed in the form, and nothing else.
    static func write(name: FormText, instructions: Instructions, since opening: Instructions?, to prompt: SummarizationPrompt) {
        if name.isChanged { prompt.name = name.trimmed }
        guard instructions != opening else { return }
        prompt.promptText = instructions.text
        prompt.responseFormat = instructions.format
        prompt.schema = instructions.schema
    }

    /// Saves the form onto the prompt that it was opened on.
    ///
    /// One that was deleted while the form stood open, on another device or in another window here, is kept where something was
    /// changed: a prompt of the same id and day, with what the form holds, so that a summary or a collection that names it finds it.
    /// Where nothing was changed it stays deleted. **Save** stored nothing in either case, and said nothing (L212).
    static func save(name: FormText, instructions: Instructions, since opening: Instructions?, onto prompt: SummarizationPrompt,
                     openedAs opened: (id: UUID, createdAt: Date?), in context: ModelContext) {
        let id = opened.id, stored: SummarizationPrompt?
        do {
            stored = try prompt.stillStored(among: FetchDescriptor(predicate: #Predicate { $0.id == id }), in: context)
        } catch {
            // Where the store can't be read, the prompt is taken to be there.
            stored = prompt.whileReadable
        }
        if let stored {
            write(name: name, instructions: instructions, since: opening, to: stored)
        } else if name.isChanged || instructions != opening {
            let kept = newPrompt(name: name, instructions: instructions)
            kept.id = opened.id
            kept.createdAt = opened.createdAt
            context.insert(kept)
        }
    }

    /// A prompt of the reader's own with what the form holds, in no context yet.
    private static func newPrompt(name: FormText, instructions: Instructions) -> SummarizationPrompt {
        SummarizationPrompt(name: name.trimmed, promptText: instructions.text, responseFormat: instructions.format,
                            isStandard: false, schema: instructions.schema)
    }

    // MARK: - Sections

    @ViewBuilder
    private var nameSection: some View {
        Section(String(localized: "prompt.editor.name.header", defaultValue: "Name")) {
            TextField(
                String(localized: "prompt.editor.name.placeholder",
                       defaultValue: "Prompt name"),
                text: $name.text
            )
            .accessibilityLabel(
                String(localized: "prompt.editor.name.a11y", defaultValue: "Prompt name")
            )
        }
    }

    @ViewBuilder
    private var templateSection: some View {
        Section {
            Button {
                showTemplatePicker = true
            } label: {
                Label(
                    promptToEdit == nil
                        ? String(localized: "prompt.editor.template.use",
                                 defaultValue: "Use Template")
                        : String(localized: "prompt.editor.template.reset",
                                 defaultValue: "Replace with a Template…"),
                    systemImage: "doc.on.doc"
                )
            }
        }
    }

    @ViewBuilder
    private var promptTextSection: some View {
        Section(String(localized: "prompt.editor.promptText.header",
                       defaultValue: "Prompt Text")) {
            TextEditor(text: $promptText)
                .frame(minHeight: 140)
                .font(.body.monospaced())
                .accessibilityLabel(
                    String(localized: "prompt.editor.promptText.a11y",
                           defaultValue: "Prompt text")
                )
            Text(String(localized: "prompt.editor.promptText.hint",
                        defaultValue: "Put {{DOCUMENT}} where the document’s text belongs. Without it, Apple Intelligence never sees the document."))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private var outputFormatSection: some View {
        Section(String(localized: "prompt.editor.format.header",
                       defaultValue: "Output Format")) {
            Picker(
                String(localized: "prompt.editor.format.picker.label",
                       defaultValue: "Format"),
                selection: $isStructured
            ) {
                Text(String(localized: "prompt.editor.format.general",
                            defaultValue: "General (prose)"))
                    .tag(false)
                Text(String(localized: "prompt.editor.format.structured",
                            defaultValue: "Structured (fields)"))
                    .tag(true)
            }
            // .radioGroup on macOS is the HIG-correct control for mutually exclusive
            // dialog choices; .segmented is correct for toolbars and control strips.
            #if os(macOS)
            .pickerStyle(.radioGroup)
            #else
            .pickerStyle(.segmented)
            #endif
        }
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var editorToolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button(String(localized: "prompt.editor.toolbar.cancel",
                          defaultValue: "Cancel")) {
                dismiss()
            }
        }
        ToolbarItem(placement: .confirmationAction) {
            Button(String(localized: "prompt.editor.toolbar.save",
                          defaultValue: "Save")) {
                save()
                dismiss()
            }
            .disabled(name.trimmed.isEmpty
                      || promptText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
    }

    // MARK: - Actions

    private func applyTemplate(_ template: PromptTemplate) {
        promptText = template.promptText
        isStructured = !template.fields.isEmpty
        schemaFields = template.fields.map {
            EditableField(name: $0.name, description: $0.description)
        }
        if name.trimmed.isEmpty {
            name.text = template.name
        }
    }

    private func save() {
        if let promptToEdit, let opened {
            Self.save(name: name, instructions: instructions, since: opening, onto: promptToEdit, openedAs: opened, in: modelContext)
        } else {
            modelContext.insert(Self.newPrompt(name: name, instructions: instructions))
        }
        #if DEBUG
        print("[SummarizationUI] Saved prompt '\(name.trimmed)'")
        #endif
    }
}

// MARK: - SchemaBuilderSection

/// Inline form section for adding, removing, and renaming structured schema fields.
private struct SchemaBuilderSection: View {
    @Binding var fields: [EditableField]

    var body: some View {
        Section(String(localized: "prompt.editor.schema.header",
                       defaultValue: "Fields")) {
            ForEach($fields) { $field in
                SchemaFieldRow(field: $field)
            }
            .onDelete { indices in fields.remove(atOffsets: indices) }
            .onMove { source, dest in fields.move(fromOffsets: source, toOffset: dest) }
            Button {
                fields.append(EditableField(name: "", description: ""))
            } label: {
                Label(
                    String(localized: "prompt.editor.schema.addField",
                           defaultValue: "Add Field"),
                    systemImage: "plus"
                )
            }
        }
    }
}

// MARK: - SchemaFieldRow

private struct SchemaFieldRow: View {
    @Binding var field: EditableField

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            TextField(
                String(localized: "prompt.editor.schema.field.namePlaceholder",
                       defaultValue: "Field name"),
                text: $field.name
            )
            .font(.body)
            TextField(
                String(localized: "prompt.editor.schema.field.descPlaceholder",
                       defaultValue: "Description (optional)"),
                text: $field.description
            )
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}

// MARK: - TemplatePickerSheet

/// Half-sheet listing all standard templates. Includes a "Start from Scratch" option.
struct TemplatePickerSheet: View {
    let onSelect: (PromptTemplate) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        #if os(iOS)
        iOSBody
        #else
        macBody
        #endif
    }

    // MARK: - macOS body

    #if os(macOS)
    /// macOS-native layout: header row + list + no NavigationStack chrome.
    private var macBody: some View {
        VStack(spacing: 0) {
            HStack {
                Text(String(localized: "prompt.template.picker.title",
                            defaultValue: "Choose a Template"))
                    .font(.headline)
                Spacer()
                Button(String(localized: "prompt.template.picker.cancel",
                              defaultValue: "Cancel")) {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)

            Divider()

            List {
                Section(String(localized: "prompt.template.picker.section.templates",
                               defaultValue: "Templates")) {
                    ForEach(SummarizationPromptSeeder.standardTemplates.dropFirst()) { template in
                        Button {
                            onSelect(template)
                            dismiss()
                        } label: {
                            TemplateRow(template: template)
                        }
                        .buttonStyle(.plain)
                    }
                }
                Section {
                    Button {
                        dismiss()
                    } label: {
                        Label(
                            String(localized: "prompt.template.picker.scratch",
                                   defaultValue: "Start from Scratch"),
                            systemImage: "square.and.pencil"
                        )
                    }
                }
            }.measuresLastRows()
            .listStyle(.plain)
        }
        .frame(minWidth: 420, minHeight: 340)
    }
    #endif

    // MARK: - iOS body

    #if os(iOS)
    private var iOSBody: some View {
        NavigationStack {
            List {
                Section(String(localized: "prompt.template.picker.section.templates",
                               defaultValue: "Templates")) {
                    ForEach(SummarizationPromptSeeder.standardTemplates.dropFirst()) { template in
                        Button {
                            onSelect(template)
                            dismiss()
                        } label: {
                            TemplateRow(template: template)
                        }
                        .buttonStyle(.plain)
                    }
                }
                Section {
                    Button {
                        dismiss()
                    } label: {
                        Label(
                            String(localized: "prompt.template.picker.scratch",
                                   defaultValue: "Start from Scratch"),
                            systemImage: "square.and.pencil"
                        )
                    }
                }
            }
            .navigationTitle(
                String(localized: "prompt.template.picker.title",
                       defaultValue: "Choose a Template")
            )
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "prompt.template.picker.cancel",
                                  defaultValue: "Cancel")) {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
    #endif
}

// MARK: - TemplateRow

private struct TemplateRow: View {
    let template: PromptTemplate

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(template.name)
                .font(.body)
            Text(fieldSummary)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
        // #312 follow-up: full-row tap target — both modifiers, in this order (frame widens this
        // VStack to the row, contentShape makes the widened area hit-testable).
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }

    private var fieldSummary: String {
        template.fields.isEmpty
            ? String(localized: "prompt.template.row.general",
                     defaultValue: "General prose")
            : template.fields.map(\.name).joined(separator: ", ")
    }
}

// MARK: - EditableField

/// Mutable representation of a `StructuredSummarySchema.Field` used during editing.
struct EditableField: Identifiable {
    let id: UUID = UUID()
    var name: String
    var description: String
}

