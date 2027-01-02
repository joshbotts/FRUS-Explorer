// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - ConfidenceChip

/// A capsule chip stating how confident an archival resolution is — "Likely" or "Possible".
///
/// The **word is the signal**; the tint only reinforces it, so nothing is lost to a
/// color-blind user and VoiceOver reads the confidence without help. That is why this chip
/// carries an explicit accessibility label rather than relying on the bare text.
///
/// Introduced by the pre-1906 country-series section (Phase 2), where a document with no
/// source note is classified from its dateline and both candidates are shown. It was
/// duplicated verbatim in `SourceExplorerView` and `MacSourceExplorerView`; #375's curated
/// lot outcomes needed the same grammar, and a third copy is how the two Source Explorer
/// views drift apart (`project_dual_settings_views`). One chip, two call sites each.
///
/// Version history:
///   1.0 — Session 2026-08-03: extracted from the two Source Explorer views for #375 (N-3)
///   1.1 — 2026-12-23 (row L175, the owner's answer 821): stands in a `ChipHeading` with the title it qualifies
struct ConfidenceChip: View {

    /// How confident the resolution is.
    let confidence: CentralFilesConfidence

    var body: some View {
        Text(confidence.label)
            .font(.caption2)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(confidence == .high ? Color.green.opacity(0.18)
                                            : Color.orange.opacity(0.18),
                        in: Capsule())
            .accessibilityLabel(String(format: String(
                localized: "confidence.chip.accessibility %@",
                defaultValue: "Confidence: %@"), confidence.label))
    }
}

// MARK: - CountryRollLink

/// One roll of a country's series, as both Source Explorer views list it: a link by its title in the NARA Catalog, with the days
/// that it covers under it where the title misprints a year (`SourceExplorerCopy.misprintedRollTitle(_:locale:)`) or isn't there
/// (`SourceExplorerCopy.untitledRoll(_:locale:)`).
///
/// Each view drew its own link until row L187. The two are hand-kept twins, and a line added to one has been missed in the other.
///
/// It's as tall as its words need, however little height it's offered, as `ChipHeading` is. With the line under it, a title gave way when
/// its row shared out the height: at the largest text size "Aug. 24-Nov. 20, 1661" was cut at "Aug. 24-…".
///
/// Version history:
///   1.0 — 2026-12-28 (row L187): initial implementation
///   1.1 — 2026-12-31 (row L214, the owner's answer 1106): a roll that the Catalog gives no title
struct CountryRollLink: View {

    /// The roll.
    let roll: CountryRoll

    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Button {
                if let url = URL(string: roll.catalogURL) { openURL(url) }
            } label: {
                Label(SourceExplorerCopy.rollName(roll), systemImage: "film")
            }
            #if os(macOS)
            .buttonStyle(.link)
            #endif
            if let note = SourceExplorerCopy.misprintedRollTitle(roll) ?? SourceExplorerCopy.untitledRoll(roll) {
                Text(note)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .takesItsOwnTouches()
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - ChipHeading

/// A title with the chips that qualify it, each with the room its words need.
///
/// They shared one line whatever the text size (found by row L163), and a line's width goes to every view in it. So at the third
/// accessibility size, on an iPhone 17, the series heading of a letter from before 1906 read "Dipl / oma / tic / Des / patc / hes"
/// beside three chips of one to three letters a line. About 34,700 documents have that heading.
///
/// - At an accessibility text size the title has a line of its own, and so has each chip under it, as `WhyRelatedChips` does (L165).
/// - At any other size they share a line, and the title wraps beside its chip.
/// - Where the title is a short name with several chips (`chipsWrap`), a chip that doesn't fit goes on the next line, whatever the size.
/// - It's as tall as its words need, however little height it's offered. A stack offers each of its views an equal share, so in a scan's
///   row at the largest size, whose links are tall, "763.72/3101-3300" was cut at "763.72/3101…" with room to spare under it.
///
/// Version history:
///   1.0 — 2026-12-23 (row L175, the owner's answer 821): initial implementation, for the six such headings of each Source Explorer
struct ChipHeading<Title: View, Chips: View>: View {

    /// Whether a chip that doesn't fit beside the title goes on the next line. Only for a title that fits on one line itself:
    /// `FlowLayout` gives each view the width of its words on one line.
    private let chipsWrap: Bool
    private let title: Title
    private let chips: Chips

    /// The reader's text size.
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Creates a heading.
    ///
    /// - Parameters:
    ///   - chipsWrap: Whether the title is a short name whose chips may go on the next line.
    ///   - title: The title, with its own font.
    ///   - chips: The chips, in the order they're read. None is drawn as a title alone.
    init(chipsWrap: Bool = false, @ViewBuilder title: () -> Title, @ViewBuilder chips: () -> Chips) {
        self.chipsWrap = chipsWrap
        self.title = title()
        self.chips = chips()
    }

    /// How a heading is laid out.
    enum Arrangement: Equatable {
        /// The title and its chips on one line.
        case beside
        /// On one line while they fit, and then on the next.
        case flowing
        /// Each on a line of its own.
        case stacked
    }

    /// The arrangement for a text size.
    ///
    /// - Parameters:
    ///   - size: The reader's text size.
    ///   - chipsWrap: Whether the title is a short name whose chips may go on the next line.
    static func arrangement(at size: DynamicTypeSize, chipsWrap: Bool) -> Arrangement {
        size.isAccessibilitySize ? .stacked : chipsWrap ? .flowing : .beside
    }

    var body: some View {
        let layout = switch Self.arrangement(at: dynamicTypeSize, chipsWrap: chipsWrap) {
        case .beside: AnyLayout(HStackLayout(spacing: 6))
        case .flowing: AnyLayout(FlowLayout(spacing: 6))
        case .stacked: AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
        }
        layout {
            title
            chips
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}
