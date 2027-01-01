// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
import SwiftData

// MARK: - CollectionExcerptCapture

/// The value snapshot every excerpt creation path produces (Authoring Phase 5): the
/// frozen verbatim passage, its provenance, and whatever anchoring metadata the source
/// exposed. Three paths build one of these — a `DocumentHighlight` (full anchors + colour),
/// the document view's live text selection (offsets + renderingVersion when the selection
/// is in-document, text-only otherwise), and the entry inspector's highlight rows — and
/// all three funnel into `CollectionExcerpts.makeEntry`, so field copying exists once.
///
/// ## The capture contract (all creation paths, both platforms)
/// When flat-text offsets exist, `text` is re-extracted from the render model with
/// `flatTextExcerpt(from:start:end:)` — block-aware, so paragraph breaks survive as
/// `"\n\n"` (the renderers' paragraph separator) and `data-skip` content the offsets
/// exclude (footnote-marker digits, figure captions) never enters the passage. The
/// offsets are pure flat-space anchors: they delimit the flat-text *span*, not the
/// stored string (which contains separators the flat text does not); a future A9
/// precision-rendering flip must resolve them through `renderingVersion`, never by
/// slicing the stored text. Offset-less captures (footnote selections) freeze the raw
/// selection text with `nil` anchors.
///
/// Version history:
///   1.0 — Authoring Phase 5 (excerpts): initial implementation
///   1.1 — Authoring Phase 5 review fixes: block-aware capture contract documented
///   1.2 — `start`/`end` documented as UTF-16, matching `DocumentHighlight.startOffset` and
///          `CollectionEntry.excerptStart` (the space they come from and the field they go
///          into). Comment only — the values were always UTF-16.
///   1.3 — L192 (the owner's answers 771 and 962): `isSamePassage(as:)`, which says whether a collection has a passage
///          already
struct CollectionExcerptCapture: Sendable, Hashable {
    /// The frozen verbatim passage — the excerpt's rendering source of truth (A9).
    let text: String
    /// The source volume identifier (provenance).
    let volumeId: String
    /// The source FRUS document identifier (provenance).
    let documentId: String
    /// UTF-16 start offset in the source document's flat text, when the source exposed
    /// offsets (`DocumentHighlight.startOffset` coordinate space); else `nil`.
    ///
    /// **UTF-16, not the Unicode scalar this comment used to name.** The offsets originate in
    /// `frus-selection.js`, which builds `window.FRUSOffsets.charToNode` by iterating each DOM
    /// text node's `nodeValue.length` — a JS string length is UTF-16 code units — and they are
    /// consumed by `flatTextExcerpt(blocks:start:end:)`, which measures blocks with
    /// `utf16.count` and slices with `NSRange`. `DocumentHighlight` (the coordinate space named
    /// above) and `CollectionEntry.excerptStart` (the field this is copied into) both already
    /// say UTF-16; this struct sat between them saying something else. The three units agree on
    /// every BMP character, which is why the mismatch was invisible.
    let start: Int?
    /// UTF-16 end offset (exclusive), when available; else `nil`.
    let end: Int?
    /// The source document's `renderingVersion` at capture, when available; else `nil`.
    let renderingVersion: String?
    /// The source highlight's colour raw value, when captured from a highlight; else `nil`.
    let colorTag: String?

    /// Whether the two are one passage: the same words of the same document.
    ///
    /// Words that stand in a document twice are two passages. Their places tell them apart, but only where both were
    /// taken from the same text: a document that has changed since counts its places afresh, and then the words decide.
    /// The color says nothing about it, since a reader can change a highlight's color after it went in.
    func isSamePassage(as other: CollectionExcerptCapture) -> Bool {
        guard volumeId == other.volumeId, documentId == other.documentId, text == other.text else { return false }
        guard let start, let otherStart = other.start, let renderingVersion,
              renderingVersion == other.renderingVersion else { return true }
        return start == otherStart
    }
}

// MARK: - CollectionExcerpts

/// The single excerpt-entry factory (Authoring Phase 5): turns captures into `.excerpt`
/// `CollectionEntry` records. Pure field copying lives here so every creation path —
/// bulk "Add Highlighted Passages", the document view's selection action, and the
/// inspector's per-highlight insert — freezes exactly the same fields.
///
/// Serialization note: entries reference their source only by content + provenance +
/// anchors. The source highlight's device-local UUID is deliberately never stored.
///
/// Version history:
///   1.0 — Authoring Phase 5 (excerpts): initial implementation
///   1.1 — #1416: both appends take their position from `CollectionEntryOrdering.nextSortOrder`;
///          `append` took the outline's count, which an excerpt added elsewhere could already hold
///   1.2 — #1619: `append` writes nothing to a smart collection, and says whether it wrote
///   1.3 — L192 (the owner's answers 771 and 962): `captures(in:)`, the passages a collection has already
enum CollectionExcerpts {

    /// Builds a capture from a stored highlight, copying the verbatim passage, offsets,
    /// rendering version, and colour.
    ///
    /// - Parameter highlight: The source `DocumentHighlight`.
    /// - Returns: The capture, or `nil` when the highlight has no `selectedText`
    ///   (pre-Session-131 highlights) — there is no passage to freeze, so no excerpt
    ///   can be made from it.
    @MainActor
    static func capture(from highlight: DocumentHighlight) -> CollectionExcerptCapture? {
        guard !highlight.selectedText.isEmpty else { return nil }
        return CollectionExcerptCapture(
            text: highlight.selectedText,
            volumeId: highlight.volumeId,
            documentId: highlight.documentId,
            start: highlight.startOffset,
            end: highlight.endOffset,
            renderingVersion: highlight.renderingVersion.isEmpty
                ? nil : highlight.renderingVersion,
            colorTag: highlight.colorTag)
    }

    /// The passages `entries` have already, as captures, for *Add Highlighted Passages…* to compare the reader's
    /// highlights with. An entry of any other kind gives none.
    ///
    /// - Parameter entries: A collection's entries.
    /// - Returns: A capture of each excerpt among them, in their order.
    @MainActor
    static func captures(in entries: [CollectionEntry]) -> [CollectionExcerptCapture] {
        entries.filter { $0.entryKind == .excerpt }.map { entry in
            CollectionExcerptCapture(
                text: entry.text ?? "", volumeId: entry.volumeId, documentId: entry.documentId,
                start: entry.excerptStart, end: entry.excerptEnd,
                renderingVersion: entry.excerptRenderingVersion, colorTag: entry.excerptColorTag)
        }
    }

    /// Creates an `.excerpt` entry from a capture: `text` = the frozen passage,
    /// `documentId`/`volumeId` = provenance, and the anchor fields copied verbatim.
    /// The caller inserts the entry into a context and links `entry.collection`.
    ///
    /// - Parameters:
    ///   - capture: The excerpt capture to freeze into an entry.
    ///   - collectionId: The owning collection's id.
    ///   - sortOrder: The entry's position within the collection.
    /// - Returns: The new (not yet inserted) entry.
    @MainActor
    static func makeEntry(
        from capture: CollectionExcerptCapture,
        collectionId: UUID,
        sortOrder: Int
    ) -> CollectionEntry {
        let entry = CollectionEntry(
            collectionId: collectionId,
            documentId: capture.documentId,
            volumeId: capture.volumeId,
            sortOrder: sortOrder)
        entry.entryKind = .excerpt
        entry.text = capture.text
        entry.excerptStart = capture.start
        entry.excerptEnd = capture.end
        entry.excerptRenderingVersion = capture.renderingVersion
        entry.excerptColorTag = capture.colorTag
        return entry
    }

    /// Appends excerpt entries for `captures` to `sortedEntries` in the given order, ahead of the
    /// collection's back matter (#1995), inserting each into `modelContext` — the excerpt sibling of
    /// `CollectionDocumentDiscovery.appendEntries`, sharing its placement and its first position,
    /// `CollectionEntryOrdering.nextSortOrder` (#1416; it was the outline's count, which an excerpt
    /// added elsewhere while the editor was open had already taken).
    ///
    /// A smart collection takes none (`SmartCollectionRule`, #1619): its exports are built from its
    /// saved search and leave hand-added passages out. Both editors disable Add Highlighted
    /// Passages and the inspector's Insert as Excerpt for one.
    ///
    /// - Parameters:
    ///   - captures: The excerpt captures, in insertion order.
    ///   - collection: The owning collection.
    ///   - sortedEntries: The editor's pane-level entry array, appended in place.
    ///   - modelContext: The SwiftData context the new entries are inserted into.
    /// - Returns: Whether the collection took the passages: `false` for a smart collection.
    @MainActor
    @discardableResult
    static func append(
        _ captures: [CollectionExcerptCapture],
        to collection: Collection,
        sortedEntries: inout [CollectionEntry],
        modelContext: ModelContext
    ) -> Bool {
        guard SmartCollectionRule.takesHandAddedEntries(savedSearchId: collection.savedSearchId) else {
            return false
        }
        var next = CollectionEntryOrdering.nextSortOrder(in: collection, outline: sortedEntries,
                                                         count: captures.count)
        for capture in captures {
            let entry = makeEntry(from: capture, collectionId: collection.id, sortOrder: next)
            entry.collection = collection
            modelContext.insert(entry)
            CollectionEntryOrdering.insertAppended(entry, into: &sortedEntries)
            next += 1
        }
        return true
    }

    /// Appends a single excerpt entry to a collection **without** a pane-level entries
    /// array — the path used by the document-view picker and the entry inspector, which
    /// mutate the collection directly. Its position is `CollectionEntryOrdering.nextSortOrder`,
    /// after everything but the collection's back matter (#1995), so no entry ahead of it is
    /// renumbered.
    ///
    /// - Parameters:
    ///   - capture: The excerpt capture to append.
    ///   - collection: The target collection.
    ///   - modelContext: The SwiftData context the new entry is inserted into.
    /// - Returns: The inserted entry (so callers can surface or select it).
    @MainActor
    @discardableResult
    static func appendToCollection(
        _ capture: CollectionExcerptCapture,
        collection: Collection,
        modelContext: ModelContext
    ) -> CollectionEntry {
        let nextOrder = CollectionEntryOrdering.nextSortOrder(in: collection)
        let entry = makeEntry(from: capture, collectionId: collection.id, sortOrder: nextOrder)
        entry.collection = collection
        modelContext.insert(entry)
        collection.documentEntries?.append(entry)
        return entry
    }
}

// MARK: - CollectionPassage

/// A passage that *Add Highlighted Passages…* offers: a highlight's words as they would go in, the name of its document,
/// and whether the collection has the passage already.
///
/// Version history:
///   1.0 — L192 (the owner's answers 771 and 962): initial implementation, from the sheet's own row
struct CollectionPassage: Identifiable, Equatable {
    /// The highlight's id, which a row is known and chosen by. It never goes onto the entry made from it.
    let id: UUID
    /// What goes in.
    let capture: CollectionExcerptCapture
    /// The document's heading where it's indexed, or its id.
    let documentLabel: String
    /// Whether the collection has the passage already (``CollectionExcerptCapture/isSamePassage(as:)``).
    let isInCollection: Bool

    /// The highlight's color, as `DocumentHighlight.color` reads it: gray for one that this version of the app doesn't know.
    var color: HighlightColor? { capture.colorTag.map(HighlightColor.init(stored:)) }
}

// MARK: - CollectionPassageList

/// The passages that *Add Highlighted Passages…* lists, and what *Choose All* and each color choose of them.
///
/// The owner's rules (answers 771 and 962):
/// - A color chooses its passages, and hides nothing. So what's chosen is always in the list.
/// - *Choose All* and the colors leave out a passage that the collection has already. The reader can still choose one
///   themselves, and then it goes in again, as a document does from *Add Documents*.
/// - Only a color with something to choose is offered. Where one color would choose everything, *Choose All* stands alone.
///
/// Version history:
///   1.0 — L192 (the owner's answers 771 and 962): initial implementation, with the reading that the sheet made at each draw
struct CollectionPassageList {

    /// A color the list offers, and the passages it chooses and lets go.
    struct ColorChoice: Identifiable, Equatable {
        /// The color.
        let color: HighlightColor
        /// What it chooses: its passages that the collection doesn't have. Their number stands beside its name.
        let takes: Set<UUID>
        /// Every passage of the color, one that the reader chose themselves included. It lets go of them all.
        let all: Set<UUID>

        var id: HighlightColor { color }

        /// Whether any passage of the color is chosen.
        func hasSome(of chosen: Set<UUID>) -> Bool { !all.isDisjoint(with: chosen) }

        /// Whether every passage that the color chooses is chosen.
        func hasAll(of chosen: Set<UUID>) -> Bool { takes.isSubset(of: chosen) }

        /// What's chosen once the color is turned on, or off.
        func turned(_ on: Bool, in chosen: Set<UUID>) -> Set<UUID> {
            on ? chosen.union(takes) : chosen.subtracting(all)
        }
    }

    /// The passages, in the order of the collection's documents, and in each document the oldest highlight first.
    let passages: [CollectionPassage]
    /// The colors offered, in the order that the reader's own color buttons have.
    let colors: [ColorChoice]
    /// What *Choose All* chooses.
    let takenByAll: Set<UUID>

    /// Whether there is more than one passage to choose at once.
    var offersChoices: Bool { takenByAll.count > 1 }

    /// The list of `passages`, in the order they're in.
    init(passages: [CollectionPassage]) {
        let new = passages.filter { !$0.isInCollection }
        let all = Set(new.map(\.id))
        let colors = HighlightColor.allCases.compactMap { color -> ColorChoice? in
            let takes = Set(new.filter { $0.color == color }.map(\.id))
            guard !takes.isEmpty else { return nil }
            return ColorChoice(color: color, takes: takes, all: Set(passages.filter { $0.color == color }.map(\.id)))
        }
        self.passages = passages
        self.colors = colors.first?.takes == all ? [] : colors
        takenByAll = all
    }

    /// The list for a collection: the highlights in its documents.
    ///
    /// A highlight with no words of its own is left out, since there is nothing of it to put in
    /// (``CollectionExcerpts/capture(from:)``).
    ///
    /// - Parameters:
    ///   - highlights: The reader's highlights, the oldest first.
    ///   - documentKeys: The collection's documents in its order, each as `volumeId/documentId`.
    ///   - documentLabels: The documents' headings, by the same keys.
    ///   - held: The passages the collection has already (``CollectionExcerpts/captures(in:)``).
    @MainActor
    init(highlights: [DocumentHighlight], documentKeys: [String], documentLabels: [String: String],
         held: [CollectionExcerptCapture]) {
        let order = Dictionary(documentKeys.enumerated().map { ($1, $0) }, uniquingKeysWith: { first, _ in first })
        let held = Dictionary(grouping: held, by: \.text)
        let offered = highlights.compactMap { highlight -> (order: Int, passage: CollectionPassage)? in
            let key = CollectionDocumentDiscovery.documentKey(volumeId: highlight.volumeId, documentId: highlight.documentId)
            guard let place = order[key], let capture = CollectionExcerpts.capture(from: highlight) else { return nil }
            return (place, CollectionPassage(
                id: highlight.id, capture: capture, documentLabel: documentLabels[key] ?? highlight.documentId,
                isInCollection: held[capture.text]?.contains { capture.isSamePassage(as: $0) } ?? false))
        }
        self.init(passages: offered.sorted { $0.order < $1.order }.map(\.passage))
    }

    /// The passages that are chosen, in the list's order. A highlight deleted since it was chosen is not among them.
    func chosen(_ ids: Set<UUID>) -> [CollectionPassage] {
        passages.filter { ids.contains($0.id) }
    }
}

// MARK: - CollectionPassageCopy

/// What *Add Highlighted Passages…* says with a count in it.
///
/// Version history:
///   1.0 — L192 (the owner's answer 962): initial implementation, with the sheet's button, which put its own words together
///   1.1 — 2026-12-31 (row L207; the owner's answer 1064): a color by the reader's name for it
enum CollectionPassageCopy {

    /// The button that puts the chosen passages in.
    static func insert(_ count: Int) -> String {
        guard count > 0 else {
            return String(localized: "collection.addHighlights.insert.none", defaultValue: "Insert Excerpts")
        }
        return CountCopy.phrase(
            count,
            one: String(localized: "collection.addHighlights.insert.one", defaultValue: "Insert %@ Excerpt"),
            many: String(localized: "collection.addHighlights.insert.many", defaultValue: "Insert %@ Excerpts"))
    }

    /// What VoiceOver says for a color: what the reader calls it, with the color, and how many passages it chooses.
    static func color(_ color: HighlightColor, _ count: Int, names: HighlightColorNames) -> String {
        CountCopy.phrase(
            count,
            one: String(localized: "collection.addHighlights.color.one %1$@ %2$@", defaultValue: "%2$@, %1$@ passage"),
            many: String(localized: "collection.addHighlights.color.many %1$@ %2$@", defaultValue: "%2$@, %1$@ passages"),
            then: [names.spoken(color)])
    }

    /// What VoiceOver says once a color, *Choose All* or *Choose None* has changed what's chosen.
    static func chosen(_ count: Int) -> String {
        guard count > 0 else {
            return String(localized: "collection.addHighlights.chosen.none", defaultValue: "No passages chosen")
        }
        return CountCopy.phrase(
            count,
            one: String(localized: "collection.addHighlights.chosen.one", defaultValue: "%@ passage chosen"),
            many: String(localized: "collection.addHighlights.chosen.many", defaultValue: "%@ passages chosen"))
    }
}

// MARK: - CollectionAddHighlightsSheet

/// **Add Highlighted Passages** (Authoring Phase 5, creation path a): the passages the reader has highlighted in the
/// collection's own documents. The ones they choose go in as `.excerpt` entries, ahead of the collection's back matter,
/// in the list's order.
///
/// **Choosing many at once** (L192). The colors stand above the passages, with *Choose All*; ``CollectionPassageList``
/// has the rules. On iPhone and iPad they are the list's first rows, and on the Mac a line above it.
///
/// **Why the editors' add menu (not the Add Documents sheet).** The add menu is the
/// established home for inserting non-document entries (headings, note blocks) — an
/// excerpt is exactly that: a structural entry, not a document membership. The Add
/// Documents sheet's contract is document *discovery* (its selection is
/// `CollectionDocumentPick`s that become `.document` entries), so grafting an excerpt
/// tab onto it would conflate two different insert semantics. Scoping the list to the
/// collection's own documents keeps the sheet simple and the offering relevant; a
/// passage from an outside document is added from that document's view (creation path b).
///
/// Version history:
///   1.0 — Authoring Phase 5 (excerpts): initial implementation
///   1.1 — L192 (the owner's answers 771 and 962): *Choose All* and a choice by color; a passage that the collection has
///          already says so, and neither takes it again; on iPhone and iPad a circle in place of each switch, a row that
///          answers wherever it's tapped, and the Insert button at the bottom, as *Add Documents* has them; and the
///          highlights are read once, where each tick read them all again
///   1.2 — 2026-12-31 (row L207; the owner's answers 963 and 1061): the colors by the reader's names for them. On an iPhone or an
///          iPad at an accessibility text size they fold under one row, *By Highlight*: at the largest, three of them and
///          *Choose All* filled an iPhone SE's first screen (L192's looks)
struct CollectionAddHighlightsSheet: View {

    /// The collection's documents in its order, each as `volumeId/documentId`: the ones whose highlights are offered.
    let documentKeys: [String]
    /// The documents' headings by the same keys. A document with none goes by its id.
    let documentLabels: [String: String]
    /// The passages the collection has already.
    let held: [CollectionExcerptCapture]
    /// Takes the chosen passages, in the list's order.
    let onInsert: ([CollectionExcerptCapture]) -> Void

    @Environment(\.dismiss) private var dismiss

    /// Every highlight the reader has made, the oldest first.
    @Query(sort: \DocumentHighlight.createdAt) private var allHighlights: [DocumentHighlight]
    /// The preferences record that holds what the reader calls the highlight colors.
    @Query(sort: \SyncedPreferences.createdAt) private var preferences: [SyncedPreferences]
    /// What the reader calls the highlight colors.
    private var names: HighlightColorNames { HighlightColorNames(in: preferences) }

    /// The ids of the passages chosen.
    @State private var chosen: Set<UUID> = []
    /// The list, read again when a highlight changes and not at each tick (L192).
    @State private var keptList = KeptReading<CollectionPassageList>()

    /// What the list depends on besides the highlights.
    private struct Source: Hashable {
        let documentKeys: [String]
        let documentLabels: [String: String]
        let held: [CollectionExcerptCapture]
    }

    var body: some View {
        let list = keptList.value(
            of: allHighlights, for: Source(documentKeys: documentKeys, documentLabels: documentLabels, held: held)
        ) {
            CollectionPassageList(highlights: allHighlights, documentKeys: documentKeys, documentLabels: documentLabels,
                                  held: held)
        }
        #if os(macOS)
        macBody(list)
        #else
        iOSBody(list)
        #endif
    }

    // MARK: - Shared pieces

    /// The sheet's title.
    private static var title: String {
        String(localized: "collection.addHighlights.title", defaultValue: "Add Highlighted Passages")
    }

    /// What the sheet shows where the reader has highlighted nothing in the collection's documents.
    private var nothingToOffer: some View {
        ContentUnavailableView(
            String(localized: "collection.addHighlights.empty.title",
                   defaultValue: "No Highlighted Passages"),
            systemImage: "highlighter",
            description: Text(String(localized: "collection.addHighlights.empty.detail",
                                     defaultValue: "Highlight passages in this collection’s documents to insert them here as excerpts."))
        )
    }

    /// One passage, chosen or not.
    private func passageToggle(_ passage: CollectionPassage) -> some View {
        Toggle(isOn: Binding(
            get: { chosen.contains(passage.id) },
            set: { on in if on { chosen.insert(passage.id) } else { chosen.remove(passage.id) } }
        )) {
            CollectionPassageLabel(passage: passage, names: names)
        }
        .accessibilityIdentifier("collection.addHighlights.passage")
    }

    /// A color, which is on where all it chooses is chosen, and between the two where only some is.
    private func colorToggle(_ choice: CollectionPassageList.ColorChoice, in list: CollectionPassageList) -> some View {
        // A toggle stands between on and off where its sources differ. A tap on it writes the same answer to each, so
        // the second changes nothing.
        let source = { (on: Bool) in
            Binding(get: { on }, set: { choose(choice.turned($0, in: chosen), in: list) })
        }
        return Toggle(sources: [source(choice.hasSome(of: chosen)), source(choice.hasAll(of: chosen))], isOn: \.self) {
            colorLabel(choice)
        }
        .accessibilityLabel(CollectionPassageCopy.color(choice.color, choice.takes.count, names: names))
        .accessibilityIdentifier("collection.addHighlights.color.\(choice.color.rawValue)")
    }

    /// A color's dot, its name, and how many passages it chooses.
    @ViewBuilder
    private func colorLabel(_ choice: CollectionPassageList.ColorChoice) -> some View {
        #if os(macOS)
        HStack(alignment: .firstTextBaseline, spacing: 5) {
            CollectionPassageDot(color: choice.color)
            Text(names.shown(choice.color))
                .lineLimit(1)
            Text(choice.takes.count.formatted())
                .layoutPriority(1)
        }
        #else
        let dot = CollectionPassageDot(color: choice.color)
        let name = Text(names.shown(choice.color))
            .foregroundStyle(Color.primary)
            .lineLimit(3)
            .multilineTextAlignment(.leading)
        let count = Text(choice.takes.count.formatted())
            .foregroundStyle(Color.secondary)
        let onALine = HStack(alignment: .firstTextBaseline, spacing: 8) {
            dot
            name
            Spacer(minLength: 8)
            count
        }
        if dynamicTypeSize.isAccessibilitySize {
            // The count goes under a name that leaves it no room. Beside it, at the largest size on an iPhone SE, "Policy" and
            // "Letters" were each broken in two.
            ViewThatFits(in: .horizontal) {
                onALine
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    dot
                    VStack(alignment: .leading, spacing: 2) {
                        name
                        count
                    }
                }
            }
        } else {
            onALine
        }
        #endif
    }

    /// *Choose All*, and *Choose None* once all are chosen.
    private func chooseAllButton(_ list: CollectionPassageList) -> some View {
        let hasAll = list.takenByAll.isSubset(of: chosen)
        return Button(hasAll
                      ? String(localized: "collection.setting.own.chooseNone", defaultValue: "Choose None")
                      : String(localized: "collection.setting.own.chooseAll", defaultValue: "Choose All")) {
            choose(hasAll ? [] : chosen.union(list.takenByAll), in: list)
        }
        .accessibilityIdentifier("collection.addHighlights.chooseAll")
    }

    /// Chooses `ids` in place of what was chosen, and has VoiceOver say how many passages that is, since the rows it changed
    /// say nothing themselves.
    private func choose(_ ids: Set<UUID>, in list: CollectionPassageList) {
        guard ids != chosen else { return }
        chosen = ids
        AccessibilityNotification.Announcement(
            TransientToast.announcement(CollectionPassageCopy.chosen(list.chosen(ids).count))).post()
    }

    /// The button that puts the chosen passages in, and closes the sheet.
    private func insertButton(_ list: CollectionPassageList) -> some View {
        let going = list.chosen(chosen).map(\.capture)
        return Button(CollectionPassageCopy.insert(going.count)) {
            onInsert(going)
            dismiss()
        }
        .buttonStyle(.borderedProminent)
        .disabled(going.isEmpty)
        .accessibilityIdentifier("collection.addHighlights.insert")
    }

    // MARK: - macOS body

    #if os(macOS)
    /// The least width of the sheet.
    private static let leastWidth: CGFloat = 520
    /// The most of the line that one color takes: what *Choose All* leaves of it where the sheet is at its narrowest.
    private static let widestColor: CGFloat = 380

    /// macOS layout: plain VStack + button bar (a `NavigationStack { List }` inside a
    /// macOS sheet renders as a collapsed split-column — the house sheet pattern).
    private func macBody(_ list: CollectionPassageList) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text(Self.title)
                    .font(.headline)
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 12)

            Divider()

            if list.offersChoices {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    // Where they don't all fit beside the button, the rest go on another line. They have the whole of what the
                    // button leaves: a spacer between the two would take half of it. A name longer than that is cut short.
                    BreadcrumbFlowLayout(horizontalSpacing: 16, verticalSpacing: 6) {
                        ForEach(list.colors) { colorToggle($0, in: list).frame(maxWidth: Self.widestColor, alignment: .leading) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    chooseAllButton(list)
                }
                // Over the list's own checkboxes, which stand 16 points in.
                .padding(.leading, 16)
                .padding(.trailing, 20)
                .padding(.vertical, 8)

                Divider()
            }

            if list.passages.isEmpty {
                nothingToOffer
            } else {
                List(list.passages) { passageToggle($0) }.measuresLastRows()
            }

            Divider()

            HStack {
                Button(String(localized: "common.cancel", defaultValue: "Cancel")) {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
                Spacer()
                insertButton(list)
                    .keyboardShortcut(.defaultAction)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
        }
        .toggleStyle(.checkbox)
        .frame(minWidth: Self.leastWidth, minHeight: 360)
    }
    #endif

    // MARK: - iOS body

    #if os(iOS)
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// iPhone and iPad: the colors and *Choose All* as the list's first rows, the passages under them, and the Insert
    /// button at the bottom, which leaves the title its room.
    private func iOSBody(_ list: CollectionPassageList) -> some View {
        NavigationStack {
            Group {
                if list.passages.isEmpty {
                    nothingToOffer
                } else {
                    List {
                        if list.offersChoices {
                            Section {
                                CollectionPassageColors(isFolded: dynamicTypeSize.isAccessibilitySize && !list.colors.isEmpty) {
                                    ForEach(list.colors) { colorToggle($0, in: list) }
                                }
                                chooseAllButton(list)
                            }
                        }
                        Section {
                            ForEach(list.passages) { passageToggle($0) }
                        }
                    }
                    .toggleStyle(CollectionPassageToggleStyle())
                    .safeAreaInset(edge: .bottom) {
                        insertButton(list)
                            .frame(maxWidth: .infinity)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(.bar)
                    }
                }
            }
            .navigationTitle(Self.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "common.cancel", defaultValue: "Cancel")) {
                        dismiss()
                    }
                }
            }
        }
    }
    #endif
}

// MARK: - The sheet's rows

/// One passage's row, but for its circle or its checkbox: the color, the words, the document, and *In collection* where
/// the collection has it already.
private struct CollectionPassageLabel: View {
    /// The passage.
    let passage: CollectionPassage
    /// What the reader calls the highlight colors.
    let names: HighlightColorNames

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// The most lines the passage takes, and the document's name. At an accessibility size a line holds two or three words, and
    /// three lines too few to tell one passage from another, so it has more there: about the words that three hold elsewhere.
    private var mostLines: (words: Int, document: Int) { dynamicTypeSize.isAccessibilitySize ? (8, 3) : (3, 1) }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            if let color = passage.color {
                CollectionPassageDot(color: color)
                    .accessibilityLabel(names.spoken(color))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(passage.capture.text)
                    .font(.callout)
                    .foregroundStyle(Color.primary)
                    .lineLimit(mostLines.words)
                Text(passage.documentLabel)
                    .font(.caption)
                    .foregroundStyle(Color.secondary)
                    .lineLimit(mostLines.document)
                if passage.isInCollection {
                    // Not a `Label`, whose icon has a column of its own in a Mac's list, well away from the words.
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.rectangle.stack")
                            .accessibilityHidden(true)
                        Text(String(localized: "collection.addDocs.inCollection", defaultValue: "In collection"))
                    }
                    .font(.caption2)
                    .foregroundStyle(Color.secondary)
                }
            }
            .multilineTextAlignment(.leading)
        }
    }
}

/// A highlight's color, as a dot beside the first line of its words.
private struct CollectionPassageDot: View {
    /// The color.
    let color: HighlightColor
    /// The dot's width, which grows with the words.
    @ScaledMetric(relativeTo: .callout) private var width: CGFloat = 10

    /// How far the dot's middle stands above the line the words stand on, as a part of its width: half the height of a
    /// capital letter, which is 11.3 points in this text on iPhone and iPad, and 8.5 on the Mac.
    private static var middle: CGFloat {
        #if os(macOS)
        return 0.43
        #else
        return 0.57
        #endif
    }

    var body: some View {
        let middle = width * Self.middle
        Circle()
            .fill(color.swiftUIColor)
            .frame(width: width, height: width)
            .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + middle }
    }
}

#if os(iOS)
/// The colors' rows, or, where they're folded, one row that opens them: *By Highlight*, as Research calls its own list of them.
///
/// At the largest text size three colors, *Choose All* and the button at the foot filled an iPhone SE's first screen (L192's
/// looks), so seven would put every passage below it.
private struct CollectionPassageColors<Rows: View>: View {
    /// Whether the rows are folded under one.
    let isFolded: Bool
    /// A row for each color.
    @ViewBuilder let rows: Rows

    var body: some View {
        if isFolded {
            DisclosureGroup { rows } label: {
                Text(String(localized: "research.sidebar.highlights", defaultValue: "By Highlight"))
                    .accessibilityIdentifier("collection.addHighlights.colors")
            }
        } else {
            rows
        }
    }
}

/// A toggle as a row of the sheet's list on iPhone and iPad: a circle that fills, with a minus where only some is chosen.
/// A tap anywhere in the row changes it.
private struct CollectionPassageToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        // A button with no style of its own answers for its whole row in a list (L173).
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Image(systemName: configuration.isMixed ? "minus.circle.fill"
                      : configuration.isOn ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(configuration.isMixed || configuration.isOn ? Color.accentColor : Color.secondary)
                configuration.label
            }
        }
        // VoiceOver still has a switch, which is on, off or mixed.
        .accessibilityRepresentation { Toggle(configuration).toggleStyle(.switch) }
    }
}
#endif
