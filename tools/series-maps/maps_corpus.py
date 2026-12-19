# Copyright 2026 The FRUS Explorer Contributors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
"""Every document's dates and every editorial cross-reference, read from the TEI by the app's rules.

Ports, so the maps agree with the app's index:
  * a document is a `<div type="document">` with an `xml:id` (`DocumentIdInventory`)
  * a reference is every `<ref target>` inside a document div (`RefHarvester`), a `<note>` ancestor
    making it a footnote's, resolved by `CrossRefGrammar.resolveDestination`
  * a reference to a printed page of the SAME volume cites the document that begins on that page,
    else the first printed on it (`IndexingPipeline`, #1503). The tie-break by what the footnote
    names (#1509) is not ported: a page that several documents begin on goes to the first, which in
    the app's own measurement moves about 2,200 of 55,000 such references
  * a reference to a page of ANOTHER volume is not resolved here: `maps_data` takes those pairs from
    the bundled `resolved-edge-index.json`, which the app resolved itself
  * dates: `frus:doc-dateTime-min`/`-max` under the #1326 same-instant rule, with the day of the date's
    own bound where the date gives no time, as in the index since version 79 (#2257), and one day where
    the two are one moment, as since version 78 (#2071; `extractDateRange`)

At corpus `216cdb76` the ports reproduce the app's counts exactly: 314,616 documents, 2,714,106
references scanned, 181,907 inside documents, 77,898 document-to-document references of which
69,261 stay in their volume (`resolved-edge-index.json`'s `coverage`).
"""
import calendar
import re
from datetime import datetime
from multiprocessing import Pool

from lxml import etree

TEI = "{http://www.tei-c.org/ns/1.0}"
XMLID = "{http://www.w3.org/XML/1998/namespace}id"
FRUS = "{http://history.state.gov/frus/ns/1.0}"
INSTANT = re.compile(r"^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d+)?(Z|[+-]\d{2}:\d{2})$")
FOOTNOTE = re.compile(r"(.*d\d+[A-Za-z]?)fn[\w-]*")
INDEX_ENTRY = re.compile(r"in\d+")


def _local(tag):
    return tag[len(TEI):] if tag.startswith(TEI) else tag


# ---------------------------------------------------------------- dates (IndexingPipeline)

def full_date(iso):
    d = iso[:10] if "T" in iso else iso
    parts = d.split("-")
    if len(parts) == 1:
        return d + "-01-01"
    if len(parts) == 2:
        return d + "-01"
    return d


def end_date(iso):
    d = iso[:10] if "T" in iso else iso
    parts = d.split("-")
    if len(parts) == 1:
        return d + "-12-31"
    if len(parts) == 2:
        try:
            return "%s-%02d" % (d, calendar.monthrange(int(parts[0]), int(parts[1]))[1])
        except ValueError:
            return d + "-28"
    return d


def _instant(raw):
    if not raw or "T" not in raw or not INSTANT.match(raw):
        return None
    try:
        return datetime.fromisoformat(raw.replace("Z", "+00:00"))
    except ValueError:
        return None


def same_instant_day(inst, attr):
    """The editors' own `<date>` day where it names the same instant as the attribute (#1326)."""
    a, b = _instant(inst), _instant(attr)
    if a is None or b is None or a != b:
        return None
    return full_date(attr)


def _winning_min_date(dates):
    # each date: (when, from, to, notBefore, notAfter, inDateline), in document order
    for pick in (lambda d: d[5] and d[0], lambda d: d[5] and d[1], lambda d: d[5] and d[3],
                 lambda d: d[0]):
        for d in dates:
            v = pick(d)
            if v:
                return v, d
    return None, None


def _winning_max_date(dates):
    for pick in (lambda d: d[5] and d[2], lambda d: d[5] and d[4], lambda d: d[5] and d[0],
                 lambda d: d[0]):
        for d in dates:
            v = pick(d)
            if v:
                return v, d
    return None, None


def _winning_min(dates):
    return _winning_min_date(dates)[0]


def _winning_max(dates):
    return _winning_max_date(dates)[0]


def same_instant_bound_day(inst, attr, bounds):
    """The day of the winning `<date>`'s own bound, where the winner names no time and the bound names the
    corpus's instant (#2257, index version 79: `IndexingPipeline.sameInstantBoundDay`). `frus1872p2v5` d108's
    `when="1862"` begins the year at `notBefore="1862-01-01T00:00:00-04:56"`, which the corpus writes at -05:00
    as the last minutes of 1861."""
    if not inst or not attr or "T" in attr:
        return None
    for bound in bounds:
        day = same_instant_day(inst, bound)
        if day:
            return day
    return None


def date_range(dtmin, dtmax, dates):
    """(min, max) as `yyyy-MM-dd`, as `IndexingPipeline.extractDateRange` stores them."""
    wmin, dmin = _winning_min_date(dates)
    if dtmin:
        mn = (same_instant_day(dtmin, wmin)
              or same_instant_bound_day(dtmin, wmin, (dmin[3], dmin[1]) if dmin else ())
              or full_date(dtmin))
    else:
        mn = full_date(wmin) if wmin else None
    if dtmax:
        wmax, dmax = _winning_max_date(dates)
        mx = (same_instant_day(dtmax, wmax)
              or same_instant_bound_day(dtmax, wmax, (dmax[4], dmax[2]) if dmax else ())
              or end_date(dtmax))
        if dtmin and dtmin == dtmax and "T" in dtmax:
            # Index version 78 (#2071): two values that are one moment date the document to one day, the
            # start's. The rule above reads each end from its own <date>, so the two could part, which
            # ended frus1981-88v13 d322 the day before it began. Compared as written, as the app does;
            # a value with no time (`1982`, the whole year) names no moment and keeps its end.
            mx = mn
    else:
        wmax = _winning_max(dates)
        mx = end_date(wmax) if wmax else (end_date(mn) if mn else None)
    return mn, mx


# ---------------------------------------------------------------- references (CrossRefGrammar)

def _is_volume_id(token):
    return token.startswith("frus") and len(token) > 4 and token[4].isdigit()


def resolve(raw, vol):
    """('doc', volume, id) or ('page', volume, number), or None for what cites no document."""
    t = raw.strip(" \t ")
    if t.startswith(("http://", "https://", "mailto:")):
        return None
    v, anchor = vol, t
    if "#" in t:
        i = t.index("#")
        if t[:i]:
            v = t[:i]
        anchor = t[i + 1:]
    elif _is_volume_id(t):
        return None
    if not anchor:
        return None
    low = anchor.lower()
    if low.startswith("pg") or low.startswith("page"):
        digits = re.sub(r"^\D*", "", anchor)
        if digits and digits.isdigit():
            return ("page", v, int(digits))
        return None                       # roman and named page anchors cite no document
    if low.startswith(("fn", "note", "fig", "tbl")):
        return None
    if INDEX_ENTRY.fullmatch(anchor):
        return None
    m = FOOTNOTE.fullmatch(anchor)
    if m:
        return ("doc", v, m.group(1))
    return ("doc", v, anchor)


def _page_number(pb):
    m = re.fullmatch(r"pg_(\d+)", pb.get(XMLID) or "")
    if m:
        return int(m.group(1))
    n = (pb.get("n") or "").strip()
    return int(n) if n.isdigit() else None


def _text_without_notes(el):
    out = []

    def walk(e):
        if e.text and _local(e.tag) != "note":
            out.append(e.text)
        for c in e:
            if isinstance(c.tag, str) and _local(c.tag) != "note":
                walk(c)
            if c.tail:
                out.append(c.tail)
    walk(el)
    return re.sub(r"\s+", " ", "".join(out)).strip()


# ---------------------------------------------------------------- one volume

def read_volume(args):
    """One volume's documents and references, with its same-volume page references resolved."""
    path, vol = args
    docs, order, refs = {}, [], []
    div_stack = []
    note_depth = dateline_depth = 0
    page = None
    scanned = 0
    for ev, el in etree.iterparse(str(path), events=("start", "end"), huge_tree=True,
                                  resolve_entities=False, no_network=True, load_dtd=False):
        if not isinstance(el.tag, str):
            continue
        name = _local(el.tag)
        if ev == "start":
            if name == "div":
                is_doc = el.get("type") == "document"
                did = el.get(XMLID)
                div_stack.append(did if is_doc else None)
                if is_doc and did:
                    docs[did] = dict(n=el.get("n"), subtype=el.get("subtype"),
                                     dtmin=el.get(FRUS + "doc-dateTime-min"),
                                     dtmax=el.get(FRUS + "doc-dateTime-max"),
                                     start=page, pages=[page] if page is not None else [],
                                     dates=[], head="")
                    order.append(did)
            elif name == "note":
                note_depth += 1
            elif name == "dateline":
                dateline_depth += 1
            elif name == "pb":
                page = _page_number(el)
                cur = next((d for d in reversed(div_stack) if d), None)
                if page is not None and cur:
                    docs[cur]["pages"].append(page)
            elif name == "date":
                cur = next((d for d in reversed(div_stack) if d), None)
                if cur and note_depth == 0:
                    docs[cur]["dates"].append((el.get("when"), el.get("from"), el.get("to"),
                                               el.get("notBefore"), el.get("notAfter"),
                                               dateline_depth > 0))
            elif name == "ref":
                target = el.get("target")
                if target is not None:
                    scanned += 1
                    cur = next((d for d in reversed(div_stack) if d), None)
                    if cur:
                        refs.append((cur, target, note_depth > 0))
        else:
            if name == "div":
                did = div_stack.pop()
                if did:
                    head = el.find(TEI + "head")
                    if head is not None:
                        docs[did]["head"] = _text_without_notes(head)[:300]
                    el.clear(keep_tail=True)
            elif name == "note":
                note_depth -= 1
            elif name == "dateline":
                dateline_depth -= 1

    starting, printed = {}, {}
    for did in order:
        d = docs[did]
        if d["start"] is not None:
            starting.setdefault(d["start"], []).append(did)
        for p in dict.fromkeys(d["pages"]):
            printed.setdefault(p, []).append(did)

    id_refs, same_pages, cross_pages = [], [], []
    unresolved = 0
    for src, raw, in_note in refs:
        r = resolve(raw, vol)
        if r is None:
            continue
        if r[0] == "doc":
            id_refs.append((src, r[1], r[2], in_note))
        elif r[1] == vol:
            candidates = starting.get(r[2]) or printed.get(r[2])
            if candidates:
                same_pages.append((src, candidates[0], in_note))
            else:
                unresolved += 1
        else:
            cross_pages.append((src, r[1], r[2], in_note))

    out_docs = []
    for did in order:
        d = docs[did]
        mn, mx = date_range(d["dtmin"], d["dtmax"], d["dates"])
        out_docs.append((did, d["n"], d["subtype"], mn, mx, d["head"]))
    return dict(vol=vol, docs=out_docs, id_refs=id_refs, same_pages=same_pages,
                cross_pages=cross_pages, refs_scanned=scanned, refs_inside=len(refs),
                unresolved_same_pages=unresolved)


def read_corpus(volumes_dir, volume_ids, workers=2):
    """Every volume of `volume_ids`, the largest first so the workers finish together."""
    jobs = [(volumes_dir / (v + ".xml"), v) for v in volume_ids]
    jobs.sort(key=lambda j: -j[0].stat().st_size)
    results = []
    with Pool(workers) as pool:
        for i, r in enumerate(pool.imap_unordered(read_volume, jobs, chunksize=1)):
            results.append(r)
            if (i + 1) % 100 == 0:
                print(f"  read {i + 1} of {len(jobs)} volumes", flush=True)
    results.sort(key=lambda r: r["vol"])
    return results
