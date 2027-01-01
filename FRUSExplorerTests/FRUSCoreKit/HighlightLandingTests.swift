// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation
import Testing
// Compiled twice: into the app's test target by Xcode, and against FRUSCoreKit alone by the
// package's FRUSCoreKitTests, where whatever needs the app sits inside `#if !SWIFT_PACKAGE`.
#if SWIFT_PACKAGE
@testable import FRUSCoreKit
#else
@testable import FRUSExplorer
#endif

// MARK: - HighlightLandingTests

/// The script that brings the reader to a highlighted passage, as the kit builds it (row L216): what it takes from the page by
/// name, which nothing but this would miss if the name changed. `HighlightLandingRenderTests` runs it in WebKit.
///
/// Version history:
///   1.0 — 2026-12-31 (row L216): initial implementation
@Suite("Highlight landing (L216)")
struct HighlightLandingTests {

    @Test("The passage's range is the painter's own, for the two places the highlight is stored by")
    func rangeIsThePainters() {
        #expect(HighlightLanding.script(start: 28_655, end: 28_689).contains("buildRanges(28655, 28689)[0]"))
        #expect(kHighlightsJS.contains("function buildRanges(start, end) {"), "the painter has no such function any more")
    }

    /// A footnote's wash is a rule on its entry, and a highlight has no element for one. The landing draws its own, from the
    /// same color and the same fade.
    @Test("The wash is a footnote's: the stylesheet has its color and its fade, and it lasts as long")
    func washIsAFootnotes() {
        let script = HighlightLanding.script(start: 1, end: 2)
        #expect(script.contains("background-color: var(--color-accent-wash);"))
        for appearance in ReaderAppearance.allCases {
            #expect(ReaderPage.cssVariables(appearance: appearance, textSize: .medium).contains("--color-accent-wash:"))
        }
        #expect(script.contains(#"wash.style.animation = "fn-arrived-flash 2.4s ease-out";"#))
        #expect(ReaderPage.documentCSS.contains("@keyframes fn-arrived-flash {"))
        #expect(ReaderPage.documentCSS.contains("animation: fn-arrived-flash 2.4s ease-out;"), "a footnote's wash has another length")
        #expect(script.contains("setTimeout(() => layer.remove(), 2400);"))
    }

    /// What #988 measured: a frame never comes while a page is hidden, and neither does a smooth scroll.
    @Test("The scroll is asked for at once, and isn't smooth on a page that's hidden or for a reader who asks for less motion")
    func scrollIsAskedForAtOnce() {
        let script = HighlightLanding.script(start: 1, end: 2)
        #expect(!script.contains("requestAnimationFrame"))
        #expect(script.contains(#"behavior: isStill || document.hidden ? "auto" : "smooth""#))
    }

    @Test("A footnote that the reader was brought to is let go, so an image that comes late doesn't take them back to it")
    func footnoteIsLetGo() {
        #expect(HighlightLanding.script(start: 1, end: 2).contains("window.\(FootnoteLanding.revealedGlobal) = null;"))
    }

    /// Which paragraph takes the focus, and what becomes of it, `HighlightLandingRenderTests` reads in WebKit.
    @Test("A screen reader is taken to the same passage, after as long as the host says, and the page doesn't scroll for it")
    func screenReaderGoesToThePassage() {
        let script = HighlightLanding.focusScript(start: 28_655, end: 28_689, after: 1_200)
        #expect(script.contains("buildRanges(28655, 28689)[0]"))
        #expect(script.contains("}, 1200);"))
        #expect(script.contains("block.focus({ preventScroll: true });"))
        #expect(!HighlightLanding.script(start: 1, end: 2).contains(".focus("), "every reader's keyboard would go to the page")
    }

    @Test("The copy that prints leaves the wash out")
    func paperHasNoWash() {
        #expect(HighlightLanding.script(start: 1, end: 2).contains(#"layer.className = "\#(HighlightLanding.washClass)";"#))
        #expect(ReaderPrinting.script().contains("!part.classList.contains('\(HighlightLanding.washClass)')"))
    }
}
