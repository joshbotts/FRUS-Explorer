# Proof: Cross-Reference Analytics

<!-- Written by ExportProofTests (FRUSExplorerTests/FRUSCoreKit/ExportProofTests.swift). Do not edit it by hand: change the app's text, then run `swift test --filter ExportProofTests`, which rewrites it. -->

What a reader gets from Cross-Reference Analytics: the ranking's figure and CSV written in full, then what the distribution's, the matrix's and the landmarks' differ by. The landmarks draw no figure.

Cross-Reference Analytics builds its statement in the kit (`CrossReferenceAnalyticsExport.provenance`), and this proof calls that builder as the view does.

Taken as given: the device's three indexed volumes, and the count of unresolvable references its index answers, here 1,214, and 1 to show the singular.

Every export here was taken under one fixed host: FRUS Explorer 1.1, in English (United States), on 5 December 2026 at 12:00 UTC. A date's no-break spaces are written as spaces. Under each paragraph are its number (¶), what it is on the plate, and the keys of the strings it was built from, in order; a string of one short word, such as a count's noun, is named only where it stands alone.

## 1. As it opens

No scope, over 1861–1992.

### Most-Referenced Documents

#### The figure's plate

> Most-Referenced Documents

¶1 · title · `crossRefAnalytics.ranking.heading`

> All indexed volumes · 1861–1992 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.scope.indexed` · `analytics.export.range %lld %lld` · `analytics.export.credit %@`

> The figure ranks the documents that the editors’ cross-references point to most often, counting the references in the 3 volumes this device has indexed. Each bar’s length is the number of those references that point to the document.

¶3 · caveat · `crossRefAnalytics.plate.ranking %@` · `analytics.plate.volumes.device %@` · `crossRefAnalytics.plate.ranking.bars`

> A reference counts when the document that makes it is dated within the years shown. The figure leaves out 1,214 references that point to a document, page, or volume these volumes do not hold.

¶4 · caveat · `crossRefAnalytics.plate.dated` · `crossRefAnalytics.plate.excluded.many`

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
# Figure: Most-Referenced Documents
# Grouped by: Ranked by inbound references
# Scope: All indexed volumes
# Year range: 1861–1992
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: counts cover only the 3 volumes indexed on this device, not the entire FRUS series.
# Unresolvable references: 1,214 cross-references in the printed volumes are left out, because they point to a document, page, or volume these volumes do not hold.
# Attribution: the document-level figures count same-volume references, including resolved page references, toward the document’s own volume. The volume heat matrix counts only citations between different volumes, so it leaves same-volume references out.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `crossRefAnalytics.ranking.heading` |
| 4 | `analytics.export.field.groupedBy` · `crossRefAnalytics.export.axis.inDegree` |
| 5 | `analytics.export.field.scope` · `analytics.export.scope.indexed` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 10 | `analytics.export.caveat.corpus %@` |
| 11 | `crossRefAnalytics.export.caveat.excluded.many` |
| 12 | `crossRefAnalytics.export.caveat.sameVolume` |
| 13 | `provenance.method.frusText` |
| 15 | `analytics.export.attribution` |

### Citation Degree Distribution

Everything else is as above. What differs:

> Citation Degree Distribution

¶1 on its plate · `crossRefAnalytics.distribution.heading`

> The figure groups documents by how many of the editors’ cross-references point to them, counting the references in the 3 volumes this device has indexed. Each bar is one such group. Its height is the number of documents in the group. A second bar in each group counts documents by the references they make, as the legend shows.

¶3 on its plate · `crossRefAnalytics.plate.distribution %@` · `analytics.plate.volumes.device %@` · `crossRefAnalytics.plate.distribution.bars` · `crossRefAnalytics.plate.distribution.outbound`

Its plate does not print: “Most-Referenced Documents”

Its plate does not print: “The figure ranks the documents that the editors’ cross-references point to most often, counting the references in the 3 volumes this device has indexed. Each bar’s length is the number of those references that point to the document.”

```text
# Figure: Citation Degree Distribution
```

Line 3 of its CSV · `analytics.export.field.figure` · `crossRefAnalytics.distribution.heading`

```text
# Grouped by: Grouped by references received
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `crossRefAnalytics.export.axis.degree`

Its CSV does not print: `# Figure: Most-Referenced Documents`

Its CSV does not print: `# Grouped by: Ranked by inbound references`

### Volume Citation Heat Matrix

Everything else is as above. What differs:

> Volume Citation Heat Matrix

¶1 on its plate · `crossRefAnalytics.matrix.heading`

> The figure counts the cross-references from one volume to another in the 3 volumes this device has indexed, for the 15 volumes with the most references in and out. Rows are the citing volumes, and columns the volumes they cite. A cell’s number counts the row volume’s references to the column volume. Darker cells hold more. Same-volume references are left out, so the diagonal is gray.

¶3 on its plate · `crossRefAnalytics.plate.matrix %@ %@` · `analytics.plate.volumes.device %@` · `crossRefAnalytics.plate.matrix.grid` · `crossRefAnalytics.plate.matrix.cells` · `crossRefAnalytics.plate.matrix.diagonal`

Its plate does not print: “Most-Referenced Documents”

Its plate does not print: “The figure ranks the documents that the editors’ cross-references point to most often, counting the references in the 3 volumes this device has indexed. Each bar’s length is the number of those references that point to the document.”

```text
# Figure: Volume Citation Heat Matrix
```

Line 3 of its CSV · `analytics.export.field.figure` · `crossRefAnalytics.matrix.heading`

```text
# Grouped by: Cross-volume citation counts
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `crossRefAnalytics.export.axis.matrix`

```text
# Selection: the matrix covers the 15 volumes with the most references in and out. The CSV lists only pairs with at least one reference between them. The figure draws the whole grid and leaves the rest of the cells blank.
```

Line 13 of its CSV · `crossRefAnalytics.export.caveat.matrixLimit %lld`

```text
# Axes: rows cite columns. In the figure the column headings are abbreviated volume codes and the row labels are shortened descriptive labels; both volumes’ full titles appear in this CSV.
```

Line 14 of its CSV · `crossRefAnalytics.export.caveat.matrixAxes`

Its CSV does not print: `# Figure: Most-Referenced Documents`

Its CSV does not print: `# Grouped by: Ranked by inbound references`

### Landmark Documents (Influence)

Everything else is as above. What differs:

```text
# Figure: Landmark Documents (Influence)
```

Line 3 of its CSV · `analytics.export.field.figure` · `crossRefAnalytics.landmarks.heading`

```text
# Grouped by: Ranked by PageRank influence score
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `crossRefAnalytics.export.axis.pageRank`

```text
# Score: PageRank over the citations FRUS Explorer could match, a structural measure of how often a document is cited by other well-cited documents. It is a measure of editorial handling, not a claim of historical importance.
```

Line 13 of its CSV · `crossRefAnalytics.export.caveat.pageRank`

Its CSV does not print: `# Figure: Most-Referenced Documents`

Its CSV does not print: `# Grouped by: Ranked by inbound references`

## 2. A working corpus and its years

Scoped to the working corpus “Berlin and the Soviet Union, 1961–1963”, over 1961–1963.

### Most-Referenced Documents

#### The figure's plate

> Most-Referenced Documents

¶1 · title · `crossRefAnalytics.ranking.heading`

> Berlin and the Soviet Union, 1961–1963 · 1961–1963 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.range %lld %lld` · `analytics.export.credit %@`

> The figure ranks the documents that the editors’ cross-references point to most often, counting the references in the 3 volumes this device has indexed. Each bar’s length is the number of those references that point to the document.

¶3 · caveat · `crossRefAnalytics.plate.ranking %@` · `analytics.plate.volumes.device %@` · `crossRefAnalytics.plate.ranking.bars`

> A reference counts when the document that makes it is dated within the years shown. The figure leaves out 1 reference that points to a document, page, or volume these volumes do not hold.

¶4 · caveat · `crossRefAnalytics.plate.dated` · `crossRefAnalytics.plate.excluded.one`

> This figure only counts the references in “Berlin and the Soviet Union, 1961–1963.”

¶5 · caveat · `crossRefAnalytics.plate.scope %@`

> Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

¶6 · credit · `provenance.plate.source`

> The full method is in the CSV export and the exported image’s metadata.

¶7 · data pointer · `analytics.export.figure.seeMethod`

The PNG's and the PDF's metadata hold the figure's title, its method (the CSV's lines below, without their # marks) and “FRUS Explorer 1.1”.

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Most-Referenced Documents
# Grouped by: Ranked by inbound references
# Scope: Berlin and the Soviet Union, 1961–1963
# Year range: 1961–1963
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: counts cover only the 3 volumes indexed on this device, not the entire FRUS series.
# Unresolvable references: 1 cross-reference in the printed volumes is left out, because it points to a document, page, or volume these volumes do not hold.
# Attribution: the document-level figures count same-volume references, including resolved page references, toward the document’s own volume. The volume heat matrix counts only citations between different volumes, so it leaves same-volume references out.
# FRUS Explorer read this from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value comes from printed prose, FRUS Explorer extracted it.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `crossRefAnalytics.ranking.heading` |
| 4 | `analytics.export.field.groupedBy` · `crossRefAnalytics.export.axis.inDegree` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 10 | `analytics.export.caveat.corpus %@` |
| 11 | `crossRefAnalytics.export.caveat.excluded.one` |
| 12 | `crossRefAnalytics.export.caveat.sameVolume` |
| 13 | `provenance.method.frusText` |
| 15 | `analytics.export.attribution` |

### Citation Degree Distribution

Everything else is as above. What differs:

> Citation Degree Distribution

¶1 on its plate · `crossRefAnalytics.distribution.heading`

> The figure groups documents by how many of the editors’ cross-references point to them, counting the references in the 3 volumes this device has indexed. Each bar is one such group. Its height is the number of documents in the group. A second bar in each group counts documents by the references they make, as the legend shows.

¶3 on its plate · `crossRefAnalytics.plate.distribution %@` · `analytics.plate.volumes.device %@` · `crossRefAnalytics.plate.distribution.bars` · `crossRefAnalytics.plate.distribution.outbound`

Its plate does not print: “Most-Referenced Documents”

Its plate does not print: “The figure ranks the documents that the editors’ cross-references point to most often, counting the references in the 3 volumes this device has indexed. Each bar’s length is the number of those references that point to the document.”

```text
# Figure: Citation Degree Distribution
```

Line 3 of its CSV · `analytics.export.field.figure` · `crossRefAnalytics.distribution.heading`

```text
# Grouped by: Grouped by references received
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `crossRefAnalytics.export.axis.degree`

Its CSV does not print: `# Figure: Most-Referenced Documents`

Its CSV does not print: `# Grouped by: Ranked by inbound references`

### Volume Citation Heat Matrix

Everything else is as above. What differs:

> Volume Citation Heat Matrix

¶1 on its plate · `crossRefAnalytics.matrix.heading`

> The figure counts the cross-references from one volume to another in the 3 volumes this device has indexed, for the 15 volumes with the most references in and out. Rows are the citing volumes, and columns the volumes they cite. A cell’s number counts the row volume’s references to the column volume. Darker cells hold more. Same-volume references are left out, so the diagonal is gray.

¶3 on its plate · `crossRefAnalytics.plate.matrix %@ %@` · `analytics.plate.volumes.device %@` · `crossRefAnalytics.plate.matrix.grid` · `crossRefAnalytics.plate.matrix.cells` · `crossRefAnalytics.plate.matrix.diagonal`

Its plate does not print: “Most-Referenced Documents”

Its plate does not print: “The figure ranks the documents that the editors’ cross-references point to most often, counting the references in the 3 volumes this device has indexed. Each bar’s length is the number of those references that point to the document.”

```text
# Figure: Volume Citation Heat Matrix
```

Line 3 of its CSV · `analytics.export.field.figure` · `crossRefAnalytics.matrix.heading`

```text
# Grouped by: Cross-volume citation counts
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `crossRefAnalytics.export.axis.matrix`

```text
# Selection: the matrix covers the 15 volumes with the most references in and out. The CSV lists only pairs with at least one reference between them. The figure draws the whole grid and leaves the rest of the cells blank.
```

Line 13 of its CSV · `crossRefAnalytics.export.caveat.matrixLimit %lld`

```text
# Axes: rows cite columns. In the figure the column headings are abbreviated volume codes and the row labels are shortened descriptive labels; both volumes’ full titles appear in this CSV.
```

Line 14 of its CSV · `crossRefAnalytics.export.caveat.matrixAxes`

Its CSV does not print: `# Figure: Most-Referenced Documents`

Its CSV does not print: `# Grouped by: Ranked by inbound references`

### Landmark Documents (Influence)

Everything else is as above. What differs:

```text
# Figure: Landmark Documents (Influence)
```

Line 3 of its CSV · `analytics.export.field.figure` · `crossRefAnalytics.landmarks.heading`

```text
# Grouped by: Ranked by PageRank influence score
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `crossRefAnalytics.export.axis.pageRank`

```text
# Score: PageRank over the citations FRUS Explorer could match, a structural measure of how often a document is cited by other well-cited documents. It is a measure of editorial handling, not a claim of historical importance.
```

Line 13 of its CSV · `crossRefAnalytics.export.caveat.pageRank`

Its CSV does not print: `# Figure: Most-Referenced Documents`

Its CSV does not print: `# Grouped by: Ranked by inbound references`
