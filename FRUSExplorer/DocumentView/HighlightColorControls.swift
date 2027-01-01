// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftData
import SwiftUI

// What a reader does with a highlight color besides highlighting from the bar and the edit menu (row L207; the owner's
// answers 1060, 1061 and 1063): choose one from the Document menu, move a passage to another, and give one a name.

// MARK: - The dot in a menu

extension DocumentHighlight.Color {

    /// The color as the image beside its name in a menu. A menu draws a symbol in its own text's color, so this one brings its
    /// own.
    @MainActor
    var menuDot: Image {
        #if os(macOS)
        let shape = NSImage.SymbolConfiguration(pointSize: 11, weight: .regular)
            .applying(NSImage.SymbolConfiguration(paletteColors: [NSColor(swiftUIColor)]))
        let dot = NSImage(systemSymbolName: "circle.fill", accessibilityDescription: nil)?.withSymbolConfiguration(shape) ?? NSImage()
        dot.isTemplate = false
        return Image(nsImage: dot)
        #else
        // Drawn, where the edit menu's own dots are symbols: an iPad's menu bar fills a symbol with the menu's ink, whatever color
        // it was given, and seven black dots say nothing (seen in iPadOS 27.2).
        let size = CGSize(width: 14, height: 14)
        let dot = UIGraphicsImageRenderer(size: size).image { _ in
            UIColor(swiftUIColor).setFill()
            UIBezierPath(ovalIn: CGRect(origin: .zero, size: size).insetBy(dx: 0.5, dy: 0.5)).fill()
        }
        return Image(uiImage: dot.withRenderingMode(.alwaysOriginal))
        #endif
    }
}

// MARK: - HighlightSelectionMenu

/// *Document ▸ Highlight Selection*, on the Mac and in an iPad's menu bar: the seven colors by the reader's names, each with
/// its dot. ⇧⌘H is on the one used last (the owner's answer 1060); it was always on yellow.
///
/// The names and the color used last come with the document's other commands, from the window in front, which reads both.
///
/// Version history:
///   1.0 — 2026-12-31 (row L207): initial implementation, from `DocumentMenuContent`'s own submenu of four
struct HighlightSelectionMenu: View {

    /// The actions of the document in the window in front, or `nil`.
    let commands: DocumentCommandActions?

    private static var title: String {
        String(localized: "menu.document.highlight", defaultValue: "Highlight Selection")
    }

    var body: some View {
        // While nothing is selected a dimmed item stands in for the submenu, which would be drawn as ready (L96).
        if let commands, commands.canHighlight {
            Menu(Self.title) {
                ForEach(DocumentHighlight.Color.allCases, id: \.rawValue) { color in
                    if color == commands.highlightColorUsedLast {
                        item(color, of: commands).keyboardShortcut("h", modifiers: [.command, .shift])
                    } else {
                        item(color, of: commands)
                    }
                }
            }
        } else {
            Button(Self.title) {}.disabled(true)
        }
    }

    /// One color, which highlights the selection in it.
    private func item(_ color: DocumentHighlight.Color, of commands: DocumentCommandActions) -> some View {
        Button { commands.highlightSelection(color) } label: {
            Label { Text(verbatim: commands.highlightNames.inMenu(color)) } icon: { color.menuDot }
        }
        // Without it the 27 systems leave the dot out, in the Mac's menu and in an iPad's menu bar: they show a menu item's image
        // only where the app asks for it.
        .labelStyle(.titleAndIcon)
    }
}

// MARK: - HighlightCard

/// What a tap on a highlighted passage opens, and a click on the Mac (the owner's answer 1063): the name of its color, the
/// seven colors with a ring around its own, and *Remove Highlight*.
///
/// A dot moves the passage to its color at once, and *Remove Highlight* takes the highlight off with no second question,
/// which makes two taps, as the question it took the place of did. Either closes the card, so that the passage is seen as it
/// is now.
///
/// Version history:
///   1.0 — 2026-12-31 (row L207): initial implementation. Until then a tap asked whether to remove the highlight, and nothing
///          else, so a passage changed color only by being highlighted again
struct HighlightCard: View {

    /// The passage's color.
    let color: DocumentHighlight.Color
    /// What the reader calls the colors.
    let names: HighlightColorNames
    /// Moves the passage to a color. Called with the passage's own too, which changes nothing.
    let choose: (DocumentHighlight.Color) -> Void
    /// Takes the highlight off.
    let remove: () -> Void

    #if os(macOS)
    private static let dot: CGFloat = 19
    private static let ringGap: CGFloat = 4
    private static let target = CGSize(width: 34, height: 36)
    #else
    private static let dot: CGFloat = 27
    private static let ringGap: CGFloat = 5
    private static let target = CGSize(width: 44, height: 46)
    #endif
    /// The least width of a dot's place, where the screen is too narrow for seven of the full one.
    private static let leastTarget: CGFloat = 30
    private static let margin: CGFloat = 12
    private static var width: CGFloat { target.width * CGFloat(DocumentHighlight.Color.allCases.count) + margin * 2 }

    var body: some View {
        VStack(spacing: 0) {
            Text(names.shown(color))
                .font(.headline)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal, 20)
                .padding(.top, 14)
                .padding(.bottom, 6)
            HStack(spacing: 0) {
                ForEach(DocumentHighlight.Color.allCases, id: \.self, content: place)
            }
            .padding(.horizontal, Self.margin)
            .padding(.bottom, 8)
            Divider()
            Button(role: .destructive, action: remove) {
                Text(String(localized: "highlight.delete.title", defaultValue: "Remove Highlight"))
                    .foregroundStyle(Color.red)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, minHeight: Self.target.height)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("reader.highlight.remove")
        }
        // As wide as the seven dots, and narrower only where the screen is: a long name goes onto a second line.
        .frame(idealWidth: Self.width, maxWidth: Self.width)
    }

    /// One color's dot, in a place that a finger can't miss.
    private func place(_ other: DocumentHighlight.Color) -> some View {
        let isTheirs = other == color
        return Button { choose(other) } label: {
            Circle()
                .fill(other.swiftUIColor)
                .frame(width: Self.dot, height: Self.dot)
                .padding(Self.ringGap)
                .overlay {
                    if isTheirs { Circle().strokeBorder(Color.primary, lineWidth: 2) }
                }
                .frame(minWidth: Self.leastTarget, maxWidth: .infinity, minHeight: Self.target.height)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(names.shown(other))
        .accessibilityLabel(names.spoken(other))
        .accessibilityAddTraits(isTheirs ? .isSelected : [])
        .accessibilityIdentifier("reader.highlight.color.\(other.rawValue)")
    }
}

// MARK: - HighlightCardAnchor

/// Holds ``HighlightCard`` over the reader's page. Lay it over the web view, whose own points it counts in.
///
/// A highlight has no view of its own for the card's arrow to point at, so a clear one is laid over the letter that was
/// tapped (L173, the owner's answer 794).
///
/// Version history:
///   1.0 — 2026-12-31 (row L207): initial implementation, from the reader's page on iPhone and iPad, for the Mac's too
///   1.1 — 2026-12-31 (row L201, #2428; the owner's answer 1095): VoiceOver says what the card did (`HighlightAnnouncement`)
struct HighlightCardAnchor: View {

    /// The tap, kept once the card has closed, so that the card doesn't move as it does.
    let tap: HighlightTap?
    /// Whether the card is up.
    @Binding var isShown: Bool
    /// The document's highlights, among which is the one that was tapped.
    let highlights: [DocumentHighlight]
    /// What the reader calls the colors.
    let names: HighlightColorNames

    @Environment(\.modelContext) private var modelContext
    /// The color of the highlight tapped last. The card shows it as it closes over one that's just been taken off.
    @State private var colorShown = DocumentHighlight.Color.yellow

    /// The highlight that was tapped; `nil` once it's gone, here or on another device.
    private var highlight: DocumentHighlight? {
        tap.flatMap { HighlightReview.tapped($0, in: highlights) }
    }

    /// Where the card stands: under the passage, so that its words can be seen, and over it where there's no room.
    private static var side: Edge? {
        #if os(macOS)
        .bottom
        #else
        nil
        #endif
    }

    var body: some View {
        let letter = tap?.rect ?? .zero
        Color.clear
            .frame(width: max(letter.width, 1), height: max(letter.height, 1))
            .allowsHitTesting(false)
            .popover(isPresented: $isShown, arrowEdge: Self.side) {
                HighlightCard(color: highlight?.color ?? colorShown, names: names) { color in
                    isShown = false
                    guard let highlight else { return }
                    // Its own color is no change, and nothing is said of it.
                    if highlight.color != color { HighlightAnnouncement.colored(color).post(names) }
                    HighlightReview.recolor(highlight, to: color)
                } remove: {
                    isShown = false
                    guard let highlight else { return }
                    HighlightReview.delete(highlight, in: modelContext)
                    HighlightAnnouncement.removed.post(names)
                }
                .presentationCompactAdaptation(.popover)
            }
            .position(x: letter.midX, y: letter.midY)
            .onChange(of: highlight?.color, initial: true) { _, color in
                if let color { colorShown = color } else { isShown = false }
            }
    }
}

// MARK: - Saying what was done to a highlight

/// What VoiceOver says once a highlight is made, moved to another color, or taken off (L201, #2428; the owner's answer 1095).
///
/// A highlight is a color on the page and nothing else, so a reader who can't see it wasn't told that they had made one.
///
/// Version history:
///   1.0 — 2026-12-31 (row L201): initial implementation
enum HighlightAnnouncement: Equatable {

    /// A passage has this color now.
    case colored(DocumentHighlight.Color)
    /// The highlight is gone.
    case removed

    /// The words: "Highlighted in yellow", or "Highlighted as Policy, blue" for a color that the reader has named.
    func words(_ names: HighlightColorNames) -> String {
        switch self {
        case .colored(let color) where names.given(color) != nil:
            return String(format: String(localized: "highlight.said.named %@", defaultValue: "Highlighted as %@"), names.spoken(color))
        case .colored(let color):
            return String(format: String(localized: "highlight.said %@", defaultValue: "Highlighted in %@"),
                          color.displayName.lowercased())
        case .removed:
            return String(localized: "highlight.said.removed", defaultValue: "Highlight removed")
        }
    }

    /// Says it, once the menu or the card that it was chosen in has closed and VoiceOver has moved on from it.
    @MainActor
    func post(_ names: HighlightColorNames) {
        let announcement = TransientToast.announcement(words(names))
        Task { @MainActor in
            try? await Task.sleep(for: TransientToast.announcementDelay)
            AccessibilityNotification.Announcement(announcement).post()
        }
    }
}

// MARK: - Giving a color a name

extension View {

    /// Asks for a highlight color's name while `color` holds one, and gives it (the owner's answer 1061): *Rename* on a color
    /// in Research. Settings ▸ Highlight Colors has a field for each.
    func asksForHighlightColorName(_ color: Binding<DocumentHighlight.Color?>) -> some View {
        modifier(HighlightColorQuestion(color: color))
    }
}

/// *Rename Gray*: the question, with a field that holds the reader's name for the color, or nothing, over the color's own.
///
/// Version history:
///   1.0 — 2026-12-31 (row L207): initial implementation
struct HighlightColorQuestion: ViewModifier {

    /// The color to name, or `nil` while nothing is asked.
    @Binding var color: DocumentHighlight.Color?

    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SyncedPreferences.createdAt) private var preferences: [SyncedPreferences]
    /// What has been typed, by color: the field reads the name that the color has until it's edited, so it holds that as the
    /// question opens.
    @State private var typed: [DocumentHighlight.Color: String] = [:]

    func body(content: Content) -> some View {
        let names = HighlightColorNames(in: preferences)
        let inField = { (color: DocumentHighlight.Color) in typed[color] ?? names.given(color) ?? "" }
        content
            .alert(color.map { Self.title(names.shown($0)) } ?? "",
                   isPresented: Binding(get: { color != nil }, set: { if !$0 { color = nil } }),
                   presenting: color) { color in
                TextField(color.displayName, text: Binding(get: { inField(color) }, set: { typed[color] = $0 }))
                Button(String(localized: "common.cancel", defaultValue: "Cancel"), role: .cancel) {}
                Button(String(localized: "common.save", defaultValue: "Save")) {
                    HighlightColorNames.give(inField(color), to: color, in: modelContext)
                }
            } message: { color in
                Text(Self.message(color.displayName))
            }
            .onChange(of: color) { _, asked in
                if let asked { typed[asked] = nil }
            }
    }

    /// "Rename Gray", or "Rename Policy" where the color has a name.
    static func title(_ name: String) -> String {
        String(format: String(localized: "highlight.rename.title %@", defaultValue: "Rename %@"), name)
    }

    /// What the name does, and how to go back to the color's own.
    static func message(_ own: String) -> String {
        String(format: String(localized: "highlight.rename.message %@",
                              defaultValue: "The name shows wherever the color does. To go back to “%@,” clear the field."), own)
    }
}
