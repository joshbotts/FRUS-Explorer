# Proof: About the Series

<!-- Written by ExportProofTests (FRUSExplorerTests/FRUSCoreKit/ExportProofTests.swift). Do not edit it by hand: change the app's text, then run `swift test --filter ExportProofTests`, which rewrites it. -->

What a reader gets from the four dashboards of About the Series: each chart's figure and CSV. In each situation the first chart of a dashboard is written in full, and its other charts by what differs.

Read from the bundled files: manifest.json (553 volumes), source-provenance-index.json (generated 2026-10-10), administration-profiles-index.json (generated 2026-12-05) and document-subject-index.json.

Taken as given: FRUS Explorer read the live listing of published volumes on the day of the export, when it named the 553 volumes this version offers.

Every export here was taken under one fixed host: FRUS Explorer 1.1, in English (United States), on 5 December 2026 at 12:00 UTC. A date's no-break spaces are written as spaces. Under each paragraph are its number (¶), what it is on the plate, and the keys of the strings it was built from, in order; a string of one short word, such as a count's noun, is named only where it stands alone.

## 1. The whole series

No scope, and each dashboard's own year range, as it opens.

### Production and timeliness: Publication lag over time

#### The figure's plate

> Publication lag over time

¶1 · title · `series.chart.lag.title`

> Whole corpus · 1861–2026 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.scope.wholeCorpus` · `analytics.export.range %lld %lld` · `analytics.export.credit %@`

> Dating: no document date is read. A volume sits at its print year, taken from the publication-date in its TEI header. Its publication lag is that print year minus the last year of the coverage range in the same header. Neither figure is derived from the dates of the volume’s own documents.

¶3 · caveat · `series.export.dating.production`

> Corpus: these figures come from the whole FRUS series as checked online on December 5, 2026, all 553 published volumes. They do not depend on which volumes you have indexed on this device, and they are available before you download anything.

¶4 · caveat · `series.export.caveat.corpus.checked.many %@ %@`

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
# Figure: Publication lag over time
# Grouped by: By print year, lag in years
# Scope: Whole corpus
# Year range: 1861–2026
# Counting: Volumes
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
| 3 | `analytics.export.field.figure` · `series.chart.lag.title` |
| 4 | `analytics.export.field.groupedBy` · `series.export.axis.lag` |
| 5 | `analytics.export.field.scope` · `analytics.export.scope.wholeCorpus` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `series.chart.peryear.y = series.geography.countries.x = series.geography.totals.y = series.export.unit.volumes` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 13 | `analytics.export.attribution` |

### Production and timeliness: Volumes published per year

Everything else is as above. What differs:

> Volumes published per year

¶1 on its plate · `series.chart.peryear.title`

Its plate does not print: “Publication lag over time”

```text
# Figure: Volumes published per year
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.chart.peryear.title`

```text
# Grouped by: By print year
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.perYear`

Its CSV does not print: `# Figure: Publication lag over time`

Its CSV does not print: `# Grouped by: By print year, lag in years`

### Production and timeliness: Cumulative volumes published

Everything else is as above. What differs:

> Cumulative volumes published

¶1 on its plate · `series.chart.cumulative.title`

Its plate does not print: “Publication lag over time”

```text
# Figure: Cumulative volumes published
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.chart.cumulative.title`

```text
# Grouped by: By print year, running total
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.cumulative`

Its CSV does not print: `# Figure: Publication lag over time`

Its CSV does not print: `# Grouped by: By print year, lag in years`

### Production and timeliness: Publication lag over time, on a device that could not check online

The same chart on a device that has not read the live listing of published volumes since it launched: offline, or every read failed. Geography's corpus line moves the same way.

Everything else is as above. What differs:

> Corpus: these figures come from all 553 volumes this version of FRUS Explorer offers. FRUS Explorer could not check online for volumes published since this version. They do not depend on which volumes you have indexed on this device, and they are available before you download anything.

¶4 on its plate · `series.export.caveat.corpus.offered.many %@`

Its plate does not print: “Corpus: these figures come from the whole FRUS series as checked online on December 5, 2026, all 553 published volumes. They do not depend on which volumes you have indexed on this device, and they are available before you download anything.”

```text
# Corpus: these figures come from all 553 volumes this version of FRUS Explorer offers. FRUS Explorer could not check online for volumes published since this version. They do not depend on which volumes you have indexed on this device, and they are available before you download anything.
```

Line 12 of its CSV · `series.export.caveat.corpus.offered.many %@`

Its CSV does not print: `# Corpus: these figures come from the whole FRUS series as checked online on December 5, 2026, all 553 published volumes. They do not depend on which volumes you have indexed on this device, and they are available before you download anything.`

### Geography: Regional emphasis over time

#### The figure's plate

> Regional emphasis over time

¶1 · title · `series.geography.trend.title`

> Whole corpus · 1861–1993 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.scope.wholeCorpus` · `analytics.export.range %lld %lld` · `analytics.export.credit %@`

> Dating: no document date is read. A volume is placed by the coverage range declared in its TEI header. Its regions come from the volume’s own subject tags. So these figures count volumes concerned with a region, not documents about it.

¶3 · caveat · `series.export.dating.geography`

> Corpus: these figures come from the whole FRUS series as checked online on December 5, 2026, all 553 published volumes. They do not depend on which volumes you have indexed on this device, and they are available before you download anything.

¶4 · caveat · `series.export.caveat.corpus.checked.many %@ %@`

> Read from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value was parsed out of printed prose, this app did the reading.

¶5 · caveat · `provenance.method.frusText`

> Produced by joining the FRUS volumes to the Office of the Historian's subject taxonomy. The join is this app's; a record it could not match is absent rather than wrong.

¶6 · caveat · `provenance.method.joined %@` · `provenance.partner.ohSubjects`

> Foreign Relations of the United States, published by the Office of the Historian, U.S. Department of State. Public domain.

¶7 · credit · `analytics.export.plateAttribution`

> The underlying numbers are available as a CSV export from FRUS Explorer, with the full method statement.

¶8 · data pointer · `analytics.export.figure.seeData`

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Regional emphasis over time
# Grouped by: By coverage decade, share of volumes
# Scope: Whole corpus
# Year range: 1861–1993
# Counting: Volumes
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
| 3 | `analytics.export.field.figure` · `series.geography.trend.title` |
| 4 | `analytics.export.field.groupedBy` · `series.export.axis.regionTrend` |
| 5 | `analytics.export.field.scope` · `analytics.export.scope.wholeCorpus` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `series.chart.peryear.y = series.geography.countries.x = series.geography.totals.y = series.export.unit.volumes` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 13 | `analytics.export.attribution` |

### Geography: Overall regional emphasis

Everything else is as above. What differs:

> Overall regional emphasis

¶1 on its plate · `series.geography.totals.title`

> Whole corpus · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 on its plate · `analytics.export.scope.wholeCorpus` · `analytics.export.credit %@`

Its plate does not print: “Regional emphasis over time”

Its plate does not print: “Whole corpus · 1861–1993 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM”

```text
# Figure: Overall regional emphasis
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.geography.totals.title`

```text
# Grouped by: By region, across the whole span
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.regionTotals`

Its CSV does not print: `# Figure: Regional emphasis over time`

Its CSV does not print: `# Grouped by: By coverage decade, share of volumes`

Its CSV does not print: `# Year range: 1861–1993`

### Geography: Most-covered countries

Everything else is as above. What differs:

> Most-covered countries

¶1 on its plate · `series.geography.countries.title`

> Whole corpus · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 on its plate · `analytics.export.scope.wholeCorpus` · `analytics.export.credit %@`

Its plate does not print: “Regional emphasis over time”

Its plate does not print: “Whole corpus · 1861–1993 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM”

```text
# Figure: Most-covered countries
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.geography.countries.title`

```text
# Grouped by: By country, volumes tagged
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.topCountries`

Its CSV does not print: `# Figure: Regional emphasis over time`

Its CSV does not print: `# Grouped by: By coverage decade, share of volumes`

Its CSV does not print: `# Year range: 1861–1993`

### Source provenance: Archival provenance over time

#### The figure's plate

> Archival provenance over time

¶1 · title · `series.provenance.trend.title`

> Whole corpus · 1861–1993 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.scope.wholeCorpus` · `analytics.export.range %lld %lld` · `analytics.export.credit %@`

> Dating: no document date is read. Each source note sits in the coverage decade of the volume that printed it, taken from that volume’s declared date range. The trend starts around 1900. Earlier volumes are published correspondence and carry no archival source notes.

¶3 · caveat · `series.export.dating.provenance`

> Corpus: these figures come from the source notes of the whole published FRUS series, as counted on October 10, 2026: 523 volumes carry them. That count ships with FRUS Explorer, so the figures do not depend on which volumes you have indexed on this device, and they are available before you download anything.

¶4 · caveat · `series.export.caveat.corpus.sourceNotes.many %@ %@`

> Unit: 269288 parsed source notes. A source note is the citation naming where a document’s archival original was found. “Other / Unclassified” means a citation the parser could not classify, not a missing note.

¶5 · caveat · `series.export.caveat.provenanceNotes %lld`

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
# Figure: Archival provenance over time
# Grouped by: By coverage decade, share of source notes
# Scope: Whole corpus
# Year range: 1861–1993
# Counting: Source notes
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
| 3 | `analytics.export.field.figure` · `series.provenance.trend.title` |
| 4 | `analytics.export.field.groupedBy` · `series.export.axis.provenanceMix` |
| 5 | `analytics.export.field.scope` · `analytics.export.scope.wholeCorpus` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `series.provenance.composition.y = series.provenance.density.y = series.export.unit.notes` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 13 | `analytics.export.attribution` |

### Source provenance: Overall provenance composition

Everything else is as above. What differs:

> Overall provenance composition

¶1 on its plate · `series.provenance.composition.title`

> Whole corpus · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 on its plate · `analytics.export.scope.wholeCorpus` · `analytics.export.credit %@`

Its plate does not print: “Archival provenance over time”

Its plate does not print: “Whole corpus · 1861–1993 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM”

```text
# Figure: Overall provenance composition
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.provenance.composition.title`

```text
# Grouped by: By provenance, across the whole span
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.composition`

Its CSV does not print: `# Figure: Archival provenance over time`

Its CSV does not print: `# Grouped by: By coverage decade, share of source notes`

Its CSV does not print: `# Year range: 1861–1993`

### Source provenance: The documentary base by decade

Everything else is as above. What differs:

> The documentary base by decade

¶1 on its plate · `series.provenance.density.title`

Its plate does not print: “Archival provenance over time”

```text
# Figure: The documentary base by decade
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.provenance.density.title`

```text
# Grouped by: By coverage decade, source notes
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.density`

Its CSV does not print: `# Figure: Archival provenance over time`

Its CSV does not print: `# Grouped by: By coverage decade, share of source notes`

### Administrations: Documents per administration

#### The figure's plate

> Documents per administration

¶1 · title · `series.admin.docs.title`

> Whole corpus · 1861–2026 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.scope.wholeCorpus` · `analytics.export.range %lld %lld` · `analytics.export.credit %@`

> Dating: each document is placed by its own editorial date bounds, the frus:doc-dateTime-min and -max attributes on the document element. Those attributes are instants normalised to −05:00, so where the document’s own dateline names the same instant its day is taken from the dateline instead — otherwise the day at −05:00 stands. There is no fallback to the volume’s start year. An undated document is attributed to no administration and drops out.

¶3 · caveat · `series.export.dating.administration.v2`

> Corpus: these figures come from the documents of the whole published FRUS series, 553 volumes, as counted on December 5, 2026. That count ships with FRUS Explorer, so the figures do not depend on which volumes you have indexed on this device, and they are available before you download anything.

¶4 · caveat · `series.export.caveat.corpus.documents %@ %@`

> Year range: this selects which administrations appear, by whether the president’s term overlaps the range. It does not re-count documents. An administration shown here carries its full count even when only part of its term falls inside the range.

¶5 · caveat · `series.export.caveat.adminYears`

> Attribution: a document counts toward every administration its date range overlaps. The counts therefore overlap each other and add up to more than the whole series. A term ends on the day the next president takes office. A document dated on a succession day therefore belongs to the incoming president. These counts measure whose foreign policy the documents cover, not when the volumes were published.

¶6 · caveat · `series.export.caveat.adminOverlap`

> Editorial notes: excluded. Editorial-note documents carry a span of dates rather than a single date; excluding them also withholds a volume whose only tie to an administration is such a note.

¶7 · caveat · `series.export.caveat.adminNotes.v2 %@`

> Read from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value was parsed out of printed prose, this app did the reading.

¶8 · caveat · `provenance.method.frusText`

> Foreign Relations of the United States, published by the Office of the Historian, U.S. Department of State. Public domain.

¶9 · credit · `analytics.export.plateAttribution`

> The underlying numbers are available as a CSV export from FRUS Explorer, with the full method statement.

¶10 · data pointer · `analytics.export.figure.seeData`

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Documents per administration
# Grouped by: By administration, documents
# Scope: Whole corpus
# Year range: 1861–2026
# Counting: Documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# [the figure's ¶3–¶8, word for word]
#
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `series.admin.docs.title` |
| 4 | `analytics.export.field.groupedBy` · `series.export.axis.adminDocuments` |
| 5 | `analytics.export.field.scope` · `analytics.export.scope.wholeCorpus` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `series.admin.docs.y = series.export.unit.documents` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 13 | `analytics.export.attribution` |

### Administrations: Volumes per administration-year

Everything else is as above. What differs:

> Volumes per administration-year

¶1 on its plate · `series.admin.perYear.title`

Its plate does not print: “Documents per administration”

```text
# Figure: Volumes per administration-year
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.admin.perYear.title`

```text
# Grouped by: By administration, volumes per term-year
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.adminPerYear`

Its CSV does not print: `# Figure: Documents per administration`

Its CSV does not print: `# Grouped by: By administration, documents`

## 2. A subseries and its years

Scoped to the 1961-63 subseries (27 volumes), the Kennedy administration's, with each year range narrowed to 1961–1963.

### Production and timeliness: Publication lag over time

#### The figure's plate

> Publication lag over time

¶1 · title · `series.chart.lag.title`

> 1961-63 · 1961–1963 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `analytics.export.credit %@`

> Dating: no document date is read. A volume sits at its print year, taken from the publication-date in its TEI header. Its publication lag is that print year minus the last year of the coverage range in the same header. Neither figure is derived from the dates of the volume’s own documents.

¶3 · caveat · `series.export.dating.production`

> Corpus: these figures come from the whole FRUS series as checked online on December 5, 2026, all 553 published volumes. They do not depend on which volumes you have indexed on this device, and they are available before you download anything.

¶4 · caveat · `series.export.caveat.corpus.checked.many %@ %@`

> Scoped to 1961-63 — every figure below is recomputed from that subset’s volumes alone and is not comparable with a whole-series export.

¶5 · caveat · `series.export.caveat.scope %@`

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
# Figure: Publication lag over time
# Grouped by: By print year, lag in years
# Scope: 1961-63
# Year range: 1961–1963
# Counting: Volumes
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
| 3 | `analytics.export.field.figure` · `series.chart.lag.title` |
| 4 | `analytics.export.field.groupedBy` · `series.export.axis.lag` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `series.chart.peryear.y = series.geography.countries.x = series.geography.totals.y = series.export.unit.volumes` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 13 | `analytics.export.attribution` |

### Production and timeliness: Volumes published per year

Everything else is as above. What differs:

> Volumes published per year

¶1 on its plate · `series.chart.peryear.title`

Its plate does not print: “Publication lag over time”

```text
# Figure: Volumes published per year
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.chart.peryear.title`

```text
# Grouped by: By print year
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.perYear`

Its CSV does not print: `# Figure: Publication lag over time`

Its CSV does not print: `# Grouped by: By print year, lag in years`

### Production and timeliness: Cumulative volumes published

Everything else is as above. What differs:

> Cumulative volumes published

¶1 on its plate · `series.chart.cumulative.title`

Its plate does not print: “Publication lag over time”

```text
# Figure: Cumulative volumes published
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.chart.cumulative.title`

```text
# Grouped by: By print year, running total
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.cumulative`

Its CSV does not print: `# Figure: Publication lag over time`

Its CSV does not print: `# Grouped by: By print year, lag in years`

### Geography: Regional emphasis over time

#### The figure's plate

> Regional emphasis over time

¶1 · title · `series.geography.trend.title`

> 1961-63 · 1961–1963 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `analytics.export.credit %@`

> Dating: no document date is read. A volume is placed by the coverage range declared in its TEI header. Its regions come from the volume’s own subject tags. So these figures count volumes concerned with a region, not documents about it.

¶3 · caveat · `series.export.dating.geography`

> Corpus: these figures come from the whole FRUS series as checked online on December 5, 2026, all 553 published volumes. They do not depend on which volumes you have indexed on this device, and they are available before you download anything.

¶4 · caveat · `series.export.caveat.corpus.checked.many %@ %@`

> Scoped to 1961-63 — every figure below is recomputed from that subset’s volumes alone and is not comparable with a whole-series export.

¶5 · caveat · `series.export.caveat.scope %@`

> Read from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value was parsed out of printed prose, this app did the reading.

¶6 · caveat · `provenance.method.frusText`

> Produced by joining the FRUS volumes to the Office of the Historian's subject taxonomy. The join is this app's; a record it could not match is absent rather than wrong.

¶7 · caveat · `provenance.method.joined %@` · `provenance.partner.ohSubjects`

> Foreign Relations of the United States, published by the Office of the Historian, U.S. Department of State. Public domain.

¶8 · credit · `analytics.export.plateAttribution`

> The underlying numbers are available as a CSV export from FRUS Explorer, with the full method statement.

¶9 · data pointer · `analytics.export.figure.seeData`

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Regional emphasis over time
# Grouped by: By coverage decade, share of volumes
# Scope: 1961-63
# Year range: 1961–1963
# Counting: Volumes
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# [the figure's ¶3–¶7, word for word]
#
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `series.geography.trend.title` |
| 4 | `analytics.export.field.groupedBy` · `series.export.axis.regionTrend` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `series.chart.peryear.y = series.geography.countries.x = series.geography.totals.y = series.export.unit.volumes` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 13 | `analytics.export.attribution` |

### Geography: Overall regional emphasis

Everything else is as above. What differs:

> Overall regional emphasis

¶1 on its plate · `series.geography.totals.title`

> 1961-63 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 on its plate · `analytics.export.credit %@`

Its plate does not print: “Regional emphasis over time”

Its plate does not print: “1961-63 · 1961–1963 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM”

```text
# Figure: Overall regional emphasis
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.geography.totals.title`

```text
# Grouped by: By region, across the whole span
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.regionTotals`

Its CSV does not print: `# Figure: Regional emphasis over time`

Its CSV does not print: `# Grouped by: By coverage decade, share of volumes`

Its CSV does not print: `# Year range: 1961–1963`

### Geography: Most-covered countries

Everything else is as above. What differs:

> Most-covered countries

¶1 on its plate · `series.geography.countries.title`

> 1961-63 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 on its plate · `analytics.export.credit %@`

Its plate does not print: “Regional emphasis over time”

Its plate does not print: “1961-63 · 1961–1963 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM”

```text
# Figure: Most-covered countries
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.geography.countries.title`

```text
# Grouped by: By country, volumes tagged
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.topCountries`

Its CSV does not print: `# Figure: Regional emphasis over time`

Its CSV does not print: `# Grouped by: By coverage decade, share of volumes`

Its CSV does not print: `# Year range: 1961–1963`

### Source provenance: Archival provenance over time

#### The figure's plate

> Archival provenance over time

¶1 · title · `series.provenance.trend.title`

> 1961-63 · 1961–1963 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `analytics.export.credit %@`

> Dating: no document date is read. Each source note sits in the coverage decade of the volume that printed it, taken from that volume’s declared date range. The trend starts around 1900. Earlier volumes are published correspondence and carry no archival source notes.

¶3 · caveat · `series.export.dating.provenance`

> Corpus: these figures come from the source notes of the whole published FRUS series, as counted on October 10, 2026: 523 volumes carry them. That count ships with FRUS Explorer, so the figures do not depend on which volumes you have indexed on this device, and they are available before you download anything.

¶4 · caveat · `series.export.caveat.corpus.sourceNotes.many %@ %@`

> Scoped to 1961-63 — every figure below is recomputed from that subset’s volumes alone and is not comparable with a whole-series export.

¶5 · caveat · `series.export.caveat.scope %@`

> Unit: 9941 parsed source notes. A source note is the citation naming where a document’s archival original was found. “Other / Unclassified” means a citation the parser could not classify, not a missing note.

¶6 · caveat · `series.export.caveat.provenanceNotes %lld`

> Read from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value was parsed out of printed prose, this app did the reading.

¶7 · caveat · `provenance.method.frusText`

> Foreign Relations of the United States, published by the Office of the Historian, U.S. Department of State. Public domain.

¶8 · credit · `analytics.export.plateAttribution`

> The underlying numbers are available as a CSV export from FRUS Explorer, with the full method statement.

¶9 · data pointer · `analytics.export.figure.seeData`

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Archival provenance over time
# Grouped by: By coverage decade, share of source notes
# Scope: 1961-63
# Year range: 1961–1963
# Counting: Source notes
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# [the figure's ¶3–¶7, word for word]
#
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `series.provenance.trend.title` |
| 4 | `analytics.export.field.groupedBy` · `series.export.axis.provenanceMix` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `series.provenance.composition.y = series.provenance.density.y = series.export.unit.notes` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 13 | `analytics.export.attribution` |

### Source provenance: Overall provenance composition

Everything else is as above. What differs:

> Overall provenance composition

¶1 on its plate · `series.provenance.composition.title`

> 1961-63 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 on its plate · `analytics.export.credit %@`

Its plate does not print: “Archival provenance over time”

Its plate does not print: “1961-63 · 1961–1963 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM”

```text
# Figure: Overall provenance composition
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.provenance.composition.title`

```text
# Grouped by: By provenance, across the whole span
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.composition`

Its CSV does not print: `# Figure: Archival provenance over time`

Its CSV does not print: `# Grouped by: By coverage decade, share of source notes`

Its CSV does not print: `# Year range: 1961–1963`

### Source provenance: The documentary base by decade

Everything else is as above. What differs:

> The documentary base by decade

¶1 on its plate · `series.provenance.density.title`

Its plate does not print: “Archival provenance over time”

```text
# Figure: The documentary base by decade
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.provenance.density.title`

```text
# Grouped by: By coverage decade, source notes
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.density`

Its CSV does not print: `# Figure: Archival provenance over time`

Its CSV does not print: `# Grouped by: By coverage decade, share of source notes`

### Administrations: Documents per administration

#### The figure's plate

> Documents per administration

¶1 · title · `series.admin.docs.title`

> 1961-63 · 1961–1963 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `analytics.export.credit %@`

> Dating: each document is placed by its own editorial date bounds, the frus:doc-dateTime-min and -max attributes on the document element. Those attributes are instants normalised to −05:00, so where the document’s own dateline names the same instant its day is taken from the dateline instead — otherwise the day at −05:00 stands. There is no fallback to the volume’s start year. An undated document is attributed to no administration and drops out.

¶3 · caveat · `series.export.dating.administration.v2`

> Corpus: these figures come from the documents of the whole published FRUS series, 553 volumes, as counted on December 5, 2026. That count ships with FRUS Explorer, so the figures do not depend on which volumes you have indexed on this device, and they are available before you download anything.

¶4 · caveat · `series.export.caveat.corpus.documents %@ %@`

> Scoped to 1961-63 — every figure below is recomputed from that subset’s volumes alone and is not comparable with a whole-series export.

¶5 · caveat · `series.export.caveat.scope %@`

> Year range: this selects which administrations appear, by whether the president’s term overlaps the range. It does not re-count documents. An administration shown here carries its full count even when only part of its term falls inside the range.

¶6 · caveat · `series.export.caveat.adminYears`

> Attribution: a document counts toward every administration its date range overlaps. The counts therefore overlap each other and add up to more than the whole series. A term ends on the day the next president takes office. A document dated on a succession day therefore belongs to the incoming president. These counts measure whose foreign policy the documents cover, not when the volumes were published.

¶7 · caveat · `series.export.caveat.adminOverlap`

> Editorial notes: excluded. Editorial-note documents carry a span of dates rather than a single date; excluding them also withholds a volume whose only tie to an administration is such a note.

¶8 · caveat · `series.export.caveat.adminNotes.v2 %@`

> Read from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value was parsed out of printed prose, this app did the reading.

¶9 · caveat · `provenance.method.frusText`

> Foreign Relations of the United States, published by the Office of the Historian, U.S. Department of State. Public domain.

¶10 · credit · `analytics.export.plateAttribution`

> The underlying numbers are available as a CSV export from FRUS Explorer, with the full method statement.

¶11 · data pointer · `analytics.export.figure.seeData`

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Documents per administration
# Grouped by: By administration, documents
# Scope: 1961-63
# Year range: 1961–1963
# Counting: Documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# [the figure's ¶3–¶9, word for word]
#
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `series.admin.docs.title` |
| 4 | `analytics.export.field.groupedBy` · `series.export.axis.adminDocuments` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `series.admin.docs.y = series.export.unit.documents` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 13 | `analytics.export.attribution` |

### Administrations: Volumes per administration-year

Everything else is as above. What differs:

> Volumes per administration-year

¶1 on its plate · `series.admin.perYear.title`

Its plate does not print: “Documents per administration”

```text
# Figure: Volumes per administration-year
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.admin.perYear.title`

```text
# Grouped by: By administration, volumes per term-year
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.adminPerYear`

Its CSV does not print: `# Figure: Documents per administration`

Its CSV does not print: `# Grouped by: By administration, documents`

## 3. A subject

Scoped By Subject to Arms Control and Disarmament ▸ Nuclear Weapons (327 volumes), from the bundled document subject index, with each dashboard's own year range.

### Production and timeliness: Publication lag over time

#### The figure's plate

> Publication lag over time

¶1 · title · `series.chart.lag.title`

> Arms Control and Disarmament · Nuclear Weapons · 1861–2026 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `analytics.export.credit %@`

> Dating: no document date is read. A volume sits at its print year, taken from the publication-date in its TEI header. Its publication lag is that print year minus the last year of the coverage range in the same header. Neither figure is derived from the dates of the volume’s own documents.

¶3 · caveat · `series.export.dating.production`

> Corpus: these figures come from the whole FRUS series as checked online on December 5, 2026, all 553 published volumes. They do not depend on which volumes you have indexed on this device, and they are available before you download anything.

¶4 · caveat · `series.export.caveat.corpus.checked.many %@ %@`

> Scoped to Arms Control and Disarmament · Nuclear Weapons — every figure below is recomputed from that subset’s volumes alone and is not comparable with a whole-series export.

¶5 · caveat · `series.export.caveat.scope %@`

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
# Figure: Publication lag over time
# Grouped by: By print year, lag in years
# Scope: Arms Control and Disarmament · Nuclear Weapons
# Year range: 1861–2026
# Counting: Volumes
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
| 3 | `analytics.export.field.figure` · `series.chart.lag.title` |
| 4 | `analytics.export.field.groupedBy` · `series.export.axis.lag` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `series.chart.peryear.y = series.geography.countries.x = series.geography.totals.y = series.export.unit.volumes` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 13 | `analytics.export.attribution` |

### Production and timeliness: Volumes published per year

Everything else is as above. What differs:

> Volumes published per year

¶1 on its plate · `series.chart.peryear.title`

Its plate does not print: “Publication lag over time”

```text
# Figure: Volumes published per year
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.chart.peryear.title`

```text
# Grouped by: By print year
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.perYear`

Its CSV does not print: `# Figure: Publication lag over time`

Its CSV does not print: `# Grouped by: By print year, lag in years`

### Production and timeliness: Cumulative volumes published

Everything else is as above. What differs:

> Cumulative volumes published

¶1 on its plate · `series.chart.cumulative.title`

Its plate does not print: “Publication lag over time”

```text
# Figure: Cumulative volumes published
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.chart.cumulative.title`

```text
# Grouped by: By print year, running total
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.cumulative`

Its CSV does not print: `# Figure: Publication lag over time`

Its CSV does not print: `# Grouped by: By print year, lag in years`

### Geography: Regional emphasis over time

#### The figure's plate

> Regional emphasis over time

¶1 · title · `series.geography.trend.title`

> Arms Control and Disarmament · Nuclear Weapons · 1861–1993 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `analytics.export.credit %@`

> Dating: no document date is read. A volume is placed by the coverage range declared in its TEI header. Its regions come from the volume’s own subject tags. So these figures count volumes concerned with a region, not documents about it.

¶3 · caveat · `series.export.dating.geography`

> Corpus: these figures come from the whole FRUS series as checked online on December 5, 2026, all 553 published volumes. They do not depend on which volumes you have indexed on this device, and they are available before you download anything.

¶4 · caveat · `series.export.caveat.corpus.checked.many %@ %@`

> Scoped to Arms Control and Disarmament · Nuclear Weapons — every figure below is recomputed from that subset’s volumes alone and is not comparable with a whole-series export.

¶5 · caveat · `series.export.caveat.scope %@`

> Read from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value was parsed out of printed prose, this app did the reading.

¶6 · caveat · `provenance.method.frusText`

> Produced by joining the FRUS volumes to the Office of the Historian's subject taxonomy. The join is this app's; a record it could not match is absent rather than wrong.

¶7 · caveat · `provenance.method.joined %@` · `provenance.partner.ohSubjects`

> Foreign Relations of the United States, published by the Office of the Historian, U.S. Department of State. Public domain.

¶8 · credit · `analytics.export.plateAttribution`

> The underlying numbers are available as a CSV export from FRUS Explorer, with the full method statement.

¶9 · data pointer · `analytics.export.figure.seeData`

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Regional emphasis over time
# Grouped by: By coverage decade, share of volumes
# Scope: Arms Control and Disarmament · Nuclear Weapons
# Year range: 1861–1993
# Counting: Volumes
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# [the figure's ¶3–¶7, word for word]
#
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `series.geography.trend.title` |
| 4 | `analytics.export.field.groupedBy` · `series.export.axis.regionTrend` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `series.chart.peryear.y = series.geography.countries.x = series.geography.totals.y = series.export.unit.volumes` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 13 | `analytics.export.attribution` |

### Geography: Overall regional emphasis

Everything else is as above. What differs:

> Overall regional emphasis

¶1 on its plate · `series.geography.totals.title`

> Arms Control and Disarmament · Nuclear Weapons · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 on its plate · `analytics.export.credit %@`

Its plate does not print: “Regional emphasis over time”

Its plate does not print: “Arms Control and Disarmament · Nuclear Weapons · 1861–1993 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM”

```text
# Figure: Overall regional emphasis
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.geography.totals.title`

```text
# Grouped by: By region, across the whole span
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.regionTotals`

Its CSV does not print: `# Figure: Regional emphasis over time`

Its CSV does not print: `# Grouped by: By coverage decade, share of volumes`

Its CSV does not print: `# Year range: 1861–1993`

### Geography: Most-covered countries

Everything else is as above. What differs:

> Most-covered countries

¶1 on its plate · `series.geography.countries.title`

> Arms Control and Disarmament · Nuclear Weapons · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 on its plate · `analytics.export.credit %@`

Its plate does not print: “Regional emphasis over time”

Its plate does not print: “Arms Control and Disarmament · Nuclear Weapons · 1861–1993 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM”

```text
# Figure: Most-covered countries
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.geography.countries.title`

```text
# Grouped by: By country, volumes tagged
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.topCountries`

Its CSV does not print: `# Figure: Regional emphasis over time`

Its CSV does not print: `# Grouped by: By coverage decade, share of volumes`

Its CSV does not print: `# Year range: 1861–1993`

### Source provenance: Archival provenance over time

#### The figure's plate

> Archival provenance over time

¶1 · title · `series.provenance.trend.title`

> Arms Control and Disarmament · Nuclear Weapons · 1861–1993 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `analytics.export.credit %@`

> Dating: no document date is read. Each source note sits in the coverage decade of the volume that printed it, taken from that volume’s declared date range. The trend starts around 1900. Earlier volumes are published correspondence and carry no archival source notes.

¶3 · caveat · `series.export.dating.provenance`

> Corpus: these figures come from the source notes of the whole published FRUS series, as counted on October 10, 2026: 523 volumes carry them. That count ships with FRUS Explorer, so the figures do not depend on which volumes you have indexed on this device, and they are available before you download anything.

¶4 · caveat · `series.export.caveat.corpus.sourceNotes.many %@ %@`

> Scoped to Arms Control and Disarmament · Nuclear Weapons — every figure below is recomputed from that subset’s volumes alone and is not comparable with a whole-series export.

¶5 · caveat · `series.export.caveat.scope %@`

> Unit: 145005 parsed source notes. A source note is the citation naming where a document’s archival original was found. “Other / Unclassified” means a citation the parser could not classify, not a missing note.

¶6 · caveat · `series.export.caveat.provenanceNotes %lld`

> Read from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value was parsed out of printed prose, this app did the reading.

¶7 · caveat · `provenance.method.frusText`

> Foreign Relations of the United States, published by the Office of the Historian, U.S. Department of State. Public domain.

¶8 · credit · `analytics.export.plateAttribution`

> The underlying numbers are available as a CSV export from FRUS Explorer, with the full method statement.

¶9 · data pointer · `analytics.export.figure.seeData`

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Archival provenance over time
# Grouped by: By coverage decade, share of source notes
# Scope: Arms Control and Disarmament · Nuclear Weapons
# Year range: 1861–1993
# Counting: Source notes
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# [the figure's ¶3–¶7, word for word]
#
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `series.provenance.trend.title` |
| 4 | `analytics.export.field.groupedBy` · `series.export.axis.provenanceMix` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `series.provenance.composition.y = series.provenance.density.y = series.export.unit.notes` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 13 | `analytics.export.attribution` |

### Source provenance: Overall provenance composition

Everything else is as above. What differs:

> Overall provenance composition

¶1 on its plate · `series.provenance.composition.title`

> Arms Control and Disarmament · Nuclear Weapons · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 on its plate · `analytics.export.credit %@`

Its plate does not print: “Archival provenance over time”

Its plate does not print: “Arms Control and Disarmament · Nuclear Weapons · 1861–1993 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM”

```text
# Figure: Overall provenance composition
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.provenance.composition.title`

```text
# Grouped by: By provenance, across the whole span
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.composition`

Its CSV does not print: `# Figure: Archival provenance over time`

Its CSV does not print: `# Grouped by: By coverage decade, share of source notes`

Its CSV does not print: `# Year range: 1861–1993`

### Source provenance: The documentary base by decade

Everything else is as above. What differs:

> The documentary base by decade

¶1 on its plate · `series.provenance.density.title`

Its plate does not print: “Archival provenance over time”

```text
# Figure: The documentary base by decade
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.provenance.density.title`

```text
# Grouped by: By coverage decade, source notes
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.density`

Its CSV does not print: `# Figure: Archival provenance over time`

Its CSV does not print: `# Grouped by: By coverage decade, share of source notes`

### Administrations: Documents per administration

#### The figure's plate

> Documents per administration

¶1 · title · `series.admin.docs.title`

> Arms Control and Disarmament · Nuclear Weapons · 1861–2026 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `analytics.export.credit %@`

> Dating: each document is placed by its own editorial date bounds, the frus:doc-dateTime-min and -max attributes on the document element. Those attributes are instants normalised to −05:00, so where the document’s own dateline names the same instant its day is taken from the dateline instead — otherwise the day at −05:00 stands. There is no fallback to the volume’s start year. An undated document is attributed to no administration and drops out.

¶3 · caveat · `series.export.dating.administration.v2`

> Corpus: these figures come from the documents of the whole published FRUS series, 553 volumes, as counted on December 5, 2026. That count ships with FRUS Explorer, so the figures do not depend on which volumes you have indexed on this device, and they are available before you download anything.

¶4 · caveat · `series.export.caveat.corpus.documents %@ %@`

> Scoped to Arms Control and Disarmament · Nuclear Weapons — every figure below is recomputed from that subset’s volumes alone and is not comparable with a whole-series export.

¶5 · caveat · `series.export.caveat.scope %@`

> Year range: this selects which administrations appear, by whether the president’s term overlaps the range. It does not re-count documents. An administration shown here carries its full count even when only part of its term falls inside the range.

¶6 · caveat · `series.export.caveat.adminYears`

> Attribution: a document counts toward every administration its date range overlaps. The counts therefore overlap each other and add up to more than the whole series. A term ends on the day the next president takes office. A document dated on a succession day therefore belongs to the incoming president. These counts measure whose foreign policy the documents cover, not when the volumes were published.

¶7 · caveat · `series.export.caveat.adminOverlap`

> Editorial notes: excluded. Editorial-note documents carry a span of dates rather than a single date; excluding them also withholds a volume whose only tie to an administration is such a note.

¶8 · caveat · `series.export.caveat.adminNotes.v2 %@`

> Read from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value was parsed out of printed prose, this app did the reading.

¶9 · caveat · `provenance.method.frusText`

> Foreign Relations of the United States, published by the Office of the Historian, U.S. Department of State. Public domain.

¶10 · credit · `analytics.export.plateAttribution`

> The underlying numbers are available as a CSV export from FRUS Explorer, with the full method statement.

¶11 · data pointer · `analytics.export.figure.seeData`

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Documents per administration
# Grouped by: By administration, documents
# Scope: Arms Control and Disarmament · Nuclear Weapons
# Year range: 1861–2026
# Counting: Documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# [the figure's ¶3–¶9, word for word]
#
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `series.admin.docs.title` |
| 4 | `analytics.export.field.groupedBy` · `series.export.axis.adminDocuments` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `series.admin.docs.y = series.export.unit.documents` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 13 | `analytics.export.attribution` |

### Administrations: Volumes per administration-year

Everything else is as above. What differs:

> Volumes per administration-year

¶1 on its plate · `series.admin.perYear.title`

Its plate does not print: “Documents per administration”

```text
# Figure: Volumes per administration-year
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.admin.perYear.title`

```text
# Grouped by: By administration, volumes per term-year
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.adminPerYear`

Its CSV does not print: `# Figure: Documents per administration`

Its CSV does not print: `# Grouped by: By administration, documents`
