/**
 * frus-selection.js
 * FRUS Explorer WebKit text-selection → flat-text offset bridge.
 *
 * Injected as a WKUserScript (.atDocumentEnd) after the offset engine, kOffsetEngineJS.
 * The Swift source of truth is the embedded constant kSelectionJS in
 * FRUSCoreKit/TEI/ReaderAnnotationScripts.swift — keep the two in sync when editing.
 * `SelectionScriptParityTests` asserts the body below (everything after this
 * JSDoc header) is byte-identical to that constant, so they cannot drift.
 *
 * ## Purpose
 * Listens for the native `selectionchange` DOM event, maps the browser
 * selection to the flat-text offset space via FRUSOffsets.charToNode, and
 * posts the result to the Swift `selectionChanged` message handler.
 *
 * Swift receives one of:
 *   { start, end, text, rect, scale }                    — in-document selection: valid flat-text
 *                                               offsets (start >= 0, end > start) + raw text;
 *                                               create-highlight button enabled.
 *   { start: -1, end: -1, text, blockText, rect, scale } — out-of-document (footnote) selection: the
 *                                               offset engine can't map the nodes, so offsets
 *                                               are sentinel; `text` is the raw selection and
 *                                               `blockText` is the enclosing footnote body,
 *                                               used to characterise the footnote's citations.
 *                                               Highlight creation disabled; NARA lookup enabled.
 *   { start: -1, end: -1 }                     — selection cleared; button disabled.
 * `rect` = { x, y, w, h } is the selection's bounding box in web-view viewport CSS px and
 * `scale` = visualViewport.scale — together they anchor the Mac's floating selection bar. The
 * iPhone and iPad reader draws no bar since #1540 (its actions lead the system edit menu), so
 * nothing there reads them.
 *
 * A separate `selectionScrolled` message (empty body) fires, throttled to one per frame, while
 * a selection is live and the document scrolls inside the web view, OR the visual viewport changes
 * (pinch zoom, visual-viewport pan, rotation) — none of which re-fire selectionchange — so the
 * viewport-anchored bar can dismiss before its rect goes stale. Only the Mac listens since #1540.
 *
 * ## Reverse mapping
 * rangeEndpointToOffset() is the inverse of the forward-mapping used by
 * kHighlightsJS's buildRanges(). It performs a linear scan of
 * FRUSOffsets.charToNode to find the character index for a given
 * {textNode, localOffset} pair. O(n) in document length; imperceptible for
 * typical FRUS documents (< 50,000 chars) and typical selections.
 *
 * Session history:
 *   1.0 — Session 145: initial implementation
 *   1.1 — #269: footnote selections also send `text` and the enclosing `blockText`
 *          (reconciles this file with kSelectionJS, which had already added `text`)
 *   1.2 — Research rail Phase A: selections carry a bounding `rect` + `scale`, and a throttled
 *          `selectionScrolled` hide signal is posted, to anchor/dismiss the floating selection bar
 *   1.3 — Research rail Phase B: the `selectionScrolled` hide signal also fires on visualViewport
 *          resize/scroll (pinch zoom, viewport pan, rotation) so the bar dismisses when zoomed (D4)
 *   1.4 — #1371: an endpoint inside a list's heading, printed label or other non-item child (all
 *          data-skip) moves to the first mapped character after it instead of mapping to -1, so a
 *          drag that starts or ends on "(1)" stays highlightable. `user-select: none` on those
 *          parts was measured first and did not do it: `caretRangeFromPoint` still placed the
 *          caret inside the label, and `getSelection().toString()` lost the labels.
 *   1.5 — #1371 review: `firstOffsetAfter` binary-searches the document-ordered map instead of
 *          scanning it from the start, and the scope note says what the code does — a footnote
 *          marker inside a list part moves with the part; only one outside every part maps to -1.
 *   1.6 — #1495: a table's caption, drawn under data-skip above the table, is one of those parts: an
 *          endpoint inside it moves to the first cell's first letter. `listPartHolding` is renamed
 *          `drawnPartHolding`, since it no longer finds only list parts.
 *   1.7 — #1540 review round 1: an endpoint just past a mapped text node's last character maps to
 *          the offset after it instead of to -1, so a selection that ends a paragraph or stops just
 *          before a footnote marker keeps its offsets. On iPhone and iPad it had lost the colours
 *          and Excerpt from the edit menu; the Mac's bar had drawn them dimmed.
 *   1.8 — #1516: a figure (its head, image and captions) and the space drawn between two inline
 *          elements are drawn parts too, so an endpoint inside one moves to the first mapped
 *          character after it.
 *   1.9 — #2132 (L85): a footnote mark in the document's text is a drawn part too, so an endpoint
 *          on one moves to the first mapped character after it, where the mark stands, and a
 *          selection that starts or ends on a mark keeps Highlight and Excerpt. #1371 had left a
 *          mark outside every list part at -1, so the edit menu kept Look Up in NARA and Note alone.
 *   1.10 — L197 (#2370): the dagger after a dead cross-reference is a drawn part too, so a selection that
 *          starts or ends on it keeps Highlight and Excerpt. 268 of the series' links draw one in a
 *          document's text or an index; the 29 in footnotes stay at -1.
 */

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
