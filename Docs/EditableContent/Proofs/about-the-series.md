# Proof: About the Series

<!-- Written by ExportProofTests (FRUSExplorerTests/FRUSCoreKit/ExportProofTests.swift). Do not edit it by hand: change the app's text, then run `swift test --filter ExportProofTests`, which rewrites it. -->

What a reader gets from the four dashboards of About the Series: each chart's figure and CSV. In each situation the first chart of a dashboard is written in full, and its other charts by what differs.

Read from the bundled files: manifest.json (553 volumes), source-provenance-index.json (generated 2026-12-23), administration-profiles-index.json (generated 2026-12-22), document-subject-index.json and volume-tag-taxonomy.json.

Taken as given: FRUS Explorer read the live listing of published volumes on the day of the export, when it named the 553 volumes this version offers.

Every export here was taken under one fixed host: FRUS Explorer 1.1, in English (United States), on 5 December 2026 at 12:00 UTC. A date's no-break spaces are written as spaces. Under each paragraph are its number (¶), what it is on the plate, and the keys of the strings it was built from, in order; a string of one short word, such as a count's noun, is named only where it stands alone.

## 1. The whole series

No scope, and each dashboard's own year range, as it opens.

### Production and timeliness: Publication lag over time

#### The figure's plate

> Publication lag over time

¶1 · title · `series.chart.lag.title`

> Whole corpus · 1861–2026 · Colored by era · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.scope.wholeCorpus` · `analytics.export.range %lld %lld` · `series.plate.coloring.era` · `analytics.export.credit %@`

> The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. Each point is a volume, placed across by its print year and up by its lag, the years from the last year it covers to printing. Its color marks that year’s era, as the legend shows. The dashed line is the timeliness target in force at the time: 15 years under Kennedy’s 1961 directive, 20 under Nixon’s 1972 directive, and 30 under Reagan’s 1985 directive.

¶3 · caveat · `series.plate.covers.checked %@ %@` · `series.plate.lag.points` · `series.plate.lag.color` · `series.plate.lag.target`

> FRUS Explorer takes the print year from a volume’s publication details. The last year it covers is the last one in its title, or its last document’s year where that is earlier.

¶4 · caveat · `series.plate.lag.years`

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
# Figure: Publication lag over time
# Grouped by: By print year, lag in years
# Scope: Whole corpus
# Year range: 1861–2026
# Counting: Volumes
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Dating: a volume sits at its print year, from the publication details in its source file. Its lag is that print year minus the last year it covers, which is the last one in its title, or its last document’s year where that is earlier. A volume whose title gives no year takes the year in its subseries’ name.
# Corpus: these figures come from the whole FRUS series as checked online on December 5, 2026, all 553 published volumes. They do not depend on which volumes you have indexed on this device, and they are available before you download anything.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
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
| 11 | `series.export.dating.production` |
| 12 | `series.export.caveat.corpus.checked.many %@ %@` |
| 13 | `provenance.method.frusText` |
| 15 | `analytics.export.attribution` |

### Production and timeliness: Volumes published per year

Everything else is as above. What differs:

> Volumes published per year

¶1 on its plate · `series.chart.peryear.title`

> The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. Each bar’s height is the number of volumes printed in its year. Its color marks the era that year falls in, as the legend shows.

¶3 on its plate · `series.plate.covers.checked %@ %@` · `series.plate.perYear.bars` · `series.plate.perYear.color`

> FRUS Explorer reads a volume’s print year from its publication details, not its documents’ dates.

¶4 on its plate · `series.plate.printYear`

Its plate does not print: “Publication lag over time”

Its plate does not print: “The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. Each point is a volume, placed across by its print year and up by its lag, the years from the last year it covers to printing. Its color marks that year’s era, as the legend shows. The dashed line is the timeliness target in force at the time: 15 years under Kennedy’s 1961 directive, 20 under Nixon’s 1972 directive, and 30 under Reagan’s 1985 directive.”

Its plate does not print: “FRUS Explorer takes the print year from a volume’s publication details. The last year it covers is the last one in its title, or its last document’s year where that is earlier.”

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

> Whole corpus · 1861–2026 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 on its plate · `analytics.export.scope.wholeCorpus` · `analytics.export.range %lld %lld` · `analytics.export.credit %@`

> The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. The line’s height at each year is the number of volumes printed by the end of that year.

¶3 on its plate · `series.plate.covers.checked %@ %@` · `series.plate.cumulative.line`

> FRUS Explorer reads a volume’s print year from its publication details, not its documents’ dates.

¶4 on its plate · `series.plate.printYear`

Its plate does not print: “Publication lag over time”

Its plate does not print: “Whole corpus · 1861–2026 · Colored by era · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM”

Its plate does not print: “The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. Each point is a volume, placed across by its print year and up by its lag, the years from the last year it covers to printing. Its color marks that year’s era, as the legend shows. The dashed line is the timeliness target in force at the time: 15 years under Kennedy’s 1961 directive, 20 under Nixon’s 1972 directive, and 30 under Reagan’s 1985 directive.”

Its plate does not print: “FRUS Explorer takes the print year from a volume’s publication details. The last year it covers is the last one in its title, or its last document’s year where that is earlier.”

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

> The figure covers the 553 volumes this version of FRUS Explorer offers, since it could not check online for newer ones. Each point is a volume, placed across by its print year and up by its lag, the years from the last year it covers to printing. Its color marks that year’s era, as the legend shows. The dashed line is the timeliness target in force at the time: 15 years under Kennedy’s 1961 directive, 20 under Nixon’s 1972 directive, and 30 under Reagan’s 1985 directive.

¶3 on its plate · `series.plate.covers.offered %@` · `series.plate.lag.points` · `series.plate.lag.color` · `series.plate.lag.target`

Its plate does not print: “The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. Each point is a volume, placed across by its print year and up by its lag, the years from the last year it covers to printing. Its color marks that year’s era, as the legend shows. The dashed line is the timeliness target in force at the time: 15 years under Kennedy’s 1961 directive, 20 under Nixon’s 1972 directive, and 30 under Reagan’s 1985 directive.”

```text
# Corpus: these figures come from all 553 volumes this version of FRUS Explorer offers. FRUS Explorer could not check online for volumes published since this version. They do not depend on which volumes you have indexed on this device, and they are available before you download anything.
```

Line 12 of its CSV · `series.export.caveat.corpus.offered.many %@`

Its CSV does not print: `# Corpus: these figures come from the whole FRUS series as checked online on December 5, 2026, all 553 published volumes. They do not depend on which volumes you have indexed on this device, and they are available before you download anything.`

### Geography: Regional emphasis over time

#### The figure's plate

> Regional emphasis over time

¶1 · title · `series.geography.trend.title`

> Whole corpus · 1861–1993 · Colored by region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.scope.wholeCorpus` · `analytics.export.range %lld %lld` · `series.plate.coloring.region` · `analytics.export.credit %@`

> The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. It places each volume in the decade of the middle year it covers. Its colored bands divide each decade’s volumes among the regions they cover, as the legend shows, so they total 100 percent. A volume that covers several regions is split evenly among them. The 1990s have one volume so far.

¶3 · caveat · `series.lastDecade.one %@` · `series.plate.covers.checked %@ %@` · `series.plate.regionTrend.decades` · `series.plate.regionTrend.bands` · `series.plate.regionTrend.split`

> A volume’s regions and places come from the Office of the Historian’s subject tags for it.

¶4 · caveat · `series.plate.tags`

> Sources: Foreign Relations of the United States (public domain) and subject tags, both from the Office of the Historian, U.S. Department of State.

¶5 · credit · `provenance.plate.source.ohSubjects`

> The full method is in the CSV export and the exported image’s metadata.

¶6 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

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
# Dating: each volume counts in the decade of the middle year it covers. Its years are those in its title, narrowed to its documents’ own years where the two overlap. A volume whose title gives no year takes the year in its subseries’ name. Its regions come from the volume’s own subject tags. So these figures count volumes concerned with a region, not documents about it. The 1990s have one volume so far.
# Corpus: these figures come from the whole FRUS series as checked online on December 5, 2026, all 553 published volumes. They do not depend on which volumes you have indexed on this device, and they are available before you download anything.
# FRUS Explorer read the text and editorial apparatus of the FRUS volumes. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer also matched the volumes to the Office of the Historian's subject taxonomy. The matching is FRUS Explorer's own. Where FRUS Explorer found no match, it left the item unmatched rather than guess.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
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
| 11 | `series.export.dating.geography` · `series.lastDecade.one %@` |
| 12 | `series.export.caveat.corpus.checked.many %@ %@` |
| 13 | `provenance.method.frusText.amongOthers` |
| 14 | `provenance.method.joined %@` · `provenance.partner.ohSubjects` |
| 16 | `analytics.export.attribution` |

### Geography: Overall regional emphasis

Everything else is as above. What differs:

> Overall regional emphasis

¶1 on its plate · `series.geography.totals.title`

> Whole corpus · Colored by region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 on its plate · `analytics.export.scope.wholeCorpus` · `series.plate.coloring.region` · `analytics.export.credit %@`

> The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. Each bar’s length is the number of volumes that cover its region. A volume that covers several regions counts in each, so the bars add up to more than the volumes.

¶3 on its plate · `series.plate.covers.checked %@ %@` · `series.plate.regionTotals.bars` · `series.plate.regionTotals.overlap`

Its plate does not print: “Regional emphasis over time”

Its plate does not print: “Whole corpus · 1861–1993 · Colored by region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM”

Its plate does not print: “The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. It places each volume in the decade of the middle year it covers. Its colored bands divide each decade’s volumes among the regions they cover, as the legend shows, so they total 100 percent. A volume that covers several regions is split evenly among them. The 1990s have one volume so far.”

```text
# Figure: Overall regional emphasis
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.geography.totals.title`

```text
# Grouped by: By region, across the whole span
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.regionTotals`

```text
# Dating: each volume counts in the decade of the middle year it covers. Its years are those in its title, narrowed to its documents’ own years where the two overlap. A volume whose title gives no year takes the year in its subseries’ name. Its regions come from the volume’s own subject tags. So these figures count volumes concerned with a region, not documents about it.
```

Line 10 of its CSV · `series.export.dating.geography`

Its CSV does not print: `# Figure: Regional emphasis over time`

Its CSV does not print: `# Grouped by: By coverage decade, share of volumes`

Its CSV does not print: `# Year range: 1861–1993`

Its CSV does not print: `# Dating: each volume counts in the decade of the middle year it covers. Its years are those in its title, narrowed to its documents’ own years where the two overlap. A volume whose title gives no year takes the year in its subseries’ name. Its regions come from the volume’s own subject tags. So these figures count volumes concerned with a region, not documents about it. The 1990s have one volume so far.`

### Geography: Most-covered countries

Everything else is as above. What differs:

> Most-covered countries

¶1 on its plate · `series.geography.countries.title`

> Whole corpus · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 on its plate · `analytics.export.scope.wholeCorpus` · `analytics.export.credit %@`

> The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. It ranks the countries and other places tagged on the most volumes. Each bar’s length is the number of volumes tagged with its place.

¶3 on its plate · `series.plate.covers.checked %@ %@` · `series.plate.countries.rank` · `series.plate.countries.bars`

Its plate does not print: “Regional emphasis over time”

Its plate does not print: “Whole corpus · 1861–1993 · Colored by region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM”

Its plate does not print: “The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. It places each volume in the decade of the middle year it covers. Its colored bands divide each decade’s volumes among the regions they cover, as the legend shows, so they total 100 percent. A volume that covers several regions is split evenly among them. The 1990s have one volume so far.”

```text
# Figure: Most-covered countries
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.geography.countries.title`

```text
# Grouped by: By country, volumes tagged
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.topCountries`

```text
# Dating: each volume counts in the decade of the middle year it covers. Its years are those in its title, narrowed to its documents’ own years where the two overlap. A volume whose title gives no year takes the year in its subseries’ name. Its regions come from the volume’s own subject tags. So these figures count volumes concerned with a region, not documents about it.
```

Line 10 of its CSV · `series.export.dating.geography`

Its CSV does not print: `# Figure: Regional emphasis over time`

Its CSV does not print: `# Grouped by: By coverage decade, share of volumes`

Its CSV does not print: `# Year range: 1861–1993`

Its CSV does not print: `# Dating: each volume counts in the decade of the middle year it covers. Its years are those in its title, narrowed to its documents’ own years where the two overlap. A volume whose title gives no year takes the year in its subseries’ name. Its regions come from the volume’s own subject tags. So these figures count volumes concerned with a region, not documents about it. The 1990s have one volume so far.`

### Source provenance: Archival provenance over time

#### The figure's plate

> Archival provenance over time

¶1 · title · `series.provenance.trend.title`

> Whole corpus · 1861–1993 · Colored by kind of collection · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.scope.wholeCorpus` · `analytics.export.range %lld %lld` · `series.plate.coloring.kind` · `analytics.export.credit %@`

> The figure covers the source notes in the 478 volumes that carry them, as FRUS Explorer counted the series on December 23, 2026. It places each volume in the decade of the middle year it covers, from 1900 on. Its colored bands divide each decade’s source notes among the kinds of archival collection they cite, as the legend shows, so they total 100 percent. The 1990s have one volume so far.

¶3 · caveat · `series.lastDecade.one %@` · `series.plate.covers.sourceNotes.many %@ %@` · `series.plate.provenanceTrend.decades` · `series.plate.provenanceTrend.bands`

> FRUS Explorer sorted each source note by the kind of archival collection it cites. “Other Sources” marks a note it could not sort, not a missing one.

¶4 · caveat · `series.plate.provenance.sorted` · `series.plate.provenance.unsorted`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶5 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶6 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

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
# Dating: each source note counts in the decade of the middle year its volume covers. A volume’s years are those in its title, narrowed to its documents’ own years where the two overlap. The trend starts in 1900. The volumes for 1906 and earlier print no source notes. The 1990s have one volume so far.
# Corpus: these figures come from the source notes of the whole published FRUS series, as counted on December 23, 2026: 478 volumes carry them. That count ships with FRUS Explorer, so the figures do not depend on which volumes you have indexed on this device, and they are available before you download anything.
# Unit: 264,628 source notes that FRUS Explorer read. A source note is the citation naming where a document’s archival original was found. “Other Sources” marks a note FRUS Explorer could not sort, not a missing one.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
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
| 11 | `series.export.dating.provenance` · `series.lastDecade.one %@` |
| 12 | `series.export.caveat.corpus.sourceNotes.many %@ %@` |
| 13 | `series.export.caveat.provenanceNotes %@` |
| 14 | `provenance.method.frusText` |
| 16 | `analytics.export.attribution` |

### Source provenance: Overall provenance composition

Everything else is as above. What differs:

> Overall provenance composition

¶1 on its plate · `series.provenance.composition.title`

> Whole corpus · Colored by kind of collection · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 on its plate · `analytics.export.scope.wholeCorpus` · `series.plate.coloring.kind` · `analytics.export.credit %@`

> The figure covers the source notes in the 478 volumes that carry them, as FRUS Explorer counted the series on December 23, 2026. Each bar’s length is the number of those source notes that cite its kind of archival collection.

¶3 on its plate · `series.plate.covers.sourceNotes.many %@ %@` · `series.plate.composition.bars`

Its plate does not print: “Archival provenance over time”

Its plate does not print: “Whole corpus · 1861–1993 · Colored by kind of collection · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM”

Its plate does not print: “The figure covers the source notes in the 478 volumes that carry them, as FRUS Explorer counted the series on December 23, 2026. It places each volume in the decade of the middle year it covers, from 1900 on. Its colored bands divide each decade’s source notes among the kinds of archival collection they cite, as the legend shows, so they total 100 percent. The 1990s have one volume so far.”

```text
# Figure: Overall provenance composition
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.provenance.composition.title`

```text
# Grouped by: By provenance, across the whole span
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.composition`

```text
# Dating: each source note counts in the decade of the middle year its volume covers. A volume’s years are those in its title, narrowed to its documents’ own years where the two overlap. The trend starts in 1900. The volumes for 1906 and earlier print no source notes.
```

Line 10 of its CSV · `series.export.dating.provenance`

Its CSV does not print: `# Figure: Archival provenance over time`

Its CSV does not print: `# Grouped by: By coverage decade, share of source notes`

Its CSV does not print: `# Year range: 1861–1993`

Its CSV does not print: `# Dating: each source note counts in the decade of the middle year its volume covers. A volume’s years are those in its title, narrowed to its documents’ own years where the two overlap. The trend starts in 1900. The volumes for 1906 and earlier print no source notes. The 1990s have one volume so far.`

### Source provenance: The documentary base by decade

Everything else is as above. What differs:

> The documentary base by decade

¶1 on its plate · `series.provenance.density.title`

> Whole corpus · 1861–1993 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 on its plate · `analytics.export.scope.wholeCorpus` · `analytics.export.range %lld %lld` · `analytics.export.credit %@`

> The figure covers the source notes in the 478 volumes that carry them, as FRUS Explorer counted the series on December 23, 2026. Each bar’s height is the number of source notes in the volumes whose middle year falls in its decade.

¶3 on its plate · `series.plate.covers.sourceNotes.many %@ %@` · `series.plate.density.bars`

> Volumes covering the 1970s, 1980s, and 1990s are still being published, so those decades will grow.

¶4 on its plate · `series.plate.density.growing`

Its plate does not print: “Archival provenance over time”

Its plate does not print: “Whole corpus · 1861–1993 · Colored by kind of collection · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM”

Its plate does not print: “The figure covers the source notes in the 478 volumes that carry them, as FRUS Explorer counted the series on December 23, 2026. It places each volume in the decade of the middle year it covers, from 1900 on. Its colored bands divide each decade’s source notes among the kinds of archival collection they cite, as the legend shows, so they total 100 percent. The 1990s have one volume so far.”

Its plate does not print: “FRUS Explorer sorted each source note by the kind of archival collection it cites. “Other Sources” marks a note it could not sort, not a missing one.”

```text
# Figure: The documentary base by decade
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.provenance.density.title`

```text
# Grouped by: By coverage decade, source notes
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.density`

```text
# Dating: each source note counts in the decade of the middle year its volume covers. A volume’s years are those in its title, narrowed to its documents’ own years where the two overlap. The trend starts in 1900. The volumes for 1906 and earlier print no source notes.
```

Line 11 of its CSV · `series.export.dating.provenance`

Its CSV does not print: `# Figure: Archival provenance over time`

Its CSV does not print: `# Grouped by: By coverage decade, share of source notes`

Its CSV does not print: `# Dating: each source note counts in the decade of the middle year its volume covers. A volume’s years are those in its title, narrowed to its documents’ own years where the two overlap. The trend starts in 1900. The volumes for 1906 and earlier print no source notes. The 1990s have one volume so far.`

### Administrations: Documents per administration

#### The figure's plate

> Documents per administration

¶1 · title · `series.admin.docs.title`

> Whole corpus · 1861–2026 · Colored by party · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.scope.wholeCorpus` · `analytics.export.range %lld %lld` · `series.plate.coloring.party` · `analytics.export.credit %@`

> The figure covers the documents in the 553 volumes FRUS Explorer counted in the series on December 22, 2026. Each bar is a presidential administration, in the order they served. Its length counts the documents dated within that president’s term. Its color marks the president’s party, as the legend shows.

¶3 · caveat · `series.plate.covers.documents %@ %@` · `series.plate.admin.bars` · `series.plate.adminDocuments.length` · `series.plate.admin.party`

> Documents dated to a span of days, most of them editorial notes, are left out. The years shown decide which administrations appear. An administration keeps its full count even when only part of its term falls within those years.

¶4 · caveat · `series.plate.admin.spans.excluded` · `series.plate.admin.years`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶5 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶6 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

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
# Dating: each document is placed by the date range its editors gave it. The volumes record those dates at five hours behind UTC, so where the document’s own dateline names the same moment, its day is taken from the dateline; otherwise the day at five hours behind UTC stands. There is no fallback to the volume’s start year. An undated document is attributed to no administration and drops out.
# Corpus: these figures come from the documents of the whole published FRUS series, 553 volumes, as counted on December 22, 2026. That count ships with FRUS Explorer, so the figures do not depend on which volumes you have indexed on this device, and they are available before you download anything.
# Year range: this selects which administrations appear, by whether the president’s term overlaps the range. It does not re-count documents. An administration shown here carries its full count even when only part of its term falls inside the range.
# Attribution: each document counts once, for the administration in office on its date. A document dated on the day the presidency changed counts once, for the president in office when it was written. If the document does not show when that was, it counts for the president who held office for most of that working day. These counts measure whose foreign policy the documents cover, not when the volumes were published.
# Documents dated to a span: excluded. Most of them are editorial notes. A volume whose only tie to an administration is such a document is left out too.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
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
| 11 | `series.export.dating.administration.v2` |
| 12 | `series.export.caveat.corpus.documents %@ %@` |
| 13 | `series.export.caveat.adminYears` |
| 14 | `series.export.caveat.adminOnce` · `series.export.caveat.adminHandover` · `series.export.caveat.adminCoverage` |
| 15 | `series.export.caveat.adminSpans.excluded` |
| 16 | `provenance.method.frusText` |
| 18 | `analytics.export.attribution` |

### Administrations: Volumes per Year in Office

Everything else is as above. What differs:

> Volumes per Year in Office

¶1 on its plate · `series.admin.perYear.title = series.admin.perYear.y`

> The figure covers the 553 volumes FRUS Explorer counted in the series on December 22, 2026. Each bar is a presidential administration, in the order they served. Its length is the number of volumes that cover the administration, divided by the years of its term. Its color marks the president’s party, as the legend shows.

¶3 on its plate · `series.plate.covers.volumes %@ %@` · `series.plate.admin.bars` · `series.plate.adminPerYear.length` · `series.plate.admin.party`

> A volume that covers two terms counts in both. Documents dated to a span of days, most of them editorial notes, are left out. The years shown decide which administrations appear. An administration keeps its full count even when only part of its term falls within those years.

¶4 on its plate · `series.plate.adminPerYear.overlap` · `series.plate.admin.spans.excluded` · `series.plate.admin.years`

Its plate does not print: “Documents per administration”

Its plate does not print: “The figure covers the documents in the 553 volumes FRUS Explorer counted in the series on December 22, 2026. Each bar is a presidential administration, in the order they served. Its length counts the documents dated within that president’s term. Its color marks the president’s party, as the legend shows.”

Its plate does not print: “Documents dated to a span of days, most of them editorial notes, are left out. The years shown decide which administrations appear. An administration keeps its full count even when only part of its term falls within those years.”

```text
# Figure: Volumes per Year in Office
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.admin.perYear.title = series.admin.perYear.y`

```text
# Grouped by: By administration, volumes per year in office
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

> 1961-63 · 1961–1963 · Colored by era · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `series.plate.coloring.era` · `analytics.export.credit %@`

> The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. Each point is a volume, placed across by its print year and up by its lag, the years from the last year it covers to printing. Its color marks that year’s era, as the legend shows. The dashed line is the timeliness target in force at the time: 15 years under Kennedy’s 1961 directive, 20 under Nixon’s 1972 directive, and 30 under Reagan’s 1985 directive.

¶3 · caveat · `series.plate.covers.checked %@ %@` · `series.plate.lag.points` · `series.plate.lag.color` · `series.plate.lag.target`

> FRUS Explorer takes the print year from a volume’s publication details. The last year it covers is the last one in its title, or its last document’s year where that is earlier.

¶4 · caveat · `series.plate.lag.years`

> This figure only counts the volumes in “1961-63.”

¶5 · caveat · `series.plate.scope %@`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶6 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶7 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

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
# Dating: a volume sits at its print year, from the publication details in its source file. Its lag is that print year minus the last year it covers, which is the last one in its title, or its last document’s year where that is earlier. A volume whose title gives no year takes the year in its subseries’ name.
# Corpus: these figures come from the whole FRUS series as checked online on December 5, 2026, all 553 published volumes. They do not depend on which volumes you have indexed on this device, and they are available before you download anything.
# Scoped to 1961-63: every figure below is counted again from that subset’s volumes alone, so it cannot be compared with a whole-series export.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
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
| 11 | `series.export.dating.production` |
| 12 | `series.export.caveat.corpus.checked.many %@ %@` |
| 13 | `series.export.caveat.scope %@` |
| 14 | `provenance.method.frusText` |
| 16 | `analytics.export.attribution` |

### Production and timeliness: Volumes published per year

Everything else is as above. What differs:

> Volumes published per year

¶1 on its plate · `series.chart.peryear.title`

> The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. Each bar’s height is the number of volumes printed in its year. Its color marks the era that year falls in, as the legend shows.

¶3 on its plate · `series.plate.covers.checked %@ %@` · `series.plate.perYear.bars` · `series.plate.perYear.color`

> FRUS Explorer reads a volume’s print year from its publication details, not its documents’ dates.

¶4 on its plate · `series.plate.printYear`

Its plate does not print: “Publication lag over time”

Its plate does not print: “The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. Each point is a volume, placed across by its print year and up by its lag, the years from the last year it covers to printing. Its color marks that year’s era, as the legend shows. The dashed line is the timeliness target in force at the time: 15 years under Kennedy’s 1961 directive, 20 under Nixon’s 1972 directive, and 30 under Reagan’s 1985 directive.”

Its plate does not print: “FRUS Explorer takes the print year from a volume’s publication details. The last year it covers is the last one in its title, or its last document’s year where that is earlier.”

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

> 1961-63 · 1961–1963 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 on its plate · `analytics.export.range %lld %lld` · `analytics.export.credit %@`

> The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. The line’s height at each year is the number of volumes printed by the end of that year.

¶3 on its plate · `series.plate.covers.checked %@ %@` · `series.plate.cumulative.line`

> FRUS Explorer reads a volume’s print year from its publication details, not its documents’ dates.

¶4 on its plate · `series.plate.printYear`

Its plate does not print: “Publication lag over time”

Its plate does not print: “1961-63 · 1961–1963 · Colored by era · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM”

Its plate does not print: “The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. Each point is a volume, placed across by its print year and up by its lag, the years from the last year it covers to printing. Its color marks that year’s era, as the legend shows. The dashed line is the timeliness target in force at the time: 15 years under Kennedy’s 1961 directive, 20 under Nixon’s 1972 directive, and 30 under Reagan’s 1985 directive.”

Its plate does not print: “FRUS Explorer takes the print year from a volume’s publication details. The last year it covers is the last one in its title, or its last document’s year where that is earlier.”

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

> 1961-63 · 1961–1963 · Colored by region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `series.plate.coloring.region` · `analytics.export.credit %@`

> The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. It places each volume in the decade of the middle year it covers. Its colored bands divide each decade’s volumes among the regions they cover, as the legend shows, so they total 100 percent. A volume that covers several regions is split evenly among them. The figure counts whole decades, so it includes years outside 1961–1963.

¶3 · caveat · `series.plate.covers.checked %@ %@` · `series.plate.regionTrend.decades` · `series.plate.regionTrend.bands` · `series.plate.regionTrend.split` · `analytics.plate.wholeDecades %@`

> A volume’s regions and places come from the Office of the Historian’s subject tags for it.

¶4 · caveat · `series.plate.tags`

> This figure only counts the volumes in “1961-63.”

¶5 · caveat · `series.plate.scope %@`

> Sources: Foreign Relations of the United States (public domain) and subject tags, both from the Office of the Historian, U.S. Department of State.

¶6 · credit · `provenance.plate.source.ohSubjects`

> The full method is in the CSV export and the exported image’s metadata.

¶7 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Regional emphasis over time
# Grouped by: By coverage decade, share of volumes
# Scope: 1961-63
# Year range: 1961–1963, counted in whole decades (1960–1969)
# Counting: Volumes
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Dating: each volume counts in the decade of the middle year it covers. Its years are those in its title, narrowed to its documents’ own years where the two overlap. A volume whose title gives no year takes the year in its subseries’ name. Its regions come from the volume’s own subject tags. So these figures count volumes concerned with a region, not documents about it.
# Corpus: these figures come from the whole FRUS series as checked online on December 5, 2026, all 553 published volumes. They do not depend on which volumes you have indexed on this device, and they are available before you download anything.
# Scoped to 1961-63: every figure below is counted again from that subset’s volumes alone, so it cannot be compared with a whole-series export.
# FRUS Explorer read the text and editorial apparatus of the FRUS volumes. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer also matched the volumes to the Office of the Historian's subject taxonomy. The matching is FRUS Explorer's own. Where FRUS Explorer found no match, it left the item unmatched rather than guess.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `series.geography.trend.title` |
| 4 | `analytics.export.field.groupedBy` · `series.export.axis.regionTrend` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range.decades %@ %@` |
| 7 | `analytics.export.field.counting` · `series.chart.peryear.y = series.geography.countries.x = series.geography.totals.y = series.export.unit.volumes` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 11 | `series.export.dating.geography` |
| 12 | `series.export.caveat.corpus.checked.many %@ %@` |
| 13 | `series.export.caveat.scope %@` |
| 14 | `provenance.method.frusText.amongOthers` |
| 15 | `provenance.method.joined %@` · `provenance.partner.ohSubjects` |
| 17 | `analytics.export.attribution` |

### Geography: Overall regional emphasis

Everything else is as above. What differs:

> Overall regional emphasis

¶1 on its plate · `series.geography.totals.title`

> 1961-63 · Colored by region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 on its plate · `series.plate.coloring.region` · `analytics.export.credit %@`

> The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. Each bar’s length is the number of volumes that cover its region. A volume that covers several regions counts in each, so the bars add up to more than the volumes.

¶3 on its plate · `series.plate.covers.checked %@ %@` · `series.plate.regionTotals.bars` · `series.plate.regionTotals.overlap`

Its plate does not print: “Regional emphasis over time”

Its plate does not print: “1961-63 · 1961–1963 · Colored by region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM”

Its plate does not print: “The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. It places each volume in the decade of the middle year it covers. Its colored bands divide each decade’s volumes among the regions they cover, as the legend shows, so they total 100 percent. A volume that covers several regions is split evenly among them. The figure counts whole decades, so it includes years outside 1961–1963.”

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

Its CSV does not print: `# Year range: 1961–1963, counted in whole decades (1960–1969)`

### Geography: Most-covered countries

Everything else is as above. What differs:

> Most-covered countries

¶1 on its plate · `series.geography.countries.title`

> 1961-63 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 on its plate · `analytics.export.credit %@`

> The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. It ranks the countries and other places tagged on the most volumes. Each bar’s length is the number of volumes tagged with its place.

¶3 on its plate · `series.plate.covers.checked %@ %@` · `series.plate.countries.rank` · `series.plate.countries.bars`

Its plate does not print: “Regional emphasis over time”

Its plate does not print: “1961-63 · 1961–1963 · Colored by region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM”

Its plate does not print: “The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. It places each volume in the decade of the middle year it covers. Its colored bands divide each decade’s volumes among the regions they cover, as the legend shows, so they total 100 percent. A volume that covers several regions is split evenly among them. The figure counts whole decades, so it includes years outside 1961–1963.”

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

Its CSV does not print: `# Year range: 1961–1963, counted in whole decades (1960–1969)`

### Source provenance: Archival provenance over time

#### The figure's plate

> Archival provenance over time

¶1 · title · `series.provenance.trend.title`

> 1961-63 · 1961–1963 · Colored by kind of collection · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `series.plate.coloring.kind` · `analytics.export.credit %@`

> The figure covers the source notes in the 478 volumes that carry them, as FRUS Explorer counted the series on December 23, 2026. It places each volume in the decade of the middle year it covers, from 1900 on. Its colored bands divide each decade’s source notes among the kinds of archival collection they cite, as the legend shows, so they total 100 percent. The figure counts whole decades, so it includes years outside 1961–1963.

¶3 · caveat · `series.plate.covers.sourceNotes.many %@ %@` · `series.plate.provenanceTrend.decades` · `series.plate.provenanceTrend.bands` · `analytics.plate.wholeDecades %@`

> FRUS Explorer sorted each source note by the kind of archival collection it cites. “Other Sources” marks a note it could not sort, not a missing one.

¶4 · caveat · `series.plate.provenance.sorted` · `series.plate.provenance.unsorted`

> This figure only counts the volumes in “1961-63.”

¶5 · caveat · `series.plate.scope %@`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶6 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶7 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Archival provenance over time
# Grouped by: By coverage decade, share of source notes
# Scope: 1961-63
# Year range: 1961–1963, counted in whole decades (1960–1969)
# Counting: Source notes
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Dating: each source note counts in the decade of the middle year its volume covers. A volume’s years are those in its title, narrowed to its documents’ own years where the two overlap. The trend starts in 1900. The volumes for 1906 and earlier print no source notes.
# Corpus: these figures come from the source notes of the whole published FRUS series, as counted on December 23, 2026: 478 volumes carry them. That count ships with FRUS Explorer, so the figures do not depend on which volumes you have indexed on this device, and they are available before you download anything.
# Scoped to 1961-63: every figure below is counted again from that subset’s volumes alone, so it cannot be compared with a whole-series export.
# Unit: 9,715 source notes that FRUS Explorer read. A source note is the citation naming where a document’s archival original was found. “Other Sources” marks a note FRUS Explorer could not sort, not a missing one.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `series.provenance.trend.title` |
| 4 | `analytics.export.field.groupedBy` · `series.export.axis.provenanceMix` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range.decades %@ %@` |
| 7 | `analytics.export.field.counting` · `series.provenance.composition.y = series.provenance.density.y = series.export.unit.notes` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 11 | `series.export.dating.provenance` |
| 12 | `series.export.caveat.corpus.sourceNotes.many %@ %@` |
| 13 | `series.export.caveat.scope %@` |
| 14 | `series.export.caveat.provenanceNotes %@` |
| 15 | `provenance.method.frusText` |
| 17 | `analytics.export.attribution` |

### Source provenance: Overall provenance composition

Everything else is as above. What differs:

> Overall provenance composition

¶1 on its plate · `series.provenance.composition.title`

> 1961-63 · Colored by kind of collection · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 on its plate · `series.plate.coloring.kind` · `analytics.export.credit %@`

> The figure covers the source notes in the 478 volumes that carry them, as FRUS Explorer counted the series on December 23, 2026. Each bar’s length is the number of those source notes that cite its kind of archival collection.

¶3 on its plate · `series.plate.covers.sourceNotes.many %@ %@` · `series.plate.composition.bars`

Its plate does not print: “Archival provenance over time”

Its plate does not print: “1961-63 · 1961–1963 · Colored by kind of collection · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM”

Its plate does not print: “The figure covers the source notes in the 478 volumes that carry them, as FRUS Explorer counted the series on December 23, 2026. It places each volume in the decade of the middle year it covers, from 1900 on. Its colored bands divide each decade’s source notes among the kinds of archival collection they cite, as the legend shows, so they total 100 percent. The figure counts whole decades, so it includes years outside 1961–1963.”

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

Its CSV does not print: `# Year range: 1961–1963, counted in whole decades (1960–1969)`

### Source provenance: The documentary base by decade

Everything else is as above. What differs:

> The documentary base by decade

¶1 on its plate · `series.provenance.density.title`

> 1961-63 · 1961–1963 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 on its plate · `analytics.export.range %lld %lld` · `analytics.export.credit %@`

> The figure covers the source notes in the 478 volumes that carry them, as FRUS Explorer counted the series on December 23, 2026. Each bar’s height is the number of source notes in the volumes whose middle year falls in its decade. The figure counts whole decades, so it includes years outside 1961–1963.

¶3 on its plate · `series.plate.covers.sourceNotes.many %@ %@` · `series.plate.density.bars` · `analytics.plate.wholeDecades %@`

> Volumes covering the 1970s, 1980s, and 1990s are still being published, so those decades will grow.

¶4 on its plate · `series.plate.density.growing`

Its plate does not print: “Archival provenance over time”

Its plate does not print: “1961-63 · 1961–1963 · Colored by kind of collection · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM”

Its plate does not print: “The figure covers the source notes in the 478 volumes that carry them, as FRUS Explorer counted the series on December 23, 2026. It places each volume in the decade of the middle year it covers, from 1900 on. Its colored bands divide each decade’s source notes among the kinds of archival collection they cite, as the legend shows, so they total 100 percent. The figure counts whole decades, so it includes years outside 1961–1963.”

Its plate does not print: “FRUS Explorer sorted each source note by the kind of archival collection it cites. “Other Sources” marks a note it could not sort, not a missing one.”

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

> 1961-63 · 1961–1963 · Colored by party · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `series.plate.coloring.party` · `analytics.export.credit %@`

> The figure covers the documents in the 553 volumes FRUS Explorer counted in the series on December 22, 2026. Each bar is a presidential administration, in the order they served. Its length counts the documents dated within that president’s term. Its color marks the president’s party, as the legend shows.

¶3 · caveat · `series.plate.covers.documents %@ %@` · `series.plate.admin.bars` · `series.plate.adminDocuments.length` · `series.plate.admin.party`

> Documents dated to a span of days, most of them editorial notes, are left out. The years shown decide which administrations appear. An administration keeps its full count even when only part of its term falls within those years.

¶4 · caveat · `series.plate.admin.spans.excluded` · `series.plate.admin.years`

> This figure only counts the volumes in “1961-63.”

¶5 · caveat · `series.plate.scope %@`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶6 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶7 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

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
# Dating: each document is placed by the date range its editors gave it. The volumes record those dates at five hours behind UTC, so where the document’s own dateline names the same moment, its day is taken from the dateline; otherwise the day at five hours behind UTC stands. There is no fallback to the volume’s start year. An undated document is attributed to no administration and drops out.
# Corpus: these figures come from the documents of the whole published FRUS series, 553 volumes, as counted on December 22, 2026. That count ships with FRUS Explorer, so the figures do not depend on which volumes you have indexed on this device, and they are available before you download anything.
# Scoped to 1961-63: every figure below is counted again from that subset’s volumes alone, so it cannot be compared with a whole-series export.
# Year range: this selects which administrations appear, by whether the president’s term overlaps the range. It does not re-count documents. An administration shown here carries its full count even when only part of its term falls inside the range.
# Attribution: each document counts once, for the administration in office on its date. A document dated on the day the presidency changed counts once, for the president in office when it was written. If the document does not show when that was, it counts for the president who held office for most of that working day. These counts measure whose foreign policy the documents cover, not when the volumes were published.
# Documents dated to a span: excluded. Most of them are editorial notes. A volume whose only tie to an administration is such a document is left out too.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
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
| 11 | `series.export.dating.administration.v2` |
| 12 | `series.export.caveat.corpus.documents %@ %@` |
| 13 | `series.export.caveat.scope %@` |
| 14 | `series.export.caveat.adminYears` |
| 15 | `series.export.caveat.adminOnce` · `series.export.caveat.adminHandover` · `series.export.caveat.adminCoverage` |
| 16 | `series.export.caveat.adminSpans.excluded` |
| 17 | `provenance.method.frusText` |
| 19 | `analytics.export.attribution` |

### Administrations: Volumes per Year in Office

Everything else is as above. What differs:

> Volumes per Year in Office

¶1 on its plate · `series.admin.perYear.title = series.admin.perYear.y`

> The figure covers the 553 volumes FRUS Explorer counted in the series on December 22, 2026. Each bar is a presidential administration, in the order they served. Its length is the number of volumes that cover the administration, divided by the years of its term. Its color marks the president’s party, as the legend shows.

¶3 on its plate · `series.plate.covers.volumes %@ %@` · `series.plate.admin.bars` · `series.plate.adminPerYear.length` · `series.plate.admin.party`

> A volume that covers two terms counts in both. Documents dated to a span of days, most of them editorial notes, are left out. The years shown decide which administrations appear. An administration keeps its full count even when only part of its term falls within those years.

¶4 on its plate · `series.plate.adminPerYear.overlap` · `series.plate.admin.spans.excluded` · `series.plate.admin.years`

Its plate does not print: “Documents per administration”

Its plate does not print: “The figure covers the documents in the 553 volumes FRUS Explorer counted in the series on December 22, 2026. Each bar is a presidential administration, in the order they served. Its length counts the documents dated within that president’s term. Its color marks the president’s party, as the legend shows.”

Its plate does not print: “Documents dated to a span of days, most of them editorial notes, are left out. The years shown decide which administrations appear. An administration keeps its full count even when only part of its term falls within those years.”

```text
# Figure: Volumes per Year in Office
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.admin.perYear.title = series.admin.perYear.y`

```text
# Grouped by: By administration, volumes per year in office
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

> Arms Control and Disarmament · Nuclear Weapons · 1861–2026 · Colored by era · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `series.plate.coloring.era` · `analytics.export.credit %@`

> The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. Each point is a volume, placed across by its print year and up by its lag, the years from the last year it covers to printing. Its color marks that year’s era, as the legend shows. The dashed line is the timeliness target in force at the time: 15 years under Kennedy’s 1961 directive, 20 under Nixon’s 1972 directive, and 30 under Reagan’s 1985 directive.

¶3 · caveat · `series.plate.covers.checked %@ %@` · `series.plate.lag.points` · `series.plate.lag.color` · `series.plate.lag.target`

> FRUS Explorer takes the print year from a volume’s publication details. The last year it covers is the last one in its title, or its last document’s year where that is earlier.

¶4 · caveat · `series.plate.lag.years`

> This figure only counts the volumes in “Arms Control and Disarmament · Nuclear Weapons.”

¶5 · caveat · `series.plate.scope %@`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶6 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶7 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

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
# Dating: a volume sits at its print year, from the publication details in its source file. Its lag is that print year minus the last year it covers, which is the last one in its title, or its last document’s year where that is earlier. A volume whose title gives no year takes the year in its subseries’ name.
# Corpus: these figures come from the whole FRUS series as checked online on December 5, 2026, all 553 published volumes. They do not depend on which volumes you have indexed on this device, and they are available before you download anything.
# Scoped to Arms Control and Disarmament · Nuclear Weapons: every figure below is counted again from that subset’s volumes alone, so it cannot be compared with a whole-series export.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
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
| 11 | `series.export.dating.production` |
| 12 | `series.export.caveat.corpus.checked.many %@ %@` |
| 13 | `series.export.caveat.scope %@` |
| 14 | `provenance.method.frusText` |
| 16 | `analytics.export.attribution` |

### Production and timeliness: Volumes published per year

Everything else is as above. What differs:

> Volumes published per year

¶1 on its plate · `series.chart.peryear.title`

> The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. Each bar’s height is the number of volumes printed in its year. Its color marks the era that year falls in, as the legend shows.

¶3 on its plate · `series.plate.covers.checked %@ %@` · `series.plate.perYear.bars` · `series.plate.perYear.color`

> FRUS Explorer reads a volume’s print year from its publication details, not its documents’ dates.

¶4 on its plate · `series.plate.printYear`

Its plate does not print: “Publication lag over time”

Its plate does not print: “The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. Each point is a volume, placed across by its print year and up by its lag, the years from the last year it covers to printing. Its color marks that year’s era, as the legend shows. The dashed line is the timeliness target in force at the time: 15 years under Kennedy’s 1961 directive, 20 under Nixon’s 1972 directive, and 30 under Reagan’s 1985 directive.”

Its plate does not print: “FRUS Explorer takes the print year from a volume’s publication details. The last year it covers is the last one in its title, or its last document’s year where that is earlier.”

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

> Arms Control and Disarmament · Nuclear Weapons · 1861–2026 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 on its plate · `analytics.export.range %lld %lld` · `analytics.export.credit %@`

> The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. The line’s height at each year is the number of volumes printed by the end of that year.

¶3 on its plate · `series.plate.covers.checked %@ %@` · `series.plate.cumulative.line`

> FRUS Explorer reads a volume’s print year from its publication details, not its documents’ dates.

¶4 on its plate · `series.plate.printYear`

Its plate does not print: “Publication lag over time”

Its plate does not print: “Arms Control and Disarmament · Nuclear Weapons · 1861–2026 · Colored by era · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM”

Its plate does not print: “The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. Each point is a volume, placed across by its print year and up by its lag, the years from the last year it covers to printing. Its color marks that year’s era, as the legend shows. The dashed line is the timeliness target in force at the time: 15 years under Kennedy’s 1961 directive, 20 under Nixon’s 1972 directive, and 30 under Reagan’s 1985 directive.”

Its plate does not print: “FRUS Explorer takes the print year from a volume’s publication details. The last year it covers is the last one in its title, or its last document’s year where that is earlier.”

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

> Arms Control and Disarmament · Nuclear Weapons · 1861–1993 · Colored by region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `series.plate.coloring.region` · `analytics.export.credit %@`

> The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. It places each volume in the decade of the middle year it covers. Its colored bands divide each decade’s volumes among the regions they cover, as the legend shows, so they total 100 percent. A volume that covers several regions is split evenly among them.

¶3 · caveat · `series.plate.covers.checked %@ %@` · `series.plate.regionTrend.decades` · `series.plate.regionTrend.bands` · `series.plate.regionTrend.split`

> A volume’s regions and places come from the Office of the Historian’s subject tags for it.

¶4 · caveat · `series.plate.tags`

> This figure only counts the volumes in “Arms Control and Disarmament · Nuclear Weapons.” In this scope, the 1990s have one volume.

¶5 · caveat · `series.plate.scope %@` · `series.lastDecade.scoped.one %@`

> Sources: Foreign Relations of the United States (public domain) and subject tags, both from the Office of the Historian, U.S. Department of State.

¶6 · credit · `provenance.plate.source.ohSubjects`

> The full method is in the CSV export and the exported image’s metadata.

¶7 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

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
# Dating: each volume counts in the decade of the middle year it covers. Its years are those in its title, narrowed to its documents’ own years where the two overlap. A volume whose title gives no year takes the year in its subseries’ name. Its regions come from the volume’s own subject tags. So these figures count volumes concerned with a region, not documents about it. In this scope, the 1990s have one volume.
# Corpus: these figures come from the whole FRUS series as checked online on December 5, 2026, all 553 published volumes. They do not depend on which volumes you have indexed on this device, and they are available before you download anything.
# Scoped to Arms Control and Disarmament · Nuclear Weapons: every figure below is counted again from that subset’s volumes alone, so it cannot be compared with a whole-series export.
# FRUS Explorer read the text and editorial apparatus of the FRUS volumes. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer also matched the volumes to the Office of the Historian's subject taxonomy. The matching is FRUS Explorer's own. Where FRUS Explorer found no match, it left the item unmatched rather than guess.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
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
| 11 | `series.export.dating.geography` · `series.lastDecade.scoped.one %@` |
| 12 | `series.export.caveat.corpus.checked.many %@ %@` |
| 13 | `series.export.caveat.scope %@` |
| 14 | `provenance.method.frusText.amongOthers` |
| 15 | `provenance.method.joined %@` · `provenance.partner.ohSubjects` |
| 17 | `analytics.export.attribution` |

### Geography: Overall regional emphasis

Everything else is as above. What differs:

> Overall regional emphasis

¶1 on its plate · `series.geography.totals.title`

> Arms Control and Disarmament · Nuclear Weapons · Colored by region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 on its plate · `series.plate.coloring.region` · `analytics.export.credit %@`

> The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. Each bar’s length is the number of volumes that cover its region. A volume that covers several regions counts in each, so the bars add up to more than the volumes.

¶3 on its plate · `series.plate.covers.checked %@ %@` · `series.plate.regionTotals.bars` · `series.plate.regionTotals.overlap`

> This figure only counts the volumes in “Arms Control and Disarmament · Nuclear Weapons.”

¶5 on its plate · `series.plate.scope %@`

Its plate does not print: “Regional emphasis over time”

Its plate does not print: “Arms Control and Disarmament · Nuclear Weapons · 1861–1993 · Colored by region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM”

Its plate does not print: “The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. It places each volume in the decade of the middle year it covers. Its colored bands divide each decade’s volumes among the regions they cover, as the legend shows, so they total 100 percent. A volume that covers several regions is split evenly among them.”

Its plate does not print: “This figure only counts the volumes in “Arms Control and Disarmament · Nuclear Weapons.” In this scope, the 1990s have one volume.”

```text
# Figure: Overall regional emphasis
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.geography.totals.title`

```text
# Grouped by: By region, across the whole span
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.regionTotals`

```text
# Dating: each volume counts in the decade of the middle year it covers. Its years are those in its title, narrowed to its documents’ own years where the two overlap. A volume whose title gives no year takes the year in its subseries’ name. Its regions come from the volume’s own subject tags. So these figures count volumes concerned with a region, not documents about it.
```

Line 10 of its CSV · `series.export.dating.geography`

Its CSV does not print: `# Figure: Regional emphasis over time`

Its CSV does not print: `# Grouped by: By coverage decade, share of volumes`

Its CSV does not print: `# Year range: 1861–1993`

Its CSV does not print: `# Dating: each volume counts in the decade of the middle year it covers. Its years are those in its title, narrowed to its documents’ own years where the two overlap. A volume whose title gives no year takes the year in its subseries’ name. Its regions come from the volume’s own subject tags. So these figures count volumes concerned with a region, not documents about it. In this scope, the 1990s have one volume.`

### Geography: Most-covered countries

Everything else is as above. What differs:

> Most-covered countries

¶1 on its plate · `series.geography.countries.title`

> Arms Control and Disarmament · Nuclear Weapons · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 on its plate · `analytics.export.credit %@`

> The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. It ranks the countries and other places tagged on the most volumes. Each bar’s length is the number of volumes tagged with its place.

¶3 on its plate · `series.plate.covers.checked %@ %@` · `series.plate.countries.rank` · `series.plate.countries.bars`

> This figure only counts the volumes in “Arms Control and Disarmament · Nuclear Weapons.”

¶5 on its plate · `series.plate.scope %@`

Its plate does not print: “Regional emphasis over time”

Its plate does not print: “Arms Control and Disarmament · Nuclear Weapons · 1861–1993 · Colored by region · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM”

Its plate does not print: “The figure covers the 553 volumes published when FRUS Explorer checked online on December 5, 2026. It places each volume in the decade of the middle year it covers. Its colored bands divide each decade’s volumes among the regions they cover, as the legend shows, so they total 100 percent. A volume that covers several regions is split evenly among them.”

Its plate does not print: “This figure only counts the volumes in “Arms Control and Disarmament · Nuclear Weapons.” In this scope, the 1990s have one volume.”

```text
# Figure: Most-covered countries
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.geography.countries.title`

```text
# Grouped by: By country, volumes tagged
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.topCountries`

```text
# Dating: each volume counts in the decade of the middle year it covers. Its years are those in its title, narrowed to its documents’ own years where the two overlap. A volume whose title gives no year takes the year in its subseries’ name. Its regions come from the volume’s own subject tags. So these figures count volumes concerned with a region, not documents about it.
```

Line 10 of its CSV · `series.export.dating.geography`

Its CSV does not print: `# Figure: Regional emphasis over time`

Its CSV does not print: `# Grouped by: By coverage decade, share of volumes`

Its CSV does not print: `# Year range: 1861–1993`

Its CSV does not print: `# Dating: each volume counts in the decade of the middle year it covers. Its years are those in its title, narrowed to its documents’ own years where the two overlap. A volume whose title gives no year takes the year in its subseries’ name. Its regions come from the volume’s own subject tags. So these figures count volumes concerned with a region, not documents about it. In this scope, the 1990s have one volume.`

### Source provenance: Archival provenance over time

#### The figure's plate

> Archival provenance over time

¶1 · title · `series.provenance.trend.title`

> Arms Control and Disarmament · Nuclear Weapons · 1861–1993 · Colored by kind of collection · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `series.plate.coloring.kind` · `analytics.export.credit %@`

> The figure covers the source notes in the 478 volumes that carry them, as FRUS Explorer counted the series on December 23, 2026. It places each volume in the decade of the middle year it covers, from 1900 on. Its colored bands divide each decade’s source notes among the kinds of archival collection they cite, as the legend shows, so they total 100 percent.

¶3 · caveat · `series.plate.covers.sourceNotes.many %@ %@` · `series.plate.provenanceTrend.decades` · `series.plate.provenanceTrend.bands`

> FRUS Explorer sorted each source note by the kind of archival collection it cites. “Other Sources” marks a note it could not sort, not a missing one.

¶4 · caveat · `series.plate.provenance.sorted` · `series.plate.provenance.unsorted`

> This figure only counts the volumes in “Arms Control and Disarmament · Nuclear Weapons.” In this scope, the 1990s have one volume with source notes.

¶5 · caveat · `series.plate.scope %@` · `series.lastDecade.scoped.notes.one %@`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶6 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶7 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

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
# Dating: each source note counts in the decade of the middle year its volume covers. A volume’s years are those in its title, narrowed to its documents’ own years where the two overlap. The trend starts in 1900. The volumes for 1906 and earlier print no source notes. In this scope, the 1990s have one volume with source notes.
# Corpus: these figures come from the source notes of the whole published FRUS series, as counted on December 23, 2026: 478 volumes carry them. That count ships with FRUS Explorer, so the figures do not depend on which volumes you have indexed on this device, and they are available before you download anything.
# Scoped to Arms Control and Disarmament · Nuclear Weapons: every figure below is counted again from that subset’s volumes alone, so it cannot be compared with a whole-series export.
# Unit: 142,876 source notes that FRUS Explorer read. A source note is the citation naming where a document’s archival original was found. “Other Sources” marks a note FRUS Explorer could not sort, not a missing one.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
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
| 11 | `series.export.dating.provenance` · `series.lastDecade.scoped.notes.one %@` |
| 12 | `series.export.caveat.corpus.sourceNotes.many %@ %@` |
| 13 | `series.export.caveat.scope %@` |
| 14 | `series.export.caveat.provenanceNotes %@` |
| 15 | `provenance.method.frusText` |
| 17 | `analytics.export.attribution` |

### Source provenance: Overall provenance composition

Everything else is as above. What differs:

> Overall provenance composition

¶1 on its plate · `series.provenance.composition.title`

> Arms Control and Disarmament · Nuclear Weapons · Colored by kind of collection · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 on its plate · `series.plate.coloring.kind` · `analytics.export.credit %@`

> The figure covers the source notes in the 478 volumes that carry them, as FRUS Explorer counted the series on December 23, 2026. Each bar’s length is the number of those source notes that cite its kind of archival collection.

¶3 on its plate · `series.plate.covers.sourceNotes.many %@ %@` · `series.plate.composition.bars`

> This figure only counts the volumes in “Arms Control and Disarmament · Nuclear Weapons.”

¶5 on its plate · `series.plate.scope %@`

Its plate does not print: “Archival provenance over time”

Its plate does not print: “Arms Control and Disarmament · Nuclear Weapons · 1861–1993 · Colored by kind of collection · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM”

Its plate does not print: “The figure covers the source notes in the 478 volumes that carry them, as FRUS Explorer counted the series on December 23, 2026. It places each volume in the decade of the middle year it covers, from 1900 on. Its colored bands divide each decade’s source notes among the kinds of archival collection they cite, as the legend shows, so they total 100 percent.”

Its plate does not print: “This figure only counts the volumes in “Arms Control and Disarmament · Nuclear Weapons.” In this scope, the 1990s have one volume with source notes.”

```text
# Figure: Overall provenance composition
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.provenance.composition.title`

```text
# Grouped by: By provenance, across the whole span
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.composition`

```text
# Dating: each source note counts in the decade of the middle year its volume covers. A volume’s years are those in its title, narrowed to its documents’ own years where the two overlap. The trend starts in 1900. The volumes for 1906 and earlier print no source notes.
```

Line 10 of its CSV · `series.export.dating.provenance`

Its CSV does not print: `# Figure: Archival provenance over time`

Its CSV does not print: `# Grouped by: By coverage decade, share of source notes`

Its CSV does not print: `# Year range: 1861–1993`

Its CSV does not print: `# Dating: each source note counts in the decade of the middle year its volume covers. A volume’s years are those in its title, narrowed to its documents’ own years where the two overlap. The trend starts in 1900. The volumes for 1906 and earlier print no source notes. In this scope, the 1990s have one volume with source notes.`

### Source provenance: The documentary base by decade

Everything else is as above. What differs:

> The documentary base by decade

¶1 on its plate · `series.provenance.density.title`

> Arms Control and Disarmament · Nuclear Weapons · 1861–1993 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 on its plate · `analytics.export.range %lld %lld` · `analytics.export.credit %@`

> The figure covers the source notes in the 478 volumes that carry them, as FRUS Explorer counted the series on December 23, 2026. Each bar’s height is the number of source notes in the volumes whose middle year falls in its decade.

¶3 on its plate · `series.plate.covers.sourceNotes.many %@ %@` · `series.plate.density.bars`

> Volumes covering the 1970s, 1980s, and 1990s are still being published, so those decades will grow.

¶4 on its plate · `series.plate.density.growing`

> This figure only counts the volumes in “Arms Control and Disarmament · Nuclear Weapons.”

¶5 on its plate · `series.plate.scope %@`

Its plate does not print: “Archival provenance over time”

Its plate does not print: “Arms Control and Disarmament · Nuclear Weapons · 1861–1993 · Colored by kind of collection · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM”

Its plate does not print: “The figure covers the source notes in the 478 volumes that carry them, as FRUS Explorer counted the series on December 23, 2026. It places each volume in the decade of the middle year it covers, from 1900 on. Its colored bands divide each decade’s source notes among the kinds of archival collection they cite, as the legend shows, so they total 100 percent.”

Its plate does not print: “FRUS Explorer sorted each source note by the kind of archival collection it cites. “Other Sources” marks a note it could not sort, not a missing one.”

Its plate does not print: “This figure only counts the volumes in “Arms Control and Disarmament · Nuclear Weapons.” In this scope, the 1990s have one volume with source notes.”

```text
# Figure: The documentary base by decade
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.provenance.density.title`

```text
# Grouped by: By coverage decade, source notes
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.density`

```text
# Dating: each source note counts in the decade of the middle year its volume covers. A volume’s years are those in its title, narrowed to its documents’ own years where the two overlap. The trend starts in 1900. The volumes for 1906 and earlier print no source notes.
```

Line 11 of its CSV · `series.export.dating.provenance`

Its CSV does not print: `# Figure: Archival provenance over time`

Its CSV does not print: `# Grouped by: By coverage decade, share of source notes`

Its CSV does not print: `# Dating: each source note counts in the decade of the middle year its volume covers. A volume’s years are those in its title, narrowed to its documents’ own years where the two overlap. The trend starts in 1900. The volumes for 1906 and earlier print no source notes. In this scope, the 1990s have one volume with source notes.`

### Administrations: Documents per administration

#### The figure's plate

> Documents per administration

¶1 · title · `series.admin.docs.title`

> Arms Control and Disarmament · Nuclear Weapons · 1861–2026 · Colored by party · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `series.plate.coloring.party` · `analytics.export.credit %@`

> The figure covers the documents in the 553 volumes FRUS Explorer counted in the series on December 22, 2026. Each bar is a presidential administration, in the order they served. Its length counts the documents dated within that president’s term. Its color marks the president’s party, as the legend shows.

¶3 · caveat · `series.plate.covers.documents %@ %@` · `series.plate.admin.bars` · `series.plate.adminDocuments.length` · `series.plate.admin.party`

> Documents dated to a span of days, most of them editorial notes, are left out. The years shown decide which administrations appear. An administration keeps its full count even when only part of its term falls within those years.

¶4 · caveat · `series.plate.admin.spans.excluded` · `series.plate.admin.years`

> This figure only counts the volumes in “Arms Control and Disarmament · Nuclear Weapons.”

¶5 · caveat · `series.plate.scope %@`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶6 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶7 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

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
# Dating: each document is placed by the date range its editors gave it. The volumes record those dates at five hours behind UTC, so where the document’s own dateline names the same moment, its day is taken from the dateline; otherwise the day at five hours behind UTC stands. There is no fallback to the volume’s start year. An undated document is attributed to no administration and drops out.
# Corpus: these figures come from the documents of the whole published FRUS series, 553 volumes, as counted on December 22, 2026. That count ships with FRUS Explorer, so the figures do not depend on which volumes you have indexed on this device, and they are available before you download anything.
# Scoped to Arms Control and Disarmament · Nuclear Weapons: every figure below is counted again from that subset’s volumes alone, so it cannot be compared with a whole-series export.
# Year range: this selects which administrations appear, by whether the president’s term overlaps the range. It does not re-count documents. An administration shown here carries its full count even when only part of its term falls inside the range.
# Attribution: each document counts once, for the administration in office on its date. A document dated on the day the presidency changed counts once, for the president in office when it was written. If the document does not show when that was, it counts for the president who held office for most of that working day. These counts measure whose foreign policy the documents cover, not when the volumes were published.
# Documents dated to a span: excluded. Most of them are editorial notes. A volume whose only tie to an administration is such a document is left out too.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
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
| 11 | `series.export.dating.administration.v2` |
| 12 | `series.export.caveat.corpus.documents %@ %@` |
| 13 | `series.export.caveat.scope %@` |
| 14 | `series.export.caveat.adminYears` |
| 15 | `series.export.caveat.adminOnce` · `series.export.caveat.adminHandover` · `series.export.caveat.adminCoverage` |
| 16 | `series.export.caveat.adminSpans.excluded` |
| 17 | `provenance.method.frusText` |
| 19 | `analytics.export.attribution` |

### Administrations: Volumes per Year in Office

Everything else is as above. What differs:

> Volumes per Year in Office

¶1 on its plate · `series.admin.perYear.title = series.admin.perYear.y`

> The figure covers the 553 volumes FRUS Explorer counted in the series on December 22, 2026. Each bar is a presidential administration, in the order they served. Its length is the number of volumes that cover the administration, divided by the years of its term. Its color marks the president’s party, as the legend shows.

¶3 on its plate · `series.plate.covers.volumes %@ %@` · `series.plate.admin.bars` · `series.plate.adminPerYear.length` · `series.plate.admin.party`

> A volume that covers two terms counts in both. Documents dated to a span of days, most of them editorial notes, are left out. The years shown decide which administrations appear. An administration keeps its full count even when only part of its term falls within those years.

¶4 on its plate · `series.plate.adminPerYear.overlap` · `series.plate.admin.spans.excluded` · `series.plate.admin.years`

Its plate does not print: “Documents per administration”

Its plate does not print: “The figure covers the documents in the 553 volumes FRUS Explorer counted in the series on December 22, 2026. Each bar is a presidential administration, in the order they served. Its length counts the documents dated within that president’s term. Its color marks the president’s party, as the legend shows.”

Its plate does not print: “Documents dated to a span of days, most of them editorial notes, are left out. The years shown decide which administrations appear. An administration keeps its full count even when only part of its term falls within those years.”

```text
# Figure: Volumes per Year in Office
```

Line 3 of its CSV · `analytics.export.field.figure` · `series.admin.perYear.title = series.admin.perYear.y`

```text
# Grouped by: By administration, volumes per year in office
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `series.export.axis.adminPerYear`

Its CSV does not print: `# Figure: Documents per administration`

Its CSV does not print: `# Grouped by: By administration, documents`
