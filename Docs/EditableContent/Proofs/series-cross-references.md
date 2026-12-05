# Proof: the series' cross-references

<!-- Written by ExportProofTests (FRUSExplorerTests/FRUSCoreKit/ExportProofTests.swift). Do not edit it by hand: change the app's text, then run `swift test --filter ExportProofTests`, which rewrites it. -->

What a reader gets from the cross-reference graph beside the semantic map: the figure and the table of the most-cited documents in scope, in the map's three situations, with the map colored by region.

Read from the bundled files: semantic-map-index.json (generated 2026-10-15), the series maps' index (generated 2026-12-01, corpus 216cdb76), the semantic vectors' index, and administration-profiles-index.json.

Taken as given: the ranks of the documents the figure names, which the app picks by measuring its labels' font. Here they are ranks 1 to 10, and for the working corpus ranks 1, 2 and 5, to show the sentence a figure writes when it skips a rank. The device has indexed the working corpus's three volumes.

Every export here was taken under one fixed host: FRUS Explorer 1.1, in English (United States), on 5 December 2026 at 12:00 UTC. A date's no-break spaces are written as spaces. Under each paragraph are its number (¶), what it is on the plate, and the keys of the strings it was built from, in order; a string of one short word, such as a count's noun, is named only where it stands alone.

## 1. The whole series

No scope: the map as it opens, colored by region.

### The figure and the most-cited table

#### The figure's plate

> The series’ cross-references

¶1 · title · `seriesMaps.graph.export.title`

> Whole corpus · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.scope.wholeCorpus` · `analytics.export.credit %@`

> Corpus: the series maps are bundled files covering the 314,616 documents of the published series that the semantic map draws, and are drawn whether or not a volume has been downloaded.

¶3 · caveat · `seriesMaps.export.corpus %@`

> 146,699 links between 122,545 documents; 139,285 of the links stand in footnotes.

¶4 · caveat · `seriesMaps.graph.summary.whole %@ %@ %@`

> 139,285 of the 146,699 links stand in footnotes. These references reflect the editors’ annotations, which capture different kinds of relationships between the documents. See each footnote for the specific substantive, operational, or archival connection that was described.

¶5 · caveat · `seriesMaps.graph.export.footnotes %@ %@`

> How to read position: the drawing reads like a clock of dates, running clockwise from 1860 just after twelve o’clock. Documents linked by citations tend to sit near one another, since each citation pulls two documents together like a spring while every document pushes the others away. The largest group of documents joined by citations, the central web, fills the middle, turned so that its eras broadly follow the clock. The smaller groups sit around it, each at the place on the clock for its documents’ average date, the smallest nearest the rim; documents with no link stand on the rim at the place for their own date. The layout’s random seed is 18610810, so the same files always draw the same graph. A scope keeps the layout of the whole series and fades what it leaves out.

¶6 · caveat · `seriesMaps.graph.export.layout.v2 %@`

> Every line is a citation from one printed document to another: blue-grey in a footnote, amber in an editorial note or the text. A line that leaves or enters the scope is drawn dimmer than one inside it.

¶7 · caveat · `seriesMaps.graph.export.links`

> Color lens in effect when this export was taken: Regions, the semantic map’s. The lens changes only how the documents are colored.

¶8 · caveat · `seriesMaps.export.lens %@`

> Files: generated 2026-12-01 from corpus 216cdb76, in the row order of the semantic map 89481b1869da1880c599a6923df9a90bef19fc402c3db5a370ead2809b7e6101:2026-10-15:314616.

¶9 · caveat · `seriesMaps.export.artifact %@ %@ %@`

> Labels name the 10 documents in the scope most cited from anywhere in the series using their short form volume and id.

¶10 · caveat · `seriesMaps.graph.export.labels %@`

> A label sits above its document, or beside it if it would cover another label or document, joined to it by a line. Documents drawn on top of one another share a label, with their entries ordered by most cited.

¶11 · caveat · `seriesMaps.graph.export.labels.placed`

> Read from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value was parsed out of printed prose, this app did the reading.

¶12 · caveat · `provenance.method.frusText`

> Computed by this app rather than read from a source — a model or a scoring rule stands between the volumes and this figure. Cite it as the app's output, not the record's.

¶13 · caveat · `provenance.method.computed`

> Foreign Relations of the United States, published by the Office of the Historian, U.S. Department of State. Public domain.

¶14 · credit · `analytics.export.plateAttribution`

> The underlying numbers are available as a CSV export from FRUS Explorer, with the full method statement.

¶15 · data pointer · `analytics.export.figure.seeData`

#### The CSV's preamble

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
# [the figure's ¶3–¶9 and ¶12–¶13, word for word]
#
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
```

Not in the CSV: the figure's ¶10–¶11.

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `seriesMaps.graph.export.title` |
| 4 | `analytics.export.field.groupedBy` · `seriesMaps.graph.export.axis` |
| 5 | `analytics.export.field.scope` · `analytics.export.scope.wholeCorpus` |
| 6 | `analytics.export.field.counting` · `seriesMaps.graph.export.unit` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 12 | `analytics.export.attribution` |

## 2. A working corpus of three volumes

The map scoped to a working corpus named “Berlin and the Soviet Union, 1961–1963”, which holds every document of frus1961-63v05, frus1961-63v14, frus1961-63v15. The device has indexed those three volumes.

### The figure and the most-cited table

#### The figure's plate

> The series’ cross-references

¶1 · title · `seriesMaps.graph.export.title`

> Berlin and the Soviet Union, 1961–1963 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.credit %@`

> Corpus: the series maps are bundled files covering the 314,616 documents of the published series that the semantic map draws, and are drawn whether or not a volume has been downloaded. The current scope covers 963 of them; every count in this export is taken inside that scope. In scope: the working corpus’s 963 documents on the map, in 3 volumes.

¶3 · caveat · `seriesMaps.export.corpus %@` · `seriesMaps.export.scoped %@` · `semanticMap.scope.set.workingCorpus %@ %@`

> In scope: 569 links between its documents, 508 in footnotes. 157 links leave the scope and 131 enter it, drawn dimmer.

¶4 · caveat · `seriesMaps.graph.summary.crossing %@ %@` · `seriesMaps.graph.summary.scoped %@ %@`

> 139,285 of the 146,699 links stand in footnotes. These references reflect the editors’ annotations, which capture different kinds of relationships between the documents. See each footnote for the specific substantive, operational, or archival connection that was described.

¶5 · caveat · `seriesMaps.graph.export.footnotes %@ %@`

> How to read position: the drawing reads like a clock of dates, running clockwise from 1860 just after twelve o’clock. Documents linked by citations tend to sit near one another, since each citation pulls two documents together like a spring while every document pushes the others away. The largest group of documents joined by citations, the central web, fills the middle, turned so that its eras broadly follow the clock. The smaller groups sit around it, each at the place on the clock for its documents’ average date, the smallest nearest the rim; documents with no link stand on the rim at the place for their own date. The layout’s random seed is 18610810, so the same files always draw the same graph. A scope keeps the layout of the whole series and fades what it leaves out.

¶6 · caveat · `seriesMaps.graph.export.layout.v2 %@`

> Every line is a citation from one printed document to another: blue-grey in a footnote, amber in an editorial note or the text. A line that leaves or enters the scope is drawn dimmer than one inside it.

¶7 · caveat · `seriesMaps.graph.export.links`

> Color lens in effect when this export was taken: Regions, the semantic map’s. The lens changes only how the documents are colored.

¶8 · caveat · `seriesMaps.export.lens %@`

> Files: generated 2026-12-01 from corpus 216cdb76, in the row order of the semantic map 89481b1869da1880c599a6923df9a90bef19fc402c3db5a370ead2809b7e6101:2026-10-15:314616.

¶9 · caveat · `seriesMaps.export.artifact %@ %@ %@`

> Labels name 3 of the documents most cited in the scope, those ranked 1, 2, and 5 from anywhere in the series; the others are left out where a label would cover another or a document lies outside the frame. They name each document using their short form volume and id.

¶10 · caveat · `seriesMaps.graph.export.labels.ranks %@ %@`

> A label sits above its document, or beside it if it would cover another label or document, joined to it by a line. Documents drawn on top of one another share a label, with their entries ordered by most cited.

¶11 · caveat · `seriesMaps.graph.export.labels.placed`

> Read from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value was parsed out of printed prose, this app did the reading.

¶12 · caveat · `provenance.method.frusText`

> Computed by this app rather than read from a source — a model or a scoring rule stands between the volumes and this figure. Cite it as the app's output, not the record's.

¶13 · caveat · `provenance.method.computed`

> Foreign Relations of the United States, published by the Office of the Historian, U.S. Department of State. Public domain.

¶14 · credit · `analytics.export.plateAttribution`

> The underlying numbers are available as a CSV export from FRUS Explorer, with the full method statement.

¶15 · data pointer · `analytics.export.figure.seeData`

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
# [the figure's ¶3–¶9 and ¶12–¶13, word for word]
#
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
```

Not in the CSV: the figure's ¶10–¶11.

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `seriesMaps.graph.export.title` |
| 4 | `analytics.export.field.groupedBy` · `seriesMaps.graph.export.axis` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.counting` · `seriesMaps.graph.export.unit` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 12 | `analytics.export.attribution` |

## 3. A president's term

The map scoped to John F. Kennedy's term, from the bundled administration profiles.

### The figure and the most-cited table

#### The figure's plate

> The series’ cross-references

¶1 · title · `seriesMaps.graph.export.title`

> John F. Kennedy · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.credit %@`

> Corpus: the series maps are bundled files covering the 314,616 documents of the published series that the semantic map draws, and are drawn whether or not a volume has been downloaded. The current scope covers 10,374 of them; every count in this export is taken inside that scope. In scope: the 10,374 documents on the map dated in the term, January 20, 1961 to November 21, 1963, in 31 volumes. 946 of them are dated to a span rather than a day, and are in scope because the span meets the term.

¶3 · caveat · `semanticMap.scope.term.spans.many %@` · `seriesMaps.export.corpus %@` · `seriesMaps.export.scoped %@` · `semanticMap.scope.term %@ %@ %@ %@`

> In scope: 6,046 links between its documents, 5,610 in footnotes. 177 links leave the scope and 404 enter it, drawn dimmer.

¶4 · caveat · `seriesMaps.graph.summary.crossing %@ %@` · `seriesMaps.graph.summary.scoped %@ %@`

> 139,285 of the 146,699 links stand in footnotes. These references reflect the editors’ annotations, which capture different kinds of relationships between the documents. See each footnote for the specific substantive, operational, or archival connection that was described.

¶5 · caveat · `seriesMaps.graph.export.footnotes %@ %@`

> How to read position: the drawing reads like a clock of dates, running clockwise from 1860 just after twelve o’clock. Documents linked by citations tend to sit near one another, since each citation pulls two documents together like a spring while every document pushes the others away. The largest group of documents joined by citations, the central web, fills the middle, turned so that its eras broadly follow the clock. The smaller groups sit around it, each at the place on the clock for its documents’ average date, the smallest nearest the rim; documents with no link stand on the rim at the place for their own date. The layout’s random seed is 18610810, so the same files always draw the same graph. A scope keeps the layout of the whole series and fades what it leaves out.

¶6 · caveat · `seriesMaps.graph.export.layout.v2 %@`

> Every line is a citation from one printed document to another: blue-grey in a footnote, amber in an editorial note or the text. A line that leaves or enters the scope is drawn dimmer than one inside it.

¶7 · caveat · `seriesMaps.graph.export.links`

> Color lens in effect when this export was taken: Regions, the semantic map’s. The lens changes only how the documents are colored.

¶8 · caveat · `seriesMaps.export.lens %@`

> Files: generated 2026-12-01 from corpus 216cdb76, in the row order of the semantic map 89481b1869da1880c599a6923df9a90bef19fc402c3db5a370ead2809b7e6101:2026-10-15:314616.

¶9 · caveat · `seriesMaps.export.artifact %@ %@ %@`

> Labels name the 10 documents in the scope most cited from anywhere in the series using their short form volume and id.

¶10 · caveat · `seriesMaps.graph.export.labels %@`

> A label sits above its document, or beside it if it would cover another label or document, joined to it by a line. Documents drawn on top of one another share a label, with their entries ordered by most cited.

¶11 · caveat · `seriesMaps.graph.export.labels.placed`

> Read from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value was parsed out of printed prose, this app did the reading.

¶12 · caveat · `provenance.method.frusText`

> Computed by this app rather than read from a source — a model or a scoring rule stands between the volumes and this figure. Cite it as the app's output, not the record's.

¶13 · caveat · `provenance.method.computed`

> Foreign Relations of the United States, published by the Office of the Historian, U.S. Department of State. Public domain.

¶14 · credit · `analytics.export.plateAttribution`

> The underlying numbers are available as a CSV export from FRUS Explorer, with the full method statement.

¶15 · data pointer · `analytics.export.figure.seeData`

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
# [the figure's ¶3–¶9 and ¶12–¶13, word for word]
#
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
```

Not in the CSV: the figure's ¶10–¶11.

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `seriesMaps.graph.export.title` |
| 4 | `analytics.export.field.groupedBy` · `seriesMaps.graph.export.axis` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.counting` · `seriesMaps.graph.export.unit` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 12 | `analytics.export.attribution` |
