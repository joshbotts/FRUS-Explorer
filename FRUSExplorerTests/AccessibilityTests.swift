// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Testing
import Foundation
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif
@testable import FRUSExplorer

// MARK: - AccessibilityTests

// MARK: VoiceOverLabelTest

struct VoiceOverLabelTests {

    /// The state comes after the name, as VoiceOver would say a name and its value (L217).
    @Test("A button in a bar says its name, and then On or Off")
    func aBarsButtonSaysItsState() {
        #expect(OnOrOff.name("Toggle reference list", isOn: true) == "Toggle reference list, On")
        #expect(OnOrOff.name("Toggle reference list", isOn: false) == "Toggle reference list, Off")
    }

    @Test("VoiceOverLabelTest: DisplayNode accessibilityLabel is non-empty for all node kinds")
    func displayNodeLabelsNonEmpty() {
        let central  = DisplayNode(id: "vol1/d1", kind: .central, metadata: nil, isDownloaded: true)
        let inbound  = DisplayNode(id: "vol1/d2", kind: .inbound, metadata: nil, isDownloaded: true)
        let outbound = DisplayNode(id: "vol1/d3", kind: .outbound, metadata: nil, isDownloaded: false)
        let citing   = DisplayNode(id: "volume/inbound/vol2", kind: .group(DisplayGroup(relation: .inbound, basis: .volume("vol2"), members: [inbound])),
                                   metadata: nil, isDownloaded: true)
        let cited    = DisplayNode(id: "years/outbound/1951", kind: .group(DisplayGroup(relation: .outbound, basis: .years("1951"), members: [outbound])),
                                   metadata: nil, isDownloaded: true)

        for node in [central, inbound, outbound, citing, cited] {
            #expect(!node.accessibilityLabel.isEmpty,
                    "Expected non-empty label for node kind \(node.kind)")
        }
    }

    @Test("VoiceOverLabelTest: DisplayNode label includes document header when metadata is present")
    func displayNodeLabelIncludesHeader() {
        let meta = CrossReferenceNodeMetadata(
            documentId: "d1", volumeId: "vol1",
            documentNumber: "1", header: "Meeting of the NSC",
            dateline: "Washington, January 15, 1963"
        )
        let node = DisplayNode(id: "vol1/d1", kind: .inbound, metadata: meta, isDownloaded: true)
        #expect(node.accessibilityLabel.contains("Meeting of the NSC"))
    }
}

// MARK: TapTargetTest

/// Tap targets, measured against the values the views actually use.
///
/// **Both tests here used to be tautologies.** One asserted `48 >= 44` and the other `24 > 18`,
/// from four literals the test typed for itself — neither read a line of the app, and both would
/// have stayed green while the graph shrank its nodes to a point. The constants now live in
/// `FRUSTheme` and the radii come from the view model's own rule, so the assertions have something
/// to fail against.
struct TapTargetTests {

    @Test("Every tap-target constant meets the 44pt minimum")
    func tapTargetConstantsMeetTheMinimum() {
        #expect(FRUSTheme.minimumTapTarget == 44, "the iOS floor is 44pt")

        var checked = 0
        for (name, size) in [("graphNodeHitAreaDiameter", FRUSTheme.graphNodeHitAreaDiameter),
                             ("documentEdgeTapZoneWidth", FRUSTheme.documentEdgeTapZoneWidth)] {
            #expect(size >= FRUSTheme.minimumTapTarget,
                    "FRUSTheme.\(name) is \(size)pt, below the \(FRUSTheme.minimumTapTarget)pt minimum")
            checked += 1
        }
        #expect(checked == 2, "the tap-target sweep ran over \(checked) constants")
    }

    /// The central document reads as the centre because it is drawn largest — so the rule that
    /// sizes nodes has to keep it that way as the others grow.
    ///
    /// **Driven through the pure rule, not through the view model, and that is the whole point.**
    /// A document node's radius climbs with its corpus-wide connection count, and those counts
    /// arrive asynchronously, after the graph — so a test that asked the view model
    /// saw every document at 15pt and never reached the cap. Measured before the rule was hoisted:
    /// raising that cap from 22 to 30, above the central node's fixed 24, passed unnoticed.
    ///
    /// **The invariant is not "central is biggest", and asserting that would be wrong.** A group of
    /// dates climbs to a cap of exactly 24, which is the central radius, so one of
    /// sixteen or more documents **ties** it. The tie is asserted rather than avoided: if either
    /// number moves, this test names which. And a group of farther documents outgrows it, to 28, as in the
    /// pictures the owner chose (row L190, answer 1014): it can stand for hundreds.
    @Test("The central node is drawn larger than every document, at any connection count")
    func centralNodeIsLargest() {
        typealias Graph = CrossReferenceGraphViewModel
        let central = Graph.radius(for: .central, connectionCount: 1)

        // Document-shaped nodes, swept across the whole range the rule can produce — including
        // counts far past the point where the cap binds, which is where the centre is at risk.
        var checked = 0
        for kind in [DisplayNode.Kind.inbound, .outbound, .extended,
                     .unit(collectionId: "c1", name: "Lot 62 D 1"),
                     .centralFileClass(key: "763.72", gloss: nil)] {
            for count in [1, 2, 10, 100, 10_000, 1_000_000] {
                let r = Graph.radius(for: kind, connectionCount: count)
                #expect(r < central,
                        "a \(kind) node at \(count) connections is \(r)pt, not under the central \(central)pt")
                checked += 1
            }
        }
        #expect(checked == 30, "the document sweep ran over \(checked) (kind, count) pairs")

        // A count below the floor must not underflow the rule.
        #expect(Graph.radius(for: .inbound, connectionCount: 0) >= 12)

        func group(_ relation: DisplayGroup.Relation, _ basis: DisplayGroup.Basis, of count: Int) -> CGFloat {
            let members = (0..<count).map { DisplayNode(id: "v/d\($0)", kind: .extended, metadata: nil, isDownloaded: true) }
            return Graph.radius(for: .group(DisplayGroup(relation: relation, basis: basis, members: members)), connectionCount: 1)
        }
        // Groups of direct references — strictly smaller, and unmoved by what they hold.
        #expect(group(.inbound, .volume("v2"), of: 3) < central)
        #expect(group(.outbound, .years("1951"), of: 300) < central)

        // Groups of dates — never larger, and equal once they hold sixteen documents.
        #expect(group(.inbound, .dates("Jun 1967"), of: 2) < central)
        #expect(group(.extended, .dates("Jun 1967"), of: 15) < central)
        #expect(group(.extended, .dates("Jun 1967"), of: 16) == central, "the tie is reached at sixteen members")
        #expect(group(.inbound, .dates("Jun 1967"), of: 999) == central, "the cap of a group of dates and the central radius diverged")

        // Groups of farther documents — the more they hold the larger, to 28.
        let farther = [2, 10, 40, 400].map { group(.extended, .volume("v2"), of: $0) }
        #expect(farther == farther.sorted() && Set(farther).count == 4 && farther[3] == 28, "\(farther)")
    }

}

// MARK: ColorIndependenceTest

/// Where a hue carries meaning, something that is not a hue carries it too.
///
/// **This suite is a replacement, and the thing it replaced is the argument for it.** Its single
/// test was titled "all TagCategory cases have distinct background color mapping" and its body
/// asserted that `[.people, .places, .topics]` has three distinct raw values — true of any
/// three-case enum, and unable to fail for any reason to do with colour. It named
/// `DocumentTagChip.tagBackground`, which mapped people→blue, places→green, topics→orange.
///
/// **That function was deleted on 2026-06-04 (`844680fb`, "Remove subject tag UI"), and the test
/// stayed green for three months.** A test that had actually called `tagBackground` would have
/// been a compile error the day the subject-tag UI came out. That is the cost of the vacuous form,
/// and it is why every assertion below drives a value the app itself renders.
///
/// The app has **no category-to-colour mapping at all** any more, so what is checked here is the
/// channel that replaced it: the words.
///
/// **This suite is not the app's only colour-independence guard, and should not grow into it.**
/// `ProvenanceChip`'s three channels are pinned by ``ProvenanceChipTests``, and the semantic map's
/// era ramp by `SemanticMapRegionTests` — `noTwoErasCollide` measures all-pairs OKLab separation
/// against a 0.18 floor, and `eraLightnessIsMonotonic` pins the ramp's lightness order, which is
/// what lets that lens read early-to-late in greyscale. Each guarantee is tested where it lives;
/// a second copy here would be a second thing to drift.
///
/// Version history:
///   1.0 — replaces the vacuous `tagCategoryColorsAreDistinct`
struct ColorIndependenceTests {

    /// Subject categories are told apart by their names, which is the whole of how they are told
    /// apart — the Subjects browser heads a `Section` with each one.
    @Test("Tag categories are distinguished by name, and every name differs")
    func tagCategoriesAreDistinguishedByName() {
        var names: [String] = []
        for category in TagCategory.allCases {
            let name = category.displayName
            #expect(!name.isEmpty, "TagCategory.\(category) has no display name")
            names.append(name)
        }
        #expect(names.count == 3, "the category sweep ran over \(names.count) categories")
        #expect(Set(names).count == names.count,
                "two categories share a display name, so nothing tells them apart: \(names)")
    }

    /// `ConfidenceChip` tints itself green or orange, and the tint is decoration: the chip's own
    /// doc comment says "the **word** is the signal". These are those words.
    @Test("Archival confidence is spoken as a word, and the words differ")
    func confidenceIsSpokenAsAWord() {
        var labels: [String] = []
        for confidence in CentralFilesConfidence.allCases {
            let label = confidence.label
            #expect(!label.isEmpty, "CentralFilesConfidence.\(confidence) has no label")
            labels.append(label)
        }
        #expect(labels.count == 2, "the confidence sweep ran over \(labels.count) cases")
        #expect(Set(labels).count == labels.count,
                "both confidence levels read the same, leaving only the tint: \(labels)")
    }
}

// MARK: - WarningColorContrastTests (#2260)

#if canImport(UIKit)
/// The color the app draws a warning in reads at 4.5:1 or more on every background the system draws, in both
/// appearances and at both contrasts (#2260).
///
/// ## The defect it stops
/// Every warning was drawn in the system's orange, which in light appearance is #FF8D28 on iOS 27.0 and macOS 27.3:
/// 2.31:1 on white and 2.07:1 on the gray around a grouped list, under the 4.5:1 WCAG 2.2 asks of text (1.4.3,
/// Contrast (Minimum)). A warning is a caption, so the 3:1 for large text never applies to its words.
///
/// ## What it measures
/// ``FRUSTheme/warningPlatformColor``, resolved by UIKit for each appearance and contrast, against each of the six
/// system backgrounds resolved for the same appearance and contrast, at both interface levels (in dark appearance a
/// sheet's rows are elevated). The Mac draws its warnings on backgrounds of its own, measured on macOS 27.3 and listed
/// in ``macBackgrounds``, and they are measured against the same colors: the Mac's system orange measured the same as
/// the iPhone's, and the theme gives both platforms the same values. ``FRUSTheme/warningText``, the color a view draws
/// with, resolves to the platform color's values in each appearance (``swiftUIDrawsWhatIsMeasured()``), so the views
/// draw what is measured. A warning's icon also sits on the pale orange of a warning banner, where WCAG asks 3:1 of a
/// graphic that carries meaning (1.4.11, Non-text Contrast).
///
/// ## Where it can fail
/// It measures colors, not views: `SystemOrangeAuditTests` holds the views to the theme's color. A warning drawn over
/// an image or a map is outside both, and the scan's allow list names the one such place, Series Maps' *undated*
/// label, with its measure.
///
/// Version history:
///   1.0 — L140 (#2260): initial implementation
@Suite("The warning color reads at 4.5:1 on every background (#2260)")
@MainActor
struct WarningColorContrastTests {

    /// One appearance and contrast the system draws in.
    struct Setting: Sendable, CustomTestStringConvertible {
        /// Light or dark appearance.
        let style: UIUserInterfaceStyle
        /// Normal contrast, or Increase Contrast.
        let contrast: UIAccessibilityContrast

        /// How the setting reads in a test's name.
        var testDescription: String {
            "\(style == .dark ? "dark" : "light"), \(contrast == .high ? "Increase Contrast" : "normal contrast")"
        }

        /// Every setting: light and dark, each at normal contrast and with Increase Contrast.
        static let all: [Setting] = [UIUserInterfaceStyle.light, .dark].flatMap { style in
            [UIAccessibilityContrast.normal, .high].map { Setting(style: style, contrast: $0) }
        }
    }

    /// The traits of `setting` at `level`. `UIMutableTraits` is the main actor's, so this is too.
    static func traits(_ setting: Setting, level: UIUserInterfaceLevel) -> UITraitCollection {
        UITraitCollection { traits in
            traits.userInterfaceStyle = setting.style
            traits.accessibilityContrast = setting.contrast
            traits.userInterfaceLevel = level
        }
    }

    /// The six backgrounds UIKit draws content on, by name.
    static let backgrounds: [(name: String, color: UIColor)] = [
        ("systemBackground", .systemBackground),
        ("secondarySystemBackground", .secondarySystemBackground),
        ("tertiarySystemBackground", .tertiarySystemBackground),
        ("systemGroupedBackground", .systemGroupedBackground),
        ("secondarySystemGroupedBackground", .secondarySystemGroupedBackground),
        ("tertiarySystemGroupedBackground", .tertiarySystemGroupedBackground),
    ]

    /// The backgrounds the Mac draws a warning on, as macOS 27.3 resolved them in sRGB on 2026-12-18 (L140): a
    /// window, a list, an inspector and a text view (`windowBackgroundColor`, `controlBackgroundColor`,
    /// `textBackgroundColor`); the gray behind a page (`underPageBackgroundColor`); and a list's alternating row
    /// (`alternatingContentBackgroundColors`, in dark white at 5% over the list's own background).
    static let macBackgrounds: [(name: String, style: UIUserInterfaceStyle, hex: UInt32)] = [
        ("a window, a list or an inspector", .light, 0xFFFFFF),
        ("the gray behind a page", .light, 0xF6F6F6),
        ("a list's alternating row", .light, 0xF4F5F5),
        ("a window, a list or an inspector", .dark, 0x1E1E1E),
        ("the gray behind a page", .dark, 0x282828),
        ("a list's alternating row", .dark, 0x292929),
    ]

    /// The opacities of the pale orange under the app's warning banners: 8% (Search, the document's change banner,
    /// the cross-reference graph) and 12% (the Mac's interrupted search, a scope's banner row).
    static let washOpacities: [CGFloat] = [0.08, 0.12]

    /// The sRGB components of `color`, resolved.
    static func components(_ color: UIColor) -> (red: Double, green: Double, blue: Double, alpha: Double) {
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return (Double(red), Double(green), Double(blue), Double(alpha))
    }

    /// WCAG 2.2's relative luminance of an sRGB color.
    static func luminance(red: Double, green: Double, blue: Double) -> Double {
        func linear(_ channel: Double) -> Double {
            channel <= 0.04045 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    /// WCAG 2.2's contrast ratio between two opaque sRGB colors.
    static func contrast(_ first: (red: Double, green: Double, blue: Double),
                         _ second: (red: Double, green: Double, blue: Double)) -> Double {
        let one = luminance(red: first.red, green: first.green, blue: first.blue)
        let two = luminance(red: second.red, green: second.green, blue: second.blue)
        return (max(one, two) + 0.05) / (min(one, two) + 0.05)
    }

    /// An sRGB color as `#RRGGBB`.
    static func hex(_ color: (red: Double, green: Double, blue: Double)) -> String {
        String(format: "#%02X%02X%02X", Int((color.red * 255).rounded()), Int((color.green * 255).rounded()),
               Int((color.blue * 255).rounded()))
    }

    /// `hex` as sRGB components.
    static func color(_ hex: UInt32) -> (red: Double, green: Double, blue: Double) {
        (Double((hex >> 16) & 0xFF) / 255, Double((hex >> 8) & 0xFF) / 255, Double(hex & 0xFF) / 255)
    }

    /// The warning color in `setting` at `level`, resolved.
    static func warning(_ setting: Setting, level: UIUserInterfaceLevel = .base)
        -> (red: Double, green: Double, blue: Double) {
        let resolved = components(FRUSTheme.warningPlatformColor.resolvedColor(with: traits(setting, level: level)))
        return (resolved.red, resolved.green, resolved.blue)
    }

    @Test("A warning reads at 4.5:1 or more on each of the system's six backgrounds, at both levels",
          arguments: Setting.all)
    func onTheSystemBackgrounds(_ setting: Setting) {
        for level in [UIUserInterfaceLevel.base, .elevated] {
            let warning = Self.warning(setting, level: level)
            for (name, background) in Self.backgrounds {
                let ground = Self.components(background.resolvedColor(with: Self.traits(setting, level: level)))
                #expect(ground.alpha == 1, "\(name) is not opaque in \(setting.testDescription)")
                let ratio = Self.contrast(warning, (ground.red, ground.green, ground.blue))
                #expect(ratio >= 4.5, """
                    a warning, \(Self.hex(warning)), reads \(String(format: "%.2f", ratio)):1 on \(name) \
                    (\(Self.hex((ground.red, ground.green, ground.blue))), \(level == .elevated ? "elevated" : "base")) \
                    in \(setting.testDescription), under 4.5:1
                    """)
            }
        }
    }

    @Test("A warning reads at 4.5:1 or more on the Mac's own backgrounds")
    func onTheMacBackgrounds() {
        for (name, style, hex) in Self.macBackgrounds {
            let warning = Self.warning(Setting(style: style, contrast: .normal))
            let ratio = Self.contrast(warning, Self.color(hex))
            #expect(ratio >= 4.5, """
                on the Mac, a warning, \(Self.hex(warning)), reads \(String(format: "%.2f", ratio)):1 on \(name) \
                (\(Self.hex(Self.color(hex))), \(style == .dark ? "dark" : "light")), under 4.5:1
                """)
        }
    }

    @Test("A warning's icon reads at 3:1 or more on the pale orange under a warning banner", arguments: Setting.all)
    func iconOnTheWash(_ setting: Setting) {
        let warning = Self.warning(setting)
        let tint = Self.components(UIColor.systemOrange.resolvedColor(with: Self.traits(setting, level: .base)))
        for (name, background) in Self.backgrounds {
            let ground = Self.components(background.resolvedColor(with: Self.traits(setting, level: .base)))
            for opacity in Self.washOpacities.map({ Double($0) }) {
                let wash = (red: tint.red * opacity + ground.red * (1 - opacity),
                            green: tint.green * opacity + ground.green * (1 - opacity),
                            blue: tint.blue * opacity + ground.blue * (1 - opacity))
                let ratio = Self.contrast(warning, wash)
                #expect(ratio >= 3, """
                    a warning's icon, \(Self.hex(warning)), reads \(String(format: "%.2f", ratio)):1 on the system's \
                    orange at \(Int(opacity * 100))% over \(name) (\(Self.hex(wash))) in \(setting.testDescription), \
                    under 3:1
                    """)
            }
        }
    }

    @Test("The color a view draws a warning with resolves to the color measured here, in each appearance")
    func swiftUIDrawsWhatIsMeasured() {
        for scheme in [ColorScheme.light, .dark] {
            var environment = EnvironmentValues()
            environment.colorScheme = scheme
            let drawn = FRUSTheme.warningText.resolve(in: environment)
            let measured = Self.warning(Setting(style: scheme == .dark ? .dark : .light, contrast: .normal))
            let drawnLuminance = 0.2126 * Double(drawn.linearRed) + 0.7152 * Double(drawn.linearGreen)
                + 0.0722 * Double(drawn.linearBlue)
            let measuredLuminance = Self.luminance(red: measured.red, green: measured.green, blue: measured.blue)
            #expect(abs(drawnLuminance - measuredLuminance) < 0.002 && drawn.opacity == 1, """
                in \(scheme == .dark ? "dark" : "light") appearance FRUSTheme.warningText resolves to \(drawn), \
                luminance \(drawnLuminance), where the platform color measured here is \(Self.hex(measured)), \
                luminance \(measuredLuminance)
                """)
        }
    }
}
#endif

// MARK: - CaptionStyleTests (#2317)

#if canImport(UIKit)
/// One view in a window of its own at the screen's size, told an appearance and a contrast through the window's traits, as a
/// scene is told the reader's settings, so SwiftUI's `colorScheme` and `colorSchemeContrast` follow.
///
/// Version history:
///   1.0 — L164 (#2317): initial implementation
///   1.1 — L164: the window can take the keyboard
@MainActor
struct HostedView {

    /// The window, shown until ``close()``.
    let window: UIWindow
    /// The window that had the keyboard before this one took it, which gets it back.
    private let keyBefore: UIWindow?

    /// Shows `view` in `setting`'s appearance and contrast. With `isKey` the window takes the keyboard and its traits say that it
    /// is active, as in the one a reader is using: a row chosen on an iPad is blue in that window alone.
    init(_ view: some View, in setting: WarningColorContrastTests.Setting, isKey: Bool = false) throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
                                 "the test host has no window scene to draw in")
        window = UIWindow(windowScene: scene)
        window.traitOverrides.userInterfaceStyle = setting.style
        window.traitOverrides.accessibilityContrast = setting.contrast
        window.rootViewController = UIHostingController(rootView: view)
        window.isHidden = false
        keyBefore = isKey ? scene.keyWindow : nil
        if isKey { window.traitOverrides.activeAppearance = .active; window.makeKey() }
    }

    /// Takes the window down.
    func close() {
        window.isHidden = true
        window.rootViewController = nil
        keyBefore?.makeKey()
    }
}

/// A picture of one view, for a test that reads the colors a view draws.
///
/// It is taken once two in a row are the same and hold more than one color, and the initializer throws when the window
/// never settles or never draws: a window that draws nothing gives identical blank pictures from the first.
///
/// Version history:
///   1.0 — L164 (#2317): initial implementation
///   1.1 — L164: `inks(in:on:)`, the color of each line of real text, and so a picture at the screen's own scale
///   1.2 — L174: `bands(in:on:)`, where each thing stands, `inkRuns(along:in:on:)`, where its ink is, and `isSame(as:)`
///   1.3 — L170: a failed expectation prints a picture's size and not its pixels
@MainActor
struct DrawnView {

    /// The picture's pixels, four bytes each in sRGB.
    private let bytes: [UInt8]
    /// The picture's width in pixels.
    private let width: Int
    /// The picture's height in pixels.
    private let height: Int
    /// Pixels to a point, the screen's own: at any other scale a picture is resampled, and a thin stroke comes out darker or
    /// paler than it was drawn.
    private let scale: CGFloat

    /// Draws `view` in `setting`'s appearance and contrast, with `isKey` as ``HostedView`` has it.
    init(_ view: some View, in setting: WarningColorContrastTests.Setting, isKey: Bool = false) async throws {
        let host = try HostedView(view, in: setting, isKey: isKey)
        defer { host.close() }
        scale = host.window.traitCollection.displayScale
        var last: [UInt8] = []
        for _ in 0..<60 {
            try await Task.sleep(for: .milliseconds(50))
            host.window.layoutIfNeeded()
            let picture = try Self.picture(of: host.window)
            if picture.bytes == last, Set(stride(from: 0, to: last.count, by: 4 * 97).map { last[$0] }).count > 1 {
                (bytes, width, height) = picture
                return
            }
            last = picture.bytes
        }
        throw NotDrawn()
    }

    /// The window drew nothing, or never settled, in three seconds.
    struct NotDrawn: Error {}

    /// One picture of `window`, as sRGB bytes.
    private static func picture(of window: UIWindow) throws -> (bytes: [UInt8], width: Int, height: Int) {
        let format = UIGraphicsImageRendererFormat()
        format.scale = window.traitCollection.displayScale
        format.preferredRange = .standard
        format.opaque = true
        var complete = false
        let image = UIGraphicsImageRenderer(bounds: window.bounds, format: format).image { _ in
            complete = window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        let drawn = try #require(complete ? image.cgImage : nil, "the window's picture is missing part of it")
        let sRGB = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        var bytes = [UInt8](repeating: 0, count: drawn.width * drawn.height * 4)
        let context = try #require(CGContext(
            data: &bytes, width: drawn.width, height: drawn.height, bitsPerComponent: 8, bytesPerRow: drawn.width * 4,
            space: sRGB, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(drawn, in: CGRect(x: 0, y: 0, width: drawn.width, height: drawn.height))
        return (bytes, drawn.width, drawn.height)
    }

    /// Every color that covers at least `area` square points of the picture, the most common first, as 0xRRGGBB. The soft edges
    /// of a glyph are many colors of a few pixels each, so what is left is grounds and solid blocks. A color within two levels
    /// of a more common one is that one: the seams between blocks on a dark card are a level off the card.
    func colors(coveringAtLeast area: CGFloat) -> [UInt32] {
        let pixels = Int(area * scale * scale)
        var counts: [UInt32: Int] = [:]
        for index in stride(from: 0, to: bytes.count, by: 4) {
            counts[UInt32(bytes[index]) << 16 | UInt32(bytes[index + 1]) << 8 | UInt32(bytes[index + 2]), default: 0] += 1
        }
        var found: [UInt32] = []
        for (color, _) in counts.filter({ $0.value >= pixels }).sorted(by: { $0.value > $1.value })
        where !found.contains(where: { Self.same($0, color) }) {
            found.append(color)
        }
        return found
    }

    /// Whether two 0xRRGGBB colors are within two levels in each channel: the rounding of a translucent color laid on its
    /// ground.
    nonisolated static func same(_ one: UInt32, _ two: UInt32) -> Bool {
        [16, 8, 0].allSatisfy { abs(Int((one >> $0) & 0xFF) - Int((two >> $0) & 0xFF)) <= 2 }
    }

    /// The color at `point`, in the window's points.
    func color(at point: CGPoint) throws -> UInt32 {
        let x = Int(point.x * scale), y = Int(point.y * scale)
        try #require((0..<width).contains(x) && (0..<height).contains(y), "\(point) is outside the picture")
        return pixel(x, y)
    }

    /// The color of each line of text in `rect`, from the top. A line is a run of pixel rows that hold anything but `ground`,
    /// and its color is the one farthest from the ground: a glyph's soft edges lie between the two.
    func inks(in rect: CGRect, on ground: UInt32) throws -> [UInt32] {
        let columns = Int(rect.minX * scale)..<Int(rect.maxX * scale)
        let rows = Int(rect.minY * scale)..<Int(rect.maxY * scale)
        try #require(columns.lowerBound >= 0 && columns.upperBound <= width && rows.lowerBound >= 0 && rows.upperBound <= height,
                     "\(rect) runs outside the picture")
        /// How far `color` is from the ground: 12 at most for the rounding of a translucent color, two levels in each channel.
        func distance(_ color: UInt32) -> Int {
            func step(_ shift: UInt32) -> Int { Int((color >> shift) & 0xFF) - Int((ground >> shift) & 0xFF) }
            return step(16) * step(16) + step(8) * step(8) + step(0) * step(0)
        }
        var found: [(ink: UInt32, distance: Int)] = [], isInALine = false
        for y in rows {
            var farthest = (ink: ground, distance: 0)
            for x in columns where pixel(x, y) != farthest.ink {
                let next = distance(pixel(x, y))
                if next > farthest.distance { farthest = (pixel(x, y), next) }
            }
            guard farthest.distance > 12 else { isInALine = false; continue }
            if !isInALine { found.append(farthest) } else if farthest.distance > found[found.count - 1].distance { found[found.count - 1] = farthest }
            isInALine = true
        }
        return found.map(\.ink)
    }

    /// Whether `other` is the same picture, pixel for pixel.
    func isSame(as other: DrawnView) -> Bool { width == other.width && height == other.height && bytes == other.bytes }

    /// Where each thing in `rect` stands, from the top, in the window's points: each run of pixel rows that hold anything but
    /// `ground`. Things that stand side by side are one run, as tall as the tallest.
    func bands(in rect: CGRect, on ground: UInt32) throws -> [ClosedRange<CGFloat>] {
        try runs(along: .vertical, in: rect) { !Self.same($0, ground) }
    }

    /// Where there's ink in `rect`, in the window's points: runs of pixel rows along the vertical axis, or of pixel columns along
    /// the horizontal. Ink is darker than `ground` by 12 levels or more in one channel at least, so a lighter color isn't ink,
    /// as a card is around a button's fill.
    func inkRuns(along axis: Axis, in rect: CGRect, on ground: UInt32) throws -> [ClosedRange<CGFloat>] {
        try runs(along: axis, in: rect) { color in
            [16, 8, 0].contains { Int((ground >> $0) & 0xFF) - Int((color >> $0) & 0xFF) >= 12 }
        }
    }

    /// The runs of pixel rows or columns in `rect` with a pixel in them that `isDrawn` accepts, in the window's points.
    private func runs(along axis: Axis, in rect: CGRect, where isDrawn: (UInt32) -> Bool) throws -> [ClosedRange<CGFloat>] {
        let columns = Int(rect.minX * scale)..<Int(rect.maxX * scale)
        let rows = Int(rect.minY * scale)..<Int(rect.maxY * scale)
        try #require(columns.lowerBound >= 0 && columns.upperBound <= width && rows.lowerBound >= 0 && rows.upperBound <= height,
                     "\(rect) runs outside the picture")
        var found: [ClosedRange<CGFloat>] = [], start: Int?
        for step in axis == .vertical ? rows : columns {
            let isIn = axis == .vertical ? columns.contains { isDrawn(pixel($0, step)) } : rows.contains { isDrawn(pixel(step, $0)) }
            if isIn { start = start ?? step } else if let first = start { found.append(CGFloat(first) / scale...CGFloat(step) / scale); start = nil }
        }
        if let first = start { found.append(CGFloat(first) / scale...CGFloat(axis == .vertical ? rows.upperBound : columns.upperBound) / scale) }
        return found
    }

    /// The color of one pixel of the picture.
    private func pixel(_ x: Int, _ y: Int) -> UInt32 {
        let index = (y * width + x) * 4
        return UInt32(bytes[index]) << 16 | UInt32(bytes[index + 1]) << 8 | UInt32(bytes[index + 2])
    }
}

/// What a failed expectation prints of a picture. Swift Testing writes each value of the expression through its mirror, twice
/// over, and an iPhone's screen is 12 million bytes: one test of two pictures, failing at four text sizes, wrote a gigabyte
/// to the log and four to the result bundle.
extension DrawnView: CustomReflectable {
    nonisolated var customMirror: Mirror { Mirror(self, children: ["width": width, "height": height]) }
}

/// Where a test's samples were laid out, by name, in the window's points.
@MainActor
final class SampleFrames {
    /// Each sample's frame.
    var frames: [String: CGRect] = [:]
}

/// A run of solid blocks standing for a line of text, which reports where it is. A block is the font's own full block,
/// so it takes a text's color through the same path as a word does, and its middle is that color and no blend of it.
struct SampleText<Styled: View>: View {
    /// The sample's name.
    let name: String
    /// Where its frame is reported.
    let frames: SampleFrames
    /// The style under test, applied to the text.
    @ViewBuilder let style: (Text) -> Styled

    var body: some View {
        style(Text(verbatim: "\u{2588}\u{2588}\u{2588}\u{2588}"))
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frames.frames[name] = $0 }
    }
}

/// A caption answers Increase Contrast in a list's row on iPhone and iPad, and nothing changes with the switch off (#2317).
///
/// ## The defect it stops
/// `.foregroundStyle(.secondary)` in a list's row is half of plain black or white, which takes no notice of Increase
/// Contrast: 4.00:1 on white with the switch on or off, where the same caption outside a list goes to 5.97:1. A reader who
/// turned the switch on saw every caption in the app darken but the ones in its lists, which is most of them.
///
/// ## What it measures
/// It draws in a window whose traits say what the reader's settings would, and reads pixels:
/// - an app's own row (``SettingsNavRow``, whose detail line is a caption) in a list, against the system's label gray;
/// - with the switch off, the same row beside SwiftUI's own `.secondary` in one list, which must be one color;
/// - each level on a text and on a stack, and a line that chooses between two levels, which holds that Swift sends all
///   of them to ``CaptionStyle``;
/// - a caption on a bar, which took no notice of the switch either;
/// - a caption in each of two rows chosen in one list, against the words beside it.
///
/// ## Where it can fail
/// The unit target runs on an iPhone, where a chosen row is gray under black words; on an iPad it is blue under white ones,
/// and the test holds there too. That each list whose rows can be chosen says which are is `ChosenRowSourceTests`'. A view
/// that types its style first (`AnyShapeStyle(.secondary)`) is not read.
///
/// Version history:
///   1.0 — L164 (#2317): initial implementation
///   1.1 — L164: the chosen rows are drawn in the window that has the keyboard, since an iPad draws them gray in any other
///   1.2 — 2026-12-25 (R14): a line that is now a warning and now a caption (``StatusLineStyle``)
@Suite("A caption answers Increase Contrast in a list as it does outside one (#2317)", .serialized)
@MainActor
struct CaptionStyleTests {

    typealias Setting = WarningColorContrastTests.Setting

    /// A line of text drawn as solid blocks.
    private static let blocks = String(repeating: "\u{2588}", count: 12)

    /// Whether two 0xRRGGBB colors are the same but for rounding.
    private static func same(_ one: UInt32, _ two: UInt32) -> Bool { DrawnView.same(one, two) }

    /// `hex` as the text of a failure.
    static func name(_ hex: UInt32) -> String { String(format: "#%06X", hex) }

    /// WCAG's contrast between two 0xRRGGBB colors.
    static func ratio(_ one: UInt32, _ two: UInt32) -> Double {
        WarningColorContrastTests.contrast(WarningColorContrastTests.color(one), WarningColorContrastTests.color(two))
    }

    /// A color of UIKit's, such as the system's label gray, in `setting` and laid on `ground`.
    static func laid(_ color: UIColor, on ground: UInt32, in setting: Setting) -> UInt32 {
        let gray = WarningColorContrastTests.components(
            color.resolvedColor(with: WarningColorContrastTests.traits(setting, level: .base)))
        let under = WarningColorContrastTests.color(ground)
        func channel(_ over: Double, _ below: Double) -> UInt32 {
            UInt32(((over * gray.alpha + below * (1 - gray.alpha)) * 255).rounded())
        }
        return channel(gray.red, under.red) << 16 | channel(gray.green, under.green) << 8 | channel(gray.blue, under.blue)
    }

    // MARK: The app's own row

    /// With the switch on, the detail line of a Settings row is the system's label gray, as it would be outside a list.
    @Test("With Increase Contrast on, a caption in a list's row is the system's label gray",
          arguments: Setting.all.filter { $0.contrast == .high })
    func aRowsCaptionAnswersTheSwitch(_ setting: Setting) async throws {
        let picture = try await DrawnView(List { SettingsNavRow(label: "", detail: Self.blocks) }, in: setting)
        // The page around the list, the row's card, and the caption's blocks.
        let colors = picture.colors(coveringAtLeast: 250)
        try #require(colors.count == 3, "expected a page, a card and one gray, and read \(colors.map(Self.name))")
        let (card, gray) = (colors[1], colors[2]), expected = Self.laid(.secondaryLabel, on: card, in: setting)
        #expect(Self.same(gray, expected), """
            in \(setting.testDescription), a caption in a list's row is \(Self.name(gray)) on \(Self.name(card)), \
            \(String(format: "%.2f", Self.ratio(gray, card))):1, where the system's label gray is \(Self.name(expected)), \
            \(String(format: "%.2f", Self.ratio(expected, card))):1
            """)
    }

    /// With the switch off, the same line and SwiftUI's own `.secondary` in the same list are one color.
    @Test("With Increase Contrast off, a caption in a list's row is SwiftUI's own gray",
          arguments: Setting.all.filter { $0.contrast == .normal })
    func nothingChangesWithTheSwitchOff(_ setting: Setting) async throws {
        // The line the list draws between two rows is hidden, since it would be a fourth color.
        let picture = try await DrawnView(List {
            SettingsNavRow(label: "", detail: Self.blocks).listRowSeparator(.hidden)
            Text(verbatim: Self.blocks).font(.caption).foregroundStyle(HierarchicalShapeStyle.secondary).listRowSeparator(.hidden)
        }, in: setting)
        let colors = picture.colors(coveringAtLeast: 250)
        #expect(colors.count == 3, """
            in \(setting.testDescription), the app's caption and SwiftUI's own should be one gray on one card, and the \
            picture holds \(colors.map(Self.name))
            """)
    }

    // MARK: Every way a view asks for it

    /// One line of the samples: its name, and the gray it should be with the switch on.
    private static let levels: [(name: String, gray: UIColor)] = [
        ("a text", .secondaryLabel), ("a stack", .secondaryLabel), ("a choice of two", .secondaryLabel),
        ("the palest, on a text", .tertiaryLabel), ("the palest, on a stack", .tertiaryLabel),
    ]

    /// A list of one sample for each way a view asks for a caption's gray, or, for `own`, for SwiftUI's own.
    private static func samples(_ frames: SampleFrames, own: Bool, isEmpty: Bool = true) -> some View {
        List {
            SampleText(name: "a text", frames: frames) {
                own ? $0.foregroundStyle(HierarchicalShapeStyle.secondary) : $0.foregroundStyle(.secondary)
            }
            SampleText(name: "a stack", frames: frames) { text in
                if own { VStack { text }.foregroundStyle(HierarchicalShapeStyle.secondary) } else { VStack { text }.foregroundStyle(.secondary) }
            }
            SampleText(name: "a choice of two", frames: frames) {
                own ? $0.foregroundStyle(HierarchicalShapeStyle.secondary) : $0.foregroundStyle(isEmpty ? .secondary : .primary)
            }
            SampleText(name: "the palest, on a text", frames: frames) {
                own ? $0.foregroundStyle(HierarchicalShapeStyle.tertiary) : $0.foregroundStyle(.tertiary)
            }
            SampleText(name: "the palest, on a stack", frames: frames) { text in
                if own { VStack { text }.foregroundStyle(HierarchicalShapeStyle.tertiary) } else { VStack { text }.foregroundStyle(.tertiary) }
            }
        }
    }

    /// The color of each sample in `view`, and of the ground beside it.
    private static func read(_ view: some View, _ frames: SampleFrames, in setting: Setting, isKey: Bool = false) async throws
        -> [String: (gray: UInt32, ground: UInt32)] {
        let picture = try await DrawnView(view, in: setting, isKey: isKey)
        return try frames.frames.mapValues { frame in
            (try picture.color(at: CGPoint(x: frame.midX, y: frame.midY)),
             try picture.color(at: CGPoint(x: frame.maxX + 6, y: frame.midY)))
        }
    }

    @Test("Each level, on a text or a stack, or chosen between two, answers the switch and is SwiftUI's own without it",
          arguments: Setting.all)
    func everyWayAViewAsks(_ setting: Setting) async throws {
        let frames = SampleFrames(), ownFrames = SampleFrames()
        let drawn = try await Self.read(Self.samples(frames, own: false), frames, in: setting)
        let own = try await Self.read(Self.samples(ownFrames, own: true), ownFrames, in: setting)
        for (name, gray) in Self.levels {
            let app = try #require(drawn[name], "\(name) was not drawn"), swiftUI = try #require(own[name])
            try #require(app.gray != app.ground, "\(name) reads as its ground, \(Self.name(app.ground))")
            let expected = setting.contrast == .high ? Self.laid(gray, on: app.ground, in: setting) : swiftUI.gray
            #expect(Self.same(app.gray, expected), """
                in \(setting.testDescription), a caption asked for on \(name) is \(Self.name(app.gray)) on \
                \(Self.name(app.ground)), expected \(Self.name(expected))
                """)
        }
    }

    // MARK: Off a list

    /// A bar's material blurs what is behind it, so its colors are read to a level or two and held to a contrast.
    @Test("With Increase Contrast on, a caption on a bar reads at 4.5:1 or more",
          arguments: Setting.all.filter { $0.contrast == .high })
    func aCaptionOnABar(_ setting: Setting) async throws {
        let frames = SampleFrames()
        let view = VStack {
            SampleText(name: "bar", frames: frames) { $0.foregroundStyle(.secondary) }
                .frame(maxWidth: .infinity)
                .padding()
                .background(.bar)
            Spacer()
        }.background(Color(uiColor: .systemBackground))
        let sample = try #require(try await Self.read(view, frames, in: setting)["bar"])
        #expect(Self.ratio(sample.gray, sample.ground) >= 4.5, """
            in \(setting.testDescription), a caption on a bar is \(Self.name(sample.gray)) on \(Self.name(sample.ground)), \
            \(String(format: "%.2f", Self.ratio(sample.gray, sample.ground))):1
            """)
    }

    /// The lines under the series maps that say what a scope holds (R14), on a bar as they are there. They had
    /// `Color.secondary`, which the last sample is: on a bar it doesn't answer the switch, and stayed at 3.4:1 where the
    /// captions beside it went to 5.7:1.
    @Test("A line that may warn has a caption's gray while it doesn't, with the switch on or off", arguments: Setting.all)
    func aLineThatMayWarn(_ setting: Setting) async throws {
        let frames = SampleFrames()
        let lines = VStack {
            SampleText(name: "caption", frames: frames) { $0.foregroundStyle(.secondary) }
            SampleText(name: "in passing", frames: frames) { $0.foregroundStyle(StatusLineStyle(isWarning: false)) }
            SampleText(name: "warning", frames: frames) { $0.foregroundStyle(StatusLineStyle(isWarning: true)) }
            SampleText(name: "the warning color", frames: frames) { $0.foregroundStyle(FRUSTheme.warningText) }
            SampleText(name: "the color", frames: frames) { $0.foregroundStyle(Color.secondary) }
        }
        let page = VStack(spacing: 0) {
            lines.frame(maxWidth: .infinity).padding().background(.bar)
            Spacer()
        }.background(Color(uiColor: .systemBackground))
        let read = try await Self.read(page, frames, in: setting)
        let caption = try #require(read["caption"]), passing = try #require(read["in passing"])
        let warning = try #require(read["warning"]), warns = try #require(read["the warning color"])
        let color = try #require(read["the color"])
        #expect(Self.same(passing.gray, caption.gray), """
            in \(setting.testDescription), the line is \(Self.name(passing.gray)) and a caption \(Self.name(caption.gray))
            """)
        #expect(Self.same(warning.gray, warns.gray), """
            in \(setting.testDescription), the warning is \(Self.name(warning.gray)), not \(Self.name(warns.gray))
            """)
        guard setting.contrast == .high else { return }
        #expect(Self.ratio(passing.gray, passing.ground) >= 4.5, """
            in \(setting.testDescription), the line reads \(String(format: "%.2f", Self.ratio(passing.gray, passing.ground))):1
            """)
        #expect(Self.ratio(color.gray, color.ground) < Self.ratio(caption.gray, caption.ground) - 1, """
            in \(setting.testDescription), `Color.secondary` on a bar reads \(String(format: "%.2f", Self.ratio(color.gray, color.ground))):1 \
            and a caption \(String(format: "%.2f", Self.ratio(caption.gray, caption.ground))):1. iOS answers the switch for it \
            now, so the theme's comment on it can go
            """)
    }

    // MARK: In a heading or a footer

    /// iOS grays a grouped list's footer itself. A gray on a text there is half of that one, which is why no text in a heading
    /// or a footer has one (`HeadingGraySourceTests`); a gray on the footer's outermost stack is not halved.
    @Test("A gray on a text in a footer is half the list's own, and one on the footer's outermost stack is not",
          arguments: Setting.all.filter { $0.contrast == .normal })
    func aGrayOnAGray(_ setting: Setting) async throws {
        let frames = SampleFrames()
        let read = try await Self.read(List {
            Section { Text(verbatim: "1") } footer: { SampleText(name: "own", frames: frames) { $0 } }
            Section { Text(verbatim: "2") } footer: { SampleText(name: "text", frames: frames) { $0.foregroundStyle(.secondary) } }
            Section { Text(verbatim: "3") } footer: {
                VStack { SampleText(name: "stack", frames: frames) { $0 } }.foregroundStyle(.secondary)
            }
        }, frames, in: setting)
        let own = try #require(read["own"]), text = try #require(read["text"]), stack = try #require(read["stack"])
        #expect(Self.same(stack.gray, own.gray), """
            \(setting.testDescription): a gray on the footer's outermost stack is \(Self.name(stack.gray)), and the list's own \
            \(Self.name(own.gray)). iOS halves it now, so `HeadingGraySourceTests` should read stacks and labels too
            """)
        #expect(Self.ratio(text.gray, text.ground) < Self.ratio(own.gray, own.ground) - 1, """
            \(setting.testDescription): a gray on a text in a footer reads \(String(format: "%.2f", Self.ratio(text.gray, text.ground))):1, \
            and the list's own \(String(format: "%.2f", Self.ratio(own.gray, own.ground))):1. iOS no longer halves it, so the rule can go
            """)
    }

    // MARK: In a chosen row

    /// Two rows are chosen, because SwiftUI's own mark for a chosen row reached the first of two and not the second.
    @Test("In a row chosen in a list, a caption takes the row's own text color once the switch is on", arguments: Setting.all)
    func aCaptionInAChosenRow(_ setting: Setting) async throws {
        let frames = SampleFrames()
        let read = try await Self.read(List(selection: .constant(Set([1, 2]))) {
            ForEach(1...3, id: \.self) { row in
                HStack {
                    SampleText(name: "words \(row)", frames: frames) { $0 }
                    SampleText(name: "caption \(row)", frames: frames) { $0.foregroundStyle(.secondary) }
                    SampleText(name: "own \(row)", frames: frames) { $0.foregroundStyle(HierarchicalShapeStyle.secondary) }
                }
                .chosenInList(row < 3)
                .tag(row)
            }
        }.environment(\.editMode, .constant(.active)), frames, in: setting, isKey: true)
        for row in 1...3 {
            let words = try #require(read["words \(row)"]), own = try #require(read["own \(row)"])
            let caption = try #require(read["caption \(row)"])
            let expected = setting.contrast == .normal ? own.gray
                : row < 3 ? words.gray : Self.laid(.secondaryLabel, on: caption.ground, in: setting)
            #expect(Self.same(caption.gray, expected), """
                in \(setting.testDescription), the caption of row \(row), \(row < 3 ? "chosen" : "not chosen"), is \
                \(Self.name(caption.gray)) on \(Self.name(caption.ground)), expected \(Self.name(expected))
                """)
        }
    }
}

/// The line in a working corpus's row that says whether something is missing can be read once the row is chosen (L164; the
/// owner's answers 844, for an iPad, and 846, for an iPhone).
///
/// ## The defect it stops
/// A row chosen on an iPad is solid blue under white words, and one chosen on an iPhone is gray under black ones. Settings' "3
/// of 4 documents indexed on this device" kept the warning's deep orange there: 1.58:1 on the blue, and 3.65:1 on the gray, or
/// 2.93:1 with Increase Contrast on. Once the corpus was whole it kept its own gray, 2.04:1 and 2.88:1. So did Browse's "Saved
/// 1,000 of 11,122 matches", for a corpus whose search was cut short.
///
/// ## What it measures
/// The app's own two rows, `WorkingCorporaView.rowLabel` and `CorporaIndexView.rowLabel`, each in a list where two of four
/// rows are chosen, with the line as a warning and in gray. A chosen row's warning must be the color of the row's own words,
/// and its gray a caption's. In every other row both must be the colors they were.
///
/// ## Where it can fail
/// If the old colors come back it fails on an iPhone and on an iPad alike, but white on blue itself is read only when an iPad
/// runs it. It marks the chosen rows itself, as each list does; that each list does is `ChosenRowSourceTests`'. No test runs on
/// a Mac, where the style is the same one: what it draws there is looked at in the app.
///
/// Version history:
///   1.0 — L164: initial implementation
@Suite("A working corpus's status line can be read in a chosen row", .serialized)
@MainActor
struct ChosenCorpusRowTests {

    typealias Setting = WarningColorContrastTests.Setting

    /// One of the app's two lists of working corpora.
    enum Place: String, CaseIterable, Sendable, CustomTestStringConvertible {
        /// Settings ▸ Working Corpora, whose second line says how much of the corpus is indexed on this device.
        case settings = "Settings"
        /// Browse ▸ Working Corpora, whose third line says that the corpus's search was cut short.
        case browse = "Browse"

        var testDescription: String { rawValue }
    }

    /// One row of the list under test.
    private struct Row: Hashable, Identifiable, CustomStringConvertible {
        /// Whether its line warns.
        let isWarning: Bool
        /// Whether the reader has chosen it.
        let isChosen: Bool

        var id: Self { self }
        var description: String { "\(isWarning ? "a warning" : "a gray line") in a row \(isChosen ? "chosen" : "not chosen")" }
    }

    /// The four rows, the chosen ones first.
    private static let rows = [true, false].flatMap { chosen in [true, false].map { Row(isWarning: $0, isChosen: chosen) } }

    /// The corpus of one row: whole on this device or not, for Settings, and its search cut short or not on record, for Browse.
    private static func corpus(_ row: Row) -> WorkingCorpus {
        WorkingCorpus(name: "Berlin", documentKeys: (1...999).map { "here/d\($0)" } + ["\(row.isWarning ? "elsewhere" : "here")/d1000"],
                      wasTruncatedAtCapture: row.isWarning ? true : nil, totalMatchCountAtCapture: row.isWarning ? 11_122 : nil)
    }

    /// The app's own row in `place`.
    @ViewBuilder
    private static func label(_ row: Row, in place: Place) -> some View {
        let corpus = Self.corpus(row)
        switch place {
        case .settings:
            WorkingCorporaView().rowLabel(corpus, WorkingCorpusResolver(indexedVolumeIds: ["here"]).resolve(corpus))
        case .browse:
            CorporaIndexView(onOpen: { _, _ in }).rowLabel(corpus)
        }
    }

    /// The four rows in a list, each over two samples: the row's own words, and a caption.
    private static func list(_ place: Place, _ frames: SampleFrames) -> some View {
        List(selection: .constant(Set(rows.filter(\.isChosen)))) {
            ForEach(rows) { row in
                VStack(alignment: .leading) {
                    label(row, in: place)
                        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frames.frames["\(row)"] = $0 }
                    HStack {
                        SampleText(name: "\(row), words", frames: frames) { $0 }
                        SampleText(name: "\(row), caption", frames: frames) { $0.foregroundStyle(.secondary) }
                    }
                }
                .chosenInList(row.isChosen)
                .tag(row)
            }
        }
        .environment(\.editMode, .constant(.active))
    }

    /// Draws `place`'s rows, and holds each row's line to its color there.
    @Test("In a chosen row a warning is the color of the row's own words, and a gray line a caption's", arguments: Place.allCases, Setting.all)
    func theLineInAChosenRow(_ place: Place, _ setting: Setting) async throws {
        let frames = SampleFrames(), isAnIPad = UIDevice.current.userInterfaceIdiom == .pad
        let picture = try await DrawnView(Self.list(place, frames), in: setting, isKey: true)
        func block(_ name: String) throws -> (color: UInt32, ground: UInt32) {
            let frame = try #require(frames.frames[name], "\(name) was not drawn")
            return (try picture.color(at: CGPoint(x: frame.midX, y: frame.midY)),
                    try picture.color(at: CGPoint(x: frame.midX, y: frame.maxY + 3)))
        }
        for row in Self.rows {
            let words = try block("\(row), words"), caption = try block("\(row), caption").color, ground = words.ground
            let isBlue = Int(ground & 0xFF) - Int(ground >> 16) > 100
            try #require(isBlue == (row.isChosen && isAnIPad), """
                \(place.rawValue), \(setting.testDescription): this \(isAnIPad ? "iPad" : "iPhone") fills \(row) with \
                \(CaptionStyleTests.name(ground)), and a chosen row should be blue on an iPad and gray on an iPhone
                """)
            let lines = try picture.inks(in: try #require(frames.frames["\(row)"]), on: ground)
            try #require(lines.count == 3, "\(place.rawValue): \(row) draws \(lines.count) lines of text, expected three")
            let line = lines[place == .settings ? 1 : 2]
            let expected = row.isChosen ? (row.isWarning ? words.color : caption)
                : CaptionStyleTests.laid(row.isWarning ? FRUSTheme.warningPlatformColor : .secondaryLabel, on: ground, in: setting)
            #expect(DrawnView.same(line, expected), """
                \(place.rawValue), \(setting.testDescription): \(row) is \(CaptionStyleTests.name(line)) on \
                \(CaptionStyleTests.name(ground)), \(String(format: "%.2f", CaptionStyleTests.ratio(line, ground))):1, expected \
                \(CaptionStyleTests.name(expected)), \(String(format: "%.2f", CaptionStyleTests.ratio(expected, ground))):1
                """)
        }
    }
}

/// Every line of the row that a Mac's keyboard is at in Research has the color of the row's title (row L217, the owner's answer
/// 1142).
///
/// ## The defect it stops
/// The list draws that row on its blue. There SwiftUI's two grays read 3.52:1 and 1.94:1 and the title 5.46:1, and in the dark
/// 3.96:1, 2.06:1 and 6.32:1. A tag's name, in the same blue, couldn't be seen at all.
///
/// ## What it measures
/// A row's lines, as solid blocks in the styles that Research's rows use, and the app's own two pieces of a row, under what the
/// Mac's list says of the row it's at (`backgroundProminence`). On the blue each line must be the title's color. In every other row
/// the picture must be the one whose lines don't ask, pixel for pixel, with Increase Contrast too. A scan of the two lists' source
/// holds that no line there has a color that doesn't ask.
///
/// The first version set the grays once, for the whole row, and this suite found that no line took them: on a text, `.secondary` is
/// half of the first color set around it.
///
/// ## Where it can fail
/// No test runs on a Mac. That its list says so of the row, and what blue it draws, is looked at in the app.
///
/// Version history:
///   1.0 — 2027-01-02 (row L217): initial implementation
@Suite("In the row of Research that a Mac's keyboard is at, every line has the title's color (L217)", .serialized)
@MainActor
struct ResearchChosenRowTests {

    typealias Setting = WarningColorContrastTests.Setting

    /// The blue that a Mac's list draws the row on: in the light, and in the dark (measured on macOS 27.3).
    private static func blue(in setting: Setting) -> Color {
        setting.style == .dark ? Color(red: 36 / 255, green: 88 / 255, blue: 202 / 255) : Color(red: 41 / 255, green: 98 / 255, blue: 217 / 255)
    }

    /// A row's lines: as Research has them, each asking what the row is drawn on, or each in the style it has of its own.
    private static func lines(_ frames: SampleFrames, asking: Bool = true) -> some View {
        func line(_ name: String, _ asks: ResearchRowColor, _ own: some ShapeStyle) -> some View {
            SampleText(name: name, frames: frames) { $0.foregroundStyle(asking ? AnyShapeStyle(asks) : AnyShapeStyle(own)) }
        }
        return VStack(alignment: .leading, spacing: 8) {
            SampleText(name: "the title", frames: frames) { $0 }
            line("a gray line", ResearchRowColor(caption: .secondary), CaptionStyle.secondary)
            line("the time", ResearchRowColor(caption: .tertiary), CaptionStyle.tertiary)
            line("a tag", ResearchRowColor(color: .accentColor), Color.accentColor)
            line("a collection", ResearchRowColor(color: .secondary), Color.secondary)
            line("a change", ResearchRowColor(color: FRUSTheme.warningText), FRUSTheme.warningText)
            line("a document that's gone", ResearchRowColor(color: .red), Color.red)
        }
    }

    @Test("On the blue each line is the title's color", arguments: [UIUserInterfaceStyle.light, .dark])
    func onTheBlue(_ style: UIUserInterfaceStyle) async throws {
        let setting = Setting(style: style, contrast: .normal), frames = SampleFrames()
        let picture = try await DrawnView(Self.lines(frames).environment(\.backgroundProminence, .increased)
            .padding(20).background(Self.blue(in: setting)), in: setting)
        func color(_ name: String) throws -> UInt32 {
            let frame = try #require(frames.frames[name], "\(name) was not drawn")
            return try picture.color(at: CGPoint(x: frame.midX, y: frame.midY))
        }
        let title = try color("the title")
        #expect(frames.frames.count == 7)
        for name in frames.frames.keys.sorted() {
            let line = try color(name)
            #expect(DrawnView.same(line, title), "\(name) is \(CaptionStyleTests.name(line)), and the title \(CaptionStyleTests.name(title))")
        }
    }

    @Test("In every other row each line has its own color", arguments: Setting.all)
    func inEveryOtherRow(_ setting: Setting) async throws {
        let frames = SampleFrames()
        let plain = try await DrawnView(Self.lines(frames, asking: false), in: setting), drawn = try await DrawnView(Self.lines(frames), in: setting)
        #expect(drawn.isSame(as: plain), "a row that the keyboard isn't at is drawn another way")
        let gray = try #require(frames.frames["a gray line"]), title = try #require(frames.frames["the title"])
        let one = try plain.color(at: CGPoint(x: gray.midX, y: gray.midY)), other = try plain.color(at: CGPoint(x: title.midX, y: title.midY))
        try #require(!DrawnView.same(one, other), "the lines are one color anyway, so this says nothing")
    }

    /// The row of *All Notes*, and a highlighted passage in a document's row: the app's own views, whose words are real text.
    @Test("A note's row and a highlighted passage are the title's color on the blue", arguments: [UIUserInterfaceStyle.light, .dark])
    func theAppsOwnPieces(_ style: UIUserInterfaceStyle) async throws {
        let setting = Setting(style: style, contrast: .normal), frames = SampleFrames(), ground = Self.blue(in: setting)
        let highlight = DocumentHighlight(volumeId: "frus1961-63v01", documentId: "d113", startOffset: 0, endOffset: 48, colorTag: "blue",
                                          selectedText: "to transmit the letter to President Diem at once", renderingVersion: "1")
        let picture = try await DrawnView(VStack(alignment: .leading, spacing: 12) {
            SampleText(name: "title", frames: frames) { $0 }
            SettingsNavRow(label: "Nolting’s letter", detail: "Document 113", value: "Jan 1, 2027",
                           gray: AnyShapeStyle(ResearchRowColor(caption: .secondary)))
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frames.frames["note"] = $0 }
            ResearchHighlightStrip(highlight: highlight)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frames.frames["passage"] = $0 }
        }.environment(\.backgroundProminence, .increased).padding(20).background(ground), in: setting)
        let sample = try #require(frames.frames["title"]), title = try picture.color(at: CGPoint(x: sample.midX, y: sample.midY))
        let note = try #require(frames.frames["note"]), passage = try #require(frames.frames["passage"])
        let blue = try picture.color(at: CGPoint(x: note.midX, y: note.minY - 4)), strip = try picture.color(at: CGPoint(x: passage.maxX - 12, y: passage.midY))
        let ofTheNote = try picture.inks(in: note, on: blue)
        #expect(ofTheNote.count == 2 && ofTheNote.allSatisfy { DrawnView.same($0, title) }, "a note's two lines are \(ofTheNote.map(CaptionStyleTests.name)), and the title \(CaptionStyleTests.name(title))")
        // Past the bar, which has the highlight's own color and a white edge.
        let words = try picture.inks(in: CGRect(x: passage.minX + 8, y: passage.minY, width: passage.width - 16, height: passage.height), on: strip)
        #expect(words.count == 1 && words.allSatisfy { DrawnView.same($0, title) }, "the passage is \(words.map(CaptionStyleTests.name)), and the title \(CaptionStyleTests.name(title))")
        #expect(!DrawnView.same(strip, blue), "the passage has no ground of its own on the blue")
        let edge = try picture.color(at: CGPoint(x: passage.minX + 3, y: passage.midY))
        #expect(DrawnView.same(edge, 0xFFFFFF), "a blue highlight's bar has no white edge on the blue: \(CaptionStyleTests.name(edge))")
    }

    @Test("No line of a document's row, or of a note's, has a color that doesn't ask what the row is drawn on")
    func noLineKeepsItsColor() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let code = NaturalLanguageReadinessScanTests.code(
            try String(contentsOf: root.appending(path: "FRUSExplorer/Research/ResearchView.swift"), encoding: .utf8))
        var read = 0
        for declaration in ["private func documentRow(_ entry: ResearchDocumentEntry) -> some View", "struct ResearchHighlightStrip: View"] {
            let start = try #require(code.range(of: declaration), "ResearchView has no \(declaration)")
            let body = code[try #require(NaturalLanguageReadinessScanTests.braceBody(in: code, after: start.upperBound))]
                .split(whereSeparator: \.isWhitespace).joined(separator: " ")
            for style in body.components(separatedBy: ".foregroundStyle(").dropFirst() {
                read += 1
                #expect(style.hasPrefix("ResearchRowColor("), "a line keeps its color on the blue: .foregroundStyle(\(style.prefix(60))")
            }
        }
        #expect(read >= 14, "the scan read \(read) lines, and the row has more")
        // A note's row is the one of Settings, whose grays are the caller's to give.
        let notes = NaturalLanguageReadinessScanTests.code(
            try String(contentsOf: root.appending(path: "FRUSExplorer/Research/AllNotesScreen.swift"), encoding: .utf8))
        #expect(notes.components(separatedBy: "SettingsNavRow(").count == 2 && notes.contains("gray: AnyShapeStyle(ResearchRowColor(caption: .secondary))"),
                "a note's detail and day keep their gray on the blue")
    }
}

/// A caption that is itself a link still looks like one once Increase Contrast is on (L164).
///
/// ## The defect it stops
/// A caption inside a link takes half the link's blue, 1.88:1 on white. With the switch on, ``CaptionStyle`` turns a caption
/// gray, and a line whose only words are the link would lose the one sign that it can be tapped.
///
/// ## What it measures
/// ``LinkCaptionStyle`` drawn in a link and in a button among others in a list's row, as About's credits and Source
/// Explorer's filing manuals are, against the link's own color with the switch on and SwiftUI's own `.secondary` with it
/// off; and that each of those five lines asks for it.
///
/// ## Where it can fail
/// A line that becomes a link later, and asks for `.secondary` as any caption does, is not found: which captions are links
/// is a person's reading.
///
/// Version history:
///   1.0 — L164: initial implementation
@Suite("A caption that is itself a link keeps the link's color when Increase Contrast is on", .serialized)
@MainActor
struct LinkCaptionStyleTests {

    typealias Setting = WarningColorContrastTests.Setting

    /// A link, and a button beside another in one row, each drawn in the style, in SwiftUI's own, and in none.
    private static func samples(_ frames: SampleFrames) -> some View {
        let page = URL(string: "https://example.com") ?? URL(fileURLWithPath: "/")
        return List {
            Link(destination: page) { SampleText(name: "link", frames: frames) { $0.foregroundStyle(.linkCaption) } }
            Link(destination: page) {
                SampleText(name: "link, half", frames: frames) { $0.foregroundStyle(HierarchicalShapeStyle.secondary) }
            }
            Link(destination: page) { SampleText(name: "link, whole", frames: frames) { $0 } }
            VStack(alignment: .leading) {
                Button {} label: {
                    Label { SampleText(name: "manual", frames: frames) { $0 } } icon: { Image(systemName: "doc.fill") }
                        .foregroundStyle(.linkCaption)
                }
                Button {} label: {
                    Label { SampleText(name: "manual, half", frames: frames) { $0 } } icon: { Image(systemName: "doc.fill") }
                        .foregroundStyle(HierarchicalShapeStyle.secondary)
                }
                Button {} label: { SampleText(name: "manual, whole", frames: frames) { $0 } }
            }
        }
    }

    @Test("With the switch on it is the link's own color whole, and without it half, as ever", arguments: Setting.all)
    func followsTheLink(_ setting: Setting) async throws {
        let frames = SampleFrames()
        let picture = try await DrawnView(Self.samples(frames), in: setting)
        func color(_ name: String) throws -> UInt32 {
            let frame = try #require(frames.frames[name], "\(name) was not drawn")
            return try picture.color(at: CGPoint(x: frame.midX, y: frame.midY))
        }
        for name in ["link", "manual"] {
            let drawn = try color(name), whole = try color("\(name), whole"), half = try color("\(name), half")
            try #require(whole != half, "\(name): the link's color and half of it read the same, so this says nothing")
            #expect(drawn == (setting.contrast == .high ? whole : half), """
                in \(setting.testDescription), a caption that is a \(name) is \(String(format: "#%06X", drawn)); the whole \
                color is \(String(format: "#%06X", whole)) and half of it \(String(format: "#%06X", half))
                """)
        }
    }

    /// The five lines, each a file under the app's source root and the code its modifiers follow.
    nonisolated static let lines: [(path: String, code: String)] = [
        ("Settings/AboutView.swift", "\"about.openSource.teiPublisher.body\""),
        ("Settings/AboutView.swift", "\"about.openSource.llamaCpp.body\""),
        ("Settings/AboutView.swift", "\"about.openSource.embeddingGemma.body\""),
        ("SourceExplorer/SourceExplorerView.swift", "Label(manual.label"),
        ("SourceExplorer/NARACatalogLookupView.swift", "Label(manual.label"),
    ]

    @Test("Each credit in About and each filing manual's link asks for the link's color", arguments: lines.indices)
    func eachLineAsksForIt(_ index: Int) throws {
        let (path, code) = Self.lines[index]
        let source = try ArchiveVisitMacToolbarFitTests.source(path)
        let after = try #require(source.components(separatedBy: code).dropFirst().first, "\(path) has no \(code)")
        let style = try #require(after.range(of: ".foregroundStyle("), "nothing colors \(code) in \(path)")
        #expect(after[style.lowerBound...].hasPrefix(".foregroundStyle(.linkCaption)"),
                "\(code) in \(path) is a link's only words, and would turn gray with Increase Contrast on")
    }
}

/// The indexing banners draw no word cloud behind their lines for a reader who has turned on Increase Contrast or Reduce
/// Transparency (L164; the owner's answer 828).
///
/// ## The defect it stops
/// The cloud drew whatever the reader had asked for. With Increase Contrast on, a line of the banner read about 3.1:1 over
/// it in light appearance, and 4.2:1 on the bar alone. The launch and welcome screens already gave their words a plain card
/// under Reduce Transparency; the banner read neither setting.
///
/// ## What it measures
/// The rule on every combination; and, in a window told its contrast, that the strip follows it. The strip is as tall as a
/// cloud needs only when it draws one, so its height says whether it did, and needs none of the cloud's words, which live in
/// a store other suites empty.
///
/// ## Where it can fail
/// A view in a test can't be told that Reduce Transparency is on, so that half is the rule alone.
///
/// Version history:
///   1.0 — L164: initial implementation
@Suite("The indexing banner draws no word cloud under Increase Contrast or Reduce Transparency", .serialized)
@MainActor
struct IndexingCloudStripTests {

    @Test("The cloud is drawn only where it is live and neither setting is on")
    func theRule() {
        var drawn = 0, asked = 0
        for isActive in [true, false] {
            for contrast in [ColorSchemeContrast.standard, .increased] {
                for reduceTransparency in [true, false] {
                    asked += 1
                    let draws = IndexingCloudStrip.drawsCloud(isActive: isActive, contrast: contrast,
                                                              reduceTransparency: reduceTransparency)
                    #expect(draws == (isActive && contrast == .standard && !reduceTransparency), """
                        live \(isActive), contrast \(contrast), Reduce Transparency \(reduceTransparency): \
                        the strip \(draws ? "draws" : "doesn't draw") its cloud
                        """)
                    drawn += draws ? 1 : 0
                }
            }
        }
        #expect(asked == 8 && drawn == 1, "\(drawn) of \(asked) combinations draw the cloud, expected one of eight")
    }

    @Test("In a window told its contrast, the strip has room for a cloud only at normal contrast",
          arguments: WarningColorContrastTests.Setting.all)
    func theStripFollowsTheSwitch(_ setting: WarningColorContrastTests.Setting) async throws {
        let frames = SampleFrames()
        let view = VStack(spacing: 0) {
            SampleText(name: "line", frames: frames) { $0 }
                .frame(maxWidth: .infinity)
                .indexingCloudStrip(scope: .corpus, isActive: true)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frames.frames["strip"] = $0 }
            Spacer(minLength: 0)
        }
        // A cloud drifts, so no two pictures of it are the same: only the strip's height is waited for.
        let host = try HostedView(view, in: setting)
        defer { host.close() }
        var heights: [CGFloat] = []
        while heights.count < 60, heights.suffix(3).count < 3 || Set(heights.suffix(3)).count > 1 || heights.last == 0 {
            try await Task.sleep(for: .milliseconds(50))
            heights.append(frames.frames["strip"]?.height ?? 0)
        }
        let strip = try #require(frames.frames["strip"]).height, line = try #require(frames.frames["line"]).height
        #expect(setting.contrast == .high ? strip < line + 1 : strip == IndexingCloudStrip.minimumHeight, """
            in \(setting.testDescription), the strip is \(strip) pt tall around a line of \(line) pt; a cloud needs \
            \(IndexingCloudStrip.minimumHeight)
            """)
    }
}

/// A destructive button in a list's row draws its icon in the red of its words on iPhone and iPad (L164; the owner's answer
/// 828).
///
/// ## The defect it stops
/// SwiftUI reddens the words of a `Button(role: .destructive)` alone and leaves a `Label`'s icon in the accent color, so
/// Clear Log, Clear Filters, Clear working corpus, Delete Tag and Delete Project each had a blue icon beside red words.
///
/// ## What it measures
/// Such a button in a form, on and off, in both appearances and at both contrasts: the icon and the words are one color,
/// the system's red when the button is on, and something else when it is off. And that each of the five asks for it.
///
/// ## Where it can fail
/// A sixth such button that doesn't ask is not found.
///
/// Version history:
///   1.0 — L164: initial implementation
@Suite("A destructive button's icon is as red as its words in a list's row", .serialized)
@MainActor
struct DestructiveRowColorTests {

    typealias Setting = WarningColorContrastTests.Setting

    /// A destructive button whose icon and words are both solid, named for the samples.
    private static func button(_ name: String, _ frames: SampleFrames) -> some View {
        Button(role: .destructive) {} label: {
            Label {
                SampleText(name: "\(name) words", frames: frames) { $0 }
            } icon: {
                Image(systemName: "square.fill")
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frames.frames["\(name) icon"] = $0 }
            }
        }
    }

    @Test("The icon and the words are one red, and fade together when the button is off", arguments: Setting.all)
    func theIconFollowsTheWords(_ setting: Setting) async throws {
        let frames = SampleFrames()
        let picture = try await DrawnView(Form {
            Self.button("on", frames).destructiveRowColor()
            Self.button("off", frames).destructiveRowColor().disabled(true)
        }, in: setting)
        func color(_ name: String) throws -> UInt32 {
            let frame = try #require(frames.frames[name], "\(name) was not drawn")
            return try picture.color(at: CGPoint(x: frame.midX, y: frame.midY))
        }
        let on = (icon: try color("on icon"), words: try color("on words"))
        let off = (icon: try color("off icon"), words: try color("off words"))
        let red = WarningColorContrastTests.components(
            UIColor.systemRed.resolvedColor(with: WarningColorContrastTests.traits(setting, level: .base)))
        let system = String(WarningColorContrastTests.hex((red.red, red.green, red.blue)).dropFirst())
        #expect(on.icon == on.words && String(format: "%06X", on.words) == system,
                "\(setting.testDescription), on: the icon is \(String(on.icon, radix: 16)), the words \(String(on.words, radix: 16)), the system's red \(system)")
        #expect(off.icon == off.words && off.words != on.words,
                "\(setting.testDescription), off: the icon is \(String(off.icon, radix: 16)), the words \(String(off.words, radix: 16))")
    }

    /// The five buttons, each a file under the app's source root and its label's key.
    nonisolated static let buttons: [(path: String, key: String)] = [
        ("Settings/SyncDiagnosticsView.swift", "settings.syncDiag.clear"),
        ("Search/SearchFilterView.swift", "search.clearfilters"),
        ("Search/SearchFilterView.swift", "search.corpus.clear"),
        ("Settings/TagEditorView.swift", "tag.editor.delete"),
        ("ProjectContext/ProjectEditorView.swift", "project.editor.delete"),
    ]

    @Test("Each of the five buttons asks for it", arguments: buttons.indices)
    func eachButtonAsksForIt(_ index: Int) throws {
        let (path, key) = Self.buttons[index]
        let source = try ArchiveVisitMacToolbarFitTests.source(path)
        let after = try #require(source.components(separatedBy: "\"\(key)\"").dropFirst().first, "\(path) has no \(key)")
        // From the key to the button's own closing line: the rest of the label, and nothing that opens another view.
        let asks = try #require(after.range(of: ".destructiveRowColor()"), "nothing colors \(key)'s icon in \(path)")
        let between = after[..<asks.lowerBound]
        #expect(!between.contains("Button") && !between.contains("Section") && !between.contains("Text("),
                "the next .destructiveRowColor() after \(key) in \(path) is another button's")
    }
}

/// A button in a list's row that's off is gray, its icon as well as its words, on iPhone and iPad (row L198, issue 2408).
///
/// ## The defect it stops
/// SwiftUI turns the words of such a button black, at full strength, and leaves a `Label`'s icon in the accent color. So *Copy to
/// Clipboard* in an empty Sync Log, *Find all mentions* for a person with none and a dozen others each had a bright blue picture
/// beside black words, and looked ready to be touched.
///
/// ## What it measures
/// Such a button in a form, on and off, in both appearances and at both contrasts. On, the icon and the words are the color of a
/// button that nothing was done to. Off, they're one gray: the one that the system gives a label with a color of its own, and
/// the app's other dimmed rows have. And that each of the app's buttons asks for it.
///
/// A prominent button's icon had the button's own color, so there was an empty place before the words: it's as white as they are.
///
/// ## Where it can fail
/// A new button of this shape that doesn't ask is not found.
///
/// Version history:
///   1.0 — 2026-12-29 (row L198): initial implementation
@Suite("A row's button that's off draws its icon as dim as its words", .serialized)
@MainActor
struct DimmedRowIconTests {

    typealias Setting = WarningColorContrastTests.Setting

    /// A button whose icon and words are both solid, named for the samples, and in a color of the label's own where `color` says so,
    /// as the batch's Start and Stop have theirs.
    private static func button(_ name: String, _ frames: SampleFrames, color: AnyShapeStyle? = nil) -> some View {
        Button {} label: {
            let label = Label {
                SampleText(name: "\(name) words", frames: frames) { $0 }
            } icon: {
                Image(systemName: "square.fill")
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frames.frames["\(name) icon"] = $0 }
            }
            if let color { label.foregroundStyle(color) } else { label }
        }
    }

    @Test("The icon and the words are one color: the system's own when the button is on, and gray when it's off", arguments: Setting.all)
    func theIconFollowsTheWords(_ setting: Setting) async throws {
        let frames = SampleFrames()
        let picture = try await DrawnView(Form {
            Self.button("plain", frames)
            Self.button("plain off", frames).disabled(true)
            Self.button("row", frames).rowIconDims()
            Self.button("row off", frames).rowIconDims().disabled(true)
            Self.button("start", frames, color: AnyShapeStyle(.foreground)).rowIconDims()
            Self.button("start off", frames, color: AnyShapeStyle(.foreground)).rowIconDims().disabled(true)
        }, in: setting)
        func color(_ name: String) throws -> UInt32 {
            let frame = try #require(frames.frames[name], "\(name) was not drawn")
            return try picture.color(at: CGPoint(x: frame.midX, y: frame.midY))
        }
        /// Whether every sample named is `wanted`, but for the last two steps of a channel, which the drawing rounds.
        func all(_ names: String..., are wanted: UInt32) throws -> Bool {
            try names.allSatisfy { name in
                let drawn = try color(name)
                return [16, 8, 0].allSatisfy { abs(Int(drawn >> $0 & 0xFF) - Int(wanted >> $0 & 0xFF)) <= 2 }
            }
        }
        let on = try color("plain words"), text = try color("start words"), gray = try color("start off words")
        let colors = "\(setting.testDescription): on \(String(on, radix: 16)), text \(String(text, radix: 16)), gray \(String(gray, radix: 16))"
        // The defect, as the system draws such a button. Were this to fail, it would dim by itself, and `rowIconDims()` could go.
        #expect(try all("plain off icon", are: on) && all("plain off words", are: text), "\(colors), a button left as it is")
        #expect(try !all("start off words", are: text) && !all("start off words", are: on), "\(colors), and gray is neither")
        #expect(try all("row icon", "row words", are: on), "\(colors), a button that's on")
        #expect(try all("start icon", are: text), "\(colors), one with a color of its own")
        #expect(try all("row off icon", "row off words", "start off icon", are: gray), "\(colors), buttons that are off")
    }

    /// Such a button with its icon as SwiftUI draws it, or as `prominentRowIcon()` does.
    private static func prominent(_ name: String, _ frames: SampleFrames, asks: Bool) -> some View {
        Button {} label: {
            Label {
                SampleText(name: "\(name) words", frames: frames) { $0 }
            } icon: {
                let icon = Image(systemName: "square.fill")
                Group { if asks { icon.prominentRowIcon() } else { icon } }
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frames.frames["\(name) icon"] = $0 }
            }
        }
        .buttonStyle(.borderedProminent)
    }

    @Test("A bordered button's icon and words are one color, and a prominent button's icon can be seen", arguments: Setting.all)
    func theButtonsWithABackground(_ setting: Setting) async throws {
        let frames = SampleFrames()
        let picture = try await DrawnView(Form {
            Self.button("row", frames).buttonStyle(.bordered).rowIconDims()
            Self.button("row off", frames).buttonStyle(.bordered).rowIconDims().disabled(true)
            Self.prominent("bare", frames, asks: false)
            Self.prominent("shown", frames, asks: true)
            Self.prominent("shown off", frames, asks: true).disabled(true)
        }, in: setting)
        func color(_ name: String) throws -> String {
            let frame = try #require(frames.frames[name], "\(name) was not drawn")
            return String(format: "%06X", try picture.color(at: CGPoint(x: frame.midX, y: frame.midY)))
        }
        /// The button's own color, beside the icon.
        func ground(_ name: String) throws -> String {
            let frame = try #require(frames.frames[name], "\(name) was not drawn")
            return String(format: "%06X", try picture.color(at: CGPoint(x: frame.minX - 3, y: frame.midY)))
        }
        let on = (try color("row icon"), try color("row words")), off = (try color("row off icon"), try color("row off words"))
        #expect(on.0 == on.1, "\(setting.testDescription), a bordered button that's on: \(on)")
        #expect(off.0 == off.1 && off.0 != on.0, "\(setting.testDescription), a bordered button that's off: \(off)")
        #expect(try color("shown icon") == color("shown words"), "\(setting.testDescription), a prominent button")
        #expect(try color("shown off icon") != ground("shown off icon"), "\(setting.testDescription), a prominent button that's off")
        // Were this to fail, the system would show the icon by itself, and `prominentRowIcon()` could go.
        #expect(try color("bare icon") == ground("bare icon"), "\(setting.testDescription), a prominent button left as it is")
    }

    /// The three prominent buttons of a list's row, each a file under the app's source root and a text of its own there.
    nonisolated static let prominentButtons: [(path: String, key: String)] = [
        ("Browser/VolumeView.swift", "browser.volume.downloadAction"),
        ("Browser/VolumeView.swift", "KeepingCurrentCopy.retry"),
        ("Browser/CompilationView.swift", "browser.compilation.readSection"),
    ]

    @Test("Each of the prominent buttons asks for its icon", arguments: prominentButtons.indices)
    func eachProminentButtonAsks(_ index: Int) throws {
        let (path, key) = Self.prominentButtons[index]
        let source = try ArchiveVisitMacToolbarFitTests.source(path), asks = ".prominentRowIcon()"
        let own = source.ranges(of: key).contains { text in
            source.range(of: asks, range: text.upperBound..<source.endIndex).map {
                !source[text.upperBound..<$0.lowerBound].contains("Button")
            } ?? false
        }
        #expect(own, "\(key)'s button in \(path) has an empty place where its icon is")
        let listed = Self.prominentButtons.filter { $0.path == path }.count
        #expect(source.components(separatedBy: asks).count - 1 == listed, "\(path) has another such button than the list says")
    }

    /// The buttons, each a file under the app's source root and a text of its own there.
    nonisolated static let buttons: [(path: String, key: String)] = [
        ("Settings/SyncDiagnosticsView.swift", "settings.syncDiag.copy"),
        ("Settings/SyncDiagnosticsView.swift", "settings.syncDiag.export"),
        ("Settings/SemanticFeedbackView.swift", "settings.semanticFeedback.export"),
        ("Settings/TagEditorView.swift", "tag.editor.merge"),
        ("ProjectContext/ProjectEditorView.swift", "project.editor.merge"),
        ("Summarization/BackgroundSummarizationSettingsView.swift", "bg.summarizer.control.start"),
        ("Browser/SubjectIndexView.swift", "subjects.detail.findDocuments"),
        ("Browser/ClustersBrowseView.swift", "browser.clusters.saveCorpus"),
        ("Browser/PersonIndexView.swift", "people.detail.findMentions"),
        ("Browser/PersonIndexView.swift", "people.detail.mergeManual"),
        ("SourceExplorer/CollectionDetailView.swift", "collection.detail.addToVisit.many"),
        ("Collections/CollectionEditorView.swift", "collection.editor.smart.link"),
        ("Collections/CollectionCompositionRows.swift", "collection.savedTemplate.saveAction.hint"),
        ("DocumentView/DocumentChangeReviewSheet.swift", "document.review.markReviewed"),
        ("Settings/IndexHealthView.swift", "indexHealth.integrity.button"),
        ("Browser/CompilationView.swift", "browser.compilation.indexNow"),
    ]

    @Test("Each of the buttons asks for it, before it's dimmed", arguments: buttons.indices)
    func eachButtonAsksForIt(_ index: Int) throws {
        let (path, key) = Self.buttons[index]
        let source = try ArchiveVisitMacToolbarFitTests.source(path)
        let texts = source.ranges(of: "\"\(key)\"")
        try #require(!texts.isEmpty, "\(path) has no \(key)")
        // The button's own chain: its label with this text in it, or the hint after it, whichever side the text is on. A menu can
        // say the same text elsewhere in the file.
        let asks = ".rowIconDims()"
        let own = texts.contains { text in
            let after = source.range(of: asks, range: text.upperBound..<source.endIndex).map { source[text.upperBound..<$0.lowerBound] }
            let before = source.range(of: asks, options: .backwards, range: source.startIndex..<text.lowerBound)
                .map { source[$0.upperBound..<text.lowerBound] }
            return [after, before].compactMap { $0 }.contains { !$0.contains("Button") && !$0.contains("Section") }
        }
        #expect(own, "\(key)'s button in \(path) keeps a blue icon when it's off")
        // Read by the environment, so it has to stand inside the `.disabled` it reads.
        #expect(source.components(separatedBy: asks).dropFirst().allSatisfy {
            $0.trimmingCharacters(in: .whitespacesAndNewlines).hasPrefix(".disabled(")
        }, "a .rowIconDims() in \(path) doesn't stand right before its .disabled")
    }

    /// The list is the app's, to the last one.
    @Test("The list has every button that asks for it")
    func theListIsWhole() throws {
        var asked: [String: Int] = [:]
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        for file in AppSourceTree.swiftFiles(in: root) {
            let count = try String(contentsOf: file, encoding: .utf8).components(separatedBy: ".rowIconDims()").count - 1
            if count > 0 { asked[file.lastPathComponent] = count }
        }
        asked["FRUSTheme.swift"] = nil
        let listed = Dictionary(grouping: Self.buttons) { String($0.path.split(separator: "/").last ?? "") }.mapValues(\.count)
        #expect(asked == listed)
    }
}

/// What a page says in place of its contents scrolls where it's taller than the page, so that its end can be read (row L198).
///
/// ## The defect it stops
/// At the largest text sizes a sentence that says what failed and what to do is taller than the room it has on an iPhone. In *Add
/// Documents* it stood between two spacers, which lost its end, and that's the part that says what to do.
///
/// The app's other pages for a failure draw the system's `ContentUnavailableView`, which scrolls by itself. This holds that too,
/// since they rest on it: the row gave four of them a scroll view of their own on the word of a still picture, and took it out.
///
/// ## Where it can fail
/// It measures one page of each kind, and reads in the source that *Add Documents* asks for its own. A new page that stands a
/// text between spacers isn't found.
///
/// Version history:
///   1.0 — 2026-12-30 (row L198): initial implementation
@Suite("What a page says scrolls where it's taller than the page", .serialized)
@MainActor
struct PageMessageRoomTests {

    /// How far a page the size of an iPhone SE's can be scrolled by a reader, in points: the most of any scroll view on it.
    private func slack(of page: some View, at size: DynamicTypeSize) async throws -> CGFloat {
        let host = try HostedView(page.frame(width: 375, height: 560).dynamicTypeSize(size), in: .init(style: .light, contrast: .normal))
        defer { host.close() }
        func scrolls(in view: UIView) -> [UIScrollView] {
            ((view as? UIScrollView).map { [$0] } ?? []) + view.subviews.flatMap { scrolls(in: $0) }
        }
        var last: CGFloat = -1, same = 0
        for _ in 0..<60 {
            try await Task.sleep(for: .milliseconds(50))
            host.window.layoutIfNeeded()
            let now = scrolls(in: host.window).filter { $0.isScrollEnabled }.map { $0.contentSize.height - $0.bounds.height }.max() ?? 0
            same = now == last ? same + 1 : 0
            if same == 4 { return now }
            last = now
        }
        return last
    }

    /// What *Add Documents* says of a volume whose documents can't be read, in its own type.
    private var words: some View {
        Text(verbatim: "The app couldn’t read this volume’s documents from this device’s index. Try again in a moment, or index the volume again if this keeps happening.")
            .font(.callout).multilineTextAlignment(.center).padding(.horizontal, 32)
    }

    @Test("At the largest text size a page's own text scrolls to its end, and at the usual one it stands as it did")
    func itsOwnText() async throws {
        let largest = try await slack(of: words.scrollingWhereShort(), at: .accessibility5)
        #expect(largest > 40, "the page can be scrolled by \(largest) points")
        let usual = try await slack(of: words.scrollingWhereShort(), at: .large)
        #expect(usual <= 0, "a page with room for its message can be scrolled by \(usual) points")
        // As the page was: a text between two spacers, which nothing scrolls.
        let bare = try await slack(of: VStack { Spacer(); words; Spacer() }, at: .accessibility5)
        #expect(bare <= 0, "a page left as it was can be scrolled by \(bare) points")
    }

    /// Were this to fail, the pages that draw the system's would need `scrollingWhereShort()`: the reader's, a collection's preview, a
    /// search that failed and a Concordance.
    @Test("At the largest text size the system's own page scrolls to its end by itself")
    func theSystemsPage() async throws {
        let page = ContentUnavailableView(
            "Failed to Load", systemImage: "exclamationmark.triangle",
            description: Text(verbatim: "This volume’s file is damaged. Remove the volume in Settings → Volumes & Storage, then download it or add it again."))
        let largest = try await slack(of: page, at: .accessibility5)
        #expect(largest > 40, "the system's page can be scrolled by \(largest) points")
        let usual = try await slack(of: page, at: .large)
        #expect(usual <= 0, "with room for its message it can be scrolled by \(usual) points")
    }

    @Test("Add Documents asks for it")
    func addDocumentsAsks() throws {
        let source = try ArchiveVisitMacToolbarFitTests.source("Collections/CollectionAddDocumentsSheet.swift")
        let place = try #require(source.range(of: "private func emptyState(_ message: String)"))
        #expect(source[place.upperBound...].prefix(420).contains(".scrollingWhereShort()"), "its message can lose its end")
    }
}
#endif

// MARK: ReduceMotionTest

struct ReduceMotionTests {

    @Test("ReduceMotionTest: layout animation does not start when reduceMotion is true")
    @MainActor
    func reduceMotionSuppressesAnimatedLayout() {
        let vm = CrossReferenceGraphViewModel(
            centralDocumentId: "d1",
            centralVolumeId:   "vol1"
        )
        // Inject enough nodes to trigger the force-directed path (>21 nodes)
        vm.displayNodes = (0..<25).map { i in
            DisplayNode(
                id: "vol1/d\(i)",
                kind: i == 0 ? .central : (i < 13 ? .inbound : .outbound),
                metadata: nil,
                isDownloaded: true
            )
        }
        vm.onCanvasSizeChanged(CGSize(width: 400, height: 400), reduceMotion: true)
        // With reduceMotion: true the layout runs synchronously — no animation task started
        #expect(!vm.isAnimatingLayout)
    }

    @Test("ReduceMotionTest: layout animation CAN start when reduceMotion is false")
    @MainActor
    func withoutReduceMotionAnimationMayStart() {
        let vm = CrossReferenceGraphViewModel(
            centralDocumentId: "d1",
            centralVolumeId:   "vol1"
        )
        vm.displayNodes = (0..<25).map { i in
            DisplayNode(
                id: "vol1/d\(i)",
                kind: i == 0 ? .central : (i < 13 ? .inbound : .outbound),
                metadata: nil,
                isDownloaded: true
            )
        }
        vm.onCanvasSizeChanged(CGSize(width: 400, height: 400), reduceMotion: false)
        // With reduceMotion: false an animated Task is launched
        #expect(vm.isAnimatingLayout)
    }

    @Test("ReduceMotionTest: standard layout (≤20 nodes) never sets isAnimatingLayout")
    @MainActor
    func standardLayoutNeverAnimates() {
        let vm = CrossReferenceGraphViewModel(
            centralDocumentId: "d1",
            centralVolumeId:   "vol1"
        )
        vm.displayNodes = (0..<10).map { i in
            DisplayNode(
                id: "vol1/d\(i)",
                kind: i == 0 ? .central : (i < 5 ? .inbound : .outbound),
                metadata: nil,
                isDownloaded: true
            )
        }
        // Both with and without reduceMotion, standard layout is synchronous
        vm.onCanvasSizeChanged(CGSize(width: 400, height: 400), reduceMotion: false)
        #expect(!vm.isAnimatingLayout)
    }
}

// MARK: - TabBarAccessibilityTests

/// Accessibility and badge behaviour tests for the iOS tab bar introduced in Sessions 43–45.
///
/// iOS-guarded where the `AppTab` type is unavailable on macOS.
///
/// Version history:
///   1.0 — Session 45: initial implementation
#if os(iOS)
@MainActor
struct TabBarAccessibilityTests {

    private let tabKey  = "frus.activeTab"
    private let visitKey = "frus.lastActivityTabVisit"

    private func cleanup() {
        UserDefaults.standard.removeObject(forKey: tabKey)
        UserDefaults.standard.removeObject(forKey: visitKey)
    }

    @Test("tabTitleRawValuesAreNonEmpty — all five AppTab cases have a non-empty rawValue")
    func tabTitleRawValuesAreNonEmpty() {
        for tab in AppTab.allCases {
            #expect(!tab.rawValue.isEmpty,
                    "AppTab.\(tab) has an empty rawValue")
        }
    }

    @Test("researchTabExists — AppTab has .research case replacing former .activity case")
    func researchTabExists() {
        // The Activity tab was replaced by Research in Session 130. Verify the case exists and
        // round-trips through the persisted seed (#316: the shared `activeTab` is gone; the seed
        // is `AppState.seedActiveTab` / `persistTabSeed`).
        AppState.persistTabSeed(.research)
        #expect(AppState.seedActiveTab == .research)
        // lastActivityTabVisit is retained in AppState for potential future badge use, but is no
        // longer stamped by any tab write.
        let state = AppState()
        let baseline = state.lastActivityTabVisit
        AppState.persistTabSeed(.browse)
        #expect(state.lastActivityTabVisit == baseline,
                "lastActivityTabVisit should not change when the tab seed is written")
    }

    @Test("settingsTabBadgeReturnsZeroWhenInfrastructureAbsent — no crash on nil pipeline or dm")
    func settingsTabBadgeReturnsZeroWhenInfrastructureAbsent() {
        // Fresh AppState has nil downloadManager and nil indexingPipeline.
        let state = AppState()
        // unindexedVolumeCount must return 0 rather than crash.
        #expect(state.unindexedVolumeCount == 0)
    }
}
#endif
