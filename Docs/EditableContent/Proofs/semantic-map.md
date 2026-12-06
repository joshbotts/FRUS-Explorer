# Proof: the semantic map

<!-- Written by ExportProofTests (FRUSExplorerTests/FRUSCoreKit/ExportProofTests.swift). Do not edit it by hand: change the app's text, then run `swift test --filter ExportProofTests`, which rewrites it. -->

What a reader gets from the semantic map's Export menu: the figure, whose plate is the text printed under the picture, and the regions CSV, whose preamble heads the file. Each is shown in three situations, with the map colored by region, as it opens.

Read from the bundled files: semantic-map-index.json (generated 2026-10-15), the series maps' index (generated 2026-12-01, corpus 216cdb76), the semantic vectors' index, and administration-profiles-index.json.

Taken as given, as the screen sets them: the figure's map is 1,144 by 900 points; the camera shows the whole map, as it opens, except for the working corpus, which the map frames as it frames any set of the reader's own; the region names are the kit's choice for that camera; and the device has indexed the working corpus's three volumes.

Every export here was taken under one fixed host: FRUS Explorer 1.1, in English (United States), on 5 December 2026 at 12:00 UTC. A date's no-break spaces are written as spaces. Under each paragraph are its number (¶), what it is on the plate, and the keys of the strings it was built from, in order; a string of one short word, such as a count's noun, is named only where it stands alone.

## 1. The whole series

No scope: the map as it opens, colored by region.

### The figure and the regions CSV

#### The figure's plate

> Semantic map

¶1 · title · `semanticMap.export.figureTitle`

> Whole corpus · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.scope.wholeCorpus` · `analytics.export.credit %@`

> Corpus: the map is a bundled artifact covering all 314616 documents in the published series, and draws them whether or not a volume has been downloaded. Only the 3 volumes indexed on this device can be opened from it.

¶3 · caveat · `semanticMap.export.caveat.corpus.whole %lld` · `semanticMap.export.caveat.corpus.reach %@`

> How to read position: the projection preserves local similarity, so documents near each other are alike. Distances between far-apart regions are not meaningful, and neither is direction — there is no axis, no scale and no origin.

¶4 · caveat · `semanticMap.export.caveat.layout`

> This surface is experimental. The regions are detected by an AI model and a clustering algorithm, not by an editor, and their names are the most distinctive words in a sample of each region’s documents — not subject headings.

¶5 · caveat · `semanticMap.export.caveat.experimental`

> Coverage: 140 regions cover 226557 documents. The other 88059 sit between regions and belong to none: a regions table cannot list them, and on the map they are drawn with no region name.

¶6 · caveat · `semanticMap.export.caveat.unclustered %lld %lld %lld`

> Method: PCA-50 -> UMAP-2 (cosine) from 256 dimensions (neighbors 15), clustered with HDBSCAN(min_cluster_size=250) over the 2-D embedding. Labels: c-TF-IDF over up to 300 stride-sampled documents per cluster (41670 read of 226557 clustered).

¶7 · caveat · `semanticMap.export.caveat.method %@ %lld %lld %@ %@`

> Artifact: generated 2026-10-15, provenance 89481b1869da1880c599a6923df9a90bef19fc402c3db5a370ead2809b7e6101. The layout is pinned to a fixed seed, so the same artifact always draws the same map.

¶8 · caveat · `semanticMap.export.caveat.artifact %@ %@`

> Color lens in effect when this export was taken: Regions. The lens changes only what the points are colored by, never where they sit.

¶9 · caveat · `semanticMap.export.caveat.lens %@`

> The map artifact stores positions and region membership only — no document titles and no dates — so an export from it can name regions and counts, and cannot name a document.

¶10 · caveat · `semanticMap.export.caveat.identity`

> Color separates neighboring regions rather than naming them; the names are on the map.

¶11 · caveat · `semanticMap.lens.cluster.caption`

> Frame: rendered at 1144 × 900 points, centered on grid (0, 0) — 76266 × 60000 grid units in view. Those coordinates are the artifact’s own grid, recorded so this exact view can be restored; they are not a measurement, and the projection has no axis, no scale and no origin.

¶12 · caveat · `semanticMap.export.caveat.frame %lld %lld %lld %lld %@` · `semanticMap.export.caveat.frame.span %lld %lld`

> Region names shown: 22 of 140, chosen to fit this plate. The app’s window is a different shape and re-runs the same rule against it, so a reader at the screen sees a different set of names — a region named here can be unnamed there, and the reverse.

¶13 · caveat · `semanticMap.export.caveat.frame.labels %lld %lld`

> Read from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value was parsed out of printed prose, this app did the reading.

¶14 · caveat · `provenance.method.frusText`

> Computed by this app rather than read from a source — a model or a scoring rule stands between the volumes and this figure. Cite it as the app's output, not the record's.

¶15 · caveat · `provenance.method.computed`

> Foreign Relations of the United States, published by the Office of the Historian, U.S. Department of State. Public domain.

¶16 · credit · `analytics.export.plateAttribution`

> The underlying numbers are available as a CSV export from FRUS Explorer, with the full method statement.

¶17 · data pointer · `analytics.export.figure.seeData`

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Semantic map regions
# Grouped by: Documents
# Scope: Whole corpus
# Counting: Documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# [the figure's ¶3–¶11 and ¶14–¶15, word for word]
#
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
```

Not in the CSV: the figure's ¶12–¶13.

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `semanticMap.export.table.title = semanticMap.export.title` |
| 4 | `analytics.export.field.groupedBy` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit` |
| 5 | `analytics.export.field.scope` · `analytics.export.scope.wholeCorpus` |
| 6 | `analytics.export.field.counting` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 12 | `analytics.export.attribution` |

## 2. A working corpus of three volumes

The map scoped to a working corpus named “Berlin and the Soviet Union, 1961–1963”, which holds every document of frus1961-63v05, frus1961-63v14, frus1961-63v15. The device has indexed those three volumes.

### The figure and the regions CSV

#### The figure's plate

> Semantic map

¶1 · title · `semanticMap.export.figureTitle`

> Berlin and the Soviet Union, 1961–1963 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.credit %@`

> Corpus: the map is a bundled artifact covering all 314616 documents in the published series, and draws them whether or not a volume has been downloaded. Only the 3 volumes indexed on this device can be opened from it. The current scope covers 963 of those documents; every count in this export is taken inside that scope. In scope: the working corpus’s 963 documents on the map, in 3 volumes.

¶3 · caveat · `semanticMap.export.caveat.corpus.whole %lld` · `semanticMap.export.caveat.corpus.reach %@` · `semanticMap.export.caveat.scoped %lld` · `semanticMap.scope.set.workingCorpus %@ %@`

> How to read position: the projection preserves local similarity, so documents near each other are alike. Distances between far-apart regions are not meaningful, and neither is direction — there is no axis, no scale and no origin.

¶4 · caveat · `semanticMap.export.caveat.layout`

> This surface is experimental. The regions are detected by an AI model and a clustering algorithm, not by an editor, and their names are the most distinctive words in a sample of each region’s documents — not subject headings.

¶5 · caveat · `semanticMap.export.caveat.experimental`

> Coverage: 140 regions cover 226557 documents. The other 88059 sit between regions and belong to none: a regions table cannot list them, and on the map they are drawn with no region name.

¶6 · caveat · `semanticMap.export.caveat.unclustered %lld %lld %lld`

> Method: PCA-50 -> UMAP-2 (cosine) from 256 dimensions (neighbors 15), clustered with HDBSCAN(min_cluster_size=250) over the 2-D embedding. Labels: c-TF-IDF over up to 300 stride-sampled documents per cluster (41670 read of 226557 clustered).

¶7 · caveat · `semanticMap.export.caveat.method %@ %lld %lld %@ %@`

> Artifact: generated 2026-10-15, provenance 89481b1869da1880c599a6923df9a90bef19fc402c3db5a370ead2809b7e6101. The layout is pinned to a fixed seed, so the same artifact always draws the same map.

¶8 · caveat · `semanticMap.export.caveat.artifact %@ %@`

> Color lens in effect when this export was taken: Regions. The lens changes only what the points are colored by, never where they sit.

¶9 · caveat · `semanticMap.export.caveat.lens %@`

> The map artifact stores positions and region membership only — no document titles and no dates — so an export from it can name regions and counts, and cannot name a document.

¶10 · caveat · `semanticMap.export.caveat.identity`

> Color separates neighboring regions rather than naming them; the names are on the map.

¶11 · caveat · `semanticMap.lens.cluster.caption`

> Frame: rendered at 1144 × 900 points, centered on grid (-16131, -5132) — 46230 × 36370 grid units in view. Those coordinates are the artifact’s own grid, recorded so this exact view can be restored; they are not a measurement, and the projection has no axis, no scale and no origin.

¶12 · caveat · `semanticMap.export.caveat.frame %lld %lld %lld %lld %@` · `semanticMap.export.caveat.frame.span %lld %lld`

> Region names shown: 4 of 140, chosen to fit this plate. The app’s window is a different shape and re-runs the same rule against it, so a reader at the screen sees a different set of names — a region named here can be unnamed there, and the reverse.

¶13 · caveat · `semanticMap.export.caveat.frame.labels %lld %lld`

> Read from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value was parsed out of printed prose, this app did the reading.

¶14 · caveat · `provenance.method.frusText`

> Computed by this app rather than read from a source — a model or a scoring rule stands between the volumes and this figure. Cite it as the app's output, not the record's.

¶15 · caveat · `provenance.method.computed`

> Foreign Relations of the United States, published by the Office of the Historian, U.S. Department of State. Public domain.

¶16 · credit · `analytics.export.plateAttribution`

> The underlying numbers are available as a CSV export from FRUS Explorer, with the full method statement.

¶17 · data pointer · `analytics.export.figure.seeData`

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Semantic map regions
# Grouped by: Documents
# Scope: Berlin and the Soviet Union, 1961–1963
# Counting: Documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# [the figure's ¶3–¶11 and ¶14–¶15, word for word]
#
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
```

Not in the CSV: the figure's ¶12–¶13.

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `semanticMap.export.table.title = semanticMap.export.title` |
| 4 | `analytics.export.field.groupedBy` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.counting` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 12 | `analytics.export.attribution` |

## 3. A president's term

The map scoped to John F. Kennedy's term, from the bundled administration profiles.

### The figure and the regions CSV

#### The figure's plate

> Semantic map

¶1 · title · `semanticMap.export.figureTitle`

> John F. Kennedy · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.credit %@`

> Corpus: the map is a bundled artifact covering all 314616 documents in the published series, and draws them whether or not a volume has been downloaded. Only the 3 volumes indexed on this device can be opened from it. The current scope covers 10374 of those documents; every count in this export is taken inside that scope. In scope: the 10,374 documents on the map dated in the term, January 20, 1961 to November 21, 1963, in 31 volumes. 946 of them are dated to a span rather than a day, and are in scope because the span meets the term.

¶3 · caveat · `semanticMap.export.caveat.corpus.whole %lld` · `semanticMap.scope.term.spans.many %@` · `semanticMap.export.caveat.corpus.reach %@` · `semanticMap.export.caveat.scoped %lld` · `semanticMap.scope.term %@ %@ %@ %@`

> How to read position: the projection preserves local similarity, so documents near each other are alike. Distances between far-apart regions are not meaningful, and neither is direction — there is no axis, no scale and no origin.

¶4 · caveat · `semanticMap.export.caveat.layout`

> This surface is experimental. The regions are detected by an AI model and a clustering algorithm, not by an editor, and their names are the most distinctive words in a sample of each region’s documents — not subject headings.

¶5 · caveat · `semanticMap.export.caveat.experimental`

> Coverage: 140 regions cover 226557 documents. The other 88059 sit between regions and belong to none: a regions table cannot list them, and on the map they are drawn with no region name.

¶6 · caveat · `semanticMap.export.caveat.unclustered %lld %lld %lld`

> Method: PCA-50 -> UMAP-2 (cosine) from 256 dimensions (neighbors 15), clustered with HDBSCAN(min_cluster_size=250) over the 2-D embedding. Labels: c-TF-IDF over up to 300 stride-sampled documents per cluster (41670 read of 226557 clustered).

¶7 · caveat · `semanticMap.export.caveat.method %@ %lld %lld %@ %@`

> Artifact: generated 2026-10-15, provenance 89481b1869da1880c599a6923df9a90bef19fc402c3db5a370ead2809b7e6101. The layout is pinned to a fixed seed, so the same artifact always draws the same map.

¶8 · caveat · `semanticMap.export.caveat.artifact %@ %@`

> Color lens in effect when this export was taken: Regions. The lens changes only what the points are colored by, never where they sit.

¶9 · caveat · `semanticMap.export.caveat.lens %@`

> The map artifact stores positions and region membership only — no document titles and no dates — so an export from it can name regions and counts, and cannot name a document.

¶10 · caveat · `semanticMap.export.caveat.identity`

> Color separates neighboring regions rather than naming them; the names are on the map.

¶11 · caveat · `semanticMap.lens.cluster.caption`

> Frame: rendered at 1144 × 900 points, centered on grid (0, 0) — 76266 × 60000 grid units in view. Those coordinates are the artifact’s own grid, recorded so this exact view can be restored; they are not a measurement, and the projection has no axis, no scale and no origin.

¶12 · caveat · `semanticMap.export.caveat.frame %lld %lld %lld %lld %@` · `semanticMap.export.caveat.frame.span %lld %lld`

> Region names shown: 12 of 140, chosen to fit this plate. The app’s window is a different shape and re-runs the same rule against it, so a reader at the screen sees a different set of names — a region named here can be unnamed there, and the reverse.

¶13 · caveat · `semanticMap.export.caveat.frame.labels %lld %lld`

> Read from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value was parsed out of printed prose, this app did the reading.

¶14 · caveat · `provenance.method.frusText`

> Computed by this app rather than read from a source — a model or a scoring rule stands between the volumes and this figure. Cite it as the app's output, not the record's.

¶15 · caveat · `provenance.method.computed`

> Foreign Relations of the United States, published by the Office of the Historian, U.S. Department of State. Public domain.

¶16 · credit · `analytics.export.plateAttribution`

> The underlying numbers are available as a CSV export from FRUS Explorer, with the full method statement.

¶17 · data pointer · `analytics.export.figure.seeData`

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Semantic map regions
# Grouped by: Documents
# Scope: John F. Kennedy
# Counting: Documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# [the figure's ¶3–¶11 and ¶14–¶15, word for word]
#
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
```

Not in the CSV: the figure's ¶12–¶13.

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `semanticMap.export.table.title = semanticMap.export.title` |
| 4 | `analytics.export.field.groupedBy` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.counting` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 12 | `analytics.export.attribution` |
