# Proof: The word cloud

<!-- Written by ExportProofTests (FRUSExplorerTests/FRUSCoreKit/ExportProofTests.swift). Do not edit it by hand: change the app's text, then run `swift test --filter ExportProofTests`, which rewrites it. -->

What a reader gets from the Word Cloud's export: the caption under the title of its image (PNG or PDF) and the preamble of its CSV. The caption is one line; the CSV carries the method. Every export here is at the Word Cloud's default settings, under the “All terms” lens, counted in dictionary forms.

The Word Cloud builds both in the kit (`WordCloudAnalyticsExport.provenance` and `figureCaption`), and this proof calls those builders as the view does.

This proof's device has indexed every volume, 553 of them, and FRUS Explorer read the live listing of published volumes on the day of the export, when it named the same volumes. The whole corpus's figures are the bundled keyness reference's (keyness-baseline.json, generated 2026-10-12), which counted every volume under these settings: 314,616 documents and 94,682,065 words. A working corpus's word total is the device's own count, which no bundled file holds, so this proof takes the corpus's mean per document, 300.9 words, times the scope's documents.

Taken as given: the image places 140 words, the most it can; and a Distinctive ranking scores the scope's 1,000 most frequent words, of which 412 are used more here than in the corpus.

Every export here was taken under one fixed host: FRUS Explorer 1.1, in English (United States), on 5 December 2026 at 12:00 UTC. A date's no-break spaces are written as spaces. Under each paragraph are its number (¶), what it is on the plate, and the keys of the strings it was built from, in order; a string of one short word, such as a count's noun, is named only where it stands alone.

## 1. All indexed volumes

The Word Cloud of every volume the device has indexed, which here is every volume, ranked by frequency.

### The image and the CSV

#### The image's caption

> 314,616 documents · 140 of 1,000 terms drawn · sized by frequency · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶1 · caption · `count.documents.many` · `wordcloud.export.caption.terms %@ %@` · `wordcloud.export.caption.terms.many` · `wordcloud.export.caption.frequency` · `analytics.export.credit %@`

#### The CSV's preamble

In a CSV's file, each line that begins with # is the #, then the line's text in a cell of its own, in quotation marks. The text alone is written here, after its #.

```text
# FRUS Explorer — analytics export
#
# Figure: Word Cloud — All Indexed Volumes
# Grouped by: Ranked by frequency across the scope’s documents
# Scope: All Indexed Volumes
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: counts cover the whole FRUS series as checked online on December 5, 2026. All 553 published volumes are indexed on this device.
# Population: these counts cover the 314,616 documents in this scope, with their headings, source notes, and footnotes. The share column divides by 94,682,065, which is every word counted after the filters below. That is not the scope’s total word count.
# Stopwords: common English words are always removed. FRUS boilerplate (telegram, department, embassy…) is also removed; classification markings, months, and weekdays (secret, confidential, january…) are also removed.
# Tuning: words shorter than 3 characters are left out, and plurals are counted with their singulars.
# FRUS Explorer read the text and editorial apparatus of the FRUS volumes. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer computed part of this, with an AI model or with rules of its own. Cite that part as FRUS Explorer's output, not as the historical record.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `wordcloud.export.figureTitle %@` · `wordcloud.scope.corpus.v2` |
| 4 | `analytics.export.field.groupedBy` · `wordcloud.export.axis` |
| 5 | `analytics.export.field.scope` · `wordcloud.scope.corpus.v2` |
| 6 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 8 | `analytics.export.preamble.method` |
| 9 | `analytics.export.caveat.corpus.checked.many %@ %@` |
| 10 | `wordcloud.export.caveat.population.many` · `wordcloud.export.caveat.share.all %@` |
| 11 | `wordcloud.export.caveat.stopwords %@ %@` |
| 12 | `wordcloud.export.caveat.tuning.folded %@` |
| 13 | `provenance.method.frusText.amongOthers` |
| 14 | `provenance.method.computed` |
| 16 | `analytics.export.attribution` |

### With words hidden by hand and the reader's own stop lists

Two words hidden by hand, twelve on the reader's global stop list and three on the list for “All terms”. Its figures are taken to be those above.

Everything else is as above. What differs:

> 314,616 documents · 2 words hidden by hand · 140 of 998 terms drawn · sized by frequency · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

Its image's caption · `count.documents.many` · `wordcloud.export.caption.hidden.many` · `wordcloud.export.caption.terms %@ %@` · `wordcloud.export.caption.terms.many` · `wordcloud.export.caption.frequency` · `analytics.export.credit %@`

```text
# Hidden words: 2 words were hidden by hand in this cloud and are absent from this export. They were counted before being hidden, so they remain in the total above.
```

Line 13 of its CSV · `wordcloud.export.caveat.hidden.many`

```text
# Your stop lists: 12 words from your global hidden-word list and 3 words from your list for the “All terms” lens were removed before counting. Stop-listed words are in neither this table nor its total. You can edit both lists in Settings → Word Cloud.
```

Line 14 of its CSV · `wordcloud.export.caveat.stopLists.both %@ %@ %@` · `wordcloud.export.caveat.stopLists.lens.many %@ %@`

### On a device that could not check online

Every volume indexed, as above, on a device that has not read the live listing of published volumes since it launched: offline, or every read failed.

Everything else is as above. What differs:

```text
# Corpus: counts cover all 553 volumes this version of FRUS Explorer offers, and every one is indexed on this device. FRUS Explorer could not check online for volumes published since this version.
```

Line 9 of its CSV · `analytics.export.caveat.corpus.offered.many %@`

Its CSV does not print: `# Corpus: counts cover the whole FRUS series as checked online on December 5, 2026. All 553 published volumes are indexed on this device.`

## 2. A working corpus of three volumes

The Word Cloud of the working corpus “Berlin and the Soviet Union, 1961–1963”, which holds every document of frus1961-63v05, frus1961-63v14, frus1961-63v15.

### The image and the CSV, by frequency

#### The image's caption

> 963 documents · 963 of 963 documents indexed on this device · 140 of 1,000 terms drawn · sized by frequency · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶1 · caption · `count.documents.many` · `workingCorpus.coverage.many %@ %@` · `wordcloud.export.caption.terms %@ %@` · `wordcloud.export.caption.terms.many` · `wordcloud.export.caption.frequency` · `analytics.export.credit %@`

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Word Cloud — Berlin and the Soviet Union, 1961–1963
# Grouped by: Ranked by frequency across the scope’s documents
# Scope: Berlin and the Soviet Union, 1961–1963
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: counts cover the whole FRUS series as checked online on December 5, 2026. All 553 published volumes are indexed on this device.
# Population: these counts cover the 963 documents in this scope, with their headings, source notes, and footnotes. The share column divides by 289,810, which is every word counted after the filters below. That is not the scope’s total word count.
# Coverage: 963 of 963 documents indexed on this device.
# Stopwords: common English words are always removed. FRUS boilerplate (telegram, department, embassy…) is also removed; classification markings, months, and weekdays (secret, confidential, january…) are also removed.
# Tuning: words shorter than 3 characters are left out, and plurals are counted with their singulars.
# FRUS Explorer read the text and editorial apparatus of the FRUS volumes. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer computed part of this, with an AI model or with rules of its own. Cite that part as FRUS Explorer's output, not as the historical record.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `wordcloud.export.figureTitle %@` |
| 4 | `analytics.export.field.groupedBy` · `wordcloud.export.axis` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 8 | `analytics.export.preamble.method` |
| 9 | `analytics.export.caveat.corpus.checked.many %@ %@` |
| 10 | `wordcloud.export.caveat.population.many` · `wordcloud.export.caveat.share.all %@` |
| 11 | `wordcloud.export.caveat.coverage %@` · `workingCorpus.coverage.many %@ %@` |
| 12 | `wordcloud.export.caveat.stopwords %@ %@` |
| 13 | `wordcloud.export.caveat.tuning.folded %@` |
| 14 | `provenance.method.frusText.amongOthers` |
| 15 | `provenance.method.computed` |
| 17 | `analytics.export.attribution` |

### By keyness (Distinctive)

Everything else is as above. What differs:

> 963 documents · 963 of 963 documents indexed on this device · 140 of 412 terms drawn · sized by how clearly each word stands out against the whole FRUS series · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

Its image's caption · `count.documents.many` · `workingCorpus.coverage.many %@ %@` · `wordcloud.export.caption.terms %@ %@` · `wordcloud.export.caption.terms.many` · `wordcloud.export.caption.keyness` · `analytics.export.credit %@`

```text
# Grouped by: Ranked by keyness (log-likelihood): how clearly each word stands out here against the whole FRUS series.
```

Line 4 of its CSV · `analytics.export.field.groupedBy` · `wordcloud.export.axis.keyness`

```text
# Population: these counts cover the 963 documents in this scope, with their headings, source notes, and footnotes. The 963 documents hold 289,810 words, counted after the filters below. The whole series holds 94,682,065, counted the same way.
```

Line 10 of its CSV · `wordcloud.export.caveat.population.many` · `wordcloud.export.caveat.totals.all.many`

```text
# Keyness: each word is scored against a built-in reference for the whole FRUS series. That reference covers 20,054 of the series’ 254,093 distinct words for this lens, and was made on October 12, 2026. Only words used more here than in the series are listed. A word this scope conspicuously avoids is a real finding, and this table does not carry it.
```

Line 14 of its CSV · `wordcloud.export.caveat.keyness %@ %@ %@`

```text
# Distinctive counts the scope’s documents alone, as the reference does. It leaves out each volume’s front matter and the editors’ notes that open its chapters.
```

Line 15 of its CSV · `wordcloud.export.caveat.keyness.documents`

```text
# Keyness candidates: only this scope’s 1,000 most frequent words were scored, so a word that is rare here but unique to it is outside this ranking.
```

Line 16 of its CSV · `wordcloud.export.caveat.keyness.truncated %@`

```text
# Reference coverage: the reference counts only words occurring at least 110 times across the series. A rarer word has an empty cell in the last column. It is scored as though the series never used it. Treat a high score on a rare word with care.
```

Line 17 of its CSV · `wordcloud.export.caveat.keyness.cutoff.v2 %@`

Its CSV does not print: `# Grouped by: Ranked by frequency across the scope’s documents`

Its CSV does not print: `# Population: these counts cover the 963 documents in this scope, with their headings, source notes, and footnotes. The share column divides by 289,810, which is every word counted after the filters below. That is not the scope’s total word count.`

### On a device that has not indexed one of its volumes

By frequency, on a device that has indexed every volume but frus1961-63v05.

Everything else is as above. What differs:

> 573 documents · 573 of 963 documents indexed on this device · 140 of 1,000 terms drawn · sized by frequency · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

Its image's caption · `count.documents.many` · `workingCorpus.coverage.many %@ %@` · `wordcloud.export.caption.terms %@ %@` · `wordcloud.export.caption.terms.many` · `wordcloud.export.caption.frequency` · `analytics.export.credit %@`

```text
# Corpus: counts cover only the 552 volumes indexed on this device, not the entire FRUS series.
```

Line 9 of its CSV · `analytics.export.caveat.corpus %@`

```text
# Population: these counts cover the 573 documents in this scope, with their headings, source notes, and footnotes. The share column divides by 172,441, which is every word counted after the filters below. That is not the scope’s total word count.
```

Line 10 of its CSV · `wordcloud.export.caveat.population.many` · `wordcloud.export.caveat.share.all %@`

```text
# Coverage: 573 of 963 documents indexed on this device. These counts cover those documents alone. The working corpus’s other documents are in volumes this device has not indexed.
```

Line 11 of its CSV · `wordcloud.export.caveat.coverage.partial %@` · `workingCorpus.coverage.many %@ %@`

Its CSV does not print: `# Corpus: counts cover the whole FRUS series as checked online on December 5, 2026. All 553 published volumes are indexed on this device.`

Its CSV does not print: `# Population: these counts cover the 963 documents in this scope, with their headings, source notes, and footnotes. The share column divides by 289,810, which is every word counted after the filters below. That is not the scope’s total word count.`

Its CSV does not print: `# Coverage: 963 of 963 documents indexed on this device.`

## 3. A saved search

The Word Cloud of the saved search “Armistice,” which finds 6,987 documents. The cloud counts the search's first 1,000 results.

### The image and the CSV, by frequency

#### The image's caption

> 1,000 documents · Counts the first 1,000 of the saved search’s 6,987 results · 140 of 1,000 terms drawn · sized by frequency · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM

¶1 · caption · `count.documents.many` · `wordcloud.export.caption.terms %@ %@` · `wordcloud.export.caption.terms.many` · `wordcloud.export.caption.frequency` · `analytics.export.credit %@`

#### The CSV's preamble

```text
# FRUS Explorer — analytics export
#
# Figure: Word Cloud — Armistice
# Grouped by: Ranked by frequency across the scope’s documents
# Scope: Armistice
# Exported: FRUS Explorer 1.1, Dec 5, 2026 at 12:00 PM
#
# Method and caveats
# Corpus: counts cover the whole FRUS series as checked online on December 5, 2026. All 553 published volumes are indexed on this device.
# Population: these counts cover the 1,000 documents in this scope, with their headings, source notes, and footnotes. The share column divides by 300,945, which is every word counted after the filters below. That is not the scope’s total word count.
# Counts the first 1,000 of the saved search’s 6,987 results.
# Stopwords: common English words are always removed. FRUS boilerplate (telegram, department, embassy…) is also removed; classification markings, months, and weekdays (secret, confidential, january…) are also removed.
# Tuning: words shorter than 3 characters are left out, and plurals are counted with their singulars.
# FRUS Explorer read the text and editorial apparatus of the FRUS volumes. Where a value comes from printed prose, FRUS Explorer extracted it.
# FRUS Explorer computed part of this, with an AI model or with rules of its own. Cite that part as FRUS Explorer's output, not as the historical record.
#
# Source: Foreign Relations of the United States, Office of the Historian, U.S. Department of State (history.state.gov; public domain).
```

| Line | Keys |
| --- | --- |
| 1 | `analytics.export.preamble.header` |
| 3 | `analytics.export.field.figure` · `wordcloud.export.figureTitle %@` |
| 4 | `analytics.export.field.groupedBy` · `wordcloud.export.axis` |
| 5 | `analytics.export.field.scope` |
| 6 | `analytics.export.field.exported` · `analytics.export.credit %@` |
| 8 | `analytics.export.preamble.method` |
| 9 | `analytics.export.caveat.corpus.checked.many %@ %@` |
| 10 | `wordcloud.export.caveat.population.many` · `wordcloud.export.caveat.share.all %@` |
| 11 | `wordcloud.export.caveat.searchCut %@ %@` |
| 12 | `wordcloud.export.caveat.stopwords %@ %@` |
| 13 | `wordcloud.export.caveat.tuning.folded %@` |
| 14 | `provenance.method.frusText.amongOthers` |
| 15 | `provenance.method.computed` |
| 17 | `analytics.export.attribution` |
