# Copyright 2026 The FRUS Explorer Contributors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
"""The series as one timeline wrapped into decade rows, one pixel per day.

A column's height counts the documents dated to that day, on a square-root scale so the quiet
decades still show their texture, stacked in the semantic map's region colours. Each row labels its
densest month and marks its busiest day. A document dated only to a span (a month, a year, the
years an editorial note covers) is not drawn, and neither is one dated before 1860; the footer
counts both.
"""
from collections import Counter, defaultdict
from datetime import date

import numpy as np
from PIL import ImageDraw

import maps_style as style
from maps_style import BG, H, W, font

FIRST_DECADE = 1860
PLOT_W = 3653                      # days in the longest decade: one pixel per day
X0 = (W - PLOT_W) // 2
TOP = 214                          # the header
FOOT = 214                         # the footer band: the counts, the disclosures, the key, the badge
LANE = 30                          # the label lane above each row's bars
GAP = 8
SS = 4                             # vertical supersampling of the bars

# Short subjects for a decade's densest month, written from the titles of the volumes that print
# its documents. A subject is drawn only while one of its volumes leads the month, and reads
# "led by" unless its volumes print at least half of it. A subject of None records a month read and
# left without one: the annual volumes before 1930 give it no subject to name. A month with no entry
# is drawn with none, and the run says so. Review this table after a release
# (tools/series-maps/README.md).
PARIS = {f"frus1919Parisv{k:02d}" for k in range(1, 14)}
SUBJECTS = {
    (1865, 5): ({"frus1865p4"}, "condolences on Lincoln’s assassination"),
    (1873, 11): ({"frus1874"}, None),
    (1888, 3): ({"frus1888p1", "frus1888p2"}, None),
    (1898, 4): ({"frus1898"}, None),
    (1902, 9): ({"frus1902", "frus1902app2"}, None),
    (1918, 11): (PARIS, "Paris Peace Conference"),
    (1929, 12): ({"frus1929v02", "frus1929v03"}, None),
    (1937, 8): ({"frus1937v03", "frus1937v04"}, "The Far East"),
    (1945, 7): ({"frus1945Berlinv01", "frus1945Berlinv02"}, "Potsdam Conference"),
    (1954, 5): ({"frus1952-54v16", "frus1952-54v13p2"}, "Geneva Conference and Indochina"),
    (1962, 10): ({"frus1961-63v10-12mSupp", "frus1961-63v11"}, "Cuban Missile Crisis"),
    (1970, 9): ({"frus1969-76v24"}, "Jordan"),
    (1980, 1): ({"frus1977-80v12"}, "Afghanistan"),
    (1990, 5): ({"frus1989-92v31"}, "START I"),
}
MONTHS = ["January", "February", "March", "April", "May", "June", "July", "August",
          "September", "October", "November", "December"]


def render(series, out_dir, icon, stamp_line, volume_count, jpeg=False):
    """Draws and saves the chronology; returns (figures, warnings)."""
    docs = series["docs"]
    by_day = Counter()
    by_month = defaultdict(Counter)
    placed_docs = []
    spanning = early = 0
    for d in docs:
        a, b = date.fromisoformat(d["min"]), date.fromisoformat(d["max"])
        if a != b:
            spanning += 1
        elif a.year < FIRST_DECADE:
            early += 1
        else:
            placed_docs.append((a, d))
    last_decade = max(a.year for a, _ in placed_docs) // 10 * 10
    rows = (last_decade - FIRST_DECADE) // 10 + 1
    pitch = (H - TOP - FOOT) // rows
    bmax = pitch - LANE - GAP
    counts = np.zeros((rows, PLOT_W, 16), dtype=np.int32)
    for a, d in placed_docs:
        row = (a.year - FIRST_DECADE) // 10
        counts[row, (a - date(FIRST_DECADE + 10 * row, 1, 1)).days, d["slot"]] += 1
        by_day[a] += 1
        by_month[(a.year, a.month)][d["vol"]] += 1
    placed = len(placed_docs)
    peak = max(by_day.values())
    last_day = max(by_day)

    def height(n):
        return bmax * np.sqrt(np.asarray(n, dtype=np.float32) / peak)

    canvas = np.empty((H, W, 3), dtype=np.float32)
    canvas[:] = BG
    colours = np.stack([style.over_bg(k, 0.55 if k == 0 else None) for k in range(16)])
    year_line = BG + 0.022
    band = BG + 0.045

    rows_meta = []
    for r in range(rows):
        decade = FIRST_DECADE + 10 * r
        top = TOP + r * pitch
        base = top + LANE + bmax
        start = date(decade, 1, 1)
        ndays = (date(decade + 10, 1, 1) - start).days
        months = {k: sum(v.values()) for k, v in by_month.items() if decade <= k[0] < decade + 10}
        days = {k: v for k, v in by_day.items() if decade <= k.year < decade + 10}
        (my, mm), mcount = max(months.items(), key=lambda kv: (kv[1], kv[0]))
        dcount = max(days.values())
        dbest = sorted(k for k, v in days.items() if v == dcount)
        m0 = (date(my, mm, 1) - start).days
        m1 = (date(my + (mm == 12), mm % 12 + 1, 1) - start).days
        canvas[base - bmax - 6: base, X0 + m0: X0 + m1] = band
        for y in range(decade + 1, decade + 10):
            canvas[base - bmax - 6: base, X0 + (date(y, 1, 1) - start).days] = year_line

        # the bars, supersampled vertically
        c = counts[r, :ndays].astype(np.float32)
        total = c.sum(axis=1)
        h = height(total) * SS
        cum = np.cumsum(c, axis=1) / np.maximum(total, 1)[:, None] * h[:, None]
        levels = np.arange(bmax * SS, dtype=np.float32) + 0.5
        slot = (cum[:, :, None] <= levels[None, None, :]).sum(axis=1)
        rgb = np.where(slot[..., None] < 16, colours[np.minimum(slot, 15)], 0)
        filled = (slot < 16).reshape(ndays, bmax, SS)[:, ::-1]
        sub = rgb.reshape(ndays, bmax, SS, 3)[:, ::-1]
        cover = filled.mean(axis=2)[..., None]
        colour = np.where(cover > 0, sub.sum(axis=2) / np.maximum(filled.sum(axis=2), 1)[..., None], 0)
        block = canvas[base - bmax: base, X0: X0 + ndays].transpose(1, 0, 2)
        canvas[base - bmax: base, X0: X0 + ndays] = (cover * colour + (1 - cover) * block).transpose(1, 0, 2)
        canvas[base, X0: X0 + ndays] = BG + 0.10
        rows_meta.append(dict(decade=decade, top=top, base=base, start=start, ndays=ndays,
                              month=(my, mm), mcount=mcount, m0=m0, m1=m1, days=dbest,
                              dcount=dcount, vols=dict(by_month[(my, mm)]),
                              lead=by_month[(my, mm)].most_common(1)[0][0]))

    img = style.to_image(canvas)
    d = ImageDraw.Draw(img)
    d.text((X0, 46), "Visualizing FRUS: Documents are placed on the day they are dated, "
           f"{FIRST_DECADE}–{last_day.year}.", font=font(66), fill=style.TEXT)
    d.text((X0, 136), "One pixel per day, one row per decade. A column’s height counts the documents "
           "dated that day (square-root scale), colored by their region on the semantic map; gray is "
           "outside any region.", font=font(33), fill=style.TEXT_DIM)

    warnings = []
    f_year, f_dec, f_note, f_day = font(22), font(26, "SemiBold"), font(28, "Medium"), font(23, "Medium")
    for m in rows_meta:
        lane_y = m["top"] + 2
        dec_label = f"{m['decade']}s"
        taken = [(X0 - 4, X0 + d.textlength(dec_label, font=f_dec) + 14)]
        d.text((X0, lane_y), dec_label, font=f_dec, fill=style.TEXT)
        my, mm = m["month"]
        days = m["days"]
        inside = all(dd.year == my and dd.month == mm for dd in days)
        text = f"{MONTHS[mm - 1]} {my} · {m['mcount']:,} documents"
        subj = SUBJECTS.get((my, mm))
        if subj and m["lead"] in subj[0]:
            share = sum(n for v, n in m["vols"].items() if v in subj[0]) / m["mcount"]
            if subj[1]:
                text += f" · {subj[1]}" if share >= 0.5 else f" · led by {subj[1]}"
        elif subj:
            warnings.append(f"chronology: {MONTHS[mm - 1]} {my}'s subject is not drawn: "
                            f"{m['lead']} now leads it, outside the subject's volumes")
        else:
            warnings.append(f"chronology: {MONTHS[mm - 1]} {my}, the {m['decade']}s' densest month, "
                            f"has no subject (led by {m['lead']}); add one to SUBJECTS if it has one")

        def place(t):
            w_ = d.textlength(t, font=f_note)
            x_ = max(X0 + m["m0"], taken[0][1])
            if x_ + w_ > X0 + m["ndays"] - 10:
                x_ = X0 + m["m1"] - w_
            return x_, w_
        ax, tw = place(text)
        bxs = [X0 + (dd - m["start"]).days for dd in days]
        if not inside and all(ax <= bx <= ax + tw + 40 for bx in bxs):
            inside = True                                  # the day sits under the label: name it there
        if inside:
            names = " and ".join(str(dd.day) for dd in days)
            each = " each" if len(days) > 1 else ""
            yr = f", {days[0].year}" if days[0].year != my else ""
            text += (f" · busiest day{'s' if len(days) > 1 else ''} "
                     f"{MONTHS[days[0].month - 1][:3]} {names}{yr}: {m['dcount']}{each}")
            ax, tw = place(text)
        d.text((ax, lane_y + 1), text, font=f_note, fill=style.TEXT)
        taken.append((ax - 12, ax + tw + 12))
        for bx in bxs:                                     # a marker under the axis, which no label covers
            d.polygon([(bx, m["base"] + 2), (bx - 5, m["base"] + 9), (bx + 5, m["base"] + 9)], fill=style.TEXT)
        if not inside:
            dd, bx = days[0], bxs[0]
            btop = m["base"] - int(round(float(height(m["dcount"])))) - 3
            label = f"{MONTHS[dd.month - 1][:3]} {dd.day}, {dd.year}: {m['dcount']}"
            lw = d.textlength(label, font=f_day)
            ly = max(btop - 28, lane_y + 2)
            in_lane = ly <= lane_y + 26
            options = [bx + 7, bx - 7 - lw]
            if bx + 7 + lw > X0 + PLOT_W:
                options.insert(1, X0 + PLOT_W - lw)
            for lx in options:
                if lx < X0 or lx + lw > X0 + PLOT_W:
                    continue
                if in_lane and any(a < lx + lw and lx < b for a, b in taken):
                    continue
                d.text((lx, ly), label, font=f_day, fill=style.TEXT_DIM)
                if in_lane:
                    taken.append((lx - 8, lx + lw + 8))
                break
        for y in range(m["decade"] + 1, m["decade"] + 10):
            x = X0 + (date(y, 1, 1) - m["start"]).days + 5
            w = d.textlength(str(y), font=f_year)
            if not any(a < x + w and x < b for a, b in taken):
                d.text((x, lane_y + 3), str(y), font=f_year, fill=style.TEXT_FAINT)

    # the footer band: counts and disclosures at the left, the height key and the badge at the right
    fy = TOP + rows * pitch + 10
    d.text((X0, fy), f"Complete series · {volume_count} volumes · {placed:,} documents dated to "
           "a single day", font=font(34), fill=style.TEXT)
    d.text((X0, fy + 48), f"Not drawn: {spanning:,} documents dated only to a span of days, months or "
           f"years, and {early:,} dated before {FIRST_DECADE}.", font=font(26), fill=style.TEXT_DIM)
    f_disc = font(21)
    lines = style.wrap(d, f"{style.ATTRIBUTION} {style.INDEPENDENCE} {style.EXPERIMENTAL} {stamp_line}",
                       f_disc, 2540)
    for i, line in enumerate(lines):
        d.text((X0, fy + 90 + i * 27), line, font=f_disc, fill=style.TEXT_FAINT)
    if fy + 90 + len(lines) * 27 > H - 4:
        raise SystemExit("series-maps: the chronology's footer runs off the image; shorten its lines")

    kx, kbase = X0 + 2640, fy + 118
    d.text((kx, fy + 4), "Height", font=font(26, "Medium"), fill=style.TEXT_DIM)
    x = kx
    key_colour = tuple(int(255 * v) for v in style.over_bg(4))
    for n in sorted({1, 5, 20, peak}):
        hk = int(round(float(height(n))))
        d.rectangle([x, kbase - hk, x + 9, kbase - 1], fill=key_colour)
        d.text((x + 16, kbase - 30), f"{n}", font=font(24), fill=style.TEXT_DIM)
        x += 16 + d.textlength(f"{n}", font=font(24)) + 30
    d.text((x - 14, kbase - 30), "documents", font=font(24), fill=style.TEXT_DIM)
    style.badge(img, icon, right=X0 + PLOT_W, bottom=H - 30, scale=0.78)

    written = style.save(img, "frus-chronology", out_dir, jpeg)
    figures = dict(
        placedDocuments=placed, spanningDocuments=spanning, documentsBefore1860=early,
        busiestDayCount=peak, lastDay=str(last_day), rows=rows, barHeightPx=bmax,
        decades=[dict(decade=m["decade"], densestMonth="%d-%02d" % m["month"],
                      densestMonthDocuments=m["mcount"], densestMonthLeadVolume=m["lead"],
                      busiestDays=[str(x) for x in m["days"]], busiestDayDocuments=m["dcount"])
                 for m in rows_meta])
    return figures, warnings, written
