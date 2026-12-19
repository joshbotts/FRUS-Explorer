# Copyright 2026 The FRUS Explorer Contributors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
"""What a run writes for the app (#2119, row L76): each document's days, the series' links and the
full graph's layout, in the semantic map's row order, for `SeriesMapsGenerator` to pack.

The app draws the chronology and the graph from four bundled files that `SeriesMapsGenerator`
packs through `SemanticVectorsKit`'s declarations (`SeriesMapArtifacts`), as `SemanticMapPacker`
packs the map from `build_layout.py`'s layout. This writes its input, into `WORK_DIR/data`:

  series-data.json  the run: its stamp and corpus, the map it read, the rows' keys digest, the
                    image's geometry, each file's length and SHA-256, and the counts it measured
  dates.i32         per row, two little-endian int32: the first and last day, the earlier first
                    (a range the app's rule leaves backwards is put in order), days since
                    1970-01-01 (proleptic Gregorian, as `date.toordinal()` counts); an undated row
                    holds -2**31 in both
  links.u32         per link, three little-endian uint32: the citing row, the cited row, and 0 for
                    a footnote's link or 1 for one in an editorial note or other text
  positions.f64     per row, two little-endian float64: the document's place in the full map's
                    3840 x 2160 pixels, y growing downward

The rows' keys digest is SHA-256 over `volume<TAB>document<LF>` for the document placed at each row,
in row order (`SeriesMapArtifacts.rowKey`). The packer computes it from the bundled index through
the app's own segment decoder and refuses data keyed in another order, so a port here that placed a
document at the wrong row is caught before anything is bundled.
"""
import hashlib
import json
from datetime import date

import numpy as np

SCHEMA = 1
EPOCH = date(1970, 1, 1).toordinal()
UNDATED = -2 ** 31
DATES_RULE = ("IndexingPipeline.extractDateRange over frus:doc-dateTime-min and -max, with #1326's "
              "same-instant rule: the editors' own <date> day where it names the same instant, or, where it "
              "gives no time, the day of its bound that names it (#2257); one day, "
              "the start's, where the two values are one moment (#2071); a range that rule leaves ending "
              "before it starts is put in order")
LINKS_RULE = ("A link is one printed document citing another, once however often: every <ref target> "
              "inside a document (RefHarvester), resolved by CrossRefGrammar; a page of the same volume "
              "to the document that begins on it, else the first printed on it (#1503); a page of "
              "another volume from resolved-edge-index.json. A link is a footnote's when any of its "
              "references stands in a <note>. A self-citation is no link.")
LAYOUT_METHOD = ("The largest connected web laid out by igraph's DrL and turned so its eras run "
                 "clockwise; the smaller groups as discs in a band at their dates' circular mean, the "
                 "smaller nearer the rim, each laid out by Fruchterman-Reingold; the unlinked documents "
                 "on a rim, clockwise by date from 1860 (tools/series-maps/maps_graph.py)")


def _day(iso):
    return UNDATED if iso is None else date.fromisoformat(iso).toordinal() - EPOCH


def _write(path, array):
    data = np.ascontiguousarray(array).tobytes()
    path.write_bytes(data)
    return dict(bytes=len(data), sha256=hashlib.sha256(data).hexdigest())


def write(series, positions, graph_figures, data_dir, generated, commit, seed):
    """Writes the run's data in row order; returns the paths written."""
    docs = series["docs"]
    n = len(docs)
    rows = np.array([d["row"] for d in docs], dtype=np.int64)
    if (rows < 0).any() or len(set(rows.tolist())) != n or rows.max() != n - 1:
        raise SystemExit("series-maps: the documents do not fill the map's rows one to one; "
                         "nothing was written for the app")
    order = np.argsort(rows)

    dates = np.empty((n, 2), dtype="<i4")
    dates[rows, 0] = [_day(d["min"]) for d in docs]
    dates[rows, 1] = [_day(d["max"]) for d in docs]

    src = rows[np.asarray(series["src"], dtype=np.int64)]
    tgt = rows[np.asarray(series["tgt"], dtype=np.int64)]
    kind = (~np.asarray(series["note"], dtype=bool)).astype(np.int64)   # 1: an editorial note or text
    links = np.stack([src, tgt, kind], axis=1).astype("<u4")

    X, Y, (cx, cy), outer = positions
    places = np.empty((n, 2), dtype="<f8")
    places[rows, 0] = X
    places[rows, 1] = Y

    digest = hashlib.sha256()
    for i in order:
        digest.update(f"{docs[i]['vol']}\t{docs[i]['id']}\n".encode("utf-8"))

    data_dir.mkdir(parents=True, exist_ok=True)
    meta_path = data_dir / "series-data.json"
    meta_path.unlink(missing_ok=True)          # a run cut short leaves no metadata to vouch for it
    files = {"dates.i32": _write(data_dir / "dates.i32", dates),
             "links.u32": _write(data_dir / "links.u32", links),
             "positions.f64": _write(data_dir / "positions.f64", places)}

    single = [d for d in docs if d["min"] is not None and d["min"] == d["max"]]
    days = sorted(d["min"] for d in single)
    funnel = {k: v for k, v in series["funnel"].items()}
    meta = dict(
        schema=SCHEMA, generated=generated, corpusCommit=commit, rowCount=n,
        rowKeysSHA256=digest.hexdigest(),
        map=dict(provenanceDigest=series["mapProvenanceDigest"], generated=series["mapGenerated"],
                 documentCount=series["mapIndexDocumentCount"]),
        geometry=dict(centreX=float(cx), centreY=float(cy), outerRadius=float(outer)),
        files=files,
        dates=dict(rule=DATES_RULE, singleDay=len(single),
                   span=sum(1 for d in docs if d["min"] is not None and d["min"] != d["max"]),
                   undated=sum(1 for d in docs if d["min"] is None),
                   firstDay=days[0] if days else "", lastDay=days[-1] if days else ""),
        links=dict(rule=LINKS_RULE, total=graph_figures["links"], footnotes=graph_figures["footnoteLinks"],
                   text=graph_figures["textLinks"], withinVolumes=graph_figures["linksWithinVolumes"],
                   betweenVolumes=graph_figures["linksBetweenVolumes"],
                   linkedDocuments=graph_figures["linkedDocuments"], funnel=funnel),
        layout=dict(method=LAYOUT_METHOD, seed=seed, gridExtent=30000,
                    centralWeb=graph_figures["centralWeb"], smallerGroups=graph_figures["smallerGroups"],
                    smallerGroupDocuments=graph_figures["smallerGroupDocuments"],
                    unlinked=graph_figures["unlinkedDocuments"]),
    )
    meta_path.write_text(json.dumps(meta, indent=1, ensure_ascii=False, sort_keys=True) + "\n",
                         encoding="utf-8")
    return [data_dir / name for name in files] + [meta_path]
