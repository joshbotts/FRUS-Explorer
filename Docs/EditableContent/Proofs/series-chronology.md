# Proof: the series' chronology

<!-- Written by ExportProofTests (FRUSExplorerTests/FRUSCoreKit/ExportProofTests.swift). Do not edit it by hand: change the app's text, then run `swift test --filter ExportProofTests`, which rewrites it. -->

What a reader gets from the chronology beside the semantic map: the figure and its table, a row a decade, in the map's three situations, with the map colored by region.

Read from the bundled files: semantic-map-index.json (generated 2026-10-15), the series maps' index (generated 2026-12-01, corpus 216cdb76), the semantic vectors' index, and administration-profiles-index.json.

Taken as given: the device has indexed the working corpus's three volumes. The chronology's counts read no color, so none is passed.

Every export here was taken under one fixed host: FRUS Explorer 1.1, in English (United States), on 5 December 2026 at 12:00 UTC. A date's no-break spaces are written as spaces. Under each paragraph are its number (¶), what it is on the plate, and the keys of the strings it was built from, in order; a string of one short word, such as a count's noun, is named only where it stands alone.

## 1. The whole series

No scope: the map as it opens, colored by region.

### The figure and the table

#### The figure's plate

> The series’ chronology

¶1 · title · `seriesMaps.chronology.export.title`

> Whole corpus · 1860–1991 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.scope.wholeCorpus` · `analytics.export.range %lld %lld` · `analytics.export.credit %@`

> Dating: each document is drawn on the day it is dated, read from its frus:doc-dateTime-min and -max by the app’s own rule for a day, and only when both name one day on or after 1 January 1860. A document dated earlier, or to a span of days, months or years, is counted and not drawn.

¶3 · caveat · `seriesMaps.chronology.export.dating %@`

> Corpus: the series maps are bundled files covering the 314,616 documents of the published series that the semantic map draws, and are drawn whether or not a volume has been downloaded.

¶4 · caveat · `seriesMaps.export.corpus %@`

> 303,030 documents placed on the day each is dated. Not drawn: 11,166 dated to a span of days, months or years and 420 dated before 1860.

¶5 · caveat · `seriesMaps.chronology.unplaced.early %@ %@` · `seriesMaps.chronology.summary.whole %@` · `seriesMaps.chronology.unplaced.span %@`

> How to read it: each row is a decade and each column a day. A column’s height counts the documents dated to that day, on a square-root scale against the busiest day in the series, so a quiet decade still shows its texture; its colors stack the documents by the color lens. Each row names its densest month, shaded, and marks its busiest day.

¶6 · caveat · `seriesMaps.chronology.export.reading`

> Color lens in effect when this export was taken: Regions, the semantic map’s. The lens changes only how the documents are colored.

¶7 · caveat · `seriesMaps.export.lens %@`

> Files: generated 2026-12-01 from corpus 216cdb76, in the row order of the semantic map 89481b1869da1880c599a6923df9a90bef19fc402c3db5a370ead2809b7e6101:2026-10-15:314616.

¶8 · caveat · `seriesMaps.export.artifact %@ %@ %@`

> Read from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value was parsed out of printed prose, this app did the reading.

¶9 · caveat · `provenance.method.frusText`

> Computed by this app rather than read from a source — a model or a scoring rule stands between the volumes and this figure. Cite it as the app's output, not the record's.

¶10 · caveat · `provenance.method.computed`

> Foreign Relations of the United States, published by the Office of the Historian, U.S. Department of State. Public domain.

¶11 · credit · `analytics.export.plateAttribution`

> The underlying numbers are available as a CSV export from FRUS Explorer, with the full method statement.

¶12 · data pointer · `analytics.export.figure.seeData`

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
# [the figure's ¶3–¶10, word for word]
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
| 7 | `analytics.export.field.counting` · `seriesMaps.chronology.column.documents = seriesMaps.export.unit` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 13 | `analytics.export.attribution` |

## 2. A working corpus of three volumes

The map scoped to a working corpus named “Berlin and the Soviet Union, 1961–1963”, which holds every document of frus1961-63v05, frus1961-63v14, frus1961-63v15. The device has indexed those three volumes.

### The figure and the table

#### The figure's plate

> The series’ chronology

¶1 · title · `seriesMaps.chronology.export.title`

> Berlin and the Soviet Union, 1961–1963 · 1860–1991 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `analytics.export.credit %@`

> Dating: each document is drawn on the day it is dated, read from its frus:doc-dateTime-min and -max by the app’s own rule for a day, and only when both name one day on or after 1 January 1860. A document dated earlier, or to a span of days, months or years, is counted and not drawn.

¶3 · caveat · `seriesMaps.chronology.export.dating %@`

> Corpus: the series maps are bundled files covering the 314,616 documents of the published series that the semantic map draws, and are drawn whether or not a volume has been downloaded. The current scope covers 963 of them; every count in this export is taken inside that scope. In scope: the working corpus’s 963 documents on the map, in 3 volumes.

¶4 · caveat · `seriesMaps.export.corpus %@` · `seriesMaps.export.scoped %@` · `semanticMap.scope.set.workingCorpus %@ %@`

> In scope: 784 documents placed on the day each is dated. Not drawn: 179 dated to a span of days, months or years.

¶5 · caveat · `seriesMaps.chronology.summary.scoped %@` · `seriesMaps.chronology.summary.whole %@` · `seriesMaps.chronology.unplaced.span %@`

> How to read it: each row is a decade and each column a day. A column’s height counts the documents dated to that day, on a square-root scale against the busiest day in the series, so a quiet decade still shows its texture; its colors stack the documents by the color lens. Each row names its densest month, shaded, and marks its busiest day.

¶6 · caveat · `seriesMaps.chronology.export.reading`

> Color lens in effect when this export was taken: Regions, the semantic map’s. The lens changes only how the documents are colored.

¶7 · caveat · `seriesMaps.export.lens %@`

> Files: generated 2026-12-01 from corpus 216cdb76, in the row order of the semantic map 89481b1869da1880c599a6923df9a90bef19fc402c3db5a370ead2809b7e6101:2026-10-15:314616.

¶8 · caveat · `seriesMaps.export.artifact %@ %@ %@`

> Read from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value was parsed out of printed prose, this app did the reading.

¶9 · caveat · `provenance.method.frusText`

> Computed by this app rather than read from a source — a model or a scoring rule stands between the volumes and this figure. Cite it as the app's output, not the record's.

¶10 · caveat · `provenance.method.computed`

> Foreign Relations of the United States, published by the Office of the Historian, U.S. Department of State. Public domain.

¶11 · credit · `analytics.export.plateAttribution`

> The underlying numbers are available as a CSV export from FRUS Explorer, with the full method statement.

¶12 · data pointer · `analytics.export.figure.seeData`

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
# [the figure's ¶3–¶10, word for word]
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
| 7 | `analytics.export.field.counting` · `seriesMaps.chronology.column.documents = seriesMaps.export.unit` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 13 | `analytics.export.attribution` |

## 3. A president's term

The map scoped to John F. Kennedy's term, from the bundled administration profiles.

### The figure and the table

#### The figure's plate

> The series’ chronology

¶1 · title · `seriesMaps.chronology.export.title`

> John F. Kennedy · 1860–1991 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `analytics.export.credit %@`

> Dating: each document is drawn on the day it is dated, read from its frus:doc-dateTime-min and -max by the app’s own rule for a day, and only when both name one day on or after 1 January 1860. A document dated earlier, or to a span of days, months or years, is counted and not drawn.

¶3 · caveat · `seriesMaps.chronology.export.dating %@`

> Corpus: the series maps are bundled files covering the 314,616 documents of the published series that the semantic map draws, and are drawn whether or not a volume has been downloaded. The current scope covers 10,374 of them; every count in this export is taken inside that scope. In scope: the 10,374 documents on the map dated in the term, January 20, 1961 to November 21, 1963, in 31 volumes. 946 of them are dated to a span rather than a day, and are in scope because the span meets the term.

¶4 · caveat · `semanticMap.scope.term.spans.many %@` · `seriesMaps.export.corpus %@` · `seriesMaps.export.scoped %@` · `semanticMap.scope.term %@ %@ %@ %@`

> In scope: 9,428 documents placed on the day each is dated. Not drawn: 946 dated to a span of days, months or years.

¶5 · caveat · `seriesMaps.chronology.summary.scoped %@` · `seriesMaps.chronology.summary.whole %@` · `seriesMaps.chronology.unplaced.span %@`

> How to read it: each row is a decade and each column a day. A column’s height counts the documents dated to that day, on a square-root scale against the busiest day in the series, so a quiet decade still shows its texture; its colors stack the documents by the color lens. Each row names its densest month, shaded, and marks its busiest day.

¶6 · caveat · `seriesMaps.chronology.export.reading`

> Color lens in effect when this export was taken: Regions, the semantic map’s. The lens changes only how the documents are colored.

¶7 · caveat · `seriesMaps.export.lens %@`

> Files: generated 2026-12-01 from corpus 216cdb76, in the row order of the semantic map 89481b1869da1880c599a6923df9a90bef19fc402c3db5a370ead2809b7e6101:2026-10-15:314616.

¶8 · caveat · `seriesMaps.export.artifact %@ %@ %@`

> Read from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value was parsed out of printed prose, this app did the reading.

¶9 · caveat · `provenance.method.frusText`

> Computed by this app rather than read from a source — a model or a scoring rule stands between the volumes and this figure. Cite it as the app's output, not the record's.

¶10 · caveat · `provenance.method.computed`

> Foreign Relations of the United States, published by the Office of the Historian, U.S. Department of State. Public domain.

¶11 · credit · `analytics.export.plateAttribution`

> The underlying numbers are available as a CSV export from FRUS Explorer, with the full method statement.

¶12 · data pointer · `analytics.export.figure.seeData`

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
# [the figure's ¶3–¶10, word for word]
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
| 7 | `analytics.export.field.counting` · `seriesMaps.chronology.column.documents = seriesMaps.export.unit` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 13 | `analytics.export.attribution` |
