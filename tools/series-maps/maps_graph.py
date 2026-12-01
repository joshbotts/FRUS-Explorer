# Copyright 2026 The FRUS Explorer Contributors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
"""The series' cross-reference graph: linked documents inside, unlinked ones on a dated rim.

Zones, from the centre out:
  * the largest connected web, laid out by DrL and turned (mirrored if that fits better) so its
    eras run clockwise as the rim's do
  * every smaller group of linked documents, in a band at the angle of its dates' circular mean:
    the smaller the group, the nearer the rim, so distance from the centre reads as isolation
  * every document with no link to or from another, on the rim, clockwise by date from 1860

The linked-only image leaves the rim out and lays the rest out on its own: the web and the band
grow into the space the rim used, so its positions are not the full map's.
"""
import hashlib
import math
import random
from datetime import date

import igraph as ig
import numpy as np
from PIL import ImageDraw
from scipy.spatial import cKDTree

import maps_style as style
from maps_style import BG, H, W, font

SS = 2                                   # supersampling
CX, CY = 1920, 1118
FULL = dict(core=600, band=(636, 862), rim=(884, 934))
LINKED = dict(core=680, band=(722, 948))
T0 = date(1860, 1, 1).toordinal()
GAP = math.radians(1.2)                  # a hair of space at 12 o'clock, where the clock starts
SEED = 18610810

# The most-cited documents, labelled as the semantic map labels its regions: each name with the
# start of the heading it must still carry, which the run checks before it draws the name. A
# document cited more than the least of these and not in the table is reported by the run, and
# belongs here once it has a name. Review this table after a release (tools/series-maps/README.md).
HUBS = {
    ("frus1941v01", "d372"): ("Atlantic Charter, 1941", "Joint Statement by President Roosevelt and Prime Minister Churchill"),
    ("frus1945Berlinv02", "d1384"): ("Potsdam communiqué, 1945", "Communiqu"),
    ("frus1945Berlinv02", "d1383"): ("Potsdam protocol, 1945", "Protocol of the Proceedings of the Berlin Conference"),
    ("frus1943v01", "d684"): ("Moscow protocol, 1943", "Protocol, Signed at Moscow, November 1, 1943"),
    ("frus1922v01", "d84"): ("Nine-Power Treaty, 1922", "Treaty between the United States of America, Belgium, the British Empire, China"),
    ("frus1923v02", "d28"): ("Treaty with Germany, 1923", "Treaty between the United States of America and Germany"),
    ("frus1945Malta", "d500"): ("Yalta communiqué, 1945", "Communiqu"),
    ("frus1922v01", "d77"): ("Five-Power Treaty, 1922", "Treaty between the United States of America, the British Empire, France, Italy, and Japan"),
    ("frus1942v01", "d18"): ("Declaration by United Nations, 1942", "Declaration by United Nations"),
    ("frus1901China", "d179"): ("Boxer Protocol, 1901", "PROTOCOLE FINAL"),
}


def _polar(theta, r):
    return CX + r * np.sin(theta), CY - r * np.cos(theta)


def render(series, out_dir, work_dir, icon, stamp_line, volume_count, linked_only=False, jpeg=False):
    """Draws and saves one of the two graphs; returns (figures, warnings, written, positions).

    `positions` is every document's place in this image's pixels, in `series["docs"]`'s order, with
    the geometry they were placed in: `(X, Y, centre, outer radius)`. The full map's is what the app
    draws (`maps_export.py`)."""
    geo = LINKED if linked_only else FULL
    docs, src, tgt, note = series["docs"], series["src"], series["tgt"], series["note"]
    n = len(docs)
    mid = np.array([(date.fromisoformat(d["min"]).toordinal() + date.fromisoformat(d["max"]).toordinal()) / 2
                    for d in docs])
    t1 = date(date.fromordinal(int(mid.max())).year + 1, 1, 1).toordinal()

    def angle_of(ordinal):
        t = np.clip((np.asarray(ordinal, dtype=np.float64) - T0) / (t1 - T0), 0, 1)
        return GAP + t * (2 * math.pi - 2 * GAP)

    theta_date = angle_of(mid)
    slot = np.array([d["slot"] for d in docs], dtype=np.int64)
    rng = np.random.default_rng(SEED)
    random.seed(SEED)                                   # igraph's own layouts draw from Python's RNG
    ig.set_random_number_generator(random)

    g = ig.Graph(n=n, edges=list(zip(src, tgt)), directed=True)
    indeg = np.array(g.indegree())
    deg = np.array(g.degree())
    u = g.as_undirected(mode="collapse")
    comps = sorted(u.connected_components(), key=len, reverse=True)
    giant = np.sort(np.array(comps[0]))
    small = [c for c in comps[1:] if len(c) > 1]
    lone = np.flatnonzero(deg == 0)
    X = np.full(n, np.nan)
    Y = np.full(n, np.nan)

    # ---- the central web: DrL (cached by its own edge list), normalised, turned to the clock
    sub_giant = u.induced_subgraph(giant.tolist())
    digest = hashlib.sha256(np.array(sorted(sub_giant.get_edgelist()), dtype=np.int64).tobytes()).hexdigest()[:16]
    cache = work_dir / f"central-web-drl-{digest}.npy"
    if cache.is_file():
        xy = np.load(cache).astype(np.float64)
    else:
        print(f"  laying out the central web of {len(giant):,} documents (DrL, a minute or two)", flush=True)
        xy = np.array(sub_giant.layout_drl().coords)
        work_dir.mkdir(parents=True, exist_ok=True)
        np.save(cache, xy)
    random.seed(SEED + 1)    # the groups' layouts below must not depend on whether DrL ran or was cached
    xy -= np.median(xy, axis=0)
    xy *= geo["core"] / np.percentile(np.hypot(xy[:, 0], xy[:, 1]), 99.7)
    best = None
    for mirror in (1, -1):
        diff = theta_date[giant] - np.arctan2(xy[:, 0] * mirror, -xy[:, 1])
        mean = np.exp(1j * diff).mean()
        if best is None or abs(mean) > best[0]:
            best = (abs(mean), mirror, float(np.angle(mean)))
    alignment, mirror, phi = best
    px = xy[:, 0] * mirror
    a = np.arctan2(px, -xy[:, 1]) + phi
    r = np.hypot(px, xy[:, 1])
    r = np.minimum(r, geo["core"] + 6 * np.log1p(np.maximum(r - geo["core"], 0)))
    X[giant], Y[giant] = _polar(a, r)

    # ---- the smaller groups: discs relaxed apart in the band, each at its dates' angle
    k_arr = np.array([len(c) for c in small])
    rho = 1.15 * np.sqrt(k_arr) + 0.7
    theta_c = np.array([float(np.angle(np.exp(1j * theta_date[np.array(c)]).mean())) % (2 * math.pi)
                        for c in small])
    inner, outer = geo["band"]
    lk = (np.log(k_arr) - math.log(2)) / max(math.log(k_arr.max()) - math.log(2), 1e-9)
    centre = outer - 14 - lk * (outer - inner - 40)
    half = np.where(k_arr == 2, 13.0, np.where(k_arr <= 4, 10.0, 7.0))
    lo, hi = centre - half, centre + half
    rad_c = rng.uniform(lo, hi)
    th = theta_c.copy()
    for _ in range(60):
        P = np.stack(_polar(th, rad_c), axis=1)
        pairs = cKDTree(P).query_pairs(r=2 * rho.max() + 1.0, output_type="ndarray")
        i, j = pairs[:, 0], pairs[:, 1]
        dvec = P[j] - P[i]
        dist = np.hypot(dvec[:, 0], dvec[:, 1]) + 1e-6
        overlap = rho[i] + rho[j] + 0.6 - dist
        m = overlap > 0
        push = (dvec[m] / dist[m][:, None]) * (overlap[m] / 2)[:, None] * 0.8
        move = np.zeros_like(P)
        np.add.at(move, i[m], -push)
        np.add.at(move, j[m], push)
        P = P + move
        dx, dy = P[:, 0] - CX, P[:, 1] - CY
        th = np.arctan2(dx, -dy) % (2 * math.pi)
        rad_c = np.clip(np.hypot(dx, dy), lo, hi)
        th = th + 0.03 * np.angle(np.exp(1j * (theta_c - th)))
    gx, gy = _polar(th, rad_c)
    for ci, comp in enumerate(small):
        comp = np.array(comp)
        if len(comp) == 2:
            ang = rng.uniform(0, math.pi)
            local = np.array([[math.cos(ang), math.sin(ang)], [-math.cos(ang), -math.sin(ang)]])
        else:
            lay = np.array(u.induced_subgraph(comp.tolist()).layout_fruchterman_reingold(niter=200).coords)
            lay -= lay.mean(axis=0)
            local = lay / max(np.hypot(lay[:, 0], lay[:, 1]).max(), 1e-6)
        local = local * (rho[ci] - 0.7)
        X[comp] = gx[ci] + local[:, 0]
        Y[comp] = gy[ci] + local[:, 1]

    # ---- the rim: unlinked documents, clockwise by date (laid out in both images, drawn in one)
    rim = geo.get("rim", FULL["rim"])
    X[lone], Y[lone] = _polar(theta_date[lone], rng.uniform(rim[0], rim[1], size=len(lone)))
    assert not np.isnan(X).any()

    # ================================================================ rasterise
    Ws, Hs = W * SS, H * SS
    acc = np.zeros((Hs * Ws, 3), dtype=np.float32)
    es, et = np.array(src), np.array(tgt)
    is_text = ~np.array(note)
    x0, y0, x1, y1 = X[es] * SS, Y[es] * SS, X[et] * SS, Y[et] * SS
    length = np.hypot(x1 - x0, y1 - y0)
    for kind, mask, rgb, weight in (("footnote", ~is_text, np.array([0.55, 0.62, 0.78], np.float32), 0.27),
                                    ("text", is_text, np.array([1.00, 0.74, 0.30], np.float32), 1.25)):
        idx = np.flatnonzero(mask)
        for chunk in np.array_split(idx, max(1, len(idx) // 20000)):
            steps = np.maximum(np.ceil(length[chunk]).astype(np.int64), 1)
            rep = np.repeat(np.arange(len(chunk)), steps)
            offs = np.arange(steps.sum()) - np.repeat(np.cumsum(steps) - steps, steps)
            t = (offs + 0.5) / np.repeat(steps, steps)
            ci = chunk[rep]
            fx = x0[ci] + (x1[ci] - x0[ci]) * t
            fy = y0[ci] + (y1[ci] - y0[ci]) * t
            for off in ((0.0,) if kind == "footnote" else (-0.5, 0.5)):   # a text link is drawn wider
                pxl = (fx + off).astype(np.int64)
                pyl = (fy + off).astype(np.int64)
                ok = (pxl >= 0) & (pxl < Ws) & (pyl >= 0) & (pyl < Hs)
                hits = np.bincount(pyl[ok] * Ws + pxl[ok], minlength=Hs * Ws).astype(np.float32)
                acc += hits[:, None] * (rgb * weight)[None, :]
    canvas = BG[None, :] + (1 - BG[None, :]) * (1 - np.exp(-acc))
    del acc

    # the points, composited "over" order-independently: alpha-weighted colour, product of transparency
    sum_c = np.zeros((Hs * Ws, 3), dtype=np.float32)
    sum_a = np.zeros(Hs * Ws, dtype=np.float32)
    log_t = np.zeros(Hs * Ws, dtype=np.float32)
    radius = np.where(deg > 0, 0.95 + 0.33 * np.sqrt(indeg), 0.85) * SS     # cited more, larger
    alpha = style.ALPHAS[slot].copy()
    alpha[deg == 0] *= 0.85
    rgb = style.PALETTE[slot]
    drawn = deg > 0 if linked_only else np.ones(n, dtype=bool)
    rounded = np.round(radius * 2) / 2
    for rb in np.unique(rounded):
        sel = np.flatnonzero((rounded == rb) & drawn)
        if len(sel) == 0:
            continue
        R = int(math.ceil(rb))
        oy, ox = np.mgrid[-R:R + 1, -R:R + 1]
        cover = np.clip(rb + 0.5 - np.hypot(ox, oy), 0, 1).ravel()
        keep = cover > 0
        ox, oy, cover = ox.ravel()[keep], oy.ravel()[keep], cover[keep]
        cx = np.round(X[sel] * SS).astype(np.int64)
        cy = np.round(Y[sel] * SS).astype(np.int64)
        for dx, dy, cv in zip(ox, oy, cover):
            pxl, pyl = cx + dx, cy + dy
            ok = (pxl >= 0) & (pxl < Ws) & (pyl >= 0) & (pyl < Hs)
            flat = pyl[ok] * Ws + pxl[ok]
            a_ = alpha[sel][ok] * cv
            np.add.at(sum_a, flat, a_)
            np.add.at(log_t, flat, np.log1p(-np.minimum(a_, 0.999)))
            for ch in range(3):
                np.add.at(sum_c[:, ch], flat, a_ * rgb[sel][ok, ch])
    T = np.exp(log_t)[:, None]
    canvas = canvas * T + (sum_c / np.maximum(sum_a, 1e-6)[:, None]) * (1 - T)
    del sum_c, sum_a, log_t, T
    canvas = canvas.reshape(H, SS, W, SS, 3).mean(axis=(1, 3))

    img = style.to_image(canvas)
    d = ImageDraw.Draw(img)
    hubs, warnings = _draw_hubs(d, docs, X, Y, indeg)
    edge = geo["band"][1] + 4 if linked_only else FULL["rim"][1]
    for year in range(1860, date.fromordinal(t1).year, 10):
        th_ = float(angle_of(date(year, 1, 1).toordinal()))
        d.line([_polar(th_, edge + 6), _polar(th_, edge + 16)], fill=style.TEXT_FAINT, width=2)
        lx, ly = _polar(th_, edge + 40)
        w = d.textlength(str(year), font=font(22))
        d.text((lx - w / 2, ly - 13), str(year), font=font(22), fill=style.TEXT_DIM)

    between = int(sum(docs[s_]["vol"] != docs[t_]["vol"] for s_, t_ in zip(src, tgt)))
    counts = dict(documents=n, links=len(src), linksWithinVolumes=len(src) - between,
                  linksBetweenVolumes=between, footnoteLinks=int((~is_text).sum()),
                  textLinks=int(is_text.sum()), linkedDocuments=int((deg > 0).sum()),
                  centralWeb=len(giant), smallerGroups=len(small),
                  smallerGroupDocuments=int(sum(map(len, small))), unlinkedDocuments=len(lone))
    _draw_text(img, d, counts, icon, stamp_line, volume_count, linked_only)
    stem = "frus-cross-references-linked" if linked_only else "frus-cross-references"
    written = style.save(img, stem, out_dir, jpeg)
    figures = dict(counts, eraAlignment=round(alignment, 3), mirrored=mirror == -1,
                   turnDegrees=round(math.degrees(phi), 1), hubs=hubs)
    outer = geo["rim"][1] if "rim" in geo else geo["band"][1]
    return figures, warnings, written, (X, Y, (CX, CY), outer)


def _draw_hubs(d, docs, X, Y, indeg):
    """Labels the table's documents; returns their figures and warnings for unlabelled hubs."""
    f = font(30, "Medium")
    where = {(dd["vol"], dd["id"]): i for i, dd in enumerate(docs)}
    hubs, figures = [], []
    for (vol, did), (label, head) in HUBS.items():
        i = where.get((vol, did))
        if i is None:
            raise SystemExit(f"series-maps: HUBS names {vol} {did}, which the corpus no longer holds")
        if not docs[i]["head"].lower().startswith(head.lower()) and head.lower() not in docs[i]["head"].lower():
            raise SystemExit(f"series-maps: {vol} {did} is labelled {label!r} for a heading starting "
                             f"{head!r}, and its heading now reads {docs[i]['head'][:80]!r}")
        hubs.append((int(indeg[i]), float(X[i]), float(Y[i]), f"{label} · {indeg[i]}"))
        figures.append(dict(volume=vol, document=did, label=label, citedBy=int(indeg[i])))
    least = min(h[0] for h in hubs)
    warnings = [f"cross-references: {docs[i]['vol']} {docs[i]['id']} is cited by {indeg[i]} documents, "
                f"more than the least-cited labelled hub ({least}), and has no label: "
                f"{docs[i]['head'][:70]!r}"
                for i in np.argsort(-indeg)[:len(HUBS) + 5]
                if indeg[i] > least and (docs[i]["vol"], docs[i]["id"]) not in HUBS]
    hubs.sort(reverse=True)
    groups = []                                       # hubs on top of one another share a label
    for h in hubs:
        for grp in groups:
            if math.hypot(grp[0][1] - h[1], grp[0][2] - h[2]) < 46:
                grp.append(h)
                break
        else:
            groups.append([h])
    boxes = []
    line_h = 40
    for grp in groups:
        x = sum(h[1] for h in grp) / len(grp)
        y = sum(h[2] for h in grp) / len(grp)
        lines = [h[3] for h in grp]
        w = max(d.textlength(t, font=f) for t in lines)
        th = line_h * len(lines)
        out_dx = 1 if x >= CX else -1
        cands = [(side * reach, dy)
                 for reach in (24, 70, 130, 200, 280) for side in (out_dx, -out_dx)
                 for dy in (-th - 10 - reach * 0.3, 12 + reach * 0.3, -th / 2 - reach * 0.9, -th / 2 + reach * 0.9)]
        chosen = None
        for dx, dy in cands:
            lx = x + dx if dx > 0 else x + dx - w
            box = (lx - 10, y + dy - 6, lx + w + 10, y + dy + th + 6)
            if box[0] < 960 or box[2] > 2900:
                continue
            if not any(box[0] < b[2] and b[0] < box[2] and box[1] < b[3] and b[1] < box[3] for b in boxes):
                chosen = (dx, dy, lx, box)
                break
        if chosen is None:
            dx, dy = cands[0]
            lx = x + dx if dx > 0 else x + dx - w
            chosen = (dx, dy, lx, (lx - 10, y + dy - 6, lx + w + 10, y + dy + th + 6))
        dx, dy, lx, box = chosen
        ly = y + dy
        boxes.append(box)
        anchor = (lx if dx > 0 else lx + w, ly + th / 2)
        for h in grp:
            d.line([(h[1], h[2]), anchor], fill=(220, 222, 228), width=2)
            d.ellipse([h[1] - 7, h[2] - 7, h[1] + 7, h[2] + 7], outline=(240, 240, 244), width=2)
        for k, t in enumerate(lines):
            tx = lx if dx > 0 else lx + w - d.textlength(t, font=f)
            d.text((tx, ly + k * line_h), t, font=f, fill=style.TEXT, stroke_width=3, stroke_fill=style.HALO)
    return sorted(figures, key=lambda h: -h["citedBy"]), warnings


def _draw_text(img, d, c, icon, stamp_line, volume_count, linked_only):
    x = 93
    d.text((x, 58), "Visualizing FRUS: Documents are linked", font=font(66), fill=style.TEXT)
    d.text((x, 142), "by the editors’ cross-references.", font=font(66), fill=style.TEXT)
    for i, line in enumerate(("Every line is a citation from one printed",
                              "document to another, in a footnote, an",
                              "editorial note or the text. Documents are",
                              "colored by their region on the semantic map.")):
        d.text((x, 262 + i * 46), line, font=font(33), fill=style.TEXT_DIM)

    ly = 520
    f = font(29)
    d.line([(x, ly + 18), (x + 60, ly + 18)], fill=(150, 162, 190), width=3)
    d.text((x + 80, ly), "In a footnote", font=f, fill=style.TEXT_DIM)
    d.line([(x, ly + 70), (x + 60, ly + 70)], fill=(255, 190, 80), width=3)
    d.text((x + 80, ly + 52), "In an editorial note or other text", font=f, fill=style.TEXT_DIM)
    for k, col in enumerate((4, 7, 11, 14)):
        rgb = tuple(int(255 * v) for v in style.over_bg(col))
        d.ellipse([x + k * 16, ly + 110, x + k * 16 + 12, ly + 122], fill=rgb)
    d.text((x + 80, ly + 98), "Document; larger when cited more", font=f, fill=style.TEXT_DIM)
    d.text((x, ly + 160), "Labels name the most-cited documents,", font=font(27), fill=style.TEXT_FAINT)
    d.text((x, ly + 196), "with the number of documents citing each.", font=font(27), fill=style.TEXT_FAINT)

    rx = 2980
    rows = [(f"{c['links']:,}", "links between documents"),
            (f"{c['centralWeb']:,}", "documents in the central web"),
            (f"{c['smallerGroupDocuments']:,}", f"in {c['smallerGroups']:,} smaller groups, placed by date;")]
    if not linked_only:
        rows.append((f"{c['unlinkedDocuments']:,}", "with no link, around the rim by date"))
    for i, (big, text) in enumerate(rows):
        y = 300 + i * 150 + (36 if i == 3 else 0)
        d.text((rx, y), big, font=font(58, "Light"), fill=style.TEXT)
        d.text((rx, y + 76), text, font=font(29), fill=style.TEXT_DIM)
        if i == 2:
            far = "the farther out" if linked_only else "the nearer the rim"
            d.text((rx, y + 114), f"the smaller the group, {far}", font=font(29), fill=style.TEXT_DIM)
    note_y = 810 if linked_only else 960
    if linked_only:
        d.text((rx, note_y), f"Not shown: {c['unlinkedDocuments']:,} documents with no link.",
               font=font(27), fill=style.TEXT_FAINT)
        note_y += 54
    d.text((rx, note_y), f"{c['textLinks']:,} of the links are in", font=font(27), fill=style.TEXT_FAINT)
    d.text((rx, note_y + 36), "editorial notes or other text.", font=font(27), fill=style.TEXT_FAINT)

    # the disclosures, in the pixels, above the footer at the bottom left
    f_disc = font(22)
    text = (f"{style.ATTRIBUTION} {style.INDEPENDENCE} {c['footnoteLinks']:,} of the {c['links']:,} links "
            "are footnotes: they chart the editors’ annotation practice, not a relation between the "
            f"documents themselves. {style.EXPERIMENTAL} {stamp_line}")
    lines = style.wrap(d, text, f_disc, 1040)
    y0 = 2012 - len(lines) * 30
    for i, line in enumerate(lines):
        d.text((x, y0 + i * 30), line, font=f_disc, fill=style.TEXT_FAINT)
    footer = (f"Complete series · {volume_count} volumes · {c['linkedDocuments']:,} linked documents "
              f"of {c['documents']:,}" if linked_only
              else f"Complete series · {volume_count} volumes · {c['documents']:,} documents")
    d.text((x, 2030), footer, font=font(34), fill=style.TEXT)
    style.badge(img, icon, right=3747, bottom=2080, scale=0.78)
