// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - CitationLookupView

/// Resolves pasted or manually entered FRUS citations to specific documents.
///
/// ## Input modes
/// - **Paste Citation** (default): A text field accepting any free-form citation string, or a
///   history.state.gov address. Parsed fields populate the structured inputs in real time, all of
///   them from the current text alone (`CitationLookupFields`, #1474).
/// - **Structured Entry**: Individual labeled fields for subseries, volume, part, document
///   number, and page number. Pre-populated from the paste parser; also editable directly.
///
/// ## Results
/// Ranked results are displayed using `CitationResultRow`, which names the document by its heading, its number and its
/// volume's title (`CitationMatchName`). Each result is preceded by an explicit
/// confidence label. Correction notes appear below the result when a recovery was applied.
/// For undownloaded volumes, a Download button replaces the navigation action.
///
/// ## Navigation integration
/// On iOS, presented as a sheet from `SearchView`'s "Find by Citation" button; result
/// taps push `DocumentView` onto the sheet's own `NavigationStack`. On macOS, hosted in
/// the `frus.citationLookup` Window scene (⌘⇧F) via `CitationLookupWindowView` — a window,
/// not a sheet, so parsed matches stay around while the researcher reads documents (UI
/// audit B4); result taps open the document in its **own** window (`DocumentWindowID`,
/// matching the Search window), so the lookup's matches stay visible and the document gets
/// working prev/next and cross-reference navigation.
///
/// Version history:
///   1.0 — Session 30: initial implementation
///   1.1 — Session 2026-07-04 (macOS UI audit B4): the Done toolbar button became
///          iOS-only sheet chrome — on macOS the view lives in a window whose own
///          close control is the exit (gap 11: no dead Done buttons in windows)
///   1.2 — Session 2 / #239 (macOS platform fit): `.formStyle(.grouped)` so the sections
///          render like every other Mac form; Return runs the lookup and the paste field
///          takes initial focus; result taps open a real document window (`DocumentWindowID`)
///          instead of pushing a `MacDocumentView(navigationPath: .constant([]))` whose
///          constant binding silently broke prev/next + cross-refs; result rows group for
///          VoiceOver and the lookup announces its result count; `.help` tooltips added
///   1.3 — Session 2 review pass: initial focus verified live and hardened (a settle-then-
///          focus task backs up `.defaultFocus`, which alone never landed; mode-switch
///          refocus deferred one tick); document windows are titled "volumeId — documentId"
///          (a bare TEI id left same-numbered documents indistinguishable); the no-engine
///          error announces to VoiceOver like every other outcome; badge caption text mixed
///          toward `.primary` for AA contrast (icon keeps the full hue); `.submitLabel(.search)`
///          on the iOS fields
///   1.4 — #1474: the fields became one `CitationLookupFields` value, re-derived whole on every
///          paste (a field the new citation omitted used to keep the last one's value, and
///          clearing the box cleared nothing); a Part field; Batch's Look Up follows its block
///   1.5 — #1474 review round 1: a Batch row whose one candidate is a best guess or a volume
///          shows that candidate's label, where it showed a green "Resolved"
///   1.6 — #1503: a result for a page several documents share (`MatchStrategy.sharedPage`) is
///          badged orange with `doc.on.doc`, like the other possible matches and not like a match
///   1.7 — #1506: Batch shows no Parsed Fields (`CitationLookupMode.showsParsedFields`) and takes
///          the focus in its footnote editor (`CitationLookupFocus`); its summary counts a best
///          guess in a bucket of its own (`BatchCitationOutcome.summary(of:)`); #1504: the
///          nearest-document badge is gone with its strategy
///   1.8 — #1977: the Document no. field takes a number as printed — a letter, a dash — on iOS,
///          where its number pad typed digits alone
///   1.9 — 2026-12-18 (row L139, #2229): its counts read in the singular at one, through `CountCopy.phrase`
///   1.10 — L165 (the owner's answer 742): a result opens its document under no heading, where it passed the match's
///          label, *Exact match*, which an export then took for the document's title
///   1.11 — L173 (the owner's answer 747): a result, and a note *Batch* resolved, names its document by its heading, its
///          number and its volume's title, where it read "d23" and "frus1955-57v14" (`CitationMatchName`); and it opens
///          the document under that heading
struct CitationLookupView: View {

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    // MARK: - Input State

    @State private var mode: CitationLookupMode = .paste
    @State private var pasteText: String = ""
    /// The Parsed Fields, plus the title fragment (#216) and link reference (#1474) the lookup
    /// forwards without showing. One value, so a paste replaces all of them together.
    @State private var fields = CitationLookupFields()

    // MARK: - Result State

    @State private var matches: [CitationMatch] = []
    @State private var isSearching: Bool = false
    @State private var error: String? = nil
    @State private var hasSearched: Bool = false

    /// The triage table (#263). Filled progressively as each row's lookup completes, so a long
    /// paste shows its first answers immediately rather than after the last one.
    @State private var batchRows: [BatchCitationRow] = []
    /// Sorts the table worst-first. On by default: the point of triaging a chapter is finding
    /// what needs work, not admiring what already resolved.
    @State private var batchTriageSort: Bool = true
    /// What the index holds for the documents the results name, by `volumeId/documentId`: each one's heading and number
    /// (L173).
    @State private var documentFacts: [String: DocumentDisplayTitle.Facts] = [:]

    // MARK: - Navigation

    @State private var navigationPath = NavigationPath()
    #if os(macOS)
    // On macOS a match opens a real document window (the Search-window convention) rather
    // than pushing onto this small lookup window's own stack, so parsed matches stay
    // visible and the document gets working prev/next + cross-reference navigation.
    @Environment(\.openWindow) private var openWindow
    #endif

    // MARK: - Focus

    /// The field holding keyboard focus (`CitationLookupFocus`), so the sheet/window opens focused
    /// and Return runs the lookup from any field.
    @FocusState private var focusedField: CitationLookupFocus?

    // MARK: - Parser

    private let parser = CitationParser()

    // MARK: - Body

    var body: some View {
        NavigationStack(path: $navigationPath) {
            Form {
                modeSection
                inputSection
                lookUpSection
                if hasSearched { resultsSection }
            }
            #if os(macOS)
            // The grouped Mac form style every other macOS form in the app uses (Settings,
            // Search filters, editors). The default columnar style rendered the sections as
            // cramped rows, which is the platform-fit defect this addresses (#239).
            .formStyle(.grouped)
            #endif
            // Return in any field runs the lookup (guarded), matching the Search window.
            .onSubmit(of: .text) { submitIfActionable() }
            .navigationTitle(String(localized: "citation.lookup.title",
                                    defaultValue: "Citation Lookup"))
            // #861: the "Page" field uses .numberPad, a keyboard with NO return key, so
            // `.submitLabel(.search)` on it is inert and nothing could dismiss it at all. (The
            // "Document no." field did too until #1977; its keyboard now has a return key.)
            .keyboardDismissBar()
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            // Done is sheet chrome — iOS only. On macOS the view lives in the
            // frus.citationLookup window, whose close control is the exit (B4).
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "citation.done", defaultValue: "Done")) {
                        dismiss()
                    }
                }
            }
            #endif
            // macOS opens matches as their own document windows (see `openMatch`), so the
            // stack destination is iOS-only. The previous macOS branch pushed a
            // `MacDocumentView(navigationPath: .constant([]))` whose constant binding
            // silently broke prev/next and cross-reference navigation (B4 follow-up).
            #if os(iOS)
            .navigationDestination(for: DocumentBrowserEntry.self) { entry in
                // Follow cross-references and page-turns inside THIS sheet's stack (#750). The
                // default routing appends to the Browse tab, which is beneath this sheet — the tap
                // read as dead, and the user later found documents on a stack they never navigated.
                DocumentView(entry: entry,
                             onNavigateToDocument: { entry, jump in
                                 jump.apply(to: &navigationPath, appending: entry)
                             })
            }
            #endif
            .defaultFocus($focusedField, .paste)
            .task {
                // `.defaultFocus` alone does not land in a Form-hosted field when the
                // macOS window first opens (verified live in the simulator-free window
                // drive: typing after ⌘⇧F was dropped until a manual click). Nudge focus
                // once the window has settled — but only if the user hasn't already
                // focused something themselves.
                try? await Task.sleep(for: .milliseconds(350))
                if focusedField == nil {
                    focusedField = CitationLookupFocus.initial(for: mode)
                }
            }
            .onChange(of: mode) { _, newMode in
                // Batch edits the same text the paste field shows, with no paste field mounted
                // to re-parse it, so entering Paste re-derives the fields when that text changed
                // since they were last derived. A return from Structured finds it unchanged and
                // keeps the reader's edits (#1474).
                fields = fields.refreshed(forPaste: pasteText, mode: newMode, parser: parser)
                // Keep focus on a field that exists in the new mode and that the mode reads
                // (`CitationLookupFocus.initial(for:)`): the paste field shows only in Paste, the
                // footnote editor only in Batch, the structured fields everywhere but Batch
                // (#1506). Deferred one tick: the field is being INSERTED by this same view
                // update, and assigning @FocusState to a not-yet-mounted field can be silently
                // dropped.
                Task { @MainActor in
                    focusedField = CitationLookupFocus.initial(for: newMode)
                }
            }
        }
        #if os(macOS)
        .frame(minWidth: 560, minHeight: 440)
        #endif
    }

    // MARK: - Sections

    private var modeSection: some View {
        Section {
            Picker(String(localized: "citation.mode.label", defaultValue: "Input mode"),
                   selection: $mode) {
                ForEach(CitationLookupMode.allCases, id: \.self) { m in
                    Text(m.label).tag(m)
                }
            }
            .pickerStyle(.segmented)
        }
        .listRowBackground(Color.clear)
        .listRowInsets(.init(top: 0, leading: 0, bottom: 0, trailing: 0))
    }

    @ViewBuilder
    private var inputSection: some View {
        if mode == .batch {
            Section {
                TextEditor(text: $pasteText)
                    .frame(minHeight: 140)
                    .font(.callout.monospaced())
                    .focused($focusedField, equals: .batch)
                    .accessibilityLabel(String(localized: "citation.batch.input.a11y",
                                               defaultValue: "Footnote block"))
            } header: {
                Text(String(localized: "citation.batch.header", defaultValue: "Footnotes"))
            } footer: {
                Text(String(localized: "citation.batch.footer",
                            defaultValue: "Paste a chapter’s footnotes. Numbered notes are split on their numbers, and a note wrapped across lines is rejoined; an unnumbered list is one citation per line."))
            }
        } else if mode == .paste {
            Section {
                TextField(
                    String(localized: "citation.paste.placeholder",
                           defaultValue: "Paste a FRUS citation…"),
                    text: $pasteText,
                    axis: .vertical
                )
                .lineLimit(3...6)
                .focused($focusedField, equals: .paste)
                #if os(iOS)
                // With a submit label, Return submits instead of inserting a newline —
                // citations are pasted, not typed with line breaks.
                .submitLabel(.search)
                #endif
                .accessibilityLabel(String(localized: "citation.paste.a11y",
                                           defaultValue: "Citation text"))
                .onChange(of: pasteText) { _, new in
                    // Every field from THIS text, and nothing from the last one: a field the
                    // new citation does not name is emptied, and so is every field when the box
                    // is cleared (#1474).
                    fields = fields.refreshed(forPaste: new, mode: mode, parser: parser)
                }
            } header: {
                Text(String(localized: "citation.paste.header", defaultValue: "Citation Text"))
            }
        }

        // Batch never reads the Parsed Fields, so it does not show them (#1506).
        if mode.showsParsedFields {
            parsedFieldsSection
        }
    }

    /// The Parsed Fields: what a paste parsed, or what the reader typed in Structured Entry.
    /// Mounted only where the mode reads them (`CitationLookupMode.showsParsedFields`, #1506).
    private var parsedFieldsSection: some View {
        Section {
            LabeledContent {
                TextField(String(localized: "citation.field.subseries.placeholder",
                                 defaultValue: "e.g. 1969-76"),
                          text: $fields.subseries)
                    .focused($focusedField, equals: .subseries)
                    #if os(iOS)
                    .submitLabel(.search)
                    #endif
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    #endif
                    .disableAutocorrection(true)
            } label: {
                Text(String(localized: "citation.field.subseries", defaultValue: "Subseries"))
            }

            LabeledContent {
                TextField(String(localized: "citation.field.volume.placeholder",
                                 defaultValue: "e.g. I or 1"),
                          text: $fields.volume)
                    .focused($focusedField, equals: .volume)
                    #if os(iOS)
                    .submitLabel(.search)
                    #endif
                    #if os(iOS)
                    .textInputAutocapitalization(.characters)
                    #endif
                    .disableAutocorrection(true)
            } label: {
                Text(String(localized: "citation.field.volume", defaultValue: "Volume"))
            }

            // A multi-part volume's part (#1474): without it Structured Entry could not tell
            // Volume II, Part 1 from Part 2, and returned Part 1's document for either.
            LabeledContent {
                TextField(String(localized: "citation.field.part.placeholder",
                                 defaultValue: "e.g. 1 or I"),
                          text: $fields.part)
                    .focused($focusedField, equals: .part)
                    #if os(iOS)
                    .submitLabel(.search)
                    #endif
                    #if os(iOS)
                    .textInputAutocapitalization(.characters)
                    #endif
                    .disableAutocorrection(true)
            } label: {
                Text(String(localized: "citation.field.part", defaultValue: "Part"))
            }

            // The number as the volume prints it (#1977): `1190b`, an appendix's `C`, a microfiche
            // supplement's `GT–6`. The number pad this field had until then types none of them.
            LabeledContent {
                TextField(String(localized: "citation.field.document.placeholder",
                                 defaultValue: "e.g. 15"),
                          text: $fields.document)
                    .focused($focusedField, equals: .document)
                    #if os(iOS)
                    .submitLabel(.search)
                    #endif
                    #if os(iOS)
                    .keyboardType(.numbersAndPunctuation)
                    .textInputAutocapitalization(.never)
                    #endif
                    .disableAutocorrection(true)
            } label: {
                Text(String(localized: "citation.field.document", defaultValue: "Document no."))
            }

            LabeledContent {
                TextField(String(localized: "citation.field.page.placeholder",
                                 defaultValue: "e.g. 47"),
                          text: $fields.page)
                    .focused($focusedField, equals: .page)
                    #if os(iOS)
                    .submitLabel(.search)
                    #endif
                    #if os(iOS)
                    .keyboardType(.numberPad)
                    #endif
            } label: {
                Text(String(localized: "citation.field.page", defaultValue: "Page"))
            }
        } header: {
            Text(String(localized: "citation.fields.header", defaultValue: "Parsed Fields"))
        } footer: {
            Text(String(localized: "citation.fields.footer",
                        defaultValue: "Provide at least a document number, page number, or volume to search."))
                .font(.caption)
        }
    }

    private var lookUpSection: some View {
        Section {
            Button {
                submitIfActionable()
            } label: {
                if isSearching {
                    HStack {
                        ProgressView()
                        Text(String(localized: "citation.lookup.searching",
                                    defaultValue: "Looking up…"))
                    }
                } else {
                    Text(String(localized: "citation.lookup.button", defaultValue: "Look Up"))
                        .bold()
                        .frame(maxWidth: .infinity)
                }
            }
            .disabled(!isInputActionable || isSearching)
            #if os(macOS)
            // Return activates Look Up when focus is not in a text field (fields have their
            // own .onSubmit); macOS-only so it can't collide with the iOS Done confirmation.
            .keyboardShortcut(.defaultAction)
            #endif
            .help(String(localized: "citation.lookup.button.help",
                         defaultValue: "Resolve the citation to matching FRUS documents"))
        }
    }

    @ViewBuilder
    private var resultsSection: some View {
        if mode == .batch {
            batchResultsSection
        } else if isSearching {
            Section {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .padding()
            }
        } else if let err = error {
            Section {
                ContentUnavailableView(
                    String(localized: "citation.error.title", defaultValue: "Lookup Error"),
                    systemImage: "exclamationmark.triangle",
                    description: Text(err)
                )
            }
        } else if matches.isEmpty {
            Section {
                ContentUnavailableView(
                    String(localized: "citation.noMatch.title", defaultValue: "No Matches Found"),
                    systemImage: "doc.questionmark",
                    description: Text(String(localized: "citation.noMatch.detail",
                        defaultValue: "No FRUS documents matched the provided citation. Check the subseries and volume, then try again."))
                )
            }
        } else {
            Section {
                ForEach(matches) { match in
                    CitationResultRow(match: match, name: name(of: match), appState: appState) {
                        openMatch(match)
                    } onDownload: {
                        initiateDownload(for: match)
                    }
                }
            } header: {
                Text(String(localized: "citation.results.header",
                            defaultValue: "Results (\(matches.count) found)"))
            }
        }
    }

    // MARK: - Actions

    /// Whether Look Up has anything to go on in the current mode (#1474: Batch reads its
    /// footnote block, and a pasted link counts, not only the three numeric-ish fields).
    private var isInputActionable: Bool {
        fields.isActionable(mode: mode, pasteText: pasteText, parser: parser)
    }

    /// Runs the lookup if there is enough input and one isn't already in flight — the
    /// shared trigger for the Look Up button, Return-in-field, and the default-action key.
    private func submitIfActionable() {
        guard isInputActionable, !isSearching else { return }
        Task { mode == .batch ? await performBatchLookup() : await performLookup() }
    }

    /// Opens the match's document. On macOS this is a real document window (so parsed
    /// matches stay visible and the document gets working prev/next + cross-references);
    /// on iOS it pushes onto this sheet's navigation stack.
    private func openMatch(_ match: CitationMatch) {
        guard !match.documentId.isEmpty else { return }
        #if os(macOS)
        // The header is the window's title until the document is read. Where the index holds no
        // heading it's the volume's id with the document's, since a bare TEI id would leave two
        // "d15" windows indistinguishable: the pair of ids History knows a visit by, so it's
        // never stored as a document's title (L165).
        openWindow(value: DocumentWindowID(
            volumeId: match.volumeId,
            documentId: match.documentId,
            header: name(of: match).heading
                ?? ReadingHistoryTitle.identifier(volumeId: match.volumeId, documentId: match.documentId)
        ))
        #else
        if let entry = Self.entry(for: match, heading: name(of: match).heading) {
            navigationPath.append(entry)
        }
        #endif
    }

    @MainActor
    private func performLookup() async {
        guard let engine = appState.citationMatchingEngine else {
            let message = String(localized: "citation.error.noEngine",
                                 defaultValue: "Citation lookup is not available until a volume is downloaded.")
            error = message
            hasSearched = true
            // This early-out is an outcome too — announce it like the shared block below,
            // so VoiceOver users get a cue on every path out of a lookup attempt.
            AccessibilityNotification.Announcement(message).post()
            return
        }

        isSearching = true
        error = nil
        hasSearched = true

        let input = fields.input(mode: mode, pasteText: pasteText, parser: parser)

        do {
            matches = try await engine.match(input: input)
        } catch {
            self.error = FailureWords.sentence(for: error, "Looking up a citation") { _ in FailureWords.citationNotLookedFor }
        }
        // While the spinner is still up, so that no row is drawn under its id first (L173).
        await readHeadings(of: matches)

        isSearching = false

        // Announce the outcome for VoiceOver users, who otherwise get no cue that the
        // async lookup finished or how many results arrived.
        let announcement: String
        if let error {
            announcement = error
        } else if matches.isEmpty {
            announcement = String(localized: "citation.noMatch.title", defaultValue: "No Matches Found")
        } else {
            announcement = CountCopy.phrase(matches.count,
                                            one: String(localized: "citation.results.count.a11y.one",
                                                        defaultValue: "%@ match found"),
                                            many: String(localized: "citation.results.count.a11y.many",
                                                         defaultValue: "%@ matches found"))
        }
        AccessibilityNotification.Announcement(announcement).post()
    }

    /// The triage table (#263).
    @ViewBuilder
    private var batchResultsSection: some View {
        if batchRows.isEmpty && isSearching {
            Section { ProgressView().frame(maxWidth: .infinity).padding() }
        } else if batchRows.isEmpty {
            Section {
                ContentUnavailableView(
                    String(localized: "citation.batch.empty.title", defaultValue: "Nothing to Triage"),
                    systemImage: "text.badge.xmark",
                    description: Text(String(localized: "citation.batch.empty.detail",
                                             defaultValue: "No citations were found in that text."))
                )
            }
        } else {
            Section {
                ForEach(sortedBatchRows) { row in
                    batchRow(row)
                }
            } header: {
                HStack {
                    Text(batchSummary)
                    Spacer()
                    Toggle(isOn: $batchTriageSort) {
                        Text(String(localized: "citation.batch.sort",
                                    defaultValue: "Needs work first"))
                    }
                    .toggleStyle(.button)
                    .font(.caption)
                }
            }
        }
    }

    /// Rows in the order the table shows them.
    private var sortedBatchRows: [BatchCitationRow] {
        guard batchTriageSort else { return batchRows }
        // Stable within a bucket: paste order is the reader's own numbering, so two `missing`
        // rows must not swap places between renders.
        return batchRows.enumerated()
            .sorted {
                $0.element.outcome.triageOrder == $1.element.outcome.triageOrder
                    ? $0.offset < $1.offset
                    : $0.element.outcome.triageOrder < $1.element.outcome.triageOrder
            }
            .map(\.element)
    }

    /// "12 citations · 7 resolved · 2 ambiguous · 2 best guesses · 1 unresolved"
    /// (`BatchCitationOutcome.summary(of:)`, #1506).
    private var batchSummary: String {
        BatchCitationOutcome.summary(of: batchRows.map(\.outcome))
    }

    @ViewBuilder
    private func batchRow(_ row: BatchCitationRow) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(verbatim: row.entry.marker ?? "\(row.entry.index)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 22, alignment: .trailing)
                Text(row.entry.text)
                    .font(.callout)
                    .lineLimit(2)
            }
            batchOutcomeLabel(row)
        }
        .contentShape(Rectangle())
        .onTapGesture {
            if let match = row.primaryMatch { openMatch(match) }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func batchOutcomeLabel(_ row: BatchCitationRow) -> some View {
        switch row.outcome {
        case .resolved:
            // The document by its heading, then its number and its volume's title (L173): it read
            // "Resolved — frus1955-57v14 d23". The words are mixed toward the text's color, as a
            // result's badge is, now that they are words to read; the icon keeps the full green.
            let found = row.primaryMatch.map { name(of: $0) }
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(format: String(localized: "citation.batch.resolved %@",
                                               defaultValue: "Resolved — %@"), found?.title ?? ""))
                        .foregroundStyle(Color.green.mix(with: .primary, by: 0.45))
                    if let found {
                        Text(found.detail)
                            .foregroundStyle(.secondary)
                    }
                }
                .lineLimit(2)
            } icon: {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            }
            .font(.caption)
        case .ambiguous(let count):
            // A lone candidate the engine does not vouch for says what it is (#1474).
            Label(row.loneCandidateLabel
                  ?? CountCopy.phrase(count,
                                      one: String(localized: "citation.batch.ambiguous.one",
                                                  defaultValue: "%@ possible document"),
                                      many: String(localized: "citation.batch.ambiguous.many",
                                                   defaultValue: "%@ possible documents")),
                  systemImage: "questionmark.circle.fill")
                .font(.caption).foregroundStyle(FRUSTheme.warningText)
        case .bestGuess:
            // A lone row the engine labels a best guess — a document from a volume the citation
            // does not name, or not on the cited page, or a volume to download or index that does
            // not carry a cited field: its own label says which (#1506), with the result row's icon.
            Label(row.loneCandidateLabel ?? "", systemImage: "lightbulb")
                .font(.caption).foregroundStyle(FRUSTheme.warningText)
        case .missing:
            Label(String(localized: "citation.batch.missing", defaultValue: "No match"),
                  systemImage: "minus.circle")
                .font(.caption).foregroundStyle(.secondary)
        case .failed(let reason):
            // Distinct from "no match": we could not look, rather than looked and found nothing.
            Label(reason, systemImage: "exclamationmark.triangle.fill")
                .font(.caption).foregroundStyle(.red).lineLimit(2)
        }
    }

    /// Splits the pasted block and looks every citation up (#263).
    private func performBatchLookup() async {
        guard let engine = appState.citationMatchingEngine else {
            error = String(localized: "citation.error.noEngine",
                           defaultValue: "Citation lookup is not available until a volume is downloaded.")
            hasSearched = true
            return
        }
        let entries = CitationBlockSplitter.split(pasteText)
        batchRows = []
        hasSearched = true
        error = nil
        isSearching = true
        // A note at a time, so that each row comes with its document's heading (L173).
        for entry in entries {
            var found: BatchCitationRow?
            await BatchCitationRunner.run(entries: [entry], engine: engine, parser: parser) { found = $0 }
            guard let row = found else { continue }
            await readHeadings(of: Array(row.matches.prefix(1)))
            batchRows.append(row)
        }
        isSearching = false
        AccessibilityNotification.Announcement(batchSummary).post()
    }

    /// Reads what the index holds for the documents `matches` name, for the rows to name them by (L173).
    ///
    /// - Parameter matches: The matches. One that names only its volume is passed over.
    private func readHeadings(of matches: [CitationMatch]) async {
        let keys = matches.filter { !$0.documentId.isEmpty }.map { "\($0.volumeId)/\($0.documentId)" }
        guard let facts = await ResearchRowHeads.facts(for: keys, from: appState.crossReferenceStore) else { return }
        documentFacts.merge(facts) { _, new in new }
    }

    /// How a row names the document `match` found (L173).
    private func name(of match: CitationMatch) -> CitationMatchName {
        CitationMatchName(volumeId: match.volumeId, documentId: match.documentId,
                          facts: documentFacts["\(match.volumeId)/\(match.documentId)"],
                          volumeTitle: appState.manifestStore.entry(forVolumeId: match.volumeId)?.displayTitle)
    }

    /// The document a result opens, under the heading its row shows (L173), so that the bar says it while the document
    /// loads, as it does from Search. Under none where the index holds none: the reader then names it by its id until
    /// it's read. Until L165 it carried the match's label, and the bar said *Exact match*.
    ///
    /// - Parameters:
    ///   - match: The result chosen.
    ///   - heading: The document's heading (`CitationMatchName.heading`).
    /// - Returns: The document, or `nil` for a result that names only its volume.
    static func entry(for match: CitationMatch, heading: String?) -> DocumentBrowserEntry? {
        guard !match.documentId.isEmpty else { return nil }
        return DocumentBrowserEntry(documentId: match.documentId, volumeId: match.volumeId, header: heading ?? "")
    }

    private func initiateDownload(for match: CitationMatch) {
        guard let entry = match.volumeManifestEntry,
              let dm = appState.downloadManager else { return }
        Task { await dm.enqueueDownload(entry) }
    }
}

// MARK: - CitationLookupFocus

/// The Citation Lookup fields that can hold keyboard focus, and the one each mode starts in.
///
/// Version history:
///   1.0 — #1506: lifted out of `CitationLookupView` (`LookupField`), with a `batch` case for the
///          footnote editor and the rule the opening nudge and every mode change share
enum CitationLookupFocus: Hashable, Sendable {
    /// Paste mode's citation text field.
    case paste
    /// Batch mode's footnote editor.
    case batch
    /// The Parsed Fields.
    case subseries, volume, part, document, page

    /// The field `mode` focuses when it is entered, or when the form opens in it: the paste field
    /// in Paste, the footnote editor in Batch, and the first Parsed Field in Structured Entry.
    ///
    /// Until #1506 Batch focused the Subseries field — on iOS raising the keyboard over a field
    /// Batch never reads, which it no longer even shows — and the footnote editor had no focus
    /// binding at all.
    static func initial(for mode: CitationLookupMode) -> CitationLookupFocus {
        switch mode {
        case .paste:      return .paste
        case .batch:      return .batch
        case .structured: return .subseries
        }
    }
}

// `CitationLookupFields`, the form's Parsed Fields kept as one value, moved to FRUSCoreKit in part 2
// (`FRUSCoreKit/Citation/CitationLookupFields.swift`), with the engine whose input it builds.

#if os(macOS)

// MARK: - CitationLookupWindowView

/// Content for the macOS **Citation Lookup window** (`frus.citationLookup`, ⌘⇧F —
/// UI audit B4): `CitationLookupView` behind a boot-readiness guard.
///
/// A window, not a sheet, for the same reason full-text Search (⌥⌘F) is one — both
/// are "find a document" flows whose results are worked through one by one, and the
/// modal died with its matches on every Done.
///
/// The guard copies the S6 Archival Neighbors rule: a window restored at relaunch
/// races app boot, and `appState.citationMatchingEngine` is assigned only when
/// `bootDownloadManager()` finishes (even with zero downloads), so `nil` means "still
/// booting", or that the search index would not open, which the window then says (L173).
/// Without the guard, a Look Up pressed in that
/// window would render the definitive "not available until a volume is downloaded"
/// error as a lie. Reading the `@Observable` property in `body` re-evaluates the view
/// and swaps the placeholder for the form the moment the engine exists.
///
/// Version history:
///   1.0 — Session 2026-07-04 (macOS UI audit B4): initial implementation
///   1.1 — L173 (the owner's answer 799): an index that would not open is said
struct CitationLookupWindowView: View {

    @Environment(AppState.self) private var appState

    var body: some View {
        Group {
            if appState.citationMatchingEngine == nil {
                // App still booting: never show the form whose lookup error would
                // falsely claim citation lookup is unavailable.
                ProgressView(String(localized: "archivalNeighbors.preparingIndex",
                                    defaultValue: "Preparing your index…"))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .givesWayToIndexFailure(in: appState)
                    .frame(minWidth: 560, minHeight: 440)
            } else {
                CitationLookupView()
            }
        }
    }
}

#endif // os(macOS)

// MARK: - CitationMatchName

/// How Citation Lookup names a document it found (L173; the owner's answer 747): its heading, then its number and its
/// volume's title.
///
/// A result read "d23" over "frus1955-57v14", and a note *Batch* resolved "Resolved — frus1955-57v14 d23", so a reader
/// had to open the document to see whether it was the one the citation meant. The heading answers that. The number
/// stays, since several documents of one page can print one heading; and an id stays where the index or the catalog has
/// nothing else to name the document or its volume by.
///
/// The heading and the number are the Research rows' (``ResearchDocumentRowText``), so a heading that opens with its own
/// number gives it to the line below, and a document printed without one reads "Unnumbered (d710a-1)".
struct CitationMatchName: Equatable {

    /// The heading, without the number the line below gives; the document's id where the index holds no heading.
    let title: String
    /// The number, then the volume's title, or its id where the catalog has no title for it.
    let detail: String
    /// The heading whole, as the index holds it, for the reader to open the document under; `nil` where it holds none.
    let heading: String?

    /// - Parameters:
    ///   - volumeId: The volume's id.
    ///   - documentId: The document's id.
    ///   - facts: What the index holds for the document; `nil` when it holds nothing.
    ///   - volumeTitle: The volume's title as every screen shows it; `nil` when the catalog has none.
    init(volumeId: String, documentId: String, facts: DocumentDisplayTitle.Facts?, volumeTitle: String?) {
        let naming = ResearchDocumentRowText.parts(facts: facts, documentId: documentId)
        title = naming.title
        // An id that spells no number is the title already.
        detail = [naming.label == naming.title ? nil : naming.label, volumeTitle ?? volumeId]
            .compactMap(\.self).joined(separator: " · ")
        let whole = DocumentDisplayTitle.text(facts, documentId: documentId)
        heading = whole == documentId ? nil : whole
    }
}

// MARK: - CitationResultRow

private struct CitationResultRow: View {

    let match: CitationMatch
    /// How the row names the document found.
    let name: CitationMatchName
    let appState: AppState
    let onNavigate: () -> Void
    let onDownload: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // The confidence badge + identity + correction note read as one VoiceOver
            // element (they describe a single result); the action buttons below stay
            // separate so they remain individually activatable.
            VStack(alignment: .leading, spacing: 6) {
                // Confidence label badge — icon + text so confidence level is not
                // communicated by color alone (WCAG 1.4.1 / F-023). The caption TEXT is
                // mixed toward .primary so small type clears AA contrast on the tinted
                // background (raw system orange/green caption text sits well below 4.5:1);
                // the icon keeps the full hue as the color-language carrier.
                Label {
                    Text(match.confidenceLabel)
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundStyle(confidenceLabelColor.mix(with: .primary, by: 0.45))
                } icon: {
                    Image(systemName: confidenceLabelIcon)
                        .font(.caption2)
                        .foregroundStyle(confidenceLabelColor)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(confidenceLabelColor.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 4))

                if let entry = match.volumeManifestEntry {
                    // Manifest-only result
                    Text(entry.displayTitle)
                        .font(.headline)
                        .lineLimit(2)
                    Text(entry.volumeId)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                } else {
                    // Neither is cut: there are ten results at most, and these are what the reader
                    // checks the citation against.
                    Text(name.title)
                        .font(.headline)
                    Text(name.detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                // Correction note
                if let note = match.correctionNote {
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.top, 2)
                }
            }
            .accessibilityElement(children: .combine)

            // Action button
            if match.requiresDownload {
                Button {
                    onDownload()
                } label: {
                    Label(
                        String(localized: "citation.result.download",
                               defaultValue: "Download Volume"),
                        systemImage: "arrow.down.circle"
                    )
                }
                .buttonStyle(.bordered)
                .font(.caption)
                .help(String(localized: "citation.result.download.help",
                             defaultValue: "Download this volume so its documents can be opened"))
            } else if !match.documentId.isEmpty {
                Button {
                    onNavigate()
                } label: {
                    Text(String(localized: "citation.result.view",
                                defaultValue: "View Document"))
                }
                .buttonStyle(.borderedProminent)
                .font(.caption)
                .help(String(localized: "citation.result.view.help",
                             defaultValue: "Open this document"))
            }
        }
        .padding(.vertical, 4)
    }

    private var confidenceLabelColor: Color {
        switch match.matchStrategy {
        case .exactDocumentNumber:            return .green
        case .pageRange:                      return .blue
        case .sharedPage:                     return .orange
        case .superimposedDocumentNumber:     return .teal
        case .titleFragmentMatch:             return .purple
        case .manifestOnly:                   return .secondary
        case .bestGuess:                      return .orange
        }
    }

    /// SF Symbol name that reinforces confidence level independently of color (F-023).
    ///
    /// Each strategy has a distinct icon so color-blind users can still distinguish
    /// match quality at a glance.
    private var confidenceLabelIcon: String {
        switch match.matchStrategy {
        case .exactDocumentNumber:            return "checkmark.seal.fill"
        case .pageRange:                      return "number.circle"
        case .sharedPage:                     return "doc.on.doc"
        case .superimposedDocumentNumber:     return "number.square"
        case .titleFragmentMatch:             return "text.magnifyingglass"
        case .manifestOnly:                   return "doc.circle"
        case .bestGuess:                      return "lightbulb"
        }
    }
}
