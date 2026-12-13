# Proof: Person Analytics

<!-- Written by ExportProofTests (FRUSExplorerTests/FRUSCoreKit/ExportProofTests.swift). Do not edit it by hand: change the app's text, then run `swift test --filter ExportProofTests`, which rewrites it. -->

What a reader gets from Person Analytics: the ranking's figure and CSV written in full, then what the trajectories' and the relationship's differ by. The relationship draws no figure.

Person Analytics builds its statement in the kit (`PersonAnalyticsExport.provenance`), and this proof calls that builder as the view does.

Taken as given: the device's three indexed volumes, no scope, and the year range the screen opens with, 1861–1992.

Every export here was taken under one fixed host: FRUS Explorer 1.1, in English (United States), on 5 December 2026 at 12:00 UTC. A date's no-break spaces are written as spaces. Under each paragraph are its number (¶), what it is on the plate, and the keys of the strings it was built from, in order; a string of one short word, such as a count's noun, is named only where it stands alone.

## 1. As it opens

By year, in raw counts.

### Most-Mentioned People

#### The figure's plate

> Most-Mentioned People

¶1 · title · `personAnalytics.ranking.heading`

> All indexed volumes · 1861–1992 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.scope.indexed` · `analytics.export.range %lld %lld` · `analytics.export.credit %@`

> The figure ranks the people named most often in the dated documents in the 3 volumes this device has indexed. Each bar’s length is the number of those documents that name the person, as the editors marked the name.

¶3 · caveat · `personAnalytics.plate.ranking %@` · `analytics.plate.volumes.device %@` · `personAnalytics.plate.ranking.bars`

> FRUS Explorer counts the forms of a person’s name as one person, by matching each volume’s list of persons to the Office of the Historian’s records of people. A document with no date is left out, so these counts differ from Corpus Analytics’.

¶4 · caveat · `analytics.export.credit %@` · `personAnalytics.plate.identity` · `personAnalytics.plate.undated`

> Sources: Foreign Relations of the United States (public domain) and records of people, both from the Office of the Historian, U.S. Department of State.

¶5 · credit · `provenance.plate.source.ohPeople`

> The full method is in the CSV export and the exported image’s metadata.

¶6 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### The CSV's preamble

In a CSV's file, each line that begins with # is the #, then the line's text in a cell of its own, in quotation marks. The text alone is written here, after its #.

```text
# FRUS Explorer — analytics export
#
# Figure: Most-Mentioned People
# Grouped by: Ranked by mentions
# Scope: All indexed volumes
# Year range: 1861–1992
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: counts cover only the 3 volumes indexed on this device, not the entire FRUS series.
# Population: person mentions are counted in dated documents only. The Corpus Analytics charts fall back to the volume’s start year for undated documents; these charts do not. Counts from the two views are therefore not directly comparable.
# Identity: FRUS Explorer groups mentions by its list of people, so the spellings and forms of one person’s name count as one person. The person id column gives each person one number.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer produced this by matching the FRUS volumes to the Office of the Historian's working data for people (its HistoryAtState/people repository) and its Principal Officers and Chiefs of Mission. The matching is FRUS Explorer's own. A record it could not match is left out rather than matched wrongly.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `personAnalytics.ranking.heading` |
| 4 | `analytics.export.field.groupedBy` · `personAnalytics.export.axis.ranking` |
| 5 | `analytics.export.field.scope` · `analytics.export.scope.indexed` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 10 | `analytics.export.caveat.corpus %@` |
| 11 | `personAnalytics.export.caveat.dated` |
| 12 | `personAnalytics.export.caveat.identity` |
| 13 | `provenance.method.frusText` |
| 14 | `analytics.export.credit %@` · `provenance.method.joined %@` · `provenance.partner.ohPeople` |
| 16 | `analytics.export.attribution` |

### Mention Trajectories

Everything else is as above. What differs:

> Mention Trajectories

¶1 on its plate · `personAnalytics.comparison.heading`

> All indexed volumes · 1861–1992 · Raw count · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 on its plate · `analytics.export.scope.indexed` · `analytics.export.range %lld %lld` · `analytics.normalize.raw = personAnalytics.normalize.raw` · `analytics.export.credit %@`

> For each person in the legend, the figure counts the dated documents that name them in the 3 volumes this device has indexed. Each person has a line, colored and marked as the legend shows. A line’s height at each year is the number of those documents dated in it.

¶3 on its plate · `personAnalytics.plate.trajectories %@` · `analytics.plate.volumes.device %@` · `personAnalytics.plate.trajectories.lines` · `personAnalytics.plate.trajectories.year`

Its plate does not print: “Most-Mentioned People”

Its plate does not print: “All indexed volumes · 1861–1992 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM”

Its plate does not print: “The figure ranks the people named most often in the dated documents in the 3 volumes this device has indexed. Each bar’s length is the number of those documents that name the person, as the editors marked the name.”

```text
# Figure: Mention Trajectories
```

Line 3 of its CSV · `analytics.export.field.figure` · `personAnalytics.comparison.heading`

```text
# Grouped by: Year
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `analytics.axis.year`

```text
# Values: Raw count
```

Line 7 of its CSV · `analytics.export.field.values` · `analytics.normalize.raw = personAnalytics.normalize.raw`

```text
# Values: Raw count. A share is that period’s matching documents divided by all indexed documents in the same period, so a growing corpus does not read as a rising term.
```

Line 12 of its CSV · `analytics.export.caveat.values %@`

Its CSV does not print: `# Figure: Most-Mentioned People`

Its CSV does not print: `# Grouped by: Ranked by mentions`

### Relationship Dynamics

Everything else is as above. What differs:

```text
# Figure: Relationship Dynamics
```

Line 3 of its CSV · `analytics.export.field.figure` · `personAnalytics.relationship.heading`

```text
# Grouped by: Year
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `analytics.axis.year`

Its CSV does not print: `# Figure: Most-Mentioned People`

Its CSV does not print: `# Grouped by: Ranked by mentions`

## 2. By decade, as a share of documents

The trajectories by decade, as a percentage of documents. The CSV carries a caveat on decade shares that the figure's plate does not.

### Mention Trajectories

#### The figure's plate

> Mention Trajectories

¶1 · title · `personAnalytics.comparison.heading`

> All indexed volumes · 1861–1992 · % of documents · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.scope.indexed` · `analytics.export.range %lld %lld` · `analytics.normalize.percent = analytics.axis.percentOfDocuments = personAnalytics.normalize.percent` · `analytics.export.credit %@`

> For each person in the legend, the figure counts the dated documents that name them in the 3 volumes this device has indexed. Each person has a line, colored and marked as the legend shows. A line’s height at each decade is the average of the person’s yearly shares, over only the years that name them.

¶3 · caveat · `personAnalytics.plate.trajectories %@` · `analytics.plate.volumes.device %@` · `personAnalytics.plate.trajectories.lines` · `personAnalytics.plate.trajectories.decade.share`

> FRUS Explorer counts the forms of a person’s name as one person, by matching each volume’s list of persons to the Office of the Historian’s records of people. A document with no date is left out, so these counts differ from Corpus Analytics’.

¶4 · caveat · `analytics.export.credit %@` · `personAnalytics.plate.identity` · `personAnalytics.plate.undated`

> Sources: Foreign Relations of the United States (public domain) and records of people, both from the Office of the Historian, U.S. Department of State.

¶5 · credit · `provenance.plate.source.ohPeople`

> The full method is in the CSV export and the exported image’s metadata.

¶6 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Mention Trajectories
# Grouped by: Decade
# Scope: All indexed volumes
# Year range: 1861–1992
# Values: % of documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: counts cover only the 3 volumes indexed on this device, not the entire FRUS series.
# Values: % of documents. A share is that period’s matching documents divided by all indexed documents in the same period, so a growing corpus does not read as a rising term.
# Population: person mentions are counted in dated documents only. The Corpus Analytics charts fall back to the volume’s start year for undated documents; these charts do not. Counts from the two views are therefore not directly comparable.
# Identity: FRUS Explorer groups mentions by its list of people, so the spellings and forms of one person’s name count as one person. The person id column gives each person one number.
# Decade shares: the share plotted for a decade is the average of the yearly shares for the years this person was tagged. Years with no tags are dropped from that average rather than counted as zero. The “Dated documents in period” column, by contrast, sums every year of the decade. So dividing this file’s columns gives the decade’s own share, which can be far lower than the plotted value. Someone tagged in one year of a decade plots that single year’s share for the whole decade. Use the columns for the decade’s share and the plotted value for the average across the tagged years. They answer different questions.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer produced this by matching the FRUS volumes to the Office of the Historian's working data for people (its HistoryAtState/people repository) and its Principal Officers and Chiefs of Mission. The matching is FRUS Explorer's own. A record it could not match is left out rather than matched wrongly.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `personAnalytics.comparison.heading` |
| 4 | `analytics.export.field.groupedBy` · `analytics.axis.decade` |
| 5 | `analytics.export.field.scope` · `analytics.export.scope.indexed` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.values` · `analytics.normalize.percent = analytics.axis.percentOfDocuments = personAnalytics.normalize.percent` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 11 | `analytics.export.caveat.corpus %@` |
| 12 | `analytics.export.caveat.values %@` |
| 13 | `personAnalytics.export.caveat.dated` |
| 14 | `personAnalytics.export.caveat.identity` |
| 15 | `personAnalytics.export.caveat.decadeShare` |
| 16 | `provenance.method.frusText` |
| 17 | `analytics.export.credit %@` · `provenance.method.joined %@` · `provenance.partner.ohPeople` |
| 19 | `analytics.export.attribution` |
