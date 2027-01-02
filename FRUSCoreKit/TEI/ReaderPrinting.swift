// Copyright 2026 The FRUS Explorer Contributors
//
// Licensed under the Apache License, Version 2.0 (the "License");
// you may not use this file except in compliance with the License.
// You may obtain a copy of the License at
//
//     http://www.apache.org/licenses/LICENSE-2.0

import Foundation

// MARK: - ReaderPrinting

/// How the reader's page prints: as it is on the screen, but always in the light palette (row L207; the owner's answer 1098), and
/// with each highlight in its color (the owner's answer 1084).
///
/// WebKit leaves what the CSS Custom Highlight API draws off the paper, and `kHighlightsJS` draws the highlights by it, so a
/// printed page had none. It leaves out a page's background too, and darkens light text only a little for it, so a page in the
/// dark palette printed its text in a pale gray, 2.05 to 1 on white.
///
/// ``script(linesUnderHighlights:)`` adds a copy of the page to the page, which only paper shows, and which paper shows alone:
/// in the light palette, with each highlight's words in `<mark>` elements. ``undoScript`` takes the copy away. **The page's own
/// text isn't touched,** so each letter keeps the place that `kOffsetEngineJS` gave it, and the reader keeps their place, their
/// selection and their highlights, also while the print panel is open. A mark in the page itself would split its text nodes,
/// and a highlight made or tapped before the marks were gone would be read at the wrong letters.
///
/// No part of the page asks for either. The app's `DocumentPrinter` runs the first before the Mac's *File ▸ Print…* opens its
/// panel, and the second once the panel has closed. In a page that a browser prints, `beforeprint` and `afterprint` are the
/// same two moments.
///
/// Version history:
///   1.0 — 2026-12-31 (row L207): initial implementation
///   1.1 — 2026-12-31 (row L216; the owner's answer 1109): a passage that needs review has the page's line over its words; and
///          the copy leaves out the wash over a passage that the reader was just brought to (`HighlightLanding`), whose place is
///          the screen's
///   1.2 — L212: an attachment that fits on a page is kept whole, a chart stays with its heading and a heading with what follows
///          it, and no document leaves a blank page after it (``breaksCSS``)
///   1.3 — L217: a table wider than the paper is set in type small enough for it, so that no column is lost and the text around it
///          keeps its size (``tablesCSS``)
public enum ReaderPrinting {

    /// The class of the copy that prints, the last element of the page's body while there is one.
    static let copyClass = "frus-paper"

    /// How wide a table can be on an ordinary page of A4, the narrower of the two common papers, in the page's own points: the paper less
    /// an inch at each side, at the four fifths of its size that WebKit prints a page. A wider one has narrower cells.
    static let paperWidth = 564

    /// The page's own two side margins together (`.frus-document`'s). A table takes them before its type is made smaller.
    static let sideMargins = 96

    /// The class of the box of a table that is fitted to the paper: one wider than the text is on an ordinary page.
    static let fittedClass = "frus-fitted"

    /// The script that adds the copy, with the highlights the page has on the screen (`window.FRUSHighlights`). Run again, it
    /// makes the copy anew.
    ///
    /// Where two highlights overlap, the words are in the color of the one drawn on top. A footnote's number is in no highlight
    /// on the screen, and in none here.
    ///
    /// The copy is on the page before the script first waits, so `beforeprint` has it. Then the script waits for the copy's
    /// images: one that the page has is there at once, and one still coming to a page just opened wasn't on the paper.
    ///
    /// - Parameter linesUnderHighlights: Whether each color but gray has its line under the words too
    ///   (`ReaderPage.highlightLinesCSS`), as the page has for a reader who turns on *Differentiate Without Color*.
    /// - Returns: An expression whose value is a promise of the number of marks the copy has, kept once each of its images has
    ///   come or failed, or after five seconds.
    public static func script(linesUnderHighlights: Bool = false) -> String {
        """
        (async () => {
          document.querySelectorAll('.\(copyClass)').forEach(copy => copy.remove());
          const textNodes = root => {
            const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT), nodes = [];
            while (walker.nextNode()) nodes.push(walker.currentNode);
            return nodes;
          };
          // The page and its copy have the same text nodes, in the same order.
          const parts = Array.from(document.body.children)
            .filter(part => part.tagName !== 'SCRIPT' && !part.classList.contains('\(HighlightLanding.washClass)'));
          const paper = document.createElement('div');
          paper.className = '\(copyClass)';
          paper.append(...parts.map(part => part.cloneNode(true)));
          const nodes = parts.flatMap(part => textNodes(part)), copies = textNodes(paper);
          const place = new Map(nodes.map((node, i) => [node, i]));

          // The highlights as the page draws them, each over the ones before it.
          const map = window.FRUSOffsets ? window.FRUSOffsets.charToNode : [];
          const page = window.FRUSHighlights || { currentHighlights: [], drawnNames: [] };
          const nameOf = h => h.isStale ? 'frus-stale' : 'frus-' + h.color;
          const order = h => page.drawnNames.indexOf(nameOf(h));
          const highlights = Array.from(page.currentHighlights).sort((a, b) => order(a) - order(b));

          // For each text node, the letters that each highlight has in it.
          const pieces = new Map();
          for (const h of highlights) {
            let first = h.startOffset, last = h.endOffset - 1;
            if (first < 0 || last >= map.length) continue;
            // A line break is a letter of the flat text, and no text node.
            while (first <= last && !place.has(map[first].node)) first++;
            while (first <= last && !place.has(map[last].node)) last--;
            if (first > last) continue;
            for (let i = place.get(map[first].node); i <= place.get(map[last].node); i++) {
              if (nodes[i].parentElement.closest('button')) continue;
              const from = nodes[i] === map[first].node ? map[first].localOffset : 0;
              const to = nodes[i] === map[last].node ? map[last].localOffset + 1 : nodes[i].length;
              if (!pieces.has(i)) pieces.set(i, []);
              pieces.get(i).push({ from, to, name: nameOf(h) });
            }
          }

          for (const [i, all] of pieces) {
            const edges = Array.from(new Set(all.flatMap(piece => [piece.from, piece.to]))).sort((a, b) => a - b);
            const runs = [];
            for (let e = 1; e < edges.length; e++) {
              const from = edges[e - 1], to = edges[e], before = runs[runs.length - 1];
              const top = all.findLast(piece => piece.from <= from && piece.to >= to);
              if (!top) continue;
              if (before && before.to === from && before.name === top.name) before.to = to;
              else runs.push({ from, to, name: top.name });
            }
            // From the last to the first, so that a cut leaves the letters before it where they are.
            for (const run of runs.reverse()) {
              copies[i].splitText(run.to);
              const words = copies[i].splitText(run.from), mark = document.createElement('mark');
              mark.className = run.name;
              words.replaceWith(mark);
              mark.append(words);
            }
          }

          // What the width of each table comes to, by its type, where it's wider than the text on an ordinary page (tablesCSS): measured
          // out of sight, since the paper's width isn't known here.
          const probe = document.createElement('div');
          probe.style.cssText = 'position: absolute; top: 0; left: 0; width: 1px; visibility: hidden';
          document.body.append(probe);
          const outermost = root => Array.from(root.querySelectorAll('.frus-table')).filter(table => !table.parentElement.closest('.frus-table'));
          const tables = parts.flatMap(outermost);
          outermost(paper).forEach((table, i) => {
            const size = parseFloat(getComputedStyle(tables[i]).fontSize);
            const width = type => {
              const other = table.cloneNode(true);
              other.style.fontSize = type + 'px';
              probe.append(other);
              const is = other.getBoundingClientRect().width;
              other.remove();
              return is;
            };
            const wide = width(size);
            if (wide <= \(paperWidth - sideMargins)) return;
            if (wide > \(paperWidth)) {
              table.querySelectorAll('td').forEach(cell => { cell.style.paddingInline = '0.3em'; });
            }
            // Small letters stand wider apart, so a table's width isn't quite in proportion to its type: it's measured near the type
            // that an ordinary page would give it.
            const line = (one, other) => {
              const at = width(one), per = (one - other) / (at - width(other));
              return [per, at - one / per];
            };
            let [per, rest] = line(size, size / 2);
            const near = Math.min(size, (\(paperWidth) - rest) * per);
            [per, rest] = line(near, near * 0.9);
            if (!(per > 0 && isFinite(per))) return;
            let box = table.closest('.table-scroll');
            if (!box) {
              box = document.createElement('div');
              box.className = 'table-scroll';
              table.replaceWith(box);
              box.append(table);
            }
            box.classList.add('\(fittedClass)');
            box.style.setProperty('--frus-wants', width(size) + 'px');
            box.style.setProperty('--frus-rest', rest + 'px');
            box.style.setProperty('--frus-per', per);
          });
          probe.remove();

          const style = document.createElement('style');
          style.textContent = `\(css(linesUnderHighlights: linesUnderHighlights))`;
          paper.prepend(style);
          document.body.append(paper);

          const coming = Array.from(paper.querySelectorAll('img')).filter(image => !image.complete);
          await Promise.race([
            Promise.all(coming.map(image => new Promise(done => {
              image.addEventListener('load', done);
              image.addEventListener('error', done);
            }))),
            new Promise(done => setTimeout(done, 5000))
          ]);
          return paper.querySelectorAll('mark').length;
        })()
        """
    }

    /// The script that takes the copy away, and does nothing where there is none.
    public static let undoScript = "document.querySelectorAll('.\(copyClass)').forEach(copy => copy.remove())"

    /// The copy's stylesheet, which stands inside it and goes with it.
    ///
    /// The tints are the ones a collection's PDF and Word file have on white paper (`HighlightTint.onWhiteHex`), and the words
    /// over them are in the highlight text color, the light palette's black. The colors are opaque, so that a mark can reach
    /// half a pixel under the one beside it: a name is a link and so a mark of its own, and where two marks only touched, a
    /// white line stood between them in the PDF.
    ///
    /// A passage that needs review has its line over the words always, as on the page.
    ///
    /// - Parameter linesUnderHighlights: Whether to write the lines under the colors too, each the page's own.
    static func css(linesUnderHighlights: Bool) -> String {
        let palette = ReaderPage.cssVariables(appearance: .light).components(separatedBy: "\n")
            .filter { $0.contains("--color-") }
            .map { "    " + $0.trimmingCharacters(in: .whitespaces) }
        let colors: [(name: String, tint: HighlightTint)] =
            HighlightColor.allCases.map { ($0.rawValue, $0.tint) } + [("stale", .needsReview)]
        let tints = colors.map { "  .\(copyClass) mark.frus-\($0.name) { background-color: #\($0.tint.onWhiteHex); }" }
        let pageLines = [ReaderPage.reviewLineCSS(appearance: .light)]
            + (linesUnderHighlights ? ReaderPage.highlightLinesCSS.components(separatedBy: "\n") : [])
        let lines = pageLines.map {
            "  " + $0.replacingOccurrences(of: "::highlight(", with: ".\(copyClass) mark.").replacingOccurrences(of: ")", with: "")
        }
        return ([
            ".\(copyClass) { display: none; }",
            "@media print {",
            "  body > :not(.\(copyClass)) { display: none; }",
            "  .\(copyClass) {",
            "    display: block;",
        ] + palette + [
            "    color: var(--color-primary);",
            "  }",
            "  .\(copyClass) mark {",
            "    color: var(--color-highlight-text);",
            "    margin: 0 -0.5px;",
            "    padding: 0 0.5px;",
            "    print-color-adjust: exact;",
            "  }",
        ] + tints + lines + [breaksCSS, tablesCSS, "}"]).joined(separator: "\n")
    }

    /// Where the copy's pages may break (L212), as a collection's web page has it (`CollectionItemHTMLRenderer.printCSS`, which
    /// gives the reasons, WebKit's own among them). The reader's page had no such rule.
    ///
    /// - **An attachment is kept whole where it fits on a page,** and so is a figure. A chart is often an attachment of its own, its
    ///   label, heading and date over it, and they stood at a page's foot with the chart on the next. A table that is one keeps its
    ///   rows whole with it: WebKit keeps no rule about a row.
    /// - **A heading stays with what follows it:** an attachment's label and heading, a list's, and the notes'. The attachments that
    ///   don't fit on a page still need it.
    /// - **The copy closes on nothing.** WebKit keeps a padding at a page's foot, and a document that ended near one had a blank page
    ///   after it.
    ///
    /// Printed 24 times, each with the text moved down by 40 px more, `frus1977-80v04` d95, with five tables and four charts, left a
    /// chart's title or a heading behind on 74 of 524 pages, and cut a row in two on 15. It takes a page more, 557 in all, and
    /// leaves none behind and cuts none (WebKit, US Letter, margins of three quarters of an inch, 2026-12-31).
    private static let breaksCSS = """
          .\(copyClass) > :last-child { padding-bottom: 0; margin-bottom: 0; }
          .\(copyClass) > :last-child > :last-child, .\(copyClass) .fn-list-item:last-child { margin-bottom: 0; }
          .\(copyClass) .attachment, .\(copyClass) .frus-figure { break-inside: avoid; }
          .\(copyClass) .attachment > strong:first-child { display: block; }
          .\(copyClass) .attachment > strong:first-child, .\(copyClass) .attachment-heading, .\(copyClass) .list-heading, .\(copyClass) .fn-section-heading { break-after: avoid; }
          @supports (font: -apple-system-body) {
            .\(copyClass) .attachment > strong:first-child, .\(copyClass) .attachment-heading, .\(copyClass) .list-heading, .\(copyClass) .fn-section-heading { break-inside: avoid; }
            .\(copyClass) .attachment > strong:first-child::after, .\(copyClass) .attachment-heading::after, .\(copyClass) .list-heading::after, .\(copyClass) .fn-section-heading::after { content: ""; display: block; height: var(--heading-room, 5rem); margin-bottom: calc(-1 * var(--heading-room, 5rem)); }
            .\(copyClass) .attachment > strong:first-child { --heading-room: 9rem; }
          }
        """

    /// The type of a table that is wider than the text on paper (L217): its own, or as much smaller as the paper's width asks, by what
    /// ``script(linesUnderHighlights:)`` measured. The paper's width decides here and not in the script, since a reader can turn the
    /// paper, or take another, in the panel.
    ///
    /// WebKit shrinks a page for the widest thing on it, to half its size at most, and cuts what is wider still. One wide table set the
    /// whole document in type of 7 points, in at least 186 documents, and 51 tables, in 36 documents, lost words. A table takes the page's
    /// side margins too, where it needs them. Of the 269 tables wider than US Letter, 258 are in type of 6 points or more,
    /// and five in type under 5 (WebKit, margins of an inch, 2026-12-31).
    ///
    /// **The box of such a table is the only container.** Only a container can go by the paper's width: in print, a media query has the
    /// window's. But a table in one can be broken wrongly. WebKit leaves room between two rows where a page ends, and an attachment that
    /// fits on a page then goes to the next one whole (``breaksCSS``). In a container the room stayed, up to a line of it, and the
    /// attachment's last line could go to another page for want of it. So a table that fits is left alone. One that's fitted, in an
    /// attachment that moves, can still have such a gap.
    private static let tablesCSS = """
          .\(copyClass) .\(fittedClass) { container-type: inline-size; margin-inline: calc(-0.5 * clamp(0px, var(--frus-wants) - 100%, \(sideMargins)px)); }
          .\(copyClass) .\(fittedClass) > .frus-table { font-size: min(0.92em, calc((100cqi - var(--frus-rest) - 1px) * var(--frus-per))); }
        """
}
