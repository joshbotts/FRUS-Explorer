# Proof: the series' chronology

<!-- Written by ExportProofTests (FRUSExplorerTests/FRUSCoreKit/ExportProofTests.swift). Do not edit it by hand: change the app's text, then run `swift test --filter ExportProofTests`, which rewrites it. -->

What a reader gets from the chronology beside the semantic map: the figure and its table, a row a decade, in the map's four situations, with the map colored by region, and by era over the collection, so that a lens other than the regions' is read in place, and over a range of dates in a fifth.

Read from the bundled files: semantic-map-index.json (generated 2026-10-15), the series maps' index (generated 2026-12-19, corpus e971439b), the semantic vectors' index, administration-profiles-index.json and presidential-handovers.json.

Taken as given: the device has indexed the working corpus's three volumes. The chronology's counts read no color, so none is passed.

Every export here was taken under one fixed host: FRUS Explorer 1.1, in English (United States), on 5 December 2026 at 12:00 UTC. A date's no-break spaces are written as spaces. Under each paragraph are its number (¶), what it is on the plate, and the keys of the strings it was built from, in order; a string of one short word, such as a count's noun, is named only where it stands alone.

## 1. The whole series

No scope: the map as it opens, colored by region.

### The figure and the table

#### The figure's plate

> The series’ chronology

¶1 · title · `seriesMaps.chronology.export.title`

> Whole corpus · 1860–1991 · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.scope.wholeCorpus` · `analytics.export.range %lld %lld` · `semanticMap.lens.cluster.plate` · `analytics.export.credit %@`

> Of the 314,616 documents FRUS Explorer counted in the series on October 15, 2026, the figure draws the 303,056 dated to a single day from 1860 on. Each decade has its own row, with columns for every day. Those columns show a scaled count of the documents that were dated to that day. The colors come from similarity clusters measured by an AI model. Each row marks its densest month and busiest day.

¶3 · caveat · `seriesMaps.chronology.plate.coverage %@ %@ %@ %@` · `seriesMaps.chronology.plate.rows` · `seriesMaps.chronology.plate.columns` · `semanticMap.lens.cluster.plateSentence` · `seriesMaps.chronology.plate.marks`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶4 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶5 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### The CSV's preamble

In a CSV's file, each line that begins with # is the #, then the line's text in a cell of its own, in quotation marks. The text alone is written here, after its #.

```text
# FRUS Explorer — analytics export
#
# Figure: The series’ chronology
# Grouped by: Decade
# Scope: Whole corpus
# Year range: 1860–1991
# Counting: Documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Dating: each document is drawn on the day its editors dated it, and only when that date is a single day on or after January 1, 1860. A document dated earlier, or to a span of days, months, or years, is counted but not drawn.
# Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded.
# The timeline draws 303,056 documents, each on the day it is dated. It leaves out 420 dated before 1860 and 11,140 dated to a span of days, months, or years.
# How to read it: each decade has its own row, with a column for every day. A column’s height counts the documents dated to that day, on a square-root scale against the busiest day in the series, so that a quiet decade still shows. A column’s colors stack its documents by the color lens. Each row shades its densest month and marks its busiest day.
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
| 3 | `analytics.export.field.figure` · `seriesMaps.chronology.export.title` |
| 4 | `analytics.export.field.groupedBy` · `seriesMaps.chronology.column.decade = seriesMaps.chronology.export.axis` |
| 5 | `analytics.export.field.scope` · `analytics.export.scope.wholeCorpus` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit = seriesMaps.chronology.column.documents = seriesMaps.export.unit` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 11 | `seriesMaps.chronology.export.dating %@` |
| 12 | `seriesMaps.export.corpus.counted %@ %@` |
| 13 | `seriesMaps.chronology.summary.whole.many` · `seriesMaps.chronology.unplaced.early %@ %@` · `seriesMaps.chronology.unplaced %@` · `seriesMaps.chronology.unplaced.span %@` |
| 14 | `seriesMaps.chronology.export.reading` |
| 15 | `seriesMaps.export.lens %@` |
| 16 | `seriesMaps.export.artifact.v2 %@` |
| 17 | `provenance.method.frusText.amongOthers` |
| 18 | `provenance.method.computed` |
| 20 | `analytics.export.attribution` |

## 2. A working corpus of three volumes

The map scoped to a working corpus named “Berlin and the Soviet Union, 1961–1963”, which holds every document of frus1961-63v05, frus1961-63v14, frus1961-63v15. The device has indexed those three volumes.

### The figure and the table

#### The figure's plate

> The series’ chronology

¶1 · title · `seriesMaps.chronology.export.title`

> Berlin and the Soviet Union, 1961–1963 · 1860–1991 · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `semanticMap.lens.cluster.plate` · `analytics.export.credit %@`

> Of the 963 documents in the working corpus “Berlin and the Soviet Union, 1961–1963,” the figure draws the 784 dated to a single day from 1860 on. Each decade has its own row, with columns for every day. Those columns show a scaled count of the documents that were dated to that day. The colors come from similarity clusters measured by an AI model. Each row marks its densest month and busiest day.

¶3 · caveat · `seriesMaps.chronology.plate.scope %@ %@ %@` · `semanticMap.plate.scope.workingCorpus %@` · `seriesMaps.chronology.plate.rows` · `seriesMaps.chronology.plate.columns` · `semanticMap.lens.cluster.plateSentence` · `seriesMaps.chronology.plate.marks`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶4 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶5 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: The series’ chronology
# Grouped by: Decade
# Scope: Berlin and the Soviet Union, 1961–1963
# Year range: 1860–1991
# Counting: Documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Dating: each document is drawn on the day its editors dated it, and only when that date is a single day on or after January 1, 1860. A document dated earlier, or to a span of days, months, or years, is counted but not drawn.
# Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded. Every count in this export is taken inside the current scope. In scope: the working corpus’s 963 documents on the map, in 3 volumes.
# In scope: the timeline draws 784 documents, each on the day it is dated. It leaves out 179 dated to a span of days, months, or years.
# How to read it: each decade has its own row, with a column for every day. A column’s height counts the documents dated to that day, on a square-root scale against the busiest day in the series, so that a quiet decade still shows. A column’s colors stack its documents by the color lens. Each row shades its densest month and marks its busiest day.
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
| 3 | `analytics.export.field.figure` · `seriesMaps.chronology.export.title` |
| 4 | `analytics.export.field.groupedBy` · `seriesMaps.chronology.column.decade = seriesMaps.chronology.export.axis` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit = seriesMaps.chronology.column.documents = seriesMaps.export.unit` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 11 | `seriesMaps.chronology.export.dating %@` |
| 12 | `seriesMaps.export.corpus.counted %@ %@` · `semanticMap.export.caveat.scoped.described` · `semanticMap.scope.set.workingCorpus %@ %@` |
| 13 | `seriesMaps.chronology.summary.scoped.many` · `seriesMaps.chronology.unplaced %@` · `seriesMaps.chronology.unplaced.span %@` |
| 14 | `seriesMaps.chronology.export.reading` |
| 15 | `seriesMaps.export.lens %@` |
| 16 | `seriesMaps.export.artifact.v2 %@` |
| 17 | `provenance.method.frusText.amongOthers` |
| 18 | `provenance.method.computed` |
| 20 | `analytics.export.attribution` |

## 3. A president's term

The map scoped to John F. Kennedy's term, from the bundled administration profiles.

### The figure and the table

#### The figure's plate

> The series’ chronology

¶1 · title · `seriesMaps.chronology.export.title`

> John F. Kennedy · 1860–1991 · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `semanticMap.lens.cluster.plate` · `analytics.export.credit %@`

> Of the 10,376 documents dated in the Kennedy administration, from January 20, 1961, to November 22, 1963, the day Johnson took office, the figure draws the 9,431 dated to a single day. Each decade has its own row, with columns for every day. Those columns show a scaled count of the documents that were dated to that day. The colors come from similarity clusters measured by an AI model. Each row marks its densest month and busiest day.

¶3 · caveat · `seriesMaps.chronology.plate.scope.term %@ %@` · `semanticMap.plate.scope.term %@ %@ %@ %@` · `seriesMaps.chronology.plate.rows` · `seriesMaps.chronology.plate.columns` · `semanticMap.lens.cluster.plateSentence` · `seriesMaps.chronology.plate.marks`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶4 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶5 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: The series’ chronology
# Grouped by: Decade
# Scope: John F. Kennedy
# Year range: 1860–1991
# Counting: Documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Dating: each document is drawn on the day its editors dated it, and only when that date is a single day on or after January 1, 1860. A document dated earlier, or to a span of days, months, or years, is counted but not drawn.
# Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded. Every count in this export is taken inside the current scope. In scope: the 10,376 documents on the map dated in the term, January 20, 1961, to November 22, 1963, in 31 volumes. Of them, 945 are dated to a span rather than a day, and are in scope because the span overlaps the term.
# In scope: the timeline draws 9,431 documents, each on the day it is dated. It leaves out 945 dated to a span of days, months, or years.
# How to read it: each decade has its own row, with a column for every day. A column’s height counts the documents dated to that day, on a square-root scale against the busiest day in the series, so that a quiet decade still shows. A column’s colors stack its documents by the color lens. Each row shades its densest month and marks its busiest day.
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
| 3 | `analytics.export.field.figure` · `seriesMaps.chronology.export.title` |
| 4 | `analytics.export.field.groupedBy` · `seriesMaps.chronology.column.decade = seriesMaps.chronology.export.axis` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit = seriesMaps.chronology.column.documents = seriesMaps.export.unit` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 11 | `seriesMaps.chronology.export.dating %@` |
| 12 | `seriesMaps.export.corpus.counted %@ %@` · `semanticMap.export.caveat.scoped.described` · `semanticMap.scope.term %@ %@ %@ %@` · `semanticMap.scope.term.spans.many %@` |
| 13 | `seriesMaps.chronology.summary.scoped.many` · `seriesMaps.chronology.unplaced %@` · `seriesMaps.chronology.unplaced.span %@` |
| 14 | `seriesMaps.chronology.export.reading` |
| 15 | `seriesMaps.export.lens %@` |
| 16 | `seriesMaps.export.artifact.v2 %@` |
| 17 | `provenance.method.frusText.amongOthers` |
| 18 | `provenance.method.computed` |
| 20 | `analytics.export.attribution` |

## 4. A small collection

The map scoped to a collection named “Reading list”, which holds the first 24 documents of frus1961-63v05: few enough to be drawn as markers.

### The figure and the table

#### The figure's plate

> The series’ chronology

¶1 · title · `seriesMaps.chronology.export.title`

> Reading list · 1860–1991 · Colored by era · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `semanticMap.lens.era.plate` · `analytics.export.credit %@`

> Of the 24 documents in the collection “Reading list,” the figure draws the 20 dated to a single day from 1860 on. Each decade has its own row, with columns for every day. Those columns show a scaled count of the documents that were dated to that day. Each document takes the color of the era its volume covers: before 1900, 1900 to 1944, 1945 to 1990, or from 1991. Each row marks its densest month and busiest day.

¶3 · caveat · `seriesMaps.chronology.plate.scope %@ %@ %@` · `semanticMap.plate.scope.collection %@` · `seriesMaps.chronology.plate.rows` · `seriesMaps.chronology.plate.columns` · `semanticMap.lens.era.plateSentence` · `seriesMaps.chronology.plate.marks`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶4 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶5 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: The series’ chronology
# Grouped by: Decade
# Scope: Reading list
# Year range: 1860–1991
# Counting: Documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Dating: each document is drawn on the day its editors dated it, and only when that date is a single day on or after January 1, 1860. A document dated earlier, or to a span of days, months, or years, is counted but not drawn.
# Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded. Every count in this export is taken inside the current scope. In scope: the collection’s 24 documents on the map, in 1 volume.
# In scope: the timeline draws 20 documents, each on the day it is dated. It leaves out 4 dated to a span of days, months, or years.
# How to read it: each decade has its own row, with a column for every day. A column’s height counts the documents dated to that day, on a square-root scale against the busiest day in the series, so that a quiet decade still shows. A column’s colors stack its documents by the color lens. Each row shades its densest month and marks its busiest day.
# Color lens in effect when this export was taken: Era, the semantic map’s. The lens changes only how the documents are colored.
# Files: made on December 19, 2026, from the FRUS volumes as published that day, with the documents in the semantic map’s order.
# FRUS Explorer read the text and editorial apparatus of the FRUS volumes. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer computed part of this, with an AI model or with rules of its own. Cite that part as FRUS Explorer’s output, not as the historical record.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `seriesMaps.chronology.export.title` |
| 4 | `analytics.export.field.groupedBy` · `seriesMaps.chronology.column.decade = seriesMaps.chronology.export.axis` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit = seriesMaps.chronology.column.documents = seriesMaps.export.unit` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 11 | `seriesMaps.chronology.export.dating %@` |
| 12 | `seriesMaps.export.corpus.counted %@ %@` · `semanticMap.export.caveat.scoped.described` · `semanticMap.scope.set.collection %@ %@` |
| 13 | `seriesMaps.chronology.summary.scoped.many` · `seriesMaps.chronology.unplaced %@` · `seriesMaps.chronology.unplaced.span %@` |
| 14 | `seriesMaps.chronology.export.reading` |
| 15 | `seriesMaps.export.lens %@` |
| 16 | `seriesMaps.export.artifact.v2 %@` |
| 17 | `provenance.method.frusText.amongOthers` |
| 18 | `provenance.method.computed` |
| 20 | `analytics.export.attribution` |

## 5. A range of dates

The map scoped by Dates to the thirteen days of the Cuban missile crisis, October 16 to 28, 1962.

### The figure and the table

#### The figure's plate

> The series’ chronology

¶1 · title · `seriesMaps.chronology.export.title`

> October 16 to 28, 1962 · 1860–1991 · Colored by semantic-map region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `semanticMap.scope.range.name %@ %@` · `analytics.export.range %lld %lld` · `semanticMap.lens.cluster.plate` · `analytics.export.credit %@`

> Of the 304 documents dated from October 16 to 28, 1962, the figure draws the 302 dated to a single day. Each decade has its own row, with columns for every day. Those columns show a scaled count of the documents that were dated to that day. The colors come from similarity clusters measured by an AI model. Each row marks its densest month and busiest day.

¶3 · caveat · `seriesMaps.chronology.plate.scope.term %@ %@` · `seriesMaps.chronology.plate.rows` · `seriesMaps.chronology.plate.columns` · `semanticMap.lens.cluster.plateSentence` · `seriesMaps.chronology.plate.marks`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶4 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶5 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: The series’ chronology
# Grouped by: Decade
# Scope: October 16 to 28, 1962
# Year range: 1860–1991
# Counting: Documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Dating: each document is drawn on the day its editors dated it, and only when that date is a single day on or after January 1, 1860. A document dated earlier, or to a span of days, months, or years, is counted but not drawn.
# Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded. Every count in this export is taken inside the current scope. In scope: the 304 documents on the map dated from October 16 to 28, 1962, in 21 volumes. The 694 dated to spans that run past those days are left out.
# In scope: the timeline draws 302 documents, each on the day it is dated. It leaves out 2 dated to a span of days, months, or years.
# How to read it: each decade has its own row, with a column for every day. A column’s height counts the documents dated to that day, on a square-root scale against the busiest day in the series, so that a quiet decade still shows. A column’s colors stack its documents by the color lens. Each row shades its densest month and marks its busiest day.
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
| 3 | `analytics.export.field.figure` · `seriesMaps.chronology.export.title` |
| 4 | `analytics.export.field.groupedBy` · `seriesMaps.chronology.column.decade = seriesMaps.chronology.export.axis` |
| 5 | `analytics.export.field.scope` · `semanticMap.scope.range.name %@ %@` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit = seriesMaps.chronology.column.documents = seriesMaps.export.unit` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 11 | `seriesMaps.chronology.export.dating %@` |
| 12 | `seriesMaps.export.corpus.counted %@ %@` · `semanticMap.export.caveat.scoped.described` · `semanticMap.scope.range.many %@ %@ %@` · `semanticMap.scope.range.leftOut.many` |
| 13 | `seriesMaps.chronology.summary.scoped.many` · `seriesMaps.chronology.unplaced %@` · `seriesMaps.chronology.unplaced.span %@` |
| 14 | `seriesMaps.chronology.export.reading` |
| 15 | `seriesMaps.export.lens %@` |
| 16 | `seriesMaps.export.artifact.v2 %@` |
| 17 | `provenance.method.frusText.amongOthers` |
| 18 | `provenance.method.computed` |
| 20 | `analytics.export.attribution` |

## 6. One kind of source

The map colored by Provenance, by the bundled source-provenance-index.json, with Presidential and Other Libraries chosen in the menu beside it, and no scope.

### The figure and the table

#### The figure's plate

> The series’ chronology

¶1 · title · `seriesMaps.chronology.export.title`

> Presidential and Other Libraries · 1860–1991 · Colored by archival category · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `semanticMap.lens.provenance.plate` · `analytics.export.credit %@`

> Of the 35,737 documents in volumes whose source notes name presidential and other libraries most often, the figure draws the 32,820 dated to a single day from 1860 on. Each decade has its own row, with columns for every day. Those columns show a scaled count of the documents that were dated to that day. Each document takes the color of the archival category its volume’s source notes name most often. Each row marks its densest month and busiest day.

¶3 · caveat · `seriesMaps.chronology.plate.scope %@ %@ %@` · `semanticMap.kind.source %@` · `seriesMaps.chronology.plate.rows` · `seriesMaps.chronology.plate.columns` · `semanticMap.lens.provenance.plateSentence` · `seriesMaps.chronology.plate.marks`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶4 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶5 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: The series’ chronology
# Grouped by: Decade
# Scope: Presidential and Other Libraries
# Year range: 1860–1991
# Counting: Documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Dating: each document is drawn on the day its editors dated it, and only when that date is a single day on or after January 1, 1860. A document dated earlier, or to a span of days, months, or years, is counted but not drawn.
# Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded. Every count in this export is taken inside the current scope. Shown alone: the 35,737 documents in volumes whose source notes name presidential and other libraries most often.
# In scope: the timeline draws 32,820 documents, each on the day it is dated. It leaves out 2,917 dated to a span of days, months, or years.
# How to read it: each decade has its own row, with a column for every day. A column’s height counts the documents dated to that day, on a square-root scale against the busiest day in the series, so that a quiet decade still shows. A column’s colors stack its documents by the color lens. Each row shades its densest month and marks its busiest day.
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
| 3 | `analytics.export.field.figure` · `seriesMaps.chronology.export.title` |
| 4 | `analytics.export.field.groupedBy` · `seriesMaps.chronology.column.decade = seriesMaps.chronology.export.axis` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit = seriesMaps.chronology.column.documents = seriesMaps.export.unit` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 11 | `seriesMaps.chronology.export.dating %@` |
| 12 | `seriesMaps.export.corpus.counted %@ %@` · `semanticMap.export.caveat.scoped.described` · `semanticMap.kind.alone %@ %@` · `semanticMap.kind.source %@` |
| 13 | `seriesMaps.chronology.summary.scoped.many` · `seriesMaps.chronology.unplaced %@` · `seriesMaps.chronology.unplaced.span %@` |
| 14 | `seriesMaps.chronology.export.reading` |
| 15 | `seriesMaps.export.lens %@` |
| 16 | `seriesMaps.export.artifact.v2 %@` |
| 17 | `provenance.method.frusText.amongOthers` |
| 18 | `provenance.method.computed` |
| 20 | `analytics.export.attribution` |

## 7. One kind of source in a scope

The same, with the map scoped By Subseries to 1961-63.

### The figure and the table

#### The figure's plate

> The series’ chronology

¶1 · title · `seriesMaps.chronology.export.title`

> 1961-63, Presidential and Other Libraries · 1860–1991 · Colored by archival category · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `semanticMap.lens.provenance.plate` · `analytics.export.credit %@`

> Of the 3,951 documents in those of the 27 volumes of “1961-63” whose source notes name presidential and other libraries most often, the figure draws the 3,619 dated to a single day from 1860 on. Each decade has its own row, with columns for every day. Those columns show a scaled count of the documents that were dated to that day. Each document takes the color of the archival category its volume’s source notes name most often. Each row marks its densest month and busiest day.

¶3 · caveat · `seriesMaps.chronology.plate.scope %@ %@ %@` · `semanticMap.plate.scope.kind.volumes %@ %@ %@` · `semanticMap.plate.scope.kind.volumes.unnamed %@ %@` · `semanticMap.kind.source %@` · `seriesMaps.chronology.plate.rows` · `seriesMaps.chronology.plate.columns` · `semanticMap.lens.provenance.plateSentence` · `seriesMaps.chronology.plate.marks`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶4 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶5 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: The series’ chronology
# Grouped by: Decade
# Scope: 1961-63, Presidential and Other Libraries
# Year range: 1860–1991
# Counting: Documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Dating: each document is drawn on the day its editors dated it, and only when that date is a single day on or after January 1, 1860. A document dated earlier, or to a span of days, months, or years, is counted but not drawn.
# Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded. Every count in this export is taken inside the current scope. In scope: all 10,476 documents on the map from 27 of the series’ 553 volumes. Shown alone: the 3,951 documents in volumes whose source notes name presidential and other libraries most often.
# In scope: the timeline draws 3,619 documents, each on the day it is dated. It leaves out 332 dated to a span of days, months, or years.
# How to read it: each decade has its own row, with a column for every day. A column’s height counts the documents dated to that day, on a square-root scale against the busiest day in the series, so that a quiet decade still shows. A column’s colors stack its documents by the color lens. Each row shades its densest month and marks its busiest day.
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
| 3 | `analytics.export.field.figure` · `seriesMaps.chronology.export.title` |
| 4 | `analytics.export.field.groupedBy` · `seriesMaps.chronology.column.decade = seriesMaps.chronology.export.axis` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit = seriesMaps.chronology.column.documents = seriesMaps.export.unit` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 11 | `seriesMaps.chronology.export.dating %@` |
| 12 | `seriesMaps.export.corpus.counted %@ %@` · `semanticMap.export.caveat.scoped.described` · `semanticMap.scope.summary.many` · `semanticMap.kind.alone %@ %@` · `semanticMap.kind.source %@` |
| 13 | `seriesMaps.chronology.summary.scoped.many` · `seriesMaps.chronology.unplaced %@` · `seriesMaps.chronology.unplaced.span %@` |
| 14 | `seriesMaps.chronology.export.reading` |
| 15 | `seriesMaps.export.lens %@` |
| 16 | `seriesMaps.export.artifact.v2 %@` |
| 17 | `provenance.method.frusText.amongOthers` |
| 18 | `provenance.method.computed` |
| 20 | `analytics.export.attribution` |
