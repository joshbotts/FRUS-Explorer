# Proof: the semantic map

<!-- Written by ExportProofTests (FRUSExplorerTests/FRUSCoreKit/ExportProofTests.swift). Do not edit it by hand: change the app's text, then run `swift test --filter ExportProofTests`, which rewrites it. -->

What a reader gets from the semantic map's Export menu: the figure, whose plate is the text printed under the picture, and the regions CSV, whose preamble heads the file. Each is shown in four situations, with the map colored by region, as it opens, a slice's figure in a fifth, figures of part of the map in a sixth, and a scope of volumes in a seventh.

Read from the bundled files: semantic-map-index.json (generated 2026-10-15), the series maps' index (generated 2026-12-13, corpus e971439b), the semantic vectors' index, and administration-profiles-index.json.

Taken as given, as the screen sets them: the figure's map is 1,144 by 900 points; the camera shows the whole map, as it opens, except for the working corpus and the collection, which the map frames as it frames any set of the reader's own; the region names are the kit's choice for that camera; and the device has indexed the working corpus's three volumes.

Every export here was taken under one fixed host: FRUS Explorer 1.1, in English (United States), on 5 December 2026 at 12:00 UTC. A date's no-break spaces are written as spaces. Under each paragraph are its number (¶), what it is on the plate, and the keys of the strings it was built from, in order; a string of one short word, such as a count's noun, is named only where it stands alone.

## 1. The whole series

No scope: the map as it opens, colored by region.

### The figure and the regions CSV

#### The figure's plate

> Semantic map

¶1 · title · `semanticMap.export.figureTitle`

> Whole corpus · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.scope.wholeCorpus` · `semanticMap.lens.cluster.plate` · `analytics.export.credit %@`

> The figure covers all 314,616 documents FRUS Explorer counted in the series on October 15, 2026. The map has no axis, scale, or origin. Documents near each other are alike in meaning, but distance between far-apart regions means nothing.

¶3 · caveat · `semanticMap.plate.coverage.whole %@ %@` · `semanticMap.plate.axis` · `semanticMap.plate.position`

> An AI model and a clustering algorithm measured the entire FRUS corpus and placed 226,557 documents in similarity clusters, represented on the map as colored regions. These clusters reflect a computational measurement, not any editor’s judgment. FRUS Explorer assigned each cluster’s name from the most distinctive words in a sample of its documents.

¶4 · caveat · `semanticMap.plate.regions %@` · `semanticMap.plate.measurement` · `semanticMap.plate.names`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶5 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶6 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### The CSV's preamble

In a CSV's file, each line that begins with # is the #, then the line's text in a cell of its own, in quotation marks. The text alone is written here, after its #.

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
# Corpus: the map covers all 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, and draws them whether or not a volume has been downloaded. Only the 3 volumes indexed on this device can be opened from it.
# How to read position: documents near each other are alike in meaning, but the distance and direction between far-apart regions mean nothing. The map has no axis, scale, or origin.
# The semantic map is experimental. An AI model and a clustering algorithm placed documents in similarity clusters, drawn on the map as colored regions. These clusters reflect a computational measurement, not any editor’s judgment. FRUS Explorer named each cluster from the most distinctive words in a sample of its documents.
# Coverage: 140 regions cover 226,557 documents. The other 88,059 sit between regions and belong to none: a regions table cannot list them, and on the map they are drawn with no region name.
# Method: each document’s 256-dimension embedding was reduced to 50 dimensions (PCA) and then to the map’s two (UMAP, cosine distance, 15 neighbors), and clustered with HDBSCAN, at least 250 documents to a cluster. Each cluster’s name comes from its most distinctive words (c-TF-IDF) in up to 300 of its documents, sampled evenly: 41,670 of the 226,557 clustered.
# Map data: made on October 15, 2026, from a fixed random seed, so the same data always draws the same map.
# Color lens in effect when this export was taken: Regions. The lens changes only what the points are colored by, never where they sit.
# The map’s data holds each document’s position and region, but no titles or dates. So an export from it can name regions and counts, but not a document.
# Color separates neighboring regions rather than naming them; the names are on the map.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer computed this rather than reading it from a source. An AI model or a scoring rule stands between the volumes and the result. Cite it as FRUS Explorer's output, not as the historical record.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `semanticMap.export.table.title = semanticMap.export.title` |
| 4 | `analytics.export.field.groupedBy` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit` |
| 5 | `analytics.export.field.scope` · `analytics.export.scope.wholeCorpus` |
| 6 | `analytics.export.field.counting` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 10 | `semanticMap.export.caveat.corpus.counted %@ %@` · `semanticMap.export.caveat.corpus.reach %@` |
| 11 | `semanticMap.export.caveat.layout` |
| 12 | `semanticMap.export.caveat.experimental` |
| 13 | `semanticMap.export.caveat.unclustered.v2 %@ %@ %@` |
| 14 | `semanticMap.export.caveat.method.layout %@ %@ %@ %@ %@` · `semanticMap.export.caveat.method.labels %@ %@ %@` |
| 15 | `semanticMap.export.caveat.artifact.v2 %@` |
| 16 | `semanticMap.export.caveat.lens %@` |
| 17 | `semanticMap.export.caveat.identity` |
| 18 | `semanticMap.lens.cluster.caption` |
| 19 | `provenance.method.frusText` |
| 20 | `provenance.method.computed` |
| 22 | `analytics.export.attribution` |

#### Only in the figure's method

The metadata's method also holds these lines, which no table's does.

> Frame: rendered at 1144 × 900 points, centered on grid (0, 0) — the entire map is in frame. Those coordinates are the artifact’s own grid, recorded so this exact view can be restored; they are not a measurement, and the projection has no axis, no scale and no origin.

A line of the figure's method · `semanticMap.export.caveat.frame %lld %lld %lld %lld %@` · `semanticMap.export.caveat.frame.whole`

> Region names shown: 22 of 140, chosen to fit this plate. The app’s window is a different shape and re-runs the same rule against it, so a reader at the screen sees a different set of names — a region named here can be unnamed there, and the reverse.

A line of the figure's method · `semanticMap.export.caveat.frame.labels %lld %lld`

## 2. A working corpus of three volumes

The map scoped to a working corpus named “Berlin and the Soviet Union, 1961–1963”, which holds every document of frus1961-63v05, frus1961-63v14, frus1961-63v15. The device has indexed those three volumes.

### The figure and the regions CSV

#### The figure's plate

> Semantic map

¶1 · title · `semanticMap.export.figureTitle`

> Berlin and the Soviet Union, 1961–1963 · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `semanticMap.lens.cluster.plate` · `analytics.export.credit %@`

> The figure shows part of the map, with 188,779 of the 314,616 documents FRUS Explorer counted in the series on October 15, 2026. The map has no axis, scale, or origin. Documents near each other are alike in meaning, but distance between far-apart regions means nothing.

¶3 · caveat · `semanticMap.plate.coverage.part %@ %@ %@` · `semanticMap.plate.axis` · `semanticMap.plate.position`

> An AI model and a clustering algorithm measured the entire FRUS corpus and placed 226,557 documents in similarity clusters, represented on the map as colored regions. These clusters reflect a computational measurement, not any editor’s judgment. FRUS Explorer assigned each cluster’s name from the most distinctive words in a sample of its documents.

¶4 · caveat · `semanticMap.plate.regions %@` · `semanticMap.plate.measurement` · `semanticMap.plate.names`

> This figure only colors the 963 documents in the working corpus “Berlin and the Soviet Union, 1961–1963.” It names only their regions.

¶5 · caveat · `semanticMap.plate.scope %@` · `semanticMap.plate.scope.workingCorpus %@` · `semanticMap.plate.scope.regions`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶6 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶7 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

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
# Corpus: the map covers all 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, and draws them whether or not a volume has been downloaded. Only the 3 volumes indexed on this device can be opened from it. This table counts only documents inside the current scope. In scope: the working corpus’s 963 documents on the map, in 3 volumes.
# How to read position: documents near each other are alike in meaning, but the distance and direction between far-apart regions mean nothing. The map has no axis, scale, or origin.
# The semantic map is experimental. An AI model and a clustering algorithm placed documents in similarity clusters, drawn on the map as colored regions. These clusters reflect a computational measurement, not any editor’s judgment. FRUS Explorer named each cluster from the most distinctive words in a sample of its documents.
# Coverage: 140 regions cover 226,557 documents. The other 88,059 sit between regions and belong to none: a regions table cannot list them, and on the map they are drawn with no region name.
# Method: each document’s 256-dimension embedding was reduced to 50 dimensions (PCA) and then to the map’s two (UMAP, cosine distance, 15 neighbors), and clustered with HDBSCAN, at least 250 documents to a cluster. Each cluster’s name comes from its most distinctive words (c-TF-IDF) in up to 300 of its documents, sampled evenly: 41,670 of the 226,557 clustered.
# Map data: made on October 15, 2026, from a fixed random seed, so the same data always draws the same map.
# Color lens in effect when this export was taken: Regions. The lens changes only what the points are colored by, never where they sit.
# The map’s data holds each document’s position and region, but no titles or dates. So an export from it can name regions and counts, but not a document.
# Color separates neighboring regions rather than naming them; the names are on the map.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer computed this rather than reading it from a source. An AI model or a scoring rule stands between the volumes and the result. Cite it as FRUS Explorer's output, not as the historical record.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `semanticMap.export.table.title = semanticMap.export.title` |
| 4 | `analytics.export.field.groupedBy` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.counting` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 10 | `semanticMap.export.caveat.corpus.counted %@ %@` · `semanticMap.export.caveat.corpus.reach %@` · `semanticMap.export.caveat.scoped.table.described` · `semanticMap.scope.set.workingCorpus %@ %@` |
| 11 | `semanticMap.export.caveat.layout` |
| 12 | `semanticMap.export.caveat.experimental` |
| 13 | `semanticMap.export.caveat.unclustered.v2 %@ %@ %@` |
| 14 | `semanticMap.export.caveat.method.layout %@ %@ %@ %@ %@` · `semanticMap.export.caveat.method.labels %@ %@ %@` |
| 15 | `semanticMap.export.caveat.artifact.v2 %@` |
| 16 | `semanticMap.export.caveat.lens %@` |
| 17 | `semanticMap.export.caveat.identity` |
| 18 | `semanticMap.lens.cluster.caption` |
| 19 | `provenance.method.frusText` |
| 20 | `provenance.method.computed` |
| 22 | `analytics.export.attribution` |

#### Only in the figure's method

The metadata's method also holds these lines, which no table's does.

> Corpus: the map covers all 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, and draws them whether or not a volume has been downloaded. Only the 3 volumes indexed on this device can be opened from it. In scope: the working corpus’s 963 documents on the map, in 3 volumes.

A line of the figure's method · `semanticMap.export.caveat.corpus.counted %@ %@` · `semanticMap.export.caveat.corpus.reach %@` · `semanticMap.scope.set.workingCorpus %@ %@`

> Frame: rendered at 1144 × 900 points, centered on grid (-16131, -5132) — 46,230 × 36,370 grid units in view, with 188,779 of the map’s 314,616 documents. Those coordinates are the artifact’s own grid, recorded so this exact view can be restored; they are not a measurement, and the projection has no axis, no scale and no origin.

A line of the figure's method · `semanticMap.export.caveat.frame %lld %lld %lld %lld %@` · `semanticMap.export.caveat.frame.span.v3 %@ %@ %@ %@`

> Region names shown: 4 of 140, chosen to fit this plate. The app’s window is a different shape and re-runs the same rule against it, so a reader at the screen sees a different set of names — a region named here can be unnamed there, and the reverse.

A line of the figure's method · `semanticMap.export.caveat.frame.labels %lld %lld`

## 3. A president's term

The map scoped to John F. Kennedy's term, from the bundled administration profiles.

### The figure and the regions CSV

#### The figure's plate

> Semantic map

¶1 · title · `semanticMap.export.figureTitle`

> John F. Kennedy · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `semanticMap.lens.cluster.plate` · `analytics.export.credit %@`

> The figure covers all 314,616 documents FRUS Explorer counted in the series on October 15, 2026. The map has no axis, scale, or origin. Documents near each other are alike in meaning, but distance between far-apart regions means nothing.

¶3 · caveat · `semanticMap.plate.coverage.whole %@ %@` · `semanticMap.plate.axis` · `semanticMap.plate.position`

> An AI model and a clustering algorithm measured the entire FRUS corpus and placed 226,557 documents in similarity clusters, represented on the map as colored regions. These clusters reflect a computational measurement, not any editor’s judgment. FRUS Explorer assigned each cluster’s name from the most distinctive words in a sample of its documents.

¶4 · caveat · `semanticMap.plate.regions %@` · `semanticMap.plate.measurement` · `semanticMap.plate.names`

> This figure only colors the 10,374 documents dated in the Kennedy administration, from January 20, 1961, to November 21, 1963, the day before Johnson took office. It names only their regions.

¶5 · caveat · `semanticMap.plate.scope %@` · `semanticMap.plate.scope.term %@ %@ %@ %@` · `semanticMap.plate.scope.regions`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶6 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶7 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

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
# Corpus: the map covers all 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, and draws them whether or not a volume has been downloaded. Only the 3 volumes indexed on this device can be opened from it. This table counts only documents inside the current scope. In scope: the 10,374 documents on the map dated in the term, January 20, 1961, to November 21, 1963, in 31 volumes. Of them, 946 are dated to a span rather than a day, and are in scope because the span overlaps the term.
# How to read position: documents near each other are alike in meaning, but the distance and direction between far-apart regions mean nothing. The map has no axis, scale, or origin.
# The semantic map is experimental. An AI model and a clustering algorithm placed documents in similarity clusters, drawn on the map as colored regions. These clusters reflect a computational measurement, not any editor’s judgment. FRUS Explorer named each cluster from the most distinctive words in a sample of its documents.
# Coverage: 140 regions cover 226,557 documents. The other 88,059 sit between regions and belong to none: a regions table cannot list them, and on the map they are drawn with no region name.
# Method: each document’s 256-dimension embedding was reduced to 50 dimensions (PCA) and then to the map’s two (UMAP, cosine distance, 15 neighbors), and clustered with HDBSCAN, at least 250 documents to a cluster. Each cluster’s name comes from its most distinctive words (c-TF-IDF) in up to 300 of its documents, sampled evenly: 41,670 of the 226,557 clustered.
# Map data: made on October 15, 2026, from a fixed random seed, so the same data always draws the same map.
# Color lens in effect when this export was taken: Regions. The lens changes only what the points are colored by, never where they sit.
# The map’s data holds each document’s position and region, but no titles or dates. So an export from it can name regions and counts, but not a document.
# Color separates neighboring regions rather than naming them; the names are on the map.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer computed this rather than reading it from a source. An AI model or a scoring rule stands between the volumes and the result. Cite it as FRUS Explorer's output, not as the historical record.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `semanticMap.export.table.title = semanticMap.export.title` |
| 4 | `analytics.export.field.groupedBy` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.counting` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 10 | `semanticMap.export.caveat.corpus.counted %@ %@` · `semanticMap.export.caveat.corpus.reach %@` · `semanticMap.export.caveat.scoped.table.described` · `semanticMap.scope.term %@ %@ %@ %@` · `semanticMap.scope.term.spans.many %@` |
| 11 | `semanticMap.export.caveat.layout` |
| 12 | `semanticMap.export.caveat.experimental` |
| 13 | `semanticMap.export.caveat.unclustered.v2 %@ %@ %@` |
| 14 | `semanticMap.export.caveat.method.layout %@ %@ %@ %@ %@` · `semanticMap.export.caveat.method.labels %@ %@ %@` |
| 15 | `semanticMap.export.caveat.artifact.v2 %@` |
| 16 | `semanticMap.export.caveat.lens %@` |
| 17 | `semanticMap.export.caveat.identity` |
| 18 | `semanticMap.lens.cluster.caption` |
| 19 | `provenance.method.frusText` |
| 20 | `provenance.method.computed` |
| 22 | `analytics.export.attribution` |

#### Only in the figure's method

The metadata's method also holds these lines, which no table's does.

> Corpus: the map covers all 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, and draws them whether or not a volume has been downloaded. Only the 3 volumes indexed on this device can be opened from it. In scope: the 10,374 documents on the map dated in the term, January 20, 1961, to November 21, 1963, in 31 volumes. Of them, 946 are dated to a span rather than a day, and are in scope because the span overlaps the term.

A line of the figure's method · `semanticMap.export.caveat.corpus.counted %@ %@` · `semanticMap.export.caveat.corpus.reach %@` · `semanticMap.scope.term %@ %@ %@ %@` · `semanticMap.scope.term.spans.many %@`

> Frame: rendered at 1144 × 900 points, centered on grid (0, 0) — the entire map is in frame. Those coordinates are the artifact’s own grid, recorded so this exact view can be restored; they are not a measurement, and the projection has no axis, no scale and no origin.

A line of the figure's method · `semanticMap.export.caveat.frame %lld %lld %lld %lld %@` · `semanticMap.export.caveat.frame.whole`

> Region names shown: 12 of 140, chosen to fit this plate. The app’s window is a different shape and re-runs the same rule against it, so a reader at the screen sees a different set of names — a region named here can be unnamed there, and the reverse.

A line of the figure's method · `semanticMap.export.caveat.frame.labels %lld %lld`

## 4. A small collection

The map scoped to a collection named “Reading list”, which holds the first 24 documents of frus1961-63v05: few enough to be drawn as markers.

### The figure and the regions CSV

#### The figure's plate

> Semantic map

¶1 · title · `semanticMap.export.figureTitle`

> Reading list · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `semanticMap.lens.cluster.plate` · `analytics.export.credit %@`

> The figure shows part of the map, with 156,874 of the 314,616 documents FRUS Explorer counted in the series on October 15, 2026. The map has no axis, scale, or origin. Documents near each other are alike in meaning, but distance between far-apart regions means nothing.

¶3 · caveat · `semanticMap.plate.coverage.part %@ %@ %@` · `semanticMap.plate.axis` · `semanticMap.plate.position`

> An AI model and a clustering algorithm measured the entire FRUS corpus and placed 226,557 documents in similarity clusters, represented on the map as colored regions. These clusters reflect a computational measurement, not any editor’s judgment. FRUS Explorer assigned each cluster’s name from the most distinctive words in a sample of its documents.

¶4 · caveat · `semanticMap.plate.regions %@` · `semanticMap.plate.measurement` · `semanticMap.plate.names`

> This figure only colors the 24 documents in the collection “Reading list.” It names only their regions. These documents are drawn as ringed markers, enlarged only so that they can be seen.

¶5 · caveat · `semanticMap.plate.scope %@` · `semanticMap.plate.scope.collection %@` · `semanticMap.plate.scope.regions` · `semanticMap.plate.markers.many`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶6 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶7 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Semantic map regions
# Grouped by: Documents
# Scope: Reading list
# Counting: Documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: the map covers all 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, and draws them whether or not a volume has been downloaded. Only the 3 volumes indexed on this device can be opened from it. This table counts only documents inside the current scope. In scope: the collection’s 24 documents on the map, in 1 volume.
# How to read position: documents near each other are alike in meaning, but the distance and direction between far-apart regions mean nothing. The map has no axis, scale, or origin.
# The semantic map is experimental. An AI model and a clustering algorithm placed documents in similarity clusters, drawn on the map as colored regions. These clusters reflect a computational measurement, not any editor’s judgment. FRUS Explorer named each cluster from the most distinctive words in a sample of its documents.
# Coverage: 140 regions cover 226,557 documents. The other 88,059 sit between regions and belong to none: a regions table cannot list them, and on the map they are drawn with no region name.
# Method: each document’s 256-dimension embedding was reduced to 50 dimensions (PCA) and then to the map’s two (UMAP, cosine distance, 15 neighbors), and clustered with HDBSCAN, at least 250 documents to a cluster. Each cluster’s name comes from its most distinctive words (c-TF-IDF) in up to 300 of its documents, sampled evenly: 41,670 of the 226,557 clustered.
# Map data: made on October 15, 2026, from a fixed random seed, so the same data always draws the same map.
# Color lens in effect when this export was taken: Regions. The lens changes only what the points are colored by, never where they sit.
# The map’s data holds each document’s position and region, but no titles or dates. So an export from it can name regions and counts, but not a document.
# Color separates neighboring regions rather than naming them; the names are on the map.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer computed this rather than reading it from a source. An AI model or a scoring rule stands between the volumes and the result. Cite it as FRUS Explorer's output, not as the historical record.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `semanticMap.export.table.title = semanticMap.export.title` |
| 4 | `analytics.export.field.groupedBy` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.counting` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 10 | `semanticMap.export.caveat.corpus.counted %@ %@` · `semanticMap.export.caveat.corpus.reach %@` · `semanticMap.export.caveat.scoped.table.described` · `semanticMap.scope.set.collection %@ %@` |
| 11 | `semanticMap.export.caveat.layout` |
| 12 | `semanticMap.export.caveat.experimental` |
| 13 | `semanticMap.export.caveat.unclustered.v2 %@ %@ %@` |
| 14 | `semanticMap.export.caveat.method.layout %@ %@ %@ %@ %@` · `semanticMap.export.caveat.method.labels %@ %@ %@` |
| 15 | `semanticMap.export.caveat.artifact.v2 %@` |
| 16 | `semanticMap.export.caveat.lens %@` |
| 17 | `semanticMap.export.caveat.identity` |
| 18 | `semanticMap.lens.cluster.caption` |
| 19 | `provenance.method.frusText` |
| 20 | `provenance.method.computed` |
| 22 | `analytics.export.attribution` |

#### Only in the figure's method

The metadata's method also holds these lines, which no table's does.

> Corpus: the map covers all 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, and draws them whether or not a volume has been downloaded. Only the 3 volumes indexed on this device can be opened from it. In scope: the collection’s 24 documents on the map, in 1 volume.

A line of the figure's method · `semanticMap.export.caveat.corpus.counted %@ %@` · `semanticMap.export.caveat.corpus.reach %@` · `semanticMap.scope.set.collection %@ %@`

> Frame: rendered at 1144 × 900 points, centered on grid (-16178, -7292) — 39,366 × 30,970 grid units in view, with 156,874 of the map’s 314,616 documents. Those coordinates are the artifact’s own grid, recorded so this exact view can be restored; they are not a measurement, and the projection has no axis, no scale and no origin.

A line of the figure's method · `semanticMap.export.caveat.frame %lld %lld %lld %lld %@` · `semanticMap.export.caveat.frame.span.v3 %@ %@ %@ %@`

> Region names shown: 1 of 140, chosen to fit this plate. The app’s window is a different shape and re-runs the same rule against it, so a reader at the screen sees a different set of names — a region named here can be unnamed there, and the reverse.

A line of the figure's method · `semanticMap.export.caveat.frame.labels %lld %lld`

> The scope’s 24 documents on the map are each drawn as a ringed marker, larger than other documents’ points, so that each can be seen; a marker’s size says nothing about its document.

A line of the figure's method · `semanticMap.export.caveat.markers.many %@`

## 5. A slice

The map sliced from frus1961-63v05 to frus1961-63v14, two of the device's volumes, with no scope: the figure lays every document out between the two and names no region.

### The figure

#### The figure's plate

> Semantic map

¶1 · title · `semanticMap.export.figureTitle`

> Whole corpus · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.scope.wholeCorpus` · `semanticMap.lens.cluster.plate` · `analytics.export.credit %@`

> The figure covers all 314,616 documents FRUS Explorer counted in the series on October 15, 2026. Left to right is how far each document leans in meaning from FRUS, 1961–1963, vol. V, toward vol. XIV. Up and down is the middle year its volume covers, with later years higher, not its own date. Positions are approximate, so a small gap means little.

¶3 · caveat · `semanticMap.plate.coverage.whole %@ %@` · `semanticMap.plate.slice.across %@ %@` · `semanticMap.plate.slice.height` · `semanticMap.plate.slice.approximate`

> An AI model measured each document’s meaning, and FRUS Explorer placed the documents by it. The colors show the semantic map’s regions: similarity clusters that an AI model and a clustering algorithm measured.

¶4 · caveat · `semanticMap.plate.slice.measured` · `semanticMap.plate.slice.colors`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶5 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶6 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### The method, as the image's metadata holds it

```text
# FRUS Explorer — analytics export
#
# Figure: Semantic map
# Grouped by: Documents
# Scope: Whole corpus
# Counting: Documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: the map covers all 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, and draws them whether or not a volume has been downloaded. Only the 3 volumes indexed on this device can be opened from it.
# Slice: in place of the map, this figure lays the documents out between two volumes. Left to right is how far each document leans in meaning from FRUS, 1961–1963, vol. V, toward vol. XIV. Up and down is the middle year its volume covers, with later years higher, not the document’s own date. The map’s region names are left out, because a region’s place is on the map and not on the slice.
# The semantic map is experimental. An AI model and a clustering algorithm placed documents in similarity clusters, drawn on the map as colored regions. These clusters reflect a computational measurement, not any editor’s judgment. FRUS Explorer named each cluster from the most distinctive words in a sample of its documents.
# Coverage: 140 regions cover 226,557 documents. The other 88,059 sit between regions and belong to none: a regions table cannot list them, and on the map they are drawn with no region name.
# Method: each document’s 256-dimension embedding was reduced to 50 dimensions (PCA) and then to the map’s two (UMAP, cosine distance, 15 neighbors), and clustered with HDBSCAN, at least 250 documents to a cluster. Each cluster’s name comes from its most distinctive words (c-TF-IDF) in up to 300 of its documents, sampled evenly: 41,670 of the 226,557 clustered.
# Map data: made on October 15, 2026, from a fixed random seed, so the same data always draws the same map.
# Color lens in effect when this export was taken: Regions. The lens changes only what the points are colored by, never where they sit.
# The map’s data holds each document’s position and region, but no titles or dates. So an export from it can name regions and counts, but not a document.
# Color separates neighboring regions rather than naming them; the names are on the map.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer computed this rather than reading it from a source. An AI model or a scoring rule stands between the volumes and the result. Cite it as FRUS Explorer's output, not as the historical record.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `semanticMap.export.figureTitle` |
| 4 | `analytics.export.field.groupedBy` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit` |
| 5 | `analytics.export.field.scope` · `analytics.export.scope.wholeCorpus` |
| 6 | `analytics.export.field.counting` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 10 | `semanticMap.export.caveat.corpus.counted %@ %@` · `semanticMap.export.caveat.corpus.reach %@` |
| 11 | `semanticMap.export.caveat.slice %@ %@` · `semanticMap.plate.slice.across %@ %@` |
| 12 | `semanticMap.export.caveat.experimental` |
| 13 | `semanticMap.export.caveat.unclustered.v2 %@ %@ %@` |
| 14 | `semanticMap.export.caveat.method.layout %@ %@ %@ %@ %@` · `semanticMap.export.caveat.method.labels %@ %@ %@` |
| 15 | `semanticMap.export.caveat.artifact.v2 %@` |
| 16 | `semanticMap.export.caveat.lens %@` |
| 17 | `semanticMap.export.caveat.identity` |
| 18 | `semanticMap.lens.cluster.caption` |
| 19 | `provenance.method.frusText` |
| 20 | `provenance.method.computed` |
| 22 | `analytics.export.attribution` |

## 6. Part of the map

The map moved to one region, as the region's list moves it, so that most documents fall outside the figure: to “edc nato nuclear”, with no scope and with the working corpus; to “kashmir goi pakistan”, where none of the collection's documents is; and the slice, zoomed in four times. The regions CSV is the same at any zoom.

### The figure, with no scope

#### The figure's plate

> Semantic map

¶1 · title · `semanticMap.export.figureTitle`

> Whole corpus · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.scope.wholeCorpus` · `semanticMap.lens.cluster.plate` · `analytics.export.credit %@`

> The figure shows part of the map, with 21,085 of the 314,616 documents FRUS Explorer counted in the series on October 15, 2026. The map has no axis, scale, or origin. Documents near each other are alike in meaning, but distance between far-apart regions means nothing.

¶3 · caveat · `semanticMap.plate.coverage.part %@ %@ %@` · `semanticMap.plate.axis` · `semanticMap.plate.position`

> An AI model and a clustering algorithm measured the entire FRUS corpus and placed 226,557 documents in similarity clusters, represented on the map as colored regions. These clusters reflect a computational measurement, not any editor’s judgment. FRUS Explorer assigned each cluster’s name from the most distinctive words in a sample of its documents.

¶4 · caveat · `semanticMap.plate.regions %@` · `semanticMap.plate.measurement` · `semanticMap.plate.names`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶5 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶6 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### Only in the figure's method

The metadata's method also holds these lines, which no table's does.

> Frame: rendered at 1144 × 900 points, centered on grid (-16379, -978) — 9,152 × 7,200 grid units in view, with 21,085 of the map’s 314,616 documents. Those coordinates are the artifact’s own grid, recorded so this exact view can be restored; they are not a measurement, and the projection has no axis, no scale and no origin.

A line of the figure's method · `semanticMap.export.caveat.frame %lld %lld %lld %lld %@` · `semanticMap.export.caveat.frame.span.v3 %@ %@ %@ %@`

> Region names shown: 5 of 140, chosen to fit this plate. The app’s window is a different shape and re-runs the same rule against it, so a reader at the screen sees a different set of names — a region named here can be unnamed there, and the reverse.

A line of the figure's method · `semanticMap.export.caveat.frame.labels %lld %lld`

### The figure, with the working corpus

#### The figure's plate

> Semantic map

¶1 · title · `semanticMap.export.figureTitle`

> Berlin and the Soviet Union, 1961–1963 · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `semanticMap.lens.cluster.plate` · `analytics.export.credit %@`

> The figure shows part of the map, with 21,085 of the 314,616 documents FRUS Explorer counted in the series on October 15, 2026. The map has no axis, scale, or origin. Documents near each other are alike in meaning, but distance between far-apart regions means nothing.

¶3 · caveat · `semanticMap.plate.coverage.part %@ %@ %@` · `semanticMap.plate.axis` · `semanticMap.plate.position`

> An AI model and a clustering algorithm measured the entire FRUS corpus and placed 226,557 documents in similarity clusters, represented on the map as colored regions. These clusters reflect a computational measurement, not any editor’s judgment. FRUS Explorer assigned each cluster’s name from the most distinctive words in a sample of its documents.

¶4 · caveat · `semanticMap.plate.regions %@` · `semanticMap.plate.measurement` · `semanticMap.plate.names`

> This figure only colors the 963 documents in the working corpus “Berlin and the Soviet Union, 1961–1963,” and shows 874 of them. It names only their regions.

¶5 · caveat · `semanticMap.plate.scope %@` · `semanticMap.plate.scope.part %@ %@` · `semanticMap.plate.scope.workingCorpus %@` · `semanticMap.plate.scope.regions`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶6 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶7 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### Only in the figure's method

The metadata's method also holds these lines, which no table's does.

> Corpus: the map covers all 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, and draws them whether or not a volume has been downloaded. Only the 3 volumes indexed on this device can be opened from it. In scope: the working corpus’s 963 documents on the map, in 3 volumes.

A line of the figure's method · `semanticMap.export.caveat.corpus.counted %@ %@` · `semanticMap.export.caveat.corpus.reach %@` · `semanticMap.scope.set.workingCorpus %@ %@`

> Frame: rendered at 1144 × 900 points, centered on grid (-16379, -978) — 9,152 × 7,200 grid units in view, with 21,085 of the map’s 314,616 documents. Those coordinates are the artifact’s own grid, recorded so this exact view can be restored; they are not a measurement, and the projection has no axis, no scale and no origin.

A line of the figure's method · `semanticMap.export.caveat.frame %lld %lld %lld %lld %@` · `semanticMap.export.caveat.frame.span.v3 %@ %@ %@ %@`

> Region names shown: 2 of 140, chosen to fit this plate. The app’s window is a different shape and re-runs the same rule against it, so a reader at the screen sees a different set of names — a region named here can be unnamed there, and the reverse.

A line of the figure's method · `semanticMap.export.caveat.frame.labels %lld %lld`

### The figure, with the collection

#### The figure's plate

> Semantic map

¶1 · title · `semanticMap.export.figureTitle`

> Reading list · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `semanticMap.lens.cluster.plate` · `analytics.export.credit %@`

> The figure shows part of the map, with 12,684 of the 314,616 documents FRUS Explorer counted in the series on October 15, 2026. The map has no axis, scale, or origin. Documents near each other are alike in meaning, but distance between far-apart regions means nothing.

¶3 · caveat · `semanticMap.plate.coverage.part %@ %@ %@` · `semanticMap.plate.axis` · `semanticMap.plate.position`

> An AI model and a clustering algorithm measured the entire FRUS corpus and placed 226,557 documents in similarity clusters, represented on the map as colored regions. These clusters reflect a computational measurement, not any editor’s judgment. FRUS Explorer assigned each cluster’s name from the most distinctive words in a sample of its documents.

¶4 · caveat · `semanticMap.plate.regions %@` · `semanticMap.plate.measurement` · `semanticMap.plate.names`

> This figure does not show the 24 documents in the collection “Reading list,” so it colors none.

¶5 · caveat · `semanticMap.plate.scope.outside %@` · `semanticMap.plate.scope.collection %@`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶6 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶7 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### Only in the figure's method

The metadata's method also holds these lines, which no table's does.

> Corpus: the map covers all 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, and draws them whether or not a volume has been downloaded. Only the 3 volumes indexed on this device can be opened from it. In scope: the collection’s 24 documents on the map, in 1 volume.

A line of the figure's method · `semanticMap.export.caveat.corpus.counted %@ %@` · `semanticMap.export.caveat.corpus.reach %@` · `semanticMap.scope.set.collection %@ %@`

> Frame: rendered at 1144 × 900 points, centered on grid (-20083, 3522) — 9,152 × 7,200 grid units in view, with 12,684 of the map’s 314,616 documents. Those coordinates are the artifact’s own grid, recorded so this exact view can be restored; they are not a measurement, and the projection has no axis, no scale and no origin.

A line of the figure's method · `semanticMap.export.caveat.frame %lld %lld %lld %lld %@` · `semanticMap.export.caveat.frame.span.v3 %@ %@ %@ %@`

### The figure of the slice

#### The figure's plate

> Semantic map

¶1 · title · `semanticMap.export.figureTitle`

> Whole corpus · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.scope.wholeCorpus` · `semanticMap.lens.cluster.plate` · `analytics.export.credit %@`

> The figure shows part of the layout, with 61,935 of the 314,616 documents FRUS Explorer counted in the series on October 15, 2026. Left to right is how far each document leans in meaning from FRUS, 1961–1963, vol. V, toward vol. XIV. Up and down is the middle year its volume covers, with later years higher, not its own date. Positions are approximate, so a small gap means little.

¶3 · caveat · `semanticMap.plate.coverage.part.slice %@ %@ %@` · `semanticMap.plate.slice.across %@ %@` · `semanticMap.plate.slice.height` · `semanticMap.plate.slice.approximate`

> An AI model measured each document’s meaning, and FRUS Explorer placed the documents by it. The colors show the semantic map’s regions: similarity clusters that an AI model and a clustering algorithm measured.

¶4 · caveat · `semanticMap.plate.slice.measured` · `semanticMap.plate.slice.colors`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶5 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶6 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

## 7. A scope of volumes

The map scoped By Subseries to 1961-63: all 27 of its volumes, whether or not the device has indexed them.

### The figure and the regions CSV

#### The figure's plate

> Semantic map

¶1 · title · `semanticMap.export.figureTitle`

> 1961-63 · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `semanticMap.lens.cluster.plate` · `analytics.export.credit %@`

> The figure covers all 314,616 documents FRUS Explorer counted in the series on October 15, 2026. The map has no axis, scale, or origin. Documents near each other are alike in meaning, but distance between far-apart regions means nothing.

¶3 · caveat · `semanticMap.plate.coverage.whole %@ %@` · `semanticMap.plate.axis` · `semanticMap.plate.position`

> An AI model and a clustering algorithm measured the entire FRUS corpus and placed 226,557 documents in similarity clusters, represented on the map as colored regions. These clusters reflect a computational measurement, not any editor’s judgment. FRUS Explorer assigned each cluster’s name from the most distinctive words in a sample of its documents.

¶4 · caveat · `semanticMap.plate.regions %@` · `semanticMap.plate.measurement` · `semanticMap.plate.names`

> This figure only colors the 10,476 documents in the 27 volumes of “1961-63.” It names only their regions.

¶5 · caveat · `semanticMap.plate.scope %@` · `semanticMap.plate.scope.volumes %@ %@` · `semanticMap.plate.scope.regions`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶6 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶7 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Semantic map regions
# Grouped by: Documents
# Scope: 1961-63
# Counting: Documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: the map covers all 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, and draws them whether or not a volume has been downloaded. Only the 3 volumes indexed on this device can be opened from it. The current scope covers 10,476 of those documents, and this table counts only documents inside it.
# How to read position: documents near each other are alike in meaning, but the distance and direction between far-apart regions mean nothing. The map has no axis, scale, or origin.
# The semantic map is experimental. An AI model and a clustering algorithm placed documents in similarity clusters, drawn on the map as colored regions. These clusters reflect a computational measurement, not any editor’s judgment. FRUS Explorer named each cluster from the most distinctive words in a sample of its documents.
# Coverage: 140 regions cover 226,557 documents. The other 88,059 sit between regions and belong to none: a regions table cannot list them, and on the map they are drawn with no region name.
# Method: each document’s 256-dimension embedding was reduced to 50 dimensions (PCA) and then to the map’s two (UMAP, cosine distance, 15 neighbors), and clustered with HDBSCAN, at least 250 documents to a cluster. Each cluster’s name comes from its most distinctive words (c-TF-IDF) in up to 300 of its documents, sampled evenly: 41,670 of the 226,557 clustered.
# Map data: made on October 15, 2026, from a fixed random seed, so the same data always draws the same map.
# Color lens in effect when this export was taken: Regions. The lens changes only what the points are colored by, never where they sit.
# The map’s data holds each document’s position and region, but no titles or dates. So an export from it can name regions and counts, but not a document.
# Color separates neighboring regions rather than naming them; the names are on the map.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer computed this rather than reading it from a source. An AI model or a scoring rule stands between the volumes and the result. Cite it as FRUS Explorer's output, not as the historical record.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `semanticMap.export.table.title = semanticMap.export.title` |
| 4 | `analytics.export.field.groupedBy` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.counting` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 10 | `semanticMap.export.caveat.corpus.counted %@ %@` · `semanticMap.export.caveat.corpus.reach %@` · `semanticMap.export.caveat.scoped.table %@` |
| 11 | `semanticMap.export.caveat.layout` |
| 12 | `semanticMap.export.caveat.experimental` |
| 13 | `semanticMap.export.caveat.unclustered.v2 %@ %@ %@` |
| 14 | `semanticMap.export.caveat.method.layout %@ %@ %@ %@ %@` · `semanticMap.export.caveat.method.labels %@ %@ %@` |
| 15 | `semanticMap.export.caveat.artifact.v2 %@` |
| 16 | `semanticMap.export.caveat.lens %@` |
| 17 | `semanticMap.export.caveat.identity` |
| 18 | `semanticMap.lens.cluster.caption` |
| 19 | `provenance.method.frusText` |
| 20 | `provenance.method.computed` |
| 22 | `analytics.export.attribution` |

#### Only in the figure's method

The metadata's method also holds these lines, which no table's does.

> Corpus: the map covers all 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, and draws them whether or not a volume has been downloaded. Only the 3 volumes indexed on this device can be opened from it. The current scope covers 10,476 of those documents.

A line of the figure's method · `semanticMap.export.caveat.corpus.counted %@ %@` · `semanticMap.export.caveat.corpus.reach %@` · `semanticMap.export.caveat.scoped.figure %@`

> Frame: rendered at 1144 × 900 points, centered on grid (0, 0) — the entire map is in frame. Those coordinates are the artifact’s own grid, recorded so this exact view can be restored; they are not a measurement, and the projection has no axis, no scale and no origin.

A line of the figure's method · `semanticMap.export.caveat.frame %lld %lld %lld %lld %@` · `semanticMap.export.caveat.frame.whole`

> Region names shown: 12 of 140, chosen to fit this plate. The app’s window is a different shape and re-runs the same rule against it, so a reader at the screen sees a different set of names — a region named here can be unnamed there, and the reverse.

A line of the figure's method · `semanticMap.export.caveat.frame.labels %lld %lld`
