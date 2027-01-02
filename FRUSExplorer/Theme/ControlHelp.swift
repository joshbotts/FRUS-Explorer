// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import SwiftUI
// `accessibilitySpeechAnnouncementPriority`, for `TransientToast.announcement(_:)`.
import Accessibility

// MARK: - ControlHelpModifier

/// Unified "what does this control do" affordances for icon-only controls,
/// driven by a single (label, detail) string pair per control.
///
/// SwiftUI's `help(_:)` renders a visible tooltip **only on macOS** — on iOS it
/// contributes nothing visual. This modifier fans the same strings out to every
/// surface each platform actually has:
///
/// | Surface | Platform | Source |
/// |---|---|---|
/// | VoiceOver name | all | `label` |
/// | Hover tooltip | macOS | `detail` |
/// | VoiceOver hint | iOS/iPadOS | `detail` |
/// | Large Content Viewer (long-press HUD at accessibility Dynamic Type sizes) | iOS/iPadOS | `label` + `systemImage` |
///
/// A pointer-hover tooltip for iPad (UIKit's `UIToolTipInteraction`) was
/// considered and deliberately omitted: SwiftUI's `help` doesn't bridge to it,
/// and an overlay view would have to win pointer hit-testing without stealing
/// touches — a fragile hack. TipKit popovers cover proactive discovery instead.
///
/// ## Toolbar rule (R-8) — this modifier is NOT enough on its own
/// The "VoiceOver name | all" row above is false for a **toolbar item that
/// collapses into the iPadOS navigation-bar overflow**. Measured on iPad
/// (iPadOS 26.5, `OverflowBarButtonItem` expanded): the overflow row is a UIKit
/// menu row whose accessible name is re-derived from the *content of the item's
/// `label:` closure* — a `Label`'s text if there is one, otherwise the image's
/// own accessibility name, which for `Image(systemName:)` is the **raw SF Symbol
/// string**. Modifiers applied outside the label closure — `accessibilityLabel`,
/// and therefore this one — decorate only the in-bar representation and are not
/// carried across. Overflow does not *drop* the name; it recomputes it, and
/// `.accessibilityLabel` loses to the label content even when both are present.
///
/// So for anything inside a `.toolbar`, write the name into the label closure:
///
/// ```swift
/// // ✅ announces "Analysis Tools" in the bar AND in the overflow
/// Menu { … } label: { Label(name, systemImage: "chart.bar.xaxis") }
///     .controlHelp(name, detail: …, systemImage: "chart.bar.xaxis")
///
/// // ❌ announces "chart.bar.xaxis" once the item overflows
/// Menu { … } label: { Image(systemName: "chart.bar.xaxis") }
///     .controlHelp(name, detail: …, systemImage: "chart.bar.xaxis")
/// ```
///
/// A bare `Label` still renders **icon-only** in the bar on both platforms, so
/// this costs nothing visually — do not add `.labelStyle(.iconOnly)`, which is
/// what strips the text the overflow needs. `ToolbarAccessibilityAuditTests`
/// enforces the rule across the source tree.
///
/// Version history:
///   1.0 — Session 162: initial implementation
///   1.1 — Wave R / R-8: documented the toolbar rule above. The modifier is
///          unchanged; what changed is the claim it makes — an icon-only toolbar
///          control needs its name in the label closure as well.
///   1.2 — 2026-09-30: #1483 — the examples name the graph's reset control "Reset view", the
///          text `graph.resetView.a11y` ships with.
///   1.3 — 2027-01-02 (row L217): `speaksWhetherOn(_:inABarAs:)`, for a button in a bar, where an iPhone and an iPad take a
///          button's name and nothing else. The hint set here isn't said there either
private struct ControlHelpModifier: ViewModifier {

    /// Short control name ("Reset view") — VoiceOver label and the Large
    /// Content Viewer title.
    let label: String
    /// One-sentence explanation — the macOS tooltip and iOS VoiceOver hint.
    let detail: String
    /// SF Symbol shown in the Large Content Viewer HUD, ideally matching the
    /// control's own icon. Optional; the HUD shows text alone without it.
    let systemImage: String?

    func body(content: Content) -> some View {
        #if os(macOS)
        content
            .accessibilityLabel(label)
            .help(detail)
        #else
        content
            .accessibilityLabel(label)
            .accessibilityHint(detail)
            .accessibilityShowsLargeContentViewer {
                if let systemImage {
                    Label(label, systemImage: systemImage)
                } else {
                    Text(label)
                }
            }
        #endif
    }
}

// MARK: - View + controlHelp

extension View {
    /// Applies the app's standard discoverability affordances for an icon-only
    /// control: VoiceOver label everywhere, a hover tooltip on macOS, and a
    /// VoiceOver hint plus Large Content Viewer entry on iOS/iPadOS.
    ///
    /// Use this instead of separate `accessibilityLabel`/`help` calls on any
    /// button whose visible content is just an icon. Inside a `.toolbar` the
    /// label closure must *also* carry the name as a `Label` — see the toolbar
    /// rule on `ControlHelpModifier`; this modifier alone does not survive the
    /// iPadOS overflow.
    ///
    /// ```swift
    /// Button { vm.resetViewport() } label: {
    ///     Label(name, systemImage: "arrow.up.left.and.down.right.magnifyingglass")
    /// }
    /// .controlHelp(
    ///     String(localized: "graph.resetView.a11y", defaultValue: "Reset view"),
    ///     detail: String(localized: "graph.resetView.help",
    ///                    defaultValue: "Restore the graph’s pan and zoom to their original position"),
    ///     systemImage: "arrow.up.left.and.down.right.magnifyingglass"
    /// )
    /// ```
    ///
    /// - Parameters:
    ///   - label: Short control name; becomes the VoiceOver label and the
    ///     Large Content Viewer title.
    ///   - detail: One-sentence explanation; becomes the macOS tooltip and the
    ///     iOS VoiceOver hint.
    ///   - systemImage: SF Symbol for the Large Content Viewer HUD, ideally the
    ///     control's own icon.
    func controlHelp(_ label: String, detail: String, systemImage: String? = nil) -> some View {
        modifier(ControlHelpModifier(label: label, detail: detail, systemImage: systemImage))
    }
}

// MARK: - TransientToast

/// The transient toast's timing and what VoiceOver is told when one is shown (#1594).
///
/// The toast is the only sign of three results: an Archives Visit duplicated, an inquiry topic
/// re-seeded from the project, and documents added to a collection. Until #1594 nothing posted
/// an announcement for it, so a VoiceOver user heard nothing, and the toast was gone before it
/// could be found by touch; a reader who chose Duplicate and heard nothing could choose it again
/// and make a second copy.
///
/// **The announcement is posted late and at high priority, and neither was heard on a device.**
/// A toast is raised as a menu closes or a sheet is dismissed, which is when VoiceOver moves its
/// focus and speaks the element it lands on. An announcement posted at that moment at the default
/// priority can be dropped or cut off. So it waits ``announcementDelay`` and is posted at
/// `.high`, which interrupts what is being spoken and is not itself interrupted. Check both
/// values with VoiceOver on an iPhone and on the Mac before changing either.
///
/// Version history:
///   1.0 — 2026-10-09: #1594 — initial implementation
///   1.1 — 2026-12-31 (row L195): ``workingDelay``, for a line that says what the app is doing; a long line stays up for as
///          long as it takes to read (``duration(of:)``); and a margin at the sides (``sideMargin``)
enum TransientToast {

    /// How long a toast stays up at the least.
    static let duration: Duration = .seconds(2.6)

    /// How long a toast stays up: 0.3 seconds for each word, which is an easy reading pace, and never under ``duration``. Until
    /// row L195 every toast had 2.6 seconds, and the longest, of 15 words, was gone before it could be read.
    ///
    /// - Parameter message: The toast's text.
    /// - Returns: Its time on the screen.
    static func duration(of message: String) -> Duration {
        max(duration, .milliseconds(300 * message.split(whereSeparator: \.isWhitespace).count))
    }

    /// The space between a toast and each side of the view it stands on.
    static let sideMargin: CGFloat = 16

    /// How long something runs before the screen says that it does (`View.workingLine(_:)`). Most searches are done sooner,
    /// and a line that came and went under a closing menu would only flash.
    static let workingDelay: Duration = .seconds(0.4)

    /// How long after a toast appears its announcement is posted: long enough for a closing menu
    /// or sheet to have finished moving VoiceOver's focus.
    static let announcementDelay: Duration = .seconds(0.5)

    /// What VoiceOver is sent for a toast: its words, at high priority.
    ///
    /// - Parameter message: The toast's text.
    /// - Returns: The announcement.
    static func announcement(_ message: String) -> AttributedString {
        var announcement = AttributedString(message)
        announcement.accessibilitySpeechAnnouncementPriority = .high
        return announcement
    }
}

// MARK: - ToastPlate

/// The shape a line at the top of a view stands on: a toast's, and that of a line that says what the app is doing.
///
/// Its corners keep one roundness however many lines it holds, and it keeps a margin at each side (row L195). It was a capsule with
/// no margin, so a line that wrapped could touch both edges of an iPhone's screen, and at the largest text sizes its letters ran out
/// of the round ends. A line that fits looks as it did, since the corners' radius is half its height. Where a long line would be
/// taller than the screen, at the largest size on the smallest iPhone, its letters are made smaller until the whole of it shows.
private struct ToastPlate: ViewModifier {

    private static let shape = RoundedRectangle(cornerRadius: 20)

    func body(content: Content) -> some View {
        content
            .font(.callout.weight(.medium))
            .minimumScaleFactor(0.6)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(.regularMaterial, in: Self.shape)
            .overlay(Self.shape.strokeBorder(.quaternary))
            .shadow(radius: 8, y: 2)
            .padding(.horizontal, TransientToast.sideMargin)
            .padding(.top, 12)
            .transition(.move(edge: .top).combined(with: .opacity))
    }
}

// MARK: - TransientToastModifier

/// A brief confirmation toast pinned to the top of a view, auto-dismissing after 2.6 seconds, or longer for a longer line
/// (Composer redesign 5). Set `message` to a non-nil string to show it; it clears itself.
/// A plate with the material background so it reads over any content, announced to VoiceOver
/// (``TransientToast``; it said so from 2026-07-12 and posted nothing until #1594).
private struct TransientToastModifier: ViewModifier {
    @Binding var message: String?

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if let message {
                    Text(message)
                        .modifier(ToastPlate())
                        .accessibilityAddTraits(.isStaticText)
                        .task(id: message) {
                            // A second toast set while this one is up cancels this task. The
                            // sleeps used to be `try?`, so the cancelled task went on to clear
                            // the message, and with it the toast that had just replaced its own.
                            do {
                                try await Task.sleep(for: TransientToast.announcementDelay)
                                AccessibilityNotification.Announcement(TransientToast.announcement(message)).post()
                                try await Task.sleep(for: TransientToast.duration(of: message) - TransientToast.announcementDelay)
                            } catch {
                                return
                            }
                            withAnimation { self.message = nil }
                        }
                }
            }
            .animation(.spring(duration: 0.3), value: message)
    }
}

// MARK: - WorkingLineModifier

/// A line at the top of a view that says what the app is doing for as long as it does it, on the toast's plate (row L195). It
/// waits ``TransientToast/workingDelay`` before it's drawn, and VoiceOver is told once it is.
private struct WorkingLineModifier: ViewModifier {
    /// What the app is doing, or `nil`.
    let line: String?
    /// Whether it has been at it long enough to say so.
    @State private var isShown = false

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                ZStack {
                    if isShown, let line {
                        HStack(spacing: 8) {
                            ProgressView().controlSize(.small)
                            Text(line)
                        }
                        .accessibilityElement(children: .combine)
                        .modifier(ToastPlate())
                    }
                }
                .animation(.spring(duration: 0.3), value: isShown && line != nil)
            }
            .task(id: line) {
                isShown = false
                guard let line, (try? await Task.sleep(for: TransientToast.workingDelay)) != nil else { return }
                isShown = true
                AccessibilityNotification.Announcement(TransientToast.announcement(line)).post()
            }
    }
}

extension View {

    /// Says at the top of the view what the app is doing, for as long as `line` stands, where that takes longer than a moment.
    ///
    /// - Parameter line: What it's doing, or `nil` for nothing.
    func workingLine(_ line: String?) -> some View {
        modifier(WorkingLineModifier(line: line))
    }
}

public extension View {

    /// Shows a brief, auto-dismissing confirmation toast at the top of the view (Composer redesign
    /// 5). Bind a `@State String?`; set it to show, and it clears itself after a moment.
    func transientToast(_ message: Binding<String?>) -> some View {
        modifier(TransientToastModifier(message: message))
    }
}

// MARK: - MinimumHitShape (#1918, IPH-5)

/// A rectangle grown about its centre to at least `side` points each way, for a control's hit area (the review's
/// IPH-5).
///
/// A content shape may reach past the view's frame, so the hit area grows while the layout, the accessibility frame
/// and every capture stay as they were. A 44-point frame would grow the layout too: the actions bar's controls would
/// stop measuring their glyphs, which is what `SearchActionsBarFitTests` reads to know an accessibility size took
/// effect, and Search Tips' accessibility-size check of the bar would measure nothing.
///
/// Version history:
///   1.0 — #1918 (L18, IPH-5): initial implementation
struct MinimumHitShape: Shape {

    /// The least width and height the shape takes, in points.
    var side: CGFloat = 44

    /// The view's own rectangle, outset about its centre where it is narrower or shorter than ``side``.
    func path(in rect: CGRect) -> Path {
        let dx = max(0, (side - rect.width) / 2)
        let dy = max(0, (side - rect.height) / 2)
        return Path(rect.insetBy(dx: -dx, dy: -dy))
    }
}

/// The words by which a button that turns something on and off says which it is (L201, L217).
enum OnOrOff {

    /// "On" or "Off", as Search's *Checklist* and *Select* have said since #1576.
    static func word(_ isOn: Bool) -> String {
        isOn ? String(localized: "search.checklist.state.on", defaultValue: "On")
             : String(localized: "search.checklist.state.off", defaultValue: "Off")
    }

    /// A button's name and its state after it, "Toggle reference list, On", for a place that takes only a name.
    static func name(_ name: String, isOn: Bool) -> String {
        String(localized: "control.nameAndState", defaultValue: "\(name), \(word(isOn))")
    }
}

extension View {

    /// Tells VoiceOver whether a button that turns something on and off is on: "On" or "Off", after its name (L201, #2428). For
    /// a button that says so on the screen by its color alone. One in an iPhone's or an iPad's bar needs
    /// ``speaksWhetherOn(_:inABarAs:)``, since a value doesn't arrive there.
    ///
    /// - Parameter isOn: Whether what the button turns on is on.
    /// - Returns: The button, with its state as its accessibility value.
    func speaksWhetherOn(_ isOn: Bool) -> some View {
        accessibilityValue(OnOrOff.word(isOn))
    }

    /// The same, for a button in a bar (L217). The bar of an iPhone or an iPad draws a button of UIKit's own for each one it's
    /// given, and that one takes the name and leaves behind the rest of what VoiceOver would say: the value, the hint, and a trait's
    /// "Selected". So there the state comes after the name, where VoiceOver says the same words in the same order. A Mac's bar
    /// passes the value on. Measured on an iPhone 17 under iOS 27.0 and a 13-inch iPad under 27.2, on January 2, 2027, with one
    /// button told in several ways.
    ///
    /// - Parameters:
    ///   - isOn: Whether what the button turns on is on.
    ///   - name: The button's name, as ``controlHelp(_:detail:systemImage:)`` has it. This goes after that one, and takes its place.
    /// - Returns: The button, which says its state wherever it's drawn.
    @ViewBuilder
    func speaksWhetherOn(_ isOn: Bool, inABarAs name: String) -> some View {
        #if os(iOS)
        accessibilityLabel(OnOrOff.name(name, isOn: isOn))
        #else
        speaksWhetherOn(isOn)
        #endif
    }

    /// Grows this control's hit area to at least `side` points each way without moving anything (IPH-5): Apple's
    /// 44 × 44 pt on iPhone and iPad (`MinimumHitShape`). Nothing on the Mac, whose pointer is not a fingertip and
    /// where a click beside a control belongs to whatever is there.
    ///
    /// Apply it to the label of a button with the plain style, whose content shape is its hit area, and which SwiftUI then reports as
    /// the button's frame. A button of iOS's own style takes no notice of its label's (L201, on the Research rail's ⓘ), nor does a
    /// borderless or a bordered one (L217: six styles, each with real touches, on an iPhone 17 under iOS 27.0), and a menu's label
    /// takes none. Those stand in front of a hidden twin of 44 points (``hitTwin(disabled:action:)``, and `SearchView.menuHitTwin`).
    /// `HitShapeSourceTests` holds the app to it.
    ///
    /// - Parameter side: The least width and height, in points.
    /// - Returns: The view, with its content shape grown on iOS.
    @ViewBuilder
    func minimumHitTarget(_ side: CGFloat = 44) -> some View {
        #if os(iOS)
        contentShape(MinimumHitShape(side: side))
        #else
        self
        #endif
    }

    /// Gives a small button 44 points to touch each way on iPhone and iPad, by a hidden one behind it that does the same (IPH-5; row
    /// L217). Nothing on the Mac, as ``minimumHitTarget(_:)`` has it.
    ///
    /// For a button of iOS's own style, a borderless or a bordered one, none of which takes notice of its label's content shape. iOS
    /// takes a touch a little off a button by itself, until something else is as near: on an iPhone 17 (iOS 27.0) a touch 14 points
    /// under the middle of a glyph of 15 opened the tile that began 9 points further down. In Search's bar nothing else is as near.
    /// There *Filter*, *Checklist* and a page's arrow took a touch 18 points under their middles without a twin too, so no test
    /// tells that one is gone (2027-01-02). The twin holds the 44 points whatever comes to stand beside the button.
    ///
    /// A style of the app's own would heed the shape. But the button's frame would then be the shape's, which UI suites read as the
    /// glyph's (`SearchActionsBarFitTests`, `SearchWithinResultsTests`).
    ///
    /// Apply it last, after the button's accessibility modifiers: a twin inside the button's element makes the element 44 points.
    ///
    /// - Parameters:
    ///   - disabled: Whether the button is off.
    ///   - action: What the button does.
    /// - Returns: The button, in front of its twin on iOS.
    @ViewBuilder
    func hitTwin(disabled: Bool = false, action: @escaping () -> Void) -> some View {
        #if os(iOS)
        background {
            Button(action: action) {
                Color.clear
                    .frame(minWidth: 44, maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(disabled)
            .accessibilityHidden(true)
        }
        #else
        self
        #endif
    }
}
