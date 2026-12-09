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

> The figure covers the 120 volumes whose middle year falls in 1948–1960, of the 553 volumes FRUS Explorer counted in the series on October 20, 2026. A bar’s length is the number of documents whose source note names its collection. A bar’s color marks its collection’s custodian, as the legend shows. The ranking leaves out the Central Files cited without years, since a bar of 12,076 documents would flatten the scale.

¶3 · caveat · `archival.plate.ranking.covers %@ %@` · `archival.plate.ranking.covers.series %@ %@ %@ %@` · `archival.plate.ranking.length.documents %@` · `archival.plate.ranking.color` · `archival.plate.ranking.umbrella %@`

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
# Figure: Named collections by era — 1948–1960
# Grouped by: Ranked by documents, 1948–1960 volumes
# Scope: 1948–1960
# Year range: 1948–1960
# Counting: Documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: these figures cover the whole published FRUS series, 553 volumes, as counted on October 20, 2026. They come from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device.
# Method: these figures come from the source note on each published FRUS document. That note is the citation naming where the editors found the archival original. They record where the editors drew documents from, not what the archives themselves hold. Collections are grouped across volumes by name. When two spellings of one name fail to merge, a single body of records appears twice under nearby names.
# The three weights count different things. A document counts only when its own source note names the collection. A volume counts when either its front matter or any document source note names the collection. So a collection named only in front matter has volumes but no documents. Unprinted pointers counts neither: it counts footnotes naming material FRUS did not print, and is never added to the other two. Switching the weight changes which collections appear in the ranking, not just their order.
# Coverage is uneven by era. Named collections are scarce before 1948, where central-file classes carry almost the whole record. Classes all but disappear after 1976, where the presidential libraries carry it. A thin ranking usually means you have the wrong unit selected, not a thin era.
# Withheld: this ranking leaves out the Central Files umbrella record. On its own it accounts for 12,076 documents in this era, and its bar would flatten the scale. The era-specific Central Files records are still included.
# Scope: 120 volumes in this era, and 753 collections ranked in all under the current weight.
# Denominator: the era’s volumes carry 60,019 source notes in all, and the rows in this table account for 5,662 of them. The rest name a unit of the other kind, a unit below the row cap, or nothing this app resolves.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `archival.export.title.ranking %@ %@` |
| 4 | `analytics.export.field.groupedBy` · `archival.export.axis.ranking %@ %@` · `count.volumes.many` |
| 5 | `analytics.export.field.scope` · `analytics.export.range %lld %lld` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `archival.weight.documents` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 11 | `archival.export.caveat.corpus.counted %@ %@` |
| 12 | `archival.export.caveat.base` |
| 13 | `archival.export.caveat.weight.v2` |
| 14 | `archival.export.caveat.coverage` |
| 15 | `archival.export.caveat.umbrella %@` |
| 16 | `archival.export.caveat.scope.v2 %@ %@` |
| 17 | `archival.export.caveat.denominator %@ %@` |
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

> The figure covers the 64 volumes whose middle year falls in 1961–1968, of the 553 volumes FRUS Explorer counted in the series on October 20, 2026. A bar’s length is the number of documents whose source note names its collection. A bar’s color marks its collection’s custodian, as the legend shows. The ranking leaves out the Central Files cited without years, since a bar of 6,571 documents would flatten the scale.

¶3 · caveat · `archival.plate.ranking.covers %@ %@` · `archival.plate.ranking.covers.series %@ %@ %@ %@` · `archival.plate.ranking.length.documents %@` · `archival.plate.ranking.color` · `archival.plate.ranking.umbrella %@`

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
# Grouped by: Ranked by documents, 1961–1968 volumes
# Scope: 1961–1968
# Year range: 1961–1968
# Counting: Documents
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: these figures cover the whole published FRUS series, 553 volumes, as counted on October 20, 2026. They come from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device.
# Method: these figures come from the source note on each published FRUS document. That note is the citation naming where the editors found the archival original. They record where the editors drew documents from, not what the archives themselves hold. Collections are grouped across volumes by name. When two spellings of one name fail to merge, a single body of records appears twice under nearby names.
# The three weights count different things. A document counts only when its own source note names the collection. A volume counts when either its front matter or any document source note names the collection. So a collection named only in front matter has volumes but no documents. Unprinted pointers counts neither: it counts footnotes naming material FRUS did not print, and is never added to the other two. Switching the weight changes which collections appear in the ranking, not just their order.
# Coverage is uneven by era. Named collections are scarce before 1948, where central-file classes carry almost the whole record. Classes all but disappear after 1976, where the presidential libraries carry it. A thin ranking usually means you have the wrong unit selected, not a thin era.
# Withheld: this ranking leaves out the Central Files umbrella record. On its own it accounts for 6,571 documents in this era, and its bar would flatten the scale. The era-specific Central Files records are still included.
# Scope: 64 volumes in this era, and 473 collections ranked in all under the current weight.
# Denominator: the era’s volumes carry 22,737 source notes in all, and the rows in this table account for 9,842 of them. The rest name a unit of the other kind, a unit below the row cap, or nothing this app resolves.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `archival.export.title.ranking %@ %@` |
| 4 | `analytics.export.field.groupedBy` · `archival.export.axis.ranking %@ %@` · `count.volumes.many` |
| 5 | `analytics.export.field.scope` · `analytics.export.range %lld %lld` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `archival.weight.documents` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 11 | `archival.export.caveat.corpus.counted %@ %@` |
| 12 | `archival.export.caveat.base` |
| 13 | `archival.export.caveat.weight.v2` |
| 14 | `archival.export.caveat.coverage` |
| 15 | `archival.export.caveat.umbrella %@` |
| 16 | `archival.export.caveat.scope.v2 %@ %@` |
| 17 | `archival.export.caveat.denominator %@ %@` |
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

> The figure covers the 64 volumes whose middle year falls in 1961–1968, of the 553 volumes FRUS Explorer counted in the series on October 20, 2026. A bar’s length is the number of these volumes that name its central-file class.

¶3 · caveat · `archival.plate.ranking.covers %@ %@` · `archival.plate.ranking.covers.series %@ %@ %@ %@` · `archival.plate.ranking.length.volumes %@` · `archival.network.kind.class = archival.plate.unit.class`

> These counts show where the editors drew documents from, not what an archive holds. FRUS Explorer counts a subject-numeric file under its category and number, so POL 27 VIET S counts as POL 27.

¶4 · caveat · `archival.plate.ranking.shows` · `archival.plate.ranking.grain`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶5 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶6 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Central-file classes by era — 1961–1968
# Grouped by: Ranked by volumes, 1961–1968 volumes
# Scope: 1961–1968
# Year range: 1961–1968
# Counting: Volumes
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: these figures cover the whole published FRUS series, 553 volumes, as counted on October 20, 2026. They come from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device.
# Method: these figures come from the source note on each published FRUS document. That note is the citation naming where the editors found the archival original. They record where the editors drew documents from, not what the archives themselves hold. Collections are grouped across volumes by name. When two spellings of one name fail to merge, a single body of records appears twice under nearby names.
# The three weights count different things. A document counts only when its own source note names the collection. A volume counts when either its front matter or any document source note names the collection. So a collection named only in front matter has volumes but no documents. Unprinted pointers counts neither: it counts footnotes naming material FRUS did not print, and is never added to the other two. Switching the weight changes which collections appear in the ranking, not just their order.
# Coverage is uneven by era. Named collections are scarce before 1948, where central-file classes carry almost the whole record. Classes all but disappear after 1976, where the presidential libraries carry it. A thin ranking usually means you have the wrong unit selected, not a thin era.
# Scope: 64 volumes in this era, and 887 classes ranked in all under the current weight.
# Grain: central-file rows are one unit deep. A decimal file number (763.72) stands for itself; subject-numeric designators are grouped to their category and number (POL 27 VIET S and POL 27 ARAB-ISR both count under POL 27), or to their category alone when they have no number (POL US-USSR counts under POL). A grouped row’s own leaves, with their counts, are listed under the chart in the app. A volume citing two designators in one group counts once for the group.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `archival.export.title.ranking %@ %@` · `archival.lens.centralFileClasses` |
| 4 | `analytics.export.field.groupedBy` · `archival.export.axis.ranking %@ %@` · `count.volumes.many` |
| 5 | `analytics.export.field.scope` · `analytics.export.range %lld %lld` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.counting` · `archival.weight.volumes` |
| 8 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 10 | `analytics.export.preamble.method` |
| 11 | `archival.export.caveat.corpus.counted %@ %@` |
| 12 | `archival.export.caveat.base` |
| 13 | `archival.export.caveat.weight.v2` |
| 14 | `archival.export.caveat.coverage` |
| 15 | `archival.export.caveat.scope.v2 %@ %@` |
| 16 | `archival.export.caveat.grain.v2` |
| 17 | `provenance.method.frusText` |
| 19 | `analytics.export.attribution` |

## 4. Your library

The Library mode's three charts, over the device's three volumes.

### Where your documents come from

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Where your documents come from
# Grouped by: Divided by kind of archival collection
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
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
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
# Grouped by: Divided by coverage era and kind of collection
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `archival.export.axis.bands`

Its CSV does not print: `# Figure: Where your documents come from`

Its CSV does not print: `# Grouped by: Divided by kind of archival collection`

### Your most-cited collections

Everything else is as above. What differs:

```text
# Figure: Your most-cited collections
```

Line 3 of its CSV · `analytics.export.field.figure` · `archival.library.collections.title`

```text
# Grouped by: Ranked by documents drawn from the collection
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `archival.export.axis.collections`

Its CSV does not print: `# Figure: Where your documents come from`

Its CSV does not print: `# Grouped by: Divided by kind of archival collection`

## 5. A collection's network

The Network mode focused on the Whitman File, linked by shared volumes above a quarter of its strongest link, with Central Files collapsed, as it opens.

### The network's CSV

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Co-cited with Whitman File
# Grouped by: Shared volumes
# Scope: Whole corpus
# Counting: Shared volumes
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: these figures cover the whole published FRUS series, 553 volumes, as counted on October 20, 2026. They come from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device.
# Method: these figures come from the source note on each published FRUS document. That note is the citation naming where the editors found the archival original. They record where the editors drew documents from, not what the archives themselves hold. Collections are grouped across volumes by name. When two spellings of one name fail to merge, a single body of records appears twice under nearby names.
# What a link means: two collections are linked because the same volumes drew on both. Each document carries exactly one source note, so no document can cite two collections. The shared-documents measure takes, for each volume the two share, the smaller of their two document counts, and sums them. It does not count documents citing both. A blank Jointly supplied documents cell means the count is unknown, not zero: no document source note resolves to one of the two collections, or the document-usage index could not be loaded.
# Scope: this table lists 18 of the 38 units above the current threshold. In all, 511 collections share two or more volumes with the focus. The graph draws at most six per custodian so each quadrant stays readable. This table lists exactly what the graph drew.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `archival.export.title.network %@` |
| 4 | `analytics.export.field.groupedBy` · `archival.measure.sharedVolumes` |
| 5 | `analytics.export.field.scope` · `analytics.export.scope.wholeCorpus` |
| 6 | `analytics.export.field.counting` · `archival.measure.sharedVolumes` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 10 | `archival.export.caveat.corpus.counted %@ %@` |
| 11 | `archival.export.caveat.base` |
| 12 | `archival.export.caveat.network.grain` |
| 13 | `archival.export.caveat.network.scope %lld %lld %lld` |
| 14 | `provenance.method.frusText` |
| 16 | `analytics.export.attribution` |

## 6. The flows

The Flows mode across the series, both layers.

### The heaviest hand-offs in the series

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: The heaviest hand-offs in the series
# Grouped by: Ranked by references between the pair
# Scope: Whole corpus
# Counting: References
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: these figures cover the whole published FRUS series, 553 volumes, as counted on October 20, 2026. They come from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device.
# Read this first: 95.3% of these references are footnotes. A row describes how the editors annotated. While annotating material from one collection, they pointed the reader to material from another. It is not a relationship between the archives themselves.
# Coverage: only 255 of the 553 volumes counted contribute any of these references. The cross-reference style they come from postdates 1945. The figures carry no document dates: the stored data is a pair of archival units and a count. You cannot narrow this view to a period.
# Excluded: central-file classes. Across the 553 volumes counted, references from one class to another number 5,392 over 3,256 pairs — under two per pair — which is too thin to rank, and there are no labels to rank them with.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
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
| 12 | `archival.export.caveat.flows.coverage.v2 %@ %@` |
| 13 | `archival.export.caveat.flows.classes.v2 %@ %@ %@` |
| 14 | `provenance.method.frusText` |
| 16 | `analytics.export.attribution` |

### The heaviest pointers to unprinted material

Everything else is as above. What differs:

```text
# Figure: The heaviest pointers to unprinted material
```

Line 3 of its CSV · `analytics.export.field.figure` · `archival.flows.top.title.unprinted`

```text
# Corpus: these figures cover the whole published FRUS series, 553 volumes, as counted on November 26, 2026. They come from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device.
```

Line 10 of its CSV · `archival.export.caveat.corpus.counted %@ %@`

```text
# Read this first: every row is an editorial footnote naming archival material FRUS did not print. A row says the editors, working on material from one collection, told the reader that something unprinted is in another. It is not a relationship between the archives and not a count of documents held anywhere. 19604 citations were found; 18959 matched a known collection.
```

Line 11 of its CSV · `archival.export.caveat.flows.unprinted.claim %lld %lld`

```text
# Scope: State Department central-file numbers (decimal and, from February 1963, Subject-Numeric), lot files, and presidential-library collections. The latter two emerged after 1945. Most central-file citations name the citing document’s own file rather than another — about three in five — so they are counted but are not movement between archives. 443 of the 553 volumes counted contribute a row.
```

Line 12 of its CSV · `archival.export.caveat.flows.unprinted.scope.v2 %@ %@`

```text
# Method: 7.8% of these citations come from an “Ibid.” — the archive is named once and referred back to. The app follows that back the way a reader would; it is a reading, not a quotation.
```

Line 13 of its CSV · `archival.export.caveat.flows.unprinted.ibid %@`

```text
# Coverage span: the contributing volumes cover 1900 to 1991.
```

Line 14 of its CSV · `archival.export.caveat.flows.unprinted.era %lld %lld`

Its CSV does not print: `# Figure: The heaviest hand-offs in the series`

Its CSV does not print: `# Corpus: these figures cover the whole published FRUS series, 553 volumes, as counted on October 20, 2026. They come from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device.`

Its CSV does not print: `# Read this first: 95.3% of these references are footnotes. A row describes how the editors annotated. While annotating material from one collection, they pointed the reader to material from another. It is not a relationship between the archives themselves.`

Its CSV does not print: `# Coverage: only 255 of the 553 volumes counted contribute any of these references. The cross-reference style they come from postdates 1945. The figures carry no document dates: the stored data is a pair of archival units and a count. You cannot narrow this view to a period.`

Its CSV does not print: `# Excluded: central-file classes. Across the 553 volumes counted, references from one class to another number 5,392 over 3,256 pairs — under two per pair — which is too thin to rank, and there are no labels to rank them with.`

## 7. A collection's timeline

The Whitman File's page, its citations over time.

### The timeline's CSV

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Whitman File — cited over time
# Grouped by: Citing volumes by coverage era
# Scope: Whitman File
# Counting: Volumes
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: these figures cover the whole published FRUS series, 553 volumes, as counted on October 20, 2026. They come from data files that ship with FRUS Explorer, not from the volumes you have indexed on this device.
# Method: these figures come from the source note on each published FRUS document. That note is the citation naming where the editors found the archival original. They record where the editors drew documents from, not what the archives themselves hold. Collections are grouped across volumes by name. When two spellings of one name fail to merge, a single body of records appears twice under nearby names.
# What a bar counts: the volumes in one coverage era whose front matter or document source notes name this collection — volumes, not documents, so a volume citing it once counts the same as a volume built on it. The eras run contiguously from the first era that cites it to the last, so an interior gap is a real gap. From 1955 on, the buckets are FRUS’s own subseries rather than decades, because a decade axis splits a published subseries across two bars. Earlier years are grouped: by decade before 1941, then 1941–1947, 1948–1950 and 1951–1954.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Foreign Relations of the United States corpus published by the Office of the Historian, U.S. Department of State (history.state.gov). The corpus is in the public domain.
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
