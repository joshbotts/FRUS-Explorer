// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import SwiftData
#if os(macOS)
import AppKit
#endif

// The collection's settings in two steps (L44; the Collections design's §4.3 and §5.2, decision 153): *Documents*, how
// each document is presented, then *Apparatus*, what is added around the documents. The settings open on ten controls
// (a row for each step, the title page's five fields, *Citation style*, *Wording* and the linked saved search), and
// since L48 on the page's two as well (*Between documents*, *Page numbers in Word*) and since L193 on *Number the
// documents*, thirteen in all, and each step holds its templates
// and, under them, its own controls. The views here are placed by the iPhone's pushed
// Collection settings, the iPad's settings sheet and the Mac's ⚙ popover; the Mac's New Collection form takes the two
// steps as menus (`CollectionDocumentsMenu`, `CollectionApparatusMenu`).
//
// Version history of the file, which held `CollectionCompositionRows` and `CollectionAttributesRows` until L44:
//   1.0 — Collections rework Phase 1a: composition moved out of the ephemeral export sheet
//   1.1 — extracted from CollectionEditorView.swift (Session 2026-07-02, Collections Authoring Phase 1)
//   1.2 — Authoring Phase 5: the footnote tri-state picker replaced by two toggles bound
//          to `effectiveIncludeFootnotes`/`effectiveIncludeSourceNote`
//   1.3 — Composer redesign Phase 1: three labeled `Section`s (Document content / Your annotations / Analysis &
//          apparatus)
//   1.4 — 2026-11-18 (L25, decision 139): six templates in place of four
//   1.5 — L43: the collection's own facts, each a plain control that L44 then trims
//   1.6 — L58: the Note on the Text's line in Analysis & apparatus
//   2.0 — L44: the two steps. `CollectionCompositionRows`, whose one tap overwrote eight settings with no line and no
//          way back, is step 1 (`CollectionDocumentsStep`) and step 2 (`CollectionApparatusStep`) behind their rows
//          (`CollectionSettingsSteps`); `CollectionAttributesRows`, which put the collection's description, subtitle,
//          author line and three switches in a section's sheet under other names, is gone with that sheet's copy of
//          them; the template cards' type follows the reader's text size and goes to one column at the accessibility
//          sizes (#2006); the cards are a grid of two in the iPad's sheet as on the Mac (`collectionTemplatesInGrid`)
//   2.1 — L48: the page's two choices a collection keeps, *Between documents* and *Page numbers in Word*
//          (`CollectionPageRows`), in a section of their own under *Citations & wording*
//   2.2 — L47: the templates the reader saves (decisions 164 and 195): step 1's *Your Templates*, with *Save as
//          Template…*, each saved template's card chosen as one of the six is and renamed and deleted from its menu,
//          each change said in view with *Undo*; step 1's row names a saved template in force, and the Mac's New
//          Collection menu lists them
//   2.3 — L92: every control of the settings is a stop the Mac's ⚙ popover brings into view when the keyboard moves
//          focus to it (`CollectionSettingsFocusFollower`, `collectionSettingsStop(_:)`); *Wording*'s fields draw no
//          label of their own in the popover, where each read its word three times
//   2.4 — L173: a change line can say that nothing changed, with no *Undo* (`CollectionChangeLine.onUndo`)
//   2.5 — L191 (#2426): step 2 opens at the switch of what the reader pointed at in the preview, a list the app makes, the
//          project's lines, the query log or the colophon (`CollectionApparatusPart`): in place in the Mac's ⚙ popover, and
//          as a screen of the iPad's sheet (`CollectionStepScreen.revealing`)
//   2.6 — L193: *Number the documents*, under *Citation style* (`CollectionCitationsRows`), and while it's on *Wording*'s
//          two fields for the words before a number

// MARK: - collectionTemplatesInGrid

extension EnvironmentValues {
    /// Whether step 1 draws its templates as the design's grid of two (§5.4: on the iPad as on the Mac), set by an
    /// editor of regular width where it shows the settings in a sheet. The sheet's own size class is compact on the
    /// iPad, so the step cannot read the grid from it (L44).
    @Entry var collectionTemplatesInGrid: Bool = false
}

// MARK: - CollectionSettingsPresentation

/// How the collection's settings open their two steps, *Wording*, and a setting's list of the rows that set their own
/// (L44; the design's §5.4).
enum CollectionSettingsPresentation {
    /// Each opens as a screen pushed in the settings' own stack: the iPhone's pushed Collection settings and the iPad's
    /// settings sheet.
    case pushed
    /// Each opens in place, under its row: the Mac's ⚙ popover, which has no stack to push in.
    case inPlace
}

// MARK: - CollectionSettingsHost

/// What the collection's settings need of the editor that shows them (L44): a row's name, its way of changing the
/// apparatus rows through its own outline, which it keeps in step with its rows (#1416), and the three export switches
/// it commits as it commits its other fields (#1415). The settings read the rows themselves, from the model
/// (`CollectionApparatusRows.liveOutline`), so a step pushed in a stack reads them live.
struct CollectionSettingsHost {
    /// A row's name in the list of the rows that set their own: a section's heading, a document's title or heading.
    var name: (CollectionEntry) -> String
    /// Applies a whole apparatus through the host's entry management, renumbers and saves, and returns what *Undo*
    /// needs (`CollectionApparatusRows.apply`).
    var applyApparatus: (CollectionApparatusSettings) -> CollectionApparatusRows.Undo
    /// Puts an apparatus change back (`CollectionApparatusRows.undo`), renumbers and saves.
    var undoApparatus: (CollectionApparatusRows.Undo) -> Void
    /// *Include colophon*, under step 2 (decision 170), committed by the host.
    var colophon: Binding<Bool>
    /// *Stamp active project on export*, under step 2.
    var projectStamp: Binding<Bool>
    /// *Append the query log*, under step 2.
    var queryLog: Binding<Bool>
}

// MARK: - Keyboard focus in the Mac's ⚙ popover (L92)

/// What brings a control of the Mac's ⚙ Collection popover into view when the keyboard moves focus to it (L92; the Mac
/// sitting of 2026-12-03, C3): the popover's scroll reader, and whether the scroll moves or jumps. The popover puts one
/// in its form's environment (`CollectionSettingsFocusFollow`). Nothing else that shows the collection's settings does,
/// so there their controls' stops (`collectionSettingsStop(_:)`) change nothing.
///
/// **Why.** With Keyboard navigation on, the popover's `Form` leaves the control Tab moves to out of sight. Walked in a
/// check copy of `v2` at `19b1a665`, an AX reader logging each stop: Tab left *Wording*'s row below the popover's edge,
/// then *Page numbers in Word*; with *Wording* open, *Persons Index*, *Documents Cited, Not Included* and *Archival
/// Files Cited* too, 5 of 24 stops. The sitting saw *Research Note* and *Link to Saved Search…* out of sight as well.
/// The Form scrolls to a text field a stop late, and to a button or a switch not at all. L87, which made *Wording*'s
/// fields rows of the Form, measured Tab between text fields in a scratch app with Keyboard navigation off.
///
/// **Only a key moves the popover.** It follows focus that a key moved (Tab, Shift-Tab, Control-Tab), read from the
/// event being handled. A click needs no scroll, since what it lands on is in view. And the popover opened by a click
/// in the preview (L84) centres the part's field and focuses it itself, which a scroll to AppKit's first field, the
/// name, would undo.
struct CollectionSettingsFocusFollower {
    /// The popover's scroll reader.
    let proxy: ScrollViewProxy
    /// Whether the scroll moves, which it does unless the reader reduces motion.
    let animates: Bool

    /// Scrolls the view whose `id` is `id` into view, the least distance it takes, when a key moved focus to it: a
    /// turn of the main actor later, so that it is the last scroll the move makes, after the Form's own. The event
    /// read is the key's going down or, where SwiftUI applies the move after the keys are released, the key's coming
    /// up or Shift's (Shift-Tab). No click is any of the three.
    @MainActor func bringIntoView(_ id: AnyHashable) {
        #if os(macOS)
        guard let event = NSApp.currentEvent?.type, [.keyDown, .keyUp, .flagsChanged].contains(event) else { return }
        #endif
        let proxy = proxy
        let animates = animates
        Task { @MainActor in
            if animates {
                withAnimation(.easeInOut(duration: 0.15)) { proxy.scrollTo(id) }
            } else {
                proxy.scrollTo(id)
            }
        }
    }
}

extension EnvironmentValues {
    /// The Mac's ⚙ popover's follower of keyboard focus (L92), or `nil` wherever else the collection's settings show.
    @Entry var collectionSettingsFocusFollower: CollectionSettingsFocusFollower? = nil
}

/// Puts the ⚙ popover's follower of keyboard focus in its form's environment, over the popover's scroll reader (L92).
struct CollectionSettingsFocusFollow: ViewModifier {
    /// The popover's scroll reader.
    let proxy: ScrollViewProxy

    /// Whether the reader reduces motion, which makes the scroll a jump.
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// `content`, whose controls' stops bring them into view as focus lands on them.
    func body(content: Content) -> some View {
        content.environment(\.collectionSettingsFocusFollower,
                            CollectionSettingsFocusFollower(proxy: proxy, animates: !reduceMotion))
    }
}

/// A control of the collection's settings that keyboard focus can land on, which the Mac's ⚙ popover scrolls into view
/// when the keyboard moves focus to it (L92): the control's own focus, and its `id`, unique in the popover. A Mac `Form`
/// draws the second of two rows with one `id` as the first (L73), so each stop names its control: by its accessibility
/// identifier where it has one, and with the row's own id in a list. Where the settings show anywhere else, the iPhone's
/// pushed screen and the iPad's sheet among them, there is no follower and the control is left as it was.
struct CollectionSettingsStop: ViewModifier {
    /// The control's `id`, unique in the popover.
    let id: String
    /// Whether the control has its `id` outside the popover too: a switch of step 2's, which the iPad's screen of the step
    /// brings into view when the reader points at what it prints (L191), or *Number the documents* (L193).
    var keepsID = false

    /// The popover's follower of keyboard focus, or `nil` outside the popover.
    @Environment(\.collectionSettingsFocusFollower) private var follower
    /// Whether the control has keyboard focus.
    @FocusState private var focused: Bool

    /// `content`, brought into view when the keyboard moves focus to it, in the popover.
    func body(content: Content) -> some View {
        if let follower {
            content
                .focused($focused)
                .id(id)
                .onChange(of: focused) { _, now in
                    if now { follower.bringIntoView(id) }
                }
        } else if keepsID {
            content.id(id)
        } else {
            content
        }
    }
}

/// A stop of the collection's settings whose control already binds a focus of its own (L92), which this follows: a
/// second binding on one control is not one SwiftUI is asked to keep.
struct CollectionSettingsFocusedStop: ViewModifier {
    /// The control's `id`, unique in the popover.
    let id: String
    /// Whether the control has keyboard focus, as its own binding says.
    let focused: Bool

    /// The popover's follower of keyboard focus, or `nil` outside the popover.
    @Environment(\.collectionSettingsFocusFollower) private var follower

    /// `content`, brought into view when the keyboard moves focus to it, in the popover.
    func body(content: Content) -> some View {
        if let follower {
            content
                .id(id)
                .onChange(of: focused) { _, now in
                    if now { follower.bringIntoView(id) }
                }
        } else {
            content
        }
    }
}

/// The Note's or the Introduction's editor in the Mac's ⚙ popover as a stop (L92): its text view is AppKit's, which
/// SwiftUI's focus does not reach, so the editor says itself when focus lands in its text or on its formatting bar
/// (`RichTextFocusLanding`), and the popover brings its part's field into view, which carries the part as its `id`
/// (L84).
struct CollectionSettingsEditorStop: ViewModifier {
    /// The editor's part: the note or the introduction.
    let part: CollectionFrontMatterPart

    /// The popover's follower of keyboard focus, or `nil` outside the popover.
    @Environment(\.collectionSettingsFocusFollower) private var follower

    /// `content`, whose editor says where focus landed.
    func body(content: Content) -> some View {
        content.environment(\.richTextFocusLanding,
                            follower.map { RichTextFocusLanding(follower: $0, id: AnyHashable(part)) })
    }
}

extension View {
    /// Marks this control as a stop the Mac's ⚙ popover brings into view when the keyboard moves focus to it (L92),
    /// under `id`, unique in the popover. `keepsID` where pointing in the preview brings it into view on the iPad too (L193).
    func collectionSettingsStop(_ id: String, keepsID: Bool = false) -> some View {
        modifier(CollectionSettingsStop(id: id, keepsID: keepsID))
    }

    /// Marks this switch of step 2's as the control of `part` (L191), which a click on the part in the preview brings into
    /// view: its accessibility identifier, a stop of the Mac's ⚙ popover, and its `id` on every device.
    func collectionApparatusControl(_ part: CollectionApparatusPart) -> some View {
        let id = CollectionApparatusStep.controlID(for: part)
        return accessibilityIdentifier(id).modifier(CollectionSettingsStop(id: id, keepsID: true))
    }

    /// Marks this control, which binds a focus of its own, as a stop the Mac's ⚙ popover brings into view when the
    /// keyboard moves focus to it (L92): `focused` is what its own binding says.
    func collectionSettingsStop(_ id: String, focused: Bool) -> some View {
        modifier(CollectionSettingsFocusedStop(id: id, focused: focused))
    }
}

// MARK: - CollectionSettingsSteps

/// The two step rows of the collection's settings (L44; the design's §5.2): *1 · Documents*, which says what is set
/// (*Like Full text as printed · 2 differ*), and *2 · Apparatus*, which lists what is added. Pushed, each row opens its
/// step as a screen; in place, under the rows.
///
/// **Step 2's row is two controls** (the third review's J30): the row, which opens step 2, and under it, where the
/// documents are a template's and the collection lacks some of its suggested set, a button that adds that set and
/// names every block it adds (J14). The tap only adds, so it takes away nothing the author placed; its line and *Undo*
/// then stand where the button stood, which is where the change shows: the row above lists what is added. VoiceOver
/// reads the row and the button as two elements, and a keyboard reaches each in turn.
///
/// Version history:
///   1.0 — L44: initial implementation
///   1.1 — L92: the rows and the button are stops the Mac's ⚙ popover brings into view as the keyboard reaches them
///   1.2 — L191 (#2426): in place, step 2 opens when a click in the preview reveals something that it prints
///   1.3 — L192 (#2409): the two steps read the collection's rows when one of them changes, and not at each letter typed
///          in the settings beside them (`KeptReading`)
///   1.4 — 2026-12-31 (row L201, #2428): a step's row is the link itself, so that VoiceOver can press it, and so is a
///          template's card. Each had an element in its place that did nothing
struct CollectionSettingsSteps: View {
    /// The collection whose settings these are.
    @Bindable var collection: Collection
    /// The editor showing them.
    let host: CollectionSettingsHost
    /// How the steps open.
    let presentation: CollectionSettingsPresentation
    /// In place: the part pointed at in the preview, which opens step 2 where that step prints it (L191). Read through a
    /// binding, live, for the reason ``CollectionSettingsRevealScroll`` gives.
    var reveal: Binding<CollectionSettingsReveal?> = .constant(nil)

    /// The step open in place, on the Mac.
    @State private var openStep: Step?
    /// The one tap's *Undo*, while the screen that took it is open.
    @State private var offerUndo: CollectionApparatusRows.Undo?
    /// The templates the reader saved (L47), every stored copy: step 1's row names one in force.
    @Query private var templateCopies: [CollectionTemplate]
    /// Step 2's state, read from the outline again when a row changes and not at each letter typed beside it (L192).
    @State private var keptApparatus = KeptReading<CollectionApparatusSettings>()

    /// One of the two steps.
    enum Step {
        /// Step 1, Documents.
        case documents
        /// Step 2, Apparatus.
        case apparatus
    }

    var body: some View {
        let documents = CollectionSavedTemplates.summary(
            of: collection.documentSettings,
            saved: CollectionTemplate.oneCopyEach(templateCopies).map(\.savedTemplate))
        let apparatus = keptApparatus.value(of: [collection]) { CollectionApparatusRows.settings(of: collection) }
        Section {
            stepRow(.documents, number: 1, title: CollectionSettingsSteps.documentsTitle,
                    value: documents, identifier: "collection.settings.documents.row")
            stepRow(.apparatus, number: 2, title: CollectionSettingsSteps.apparatusTitle,
                    value: apparatus.summary, identifier: "collection.settings.apparatus.row")
                .onChange(of: reveal.wrappedValue, initial: true) { _, reveal in
                    if presentation == .inPlace, reveal?.apparatus != nil { openStep = .apparatus }
                }
            if let offerUndo {
                CollectionChangeLine(sentence: offerUndo.change.sentence, identifier: "collection.settings.offer.change") {
                    host.undoApparatus(offerUndo)
                    self.offerUndo = nil
                }
            } else if let offer = CollectionApparatusSettings.offer(documents: collection.documentSettings,
                                                                    apparatus: apparatus) {
                Button {
                    offerUndo = host.applyApparatus(offer.adding)
                } label: {
                    Label(CollectionApparatusChange(from: apparatus, to: offer.adding).addLabel,
                          systemImage: "plus.circle")
                }
                .accessibilityHint(String(format: String(localized: "collection.settings.offer.hint %@",
                                                         defaultValue: "Suggested for %@. Adds and removes nothing else."),
                                          offer.preset.displayName))
                .accessibilityIdentifier("collection.settings.offer")
                .collectionSettingsStop("collection.settings.offer")
            }
        } header: {
            Text(String(localized: "collection.settings.steps.header", defaultValue: "Template"))
        } footer: {
            Text(String(localized: "collection.settings.steps.footer",
                        defaultValue: "Choose how each document is presented, then what is added around the documents. Each step can be opened by itself."))
        }
        if presentation == .inPlace, let openStep {
            switch openStep {
            case .documents:
                CollectionDocumentsStep(collection: collection, host: host, presentation: .inPlace,
                                        onNext: { self.openStep = .apparatus })
            case .apparatus:
                CollectionApparatusStep(collection: collection, host: host, presentation: .inPlace, reveal: reveal)
            }
        }
    }

    /// The step's name: *Documents*.
    static var documentsTitle: String {
        String(localized: "collection.settings.documents", defaultValue: "Documents")
    }

    /// The step's name: *Apparatus*, the editor's own word for its blocks' menu (the design's §4.6).
    nonisolated static var apparatusTitle: String {
        String(localized: "collection.settings.apparatus", defaultValue: "Apparatus")
    }

    /// One step's row: its number and name over what it holds. Pushed, a link to the step's screen; in place, a button
    /// that opens the step under the rows, and closes it.
    @ViewBuilder
    private func stepRow(_ step: Step, number: Int, title: String, value: String, identifier: String) -> some View {
        let label = VStack(alignment: .leading, spacing: 2) {
            Text(String(format: String(localized: "collection.settings.step %lld %@", defaultValue: "%lld · %@"),
                        Int64(number), title))
            Text(value)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        switch presentation {
        case .pushed:
            NavigationLink {
                stepScreen(step)
            } label: {
                label
            }
            // The link itself, by a name of its own: an element put in its place has no press for VoiceOver to do (L201, #2428).
            .accessibilityLabel(String(format: String(localized: "collection.settings.step.accessibility %lld %@",
                                                      defaultValue: "Step %lld, %@"), Int64(number), title))
            .accessibilityValue(value)
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier(identifier)
        case .inPlace:
            Button {
                openStep = openStep == step ? nil : step
            } label: {
                HStack {
                    label
                    Spacer(minLength: 8)
                    Image(systemName: openStep == step ? "chevron.down" : "chevron.right")
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(format: String(localized: "collection.settings.step.accessibility %lld %@",
                                                      defaultValue: "Step %lld, %@"), Int64(number), title))
            .accessibilityValue(value)
            .accessibilityAddTraits(openStep == step ? [.isButton, .isSelected] : .isButton)
            .accessibilityIdentifier(identifier)
            .collectionSettingsStop(identifier)
        }
    }

    /// A step's pushed screen.
    @ViewBuilder
    private func stepScreen(_ step: Step) -> some View {
        switch step {
        case .documents:
            CollectionStepScreen(title: Self.documentsTitle) { scroll in
                CollectionDocumentsStep(collection: collection, host: host, presentation: .pushed, scroll: scroll)
            }
        case .apparatus:
            CollectionStepScreen(title: Self.apparatusTitle) { scroll in
                CollectionApparatusStep(collection: collection, host: host, presentation: .pushed, scroll: scroll)
            }
        }
    }
}

// MARK: - CollectionStepScreen

/// A step's screen, pushed in the settings' own stack (L44): its sections in a `Form` that can bring a line into view,
/// so that the line a choice writes, and its *Undo*, are in view where the choice was made at every text size (the
/// third review's J17). Since L191 it can open with one of its controls in view, the switch of what the reader pointed at
/// in the iPad's preview.
struct CollectionStepScreen<Content: View>: View {
    /// The screen's title: the step's name.
    let title: String
    /// The `id` of a control to bring into view as the screen opens (L191), or `nil`.
    var revealing: String? = nil
    /// The step's sections, handed the call that brings a row into view by its id.
    @ViewBuilder let content: (_ scroll: @escaping (String) -> Void) -> Content

    var body: some View {
        ScrollViewReader { proxy in
            Form {
                content { id in
                    // A turn later, so the row the choice adds is in the list to scroll to.
                    Task { @MainActor in withAnimation { proxy.scrollTo(id) } }
                }
            }
            .formStyle(.grouped)
            .onChange(of: revealing, initial: true) { _, id in
                guard let id else { return }
                // With no motion: the screen is sliding in, and opens at the switch.
                Task { @MainActor in proxy.scrollTo(id, anchor: .center) }
            }
        }
        .navigationTitle(title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

// MARK: - CollectionChangeLine

/// The line a choice writes where it was made, and its *Undo* (L44; the design's §4.3): what changed, old to new, for as
/// long as the screen is open. VoiceOver says it when it appears, and *Undo* is the element after it (the design's §9).
/// Since L173 a *Sort by Date* writes one at the top of the collection's list (`CollectionDateSortLine`), and on iPhone
/// and iPad a touch on the sentence leaves the change as it is.
struct CollectionChangeLine: View {
    /// What changed.
    let sentence: String
    /// The line's identifier, for the UI suites.
    let identifier: String
    /// Puts the change back, or `nil` where the line says that nothing changed.
    let onUndo: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(sentence)
                .font(.callout)
                .fixedSize(horizontal: false, vertical: true)
                #if os(iOS)
                // iOS gives a button the touches that land near it, and a sentence of one line is that near to *Undo*:
                // so the sentence takes its own, and does nothing with them (L173).
                .contentShape(Rectangle())
                .gesture(TapGesture())
                .accessibilityRespondsToUserInteraction(false)
                #endif
                .accessibilityIdentifier(identifier)
            if let onUndo {
                Button(String(localized: "collection.settings.undo", defaultValue: "Undo"),
                       systemImage: "arrow.uturn.backward", action: onUndo)
                    #if os(iOS)
                    // In a list a button with no style of its own answers for its whole row, the sentence too (L173).
                    .buttonStyle(.borderless)
                    #endif
                    .accessibilityIdentifier("\(identifier).undo")
                    .collectionSettingsStop("\(identifier).undo")
            }
        }
        .padding(.vertical, 2)
        .onAppear { AccessibilityNotification.Announcement(sentence).post() }
        .onChange(of: sentence) { _, new in AccessibilityNotification.Announcement(new).post() }
    }
}

// MARK: - CollectionDocumentsStep

/// Step 1, *Documents* (L44; the design's §4.3): the six document templates and, under them, the seven settings a
/// template sets and the summary prompt, with *See also*, which no template sets. Choosing a template writes the seven,
/// in view, and a line under the card says what changed, with *Undo*. A setting a section or a document sets for itself
/// says how many do, and the count opens the list of them, with *Clear*. It ends with *Next: Apparatus*.
///
/// The templates are a grid of two on the iPad and the Mac and rows on the iPhone, each card with its line (the design's
/// §5.4): a grid where the editor is of regular width (`collectionTemplatesInGrid`, since the iPad's sheet is compact
/// itself), and one column at the accessibility sizes, whose type follows the reader's text size (#2006).
///
/// **Your Templates** (L47; decisions 164 and 195): the templates the reader saved, each a card that is chosen as one
/// of the six is and holds step 1's seven alone, and *Save as Template…*, which keeps the collection's seven under a
/// name typed in place. A saved card's menu, and VoiceOver's actions, rename it in place and delete it. A save and a
/// delete each say what they did, with *Undo*, where they were made; a delete changes no collection, since a
/// collection never records which template set it. Saving is refused, and says why, where a template already has the
/// seven (`CollectionSavedTemplates.saveRefusal`), since two would be drawn chosen. The name is typed in the step and
/// not in an alert, so the iPhone's screen, the iPad's sheet and the Mac's popover take it alike.
///
/// Version history:
///   1.0 — L44: initial implementation, from `CollectionCompositionRows`' preset grid and its first two sections
///   1.1 — L47: *Your Templates*
///   1.2 — L92: each control is a stop the Mac's ⚙ popover brings into view as the keyboard reaches it
struct CollectionDocumentsStep: View {
    /// The collection whose settings these are.
    @Bindable var collection: Collection
    /// The editor showing them.
    let host: CollectionSettingsHost
    /// How *Next: Apparatus* and the counts' lists open.
    let presentation: CollectionSettingsPresentation
    /// In place: opens step 2 under the rows.
    var onNext: (() -> Void)? = nil
    /// Pushed: brings a row into view by its id.
    var scroll: ((String) -> Void)? = nil

    @Query(sort: \SummarizationPrompt.createdAt) private var allPrompts: [SummarizationPrompt]
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.collectionTemplatesInGrid) private var templatesInGrid
    #if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    #endif

    /// The last template chosen while the screen is open, and the fields before it, for the line and *Undo*.
    @State private var lastChoice: Choice?
    /// In place: the setting whose list of the rows that set their own is open.
    @State private var openOwnList: CollectionSetting?
    /// The templates the reader saved (L47), every stored copy (``savedTemplates`` reads one of each).
    @Query private var templateCopies: [CollectionTemplate]
    /// The name being typed for a new template or a renamed one, while its field is open (L47).
    @State private var nameEditor: NameEditor?
    /// The field's text.
    @State private var draftName = ""
    /// Whether the name field has the keyboard's focus.
    @FocusState private var nameFieldFocused: Bool
    /// The last save or delete of a template while the screen is open, for its line and *Undo* (L47).
    @State private var lastTemplateChange: TemplateChange?
    /// The rows that set each setting for themselves, read again when a row changes (L192).
    @State private var keptRows = KeptReading<CollectionOwnSettings.Reading>()

    /// The rows that set each setting for themselves.
    private var ownRows: CollectionOwnSettings.Reading {
        keptRows.value(of: [collection]) { CollectionOwnSettings.Reading(of: collection) }
    }

    /// A template chosen, and what it changed.
    private struct Choice {
        /// The template: one of the six, or a saved one.
        let template: ChosenTemplate
        /// The stored fields before it, which *Undo* writes back.
        let before: Collection.DocumentFields
        /// What changed.
        let sentence: String
    }

    /// Which template a choice was (L47): the line goes under its card.
    private enum ChosenTemplate: Equatable {
        /// One of the six.
        case preset(CollectionPreset)
        /// A saved template, by its id.
        case saved(UUID)
    }

    /// What the name field is for (L47).
    private enum NameEditor: Equatable {
        /// A new template of the collection's seven.
        case new
        /// A saved template's new name.
        case rename(id: UUID, name: String)
    }

    /// A save or a delete of a template, and how *Undo* puts it back (L47).
    private struct TemplateChange {
        /// What it did.
        let sentence: String
        /// Puts it back.
        let undo: () -> Void
    }

    /// The id of the line a choice writes, which the screen brings into view.
    static let changeLineID = "collection.documents.change"
    /// The id of the line a save or a delete of a template writes (L47).
    static let templateChangeLineID = "collection.savedTemplate.change"

    var body: some View {
        let settings = collection.documentSettings
        let state = CollectionDocumentsState(settings)
        let saved = savedTemplates
        let savedInForce = Set(CollectionSavedTemplates.inForce(settings, among: saved).map(\.id))
        Section {
            ForEach(Array(templateRows.enumerated()), id: \.offset) { _, row in
                HStack(alignment: .top, spacing: 8) {
                    ForEach(row) { preset in
                        CollectionTemplateCard(preset: preset, isInForce: state == .template(preset)) {
                            choose(preset)
                        }
                        .collectionSettingsStop("collection.template.\(preset.rawValue)")
                    }
                    if row.count < columns {
                        Color.clear.frame(maxWidth: .infinity)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .listRowInsets(EdgeInsets(top: 4, leading: 12, bottom: 4, trailing: 12))
                .listRowSeparator(.hidden)
                if let lastChoice, case .preset(let preset) = lastChoice.template, row.contains(preset) {
                    changeLine(lastChoice)
                }
            }
            if lastChoice == nil, savedInForce.isEmpty, let line = state.differencesSentence(settings) {
                Text(line)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("collection.documents.differences")
            }
        } header: {
            Text(String(localized: "collection.documents.templates.header", defaultValue: "Templates"))
        } footer: {
            Text(String(localized: "collection.documents.templates.footer",
                        defaultValue: "A template sets the seven settings below and nothing else: not the apparatus, nor what a section or a document sets for itself."))
        }

        savedTemplatesSection(settings: settings, saved: saved, inForce: savedInForce)

        Section {
            Picker(CollectionSetting.opening.displayName, selection: opening) {
                ForEach([CollectionDocumentPlan.Opening.volumeHeading, .citation], id: \.self) {
                    Text(CollectionDocumentSettings.openingName($0)).tag($0)
                }
            }
            .accessibilityIdentifier("composition.opening.picker")
            .collectionSettingsStop("composition.opening.picker")

            Picker(CollectionSetting.bodyDepth.displayName, selection: bodyDepth) {
                ForEach(bodyDepthOptions) { Text($0.displayName).tag($0) }
            }
            .collectionSettingsStop("composition.bodyDepth.picker")
            ownCount(.bodyDepth)

            // Shown too where a section or a document alone prints a summary, which follows this prompt unless it sets its
            // own (L174, the owner's answer 813): the sentence about a prompt that's gone sends the reader here.
            if ownRows.printsASummary {
                Picker(CollectionSetting.summaryPrompt.displayName,
                       selection: Binding(get: { collection.summaryPromptId },
                                          set: { collection.summaryPromptId = $0 })) {
                    Text(String(localized: "composition.summaryPrompt.none", defaultValue: "Select…"))
                        .tag(UUID?.none)
                    ForEach(allPrompts) { Text($0.name).tag(UUID?.some($0.id)) }
                    // The prompt chosen here is gone (L174). Without a row for it the menu's label was blank.
                    if let chosen = collection.summaryPromptId, !allPrompts.contains(where: { $0.id == chosen }) {
                        Text(CollectionOwnSettings.promptNotFound).tag(UUID?.some(chosen))
                    }
                }
                .collectionSettingsStop("composition.summaryPrompt.picker")
                Text(String(localized: "composition.summaryPrompt.hint",
                            defaultValue: "Summaries are generated on demand for documents that don’t already have one for this prompt. Requires Apple Intelligence."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ownCount(.summaryPrompt)
            }

            // Phase 5: the footnote tri-state picker became two independent toggles, so "all footnotes AND the source
            // note" is expressible.
            Toggle(CollectionSetting.footnotes.displayName, isOn: Binding(
                get: { collection.effectiveIncludeFootnotes }, set: { collection.effectiveIncludeFootnotes = $0 }))
                .collectionSettingsStop("composition.footnotes.toggle")
            ownCount(.footnotes)

            Toggle(CollectionSetting.sourceNote.displayName, isOn: Binding(
                get: { collection.effectiveIncludeSourceNote }, set: { collection.effectiveIncludeSourceNote = $0 }))
                .collectionSettingsStop("composition.sourceNote.toggle")
            ownCount(.sourceNote)

            // L43: See also for the collection (decision 164's sixth candidate), which no template sets.
            Toggle(isOn: $collection.defaultIncludeRelatedDocuments) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(CollectionSetting.seeAlso.displayName)
                    Text(String(localized: "composition.seeAlso.subtitle",
                                defaultValue: "Under each document, the documents it cites that are also part of this collection."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityIdentifier("composition.seeAlso.toggle")
            .collectionSettingsStop("composition.seeAlso.toggle")
            ownCount(.seeAlso)
        } header: {
            Text(String(localized: "composition.group.documentContent", defaultValue: "Document content"))
        }

        Section {
            Toggle(CollectionSetting.notes.displayName, isOn: $collection.includeNotes)
                .collectionSettingsStop("composition.notes.toggle")
            ownCount(.notes)

            // At the selected passages depth it says whether the passages print in their colours (L46; the owner's answer 6).
            Toggle(CollectionSetting.highlights.displayName, isOn: $collection.applyHighlights)
                .disabled(!bodyDepth.wrappedValue.printsText)
                .collectionSettingsStop("composition.highlights.toggle")
            ownCount(.highlights)

            // Documents at Follow inherit this; a document's headnote card sets its own.
            Toggle(CollectionSetting.headnotes.displayName, isOn: $collection.defaultIncludeHeadnote)
                .collectionSettingsStop("composition.headnotes.toggle")
            ownCount(.headnotes)
        } header: {
            Text(String(localized: "composition.group.annotations", defaultValue: "Your annotations"))
        }

        Section {
            switch presentation {
            case .pushed:
                NavigationLink {
                    CollectionStepScreen(title: CollectionSettingsSteps.apparatusTitle) { scroll in
                        CollectionApparatusStep(collection: collection, host: host, presentation: .pushed, scroll: scroll)
                    }
                } label: {
                    Text(String(localized: "collection.documents.next", defaultValue: "Next: Apparatus"))
                }
                .accessibilityIdentifier("collection.documents.next")
            case .inPlace:
                Button(String(localized: "collection.documents.next", defaultValue: "Next: Apparatus")) {
                    onNext?()
                }
                .accessibilityIdentifier("collection.documents.next")
                .collectionSettingsStop("collection.documents.next")
            }
        }
    }

    // MARK: Choosing a template

    /// Writes the template's seven, keeps what was there for *Undo*, and brings the line into view.
    private func choose(_ preset: CollectionPreset) {
        choose(preset.documents, as: .preset(preset))
    }

    /// Writes a saved template's seven, as one of the six's are written (L47).
    private func choose(_ template: CollectionSavedTemplate) {
        choose(template.documents, as: .saved(template.id))
    }

    /// Writes `documents`, keeps what was there for *Undo*, and brings the line into view.
    private func choose(_ documents: CollectionDocumentSettings, as template: ChosenTemplate) {
        let before = collection.documentFields
        let old = collection.documentSettings
        collection.applyDocuments(documents)
        try? collection.modelContext?.save()
        lastChoice = Choice(template: template, before: before, sentence: old.changeSentence(to: documents))
        scroll?(Self.changeLineID)
    }

    /// The line a choice writes under its card, with *Undo*, which writes back the fields as they were stored.
    private func changeLine(_ choice: Choice) -> some View {
        CollectionChangeLine(sentence: choice.sentence, identifier: Self.changeLineID) {
            collection.documentFields = choice.before
            try? collection.modelContext?.save()
            self.lastChoice = nil
        }
        .id(Self.changeLineID)
    }

    /// How many cards a row holds: two at regular width, one at compact width and at the accessibility sizes.
    private var columns: Int {
        if dynamicTypeSize.isAccessibilitySize { return 1 }
        #if os(iOS)
        return templatesInGrid || horizontalSizeClass == .regular ? 2 : 1
        #else
        return 2
        #endif
    }

    /// The templates in the grid's rows, in `CollectionPreset.allCases`' order.
    private var templateRows: [[CollectionPreset]] {
        gridRows(Array(CollectionPreset.allCases))
    }

    /// `items` in the grid's rows, ``columns`` to a row.
    private func gridRows<Item>(_ items: [Item]) -> [[Item]] {
        stride(from: 0, to: items.count, by: columns).map { Array(items[$0..<min($0 + columns, items.count)]) }
    }

    // MARK: Your Templates (L47)

    /// The templates the reader saved, one copy of each (#1791), in step 1's order.
    private var savedTemplates: [CollectionSavedTemplate] {
        CollectionSavedTemplates.sorted(CollectionTemplate.oneCopyEach(templateCopies).map(\.savedTemplate))
    }

    /// *Your Templates*: a card for each saved template, chosen as one of the six is, and *Save as Template…*, with the
    /// line a save or a delete writes and its *Undo*.
    @ViewBuilder
    private func savedTemplatesSection(settings: CollectionDocumentSettings, saved: [CollectionSavedTemplate],
                                       inForce: Set<UUID>) -> some View {
        Section {
            ForEach(Array(gridRows(saved).enumerated()), id: \.offset) { _, row in
                HStack(alignment: .top, spacing: 8) {
                    ForEach(row) { template in
                        CollectionTemplateCard(title: template.name,
                                               subtitle: CollectionSavedTemplates.documentsLine(template.documents),
                                               needs: nil, isInForce: inForce.contains(template.id),
                                               identifier: "collection.savedTemplate.card") {
                            choose(template)
                        }
                        .collectionSettingsStop("collection.savedTemplate.card.\(template.id.uuidString)")
                        .contextMenu { savedTemplateMenu(template) }
                        .accessibilityAction(named: Text(Self.renameTitle)) { beginRename(template) }
                        .accessibilityAction(named: Text(Self.deleteTitle)) { delete(template) }
                    }
                    if row.count < columns {
                        Color.clear.frame(maxWidth: .infinity)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .listRowInsets(EdgeInsets(top: 4, leading: 12, bottom: 4, trailing: 12))
                .listRowSeparator(.hidden)
                if let lastChoice, case .saved(let id) = lastChoice.template, row.contains(where: { $0.id == id }) {
                    changeLine(lastChoice)
                }
            }
            if let nameEditor {
                nameField(nameEditor)
            } else {
                saveButton(refusal: CollectionSavedTemplates.saveRefusal(for: settings, saved: saved))
            }
            if let change = lastTemplateChange {
                CollectionChangeLine(sentence: change.sentence, identifier: Self.templateChangeLineID) {
                    change.undo()
                    lastTemplateChange = nil
                }
                .id(Self.templateChangeLineID)
            }
        } header: {
            Text(String(localized: "collection.savedTemplate.header", defaultValue: "Your Templates"))
        } footer: {
            Text(String(localized: "collection.savedTemplate.footer",
                        defaultValue: "Save the seven settings below as a named template so you can reuse them for other collections. Templates you save are listed here for every collection, on each of your devices. Renaming or deleting templates doesn’t affect collections that use them."))
        }
    }

    /// *Save as Template…*, or, where a template already has these seven, the button not offered and the reason under
    /// it, which VoiceOver reads as the button's hint too.
    @ViewBuilder
    private func saveButton(refusal: String?) -> some View {
        Button(Self.saveTitle, systemImage: "plus.rectangle.on.rectangle") {
            draftName = ""
            nameEditor = .new
        }
        .rowIconDims()
        .disabled(refusal != nil)
        .accessibilityHint(refusal ?? String(localized: "collection.savedTemplate.saveAction.hint",
                                             defaultValue: "Keeps the seven settings below as a template you name."))
        .accessibilityIdentifier("collection.savedTemplate.save")
        .collectionSettingsStop("collection.savedTemplate.save")
        if let refusal {
            Text(refusal)
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("collection.savedTemplate.refusal")
        }
    }

    /// The field a new template's name, or a saved one's new name, is typed in, with *Cancel* and the button that
    /// writes it, which waits for a name.
    private func nameField(_ editor: NameEditor) -> some View {
        let label: String
        let commit: String
        switch editor {
        case .new:
            label = String(localized: "collection.savedTemplate.name.new", defaultValue: "Name for the new template")
            commit = String(localized: "collection.savedTemplate.name.saveButton", defaultValue: "Save Template")
        case .rename(_, let name):
            label = String(format: String(localized: "collection.savedTemplate.name.rename %@",
                                          defaultValue: "New name for %@"), name)
            commit = String(localized: "collection.savedTemplate.name.renameButton", defaultValue: "Rename")
        }
        return VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.callout)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            TextField(text: $draftName,
                      prompt: Text(String(localized: "collection.savedTemplate.name.prompt",
                                          defaultValue: "Template name"))) {
                Text(label)
            }
            .focused($nameFieldFocused)
            .submitLabel(.done)
            .onSubmit { commitName(editor) }
            // iOS 27 gives a form's text field no label of its own (L43's finding): VoiceOver reads this one.
            .accessibilityLabel(label)
            .accessibilityIdentifier("collection.savedTemplate.name.field")
            .collectionSettingsStop("collection.savedTemplate.name.field", focused: nameFieldFocused)
            HStack {
                Button(String(localized: "common.cancel", defaultValue: "Cancel")) {
                    nameEditor = nil
                    draftName = ""
                }
                .accessibilityIdentifier("collection.savedTemplate.name.cancel")
                .collectionSettingsStop("collection.savedTemplate.name.cancel")
                Spacer()
                Button(commit) { commitName(editor) }
                    .disabled(CollectionSavedTemplates.validName(draftName) == nil)
                    .accessibilityIdentifier("collection.savedTemplate.name.commit")
                    .collectionSettingsStop("collection.savedTemplate.name.commit")
            }
            .buttonStyle(.borderless)
        }
        .padding(.vertical, 2)
        .onAppear { nameFieldFocused = true }
    }

    /// A saved card's menu: *Rename…* and *Delete Template*, which VoiceOver offers as the card's actions too.
    @ViewBuilder
    private func savedTemplateMenu(_ template: CollectionSavedTemplate) -> some View {
        Button { beginRename(template) } label: { Label(Self.renameTitle, systemImage: "pencil") }
        Button(role: .destructive) { delete(template) } label: { Label(Self.deleteTitle, systemImage: "trash") }
    }

    /// Opens the name field on `template`'s name.
    private func beginRename(_ template: CollectionSavedTemplate) {
        draftName = template.name
        nameEditor = .rename(id: template.id, name: template.name)
    }

    /// Writes the name: a new template of the collection's seven, said with *Undo*, or every copy of a saved one
    /// renamed. Nothing where the name is empty.
    private func commitName(_ editor: NameEditor) {
        guard let name = CollectionSavedTemplates.validName(draftName),
              let context = collection.modelContext else { return }
        switch editor {
        case .new:
            let template = CollectionTemplate(name: name, documents: collection.documentSettings)
            context.insert(template)
            try? context.save()
            let id = template.id
            lastTemplateChange = TemplateChange(sentence: CollectionSavedTemplates.savedSentence(name: name)) {
                CollectionTemplate.delete(id, in: context)
                try? context.save()
            }
            scroll?(Self.templateChangeLineID)
        case .rename(let id, _):
            CollectionTemplate.rename(id, to: name, in: context)
            try? context.save()
        }
        nameEditor = nil
        draftName = ""
        nameFieldFocused = false
    }

    /// Deletes every copy of `template`, said with *Undo*, which saves it again under its id, its name and its seven.
    private func delete(_ template: CollectionSavedTemplate) {
        guard let context = collection.modelContext else { return }
        let createdAt = CollectionTemplate.copies(of: template.id, in: context).first?.createdAt
        CollectionTemplate.delete(template.id, in: context)
        try? context.save()
        if lastChoice?.template == .saved(template.id) { lastChoice = nil }
        if case .rename(let id, _)? = nameEditor, id == template.id { nameEditor = nil }
        lastTemplateChange = TemplateChange(sentence: CollectionSavedTemplates.deletedSentence(name: template.name)) {
            let restored = CollectionTemplate(name: template.name, documents: template.documents)
            restored.id = template.id
            restored.createdAt = createdAt ?? restored.createdAt
            context.insert(restored)
            try? context.save()
        }
        scroll?(Self.templateChangeLineID)
    }

    /// *Save as Template…*, the action's name on every platform.
    static var saveTitle: String {
        String(localized: "collection.savedTemplate.saveAction", defaultValue: "Save as Template…")
    }

    /// *Rename…*, a saved template's menu item and VoiceOver action.
    static var renameTitle: String {
        String(localized: "collection.savedTemplate.rename", defaultValue: "Rename…")
    }

    /// *Delete Template*, a saved template's menu item and VoiceOver action.
    static var deleteTitle: String {
        String(localized: "collection.savedTemplate.delete", defaultValue: "Delete Template")
    }

    // MARK: Bindings

    private var bodyDepth: Binding<CollectionBodyDepth> {
        Binding(get: { CollectionBodyDepth(rawValue: collection.defaultBodyDepth) ?? .full },
                set: { collection.defaultBodyDepth = $0.rawValue })
    }

    /// Body-depth choices: those available on this device, plus the stored value even where it is not otherwise
    /// offered here. A `"summaryOnly"` collection synced from a device with Apple Intelligence must still show a chosen
    /// row, and stay editable, on a device without it.
    private var bodyDepthOptions: [CollectionBodyDepth] {
        let available = CollectionBodyDepth.available
        let current = bodyDepth.wrappedValue
        return available.contains(current) ? available : available + [current]
    }

    /// Which line leads a document with no title of the author's (L43): the citation, which an unset collection's reads
    /// as, or the volume's heading.
    private var opening: Binding<CollectionDocumentPlan.Opening> {
        Binding(get: { collection.opening == CollectionDocumentPlan.Opening.volumeHeading.rawValue
                        ? .volumeHeading : .citation },
                set: { collection.opening = $0.rawValue })
    }

    // MARK: n set their own

    /// *2 set their own*, under a setting some of the collection's rows set for themselves: a button with that name,
    /// which opens the list of them (the design's §4.2). Nothing where no row sets its own.
    @ViewBuilder
    private func ownCount(_ setting: CollectionSetting) -> some View {
        let rows = ownRows.rows[setting] ?? []
        if !rows.isEmpty {
            let phrase = CollectionOwnSettings.countPhrase(rows.count)
            switch presentation {
            case .pushed:
                NavigationLink {
                    Form {
                        CollectionOwnSettingsList(collection: collection, setting: setting, host: host)
                    }
                    .formStyle(.grouped)
                    .navigationTitle(setting.displayName)
                } label: {
                    Text(phrase).font(.callout).foregroundStyle(Color.accentColor)
                }
                .accessibilityLabel(phrase)
                .accessibilityHint(String(format: String(localized: "collection.setting.ownCount.hint %@",
                                                         defaultValue: "Lists the sections and documents that set %@ for themselves."),
                                          setting.displayName))
                .accessibilityIdentifier("collection.setting.\(setting.rawValue).own")
            case .inPlace:
                Button(phrase) {
                    openOwnList = openOwnList == setting ? nil : setting
                }
                .font(.callout)
                .accessibilityIdentifier("collection.setting.\(setting.rawValue).own")
                .collectionSettingsStop("collection.setting.\(setting.rawValue).own")
                if openOwnList == setting {
                    CollectionOwnSettingsList(collection: collection, setting: setting, host: host)
                }
            }
        }
    }
}

// MARK: - CollectionTemplateCard

/// One document template's card (L44): its name, its line of what the documents print, and what it needs, in text
/// styles that follow the reader's text size (#2006, which found them fixed at 14, 11.5, 13 and 10 points), drawn chosen
/// while the template is in force. One of the six's, or since L47 a saved template's, whose line is written from its
/// seven (`CollectionSavedTemplates.documentsLine`).
private struct CollectionTemplateCard: View {
    /// The template's name.
    let title: String
    /// What its documents print.
    let subtitle: String
    /// What it needs, if anything.
    let needs: String?
    /// Whether its seven settings are the collection's.
    let isInForce: Bool
    /// The card's identifier, for the UI suites.
    let identifier: String
    /// Chooses it.
    let onChoose: () -> Void

    /// One of the six's card.
    init(preset: CollectionPreset, isInForce: Bool, onChoose: @escaping () -> Void) {
        self.init(title: preset.displayName, subtitle: preset.subtitle, needs: preset.needs, isInForce: isInForce,
                  identifier: "collection.template.\(preset.rawValue)", onChoose: onChoose)
    }

    /// A card of the words given: a saved template's (L47).
    init(title: String, subtitle: String, needs: String?, isInForce: Bool, identifier: String,
         onChoose: @escaping () -> Void) {
        self.title = title
        self.subtitle = subtitle
        self.needs = needs
        self.isInForce = isInForce
        self.identifier = identifier
        self.onChoose = onChoose
    }

    var body: some View {
        Button(action: onChoose) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(isInForce ? Color.accentColor : .primary)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let needs {
                    Text(needs)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: 44, maxHeight: .infinity, alignment: .topLeading)
            .padding(12)
            .background(isInForce ? Color.accentColor.opacity(0.07) : Color.clear,
                        in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10)
                .strokeBorder(isInForce ? Color.accentColor : Color.secondary.opacity(0.25),
                              lineWidth: isInForce ? 1.5 : 1))
            .contentShape(RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        // The button itself, by a name of its own: an element put in its place has no press for VoiceOver to do (L201, #2428).
        .accessibilityLabel(title)
        .accessibilityValue(isInForce
            ? String(localized: "composition.presets.active", defaultValue: "Active")
            : [subtitle, needs].compactMap { $0 }.joined(separator: ". "))
        .accessibilityHint(String(localized: "collection.template.hint",
                                  defaultValue: "Sets the seven settings below. Undo stays offered while this screen is open."))
        .accessibilityAddTraits(isInForce ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier(identifier)
    }
}

// MARK: - CollectionOwnSettingsList

/// The rows of a collection that set one setting for themselves (L44; the design's §4.2), each with its value, and
/// *Clear*, which returns the ones chosen to following: the way back for many documents at once.
struct CollectionOwnSettingsList: View {
    /// The collection whose rows these are.
    let collection: Collection
    /// The setting.
    let setting: CollectionSetting
    /// The editor showing the settings.
    let host: CollectionSettingsHost

    @Query(sort: \SummarizationPrompt.createdAt) private var allPrompts: [SummarizationPrompt]
    /// The rows chosen for *Clear*.
    @State private var chosen: Set<UUID> = []
    /// The rows, read again when one changes (L192).
    @State private var keptRows = KeptReading<[CollectionEntry]>()

    var body: some View {
        let rows = keptRows.value(of: [collection]) {
            CollectionOwnSettings.rows(setting: setting, in: CollectionApparatusRows.liveOutline(of: collection))
        }
        ForEach(rows, id: \.id) { entry in
            Button {
                if chosen.contains(entry.id) { chosen.remove(entry.id) } else { chosen.insert(entry.id) }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: chosen.contains(entry.id) ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(chosen.contains(entry.id) ? Color.accentColor : .secondary)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(host.name(entry))
                        Text(CollectionOwnSettings.valueName(setting, of: entry, promptName: promptName))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(chosen.contains(entry.id) ? [.isButton, .isSelected] : .isButton)
            .accessibilityIdentifier("collection.setting.own.row")
            .collectionSettingsStop("collection.setting.own.\(setting.rawValue).\(entry.id.uuidString)")
        }
        HStack {
            Button(chosen.count == rows.count && !rows.isEmpty
                   ? String(localized: "collection.setting.own.chooseNone", defaultValue: "Choose None")
                   : String(localized: "collection.setting.own.chooseAll", defaultValue: "Choose All")) {
                chosen = chosen.count == rows.count ? [] : Set(rows.map(\.id))
            }
            .collectionSettingsStop("collection.setting.own.\(setting.rawValue).chooseAll")
            Spacer()
            Button(String(localized: "collection.setting.own.clear", defaultValue: "Clear")) {
                CollectionOwnSettings.clear(setting, of: rows.filter { chosen.contains($0.id) })
                try? collection.modelContext?.save()
                chosen = []
            }
            .disabled(chosen.isEmpty)
            .accessibilityHint(String(localized: "collection.setting.own.clear.hint",
                                      defaultValue: "The chosen sections and documents follow the collection again."))
            .accessibilityIdentifier("collection.setting.own.clear")
            .collectionSettingsStop("collection.setting.own.\(setting.rawValue).clear")
        }
        .buttonStyle(.borderless)
    }

    /// A prompt's name by its id, or *Prompt not found* where no prompt has it (L174).
    private func promptName(_ id: UUID) -> String {
        allPrompts.first { $0.id == id }?.name
            ?? CollectionOwnSettings.promptNotFound
    }
}

// MARK: - CollectionApparatusStep

/// Step 2, *Apparatus* (L44; the design's §4.3): the three shortcuts (decision 168), the contents list's style and the
/// word cloud (decision 169), a tick for each block, and under them the colophon, the project stamp and the query log,
/// which no shortcut sets (decision 170). A shortcut both adds and removes, in view, and the line under the shortcuts
/// says what changed, with *Undo*. A tick is not a setting: it says the outline has that block's row.
///
/// Version history:
///   1.0 — L44: initial implementation, with `CollectionCompositionRows`' Analysis & apparatus section and L58's line,
///          which says under the Note's tick what the Note would say
///   1.1 — L50: the line of coverage under the Persons Index's and Sources & Archives' ticks
///          (`CollectionApparatusRows.coverageLine(for:in:index:)`)
///   1.2 — L92: each control is a stop the Mac's ⚙ popover brings into view as the keyboard reaches it
///   1.3 — L191 (#2426): each switch is the control of the part it prints (``controlID(for:)``), which a click on the part
///          in the preview brings into view
///   1.4 — L192: what the step reads of the collection's rows is kept until one changes (#2409), and on iPhone and iPad the
///          whole *Suggested for…* row opens its menu (`MenuRow`, #2398)
struct CollectionApparatusStep: View {
    /// The collection whose settings these are.
    @Bindable var collection: Collection
    /// The editor showing them.
    let host: CollectionSettingsHost
    /// How the step is shown.
    let presentation: CollectionSettingsPresentation
    /// Pushed: brings a row into view by its id.
    var scroll: ((String) -> Void)? = nil
    /// In place: the part pointed at in the preview, whose switch the popover brings into view (L191).
    var reveal: Binding<CollectionSettingsReveal?> = .constant(nil)

    /// The last shortcut's *Undo*, while the screen is open.
    @State private var lastChange: CollectionApparatusRows.Undo?
    /// What the step reads of the collection's rows, read again when one changes (L192).
    @State private var keptReading = KeptReading<Reading>()

    /// What the step reads of the collection's rows: the blocks they are, what the Note on the Text would say where the
    /// collection has none, and each block's line of coverage.
    private struct Reading {
        /// The contents list's style, the word cloud and the blocks.
        let current: CollectionApparatusSettings
        /// Whether the Note's tick says what the Note would say (``wantsNoteOnTheText(_:)``).
        let wantsNote: Bool
        /// The blocks' lines of coverage, for those that have one.
        let coverage: [CollectionGeneratedBlockType: String]

        /// Reads `collection`.
        @MainActor
        init(of collection: Collection) {
            let current = CollectionApparatusRows.settings(of: collection)
            self.current = current
            wantsNote = !current.blocks.contains(.noteOnTheText) && CollectionApparatusStep.wantsNoteOnTheText(collection)
            coverage = CollectionGeneratedBlockType.allCases.reduce(into: [:]) { lines, type in
                lines[type] = CollectionApparatusRows.coverageLine(for: type, in: collection)
            }
        }
    }

    /// The id of the line a shortcut writes, which the screen brings into view.
    static let changeLineID = "collection.apparatus.change"

    /// The `id`, and the accessibility identifier, of the switch that prints `part` (L191).
    static func controlID(for part: CollectionApparatusPart) -> String {
        switch part {
        case .block(let type): return "collection.apparatus.block.\(type.rawValue)"
        case .project: return "collection.editor.projectProvenance.toggle"
        case .queryLog: return "collection.editor.methodAppendix.toggle"
        case .colophon: return "collection.editor.colophon.toggle"
        }
    }

    var body: some View {
        let reading = keptReading.value(of: [collection]) { Reading(of: collection) }
        let current = reading.current
        Section {
            MenuRow {
                ForEach(CollectionPreset.suggestionOrder(for: collection.documentSettings)) { preset in
                    Button(CollectionApparatusShortcut.suggested(preset).title) { apply(.suggested(preset), to: current) }
                }
            } label: {
                Text(String(localized: "collection.apparatus.shortcut.suggestedMenu", defaultValue: "Suggested for…"))
            }
            .accessibilityIdentifier("collection.apparatus.suggested")
            .collectionSettingsStop("collection.apparatus.suggested")
            // On the step's first row, which is in the list as the step opens, so that the switch below it is too.
            .modifier(CollectionApparatusRevealScroll(reveal: reveal))
            Button(CollectionApparatusShortcut.all.title) { apply(.all, to: current) }
                .accessibilityIdentifier("collection.apparatus.all")
                .collectionSettingsStop("collection.apparatus.all")
            Button(CollectionApparatusShortcut.none.title) { apply(.none, to: current) }
                .accessibilityIdentifier("collection.apparatus.none")
                .collectionSettingsStop("collection.apparatus.none")
            if let lastChange {
                CollectionChangeLine(sentence: lastChange.change.sentence, identifier: Self.changeLineID) {
                    host.undoApparatus(lastChange)
                    self.lastChange = nil
                }
                .id(Self.changeLineID)
            }
        } header: {
            Text(String(localized: "collection.apparatus.shortcuts.header", defaultValue: "Shortcuts"))
        } footer: {
            Text(String(localized: "collection.apparatus.shortcuts.footer",
                        defaultValue: "A shortcut sets the contents list, the word cloud and the blocks below, adding and removing. It leaves the three switches at the end as they are."))
        }

        Section {
            Picker(String(localized: "composition.tocStyle", defaultValue: "Contents list"),
                   selection: Binding(get: { CollectionToCStyle(rawValue: collection.tocStyle) ?? .citation },
                                      set: { collection.tocStyle = $0.rawValue })) {
                ForEach(CollectionToCStyle.allCases) { Text($0.displayName).tag($0) }
            }
            .collectionSettingsStop("composition.tocStyle.picker")
            Toggle(String(localized: "composition.includeWordCloud", defaultValue: "Word-cloud overview"),
                   isOn: $collection.includeWordCloud)
                .collectionSettingsStop("composition.includeWordCloud.toggle")
        } header: {
            Text(String(localized: "collection.apparatus.contents.header", defaultValue: "Contents and overview"))
        }

        Section {
            ForEach(CollectionGeneratedBlockType.allCases) { type in
                Toggle(isOn: Binding(
                    get: { current.blocks.contains(type) },
                    set: { on in
                        var target = current
                        if on { target.blocks.insert(type) } else { target.blocks.remove(type) }
                        _ = host.applyApparatus(target)
                    })) {
                    VStack(alignment: .leading, spacing: 2) {
                        Label(type.displayName, systemImage: type.systemImage)
                        if type == .noteOnTheText, reading.wantsNote {
                            // L58 (the design's §3.6): what the Note would say, where the collection has none.
                            Text(String(localized: "composition.noteOnTheText.line",
                                        defaultValue: "This collection’s export adds your own changes to what FRUS volumes printed: it adds your titles, headnotes, or numbers, or leaves something out. A Note on the Text would say so."))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        // L50 (the design's §8.2, A1): what the collection's volumes give the block, ticked or not, so
                        // the tick says before it is ticked that the block will list nothing, or only part. In the label,
                        // so VoiceOver says it with the block's name and the switch's value.
                        if let coverage = reading.coverage[type] {
                            Text(coverage)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .collectionApparatusControl(.block(type))
            }
        } header: {
            Text(String(localized: "collection.apparatus.blocks.header", defaultValue: "Blocks"))
        } footer: {
            Text(String(localized: "collection.apparatus.blocks.footer",
                        defaultValue: "A ticked block has its row in the outline, a Chronology first and the others at the end. Unticking removes the row; the outline’s Apparatus menu still adds one."))
        }

        Section {
            Toggle(String(localized: "collection.frontmatter.colophon.toggle", defaultValue: "Include colophon"),
                   isOn: host.colophon)
                .collectionApparatusControl(.colophon)
            Toggle(String(localized: "collection.frontmatter.projectProvenance.toggle",
                          defaultValue: "Stamp active project on export"),
                   isOn: host.projectStamp)
                .collectionApparatusControl(.project)
            // M-2. The subtitle is not decoration: this is the one export toggle that puts the text of the researcher's
            // searches into a document they may be about to publish, and that has to be legible at the moment of the tap.
            Toggle(isOn: host.queryLog) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "collection.frontmatter.methodAppendix.toggle",
                                defaultValue: "Append the query log"))
                    Text(String(localized: "collection.frontmatter.methodAppendix.subtitle",
                                defaultValue: "Every search you ran under the active project, with its scope and result count."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .collectionApparatusControl(.queryLog)
        } header: {
            Text(String(localized: "collection.apparatus.export.header", defaultValue: "On export"))
        }
    }

    /// Applies a shortcut, keeps its *Undo*, and brings its line into view.
    private func apply(_ shortcut: CollectionApparatusShortcut, to current: CollectionApparatusSettings) {
        lastChange = host.applyApparatus(shortcut.applied(to: current))
        scroll?(Self.changeLineID)
    }

    /// Whether step 2 says under the Note's tick what the Note would say (L58; the design's §3.6): a static collection with
    /// no Note, whose Note would have something to say by the rule its export reads
    /// (`CollectionContentAssembly.noteOnTheText(over:collection:options:headnote:)`). The headnotes are looked up only
    /// where nothing else would be said, so the line costs no store read for most collections. A smart collection's
    /// documents come from its saved search, which these settings do not run, so it is not said there.
    ///
    /// It reads none of the texts the reader types in Collection settings, so that a letter in one doesn't have the step read
    /// every row again (L192). Only the author line would be used, to name who wrote a headnote, and the Note says something of
    /// a headnote whoever wrote it.
    static func wantsNoteOnTheText(_ collection: Collection) -> Bool {
        guard collection.savedSearchId == nil else { return false }
        let models = (collection.documentEntries ?? []).inPositionOrder()
        guard !models.contains(where: {
            $0.entryKind == .generated
                && $0.generatedBlockType == CollectionGeneratedBlockType.noteOnTheText.rawValue
        }) else { return false }
        let values = models.map(CollectionEntryExport.init)
        let export = CollectionExport(collection, entries: values, typedTexts: false)
        let options = CollectionExportOptions(composing: export)
        let entries = values.map { CollectionContentAssembly.Entry($0, proseParagraphs: nil) }
        if CollectionContentAssembly.noteOnTheText(over: entries, collection: export, options: options,
                                                   headnote: { _, _ in nil }).hasSomethingToSay {
            return true
        }
        guard let context = collection.modelContext else { return false }
        return CollectionContentAssembly.noteOnTheText(over: entries, collection: export, options: options) { entry, promptId in
            NativeCollectionSerializer.headnoteForFile(
                volumeId: entry.volumeId, documentId: entry.documentId, summaryId: entry.headnoteSummaryId,
                preferredPromptId: promptId, authorLine: nil, in: context)
                .map { CollectionHeadnoteWriter(authorship: $0.summaryAuthorship ?? .aiGenerated,
                                                storedName: $0.writerName ?? CollectionHeadnoteWriter.unnamed,
                                                authorLine: nil) }
        }.hasSomethingToSay
    }
}

// MARK: - CollectionApparatusRevealScroll

/// Brings the switch of what the reader pointed at in the Mac's preview into view in step 2, open in the ⚙ popover (L191;
/// #2426), centred, once the step's rows are in the form, and at once, since the popover is still opening. Then it takes
/// keyboard focus off the popover's first field, the name, which the scroll leaves out of view: a switch takes no focus of
/// its own, and the next key pressed would change the name unseen (``CollectionSettingsCaret``).
///
/// Everywhere else the settings show there is no popover and it does nothing: the iPad's sheet opens the step as a screen
/// that brings the switch into view itself (`CollectionStepScreen.revealing`).
struct CollectionApparatusRevealScroll: ViewModifier {
    /// The part pointed at, or `nil` for settings opened any other way.
    @Binding var reveal: CollectionSettingsReveal?

    /// The popover's follower of keyboard focus, whose scroll reader it scrolls by; `nil` outside the popover.
    @Environment(\.collectionSettingsFocusFollower) private var follower
    #if os(macOS)
    /// Where the row is, which finds the popover's window.
    @State private var anchor = CollectionSettingsFieldAnchor()
    #endif

    /// `content`, the step's first row, whose appearing says that the step is open.
    func body(content: Content) -> some View {
        content
            #if os(macOS)
            .background(CollectionSettingsFieldProbe(anchor: anchor))
            #endif
            .onChange(of: reveal, initial: true) { _, reveal in
                guard let part = reveal?.apparatus, let follower else { return }
                let id = CollectionApparatusStep.controlID(for: part)
                Task { @MainActor in
                    follower.proxy.scrollTo(id, anchor: .center)
                    #if os(macOS)
                    await CollectionSettingsCaret.endEditing(inWindowOf: anchor)
                    #endif
                }
            }
    }
}

// MARK: - CollectionApparatusRevealScreen

/// Opens the iPad's Collection settings, the ⚙ sheet, on step 2's screen when the reader pointed in the preview at something
/// that Apparatus prints (L191; #2426), with the switch that prints it in view; Back leads to the settings.
///
/// **The reveal is read through a binding, live,** for the reason ``CollectionSettingsRevealScroll`` gives. SwiftUI builds a
/// sheet's content the first time with the editor's values from before the tap that opened it. A condition worked out in the
/// editor read no reveal there, so the first tap on the colophon opened the settings on their own first screen.
struct CollectionApparatusRevealScreen: ViewModifier {
    /// The part pointed at, or `nil` for settings opened any other way.
    @Binding var reveal: CollectionSettingsReveal?
    /// The collection whose settings these are.
    let collection: Collection
    /// The editor showing them.
    let host: CollectionSettingsHost

    /// `content`, the settings' first screen, under step 2's while the reveal names something that step prints.
    func body(content: Content) -> some View {
        content.navigationDestination(isPresented: Binding(
            get: { reveal?.apparatus != nil },
            set: { if !$0 { reveal = nil } }
        )) {
            CollectionStepScreen(title: CollectionSettingsSteps.apparatusTitle,
                                 revealing: reveal?.apparatus.map(CollectionApparatusStep.controlID(for:))) { scroll in
                CollectionApparatusStep(collection: collection, host: host, presentation: .pushed, scroll: scroll)
            }
        }
    }
}

// MARK: - CollectionCitationsRows

/// *Citation style*, *Number the documents* and *Wording* (L43, in the place L44 gives them; the second since L193): the style
/// every citation in the collection's exports prints in; whether its exports number its documents themselves; and a row that
/// opens the collection's own words for the thirteen labels its exports print, fifteen while the documents are numbered.
/// Pushed, the row opens a screen of the fields; in place, they open under it.
///
/// **How a collection cites its documents, what it calls them, and its words are together** (the owner's answer 1046), which
/// is why the numbers' switch stands between the other two. Its caption gives the numbers in the collection's own word.
///
/// Since L48 it also places the page's two choices the collection keeps (`CollectionPageRows`), in a section of their
/// own under these, so that every surface that shows the collection's citations shows its page too: the iPhone's pushed
/// Collection settings, the iPad's sheet and the Mac's ⚙ popover.
///
/// **In place, the fields are rows of the section** (L87, #2134), opened by a row as the two steps open theirs
/// (`CollectionSettingsSteps`). They opened in a `DisclosureGroup`, which the Mac's `Form` lays out as one row, and the
/// Form brings a focused control's row into view, not the control. With Keyboard navigation on, Tab walked the open
/// group's fields below the popover's edge while the popover stayed (R9b, 2026-12-02). In a scratch app hosting the
/// popover's form, a group taller than the popover left 16 of 38 Tab stops out of sight, and as rows none.
struct CollectionCitationsRows: View {
    /// The collection whose settings these are.
    @Bindable var collection: Collection
    /// How *Wording* opens.
    let presentation: CollectionSettingsPresentation

    /// In place: whether the fields are open.
    @State private var wordingOpen = false

    /// The `id`, and the accessibility identifier, of *Number the documents* (L193), which a click on a document's number in the
    /// preview opens the settings at. One `id` serves the scroll and the keyboard's stop, as a switch of step 2's does.
    nonisolated static let numberingControlID = "composition.numbersDocuments.toggle"

    var body: some View {
        Section {
            Picker(String(localized: "composition.citationStyle", defaultValue: "Citation style"),
                   selection: Binding(get: { collection.citationStyle.flatMap(CitationStyle.init(rawValue:)) ?? .historyAtState },
                                      set: { collection.citationStyle = $0.rawValue })) {
                ForEach(CitationStyle.allCases) { Text($0.displayName).tag($0) }
            }
            .accessibilityIdentifier("composition.citationStyle.picker")
            .collectionSettingsStop("composition.citationStyle.picker")

            Toggle(isOn: $collection.numbersDocuments) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "composition.numbersDocuments", defaultValue: "Number the documents"))
                    Text(Self.numberingSubtitle(labelsJSON: collection.labelsJSON))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .accessibilityIdentifier(Self.numberingControlID)
            .collectionSettingsStop(Self.numberingControlID, keepsID: true)

            switch presentation {
            case .pushed:
                NavigationLink {
                    Form {
                        Section {
                            CollectionWordingFields(collection: collection)
                        } footer: {
                            Text(wordingSubtitle)
                        }
                    }
                    .formStyle(.grouped)
                    .navigationTitle(wordingTitle)
                } label: {
                    wordingLabel
                }
                .accessibilityIdentifier("composition.wording.group")
            case .inPlace:
                // L87: a row that opens the fields as rows of this section, so the Form follows focus down them.
                Button {
                    withAnimation { wordingOpen.toggle() }
                } label: {
                    HStack {
                        wordingLabel
                        Spacer(minLength: 8)
                        Image(systemName: wordingOpen ? "chevron.down" : "chevron.right")
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(wordingOpen ? [.isButton, .isSelected] : .isButton)
                .accessibilityIdentifier("composition.wording.group")
                .collectionSettingsStop("composition.wording.group")
                if wordingOpen {
                    CollectionWordingFields(collection: collection)
                }
            }
        } header: {
            Text(Self.sectionTitle)
        }

        // L48: the page's two choices the collection keeps, in their own section under these.
        CollectionPageRows(collection: collection)
    }

    /// The section's title, which VoiceOver says is in view when a click on a document's number opens the settings there.
    nonisolated static var sectionTitle: String {
        String(localized: "composition.group.citations", defaultValue: "Citations & wording")
    }

    /// What *Number the documents* prints, in the collection's own word for a number: "Item 1, Item 2, and so on, …".
    nonisolated static func numberingSubtitle(labelsJSON: String?) -> String {
        let wording = CollectionWording(json: labelsJSON)
        let first = CollectionDocumentNumbering.name(of: 1, wording: wording)
        let second = CollectionDocumentNumbering.name(of: 2, wording: wording)
        return String(localized: "composition.numbersDocuments.subtitle",
                      defaultValue: "\(first), \(second), and so on, over each document and in the lists that name it. They follow the collection’s order, so they change when you move a document.")
    }

    private var wordingTitle: String {
        String(localized: "composition.wording", defaultValue: "Wording")
    }

    private var wordingSubtitle: String {
        String(localized: "composition.wording.subtitle",
               defaultValue: "Your own words for the labels an export prints. A word left empty prints the app’s default.")
    }

    private var wordingLabel: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(wordingTitle)
            Text(wordingSubtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - CollectionPageRows

/// The page's two choices a collection keeps (L48; the Collections design's §8.1, candidate 7), which follow the work
/// (the owner's answer of 2026-11-27, "Split by who it follows"):
///
/// - ***Between documents*:** *Each format’s own* until a choice is made, then *A new page for each* or *Run on*. The
///   line under its name says what the choice prints in each of the three formats that print pages: for no choice,
///   what each printed in 1.0 (J28), so the one control shows every format's default. In the label, so VoiceOver says
///   it with the choice.
/// - ***Page numbers in Word*:** off until turned on, as 1.0's Word file numbered no page. A PDF numbers every page
///   whatever it says.
///
/// The page's third choice, its paper, is the device's, chosen in the export sheet under the PDF's and Word's cards
/// (`CollectionPaperSizeMemory`): the section's footer says so. Placed by `CollectionCitationsRows`.
///
/// Version history:
///   1.0 — L48: initial implementation
///   1.1 — L92: both are stops the Mac's ⚙ popover brings into view as the keyboard reaches them
struct CollectionPageRows: View {
    /// The collection whose page these are.
    @Bindable var collection: Collection

    /// The collection's choice between documents, or `nil` for none: also what a value this build does not know reads
    /// as.
    private var documentBreak: CollectionDocumentBreak? {
        collection.documentBreak.flatMap(CollectionDocumentBreak.init(rawValue:))
    }

    var body: some View {
        Section {
            Picker(selection: Binding(get: { documentBreak }, set: { collection.documentBreak = $0?.rawValue })) {
                Text(CollectionDocumentBreak.formatDefaultName).tag(CollectionDocumentBreak?.none)
                ForEach(CollectionDocumentBreak.allCases) { choice in
                    Text(choice.displayName).tag(CollectionDocumentBreak?.some(choice))
                }
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(CollectionDocumentBreak.controlName)
                    Text(CollectionDocumentBreak.sentence(for: documentBreak))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .pickerStyle(.menu)
            .accessibilityIdentifier("composition.page.documentBreak")
            .collectionSettingsStop("composition.page.documentBreak")

            Toggle(isOn: $collection.pageNumbersInWord) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(String(localized: "composition.page.numbersInWord", defaultValue: "Page numbers in Word"))
                    Text(String(localized: "composition.page.numbersInWord.subtitle",
                                defaultValue: "At the foot of each page of the Word file. A PDF numbers its pages whatever this says."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .accessibilityIdentifier("composition.page.numbersInWord.toggle")
            .collectionSettingsStop("composition.page.numbersInWord.toggle")
        } header: {
            Text(String(localized: "composition.group.page", defaultValue: "Page"))
        } footer: {
            Text(String(localized: "composition.group.page.footer",
                        defaultValue: "Paper size, Letter or A4, is chosen when you export a PDF or a Word file, and kept on this device for every collection."))
        }
    }
}

// MARK: - CollectionWordingFields

/// The labels' fields of a collection's *Wording* (L43), thirteen, and two more while it numbers its documents (L193): the
/// app's word, and a field for the collection's own, which shows the app's word until one is typed. VoiceOver reads the
/// label's name and the word the export prints.
///
/// *Items*, the word before several numbers, is the one label whose empty field can print another word than the app's: the one
/// given to *Item*, which the field then shows (`CollectionWording.text(for:)`).
///
/// **The field draws no label of its own** (L92; the Mac sitting of 2026-12-03, C2). Since L87 the fields are rows of
/// the Mac popover's `Form`, which draws a text field's label beside it, so each row read its word three times,
/// *Contents  Contents … Contents*: the app's word, the field's label and its prompt. Inside the disclosure group the
/// Form had drawn no label. The word on the left says what the field is, and VoiceOver reads the field's own name.
///
/// Version history:
///   1.0 — L43: initial implementation
///   1.1 — L92: the field's label hidden; each field a stop the Mac's ⚙ popover brings into view as the keyboard
///          reaches it
///   1.2 — L193: *Item* and *Items*, while the collection numbers its documents
struct CollectionWordingFields: View {
    /// The collection whose words these are.
    @Bindable var collection: Collection

    /// The labels whose fields show: every one but the two before a number, which print only where the collection numbers its
    /// documents.
    nonisolated static func labels(numbersDocuments: Bool) -> [CollectionWording.Label] {
        CollectionWording.Label.allCases.filter { numbersDocuments || !$0.isDocumentNumbers }
    }

    var body: some View {
        ForEach(Self.labels(numbersDocuments: collection.numbersDocuments), id: \.self) { label in
            HStack {
                Text(label.appWord)
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                TextField(text: wording(label), prompt: Text(Self.prompt(for: label, labelsJSON: collection.labelsJSON))) {
                    Text(label.appWord)
                }
                .labelsHidden()
                .multilineTextAlignment(.trailing)
                .accessibilityLabel(String(format: String(localized: "composition.wording.field.accessibility %@",
                                                          defaultValue: "%@, printed as"), label.appWord))
                .accessibilityValue(CollectionWording(json: collection.labelsJSON).text(for: label))
                .accessibilityIdentifier("composition.wording.field.\(label.rawValue)")
                .collectionSettingsStop("composition.wording.field.\(label.rawValue)")
            }
        }
    }

    /// What an empty field shows: the word that prints while it is empty, the app's, or for several numbers the collection's
    /// own word for one.
    nonisolated static func prompt(for label: CollectionWording.Label, labelsJSON: String?) -> String {
        label == .items ? CollectionWording(json: labelsJSON).text(for: label) : label.appWord
    }

    /// One label's word (L43): the collection's own, or empty, which the field shows as the app's word. Writing the
    /// stored map keeps every other pair, a later build's among them.
    private func wording(_ label: CollectionWording.Label) -> Binding<String> {
        Binding(get: { CollectionWording(json: collection.labelsJSON).ownWord(for: label) ?? "" },
                set: { collection.labelsJSON = CollectionWording.updating(collection.labelsJSON, label: label, with: $0) })
    }
}

// MARK: - The Mac's New Collection form: the two steps as menus

/// Step 1 as a menu (L44; the design's §5.2), for the Mac's New Collection form, which Add to Collection opens: the six
/// templates, the one in force marked, under a label that says what is set, *Like Full text as printed · 2 differ* for a
/// new collection, which equals none (decision 159; the third review's J26). Since L47 the templates the reader saved
/// follow the six, under *Your Templates*, and the label names one in force.
struct CollectionDocumentsMenu: View {
    /// The new collection.
    @Bindable var collection: Collection

    /// The templates the reader saved (L47), every stored copy.
    @Query private var templateCopies: [CollectionTemplate]

    var body: some View {
        let settings = collection.documentSettings
        let state = CollectionDocumentsState(settings)
        let saved = CollectionSavedTemplates.sorted(CollectionTemplate.oneCopyEach(templateCopies).map(\.savedTemplate))
        let savedInForce = Set(CollectionSavedTemplates.inForce(settings, among: saved).map(\.id))
        LabeledContent(CollectionSettingsSteps.documentsTitle) {
            Menu {
                ForEach(CollectionPreset.allCases) { preset in
                    Button {
                        collection.applyDocuments(preset.documents)
                    } label: {
                        if state == .template(preset) {
                            Label(preset.displayName, systemImage: "checkmark")
                        } else {
                            Text(preset.displayName)
                        }
                        Text(preset.subtitle)
                    }
                }
                if !saved.isEmpty {
                    Section(String(localized: "collection.savedTemplate.header", defaultValue: "Your Templates")) {
                        ForEach(saved) { template in
                            Button {
                                collection.applyDocuments(template.documents)
                            } label: {
                                if savedInForce.contains(template.id) {
                                    Label(template.name, systemImage: "checkmark")
                                } else {
                                    Text(template.name)
                                }
                                Text(CollectionSavedTemplates.documentsLine(template.documents))
                            }
                        }
                    }
                }
            } label: {
                Text(CollectionSavedTemplates.summary(of: settings, saved: saved))
            }
            .fixedSize()
            .accessibilityIdentifier("collection.newCollection.documents")
        }
        if savedInForce.isEmpty, let line = state.differencesSentence(settings) {
            Text(line)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Step 2 as a menu (L44), for the Mac's New Collection form: *Suggested for…* each template, the one for these documents
/// first, *All* and *None*, under a label that lists what is added.
struct CollectionApparatusMenu: View {
    /// The new collection.
    @Bindable var collection: Collection
    /// The form's outline and its way of changing the apparatus rows.
    let host: CollectionSettingsHost

    var body: some View {
        let current = CollectionApparatusRows.settings(of: collection, outline: CollectionApparatusRows.liveOutline(of: collection))
        LabeledContent(CollectionSettingsSteps.apparatusTitle) {
            Menu {
                Section(String(localized: "collection.apparatus.shortcut.suggestedMenu", defaultValue: "Suggested for…")) {
                    ForEach(CollectionPreset.suggestionOrder(for: collection.documentSettings)) { preset in
                        Button(preset.displayName) {
                            _ = host.applyApparatus(CollectionApparatusShortcut.suggested(preset).applied(to: current))
                        }
                    }
                }
                Divider()
                Button(CollectionApparatusShortcut.all.title) {
                    _ = host.applyApparatus(CollectionApparatusShortcut.all.applied(to: current))
                }
                Button(CollectionApparatusShortcut.none.title) {
                    _ = host.applyApparatus(CollectionApparatusShortcut.none.applied(to: current))
                }
            } label: {
                Text(current.summary)
            }
            .fixedSize()
            .accessibilityIdentifier("collection.newCollection.apparatus")
        }
    }
}
