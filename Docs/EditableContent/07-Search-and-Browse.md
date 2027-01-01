# EditableContent — Search & Browse

Part of the owner’s editing surface, `Docs/EditableContent/` (read `README.md` there first). Covers §7, §16, §17, §18.1, §18.7, §18.8, §19, §20, §21, §22, §23. Every block’s text is what the app ships after lane WB wrote your 2026-09-30 review back (the build-49 wave), your 2026-11-20 review was written back for 1.0 (1861), and your 2026-12-03 review for 1.1 (1864); the ✎ boxes that listed your unlanded 2026-09-21 edits are gone, each adopted where you changed its block and dropped where you left it alone. Section numbers are the ones the single file used, so references like “§18’s rule” still point somewhere.

**In this file:** 769 blocks · no ✎ edits held or changed · no ⚑ wording issues

---

## 7. Search & Result-Set Copy
*The Query & Corpus Analysis wave (#602–#623) and the eight-issue wave (#629–#641). This material
is neither an analytics caption nor a settings footer — it is the prose that tells a researcher
what a number covers — so it has its own section. Almost all of it exists because a count that does
not say what it counted is worse than no count.*

---

### 7.1 The Query Inspector

*Source: `FRUSExplorer/Search/QueryInspectorView.swift`*

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | key: search.inspector.expressionsDiffer -->

Documents and your own summaries and notes are searched with different expressions, because only some of them are in scope.

<!-- END SOURCE: search.inspector.expressionsDiffer -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | key: search.inspector.stemWarning -->

*Interpolated: `“\(term)” is searched as “\(stem)” and finds other words with that root too`, the reader's word and its root in quotation marks (row 1.1's copy pass, the owner's answer 419). Row L169 took out the comma beside the root, which could look like part of it (answer 728). Keep both placeholders.*

“%@” is searched as “%@” and finds other words with that root too

<!-- END SOURCE: search.inspector.stemWarning -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | key: search.inspector.denominator %@ -->

*Interpolated with the indexed-volume count, written by `CountCopy` (“1 volume”, “552 volumes”). Keep the placeholder.*

Counts are over the %@ indexed on this device, not the whole published series.

<!-- END SOURCE: search.inspector.denominator %@ -->

Note: re-keyed for #1918 (L18, HCD-4) from `search.inspector.denominator` (“Counts are over the %lld volumes indexed on this device — not the whole published series.”), which read “the 1 volumes” with one volume indexed.

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | key: search.inspector.excludedDetail.v2 -->

excluded: documents containing this are removed wherever the expression above applies it

<!-- END SOURCE: search.inspector.excludedDetail.v2 -->

Note: the detail line under a term tagged EXCLUDED. Replaces `search.inspector.excludedDetail` (“excluded — documents containing this are removed”), which never had a block here; re-keyed for #1297, because an exclusion is not a removal from the whole result set: it applies where the MATCH expression above applies it. A `-` or NOT on a word never reaches across OR, but excluding a group that holds a word to search for reverses the marks inside it, and that can join the alternatives of an OR typed inside the group — `NOT (cold OR -korea)` removes cold from korea’s matches — so the line points at the expression rather than at the words typed beside the term. (A group made only of exclusions still just excludes them: `cold -(-korea)` is `cold -korea`.)

<!-- SOURCE: FRUSExplorer/Search/QueryInspectorView.swift | key: search.inspector.notAppliedTag -->

NOT APPLIED

<!-- END SOURCE: search.inspector.notAppliedTag -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | key: search.inspector.notAppliedDetail -->

not searched: this part of the query only excludes, and a search needs something to find, so it was left out

<!-- END SOURCE: search.inspector.notAppliedDetail -->

Note: the tag and detail line on a term the query typed but its expression leaves out — the `-korea` in `cold OR -korea`, or the `war` in `-(war -korea)`, which excluding the group turns into a part of its own that only excludes (#1297). Such a term is never counted or blamed. Reworded in place before shipping for #1297 round 1: it said “an OR alternative made only of exclusions has nothing to search for”, which blamed an OR on `-(war -korea)`, a query that types none.

<!-- SOURCE: FRUSExplorer/Search/QueryInspectorView.swift | key: search.inspector.structuredTag -->

ADVANCED

<!-- END SOURCE: search.inspector.structuredTag -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | key: search.inspector.approximateCaption -->

Narrower than typed: part of this query only excludes terms, and a search needs something to find, so that part was left out.

<!-- END SOURCE: search.inspector.approximateCaption -->

Note: the tag marks a term that came from a structured field — the phrase, prefix or excluded terms a restored saved search carries beside the typed text — rather than from the search box; such a term is counted like any other. The caption sits under the MATCH line whenever the expression matches less than the query means (#1297). It is the only report when what was left out is a demoted operator word, which has no term row: `-( -korea NOT )` searches `korea` alone.

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | key: search.inspector.refused -->

*Interpolated with the nesting limit, `FTS5InlineQueryParser.maximumGroupDepth` (32). Keep the placeholder.*

No expression. This query can’t run: nothing is left to search for once its exclusions apply, or its parentheses nest more than %lld deep.

<!-- END SOURCE: search.inspector.refused -->

Note: shown in place of the MATCH line when the query holds something to search for and the parser refuses it — only exclusions (`-korea`), an approximation that could match nothing (`-(war -korea) -korea`), or groups nested past the limit — and the search throws (#1297 round 1). Before it, such a query showed no strip at all, and beside a person or subject filter the strip said “this query is filters only”, which was false. Not shown for text with nothing searchable in it, such as a lone `"`, `(` or `=` typed on the way to a query (#1297 round 2): the parser refuses that too and the search throws, but neither reason in the line is true of it, and the strip shows while the researcher pauses mid-typing, so it shows nothing. An operator word the parser searches as a word counts as something searchable (#1297 round 3): `-(or)` and `NOT (AND)` exclude the words or and and, have nothing left to search for, and show the line.

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | key: search.empty.combination -->

Each term you searched for matches documents on its own, but no document matches your whole query.

<!-- END SOURCE: search.empty.combination -->

Note (L122): shown only once the app has counted each term on its own and found that every one matches, in a search of two terms or more. Until L122 it showed whenever no term was named as the reason: before the count had finished, and to a search of one term, which can’t be a combination. Until the count finishes, nothing shows between the heading and the last line. Since 1.1's copy pass (the owner's answer 405) it speaks of the terms you searched for, which the app counts, and not of the ones you excluded, which it doesn’t; a search for one term beside exclusions is told `search.empty.everyMatchExcluded` below.

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | key: search.empty.oneEmpty -->

*Interpolated with the term that matched nothing, in quotation marks (row 1.1's copy pass, the owner's answer 404). Shown when you searched for another term too and the app counted every one; otherwise `search.empty.onlyTerm` below.*

%@ matches no document in your current scope. Each of the other terms you searched for matches documents on its own.

<!-- END SOURCE: search.empty.oneEmpty -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | ZeroResultCopy.explanation(for:locale:) | key: search.empty.everyMatchExcluded -->

*Interpolated with the one term searched for, in quotation marks, when it matches documents on its own and the search also excludes a term (row 1.1's copy pass, the owner's answer 405; L122's finding). Until then the combination sentence below spoke of “each of your terms”, the excluded ones too, which no count measures.*

%@ matches documents on its own, but every one of them also contains a term you excluded.

<!-- END SOURCE: search.empty.everyMatchExcluded -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | ZeroResultCopy.explanation(for:locale:) | key: search.empty.exclusionsOnly -->

*A search of exclusions alone, such as `-Berlin`, `-"Berlin Wall"` or `-Berlin -Moscow` (row 1.1's copy pass, the owner's answer 406). The app refuses such a search before it runs, and since L129 (#2226) the refusal shows this sentence, under the title Search Error, on both platforms. Until then the refusal showed `search.error.refusedQuery`, below, and this sentence never showed.*

A search can’t run on exclusions alone. Add a term to search for.

<!-- END SOURCE: search.empty.exclusionsOnly -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | key: search.empty.onlyTerm -->

*Interpolated with the term that matched nothing, in quotation marks.*

%@ matches no document in your current scope.

<!-- END SOURCE: search.empty.onlyTerm -->

Note: added by L122, for a search of one term that matches nothing, which until L122 was told the sentence above: its second half names other terms that a one-term search doesn’t have. A search of several terms is told this one too when one term matches nothing and the app couldn’t count another, since nothing then says the others match.

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | key: search.empty.denominator %@ -->

*Interpolated with the indexed-volume count, written by `CountCopy` (“1 volume”, “552 volumes”). Keep the placeholder.*

No results here means none in what you’ve indexed: the %@ on this device.

<!-- END SOURCE: search.empty.denominator %@ -->

Note: re-keyed for #1918 (L18, HCD-4) from `search.empty.denominator` (“0 here means 0 in what you have indexed — %lld volumes on this device.”), which read “1 volumes”. With no volume indexed this line is not shown: the empty-library notice below takes the zero-result state’s place.

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | ZeroResultCopy.denominator(for:hasTextTerms:indexedVolumeCount:locale:) | key: search.empty.denominator.volumes %@ %@ -->

*The last line for a search limited to some of the indexed volumes and not all of them: by volume, subseries or volume scope under Filters, or by a project's Focus volumes (L129). Interpolated with the number of volumes searched, grouped for your region, and the indexed-volume count, written by `CountCopy`: “27 of the 553 volumes”. Keep both placeholders. The owner kept L129's draft (answer 599, 2026-12-17).*

No results here means none in what you searched: %1$@ of the %2$@ on this device.

<!-- END SOURCE: search.empty.denominator.volumes %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | ZeroResultCopy.denominator(for:hasTextTerms:indexedVolumeCount:locale:) | key: search.empty.denominator.workingCorpus %@ -->

*The last line for a search limited to an applied working corpus alone (L129). Interpolated with the corpus's name as you gave it. The period goes inside the closing quotation mark, and none follows a name that ends in a period, a question mark or an exclamation point (“Who Lost China?”). Keep the placeholder. The owner kept L129's draft (answer 599, 2026-12-17).*

No results here means none in what you searched: the working corpus “%@”.

<!-- END SOURCE: search.empty.denominator.workingCorpus %@ -->

*The same line for a search inside one of your collections or saved searches alone, where a chart's link or a cloud's word opened Search inside it (L194, your answer 1023). A tag is one of Search's own filters.*

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | ZeroResultCopy.denominator(for:hasTextTerms:indexedVolumeCount:locale:) | lines: 442–447 | keys: search.empty.denominator.collection %@, search.empty.denominator.savedSearch %@ -->

**A collection:** No results here means none in what you searched: the collection “%@”.

**A saved search:** No results here means none in what you searched: the saved search “%@”.

<!-- END SOURCE: search.empty.denominator.collection/.savedSearch -->

*The same line for a saved search that runs in the documents it was saved with, where the app has no name for them (L195, your answer 1037).*

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | ZeroResultCopy.denominator(for:hasTextTerms:indexedVolumeCount:locale:) | lines: 451–454 | keys: search.empty.denominator.savedWith.one %@, search.empty.denominator.savedWith %@ -->

**One:** No results here means none in what you searched: the %@ document saved with this search.

**More:** No results here means none in what you searched: the %@ documents saved with this search.

<!-- END SOURCE: search.empty.denominator.savedWith.one/.savedWith -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | ZeroResultCopy.denominator(for:hasTextTerms:indexedVolumeCount:locale:) | key: search.empty.denominator.filters -->

*The last line for a search narrowed any other way, or two ways at once: by dates or years, a person, a subject area or a subject, tags, the kind of document, front matter left out, a project's History scope, or volumes together with a working corpus (L129). A search of filters alone, with no words, has no last line, because the sentence above it already says that no document passes all of them. The owner kept L129's draft (answer 599, 2026-12-17).*

No results here means none in what you searched: the documents that pass all of your filters.

<!-- END SOURCE: search.empty.denominator.filters -->

#### A search by a deleted tag — the filter over the results

*Added by row L174 (your answers 787 and 811): the filter over a search’s results, where the search filters by a tag that has been deleted and another that hasn’t. With one deleted tag alone it reads “Deleted tag”, and with several, “2 deleted tags”.*

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | DeletedTagCopy.filterLabel | lines: 495–496 | key: search.deletedTag.filter.some %@ %@ | shared: iOS+macOS (single edit point) -->

%1$@ tags, %2$@ deleted

<!-- END SOURCE: search.deletedTag.filter.some %@ %@ -->

#### The chip over the results — the search’s one tag was deleted

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | DeletedTagCopy.filterLabel | lines: 489–489 | key: search.deletedTag.filter.one | shared: iOS+macOS (single edit point) -->

Deleted tag

<!-- END SOURCE: search.deletedTag.filter.one -->

#### The chip over the results — every one of the search’s tags was deleted

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | DeletedTagCopy.filterLabel | lines: 490–491 | key: search.deletedTag.filter.many | shared: iOS+macOS (single edit point) -->

%@ deleted tags

<!-- END SOURCE: search.deletedTag.filter.many -->

#### A search by a deleted tag — under “No Results”

*Added by row L174 (your answers 787 and 811). It takes the place of the two sentences above, and of a Meaning search’s own. The button under it reads “Search Without It”, or “Search Without Them”.*

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | DeletedTagCopy.emptyResult | lines: 508–511 | keys: search.deletedTag.empty.one, search.deletedTag.empty.many | shared: iOS+macOS (single edit point) -->

**One:** This search filters by a tag that has been deleted, here or on another device, so it finds nothing.

**More:** This search filters by %@ tags that have been deleted, here or on another device, so it finds nothing.

<!-- END SOURCE: search.deletedTag.empty.one/.many -->

#### The button under the sentence — one tag was deleted

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | DeletedTagCopy.searchWithout | lines: 521–521 | key: search.deletedTag.searchWithout.one | shared: iOS+macOS (single edit point) -->

Search Without It

<!-- END SOURCE: search.deletedTag.searchWithout.one -->

#### The button under the sentence — several tags were deleted

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | DeletedTagCopy.searchWithout | lines: 522–523 | key: search.deletedTag.searchWithout.many | shared: iOS+macOS (single edit point) -->

Search Without Them

<!-- END SOURCE: search.deletedTag.searchWithout.many -->

Note (L129, #2223): until L129 every search that found nothing was given `search.empty.denominator %@`, whatever narrowed it. So *zog* limited to the 27 volumes of 1961 to 1963 read “No results here means none in what you’ve indexed: the 553 volumes on this device.”, though the same word finds 50 documents in the other volumes. That line is now for a search of everything indexed alone. What decides where a search looks for its words, Search in on the Mac and Search Scope on iPhone and iPad, doesn't change which documents are searched, so it doesn't count as narrowing. A search inside the results of an earlier one shows that list's own empty state, and none of these lines.

#### The empty library (#1918, HCD-4)
*Shown in place of the zero-result state when no volume is indexed, on iPhone, iPad and the Mac, and in place of a blank Subseries list when the downloaded-only filter leaves it empty. Its button, **Download Volumes…**, opens the download browser on iPhone and iPad and Settings ▸ Library ▸ Volumes & Storage on the Mac; **Show All Volumes** takes the filter off.*

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | EmptyLibraryCopy.title(for:platform:) | lines: 99–100 | key: library.empty.title | shared: iOS only -->

No volumes on this device yet

<!-- END SOURCE: library.empty.title -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | EmptyLibraryCopy.title(for:platform:) | lines: 97–98 | key: library.empty.title.mac | shared: macOS only -->

No volumes on this Mac yet

<!-- END SOURCE: library.empty.title.mac -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | EmptyLibraryCopy.title(for:platform:) | lines: 102–103 | key: library.preparing.title | shared: iOS+macOS (single edit point) -->

*Shown while volumes are downloading or being indexed and none is ready.*

No volumes ready yet

<!-- END SOURCE: library.preparing.title -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | EmptyLibraryCopy.detail(for:in:platform:) | lines: 122–123 | key: library.empty.search | shared: iOS only -->

Search reads only the volumes downloaded to this device, so it can’t find anything yet. Download some, and search them here.

<!-- END SOURCE: library.empty.search -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | EmptyLibraryCopy.detail(for:in:platform:) | lines: 119–120 | key: library.empty.search.mac | shared: macOS only -->

Search reads only the volumes downloaded to this Mac, so it can’t find anything yet. Download some, and search them here.

<!-- END SOURCE: library.empty.search.mac -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | EmptyLibraryCopy.detail(for:in:platform:) | lines: 126–127 | key: library.empty.browse | shared: iOS+macOS (single edit point) -->

This list shows downloaded volumes only, and none is downloaded yet. Download some, or show every volume in the series.

<!-- END SOURCE: library.empty.browse -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | EmptyLibraryCopy.detail(for:in:platform:) | lines: 129–130 | key: library.preparing.search | shared: iOS+macOS (single edit point) -->

Search finds the volumes you’re downloading once each one is indexed.

<!-- END SOURCE: library.preparing.search -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | EmptyLibraryCopy.detail(for:in:platform:) | lines: 132–133 | key: library.preparing.browse | shared: iOS+macOS (single edit point) -->

The volumes you’re downloading appear here as each one arrives.

<!-- END SOURCE: library.preparing.browse -->

---

### 7.2 Reading a Result Set — the four modes

*Source: `FRUSExplorer/Search/SearchView.swift, SearchSheet.swift`*

<!-- SOURCE: FRUSExplorer/Search/SearchView.swift | lines: 1592–1593 | key: search.mode.help.v2 -->

Read your results as a timeline, as your search term in context, or as the words that occur near it, or break them down by year, volume, person, document type, archival provenance, and subject.

<!-- END SOURCE: search.mode.help.v2 -->

<!-- SOURCE: FRUSExplorer/App/SearchSheet.swift | lines: 1311–1312 | key: search.facets.on.help.v3 -->

Break your results down by year, volume, person, document type, archival provenance, and subject

<!-- END SOURCE: search.facets.on.help.v3 -->

> ⚠️ **RETIRED — editing this block has no effect.** No line holds it: #923 replaced the Search window's reading
> toggles with one Reading picker, whose tooltip, `search.reading.help %@` (§18.1), now states this page
> denominator. Kept so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSExplorer/App/SearchSheet.swift | key: search.kwic.show.help.v2 -->

Show every occurrence of your term on its own line, aligned — for the documents on this page

<!-- END SOURCE: search.kwic.show.help.v2 -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | lines: 243–246 | keys: search.cap.tooltip.one, search.cap.tooltip.many -->

*Interpolated with the results the app loaded and with the total. The loaded count is every result the app holds, whatever Checklist Mode hides (row L169, your answer 728).*

**One:** The app loaded %2$@ of %1$@ match. Narrow your search with a date range, volume filter, or more specific terms to see every result.

**More:** The app loaded %2$@ of %1$@ matches. Narrow your search with a date range, volume filter, or more specific terms to see every result.

<!-- END SOURCE: search.cap.tooltip.one/.many -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | lines: 250–253 | keys: search.cap.tooltip.unknownTotal.one, search.cap.tooltip.unknownTotal.many -->

*In its place where the app couldn’t count the total. Interpolated with the loaded count.*

**One:** The app loaded the first %@ match. It couldn’t count the total, so there may be many more. Narrow your search with a date range, volume filter, or more specific terms.

**More:** The app loaded the first %@ matches. It couldn’t count the total, so there may be many more. Narrow your search with a date range, volume filter, or more specific terms.

<!-- END SOURCE: search.cap.tooltip.unknownTotal.one/.many -->

#### Search on the Mac — the count over a list cut short
<!-- SOURCE: FRUSExplorer/App/SearchSheet.swift | lines: 2259–2268 | keys: search.overCap.loaded.one, search.overCap.loaded.many, search.overCap.firstLoaded.one, search.overCap.firstLoaded.many -->

*Interpolated with the matches, which choose the form, and the number loaded; or, where the total could not be counted, with the number loaded.*

**One:** Showing %2$@ of %1$@ match

**More:** Showing %2$@ of %1$@ matches

**With no total, one / more:** Showing the first %@ match — the total is unavailable / Showing the first %@ matches — the total is unavailable

<!-- END SOURCE: search.overCap -->

---

### 7.3 Facets

*Source: `FRUSExplorer/Search/FacetPanelView.swift`*

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | key: facets.preamble.detail -->

These counts cover every result your search found, including any the list doesn’t show.

<!-- END SOURCE: facets.preamble.detail -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | key: facets.preamble.meaning %@ -->

*Interpolated with the result count. The header of the facet panel for a MEANING search — where the counts describe the results themselves rather than a wider match the list only samples.*

Describing the %@ closest matches

<!-- END SOURCE: facets.preamble.meaning %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | key: facets.preamble.detail.meaning -->

*The meaning-mode counterpart to the line above. It is the opposite claim, and both are true of their own route: a keyword search's facets read past the capped list into the whole match, while a meaning search's describe exactly the ranked results — which is why narrowing to a row returns precisely its documents (#1193).*

Counted over the results themselves, not the whole corpus. Narrowing to a row shows exactly its documents.

<!-- END SOURCE: facets.preamble.detail.meaning -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | FacetPanelCopy.preambleHeadline(matchCount:isMeaningSearch:layerRoute:locale:) | key: facets.preamble.one -->

*The keyword preamble when the match is one document (#1683): it read "Describing all 1 matches". The plural is not in this file.*

Describing the 1 match

<!-- END SOURCE: facets.preamble.one -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | FacetPanelCopy.preambleHeadline(matchCount:isMeaningSearch:layerRoute:locale:) | key: facets.preamble.meaning.one -->

*The Meaning preamble when the list is one document (#1683): it read "Describing the 1 closest matches".*

Describing the closest match

<!-- END SOURCE: facets.preamble.meaning.one -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | FacetPanelCopy.preambleHeadline(matchCount:isMeaningSearch:layerRoute:locale:) | key: facets.preamble.wordsInMatches %@ -->

*The facet panel's heading over words found inside a held Meaning list (#1577 lane 4). It is counted over the list, as a Meaning list's facets are, and the line under it is the Meaning one, "Counted over the results themselves…".*

Describing the %@ closest matches that contain your words

<!-- END SOURCE: facets.preamble.wordsInMatches %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | FacetPanelCopy.preambleHeadline(matchCount:isMeaningSearch:layerRoute:locale:) | key: facets.preamble.wordsInMatches.one -->

*The same for one document.*

Describing the closest match that contains your words

<!-- END SOURCE: facets.preamble.wordsInMatches.one -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | FacetPanelCopy.preambleHeadline(matchCount:isMeaningSearch:layerRoute:locale:) | key: facets.preamble.wordsInMatches.unknown -->

*The same before the count is known.*

Describing the closest matches that contain your words

<!-- END SOURCE: facets.preamble.wordsInMatches.unknown -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | FacetPanelCopy.preambleHeadline(matchCount:isMeaningSearch:layerRoute:locale:) | key: facets.preamble.rankedByMeaning %@ -->

*The facet panel's heading over a held list ranked by a question (#1577 lane 4). The Mac's window has shown it over a ranking since lane 5, and iPhone and iPad since L151, which opened Facets there over a ranking and over a Meaning list.*

Describing these %@ results, ranked by your question

<!-- END SOURCE: facets.preamble.rankedByMeaning %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | FacetPanelCopy.preambleHeadline(matchCount:isMeaningSearch:layerRoute:locale:) | key: facets.preamble.rankedByMeaning.one -->

*The same for one result.*

Describing this result, ranked by your question

<!-- END SOURCE: facets.preamble.rankedByMeaning.one -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | FacetPanelCopy.preambleHeadline(matchCount:isMeaningSearch:layerRoute:locale:) | key: facets.preamble.rankedByMeaning.unknown -->

*The same before the count is known.*

Describing these results, ranked by your question

<!-- END SOURCE: facets.preamble.rankedByMeaning.unknown -->




<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | key: search.count.closest %@ -->

*The results header for a meaning search, on both platforms. It replaces the keyword grammar's "N loaded · total unavailable", which asserts a total exists and could not be counted — a similarity ranking has no total, because every document is a match at some distance.*

%@ closest matches

<!-- END SOURCE: search.count.closest %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | key: search.count.closest.one -->

*The same header when a Meaning search shows exactly one result, as it can when filters leave one row of its list or it ran inside a set of one document. Until #1577 lane 2 it read "1 closest matches".*

1 closest match

<!-- END SOURCE: search.count.closest.one -->

<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | key: search.semantic.row.score.a11y %lld -->

*What VoiceOver reads after a result's label when a Meaning search ranked it, on iPhone and iPad: the figure the row's "Semantic match · N%" chip shows, in words. The row is one accessibility element whose label replaces what it draws, so until #1577 lane 3 the chip was not read at all; its label is §7.16's since #1684.*

Semantic match %lld percent

<!-- END SOURCE: search.semantic.row.score.a11y %lld -->

<!-- SOURCE: FRUSCoreKit/Search/SearchService.swift | SearchService.ownTextSnippet | key: search.result.inYourNote %@ -->

*A keyword result's passage where only your own note holds the words, and the document's text would not have been found by itself. The passage follows, with its match marked, cut as a document's is. VoiceOver reads the label with it, and Collections' Add Documents sheet draws it too.*

In your note: %@

<!-- END SOURCE: search.result.inYourNote %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchService.swift | SearchService.ownTextSnippet | key: search.result.inItsSummary %@ -->

*The same, where no note matches and the document's summary does.*

In its summary: %@

<!-- END SOURCE: search.result.inItsSummary %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticScoreCopy.explanation | key: search.semantic.score.meaning -->

*What the percentage on a Meaning search's matches means: the first row of a Meaning list's first page, on every platform, which scrolls away with the results. Where the strip above the list is one line with an ⓘ (from the largest standard text size up on an iPhone, and at the accessibility sizes on an iPad), the sheet that ⓘ opens says it instead, after the strip's own first sentences, since in the list it would leave no result on the screen. It is also said over the matches when they are all in volumes you haven't downloaded, and in the caption over the semantic matches under a keyword search that found nothing. The next block follows it, after a space, except inside a working corpus, a History scope or a list held on screen, where this sentence stands alone.*

The percentage is how close a match’s meaning is to your question, not a probability.

<!-- END SOURCE: search.semantic.score.meaning -->

<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticScoreCopy.explanation | key: search.semantic.score.ranges -->

*The sentence after it. The ranges were read from 90 questions asked of the whole series: 59 of the 69 the series covers had a best match from 50% to 70%, and 19 of the 21 it doesn't cover had one from 20% to 40%. Another language model, or another setting of its scale, owes another reading.*

The best match is usually 50% to 70% if the series covers your subject, and 20% to 40% if it doesn’t.

<!-- END SOURCE: search.semantic.score.ranges -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | key: search.count.one -->

*The results header on iPhone and iPad when a search finds exactly one document. Until #1577 lane 2 the header had one string for every count and read "1 results". The Mac's count label has always had a singular of its own.*

1 result

<!-- END SOURCE: search.count.one -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | key: search.count.wordsInMatches %@ %@ -->

*The results header for words found inside a held Meaning list: how many of that list's rows contain the words, and the list's size. Shown on iPhone and iPad since #1577 lane 4 and in the Mac's Search window since lane 5, over a list held with Search Within These Results (§7.15); written in lane 2.*

%1$@ of your %2$@ closest matches contain these words

<!-- END SOURCE: search.count.wordsInMatches %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | key: search.count.wordsInMatches.one %@ -->

*The same header when exactly one row of the held Meaning list contains the words. Shown on iPhone and iPad since #1577 lane 4 and in the Mac's Search window since lane 5, over a list held with Search Within These Results (§7.15); written in lane 2.*

1 of your %@ closest matches contains these words

<!-- END SOURCE: search.count.wordsInMatches.one %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | key: search.count.wordsInMatches.none %@ -->

*The same header when no row of the held Meaning list contains the words. It names what was searched, where "No results" would not. Shown on iPhone and iPad since #1577 lane 4 and in the Mac's Search window since lane 5, over a list held with Search Within These Results (§7.15); written in lane 2.*

None of your %@ closest matches contains these words

<!-- END SOURCE: search.count.wordsInMatches.none %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | key: search.count.wordsInMatches.single -->

*The same header when the held Meaning list is one document, and it contains the words. Shown on iPhone and iPad since #1577 lane 4 and in the Mac's Search window since lane 5, over a list held with Search Within These Results (§7.15); written in lane 2.*

Your closest match contains these words

<!-- END SOURCE: search.count.wordsInMatches.single -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | key: search.count.wordsInMatches.single.none -->

*The same header when the held Meaning list is one document, and it does not contain the words. Shown on iPhone and iPad since #1577 lane 4 and in the Mac's Search window since lane 5, over a list held with Search Within These Results (§7.15); written in lane 2.*

Your closest match does not contain these words

<!-- END SOURCE: search.count.wordsInMatches.single.none -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | key: search.count.rankedByMeaning %@ -->

*The results header for a keyword list reordered by a question, when every row could be ranked. The placeholder is the count as the keyword header says it, "212 results" or "1 result". Shown on iPhone and iPad since #1577 lane 4 and in the Mac's Search window since lane 5, over a list held with Search Within These Results (§7.15); written in lane 2.*

%@, closest first

<!-- END SOURCE: search.count.rankedByMeaning %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | key: search.count.rankedByMeaning.partial %@ %@ %@ -->

*The same header when some rows could not be ranked: the count, how many were ranked, and how many were not. Shown on iPhone and iPad since #1577 lane 4 and in the Mac's Search window since lane 5, over a list held with Search Within These Results (§7.15); written in lane 2.*

%1$@ · %2$@ ranked · %3$@ not ranked

<!-- END SOURCE: search.count.rankedByMeaning.partial %@ %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.wholeMatchClause | key: search.count.rankedWholeMatch %@ %@ -->

*The results header for a keyword list or a browse held at its ceiling and ranked by a question, which since #1577 lane 6 ranks the list's whole match and lists the closest of it up to the ceiling (15,000 since row L178): how many of the closest are listed, and of how many documents. A claim about a set, so a date sort keeps it. The part below follows it after a “·” where it applies. A ranking that could list the whole set reads as the two blocks above.*

Closest %1$@ of %2$@ results

<!-- END SOURCE: search.count.rankedWholeMatch %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.wholeMatchClause | key: search.count.rankedWholeMatch.filtered %@ %@ -->

*The same header when filters chosen since the list was held left some of its match out: they narrow the match before the ranking, so the closest are the closest of the documents that pass them, and the second figure counts those. The row above names the whole match, so the header says which documents it means.*

Closest %1$@ of the %2$@ results that pass your filters

<!-- END SOURCE: search.count.rankedWholeMatch.filtered %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.wholeMatchClause | key: search.count.rankedWholeMatch.noneRanked %@ -->

*The header for such a ranking when none of the documents could be ranked (none has a vector, or their volumes' match files are not on the device). The rows listed are the held list's own, under the unranked rows' line (§7.15).*

None of the %@ results could be ranked

<!-- END SOURCE: search.count.rankedWholeMatch.noneRanked %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.wholeMatchClause | key: search.count.rankedWholeMatch.noneRanked.filtered %@ -->

*The same when filters chosen since left some of the match out.*

None of the %@ results that pass your filters could be ranked

<!-- END SOURCE: search.count.rankedWholeMatch.noneRanked.filtered %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.wholeMatchClause | key: search.count.rankedWholeMatch.notRanked %@ -->

*After the first two headers above when some of the documents ranked inside could not be ranked: with no vector (front matter, chapter headings), or in a volume whose match file is not on the device. They are counted here; those the list has room for follow the closest under the unranked rows' line (§7.15).*

%@ not ranked

<!-- END SOURCE: search.count.rankedWholeMatch.notRanked %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.wordsInMatchesClauseWithFilters | key: search.count.wordsInMatches.filtered %@ %@ -->

*The results header for words found inside a held Meaning list when filters chosen since the list was held narrow the layer as well (#1577 lane 4). "Contain these words" alone would put what the filters removed down to the words.*

%1$@ of your %2$@ closest matches contain these words and pass your filters

<!-- END SOURCE: search.count.wordsInMatches.filtered %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.wordsInMatchesClauseWithFilters | key: search.count.wordsInMatches.one.filtered %@ -->

*The same when one row is left.*

1 of your %@ closest matches contains these words and passes your filters

<!-- END SOURCE: search.count.wordsInMatches.one.filtered %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.wordsInMatchesClauseWithFilters | key: search.count.wordsInMatches.none.filtered %@ -->

*The same when none is left: either the words are in none of the list, or the filters removed every row that holds them, and the header cannot say which.*

None of your %@ closest matches both contains these words and passes your filters

<!-- END SOURCE: search.count.wordsInMatches.none.filtered %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.wordsInMatchesClauseWithFilters | key: search.count.wordsInMatches.single.filtered -->

*The same when the held list is one document, and it is left.*

Your closest match contains these words and passes your filters

<!-- END SOURCE: search.count.wordsInMatches.single.filtered -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.wordsInMatchesClauseWithFilters | key: search.count.wordsInMatches.single.none.filtered -->

*The same when the held list is one document, and it is not left.*

Your closest match does not both contain these words and pass your filters

<!-- END SOURCE: search.count.wordsInMatches.single.none.filtered -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | key: facets.checklistNote.v2 -->

*In the facet panel while Checklist Mode is on, over any search. Until row L169 (your answer 728) it called what the facets count the whole match and gave the number of results still shown.*

Checklist Mode hides the results you’ve reviewed. These facets still count them.

<!-- END SOURCE: facets.checklistNote.v2 -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | keys: facets.undated.one, facets.undated.many -->

*Interpolated with the undated count.*

**One:** %@ matched document carries no date and appears in no year above.

**More:** %@ matched documents carry no date and appear in no year above.

<!-- END SOURCE: facets.undated.one/.many -->

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | keys: facets.provenance.coverage.one, facets.provenance.coverage.many, facets.provenance.coverage.recordGroup.one, facets.provenance.coverage.recordGroup.many -->

*Interpolated with three counts. This is the two-denominator caveat — parsed at all vs. named a record group — and both numbers matter.*

**One:** The app read the source notes of %2$@ of %1$@ match. %3$@

**More:** The app read the source notes of %2$@ of %1$@ matches. %3$@

**Its second sentence (`%3$@`), one / more:** Of those, %@ names a record group. / Of those, %@ name a record group.

<!-- END SOURCE: facets.provenance.coverage -->

---

#### Subject facet — footer

<!-- The app shows the subject data's caption (`subjects.caption`, §16.4) before this sentence, where the old account stood (#1905). -->
<!-- SOURCE: FRUSExplorer/Search/SearchFilterView.swift | lines: 1127–1128 | key: search.subject.facet.footer -->

Choose a sub-category: categories themselves are headings, because each one reaches most of the series. The volume count beside each row says how many it selects, and the volume picker then fills with the matches you have indexed.

<!-- END SOURCE: search.subject.facet.footer -->

---

#### Subject facet — picker footer

<!-- The app shows the subject data's caption (`subjects.caption`, §16.4) before this sentence, where the old account stood (#1905). -->
<!-- SOURCE: FRUSExplorer/Search/SearchFilterView.swift | lines: 1682–1683 | key: search.subject.facet.picker.footer -->

A volume appears when any document in it carries the subject — mentioned is enough. Categories are headings, not filters — every one of them reaches most of the series — so open a category and choose a sub-category, and check the volume count beside each. For finer subjects, browse the Subject index.

<!-- END SOURCE: search.subject.facet.picker.footer -->

---

### 7.4 Concordance (keyword in context)

*Source: `FRUSExplorer/Search/ConcordanceView.swift`*

<!-- SOURCE: FRUSExplorer/Search/ConcordanceView.swift | key: search.kwic.empty.title.v2 -->

*The title of a page of results with no line, over one of the two sentences after it. It read “No Aligned Occurrences” until row L185 (your answer 945).*

No Lines

<!-- END SOURCE: search.kwic.empty.title.v2 -->

<!-- SOURCE: FRUSExplorer/Search/ConcordanceView.swift | ConcordanceView.emptyDetail(searchHasWords:failed:) | key: search.kwic.empty.ownWords -->

*Added by row L185 (your answer 945). The only way a search with words has no line: every document on the page was found by the reader’s own note or summary.*

Your words aren’t in the text of these documents. They’re only in your own notes or summaries, which the Concordance doesn’t read.

<!-- END SOURCE: search.kwic.empty.ownWords -->

<!-- SOURCE: FRUSExplorer/Search/ConcordanceView.swift | ConcordanceView.emptyDetail(searchHasWords:failed:) | key: search.kwic.empty.noWords -->

*Added by row L185 (your answer 945), for a search with filters and no words, such as a person’s “Find all mentions.”*

This search has filters and no words, so there’s nothing to line up. Add a word or a phrase to see each place it’s used.

<!-- END SOURCE: search.kwic.empty.noWords -->

> ⚠️ **RETIRED — editing this block has no effect.** Row L185 replaced it with the two blocks above, since
> the Concordance now has a line for an exact word, a wildcard, a phrase and a proximity search as well.
> Kept so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSExplorer/Search/ConcordanceView.swift | key: search.kwic.empty.detail -->

These results matched, but none of their text could be aligned on your search term. Phrase, wildcard and proximity searches match in ways a concordance cannot center on a single word.

<!-- END SOURCE: search.kwic.empty.detail -->

<!-- SOURCE: FRUSExplorer/Search/ConcordanceView.swift | keys: search.kwic.omitted.one, search.kwic.omitted.many, search.kwic.omitted.lines.one, search.kwic.omitted.lines.many -->

*Interpolated with the omitted count and the per-document line cap.*

**One:** %1$@ further occurrence isn’t shown — each document contributes at most %2$@.

**More:** %1$@ further occurrences aren’t shown — each document contributes at most %2$@.

**The line cap (`%2$@`), one / more:** %@ line / %@ lines

<!-- END SOURCE: search.kwic.omitted -->

<!-- SOURCE: FRUSExplorer/Search/ConcordanceView.swift | ConcordanceView.withoutLines(_:locale:) | keys: search.kwic.withoutLines.one, search.kwic.withoutLines.many -->

*Added by row L185 (your answer 945), under the lines. `%@` is how many of the page’s documents have none.*

**One:** On this page, %@ document has no line, because your words are only in your own note or summary.

**More:** On this page, %@ documents have no line, because your words are only in your own notes or summaries.

<!-- END SOURCE: search.kwic.withoutLines.one/.many -->

> ⚠️ **RETIRED — editing this block has no effect.** Row L185 replaced it with the block above, which gives
> the one reason that’s left. Kept so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSExplorer/Search/ConcordanceView.swift | keys: search.kwic.unaligned.one, search.kwic.unaligned.many -->

*Interpolated with a document count.*

**One:** %@ matching document contributed no line — its match isn’t a whole word this view can center on.

**More:** %@ matching documents contributed no line — their match isn’t a whole word this view can center on.

<!-- END SOURCE: search.kwic.unaligned.one/.many -->

---

### 7.5 Collocation — the words near your term

*Source: `FRUSExplorer/Search/CollocationView.swift`*

<!-- SOURCE: FRUSExplorer/Search/CollocationView.swift | key: search.collocation.unavailable.noArtifact -->

The app couldn’t read its word counts for the series, so Collocates has nothing to compare your results with. Quit the app and open it again. If Collocates still doesn’t load, check for an update to the app.

<!-- END SOURCE: search.collocation.unavailable.noArtifact -->

<!-- SOURCE: FRUSExplorer/Search/CollocationView.swift | key: search.collocation.unavailable.mismatch %@ -->

*Interpolated with the setting that differs.*

Collocates compares your results with the series’ word counts, and your Word Cloud settings count words differently: %@. To use Collocates, change that back in Settings → Word Cloud.

<!-- END SOURCE: search.collocation.unavailable.mismatch %@ -->

#### The same, where more than one setting differs

**`%@` is each setting that differs, with semicolons between them.**

<!-- SOURCE: FRUSExplorer/Search/CollocationView.swift | CollocationView.detail(for:) | lines: 365–366 | key: search.collocation.unavailable.mismatch.several %@ | shared: iOS+macOS (single edit point) -->

Collocates compares your results with the series’ word counts, and your Word Cloud settings count words differently: %@. To use Collocates, change those back in Settings → Word Cloud.

<!-- END SOURCE: search.collocation.unavailable.mismatch.several %@ -->

<!-- SOURCE: FRUSExplorer/Search/CollocationView.swift | key: search.collocation.unavailable.languageAnalysis -->

*Added by #1373. Shown when this device's lemmatiser failed its check. Reworded by #1539: the app now checks again each time it becomes active, and the panel rebuilds when a check finds the lemmatiser working.*

This device’s language analysis isn’t reducing words to their dictionary forms right now, so the words near your matches can’t be compared with the series’ word counts. The app checks again each time you come back to it, and this panel updates if it recovers; if it doesn’t, quitting and reopening the app may restore it.

<!-- END SOURCE: search.collocation.unavailable.languageAnalysis -->

<!-- SOURCE: FRUSCoreKit/Search/Collocation.swift | CollocationAnalysis.printedFormsNote(for:) | lines: 249–250 | key: search.collocation.printedForms.note -->

*Added by #1608 (2026-10-12). The first row of the collocates list on a launch whose language analysis has no lemmatiser: the panel ranks where it used to refuse, and says that it compared printed forms, why, and that the ranking can differ on another device, as the owner's condition for the fallback asks. The same row stands above the panel's message when such a count ranked nothing (*No word appears at least 3 times…* and *Nothing near your matches is used more here…*, both further down): each is a result of counting printed forms, and a device that reduces words can rank where this one found nothing. The example is a verb because a printed count still folds a regular plural by rule while* Merge plural and singular forms *is on. It does not say that the app checks again: with that sentence the note was seven lines on an iPhone 17 and left two rows of the ranking on screen. The panel is still ranked again when a check finds the lemmatiser working, and the note then goes.*

Compared as printed: this device’s language analysis isn’t reducing words to their dictionary forms right now, so “negotiate” and “negotiated” count as two words, here and in the series’ word counts. A device that does reduce them (a Mac, or another iPhone or iPad) can rank these words differently.

<!-- END SOURCE: search.collocation.printedForms.note -->

<!-- SOURCE: FRUSExplorer/Search/CollocationView.swift | CollocationView.detail(for:searchHasWords:) | key: search.collocation.unavailable.noMatches.v2 -->

Collocates couldn’t find your words in the text of these results. It doesn’t look in your notes or summaries.

<!-- END SOURCE: search.collocation.unavailable.noMatches.v2 -->

<!-- SOURCE: FRUSExplorer/Search/CollocationView.swift | CollocationView.detail(for:searchHasWords:) | key: search.collocation.unavailable.noWords -->

*Added by row L185 (your answer 945), for a search with filters and no words, such as a person’s “Find all mentions.”*

This search has filters and no words, so there’s nothing to read around. Add a word or a phrase to see what’s used near it.

<!-- END SOURCE: search.collocation.unavailable.noWords -->

> ⚠️ **RETIRED — editing this block has no effect.** Row L185 replaced it with the two blocks above, since
> Collocates now reads around an exact word (=) and every wildcard as well. Kept so the wording is not lost;
> delete it when you next revise this section.

<!-- SOURCE: FRUSExplorer/Search/CollocationView.swift | key: search.collocation.unavailable.noMatches -->

Collocates couldn’t find your words in the text of these results. It can’t use an exact-word search (=) or some wildcards, and it doesn’t look in your notes or summaries.

<!-- END SOURCE: search.collocation.unavailable.noMatches -->

#### The app couldn’t finish the count

<!-- SOURCE: FRUSExplorer/Search/CollocationView.swift | CollocationView.detail(for:) | lines: 357–358 | key: search.collocation.unavailable.scanFailed | shared: iOS+macOS (single edit point) -->

The app couldn’t finish reading your results. Close Collocates and open it again.

<!-- END SOURCE: search.collocation.unavailable.scanFailed -->

<!-- SOURCE: FRUSExplorer/Search/CollocationView.swift | keys: search.collocation.unavailable.floor.one, search.collocation.unavailable.floor.many -->

*Interpolated with the minimum-count floor.*

**One:** No word appears at least %@ time near your matches, so Collocates ranks nothing: a word used once or twice can top a ranking while telling you nothing about the documents. Widen the window or run a broader search to give Collocates more text to read.

**More:** No word appears at least %@ times near your matches, so Collocates ranks nothing: a word used once or twice can top a ranking while telling you nothing about the documents. Widen the window or run a broader search to give Collocates more text to read.

<!-- END SOURCE: search.collocation.unavailable.floor.one/.many -->

> ⚠️ **RETIRED — editing this block has no effect.** Copy-2a (your answer 266) replaced it with the next block,
> which says what the words near your matches are compared with, the whole series, where “across the corpus” read as
> the device’s own index. Kept so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSExplorer/Search/CollocationView.swift | key: search.collocation.unavailable.nothingDistinctive -->

Nothing near your matches is used more here than across the corpus. That is a real result, not an error: this query sits in ordinary FRUS prose.

<!-- END SOURCE: search.collocation.unavailable.nothingDistinctive -->

<!-- SOURCE: FRUSExplorer/Search/CollocationView.swift | CollocationView.unavailableDetail | lines: 391–392 | key: search.collocation.unavailable.nothingDistinctive.v2 -->

Compared with the whole series, no word is used more often near your matches. That is a real result, not an error: this query sits in ordinary FRUS prose.

<!-- END SOURCE: search.collocation.unavailable.nothingDistinctive.v2 -->

#### Collocates — a word and its place in the list, as VoiceOver reads them

*The place, then the word: “3, missile.” Its score and its counts follow (row L201, your answer 1095).*

<!-- SOURCE: FRUSExplorer/Search/CollocationView.swift | CollocationView.spokenWord | lines: 283–283 | key: search.collocation.row.a11y %@ %@ | shared: iOS+macOS (single edit point) -->

%1$@, %2$@

<!-- END SOURCE: search.collocation.row.a11y %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/CollocationCaveatCopy.swift | CollocationCaveatCopy.bounded | key: search.collocation.caveat.bounded.v3 %@ %@ -->

*Interpolated with the scanned and total counts, grouped since #1683 (`.v2` printed them through `%lld`, as "1204"). A scan that stopped short of its results had at least two, so “results” has no form for one.*

The scan stopped at %1$@ of your %2$@ results, so this ranking covers part of them, not all.

<!-- END SOURCE: search.collocation.caveat.bounded.v3 %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/CollocationCaveatCopy.swift | CollocationCaveatCopy.counted(occurrences:documents:locale:) | key: search.collocation.caveat.counted %@ %@ -->

*What the scan read, which the sentence naming the set it read ends on, after its colon (row 1.1's copy pass, the owner's answer 414): “Measured over every result this search loaded, which is every matching document: 1,268 occurrences of your terms, in 409 documents that had indexed text.” %1$@ is the occurrences with their noun, from the forms below, and %2$@ the documents with theirs, “1 document” or “12 documents”. Until 1.1's copy pass it was a sentence of its own, “6,387 matches, in 1,512 documents that had indexed text.” (`search.collocation.caveat.scope.v3`).*

%1$@, in %2$@ that had indexed text

<!-- END SOURCE: search.collocation.caveat.counted %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/CollocationCaveatCopy.swift | CollocationCaveatCopy.counted(occurrences:documents:locale:) | key: search.collocation.caveat.occurrences.one -->

*The count of occurrences, for one. It read “1 match” until 1.1's copy pass.*

%@ occurrence of your terms

<!-- END SOURCE: search.collocation.caveat.occurrences.one -->

<!-- SOURCE: FRUSCoreKit/Search/CollocationCaveatCopy.swift | CollocationCaveatCopy.counted(occurrences:documents:locale:) | key: search.collocation.caveat.occurrences.many -->

*The same, for any other number.*

%@ occurrences of your terms

<!-- END SOURCE: search.collocation.caveat.occurrences.many -->

#### The note, for a search for a phrase

**Added by row L176 (the owner’s answer 836). It follows the sentences on what was measured, and comes before the documents Checklist Mode left out. A search for “missile crisis” reads the words around every* missile *and every* crisis *in the documents that hold the phrase: 1,918 places over the series, 1,144 of them apart from it.**

> ⚠️ **RETIRED — editing this block has no effect.** No line holds it: since row L185 a phrase is read as
> one, so “missile crisis” counts its 387 places and no other *missile* or *crisis*. Kept so the wording is not
> lost; delete it when you next revise this section.

<!-- SOURCE: FRUSCoreKit/Search/CollocationCaveatCopy.swift | CollocationCaveatCopy.eachWordCounts(_:) | key: search.collocation.caveat.eachWord.phrase | shared: iOS+macOS (single edit point) -->

Each of your words counts wherever it stands in those documents, not only in the phrase.

<!-- END SOURCE: search.collocation.caveat.eachWord.phrase -->

#### The same, for a proximity search

> ⚠️ **RETIRED — editing this block has no effect.** No line holds it: since row L185 a proximity search
> counts each of its words only where the others are near. Kept so the wording is not lost; delete it when you
> next revise this section.

<!-- SOURCE: FRUSCoreKit/Search/CollocationCaveatCopy.swift | CollocationCaveatCopy.eachWordCounts(_:) | key: search.collocation.caveat.eachWord.near | shared: iOS+macOS (single edit point) -->

Each of your words counts wherever it stands in those documents, not only near the others.

<!-- END SOURCE: search.collocation.caveat.eachWord.near -->

<!-- SOURCE: FRUSCoreKit/Search/CollocationCaveatCopy.swift | CollocationCaveatCopy.omitted(_:locale:) | keys: search.collocation.caveat.omitted.one, search.collocation.caveat.omitted.many -->

*A sentence of the note, after the ones above, shown only when the cap on occurrences read in one document left some out (row 1.1's copy pass, the owner's answer 414). `%@` is that count, grouped; it printed through `%lld` until then, as “52 further matches were skipped so no single document can dominate.” (`search.collocation.caveat.perDocument`).*

**One:** The app left out %@ more occurrence, so that no single document dominates the ranking.

**More:** The app left out %@ more occurrences, so that no single document dominates the ranking.

<!-- END SOURCE: search.collocation.caveat.omitted.one/.many -->

#### What the score measures

**The note’s last sentence while the list ranks by Evidence. Under Concentration each row ends in its multiple, with its ×, and the sentence isn’t there (row L176, the owner’s answer 836).**

<!-- SOURCE: FRUSCoreKit/Search/CollocationCaveatCopy.swift | CollocationCaveatCopy.score | lines: 65–66 | key: search.collocation.caveat.score | shared: iOS+macOS (single edit point) -->

The score on the right, log-likelihood (G²), measures how strong the evidence is that a word is used more near your matches than across the series.

<!-- END SOURCE: search.collocation.caveat.score -->

<!-- SOURCE: FRUSCoreKit/Search/CollocationCaveatCopy.swift | CollocationCaveatCopy.unpriced(cutoff:locale:) | key: search.collocation.caveat.unpriced %@ -->

*A row of its own in Collocates' list, just above the first word the list marks (unpriced), in the order shown, and in no list without such a word (#2218, the owner's answer 618). Until then it was the note's first sentence, shown whenever the series' counts left out the rarest words, whatever the list held. `%@` is the cutoff, grouped. It read “Words occurring fewer than 110 times corpus-wide are unpriced and score as if new.” until 1.1's copy pass (the owner's answer 415; Copy-6m's finding).*

Unpriced: a word used fewer than %@ times in the whole series has no series-wide count, so it scores as if the series never used it.

<!-- END SOURCE: search.collocation.caveat.unpriced %@ -->

<!-- SOURCE: FRUSCoreKit/Search/CollocationCaveatCopy.swift | CollocationCaveatCopy.rowCounts(fold:nearby:seriesWide:locale:) | key: search.collocation.row.counts %@ %@ %@ -->

*A Collocates row's numbers, under its word (the owner's answer 415): how many times more often the word is used near your terms than across the series, its count near them, and its count in the whole series, each grouped.*

%1$@× more often here · %2$@ nearby · %3$@ series-wide

<!-- END SOURCE: search.collocation.row.counts %@ %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/CollocationCaveatCopy.swift | CollocationCaveatCopy.rowCountsUnpriced(fold:nearby:cutoff:locale:) | key: search.collocation.row.unpriced %@ %@ %@ -->

*The same, for a word the series' counts leave out: %3$@ is the cutoff the definition's row names, above the list's first such word.*

%1$@× more often here · %2$@ nearby · fewer than %3$@ series-wide (unpriced)

<!-- END SOURCE: search.collocation.row.unpriced %@ %@ %@ -->

#### A row as VoiceOver reads it

<!-- SOURCE: FRUSCoreKit/Search/CollocationCaveatCopy.swift | CollocationCaveatCopy.spokenRow(score:counts:) | key: search.collocation.row.spoken %@ %@ -->

*Added by row L185 (#2372, your answer 945). What VoiceOver says after a row’s word while the list ranks by Evidence: %1$@ is the score at the row’s end, and %2$@ the row’s line, one of the two above. Under Concentration it says the line alone, which starts with the multiple the row ends in.*

Score %1$@. %2$@

<!-- END SOURCE: search.collocation.row.spoken %@ %@ -->

---

### 7.6 What a reading actually covers

*Source: `FRUSExplorer/Search/ResultSetScope.swift`*

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.collocationNote(occurrences:documents:) | key: search.collocation.caveat.measured.capped %@ -->

*The note over a list cut at its ceiling. `%@` is what the scan read, from the block above: “1,268 occurrences of your terms, in 409 documents that had indexed text”. The owner chose the count after a colon for a search that loads every match (answer 414); 1.1's copy pass gave the other forms the same colon.*

Measured over every result this search loaded, not the page on screen: %@. Those are the highest-scoring matches, not a sample of all of them.

<!-- END SOURCE: search.collocation.caveat.measured.capped %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.collocationNote(occurrences:documents:) | key: search.collocation.caveat.measured.complete %@ -->

*The note over a search that loaded every match (the owner's answer 414).*

Measured over every result this search loaded, which is every matching document: %@.

<!-- END SOURCE: search.collocation.caveat.measured.complete %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.collocationNote(occurrences:documents:) | key: search.collocation.caveat.measured.wordsInMatches %@ -->

*The note over words found inside a held Meaning list. The line above it says "the highest-scoring matches", which those rows are not: they were chosen by a question and kept for their words. Shown on iPhone and iPad since #1577 lane 4 and in the Mac's Search window since lane 5, over a list held with Search Within These Results (§7.15); written in lane 2.*

Measured over every result this search loaded, not the page on screen: %@. Those are the closest matches that contain your words, not every document that contains them.

<!-- END SOURCE: search.collocation.caveat.measured.wordsInMatches %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.collocationNote(occurrences:documents:) | key: search.collocation.caveat.scope.checklist %@ -->

*Added after the Collocates scope line while Checklist Mode hides rows. Its leading space joins it to the sentence before.*

 %@ reviewed documents are excluded.

<!-- END SOURCE: search.collocation.caveat.scope.checklist %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.collocationNote(occurrences:documents:) | key: search.collocation.caveat.scope.checklist.one -->

*The same for one hidden document (#1683): it read "1 reviewed documents are excluded."*

 %@ reviewed document is excluded.

<!-- END SOURCE: search.collocation.caveat.scope.checklist.one -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | key: search.timeline.bias -->

These are the highest-scoring matches, not a sample across time, so the whole match may fall differently over the years.

<!-- END SOURCE: search.timeline.bias -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | key: search.timeline.bias.wordsInMatches -->

*The Timeline reading's caption over words found inside a held Meaning list, for the same reason. Shown on iPhone and iPad since #1577 lane 4 and in the Mac's Search window since lane 5, over a list held with Search Within These Results (§7.15); written in lane 2.*

These are the closest matches that contain your words, not a sample across time, so the whole match may fall differently over the years.

<!-- END SOURCE: search.timeline.bias.wordsInMatches -->

---

### 7.7 Working corpora

*Source: `FRUSExplorer/Settings/WorkingCorporaView.swift, SaveWorkingCorpusSheet.swift, SearchFilterView.swift`*

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorporaView.swift | key: corpora.footer -->

A working corpus is a fixed set of documents, captured once. The whole set syncs to your other devices. A search inside it finds only the documents indexed on this device, so a count can be lower where fewer of its volumes are indexed. Combining corpora, or taking one from another, makes a new corpus and leaves each of its seeds as it was.

<!-- END SOURCE: corpora.footer -->

#### A working corpus’s row — one volume was indexed when it was captured

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorporaView.swift | WorkingCorporaView.provenanceLine | lines: 235–236 | key: corpora.againstVolumes.one | shared: iOS+macOS (single edit point) -->

with %@ volume indexed

<!-- END SOURCE: corpora.againstVolumes.one -->

#### A working corpus’s row — how many volumes were indexed when it was captured

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorporaView.swift | WorkingCorporaView.provenanceLine | lines: 237–238 | key: corpora.againstVolumes.many | shared: iOS+macOS (single edit point) -->

with %@ volumes indexed

<!-- END SOURCE: corpora.againstVolumes.many -->

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorporaView.swift | key: corpora.empty.detail -->

A working corpus is a set of documents that stays as you save it, so you can search inside it later. Run a search, then choose “Save as Working Corpus,” or choose it in the menu of a collection, a tag, or a saved search.

<!-- END SOURCE: corpora.empty.detail -->

<!-- SOURCE: FRUSExplorer/Search/SaveWorkingCorpusSheet.swift | lines: 146–147 | key: corpus.save.footer -->

The set is fixed at capture. Re-running the query later may find different documents; this corpus will not change, which is what makes counts taken inside it reproducible.

<!-- END SOURCE: corpus.save.footer -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | lines: 697–698 | key: corpus.save.truncated.total %@ %@ -->

*Interpolated with the captured and total counts. Since #1577 lane 6 it is also the warning over a ranking of a whole match that could rank none of it, whose rows are then the held list's own, the highest-scoring of the documents it ranked inside; the total is then theirs.*

These %1$@ documents are the highest-scoring of %2$@ matching documents. Counts you take inside this corpus cover only these documents.

<!-- END SOURCE: corpus.save.truncated.total %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | lines: 684–685 | key: corpus.save.truncated.unknown %@ -->

*Interpolated with the captured count.*

These %@ documents are the highest-scoring of a larger match, not all of it. Counts you take inside this corpus cover only these documents.

<!-- END SOURCE: corpus.save.truncated.unknown %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.captureTruncationWarning | key: corpus.save.rankedWholeMatch %@ %@ -->

*Save as Working Corpus's warning over a ranking of a whole match that listed the closest of it (#1577 lane 6), in place of the highest-scoring sentence above: these rows were chosen by a question, not by the keyword score. Interpolated with the closest count and the documents ranked inside, which are those that pass the filters chosen since.*

These %1$@ documents are the closest to your question of %2$@ matching documents, not all of them. Counts you take inside this corpus cover only these documents.

<!-- END SOURCE: corpus.save.rankedWholeMatch %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.captureTruncationWarning | key: corpus.save.rankedWholeMatch.one %@ -->

*The same when only one document is captured.*

This document is the closest to your question of %@ matching documents, not all of them. Counts you take inside this corpus cover only this document.

<!-- END SOURCE: corpus.save.rankedWholeMatch.one %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.captureTruncationWarning | key: corpus.save.rankedWholeMatch.unranked %@ %@ %@ %@ -->

*The same when rows the ranking could not rank were listed after the closest: the captured count, how many of them are the closest, the documents ranked inside, and how many it could not rank. The unranked rows are not the closest of anything, so the closest are counted apart.*

These %1$@ documents are the %2$@ closest to your question of %3$@ matching documents, and %4$@ that it could not rank. Counts you take inside this corpus cover only these documents.

<!-- END SOURCE: corpus.save.rankedWholeMatch.unranked %@ %@ %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | lines: 749–750 | key: corpus.save.checklistHiding %@ -->

*Interpolated with the hidden count.*

Checklist Mode is hiding %@ reviewed documents. They won’t be in this corpus.

<!-- END SOURCE: corpus.save.checklistHiding %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.captureChecklistWarning | key: corpus.save.checklistHiding.one -->

*The capture sheet's checklist line for one hidden document (#1683): it read "hiding 1 reviewed documents. They will not be…".*

Checklist Mode is hiding %@ reviewed document. It won’t be in this corpus.

<!-- END SOURCE: corpus.save.checklistHiding.one -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | lines: 647–648 | key: corpus.save.meaning -->

*The Save Working Corpus sheet's warning for a list saved from a Meaning search (#1598).*

These documents are the closest matches a Meaning search found, not every document on your subject. Counts you take inside this corpus cover only these documents.

<!-- END SOURCE: corpus.save.meaning -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.captureTruncationWarning | key: corpus.save.meaning.one -->

*The Meaning caution for a capture of one document (#1683): it read "These documents are…" whatever the count.*

This document is the closest match a Meaning search found, not every document on your subject. Counts you take inside this corpus cover only this document.

<!-- END SOURCE: corpus.save.meaning.one -->

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusResolver.swift | lines: 358–359 | key: corpus.save.source.meaning %@ -->

*Stored on a working corpus saved from a Meaning search, and shown wherever the corpus is listed. Interpolated with the number of rows the search returned.*

Meaning search — the %@ closest matches

<!-- END SOURCE: corpus.save.source.meaning %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | lines: 767–768 | key: corpus.save.source.meaning.one -->

*The same, when the search returned one row.*

Meaning search — the closest match

<!-- END SOURCE: corpus.save.source.meaning.one -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | key: corpus.save.wordsInMatches -->

*The caution in the Save Working Corpus sheet when the list is words found inside a Meaning list. Like the Meaning list's own caution it carries no number, since the sheet's Documents row is one line above it. Shown on iPhone and iPad since #1577 lane 4 and in the Mac's Search window since lane 5, over a list held with Search Within These Results (§7.15); written in lane 2.*

These documents are the ones among a Meaning search’s closest matches that contain your words, not every document that contains them. Counts you take inside this corpus cover only these documents.

<!-- END SOURCE: corpus.save.wordsInMatches -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | key: corpus.save.wordsInMatches.one -->

*The same caution when the capture is one document. Shown on iPhone and iPad since #1577 lane 4 and in the Mac's Search window since lane 5, over a list held with Search Within These Results (§7.15); written in lane 2.*

This document is the one among a Meaning search’s closest matches that contains your words, not every document that contains them. Counts you take inside this corpus cover only this document.

<!-- END SOURCE: corpus.save.wordsInMatches.one -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | key: corpus.save.source.wordsInMatches %@ %@ -->

*What a working corpus saved from such a list records as its source: how many documents were found, of how many closest matches. Shown on iPhone and iPad since #1577 lane 4 and in the Mac's Search window since lane 5, over a list held with Search Within These Results (§7.15); written in lane 2.*

Words found in a Meaning search’s closest matches — %1$@ of %2$@

<!-- END SOURCE: corpus.save.source.wordsInMatches %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.captureProvenanceDescription | key: corpus.save.source.wordsInMatches.within %@ %@ %@ -->

*What a working corpus saved from words found in a held Meaning list records as its source, when the list's question is known, which since #1577 lane 4 it always is: the record names both layers, the question here and the words in the corpus's own query field. %3$@ is the question in quotation marks; %1$@ of %2$@ are the rows found and the list's size.*

Words found in a Meaning search’s closest matches to %3$@ — %1$@ of %2$@

<!-- END SOURCE: corpus.save.source.wordsInMatches.within %@ %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.captureProvenanceDescription | key: corpus.save.source.rankedByMeaning %@ -->

*What a working corpus saved from a held keyword list ranked by a question records as its source (#1577 lane 4): the list it ranked, by its words in quotation marks or a browse's name. The app moves the comma inside the closing quotation mark: Search results for “Berlin,” ranked by a question (row L169, your answer 738). The question is in the corpus's own query field. Where the list was cut at its fetch ceiling, the truncation clause follows as for any search.*

Search results for %@, ranked by a question

<!-- END SOURCE: corpus.save.source.rankedByMeaning %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.captureProvenanceDescription | key: corpus.save.source.rankedByMeaning.unlabelled -->

*The same when the list has no name to give.*

Search results, ranked by a question

<!-- END SOURCE: corpus.save.source.rankedByMeaning.unlabelled -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.captureProvenanceDescription | key: corpus.save.source.rankedWholeMatch %@ %@ -->

*What follows a ranking's provenance line above when it ranked the list's whole match and listed the closest of it (#1577 lane 6), in place of the truncation clause “ — the highest-scoring … of … matches”: the closest count and the documents ranked inside. A ranking that could rank none of them records the truncation clause, since its rows are the held list's own.*

 — the closest %1$@ of %2$@ matches

<!-- END SOURCE: corpus.save.source.rankedWholeMatch %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.captureProvenanceDescription | key: corpus.save.source.rankedWholeMatch.unranked %@ %@ %@ -->

*The same when rows the ranking could not rank were listed after the closest: %3$@ is how many.*

 — the closest %1$@ of %2$@ matches, and %3$@ not ranked

<!-- END SOURCE: corpus.save.source.rankedWholeMatch.unranked %@ %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.captureProvenanceDescription | key: corpus.save.source.checklist.one -->

*Added to a corpus's source when Checklist Mode hid one document from the capture (#1683): it read "; 1 reviewed documents excluded". The plural is not in this file.*

; %@ reviewed document excluded

<!-- END SOURCE: corpus.save.source.checklist.one -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.captureProvenanceDescription | key: corpus.save.source.narrowed %@ %@ -->

*What a working corpus records when its search was narrowed beyond its words (#1758): %1$@ is the source above ("Search results", or a Meaning search's closest matches), %2$@ what narrowed it, its phrases joined by semicolons, as "year 1945". The truncation and checklist clauses follow it. The corpus records its words apart, in its own query field.*

%1$@ (%2$@)

<!-- END SOURCE: corpus.save.source.narrowed %@ %@ -->

<!-- SOURCE: FRUSExplorer/Search/SaveWorkingCorpusSheet.swift | SaveWorkingCorpusSheet.body | key: corpus.save.narrowedBy -->

*The Save Working Corpus sheet's row under From when the search was narrowed beyond its words (#1758): its value is the phrases above, as "year 1945". The phrases are the method appendix's own words for a search's scope (`SearchScopeSignature.describe`), with the two below, each with its singular.*

Narrowed by

<!-- END SOURCE: corpus.save.narrowedBy -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.narrowing(ofRowsSignedBy:resources:locale:) | key: corpus.save.narrowing.volumes %@ -->

*A narrowing phrase for a search limited to a set of volumes (#1758), where the appendix says "12 volumes", which after "Search results" would read as a count of the corpus. Interpolated with the number of volumes.*

within %@ volumes

<!-- END SOURCE: corpus.save.narrowing.volumes %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.narrowing(ofRowsSignedBy:resources:locale:) | key: corpus.save.narrowing.volumes.one -->

*The same for one volume.*

within %@ volume

<!-- END SOURCE: corpus.save.narrowing.volumes.one -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.narrowing(ofRowsSignedBy:resources:locale:) | key: corpus.save.narrowing.documents %@ -->

*A narrowing phrase for a search run inside a set of documents (#1758): an applied working corpus, a project's History, or both. Interpolated with the number of documents.*

within a set of %@ documents

<!-- END SOURCE: corpus.save.narrowing.documents %@ -->

<!-- SOURCE: FRUSCoreKit/Search/ResultSetScope.swift | ResultSetScope.narrowing(ofRowsSignedBy:resources:locale:) | key: corpus.save.narrowing.documents.one -->

*The same for a set of one document.*

within a set of %@ document

<!-- END SOURCE: corpus.save.narrowing.documents.one -->

<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | lines: 70–71 | key: search.checklist.loggingOff -->

*Shown under the results count on iPhone, iPad and Mac while Checklist Mode is on and Settings ▸ Research ▸ Research Sessions ▸ Log Research Sessions is off (#1592).*

Opening a result does not hide it while Log Research Sessions is off in Settings. Mark Reviewed still hides a result.

<!-- END SOURCE: search.checklist.loggingOff -->

<!-- SOURCE: FRUSCoreKit/Search/ChecklistCopy.swift | ChecklistCopy.hidden | key: search.checklist.hiddenBanner.v2 %@ -->

*The checklist strip's count of what Checklist Mode is hiding, on iPhone, iPad and Mac, beside “Nothing hidden”. Grouped since #1683: its `%lld` key read "1852 reviewed hidden" beside the selection's "1,852 results marked reviewed".*

%@ reviewed hidden

<!-- END SOURCE: search.checklist.hiddenBanner.v2 %@ -->

<!-- SOURCE: FRUSExplorer/Search/SearchFilterView.swift | lines: 980–981 | key: search.corpus.footer -->

A working corpus is a fixed set of documents. Applying one searches only inside it. Manage them in Settings or in Browse, where corpora can be combined into new ones.

<!-- END SOURCE: search.corpus.footer -->

<!-- SOURCE: FRUSExplorer/Search/SearchFilterView.swift | lines: 1039–1040 | key: search.corpus.noneIndexed %@ -->

*Interpolated with the corpus name.*

None of “%@” is indexed on this device yet — download and index its volumes first.

<!-- END SOURCE: search.corpus.noneIndexed %@ -->

#### Inside one of your sets — over the results, and in Filters

*A working corpus had this line; a collection, a saved search and the documents another search looked in have it since L194 (your answer 1023), when Corpus Analytics or a word cloud opens Search inside one. `%@` is the set's name.*

<!-- SOURCE: FRUSCoreKit/Search/NamedDocumentSet.swift | DocumentSetCopy.banner | lines: 168–168 | key: search.corpusScope.label %@ -->

Inside “%@”

<!-- END SOURCE: search.corpusScope.label %@ -->

#### Inside one of your sets — the button that leaves it

*In Filters, and what VoiceOver says of the ✕ over the results. For another search's documents it is a held list's, “Stop searching within these results.”*

<!-- SOURCE: FRUSCoreKit/Search/NamedDocumentSet.swift | DocumentSetCopy.leave | lines: 246–250 | keys: search.corpusScope.clear.a11y, search.setScope.leave.collection, search.setScope.leave.savedSearch -->

**A working corpus:** Leave this working corpus

**A collection:** Leave this collection

**A saved search:** Leave this saved search

<!-- END SOURCE: search.corpusScope.clear.a11y, search.setScope.leave.* -->

#### Tooltip — the ✕ that leaves it

<!-- SOURCE: FRUSCoreKit/Search/NamedDocumentSet.swift | DocumentSetCopy.leaveHelp | lines: 263–270 | keys: search.corpusScope.clear.help, search.setScope.leave.collection.help, search.setScope.leave.savedSearch.help -->

**A working corpus:** Leave this working corpus and search the full scope again

**A collection:** Leave this collection and search the full scope again

**A saved search:** Leave this saved search and search the full scope again

<!-- END SOURCE: search.corpusScope.clear.help, search.setScope.leave.*.help -->

#### Over the results — a saved search inside the documents it was saved with

*A search saved inside a working corpus opens inside it again since L195 (your answer 1037), under the corpus's name. This is the line where the app has no name for the set: a corpus that's been deleted, or a project's History scope. Interpolated at runtime — keep every `%@`, `%1$@` and `%2$@` exactly as written, numbers included.*

<!-- SOURCE: FRUSCoreKit/Search/NamedDocumentSet.swift | DocumentSetCopy.banner | lines: 182–183 | keys: search.setScope.savedWith.one %@, search.setScope.savedWith %@ -->

**One:** Inside %@ document saved with this search

**More:** Inside %@ documents saved with this search

<!-- END SOURCE: search.setScope.savedWith.one/.savedWith -->

#### The button that leaves those documents

<!-- SOURCE: FRUSCoreKit/Search/NamedDocumentSet.swift | DocumentSetCopy.leave | lines: 190–190 | key: search.setScope.leave.savedWith -->

Leave these documents

<!-- END SOURCE: search.setScope.leave.savedWith -->

#### Tooltip — the ✕ that leaves them

<!-- SOURCE: FRUSCoreKit/Search/NamedDocumentSet.swift | DocumentSetCopy.leaveHelp | lines: 197–198 | key: search.setScope.leave.savedWith.help -->

Leave these documents and search the full scope again

<!-- END SOURCE: search.setScope.leave.savedWith.help -->

#### Over the results — a saved search that leaves out a project's documents

*A search saved with* Only new to this project *leaves out the documents the project had that day (L195, your answer 1037). It is a line of its own under the one above, and a row in Filters.*

<!-- SOURCE: FRUSCoreKit/Search/NamedDocumentSet.swift | DocumentSetCopy.onlyNew | lines: 213–215 | keys: search.leftOut.label %@, search.leftOut.label.undated -->

**With the day the search was saved:** Only new to your project as of %@

**Where the search has no day:** Only new to your project

<!-- END SOURCE: search.leftOut.label/.undated -->

#### The button that takes them in again

<!-- SOURCE: FRUSCoreKit/Search/NamedDocumentSet.swift | DocumentSetCopy.includeLeftOut | lines: 221–221 | key: search.leftOut.include -->

Include your project’s documents

<!-- END SOURCE: search.leftOut.include -->

#### Tooltip — the ✕ that takes them in again

<!-- SOURCE: FRUSCoreKit/Search/NamedDocumentSet.swift | DocumentSetCopy.includeLeftOutHelp | lines: 226–226 | key: search.leftOut.include.help -->

Include your project’s documents and search again

<!-- END SOURCE: search.leftOut.include.help -->

#### A set with no indexed volume — in Filters, and under “No Results”

*Filters has had it for a volume scope. Since L195 it is also under* No Results *for a saved search whose working corpus has no volume indexed here.*

<!-- SOURCE: FRUSCoreKit/Search/NamedDocumentSet.swift | DocumentSetCopy.noneIndexed | lines: 235–236 | key: search.scope.custom.noneIndexed %@ -->

No volumes of “%@” are indexed yet — download and index its volumes first.

<!-- END SOURCE: search.scope.custom.noneIndexed %@ -->

---

### 7.7a Working corpora combined and divided (L66)

*Row L66 of the plan of record from 2026-11-25 (decisions 263 and 265): corpora chosen in a list made into a new corpus, every document any of them holds (*Combine…*), the documents all of them hold (*Documents in Common…*), or one's without another's (*Subtract…*); and a part of a corpus chosen on its own screen, or the rest of it, saved as a new one. Every action makes a new corpus and leaves its sources as they were: the owner retracted L67, which would have edited a corpus in place ("They should remain fixed and reproducible"). **These words are the row's proposal, and the owner's to choose** (decision 265: "labels that sustain their reproducibility"): a new corpus's name and description say how it was made, and name each source by what stays true of it — its name then, its count, its capture's day, its own description and its query — so the set can be made again after a source is renamed or deleted. The samples below are written with two corpora, “Berlin” (3 documents, captured Oct 3, 2026, from a search for berlin wall) and “Cuba” (2 documents, captured Oct 5, 2026, from Chronology), sharing one document.*

*Source: `FRUSCoreKit/Models/WorkingCorpusDerivation.swift` (the rule and its words, which FRUS Explorer Light can use too), `FRUSExplorer/Settings/WorkingCorpusActions.swift` (the lists' actions and questions), `FRUSExplorer/Search/SaveWorkingCorpusSheet.swift` (the save's name field)*

#### The lists' actions

*In the bar *Select* pins over Settings ▸ Working Corpora, Browse ▸ Working Corpora and, on the Mac, the corpora list's context menu for the corpora selected. Each item's second line is drawn under its name, and a menu cuts it after three lines on an iPhone, so *Subtract…*'s leads with what it needs.*

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.combine | lines: 77–77 | key: corpora.action.combine | shared: iOS+macOS (single edit point) -->

Combine…

<!-- END SOURCE: corpora.action.combine -->

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.combineHelp | lines: 97–98 | key: corpora.action.combine.help | shared: iOS+macOS (single edit point) -->

A new corpus of every document the chosen corpora hold, each once

<!-- END SOURCE: corpora.action.combine.help -->

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.inCommon | lines: 82–82 | key: corpora.action.inCommon | shared: iOS+macOS (single edit point) -->

Documents in Common…

<!-- END SOURCE: corpora.action.inCommon -->

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.inCommonHelp | lines: 103–104 | key: corpora.action.inCommon.help | shared: iOS+macOS (single edit point) -->

A new corpus of the documents every chosen corpus holds

<!-- END SOURCE: corpora.action.inCommon.help -->

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.subtract | lines: 87–87 | key: corpora.action.subtract | shared: iOS+macOS (single edit point) -->

Subtract…

<!-- END SOURCE: corpora.action.subtract -->

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.subtractHelp | lines: 109–110 | key: corpora.action.subtract.help | shared: iOS+macOS (single edit point) -->

Choose two: a new corpus of one’s documents that the other does not hold.

<!-- END SOURCE: corpora.action.subtract.help -->

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.deleteChosen | lines: 92–92 | key: corpora.action.deleteChosen | shared: iOS+macOS (single edit point) -->

Delete…

<!-- END SOURCE: corpora.action.deleteChosen -->

#### Deleting the corpora chosen

*Every way to delete a corpus asks first since row L174 (your answers 788 and 813): the selection's *Delete…*, a row's swipe and a row's menu. One corpus is named, “Delete “Berlin 1961”?” (*Asking before a delete*, in `09-Settings-and-App.md`), and several are counted, in the title below. The first message is for one corpus and the second for several.*

<!-- SOURCE: FRUSExplorer/Settings/DeleteQuestion.swift | DeleteQuestion.corpora(named:) | lines: 125–126 | key: corpora.delete.title.many %@ | shared: iOS+macOS (single edit point) -->

Delete %@ Working Corpora?

<!-- END SOURCE: corpora.delete.title.many %@ -->

<!-- SOURCE: FRUSExplorer/Settings/DeleteQuestion.swift | DeleteQuestion.corpora(named:) | lines: 118–119 | key: corpora.delete.message.one | shared: iOS+macOS (single edit point) -->

The app deletes it on your other devices too, once they sync. Any corpora you made from it stay as they are.

<!-- END SOURCE: corpora.delete.message.one -->

#### Deleting a working corpus with no name — the question

<!-- SOURCE: FRUSExplorer/Settings/DeleteQuestion.swift | DeleteQuestion.corpora | lines: 116–117 | key: corpora.delete.title | shared: iOS+macOS (single edit point) -->

Delete Working Corpus?

<!-- END SOURCE: corpora.delete.title -->

#### Deleting one chosen working corpus — the question, counted

<!-- SOURCE: FRUSExplorer/Settings/DeleteQuestion.swift | DeleteQuestion.corpora | lines: 123–124 | key: corpora.delete.title.one %@ | shared: iOS+macOS (single edit point) -->

Delete %@ Working Corpus?

<!-- END SOURCE: corpora.delete.title.one %@ -->

<!-- SOURCE: FRUSExplorer/Settings/DeleteQuestion.swift | DeleteQuestion.corpora(named:) | lines: 127–128 | key: corpora.delete.message.many | shared: iOS+macOS (single edit point) -->

The app deletes them on your other devices too, once they sync. Any corpora you made from them stay as they are.

<!-- END SOURCE: corpora.delete.message.many -->

#### Subtract… — which corpus keeps its documents

*Asked when two corpora are chosen. Each answer is interpolated with the two corpora's names, the kept one first: “Berlin” without “Cuba”, then “Cuba” without “Berlin”.*

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.subtractTitle | lines: 115–115 | key: corpora.subtract.title | shared: iOS+macOS (single edit point) -->

Subtract Which?

<!-- END SOURCE: corpora.subtract.title -->

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.subtractMessage | lines: 120–121 | key: corpora.subtract.message | shared: iOS+macOS (single edit point) -->

The new corpus holds the documents of the first that the second does not hold. Both seeds stay as they are.

<!-- END SOURCE: corpora.subtract.message -->

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.subtractChoice(keeping:removing:) | lines: 131–131 | key: corpora.subtract.choice %@ %@ | shared: iOS+macOS (single edit point) -->

“%1$@” without “%2$@”

<!-- END SOURCE: corpora.subtract.choice %@ %@ -->

#### A corpus's screen — a part saved as a new corpus

*On a corpus's own screen *Select* pins the same bar; its Actions save the documents chosen, or the rest. While documents are chosen, each volume's header offers its whole run at once.*

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.saveChosen | lines: 137–137 | key: corpora.part.saveChosen | shared: iOS+macOS (single edit point) -->

Save the Chosen as a Corpus…

<!-- END SOURCE: corpora.part.saveChosen -->

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.saveRest | lines: 142–142 | key: corpora.part.saveRest | shared: iOS+macOS (single edit point) -->

Save the Rest as a Corpus…

<!-- END SOURCE: corpora.part.saveRest -->

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.chooseVolume | lines: 147–147 | key: corpora.part.chooseVolume | shared: iOS+macOS (single edit point) -->

Choose All

<!-- END SOURCE: corpora.part.chooseVolume -->

<!-- SOURCE: FRUSExplorer/Settings/WorkingCorpusActions.swift | WorkingCorpusActionCopy.unchooseVolume | lines: 152–152 | key: corpora.part.unchooseVolume | shared: iOS+macOS (single edit point) -->

Choose None

<!-- END SOURCE: corpora.part.unchooseVolume -->

#### The save's question — the name

*The question every save of a corpus asks (*Save as Working Corpus?*, in `05-Analytics.md`), with a field for the name when the corpus is made from others, filled in with the name by rule below. A field left empty saves under that name.*

<!-- SOURCE: FRUSExplorer/Search/SaveWorkingCorpusSheet.swift | WorkingCorpusSaveModifier | lines: 298–298 | key: workingCorpus.capture.confirm.name | shared: iOS+macOS (single edit point) -->

Name

<!-- END SOURCE: workingCorpus.capture.confirm.name -->

#### The new corpus's name, by rule

*Each name is followed by “ — ” and the save's stamp, as every capture's name is: “Berlin and Cuba, combined — Nov 29, 2026 at 10:15 AM”. Sources are named oldest capture first, so one set of corpora is named alike from either list. Search's filter finds an applied corpus by its name, and names are not unique, so the stamp tells two saves apart.*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.combine | lines: 200–201 | key: workingCorpus.derive.combine.name %@ | shared: iOS+macOS (single edit point) -->

*The sources' names joined as a list: “Berlin and Cuba, combined”.*

%@, combined

<!-- END SOURCE: workingCorpus.derive.combine.name %@ -->

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.inCommon | lines: 229–230 | key: workingCorpus.derive.inCommon.name %@ | shared: iOS+macOS (single edit point) -->

*“Berlin and Cuba, in common”.*

%@, in common

<!-- END SOURCE: workingCorpus.derive.inCommon.name %@ -->

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.subtract | lines: 255–256 | key: workingCorpus.derive.subtract.name %@ %@ | shared: iOS+macOS (single edit point) -->

*The kept corpus, then the other: “Berlin without Cuba”.*

%1$@ without %2$@

<!-- END SOURCE: workingCorpus.derive.subtract.name %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.part | lines: 298–299 | key: workingCorpus.derive.part.chosen.name.one %@ %@ | shared: iOS+macOS (single edit point) -->

*The documents chosen, their count first: “1 document of Berlin”.*

%1$@ document of %2$@

<!-- END SOURCE: workingCorpus.derive.part.chosen.name.one %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.part | lines: 303–304 | key: workingCorpus.derive.part.chosen.name.many %@ %@ | shared: iOS+macOS (single edit point) -->

*“2 documents of Berlin”.*

%1$@ documents of %2$@

<!-- END SOURCE: workingCorpus.derive.part.chosen.name.many %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.part | lines: 300–301 | key: workingCorpus.derive.part.rest.name.one %@ %@ | shared: iOS+macOS (single edit point) -->

*The rest of a choice: “Berlin without its 1 chosen document”.*

%2$@ without its %1$@ chosen document

<!-- END SOURCE: workingCorpus.derive.part.rest.name.one %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.part | lines: 305–306 | key: workingCorpus.derive.part.rest.name.many %@ %@ | shared: iOS+macOS (single edit point) -->

*“Berlin without its 2 chosen documents”.*

%2$@ without its %1$@ chosen documents

<!-- END SOURCE: workingCorpus.derive.part.rest.name.many %@ %@ -->

#### The new corpus's description — how it was made

*Recorded with the corpus, and shown wherever a corpus's description is: under its row in both lists and in Search's filter, and in the method appendix. Each source is named by the phrase under **Each source**, below.*

*Samples:*
- *Combine… — Combined from 2 working corpora, each document once: “Berlin” (3 documents, captured Oct 3, 2026; Search results; from “berlin wall”) and “Cuba” (2 documents, captured Oct 5, 2026; Chronology, Oct 1 – 31, 1962: every document whose dates overlap the range)*
- *Documents in Common… — In common to 2 working corpora, the documents that each of them holds: “Berlin” (…) and “Cuba” (…)*
- *Subtract… — Subtracted: the documents of “Berlin” (…) that “Cuba” (…) does not hold*
- *The chosen part — Chosen by hand from “Berlin” (…): 2 documents (every one it holds in FRUS, 1961–1963, vol. XIV)* (since L94 a volume is named as it is cited, where it was named by its id, frus1961-63v14)
- *The rest — Chosen by hand from “Berlin” (…): all but 1 document*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.DescriptionFormat.combine | lines: 451–452 | key: workingCorpus.derive.combine.source %@ %@ | shared: iOS+macOS (single edit point) -->

*Interpolated with how many corpora, grouped, then their phrases joined as a list.*

Combined from %1$@ working corpora, each document once: %2$@

<!-- END SOURCE: workingCorpus.derive.combine.source %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.DescriptionFormat.inCommon | lines: 456–457 | key: workingCorpus.derive.inCommon.source %@ %@ | shared: iOS+macOS (single edit point) -->

In common to %1$@ working corpora, the documents that each of them holds: %2$@

<!-- END SOURCE: workingCorpus.derive.inCommon.source %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.DescriptionFormat.subtract | lines: 461–462 | key: workingCorpus.derive.subtract.source %@ %@ | shared: iOS+macOS (single edit point) -->

*The kept corpus's phrase, then the other's.*

Subtracted: the documents of %1$@ that %2$@ does not hold

<!-- END SOURCE: workingCorpus.derive.subtract.source %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.DescriptionFormat.chosen | lines: 466–467 | key: workingCorpus.derive.part.chosen.source %@ %@ | shared: iOS+macOS (single edit point) -->

*The corpus's phrase, then what was chosen: “2 documents”, with the volumes chosen whole after it (below).*

Chosen by hand from %1$@: %2$@

<!-- END SOURCE: workingCorpus.derive.part.chosen.source %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.DescriptionFormat.rest | lines: 471–472 | key: workingCorpus.derive.part.rest.source %@ %@ | shared: iOS+macOS (single edit point) -->

Chosen by hand from %1$@: all but %2$@

<!-- END SOURCE: workingCorpus.derive.part.rest.source %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.choicePhrase(chosen:in:volumeNames:locale:) | lines: 510–511 | key: workingCorpus.derive.part.volumes %@ %@ | shared: iOS+macOS (single edit point) -->

*Where the choice took every document the corpus holds in a volume: the count, then the volumes as they are cited (“FRUS, 1961–1963, vol. VI”; by id until L94, “frus1961-63v06”, and still for a volume the catalogue does not hold), joined as a list.*

%1$@ (every one it holds in %2$@)

<!-- END SOURCE: workingCorpus.derive.part.volumes %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.choicePhrase(chosen:in:volumeNames:locale:) | lines: 513–514 | key: workingCorpus.derive.part.volumesAndMore %@ %@ %@ | shared: iOS+macOS (single edit point) -->

*The same, with documents chosen besides: “43 documents (every one it holds in FRUS, 1961–1963, vol. XIV, and 3 more)”.*

%1$@ (every one it holds in %2$@, and %3$@ more)

<!-- END SOURCE: workingCorpus.derive.part.volumesAndMore %@ %@ %@ -->

#### Each source

*A source as a description names it: its name in quotation marks, then in parentheses its count and its capture's day, its own description, its query and, where it was not whole, what it records of that, the parts after the first separated by semicolons. A Meaning search's closest matches are recorded as cut short, and their own description says what they are, so nothing is added for one.*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.sourcePhrase(_:locale:timeZone:) | lines: 356–356 | key: workingCorpus.derive.source %@ %@ | shared: iOS+macOS (single edit point) -->

*The quoted name, then the parts: “Berlin” (3 documents, captured Oct 3, 2026; Search results; from “berlin wall”).*

%1$@ (%2$@)

<!-- END SOURCE: workingCorpus.derive.source %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.quoted(_:) | lines: 541–541 | key: workingCorpus.derive.quoted %@ | shared: iOS+macOS (single edit point) -->

*A corpus's name, quoted, wherever these sentences name one.*

“%@”

<!-- END SOURCE: workingCorpus.derive.quoted %@ -->

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.sourcePhrase(_:locale:timeZone:) | lines: 330–331 | key: workingCorpus.derive.source.captured %@ %@ | shared: iOS+macOS (single edit point) -->

*The count (“3 documents”), then the capture's day, abbreviated.*

%1$@, captured %2$@

<!-- END SOURCE: workingCorpus.derive.source.captured %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.sourcePhrase(_:locale:timeZone:) | lines: 341–342 | key: workingCorpus.derive.source.query %@ | shared: iOS+macOS (single edit point) -->

*The query it was captured from; a query that is one phrase is quoted once, without its own marks.*

from “%@”

<!-- END SOURCE: workingCorpus.derive.source.query %@ -->

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.sourcePhrase(_:locale:timeZone:) | lines: 348–349 | key: workingCorpus.derive.source.cutShort | shared: iOS+macOS (single edit point) -->

*A source whose capture stopped short of what it matched.*

cut short at its capture

<!-- END SOURCE: workingCorpus.derive.source.cutShort -->

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.sourcePhrase(_:locale:timeZone:) | lines: 351–352 | key: workingCorpus.derive.source.unrecorded | shared: iOS+macOS (single edit point) -->

*A source captured before the app recorded it.*

whether its capture was whole is not recorded

<!-- END SOURCE: workingCorpus.derive.source.unrecorded -->

#### Said before the save, and why nothing is saved

*The note follows the description and the coverage in the save's question. A refusal is the toast, as Chronology's refusal of a range is.*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.sameDocumentsNote(as:) | lines: 410–411 | key: workingCorpus.derive.note.same %@ | shared: iOS+macOS (single edit point) -->

*When the new corpus holds just one source's documents: a combination with a corpus inside another, or a subtraction that takes nothing away. The name is in quotation marks, and the app moves the period inside them: “Berlin.” (row L169, your answer 738).*

It holds the same documents as %@.

<!-- END SOURCE: workingCorpus.derive.note.same %@ -->

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.Outcome.refusal(locale:) | lines: 150–151 | key: workingCorpus.derive.refused.overBudget %@ %@ | shared: iOS+macOS (single edit point) -->

*The owner's answer of 2026-11-29: “Refuse, say both numbers”. Interpolated with the count and the record's budget, 15,000, both grouped.*

The new corpus would hold %1$@ documents, more than the %2$@ a working corpus keeps. Nothing was saved.

<!-- END SOURCE: workingCorpus.derive.refused.overBudget %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.Outcome.refusal(locale:) | lines: 154–155 | key: workingCorpus.derive.refused.nothingInCommon %@ | shared: iOS+macOS (single edit point) -->

*The corpora's names, quoted, joined as a list: “Berlin” and “Cuba”, or “Berlin,” “Cuba,” and “Laos”, with each comma inside its quotation mark since row L169 (your answer 738).*

%@ have no document in common. Nothing was saved.

<!-- END SOURCE: workingCorpus.derive.refused.nothingInCommon %@ -->

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.Outcome.refusal(locale:) | lines: 160–161 | key: workingCorpus.derive.refused.nothingLeft %@ %@ | shared: iOS+macOS (single edit point) -->

*Both names are in quotation marks, and the app moves the comma inside the second's: “Berlin,” so nothing would be left (row L169, your answer 738).*

Every document of %1$@ is in %2$@, so nothing would be left. Nothing was saved.

<!-- END SOURCE: workingCorpus.derive.refused.nothingLeft %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.Outcome.refusal(locale:) | lines: 164–165 | key: workingCorpus.derive.refused.nothingChosen | shared: iOS+macOS (single edit point) -->

No document is chosen. Nothing was saved.

<!-- END SOURCE: workingCorpus.derive.refused.nothingChosen -->

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.Outcome.refusal(locale:) | lines: 167–168 | key: workingCorpus.derive.refused.allChosen %@ | shared: iOS+macOS (single edit point) -->

Every document of %@ is chosen, so nothing would be left. Nothing was saved.

<!-- END SOURCE: workingCorpus.derive.refused.allChosen %@ -->

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusDerivation.swift | WorkingCorpusDerivation.Outcome.refusal(locale:) | lines: 171–172 | key: workingCorpus.derive.refused.tooFew | shared: iOS+macOS (single edit point) -->

*Not reached from the lists, which dim each action until enough are chosen; a host that calls the rule with too few gets it.*

Choose the working corpora to make the new one from. Nothing was saved.

<!-- END SOURCE: workingCorpus.derive.refused.tooFew -->

---

### 7.7b A collection, a tag or a saved search saved as a working corpus (L195)

*(New with L195; your answers 755, 1025 to 1027. The question is a result set's own, “Save as Working Corpus?”: where the documents come from, how many are indexed here, then these lines. The corpus is named for the set and the day.)*

#### The item in a row's menu

*In Research, Collections, Saved Searches and the Mac's* Manage Collections…*. The Mac's Collection menu declares it too, as* `menu.collection.saveAsWorkingCorpus` *(`FRUSExplorerApp.swift`): change both.*

<!-- SOURCE: FRUSExplorer/Search/SaveSetAsWorkingCorpus.swift | SaveAsWorkingCorpusButton.body | lines: 203–203 | key: workingCorpus.set.save -->

Save as Working Corpus…

<!-- END SOURCE: workingCorpus.set.save -->

#### At the top of the screen, while a saved search runs

*Only where it takes longer than a moment.*

<!-- SOURCE: FRUSExplorer/Search/SaveSetAsWorkingCorpus.swift | View.savesAsWorkingCorpus | lines: 228–228 | key: workingCorpus.set.searching -->

Running the saved search…

<!-- END SOURCE: workingCorpus.set.searching -->

#### Where the documents come from

*The first line of the question, and what the corpus says of itself ever after. What the search was narrowed by follows it in parentheses. Interpolated at runtime — keep every `%@`, `%1$@` and `%2$@` exactly as written, numbers included.*

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusSetSave.swift | WorkingCorpusSetSave.SourceForm | lines: 167–172 | keys: workingCorpus.set.source.collection %@, workingCorpus.set.source.smartCollection %@, workingCorpus.set.source.tag %@, workingCorpus.set.source.savedSearch %@ -->

**A collection:** The collection “%@”

**A smart collection:** The smart collection “%@”

**A tag:** The tag “%@”

**A saved search:** The saved search “%@”

<!-- END SOURCE: workingCorpus.set.source.* -->

#### In the question — documents that a tag leaves out

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusSetSave.swift | WorkingCorpusSetSave.notes | lines: 204–207 | keys: workingCorpus.set.onlyOnNotes.one %@, workingCorpus.set.onlyOnNotes %@ -->

**One:** This leaves out %@ document that has the tag only on a note.

**More:** This leaves out %@ documents that have the tag only on a note.

<!-- END SOURCE: workingCorpus.set.onlyOnNotes.one/.many -->

#### In the question — the last line

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusSetSave.swift | WorkingCorpusSetSave.notes | lines: 197–226 | keys: workingCorpus.set.keeps.collection.one, workingCorpus.set.keeps.collection, workingCorpus.set.keeps.smartCollection.one, workingCorpus.set.keeps.smartCollection, workingCorpus.set.keeps.tag.one, workingCorpus.set.keeps.tag, workingCorpus.set.keeps.savedSearch.one, workingCorpus.set.keeps.savedSearch -->

**A collection, one document:** The corpus keeps this document, however you change the collection later.

**A collection, more:** The corpus keeps these documents, however you change the collection later.

**A smart collection, one document:** The corpus keeps this document, whatever its saved search finds later.

**A smart collection, more:** The corpus keeps these documents, whatever its saved search finds later.

**A tag, one document:** The corpus keeps this document, whatever you tag later.

**A tag, more:** The corpus keeps these documents, whatever you tag later.

**A saved search, one document:** The corpus keeps this document, whatever the search finds later.

**A saved search, more:** The corpus keeps these documents, whatever the search finds later.

<!-- END SOURCE: workingCorpus.set.keeps.* -->

#### At the top of the screen — why there is nothing to save

<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusSetSave.swift | WorkingCorpusSetSave.Refusal.sentence | lines: 103–110 | keys: workingCorpus.set.findsNothing, workingCorpus.set.searchFailed, workingCorpus.set.followedSearchGone -->

**The search finds nothing:** This saved search finds nothing in the volumes you’ve indexed, so there’s nothing to save.

**The search couldn’t run:** The app couldn’t run this saved search. Try again in a moment, or index the volumes again if this keeps happening.

**A smart collection whose saved search is gone:** The saved search this collection follows has been deleted, so there’s nothing to save.

<!-- END SOURCE: workingCorpus.set.findsNothing/.searchFailed/.followedSearchGone -->

### 7.7c A working corpus's documents as a list of citations (L195)

*(New with L195; your answers 755, 1032 to 1034. In a corpus's menu, in Browse and in Settings, and in the toolbar over its documents.)*

#### The menu

<!-- SOURCE: FRUSExplorer/Citation/ExportCitations.swift | ExportCitationsMenu.body | lines: 109–109 | key: corpora.exportCitations -->

Export Citations

<!-- END SOURCE: corpora.exportCitations -->

#### Tooltip — the toolbar's menu, on the Mac

<!-- SOURCE: FRUSExplorer/Citation/ExportCitations.swift | ExportCitationsMenu.body | lines: 111–112 | key: corpora.exportCitations.help -->

Export this corpus’s documents as a list of citations

<!-- END SOURCE: corpora.exportCitations.help -->

#### Its three items

<!-- SOURCE: FRUSCoreKit/Citation/CitationList.swift | CitationList.Format.menuTitle | lines: 79–81 | keys: citationList.format.csv, citationList.format.bibtex, citationList.format.ris -->

**CSV:** CSV…

**BibTeX:** BibTeX…

**RIS:** RIS…

<!-- END SOURCE: citationList.format.* -->

#### What each is for, under its name

<!-- SOURCE: FRUSCoreKit/Citation/CitationList.swift | CitationList.Format.purpose | lines: 88–90 | keys: citationList.format.csv.purpose, citationList.format.bibtex.purpose, citationList.format.ris.purpose -->

**CSV:** For a spreadsheet

**BibTeX:** For LaTeX or a reference manager

**RIS:** For Zotero or EndNote

<!-- END SOURCE: citationList.format.*.purpose -->

#### At the top of the screen, while a long list is written

<!-- SOURCE: FRUSExplorer/Citation/ExportCitations.swift | ExportCitationsModifier.writing | lines: 158–159 | keys: corpora.exportCitations.writing.one %@, corpora.exportCitations.writing %@ -->

**One:** Writing %@ citation…

**More:** Writing %@ citations…

<!-- END SOURCE: corpora.exportCitations.writing.one/.many -->

#### The lines at the top of the CSV and of the BibTeX file

*The RIS file has none: the format has no place for a comment. Interpolated at runtime — keep every `%@`, `%1$@` and `%2$@` exactly as written, numbers included.*

<!-- SOURCE: FRUSCoreKit/Citation/CitationList.swift | CitationList.heading | lines: 252–284 | keys: citationList.heading.corpus %@, citationList.heading.from %@, citationList.heading.from.search %@ %@, citationList.heading.saved %@, citationList.heading.documents %@ %@, citationList.heading.notIndexed.one %@, citationList.heading.notIndexed %@ %@, citationList.heading.made %@ %@ -->

**Its name:** Working corpus: %@ *(“Working corpus: Berlin airlift”)*

**Where it came from:** From: %@ *(“From: The tag “Containment””)*

**The same, for a search and its words:** %1$@ for “%2$@” *(“From: Search results for “Berlin airlift””)*

**The day it was saved:** Saved: %@ *(“Saved: October 21, 2026”)*

**How many documents:** Documents: %1$@, in %2$@ *(“Documents: 282, in 66 volumes”)*

**One that isn’t indexed:** Not indexed on this device: %1$@ of these documents. It is cited by volume and number, with no title or date.

**More that aren’t:** Not indexed on this device: %1$@ of these documents, in %2$@. They are cited by volume and number, with no title or date. *(“… 28 of these documents, in 2 volumes. …”)*

**What made the file:** Made with FRUS Explorer %1$@ on %2$@ *(“Made with FRUS Explorer 1.2 on December 31, 2026”)*

<!-- END SOURCE: citationList.heading.* -->

#### The CSV's columns

*The fifth is filled in only for a document that covers more than a day.*

<!-- SOURCE: FRUSCoreKit/Citation/CitationList.swift | CitationList.columns | lines: 235–241 | keys: citationList.column.volume, citationList.column.title, citationList.column.document, citationList.column.date, citationList.column.lastDate, citationList.column.citation, citationList.column.address -->

**First:** Volume

**Second:** Title

**Third:** Document

**Fourth:** Date

**Fifth:** Last date

**Sixth:** Citation

**Seventh:** Address

<!-- END SOURCE: citationList.column.* -->

#### What History calls each

*Under the corpus's name, with how many documents the file lists.*

<!-- SOURCE: FRUSCoreKit/Citation/CitationList.swift | CitationList.Format.recordedName | lines: 97–99 | keys: citationList.recorded.csv, citationList.recorded.bibtex, citationList.recorded.ris -->

**CSV:** Citations (CSV)

**BibTeX:** Citations (BibTeX)

**RIS:** Citations (RIS)

<!-- END SOURCE: citationList.recorded.* -->

---

### 7.8 The method appendix

*Source: `FRUSExplorer/Export/QueryMethodAppendix.swift, ResearchDataExportView.swift`*

<!-- SOURCE: FRUSCoreKit/Export/QueryMethodAppendix.swift | key: appendix.caveat.snapshot.v2 -->

Each count is what the search found when it ran, in the volumes downloaded to that device at the time. FRUS Explorer does not run the search again. Run today, in other volumes or a newer version of FRUS Explorer, the same search may give a different count.

<!-- END SOURCE: appendix.caveat.snapshot.v2 -->

<!-- SOURCE: FRUSCoreKit/Export/QueryMethodAppendix.swift | QueryMethodAppendix.caveats(place:locale:) | lines: 657–658 | key: appendix.caveat.snapshot.server.v2 -->

*On a server (#2197): the web edition prints this in place of the sentence above. A project's searches may have run on the web edition's server or, before the project came to it, in the app on a device, so it names either. The app never prints it.*

Each count is what the search found when it ran, in the volumes indexed on the server or device that ran it at the time. FRUS Explorer does not run the search again. Run today, in other volumes or a newer version of FRUS Explorer, the same search may give a different count.

<!-- END SOURCE: appendix.caveat.snapshot.server.v2 -->

<!-- SOURCE: FRUSCoreKit/Export/QueryMethodAppendix.swift | key: appendix.caveat.zero.one -->

One of these searches found nothing. No document in the volumes downloaded at the time matched it, which does not mean that the FRUS series holds none.

<!-- END SOURCE: appendix.caveat.zero.one -->

<!-- SOURCE: FRUSCoreKit/Export/QueryMethodAppendix.swift | QueryMethodAppendix.caveats(place:locale:) | lines: 675–676 | key: appendix.caveat.zero.one.server -->

*On a server (#2197): in place of the sentence above, whose “downloaded” is a device's word. The app never prints it.*

One of these searches found nothing. No document in the volumes indexed at the time matched it, which does not mean that the FRUS series holds none.

<!-- END SOURCE: appendix.caveat.zero.one.server -->

<!-- SOURCE: FRUSCoreKit/Export/QueryMethodAppendix.swift | key: appendix.caveat.zero.many %@ -->

*Interpolated with a count, grouped for the reader's locale (“1,204”). Kept separate from the singular above because there is no String Catalog to inflect it.*

Of these searches, %@ found nothing. No document in the volumes downloaded at the time matched them, which does not mean that the FRUS series holds none.

<!-- END SOURCE: appendix.caveat.zero.many %@ -->

<!-- SOURCE: FRUSCoreKit/Export/QueryMethodAppendix.swift | QueryMethodAppendix.caveats(place:locale:) | lines: 678–679 | key: appendix.caveat.zero.many.server %@ -->

*On a server (#2197): in place of the sentence above. `%@` is the count, grouped, as above. The app never prints it.*

Of these searches, %@ found nothing. No document in the volumes indexed at the time matched them, which does not mean that the FRUS series holds none.

<!-- END SOURCE: appendix.caveat.zero.many.server %@ -->

<!-- The Meaning route's own caveat (#1127): its counts are a ranked top-K, not a match total, and
     its zeros are not term absence — different claims than the keyword rows make. Both sentences
     are the caveat; neither may be dropped for brevity. -->
<!-- SOURCE: FRUSCoreKit/Export/QueryMethodAppendix.swift | lines: 689–690 | key: appendix.caveat.semantic.one -->

One search ran by meaning rather than by keywords. An AI model on the device ranked documents by how closely they match the search, so its count is the length of that ranked list, not a number of matches. A zero there does not mean that any term is absent.

<!-- END SOURCE: appendix.caveat.semantic.one -->

<!-- SOURCE: FRUSCoreKit/Export/QueryMethodAppendix.swift | QueryMethodAppendix.caveats(place:locale:) | lines: 696–697 | key: appendix.caveat.semantic.one.server -->

*On a server (#2197): in place of the sentence above. A search by meaning is ranked where it ran, on the web edition's server or, for a search kept from the app, on a device, so it names either. The app never prints it.*

One search ran by meaning rather than by keywords. An AI model on the server or device that ran it ranked documents by how closely they match the search, so its count is the length of that ranked list, not a number of matches. A zero there does not mean that any term is absent.

<!-- END SOURCE: appendix.caveat.semantic.one.server -->

<!-- SOURCE: FRUSCoreKit/Export/QueryMethodAppendix.swift | lines: 692–693 | key: appendix.caveat.semantic.many %@ -->

*`%@` is the count, grouped; it printed through `%lld` until 1.1's copy pass, which put it after “Of these searches,” so that the sentence doesn't open on a count (the owner's answer 400).*

Of these searches, %@ ran by meaning rather than by keywords. An AI model on the device ranked documents by how closely they match each search, so each count is the length of a ranked list, not a number of matches. A zero there does not mean that any term is absent.

<!-- END SOURCE: appendix.caveat.semantic.many %@ -->

<!-- SOURCE: FRUSCoreKit/Export/QueryMethodAppendix.swift | QueryMethodAppendix.caveats(place:locale:) | lines: 699–700 | key: appendix.caveat.semantic.many.server %@ -->

*On a server (#2197): in place of the sentence above, for the same reason. `%@` is the count, grouped, as above. The app never prints it.*

Of these searches, %@ ran by meaning rather than by keywords. An AI model on the server or device that ran each search ranked documents by how closely they match it, so each count is the length of a ranked list, not a number of matches. A zero there does not mean that any term is absent.

<!-- END SOURCE: appendix.caveat.semantic.many.server %@ -->

<!-- SOURCE: FRUSCoreKit/Export/QueryMethodAppendix.swift | key: appendix.caveat.floor.one -->

One search reached the limit on how many documents FRUS Explorer lists for a search. Its count, shown as “at least N,” is a lower bound, not a total. Do not add it to the other counts.

<!-- END SOURCE: appendix.caveat.floor.one -->

<!-- SOURCE: FRUSCoreKit/Export/QueryMethodAppendix.swift | key: appendix.caveat.floor.many -->

*Interpolated with a count.*

%@ searches reached the limit on how many documents FRUS Explorer lists for a search. Their counts, shown as “at least N,” are lower bounds, not totals. Do not add them to the other counts.

<!-- END SOURCE: appendix.caveat.floor.many -->

<!-- SOURCE: FRUSCoreKit/Export/QueryMethodAppendix.swift | key: appendix.caveat.unrecorded.one -->

One search was run in an earlier version of FRUS Explorer, which saved only its count. It did not save the search’s scope, the limit on its list, or how many volumes were indexed. Its count is marked “as reported” and cannot be checked against the others.

<!-- END SOURCE: appendix.caveat.unrecorded.one -->

<!-- SOURCE: FRUSCoreKit/Export/QueryMethodAppendix.swift | key: appendix.caveat.unrecorded.many -->

*Interpolated with a count.*

%@ searches were run in an earlier version of FRUS Explorer, which saved only their counts. It did not save their scopes, the limits on their lists, or how many volumes were indexed. Their counts are marked “as reported” and cannot be checked against the others.

<!-- END SOURCE: appendix.caveat.unrecorded.many -->

<!-- The coverage block (W-13 session 2): how much of each searched corpus was actually examined.
     The corpora are the ones this project's own searches ran inside — a WorkingCorpus carries no
     project of its own, so SearchHistoryEntry.appliedCorpusId is the only honest way to name them.
     Two preambles, not one: the block must say whose engagement it counted, because a
     project-scoped count attributes annotations through the project that owns them and a reader
     recomputing by hand needs to know which population the numbers describe. -->

<!-- SOURCE: FRUSCoreKit/Export/QueryMethodAppendix.swift | key: appendix.coverage.heading -->

How much of each working corpus you examined

<!-- END SOURCE: appendix.coverage.heading -->

<!-- SOURCE: FRUSCoreKit/Export/QueryMethodAppendix.swift | key: appendix.coverage.preamble.project -->

Coverage counts the documents in each working corpus that you opened, annotated, or placed in a collection in this project. It does not count what the searches found.

<!-- END SOURCE: appendix.coverage.preamble.project -->

<!-- SOURCE: FRUSCoreKit/Export/QueryMethodAppendix.swift | key: appendix.coverage.preamble.device -->

*The same sentence when no project heads the export.*

Coverage counts the documents in each working corpus that you opened, annotated, or placed in a collection on this device. It does not count what the searches found.

<!-- END SOURCE: appendix.coverage.preamble.device -->

<!-- SOURCE: FRUSCoreKit/Export/QueryMethodAppendix.swift | QueryMethodAppendix.coverageLines(place:locale:) | lines: 361–362 | key: appendix.coverage.preamble.server -->

*The same sentence on a server (#2197), when no project heads the export: the web edition records what each reader opened, annotated or placed in a collection on its server. The app never prints it.*

Coverage counts the documents in each working corpus that you opened, annotated, or placed in a collection, as this server records them. It does not count what the searches found.

<!-- END SOURCE: appendix.coverage.preamble.server -->

<!-- The three sentences the coverage lines are built from live in DocumentEngagementService, since
     the in-app corpus list states them too and the two must not drift. -->

<!-- SOURCE: FRUSCoreKit/Models/DocumentEngagement.swift | key: engagement.coverage %@ %@ -->

*Interpolated with the engaged count and the corpus total, both grouped.*

%@ of %@ documents worked on

<!-- END SOURCE: engagement.coverage %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Models/DocumentEngagement.swift | key: engagement.breakdown %@ %@ %@ -->

*Interpolated with the opened, annotated and collected counts. All three are named even when zero: in a review a zero is a finding.*

%@ opened · %@ annotated · %@ collected

<!-- END SOURCE: engagement.breakdown %@ %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Models/DocumentEngagement.swift | key: engagement.untouched %@ -->

%@ untouched

<!-- END SOURCE: engagement.untouched %@ -->

<!-- SOURCE: FRUSCoreKit/Models/DocumentEngagement.swift | key: engagement.caveat.loggingOff -->

*Shown whenever “Log Research Sessions” is off. The opened count is not zeroed — entries written before the switch was flipped are still there — so the sentence says what the number is rather than hiding it.*

Research logging is off, so the count of documents opened may be lower than the number you opened.

<!-- END SOURCE: engagement.caveat.loggingOff -->

<!-- SOURCE: FRUSCoreKit/Export/QueryMethodAppendix.swift | key: appendix.attribution -->

Text from Foreign Relations of the United States, Office of the Historian, U.S. Department of State (public domain).

<!-- END SOURCE: appendix.attribution -->

<!-- SOURCE: FRUSExplorer/Export/ResearchDataExportView.swift | lines: 234–235 | key: settings.export.appendix.footer -->

Every search the app recorded, in a Markdown table and a CSV. Each row lists the scope the search ran under and how many volumes were indexed at the time. If the app couldn’t count every document a search found, the table says “at least 15,000,” for example, so a partial count is never printed as a total.

<!-- END SOURCE: settings.export.appendix.footer -->

---

### 7.9 Occurrence counts — when they are refused, and why

*Source: `FRUSCoreKit/Analytics/OccurrenceAvailability.swift, FRUSExplorer/Analytics/AnalyticsView.swift`*

<!-- SOURCE: FRUSExplorer/Analytics/AnalyticsView.swift | lines: 3156–3157 | key: analytics.measure.help -->

Count matching documents, or every occurrence of the word. A term mentioned fifty times in one document is one document and fifty occurrences, so the two can move in opposite directions.

<!-- END SOURCE: analytics.measure.help -->

<!-- SOURCE: FRUSCoreKit/Analytics/OccurrenceAvailability.swift | key: analytics.occurrences.unavailable.exact -->

Occurrence counts aren’t available for exact-word searches: the index stores word stems, so it cannot tell one exact spelling’s occurrences from another’s.

<!-- END SOURCE: analytics.occurrences.unavailable.exact -->

<!-- SOURCE: FRUSCoreKit/Analytics/OccurrenceAvailability.swift | key: analytics.occurrences.unavailable.multiTerm -->

The app can’t count the occurrences of a phrase, a wildcard, or a proximity search, so this chart counts documents.

<!-- END SOURCE: analytics.occurrences.unavailable.multiTerm -->

<!-- SOURCE: FRUSCoreKit/Analytics/OccurrenceAvailability.swift | key: analytics.occurrences.unavailable.composite -->

The app counts occurrences for one word at a time, so this chart counts documents.

<!-- END SOURCE: analytics.occurrences.unavailable.composite -->

*(New with L176: while you compare terms, each on a line of its own.)*

<!-- SOURCE: FRUSCoreKit/Analytics/OccurrenceAvailability.swift | key: analytics.occurrences.unavailable.comparison -->

A comparison counts documents, not occurrences.

<!-- END SOURCE: analytics.occurrences.unavailable.comparison -->

<!-- SOURCE: FRUSCoreKit/Analytics/OccurrenceAvailability.swift | key: analytics.occurrences.unavailable.notSingleToken -->

The index splits this term into several words, so the app can’t count its occurrences. This chart counts documents.

<!-- END SOURCE: analytics.occurrences.unavailable.notSingleToken -->

---

### 7.10 Bulk summarization

*Source: `FRUSExplorer/Summarization/BackgroundSummarizationSettingsView.swift, BackgroundSummarizationService.swift`*

<!-- SOURCE: FRUSExplorer/Summarization/BackgroundSummarizationSettingsView.swift | key: bg.summarizer.concurrency.hint.v2 -->

Apple Intelligence still writes one summary at a time, so a higher number doesn’t make a run faster. It helps when this device is busy with other work. It also makes the first summary take longer to appear.

<!-- END SOURCE: bg.summarizer.concurrency.hint.v2 -->

#### New Batch Run — how many documents at once, the header

<!-- SOURCE: FRUSExplorer/Summarization/BackgroundSummarizationSettingsView.swift | BackgroundSummarizationSettingsView.concurrencySection | lines: 500–501 | key: bg.summarizer.concurrency.header | shared: iOS+macOS (single edit point) -->

Documents at Once

<!-- END SOURCE: bg.summarizer.concurrency.header -->

#### New Batch Run — one at a time

<!-- SOURCE: FRUSExplorer/Summarization/BackgroundSummarizationSettingsView.swift | BackgroundSummarizationSettingsView.concurrencySection | lines: 504–505 | key: bg.summarizer.concurrency.value.one | shared: iOS+macOS (single edit point) -->

1 document at a time

<!-- END SOURCE: bg.summarizer.concurrency.value.one -->

#### New Batch Run — several at once

<!-- SOURCE: FRUSExplorer/Summarization/BackgroundSummarizationSettingsView.swift | BackgroundSummarizationSettingsView.concurrencySection | lines: 506–507 | key: bg.summarizer.concurrency.value.many | shared: iOS+macOS (single edit point) -->

%@ documents at once

<!-- END SOURCE: bg.summarizer.concurrency.value.many -->

<!-- SOURCE: FRUSExplorer/Summarization/BackgroundSummarizationSettingsView.swift | key: bg.summarizer.concurrency.hint.background -->

*iOS only.*

After you leave the app, it takes one document at a time, whatever you choose here.

<!-- END SOURCE: bg.summarizer.concurrency.hint.background -->

<!-- SOURCE: FRUSExplorer/Summarization/BackgroundSummarizationSettingsView.swift | key: bg.summarizer.start.duration -->

Summarizing a large scope can take several hours. You can keep working while it runs.

<!-- END SOURCE: bg.summarizer.start.duration -->

<!-- SOURCE: FRUSExplorer/Summarization/BackgroundSummarizationSettingsView.swift | key: bg.summarizer.start.quitting -->

*macOS only.*

Quitting FRUS Explorer stops the run. Summaries already written are kept.

<!-- END SOURCE: bg.summarizer.start.quitting -->

#### New Batch Run — the run has just started

<!-- SOURCE: FRUSExplorer/Summarization/BackgroundSummarizationSettingsView.swift | BackgroundSummarizationSettingsView.progressLabel | lines: 729–730 | key: bg.summarizer.progress.enumerating | shared: iOS+macOS (single edit point) -->

Finding the documents…

<!-- END SOURCE: bg.summarizer.progress.enumerating -->

#### New Batch Run — how far it has got

<!-- SOURCE: FRUSExplorer/Summarization/BackgroundSummarizationSettingsView.swift | BackgroundSummarizationSettingsView.progressLabel | lines: 732–733 | key: bg.summarizer.progress.count %@ %@ | shared: iOS+macOS (single edit point) -->

%1$@ of %2$@ summarized

<!-- END SOURCE: bg.summarizer.progress.count %@ %@ -->

#### New Batch Run — after it, where some failed

<!-- SOURCE: FRUSExplorer/Summarization/BackgroundSummarizationSettingsView.swift | BackgroundSummarizationSettingsView.progressLabel | lines: 736–737 | key: bg.summarizer.progress.failedSuffix %@ | shared: iOS+macOS (single edit point) -->

 · %@ failed

<!-- END SOURCE: bg.summarizer.progress.failedSuffix %@ -->

#### New Batch Run — after it, where some had a summary already

<!-- SOURCE: FRUSExplorer/Summarization/BackgroundSummarizationSettingsView.swift | BackgroundSummarizationSettingsView.progressLabel | lines: 741–742 | key: bg.summarizer.progress.skippedSuffix %@ | shared: iOS+macOS (single edit point) -->

 · %@ already had one

<!-- END SOURCE: bg.summarizer.progress.skippedSuffix %@ -->

#### New Batch Run — it found no documents

<!-- SOURCE: FRUSExplorer/Summarization/BackgroundSummarizationSettingsView.swift | BackgroundSummarizationSettingsView.progressContent | lines: 632–633 | key: bg.summarizer.progress.noDocuments | shared: iOS+macOS (single edit point) -->

Nothing to summarize — no matching documents in your downloaded volumes

<!-- END SOURCE: bg.summarizer.progress.noDocuments -->

<!-- SOURCE: FRUSExplorer/Summarization/BackgroundSummarizationService.swift | lines: 644–647 | keys: bg.summarizer.failed.unavailable.one, bg.summarizer.failed.unavailable.many -->

*Interpolated with the succeeded and attemptable counts.*

**One:** Apple Intelligence became unavailable. Stopped after %2$@ of %1$@ document.

**More:** Apple Intelligence became unavailable. Stopped after %2$@ of %1$@ documents.

<!-- END SOURCE: bg.summarizer.failed.unavailable.one/.many -->

#### Background summaries — when no document was summarized
<!-- SOURCE: FRUSExplorer/Summarization/BackgroundSummarizationService.swift | lines: 659–662 | keys: bg.summarizer.failed.allFailed.one, bg.summarizer.failed.allFailed.many -->

**One:** No summaries were produced. %@ document failed.

**More:** No summaries were produced. All %@ documents failed.

<!-- END SOURCE: bg.summarizer.failed.allFailed.one/.many -->


### 7.11 Compacting the search index

*Source: `FRUSExplorer/Settings/SettingsComponents.swift` (the shared `IndexCompaction` rule),
rendered identically by both storage hubs.*

*SQLite never returns deleted pages to the filesystem — they go on a freelist and wait to be reused —
so the index file can be much larger than the data in it. Reindexing is the main producer. Measured
on the author's 552-volume store: 6.29 GiB on disk, 2.75 GiB live, 3.53 GiB reclaimable.*

<!-- SOURCE: FRUSExplorer/Settings/SettingsComponents.swift | key: settings.storage.compact.available %@ %lld -->

*Interpolated with the reclaimable size and its percentage of the file.*

%@ of this is free space left by reindexing — %lld%% of the file.

<!-- END SOURCE: settings.storage.compact.available %@ %lld -->

<!-- SOURCE: FRUSExplorer/Settings/SettingsComponents.swift | key: settings.storage.compact.blocked %@ %@ -->

*Shown when there is something worth reclaiming but not enough free disk to do it safely. Stated
rather than hidden: this is the case where the number explains the most.*

%@ could be reclaimed, but compacting needs about %@ of free space first.

<!-- END SOURCE: settings.storage.compact.blocked %@ %@ -->

<!-- SOURCE: FRUSExplorer/Settings/MacVolumesStorageHub.swift | lines: 853–854 | key: settings.storage.compact.action | shared: iOS+macOS (single edit point) -->

Compact Database

<!-- END SOURCE: settings.storage.compact.action -->

<!-- SOURCE: FRUSExplorer/Settings/MacVolumesStorageHub.swift | lines: 863–864 | key: settings.storage.compact.caveat | shared: iOS+macOS (single edit point) -->

Rewrites the search index to return its unused space to your device. It usually takes a few seconds, longer on a large library, and you can go on searching while it runs. Nothing you’ve written changes.

<!-- END SOURCE: settings.storage.compact.caveat -->

<!-- SOURCE: FRUSExplorer/Settings/MacVolumesStorageHub.swift | lines: 873–874 | key: settings.storage.compact.done %@ -->

*Interpolated with the reclaimed size.*

Reclaimed %@.

<!-- END SOURCE: settings.storage.compact.done %@ -->

<!-- SOURCE: FRUSCoreKit/RelatedDocuments/SimilarityModel.swift | RelatedDocumentsCounts.cohort | lines: 386–387 | key: related.why.cohort %@ %@ -->

*The archival “why related” chip (#644). Interpolated with the container name and its size, which is
grouped since #1586 (“1 of 1,063”).
Replaces a bare “same provenance”, which read identically for a lot file holding two documents and
for Nixon’s NSC Files holding 7,056 — and that difference is what tells a researcher whether sharing
the container is a finding or a filing-cabinet coincidence.*

%1$@ · 1 of %2$@

<!-- END SOURCE: related.why.cohort %@ %@ -->

---

### 7.12 Semantic search fallback (V-5 s3)

*The card's Download Search Model button starts the download (B4, 2026-10-15); through build 50 it opened the consent sheet, §1.4c, now retired with the Gemma Terms.*

<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticModelOfferCopy.offerText(followsKeywordSearch:) | lines: 549–550 | key: search.semantic.offer.body -->

Keyword search found nothing, but the app can also search by what an AI model detects your question to mean — including questions whose words never appear in the documents. The model is a one-time 310 MB download and runs entirely on this device.

<!-- END SOURCE: search.semantic.offer.body -->

<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticModelOfferCopy.offerText(followsKeywordSearch:) | lines: 552–553 | key: search.semantic.offer.body.meaning -->

*The same card in Meaning mode, where no keyword search ran: shown when a Meaning search is submitted and the model is not on the device.*

A Meaning search ranks documents by what an AI model detects your question to mean, including questions whose words never appear in the documents. The model is a one-time 310 MB download and runs entirely on this device.

<!-- END SOURCE: search.semantic.offer.body.meaning -->

<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticFallbackCopy.caption | lines: 515–516 | key: search.semantic.results.caption -->

Ranked by meaning, not keywords, across the whole series, so your exact words may not appear.

<!-- END SOURCE: search.semantic.results.caption -->

<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticFallbackCopy.caption | lines: 520–521 | key: search.semantic.results.filters -->

*After the sentence above, when the keyword search had filters, which results by meaning don't apply (row 1.1's copy pass, the owner's answer 464). It read “Your filters are not applied here.” until then.*

Your filters aren’t applied here.

<!-- END SOURCE: search.semantic.results.filters -->

<!-- #1527 (2026-09-30): two texts, your option (a). The first is shown only while every unscored
     volume's match file is really downloading — the search asked for each volume's file and the app
     started the fetch, which it does not while Download With Volumes is off, offline, or after that
     volume's fetch failed; the second otherwise. Both search surfaces read them from
     SemanticUnscoredCopy. %@ in each is the volume count with its noun ("1 volume", "12 volumes");
     the first was "%lld volumes" until review round 1 (2026-09-30), which read "1 volumes". -->
<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticUnscoredCopy.warming | lines: 362–363 | key: search.semantic.empty.warming.v2 %@ -->

Match files for %@ are still downloading in the background. Searching again in a moment may find more.

<!-- END SOURCE: search.semantic.empty.warming.v2 %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticUnscoredCopy.warming | lines: 367–368 | key: search.semantic.empty.notFetching %@ -->

Match files for %@ are required. Use Download Match Files for Every Volume in Settings to get the data needed to run this search.

<!-- END SOURCE: search.semantic.empty.notFetching %@ -->

<!-- L174 (2026-12-22, the owner's answer 800): the heading and the two sentences a Meaning search of the whole series
     shows where missing match files aren't the reason. The heading is then a keyword search's own, "No Results"
     (search.empty.title), and stays "No semantic matches yet" over the two sentences above and the last two below. Until
     then it said "Nothing in the scorable corpus reads close to this search." when the reader's filters had removed every
     match, and nothing is ever too far to be listed. -->
<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticModeStripCopy.emptyTitle | lines: 228–228 | key: search.semantic.empty.title -->

No semantic matches yet

<!-- END SOURCE: search.semantic.empty.title -->

<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticModeStripCopy.emptyStatement | lines: 265–266 | key: search.semantic.empty.filtered -->

None of the matches the app found passes all of your filters. Try changing or removing one.

<!-- END SOURCE: search.semantic.empty.filtered -->

<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticModeStripCopy.emptyStatement | lines: 261–262 | key: search.semantic.empty.notIndexed -->

None of the matches the app found is in this device’s index.

<!-- END SOURCE: search.semantic.empty.notIndexed -->

<!-- #1577 lane 1 (2026-10-10): the sentence under the heading when the search ran
     inside a document set. A set is ranked whole, with no threshold, so an empty list there never
     means that nothing was close, and each of the six says what did happen: the set is empty on
     this device; the closest matches were ranked and the other filters removed them; they were
     ranked, no filter removed any, and none is indexed here (a set made only of documents this
     device's copy of a volume does not hold); no document in the set has match data; the match
     files are downloading; or they are not on the device. The first is also the pre-search prompt for an
     empty set. In the last two %@ is the volume count with its noun. -->
<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticUnscoredCopy.emptyInsideSet | lines: 455–456 | key: search.semantic.empty.set.none -->

The set you are searching within holds no documents on this device, so there is nothing to rank.

<!-- END SOURCE: search.semantic.empty.set.none -->

<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticUnscoredCopy.emptyInsideSet | lines: 460–461 | key: search.semantic.empty.set.filtered -->

None of the closest matches inside the documents you are searching within passes your other filters.

<!-- END SOURCE: search.semantic.empty.set.filtered -->

<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticUnscoredCopy.emptyInsideSet | lines: 462–463 | key: search.semantic.empty.set.notIndexed -->

None of the closest matches inside the documents you are searching within is indexed on this device.

<!-- END SOURCE: search.semantic.empty.set.notIndexed -->

<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticUnscoredCopy.emptyInsideSet | lines: 466–467 | key: search.semantic.empty.set.noVectors -->

None of the documents you are searching within can be ranked by meaning: the app has no match data for them. Front matter and chapter headings never have any.

<!-- END SOURCE: search.semantic.empty.set.noVectors -->

<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticUnscoredCopy.emptyInsideSet | lines: 471–472 | key: search.semantic.empty.set.warming %@ -->

Match files for %@ are still downloading in the background. Searching again in a moment may rank the documents you are searching within.

<!-- END SOURCE: search.semantic.empty.set.warming %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticUnscoredCopy.emptyInsideSet | lines: 476–477 | key: search.semantic.empty.set.notFetching %@ -->

The documents you are searching within could not be ranked: match files for %@ are not on this device. Download Missing Match Files in Settings fetches the files for volumes you have downloaded.

<!-- END SOURCE: search.semantic.empty.set.notFetching %@ -->

---

<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | property: SemanticModeStripCopy.caption | lines: 195–196 | key: search.meaning.strip.base -->

Meaning search (experimental): ranked by what an AI model detects your question to mean, across the whole series — your exact words may not appear. Front matter and chapter headings aren’t reachable this way.

<!-- END SOURCE: search.meaning.strip.base -->

<!-- #1577 lane 1 (2026-10-10): a Meaning search inside a document set (an applied working corpus,
     a project's History scope) ranks that set's members and no others, so the strip's opening
     names the set where it said "across the whole series". The block above is still what a search
     of the whole series shows. -->
<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticModeStripCopy.opening | lines: 204–205 | key: search.meaning.strip.base.within %@ -->

Meaning search (experimental): ranked by what an AI model detects your question to mean, inside the %@ you’re searching within — your exact words may not appear. Front matter and chapter headings aren’t reachable this way. *(%@ is the set's size with its noun, “1 document” or “212 documents”.)*

<!-- END SOURCE: search.meaning.strip.base.within %@ -->

<!-- The same opening when the set is empty here: a History scope with nothing in it yet, or a
     corpus and a History scope with no document in common. -->
<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticModeStripCopy.opening | lines: 200–201 | key: search.meaning.strip.base.emptySet -->

Meaning search (experimental): the set you’re searching within holds no documents on this device, so there is nothing to rank.

<!-- END SOURCE: search.meaning.strip.base.emptySet -->

<!-- #1577 lane 1 (2026-10-10): appended to the strip, in a search of the whole series and inside a set
     alike, when some of the closest matches are in a volume this device has indexed and its index
     holds no row for them. The match data is the build's and the volume is whatever the device
     downloaded, so the two can disagree: a document added to a volume since it was downloaded, or
     removed since the build's match data was made. Such a match was dropped without a word, or
     counted under "Your filters removed" when any filter was set. One and many forms; %@ is the
     count. It names no cause, because the app cannot tell which applies. -->
<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticUnscoredCopy.notIndexedHere | lines: 407–408 | key: search.meaning.strip.notIndexed.one -->

Of the close matches, %@ isn’t listed: this device’s index doesn’t hold that document.

<!-- END SOURCE: search.meaning.strip.notIndexed.one -->

<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticUnscoredCopy.notIndexedHere | lines: 409–410 | key: search.meaning.strip.notIndexed.many -->

Of the close matches, %@ aren’t listed: this device’s index doesn’t hold those documents.

<!-- END SOURCE: search.meaning.strip.notIndexed.many -->

<!-- Appended inside a set when some of its documents have no match data at all. One and many
     forms; %@ is the count. Kept short: it follows the opening, which has just said that front
     matter and chapter headings are not reachable, and on an iPhone the strip sits above the
     results. -->
<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticUnscoredCopy.withoutVector | lines: 427–428 | key: search.meaning.strip.withoutVector.one -->

Of the documents in the set, %@ has no match data and can’t be ranked.

<!-- END SOURCE: search.meaning.strip.withoutVector.one -->

<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticUnscoredCopy.withoutVector | lines: 429–430 | key: search.meaning.strip.withoutVector.many -->

Of the documents in the set, %@ have no match data and can’t be ranked.

<!-- END SOURCE: search.meaning.strip.withoutVector.many -->

<!-- Appended inside a set when some of its documents are in volumes whose match files are not
     on the device. Two texts, by #1527's rule: the first only while every such volume's file is
     really downloading, the second otherwise. They differ from the corpus-wide pair below in two
     ways: the count is of the reader's own documents ("12 documents", not "12 possible matches"),
     and the control named is Download Missing Match Files, which fetches files for downloaded volumes.
     %1$@ is the documents with their noun and %2$@ the volumes with theirs. -->
<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticUnscoredCopy.unranked | lines: 384–385 | key: search.meaning.strip.unranked.downloading %@ %@ -->

The app couldn’t rank %1$@ in %2$@ yet; their match files are downloading.

<!-- END SOURCE: search.meaning.strip.unranked.downloading %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticUnscoredCopy.unranked | lines: 389–390 | key: search.meaning.strip.unranked.notFetching %@ %@ -->

The app couldn’t rank %1$@ in %2$@: their match files aren’t on this device. Download Missing Match Files in Settings fetches the files for volumes you’ve downloaded.

<!-- END SOURCE: search.meaning.strip.unranked.notFetching %@ %@ -->

<!-- Appended to the strip when matches land in undownloaded volumes while non-volume filters are
     active (#1127). The claim is precise: the volume scope IS checked for those matches, the other
     filters are NOT — a rewrite that says "filters are ignored" would claim too much, one that
     stays silent would claim too little. -->
<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | property: SemanticModeStripCopy.parts | lines: 163–164 | key: search.meaning.strip.beyondUnchecked -->

Matches in volumes you haven’t downloaded are checked against your volume scope only, not your other filters.

<!-- END SOURCE: search.meaning.strip.beyondUnchecked -->

<!-- 2026-10-18, the strip at the accessibility text sizes (iPhone and iPad; the Mac's strip is
     unchanged). There the strip is one row: these words, drawn at XXXL at most, and an ⓘ that opens
     the whole strip in a sheet at the reader's own size, the opening and each disclosure a paragraph
     of its own. VoiceOver reads the whole strip from the row, as at every size. Grown with the text,
     the strip had pushed Search's controls and results off the screen. Keep the row's words short:
     on an iPhone SE they share a line with the glyph and the ⓘ. Since 2026-12-10 an iPhone draws
     the row from XXXL up as well (row 1.1's copy pass, the owner's answer 474). -->
<!-- SOURCE: FRUSExplorer/Search/SemanticMeaningModeViews.swift | property: SemanticModeStrip.rowTitle | lines: 204–204 | key: search.meaning.strip.row -->

Meaning search (experimental)

<!-- END SOURCE: search.meaning.strip.row -->

<!-- The ⓘ's name, which VoiceOver reads and a touch and hold shows enlarged. -->
<!-- SOURCE: FRUSExplorer/Search/SemanticMeaningModeViews.swift | property: SemanticModeStrip.wholeCaptionLabel | lines: 209–209 | key: search.meaning.strip.more.a11y -->

About Meaning search

<!-- END SOURCE: search.meaning.strip.more.a11y -->

<!-- What the ⓘ does: VoiceOver's hint, read after its name. -->
<!-- SOURCE: FRUSExplorer/Search/SemanticMeaningModeViews.swift | property: SemanticModeStrip.wholeCaptionHelp | lines: 214–215 | key: search.meaning.strip.more.help -->

Shows the strip’s whole text at your text size

<!-- END SOURCE: search.meaning.strip.more.help -->

<!-- The title of the sheet the ⓘ opens; its other control is the shared Done. -->
<!-- SOURCE: FRUSExplorer/Search/SemanticMeaningModeViews.swift | property: SemanticModeStrip.sheetTitle | lines: 220–220 | key: search.meaning.strip.sheet.title -->

Meaning Search

<!-- END SOURCE: search.meaning.strip.sheet.title -->

---

### 7.13 Search Tips

*Source: `FRUSExplorer/Search/SearchModels.swift` — `SearchTip` (thirteen rows), `SearchTipNote` and `SearchQueryRefusal` (#1299).*

*One model feeds both platforms: the Search Tips sheet on iOS and iPadOS and the Tips panel in the macOS Search window render the same rows, so each block below is a single edit point. Each row has two editable strings — the **detail** a reader sees, and the **spoken** form VoiceOver reads in place of the example. The **example chip is not editable here**: it is search syntax, typed exactly as shown, and `SearchTipsTests` parses it and checks every row's claims against the parser and SQLite. When you revise a detail, keep the parts that test reads: the distances in the NEAR row (5 and 10, and no other number), the two prefixes in the prefix row (negoti\* and negotiat\*) and the form it names (negotiations), `NOT NEAR(` in the NEAR row, the word forms named in the stemming row (negotiated, negotiations), and in the exact-word row the forms (contain, containing), the word stemming, the three things the mark still ignores (capitalization, accent, punctuation) and `NEAR(`; in the last row, NOT APPLIED and "beside a word". The test also refuses a prefix row that says a prefix finds "nothing", and an exact-word row that says "as you typed" — both were false (below). Each spoken form must say every word and number of its example.*

*Owner decisions behind the wording (2026-09-17): the prefix row warns that a long prefix misses forms, because it is matched against word stems (Q6); the NEAR row says OR, NOT and parentheses cannot go inside and that only NOT NEAR(…) excludes, and describes no fallback (Q7); there is no person note (Q1); and in Meaning mode the Meaning-mode note replaces the rows (Q3).*

#### 1. All the words — `berlin crisis`
<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTip.init(id:) detail .allWords | lines: 413–414 | key: search.tips.allWords.detail | shared: iOS+macOS (single edit point) -->

Finds documents containing every word, in any order.

<!-- END SOURCE: search.tips.allWords.detail -->

<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTip.init(id:) spokenExample .allWords | lines: 412–412 | key: search.tips.allWords.spoken | shared: iOS+macOS (single edit point) -->

*Spoken by VoiceOver in place of the example chip `berlin crisis`, before the detail. Name every symbol in words.*

berlin crisis

<!-- END SOURCE: search.tips.allWords.spoken -->

#### 2. Other forms of a word — `negotiate`
<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTip.init(id:) detail .stemming | lines: 418–419 | key: search.tips.stemming.detail | shared: iOS+macOS (single edit point) -->

Each word also matches its other forms, so negotiate finds negotiated and negotiations.

<!-- END SOURCE: search.tips.stemming.detail -->

<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTip.init(id:) spokenExample .stemming | lines: 417–417 | key: search.tips.stemming.spoken | shared: iOS+macOS (single edit point) -->

*Spoken by VoiceOver in place of the example chip `negotiate`, before the detail. Name every symbol in words.*

negotiate

<!-- END SOURCE: search.tips.stemming.spoken -->

#### 3. A phrase — `"cold war"`
<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTip.init(id:) detail .phrase | lines: 423–424 | key: search.tips.phrase.detail | shared: iOS+macOS (single edit point) -->

Words in double quotation marks, straight or curly, must appear together and in that order. A phrase cannot contain quotation marks of its own.

<!-- END SOURCE: search.tips.phrase.detail -->

<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTip.init(id:) spokenExample .phrase | lines: 422–422 | key: search.tips.phrase.spoken | shared: iOS+macOS (single edit point) -->

*Spoken by VoiceOver in place of the example chip `"cold war"`, before the detail. Name every symbol in words.*

quote, cold war, quote

<!-- END SOURCE: search.tips.phrase.spoken -->

#### 4. Either word — `rusk OR bundy`
<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTip.init(id:) detail .either | lines: 428–429 | key: search.tips.either.detail | shared: iOS+macOS (single edit point) -->

Finds documents with either word. OR divides everything before it from everything after it, so use parentheses to limit it.

<!-- END SOURCE: search.tips.either.detail -->

<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTip.init(id:) spokenExample .either | lines: 427–427 | key: search.tips.either.spoken | shared: iOS+macOS (single edit point) -->

*Spoken by VoiceOver in place of the example chip `rusk OR bundy`, before the detail. Name every symbol in words.*

rusk OR bundy

<!-- END SOURCE: search.tips.either.spoken -->

#### 5. Searching for and, or, not — `"will not intervene"`
<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTip.init(id:) detail .operatorWords | lines: 434–435 | key: search.tips.operatorWords.detail | shared: iOS+macOS (single edit point) -->

AND, OR and NOT work in any case, so put a phrase that contains and, or or not in quotation marks.

<!-- END SOURCE: search.tips.operatorWords.detail -->

<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTip.init(id:) spokenExample .operatorWords | lines: 432–433 | key: search.tips.operatorWords.spoken | shared: iOS+macOS (single edit point) -->

*Spoken by VoiceOver in place of the example chip `"will not intervene"`, before the detail. Name every symbol in words.*

quote, will not intervene, quote

<!-- END SOURCE: search.tips.operatorWords.spoken -->

#### 6. Leaving a word out — `vietnam -laos`
<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTip.init(id:) detail .exclude | lines: 439–440 | key: search.tips.exclude.detail | shared: iOS+macOS (single edit point) -->

A minus sign touching a word, or NOT before it, leaves out documents containing that word, wherever it sits among the words typed with it.

<!-- END SOURCE: search.tips.exclude.detail -->

<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTip.init(id:) spokenExample .exclude | lines: 438–438 | key: search.tips.exclude.spoken | shared: iOS+macOS (single edit point) -->

*Spoken by VoiceOver in place of the example chip `vietnam -laos`, before the detail. Name every symbol in words.*

vietnam, minus sign, laos

<!-- END SOURCE: search.tips.exclude.spoken -->

#### 7. Exclusions and OR — `(cold OR war) -korea`
<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTip.init(id:) detail .excludeAcrossOr | lines: 445–446 | key: search.tips.excludeAcrossOr.detail | shared: iOS+macOS (single edit point) -->

An exclusion does not reach across OR. To exclude a word from every alternative, put the alternatives in parentheses.

<!-- END SOURCE: search.tips.excludeAcrossOr.detail -->

<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTip.init(id:) spokenExample .excludeAcrossOr | lines: 443–444 | key: search.tips.excludeAcrossOr.spoken | shared: iOS+macOS (single edit point) -->

*Spoken by VoiceOver in place of the example chip `(cold OR war) -korea`, before the detail. Name every symbol in words.*

open parenthesis, cold OR war, close parenthesis, minus sign, korea

<!-- END SOURCE: search.tips.excludeAcrossOr.spoken -->

#### 8. Groups — `(aqaba OR tiran) navig*`
<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTip.init(id:) detail .group | lines: 451–452 | key: search.tips.group.detail | shared: iOS+macOS (single edit point) -->

Parentheses group alternatives, and the group must match along with the words beside it.

<!-- END SOURCE: search.tips.group.detail -->

<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTip.init(id:) spokenExample .group | lines: 449–450 | key: search.tips.group.spoken | shared: iOS+macOS (single edit point) -->

*Spoken by VoiceOver in place of the example chip `(aqaba OR tiran) navig*`, before the detail. Name every symbol in words.*

open parenthesis, aqaba OR tiran, close parenthesis, navig, star

<!-- END SOURCE: search.tips.group.spoken -->

#### 9. Leaving a group out — `vietnam -(laos OR cambodia)`
<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTip.init(id:) detail .excludeGroup | lines: 457–458 | key: search.tips.excludeGroup.detail | shared: iOS+macOS (single edit point) -->

NOT, or a minus sign touching the parenthesis, leaves out everything the group matches. A minus sign followed by a space is ignored.

<!-- END SOURCE: search.tips.excludeGroup.detail -->

<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTip.init(id:) spokenExample .excludeGroup | lines: 455–456 | key: search.tips.excludeGroup.spoken | shared: iOS+macOS (single edit point) -->

*Spoken by VoiceOver in place of the example chip `vietnam -(laos OR cambodia)`, before the detail. Name every symbol in words.*

vietnam, minus sign, open parenthesis, laos OR cambodia, close parenthesis

<!-- END SOURCE: search.tips.excludeGroup.spoken -->

#### 10. Prefixes — `negoti*`
<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTip.init(id:) detail .prefix | lines: 462–463 | key: search.tips.prefix.detail | shared: iOS+macOS (single edit point) -->

Finds words beginning with these letters. Keep the prefix short, because it is matched against word stems: negotiat* misses negotiations, which negoti* finds.

<!-- END SOURCE: search.tips.prefix.detail -->

Note: reworded in place before shipping (#1299 follow-up). It said "negoti* finds negotiations, but negotiat* finds nothing", which a reader who tried it would find false: `negotiat*` still matches a word whose own stem keeps those letters — *negotiatory*, printed 21 times in the shipped corpus, and a run of misspellings such as *negotiatons*. What it misses is every form whose stem is *negoti*: negotiate, negotiated, negotiating, negotiations, negotiator.

<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTip.init(id:) spokenExample .prefix | lines: 461–461 | key: search.tips.prefix.spoken | shared: iOS+macOS (single edit point) -->

*Spoken by VoiceOver in place of the example chip `negoti*`, before the detail. Name every symbol in words.*

negoti, star

<!-- END SOURCE: search.tips.prefix.spoken -->

#### 11. Words near each other — `NEAR(military europe, 5)`
<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTip.init(id:) detail .near | lines: 468–469 | key: search.tips.near.detail | shared: iOS+macOS (single edit point) -->

Finds the words within 5 words of each other, in either order, or within 10 when you leave out the number. The words may be phrases or prefixes. OR, NOT, AND, a minus sign and parentheses cannot go inside one, and a search that puts them there is refused rather than run as something else. Only NOT NEAR(…) excludes a NEAR; a minus sign before it does not.

<!-- END SOURCE: search.tips.near.detail -->

<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTip.init(id:) spokenExample .near | lines: 466–467 | key: search.tips.near.spoken | shared: iOS+macOS (single edit point) -->

*Spoken by VoiceOver in place of the example chip `NEAR(military europe, 5)`, before the detail. Name every symbol in words.*

NEAR, open parenthesis, military europe, comma, 5, close parenthesis

<!-- END SOURCE: search.tips.near.spoken -->

#### 12. A word without stemming — `=containment`
<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTip.init(id:) detail .exactWord | lines: 473–474 | key: search.tips.exactWord.detail | shared: iOS+macOS (single edit point) -->

Turns off stemming for this word, so containment no longer matches contain or containing. Capitalization, a single accent, and/or punctuation at either end still do not matter. The = is ignored where a match need not contain the word, such as one side of an OR, and always on a prefix, inside NEAR(…), or on a word the index splits into several terms, such as anti-Communist or U.S.S.R.

<!-- END SOURCE: search.tips.exactWord.detail -->

Note: reworded in place before shipping (#1299 follow-up). It said the mark "matches the word only as you typed it", but the exact-word filter folds capitalization, a single accent and punctuation at either end — `=Hull`, typed for Cordell Hull, still counts every ship's hull — so a reader could have cited a count as capitalized-only when it was not. It also left out NEAR(…): inside one the mark is dropped, and `NEAR(=containment policy, 5)` still finds *containers policy*. Round 2 added the last case, which both user manuals and the Corpus Analytics Multiple words row already named: a word the index splits into several terms has no single word to filter on, so `=anti-Communist` still counts *anti-Communists* (the corpus prints 4,578 of the one and 185 of the other). `SearchTipsTests` requires the row to name it.

<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTip.init(id:) spokenExample .exactWord | lines: 472–472 | key: search.tips.exactWord.spoken | shared: iOS+macOS (single edit point) -->

*Spoken by VoiceOver in place of the example chip `=containment`, before the detail. Name every symbol in words.*

equals sign, containment

<!-- END SOURCE: search.tips.exactWord.spoken -->

#### 13. A search needs a word — `-korea`
<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTip.init(id:) detail .needsAWord | lines: 478–479 | key: search.tips.needsAWord.detail | shared: iOS+macOS (single edit point) -->

A search needs a word to find. A query made only of exclusions does not run, and an OR alternative made only of exclusions is left out and marked NOT APPLIED in the Query Inspector, unless its parentheses sit beside a word to search for.

<!-- END SOURCE: search.tips.needsAWord.detail -->

Note: reworded in place before shipping (#1299 follow-up). Without the last clause it said every such alternative is left out, which steered a reader away from a query that works: `war (cold OR -korea)` is searched exactly — the *war* documents that mention *cold* or do not mention *korea* — and nothing is marked. `cold OR -korea`, `(cold OR -korea)` on its own, and `war OR (cold OR -korea)` still leave `-korea` out. The user manuals' §7.2 explain the whole rule.

<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTip.init(id:) spokenExample .needsAWord | lines: 477–477 | key: search.tips.needsAWord.spoken | shared: iOS+macOS (single edit point) -->

*Spoken by VoiceOver in place of the example chip `-korea`, before the detail. Name every symbol in words.*

minus sign, korea

<!-- END SOURCE: search.tips.needsAWord.spoken -->

#### Notes shown with the rows

*iOS and iPadOS show the dates note and the iOS scope note under the rows; the macOS panel shows the dates note and the macOS scope note. In Meaning mode both show the Meaning-mode note instead of the rows.*

##### Dates (both platforms)
<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTipNote.text | lines: 539–540 | key: search.tips.note.dates | shared: iOS+macOS (single edit point) -->

A date filter keeps documents whose dates overlap the range you set, and leaves out documents with no date.

<!-- END SOURCE: search.tips.note.dates -->

##### Search scope (iOS and iPadOS)
<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTipNote.text | lines: 542–543 | key: search.tips.note.scope.ios | shared: iOS+macOS (single edit point) -->

Filters → Search Scope sets what a search reads. Its defaults live in Settings → Reading & Search → Search, and a change made in Filters is not saved as a default.

<!-- END SOURCE: search.tips.note.scope.ios -->

##### Search scope (macOS)
<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTipNote.text | lines: 545–546 | key: search.tips.note.scope.mac | shared: iOS+macOS (single edit point) -->

The Search in chips set what this window searches. Their defaults live in Settings → Reading & Search → Search, and a change made with the chips is not saved as a default.

<!-- END SOURCE: search.tips.note.scope.mac -->

##### Meaning mode (both platforms)
<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchTipNote.text | lines: 548–549 | key: search.tips.note.meaningMode | shared: iOS+macOS (single edit point) -->

These tips are for Keywords search. A Meaning search reads your words as a whole, so quotation marks, AND, OR, NOT, a minus sign, parentheses, *, NEAR and = have no special effect.

<!-- END SOURCE: search.tips.note.meaningMode -->

Note: this departs from the design brief's draft (§2.3: "These tips are for keyword search. A meaning search reads your question as a whole, so quotation marks, OR, NOT, *, NEAR and = have no special effect.") in three ways, each to match what the reader sees. The mode names are capitalized, as the Keywords and Meaning picker labels are. It says "your words" rather than "your question", beside a field that asks for "a question in your own words" and for the reader most likely to open it, who typed operators rather than a question. And it names AND, a minus sign and parentheses too, since the rows above teach all of them.

Why it is true: a meaning search hands your words to the model as typed, and only the filters you set narrow its results. Until #1299 round 2 that was not so for `=`. The Meaning results are intersected with the filters, and that intersection also built the keyword search's exact-word filter from the typed text, so `=containment policy` dropped every match without the literal word and the strip said "Your filters removed N matches" to a reader who had set none. Keep the `=` in the list only while the intersection reads filters alone. The guard is narrower than the intersection: `HybridSearchModeTests.filterKeySetIgnoresTypedText` fails if `SearchService.filterKeySet(parameters:)`, the one method the intersection builds its key set from, reads typed text, but no test drives `SemanticSearchBackend.run` itself, so a backend that built its key set some other way would not be caught.

#### A search that cannot run

*Shown when a submitted keyword search holds nothing it can search for, such as a lone quotation mark. A query of exclusions alone, such as `-korea`, is told `search.empty.exclusionsOnly` instead (L129, #2226), and one whose parentheses are nested too deep has the sentence below this one (row L169, your answer 728), each under the same title. Until L169 one message answered this and the nesting both, with “for example” before two reasons that were often neither one the reader’s. It replaced "The operation couldn’t be completed. (FRUSExplorer.FTS5Error error 5.)" on iOS, where the same code also answered a search with document text, summaries and research notes all turned off; that case now has its own message, below. Both platforms show it under the title Search Error: on the Mac the Search window rendered no search error at all until #1299, so this message, the empty-scope message and the Meaning-mode errors had all been an empty result list there.*

<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchQueryRefusal.errorDescription | lines: 627–628 | key: search.error.refusedQuery | shared: iOS+macOS (single edit point) -->

A search needs a word to find. Add a term to search for.

<!-- END SOURCE: search.error.refusedQuery -->

#### A search with parentheses nested too deep

*Shown when a submitted keyword search puts parentheses inside each other more than 32 deep, the most the app reads. `\(FTS5InlineQueryParser.maximumGroupDepth)` prints that 32. New in row L169 (your answer 728); the message above answered such a search until then. The title is the same, Search Error.*

<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchQueryRefusal.errorDescription | lines: 630–631 | key: search.error.nestedTooDeeply | shared: iOS+macOS (single edit point) -->

A search can’t run with parentheses nested more than \(FTS5InlineQueryParser.maximumGroupDepth) deep. Take some out, and search again.

<!-- END SOURCE: search.error.nestedTooDeeply -->

#### The Sort control's Large Content Viewer detail

*The line shown when a reader touches and holds the Search actions bar's Sort control at an accessibility text size (#1307). Sort was the one control in that bar with no Large Content Viewer entry, which matters more now that the bar's glyphs stop growing: the magnified NAME is what replaces the magnified glyph.*

<!-- SOURCE: FRUSExplorer/Search/SearchView.swift | sortMenu's controlHelp | key: search.sort.help | shared: iOS only -->

Order results by relevance or by document date

<!-- END SOURCE: search.sort.help -->

#### A NEAR that cannot be searched as written

*Shown when a submitted keyword search puts a boolean, a minus sign, a nested group or an unparseable distance inside a `NEAR(…)` — `NEAR(military OR europe, 5)`, `NEAR(military -europe, 5)`, `NEAR(military europe, 3.5)`. Until #1304 the app DEGRADED these: it dropped the NEAR keyword and searched the parentheses as an ordinary boolean group, so the distance was looked for as a word and a minus sign became a corpus-wide exclusion — a plausible count for a search nobody typed. The `%@` is the NEAR as the reader typed it, quoted back so they can see which one. Keep the sentence saying nothing was searched: the reader's next question is whether a partial search ran, and it did not.*

<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchQueryRefusal.errorDescription | lines: 639–640 | key: search.error.malformedNear %@ | shared: iOS+macOS (single edit point) -->

%@ cannot be searched as written: a NEAR(…) holds only words, phrases and prefixes, with an optional distance. OR, NOT, AND, a minus sign and parentheses cannot go inside one. Nothing was searched, because dropping the NEAR would run a different search.

<!-- END SOURCE: search.error.malformedNear %@ -->

#### The Query Inspector's line for a refused NEAR

*The Query Inspector strip's "no expression" line, when the reason is a malformed `NEAR(…)` (#1304). The generic refused line — nothing left after the exclusions, or groups nested too deep — is true of this query and useless to the reader, who cannot tell from it which part to change. The `%@` is the NEAR as typed.*

<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | QueryInspectorCopy.refusedNear(_:) | key: search.inspector.refused.near %@ | shared: iOS+macOS (single edit point) -->

No expression. %@ holds something a NEAR can’t: AND, OR, NOT, a minus sign, parentheses, or a distance that isn’t a whole number. The app refused the query rather than run it as something else.

<!-- END SOURCE: search.inspector.refused.near %@ -->

#### A search with nowhere to search (iOS)

*Shown on iPhone and iPad when a keyword search could run but Include document text, Include summaries and Include research notes under Filters ▸ Search Scope are all off, so there is nowhere to search. A query that cannot run gets the message above instead, whatever the scope. The same section's Include front matter toggle does not count and is usually still on, so the message names the three it means rather than saying every scope is off. Until #1299's follow-up it read "The operation couldn’t be completed. (FRUSExplorer.FTS5Error error 5.)". Keep "Filters ▸ Search Scope" and the names of the three toggles, and do not say "every": `SearchRefusalMessageTests` requires all three. The Mac never shows it — its Search window stops a search with all three Search in chips off before it runs, with the macOS message below.*

<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchQueryRefusal.errorDescription | lines: 635–636 | key: search.error.emptyScope.ios | shared: iOS only -->

Document text, summaries, and research notes are all turned off, so there is nothing to search. Turn one on in Filters → Search Scope.

<!-- END SOURCE: search.error.emptyScope.ios -->

#### A search with every Search in chip turned off (macOS)

<!-- SOURCE: FRUSExplorer/App/MacSearchViewModel.swift | MacSearchError.errorDescription | lines: 2705–2706 | key: search.error.emptyScope | shared: macOS only -->

*Shown in the Search window, under the title Search Error, when Documents, Notes and Summaries are all turned off.*

Enable at least one of Documents, Notes, or Summaries to search.

<!-- END SOURCE: search.error.emptyScope -->

#### An empty search (iOS)

<!-- SOURCE: FRUSExplorer/Search/SearchViewModel.swift | SearchViewModel.search() | lines: 1752–1753 | key: search.error.empty | shared: iOS only -->

*Shown under the title Search Error when a search runs with nothing typed and no filter that searches on its own.*

Enter a keyword, phrase, or prefix to search.

<!-- END SOURCE: search.error.empty -->

#### The title above every search error

<!-- SOURCE: FRUSExplorer/Search/SearchView.swift | SearchView.resultsSection | lines: 2432–2432 | key: search.error.title | shared: iOS+macOS (declared in BOTH — edit both call sites) -->

*The heading over each message above, on both platforms. The key is declared twice with the same text — in `SearchView.swift` on iOS and in `SearchSheet.swift`'s `searchErrorView` on the Mac, which adopted it in #1299 — so keep the two the same.*

Search Error

<!-- END SOURCE: search.error.title -->

#### Where the tips open

*The chrome around the rows above. On iOS and iPadOS the rows open in a sheet, from four places the owner chose (2026-09-17): the More menu, a link on the Search screen before a search in Keywords mode, a link under the Query Inspector when a query cannot run or runs narrower than typed, and the Find menu. On the Mac they open in a panel under the results, from the Tips button and the Find menu. No keyboard shortcut and no new actions-bar icon (Q2).*

##### Sheet title (iOS)
<!-- SOURCE: FRUSExplorer/Search/SearchView.swift | SearchTipsSheet.body | lines: 3631–3631 | key: search.tips.title -->

Search Tips

<!-- END SOURCE: search.tips.title -->

##### Sheet section: the syntax rows (iOS)
<!-- SOURCE: FRUSExplorer/Search/SearchView.swift | SearchTipsSheet.body | lines: 3620–3620 | key: search.tips.section.syntax -->

Typing a search

<!-- END SOURCE: search.tips.section.syntax -->

##### Sheet section: the notes (iOS)
<!-- SOURCE: FRUSExplorer/Search/SearchView.swift | SearchTipsSheet.body | lines: 3627–3627 | key: search.tips.section.filters -->

Filters and scope

<!-- END SOURCE: search.tips.section.filters -->

##### More menu item (iOS)
<!-- SOURCE: FRUSExplorer/Search/SearchView.swift | SearchView.moreMenuItems | lines: 1748–1748 | key: search.tips.open -->

*After Look up an abbreviation, and never between the two save items. The menu is labelled More search actions.*

Search Tips

<!-- END SOURCE: search.tips.open -->

##### More menu hint (iOS)
<!-- SOURCE: FRUSExplorer/Search/SearchView.swift | SearchView.moreMenu .controlHelp detail | lines: 1782–1783 | key: search.moreActions.help.v4 -->

*The VoiceOver hint and Large Content Viewer detail for the More menu. It lists the menu's contents, so it is re-keyed whenever an item joins: `.v2` named the abbreviation lookup and the tips, `.v3` added Select Results (#1576), and `.v4` adds Search Within These Results (#1577 lane 4).*

Save this search or its results, select results to act on several at once, search within these results, revisit saved searches, find a document by citation, look up an abbreviation, or read the search tips

<!-- END SOURCE: search.moreActions.help.v4 -->

#### Selecting results: what a command did (iOS)

*The lines shown above the results after a command on the picked results (#1576), on iPhone and iPad. Where a line ends on a name, the app moves the period inside the closing quotation mark as it builds the line, so the text below shows it outside and the reader sees “Chile.” After a name that ends in a question mark or an exclamation point it prints no period (row L169, your answer 728). Each line is also announced to VoiceOver. Mark Reviewed's two lines are the checklist strip's own announcements, "25 results marked reviewed" and "25 results are back in the list".*

##### Added %1$@ to “%2$@”.
<!-- SOURCE: FRUSCoreKit/Search/ResultSelectionCopy.swift | ResultSelectionCopy.added(_:alreadyPresent:to:locale:) | lines: 253–254 | key: search.selection.outcome.added %@ %@ -->

*The line after Add to Collection added documents: "Added 31 documents to “Chile.”" `%1$@` is the number added, with its noun, and `%2$@` the collection's name. When some were already in the collection, one of the two sentences below follows it.*

Added %1$@ to “%2$@”.

<!-- END SOURCE: search.selection.outcome.added %@ %@ -->

##### It already had the other one.
<!-- SOURCE: FRUSCoreKit/Search/ResultSelectionCopy.swift | ResultSelectionCopy.added(_:alreadyPresent:to:locale:) | lines: 259–260 | key: search.selection.outcome.already.one.v2 -->

*Follows the line above when one of the documents was already in the collection: "Added 1 document to “Chile.” It already had the other one."*

It already had the other one.

<!-- END SOURCE: search.selection.outcome.already.one.v2 -->

##### It already had the other %@.
<!-- SOURCE: FRUSCoreKit/Search/ResultSelectionCopy.swift | ResultSelectionCopy.added(_:alreadyPresent:to:locale:) | lines: 261–262 | key: search.selection.outcome.already.many.v2 %@ -->

*The same for more than one: "Added 25 documents to “Chile.” It already had the other 6."*

It already had the other %@.

<!-- END SOURCE: search.selection.outcome.already.many.v2 %@ -->

##### Nothing added: %1$@ was already in “%2$@”.
<!-- SOURCE: FRUSCoreKit/Search/ResultSelectionCopy.swift | ResultSelectionCopy.added(_:alreadyPresent:to:locale:) | lines: 246–247 | key: search.selection.outcome.noneAdded.one %@ %@ -->

*The line when every picked document was already in the collection, for one document. `%1$@` is the number and `%2$@` the collection's name. No Undo is offered beside it.*

Nothing added: %1$@ was already in “%2$@”.

<!-- END SOURCE: search.selection.outcome.noneAdded.one %@ %@ -->

##### Nothing added: %1$@ were already in “%2$@”.
<!-- SOURCE: FRUSCoreKit/Search/ResultSelectionCopy.swift | ResultSelectionCopy.added(_:alreadyPresent:to:locale:) | lines: 248–249 | key: search.selection.outcome.noneAdded.many %@ %@ -->

*The same for more than one: "Nothing added: 6 were already in “Chile.”"*

Nothing added: %1$@ were already in “%2$@”.

<!-- END SOURCE: search.selection.outcome.noneAdded.many %@ %@ -->

##### Removed %1$@ from “%2$@”.
<!-- SOURCE: FRUSCoreKit/Search/ResultSelectionCopy.swift | ResultSelectionCopy.removed(_:from:locale:) | lines: 275–276 | key: search.selection.outcome.removed %@ %@ -->

*The line after Undo took an add back: "Removed 31 documents from “Chile.”" `%1$@` is the number removed, with its noun, and `%2$@` the collection's name.*

Removed %1$@ from “%2$@”.

<!-- END SOURCE: search.selection.outcome.removed %@ %@ -->

##### %@ selected result is not in this list now.
<!-- SOURCE: FRUSCoreKit/Search/ResultSelectionCopy.swift | ResultSelectionCopy.dropped(_:locale:) | lines: 288–289 | key: search.selection.outcome.dropped.one %@ -->

*The line when the same search was run again, under a changed filter, and one picked result is no longer in the list. `%@` is the number.*

%@ selected result is not in this list now.

<!-- END SOURCE: search.selection.outcome.dropped.one %@ -->

##### %@ selected results are not in this list now.
<!-- SOURCE: FRUSCoreKit/Search/ResultSelectionCopy.swift | ResultSelectionCopy.dropped(_:locale:) | lines: 290–291 | key: search.selection.outcome.dropped.many %@ -->

*The same for more than one: "12 selected results are not in this list now."*

%@ selected results are not in this list now.

<!-- END SOURCE: search.selection.outcome.dropped.many %@ -->

##### Select %@ or fewer
<!-- SOURCE: FRUSCoreKit/Search/ResultSelectionCopy.swift | ResultSelectionCopy.overLimit(_:locale:) | lines: 160–161 | key: search.selection.overLimit.v3 %@ -->

*Why Add to Collection and Add Tags are dimmed, when more results are picked than one of them takes: "Select 1,000 documents or fewer". `%@` is the limit, with its noun. It is said beside each of the two, under its name: in the Actions menu on iPhone and iPad, under the two buttons of the Mac's selection strip, and in a checked result's menu on the Mac. Mark Reviewed stays live. Re-keyed for #1683 (decision 69): it was a line above the results, "Select %@ or fewer to add them to a collection or to tag them.", and beside the commands it no longer says what they are for. Re-keyed in #1576 lane 5 too, when the line came to speak for Add Tags as well.*

Select %@ or fewer

<!-- END SOURCE: search.selection.overLimit.v3 %@ -->

##### Undo didn’t finish, because the app couldn’t read or save the change.
<!-- SOURCE: FRUSCoreKit/Search/ResultSelectionCopy.swift | ResultSelectionCopy.undoFailed | lines: 301–302 | key: search.selection.outcome.undoFailed.v2 -->

*The line when the Undo of an add threw. No Undo is offered beside it. It does not say that nothing changed: a removal whose save failed has already taken the documents out of the collection in memory. Until 1.1's copy pass it ended on the system's own description of the failure (`search.selection.outcome.undoFailed %@`, “Undo didn’t finish: %@”), which the owner left out (answer 410). It says “read or save” since the owner's answer 472: an Undo can fail as it reads the entries back, before it saves.*

Undo didn’t finish, because the app couldn’t read or save the change.

<!-- END SOURCE: search.selection.outcome.undoFailed.v2 -->

#### Selecting results: what an Add Tags did (iOS and macOS)

*The line shown after Add Tags on search results (#1576 lane 5): above the results on iPhone and iPad, in the strip on the Mac. With one tag the tag is named; with more than one the tags are counted. An Undo is offered beside a line that says something was added.*

##### Added “%1$@” to %2$@.
<!-- SOURCE: FRUSCoreKit/Search/ResultSelectionCopy.swift | ResultSelectionCopy.tagged(_:alreadyTagged:tagNames:locale:) | lines: 196–197 | key: search.selection.outcome.tagged %@ %@ -->

*One tag was added: "Added “Chile” to 31 documents." `%1$@` is the tag's name and `%2$@` the documents that gained it, with their noun.*

Added “%1$@” to %2$@.

<!-- END SOURCE: search.selection.outcome.tagged %@ %@ -->

##### Added %1$@ tags to %2$@.
<!-- SOURCE: FRUSCoreKit/Search/ResultSelectionCopy.swift | ResultSelectionCopy.tagged(_:alreadyTagged:tagNames:locale:) | lines: 200–201 | key: search.selection.outcome.tagged.tags %@ %@ -->

*More than one tag was added: "Added 3 tags to 31 documents." `%1$@` is the number of tags and `%2$@` the documents that gained at least one, with their noun.*

Added %1$@ tags to %2$@.

<!-- END SOURCE: search.selection.outcome.tagged.tags %@ %@ -->

##### %@ already had it.
<!-- SOURCE: FRUSCoreKit/Search/ResultSelectionCopy.swift | ResultSelectionCopy.tagged(_:alreadyTagged:tagNames:locale:) | lines: 208–209 | key: search.selection.outcome.alreadyTagged %@ -->

*Follows the line for one tag when some of the documents carried it already: "6 already had it." `%@` is how many. One form serves one and many.*

%@ already had it.

<!-- END SOURCE: search.selection.outcome.alreadyTagged %@ -->

##### %@ already had them.
<!-- SOURCE: FRUSCoreKit/Search/ResultSelectionCopy.swift | ResultSelectionCopy.tagged(_:alreadyTagged:tagNames:locale:) | lines: 209–210 | key: search.selection.outcome.alreadyTagged.tags %@ -->

*Follows the line for several tags when some of the documents carried every one of them already: "6 already had them."*

%@ already had them.

<!-- END SOURCE: search.selection.outcome.alreadyTagged.tags %@ -->

##### Nothing added: %1$@ document already had “%2$@”.
<!-- SOURCE: FRUSCoreKit/Search/ResultSelectionCopy.swift | ResultSelectionCopy.tagged(_:alreadyTagged:tagNames:locale:) | lines: 180–181 | key: search.selection.outcome.noneTagged.one %@ %@ -->

*The one document carried the one tag already. No Undo is offered. `%1$@` is the number and `%2$@` the tag's name.*

Nothing added: %1$@ document already had “%2$@”.

<!-- END SOURCE: search.selection.outcome.noneTagged.one %@ %@ -->

##### Nothing added: %1$@ documents already had “%2$@”.
<!-- SOURCE: FRUSCoreKit/Search/ResultSelectionCopy.swift | ResultSelectionCopy.tagged(_:alreadyTagged:tagNames:locale:) | lines: 182–183 | key: search.selection.outcome.noneTagged.many %@ %@ -->

*Every document carried the one tag already: "Nothing added: 37 documents already had “Chile.”" As above, the app moves the period inside the closing quotation mark.*

Nothing added: %1$@ documents already had “%2$@”.

<!-- END SOURCE: search.selection.outcome.noneTagged.many %@ %@ -->

##### Nothing added: %@ document already had those tags.
<!-- SOURCE: FRUSCoreKit/Search/ResultSelectionCopy.swift | ResultSelectionCopy.tagged(_:alreadyTagged:tagNames:locale:) | lines: 188–189 | key: search.selection.outcome.noneTagged.tags.one %@ -->

*The one document carried every one of several tags already.*

Nothing added: %@ document already had those tags.

<!-- END SOURCE: search.selection.outcome.noneTagged.tags.one %@ -->

##### Nothing added: %@ documents already had those tags.
<!-- SOURCE: FRUSCoreKit/Search/ResultSelectionCopy.swift | ResultSelectionCopy.tagged(_:alreadyTagged:tagNames:locale:) | lines: 190–191 | key: search.selection.outcome.noneTagged.tags.many %@ -->

*Every document carried every one of several tags already.*

Nothing added: %@ documents already had those tags.

<!-- END SOURCE: search.selection.outcome.noneTagged.tags.many %@ -->

##### Removed “%1$@” from %2$@.
<!-- SOURCE: FRUSCoreKit/Search/ResultSelectionCopy.swift | ResultSelectionCopy.untagged(_:tagNames:locale:) | lines: 224–225 | key: search.selection.outcome.untagged %@ %@ -->

*After Undo of an Add Tags that gave one tag: "Removed “Chile” from 31 documents." Only the tags the command added are taken off. `%2$@` can be fewer than were tagged, when some of those tags were removed another way first.*

Removed “%1$@” from %2$@.

<!-- END SOURCE: search.selection.outcome.untagged %@ %@ -->

##### Removed %1$@ tags from %2$@.
<!-- SOURCE: FRUSCoreKit/Search/ResultSelectionCopy.swift | ResultSelectionCopy.untagged(_:tagNames:locale:) | lines: 228–229 | key: search.selection.outcome.untagged.tags %@ %@ -->

*After Undo of an Add Tags that gave several tags: "Removed 3 tags from 31 documents."*

Removed %1$@ tags from %2$@.

<!-- END SOURCE: search.selection.outcome.untagged.tags %@ %@ -->

#### Selecting results: the Select button's help (macOS)

*The help the Mac Search window's Select button shows when the pointer rests on it (#1576 lane 4). The button is in the titlebar beside Checklist; on, every result has a checkbox and a strip above the list holds the commands.*

##### Select results to add several to a collection or mark them reviewed at once
<!-- SOURCE: FRUSCoreKit/Search/ResultSelectionCopy.swift | ResultSelectionCopy.selectToggleOnHelp | lines: 46–47 | key: search.selection.toggle.on.help -->

*While selection is off.*

Select results to add several to a collection or mark them reviewed at once

<!-- END SOURCE: search.selection.toggle.on.help -->

##### Leave selection and clear the checkboxes
<!-- SOURCE: FRUSCoreKit/Search/ResultSelectionCopy.swift | ResultSelectionCopy.selectToggleOffHelp | lines: 52–53 | key: search.selection.toggle.off.help -->

*While selection is on.*

Leave selection and clear the checkboxes

<!-- END SOURCE: search.selection.toggle.off.help -->

##### Link to the sheet (iOS)
<!-- SOURCE: FRUSExplorer/Search/SearchView.swift | SearchTipsSheet.linkTitle | lines: 3604–3604 | key: search.tips.link -->

*One string for both links: under the prompt on the Search screen before a search (Keywords mode only), and under the Query Inspector when a query cannot run or runs narrower than typed.*

Search tips

<!-- END SOURCE: search.tips.link -->

##### Find menu item (iPadOS and macOS)
<!-- SOURCE: FRUSExplorer/App/FRUSExplorerApp.swift | IOSFindMenuContent / FindMenuContent | lines: 4797–4797, 5409–5409| key: menu.find.searchTips | shared: iOS+macOS (declared in BOTH — edit both call sites) -->

*On iPad it switches to the Search tab and opens the sheet; on the Mac it brings the Search window forward with the Tips panel open. The key appears twice in the file with the same text — keep them the same.*

Search Tips…

<!-- END SOURCE: menu.find.searchTips -->

##### Tips button (macOS)
<!-- SOURCE: FRUSExplorer/App/SearchSheet.swift | MacSearchWindowView.searchInputRow | lines: 920–920 | key: search.tips.button -->

Tips

<!-- END SOURCE: search.tips.button -->

##### Tips button help (macOS)
<!-- SOURCE: FRUSExplorer/App/SearchSheet.swift | MacSearchWindowView.searchInputRow .help | lines: 927–928 | key: search.tips.help.v2 -->

*The tooltip. Replaces `search.tips.help`, which promised a stemming tip the panel never had and named neither groups, NEAR nor exact words.*

Show or hide the search tips: phrases, OR and NOT, exclusions, groups, prefixes, NEAR, exact words, and what the date filter and the Search in chips do

<!-- END SOURCE: search.tips.help.v2 -->

##### Panel heading (macOS)
<!-- SOURCE: FRUSExplorer/App/SearchSheet.swift | MacSearchWindowView.tipsPanel | lines: 2765–2765 | key: search.tips.header -->

*Shown in capitals above the rows.*

Search tips

<!-- END SOURCE: search.tips.header -->

### 7.14 Saved Searches — the empty list (#1380)

*The two bodies of the Saved Searches sheet each say how to save a search, each under its own key: until
#1380 the Mac body shared the iOS key and its wording. The Mac's Search window has a bookmark button;
iPhone and iPad have the command in Search's More menu, which the iOS body names since row L169 (your
answer 738). It sent a reader to a bookmark button until then.*

#### Empty state (iPhone and iPad)
<!-- SOURCE: FRUSExplorer/Search/SavedSearchesView.swift | SavedSearchesView.iOSBody | lines: 177–178 | key: savedSearches.empty.detail | shared: iOS only (the macOS wording is the next block) -->

After you run a search, open the More menu (•••) and tap Save this search. You can then run it again from here.

<!-- END SOURCE: savedSearches.empty.detail -->

#### Empty state (macOS)
<!-- SOURCE: FRUSExplorer/Search/SavedSearchesView.swift | SavedSearchesView.macBody | lines: 139–140 | key: savedSearches.empty.detail.mac | shared: macOS only -->

Click the bookmark button in Search to save a search for quick access later.

<!-- END SOURCE: savedSearches.empty.detail.mac -->

---

### 7.15 Search within these results (#1577 lanes 4 to 7)

*Search Within These Results: the list on screen is held as a base, a row names it, and the search field runs the other engine inside it. Words typed over a Meaning list are found in it, its order and scores kept; a question typed over a keyword list or a browse reorders it, closest first. iPhone and iPad have it since lane 4, and the Mac's Search window since lane 5, with the same sentences: the Mac starts a layer from a toolbar button, names the held list in a row under the working corpus banner, and shows a label naming the field's engine in the Keywords | Meaning control's place. Since lane 7 the row offers Swap, on both, once a search has run inside the list. The results header's lines for both are in §7.3, the capture's in §7.7 and the method appendix's in `08-Reading-Research-Collections.md`.*

#### The ways in (iOS)

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | SearchLayerDirection.startTitle | key: search.layer.start.wordsInMatches -->

*The More menu's item over a Meaning list, after Save as Working Corpus…. It holds the list on screen as a base and turns the field to Keywords, so that the words typed next are found inside it.*

Find Words in These Matches

<!-- END SOURCE: search.layer.start.wordsInMatches -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | SearchLayerDirection.startTitle | key: search.layer.start.rankByMeaning -->

*The same item over a keyword list or a browse: the field turns to Meaning, and the question typed next reorders the list, closest first.*

Rank These Results by a Question

<!-- END SOURCE: search.layer.start.rankByMeaning -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayerCopy.swift | SearchLayerCopy.closestToAQuestion | key: search.layer.sort.closestToQuestion -->

*The Sort menu's second way into a ranking, below the three orders, on a keyword list only.*

Closest to a Question…

<!-- END SOURCE: search.layer.sort.closestToQuestion -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayerCopy.swift | SearchLayerCopy.saveSearchUnavailable | key: search.saveSearch.layered -->

*On the Mac, the bookmark button's help while the button is off (`SearchSheet.swift`), as it is while a base is held: a layered search is not saved (the owner's decision 4), and the durable form is the result set. The iPhone's and iPad's menu has a line of its own, below.*

Save Search is off while you search within results. Save as Working Corpus keeps these results.

<!-- END SOURCE: search.saveSearch.layered -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayerCopy.swift | SearchLayerCopy.saveSearchUnavailableInMenu | key: search.saveSearch.layered.menu -->

*The line under a dimmed Save this search in the More menu on iPhone and iPad, while a base is held (the owner's answer 800). At the default text size it takes two lines of type there, where a menu draws three and cuts the rest. Save as Working Corpus…, which keeps the results, is the menu's next item.*

This is off while you search within results.

<!-- END SOURCE: search.saveSearch.layered.menu -->

#### The way in (Mac)

<!-- SOURCE: FRUSCoreKit/Search/SearchLayerCopy.swift | SearchLayerCopy.searchWithinResults | key: search.layer.toolbar -->

*The Mac Search window's toolbar button, after Save as Working Corpus…. It holds the list on screen and turns the field to the other engine. Its title stays the same whichever way the layer will run; its help, below, says which.*

Search Within Results

<!-- END SOURCE: search.layer.toolbar -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayerCopy.swift | SearchLayerCopy.searchWithinResultsHelp | key: search.layer.toolbar.help.wordsInMatches -->

*The button's help over a Meaning list.*

Find words in these closest matches. They keep their order, and only those that contain your words stay listed.

<!-- END SOURCE: search.layer.toolbar.help.wordsInMatches -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayerCopy.swift | SearchLayerCopy.searchWithinResultsHelp | key: search.layer.toolbar.help.rankByMeaning -->

*The button's help over a keyword list or a browse.*

Rank these results by a question. Every result stays listed, the closest first.

<!-- END SOURCE: search.layer.toolbar.help.rankByMeaning -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayerCopy.swift | SearchLayerCopy.searchWithinResultsHelp | key: search.layer.toolbar.help.rankWholeMatch %@ -->

*The button's help over a keyword list or a browse cut at its ceiling (#1577 lane 6), in place of the sentence above, which would be untrue there: a question then ranks every result of the search and lists the closest up to the ceiling. %@ is the ceiling, 15,000.*

Rank every result of this search by a question, not only those loaded. The closest %@ are listed.

<!-- END SOURCE: search.layer.toolbar.help.rankWholeMatch %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayerCopy.swift | SearchLayerCopy.searchWithinResultsHelp | key: search.layer.toolbar.help.unavailable -->

*The button's help while it is dimmed with no list it can hold: no results, a search under way or failed, a list that is a layer's own, or a keyword list with no Meaning model to rank it.*

Hold the list on screen and search inside it with the other engine: words in a Meaning search’s matches, or a question over keyword results.

<!-- END SOURCE: search.layer.toolbar.help.unavailable -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayerCopy.swift | SearchLayerCopy.searchWithinResultsHelp | key: search.layer.toolbar.help.held -->

*The button's help while a list is held, when it is dimmed: a layer is never held again.*

You’re searching within results already. Stop searching within them to hold another list.

<!-- END SOURCE: search.layer.toolbar.help.held -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayerCopy.swift | SearchLayerCopy.heldEngineHelp | key: search.layer.engine.help %@ -->

*The help of the plain label that takes the Keywords | Meaning control's place on the Mac while a list is held. %@ is the engine, "Keywords" or "Meaning". VoiceOver reads the label as the control it stands for, "Search by" (`search.mode.title`), with the engine as its value.*

While you search within results, the field searches by %@. Stop searching within them to choose the engine again.

<!-- END SOURCE: search.layer.engine.help %@ -->

#### The field (iOS and Mac)

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | SearchLayerDirection.fieldPrompt | key: search.layer.prompt.wordsInMatches -->

*The search field's prompt while a Meaning list is held.*

Words to find in these matches…

<!-- END SOURCE: search.layer.prompt.wordsInMatches -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | SearchLayerDirection.fieldPrompt | key: search.layer.prompt.rankByMeaning -->

*The search field's prompt while a keyword list or a browse is held.*

A question to rank these results by…

<!-- END SOURCE: search.layer.prompt.rankByMeaning -->

#### The row that names the base (iOS and Mac)

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | PinnedResultBase.rowDescription | key: search.layer.base.within %@ -->

*The row that takes the Keywords | Meaning control's place while a base is held; on the Mac, the row under the working corpus banner, beside which a label names the field's engine. %@ is one of the descriptions below.*

*In each description the words or the question are quoted once: a search typed as one phrase in quotation marks, `"offset agreement"`, fills the placeholder without its own marks, so the description's “…” are the only pair and the row reads "Within 212 results for “offset agreement”". Any other search fills it as typed (plan of record §6g, 2026-10-19).*

Within %@

<!-- END SOURCE: search.layer.base.within %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | PinnedResultBase.accessibilityLabel | key: search.layer.base.a11y %@ -->

*What VoiceOver reads for the row, and announces when the base is held.*

Searching within %@

<!-- END SOURCE: search.layer.base.a11y %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | PinnedResultBase.setDescription | key: search.layer.set.meaning %@ %@ -->

*A Meaning list: its size, then its question in quotation marks.*

%1$@ closest matches to “%2$@”

<!-- END SOURCE: search.layer.set.meaning %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | PinnedResultBase.setDescription | key: search.layer.set.meaning.one %@ -->

*A Meaning list of one document.*

the closest match to “%@”

<!-- END SOURCE: search.layer.set.meaning.one %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | PinnedResultBase.setDescription | key: search.layer.set.keywords %@ %@ -->

*A keyword list that loaded every match: "212 results" or "1 result", then the words.*

%1$@ for “%2$@”

<!-- END SOURCE: search.layer.set.keywords %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | PinnedResultBase.setDescription | key: search.layer.set.keywords.cut %@ %@ %@ -->

*A keyword list cut at its fetch ceiling, whose total is known: the rows loaded, the total, the words. A ranking of it is a ranking of that slice, which this says. Since #1577 lane 6 a question ranks the whole match of such a list, and the row reads “all … results” (below); this shows only for a list whose search the app does not know, which no screen holds today.*

the first %1$@ of %2$@ results for “%3$@”

<!-- END SOURCE: search.layer.set.keywords.cut %@ %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | PinnedResultBase.setDescription | key: search.layer.set.keywords.cutUnknown %@ %@ -->

*The same when the total could not be counted. Since #1577 lane 6, as the block above says, shown only for a list whose search is not known.*

the first %1$@ results for “%2$@”

<!-- END SOURCE: search.layer.set.keywords.cutUnknown %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | PinnedResultBase.setDescription | key: search.layer.set.browse %@ %@ -->

*A browse with no words, named by its filter: a person, a topic or a subject area.*

%1$@ for %2$@

<!-- END SOURCE: search.layer.set.browse %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | PinnedResultBase.setDescription | key: search.layer.set.browse.cut %@ %@ %@ -->

*A browse cut at its fetch ceiling, whose total is known. Since #1577 lane 6 such a browse held for a question reads “all … results” (below); this shows only for a browse whose search is not known.*

the first %1$@ of %2$@ results for %3$@

<!-- END SOURCE: search.layer.set.browse.cut %@ %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | PinnedResultBase.setDescription | key: search.layer.set.browse.cutUnknown %@ %@ -->

*The same when the total could not be counted. Since #1577 lane 6, as the block above says, shown only for a browse whose search is not known.*

the first %1$@ results for %2$@

<!-- END SOURCE: search.layer.set.browse.cutUnknown %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | PinnedResultBase.setDescription | key: search.layer.set.keywords.whole %@ %@ -->

*A keyword list cut at its ceiling and held for a question, since #1577 lane 6: the question ranks the whole match, so the row names it whole, by the search's count, then the words.*

all %1$@ results for “%2$@”

<!-- END SOURCE: search.layer.set.keywords.whole %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | PinnedResultBase.setDescription | key: search.layer.set.keywords.wholeUnknown %@ -->

*The same when the search's count failed, until a question has ranked the match and counted it.*

every result for “%@”

<!-- END SOURCE: search.layer.set.keywords.wholeUnknown %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | PinnedResultBase.setDescription | key: search.layer.set.browse.whole %@ %@ -->

*A browse cut at its ceiling of 15,000 and held for a question (#1577 lane 6), named by its filter.*

all %1$@ results for %2$@

<!-- END SOURCE: search.layer.set.browse.whole %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | PinnedResultBase.setDescription | key: search.layer.set.browse.wholeUnknown %@ -->

*The same when the browse's count failed.*

every result for %@

<!-- END SOURCE: search.layer.set.browse.wholeUnknown %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | PinnedResultBase.setDescription | key: search.layer.set.browse.unnamed.whole %@ -->

*A browse cut at its ceiling whose filter has no name to give (#1577 lane 6).*

all %@ results of your browse

<!-- END SOURCE: search.layer.set.browse.unnamed.whole %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | PinnedResultBase.setDescription | key: search.layer.set.browse.unnamed.wholeUnknown -->

*The same when its count failed.*

every result of your browse

<!-- END SOURCE: search.layer.set.browse.unnamed.wholeUnknown -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | PinnedResultBase.setDescription | key: search.layer.set.browse.unnamed %@ -->

*A browse whose filter has no name to give.*

%@ of your browse

<!-- END SOURCE: search.layer.set.browse.unnamed %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | PinnedResultBase.leftOutDescription | key: search.layer.leftOut.reviewed.one -->

*The row's second line when Checklist Mode was hiding one of the list's rows as it was held: the layer runs inside the list as it was shown.*

%@ result hidden as reviewed is not included.

<!-- END SOURCE: search.layer.leftOut.reviewed.one -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | PinnedResultBase.leftOutDescription | key: search.layer.leftOut.reviewed.many -->

*The same for several.*

%@ results hidden as reviewed are not included.

<!-- END SOURCE: search.layer.leftOut.reviewed.many -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | PinnedResultBase.leftOutDescription | key: search.layer.leftOut.notDownloaded.one -->

*The row's second line when the Meaning list had a close match in a volume not downloaded, which has no row to search.*

%@ match in a volume you have not downloaded is not included.

<!-- END SOURCE: search.layer.leftOut.notDownloaded.one -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | PinnedResultBase.leftOutDescription | key: search.layer.leftOut.notDownloaded.many -->

*The same for several.*

%@ matches in volumes you have not downloaded are not included.

<!-- END SOURCE: search.layer.leftOut.notDownloaded.many -->

<!-- SOURCE: FRUSExplorer/Search/SearchLayerViews.swift | SearchLayerBaseRow | key: search.layer.leave.a11y -->

*The row's close button, for VoiceOver and the Large Content Viewer. It puts the list back as it was, with no search; on the Mac, unless a filter changed while the list was held, when the list's search runs again under the filters in force. The Mac's row declares it too (`SearchSheet.swift`), and since L194 so does the button that leaves another search's documents (`NamedDocumentSet.swift`).*

Stop searching within these results

<!-- END SOURCE: search.layer.leave.a11y -->

<!-- SOURCE: FRUSExplorer/Search/SearchLayerViews.swift | SearchLayerBaseRow | key: search.layer.leave.help -->

*The close button's pointer help on iPad and the Mac, and its Large Content Viewer detail. The Mac's row declares it too (`SearchSheet.swift`).*

Show the list you were searching within again, as it was

<!-- END SOURCE: search.layer.leave.help -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayerCopy.swift | SearchLayerCopy.leftAnnouncement | key: search.layer.announce.leave -->

*What VoiceOver announces when the reader leaves a base.*

Stopped searching within these results

<!-- END SOURCE: search.layer.announce.leave -->

#### A layer that found nothing (iOS and Mac)

<!-- SOURCE: FRUSExplorer/Search/SearchLayerViews.swift | SearchLayerEmptyState.searchLibraryTitle | key: search.layer.empty.searchLibrary -->

*Under "None of your 100 closest matches contains these words": leaves the base and searches the words as keywords across the whole library.*

Search the Whole Library for These Words

<!-- END SOURCE: search.layer.empty.searchLibrary -->

<!-- SOURCE: FRUSExplorer/Search/SearchLayerViews.swift | SearchLayerEmptyState.rankedStatement | key: search.layer.empty.ranked -->

*What an empty ranking says. A ranking returns its whole list, so it is empty only when the filters, or a working corpus applied since, removed every member. Since #1577 lane 6 a ranking of a whole match whose set held documents that pass the filters says instead what a Meaning search inside a set says when it lists nothing (the documents could not be ranked, and why), since the filters narrowed its set before it was ranked and every document of it passes them.*

None of the results you are searching within passes your filters.

<!-- END SOURCE: search.layer.empty.ranked -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | PinnedResultBase.backTitle | key: search.layer.back.matches %@ -->

*Back to a Meaning list of several.*

Back to the %@ Matches

<!-- END SOURCE: search.layer.back.matches %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | PinnedResultBase.backTitle | key: search.layer.back.match -->

*Back to a Meaning list of one.*

Back to the Closest Match

<!-- END SOURCE: search.layer.back.match -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | PinnedResultBase.backTitle | key: search.layer.back.results %@ -->

*Back to a keyword list or a browse of several.*

Back to the %@ Results

<!-- END SOURCE: search.layer.back.results %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayering.swift | PinnedResultBase.backTitle | key: search.layer.back.result -->

*Back to a keyword list of one.*

Back to the Result

<!-- END SOURCE: search.layer.back.result -->

#### A ranking's unranked rows (iOS and Mac)

<!-- SOURCE: FRUSCoreKit/Search/SearchLayerCopy.swift | SearchLayerCopy.unrankedHeader | key: search.layer.unranked.many -->

*The line over the rows a ranking could not rank, which follow the ranked ones in the list's own order: front matter and headings have no match data, and a volume's match file may not be on the device. The Meaning strip above says which. Shown under the relevance order only.*

%@ results not ranked by meaning

<!-- END SOURCE: search.layer.unranked.many -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayerCopy.swift | SearchLayerCopy.unrankedHeader | key: search.layer.unranked.one -->

*The same for one row.*

%@ result not ranked by meaning

<!-- END SOURCE: search.layer.unranked.one -->

#### Swap (iOS and Mac, #1577 lane 7)

<!-- SOURCE: FRUSExplorer/Search/SearchLayerViews.swift | SearchLayerCopy.swapTitle | key: search.layer.swap -->

*The button on the row that names a held list, before its ✕, once a search has run inside the list: the two searches change places. The words or question searched inside the list run as a search of their own, under the working corpus and the filters in force, and the list's own words or question then run inside its results, so "7 of your 100 closest matches contain these words" becomes every result for the words, closest to the question first, and the reverse. Not offered for a browse with no words. A titled button with two passing arrows, on iPhone, iPad and the Mac; the Mac's row declares it too (`SearchSheet.swift`).*

Swap

<!-- END SOURCE: search.layer.swap -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayerCopy.swift | SearchLayerCopy.swapLabel | key: search.layer.swap.a11y -->

*Swap's name for VoiceOver, and the Large Content Viewer's title on iPhone and iPad.*

Swap the two searches

<!-- END SOURCE: search.layer.swap.a11y -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayerCopy.swift | SearchLayerCopy.swapHelp | key: search.layer.swap.help.rankByMeaning %@ %@ -->

*Swap's help over words found in a Meaning list: its VoiceOver hint, its pointer help on iPad, its tooltip on the Mac, and what VoiceOver hears as the swap starts. The first `%@` is the words, the second the list's question. Each is quoted once, as the row quotes the held list: a search typed as one phrase in quotation marks fills its placeholder without its own marks.*

Search for “%1$@” first, then rank what it finds by “%2$@”

<!-- END SOURCE: search.layer.swap.help.rankByMeaning %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SearchLayerCopy.swift | SearchLayerCopy.swapHelp | key: search.layer.swap.help.wordsInMatches %@ %@ -->

*The same over a ranking of a keyword list. The first `%@` is the question, the second the list's words.*

Ask “%1$@” first, then find “%2$@” among its closest matches

<!-- END SOURCE: search.layer.swap.help.wordsInMatches %@ %@ -->

### 7.16 A search result, as VoiceOver reads it (#1684)

*On iPhone and iPad a search result is one button, so VoiceOver reads it as one element, and its label replaces everything the row draws. Until #1684 the label was the heading alone. Since then it is the heading and then the row as it is drawn, joined by commas: the number where the row draws one, the heading, the dateline, the volume id as printed, the classification chip's own words (“Classification markings: %@”, the chip's label), the Editorial Note and Front Matter badges, and the tags (plan of record decision 73, the owner's choice of 2026-10-19). A Meaning search's score follows as the row's value (“Semantic match %lld percent”, above). The snippet is not read with the row: VoiceOver's More Content offers it. Each tag is an action as well. The Mac's rows are not one element, and none of this is the Mac's: VoiceOver reads each part a Mac row draws.*

<!-- SOURCE: FRUSExplorer/Search/SearchResultAccessibility.swift | SearchResultAccessibility.heading(for:) | key: search.result.a11y.numbered %@ %@ -->

*How a result's label begins when the row draws the document's number beside its heading: the number, then the heading (“7. Memorandum From…”). A heading that already opens with its number is read as it is printed, so neither form says the number twice.*

%1$@. %2$@

<!-- END SOURCE: search.result.a11y.numbered %@ %@ -->

<!-- SOURCE: FRUSExplorer/Search/SearchResultAccessibility.swift | SearchResultAccessibility.tagList(_:) | key: search.result.a11y.tags %@ -->

*The label's last part when the document carries tags: their names, in the order the row draws their chips, joined by commas.*

Tags: %@

<!-- END SOURCE: search.result.a11y.tags %@ -->

<!-- SOURCE: FRUSExplorer/Search/SearchResultAccessibility.swift | SearchResultAccessibility.filterAction(tagName:) | key: search.tagchip.a11y -->

*Interpolated with the tag's name — keep `\(tagName)` intact. The name of the result's VoiceOver action for each of its tags, and the chip's own name: it filters the search by the tag, as a tap on the chip does. Not offered while results are being selected, where a tap on a chip picks its row. The chips are buttons inside the row's button, which VoiceOver cannot reach, so until #1684 a VoiceOver reader could not filter by a tag from a result.*

Filter by \(tagName)

<!-- END SOURCE: search.tagchip.a11y -->

<!-- SOURCE: FRUSExplorer/Search/SearchResultAccessibility.swift | SearchResultAccessibility.moreContent(for:) | key: search.result.a11y.matchedText -->

*What VoiceOver's More Content calls a keyword search result's snippet: the words from just before the word the search matched, about 300 characters, cut at a space. It is not read when a reader lands on the row: the stored snippet runs to about 2,000 characters, where the row draws two lines of it. Since A10b the snippet starts about 30 characters before the word, so More Content takes those and the rest after it. Since #1760 the word is the rarest of the search's words that the text holds, across the reader's index, with words such as “the”, “of” and “why” set aside while the search has others, so a question typed as keywords no longer starts at “the”.*

Matched text

<!-- END SOURCE: search.result.a11y.matchedText -->

<!-- SOURCE: FRUSExplorer/Search/SearchResultAccessibility.swift | SearchResultAccessibility.moreContent(for:) | key: search.result.a11y.openingText -->

*The same for a Meaning search result, whose snippet marks no word: it is the document's opening prose after its heading, source note and dateline. Since A10b a keyword result whose words are only in its heading, source note or dateline shows that opening prose too, and offers it under this name. A keyword result whose snippet is only its heading and dateline again offers nothing, ranked by a question or not, since the label has read both.*

Opening text

<!-- END SOURCE: search.result.a11y.openingText -->

---

## 16. Browse — the axis captions

*The coverage statements on the Browse axes: what each axis was computed from, what its counts
denominate, and what cannot be reached through it. These predate build 44 and were a standing gap
in this file. Each is a method sentence with numbers or a refusal in it — the same material as
§10's export statements — so the same editing rule applies: plainer must not mean vaguer, and
every denominator and every "cannot appear here" must survive.*

### 16.1 Clusters

#### The index caption
<!-- Placeholder note: keep each form’s `%1$@` and `%2$@` intact, and the unclustered sentence’s `%2$@%%`.
     The unclustered disclosure is the load-bearing clause — those documents cannot be reached
     from this list at all, and hiding that would present the axis as exhaustive. -->
<!-- SOURCE: FRUSCoreKit/Semantic/ClustersAxis.swift | lines: 157–166 | keys: browser.clusters.caption.one, browser.clusters.caption.many, browser.clusters.caption.unclustered.one, browser.clusters.caption.unclustered.many -->

**One cluster:** An AI model and a clustering algorithm grouped the series’ documents into %1$@ cluster by meaning. Each cluster’s name is the most distinctive words in a sample of its documents, not a subject heading. The semantic map draws each cluster as a colored region. The bars count a cluster’s documents by the era each one’s volume covers, not by its own date.

**More:** An AI model and a clustering algorithm grouped the series’ documents into %1$@ clusters by meaning. Each cluster’s name is the most distinctive words in a sample of its documents, not a subject heading. The semantic map draws each cluster as a colored region. The bars count a cluster’s documents by the era each one’s volume covers, not by its own date.

**Then, one document in no cluster:** Another %1$@ document (%2$@%%) belongs to no cluster, so it isn’t in this list.

**Or more:** Another %1$@ documents (%2$@%%) belong to no cluster, so they aren’t in this list.

<!-- END SOURCE: browser.clusters.caption -->

#### The drill-in footer
<!-- SOURCE: FRUSExplorer/Browser/ClustersBrowseView.swift | lines: 606–607 | key: browser.clusters.drill.footer -->

A cluster is a grouping detected by an AI model that the corpus fell into on its own. It is comprised of documents whose language reads alike to an AI model. It is detected mathematically by turning its text into numeric vectors and clustering documents measured as similar rather than chosen by an editor. Its label is automatically assigned from the most distinctive words in a sample of the cluster’s documents. It is not a subject heading. Era counts reflect each volume’s coverage era, not each document’s own date.

<!-- END SOURCE: browser.clusters.drill.footer -->

### 16.2 Archives

#### The coverage statement
<!-- Placeholder note: keep `%1$@` to `%4$@` intact, and the `%%` after `%4$@`, which prints the
     percent sign. `%1$@` is the documents, `%2$@` the volumes with source notes, `%3$@` the series'
     volumes, and `%4$@` the share of the notes that cite the central files. The volumes with none are
     a sentence of their own after it. The app counts every figure (row L175, your answer 820). -->
<!-- SOURCE: FRUSExplorer/Browser/ArchivesBrowseView.swift | lines: 93–104 | keys: browser.archives.coverage.one, browser.archives.coverage.many, browser.archives.coverage.noteless.one, browser.archives.coverage.noteless.many -->

**One:** FRUS’s editors printed a source note with %1$@ document, in %2$@ of the series’ %3$@ volumes. About %4$@%% of those notes cite the Department of State’s central files, which are the first three types below.

**More:** FRUS’s editors printed a source note with %1$@ documents, in %2$@ of the series’ %3$@ volumes. About %4$@%% of those notes cite the Department of State’s central files, which are the first three types below.

**The volumes with no source notes, one / more:** The other volume has no source notes, so nothing here comes from it. / The other %@ volumes have no source notes, so nothing here comes from them. They include every volume from 1906 or earlier.

<!-- END SOURCE: browser.archives.coverage -->

### 16.3 Administrations

#### The index caption
<!-- Placeholder note: keep `\(membershipSum)` and `\(index.volumeTotals.count)` intact. "Dated to
     each term, never by where a volume was published" is the coverage-not-production rule the
     administration profiles are built on; the double-counting disclosure explains why memberships
     sum past the volume count. -->
<!-- SOURCE: FRUSExplorer/Browser/AdministrationIndexView.swift | lines: 227–230 | keys: browser.administrations.coverage.one, browser.administrations.coverage.many -->

**One:** Volumes filed by the administration their documents cover — dated to each term, never by where a volume was published. A volume spanning two administrations appears under both: memberships sum to %2$@ across %1$@ volume.

**More:** Volumes filed by the administration their documents cover — dated to each term, never by where a volume was published. A volume spanning two administrations appears under both: memberships sum to %2$@ across %1$@ volumes.

<!-- END SOURCE: browser.administrations.coverage.one/.many -->

#### The drill-in caption
<!-- Placeholder note: keep `%1$@` (the volume count, "103 volumes" or "1 volume"), `%2$@` (the
     president) and `%3$@` (the term's years) intact. #1756: re-keyed from
     browser.administrations.drill.caption when the rows were put in the order of the documents
     they print; "largest share first" sat above a share of each volume, which the order does not follow. -->
<!-- SOURCE: FRUSExplorer/Browser/AdministrationIndexView.swift | lines: 148–149 | key: browser.administrations.drill.caption.v2 %@ %@ %@ -->

%1$@ with documents covering the %2$@ administration (%3$@), most documents first. Membership: any dated document. A volume spanning two administrations appears under both.

<!-- END SOURCE: browser.administrations.drill.caption.v2 %@ %@ %@ -->

### 16.4 Subjects

#### The subject data's caption, on every subject surface (#1905)
<!-- One text under one key, which the app joins to each subject surface's own sentence where that
     surface's old account of the data stood: before it on the Research rail (§18.10) and in Search's
     two subject footers (§7.3); after it in the coverage statement below, on a subject's sheet and
     under its archival profile (§18.7); alone in the facet panel's Subjects section (§18.1). It
     goes too where subjects showed with no account: alone under a volume's Top subjects, and after
     the person sheet's volume-level note (§18.8), on the owner's later word. The owner set the
     text on 2026-11-15 (the plan of record's decision 135): it credits the Office of the
     Historian and does not imply that the Office has reviewed the data or approved its editorial
     accuracy. "So some are wrong" is a clause the feature owes the reader and must survive editing. -->
<!-- SOURCE: FRUSExplorer/Browser/VolumeSubjectProfilesStore.swift | SubjectDataCaption.text | lines: 78–79 | key: subjects.caption -->

Experimental subject data from the Office of the Historian, not published on history.state.gov. Subjects are matched to documents by name in the text; they are not editorial headings from the FRUS publication process, so some are wrong.

<!-- END SOURCE: subjects.caption -->

#### The coverage statement
<!-- The count of subjects first (decision 135), then the disclosure that counts describe the volumes the
     subject data was made from, and not one published since (L205), while search reaches only this device's
     index. The app shows the caption after it. -->
<!-- SOURCE: FRUSExplorer/Browser/SubjectIndexView.swift | lines: 492–495 | keys: subjects.index.coverage.v3.one, subjects.index.coverage.v3.many -->

**One:** %2$@ across the whole series. Counts describe the %1$@ volume this version of the app was made with, not the volumes you have indexed — a search reaches only what is on this device.

**More:** %2$@ across the whole series. Counts describe the %1$@ volumes this version of the app was made with, not the volumes you have indexed — a search reaches only what is on this device.

<!-- END SOURCE: subjects.index.coverage.v3.one/.many -->

#### The subject-area chip (#1365)
<!-- Shown above the index when it is narrowed to one subject area ("All Cold War subjects" on a
     subject's sheet). Four forms, chosen in code: the first two when every subject in the area is
     listed, the last two when the reader's search hides some of them — before #1365 the chip
     counted the area alone and read "6 topics" over a list of one. Placeholders: `%1$@` (or the
     bare `%@`) is the area's name, `%2$@` the number listed or the area's size, `%3$@` the area's
     size; the numbers arrive already grouped. The "one" forms are for an area of ONE subject, so
     they must keep "1 subject" singular — "0 of 1 subject" is what the third form prints. -->
<!-- SOURCE: FRUSExplorer/Browser/SubjectIndexView.swift | SubjectIndexGrouping.groupFilterCaption | lines: 318–319 | key: subjects.index.groupFilter.all.one %@ -->

Subject area: %@ — 1 subject

<!-- END SOURCE: subjects.index.groupFilter.all.one %@ -->

<!-- SOURCE: FRUSExplorer/Browser/SubjectIndexView.swift | SubjectIndexGrouping.groupFilterCaption | lines: 321–322 | key: subjects.index.groupFilter.all.many %@ %@ -->

Subject area: %1$@ — %2$@ subjects

<!-- END SOURCE: subjects.index.groupFilter.all.many %@ %@ -->

<!-- SOURCE: FRUSExplorer/Browser/SubjectIndexView.swift | SubjectIndexGrouping.groupFilterCaption | lines: 326–327 | key: subjects.index.groupFilter.some.one %@ %@ -->

Subject area: %1$@ — %2$@ of 1 subject

<!-- END SOURCE: subjects.index.groupFilter.some.one %@ %@ -->

<!-- SOURCE: FRUSExplorer/Browser/SubjectIndexView.swift | SubjectIndexGrouping.groupFilterCaption | lines: 329–330 | key: subjects.index.groupFilter.some.many %@ %@ %@ -->

Subject area: %1$@ — %2$@ of %3$@ subjects

<!-- END SOURCE: subjects.index.groupFilter.some.many %@ %@ %@ -->


---

## 17. Browse — when a section's documents cannot be loaded (#1301)

*The three strings of one row on the Browse compilation/chapter screen. Before #1301 a document load
that failed, or that was never started, drew the same spinner as one in flight — for ever, with no
error row and no way to ask again; this row is the terminal state that replaced it. The heading is
worded after `VolumeView`'s structure-error row, which shows no error text at all; the sentence under
it is new in round 2 and replaced the system's own "The operation couldn’t be completed.
(FRUSExplorer.IndexingError error 2.)", which is what a reader saw while the row printed the raw
error. The standing rule for the three: the reader cannot tell a damaged index from a missing table
and does not need to — what they can act on is the button. Do not promise that retrying will work,
and do not name a cause the app has not established. Since row L198 a section’s page in the Mac’s Corpus
Browser has the same row, where it said that the section holds no documents.*

### Could not load this section's documents.
<!-- SOURCE: FRUSExplorer/Browser/CompilationView.swift | lines: 592–593 | key: browser.compilation.loadFailed -->

Could not load this section’s documents.

<!-- END SOURCE: browser.compilation.loadFailed -->

### The sentence under it
<!-- This is shown for every failure the row can reach, including ones carrying no message of their
     own. An error that HAS a reader-facing sentence (the unavailable-index one in §14) keeps its
     own wording instead, so edits here must stand alone rather than continue that one. -->
<!-- SOURCE: FRUSExplorer/Browser/CompilationDocumentsPresentation.swift | lines: 117–118 | key: browser.compilation.loadFailed.detail -->

FRUS Explorer could not read this section from its search index. Retry below; if it keeps failing, index this volume again.

<!-- END SOURCE: browser.compilation.loadFailed.detail -->

### Retry
<!-- A button label on the row above, beside a circular-arrow icon. Keep it a verb the reader can
     act on — it asks for the same section's documents again, and it is the only way out of the
     error row: this screen has no pull-to-refresh. -->
<!-- SOURCE: FRUSExplorer/Browser/CompilationView.swift | lines: 604–605 | key: browser.compilation.loadFailed.retry -->

Retry

<!-- END SOURCE: browser.compilation.loadFailed.retry -->

---

## 18. Prose this file had never carried (build-48 sweep) — the parts about this area

*The section’s introduction is in `README.md`; its other parts are in the other files.*

### 18.1 Search — scope footers, prompts, Meaning mode, facets and collocations

*The Search screen's explanatory text outside the Search Tips (§7.13) and the result-set copy §7 already carries: the filter and project-scope footers, the Meaning-mode prompts and notices, the facet panel's coverage lines, the collocation refusals, and the notice when a saved corpus had to be truncated.*

#### The person filter was cleared — \(…) is no longer in the…
<!-- SOURCE: FRUSExplorer/App/MacSearchViewModel.swift | MacSearchViewModel.refreshPersonRollupBinding | lines: 1609–1610 | key: search.person.filterDropped | same text also in: FRUSExplorer/Search/SearchViewModel.swift -->
<!-- The same key and wording are declared in each file named above; an edit here is applied to all of them. -->

The person filter was cleared — \(before.label ?? "that person") is no longer in the indexed corpus.

<!-- END SOURCE: search.person.filterDropped -->

#### Person row — Also printed as “\(…)”
<!-- SOURCE: FRUSExplorer/Search/SearchFilterView.swift | PrintedSpelling.line | lines: 1757–1758 | key: search.personref.match.printed -->

Also printed as “\(spelling)”

*Under a person’s name in every list that looks people up, where what was typed matches a spelling that a volume prints and not the name: Zhou Enlai’s row reads “Also printed as ‘Chou En-lai’”. The lists are Filters ▸ Person, where their role, years and documents follow; People; the one that Merge with another person… and a scope’s Add Volumes by Person open; and both name fields of Person Analytics.*

<!-- END SOURCE: search.personref.match.printed -->

#### These are \(…) of the \(…) whose names match. Type more…
<!-- SOURCE: FRUSExplorer/Search/SearchFilterView.swift | SearchFilterView.note(on:for:) | lines: 705–706 | key: search.personref.matches.cut -->

These are \(matches.people.count.formatted()) of the \(CountCopy.people(matches.total)) whose names match. Type more of the name to see the others.

*Under the people Filters ▸ Person offers, when it finds more than it lists: “These are 20 of the 102 people whose names match. …” for “Smith”.*

<!-- END SOURCE: search.personref.matches.cut -->

#### No name in your volumes’ lists of persons matches “\(…)”.
<!-- SOURCE: FRUSExplorer/Search/SearchFilterView.swift | SearchFilterView.note(on:for:) | lines: 700–701 | key: search.personref.matches.none -->

No name in your volumes’ lists of persons matches “\(name)”.

*In place of the list, with what was typed. The app moves the period inside the closing quotation mark, so the reader sees “Acheson.” (row L169, your answer 728).*

<!-- END SOURCE: search.personref.matches.none -->

#### People appear here once the app finishes indexing your…
<!-- SOURCE: FRUSExplorer/Search/SearchFilterView.swift | SearchFilterView.findPeople | lines: 654–655 | key: search.personref.matches.notYet -->

People appear here once the app finishes indexing your volumes.

*In place of the list, while the app is still indexing the first volumes.*

<!-- END SOURCE: search.personref.matches.notYet -->

#### Person filter — One of \(…)
<!-- SOURCE: FRUSExplorer/Models/PersonRollupRefresh.swift | PersonFilterBinding.shownName(amongPeople:) | lines: 157–158 | key: search.narrowing.person.oneOf -->

One of \(CountCopy.people(people))

*The chip over the results, the Mac’s token and the line in Filters, for a search saved by 1.0 or 1.1 with one volume’s code for a person, which several people have: “One of 8 people”.*

<!-- END SOURCE: search.narrowing.person.oneOf -->

#### This search was saved with a filter that can’t tell…
<!-- SOURCE: FRUSExplorer/Search/SearchFilterView.swift | SearchFilterView.choiceNote | lines: 692–693 | key: search.personref.choose -->

This search was saved with a filter that can’t tell \(CountCopy.people(vm.peopleToChooseFrom.count)) apart. Choose the one you meant, and the search finds every document that mentions them. The app updates your saved search with your choice.

*Over those people in Filters ▸ Person, the most mentioned first.*

<!-- END SOURCE: search.personref.choose -->

#### The app updated your saved search with the person you chose.…
<!-- SOURCE: FRUSExplorer/Search/SearchFilterView.swift | SearchFilterView.choiceNote | lines: 688–689 | key: search.personref.chosen -->

The app updated your saved search with the person you chose. If you meant someone else, choose them from this list.

*In its place once you have chosen. The same people stay listed, with a check mark by the one you chose.*

<!-- END SOURCE: search.personref.chosen -->

#### Person filter — One person
<!-- SOURCE: FRUSExplorer/Models/PersonRollupRefresh.swift | PersonFilterBinding.shownName(amongPeople:) | lines: 160–161 | key: search.narrowing.person -->

One person

*The same chip, for a filter that keeps no name.*

<!-- END SOURCE: search.narrowing.person -->

#### Front matter left out — No front matter
<!-- SOURCE: FRUSExplorer/Search/SearchViewModel.swift | SearchViewModel.activeNarrowings | lines: 3163–3163 | key: search.narrowing.frontMatter | shared: iOS only -->

No front matter

*A chip in Narrowed by, on iPhone and iPad, while Include front matter is off in Filters. Its ✕ turns front matter back on (row L200, your answer 1088).*

<!-- END SOURCE: search.narrowing.frontMatter -->

#### What a search doesn’t read — No document text, No summaries, No research notes
<!-- SOURCE: FRUSExplorer/Search/SearchViewModel.swift | SearchViewModel.activeNarrowings | lines: 3145–3155 | keys: search.narrowing.documentText, search.narrowing.summaries, search.narrowing.notes | shared: iOS only -->

**With *Include document text* off:** No document text

**With *Include summaries* off:** No summaries

**With *Include research notes* off:** No research notes

*Three chips in Narrowed by, on iPhone and iPad, for a Keywords search. The ✕ on each turns what it names back on (row L218).*

<!-- END SOURCE: search.narrowing.documentText/.summaries/.notes -->

#### A project’s scope — Project history, Project focus
<!-- SOURCE: FRUSExplorer/Search/SearchViewModel.swift | SearchViewModel.projectScopeNarrowing | lines: 3195–3198 | keys: search.narrowing.project.history, search.narrowing.project.focus.onlyNew, search.narrowing.project.focus | shared: iOS only -->

**With *History* chosen:** Project history

**With *Focus* chosen:** Project focus

**With *Focus*, and *Only new to this project* on:** Project focus, only new

*A chip in Narrowed by, on iPhone and iPad, while a project’s scope is chosen in Filters. Its ✕ goes back to the entire corpus (row L218).*

<!-- END SOURCE: search.narrowing.project.history/.focus.onlyNew/.focus -->

#### Tooltip — How to read these results. The concordance covers %@; the…
<!-- SOURCE: FRUSExplorer/App/SearchSheet.swift | MacSearchWindowView.searchToolbar | lines: 1206–1207 | key: search.reading.help %@ | shared: macOS only -->

How to read these results. The concordance covers %@; the others cover the whole retained set.

<!-- END SOURCE: search.reading.help %@ -->

#### Tooltip — Filter by date, subject, volume, or person, or by the…
<!-- SOURCE: FRUSExplorer/App/SearchSheet.swift | MacSearchWindowView.advancedFiltersButton | lines: 1708–1709 | key: search.filter.advanced.help.v2 | shared: macOS only -->

Filter by date, subject, volume, or person, or by the tags and working corpora you’ve made. Changes apply immediately.

*On **Advanced…**, beside the filters over the results. It names what the panel has for every search, and the two that are there once you've made some. The document type is under **+ Filter**, and the panel's Search Scope is there for a keyword search alone.*

<!-- END SOURCE: search.filter.advanced.help.v2 -->

#### + Filter — what it adds, over a search by keywords
<!-- SOURCE: FRUSExplorer/App/SearchFilterTokens.swift | SearchFilterTokens.addHelp(over:) | lines: 278–279 | key: search.token.add.help.v2 | shared: macOS only -->

Add a filter: date, years, volume, person, tags, type, front matter, or subject area

*On **+ Filter**, at the pointer and for VoiceOver, in the menu's own names and order (your answer 1041). A search inside a held list has it too, since the list may hold front matter.*

<!-- END SOURCE: search.token.add.help.v2 -->

#### + Filter — what it adds, over a question to the whole series
<!-- SOURCE: FRUSExplorer/App/SearchFilterTokens.swift | SearchFilterTokens.addHelp(over:) | lines: 276–277 | key: search.token.add.help.meaning | shared: macOS only -->

Add a filter: date, years, volume, person, tags, type, or subject area

*Such a search never finds front matter, so the menu doesn't offer that filter (your answer 1035).*

<!-- END SOURCE: search.token.add.help.meaning -->

#### No filters — what the search covers
<!-- SOURCE: FRUSExplorer/App/SearchFilterTokens.swift | SearchFilterTokens.atRest(over:) | lines: 362–368 | keys: search.token.atRest.none, search.token.atRest.none.meaning, search.token.atRest.none.held | shared: macOS only -->

**A keyword search:** no filters — all types, front matter included, everything indexed

**A question, in Meaning mode:** no filters — documents and editorial notes

**Inside a held list:** no filters

*Beside **+ Filter** in the Search window, while no filter is set. The gray text under it says that a question covers the whole series and never finds front matter, and the row above it names a held list, so neither is repeated here.*

<!-- END SOURCE: search.token.atRest.none, .meaning, .held -->

#### This breakdown stops at \(…) of its \(…) rows.
<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | FacetPanelCopy.stoppedAt(_:locale:) | lines: 987–990 | keys: facets.bound.one, facets.bound.many -->

**One:** This breakdown stops at %2$@ of its %1$@ row.

**More:** This breakdown stops at %2$@ of its %1$@ rows.

<!-- END SOURCE: facets.bound.one/.many -->

#### Subject data covers \(…) of \(…) matches.
<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | FacetPanelCopy.subjectsCoverage(_:locale:) | lines: 1027–1030 | keys: facets.subjects.coverage.one, facets.subjects.coverage.many -->

**One:** Subject data covers %2$@ of %1$@ match.

**More:** Subject data covers %2$@ of %1$@ matches.

<!-- END SOURCE: facets.subjects.coverage.one/.many -->

#### Detected topics from the Office of the Historian, matched…

> ⚠️ **RETIRED — editing this block has no effect.** No line holds it: #1905 put the subject data's one
> caption, `subjects.caption` (§16.4), where this account stood in the facet panel's Subjects section.
> Kept so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSExplorer/Search/FacetPanelView.swift | FacetPanelView.subjectsCaveat | key: facets.subjects.provenance -->

Detected topics from the Office of the Historian, matched by name — not the volumes’ own markup.

<!-- END SOURCE: facets.subjects.provenance -->

#### Ranks the collections behind all %lld volumes these matches…
<!-- SOURCE: FRUSExplorer/Search/FacetPanelView.swift | FacetPanelView.archivalProfileButton | lines: 1335–1338 | keys: facets.provenance.openProfile.detail.one, facets.provenance.openProfile.detail.many -->

**One:** Ranks the collections behind the %@ volume these matches sit in — whole volumes, not the matches themselves.

**More:** Ranks the collections behind all %@ volumes these matches sit in — whole volumes, not the matches themselves.

<!-- END SOURCE: facets.provenance.openProfile.detail.one/.many -->

#### \(…) match no document in your current scope.
<!-- SOURCE: FRUSCoreKit/Search/SearchScreenCopy.swift | ZeroResultCopy.explanation(for:locale:) | lines: 358–359 | key: search.empty.severalEmpty -->

*The terms that matched nothing, each in quotation marks and joined as a list: “formosa” and “zzzq”, or “formosa,” “zzzq,” and “quux” (row 1.1's copy pass, the owner's answer 404). They were joined with commas alone until then, and the commas are inside the marks since row L169 (your answer 738).*

\(SemanticMapPlateScope.quotedList(emptyTerms, locale: locale)) match no document in your current scope.

<!-- END SOURCE: search.empty.severalEmpty -->

#### History limits results to the 1 document you’ve collected…
<!-- SOURCE: FRUSExplorer/Search/SearchFilterView.swift | SearchFilterView.projectScopeFooter | lines: 433–434 | key: search.projectscope.footer.history.one -->

History limits results to the 1 document you’ve collected, annotated, or opened in this project.

<!-- END SOURCE: search.projectscope.footer.history.one -->

#### Filters — Result Preview’s footer

<!-- SOURCE: FRUSExplorer/Search/SearchFilterView.swift | SearchFilterView.resultPreviewSection | lines: 347–348 | key: search.filter.resultPreview.footer | shared: iOS+macOS (single edit point) -->

How many lines of a document’s text each result on this screen shows.

<!-- END SOURCE: search.filter.resultPreview.footer -->

#### Filters and Add Documents — the preview length’s name

<!-- SOURCE: FRUSExplorer/Search/SearchView.swift | SnippetLengthOverridePicker.body | lines: 3527–3527 | key: search.snippet.override.label | shared: iOS+macOS (single edit point) -->

Preview length

<!-- END SOURCE: search.snippet.override.label -->

#### Filters and Add Documents — the preview length’s first choice

<!-- SOURCE: FRUSExplorer/Search/SearchView.swift | SnippetLengthOverridePicker.body | lines: 3529–3530 | key: search.snippet.override.followGlobal | shared: iOS+macOS (single edit point) -->

Same as Settings

<!-- END SOURCE: search.snippet.override.followGlobal -->

#### History limits results to the \(…) documents you’ve…
<!-- SOURCE: FRUSExplorer/Search/SearchFilterView.swift | SearchFilterView.projectScopeFooter | lines: 435–436 | key: search.projectscope.footer.history.other -->

History limits results to the %@ documents you’ve collected, annotated, or opened in this project.

<!-- END SOURCE: search.projectscope.footer.history.other -->

#### Choose History to search only what you’ve engaged, or Focus…
<!-- SOURCE: FRUSExplorer/Search/SearchFilterView.swift | SearchFilterView.projectScopeFooter | lines: 459–460 | key: search.projectscope.footer.off -->

Choose History to search only what you’ve engaged, or Focus to discover across the volumes your project’s subjects define.

<!-- END SOURCE: search.projectscope.footer.off -->

#### Footer — Documents only leaves out editorial notes and…
<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | DocumentTypeFilter.documentsOnlyNote | key: search.doctype.documents.note -->

Documents only leaves out editorial notes and the front matter that a volume’s editors wrote, such as its preface.

*Under the three document types in Filters, in a Keywords search, and for a question that ranks a held list of keyword results. A question to the whole series never finds front matter, so the line isn't there.*

<!-- END SOURCE: search.doctype.documents.note -->

#### Tooltip — Change this filter’s value. Documents only leaves out…
<!-- SOURCE: FRUSExplorer/App/SearchSheet.swift | MacSearchWindowView.editorHelpText(for:) | key: search.token.editor.documentsOnly.help | shared: macOS only -->

Change this filter’s value. Documents only leaves out editorial notes and the front matter that a volume’s editors wrote, such as its preface.

*On the Type filter over the results, while it is Documents only. The three choices in its menu have no tooltips: a Mac shows none on a menu's items.*

<!-- END SOURCE: search.token.editor.documentsOnly.help -->

#### Documents with no date the app can read are left out. One…
<!-- SOURCE: FRUSExplorer/Search/SearchFilterView.swift | SearchFilterView.dateRangeNote | lines: 467–468 | key: search.daterange.help.v2 -->

Documents with no date the app can read are left out. One dated to a span is found when any of its days is in your range. Most editorial notes have a span, often all the years their volume covers.

<!-- END SOURCE: search.daterange.help.v2 -->

#### Counts are how many of your closest matches carry that tag.
<!-- SOURCE: FRUSExplorer/Search/SearchFilterView.swift | SearchFilterView.countFooterText | lines: 775–776 | key: search.usertags.countFooter.meaning -->

Counts are how many of your closest matches carry that tag.

<!-- END SOURCE: search.usertags.countFooter.meaning -->

#### My Volume Scopes — \(…) saved
<!-- SOURCE: FRUSExplorer/Search/SearchFilterView.swift | SearchFilterView.customScopeSection | lines: 916–917 | key: search.scope.custom.saved -->

\(customScopes.count.formatted()) saved

*Beside “My Volume Scopes” in Filters: how many scopes you have saved. Until 1.1.1 it read “5 selected”, with none applied.*

<!-- END SOURCE: search.scope.custom.saved -->

#### Footer — Applying a scope fills the volume picker with its indexed…
<!-- SOURCE: FRUSExplorer/Search/SearchFilterView.swift | SearchFilterView.customScopeSection | lines: 919–920 | key: search.scope.custom.footer -->

Applying a scope fills the volume picker with its indexed members. Manage scopes in Settings.

<!-- END SOURCE: search.scope.custom.footer -->

#### Subseries and volumes combine: results include every…
<!-- SOURCE: FRUSExplorer/Search/SearchFilterView.swift | SearchFilterView.volumeScopeFooter | lines: 1262–1263 | key: search.scope.volume.footer -->

Subseries and volumes combine: results include every document in the chosen subseries plus any individually chosen volumes. Only indexed volumes are listed.

<!-- END SOURCE: search.scope.volume.footer -->

#### Enter keywords to search the volumes you’ve downloaded. (Copy-2a)
<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchMode.initialPrompt | lines: 145–146 | key: search.prompt.v2 -->

*Your answer 266. The pre-search prompt in Keywords mode, on iPhone and iPad; the Mac window has none. It read “Enter keywords to search the FRUS corpus.”, under a key that had no block.*

Enter keywords to search the volumes you’ve downloaded.

<!-- END SOURCE: search.prompt.v2 -->

#### Ask a question to search the FRUS corpus by meaning.

> ⚠️ **RETIRED — editing this block has no effect.** Copy-2a (your answer 266) replaced it with the next block,
> which says a search reads “the volumes you’ve downloaded”, where “the FRUS corpus” claimed the whole series. Kept
> so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchMode.initialPrompt | key: search.prompt.meaning -->

Ask a question to search the FRUS corpus by meaning.

<!-- END SOURCE: search.prompt.meaning -->

#### Ask a question to search by meaning in the volumes you’ve downloaded. (Copy-2a)
<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchMode.initialPrompt | lines: 151–152 | key: search.prompt.meaning.v2 -->

*Your answer 266. Its Keywords twin, `search.prompt.v2`, is the block before the retired one above.*

Ask a question to search by meaning in the volumes you’ve downloaded.

<!-- END SOURCE: search.prompt.meaning.v2 -->

#### Ask a question to search within the selected volumes.
<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchMode.initialPrompt | lines: 154–155 | key: search.prompt.meaning.scoped -->

Ask a question to search within the selected volumes.

<!-- END SOURCE: search.prompt.meaning.scoped -->

#### Ask a question to rank the %@ you are searching within by meaning.
<!-- #1577 lane 1 (2026-10-10): the pre-search prompt in Meaning mode while a working corpus or a
     project's History scope is applied, in place of the two prompts above. iPhone and iPad only;
     the Mac window has no pre-search prompt. The Keywords prompts are unchanged. -->
<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchMode.documentSetPrompt | lines: 187–188 | key: search.prompt.meaning.withinSet %@ -->

Ask a question to rank the %@ you are searching within by meaning. *(%@ is the set's size with its noun, “1 document” or “212 documents”.)*

<!-- END SOURCE: search.prompt.meaning.withinSet %@ -->

#### Enter keywords to search the %@ you are searching within.
<!-- #1688 (2026-10-19), decision 66: the pre-search prompt in Keywords mode while a working corpus or a
     project's History scope is applied, where it read "Enter keywords to search the FRUS corpus." (or
     "…within the selected volumes."). iPhone and iPad only; the Mac window has no pre-search prompt. -->
<!-- SOURCE: FRUSExplorer/Search/SearchModels.swift | SearchMode.documentSetPrompt | key: search.prompt.withinSet %@ -->

Enter keywords to search the %@ you are searching within. *(%@ is the set's size with its noun, “1 document” or “212 documents”.)*

<!-- END SOURCE: search.prompt.withinSet %@ -->

#### The app couldn’t rank %1$@ in %2$@…
<!-- #1527 (2026-09-30): two texts, your option (a), by the same rule as the empty state's pair
     above. In each, %1$@ is the count of possible matches with its noun and %2$@ the volumes'
     ("1 possible match", "1 volume"), from the forms below; the first was "%lld … %lld" until review
     round 1 (2026-09-30), which read "1 possible matches in 1 volumes". -->
<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticUnscoredCopy.unscored | lines: 341–342 | key: search.semantic.results.unscored.v2 %@ %@ -->

The app couldn’t rank %1$@ in %2$@ yet; their match files are downloading.

<!-- END SOURCE: search.semantic.results.unscored.v2 %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticUnscoredCopy.unscored | lines: 346–347 | key: search.semantic.results.unscored.notFetching %@ %@ -->

The app couldn’t rank %1$@ in %2$@. Download Match Files for Every Volume in Settings fetches their match files.

<!-- END SOURCE: search.semantic.results.unscored.notFetching %@ %@ -->

<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticUnscoredCopy.unscored | key: search.semantic.possibleMatches.one -->

%@ possible match

<!-- END SOURCE: search.semantic.possibleMatches.one -->

<!-- SOURCE: FRUSCoreKit/Search/SemanticSearchCopy.swift | SemanticUnscoredCopy.unscored | key: search.semantic.possibleMatches.many -->

%@ possible matches

<!-- END SOURCE: search.semantic.possibleMatches.many -->

#### The model could not be downloaded. You can try again from…
<!-- SOURCE: FRUSExplorer/Search/SemanticSearchSharedViews.swift | SemanticModelOfferCard.downloadModel | lines: 195–196 | key: search.semantic.downloadFailed -->

The model could not be downloaded. You can try again from the button above, or from Settings.

<!-- END SOURCE: search.semantic.downloadFailed -->

### 18.7 Browse — axes, All Volumes, scopes, corpora, clusters and subjects

*Coverage captions and empty states on the Browse axes that §16 does not carry, and the Browse root's tile tooltips.*

#### You can browse this volume’s contents now. Re-index it to…
<!-- SOURCE: FRUSExplorer/App/MacCorpusBrowserWindow.swift | CorpusVolumeDetailView.indexStatusBanner | lines: 2317–2318 | key: corpus.volume.indexInterrupted.detail | shared: macOS only -->

You can browse this volume’s contents now. Re-index it to restore full search coverage and document text.

<!-- END SOURCE: corpus.volume.indexInterrupted.detail -->

#### You can browse this volume’s contents now. Index it to…
<!-- SOURCE: FRUSExplorer/App/MacCorpusBrowserWindow.swift | CorpusVolumeDetailView.indexStatusBanner | lines: 2319–2320 | key: corpus.volume.indexRequired.detail | shared: macOS only -->

You can browse this volume’s contents now. Index it to search inside it and open its documents.

<!-- END SOURCE: corpus.volume.indexRequired.detail -->

#### A volume’s Persons, before the volume is indexed — iPhone and iPad

*Under *Not Indexed Yet*, over **Index Now**. The page said that the volume has no list of persons.*

<!-- SOURCE: FRUSExplorer/Browser/CompilationDocumentsPresentation.swift | SectionNeedsIndex.detail | lines: 398–399 | key: browser.compilation.indexRequired.persons | shared: iOS only -->

This volume has a list of persons. Index the volume to see it here.

<!-- END SOURCE: browser.compilation.indexRequired.persons -->

#### A volume’s Sources, before the volume is indexed — iPhone and iPad

<!-- SOURCE: FRUSExplorer/Browser/CompilationDocumentsPresentation.swift | SectionNeedsIndex.detail | lines: 401–402 | key: browser.compilation.indexRequired.sources | shared: iOS only -->

This volume lists its sources. Index the volume to see them here.

<!-- END SOURCE: browser.compilation.indexRequired.sources -->

#### A volume’s Persons, before the volume is indexed — Mac

*The button is at the top of the volume’s own page.*

<!-- SOURCE: FRUSExplorer/Browser/CompilationDocumentsPresentation.swift | SectionNeedsIndex.macDetail | lines: 413–414 | key: corpus.section.needsIndex.persons | shared: macOS only -->

This volume has a list of persons. Index the volume from its page to see it here.

<!-- END SOURCE: corpus.section.needsIndex.persons -->

#### A volume’s Sources, before the volume is indexed — Mac

<!-- SOURCE: FRUSExplorer/Browser/CompilationDocumentsPresentation.swift | SectionNeedsIndex.macDetail | lines: 416–417 | key: corpus.section.needsIndex.sources | shared: macOS only -->

This volume lists its sources. Index the volume from its page to see them here.

<!-- END SOURCE: corpus.section.needsIndex.sources -->

#### Indexing will begin automatically when the download completes.
<!-- SOURCE: FRUSExplorer/App/MacCorpusBrowserWindow.swift | CorpusVolumeDownloadingView.body | lines: 1726–1726 | key: corpus.volume.downloading | shared: macOS only -->

Downloading…

<!-- END SOURCE: corpus.volume.downloading -->

<!-- SOURCE: FRUSExplorer/App/MacCorpusBrowserWindow.swift | CorpusVolumeDownloadingView.body | lines: 1729–1730 | key: corpus.volume.downloading.detail | shared: macOS only -->

Indexing will begin automatically when the download completes.

<!-- END SOURCE: corpus.volume.downloading.detail -->

<!-- SOURCE: FRUSExplorer/App/MacCorpusBrowserWindow.swift | CorpusVolumeDetailView.body | lines: 2072–2072 | key: corpus.volume.loadingContents | shared: macOS only -->

Loading contents…

<!-- END SOURCE: corpus.volume.loadingContents -->

#### Over the list of collections — what a row counts
<!-- SOURCE: FRUSExplorer/Browser/ArchivesArrangement.swift | ArchivesArrangement.collectionCaption | lines: 478–479 | key: browser.archives.collections.counts -->

Each row counts the volumes that cite the collection and the documents whose source notes name it. Where a row counts volumes alone, the app found the collection in those volumes’ lists of sources, and matched no document to it.

<!-- END SOURCE: browser.archives.collections.counts -->

#### After it, where the list is grouped by record group
<!-- SOURCE: FRUSExplorer/Browser/ArchivesArrangement.swift | ArchivesArrangement.collectionCaption | lines: 481–482 | key: browser.archives.collections.noRecordGroup -->

The National Archives divides its records into record groups. Collections whose citations name no record group, nearly all of the presidential libraries’ among them, are together at the end.

<!-- END SOURCE: browser.archives.collections.noRecordGroup -->

#### A type’s page — over its volumes
<!-- SOURCE: FRUSExplorer/Browser/ArchivesBrowseView.swift | ArchivesAxis.spec | lines: 191–194 | keys: browser.archives.drill.caption.one, browser.archives.drill.caption.many -->

**One:** Source notes in %@ volume cite this type of source. The percentage is the share of the volume’s source notes that cite this type.

**More:** Source notes in %@ volumes cite this type of source. The volume with the most documents comes first. Each percentage is the share of a volume’s source notes that cite this type.

<!-- END SOURCE: browser.archives.drill.caption.one/.many -->

#### A volume’s count and share in a drill list (#1643)

*Added by #1643. Beside each volume in the list a provenance type or a central-file class opens: the volume’s documents from that door, and their share of its own sourced documents — “12 docs · 40%”. It read “1 docs · 3%” for a volume with one. `%1$@` is the count with its noun, “1 doc” or “1,204 docs”, the app’s shared short count; `%2$@` is the share. A volume with no sourced-document count shows the count alone. A share under 1% is written “1 doc · under 1%”, in Archival Analytics’ words, since row L175 (your answer 820). Keep `%%`, which prints one percent sign.*

<!-- SOURCE: FRUSExplorer/Browser/ArchivesBrowseView.swift | ArchivesAxis.volumeAccessory | lines: 161–162 | key: browser.archives.accessory.share %@ %@ | shared: iOS+macOS (single edit point) -->

%1$@ · %2$@%%

<!-- END SOURCE: browser.archives.accessory.share %@ %@ -->

#### Over the list of classes — its first paragraph
<!-- SOURCE: FRUSExplorer/Browser/ArchivesClassAxis.swift | ArchivesClassAxis.caption | lines: 342–343 | key: browser.archives.classes.caption | shared: iOS+macOS (single edit point) -->

These are the classes of the Department of State’s central files that FRUS’s source notes cite. The meanings shown are from the Department’s filing manuals. A class can mean different things in different filing periods, so each period has its own section.

<!-- END SOURCE: browser.archives.classes.caption -->

#### Over the list of classes — its second paragraph

<!-- SOURCE: FRUSExplorer/Browser/ArchivesClassAxis.swift | ArchivesClassAxis.caption | lines: 344–345 | key: browser.archives.classes.placement | shared: iOS+macOS (single edit point) -->

The app puts a volume in the section for the years it covers. One that runs to 1963, when the Department changed systems, can be in two.

<!-- END SOURCE: browser.archives.classes.placement -->

#### After it — the documents that no section lists

*`%1$@` is the documents and `%2$@` the volumes, each with its noun: “14,947 documents”, “44 volumes”. The app counts both, and leaves the sentence out when there is nothing to count.*

<!-- SOURCE: FRUSExplorer/Browser/ArchivesClassAxis.swift | ArchivesClassAxis.caption | lines: 347–348 | key: browser.archives.classes.unlisted %@ %@ | shared: iOS+macOS (single edit point) -->

Not listed: %1$@ in %2$@ whose years don’t fit inside one period.

<!-- END SOURCE: browser.archives.classes.unlisted %@ %@ -->

#### Over the list of collections in Browse
<!-- SOURCE: FRUSExplorer/Browser/ArchivesBrowseView.swift | ArchivesIndexView.collectionsLens | lines: 609–610 | key: browser.archives.collections.ceiling %@ | shared: iOS+macOS (single edit point) -->

About %@%% of FRUS’s source notes name a collection, and their documents are counted here. Most of the rest cite the Department of State’s central files by number. Look for those under Classes.

<!-- END SOURCE: browser.archives.collections.ceiling %@ -->

#### A class’s page — over its volumes
<!-- SOURCE: FRUSExplorer/Browser/ArchivesClassAxis.swift | ArchivesClassAxis.spec | lines: 401–404 | keys: browser.archives.class.caption.one, browser.archives.class.caption.many | shared: iOS+macOS (single edit point) -->

**One:** Under %2$@, %1$@ volume cites this class in its source notes. The percentage is the share of the volume’s source notes that cite the class.

**More:** Under %2$@, %1$@ volumes cite this class in their source notes. The volume with the most documents comes first. Each percentage is the share of a volume’s source notes that cite the class.

<!-- END SOURCE: browser.archives.class.caption.one/.many -->

#### Archives Unavailable — its one line

<!-- SOURCE: FRUSExplorer/Browser/ArchivesBrowseView.swift | ArchivesIndexView.typesList | lines: 594–595 | key: browser.archives.unavailable.detail | shared: iOS+macOS (single edit point) -->

The app couldn’t read its data on FRUS’s source notes. Quit the app and open it again. If this page still doesn’t load, check for an update to the app.

<!-- END SOURCE: browser.archives.unavailable.detail -->

#### Collection Unavailable — its one line

<!-- SOURCE: FRUSExplorer/Browser/ArchivesBrowseView.swift | BrowseArchivalCollectionLevel.body | lines: 685–686 | key: browser.archives.collection.unavailable.detail | shared: iOS+macOS (single edit point) -->

The app can’t find this collection. Its name may have changed in an update, so look for it under Collections.

<!-- END SOURCE: browser.archives.collection.unavailable.detail -->

#### Administrations Unavailable — its one line

<!-- SOURCE: FRUSExplorer/Browser/AdministrationIndexView.swift | AdministrationIndexView.body | lines: 204–205 | key: browser.administrations.unavailable.detail | shared: iOS+macOS (single edit point) -->

The app couldn’t read its data on presidential administrations. Quit the app and open it again. If this page still doesn’t load, check for an update to the app.

<!-- END SOURCE: browser.administrations.unavailable.detail -->

#### Clusters — the data didn’t load

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapCopy.swift | SemanticMapCopy.clustersUnreadable | lines: 128–129 | key: browser.clusters.missing | shared: iOS+macOS (single edit point) -->

The app couldn’t read its data on semantic clusters. Quit the app and open it again. If this page still doesn’t load, check for an update to the app.

<!-- END SOURCE: browser.clusters.missing -->

#### Footer — a cluster saved, and where a long one stops

*(L176, your answer 831. The second follows the first for a cluster of more than 15,000 documents. The numbers are what was saved and the whole, and the last is a volume, “FRUS, 1933, vol. III.”)*

*Interpolated at runtime — keep every `\(…)` placeholder and every `%lld` / `%@` exactly as written, including the positional numbers.*

<!-- SOURCE: FRUSExplorer/Semantic/Map/SemanticMapCopy.swift | SemanticMapCopy.clusterSaved | lines: 91–96 | keys: browser.clusters.saved, browser.clusters.saved.cutShort %@ %@ %@ | shared: iOS+macOS (single edit point) -->

**Saved:** Saved “\(name)”.

**Cut short:** It has the first %1$@ of the cluster’s %2$@ documents, in order by volume, so it stops in %3$@. A working corpus can hold no more.

<!-- END SOURCE: browser.clusters.saved/.cutShort %@ %@ %@ -->

#### A cluster’s documents — the line over a long list
<!-- SOURCE: FRUSExplorer/Browser/ClustersBrowseView.swift | lines: 692–695 | keys: browser.clusters.paging.one, browser.clusters.paging.many -->

*Interpolated with the cluster’s documents, which choose the form, and the number shown.*

**One:** Showing the first %2$@ of %1$@ document, in volume order.

**More:** Showing the first %2$@ of %1$@ documents, in volume order.

<!-- END SOURCE: browser.clusters.paging.one/.many -->

#### Empty state — A working corpus is a set of documents that stays as you…
<!-- SOURCE: FRUSExplorer/Browser/CorpusBrowseView.swift | CorporaIndexView.body | lines: 308–309 | key: browser.corpora.empty.detail -->

A working corpus is a set of documents that stays as you save it, so you can search inside it later. Run a search, then choose “Save as Working Corpus,” or choose it in the menu of a collection, a tag, or a saved search.

<!-- END SOURCE: browser.corpora.empty.detail -->

#### Footer — A working corpus stays as you saved it, and syncs to your…
<!-- SOURCE: FRUSExplorer/Browser/CorpusBrowseView.swift | CorporaIndexView.body | lines: 318–319 | key: browser.corpora.footer -->

A working corpus stays as you saved it, and syncs to your other devices. “Save as Working Corpus” makes one from a search, a collection, a tag, and more. With Select, you can make a new one from these, which stay as they are.

<!-- END SOURCE: browser.corpora.footer -->

#### Corpus row — The %@ closest matches of a Meaning search
<!-- #1688 (2026-10-19), decision 65: the line under a working corpus saved from a Meaning search, in Browse's
     corpus list and Project Home's corpus tiles, and in the method appendix after the corpus's name, where it read
     "The capture stopped short of every match" in amber. Drawn in grey, as the line for a corpus whose
     completeness was not recorded is. -->
<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusResolver.swift | CorpusCaptureTruncation.line | key: browser.corpora.meaning %@ -->

The %@ closest matches of a Meaning search *(%@ is the corpus's own document count.)*

<!-- END SOURCE: browser.corpora.meaning %@ -->

#### Corpus row — The closest match of a Meaning search
<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusResolver.swift | CorpusCaptureTruncation.line | key: browser.corpora.meaning.one -->

*The same, for a corpus of one document.*

The closest match of a Meaning search

<!-- END SOURCE: browser.corpora.meaning.one -->

#### Corpus row — Made from a capture that stopped short of every match (L94)
<!-- L94 (D7 of the Mac sitting of 2026-12-03), new: the line under a corpus made from others (combined, the documents in common, one subtracted from another, or a part chosen by hand) where one it was made from was cut short at its capture, in Browse's corpus list and Project Home's tiles, and in the method appendix after the corpus's name. In amber. The sitting read "The capture stopped short of every match" under a combination, which has no capture of its own. -->
<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusResolver.swift | CorpusCaptureTruncation.line | lines: 314–315 | key: browser.corpora.derived.truncated -->

Made from a truncated capture of a set of results that was too large to hold

<!-- END SOURCE: browser.corpora.derived.truncated -->

#### Corpus row — Made from a capture whose completeness is not recorded (L94)
<!-- L94, new: the same, where one it was made from was captured before the app recorded whether a capture was whole. In grey, as "Capture completeness not recorded" is. -->
<!-- SOURCE: FRUSCoreKit/Models/WorkingCorpusResolver.swift | CorpusCaptureTruncation.line | lines: 329–330 | key: browser.corpora.derived.unrecorded -->

Made from a capture whose completeness is not recorded

<!-- END SOURCE: browser.corpora.derived.unrecorded -->

#### Tooltip — Browse an alphabetical index of all people mentioned across…
<!-- SOURCE: FRUSExplorer/Browser/CorpusView.swift | CorpusView.crossVolumeIndicesSection | lines: 349–350 | key: browser.corpus.people.help -->

Browse an alphabetical index of all people mentioned across your indexed volumes — tap a name to search for every document where they appear

<!-- END SOURCE: browser.corpus.people.help -->

#### Corpus — the search field’s prompt
<!-- SOURCE: FRUSExplorer/Browser/CorpusView.swift | lines: 242–245 | keys: browser.corpus.search.prompt.one, browser.corpus.search.prompt.many -->

**One:** Search %@ volume by title or number

**More:** Search %@ volumes by title or number

<!-- END SOURCE: browser.corpus.search.prompt.one/.many -->

#### Tooltip — Browse an index of the subjects across the whole series…
<!-- SOURCE: FRUSExplorer/Browser/CorpusView.swift | CorpusView.crossVolumeIndicesSection | lines: 380–381 | key: browser.corpus.subjects.help -->

Browse an index of the subjects across the whole series — including volumes you have not downloaded. Tap one to see its reach and find documents on it

<!-- END SOURCE: browser.corpus.subjects.help -->

#### Tooltip — One catalog of every volume — search it, or arrange it by…
<!-- SOURCE: FRUSExplorer/Browser/CorpusView.swift | CorpusView.browseBySection | lines: 434–435 | key: browser.corpus.tile.catalogue.help -->

One catalog of every volume: search it, or arrange it by title, publication year, era, or length.

<!-- END SOURCE: browser.corpus.tile.catalogue.help -->

#### Tooltip — the Archives tile
<!-- SOURCE: FRUSExplorer/Browser/CorpusView.swift | CorpusView.browseBySection | lines: 508–509 | key: browser.corpus.tile.archives.help -->

Volumes filed by the type of source their documents cite, and the archival collections and central-file classes that FRUS drew on

<!-- END SOURCE: browser.corpus.tile.archives.help -->

#### Tooltip — a type in the list of types

<!-- SOURCE: FRUSExplorer/Browser/ArchivesBrowseView.swift | ArchivesIndexView.typesList | lines: 576–577 | key: browser.archives.door.help | shared: iOS+macOS (single edit point) -->

Show the volumes whose source notes cite this type of source

<!-- END SOURCE: browser.archives.door.help -->

#### Tooltip — Documents grouped by the language they share, computed from…
<!-- SOURCE: FRUSExplorer/Browser/CorpusView.swift | CorpusView.browseBySection | lines: 525–526 | key: browser.corpus.tile.clusters.help -->

Documents grouped by the language they share, computed from the text — labels are sampled terms, not subject headings

<!-- END SOURCE: browser.corpus.tile.clusters.help -->

#### Tooltip — Sets of documents you’ve saved, so you can search inside…
<!-- SOURCE: FRUSExplorer/Browser/CorpusView.swift | CorpusView.yourSetsSection | lines: 604–605 | key: browser.corpus.corpora.help -->

Sets of documents you’ve saved, so you can search inside them. Browse each one’s documents, grouped by volume.

<!-- END SOURCE: browser.corpus.corpora.help -->

#### Empty state — A scope is a set of volumes you assemble yourself. Create…
<!-- SOURCE: FRUSExplorer/Browser/ScopeBrowseView.swift | ScopeIndexView.body | lines: 405–406 | key: browser.scopes.empty.detail -->

A scope is a set of volumes you assemble yourself. Create one here, or use “Save as Scope” on any axis’s volume list.

<!-- END SOURCE: browser.scopes.empty.detail -->

#### A scope’s volumes — the caption
<!-- SOURCE: FRUSExplorer/Browser/ScopeBrowseView.swift | lines: 282–285 | keys: browser.scopes.drill.caption.one, browser.scopes.drill.caption.many -->

**One:** %@ volume in this scope, by volume number.

**More:** %@ volumes in this scope, by volume number.

<!-- END SOURCE: browser.scopes.drill.caption.one/.many -->

#### Volume sets you assemble yourself, most recently edited…
<!-- SOURCE: FRUSExplorer/Browser/ScopeBrowseView.swift | ScopeIndexView.body | lines: 411–412 | key: browser.scopes.coverage -->

Volume sets you assemble yourself, most recently edited first. Scopes also narrow Search, analytics, and word clouds — and sync via iCloud.

<!-- END SOURCE: browser.scopes.coverage -->

#### Row caption — %@ · edited %@ (Copy-2a)
<!-- SOURCE: FRUSExplorer/Browser/ScopeBrowseView.swift | ScopeAxis.rowCaption(volumes:lastModified:) | lines: 91–92 | key: browser.scopes.row.caption.v2 -->

*Your answer 259: a scope of one volume read “1 volumes · edited …”. The first %@ is the scope's count with its noun, “1 volume” or “12 volumes”, and the second the day it was last edited, “Dec 6, 2026”. With no edit recorded, the row shows the count alone; an empty scope reads “No volumes yet”.*

%@ · edited %@

<!-- END SOURCE: browser.scopes.row.caption.v2 -->

#### Empty state — The subject index did not load, so subjects cannot be…
<!-- SOURCE: FRUSExplorer/Browser/SubjectIndexView.swift | SubjectIndexView.unavailableSection | lines: 532–533 | key: subjects.index.unavailable.message -->

The subject index did not load, so subjects cannot be browsed. Everything else in the app is unaffected.

<!-- END SOURCE: subjects.index.unavailable.message -->

#### Footer — The first three figures describe the whole series…
<!-- The app shows the subject data's caption (`subjects.caption`, §16.4) after this sentence, where the old account stood (#1905). -->
<!-- SOURCE: FRUSExplorer/Browser/SubjectIndexView.swift | SubjectDetailSheet.body | lines: 635–636 | key: subjects.detail.footer -->

The first three figures describe the whole series, including volumes you have not downloaded. Only the last one is what a search here can return.

<!-- END SOURCE: subjects.detail.footer -->

#### Tooltip — Filter volumes by research topic — select one or more tags…
<!-- SOURCE: FRUSExplorer/Browser/SubseriesView.swift | SubseriesTagFilterBar.addButton | lines: 404–405 | key: browser.filter.addTag.help -->

Filter volumes by research topic — select one or more tags to narrow the list to volumes covering those themes

<!-- END SOURCE: browser.filter.addTag.help -->

#### \(…) volumes. Publication year is the print year. Document…
<!-- SOURCE: FRUSExplorer/Browser/VolumeCatalogueView.swift | VolumeCatalogueView.controlSection | lines: 409–412 | keys: browser.catalogue.coverage.one, browser.catalogue.coverage.many -->

**One:** %@ volume. Publication year is the print year. Document counts are FRUS document divs from the bundled index; Search over the same volume can return more rows.

**More:** %@ volumes. Publication year is the print year. Document counts are FRUS document divs from the bundled index; Search over the same volume can return more rows.

<!-- END SOURCE: browser.catalogue.coverage.one/.many -->

#### Tooltip — Archival Neighbors beside a source, where the count is 0
<!-- SOURCE: FRUSExplorer/Browser/VolumeSourcesView.swift | VolumeSourcesView.sourceNodeRow | lines: 458–459 | key: browser.sources.archivalNeighbors.zero.help -->

No document in your indexed volumes cites this source as it’s listed here. The list also tries any other names the app knows for it.

<!-- END SOURCE: browser.sources.archivalNeighbors.zero.help -->

#### Listed in 131 volumes — what VoiceOver adds to the button

<!-- SOURCE: FRUSExplorer/Browser/VolumeSourcesView.swift | VolumeSourcesView.sourceNodeRow | lines: 532–533 | key: browser.sources.crossVolume.hint | shared: iOS+macOS (single edit point) -->

Shows the volumes whose Sources have this heading

<!-- END SOURCE: browser.sources.crossVolume.hint -->

#### The Mac’s window of volumes with one heading — with no heading chosen

<!-- SOURCE: FRUSExplorer/App/FRUSExplorerApp.swift | FRUSExplorerApp | lines: 1508–1509 | key: browser.sources.crossVolume.window.empty.detail | shared: iOS+macOS (single edit point) -->

To list volumes here, open a volume’s Sources. Under a heading, choose the button that says how many volumes list it.

<!-- END SOURCE: browser.sources.crossVolume.window.empty.detail -->

#### No subjects for this volume yet. The Office of the Historian’s…
<!-- SOURCE: FRUSExplorer/Browser/VolumeSubjectsView.swift | VolumeSubjectsChips.body | lines: 81–82 | key: browser.volume.subjects.none -->

No subjects for this volume yet. The Office of the Historian’s experimental subject data, not published on history.state.gov, does not cover it.

<!-- END SOURCE: browser.volume.subjects.none -->

#### Ranks the collections and file series the %lld volumes…
<!-- The app shows the subject data's caption (`subjects.caption`, §16.4) after this sentence, where the old account stood (#1905). -->
<!-- SOURCE: FRUSExplorer/Browser/VolumeSubjectsView.swift | VolumeSubjectVolumesSheet.archivalProfileSection | lines: 357–360 | keys: browser.volume.subjectVolumes.archival.footer.one, browser.volume.subjectVolumes.archival.footer.many -->

**One:** Ranks the collections and file series the %@ volume covering this subject draws on. The scope is whole volumes, not the documents about this subject inside them.

**More:** Ranks the collections and file series the %@ volumes covering this subject draw on. The scope is whole volumes, not the documents about this subject inside them.

<!-- END SOURCE: browser.volume.subjectVolumes.archival.footer.one/.many -->

#### Footer — Shows this subject’s reach across the whole series, and finds…
<!-- SOURCE: FRUSExplorer/Browser/VolumeSubjectsView.swift | VolumeSubjectVolumesSheet.subjectExplorerSection | lines: 382–383 | key: browser.volume.subjectVolumes.explore.footer -->

Shows this subject’s reach across the whole series, and finds the documents on it that you have indexed.

<!-- END SOURCE: browser.volume.subjectVolumes.explore.footer -->

### 18.8 Browse — people and editors

*The Editors axis, the person index and a person's detail page (merge, mentions, subjects), the corrections list, and a volume's front-matter persons list.*

#### \(…) naming \(…) as a volume editor, in publication order…
<!-- SOURCE: FRUSExplorer/Browser/EditorIndexView.swift | EditorIndexGrouping.spec | lines: 326–327 | key: browser.editors.drill.caption.v2 -->

\(CountCopy.volumes(row.volumeIds.count)) naming \(row.name) as a volume editor, in publication order. Editor credits are shown as printed on each title page.

*The first interpolation is the count and its noun — “1 volume”, “12 volumes” (#1374).*

<!-- END SOURCE: browser.editors.drill.caption.v2 -->

#### Volume editors as named on each title page. \(…) of \(…)…
<!-- SOURCE: FRUSExplorer/Browser/EditorIndexView.swift | EditorIndexView.coverageCaption | lines: 421–429 | keys: browser.editors.coverage.one, browser.editors.coverage.many, browser.editors.coverage.none.one, browser.editors.coverage.none.many -->

**One:** Volume editors as named on each title page. %1$@ of %2$@ names editors — %3$@ General editors are credited on the volume page, not indexed here.

**More:** Volume editors as named on each title page. %1$@ of %2$@ name editors — %3$@ General editors are credited on the volume page, not indexed here.

**The volumes that name none (`%3$@`), one / more:** %@ early volume carries none, so this index cannot reach it. / %@ early volumes carry none, so this index cannot reach them.

<!-- END SOURCE: browser.editors.coverage -->

#### This volume’s editors did not publish a list of persons.…
<!-- SOURCE: FRUSExplorer/Browser/FrontMatterPersonsView.swift | FrontMatterPersonsView.body | lines: 111–112 | key: browser.persons.empty.noEditorList -->

This volume’s editors did not publish a list of persons. Roughly half the corpus has none — they are most common from 1940 onward.

<!-- END SOURCE: browser.persons.empty.noEditorList -->

#### Empty state — Merges and separations you make in the People browser…
<!-- SOURCE: FRUSExplorer/Browser/PersonCorrectionsView.swift | PersonCorrectionsSheet.content | lines: 298–299 | key: people.corrections.empty.detail -->

Merges and separations you make in the People browser appear here, where you can undo them.

<!-- END SOURCE: people.corrections.empty.detail -->

#### \(…)–\(…)
<!-- SOURCE: FRUSCoreKit/Models/POCOMIndex.swift | PersonLifespan.text | lines: 400–401 | key: people.detail.lifespan -->

\(born, format: plain)–\(died, format: plain)

<!-- END SOURCE: people.detail.lifespan -->

#### Born \(…)
<!-- SOURCE: FRUSCoreKit/Models/POCOMIndex.swift | PersonLifespan.text | lines: 403–404 | key: people.detail.lifespan.born -->

Born \(born, format: plain)

<!-- END SOURCE: people.detail.lifespan.born -->

#### Died \(…)
<!-- SOURCE: FRUSCoreKit/Models/POCOMIndex.swift | PersonLifespan.text | lines: 406–407 | key: people.detail.lifespan.died -->

Died \(died, format: plain)

<!-- END SOURCE: people.detail.lifespan.died -->

#### Appointed \(…)
<!-- A post in the person sheet's Career section, under its title, when the register has the date of
     the appointment and neither a start nor an end. The date is as the register writes it, so
     "Appointed 1959-04-28". A post with a start and no end reads "from 1960-07-18" (pocom.from). -->
<!-- SOURCE: FRUSCoreKit/Models/POCOMIndex.swift | POCOMAssignment.dateRangeText | lines: 319–319 | key: pocom.appointed -->

Appointed \(from)

<!-- END SOURCE: pocom.appointed -->

#### Footer — From the Department’s Principal Officers and Chiefs…
<!-- SOURCE: FRUSExplorer/Browser/PersonIndexView.swift | PersonIndexDetailSheet.careerSection | lines: 708–709 | key: people.detail.career.source -->

*Under the person sheet’s Career section, above the source chip. The register keeps one title for a Department post and one name for a country, usually the latest, so some older posts are listed under a title or a name that came later (L173; the owner’s words, answer 777).*

From the Department’s Principal Officers and Chiefs of Mission register. The register lists some older posts under a later title, and some countries under a later name. Check a title in the volumes before you cite it.

<!-- END SOURCE: people.detail.career.source -->

#### until \(…)
<!-- A person's active years when the volume's list names only the year they LEFT a post ("until
     June 5, 1953"). It follows the role after a middle dot in a list row ("Counselor of the Legation
     in Saudi Arabia until June 5, 1953; … · until 1953") and stands alone as the person sheet's
     Active value, so it starts in lower case. A range prints as "1949–1953" and a year the list
     gives as a start as "1953", neither of them a string. -->
<!-- SOURCE: FRUSCoreKit/TEI/FRUSASTNode.swift | PersonEntry.eraText | lines: 800–801 | key: people.era.until -->

until \(end, format: plain)

<!-- END SOURCE: people.era.until -->

#### Volume-level: subjects characteristic of the volumes where…
<!-- The app shows the subject data's caption (`subjects.caption`, §16.4) after this sentence (#1905). -->
<!-- SOURCE: FRUSExplorer/Browser/PersonIndexView.swift | PersonIndexDetailSheet.detailList | lines: 831–832 | key: people.detail.subjects.note -->

Volume-level: subjects characteristic of the volumes where this person is mentioned — not per-document tags.

<!-- END SOURCE: people.detail.subjects.note -->

#### This person has no indexed document mentions to open — they…
<!-- SOURCE: FRUSExplorer/Browser/PersonIndexView.swift | PersonIndexDetailSheet.detailList | lines: 868–869 | key: people.detail.findMentions.noMentions -->

This person has no indexed document mentions to open — they appear only in a volume’s front-matter person list.

<!-- END SOURCE: people.detail.findMentions.noMentions -->

#### Footer — Use this when one person appears under different names and…
<!-- SOURCE: FRUSExplorer/Browser/PersonIndexView.swift | PersonIndexDetailSheet.detailList | lines: 920–921 | key: people.detail.mergeManual.footer -->

Use this when one person appears under different names and the app kept them apart. The change syncs across your devices and can be undone from Corrections.

<!-- END SOURCE: people.detail.mergeManual.footer -->

#### “%1$@” and “%2$@” will become a single identity. Merging is…
<!-- SOURCE: FRUSExplorer/Browser/PersonIndexView.swift | PersonIndexDetailSheet.mergeConfirmMessage | lines: 1162–1163 | key: people.detail.mergeConfirm.message %1$@ %2$@ -->

“%1$@” and “%2$@” will become a single identity. Merging is transitive — if you later merge a third record with either one, all three become one identity. You can undo this from Corrections.

<!-- END SOURCE: people.detail.mergeConfirm.message %1$@ %2$@ -->

#### These records match different entries in the bundled…
<!-- SOURCE: FRUSExplorer/Browser/PersonIndexView.swift | PersonIndexDetailSheet.mergeConfirmMessage | lines: 1166–1167 | key: people.detail.mergeConfirm.authorityWarning -->

These records match different entries in the bundled name-authority data, so they may be distinct. Merge only if you’re sure.

<!-- END SOURCE: people.detail.mergeConfirm.authorityWarning -->

## 19. Browse — a volume page's Editors’ Annotations (the editors' annotations design, 2026-11-06)

The section on every volume's page, on iPhone and iPad below the volume's details and on the Mac below Top subjects, that says what the volume's editors annotated (`Planning/Editors-Annotations-Design-2026-11-06.md`, §5). A `%@` or `%1$@` is where a number or a name goes and must stay; every count and year comes from the bundled file, never from this copy.

### 19.1 The section, its groups, and what a missing layer says

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.row.spoken -->

%1$@: %2$@.

<!-- END SOURCE: browser.volume.annotations.row.spoken -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.absent.spoken -->

Not in this volume: %@.

<!-- END SOURCE: browser.volume.annotations.absent.spoken -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.header -->

Editors’ Annotations

<!-- END SOURCE: browser.volume.annotations.header -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.absent.header -->

Not in this volume (%@)

<!-- END SOURCE: browser.volume.annotations.absent.header -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.absent.people.hint -->

Search the names instead.

<!-- END SOURCE: browser.volume.annotations.absent.people.hint -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.absent.onset -->

Standard in the volumes covering %@ on.

<!-- END SOURCE: browser.volume.annotations.absent.onset -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.group.named -->

Who is named

<!-- END SOURCE: browser.volume.annotations.group.named -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.group.provenance -->

Where it came from

<!-- END SOURCE: browser.volume.annotations.group.provenance -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.group.connects -->

How it connects

<!-- END SOURCE: browser.volume.annotations.group.connects -->

### 19.2 The layers' names

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.people -->

People tagged

<!-- END SOURCE: browser.volume.annotations.people -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.abbreviations -->

Abbreviations explained

<!-- END SOURCE: browser.volume.annotations.abbreviations -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.correspondents -->

Senders and recipients

<!-- END SOURCE: browser.volume.annotations.correspondents -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.subjects -->

Subject lines

<!-- END SOURCE: browser.volume.annotations.subjects -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.participants -->

Meeting participants

<!-- END SOURCE: browser.volume.annotations.participants -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.sourceNotes -->

Source notes

<!-- END SOURCE: browser.volume.annotations.sourceNotes -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.classification -->

Classification markings

<!-- END SOURCE: browser.volume.annotations.classification -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.excisions -->

Redactions marked as not declassified

<!-- END SOURCE: browser.volume.annotations.excisions -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.editorialOmissions -->

Marked editorial omissions

<!-- END SOURCE: browser.volume.annotations.editorialOmissions -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.despatch -->

Despatch numbers

<!-- END SOURCE: browser.volume.annotations.despatch -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.numbered -->

Numbered documents

<!-- END SOURCE: browser.volume.annotations.numbered -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.crossReferences -->

Cross-references

<!-- END SOURCE: browser.volume.annotations.crossReferences -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.referencesToDocuments -->

References to documents

<!-- END SOURCE: browser.volume.annotations.referencesToDocuments -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.editorialNotes -->

Editorial notes

<!-- END SOURCE: browser.volume.annotations.editorialNotes -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.footnotes -->

Footnotes

<!-- END SOURCE: browser.volume.annotations.footnotes -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.marginalNotes -->

Marginal notes

<!-- END SOURCE: browser.volume.annotations.marginalNotes -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.printedAids -->

Front and back matter

<!-- END SOURCE: browser.volume.annotations.printedAids -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.noteOnSources -->

Note on Sources

<!-- END SOURCE: browser.volume.annotations.noteOnSources -->

### 19.3 The counts

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.ofDocuments.one -->

%2$@ of %1$@ document

<!-- END SOURCE: browser.volume.annotations.ofDocuments.one -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.ofDocuments.many -->

%2$@ of %1$@ documents

<!-- END SOURCE: browser.volume.annotations.ofDocuments.many -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.people.listed.one -->

%@ person listed

<!-- END SOURCE: browser.volume.annotations.people.listed.one -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.people.listed.many -->

%@ people listed

<!-- END SOURCE: browser.volume.annotations.people.listed.many -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.terms.listed.one -->

%@ term listed

<!-- END SOURCE: browser.volume.annotations.terms.listed.one -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.terms.listed.many -->

%@ terms listed

<!-- END SOURCE: browser.volume.annotations.terms.listed.many -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.sourceNotes.citations -->

archival citations (“Source: …”)

<!-- END SOURCE: browser.volume.annotations.sourceNotes.citations -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.sourceNotes.fileNumbers -->

file numbers above the heading

<!-- END SOURCE: browser.volume.annotations.sourceNotes.fileNumbers -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.sourceNotes.both -->

archival citations and file numbers

<!-- END SOURCE: browser.volume.annotations.sourceNotes.both -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.excisions.one -->

%@ document with a redaction marked

<!-- END SOURCE: browser.volume.annotations.excisions.one -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.excisions.many -->

%@ documents with redactions marked

<!-- END SOURCE: browser.volume.annotations.excisions.many -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.editorialOmissions.one -->

%@ document with an editorial omission marked

<!-- END SOURCE: browser.volume.annotations.editorialOmissions.one -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.editorialOmissions.many -->

%@ documents with editorial omissions marked

<!-- END SOURCE: browser.volume.annotations.editorialOmissions.many -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.editorialNotes.one -->

%@ editorial note

<!-- END SOURCE: browser.volume.annotations.editorialNotes.one -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.editorialNotes.many -->

%@ editorial notes

<!-- END SOURCE: browser.volume.annotations.editorialNotes.many -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.xrefs.documents.one -->

%@ document cites another in this volume

<!-- END SOURCE: browser.volume.annotations.xrefs.documents.one -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.xrefs.documents.many -->

%@ documents cite others in this volume

<!-- END SOURCE: browser.volume.annotations.xrefs.documents.many -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.xrefs.volumes.one -->

%@ document cites other volumes

<!-- END SOURCE: browser.volume.annotations.xrefs.volumes.one -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.xrefs.volumes.many -->

%@ documents cite other volumes

<!-- END SOURCE: browser.volume.annotations.xrefs.volumes.many -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.xrefs.pages.one -->

%@ document cites printed pages

<!-- END SOURCE: browser.volume.annotations.xrefs.pages.one -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.xrefs.pages.many -->

%@ documents cite printed pages

<!-- END SOURCE: browser.volume.annotations.xrefs.pages.many -->

### 19.4 The names of the front and back matter

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.aid.preface -->

Preface

<!-- END SOURCE: browser.volume.annotations.aid.preface -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.aid.foreword -->

Foreword

<!-- END SOURCE: browser.volume.annotations.aid.foreword -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.aid.introduction -->

Introduction

<!-- END SOURCE: browser.volume.annotations.aid.introduction -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.aid.sources -->

Sources

<!-- END SOURCE: browser.volume.annotations.aid.sources -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.aid.terms -->

Abbreviations

<!-- END SOURCE: browser.volume.annotations.aid.terms -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.aid.persons -->

Persons

<!-- END SOURCE: browser.volume.annotations.aid.persons -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.aid.listOfPapers -->

List of Papers

<!-- END SOURCE: browser.volume.annotations.aid.listOfPapers -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.aid.covertActions -->

Note on U.S. Covert Actions

<!-- END SOURCE: browser.volume.annotations.aid.covertActions -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.aid.pressRelease -->

Press Release

<!-- END SOURCE: browser.volume.annotations.aid.pressRelease -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.aid.volumeSummary -->

Volume Summary

<!-- END SOURCE: browser.volume.annotations.aid.volumeSummary -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.aid.index -->

Index

<!-- END SOURCE: browser.volume.annotations.aid.index -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsPresentation.swift | key: browser.volume.annotations.aid.errata -->

Errata

<!-- END SOURCE: browser.volume.annotations.aid.errata -->

### 19.5 What a folded section's header says it holds (L78)

*A volume's page folds the three sections that describe the volume, Editors’ Annotations, Tags and Top subjects, each under a header that says how much it holds (#2121): on iPhone and iPad after the section's name, and in the Mac's Corpus Browser, which has had Tags too since L180, after the disclosure's title. The first three blocks are the names (Editors’ Annotations' is §19.1's), the rest the counts. A count's `%@` is the number, written by `CountCopy` (“1 layer”, “13 layers”): keep it.*

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsSection.swift | VolumeSectionFolds.tagsTitle | key: browser.volume.tags.header -->

Tags

<!-- END SOURCE: browser.volume.tags.header -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeView.swift | VolumeView.body | key: browser.volume.subjects.header | shared: iOS (the Mac's is corpus.volume.subjects.header, the next block) -->

Top subjects

<!-- END SOURCE: browser.volume.subjects.header -->

<!-- SOURCE: FRUSExplorer/App/MacCorpusBrowserWindow.swift | BoundedSubjectsBlock.body | key: corpus.volume.subjects.header | shared: macOS -->

Top subjects

<!-- END SOURCE: corpus.volume.subjects.header -->

#### The Corpus Browser’s People row — help

<!-- SOURCE: FRUSExplorer/App/MacCorpusBrowserWindow.swift | CorpusBrowserWindowView.body | lines: 282–283 | key: corpus.sidebar.people.help | shared: macOS only -->

Open the People window, with the people named in the volumes you’ve indexed

*On the row under **Browse** in the sidebar, at the pointer and for VoiceOver (your answers 1031 and 1041). It was a button in the toolbar until row L196, whose help read “Browse people mentioned in indexed volumes.”*

<!-- END SOURCE: corpus.sidebar.people.help -->

#### The Corpus Browser’s Subjects row — help

<!-- SOURCE: FRUSExplorer/App/MacCorpusBrowserWindow.swift | CorpusBrowserWindowView.body | lines: 286–287 | key: corpus.sidebar.subjects.help | shared: macOS only -->

Open the Subjects window, with the subjects found across the whole series

*Under the People row. The subjects come with the app, so this one speaks of the whole series and that one of your index.*

<!-- END SOURCE: corpus.sidebar.subjects.help -->

#### The Corpus Browser’s sort button — help, while the newest are first

<!-- SOURCE: FRUSExplorer/App/MacCorpusBrowserWindow.swift | CorpusBrowserWindowView.body | lines: 253–253 | key: corpus.sidebar.sort.oldest.help | shared: macOS only -->

Sort oldest first

<!-- END SOURCE: corpus.sidebar.sort.oldest.help -->

#### The Corpus Browser’s sort button — help, while the oldest are first

<!-- SOURCE: FRUSExplorer/App/MacCorpusBrowserWindow.swift | CorpusBrowserWindowView.body | lines: 254–254 | key: corpus.sidebar.sort.newest.help | shared: macOS only -->

Sort newest first

<!-- END SOURCE: corpus.sidebar.sort.newest.help -->

#### The Corpus Browser’s download filter — help, while it’s off

<!-- SOURCE: FRUSExplorer/App/MacCorpusBrowserWindow.swift | CorpusBrowserWindowView.body | lines: 261–261 | key: corpus.sidebar.filter.downloaded.help | shared: macOS only -->

Show downloaded only

<!-- END SOURCE: corpus.sidebar.filter.downloaded.help -->

#### The Corpus Browser’s download filter — help, while it’s on

<!-- SOURCE: FRUSExplorer/App/MacCorpusBrowserWindow.swift | CorpusBrowserWindowView.body | lines: 260–260 | key: corpus.sidebar.filter.all.help | shared: macOS only -->

Show all subseries

<!-- END SOURCE: corpus.sidebar.filter.all.help -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsSection.swift | VolumeSectionFolds.layers | key: browser.volume.fold.layers.one -->

%@ layer

<!-- END SOURCE: browser.volume.fold.layers.one -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsSection.swift | VolumeSectionFolds.layers | key: browser.volume.fold.layers.many -->

%@ layers

<!-- END SOURCE: browser.volume.fold.layers.many -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsSection.swift | VolumeSectionFolds.tags | key: browser.volume.fold.tags.one -->

%@ tag

<!-- END SOURCE: browser.volume.fold.tags.one -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsSection.swift | VolumeSectionFolds.tags | key: browser.volume.fold.tags.many -->

%@ tags

<!-- END SOURCE: browser.volume.fold.tags.many -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsSection.swift | VolumeSectionFolds.subjects | key: browser.volume.fold.subjects.one -->

%@ subject

<!-- END SOURCE: browser.volume.fold.subjects.one -->

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsSection.swift | VolumeSectionFolds.subjects | key: browser.volume.fold.subjects.many -->

%@ subjects

<!-- END SOURCE: browser.volume.fold.subjects.many -->

## 20. Browse — the Editors’ Annotations axis (the editors' annotations design, lane C, 2026-11-06)

The Browse axis of the same name, on iPhone and iPad a tile in the Browse by grid titled *Annotations* (since 2026-11-10; until then a full-width door below the grid) and on the Mac a sidebar item: each layer with how many volumes carry it and a strip of its eras, and a page for each layer, which a row of a volume's Editors’ Annotations opens too (`Planning/Editors-Annotations-Design-2026-11-06.md`, §6). In §20.3 each layer has three blocks: what the editors did, when a volume counts as carrying it, and what the app does with it; one sentence says that for the five layers nothing in the app reads yet. A `%@` or `%1$@` is where a number, a name or an era goes and must stay; every count and year comes from the bundled file, never from this copy.

### 20.1 The door, the axis and its rows

<!-- SOURCE: FRUSExplorer/Browser/CorpusView.swift | key: browser.corpus.tile.annotations -->

*The door's title: a tile in the Browse by grid on iPhone and iPad, after Editors and before Archives. A grid tile holds one line, so the axis's own name, Editors’ Annotations, is shortened here. VoiceOver reads the tile by the label two blocks down.*

Annotations

<!-- END SOURCE: browser.corpus.tile.annotations -->

> ⚠️ **RETIRED — editing this block has no effect.** No line holds it: on 2026-11-10 the door moved into the
> Browse by grid, whose half-width tiles print a title and no caption, and its caption went with the full
> width. Kept so the wording is not lost; delete it when you next revise this section.

<!-- SOURCE: FRUSExplorer/Browser/CorpusView.swift | key: browser.corpus.tile.annotations.caption -->

What each volume's editors annotated, era by era

<!-- END SOURCE: browser.corpus.tile.annotations.caption -->

<!-- SOURCE: FRUSExplorer/Browser/CorpusView.swift | key: browser.corpus.tile.annotations.a11y -->

Browse by editors’ annotations

<!-- END SOURCE: browser.corpus.tile.annotations.a11y -->

<!-- SOURCE: FRUSExplorer/Browser/CorpusView.swift | key: browser.corpus.tile.annotations.help -->

Volumes categorized by what their editors annotated — people tagged, source notes, classification and more — and the era each practice became standard

<!-- END SOURCE: browser.corpus.tile.annotations.help -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.index.caption -->

What the editors of %@ annotated, layer by layer. A layer that runs through a volume, such as people tagged, counts when it reaches at least half the volume’s documents. Annotation types found here and there, such as an editorial note, count when one document carries them. Each strip shades the eras, earliest first and the late retrospectives last, by the share of their volumes that carry the layer.

<!-- END SOURCE: browser.annotations.index.caption -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.ofVolumes.one -->

%2$@ of %1$@ volume

<!-- END SOURCE: browser.annotations.ofVolumes.one -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.ofVolumes.many -->

%2$@ of %1$@ volumes

<!-- END SOURCE: browser.annotations.ofVolumes.many -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.row.spoken -->

%1$@: %2$@.

<!-- END SOURCE: browser.annotations.row.spoken -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxisViews.swift | key: browser.annotations.row.help -->

What the editors did, when it became standard, and the volumes that carry it

<!-- END SOURCE: browser.annotations.row.help -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.standard.none -->

No era made it standard. It is most common in the volumes covering %@.

<!-- END SOURCE: browser.annotations.standard.none -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.standard.none.retrospective -->

No era made it standard. It is most common in the late retrospective volumes.

<!-- END SOURCE: browser.annotations.standard.none.retrospective -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.standard.redactions -->

Volumes produced after the passage of the 1991 statute include explicit editorial annotation of redactions made during the declassification process.

<!-- END SOURCE: browser.annotations.standard.redactions -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.era.span -->

%1$@–%2$@

<!-- END SOURCE: browser.annotations.era.span -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.era.from -->

%@ on

<!-- END SOURCE: browser.annotations.era.from -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.era.retrospective -->

the late retrospectives

<!-- END SOURCE: browser.annotations.era.retrospective -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.era.retrospective.title -->

Late retrospectives

<!-- END SOURCE: browser.annotations.era.retrospective.title -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.era.retrospective.short -->

Retro.

<!-- END SOURCE: browser.annotations.era.retrospective.short -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.band.spoken -->

%1$@: %2$@

<!-- END SOURCE: browser.annotations.band.spoken -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxisViews.swift | key: browser.annotations.unavailable.title -->

Editors’ Annotations Unavailable

<!-- END SOURCE: browser.annotations.unavailable.title -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxisViews.swift | key: browser.annotations.unavailable.detail -->

The app couldn’t read its data on the editors’ annotations. Quit the app and open it again. If this page still doesn’t load, check for an update to the app.

<!-- END SOURCE: browser.annotations.unavailable.detail -->

### 20.2 A layer's page

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxisViews.swift | key: browser.annotations.category.practice -->

What the editors did

<!-- END SOURCE: browser.annotations.category.practice -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxisViews.swift | key: browser.annotations.category.eras -->

Era by era

<!-- END SOURCE: browser.annotations.category.eras -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxisViews.swift | key: browser.annotations.category.app -->

In the app

<!-- END SOURCE: browser.annotations.category.app -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxisViews.swift | key: browser.annotations.category.volumes -->

Volumes

<!-- END SOURCE: browser.annotations.category.volumes -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.link.people -->

Open People

<!-- END SOURCE: browser.annotations.link.people -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.link.archives -->

Open Archives

<!-- END SOURCE: browser.annotations.link.archives -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.drill.with -->

Volumes with it

<!-- END SOURCE: browser.annotations.drill.with -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.drill.without -->

Volumes without it

<!-- END SOURCE: browser.annotations.drill.without -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.drill.sourceCitation -->

Archival citations (“Source: …”)

<!-- END SOURCE: browser.annotations.drill.sourceCitation -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.drill.sourceFileNumber -->

File numbers above the heading

<!-- END SOURCE: browser.annotations.drill.sourceFileNumber -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxisViews.swift | key: browser.annotations.drill.spoken -->

%1$@: %2$@

<!-- END SOURCE: browser.annotations.drill.spoken -->

### 20.3 Each layer: what the editors did, when a volume counts, and what the app does with it

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.practice.people -->

The editors identified the key people in the volume and included a List of Persons with short summary descriptions of their official roles. These people are tagged as they appear in each document in the volume.

<!-- END SOURCE: browser.annotations.practice.people -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.rule.people -->

A volume counts when at least half its documents link a name to its List of Persons.

<!-- END SOURCE: browser.annotations.rule.people -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.app.people -->

The People browser and Person analytics read these links. Where a volume does not link its names, rely on keyword search instead.

<!-- END SOURCE: browser.annotations.app.people -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.practice.abbreviations -->

The editors identified common abbreviations in the volume and included a List of Abbreviations that explains what they mean.

<!-- END SOURCE: browser.annotations.practice.abbreviations -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.rule.abbreviations -->

A volume counts when at least half its documents link a term to its List of Abbreviations.

<!-- END SOURCE: browser.annotations.rule.abbreviations -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.app.abbreviations -->

The reader opens a linked abbreviation’s meaning.

<!-- END SOURCE: browser.annotations.app.abbreviations -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.practice.correspondents -->

The editors marked who sent each document, and to whom, in its heading.

<!-- END SOURCE: browser.annotations.practice.correspondents -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.rule.correspondents -->

A volume counts when at least half its documents mark a sender or a recipient in the heading.

<!-- END SOURCE: browser.annotations.rule.correspondents -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.practice.subjects -->

Where a memorandum carried a Subject line, the editors printed it with the memorandum.

<!-- END SOURCE: browser.annotations.practice.subjects -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.rule.subjects -->

A volume counts when one of its documents prints a Subject line.

<!-- END SOURCE: browser.annotations.rule.subjects -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.practice.participants -->

Where a memorandum of conversation lists who took part, the editors marked the list.

<!-- END SOURCE: browser.annotations.practice.participants -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.rule.participants -->

A volume counts when one of its documents lists who attended a meeting.

<!-- END SOURCE: browser.annotations.rule.participants -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.practice.sourceNotes -->

A source note says where the editors found a document. It was printed first as a file number above the heading, and later as a note that begins “Source:” with the full archival citation. The earliest volumes print none: a despatch there carries its assigned serial number instead.

<!-- END SOURCE: browser.annotations.practice.sourceNotes -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.rule.sourceNotes -->

A volume counts when at least half its documents carry a source note, of either form.

<!-- END SOURCE: browser.annotations.rule.sourceNotes -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.app.sourceNotes -->

Source Explorer and the Archives axis read them, and a chapter’s list of documents shows the first line of each note.

<!-- END SOURCE: browser.annotations.app.sourceNotes -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.practice.classification -->

The editors printed each document’s security classification, first above the dateline and later in the source note.

<!-- END SOURCE: browser.annotations.practice.classification -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.rule.classification -->

A volume counts when at least half its documents carry a classification marking, as the app reads them.

<!-- END SOURCE: browser.annotations.rule.classification -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.app.classification -->

Search’s results and Source Explorer show a document’s marking.

<!-- END SOURCE: browser.annotations.app.classification -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.practice.excisions -->

The editors mark what declassification review redacted: a gap in the printed text, “[… not declassified]”, or a whole document withheld, listed in its place with its heading, its source note and the number of pages not declassified. From Secretary Kellogg’s 1925 order until the 1991 statute, volumes marked an omission with an ellipsis, whether the editors left the text out or it was not cleared for publication, so declassification redactions cannot be distinguished from editorial omissions. They are not counted here. Volumes published before the 1925 order marked an omission with a row of asterisks, under no written rule and without saying whose cut it was; those are not counted here either.

<!-- END SOURCE: browser.annotations.practice.excisions -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.rule.excisions -->

A volume counts when one of its documents marks a redaction as not declassified: text in it, or the whole document.

<!-- END SOURCE: browser.annotations.rule.excisions -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.practice.editorialOmissions -->

Since Secretary Kellogg’s 1925 order, where the editors left out part of a document as not relevant to the volume, they could say so in brackets and describe what was omitted. Until the 1991 statute an ellipsis could also mark an omission, the editors’ or a redaction, and those are not counted here. Volumes published before the order marked an omission with a row of asterisks, not a bracketed note, and are not counted here.

<!-- END SOURCE: browser.annotations.practice.editorialOmissions -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.rule.editorialOmissions -->

A volume published from 1925 counts when one of its documents says, in brackets, what the editors left out: “[Here follows …]” or “[Omitted here is …]”.

<!-- END SOURCE: browser.annotations.rule.editorialOmissions -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.practice.despatch -->

Older volumes print the number a diplomatic post gave each despatch it sent, “No. 74.”, by which the despatch is found in the archives.

<!-- END SOURCE: browser.annotations.practice.despatch -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.rule.despatch -->

A volume counts when at least a tenth of its documents carry a despatch number.

<!-- END SOURCE: browser.annotations.rule.despatch -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.app.despatch -->

Source Explorer shows a document’s despatch number with its archival series.

<!-- END SOURCE: browser.annotations.app.despatch -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.practice.numbered -->

The editors numbered the documents in print, so that each heading opens with its number: “12. Telegram From …”.

<!-- END SOURCE: browser.annotations.practice.numbered -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.rule.numbered -->

A volume counts when at least half its documents print a document number.

<!-- END SOURCE: browser.annotations.rule.numbered -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.app.numbered -->

Document titles and citations give the number the volume prints.

<!-- END SOURCE: browser.annotations.app.numbered -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.practice.crossReferences -->

The editors’ notes point to other documents in the volume, to other volumes and to printed pages: “See Document 12,” “see p. 123.”

<!-- END SOURCE: browser.annotations.practice.crossReferences -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.rule.crossReferences -->

A volume counts when one of its documents cites another of its documents, another volume or a printed page.

<!-- END SOURCE: browser.annotations.rule.crossReferences -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.app.crossReferences -->

The reader follows each one, and the Cross-Reference graph and Cross-Volume Connections draw them.

<!-- END SOURCE: browser.annotations.app.crossReferences -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.practice.editorialNotes -->

Where no single document tells the story, the editors wrote a note of their own, set between the documents.

<!-- END SOURCE: browser.annotations.practice.editorialNotes -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.rule.editorialNotes -->

A volume counts when it prints an editorial note.

<!-- END SOURCE: browser.annotations.rule.editorialNotes -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.app.editorialNotes -->

Search can limit its results to editorial notes.

<!-- END SOURCE: browser.annotations.app.editorialNotes -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.practice.footnotes -->

The editors’ footnotes usually explain context or reference other documents.

<!-- END SOURCE: browser.annotations.practice.footnotes -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.rule.footnotes -->

A volume counts when at least half its documents carry a footnote.

<!-- END SOURCE: browser.annotations.rule.footnotes -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.app.footnotes -->

The reader shows each footnote with its document.

<!-- END SOURCE: browser.annotations.app.footnotes -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.practice.marginalNotes -->

A few volumes print notes written in a document’s margin, set off from its text.

<!-- END SOURCE: browser.annotations.practice.marginalNotes -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.rule.marginalNotes -->

A volume counts when one of its documents prints a marginal note.

<!-- END SOURCE: browser.annotations.rule.marginalNotes -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.practice.printedAids -->

Besides its documents, a volume prints front and back matter to help you use it: a preface; lists of sources, abbreviations, and persons; and an index.

<!-- END SOURCE: browser.annotations.practice.printedAids -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.rule.printedAids -->

A volume counts when it prints one of the sections listed below.

<!-- END SOURCE: browser.annotations.rule.printedAids -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.app.printedAids -->

A volume’s page lists them under Front Matter and Back Matter, and you can open each one.

<!-- END SOURCE: browser.annotations.app.printedAids -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.app.none -->

The reader shows these as printed. Nothing else in the app reads them yet.

<!-- END SOURCE: browser.annotations.app.none -->

### 20.4 A drill's list

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.drill.with.title -->

With: %@

<!-- END SOURCE: browser.annotations.drill.with.title -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.drill.without.title -->

Without: %@

<!-- END SOURCE: browser.annotations.drill.without.title -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.drill.caption -->

%1$@. %2$@

<!-- END SOURCE: browser.annotations.drill.caption -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.rule.sourceForm -->

A volume counts when at least half its documents carry a source note of this form.

<!-- END SOURCE: browser.annotations.rule.sourceForm -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.rule.aid -->

A volume counts when it prints this section.

<!-- END SOURCE: browser.annotations.rule.aid -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.accessory.notes.one -->

%@ note

<!-- END SOURCE: browser.annotations.accessory.notes.one -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.accessory.notes.many -->

%@ notes

<!-- END SOURCE: browser.annotations.accessory.notes.many -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.note.from -->

You came here from this volume.

<!-- END SOURCE: browser.annotations.note.from -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.note.people.unlinked -->

Prints a List of Persons, but none of its documents links a name to it.

<!-- END SOURCE: browser.annotations.note.people.unlinked -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.note.abbreviations.unlinked -->

Prints a List of Abbreviations, but none of its documents links a term to it.

<!-- END SOURCE: browser.annotations.note.abbreviations.unlinked -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.note.editorialOmissions.before1925 -->

Published before the 1925 order, when the editors marked an omission with a row of asterisks, not a bracketed note.

<!-- END SOURCE: browser.annotations.note.editorialOmissions.before1925 -->

### 20.5 A volume page's rows

<!-- SOURCE: FRUSExplorer/Browser/VolumeAnnotationsSection.swift | key: browser.volume.annotations.row.hint -->

Opens what the editors did, and the volumes that carry it.

<!-- END SOURCE: browser.volume.annotations.row.hint -->

### 20.6 The matrix, and the line the People browser and Person analytics carry

On an iPad's regular width and on the Mac, the axis's strips stack into a matrix whose cells each open an era's volumes; the first two blocks title such a list and name a cell to VoiceOver. The other two are the line the People browser and Person analytics carry, and its link to People tagged's page (the editors' annotations design, lane D).

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.era.drill.title -->

%1$@, %2$@

<!-- END SOURCE: browser.annotations.era.drill.title -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxis.swift | key: browser.annotations.cell.spoken -->

%1$@, %2$@

<!-- END SOURCE: browser.annotations.cell.spoken -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxisViews.swift | key: people.tagging.caption.v2 -->

People are tagged in %@. You’ll find a volume’s people here only if its editors tagged them. For the others, search for the names.

<!-- END SOURCE: people.tagging.caption.v2 -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxisViews.swift | key: people.tagging.link -->

Volumes that tag people

<!-- END SOURCE: people.tagging.link -->

*In place of a list with no one in it, in Browse ▸ People and in Person Analytics, while volumes are being indexed or their people grouped. New with L176, your answer 866.*

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxisViews.swift | StillGatheringPeople | lines: 490–490 | key: people.gathering.title | shared: iOS+macOS (single edit point) -->

Still Gathering People

<!-- END SOURCE: people.gathering.title -->

<!-- SOURCE: FRUSExplorer/Browser/AnnotationsAxisViews.swift | StillGatheringPeople | lines: 492–493 | key: people.gathering.detail | shared: iOS+macOS (single edit point) -->

The app is indexing your volumes. When it has finished, it lists the people in them here.

<!-- END SOURCE: people.gathering.detail -->

## 21. Browse — what a new version brings (L133)

*A row beside Continue reading: at the top of Browse on iPhone and iPad, and in the Mac's main window while no document is open. It shows the note bundled with the app for each version that brings a new volume, or chapters added to a published one (decisions 848 and 849 of the plan of record from 2026-12-12). A volume that the Office publishes after the app was made has a note of its own, on its own day (§24), and so do the chapters it adds to one (§25), whose notes end with the same sentences as the ones here on what your copy needs. On each device, it goes for good once the reader dismisses it there or takes what it offers, and a new reader never sees it. The row joins its two sentences with a space: what the Office published, then what the copy on this device needs. `\(volume)` is the volume's short citation, such as “FRUS, 1981–1988, vol. XVI”, and `\(names)` the chapters' titles as the volume prints them, joined as a list (“Argentina and Venezuela”).*

#### Title — New in FRUS Explorer \(…)
<!-- SOURCE: FRUSExplorer/Browser/WhatsNewRow.swift | WhatsNewCopy.title(version:) | lines: 194–195 | key: browser.whatsNew.title | shared: iOS+macOS -->

*`\(version)` is the version that brought the note, such as “1.1.1”. A reader who skipped a version sees its notes after the newer version's, so the title names it rather than saying “this version”.*

New in FRUS Explorer \(version)

<!-- END SOURCE: browser.whatsNew.title -->

#### What the Office published — one chapter
<!-- SOURCE: FRUSExplorer/Browser/WhatsNewRow.swift | WhatsNewCopy.sentence(for:volume:copy:) | lines: 287–288 | key: browser.whatsNew.chapter.published | shared: iOS+macOS -->

The Office of the Historian has published the \(names) chapter of \(volume).

<!-- END SOURCE: browser.whatsNew.chapter.published -->

#### What the Office published — two chapters or more
<!-- SOURCE: FRUSExplorer/Browser/WhatsNewRow.swift | WhatsNewCopy.sentence(for:volume:copy:) | lines: 289–290 | key: browser.whatsNew.chapters.published | shared: iOS+macOS -->

The Office of the Historian has published the \(names) chapters of \(volume).

<!-- END SOURCE: browser.whatsNew.chapters.published -->

#### After it, where the copy on this device isn't the catalogue's file — one chapter
<!-- The row offers Update beside this sentence. -->
<!-- SOURCE: FRUSExplorer/Browser/WhatsNewRow.swift | WhatsNewCopy.needs(_:isOne:) | lines: 256–257 | key: browser.whatsNew.chapter.update | shared: iOS+macOS -->

Update the volume to read the chapter.

<!-- END SOURCE: browser.whatsNew.chapter.update -->

#### After it, where the copy on this device isn't the catalogue's file — two chapters or more
<!-- SOURCE: FRUSExplorer/Browser/WhatsNewRow.swift | WhatsNewCopy.needs(_:isOne:) | lines: 258–259 | key: browser.whatsNew.chapters.update | shared: iOS+macOS -->

Update the volume to read the chapters.

<!-- END SOURCE: browser.whatsNew.chapters.update -->

#### After it, where the volume isn't on this device — one chapter
<!-- The row offers View Volume beside this sentence: the volume's page, where it downloads. -->
<!-- SOURCE: FRUSExplorer/Browser/WhatsNewRow.swift | WhatsNewCopy.needs(_:isOne:) | lines: 261–262 | key: browser.whatsNew.chapter.download | shared: iOS+macOS -->

Download the volume to read the chapter.

<!-- END SOURCE: browser.whatsNew.chapter.download -->

#### After it, where the volume isn't on this device — two chapters or more
<!-- SOURCE: FRUSExplorer/Browser/WhatsNewRow.swift | WhatsNewCopy.needs(_:isOne:) | lines: 263–264 | key: browser.whatsNew.chapters.download | shared: iOS+macOS -->

Download the volume to read the chapters.

<!-- END SOURCE: browser.whatsNew.chapters.download -->

#### After it, where the copy on this device is the catalogue's file — one chapter
<!-- SOURCE: FRUSExplorer/Browser/WhatsNewRow.swift | WhatsNewCopy.needs(_:isOne:) | lines: 266–267 | key: browser.whatsNew.chapter.current | shared: iOS+macOS -->

Your copy already has the chapter.

<!-- END SOURCE: browser.whatsNew.chapter.current -->

#### After it, where the copy on this device is the catalogue's file — two chapters or more
<!-- SOURCE: FRUSExplorer/Browser/WhatsNewRow.swift | WhatsNewCopy.needs(_:isOne:) | lines: 268–269 | key: browser.whatsNew.chapters.current | shared: iOS+macOS -->

Your copy already has the chapters.

<!-- END SOURCE: browser.whatsNew.chapters.current -->

#### What the Office published — a new volume
<!-- Where the volume is on this device already, this sentence stands alone. -->
<!-- SOURCE: FRUSExplorer/Browser/WhatsNewRow.swift | WhatsNewCopy.sentence(for:volume:copy:) | lines: 293–294 | key: browser.whatsNew.volume.published | shared: iOS+macOS -->

The Office of the Historian has published \(volume).

<!-- END SOURCE: browser.whatsNew.volume.published -->

#### After it, where the new volume isn't on this device
<!-- The note of a volume published since the app was made ends with it too (§24). -->
<!-- SOURCE: FRUSExplorer/Browser/WhatsNewRow.swift | WhatsNewCopy.downloadToRead | lines: 219–219 | key: browser.whatsNew.volume.download | shared: iOS+macOS -->

Download the volume to read it.

<!-- END SOURCE: browser.whatsNew.volume.download -->

#### A feature's note — the longer lists
<!-- 1.1.1's one note of its own, for the whole update (the owner's answers 899 and 900, 2026-12-25), in place of the Person filter's (613 and 617), which build 1866 showed its testers. Its one sentence stands alone, and its button is Open Search. -->
<!-- SOURCE: FRUSExplorer/Browser/WhatsNewRow.swift | WhatsNewCopy.sentence(for:) | lines: 241–242 | key: browser.whatsNew.feature.longerLists | shared: iOS+macOS -->

A search now lists up to 15,000 results, and a working corpus can hold them all.

<!-- END SOURCE: browser.whatsNew.feature.longerLists -->

#### Buttons — Update · View Volume · Open Search · Dismiss
<!-- Update downloads the volume's newest file and indexes it, as Update in Settings does. View Volume opens the volume's page in Browse, or in the Mac's Corpus Browser. Open Search opens the Search tab on iPhone and iPad, and the Search window on the Mac. Dismiss is the close button's name, and on iPhone and iPad the swipe's. -->
<!-- SOURCE: FRUSExplorer/Browser/WhatsNewRow.swift | WhatsNewCopy.update | lines: 199–199 | key: browser.whatsNew.update | shared: iOS+macOS -->

Update

<!-- END SOURCE: browser.whatsNew.update -->

<!-- SOURCE: FRUSExplorer/Browser/WhatsNewRow.swift | WhatsNewCopy.showVolume | lines: 204–204 | key: browser.whatsNew.showVolume | shared: iOS+macOS -->

View Volume

<!-- END SOURCE: browser.whatsNew.showVolume -->

<!-- SOURCE: FRUSExplorer/Browser/WhatsNewRow.swift | WhatsNewCopy.openSearch | lines: 209–209 | key: browser.whatsNew.openSearch | shared: iOS+macOS -->

Open Search

<!-- END SOURCE: browser.whatsNew.openSearch -->

<!-- SOURCE: FRUSExplorer/Browser/WhatsNewRow.swift | WhatsNewCopy.dismiss | lines: 214–214 | key: browser.whatsNew.dismiss | shared: iOS+macOS -->

Dismiss

<!-- END SOURCE: browser.whatsNew.dismiss -->

## 22. Browse — a volume from the reader's own file, once it's removed (L162)

*What the page of a volume says once it has been removed and the app has no address to download it from, as it has none for a volume added from the reader's own file. A chapter that was open when the volume went says the same, on iPhone, iPad and Mac, and neither has a button (the owner's answer 738, 2026-12-22). Before L162, an iPhone or iPad offered a **Download Volume** that couldn't start, and the Mac's page was blank.*

#### Volume Removed
<!-- SOURCE: FRUSExplorer/Browser/CorpusVolumePresence.swift | VolumeRemovedCopy.title | lines: 84–84 | key: browser.volume.removed | shared: iOS+macOS -->

Volume Removed

<!-- END SOURCE: browser.volume.removed -->

#### The sentence under it
<!-- SOURCE: FRUSExplorer/Browser/CorpusVolumePresence.swift | VolumeRemovedCopy.detail | lines: 86–87 | key: browser.volume.removed.detail | shared: iOS+macOS -->

You added this volume from your own file, so the app can’t download it. To read it again, add that file in Settings → Volumes & Storage.

<!-- END SOURCE: browser.volume.removed.detail -->

## 23. Browse — a subseries's list, and one that lists no volume (L162, L180)

*What a subseries's page on iPhone and iPad says under **No Matching Volumes** (the owner's answer 790, 2026-12-22). Three filters narrow its list: **Show downloaded volumes only**, the tags chosen on the page, and a scope being browsed within. Before L162 the page said “No volumes match the selected tags.”, whichever of them had emptied it and with no tag chosen too. Since L180 the Mac's Corpus Browser says the second, under the same heading, where its tags or its search field leave a list of volumes with none.*

#### The heading over a subseries's volumes
<!-- SOURCE: FRUSExplorer/Browser/SubseriesView.swift | SubseriesVolumesHeader.text | lines: 175–175 | key: browser.subseries.volumes.count -->

*Interpolated with how many volumes the list shows: “Volumes (19)”. Keep the placeholder. On iPhone and iPad always; on the Mac while a tag narrows the list.*

Volumes (\(count.formatted()))

<!-- END SOURCE: browser.subseries.volumes.count -->

#### Narrowed by Show downloaded volumes only — over the list of subseries (row L186)
<!-- SOURCE: FRUSExplorer/Browser/ScopeBrowseView.swift | DownloadedFilter.subseriesLine | lines: 687–688 | key: browser.filter.downloaded.subseries | shared: iOS only -->

*While that filter is on, with a ✕ beside it that turns the filter off. Each row under it still counts every volume of its subseries, so the line says which subseries are listed.*

This list shows only subseries with downloaded volumes.

<!-- END SOURCE: browser.filter.downloaded.subseries -->

#### Narrowed by Show downloaded volumes only — over a subseries's volumes (row L186)
<!-- SOURCE: FRUSExplorer/Browser/ScopeBrowseView.swift | DownloadedFilter.volumesLine | lines: 691–692 | key: browser.filter.downloaded.volumes | shared: iOS only -->

*The same, on one subseries's page. A page that the filter leaves empty says the sentence under **Emptied by Show downloaded volumes only** instead.*

This list shows downloaded volumes only.

<!-- END SOURCE: browser.filter.downloaded.volumes -->

#### The Subseries tile while Show downloaded volumes only is on (row L186)
<!-- SOURCE: FRUSExplorer/Browser/ScopeBrowseView.swift | ScopeAxis.downloadedTileCaption | lines: 204–210 | keys: browser.corpus.tile.subseries.downloaded.one, browser.corpus.tile.subseries.downloaded.many, browser.corpus.tile.subseries.downloaded.span | shared: iOS only -->

*On Browse's root, in place of “553 volumes by era, 1861–1989”. A volume scope being browsed within is named before it, as with the filter off.*

**One / several:** %@ downloaded volume / %@ downloaded volumes

**With the years they span:** \(count) by era, \(String(span.first))–\(String(span.last)) *(as in “5 downloaded volumes by era, 1894–1981”)*

<!-- END SOURCE: browser.corpus.tile.subseries.downloaded -->

#### Emptied by Show downloaded volumes only
<!-- SOURCE: FRUSExplorer/Browser/SubseriesView.swift | EmptySubseriesReason.sentence | lines: 197–198 | key: browser.subseries.empty.downloadedOnly | shared: iOS only -->

*Said where turning that filter off would list a volume. **Show All Volumes**, under it, turns it off.*

This list shows downloaded volumes only, and none of these is downloaded.

<!-- END SOURCE: browser.subseries.empty.downloadedOnly -->

#### Emptied by the tags, the scope, or the Mac's search field
<!-- SOURCE: FRUSExplorer/Browser/SubseriesView.swift | EmptySubseriesReason.sentence | lines: 200–201 | key: browser.subseries.empty.filters -->

No volumes match the current filters.

<!-- END SOURCE: browser.subseries.empty.filters -->

## 24. Browse — a volume published since the app was made (L205)

*From the day the Office of the Historian publishes a volume, the app lists it, and Browse says so: at the top of Browse on iPhone and iPad, and in the Mac's main window while no document is open, where a version's own notes stand (§21). It comes before any of them, goes for good on a device once the reader closes it or chooses **View Volume** there, and offers nothing else. The day is the Office's own, as the volume's file gives it. The volume goes by its title without the series' name, as its page's bar has it: `%1$@` is such as “1981–1988, Volume XVI, South America”, and `%2$@` the day, “September 18, 2026”. The note is the owner's answer 988 (2026-12-29), and the line on the volume's page their answer 989. Keep every placeholder exactly as written, including the positional numbers.*

#### Title — New in the series
<!-- SOURCE: FRUSExplorer/Browser/NewVolumeNotice.swift | NewVolumeNotice.title | lines: 39–39 | key: browser.newVolume.title | shared: iOS+macOS -->

New in the series

<!-- END SOURCE: browser.newVolume.title -->

#### What the Office published — a whole volume
<!-- Where the volume isn't on this device, "Download the volume to read it." (§21) follows, after a space. -->
<!-- SOURCE: FRUSExplorer/Browser/NewVolumeNotice.swift | NewVolumeNotice.sentence(for:day:isHere:locale:) | lines: 61–62 | key: browser.newVolume.published %@ %@ | shared: iOS+macOS -->

The Office of the Historian published “%1$@” on %2$@.

<!-- END SOURCE: browser.newVolume.published %@ %@ -->

#### What the Office published — a volume that comes out in parts
<!-- SOURCE: FRUSExplorer/Browser/NewVolumeNotice.swift | NewVolumeNotice.sentence(for:day:isHere:locale:) | lines: 59–60 | key: browser.newVolume.published.part %@ %@ | shared: iOS+macOS -->

The Office of the Historian published part of “%1$@” on %2$@.

<!-- END SOURCE: browser.newVolume.published.part %@ %@ -->

#### What the Office published — an older volume, whose file gives a year and no day
<!-- The app moves the period inside the closing quotation mark as it builds the sentence, so the reader sees “1989–1992, Volume XXXI, START I, 1989–1991.” It adds none after a title that ends in one. -->
<!-- SOURCE: FRUSExplorer/Browser/NewVolumeNotice.swift | NewVolumeNotice.sentence(for:day:isHere:locale:) | lines: 66–67 | key: browser.newVolume.published.noDay %@ | shared: iOS+macOS -->

The Office of the Historian has published “%@”.

<!-- END SOURCE: browser.newVolume.published.noDay %@ -->

#### The line on the volume's page
<!-- Under the volume's details on iPhone and iPad, and under its title in the Mac's Corpus Browser, until an update of the app covers the volume. -->
<!-- SOURCE: FRUSExplorer/Browser/NewVolumeNotice.swift | NewVolumeNotice.pageLine(day:locale:) | lines: 89–90 | key: browser.newVolume.line %@ | shared: iOS+macOS -->

This volume came out on %@, after your version of the app. You can read it, search it by keyword, and cite it now. Meaning searches, Series Maps, and Subjects will include it after an app update.

<!-- END SOURCE: browser.newVolume.line %@ -->

#### The same — where the file gives a year and no day
<!-- SOURCE: FRUSExplorer/Browser/NewVolumeNotice.swift | NewVolumeNotice.pageLine(day:locale:) | lines: 86–87 | key: browser.newVolume.line.noDay | shared: iOS+macOS -->

This volume is newer than your version of the app. You can read it, search it by keyword, and cite it now. Meaning searches, Series Maps, and Subjects will include it after an app update.

<!-- END SOURCE: browser.newVolume.line.noDay -->

## 25. Browse — a chapter added to a volume since the app was made (L211)

*Three volumes come out in parts, a chapter at a time: 1981–1988, Volume XVI, 1977–1980, Volume XXVII, and 1969–1976, Volume E–10. From the day the Office of the Historian publishes a chapter of one, Browse says so in the place where it tells of a new volume (§24), and so does the volume's page. Each sentence names the chapters by one of the four phrases that come first here: `%1$@` in the sentences is such as “the Argentina chapter”, or “The Argentina chapter” where it begins one. The note joins two sentences with a space, and its second is one of §21's six, by what the copy on this device needs. So the whole of it reads “The Office of the Historian published the Argentina chapter of “1981–1988, Volume XVI, South America” on March 3, 2027. Update the volume to read the chapter.” The note is the owner's answer 1008 (2026-12-29). Keep every placeholder exactly as written, including the positional numbers.*

#### The chapters — one
<!-- SOURCE: FRUSExplorer/Browser/NewChapterNotice.swift | NewChapterNotice.named(_:locale:) | lines: 48–49 | key: browser.newChapter.named.one %@ | shared: iOS+macOS -->

the %@ chapter

<!-- END SOURCE: browser.newChapter.named.one %@ -->

#### The chapters — two or more
<!-- `%@` is their titles, joined as a list: “Argentina and Brazil”, or “Argentina, Brazil, and Chile”. -->
<!-- SOURCE: FRUSExplorer/Browser/NewChapterNotice.swift | NewChapterNotice.named(_:locale:) | lines: 49–50 | key: browser.newChapter.named.several %@ | shared: iOS+macOS -->

the %@ chapters

<!-- END SOURCE: browser.newChapter.named.several %@ -->

#### The chapters — one whose title the app doesn't have
<!-- Of a volume published since the app was made. The three volumes' own chapters all have their titles. -->
<!-- SOURCE: FRUSExplorer/Browser/NewChapterNotice.swift | NewChapterNotice.named(_:locale:) | lines: 44–45 | key: browser.newChapter.unnamed.one | shared: iOS+macOS -->

another chapter

<!-- END SOURCE: browser.newChapter.unnamed.one -->

#### The chapters — two or more, where the app lacks a title
<!-- SOURCE: FRUSExplorer/Browser/NewChapterNotice.swift | NewChapterNotice.named(_:locale:) | lines: 45–46 | key: browser.newChapter.unnamed.several | shared: iOS+macOS -->

more chapters

<!-- END SOURCE: browser.newChapter.unnamed.several -->

#### What the Office published
<!-- `%2$@` is the volume's title without the series' name, and `%3$@` the day. One of §21's six sentences follows, after a space. -->
<!-- SOURCE: FRUSExplorer/Browser/NewChapterNotice.swift | NewChapterNotice.sentence(for:of:copy:locale:) | lines: 75–76 | key: browser.newChapter.published %@ %@ %@ | shared: iOS+macOS -->

The Office of the Historian published %1$@ of “%2$@” on %3$@.

<!-- END SOURCE: browser.newChapter.published %@ %@ %@ -->

#### What the Office published — chapters of different days, or a file that gives a year alone
<!-- The app moves the period inside the closing quotation mark as it builds the sentence, so the reader sees “1981–1988, Volume XVI, South America.” It adds none after a title that ends in one. -->
<!-- SOURCE: FRUSExplorer/Browser/NewChapterNotice.swift | NewChapterNotice.sentence(for:of:copy:locale:) | lines: 79–80 | key: browser.newChapter.published.noDay %@ %@ | shared: iOS+macOS -->

The Office of the Historian has published %1$@ of “%2$@”.

<!-- END SOURCE: browser.newChapter.published.noDay %@ %@ -->

#### The volume's page, while your copy lacks the chapter
<!-- “Update the volume to read the chapter.” (§21) follows, after a space, over the button Update Volume, which is the reader's own (`document.notInCopy.update`). -->
<!-- SOURCE: FRUSExplorer/Browser/NewChapterNotice.swift | NewChapterNotice.missingLine(_:locale:) | lines: 96–97 | key: browser.newChapter.line.missing %@ %@ | shared: iOS+macOS -->

%1$@ came out on %2$@.

<!-- END SOURCE: browser.newChapter.line.missing %@ %@ -->

#### The same — chapters of different days
<!-- SOURCE: FRUSExplorer/Browser/NewChapterNotice.swift | NewChapterNotice.missingLine(_:locale:) | lines: 99–100 | key: browser.newChapter.line.missing.noDay %@ | shared: iOS+macOS -->

%@ came out after you downloaded the volume.

<!-- END SOURCE: browser.newChapter.line.missing.noDay %@ -->

#### The volume's page, once your copy has the chapter
<!-- And on the page of a volume that isn't on this device, until an update of the app covers the chapter. One of the two blocks after the next follows, after a space. -->
<!-- SOURCE: FRUSExplorer/Browser/NewChapterNotice.swift | NewChapterNotice.pageLine(_:locale:) | lines: 116–117 | key: browser.newChapter.line %@ %@ | shared: iOS+macOS -->

%1$@ came out on %2$@, after your version of the app.

<!-- END SOURCE: browser.newChapter.line %@ %@ -->

#### The same — chapters of different days
<!-- SOURCE: FRUSExplorer/Browser/NewChapterNotice.swift | NewChapterNotice.pageLine(_:locale:) | lines: 119–120 | key: browser.newChapter.line.noDay %@ | shared: iOS+macOS -->

%@ came out after your version of the app.

<!-- END SOURCE: browser.newChapter.line.noDay %@ -->

#### After it — one chapter
<!-- SOURCE: FRUSExplorer/Browser/NewChapterNotice.swift | NewChapterNotice.pageLine(_:locale:) | lines: 123–124 | key: browser.newChapter.line.now.one | shared: iOS+macOS -->

You can read it, search it by keyword, and cite it now. Meaning searches, Series Maps, and Subjects will include it after an app update.

<!-- END SOURCE: browser.newChapter.line.now.one -->

#### After it — two chapters or more
<!-- SOURCE: FRUSExplorer/Browser/NewChapterNotice.swift | NewChapterNotice.pageLine(_:locale:) | lines: 125–126 | key: browser.newChapter.line.now.several | shared: iOS+macOS -->

You can read them, search them by keyword, and cite them now. Meaning searches, Series Maps, and Subjects will include them after an app update.

<!-- END SOURCE: browser.newChapter.line.now.several -->
