// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import SwiftData

// MARK: - HighlightColorNames

/// What the reader calls the highlight colors (row L207; the owner's answers 963, 1061 and 1064).
///
/// Any of the seven can have a name of the reader's own, such as *Policy*, which they give it in Settings ▸ Highlight Colors
/// or from the color's menu in Research. Every screen that shows a color shows that name in place of the color's own
/// (``shown(_:)``), and where VoiceOver has only a dot to go by, it says both (``spoken(_:)``). No export prints one. *Export
/// as JSON* carries them.
///
/// ## Where they live
/// One JSON text on `SyncedPreferences`, by the words that a highlight stores for its color, so there's one set for the whole
/// app, and it follows the reader to their other devices. As `ListOrderPreferences` does with the lists' order, this reads
/// and writes the record itself, and not through `SettingsSyncCoordinator`, which copies settings only while *Sync Settings
/// Across Devices* is on.
///
/// A view reads them through `@Query(sort: \SyncedPreferences.createdAt)`, with ``init(in:)``, so that a name given in another
/// window or on another device shows at once.
///
/// ## What a name can be
/// Anything, in any script and of any length, and two colors can have the same one. A name keeps no white space at its ends
/// and no line break, and an empty one gives the color its own name back. A list with no room for a long one ends it with
/// "…", and so does a menu (``inMenu(_:)``), which would be as wide as the screen.
///
/// Version history:
///   1.0 — 2026-12-31 (row L207): initial implementation
struct HighlightColorNames: Equatable, Sendable {

    /// The names, by a color's stored word. By the word and not by the color, so that the name of a color that only a later
    /// version knows is kept when another is changed here.
    private var names: [String: String] = [:]

    /// No names: every color goes by its own.
    init() {}

    /// The names in a stored `SyncedPreferences.highlightNamesJSON`. An empty text, or one that can't be read, holds none.
    init(json: String) {
        guard let data = json.data(using: .utf8),
              let stored = try? JSONDecoder().decode([String: String].self, from: data) else { return }
        names = stored.filter { !$0.value.isEmpty }
    }

    /// The names in the preferences records that a view observes, sorted by `createdAt`, the earliest first: the first is the
    /// one that counts (`SyncedPreferences.canonical(in:create:)`).
    @MainActor
    init(in records: [SyncedPreferences]) {
        self.init(json: records.first?.highlightNamesJSON ?? "")
    }

    /// The names as `SyncedPreferences.highlightNamesJSON` holds them, and an empty text for none. The keys are in order, so
    /// that the same names are the same text.
    var json: String {
        guard !names.isEmpty else { return "" }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        guard let data = try? encoder.encode(names) else { return "" }
        return String(data: data, encoding: .utf8) ?? ""
    }

    // MARK: Reading

    /// The name the reader gave `color`, or `nil`.
    func given(_ color: HighlightColor) -> String? { names[color.rawValue] }

    /// What a screen calls `color`: the reader's name for it, or its own.
    func shown(_ color: HighlightColor) -> String { given(color) ?? color.displayName }

    /// What VoiceOver says for `color` where a dot stands for it: "Policy, blue", or "Yellow" for one with no name.
    func spoken(_ color: HighlightColor) -> String {
        guard let name = given(color) else { return color.displayName }
        return String(format: String(localized: "highlight.color.named.a11y %1$@ %2$@", defaultValue: "%1$@, %2$@"),
                      name, color.displayName.lowercased())
    }

    /// The most characters of a name that a menu shows.
    static let longestInMenu = 40

    /// What a menu calls `color`: ``shown(_:)``, and of a long name its beginning, with "…". A Mac's menu is as wide as its
    /// widest item, whatever that is.
    func inMenu(_ color: HighlightColor) -> String {
        let name = shown(color)
        guard name.count > Self.longestInMenu else { return name }
        return name.prefix(Self.longestInMenu - 1).trimmingCharacters(in: .whitespaces) + "…"
    }

    /// The title over the list of a color's documents in Research: the reader's name for it, or "Yellow Highlights".
    func listTitle(_ color: HighlightColor) -> String {
        given(color) ?? color.displayName + " " + String(localized: "research.list.highlights", defaultValue: "Highlights")
    }

    // MARK: Giving

    /// What a typed name comes to: on one line, with no white space at its ends. `nil` where that leaves nothing, and for the
    /// color's own name, which needs no keeping.
    static func name(typed: String, for color: HighlightColor) -> String? {
        let name = typed.split(whereSeparator: \.isNewline).joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty || name == color.displayName ? nil : name
    }

    /// These names, with `color` called what was typed.
    func naming(_ color: HighlightColor, _ typed: String) -> HighlightColorNames {
        var changed = self
        changed.names[color.rawValue] = Self.name(typed: typed, for: color)
        return changed
    }

    /// Gives `color` the name that was typed, or its own back for an empty one, and saves it. Where that changes nothing,
    /// nothing is written, so closing Settings with no name given makes no record.
    ///
    /// - Parameters:
    ///   - typed: What the reader typed.
    ///   - color: The color.
    ///   - context: The SwiftData context holding the preferences record.
    @MainActor
    static func give(_ typed: String, to color: HighlightColor, in context: ModelContext) {
        let stored = SyncedPreferences.canonical(in: context, create: false)
        let names = HighlightColorNames(json: stored?.highlightNamesJSON ?? "")
        let changed = names.naming(color, typed)
        guard changed != names, let record = stored ?? SyncedPreferences.canonical(in: context, create: true) else { return }
        record.highlightNamesJSON = changed.json
        record.updatedAt = .now
        try? context.save()
    }
}

// MARK: - HighlightColorsUsed

/// The colors the reader highlighted in last: the one that ⇧⌘H highlights in, and the two that the menu over a selection
/// begins with on an iPhone and an iPad (row L207; the owner's answers 1059 and 1060).
///
/// They're read from the highlights themselves, by when each was made, so nothing is stored for them, and a highlight made on
/// another device counts. A passage moved to another color keeps the time it was made.
///
/// Version history:
///   1.0 — 2026-12-31 (row L207): initial implementation
enum HighlightColorsUsed {

    /// The newest highlight, for a view's `@Query`: its color is the one used last. A highlight in a color that this version
    /// doesn't know is passed over, since no new one can be made in it here.
    static var newest: FetchDescriptor<DocumentHighlight> { newest(in: HighlightColor.allCases) }

    /// The newest highlight in one of `colors`.
    private static func newest(in colors: [HighlightColor]) -> FetchDescriptor<DocumentHighlight> {
        let words = colors.map(\.rawValue)
        var descriptor = FetchDescriptor<DocumentHighlight>(
            predicate: #Predicate<DocumentHighlight> { words.contains($0.colorTag) },
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        descriptor.fetchLimit = 1
        return descriptor
    }

    /// The color used last, by what `@Query(HighlightColorsUsed.newest)` holds; yellow until something is highlighted.
    @MainActor
    static func last(_ newest: [DocumentHighlight]) -> HighlightColor { newest.first?.color ?? .yellow }

    /// The two colors used last, by the reader's highlights in `context`. Read as the menu opens.
    @MainActor
    static func lastTwo(in context: ModelContext) -> [HighlightColor] {
        let last = (try? context.fetch(newest))?.first?.color
        let others = HighlightColor.allCases.filter { $0 != last }
        let before = last == nil ? nil : (try? context.fetch(newest(in: others)))?.first?.color
        return two(last: last, before: before)
    }

    /// The two colors that the menu begins with, for the one used last and the other used last before it. Yellow and green
    /// stand in until two have been used. They're in the colors' usual order, so that they don't change places as the reader
    /// goes from one to the other.
    static func two(last: HighlightColor?, before: HighlightColor?) -> [HighlightColor] {
        var chosen: [HighlightColor] = []
        for color in [last, before, .yellow, .green].compactMap(\.self) where chosen.count < 2 && !chosen.contains(color) {
            chosen.append(color)
        }
        return HighlightColor.allCases.filter(chosen.contains)
    }
}
