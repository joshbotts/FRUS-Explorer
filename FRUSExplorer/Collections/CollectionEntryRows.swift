// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import SwiftData

// MARK: - CollectionHeadingRow

/// An editable section-heading entry in the collection (Phase 3a). Shared by the iOS editor
/// and the macOS manager. `onDelete`, when provided, renders an inline delete control —
/// macOS supplies it (a Mac List's swipe-to-delete needs a trackpad, #1823); iOS omits it (swipe handles deletion).
///
/// The heading also carries an optional **section body depth** (Phase 3c): documents under
/// this heading use it unless they have their own per-entry override. Stored in the heading
/// entry's `bodyDepthOverride`.
///
/// **Outline editing (Phase 4).** The row is the heading's control surface for the derived
/// section tree: level-stepped typography via `depth`, a collapse/expand chevron (view
/// state only — the owning editor hides the section's rows), and a context menu with
/// Rename, Indent/Outdent (gated by `CollectionOutline.canIndent`/`canOutdent`, passed in
/// as flags), "Delete Heading Only" (children bubble up via normalize) and "Delete
/// Section" (heading + contents, confirmed first).
///
/// Version history:
///   1.0 — extracted from CollectionEditorView.swift (Session 2026-07-02, Collections Authoring Phase 1)
///   1.1 — Authoring Phase 4 (editor step): outline controls — depth-stepped title font,
///          collapse chevron, and the section context menu (rename / indent / outdent /
///          delete-heading-only vs delete-section-with-confirmation); the inline trash
///          became `showsInlineDelete` (macOS) with `onDelete` reused by the menu
///   1.2 — Authoring Phase 5 (overrides): "Section Details…" context-menu item presents
///          the `CollectionEntryInspector` heading variant — the section-defaults
///          control surface (highlights / notes / source note / footnotes / summary
///          prompt / related documents), cascading to the section's documents
///   1.3 — Session 2026-07-04 (macOS UI audit B8): optional `onInspect` — the macOS
///          manager passes it so the section-defaults inspector opens in the pane's
///          trailing `.inspector` column (matching document rows) instead of the
///          local sheet; `nil` (the iOS editor) keeps the sheet unchanged
///   1.4 — Session 2026-07-04 (UI audit A4): `onMoveUp`/`onMoveDown` — Move Up /
///          Move Down as VoiceOver `accessibilityAction`s and section context-menu
///          items, so reordering doesn't require the drag gesture
///   (file) Authoring Phase 5 (excerpts): `CollectionExcerptRow` added below
///   (file) Authoring Phase 6 (generated apparatus): `CollectionGeneratedEntryRow` added below
///   (file) UI audit A4 (2026-07-04): shared Move Up / Move Down helpers
///          (`entryMoveContextMenuItems`, `View.entryMoveControls`) added beside
///          `structuralDeleteButton`; every row type gained the optional closures
///   1.5 — #1477: the title field's "Section heading" prompt is drawn at the row's background
///          prominence (`CollectionChipStyle.prompt`), so it reads on a selected Mac row
///   1.6 — L44 (the design's §4.2 and §5.2): the section's body depth, which stays on its row, is named *Body depth* as
///          everywhere else (it read *Section body*), and its first choice says what it follows (*Follow the collection:
///          Full document*), where it read *Default*; the section's sheet holds the section's seven. The pill's type
///          follows the reader's text size (#2006), so at the accessibility sizes it has a line of its own under the
///          title, where its words wrap at the space and never inside a word, as they did beside the title on an iPhone
///   1.7 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`; deleting
///          an empty heading says it contains no entries, in a sentence of its own (the owner's answer 669)
///   1.8 — L191 (#2426): `focusRequest`, by which a click on the heading in the preview opens its title for editing
struct CollectionHeadingRow: View {
    @Binding var entry: CollectionEntry
    /// Deletes the heading entry ONLY — its contents stay and any sub-headings bubble up
    /// one level (the editor normalizes). Drives the context menu on both platforms and,
    /// when `showsInlineDelete` is set, the trailing trash button.
    var onDelete: (() -> Void)? = nil
    /// Whether to render the inline trailing trash for `onDelete` — macOS passes `true`
    /// (a Mac List's swipe-to-delete needs a trackpad, #1823); iOS keeps deletion on swipe + context menu.
    var showsInlineDelete: Bool = false
    /// The heading's resolved outline depth (`1...CollectionOutline.maxLevel`), stepping
    /// the title typography. Defaults to 1 (the pre-Phase-4 appearance).
    var depth: Int = 1
    /// Whether the section's rows are currently hidden (view state owned by the editor).
    var isCollapsed: Bool = false
    /// How many entries the section owns below the heading — shown while collapsed and
    /// in the Delete Section confirmation.
    var sectionEntryCount: Int = 0
    /// Toggles the collapse state; `nil` hides the chevron.
    var onToggleCollapse: (() -> Void)? = nil
    /// Whether Indent is a valid outline mutation here (`CollectionOutline.canIndent`).
    var canIndent: Bool = false
    /// Whether Outdent is a valid outline mutation here (`CollectionOutline.canOutdent`).
    var canOutdent: Bool = false
    /// Indents the section one level (heading + descendants); `nil` hides the menu item.
    var onIndent: (() -> Void)? = nil
    /// Outdents the section one level; `nil` hides the menu item.
    var onOutdent: (() -> Void)? = nil
    /// Deletes the heading AND every entry in its section range. Invoked only after the
    /// user confirms; `nil` hides the menu item.
    var onDeleteSection: (() -> Void)? = nil
    /// Shows the section-defaults inspector in the presenting pane's trailing
    /// `.inspector` column (UI audit B8) — the macOS manager supplies it; `nil`
    /// (the iOS editor) presents the local `CollectionEntryInspector` sheet instead.
    var onInspect: (() -> Void)? = nil
    /// Moves the section (heading + contents) one visible position up (UI audit A4);
    /// `nil` (first row) omits the action.
    var onMoveUp: (() -> Void)? = nil
    /// Moves the section one visible position down (UI audit A4); `nil` (last row)
    /// omits the action.
    var onMoveDown: (() -> Void)? = nil
    /// A request for keyboard focus in the title field (L191; `CollectionRowReveal`): each new value that is not `nil`
    /// gives it, the caret after the title.
    var focusRequest: Int? = nil

    /// Focus for the title field, so the context menu's Rename can summon the keyboard.
    @FocusState private var titleFocused: Bool
    /// The reader's text size: at the accessibility sizes the pill has a line of its own (L44).
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// Presents the Delete Section confirmation dialog.
    @State private var confirmDeleteSection = false
    /// Presents the section-defaults inspector (Authoring Phase 5).
    @State private var showSectionInspector = false

    @Environment(AppState.self) private var appState
    /// Whether the row is drawn selected — `.increased` on a selected Mac outline row, where the title field's prompt
    /// would otherwise keep its own placeholder colour on the accent fill (#1477).
    @Environment(\.backgroundProminence) private var backgroundProminence

    /// The section's body-depth override (`nil` = documents follow the collection default).
    private var sectionDepth: Binding<String?> {
        Binding(get: { entry.bodyDepthOverride }, set: { entry.bodyDepthOverride = $0 })
    }

    /// Depths offered: those available on this device, plus the current override even when it
    /// isn't otherwise offered (a synced `.summaryOnly` on an AI-less device).
    private var depthOptions: [CollectionBodyDepth] {
        let available = CollectionBodyDepth.available
        if let raw = entry.bodyDepthOverride, let d = CollectionBodyDepth(rawValue: raw),
           !available.contains(d) {
            return available + [d]
        }
        return available
    }

    /// Level-stepped title typography: level 1 keeps the pre-Phase-4 headline; deeper
    /// levels step down so the outline reads at a glance.
    private var titleFont: Font {
        switch depth {
        case ...1: return .headline
        case 2:    return .subheadline.weight(.semibold)
        default:   return .footnote.weight(.semibold)
        }
    }

    /// Section-defaults inspector (Authoring Phase 5): the heading variant of the entry inspector, cascading overrides
    /// to the section's documents. B8: the macOS manager routes it into its inspector column via onInspect. Composer v2
    /// §D: a labeled Configure pill, never an info glyph.
    private var sectionPill: some View {
        ConfigurePill(label: String(localized: "collection.section.configure", defaultValue: "Section defaults")) {
            if let onInspect { onInspect() } else { showSectionInspector = true }
        }
        .help(String(localized: "collection.section.inspect.help",
                     defaultValue: "Set export defaults for every document in this section"))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                if let onToggleCollapse {
                    Button(action: onToggleCollapse) {
                        Image(systemName: isCollapsed ? "chevron.right" : "chevron.down")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .frame(width: 16)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(isCollapsed
                        ? String(localized: "collection.section.expand", defaultValue: "Expand section")
                        : String(localized: "collection.section.collapse", defaultValue: "Collapse section"))
                }
                Image(systemName: "number")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextField(String(localized: "collection.heading.placeholder", defaultValue: "Section heading"),
                          text: Binding(get: { entry.text ?? "" }, set: { entry.text = $0 }),
                          prompt: CollectionChipStyle.prompt(
                              String(localized: "collection.heading.placeholder", defaultValue: "Section heading"),
                              on: backgroundProminence))
                    .font(titleFont)
                    .modifier(CollectionHeadingFieldFocus(request: focusRequest, focused: $titleFocused))
                if isCollapsed && sectionEntryCount > 0 {
                    Text(String(format: String(localized: "collection.section.collapsedCount %lld",
                                               defaultValue: "%lld hidden"),
                                Int64(sectionEntryCount)))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                if !dynamicTypeSize.isAccessibilitySize {
                    sectionPill
                }
                structuralDeleteButton(showsInlineDelete ? onDelete : nil, for: .heading)
            }
            // At the accessibility sizes the pill takes the row's width under the title, so that its words wrap at the
            // space: beside the title, on an iPhone, "Section" broke inside the word at AX3 (L44).
            if dynamicTypeSize.isAccessibilitySize {
                sectionPill
            }
            // Section body depth — applied to documents under this heading (Phase 3c). Its first choice follows the
            // sections around this one, else the collection (L44), through the rule a section's sheet reads.
            Picker(CollectionSetting.bodyDepth.displayName, selection: sectionDepth) {
                Text(CollectionOwnSettings.followedWords(.bodyDepth, by: entry, promptName: { _ in "" }))
                    .tag(String?.none)
                ForEach(depthOptions) { Text($0.displayName).tag(String?.some($0.rawValue)) }
            }
            .pickerStyle(.menu)
            .font(.caption)
            .accessibilityIdentifier("collection.section.bodyDepth.picker")
        }
        .padding(.vertical, 4)
        .contextMenu { sectionContextMenu }
        // A4: VoiceOver Move Up / Move Down (menu items live in sectionContextMenu).
        .entryMoveControls(onMoveUp: onMoveUp, onMoveDown: onMoveDown,
                           includesContextMenu: false)
        .sheet(isPresented: $showSectionInspector) {
            CollectionEntryInspector(entry: entry)
                .environment(appState)
        }
        .confirmationDialog(
            String(localized: "collection.section.delete.confirm.title",
                   defaultValue: "Delete Section?"),
            isPresented: $confirmDeleteSection,
            titleVisibility: .visible
        ) {
            Button(String(localized: "collection.section.delete.confirm.action",
                          defaultValue: "Delete Section"),
                   role: .destructive) {
                onDeleteSection?()
            }
        } message: {
            Text(Self.deleteSectionMessage(entries: sectionEntryCount))
        }
    }

    /// The section context menu: rename, section defaults, indent/outdent, and the two
    /// delete flavors.
    @ViewBuilder
    private var sectionContextMenu: some View {
        Button {
            titleFocused = true
        } label: {
            Label(String(localized: "collection.section.rename", defaultValue: "Rename"),
                  systemImage: "pencil")
        }
        Button {
            if let onInspect { onInspect() } else { showSectionInspector = true }
        } label: {
            Label(String(localized: "collection.section.defaults",
                         defaultValue: "Section Defaults…"),
                  systemImage: "slider.horizontal.3")
        }
        if let onIndent {
            Button(action: onIndent) {
                Label(String(localized: "collection.section.indent", defaultValue: "Indent"),
                      systemImage: "increase.indent")
            }
            .disabled(!canIndent)
        }
        if let onOutdent {
            Button(action: onOutdent) {
                Label(String(localized: "collection.section.outdent", defaultValue: "Outdent"),
                      systemImage: "decrease.indent")
            }
            .disabled(!canOutdent)
        }
        // A4: reorder without the drag gesture (shared items; the section moves whole).
        entryMoveContextMenuItems(onMoveUp: onMoveUp, onMoveDown: onMoveDown)
        Divider()
        if let onDelete {
            Button(role: .destructive, action: onDelete) {
                Label(String(localized: "collection.section.deleteHeadingOnly",
                             defaultValue: "Delete Heading Only"),
                      systemImage: "trash")
            }
        }
        if onDeleteSection != nil {
            Button(role: .destructive) {
                confirmDeleteSection = true
            } label: {
                Label(String(localized: "collection.section.deleteSection",
                             defaultValue: "Delete Section"),
                      systemImage: "trash.fill")
            }
        }
    }
}

/// A heading's title field and its keyboard focus: the row's own, which Rename gives it, and a request's (L191; #2426), when
/// a click or a tap on the heading in the preview opens its row. The caret goes after the title, as it does in a field of the
/// title page (``CollectionSettingsCaret``): on the Mac AppKit selects a field's whole text as it takes focus, and the next
/// key would replace the title. A row that the list has just built may not take focus at once, so it asks again, every 25
/// ms for a second at most.
struct CollectionHeadingFieldFocus: ViewModifier {
    /// The request, or `nil`.
    let request: Int?
    /// The field's focus.
    let focused: FocusState<Bool>.Binding

    #if os(macOS)
    /// Where the field is in its window, which ``CollectionSettingsCaret`` finds it by.
    @State private var anchor = CollectionSettingsFieldAnchor()
    #endif

    /// `content`, the title field, given focus when a request comes, and as it appears with one.
    func body(content: Content) -> some View {
        content
            .focused(focused)
            #if os(macOS)
            .background(CollectionSettingsFieldProbe(anchor: anchor))
            #endif
            .onChange(of: request, initial: true) { _, request in
                guard request != nil else { return }
                let focused = focused
                Task { @MainActor in
                    for _ in 0..<CollectionSettingsCaret.attempts {
                        focused.wrappedValue = true
                        try? await Task.sleep(for: .milliseconds(25))
                        if focused.wrappedValue { break }
                    }
                    #if os(macOS)
                    await CollectionSettingsCaret.placeAtEnd(ofFieldAt: anchor)
                    #endif
                }
            }
    }
}

/// A trailing delete control shared by the heading, prose, excerpt and apparatus rows; renders
/// nothing when `onDelete` is `nil`. Carries an explicit localized accessibility label (UI audit
/// A10) so VoiceOver doesn't fall back to the SF Symbol's inferred name, and a label and tooltip
/// that name what it deletes (L19, MAC-2): it said "Remove this document from the collection" on
/// every row, a note block's included.
@MainActor @ViewBuilder
func structuralDeleteButton(_ onDelete: (() -> Void)?, for kind: CollectionEntryKind) -> some View {
    if let onDelete {
        Button(role: .destructive) {
            onDelete()
        } label: {
            Image(systemName: "trash").foregroundStyle(.red.opacity(0.6))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(CollectionEntryDeletion.trashLabel(for: kind))
        .help(CollectionEntryDeletion.trashHelp(for: kind))
    }
}

// MARK: - CollectionEntryDeletion (L19, MAC-2)

/// What deleting one row of a collection's outline asks first (L19, #1919, MAC-2).
///
/// A row that holds the reader's own writing or choices asks, in the Delete Section dialog's form,
/// before it goes: a note block's text, a heading's section defaults, and a document's headnote
/// draft or its own settings in the collection. Every other row — a document at its defaults, an
/// empty note block, a heading with no defaults, an excerpt, an apparatus block — goes at once, as
/// before. Nothing registers undo for collection entries, and a deletion reaches the reader's other
/// devices when they sync, which is why a section and a whole collection already asked
/// (`CollectionHeadingRow`'s Delete Section, ``CollectionDeletion``).
///
/// One rule for every route a row is deleted by: the Mac's trash, iOS's swipe (a full swipe
/// included), Edit's delete, VoiceOver's Delete, and a heading's Delete Heading Only. The editors
/// hold the deletion as a ``PendingEntryDeletion`` while the dialog is up, and each row presents the
/// dialog for itself (``SwiftUICore/View/collectionEntryDeleteConfirmation(for:pending:delete:)``).
/// So iOS's swipe is each row's own `.swipeActions` button, red by tint: a destructive swipe
/// button, `.onDelete`'s among them, animates its row out of the list as if deleted, and the
/// row's dialog goes with it. Measured on iOS 27.0, the block vanished with no dialog and came back
/// when the collection was opened again; Edit mode's minus reveals the row's own button.
///
/// Version history:
///   1.0 — L19 (#1919, MAC-2): initial implementation
enum CollectionEntryDeletion {

    /// What a row holds that its deletion would take with it.
    enum Holding: Equatable, Sendable {
        /// A note block's text.
        case noteBlockText
        /// A heading's section defaults.
        case sectionDefaults
        /// A document's headnote draft, which ``GeneratedSummary/deleteHeadnoteDraft(for:in:)``
        /// deletes with the row.
        case documentHeadnote
        /// A document's own settings in the collection.
        case documentSettings
    }

    /// What `entry` holds of the reader's, or `nil` for a row that holds nothing and goes at once.
    ///
    /// - Parameters:
    ///   - entry: The row's entry.
    ///   - hasHeadnoteDraft: Whether the entry owns a headnote draft
    ///     (``GeneratedSummary/headnoteDraftExists(for:in:)``).
    /// - Returns: What the row holds, or `nil`.
    @MainActor
    static func holding(_ entry: CollectionEntry, hasHeadnoteDraft: Bool) -> Holding? {
        switch entry.entryKind {
        case .prose:
            let plain = entry.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            // A block written before rich text kept a JSON body and no plain projection until it
            // is migrated, so a body with no `text` counts as text.
            return !plain.isEmpty || (entry.text == nil && entry.richText != nil) ? .noteBlockText : nil
        case .heading:
            return hasSectionDefaults(entry) ? .sectionDefaults : nil
        case .document:
            if hasHeadnoteDraft { return .documentHeadnote }
            return hasDocumentSettings(entry) ? .documentSettings : nil
        case .excerpt, .generated, .unrecognized:
            return nil
        }
    }

    /// ``holding(_:hasHeadnoteDraft:)``, with the headnote draft looked up in `context`.
    @MainActor
    static func holding(_ entry: CollectionEntry, in context: ModelContext) -> Holding? {
        let hasDraft = entry.entryKind == .document
            && GeneratedSummary.headnoteDraftExists(for: entry, in: context)
        return holding(entry, hasHeadnoteDraft: hasDraft)
    }

    /// Whether a heading sets any default for the documents of its section.
    @MainActor
    private static func hasSectionDefaults(_ entry: CollectionEntry) -> Bool {
        entry.bodyDepthOverride != nil || entry.applyHighlightsOverride != nil
            || entry.includeNotesOverride != nil || entry.includeSourceNoteOverride != nil
            || entry.includeFootnotesOverride != nil || entry.summaryPromptIdOverride != nil
            || entry.includeRelatedDocuments != nil || entry.headnoteDefault != nil
    }

    /// Whether a document row carries a choice of the reader's: a title, a depth, an override, a
    /// headnote setting or pick, or a selection of its notes or highlights.
    @MainActor
    private static func hasDocumentSettings(_ entry: CollectionEntry) -> Bool {
        let title = entry.titleOverride?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let dateLine = entry.dateLine?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return !title.isEmpty || !dateLine.isEmpty || hasSectionDefaults(entry)
            || entry.includeHeadnote != nil || entry.headnoteSummaryId != nil
            || !entry.selectedNoteIds.isEmpty || entry.researchNoteId != nil
            || !entry.selectedHighlightIds.isEmpty
    }

    /// The dialog's title.
    static func title(for holding: Holding) -> String {
        switch holding {
        case .noteBlockText:
            String(localized: "collection.entry.delete.confirm.title.prose", defaultValue: "Delete Note Block?")
        case .sectionDefaults:
            String(localized: "collection.entry.delete.confirm.title.heading", defaultValue: "Delete Heading?")
        case .documentHeadnote, .documentSettings:
            String(localized: "collection.entry.delete.confirm.title.document", defaultValue: "Remove Document?")
        }
    }

    /// The dialog's destructive button.
    static func action(for holding: Holding) -> String {
        switch holding {
        case .noteBlockText:
            String(localized: "collection.entry.delete.confirm.action.prose", defaultValue: "Delete Note Block")
        case .sectionDefaults:
            String(localized: "collection.entry.delete.confirm.action.heading", defaultValue: "Delete Heading")
        case .documentHeadnote, .documentSettings:
            String(localized: "collection.entry.delete.confirm.action.document", defaultValue: "Remove Document")
        }
    }

    /// The dialog's message: what goes with the row, and what stays.
    static func message(for holding: Holding) -> String {
        switch holding {
        case .noteBlockText:
            String(localized: "collection.entry.delete.confirm.message.prose",
                   defaultValue: "Its text goes with it, on your other devices too once they sync.")
        case .sectionDefaults:
            String(localized: "collection.entry.delete.confirm.message.heading",
                   defaultValue: "Its section defaults go with it, on your other devices too once they sync. The entries under it stay.")
        case .documentHeadnote:
            String(localized: "collection.entry.delete.confirm.message.headnote",
                   defaultValue: "Its headnote and its settings in this collection go with it, on your other devices too once they sync. The document, and your notes and highlights on it, stay.")
        case .documentSettings:
            String(localized: "collection.entry.delete.confirm.message.settings",
                   defaultValue: "Its settings in this collection go with it, on your other devices too once they sync. The document, and your notes and highlights on it, stay.")
        }
    }

    /// The trash button's VoiceOver name, by the kind of row it deletes.
    static func trashLabel(for kind: CollectionEntryKind) -> String {
        switch kind {
        case .heading:
            String(localized: "collection.entry.delete.a11y.heading", defaultValue: "Delete heading")
        case .prose:
            String(localized: "collection.entry.delete.a11y.prose", defaultValue: "Delete note block")
        case .excerpt:
            String(localized: "collection.entry.delete.a11y.excerpt", defaultValue: "Remove excerpt")
        case .generated:
            String(localized: "collection.entry.delete.a11y.generated", defaultValue: "Remove block")
        case .document, .unrecognized:
            String(localized: "collection.entry.delete.a11y.document", defaultValue: "Remove document")
        }
    }

    /// The trash button's tooltip, by the kind of row it deletes.
    static func trashHelp(for kind: CollectionEntryKind) -> String {
        switch kind {
        case .heading:
            String(localized: "collection.entry.delete.help.heading",
                   defaultValue: "Delete this heading; the entries under it stay in the collection")
        case .prose:
            String(localized: "collection.entry.delete.help.prose",
                   defaultValue: "Delete this note block and its text")
        case .excerpt:
            String(localized: "collection.entry.delete.help.excerpt",
                   defaultValue: "Remove this excerpt from the collection")
        case .generated:
            String(localized: "collection.entry.delete.help.generated",
                   defaultValue: "Remove this block from the collection")
        case .document, .unrecognized:
            String(localized: "collection.entry.delete.help",
                   defaultValue: "Remove this document from the collection")
        }
    }
}

/// A row's deletion waiting on its dialog (L19, MAC-2): the row, by its entry's id rather than its
/// position, which a deletion elsewhere in the outline moves, and what the row holds.
struct PendingEntryDeletion: Equatable {
    /// The row's entry.
    let entryId: UUID
    /// What the row holds, which the dialog names.
    let holding: CollectionEntryDeletion.Holding
}

/// The Delete Section dialog's form, asked before a row that holds the reader's work is deleted
/// (L19, MAC-2). Hung on each row, so that on an iPad the dialog points at the row; it is up while
/// `pending` names this row's entry.
private struct CollectionEntryDeleteConfirmation: ViewModifier {
    /// The row's entry.
    let entryId: UUID
    /// The editor's pending deletion.
    @Binding var pending: PendingEntryDeletion?
    /// Deletes the entry with this id.
    let delete: (UUID) -> Void

    /// Up while the pending deletion is this row's; closing it clears the pending deletion.
    private var isPresented: Binding<Bool> {
        Binding(get: { pending?.entryId == entryId },
                set: { if !$0, pending?.entryId == entryId { pending = nil } })
    }

    func body(content: Content) -> some View {
        // The title is read again as the dialog closes, after the pending deletion is cleared, so it
        // falls back to the note block's rather than to nothing.
        content.confirmationDialog(CollectionEntryDeletion.title(for: pending?.holding ?? .noteBlockText),
                                   isPresented: isPresented, titleVisibility: .visible,
                                   presenting: pending) { deletion in
            Button(CollectionEntryDeletion.action(for: deletion.holding), role: .destructive) {
                delete(deletion.entryId)
            }
            Button(String(localized: "common.cancel", defaultValue: "Cancel"), role: .cancel) {}
        } message: { deletion in
            Text(CollectionEntryDeletion.message(for: deletion.holding))
        }
    }
}

extension View {
    /// Asks the Delete Section dialog's question before the row whose entry is `entryId` is deleted,
    /// while `pending` names it (L19, MAC-2). See ``CollectionEntryDeletion``.
    ///
    /// - Parameters:
    ///   - entryId: The row's entry.
    ///   - pending: The editor's pending deletion.
    ///   - delete: Deletes the entry with the id it is given, once the reader confirms.
    @MainActor
    func collectionEntryDeleteConfirmation(for entryId: UUID, pending: Binding<PendingEntryDeletion?>,
                                           delete: @escaping (UUID) -> Void) -> some View {
        modifier(CollectionEntryDeleteConfirmation(entryId: entryId, pending: pending, delete: delete))
    }
}

// MARK: - Configure trigger (Composer v2 §D)

/// The labeled **Configure** control that opens a row's per-entry inspector (Composer v2 §D):
/// an accent-tinted pill with a `slider.horizontal.3` glyph and a visible label — never a bare
/// `ⓘ` info glyph, which reads as "more information" rather than "you can act here." `ⓘ` /
/// `FeatureInfoButton` stays reserved for *explanatory* help popovers, not for opening editors.
///
/// The trigger is one affordance across platforms; the presenting editor decides the surface
/// (a sheet on iPad, a trailing `.inspector` on Mac, a pushed screen on iPhone).
///
/// Version history:
///   1.0 — Composer v2 §D: labeled Configure trigger replaces the info-glyph editor openers
///   1.1 — #1477: drawn at the row's background prominence (``CollectionChipStyle``), so it reads on a selected Mac row
///   1.2 — L44 (#2006): its type is a text style, which follows the reader's text size, where it was fixed at 12 points,
///          and on iPhone and iPad its hit area is 44 points each way (`minimumHitTarget()`), where it was the pill's own
///          24, under the 28 Apple gives as the least; the pill is drawn as it was at the default size
///   1.3 — L135 (#2233): its label keeps to one line at its own width, so the row's text gives way beside it, where
///          the pill gave way and read *Con-fig-ure*, or a letter to a line, in the Mac's Collections window with the
///          inspector open
struct ConfigurePill: View {
    /// The pill's label — "Configure" on a document row, "Section defaults" on a heading row.
    var label: String = String(localized: "collection.entry.configure", defaultValue: "Configure")
    /// Opens the per-entry inspector for the row.
    let action: () -> Void
    /// Whether the row behind the pill is drawn selected — `.increased` on a selected Mac outline row (#1477).
    @Environment(\.backgroundProminence) private var backgroundProminence

    var body: some View {
        let colors = CollectionChipStyle.colors(on: backgroundProminence)
        Button(action: action) {
            Label(label, systemImage: "slider.horizontal.3")
                .font(.caption.weight(.semibold))
                .labelStyle(.titleAndIcon)
                // One line, at the label's own width (#2233): beside a row's text in a narrow column, such as the
                // Mac's Collections window with its inspector open, the pill was the view that gave way.
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
                .foregroundStyle(colors.foreground)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(colors.background, in: RoundedRectangle(cornerRadius: 8))
                .minimumHitTarget()
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

// MARK: - CollectionChipStyle (#1477)

/// The colours a collection row's accent chips — ``ConfigurePill`` and ``EntryStatusChip`` — and its heading's prompt
/// are drawn in, by the background prominence of the row they sit on (#1477).
///
/// **Why.** On the Mac a selected row of the Collections window's outline is filled with the accent colour, and Apple
/// documents that a selected row tells its content so through `backgroundProminence` (`.increased`). That has not been
/// observed here: the lane's harness app never became active, and its selected row drew an unemphasized grey selection
/// and read `.standard`, so whether these chips turn white on a selected row is the owner's check on a Mac (#1477's check
/// 4 in the 2026-10-01 entry of `Planning/DEVELOPMENT-PLAN.md`). The chips were drawn in fixed theme colours
/// — accent on accent at 12 % — and the heading's "Section heading" prompt in the field's own placeholder colour, so on
/// a selected heading or document row they were dark on the blue fill and hard to read (the Mac by-eye check of
/// 2026-09-25). Text in `.primary` and `.secondary` styles adapts to the selection by itself; these colours did not.
///
/// At `.increased` prominence the chips are white on a white tint and the prompt a lighter white; at any other they
/// keep the theme's colours and the field's own placeholder colour (`nil`), so a row drawn at standard prominence looks
/// as it did. The rows are shared with iOS, and the rule is too: an iOS list that raises a row's prominence gets the
/// same white. Pure, so `CollectionChipStyleTests` calls the rule the views call; `CollectionRowChipContrastSourceTests`
/// pins that the views call it at their row's prominence.
///
/// Version history:
///   1.0 — #1477: initial implementation
enum CollectionChipStyle {
    /// A chip's label and fill on a row drawn at `prominence`.
    static func colors(on prominence: BackgroundProminence) -> (foreground: Color, background: Color) {
        prominence == .increased
            ? (Color.white, Color.white.opacity(0.22))
            : (FRUSTheme.overrideChipForeground, FRUSTheme.overrideChipBackground)
    }

    /// The colour of a heading field's prompt on a row drawn at `prominence`, or `nil` to keep the field's own
    /// placeholder colour.
    static func promptColor(on prominence: BackgroundProminence) -> Color? {
        prominence == .increased ? Color.white.opacity(0.75) : nil
    }

    /// The heading field's prompt — `text`, in ``promptColor(on:)`` when that is not the field's own.
    static func prompt(_ text: String, on prominence: BackgroundProminence) -> Text {
        guard let color = promptColor(on: prominence) else { return Text(text) }
        return Text(text).foregroundStyle(color)
    }
}

// MARK: - Move Up / Move Down (UI audit A4)

/// Localized title for the shared Move Up action (UI audit A4).
@MainActor
private var entryMoveUpTitle: String {
    String(localized: "collection.entry.moveUp", defaultValue: "Move Up")
}

/// Localized title for the shared Move Down action (UI audit A4).
@MainActor
private var entryMoveDownTitle: String {
    String(localized: "collection.entry.moveDown", defaultValue: "Move Down")
}

/// Context-menu items for the shared Move Up / Move Down reorder actions (UI audit A4).
/// The heading row splices these into its existing section context menu; the other row
/// types get them via ``SwiftUICore/View/entryMoveControls(onMoveUp:onMoveDown:includesContextMenu:)``.
/// A `nil` closure (edge of the outline, or a presentation without reordering) omits its item.
@MainActor @ViewBuilder
func entryMoveContextMenuItems(onMoveUp: (() -> Void)?,
                               onMoveDown: (() -> Void)?) -> some View {
    if let onMoveUp {
        Button(action: onMoveUp) {
            Label(entryMoveUpTitle, systemImage: "arrow.up")
        }
    }
    if let onMoveDown {
        Button(action: onMoveDown) {
            Label(entryMoveDownTitle, systemImage: "arrow.down")
        }
    }
}

/// Adds the named VoiceOver actions (and, unless suppressed, a context menu) that make
/// outline reordering possible without drag gestures (UI audit A4): drag handles and
/// `onMove` are invisible to VoiceOver, so every entry row exposes Move Up / Move Down
/// as `accessibilityAction`s wired to the editors' shared move engine.
///
/// Version history:
///   1.0 — Session 2026-07-04 (UI audit A4): initial implementation
private struct EntryMoveControls: ViewModifier {
    /// Moves the row one visible position up; `nil` (first row) omits the action.
    let onMoveUp: (() -> Void)?
    /// Moves the row (a heading: its whole section) one visible position down; `nil`
    /// (last row) omits the action.
    let onMoveDown: (() -> Void)?
    /// Whether to also attach a context menu with the same items. The heading row
    /// passes `false` — it splices `entryMoveContextMenuItems` into its own section
    /// context menu instead (a second `.contextMenu` would replace the first).
    let includesContextMenu: Bool

    func body(content: Content) -> some View {
        if onMoveUp == nil && onMoveDown == nil {
            content
        } else {
            withMenu(content)
                .accessibilityAction(named: Text(entryMoveUpTitle)) { onMoveUp?() }
                .accessibilityAction(named: Text(entryMoveDownTitle)) { onMoveDown?() }
        }
    }

    /// Attaches the reorder context menu when requested.
    @ViewBuilder
    private func withMenu(_ content: Content) -> some View {
        if includesContextMenu {
            content.contextMenu {
                entryMoveContextMenuItems(onMoveUp: onMoveUp, onMoveDown: onMoveDown)
            }
        } else {
            content
        }
    }
}

extension View {
    /// Shared Move Up / Move Down reorder affordances for collection entry rows
    /// (UI audit A4): named VoiceOver actions plus (optionally) a context menu with
    /// the same items. See ``EntryMoveControls``.
    ///
    /// - Parameters:
    ///   - onMoveUp: Moves the row one visible position up; `nil` omits the action.
    ///   - onMoveDown: Moves the row one visible position down; `nil` omits the action.
    ///   - includesContextMenu: Pass `false` when the row already has a context menu
    ///     and splices `entryMoveContextMenuItems` into it itself (the heading row).
    @MainActor
    func entryMoveControls(onMoveUp: (() -> Void)?,
                           onMoveDown: (() -> Void)?,
                           includesContextMenu: Bool = true) -> some View {
        modifier(EntryMoveControls(onMoveUp: onMoveUp,
                                   onMoveDown: onMoveDown,
                                   includesContextMenu: includesContextMenu))
    }
}

// MARK: - CollectionProseRow

/// An editable editorial prose block in the collection — rich text (Phase 3b). Shared by the
/// iOS editor and the macOS manager. `onDelete`, when provided, renders an inline delete
/// control (see ``CollectionHeadingRow``). Bold/italic/underline/colour are edited with the
/// native text view and stored as RTF on the entry.
///
/// At rest the block shows its opening lines — at most six, the last ending in an ellipsis when
/// there is more; a tap (a click on the Mac) edits it in place, and ending the edit returns it to its
/// opening lines (#1360, ``RichTextRestingCap/proseBlock``).
///
/// Version history:
///   1.0 — Authoring Phase 3b (rich text)
///   1.1 — Session 2026-07-04 (UI audit A4): `onMoveUp`/`onMoveDown` reorder actions
///          via the shared `entryMoveControls`
///   1.2 — #1360: the editor rests capped at six lines instead of scrolling in a 60–220 pt
///          frame. On iPad the scrolling editor measured 60 pt tall at rest and was left showing
///          the END of a block typed in place, its top line cut through the letters.
///   1.3 — L191 (#2426): `focusRequest`, by which a click on the note in the preview opens it for editing
///   1.4 — L192: on the Mac, in a chosen row, the words stand on a text field's own ground
struct CollectionProseRow: View {
    @Binding var entry: CollectionEntry
    var onDelete: (() -> Void)? = nil
    /// Moves the row one visible position up (UI audit A4); `nil` omits the action.
    var onMoveUp: (() -> Void)? = nil
    /// Moves the row one visible position down (UI audit A4); `nil` omits the action.
    var onMoveDown: (() -> Void)? = nil
    /// A request for keyboard focus in the note's text (L191; `CollectionRowReveal`, ``RichTextEditor/focusRequest``).
    var focusRequest: Int? = nil
    #if os(macOS)
    /// `.increased` while the row is chosen and drawn in the accent color.
    @Environment(\.backgroundProminence) private var backgroundProminence
    #endif

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "text.alignleft")
                .font(.caption)
                .foregroundStyle(.secondary)
            RichTextEditor(initialRTF: entry.richText, plainFallback: entry.text ?? "",
                           restingCap: .proseBlock, focusRequest: focusRequest) { rtf, plain in
                entry.richText = rtf
                entry.text = plain
            }
            #if os(macOS)
            // The words keep the colors the reader gave them, and the text's own where none was given. On the blue of a chosen
            // row black is 3.8 to 1, under the app's 4.5, so there they stand on the ground that a text field has (L192). What
            // stands on it is told that it isn't on the blue, where the formatting bar's buttons would be white.
            .environment(\.backgroundProminence, .standard)
            .background(backgroundProminence == .increased ? Color(nsColor: .textBackgroundColor) : Color.clear,
                        in: RoundedRectangle(cornerRadius: 5))
            #endif
            structuralDeleteButton(onDelete, for: .prose)
        }
        .padding(.vertical, 4)
        .entryMoveControls(onMoveUp: onMoveUp, onMoveDown: onMoveDown)
        // A pre-RTF (Phase 3b) entry stores its body as a JSON-encoded AttributedString;
        // heal it to RTF on load so exports, sync, and .fruscollection files see RTF.
        // The editor itself decodes either format, so display doesn't depend on this.
        .onAppear { ProseRichText.migrateLegacyJSONIfNeeded(entry) }
    }
}

// MARK: - CollectionExcerptRow

/// A frozen-quotation entry in the collection (Authoring Phase 5). Shared by the iOS
/// editor and the macOS manager: a quote-styled row showing the passage preview, a
/// provenance caption (document id · volume title), and the source highlight's colour
/// chip when known. Movable and deletable like a prose block; deliberately offers no
/// body-depth or note controls — the excerpt's content is its frozen `text`, edited
/// nowhere (decision A9: the verbatim passage is the rendering source of truth).
///
/// Version history:
///   1.0 — Authoring Phase 5 (excerpts): initial implementation
///   1.1 — Session 2026-07-04 (UI audit A4): `onMoveUp`/`onMoveDown` reorder actions
///          via the shared `entryMoveControls`
struct CollectionExcerptRow: View {
    /// The `.excerpt` entry being displayed (read-only; excerpts are never edited in place).
    let entry: CollectionEntry
    /// The containing volume's display title from the manifest. `nil` falls back to the
    /// volume id.
    var volumeTitle: String? = nil
    /// Deletes the entry — macOS supplies it for the inline trash (its List has no
    /// swipe-to-delete); iOS omits it (swipe handles deletion).
    var onDelete: (() -> Void)? = nil
    /// Moves the row one visible position up (UI audit A4); `nil` omits the action.
    var onMoveUp: (() -> Void)? = nil
    /// Moves the row one visible position down (UI audit A4); `nil` omits the action.
    var onMoveDown: (() -> Void)? = nil

    /// The source highlight's colour, when the excerpt was created from one.
    private var accentColor: DocumentHighlight.Color? {
        entry.excerptColorTag.map(DocumentHighlight.Color.init(stored:))
    }

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "text.quote")
                .font(.caption)
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 4) {
                Text(entry.text ?? "")
                    .font(.callout.italic())
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 6) {
                    if let color = accentColor {
                        // The row's own words say what it is, and VoiceOver reads those in place of all that's in it.
                        Circle()
                            .fill(color.swiftUIColor)
                            .frame(width: 8, height: 8)
                            .accessibilityHidden(true)
                    }
                    Text([entry.documentId.isEmpty ? nil : entry.documentId,
                          volumeTitle ?? (entry.volumeId.isEmpty ? nil : entry.volumeId)]
                        .compactMap(\.self)
                        .joined(separator: " · "))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            structuralDeleteButton(onDelete, for: .excerpt)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(String(localized: "collection.entry.excerpt.accessibility",
                                   defaultValue: "Excerpt from \(entry.documentId): \(entry.text ?? "")"))
        .entryMoveControls(onMoveUp: onMoveUp, onMoveDown: onMoveDown)
    }
}

// MARK: - CollectionGeneratedEntryRow

/// A placeable generated apparatus block in the collection (Authoring Phase 6). Shared
/// by the iOS editor and the macOS manager: a distinct row showing the block type's
/// icon and title with an honest "resolves at export and in the preview" caption.
/// Movable and deletable like a prose block; deliberately offers no body-depth or
/// inspector controls — the block's content is computed from the collection's resolved
/// document set at every resolve, never authored or stored.
///
/// An entry whose `generatedBlockType` this build doesn't know (written by a newer app
/// version) renders a fallback "Unsupported block" presentation; the resolver skips it,
/// so it degrades to an inert placement marker rather than junk output. Deleting it is
/// allowed — the entry carries only its type string, and the newer build can re-add it.
///
/// Version history:
///   1.0 — Authoring Phase 6 (core): initial implementation
///   1.1 — Authoring Phase 6 (blocks): `documentCount` live subtitle for the
///          document-driven blocks (bibliography/chronology)
///   1.2 — Session 2026-07-04 (UI audit A4): `onMoveUp`/`onMoveDown` reorder actions
///          via the shared `entryMoveControls`
///   1.3 — L58: the Note on the Text's row says what the Note is written from, where a list's says what it lists
///   1.4 — L50: the line of coverage under the caption, read from the entry's own collection
///          (`CollectionApparatusRows.coverageLine(for:in:index:)`), so the two editors that place the row pass nothing
///          new; VoiceOver says it as the row's value
struct CollectionGeneratedEntryRow: View {
    /// The `.generated` entry being displayed (read-only; blocks have no editable content).
    let entry: CollectionEntry
    /// The collection's current document-entry count, shown as a live "Lists N documents"
    /// subtitle for the document-driven blocks (bibliography/chronology) — the one count
    /// the editors already have for free. The other blocks' row counts (persons, tags,
    /// archival groups) require the resolution queries themselves, so their rows show
    /// only the type caption (documented choice — no speculative count caching).
    var documentCount: Int? = nil
    /// Deletes the entry — macOS supplies it for the inline trash (its List has no
    /// swipe-to-delete); iOS omits it (swipe handles deletion).
    var onDelete: (() -> Void)? = nil
    /// Moves the row one visible position up (UI audit A4); `nil` omits the action.
    var onMoveUp: (() -> Void)? = nil
    /// Moves the row one visible position down (UI audit A4); `nil` omits the action.
    var onMoveDown: (() -> Void)? = nil

    /// The typed block type, when this build knows the stored raw value.
    private var blockType: CollectionGeneratedBlockType? {
        entry.generatedBlockType.flatMap { CollectionGeneratedBlockType(rawValue: $0) }
    }

    /// The row title: the block type's display name, or the unsupported fallback.
    private var title: String {
        blockType?.displayName
            ?? String(localized: "collection.entry.generated.unsupported",
                      defaultValue: "Unsupported block")
    }

    /// The row caption: the honest resolution note — prefixed with the live document
    /// count for the document-driven blocks — or the update hint for an unknown type.
    private var caption: String {
        guard let type = blockType else {
            return String(localized: "collection.entry.generated.unsupported.detail",
                          defaultValue: "Update FRUS Explorer to resolve this block.")
        }
        // L58: the Note on the Text is no list of the documents; it says what they print, or nothing.
        if type == .noteOnTheText {
            return String(localized: "collection.entry.generated.noteOnTheText.caption",
                          defaultValue: "Written from your overrides on what the collection’s documents print: your titles, dates, headnotes, and numbers, and what is left out. Prints nothing where there is nothing to say.")
        }
        let base = String(localized: "collection.entry.generated.caption",
                          defaultValue: "Generated from this collection’s documents at export and in the preview.")
        // Bibliography/chronology rows are one-per-document, so the entry count IS the
        // block's row count; the other blocks would need real resolution to count.
        if let count = documentCount, type == .bibliography || type == .chronology {
            let counted = String(localized: "collection.entry.generated.documentCount",
                                 defaultValue: "Lists \(count) document\(count == 1 ? "" : "s").")
            return "\(counted) \(base)"
        }
        return base
    }

    /// The line of coverage (L50): what the collection's volumes give the block, where some give it nothing.
    private var coverageLine: String? {
        blockType.flatMap { CollectionApparatusRows.coverageLine(for: $0, in: entry.collection) }
    }

    var body: some View {
        let coverage = coverageLine
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: blockType?.systemImage ?? "questionmark.square.dashed")
                .font(.caption)
                .foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.callout.weight(.medium))
                Text(caption)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if let coverage {
                    Text(coverage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 8)
            structuralDeleteButton(onDelete, for: .generated)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(String(localized: "collection.entry.generated.accessibility",
                                   defaultValue: "Generated block: \(title)"))
        // L50: the label names the block alone, so the line is its value, said after the name.
        .accessibilityValue(coverage ?? "")
        .entryMoveControls(onMoveUp: onMoveUp, onMoveDown: onMoveDown)
    }
}

// MARK: - EntryRow

/// A single **reporting** row in the documents list (Collections Manager M2, D3): the
/// document's identity plus read-only status chips projecting its per-entry export
/// configuration. All editing routes to the shared `CollectionEntryInspector` via the ⓘ
/// button — on iPhone the presenting editor opens it as a `.sheet`, on iPad as a trailing
/// system `.inspector` column (selection-driven, matching macOS). The row keeps only the
/// navigational/structural affordances: ⓘ inspect and the A4 Move Up / Move Down actions
/// (delete stays on swipe in the owning `List`).
///
/// Version history:
///   1.0 — extracted from CollectionEditorView.swift (Session 2026-07-02, Collections
///          Authoring Phase 1)
///   1.1 — Authoring Phase 3: `isDuplicate` flag renders the subtle "Also in collection"
///          badge when the same document appears on more than one entry (A4)
///   1.2 — Authoring Phase 5 (excerpts): `onInsertExcerpt` threads the editors' append
///          action into the inspector's per-highlight "Insert as Excerpt" rows
///   1.3 — Session 2026-07-04 (UI audit A4): `onMoveUp`/`onMoveDown` reorder actions
///          via the shared `entryMoveControls`
///   1.4 — Collections Manager M2 (D3): the row became **pure reporting**. The inline
///          body-depth Picker and per-note toggle list moved into the inspector; the
///          row now shows read-only status chips and delegates opening the inspector to
///          the presenting editor via `onInspect` (so iPad can promote the sheet to an
///          `.inspector` column). `onInsertExcerpt`/`showInspector`/`appState` moved out
///   1.5 — 2026-10-21: #1761 — at an accessibility text size the title and the volume line wrap
///          whole, where two lines cut them
///   1.6 — L34 (J38): a title of the author's is the row's first line, with the volume's heading under
///          it, as the exports print a titled document; the row showed the heading alone and no title
///   1.7 — L47: **Same Settings for Others…** (`onSameSettings`) in the row's menu and as a VoiceOver action;
///          the row's menu is one menu, with Open Document and the move items, where the move items were a
///          second `.contextMenu` over the first
struct EntryRow: View {
    @Binding var entry: CollectionEntry
    let availableNotes: [ResearchNote]
    /// The document's header/title from the indexed cache, when the volume is indexed
    /// (Authoring Phase 1 row parity with `MacEntryRow`). `nil` falls back to the id.
    var documentHeader: String? = nil
    /// The containing volume's display title from the manifest. `nil` falls back to the
    /// volume id.
    var volumeTitle: String? = nil
    /// The document's ISO date (`date_iso`) from the index, shown alongside the volume.
    var documentDate: String? = nil
    /// Whether this document appears on more than one entry of the collection — shows
    /// the subtle "Also in collection" badge (A4, duplicates allowed).
    var isDuplicate: Bool = false
    /// Opens the per-entry inspector for this row (Collections Manager M2, D3). The
    /// presenting editor decides the surface: an iPhone `.sheet` or an iPad selection-
    /// driven `.inspector` column.
    var onInspect: () -> Void

    /// Opens this entry's document in the app's reader (#755 / audit M-18, M-19).
    ///
    /// A separate action rather than a change to the row tap: the tap has opened the configure
    /// inspector since Composer v2 §D, and researchers rely on it. What was missing was any route
    /// at all — the Collections module contained no `openDocument`, `openBrowseDocument` or
    /// `DocumentView` reference anywhere, making it the only document list in the app with no way
    /// into the reader. Every other one (search, history, chronology, research, graph, related,
    /// neighbours) opens it.
    var onOpenDocument: (() -> Void)? = nil
    /// Whether to render the trailing **⚙ Configure** pill (Composer v2 §D). `true` on the iPad
    /// (regular-width) rows where the pill is the labeled configure trigger; `false` on the iPhone
    /// (compact) drill-in rows, where the whole-row disclosure is the trigger, so the row shows a
    /// chevron accessory instead — matching the §C iPhone canvas.
    var showsConfigurePill: Bool = true
    /// Moves the row one visible position up (UI audit A4); `nil` omits the action.
    var onMoveUp: (() -> Void)? = nil
    /// Moves the row one visible position down (UI audit A4); `nil` omits the action.
    var onMoveDown: (() -> Void)? = nil
    /// Opens *Same settings as…* with this document as the source (L47): its settings given to other documents of the
    /// collection. `nil` omits the item and the action, where the collection has no other document or takes no
    /// hand-added entries.
    var onSameSettings: (() -> Void)? = nil

    /// The reader's text size: at an accessibility size the title and its volume line wrap whole.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// How many lines the title and the volume line take: two, or as many as they need at an accessibility size, where
    /// two lines held a few words of a title (#1761).
    private var lineLimit: Int? { dynamicTypeSize.isAccessibilitySize ? nil : 2 }

    /// The entry's title of the author's, trimmed, or `nil` where none is given.
    private var titleOverride: String? {
        let title = entry.titleOverride?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return title.isEmpty ? nil : title
    }

    /// The row's first line: the title of the author's, else the indexed header, else the raw id (L34, J38).
    private var primaryLine: String { titleOverride ?? documentHeader ?? entry.documentId }

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 6) {
                // Document identity. A title of the author's is the primary line, with the volume's
                // heading under it, as every export prints a titled document (L34, J38); else the
                // indexed header, with the raw id as the fallback for unindexed volumes.
                Text(primaryLine)
                    .font(.body)
                    .lineLimit(lineLimit)
                    .accessibilityLabel(
                        String(localized: "collection.entry.document.accessibility",
                               defaultValue: "Document \(primaryLine)")
                    )
                if titleOverride != nil, let header = documentHeader, !header.isEmpty {
                    Text(header)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(lineLimit)
                }

                // Volume context (+ document id and date when the header is shown above, so
                // the citation stays checkable at a glance).
                Text([
                    documentHeader != nil ? entry.documentId : nil,
                    volumeTitle ?? entry.volumeId,
                    documentDate,
                ].compactMap(\.self).joined(separator: " · "))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(lineLimit)

                // Duplicate marker (A4): the same document appears on another entry.
                if isDuplicate {
                    Label(String(localized: "collection.entry.duplicate",
                                 defaultValue: "Also in collection"),
                          systemImage: "doc.on.doc")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                // Labeled override chips (Composer v2 §3): body depth, note count, and override
                // flags project the inspector's state — text-only pills, shown only when a value
                // differs from the collection default, so an untouched row stays clean.
                BreadcrumbFlowLayout(horizontalSpacing: 4, verticalSpacing: 4) {
                    entryStatusChips(entry: entry, availableNoteCount: availableNotes.count)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // Configure trigger (Composer v2 §D). iPad (regular): the labeled ⚙ Configure pill.
            // iPhone (compact): the whole-row disclosure is the trigger, so show a chevron accessory
            // instead of the pill — matching the §C drill-in canvas.
            if showsConfigurePill {
                ConfigurePill(action: onInspect)
            } else {
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
        }
        .padding(.vertical, 4)
        // Whole-row tap focuses the inspector on this document (#188-E). `.contentShape` makes the
        // padding/Spacer regions hit-testable; the Configure Button (when shown) consumes its own tap
        // first, so there is no double-fire, and a discrete tap does not swallow swipe-to-delete.
        .contentShape(Rectangle())
        .onTapGesture { onInspect() }
        // #755: the reader route. Long-press rather than tap, so the established configure gesture
        // is untouched; also exposed as a VoiceOver action, since a context menu alone is not. Since L47 the one
        // menu holds Same Settings for Others… and the move items too, so no second `.contextMenu` stands over it.
        .contextMenu {
            if let onOpenDocument {
                Button {
                    onOpenDocument()
                } label: {
                    Label(String(localized: "collection.entry.openDocument",
                                 defaultValue: "Open Document"),
                          systemImage: "book.pages")
                }
            }
            if let onSameSettings {
                Button(action: onSameSettings) {
                    Label(CollectionSameSettingsSheet.actionTitle, systemImage: "square.on.square")
                }
            }
            entryMoveContextMenuItems(onMoveUp: onMoveUp, onMoveDown: onMoveDown)
        }
        .accessibilityAction(named: Text(String(localized: "collection.entry.openDocument",
                                                defaultValue: "Open Document"))) {
            onOpenDocument?()
        }
        .modifier(SameSettingsAccessibilityAction(action: onSameSettings))
        // Without the pill (iPhone) the row itself is the configure control: merge its children into
        // one focusable button and bridge VoiceOver activation to `onInspect` — a bare
        // `.onTapGesture` is not exposed to VoiceOver. With the pill (iPad) the `ConfigurePill` is
        // already the labeled a11y button, so the row's children stay individually navigable.
        .modifier(EntryRowConfigureAccessibility(enabled: !showsConfigurePill, action: onInspect))
        .entryMoveControls(onMoveUp: onMoveUp, onMoveDown: onMoveDown, includesContextMenu: false)
    }
}

/// *Same Settings for Others…* as a document row's VoiceOver action (L47), where the row offers it: a context menu
/// alone is not offered to VoiceOver (#755).
struct SameSettingsAccessibilityAction: ViewModifier {
    /// Opens the sheet; `nil` offers no action.
    let action: (() -> Void)?

    func body(content: Content) -> some View {
        if let action {
            content.accessibilityAction(named: Text(CollectionSameSettingsSheet.actionTitle), action)
        } else {
            content
        }
    }
}

/// Accessibility grouping for the pill-less (iPhone drill-in) `EntryRow`: collapses the row's
/// identity + status chips into a single focusable **button** and wires VoiceOver activation to the
/// configure action, since a bare `.onTapGesture` is not surfaced to VoiceOver. Inert on the pill
/// path — the `ConfigurePill` is already a labeled button and the row stays child-navigable.
private struct EntryRowConfigureAccessibility: ViewModifier {
    /// Whether to apply the button grouping (true on the iPhone chevron rows).
    let enabled: Bool
    /// The configure action VoiceOver activation invokes.
    let action: () -> Void
    func body(content: Content) -> some View {
        if enabled {
            content
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)
                .accessibilityHint(Text(String(localized: "collection.entry.configure.hint",
                                                defaultValue: "Opens this document’s settings")))
                .accessibilityAction { action() }
        } else {
            content
        }
    }
}

// MARK: - UnrecognizedEntryRow

/// Inert placeholder for an entry whose `kind` was written by a newer app version
/// (`CollectionEntryKind.unrecognized`). Shown by both managers so a future entry kind
/// synced via CloudKit degrades to an explanatory row instead of a junk document row.
/// Deliberately offers no controls: the entry's data belongs to the newer build, so this
/// build must neither edit nor delete it (Authoring Phase 1 sync guard).
///
/// Version history:
///   1.0 — Authoring Phase 1 (Session 2026-07-02)
struct UnrecognizedEntryRow: View {
    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(String(localized: "collection.entry.unrecognized.title",
                            defaultValue: "Unsupported entry"))
                    .font(.callout)
                Text(String(localized: "collection.entry.unrecognized.detail",
                            defaultValue: "Update FRUS Explorer to view this entry."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: "questionmark.square.dashed")
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Entry status chips (Collections Manager M2, D3)

/// One quiet, read-only status chip projecting a slice of a document entry's inspector
/// state onto the (now pure-reporting) row, so the collection list stays scannable
/// while still communicating configuration at a glance (Collections Manager M2, D3).
/// Compact and capsule-styled; never a control — every edit routes to the inspector.
///
/// Version history:
///   1.0 — Collections Manager M2 (D3): initial implementation
///   1.1 — #1477: drawn at the row's background prominence (``CollectionChipStyle``), so it reads on a selected Mac row
///   1.2 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
struct EntryStatusChip: View {
    /// The chip's short localized label.
    let text: String
    /// Whether the row behind the chip is drawn selected — `.increased` on a selected Mac outline row (#1477).
    @Environment(\.backgroundProminence) private var backgroundProminence

    var body: some View {
        let colors = CollectionChipStyle.colors(on: backgroundProminence)
        // Text-only accent-tinted pill (Composer v2 §3): a *labeled* override chip, never an icon
        // tile — the word alone ("Summary", "7 notes", "Headnote") carries the meaning, matching the
        // redesign's managed-disclosure rule that document rows show only labeled chips.
        Text(text)
            .font(.caption2)
            .foregroundStyle(colors.foreground)
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(colors.background, in: RoundedRectangle(cornerRadius: 5))
            .accessibilityElement(children: .combine)
    }
}

/// Whether a document entry's headnote is **resolved on** — its own explicit `includeHeadnote`
/// override if set, else its section's headnote default (L43: the nearest enclosing heading's own
/// `headnoteDefault`, J24), else the owning collection's `defaultIncludeHeadnote` (Composer redesign 3).
/// Mirrors the resolver's headnote cascade, so the row's Headnote chip reflects what will actually
/// export, including an inherited default.
@MainActor
func collectionEntryHeadnoteIsResolvedOn(_ entry: CollectionEntry) -> Bool {
    if let own = entry.includeHeadnote { return own }
    return collectionEntrySectionHeadnoteDefault(entry) ?? entry.collection?.defaultIncludeHeadnote ?? false
}

/// The headnote default of the section `entry` sits in (L43): the nearest enclosing heading's
/// `headnoteDefault`, through `CollectionOutline`'s ancestor cascade, as the resolver reads it; `nil` where no
/// enclosing heading sets one, or the entry is not in its collection's list.
@MainActor
func collectionEntrySectionHeadnoteDefault(_ entry: CollectionEntry) -> Bool? {
    guard let collection = entry.collection else { return nil }
    let entries = collection.documentEntries ?? []
    // Each document row asks, so the common case, where no section sets one, costs no sort.
    guard entries.contains(where: { $0.headnoteDefault != nil && $0.entryKind == .heading }) else { return nil }
    let ordered = entries.inPositionOrder()
    guard let index = ordered.firstIndex(where: { $0.id == entry.id }) else { return nil }
    return CollectionOutline.sectionOverrideValues(
        ordered.map(CollectionOutline.StructuralRef.init),
        headingValues: ordered.map { $0.entryKind == .heading ? $0.headnoteDefault : nil })[index]
}

/// The read-only status chips for one **document** entry — body depth (when overridden),
/// the research-note projection (effective count, or "Notes off" when notes are turned off
/// for the entry), and the override flags (highlights off, headnote, see-also). Shared by
/// `MacEntryRow` (macOS) and `EntryRow` (iOS) so both rows report identically (Collections
/// Manager M2, D3). Emits nothing when the entry is at its defaults, keeping an untouched
/// row clean.
///
/// - Parameters:
///   - entry: The document entry whose configuration is projected.
///   - availableNoteCount: How many research notes the document has — used to size the
///     note-count chip in the empty-`selectedNoteIds` (= all) case (D5).
@MainActor @ViewBuilder
func entryStatusChips(entry: CollectionEntry, availableNoteCount: Int) -> some View {
    // Body depth — only when the entry overrides the collection/section default. The chip uses the
    // short label ("Summary", not "Summary only"), which reads cleanly in a wrapping pill row.
    if let raw = entry.bodyDepthOverride,
       let depth = CollectionBodyDepth(rawValue: raw) {
        EntryStatusChip(text: depth.chipLabel)
    }

    // L46: at the selected passages depth, its own or followed, what the document prints: its passages' count, or that
    // it has none and prints its heading only, or how many are left out (the owner's answers 3 and 4).
    if entry.entryKind == .document, CollectionSelectedPassages.depth(of: entry) == .selectedPassages {
        EntryPassagesChip(entry: entry)
    }

    // Research notes: when the entry has turned notes off (D5 uncheck-last end state, or
    // an explicit override) no notes export, so report "Notes off" — mirroring the
    // "Highlights off" chip — rather than a misleading count. Otherwise show the effective
    // note count (D5 semantics): explicit selection wins; else the legacy single-note link
    // counts as one; else empty = all of the document's notes.
    if entry.includeNotesOverride == false {
        EntryStatusChip(
            text: String(localized: "collection.entry.chip.notesOff",
                         defaultValue: "Notes off"))
    } else {
        let noteCount: Int = {
            if !entry.selectedNoteIds.isEmpty { return entry.selectedNoteIds.count }
            if entry.researchNoteId != nil { return 1 }
            return availableNoteCount
        }()
        if noteCount > 0 {
            // Proper singular/plural: "1 note" vs "7 notes" (the earlier "%lld notes" printed
            // "1 notes"; the prototype's "1 documents" is likewise a mock bug not to replicate).
            EntryStatusChip(
                text: CountCopy.phrase(noteCount,
                                       one: String(localized: "collection.entry.chip.notes.one",
                                                   defaultValue: "1 note"),
                                       many: String(localized: "collection.entry.chip.notes.other",
                                                    defaultValue: "%@ notes")))
        }
    }

    // Highlights explicitly turned off for this entry.
    if entry.applyHighlightsOverride == false {
        EntryStatusChip(
            text: String(localized: "collection.entry.chip.highlightsOff",
                         defaultValue: "Highlights off"))
    }

    // Headnote — resolution-aware (Composer redesign 3): the chip shows whenever a headnote will
    // actually export for this document, whether opted in explicitly per-entry or inherited from the
    // collection's `defaultIncludeHeadnote`.
    if collectionEntryHeadnoteIsResolvedOn(entry) {
        EntryStatusChip(
            text: String(localized: "collection.entry.chip.headnote",
                         defaultValue: "Headnote"))
    }

    // Related-documents "See also" line opted in.
    if entry.includeRelatedDocuments == true {
        EntryStatusChip(
            text: String(localized: "collection.entry.chip.seeAlso",
                         defaultValue: "See also"))
    }
}

// MARK: - EntryPassagesChip (L46)

/// The chip a document's row shows at the selected passages depth (L46): *3 passages*, *No passages*, *No passage
/// found* or *1 passage left out*, read by the export's rule (`CollectionSelectedPassages.resolution(of:appState:in:)`),
/// which VoiceOver reads as the sentence the document's settings print. The owner's answers 3 and 4: the editor's row says
/// that a document has no passage and prints its heading only, and that a passage whose words its text no longer holds
/// is left out.
///
/// Until its document is read it shows what the entry offers, read from the store: the count of its passages, or *No
/// passages*. It reads its document when it appears and when the entry's choice changes, through the parse cache an export
/// reads, and parses nothing where every passage was made against the text the volume holds now.
///
/// Version history:
///   1.0 — L46: initial implementation
struct EntryPassagesChip: View {
    /// The document entry.
    let entry: CollectionEntry

    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    /// What the document prints, once read.
    @State private var resolution: CollectionSelectedPassages.Resolution?

    /// What the read depends on: the entry's choice, the passages it keeps from a file, and its depth.
    private var signature: [String] {
        [entry.selectedHighlightIds.map(\.uuidString).joined(separator: ","), entry.text ?? "",
         entry.bodyDepthOverride ?? "", entry.collection?.defaultBodyDepth ?? ""]
    }

    /// What the chip says: the read, else what the entry offers, as if each of its passages printed.
    private var shown: CollectionSelectedPassages.Resolution {
        if let resolution { return resolution }
        let offered = CollectionSelectedPassages.offered(by: entry, in: modelContext)
        return CollectionSelectedPassages.Resolution(origin: offered.origin, offered: offered.passages.count,
                                                     printed: offered.passages.count, notFound: 0, placed: false)
    }

    var body: some View {
        let text = CollectionSelectedPassages.chipText(shown) ?? CollectionBodyDepth.selectedPassages.chipLabel
        EntryStatusChip(text: text)
            .accessibilityLabel(CollectionSelectedPassages.sentence(shown) ?? text)
            .accessibilityIdentifier("collection.entry.chip.passages")
            .task(id: signature) {
                resolution = await CollectionSelectedPassages.resolution(of: entry, appState: appState, in: modelContext)
            }
    }
}

// MARK: - InlineNoteCreateSheet

/// Focused sheet for creating a new `ResearchNote` from within a collection editor. For
/// full note editing (tags, projects, summaries) use `ResearchNoteEditorView` from the
/// document view. Shared by the macOS manager and the iOS `CollectionEditorView` — the
/// per-entry inspector's "New Note…" affordance (Collections Manager M2, D5).
///
/// Version history:
///   1.0 — extracted from MacCollectionManagerView (Collections Manager M2): made
///          cross-platform + localized so the iOS editor's inspector can open it too
struct InlineNoteCreateSheet: View {

    @Environment(\.modelContext) private var modelContext
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    /// The document the note is filed under.
    let documentId: String
    /// The document's volume.
    let volumeId: String
    /// The active project to file the note under, if any.
    let activeProjectId: UUID?
    /// Called with the newly created note after it is inserted and indexed.
    let onCreated: (ResearchNote) -> Void

    @State private var bodyText = ""

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(String(localized: "collection.entry.newNote.title",
                            defaultValue: "New Research Note")).font(.headline)
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 12)

            Divider()

            TextEditor(text: $bodyText)
                .font(.body)
                .padding(12)
                .frame(minHeight: 140)
                .scrollContentBackground(.hidden)

            Divider()

            HStack {
                Button(String(localized: "common.cancel", defaultValue: "Cancel")) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Button(String(localized: "collection.entry.newNote.save",
                              defaultValue: "Save Note")) {
                    let trimmed = bodyText.trimmingCharacters(in: .whitespacesAndNewlines)
                    let note = ResearchNote(
                        documentId: documentId,
                        volumeId: volumeId,
                        bodyText: trimmed,
                        projectIds: activeProjectId.map { [$0] } ?? []
                    )
                    modelContext.insert(note)
                    try? modelContext.save()   // ensure Research window @Query updates promptly
                    // Push immediately so note text is searchable in this session.
                    //
                    // Text only. Passing `userTagIds: nil` here used to set the document's
                    // `user_tag_ids` to NULL — and that column is per document, not per note, so
                    // creating an untagged note erased tags another note on the same document had
                    // contributed. They came back at the next launch's push, which is why it was
                    // invisible. `note_text` is per document for the same reason, which is why the
                    // rebuild reads every note on it rather than writing this one's body (#1280).
                    if let pipeline = appState.indexingPipeline {
                        let vid = volumeId
                        let did = documentId
                        Task {
                            await ResearchNote.reindexNoteText(volumeId: vid, documentId: did,
                                                               in: modelContext, pipeline: pipeline)
                        }
                    }
                    onCreated(note)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(bodyText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
        }
        .frame(minWidth: 440, minHeight: 280)
        // A bare VStack with no navigation container and no toolbar of any kind, so the body
        // TextEditor had no dismissal at all. The frame stays: it is this sheet's only size on
        // Mac. (That 440pt frame also clips on a 402pt iPhone — a real but separate layout
        // defect, deliberately not bundled here.)
        //
        // **UNVERIFIED IN THIS HOST.** The identical modifier is INERT over the year-range
        // popover — measured in `KeyboardDismissBarReachTests`, which proves the field is focused
        // and then finds no Done — because a popover hosts its content detached from the
        // presenter, so `.keyboard` toolbar placement never reaches it. A sheet is not a popover
        // and may well behave differently, but nobody has watched this one. If the bar does not
        // appear, the fix is the same shape as the popover's: a plain Done in this VStack's own
        // chrome calling `KeyboardDismissBar.dismiss()`. Unlike the popover, this sheet at least
        // has visible Cancel/Save, so the failure mode is awkward rather than trapping.
        .keyboardDismissBar()
    }
}

// MARK: - Counts

extension CollectionHeadingRow {
    /// Delete Section's message. It read "the 0 entries it contains" on an empty heading and "the 1 entries" on a heading
    /// of one (row L139, #2229): no entries is a sentence of its own (the owner's answer 669).
    ///
    /// - Parameter entries: The entries under the heading.
    /// - Returns: The message, its count grouped for the locale.
    nonisolated static func deleteSectionMessage(entries: Int) -> String {
        guard entries > 0 else {
            return String(localized: "collection.section.delete.confirm.message.none",
                          defaultValue: "Deletes this heading. It contains no entries.")
        }
        return CountCopy.phrase(entries,
                                one: String(localized: "collection.section.delete.confirm.message.one",
                                            defaultValue: "Deletes this heading and the %@ entry it contains."),
                                many: String(localized: "collection.section.delete.confirm.message.many",
                                             defaultValue: "Deletes this heading and the %@ entries it contains."))
    }
}

// MARK: - A row's entry in the outline (row L200)

extension Array {
    /// The element at `index`, or `gone` where the array no longer has that place: what a row binds to,
    /// `$sortedEntries[row.index, or: entry]` (row L200).
    ///
    /// A row's binding can be read after its entry has left the outline and before the list has been drawn again, as when the list
    /// asks a row for its swipe actions while it deletes itself. Read as `$sortedEntries[row.index]`, the outline's last row
    /// was past its end by then, and the app ended.
    ///
    /// - Parameters:
    ///   - index: The row's place.
    ///   - gone: The element that was there when the row was drawn. Nothing is written once the place is gone.
    subscript(index: Int, or gone: Element) -> Element {
        get { indices.contains(index) ? self[index] : gone }
        set { if indices.contains(index) { self[index] = newValue } }
    }
}

// MARK: - CollectionContentsRows (R14)

/// The entries' rows in the Contents list of the Mac's Collections window: one view a row, and no tag on it, so that the
/// list builds the rows it shows and not one for each entry (R14, the owner's answer 887).
///
/// A Mac list needs two things of every row before it lays them out: how many views it is, and the value that choosing it
/// gives. It can't learn the first from a row that is itself a choice between views, nor the second from a row with a
/// `.tag`, without building the row. The pane draws again as the reader types in Collection settings, and each time it built
/// all 307 rows of a collection of 307 documents, so that a letter showed after 1.5 s. One container makes each row one
/// view, and a row is chosen by its id, which is a `UUID` as the list's selection is. Both are needed: in a list of 400 on
/// macOS 27.3, a container with a tag built 301 rows at each drawing, no container and no tag 400, and a container with no
/// tag 15.
///
/// The pane is compiled for the Mac alone, where no test target runs. These rows are compiled for the iPhone and iPad too,
/// so that `CollectionContentsRowsTests` can host them.
///
/// Version history:
///   1.0 — R14: initial implementation
struct CollectionContentsRows<Row: View>: View {

    /// The rows, in the list's order.
    let rows: [CollectionOutline.VisibleRow]
    /// Moves the dragged rows to the place they were dropped at.
    let onMove: (IndexSet, Int) -> Void
    /// One entry's row, whatever its kind. It must carry no `.tag`.
    @ViewBuilder let row: (CollectionOutline.VisibleRow) -> Row

    var body: some View {
        ForEach(rows) { shown in
            VStack(alignment: .leading, spacing: 0) {
                row(shown)
            }
        }
        .onMove(perform: onMove)
    }
}
