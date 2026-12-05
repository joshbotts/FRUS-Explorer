# Proof: Corpus Analytics

<!-- Written by ExportProofTests (FRUSExplorerTests/FRUSCoreKit/ExportProofTests.swift). Do not edit it by hand: change the app's text, then run `swift test --filter ExportProofTests`, which rewrites it. -->

What a reader gets from a Corpus Analytics chart: its figure and its CSV, which carry one statement.

Corpus Analytics builds its statement in its view (`AnalyticsView.exportProvenance`); this proof copies that wiring, and Xcode's run of the suite holds the copy to the view's source.

Taken as given: the reader's terms and choices below, and the device's three indexed volumes. The year range is the one the screen opens with, 1861–1992.

Every export here was taken under one fixed host: FRUS Explorer 1.1, in English (United States), on 5 December 2026 at 12:00 UTC. A date's no-break spaces are written as spaces. Under each paragraph are its number (¶), what it is on the plate, and the keys of the strings it was built from, in order; a string of one short word, such as a count's noun, is named only where it stands alone.

## 1. One term, by year

“Berlin” by year, counting documents, as the screen opens.

### The figure and the CSV

#### The figure's plate

> "Berlin" — By Year

¶1 · title · no key: values only

> Whole corpus · 1861–1992 · Raw count · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.scope.wholeCorpus` · `analytics.export.range %lld %lld` · `analytics.normalize.raw` · `analytics.export.credit %@`

> Dating: each document sits at the editor-annotated date; where that date is a range, at the range’s first day (about 3% of the corpus). Every stored date is a full day, so nothing is dropped for want of a month or a day. A document with no stored date at all falls back to the start year of its volume on the By Year and By Decade charts, in both the counts and the % denominator; the By Month and By Day charts have no such fallback and leave it out.

¶3 · caveat · `analytics.export.caveat.dating.v2`

> Corpus: counts cover only the 3 volumes indexed on this device, not the entire FRUS series.

¶4 · caveat · `analytics.export.caveat.corpus %@`

> Values: Raw count. A share is that period’s matching documents divided by all indexed documents in the same period, so a growing corpus does not read as a rising term.

¶5 · caveat · `analytics.export.caveat.values %@`

> Read from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value was parsed out of printed prose, this app did the reading.

¶6 · caveat · `provenance.method.frusText`

> Foreign Relations of the United States, published by the Office of the Historian, U.S. Department of State. Public domain.

¶7 · credit · `analytics.export.plateAttribution`

> The underlying numbers are available as a CSV export from FRUS Explorer, with the full method statement.

¶8 · data pointer · `analytics.export.figure.seeData`

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: "Berlin" — By Year
# Term(s): Berlin
# Grouped by: By Year
# Scope: Whole corpus
# Year range: 1861–1992
# Counting: Documents
# Values: Raw count
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# [the figure's ¶3–¶6, word for word]
#
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` |
| 4 | `analytics.export.field.terms` |
| 5 | `analytics.export.field.groupedBy` · `analytics.axis.byYear` |
| 6 | `analytics.export.field.scope` · `analytics.export.scope.wholeCorpus` |
| 7 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 8 | `analytics.export.field.counting` · `analytics.axis.documents = analytics.measure.documents` |
| 9 | `analytics.export.field.values` · `analytics.normalize.raw` |
| 10 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 12 | `analytics.export.preamble.method` |
| 15 | `analytics.export.attribution` |

## 2. Two terms compared, by decade

“Berlin” and “Khrushchev” by decade; a comparison plots each decade's share of documents.

### The figure and the CSV

#### The figure's plate

> "Berlin", "Khrushchev" — By Decade

¶1 · title · no key: values only

> Whole corpus · 1861–1992 · % of documents · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.scope.wholeCorpus` · `analytics.export.range %lld %lld` · `analytics.normalize.percent = analytics.axis.percentOfDocuments` · `analytics.export.credit %@`

> Dating: each document sits at the editor-annotated date; where that date is a range, at the range’s first day (about 3% of the corpus). Every stored date is a full day, so nothing is dropped for want of a month or a day. A document with no stored date at all falls back to the start year of its volume on the By Year and By Decade charts, in both the counts and the % denominator; the By Month and By Day charts have no such fallback and leave it out.

¶3 · caveat · `analytics.export.caveat.dating.v2`

> Corpus: counts cover only the 3 volumes indexed on this device, not the entire FRUS series.

¶4 · caveat · `analytics.export.caveat.corpus %@`

> Values: % of documents. A share is that period’s matching documents divided by all indexed documents in the same period, so a growing corpus does not read as a rising term.

¶5 · caveat · `analytics.export.caveat.values %@`

> Read from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value was parsed out of printed prose, this app did the reading.

¶6 · caveat · `provenance.method.frusText`

> Foreign Relations of the United States, published by the Office of the Historian, U.S. Department of State. Public domain.

¶7 · credit · `analytics.export.plateAttribution`

> The underlying numbers are available as a CSV export from FRUS Explorer, with the full method statement.

¶8 · data pointer · `analytics.export.figure.seeData`

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: "Berlin", "Khrushchev" — By Decade
# Term(s): Berlin, Khrushchev
# Grouped by: By Decade
# Scope: Whole corpus
# Year range: 1861–1992
# Counting: Documents
# Values: % of documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# [the figure's ¶3–¶6, word for word]
#
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` |
| 4 | `analytics.export.field.terms` |
| 5 | `analytics.export.field.groupedBy` · `analytics.axis.byDecade` |
| 6 | `analytics.export.field.scope` · `analytics.export.scope.wholeCorpus` |
| 7 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 8 | `analytics.export.field.counting` · `analytics.axis.documents = analytics.measure.documents` |
| 9 | `analytics.export.field.values` · `analytics.normalize.percent = analytics.axis.percentOfDocuments` |
| 10 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 12 | `analytics.export.preamble.method` |
| 15 | `analytics.export.attribution` |

## 3. A working corpus, by volume

“Berlin” by volume, scoped to the working corpus “Berlin and the Soviet Union, 1961–1963”.

### The figure and the CSV

#### The figure's plate

> "Berlin" — By Volume

¶1 · title · no key: values only

> Berlin and the Soviet Union, 1961–1963 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.credit %@`

> Dating: each document sits at the editor-annotated date; where that date is a range, at the range’s first day (about 3% of the corpus). Every stored date is a full day, so nothing is dropped for want of a month or a day. A document with no stored date at all falls back to the start year of its volume on the By Year and By Decade charts, in both the counts and the % denominator; the By Month and By Day charts have no such fallback and leave it out.

¶3 · caveat · `analytics.export.caveat.dating.v2`

> Corpus: counts cover only the 3 volumes indexed on this device, not the entire FRUS series.

¶4 · caveat · `analytics.export.caveat.corpus %@`

> Read from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value was parsed out of printed prose, this app did the reading.

¶5 · caveat · `provenance.method.frusText`

> Foreign Relations of the United States, published by the Office of the Historian, U.S. Department of State. Public domain.

¶6 · credit · `analytics.export.plateAttribution`

> The underlying numbers are available as a CSV export from FRUS Explorer, with the full method statement.

¶7 · data pointer · `analytics.export.figure.seeData`

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: "Berlin" — By Volume
# Term(s): Berlin
# Grouped by: By Volume
# Scope: Berlin and the Soviet Union, 1961–1963
# Year range: Not applied — this breakdown covers the whole corpus span
# Counting: Documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# [the figure's ¶3–¶5, word for word]
#
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` |
| 4 | `analytics.export.field.terms` |
| 5 | `analytics.export.field.groupedBy` · `analytics.axis.byVolume` |
| 6 | `analytics.export.field.scope` |
| 7 | `analytics.export.field.yearRange` · `analytics.export.range.notApplied` |
| 8 | `analytics.export.field.counting` · `analytics.axis.documents = analytics.measure.documents` |
| 9 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 11 | `analytics.export.preamble.method` |
| 14 | `analytics.export.attribution` |
