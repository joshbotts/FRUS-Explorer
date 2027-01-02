// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import WebKit

// MARK: - SelectionPayload

/// A live text selection reported to `onSelectionChanged` — offsets, text, footnote block, and
/// the bounding geometry that anchors the Mac's floating selection bar. A struct (not a positional
/// tuple) so the growing payload stays readable.
struct SelectionPayload: Equatable {
    /// Flat-text UTF-16 start offset, or `-1` for an out-of-document (footnote) selection.
    let start: Int
    /// Flat-text end offset, or `-1` for a footnote selection.
    let end: Int
    /// The raw selected string (`window.getSelection().toString()`), for pre-populating NARA lookup.
    let text: String
    /// The enclosing footnote body for a footnote selection, else `""` (#269).
    let blockText: String
    /// The selection's bounding rect in the web view's own point space (viewport CSS px at
    /// `scale == 1`), or `nil` when unavailable — anchors the Mac's floating selection bar. Nothing
    /// on iPhone or iPad reads it since #1540 retired the bar there.
    let rect: CGRect?
    /// `visualViewport.scale` at capture (`1` when unavailable / unzoomed). The iPhone and iPad bar
    /// read it to hide while pinch-zoomed; since #1540 retired that bar nothing reads it, and macOS
    /// never magnifies.
    let scale: CGFloat

    /// Creates a payload. `blockText`/`rect`/`scale` default so tests and in-document callers stay terse.
    init(start: Int, end: Int, text: String, blockText: String = "",
         rect: CGRect? = nil, scale: CGFloat = 1) {
        self.start = start
        self.end = end
        self.text = text
        self.blockText = blockText
        self.rect = rect
        self.scale = scale
    }

    /// `true` when the selection has valid in-document flat-text offsets (so it is highlightable);
    /// `false` for a footnote / out-of-document selection.
    var hasOffsets: Bool { start >= 0 && end > start }
}

// MARK: - FRUSSelectionEvent

/// The decoded outcome of a `selectionChanged` message from the selection bridge JS — a pure
/// value so decoding is unit-testable without a `WKScriptMessage` (which has no public
/// initializer). See `decodeFRUSSelectionEvent(from:)`.
enum FRUSSelectionEvent: Equatable {
    /// No live selection (collapsed/cleared).
    case cleared
    /// A live selection — in-document when `payload.hasOffsets`, else a footnote selection.
    case selection(SelectionPayload)
}

/// Decodes a `selectionChanged` message body into a `FRUSSelectionEvent`.
///
/// Returns `nil` for a malformed body (missing/non-integer `start`/`end`) or a degenerate
/// in-document range (`end <= start`). A footnote body with a missing/empty `blockText` falls
/// back to the raw selected text, so the footnote branch always has some block context. `rect`
/// and `scale` are tolerant — absent/malformed geometry decodes to `rect: nil, scale: 1`, so
/// older payload shapes (pre-rect) still decode cleanly.
func decodeFRUSSelectionEvent(from body: [String: Any]) -> FRUSSelectionEvent? {
    guard let start = body["start"] as? Int, let end = body["end"] as? Int else { return nil }
    let text = (body["text"] as? String) ?? ""
    let rect = decodeSelectionRect(body["rect"])
    let scale = CGFloat((body["scale"] as? NSNumber)?.doubleValue ?? 1)
    if start < 0 {
        guard !text.isEmpty else { return .cleared }
        let block = (body["blockText"] as? String) ?? ""
        return .selection(SelectionPayload(start: -1, end: -1, text: text,
                                           blockText: block.isEmpty ? text : block,
                                           rect: rect, scale: scale))
    }
    guard end > start else { return nil }
    return .selection(SelectionPayload(start: start, end: end, text: text, rect: rect, scale: scale))
}

/// Decodes a `{x,y,w,h}` rect dictionary from a selection's or a tapped highlight's message body — JS numbers arrive as
/// `NSNumber` (and plain `Double`/`Int` from unit tests bridge the same way). Returns `nil` when
/// absent or any field is missing/non-numeric, so a bar consumer treats it as "no anchor".
func decodeSelectionRect(_ value: Any?) -> CGRect? {
    guard let d = value as? [String: Any],
          let x = (d["x"] as? NSNumber)?.doubleValue,
          let y = (d["y"] as? NSNumber)?.doubleValue,
          let w = (d["w"] as? NSNumber)?.doubleValue,
          let h = (d["h"] as? NSNumber)?.doubleValue else { return nil }
    return CGRect(x: x, y: y, width: w, height: h)
}

// MARK: - HighlightTap

/// A tap on a highlight, as the page reports it (`kHighlightsJS`).
struct HighlightTap: Equatable {

    /// The highlight's `DocumentHighlight.startOffset`.
    let start: Int
    /// The highlight's `DocumentHighlight.endOffset`.
    let end: Int

    /// The color that the page draws the highlight in, by `HighlightColor`'s word: which of two over the same words was
    /// tapped (row L207).
    let color: String

    /// The box of the letter that was tapped, in the web view's own points. What the tap opens points at it (L173, the
    /// owner's answer 794).
    let rect: CGRect

    /// Reads a `highlightTapped` message's body, or returns `nil` for one without the offsets or the box.
    init?(body: [String: Any]) {
        guard let start = body["startOffset"] as? Int, let end = body["endOffset"] as? Int,
              let rect = decodeSelectionRect(body["rect"]) else { return nil }
        self.start = start
        self.end = end
        self.color = body["color"] as? String ?? ""
        self.rect = rect
    }
}

// MARK: - FRUSDocumentWebView

/// SwiftUI document renderer backed by `WKWebView`.
///
/// Replaces `FRUSDocumentRenderer` (SwiftUI VStack path) as the primary document
/// display surface beginning in Session 142. Session 141 adds the view and confirms
/// correct HTML rendering and CSS theming on both platforms; interactive callbacks
/// are wired in Session 142.
///
/// ## Usage
/// ```swift
/// FRUSDocumentWebView(model: renderModel)
///     .frame(maxWidth: .infinity, maxHeight: .infinity)
/// ```
///
/// With callbacks (Session 142+):
/// ```swift
/// FRUSDocumentWebView(
///     model: model,
///     onPersonTap:   { ref in vm.handlePersonTap(ref: ref) },
///     onGlossTap:    { ref in vm.handleGlossTap(ref: ref) },
///     onCrossRefTap: { target, vol, citing in handleCrossRefTap(target: target, volumeId: vol, citing: citing) }
/// )
/// ```
///
/// ## Reload strategy
/// `FRUSDocumentWebView` uses `WebViewSignature` to detect when the underlying HTML
/// must be rebuilt and reloaded. The signature covers:
/// - `model.documentId` and `model.volumeId` — the rendered document
/// - `colorScheme` — system appearance (light / dark)
/// - `textSize` — user text-size preference
/// - `measure` — the column's greatest width, from the user's Reading Width (#1665)
/// - `isEditorialNote` — whether the document is drawn as an editorial note, which the reader can
///   correct while it is open (#279, L173)
/// - `linesUnderHighlights` — whether each highlight color has a line of its own, from the system's
///   *Differentiate Without Color* (L207)
/// - `textScale` — what the text size set in iOS's Settings makes of `textSize` (L201)
///
/// A change to any of these seven values triggers a full `loadHTMLString` call. This
/// is acceptable because the web view is always displaying a single document; the
/// reload is imperceptible at human timescales (~10–50 ms for typical FRUS documents).
/// The same document loaded again keeps the reader's place, whatever changed (`ReaderPlace`).
///
/// ## Interactive callbacks
/// Callbacks receive the raw ref key from the `frusexplorer://` URL (e.g. `"p_HK1"`
/// for `frusexplorer://person/p_HK1`). The caller is responsible for resolving the
/// key to a `PersonEntry` or `GlossEntry` via the render model's lookup tables.
/// Session 142 adds `FRUSURLSchemeHandler` which drives these callbacks from
/// `WKURLSchemeHandler`; the `StubFRUSURLSchemeHandler` registered in Session 141
/// absorbs the navigation silently.
///
/// ## Session history
///   1.0 — Session 141: initial implementation; HTML display + theming; no callbacks
///   1.1 — Session 142: `FRUSURLSchemeHandler` replaces stub; callbacks dispatched
///   1.2 — Session 144: `renderHighlights(_:)` called after page load
///   1.3 — Session 145: `selectionChanged` message handler registered
///   1.4 — L173: a document whose type the reader corrects is drawn again where they are (`ReaderPlace`)
///   1.5 — L173 (the owner's answer 794): a tap on a highlight says where it was (`HighlightTap`)
///   1.6 — L173 (the owner's answer 845): a document opened at one of its footnotes comes to it. The note was looked for
///          before the page had loaded, and taken for one the document doesn't hold (`revealFootnote(on:)`)
///   1.7 — 2026-12-31 (row L207; the owner's answers 1058 and 1063): each highlight color but gray has a line of its own under
///          the words for a reader who turns on *Differentiate Without Color*; and a passage moved to another color is
///          painted again
///   1.8 — 2026-12-31 (row L201; the owner's answers 1090, 1091 and 1094): on iPhone and iPad a document's text follows the text
///          size set in iOS's Settings, with *Document Text Size* on top of it; and a document drawn again for any reason, a
///          change of size, width or appearance among them, keeps the reader's place, where only a corrected type did. A table
///          wider than the page slides in a box of its own, on the Mac too
///   1.9 — 2026-12-31 (row L216): goes to a highlight by its id (`HighlightReveal`), and takes VoiceOver along on iPhone and iPad
///   1.10 — 2027-01-01 (row L217): on iPhone and iPad a link to a footnote or an index entry takes VoiceOver there too, where it
///          only scrolled the page; and a link to a footnote of the document on the page leads there each time it's followed, where
///          the same one twice running did nothing the second time (`FootnoteReveal`)
public struct FRUSDocumentWebView: View {

    /// The document to render.
    public let model: FRUSDocumentRenderModel

    /// A footnote to reveal (#988): the one the document was opened at, or the one a link on the page names, or `nil`.
    ///
    /// Applied after a load for a reference that crossed into this document, and without a reload
    /// when it changes for one naming a note already on screen.
    var footnote: FootnoteReveal? = nil

    /// An index entry to scroll to, the one a "See" reference on the page named (Lane 2 of the
    /// editors' annotations follow-ups plan), or `nil`. Applied without a reload, each tap a new
    /// value, since the entry is always on the page on screen.
    var indexEntry: IndexEntryReveal? = nil

    /// The highlight to go to, the one whose row was chosen in the Research rail, or `nil`. Applied without a reload, each
    /// choice a new value, since the row and the page are of one document (L216). One chosen before the page is there is
    /// answered once it has loaded.
    var highlightReveal: HighlightReveal? = nil

    // MARK: Callbacks

    /// Called with the resolved `PersonEntry` (or `nil`) when a persName link is tapped.
    /// `FRUSURLSchemeHandler` builds a ref→entry lookup from the render model so the
    /// resolved entry is available without any extra work at the call site.
    public var onPersonTap: ((PersonEntry?) -> Void)? = nil

    /// Called with the resolved `GlossEntry` (or `nil`) when a gloss link is tapped.
    public var onGlossTap: ((GlossEntry?) -> Void)? = nil

    /// Called with the target document ID, the optional source volume ID and, for a page link in a
    /// footnote, what the footnote names (#1509).
    public var onCrossRefTap: ((String, String?, PageCitationHint?) -> Void)? = nil

    /// Called with the broken-ref detail (or `nil`) when an unresolvable `<ref>` is tapped.
    public var onBrokenRefTap: ((BrokenRefInfo?) -> Void)? = nil

    // MARK: Selection callbacks (Session 145)

    /// Called with a `SelectionPayload` when the user selects text in the WKWebView — offsets,
    /// raw text, the footnote `blockText` (#269), and the bounding `rect`/`scale` that anchor the
    /// floating selection bar (`rect` is in the web view's own point space).
    var onSelectionChanged: ((SelectionPayload) -> Void)? = nil

    /// Called when the selection is collapsed or cleared.
    var onSelectionCleared: (() -> Void)? = nil

    /// Called (throttled) when the document scrolls inside the web view while a selection is
    /// live — the anchoring `rect` has gone stale, so a floating bar consumer should dismiss.
    var onSelectionScrolled: (() -> Void)? = nil

    /// Called when the user taps within a non-stale highlight range.
    /// The tap says which highlight it is on, by its offsets and its color, so the caller can find it
    /// (`HighlightReview.tapped(_:in:)`) and show what can be done with it, where it was tapped.
    var onHighlightTapped: ((HighlightTap) -> Void)? = nil

    /// Stored highlights to render via the CSS Custom Highlight API after each
    /// page load. Updated highlights are re-rendered without a full HTML reload.
    var highlights: [DocumentHighlight] = []

    #if os(macOS)
    /// Find-in-document controller (#363 #5). The macOS representable hands it the live
    /// `WKWebView` so `WKWebView.find(_:configuration:)` can drive the find bar. `nil`
    /// where find-in-document isn't wired (macOS has no native find bar; iOS uses
    /// `isFindInteractionEnabled` instead, so this is macOS-only).
    var findController: DocumentFindController? = nil
    #else
    /// Find-in-document presenter (UI review F-7). The iOS representable hands it the live
    /// `WKWebView` so a menu item or toolbar button can raise the system find bar the web
    /// view already carries. The macOS twin drives a whole custom find UI; this one only
    /// opens UIKit's, because `isFindInteractionEnabled` supplies the rest.
    var findPresenter: DocumentFindPresenter? = nil

    /// Performs a verb chosen from the text-selection edit menu, whose start the app's own actions
    /// lead (#1540, `SelectionEditMenu`). `nil` adds no items. iOS-only: the Mac offers the same
    /// verbs on its floating selection bar.
    var onSelectionVerb: (@MainActor (SelectionVerb) -> Void)? = nil

    /// The colors that menu begins with, and what the reader calls each. Asked as the menu opens, so that it has the color
    /// used a moment ago.
    var selectionColors: @MainActor () -> SelectionEditMenu.Colors = { .init() }
    #endif

    // MARK: Environment

    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("frus.display.textSize") private var textSize: TextSizePreference = .medium
    /// Settings ▸ Display's Reading Width (#1665), on this device's ladder (`ReadingWidth`).
    @AppStorage(SettingsKeys.readingWidth) private var readingWidth: ReadingWidth = .standard
    /// Whether the reader has asked the system not to tell things apart by color alone (the owner's answer 1058).
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiatesWithoutColor
    #if os(iOS)
    /// The text size set in iOS's Settings, which the document follows (the owner's answer 1090). A Mac's own reaches only the
    /// apps that its Settings list.
    @Environment(\.dynamicTypeSize) private var systemTextSize
    #endif

    // MARK: Body

    public var body: some View {
        // Read here, so that a highlight that changes in place, by a confirmation or a move to another color, on this device or
        // another, runs this body again; and passed on, so that the web view is told.
        let painted = HighlightSignature.signature(of: highlights)
        #if os(macOS)
        _FRUSDocumentWebViewMac(
            model:              model,
            footnote:           footnote,
            indexEntry:         indexEntry,
            highlightReveal:    highlightReveal,
            colorScheme:        colorScheme,
            textSize:           textSize,
            measure:            readingWidth.measure,
            linesUnderHighlights: differentiatesWithoutColor,
            highlights:         highlights,
            painted:            painted,
            findController:     findController,
            onPersonTap:        onPersonTap,
            onGlossTap:         onGlossTap,
            onCrossRefTap:      onCrossRefTap,
            onBrokenRefTap:     onBrokenRefTap,
            onSelectionChanged: onSelectionChanged,
            onSelectionCleared: onSelectionCleared,
            onSelectionScrolled: onSelectionScrolled,
            onHighlightTapped:  onHighlightTapped
        )
        #else
        _FRUSDocumentWebViewiOS(
            model:              model,
            footnote:           footnote,
            indexEntry:         indexEntry,
            highlightReveal:    highlightReveal,
            colorScheme:        colorScheme,
            textSize:           textSize,
            textScale:          ReaderTextScale(systemTextSize),
            measure:            readingWidth.measure,
            linesUnderHighlights: differentiatesWithoutColor,
            highlights:         highlights,
            painted:            painted,
            findPresenter:      findPresenter,
            onPersonTap:        onPersonTap,
            onGlossTap:         onGlossTap,
            onCrossRefTap:      onCrossRefTap,
            onBrokenRefTap:     onBrokenRefTap,
            onSelectionChanged: onSelectionChanged,
            onSelectionCleared: onSelectionCleared,
            onSelectionScrolled: onSelectionScrolled,
            onHighlightTapped:  onHighlightTapped,
            onSelectionVerb:    onSelectionVerb,
            selectionColors:    selectionColors
        )
        #endif
    }
}

// MARK: - View modifier extensions

extension FRUSDocumentWebView {

    /// Supplies the stored highlights to render via the CSS Custom Highlight API.
    func highlights(_ newHighlights: [DocumentHighlight]) -> FRUSDocumentWebView {
        var copy = self; copy.highlights = newHighlights; return copy
    }

    #if os(macOS)
    /// Attaches the find-in-document controller (#363 #5) so ⌘F can drive
    /// `WKWebView.find` on this document's web view. macOS-only — iOS uses the
    /// web view's native `isFindInteractionEnabled`.
    func findController(_ controller: DocumentFindController) -> FRUSDocumentWebView {
        var copy = self; copy.findController = controller; return copy
    }
    #else
    /// Attaches the find-in-document presenter (UI review F-7) so a toolbar button or a
    /// keyboard command can raise this document's system find bar. iOS-only — macOS has
    /// no native find bar and drives `.findController(_:)` instead.
    func findPresenter(_ presenter: DocumentFindPresenter) -> FRUSDocumentWebView {
        var copy = self; copy.findPresenter = presenter; return copy
    }

    /// Leads the text-selection edit menu with the app's own actions (#1540) and performs the one
    /// chosen. iOS-only — the Mac's floating selection bar offers the same verbs.
    ///
    /// - Parameters:
    ///   - colors: The colors the menu begins with, and the reader's names for them. Asked as it opens.
    ///   - handler: Performs the verb chosen.
    func onSelectionVerb(colors: @escaping @MainActor () -> SelectionEditMenu.Colors,
                         _ handler: @escaping @MainActor (SelectionVerb) -> Void) -> FRUSDocumentWebView {
        var copy = self; copy.selectionColors = colors; copy.onSelectionVerb = handler; return copy
    }
    #endif

    /// Registers a callback for when the user makes a text selection in the web view. The
    /// `SelectionPayload` carries the flat-text offsets, raw text, footnote `blockText`, and the
    /// bounding `rect`/`scale` that anchor the floating selection bar.
    func onSelectionChanged(_ handler: @escaping (SelectionPayload) -> Void) -> FRUSDocumentWebView {
        var copy = self; copy.onSelectionChanged = handler; return copy
    }

    /// Registers a callback for when the selection is collapsed or cleared.
    func onSelectionCleared(_ handler: @escaping () -> Void) -> FRUSDocumentWebView {
        var copy = self; copy.onSelectionCleared = handler; return copy
    }

    /// Registers a callback fired (throttled) when a live selection scrolls inside the web view,
    /// so an anchored floating bar can dismiss before its rect goes stale.
    func onSelectionScrolled(_ handler: @escaping () -> Void) -> FRUSDocumentWebView {
        var copy = self; copy.onSelectionScrolled = handler; return copy
    }

    /// Registers a callback fired when the user taps inside a rendered highlight.
    /// The tap's offsets match `DocumentHighlight.startOffset`/`endOffset`
    /// so the caller can find the record (`HighlightReview.tapped(_:in:)`).
    func onHighlightTapped(_ handler: @escaping (HighlightTap) -> Void) -> FRUSDocumentWebView {
        var copy = self; copy.onHighlightTapped = handler; return copy
    }
}

// MARK: - Signature

/// A footnote to bring the reader to (#988): the one a document is opened at, or one that a link on the page names.
///
/// Each tap on a link is a new value, so that the same link leads there again once the reader has scrolled away (row L217).
/// The footnote a document is opened at is one value, however often its view names it: on iPhone and iPad a view does each time
/// the reader comes back to the document. The page goes to that one once (``_FRUSWebViewCoordinator/isFootnoteWaiting``).
struct FootnoteReveal: Equatable {
    /// The note's `xml:id` (`d11fn3`), as the link names it.
    let anchor: String
    /// Tells this tap from every other, or `nil` for the footnote the document was opened at.
    private let tap: UUID?

    /// The footnote a document is opened at, which a link in another document named.
    init(openedAt anchor: String) {
        self.anchor = anchor
        tap = nil
    }

    /// A tap on a link to a footnote of the document on the page.
    init(followedTo anchor: String) {
        self.anchor = anchor
        tap = UUID()
    }

    /// Whether a link on the page led here.
    var isFollowed: Bool { tap != nil }
}

/// An index entry a "See" reference named, to scroll to within the page on screen (Lane 2 of
/// `Planning/Editors-Annotations-Followups-2026-11-08.md`). Each tap is a new value, so a second tap
/// on the same entry after the reader has scrolled away lands again.
struct IndexEntryReveal: Equatable {
    /// The `<item>`'s `xml:id` (`in2`), as the reference names it.
    let anchor: String
    /// Tells this tap from every other. Until L217 it was a count, which on iPhone and iPad began again when the reader came back
    /// to the index from another document: the first tap then could be one that the page had answered, and did nothing.
    private let tap = UUID()

    /// A tap on a reference to the entry whose `xml:id` is `anchor`.
    init(anchor: String) { self.anchor = anchor }
}

/// A highlight to go to on the page (L216). Each choice of its row is a new value, so that a second one, after the reader has
/// scrolled away, goes there again.
///
/// The highlight is named by its id and not by its two places in the text. A reader's view can be handed another document
/// before it hears that the row is of the last one, and any two places are somewhere in any document. An id that isn't among
/// the page's highlights is nowhere, and the page stays where it is.
struct HighlightReveal: Equatable {
    /// The highlight's `id`.
    let id: UUID
    /// Tells this choice from every other. The page's web view keeps the last one it answered for as long as it lives, so a
    /// count that began again for another document could come to one that's been answered.
    private let choice = UUID()

    /// A choice of the row of the highlight with this `id`.
    init(id: UUID) { self.id = id }
}

/// Equality key used by the coordinator to decide whether to reload the web view.
///
/// Captures the seven inputs that, when changed, require a new `loadHTMLString` call.
struct WebViewSignature: Equatable {
    let documentId:  String
    let colorScheme: ColorScheme
    let textSize:    TextSizePreference
    /// The column's greatest width (#1665).
    let measure:     ReaderMeasure
    /// Whether the document is drawn as an editorial note (`FRUSDocumentRenderModel.isDrawnAsEditorialNote`). Without
    /// it a corrected document, whose id is the same, was given to the web view and never drawn (L173).
    let isEditorialNote: Bool
    /// Whether each highlight color has a line of its own under the words (L207).
    var linesUnderHighlights = false
    /// What the text size set in iOS's Settings makes of ``textSize``, or `nil` for nothing (L201).
    var textScale: ReaderTextScale?
    /// The volume that ``documentId`` is a number in: two volumes each have a `d100` (L201).
    var volumeId: String?

    static let empty = WebViewSignature(
        documentId:  "",
        colorScheme: .light,
        textSize:    .medium,
        measure:     .classic,
        isEditorialNote: false
    )

    /// Whether `next` is this page's own document, drawn another way, so that the reader is still reading it and keeps their
    /// place: under its corrected type (L173), or at another size, width or appearance (L201).
    func isSameDocument(as next: WebViewSignature) -> Bool {
        documentId == next.documentId && volumeId == next.volumeId
    }
}

extension FRUSDocumentRenderModel {

    /// Whether the body is drawn in the editorial note's block, which `FRUSDocumentAST.applyingClassificationOverride`
    /// puts it in or takes it out of when the reader corrects the document's type (#279).
    var isDrawnAsEditorialNote: Bool {
        if case .editorialNoteBlock? = bodyNodes.first { return true }
        return false
    }
}

// MARK: - ReaderPlace

/// Keeps the reader's place when the document they're reading is drawn again (L173).
///
/// A page that is loaded again opens at its top. When the reader corrects a document's type the body moves into the
/// editorial note's block or out of it, its lines break elsewhere, and a distance down the page means another line. So
/// the place is the first character in view and how far down the view it stands: the document's text is the same under
/// either type, and so is each character's offset in it (`window.FRUSOffsets`), which is what keeps a highlight on its
/// words. Below the document's text, among the footnotes, the place is the distance from the page's end. A page at its
/// top has none, and opens there again.
///
/// A change of the text's size, the column's width, the appearance or the lines under the highlights draws the page again
/// too, and since L201 keeps the place in the same way. Until then each took the reader to the document's top.
///
/// A page remembers the letter it landed by, and gives it again as long as it stands where it landed. Without that the reader
/// climbed: the letter lands somewhere along its new line, and the first letter in view is then that line's own, which is a
/// little further up the document. Five changes of text size and back took an iPhone's page up a line (L201).
///
/// The page carries its own landing, as the collection preview's does. It runs as the page's body ends, before the page
/// is first drawn, so that the document's top doesn't show on the way, and again once its images are in: unless the reader has
/// gone to a highlight by its row meanwhile, or to a footnote or an index entry by a link (``left``), where the second landing
/// would take them back.
///
/// Version history:
///   1.0 — L173: initial implementation
///   1.1 — 2026-12-31 (row L201): for any change that draws the same document again, and through several such changes, by the
///         letter that the page landed by
///   1.2 — 2026-12-31 (row L216): a reader who has gone to a highlight isn't taken back from it once the images are in
///   1.3 — 2027-01-01 (row L217): nor is one who has followed a link on the page
enum ReaderPlace {

    /// What the page keeps, once the reader has gone from the place it landed on to a highlight's passage (L216), or to where a
    /// link on it leads (L217).
    static let left = "window.FRUSPlaceIsLeft"

    /// Where the first character drawn at or after an offset stands in the view, or `null` past the last. A space at
    /// the end of a line, or the second of two, draws nothing and stands nowhere.
    private static let box = """
    const map = window.FRUSOffsets ? window.FRUSOffsets.charToNode : [];
    const box = (offset) => {
      for (let i = offset; i < map.length; i++) {
        const { node, localOffset } = map[i], range = new Range();
        if (node.nodeType === Node.TEXT_NODE) {
          range.setStart(node, localOffset);
          range.setEnd(node, localOffset + 1);
        } else {
          range.selectNode(node);
        }
        const rect = range.getBoundingClientRect();
        if (rect.height > 0) { return rect; }
      }
      return null;
    };
    """

    /// The script that reads the place on the page shown: JSON for ``page(_:landingOn:)``, or `null` at the page's top.
    static let read = """
    (() => {
      \(box)
      const landed = window.FRUSLanding, stands = landed ? box(landed.place.offset) : null;
      if (stands && Math.abs(stands.top - landed.top) < 1) { return JSON.stringify(landed.place); }
      if (window.scrollY <= 0) { return null; }
      let low = 0, high = map.length;
      while (low < high) {
        const middle = (low + high) >> 1, rect = box(middle);
        if (!rect || rect.bottom > 0) { high = middle; } else { low = middle + 1; }
      }
      const rect = box(low);
      return JSON.stringify(rect
        ? { offset: low, top: rect.top }
        : { fromEnd: document.documentElement.scrollHeight - window.scrollY });
    })()
    """

    /// `page`, landing on the place that ``read`` gave.
    ///
    /// - Parameters:
    ///   - page: The whole page, as `HTMLTemplate.build(model:colorScheme:textSize:measure:)` writes it.
    ///   - place: What ``read`` gave, or `nil` for a page that opens at its top.
    /// - Returns: The page to load.
    static func page(_ page: String, landingOn place: String?) -> String {
        guard let place else { return page }
        // The offset engine is the one the page is given once its body has ended, which is too late to land by.
        let script = """
        <script>
        \(kOffsetEngineJS)
        (() => {
          \(box)
          const place = \(place);
          const land = () => {
            const rect = 'offset' in place ? box(place.offset) : null;
            const y = rect ? window.scrollY + rect.top - place.top
                           : document.documentElement.scrollHeight - place.fromEnd;
            window.scrollTo(0, Math.max(0, y));
            if (rect) { window.FRUSLanding = { place, top: box(place.offset).top }; }
          };
          land();
          window.addEventListener('load', () => { if (!\(left)) { land(); } });
        })();
        </script>
        """
        guard let end = page.range(of: "</body>", options: .backwards) else { return page + script }
        return page.replacingCharacters(in: end.lowerBound..<end.lowerBound, with: script)
    }
}

// MARK: - Shared Coordinator

/// Shared navigation delegate for both the macOS and iOS web view representables.
///
/// Responsibilities:
/// - Tracks the last-rendered `WebViewSignature` to suppress no-op reloads.
/// - Holds a reference to the `FRUSURLSchemeHandler`.
/// - Stores pending highlights and calls `renderHighlights(on:)` after each
///   page load and whenever highlights change without a full HTML reload.
final class _FRUSWebViewCoordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler, @unchecked Sendable {

    /// Signature of the most-recently loaded content. Initialized to `.empty` so
    /// the first real document always triggers a load.
    var lastSignature: WebViewSignature = .empty

    /// The scheme handler registered with this view's `WKWebViewConfiguration`.
    /// Set by `makeNSView`/`makeUIView`; updated (not replaced) on each `update` call.
    var schemeHandler: FRUSURLSchemeHandler?

    // MARK: Highlight state

    /// Most-recently supplied highlights; rendered after every page load and on
    /// direct update when only highlights changed (no full HTML reload needed).
    var pendingHighlights: [DocumentHighlight] = []

    // MARK: Footnote reveal state (#988)

    /// The footnote to reveal, or `nil`.
    ///
    /// Applied on the same two occasions as `pendingHighlights`, and for the same reason: after a
    /// page load, for a reference that crossed into this document (15,633 of the 17,067 references to
    /// a footnote in the 553 catalogue volumes, 2027-01-01), and on a direct update with no reload,
    /// for one that named a note in the document already on screen (the other 1,434).
    var pendingFootnote: FootnoteReveal?

    /// The footnote most recently revealed on this page, so a re-render does not scroll the reader
    /// back to a footnote they have since navigated away from within the page.
    var lastRevealedFootnote: FootnoteReveal?

    /// Whether ``pendingFootnote`` is still to be gone to. A link on the page is, each time it's followed. The footnote the
    /// document was opened at is until the page has gone to any footnote: on iPhone and iPad its view names it again when the
    /// reader comes back to the document, and by then they have been to it, and perhaps to others since.
    var isFootnoteWaiting: Bool {
        guard let footnote = pendingFootnote, footnote != lastRevealedFootnote else { return false }
        return footnote.isFollowed || lastRevealedFootnote == nil
    }

    // MARK: Index entry reveal state (Lane 2 of the editors' annotations follow-ups plan)

    /// The index entry to scroll to, the one a "See" reference on the page named, or `nil`.
    var pendingIndexEntry: IndexEntryReveal?

    /// The entry most recently scrolled to. A tap is a new value (`IndexEntryReveal`), so a
    /// second tap on the same entry lands again, and a re-render does not.
    var lastRevealedIndexEntry: IndexEntryReveal?

    // MARK: Highlight reveal state (L216)

    /// The highlight to go to, or `nil`.
    var pendingHighlightReveal: HighlightReveal?

    /// The highlight that the reader was last brought to. A choice of its row is a new value (``HighlightReveal``).
    ///
    /// It's kept when another document comes into the view, where the two records above are let go: a footnote of that document
    /// can have the last one's name, and no two choices of a row are the same.
    var lastHighlightReveal: HighlightReveal?

    /// The `renderingVersion` for the currently loaded document; used to compute
    /// `HighlightDTO.isStale`.
    var currentRenderingVersion: String = ""

    /// IDs of the last highlights passed to `updateNSView`/`updateUIView`, used to
    /// detect changes that require a `renderHighlights` call without a full reload.
    var lastHighlightSignature: [HighlightSignature] = []

    // MARK: Selection state (Session 145)

    /// Fired when JS reports a valid text selection.
    var onSelectionChanged: ((SelectionPayload) -> Void)?
    /// Fired when JS reports the selection was cleared (`{start: -1, end: -1}`).
    var onSelectionCleared: (() -> Void)?
    /// Fired (throttled) when the document scrolls with a live selection — the anchor rect is stale.
    var onSelectionScrolled: (() -> Void)?
    /// Fired when the user taps inside a rendered highlight range.
    var onHighlightTapped: ((HighlightTap) -> Void)?

    /// The selection the page reported last, or `nil` once it reported a clear or a new page loaded
    /// (#1540).
    ///
    /// The iOS edit menu reads this when UIKit builds it (`_FRUSEditMenuWebView.buildMenu`), to decide
    /// whether the selection may be highlighted: a footnote selection has no document offsets. It is
    /// kept here, where each report arrives, rather than read back from the SwiftUI view's state, so
    /// the menu sees a report as soon as the web view delivers it.
    private(set) var liveSelection: SelectionPayload?

    /// Records a decoded `selectionChanged` report and forwards it to the view's callbacks.
    ///
    /// Factored out of `userContentController(_:didReceive:)` because a `WKScriptMessage` cannot be
    /// built in a test.
    /// - Parameter event: The decoded report.
    func receive(_ event: FRUSSelectionEvent) {
        switch event {
        case .cleared:
            liveSelection = nil
            onSelectionCleared?()
        case .selection(let payload):
            // In-document (`payload.hasOffsets`) or footnote selection; the payload carries
            // the offsets/text/blockText plus the rect/scale that anchor the Mac's floating bar.
            liveSelection = payload
            onSelectionChanged?(payload)
        }
    }

    /// Forgets the live selection when a new page loads: the outgoing page's selection is gone, and
    /// a reload need not report a clear.
    func forgetSelection() {
        liveSelection = nil
    }

    // MARK: WKScriptMessageHandler

    /// Receives `selectionChanged`, `selectionScrolled`, and `highlightTapped` messages from
    /// `frus-selection.js` / `kSelectionJS`.
    ///
    /// A `selectionChanged` body carries `"start"`, `"end"`, `"text"`, and — per selection kind —
    /// `"blockText"` (footnote body) plus `"rect"`/`"scale"` (bar-anchor geometry). `start == -1`
    /// with empty text signals selection cleared; `start >= 0 && end > start` is a valid
    /// in-document range in flat-text UTF-16 offsets (`kSelectionJS` counts a JS string's
    /// `length`, which is UTF-16 code units — this comment said Unicode scalar, and the two agree
    /// on every BMP character). `selectionScrolled` (empty body) is
    /// the throttled stale-rect hide signal. Decoding is factored into the pure
    /// `decodeFRUSSelectionEvent(from:)` so it is unit-testable without a `WKScriptMessage`.
    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage
    ) {
        guard let body = message.body as? [String: Any] else { return }

        switch message.name {
        case "selectionChanged":
            if let event = decodeFRUSSelectionEvent(from: body) {
                receive(event)
            }

        case "selectionScrolled":
            // A live selection scrolled inside the web view: the anchoring rect is now stale.
            onSelectionScrolled?()

        case "highlightTapped":
            if let tap = HighlightTap(body: body) {
                onHighlightTapped?(tap)
            }

        default:
            break
        }
    }

    // MARK: CSS Custom Highlight API

    /// Serialises `pendingHighlights` to JSON and calls
    /// `window.FRUSHighlights.render(...)` on the given web view.
    ///
    /// Safe to call with an empty array — `FRUSHighlights.render([])` just calls
    /// `CSS.highlights.clear()`, which removes any stale paints from a prior page.
    func renderHighlights(on webView: WKWebView) async {
        let dtos = pendingHighlights.map { h in
            DocumentHighlight.HighlightDTO(h, currentVersion: currentRenderingVersion)
        }
        guard let json = try? JSONEncoder().encode(dtos),
              let jsonStr = String(data: json, encoding: .utf8) else { return }
        let script = "if(window.FRUSHighlights){window.FRUSHighlights.render(\(jsonStr))}"
        _ = try? await webView.evaluateJavaScript(script)

        #if DEBUG
        let staleCount = dtos.filter { $0.isStale }.count
        if staleCount > 0 {
            print("[FRUSDocumentWebView] renderHighlights: \(dtos.count) highlights, "
                  + "\(staleCount) stale")
        }
        #endif
    }

    /// Scrolls the pending footnote's endnote entry into view and flashes it (#988), with the kit's
    /// `FootnoteLanding` script, which says why the target is the endnote `<li>` and not the
    /// popover `<aside>`.
    ///
    /// The reveal is a scroll and a class toggle: no DOM node is created, split, or removed, so the
    /// live `Text` references in `window.FRUSOffsets.charToNode` stay valid.
    ///
    /// Returns `true` when the anchor existed in this document. A `false` means the note is not
    /// here — distinct from the call failing, which returns `false` too but is logged separately.
    ///
    /// On iPhone and iPad VoiceOver goes along, and reads on from the note.
    @discardableResult
    func revealFootnote(on webView: WKWebView) async -> Bool {
        guard isFootnoteWaiting, let footnote = pendingFootnote,
              let script = FootnoteLanding.script(anchor: footnote.anchor) else { return false }
        // The script is the kit's (`FootnoteLanding`), which says why its scroll is synchronous and
        // falls back to `auto` when the page is hidden: FRUS Explorer Light's reader runs it too.
        let isLoading = webView.isLoading, found = await land(by: script, on: webView)
        // L173 (the owner's answer 845): SwiftUI updates the view of a document opened at a note before its page has
        // loaded, and a page that's still loading may not have the note yet. `didFinish` asks again.
        guard found || !isLoading else { return false }
        // Recorded even when the note was absent, so a failed reveal is not retried on every
        // subsequent update for as long as the reader stays on the document.
        lastRevealedFootnote = footnote
        #if DEBUG
        if !found {
            print("[FRUSDocumentWebView] revealFootnote: \(footnote.anchor) not present in this document")
        }
        #endif
        #if os(iOS)
        if found { await takeVoiceOver(on: webView, by: FootnoteLanding.focusScript(anchor: footnote.anchor, after: voiceOverWaits)) }
        #endif
        return found
    }

    /// Scrolls the pending index entry's `<li>` into view and flashes it, with the kit's
    /// `IndexEntryLanding` script: the same scroll as a footnote's (`FootnoteLanding` says why it
    /// is synchronous), on the `id="ix-…"` the serializer writes for an item with an `xml:id`.
    ///
    /// Returns `true` when the entry is on this page. Recorded either way, so a missing entry is
    /// not retried on every update; the next tap is a new value and is tried again.
    ///
    /// On iPhone and iPad VoiceOver goes along, and reads on from the entry.
    @discardableResult
    func revealIndexEntry(on webView: WKWebView) async -> Bool {
        guard let entry = pendingIndexEntry, entry != lastRevealedIndexEntry else { return false }
        guard let script = IndexEntryLanding.script(anchor: entry.anchor) else { return false }
        let isLoading = webView.isLoading, found = await land(by: script, on: webView)
        // As for a footnote (L173): a long index can be tapped before all of it has loaded. `didFinish` asks again.
        guard found || !isLoading else { return false }
        lastRevealedIndexEntry = entry
        #if DEBUG
        if !found {
            print("[FRUSDocumentWebView] revealIndexEntry: \(entry.anchor) not present in this page")
        }
        #endif
        #if os(iOS)
        if found { await takeVoiceOver(on: webView, by: IndexEntryLanding.focusScript(anchor: entry.anchor, after: voiceOverWaits)) }
        #endif
        return found
    }

    /// Goes to the pending highlight's passage and washes it, with the kit's `HighlightLanding` script (L216), by the places
    /// that the highlight has now: *Move Here* can have changed them since its row was drawn.
    ///
    /// Returns `true` when the page has the passage. Recorded either way, as for an index entry; the next choice of the row is
    /// a new value and is tried again.
    ///
    /// On iPhone and iPad VoiceOver goes along, to the paragraph that the passage begins in, and reads on from there.
    @discardableResult
    func revealHighlight(on webView: WKWebView) async -> Bool {
        guard let reveal = pendingHighlightReveal, reveal != lastHighlightReveal else { return false }
        let isLoading = webView.isLoading, highlight = pendingHighlights.first { $0.id == reveal.id }
        var found = false
        if let highlight {
            found = await land(by: HighlightLanding.script(start: highlight.startOffset, end: highlight.endOffset), on: webView)
        }
        // As for a footnote (L173): the page may not have the passage's text yet. `didFinish` asks again.
        guard found || !isLoading else { return false }
        lastHighlightReveal = reveal
        #if DEBUG
        if !found { print("[FRUSDocumentWebView] revealHighlight: \(reveal.id) has no passage on this page") }
        #endif
        #if os(iOS)
        if found, let highlight {
            await takeVoiceOver(on: webView, by: HighlightLanding.focusScript(
                start: highlight.startOffset, end: highlight.endOffset, after: voiceOverWaits))
        }
        #endif
        return found
    }

    /// Brings the page to where one of the kit's landings goes, and answers whether the page has that. A page that was drawn again
    /// then gives up the place it landed on, which it would take the reader back to once its images are in (``ReaderPlace/left``).
    private func land(by script: String, on webView: WKWebView) async -> Bool {
        let script = "(() => { const went = \(script); if (went) { \(ReaderPlace.left) = true; } return went; })()"
        return (try? await webView.evaluateJavaScript(script)) as? Bool ?? false
    }

    #if os(iOS)
    /// Whether VoiceOver is on. A test answers for itself, since none can turn it on.
    var isVoiceOverOn: @MainActor () -> Bool = { UIAccessibility.isVoiceOverRunning }

    /// Where on the screen VoiceOver stands, or `nil` where the app isn't told. A test answers for itself here too.
    var voiceOverPlace: @MainActor () -> CGRect? = {
        (UIAccessibility.focusedElement(using: .notificationVoiceOver) as? NSObject)?.accessibilityFrame
    }

    /// How long the page waits before it takes VoiceOver along, in milliseconds. By then its own scroll is over, and so is what
    /// VoiceOver does by itself when a page has just come up, or a rail that covered it has closed, which takes about half a
    /// second: it goes to the top of the screen. A test waits less.
    var voiceOverWaits = 1_000

    /// What looks after VoiceOver once it has been taken along, until it's in the page. Another landing ends it.
    private(set) var voiceOverTrip: Task<Void, Never>?

    /// Takes VoiceOver to where the page has just been brought, by the kit's `script`. It isn't where a page is scrolled to, and it
    /// goes where the keyboard's focus goes. So this is done while VoiceOver is on, and at no other time: everyone else's keyboard
    /// stays where it is.
    ///
    /// Where it stands is asked half a second later. While that's on something outside the page it's taken along again, twice at most.
    private func takeVoiceOver(on webView: WKWebView, by script: String?) async {
        guard isVoiceOverOn(), let script else { return }
        voiceOverTrip?.cancel()
        await focus(by: script, in: webView)
        voiceOverTrip = Task { @MainActor [weak self, weak webView] in
            for _ in 1...2 {
                guard let waits = self?.voiceOverWaits else { return }
                try? await Task.sleep(for: .milliseconds(waits * 3 / 2))
                guard !Task.isCancelled, let self, let webView, isVoiceOverOn(), isVoiceOverOutside(webView) else { return }
                await focus(by: script, in: webView)
            }
        }
    }

    /// Gives the page the keyboard, and then an element of it the focus, by `script`.
    ///
    /// A page that a link has just opened doesn't have the keyboard, and what takes the focus in it then tells no one: with the
    /// focus on the note, VoiceOver stood on *Back*, and after five seconds too (an iPhone 17 under iOS 27.0, January 2, 2027). A
    /// page that the reader has touched has it already.
    private func focus(by script: String, in webView: WKWebView) async {
        webView.becomeFirstResponder()
        _ = try? await webView.evaluateJavaScript(script)
    }

    /// Whether VoiceOver stands on something that isn't in the page, such as a button of the bar over it. The page is one element to
    /// the app, as large as itself, wherever in it VoiceOver is.
    private func isVoiceOverOutside(_ page: WKWebView) -> Bool {
        guard let place = voiceOverPlace() else { return false }
        return !UIAccessibility.convertToScreenCoordinates(page.bounds, in: page).contains(CGPoint(x: place.midX, y: place.midY))
    }
    #endif

    // MARK: The same document drawn again (L173, L201)

    /// Where the page that's loading will land, and of which document it is, from when it's asked for until it has loaded.
    ///
    /// A reader who moves through several text sizes, as with the slider in Control Center, asks for the next page before the
    /// last has loaded. The page on the screen may then have no text yet and stand at its top, so its place isn't theirs. The
    /// one the last page was given is.
    @MainActor private var landing: (page: WebViewSignature, place: String?)?

    /// Loads `html`, the document on the page drawn another way, where the reader is (``ReaderPlace``). The
    /// footnote or index entry they came for keeps its record, so the page isn't brought back to it.
    ///
    /// - Parameters:
    ///   - html: The page to load.
    ///   - signature: The page's signature, which another page may take before the place is read; that one is shown.
    ///   - webView: The web view the document is drawn in.
    @MainActor
    func drawAgain(_ html: String, for signature: WebViewSignature, in webView: WKWebView) {
        Task { @MainActor in
            let place: String?
            if let landing, landing.page.isSameDocument(as: signature) {
                place = landing.place
            } else {
                place = (try? await webView.evaluateJavaScript(ReaderPlace.read)) as? String
            }
            guard lastSignature == signature else { return }
            landing = (signature, place)
            webView.loadHTMLString(ReaderPlace.page(html, landingOn: place), baseURL: nil)
        }
    }

    // MARK: WKNavigationDelegate

    /// After each successful page load, paint any pending highlights and reveal any pending
    /// footnote (#988) — this is the path a reference that crossed into another document takes,
    /// since crossing one mounts a fresh web view — or index entry, or highlight.
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        Task { @MainActor in
            landing = nil
            await renderHighlights(on: webView)
            await revealFootnote(on: webView)
            await revealIndexEntry(on: webView)
            await revealHighlight(on: webView)
        }
    }

    /// Allows the initial HTML load and dispatches `frusexplorer://` link taps.
    ///
    /// When the tapped link uses the `frusexplorer` scheme, the person/gloss/cross-ref
    /// callback is fired here (via `FRUSURLSchemeHandler.dispatch(url:)`) and the
    /// navigation is cancelled. Cancelling is required so the scheme handler's empty
    /// response can't replace the document — but it also prevents the scheme handler's
    /// `webView(_:start:)` from running, so this is the only reliable place to dispatch
    /// interactive links (the scheme task does not start on macOS once cancelled).
    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction
    ) async -> WKNavigationActionPolicy {
        guard let url = navigationAction.request.url, url.scheme == "frusexplorer" else {
            return .allow
        }
        let handler = schemeHandler
        await MainActor.run { handler?.dispatch(url: url) }
        return .cancel
    }

    #if DEBUG
    func webView(
        _ webView: WKWebView,
        didFailProvisionalNavigation navigation: WKNavigation!,
        withError error: any Error
    ) {
        print("[FRUSDocumentWebView] provisional navigation failed: \(error.localizedDescription)")
    }

    func webView(
        _ webView: WKWebView,
        didFail navigation: WKNavigation!,
        withError error: any Error
    ) {
        print("[FRUSDocumentWebView] navigation failed: \(error.localizedDescription)")
    }
    #endif
}

// MARK: - macOS Representable

#if os(macOS)

/// macOS-specific `NSViewRepresentable` shell for `WKWebView`.
struct _FRUSDocumentWebViewMac: NSViewRepresentable {

    let model:          FRUSDocumentRenderModel
    /// The footnote to reveal (#988), or `nil`. See `FRUSDocumentWebView.footnote`.
    let footnote: FootnoteReveal?
    /// The index entry to scroll to, or `nil`. See `FRUSDocumentWebView.indexEntry`.
    let indexEntry: IndexEntryReveal?
    /// The highlight to go to, or `nil`. See `FRUSDocumentWebView.highlightReveal`.
    let highlightReveal: HighlightReveal?
    let colorScheme:    ColorScheme
    let textSize:       TextSizePreference
    /// The column's greatest width (#1665).
    let measure:        ReaderMeasure
    /// Whether each highlight color has a line of its own under the words (L207).
    let linesUnderHighlights: Bool
    let highlights:     [DocumentHighlight]
    /// What the page paints of ``highlights``, which says whether they need painting again.
    let painted:        [HighlightSignature]
    /// Find-in-document controller (#363 #5); receives the live `WKWebView` on creation.
    var findController:     DocumentFindController?
    var onPersonTap:        ((PersonEntry?) -> Void)?
    var onGlossTap:         ((GlossEntry?) -> Void)?
    var onCrossRefTap:      ((String, String?, PageCitationHint?) -> Void)?
    var onBrokenRefTap:     ((BrokenRefInfo?) -> Void)?
    var onSelectionChanged: ((SelectionPayload) -> Void)?
    var onSelectionCleared: (() -> Void)?
    var onSelectionScrolled: (() -> Void)?
    var onHighlightTapped:  ((HighlightTap) -> Void)?

    // MARK: NSViewRepresentable

    func makeNSView(context: Context) -> WKWebView {
        let handler = FRUSURLSchemeHandler()
        context.coordinator.schemeHandler = handler

        let webView = WKWebView(
            frame: .zero,
            configuration: WKWebViewConfiguration.frusExplorerConfiguration(
                schemeHandler:  handler,
                messageHandler: context.coordinator
            )
        )
        webView.navigationDelegate = context.coordinator
        webView.autoresizingMask   = [.width, .height]
        webView.setValue(false, forKey: "drawsBackground")
        // Hand the live web view to the find controller (#363 #5). Deferred off the view-update
        // pass so the controller's @Observable state isn't mutated mid-render.
        if let findController {
            Task { @MainActor in findController.webView = webView }
        }
        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        let renderingVersion = ASTToRenderNodeConverter.renderingVersion(for: model)
        // R-5 P3: id + offsets + renderingVersion, so an in-place confirm (same id, new version)
        // repaints — an id-only comparison left a confirmed highlight amber until reload. L207: and the color.
        let newHighlightSignature = painted
        let highlightsChanged = newHighlightSignature != context.coordinator.lastHighlightSignature

        // Always sync highlight state before any reload/render decision.
        context.coordinator.pendingHighlights        = highlights
        context.coordinator.currentRenderingVersion  = renderingVersion
        context.coordinator.lastHighlightSignature   = newHighlightSignature
        // #988. Whether the note is still to be gone to is the coordinator's to say, by its own
        // record, so a reveal is attempted exactly once for each tap, and for the note the document
        // was opened at, however many times SwiftUI re-runs this update.
        context.coordinator.pendingFootnote          = footnote
        let footnoteChanged = context.coordinator.isFootnoteWaiting
        // The index entry a "See" reference named, by the same rule; a tap is a new value.
        let indexEntryChanged = indexEntry != nil
            && indexEntry != context.coordinator.lastRevealedIndexEntry
        context.coordinator.pendingIndexEntry        = indexEntry
        // The highlight whose row was chosen, by the same rule (L216).
        let highlightRevealChanged = highlightReveal != nil
            && highlightReveal != context.coordinator.lastHighlightReveal
        context.coordinator.pendingHighlightReveal   = highlightReveal

        let sig = WebViewSignature(
            documentId:  model.documentId,
            colorScheme: colorScheme,
            textSize:    textSize,
            measure:     measure,
            isEditorialNote: model.isDrawnAsEditorialNote,
            linesUnderHighlights: linesUnderHighlights,
            volumeId:    model.volumeId
        )
        // Always sync selection callbacks (lightweight — just closure assignments)
        context.coordinator.onSelectionChanged = onSelectionChanged
        context.coordinator.onSelectionCleared = onSelectionCleared
        context.coordinator.onSelectionScrolled = onSelectionScrolled
        context.coordinator.onHighlightTapped  = onHighlightTapped

        if context.coordinator.lastSignature != sig {
            let isSameDocument = context.coordinator.lastSignature.isSameDocument(as: sig)
            context.coordinator.lastSignature = sig
            context.coordinator.schemeHandler?.register(model: model)
            context.coordinator.schemeHandler?.onPersonTap   = onPersonTap
            context.coordinator.schemeHandler?.onGlossTap    = onGlossTap
            context.coordinator.schemeHandler?.onCrossRefTap = onCrossRefTap
            context.coordinator.schemeHandler?.onBrokenRefTap = onBrokenRefTap
            let html = HTMLTemplate.build(model: model, colorScheme: colorScheme, textSize: textSize,
                                          measure: measure, linesUnderHighlights: linesUnderHighlights,
                                          boxesTables: true)
            context.coordinator.forgetSelection()
            // The document they're reading, under its corrected type (L173) or drawn another way (L201): they stay where they are.
            if isSameDocument {
                context.coordinator.drawAgain(html, for: sig, in: webView)
                return
            }
            // A new page: whatever was revealed belonged to the outgoing document, so clear the
            // record and let `didFinish` apply the pending anchor against the incoming one.
            context.coordinator.lastRevealedFootnote = nil
            context.coordinator.lastRevealedIndexEntry = nil
            webView.loadHTMLString(html, baseURL: nil)
        } else if highlightsChanged || footnoteChanged || indexEntryChanged || highlightRevealChanged {
            Task { @MainActor in
                if highlightsChanged {
                    await context.coordinator.renderHighlights(on: webView)
                }
                // No reload happened, so `didFinish` will not fire — this is the only path that
                // serves a reference to a note in the document already on screen, and the one
                // every index "See" reference takes.
                if footnoteChanged {
                    await context.coordinator.revealFootnote(on: webView)
                }
                if indexEntryChanged {
                    await context.coordinator.revealIndexEntry(on: webView)
                }
                if highlightRevealChanged {
                    await context.coordinator.revealHighlight(on: webView)
                }
            }
        }
    }

    func makeCoordinator() -> _FRUSWebViewCoordinator { _FRUSWebViewCoordinator() }
}

#else

// MARK: - iOS edit menu (#1540)

/// The reader's own items for the system edit menu on iPhone and iPad (#1540): the two highlight colours used last,
/// *Highlight*, which lists all seven, then Excerpt, Look Up in NARA and Note — the ``SelectionVerb``s the Mac's floating
/// bar offers.
///
/// ## Why the menu and not a bar
/// The iOS reader used to draw the Mac's bar below the selection (Research-rail D3), assuming UIKit
/// keeps its edit menu above. UIKit puts the menu below a selection too, and the bar flipped above
/// near the bottom edge, so the two covered each other. The owner chose (2026-09-29) to put the app's
/// actions into the menu, which is also what VoiceOver, Voice Control and Full Keyboard Access
/// already know how to reach. They lead it, because on iPhone the menu pages behind a chevron and an
/// item after the system's would be on a later page.
///
/// ## Why two dots and a list
/// The menu's row holds four dots and *Excerpt* on an iPhone, and each item in it is a dot or a word, never both. Seven
/// would push *Excerpt* and the rest behind the chevron, and tell no color by its name (the owner's answer 1059). The two
/// are the colours used last (`HighlightColorsUsed`), and *Highlight* has every colour by the reader's name for it.
///
/// A colour in the row is drawn as a dot of that colour with no title; its name ("Highlight Yellow", or "Highlight as
/// Policy, blue") is the dot IMAGE's accessibility label, which is where the menu reads an untitled item's name for
/// VoiceOver. The list that the arrow opens has the reader's name for it beside the dot.
///
/// Version history:
///   1.0 — #1540: initial implementation
///   1.1 — 2026-12-31 (row L207; the owner's answers 963, 1059 and 1064): two dots and *Highlight*, where it had four dots
@MainActor
enum SelectionEditMenu {

    /// The identifier of the inline group the app's items are inserted as.
    static let identifier = UIMenu.Identifier("bottsywattsy.FRUS-Explorer.selectionVerbs")

    /// The identifier of the list that *Highlight* opens.
    static let listIdentifier = UIMenu.Identifier("bottsywattsy.FRUS-Explorer.selectionVerbs.colors")

    /// The colours the menu's row begins with, and what the reader calls each colour.
    struct Colors {
        /// The two used last, in the colours' usual order.
        var used = HighlightColorsUsed.two(last: nil, before: nil)
        /// The reader's names for the colours.
        var names = HighlightColorNames()
    }

    /// The verbs a selection offers besides the colours: Excerpt, Look Up in NARA and Note for one in the document body, and
    /// only the last two for one in a footnote, which has no offsets to anchor a highlight or an excerpt.
    /// - Parameter hasDocumentOffsets: Whether the selection lies in the document body.
    /// - Returns: The verbs, in menu order.
    static func verbs(hasDocumentOffsets: Bool) -> [SelectionVerb] {
        SelectionVerb.allInOrder.filter { verb in
            if case .highlight = verb { return false }
            return hasDocumentOffsets || !verb.needsDocumentOffsets
        }
    }

    /// The inline group of the app's items, ready to insert at the start of the menu.
    /// - Parameters:
    ///   - hasDocumentOffsets: Whether the selection lies in the document body.
    ///   - colors: The colours it begins with, and the reader's names.
    ///   - perform: Called with the chosen verb.
    /// - Returns: An inline menu: for a selection in the body two dots and the list of colours, then an action for each other
    ///   verb.
    static func menu(hasDocumentOffsets: Bool, colors: Colors = Colors(),
                     perform: @escaping @MainActor (SelectionVerb) -> Void) -> UIMenu {
        var items: [UIMenuElement] = []
        if hasDocumentOffsets {
            items = colors.used.map { dotAction(for: $0, names: colors.names, perform: perform) }
            items.append(list(names: colors.names, perform: perform))
        }
        items += verbs(hasDocumentOffsets: hasDocumentOffsets).map { verb in
            UIAction(title: verb.title, image: verb.systemImage.flatMap { UIImage(systemName: $0) },
                     handler: handler(for: verb, perform: perform))
        }
        return UIMenu(title: "", identifier: identifier, options: .displayInline, children: items)
    }

    /// *Highlight*: every colour, by the reader's name for it, with its dot.
    private static func list(names: HighlightColorNames,
                             perform: @escaping @MainActor (SelectionVerb) -> Void) -> UIMenu {
        UIMenu(title: String(localized: "selectionBar.highlight", defaultValue: "Highlight"),
               image: UIImage(systemName: "highlighter"), identifier: listIdentifier,
               children: DocumentHighlight.Color.allCases.map { color in
                   UIAction(title: names.inMenu(color), image: dot(color),
                            handler: handler(for: .highlight(color), perform: perform))
               })
    }

    /// One colour of the row: an untitled dot, which carries its name for VoiceOver.
    private static func dotAction(for color: DocumentHighlight.Color, names: HighlightColorNames,
                                  perform: @escaping @MainActor (SelectionVerb) -> Void) -> UIAction {
        // The menu names an untitled item from its IMAGE's label. Measured on iPad Pro 13-inch
        // (M5), iOS 26.5: with the name set on the action instead, the menu's accessibility tree
        // read every dot as "Circle", the symbol's own description.
        let image = dot(color)
        image?.accessibilityLabel = SelectionVerb.highlight(color).spokenTitle(calling: names)
        let action = UIAction(title: "", image: image, handler: handler(for: .highlight(color), perform: perform))
        // The arrow opens the whole menu as a list, and at an accessibility text size that list leaves the images out, so an
        // item with no words was a blank row. The list shows a subtitle, and the row doesn't (seen in iOS 27.0).
        if #available(iOS 27.0, *) { action.subtitle = names.inMenu(color) }
        return action
    }

    /// What an item does when it is chosen.
    private static func handler(for verb: SelectionVerb,
                                perform: @escaping @MainActor (SelectionVerb) -> Void) -> UIActionHandler {
        // UIKit runs a menu action's handler on the main thread; the handler type says no actor.
        { _ in MainActor.assumeIsolated { perform(verb) } }
    }

    /// A filled circle in the highlight's own colour, drawn as is rather than tinted by the menu.
    /// - Parameter color: The highlight colour.
    /// - Returns: The image.
    static func dot(_ color: DocumentHighlight.Color) -> UIImage? {
        UIImage(systemName: "circle.fill")?
            .withTintColor(UIColor(color.swiftUIColor), renderingMode: .alwaysOriginal)
    }
}

/// The iOS reader's `WKWebView`, which leads the text-selection edit menu with the app's own
/// actions (#1540).
///
/// UIKit assembles the edit menu by asking each responder from the web view's content view up to
/// build it (`buildMenu(with:)`, the `.context` system), and the web view is one of them. This puts
/// ``SelectionEditMenu``'s group at the start of the menu's root, after WebKit has added its own
/// items, so the app's come first. The same subclass, inserting after the standard edit group, was
/// the reader's before Research-rail Phase B (ba70b18f).
///
/// The group is built only for a selection the page has reported (`selectionReports`), and its
/// colours and Excerpt only for one with document offsets. Choosing an item performs the verb and
/// then clears the selection: a new highlight is hidden under the selection's own tint until it
/// goes, and a selection left behind would offer the menu again for a passage already handled —
/// the retired bar's tap cleared it the same way.
///
/// The report is a script message, so it arrives asynchronously, while UIKit builds the menu once
/// per presentation from WebKit's own selection. A menu built before the report lands has no app
/// items (when nothing was reported before), or items gated on the PREVIOUS selection (after a
/// direct change from one selection to another), so a footnote selection can be offered a colour
/// and Excerpt: the reader keeps no range for one, so a colour does nothing and Excerpt captures
/// the text without anchors. Either lasts until the menu is shown again. Only the UI suite's 1.2 s
/// press has been measured; a report that the colours are sometimes missing points here.
///
/// Version history:
///   1.0 — #1540: initial implementation
///   1.1 — 2026-12-31 (row L207): asks for the colours the menu begins with as it is built
final class _FRUSEditMenuWebView: WKWebView {

    /// The coordinator receiving this page's selection reports; weak, since the representable owns it.
    weak var selectionReports: _FRUSWebViewCoordinator?

    /// Performs a verb chosen from the edit menu, or `nil` to add no items.
    var onSelectionVerb: (@MainActor (SelectionVerb) -> Void)?

    /// The colours the menu begins with, and the reader's names for them, read as it is built.
    var selectionColors: @MainActor () -> SelectionEditMenu.Colors = { .init() }

    override func buildMenu(with builder: any UIMenuBuilder) {
        super.buildMenu(with: builder)
        // Only the selection edit menu — never the iPad's main menu bar.
        guard builder.system == .context, let group = selectionGroup() else { return }
        builder.insertChild(group, atStartOfMenu: .root)
    }

    /// The app's group for the menu UIKit is building, or `nil` to add nothing: when no handler is
    /// attached, or the page has reported no selection with text.
    /// - Returns: The colours and every other verb for a selection in the document body, Look Up in
    ///   NARA and Note for one in a footnote.
    func selectionGroup() -> UIMenu? {
        guard let onSelectionVerb else { return nil }
        guard let selection = selectionReports?.liveSelection, !selection.text.isEmpty else {
            #if DEBUG
            print("[FRUSDocumentWebView] edit menu built before a selection was reported; no app items")
            #endif
            return nil
        }
        return SelectionEditMenu.menu(hasDocumentOffsets: selection.hasOffsets,
                                      colors: selection.hasOffsets ? selectionColors() : .init()) { [weak self] verb in
            onSelectionVerb(verb)
            self?.clearSelection()
        }
    }

    /// Collapses the page's selection, which reports a clear through the selection bridge.
    func clearSelection() {
        evaluateJavaScript("window.getSelection().removeAllRanges()", completionHandler: nil)
    }
}

// MARK: - iOS Representable

/// iOS-specific `UIViewRepresentable` shell for `WKWebView`.
struct _FRUSDocumentWebViewiOS: UIViewRepresentable {

    let model:          FRUSDocumentRenderModel
    /// The footnote to reveal (#988), or `nil`. See `FRUSDocumentWebView.footnote`.
    let footnote: FootnoteReveal?
    /// The index entry to scroll to, or `nil`. See `FRUSDocumentWebView.indexEntry`.
    let indexEntry: IndexEntryReveal?
    /// The highlight to go to, or `nil`. See `FRUSDocumentWebView.highlightReveal`.
    let highlightReveal: HighlightReveal?
    let colorScheme:    ColorScheme
    let textSize:       TextSizePreference
    /// What the text size set in iOS's Settings makes of ``textSize``, or `nil` for nothing (L201).
    let textScale:      ReaderTextScale?
    /// The column's greatest width (#1665).
    let measure:        ReaderMeasure
    /// Whether each highlight color has a line of its own under the words (L207).
    let linesUnderHighlights: Bool
    let highlights:     [DocumentHighlight]
    /// What the page paints of ``highlights``, which says whether they need painting again.
    let painted:        [HighlightSignature]
    var findPresenter:  DocumentFindPresenter?
    var onPersonTap:        ((PersonEntry?) -> Void)?
    var onGlossTap:         ((GlossEntry?) -> Void)?
    var onCrossRefTap:      ((String, String?, PageCitationHint?) -> Void)?
    var onBrokenRefTap:     ((BrokenRefInfo?) -> Void)?
    var onSelectionChanged: ((SelectionPayload) -> Void)?
    var onSelectionCleared: (() -> Void)?
    var onSelectionScrolled: (() -> Void)?
    var onHighlightTapped:  ((HighlightTap) -> Void)?
    /// Performs a verb chosen from the edit menu (#1540). See `FRUSDocumentWebView.onSelectionVerb`.
    var onSelectionVerb:    (@MainActor (SelectionVerb) -> Void)?
    /// The colors the edit menu begins with. See `FRUSDocumentWebView.selectionColors`.
    var selectionColors:    @MainActor () -> SelectionEditMenu.Colors

    // MARK: UIViewRepresentable

    func makeUIView(context: Context) -> WKWebView {
        let handler = FRUSURLSchemeHandler()
        context.coordinator.schemeHandler = handler

        let webView = _FRUSEditMenuWebView(
            frame: .zero,
            configuration: WKWebViewConfiguration.frusExplorerConfiguration(
                schemeHandler:  handler,
                messageHandler: context.coordinator
            )
        )
        webView.selectionReports = context.coordinator
        webView.navigationDelegate = context.coordinator
        webView.isOpaque                     = false
        webView.backgroundColor              = .clear
        webView.scrollView.backgroundColor   = .clear
        // #363 #5: the native find interaction — a hardware-keyboard ⌘F (or the system edit
        // menu) presents iOS/iPadOS's built-in find bar over the document. macOS has no
        // equivalent, so it uses the custom `DocumentFindBar` instead.
        webView.isFindInteractionEnabled = true
        // UI review F-7: hand the live web view to the presenter so a toolbar button or menu
        // command can raise that same find bar without a hardware keyboard. MUST come after
        // the line above — `findInteraction` is nil until the flag is set. Deferred off the
        // view-update pass so the presenter's @Observable state isn't mutated mid-render,
        // exactly as the macOS twin does at `makeNSView`.
        if let findPresenter {
            Task { @MainActor in findPresenter.webView = webView }
        }
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        let renderingVersion = ASTToRenderNodeConverter.renderingVersion(for: model)
        // R-5 P3: id + offsets + renderingVersion, so an in-place confirm (same id, new version)
        // repaints — an id-only comparison left a confirmed highlight amber until reload. L207: and the color.
        let newHighlightSignature = painted
        let highlightsChanged = newHighlightSignature != context.coordinator.lastHighlightSignature

        context.coordinator.pendingHighlights        = highlights
        context.coordinator.currentRenderingVersion  = renderingVersion
        context.coordinator.lastHighlightSignature   = newHighlightSignature
        // #988. Whether the note is still to be gone to is the coordinator's to say, by its own
        // record, so a reveal is attempted exactly once for each tap, and for the note the document
        // was opened at, however many times SwiftUI re-runs this update.
        context.coordinator.pendingFootnote          = footnote
        let footnoteChanged = context.coordinator.isFootnoteWaiting
        // The index entry a "See" reference named, by the same rule; a tap is a new value.
        let indexEntryChanged = indexEntry != nil
            && indexEntry != context.coordinator.lastRevealedIndexEntry
        context.coordinator.pendingIndexEntry        = indexEntry
        // The highlight whose row was chosen, by the same rule (L216).
        let highlightRevealChanged = highlightReveal != nil
            && highlightReveal != context.coordinator.lastHighlightReveal
        context.coordinator.pendingHighlightReveal   = highlightReveal

        let sig = WebViewSignature(
            documentId:  model.documentId,
            colorScheme: colorScheme,
            textSize:    textSize,
            measure:     measure,
            isEditorialNote: model.isDrawnAsEditorialNote,
            linesUnderHighlights: linesUnderHighlights,
            textScale:   textScale,
            volumeId:    model.volumeId
        )
        context.coordinator.onSelectionChanged = onSelectionChanged
        context.coordinator.onSelectionCleared = onSelectionCleared
        context.coordinator.onSelectionScrolled = onSelectionScrolled
        context.coordinator.onHighlightTapped  = onHighlightTapped
        (webView as? _FRUSEditMenuWebView)?.onSelectionVerb = onSelectionVerb
        (webView as? _FRUSEditMenuWebView)?.selectionColors = selectionColors

        if context.coordinator.lastSignature != sig {
            let isSameDocument = context.coordinator.lastSignature.isSameDocument(as: sig)
            context.coordinator.lastSignature = sig
            context.coordinator.schemeHandler?.register(model: model)
            context.coordinator.schemeHandler?.onPersonTap   = onPersonTap
            context.coordinator.schemeHandler?.onGlossTap    = onGlossTap
            context.coordinator.schemeHandler?.onCrossRefTap = onCrossRefTap
            context.coordinator.schemeHandler?.onBrokenRefTap = onBrokenRefTap
            let html = HTMLTemplate.build(model: model, colorScheme: colorScheme, textSize: textSize,
                                          measure: measure, linesUnderHighlights: linesUnderHighlights,
                                          textScale: textScale, boxesTables: true)
            context.coordinator.forgetSelection()
            // The document they're reading, under its corrected type (L173) or drawn another way (L201): they stay where they are.
            if isSameDocument {
                context.coordinator.drawAgain(html, for: sig, in: webView)
                return
            }
            // A new page: whatever was revealed belonged to the outgoing document, so clear the
            // record and let `didFinish` apply the pending anchor against the incoming one.
            context.coordinator.lastRevealedFootnote = nil
            context.coordinator.lastRevealedIndexEntry = nil
            webView.loadHTMLString(html, baseURL: nil)
        } else if highlightsChanged || footnoteChanged || indexEntryChanged || highlightRevealChanged {
            Task { @MainActor in
                if highlightsChanged {
                    await context.coordinator.renderHighlights(on: webView)
                }
                // No reload happened, so `didFinish` will not fire — this is the only path that
                // serves a reference to a note in the document already on screen, and the one
                // every index "See" reference takes.
                if footnoteChanged {
                    await context.coordinator.revealFootnote(on: webView)
                }
                if indexEntryChanged {
                    await context.coordinator.revealIndexEntry(on: webView)
                }
                if highlightRevealChanged {
                    await context.coordinator.revealHighlight(on: webView)
                }
            }
        }
    }

    func makeCoordinator() -> _FRUSWebViewCoordinator { _FRUSWebViewCoordinator() }
}

// MARK: - DocumentFindPresenter (UI review F-7)

/// Raises the system find bar over one iOS document web view.
///
/// **This is deliberately not the iOS half of `DocumentFindController`.** That type exists
/// because macOS `WKWebView` has no find bar at all, so it has to own a query string, a
/// found/not-found state, a focus token and a generation counter to drive a hand-built
/// ``DocumentFindBar``. iOS ships the whole find UI: `isFindInteractionEnabled` is already
/// set on the web view (`makeUIView`), and `UIFindInteraction` owns the query, the match
/// count, next/previous and the dismissal. The only thing missing was a way to *open* it
/// without a hardware keyboard — so that is the only thing this type does.
///
/// The review's F-7 claims iOS "never enables `UIFindInteraction`" and prices the fix at
/// "one property + one toolbar item". The property has been set since #363 #5 (2026-07-22,
/// three weeks before the review was written); what was actually missing is this presenter,
/// because the representable exposed no way to reach the live `WKWebView` from SwiftUI.
///
/// Ownership mirrors the macOS controller: one presenter per document surface, held as
/// `@State` by ``DocumentView``, handed the live web view by the representable, and holding
/// it **weakly** so a popped reader is not kept alive through the presenter.
///
/// Version history:
///   1.0 — CW-6: initial implementation (touch-reachable Find in Document)
@MainActor
@Observable
final class DocumentFindPresenter {

    /// The document's web view, handed over by the representable when it is created.
    /// Weak so popping the reader doesn't keep the view alive through the presenter.
    weak var webView: WKWebView?

    /// Whether find can be raised — false until the representable has handed over a web
    /// view whose find interaction exists. Drives the toolbar item's and menu item's
    /// enablement, so neither offers a verb that would do nothing.
    var canFind: Bool { webView?.findInteraction != nil }

    /// Creates an idle presenter (no web view attached yet).
    init() {}

    /// Presents the system find navigator over this document.
    ///
    /// A no-op when no web view has been handed over yet, or when the interaction is
    /// absent — the same silent-guard shape the macOS controller's `find(forward:)` uses,
    /// because a reader who taps Find during the first render should get nothing rather
    /// than a crash.
    func present() {
        webView?.findInteraction?.presentFindNavigator(showingReplace: false)
    }
}

#endif
