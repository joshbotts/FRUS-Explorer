// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
#if canImport(AppKit)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

// MARK: - ProseRichText

/// Bridges a `prose` entry's stored body to/from RTF for the native editor and the exporters.
///
/// Rich text is persisted as **RTF** in `CollectionEntry.richText`. The native ``RichTextEditor``
/// produces *concrete* `NSFont`/`NSColor`/underline attributes, which RTF preserves and the
/// exporters can introspect — unlike SwiftUI's opaque `Font`, which cannot be resolved outside a
/// live view. `CollectionEntry.text` is kept in sync as the plain-text projection.
///
/// **Legacy Phase 3b blobs.** Before the RTF switch, `richText` held the `AttributedString`'s
/// own JSON `Codable` encoding (bold/italic as Foundation `inlinePresentationIntent`). Entries
/// written by a Phase 3b build — or synced via CloudKit from a device still running one — fail
/// the RTF decode, so treating the stored blob as RTF verbatim silently dropped their prose
/// from every export. All readers here now detect that encoding and convert it (formatting
/// preserved), and ``migrateLegacyJSONIfNeeded(_:)`` rewrites the entry in place so the store
/// converges on RTF.
///
/// Version history:
///   1.0 — extracted from CollectionEditorView.swift (Session 2026-07-02, Collections Authoring Phase 1)
///   1.1 — Session 2026-07-02 data-loss fix: `exportRTF` no longer returns the stored blob
///          verbatim — it validates RTF, converts legacy Phase 3b JSON `AttributedString`
///          blobs (migrating the entry in place), and falls back to the plain `text`
///          projection, so prose can never silently vanish from exports; added
///          `migrateLegacyJSONIfNeeded(_:)`, `decodedRTF(_:)`, `rtfData(from:)`, and the
///          legacy-decoding helpers shared with `CollectionProse` and the editor
///   1.2 — Authoring Phase 4: `exportRTF(richText:plainText:)` — the field-level variant
///          for standalone rich-text fields following the plain-projection pattern
///          (`Collection.introductionRichText`/`introductionText`)
enum ProseRichText {

    /// The RTF payload for a standalone rich-text field that follows the plain-projection
    /// pattern (rich `Data` + plain `String`), e.g. the collection introduction (Authoring
    /// Phase 4). Returns the stored data when it decodes as non-empty RTF, else the plain
    /// text encoded as RTF, else `nil` when the field is effectively empty — callers emit
    /// nothing rather than an empty block, preserving pre-Phase-4 output exactly.
    static func exportRTF(richText: Data?, plainText: String?) -> Data? {
        if let stored = richText, let decoded = decodedRTF(stored), decoded.length > 0 {
            return stored
        }
        guard let plain = plainText,
              !plain.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return rtfData(from: NSAttributedString(string: plain))
    }

    /// The RTF payload to render at export time — always *valid* RTF: the stored `richText`
    /// when it decodes as RTF, a legacy Phase 3b JSON blob converted to RTF (bold/italic
    /// preserved), else the plain `text` projection encoded as RTF. A legacy blob is also
    /// migrated to RTF on the entry itself (see ``migrateLegacyJSONIfNeeded(_:)``), so the
    /// first export heals the store even if the editor row never loads.
    static func exportRTF(from entry: CollectionEntry) -> Data {
        migrateLegacyJSONIfNeeded(entry)
        if let stored = entry.richText, decodedRTF(stored) != nil { return stored }
        let ns = NSAttributedString(string: entry.text ?? "")
        return rtfData(from: ns) ?? Data()
    }

    /// Rewrites a legacy Phase 3b JSON `richText` blob as RTF, in place. No-op when the blob
    /// is absent, already RTF, or unrecognizable (the latter is left untouched — `exportRTF`
    /// and the editor fall back to the plain `text` projection instead of destroying data).
    static func migrateLegacyJSONIfNeeded(_ entry: CollectionEntry) {
        guard let stored = entry.richText,
              decodedRTF(stored) == nil,
              let legacy = legacyNSAttributedString(fromJSON: stored),
              let rtf = rtfData(from: legacy)
        else { return }
        entry.richText = rtf
    }

    /// Decodes `data` as RTF, or `nil` when it is empty or not RTF (e.g. a legacy Phase 3b
    /// JSON blob).
    static func decodedRTF(_ data: Data) -> NSAttributedString? {
        guard !data.isEmpty else { return nil }
        return try? NSAttributedString(data: data,
                                       options: [.documentType: NSAttributedString.DocumentType.rtf],
                                       documentAttributes: nil)
    }

    /// Encodes an attributed string as RTF, or `nil` when the encoder fails.
    static func rtfData(from attributed: NSAttributedString) -> Data? {
        try? attributed.data(from: NSRange(location: 0, length: attributed.length),
                             documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf])
    }

    /// Decodes a legacy Phase 3b blob — the `AttributedString`'s own JSON `Codable` encoding —
    /// or `nil` when `data` is not that encoding. Callers should try ``decodedRTF(_:)`` first;
    /// the two formats never both decode, so the order is only a fast path.
    static func legacyJSONAttributedString(_ data: Data) -> AttributedString? {
        guard !data.isEmpty else { return nil }
        return try? JSONDecoder().decode(AttributedString.self, from: data)
    }

    /// A legacy Phase 3b blob converted to a *concrete-font* `NSAttributedString` — bold/
    /// italic `inlinePresentationIntent` runs become font symbolic traits — that RTF
    /// round-trips and the exporters can introspect. `nil` when `data` is not the legacy
    /// encoding.
    static func legacyNSAttributedString(fromJSON data: Data) -> NSAttributedString? {
        guard let attributed = legacyJSONAttributedString(data) else { return nil }
        let result = NSMutableAttributedString()
        for run in attributed.runs {
            let text = String(attributed.characters[run.range])
            let intent = run.inlinePresentationIntent ?? []
            var attrs: [NSAttributedString.Key: Any] = [:]
            #if canImport(AppKit)
            var font = NSFont.systemFont(ofSize: NSFont.systemFontSize)
            var traits: NSFontDescriptor.SymbolicTraits = []
            if intent.contains(.stronglyEmphasized) { traits.insert(.bold) }
            if intent.contains(.emphasized) { traits.insert(.italic) }
            if !traits.isEmpty {
                font = NSFont(descriptor: font.fontDescriptor.withSymbolicTraits(traits),
                              size: font.pointSize) ?? font
            }
            attrs[.font] = font
            #elseif canImport(UIKit)
            var font = UIFont.preferredFont(forTextStyle: .callout)
            var traits: UIFontDescriptor.SymbolicTraits = []
            if intent.contains(.stronglyEmphasized) { traits.insert(.traitBold) }
            if intent.contains(.emphasized) { traits.insert(.traitItalic) }
            if !traits.isEmpty, let descriptor = font.fontDescriptor.withSymbolicTraits(traits) {
                font = UIFont(descriptor: descriptor, size: font.pointSize)
            }
            attrs[.font] = font
            #endif
            result.append(NSAttributedString(string: text, attributes: attrs))
        }
        return result
    }
}

// MARK: - RichTextEditor

/// A native rich-text editor (`NSTextView` on macOS, `UITextView` on iOS) bound to an entry's
/// RTF body, with a **visible formatting toolbar** (Bold, Italic, Underline, text colour, and
/// Link) so formatting is discoverable without the system context/format menus. Native text
/// views produce concrete `NSFont`/`NSColor`/`.link` attributes which RTF round-trips and the
/// exporters can read. Edits are reported as `(rtf, plainText)` via `onChange`.
///
/// - macOS: a compact SF Symbols button bar above the text view; Bold/Italic/Underline
///   reflect the current selection's state, colour opens the shared `NSColorPanel`, and
///   Link edits the selection's `.link` attribute via a popover.
/// - iOS: the same controls as an `inputAccessoryView` toolbar on the keyboard, driving
///   the standard `toggleBoldface`/`toggleItalics`/`toggleUnderline` actions, a
///   `UIColorPickerViewController`, and a link alert.
///
/// **Why no bulleted/numbered lists.** `NSTextList` paragraph styles do round-trip through
/// RTF, but the list *markers* are layout-generated, not stored characters — the plain
/// projection and `CollectionProse`'s inline span model (paragraphs split on blank lines,
/// spans carrying bold/italic/underline/colour/link only) would render list items as
/// marker-less tab-indented lines in HTML, PDF, and DOCX. Real support needs paragraph-level
/// list metadata in `ProseFormattedSpan`'s container, `<ul>`/`<ol>` nesting in the HTML
/// renderer, a `numbering.xml` part + `<w:numPr>` in DOCX, marker drawing in the PDF flow,
/// and hand-built list editing UI on iOS (`UITextView` has none). Until that model exists,
/// shipping a Lists button would silently lose list semantics on every export — so it is
/// deliberately absent (owner decision rule, Session 2026-07-03).
///
/// Version history:
///   1.0 — PR #127: native representable replacing SwiftUI `TextEditor` (opaque `Font`
///          attributes cannot be introspected outside a live view; concrete
///          `NSFont`/`NSColor` can)
///   1.1 — Session 2026-07-03: visible formatting toolbar on both platforms (bold, italic,
///          underline, colour, link) — formatting no longer reachable only through the
///          system context menus; `.link` attributes ride the existing RTF persistence
///   1.2 — Session 2026-07-03 review fix (macOS): the shared `NSColorPanel` follows
///          keyboard focus across coexisting editors (the manager shows several prose
///          rows plus the introduction editor at once) instead of staying targeted at
///          whichever editor's palette button was clicked last — a pick after switching
///          editors used to silently recolor (and persist) the previous editor's entry;
///          the panel's target is also cleared on editor teardown
///   1.3 — Dynamic Type A2 (iOS): `UITextView.adjustsFontForContentSizeCategory` is enabled
///          so newly typed text tracks the reader's text-size setting, and prose loaded from
///          RTF (which round-trips *concrete* fonts the flag can't rescale) is remapped
///          through `UIFontMetrics` for display. The scaling is display-only — edits are
///          normalised back to a canonical base size before serialising, so stored RTF stays
///          byte-identical across content-size categories and exports/plain-projection are
///          unaffected. macOS `NSTextView` does not Dynamic-Type the same way and is unchanged.
///   1.4 — #1360: an opt-in ``RichTextRestingCap``. An editor that passes one sizes itself —
///          at rest its opening lines, the last ending in an ellipsis wherever the cap falls
///          (its paragraph breaks are drawn as line breaks, ``RichTextRestingText``); while
///          editing a scrolling editor as tall as its text up to the cap's editing height, and
///          never shorter than it rested — and returns to its opening lines when editing ends,
///          but not while the iOS formatting bar's colour picker or link alert has taken focus.
///          Adopted by the collection note block and both introduction editors; the research
///          note body does not opt in and is unchanged. On macOS the text view is now a
///          ``RichTextFocusTextView``, which reports focus and width.
///   1.5 — #1360 review, round 2: every report puts back the paragraph breaks a resting
///          block draws as line breaks, so a change the macOS formatting bar makes to a
///          block at rest is saved with its paragraphs; and a resting macOS block keeps its
///          selection.
///   1.6 — #1447 (macOS): an undo or a redo is reported. AppKit posts no text-did-change for
///          one, so the entry kept the text from before every ⌘Z and ⇧⌘Z — whether the block
///          had focus, another block did, or nothing did. The coordinator marks
///          an edit its storage takes while an undo or redo runs and reports it when the undo
///          manager is done. iOS was not affected: each `UITextView` has its own undo manager,
///          and an undo there reports through `textViewDidChange` (measured on iOS 26.5). Every
///          macOS `RichTextEditor` follows undo, not only a collection's: the introduction in the ⚙
///          Collection popover (measured in a second harness, with the popover open), and the
///          research note editor's body, whose ⌘Z the note it saves had missed the same way (in
///          neither harness).
///   1.7 — MACCOL (#1448, #1477, #1449), macOS: a change to a RESTING block — the formatting bar's — counts its
///          lines again, as a change of width does; a block being edited is measured at the width its text wraps at,
///          less a legacy scroller; a block goes back to rest once focus has moved, not inside
///          `resignFirstResponder`; and ``plainText``, a mode for a plain-text field — no formatting bar, no
///          formatting — which the ⚙ Collection popover's Note uses.
///   1.8 — L86 (#2133), macOS: Tab and Shift-Tab move keyboard focus to the next and the previous control, as
///          Control-Tab and Control-Shift-Tab do, and Option-Tab types a tab (``RichTextTabKey``). Tab used to type a
///          tab into the ⚙ Collection popover's Note and Introduction, saved and printed on the title page, and
///          Shift-Tab did nothing. ``tabTypesTab`` keeps Tab for typing, as a research note's body does.
///   1.9 — L84 (#2131), macOS: ``focusRequest``, a request for keyboard focus. The ⚙ Collection popover passes one for
///          its Note and its Introduction when a part of the collection's preview opens it on one of them, where AppKit
///          gave focus to the popover's first field, the name, scrolled out of view.
///   1.10 — L92, macOS: the editor says when focus lands in its text or on a button of its formatting bar other than
///          by its ``focusRequest`` (``RichTextFocusLanding``), so that the ⚙ Collection popover can bring its Note and
///          its Introduction into view as Tab reaches them
///   1.11 — L191 (#2426): iOS answers ``focusRequest`` too, the caret after the text, so that a tap on a note in the iPad's
///          preview opens its block in Contents for editing, as a click does on the Mac
///   1.12 — L192 (#2366), iOS: Text Color asks for its picker again where iOS has dropped it (``RemoteSheetAsk``)
///   1.13 — L192: words with no color of their own, or a fixed black, can be read in the dark appearance (``RichTextOwnColor``)
///   1.14 — L212: words that change elsewhere, on another device or in another window, are loaded (``RichTextShownWords``)
///   1.15 — L217 (the owner's answer 1128): and words in a dark color are drawn lighter there, and kept as chosen (``RichTextDarkColors``)
struct RichTextEditor: View {
    /// The entry's current RTF body, or `nil` for an empty/plain prose block. Loaded once, and again where it changes and
    /// isn't what the reader has just typed (``RichTextShownWords``).
    let initialRTF: Data?
    /// Plain-text fallback used when `initialRTF` is `nil` (e.g. a pre-3b plain prose entry).
    let plainFallback: String
    /// The resting cap this editor opts into (#1360) — see ``RichTextRestingCap`` — or `nil` for a scrolling editor
    /// its caller sizes with a frame. An editor that opts in sizes itself, so its caller gives it no height frame.
    var restingCap: RichTextRestingCap? = nil
    /// Whether this edits a PLAIN-TEXT field (#1449): no formatting bar (the Mac's above the text, iOS's over the
    /// keyboard) and a text view that takes no formatting — on the Mac `isRichText` off, so a paste arrives as text;
    /// on iOS no Bold, Italic or Underline in the edit menu. The caller saves the plain projection `onChange` hands it.
    /// For a field whose model is a `String`, such as a collection's note, which a stored rich-text property would turn
    /// into a CloudKit schema change.
    var plainText: Bool = false
    /// Whether Tab types a tab character on the Mac, as in a page of writing, rather than moving keyboard focus to the
    /// next control (L86, #2133; ``RichTextTabKey``). Off for a field of a form or a list — a collection's note,
    /// introduction and prose blocks, where a tab prints as nothing reliable — so Tab and Shift-Tab move on and
    /// Option-Tab types a tab. On for a research note's body, which a writer may indent and which types a tab in its
    /// plain mode too; Control-Tab moves on from it, as from any Mac text view. iOS reads it nowhere.
    var tabTypesTab: Bool = false
    /// A request for keyboard focus (L84, #2131): each new value that is not `nil` gives the text view focus, as a
    /// click into it would, once it is in a window. The Mac's ⚙ Collection popover passes the reveal's number for its
    /// Note and its Introduction when a part of the collection's preview opens it on one of them
    /// (``CollectionSettingsRevealEditor``), where AppKit gave focus to the popover's first field, out of view. Since
    /// L191 a note block passes one too, on the Mac and the iPad, when the reader points at the note in the preview
    /// (``CollectionProseRow``).
    var focusRequest: Int? = nil
    /// Called on every edit with the new RTF and its plain-text projection.
    let onChange: (Data?, String) -> Void

    /// Bumped when an opted-in editor's height may have changed — editing began or ended, or a line was gained or
    /// lost while editing — so that SwiftUI asks the representable for its size again (#1360).
    @State private var sizingRevision = 0
    /// What the text view shows (L212).
    @State private var shown = RichTextShownWords()
    /// The text view's identity (L212): a new one loads the words the editor is given.
    @State private var textViewRevision = 0
    /// The request for focus the caller had made when the text view was last replaced (L212). The new one isn't given it again,
    /// or words that came in from another device would take the keyboard.
    @State private var pastFocusRequest: Int?

    #if os(macOS)
    /// Bridges the SwiftUI toolbar to the live `NSTextView` (selection state + actions).
    @StateObject private var controller = RichTextEditorController()

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if !plainText {
                RichTextFormattingBar(controller: controller)
            }
            following(RichTextPlatformEditor(initialRTF: initialRTF, plainFallback: plainFallback,
                                             restingCap: restingCap, plainText: plainText, sizingRevision: sizingRevision,
                                             invalidateSizing: invalidateSizing,
                                             onChange: report, onEditing: shown.opened, controller: controller,
                                             tabTypesTab: tabTypesTab, focusRequest: textViewFocusRequest))
        }
    }
    #else
    var body: some View {
        following(RichTextPlatformEditor(initialRTF: initialRTF, plainFallback: plainFallback,
                                         restingCap: restingCap, plainText: plainText, sizingRevision: sizingRevision,
                                         invalidateSizing: invalidateSizing, onChange: report, onEditing: shown.opened,
                                         focusRequest: textViewFocusRequest))
    }
    #endif

    /// Asks SwiftUI to size the editor again: ``sizingRevision``'s only writer.
    private func invalidateSizing() {
        sizingRevision &+= 1
    }

    // MARK: Words that change elsewhere (L212)

    /// The words the editor is given.
    private var given: RichTextShownWords.Words {
        RichTextShownWords.Words(rich: initialRTF, plain: plainFallback)
    }

    /// `editor`, replaced by a new one when the words it's given change and aren't the ones it shows.
    private func following(_ editor: RichTextPlatformEditor) -> some View {
        editor
            .id(textViewRevision)
            .onAppear { follow() }
            .onChange(of: given) { follow() }
    }

    /// Makes a new text view where the one in place doesn't show the words the editor is given now.
    private func follow() {
        guard shown.mustLoad(given) else { return }
        pastFocusRequest = focusRequest
        textViewRevision += 1
    }

    /// Notes what the reader has made of the text, and hands it to the caller.
    private func report(_ rich: Data?, _ plain: String) {
        shown.reported(RichTextShownWords.Words(rich: rich, plain: plain))
        onChange(rich, plain)
    }

    /// The request for focus the text view has: the caller's, or one of the editor's own, below zero, where the text view took
    /// the place of one that had the keyboard.
    private var textViewFocusRequest: Int? {
        if shown.keepsKeyboard { return -textViewRevision }
        return focusRequest == pastFocusRequest ? nil : focusRequest
    }
}

// MARK: - RichTextShownWords (L212)

/// What an editor's text view shows, so that words from elsewhere can be told from the reader's own.
///
/// A text view loads its words once, so that drawing the view around it again takes nothing away from what the reader types.
/// Words that another device had changed weren't shown, then, and one letter typed there saved the old text, with that letter in
/// it, over the new. So each time the words an editor is given change, it asks here whether the text view shows them already,
/// as it does the reader's own when they come back from where they were stored. Where it doesn't, a new text view loads them.
///
/// Words the reader has typed and not saved don't change under them, since ``OtherWriters`` takes nothing in over those. Once
/// they're saved the editor follows what's stored, whichever device it came from, even where the reader has left the insertion
/// point in the text. It never writes anything back: two devices left open on one note would then answer each other forever.
///
/// A plain object and not a view's own state: it's told of each letter, which needn't draw the editor again, and of focus, which
/// can change while SwiftUI is drawing.
///
/// Version history:
///   1.0 — L212: initial implementation
@MainActor
final class RichTextShownWords {

    /// An editor's words.
    struct Words: Equatable {
        /// With their formatting, or `nil` where there's none to store.
        var rich: Data?
        /// Without it.
        var plain: String

        /// Whether a text view that shows one shows the other. Spaces at either end don't count, since a caller may store the
        /// words without them, and formatting counts only where both have it, since a plain-text field stores none.
        func reads(as other: Words) -> Bool {
            let one = plain.trimmingCharacters(in: .whitespacesAndNewlines)
            guard one == other.plain.trimmingCharacters(in: .whitespacesAndNewlines) else { return false }
            guard !one.isEmpty, let rich, let theirs = other.rich else { return true }
            return rich == theirs
        }
    }

    /// What the text view shows, or `nil` before the first is made.
    private var words: Words?
    /// Whether the text view has the keyboard. Only an editor with a resting cap says so.
    private var isOpen = false
    /// Whether the text view that loads next takes the keyboard, since the one it replaces had it.
    private(set) var keepsKeyboard = false

    /// Says what the reader has made of the text.
    func reported(_ words: Words) { self.words = words }

    /// Says that the text view has taken the keyboard, or given it up.
    func opened(_ isOpen: Bool) {
        self.isOpen = isOpen
        keepsKeyboard = false
    }

    /// Whether a new text view must load `given`, now that the editor is given them.
    func mustLoad(_ given: Words) -> Bool {
        guard let words else {
            self.words = given
            return false
        }
        guard !words.reads(as: given) else { return false }
        self.words = given
        keepsKeyboard = isOpen
        return true
    }
}

// MARK: - RichTextFocusLanding

/// Where a ``RichTextEditor`` says keyboard focus landed in it (L92): in its text, or on a button of its formatting bar,
/// by any move but its own ``RichTextEditor/focusRequest``. The Mac's ⚙ Collection popover puts one in the environment
/// of its Note and its Introduction, naming each editor's part, so that its follower of keyboard focus
/// (`CollectionSettingsFocusFollower`) brings the editor into view as Tab reaches it. A text view is AppKit's, and
/// SwiftUI's focus does not reach it (L84's record), so the editor says it itself. Every other editor has none.
///
/// The focus a request gives is not said: the popover opened by a click in the preview centres the part's field itself
/// (L84), and a second scroll would move it.
struct RichTextFocusLanding {
    /// The ⚙ popover's follower of keyboard focus.
    let follower: CollectionSettingsFocusFollower
    /// The `id` of the view to bring into view: the editor's part.
    let id: AnyHashable

    /// Says that focus landed in the editor.
    @MainActor func landed() {
        follower.bringIntoView(id)
    }
}

extension EnvironmentValues {
    /// Where an editor under it says keyboard focus landed in it (L92), or `nil`: the Mac's ⚙ popover's Note and
    /// Introduction have one.
    @Entry var richTextFocusLanding: RichTextFocusLanding? = nil
}

// MARK: - RichTextRestingCap

/// How a ``RichTextEditor`` that opts in sizes itself (#1360). At rest — when nobody is editing it — it does not
/// scroll, it is as tall as its text up to ``lines`` lines, and a longer text's last line ends in an ellipsis. While it
/// is being edited the cap lifts: it scrolls to follow the caret and is as tall as its text between ``minHeight`` and
/// ``editingMaxHeight`` — but never shorter than it rested (``editingHeight(fitting:resting:)``). Ending the edit
/// restores the cap, scrolled back to the top. Before #1360 the scrolling editor sat at its frame's least height while
/// it was edited; it now grows with its text.
///
/// **Why.** A collection's note block used to be a scrolling text view in a fixed 60–220 pt frame. A long block was cut
/// through a line at the frame's edge with no ellipsis, and one typed in place was left scrolled to its END, because a
/// text view follows the caret and nothing scrolled it back. No scroll indicator said there was more.
///
/// **Why a cap on the same text view, not a read-only preview.** A tap on a resting block puts the caret where it
/// lands and the formatting stays in view, with no second surface: no inspector edits prose, and the Mac leaves prose
/// out of its entry inspector on purpose. The spike that preceded #1360 measured tail truncation in an EDITABLE
/// TextKit 2 text view on both platforms — the ellipsis draws, the fitting height honours the line cap, and both
/// survive lifting and restoring the cap. Nothing here reads `layoutManager`, which would drop the view to TextKit 1.
///
/// **Paragraphs.** A text view's tail truncation draws its ellipsis only when the cut falls INSIDE a paragraph. Where
/// the last line allowed is a blank line between paragraphs, or a paragraph's own last line, it draws those lines
/// clean, with nothing to say there is more — measured on both platforms in review of #1360's first build, over the
/// blank-line-separated paragraphs a real block holds. So at rest the block is drawn as one paragraph:
/// see ``RichTextRestingText``.
///
/// **The cap is layout only.** The text storage keeps every character — at rest a paragraph break is swapped for a
/// line break, one character for one, and swapped back before editing begins — so VoiceOver reads the whole block,
/// editing starts on the text as stored, and the editor reports the text as stored, never the line breaks it draws.
/// That holds for a change made while the block rests, too, which the Mac's formatting bar can make: the report puts
/// the breaks back on a copy (``RichTextRestingText/withBreaksRestored(_:)``).
///
/// Version history:
///   1.0 — #1360: initial implementation
///   1.1 — #1360 review, round 1: ``editingHeight(fitting:resting:)``. At an accessibility text size six resting lines
///          outgrow the editing height (292 pt at AX3 against 220), and beginning to edit used to SHRINK the block; it
///          now keeps at least its resting height.
///   1.2 — #1449: ``noteInPopover``, for the Mac popover's Note
struct RichTextRestingCap: Equatable, Sendable {
    /// The most lines drawn at rest; a text that runs past them ends its last line in an ellipsis.
    let lines: Int
    /// The editor's least height, at rest and while editing — the tap target an empty block keeps.
    let minHeight: CGFloat
    /// The editor's greatest height while editing, past which it scrolls to follow the caret.
    let editingMaxHeight: CGFloat

    /// A note block in the collection outline (``CollectionProseRow``): six lines at rest, and while editing the
    /// 60–220 pt bounds of the frame its row used to carry.
    static let proseBlock = RichTextRestingCap(lines: 6, minHeight: 60, editingMaxHeight: 220)
    /// A collection's introduction in Collection settings (the iPad sheet, the iPhone screen, and the macOS sheet
    /// editor): six lines at rest, and while editing the 80–200 pt bounds of its old frame.
    static let introduction = RichTextRestingCap(lines: 6, minHeight: 80, editingMaxHeight: 200)
    /// A collection's introduction in the macOS manager's ⚙ Collection popover, which is shorter: six lines at rest,
    /// and while editing the 80–180 pt bounds of its old frame.
    static let introductionInPopover = RichTextRestingCap(lines: 6, minHeight: 80, editingMaxHeight: 180)
    /// A collection's note in the macOS manager's ⚙ Collection popover (#1449): six lines at rest, like the
    /// introduction below it, and while editing the 60–140 pt bounds of the `TextEditor` frame it replaces.
    static let noteInPopover = RichTextRestingCap(lines: 6, minHeight: 60, editingMaxHeight: 140)

    /// The editor's height while it is edited, from its text's full height at some width (`fitting`) and the height it
    /// rests at at the same width (`resting`): `fitting`, no less than ``minHeight`` and no more than
    /// ``editingMaxHeight`` — or than `resting`, when that is taller. The cap counts LINES and the editing height POINTS,
    /// so at an accessibility text size the resting lines outgrow the editing height, and without the second bound
    /// beginning to edit would make the block SHORTER, the opposite of lifting its cap.
    func editingHeight(fitting: CGFloat, resting: CGFloat) -> CGFloat {
        min(max(fitting, minHeight), max(editingMaxHeight, resting))
    }
}

// MARK: - RichTextRestingText

/// The text a resting editor DRAWS (#1360): its paragraph breaks swapped for line breaks (U+2028), so the whole block
/// lays out as one paragraph and tail truncation — which draws its ellipsis only for a cut inside a paragraph — draws
/// it wherever the cap falls. Lines break where they did and blank lines stay blank, and each swap is one UTF-16 unit
/// for one, so every character keeps its index and its attributes. A break after the text's last visible character is
/// left alone: past it there is nothing more to mark. Where the cap falls on a blank line the ellipsis ends the line
/// above it, one line short of the cap: iOS lays the text out that way itself, and the Mac is made to (see the macOS
/// ``RichTextRestingLayout``).
///
/// Each swapped character carries ``replacedBreak``, holding the break it replaced, and ``restoreBreaks(in:)`` puts
/// back exactly those — a line break the reader typed or pasted is never touched. The swap is made on the text storage
/// directly, never through the text view's editing path, so the swap itself is not reported and cannot be undone. A
/// CR-LF pair is left as it is, so a block holding one can still rest on a clean line at that break.
///
/// **A resting block can still be changed, and what it reports must not carry the swap.** The Mac's formatting bar sits
/// above every block and its buttons take no focus, so Bold, Italic, Underline, Link or a colour applies to the text
/// view's kept selection while the block rests, and the change is reported from a storage holding line breaks. Before
/// review round 2 it was reported as drawn, the block's paragraphs were saved as one, and every export merged them.
/// So the editor reports ``withBreaksRestored(_:)``: the breaks back, on a copy, and the resting block left as drawn.
///
/// Version history:
///   1.0 — #1360 review, round 1: initial implementation
///   1.1 — #1360 review, round 2: ``withBreaksRestored(_:)``, which the editor's report goes through
enum RichTextRestingText {
    /// Marks a paragraph break drawn as a line break; its value is the break it replaced, as a `String`.
    static let replacedBreak = NSAttributedString.Key("FRUSRestingParagraphBreak")
    /// LINE SEPARATOR: it ends a line without ending the paragraph.
    private static let lineSeparator: unichar = 0x2028

    /// Swaps every paragraph break before `text`'s last visible character for a line break, in place. Swapping a text
    /// already swapped changes nothing.
    static func drawBreaksAsLines(in text: NSMutableAttributedString) {
        restoreBreaks(in: text)
        let string = text.string as NSString
        let visible = string.rangeOfCharacter(from: CharacterSet.whitespacesAndNewlines.inverted, options: .backwards)
        guard visible.location != NSNotFound else { return }
        var breaks: [(index: Int, original: String)] = []
        for index in 0..<visible.location {
            let unit = string.character(at: index)
            let isBreak: Bool
            switch unit {
            case 0x0A: isBreak = index == 0 || string.character(at: index - 1) != 0x0D
            case 0x0D: isBreak = string.character(at: index + 1) != 0x0A
            case 0x2029, 0x0085: isBreak = true
            default: isBreak = false
            }
            if isBreak { breaks.append((index, String(utf16CodeUnits: [unit], count: 1))) }
        }
        guard !breaks.isEmpty else { return }
        let separator = String(utf16CodeUnits: [lineSeparator], count: 1)
        text.beginEditing()
        for (index, original) in breaks {
            let range = NSRange(location: index, length: 1)
            text.replaceCharacters(in: range, with: separator)
            text.addAttribute(replacedBreak, value: original, range: range)
        }
        text.endEditing()
    }

    /// Puts back every paragraph break ``drawBreaksAsLines(in:)`` swapped, in place, and clears their marks.
    static func restoreBreaks(in text: NSMutableAttributedString) {
        var swapped: [(range: NSRange, original: String)] = []
        text.enumerateAttribute(replacedBreak, in: NSRange(location: 0, length: text.length)) { value, range, _ in
            if let original = value as? String, (original as NSString).length == 1 { swapped.append((range, original)) }
        }
        guard !swapped.isEmpty else { return }
        text.beginEditing()
        for (range, original) in swapped {
            text.removeAttribute(replacedBreak, range: range)
            for index in range.location..<NSMaxRange(range)
            where (text.string as NSString).character(at: index) == lineSeparator {
                text.replaceCharacters(in: NSRange(location: index, length: 1), with: original)
            }
        }
        text.endEditing()
    }

    /// A copy of `text` as it rests — to measure the resting height of a text that is being edited.
    static func withBreaksDrawnAsLines(_ text: NSAttributedString) -> NSAttributedString {
        let copy = NSMutableAttributedString(attributedString: text)
        drawBreaksAsLines(in: copy)
        return copy
    }

    /// `text` as it is stored: a copy with every paragraph break ``drawBreaksAsLines(in:)`` swapped put back, or `text`
    /// itself when it holds no swapped break. What the editor reports, so a change made to a RESTING block is saved
    /// with its paragraphs, and the block goes on drawing its breaks as lines.
    static func withBreaksRestored(_ text: NSAttributedString) -> NSAttributedString {
        var swapped = false
        text.enumerateAttribute(replacedBreak, in: NSRange(location: 0, length: text.length)) { value, _, stop in
            if value != nil {
                swapped = true
                stop.pointee = true
            }
        }
        guard swapped else { return text }
        let copy = NSMutableAttributedString(attributedString: text)
        restoreBreaks(in: copy)
        return copy
    }
}

// MARK: - RichTextOwnColor

/// The color a note's words are shown in where the reader gave them none: the text's own, which is black in the light
/// appearance and white in the dark one (L192).
///
/// Letters typed in the editor carry that color by name, `textColor` on the Mac and `labelColor` on iPhone and iPad. Other
/// words don't. Those from a file or a script carry no color, and neither does a text stored without its formatting, as the ⚙
/// popover's Note is. And UIKit doesn't know the Mac's name: it reads the black beside it, so on an iPhone every word typed on
/// a Mac is a fixed black, and is stored as one once the note is changed there. AppKit and UIKit draw both kinds black whatever
/// the appearance, so on a dark window they stood black on near-black, 1.2 to 1.4 to 1.
///
/// **What's stored doesn't change.** The words are marked with ``replaced``, which holds the color they came with, and the
/// editor reports ``takenBack(from:)``: each word with that color again, unless the reader has given it another since. It's
/// how a resting block reports its paragraph breaks (``RichTextRestingText``). Black is what the exports take for no color
/// (`CollectionProse.hexColor(_:)`), so the editor and an export agree on which words have one.
///
/// **What's typed among such words is stored as they are, and the two platforms get there differently.** AppKit gives a typed
/// letter every attribute of the letter before it, the mark too, so the Mac needs nothing more. UIKit leaves out the attributes
/// it doesn't know (measured on iOS 27.0), so on iPhone and iPad a letter that comes in with no mark takes that letter's
/// (``markArrivals(in:of:)``). Left alone it would look no different, but it would be stored in the text's own color and cut in
/// two the run of words that it stands in. And an export looks for a blank line within a run (`CollectionProse.append`), so a
/// Return typed beside another would start no new paragraph there.
///
/// **Why not AppKit's own way.** `usesAdaptiveColorMappingForDarkAppearance` turns the brightness of every color around, the
/// reader's own too. A pink that can be read on a dark window (11 to 1) came out at 2.3 to 1, and a color picked there wasn't
/// the one shown. Apple's header says that it may not suit an editor of rich text.
///
/// Version history:
///   1.0 — L192: initial implementation
enum RichTextOwnColor {
    /// Marks words shown in the text's own color. Its value is the color they're stored with, or `NSNull` for none.
    static let replaced = NSAttributedString.Key("FRUSReplacedTextColor")

    #if os(macOS)
    /// The text's own color.
    static var own: NSColor { .textColor }

    /// Whether `color` is a black that stays black in the dark appearance. A color known by its name follows it.
    private static func isFixedBlack(_ color: NSColor) -> Bool {
        color.type == .componentBased && CollectionProse.hexColor(color) == nil
    }
    #else
    /// The text's own color.
    static var own: UIColor { .label }

    /// Whether `color` is a black that stays black in the dark appearance.
    private static func isFixedBlack(_ color: UIColor) -> Bool {
        let light = color.resolvedColor(with: UITraitCollection(userInterfaceStyle: .light))
        let dark = color.resolvedColor(with: UITraitCollection(userInterfaceStyle: .dark))
        return light == dark && CollectionProse.hexColor(color) == nil
    }
    #endif

    /// Shows the words of `text` that have no color, or a fixed black, in the text's own, in place. A text already shown so
    /// is left as it is.
    static func give(in text: NSMutableAttributedString) {
        var words: [(range: NSRange, stored: Any)] = []
        text.enumerateAttribute(.foregroundColor, in: NSRange(location: 0, length: text.length)) { value, range, _ in
            #if os(macOS)
            let color = value as? NSColor
            #else
            let color = value as? UIColor
            #endif
            if color.map(isFixedBlack) ?? true { words.append((range, color ?? NSNull())) }
        }
        guard !words.isEmpty else { return }
        text.beginEditing()
        for (range, stored) in words {
            text.addAttribute(.foregroundColor, value: own, range: range)
            text.addAttribute(replaced, value: stored, range: range)
        }
        text.endEditing()
    }

    /// A copy of `text` as the editor shows it (``give(in:)``).
    static func given(to text: NSAttributedString) -> NSAttributedString {
        let copy = NSMutableAttributedString(attributedString: text)
        #if os(iOS)
        // First, while nothing beside them is marked: words stored in the text's own color are marked with it.
        markArrivals(in: NSRange(location: 0, length: copy.length), of: copy)
        #endif
        give(in: copy)
        return copy
    }

    #if os(iOS)
    /// Marks each word in `range` of `text` that is in the text's own color and has no mark, as one that has just come in has
    /// none: with the mark of the letter before it, or at the start of the text with that of the letter after, as UIKit chooses
    /// a typed letter's color. Where that letter has none, the word is stored in the text's own color.
    ///
    /// Every word that was there already is marked or has a color of its own, so a range may reach past what came in, as it
    /// does where a resting block's breaks are swapped (``RichTextRestingText``).
    static func markArrivals(in range: NSRange, of text: NSMutableAttributedString) {
        var arrivals: [NSRange] = []
        text.enumerateAttributes(in: range) { its, words, _ in
            if its[replaced] == nil, its[.foregroundColor] as? UIColor == own { arrivals.append(words) }
        }
        for words in arrivals {
            let beside = words.location > 0 ? words.location - 1 : NSMaxRange(words)
            let mark = beside < text.length ? text.attribute(replaced, at: beside, effectiveRange: nil) : nil
            text.addAttribute(replaced, value: mark ?? own, range: words)
        }
    }
    #endif

    /// `text` as it's stored: a copy in which each word that ``give(in:)`` marked has the color it came with, or none. A
    /// color given since stays. It's `text` itself where no word is marked.
    static func takenBack(from text: NSAttributedString) -> NSAttributedString {
        var words: [(range: NSRange, stored: Any)] = []
        text.enumerateAttribute(replaced, in: NSRange(location: 0, length: text.length)) { value, range, _ in
            if let value { words.append((range, value)) }
        }
        guard !words.isEmpty else { return text }
        let copy = NSMutableAttributedString(attributedString: text)
        for (range, stored) in words {
            copy.removeAttribute(replaced, range: range)
            text.enumerateAttribute(.foregroundColor, in: range) { value, part, _ in
                guard (value as? NSObject) == own else { return }
                if stored is NSNull {
                    copy.removeAttribute(.foregroundColor, range: part)
                } else {
                    copy.addAttribute(.foregroundColor, value: stored, range: part)
                }
            }
        }
        return copy
    }
}

// MARK: - RichTextTabKey

/// What the Tab keys do in a ``RichTextEditor`` on the Mac (L86, #2133): the rule the macOS text view's coordinator
/// answers them by, in a type both platforms compile, so that the unit target, which runs on iOS, tests it.
///
/// **Why.** A text view takes Tab as text and ignores Shift-Tab. In the ⚙ Collection popover's Note and Introduction Tab
/// typed a tab character — saved with the collection and printed on its title page — and Shift-Tab did nothing; only
/// Control-Tab left (R9b, 2026-12-02). A collection's note, introduction and prose blocks are fields of a form or a
/// list, and a tab in them prints as nothing reliable: the HTML export collapses it to a space, and the Word export
/// writes it as a bare character in its run, never as a tab (`<w:tab/>`). So there Tab and Shift-Tab move to the next
/// and the previous control, as Control-Tab and Control-Shift-Tab do, and Option-Tab — AppKit's own key for a tab where
/// Tab moves focus — types one. An editor that keeps Tab for typing (``RichTextEditor/tabTypesTab``), a research note's
/// body, is left to the text view, as it was.
///
/// **The commands.** The text view's delegate hears each key as the text system's command, a selector's name: Tab is
/// `insertTab:`, Shift-Tab `insertBacktab:`, Option-Tab `insertTabIgnoringFieldEditor:`, and Control-Tab and
/// Control-Shift-Tab `selectNextKeyView:` and `selectPreviousKeyView:`, which the editor leaves to the text view and
/// sends itself to move focus, so that Tab lands where Control-Tab lands. Measured on macOS 27.2 in a scratch app hosting
/// this editor; there AppKit typed a LINE BREAK for Option-Tab in a rich text view (a plain one typed a tab), so the
/// editor types the tab itself.
///
/// Version history:
///   1.0 — L86 (#2133): initial implementation
enum RichTextTabKey: Equatable, Sendable {
    /// Move keyboard focus to the next control, as Control-Tab does.
    case nextControl
    /// Move keyboard focus to the previous control, as Control-Shift-Tab does.
    case previousControl
    /// Type a tab character.
    case typeTab

    /// What an editor does for the text system's command `command`, a selector's name such as `insertTab:`, or `nil` to
    /// leave the command to the text view: every command of an editor whose Tab types a tab (`tabTypesTab`), and every
    /// command but the three Tab keys' of any other.
    static func action(for command: String, tabTypesTab: Bool) -> RichTextTabKey? {
        guard !tabTypesTab else { return nil }
        switch command {
        case "insertTab:": return .nextControl
        case "insertBacktab:": return .previousControl
        case "insertTabIgnoringFieldEditor:": return .typeTab
        default: return nil
        }
    }
}

#if os(iOS)
// MARK: - RichTextRestingLayout (iOS)

/// The two layouts an opted-in iOS editor moves between (#1360), and the size it hands SwiftUI in each. The
/// representable's coordinator calls ``rest(_:cap:)`` and ``lift(_:)`` when editing ends and begins, and its
/// `sizeThatFits` calls ``size(for:of:cap:editing:)``; the representable is private, so this is where tests reach the
/// arithmetic it uses.
@MainActor
enum RichTextRestingLayout {
    /// Puts `textView` at rest under `cap`: its paragraph breaks drawn as line breaks (``RichTextRestingText``),
    /// scrolling off, at most `cap.lines` lines with the last ending in an ellipsis, and scrolled back to the top —
    /// where following the caret may have left it scrolled to the end.
    static func rest(_ textView: UITextView, cap: RichTextRestingCap) {
        RichTextRestingText.drawBreaksAsLines(in: textView.textStorage)
        textView.textContainer.maximumNumberOfLines = cap.lines
        textView.textContainer.lineBreakMode = .byTruncatingTail
        textView.isScrollEnabled = false
        textView.setContentOffset(CGPoint(x: -textView.adjustedContentInset.left,
                                          y: -textView.adjustedContentInset.top), animated: false)
    }

    /// Lifts the cap for editing: the paragraph breaks back, every line, word-wrapped, and scrolling on. The selection
    /// the reader's tap placed is kept, and the resting mark is kept out of what they type next.
    static func lift(_ textView: UITextView) {
        let selection = textView.selectedRange
        RichTextRestingText.restoreBreaks(in: textView.textStorage)
        if textView.typingAttributes[RichTextRestingText.replacedBreak] != nil {
            textView.typingAttributes[RichTextRestingText.replacedBreak] = nil
        }
        if textView.selectedRange != selection, NSMaxRange(selection) <= textView.textStorage.length {
            textView.selectedRange = selection
        }
        textView.textContainer.maximumNumberOfLines = 0
        textView.textContainer.lineBreakMode = .byWordWrapping
        textView.isScrollEnabled = true
    }

    /// The editor's height at `width`: its text's height under the container's current cap, rounded up and no less than
    /// `cap.minHeight` — and while `editing`, bounded by ``RichTextRestingCap/editingHeight(fitting:resting:)``, so
    /// never under the height the text rests at.
    static func height(of textView: UITextView, width: CGFloat, cap: RichTextRestingCap, editing: Bool) -> CGFloat {
        let fitting = max(fittingHeight(of: textView, width: width), cap.minHeight)
        guard editing, fitting > cap.editingMaxHeight else { return fitting }
        return cap.editingHeight(fitting: fitting, resting: restingHeight(of: textView, width: width, cap: cap))
    }

    /// The height `textView`'s text would rest at under `cap` at `width`, asked while the live view is being edited and
    /// its text has outgrown the editing height. Measured on ``probe`` given the resting text, because the live view's
    /// cap is lifted, and capping it to measure would lay out again the text the reader is typing into.
    static func restingHeight(of textView: UITextView, width: CGFloat, cap: RichTextRestingCap) -> CGFloat {
        probe.textContainerInset = textView.textContainerInset
        probe.textContainer.lineFragmentPadding = textView.textContainer.lineFragmentPadding
        probe.attributedText = RichTextRestingText.withBreaksDrawnAsLines(textView.attributedText ?? NSAttributedString())
        probe.isScrollEnabled = false
        probe.textContainer.maximumNumberOfLines = cap.lines
        probe.textContainer.lineBreakMode = .byTruncatingTail
        return max(fittingHeight(of: probe, width: width), cap.minHeight)
    }

    /// The text view ``restingHeight(of:width:cap:)`` measures on. Never on screen.
    private static let probe = UITextView()

    /// `textView`'s text height at `width` under its container's current settings, rounded up.
    private static func fittingHeight(of textView: UITextView, width: CGFloat) -> CGFloat {
        textView.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude)).height.rounded(.up)
    }

    /// The size the representable hands SwiftUI: the offered width and ``height(of:width:cap:editing:)``,
    /// whatever height is offered, since a capped editor is as tall as its lines. `nil` — SwiftUI's own sizing —
    /// when no finite width is offered, because text laid out at an unbounded width would be one line long.
    static func size(for proposal: ProposedViewSize, of textView: UITextView,
                     cap: RichTextRestingCap, editing: Bool) -> CGSize? {
        guard let width = proposal.width, width.isFinite, width > 0 else { return nil }
        return CGSize(width: width, height: height(of: textView, width: width, cap: cap, editing: editing))
    }
}
#endif

#if os(macOS)
// MARK: - RichTextRestingLayout (macOS)

/// The two layouts an opted-in macOS editor moves between (#1360), and the size it hands SwiftUI in each — the twin of
/// the iOS type of the same name, over the `NSScrollView` that holds the text view. At rest the scroller is hidden and
/// the text view is exactly as tall as its capped lines, so there is nothing to scroll.
///
/// **One case the Mac needs that iOS does not.** Even with the paragraph breaks drawn as line breaks
/// (``RichTextRestingText``), a cap that falls on a BLANK line draws no ellipsis on the Mac: TextKit drops the blank line
/// and draws the line above it clean, where iOS draws the ellipsis on it (both measured, TextKit 2, macOS 27 and iOS
/// 26.5). So the Mac rests one line short in that case — ``restingLines(of:width:cap:)`` — and counts again when its
/// width changes, since a new width moves every line.
@MainActor
enum RichTextRestingLayout {
    /// Puts the editor at rest under `cap`: its paragraph breaks drawn as line breaks, at most
    /// ``restingLines(of:width:cap:)`` lines with the last ending in an ellipsis, no scroller, and scrolled back to the
    /// top. The selection is kept, as `NSTextView` keeps it when focus goes: swapping the breaks moved a selection
    /// lying between two of them to a caret after the last (measured, TextKit 2 on macOS 27), where one before the
    /// first or after the last stayed put.
    static func rest(_ scrollView: NSScrollView, cap: RichTextRestingCap) {
        guard let textView = scrollView.documentView as? NSTextView else { return }
        let selection = textView.selectedRanges
        if let storage = textView.textStorage { RichTextRestingText.drawBreaksAsLines(in: storage) }
        if textView.selectedRanges != selection { textView.selectedRanges = selection }
        textView.textContainer?.lineBreakMode = .byTruncatingTail
        textView.textContainer?.maximumNumberOfLines = restingLines(of: textView, width: scrollView.frame.width,
                                                                    cap: cap)
        scrollView.hasVerticalScroller = false
        textView.sizeToFit()
        scrollView.contentView.scroll(to: .zero)
        scrollView.reflectScrolledClipView(scrollView.contentView)
    }

    /// Counts again the lines a resting editor draws, at its current width.
    static func recount(_ scrollView: NSScrollView, cap: RichTextRestingCap) {
        guard let textView = scrollView.documentView as? NSTextView else { return }
        let lines = restingLines(of: textView, width: scrollView.frame.width, cap: cap)
        guard textView.textContainer?.maximumNumberOfLines != lines else { return }
        textView.textContainer?.maximumNumberOfLines = lines
        // A new line count alone does not lay out again the lines already laid out at this width, and neither does
        // invalidating them: measured, both kept the old truncation and drew no ellipsis until the viewport was laid
        // out again.
        if let layout = textView.textLayoutManager {
            layout.invalidateLayout(for: layout.documentRange)
            layout.textViewportLayoutController.layoutViewport()
        }
        textView.sizeToFit()
    }

    /// Lifts the cap for editing: the paragraph breaks back, every line, word-wrapped, with the scroller back. The
    /// selection the reader's click placed is kept, and the resting mark is kept out of what they type next.
    static func lift(_ scrollView: NSScrollView) {
        guard let textView = scrollView.documentView as? NSTextView else { return }
        let selection = textView.selectedRanges
        if let storage = textView.textStorage { RichTextRestingText.restoreBreaks(in: storage) }
        if textView.typingAttributes[RichTextRestingText.replacedBreak] != nil {
            textView.typingAttributes[RichTextRestingText.replacedBreak] = nil
        }
        if textView.selectedRanges != selection { textView.selectedRanges = selection }
        textView.textContainer?.maximumNumberOfLines = 0
        textView.textContainer?.lineBreakMode = .byWordWrapping
        scrollView.hasVerticalScroller = true
        textView.sizeToFit()
    }

    /// The editor's height at `width`: its text's height — capped at `cap.lines` at rest — no less than `cap.minHeight`,
    /// and while `editing` bounded by ``RichTextRestingCap/editingHeight(fitting:resting:)``, so never under the height
    /// the text rests at.
    static func height(of textView: NSTextView, width: CGFloat, cap: RichTextRestingCap, editing: Bool) -> CGFloat {
        let text = textView.attributedString()
        guard editing else {
            return max(textHeight(of: text, like: textView, width: width, lines: cap.lines), cap.minHeight)
        }
        let fitting = max(textHeight(of: text, like: textView, width: width, lines: 0), cap.minHeight)
        guard fitting > cap.editingMaxHeight else { return fitting }
        let resting = textHeight(of: RichTextRestingText.withBreaksDrawnAsLines(text), like: textView, width: width,
                                 lines: cap.lines)
        return cap.editingHeight(fitting: fitting, resting: max(resting, cap.minHeight))
    }

    /// The lines a resting editor draws at `width`: `cap.lines`, or fewer when the cap would fall on a blank line —
    /// which the Mac draws no ellipsis on. A blank last line adds no height to the capped layout, so the count steps
    /// back while one line fewer is just as tall. Only when the text runs past the cap: a text that fits has no
    /// ellipsis to draw.
    static func restingLines(of textView: NSTextView, width: CGFloat, cap: RichTextRestingCap) -> Int {
        let text = RichTextRestingText.withBreaksDrawnAsLines(textView.attributedString())
        let capped = textHeight(of: text, like: textView, width: width, lines: cap.lines)
        guard capped < textHeight(of: text, like: textView, width: width, lines: 0) else { return cap.lines }
        var lines = cap.lines
        while lines > 1, textHeight(of: text, like: textView, width: width, lines: lines - 1) == capped {
            lines -= 1
        }
        return lines
    }

    /// The height `text` takes laid out as in `textView` at `width` in at most `lines` lines (`0`: every line), insets
    /// included. Measured on a scratch TextKit 2 stack over a copy of the text, so asking for a size never lays out,
    /// resizes or downgrades the live text view.
    static func textHeight(of text: NSAttributedString, like textView: NSTextView, width: CGFloat,
                           lines: Int) -> CGFloat {
        let inset = textView.textContainerInset
        let content = NSTextContentStorage()
        content.attributedString = text
        let layout = NSTextLayoutManager()
        content.addTextLayoutManager(layout)
        let container = NSTextContainer(size: NSSize(width: max(width - 2 * inset.width, 1),
                                                     height: .greatestFiniteMagnitude))
        container.lineFragmentPadding = textView.textContainer?.lineFragmentPadding ?? container.lineFragmentPadding
        container.maximumNumberOfLines = lines
        container.lineBreakMode = lines > 0 ? .byTruncatingTail : .byWordWrapping
        layout.textContainer = container
        layout.ensureLayout(for: layout.documentRange)
        return (layout.usageBoundsForTextContainer.height + 2 * inset.height).rounded(.up)
    }

    /// The size the representable hands SwiftUI: the offered width and ``height(of:width:cap:editing:)`` measured at the
    /// width the text wraps at in that frame (``textWidth(of:frameWidth:)``), or `nil` — SwiftUI's own sizing — when no
    /// finite width is offered.
    static func size(for proposal: ProposedViewSize, of scrollView: NSScrollView,
                     cap: RichTextRestingCap, editing: Bool) -> CGSize? {
        guard let width = proposal.width, width.isFinite, width > 0,
              let textView = scrollView.documentView as? NSTextView else { return nil }
        return CGSize(width: width, height: height(of: textView, width: textWidth(of: scrollView, frameWidth: width),
                                                   cap: cap, editing: editing))
    }

    /// The width the text wraps at in `scrollView` were its frame `frameWidth` wide: the frame, less the vertical
    /// scroller the scroll view draws, in the style it draws it (#1448).
    ///
    /// **Why.** While a block is edited its scroller is on (``lift(_:)``). An overlay scroller floats over the text and
    /// takes no width, but a legacy one — System Settings' *Show scroll bars: Always*, or *Automatically* with a mouse
    /// attached — takes its own width out of the clip view, so the text wraps narrower than the frame. Measured at the
    /// frame's width, an edited block came out a line short and scrolled by that line: a block needing 76 pt was sized
    /// 60 pt beside a 17 pt legacy scroller (the lane's Mac harness, macOS 27). At rest the scroller is off, and this is
    /// the frame's width.
    static func textWidth(of scrollView: NSScrollView, frameWidth: CGFloat) -> CGFloat {
        NSScrollView.contentSize(forFrameSize: NSSize(width: frameWidth, height: max(scrollView.frame.height, 1)),
                                 horizontalScrollerClass: nil,
                                 verticalScrollerClass: scrollView.hasVerticalScroller ? NSScroller.self : nil,
                                 borderType: scrollView.borderType,
                                 controlSize: .regular,
                                 scrollerStyle: scrollView.scrollerStyle).width
    }
}

// MARK: - RichTextFocusTextView (macOS)

/// The macOS editor's text view: an `NSTextView` that says when it takes and gives up focus, which is when an editor
/// with a resting cap (#1360) lifts the cap and restores it. AppKit's own `textDidBeginEditing` arrives with the first
/// CHANGE, not with focus, so a reader who clicked into a resting block and moved the caret down would have walked into
/// lines the cap was hiding. It also says when its width changes, which is when a resting editor counts its lines again.
final class RichTextFocusTextView: NSTextView {
    /// Called with `true` when the view takes focus and `false` when it gives it up.
    var onFocusChange: ((Bool) -> Void)?
    /// Called when the view takes focus by any move but a request for it (L92): Tab, Shift-Tab or a click.
    var onFocusLanded: (() -> Void)?
    /// Called when the view's width changes.
    var onWidthChange: (() -> Void)?
    /// Whether the view takes keyboard focus as it moves into a window (L84): a request for focus
    /// (``RichTextEditor/focusRequest``) made before it had one, as the Mac's popover builds it.
    var takesFocusInWindow = false
    /// Whether the focus the view is taking is a request's (L92), which ``onFocusLanded`` does not report.
    private var takingRequestedFocus = false

    /// Moves into a window as `NSTextView` does, then takes focus there if a request waits for one (L84).
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard takesFocusInWindow, let window else { return }
        takesFocusInWindow = false
        takeRequestedFocus(in: window)
    }

    /// Takes keyboard focus in `window` for a request (``RichTextEditor/focusRequest``, L84), unreported (L92).
    func takeRequestedFocus(in window: NSWindow) {
        takingRequestedFocus = true
        window.makeFirstResponder(self)
        takingRequestedFocus = false
    }

    /// Resizes as `NSTextView` does, then reports a change of width.
    override func setFrameSize(_ newSize: NSSize) {
        let widthChanged = abs(newSize.width - frame.width) > 0.5
        super.setFrameSize(newSize)
        if widthChanged { onWidthChange?() }
    }

    /// Takes focus as `NSTextView` does, then reports it when it took, and, unless a request gave it, that it landed.
    override func becomeFirstResponder() -> Bool {
        let became = super.becomeFirstResponder()
        if became {
            onFocusChange?(true)
            if !takingRequestedFocus { onFocusLanded?() }
        }
        return became
    }

    /// Gives up focus as `NSTextView` does, then reports it when it went.
    override func resignFirstResponder() -> Bool {
        let resigned = super.resignFirstResponder()
        if resigned { onFocusChange?(false) }
        return resigned
    }
}
#endif

// MARK: - RichTextPlatformEditor

/// The platform representable behind ``RichTextEditor``: wraps `NSTextView` (macOS) /
/// `UITextView` (iOS) and serialises every edit back to `(rtf, plainText)`.
private struct RichTextPlatformEditor {
    /// The entry's current RTF body (loaded once), or `nil` for an empty/plain prose block.
    let initialRTF: Data?
    /// Plain-text fallback used when `initialRTF` is `nil` (e.g. a pre-3b plain prose entry).
    let plainFallback: String
    /// The resting cap (#1360), or `nil` for an editor that always scrolls and is sized by its caller.
    let restingCap: RichTextRestingCap?
    /// Whether the editor edits a plain-text field and offers no formatting (``RichTextEditor/plainText``, #1449).
    let plainText: Bool
    /// ``RichTextEditor``'s sizing revision. Read nowhere: it is carried so that a bump is a change to this view, and
    /// SwiftUI asks it for its size again.
    let sizingRevision: Int
    /// Bumps ``sizingRevision``.
    let invalidateSizing: () -> Void
    /// Called on every edit with the new RTF and its plain-text projection.
    let onChange: (Data?, String) -> Void
    /// Called as a capped editor is opened for editing, and as it goes back to rest (``RichTextShownWords``, L212).
    let onEditing: ((Bool) -> Void)?
    #if os(macOS)
    /// The toolbar bridge — given the live text view once it exists.
    let controller: RichTextEditorController
    /// Whether Tab types a tab rather than moving focus (``RichTextEditor/tabTypesTab``, L86).
    let tabTypesTab: Bool
    #endif
    /// A request for keyboard focus (``RichTextEditor/focusRequest``, L84; on iOS since L191).
    let focusRequest: Int?

    /// The initial attributed content — from RTF, else a legacy Phase 3b JSON blob (converted
    /// with its bold/italic intact, so pre-RTF prose loads faithfully and the first edit
    /// re-saves it as RTF), else the plain fallback.
    ///
    /// On iOS the loaded fonts are additionally remapped through `UIFontMetrics` for **display**
    /// (see ``displayScaledForDynamicType(_:)``): RTF round-trips *concrete* fonts (e.g.
    /// `systemFont(ofSize: 13)`), which `adjustsFontForContentSizeCategory` cannot rescale on
    /// its own, so without this step existing prose ignores the reader's text-size setting. The
    /// scaling is display-only — ``report(_:)`` normalises fonts back to their base size before
    /// serialising, so stored RTF stays independent of the content-size category.
    ///
    /// Words with no color of their own are shown in the text's (``RichTextOwnColor``, L192), for display only as well.
    fileprivate func initialAttributed() -> NSAttributedString {
        let base: NSAttributedString = {
            if let stored = initialRTF {
                if let ns = ProseRichText.decodedRTF(stored) { return ns }
                if let legacy = ProseRichText.legacyNSAttributedString(fromJSON: stored) { return legacy }
            }
            return NSAttributedString(string: plainFallback)
        }()
        let shown = RichTextOwnColor.given(to: base)
        #if os(iOS)
        return Self.displayScaledForDynamicType(shown)
        #else
        return shown
        #endif
    }

    /// Serialises the text view's storage to `(rtf, plainText)` and reports it — every report, on both platforms.
    ///
    /// A resting editor's storage draws its paragraph breaks as line breaks (#1360); they are put back here, on a copy,
    /// before anything is serialised (``RichTextRestingText/withBreaksRestored(_:)``). A block can be changed while it
    /// rests — the Mac's formatting bar acts on a text view without focus — and reporting the storage as drawn saved
    /// its paragraphs as one.
    ///
    /// On iOS the display fonts carry `UIFontMetrics`-scaled point sizes (see
    /// ``initialAttributed()``); they are normalised back to their base size here so the stored
    /// RTF never bakes in the reader's current Dynamic Type setting. Bold/italic/underline/colour/
    /// link — everything the exporters and the plain projection read — is preserved, so exports
    /// and `CollectionProse` are unaffected by the display scaling.
    fileprivate func report(_ storage: NSAttributedString) {
        let stored = RichTextRestingText.withBreaksRestored(storage)
        let colored = RichTextOwnColor.takenBack(from: stored)
        #if os(iOS)
        let toStore = Self.baseNormalizedForStorage(colored)
        #else
        let toStore = colored
        #endif
        let rtf = try? toStore.data(from: NSRange(location: 0, length: toStore.length),
                                    documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf])
        onChange(rtf, toStore.string)
    }
}

#if os(iOS)
extension RichTextPlatformEditor {
    /// The text style whose `UIFontMetrics` drives display scaling. `.body` is the idiomatic
    /// reference style for scaling arbitrary body prose and tracks the editor's `.callout`
    /// typing font closely.
    fileprivate static var proseMetricsStyle: UIFont.TextStyle { .body }

    /// The canonical point size all fonts collapse to for storage. The exporters and
    /// `CollectionProse` read only *traits* (bold/italic), underline, colour, and link from a
    /// run's font — never its point size — so pinning a single base size for storage is
    /// semantically lossless and makes the serialised RTF fully deterministic (identical bytes
    /// at every Dynamic Type setting). 13 pt is the historical body size these entries were
    /// authored at.
    fileprivate static var storageBaseSize: CGFloat { 13 }

    /// A copy of `attributed` with every `.font` run remapped through `UIFontMetrics` so the
    /// concrete point sizes RTF stored become Dynamic-Type responsive. Symbolic traits (bold/
    /// italic) and every other attribute are preserved; only the point size changes. Runs
    /// without a `.font` are given the metrics-scaled base font so plain-text prose scales too.
    fileprivate static func displayScaledForDynamicType(_ attributed: NSAttributedString) -> NSAttributedString {
        let metrics = UIFontMetrics(forTextStyle: proseMetricsStyle)
        let baseFont = UIFont.preferredFont(forTextStyle: .callout)
        let result = NSMutableAttributedString(attributedString: attributed)
        let full = NSRange(location: 0, length: result.length)
        result.enumerateAttribute(.font, in: full, options: []) { value, range, _ in
            let source = (value as? UIFont) ?? baseFont
            result.addAttribute(.font, value: metrics.scaledFont(for: source), range: range)
        }
        return result
    }

    /// Strips display scaling for storage: every `.font` run is reset to ``storageBaseSize``
    /// while its symbolic traits are preserved, so the serialised RTF is byte-identical
    /// regardless of the reader's Dynamic Type setting. All non-font attributes (underline,
    /// colour, link) are untouched. Point size carries no semantics the exporters read, so this
    /// collapse is lossless for every downstream consumer.
    fileprivate static func baseNormalizedForStorage(_ attributed: NSAttributedString) -> NSAttributedString {
        let result = NSMutableAttributedString(attributedString: attributed)
        let full = NSRange(location: 0, length: result.length)
        result.enumerateAttribute(.font, in: full, options: []) { value, range, _ in
            guard let font = value as? UIFont else { return }
            let traits = font.fontDescriptor.symbolicTraits
            let base = UIFont.systemFont(ofSize: storageBaseSize)
            if traits.isEmpty {
                result.addAttribute(.font, value: base, range: range)
            } else if let descriptor = base.fontDescriptor.withSymbolicTraits(traits) {
                result.addAttribute(.font, value: UIFont(descriptor: descriptor, size: storageBaseSize), range: range)
            } else {
                result.addAttribute(.font, value: base, range: range)
            }
        }
        return result
    }
}
#endif

#if os(macOS)

// MARK: - RichTextEditorController (macOS)

/// Bridges the SwiftUI formatting bar to the live `NSTextView`: publishes the current
/// selection's formatting state and drives the formatting actions. All text mutations
/// are bracketed with `shouldChangeText`/`didChangeText`, so undo works and the edit
/// flows back through the coordinator's `textDidChange` → RTF persistence unchanged.
/// The bar's buttons take no focus, so an action can reach a block RESTING under a cap
/// (#1360), whose storage draws its paragraph breaks as line breaks; the report puts them
/// back (``RichTextRestingText/withBreaksRestored(_:)``).
@MainActor
final class RichTextEditorController: NSObject, ObservableObject {
    /// The live text view, set by the representable on creation.
    weak var textView: NSTextView?
    /// `true` when the selection (or the caret's typing attributes) is bold.
    @Published private(set) var isBold = false
    /// `true` when the selection (or the caret's typing attributes) is italic.
    @Published private(set) var isItalic = false
    /// `true` when the selection (or the caret's typing attributes) is underlined.
    @Published private(set) var isUnderline = false
    /// `true` when a non-empty range is selected (required to apply a link).
    @Published private(set) var hasSelection = false
    /// The `.link` URL at the selection start, empty when the selection carries no link.
    @Published private(set) var selectionLink = ""

    /// Toggles bold on the selection (or the typing attributes at the caret).
    func toggleBold() { toggleTrait(.boldFontMask) }

    /// Toggles italic on the selection (or the typing attributes at the caret).
    func toggleItalic() { toggleTrait(.italicFontMask) }

    /// Toggles underline via the text view's native action (undo-aware).
    func toggleUnderline() {
        guard let tv = textView else { return }
        tv.underline(nil)
        refreshSelectionState()
    }

    /// The controller the shared colour panel currently targets. `NSColorPanel` exposes
    /// no getter for its target, so ownership is tracked here to let a newly focused
    /// editor adopt the panel and a torn-down editor release it (v1.2) — without this,
    /// a pick after switching editors silently recolored the previous editor's entry.
    private static weak var colorPanelOwner: RichTextEditorController?

    /// Opens the shared system colour panel targeted at this editor; picked colours apply
    /// to the current selection (or the typing attributes at the caret).
    func showColorPanel() {
        let panel = NSColorPanel.shared
        panel.showsAlpha = false
        panel.setTarget(self)
        panel.setAction(#selector(colorPanelDidPick(_:)))
        Self.colorPanelOwner = self
        panel.makeKeyAndOrderFront(nil)
    }

    /// Retargets the visible shared colour panel at this editor when its text view has
    /// keyboard focus — the standard follow-focus behaviour of the system colour panel,
    /// which the explicit target/action in ``showColorPanel()`` otherwise defeats.
    /// Called on every selection change / editing start; a no-op when the panel is
    /// closed, this editor already owns it, or the text view is not first responder.
    func adoptColorPanelIfActive() {
        guard Self.colorPanelOwner !== self else { return }
        let panel = NSColorPanel.shared
        guard panel.isVisible,
              let tv = textView, tv.window?.firstResponder === tv else { return }
        panel.setTarget(self)
        panel.setAction(#selector(colorPanelDidPick(_:)))
        Self.colorPanelOwner = self
    }

    /// Clears the shared colour panel's target/action when this editor still owns it —
    /// called on editor teardown so the panel never keeps a dangling target after the
    /// collection editor (or one of its rows) goes away.
    func releaseColorPanel() {
        guard Self.colorPanelOwner === self else { return }
        NSColorPanel.shared.setTarget(nil)
        NSColorPanel.shared.setAction(nil)
        Self.colorPanelOwner = nil
    }

    /// Applies (or, for an empty string, removes) a `.link` attribute over the selection.
    /// No-op without a non-empty selection — a link needs visible text to attach to.
    func applyLink(_ urlString: String) {
        guard let tv = textView, let storage = tv.textStorage else { return }
        let range = tv.selectedRange()
        guard range.length > 0, tv.shouldChangeText(in: range, replacementString: nil) else { return }
        let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            storage.removeAttribute(.link, range: range)
        } else {
            storage.addAttribute(.link, value: URL(string: trimmed) ?? trimmed, range: range)
        }
        tv.didChangeText()
        refreshSelectionState()
    }

    /// Recomputes the published formatting state from the current selection — from the
    /// first selected character when a range is selected, else the typing attributes.
    ///
    /// Every `@Published` assignment is change-guarded (`if x != new { x = new }`) so a
    /// no-op refresh publishes NOTHING (v1.3). This matters because a make-time delegate
    /// callback (initial content load) can reach the nil-`textView` else-branch while the
    /// SwiftUI view update is in flight; guarding turns that already-at-defaults case into
    /// zero publishes, silencing "Publishing changes from within view updates" — and it
    /// cuts redundant `ObservableObject` churn on every caret move generally.
    func refreshSelectionState() {
        guard let tv = textView else {
            if isBold { isBold = false }
            if isItalic { isItalic = false }
            if isUnderline { isUnderline = false }
            if hasSelection { hasSelection = false }
            if !selectionLink.isEmpty { selectionLink = "" }
            return
        }
        let range = tv.selectedRange()
        let newHasSelection = range.length > 0
        if hasSelection != newHasSelection { hasSelection = newHasSelection }
        let attrs: [NSAttributedString.Key: Any]
        if let storage = tv.textStorage, range.length > 0, range.location < storage.length {
            attrs = storage.attributes(at: range.location, effectiveRange: nil)
        } else {
            attrs = tv.typingAttributes
        }
        let traits = (attrs[.font] as? NSFont).map { NSFontManager.shared.traits(of: $0) } ?? []
        let newIsBold = traits.contains(.boldFontMask)
        if isBold != newIsBold { isBold = newIsBold }
        let newIsItalic = traits.contains(.italicFontMask)
        if isItalic != newIsItalic { isItalic = newIsItalic }
        let newIsUnderline = (attrs[.underlineStyle] as? Int ?? 0) != 0
        if isUnderline != newIsUnderline { isUnderline = newIsUnderline }
        let newSelectionLink: String
        if let link = attrs[.link] {
            newSelectionLink = (link as? URL)?.absoluteString ?? (link as? String ?? "")
        } else {
            newSelectionLink = ""
        }
        if selectionLink != newSelectionLink { selectionLink = newSelectionLink }
    }

    /// Applies the colour-panel colour to the selection (undo-aware) or, at a bare
    /// caret, to the typing attributes.
    @objc private func colorPanelDidPick(_ sender: Any?) {
        guard let tv = textView else { return }
        let color = NSColorPanel.shared.color
        let range = tv.selectedRange()
        if range.length > 0, let storage = tv.textStorage {
            guard tv.shouldChangeText(in: range, replacementString: nil) else { return }
            storage.addAttribute(.foregroundColor, value: color, range: range)
            tv.didChangeText()
        } else {
            tv.typingAttributes[.foregroundColor] = color
        }
    }

    /// Toggles one font trait over the selection (undo-aware) or, at a bare caret, on the
    /// typing attributes — based on the state at the selection start, so a mixed selection
    /// converges rather than flipping run-by-run.
    private func toggleTrait(_ trait: NSFontTraitMask) {
        guard let tv = textView else { return }
        let manager = NSFontManager.shared
        let range = tv.selectedRange()
        let baseFont = NSFont.systemFont(ofSize: NSFont.systemFontSize)
        let currentlyOn = (trait == .boldFontMask) ? isBold : isItalic
        func converted(_ font: NSFont) -> NSFont {
            currentlyOn ? manager.convert(font, toNotHaveTrait: trait)
                        : manager.convert(font, toHaveTrait: trait)
        }
        if range.length > 0, let storage = tv.textStorage {
            guard tv.shouldChangeText(in: range, replacementString: nil) else { return }
            storage.beginEditing()
            storage.enumerateAttribute(.font, in: range) { value, runRange, _ in
                storage.addAttribute(.font, value: converted((value as? NSFont) ?? baseFont),
                                     range: runRange)
            }
            storage.endEditing()
            tv.didChangeText()
        } else {
            var attrs = tv.typingAttributes
            attrs[.font] = converted((attrs[.font] as? NSFont) ?? baseFont)
            tv.typingAttributes = attrs
        }
        refreshSelectionState()
    }
}

// MARK: - RichTextFormattingBar (macOS)

/// The compact visible formatting bar above each macOS rich-text editor: Bold, Italic,
/// Underline (reflecting the selection's state), text colour (system colour panel), and
/// Link (popover URL field applying the `.link` attribute to the selection).
private struct RichTextFormattingBar: View {
    /// The bridge to the live text view.
    @ObservedObject var controller: RichTextEditorController
    /// Whether the link popover is showing.
    @State private var showingLinkPopover = false
    /// The link popover's URL field text.
    @State private var linkURLText = ""

    var body: some View {
        HStack(spacing: 2) {
            formatButton("bold", active: controller.isBold,
                         help: String(localized: "collection.richtext.bold.help",
                                      defaultValue: "Bold")) { controller.toggleBold() }
            formatButton("italic", active: controller.isItalic,
                         help: String(localized: "collection.richtext.italic.help",
                                      defaultValue: "Italic")) { controller.toggleItalic() }
            formatButton("underline", active: controller.isUnderline,
                         help: String(localized: "collection.richtext.underline.help",
                                      defaultValue: "Underline")) { controller.toggleUnderline() }
            formatButton("paintpalette", active: false,
                         help: String(localized: "collection.richtext.color.help",
                                      defaultValue: "Text Color")) { controller.showColorPanel() }
            formatButton("link", active: !controller.selectionLink.isEmpty,
                         help: String(localized: "collection.richtext.link.help",
                                      defaultValue: "Link selected text to a URL")) {
                linkURLText = controller.selectionLink
                showingLinkPopover = true
            }
            .disabled(!controller.hasSelection)
            .popover(isPresented: $showingLinkPopover, arrowEdge: .bottom) { linkPopover }
            Spacer()
        }
    }

    /// The link popover: a URL field plus Apply / Remove Link buttons.
    private var linkPopover: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(String(localized: "collection.richtext.link.title",
                        defaultValue: "Link selection to URL"))
                .font(.caption.weight(.semibold))
            TextField(String(localized: "collection.richtext.link.placeholder",
                             defaultValue: "https://…"),
                      text: $linkURLText)
                .textFieldStyle(.roundedBorder)
                .frame(width: 280)
                .onSubmit { applyLink() }
            HStack {
                if !controller.selectionLink.isEmpty {
                    Button(String(localized: "collection.richtext.link.remove",
                                  defaultValue: "Remove Link"), role: .destructive) {
                        controller.applyLink("")
                        showingLinkPopover = false
                    }
                }
                Spacer()
                Button(String(localized: "collection.richtext.link.apply",
                              defaultValue: "Apply")) { applyLink() }
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(12)
    }

    /// Applies the popover's URL to the selection and dismisses.
    private func applyLink() {
        controller.applyLink(linkURLText)
        showingLinkPopover = false
    }

    /// One toolbar button: an SF Symbol with an "active" tint/background when the
    /// selection already carries the attribute.
    private func formatButton(_ symbol: String, active: Bool, help: String,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .medium))
                .frame(width: 24, height: 18)
                .foregroundStyle(active ? Color.accentColor : Color.primary)
                .background(active ? Color.accentColor.opacity(0.15) : Color.clear,
                            in: RoundedRectangle(cornerRadius: 4))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
        .modifier(RichTextBarFocusReport())
    }
}

/// Says where the environment asks (``RichTextFocusLanding``, L92) when keyboard focus lands on a button of the
/// formatting bar, which with Keyboard navigation on Tab reaches before the text: the ⚙ popover's Introduction is
/// brought into view from its bar. Under an editor that has none, the button is left as it was.
private struct RichTextBarFocusReport: ViewModifier {
    /// Where to say it, or `nil`.
    @Environment(\.richTextFocusLanding) private var landing
    /// Whether the button has keyboard focus.
    @FocusState private var focused: Bool

    /// `content`, said when focus lands on it.
    func body(content: Content) -> some View {
        if let landing {
            content
                .focused($focused)
                .onChange(of: focused) { _, now in
                    if now { landing.landed() }
                }
        } else {
            content
        }
    }
}

extension RichTextPlatformEditor: NSViewRepresentable {
    func makeNSView(context: Context) -> NSScrollView {
        let textView = RichTextFocusTextView()
        // #1449: a plain-text field's view takes no formatting — a paste arrives as text.
        textView.isRichText = !plainText
        textView.allowsUndo = true
        textView.font = .systemFont(ofSize: NSFont.systemFontSize)
        textView.textContainerInset = NSSize(width: 4, height: 6)
        textView.drawsBackground = false
        // L217: words in a dark color are drawn lighter in the dark.
        textView.textContentStorage?.delegate = context.coordinator.darkColors
        textView.textStorage?.setAttributedString(initialAttributed())
        // A plain-text view draws all its text in one font; the loaded text carries none of its own.
        if plainText { textView.font = .systemFont(ofSize: NSFont.systemFontSize) }

        // Hand the toolbar its text view, THEN wire the delegate last (v1.3): loading the
        // initial content above must not fire a delegate callback (textDidChange /
        // textViewDidChangeSelection → refreshSelectionState) while `controller.textView`
        // is still nil, which published @Published state during the SwiftUI view update
        // ("Publishing changes from within view updates"). Once the delegate is installed
        // here, user-driven selection changes still refresh the toolbar live. A plain-text
        // editor (#1449) has no toolbar, and keeps its view from the controller, so the shared
        // colour panel — which follows the focused editor's controller — can never colour it.
        if !plainText { controller.textView = textView }
        textView.delegate = context.coordinator
        // Defer the initial state publish out of the current view update.
        let controller = self.controller
        Task { @MainActor in controller.refreshSelectionState() }

        let scroll = NSScrollView()
        scroll.documentView = textView
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = false
        scroll.borderType = .noBorder

        // #1360: focus lifts and restores a resting cap, and a new width counts its lines again. An editor that opts
        // in starts at rest.
        let coordinator = context.coordinator
        textView.onFocusChange = { [weak coordinator, weak scroll] focused in
            guard let coordinator, let scroll else { return }
            coordinator.focusChanged(focused, in: scroll)
        }
        textView.onWidthChange = { [weak coordinator, weak scroll] in
            guard let coordinator, let scroll else { return }
            coordinator.widthChanged(in: scroll)
        }
        // L92: focus the reader moved here is said where the environment asks (the ⚙ popover's Note and Introduction).
        textView.onFocusLanded = { [weak coordinator] in
            coordinator?.focusLanding?.landed()
        }
        if let restingCap { RichTextRestingLayout.rest(scroll, cap: restingCap) }
        // #1447: an undo or a redo reports too, from whichever block has focus.
        coordinator.followUndo(of: textView)
        return scroll
    }

    func updateNSView(_ nsView: NSScrollView, context: Context) {
        // Rebind the coordinator's callback to the CURRENT entry. The row (and its text view)
        // may have been reused for a different entry after a reorder/delete — the managers use
        // an index-based `$sortedEntries[idx]` binding — so a make-time closure would write to
        // the wrong entry (or trap on a stale index).
        context.coordinator.report = report
        context.coordinator.controller = controller
        context.coordinator.restingCap = restingCap
        context.coordinator.invalidateSizing = invalidateSizing
        context.coordinator.onEditing = onEditing
        context.coordinator.tabTypesTab = tabTypesTab
        context.coordinator.focusLanding = context.environment.richTextFocusLanding
        context.coordinator.takeFocus(for: focusRequest)
    }

    /// The size of an editor that opts into a resting cap (#1360) — see ``RichTextRestingLayout``. `nil`, SwiftUI's
    /// own sizing under the caller's frame, for one that does not.
    func sizeThatFits(_ proposal: ProposedViewSize, nsView: NSScrollView, context: Context) -> CGSize? {
        guard let restingCap else { return nil }
        return RichTextRestingLayout.size(for: proposal, of: nsView, cap: restingCap,
                                          editing: context.coordinator.isEditing)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(report: report, controller: controller, restingCap: restingCap,
                    invalidateSizing: invalidateSizing, onEditing: onEditing, tabTypesTab: tabTypesTab)
    }

    static func dismantleNSView(_ nsView: NSScrollView, coordinator: Coordinator) {
        // Drop the shared colour panel's target if it still points at this editor's
        // controller (v1.2) — otherwise the panel outlives the collection editor with
        // a dangling target.
        coordinator.controller.releaseColorPanel()
    }

    /// Forwards `NSTextView` edits back to the entry — typed changes, formatting bar actions, and
    /// since #1447 undo and redo — and selection changes to the toolbar,
    /// and hands the shared colour panel to this editor whenever it gains focus (v1.2). For an
    /// editor with a resting cap it also lifts the cap on focus and restores it when focus goes
    /// (#1360). Since L86 it answers the Tab keys (``textView(_:doCommandBy:)``). Main-actor isolated, as every call into
    /// it is: `NSTextViewDelegate` isolates its requirements but not a conformer's own methods, and the focus handler
    /// reaches the text view.
    @MainActor
    final class Coordinator: NSObject, NSTextViewDelegate {
        /// Draws words in a dark color lighter in the dark (L217). Kept here, since a text view's storage keeps no hold of its delegate.
        fileprivate let darkColors = RichTextDarkColors()
        /// Hands the editor's text to `onChange` (``RichTextPlatformEditor/report(_:)``).
        fileprivate var report: (NSAttributedString) -> Void
        /// The toolbar bridge whose published state follows this text view.
        fileprivate var controller: RichTextEditorController
        /// The resting cap (#1360), or `nil` for an editor that always scrolls.
        fileprivate var restingCap: RichTextRestingCap?
        /// Asks SwiftUI to size the editor again.
        fileprivate var invalidateSizing: () -> Void
        /// Whether the text view has focus and its cap is lifted, as the text view last reported.
        fileprivate private(set) var isEditing = false
        /// The height last asked of SwiftUI for a text change, so a change asks again only when a line comes or goes.
        private var reportedHeight: CGFloat?
        /// The text view this coordinator serves, for the undo follow (#1447); set by ``followUndo(of:)``.
        private weak var textView: NSTextView?
        /// Whether an undo or a redo has edited this editor's text storage since the editor last reported (#1447).
        private var textChangedByUndo = false
        /// Told as the block is opened for editing and as it goes back to rest (L212).
        fileprivate var onEditing: ((Bool) -> Void)?
        /// Whether Tab types a tab rather than moving focus (``RichTextEditor/tabTypesTab``, L86).
        fileprivate var tabTypesTab: Bool
        /// The last request for keyboard focus answered (``takeFocus(for:)``, L84).
        private var handledFocusRequest: Int?
        /// Where the text view says focus landed in it other than by a request (L92), from the environment.
        fileprivate var focusLanding: RichTextFocusLanding?

        init(report: @escaping (NSAttributedString) -> Void,
             controller: RichTextEditorController,
             restingCap: RichTextRestingCap?,
             invalidateSizing: @escaping () -> Void,
             onEditing: ((Bool) -> Void)?,
             tabTypesTab: Bool) {
            self.report = report
            self.controller = controller
            self.restingCap = restingCap
            self.invalidateSizing = invalidateSizing
            self.onEditing = onEditing
            self.tabTypesTab = tabTypesTab
        }

        /// Answers the Tab keys by ``RichTextTabKey``'s rule (L86, #2133): Tab and Shift-Tab move keyboard focus to the
        /// next and the previous control, and Option-Tab types a tab — unless the editor keeps Tab for typing
        /// (``RichTextEditor/tabTypesTab``). Every other command, and every command of such an editor, is the text
        /// view's: `false` hands it back.
        ///
        /// Focus moves by Control-Tab's own command: the text view performs `selectNextKeyView:` (or
        /// `selectPreviousKeyView:`, Control-Shift-Tab's) up its responder chain to the window, so Tab lands where
        /// Control-Tab landed before L86, whatever SwiftUI puts in that chain. The tab Option-Tab types is the one Tab
        /// typed before, through the text view's own `insertTab:`, so it is undoable and reported like any keystroke.
        func textView(_ textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
            guard let action = RichTextTabKey.action(for: NSStringFromSelector(commandSelector), tabTypesTab: tabTypesTab)
            else { return false }
            switch action {
            case .nextControl: textView.doCommand(by: #selector(NSWindow.selectNextKeyView(_:)))
            case .previousControl: textView.doCommand(by: #selector(NSWindow.selectPreviousKeyView(_:)))
            case .typeTab: textView.insertTab(nil)
            }
            return true
        }

        /// Lifts the cap when the text view takes focus, and restores it, scrolled to the top, once focus has gone
        /// (``scheduleRest(in:)``). A no-op for an editor with no cap.
        fileprivate func focusChanged(_ focused: Bool, in scrollView: NSScrollView) {
            guard restingCap != nil else { return }
            isEditing = focused
            onEditing?(focused)
            if focused {
                RichTextRestingLayout.lift(scrollView)
                reportedHeight = nil
                requestSizing()
            } else {
                scheduleRest(in: scrollView)
            }
        }

        /// Puts the block at rest on the next main-actor turn, once focus has moved — unless it has come back (#1477).
        ///
        /// **Why not at once.** Focus leaves from inside `resignFirstResponder`, before the window has moved its first
        /// responder, and resting edits the text storage — every paragraph break drawn as a line break — then selects,
        /// sizes and scrolls. Done there, an edit lands on a view that still counts as first responder, which by the
        /// issue's reading re-arms its insertion point: the Mac by-eye check of 2026-09-25 saw a non-blinking caret stay
        /// in a three-paragraph block (one whose rest edits its text) while another block held the live one, and not in
        /// a one-paragraph block, whose rest edits nothing. The caret was not reproduced in a harness — an app launched
        /// from a shell is never active, and draws no insertion point — so the check stays by eye.
        private func scheduleRest(in scrollView: NSScrollView) {
            Task { @MainActor [weak self, weak scrollView] in
                guard let self, let scrollView, let restingCap = self.restingCap, !self.isEditing else { return }
                RichTextRestingLayout.rest(scrollView, cap: restingCap)
                self.reportedHeight = nil
                self.requestSizing()
            }
        }

        /// Counts again the lines a resting editor draws once its width has changed — after the layout pass that
        /// changed it, which is no time to change the container. A no-op for an editor with no cap or one being edited.
        fileprivate func widthChanged(in scrollView: NSScrollView) {
            guard restingCap != nil, !isEditing else { return }
            scheduleRecount(in: scrollView)
        }

        /// Counts again, on the next main-actor turn, the lines a resting block draws — for a new width
        /// (``widthChanged(in:)``) and for a change to its text at rest (``textChanged(_:)``, #1448) — unless the block
        /// has been opened for editing meanwhile.
        private func scheduleRecount(in scrollView: NSScrollView) {
            Task { @MainActor [weak self, weak scrollView] in
                guard let self, let scrollView, let restingCap = self.restingCap, !self.isEditing else { return }
                RichTextRestingLayout.recount(scrollView, cap: restingCap)
            }
        }

        /// A typed change or a formatting bar action, reported through ``textChanged(_:)``.
        func textDidChange(_ notification: Notification) {
            guard let tv = notification.object as? NSTextView else { return }
            textChanged(tv)
        }

        /// Hands `textView`'s text to the entry, refreshes the formatting bar, and — for a capped editor — asks SwiftUI
        /// for a new size when a line came or went: for a typed change or a formatting bar action (``textDidChange(_:)``)
        /// and for an undo or a redo (``undoManagerDidUndoOrRedo(_:)``, #1447). Reporting clears an undo's mark, so a
        /// change is reported once whichever path saw it first.
        ///
        /// A capped block is measured at the width its text wraps at — the clip view's, less a legacy scroller while it
        /// is edited (#1448). A change to a block AT REST — the formatting bar's buttons take no focus, so Bold can widen
        /// a resting block's lines — also counts its resting lines again, as a change of width does (#1448): the cap
        /// kept the count from the block's last rest and could fall on a blank line, which the Mac draws no ellipsis on.
        private func textChanged(_ textView: NSTextView) {
            guard let storage = textView.textStorage else { return }
            textChangedByUndo = false
            // Words pasted with no color, or in black, are shown in the text's own (L192).
            RichTextOwnColor.give(in: storage)
            report(storage)
            controller.refreshSelectionState()
            // A capped editor follows its text's height — up to the editing height while it is edited (#1360).
            guard let restingCap, let scrollView = textView.enclosingScrollView else { return }
            if !isEditing { scheduleRecount(in: scrollView) }
            let height = RichTextRestingLayout.height(of: textView, width: scrollView.contentSize.width,
                                                      cap: restingCap, editing: isEditing)
            if height != reportedHeight {
                reportedHeight = height
                requestSizing()
            }
        }

        /// Gives the text view keyboard focus for a new request (``RichTextEditor/focusRequest``, L84): a turn of the
        /// main actor later, as a click into it would, or as it moves into a window when it has none yet, which is how
        /// the Mac's popover builds it. A request already answered is not answered again, so a view drawn again leaves
        /// focus where the reader moved it.
        fileprivate func takeFocus(for request: Int?) {
            guard let request, request != handledFocusRequest else { return }
            handledFocusRequest = request
            Task { @MainActor [weak self] in
                guard let textView = self?.textView as? RichTextFocusTextView else { return }
                if let window = textView.window {
                    textView.takeRequestedFocus(in: window)
                } else {
                    textView.takesFocusInWindow = true
                }
            }
        }

        /// Starts following undo and redo for `textView` (#1447).
        ///
        /// **Why.** An undo or a redo edits the text storage and posts NO `NSTextDidChange` — measured in a harness
        /// that hosts this editor on macOS 27, for the block with focus as well as for one without — so
        /// ``textDidChange(_:)`` never hears of one. The blocks in a window share its undo manager, so ⌘Z in another
        /// block, or with nothing focused, undoes whichever block was edited last. The block then showed the undone
        /// text while its entry — and so its export, its sync, and the block itself when reopened — kept the text from
        /// before the undo.
        ///
        /// **How.** An edit this editor's storage takes while its undo manager is undoing or redoing is marked
        /// (``storageDidProcessEditing(_:)``), and reported once the undo manager says the undo or redo is done
        /// (``undoManagerDidUndoOrRedo(_:)``) — so only the block the undo reached reports, once, after the whole undo
        /// group has run. Selector-based observers, which `NotificationCenter` drops when the coordinator goes.
        fileprivate func followUndo(of textView: NSTextView) {
            self.textView = textView
            let center = NotificationCenter.default
            center.addObserver(self, selector: #selector(storageDidProcessEditing(_:)),
                               name: NSTextStorage.didProcessEditingNotification, object: textView.textStorage)
            center.addObserver(self, selector: #selector(undoManagerDidUndoOrRedo(_:)),
                               name: .NSUndoManagerDidUndoChange, object: nil)
            center.addObserver(self, selector: #selector(undoManagerDidUndoOrRedo(_:)),
                               name: .NSUndoManagerDidRedoChange, object: nil)
        }

        /// Marks an edit to this editor's text storage made while an undo or a redo runs (#1447). Every other edit is a
        /// typed change or a formatting bar action, which ``textDidChange(_:)`` reports, or a resting cap swapping the
        /// paragraph breaks it draws (``RichTextRestingText``), which is not a change to the text and reports nothing.
        @objc private func storageDidProcessEditing(_ notification: Notification) {
            guard let manager = textView?.undoManager, manager.isUndoing || manager.isRedoing else { return }
            textChangedByUndo = true
        }

        /// Reports the edit an undo or a redo made to this editor's text, once the undo manager has finished it
        /// (#1447). A block at rest is put back at rest first: the undo may have brought back a paragraph break the
        /// resting block draws as a line break, or changed how many lines it has. Every block the undo did not reach
        /// does nothing.
        @objc private func undoManagerDidUndoOrRedo(_ notification: Notification) {
            guard textChangedByUndo, let textView else { return }
            if let restingCap, !isEditing, let scrollView = textView.enclosingScrollView {
                RichTextRestingLayout.rest(scrollView, cap: restingCap)
            }
            textChanged(textView)
        }

        /// Asks SwiftUI for the editor's size again once this callback has returned: focus can change while SwiftUI is
        /// updating (a row torn down while it has focus), and state written during an update is refused.
        private func requestSizing() {
            Task { @MainActor [weak self] in self?.invalidateSizing() }
        }
        func textViewDidChangeSelection(_ notification: Notification) {
            controller.refreshSelectionState()
            controller.adoptColorPanelIfActive()
        }
        func textDidBeginEditing(_ notification: Notification) {
            controller.adoptColorPanelIfActive()
        }
    }
}
#elseif os(iOS)
extension RichTextPlatformEditor: UIViewRepresentable {
    func makeUIView(context: Context) -> UITextView {
        let textView = UITextView()
        // Bold / Italic / Underline in the edit menu — none for a plain-text field (#1449).
        textView.allowsEditingTextAttributes = !plainText
        textView.isEditable = true
        textView.backgroundColor = .clear
        // Dynamic Type (A2): `.preferredFont(forTextStyle:)` is a metrics-scaled font, and
        // `adjustsFontForContentSizeCategory` re-derives newly typed text's size when the reader
        // changes their text-size setting. Existing prose loaded from RTF carries *concrete*
        // fonts that this flag can't rescale, so `initialAttributed()` remaps those runs through
        // `UIFontMetrics` for display; `report(_:)` normalises them back to a base size for
        // storage (see those methods).
        textView.font = .preferredFont(forTextStyle: .callout)
        textView.adjustsFontForContentSizeCategory = true
        textView.delegate = context.coordinator
        // L217: words in a dark color are drawn lighter in the dark.
        (textView.textLayoutManager?.textContentManager as? NSTextContentStorage)?.delegate = context.coordinator.darkColors
        textView.attributedText = initialAttributed()
        textView.textStorage.delegate = context.coordinator
        context.coordinator.textView = textView
        textView.inputAccessoryView = plainText ? nil : context.coordinator.makeFormattingToolbar()
        // #1360: an editor that opts into a resting cap starts at rest.
        if let restingCap { RichTextRestingLayout.rest(textView, cap: restingCap) }
        return textView
    }

    func updateUIView(_ uiView: UITextView, context: Context) {
        // Rebind the coordinator's callback to the CURRENT entry (see the macOS note above).
        context.coordinator.report = report
        context.coordinator.restingCap = restingCap
        context.coordinator.invalidateSizing = invalidateSizing
        context.coordinator.onEditing = onEditing
        context.coordinator.takeFocus(for: focusRequest)
    }

    /// The size of an editor that opts into a resting cap (#1360) — see ``RichTextRestingLayout``. `nil`, SwiftUI's
    /// own sizing under the caller's frame, for one that does not.
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UITextView, context: Context) -> CGSize? {
        guard let restingCap else { return nil }
        return RichTextRestingLayout.size(for: proposal, of: uiView, cap: restingCap,
                                          editing: context.coordinator.isEditing)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(report: report, restingCap: restingCap, invalidateSizing: invalidateSizing, onEditing: onEditing)
    }

    /// Forwards `UITextView` edits back to the entry and hosts the keyboard-attached
    /// formatting toolbar (Bold, Italic, Underline, text colour, Link). For an editor with a
    /// resting cap it also lifts the cap when editing begins and restores it when editing
    /// ends (#1360) — but not while the colour picker or link alert it put up has taken focus.
    final class Coordinator: NSObject, UITextViewDelegate, UIColorPickerViewControllerDelegate, NSTextStorageDelegate {
        /// Draws words in a dark color lighter in the dark (L217). Kept here, since a text view's storage keeps no hold of its delegate.
        fileprivate let darkColors = RichTextDarkColors()
        fileprivate var report: (NSAttributedString) -> Void
        /// The live text view the toolbar drives.
        fileprivate weak var textView: UITextView?
        /// The Link toolbar item — enabled only while a non-empty range is selected.
        private weak var linkItem: UIBarButtonItem?
        /// The selection captured when the colour picker was presented (the picker can take
        /// focus from the text view — its own fields do — so the range is applied back afterwards).
        private var colorTargetRange: NSRange?
        /// The ask for the colour picker, while it isn't yet known whether the picker came (``RemoteSheetAsk``, L192).
        private var colorAsk: Task<Void, Never>?
        /// The resting cap (#1360), or `nil` for an editor that always scrolls.
        fileprivate var restingCap: RichTextRestingCap?
        /// Asks SwiftUI to size the editor again.
        fileprivate var invalidateSizing: () -> Void
        /// Told as the block is opened for editing and as it goes back to rest (L212).
        fileprivate var onEditing: ((Bool) -> Void)?
        /// Whether the text view is being edited and its cap is lifted, as the delegate last heard.
        fileprivate private(set) var isEditing = false
        /// The height last asked of SwiftUI for a text change, so a change asks again only when a line comes or goes.
        private var reportedHeight: CGFloat?
        /// The formatting sheet — the colour picker or the link alert — this editor put up and has not yet heard is
        /// done (#1360). Either can take focus from the text view — the alert's field at once, the picker's own fields
        /// once the reader types a value (opening the picker does not, measured on iOS 26.5) — which ENDS editing while
        /// the reader is still formatting. While one is up, a capped block stays open behind it rather than collapsing
        /// to its resting lines, scrolled to the top, over the range being formatted. Weak, and read through its
        /// `presentingViewController`, so a sheet that has gone no longer stops the next end of editing from resting
        /// the block. It does not rest the block itself: a sheet that took focus and went without saying it was done
        /// — no `colorPickerViewControllerDidFinish`, no alert action — leaves the block open without focus until the
        /// reader next edits it and that edit ends.
        private weak var formattingSheet: UIViewController?
        /// The last request for focus answered (``RichTextEditor/focusRequest``, L191), so that a view drawn again leaves
        /// focus where the reader moved it.
        private var handledFocusRequest: Int?

        init(report: @escaping (NSAttributedString) -> Void,
             restingCap: RichTextRestingCap?,
             invalidateSizing: @escaping () -> Void,
             onEditing: ((Bool) -> Void)?) {
            self.report = report
            self.restingCap = restingCap
            self.invalidateSizing = invalidateSizing
            self.onEditing = onEditing
        }

        func textViewDidChange(_ textView: UITextView) {
            // Words pasted with no color, or in black, are shown in the text's own (L192).
            RichTextOwnColor.give(in: textView.textStorage)
            report(textView.attributedText ?? NSAttributedString())
            // A capped editor follows its text's height — up to the editing height while it is edited (#1360).
            guard let restingCap else { return }
            let height = RichTextRestingLayout.height(of: textView, width: textView.bounds.width,
                                                      cap: restingCap, editing: isEditing)
            if height != reportedHeight {
                reportedHeight = height
                requestSizing()
            }
        }

        /// Marks what has come into the text as the words beside it are (``RichTextOwnColor``, L192), within the edit that brings
        /// it, so that it's no second edit to undo or to disturb a letter that's still being composed.
        nonisolated func textStorage(_ textStorage: NSTextStorage, willProcessEditing editedMask: NSTextStorage.EditActions,
                                     range editedRange: NSRange, changeInLength delta: Int) {
            guard editedMask.contains(.editedCharacters), editedRange.length > 0 else { return }
            RichTextOwnColor.markArrivals(in: editedRange, of: textStorage)
        }

        /// Gives the text view keyboard focus for a new request (``RichTextEditor/focusRequest``, L191), the caret after
        /// its text, a turn of the main actor later. A view that a list has just built is in no window yet and takes no
        /// focus, so it asks again, every 25 ms for a second at most.
        fileprivate func takeFocus(for request: Int?) {
            guard let request, request != handledFocusRequest else { return }
            handledFocusRequest = request
            Task { @MainActor [weak self] in
                for _ in 0..<CollectionSettingsCaret.attempts {
                    guard let textView = self?.textView else { return }
                    if textView.window != nil {
                        textView.selectedRange = CollectionSettingsCaret.endOfText(textView.text ?? "")
                        if textView.becomeFirstResponder() { return }
                    }
                    try? await Task.sleep(for: .milliseconds(25))
                }
            }
        }

        /// Lifts a resting cap for editing (#1360). A no-op for an editor with no cap, and for one still open — focus
        /// coming back from a formatting sheet, which never closed it.
        func textViewDidBeginEditing(_ textView: UITextView) {
            guard restingCap != nil, !isEditing else { return }
            RichTextRestingLayout.lift(textView)
            isEditing = true
            onEditing?(true)
            reportedHeight = nil
            requestSizing()
        }

        /// Restores a resting cap when editing ends, scrolled back to the top (#1360): the text view followed the
        /// caret while it was being typed in, and would otherwise be left showing the block's end. A no-op for an
        /// editor with no cap, and while a formatting sheet this editor put up has the focus it took — the reader is
        /// mid-format, not done.
        func textViewDidEndEditing(_ textView: UITextView) {
            guard restingCap != nil, formattingSheet?.presentingViewController == nil else { return }
            restAfterEditing(textView)
        }

        /// Puts the block at rest, scrolled to the top, and asks SwiftUI for its resting size.
        private func restAfterEditing(_ textView: UITextView) {
            guard let restingCap else { return }
            RichTextRestingLayout.rest(textView, cap: restingCap)
            isEditing = false
            onEditing?(false)
            reportedHeight = nil
            requestSizing()
        }

        /// Called when a formatting sheet this editor put up is done. If focus has come back to the text view the block
        /// stays open; if not, the edit the sheet interrupted ended with it, and on the next turn the block is put at
        /// rest. Measured on iOS 26.5, closing the colour picker from one of its own fields does not hand focus back,
        /// and the link alert's Cancel does (in the unit tests' host, where the alert is dismissed and its handler then
        /// run as a tap does), so after the alert the block stays open.
        private func formattingSheetEnded() {
            formattingSheet = nil
            Task { @MainActor [weak self] in
                guard let self, self.isEditing, let textView = self.textView, !textView.isFirstResponder else { return }
                self.restAfterEditing(textView)
            }
        }

        /// Asks SwiftUI for the editor's size again once this callback has returned: editing can end while SwiftUI is
        /// updating (a row torn down while its text view has focus), and state written during an update is refused.
        private func requestSizing() {
            Task { @MainActor [weak self] in self?.invalidateSizing() }
        }

        func textViewDidChangeSelection(_ textView: UITextView) {
            linkItem?.isEnabled = textView.selectedRange.length > 0
        }

        // MARK: Formatting toolbar

        /// Builds the keyboard `inputAccessoryView`: Bold, Italic, Underline (the text
        /// view's standard toggle actions), text colour, and Link.
        func makeFormattingToolbar() -> UIToolbar {
            let toolbar = UIToolbar(frame: CGRect(x: 0, y: 0, width: 320, height: 44))
            func item(_ symbol: String, label: String, action: Selector) -> UIBarButtonItem {
                let item = UIBarButtonItem(image: UIImage(systemName: symbol),
                                           style: .plain, target: self, action: action)
                item.accessibilityLabel = label
                return item
            }
            let bold = item("bold",
                            label: String(localized: "collection.richtext.bold.help",
                                          defaultValue: "Bold"),
                            action: #selector(toggleBold))
            let italic = item("italic",
                              label: String(localized: "collection.richtext.italic.help",
                                            defaultValue: "Italic"),
                              action: #selector(toggleItalic))
            let underline = item("underline",
                                 label: String(localized: "collection.richtext.underline.help",
                                               defaultValue: "Underline"),
                                 action: #selector(toggleUnderline))
            let color = item("paintpalette",
                             label: String(localized: "collection.richtext.color.help",
                                           defaultValue: "Text Color"),
                             action: #selector(pickColor))
            let link = item("link",
                            label: String(localized: "collection.richtext.link.help",
                                          defaultValue: "Link selected text to a URL"),
                            action: #selector(promptLink))
            link.isEnabled = false
            linkItem = link
            let space = UIBarButtonItem(barButtonSystemItem: .flexibleSpace,
                                        target: nil, action: nil)
            // The Done this toolbar owes the reader (#861/#928).
            //
            // `inputAccessoryView` and `ToolbarItemGroup(placement: .keyboard)` occupy the SAME
            // slot, so `.keyboardDismissBar()` structurally cannot appear over a rich-text
            // editor — #928 recorded that limit and left the two prose editors with no way to
            // put the keyboard away. Appending here is the fix, and it reaches every iOS mount
            // site — the collection Introduction, CollectionProseRow, and (since #1281) the
            // research note's body — because all three funnel through this one representable.
            //
            // Titled, not an image: `item(_:label:action:)` above builds icon-only buttons with
            // an accessibilityLabel, and "Done" is the platform's own word for this control —
            // the same argument KeyboardDismissBar makes for not renaming its own button. The
            // key is shared with it deliberately; keys here are inline, with no catalog to
            // collide in.
            //
            // A FRESH flexible space, not a fifth reuse of `space`: that single instance is
            // already shared by the four separators, and making it five would leave "pin Done
            // trailing" indistinguishable from "distribute six items evenly".
            let doneSpace = UIBarButtonItem(barButtonSystemItem: .flexibleSpace,
                                            target: nil, action: nil)
            //
            // `.prominent`, which is what `.done` was renamed to in iOS 26 — a rename, not a
            // behaviour change, and unconditional because the deployment target is 26.0. It is
            // the emphasised style, which is the point: Done is this bar's confirming action and
            // reads heavier than the five formatting controls beside it.
            let done = UIBarButtonItem(
                title: String(localized: "common.keyboard.done", defaultValue: "Done"),
                style: .prominent, target: self, action: #selector(dismissKeyboard))
            toolbar.items = [bold, space, italic, space, underline, space, color, space, link,
                             doneSpace, done]
            toolbar.sizeToFit()
            return toolbar
        }

        /// Puts the keyboard away from the formatting bar's Done.
        ///
        /// Resigns on the text view directly rather than routing through
        /// `KeyboardDismissBar.dismiss()`: that is what the shared helper does anyway, and this
        /// keeps the Coordinator free of an actor-isolated call it does not need.
        @objc private func dismissKeyboard() {
            textView?.resignFirstResponder()
        }

        /// Toggles bold on the selection via the standard text-view action and persists.
        @objc private func toggleBold() {
            textView?.toggleBoldface(nil)
            reportCurrent()
        }

        /// Toggles italic on the selection via the standard text-view action and persists.
        @objc private func toggleItalic() {
            textView?.toggleItalics(nil)
            reportCurrent()
        }

        /// Toggles underline on the selection via the standard text-view action and persists.
        @objc private func toggleUnderline() {
            textView?.toggleUnderline(nil)
            reportCurrent()
        }

        /// Presents the system colour picker; the chosen colour applies to the selection
        /// captured at presentation time (or the typing attributes at a bare caret).
        ///
        /// iOS can drop the picker without a word, so it's asked for again where it hasn't come (``RemoteSheetAsk``, L192).
        /// The later asks keep the words chosen at the tap, and aren't made where the reader has moved on: typed, chosen
        /// other words, put the keyboard away, opened something else or left the app. A tap while it's still asked for brings
        /// no second picker. It only takes the words chosen now.
        @objc private func pickColor() {
            guard let tv = textView else { return }
            colorTargetRange = tv.selectedRange
            guard colorAsk == nil else { return }
            colorAsk = RemoteSheetAsk.present { [weak self] in
                self?.presentColorPicker()
            } again: { [weak self] in
                self?.stillWantsColorPicker == true
            } decided: { [weak self] in
                self?.colorAsk = nil
            }
        }

        /// Whether the reader is still where they were when they tapped Text Color, with nothing opened since.
        private var stillWantsColorPicker: Bool {
            guard let tv = textView, let scene = tv.window?.windowScene, scene.activationState != .background,
                  tv.isFirstResponder, tv.selectedRange == colorTargetRange,
                  let presenter = presentingViewController(for: tv) else { return false }
            return presenter.presentedViewController == nil
        }

        /// Asks iOS for a new colour picker, opened on the colour at the caret, and returns it; `nil` where the text view is
        /// in no view controller's screen.
        private func presentColorPicker() -> UIViewController? {
            guard let tv = textView, let presenter = presentingViewController(for: tv) else { return nil }
            let picker = UIColorPickerViewController()
            picker.supportsAlpha = false
            if let current = tv.typingAttributes[.foregroundColor] as? UIColor {
                picker.selectedColor = current
            }
            picker.delegate = self
            formattingSheet = picker
            presenter.present(picker, animated: true)
            return picker
        }

        /// Prompts for a URL (prefilled with the selection's existing link) and applies —
        /// or removes — the `.link` attribute over the selected range.
        @objc private func promptLink() {
            guard let tv = textView, let presenter = presentingViewController(for: tv) else { return }
            let range = tv.selectedRange
            guard range.length > 0 else { return }
            let existing = tv.textStorage.attribute(.link, at: range.location, effectiveRange: nil)
            let existingURL = (existing as? URL)?.absoluteString ?? (existing as? String ?? "")

            let alert = UIAlertController(
                title: String(localized: "collection.richtext.link.title",
                              defaultValue: "Link selection to URL"),
                message: nil, preferredStyle: .alert)
            alert.addTextField { field in
                field.placeholder = String(localized: "collection.richtext.link.placeholder",
                                           defaultValue: "https://…")
                field.keyboardType = .URL
                field.autocapitalizationType = .none
                field.autocorrectionType = .no
                field.text = existingURL
            }
            alert.addAction(UIAlertAction(
                title: String(localized: "collection.richtext.link.apply", defaultValue: "Apply"),
                style: .default) { [weak self, weak alert] _ in
                    let url = alert?.textFields?.first?.text ?? ""
                    self?.applyLink(url, range: range)
                    self?.formattingSheetEnded()
                })
            if !existingURL.isEmpty {
                alert.addAction(UIAlertAction(
                    title: String(localized: "collection.richtext.link.remove",
                                  defaultValue: "Remove Link"),
                    style: .destructive) { [weak self] _ in
                        self?.applyLink("", range: range)
                        self?.formattingSheetEnded()
                    })
            }
            alert.addAction(UIAlertAction(
                title: String(localized: "collection.richtext.link.cancel", defaultValue: "Cancel"),
                style: .cancel) { [weak self] _ in
                    self?.formattingSheetEnded()
                })
            formattingSheet = alert
            presenter.present(alert, animated: true)
        }

        /// Applies (or, for an empty string, removes) a `.link` attribute over `range`
        /// and persists the change.
        private func applyLink(_ urlString: String, range: NSRange) {
            guard let tv = textView, range.location + range.length <= tv.textStorage.length else { return }
            let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty {
                tv.textStorage.removeAttribute(.link, range: range)
            } else {
                tv.textStorage.addAttribute(.link, value: URL(string: trimmed) ?? trimmed, range: range)
            }
            reportCurrent()
        }

        /// Applies the picked colour to the captured selection (or typing attributes), and ends the picker's hold on
        /// a capped block (#1360).
        func colorPickerViewControllerDidFinish(_ viewController: UIColorPickerViewController) {
            applyColor(viewController.selectedColor)
            formattingSheetEnded()
        }

        /// Live colour updates while the picker is open (non-continuous events only).
        func colorPickerViewController(_ viewController: UIColorPickerViewController,
                                       didSelect color: UIColor, continuously: Bool) {
            guard !continuously else { return }
            applyColor(color)
        }

        /// Applies `color` to the range captured when the picker was presented, else to
        /// the typing attributes, and persists.
        private func applyColor(_ color: UIColor) {
            guard let tv = textView else { return }
            if let range = colorTargetRange, range.length > 0,
               range.location + range.length <= tv.textStorage.length {
                tv.textStorage.addAttribute(.foregroundColor, value: color, range: range)
                reportCurrent()
            } else {
                tv.typingAttributes[.foregroundColor] = color
            }
        }

        /// Serialises the text view's current storage back to the entry. Words just colored black are shown in the text's own
        /// first, as they are when the note is next opened (L192).
        private func reportCurrent() {
            guard let tv = textView else { return }
            RichTextOwnColor.give(in: tv.textStorage)
            report(tv.attributedText ?? NSAttributedString())
        }

        /// The nearest view controller up the responder chain — used to present the
        /// colour picker and link alert from a plain representable.
        private func presentingViewController(for view: UIView) -> UIViewController? {
            var responder: UIResponder? = view
            while let current = responder {
                if let vc = current as? UIViewController { return vc }
                responder = current.next
            }
            return nil
        }
    }
}

// MARK: - RemoteSheetAsk (L192)

/// Asks iOS for a sheet that it draws in a process of its own, and asks again where the sheet hasn't come (#2366).
///
/// iOS gives that process three seconds to be ready. On a device's first use of the color picker since it started, the process
/// can take longer. UIKit then drops the presentation and says nothing: it logs no error, and `presentedViewController` stays
/// `nil` for good (read by L166 in the simulators' own system logs, under iOS 27.0 and 27.2). So the reader's first tap on Text
/// Color did nothing, and the second worked, the process being up by then.
///
/// The process goes on starting when an ask is dropped, so each new one finds it further along. Once more wasn't enough: with
/// the process held back for four seconds as it started, iOS dropped the second ask too, half a second before it was ready.
///
/// Version history:
///   1.0 — L192 (#2366): initial implementation
@MainActor
enum RemoteSheetAsk {

    /// How long each ask's sheet has to come: iOS's 3.0 s, and a little over.
    static let limit: Duration = .milliseconds(3_200)

    /// How many times it's asked for in all, which gives the process 16 seconds.
    static let most = 5

    /// Asks with `ask`. Where the sheet it returns hasn't been on the screen by `limit`, asks again, as long as `again` says so.
    ///
    /// A sheet that came and was closed again within the limit did come. So the whole time is watched, and not only its end.
    ///
    /// - Parameters:
    ///   - limit: How long each sheet has to come.
    ///   - step: How often to look.
    ///   - ask: Presents a new sheet and returns it; `nil` where nothing can be presented, and then nothing more is watched.
    ///   - again: Whether the reader still wants it.
    ///   - decided: Called when a sheet has come, when the last one's time is up, or when the reader no longer wants it.
    /// - Returns: The wait, or `nil` where nothing was asked for.
    static func present(limit: Duration = RemoteSheetAsk.limit, every step: Duration = .milliseconds(100),
                        _ ask: @escaping @MainActor () -> UIViewController?,
                        again: @escaping @MainActor () -> Bool,
                        decided: @escaping @MainActor () -> Void = {}) -> Task<Void, Never>? {
        guard let first = ask() else { return nil }
        return Task { @MainActor in
            defer { decided() }
            let clock = ContinuousClock()
            var sheet = first
            for time in 1...most {
                let end = clock.now.advanced(by: limit)
                while clock.now < end {
                    if isOnScreen(sheet) { return }
                    try? await Task.sleep(for: step)
                    if Task.isCancelled { return }
                }
                guard !isOnScreen(sheet), time < most, again(), let next = ask() else { return }
                sheet = next
            }
        }
    }

    /// Whether `sheet` is up: its view is in a window. `presentingViewController` alone could be set while it's only waiting.
    private static func isOnScreen(_ sheet: UIViewController) -> Bool {
        sheet.viewIfLoaded?.window != nil
    }
}
#endif
