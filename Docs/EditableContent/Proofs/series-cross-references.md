# Proof: the series' cross-references

<!-- Written by ExportProofTests (FRUSExplorerTests/FRUSCoreKit/ExportProofTests.swift). Do not edit it by hand: change the app's text, then run `swift test --filter ExportProofTests`, which rewrites it. -->

What a reader gets from the cross-reference graph beside the semantic map: the figure and the table of the most-cited documents in scope, in the map's four situations, with the map colored by region, figures of part of the graph in a fifth, a scope of volumes in a sixth, and a range of dates in a seventh.

Read from the bundled files: semantic-map-index.json (generated 2026-10-15), the series maps' index (generated 2026-12-19, corpus e971439b), the semantic vectors' index, administration-profiles-index.json and presidential-handovers.json.

Taken as given: the ranks of the documents the figure names, which the app picks by measuring its labels' font. Here they are ranks 1 to 10, for the working corpus ranks 1, 2 and 5, to show the sentence a figure writes when it skips a rank, and for the collection ranks 1 to 3. The figure is 1,144 by 900 points and shows the whole graph, as it opens, except for the working corpus and the collection, which the graph frames as the map does. The device has indexed the working corpus's three volumes.

Every export here was taken under one fixed host: FRUS Explorer 1.1, in English (United States), on 5 December 2026 at 12:00 UTC. A date's no-break spaces are written as spaces. Under each paragraph are its number (¶), what it is on the plate, and the keys of the strings it was built from, in order; a string of one short word, such as a count's noun, is named only where it stands alone.

## 1. The whole series

No scope: the map as it opens, colored by region.

### The figure and the most-cited table

#### The figure's plate

> The series’ cross-references

¶1 · title · `seriesMaps.graph.export.title`

> Whole corpus · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.scope.wholeCorpus` · `semanticMap.lens.cluster.plate` · `analytics.export.credit %@`

> The figure covers all 314,616 documents FRUS Explorer counted in the series on October 15, 2026, and draws lines to show the cross-references between them that are established in editorial annotation. Blue-gray lines show footnote references, while amber show in-text references (for example, those in editorial notes).

¶3 · caveat · `semanticMap.plate.coverage.whole %@ %@` · `seriesMaps.graph.plate.covers %@ %@` · `seriesMaps.graph.plate.links`

> Documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by citation density, so that linked documents pull each other together. Text labels identify the 10 documents most cited across the series. The colors come from similarity clusters measured by an AI model.

¶4 · caveat · `seriesMaps.graph.plate.position` · `seriesMaps.graph.plate.labels.whole %@` · `semanticMap.lens.cluster.plateSentence`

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
# Figure: The series’ cross-references
# Grouped by: Documents and the editorial cross-references between them
# Scope: Whole corpus
# Counting: Links
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded.
# The graph draws 146,699 links between 122,545 documents. Of these links, 139,285 are in footnotes.
# These references reflect the editors’ annotations, which capture different kinds of relationships between the documents. See each footnote for the specific substantive, operational, or archival connection that was described.
# How to read position: documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by citation density, so that linked documents pull each other together. Each citation pulls two documents together like a spring, while every document pushes the others away. The largest group of documents joined by citations, the central web, fills the middle, turned so that its eras broadly follow the clock. The smaller groups sit around it, each at the place on the clock for its documents’ average date, the smallest nearest the rim; documents with no link stand on the rim at the place for their own date. The layout’s random seed is 18610810, so the same files always draw the same graph. A scope keeps the layout of the whole series and fades what it leaves out.
# Every line is a citation from one printed document to another: blue-gray in a footnote, amber in an editorial note or the text. A line that leaves or enters the scope is drawn dimmer than one inside it. A citation printed without a link in the published volume is not drawn.
# Color lens in effect when this export was taken: Regions, the semantic map’s. The lens changes only how the documents are colored.
# Files: made on December 19, 2026, from the FRUS volumes as published that day, with the documents in the semantic map’s order.
# FRUS Explorer read the text and editorial apparatus of the FRUS volumes. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer computed part of this, with an AI model or with rules of its own. Cite that part as FRUS Explorer’s output, not as the historical record.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `seriesMaps.graph.export.title` |
| 4 | `analytics.export.field.groupedBy` · `seriesMaps.graph.export.axis` |
| 5 | `analytics.export.field.scope` · `analytics.export.scope.wholeCorpus` |
| 6 | `analytics.export.field.counting` · `seriesMaps.graph.export.unit` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 10 | `seriesMaps.export.corpus.counted %@ %@` |
| 11 | `seriesMaps.graph.summary.whole %@ %@` · `seriesMaps.graph.summary.footnotes.many` |
| 12 | `seriesMaps.graph.export.footnotes.v2` |
| 13 | `seriesMaps.graph.export.layout.v2 %@` |
| 14 | `seriesMaps.graph.export.links` · `seriesMaps.graph.export.links.unlinked` |
| 15 | `seriesMaps.export.lens %@` |
| 16 | `seriesMaps.export.artifact.v2 %@` |
| 17 | `provenance.method.frusText.amongOthers` |
| 18 | `provenance.method.computed` |
| 20 | `analytics.export.attribution` |

#### Only in the figure's method

The metadata's method also holds these lines, which no table's does.

> Frame: the figure shows the whole graph.

A line of the figure's method · `seriesMaps.graph.export.frame.whole`

> Labels name the 10 documents most cited in the series, each by the name historians use or by its short form volume and id.

A line of the figure's method · `seriesMaps.graph.export.labels.whole %@`

> A label sits above its document, or beside it if it would cover another label or document, joined to it by a line. Documents drawn on top of one another share a label, with their entries ordered by most cited.

A line of the figure's method · `seriesMaps.graph.export.labels.placed`

## 2. A working corpus of three volumes

The map scoped to a working corpus named “Berlin and the Soviet Union, 1961–1963”, which holds every document of frus1961-63v05, frus1961-63v14, frus1961-63v15. The device has indexed those three volumes.

### The figure and the most-cited table

#### The figure's plate

> The series’ cross-references

¶1 · title · `seriesMaps.graph.export.title`

> Berlin and the Soviet Union, 1961–1963 · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `semanticMap.lens.cluster.plate` · `analytics.export.credit %@`

> The figure shows part of the graph, with 237,845 of the 314,616 documents FRUS Explorer counted in the series on October 15, 2026. It draws lines to show the cross-references that are established in editorial annotation. Blue-gray lines show footnote references, while amber show in-text references (for example, those in editorial notes).

¶3 · caveat · `seriesMaps.graph.plate.covers.part %@ %@ %@` · `seriesMaps.graph.plate.lines` · `seriesMaps.graph.plate.links`

> Documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by citation density, so that linked documents pull each other together. The colors come from similarity clusters measured by an AI model.

¶4 · caveat · `seriesMaps.graph.plate.position` · `semanticMap.lens.cluster.plateSentence`

> This figure only colors and labels the 963 documents in the working corpus “Berlin and the Soviet Union, 1961–1963.” Text labels identify the most cited of these documents whose labels fit: those ranked 1, 2, and 5. Their citations are counted from the whole series, not only from these documents.

¶5 · caveat · `seriesMaps.graph.plate.scope %@` · `semanticMap.plate.scope.workingCorpus %@` · `seriesMaps.graph.plate.labels.ranks %@`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶6 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶7 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: The series’ cross-references
# Grouped by: Documents and the editorial cross-references between them
# Scope: Berlin and the Soviet Union, 1961–1963
# Counting: Links
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded. This table lists the most cited documents in the current scope. Their citations are counted from the whole series, not only from these documents. In scope: the working corpus’s 963 documents on the map, in 3 volumes.
# In scope: 569 links between its documents, 508 of them in footnotes. The dimmer lines are 157 links that leave the scope and 131 that enter it.
# These references reflect the editors’ annotations, which capture different kinds of relationships between the documents. See each footnote for the specific substantive, operational, or archival connection that was described.
# How to read position: documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by citation density, so that linked documents pull each other together. Each citation pulls two documents together like a spring, while every document pushes the others away. The largest group of documents joined by citations, the central web, fills the middle, turned so that its eras broadly follow the clock. The smaller groups sit around it, each at the place on the clock for its documents’ average date, the smallest nearest the rim; documents with no link stand on the rim at the place for their own date. The layout’s random seed is 18610810, so the same files always draw the same graph. A scope keeps the layout of the whole series and fades what it leaves out.
# Every line is a citation from one printed document to another: blue-gray in a footnote, amber in an editorial note or the text. A line that leaves or enters the scope is drawn dimmer than one inside it. A citation printed without a link in the published volume is not drawn.
# Color lens in effect when this export was taken: Regions, the semantic map’s. The lens changes only how the documents are colored.
# Files: made on December 19, 2026, from the FRUS volumes as published that day, with the documents in the semantic map’s order.
# FRUS Explorer read the text and editorial apparatus of the FRUS volumes. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer computed part of this, with an AI model or with rules of its own. Cite that part as FRUS Explorer’s output, not as the historical record.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `seriesMaps.graph.export.title` |
| 4 | `analytics.export.field.groupedBy` · `seriesMaps.graph.export.axis` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.counting` · `seriesMaps.graph.export.unit` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 10 | `seriesMaps.export.corpus.counted %@ %@` · `seriesMaps.graph.export.scoped.table.described` · `semanticMap.scope.set.workingCorpus %@ %@` |
| 11 | `seriesMaps.graph.summary.scoped.many` · `seriesMaps.graph.summary.crossing %@ %@` |
| 12 | `seriesMaps.graph.export.footnotes.v2` |
| 13 | `seriesMaps.graph.export.layout.v2 %@` |
| 14 | `seriesMaps.graph.export.links` · `seriesMaps.graph.export.links.unlinked` |
| 15 | `seriesMaps.export.lens %@` |
| 16 | `seriesMaps.export.artifact.v2 %@` |
| 17 | `provenance.method.frusText.amongOthers` |
| 18 | `provenance.method.computed` |
| 20 | `analytics.export.attribution` |

#### Only in the figure's method

The metadata's method also holds these lines, which no table's does.

> Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded. In scope: the working corpus’s 963 documents on the map, in 3 volumes.

A line of the figure's method · `seriesMaps.export.corpus.counted %@ %@` · `semanticMap.scope.set.workingCorpus %@ %@`

> Frame: the figure shows part of the graph, with 237,845 of its 314,616 documents. The figure is centered at -8,588 across and 1,351 up on the graph’s own grid, which runs from -30,000 to 30,000 each way. It is 67,639 units wide and 53,212 high. These numbers only record which part of the graph is shown.

A line of the figure's method · `seriesMaps.graph.export.frame.part %@ %@` · `seriesMaps.graph.export.frame.place %@ %@ %@ %@ %@ %@`

> Labels name 3 of the scope’s documents: those ranked 1, 2, and 5 among them by their citations from anywhere in the series. The others are left out where a label would cover another label or a document, or where a document lies outside the frame. They name each document by the name historians use or by its short form volume and id.

A line of the figure's method · `seriesMaps.graph.export.labels.ranks %@ %@`

> A label sits above its document, or beside it if it would cover another label or document, joined to it by a line. Documents drawn on top of one another share a label, with their entries ordered by most cited.

A line of the figure's method · `seriesMaps.graph.export.labels.placed`

## 3. A president's term

The map scoped to John F. Kennedy's term, from the bundled administration profiles.

### The figure and the most-cited table

#### The figure's plate

> The series’ cross-references

¶1 · title · `seriesMaps.graph.export.title`

> John F. Kennedy · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `semanticMap.lens.cluster.plate` · `analytics.export.credit %@`

> The figure covers all 314,616 documents FRUS Explorer counted in the series on October 15, 2026, and draws lines to show the cross-references between them that are established in editorial annotation. Blue-gray lines show footnote references, while amber show in-text references (for example, those in editorial notes).

¶3 · caveat · `semanticMap.plate.coverage.whole %@ %@` · `seriesMaps.graph.plate.covers %@ %@` · `seriesMaps.graph.plate.links`

> Documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by citation density, so that linked documents pull each other together. The colors come from similarity clusters measured by an AI model.

¶4 · caveat · `seriesMaps.graph.plate.position` · `semanticMap.lens.cluster.plateSentence`

> This figure only colors and labels the 10,376 documents dated in the Kennedy administration, from January 20, 1961, to November 22, 1963, the day Johnson took office. Text labels identify the 10 most cited of these documents. Their citations are counted from the whole series, not only from these documents.

¶5 · caveat · `seriesMaps.graph.plate.scope %@` · `semanticMap.plate.scope.term %@ %@ %@ %@` · `seriesMaps.graph.plate.labels %@`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶6 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶7 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: The series’ cross-references
# Grouped by: Documents and the editorial cross-references between them
# Scope: John F. Kennedy
# Counting: Links
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded. This table lists the most cited documents in the current scope. Their citations are counted from the whole series, not only from these documents. In scope: the 10,376 documents on the map dated in the term, January 20, 1961, to November 22, 1963, in 31 volumes. Of them, 945 are dated to a span rather than a day, and are in scope because the span overlaps the term.
# In scope: 6,046 links between its documents, 5,611 of them in footnotes. The dimmer lines are 181 links that leave the scope and 402 that enter it.
# These references reflect the editors’ annotations, which capture different kinds of relationships between the documents. See each footnote for the specific substantive, operational, or archival connection that was described.
# How to read position: documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by citation density, so that linked documents pull each other together. Each citation pulls two documents together like a spring, while every document pushes the others away. The largest group of documents joined by citations, the central web, fills the middle, turned so that its eras broadly follow the clock. The smaller groups sit around it, each at the place on the clock for its documents’ average date, the smallest nearest the rim; documents with no link stand on the rim at the place for their own date. The layout’s random seed is 18610810, so the same files always draw the same graph. A scope keeps the layout of the whole series and fades what it leaves out.
# Every line is a citation from one printed document to another: blue-gray in a footnote, amber in an editorial note or the text. A line that leaves or enters the scope is drawn dimmer than one inside it. A citation printed without a link in the published volume is not drawn.
# Color lens in effect when this export was taken: Regions, the semantic map’s. The lens changes only how the documents are colored.
# Files: made on December 19, 2026, from the FRUS volumes as published that day, with the documents in the semantic map’s order.
# FRUS Explorer read the text and editorial apparatus of the FRUS volumes. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer computed part of this, with an AI model or with rules of its own. Cite that part as FRUS Explorer’s output, not as the historical record.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `seriesMaps.graph.export.title` |
| 4 | `analytics.export.field.groupedBy` · `seriesMaps.graph.export.axis` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.counting` · `seriesMaps.graph.export.unit` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 10 | `seriesMaps.export.corpus.counted %@ %@` · `seriesMaps.graph.export.scoped.table.described` · `semanticMap.scope.term %@ %@ %@ %@` · `semanticMap.scope.term.spans.many %@` |
| 11 | `seriesMaps.graph.summary.scoped.many` · `seriesMaps.graph.summary.crossing %@ %@` |
| 12 | `seriesMaps.graph.export.footnotes.v2` |
| 13 | `seriesMaps.graph.export.layout.v2 %@` |
| 14 | `seriesMaps.graph.export.links` · `seriesMaps.graph.export.links.unlinked` |
| 15 | `seriesMaps.export.lens %@` |
| 16 | `seriesMaps.export.artifact.v2 %@` |
| 17 | `provenance.method.frusText.amongOthers` |
| 18 | `provenance.method.computed` |
| 20 | `analytics.export.attribution` |

#### Only in the figure's method

The metadata's method also holds these lines, which no table's does.

> Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded. In scope: the 10,376 documents on the map dated in the term, January 20, 1961, to November 22, 1963, in 31 volumes. Of them, 945 are dated to a span rather than a day, and are in scope because the span overlaps the term.

A line of the figure's method · `seriesMaps.export.corpus.counted %@ %@` · `semanticMap.scope.term %@ %@ %@ %@` · `semanticMap.scope.term.spans.many %@`

> Frame: the figure shows the whole graph.

A line of the figure's method · `seriesMaps.graph.export.frame.whole`

> Labels name the 10 documents in the scope most cited from anywhere in the series, each by the name historians use or by its short form volume and id.

A line of the figure's method · `seriesMaps.graph.export.labels %@`

> A label sits above its document, or beside it if it would cover another label or document, joined to it by a line. Documents drawn on top of one another share a label, with their entries ordered by most cited.

A line of the figure's method · `seriesMaps.graph.export.labels.placed`

## 4. A small collection

The map scoped to a collection named “Reading list”, which holds the first 24 documents of frus1961-63v05: few enough to be drawn as markers.

### The figure and the most-cited table

#### The figure's plate

> The series’ cross-references

¶1 · title · `seriesMaps.graph.export.title`

> Reading list · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `semanticMap.lens.cluster.plate` · `analytics.export.credit %@`

> The figure shows part of the graph, with 90,289 of the 314,616 documents FRUS Explorer counted in the series on October 15, 2026. It draws lines to show the cross-references that are established in editorial annotation. Blue-gray lines show footnote references, while amber show in-text references (for example, those in editorial notes).

¶3 · caveat · `seriesMaps.graph.plate.covers.part %@ %@ %@` · `seriesMaps.graph.plate.lines` · `seriesMaps.graph.plate.links`

> Documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by citation density, so that linked documents pull each other together. The colors come from similarity clusters measured by an AI model.

¶4 · caveat · `seriesMaps.graph.plate.position` · `semanticMap.lens.cluster.plateSentence`

> This figure only colors and labels the 24 documents in the collection “Reading list.” Text labels identify the 3 most cited of these documents. Their citations are counted from the whole series, not only from these documents. These documents are drawn as ringed markers, enlarged only so that they can be seen.

¶5 · caveat · `seriesMaps.graph.plate.scope %@` · `semanticMap.plate.scope.collection %@` · `seriesMaps.graph.plate.labels %@` · `semanticMap.plate.markers.many`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶6 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶7 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: The series’ cross-references
# Grouped by: Documents and the editorial cross-references between them
# Scope: Reading list
# Counting: Links
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded. This table lists the most cited documents in the current scope. Their citations are counted from the whole series, not only from these documents. In scope: the collection’s 24 documents on the map, in 1 volume.
# In scope: 8 links between its documents, 8 of them in footnotes. The dimmer lines are 7 links that leave the scope and 4 that enter it.
# These references reflect the editors’ annotations, which capture different kinds of relationships between the documents. See each footnote for the specific substantive, operational, or archival connection that was described.
# How to read position: documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by citation density, so that linked documents pull each other together. Each citation pulls two documents together like a spring, while every document pushes the others away. The largest group of documents joined by citations, the central web, fills the middle, turned so that its eras broadly follow the clock. The smaller groups sit around it, each at the place on the clock for its documents’ average date, the smallest nearest the rim; documents with no link stand on the rim at the place for their own date. The layout’s random seed is 18610810, so the same files always draw the same graph. A scope keeps the layout of the whole series and fades what it leaves out.
# Every line is a citation from one printed document to another: blue-gray in a footnote, amber in an editorial note or the text. A line that leaves or enters the scope is drawn dimmer than one inside it. A citation printed without a link in the published volume is not drawn.
# Color lens in effect when this export was taken: Regions, the semantic map’s. The lens changes only how the documents are colored.
# Files: made on December 19, 2026, from the FRUS volumes as published that day, with the documents in the semantic map’s order.
# FRUS Explorer read the text and editorial apparatus of the FRUS volumes. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer computed part of this, with an AI model or with rules of its own. Cite that part as FRUS Explorer’s output, not as the historical record.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `seriesMaps.graph.export.title` |
| 4 | `analytics.export.field.groupedBy` · `seriesMaps.graph.export.axis` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.counting` · `seriesMaps.graph.export.unit` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 10 | `seriesMaps.export.corpus.counted %@ %@` · `seriesMaps.graph.export.scoped.table.described` · `semanticMap.scope.set.collection %@ %@` |
| 11 | `seriesMaps.graph.summary.scoped.many` · `seriesMaps.graph.summary.crossing %@ %@` |
| 12 | `seriesMaps.graph.export.footnotes.v2` |
| 13 | `seriesMaps.graph.export.layout.v2 %@` |
| 14 | `seriesMaps.graph.export.links` · `seriesMaps.graph.export.links.unlinked` |
| 15 | `seriesMaps.export.lens %@` |
| 16 | `seriesMaps.export.artifact.v2 %@` |
| 17 | `provenance.method.frusText.amongOthers` |
| 18 | `provenance.method.computed` |
| 20 | `analytics.export.attribution` |

#### Only in the figure's method

The metadata's method also holds these lines, which no table's does.

> Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded. In scope: the collection’s 24 documents on the map, in 1 volume.

A line of the figure's method · `seriesMaps.export.corpus.counted %@ %@` · `semanticMap.scope.set.collection %@ %@`

> Frame: the figure shows part of the graph, with 90,289 of its 314,616 documents. The figure is centered at -17,051 across and 6,630 up on the graph’s own grid, which runs from -30,000 to 30,000 each way. It is 40,745 units wide and 32,055 high. These numbers only record which part of the graph is shown.

A line of the figure's method · `seriesMaps.graph.export.frame.part %@ %@` · `seriesMaps.graph.export.frame.place %@ %@ %@ %@ %@ %@`

> Labels name the 3 documents in the scope most cited from anywhere in the series, each by the name historians use or by its short form volume and id.

A line of the figure's method · `seriesMaps.graph.export.labels %@`

> A label sits above its document, or beside it if it would cover another label or document, joined to it by a line. Documents drawn on top of one another share a label, with their entries ordered by most cited.

A line of the figure's method · `seriesMaps.graph.export.labels.placed`

> The scope’s 24 documents on the graph are drawn as ringed markers, enlarged only so that they can be seen.

A line of the figure's method · `seriesMaps.graph.export.markers.many %@`

## 5. Part of the graph

The graph zoomed in, so that most documents fall outside the figure: with no scope, near the most cited documents of 1945, where ranks 2, 3 and 7 are named; with the working corpus, near its middle, where ranks 1 and 2 are named; and with the collection, where none of its documents is. The table is the same at any zoom.

### The figure, with no scope

#### The figure's plate

> The series’ cross-references

¶1 · title · `seriesMaps.graph.export.title`

> Whole corpus · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.scope.wholeCorpus` · `semanticMap.lens.cluster.plate` · `analytics.export.credit %@`

> The figure shows part of the graph, with 701 of the 314,616 documents FRUS Explorer counted in the series on October 15, 2026. It draws lines to show the cross-references that are established in editorial annotation. Blue-gray lines show footnote references, while amber show in-text references (for example, those in editorial notes).

¶3 · caveat · `seriesMaps.graph.plate.covers.part %@ %@ %@` · `seriesMaps.graph.plate.lines` · `seriesMaps.graph.plate.links`

> Documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by citation density, so that linked documents pull each other together. Text labels identify the most cited documents that fit, ranked 2, 3, and 7 by citations across the series. The colors come from similarity clusters measured by an AI model.

¶4 · caveat · `seriesMaps.graph.plate.position` · `seriesMaps.graph.plate.labels.whole.ranks %@` · `semanticMap.lens.cluster.plateSentence`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶5 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶6 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### Only in the figure's method

The metadata's method also holds these lines, which no table's does.

> Frame: the figure shows part of the graph, with 701 of its 314,616 documents. The figure is centered at 5,555 across and -1,000 up on the graph’s own grid, which runs from -30,000 to 30,000 each way. It is 2,288 units wide and 1,800 high. These numbers only record which part of the graph is shown.

A line of the figure's method · `seriesMaps.graph.export.frame.part %@ %@` · `seriesMaps.graph.export.frame.place %@ %@ %@ %@ %@ %@`

> Labels name 3 of the 10 documents most cited in the series: those ranked 2, 3, and 7. The others are left out where a label would cover another label or a document, or where a document lies outside the frame. They name each document by the name historians use or by its short form volume and id.

A line of the figure's method · `seriesMaps.graph.export.labels.whole.ranks %@ %@ %@`

> A label sits above its document, or beside it if it would cover another label or document, joined to it by a line. Documents drawn on top of one another share a label, with their entries ordered by most cited.

A line of the figure's method · `seriesMaps.graph.export.labels.placed`

### The figure, with the working corpus

#### The figure's plate

> The series’ cross-references

¶1 · title · `seriesMaps.graph.export.title`

> Berlin and the Soviet Union, 1961–1963 · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `semanticMap.lens.cluster.plate` · `analytics.export.credit %@`

> The figure shows part of the graph, with 13,120 of the 314,616 documents FRUS Explorer counted in the series on October 15, 2026. It draws lines to show the cross-references that are established in editorial annotation. Blue-gray lines show footnote references, while amber show in-text references (for example, those in editorial notes).

¶3 · caveat · `seriesMaps.graph.plate.covers.part %@ %@ %@` · `seriesMaps.graph.plate.lines` · `seriesMaps.graph.plate.links`

> Documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by citation density, so that linked documents pull each other together. The colors come from similarity clusters measured by an AI model.

¶4 · caveat · `seriesMaps.graph.plate.position` · `semanticMap.lens.cluster.plateSentence`

> This figure only colors and labels the 963 documents in the working corpus “Berlin and the Soviet Union, 1961–1963,” and shows 342 of them. Text labels identify the 2 most cited of these documents. Their citations are counted from the whole series, not only from these documents.

¶5 · caveat · `seriesMaps.graph.plate.scope %@` · `seriesMaps.graph.plate.scope.part %@ %@` · `semanticMap.plate.scope.workingCorpus %@` · `seriesMaps.graph.plate.labels %@`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶6 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶7 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### Only in the figure's method

The metadata's method also holds these lines, which no table's does.

> Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded. In scope: the working corpus’s 963 documents on the map, in 3 volumes.

A line of the figure's method · `seriesMaps.export.corpus.counted %@ %@` · `semanticMap.scope.set.workingCorpus %@ %@`

> Frame: the figure shows part of the graph, with 13,120 of its 314,616 documents. The figure is centered at -8,588 across and 1,351 up on the graph’s own grid, which runs from -30,000 to 30,000 each way. It is 15,253 units wide and 12,000 high. These numbers only record which part of the graph is shown.

A line of the figure's method · `seriesMaps.graph.export.frame.part %@ %@` · `seriesMaps.graph.export.frame.place %@ %@ %@ %@ %@ %@`

> Labels name the 2 documents in the scope most cited from anywhere in the series, each by the name historians use or by its short form volume and id.

A line of the figure's method · `seriesMaps.graph.export.labels %@`

> A label sits above its document, or beside it if it would cover another label or document, joined to it by a line. Documents drawn on top of one another share a label, with their entries ordered by most cited.

A line of the figure's method · `seriesMaps.graph.export.labels.placed`

### The figure, with the collection

#### The figure's plate

> The series’ cross-references

¶1 · title · `seriesMaps.graph.export.title`

> Reading list · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `semanticMap.lens.cluster.plate` · `analytics.export.credit %@`

> The figure shows part of the graph, with 910 of the 314,616 documents FRUS Explorer counted in the series on October 15, 2026. It draws lines to show the cross-references that are established in editorial annotation. Blue-gray lines show footnote references, while amber show in-text references (for example, those in editorial notes).

¶3 · caveat · `seriesMaps.graph.plate.covers.part %@ %@ %@` · `seriesMaps.graph.plate.lines` · `seriesMaps.graph.plate.links`

> Documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by citation density, so that linked documents pull each other together. The colors come from similarity clusters measured by an AI model.

¶4 · caveat · `seriesMaps.graph.plate.position` · `semanticMap.lens.cluster.plateSentence`

> This figure does not show the 24 documents in the collection “Reading list,” so it colors and labels none.

¶5 · caveat · `seriesMaps.graph.plate.scope.outside %@` · `semanticMap.plate.scope.collection %@`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶6 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶7 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### Only in the figure's method

The metadata's method also holds these lines, which no table's does.

> Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded. In scope: the collection’s 24 documents on the map, in 1 volume.

A line of the figure's method · `seriesMaps.export.corpus.counted %@ %@` · `semanticMap.scope.set.collection %@ %@`

> Frame: the figure shows part of the graph, with 910 of its 314,616 documents. The figure is centered at -17,000 across and 6,600 up on the graph’s own grid, which runs from -30,000 to 30,000 each way. It is 7,626 units wide and 6,000 high. These numbers only record which part of the graph is shown.

A line of the figure's method · `seriesMaps.graph.export.frame.part %@ %@` · `seriesMaps.graph.export.frame.place %@ %@ %@ %@ %@ %@`

## 6. A scope of volumes

The map scoped By Subseries to 1961-63: all 27 of its volumes, whether or not the device has indexed them.

### The figure and the most-cited table

#### The figure's plate

> The series’ cross-references

¶1 · title · `seriesMaps.graph.export.title`

> 1961-63 · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `semanticMap.lens.cluster.plate` · `analytics.export.credit %@`

> The figure covers all 314,616 documents FRUS Explorer counted in the series on October 15, 2026, and draws lines to show the cross-references between them that are established in editorial annotation. Blue-gray lines show footnote references, while amber show in-text references (for example, those in editorial notes).

¶3 · caveat · `semanticMap.plate.coverage.whole %@ %@` · `seriesMaps.graph.plate.covers %@ %@` · `seriesMaps.graph.plate.links`

> Documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by citation density, so that linked documents pull each other together. The colors come from similarity clusters measured by an AI model.

¶4 · caveat · `seriesMaps.graph.plate.position` · `semanticMap.lens.cluster.plateSentence`

> This figure only colors and labels the 10,476 documents in the 27 volumes of “1961-63.” Text labels identify the 10 most cited of these documents. Their citations are counted from the whole series, not only from these documents.

¶5 · caveat · `seriesMaps.graph.plate.scope %@` · `semanticMap.plate.scope.volumes %@ %@` · `seriesMaps.graph.plate.labels %@`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶6 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶7 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: The series’ cross-references
# Grouped by: Documents and the editorial cross-references between them
# Scope: 1961-63
# Counting: Links
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded. The current scope covers 10,476 of them, and this table lists the most cited of those. Their citations are counted from the whole series, not only from these documents.
# In scope: 6,029 links between its documents, 5,573 of them in footnotes. The dimmer lines are 83 links that leave the scope and 500 that enter it.
# These references reflect the editors’ annotations, which capture different kinds of relationships between the documents. See each footnote for the specific substantive, operational, or archival connection that was described.
# How to read position: documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by citation density, so that linked documents pull each other together. Each citation pulls two documents together like a spring, while every document pushes the others away. The largest group of documents joined by citations, the central web, fills the middle, turned so that its eras broadly follow the clock. The smaller groups sit around it, each at the place on the clock for its documents’ average date, the smallest nearest the rim; documents with no link stand on the rim at the place for their own date. The layout’s random seed is 18610810, so the same files always draw the same graph. A scope keeps the layout of the whole series and fades what it leaves out.
# Every line is a citation from one printed document to another: blue-gray in a footnote, amber in an editorial note or the text. A line that leaves or enters the scope is drawn dimmer than one inside it. A citation printed without a link in the published volume is not drawn.
# Color lens in effect when this export was taken: Regions, the semantic map’s. The lens changes only how the documents are colored.
# Files: made on December 19, 2026, from the FRUS volumes as published that day, with the documents in the semantic map’s order.
# FRUS Explorer read the text and editorial apparatus of the FRUS volumes. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer computed part of this, with an AI model or with rules of its own. Cite that part as FRUS Explorer’s output, not as the historical record.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `seriesMaps.graph.export.title` |
| 4 | `analytics.export.field.groupedBy` · `seriesMaps.graph.export.axis` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.counting` · `seriesMaps.graph.export.unit` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 10 | `seriesMaps.export.corpus.counted %@ %@` · `seriesMaps.graph.export.scoped.table %@` |
| 11 | `seriesMaps.graph.summary.scoped.many` · `seriesMaps.graph.summary.crossing %@ %@` |
| 12 | `seriesMaps.graph.export.footnotes.v2` |
| 13 | `seriesMaps.graph.export.layout.v2 %@` |
| 14 | `seriesMaps.graph.export.links` · `seriesMaps.graph.export.links.unlinked` |
| 15 | `seriesMaps.export.lens %@` |
| 16 | `seriesMaps.export.artifact.v2 %@` |
| 17 | `provenance.method.frusText.amongOthers` |
| 18 | `provenance.method.computed` |
| 20 | `analytics.export.attribution` |

#### Only in the figure's method

The metadata's method also holds these lines, which no table's does.

> Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded. The current scope covers 10,476 of them.

A line of the figure's method · `seriesMaps.export.corpus.counted %@ %@` · `seriesMaps.graph.export.scoped %@`

> Frame: the figure shows the whole graph.

A line of the figure's method · `seriesMaps.graph.export.frame.whole`

> Labels name the 10 documents in the scope most cited from anywhere in the series, each by the name historians use or by its short form volume and id.

A line of the figure's method · `seriesMaps.graph.export.labels %@`

> A label sits above its document, or beside it if it would cover another label or document, joined to it by a line. Documents drawn on top of one another share a label, with their entries ordered by most cited.

A line of the figure's method · `seriesMaps.graph.export.labels.placed`

## 7. A range of dates

The map scoped by Dates to the thirteen days of the Cuban missile crisis, October 16 to 28, 1962.

### The figure and the most-cited table

#### The figure's plate

> The series’ cross-references

¶1 · title · `seriesMaps.graph.export.title`

> October 16 to 28, 1962 · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `semanticMap.scope.range.name %@ %@` · `semanticMap.lens.cluster.plate` · `analytics.export.credit %@`

> The figure covers all 314,616 documents FRUS Explorer counted in the series on October 15, 2026, and draws lines to show the cross-references between them that are established in editorial annotation. Blue-gray lines show footnote references, while amber show in-text references (for example, those in editorial notes).

¶3 · caveat · `semanticMap.plate.coverage.whole %@ %@` · `seriesMaps.graph.plate.covers %@ %@` · `seriesMaps.graph.plate.links`

> Documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by citation density, so that linked documents pull each other together. The colors come from similarity clusters measured by an AI model.

¶4 · caveat · `seriesMaps.graph.plate.position` · `semanticMap.lens.cluster.plateSentence`

> This figure only colors and labels the 304 documents dated from October 16 to 28, 1962. Text labels identify the 10 most cited of these documents. Their citations are counted from the whole series, not only from these documents.

¶5 · caveat · `seriesMaps.graph.plate.scope %@` · `seriesMaps.graph.plate.labels %@`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶6 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶7 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: The series’ cross-references
# Grouped by: Documents and the editorial cross-references between them
# Scope: October 16 to 28, 1962
# Counting: Links
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded. This table lists the most cited documents in the current scope. Their citations are counted from the whole series, not only from these documents. In scope: the 304 documents on the map dated from October 16 to 28, 1962, in 21 volumes. The 694 dated to spans that run past those days are left out.
# In scope: 100 links between its documents, 100 of them in footnotes. The dimmer lines are 32 links that leave the scope and 100 that enter it.
# These references reflect the editors’ annotations, which capture different kinds of relationships between the documents. See each footnote for the specific substantive, operational, or archival connection that was described.
# How to read position: documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by citation density, so that linked documents pull each other together. Each citation pulls two documents together like a spring, while every document pushes the others away. The largest group of documents joined by citations, the central web, fills the middle, turned so that its eras broadly follow the clock. The smaller groups sit around it, each at the place on the clock for its documents’ average date, the smallest nearest the rim; documents with no link stand on the rim at the place for their own date. The layout’s random seed is 18610810, so the same files always draw the same graph. A scope keeps the layout of the whole series and fades what it leaves out.
# Every line is a citation from one printed document to another: blue-gray in a footnote, amber in an editorial note or the text. A line that leaves or enters the scope is drawn dimmer than one inside it. A citation printed without a link in the published volume is not drawn.
# Color lens in effect when this export was taken: Regions, the semantic map’s. The lens changes only how the documents are colored.
# Files: made on December 19, 2026, from the FRUS volumes as published that day, with the documents in the semantic map’s order.
# FRUS Explorer read the text and editorial apparatus of the FRUS volumes. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer computed part of this, with an AI model or with rules of its own. Cite that part as FRUS Explorer’s output, not as the historical record.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `seriesMaps.graph.export.title` |
| 4 | `analytics.export.field.groupedBy` · `seriesMaps.graph.export.axis` |
| 5 | `analytics.export.field.scope` · `semanticMap.scope.range.name %@ %@` |
| 6 | `analytics.export.field.counting` · `seriesMaps.graph.export.unit` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 10 | `seriesMaps.export.corpus.counted %@ %@` · `seriesMaps.graph.export.scoped.table.described` · `semanticMap.scope.range.many %@ %@ %@` · `semanticMap.scope.range.leftOut.many` |
| 11 | `seriesMaps.graph.summary.scoped.many` · `seriesMaps.graph.summary.crossing %@ %@` |
| 12 | `seriesMaps.graph.export.footnotes.v2` |
| 13 | `seriesMaps.graph.export.layout.v2 %@` |
| 14 | `seriesMaps.graph.export.links` · `seriesMaps.graph.export.links.unlinked` |
| 15 | `seriesMaps.export.lens %@` |
| 16 | `seriesMaps.export.artifact.v2 %@` |
| 17 | `provenance.method.frusText.amongOthers` |
| 18 | `provenance.method.computed` |
| 20 | `analytics.export.attribution` |

#### Only in the figure's method

The metadata's method also holds these lines, which no table's does.

> Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded. In scope: the 304 documents on the map dated from October 16 to 28, 1962, in 21 volumes. The 694 dated to spans that run past those days are left out.

A line of the figure's method · `seriesMaps.export.corpus.counted %@ %@` · `semanticMap.scope.range.many %@ %@ %@` · `semanticMap.scope.range.leftOut.many`

> Frame: the figure shows the whole graph.

A line of the figure's method · `seriesMaps.graph.export.frame.whole`

> Labels name the 10 documents in the scope most cited from anywhere in the series, each by the name historians use or by its short form volume and id.

A line of the figure's method · `seriesMaps.graph.export.labels %@`

> A label sits above its document, or beside it if it would cover another label or document, joined to it by a line. Documents drawn on top of one another share a label, with their entries ordered by most cited.

A line of the figure's method · `seriesMaps.graph.export.labels.placed`

## 8. One kind of source

The map colored by Provenance, by the bundled source-provenance-index.json, with Presidential and Other Libraries chosen in the menu beside it, and no scope.

### The figure and the most-cited table

#### The figure's plate

> The series’ cross-references

¶1 · title · `seriesMaps.graph.export.title`

> Presidential and Other Libraries · Colored by archival category · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `semanticMap.lens.provenance.plate` · `analytics.export.credit %@`

> The figure covers all 314,616 documents FRUS Explorer counted in the series on October 15, 2026, and draws lines to show the cross-references between them that are established in editorial annotation. Blue-gray lines show footnote references, while amber show in-text references (for example, those in editorial notes).

¶3 · caveat · `semanticMap.plate.coverage.whole %@ %@` · `seriesMaps.graph.plate.covers %@ %@` · `seriesMaps.graph.plate.links`

> Documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by citation density, so that linked documents pull each other together. Each document takes the color of the archival category its volume’s source notes name most often.

¶4 · caveat · `seriesMaps.graph.plate.position` · `semanticMap.lens.provenance.plateSentence`

> This figure only colors and labels the 35,737 documents in volumes whose source notes name presidential and other libraries most often. Text labels identify the 10 most cited of these documents. Their citations are counted from the whole series, not only from these documents.

¶5 · caveat · `seriesMaps.graph.plate.scope %@` · `semanticMap.kind.source %@` · `seriesMaps.graph.plate.labels %@`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶6 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶7 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: The series’ cross-references
# Grouped by: Documents and the editorial cross-references between them
# Scope: Presidential and Other Libraries
# Counting: Links
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded. This table lists the most cited documents in the current scope. Their citations are counted from the whole series, not only from these documents. Shown alone: the 35,737 documents in volumes whose source notes name presidential and other libraries most often.
# In scope: 33,571 links between its documents, 31,988 of them in footnotes. The dimmer lines are 1,390 links that leave the scope and 1,103 that enter it.
# These references reflect the editors’ annotations, which capture different kinds of relationships between the documents. See each footnote for the specific substantive, operational, or archival connection that was described.
# How to read position: documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by citation density, so that linked documents pull each other together. Each citation pulls two documents together like a spring, while every document pushes the others away. The largest group of documents joined by citations, the central web, fills the middle, turned so that its eras broadly follow the clock. The smaller groups sit around it, each at the place on the clock for its documents’ average date, the smallest nearest the rim; documents with no link stand on the rim at the place for their own date. The layout’s random seed is 18610810, so the same files always draw the same graph. A scope keeps the layout of the whole series and fades what it leaves out.
# Every line is a citation from one printed document to another: blue-gray in a footnote, amber in an editorial note or the text. A line that leaves or enters the scope is drawn dimmer than one inside it. A citation printed without a link in the published volume is not drawn.
# Color lens in effect when this export was taken: Provenance, the semantic map’s. The lens changes only how the documents are colored.
# Files: made on December 19, 2026, from the FRUS volumes as published that day, with the documents in the semantic map’s order.
# FRUS Explorer read the text and editorial apparatus of the FRUS volumes. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer computed part of this, with an AI model or with rules of its own. Cite that part as FRUS Explorer’s output, not as the historical record.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `seriesMaps.graph.export.title` |
| 4 | `analytics.export.field.groupedBy` · `seriesMaps.graph.export.axis` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.counting` · `seriesMaps.graph.export.unit` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 10 | `seriesMaps.export.corpus.counted %@ %@` · `seriesMaps.graph.export.scoped.table.described` · `semanticMap.kind.alone %@ %@` · `semanticMap.kind.source %@` |
| 11 | `seriesMaps.graph.summary.scoped.many` · `seriesMaps.graph.summary.crossing %@ %@` |
| 12 | `seriesMaps.graph.export.footnotes.v2` |
| 13 | `seriesMaps.graph.export.layout.v2 %@` |
| 14 | `seriesMaps.graph.export.links` · `seriesMaps.graph.export.links.unlinked` |
| 15 | `seriesMaps.export.lens %@` |
| 16 | `seriesMaps.export.artifact.v2 %@` |
| 17 | `provenance.method.frusText.amongOthers` |
| 18 | `provenance.method.computed` |
| 20 | `analytics.export.attribution` |

#### Only in the figure's method

The metadata's method also holds these lines, which no table's does.

> Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded. Shown alone: the 35,737 documents in volumes whose source notes name presidential and other libraries most often.

A line of the figure's method · `seriesMaps.export.corpus.counted %@ %@` · `semanticMap.kind.alone %@ %@` · `semanticMap.kind.source %@`

> Frame: the figure shows the whole graph.

A line of the figure's method · `seriesMaps.graph.export.frame.whole`

> Labels name the 10 documents in the scope most cited from anywhere in the series, each by the name historians use or by its short form volume and id.

A line of the figure's method · `seriesMaps.graph.export.labels %@`

> A label sits above its document, or beside it if it would cover another label or document, joined to it by a line. Documents drawn on top of one another share a label, with their entries ordered by most cited.

A line of the figure's method · `seriesMaps.graph.export.labels.placed`
