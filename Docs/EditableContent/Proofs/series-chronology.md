# Proof: the series' chronology

<!-- Written by ExportProofTests (FRUSExplorerTests/FRUSCoreKit/ExportProofTests.swift). Do not edit it by hand: change the app's text, then run `swift test --filter ExportProofTests`, which rewrites it. -->

What a reader gets from the chronology beside the semantic map: the figure and its table, a row a decade, in the map's four situations, with the map colored by region, and by era over the collection, so that a lens other than the regions' is read in place.

Read from the bundled files: semantic-map-index.json (generated 2026-10-15), the series maps' index (generated 2026-12-01, corpus 216cdb76), the semantic vectors' index, and administration-profiles-index.json.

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

> Of the 314,616 documents FRUS Explorer counted in the series on October 15, 2026, the figure draws the 303,030 dated to a single day from 1860 on. Each decade has its own row, with columns for every day. Those columns show a scaled count of the documents that were dated to that day. The colors come from similarity clusters measured by an AI model. Each row marks its densest month and busiest day.

¶3 · caveat · `seriesMaps.chronology.plate.coverage %@ %@ %@ %@` · `seriesMaps.chronology.plate.scope %@ %@ %@` · `semanticMap.region.count %@` · `seriesMaps.chronology.plate.rows` · `seriesMaps.chronology.plate.columns` · `semanticMap.lens.cluster.plateSentence` · `seriesMaps.chronology.plate.marks`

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
# Grouped by: By day, a row a decade
# Scope: Whole corpus
# Year range: 1860–1991
# Counting: Documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Dating: each document is drawn on the day it is dated, read from its frus:doc-dateTime-min and -max by the app’s own rule for a day, and only when both name one day on or after 1 January 1860. A document dated earlier, or to a span of days, months or years, is counted and not drawn.
# Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded.
# 303,030 documents placed on the day each is dated. Not drawn: 11,166 dated to a span of days, months or years and 420 dated before 1860.
# How to read it: each row is a decade and each column a day. A column’s height counts the documents dated to that day, on a square-root scale against the busiest day in the series, so a quiet decade still shows its texture; its colors stack the documents by the color lens. Each row names its densest month, shaded, and marks its busiest day.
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
| 3 | `analytics.export.field.figure` · `seriesMaps.chronology.export.title` |
| 4 | `analytics.export.field.groupedBy` · `seriesMaps.chronology.export.axis` |
| 5 | `analytics.export.field.scope` · `analytics.export.scope.wholeCorpus` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit = seriesMaps.chronology.column.documents = seriesMaps.export.unit` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 11 | `seriesMaps.chronology.export.dating %@` |
| 12 | `seriesMaps.export.corpus.counted %@ %@` |
| 13 | `seriesMaps.chronology.summary.whole %@` · `seriesMaps.chronology.unplaced.early %@ %@` · `seriesMaps.chronology.unplaced.span %@` |
| 14 | `seriesMaps.chronology.export.reading` |
| 15 | `seriesMaps.export.lens %@` |
| 16 | `seriesMaps.export.artifact %@ %@ %@` |
| 17 | `provenance.method.frusText` |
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

¶3 · caveat · `semanticMap.plate.scope.workingCorpus %@` · `seriesMaps.chronology.plate.rows` · `seriesMaps.chronology.plate.columns` · `semanticMap.lens.cluster.plateSentence` · `seriesMaps.chronology.plate.marks`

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
# Grouped by: By day, a row a decade
# Scope: Berlin and the Soviet Union, 1961–1963
# Year range: 1860–1991
# Counting: Documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Dating: each document is drawn on the day it is dated, read from its frus:doc-dateTime-min and -max by the app’s own rule for a day, and only when both name one day on or after 1 January 1860. A document dated earlier, or to a span of days, months or years, is counted and not drawn.
# Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded. Every count in this export is taken inside the current scope. In scope: the working corpus’s 963 documents on the map, in 3 volumes.
# In scope: 784 documents placed on the day each is dated. Not drawn: 179 dated to a span of days, months or years.
# How to read it: each row is a decade and each column a day. A column’s height counts the documents dated to that day, on a square-root scale against the busiest day in the series, so a quiet decade still shows its texture; its colors stack the documents by the color lens. Each row names its densest month, shaded, and marks its busiest day.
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
| 3 | `analytics.export.field.figure` · `seriesMaps.chronology.export.title` |
| 4 | `analytics.export.field.groupedBy` · `seriesMaps.chronology.export.axis` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit = seriesMaps.chronology.column.documents = seriesMaps.export.unit` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 11 | `seriesMaps.chronology.export.dating %@` |
| 12 | `seriesMaps.export.corpus.counted %@ %@` · `semanticMap.export.caveat.scoped.described` · `semanticMap.scope.set.workingCorpus %@ %@` |
| 13 | `seriesMaps.chronology.summary.scoped %@` · `seriesMaps.chronology.summary.whole %@` · `seriesMaps.chronology.unplaced.span %@` |
| 14 | `seriesMaps.chronology.export.reading` |
| 15 | `seriesMaps.export.lens %@` |
| 16 | `seriesMaps.export.artifact %@ %@ %@` |
| 17 | `provenance.method.frusText` |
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

> Of the 10,374 documents dated in the Kennedy administration, from January 20, 1961, to November 21, 1963, the day before Johnson took office, the figure draws the 9,428 dated to a single day. Each decade has its own row, with columns for every day. Those columns show a scaled count of the documents that were dated to that day. The colors come from similarity clusters measured by an AI model. Each row marks its densest month and busiest day.

¶3 · caveat · `seriesMaps.chronology.plate.scope.term %@ %@` · `semanticMap.plate.scope.term %@ %@ %@ %@` · `semanticMap.plate.scope.term.days %@ %@ %@` · `semanticMap.plate.scope.term.sitting %@ %@` · `seriesMaps.chronology.plate.rows` · `seriesMaps.chronology.plate.columns` · `semanticMap.lens.cluster.plateSentence` · `seriesMaps.chronology.plate.marks`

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
# Grouped by: By day, a row a decade
# Scope: John F. Kennedy
# Year range: 1860–1991
# Counting: Documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Dating: each document is drawn on the day it is dated, read from its frus:doc-dateTime-min and -max by the app’s own rule for a day, and only when both name one day on or after 1 January 1860. A document dated earlier, or to a span of days, months or years, is counted and not drawn.
# Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded. Every count in this export is taken inside the current scope. In scope: the 10,374 documents on the map dated in the term, January 20, 1961 to November 21, 1963, in 31 volumes. 946 of them are dated to a span rather than a day, and are in scope because the span meets the term.
# In scope: 9,428 documents placed on the day each is dated. Not drawn: 946 dated to a span of days, months or years.
# How to read it: each row is a decade and each column a day. A column’s height counts the documents dated to that day, on a square-root scale against the busiest day in the series, so a quiet decade still shows its texture; its colors stack the documents by the color lens. Each row names its densest month, shaded, and marks its busiest day.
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
| 3 | `analytics.export.field.figure` · `seriesMaps.chronology.export.title` |
| 4 | `analytics.export.field.groupedBy` · `seriesMaps.chronology.export.axis` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit = seriesMaps.chronology.column.documents = seriesMaps.export.unit` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 11 | `seriesMaps.chronology.export.dating %@` |
| 12 | `seriesMaps.export.corpus.counted %@ %@` · `semanticMap.scope.term.spans.many %@` · `semanticMap.export.caveat.scoped.described` · `semanticMap.scope.term %@ %@ %@ %@` |
| 13 | `seriesMaps.chronology.summary.scoped %@` · `seriesMaps.chronology.summary.whole %@` · `seriesMaps.chronology.unplaced.span %@` |
| 14 | `seriesMaps.chronology.export.reading` |
| 15 | `seriesMaps.export.lens %@` |
| 16 | `seriesMaps.export.artifact %@ %@ %@` |
| 17 | `provenance.method.frusText` |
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

¶3 · caveat · `semanticMap.plate.scope.collection %@` · `seriesMaps.chronology.plate.rows` · `seriesMaps.chronology.plate.columns` · `semanticMap.lens.era.plateSentence` · `seriesMaps.chronology.plate.marks`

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
# Grouped by: By day, a row a decade
# Scope: Reading list
# Year range: 1860–1991
# Counting: Documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Dating: each document is drawn on the day it is dated, read from its frus:doc-dateTime-min and -max by the app’s own rule for a day, and only when both name one day on or after 1 January 1860. A document dated earlier, or to a span of days, months or years, is counted and not drawn.
# Corpus: the series maps cover the 314,616 documents FRUS Explorer counted in the published series on October 15, 2026, as the semantic map does. They are drawn whether or not a volume has been downloaded. Every count in this export is taken inside the current scope. In scope: the collection’s 24 documents on the map, in 1 volume.
# In scope: 20 documents placed on the day each is dated. Not drawn: 4 dated to a span of days, months or years.
# How to read it: each row is a decade and each column a day. A column’s height counts the documents dated to that day, on a square-root scale against the busiest day in the series, so a quiet decade still shows its texture; its colors stack the documents by the color lens. Each row names its densest month, shaded, and marks its busiest day.
# Color lens in effect when this export was taken: Era, the semantic map’s. The lens changes only how the documents are colored.
# Files: generated 2026-12-01 from corpus 216cdb76, in the row order of the semantic map 89481b1869da1880c599a6923df9a90bef19fc402c3db5a370ead2809b7e6101:2026-10-15:314616.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer computed this rather than reading it from a source. An AI model or a scoring rule stands between the volumes and the result. Cite it as FRUS Explorer's output, not as the historical record.
#
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `seriesMaps.chronology.export.title` |
| 4 | `analytics.export.field.groupedBy` · `seriesMaps.chronology.export.axis` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `semanticMap.export.axis = semanticMap.export.column.documents = semanticMap.export.unit = seriesMaps.chronology.column.documents = seriesMaps.export.unit` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 11 | `seriesMaps.chronology.export.dating %@` |
| 12 | `seriesMaps.export.corpus.counted %@ %@` · `semanticMap.export.caveat.scoped.described` · `semanticMap.scope.set.collection %@ %@` |
| 13 | `seriesMaps.chronology.summary.scoped %@` · `seriesMaps.chronology.summary.whole %@` · `seriesMaps.chronology.unplaced.span %@` |
| 14 | `seriesMaps.chronology.export.reading` |
| 15 | `seriesMaps.export.lens %@` |
| 16 | `seriesMaps.export.artifact %@ %@ %@` |
| 17 | `provenance.method.frusText` |
| 18 | `provenance.method.computed` |
| 20 | `analytics.export.attribution` |
