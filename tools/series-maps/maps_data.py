# Copyright 2026 The FRUS Explorer Contributors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
"""Join the corpus read with the app's bundled artifacts: one table of documents, one of links.

Reads from `FRUSExplorer/Resources/`: the semantic map (`semantic-map.bin`, keyed by the row order
of `semantic-vectors-index.json`'s segments) for each document's region, and
`resolved-edge-index.json` for the links to a page of another volume.
"""
import json
import struct
from collections import Counter


def _decode_segments(segments):
    """`DocumentIDSegments.decode`: runs of consecutive `dN` ids back to the ids, in row order."""
    ids = []
    for s in segments:
        ids.append(s["i"])
        if s["n"] > 1:
            base = int(s["i"][1:])
            ids.extend("d%d" % (base + k) for k in range(1, s["n"]))
    return ids


def join(results, resources):
    """The documents (with region slots) and the deduplicated links, plus what the join measured."""
    key_index = {}
    docs = []
    reversed_ranges = []
    for r in results:
        for did, n, subtype, mn, mx, head in r["docs"]:
            if mn is not None and mx is not None and mx < mn:
                # The reader dates as IndexingPipeline does, and #1326's rule takes each end from its
                # own <date>: a start moved to the editors' day can pass an end left on the
                # attribute's -05:00 day. Where the two ends are one moment the reader gives one day,
                # as the app's index does since version 78 (`maps_corpus.date_range`, #2071); that
                # was the one case at corpus 216cdb76, frus1981-88v13 d322, so none is left there. A
                # range between two moments could still come here. The app's index keeps such a range
                # as it is; here its two days are put in order, a span, and the run reports it, since
                # SeriesMapsGenerator refuses a range that ends before it starts (#2119).
                reversed_ranges.append((r["vol"], did, mn, mx))
                mn, mx = mx, mn
            key_index[(r["vol"], did)] = len(docs)
            docs.append(dict(vol=r["vol"], id=did, n=n, editorial=subtype == "editorial-note",
                             min=mn, max=mx, head=head))

    # ---- each document's region, from the map artifact
    vindex = json.loads((resources / "semantic-vectors-index.json").read_bytes())
    mindex = json.loads((resources / "semantic-map-index.json").read_bytes())
    raw = (resources / "semantic-map.bin").read_bytes()
    if raw[:4] != b"FRSM":
        raise SystemExit("series-maps: semantic-map.bin does not open with FRSM")
    map_count = struct.unpack("<I", raw[8:12])[0]
    for d in docs:
        d["cluster"] = 0xFFFF
        d["row"] = None
    matched = 0
    for v in vindex["volumes"]:
        for k, did in enumerate(_decode_segments(v["seg"])):
            row = v["r"] + k
            _, _, cluster = struct.unpack("<hhH", raw[64 + row * 6: 70 + row * 6])
            i = key_index.get((v["v"], did))
            if i is not None:
                docs[i]["cluster"] = cluster
                docs[i]["row"] = row             # the map's row: the app's data is in this order
                matched += 1
    for d in docs:
        d["slot"] = 0 if d["cluster"] == 0xFFFF else 1 + d["cluster"] % 15

    # ---- links: (source, target) once each, a self-citation dropped
    edges = {}

    def add(s, t, note, kind):
        if s == t:
            return
        e = edges.get((s, t))
        if e is None:
            edges[(s, t)] = [note, {kind}]
        else:
            e[0] = e[0] or note
            e[1].add(kind)

    cross_page_note = {}                       # (source, cited volume) -> any page ref in a note
    funnel = Counter()
    for r in results:
        vol = r["vol"]
        funnel["referencesScanned"] += r["refs_scanned"]
        funnel["referencesInsideDocuments"] += r["refs_inside"]
        funnel["sameVolumePageReferencesUnresolved"] += r["unresolved_same_pages"]
        for src, tv, td, note in r["id_refs"]:
            s, t = key_index.get((vol, src)), key_index.get((tv, td))
            if s is not None and t is not None:
                funnel["documentEdges"] += 1
                funnel["sameVolumeEdges"] += tv == vol
                add(s, t, note, "id")
        for src, td, note in r["same_pages"]:
            funnel["sameVolumePageReferences"] += 1
            add(key_index[(vol, src)], key_index[(vol, td)], note, "page")
        for src, tv, page, note in r["cross_pages"]:
            s = key_index[(vol, src)]
            cross_page_note[(s, tv)] = cross_page_note.get((s, tv), False) or note

    rei = json.loads((resources / "resolved-edge-index.json").read_bytes())
    vols, rdocs = rei["volumes"], rei["documents"]
    for tgt in rei["targets"]:
        t = key_index.get((vols[tgt["v"]], rdocs[tgt["v"]][tgt["d"]]))
        sources = tgt["s"]
        for k in range(0, len(sources), 2):
            s = key_index.get((vols[sources[k]], rdocs[sources[k]][sources[k + 1]]))
            if s is None or t is None:
                continue                       # a section citing: not a document
            if (s, t) not in edges:
                add(s, t, cross_page_note.get((s, docs[t]["vol"]), True), "page-x")

    src = [k[0] for k in edges]
    tgt = [k[1] for k in edges]
    note = [v[0] for v in edges.values()]
    return dict(
        docs=docs, src=src, tgt=tgt, note=note,
        funnel=dict(funnel),
        bundledCoverage=rei["coverage"], bundledEdgeIndexGenerated=rei.get("generated"),
        mapDocumentCount=map_count, mapMatched=matched,
        mapGenerated=mindex.get("generated"), mapProvenanceDigest=mindex.get("provenanceDigest"),
        mapIndexDocumentCount=mindex.get("documentCount"),
        mapClusters=len(mindex.get("clusters", [])),
        reversedRanges=reversed_ranges,
    )
