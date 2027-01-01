// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftData
import SwiftUI

// MARK: - RailHighlightCopy

/// The words of the Research rail's *Highlights* that are its own (row L216; the owner's answer 1110). *Review…*, *Add Note*,
/// *Remove Highlight* and *Highlighted passage* are the app's already, under the keys they have elsewhere.
///
/// Version history:
///   1.0 — 2026-12-31 (row L216): initial implementation
enum RailHighlightCopy {

    /// The section's title.
    static var title: String { String(localized: "panel.highlights.title", defaultValue: "Highlights") }

    /// What stands in the section while the document has none.
    static var none: String {
        String(localized: "panel.highlights.empty",
               defaultValue: "No highlights yet. To make one, select a passage and choose a color.")
    }

    /// Under a passage's words, where the reader has a note on it.
    static var note: String { String(localized: "panel.highlights.note", defaultValue: "Note") }

    /// Under a passage's words, where an update has changed the document since it was highlighted.
    static var needsReview: String { String(localized: "panel.highlights.needsReview", defaultValue: "Needs review") }

    /// Opens the note on a highlight, in its row's menu.
    static var openNote: String { String(localized: "panel.highlights.openNote", defaultValue: "Open Note") }

    /// The rows that don't show yet: "+30 more".
    static func more(_ count: Int) -> String {
        String(format: String(localized: "panel.highlights.more %@", defaultValue: "+%@ more"), count.formatted())
    }

    // MARK: To VoiceOver

    /// What a row does, which VoiceOver says after its name.
    static var goesToThePassage: String {
        String(localized: "panel.highlights.row.hint", defaultValue: "Goes to the passage")
    }

    /// A row's name: "Policy, blue. degree of cohesion, firmness and vigor which Western World can muster".
    ///
    /// - Parameters:
    ///   - color: The color as VoiceOver says it (`HighlightColorNames.spoken(_:)`).
    ///   - words: The passage's first words.
    static func spoken(_ color: String, _ words: String) -> String {
        String(format: String(localized: "panel.highlights.row.a11y %1$@ %2$@", defaultValue: "%1$@. %2$@"), color, words)
    }

    /// What VoiceOver says of a row besides its name: whether there's a note on the passage, and whether it needs review.
    static func spokenState(hasNote: Bool, needsReview: Bool) -> String {
        [hasNote ? String(localized: "panel.highlights.hasNote.a11y", defaultValue: "Has a note") : nil,
         needsReview ? Self.needsReview : nil].compactMap(\.self).joined(separator: ". ")
    }

    // MARK: The passage

    /// The most of a passage that a row takes: more than two lines of the widest rail, an iPhone's held sideways, and as much as
    /// VoiceOver reads in a quarter of a minute.
    static let longestPassage = 240

    /// A passage's first words, on one line. Between the paragraphs of a longer passage is an empty line, which would be the
    /// second of the two that a row shows. One with no words stored, made before the app kept them, says what it is.
    ///
    /// - Parameter passage: The highlight's `selectedText`.
    static func firstWords(of passage: String) -> String {
        guard !passage.isEmpty else { return String(localized: "research.highlight.noText", defaultValue: "Highlighted passage") }
        // Twice what shows, so that a passage of many pages isn't read to its end for each row.
        let start = passage.prefix(longestPassage * 2)
        let line = start.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        guard line.count > longestPassage || start.endIndex < passage.endIndex else { return line }
        let held = line.prefix(longestPassage)
        return (held.lastIndex(of: " ").map { held[..<$0] } ?? held) + "…"
    }
}

// MARK: - RailHighlights

/// The Research rail's list of the document's highlights, under the header that ``ResearchRailView`` draws (row L216; the
/// owner's answers 1100 and 1107 to 1110).
///
/// A highlight is a color on the page and nothing else, so the only way to find one again was to scroll until it showed, and
/// VoiceOver never came upon one. Here each has a row, in the order of the page: a bar in its color, the passage's first words,
/// and the color's name. **A row goes to its passage.** Its … has the seven colors, the note on the passage, and *Remove
/// Highlight*, and so has the row itself, touched and held or right-clicked. To VoiceOver they are the row's actions.
///
/// It shows the first ten, which fill about a screen on every device, and then how many more there are.
///
/// ## A highlight that needs review
/// An update changed the document since it was made (`HighlightReview`). Its row says so, and its menu begins with *Review…*.
/// Such a passage doesn't answer a tap on the page, so before this only the review could move it or take it off.
///
/// ## Where VoiceOver stands
/// A row that's removed takes VoiceOver's place with it, so it moves to the row after, or to the one before where that was the
/// last. After "+30 more" it's on the first of the rows that came.
///
/// Version history:
///   1.0 — 2026-12-31 (row L216): initial implementation
struct RailHighlights: View {

    /// What a row asks of the rail and of the document it stands beside.
    struct Actions {
        /// Goes to the passage on the page.
        let go: (DocumentHighlight) -> Void
        /// Opens the review of what an update changed.
        let review: () -> Void
        /// Moves the passage to a color. Its own changes nothing.
        let recolor: (DocumentHighlight, DocumentHighlight.Color) -> Void
        /// Opens the note on the passage.
        let openNote: (ResearchNote) -> Void
        /// Starts a note on the passage.
        let addNote: (DocumentHighlight) -> Void
        /// Takes the highlight off.
        let remove: (DocumentHighlight) -> Void
    }

    /// The document's highlights, in the order of the page, one copy of each.
    let highlights: [DocumentHighlight]
    /// The document's notes, among which are those on its highlights.
    let notes: [ResearchNote]
    /// What the reader calls the colors.
    let names: HighlightColorNames
    /// The document's `renderingVersion` as it reads now, or `nil` before it's read, when nothing is known to need review.
    let version: String?
    /// What the rows can do.
    let actions: Actions
    /// The rail's control that keyboard focus is on (L87).
    let focusedStop: FocusState<RailFocusStop?>.Binding

    /// How many rows show at first.
    static let firstRows = 10
    /// The rail's margin, as the sections around this one have it (`ResearchRailView.hInset`).
    static let margin: CGFloat = 14

    /// Whether the rows past the first ten show. For this document while it's open, as the subjects' chips have it.
    @State private var showsEveryRow = false
    /// The row that VoiceOver is on, or is sent to.
    @AccessibilityFocusState private var spokenRow: UUID?

    var body: some View {
        if highlights.isEmpty {
            Text(RailHighlightCopy.none)
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Self.margin)
                .padding(.vertical, 8)
                .accessibilityIdentifier("researchRail.highlights.none")
        } else {
            let shown = showsEveryRow ? highlights : Array(highlights.prefix(Self.firstRows))
            VStack(alignment: .leading, spacing: 0) {
                ForEach(shown) { highlight in
                    if highlight.id != shown.first?.id { Divider() }
                    row(highlight)
                }
                if shown.count < highlights.count {
                    Divider()
                    moreButton
                }
            }
        }
    }

    // MARK: A row

    /// One highlight's row, with its … laid over it: a button can't hold another.
    private func row(_ highlight: DocumentHighlight) -> some View {
        let note = highlight.noteId.flatMap { id in notes.first { $0.id == id } }
        let needsReview = asksForReview(highlight)
        let words = RailHighlightCopy.firstWords(of: highlight.selectedText)
        return Button { actions.go(highlight) } label: {
            RailHighlightLabel(words: words, isPassage: !highlight.selectedText.isEmpty, color: highlight.color,
                               name: names.shown(highlight.color), hasNote: note != nil, needsReview: needsReview)
        }
        .buttonStyle(.plain)
        .contextMenu { menuItems(highlight, note: note, needsReview: needsReview) }
        .accessibilityLabel(RailHighlightCopy.spoken(names.spoken(highlight.color), words))
        .accessibilityValue(RailHighlightCopy.spokenState(hasNote: note != nil, needsReview: needsReview))
        .accessibilityHint(RailHighlightCopy.goesToThePassage)
        // VoiceOver offers no menu of a row's, so it has the items as the row's actions (#2006).
        .accessibilityActions { spokenActions(highlight, note: note, needsReview: needsReview) }
        .accessibilityFocused($spokenRow, equals: highlight.id)
        .accessibilityIdentifier("researchRail.highlight")
        .railStop(.highlight(highlight.id), focusedStop)
        .overlay(alignment: Alignment(horizontal: .trailing, vertical: .highlightMenu)) {
            RailHighlightMenu { menuItems(highlight, note: note, needsReview: needsReview) }
                .railStop(.highlightMenu(highlight.id), focusedStop)
        }
        .swipesToRemoveHighlight { remove(highlight) }
    }

    /// Whether an update has changed the document since the highlight was made.
    private func asksForReview(_ highlight: DocumentHighlight) -> Bool {
        if case .stale = HighlightReview.status(of: highlight, currentVersion: version) { true } else { false }
    }

    // MARK: What a row offers

    /// The menu of a row: the review where it needs one, the colors with a check at its own, its note, and its removal.
    @ViewBuilder
    private func menuItems(_ highlight: DocumentHighlight, note: ResearchNote?, needsReview: Bool) -> some View {
        if needsReview {
            Section { reviewButton }
        }
        Section {
            ForEach(DocumentHighlight.Color.allCases, id: \.self) { color in
                Toggle(isOn: Binding(get: { highlight.color == color }, set: { _ in actions.recolor(highlight, color) })) {
                    Label { Text(verbatim: names.inMenu(color)) } icon: { color.menuDot }
                }
                // As in *Highlight Selection*: without it the Mac's menu leaves the dots out, from macOS 27 on.
                .labelStyle(.titleAndIcon)
            }
        }
        Section { noteButton(highlight, note: note) }
        Section { removeButton(highlight) }
    }

    /// The same for VoiceOver, which has a color's name alone to go by, and needs no check at the one the passage has.
    @ViewBuilder
    private func spokenActions(_ highlight: DocumentHighlight, note: ResearchNote?, needsReview: Bool) -> some View {
        if needsReview { reviewButton }
        ForEach(DocumentHighlight.Color.allCases.filter { $0 != highlight.color }, id: \.self) { color in
            Button(SelectionVerb.highlight(color).spokenTitle(calling: names)) { actions.recolor(highlight, color) }
        }
        noteButton(highlight, note: note)
        removeButton(highlight)
    }

    /// *Review…*, as on the banner over the page.
    private var reviewButton: some View {
        Button(action: actions.review) {
            Label(String(localized: "document.changed.review", defaultValue: "Review…"), systemImage: "arrow.triangle.2.circlepath")
        }
    }

    /// *Open Note*, or *Add Note* where there's none.
    @ViewBuilder
    private func noteButton(_ highlight: DocumentHighlight, note: ResearchNote?) -> some View {
        if let note {
            Button { actions.openNote(note) } label: { Label(RailHighlightCopy.openNote, systemImage: "note.text") }
        } else {
            Button { actions.addNote(highlight) } label: {
                Label(String(localized: "panel.notes.add", defaultValue: "Add Note"), systemImage: "note.text")
            }
        }
    }

    /// *Remove Highlight*, with no second question, as on the card that a tap on the page opens.
    private func removeButton(_ highlight: DocumentHighlight) -> some View {
        Button(role: .destructive) { remove(highlight) } label: {
            Label(String(localized: "highlight.delete.title", defaultValue: "Remove Highlight"), systemImage: "trash")
        }
    }

    /// Takes the highlight off, and sends VoiceOver to the row that stands in its place.
    private func remove(_ highlight: DocumentHighlight) {
        let next = Self.neighbor(of: highlight.id, in: highlights.map(\.id))
        actions.remove(highlight)
        spokenRow = next
    }

    /// The row after `id`, or the one before it where it's the last, or `nil` where it's the only one.
    static func neighbor(of id: UUID, in rows: [UUID]) -> UUID? {
        guard let place = rows.firstIndex(of: id) else { return nil }
        if place + 1 < rows.count { return rows[place + 1] }
        return place > 0 ? rows[place - 1] : nil
    }

    // MARK: The rest of the rows

    /// "+30 more", which shows them all.
    private var moreButton: some View {
        Button {
            showsEveryRow = true
            spokenRow = highlights.dropFirst(Self.firstRows).first?.id
        } label: {
            Text(RailHighlightCopy.more(highlights.count - Self.firstRows))
                .font(.callout)
                .foregroundStyle(Color.accentColor)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Self.margin)
                .padding(.vertical, 10)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("researchRail.highlights.more")
        .railStop(.moreHighlights, focusedStop)
    }
}

// MARK: - A row's looks

/// A highlight's row in the rail, without its …: a bar in its color, the passage's first words on two lines at most, and under
/// them the color's name, with *Note* and *Needs review* beside it where they apply.
///
/// At the text sizes for accessibility the words have four lines, the name, *Note* and *Needs review* have a line each, and the …
/// stands at the end of the name's. The three have a line each at any size where one can't hold them, as with a long name.
struct RailHighlightLabel: View {

    /// The passage's first words, or what stands for one that has none stored.
    let words: String
    /// Whether ``words`` are the passage's.
    let isPassage: Bool
    /// The highlight's color.
    let color: DocumentHighlight.Color
    /// What the reader calls the color.
    let name: String
    /// Whether there's a note on the passage.
    let hasNote: Bool
    /// Whether the passage needs review.
    let needsReview: Bool

    @Environment(\.dynamicTypeSize) private var textSize
    private var isLarge: Bool { textSize.isAccessibilitySize }

    var body: some View {
        HStack(alignment: .top, spacing: isLarge ? 12 : 10) {
            RoundedRectangle(cornerRadius: isLarge ? 3 : 2)
                .fill(color.swiftUIColor)
                .frame(width: isLarge ? 6 : 4)
            VStack(alignment: .leading, spacing: isLarge ? 6 : 3) {
                if isLarge {
                    passage.lineLimit(4)
                    HStack(spacing: 8) {
                        nameText.standsBesideTheMenu()
                        Spacer(minLength: 0)
                        // The … is laid over the row, and this keeps its place free.
                        Image(systemName: "ellipsis").hidden()
                    }
                    .font(.caption)
                    marks.font(.caption)
                } else {
                    passage.lineLimit(2).standsBesideTheMenu()
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 8) { nameText; marks }
                        VStack(alignment: .leading, spacing: 3) { nameText; marks }
                    }
                    .font(.caption)
                }
            }
            // Each line would be offered an equal share of the row's height, and the words cut to what one line needs.
            .fixedSize(horizontal: false, vertical: true)
        }
        // The bar is as tall as the words beside it.
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.leading, RailHighlights.margin)
        .padding(.trailing, isLarge ? RailHighlights.margin : RailHighlightMenuSize.least.width)
        .padding(.vertical, isLarge ? 10 : 8)
        .contentShape(Rectangle())
    }

    /// The passage's first words.
    @ViewBuilder private var passage: some View {
        if isPassage {
            Text(verbatim: words).font(.callout)
        } else {
            Text(verbatim: words).font(.callout).italic().foregroundStyle(.secondary)
        }
    }

    /// The color's name, which is as long as the reader made it.
    private var nameText: some View {
        Text(verbatim: name).foregroundStyle(.secondary).lineLimit(2)
    }

    /// *Note* and *Needs review*, where they apply.
    @ViewBuilder private var marks: some View {
        if hasNote { mark(RailHighlightCopy.note, "note.text").foregroundStyle(.secondary) }
        if needsReview {
            mark(RailHighlightCopy.needsReview, "exclamationmark.triangle.fill").foregroundStyle(FRUSTheme.warningText)
        }
    }

    /// One of them, beside its symbol.
    private func mark(_ text: String, _ symbol: String) -> some View {
        HStack(spacing: isLarge ? 8 : 3) {
            Image(systemName: symbol)
            Text(text)
        }
    }
}

// MARK: - A row's …

/// The least room that a row's … takes, as Apple asks of what a finger touches. A pointer needs less.
private enum RailHighlightMenuSize {
    #if os(iOS)
    static let least = CGSize(width: 44, height: 44)
    #else
    static let least = CGSize(width: 34, height: 22)
    #endif
}

/// The … at the end of a highlight's row, which opens its menu. Its right end stands on the rail's margin, as the arrow of a
/// section's header does.
///
/// The room around the glyph is the label's own frame: a menu's label takes no hit area past it (`SearchView.menuHitTwin`). It
/// reaches a little over the row above, and the row keeps its height.
private struct RailHighlightMenu<Items: View>: View {

    /// What the menu holds.
    @ViewBuilder let items: () -> Items

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        Menu(content: items) {
            Image(systemName: "ellipsis")
                .font((textSize.isAccessibilitySize ? Font.caption : .callout).weight(.medium))
                .foregroundStyle(.secondary)
                .padding(.trailing, RailHighlights.margin)
                .frame(minWidth: RailHighlightMenuSize.least.width, minHeight: RailHighlightMenuSize.least.height, alignment: .trailing)
                .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .accessibilityLabel(ResultSelectionCopy.actions)
        .accessibilityIdentifier("researchRail.highlight.actions")
    }
}

/// The line of a highlight's row that its … stands on.
private enum HighlightMenuLine: AlignmentID {
    static func defaultValue(in context: ViewDimensions) -> CGFloat { context[VerticalAlignment.center] }
}

private extension VerticalAlignment {
    /// The line of a highlight's row that its … stands on, by the middle of each.
    static let highlightMenu = VerticalAlignment(HighlightMenuLine.self)
}

private extension View {

    /// Has the row's … stand on this text's first line: by the middle of its capitals, which is about two thirds of the way from
    /// the line's top to its baseline at every text size.
    func standsBesideTheMenu() -> some View {
        alignmentGuide(.highlightMenu) { $0[.firstTextBaseline] * 0.65 }
    }

    /// A highlight's row swiped to the left on an iPhone or iPad with iOS 27, which offers *Remove Highlight*. Earlier systems
    /// know a swipe in a list alone, and the rail is none (``View/letsRowsSwipe()``).
    ///
    /// VoiceOver has the removal among the row's actions, so the button of the swipe is hidden from it (#2085).
    @ViewBuilder
    func swipesToRemoveHighlight(_ remove: @escaping () -> Void) -> some View {
        #if os(iOS)
        swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive, action: remove) {
                Label(String(localized: "highlight.delete.title", defaultValue: "Remove Highlight"), systemImage: "trash")
            }
            .accessibilityHidden(true)
        }
        #else
        self
        #endif
    }
}

extension View {

    /// Lets the rows of this scroll view have swipe actions, on an iPhone and an iPad with iOS 27.
    @ViewBuilder
    func letsRowsSwipe() -> some View {
        #if os(iOS)
        if #available(iOS 27.0, *) { swipeActionsContainer() } else { self }
        #else
        self
        #endif
    }
}
