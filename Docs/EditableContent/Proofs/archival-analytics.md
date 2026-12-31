# Proof: Archival Analytics

<!-- Written by ExportProofTests (FRUSExplorerTests/FRUSCoreKit/ExportProofTests.swift). Do not edit it by hand: change the app's text, then run `swift test --filter ExportProofTests`, which rewrites it. -->

What a reader gets from Archival Analytics: the ranking's figure and CSV, and the CSVs of the reader's library, the network, the flows and a collection's timeline, which draw no figure.

Read from the bundled files: manifest.json, collection-authority.json, collection-usage-index.json, external-citation-index.json, provenance-flow-index.json, decimal-class-labels.json, subject-numeric-labels.json and source-provenance-index.json.

Taken as given: the device has indexed the working corpus's three volumes, frus1961-63v05, frus1961-63v14, frus1961-63v15; and the library's two counts, which the device's index answers, are the bundled source-provenance index's for those volumes.

Every export here was taken under one fixed host: FRUS Explorer 1.1, in English (United States), on 5 December 2026 at 12:00 UTC. A date's no-break spaces are written as spaces. Under each paragraph are its number (¶), what it is on the plate, and the keys of the strings it was built from, in order; a string of one short word, such as a count's noun, is named only where it stands alone.

## 1. The ranking as it opens

Collections and Documents, in the 1948–1960 era, with Central Files hidden.

### Top collections by era

#### The figure's plate

> Named collections by era — 1948–1960

¶1 · title · `archival.export.title.ranking %@ %@`

> 1948–1960 · Colored by custodian · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `archival.plate.coloring.custodian` · `analytics.export.credit %@`

> The figure covers the 122 volumes whose middle year falls in 1948–1960, of the 553 volumes FRUS Explorer counted in the series on December 22, 2026. A bar’s length is the number of documents whose source note names its collection. A bar’s color marks its collection’s custodian, as the legend shows. The ranking leaves out the Central Files cited without years, since a bar of 12,017 documents would flatten the scale.

¶3 · caveat · `archival.plate.ranking.covers.series %@ %@ %@ %@` · `archival.plate.ranking.length.documents %@` · `archival.plate.ranking.color` · `archival.plate.ranking.umbrella %@`

> These counts show where the editors drew documents from, not what an archive holds. FRUS Explorer matches collections by name, so two spellings can make two bars.

¶4 · caveat · `archival.plate.ranking.shows` · `archival.plate.ranking.grouping`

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
# Figure: Named collections by era — 1948–1960
# Grouped by: Collection
# Scope: 1948–1960
# Year range: 1948–1960
# Counting: Documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: these figures cover the whole published FRUS series, 553 volumes, as counted on December 22, 2026. They come from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device.
# Method: these figures come from the source note on each published FRUS document. That note is the citation naming where the editors found the archival original. They record where the editors drew documents from, not what the archives themselves hold. Collections are grouped across volumes by name. When two spellings of one name fail to merge, a single body of records appears twice under nearby names.
# What is counted: the documents whose own source note names the collection.
# Coverage is uneven by era. Through 1947, nine in ten source notes name a central-file class, and few name a collection. After 1976 almost none names a class, and about half name a presidential library. A short table usually means that the era’s source notes name the other kind.
# Withheld: the Central Files cited without years, which 12,017 documents in these volumes name. Central Files cited with their years, such as Central Files 1964–66, are ranked like any other collection.
# Scope: the 122 volumes whose middle year falls in 1948–1960. Their source notes name 698 collections, and this table has the 12 with the most documents.
# Of the 59,736 source notes in these volumes, this table’s rows account for 5,826. The rest name the Central Files left out above, a collection further down the ranking, a central-file class, or nothing FRUS Explorer recognizes.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `archival.export.title.ranking %@ %@` |
| 4 | `analytics.export.field.groupedBy` · `archival.export.axis.collection = archival.export.axis.collections` |
| 5 | `analytics.export.field.scope` · `analytics.export.range %lld %lld` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `archival.weight.documents` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 11 | `archival.export.caveat.corpus.counted %@ %@` |
| 12 | `archival.export.caveat.base` |
| 13 | `archival.export.caveat.counted.documents.collections` |
| 14 | `archival.export.caveat.coverage` |
| 15 | `archival.export.caveat.withheld.counted.many %@` |
| 16 | `archival.export.caveat.scope.v3 %@ %@` · `archival.export.caveat.scope.notes.many %@` · `archival.export.caveat.scope.has.documents %@` |
| 17 | `archival.export.caveat.notes.account.many %@ %@` · `archival.export.caveat.notes.rest %@` · `archival.export.caveat.notes.rest.umbrella` · `archival.export.caveat.notes.rest.collection.further` · `archival.export.caveat.notes.rest.class` · `archival.export.caveat.notes.rest.nothing` |
| 18 | `provenance.method.frusText` |
| 20 | `analytics.export.attribution` |

## 2. Another era

The same, in the 1961–1968 era.

### Top collections by era

#### The figure's plate

> Named collections by era — 1961–1968

¶1 · title · `archival.export.title.ranking %@ %@`

> 1961–1968 · Colored by custodian · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `archival.plate.coloring.custodian` · `analytics.export.credit %@`

> The figure covers the 64 volumes whose middle year falls in 1961–1968, of the 553 volumes FRUS Explorer counted in the series on December 22, 2026. A bar’s length is the number of documents whose source note names its collection. A bar’s color marks its collection’s custodian, as the legend shows. The ranking leaves out the Central Files cited without years, which 6,786 documents name.

¶3 · caveat · `archival.plate.ranking.covers.series %@ %@ %@ %@` · `archival.plate.ranking.length.documents %@` · `archival.plate.ranking.color` · `archival.ranking.umbrella.counted.many %@`

> These counts show where the editors drew documents from, not what an archive holds. FRUS Explorer matches collections by name, so two spellings can make two bars.

¶4 · caveat · `archival.plate.ranking.shows` · `archival.plate.ranking.grouping`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶5 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶6 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Named collections by era — 1961–1968
# Grouped by: Collection
# Scope: 1961–1968
# Year range: 1961–1968
# Counting: Documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: these figures cover the whole published FRUS series, 553 volumes, as counted on December 22, 2026. They come from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device.
# Method: these figures come from the source note on each published FRUS document. That note is the citation naming where the editors found the archival original. They record where the editors drew documents from, not what the archives themselves hold. Collections are grouped across volumes by name. When two spellings of one name fail to merge, a single body of records appears twice under nearby names.
# What is counted: the documents whose own source note names the collection.
# Coverage is uneven by era. Through 1947, nine in ten source notes name a central-file class, and few name a collection. After 1976 almost none names a class, and about half name a presidential library. A short table usually means that the era’s source notes name the other kind.
# Withheld: the Central Files cited without years, which 6,786 documents in these volumes name. Central Files cited with their years, such as Central Files 1964–66, are ranked like any other collection.
# Scope: the 64 volumes whose middle year falls in 1961–1968. Their source notes name 473 collections, and this table has the 12 with the most documents.
# Of the 22,809 source notes in these volumes, this table’s rows account for 10,106. The rest name the Central Files left out above, a collection further down the ranking, a central-file class, or nothing FRUS Explorer recognizes.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `archival.export.title.ranking %@ %@` |
| 4 | `analytics.export.field.groupedBy` · `archival.export.axis.collection = archival.export.axis.collections` |
| 5 | `analytics.export.field.scope` · `analytics.export.range %lld %lld` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `archival.weight.documents` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 11 | `archival.export.caveat.corpus.counted %@ %@` |
| 12 | `archival.export.caveat.base` |
| 13 | `archival.export.caveat.counted.documents.collections` |
| 14 | `archival.export.caveat.coverage` |
| 15 | `archival.export.caveat.withheld.counted.many %@` |
| 16 | `archival.export.caveat.scope.v3 %@ %@` · `archival.export.caveat.scope.notes.many %@` · `archival.export.caveat.scope.has.documents %@` |
| 17 | `archival.export.caveat.notes.account.many %@ %@` · `archival.export.caveat.notes.rest %@` · `archival.export.caveat.notes.rest.umbrella` · `archival.export.caveat.notes.rest.collection.further` · `archival.export.caveat.notes.rest.class` · `archival.export.caveat.notes.rest.nothing` |
| 18 | `provenance.method.frusText` |
| 20 | `analytics.export.attribution` |

## 3. Central-file classes by volumes

Central-file classes weighted by volumes, in the 1961–1968 era.

### Top central-file classes by era

#### The figure's plate

> Central-file classes by era — 1961–1968

¶1 · title · `archival.export.title.ranking %@ %@` · `archival.lens.centralFileClasses`

> 1961–1968 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `analytics.export.credit %@`

> The figure covers the 64 volumes whose middle year falls in 1961–1968, of the 553 volumes FRUS Explorer counted in the series on December 22, 2026. A bar’s length is the number of these volumes that name its central-file class.

¶3 · caveat · `archival.plate.ranking.covers.series %@ %@ %@ %@` · `archival.plate.ranking.length.volumes %@` · `archival.network.kind.class = archival.plate.unit.class`

> These counts show where the editors drew documents from, not what an archive holds. FRUS Explorer counts a subject-numeric file under its category and number, so POL 27 VIET S counts as POL 27.

¶4 · caveat · `archival.plate.ranking.shows` · `archival.plate.ranking.grain`

> FRUS Explorer read the text and editorial apparatus of the FRUS volumes. Where a value comes from printed prose, FRUS Explorer extracted it.

¶5 · caveat · `provenance.method.frusText.amongOthers`

> FRUS Explorer also matched the volumes to the State Department’s decimal classification schedule. The matching is FRUS Explorer’s own. Where FRUS Explorer found no match, it left the item unmatched rather than guess.

¶6 · caveat · `provenance.method.joined %@` · `provenance.partner.stateSchedule`

> Foreign Relations of the United States, published by the Office of the Historian, U.S. Department of State. Public domain.

¶7 · credit · `analytics.export.plateAttribution`

> The full method is in the CSV export and the exported image’s metadata.

¶8 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Central-file classes by era — 1961–1968
# Grouped by: Central-file class
# Scope: 1961–1968
# Year range: 1961–1968
# Counting: Volumes
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: these figures cover the whole published FRUS series, 553 volumes, as counted on December 22, 2026. They come from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device.
# Method: these figures come from the source note on each published FRUS document. That note is the citation naming where the editors found the archival original. They record where the editors drew documents from, not what the archives themselves hold. Collections are grouped across volumes by name. When two spellings of one name fail to merge, a single body of records appears twice under nearby names.
# What is counted: the volumes whose source notes name the class.
# Coverage is uneven by era. Through 1947, nine in ten source notes name a central-file class, and few name a collection. After 1976 almost none names a class, and about half name a presidential library. A short table usually means that the era’s source notes name the other kind.
# Scope: the 64 volumes whose middle year falls in 1961–1968. Their source notes name 928 classes, and this table has the 12 that the most volumes name.
# Grain: the chart groups central files one level deep. A decimal file number, such as 763.72, counts as itself. A subject-numeric file counts under its category and number, so POL 27 VIET S and POL 27 ARAB-ISR both count under POL 27. A file with no number counts under its category alone, so POL US-USSR counts under POL. FRUS Explorer lists the files in each group, with their counts, under the chart. A volume that cites two files in one group counts once for that group.
# FRUS Explorer read the text and editorial apparatus of the FRUS volumes. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer also matched the volumes to the State Department’s decimal classification schedule. The matching is FRUS Explorer’s own. Where FRUS Explorer found no match, it left the item unmatched rather than guess.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `archival.export.title.ranking %@ %@` · `archival.lens.centralFileClasses` |
| 4 | `analytics.export.field.groupedBy` · `archival.export.axis.class` |
| 5 | `analytics.export.field.scope` · `analytics.export.range %lld %lld` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `archival.weight.volumes` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 11 | `archival.export.caveat.corpus.counted %@ %@` |
| 12 | `archival.export.caveat.base` |
| 13 | `archival.export.caveat.counted.volumes.classes` |
| 14 | `archival.export.caveat.coverage` |
| 15 | `archival.export.caveat.scope.v3 %@ %@` · `archival.export.caveat.scope.notes.many %@` · `archival.export.caveat.scope.has.volumes %@` |
| 16 | `archival.export.caveat.grain.v2` |
| 17 | `provenance.method.frusText.amongOthers` |
| 18 | `provenance.method.joined %@` · `provenance.partner.stateSchedule` |
| 20 | `analytics.export.attribution` |

## 4. Your library

The Library mode's three charts, over the device's three volumes.

### Where your documents come from

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Where your documents come from
# Grouped by: Kind of source
# Scope: Your indexed volumes
# Counting: Source notes
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: counts cover only the 3 volumes indexed on this device, not the entire FRUS series.
# Method: these figures come from the source note on each published FRUS document. That note is the citation naming where the editors found the archival original. They record where the editors drew documents from, not what the archives themselves hold. Collections are grouped across volumes by name. When two spellings of one name fail to merge, a single body of records appears twice under nearby names.
# Scope: counted from what you have indexed on this device. That is 794 source notes across the 3 indexed volumes that carry them, out of the 553 volumes FRUS Explorer offers.
# These figures change as you index more volumes. Do not compare them with the figures for the whole series.
# Unit: a source note is not a document. Only documents whose editors recorded where the original was found are counted, so this total is smaller than the indexed document count.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `archival.library.composition.title` |
| 4 | `analytics.export.field.groupedBy` · `archival.export.axis.composition` |
| 5 | `analytics.export.field.scope` · `archival.export.scope.library` |
| 6 | `analytics.export.field.counting` · `archival.export.unit.notes` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 10 | `analytics.export.caveat.corpus %@` |
| 11 | `archival.export.caveat.base` |
| 12 | `archival.export.caveat.library.offered.many %@ %@ %@` |
| 13 | `archival.export.caveat.library.partial` |
| 14 | `archival.export.caveat.notes` |
| 15 | `provenance.method.frusText` |
| 17 | `analytics.export.attribution` |

### Citation forms across your volumes

Everything else is as above. What differs:

```text
# Figure: Citation forms across your volumes
```

Line 3 of its CSV · `analytics.export.field.figure` · `archival.library.bands.title`

```text
# Grouped by: Era and kind of source
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `archival.export.axis.bands`

Its CSV does not print: `# Figure: Where your documents come from`

Its CSV does not print: `# Grouped by: Kind of source`

### Your most-cited collections

Everything else is as above. What differs:

```text
# Figure: Your most-cited collections
```

Line 3 of its CSV · `analytics.export.field.figure` · `archival.library.collections.title`

```text
# Grouped by: Collection
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `archival.export.axis.collection = archival.export.axis.collections`

Its CSV does not print: `# Figure: Where your documents come from`

Its CSV does not print: `# Grouped by: Kind of source`

## 5. A collection's network

The Network mode focused on the Whitman File, linked by shared volumes above a quarter of its strongest link, with Central Files collapsed, as it opens.

### The network's CSV

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Collections cited in the same volumes as Whitman File
# Grouped by: Collection
# Scope: Whole corpus
# Counting: Shared volumes
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: these figures cover the whole published FRUS series, 553 volumes, as counted on December 22, 2026. They come from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device.
# Method: these figures come from the source note on each published FRUS document. That note is the citation naming where the editors found the archival original. They record where the editors drew documents from, not what the archives themselves hold. Collections are grouped across volumes by name. When two spellings of one name fail to merge, a single body of records appears twice under nearby names.
# What a link means: the same volumes cite both collections. It does not mean that the same documents do, since FRUS Explorer counts each document under one collection. Shared documents takes, for each volume that cites both, the smaller of the two collections’ document counts, and adds these up. A blank cell means that the count is not known, because FRUS Explorer matched no document to one of the two, or could not read its counts.
# Scope: this table lists the 18 partners that the graph drew, six at most for each custodian. Of the 511 collections that share two or more volumes with Whitman File, 38 had a link at least 25% as strong as the strongest.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `archival.export.title.network.v2 %@` |
| 4 | `analytics.export.field.groupedBy` · `archival.export.axis.collection = archival.export.axis.collections` |
| 5 | `analytics.export.field.scope` · `analytics.export.scope.wholeCorpus` |
| 6 | `analytics.export.field.counting` · `archival.measure.sharedVolumes` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 10 | `archival.export.caveat.corpus.counted %@ %@` |
| 11 | `archival.export.caveat.base` |
| 12 | `archival.export.caveat.network.link` |
| 13 | `archival.export.caveat.network.scope.some %@ %@ %@ %@ %@` |
| 14 | `provenance.method.frusText` |
| 16 | `analytics.export.attribution` |

## 6. The flows

The Flows mode across the series, on its four layers, one central file's, and one collection's central files.

### The pairs with the most references

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: The pairs with the most references
# Grouped by: Pair of collections
# Scope: Whole corpus
# Counting: References
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: these figures cover the whole published FRUS series, 553 volumes, as counted on December 30, 2026. They come from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device.
# Read this first: of these references, 94.6% are footnotes. A row describes how the editors annotated. While annotating material from one collection, they pointed the reader to material from another. It is not a relationship between the archives themselves.
# Coverage: of the 553 volumes counted, 317 have a reference from one collection to another. Most volumes that cover the years before 1945 have none, because their source notes name no collection. The figures carry no document dates: the stored data is a pair of archival units and a count. You cannot narrow this view to a period.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `archival.flows.top.title` |
| 4 | `analytics.export.field.groupedBy` · `archival.export.axis.flows.top` |
| 5 | `analytics.export.field.scope` · `analytics.export.scope.wholeCorpus` |
| 6 | `analytics.export.field.counting` · `archival.export.unit.references` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 10 | `archival.export.caveat.corpus.counted %@ %@` |
| 11 | `archival.export.caveat.flows.footnotes %@` |
| 12 | `archival.export.caveat.flows.coverage.v3.many` |
| 13 | `provenance.method.frusText` |
| 15 | `analytics.export.attribution` |

### The pairs with the most citations to unprinted material

Everything else is as above. What differs:

```text
# Figure: The pairs with the most citations to unprinted material
```

Line 3 of its CSV · `analytics.export.field.figure` · `archival.flows.top.title.unprinted`

```text
# Corpus: these figures cover the whole published FRUS series, 553 volumes, as counted on December 22, 2026. They come from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device.
```

Line 10 of its CSV · `archival.export.caveat.corpus.counted %@ %@`

```text
# Read this first: each row counts citations, in the editors’ footnotes, to archival material FRUS did not print. A row says the editors, working on material from one collection, told the reader that something unprinted is in another. It is not a relationship between the archives and not a count of documents held anywhere. FRUS Explorer found 19,612 citations, and matched 18,967 of them to a known collection.
```

Line 11 of its CSV · `archival.export.caveat.flows.unprinted.claim %@ %@`

```text
# Scope: citations to State Department lot files and to collections in the presidential libraries, two ways of filing that emerged after 1945. Citations to central-file numbers are not in this table. Of the 553 volumes counted, 287 have a citation that FRUS Explorer matched, and they cover 1939 to 1991.
```

Line 12 of its CSV · `archival.export.caveat.flows.unprinted.scope.v3` · `archival.export.caveat.flows.unprinted.volumes.many`

```text
# Method: of these citations, 7.8% come from an “Ibid.” that refers back to an archive named earlier. FRUS Explorer follows that back as a reader would, so the result is a reading, not a quotation.
```

Line 13 of its CSV · `archival.export.caveat.flows.unprinted.ibid %@`

Its CSV does not print: `# Figure: The pairs with the most references`

Its CSV does not print: `# Corpus: these figures cover the whole published FRUS series, 553 volumes, as counted on December 30, 2026. They come from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device.`

Its CSV does not print: `# Read this first: of these references, 94.6% are footnotes. A row describes how the editors annotated. While annotating material from one collection, they pointed the reader to material from another. It is not a relationship between the archives themselves.`

Its CSV does not print: `# Coverage: of the 553 volumes counted, 317 have a reference from one collection to another. Most volumes that cover the years before 1945 have none, because their source notes name no collection. The figures carry no document dates: the stored data is a pair of archival units and a count. You cannot narrow this view to a period.`

### The pairs of central files with the most references

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: The pairs of central files with the most references
# Grouped by: Pair of central files
# Scope: Whole corpus
# Counting: References
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: these figures cover the whole published FRUS series, 553 volumes, as counted on December 30, 2026. They come from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device.
# Read this first: of all the references between printed documents, 94.6% are footnotes. A row describes how the editors annotated. While annotating a document from one central file, they pointed the reader to a document from another. It is not a relationship between the files themselves.
# Coverage: of the 553 volumes counted, 370 have a reference from one of the State Department’s central files to another. A file is a number of the decimal file, such as 793.94, or a designation of the Subject-Numeric File that replaced it in 1963, such as POL 27 VIET S. The figures carry no document dates: the stored data is a pair of files and a count. You cannot narrow this view to a period.
# Excluded: 39,832 references from one document to another in the same file. This table counts only references between files.
# Names: FRUS Explorer reads what a file’s number means from the State Department’s filing manuals, for the years of the volumes that cite the file. The number 00 is The World, for a file that is not about one particular country. FRUS Explorer names the files of the two World Wars for the war. Where the manuals for those years differ, the name is what they agree on, which is often the country alone. FRUS Explorer names the files on countries’ political relations, trade, claims, and internal affairs, on extradition, and on the protection of citizens abroad. Most files with no name are on other subjects, such as conferences, embassies, and the U.S. government’s own offices. For some, the manuals disagree or do not list the file.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `archival.flows.top.title.files` |
| 4 | `analytics.export.field.groupedBy` · `archival.export.axis.centralFilePair` |
| 5 | `analytics.export.field.scope` · `analytics.export.scope.wholeCorpus` |
| 6 | `analytics.export.field.counting` · `archival.export.unit.references` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 10 | `archival.export.caveat.corpus.counted %@ %@` |
| 11 | `archival.export.caveat.flows.files.footnotes %@` |
| 12 | `archival.export.caveat.flows.files.coverage.many` |
| 13 | `archival.export.caveat.flows.files.inside.many` |
| 14 | `archival.export.caveat.flows.files.names` |
| 15 | `provenance.method.frusText` |
| 17 | `analytics.export.attribution` |

### 793.94, China and Japan — Outgoing

Everything else is as above. What differs:

```text
# Figure: 793.94, China and Japan — Outgoing
```

Line 3 of its CSV · `analytics.export.field.figure` · `archival.classLabel.relations %@ %@`

```text
# Grouped by: Central file
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `archival.export.axis.centralFile`

```text
# Scope: 793.94, China and Japan
```

Line 5 of its CSV · `analytics.export.field.scope` · `archival.classLabel.relations %@ %@`

```text
# Excluded: 962 references from one document in this file to another. This table counts only references between files.
```

Line 13 of its CSV · `archival.export.caveat.flows.files.sameFile.many`

Its CSV does not print: `# Figure: The pairs of central files with the most references`

Its CSV does not print: `# Grouped by: Pair of central files`

Its CSV does not print: `# Scope: Whole corpus`

Its CSV does not print: `# Excluded: 39,832 references from one document to another in the same file. This table counts only references between files.`

### The pairs with the most references, between collections and central files

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: The pairs with the most references
# Grouped by: Pair of a collection and a central file
# Scope: Whole corpus
# Counting: References
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: these figures cover the whole published FRUS series, 553 volumes, as counted on December 30, 2026. They come from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device.
# Read this first: of all the references between printed documents, 94.6% are footnotes. A row describes how the editors annotated. While annotating a document from a collection, they pointed the reader to a document from a central file, or the other way around. It is not a relationship between the records themselves.
# Coverage: of the 553 volumes counted, 322 have a reference between a collection and one of the State Department’s central files. A file is a number of the decimal file, such as 793.94, or a designation of the Subject-Numeric File that replaced it in 1963, such as POL 27 VIET S. The figures carry no document dates: the stored data is a collection, a file, and a count. You cannot narrow this view to a period.
# Counted: a document counts under a central file where its source note gives the file’s number, and under its collection where the note gives no number. Many notes name the State Department’s Central Files and give a number too. The table of references between collections counts those documents under the Central Files.
# Names: FRUS Explorer reads what a file’s number means from the State Department’s filing manuals, for the years of the volumes that cite the file. The number 00 is The World, for a file that is not about one particular country. FRUS Explorer names the files of the two World Wars for the war. Where the manuals for those years differ, the name is what they agree on, which is often the country alone. FRUS Explorer names the files on countries’ political relations, trade, claims, and internal affairs, on extradition, and on the protection of citizens abroad. Most files with no name are on other subjects, such as conferences, embassies, and the U.S. government’s own offices. For some, the manuals disagree or do not list the file.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `archival.flows.top.title` |
| 4 | `analytics.export.field.groupedBy` · `archival.export.axis.collectionFilePair` |
| 5 | `analytics.export.field.scope` · `analytics.export.scope.wholeCorpus` |
| 6 | `analytics.export.field.counting` · `archival.export.unit.references` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 10 | `archival.export.caveat.corpus.counted %@ %@` |
| 11 | `archival.export.caveat.flows.crossing.footnotes %@` |
| 12 | `archival.export.caveat.flows.crossing.coverage.many` |
| 13 | `archival.export.caveat.flows.crossing.counted` |
| 14 | `archival.export.caveat.flows.files.names` |
| 15 | `provenance.method.frusText` |
| 17 | `analytics.export.attribution` |

### National Security File — Outgoing

Everything else is as above. What differs:

```text
# Figure: National Security File — Outgoing
```

Line 3 of its CSV · `analytics.export.field.figure`

```text
# Grouped by: Central file
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `archival.export.axis.centralFile`

```text
# Scope: National Security File
```

Line 5 of its CSV · `analytics.export.field.scope`

Its CSV does not print: `# Figure: The pairs with the most references`

Its CSV does not print: `# Grouped by: Pair of a collection and a central file`

Its CSV does not print: `# Scope: Whole corpus`

## 7. A collection's timeline

The Whitman File's page, its citations over time.

### The timeline's CSV

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Whitman File — cited over time
# Grouped by: Era
# Scope: Whitman File
# Counting: Volumes
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: these figures cover the whole published FRUS series, 553 volumes, as counted on December 22, 2026. They come from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device.
# Method: these figures come from the source note on each published FRUS document. That note is the citation naming where the editors found the archival original. They record where the editors drew documents from, not what the archives themselves hold. Collections are grouped across volumes by name. When two spellings of one name fail to merge, a single body of records appears twice under nearby names.
# What each row counts: the volumes of one era whose front matter or source notes name this collection. Each volume is in one era, by the years in its title. It counts volumes, not documents, so a volume citing it once counts the same as a volume built on it. Every era from the first that cites it to the last has a row, so an empty one means that no volume of that era cites it. From 1955 on, the eras are FRUS’s own subseries. Earlier years are grouped: by decade before 1941, then 1941–1947, 1948–1950, and 1951–1954.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `archival.export.title.timeline %@` |
| 4 | `analytics.export.field.groupedBy` · `archival.export.axis.timeline` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.counting` · `archival.weight.volumes` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 10 | `archival.export.caveat.corpus.counted %@ %@` |
| 11 | `archival.export.caveat.base` |
| 12 | `archival.export.caveat.timeline.v3` |
| 13 | `provenance.method.frusText` |
| 15 | `analytics.export.attribution` |
