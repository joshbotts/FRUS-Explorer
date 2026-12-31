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

> FRUS Explorer counts the forms of a person’s name as one person, by matching each volume’s list of persons to the Office of the Historian’s records of people. A document with no date is left out, so these counts differ from Corpus Analytics’. FRUS editors tagged people in few volumes for the years before 1952, so people from those years are missing from these counts, or undercounted.

¶4 · caveat · `personAnalytics.plate.identity` · `personAnalytics.plate.undated` · `personAnalytics.export.sparseTagging`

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
# Grouped by: Ranked by documents that name them
# Scope: All indexed volumes
# Year range: 1861–1992
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: counts cover only the 3 volumes indexed on this device, not the entire FRUS series.
# Population: each count is of the dated documents that name the person. Corpus Analytics counts a document with no date in the first year its volume covers, and these charts leave it out. So counts from the two cannot be compared directly.
# Identity: FRUS Explorer groups mentions by its list of people, so the spellings and forms of one person’s name count as one person. The last column gives the address of the person’s entry in one volume’s list of persons on history.state.gov, the entry that most documents name the person by.
# FRUS editors tagged people in few volumes for the years before 1952, so people from those years are missing from these counts, or undercounted.
# FRUS Explorer read the text and editorial apparatus of the FRUS volumes. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer also matched the volumes to the Office of the Historian’s working data for people (its HistoryAtState/people repository) and its Principal Officers and Chiefs of Mission. The matching is FRUS Explorer’s own. Where FRUS Explorer found no match, it left the item unmatched rather than guess.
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
| 12 | `personAnalytics.export.caveat.identity.v2` · `personAnalytics.export.caveat.identity.entry` |
| 13 | `personAnalytics.export.sparseTagging` |
| 14 | `provenance.method.frusText.amongOthers` |
| 15 | `provenance.method.joined %@` · `provenance.partner.ohPeople` |
| 17 | `analytics.export.attribution` |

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
# Values: Raw count. A share is the period’s dated documents that name the person, divided by all of its dated documents in volumes whose editors tagged people. So a person does not seem to rise only because there are more documents.
```

Line 12 of its CSV · `personAnalytics.export.caveat.values %@`

Its CSV does not print: `# Figure: Most-Mentioned People`

Its CSV does not print: `# Grouped by: Ranked by documents that name them`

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

```text
# Identity: FRUS Explorer groups mentions by its list of people, so the spellings and forms of one person’s name count as one person.
```

Line 12 of its CSV · `personAnalytics.export.caveat.identity.v2`

Its CSV does not print: `# Figure: Most-Mentioned People`

Its CSV does not print: `# Grouped by: Ranked by documents that name them`

Its CSV does not print: `# Identity: FRUS Explorer groups mentions by its list of people, so the spellings and forms of one person’s name count as one person. The last column gives the address of the person’s entry in one volume’s list of persons on history.state.gov, the entry that most documents name the person by.`

## 2. By decade, as a share of documents

The trajectories by decade, as a percentage of documents.

### Mention Trajectories

#### The figure's plate

> Mention Trajectories

¶1 · title · `personAnalytics.comparison.heading`

> All indexed volumes · 1861–1992 · % of documents · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.scope.indexed` · `analytics.export.range %lld %lld` · `analytics.normalize.percent = analytics.axis.percentOfDocuments = personAnalytics.normalize.percent` · `analytics.export.credit %@`

> For each person in the legend, the figure counts the dated documents that name them in the 3 volumes this device has indexed. Each person has a line, colored and marked as the legend shows. A line’s height at each decade is the share of that decade’s dated documents that name the person, counting only the volumes whose editors tagged people.

¶3 · caveat · `personAnalytics.plate.trajectories %@` · `analytics.plate.volumes.device %@` · `personAnalytics.plate.trajectories.lines` · `personAnalytics.plate.trajectories.decade.share`

> FRUS Explorer counts the forms of a person’s name as one person, by matching each volume’s list of persons to the Office of the Historian’s records of people. A document with no date is left out, so these counts differ from Corpus Analytics’. FRUS editors tagged people in few volumes for the years before 1952, so a decade’s share can rest on one or two of them.

¶4 · caveat · `personAnalytics.plate.identity` · `personAnalytics.plate.undated` · `personAnalytics.export.fewVolumes.decade`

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
# Values: % of documents. A share is the period’s dated documents that name the person, divided by all of its dated documents in volumes whose editors tagged people. So a person does not seem to rise only because there are more documents.
# Population: each count is of the dated documents that name the person. Corpus Analytics counts a document with no date in the first year its volume covers, and these charts leave it out. So counts from the two cannot be compared directly.
# Identity: FRUS Explorer groups mentions by its list of people, so the spellings and forms of one person’s name count as one person. The last column gives the address of the person’s entry in one volume’s list of persons on history.state.gov, the entry that most documents name the person by.
# FRUS editors tagged people in few volumes for the years before 1952, so a decade’s share can rest on one or two of them.
# FRUS Explorer read the text and editorial apparatus of the FRUS volumes. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer also matched the volumes to the Office of the Historian’s working data for people (its HistoryAtState/people repository) and its Principal Officers and Chiefs of Mission. The matching is FRUS Explorer’s own. Where FRUS Explorer found no match, it left the item unmatched rather than guess.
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
| 12 | `personAnalytics.export.caveat.values %@` |
| 13 | `personAnalytics.export.caveat.dated` |
| 14 | `personAnalytics.export.caveat.identity.v2` · `personAnalytics.export.caveat.identity.entry` |
| 15 | `personAnalytics.export.fewVolumes.decade` |
| 16 | `provenance.method.frusText.amongOthers` |
| 17 | `provenance.method.joined %@` · `provenance.partner.ohPeople` |
| 19 | `analytics.export.attribution` |

## 3. As a share of documents, with one left out (row L206)

Someone chosen is named in a year, or a decade, with fewer than 15 dated documents in volumes whose editors tagged people, as Robert Lansing is in 1920: 3 of 7.

The second is a scope of one small volume. Its years all come after 1952, so the sentence on a year left out follows the one on what a share is of.

### Mention Trajectories, by year

Everything else is as above. What differs:

> For each person in the legend, the figure counts the dated documents that name them in the 3 volumes this device has indexed. Each person has a line, colored and marked as the legend shows. A line’s height at each year is the share of that year’s dated documents that name the person, counting only the volumes whose editors tagged people.

¶3 on its plate · `personAnalytics.plate.trajectories %@` · `analytics.plate.volumes.device %@` · `personAnalytics.plate.trajectories.lines` · `personAnalytics.plate.trajectories.year.share`

> FRUS Explorer counts the forms of a person’s name as one person, by matching each volume’s list of persons to the Office of the Historian’s records of people. A document with no date is left out, so these counts differ from Corpus Analytics’. FRUS editors tagged people in few volumes for the years before 1952, so a year’s share can rest on one or two of them. A year with fewer than 15 dated documents in such volumes has no share.

¶4 on its plate · `personAnalytics.plate.identity` · `personAnalytics.plate.undated` · `personAnalytics.export.fewVolumes.year` · `personAnalytics.export.noShare.year`

Its plate does not print: “For each person in the legend, the figure counts the dated documents that name them in the 3 volumes this device has indexed. Each person has a line, colored and marked as the legend shows. A line’s height at each decade is the share of that decade’s dated documents that name the person, counting only the volumes whose editors tagged people.”

Its plate does not print: “FRUS Explorer counts the forms of a person’s name as one person, by matching each volume’s list of persons to the Office of the Historian’s records of people. A document with no date is left out, so these counts differ from Corpus Analytics’. FRUS editors tagged people in few volumes for the years before 1952, so a decade’s share can rest on one or two of them.”

```text
# Grouped by: Year
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `analytics.axis.year`

```text
# FRUS editors tagged people in few volumes for the years before 1952, so a year’s share can rest on one or two of them. A year with fewer than 15 dated documents in such volumes has no share.
```

Line 15 of its CSV · `personAnalytics.export.fewVolumes.year` · `personAnalytics.export.noShare.year`

Its CSV does not print: `# Grouped by: Decade`

Its CSV does not print: `# FRUS editors tagged people in few volumes for the years before 1952, so a decade’s share can rest on one or two of them.`

### Mention Trajectories, by year, in a scope of later years

Everything else is as above. What differs:

> Foreign Relations of the United States, 1981–1988, Volume XVI, South America · 1981–1988 · % of documents · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 on its plate · `analytics.export.range %lld %lld` · `analytics.normalize.percent = analytics.axis.percentOfDocuments = personAnalytics.normalize.percent` · `analytics.export.credit %@`

> For each person in the legend, the figure counts the dated documents that name them in the 3 volumes this device has indexed. Each person has a line, colored and marked as the legend shows. A line’s height at each year is the share of that year’s dated documents that name the person, counting only the volumes whose editors tagged people. A year with fewer than 15 dated documents in such volumes has no share.

¶3 on its plate · `personAnalytics.plate.trajectories %@` · `analytics.plate.volumes.device %@` · `personAnalytics.plate.trajectories.lines` · `personAnalytics.plate.trajectories.year.share` · `personAnalytics.export.noShare.year`

> FRUS Explorer counts the forms of a person’s name as one person, by matching each volume’s list of persons to the Office of the Historian’s records of people. A document with no date is left out, so these counts differ from Corpus Analytics’.

¶4 on its plate · `personAnalytics.plate.identity` · `personAnalytics.plate.undated`

> This figure only counts the documents in “Foreign Relations of the United States, 1981–1988, Volume XVI, South America.”

¶5 on its plate · `personAnalytics.plate.scope %@`

Its plate does not print: “All indexed volumes · 1861–1992 · % of documents · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM”

Its plate does not print: “For each person in the legend, the figure counts the dated documents that name them in the 3 volumes this device has indexed. Each person has a line, colored and marked as the legend shows. A line’s height at each decade is the share of that decade’s dated documents that name the person, counting only the volumes whose editors tagged people.”

Its plate does not print: “FRUS Explorer counts the forms of a person’s name as one person, by matching each volume’s list of persons to the Office of the Historian’s records of people. A document with no date is left out, so these counts differ from Corpus Analytics’. FRUS editors tagged people in few volumes for the years before 1952, so a decade’s share can rest on one or two of them.”

```text
# Grouped by: Year
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `analytics.axis.year`

```text
# Scope: Foreign Relations of the United States, 1981–1988, Volume XVI, South America
```

Line 5 of its CSV · `analytics.export.field.scope`

```text
# Year range: 1981–1988
```

Line 6 of its CSV · `analytics.export.field.yearRange` · `analytics.export.range %lld %lld`

```text
# Values: % of documents. A share is the period’s dated documents that name the person, divided by all of its dated documents in volumes whose editors tagged people. So a person does not seem to rise only because there are more documents. A year with fewer than 15 dated documents in such volumes has no share.
```

Line 12 of its CSV · `personAnalytics.export.caveat.values %@` · `personAnalytics.export.noShare.year`

Its CSV does not print: `# Grouped by: Decade`

Its CSV does not print: `# Scope: All indexed volumes`

Its CSV does not print: `# Year range: 1861–1992`

Its CSV does not print: `# Values: % of documents. A share is the period’s dated documents that name the person, divided by all of its dated documents in volumes whose editors tagged people. So a person does not seem to rise only because there are more documents.`

Its CSV does not print: `# FRUS editors tagged people in few volumes for the years before 1952, so a decade’s share can rest on one or two of them.`

### Mention Trajectories, by decade

Everything else is as above. What differs:

> FRUS Explorer counts the forms of a person’s name as one person, by matching each volume’s list of persons to the Office of the Historian’s records of people. A document with no date is left out, so these counts differ from Corpus Analytics’. FRUS editors tagged people in few volumes for the years before 1952, so a decade’s share can rest on one or two of them. A decade with fewer than 15 dated documents in such volumes has no share.

¶4 on its plate · `personAnalytics.plate.identity` · `personAnalytics.plate.undated` · `personAnalytics.export.fewVolumes.decade` · `personAnalytics.export.noShare.decade`

Its plate does not print: “FRUS Explorer counts the forms of a person’s name as one person, by matching each volume’s list of persons to the Office of the Historian’s records of people. A document with no date is left out, so these counts differ from Corpus Analytics’. FRUS editors tagged people in few volumes for the years before 1952, so a decade’s share can rest on one or two of them.”

```text
# FRUS editors tagged people in few volumes for the years before 1952, so a decade’s share can rest on one or two of them. A decade with fewer than 15 dated documents in such volumes has no share.
```

Line 15 of its CSV · `personAnalytics.export.fewVolumes.decade` · `personAnalytics.export.noShare.decade`

Its CSV does not print: `# FRUS editors tagged people in few volumes for the years before 1952, so a decade’s share can rest on one or two of them.`
