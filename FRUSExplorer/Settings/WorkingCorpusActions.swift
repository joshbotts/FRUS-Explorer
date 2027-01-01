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

import SwiftData
import SwiftUI

// The actions the lists of working corpora share (L66, decisions 263 and 265): a corpus renamed or deleted, several
// deleted behind one question, and a new corpus made from those chosen, *Combine…*, *Documents in Common…* and
// *Subtract…*, or from a part of one chosen on its own screen. Settings ▸ Working Corpora, Browse ▸ Working Corpora on
// iPhone, iPad and the Mac, and a corpus's own screen use them alike.
//
// **Every action that makes a corpus leaves its sources as they were** (decision 265): the owner retracted L67, which
// would have edited a corpus in place, so a corpus stays fixed and reproducible once captured. The rule is the kit's
// (`WorkingCorpusDerivation`), over values; this file reads a record into its values and asks the reader.

// MARK: - WorkingCorpusSource + WorkingCorpus

extension WorkingCorpusSource {

    /// A corpus as the kit's rule reads it (L66): its record's fields, and its name as the lists show it, an unnamed
    /// corpus's placeholder included (`CorporaAxis.displayName(_:)`).
    ///
    /// - Parameter corpus: The corpus.
    init(_ corpus: WorkingCorpus) {
        self.init(id: corpus.id, name: CorporaAxis.displayName(corpus), documentKeys: corpus.documentKeys,
                  capturedAt: corpus.capturedAt, sourceQuery: corpus.sourceQuery,
                  sourceDescription: corpus.sourceDescription, truncation: corpus.truncationAtCapture)
    }
}

// MARK: - WorkingCorpusDerivation + the catalogue

extension WorkingCorpusDerivation {

    /// The names a part's description gives the volumes `keys` fall in (L94; D9 of the owner's Mac sitting of
    /// 2026-12-03), from the catalogue: each volume it holds by its short citation (`volumeName(_:)`). A volume it does
    /// not hold, one side-loaded and since removed, is left out, and the description names it by its id.
    ///
    /// - Parameters:
    ///   - keys: `"volumeId/documentId"` keys.
    ///   - manifest: The catalogue.
    /// - Returns: The names, by volume id.
    @MainActor static func volumeNames(ofKeys keys: some Sequence<String>, in manifest: ManifestStore) -> [String: String] {
        var names: [String: String] = [:]
        for key in keys {
            guard let volumeId = key.split(separator: "/", maxSplits: 1).first.map(String.init),
                  names[volumeId] == nil, let entry = manifest.entry(forVolumeId: volumeId) else { continue }
            names[volumeId] = volumeName(entry)
        }
        return names
    }
}

// MARK: - WorkingCorpusActionCopy

/// The words of the lists' actions (L66): the action names and the subtraction's question. The delete's is
/// `DeleteQuestion.corpora(named:)`, with the other deletes that ask (L174).
///
/// Version history:
///   1.0 — 2026-11-29 (L66): initial implementation
///   1.1 — L174: the delete's question left for `DeleteQuestion`
enum WorkingCorpusActionCopy {

    /// *Combine…*: every document any of the chosen corpora holds, each once.
    static var combine: String {
        String(localized: "corpora.action.combine", defaultValue: "Combine…")
    }

    /// *Documents in Common…*: the documents every chosen corpus holds.
    static var inCommon: String {
        String(localized: "corpora.action.inCommon", defaultValue: "Documents in Common…")
    }

    /// *Subtract…*: one chosen corpus's documents without the other's.
    static var subtract: String {
        String(localized: "corpora.action.subtract", defaultValue: "Subtract…")
    }

    /// The selection's *Delete…*, which asks first.
    static var deleteChosen: String {
        String(localized: "corpora.action.deleteChosen", defaultValue: "Delete…")
    }

    /// What each action makes, said under its name in the menu.
    static var combineHelp: String {
        String(localized: "corpora.action.combine.help",
               defaultValue: "A new corpus of every document the chosen corpora hold, each once")
    }

    /// What *Documents in Common…* makes.
    static var inCommonHelp: String {
        String(localized: "corpora.action.inCommon.help",
               defaultValue: "A new corpus of the documents every chosen corpus holds")
    }

    /// What *Subtract…* makes, and that it takes two.
    static var subtractHelp: String {
        String(localized: "corpora.action.subtract.help",
               defaultValue: "Choose two: a new corpus of one’s documents that the other does not hold.")
    }

    /// The subtraction's question: which corpus keeps its documents.
    static var subtractTitle: String {
        String(localized: "corpora.subtract.title", defaultValue: "Subtract Which?")
    }

    /// The subtraction's message.
    static var subtractMessage: String {
        String(localized: "corpora.subtract.message",
               defaultValue: "The new corpus holds the documents of the first that the second does not hold. Both seeds stay as they are.")
    }

    /// One of the subtraction's two answers: “A” without “B”.
    ///
    /// - Parameters:
    ///   - kept: The corpus whose documents are kept.
    ///   - removed: The corpus whose documents are taken away.
    /// - Returns: The answer.
    static func subtractChoice(keeping kept: String, removing removed: String) -> String {
        String(format: String(localized: "corpora.subtract.choice %@ %@", defaultValue: "“%1$@” without “%2$@”"),
               kept, removed)
    }

    /// The corpus screen's *Save the Chosen as a Corpus…*.
    static var saveChosen: String {
        String(localized: "corpora.part.saveChosen", defaultValue: "Save the Chosen as a Corpus…")
    }

    /// The corpus screen's *Save the Rest as a Corpus…*.
    static var saveRest: String {
        String(localized: "corpora.part.saveRest", defaultValue: "Save the Rest as a Corpus…")
    }

    /// A volume's header on the corpus screen while documents are chosen: every one of its documents chosen at once.
    static var chooseVolume: String {
        String(localized: "corpora.part.chooseVolume", defaultValue: "Choose All")
    }

    /// The same header once every document of the volume is chosen.
    static var unchooseVolume: String {
        String(localized: "corpora.part.unchooseVolume", defaultValue: "Choose None")
    }
}

// MARK: - WorkingCorpusListRequest

/// An action a list of working corpora, or a corpus's screen, has asked for (L66).
///
/// Version history:
///   1.0 — 2026-11-29 (L66): initial implementation
///   1.1 — 2026-12-31 (row L195): a list of citations
struct WorkingCorpusListRequest: Identifiable {

    /// What is asked.
    enum Action {
        /// A new name for the corpus.
        case rename(WorkingCorpus)
        /// The corpora deleted, once the reader confirms (L174, the owner's answer 788): one is named, and several are
        /// counted.
        case delete([WorkingCorpus])
        /// *Combine…* over the corpora.
        case combine([WorkingCorpus])
        /// *Documents in Common…* over the corpora.
        case inCommon([WorkingCorpus])
        /// *Subtract…* over two corpora: the question says which keeps its documents.
        case subtract(WorkingCorpus, WorkingCorpus)
        /// A part of a corpus chosen on its screen, or the rest of it.
        case part(WorkingCorpus, chosen: Set<String>, kept: WorkingCorpusDerivation.PartKept)
        /// *Export Citations*: the corpus's documents as a list of citations, in one kind of file (row L195).
        case exportCitations(WorkingCorpus, CitationList.Format)
    }

    /// The request's identity, so a second request is presented anew.
    let id = UUID()
    /// What is asked.
    let action: Action
}

// MARK: - WorkingCorpusSelectionMenu

/// The actions on the corpora chosen in a list (L66): *Combine…*, *Documents in Common…* and *Subtract…*, which make a
/// new corpus from them, and *Delete…*, which asks first. Each is dimmed until enough are chosen: two for the first two,
/// exactly two for *Subtract…*, and one to delete. What each makes is said under its name: a second text in a menu
/// item's label is its subtitle, beside the `Label`, as Search's selection bar has it (`ResultSelectionBar`); inside the
/// `Label`'s title it is dropped (seen on an iPad under iOS 27.0).
///
/// Version history:
///   1.0 — 2026-11-29 (L66): initial implementation
struct WorkingCorpusSelectionMenu: View {

    /// The corpora chosen, in the list's order.
    let chosen: [WorkingCorpus]
    /// Where the action asked for goes.
    @Binding var request: WorkingCorpusListRequest?

    var body: some View {
        Section {
            Button {
                request = WorkingCorpusListRequest(action: .combine(chosen))
            } label: {
                Label(WorkingCorpusActionCopy.combine, systemImage: "square.on.square")
                Text(WorkingCorpusActionCopy.combineHelp)
            }
            .disabled(chosen.count < 2)
            Button {
                request = WorkingCorpusListRequest(action: .inCommon(chosen))
            } label: {
                Label(WorkingCorpusActionCopy.inCommon, systemImage: "square.on.square.intersection.dashed")
                Text(WorkingCorpusActionCopy.inCommonHelp)
            }
            .disabled(chosen.count < 2)
            Button {
                guard chosen.count == 2 else { return }
                request = WorkingCorpusListRequest(action: .subtract(chosen[0], chosen[1]))
            } label: {
                Label(WorkingCorpusActionCopy.subtract, systemImage: "minus.square")
                Text(WorkingCorpusActionCopy.subtractHelp)
            }
            .disabled(chosen.count != 2)
        }
        Section {
            Button(role: .destructive) {
                request = WorkingCorpusListRequest(action: .delete(chosen))
            } label: {
                Label(WorkingCorpusActionCopy.deleteChosen, systemImage: "trash")
            }
            .disabled(chosen.isEmpty)
        }
    }
}

// MARK: - WorkingCorpusSelectionBar

/// The bar over a list while things are chosen in it (L66): Done, how many are chosen, and the Actions menu, as
/// Search's results take a bar of their own while they are selected (`ResultSelectionBar`). Pinned above the list, so
/// the actions stay in reach however far the list is scrolled, and never folded into the bar's More.
///
/// Version history:
///   1.0 — 2026-11-29 (L66): initial implementation
struct WorkingCorpusSelectionBar<Actions: View>: View {

    /// How many are chosen.
    let count: Int
    /// Leaves choosing.
    let done: () -> Void
    /// The Actions menu's items.
    @ViewBuilder let actions: () -> Actions

    var body: some View {
        HStack(spacing: 8) {
            Button(ResultSelectionCopy.done, action: done)
                .fontWeight(.semibold)
                .accessibilityIdentifier("corpora.selection.done")
            Spacer(minLength: 0)
            Text(ResultSelectionCopy.selected(count))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .accessibilityIdentifier("corpora.selection.count")
            Spacer(minLength: 0)
            Menu {
                actions()
            } label: {
                Text(ResultSelectionCopy.actions)
            }
            .accessibilityIdentifier("corpora.selection.actions")
        }
        .lineLimit(1)
        .padding(.horizontal)
        .padding(.vertical, 8)
        // One row, which cannot wrap, as Search's selection bar is held (#1307).
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .background(.bar)
        .overlay(alignment: .bottom) { Divider() }
    }
}

// MARK: - WorkingCorpusChoiceRow

/// A row while things are chosen on the Mac (L94; D8 of the owner's Mac sitting of 2026-12-03): Browse's list of working
/// corpora and a corpus's documents. A click toggles the row, as *Select* promises, where the List's own selection took a
/// plain click as a new choice of that row alone and only a ⌘-click added one, so the walk's "click two corpora" read
/// *1 selected*. The mark before the row says whether it is chosen, as iPhone and iPad draw it, and VoiceOver hears the
/// row selected.
///
/// On iPhone and iPad the List's own selection, under Edit mode, already toggles a row with a tap.
///
/// Version history:
///   1.0 — 2026-12-03 (L94): initial implementation
struct WorkingCorpusChoiceRow<Content: View>: View {

    /// Whether the row is chosen.
    let isChosen: Bool
    /// Chooses the row, or lets it go.
    let toggle: () -> Void
    /// The row's own texts.
    @ViewBuilder let content: () -> Content

    var body: some View {
        Button(action: toggle) {
            HStack(spacing: 8) {
                Image(systemName: isChosen ? "checkmark.circle.fill" : "circle")
                    .imageScale(.large)
                    .foregroundStyle(isChosen ? Color.accentColor : Color.secondary)
                    .accessibilityHidden(true)
                content()
            }
            // Both modifiers, in this order — the #312 full-row tap-target idiom.
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isChosen ? .isSelected : [])
    }
}

// MARK: - WorkingCorpusSelectButton

/// *Select*, which starts choosing in a list of working corpora or on a corpus's screen (L66), and *Done*, which ends it.
///
/// Version history:
///   1.0 — 2026-11-29 (L66): initial implementation
struct WorkingCorpusSelectButton: View {

    /// Whether things are being chosen.
    @Binding var isSelecting: Bool
    /// Called as choosing ends, to forget what was chosen.
    let onEnd: () -> Void

    var body: some View {
        Button {
            if isSelecting {
                withAnimation { isSelecting = false }
                onEnd()
            } else {
                withAnimation { isSelecting = true }
            }
        } label: {
            Text(isSelecting ? ResultSelectionCopy.done : ResultSelectionCopy.selectToggle)
        }
        .accessibilityIdentifier("corpora.select")
    }
}

// MARK: - Presenting the actions

/// Asks what each action needs and does it (L66): the new name, the delete's question, which corpus a subtraction keeps,
/// and, for a corpus made from others, the save's one question (`View.workingCorpusSave(_:outcome:)`), with the name by
/// rule filled in. A derivation the kit refuses is said in the toast, as Chronology's refusal of a range is.
private struct WorkingCorpusActionsModifier: ViewModifier {

    @Binding var request: WorkingCorpusListRequest?
    /// Called when an action that ends choosing has been asked for: a delete, or a new corpus.
    let onFinished: () -> Void

    @Environment(\.modelContext) private var modelContext
    /// The catalogue, which names the volumes of a part chosen by hand (L94).
    @Environment(AppState.self) private var appState

    /// The save's question, for a corpus made from others.
    @State private var saveRequest: WorkingCorpusSaveRequest?
    /// What the toast says: the save's outcome, or why nothing was saved.
    @State private var outcome: String?
    /// The list of citations being written.
    @State private var citations: CitationExportRequest?
    /// The names typed into the rename's field, by corpus: the field reads the corpus's name until it is edited, so it
    /// holds that name as the question opens.
    @State private var typedNames: [UUID: String] = [:]
    /// What a delete asks, and of which corpora, written as it is asked: while the question is up an import can delete one
    /// of them, whose record is not read again (L174).
    @State private var deletion: (question: DeleteQuestion, ids: [UUID])?
    /// The ids of the corpora in the store, live, so that a question about corpora that have all gone closes.
    @Query private var stored: [WorkingCorpus]

    func body(content: Content) -> some View {
        content
            .alert(String(localized: "corpora.rename.title", defaultValue: "Rename Corpus"),
                   isPresented: isAsking { if case .rename = $0 { true } else { false } },
                   presenting: renaming) { corpus in
                TextField(String(localized: "corpora.rename.placeholder", defaultValue: "Name"),
                          text: Binding(get: { typedNames[corpus.id] ?? corpus.name },
                                        set: { typedNames[corpus.id] = $0 }))
                Button(String(localized: "common.cancel", defaultValue: "Cancel"), role: .cancel) {}
                Button(String(localized: "common.save", defaultValue: "Save")) { rename(corpus) }
            }
            .alert(deletion?.question.title ?? "",
                   isPresented: isAsking { if case .delete = $0 { deletion != nil } else { false } }) {
                Button(String(localized: "common.delete", defaultValue: "Delete"), role: .destructive) {
                    delete(deletion?.ids ?? [])
                }
                Button(String(localized: "common.cancel", defaultValue: "Cancel"), role: .cancel) {}
            } message: {
                Text(deletion?.question.message ?? "")
            }
            .onChange(of: stored.map(\.id)) { _, ids in
                guard case .delete? = request?.action, let asked = deletion?.ids, Set(ids).isDisjoint(with: asked) else { return }
                request = nil
            }
            .alert(WorkingCorpusActionCopy.subtractTitle,
                   isPresented: isAsking { if case .subtract = $0 { true } else { false } },
                   presenting: subtracting) { pair in
                let (first, second) = pair
                Button(WorkingCorpusActionCopy.subtractChoice(keeping: CorporaAxis.displayName(first),
                                                              removing: CorporaAxis.displayName(second))) {
                    derive(WorkingCorpusDerivation.subtract(WorkingCorpusSource(second), from: WorkingCorpusSource(first),
                                                            stamp: stamp))
                }
                Button(WorkingCorpusActionCopy.subtractChoice(keeping: CorporaAxis.displayName(second),
                                                              removing: CorporaAxis.displayName(first))) {
                    derive(WorkingCorpusDerivation.subtract(WorkingCorpusSource(first), from: WorkingCorpusSource(second),
                                                            stamp: stamp))
                }
                Button(String(localized: "common.cancel", defaultValue: "Cancel"), role: .cancel) {}
            } message: { _ in
                Text(WorkingCorpusActionCopy.subtractMessage)
            }
            .workingCorpusSave($saveRequest, outcome: $outcome)
            .exportsCitations($citations)
            .transientToast($outcome)
            .onChange(of: request?.id) { act() }
    }

    // MARK: What is asked

    /// A binding that is true while `request` asks the question `matches` names, and clears it when the question closes.
    private func isAsking(_ matches: @escaping (WorkingCorpusListRequest.Action) -> Bool) -> Binding<Bool> {
        Binding(get: { request.map { matches($0.action) } ?? false },
                set: { if !$0 { request = nil } })
    }

    /// The corpus a rename renames.
    private var renaming: WorkingCorpus? {
        if case .rename(let corpus)? = request?.action { return corpus }
        return nil
    }

    /// The two corpora a subtraction's question names.
    private var subtracting: (WorkingCorpus, WorkingCorpus)? {
        if case .subtract(let first, let second)? = request?.action { return (first, second) }
        return nil
    }

    /// The new corpus's stamp, as every capture's name carries it.
    private var stamp: String { WorkingCorpusCapture.stamp(for: Date()) }

    /// Does what needs no question, and readies what does.
    private func act() {
        guard let request else { return }
        switch request.action {
        case .rename(let corpus):
            typedNames[corpus.id] = nil
        case .delete(let corpora):
            deletion = (.corpora(named: corpora.map(CorporaAxis.displayName)), corpora.map(\.id))
        case .subtract:
            break
        case .combine(let corpora):
            derive(WorkingCorpusDerivation.combine(corpora.map(WorkingCorpusSource.init), stamp: stamp))
        case .inCommon(let corpora):
            derive(WorkingCorpusDerivation.inCommon(corpora.map(WorkingCorpusSource.init), stamp: stamp))
        case .part(let corpus, let chosen, let kept):
            // L94 (D9): the volumes chosen whole are named as a reader cites them, not by their ids.
            derive(WorkingCorpusDerivation.part(
                of: WorkingCorpusSource(corpus), chosenKeys: chosen, kept: kept, stamp: stamp,
                volumeNames: WorkingCorpusDerivation.volumeNames(ofKeys: chosen, in: appState.manifestStore)))
        case .exportCitations(let corpus, let format):
            self.request = nil
            citations = CitationExportRequest(corpus: WorkingCorpusSource(corpus), format: format)
        }
    }

    // MARK: Doing it

    /// Saves the new name through the model's method, which stamps `lastModified`, the field CloudKit's
    /// last-writer-wins resolves on.
    private func rename(_ corpus: WorkingCorpus) {
        let trimmed = (typedNames[corpus.id] ?? corpus.name).trimmingCharacters(in: .whitespacesAndNewlines)
        typedNames[corpus.id] = nil
        if !trimmed.isEmpty { corpus.rename(to: trimmed) }
        try? modelContext.save()
        request = nil
    }

    /// Deletes the corpora with `ids` that are still in the store. A delete syncs, and removes each from every device; a
    /// corpus made from one stays, since it holds its own keys and names its sources in words.
    private func delete(_ ids: [UUID]) {
        for corpus in stored where ids.contains(corpus.id) { modelContext.delete(corpus) }
        try? modelContext.save()
        request = nil
        onFinished()
    }

    /// Asks the save's question for the corpus the kit makes, with its name by rule filled in, or says why it makes none.
    private func derive(_ derivation: WorkingCorpusDerivation.Outcome) {
        request = nil
        onFinished()
        switch derivation {
        case .saves(let capture, let notes):
            saveRequest = WorkingCorpusSaveRequest(capture: capture, notes: notes, asksForName: true)
        default:
            outcome = derivation.refusal()
        }
        #if DEBUG
        print("[WorkingCorpusActions] Derived: \(derivation.capture.map { "\($0.documentKeys.count) keys" } ?? "refused")")
        #endif
    }
}

extension View {

    /// Presents the actions a list of working corpora, or a corpus's screen, asks for through `request` (L66): a new
    /// name, a delete, which corpus a subtraction keeps, and the save of a new corpus made from others, with what it
    /// holds said before it and what the save did said after it.
    ///
    /// - Parameters:
    ///   - request: The action asked for; the list sets it, and the questions clear it.
    ///   - onFinished: Called when a delete or a new corpus has been asked for, so the list can end its choosing.
    /// - Returns: The view, with the questions.
    func workingCorpusActions(_ request: Binding<WorkingCorpusListRequest?>,
                              onFinished: @escaping () -> Void = {}) -> some View {
        modifier(WorkingCorpusActionsModifier(request: request, onFinished: onFinished))
    }
}
