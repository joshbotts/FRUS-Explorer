// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - SelectionVerb

/// What the app draws for each of the reader's actions on a text selection (#1540). The verbs, their
/// order and which of them a footnote selection offers are FRUSCoreKit's `SelectionVerb`
/// (`FRUSCoreKit/DocumentView/SelectionVerb.swift`); each verb's name is written once, here, so the
/// Mac bar and the iPhone and iPad menu cannot call one action by two names.
///
/// Version history:
///   1.0 — #1540: initial implementation; "Look Up" becomes "Look Up in NARA" on both platforms,
///          since the system menu has a Look Up of its own (the dictionary)
///   1.1 — Session 2026-10-24 (FRUS Explorer Light, S15a): the enum, `allInOrder` and
///          `needsDocumentOffsets` moved to FRUSCoreKit, public, for the web edition's selection
///          bar; `title` and `systemImage` stay here
///   1.2 — 2026-12-31 (row L207; the owner's answers 1060 and 1064): a colour is named as the reader names it
///          (``title(calling:)``, ``spokenTitle(calling:)``)
extension SelectionVerb {

    /// The verb's name, where no colour of the reader's own has a part in it: ``title(calling:)`` with no names.
    var title: String { title(calling: HighlightColorNames()) }

    /// The verb's name: its label on the Mac bar and its title in the iPhone and iPad menu. A colour is drawn as a dot, so for
    /// one this is what the Mac says of the dot as the pointer rests on it.
    ///
    /// - Parameter names: What the reader calls the colours.
    func title(calling names: HighlightColorNames) -> String {
        guard case .highlight(let color) = self, let name = names.given(color) else { return ownTitle }
        return Self.highlight(as: name)
    }

    /// What VoiceOver reads for the verb: ``title(calling:)``, and for a colour with a name of the reader's own the colour too,
    /// "Highlight as Policy, blue".
    ///
    /// - Parameter names: What the reader calls the colours.
    func spokenTitle(calling names: HighlightColorNames) -> String {
        guard case .highlight(let color) = self, names.given(color) != nil else { return ownTitle }
        return Self.highlight(as: names.spoken(color))
    }

    /// "Highlight as Policy".
    private static func highlight(as name: String) -> String {
        String(format: String(localized: "selectionBar.highlightAs %@", defaultValue: "Highlight as %@"), name)
    }

    /// The verb's name with each colour under its own.
    private var ownTitle: String {
        switch self {
        case .highlight(let color):
            String(localized: "selectionBar.highlightColor.a11y",
                   defaultValue: "Highlight \(color.displayName)")
        case .excerpt:
            String(localized: "selectionBar.excerpt", defaultValue: "Excerpt")
        case .lookUpInNARA:
            String(localized: "selectionBar.lookUpInNARA", defaultValue: "Look Up in NARA")
        case .note:
            String(localized: "selectionBar.note", defaultValue: "Note")
        }
    }

    /// The verb's SF Symbol, or `nil` for a colour, which is drawn as a dot of that colour.
    var systemImage: String? {
        switch self {
        case .highlight: nil
        case .excerpt: "text.quote"
        case .lookUpInNARA: "magnifyingglass.circle"
        case .note: "note.text.badge.plus"
        }
    }
}

// MARK: - SelectionBarState

/// Visibility and anchor state for the ``FloatingSelectionBar`` (Research-rail Phase B).
///
/// Owns the bar's bounding-rect anchor and a *debounced* hide. The WKWebView fires a spurious
/// `selectioncleared` the instant a bar/menu tap blurs it (the documented false-clear race), so a
/// clear schedules a short-delayed hide that a subsequent ``present(rect:atFootnote:)`` cancels —
/// the bar survives the blur, yet still dismisses on a *real* clear, a scroll, or navigation
/// (``hideNow()``, no debounce).
///
/// `@MainActor`-isolated because it is mutated only from SwiftUI selection callbacks and drives a
/// view; the debounced hide runs as a main-actor `Task`.
@MainActor
@Observable
final class SelectionBarState {

    /// The live selection's bounding rect in web-view point space, or `nil` when the bar is hidden.
    private(set) var anchor: CGRect?

    /// `true` when the selection is a footnote / out-of-document selection (sentinel offsets): the
    /// highlight dots and Excerpt are unavailable there, leaving Look Up in NARA + Note.
    private(set) var atFootnote = false

    /// The pending debounced-hide task, cancelled by `present`/`hideNow` (not observed).
    @ObservationIgnored private var hideTask: Task<Void, Never>?

    /// Whether the bar is currently shown.
    var isVisible: Bool { anchor != nil }

    /// Shows or moves the bar to `rect`, cancelling any pending debounced hide.
    /// - Parameters:
    ///   - rect: The selection's bounding rect in web-view point space.
    ///   - atFootnote: `true` for a footnote/out-of-document selection (dots + Excerpt disabled).
    func present(rect: CGRect, atFootnote: Bool) {
        hideTask?.cancel()
        hideTask = nil
        self.anchor = rect
        self.atFootnote = atFootnote
    }

    /// Schedules a debounced hide that tolerates the false-clear blur. A `present` before it fires
    /// cancels it; a real clear lets it elapse and the bar dismisses.
    /// - Parameter milliseconds: Debounce window (default 200 ms).
    func scheduleHide(after milliseconds: Int = 200) {
        hideTask?.cancel()
        hideTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(milliseconds))
            guard !Task.isCancelled else { return }
            self?.anchor = nil
            self?.hideTask = nil
        }
    }

    /// Hides the bar immediately (scroll, zoom, or navigation) with no debounce.
    func hideNow() {
        hideTask?.cancel()
        hideTask = nil
        anchor = nil
    }
}

// MARK: - FloatingSelectionBar

/// The floating selection bar (Research-rail Phase B): seven highlight-colour dots · Excerpt ·
/// Look Up in NARA · Note, shown anchored above the text selection in the Mac reader.
///
/// **macOS only since #1540.** iPhone and iPad offer the same ``SelectionVerb``s at the start of the
/// system edit menu instead (`SelectionEditMenu`), because UIKit can draw that menu where the bar was
/// anchored, covering it. The view still compiles on iOS, so its geometry and state stay under the
/// unit tests, which run there; nothing on iOS mounts it.
///
/// This view is presentation-only — the anchoring geometry and action wiring live in
/// `MacDocumentView`. A dot creates a highlight in its colour; Excerpt freezes the
/// passage into a collection; Look Up in NARA hands the text to the NARA Source Explorer; Note opens
/// the note composer. For a footnote/out-of-document selection there are no flat-text offsets, so
/// the dots and Excerpt are disabled, leaving Look Up in NARA + Note.
///
/// Fonts are Dynamic-Type-relative and each control carries an enlarged hit target.
///
/// Version history:
///   1.0 — Research-rail Phase B: initial implementation, with four dots
///   1.1 — 2026-12-31 (row L207; the owner's answer 1060): seven dots, each with its name as the pointer rests on it. The bar
///          is about 471 points wide, and a document's window is never under 640
struct FloatingSelectionBar: View {

    /// `true` for a footnote/out-of-document selection: the dots and Excerpt are disabled.
    let atFootnote: Bool

    /// What the reader calls the colours, for the dots' help and for VoiceOver.
    var names = HighlightColorNames()

    /// Creates a highlight of the clicked colour from the current selection.
    let onHighlight: (DocumentHighlight.Color) -> Void

    /// Freezes the selection into a collection excerpt.
    let onExcerpt: () -> Void

    /// Hands the selected text to the NARA Source Explorer.
    let onLookUp: () -> Void

    /// Opens the note composer (a document-level note). The highlight-linked path lives on the
    /// separate transient "Add Note to Highlight" affordance in the research rail's Notes accordion,
    /// shown after a highlight is created.
    let onNote: () -> Void

    var body: some View {
        HStack(spacing: 2) {
            ForEach(DocumentHighlight.Color.allCases, id: \.self) { color in
                Button {
                    onHighlight(color)
                } label: {
                    Circle()
                        .fill(color.swiftUIColor)
                        .frame(width: 16, height: 16)
                        .overlay(Circle().strokeBorder(.white.opacity(0.55), lineWidth: 0.5))
                        // Enlarge the hit target well beyond the 16 pt dot so near-misses between
                        // adjacent dots don't fall through the transparent overlay to the web view.
                        .frame(width: 30, height: 40)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(atFootnote)
                .opacity(atFootnote ? 0.3 : 1)
                // The bar is dark whatever the window is, so the dots are the ones for a dark ground.
                .environment(\.colorScheme, .dark)
                .help(SelectionVerb.highlight(color).title(calling: names))
                .accessibilityLabel(Text(SelectionVerb.highlight(color).spokenTitle(calling: names)))
            }

            separator

            verbButton(.excerpt, enabled: !atFootnote, action: onExcerpt)
            verbButton(.lookUpInNARA, enabled: true, action: onLookUp)
            verbButton(.note, enabled: true, action: onNote)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(Color(.sRGB, red: 28 / 255, green: 28 / 255, blue: 30 / 255, opacity: 0.95))
        )
        // Absorb taps that land on the pill but not on a control (padding, the separator, a disabled
        // dot) so they can't fall through to the web view and clear the selection out from under the
        // bar the user is aiming at.
        .contentShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
        .shadow(color: .black.opacity(0.35), radius: 12, x: 0, y: 6)
        .fixedSize()
        .transition(.fadeUp)
    }

    /// A vertical hairline between the colour dots and the verb buttons.
    private var separator: some View {
        Rectangle()
            .fill(Color.white.opacity(0.2))
            .frame(width: 1, height: 22)
            .padding(.horizontal, 4)
    }

    /// A single verb button — icon + label, dimmed when disabled.
    /// - Parameters:
    ///   - verb: The verb, which names the button (its label and accessibility label) and its icon.
    ///   - enabled: `false` dims and disables the button (e.g. Excerpt on a footnote selection).
    ///   - action: Invoked on click.
    @ViewBuilder
    private func verbButton(
        _ verb: SelectionVerb,
        enabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let systemImage = verb.systemImage {
                    Image(systemName: systemImage)
                }
                Text(verb.title)
            }
            .font(.subheadline.weight(.medium))
            // A 40 pt-tall hit target (Dynamic-Type-relative fonts still keep the row reachable).
            .frame(minHeight: 40)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(.white)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.3)
        .accessibilityLabel(Text(verb.title))
    }

    // MARK: - Geometry

    /// Computes the bar's centre point so it sits centred over `selection` and fully inside
    /// `container`, flipping to the other side if the preferred side would clip.
    ///
    /// Pure and deterministic (no view state) so the clamping can be unit-tested. Coordinates are
    /// the web view's own point space (top-left origin), matching the `rect` the selection bridge
    /// reports at `scale == 1`.
    ///
    /// - Parameters:
    ///   - selection: The selection's bounding rect.
    ///   - barSize: The measured size of the bar.
    ///   - container: The size of the coordinate space the bar is positioned within.
    ///   - below: `true` anchors the bar *below* the selection; `false` anchors it *above*, which is
    ///     what the Mac passes. iOS passed `true` until #1540 retired its bar; the flip uses both
    ///     sides whichever is preferred.
    ///   - gap: Vertical gap between the selection edge and the bar (default 8 pt).
    /// - Returns: The centre point to pass to `.position(x:y:)`.
    static func anchorCenter(
        selection: CGRect,
        barSize: CGSize,
        in container: CGSize,
        below: Bool,
        gap: CGFloat = 8
    ) -> CGPoint {
        let halfW = barSize.width / 2
        let halfH = barSize.height / 2
        let margin: CGFloat = 8

        // Horizontal: centre over the selection, clamped so the whole bar stays on-screen.
        let minX = halfW + margin
        let maxX = max(minX, container.width - halfW - margin)
        let x = min(max(selection.midX, minX), maxX)

        // Vertical: preferred side, flipping to the other if it would clip past the container edge.
        let centreAbove = selection.minY - gap - halfH
        let centreBelow = selection.maxY + gap + halfH
        var cy = below ? centreBelow : centreAbove
        if below, cy + halfH + margin > container.height {
            cy = centreAbove
        } else if !below, cy - halfH - margin < 0 {
            cy = centreBelow
        }
        let minY = halfH + margin
        let maxY = max(minY, container.height - halfH - margin)
        cy = min(max(cy, minY), maxY)

        return CGPoint(x: x, y: cy)
    }
}

// MARK: - Positioner

/// Measures the bar's intrinsic size and positions it centre-clamped over a selection rect within
/// a container. `MacDocumentView` is its one caller since #1540; `below` selects the anchoring side.
struct FloatingSelectionBarPositioner: ViewModifier {

    /// The selection's bounding rect in the container's coordinate space.
    let selection: CGRect

    /// The size of the coordinate space the bar is positioned within.
    let container: CGSize

    /// `true` anchors below the selection; `false` above (what the Mac passes).
    let below: Bool

    /// Vertical gap between the selection edge and the bar.
    var gap: CGFloat = 8

    /// The bar's measured intrinsic size (`.zero` until the first layout pass).
    @State private var barSize: CGSize = .zero

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGSize.self) { $0.size } action: { barSize = $0 }
            .position(
                barSize == .zero
                    // Pre-measure fallback (one frame): sit at the selection edge, no clamping yet.
                    ? CGPoint(x: selection.midX, y: below ? selection.maxY : selection.minY)
                    : FloatingSelectionBar.anchorCenter(
                        selection: selection, barSize: barSize, in: container, below: below, gap: gap)
            )
    }
}

// MARK: - fadeUp transition

private extension AnyTransition {
    /// The bar's entrance: fade in while rising a few points (the design's "fadeUp").
    static var fadeUp: AnyTransition {
        .modifier(
            active: _FadeUpModifier(offset: 6, opacity: 0),
            identity: _FadeUpModifier(offset: 0, opacity: 1)
        )
    }
}

/// Backing modifier for ``AnyTransition/fadeUp`` — offsets vertically and fades.
private struct _FadeUpModifier: ViewModifier {
    /// Vertical offset applied while the bar is entering/leaving.
    let offset: CGFloat
    /// Opacity applied while the bar is entering/leaving.
    let opacity: Double
    func body(content: Content) -> some View {
        content.offset(y: offset).opacity(opacity)
    }
}
