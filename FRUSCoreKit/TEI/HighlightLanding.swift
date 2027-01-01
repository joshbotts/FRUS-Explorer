// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - HighlightLanding

/// The script that brings the reader to a highlighted passage, by the two places in the document's text that a highlight is
/// stored by (row L216; the owner's answer 1100): it scrolls the passage's first line to where a footnote's entry lands
/// (`FootnoteLanding`), 30% down the window, and washes the passage for 2.4 seconds.
///
/// A footnote or an index entry has an element to scroll to, and `ReaderLanding` is their one script. A highlight has none: it's
/// painted over the page's text, and the text is never cut for it. So this script asks the painter for the passage's range
/// (`buildRanges`, in `kHighlightsJS`), and WebKit for where that range is drawn. What #988 measured about the scroll holds here
/// too: it's asked for at once, and it's `auto` while the page is hidden, since neither a frame nor a smooth scroll comes then.
///
/// **A passage in a table wider than the page** is brought into sight sideways as well, whether the table slides the page or
/// slides in a box of its own: the whole of it where it fits, and its first line where it doesn't.
///
/// **No letter of the page moves, and no stored highlight does.** The wash is a block of no height at the start of the page's
/// body, outside `.frus-document`, where the offset engine counts. What it holds is painted where the passage is: a block's
/// background lies over the body's and under all text. One set behind the page with a negative `z-index` would be under the
/// body's own background, and never seen.
///
/// **A footnote that the reader was brought to is let go.** An image that comes late brings that footnote back into view until
/// the reader scrolls, taps or types on the page (`FootnoteLanding.revealedGlobal`). A row of the Research rail is none of
/// these, and the reader has gone elsewhere by it.
///
/// **A screen reader needs a second script.** VoiceOver isn't where the page is scrolled to, and a passage has no element to send
/// it to. ``focusScript(start:end:after:)`` sends it to the paragraph that the passage begins in.
///
/// Version history:
///   1.0 — 2026-12-31 (row L216): initial implementation
public enum HighlightLanding {

    /// The script for the passage between two places in the document's text, counted as `kOffsetEngineJS` counts them.
    ///
    /// - Parameters:
    ///   - start: The place of the passage's first letter.
    ///   - end: The place after its last.
    /// - Returns: An expression whose value is `true` where the page has the passage, and `false` where it has none, and nothing
    ///   moved: the places are past the text's end, or the page's text isn't there yet.
    public static func script(start: Int, end: Int) -> String {
        """
        (() => {
          let passage = null;
          try { passage = buildRanges(\(start), \(end))[0]; } catch (_) {}
          const firstLine = () => passage && Array.from(passage.getClientRects()).find(r => r.width > 0 && r.height > 0);
          if (!firstLine()) { return false; }
          // How far something that slides sideways, `width` wide and slid by `from`, has to be slid to show the passage.
          const across = (origin, from, width) => {
            const whole = passage.getBoundingClientRect(), part = whole.width + 32 > width ? firstLine() : whole;
            const start = part.left - origin, end = part.right - origin;
            if (start >= from && end <= from + width) { return from; }
            return Math.max(0, start < from ? start - 16 : Math.min(start - 16, end + 16 - width));
          };
          for (let box = passage.startContainer.parentElement; box && box !== document.body; box = box.parentElement) {
            if (box.scrollWidth > box.clientWidth && /auto|scroll/.test(getComputedStyle(box).overflowX)) {
              box.scrollLeft = across(box.getBoundingClientRect().left - box.scrollLeft, box.scrollLeft, box.clientWidth);
            }
          }
          const page = document.documentElement, origin = page.getBoundingClientRect(), shown = window.visualViewport;
          const isStill = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
          const layer = document.createElement("div"), wash = document.createElement("div");
          const whole = passage.getBoundingClientRect();
          const left = Math.max(0, whole.left - origin.left - 6);
          const right = Math.min(page.scrollWidth, whole.right - origin.left + 6);
          layer.className = "\(washClass)";
          layer.setAttribute("aria-hidden", "true");
          layer.style.cssText = "display: flow-root; height: 0;";
          wash.style.cssText = `margin: ${whole.top - origin.top - 5}px 0 0 ${left}px; width: ${right - left}px;`
            + ` height: ${whole.height + 10}px; border-radius: 6px; background-color: var(--color-accent-wash);`;
          if (!isStill) { wash.style.animation = "fn-arrived-flash 2.4s ease-out"; }
          layer.append(wash);
          window.scrollTo({
            left: across(origin.left, shown.pageLeft, shown.width),
            top: Math.max(0, firstLine().top - origin.top - shown.height * 0.3),
            behavior: isStill || document.hidden ? "auto" : "smooth"
          });
          window.\(FootnoteLanding.revealedGlobal) = null;
          document.querySelector(".\(washClass)")?.remove();
          document.body.prepend(layer);
          setTimeout(() => layer.remove(), 2400);
          return true;
        })()
        """
    }

    /// The script that takes a screen reader to the passage, for a host to run while one is on, after ``script(start:end:)``: the
    /// paragraph, list item or cell in which the passage begins gets the keyboard's focus, and VoiceOver goes where that goes and
    /// reads on from there.
    ///
    /// The page doesn't scroll for it, and draws no ring. Such an element takes no focus by itself, so it's given the means to
    /// for as long as it has it. One that has the focus already loses it first, or its second passage, or the same one chosen
    /// again, would say nothing.
    ///
    /// - Parameters:
    ///   - start: The place of the passage's first letter.
    ///   - end: The place after its last.
    ///   - milliseconds: How long the page waits. Where something that covered the page is closing, the screen reader goes to the
    ///     top of the screen by itself once it has gone, and the page has to come after that.
    /// - Returns: An expression whose value is `true` where the page has the passage.
    public static func focusScript(start: Int, end: Int, after milliseconds: Int) -> String {
        """
        (() => {
          let passage = null;
          try { passage = buildRanges(\(start), \(end))[0]; } catch (_) {}
          const block = passage && passage.startContainer.parentElement
            .closest("p, li, td, th, h1, h2, h3, h4, h5, h6, caption, figcaption, div");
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

    /// The class of the block that holds the wash, while there is one.
    static let washClass = "frus-arrived"
}
