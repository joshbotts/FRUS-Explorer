// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI

// MARK: - TwoLineNavTitleView

/// A navigation-bar principal title that wraps to two lines, doubling the usable title
/// space over the system inline title (one tail-truncated line).
///
/// FRUS volume and compilation titles begin with the constant boilerplate
/// "Foreign Relations of the United States, …", so a single inline line often shows only
/// the boilerplate and truncates the distinctive tail. Rendered as a two-line principal
/// `ToolbarItem`, the example titles fit almost entirely. Paragraph-length 19th-century
/// titles still cannot fit any navigation bar — the complete value stays available in the
/// in-content title header (which scrolls) and, for VoiceOver, in this view's
/// `accessibilityLabel`, which always carries the full untruncated string.
///
/// ## What it draws (L150)
/// A screen may pass `drawnTitle`, shorter words to draw in place of `title`: a volume's page passes its title
/// without the series' name (`VolumeBarTitle`). VoiceOver reads `title` whole either way.
///
/// ## A third line (L165, #2318, the owner's answer 733)
/// A screen may pass `titleLines`, the most lines its title may take. A volume's page passes three in a narrow iPad
/// window, whose bar leaves the title less room than an iPhone's (`VolumeBarTitle.titleLines(isPad:isRegularWidth:)`).
///
/// Mirrors the existing principal-toolbar precedent in `ArchivalNeighborsSheet`.
///
/// ## The parent line (UI review F-17)
/// A compilation screen shows the compilation's title and, on regular-width iPad, nothing that
/// names the volume it belongs to: `breadcrumbBarIfAppropriate` returns `EmptyView()` there
/// because a pinned top inset composites under the floating tab bar (#238), and the Back button
/// carries one ancestor at most. `parent` restores that one level in a container the tab bar
/// cannot occlude — the principal item itself.
///
/// It is **one** level, not a path, and that is deliberate. The review asked for the full
/// breadcrumb back; a navigation bar is not a breadcrumb container, and the level that actually
/// loses its ancestor is the compilation. Measured against the shipped hierarchy: the volume
/// screen's own title already names its series and period, and the document screen has never had
/// a breadcrumb on any platform (Session 121).
///
/// Version history:
///   1.0 — Session 1 / #237: initial implementation
///   1.1 — CW-10 (UI review F-17): optional `parent` line, following `ArchivalNeighborsSheet`'s
///         stacked principal item
///   1.2 — L136 (#2261): the title asks for the height of its lines, which iOS 27's bar held to one
///   1.3 — L150 (answers 614 and 635): `drawnTitle`, words drawn in place of the title, which VoiceOver reads whole
///   1.4 — L165 (#2318, answer 733): `titleLines`, the most lines the title may take, two unless a screen says
///         otherwise
struct TwoLineNavTitleView: View {
    /// The complete title: drawn unless `drawnTitle` stands in for it, and read whole by VoiceOver.
    let title: String

    /// The one ancestor worth naming — today the volume a compilation sits in — or `nil` for a
    /// screen whose own title already places it.
    var parent: String?

    /// The words drawn in place of `title`, or `nil` to draw `title` itself (L150). VoiceOver reads `title`.
    var drawnTitle: String?

    /// The most lines the title may take where no `parent` rides below it: #237's two, unless a screen says otherwise
    /// (L165, #2318).
    var titleLines = 2

    var body: some View {
        VStack(spacing: 1) {
            Text(drawnTitle ?? title)
                .font(.subheadline.weight(.semibold))
                // One line when a parent rides below: two lines of subheadline plus a caption
                // overflows an inline navigation bar, and the full title is in the content header
                // either way. Without a parent the title may take `titleLines`: #237's two, or a volume's
                // three in a narrow iPad window (L165).
                .lineLimit(parent == nil ? titleLines : 1)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.8)
                // #2261: the height its lines need. Under iOS 27 the bar offers a principal item about
                // one line's height and draws the height the item takes, and a line limit is a ceiling,
                // not a request: without this a volume's title took one line, *Foreign Relations of the
                // United States, 19…* on an iPhone 17 (`VolumeBarTitleTests`).
                .fixedSize(horizontal: false, vertical: true)
            if let parent {
                Text(parent)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
        }
        // VoiceOver reads the complete title, not the visually truncated lines or the shorter
        // words `drawnTitle` draws (L150) — and reads the two lines as ONE header rather than as
        // two unrelated labels, which is what the container would otherwise announce.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.accessibilityLabel(title: title, parent: parent))
        .accessibilityAddTraits(.isHeader)
    }

    /// The spoken form: the title, then the ancestor that places it.
    ///
    /// Separate and `static` so it can be tested without standing up a navigation bar — the
    /// string a VoiceOver reader hears is the whole point of the parent line for them, and a
    /// label assembled inline in `body` is unreachable from a test.
    ///
    /// - Parameters:
    ///   - title: The screen's own title, in full.
    ///   - parent: The ancestor's short name, or `nil`.
    /// - Returns: The accessibility label.
    static func accessibilityLabel(title: String, parent: String?) -> String {
        guard let parent, !parent.isEmpty else { return title }
        return String(format: String(localized: "nav.title.withParent %@ %@",
                                     defaultValue: "%1$@, in %2$@"),
                      title, parent)
    }
}

// MARK: - VolumeBarTitle

/// What a volume's page draws in its navigation bar, on an iPhone and on an iPad at every width: the volume's title
/// without the series' name, which no volume differs by (L150, the owner's answers 614, 634, 635 and 636). On an
/// iPhone 17 the bar's title view is 258 points wide: of the 553 titles drawn whole, 5 fit its two lines whole and
/// 407 ran out; of the words drawn here, 396 fit whole and 106 run out, among them the 79 titles drawn whole. In an
/// iPad window at its least width the view is 175 points, where no whole title fit, and 220 of these words fit on two
/// lines and 394 on the three the bar gives them there (`titleLines(isPad:isRegularWidth:)`, L165). VoiceOver still
/// reads the whole title (`TwoLineNavTitleView.title`), and the page's heading prints it.
///
/// The volume's crumb in Browse's breadcrumb bar draws the same words (`breadcrumbDrawnLabel`, in
/// `BrowserBreadcrumbBar.swift`; the owner's answer 649), in one line of 220 points at 12 points, which the series'
/// name alone fills. With the whole titles the 553 crumbs drew four different strings; with these words they draw
/// 437, and 139 crumbs are whole.
///
/// `openings` is the rule, in one place. The titles before 1870, under other names, begin with none of them and are
/// drawn whole.
///
/// Version history:
///   1.0 — L150 (answers 614, 634, 635 and 636): initial implementation
///   1.1 — L150 (answer 649): the volume's crumb draws the same words
///   1.2 — L165 (#2318, answer 733): `titleLines(isPad:isRegularWidth:)`, a third line in a narrow iPad window
enum VolumeBarTitle {
    /// The openings the bar weighs, each with whether it leaves the opening off. Of those a title begins with, the
    /// longest decides, and a title that begins with none is drawn whole.
    static let openings: [(text: String, isLeftOff: Bool)] = [
        // The series' name since 1932 (answer 614): *1961–1963, Volume VI, Kennedy-Khrushchev Exchanges*.
        ("Foreign Relations of the United States, ", true),
        // With *Diplomatic Papers* after it, on the volumes of 1932 to 1945 (answer 634): *1932, General, Volume I*.
        ("Foreign Relations of the United States, Diplomatic Papers, ", true),
        // The name of 1870 to 1931, where a year or a topic follows it (answer 636): *1914, Supplement, The World
        // War*, *The Paris Peace Conference, 1919, Volume I*.
        ("Papers Relating to the Foreign Relations of the United States, ", true),
        // Not where the words after it say how the papers reached Congress, which read oddly alone: *Transmitted to
        // Congress with the Annual Message of the President, December 5, 1870*.
        ("Papers Relating to the Foreign Relations of the United States, Transmitted ", false),
        ("Papers Relating to the Foreign Relations of the United States, With ", false),
        ("Papers Relating to the Foreign Relations of the United States, For the Year ", false),
    ]

    /// The words the bar draws for a volume titled `title`: the title without the opening `openings` leaves off. The
    /// title is drawn whole where no opening is left off, or where the words left would not begin with a capital or a
    /// digit, which no title in the catalogue does.
    ///
    /// - Parameter title: The volume's whole title, as its page names it (`VolumeManifestEntry.displayTitle`).
    /// - Returns: The words to draw.
    static func drawnTitle(for title: String) -> String {
        guard let opening = openings.filter({ title.hasPrefix($0.text) })
            .max(by: { $0.text.count < $1.text.count }), opening.isLeftOff else { return title }
        let rest = title.dropFirst(opening.text.count)
        guard let first = rest.first, first.isUppercase || first.isNumber else { return title }
        return String(rest)
    }

    /// The most lines the bar gives a volume's title (L165, #2318, the owner's answer 733): three in an iPad window
    /// narrow enough to put the tabs at the bottom, and two everywhere else.
    ///
    /// An iPhone 17's bar leaves the title 258 points. An iPad window at its least width, 375 points, leaves it 175,
    /// since the window's own buttons share the bar there: on two lines 248 of the 553 titles are cut, and on three
    /// 115. Once the tabs move to the top the bar leaves it about 500 points or more, where two lines cut 16 at most.
    /// A title that fits on two lines takes two.
    ///
    /// - Parameters:
    ///   - isPad: Whether the device is an iPad.
    ///   - isRegularWidth: Whether the window's width is regular, which puts the tabs at the top.
    /// - Returns: The most lines the title may take (`TwoLineNavTitleView.titleLines`).
    static func titleLines(isPad: Bool, isRegularWidth: Bool) -> Int {
        isPad && !isRegularWidth ? 3 : 2
    }
}
