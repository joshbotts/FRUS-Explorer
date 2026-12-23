// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - FlowLayout

/// A minimal wrapping layout: lays children left to right, wrapping at the proposed width.
///
/// `SampleTermsRow` needs words of varying size to reflow inside a settings form whose width the
/// user can change; no stock SwiftUI container does that. The macOS Search window's filter token
/// row (M-4) needs the same thing for the same reason, which is why this moved out of
/// `WordCloudSettingsView` rather than being written a second time — the repo already carries one
/// other wrapping layout (`BreadcrumbFlowLayout`), and a third implementation of "lay out left to
/// right and wrap" would be a third thing that can drift.
///
/// Version history:
///   1.0 — S-5b: initial implementation
///   1.1 — M-4: promoted out of `WordCloudSettingsView.swift` unchanged so the Search window's
///          token row can share it
///   1.2 — L170: `LineOrColumn` and `ButtonWords` stand below it in this file
struct FlowLayout: Layout {

    /// Gap between items, horizontally and between rows.
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        let rows = arrange(subviews: subviews, in: width)
        let height = rows.reduce(CGFloat.zero) { $0 + $1.height } +
            spacing * CGFloat(max(0, rows.count - 1))
        let widest = rows.map(\.width).max() ?? 0
        return CGSize(width: min(width, max(widest, 0)), height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize,
                       subviews: Subviews, cache: inout ()) {
        let rows = arrange(subviews: subviews, in: bounds.width)
        var y = bounds.minY
        for row in rows {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                // Clamp to the container: a single term wider than the row cannot be wrapped
                // (it is one word with `lineLimit(1)`), so proposing its ideal width would draw
                // it straight past the section's edge. Proposing the bound lets it ellipsize.
                let width = min(size.width, bounds.width)
                subviews[index].place(
                    at: CGPoint(x: x, y: y + (row.height - size.height) / 2),
                    proposal: ProposedViewSize(width: width, height: size.height))
                x += width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row {
        var indices: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func arrange(subviews: Subviews, in width: CGFloat) -> [Row] {
        var rows: [Row] = []
        var current = Row()
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let needed = current.indices.isEmpty ? size.width : current.width + spacing + size.width
            if needed > width, !current.indices.isEmpty {
                rows.append(current)
                current = Row()
                current.indices = [index]
                current.width = size.width
                current.height = size.height
            } else {
                current.indices.append(index)
                current.width = needed
                current.height = max(current.height, size.height)
            }
        }
        if !current.indices.isEmpty { rows.append(current) }
        return rows
    }
}

// MARK: - LineOrColumn (L174, L170)

/// Views on one line where every one of them stands whole there, and one below the other where they don't fit.
///
/// It goes by room, not by device: an iPhone, a narrow iPad window and a large text size can each have too little. A row that
/// keeps its line without the room breaks its buttons' words every two or three letters.
///
/// **It isn't `ViewThatFits`,** which asks each view for its ideal width. In a form's row a button's `Label` answers with its
/// narrowest, 40 points for Check Integrity where its words take 150 (iOS 27.0 and 27.2), so the one line always seemed to
/// fit, and the words were crushed. Asked in endless room, as here, a button answers with its words' own width.
///
/// Version history:
///   1.0 — L174: the index's status and its two buttons (the owner's answer 852), as `StatusAndButtons` in `IndexHealthView.swift`
///   1.1 — L170: moved here, with two more ways to share the line, for a headnote's buttons and All Notes' two filters (the
///         owner's answer 860)
struct LineOrColumn: Layout {

    /// How the views share the line where they all fit on it.
    enum Line {
        /// The first is a status. It has what the others leave and may wrap there, and the others stand at the line's end.
        /// `clearance` is the least room between the two.
        case statusFirst(clearance: CGFloat)
        /// One after another from the line's start.
        case fromTheStart
        /// Each in the middle of a share of the line, as flexible frames stand in an `HStack`: equal shares, none wider than
        /// its own limit, and all of them together in the middle.
        case shares(upTo: [CGFloat])
    }

    /// How the views share the line.
    let line: Line
    /// Between two views on the line.
    let spacing: CGFloat
    /// Between two views one below the other.
    let rowSpacing: CGFloat

    /// A view's place in the row, and the room it was measured in. It's placed in that same room, so that it's drawn as it was
    /// measured: asked again in the width it answered with, a button whose words wrap can answer with a narrower one.
    private struct Place {
        let frame: CGRect
        let room: ProposedViewSize
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let frames = places(of: subviews, in: proposal.width).map(\.frame)
        return CGSize(width: max(proposal.width ?? 0, frames.map(\.maxX).max() ?? 0), height: frames.map(\.maxY).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (view, place) in zip(subviews, places(of: subviews, in: bounds.width)) {
            view.place(at: CGPoint(x: bounds.minX + place.frame.minX, y: bounds.minY + place.frame.minY), proposal: place.room)
        }
    }

    /// Where each view goes in `width`, from the row's own corner; in the width they take on one line where it's `nil`.
    private func places(of views: Subviews, in width: CGFloat?) -> [Place] {
        guard !views.isEmpty else { return [] }
        let endless = ProposedViewSize(width: .infinity, height: nil), gaps = spacing * CGFloat(views.count - 1)
        var rooms = views.map { _ in endless }, sizes = views.map { $0.sizeThatFits(endless) }, starts: [CGFloat] = []

        switch line {
        case .statusFirst(let clearance):
            let taken = sizes.dropFirst().map(\.width).reduce(clearance + max(0, gaps - spacing), +)
            let least = views[0].sizeThatFits(.unspecified).width + taken, width = width ?? least
            guard width >= least else { return column(of: views, in: width) }
            rooms[0] = ProposedViewSize(width: width - taken, height: nil)
            sizes[0] = views[0].sizeThatFits(rooms[0])
            var x = width - taken + clearance
            starts = [0] + sizes.dropFirst().map { size in defer { x += size.width + spacing }; return x }
        case .fromTheStart:
            let least = sizes.map(\.width).reduce(gaps, +)
            if let width, width < least { return column(of: views, in: width) }
            var x: CGFloat = 0
            starts = sizes.map { size in defer { x += size.width + spacing }; return x }
        case .shares(let limits):
            let width = width ?? sizes.map(\.width).reduce(gaps, +)
            let shares = Self.shares(of: width - gaps, upTo: views.indices.map { $0 < limits.count ? limits[$0] : .infinity },
                                     over: sizes.map(\.width))
            guard zip(sizes, shares).allSatisfy({ $0.width <= $1 }) else { return column(of: views, in: width) }
            var x = (width - shares.reduce(gaps, +)) / 2
            starts = zip(sizes, shares).map { size, share in defer { x += share + spacing }; return x + (share - size.width) / 2 }
        }

        let height = sizes.map(\.height).max() ?? 0
        return views.indices.map { index in
            let corner = CGPoint(x: starts[index], y: (height - sizes[index].height) / 2)
            return Place(frame: CGRect(origin: corner, size: sizes[index]), room: rooms[index])
        }
    }

    /// The views one below the other, each with the whole of `width`.
    private func column(of views: Subviews, in width: CGFloat) -> [Place] {
        let room = ProposedViewSize(width: width, height: nil)
        var y: CGFloat = 0
        return views.map { view in
            let size = view.sizeThatFits(room)
            defer { y += size.height + rowSpacing }
            return Place(frame: CGRect(origin: CGPoint(x: 0, y: y), size: size), room: room)
        }
    }

    /// `room` points in equal shares, none wider than its own limit, as an `HStack` shares its width among flexible frames: the
    /// one whose limit is the least over its own view's width goes first, and what it can't use is shared by the rest.
    private static func shares(of room: CGFloat, upTo limits: [CGFloat], over widths: [CGFloat]) -> [CGFloat] {
        var shares = limits, left = room
        for (place, index) in limits.indices.sorted(by: { limits[$0] - widths[$0] < limits[$1] - widths[$1] }).enumerated() {
            shares[index] = min(limits[index], left / CGFloat(limits.count - place))
            left -= shares[index]
        }
        return shares
    }
}

// MARK: - ButtonWords (L174)

/// The words of a button in a list's row, behind its icon.
///
/// At the accessibility text sizes the icon is part of the text. A list draws a `Label`'s icon into its first line by itself at
/// those sizes, and where the words wrap it leaves that line too little room: "Check" lost the end of its "k" on an iPhone.
///
/// Version history:
///   1.0 — L174: the index's two buttons, in `IndexHealthView.swift`
///   1.1 — L170: moved here, for a headnote's buttons, which have no label of their own for VoiceOver: it reads the words, and
///         not the icon's name before them
struct ButtonWords: View {

    /// What the button says.
    let title: String
    /// The icon's SF Symbol.
    let systemImage: String

    @Environment(\.dynamicTypeSize) private var textSize

    /// The words `title` behind the symbol `systemImage`, as a `Label` takes them.
    init(_ title: String, systemImage: String) {
        self.title = title
        self.systemImage = systemImage
    }

    var body: some View {
        if textSize.isAccessibilitySize {
            Text("\(Image(systemName: systemImage)) \(title)")
                .accessibilityLabel(title)
        } else {
            Label(title, systemImage: systemImage)
        }
    }
}
