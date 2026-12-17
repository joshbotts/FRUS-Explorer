// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing, software
// distributed under the License is distributed on an "AS IS" BASIS,
// WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
// See the License for the specific language governing permissions and
// limitations under the License.

#if os(iOS)
import SwiftUI
import Testing
import UIKit
@testable import FRUSExplorer

/// The tab shell's banner is drawn in room its host sets aside, and a list inside a navigation stack ends above it
/// (#1565).
///
/// These drive `View.tabShellBanner` itself, in a real hosting controller in a window of the test host's scene: the
/// defect was in what UIKit does with an inset, which no value-level test can see. `TabShellBannerClearanceTests`
/// measures the same thing on the app's own screens; this suite is the part that runs with the unit target.
///
/// The window is 320 × 480 at the screen's origin, so its bottom edge is clear of the home indicator and the only
/// bottom safe-area inset in it is the one the banner's reserve adds.
///
/// Version history:
///   1.0 — #1565: initial implementation
///   1.1 — L136 (#2243): the room with no banner up is judged while the keyboard is down
@Suite("Tab shell banner — the room its host sets aside (#1565)")
@MainActor
struct TabShellBannerReserveTests {

    /// What a hosted view reports back, and the banner height it is told to draw.
    @Observable
    final class Probe {
        /// The banner's height. Zero draws no banner at all, as while the keyboard is up.
        var bannerHeight: CGFloat = 0
        /// The banner's frame in the window, once it has been laid out.
        var bannerFrame: CGRect = .null
        /// Whether the hosted view carries the banner's modifier at all. See ``Removable``.
        var hasShell = true
        /// Whether the tab shell says the keyboard is up. See ``KeyboardAwareShell``.
        var keyboardIsUp = false
    }

    /// A view that carries the shell's banner until the probe says otherwise, for the test that takes it away.
    private struct Removable: View {
        let probe: Probe

        var body: some View {
            if probe.hasShell {
                Color.white.tabShellBanner(keyboardIsUp: false) { ProbeBanner(probe: probe) }
            } else {
                Color.white
            }
        }
    }

    /// The banner over content whose keyboard state is the probe's, for the test that raises and lowers it (#2243).
    private struct KeyboardAwareShell: View {
        let probe: Probe

        var body: some View {
            Color.white.tabShellBanner(keyboardIsUp: probe.keyboardIsUp) { ProbeBanner(probe: probe) }
        }
    }

    /// The banner the suite draws: a block of the probe's height, or nothing.
    private struct ProbeBanner: View {
        let probe: Probe

        var body: some View {
            if probe.bannerHeight > 0 {
                Color.red
                    .frame(height: probe.bannerHeight)
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frame in
                        probe.bannerFrame = frame
                    }
            }
        }
    }

    private static let size = CGSize(width: 320, height: 480)

    /// Hosts `content` under the banner in a window, and removes the window when `body` returns.
    private func withHost<Content: View>(
        _ probe: Probe, @ViewBuilder content: () -> Content,
        body: (UIHostingController<AnyView>, UIWindow) async throws -> Void
    ) async throws {
        try await withHost(root: content().tabShellBanner(keyboardIsUp: false) { ProbeBanner(probe: probe) },
                           body: body)
    }

    /// Hosts `root` as it is in a window, and removes the window when `body` returns.
    private func withHost<Root: View>(
        root: Root, body: (UIHostingController<AnyView>, UIWindow) async throws -> Void
    ) async throws {
        let scene = try #require(
            UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
            "The test host has no window scene to lay out in")
        let controller = UIHostingController(rootView: AnyView(root))
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(origin: .zero, size: Self.size)
        window.rootViewController = controller
        window.isHidden = false
        window.layoutIfNeeded()
        defer {
            window.isHidden = true
            window.rootViewController = nil
        }
        try await body(controller, window)
    }

    /// Waits up to three seconds for `condition`, letting the main queue run between looks. The reserve is applied
    /// on a later turn of the main queue than the update that asked for it, so nothing here can be read at once.
    private func settles(_ condition: () -> Bool) async throws -> Bool {
        for _ in 0..<150 {
            if condition() { return true }
            try await Task.sleep(for: .milliseconds(20))
        }
        return condition()
    }

    /// The first collection view under `view`: the UIKit list a SwiftUI `List` is drawn by.
    private func collectionView(in view: UIView) -> UICollectionView? {
        if let found = view as? UICollectionView { return found }
        for subview in view.subviews {
            if let found = collectionView(in: subview) { return found }
        }
        return nil
    }

    /// The reserving view `View.tabShellBanner` put under `view`.
    private func reservingView(in view: UIView) -> TabShellBannerReserve.ReservingView? {
        if let found = view as? TabShellBannerReserve.ReservingView { return found }
        for subview in view.subviews {
            if let found = reservingView(in: subview) { return found }
        }
        return nil
    }

    /// Runs `body` with the room measured 50 ms after a change instead of a second, and puts the delay back.
    private func withQuickRoomChecks(_ body: () async throws -> Void) async throws {
        let delay = TabShellBannerReserve.ReservingView.roomSettleDelay
        TabShellBannerReserve.ReservingView.roomSettleDelay = 0.05
        defer { TabShellBannerReserve.ReservingView.roomSettleDelay = delay }
        try await body()
    }

    @Test("The host's bottom inset follows the banner's height, up, down and back to nothing")
    func hostInsetFollowsTheBanner() async throws {
        let probe = Probe()
        probe.bannerHeight = 40
        try await withHost(probe) {
            Color.white
        } body: { controller, _ in
            // Each height in turn. Zero is no banner at all, as while the keyboard is up (#1070): the room goes back.
            for height in [40, 64, 0, 40] as [CGFloat] {
                probe.bannerHeight = height
                let reserved = try await settles { controller.additionalSafeAreaInsets.bottom == height }
                #expect(reserved, """
                    a banner \(height) points tall left the host reserving                     \(controller.additionalSafeAreaInsets.bottom) points
                    """)
            }
        }
    }

    @Test("The banner is drawn in exactly the room set aside, at the bottom of the window")
    func bannerFillsTheReservedRoom() async throws {
        let probe = Probe()
        probe.bannerHeight = 40
        try await withHost(probe) {
            Color.white
        } body: { controller, _ in
            let expected = CGRect(x: 0, y: Self.size.height - 40, width: Self.size.width, height: 40)
            let placed = try await settles {
                controller.additionalSafeAreaInsets.bottom == 40 && probe.bannerFrame == expected
            }
            #expect(placed, "the banner is at \(probe.bannerFrame), not \(expected)")
        }
    }

    @Test("The room is given back when the view that drew the banner goes away")
    func roomIsGivenBackWithTheView() async throws {
        let probe = Probe()
        probe.bannerHeight = 40
        try await withHost(root: Removable(probe: probe)) { controller, _ in
            let reserved = try await settles { controller.additionalSafeAreaInsets.bottom == 40 }
            #expect(reserved, "a 40-point banner reserved \(controller.additionalSafeAreaInsets.bottom) points")
            probe.hasShell = false
            let givenBack = try await settles { controller.additionalSafeAreaInsets.bottom == 0 }
            #expect(givenBack, """
                with the banner's view gone the host still reserves \(controller.additionalSafeAreaInsets.bottom) \
                points
                """)
        }
    }

    @Test("A list inside a navigation stack is inset by the banner's height")
    func listInsideAStackEndsAboveTheBanner() async throws {
        let probe = Probe()
        try await withHost(probe) {
            NavigationStack {
                List(0..<60, id: \.self) { Text(verbatim: "Row \($0)") }
            }
        } body: { controller, window in
            // The control first, with no banner: the list's own bottom inset in this window.
            let drawn = try await settles { self.collectionView(in: window) != nil }
            #expect(drawn, "the hosted List drew no collection view")
            let list = try #require(collectionView(in: window))
            let bare = list.adjustedContentInset.bottom
            #expect(controller.additionalSafeAreaInsets.bottom == 0)

            probe.bannerHeight = 40
            let inset = try await settles { list.adjustedContentInset.bottom == bare + 40 }
            #expect(inset, """
                under a 40-point banner the list's bottom inset is \(list.adjustedContentInset.bottom), not                 \(bare + 40): the stack did not pass the reserve on to it
                """)
        }
    }

    // MARK: - The room against the banner (L27, F1)

    @Test("Once settled, the room measured below the content is the banner's height")
    func settledRoomIsTheBannersHeight() async throws {
        let probe = Probe()
        probe.bannerHeight = 40
        try await withQuickRoomChecks {
            try await withHost(probe) {
                Color.white
            } body: { _, window in
                let measured = try await settles {
                    let room = reservingView(in: window)?.settledRoom
                    return room?.reserve == 40 && room?.room == 40
                }
                let room = reservingView(in: window)?.settledRoom
                #expect(measured, "the room settled as \(room?.summary ?? "nothing"), not 40 points under a 40-point banner")
                #expect(room?.band == 0)
                #expect(room?.isBalanced == true)
                #expect(room?.host == "UIHostingController")
            }
        }
    }

    @Test("Room a controller above the host sets aside, later, is measured as a band below the banner, and its end too")
    func roomSetAsideAboveTheHostIsABand() async throws {
        let probe = Probe()
        probe.bannerHeight = 40
        let scene = try #require(
            UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
            "The test host has no window scene to lay out in")
        // The reading R6a left unproven (F1): a controller above the tab's host holding a bottom inset of its own. The
        // host's own reserve stays the banner's height, so only the room measured below the content can show it, and
        // only a measurement the layout starts sees it arrive after the reserve has settled.
        let above = UIViewController()
        let hosted = UIHostingController(rootView: Color.white.tabShellBanner(keyboardIsUp: false) {
            ProbeBanner(probe: probe)
        })
        above.addChild(hosted)
        above.view.addSubview(hosted.view)
        hosted.view.frame = above.view.bounds
        hosted.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        hosted.didMove(toParent: above)
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(origin: .zero, size: Self.size)
        window.rootViewController = above
        window.isHidden = false
        defer {
            window.isHidden = true
            window.rootViewController = nil
        }
        try await withQuickRoomChecks {
            let room = { reservingView(in: window)?.settledRoom }
            let settledFirst = try await settles { room()?.reserve == 40 && room()?.band == 0 }
            #expect(settledFirst, "before the controller above set any room aside: \(room()?.summary ?? "nothing")")

            above.additionalSafeAreaInsets.bottom = 30
            let banded = try await settles { room()?.reserve == 40 && room()?.band == 30 }
            #expect(banded, "the room settled as \(room()?.summary ?? "nothing"), not a 30-point band under the banner")
            #expect(hosted.additionalSafeAreaInsets.bottom == 40, "the reserve went to \(room()?.host ?? "nothing")")
            #expect(room()?.isBalanced == false)

            above.additionalSafeAreaInsets.bottom = 0
            let backAgain = try await settles { room()?.band == 0 && room()?.isBalanced == true }
            #expect(backAgain, "with the controller above's room given back: \(room()?.summary ?? "nothing")")
        }
    }

    @Test("With no banner up and the keyboard down, room below the content is a band; with the keyboard up it isn't judged (#2243)")
    func roomWithNoBannerIsABandUnlessTheKeyboardIsUp() async throws {
        let probe = Probe()
        let scene = try #require(
            UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first,
            "The test host has no window scene to lay out in")
        // #2243's shape: a blank band at the foot of the tab's content with no banner up, as the owner's iPad kept after
        // the indexing banner closed. A controller above the host holds the room, as in the test above.
        let above = UIViewController()
        let hosted = UIHostingController(rootView: KeyboardAwareShell(probe: probe))
        above.addChild(hosted)
        above.view.addSubview(hosted.view)
        hosted.view.frame = above.view.bounds
        hosted.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        hosted.didMove(toParent: above)
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(origin: .zero, size: Self.size)
        window.rootViewController = above
        window.isHidden = false
        defer {
            window.isHidden = true
            window.rootViewController = nil
        }
        try await withQuickRoomChecks {
            let room = { reservingView(in: window)?.settledRoom }
            let settledFirst = try await settles { room()?.reserve == 0 && room()?.band == 0 }
            #expect(settledFirst, "with no banner and nothing set aside: \(room()?.summary ?? "nothing")")
            #expect(room()?.isBalanced == true)

            above.additionalSafeAreaInsets.bottom = 30
            let banded = try await settles { room()?.band == 30 }
            #expect(banded, "the room settled as \(room()?.summary ?? "nothing"), not a 30-point band with no banner up")
            #expect(room()?.isBalanced == false, "a band with no banner up and the keyboard down isn't logged")

            // The keyboard up: the content's edge sits on the keyboard, and that room is the keyboard's (#1070).
            probe.keyboardIsUp = true
            let yielded = try await settles { room()?.keyboardIsUp == true && room()?.band == nil }
            #expect(yielded, "with the keyboard up: \(room()?.summary ?? "nothing")")
            #expect(room()?.isBalanced == true)

            probe.keyboardIsUp = false
            above.additionalSafeAreaInsets.bottom = 0
            let backAgain = try await settles { room()?.keyboardIsUp == false && room()?.band == 0 }
            #expect(backAgain, "with the keyboard down and the room given back: \(room()?.summary ?? "nothing")")
            #expect(room()?.isBalanced == true)
        }
    }

    @Test("The room's judgment: balanced, F1's band, a stale reserve, the keyboard, #2243's band and a tab bar at the bottom")
    func roomJudgment() {
        func room(banner: CGFloat, reserve: CGFloat, room: CGFloat?, keyboardIsUp: Bool = false) -> TabShellBannerRoom {
            TabShellBannerRoom(bannerHeight: banner, reserve: reserve, room: room, windowInset: 20,
                               host: "TabHostingController", parent: "UIKitTabBarController", keyboardIsUp: keyboardIsUp)
        }
        let balanced = room(banner: 188, reserve: 188, room: 188)
        #expect(balanced.isBalanced && balanced.band == 0)

        // The owner's PD3 frame: a 188-point banner at the top of about 322 points of room.
        let f1 = room(banner: 188, reserve: 188, room: 322)
        #expect(!f1.isBalanced && f1.band == 134)
        #expect(f1.summary == """
            banner 188.0 pt, reserve 188.0 pt on TabHostingController in UIKitTabBarController, room 322.0 pt, \
            band 134.0 pt, window inset 20.0 pt
            """)

        // A reserve left behind by a taller banner: its room is its own, and wrong for the banner drawn.
        #expect(!room(banner: 188, reserve: 322, room: 322).isBalanced)

        // The keyboard is up: no banner (#1070), and the content's edge sits on the keyboard, which is no band.
        let typing = room(banner: 0, reserve: 0, room: 502, keyboardIsUp: true)
        #expect(typing.isBalanced && typing.band == nil)
        #expect(typing.summary.hasSuffix("room 502.0 pt, no banner up, window inset 20.0 pt, keyboard up"))

        // #2243: no banner and the keyboard down. The room should be nothing, and the owner's 398 points is a band.
        let left = room(banner: 0, reserve: 0, room: 398)
        #expect(!left.isBalanced && left.band == 398)
        #expect(left.summary == """
            banner 0.0 pt, reserve 0.0 pt on TabHostingController in UIKitTabBarController, room 398.0 pt, \
            band 398.0 pt, no banner up, window inset 20.0 pt
            """)
        let none = room(banner: 0, reserve: 0, room: 0)
        #expect(none.isBalanced && none.band == 0)
        // A reserve left behind by a banner that has gone is wrong whatever the keyboard does.
        #expect(!room(banner: 0, reserve: 155, room: 0).isBalanced)
        #expect(!room(banner: 0, reserve: 155, room: 155, keyboardIsUp: true).isBalanced)
        // #1835's shape, a banner left up over the keyboard, is a band.
        #expect(!room(banner: 53.5, reserve: 53.5, room: 555.5).isBalanced)

        // A tab bar at the bottom (an iPhone): only the reserve is judged.
        #expect(room(banner: 155, reserve: 155, room: nil).isBalanced)
        #expect(!room(banner: 155, reserve: 0, room: nil).isBalanced)
        #expect(room(banner: 155, reserve: 155, room: nil).summary.contains("room not measured"))

        #expect(TabShellBannerRoom.room(windowBottom: 1032, windowInset: 20, contentBottom: 682) == 330)
        #expect(TabShellBannerRoom.typeName(of: UIHostingController(rootView: Color.white)) == "UIHostingController")
    }
}
#endif
