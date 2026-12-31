// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftUI
import SwiftData

// MARK: - CollectionEntryInspector

/// The **per-entry control surface** for one collection entry (Authoring Phase 5): its
/// identity (header, volume), the user's own annotations for it (research notes,
/// highlights, tags, AI summary), its archival provenance (source note, cross-reference
/// count), the headnote controls, and the per-entry **export overrides** — highlights
/// (with per-highlight selection, A8), research notes, source note, footnotes, summary
/// prompt, and the related-documents line (A10). Every override is optional: "Default"
/// inherits the nearest ancestor heading's section default, else the collection setting
/// — resolved in exactly one place, `CollectionContentResolver`.
///
/// A **heading entry** presented here shows the section-defaults variant instead: the
/// same override controls, applied to every document the section owns (unless a
/// document sets its own).
///
/// Opened from an entry row so the manager is a place to *see* — and now *shape* — the
/// full range of document-level data while composing. It reuses the app's existing
/// stores (`CrossReferenceStore`, `IndexingPipeline`, SwiftData) and reads no new data.
///
/// Version history:
///   1.0 — Collections rework Phase 2: editorial data surface
///   1.1 — extracted from CollectionEditorView.swift (Session 2026-07-02, Collections Authoring Phase 1)
///   1.2 — Authoring Phase 5: the "first non-empty summary" display became prompt-aware
///          (prefers the collection's `summaryPromptId`, labels the producing prompt);
///          new Headnote section — toggle `includeHeadnote` and pick the
///          `GeneratedSummary` (`headnoteSummaryId`) rendered above the body in exports
///   1.3 — Authoring Phase 5 (excerpts): the highlight count became a highlight *list*
///          (colour chip + passage preview) with a per-highlight "Insert as Excerpt"
///          action (creation path c) — the capture is handed to the presenting editor
///          via `onInsertExcerpt`, which appends through the shared `CollectionExcerpts`
///          factory; highlights without stored text stay listed but not insertable
///   1.4 — Authoring Phase 5 (read-write inspector): the Export Overrides section
///          (highlights / notes / source note / footnotes / summary prompt / related
///          documents, each Default-On-Off), per-highlight include checkboxes writing
///          `selectedHighlightIds` (empty = all; unselecting every passage turns
///          highlights off for the entry, since the empty set means "all"), the
///          excerpts-in-this-collection list, and the heading (section-defaults)
///          variant. Honesty audit: the footnote override carries a caption naming its
///          real reach (HTML exports + preview; PDF/DOCX footnotes are ungated — a
///          pre-existing gap), and tags keep reading as data, not a control
///   1.5 — Footnote gate closed in PDF/DOCX (owner decision 2026-07-03): the honesty
///          caption under the footnote override is gone — the setting now gates all
///          three export formats and the preview, so there is no gap left to disclose
///   1.6 — Session 2026-07-04 (macOS UI audit B8): `isInspectorColumn` presentation
///          flag — the macOS Collections manager now hosts this view in a trailing
///          `.inspector` column (sized via `inspectorColumnWidth` instead of the
///          sheet's min-size frame) so the outline stays visible and editable while
///          overrides and "Insert as Excerpt" act on it; the sheet presentations
///          (iOS/iPad, shared heading row) are unchanged
///   1.7 — Collections Manager M2 (D3/D5): the inspector is now the single per-entry
///          edit surface. It absorbs the **body-depth Picker** (leading Export Overrides
///          as the parent gate the rest refine — moved verbatim from the reporting rows)
///          and gains **per-note include toggles** (D5, empty = all, mirroring the
///          per-highlight checkboxes and `setHighlightIncluded`) co-located with the
///          Research-notes whether-gate, plus the "New Note…" affordance threaded from
///          the editors via `onNewNote`. The reporting rows now show read-only status
///          chips only
///   1.8 — Collections Manager M3 (D4): the identity section gains a **title-override**
///          `TextField` — one field driving both the ToC label and the export heading —
///          showing the derived default (`derivedTitlePlaceholder`) as placeholder;
///          clearing it restores the derived title (empty → `nil`). Document-only; the
///          heading variant is unchanged (a section edits its title inline via its row).
///          M3 review finding 1: the placeholder now resolves the true history.state.gov
///          citation (`resolvedCitation`, from manifest volume metadata + document number)
///          so it shows exactly what `exportHeading` produces when the field is blank —
///          previously it showed the source-note header, which `exportHeading` never uses
///   1.9 — #1406: that citation is `exportCitation(documentId:volumeId:manifestEntry:pipeline:)`,
///          naming the volume's printed number (`CitableDocumentNumber`), as the export now does
///   1.10 — #1791: the per-note include rows are one copy of each note, however many are stored
///   1.11 — 2026-10-31: a structured summary shows as its labelled fields, not its stored JSON, in the headnote
///          card and the AI summary preview; Edit opens on the fields as *Label: text* paragraphs and saves plain
///          text, and Regenerate stores the format its prompt answers in, which it had dropped to `.general`
///          (`headnoteSeedText(_:)`)
///   1.12 — L19 (#1919, IPA-4): **Open Document** at the head of a document's identity, where a host passes
///          `onOpenDocument` (the iPhone drill-in and the iPad Configure sheet)
///   1.13 — L20 (#1920, HCD-5): Regenerate's unavailable error says why (`AppleIntelligenceAvailability`)
///   1.14 — L34 (R2b's finding): the headnote card falls back to the newest stored summary, through the rule the
///          export's headnote reads (`SummaryRecency.headnoteFallback`), where both took the oldest
///   1.15 — L58: `onAddNoteOnTheText`, passed on to the collection's settings for the Note on the Text's line
///   1.16 — L44 (the design's §4.2 and §5.2; #2006): a section's sheet holds the section's seven and nothing of the
///          collection's, so the Collection section, the Document | Composition segment, `showsCollectionSettings`,
///          `onApplyPreset` and `onAddNoteOnTheText` are gone; a picker's first choice says what it follows and what that
///          is (*Follow the section: On*, *Follow the collection: Off*), where it read *Default* over a caption
///          *Default → On* that did not say who decided; each setting is named as everywhere else
///          (`CollectionSetting`); each research note's and highlight's switch is named by its opening words
///   1.17 — L45 (the Collections design's §5.3): `reveal`, a part of the document the Mac's preview pointed at, whose
///          control the column brings into view once it has loaded (`CollectionInspectorControl`); nothing moves focus
///   1.18 — L59 (the design's §8.1, item 13): the document's opening drawn in its settings, from its plan
///          (`CollectionOpeningDrawing`), under *Title override* and *Date line*, closed under its name until opened at an
///          accessibility text size; `onCloseColumn`, the iPad's settings column under a header of its own; `reveal` from
///          the iPad's preview too
///   1.19 — L69 (decision 297): the headnote card's chip names whose headnote it is, as the export does
///          (`HeadnoteWriterChip`), where a colleague's read *Yours*; VoiceOver reads the export's line for it; its
///          `Label` is pinned to its title and icon, and it goes under the card's title where the two do not fit
///   1.20 — L83 (#2130): **Write Your Own** opens the headnote card's editor blank over Apple Intelligence's draft, or an
///          edit of it, and what it saves is the compiler's own (`.userWritten`), where every save over such a draft
///          was `.aiEdited`, so a headnote written from scratch on a document with a summary was captioned as an edited
///          draft; Edit's editor over such a draft says how its save is captioned. The rule is
///          ``headnoteSave(draft:seedText:seedAuthorship:startedBlank:)``, and the write, static so a test drives it,
///          ``swapHeadnoteDraft(text:authorship:format:for:in:)``
///   1.21 — L94 (D4 and D5 of the owner's Mac sitting of 2026-12-03): **Edit** and **Write Your Own** open the editor
///          with the caret in it; **Regenerate** over a headnote the reader wrote, or their edit of a draft, asks
///          *Replace your headnote with a new draft?* first (answer 148; ``regenerateAsksFirst(seedAuthorship:)``)
///   1.22 — L109: *Title override* is named for VoiceOver, and its placeholder is the citation without the exporters'
///          italic marks (#2084; ``titlePlaceholder(citation:volumeTitle:volumeId:documentId:)``); on the Mac the
///          inspector column's **Done** closes the column (``onCloseColumn``), where `dismiss()` closed the whole
///          Collections window (L84's finding)
///   1.23 — L113 (#2090): at *Selected passages*, each passage the export leaves out is marked *Left out* in the list,
///          a highlight's while its switch is on and a collection file's while the file's passages print, where only the
///          sentence under the list counted them
///   1.24 — L134 (#2217): at *Selected passages*, unchecking the last highlight of a document whose entry keeps a
///          collection file's passages returns it to those, as the list's sentence says, where it chose none and printed
///          the heading; the rule is the kit's (`CollectionSelectedPassages.selection(afterSetting:…)`), and "none
///          chosen" stored there by 1.1 prints the file's passages too (`choosesNoHighlight(_:)`); the caption over such
///          an entry's highlights says so (`collection.inspector.highlight.passagesCaption.fileKept`)
///   1.25 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
///   1.26 — L170 (the owner's answer 860): the headnote card's buttons are ``HeadnoteButtons``, and on an iPhone they stand one
///          under another where they don't fit on one line, where they stayed on it and broke their words
///   1.27 — 2026-12-30 (row L210): a source note that can't be read says so, and not that the document has none
///   1.28 — L193: the drawn opening has the collection's own number over it, where the collection numbers its documents. A
///          headnote's draft says which part of the document it's on, and can be stopped (the owner's answer 981); and where
///          the document's text couldn't be read it says so, and not that there is none (L210's rule)
///   1.29 — 2026-12-31 (row L207; the owner's answer 1064): VoiceOver says a passage's color by the reader's name for it
struct CollectionEntryInspector: View {

    /// One highlight row offered for excerpt insertion (Authoring Phase 5).
    private struct HighlightChoice: Identifiable {
        /// The source highlight's id — row identity only, never serialized.
        let id: UUID
        /// The ready-to-insert capture; `nil` when the highlight has no stored text
        /// (pre-Session-131), which leaves the row visible but not insertable.
        let capture: CollectionExcerptCapture?
        /// The highlight's colour, for the row chip.
        let color: DocumentHighlight.Color
        /// The passage the highlight gives at the selected passages depth, as the export reads it (#2090, L113): the
        /// value the resolution names when the export leaves the passage out.
        let passage: CollectionSelectedPassages.Passage
    }

    /// One summarization prompt offered by the summary-prompt override picker.
    private struct PromptChoice: Identifiable {
        /// The `SummarizationPrompt.id`.
        let id: UUID
        /// The prompt's display name.
        let name: String
    }

    /// One research note offered by the per-note include toggles (D5). Row identity is
    /// the note's id (also the `selectedNoteIds` element); the preview is its first line.
    private struct NoteChoice: Identifiable {
        /// The `ResearchNote.id` — row identity and the `selectedNoteIds` element.
        let id: UUID
        /// A short single-line preview of the note body, or the untitled fallback.
        let preview: String
    }

    /// The entry whose document is being inspected.
    let entry: CollectionEntry

    /// Appends an excerpt entry to the owning collection (Authoring Phase 5, creation
    /// path c) — supplied by the presenting editor so its entry list stays in sync.
    /// `nil` (e.g. a future read-only presentation) hides the insert buttons.
    var onInsertExcerpt: ((CollectionExcerptCapture) -> Void)? = nil

    /// Creates a new `ResearchNote` for this document and links it to the entry (D5) —
    /// supplied by the presenting editor (it owns the note-create sheet + entry list).
    /// `nil` (the heading variant, or a future read-only presentation) hides the
    /// "New Note…" affordance in the per-note include list.
    var onNewNote: (() -> Void)? = nil

    /// Whether this presentation is the macOS Collections manager's trailing
    /// `.inspector` column (UI audit B8) rather than a sheet. In the column the
    /// sheet's min-size frame is replaced by `inspectorColumnWidth` sizing; the Done
    /// button stays, and closes the column through ``onCloseColumn``, which the manager passes (L109): the column is no
    /// presentation, so the `dismiss()` a sheet's Done calls closed the whole Collections window there (L84's walk).
    /// Defaults to `false` — the iOS/iPad sheets and the shared heading-row sheet are unaffected.
    var isInspectorColumn: Bool = false

    /// Whether this is presented as a **drill-in push** onto an existing navigation stack (iPhone,
    /// Composer redesign 4). When `true` the inspector omits its own `NavigationStack` and Done
    /// button — the pushing stack's back button dismisses it. Defaults to `false` (sheet / macOS
    /// inspector column), which keeps the self-contained stack + Done.
    var isPushed: Bool = false

    /// Opens the entry's document in the reader (L19, #1919, IPA-4), from an **Open Document** button
    /// at the head of the document's identity. The iPhone drill-in and the iPad Configure sheet pass
    /// it; `nil` (the Mac's column, whose row has its own Open button, and the heading variant) shows
    /// no button. Until L19 the reader was reached from a collection on iPhone and iPad only by a
    /// row's long press, a context-menu item the main interface did not offer.
    var onOpenDocument: (() -> Void)? = nil

    /// A part of the document that a click in the Mac's preview, or a tap in the iPad's (L59), pointed at (L45), whose
    /// control the settings bring into view once they have loaded: a new value each click, so pointing at a part again
    /// brings its control back. `nil` everywhere else. Keyboard focus is not moved: it stays where the click was.
    var reveal: CollectionInspectorReveal? = nil

    /// Closes the column the inspector is drawn in, from its **Done**. `nil` everywhere else, where Done dismisses a sheet.
    /// - **The iPad's settings column** (L59; the design's §8.1, item 13): the column has its own header, a title and
    ///   **Done**, and no navigation stack of its own, since it stands inside the editor's, beside the outline and the
    ///   preview.
    /// - **The Mac's inspector column** (``isInspectorColumn``; L109, L84's finding): its toolbar's Done calls this,
    ///   where `dismiss()` closed the whole Collections window.
    var onCloseColumn: (() -> Void)? = nil

    @Environment(AppState.self) private var appState
    /// Whether the scroll to a pointed part's control is made without motion (L45).
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The reader's text size, at an accessibility size of which the drawn opening is closed until opened (L59).
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    /// The preferences record that holds what the reader calls the highlight colors (L207).
    @Query(sort: \SyncedPreferences.createdAt) private var preferences: [SyncedPreferences]
    /// What the reader calls the highlight colors.
    private var highlightNames: HighlightColorNames { HighlightColorNames(in: preferences) }

    @State private var header: String?
    @State private var volumeTitle = ""
    /// The resolved history.state.gov citation for this document, mirroring the resolver's
    /// derivation (manifest volume metadata + document number via
    /// `HistoryAtStateCitationFormatter`). Backs the title-override placeholder so it shows
    /// the real export-heading fallback (M3, finding 1); empty until `load()` resolves it.
    @State private var resolvedCitation = ""
    @State private var sourceNote: String?
    /// Whether that note couldn't be read, which isn't the same as a document that has none (row L210).
    @State private var sourceNoteIsUnread = false
    /// The volume's heading as the index stores it, which the drawn opening reads through the one reading (L59, L34);
    /// `nil` until `load()` reads it, and for a document the index does not hold.
    @State private var indexedHeader: String?
    /// The volume's dateline as the index stores it, beside ``indexedHeader``.
    @State private var indexedDateline: String?
    /// Whether the drawn opening is open, at an accessibility text size, where it is closed until the reader opens it.
    @State private var isOpeningShown = false
    /// The document's number in the collection, which the opening draws (L193; ``ownNumber``).
    @State private var keptNumber = KeptReading<Int?>()
    /// The AI summary row's text, as the reader shows it (``GeneratedSummary/readerText``).
    @State private var summaryPreview: AttributedString?
    @State private var summaryPromptName: String?
    /// The editable-headnote card's draft buffer + edit mode (Composer redesign).
    @State private var headnoteDraft: String = ""
    @State private var isEditingHeadnote = false
    /// Whether the open editor started blank, by **Write Your Own**, rather than on the headnote the card shows, by
    /// **Edit** (L83): what it saves is then the compiler's own, whoever wrote the headnote it replaces.
    @State private var headnoteStartedBlank = false
    /// Whether the card's editor has the keyboard's focus: given it as the editor opens, so what the reader types goes
    /// into it (L94; D4 of the owner's Mac sitting of 2026-12-03).
    @FocusState private var isHeadnoteEditorFocused: Bool
    /// Whether Regenerate is asking before it replaces a headnote the reader wrote or edited (L94; D5, answer 148).
    @State private var isAskingToReplaceHeadnote = false
    /// Whether *Generate* or *Regenerate* has been pressed and its draft hasn't come, so that a second press starts nothing
    /// while the document's text is being read. The card shows the draft's own run once there is one (L193;
    /// `SummaryRuns.headnoteRun(of:)`), and what stopped it, beside it (Composer redesign 2c-2c Regenerate).
    @State private var isRegenerating = false
    @State private var regenError: String?
    @State private var noteTexts: [String] = []
    /// The document's research notes as include-toggle rows (D5).
    @State private var noteChoices: [NoteChoice] = []
    @State private var tags: [String] = []
    @State private var highlightCount = 0
    /// The document's highlights as insertable rows (Authoring Phase 5).
    @State private var highlightChoices: [HighlightChoice] = []
    /// What the document prints at the selected passages depth, as its export resolves it (L46); `nil` at another depth,
    /// or until it is read.
    @State private var passagesResolution: CollectionSelectedPassages.Resolution?
    /// Ids of highlights inserted as excerpts during this presentation — feedback only.
    @State private var insertedHighlightIds: Set<UUID> = []
    @State private var crossRefCount = 0
    @State private var isLoading = true
    /// The summarization prompts offered by the summary-prompt override picker.
    @State private var promptChoices: [PromptChoice] = []

    /// Whether this presentation is the heading (section-defaults) variant.
    private var isHeading: Bool { entry.entryKind == .heading }

    /// The inspector's navigation title: the owning collection's name (#188-E), so the
    /// researcher always sees which collection they're editing. Falls back to the generic
    /// "Document Details" / "Section Details" role when the collection has no name yet.
    private var collectionDisplayTitle: String {
        let name = entry.collection?.name ?? ""
        guard !name.isEmpty else {
            return isHeading
                ? String(localized: "collection.inspector.section.title", defaultValue: "Section Details")
                : String(localized: "collection.inspector.title", defaultValue: "Document Details")
        }
        return name
    }

    var body: some View {
        if isInspectorColumn {
            // Inspector-column presentation (macOS Collections manager, B8): the
            // column's width is negotiated with the split view, not forced by the
            // sheet's fixed minimum frame.
            inspectorBody
                .inspectorColumnWidth(min: 340, ideal: 420, max: 560)
        } else if let onCloseColumn {
            columnBody(onClose: onCloseColumn)
        } else {
            inspectorBody
                #if os(macOS)
                .frame(minWidth: 420, minHeight: 480)
                #endif
        }
    }

    /// The shared presentation body. As a sheet or macOS inspector column it hosts the sectioned
    /// list in its own `NavigationStack` with a Done button; as an iPhone drill-in **push**
    /// (`isPushed`) it omits both, letting the pushing stack's back button dismiss it.
    @ViewBuilder private var inspectorBody: some View {
        if isPushed {
            inspectorList
        } else {
            NavigationStack { inspectorList }
        }
    }

    /// The iPad's settings column (L59): the sections under a header of the column's own, the title and **Done**, which
    /// closes it. No navigation stack, title or toolbar of its own: it stands inside the editor's stack, whose bar names
    /// the collection, beside the outline and the preview.
    private func columnBody(onClose: @escaping () -> Void) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Text(String(localized: "collection.inspector.title", defaultValue: "Document Details"))
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                Button(String(localized: "common.done", defaultValue: "Done"), action: onClose)
                    .fontWeight(.semibold)
                    .accessibilityIdentifier("collection.settingsColumn.done")
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            Divider()
            sectionsList
                .keyboardDismissBar()
        }
    }

    /// The sectioned inspector list + its title, Done button (sheet/column only), and load task. A part the Mac's
    /// preview pointed at has its control brought into view once the document's sections have loaded (L45).
    private var inspectorList: some View {
        sectionsList
            .navigationTitle(collectionDisplayTitle)
            .keyboardDismissBar()
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                if !isPushed {
                    ToolbarItem(placement: .confirmationAction) {
                        // L109 (L84's finding): the Mac's inspector column is no presentation of its own, so `dismiss()`
                        // there closed the whole Collections window. Its host's close closes the column alone.
                        Button(String(localized: "common.done", defaultValue: "Done")) {
                            if let onCloseColumn { onCloseColumn() } else { dismiss() }
                        }
                    }
                }
            }
    }

    /// The sections and their load task, scrolled to a pointed part's control once they have loaded (L45): what every
    /// presentation shows, under its own chrome (L59).
    private var sectionsList: some View {
        ScrollViewReader { proxy in
            List {
                // L44: a row's settings are the row's alone. The collection's are behind the editor's ⚙, in two steps, and
                // a section's sheet holds the section's seven (the design's §5.2), where it held 21, 15 of them the
                // collection's under other names.
                if isHeading {
                    headingIdentitySection
                    sectionDefaultsSection
                } else {
                    documentSections
                }
            }.measuresLastRows()
            .task { await load() }
            // L46: what the document prints at the selected passages depth, read as its export reads it.
            .task(id: passagesSignature) {
                if isAtPassagesDepth {
                    passagesResolution = await CollectionSelectedPassages.resolution(of: entry, appState: appState,
                                                                                     in: modelContext)
                } else {
                    passagesResolution = nil
                }
            }
            // L45: the pointed part's control, once the sections below the identity have loaded, so it stays where it is
            // brought. Centred, so the controls around it show what it belongs with. A turn of the main actor later,
            // so the sections the load has just drawn are rows the list holds when it scrolls.
            .onChange(of: isLoading ? nil : reveal, initial: true) { _, reveal in
                guard let reveal else { return }
                let control = CollectionInspectorControl.control(for: reveal.part)
                let animates = !reduceMotion
                Task { @MainActor in
                    if animates {
                        withAnimation(.easeInOut(duration: 0.25)) { proxy.scrollTo(control, anchor: .center) }
                    } else {
                        proxy.scrollTo(control, anchor: .center)
                    }
                }
            }
        }
    }

    /// The per-document sections (identity → provenance). The loading placeholder stands in until `load()` resolves.
    @ViewBuilder private var documentSections: some View {
        identitySection
        if isLoading {
            Section {
                HStack {
                    ProgressView()
                    Text(String(localized: "collection.inspector.loading",
                                defaultValue: "Loading document details…"))
                        .foregroundStyle(.secondary)
                }
            }
        } else {
            annotationsSection
            overridesSection
            headnoteSection
            excerptsSection
            provenanceSection
        }
    }

    private var identitySection: some View {
        Section {
            if let header, !header.isEmpty {
                Text(header).font(.headline).textSelection(.enabled)
            }
            // L19 (IPA-4): the reader, from the screen a row's tap opens.
            if let onOpenDocument {
                Button(action: onOpenDocument) {
                    Label(String(localized: "collection.entry.openDocument", defaultValue: "Open Document"),
                          systemImage: "book.pages")
                }
                .accessibilityIdentifier("collection.inspector.openDocument")
            }
            LabeledContent(String(localized: "collection.inspector.document", defaultValue: "Document"),
                           value: entry.documentId)
                .id(CollectionInspectorControl.document)
            LabeledContent(String(localized: "collection.inspector.volume", defaultValue: "Volume"),
                           value: volumeTitle.isEmpty ? entry.volumeId : volumeTitle)
            // M3 (D4): the per-document title override — one field driving BOTH the
            // collection ToC label and the top-of-document export heading. The derived
            // default shows as placeholder; clearing the field restores it (empty → nil).
            // Document-only — the heading variant edits its title inline via its row.
            VStack(alignment: .leading, spacing: 4) {
                TextField(
                    String(localized: "collection.inspector.titleOverride",
                           defaultValue: "Title override"),
                    text: Binding(
                        get: { entry.titleOverride ?? "" },
                        set: {
                            entry.titleOverride = $0.isEmpty ? nil : $0
                            OtherWriters.shared.typed(\CollectionEntry.titleOverride, in: entry)
                        }),
                    prompt: Text(derivedTitlePlaceholder)
                )
                // Named for VoiceOver, as the Date line is: a form's text field shows no title, and iOS 27 gives it none,
                // so it was named by its placeholder alone (#2084, L109).
                .accessibilityLabel(String(localized: "collection.inspector.titleOverride", defaultValue: "Title override"))
                .accessibilityIdentifier("collection.inspector.titleOverride.field")
                Text(String(localized: "collection.inspector.titleOverride.caption",
                            defaultValue: "Overrides the document title in the table of contents and the export heading. Leave blank to use the derived title."))
                    .font(.caption).foregroundStyle(.secondary)
            }
            .id(CollectionInspectorControl.title)
            dateLineField
            // L59: the opening as it prints, under the two fields that change it, so that a title is typed at the top of
            // the settings at every text size and shows at once beneath the field (HIG Typography: keep primary elements
            // toward the top of a view even when the font size is very large). The second form drew it above them.
            openingCard
        }
    }

    /// The author's date line (L43; decision 163), under the title: offered once the document has a title, and still
    /// shown where a date line was given and the title has since been cleared, with a line that says it does not print
    /// (J41). Empty stores `nil`.
    @ViewBuilder private var dateLineField: some View {
        let hasTitle = !(entry.titleOverride?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
        let hasDateLine = !(entry.dateLine?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
        if hasTitle || hasDateLine {
            VStack(alignment: .leading, spacing: 4) {
                TextField(
                    String(localized: "collection.inspector.dateLine", defaultValue: "Date line"),
                    text: Binding(
                        get: { entry.dateLine ?? "" },
                        set: {
                            entry.dateLine = $0.isEmpty ? nil : $0
                            OtherWriters.shared.typed(\CollectionEntry.dateLine, in: entry)
                        }),
                    prompt: Text(String(localized: "collection.inspector.dateLine.placeholder",
                                        defaultValue: "Date line, such as Moscow, 22 February 1946"))
                )
                // Named for VoiceOver: a form's text field shows no title, and iOS 27 gives it none.
                .accessibilityLabel(String(localized: "collection.inspector.dateLine", defaultValue: "Date line"))
                .accessibilityIdentifier("collection.inspector.dateLine.field")
                Text(hasTitle
                     ? String(localized: "collection.inspector.dateLine.caption",
                              defaultValue: "Prints under your title, above the words As published: and the volume’s own heading and dateline.")
                     : String(localized: "collection.inspector.dateLine.withoutTitle",
                              defaultValue: "Not printed: a date line that you set prints only under a title of yours. Give the document a title to print it."))
                    .font(.caption).foregroundStyle(.secondary)
            }
            .id(CollectionInspectorControl.dateLine)
        }
    }

    // MARK: - The opening, drawn (L59)

    /// The document's opening as it prints (L59; the design's §8.1, item 13, and its three openings, §3.3): its first
    /// lines drawn from its plan (``CollectionOpeningDrawing``), in the collection's *Opening* and citation style, and
    /// following *Title override* and *Date line* as they are typed. One element to VoiceOver, which reads each line by
    /// its part's name, the words *Show Parts* writes on the page.
    ///
    /// **At an accessibility text size it is closed under its name until opened** (L59, measured at AX3 and AX5 before
    /// it was built): there the opening runs to a screen or more, which would stand between the two fields and the
    /// eight choices below them, where it is a few short lines at the standard sizes.
    @ViewBuilder private var openingCard: some View {
        let lines = openingLines
        if !lines.isEmpty {
            if dynamicTypeSize.isAccessibilitySize {
                // No identifier on the group: SwiftUI hands a group's identifier down to the lines it opens on, over their
                // own (measured on the iPad Pro and the iPhone 17, L59's dev run), so the group is found by its name.
                DisclosureGroup(isExpanded: $isOpeningShown) {
                    openingLinesView(lines, captioned: false)
                } label: {
                    Text(CollectionOpeningDrawing.caption)
                }
            } else {
                openingLinesView(lines, captioned: true)
            }
        }
    }

    /// The opening's lines, under the caption where `captioned`, as one element to VoiceOver.
    private func openingLinesView(_ lines: [CollectionOpeningDrawing.Line], captioned: Bool) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            if captioned {
                Text(CollectionOpeningDrawing.caption)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                Text(CollectionOpeningDrawing.attributed(line))
                    .font(Self.openingFont(line))
                    .foregroundStyle(line.isHeading ? Color.primary : Color.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(CollectionOpeningDrawing.spoken(lines))
        .accessibilityIdentifier("collection.inspector.opening")
    }

    /// The type a line of the opening is drawn in: the heading's largest, the small lines' smallest, and the collection's own
    /// number (L193) small and heavier, as the three formats print it.
    private static func openingFont(_ line: CollectionOpeningDrawing.Line) -> Font {
        if line.isHeading { return .headline }
        switch line.role {
        case .number: return .footnote.weight(.semibold)
        case .citation, .dateline: return .footnote
        default: return .subheadline
        }
    }

    /// The document's number in the collection, as an export counts it (L193): where the collection numbers its documents, and
    /// for a document of its own, not one its saved search finds. Counted again only where one of the rows changes, since the
    /// opening is drawn again at each letter typed in the title (L192).
    private var ownNumber: Int? {
        guard let collection = entry.collection, collection.numbersDocuments, collection.savedSearchId == nil else {
            return nil
        }
        return keptNumber.value(of: [collection], for: entry.id) {
            CollectionOpeningDrawing.number(of: entry, among: collection.documentEntries ?? [])
        }
    }

    /// The opening's lines for this document as it stands: the collection's own number for it, its own title and date line, the
    /// citation in the collection's style, the volume's heading and dateline from the index, and the collection's *Opening* and
    /// this document's depth.
    private var openingLines: [CollectionOpeningDrawing.Line] {
        CollectionOpeningDrawing.lines(
            titleOverride: entry.titleOverride, dateLine: entry.dateLine, citation: resolvedCitation,
            indexedHeader: indexedHeader, indexedDateline: indexedDateline,
            volumeHeadingLeads: entry.collection?.opening == CollectionDocumentPlan.Opening.volumeHeading.rawValue,
            textPrints: effectiveBodyDepth == .full
                || (effectiveBodyDepth == .selectedPassages && passagesResolution?.printsHeadingOnly != true),
            number: ownNumber, wording: CollectionWording(json: entry.collection?.labelsJSON))
    }

    /// Whether this document prints the passages chosen from it (L46): its depth, its own or followed, is that one.
    private var isAtPassagesDepth: Bool { !isHeading && effectiveBodyDepth == .selectedPassages }

    /// The passages a collection file brought for this document, which its entry keeps (the owner's answer 8 for L46).
    private var importedPassages: [CollectionSelectedPassages.Passage] {
        CollectionSelectedPassages.importedPassages(inEntryText: entry.text) ?? []
    }

    /// Whether the file's passages print: the depth is the passages', and no highlight of the document is chosen, the
    /// selection empty or "none chosen" (#2217, L134).
    private var importedPassagesPrint: Bool {
        isAtPassagesDepth && !importedPassages.isEmpty
            && CollectionSelectedPassages.choosesNoHighlight(entry.selectedHighlightIds)
    }

    /// The depth this document prints at: its own, else what it follows, else the full text.
    private var effectiveBodyDepth: CollectionBodyDepth {
        let raw = entry.bodyDepthOverride ?? (CollectionOwnSettings.followed(.bodyDepth, by: entry).value as? String)
        return raw.flatMap(CollectionBodyDepth.init(rawValue:)) ?? .full
    }

    /// The derived default title shown as the override field's placeholder (``titlePlaceholder(citation:volumeTitle:volumeId:documentId:)``).
    private var derivedTitlePlaceholder: String {
        Self.titlePlaceholder(citation: resolvedCitation, volumeTitle: volumeTitle,
                              volumeId: entry.volumeId, documentId: entry.documentId)
    }

    /// The derived default title shown as the *Title override* field's placeholder: what
    /// `CollectionExportDocument.exportHeading` prints when the field is blank. That is the resolved citation, in the
    /// collection's style, when there is one, else `"{volume} — {documentId}"`, the volume named by its title where the
    /// manifest has one (the resolver's `"{volumeId}/{documentId}"`-style fallback). It mirrors `exportHeading`'s
    /// precedence (`citation.isEmpty ? title : citation`), which never consults the source-note header, so an author sees
    /// what leaving the field blank will produce.
    ///
    /// **The citation comes without the exporters' italic marks** (#2084, L109): `exportCitation` hands back a citation
    /// as the exporters read it, `_Foreign Relations of the United States, …_` (``CitationItalics``), and a placeholder
    /// draws its text as written, so the field showed the underscores; and under iOS 27, which gives a form's text field
    /// no name of its own, VoiceOver was handed the field by that placeholder, underscores and all (L43's run on the
    /// iPhone 17). ``CitationPlainText`` clears them, as it does for Copy Citation. The export still prints the series'
    /// name in italics; only the field's text is plain.
    ///
    /// - Parameters:
    ///   - citation: The document's citation as `exportCitation` resolves it, or empty where the manifest lacks the volume.
    ///   - volumeTitle: The volume's title from the manifest, or empty.
    ///   - volumeId: The volume's id, named where it has no title.
    ///   - documentId: The document's id.
    /// - Returns: The placeholder's text.
    static func titlePlaceholder(citation: String, volumeTitle: String, volumeId: String, documentId: String) -> String {
        if !citation.isEmpty { return CitationPlainText.plain(citation) }
        let volume = volumeTitle.isEmpty ? volumeId : volumeTitle
        return "\(volume) — \(documentId)"
    }

    /// Identity for the heading (section-defaults) variant.
    private var headingIdentitySection: some View {
        Section {
            LabeledContent(String(localized: "collection.inspector.section.heading",
                                  defaultValue: "Section"),
                           value: (entry.text?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false)
                               ? (entry.text ?? "")
                               // One owner for the name, and the test the preview and exports apply (#1465).
                               : CollectionEditorNaming.untitledSection)
        }
    }

    @ViewBuilder private var annotationsSection: some View {
        Section(String(localized: "collection.inspector.yourData", defaultValue: "Your Annotations")) {
            // Per-note include toggles (D5): identical in shape to the per-highlight
            // rows below — a checkbox (macOS) / switch (iOS) + note preview. An empty
            // `selectedNoteIds` means **all**, so every row reads checked until the
            // user deselects one; unchecking the last note turns notes off for the
            // entry (empty can't mean "none"). Co-located with the whether-gate (the
            // Research-notes Default/On/Off picker in Export Overrides) so which +
            // whether are visible together.
            if noteChoices.isEmpty {
                Label(String(localized: "collection.inspector.noNotes", defaultValue: "No research notes"),
                      systemImage: "note.text")
                    .foregroundStyle(.secondary).font(.callout)
            } else {
                ForEach(noteChoices) { choice in
                    HStack(alignment: .top, spacing: 8) {
                        Toggle(isOn: Binding(
                            get: { noteIncluded(choice.id) },
                            set: { setNoteIncluded(choice.id, $0) }
                        )) {
                            EmptyView()
                        }
                        .labelsHidden()
                        #if os(macOS)
                        .toggleStyle(.checkbox)
                        #else
                        .toggleStyle(.switch)
                        .controlSize(.mini)
                        #endif
                        // #2006: named by the note's opening words, so five notes are five switches VoiceOver can
                        // tell apart. Until L44 every one was "Include this research note when notes apply".
                        .accessibilityLabel(String(format: String(localized: "collection.inspector.note.include %@",
                                                                  defaultValue: "Include the note “%@”"),
                                                   Self.openingWords(choice.preview)))
                        Image(systemName: "note.text")
                            .foregroundStyle(.secondary)
                            .padding(.top, 2)
                        Text(choice.preview)
                            .font(.callout)
                            .lineLimit(3)
                    }
                }
                Text(String(localized: "collection.inspector.note.selectionCaption",
                            defaultValue: "Selected notes are included when research notes apply to this document. Unselecting every note turns notes off for it."))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            if let onNewNote {
                Button {
                    onNewNote()
                } label: {
                    Label(String(localized: "collection.inspector.note.new",
                                 defaultValue: "New Note\u{2026}"),
                          systemImage: "plus")
                }
                .font(.callout)
            }

            Label {
                Text(CountCopy.phrase(highlightCount,
                                      one: String(localized: "collection.inspector.highlight.one",
                                                  defaultValue: "1 highlight"),
                                      many: String(localized: "collection.inspector.highlight.many",
                                                   defaultValue: "%@ highlights")))
                    .font(.callout)
                    .foregroundStyle(highlightCount == 0 ? .secondary : .primary)
            } icon: { Image(systemName: "highlighter") }

            // Per-highlight rows (Authoring Phase 5): an include checkbox (A8 —
            // `selectedHighlightIds`, empty = all), passage preview + colour chip,
            // each insertable as a frozen excerpt entry when the editor supplied the
            // append action and the highlight has stored text.
            ForEach(highlightChoices) { choice in
                HStack(alignment: .top, spacing: 8) {
                    Toggle(isOn: Binding(
                        get: { highlightIncluded(choice.id) },
                        set: { setHighlightIncluded(choice.id, $0) }
                    )) {
                        EmptyView()
                    }
                    .labelsHidden()
                    #if os(macOS)
                    .toggleStyle(.checkbox)
                    #else
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                    #endif
                    // #2006: named by the passage's opening words, as each note's switch is, or by its colour where
                    // it stored no words (a highlight made before Session 131).
                    .accessibilityLabel(choice.capture.map {
                        String(format: String(localized: "collection.inspector.highlight.include %@",
                                              defaultValue: "Include the passage “%@”"), Self.openingWords($0.text))
                    } ?? String(format: String(localized: "collection.inspector.highlight.includeColour %@",
                                               defaultValue: "Include the %@ highlight"), highlightNames.shown(choice.color)))
                    Circle()
                        .fill(choice.color.swiftUIColor)
                        .frame(width: 10, height: 10)
                        .padding(.top, 5)
                        .accessibilityLabel(highlightNames.spoken(choice.color))
                    if let capture = choice.capture {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(capture.text)
                                .font(.caption)
                                .lineLimit(3)
                            if leavesOut(choice) { leftOutMark }
                        }
                        Spacer(minLength: 8)
                        if onInsertExcerpt != nil {
                            if insertedHighlightIds.contains(choice.id) {
                                Label(String(localized: "collection.inspector.excerpt.inserted",
                                             defaultValue: "Inserted"),
                                      systemImage: "checkmark.circle.fill")
                                    .font(.caption)
                                    .foregroundStyle(.green)
                                    .labelStyle(.titleAndIcon)
                            } else {
                                Button(String(localized: "collection.inspector.excerpt.insert",
                                              defaultValue: "Insert as Excerpt")) {
                                    onInsertExcerpt?(capture)
                                    insertedHighlightIds.insert(choice.id)
                                }
                                .font(.caption)
                                .buttonStyle(.borderless)
                            }
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(String(localized: "collection.inspector.excerpt.noText",
                                        defaultValue: "No stored passage text — open the document and re-create this highlight to excerpt it."))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            if leavesOut(choice) { leftOutMark }
                        }
                    }
                }
            }

            if isAtPassagesDepth {
                // L46: the passages are the checked highlights, and *Highlights in body* is their colours alone (the owner's
                // answer 6); with none checked the document prints its heading only (answer 3), or, where the entry keeps a
                // collection file's passages, those (#2217, L134).
                if !highlightChoices.isEmpty {
                    Text(importedPassages.isEmpty
                         ? String(localized: "collection.inspector.highlight.passagesCaption",
                                  defaultValue: "At Selected passages, the selected passages are this document’s text, and the rest of it is left out. Unselecting every one prints the document’s heading only. Highlights in body says whether the passages print in their colors.")
                         : String(localized: "collection.inspector.highlight.passagesCaption.fileKept",
                                  defaultValue: "At Selected passages, the selected passages are this document’s text, and the rest of it is left out. Unselecting every one prints the passages from the collection file instead. Highlights in body says whether the passages print in their colors."))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                if !importedPassages.isEmpty { importedPassagesRows }
                if let sentence = CollectionSelectedPassages.sentence(passagesResolution) {
                    Text(sentence)
                        .font(.caption)
                        .foregroundStyle((passagesResolution?.notFound ?? 0) > 0 ? FRUSTheme.warningText : Color.secondary)
                        .accessibilityIdentifier("collection.inspector.passages.sentence")
                }
            } else if !highlightChoices.isEmpty {
                Text(String(localized: "collection.inspector.highlight.selectionCaption",
                            defaultValue: "Selected passages are included when highlights apply to this document. Unselecting every passage turns highlights off for it."))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            if !tags.isEmpty {
                Label { Text(tags.joined(separator: ", ")).font(.callout) }
                    icon: { Image(systemName: "tag") }
            }

            if let summaryPreview, !summaryPreview.characters.isEmpty {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        // Prompt-aware label (Phase 5): name the producing prompt when known.
                        Text(summaryPromptName.map { name in
                            String(localized: "collection.inspector.summaryFromPrompt",
                                   defaultValue: "AI summary — \(name)")
                        } ?? String(localized: "collection.inspector.summary",
                                    defaultValue: "AI summary"))
                            .font(.caption).foregroundStyle(.secondary)
                        Text(summaryPreview).font(.callout).lineLimit(3)
                    }
                } icon: { Image(systemName: "sparkles") }
            }
        }
    }

    /// The passages a collection file brought (L46; the owner's answer 8), each by its opening words: they print until a
    /// highlight of the document is checked, and are kept after.
    @ViewBuilder private var importedPassagesRows: some View {
        Label {
            Text(String(localized: "collection.inspector.passages.fromFile",
                        defaultValue: "From the collection file"))
                .font(.callout)
        } icon: { Image(systemName: "doc.text") }
        ForEach(Array(importedPassages.enumerated()), id: \.offset) { _, passage in
            HStack(alignment: .top, spacing: 8) {
                Circle()
                    .fill(passage.color.swiftUIColor)
                    .frame(width: 10, height: 10)
                    .padding(.top, 5)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(passage.text)
                        .font(.caption)
                        .lineLimit(3)
                    // #2090 (L113): only while the file's passages print; kept ones are offered by no export.
                    if importedPassagesPrint, passagesResolution?.leavesOut(passage) == true { leftOutMark }
                }
            }
        }
        Text(importedPassagesPrint
             ? String(localized: "collection.inspector.passages.fromFile.prints",
                      defaultValue: "These passages came with the collection file, and print until you select passages of your own above.")
             : String(localized: "collection.inspector.passages.fromFile.kept",
                      defaultValue: "These passages came with the collection file. They are kept, and print again if no passage of yours is selected."))
            .font(.caption2)
            .foregroundStyle(.secondary)
    }

    /// Whether the export leaves out the passage `choice` gives (#2090, L113): the depth is the passages', the highlight is
    /// one the document offers (its switch is on), and the resolution names its passage among those left out. A highlight
    /// that is not offered is neither printed nor left out, so it carries no mark, whatever its words.
    private func leavesOut(_ choice: HighlightChoice) -> Bool {
        isAtPassagesDepth && highlightIncluded(choice.id) && passagesResolution?.leavesOut(choice.passage) == true
    }

    /// The mark a passage carries in the list when the export leaves it out (#2090, L113), as the Review Changes sheet marks
    /// a highlight it cannot find: in orange, under the passage's words. How many are left out, and why, is the sentence
    /// under the list (`CollectionSelectedPassages.sentence(_:)`), so the mark says only which.
    private var leftOutMark: some View {
        Label(CollectionSelectedPassages.leftOutMark, systemImage: "exclamationmark.triangle.fill")
            .font(.caption2)
            .foregroundStyle(FRUSTheme.warningText)
            .accessibilityIdentifier("collection.inspector.passages.leftOut")
    }

    /// What the document prints at the passages depth is read again when what it depends on changes (L46).
    private var passagesSignature: [String] {
        [effectiveBodyDepth.rawValue, entry.selectedHighlightIds.map(\.uuidString).joined(separator: ","),
         entry.text ?? "", String(highlightChoices.count)]
    }

    // MARK: - What a choice follows (L44)

    /// A choice's first item (the design's §4.2): what it follows and what that is, *Follow the section: On* or *Follow
    /// the collection: Off*, read through the one rule the heading row's Body depth reads too
    /// (`CollectionOwnSettings.followedWords`). Until L44 it read *Default*, over a caption *Default → On* that did not
    /// say whether the section or the collection decided.
    private func followText(_ setting: CollectionSetting) -> String {
        CollectionOwnSettings.followedWords(setting, by: entry, promptName: promptName)
    }

    /// A prompt's name by its id, or *Prompt not found* where no prompt has it (L174).
    private func promptName(_ id: UUID) -> String {
        promptChoices.first(where: { $0.id == id })?.name
            ?? CollectionOwnSettings.promptNotFound
    }

    // MARK: - Export overrides (Authoring Phase 5)

    /// A three-way choice for one of a row's own switches: what it follows (*Follow the section: On*), *On* or *Off*.
    /// The first leaves the row's value unset (`nil`), so it follows a later change above it; *On* and *Off* are set on
    /// purpose and do not.
    private func overridePicker(_ setting: CollectionSetting, _ binding: Binding<Bool?>) -> some View {
        Picker(setting.displayName, selection: binding) {
            Text(followText(setting)).tag(Bool?.none)
            Text(CollectionSetting.onOff(true)).tag(Bool?.some(true))
            Text(CollectionSetting.onOff(false)).tag(Bool?.some(false))
        }
        .pickerStyle(.menu)
        .accessibilityIdentifier("collection.inspector.\(setting.rawValue).picker")
    }

    /// The shared override controls — the same six fields serve a document entry (its
    /// own overrides) and a heading entry (its section defaults); only the containing
    /// section's copy differs. Every control here is functional: highlights, notes,
    /// source note, and footnotes (PDF/DOCX gated since the 2026-07-03 owner decision)
    /// gate all three export formats and the preview.
    @ViewBuilder private var overrideControls: some View {
        overridePicker(.highlights, Binding(get: { entry.applyHighlightsOverride },
                                            set: { entry.applyHighlightsOverride = $0 }))
        overridePicker(.notes, Binding(get: { entry.includeNotesOverride },
                                       set: { entry.includeNotesOverride = $0 }))
            .id(CollectionInspectorControl.notes)
        overridePicker(.sourceNote, Binding(get: { entry.includeSourceNoteOverride },
                                            set: { entry.includeSourceNoteOverride = $0 }))
            .id(CollectionInspectorControl.sourceNote)
        overridePicker(.footnotes, Binding(get: { entry.includeFootnotesOverride },
                                           set: { entry.includeFootnotesOverride = $0 }))

        Picker(CollectionSetting.summaryPrompt.displayName,
               selection: Binding(get: { entry.summaryPromptIdOverride },
                                  set: { entry.summaryPromptIdOverride = $0 })) {
            Text(followText(.summaryPrompt)).tag(UUID?.none)
            ForEach(promptChoices) { choice in
                Text(choice.name).tag(UUID?.some(choice.id))
            }
            // The prompt chosen here is gone (L174). Without a row for it the menu's label was blank.
            if let chosen = entry.summaryPromptIdOverride, !promptChoices.contains(where: { $0.id == chosen }) {
                Text(CollectionOwnSettings.promptNotFound).tag(UUID?.some(chosen))
            }
        }
        .pickerStyle(.menu)
        .accessibilityIdentifier("collection.inspector.summaryPrompt.picker")
        .id(CollectionInspectorControl.summaryPrompt)

        overridePicker(.seeAlso, Binding(get: { entry.includeRelatedDocuments },
                                         set: { entry.includeRelatedDocuments = $0 }))
            .id(CollectionInspectorControl.seeAlso)
        Text(String(localized: "collection.inspector.override.related.caption.v2",
                    defaultValue: "Adds a \u{201C}See also\u{201D} line listing cross-referenced documents that are also in this collection."))
            .font(.caption2)
            .foregroundStyle(.secondary)
    }

    /// This entry's body-depth override (`nil` = follow the section/collection default);
    /// the parent gate the other overrides refine — highlights only apply at `.full`
    /// (moved here from the reporting row in Collections Manager M2, D3).
    private var bodyDepthOverride: Binding<String?> {
        Binding(get: { entry.bodyDepthOverride }, set: { entry.bodyDepthOverride = $0 })
    }

    /// Depths offered here: those available on this device, plus the entry's current
    /// override even when it isn't otherwise offered (a synced `.summaryOnly` on an
    /// AI-less device). Moved verbatim from the reporting row (Collections Manager M2).
    private var entryDepthOptions: [CollectionBodyDepth] {
        let available = CollectionBodyDepth.available
        if let raw = entry.bodyDepthOverride, let d = CollectionBodyDepth(rawValue: raw),
           !available.contains(d) {
            return available + [d]
        }
        return available
    }

    /// The body-depth Picker — the parent gate the rest of the overrides refine, so it
    /// leads both the document Export Overrides and the heading Section Defaults sections.
    private var bodyDepthPicker: some View {
        Picker(CollectionSetting.bodyDepth.displayName, selection: bodyDepthOverride) {
            Text(followText(.bodyDepth)).tag(String?.none)
            ForEach(entryDepthOptions) { Text($0.displayName).tag(String?.some($0.rawValue)) }
        }
        .pickerStyle(.menu)
        .accessibilityIdentifier("collection.inspector.bodyDepth.picker")
    }

    /// The document entry's Export Overrides section.
    @ViewBuilder private var overridesSection: some View {
        Section(String(localized: "collection.inspector.overrides",
                       defaultValue: "Export Overrides")) {
            bodyDepthPicker
                .id(CollectionInspectorControl.bodyDepth)
            overrideControls
            Text(String(localized: "collection.inspector.overrides.caption.v2",
                        defaultValue: "“Follow” uses the setting of the section this document is in, or the collection’s if no section sets one. Any other choice applies to this document only, and later changes to the section or collection won’t change it."))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    /// The heading entry's Section Defaults: the section's seven (the design's §5.2; decision 164), applied to every
    /// document the section owns unless a document sets its own, and nothing of the collection's. Its title and its body
    /// depth stay on its row.
    @ViewBuilder private var sectionDefaultsSection: some View {
        Section(String(localized: "collection.inspector.sectionDefaults",
                       defaultValue: "Section Defaults")) {
            overrideControls
            // L43: a section's headnote default (decision 164; J24), its own field and not the heading's
            // `includeHeadnote`, which headings of 2026-07-01 to 07-11 hold as an unseen `false`.
            Picker(CollectionSetting.headnotes.displayName,
                   selection: Binding(get: { entry.headnoteDefault }, set: { entry.headnoteDefault = $0 })) {
                Text(followText(.headnotes)).tag(Bool?.none)
                Text(CollectionSetting.onOff(true)).tag(Bool?.some(true))
                Text(CollectionSetting.onOff(false)).tag(Bool?.some(false))
            }
            .pickerStyle(.menu)
            .accessibilityIdentifier("collection.inspector.sectionHeadnote.picker")
            Text(String(localized: "collection.inspector.sectionDefaults.caption.v2",
                        defaultValue: "Documents in this section adopt these settings as their defaults. You can override them for each document."))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    /// The opening words a note's or a passage's switch is named by (#2006): its first eight words, with an ellipsis
    /// where it goes on.
    nonisolated static func openingWords(_ text: String) -> String {
        let words = text.split(whereSeparator: { $0.isWhitespace || $0.isNewline })
        let opening = words.prefix(8).joined(separator: " ")
        return words.count > 8 ? opening + "…" : opening
    }

    // MARK: - Per-highlight selection (A8)

    /// Whether a highlight is included when highlights apply: an empty
    /// `selectedHighlightIds` means **all** (the pre-override behavior). At the selected passages depth (L46) an entry that
    /// keeps a collection file's passages prints those while it chooses none (the owner's answer 8), so no highlight of its
    /// reads checked then; and ``CollectionSelectedPassages/noneChosen`` is no highlight's.
    private func highlightIncluded(_ id: UUID) -> Bool {
        if entry.selectedHighlightIds.isEmpty { return !importedPassagesPrint }
        return entry.selectedHighlightIds.contains(id)
    }

    /// Writes one highlight's inclusion, keeping the canonical A8 forms: a selection of
    /// every highlight collapses back to the empty set (so future highlights keep
    /// flowing in automatically), and unselecting the last passage turns the entry's
    /// highlight override off — the empty set cannot mean "none", so "none" is
    /// expressed as `applyHighlightsOverride = false` (the row caption says so).
    ///
    /// **At the selected passages depth** (L46) the switch says only whether the passages print in their colours (the
    /// owner's answer 6), so "none" is ``CollectionSelectedPassages/noneChosen``, and the document prints its heading only
    /// (answer 3), except where the entry keeps a file's passages, which print again then (#2217, L134). A selection of
    /// every highlight stays explicit where the entry keeps a file's passages, since the empty set prints those (answer 8).
    /// The rule is the kit's, `CollectionSelectedPassages.selection(afterSetting:included:in:highlightIds:keepsFilePassages:)`.
    private func setHighlightIncluded(_ id: UUID, _ include: Bool) {
        let allIds = highlightChoices.map(\.id)
        if isAtPassagesDepth {
            entry.selectedHighlightIds = CollectionSelectedPassages.selection(
                afterSetting: id, included: include, in: entry.selectedHighlightIds, highlightIds: allIds,
                keepsFilePassages: !importedPassages.isEmpty)
            return
        }
        let current = entry.selectedHighlightIds.isEmpty ? allIds : entry.selectedHighlightIds
        var selected = current.filter { $0 != CollectionSelectedPassages.noneChosen }
        if include {
            if !selected.contains(id) { selected.append(id) }
        } else {
            selected.removeAll { $0 == id }
        }
        if Set(selected).isSuperset(of: allIds) {
            entry.selectedHighlightIds = []
        } else if selected.isEmpty {
            entry.selectedHighlightIds = []
            entry.applyHighlightsOverride = false
        } else {
            entry.selectedHighlightIds = selected
        }
    }

    // MARK: - Per-note selection (D5)

    /// Whether a research note is included when notes apply: an empty `selectedNoteIds`
    /// means **all** (mirroring `highlightIncluded` / `selectedHighlightIds`). While the
    /// entry is still on the legacy single-note path (`selectedNoteIds` empty and
    /// `researchNoteId` set), that link scopes the "all" set to the one linked note so
    /// the row reflects what actually exports — matching the resolver's precedence.
    private func noteIncluded(_ id: UUID) -> Bool {
        if !entry.selectedNoteIds.isEmpty { return entry.selectedNoteIds.contains(id) }
        if let legacy = entry.researchNoteId { return legacy == id }
        return true
    }

    /// Writes one note's inclusion, keeping the canonical D5 forms exactly as
    /// `setHighlightIncluded`: selecting every note collapses back to the empty set (so
    /// future notes on the document keep flowing in automatically), and unselecting the
    /// last note turns the entry's notes override off — the empty set cannot mean "none",
    /// so "none" is expressed as `includeNotesOverride = false` (the row caption says so).
    /// Migrates the legacy single-note `researchNoteId` into the array on first edit.
    private func setNoteIncluded(_ id: UUID, _ include: Bool) {
        let allIds = noteChoices.map(\.id)
        // Seed from the effective set so the first edit preserves the current meaning:
        // an empty selection currently means "all" (or, un-migrated, the one legacy note).
        var selected: [UUID]
        if !entry.selectedNoteIds.isEmpty {
            selected = entry.selectedNoteIds
        } else if let legacy = entry.researchNoteId {
            selected = [legacy]
        } else {
            selected = allIds
        }
        // Clear the legacy link once we start writing the array (single source of truth).
        entry.researchNoteId = nil
        if include {
            if !selected.contains(id) { selected.append(id) }
        } else {
            selected.removeAll { $0 == id }
        }
        if Set(selected).isSuperset(of: allIds) {
            entry.selectedNoteIds = []
        } else if selected.isEmpty {
            entry.selectedNoteIds = []
            entry.includeNotesOverride = false
        } else {
            entry.selectedNoteIds = selected
        }
    }

    // MARK: - Excerpts in this collection (Authoring Phase 5)

    /// The excerpt entries this collection already carries from this document — shown so
    /// the inspector is the one place to see a document's whole contribution. Rows are
    /// read-only here; excerpts are moved and deleted in the collection list itself.
    private var documentExcerpts: [CollectionEntry] {
        (entry.collection?.documentEntries ?? [])
            .filter {
                $0.entryKind == .excerpt
                    && $0.volumeId == entry.volumeId
                    && $0.documentId == entry.documentId
            }
            .sorted { $0.sortOrder < $1.sortOrder }
    }

    /// The "Excerpts in This Collection" section; hidden when there are none.
    @ViewBuilder private var excerptsSection: some View {
        let excerpts = documentExcerpts
        if !excerpts.isEmpty {
            Section(String(localized: "collection.inspector.excerpts",
                           defaultValue: "Excerpts in This Collection")) {
                ForEach(excerpts, id: \.id) { excerpt in
                    Label {
                        Text(excerpt.text ?? "")
                            .font(.callout.italic())
                            .lineLimit(3)
                    } icon: {
                        Image(systemName: "text.quote")
                    }
                }
                Text(String(localized: "collection.inspector.excerpts.caption",
                            defaultValue: "Reorder or delete excerpts in the collection list. Insert new ones from the highlight rows above."))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }

    /// Headnote controls (Authoring Phase 5): opt a document entry into an italic
    /// abstract above its body in exports/preview, and — when stored summaries exist —
    /// choose which `GeneratedSummary` supplies it (labeled by producing prompt;
    /// "Automatic" = the resolver's fallback pick, preferring the collection's prompt).
    @ViewBuilder private var headnoteSection: some View {
        Section(String(localized: "collection.inspector.headnote", defaultValue: "Headnote")) {
            // A three-way choice (Composer redesign; L44's words): what it follows, the section's headnote default (L43)
            // else the collection's, or On or Off.
            overridePicker(.headnotes, Binding(get: { entry.includeHeadnote },
                                               set: { entry.includeHeadnote = $0 }))
                .id(CollectionInspectorControl.headnote)

            if entry.includeHeadnote ?? (CollectionOwnSettings.followed(.headnotes, by: entry).value as? Bool) ?? false {
                headnoteCard
            }
        }
    }

    /// Reserved `promptId` stamped on a dedicated headnote draft — it has no producing prompt, and
    /// `isHeadnoteDraft` already excludes it from every prompt-aware query. FRUSCoreKit's
    /// `GeneratedSummaryExport.headnoteDraftPromptId`, the one id Import from JSON reads a draft by
    /// in a file before format version 7 (#1915), so the drafts made here and the import's reading
    /// of them cannot drift apart.
    private static let headnoteDraftPromptId = GeneratedSummaryExport.headnoteDraftPromptId

    /// The `GeneratedSummary` backing this entry's headnote: the explicit pick (including a
    /// dedicated draft, fetched by id), else the assembly's fallback (the collection prompt's newest
    /// summary, else the newest non-empty non-draft), through the one rule both read
    /// (`SummaryRecency.headnoteFallback`), so the card shows and edits the summary the export prints.
    /// Until L34 both took the first the store returned, the oldest, where the rail shows the newest.
    private var currentHeadnoteSummary: GeneratedSummary? {
        let vid = entry.volumeId
        let did = entry.documentId
        if let sid = entry.headnoteSummaryId,
           let chosen = try? modelContext.fetch(
               FetchDescriptor<GeneratedSummary>(predicate: #Predicate { $0.id == sid })).first,
           !chosen.responseText.isEmpty {
            return chosen
        }
        let stored = ((try? modelContext.fetch(FetchDescriptor<GeneratedSummary>(
            predicate: #Predicate { $0.volumeId == vid && $0.documentId == did && !$0.isHeadnoteDraft }))) ?? [])
            .filter { !$0.responseText.isEmpty }
        // Mirror the resolver's preferred-prompt precedence (entry override → section default →
        // collection default) so the card seeds and edits the SAME summary the export will use.
        let promptId = entry.summaryPromptIdOverride ?? (CollectionOwnSettings.followed(.summaryPrompt, by: entry).value as? UUID)
        return SummaryRecency.headnoteFallback(stored, preferredPromptId: promptId,
                                               promptId: { $0.promptId }, recency: { $0.recency })
    }

    /// The editable "key takeaway" headnote card (Composer redesign): the resolved abstract that
    /// renders above the document in exports, presented as a first-class editable takeaway. A stored
    /// summary seeds it. **Edit** opens the editor on the text the card shows, and saves a dedicated
    /// draft that never touches the document's summaries, labelled an edit of Apple Intelligence's
    /// draft where the text it opened on was the model's; **Write Your Own** opens it blank over such a
    /// text, and saves the compiler's own (L83); **Generate** or **Regenerate** drafts afresh.
    @ViewBuilder private var headnoteCard: some View {
        let summary = currentHeadnoteSummary
        let writer = summary.map { headnoteWriterChip(for: $0) }
        VStack(alignment: .leading, spacing: 8) {
            // L69: the chip names a person, and a name can be long (an author line is a free byline), so where the title
            // and the chip do not fit on one line the chip goes under the title.
            ViewThatFits(in: .horizontal) {
                HStack {
                    headnoteCardTitle
                    Spacer()
                    if let writer { headnoteProvenanceChip(writer) }
                }
                VStack(alignment: .leading, spacing: 4) {
                    headnoteCardTitle
                    if let writer { headnoteProvenanceChip(writer) }
                }
            }

            if isEditingHeadnote {
                TextEditor(text: $headnoteDraft)
                    .font(.callout)
                    .frame(minHeight: 72)
                    .scrollContentBackground(.hidden)
                    .overlay(RoundedRectangle(cornerRadius: 6)
                        .strokeBorder(FRUSTheme.headnotePurpleBorder))
                    .focused($isHeadnoteEditorFocused)
                    // L94 (D4): the caret in the editor as it opens, by Edit or Write Your Own, so what is typed goes
                    // into it; until L94 it went nowhere until a click. A tick's wait lets the editor exist first, the
                    // repository's pattern for a field focused as it appears (`SearchSheet`'s query field).
                    .task {
                        await Task.yield()
                        isHeadnoteEditorFocused = true
                    }
                    .accessibilityIdentifier("collection.inspector.headnote.editor")
                // L83: an edit of Apple Intelligence's text keeps its part in the caption, however much of the text is
                // replaced, so the editor says so, and where a headnote of the compiler's own is begun.
                if Self.headnoteSaveAuthorship(seedAuthorship: Self.headnoteSeedAuthorship(summary),
                                               startedBlank: headnoteStartedBlank) == .aiEdited {
                    Text(String(localized: "collection.inspector.headnote.editsDraft",
                                defaultValue: "Saved as an edit of Apple Intelligence’s draft. To write your own instead, cancel and choose Write Your Own."))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                HStack {
                    Button(String(localized: "common.cancel", defaultValue: "Cancel")) {
                        isEditingHeadnote = false
                    }
                    .buttonStyle(.borderless)
                    .accessibilityIdentifier("collection.inspector.headnote.cancel")
                    Spacer()
                    Button(String(localized: "collection.inspector.headnote.save", defaultValue: "Save")) {
                        commitHeadnote(seed: summary)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(headnoteDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityIdentifier("collection.inspector.headnote.saveDraft")
                }
                .font(.caption)
            } else {
                if let summary, !summary.responseText.isEmpty {
                    Text(summary.readerText).font(.callout).italic()
                } else {
                    Text(String(localized: "collection.inspector.headnote.empty",
                                defaultValue: "No headnote yet. Edit to write a key takeaway, or generate a document summary to seed one."))
                        .font(.caption).foregroundStyle(.secondary)
                }
                headnoteActionRow(summary: summary)
            }
        }
        .padding(12)
        .background(FRUSTheme.headnotePurpleFill, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10)
            .strokeBorder(FRUSTheme.headnotePurpleBorder, lineWidth: 1))
        // L94 (D5; the owner's answer 148, "Ask first"): Regenerate over a headnote the reader wrote, or an edit of a
        // draft, asks before Apple Intelligence's new draft takes its place.
        .alert(Self.replaceHeadnoteQuestion, isPresented: $isAskingToReplaceHeadnote) {
            Button(String(localized: "collection.inspector.headnote.replace", defaultValue: "Replace"),
                   role: .destructive) {
                Task { await regenerateHeadnote() }
            }
            Button(String(localized: "common.cancel", defaultValue: "Cancel"), role: .cancel) {}
        }
    }

    /// The question Regenerate asks before it replaces a headnote the reader wrote or edited (L94; D5, the owner's words
    /// in answer 148).
    static var replaceHeadnoteQuestion: String {
        String(localized: "collection.inspector.headnote.replace.question",
               defaultValue: "Replace your headnote with a new draft?")
    }

    /// Whether Regenerate asks first over the headnote the card shows (L94; D5 of the owner's Mac sitting of 2026-12-03,
    /// answer 148, "Ask first"): over one the reader wrote, or their edit of a draft, since the new draft takes its place
    /// and the swap deletes it (``swapHeadnoteDraft(text:authorship:format:for:in:)``). An untouched draft of Apple
    /// Intelligence's, a stored summary among them, or no headnote, regenerates at once, as it always has. Until L94
    /// Regenerate replaced a headnote the reader had written at once, with no question.
    ///
    /// - Parameter seedAuthorship: Who wrote the text the card shows (``headnoteSeedAuthorship(_:)``), `nil` for none.
    /// - Returns: `true` where Regenerate asks first.
    nonisolated static func regenerateAsksFirst(seedAuthorship: SummaryAuthorship?) -> Bool {
        switch seedAuthorship {
        case .userWritten?, .aiEdited?: true
        case .aiGenerated?, nil: false
        }
    }

    /// The headnote card's title, *Key takeaway · headnote*.
    private var headnoteCardTitle: some View {
        Text(String(localized: "collection.inspector.headnote.keyTakeaway",
                    defaultValue: "Key takeaway \u{00B7} headnote"))
            .font(.caption2).fontWeight(.semibold)
            .textCase(.uppercase)
            .tracking(0.4)
            .foregroundStyle(FRUSTheme.headnotePurple)
    }

    /// Who wrote `summary`, as its export names the writer (L69): by the name it carries, else the collection's author
    /// line as it reads now, in the collection's word for a headnote.
    private func headnoteWriterChip(for summary: GeneratedSummary) -> HeadnoteWriterChip {
        HeadnoteWriterChip(authorship: summary.authorship ?? .aiGenerated, storedName: summary.writerName,
                           authorLine: entry.collection?.authorLine,
                           headnoteWord: CollectionWording(json: entry.collection?.labelsJSON).text(for: .headnote))
    }

    /// The chip in the headnote card's header: whose headnote it is, as the export names the writer under it (L69;
    /// ``HeadnoteWriterChip``). Its style is pinned to its title and its icon, so that nothing around it can turn its
    /// words off (`ProvenanceChip`'s note), and VoiceOver reads it as an element of its own, the export's line.
    private func headnoteProvenanceChip(_ chip: HeadnoteWriterChip) -> some View {
        Label(chip.text, systemImage: chip.systemImage)
            .labelStyle(.titleAndIcon)
            .font(.caption2)
            .foregroundStyle(chip.isAIAssisted ? FRUSTheme.headnotePurple : Color.secondary)
            .accessibilityLabel(chip.accessibilityLabel)
            .accessibilityIdentifier("collection.inspector.headnote.writer")
    }

    /// The display-mode action row under the headnote text: **Edit**; **Write Your Own** where the card
    /// shows Apple Intelligence's draft or an edit of it, whose Edit keeps the model's part in the
    /// caption (L83); and — when the on-device summarizer is available — a **Generate/Regenerate**
    /// button, with an inline error or a "download the volume" hint when the document's text isn't
    /// available locally. (Composer redesign 2c-2c Regenerate.) Where they do not fit on one line, as at
    /// a large text size, they stand one under another.
    ///
    /// While a draft is being written its line and *Stop* stand in their place (L193; the owner's answer 981), as in the
    /// reader's rail: "Summarizing part 2 of 3…". Until then all three waited beside a spinner, for as long as it took.
    @ViewBuilder private func headnoteActionRow(summary: GeneratedSummary?) -> some View {
        if let run = SummaryRuns.shared.headnoteRun(of: entry.id) {
            SummaryRunRow(run: run)
        } else {
            HeadnoteButtons(
                hasHeadnote: summary != nil,
                // L83: offered where Edit's save keeps Apple Intelligence's part, so a headnote of the compiler's own can be begun
                // over the model's text; over a person's headnote, or none, Edit's save is already theirs.
                offersBlankStart: Self.headnoteSaveAuthorship(seedAuthorship: Self.headnoteSeedAuthorship(summary),
                                                              startedBlank: false) == .aiEdited,
                offersDraft: aiSummarizationAvailable,
                canDraft: documentTextAvailableLocally,
                edit: { openHeadnoteEditor(on: summary, blank: false) },
                writeYourOwn: { openHeadnoteEditor(on: summary, blank: true) },
                draft: {
                    // L94 (D5): over a headnote the reader wrote or edited, ask first; an untouched draft regenerates at once.
                    if Self.regenerateAsksFirst(seedAuthorship: Self.headnoteSeedAuthorship(summary)) {
                        isAskingToReplaceHeadnote = true
                    } else {
                        Task { await regenerateHeadnote() }
                    }
                })
        }

        if let regenError {
            Label(regenError, systemImage: "exclamationmark.triangle")
                .font(.caption2)
                .foregroundStyle(.red)
        } else if aiSummarizationAvailable && !documentTextAvailableLocally {
            Text(String(localized: "collection.inspector.headnote.regen.needsVolume",
                        defaultValue: "Download this document’s volume to generate a summary."))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    /// Opens the headnote card's editor: on the text the card shows (**Edit**), or blank (**Write Your Own**, L83), which
    /// ``commitHeadnote(seed:)`` reads to say whose headnote the save is.
    private func openHeadnoteEditor(on summary: GeneratedSummary?, blank: Bool) {
        headnoteDraft = blank ? "" : Self.headnoteSeedText(summary)
        headnoteStartedBlank = blank
        isEditingHeadnote = true
    }

    /// Whether the on-device summarizer can run at all — the service is wired **and** Apple
    /// Intelligence reports itself available on this device.
    private var aiSummarizationAvailable: Bool {
        appState.summarizationService != nil && AppleIntelligenceProvider.shared.isAvailable
    }

    /// Whether this document's text is available locally (its volume is indexed, or at least
    /// downloaded) — the cheap synchronous gate for enabling Regenerate. Regenerate never
    /// downloads; it only summarizes text already on device.
    private var documentTextAvailableLocally: Bool {
        if let pipeline = appState.indexingPipeline,
           (try? pipeline.isVolumeIndexed(entry.volumeId)) == true {
            return true
        }
        return appState.downloadManager?.isVolumeDownloaded(entry.volumeId) == true
    }

    /// Commits the card's editor as a dedicated `GeneratedSummary` draft (Composer redesign), by the rule
    /// ``headnoteSave(draft:seedText:seedAuthorship:startedBlank:)``: what was written from a blank start
    /// is the compiler's own, and an edit is as much Apple Intelligence's as the text it opened on (L83).
    /// ``swapHeadnoteDraft(text:authorship:format:for:in:)`` marks it `isHeadnoteDraft` so it never
    /// appears among the document's summaries, and the export attribution honors its authorship.
    private func commitHeadnote(seed: GeneratedSummary?) {
        isEditingHeadnote = false
        guard let save = Self.headnoteSave(draft: headnoteDraft, seedText: Self.headnoteSeedText(seed),
                                           seedAuthorship: Self.headnoteSeedAuthorship(seed),
                                           startedBlank: headnoteStartedBlank) else { return }
        Self.swapHeadnoteDraft(text: save.text, authorship: save.authorship, for: entry, in: modelContext)
    }

    /// What a save of the headnote card's editor stores (L83): the text, trimmed, and whose it is.
    struct HeadnoteSave: Equatable, Sendable {
        /// The headnote's text, trimmed of the spaces and line breaks around it.
        let text: String
        /// Who wrote it, which every export's caption, the Note on the Text and the card's chip name.
        let authorship: SummaryAuthorship
    }

    /// What a save of the headnote card's editor stores, or `nil` where it stores nothing (L83): the text, trimmed, with
    /// its authorship by ``headnoteSaveAuthorship(seedAuthorship:startedBlank:)``. Nothing is stored for an editor
    /// emptied, or holding the text the card shows, compared trimmed to trimmed, so that a whitespace-only change does
    /// not mint a new draft, which would also change its attribution.
    ///
    /// - Parameters:
    ///   - draft: What the editor holds.
    ///   - seedText: The text the card shows, as Edit opens on it (``headnoteSeedText(_:)``); empty where it shows none.
    ///   - seedAuthorship: Who wrote that text (``headnoteSeedAuthorship(_:)``); `nil` where the card shows none.
    ///   - startedBlank: Whether the editor opened blank, by **Write Your Own**, rather than on that text, by **Edit**.
    nonisolated static func headnoteSave(draft: String, seedText: String, seedAuthorship: SummaryAuthorship?,
                                         startedBlank: Bool) -> HeadnoteSave? {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, text != seedText.trimmingCharacters(in: .whitespacesAndNewlines) else { return nil }
        return HeadnoteSave(text: text,
                            authorship: headnoteSaveAuthorship(seedAuthorship: seedAuthorship, startedBlank: startedBlank))
    }

    /// Whose headnote a save of the card's editor is (L83; #2130). What is written from a blank start, by **Write Your
    /// Own**, is the compiler's own, `.userWritten`, whatever the card showed. What **Edit** saves keeps the part of
    /// whoever wrote the text it opened on: an edit of Apple Intelligence's draft, or of an edit of it, is `.aiEdited`,
    /// however much of that text is replaced, so the export never names a person alone for text the model drafted; an
    /// edit of a person's headnote, or of none, is `.userWritten`.
    ///
    /// Until L83 every save over the model's text was `.aiEdited` and nothing on the card started a headnote blank, so a
    /// headnote written from scratch on a document with a summary was captioned *Headnote by* its writer, *from a draft
    /// by Apple Intelligence*.
    ///
    /// - Parameters:
    ///   - seedAuthorship: Who wrote the text the card shows, `nil` where it shows none.
    ///   - startedBlank: Whether the editor opened blank.
    nonisolated static func headnoteSaveAuthorship(seedAuthorship: SummaryAuthorship?,
                                                   startedBlank: Bool) -> SummaryAuthorship {
        guard !startedBlank else { return .userWritten }
        switch seedAuthorship {
        case .aiGenerated?, .aiEdited?: return .aiEdited
        case .userWritten?, nil: return .userWritten
        }
    }

    /// Who wrote the text the headnote card shows, as a save over it reads it: a summary's stored authorship, which one
    /// stored before the Composer redesign leaves `nil` and is Apple Intelligence's; `nil` where the card shows no text.
    nonisolated static func headnoteSeedAuthorship(_ summary: GeneratedSummary?) -> SummaryAuthorship? {
        guard let summary, !summary.responseText.isEmpty else { return nil }
        return summary.authorship ?? .aiGenerated
    }

    /// The name a headnote the reader writes is stamped with (L43; decision 234): the collection's author line, trimmed,
    /// which serves as the compiler's name; `nil` when it is empty.
    nonisolated static func headnoteWriterName(authorLine: String?) -> String? {
        guard let name = authorLine?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty else { return nil }
        return name
    }

    /// The text Edit opens a headnote on: a structured summary's fields as *Label: text* paragraphs, so
    /// the reader edits prose and never the stored JSON, and any other summary's text without the model's marks; empty
    /// with no summary. What Edit saves is plain text (`.general`), shown and exported as written.
    nonisolated static func headnoteSeedText(_ summary: GeneratedSummary?) -> String {
        summary?.plainReaderText() ?? ""
    }

    /// Deletes any prior **dedicated** headnote draft (never a real document summary), mints a fresh
    /// `isHeadnoteDraft` `GeneratedSummary` with `text` + `authorship` + `format`, repoints
    /// `entry.headnoteSummaryId` to it (a new id flips the preview fingerprint, which hashes
    /// `headnoteSummaryId` not the text, so the preview refreshes), and saves. Shared by Edit and
    /// Write Your Own (`commitHeadnote`) and Regenerate (`regenerateHeadnote`); static since L83, so a
    /// test writes a headnote through the card's own write.
    ///
    /// - Parameters:
    ///   - text: The headnote's text.
    ///   - authorship: Who wrote it.
    ///   - format: The format its text is stored in: plain text for what the card's editor saves.
    ///   - entry: The collection entry whose headnote it is.
    ///   - context: The context the entry and its drafts live in.
    static func swapHeadnoteDraft(text: String, authorship: SummaryAuthorship, format: ResponseFormat = .general,
                                  for entry: CollectionEntry, in context: ModelContext) {
        if let sid = entry.headnoteSummaryId,
           let existing = try? context.fetch(FetchDescriptor<GeneratedSummary>(
               predicate: #Predicate { $0.id == sid })).first,
           existing.isHeadnoteDraft {
            context.delete(existing)
        }
        // L43 (decisions 194 and 234): a headnote the reader writes or edits carries their name, the collection's author
        // line as it reads now; one Apple Intelligence drafted carries none, and its export names the model.
        let draft = GeneratedSummary(documentId: entry.documentId, volumeId: entry.volumeId,
                                     promptId: Self.headnoteDraftPromptId, responseText: text,
                                     responseFormat: format,
                                     authorship: authorship, isHeadnoteDraft: true,
                                     writerName: authorship == .aiGenerated
                                        ? nil : Self.headnoteWriterName(authorLine: entry.collection?.authorLine))
        context.insert(draft)
        entry.headnoteSummaryId = draft.id
        try? context.save()
    }

    /// Regenerates the headnote with a fresh on-device AI summary (Composer redesign 2c-2c): runs
    /// the entry's effective prompt over the document's text, then swaps in a dedicated
    /// `.aiGenerated` headnote draft — the same collection-private draft mechanism as Edit, so it
    /// never pollutes the document's summary carousel. Failures surface inline via `regenError`.
    ///
    /// The draft is a run of `SummaryRuns` (L193), which says its part and can be stopped, and which goes on if these settings
    /// close: opened again, they find it. A draft for an entry that has been removed meanwhile is dropped.
    private func regenerateHeadnote() async {
        guard !isRegenerating else { return }
        let availability = AppleIntelligenceAvailability.current
        guard let service = appState.summarizationService, availability.isAvailable else {
            // L20 (#1920, HCD-5): why, where turning it on or waiting would do.
            regenError = availability.unavailableSentence(
                notEligible: String(localized: "collection.inspector.headnote.regen.unavailable",
                                    defaultValue: "On-device summarization isn’t available on this device."))
            return
        }
        guard let prompt = resolveHeadnotePrompt() else {
            regenError = String(localized: "collection.inspector.headnote.regen.noPrompt",
                                defaultValue: "No summarization prompt is available.")
            return
        }
        isRegenerating = true
        regenError = nil
        defer { isRegenerating = false }

        let bodyText: String
        do {
            guard let text = try await headnoteDocumentText() else {
                // The button is only enabled when the volume is present locally, so a nil here means
                // this particular document has no extractable body text (e.g. an editorial stub) —
                // not that the volume needs downloading.
                regenError = String(localized: "collection.inspector.headnote.regen.noText",
                                    defaultValue: "This document has no text available to summarize.")
                return
            }
            bodyText = text
        } catch {
            regenError = Self.headnoteTextNotRead(error)
            return
        }
        // Build the Sendable snapshot on the main actor before crossing the summarizer's actor boundary.
        let snapshot = SummarizationPromptSnapshot(from: prompt)
        let (entry, context) = (entry, modelContext)
        let run = SummaryRuns.shared.startHeadnote(
            of: entry.id, volumeId: entry.volumeId, documentId: entry.documentId, documentText: bodyText,
            prompt: snapshot, provider: AppleIntelligenceProvider.shared, service: service) { text in
                let clean = text.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !clean.isEmpty else { throw EmptyHeadnoteDraft() }
                guard !entry.isDeleted, entry.modelContext != nil else { return }
                // The prompt's format, so a structured answer (its JSON) shows and exports as its fields.
                Self.swapHeadnoteDraft(text: clean, authorship: .aiGenerated, format: snapshot.responseFormat,
                                       for: entry, in: context)
            }
        if case .failed(let sentence) = await run.ended() { regenError = sentence }
    }

    /// A draft that came back with no words in it, which the card says as it says any other failure.
    private struct EmptyHeadnoteDraft: ReadableError {
        /// What the card says.
        var errorDescription: String? {
            String(localized: "collection.inspector.headnote.regen.empty",
                   defaultValue: "The summarizer returned no text. Try again.")
        }
    }

    /// Resolves the `SummarizationPrompt` a headnote Regenerate should run: the entry's effective
    /// cascade prompt (entry override → section default → collection default), else the app-shipped
    /// default (the oldest `isStandard` prompt, i.e. "Standard Summary" — selected by creation
    /// order rather than its localized name).
    private func resolveHeadnotePrompt() -> SummarizationPrompt? {
        // R-5 P3b-6: the cascade that picks WHICH id is this surface's own; resolving that id is
        // now the shared rule, so every caller answers it the same way. This carried the same
        // nil-date trap the macOS block did — `SortDescriptor(\.createdAt)` over an optional puts
        // NULL first, so a dateless standard row won the fallback.
        SummarizationPrompt.resolve(
            preferredId: entry.summaryPromptIdOverride ?? (CollectionOwnSettings.followed(.summaryPrompt, by: entry).value as? UUID),
            in: modelContext).prompt
    }

    /// Obtains this document's plain body text for on-device summarization — the cheap indexed path
    /// first (a single `document_cache` lookup), then an on-disk TEI parse. Returns `nil` when the
    /// text isn't available locally (the volume is neither indexed nor downloaded); Regenerate then
    /// reports that rather than downloading. Throws where it couldn't be read (``headnoteText(indexed:printed:)``).
    private func headnoteDocumentText() async throws -> String? {
        try await Self.headnoteText {
            // 1. Indexed body text (one line, joined as printed) — the cheapest correct source.
            try await appState.indexingPipeline?.fetchDocumentBodyText(volumeId: entry.volumeId, documentId: entry.documentId)
        } printed: {
            // 2. Fallback: parse the on-disk TEI (paragraph-joined, matching the document view).
            guard let dm = appState.downloadManager else { return nil }
            let volumeURL = dm.volumeURL(for: entry.volumeId)
            guard FileManager.default.fileExists(atPath: volumeURL.path) else { return nil }
            return try await FRUSDocumentParser().parseDocument(documentId: entry.documentId, volumeURL: volumeURL)
                .map { $0.nodes.map(\.plainText).joined(separator: "\n\n") }
        }
    }

    /// A document's text for a headnote's draft: the index's, or its volume's file's where the index has none or can't be read.
    ///
    /// **A text that couldn't be read isn't a document with none** (row L210's rule). Until L193 the card said *This document
    /// has no text available to summarize* over an index that couldn't be read, where the volume's file wasn't here to answer
    /// for it, and over a file that couldn't be.
    ///
    /// - Parameters:
    ///   - indexed: The text the index holds, or `nil` where it holds none.
    ///   - printed: The text in the volume's file, or `nil` where the file isn't here or has no such document. It's asked only
    ///     where the index gave none.
    /// - Returns: The text, or `nil` for a document that has none.
    /// - Throws: What stopped the file's read; or the index's, where the file had no answer.
    static func headnoteText(indexed: () async throws -> String?, printed: () async throws -> String?) async throws -> String? {
        func words(_ text: String?) -> String? {
            text.flatMap { $0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : $0 }
        }
        var unread: (any Error)?
        do {
            if let text = words(try await indexed()) { return text }
        } catch {
            unread = error
        }
        guard let text = try await printed() else {
            if let unread { throw unread }
            return nil
        }
        if let unread { FailureWords.note(unread, "Reading a document to summarize") }
        return words(text)
    }

    /// What the card says of a text that couldn't be read: the parser's own sentence for a volume's file, and for the index
    /// the one that stands wherever a volume's documents can't be read from it.
    static func headnoteTextNotRead(_ error: any Error) -> String {
        FailureWords.sentence(for: error, "Reading a document to summarize") { _ in FailureWords.volumeDocumentsNotRead }
    }

    @ViewBuilder private var provenanceSection: some View {
        Section(String(localized: "collection.inspector.provenance", defaultValue: "Provenance")) {
            if let sourceNote, !sourceNote.isEmpty {
                Label { Text(sourceNote).font(.callout).textSelection(.enabled) }
                    icon: { Image(systemName: "archivebox") }
            } else if sourceNoteIsUnread {
                Label(FailureWords.sourceNotesNotRead, systemImage: "archivebox")
                    .foregroundStyle(.secondary).font(.callout)
            } else {
                Label(String(localized: "collection.inspector.noSource",
                             defaultValue: "No archival source note indexed"),
                      systemImage: "archivebox")
                    .foregroundStyle(.secondary).font(.callout)
            }
            if crossRefCount > 0 {
                Label {
                    Text(CountCopy.phrase(crossRefCount,
                                          one: String(localized: "collection.inspector.crossRef.one",
                                                      defaultValue: "1 cross-reference"),
                                          many: String(localized: "collection.inspector.crossRef.many",
                                                       defaultValue: "%@ cross-references")))
                        .font(.callout)
                } icon: { Image(systemName: "arrow.triangle.branch") }
            }
        }
    }

    /// The citation the export's document heading falls back to — what the title-override
    /// placeholder shows — built exactly as `CollectionContentResolver` builds it: the manifest's
    /// volume metadata and the document's printed number (`CitableDocumentNumber` over what the
    /// index stores, #1406), in the collection's style (L43), a Chicago or Turabian note naming the
    /// document by the heading and dateline the index stores, as every citation of it in an export does.
    ///
    /// - Parameters:
    ///   - pipeline: the index to read the printed number from; `nil`, or a document it
    ///     does not hold, leaves only the id to go on, as for an unindexed volume in the export.
    ///   - style: the collection's citation style; History at State, 1.0's, by default.
    static func exportCitation(
        documentId: String, volumeId: String, manifestEntry: VolumeManifestEntry,
        pipeline: IndexingPipeline?, style: CitationStyle = .historyAtState
    ) async -> String {
        let printed = await FailureWords.passingOver("Reading a cited document’s number") {
            try await pipeline?.documentNumber(volumeId: volumeId, documentId: documentId) }
        let heading = style == .historyAtState ? nil : await FailureWords.passingOver("Reading a cited document’s heading") {
            try await pipeline?.documentHeadingsByKey([(volumeId: volumeId, documentId: documentId)]) }?[
                "\(volumeId)/\(documentId)"]
        let docMeta = FRUSDocumentMetadata(
            documentId: documentId,
            documentNumber: CitableDocumentNumber.resolve(printed: printed, documentId: documentId),
            header: heading?.header ?? "", dateline: heading?.dateline)
        return CitationItalics.underscored(
            style.makeFormatter().format(document: docMeta, volume: FRUSVolumeMetadata(manifestEntry)))
    }

    /// Gathers the document's data from the app's existing stores. Fast SwiftData reads run
    /// inline; header / cross-refs / source note come from the actor-isolated stores.
    /// The heading variant needs only the prompt list for its section-defaults picker.
    private func load() async {
        // Prompt choices power the summary-prompt override picker in both variants.
        let allPrompts = (try? modelContext.fetch(FetchDescriptor<SummarizationPrompt>())) ?? []
        promptChoices = allPrompts.map { PromptChoice(id: $0.id, name: $0.name) }

        guard !isHeading else {
            isLoading = false
            return
        }

        let vid = entry.volumeId
        let did = entry.documentId

        let manifestEntry = appState.manifestStore.entry(forVolumeId: vid)
        volumeTitle = manifestEntry?.displayTitle ?? ""

        // Resolve the citation exactly as `CollectionContentResolver` does, in the collection's
        // style (L43), so the override placeholder shows the true export-heading fallback. Empty
        // when the volume is not in the manifest.
        if let manifestEntry {
            resolvedCitation = await Self.exportCitation(
                documentId: did, volumeId: vid, manifestEntry: manifestEntry,
                pipeline: appState.indexingPipeline,
                style: entry.collection?.citationStyle.flatMap(CitationStyle.init(rawValue:)) ?? .historyAtState)
        }
        // L59: the volume's heading and dateline the drawn opening prints, which it reads through the one reading (L34).
        if let stored = await FailureWords.passingOver("Reading a collection’s document’s heading", {
            try await appState.indexingPipeline?.documentHeadingsByKey([(volumeId: vid, documentId: did)]) })?["\(vid)/\(did)"] {
            indexedHeader = stored.header
            indexedDateline = stored.dateline
        }

        let (docTags, docNotes) = ZoteroJSONExporter.fetchTagsAndNotes(
            documentId: did, volumeId: vid, context: modelContext)
        tags = docTags
        noteTexts = docNotes

        // Per-note include rows (D5): the document's own research notes, ordered newest
        // first (matching the editors' `notes(for:)` ordering by `lastModified`), one copy of
        // each however many are stored under its id, so no two rows offer one note (#1791).
        let docNoteRecords = ResearchNote.oneCopyEach((try? modelContext.fetch(FetchDescriptor<ResearchNote>(
            predicate: #Predicate { $0.volumeId == vid && $0.documentId == did }))) ?? [])
            .sorted { ($0.lastModified ?? .distantPast) > ($1.lastModified ?? .distantPast) }
        noteChoices = docNoteRecords.map { note in
            let trimmed = note.bodyText.prefix(60).trimmingCharacters(in: .whitespacesAndNewlines)
            return NoteChoice(
                id: note.id,
                preview: trimmed.isEmpty
                    ? String(localized: "collection.entry.note.emptyPreview",
                             defaultValue: "Untitled Note")
                    : String(trimmed))
        }

        let highlights = (try? modelContext.fetch(FetchDescriptor<DocumentHighlight>(
            predicate: #Predicate { $0.volumeId == vid && $0.documentId == did }))) ?? []
        highlightCount = highlights.count
        highlightChoices = highlights
            .sorted { ($0.createdAt ?? .distantPast) < ($1.createdAt ?? .distantPast) }
            .map { HighlightChoice(id: $0.id,
                                   capture: CollectionExcerpts.capture(from: $0),
                                   color: $0.color,
                                   passage: CollectionSelectedPassages.Passage(DocumentHighlightExport($0))) }

        let summaries = ((try? modelContext.fetch(FetchDescriptor<GeneratedSummary>(
            predicate: #Predicate { $0.volumeId == vid && $0.documentId == did }))) ?? [])
            // Exclude dedicated headnote drafts (Composer redesign) — they belong to a collection
            // entry's headnote, not the document's summary set.
            .filter { !$0.responseText.isEmpty && !$0.isHeadnoteDraft }
        // Prompt-aware pick (Phase 5): prefer the summary produced by the collection's
        // configured prompt; else fall back to the first non-empty one (prior behavior).
        let prompts = (try? modelContext.fetch(FetchDescriptor<SummarizationPrompt>())) ?? []
        let promptNames = Dictionary(prompts.map { ($0.id, $0.name) },
                                     uniquingKeysWith: { first, _ in first })
        let collectionPromptId = entry.collection?.summaryPromptId
        let shown = collectionPromptId.flatMap { pid in summaries.first { $0.promptId == pid } }
            ?? summaries.first
        summaryPreview = shown?.readerText
        summaryPromptName = shown.flatMap { promptNames[$0.promptId] }

        if let store = appState.crossReferenceStore {
            header = await FailureWords.passingOver("Reading a collection’s document’s title") {
                try await store.documentHeaders(for: [(volumeId: vid, documentId: did)]) }?["\(vid)/\(did)"]
            crossRefCount = await FailureWords.passingOver("Counting a document’s references") {
                try await store.inboundEdges(forDocumentId: did, volumeId: vid).count
                    + store.outboundEdges(forDocumentId: did, volumeId: vid).count } ?? 0
        }

        // As the export asks for it (L173).
        do {
            let stored = try await appState.indexingPipeline?.fetchDocumentSourceNote(volumeId: vid, documentId: did)
            sourceNote = SourceNoteParser.sourceNote(stored, inVolume: vid)
            sourceNoteIsUnread = false
        } catch {
            FailureWords.note(error, "Reading the source note of a collection’s document")
            (sourceNote, sourceNoteIsUnread) = (nil, true)
        }

        isLoading = false
    }
}

// MARK: - The control that sets a part (L45)

/// A part of a document that a click in the Mac's preview pointed at (L45; the Collections design's §5.3), whose
/// control the document's inspector column brings into view: the entry, the part, and the click's number, so that
/// pointing at the same part again brings its control back into view.
struct CollectionInspectorReveal: Equatable, Sendable {
    /// The entry whose document holds the part.
    let entryId: UUID
    /// The part: the role of a line of the document's plan.
    let part: CollectionDocumentPlan.Role
    /// One more than the click before it.
    let serial: Int
}

/// The control in a document's inspector that sets a part of the document (L45): what a click on the part in the Mac's
/// preview brings into view, and what VoiceOver names when it does. Every part has one, so every part is reachable
/// from the column by keyboard alone, without the page (the design's §5.3).
///
/// - The volume's text, and its heading and dateline where they stand alone, are set by *Body depth*: the depth decides
///   whether the text prints or a summary or nothing does in its place.
/// - A summary is set by its *Summary prompt*, under *Body depth*.
/// - A title, a date line, a headnote, a source note, *See also* and a research note each by its own control.
/// - **The citation** is set by *Title override*: a title of the author's leads in its place, and the citation's
///   wording is the collection's style, behind the editor's ⚙. **The address** is the document's own, and its control
///   is the document it is the address of, at the column's head.
enum CollectionInspectorControl: String, Hashable, Sendable, CaseIterable {
    /// The document and its volume, at the column's head.
    case document
    /// *Title override*.
    case title
    /// *Date line*, under a title.
    case dateLine
    /// *Body depth*.
    case bodyDepth
    /// *Summary prompt*.
    case summaryPrompt
    /// *Archival source note*.
    case sourceNote
    /// *See also*.
    case seeAlso
    /// *Research notes*.
    case notes
    /// The headnote's *Headnotes* choice, over its card.
    case headnote

    /// The control that sets `part`.
    static func control(for part: CollectionDocumentPlan.Role) -> CollectionInspectorControl {
        switch part {
        case .title, .citation: return .title
        case .titleDateLine: return .dateLine
        // The number is the collection's to change, so a click on it never asks here (L193; `CollectionPreviewView.handOn(_:)`).
        case .address, .number: return .document
        case .headnote: return .headnote
        case .volumeHeading, .dateline, .text: return .bodyDepth
        case .summary: return .summaryPrompt
        case .sourceNote: return .sourceNote
        case .seeAlso: return .seeAlso
        case .researchNote: return .notes
        }
    }

    /// The control's name, as its own label reads.
    var name: String {
        switch self {
        case .document:
            return String(localized: "collection.inspector.document", defaultValue: "Document")
        case .title:
            return String(localized: "collection.inspector.titleOverride", defaultValue: "Title override")
        case .dateLine:
            return String(localized: "collection.inspector.dateLine", defaultValue: "Date line")
        case .bodyDepth: return CollectionSetting.bodyDepth.displayName
        case .summaryPrompt: return CollectionSetting.summaryPrompt.displayName
        case .sourceNote: return CollectionSetting.sourceNote.displayName
        case .seeAlso: return CollectionSetting.seeAlso.displayName
        case .notes: return CollectionSetting.notes.displayName
        case .headnote: return CollectionSetting.headnotes.displayName
        }
    }
}

// MARK: - The opening, drawn (L59)

/// A document's opening as its settings draw it (L59; the Collections design's §8.1, item 13, and §3.3's three
/// openings): the lines the document's plan (`CollectionDocumentPlan`, L34) prints first, in order (a title of the
/// author's and their date line, the citation, the volume's heading and dateline), each with whether it is the
/// document's heading, the line that leads. The plan decides what leads and what follows, and this reads it, so the
/// drawing and the three formats cannot disagree.
///
/// - **A title of the author's leads** wherever one is given, its date line under it and only there (J41), then the
///   citation as a small line, and *As published:* before the volume's heading (decision 154).
/// - **Otherwise the collection's *Opening* decides:** the citation leads, as 1.0 opens every document, with the
///   volume's heading under it; or the volume's heading leads, the citation a small line above it.
/// - **The collection's own number** stands over the rest where the collection numbers its documents (L193).
/// - **The volume's heading and dateline** are the index's, through the one reading (`DocumentHeadingReading`), and
///   stand where the plan puts them: at the head of the text where the text prints; as lines of their own where it does
///   not, under a title or where the heading leads; and nowhere where the citation leads a document whose text does not
///   print.
///
/// Version history:
///   1.0 — L59: initial implementation
///   1.1 — L193: the collection's own number
enum CollectionOpeningDrawing {

    /// One line of the opening.
    struct Line: Equatable, Sendable {
        /// What the line is, as the plan names it: the collection's own number, a title, the author's date line, the
        /// citation, the volume's heading or its dateline.
        let role: CollectionDocumentPlan.Role
        /// The line's words, a title's and a citation's italics marked `_…_`, as the exporters read them.
        let text: String
        /// *As published:*, before the volume's heading under a title of the author's; `nil` otherwise.
        let label: String?
        /// Whether the line is the document's heading: the one that leads.
        let isHeading: Bool
    }

    /// The words over the lines, and the start of what VoiceOver reads.
    static var caption: String {
        String(localized: "collection.inspector.opening.caption", defaultValue: "Opening, as it prints")
    }

    /// The opening's lines, in the order they print.
    ///
    /// - Parameters:
    ///   - titleOverride: The author's title, as the entry stores it.
    ///   - dateLine: The author's date line, as the entry stores it.
    ///   - citation: The document's citation in the collection's style, its italics marked `_…_`.
    ///   - indexedHeader: The volume's heading as the index stores it, or `nil` where it holds none.
    ///   - indexedDateline: The volume's dateline as the index stores it.
    ///   - volumeHeadingLeads: Whether the collection's *Opening* is the volume's heading.
    ///   - textPrints: Whether the document's text prints: its depth is the full text.
    ///   - number: The document's number in the collection (``number(of:among:)``), or `nil` where the collection doesn't
    ///     number its documents.
    ///   - wording: The collection's own words, for the one before the number.
    static func lines(titleOverride: String?, dateLine: String?, citation: String, indexedHeader: String?,
                      indexedDateline: String?, volumeHeadingLeads: Bool, textPrints: Bool, number: Int? = nil,
                      wording: CollectionWording = CollectionWording()) -> [Line] {
        let reading = indexedHeader.map { DocumentHeadingReading(indexedHeader: $0, indexedDateline: indexedDateline) }
        let heading = reading?.printedHeading ?? ""
        // The plan of a document of these values. Its text is a stand-in that prints where `textPrints` says, so the plan
        // places the volume's heading as it does for the document itself.
        let document = CollectionExportDocument(
            documentId: "", volumeId: "", sortOrder: 0, bodyDepth: textPrints ? .full : .index, title: "",
            titleOverride: titleOverride, dateLine: dateLine, bodyText: textPrints ? " " : "", citation: citation,
            header: indexedHeader ?? "", dateline: indexedDateline)
        let plan = CollectionDocumentPlan(
            document: document,
            options: CollectionExportOptions(volumeHeadingLeads: volumeHeadingLeads, wording: wording,
                                             numbersDocuments: number != nil),
            number: number)
        var lines: [Line] = []
        for line in plan.lines {
            switch line.role {
            case .number, .title, .titleDateLine, .citation, .volumeHeading, .dateline:
                guard !line.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { continue }
                lines.append(Line(role: line.role, text: line.text, label: line.label,
                                  isHeading: line.headingLevel == plan.documentLevel))
            case .text:
                // The text prints, and the volume's heading and dateline open it, with *As published:* inside the heading
                // under a title, as the plan's drawing of the text has it (`TextDrawing.headingLabel`).
                guard !heading.isEmpty else { continue }
                lines.append(Line(role: .volumeHeading, text: heading,
                                  label: plan.opening == .title ? CollectionDocumentPlan.asPublishedLabel : nil,
                                  isHeading: plan.opening == .volumeHeading))
                if let dateline = reading?.dateline, !dateline.isEmpty {
                    lines.append(Line(role: .dateline, text: dateline, label: nil, isHeading: false))
                }
            default:
                continue
            }
        }
        return lines
    }

    /// `entry`'s number among `rows`, as an export counts a collection's documents (`CollectionDocumentNumbering`): its place
    /// among the document rows, by position. `nil` for a row that isn't one of them.
    static func number(of entry: CollectionEntry, among rows: [CollectionEntry]) -> Int? {
        rows.inPositionOrder()
            .filter { $0.entryKind == .document && !$0.volumeId.isEmpty && !$0.documentId.isEmpty }
            .firstIndex { $0.id == entry.id }
            .map { $0 + 1 }
    }

    /// `line` as drawn: *As published:* in italics before the volume's heading, and a title's or a citation's `_…_` in
    /// italics, by the rule the web page draws them with (`CollectionItemHTMLRenderer`'s `markdownItalics`), so nothing
    /// is italic here that prints upright.
    static func attributed(_ line: Line) -> AttributedString {
        var drawn = AttributedString()
        if let label = line.label {
            var mark = AttributedString(label + " ")
            mark.inlinePresentationIntent = .emphasized
            drawn += mark
        }
        guard line.role == .title || line.role == .citation, let italics else {
            drawn += AttributedString(line.text)
            return drawn
        }
        let text = line.text as NSString
        var start = 0
        for match in italics.matches(in: line.text, range: NSRange(location: 0, length: text.length)) {
            drawn += AttributedString(text.substring(with: NSRange(location: start, length: match.range.location - start)))
            var emphasized = AttributedString(text.substring(with: match.range(at: 1)))
            emphasized.inlinePresentationIntent = .emphasized
            drawn += emphasized
            start = match.range.location + match.range.length
        }
        drawn += AttributedString(text.substring(from: start))
        return drawn
    }

    /// What VoiceOver reads for the opening: the caption, then each line by its part's name, the words *Show Parts*
    /// writes on the page (`CollectionDocumentPlan.Role.partName`), the heading's saying it is the heading.
    static func spoken(_ lines: [Line]) -> String {
        let parts = lines.map { line -> String in
            let plain = CitationPlainText.plain(line.text)
            let words = line.label.map { "\($0) \(plain)" } ?? plain
            let ended = words.hasSuffix(".") ? String(words.dropLast()) : words
            return line.isHeading
                ? String(format: String(localized: "collection.inspector.opening.heading %@ %@",
                                        defaultValue: "%1$@, the heading: %2$@"), line.role.partName, ended)
                : String(format: String(localized: "collection.inspector.opening.line %@ %@",
                                        defaultValue: "%1$@: %2$@"), line.role.partName, ended)
        }
        return "\(caption): " + parts.joined(separator: ". ") + "."
    }

    /// A `_…_` span on one line, the web page's italics (`CollectionItemHTMLRenderer`'s `markdownItalics`).
    private static let italics = try? NSRegularExpression(pattern: "_([^_\\n]+)_")
}

// MARK: - The headnote card's buttons (L170)

/// The buttons under a headnote: **Edit**, **Write Your Own** and **Generate** or **Regenerate**, on one line where they all fit,
/// and one under another where they don't, so that each keeps its words whole.
///
/// Until L170 they stayed on one line at every text size on an iPhone, and at the large ones their words broke, side by side:
/// the row asked each for its ideal width, which in a form is its narrowest, so the line always seemed to fit (the owner's
/// answer 860; ``LineOrColumn``).
///
/// Version history:
///   1.0 — L170: moved out of ``CollectionEntryInspector``, which still decides what they offer and do
///   1.1 — L193: nothing here waits on a draft, whose line and *Stop* stand in the buttons' place (`SummaryRunRow`)
struct HeadnoteButtons: View {

    /// Whether the card shows a headnote, which a new draft would replace: the last button is *Regenerate* then, and *Generate*
    /// where there's none.
    let hasHeadnote: Bool
    /// Whether *Write Your Own* is offered.
    let offersBlankStart: Bool
    /// Whether this device can write a draft at all; the last button is there only if it can.
    let offersDraft: Bool
    /// Whether the document's text is on the device to write one from.
    let canDraft: Bool
    /// Opens the card's editor on the text it shows.
    let edit: () -> Void
    /// Opens the card's editor blank.
    let writeYourOwn: () -> Void
    /// Starts a new draft, or asks first.
    let draft: () -> Void

    var body: some View {
        LineOrColumn(line: .fromTheStart, spacing: 14, rowSpacing: 8) {
            Button(action: edit) {
                ButtonWords(String(localized: "collection.inspector.headnote.edit", defaultValue: "Edit"),
                            systemImage: "pencil")
            }
            .buttonStyle(.borderless)
            .accessibilityIdentifier("collection.inspector.headnote.edit")

            if offersBlankStart {
                Button(action: writeYourOwn) {
                    ButtonWords(String(localized: "collection.inspector.headnote.writeYourOwn", defaultValue: "Write Your Own"),
                                systemImage: "square.and.pencil")
                }
                .buttonStyle(.borderless)
                .accessibilityIdentifier("collection.inspector.headnote.blankStart")
            }

            if offersDraft {
                Button(action: draft) {
                    ButtonWords(hasHeadnote
                                ? String(localized: "collection.inspector.headnote.regenerate",
                                         defaultValue: "Regenerate")
                                : String(localized: "collection.inspector.headnote.generate",
                                         defaultValue: "Generate"),
                                systemImage: "sparkles")
                }
                .buttonStyle(.borderless)
                .disabled(!canDraft)
                .accessibilityIdentifier("collection.inspector.headnote.regenerate")
            }
        }
        .font(.caption)
    }
}

// MARK: - Whose headnote it is (L69)

/// What the headnote card's chip says of who wrote the headnote (L69; decision 297): the writer every export names under
/// it, read by the export's own rule (`CollectionHeadnoteWriter(authorship:storedName:authorLine:)`), so that a
/// document's settings, its web page, its Word file and its PDF name one person.
///
/// - **Apple Intelligence's, unedited:** *AI draft*.
/// - **A person's:** their name, the one the headnote was stamped with when it was written (`GeneratedSummary.writerName`,
///   L43), else the collection's author line as it reads now (decision 234); and for an edit of Apple Intelligence's
///   draft, *AI · edited by* that name. So the reader's own headnote names the author line too, where it read *Yours*.
/// - **An edit of Apple Intelligence's draft that names no one:** *AI · edited*, where the export prints *Headnote
///   drafted by Apple Intelligence and edited*.
/// - **A person's headnote that names nobody,** where the export prints no line under it, in two forms the chip tells
///   apart. *Yours*: a headnote written in this library while its collection had no author line, which carries no
///   stamp, and which an author line set later names, as it names it in the export. *Writer not named*: a headnote
///   whose collection file named nobody, stamped `CollectionHeadnoteWriter.unnamed`, which no author line claims. An
///   import stamps every person's headnote it makes (the file's name for it, else the file's author line, else that
///   empty name; `NativeCollectionSerializer`'s `headnoteDraft`), so a headnote with no stamp was written here.
///
/// **VoiceOver reads the export's line** (``accessibilityLabel``), in the collection's word for a headnote, *Headnote by
/// Jane Doe*, and where the export prints none the chip's own words.
///
/// Until L69 the chip read the authorship alone, *AI draft*, *AI · edited* or *Yours*, so a colleague's headnote that
/// came in a collection file read *Yours* while every export named the colleague (decision 194; the third review's J8).
///
/// Version history:
///   1.0 — L69: initial implementation
struct HeadnoteWriterChip: Equatable, Sendable {

    /// Who wrote the headnote, as the chip tells them apart: the export's writer, with its person named by nobody in two
    /// forms.
    enum Writer: Equatable, Sendable {
        /// Apple Intelligence, and nobody edited it.
        case appleIntelligence
        /// A person, by name.
        case person(String)
        /// A person, by name, who edited Apple Intelligence's draft.
        case personFromDraft(String)
        /// A person named by nobody, who edited Apple Intelligence's draft.
        case unnamedFromDraft
        /// A person's headnote written in this library that names nobody: never stamped, in a collection with no
        /// author line.
        case yours
        /// A person's headnote whose collection file named nobody.
        case unnamed
    }

    /// Who wrote the headnote.
    let writer: Writer

    /// The line an export prints under the headnote (`CollectionAIAttribution.headnoteLabel(writer:label:)`), or `nil`
    /// where it prints none.
    let exportLine: String?

    /// The chip of a headnote with `authorship`, stamped with `storedName`, in a collection whose author line is
    /// `authorLine` and whose word for a headnote is `headnoteWord`.
    ///
    /// - Parameters:
    ///   - authorship: The headnote's authorship.
    ///   - storedName: The name it was stamped with: `nil` where it never was, `CollectionHeadnoteWriter.unnamed` where
    ///     its file named nobody.
    ///   - authorLine: The collection's author line, which names a headnote that was never stamped.
    ///   - headnoteWord: The word the collection labels a headnote with (`CollectionWording`), *Headnote* unless the
    ///     compiler chose their own.
    init(authorship: SummaryAuthorship, storedName: String?, authorLine: String?, headnoteWord: String) {
        let exported = CollectionHeadnoteWriter(authorship: authorship, storedName: storedName, authorLine: authorLine)
        switch exported {
        case .appleIntelligence:
            writer = .appleIntelligence
        case .person(let name?):
            writer = .person(name)
        case .personFromDraft(let name?):
            writer = .personFromDraft(name)
        case .personFromDraft(nil):
            writer = .unnamedFromDraft
        case .person(nil):
            // The rule reads a stamp before the author line, so a person's headnote names nobody either because it was
            // never stamped and the collection has no author line, or because its stamp names nobody.
            writer = storedName == nil ? .yours : .unnamed
        }
        exportLine = CollectionAIAttribution.headnoteLabel(writer: exported, label: headnoteWord)
    }

    /// The chip's words.
    var text: String {
        switch writer {
        case .appleIntelligence:
            String(localized: "collection.inspector.headnote.chip.ai", defaultValue: "AI draft")
        case .person(let name):
            String(localized: "collection.inspector.headnote.chip.person", defaultValue: "\(name)")
        case .personFromDraft(let name):
            String(localized: "collection.inspector.headnote.chip.aiEditedBy",
                   defaultValue: "AI \u{00B7} edited by \(name)")
        case .unnamedFromDraft:
            String(localized: "collection.inspector.headnote.chip.aiEdited", defaultValue: "AI \u{00B7} edited")
        case .yours:
            String(localized: "collection.inspector.headnote.chip.user", defaultValue: "Yours")
        case .unnamed:
            String(localized: "collection.inspector.headnote.chip.unnamed", defaultValue: "Writer not named")
        }
    }

    /// The symbol beside the words: sparkles for Apple Intelligence's draft, a pencil for an edit of it, a person for a
    /// person's headnote.
    var systemImage: String {
        switch writer {
        case .appleIntelligence: "sparkles"
        case .personFromDraft, .unnamedFromDraft: "pencil"
        case .person, .yours, .unnamed: "person"
        }
    }

    /// Whether Apple Intelligence had a part in the headnote, which the chip draws in the headnote's purple; a person's
    /// own is drawn in the secondary colour, as the chip's *Yours* always was.
    var isAIAssisted: Bool {
        switch writer {
        case .appleIntelligence, .personFromDraft, .unnamedFromDraft: true
        case .person, .yours, .unnamed: false
        }
    }

    /// What VoiceOver reads for the chip: the line an export prints under the headnote, else the chip's words.
    var accessibilityLabel: String { exportLine ?? text }
}
