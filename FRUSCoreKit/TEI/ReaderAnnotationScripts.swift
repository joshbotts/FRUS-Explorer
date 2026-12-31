// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - The reader's annotation scripts

// The three scripts the reader injects into its page at document end, in the main frame only and
// in this order: the flat-text offset engine (`kOffsetEngineJS`, `window.FRUSOffsets`), the
// highlights renderer (`kHighlightsJS`, `window.FRUSHighlights.render`, which reads the engine's
// map) and the selection bridge (`kSelectionJS`, which reports a selection in the engine's
// offsets). They post to three handlers the host registers: `selectionChanged`,
// `selectionScrolled` and `highlightTapped`.
//
// They are the kit's so that a host outside the app, FRUS Explorer Light's reader frame, serves
// the bytes the app injects. The app's `WKWebViewConfiguration.frusExplorerConfiguration`
// (`FRUSExplorer/TEI/FRUSWebViewConfiguration.swift`) injects them as before.
//
// Version history:
//   1.0 — Session 2026-10-24 (FRUS Explorer Light, S15a): moved here from the app's
//          `FRUSWebViewConfiguration.swift`, unchanged but public; `kOffsetEngineJS` and
//          `kHighlightsJS` were private, and `kSelectionJS` internal so its parity test could
//          read it
//   1.1 — Session 2026-10-24 (FRUS Explorer Light, S15c's follow-up): `kHighlightsJS`'s
//          `buildRanges` ends a range that ends on a `<br>` after the element, where
//          `setEnd(br, 1)` threw and the reader drew none of the document's highlights
//   1.2 — Session 2026-10-25: `kHighlightsJS`'s `buildRanges` builds no range from a negative
//          start, and `render` skips a highlight whose range throws, where one such highlight
//          left the reader drawing none of the document's; the app's unloaded copies of the
//          engine and the renderer in `FRUSExplorer/Resources/` were removed
//   1.3 — L85 (#2132): `kSelectionJS`'s `drawnPartHolding` takes a footnote mark in the
//          document's text as a drawn part, so an endpoint on one maps where the mark stands
//          instead of to -1, and a selection that starts or ends on a mark keeps Highlight and
//          Excerpt. The flat text, and so every stored highlight's offsets, are unchanged
//   1.4 — L173: `drawnPartHolding` takes a mark of the book's own ("[Translation.]") as a drawn part
//          too, now that the page draws its words. The flat text is unchanged
//   1.5 — L173 (the owner's answer 794): a tap on a highlight says where in the web view the tapped
//          letter stands, so that a host's question can point at it, and a tap just past a text's last
//          letter is on that letter, where it was read as one on the text's first
//   1.6 — L197 (#2370): `drawnPartHolding` takes the † after a dead cross-reference as a drawn part too, so
//          a selection that starts or ends on one keeps Highlight and Excerpt. The flat text is unchanged
//   1.7 — 2026-12-31 (row L207; the owner's answer 1063): a tap where two highlights overlap is on the one whose
//          color is drawn over the other's, where it was on the first in the list, the older. What a tap opens says
//          the color by name, and can change it

/// Flat-text offset engine, embedded as a Swift string constant so the script
/// is available in both the app bundle and the unit-test host without any
/// `Bundle.main` lookup.
///
/// It walks `.frus-document` depth first, as `buildFlatText(from:)` does, and sets
/// `window.FRUSOffsets` to `{ flatText, charToNode }`, or to `null` when the page has no
/// `.frus-document`. A text node adds its text and one `charToNode` entry, `{ node, localOffset }`,
/// for each UTF-16 code unit, so an entry's index is the offset a highlight stores; a `data-skip`
/// subtree adds nothing; a `<br>` adds a newline and one entry, `{ node: br, localOffset: 0 }`.
///
/// Both readers run this constant. `FRUSExplorer/Resources/frus-offset-engine.js`, named here as
/// its canonical source until 2026-10-25, was a copy that nothing loaded, and was removed then.
public let kOffsetEngineJS = """
window.FRUSOffsets = (() => {
  'use strict';
  const root = document.querySelector('.frus-document');
  if (!root) return null;
  const charToNode = [];
  let flatText = '';
  function walk(node) {
    if (node.nodeType === Node.TEXT_NODE) {
      const val = node.nodeValue;
      for (let i = 0; i < val.length; i++) {
        charToNode.push({ node: node, localOffset: i });
      }
      flatText += val;
      return;
    }
    if (node.nodeType !== Node.ELEMENT_NODE) return;
    if (node.dataset && node.dataset.skip === '1') return;
    if (node.tagName === 'BR') {
      charToNode.push({ node: node, localOffset: 0 });
      flatText += '\\n';
      return;
    }
    for (const child of node.childNodes) { walk(child); }
  }
  walk(root);
  return Object.freeze({ flatText, charToNode });
})();
"""

/// CSS Custom Highlight API renderer, embedded as a Swift string constant.
/// Must be injected AFTER `kOffsetEngineJS` because `buildRanges()` reads
/// `window.FRUSOffsets.charToNode`.
///
/// `FRUSHighlights.render(highlights)` clears the page's highlights and draws each
/// `ReaderHighlight` under `frus-<colour>`, or `frus-stale`. A highlight whose range cannot be
/// built, from offsets outside the map or a range that throws, is skipped alone.
///
/// A click on a drawn highlight that isn't stale posts `{ startOffset, endOffset, color, rect }` to
/// `highlightTapped`. `rect`, `{ x, y, w, h }`, is the box of the letter that was clicked, in the web
/// view's own points, on a page that a pinch has magnified too (L173). Where highlights overlap, it's the
/// one that is drawn on top (L207).
///
/// Both readers run this constant. `FRUSExplorer/Resources/frus-highlights.js`, named here as its
/// canonical source until 2026-10-24, was an older copy that nothing loaded, and was removed on
/// 2026-10-25.
public let kHighlightsJS = """
function buildRanges(start, end) {
  if (!window.FRUSOffsets) return [];
  const map = window.FRUSOffsets.charToNode;
  if (start < 0 || start >= map.length || end > map.length || start >= end) return [];
  const range = new Range();
  range.setStart(map[start].node, map[start].localOffset);
  const endEntry = map[end - 1];
  // A <br> is one character of the flat text and has no children, so a range that ends on one
  // ends after the element: setEnd(br, 1) throws IndexSizeError, and render() has already cleared
  // the page's highlights.
  if (endEntry.node.tagName === 'BR') range.setEndAfter(endEntry.node);
  else range.setEnd(endEntry.node, endEntry.localOffset + 1);
  return [range];
}

window.FRUSHighlights = {
  // All currently rendered highlights, stored so the click handler can
  // identify which highlight (if any) a tap falls within.
  currentHighlights: [],

  // The names the page's highlights are drawn under, in the order they're drawn: each lies over the
  // ones before it.
  drawnNames: [],

  render(highlights) {
    if (typeof CSS === 'undefined' || !CSS.highlights) return;
    CSS.highlights.clear();
    window.FRUSHighlights.currentHighlights = highlights || [];
    window.FRUSHighlights.drawnNames = [];
    if (!highlights || !highlights.length) return;
    const groups = {};
    for (const h of highlights) {
      // The page's highlights are cleared above, so a highlight whose range throws is skipped
      // alone: a throw here would leave none of them drawn.
      let ranges;
      try { ranges = buildRanges(h.startOffset, h.endOffset); } catch (_) { continue; }
      if (!ranges.length) continue;
      const key = h.isStale ? 'frus-stale' : ('frus-' + h.color);
      if (!groups[key]) groups[key] = [];
      groups[key].push(...ranges);
    }
    for (const [name, ranges] of Object.entries(groups)) {
      CSS.highlights.set(name, new Highlight(...ranges));
    }
    window.FRUSHighlights.drawnNames = Object.keys(groups);
  }
};

// Click listener: detect taps within a rendered highlight range and notify Swift.
// Uses document.caretRangeFromPoint (WebKit) to map the tap point to a character
// offset, then checks whether that offset falls inside any current highlight.
// Posts { startOffset, endOffset, color, rect } to the highlightTapped handler, where rect is the box
// of the letter that was tapped, in the web view's own points.
document.addEventListener('click', (e) => {
  // Skip if user is making a text selection (mousedown dragged)
  const sel = window.getSelection();
  if (sel && !sel.isCollapsed) return;

  if (!window.FRUSOffsets || !window.FRUSHighlights.currentHighlights.length) return;

  // Resolve the tap point to a DOM caret position
  const caretRange = document.caretRangeFromPoint(e.clientX, e.clientY);
  if (!caretRange) return;

  // Convert caret position to flat-text offset using the existing reverse-map
  const map = window.FRUSOffsets.charToNode;
  const node = caretRange.startContainer;
  let localOff = caretRange.startOffset;
  // L173: a caret just past a text node's last letter has no entry in the map (#1540). The tap was on
  // that letter, or beside it. It was read as one on the node's first letter, so a tap beside the end of
  // a paragraph asked about a highlight at its start.
  if (node.nodeType === Node.TEXT_NODE && localOff === node.length) localOff -= 1;
  let tapOffset = -1;
  for (let i = 0; i < map.length; i++) {
    if (map[i].node === node && map[i].localOffset === localOff) { tapOffset = i; break; }
  }
  if (tapOffset < 0) return;

  // The non-stale highlight whose range contains the tap offset. Where there are more, the one drawn on
  // top (L207): of the colors here the one drawn last, and of two in one color the later.
  const drawnAt = h => window.FRUSHighlights.drawnNames.indexOf('frus-' + h.color);
  const hl = window.FRUSHighlights.currentHighlights.filter(
    h => !h.isStale && tapOffset >= h.startOffset && tapOffset < h.endOffset
  ).reduce((top, h) => top && drawnAt(top) > drawnAt(h) ? top : h, null);
  if (!hl) return;

  try {
    // L173: where the letter stands in the web view, so that the host's question can point at it. Taking
    // the root's box from the letter's gives its place in the page, wherever a client box is measured
    // from, and the visual viewport says which part of the page is in view, and how large.
    const letter = buildRanges(tapOffset, tapOffset + 1)[0].getBoundingClientRect();
    const page = document.documentElement.getBoundingClientRect();
    const shown = window.visualViewport;
    webkit.messageHandlers.highlightTapped.postMessage({
      startOffset: hl.startOffset,
      endOffset:   hl.endOffset,
      color:       hl.color,
      rect: {
        x: (letter.x - page.x - shown.pageLeft) * shown.scale,
        y: (letter.y - page.y - shown.pageTop) * shown.scale,
        w: letter.width * shown.scale,
        h: letter.height * shown.scale
      }
    });
    e.stopPropagation();
  } catch (_) {}
});
"""

/// Text-selection → flat-text offset bridge, embedded as a Swift string constant.
/// Canonical source: `FRUSExplorer/Resources/frus-selection.js`
/// Keep this constant in sync with that file when making edits.
/// The JS body is byte-identical to the body of `Resources/frus-selection.js` (below its
/// JSDoc header); `SelectionScriptParityTests` pins them together.
public let kSelectionJS = """
function rangeEndpointToOffset(node, localOffset) {
  if (!window.FRUSOffsets) return -1;
  const map = window.FRUSOffsets.charToNode;
  // #1540: the map holds one entry per character, so a caret just past a text node's last
  // character has none of its own. A drag that ends a paragraph, or ends just before a footnote
  // marker or a name, puts its end there, and the whole selection fell to the footnote branch. It
  // is the offset after that last character, the endpoint buildRanges in frus-highlights.js gives a
  // highlight that ends there. Only a mapped node: a footnote's text still maps to -1.
  const atNodeEnd = node.nodeType === Node.TEXT_NODE && localOffset > 0 && localOffset === node.length;
  for (let i = 0; i < map.length; i++) {
    if (map[i].node !== node) continue;
    if (map[i].localOffset === localOffset) return i;
    if (atNodeEnd && map[i].localOffset === localOffset - 1) return i + 1;
  }
  const part = drawnPartHolding(node);
  return part ? firstOffsetAfter(part) : -1;
}
// #1371: a list's heading, its printed labels and its other non-item children are drawn under
// data-skip, so an endpoint inside one has no offset and the whole selection would fall to the
// footnote branch, losing Highlight and Excerpt. A drag from the left edge of a numbered item
// commonly starts on its label, so such an endpoint moves to the first mapped character after the
// part — the item's first letter; an end moves there too, so the selection stops just before that
// item. Only these parts, and only in the document body: a popover and the Footnotes list still
// map to -1, which is what routes a footnote selection to NARA Lookup.
// #1495: a table's caption is drawn under data-skip above the table, and a drag that starts on it
// moves the same way, to the first cell's first letter — under the same scope.
// #1516: a figure — its head, its image and its captions — and the space drawn between two inline
// elements are data-skip too, and move the same way: a drag that starts on a caption starts at the
// first letter after the figure, and one that ends on a drawn space ends before the next word.
// #2132: a footnote mark in the document's text is data-skip too, and moves the same way. It
// prints none of the flat text, so the first mapped character after it is where it stands: a
// selection that ends on it ends after the text before it, as one that ends just before it does
// (#1540), and one that starts on it starts at the text after it. A mark inside another part — a
// note in a list's head or label, or loose between a label and its item — moves to where that part
// does, since all of the part after the mark is skipped. Its popover and the Footnotes list still
// map to -1.
// L173: words of the book's own that a volume's file tags as a note ("[Translation.]") are data-skip
// too, and move the same way: a drag that starts on them starts at the text after them.
// L197, #2370: the dagger after a dead cross-reference is data-skip too, and moves the same way: a
// selection that ends on it ends after the link's words. One in a footnote still maps to -1.
function drawnPartHolding(node) {
  const el = node.nodeType === Node.ELEMENT_NODE ? node : node.parentElement;
  const part = el && el.closest('.list-heading, .list-label, .list-aside, .list-trailing, .table-caption, .frus-figure, .element-space, .fn-marker, .printed-mark, .cross-ref-broken-mark');
  if (!part || !part.closest('.frus-document')) return null;
  // Inside a skipped element that is not itself one of these parts — a footnote popover — it stays -1.
  const outer = part.parentElement && part.parentElement.closest(
    '[data-skip="1"]:not(.list-heading):not(.list-label):not(.list-aside):not(.list-trailing):not(.table-caption):not(.frus-figure):not(.element-space):not(.fn-marker):not(.printed-mark):not(.cross-ref-broken-mark)');
  return outer ? null : part;
}
// The first mapped character after `el` in document order, or the end of the flat text when
// nothing mapped follows it. The offset engine builds the map by walking the DOM in document
// order, so the characters after `el` are a suffix of it, and a binary search finds where it
// starts in O(log n) comparisons — selectionchange fires on every step of a drag, and a linear
// scan here compared every character of a long document before a late label.
function firstOffsetAfter(el) {
  const map = window.FRUSOffsets.charToNode;
  let lo = 0, hi = map.length;
  while (lo < hi) {
    const mid = (lo + hi) >> 1;
    const n = map[mid].node;
    if (!el.contains(n) && (el.compareDocumentPosition(n) & Node.DOCUMENT_POSITION_FOLLOWING)) hi = mid;
    else lo = mid + 1;
  }
  return lo;
}
function postCleared() {
  try { webkit.messageHandlers.selectionChanged.postMessage({ start: -1, end: -1 }); }
  catch (_) {}
}
// The text of the block enclosing the selection, for footnote selections whose nodes the
// offset engine can't map (so Swift's offset-based block look-around is unavailable). Prefers
// the whole footnote body — the popover `aside.footnote` or the endnote `li.fn-list-item` —
// else the nearest bounded block-level ancestor. `div`/`section` are deliberately excluded so
// this can never climb to the `.frus-document` root or the footnotes section and return the
// entire document. Falls back to the raw selected text; capped to bound the bridge payload.
function enclosingBlockText(range, fallback) {
  const node = range.commonAncestorContainer;
  const el = node.nodeType === Node.ELEMENT_NODE ? node : node.parentElement;
  if (!el) return fallback;
  const block = el.closest('aside.footnote, li.fn-list-item')
             || el.closest('figcaption, p, li, td, blockquote');
  const text = block ? block.textContent : fallback;
  return text ? text.slice(0, 5000) : fallback;
}
// The selection's bounding box in web-view viewport coordinates (CSS px) plus the visual
// viewport scale, for anchoring the Mac's floating selection bar. getBoundingClientRect is
// viewport-relative (already accounts for internal scroll); at scale 1 it maps 1:1 onto the
// web view's own point space. `scale` (visualViewport.scale) was read by the iPhone and iPad
// bar, which hid itself while pinch-zoomed; that bar is retired (#1540) and macOS never
// magnifies, so nothing reads it now.
function selectionGeometry(range) {
  const r = range.getBoundingClientRect();
  return {
    rect: { x: r.x, y: r.y, w: r.width, h: r.height },
    scale: (window.visualViewport && window.visualViewport.scale) || 1
  };
}
document.addEventListener('selectionchange', () => {
  const sel = window.getSelection();
  if (!sel || sel.isCollapsed || !window.FRUSOffsets) { postCleared(); return; }
  const range = sel.getRangeAt(0);
  const start = rangeEndpointToOffset(range.startContainer, range.startOffset);
  const end   = rangeEndpointToOffset(range.endContainer,   range.endOffset);
  const geom = selectionGeometry(range);
  if (start >= 0 && end > start) {
    // In-document selection: valid flat-text offsets + raw text. Swift derives block
    // context from the offsets (flatTextExcerpt), so no blockText is sent here.
    const text = sel.toString();
    try { webkit.messageHandlers.selectionChanged.postMessage({ start, end, text, rect: geom.rect, scale: geom.scale }); }
    catch (_) {}
  } else {
    // At least one endpoint is outside the offset map — footnote popover or footnote
    // section. The offset engine can't map these nodes, so we send sentinel offsets (-1)
    // plus the selected text AND the enclosing block text (blockText) so Swift can
    // characterise the footnote's citations. This is a text-only selection: NARA lookup is
    // available but highlight creation is not (which requires valid offsets).
    const text = sel.toString();
    if (text) {
      const blockText = enclosingBlockText(range, text);
      try { webkit.messageHandlers.selectionChanged.postMessage({ start: -1, end: -1, text, blockText, rect: geom.rect, scale: geom.scale }); }
      catch (_) {}
    } else {
      postCleared();
    }
  }
});
// A viewport-anchored floating bar goes stale when the document scrolls inside the web view,
// and `selectionchange` does NOT re-fire on scroll. Post a throttled (one-per-frame) hide
// signal while a selection is live so the bar can dismiss; capture-phase + passive so it sees
// scrolls on any inner scroller without blocking them. Only the Mac draws a bar since #1540.
let selectionScrollScheduled = false;
function scheduleSelectionScrolled() {
  if (selectionScrollScheduled) return;
  selectionScrollScheduled = true;
  requestAnimationFrame(() => {
    selectionScrollScheduled = false;
    const sel = window.getSelection();
    if (sel && !sel.isCollapsed) {
      try { webkit.messageHandlers.selectionScrolled.postMessage({}); } catch (_) {}
    }
  });
}
window.addEventListener('scroll', scheduleSelectionScrolled, { passive: true, capture: true });
// Pinch zoom, visual-viewport pan, and rotation move the selection on screen WITHOUT firing
// `scroll` or `selectionchange`; route them through the same throttled hide-signal so the
// viewport-anchored bar dismisses instead of floating over stale text (D4 zoom + rotation).
if (window.visualViewport) {
  window.visualViewport.addEventListener('resize', scheduleSelectionScrolled, { passive: true });
  window.visualViewport.addEventListener('scroll', scheduleSelectionScrolled, { passive: true });
}
"""
