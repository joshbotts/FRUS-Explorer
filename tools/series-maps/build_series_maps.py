#!/usr/bin/env python3
# Copyright 2026 The FRUS Explorer Contributors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
"""The series maps: the chronology and the cross-reference graph of the whole series, drawn
outside the app in the semantic map's look, for the website, slides and other marketing.

    CORPUS_COMMIT=<sha> .cache/series-maps-venv/bin/python tools/series-maps/build_series_maps.py

Environment:
  CORPUS_COMMIT   the corpus clone's commit, stamped on every image (REQUIRED, no default)
  VOLUMES_DIR     the TEI volumes                      (default ~/Development/frus/volumes)
  OUT_DIR         where the images and figures.json go (default Planning/series-maps)
  WORK_DIR        the central web's cached layout, and the app's data in its data/ folder for
                  SeriesMapsGenerator to pack          (default .cache/series-maps)
  GENERATED_DATE  the date stamped on the images        (default today, UTC)
  ONLY            chronology, cross-references or linked, comma-separated (default all three)
  JPEG=1          also write JPEGs
  FONT_DIR        Inter 4's static OTFs, if not in a standard place
  WORKERS         processes reading the corpus          (default 2)

It reads the corpus and four bundled artifacts in FRUSExplorer/Resources (manifest.json,
semantic-map.bin with its index and semantic-vectors-index.json for the regions, and
resolved-edge-index.json for links to a page of another volume), and refuses to draw when those
artifacts were not made from the corpus it reads: a map with another document count, or an edge
index whose funnel counts other references. So after a release run it after the map is relaid and
the edge index regenerated (Planning/New-Volume-Release-Plan.md §10, step 12a).
"""
import datetime
import json
import os
import pathlib
import platform
import re
import sys
import time

ROOT = pathlib.Path(__file__).resolve().parents[2]
RESOURCES = ROOT / "FRUSExplorer" / "Resources"
ICON = RESOURCES / "Assets.xcassets" / "AppIcon.appiconset" / "AppIcon-256.png"
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))

import maps_chronology  # noqa: E402
import maps_corpus  # noqa: E402
import maps_data  # noqa: E402
import maps_export  # noqa: E402
import maps_graph  # noqa: E402
import maps_names  # noqa: E402
import maps_style  # noqa: E402

KINDS = ("chronology", "cross-references", "linked")


def refuse(message):
    raise SystemExit(f"series-maps: NOT DRAWN. {message}")


def main():
    commit = os.environ.get("CORPUS_COMMIT", "").strip()
    if not re.fullmatch(r"[0-9a-f]{7,40}", commit):
        refuse("CORPUS_COMMIT must name the corpus clone's commit (7 to 40 hex digits): "
               "`git -C ~/Development/frus rev-parse HEAD`.")
    volumes_dir = pathlib.Path(os.environ.get("VOLUMES_DIR", "~/Development/frus/volumes")).expanduser()
    out_dir = pathlib.Path(os.environ.get("OUT_DIR", ROOT / "Planning" / "series-maps")).expanduser()
    work_dir = pathlib.Path(os.environ.get("WORK_DIR", ROOT / ".cache" / "series-maps")).expanduser()
    generated = os.environ.get("GENERATED_DATE") or datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d")
    only = [k.strip() for k in os.environ.get("ONLY", ",".join(KINDS)).split(",") if k.strip()]
    if any(k not in KINDS for k in only):
        refuse(f"ONLY takes {', '.join(KINDS)}; it was {os.environ.get('ONLY')!r}.")
    jpeg = os.environ.get("JPEG") == "1"
    workers = int(os.environ.get("WORKERS", "2"))
    for weight in ("Regular", "Medium", "SemiBold", "Light"):
        maps_style.font_file(weight)                      # refuse before the long part, not after
    names = maps_names.read(ROOT)

    manifest = json.loads((RESOURCES / "manifest.json").read_bytes())
    volume_ids = sorted(v["volumeId"] for v in manifest)
    missing = [v for v in volume_ids if not (volumes_dir / (v + ".xml")).is_file()]
    if missing:
        refuse(f"{len(missing)} of the manifest's {len(volume_ids)} volumes are not in {volumes_dir}: "
               f"{', '.join(missing[:5])}{' …' if len(missing) > 5 else ''}")

    started = time.time()
    print(f"reading {len(volume_ids)} volumes in {volumes_dir} at {commit[:9]}", flush=True)
    results = maps_corpus.read_corpus(volumes_dir, volume_ids, workers)
    series = maps_data.join(results, RESOURCES)
    funnel, bundled = series["funnel"], series["bundledCoverage"]
    documents = len(series["docs"])

    # the bundled artifacts must describe this corpus, or the colours and the links are another's
    if series["mapDocumentCount"] != documents or series["mapMatched"] != documents:
        refuse(f"the corpus holds {documents:,} documents and semantic-map.bin places "
               f"{series['mapDocumentCount']:,}, {series['mapMatched']:,} of them matched by id: relay the "
               "map first (the release runbook's step 11).")
    for key in ("referencesScanned", "referencesInsideDocuments", "documentEdges", "sameVolumeEdges"):
        if funnel.get(key) != bundled.get(key):
            refuse(f"this corpus gives {key} = {funnel.get(key):,}, and resolved-edge-index.json counted "
                   f"{bundled.get(key):,}: regenerate it with ResolvedEdgeIndexGenerator first.")
    # Each name's document must still be what is named, for the app's graph too (`SeriesDocumentNames`).
    changed = maps_names.changed(names, series["docs"])
    if changed:
        refuse(f"{maps_names.SOURCE} names {len(changed)} of its {len(names)} documents for something else: "
               f"{'; '.join(changed[:5])}{' …' if len(changed) > 5 else ''}. Read each, and mend the table.")
    print(f"  {documents:,} documents and {len(series['src']):,} links, in {time.time() - started:.0f} s; "
          "the map and the edge index agree with the corpus", flush=True)

    stamp_line = maps_style.stamp(commit, series["mapGenerated"], generated)
    figures = dict(generated=generated, corpusCommit=commit, volumes=len(volume_ids), documents=documents,
                   semanticMap=dict(generated=series["mapGenerated"],
                                    provenanceDigest=series["mapProvenanceDigest"],
                                    regions=series["mapClusters"]),
                   resolvedEdgeIndexGenerated=series["bundledEdgeIndexGenerated"], funnel=funnel,
                   python=platform.python_version(), font=str(maps_style.font_file("Regular").name))
    # A range the app's rule leaves ending before it starts is counted as its two days in order (maps_data).
    warnings = [f"{vol} {did} is dated {mn} to {mx} by the app's rule, whose #1326 step took each end "
                f"from a different <date>. Its two days are counted in order, a span; the app's index "
                "stores the range as it is." for vol, did, mn, mx in series["reversedRanges"]]
    written = []
    full_positions = None
    for kind in only:
        print(f"drawing the {kind} map", flush=True)
        if kind == "chronology":
            fig, warn, files = maps_chronology.render(series, out_dir, ICON, stamp_line, len(volume_ids), jpeg)
        else:
            fig, warn, files, positions = maps_graph.render(
                series, names, out_dir, work_dir, ICON, stamp_line, len(volume_ids),
                linked_only=kind == "linked", jpeg=jpeg)
            if kind == "cross-references":
                full_positions = positions
        figures[kind] = fig
        warnings += warn
        written += files
    figures["warnings"] = warnings
    out_dir.mkdir(parents=True, exist_ok=True)
    if set(only) == set(KINDS):
        (out_dir / "figures.json").write_text(json.dumps(figures, indent=1, ensure_ascii=False) + "\n",
                                              encoding="utf-8")
        written.append(out_dir / "figures.json")
        # The app's data, from the same run as the images (#2119): SeriesMapsGenerator packs it into
        # the four bundled files, and the files of one run are committed together.
        written += maps_export.write(series, full_positions, figures["cross-references"],
                                     work_dir / "data", generated, commit, maps_graph.SEED)
    for path in written:
        print(f"  wrote {path}")
    for w in warnings:
        print(f"  REVIEW: {w}")
    print(f"done in {time.time() - started:.0f} s")


if __name__ == "__main__":
    main()
