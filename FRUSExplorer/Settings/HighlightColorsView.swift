// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftData
import SwiftUI

// MARK: - HighlightColorsView

/// Settings ▸ Research ▸ Highlight Colors, on both platforms: the seven highlight colors, each with a field for a name of the
/// reader's own (row L207; the owner's answers 963 and 1061).
///
/// A color's row in Research has *Rename* too, for one the reader is looking at. This page has every color, also those that
/// nothing is highlighted in yet.
///
/// Version history:
///   1.0 — 2026-12-31 (row L207): initial implementation
struct HighlightColorsView: View {

    /// The preferences record that holds the names, so that one given in Research or on another device shows here at once.
    @Query(sort: \SyncedPreferences.createdAt) private var preferences: [SyncedPreferences]

    var body: some View {
        let names = HighlightColorNames(in: preferences)
        Form {
            Section {
                ForEach(DocumentHighlight.Color.allCases, id: \.self) { color in
                    HighlightColorNameField(color: color, stored: names.given(color) ?? "")
                }
            } footer: {
                Text(String(localized: "settings.highlightColors.footer",
                            defaultValue: "The name you give a color shows wherever the color does, and on your other devices. To go back to the color’s own name, clear the field."))
            }
        }
        #if os(macOS)
        .formStyle(.grouped)
        .scrollIndicators(.visible)
        #endif
        .navigationTitle(SettingsPane.highlightColors.label)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

// MARK: - HighlightColorNameField

/// One color's row: its dot, the field, and the color's own name once the field has another in it.
///
/// What's typed is kept a moment after the last letter, and at once where the reader leaves the field or the page. A save tells
/// every list on the screen that everything may have changed, so there's none at each letter.
///
/// Version history:
///   1.0 — 2026-12-31 (row L207): initial implementation
private struct HighlightColorNameField: View {

    /// The color.
    let color: DocumentHighlight.Color
    /// The name it has, or an empty text.
    let stored: String

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// What the field shows.
    @State private var typed: String
    /// The name as it was last read or kept. Where the field shows something else, the reader has typed it.
    @State private var kept: String
    @FocusState private var isEditing: Bool
    /// The dot's width, which grows with the words beside it.
    @ScaledMetric(relativeTo: .body) private var dot: CGFloat = 20

    /// A field that starts with the name the color has.
    init(color: DocumentHighlight.Color, stored: String) {
        self.color = color
        self.stored = stored
        _typed = State(initialValue: stored)
        _kept = State(initialValue: stored)
    }

    var body: some View {
        // At the accessibility sizes the two names have a line each: side by side, the field had room for a few letters.
        let isLarge = dynamicTypeSize.isAccessibilitySize
        let line = isLarge ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4)) : AnyLayout(HStackLayout(spacing: 8))
        line {
            HStack(spacing: 14) {
                Circle()
                    .fill(color.swiftUIColor)
                    .frame(width: dot, height: dot)
                    .accessibilityHidden(true)
                TextField(text: $typed, prompt: Text(color.displayName)) {
                    Text(color.displayName)
                }
                .labelsHidden()
                .focused($isEditing)
                .submitLabel(.done)
                .onSubmit(keep)
                // VoiceOver says which color it is, then what's in the field.
                .accessibilityLabel(color.displayName)
                .accessibilityIdentifier("settings.highlightColors.\(color.rawValue)")
            }
            if !typed.isEmpty {
                Text(color.displayName)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .fixedSize()
                    .padding(.leading, isLarge ? dot + 14 : 0)
                    .accessibilityHidden(true)
            }
        }
        .task(id: typed) {
            guard typed != kept, (try? await Task.sleep(for: .milliseconds(700))) != nil else { return }
            HighlightColorNames.give(typed, to: color, in: modelContext)
        }
        .onChange(of: isEditing) { _, isEditing in
            if !isEditing { keep() }
        }
        .onChange(of: stored) { _, stored in
            // Given in Research, in another window or on another device, unless it's what was typed here.
            if typed == kept { typed = stored }
            kept = stored
        }
        .onDisappear(perform: keep)
    }

    /// Keeps what's typed, and shows it as it's kept: with no white space at its ends. Where nothing was typed, nothing is
    /// kept, so that a field with the cursor in it doesn't take back a name given elsewhere.
    private func keep() {
        guard typed != kept else { return }
        HighlightColorNames.give(typed, to: color, in: modelContext)
        let name = HighlightColorNames.name(typed: typed, for: color) ?? ""
        if name != typed { typed = name }
    }
}
