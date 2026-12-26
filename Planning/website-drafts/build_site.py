#!/usr/bin/env python3
# Copyright 2026 The FRUS Explorer Contributors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
"""Writes a local preview of frusexplorer.app for review (plan of record decision 101).

Nothing here is published, and nothing is a copy of record. The preview puts every page the site
is to carry in one shell standing in for Squarespace's (header, nav, footer), with a review bar on
top that switches between the coming-soon and launch versions and shows or hides review notes:

    site/index.html             Home             from Docs/Website/home.html, the copy of record
    site/tour.html              Tour             from Docs/Website/tour/tour.html (images from its img/)
    site/tour-pasted.html       Tour, as pasted  the two Code Blocks build_paste.py makes of it, in
                                                 this shell, with stand-ins for its native sections
    site/home-pasted.html       Home, as pasted  the home page's Code Block in both its versions, on
                                                 a bare page that has none of this preview's styles
    site/quick-start-ios.html   Quick start      from Docs/iOS-Quick-Start.md
    site/quick-start-mac.html   Quick start      from Docs/macOS-Quick-Start.md
    site/support.html           Support          from Docs/Support.md, the copy of record
    site/privacy.html           Privacy          from Docs/Privacy-Policy.md (the same); the
                                                 plain-language drafts these two showed until
                                                 2026-11-20 were folded into them that day
    site/review.html            The review sheet: figures recounted from the bundle, screens
                                set against the current captures, and the owner's open calls

Support, Privacy and the quick starts are rendered by Scripts/build_website_pages.py's own `body()`,
so their text is what that script would paste. Two things differ from a paste, for viewing offline:
links between the site's pages go to the files here, and the quick starts' screenshots load from
Docs/screenshots/ in this checkout rather than from raw.githubusercontent.com.

The figures in review.html are recomputed on every run from FRUSExplorer/Resources, and each is
looked for in the pages' text, so a revision that changes a number shows there.

Stdlib only. Run from anywhere:
    python3 Planning/website-drafts/build_site.py           # build once
    python3 Planning/website-drafts/build_site.py --watch   # rebuild on every save
then serve the repository root (python3 -m http.server 8765) and open
http://localhost:8765/Planning/website-drafts/site/index.html. While --watch runs, each rebuild writes
site/build-stamp.txt, and every open page, which reads it once a second through reload.js, reloads.
"""

import datetime
import html
import importlib.util
import json
import re
import subprocess
import sys
import time
import traceback
from pathlib import Path

HERE = Path(__file__).resolve().parent
REPO = HERE.parent.parent
SRC = HERE / "site-src"
# The home page and the tour, copies of record in Docs/Website/ since 2026-11-29 (the plan of record's
# decision 308), and where the preview's pages, under site/, load the tour's screens from. The
# preview is served from the repository's root, so the path climbs out of this folder.
HOME_SOURCE = REPO / "Docs" / "Website" / "home.html"
TOUR_SOURCE = REPO / "Docs" / "Website" / "tour" / "tour.html"
TOUR_IMG = "../../../Docs/Website/tour/img/"
OUT = HERE / "site"
RES = REPO / "FRUSExplorer" / "Resources"

_spec = importlib.util.spec_from_file_location("bwp", REPO / "Scripts" / "build_website_pages.py")
bwp = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(bwp)

# The site's pages, in nav order. `nav` is the label in the header; None keeps a page out of it.
PAGES = [
    ("index.html", "Home", None),
    ("tour.html", "Tour", "Tour"),
    ("quick-start-ios.html", "Quick Start", "Quick Start"),
    ("support.html", "Support", "Support"),
    ("privacy.html", "Privacy", "Privacy"),
]
# The live addresses the Markdown names, and the preview file each becomes here.
LOCAL = {
    "https://frusexplorer.app/privacy": "privacy.html",
    "https://frusexplorer.app/support": "support.html",
    "https://frusexplorer.app/quick-start-ios": "quick-start-ios.html",
    "https://frusexplorer.app/quick-start-mac": "quick-start-mac.html",
}
DISCLAIMER = (
    "FRUS Explorer is an independent, private-capacity research tool. It is not an official "
    "product of the Office of the Historian or the U.S. Department of State. Any commentary, "
    "advice, or guidance about the FRUS series in this app reflects personal views about "
    "historical research methodology and makes no interpretive claims about the history of U.S. "
    "foreign policy. Those views are not necessarily those of the Department of State or the U.S. "
    "Government. The FRUS series itself is in the public domain.")
NARA = ("FRUS Explorer is not affiliated with, endorsed by, or sponsored by the National Archives "
        "and Records Administration.")

SHELL = """<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>{title}</title>
<meta name="robots" content="noindex">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=IBM+Plex+Mono:wght@400;500&family=IBM+Plex+Sans:wght@400;500;600&family=Source+Serif+4:ital,opsz,wght@0,8..60,400;0,8..60,600;0,8..60,700;1,8..60,400&display=swap">
<link rel="stylesheet" href="site.css">
</head>
<body data-state="soon">
{bar}
<header class="site-head"><div class="inner">
  <a class="brand" href="index.html"><img src="../../../Docs/Website/tour/img/icon.png" alt="">FRUS Explorer</a>
  <nav class="site-nav" aria-label="Site">{nav}</nav>
</div></header>
<div class="soon-strip" data-show="soon"><div class="inner"><b>In review</b><span>FRUS Explorer is in App Store review for iPhone, iPad and Mac. It is not yet on the App Store.</span></div></div>
<main class="site-main"><div class="inner">
{body}
</div></main>
<footer class="site-foot"><div class="inner">
  <p>{disclaimer}</p>
  <p>{nara}</p>
  <nav aria-label="Footer"><a href="support.html">Support</a><a href="privacy.html">Privacy</a><a href="tour.html">Tour</a><a href="quick-start-ios.html">Quick start</a><a href="https://github.com/joshbotts/FRUS-Explorer">Source code</a></nav>
</div></footer>
<script src="site.js"></script>
<script src="reload.js"></script>
</body>
</html>
"""

BAR = """<div class="review-bar" role="region" aria-label="Review controls (not part of the site)"><div class="inner">
  <span><b>Review copy</b>, not published · built {built}</span>
  <span class="seg" role="group" aria-label="Page version">
    <button type="button" data-state-btn="soon" aria-pressed="true">Coming soon</button>
    <button type="button" data-state-btn="launch" aria-pressed="false">At launch</button>
  </span>
  <button class="tgl" id="notes-btn" type="button" aria-pressed="true">Review notes: on</button>
  <span class="sp"><a href="review.html">Review sheet</a></span>
</div></div>"""


def git_short():
    try:
        return subprocess.run(["git", "-C", str(REPO), "rev-parse", "--short", "HEAD"],
                              capture_output=True, text=True, check=True).stdout.strip()
    except Exception:
        return "?"


BUILT = "{} at {}".format(datetime.date.today().isoformat(), git_short())


def nav_html(current):
    out = []
    for file, _, label in PAGES:
        if not label:
            continue
        here = current == file or (file.startswith("quick-start") and current.startswith("quick-start"))
        out.append('<a href="{}"{}>{}</a>'.format(file, ' aria-current="page"' if here else "", label))
    return "".join(out)


def localize(text):
    """Points the live addresses at this preview's files, and the GitHub screenshots at this
    checkout's, so the preview reads offline and shows captures not yet merged."""
    for live, local in LOCAL.items():
        text = text.replace('href="{}'.format(live), 'href="{}'.format(local))
    return text.replace(bwp.GITHUB_RAW, "../../../")


def note(title, items):
    lis = "\n".join("    <li>{}</li>".format(i) for i in items)
    return ('<aside class="rv" data-rv>\n  <p class="rv-h">Review note · {}</p>\n  <ul>\n{}\n  </ul>\n'
            '</aside>\n'.format(html.escape(title), lis))


def page(file, title, body):
    text = SHELL.format(title=html.escape(title), bar=BAR.format(built=BUILT), nav=nav_html(file),
                        body=body, disclaimer=DISCLAIMER, nara=NARA)
    (OUT / file).write_text(text, encoding="utf-8")
    return text


def markdown_page(source, extra_class=""):
    path = REPO / source
    return '<article class="doc{}">\n{}\n</article>'.format(
        extra_class, localize(bwp.body(path.read_text(encoding="utf-8"), source)))


# ---- The tour: its own stylesheet and script, with the site's links and a review note added.

def build_tour():
    t = TOUR_SOURCE.read_text(encoding="utf-8")
    t = t.replace('src="img/', 'src="' + TOUR_IMG).replace('poster="img/', 'poster="' + TOUR_IMG)
    t = t.replace('<a class="btn" href="https://frusexplorer.app" target="_blank" rel="noopener">',
                  '<a class="btn" href="index.html">')
    t = t.replace('href="https://frusexplorer.app/support" target="_blank" rel="noopener"',
                  'href="support.html"')
    # The closing section's quick-start links name the live pages; here they open the preview's.
    for live, local in LOCAL.items():
        t = t.replace('href="{}"'.format(live), 'href="{}"'.format(local))
    # The site's pages, in the tour's own draft bar, and the review sheet.
    site_links = ('<span style="margin-left:auto;display:flex;flex-wrap:wrap;gap:4px 14px">'
                  '<a href="index.html">Home</a><a href="quick-start-ios.html">Quick Start</a>'
                  '<a href="support.html">Support</a><a href="privacy.html">Privacy</a>'
                  '<a href="review.html"><b>Review sheet</b></a></span>')
    t = re.sub(r'(<button class="toggle" id="new-toggle"[^<]*</button>)', r"\1\n    " + site_links, t, 1)
    t = t.replace("<b>Draft preview.</b>", "<b>Review copy</b>, not published · built {} ·".format(BUILT))
    rv_css = ('<style>.preview a{color:var(--note-ink)} .rv{font-family:var(--sans);font-size:14px;'
              'line-height:1.55;color:var(--note-ink);background:var(--note-bg);border:1px dashed '
              'var(--note-line);border-radius:6px;padding:12px 16px;margin:28px 0 0}.rv-h{font-weight:600;'
              'font-size:12px;letter-spacing:.1em;text-transform:uppercase;margin-bottom:6px}.rv ul{margin:0;'
              'padding-left:1.2em;display:grid;gap:4px}.rv a{color:var(--note-ink)}'
              'body.hide-notes [data-rv]{display:none!important}</style>\n')
    t = t.replace("<script>document.body", rv_css + "<script>document.body", 1)
    rv = note("Tour", [
        "<b>Source:</b> <code>Docs/Website/tour/tour.html</code>, the copy of record since 2026-11-29 (a draft "
        "here from 2026-10-27). Its closing section "
        "points to the quick starts and this site's pages.",
        "<b>Revised 2026-11-03:</b> all seventeen screens re-cropped from the build-1861 captures, and their "
        "captions, alt text and production notes brought to them. The review sheet sets each beside the crop it replaced.",
        "<b>Figures:</b> 553, 263,644 in 478 volumes, 8,637 and 314,616 all recount the same from the "
        "bundle. The counts inside captions (13,177; 9,114; 1,155; 15,000 of 16,273; 900; 103) are read off their screens.",
        "<b>Part 0 now shows the Marshall–Stalin meeting</b> (<code>frus1947v02/d127</code>, 15 April 1947), chosen "
        "after PPS 37 and five other candidates. Six kinds are its own; footnote 61's early draft, filed separately, stands "
        "for what wasn't printed, and G is the editorial note listing the conference's delegations (<code>d78</code>). "
        "No Marshall document of spring 1947 carries all seven kinds.",
        "<b>No step is a text slip any more.</b> Steps 15, 18, 19 and 20 show screens of 1.0 (1861), from sittings W1 and W2 (2026-11-20 and 21). Steps 14 and 18 gained their first screens on 2026-11-06, and step 13 the map film, re-rendered from build 51's layout.",
        "<b>Read against 1.0 (1812) on 2026-11-10</b>, which the owner expects to ship as 1.0 (1861): sixteen kinds "
        "of annotation, where it said fifteen (#1874); the Browse grid's Annotations tile in step 14's path, caption "
        "and alt text (#1884); and the map's footnote is 5, where two were numbered 4. "
        "<a href=\"tour-pasted.html\">The tour as it is pasted</a> is this page made static for Squarespace.",
        "<b>Read against 1.1 (1864) on 2026-12-03</b>, on the owner's word, for 1.1's release: Part III's "
        "introduction and steps 6, 8, 11, 12, 13, 15 and 16 name what 1.1 adds (a corpus as a batch run's "
        "scope; corpora from a graph or a range of dates, combined and subtracted; This Range; Save As; Series "
        "Maps' Chronology and Cross-References and the Your Research scopes; Chicago and Turabian as the "
        "<i>Chicago Manual of Style</i> gives them; a collection's two steps, templates, selected passages, "
        "citation style and like exports). Every figure recounts the same. Screens wait for sitting T3, on the "
        "owner's word (\"Text now, screens at T3\"): steps 8, 12, 13 and 16 carry notes saying what 1.1 "
        "changed in them.",
        "<b>Reviewed by the owner on 2026-12-11</b> (answers 506 to 509): the tour is written for a "
        "reader new to the app. Part III's introduction and step 13 name the three maps every device "
        "draws since L100, by L95's names, <i>Meaning</i>, <i>Timeline</i> and <i>Cross-References</i>, "
        "and step 13 opens with Series Maps; step 15 says \"both\", so the <i>Chicago Manual</i>'s "
        "form is Chicago's and Turabian's alone. The other 1.1 passages are as drafted.",
        "Production notes under each step stay visible with the tour's own <b>Notes</b> switch.",
    ])
    t = t.replace("<main>", "<main>\n<div class=\"inner\">" + rv + "</div>", 1)
    t = t.replace("</body>", '<script src="reload.js"></script>\n</body>', 1) if "</body>" in t \
        else t + '\n<script src="reload.js"></script>\n'
    (OUT / "tour.html").write_text(t, encoding="utf-8")
    return t


# ---- The tour as it is pasted: build_paste.py's two Code Blocks, in this shell

def paste_kit():
    """build_paste.py, loaded when a build needs it: that script loads this one for the footer's
    words, so neither names the other at its top."""
    spec = importlib.util.spec_from_file_location("build_paste", HERE / "build_paste.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


NATIVE_CSS = """<style>
.native { border: 1px dashed var(--note-line); border-radius: 6px; padding: 14px 18px; margin: 28px 0; display: grid; gap: 10px; }
.native > .tag, .pasted-tag { font: 600 11.5px/1.4 var(--sans); letter-spacing: .1em; text-transform: uppercase; color: var(--note-ink); }
.pasted-tag { margin: 28px 0 8px; }
.native h2 { font-size: 28px; }
.native video { display: block; width: 100%; height: auto; background: #0f1217; border-radius: 3px; }
.native figure { margin: 0; display: grid; gap: 8px; }
.native figcaption { font-size: 14.5px; color: var(--muted); }
.native .cta { display: flex; flex-wrap: wrap; gap: 10px 20px; align-items: center; font-family: var(--sans); font-size: 15px; }
.native .btn { background: var(--red); color: var(--paper); text-decoration: none; padding: 9px 18px; border-radius: 3px; font-weight: 600; }
.native .btn.soon { display: none; }
.soon-strip { display: none !important; }
body.hide-notes .native { border-color: transparent; padding-inline: 0; }
body.hide-notes .native > .tag, body.hide-notes .pasted-tag { display: none; }
</style>"""


def build_pasted_tour():
    """What Squarespace will show: each Code Block of the tour's page exactly as paste/ holds it,
    but for where the screens load from (this checkout, so an unmerged crop shows), in the page's
    order, with a stand-in for the film's Video block. The shell's stylesheet is not the tour's,
    so a rule a paste left unscoped, or one of the shell's that reaches into it, shows here first."""
    kit = paste_kit()
    blocks = dict(kit.tour_blocks(), **kit.tour_small_blocks())
    tour = TOUR_SOURCE.read_text(encoding="utf-8")
    film = re.search(r'<figure class="film">.*?</figure>', tour, re.S).group(0)
    film = film.replace('="img/', '="' + TOUR_IMG)
    rv = note("Tour, as pasted", [
        "<b>What this is:</b> the page's Code Blocks, each under the name of its file in "
        "<code>paste/</code> and byte for byte what that file holds, but for where the screens load "
        "from, inside this preview's shell. <a href=\"tour.html\">The draft itself</a> is the source; "
        "<code>build_paste.py</code> makes these of it, and <code>Squarespace-Entry.md</code> has the steps.",
        "<b>The coming-soon line and the closing</b> are small blocks of their own, since they are "
        "all that differs at launch: the switch above shows the page as it stands before and after. "
        "The links in them are the live site's, so they lead nowhere here.",
        "<b>The dashed box</b> stands in for the film's Video block, the page's one native block.",
        "<b>Static, for the Basic plan:</b> no script. A screen opens at full size in a new tab, "
        "the production notes and the running head are gone, and the film is out of the pasted HTML.",
    ])
    tag = '<p class="pasted-tag" data-rv>Section {} · Code Block · <code>paste/{}</code> ({:,} bytes){}</p>\n'

    def pasted(number, name, when="", state=None):
        block = blocks[name]
        text = tag.format(number, name, len(block.encode("utf-8")), when) + block.replace(
            kit.TOUR_IMAGES, TOUR_IMG)
        return '<div data-show="{}">\n{}\n</div>'.format(state, text) if state else text

    parts = [NATIVE_CSS, rv,
             pasted(1, "tour-coming-soon-line.txt", " · until release day", "soon"),
             pasted(2, "tour-block-1.txt"),
             '<div class="native"><p class="tag" data-rv>Section 3 · Video block, its caption in the '
             "block's Description (optional)</p>\n{}\n</div>".format(film),
             pasted(4, "tour-block-2.txt"),
             pasted(5, "tour-closing-coming-soon.txt", " · until release day", "soon"),
             pasted(5, "tour-closing-launch.txt", " · from release day", "launch")]
    return page("tour-pasted.html", "FRUS Explorer Tour, as pasted", "\n".join(parts))


# ---- The home page as it is pasted: one Code Block, in each of its two versions

# A page that knows nothing of the block. The preview's stylesheet holds the home page's own
# rules, so inside the shell a rule the paste had left behind would not show as missing.
BARE_PAGE = """<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{title}</title>
<meta name="robots" content="noindex">
<style>
  body {{ margin: 0; font: 16px/1.5 -apple-system, "Helvetica Neue", Arial, sans-serif; color: #222; background: #fff; }}
  .stand-in {{ max-width: 1072px; margin: 0 auto; padding: 24px 16px 56px; }}
  .stand-in-note {{ font-size: 13.5px; color: #6B4A00; background: #FFF7E6; border: 1px dashed #E8C88A; border-radius: 6px; padding: 10px 14px; margin: 0 0 8px; }}
  .stand-in-note a {{ color: inherit; }}
  .stand-in-tag {{ font-size: 11.5px; font-weight: 600; letter-spacing: .1em; text-transform: uppercase; color: #6B4A00; margin: 40px 0 14px; border-top: 2px solid #1B1B1F; padding-top: 12px; }}
</style>
</head>
<body>
<div class="stand-in">
{body}
</div>
<script src="reload.js"></script>
</body>
</html>
"""


def build_pasted_home():
    """The home page's Code Block exactly as paste/ holds each version, one under the other, on
    a page with no stylesheet of the draft's: what it brings with it is all it has."""
    blocks = paste_kit().home_blocks()
    parts = ['<p class="stand-in-note"><b>Review copy</b>, not published · built {} · the home page as it '
             'is pasted: each version of its Code Block, byte for byte, on a page that has none of this '
             'preview\'s styles. Its links are the live site\'s, so they lead nowhere here. '
             '<a href="index.html">The draft itself</a> · <a href="review.html">Review sheet</a></p>'
             .format(BUILT)]
    for name, when in (("home-coming-soon.txt", "now"), ("home-launch.txt", "from release day")):
        block = blocks[name]
        parts.append('<p class="stand-in-tag">Code Block · <code>paste/{}</code> ({:,} bytes) · {}</p>'
                     .format(name, len(block.encode("utf-8")), when))
        parts.append(block)
    footer = paste_kit().footer_block()["footer.txt"]
    parts.append('<p class="stand-in-tag">The footer of every page · Code Block · <code>paste/footer.txt</code> '
                 '({:,} bytes) · its type and colour are the site\'s, so here they are this bare page\'s</p>'
                 .format(len(footer.encode("utf-8"))))
    parts.append(footer)
    text = BARE_PAGE.format(title="FRUS Explorer Home, as pasted", body="\n".join(parts))
    (OUT / "home-pasted.html").write_text(text, encoding="utf-8")
    return text


# ---- The figures, recounted from the bundle

def figures():
    manifest = json.loads((RES / "manifest.json").read_text())
    usage = json.loads((RES / "collection-usage-index.json").read_text())["coverage"]
    edges = json.loads((RES / "resolved-edge-index.json").read_text())["coverage"]
    smap = json.loads((RES / "semantic-map-index.json").read_text())
    vectors = json.loads((RES / "semantic-vectors-index.json").read_text())
    gb = sum(v.get("sizeBytes") or 0 for v in manifest) / 1e9
    cross = edges["documentEdges"] - edges["sameVolumeEdges"]
    hub = (REPO / "FRUSExplorer/Settings/MacVolumesStorageHub.swift").read_text()
    # L20 (#1920): the hub states the index as about as much again as the XML, measured on two full
    # libraries (0.86 times in use, 1.07 after a re-index), where it said 2.8 times until then.
    ratio = "about as much again" if "plus about as much again in search index" in hub else "?"
    # People tagged, by the kit's rule (`VolumeAnnotations.carries`): at least half a volume's
    # documents link a name to its List of Persons.
    annotations = json.loads((RES / "volume-annotations-index.json").read_text())
    documents, people = (annotations["fields"].index(name) for name in ("documents", "people"))
    tagging = sum(1 for row in annotations["volumes"].values()
                  if row[1][people] and 2 * row[1][people] >= row[1][documents])
    # The layers of Editors' Annotations: the cases of the app's own table.
    axis = (REPO / "FRUSExplorer/Browser/AnnotationsAxis.swift").read_text()
    table = axis.split("enum AnnotationLayer", 1)[1].split("var id: String", 1)[0]
    layers = len(re.findall(r"^\s*case \w+\s*$", table, re.M))
    return [
        ("Volumes in the catalogue", "553", "{:,}".format(len(manifest)),
         "<code>manifest.json</code>, entries"),
        ("Corpus size", "about 3.3 GB", "{:.2f} GB".format(gb),
         "<code>manifest.json</code>, <code>sizeBytes</code> summed"),
        ("Index, against the volumes", "about as much again", ratio,
         "<code>MacVolumesStorageHub</code>'s sentence, measured on two full libraries at index version 74 for L20 (#1920)"),
        ("Source notes paired with a document", "263,644", "{:,}".format(usage["noteCount"]),
         "<code>collection-usage-index.json</code>, <code>coverage.noteCount</code>"),
        ("Volumes with source notes", "478", "{:,}".format(usage["volumesWithNotes"]),
         "the same, <code>volumesWithNotes</code>"),
        ("Cross-references between volumes", "8,637", "{:,}".format(cross),
         "<code>resolved-edge-index.json</code>: {:,} document edges less {:,} within a volume".format(
             edges["documentEdges"], edges["sameVolumeEdges"])),
        ("Documents on the semantic map", "314,616", "{:,}".format(smap["documentCount"]),
         "<code>semantic-map-index.json</code>; <code>semantic-vectors-index.json</code> reads {:,}".format(
             vectors["documentCount"])),
        ("Map regions (not stated on a page)", "—", "{:,}".format(len(smap["clusters"])),
         "<code>semantic-map-index.json</code>, <code>clusters</code>; for the map's retake"),
        ("Volumes whose editors tagged people", "288", "{:,}".format(tagging),
         "<code>volume-annotations-index.json</code> (index version {}), by the kit's rule: at least "
         "half a volume's documents link a name".format(annotations["indexVersion"])),
        ("Kinds of annotation, in words", "sixteen", "{}".format(layers),
         "the cases of <code>AnnotationLayer</code>, <code>FRUSExplorer/Browser/AnnotationsAxis.swift</code>"),
    ]


# A figure a page states in words, and the number it stands for.
IN_WORDS = {"sixteen": "16"}


def plain(text):
    text = re.sub(r"<style.*?</style>|<script.*?</script>", "", text, flags=re.S)
    return re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", " ", text)))


# ---- Screens: each tour crop, re-cut on 2026-11-03 from the build-1861 capture in Docs/screenshots/,
# beside the build 47-48 crop it replaced (kept in tour/img-builds-47-48/), with what the caption now says.

SCREENS = [
    (1, "search.jpg", "macos/search.png", "899 matches became 900. Re-cut 2026-11-06 from the screens-1861 retake (#1865): 1948–49 rows now carry classification chips (#1853, #1857)."),
    (2, "meaning.jpg", "ipad/semantic-search.png",
     "Now the project's own question under EmbeddingGemma 2, not “free and fair elections”; its re-shoot note removed. Re-cut 2026-11-06 from the screens-1861 retake (#1865): index v74."),
    (3, "truman.jpg", "ipad/browse-administrations-truman.png", "“Largest share first” became “most documents first”, as the screen says. Re-cut 2026-11-06 from the screens-1861 retake (#1865): the Browse root now shows the Editors’ Annotations door. Re-cut 2026-11-10 from sitting T1's retake for 1.0 (1812): the door is now the grid's Annotations tile (#1884)."),
    (4, "related.jpg", "ipad/related-documents.png", "Now Kennan's Long Telegram, not a Yalta document."),
    (5, "people.jpg", "ipad/people-detail.png",
     "13,174 became 13,177 documents and Active 1923–2015 became 1961–1988 (#1370, #1441); its re-shoot note removed. The entry is now a sheet over the People list. Re-cut on 2026-11-04 from the retake for the people source's new label, “FRUS + OH people data” (#1849, #1850). Re-cut 2026-11-06 from the screens-1861 retake (#1865): same sheet; the People list behind it now has the 288-volume line."),
    (6, "rail.jpg", "ipad/research-rail.png", "The tag is Containment, not Cold War Origins; the rail shows no summary yet, which the prose does not claim."),
    (7, "research.jpg", "macos/research.png", "One highlight, not two; eight documents."),
    (8, "browse.jpg", "ipad/browse-working-corpora.png",
     "Now the Early Cold War project's three searches (1,000 of 11,122 matches saved), not another project's map selections. Re-cut 2026-11-06 from the screens-1861 retake (#1865): the Browse column moved for the new door. Re-cut 2026-11-10 from sitting T1's retake for 1.0 (1812): the door is now the grid's Annotations tile (#1884)."),
    (9, "source.jpg", "ipad/source-explorer.png", "Same record; only the build in the caption. Re-cut 2026-11-06 from the screens-1861 retake (#1865): the source note now shows its Top Secret marking."),
    (9, "packet.jpg", "ipad/trip-packet.png", "Same plan, now shown as the sheet over Research."),
    (10, "analytics.jpg", "ipad/analytics.png", "Same four terms; only the build in the caption."),
    (11, "chronology.jpg", "ipad/chronology.png", "The retired editorial-notes line is gone (#1422); its re-shoot note removed."),
    (12, "graph.jpg", "ipad/cross-reference-graph.png",
     "Now document 16 of frus1952-54v02p1, after #1438, #1481 and #1764, not document 149 of frus1964-68v19; its re-shoot note removed."),
    (13, "map.jpg", "ipad/semantic-map.png", "Build 51's layout and 140 regions. The map film beside it was re-rendered from the same layout on 2026-11-06."),
    (14, "lag.jpg", "ipad/series-production.png", "Same chart, now as the sheet over Research."),
    (14, "annotations.jpg", "ipad/browse-annotations.png", "New on 2026-11-06 for 1.0’s Editors’ Annotations (#1859–#1862), from the screens-1861 sitting (#1865): the matrix pane, header cut. Read on 2026-11-10 beside sitting T1's retake for 1.0 (1812): the crop holds Who is named and the first two rows of Where it came from, where neither #1868's two new labels nor #1874's sixteenth row shows, so it was not re-cut. Re-cut on 2026-11-20 from the website row's retake on 1.0 (1861), at the same box: the axis's opening sentence is the owner's EditableContent review's (#1959), and nothing else in the crop moved."),
    (15, "cite.jpg", "ipad/cite-sheet-actions.png", "New on 2026-11-21, on the owner's word, from 1.0 (1861) on the iPad simulator: the Cite tile's sheet over the Long Telegram, in place of the text slip."),
    (16, "reader.jpg", "ipad/collections-editor.png", "The preview now opens on the collection's title page and contents."),
    (17, "table.jpg", "macos/analytics-table.png",
     "9,162 documents across 502 volumes became 9,114 across 267: the capture's Mac held 267 volumes."),
    (18, "history.jpg", "ipad/research-history.png", "New on 2026-11-06 from the screens-1861 sitting (#1865): Research ▸ History's right pane, with the slip kept below it until 2026-11-21."),
    (18, "appendix.jpg", "ipad/method-appendix-file.png", "New on 2026-11-21, on the owner's word, from 1.0 (1861) on the iPad simulator: the Markdown file Export Query Log as a Method Appendix wrote for History's seven searches, opened in the Files app, in place of the slip of its columns."),
    (19, "lookup.jpg", "ipad/citation-paste.png", "New on 2026-11-21, on the owner's word, from 1.0 (1861) on the iPad simulator: Paste Citation with the short form this step quotes, one exact match, in place of the slip of its modes and labels."),
    (19, "batch.jpg", "ipad/citation-batch.png", "New on 2026-11-20, on the owner's word, from 1.0 (1861) on the iPad simulator: Batch over the 25 footnotes of FRUS 1949, vol. I, documents 108 to 148, that cite another FRUS volume, with Needs work first on; the slip stays below it for the three modes."),
    (20, "banner.jpg", "ipad/document-change-banner.png", "New on 2026-11-21, on the owner's word: the reader's banner and amber highlight, W1's frame of 1.0 (1861) just before Review…, in place of the text slip."),
    (20, "corrected.jpg", "ipad/document-change-review.png", "New on 2026-11-20, on the owner's word, from 1.0 (1861) on the iPad simulator: the Long Telegram after Check for Corrections restored a paragraph a hand-edited copy of its volume had dropped, with a highlight made on the shorter text; the slip stays below it."),
]


# This worktree's branch can lag v2, where #1865's captures landed; date from whichever is newer.
SCREENS_BRANCH = "refs/remotes/origin/v2"


def capture_date(rel):
    dates = []
    for ref in ("HEAD", SCREENS_BRANCH):
        try:
            out = subprocess.run(["git", "-C", str(REPO), "log", "-1", "--format=%ad", "--date=short", ref, "--",
                                  "Docs/screenshots/" + rel], capture_output=True, text=True).stdout.strip()
        except Exception:
            out = ""
        if out:
            dates.append(out + ("" if ref == "HEAD" else " on v2"))
    return max(dates) if dates else "uncommitted"


def build_review(texts):
    allt = {k: plain(v) for k, v in texts.items()}
    rows = []
    for name, stated, recount, source in figures():
        bare = stated.replace("about ", "").replace(" times", "").replace(" GB", "")
        where = [k for k, v in allt.items() if bare != "—" and bare in v]
        same = (stated == "—") or (bare.replace(",", "") in recount.replace(",", "").replace("×", "")) or \
            (stated.endswith("GB") and recount.startswith(bare)) or IN_WORDS.get(stated) == recount
        status = ('<span class="st ok">matches</span>' if same and stated != "—" else
                  '<span class="st warn">for reference</span>' if stated == "—" else
                  '<span class="st bad">differs</span>')
        rows.append("<tr><td>{}</td><td class=num>{}</td><td class=num>{}</td><td>{}</td><td>{}</td><td>{}</td></tr>"
                    .format(name, stated, recount, ", ".join(where) or "—", source, status))
    shots = []
    for step, crop, cap, change in SCREENS:
        before = ("<figure><img src=\"../tour/img-builds-47-48/{0}\" alt=\"\" loading=lazy>"
                  "<figcaption>before: builds 47–48</figcaption></figure>".format(crop)
                  if (HERE / "tour" / "img-builds-47-48" / crop).exists() else
                  "<figure><figcaption>before: none, a new screen</figcaption></figure>")
        shots.append(
            "<tr><td class=num>{}</td><td><div class=shots>{}<figure><img src=\"{}{}\" alt=\"\" loading=lazy>"
            "<figcaption>now: from <code>{}</code>, committed {}</figcaption></figure></div></td><td>{}</td></tr>".format(
                step, before, TOUR_IMG, crop, cap, capture_date(cap), change))
    try:
        behind = paste_kit().stale()
        kit = ('<span class="st ok">The kit is in step with its sources.</span>' if not behind else
               '<span class="st bad">Out of step: {}. Run <code>python3 Planning/website-drafts/build_paste.py</code>.</span>'
               .format(", ".join(html.escape(path) for path in behind)))
    except Exception as problem:
        kit = '<span class="st bad">build_paste.py could not read its sources: {}</span>'.format(html.escape(str(problem)))
    body = REVIEW.format(built=BUILT, figures="\n".join(rows), shots="\n".join(shots), kit=kit)
    page("review.html", "Website review sheet", body)


REVIEW = """<div class="sheet">
<p class="mono" style="color:var(--muted)">frusexplorer.app · review sheet · built {built}</p>
<h1>The website, generated for review</h1>
<p class="lead">Every page the site is to carry, in one local preview with a stand-in for Squarespace's header and footer. Use the bar at the top to switch between the coming-soon and launch versions and to hide these notes. Nothing here is published.</p>

<section>
<h2><span class="n">1</span>The pages</h2>
<div class="pages">
  <a href="index.html"><b>Home</b><span>frusexplorer.app/ · from Docs/Website/home.html</span></a>
  <a href="home-pasted.html"><b>Home, as pasted</b><span>/ · both versions of its Code Block, on a bare page</span></a>
  <a href="tour.html"><b>Tour</b><span>/tour · from tour/tour.html</span></a>
  <a href="tour-pasted.html"><b>Tour, as pasted</b><span>/tour · the two Code Blocks of paste/, in this shell</span></a>
  <a href="quick-start-ios.html"><b>Quick start, iPad and iPhone</b><span>/quick-start-ios · Docs/iOS-Quick-Start.md</span></a>
  <a href="quick-start-mac.html"><b>Quick start, Mac</b><span>/quick-start-mac · Docs/macOS-Quick-Start.md</span></a>
  <a href="support.html"><b>Support</b><span>/support · Docs/Support.md</span></a>
  <a href="privacy.html"><b>Privacy</b><span>/privacy · Docs/Privacy-Policy.md</span></a>
</div>
<p class="sub">To revise: edit the source named on each card (for a quick start, the Markdown in <code>Docs/</code>), then run <code>python3 Planning/website-drafts/build_site.py</code> and reload.</p>
<p class="sub">To enter them into Squarespace: <code>Planning/website-drafts/Squarespace-Entry.md</code> has the owner's steps, and <code>paste/</code> the twelve files that go into Code Blocks. {kit}</p>
</section>

<section>
<h2><span class="n">2</span>Figures, recounted from the bundle</h2>
<p class="sub">Recomputed from <code>FRUSExplorer/Resources</code> on every build; “Pages” lists where the stated figure appears.</p>
<div class="tw"><table>
<thead><tr><th>Figure</th><th>Stated</th><th>Recount</th><th>Pages</th><th>Source</th><th>Status</th></tr></thead>
<tbody>
{figures}
</tbody></table></div>
</section>

<section>
<h2><span class="n">3</span>Screens in the tour</h2>
<p class="sub">Re-cropped on 2026-11-03 from the build-1861 captures in <code>Docs/screenshots/</code>, each at its old crop's width and framing, with its caption and alt text re-read against the new screen. The old crops are kept in <code>tour/img-builds-47-48/</code> for this comparison.</p>
<div class="tw"><table>
<thead><tr><th>Step</th><th>Before · now</th><th>What the caption now says</th></tr></thead>
<tbody>
{shots}
</tbody></table></div>
</section>

<section>
<h2><span class="n">4</span>What this pass changed</h2>
<ul class="plain">
  <li><b>Support draft:</b> the two quick-start links and their sentences, which the copy of record took in #1847 and #1848 after the draft, folded in plain language. Its other claims are the copy of record's.</li>
  <li><b>Privacy draft:</b> unchanged. <code>Docs/Privacy-Policy.md</code> has not moved since the draft's base, <code>1c18b51</code>.</li>
  <li><b>Home:</b> the hero, the closing section and a new “Where do I start?” answer point to the quick starts; links go to the site's own pages.</li>
  <li><b>Tour:</b> its closing links point to the quick starts and this site's pages; all seventeen screens re-cropped from build 1861, with their captions, alt text and production notes brought to the new screens (section 3); Part 0's specimen is now the record of Marshall's meeting with Stalin, 15 April 1947; and the tour no longer claims an Office “register of people”: it says the editors point each tagged name to the volume's own list of persons, and names the HistoryAtState/people repository as a partial foundation where the People step cites it.</li>
  <li><b>Editors’ Annotations, 2026-11-06, later:</b> the pages describe 1.0's new Editors’ Annotations (#1859–#1863), the People list's 288-of-553 line (#1851, #1862) and the classification markings now shown in Search and Source Explorer (#1853, #1857). The tour's figures row gains a fourth figure, 288. The proposals are in <code>Revisions-proposed-2026-11-06.md</code>, and the owner's last edits to them are folded in. On the same day the screens-1861 sitting retook the captures behind steps 1, 2, 3, 5, 8 and 9 (chips, the Browse door, the 288-volume line), and step 14 gained the Editors’ Annotations matrix and step 18 Research ▸ History; the captures merged in #1865.</li>
  <li><b>Owner's revisions, 2026-11-06:</b> both pages rewritten from the owner's Markdown copies (<code>Home-draft.md</code>, <code>Tour-draft.md</code>): the tour's step titles, Part 0's introduction and notes, the source labels' wording, and steps 6, 9, 16 and 18 restructured. Each new claim was checked against the manuals and the corpus (287 of 553 volumes tag people). Typos fixed; two claims corrected: a cross-reference to a volume not on the device offers the download rather than starting it, and Part II's privacy line names the app, since Apple can pass opted-in analytics to the developer.</li>
  <li><b>Quick starts:</b> as <code>Docs/Website/</code> renders them, unchanged.</li>
  <li><b>Read against 1.0 (1812), 2026-11-10</b>, on the owner's word that build 53 becomes 1.0 (1861) with no further features. <b>Tour:</b> sixteen kinds of annotation, where it said fifteen (#1874); step 14's path, caption and alt text name the Browse grid's Annotations tile (#1884); the map's footnote is 5, where two footnotes were numbered 4; the film's caption no longer names build 51; the closing section's quick-start links are in the source, where this preview patched them in; and the map band's footnote mark takes the band's red (6.7:1, where the page's red was 2.5:1). <b>Home:</b> no word changed. <b>Support and Privacy</b>, the drafts and the copies of record alike: the path to Volumes &amp; Storage names the Library group, and Privacy names the Quick Start on the Research tab among the links the built-in browser opens (#1848), with its date. Every figure recounts the same; section 2 now recounts 288 and sixteen as well. New: <code>build_paste.py</code>, <code>paste/</code>, <code>Squarespace-Entry.md</code> and <a href="tour-pasted.html">the tour as it is pasted</a>. The same day, on the owner's question, both quick starts were read against the build (their notice names build 1861; they name Editors’ Annotations where they list the ways to browse), and on the owner's request the home page became one Code Block in two versions, <a href="home-pasted.html">shown as pasted</a>, and then the tour's coming-soon line, its closing section and the site's footer became Code Blocks too, so that the film's Video block is the only thing entered that is not a paste.</li>
  <li><b>Read against 1.0 (1861), 2026-11-20</b>, the build submitted to App Review that day (<code>08e8bac8</code>), after #1956 to #1960. Every figure recounts the same: the bundle and the two Swift files the recount reads did not change after R5. <b>Home and the tour:</b> on the owner's word, the coming-soon lines say the app is in App Store review, where they said final testing, and Home's “When can I get it?” no longer says “before App Store review”. <b>Tour:</b> step 14's Editors’ Annotations crop re-cut from a retake, for the axis's sentence the owner's review reworded (#1959); steps 19 and 20 have their screens, captured on the owner's word. <b>Support and Privacy:</b> the plain-language drafts folded into the copies of record on the owner's word, Support without its In testing line; Privacy gains the owner's paragraph on the app's own website, dated November 20, 2026. Every other page sentence holds against #1956 to #1960: the iPad rail is still beside the text (a column now, which looks as the inspector did), the Mac's exports still go only where they are saved, and the quick starts' links were already the site's.</li>
</ul>
</section>

<section>
<h2><span class="n">5</span>Checked against the launch kit's §6</h2>
<ul class="plain">
  <li>Every page carries the not-an-official-product sentence and the full disclaimer in the footer; Support also opens with it.</li>
  <li>Every page names the National Archives only with the not-affiliated sentence in the same footer.</li>
  <li>The map (tour step 13) is labelled Experimental, says far distances mean nothing, and is marked as made by the app.</li>
  <li>Meaning search is described, never branded, and called experimental on Home, Support and the tour.</li>
  <li>history.state.gov appears only as the Office's own edition, in the tour's Cite step and Citation Lookup step; no comparison.</li>
  <li>FRUS Explorer Light is named nowhere.</li>
  <li>Counts are §9 figures, with “about” where the kit has it.</li>
</ul>
</section>

<section>
<h2><span class="n">6</span>Your calls</h2>
<ol class="calls">
  <li><b>The quick-start addresses.</b> <code>/quick-start-ios</code> and <code>/quick-start-mac</code> are still proposals (<code>Docs/Website/README.md</code>).</li>
  <li><b>Home and the tour as copies of record:</b> made on 2026-11-29 (the plan of record's decision 308), under <code>Docs/Website/</code>, with a trace per factual sentence in its README.</li>
  <li><b>Where the pasted tour's screens live.</b> The kit's blocks load them from <code>Docs/Website/tour/img/</code>. The blocks on the site have loaded them from there too since 2026-12-13, when 1.1's went up, and <code>Planning/website-drafts/tour/img/</code> was deleted on 2026-12-22, on your word (answer 825).</li>
</ol>
</section>
</div>"""


def build():
    global BUILT
    BUILT = "{} at {}".format(datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S"), git_short())
    OUT.mkdir(exist_ok=True)
    for name in ("site.css", "site.js", "reload.js"):
        (OUT / name).write_text((SRC / name).read_text(encoding="utf-8"), encoding="utf-8")
    texts = {}
    home = re.sub(r"<!--.*?-->\s*", "", HOME_SOURCE.read_text(encoding="utf-8"), count=1, flags=re.S)
    home = home.replace('src="tour/img/', 'src="' + TOUR_IMG)
    texts["Home"] = page("index.html", "FRUS Explorer", home)
    texts["Tour"] = build_tour()
    build_pasted_tour()
    build_pasted_home()
    for file, source, title, other, label in [
            ("quick-start-ios.html", "Docs/iOS-Quick-Start.md", "FRUS Explorer for iPad and iPhone — Quick Start",
             "quick-start-mac.html", "iPad and iPhone"),
            ("quick-start-mac.html", "Docs/macOS-Quick-Start.md", "FRUS Explorer for macOS — Quick Start",
             "quick-start-ios.html", "Mac")]:
        ios_first = file == "quick-start-ios.html"
        switch = ('<nav class="qs-switch" aria-label="Platform"><a href="quick-start-ios.html"{}>iPad and iPhone</a>'
                  '<a href="quick-start-mac.html"{}>Mac</a></nav>').format(
                      ' aria-current="page"' if ios_first else "", "" if ios_first else ' aria-current="page"')
        rv = note("Quick start, " + label, [
            "<b>Source:</b> <code>{}</code>, the copy of record, rendered by <code>Scripts/build_website_pages.py</code>; "
            "<code>Docs/Website/{}</code> is its paste.".format(source, file),
            "Here the screenshots load from this checkout. Published, they load from GitHub at the default "
            "branch's head, so the repository must stay public.",
            "The platform switch above the title belongs to this preview; the paste has none. Worth adding to "
            "the site as two links?",
        ])
        body = rv + switch + "\n" + bwp.GUIDE_STYLE + "\n" + markdown_page(source, " wide frus-quick-start")
        texts["Quick start, " + label] = page(file, title, body)
    texts["Support"] = page("support.html", "FRUS Explorer Support", note("Support", [
        "<b>Source:</b> <code>Docs/Support.md</code>, the copy of record, rendered by "
        "<code>Scripts/build_website_pages.py</code>; <code>Docs/Website/support.html</code> is its paste.",
        "<b>Folded 2026-11-20</b>, on the owner's word: the plain-language draft became the copy of record, "
        "without its <i>In testing</i> line, so nothing on this page changes on release day. Grade 6.0 by "
        "that day's measure, where the text it replaced read 7.8. The sentence on what TEI is has its row "
        "in <code>Docs/Website/README.md</code>.",
    ]) + markdown_page("Docs/Support.md"))
    texts["Privacy"] = page("privacy.html", "FRUS Explorer Privacy Policy", note("Privacy", [
        "<b>Source:</b> <code>Docs/Privacy-Policy.md</code>, the copy of record, rendered by "
        "<code>Scripts/build_website_pages.py</code>; <code>Docs/Website/privacy.html</code> is its paste.",
        "<b>Folded 2026-11-20</b>, on the owner's word: the plain-language draft became the copy of record, "
        "with its date and one paragraph the owner approved that day on the app's own website (Squarespace "
        "counts page visits; the site sets no analytics cookies). Grade 7.2 by that day's measure, where "
        "the text it replaced read 10.2. Every claim is traced in <code>Docs/Website/README.md</code>.",
    ]) + markdown_page("Docs/Privacy-Policy.md"))
    build_review(texts)
    (OUT / "build-stamp.txt").write_text(str(time.time_ns()), encoding="utf-8")


# The files a build reads. A change to any of them rebuilds; a change to this script or to
# Scripts/build_website_pages.py needs --watch restarted, since the running code is already loaded.
def sources():
    files = [REPO / "Docs" / "Support.md", REPO / "Docs" / "Privacy-Policy.md", TOUR_SOURCE, HOME_SOURCE,
             REPO / "Docs" / "iOS-Quick-Start.md", REPO / "Docs" / "macOS-Quick-Start.md"]
    files += sorted(SRC.glob("*")) + sorted((TOUR_SOURCE.parent / "img").glob("*"))
    return files


def stamp():
    out = {}
    for f in sources():
        try:
            out[f] = f.stat().st_mtime_ns
        except OSError:
            out[f] = None
    return out


def watch():
    code = {Path(__file__).resolve(): None, REPO / "Scripts" / "build_website_pages.py": None}
    code = {f: f.stat().st_mtime_ns for f in code}
    build()
    print("built {}; watching {} files (Ctrl-C to stop)".format(BUILT, len(sources())), flush=True)
    seen = stamp()
    while True:
        time.sleep(0.6)
        now = stamp()
        if now != seen:
            changed = [f for f in now if now[f] != seen.get(f)] + [f for f in seen if f not in now]
            time.sleep(0.2)  # let an editor finish writing
            seen = stamp()
            try:
                build()
                print("rebuilt {} ({})".format(BUILT, ", ".join(f.name for f in changed[:4])), flush=True)
            except Exception:
                traceback.print_exc()
                print("build failed; the preview keeps the last good pages. Still watching.", flush=True)
        if any(f.stat().st_mtime_ns != m for f, m in code.items()):
            print("the build code itself changed: restart --watch to use it", flush=True)
            code = {f: f.stat().st_mtime_ns for f in code}


def main():
    if "--watch" in sys.argv[1:]:
        try:
            watch()
        except KeyboardInterrupt:
            print("stopped")
        return
    build()
    for f in sorted(OUT.iterdir()):
        print("wrote", f.relative_to(REPO))


if __name__ == "__main__":
    main()
