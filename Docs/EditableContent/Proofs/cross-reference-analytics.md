# Proof: Cross-Reference Analytics

<!-- Written by ExportProofTests (FRUSExplorerTests/FRUSCoreKit/ExportProofTests.swift). Do not edit it by hand: change the app's text, then run `swift test --filter ExportProofTests`, which rewrites it. -->

What a reader gets from Cross-Reference Analytics: the ranking's figure and CSV written in full, then what the distribution's, the matrix's and the landmarks' differ by. The landmarks draw no figure.

Cross-Reference Analytics builds its statement in its view (`CrossReferenceAnalyticsView.crossRefProvenance`); this proof copies that wiring, and Xcode's run of the suite holds the copy to the view's source.

Taken as given: the device's three indexed volumes, and the count of unresolvable references its index answers, here 1,214, and 1 to show the singular.

Every export here was taken under one fixed host: FRUS Explorer 1.1, in English (United States), on 5 December 2026 at 12:00 UTC. A date's no-break spaces are written as spaces. Under each paragraph are its number (¶), what it is on the plate, and the keys of the strings it was built from, in order; a string of one short word, such as a count's noun, is named only where it stands alone.

## 1. As it opens

No scope, over 1861–1992.

### Most-Referenced Documents

#### The figure's plate

> Most-Referenced Documents

¶1 · title · `crossRefAnalytics.ranking.heading`

> Whole corpus · 1861–1992 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶2 · facts · `analytics.export.scope.wholeCorpus` · `analytics.export.range %lld %lld` · `analytics.export.credit %@`

> Corpus: counts cover only the 3 volumes indexed on this device, not the entire FRUS series.

¶3 · caveat · `analytics.export.caveat.corpus %@`

> Unresolvable references: 1,214 cross-references are excluded from this analysis — references in the printed volumes that point to a document, page, or volume not present in this corpus.

¶4 · caveat · `crossRefAnalytics.export.caveat.excluded.many`

> Attribution: the document-level figures count same-volume references, including resolved page references, toward the document’s own volume. The volume heat matrix counts only citations between different volumes, so it leaves same-volume references out.

¶5 · caveat · `crossRefAnalytics.export.caveat.sameVolume`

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
# Figure: Most-Referenced Documents
# Grouped by: Ranked by inbound references
# Scope: Whole corpus
# Year range: 1861–1992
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
| 3 | `analytics.export.field.figure` · `crossRefAnalytics.ranking.heading` |
| 4 | `analytics.export.field.groupedBy` · `crossRefAnalytics.export.axis.inDegree` |
| 5 | `analytics.export.field.scope` · `analytics.export.scope.wholeCorpus` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 12 | `analytics.export.attribution` |

### Citation Degree Distribution

Everything else is as above. What differs:

> Citation Degree Distribution

¶1 on its plate · `crossRefAnalytics.distribution.heading`

Its plate does not print: “Most-Referenced Documents”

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

> Selection: the matrix covers the 15 volumes with the most references in and out. The CSV lists only pairs with at least one reference between them. The figure draws the whole grid and leaves the rest of the cells blank.

¶6 on its plate · `crossRefAnalytics.export.caveat.matrixLimit %lld`

> Axes: rows cite columns. In the figure the column headings are abbreviated volume codes and the row labels are shortened descriptive labels; both volumes’ full titles appear in this CSV.

¶7 on its plate · `crossRefAnalytics.export.caveat.matrixAxes`

Its plate does not print: “Most-Referenced Documents”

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
# Score: an offline PageRank over the resolved citation graph — a structural measure of how often a document is cited by other well-cited documents. It is a measure of editorial handling, not a claim of historical importance.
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

> Corpus: counts cover only the 3 volumes indexed on this device, not the entire FRUS series.

¶3 · caveat · `analytics.export.caveat.corpus %@`

> Unresolvable references: 1 cross-reference is excluded from this analysis — a reference in the printed volumes that points to a document, page, or volume not present in this corpus.

¶4 · caveat · `crossRefAnalytics.export.caveat.excluded.one`

> Attribution: the document-level figures count same-volume references, including resolved page references, toward the document’s own volume. The volume heat matrix counts only citations between different volumes, so it leaves same-volume references out.

¶5 · caveat · `crossRefAnalytics.export.caveat.sameVolume`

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
# Figure: Most-Referenced Documents
# Grouped by: Ranked by inbound references
# Scope: Berlin and the Soviet Union, 1961–1963
# Year range: 1961–1963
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
| 3 | `analytics.export.field.figure` · `crossRefAnalytics.ranking.heading` |
| 4 | `analytics.export.field.groupedBy` · `crossRefAnalytics.export.axis.inDegree` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.yearRange` · `analytics.export.range %lld %lld` |
| 7 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 9 | `analytics.export.preamble.method` |
| 12 | `analytics.export.attribution` |

### Citation Degree Distribution

Everything else is as above. What differs:

> Citation Degree Distribution

¶1 on its plate · `crossRefAnalytics.distribution.heading`

Its plate does not print: “Most-Referenced Documents”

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

> Selection: the matrix covers the 15 volumes with the most references in and out. The CSV lists only pairs with at least one reference between them. The figure draws the whole grid and leaves the rest of the cells blank.

¶6 on its plate · `crossRefAnalytics.export.caveat.matrixLimit %lld`

> Axes: rows cite columns. In the figure the column headings are abbreviated volume codes and the row labels are shortened descriptive labels; both volumes’ full titles appear in this CSV.

¶7 on its plate · `crossRefAnalytics.export.caveat.matrixAxes`

Its plate does not print: “Most-Referenced Documents”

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
# Score: an offline PageRank over the resolved citation graph — a structural measure of how often a document is cited by other well-cited documents. It is a measure of editorial handling, not a claim of historical importance.
```

Line 13 of its CSV · `crossRefAnalytics.export.caveat.pageRank`

Its CSV does not print: `# Figure: Most-Referenced Documents`

Its CSV does not print: `# Grouped by: Ranked by inbound references`
