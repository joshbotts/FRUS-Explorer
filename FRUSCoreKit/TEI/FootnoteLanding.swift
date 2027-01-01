// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - FootnoteLanding

/// The script that brings the reader to the footnote a cross-reference named (#988): it scrolls the
/// note's endnote entry into view and washes it for 2.4 seconds.
///
/// **The endnote `<li>` is the target, not the popover `<aside>`.** The aside carries a bare
/// `popover` attribute, so the UA stylesheet gives it `display: none` until it is shown; an element
/// generating no boxes cannot be scrolled to, and once shown a popover is in the top layer and
/// already on screen. The `<li>` is ordinary in-flow content carrying the same note text, and it
/// lives in the footnotes section, which is emitted outside `.frus-document` — the offset engine's
/// DFS root — so nothing here can perturb a highlight coordinate. The reveal is a scroll and a class
/// toggle: no DOM node is created, split, or removed.
///
/// The app's reader runs it once a page has loaded (`_FRUSWebViewCoordinator.revealFootnote(on:)`),
/// and FRUS Explorer Light's reader host runs the same script, so a reference lands on its note
/// alike in both.
///
/// **A screen reader needs a second script,** ``focusScript(anchor:after:)``: VoiceOver isn't where the page is scrolled to.
///
/// Version history:
///   1.0 — FRUS Explorer Light: moved out of `_FRUSWebViewCoordinator.revealFootnote(on:)`, with
///          `FRUSURLSchemeHandler.revealedFootnoteGlobal`, for the web edition's reader
///   1.1 — 2026-11-08: the script's text is ``ReaderLanding``'s template, which `IndexEntryLanding`
///          shares (Lane 2 of the editors' annotations follow-ups plan); its bytes are as they were
///   1.2 — R6a (F6): the entry is scrolled to its start, not its centre (``ReaderLanding``)
///   1.3 — 2027-01-01 (row L217): ``focusScript(anchor:after:)``
public enum FootnoteLanding {

    /// The page's global holding the `id` of the footnote entry the reader was last brought to, or
    /// `null` once the reader has scrolled, tapped or typed for themselves. The app's figure retry
    /// (`FRUSURLSchemeHandler.figureRetryScript(for:)`) reads it.
    public static let revealedGlobal = "FRUSRevealedFootnote"

    /// The script for the footnote whose anchor is `anchor`, as the app's reader runs it: `true`
    /// when the page holds the note's entry, `false` when it does not.
    ///
    /// The DOM key is the `x-` branch of `FRUSRenderNode.footnoteDOMKey`; the reading view builds its
    /// serializer with no `idScope`, so there is no prefix to compose here. It is JSON-encoded rather
    /// than interpolated — the same discipline the app's `renderHighlights` uses, and the corpus
    /// contains at least one non-ASCII note id (`d89fnǁ`).
    ///
    /// - Parameter anchor: The footnote's anchor, as a cross-reference names it.
    /// - Returns: The script, or `nil` when the key cannot be encoded.
    public static func script(anchor: String) -> String? {
        ReaderLanding.literal("x-" + anchor).map(script(keyExpression:))
    }

    /// The script, with `keyExpression` where the note's DOM key goes: a JavaScript expression that
    /// evaluates to the key, such as a string literal or, for a host that has the key only when it
    /// runs, the name of a parameter of a function of its own around the script.
    ///
    /// - Parameter keyExpression: JavaScript evaluating to the note's DOM key (`"x-" + anchor`).
    /// - Returns: An expression whose value is `true` when the page holds the note's entry.
    public static func script(keyExpression: String) -> String {
        ReaderLanding.script(elementId: elementId(keyExpression), arrivedClass: "fn-arrived")
    }

    /// The script that takes a screen reader to the note's entry, for a host to run while one is on, after ``script(anchor:)``: the
    /// entry gets the keyboard's focus, and VoiceOver goes where that goes (``ReaderLanding/focusScript(element:after:)``).
    ///
    /// - Parameters:
    ///   - anchor: The footnote's anchor, as a cross-reference names it.
    ///   - milliseconds: How long the page waits. Where the document has just come up, the screen reader goes to the top of the
    ///     screen by itself, and the page has to come after that.
    /// - Returns: An expression whose value is `true` where the page has the entry, or `nil` when the key cannot be encoded.
    public static func focusScript(anchor: String, after milliseconds: Int) -> String? {
        ReaderLanding.literal("x-" + anchor).map {
            ReaderLanding.focusScript(element: "document.getElementById(\(elementId($0)))", after: milliseconds)
        }
    }

    /// The id of the note's entry, as JavaScript, from JavaScript for its DOM key.
    private static func elementId(_ keyExpression: String) -> String { "\"fnote-\" + \(keyExpression)" }
}

// MARK: - ReaderLanding

/// The one script both landings run, the footnote's (``FootnoteLanding``) and the index entry's
/// (``IndexEntryLanding``): scroll an element into view and wash it for 2.4 seconds, remembering
/// its id in the page's global for the figure retry. Written once so that what #988 measured about
/// the scroll holds for both.
///
/// Beside it, the one that takes a screen reader along (``focusScript(element:after:)``).
enum ReaderLanding {

    /// A key as a JavaScript string, encoded and never interpolated, or `nil` when it cannot be.
    static func literal(_ key: String) -> String? {
        (try? JSONEncoder().encode(key)).flatMap { String(data: $0, encoding: .utf8) }
    }

    /// The script, with `elementId` where the element's id goes, a JavaScript expression, and
    /// `arrivedClass` the class the stylesheet animates.
    static func script(elementId: String, arrivedClass: String) -> String {
        // TWO THINGS HERE ARE LOAD-BEARING, and both were found by running this script against the
        // emitted markup in a hidden page rather than by reasoning about it.
        //
        // The scroll is SYNCHRONOUS. Deferring it inside a double `requestAnimationFrame` — the
        // obvious way to wait for layout to settle — does nothing at all while `document.hidden`
        // is true, because rAF callbacks do not fire then: a background macOS window, an unfronted
        // iPad scene, a reveal arriving before the view is on screen. Measured, the rAF form left
        // `scrollY` at 0.
        //
        // And the scroll falls back to `auto` when the document is hidden, because a `smooth`
        // scroll is ANIMATED and its animation does not progress either — measured, the sync-but-
        // smooth form also left `scrollY` at 0, which is the same failure wearing a different hat.
        //
        // Both would have been invisible and permanent: `lastRevealedFootnoteAnchor` is recorded
        // whatever happens, so the reveal is never retried.
        //
        // The scroll brings the element's START into view, 30% down the window by the stylesheet's
        // `scroll-margin-block: 30vh` (on `.fn-list-item` and `.frus-list > li`), never its centre
        // (R6a, F6). Centred, an element taller than the window showed its middle with its first line
        // above the top: frus1873p1v1's index entry for De Long lists dozens of letters, and its
        // "See" references reached the middle of those letters, with no name a reader could find
        // (measured on the real page, the entry's top 592 pt above the window).
        //
        // Nothing here needs to wait for layout: the page is a `loadHTMLString` document with no
        // `@font-face`, and `didFinish` runs after it is parsed and laid out. A figure's image
        // (#1516) that is on the device is answered by the scheme handler before `didFinish`, so
        // it is laid out too, and the `scroll-margin-block` on `.fn-list-item` absorbs a small
        // late reflow.
        //
        // An image that is NOT on the device is the exception. The handler fails its request at
        // once, fetches it, and has the page ask again (`FRUSURLSchemeHandler.figureRetryScript`):
        // that image is laid out after this scroll, and a map pushes the footnotes down by far
        // more than the margin. So the entry revealed is remembered in a global the retry script
        // reads, and the retry brings it back into view once its image has loaded — unless the
        // reader has since scrolled, tapped or typed, which clears the global, because by then
        // where they are is their own choice.
        let revealed = FootnoteLanding.revealedGlobal
        return """
        (() => {
          const li = document.getElementById(\(elementId));
          if (!li) { return false; }
          const instant = document.hidden
            || window.matchMedia("(prefers-reduced-motion: reduce)").matches;
          li.scrollIntoView({ block: "start", behavior: instant ? "auto" : "smooth" });
          window.\(revealed) = li.id;
          if (!window.\(revealed)Watched) {
            window.\(revealed)Watched = true;
            const forget = () => { window.\(revealed) = null; };
            for (const type of ["wheel", "touchstart", "mousedown", "keydown"]) {
              window.addEventListener(type, forget, { capture: true, passive: true });
            }
          }
          li.classList.remove("\(arrivedClass)");
          void li.offsetWidth;
          li.classList.add("\(arrivedClass)");
          setTimeout(() => li.classList.remove("\(arrivedClass)"), 2400);
          return true;
        })()
        """
    }

    /// The script that takes a screen reader to an element the page has just been brought to, for a host to run while one is on:
    /// the element gets the keyboard's focus, and VoiceOver goes where that goes and reads on from there. It follows no scroll, so
    /// without this it stays on the link, or goes to the top of a page that has just come up.
    ///
    /// The page doesn't scroll for it, and draws no ring. An entry of a list takes no focus by itself, so it's given the means to
    /// for as long as it has it. One that has the focus already loses it first, or the same link followed again would say nothing.
    ///
    /// - Parameters:
    ///   - element: JavaScript whose value is the element, or `null` where the page has none.
    ///   - milliseconds: How long the page waits, until its own scroll and whatever the screen reader does by itself are over.
    /// - Returns: An expression whose value is `true` where the page has the element.
    static func focusScript(element: String, after milliseconds: Int) -> String {
        """
        (() => {
          const block = \(element);
          if (!block) { return false; }
          setTimeout(() => {
            if (document.activeElement === block) { block.blur(); }
            if (!block.hasAttribute("tabindex")) {
              block.setAttribute("tabindex", "-1");
              // WebKit sends no `blur` on a page that isn't in front.
              block.addEventListener("focusout", () => block.removeAttribute("tabindex"), { once: true });
            }
            block.style.outline = "none";
            block.focus({ preventScroll: true });
          }, \(milliseconds));
          return true;
        })()
        """
    }
}
