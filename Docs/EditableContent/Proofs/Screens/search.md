# Proof: Search

<!-- Written by ScreenProofTests (FRUSExplorerTests/FRUSCoreKit/ScreenProofTests.swift). Do not edit it by hand: change the app's text, then run `swift test --filter ScreenProofTests`, which rewrites it. -->

What a reader reads on the Search screens: the results' count, the notice over an empty library, a search that finds nothing, the Query Inspector, Facets, Checklist Mode, saving results as a working corpus, searching within results, and what VoiceOver says when a search finishes.

iPhone and iPad head their results with one line (`ResultSetScope.headerDescription`), and the Mac with a count line of its own (`MacResultCountCopy.countLine`), with the rows on its page. Each is printed under its platform's name. On each, a search lists up to 15,000 results, and the app counts the whole match. The Mac shows 20 results to a page, its default.

Taken as given: a device that has indexed 553 volumes, the counts its searches find, and the reader's words and choices below.

Every text here was built under one fixed host: FRUS Explorer 1.1, in English (United States). Under each quotation are its number in its section (¶), what it is on the screen, and the keys of the strings it was built from, in order; a string of one short word, such as a count's noun, is named only where it stands alone. “No key found” marks text built from values alone, or from a string with no key of its own.

## 1. Before any volume is on the device

The reader searches on a device that holds no volume, and then on one whose first volumes are downloading. The Subseries list, filtered to downloaded volumes, shows the same notice with a sentence of its own.

> No volumes on this device yet

¶1 · the notice's headline, no volume, on iPhone and iPad · `library.empty.title`

> No volumes on this Mac yet

¶2 · the notice's headline, no volume, on the Mac · `library.empty.title.mac`

> Search reads only the volumes downloaded to this device, so it can’t find anything yet. Download some, and search them here.

¶3 · the sentence under it in Search, no volume, on iPhone and iPad · `library.empty.search`

> Search reads only the volumes downloaded to this Mac, so it can’t find anything yet. Download some, and search them here.

¶4 · the sentence under it in Search, no volume, on the Mac · `library.empty.search.mac`

> This list shows downloaded volumes only, and none is downloaded yet. Download some, or show every volume in the series.

¶5 · the sentence under it in the Subseries list, no volume · `library.empty.browse`

> No volumes ready yet

¶6 · the notice's headline, volumes on their way · `library.preparing.title`

> Search finds the volumes you’re downloading once each one is indexed.

¶7 · the sentence under it in Search, volumes on their way · `library.preparing.search`

> The volumes you’re downloading appear here as each one arrives.

¶8 · the sentence under it in the Subseries list, volumes on their way · `library.preparing.browse`

## 2. A keyword search that finds every match

“Berlin” finds 412 documents, and every one is fetched. Then “Checkpoint Charlie” finds 18, and a narrower search finds one.

> 412 results

¶1 · the results' header, on iPhone and iPad · `search.count %@`

> 1–20 of 412 results

¶2 · the count line, on the Mac · `search.count.page %1$@ %2$@ %3$@`

> 401–412 of 412 results

¶3 · the count line on the last page, on the Mac · `search.count.page %1$@ %2$@ %3$@`

> 18 results

¶4 · the results' header, on iPhone and iPad · `search.count %@`

> 18 results

¶5 · the count line, on the Mac · `search.count %@`

> 1 result

¶6 · the results' header, on iPhone and iPad · `search.count.one`

> 1 result

¶7 · the count line, on the Mac · `search.count.one`

> 1,268 occurrences in the 25 documents on this page

¶8 · the concordance's count, with the results on more than one page · `search.kwic.count.paged %@ %@`

> 57 occurrences

¶9 · the concordance's count, with the results on one page · `search.kwic.count %@`

> Measured over every result this search loaded, which is every matching document: 1,268 occurrences of your terms, in 409 documents that had indexed text.

¶10 · the note under Collocates: what was measured, and how much of it was seen · `search.collocation.caveat.measured.complete %@` · `search.collocation.caveat.occurrences.many` · `search.collocation.caveat.counted %@ %@`

> Measured over every result this search loaded, which is every matching document: 1 occurrence of your terms, in 1 document that had indexed text. The scan stopped at 300 of your 412 results, so this ranking covers part of them, not all.

¶11 · the note under Collocates, after a scan stopped short, with one occurrence seen · `search.collocation.caveat.measured.complete %@` · `search.collocation.caveat.occurrences.one` · `search.collocation.caveat.counted %@ %@` · `search.collocation.caveat.bounded.v3 %@ %@`

> Measured over every result this search loaded, which is every matching document: 1,268 occurrences of your terms, in 409 documents that had indexed text. The app left out 52 more occurrences, so that no single document dominates the ranking.

¶12 · the note under Collocates, where one document held more occurrences than the scan reads in one · `search.collocation.caveat.measured.complete %@` · `search.collocation.caveat.occurrences.many` · `search.collocation.caveat.counted %@ %@` · `search.collocation.caveat.omitted.many`

> The score on the right, log-likelihood (G²), measures how strong the evidence is that a word is used more near your matches than across the series.

¶13 · the note's last sentence, while the list ranks by Evidence · `search.collocation.caveat.score`

> Unpriced: a word used fewer than 110 times in the whole series has no series-wide count, so it scores as if the series never used it.

¶14 · the row just above the first word Collocates marks unpriced, in the order shown, where the series' counts leave out rare words · `search.collocation.caveat.unpriced %@`

> The app left out 1 more occurrence, so that no single document dominates the ranking.

¶15 · the note's sentence on one long document, for one occurrence · `search.collocation.caveat.omitted.one`

> 3.4× more often here · 12 nearby · 3,438 series-wide

¶16 · a Collocates row's numbers · `search.collocation.row.counts %@ %@ %@`

> 8.0× more often here · 6 nearby · fewer than 110 series-wide (unpriced)

¶17 · a Collocates row's numbers, for a word with no series-wide count · `search.collocation.row.unpriced %@ %@ %@`

> Score 12.4. 3.4× more often here · 12 nearby · 3,438 series-wide

¶18 · a Collocates row's numbers as VoiceOver reads them, while the list ranks by Evidence · `search.collocation.row.counts %@ %@ %@` · `search.collocation.row.spoken %@ %@`

> Scoped to Foreign Relations of the United States, 1961–1963, Volume XIV, Berlin Crisis, 1961–1962

¶19 · the chip over the results, scoped to one volume, on iPhone and iPad · `search.volumeScope.single %@` = `search.volumeScope.multiple %@`

> Scoped to 3 volumes

¶20 · the chip over the results, scoped to three volumes, on iPhone and iPad · `count.volumes.many` = `appendix.scope.volumes.many` · `search.volumeScope.single %@` = `search.volumeScope.multiple %@`

Saved as a working corpus, the search warns of nothing: it holds every match. The corpus keeps a record of where its documents came from:

> Search results

¶21 · a working corpus's record of its source · `corpus.save.source.search`

> Search results (year 1961; within 1 volume)

¶22 · the record, for a search narrowed beyond its words · `corpus.save.source.search` · `appendix.scope.years.one %@` · `corpus.save.narrowing.volumes.one`

> Search results (within 12 volumes)

¶23 · the record, for a search narrowed beyond its words · `corpus.save.source.search` · `corpus.save.narrowing.volumes %@`

> Search results (within a set of 312 documents)

¶24 · the record, for a search narrowed beyond its words · `corpus.save.source.search` · `corpus.save.narrowing.documents %@`

> Search results (within a set of 1 document)

¶25 · the record, for a search narrowed beyond its words · `corpus.save.source.search` · `corpus.save.narrowing.documents.one`

> Meaning search — the 7 closest matches (year 1961; filters applied only to the 100 closest matches)

¶26 · the record, for a Meaning search with a filter · `corpus.save.source.meaning %@` · `appendix.scope.years.one %@` · `appendix.scope.semantic.filters.askedOf.many`

## 3. Facets, over the same search

The Facets panel describes the 412 documents “Berlin” finds. Its section names and controls are the view's own.

> Describing all 412 matches

¶1 · the panel's first line · `facets.preamble`

> These counts cover every result your search found, including any the list doesn’t show.

¶2 · the panel's second line · `facets.preamble.detail`

> Describing the 1 match

¶3 · the first line, over one match · `facets.preamble.one`

> Describing all the matches. Their total couldn’t be counted.

¶4 · the first line, when the whole match could not be counted · `facets.preamble.unknown`

> Years: 2 included

¶5 · a staged choice, under Years · `facets.years` · `facets.selection.included %@`

> Volumes: 1 included · 1 excluded

¶6 · a staged choice, under Volumes · `facets.volumes` · `facets.selection.included %@` · `facets.selection.excluded %@`

> 7 matched documents carry no date and appear in no year above.

¶7 · under Years · `facets.undated.many`

> 1 matched document carries no date and appears in no year above.

¶8 · under Years, when one match has no date · `facets.undated.one`

> The top three volumes hold 62% of the match.

¶9 · under Volumes, when three volumes hold most of the match · `facets.concentration`

> Another 106 matches are front matter that the volumes’ editors wrote, such as prefaces. Choosing Documents leaves them out.

¶10 · under Document type, when some matches are the editors' own front matter · `facets.type.editorsFrontMatter.leftOut.many`

> Another match is front matter that a volume’s editors wrote, such as a preface. Choosing Documents leaves it out.

¶11 · under Document type, when one match is · `facets.type.editorsFrontMatter.leftOut.one`

> Another 12 matches are front matter that the volumes’ editors wrote, such as prefaces.

¶12 · under Document type, with no Documents row to choose · `facets.type.editorsFrontMatter.many`

> Another match is front matter that a volume’s editors wrote, such as a preface.

¶13 · under Document type, with no Documents row and one such match · `facets.type.editorsFrontMatter.one`

> All 208 matches are front matter that the volumes’ editors wrote, such as prefaces.

¶14 · under Document type, when every match is · `facets.type.editorsFrontMatter.all.many`

> The one match is front matter that a volume’s editors wrote, such as a preface.

¶15 · under Document type, when the only match is · `facets.type.editorsFrontMatter.all.one`

> Showing 1–25 of 96

¶16 · a section's page · `facets.page.range`

> 1–12 of 12 matching, 96 in all

¶17 · a section's page, with its filter field set · `facets.page.rangeFiltered`

> No row matches your filter. Clear it to see all 1,240.

¶18 · a section whose filter field matches no row · `facets.filter.noMatches`

> This breakdown stops at 500 of its 1,204 rows.

¶19 · a section cut at the fetch's ceiling · `facets.bound.many`

> Subject data covers 371 of 412 matches.

¶20 · under Subjects · `facets.subjects.coverage.many`

> The app is still preparing subjects for your library, so this breakdown isn’t complete yet.

¶21 · under Subjects, while subjects are still being prepared · `facets.subjects.preparing`

> Subject data covers 1 of 1 match.

¶22 · under Subjects, over one match · `facets.subjects.coverage.one`

> The app read the source notes of 380 of 412 matches. Of those, 301 name a record group.

¶23 · under Provenance · `facets.provenance.coverage.many` · `facets.provenance.coverage.recordGroup.many`

> The app read the source notes of 1 of 1 match. Of those, 1 names a record group.

¶24 · under Provenance, over one match whose source note names a record group · `facets.provenance.coverage.one` · `facets.provenance.coverage.recordGroup.one`

> These rows describe the match but can’t narrow it: Search has no provenance filter.

¶25 · under Provenance, the second line · `facets.provenance.descriptiveOnly`

> 1–20 of 96 results

¶26 · the count line after Facets narrowed the search to 1961, on the Mac · `search.count.page %1$@ %2$@ %3$@`

> · narrowed from 412

¶27 · beside it, while Facets is open, on the Mac · `search.narrowedFrom`

## 4. The Query Inspector

The reader types `Berlin negotiations -Khrushchev "Checkpoint Charlie"` and opens the inspector. Its tags (MATCH, EXCLUDED, EXACT, ADVANCED, NOT APPLIED) and its buttons are the view's own.

> 412 in your current scope · 6,812 across everything you’ve indexed · 15,330 occurrences, 2.3 per document

¶1 · a term's counts, when it is many times in each document · `search.inspector.scopedCount` · `search.inspector.corpusCount` · `search.inspector.corpusOccurrences.many`

> 96 in your current scope · 4,388 across everything you’ve indexed

¶2 · a term's counts · `search.inspector.scopedCount` · `search.inspector.corpusCount`

> “negotiations” is searched as “negoti” and finds other words with that root too

¶3 · under a term searched by its root · `search.inspector.stemWarning`

> excluded: documents containing this are removed wherever the expression above applies it

¶4 · an excluded term · `search.inspector.excludedDetail.v2`

> no count across everything you’ve indexed, since the index counts single words only

¶5 · a term with no corpus count · `search.inspector.noCount`

> Counts are over the 553 volumes indexed on this device, not the whole published series.

¶6 · the line under the terms · `search.inspector.denominator %@`

> not searched: this part of the query only excludes, and a search needs something to find, so it was left out

¶7 · a term the expression leaves out · `search.inspector.notAppliedDetail`

> Narrower than typed: part of this query only excludes terms, and a search needs something to find, so that part was left out.

¶8 · under the expression, when part of the query only excludes · `search.inspector.approximateCaption`

> Documents and your own summaries and notes are searched with different expressions, because only some of them are in scope.

¶9 · under the expression, when documents and the reader's own text are searched differently · `search.inspector.expressionsDiffer`

> No text search: this query is filters only, so there’s no expression to show.

¶10 · in place of the expression, for a query of filters alone · `search.inspector.filterOnly`

> No expression. NEAR(Berlin -wall, 5) holds something a NEAR can’t: AND, OR, NOT, a minus sign, parentheses, or a distance that isn’t a whole number. The app refused the query rather than run it as something else.

¶11 · in place of the expression, for a NEAR that holds what it cannot · `search.inspector.refused.near %@`

> No expression. This query can’t run: nothing is left to search for once its exclusions apply, or its parentheses nest more than 32 deep.

¶12 · in place of the expression, for any other query that cannot run · `search.inspector.refused`

## 5. A keyword search cut at its ceiling

“Soviet” matches 195,519 documents. The app lists the highest-scoring 15,000 and counts every match, or, when that count does not come back, cannot. A search that finds 15,000 documents is listed whole.

> 15,000 loaded · 195,519 total

¶1 · the results' header, on iPhone and iPad · `search.count.loaded %@` · `search.count.total %@`

> Add more keywords or filters to see more specific results.

¶2 · the advice under it, on iPhone and iPad · `search.capped.guidance`

> 15,000 loaded · total unavailable

¶3 · the results' header when the whole match could not be counted, on iPhone and iPad · `search.count.loaded %@` · `search.count.total.unavailable`

> 15,000 results

¶4 · the results' header over 15,000 documents found, on iPhone and iPad · `search.count %@`

> 1–20 of 15,000 loaded · 195,519 total

¶5 · the count line, on the Mac · `search.count.loaded %@` · `search.count.total %@`

> 14,981–15,000 of 15,000 loaded · 195,519 total

¶6 · the count line on the last page, on the Mac · `search.count.loaded %@` · `search.count.total %@`

> The app loaded 15,000 of 195,519 matches. Narrow your search with a date range, volume filter, or more specific terms to see every result.

¶7 · the tooltip of the mark beside it, on the Mac · `search.cap.tooltip.many`

> 1–20 of 15,000 loaded · total unavailable

¶8 · the count line when the whole match could not be counted, on the Mac · `search.count.loaded %@` · `search.count.total.unavailable`

> The app loaded the first 15,000 matches. It couldn’t count the total, so there may be many more. Narrow your search with a date range, volume filter, or more specific terms.

¶9 · the tooltip of the mark beside it, on the Mac · `search.cap.tooltip.unknownTotal.many`

> 1–20 of 15,000 results

¶10 · the count line over 15,000 documents found, on the Mac · `search.count.page %1$@ %2$@ %3$@`

> 12 loaded · total unavailable

¶11 · the count line of a short list whose count did not come back, on the Mac · `search.count.loaded %@` · `search.count.total.unavailable`

The Mac also draws a banner under the count line of a search cut at its ceiling. Its sentences are still the window's own (`SearchSheet.overCapAdvisory`).

> These are the highest-scoring matches, not a sample across time, so the whole match may fall differently over the years.

¶12 · under the timeline · `search.timeline.bias`

> Measured over every result this search loaded, not the page on screen: 4,861 occurrences of your terms, in 1,000 documents that had indexed text. Those are the highest-scoring matches, not a sample of all of them.

¶13 · the note under Collocates, its first sentences · `search.collocation.caveat.measured.capped %@` · `search.collocation.caveat.occurrences.many` · `search.collocation.caveat.counted %@ %@`

> These 15,000 documents are the highest-scoring of 195,519 matching documents. Counts you take inside this corpus cover only these documents.

¶14 · the warning as it is saved as a working corpus · `corpus.save.truncated.total %@ %@`

> Search results — the highest-scoring 15,000 of 195,519 matches

¶15 · the working corpus's record · `corpus.save.source.truncated.total %@ %@`

> These 15,000 documents are the highest-scoring of a larger match, not all of it. Counts you take inside this corpus cover only these documents.

¶16 · the warning when the whole match could not be counted · `corpus.save.truncated.unknown %@`

> Search results — the highest-scoring 15,000 of a larger match

¶17 · the record when the whole match could not be counted · `corpus.save.source.truncated.unknown %@`

## 6. Checklist Mode

Checklist Mode is on, and the reader has marked 32 of the 412 results for “Berlin” reviewed, which it hides, and 3 of the 18 for “Checkpoint Charlie”. Its strip's buttons:

| What it is | Its text | Keys |
| --- | --- | --- |
| the strip's button | Mark Page Reviewed | `search.checklist.markPage` |
| its help | Hide every result on this page as reviewed | `search.checklist.markPage.help` |
| the strip's other button | Undo | `search.checklist.undo` = `search.selection.undo` |
| its help | Bring back the results the last Mark Page Reviewed hid | `search.checklist.undo.help` |

> 380 shown of 412 results

¶1 · the results' header, on iPhone and iPad · `search.count.shownOf %@ %@`

> 1–20 of 380 loaded · 412 total

¶2 · the count line, on the Mac · `search.count.loaded %@` · `search.count.total %@`

> 15 of 18 results

¶3 · the count line, on the Mac, over the 18 results for “Checkpoint Charlie”, 3 of them marked reviewed · `search.count.ofTotal %1$@ %2$@`

> 14,968 shown · 15,000 loaded · 195,519 total

¶4 · the results' header over a search cut at its ceiling, on iPhone and iPad · `search.count.shown %@` · `search.count.loaded %@` · `search.count.total %@`

> 32 reviewed hidden

¶5 · the strip's count · `search.checklist.hiddenBanner.v2 %@`

> Nothing hidden

¶6 · the strip's count, before any result is marked · `search.checklist.nothingHidden`

> 20 results marked reviewed

¶7 · what VoiceOver says when a page is marked reviewed · `search.checklist.marked.many`

> 20 results are back in the list

¶8 · what VoiceOver says when the mark is undone · `search.checklist.undone.many`

> 1 result marked reviewed

¶9 · what VoiceOver says when a page is marked reviewed · `search.checklist.marked.one`

> 1 result is back in the list

¶10 · what VoiceOver says when the mark is undone · `search.checklist.undone.one`

> Checklist Mode hides the results you’ve reviewed. These facets still count them.

¶11 · under Facets' first two lines · `facets.checklistNote.v2`

> Measured over every result this search loaded, which is every matching document: 1,268 occurrences of your terms, in 409 documents that had indexed text. 32 reviewed documents are excluded.

¶12 · the note under Collocates, its first sentences · `search.collocation.caveat.measured.complete %@` · `search.collocation.caveat.occurrences.many` · `search.collocation.caveat.counted %@ %@` · `search.collocation.caveat.scope.checklist %@`

> Checklist Mode is hiding 32 reviewed documents. They won’t be in this corpus.

¶13 · the warning as it is saved as a working corpus · `corpus.save.checklistHiding %@`

> Search results; 32 reviewed documents excluded

¶14 · the working corpus's record · `corpus.save.source.search` · `corpus.save.source.checklist %@`

> Measured over every result this search loaded, which is every matching document: 1,268 occurrences of your terms, in 409 documents that had indexed text. 1 reviewed document is excluded.

¶15 · the note under Collocates, its first sentences · `search.collocation.caveat.measured.complete %@` · `search.collocation.caveat.occurrences.many` · `search.collocation.caveat.counted %@ %@` · `search.collocation.caveat.scope.checklist.one`

> Checklist Mode is hiding 1 reviewed document. It won’t be in this corpus.

¶16 · the warning as it is saved as a working corpus · `corpus.save.checklistHiding.one`

> Search results; 1 reviewed document excluded

¶17 · the working corpus's record · `corpus.save.source.search` · `corpus.save.source.checklist.one`

## 7. A search inside a working corpus that was itself cut

The search runs inside a working corpus saved from the search for “Soviet”, which was cut at its ceiling. The corpus records the 195,519 matches it was cut from, or, where the app could not count them, only that it was cut. Inside it, “Berlin” finds 267 of the corpus's documents, and a narrower search finds 18.

> 267 in this corpus · captured from 195,519 matches

¶1 · the results' header in the corpus, on iPhone and iPad · `search.count.inTruncatedCorpus %@ %@` · `search.corpus.capturedFrom %@`

> 1–20 of 267 in this corpus · captured from 195,519 matches

¶2 · the count line in the corpus, on the Mac · `search.count.inTruncatedCorpus %@ %@` · `search.corpus.capturedFrom %@`

> 18 in this corpus · captured from 195,519 matches

¶3 · the count line over one page, on the Mac · `search.count.inTruncatedCorpus %@ %@` · `search.corpus.capturedFrom %@`

> 267 in this corpus · a partial capture

¶4 · the results' header in a corpus whose match was not counted, on iPhone and iPad · `search.count.inTruncatedCorpus %@ %@` · `search.corpus.partialCapture`

> 1–20 of 267 in this corpus · a partial capture

¶5 · the count line in a corpus whose match was not counted, on the Mac · `search.count.inTruncatedCorpus %@ %@` · `search.corpus.partialCapture`

The notes under the timeline and Collocates are those of a search cut at its ceiling (section 5).

## 8. A Meaning search

A Meaning search for “How did the United States respond to the Berlin Wall?” lists its 100 closest matches; a narrower one lists one.

> 100 closest matches

¶1 · the results' header, on iPhone and iPad · `search.count.closest %@`

> 1–20 of 100 closest matches

¶2 · the count line, on the Mac · `search.count.closest %@`

> 12 closest matches

¶3 · the count line of a list on one page, on the Mac · `search.count.closest %@`

> 1 closest match

¶4 · the results' header of a list of one · `search.count.closest.one`

> Describing the 100 closest matches

¶5 · Facets' first line · `facets.preamble.meaning %@`

> Describing the closest match

¶6 · Facets' first line · `facets.preamble.meaning.one`

> Describing the closest matches

¶7 · Facets' first line, when the list was not counted · `facets.preamble.meaning.unknown`

> Counted over the results themselves, not the whole corpus. Narrowing to a row shows exactly its documents.

¶8 · Facets' second line · `facets.preamble.detail.meaning`

> These documents are the closest matches a Meaning search found, not every document on your subject. Counts you take inside this corpus cover only these documents.

¶9 · the warning as it is saved as a working corpus · `corpus.save.meaning`

> Meaning search — the 100 closest matches

¶10 · the working corpus's record · `corpus.save.source.meaning %@`

> This document is the closest match a Meaning search found, not every document on your subject. Counts you take inside this corpus cover only this document.

¶11 · the warning as it is saved as a working corpus · `corpus.save.meaning.one`

> Meaning search — the closest match

¶12 · the working corpus's record · `corpus.save.source.meaning.one`

> Keyword search found nothing, but the app can also search by what an AI model detects your question to mean — including questions whose words never appear in the documents. The model is a one-time 310 MB download and runs entirely on this device.

¶13 · the offer after a keyword search that found nothing, while the model is not downloaded · `search.semantic.offer.body`

> A Meaning search ranks documents by what an AI model detects your question to mean, including questions whose words never appear in the documents. The model is a one-time 310 MB download and runs entirely on this device.

¶14 · the offer in place of a Meaning search's results, while the model is not downloaded · `search.semantic.offer.body.meaning`

## 9. Searching within results

The reader holds a list and searches inside it with the other engine: words in a Meaning search's closest matches, or a question over keyword results. On the Mac the count line over a held list is the same line as iPhone and iPad's header.

**Words in a Meaning search's matches.** “Wall” is found in 7 of the 100 closest matches to “How did the United States respond to the Berlin Wall?”; then in one, and in none; then inside a list of one match. The second four have filters chosen since the list was held.

> 7 of your 100 closest matches contain these words

¶1 · the header · `search.count.wordsInMatches %@ %@`

> 1 of your 100 closest matches contains these words

¶2 · the header · `search.count.wordsInMatches.one %@`

> None of your 100 closest matches contains these words

¶3 · the header · `search.count.wordsInMatches.none %@`

> Your closest match contains these words

¶4 · the header · `search.count.wordsInMatches.single`

> Your closest match does not contain these words

¶5 · the header · `search.count.wordsInMatches.single.none`

> 7 of your 100 closest matches contain these words and pass your filters

¶6 · the header, under filters chosen since · `search.count.wordsInMatches.filtered %@ %@`

> 1 of your 100 closest matches contains these words and passes your filters

¶7 · the header, under filters chosen since · `search.count.wordsInMatches.one.filtered %@`

> None of your 100 closest matches both contains these words and passes your filters

¶8 · the header, under filters chosen since · `search.count.wordsInMatches.none.filtered %@`

> Your closest match contains these words and passes your filters

¶9 · the header, under filters chosen since · `search.count.wordsInMatches.single.filtered`

> Your closest match does not both contain these words and pass your filters

¶10 · the header, under filters chosen since · `search.count.wordsInMatches.single.none.filtered`

> 5 shown · 7 of your 100 closest matches contain these words

¶11 · the header while Checklist Mode hides two · `search.count.shown %@` · `search.count.wordsInMatches %@ %@`

> Describing the 7 closest matches that contain your words

¶12 · Facets' first line · `facets.preamble.wordsInMatches %@`

> Describing the closest match that contains your words

¶13 · Facets' first line · `facets.preamble.wordsInMatches.one`

> Describing the closest matches that contain your words

¶14 · Facets' first line, when the list was not counted · `facets.preamble.wordsInMatches.unknown`

> Counted over the results themselves, not the whole corpus. Narrowing to a row shows exactly its documents.

¶15 · Facets' second line · `facets.preamble.detail.meaning`

> These are the closest matches that contain your words, not a sample across time, so the whole match may fall differently over the years.

¶16 · under the timeline · `search.timeline.bias.wordsInMatches`

> Measured over every result this search loaded, not the page on screen: 23 occurrences of your terms, in 7 documents that had indexed text. Those are the closest matches that contain your words, not every document that contains them. 2 reviewed documents are excluded.

¶17 · the note under Collocates, its first sentences · `search.collocation.caveat.measured.wordsInMatches %@` · `search.collocation.caveat.occurrences.many` · `search.collocation.caveat.counted %@ %@` · `search.collocation.caveat.scope.checklist %@`

> These documents are the ones among a Meaning search’s closest matches that contain your words, not every document that contains them. Counts you take inside this corpus cover only these documents.

¶18 · the warning as it is saved as a working corpus · `corpus.save.wordsInMatches`

> Words found in a Meaning search’s closest matches to “How did the United States respond to the Berlin Wall?” — 7 of 100

¶19 · the working corpus's record · `corpus.save.source.wordsInMatches.within %@ %@ %@`

> This document is the one among a Meaning search’s closest matches that contains your words, not every document that contains them. Counts you take inside this corpus cover only this document.

¶20 · the warning as it is saved as a working corpus · `corpus.save.wordsInMatches.one`

> Words found in a Meaning search’s closest matches — 1 of 100

¶21 · the record, where the question is not known · `corpus.save.source.wordsInMatches %@ %@`

**A keyword list ranked by a question.** The 412 results for “Berlin” are ranked by “How did the United States respond to the Berlin Wall?”: all of them, then under a date order, then with 12 that could not be ranked.

> 412 results, closest first

¶22 · the header · `search.count.rankedByMeaning %@`

> 412 results

¶23 · the header, sorted by date · `search.count %@`

> 412 results · 400 ranked · 12 not ranked

¶24 · the header, with 12 not ranked · `search.count %@` · `search.count.rankedByMeaning.partial %@ %@ %@`

> 12 results not ranked by meaning

¶25 · the line over the rows that could not be ranked · `search.layer.unranked.many`

> 1 result not ranked by meaning

¶26 · the line over the rows that could not be ranked · `search.layer.unranked.one`

> Describing these 412 results, ranked by your question

¶27 · Facets' first line · `facets.preamble.rankedByMeaning %@`

> Describing this result, ranked by your question

¶28 · Facets' first line · `facets.preamble.rankedByMeaning.one`

> Describing these results, ranked by your question

¶29 · Facets' first line, when the list was not counted · `facets.preamble.rankedByMeaning.unknown`

> Search results for “Berlin,” ranked by a question

¶30 · the working corpus's record · `corpus.save.source.rankedByMeaning %@`

> Search results, ranked by a question

¶31 · the record, where the list's words are not known · `corpus.save.source.rankedByMeaning.unlabelled`

**A whole match ranked by a question.** The search for “Soviet”, cut at its ceiling, is ranked by the question across all 195,519 matches, and the closest 15,000 are listed. Then a search that finds 15,400, of which 1,000 cannot be ranked: the closest 14,400 are listed, and 600 of the others after them. Then filters chosen since leave 42,100 of the matches for “Soviet” to rank; then nothing could be ranked, and the list's own rows stay, without filters and with them. Last, a cut search of 18,204 matches in which only one document could be ranked.

> Closest 15,000 of 195,519 results

¶32 · the header · `search.count.rankedWholeMatch %@ %@`

> These 15,000 documents are the closest to your question of 195,519 matching documents, not all of them. Counts you take inside this corpus cover only these documents.

¶33 · the warning as it is saved as a working corpus · `corpus.save.rankedWholeMatch %@ %@`

> Search results for “Soviet,” ranked by a question — the closest 15,000 of 195,519 matches

¶34 · the working corpus's record · `corpus.save.source.rankedByMeaning %@` · `corpus.save.source.rankedWholeMatch %@ %@`

> Closest 14,400 of 15,400 results · 1,000 not ranked

¶35 · the header, with 1,000 that could not be ranked · `search.count.rankedWholeMatch %@ %@` · `search.count.rankedWholeMatch.notRanked %@`

> These 15,000 documents are the 14,400 closest to your question of 15,400 matching documents, and 600 that it could not rank. Counts you take inside this corpus cover only these documents.

¶36 · the warning as it is saved as a working corpus · `corpus.save.rankedWholeMatch.unranked %@ %@ %@ %@`

> Search results for “Soviet,” ranked by a question — the closest 14,400 of 15,400 matches, and 600 not ranked

¶37 · the working corpus's record · `corpus.save.source.rankedByMeaning %@` · `corpus.save.source.rankedWholeMatch.unranked %@ %@ %@`

> Closest 15,000 of the 42,100 results that pass your filters

¶38 · the header, under filters chosen since · `search.count.rankedWholeMatch.filtered %@ %@`

> These 15,000 documents are the closest to your question of 42,100 matching documents, not all of them. Counts you take inside this corpus cover only these documents.

¶39 · the warning as it is saved as a working corpus · `corpus.save.rankedWholeMatch %@ %@`

> Search results for “Soviet,” ranked by a question — the closest 15,000 of 42,100 matches

¶40 · the working corpus's record · `corpus.save.source.rankedByMeaning %@` · `corpus.save.source.rankedWholeMatch %@ %@`

> None of the 195,519 results could be ranked

¶41 · the header, when nothing could be ranked · `search.count.rankedWholeMatch.noneRanked %@`

> These 15,000 documents are the highest-scoring of 195,519 matching documents. Counts you take inside this corpus cover only these documents.

¶42 · the warning as it is saved as a working corpus · `corpus.save.truncated.total %@ %@`

> Search results for “Soviet,” ranked by a question — the highest-scoring 15,000 of 195,519 matches

¶43 · the working corpus's record · `corpus.save.source.rankedByMeaning %@` · `corpus.save.source.truncated.total %@ %@`

> None of the 42,100 results that pass your filters could be ranked

¶44 · the header, when nothing that passes the filters could be ranked · `search.count.rankedWholeMatch.noneRanked.filtered %@`

> These 15,000 documents are the highest-scoring of 42,100 matching documents. Counts you take inside this corpus cover only these documents.

¶45 · the warning as it is saved as a working corpus · `corpus.save.truncated.total %@ %@`

> Search results for “Soviet,” ranked by a question — the highest-scoring 15,000 of 42,100 matches

¶46 · the working corpus's record · `corpus.save.source.rankedByMeaning %@` · `corpus.save.source.truncated.total %@ %@`

> Closest 1 of 18,204 results · 18,203 not ranked

¶47 · the header, when one document could be ranked · `search.count.rankedWholeMatch %@ %@` · `search.count.rankedWholeMatch.notRanked %@`

> This document is the closest to your question of 18,204 matching documents, not all of them. Counts you take inside this corpus cover only this document.

¶48 · the warning as it is saved as a working corpus · `corpus.save.rankedWholeMatch.one %@`

> Search results for “Soviet,” ranked by a question — the closest 1 of 18,204 matches

¶49 · the working corpus's record · `corpus.save.source.rankedByMeaning %@` · `corpus.save.source.rankedWholeMatch %@ %@`

**The controls.** On the Mac, Search Within Results is a toolbar button, and Swap trades the held list's search for the layer's:

| What it is | Its text | Keys |
| --- | --- | --- |
| the toolbar button, on the Mac | Search Within Results | `search.layer.toolbar` |
| Swap's title | Swap | `search.layer.swap` |
| Swap's label | Swap the two searches | `search.layer.swap.a11y` |
| the Meaning control's place while a list is held | Closest to a Question… | `search.layer.sort.closestToQuestion` |

> Find words in these closest matches. They keep their order, and only those that contain your words stay listed.

¶50 · the toolbar button's help, over a Meaning search's matches · `search.layer.toolbar.help.wordsInMatches`

> Rank these results by a question. Every result stays listed, the closest first.

¶51 · the toolbar button's help, over keyword results · `search.layer.toolbar.help.rankByMeaning`

> Rank every result of this search by a question, not only those loaded. The closest 15,000 are listed.

¶52 · the toolbar button's help, over keyword results cut at their ceiling · `search.layer.toolbar.help.rankWholeMatch %@`

> You’re searching within results already. Stop searching within them to hold another list.

¶53 · the toolbar button's help, while a list is held · `search.layer.toolbar.help.held`

> Hold the list on screen and search inside it with the other engine: words in a Meaning search’s matches, or a question over keyword results.

¶54 · the toolbar button's help, when no layer can start · `search.layer.toolbar.help.unavailable`

> Search for “Soviet” first, then rank what it finds by “How did the United States respond to the Berlin Wall?”

¶55 · Swap's help, over a ranking · `search.layer.swap.help.rankByMeaning %@ %@`

> Ask “How did the United States respond to the Berlin Wall?” first, then find “Wall” among its closest matches

¶56 · Swap's help, over words in matches · `search.layer.swap.help.wordsInMatches %@ %@`

> While you search within results, the field searches by Keywords. Stop searching within them to choose the engine again.

¶57 · the help of the label that takes the engine control's place, on the Mac · `search.layer.engine.help %@`

> Save Search is off while you search within results. Save as Working Corpus keeps these results.

¶58 · Save Search's help while a list is held, on the Mac · `search.saveSearch.layered`

> This is off while you search within results.

¶59 · the line under Save this search in the More menu, while a list is held, on iPhone and iPad · `search.saveSearch.layered.menu`

> Stopped searching within these results

¶60 · what VoiceOver says when the reader stops searching within results · `search.layer.announce.leave`

## 10. A search that finds nothing

“Khrushchevism” finds nothing in the device's 553 volumes; then “Khrushchevism Berlin”; then “Khrushchevism Ulbrichtism”; then “Berlin Tonkin”, whose words each find something but never in one document; then “Berlin -wall”, every match of whose first word holds the second; then a search of filters alone. Then “-Berlin”, which excludes a word and searches for none: the app doesn't run it, and shows its sentence under the title Search Error.

Until the app has counted each term on its own, the heading and the last line show alone, with no sentence between them.

Then the last line for a search that something narrowed: “zog”, limited to the 27 volumes of 1961 to 1963; then limited to the working corpus “Berlin, the blockade, etc.”, to a collection, to a saved search, and to the documents that a search was saved with, 282 of them and one; then limited to those 27 volumes and a person. A search of filters alone has no last line.

> No results

¶1 · the results' header, on iPhone and iPad · `No results` = `search.count.none`

> No results

¶2 · the count line, on the Mac · `No results` = `search.count.none`

> No Results

¶3 · the heading in place of the results · `search.empty.title`

> “Khrushchevism” matches no document in your current scope.

¶4 · the sentence under it, once its term is counted · `search.empty.onlyTerm`

> “Khrushchevism” matches no document in your current scope. Each of the other terms you searched for matches documents on its own.

¶5 · the sentence under it, when one of two terms finds nothing · `search.empty.oneEmpty`

> “Khrushchevism” and “Ulbrichtism” match no document in your current scope.

¶6 · the sentence under it, two terms · `search.empty.severalEmpty`

> Each term you searched for matches documents on its own, but no document matches your whole query.

¶7 · the sentence under it, when every term finds something · `search.empty.combination`

> “Berlin” matches documents on its own, but every one of them also contains a term you excluded.

¶8 · the sentence under it, when the one term searched for finds something and an exclusion removes all of it · `search.empty.everyMatchExcluded`

> No document passes all of your filters. Try changing or removing one.

¶9 · the sentence under it, for a search of filters alone · `search.empty.detail`

> A search can’t run on exclusions alone. Add a term to search for.

¶10 · under Search Error, for a search of exclusions alone, which the app doesn't run · `search.empty.exclusionsOnly`

> No results here means none in what you’ve indexed: the 553 volumes on this device.

¶11 · the last line, for a search of everything indexed · `search.empty.denominator %@`

> No results here means none in what you searched: 27 of the 553 volumes on this device.

¶12 · the last line, for a search limited to some of the volumes · `search.empty.denominator.volumes %@ %@`

> No results here means none in what you searched: the working corpus “Berlin, the blockade, etc.”

¶13 · the last line, for a search limited to a working corpus · `search.empty.denominator.workingCorpus %@`

> No results here means none in what you searched: the collection “The Long Telegram and Its Readers.”

¶14 · the last line, for a search inside a collection · `search.empty.denominator.collection %@`

> No results here means none in what you searched: the saved search “Berlin blockade.”

¶15 · the last line, for a search inside a saved search · `search.empty.denominator.savedSearch %@`

> No results here means none in what you searched: the 282 documents saved with this search.

¶16 · the last line, for a saved search inside the documents it was saved with · `search.empty.denominator.savedWith %@`

> No results here means none in what you searched: the 1 document saved with this search.

¶17 · the last line, for a saved search inside the documents it was saved with · `search.empty.denominator.savedWith.one %@`

> No results here means none in what you searched: the documents that pass all of your filters.

¶18 · the last line, for a search narrowed any other way, or two ways at once · `search.empty.denominator.filters`

Then a saved search that filters by a tag deleted since: by that tag alone, then by two tags, both of them deleted, then by two of which one is. Its sentence stands under the same heading, in place of the sentences and the last line above, with a button that searches again without what was deleted.

> Deleted tag

¶19 · the chip over the results, 1 of 1 deleted · `search.deletedTag.filter.one`

> This search filters by a tag that has been deleted, here or on another device, so it finds nothing.

¶20 · the sentence under the heading, 1 of 1 deleted · `search.deletedTag.empty.one`

> Search Without It

¶21 · the button under it, 1 of 1 deleted · `search.deletedTag.searchWithout.one`

> 2 deleted tags

¶22 · the chip over the results, 2 of 2 deleted · `search.deletedTag.filter.many`

> This search filters by 2 tags that have been deleted, here or on another device, so it finds nothing.

¶23 · the sentence under the heading, 2 of 2 deleted · `search.deletedTag.empty.many`

> Search Without Them

¶24 · the button under it, 2 of 2 deleted · `search.deletedTag.searchWithout.many`

> 2 tags, 1 deleted

¶25 · the chip over the results, 1 of 2 deleted · `search.deletedTag.filter.some %@ %@`

> This search filters by a tag that has been deleted, here or on another device, so it finds nothing.

¶26 · the sentence under the heading, 1 of 2 deleted · `search.deletedTag.empty.one`

> Search Without It

¶27 · the button under it, 1 of 2 deleted · `search.deletedTag.searchWithout.one`

## 11. Selecting results

The reader selects results to act on several at once. The menu's items and buttons:

| What it is | Its text | Keys |
| --- | --- | --- |
| the toolbar button that starts selecting | Select Results | `search.selection.enter` |
| a row's menu item that starts selecting | Select | `search.selection.enter.row` = `search.selection.toggle` = `search.selection.menu` |
| the Mac's toggle | Select | `search.selection.enter.row` = `search.selection.toggle` = `search.selection.menu` |
| the button that ends selecting | Done | `search.selection.done` |
| the selection menu | Select | `search.selection.enter.row` = `search.selection.toggle` = `search.selection.menu` |
| its first item | This Page | `search.selection.menu.page` |
| its last item | None | `search.selection.menu.none` |
| the actions menu | Actions | `search.selection.actions` |
| its item | Mark Reviewed | `search.selection.markReviewed` |
| the outcome's button | Undo | `search.checklist.undo` = `search.selection.undo` |
| a row's action | Open | `search.selection.row.open` |

> Select results to add several to a collection or mark them reviewed at once

¶1 · the Mac's toggle's help, off · `search.selection.toggle.on.help`

> Leave selection and clear the checkboxes

¶2 · the Mac's toggle's help, on · `search.selection.toggle.off.help`

> Selects or deselects this result

¶3 · what VoiceOver says of a row while selecting · `search.selection.row.hint`

> 12 selected

¶4 · the count of the selection · `search.selection.count %@`

> Add 12 Selected to Collection…

¶5 · an action · `search.selection.row.addSelected %@`

> Add Tags to 12 Selected…

¶6 · an action · `search.selection.row.tagSelected %@`

> 1 selected

¶7 · the count of the selection · `search.selection.count %@`

> Add 1 Selected to Collection…

¶8 · an action · `search.selection.row.addSelected %@`

> Add Tags to 1 Selected…

¶9 · an action · `search.selection.row.tagSelected %@`

> All 412 Shown

¶10 · the selection menu's middle item · `search.selection.menu.allShown %@`

> Select 1,000 documents or fewer

¶11 · why the actions are off, over the limit of one action · `search.selection.overLimit.v3 %@`

> Added “Berlin crisis” to 12 documents.

¶12 · the outcome line, after tagging · `search.selection.outcome.tagged %@ %@`

> Added “Berlin crisis” to 9 documents. 3 already had it.

¶13 · the outcome line, after tagging · `search.selection.outcome.alreadyTagged %@` · `search.selection.outcome.tagged %@ %@`

> Added 2 tags to 12 documents.

¶14 · the outcome line, after tagging with two tags · `search.selection.outcome.tagged.tags %@ %@`

> Added 2 tags to 9 documents. 3 already had them.

¶15 · the outcome line, after tagging with two tags · `search.selection.outcome.alreadyTagged.tags %@` · `search.selection.outcome.tagged.tags %@ %@`

> Nothing added: 12 documents already had “Berlin crisis.”

¶16 · the outcome line, after tagging · `search.selection.outcome.noneTagged.many %@ %@`

> Nothing added: 1 document already had “Berlin crisis.”

¶17 · the outcome line, after tagging · `search.selection.outcome.noneTagged.one %@ %@`

> Nothing added: 12 documents already had those tags.

¶18 · the outcome line, after tagging with two tags · `search.selection.outcome.noneTagged.tags.many %@`

> Nothing added: 1 document already had those tags.

¶19 · the outcome line, after tagging with two tags · `search.selection.outcome.noneTagged.tags.one %@`

> Removed “Berlin crisis” from 12 documents.

¶20 · the outcome line, after Undo · `search.selection.outcome.untagged %@ %@`

> Removed 2 tags from 12 documents.

¶21 · the outcome line, after Undo, two tags · `search.selection.outcome.untagged.tags %@ %@`

> Added 12 documents to “Reading list.”

¶22 · the outcome line, after adding to a collection · `search.selection.outcome.added %@ %@`

> Added 9 documents to “Reading list.” It already had the other 3.

¶23 · the outcome line, after adding to a collection · `search.selection.outcome.already.many.v2 %@`

> Added 11 documents to “Reading list.” It already had the other one.

¶24 · the outcome line, after adding to a collection · `search.selection.outcome.already.one.v2`

> Nothing added: 12 were already in “Reading list.”

¶25 · the outcome line, after adding to a collection · `search.selection.outcome.noneAdded.many %@ %@`

> Nothing added: 1 was already in “Reading list.”

¶26 · the outcome line, after adding to a collection · `search.selection.outcome.noneAdded.one %@ %@`

> Removed 12 documents from “Reading list.”

¶27 · the outcome line, after Undo · `search.selection.outcome.removed %@ %@`

> 3 selected results are not in this list now.

¶28 · the outcome line, after the list changed under the selection · `search.selection.outcome.dropped.many %@`

> 1 selected result is not in this list now.

¶29 · the outcome line, after the list changed under the selection · `search.selection.outcome.dropped.one %@`

> Undo didn’t finish, because the app couldn’t read or save the change.

¶30 · the outcome line, after an Undo that failed · `search.selection.outcome.undoFailed.v2`

## 12. What VoiceOver says when a search finishes

A search that finds results announces the header; one over an empty library, the notice's headline; a Meaning search that finds nothing, the model's offer where the screen shows it, or the heading over its matches in volumes not on the device.

> 412 results

¶1 · after a search that found results · `search.count %@`

> No volumes on this device yet

¶2 · after a search over an empty library, on iPhone and iPad · `library.empty.title`

> No volumes on this Mac yet

¶3 · after a search over an empty library, on the Mac · `library.empty.title.mac`

> A Meaning search ranks documents by what an AI model detects your question to mean, including questions whose words never appear in the documents. The model is a one-time 310 MB download and runs entirely on this device.

¶4 · after a Meaning search that could not run without its model · `search.semantic.offer.body.meaning`

> In volumes you haven’t downloaded (14)

¶5 · after a Meaning search whose matches are all in volumes not on the device · `search.meaning.beyond.header %@`

> No results

¶6 · after a search that found nothing · `No results` = `search.count.none`
