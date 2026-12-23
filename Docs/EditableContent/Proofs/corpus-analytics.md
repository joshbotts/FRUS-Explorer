# Proof: Corpus Analytics

<!-- Written by ExportProofTests (FRUSExplorerTests/FRUSCoreKit/ExportProofTests.swift). Do not edit it by hand: change the app's text, then run `swift test --filter ExportProofTests`, which rewrites it. -->

What a reader gets from a Corpus Analytics chart: its figure, under a short plate, and its CSV, which carries the full method. A chart by subseries or by volume exports a CSV and no figure.

Corpus Analytics builds its statement in the kit (`CorpusAnalyticsExport.provenance`), and this proof calls that builder as the view does.

Taken as given: the reader's terms and choices below, and the device's three indexed volumes. The year range is the one the screen opens with, 1861–1992.

Every export here was taken under one fixed host: FRUS Explorer 1.1, in English (United States), on 5 December 2026 at 12:00 UTC. A date's no-break spaces are written as spaces. Under each paragraph are its number (¶), what it is on the plate, and the keys of the strings it was built from, in order; a string of one short word, such as a count's noun, is named only where it stands alone.

## 1. One term, by year

“Berlin” by year, counting documents, as the screen opens.

### The figure and the CSV

#### The figure's plate

> “Berlin” — by Year

¶1 · title · `analytics.chart.year.heading %@`

> All indexed volumes · 1861–1992 · Raw count · Colored by volume · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.scope.indexed` · `analytics.export.range %lld %lld` · `analytics.normalize.raw` · `analytics.plate.corpus.coloring.volume` · `analytics.export.credit %@`

> The figure counts the documents that contain “Berlin” in the 3 volumes this device has indexed. A term counts in every form FRUS Explorer’s search matches, such as a plural. Each bar’s height is the number of those documents dated in its year. Its colors show the volumes those documents come from, as the legend names them. A gray curve joins the bars’ tops.

¶3 · caveat · `analytics.plate.corpus.counts.documents %@ %@` · `analytics.plate.volumes.device %@` · `analytics.plate.corpus.forms` · `analytics.plate.corpus.bar.documents %@` · `analytics.plate.corpus.bar.colors` · `analytics.plate.corpus.bar.curve`

> Each document sits at the date its editors gave it, or at the first day of a range. A document with no date counts in the first year its volume covers.

¶4 · caveat · `analytics.plate.corpus.dated` · `analytics.plate.corpus.undated.volume`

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
# Figure: “Berlin” — by Year
# Term(s): Berlin
# Grouped by: By Year
# Scope: All indexed volumes
# Year range: 1861–1992
# Counting: Documents
# Values: Raw count
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Dating: each document sits at the editor-annotated date; where that date is a range, at the range’s first day (about 5% of the series’ documents and pages). Every stored date is a full day, so nothing is dropped for want of a month or a day. A page with no stored date, most often a chapter’s opening page or front matter, counts in the first year its volume covers on the By Year and By Decade charts, in both the counts and the % denominator; the By Month and By Day charts leave it out.
# Corpus: counts cover only the 3 volumes indexed on this device, not the entire FRUS series.
# Values: Raw count. A share is the period’s matching documents divided by all of its documents in the volumes counted, so a term does not seem to rise only because there are more documents.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `analytics.chart.year.heading %@` |
| 4 | `analytics.export.field.terms` |
| 5 | `analytics.export.field.groupedBy` · `analytics.axis.byYear` |
| 6 | `analytics.export.field.scope` · `analytics.export.scope.indexed` |
| 7 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 8 | `analytics.export.field.counting` · `analytics.axis.documents = analytics.measure.documents` |
| 9 | `analytics.export.field.values` · `analytics.normalize.raw` |
| 10 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 12 | `analytics.export.preamble.method` |
| 13 | `analytics.export.caveat.dating.v2` |
| 14 | `analytics.export.caveat.corpus %@` |
| 15 | `analytics.export.caveat.values %@` |
| 16 | `provenance.method.frusText` |
| 18 | `analytics.export.attribution` |

### Counting occurrences

The same chart with Measure set to Occurrences. Its table has no column for a share of documents, so its method doesn't say what one is.

Everything else is as above. What differs:

> The figure counts each time “Berlin” occurs in the 3 volumes this device has indexed. A term counts in every form FRUS Explorer’s search matches, such as a plural. Each bar’s height is the number of times the term occurs in its year’s documents. Its colors show the volumes those documents come from, as the legend names them. A gray curve joins the bars’ tops.

¶3 on its plate · `analytics.plate.corpus.counts.occurrences %@ %@` · `analytics.plate.volumes.device %@` · `analytics.plate.corpus.forms` · `analytics.plate.corpus.bar.occurrences %@` · `analytics.plate.corpus.bar.colors` · `analytics.plate.corpus.bar.curve`

Its plate does not print: “The figure counts the documents that contain “Berlin” in the 3 volumes this device has indexed. A term counts in every form FRUS Explorer’s search matches, such as a plural. Each bar’s height is the number of those documents dated in its year. Its colors show the volumes those documents come from, as the legend names them. A gray curve joins the bars’ tops.”

```text
# Counting: Occurrences (every form)
```

Line 8 of its CSV · `analytics.export.field.counting` · `analytics.axis.occurrences = analytics.export.column.occurrences`

Its CSV does not print: `# Counting: Documents`

Its CSV does not print: `# Values: Raw count. A share is the period’s matching documents divided by all of its documents in the volumes counted, so a term does not seem to rise only because there are more documents.`

## 2. Two terms compared, by decade

“Berlin” and “Khrushchev” by decade; a comparison plots each decade's share of documents.

### The figure and the CSV

#### The figure's plate

> “Berlin” and “Khrushchev” — by Decade

¶1 · title · `analytics.chart.decade.heading %@`

> All indexed volumes · 1861–1992 · % of documents · Colored by term · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.scope.indexed` · `analytics.export.range %lld %lld` · `analytics.normalize.percent = analytics.axis.percentOfDocuments` · `analytics.plate.corpus.coloring.term` · `analytics.export.credit %@`

> For each of “Berlin” and “Khrushchev,” the figure counts the documents that contain it in the 3 volumes this device has indexed. A term counts in every form FRUS Explorer’s search matches, such as a plural. Each term has its own line, colored as the legend shows. A line’s height is the share of each decade’s documents that contain its term.

¶3 · caveat · `analytics.plate.corpus.counts.documents.each %@ %@` · `analytics.plate.volumes.device %@` · `analytics.plate.corpus.forms` · `analytics.plate.corpus.lines` · `analytics.plate.corpus.line.share %@`

> Each document sits at the date its editors gave it, or at the first day of a range. A document with no date counts in the first year its volume covers.

¶4 · caveat · `analytics.plate.corpus.dated` · `analytics.plate.corpus.undated.volume`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶5 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶6 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: “Berlin” and “Khrushchev” — by Decade
# Term(s): Berlin, Khrushchev
# Grouped by: By Decade
# Scope: All indexed volumes
# Year range: 1861–1992
# Counting: Documents
# Values: % of documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Dating: each document sits at the editor-annotated date; where that date is a range, at the range’s first day (about 5% of the series’ documents and pages). Every stored date is a full day, so nothing is dropped for want of a month or a day. A page with no stored date, most often a chapter’s opening page or front matter, counts in the first year its volume covers on the By Year and By Decade charts, in both the counts and the % denominator; the By Month and By Day charts leave it out.
# Corpus: counts cover only the 3 volumes indexed on this device, not the entire FRUS series.
# Values: % of documents. A share is the period’s matching documents divided by all of its documents in the volumes counted, so a term does not seem to rise only because there are more documents.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `analytics.chart.decade.heading %@` |
| 4 | `analytics.export.field.terms` |
| 5 | `analytics.export.field.groupedBy` · `analytics.axis.byDecade` |
| 6 | `analytics.export.field.scope` · `analytics.export.scope.indexed` |
| 7 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 8 | `analytics.export.field.counting` · `analytics.axis.documents = analytics.measure.documents` |
| 9 | `analytics.export.field.values` · `analytics.normalize.percent = analytics.axis.percentOfDocuments` |
| 10 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 12 | `analytics.export.preamble.method` |
| 13 | `analytics.export.caveat.dating.v2` |
| 14 | `analytics.export.caveat.corpus %@` |
| 15 | `analytics.export.caveat.values %@` |
| 16 | `provenance.method.frusText` |
| 18 | `analytics.export.attribution` |

## 3. A working corpus, by month

“Berlin” by month, scoped to the working corpus “Berlin and the Soviet Union, 1961–1963”.

### The figure and the CSV

#### The figure's plate

> “Berlin” — by Month

¶1 · title · `analytics.chart.month.heading %@`

> Berlin and the Soviet Union, 1961–1963 · 1861–1992 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `analytics.export.credit %@`

> The figure counts the documents that contain “Berlin” in the 3 volumes this device has indexed. A term counts in every form FRUS Explorer’s search matches, such as a plural. The line’s height is the number of those documents dated in each month.

¶3 · caveat · `analytics.plate.corpus.counts.documents %@ %@` · `analytics.plate.volumes.device %@` · `analytics.plate.corpus.forms` · `analytics.plate.corpus.line.one.documents %@`

> Each document sits at the date its editors gave it, or at the first day of a range. A document with no date is left out.

¶4 · caveat · `analytics.plate.corpus.dated` · `analytics.plate.corpus.undated.left`

> This figure only counts the documents in “Berlin and the Soviet Union, 1961–1963.”

¶5 · caveat · `analytics.plate.corpus.scope %@`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶6 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶7 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: “Berlin” — by Month
# Term(s): Berlin
# Grouped by: By Month
# Scope: Berlin and the Soviet Union, 1961–1963
# Year range: 1861–1992
# Counting: Documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Dating: each document sits at the editor-annotated date; where that date is a range, at the range’s first day (about 5% of the series’ documents and pages). Every stored date is a full day, so nothing is dropped for want of a month or a day. A page with no stored date, most often a chapter’s opening page or front matter, counts in the first year its volume covers on the By Year and By Decade charts, in both the counts and the % denominator; the By Month and By Day charts leave it out.
# Corpus: counts cover only the 3 volumes indexed on this device, not the entire FRUS series.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `analytics.chart.month.heading %@` |
| 4 | `analytics.export.field.terms` |
| 5 | `analytics.export.field.groupedBy` · `analytics.axis.byMonth` |
| 6 | `analytics.export.field.scope` |
| 7 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 8 | `analytics.export.field.counting` · `analytics.axis.documents = analytics.measure.documents` |
| 9 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 11 | `analytics.export.preamble.method` |
| 12 | `analytics.export.caveat.dating.v2` |
| 13 | `analytics.export.caveat.corpus %@` |
| 14 | `provenance.method.frusText` |
| 16 | `analytics.export.attribution` |

## 4. A working corpus, by volume

“Berlin” by volume, scoped to the working corpus “Berlin and the Soviet Union, 1961–1963”. This axis exports a CSV and no figure.

### The CSV

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: “Berlin” — by Volume
# Term(s): Berlin
# Grouped by: By Volume
# Scope: Berlin and the Soviet Union, 1961–1963
# Year range: not applied, since this breakdown covers every year
# Counting: Documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Dating: each document sits at the editor-annotated date; where that date is a range, at the range’s first day (about 5% of the series’ documents and pages). Every stored date is a full day, so nothing is dropped for want of a month or a day. A page with no stored date, most often a chapter’s opening page or front matter, counts in the first year its volume covers on the By Year and By Decade charts, in both the counts and the % denominator; the By Month and By Day charts leave it out.
# Corpus: counts cover only the 3 volumes indexed on this device, not the entire FRUS series.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `analytics.chart.volume.heading %@` |
| 4 | `analytics.export.field.terms` |
| 5 | `analytics.export.field.groupedBy` · `analytics.axis.byVolume` |
| 6 | `analytics.export.field.scope` |
| 7 | `analytics.export.field.yearRange` · `analytics.export.range.notApplied` |
| 8 | `analytics.export.field.counting` · `analytics.axis.documents = analytics.measure.documents` |
| 9 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 11 | `analytics.export.preamble.method` |
| 12 | `analytics.export.caveat.dating.v2` |
| 13 | `analytics.export.caveat.corpus %@` |
| 14 | `provenance.method.frusText` |
| 16 | `analytics.export.attribution` |
