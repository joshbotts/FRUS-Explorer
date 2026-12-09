# Proof: the series' cross-references

<!-- Written by ExportProofTests (FRUSExplorerTests/FRUSCoreKit/ExportProofTests.swift). Do not edit it by hand: change the app's text, then run `swift test --filter ExportProofTests`, which rewrites it. -->

What a reader gets from the cross-reference graph beside the semantic map: the figure and the table of the most-cited documents in scope, in the map's four situations, with the map colored by region.

Read from the bundled files: semantic-map-index.json (generated 2026-10-15), the series maps' index (generated 2026-12-01, corpus 216cdb76), the semantic vectors' index, and administration-profiles-index.json.

Taken as given: the ranks of the documents the figure names, which the app picks by measuring its labels' font. Here they are ranks 1 to 10, for the working corpus ranks 1, 2 and 5, to show the sentence a figure writes when it skips a rank, and for the collection ranks 1 to 3. The device has indexed the working corpus's three volumes.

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

> Documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by citation density, so that linked documents pull each other together. Text labels identify the 10 documents most cited across the series.

¶4 · caveat · `seriesMaps.graph.plate.position` · `seriesMaps.graph.plate.labels.whole %@`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶5 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶6 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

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
# Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded.
# 146,699 links between 122,545 documents; 139,285 of the links stand in footnotes.
# 139,285 of the 146,699 links stand in footnotes. These references reflect the editors’ annotations, which capture different kinds of relationships between the documents. See each footnote for the specific substantive, operational, or archival connection that was described.
# How to read position: the drawing reads like a clock of dates, running clockwise from 1860 just after twelve o’clock. Documents linked by citations tend to sit near one another, since each citation pulls two documents together like a spring while every document pushes the others away. The largest group of documents joined by citations, the central web, fills the middle, turned so that its eras broadly follow the clock. The smaller groups sit around it, each at the place on the clock for its documents’ average date, the smallest nearest the rim; documents with no link stand on the rim at the place for their own date. The layout’s random seed is 18610810, so the same files always draw the same graph. A scope keeps the layout of the whole series and fades what it leaves out.
# Every line is a citation from one printed document to another: blue-gray in a footnote, amber in an editorial note or the text. A line that leaves or enters the scope is drawn dimmer than one inside it.
# Color lens in effect when this export was taken: Regions, the semantic map’s. The lens changes only how the documents are colored.
# Files: generated 2026-12-01 from corpus 216cdb76, in the row order of the semantic map 89481b1869da1880c599a6923df9a90bef19fc402c3db5a370ead2809b7e6101:2026-10-15:314616.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer computed this rather than reading it from a source. An AI model or a scoring rule stands between the volumes and the result. Cite it as FRUS Explorer's output, not as the historical record.
#
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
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
| 11 | `seriesMaps.graph.summary.whole %@ %@ %@` |
| 12 | `seriesMaps.graph.export.footnotes %@ %@` |
| 13 | `seriesMaps.graph.export.layout.v2 %@` |
| 14 | `seriesMaps.graph.export.links` |
| 15 | `seriesMaps.export.lens %@` |
| 16 | `seriesMaps.export.artifact %@ %@ %@` |
| 17 | `provenance.method.frusText` |
| 18 | `provenance.method.computed` |
| 20 | `analytics.export.attribution` |

## 2. A working corpus of three volumes

The map scoped to a working corpus named “Berlin and the Soviet Union, 1961–1963”, which holds every document of frus1961-63v05, frus1961-63v14, frus1961-63v15. The device has indexed those three volumes.

### The figure and the most-cited table

#### The figure's plate

> The series’ cross-references

¶1 · title · `seriesMaps.graph.export.title`

> Berlin and the Soviet Union, 1961–1963 · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `semanticMap.lens.cluster.plate` · `analytics.export.credit %@`

> The figure covers all 314,616 documents FRUS Explorer counted in the series on October 15, 2026, and draws lines to show the cross-references between them that are established in editorial annotation. Blue-gray lines show footnote references, while amber show in-text references (for example, those in editorial notes).

¶3 · caveat · `semanticMap.plate.coverage.whole %@ %@` · `seriesMaps.graph.plate.covers %@ %@` · `seriesMaps.graph.plate.links`

> Documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by citation density, so that linked documents pull each other together.

¶4 · caveat · `seriesMaps.graph.plate.position`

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
# Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded. Every count in this export is taken inside the current scope. In scope: the working corpus’s 963 documents on the map, in 3 volumes.
# In scope: 569 links between its documents, 508 in footnotes. 157 links leave the scope and 131 enter it, drawn dimmer.
# 139,285 of the 146,699 links stand in footnotes. These references reflect the editors’ annotations, which capture different kinds of relationships between the documents. See each footnote for the specific substantive, operational, or archival connection that was described.
# How to read position: the drawing reads like a clock of dates, running clockwise from 1860 just after twelve o’clock. Documents linked by citations tend to sit near one another, since each citation pulls two documents together like a spring while every document pushes the others away. The largest group of documents joined by citations, the central web, fills the middle, turned so that its eras broadly follow the clock. The smaller groups sit around it, each at the place on the clock for its documents’ average date, the smallest nearest the rim; documents with no link stand on the rim at the place for their own date. The layout’s random seed is 18610810, so the same files always draw the same graph. A scope keeps the layout of the whole series and fades what it leaves out.
# Every line is a citation from one printed document to another: blue-gray in a footnote, amber in an editorial note or the text. A line that leaves or enters the scope is drawn dimmer than one inside it.
# Color lens in effect when this export was taken: Regions, the semantic map’s. The lens changes only how the documents are colored.
# Files: generated 2026-12-01 from corpus 216cdb76, in the row order of the semantic map 89481b1869da1880c599a6923df9a90bef19fc402c3db5a370ead2809b7e6101:2026-10-15:314616.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer computed this rather than reading it from a source. An AI model or a scoring rule stands between the volumes and the result. Cite it as FRUS Explorer's output, not as the historical record.
#
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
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
| 10 | `seriesMaps.export.corpus.counted %@ %@` · `semanticMap.export.caveat.scoped.described` · `semanticMap.scope.set.workingCorpus %@ %@` |
| 11 | `seriesMaps.graph.summary.scoped %@ %@` · `seriesMaps.graph.summary.crossing %@ %@` |
| 12 | `seriesMaps.graph.export.footnotes %@ %@` |
| 13 | `seriesMaps.graph.export.layout.v2 %@` |
| 14 | `seriesMaps.graph.export.links` |
| 15 | `seriesMaps.export.lens %@` |
| 16 | `seriesMaps.export.artifact %@ %@ %@` |
| 17 | `provenance.method.frusText` |
| 18 | `provenance.method.computed` |
| 20 | `analytics.export.attribution` |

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

> Documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by citation density, so that linked documents pull each other together.

¶4 · caveat · `seriesMaps.graph.plate.position`

> This figure only colors and labels the 10,374 documents dated in the Kennedy administration, from January 20, 1961, to November 21, 1963, the day before Johnson took office. Text labels identify the 10 most cited of these documents. Their citations are counted from the whole series, not only from these documents.

¶5 · caveat · `seriesMaps.graph.plate.scope %@` · `semanticMap.plate.scope.term %@ %@ %@ %@` · `semanticMap.plate.scope.term.days %@ %@ %@` · `semanticMap.plate.scope.term.sitting %@ %@` · `seriesMaps.graph.plate.labels %@`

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
# Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded. Every count in this export is taken inside the current scope. In scope: the 10,374 documents on the map dated in the term, January 20, 1961 to November 21, 1963, in 31 volumes. 946 of them are dated to a span rather than a day, and are in scope because the span meets the term.
# In scope: 6,046 links between its documents, 5,610 in footnotes. 177 links leave the scope and 404 enter it, drawn dimmer.
# 139,285 of the 146,699 links stand in footnotes. These references reflect the editors’ annotations, which capture different kinds of relationships between the documents. See each footnote for the specific substantive, operational, or archival connection that was described.
# How to read position: the drawing reads like a clock of dates, running clockwise from 1860 just after twelve o’clock. Documents linked by citations tend to sit near one another, since each citation pulls two documents together like a spring while every document pushes the others away. The largest group of documents joined by citations, the central web, fills the middle, turned so that its eras broadly follow the clock. The smaller groups sit around it, each at the place on the clock for its documents’ average date, the smallest nearest the rim; documents with no link stand on the rim at the place for their own date. The layout’s random seed is 18610810, so the same files always draw the same graph. A scope keeps the layout of the whole series and fades what it leaves out.
# Every line is a citation from one printed document to another: blue-gray in a footnote, amber in an editorial note or the text. A line that leaves or enters the scope is drawn dimmer than one inside it.
# Color lens in effect when this export was taken: Regions, the semantic map’s. The lens changes only how the documents are colored.
# Files: generated 2026-12-01 from corpus 216cdb76, in the row order of the semantic map 89481b1869da1880c599a6923df9a90bef19fc402c3db5a370ead2809b7e6101:2026-10-15:314616.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer computed this rather than reading it from a source. An AI model or a scoring rule stands between the volumes and the result. Cite it as FRUS Explorer's output, not as the historical record.
#
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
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
| 10 | `seriesMaps.export.corpus.counted %@ %@` · `semanticMap.scope.term.spans.many %@` · `semanticMap.export.caveat.scoped.described` · `semanticMap.scope.term %@ %@ %@ %@` |
| 11 | `seriesMaps.graph.summary.scoped %@ %@` · `seriesMaps.graph.summary.crossing %@ %@` |
| 12 | `seriesMaps.graph.export.footnotes %@ %@` |
| 13 | `seriesMaps.graph.export.layout.v2 %@` |
| 14 | `seriesMaps.graph.export.links` |
| 15 | `seriesMaps.export.lens %@` |
| 16 | `seriesMaps.export.artifact %@ %@ %@` |
| 17 | `provenance.method.frusText` |
| 18 | `provenance.method.computed` |
| 20 | `analytics.export.attribution` |

## 4. A small collection

The map scoped to a collection named “Reading list”, which holds the first 24 documents of frus1961-63v05: few enough to be drawn as markers.

### The figure and the most-cited table

#### The figure's plate

> The series’ cross-references

¶1 · title · `seriesMaps.graph.export.title`

> Reading list · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `semanticMap.lens.cluster.plate` · `analytics.export.credit %@`

> The figure covers all 314,616 documents FRUS Explorer counted in the series on October 15, 2026, and draws lines to show the cross-references between them that are established in editorial annotation. Blue-gray lines show footnote references, while amber show in-text references (for example, those in editorial notes).

¶3 · caveat · `semanticMap.plate.coverage.whole %@ %@` · `seriesMaps.graph.plate.covers %@ %@` · `seriesMaps.graph.plate.links`

> Documents are drawn by date, running clockwise from 1860 just after twelve o’clock, and by citation density, so that linked documents pull each other together.

¶4 · caveat · `seriesMaps.graph.plate.position`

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
# Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded. Every count in this export is taken inside the current scope. In scope: the collection’s 24 documents on the map, in 1 volume.
# In scope: 8 links between its documents, 8 in footnotes. 7 links leave the scope and 4 enter it, drawn dimmer.
# 139,285 of the 146,699 links stand in footnotes. These references reflect the editors’ annotations, which capture different kinds of relationships between the documents. See each footnote for the specific substantive, operational, or archival connection that was described.
# How to read position: the drawing reads like a clock of dates, running clockwise from 1860 just after twelve o’clock. Documents linked by citations tend to sit near one another, since each citation pulls two documents together like a spring while every document pushes the others away. The largest group of documents joined by citations, the central web, fills the middle, turned so that its eras broadly follow the clock. The smaller groups sit around it, each at the place on the clock for its documents’ average date, the smallest nearest the rim; documents with no link stand on the rim at the place for their own date. The layout’s random seed is 18610810, so the same files always draw the same graph. A scope keeps the layout of the whole series and fades what it leaves out.
# Every line is a citation from one printed document to another: blue-gray in a footnote, amber in an editorial note or the text. A line that leaves or enters the scope is drawn dimmer than one inside it.
# Color lens in effect when this export was taken: Regions, the semantic map’s. The lens changes only how the documents are colored.
# Files: generated 2026-12-01 from corpus 216cdb76, in the row order of the semantic map 89481b1869da1880c599a6923df9a90bef19fc402c3db5a370ead2809b7e6101:2026-10-15:314616.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer computed this rather than reading it from a source. An AI model or a scoring rule stands between the volumes and the result. Cite it as FRUS Explorer's output, not as the historical record.
#
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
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
| 10 | `seriesMaps.export.corpus.counted %@ %@` · `semanticMap.export.caveat.scoped.described` · `semanticMap.scope.set.collection %@ %@` |
| 11 | `seriesMaps.graph.summary.scoped %@ %@` · `seriesMaps.graph.summary.crossing %@ %@` |
| 12 | `seriesMaps.graph.export.footnotes %@ %@` |
| 13 | `seriesMaps.graph.export.layout.v2 %@` |
| 14 | `seriesMaps.graph.export.links` |
| 15 | `seriesMaps.export.lens %@` |
| 16 | `seriesMaps.export.artifact %@ %@ %@` |
| 17 | `provenance.method.frusText` |
| 18 | `provenance.method.computed` |
| 20 | `analytics.export.attribution` |
