// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - VolumePageBar

/// The bar under a document on an iPad while the Research rail stands beside it: a button to the page before, this
/// page's number, and a button to the page after (L197, #2417).
///
/// A page's edges turn it only while the rail is closed, since a tap near an edge while the reader selects or annotates
/// would turn the page by accident (`DocumentView.documentEdgeNavigationOverlay`). So with the rail open an iPad without
/// a keyboard had no way to the next document. The Mac draws such a bar in the same place, for the same reason
/// (`MacDocumentView.volumeNavigationView`), and the two name a page by one rule, `MacDocumentTitle.pageLabel(for:)`: a
/// document by its number, and a section of the volume, which has none, by its own heading.
///
/// ## What gives way in a narrow window
/// A number is never cut, because *Doc 4…* names another document. This page's own number goes first, and a section's
/// heading is cut at its end: half of the sections' headings run past 75 characters, so most are cut at any width. A long
/// press shows the whole of it at the accessibility text sizes, and VoiceOver reads it whole.
///
/// The text stops growing at the first accessibility size, as the other bars' does (`ResultSelectionBar`), and the same long
/// press shows it larger.
///
/// Version history:
///   1.0 — L197 (#2417): initial implementation
///   1.1 — 2027-01-01 (row L217): each button has 44 points to touch by a twin behind it, which the shape on its label didn't give it
struct VolumePageBar: View {

    /// The page before this one in the volume's reading order, or `nil` on its first page.
    let previous: DocumentBrowserEntry?
    /// The page on the screen.
    let shown: DocumentBrowserEntry
    /// The page after this one, or `nil` on the volume's last page.
    let next: DocumentBrowserEntry?
    /// Turns to a page.
    let turn: (DocumentBrowserEntry) -> Void

    var body: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: 8) {
                if let previous { button(to: previous, isNext: false) }
                Spacer(minLength: 0).layoutPriority(-1)
                // The bar at the top gives a section's heading already, and never a document's number.
                if !MacDocumentTitle.isSection(shown) {
                    ViewThatFits(in: .horizontal) {
                        Text(MacDocumentTitle.pageLabel(for: shown))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .fixedSize()
                        Color.clear.frame(width: 0, height: 0)
                    }
                    .layoutPriority(1)
                    .accessibilityIdentifier("document.pageBar.shown")
                }
                Spacer(minLength: 0).layoutPriority(-1)
                if let next { button(to: next, isNext: true) }
            }
            .padding(.horizontal, FRUSTheme.documentHorizontalPadding)
            .padding(.vertical, 8)
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .background(.bar)
    }

    /// The button to a neighboring page, with its arrow on the side it goes to.
    ///
    /// - Parameters:
    ///   - page: The page it turns to.
    ///   - isNext: Whether that's the page after this one.
    private func button(to page: DocumentBrowserEntry, isNext: Bool) -> some View {
        let name = MacDocumentTitle.pageLabel(for: page)
        let isDocument = !MacDocumentTitle.isSection(page)
        let arrow = isNext ? "chevron.right" : "chevron.left"
        return Button {
            turn(page)
        } label: {
            HStack(spacing: 4) {
                if !isNext { Image(systemName: arrow) }
                Text(name).lineLimit(1)
                if isNext { Image(systemName: arrow) }
            }
            .font(.subheadline)
        }
        .buttonStyle(.bordered)
        .fixedSize(horizontal: isDocument, vertical: false)
        .layoutPriority(isDocument ? 1 : 0)
        .accessibilityLabel(name)
        .accessibilityHint(isNext
            ? String(localized: "document.nav.next.hint",
                     defaultValue: "Opens the next document in this volume")
            : String(localized: "document.nav.previous.hint",
                     defaultValue: "Opens the previous document in this volume"))
        .accessibilityShowsLargeContentViewer { Label(name, systemImage: arrow) }
        .accessibilityIdentifier(isNext ? "document.pageBar.next" : "document.pageBar.previous")
        .hitTwin { turn(page) }
    }
}
