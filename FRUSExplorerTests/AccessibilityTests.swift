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

    @Test("VoiceOverLabelTest: DisplayNode accessibilityLabel is non-empty for all node kinds")
    func displayNodeLabelsNonEmpty() {
        let central  = DisplayNode(id: "vol1/d1", kind: .central, metadata: nil, isDownloaded: true)
        let inbound  = DisplayNode(id: "vol1/d2", kind: .inbound, metadata: nil, isDownloaded: true)
        let outbound = DisplayNode(id: "vol1/d3", kind: .outbound, metadata: nil, isDownloaded: false)
        let clIn     = DisplayNode(id: "cluster/in/vol2",  kind: .clusterInbound(volumeId: "vol2", count: 3),  metadata: nil, isDownloaded: true)
        let clOut    = DisplayNode(id: "cluster/out/vol3", kind: .clusterOutbound(volumeId: "vol3", count: 5), metadata: nil, isDownloaded: true)

        for node in [central, inbound, outbound, clIn, clOut] {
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
    /// arrive asynchronously into a `private(set)` dictionary — so a test that asked the view model
    /// saw every document at 15pt and never reached the cap. Measured before the rule was hoisted:
    /// raising that cap from 22 to 30, above the central node's fixed 24, passed unnoticed.
    ///
    /// **The invariant is not "central is biggest", and asserting that would be wrong.** A date
    /// cluster's radius climbs to a cap of exactly 24, which is the central radius, so a cluster of
    /// sixteen or more documents **ties** it. The tie is asserted rather than avoided: if either
    /// number moves, this test names which.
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

        // Volume clusters — strictly smaller, and unmoved by their membership.
        #expect(Graph.radius(for: .clusterInbound(volumeId: "v2", count: 3), connectionCount: 1) < central)
        #expect(Graph.radius(for: .clusterOutbound(volumeId: "v2", count: 300), connectionCount: 1) < central)

        // Date clusters — never larger, and equal once they hold sixteen documents.
        func dateCluster(_ count: Int) -> CGFloat {
            Graph.radius(for: .dateCluster(label: "Jun 1967", count: count, memberKeys: []),
                         connectionCount: 1)
        }
        #expect(dateCluster(2) < central)
        #expect(dateCluster(15) < central)
        #expect(dateCluster(16) == central, "the tie is reached at sixteen members")
        #expect(dateCluster(999) == central, "the date-cluster cap and the central radius diverged")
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
