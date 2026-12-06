# On-screen lines that name "the whole series", sorted by what they count (orchestrator, 2026-12-06, read at `cb200cfa`)

*Committed by row L118 at its head, as the orchestrator asked (the owner's answers 262, 264, 265 and 266), from its notes file `Onscreen-whole-series-2026-12-06.md`: Part 1 as re-sorted after answer 264, and Part 2, the audit of answer 265. The text is the orchestrator's and the audit's, but for the ten line numbers L118's own change moved, each given at its head. L118 changes none of these strings: the audit's rows 1 to 10 are Copy-2a's (answer 266), and its other rows the copy rows' as they reach each screen (answer 262). The copy strategy's rule, beside D2 (`Planning/App-Copy-Strategy-2026-12-04.md`, §6), points here.*

**The rule on screen**
- **Answer 262** ("As copy rows reach them", about 15:01 UTC) says how the work is done: no row of its own; each copy row (Copy-2a to Copy-6) handles the lines it rewrites.
- **Answer 264** (the owner, about 15:06 UTC) says what the work is: "Looking ahead the on-screen references, I am comfortable with "whole series" or "entire series" when the app is using bundled data that we maintain and update as new volumes are released. Where we should focus scrutiny are the places where the claim could be made against what a user has chosen to download and index."

So on screen, a whole-series line over bundled data stands as written. A claim made over the user's own downloads and index must not say, or imply in any words, that it covers the series. Exports are different: they keep their dates (answers 260, 261 and 263).

These are the 30 lines that `git grep` finds for a `defaultValue` naming the whole or entire series, outside the export builders, in `FRUSExplorer/` and `FRUSCoreKit/`. Line numbers were read at `cb200cfa` and are given at L118's head, where its own change moved eight of them (listed at the end); they move again with later changes. **The grep finds only these words.** A device-count screen that claims the series in other words ("all volumes", "the corpus", "FRUS") is not in it, and that is where answer 264 points.

## For scrutiny: the claim depends on what the user downloaded (4)

| File:line | Key | What it claims, and what it rests on |
|---|---|---|
| FRUSCoreKit/Search/SemanticSearchCopy.swift:138 | `search.meaning.strip.base` | Meaning search ranks "across the whole series". Candidates whose volume's match file is not on the device are dropped, and the honesty block counts them (`unscored`, `unscoredVolumes`). So the ranking is whole-series only once every match file is present. |
| FRUSCoreKit/Search/SemanticSearchCopy.swift:424 | `search.semantic.results.caption` | The same, under the results. |
| FRUSExplorer/Onboarding/OnboardingView.swift:642 | `onboarding.scope.caption.corpus.v2 %lld` | Downloading every volume gives "the entire series, fully offline". The count is `ManifestStore.bundledEntries.count`, a promise about the user's download made from the bundled manifest. |
| FRUSExplorer/Settings/SemanticStorageSection.swift:241 | `settings.vectors.downloadAll.detail %lld %@` | Downloading the remaining match files means "the whole series can be searched by meaning at full precision": a promise about the user's download. |

## The model for a device-count screen (3): it says so, and owes nothing

`search.inspector.denominator %@` (FRUSExplorer/Search/QueryInspectorView.swift:357, "Counts are over the %@ indexed on this device — not the whole published series"), `analytics.normalize.caption` (FRUSExplorer/Analytics/AnalyticsView.swift:1918) and `appendix.scope.semantic.within %@` (FRUSCoreKit/Search/SearchScopeSignature.swift:447).

## Over bundled data we maintain: they stand as written (answer 264) (23)

- **Coverage lines (11):**
  - `archival.flows.caveats.body.v3 …` (ArchivalFlowsView.swift:695);
  - the subject index and Browse's subject entry: `browser.corpus.subjects.a11y` and `.help` (CorpusView.swift:356, 359), `subjects.index.coverage.v2 …` (SubjectIndexView.swift:490), `subjects.detail.footer` (:625) and `browser.volume.subjectVolumes.explore.footer` (VolumeSubjectsView.swift:382);
  - `semanticMap.nearest.fence` (SemanticMapSpikeView.swift:2955), which already separates the bundled map from the device-only nearest list;
  - `series.geography.totals.caption` (SeriesGeographyDashboard.swift:274);
  - `series.provenance.intro` and `.composition.caption` (SourceProvenanceDashboard.swift:252, 484);
  - `series.admin.caveats.scope %@` (AdministrationProfilesDashboard.swift:569).
- **Titles (2):** `seriesMaps.header.chronology.title` and `seriesMaps.header.graph.title` (SemanticAnalyticsView.swift:202, 208).
- **Scope names and navigation (10):**
  - `archival.flows.focus.all` (ArchivalFlowsView.swift:206);
  - `series.scope.wholeSeries` (SeriesScopeBar.swift:157 and 314), `series.scope.reset` (:388) and `series.scope.reset.a11y` (:393);
  - `series.provenance.scope.whole` (SourceProvenanceDashboard.swift:232);
  - `series.provenance.topCollections.eras.all` (TopCollectionsCard.swift:324);
  - `series.caveats.scope %@` (SeriesGeographyDashboard.swift:390 and SeriesProductionDashboard.swift:406);
  - `series.admin.narrowedEmpty.message` (AdministrationProfilesDashboard.swift:221).

---

## Part 2: device-count screens that claim the series in other words (the audit, answer 265)

The owner's answer 265 ("Audit now"). The audit was made by one read-only agent at `58ed26ed` on 2026-12-06 (15:16–15:20 UTC).

The orchestrator checked it against the code at `58ed26ed`:
- the quoted text and line of rows 1 to 5, 8 and 17: all as quoted;
- row 4's data source: Chronology's empty state reads "No indexed documents fall within this date range";
- row 5's data source: `WordFrequencyService.corpusTopTerms`, documented "Top terms across the entire indexed corpus".

The other rows are the agent's reading: each names the code it traced, and its limits are stated at the end. The copy row that reaches a screen checks its row again before changing it.

Method: `git grep` / `git show` at `58ed26ed` only. I dumped every `defaultValue:` line in `FRUSExplorer/` and `FRUSCoreKit/` (7,178, minus the export builders, `Collections/` and `Citation/` under the kit), then swept it for series-claiming words ("corpus", "the series", "all/every volume/document", "entire", "whole", "complete", "FRUS", "published"), for counts with no device word, and for empty states ("no", "nothing", "none", "not found"). I read the surrounding code for each hit to decide what it counts. Lines already in the 30-line "whole series" note are not repeated.

Line numbers were read at `58ed26ed` and are given at L118's head, where its own change moved two of them (listed at the end). "Traced" says how I established the data source.

**Who fixes these** (the owner's answer 266, "Fold into Copy-2a", at about 15:23 UTC on 2026-12-06, asked "Where should the audit's 10 clear lines get fixed?"):
- **Rows 1 to 10,** the 5 CLAIMS and the 5 IMPLIES, go to Copy-2a. It shows each first (decision 183), re-checks it against `v2` at its base, fixes it (new keys where a meaning changes, with EditableContent blocks) and records it as taken.
- **The 11 AMBIGUOUS rows,** and the AMBIGUOUS-low lines after them, stay for the copy rows as they reach each screen (answer 262).
- **Taken by Copy-2a** (branch `claude/copy-2a-voice`, commit `a41846a3`, shown first in `98ed86b7`; decisions 574 to 576). Re-checked at `355e1e31`, each of rows 1 to 10 read as quoted. Each now says what it counts, under a new key with its EditableContent block:
  1. `search.prompt.v2`: "Enter keywords to search the volumes you’ve downloaded."
  2. `search.prompt.meaning.v2`: "Ask a question to search by meaning in the volumes you’ve downloaded."
  3. `analytics.prompt.detail.v2` and `.mac.v2`: "…to chart its frequency across the volumes you’ve indexed."
  4. `chronology.prompt.detail.v2` and `.mac.v2`: "…to browse every indexed document from that period."
  5. `wordcloud.scope.corpus.v2`: "All Indexed Volumes".
  6. and 7. `analytics.scope.indexed`, "All indexed volumes", and `analytics.scope.menu.help.indexed`, "…or chart all the volumes you’ve indexed." The bar is shared by five views. Corpus, Person and Cross-Reference Analytics count the device and take these. Archival Analytics and the semantic map read data that ships with the app, so they keep "Whole corpus" and its help (decision 566).
  8. `wordcloud.info.tap.detail.v2`: "…across all the volumes you’ve indexed, in Corpus Analytics…".
  9. `wordcloud.info.shows.detail.v3` and `wordcloud.window.empty.detail.v2`: each list now ends "or all the volumes you’ve indexed".
  10. `wordcloud.keyness.unavailable.nothingDistinctive.v2` and `search.collocation.unavailable.nothingDistinctive.v2`: "Compared with the whole series, no word is used more often in this scope / near your matches." The reference is the series, which ships with the app, so the series is named as what the reader's own text is compared with.

L118 changes none of these strings: they are Copy-2a's and the copy rows'.

### Findings

Tally: CLAIMS 5, IMPLIES 5, AMBIGUOUS 11 (some rows below hold two or three lines under one key).

#### CLAIMS (says it covers the series, over the user's own index)

| # | File:line | Key | Text | Data and how traced | Verdict |
|---|---|---|---|---|---|
| 1 | FRUSExplorer/Search/SearchModels.swift:144 | `search.prompt` | "Enter keywords to search the FRUS corpus." | The pre-search prompt of unscoped Keywords search. Search runs `SearchService` over the device FTS5 index. The same file's docs for `documentSetPrompt` (line ~160) say a set-scoped prompt "names the wrong extent" when it reads this way, so the owner's own rule was applied to sets but not to the device index. `QueryInspectorView.swift:513-516` says "Search reads only the volumes downloaded to this device". | CLAIMS · **taken by Copy-2a** |
| 2 | FRUSExplorer/Search/SearchModels.swift:150 | `search.prompt.meaning` | "Ask a question to search the FRUS corpus by meaning." | Same prompt for Meaning mode. Candidates need a match file on the device (`SemanticSearchCopy` `unscored`/`unscoredVolumes`) and the index. | CLAIMS · **taken by Copy-2a** |
| 3 | FRUSExplorer/Analytics/AnalyticsView.swift:2771 (Mac), 2774 (iOS) | `analytics.prompt.detail.mac`, `analytics.prompt.detail` | "Type a keyword and tap Search to chart its frequency across the FRUS corpus." | Corpus Analytics' empty state. Counts come from the search index (`AnalyticsView.swift:1683` "Analytics counts by word stem in the search index"; `:1918` "Only downloaded, indexed volumes are counted"). It contradicts its own caption at `:1918`. | CLAIMS · **taken by Copy-2a** |
| 4 | FRUSExplorer/Chronology/ChronologyView.swift:424 (Mac), 427 (iOS) | `chronology.prompt.detail.mac`, `chronology.prompt.detail` | "Pick a start and end date, then tap Show to browse every corpus document from that period." | Chronology's first screen. Its own empty state (`:453`) and help (`:1241`) say "indexed documents", so the data is the index. | CLAIMS · **taken by Copy-2a** |
| 5 | FRUSExplorer/Analytics/WordCloud/WordCloudScopeResolver.swift:97 (also WordCloudView.swift:2334, 2497) | `wordcloud.scope.corpus` | "Entire Corpus" | The cloud's scope label and title. `WordCloudLoader.swift:118` calls `WordFrequencyService.corpusTopTerms` (WordFrequencyService.swift:329), whose own doc reads "Top terms across the entire indexed corpus", folding every indexed document key. The word "indexed" is dropped on screen. A scope-picker name, but it is also the cloud's heading. | CLAIMS (see note on scope names) · **taken by Copy-2a** |

#### IMPLIES (a careful reader would take it as the series)

| # | File:line | Key | Text | Data and how traced | Verdict |
|---|---|---|---|---|---|
| 6 | FRUSExplorer/Analytics/AnalyticsChartChrome.swift:488, 679, 761 | `analytics.scope.wholeCorpus`, `analytics.scope.clear` | "Whole corpus" | Corpus Analytics' scope menu. The same menu counts `indexedVolumeIds` and shows "%lld of %lld indexed" for a subseries (`:515`, `:655`), so the whole-corpus row is the one row with no indexed word. | IMPLIES · **taken by Copy-2a** |
| 7 | FRUSExplorer/Analytics/AnalyticsChartChrome.swift:753, 795 | `analytics.scope.menu.help` | "...or chart the whole corpus." | Help for the same menu. | IMPLIES · **taken by Copy-2a** |
| 8 | FRUSExplorer/Analytics/WordCloud/WordCloudView.swift:1539 | `wordcloud.info.tap.detail` | "Charts how often that term appears across the whole corpus in Corpus Analytics..." | Tapping a word opens Corpus Analytics over the index. | IMPLIES · **taken by Copy-2a** |
| 9 | FRUSExplorer/Analytics/WordCloud/WordCloudView.swift:1518 and 2191 | `wordcloud.info.shows.detail.v2`, `wordcloud.window.empty.detail` | "...custom volume scope, working corpus, or the whole corpus." / "...or the corpus." | The scope list names the corpus as one of the user's own scopes, which resolves to row 5. | IMPLIES · **taken by Copy-2a** |
| 10 | FRUSExplorer/Analytics/WordCloud/WordCloudView.swift:1056 and FRUSExplorer/Search/CollocationView.swift:325 | `wordcloud.keyness.unavailable.nothingDistinctive`, `search.collocation.unavailable.nothingDistinctive` | "Nothing here is used more than it is across the corpus. This scope's vocabulary is typical of the series." / "...ordinary FRUS prose." | The comparison is to the BUNDLED corpus reference (per `wordcloud.info.measure.detail`, line 1522), so the baseline is the series. The scope compared is device data. The sentence is accurate as a comparison, but "typical of the series" can be read as a finding about the series' coverage. Lean AMBIGUOUS; listed here because a one-volume cloud is declared "typical of the series". | IMPLIES (weak) · **taken by Copy-2a** |

#### AMBIGUOUS

| # | File:line | Key | Text | What it depends on | Verdict |
|---|---|---|---|---|---|
| 11 | FRUSExplorer/Search/SearchFilterView.swift:344 | `search.projectscope.off` | "Entire corpus" | Picker name for "project scope off". It means "do not narrow to the project", over the index. Scope-picker naming. | AMBIGUOUS |
| 12 | FRUSExplorer/App/SearchSheet.swift:996 | `search.scope.documents.help` | "Search the full text of FRUS documents (header, dateline, source note, body)" | Mac help on a field chip. It describes which fields, not which volumes, but "FRUS documents" with no device word reads as all of them. | AMBIGUOUS (lean IMPLIES) |
| 13 | FRUSExplorer/Search/SearchLayerViews.swift:192 | `search.layer.empty.searchLibrary` | "Search the Whole Library for These Words" | "Library" is the user's own term for what is on the device elsewhere (`library.empty.title`). | AMBIGUOUS (lean OK) |
| 14 | FRUSCoreKit/Search/SemanticSearchCopy.swift:186; FRUSExplorer/Search/SemanticSearchFallbackView.swift:152 | `search.semantic.empty.none` | "Nothing in the scorable corpus reads close to this search." | Reached only when no candidate was dropped for a missing match file (`unscoredVolumes == 0`, same function), so "scorable" is what qualifies it. A reader will not know "scorable" means "downloaded and indexed". | AMBIGUOUS |
| 15 | FRUSCoreKit/Chronology/ChronologyRangeSave.swift:200 | `chronology.save.source %@` | "Chronology, %@: every document whose dates overlap the range" | Stored as the working corpus's description. The set is the indexed documents in range (the view's list), not every FRUS document. | AMBIGUOUS |
| 16 | FRUSCoreKit/Chronology/ChronologyRangeSave.swift:287 | `chronology.save.legendFilter` | "This saves every volume's documents in the range, not just the ones you're showing." | Same set; "every volume" means every indexed volume. | AMBIGUOUS |
| 17 | FRUSExplorer/Analytics/PersonAnalyticsView.swift:703 | `personAnalytics.normalize.help` | "...each person's share of all dated documents in that period" | Person Analytics reads indexed people (its empty states say "index more volumes", `:762`). Unlike `analytics.normalize.caption` (AnalyticsView:1918), this share has no "indexed" or "local corpus" disclosure. | AMBIGUOUS (lean IMPLIES) |
| 18 | FRUSExplorer/Theme/FRUSTheme.swift:314 | `personAnalytics.info.shows.detail` | "...how often one person is tagged across FRUS documents over time." | The help for a device-count view says "across FRUS documents" with no device word. | AMBIGUOUS |
| 19 | FRUSExplorer/Theme/FRUSTheme.swift:300 | `analytics.info.dating.body.v3` | "...about 3% of the corpus" | A corpus-wide figure inside a device-count help. Whether 3% is of the bundled or the indexed set was not determined. | AMBIGUOUS |
| 20 | FRUSExplorer/CrossReference/CrossReferenceGraphView.swift:286 | `graph.empty.detail` | "This document has no recorded cross-references." | If edges come only from indexed volumes, a document cited only from an undownloaded volume shows "no references". `CrossReferenceAnalyticsView.swift:900, 1280` show the store also carries edges "In a volume you haven't downloaded", which suggests a bundled edge index. I did not trace it to the end. | AMBIGUOUS (undetermined) |
| 21 | FRUSExplorer/Search/ResultSetScope.swift:365 | `search.count %@` | "%@ results" (also `search.count.none`, "No results") | A count with no word that it is this device's. The Query Inspector (`search.inspector.denominator`) carries the disclosure when opened. | AMBIGUOUS (low) |

Also AMBIGUOUS-low, one line each: `crossRefAnalytics.matrix.table.help` (CrossReferenceAnalyticsView.swift:528, "Lists every citing-cited volume pair"); `document.persons.findAll.a11y` (DocumentView.swift:3230, "Find all documents mentioning this person"); `people.empty.detail` (PersonIndexView.swift:108, "Index some volumes to see people mentioned across the corpus" - the "index some volumes" clause qualifies it; effectively OK); `browse.analysisTools.help.v4` (BrowserView.swift:522, "the corpus Word Cloud"); `search.count.inTruncatedCorpus` (ResultSetScope.swift:522, "in this corpus", which means a working corpus and uses the same word the rows above use for the whole index).

#### Note on scope names
Rows 5, 6 and 11 are scope-picker names that you asked me to skip as navigation. I kept them because each is also read back as a heading or label of a result ("Entire Corpus" is the cloud's title). The cheapest fix across all three is one word: "Entire indexed corpus" / "All indexed volumes".

### OK-DISCLOSED (models)

- `search.inspector.denominator %@` (QueryInspectorView.swift:357): "Counts are over the %@ indexed on this device — not the whole published series."
- `search.empty.denominator %@` (QueryInspectorView.swift:426): "0 here means 0 in what you have indexed — %@ on this device."
- `analytics.normalize.caption` (AnalyticsView.swift:1918): "...a share of your local corpus, not the entire FRUS series."
- `archival.library.footer %lld %lld` (ArchivalAnalyticsView.swift:1645): "Counted from the %1$lld volumes you have indexed. %2$lld more exist in the series."
- `analytics.dispersion.volumes` (AnalyticsView.swift:2593): "Spread across N of M indexed volumes".
- `search.inspector.corpusCount` (QueryInspectorView.swift:330): "N across everything you have indexed".
- `settings.vectors.downloaded.detail/value` (SemanticStorageSection.swift:104-110): "%@ of %@ on this device." and "%lld of %lld".
- `chronology.empty.detail` (ChronologyView.swift:453) and `related.empty.detail` (RelatedDocumentsView.swift:359): "No indexed documents ... indexing more volumes may surface some."
- `facets` footer (FacetPanelView.swift:623): "Counted over the results themselves, not the whole corpus."
- `related.why` (SimilarityModel.swift:427-435): "At least N documents in M you have not downloaded read as close..."
- `archival.library.composition.caption` (ArchivalAnalyticsView.swift:1405): "Every source note in your index..."
- `CollectionDetailView.swift:608`: "Counted from your own indexed volumes — the series-wide list below is independent of what you have downloaded."
- `ClustersBrowseView`, `SubjectIndexView`, `VolumeSubjectsView` lines naming "the series" read the bundled indexes and stand under answer 264.

### Looked at and found nothing (beyond the rows above)

Search: `SearchView.swift`, `SearchSheet.swift` (result headers; "in this corpus" is a working corpus), `FacetPanelView`, `ResultSetScope`, `SearchFilterView` (subject footers at 983 and 1511 say "reaches most of the series" about bundled subject counts, and the same text says the picker fills with matches you have indexed), `QueryInspectorView`, `SearchLayerViews`, `SemanticMeaningModeViews`, `SemanticSearchSharedViews`, `ConcordanceView`, `SavedSearchesView`. Kit: `SemanticSearchCopy.swift` other than rows 14 and the two lines already in the note, `SearchScopeSignature.swift` (appendix text, an export), `CountCopy` (units only), `SimilarityModel`. Analytics: `PersonCoMentionGraphView`, `CrossReferenceAnalyticsView`, `ArchivalAnalyticsView`, `ArchivalFlowsView`/`ArchivalNetworkView` (bundled, "in the series" stands). Others: Chronology's remaining strings, Related Documents, `ResearchView`, `AllNotesScreen`, Collections views (counts are of the user's own entries), Browse (`CorpusView`, `BrowserView`, `SubseriesView`, `VolumeCatalogueView`: catalogue counts come from the bundled manifest and say "Downloaded" when they are device counts), Settings (`SettingsComponents` "N of M downloaded", `StorageHubModel`, both Volumes & Storage hubs: "Volumes on This Device", "downloaded"), `DataRecoveryView` broken-reference footer (bundled index), `OnboardingView` (642 is in the note; 662 "browse the corpus" is navigation), `IndexingContextCard` ("N series · N volumes · N downloaded"), `IndexingBannerView`. Widgets: `FRUSExplorerWidgets.swift` and `IndexingLiveActivity.swift` carry only progress text ("N/M docs", "Parsing..."); nothing about coverage.

### Could not determine / limits

- Row 20 (graph.empty.detail): whether the graph's edges are device-only or include the bundled resolved-edge index; I did not read `CrossReferenceStore`.
- Row 19 (the "3% of the corpus" figure): bundled or indexed denominator.
- The sweep was by keyword over `defaultValue:` text plus `Text("...")` literals naming corpus, FRUS or series. Strings built from interpolated values with no default text, `LocalizedStringKey` literals in accessibility modifiers that carry no `defaultValue:`, and UI-test-only strings were not read line by line. The app ships no string tables, so no catalog holds a second copy.
- I did not run the app; "shown when" statements come from reading the code.

---

## Line numbers at L118's head

Each line below was found at L118's head with its text unchanged, once in its file, moved only by the lines L118 added above it (the dashboards' catalog and count, the views' version history). Every other line the list names is where it was read.

| Read at | File | Line then | Line at L118's head |
|---|---|---|---|
| `cb200cfa` | SeriesGeographyDashboard.swift (`series.geography.totals.caption`) | 264 | 274 |
| `cb200cfa` | SourceProvenanceDashboard.swift (`series.provenance.intro`) | 249 | 252 |
| `cb200cfa` | SourceProvenanceDashboard.swift (`series.provenance.composition.caption`) | 482 | 484 |
| `cb200cfa` | AdministrationProfilesDashboard.swift (`series.admin.caveats.scope %@`) | 567 | 569 |
| `cb200cfa` | SourceProvenanceDashboard.swift (`series.provenance.scope.whole`) | 229 | 232 |
| `cb200cfa` | SeriesGeographyDashboard.swift (`series.caveats.scope %@`) | 380 | 390 |
| `cb200cfa` | SeriesProductionDashboard.swift (`series.caveats.scope %@`) | 396 | 406 |
| `cb200cfa` | AdministrationProfilesDashboard.swift (`series.admin.narrowedEmpty.message`) | 219 | 221 |
| `58ed26ed` | ArchivalAnalyticsView.swift (`archival.library.composition.caption`) | 1403 | 1405 |
| `58ed26ed` | CollectionDetailView.swift (`collection.detail.local.footer`) | 605 | 608 |
