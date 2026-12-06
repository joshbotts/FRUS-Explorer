# The voice trial: 27 pieces of the app's text, before and after D2's voice

**Status:** written for your review on 2026-12-05, and reviewed on 2026-12-06 (the outcome below). It changes no app text. Row Copy-2a of the plan of record from 2026-12-05 (decisions 501 and 502).

You asked for "a useful way for me to confirm the voice decisions, as applied, will actually advance my goals". This file applies D2's six choices (decision 502) and Appendix A's twenty rules (`Planning/App-Copy-Strategy-2026-12-04.md`) to 27 pieces of the app's text, as a reader meets them, with real values. Under each item, every change names the choice or rule that made it, so a ruling on a change is a ruling on its rule.

**Outcome (2026-12-06).** The owner took the voice in 24 of the 27 pairs, and named the change rejected in each of the three where the app's text was kept (answers 241 and 243 to 248). They are scored in `Picks-Scored.md`, recorded as decisions 567 to 572 of the plan of record from 2026-12-05, and Appendix A of the copy strategy is amended by them. The sections below are the trial as the owner read it.

## What to do with it

1. **The blind pick first** (`Blind-Pick.md`): the 27 pairs, the app's text and the text in the voice, in a shuffled order with no tags or figures. Mark the one you would rather a reader met. Then read `Answer-Key.md`. No model judge was run first: your pick decides, and a judge would cost a subagent's run. Say if you want one.
2. **Then the items below.** For each, keep the app's text, take the new, or take it with your edit, written in an ✎ box under the item, as you mark EditableContent.
3. **Then the rules** (the coverage matrix below). For each, does it advance your goals? A rule that fails the trial is changed or dropped from Appendix A before Copy-2 writes the guide.

Three questions the items raise on their own:
- **D2's sixth choice and the app's name** (item 2.1). Read word for word, "the app" on screen would make the welcome "Welcome to the app". The trial keeps the name where it is a name (a title, the welcome, the About screen) and writes "the app" where the app acts in a sentence.
- **D2's fourth choice and dates** (item 1.2). The choice names American spelling. The trial also writes dates in the American order ("January 1, 1860", as the plate's own credit line does), and asks whether D2 means that.
- **D2's sixth choice and your own edits** (item 1.4). "in place of the app's default" is your wording from 12-03, in an export. The choice makes it "FRUS Explorer's default".

## What the trial found

- **The voice removes what the baseline flags.** Across the 27 items, sentences over 30 words go from 5 to 0, counts without commas from 8 to 0, and facts stated twice from 3 to 0. Internal names go from 6 to none read by hand; the script still flags 2, both "iCloud", a product name.
- **It costs a few words.** The items grow from 1,611 words to 1,651 (2.5%). Four rules add words: saying what you can do (A1), giving the reason (A8), writing full sentences (A11) and explaining a term where it appears (A17). Stating a fact once (A18) and the cuts around them give some back.
- **Plain words cost more than symbols** (item 1.1). The semantic map's method line grows from 29 words to 42 when PCA and UMAP are said in words, and the rest of the plate gives the words back. A plate's length is D1's to decide (decision 509), so this plate keeps every paragraph it has.
- **The voice does not fix length.** No item goes over its budget (§3.3) because of the voice, and none comes under it. Nine items were over before and stay over: the map's plate, three Settings footers, an alert, an empty state, two captions and a popover. Bringing them under is D1's question for plates, and D3's for the rest.
- **Six rules change only one item each**: the profession's terms (A6), headings (A10), contractions in conversation (A13), each fact once (A18), commas in counts (A19, which is D2's fifth choice again) and strings that stand alone (A20). The screen found few places where those rules bite, which suggests the app already follows them. D2's fifth choice has a second half, words for numbers that structure a sentence ("three ways"), and it changed nothing: the screen found no digit doing that job in EditableContent's 2,284 blocks.

## How the items were chosen

- **By kind, in §3.5's order**, the most read first: what leaves the app (8 items), first-run and error text (6), captions on the main paths (7), and popovers and Settings footers (6).
- **So that every choice and rule changes something somewhere.** A first screen read EditableContent's 2,284 blocks for text a rule would change ("we", British spellings, `%lld`, "given", em dashes, machine names, "the reader"). An item shows a rule where the rule bites, so the sample is not a random draw: it holds more of what the voice changes than the app as a whole does.
- **With real values.** The plates are Copy-1's proofs, exactly (items 1.1 and 1.2). Elsewhere the text is read from the code, and each item's first line says where a reader meets it and with what values.
- **A plate at its current length** (item 1.1): every paragraph stays, so D1 does not decide the comparison.
- **A citation's own form is the Chicago Manual's** (decision 161), which the voice does not touch. The trial takes a citation's note instead (item 3.2).

## The figures

Each item's figures are under it. Words are measured against the budget of the item's kind (§3.3: a plate 100, a caption 40, an information popover 80, a Settings footer 40, an alert 35, an empty state 25); a plate's title and credit are not counted, as in Copy-1's baseline (`Planning/app-copy-strategy/Baseline-2026-12-05.md`). Sentences, internal names and counts are measured with `proof_metrics.py`'s functions, so the figures compare with the baseline's. Facts stated twice are read by hand. `voice_trial.py`, in this folder, writes the figures, the matrix and the blind pick from the items; `--check` fails if any of them is stale.

<!-- summary -->
| Item | Kind | Words | Over budget | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|---|---|
| 1.1 | plate | 477 → 468 | yes → yes | 3 → 0 | 2 → 0 | 8 → 0 | 2 → 0 |
| 1.2 | plate line | 55 → 53 | — | 1 → 0 | 2 → 0 | 0 → 0 | 0 → 0 |
| 1.3 | export line | 29 → 34 | — | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| 1.4 | export line | 17 → 17 | — | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| 1.5 | export line | 36 → 39 | — | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| 1.6 | export line | 31 → 35 | — | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| 1.7 | export line | 10 → 16 | — | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| 1.8 | export line | 77 → 82 | — | 1 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| 2.1 | caption | 20 → 20 | no → no | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| 2.2 | empty state | 21 → 20 | no → no | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| 2.3 | alert | 48 → 66 | yes → yes | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| 2.4 | empty state | 21 → 22 | no → no | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| 2.5 | empty state | 45 → 45 | yes → yes | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| 2.6 | empty state | 22 → 25 | no → no | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| 3.1 | caption | 29 → 31 | no → no | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| 3.2 | caption | 31 → 36 | no → no | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| 3.3 | caption | 39 → 40 | no → no | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| 3.4 | empty state | 22 → 25 | no → no | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| 3.5 | empty state | 24 → 25 | no → no | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| 3.6 | caption | 42 → 43 | yes → yes | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| 3.7 | caption | 42 → 43 | yes → yes | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| 4.1 | settings footer | 126 → 116 | yes → yes | 0 → 0 | 0 → 0 | 0 → 0 | 1 → 0 |
| 4.2 | settings footer | 30 → 33 | no → no | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| 4.3 | caption | 17 → 17 | no → no | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| 4.4 | info popover | 113 → 113 | yes → yes | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| 4.5 | settings footer | 51 → 55 | yes → yes | 0 → 0 | 0 → 0 | 0 → 0 | 0 → 0 |
| 4.6 | settings footer | 136 → 132 | yes → yes | 0 → 0 | 2 → 2 | 0 → 0 | 0 → 0 |
| **All 27** | | **1,611 → 1,651** | | **5 → 0** | **6 → 2** | **8 → 0** | **3 → 0** |
<!-- /summary -->

## The coverage matrix

For each of D2's six choices and Appendix A's twenty rules, the items where it changed something.

<!-- coverage -->
| | What it asks | Items where it changed something | Items |
|---|---|---|---|
| D2.1 | the reader: a researcher who knows FRUS, not the app's insides | 1.1, 1.7, 1.8, 3.2, 3.4, 4.1, 4.2, 4.4, 4.6 | 9 |
| D2.2 | write to “you” | 1.1, 3.2, 3.7, 4.1, 4.2 | 5 |
| D2.3 | contractions on screens, none in exports | 1.1, 2.2, 2.3, 2.6, 3.1, 3.2, 4.1, 4.2, 4.6 | 9 |
| D2.4 | American spelling | 1.2, 2.4, 3.2, 4.3 | 4 |
| D2.5 | digits with commas for counts, words for numbers that structure a sentence | 1.1 | 1 |
| D2.6 | “the app” on screen, “FRUS Explorer” in what leaves it, never “we” | 1.1, 1.2, 1.3, 1.4, 1.5, 1.6, 1.8, 2.2, 4.1, 4.5 | 10 |
| A1 | write to “you”, and say what you can do | 1.1, 1.5, 2.3, 3.2, 3.4, 3.7, 4.1, 4.2 | 8 |
| A2 | say who did it | 1.1, 1.2, 1.6, 1.8, 2.3, 2.5, 3.2, 3.3, 3.4, 4.1 | 10 |
| A3 | the editors' work apart from the app's | 1.2, 3.3 | 2 |
| A4 | name the thing; don't point at it | 1.1, 1.5, 1.6, 2.2, 2.5, 2.6, 3.1, 3.3, 3.6, 4.1, 4.4, 4.5, 4.6 | 13 |
| A5 | plain, literal verbs | 1.1, 1.3, 1.5, 1.6, 1.8, 2.3, 2.4, 3.3, 3.5, 3.6, 4.1, 4.2, 4.4, 4.5, 4.6 | 15 |
| A6 | the profession's terms | 1.8 | 1 |
| A7 | a method by what the reader sees | 1.1, 1.7 | 2 |
| A8 | the condition and the reason | 1.3, 2.3, 2.5, 3.1, 3.6, 4.1 | 6 |
| A9 | the specific: people, years, events | 2.6, 3.3 | 2 |
| A10 | headings say what the section does | 4.1 | 1 |
| A11 | full sentences of ordinary length | 1.7, 2.3, 3.1, 4.6 | 4 |
| A12 | fewer em dashes; semicolons and the serial comma | 1.1, 1.2, 1.3, 1.5, 2.1, 3.1, 3.2, 3.3, 3.4, 3.5, 3.6, 3.7, 4.1, 4.2, 4.3 | 15 |
| A13 | contractions where the text is conversational | 4.1 | 1 |
| A14 | no machine detail | 1.1, 1.2, 1.3, 1.7, 1.8, 2.6, 3.4, 4.5, 4.6 | 9 |
| A15 | one claim to a sentence | 1.1, 1.2, 1.5, 1.8 | 4 |
| A16 | every number a count of a named set | 1.1, 1.3, 4.5 | 3 |
| A17 | a technical term explained, or not used | 1.1, 1.3, 1.6, 1.7 | 4 |
| A18 | each fact once | 1.1 | 1 |
| A19 | commas in every count | 1.1 | 1 |
| A20 | each string stands alone | 1.5 | 1 |
<!-- /coverage -->

## 1. What leaves the app

### 1.1 The semantic map's plate, over a working corpus of three volumes

- **Where a reader meets it:** printed under the map when you export its figure (an image or a PDF), here with the map scoped to a working corpus, "Berlin and the Soviet Union, 1961–1963", of three volumes. It is the export's text exactly: `Docs/EditableContent/Proofs/semantic-map.md`, §2.
- **Kind:** plate. Its budget is 100 words (§3.3), and its title and credit are not counted, as in Copy-1's baseline.
- **Keys:** `semanticMap.export.figureTitle`, `analytics.export.credit %@`, eleven `semanticMap.export.caveat.*` strings, `semanticMap.lens.cluster.caption`, `provenance.method.frusText`, `provenance.method.computed`, `analytics.export.plateAttribution` and `analytics.export.figure.seeData`. Each paragraph's keys are under it in the proof.
- **At its current length:** every paragraph stays, with what it says. Only the voice changes, so D1 (what a plate carries) does not decide this comparison.

**Before**

> Semantic map
>
> Berlin and the Soviet Union, 1961–1963 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM
>
> Corpus: the map is a bundled artifact covering all 314616 documents in the published series, and draws them whether or not a volume has been downloaded. Only the 3 volumes indexed on this device can be opened from it. The current scope covers 963 of those documents; every count in this export is taken inside that scope. In scope: the working corpus’s 963 documents on the map, in 3 volumes.
>
> How to read position: the projection preserves local similarity, so documents near each other are alike. Distances between far-apart regions are not meaningful, and neither is direction — there is no axis, no scale and no origin.
>
> This surface is experimental. The regions are detected by an AI model and a clustering algorithm, not by an editor, and their names are the most distinctive words in a sample of each region’s documents — not subject headings.
>
> Coverage: 140 regions cover 226557 documents. The other 88059 sit between regions and belong to none: a regions table cannot list them, and on the map they are drawn with no region name.
>
> Method: PCA-50 -> UMAP-2 (cosine) from 256 dimensions (neighbors 15), clustered with HDBSCAN(min_cluster_size=250) over the 2-D embedding. Labels: c-TF-IDF over up to 300 stride-sampled documents per cluster (41670 read of 226557 clustered).
>
> Artifact: generated 2026-10-15, provenance 89481b1869da1880c599a6923df9a90bef19fc402c3db5a370ead2809b7e6101. The layout is pinned to a fixed seed, so the same artifact always draws the same map.
>
> Color lens in effect when this export was taken: Regions. The lens changes only what the points are colored by, never where they sit.
>
> The map artifact stores positions and region membership only — no document titles and no dates — so an export from it can name regions and counts, and cannot name a document.
>
> Color separates neighboring regions rather than naming them; the names are on the map.
>
> Frame: rendered at 1144 × 900 points, centered on grid (-16131, -5132) — 46230 × 36370 grid units in view. Those coordinates are the artifact’s own grid, recorded so this exact view can be restored; they are not a measurement, and the projection has no axis, no scale and no origin.
>
> Region names shown: 4 of 140, chosen to fit this plate. The app’s window is a different shape and re-runs the same rule against it, so a reader at the screen sees a different set of names — a region named here can be unnamed there, and the reverse.
>
> Read from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value was parsed out of printed prose, this app did the reading.
>
> Computed by this app rather than read from a source — a model or a scoring rule stands between the volumes and this figure. Cite it as the app's output, not the record's.
>
> Foreign Relations of the United States, published by the Office of the Historian, U.S. Department of State. Public domain.
>
> The underlying numbers are available as a CSV export from FRUS Explorer, with the full method statement.

**After**

> Semantic map
>
> Berlin and the Soviet Union, 1961–1963 · FRUS Explorer 1.1 · Dec 5, 2026 at 12:00 PM
>
> Corpus: the map comes with FRUS Explorer and places all 314,616 documents in the published series, whether or not you have downloaded their volumes. You can open a document from the map only if its volume is indexed on this device, and 3 volumes are. This export covers your working corpus, 963 documents in those 3 volumes, and every count in it is taken inside that corpus.
>
> How to read position: documents near each other on the map discuss similar things. Distances between far-apart regions mean nothing, and neither does direction; the map has no axes, no scale, and no origin.
>
> The semantic map is experimental. An AI model and a clustering algorithm detected its regions, not an editor. Each region's name is the most distinctive words in a sample of its documents, not a subject heading.
>
> Coverage: 140 regions hold 226,557 documents. The other 88,059 documents sit between regions and belong to none, so the regions table does not list them, and the map draws them without a region name.
>
> Method: an AI model turns each document's text into 256 numbers, which PCA and UMAP reduce to two (cosine distance, 15 neighbors). HDBSCAN groups dense areas of at least 250 documents into regions, and c-TF-IDF names each one from up to 300 of its documents: 41,670 in all.
>
> Data file: made on October 15, 2026, and identified by the fingerprint in the CSV. Its layout uses a fixed starting point for its random choices, so the same data file always draws the same map.
>
> Color lens: Regions, as you chose when you made this export. A lens changes only the points' colors, never where they sit.
>
> The map's data file holds only each document's position and region, with no titles or dates, so this export can name regions and count documents but cannot name a document.
>
> Color separates neighboring regions rather than naming them; the names are on the map.
>
> Frame: drawn at 1,144 × 900 points and centered on (−16,131, −5,132) in the data file's own grid, with 46,230 × 36,370 grid units in view. FRUS Explorer records these coordinates so this exact view can be restored; they are not a measurement.
>
> Region names shown: 4 of 140, chosen to fit this plate. FRUS Explorer's window has a different shape, and the same rule may name other regions there. A region named here can be unnamed on screen, and the reverse.
>
> Read from the text and editorial apparatus of the FRUS volumes, and from no other source. Where a value was drawn from printed prose, FRUS Explorer did the reading.
>
> Computed by FRUS Explorer rather than read from a source: an AI model or a scoring rule stands between the volumes and this figure. Cite it as FRUS Explorer's output, not the record's.
>
> Foreign Relations of the United States, published by the Office of the Historian, U.S. Department of State. Public domain.
>
> You can export this figure's numbers from FRUS Explorer as a CSV, with the full method statement.

**What changed, and why**
1. Every count the app computes has its commas: 314,616, 226,557, 88,059, 41,670, 1,144, 16,131 and the grid's spans (D2.5, A19).
2. "a bundled artifact", "the map artifact", "Artifact:" → "comes with FRUS Explorer", "the map's data file", "Data file:"; the fingerprint goes to the CSV, where the method statement is; "2026-10-15" → "October 15, 2026". The reader knows FRUS, not the app's insides (D2.1, A14).
3. "this app" and "The app's window", in text that leaves the app → "FRUS Explorer" (D2.6).
4. "has been downloaded", "a reader at the screen", "when this export was taken" → "you have downloaded", "you", "you chose when you made this export" (D2.2, A1).
5. "This surface" → "The semantic map"; "can be opened from it" → "You can open a document from the map" (A4).
6. The method in what the reader sees, each algorithm named where its sentence says what it does, so a reader can cite it: "PCA-50 -> UMAP-2 (cosine) from 256 dimensions" → "an AI model turns each document's text into 256 numbers, which PCA and UMAP reduce to two"; "the projection preserves local similarity" → "documents near each other on the map discuss similar things"; "pinned to a fixed seed" → "uses a fixed starting point for its random choices". Plain words cost words that symbols did not: the method paragraph grows from 29 words to 42, and the rest of the plate gives them back (A7, A17).
7. Who did it: "a model" → "an AI model", and the method's first step named as the AI model's (A2).
8. "963 documents" was stated twice in one paragraph, and "no axis, no scale and no origin" in two; each is now stated once (A18).
9. Em dashes → semicolons and colons; the serial comma in "no axes, no scale, and no origin" (A12).
10. "are not meaningful" → "mean nothing"; "rendered" → "drawn"; "parsed out of" → "drawn from"; "re-runs the same rule against it" → "the same rule may name other regions there" (A5).
11. "The regions are detected …, and their names are …" and the 46 words on the window's names each split into claims of a sentence apiece, with an actor first: "An AI model and a clustering algorithm detected its regions" (A15, A2).
12. No contractions: the plate leaves the app, and a reader may quote it (D2.3).
13. "The other 88059 sit between regions" → "The other 88,059 documents sit between regions": a count names its set (A16).

- **Facts stated twice** (read by hand): before 2, after 0.

<!-- figures 1.1 -->
| | Words (budget 100), without the title and the credit | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|
| Before | 477 | 3 | 2 | 8 | 2 |
| After | 468 | 0 | 0 | 0 | 0 |
<!-- /figures -->

### 1.2 The series' chronology: how a document is dated

- **Where a reader meets it:** a paragraph of the plate printed under the series' chronology when you export its figure, here over the whole series. It is the export's text exactly: `Docs/EditableContent/Proofs/series-chronology.md`, §1.
- **Kind:** plate line. One paragraph of a plate, so no budget of its own.
- **Keys:** `seriesMaps.chronology.export.dating %@`, `FRUSCoreKit/Semantic/SeriesMapsExport.swift`, with the series' first year.

**Before**

> Dating: each document is drawn on the day it is dated, read from its frus:doc-dateTime-min and -max by the app’s own rule for a day, and only when both name one day on or after 1 January 1860. A document dated earlier, or to a span of days, months or years, is counted and not drawn.

**After**

> Dating: each document is drawn on the day the editors dated it, as FRUS Explorer reads their date range. A document is drawn only if that range is a single day on or after January 1, 1860. A document dated earlier, or to a span of days, months, or years, is counted but not drawn.

**What changed, and why**
1. "its frus:doc-dateTime-min and -max" → "their date range for it": no attribute names where a reader sees them (A14).
2. "the day it is dated" → "the day the editors dated it", and "the app's own rule for a day" → "as FRUS Explorer reads their date range": what the editors did and what the app derived, each with its actor (A3, A2).
3. "the app's" → "FRUS Explorer": the plate leaves the app (D2.6).
4. "1 January 1860" → "January 1, 1860", the American order the plate's own credit line uses ("Dec 5, 2026"). D2's choice names spelling; whether it covers dates is the owner's to say (D2.4).
5. The serial comma: "days, months, or years" (A12).
6. The 37-word first sentence splits in two, one claim to each (A15).

- **Facts stated twice** (read by hand): before 0, after 0.

<!-- figures 1.2 -->
| | Words (no budget) | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|
| Before | 55 | 1 | 2 | 0 | 0 |
| After | 53 | 0 | 0 | 0 | 0 |
<!-- /figures -->

### 1.3 A search's method appendix: a count that reached the ceiling

- **Where a reader meets it:** the method appendix of your searches (Settings ▸ Export Research Data), in its Markdown table's notes, when one search counted as many documents as the app counts.
- **Kind:** export line. No budget.
- **Keys:** `appendix.caveat.floor.one`, `FRUSCoreKit/Export/QueryMethodAppendix.swift`. The ceiling is 7,500 documents (the file's own doc comment).

**Before**

> One search hit the app’s row ceiling. Its count is shown as “at least N” and is a floor, not a total — do not sum it with the others.

**After**

> One search reached the most documents FRUS Explorer counts for a search, 7,500. Its count is shown as “at least 7,500”: a lower bound, not a total, so do not add it to the other counts.

**What changed, and why**
1. "the app's" → "FRUS Explorer": the appendix leaves the app (D2.6).
2. "row ceiling" → "the most documents FRUS Explorer counts for a search, 7,500": a database's rows are machine detail (A14), and the number the point needs is given (A16).
3. "a floor" → "a lower bound" (A17).
4. "hit" → "reached"; "sum it with the others" → "add it to the other counts" (A5).
5. "— do not sum it" → ", so do not add it": the reason leads to the instruction (A8, A12).

- **Facts stated twice** (read by hand): before 0, after 0.

<!-- figures 1.3 -->
| | Words (no budget) | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|
| Before | 29 | 0 | 0 | 0 | 0 |
| After | 34 | 0 | 0 | 0 | 0 |
<!-- /figures -->

### 1.4 A collection's export: a label the compiler renamed

- **Where a reader meets it:** the note about this collection, printed in its PDF, Word and HTML exports, when you rename one of the labels the export prints. Here the compiler called the headnote "Introduction".
- **Kind:** export line. No budget.
- **Keys:** `collection.note.labels.one` and `collection.note.labels.pair`, `FRUSCoreKit/Collections/CollectionGeneratedBlocks.swift`.

**Before**

> One label uses the collection author’s own word in place of the app’s default: _Introduction_ for Headnote.

**After**

> One label uses the collection author’s own word in place of FRUS Explorer’s default: _Introduction_ for Headnote.

**What changed, and why**
1. "the app's default" → "FRUS Explorer's default": the export leaves the app (D2.6). This sentence is your own wording from 12-03, quoted in Appendix A's rule 5, so this item asks whether D2's sixth choice reaches your own edits.

- **Facts stated twice** (read by hand): before 0, after 0.

<!-- figures 1.4 -->
| | Words (no budget) | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|
| Before | 17 | 0 | 0 | 0 | 0 |
| After | 17 | 0 | 0 | 0 | 0 |
<!-- /figures -->

### 1.5 A trip packet's inquiry draft: a library with no confirmed contact

- **Where a reader meets it:** an Archives Visit's packet, in the advance inquiry drafted to the Lyndon B. Johnson Presidential Library, under "Before you write:", which is addressed to you and not to the library. The packet prints it for every presidential library, since the app confirms no library's address or email.
- **Kind:** export line. No budget.
- **Keys:** none: the line is written in English in `FRUSCoreKit/TripPacket/TripPacketExporter.swift` (`inquiryDrafts`), and nothing in EditableContent shows it.

**Before**

> This app holds no confirmed postal address or reference email for Lyndon B. Johnson Presidential Library, so this draft has no recipient yet — find the current contact on its own pages below before you send it.

**After**

> FRUS Explorer has no confirmed postal address or reference email for the Lyndon B. Johnson Presidential Library, so this draft has no recipient yet. Find the current contact on the library’s own pages, linked below, before you send it.

**What changed, and why**
1. "This app" → "FRUS Explorer": the packet leaves the app (D2.6).
2. "for Lyndon B. Johnson Presidential Library" → "for the Lyndon B. Johnson Presidential Library": the sentence was written without the name it joins, which needs its article (A20).
3. "— find the current contact" → a sentence of its own, saying what you can do (A12, A15, A1).
4. "on its own pages" → "on the library's own pages" (A4).
5. "holds" → "has" (A5).

- **Facts stated twice** (read by hand): before 0, after 0.

<!-- figures 1.5 -->
| | Words (no budget) | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|
| Before | 36 | 0 | 0 | 0 | 0 |
| After | 39 | 0 | 0 | 0 | 0 |
<!-- /figures -->

### 1.6 Person Analytics' CSV: how a person is counted

- **Where a reader meets it:** the method block at the head of a Person Analytics CSV, and on the figure's plate.
- **Kind:** export line. No budget.
- **Keys:** `personAnalytics.export.caveat.identity`, `FRUSExplorer/Analytics/PersonAnalyticsView.swift`.

**Before**

> Identity: mentions are grouped by the app’s person authority, so spelling variants and name forms for one individual merge into a single identity. The person id column is that grouped identity.

**After**

> Identity: FRUS Explorer groups mentions by its own list of the people the volumes name, so different spellings and forms of one person’s name count as one person. The person id column identifies that person.

**What changed, and why**
1. "the app's" → "FRUS Explorer": the CSV leaves the app (D2.6).
2. "the app's person authority" → "its own list of the people the volumes name": an authority file is a cataloger's term, explained where it is used (A17).
3. "mentions are grouped by" → "FRUS Explorer groups mentions by" (A2).
4. "merge into a single identity", "that grouped identity" → "count as one person", "identifies that person" (A5, A4).

- **Facts stated twice** (read by hand): before 0, after 0.

<!-- figures 1.6 -->
| | Words (no budget) | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|
| Before | 31 | 0 | 0 | 0 | 0 |
| After | 35 | 0 | 0 | 0 | 0 |
<!-- /figures -->

### 1.7 The Word Cloud's CSV: what "Distinctive" ranks by

- **Where a reader meets it:** the ranking line at the head of the Word Cloud's CSV when you export it with Distinctive chosen.
- **Kind:** export line. No budget.
- **Keys:** `wordcloud.export.axis.keyness`, `FRUSExplorer/Analytics/WordCloud/WordCloudView.swift`.

**Before**

> Ranked by keyness (log-likelihood) against the bundled FRUS corpus reference

**After**

> Ranked by keyness (log-likelihood): how clearly each word stands out here against the whole FRUS series.

**What changed, and why**
1. "keyness" is explained where it appears, after the statistic's name a reader would cite (A17, A7).
2. "the bundled FRUS corpus reference" → "the whole FRUS series": the reader knows the series, not the reference file that comes with the app (D2.1, A14).
3. A full sentence, with its full stop (A11).

- **Facts stated twice** (read by hand): before 0, after 0.

<!-- figures 1.7 -->
| | Words (no budget) | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|
| Before | 10 | 0 | 0 | 0 | 0 |
| After | 16 | 0 | 0 | 0 | 0 |
<!-- /figures -->

### 1.8 Archival Analytics' CSV: how central-file numbers are grouped

- **Where a reader meets it:** the method block at the head of an Archival Analytics CSV, and on the ranking's plate.
- **Kind:** export line. No budget.
- **Keys:** `archival.export.caveat.grain.v2`, `FRUSCoreKit/Analytics/Export/ArchivalAnalyticsExport.swift`.

**Before**

> Grain: central-file rows are one unit deep. A decimal file number (763.72) stands for itself; subject-numeric designators are grouped to their category and number (POL 27 VIET S and POL 27 ARAB-ISR both count under POL 27), or to their category alone when they have no number (POL US-USSR counts under POL). A grouped row’s own leaves, with their counts, are listed under the chart in the app. A volume citing two designators in one group counts once for the group.

**After**

> Grain: the chart groups central files one level deep. A decimal file number, such as 763.72, counts as itself. A subject-numeric file counts under its category and number, so POL 27 VIET S and POL 27 ARAB-ISR both count under POL 27. A file with no number counts under its category alone, so POL US-USSR counts under POL. FRUS Explorer lists the files in each group, with their counts, under the chart. A volume that cites two files in one group counts once for that group.

**What changed, and why**
1. "central-file rows are one unit deep" → "the chart groups central files one level deep": a table's rows are the app's insides (D2.1, A14).
2. "designators", "leaves" → "files", "the files in each group": the profession's word for what the editors cite (A6).
3. "stands for itself" → "counts as itself"; "are grouped to" → "counts under" (A5).
4. "are listed under the chart in the app" → "FRUS Explorer lists … under the chart": who lists them, and the CSV leaves the app (A2, D2.6).
5. The 41-word middle sentence splits into three, claims a reader can check one at a time (A15).

- **Facts stated twice** (read by hand): before 0, after 0.

<!-- figures 1.8 -->
| | Words (no budget) | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|
| Before | 77 | 1 | 0 | 0 | 0 |
| After | 82 | 0 | 0 | 0 | 0 |
<!-- /figures -->

## 2. First-run and error text

### 2.1 The first run: the welcome

- **Where a reader meets it:** the first screen the app shows on a new device, before anything is downloaded.
- **Kind:** caption. Its budget is 40 words (§3.3); the title and the line under it are one screen.
- **Keys:** `onboarding.welcome.title` and `onboarding.welcome.body`, `FRUSExplorer/Onboarding/OnboardingView.swift`.

**Before**

> Welcome to FRUS Explorer
>
> The official documentary record of U.S. foreign policy since 1861 — searchable and enriched, on your device.

**After**

> Welcome to FRUS Explorer
>
> The official documentary record of U.S. foreign policy since 1861, searchable and enriched on your device.

**What changed, and why**
1. The dash → a comma (A12).

- **Shown both ways:** read word for word, D2's sixth choice would make the title "Welcome to the app". The trial keeps the name where it is a name (a title, the welcome, the About screen) and writes "the app" where the app acts in a sentence. Which reading is D2's is yours to rule.
- **Facts stated twice** (read by hand): before 0, after 0.

<!-- figures 2.1 -->
| | Words (budget 40) | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|
| Before | 20 | 0 | 0 | 0 | 0 |
| After | 20 | 0 | 0 | 0 | 0 |
<!-- /figures -->

### 2.2 Browse: a section that would not load

- **Where a reader meets it:** a volume's page in Browse, in place of a section's list of documents, when the app cannot read the list.
- **Kind:** empty state. Its budget is 25 words (§3.3).
- **Keys:** `browser.compilation.loadFailed.detail`, `FRUSExplorer/Browser/CompilationDocumentsPresentation.swift`.

**Before**

> FRUS Explorer could not read this section from its search index. Retry below; if it keeps failing, index this volume again.

**After**

> The app couldn’t read this section from its search index. Retry below; if that keeps failing, index this volume again.

**What changed, and why**
1. "FRUS Explorer" → "The app": on screen the app is "the app" (D2.6).
2. "could not" → "couldn't": a screen, where the text is conversational (D2.3).
3. "if it keeps failing" → "if that keeps failing": "it" could be the app, the section or the retry (A4).

- **Facts stated twice** (read by hand): before 0, after 0.

<!-- figures 2.2 -->
| | Words (budget 25) | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|
| Before | 21 | 0 | 0 | 0 | 0 |
| After | 20 | 0 | 0 | 0 | 0 |
<!-- /figures -->

### 2.3 Keeping volumes current: a download that failed

- **Where a reader meets it:** Settings, under a corrected volume the app is fetching, when the download fails. One line shows at a time, by its cause; the fourth and fifth end with the system's own description of the error, here two that iOS gives.
- **Kind:** alert. Its budget is 35 words (§3.3); the six lines are measured together, before and after alike.
- **Keys:** `settings.hub.corrections.failed.offline`, `.timedOut`, `.server`, `.other`, `.indexing` and `.noURL`, `FRUSExplorer/Settings/KeepingCurrentModel.swift`.

**Before**

> The download failed: no connection.
>
> The download failed: it timed out.
>
> The download failed: GitHub did not send the volume.
>
> The download failed: The network connection was lost.
>
> The volume downloaded, and indexing it failed: The file couldn’t be opened.
>
> This volume has no published copy to download.

**After**

> The download failed because this device isn’t connected to the internet.
>
> The download took too long, so the app stopped it. Try again on a steadier connection.
>
> The download failed because GitHub didn’t send the volume.
>
> The download failed: The network connection was lost.
>
> The volume downloaded, but the app couldn’t index it: The file couldn’t be opened.
>
> This volume has no published copy to download.

**What changed, and why**
1. "no connection." and "it timed out." → full sentences that give the reason (A11, A8).
2. "it timed out" → "took too long, so the app stopped it"; "indexing it failed" → "the app couldn't index it": each says who did what (A5, A2).
3. "Try again on a steadier connection": what you can do next (A1).
4. "did not", "is not" → "didn't", "isn't" (D2.3).

- **Facts stated twice** (read by hand): before 0, after 0.
- **Left as it is:** the system's description after a colon keeps its own capital, since the app does not write it.

<!-- figures 2.3 -->
| | Words (budget 35) | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|
| Before | 48 | 0 | 0 | 0 | 0 |
| After | 66 | 0 | 0 | 0 | 0 |
<!-- /figures -->

### 2.4 The semantic map: a lasso around nothing in scope

- **Where a reader meets it:** the semantic map, after you draw a lasso around documents that all lie outside the scope you chose.
- **Kind:** empty state. Its budget is 25 words (§3.3).
- **Keys:** `semanticMap.lasso.emptyInScope` and `semanticMap.lasso.emptyInScope.detail`, `FRUSExplorer/Semantic/Map/SemanticMapSpikeView.swift`.

**Before**

> Nothing in scope here
>
> Everything you enclosed is outside the current scope. Widen the scope, or draw around the coloured documents.

**After**

> Nothing in scope here
>
> Everything you drew around is outside the current scope. Widen the scope, or draw around the colored documents.

**What changed, and why**
1. "coloured" → "colored" (D2.4).
2. "enclosed" → "drew around", the verb the next sentence uses for the same act (A5).

- **Facts stated twice** (read by hand): before 0, after 0.

<!-- figures 2.4 -->
| | Words (budget 25) | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|
| Before | 21 | 0 | 0 | 0 | 0 |
| After | 22 | 0 | 0 | 0 | 0 |
<!-- /figures -->

### 2.5 Collocates: too few words to rank

- **Where a reader meets it:** Search ▸ Collocates, when no word near your matches reaches the minimum count, here 3.
- **Kind:** empty state. Its budget is 25 words (§3.3).
- **Keys:** `search.collocation.unavailable.floor %lld`, `FRUSExplorer/Search/CollocationView.swift`.

**Before**

> No word appears at least 3 times near your matches. A word used once or twice can top a ranking while telling you nothing about the documents, so nothing is ranked. Widen the window or run a broader search to give this more text to read.

**After**

> No word appears at least 3 times near your matches, so Collocates ranks nothing: a word used once or twice can top a ranking while telling you nothing about the documents. Widen the window or run a broader search to give Collocates more text to read.

**What changed, and why**
1. "so nothing is ranked" → "so Collocates ranks nothing", next to the condition that causes it, with the reason after (A2, A8).
2. "to give this more text" → "to give Collocates more text" (A4).

- **Facts stated twice** (read by hand): before 0, after 0.

<!-- figures 2.5 -->
| | Words (budget 25) | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|
| Before | 45 | 0 | 0 | 0 | 0 |
| After | 45 | 0 | 0 | 0 | 0 |
<!-- /figures -->

### 2.6 The reader: a document whose volume is not on the device

- **Where a reader meets it:** opening a document from a link, a note or a collection when its volume, here `frus1961-63v05`, has not been downloaded.
- **Kind:** empty state. Its budget is 25 words (§3.3).
- **Keys:** `document.volumeMissing.detail`, with the volume's id interpolated.

**Before**

> This document is in frus1961-63v05, which is not on this device. Download the volume from the Browse tab to read it.

**After**

> This document is in FRUS, 1961–1963, vol. V, Soviet Union, which isn’t on this device. Download that volume from the Browse tab to read the document.

**What changed, and why**
1. "frus1961-63v05" → "FRUS, 1961–1963, vol. V, Soviet Union": the short form a researcher cites, where the id is the app's (A14), with the volume's subject (A9).
2. "is not" → "isn't" (D2.3).
3. "to read it" → "to read the document": "it" could be the volume (A4).

- **Facts stated twice** (read by hand): before 0, after 0.

<!-- figures 2.6 -->
| | Words (budget 25) | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|
| Before | 22 | 0 | 0 | 0 | 0 |
| After | 25 | 0 | 0 | 0 | 0 |
<!-- /figures -->

## 3. Captions on the main paths

### 3.1 Search: what Meaning search ranks by

- **Where a reader meets it:** the line above Meaning search's results, searching the whole series.
- **Kind:** caption. Its budget is 40 words (§3.3).
- **Keys:** `search.meaning.strip.base`, `FRUSCoreKit/Search/SemanticSearchCopy.swift`.

**Before**

> Meaning search (experimental): ranked by what your question means, across the whole series — your exact words may not appear. Front matter and chapter headings are not reachable this way.

**After**

> Meaning search (experimental): results are ranked by what your question means, across the whole series, so your exact words may not appear. Meaning search can’t reach front matter or chapter headings.

**What changed, and why**
1. "ranked by …" → "results are ranked by …": a clause with its subject (A11).
2. "— your exact words may not appear" → ", so your exact words may not appear": the reason, joined to what it explains (A12, A8).
3. "are not reachable this way" → "Meaning search can't reach" (A4, D2.3).

- **Facts stated twice** (read by hand): before 0, after 0.

<!-- figures 3.1 -->
| | Words (budget 40) | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|
| Before | 29 | 0 | 0 | 0 | 0 |
| After | 31 | 0 | 0 | 0 | 0 |
<!-- /figures -->

### 3.2 The reader: citing a volume you added from a file

- **Where a reader meets it:** under the formatted citation, when you cite a document from a volume you added to the app yourself rather than downloading it from the catalog.
- **Kind:** caption. Its budget is 40 words (§3.3).
- **Keys:** `citation.sideloaded.note`, `FRUSExplorer/DocumentView/DocumentViewModel.swift`.

**Before**

> This volume was side-loaded, not downloaded from the published catalogue. The app cannot confirm it is published, so no history.state.gov link is included — check the citation before using it.

**After**

> You added this volume from a file; it wasn’t downloaded from the published catalog. The app can’t confirm it’s published, so the citation has no history.state.gov link. Check the citation before you use it.

**What changed, and why**
1. "catalogue" → "catalog" (D2.4).
2. "was side-loaded" → "You added this volume from a file": the reader's own act, in words that are not the app's (D2.1, D2.2, A1).
3. "cannot", "it is", "was not" → "can't", "it's", "wasn't" (D2.3).
4. "no history.state.gov link is included" → "the citation has no history.state.gov link" (A2).
5. "— check the citation" → a sentence of its own (A12).

- **Facts stated twice** (read by hand): before 0, after 0.

<!-- figures 3.2 -->
| | Words (budget 40) | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|
| Before | 31 | 0 | 0 | 0 | 0 |
| After | 36 | 0 | 0 | 0 | 0 |
<!-- /figures -->

### 3.3 The reader: a document a correction removed

- **Where a reader meets it:** reviewing a volume after its update, beside a document you had marked up that the new volume no longer holds.
- **Kind:** caption. Its budget is 40 words (§3.3).
- **Keys:** `document.review.vanished`.

**Before**

> This document is no longer in the volume — either a volume update removed it, or a change to how the app reads the volume no longer finds it. Everything you attached to it is kept until you remove it.

**After**

> This document is no longer in the volume: the Office of the Historian’s correction removed it, or the app reads the volume differently now and no longer finds it. Everything you attached to the document stays until you remove it.

**What changed, and why**
1. "a volume update removed it" → "the Office of the Historian's correction removed it": who changed the volume, kept apart from what the app does (A3, A9).
2. "a change to how the app reads the volume no longer finds it" → "the app now reads the volume differently and no longer finds it": the app as the subject of its own act (A2).
3. The dash → a colon (A12).
4. "attached to it is kept" → "attached to the document stays" (A4, A5).

- **Facts stated twice** (read by hand): before 0, after 0.

<!-- figures 3.3 -->
| | Words (budget 40) | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|
| Before | 39 | 0 | 0 | 0 | 0 |
| After | 40 | 0 | 0 | 0 | 0 |
<!-- /figures -->

### 3.4 Collections: a smart collection's documents

- **Where a reader meets it:** a smart collection's list of documents in the collection editor, which stays empty until you export.
- **Kind:** empty state. Its budget is 25 words (§3.3).
- **Keys:** `collection.editor.docs.smartEmpty`.

**Before**

> This is a smart collection. Its documents are resolved from the linked saved search when you export — use Export in Actions below.

**After**

> This is a smart collection: when you export, the app runs its saved search, and the results become its documents. Use Export in Actions below.

**What changed, and why**
1. "are resolved from the linked saved search" → "the app runs its saved search again, and the results become its documents": what happens, by who does it, where "resolved" is the app's own word (D2.1, A14, A2).
2. "— use Export" → a sentence of its own that says what you can do (A12, A1).

- **Facts stated twice** (read by hand): before 0, after 0.

<!-- figures 3.4 -->
| | Words (budget 25) | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|
| Before | 22 | 0 | 0 | 0 | 0 |
| After | 25 | 0 | 0 | 0 | 0 |
<!-- /figures -->

### 3.5 Collections: adding documents from a volume not yet indexed

- **Where a reader meets it:** Add Documents, browsing a volume that has downloaded but has not been indexed.
- **Kind:** empty state. Its budget is 25 words (§3.3).
- **Keys:** `collection.addDocs.browse.notIndexed`.

**Before**

> This volume is downloaded but not yet indexed. Indexing normally starts right after download — give it a moment, or check Settings if it doesn’t.

**After**

> This volume is downloaded but not yet indexed. Indexing usually starts right after a download; give it a moment, or check Settings if it doesn’t.

**What changed, and why**
1. The dash → a semicolon (A12).
2. "normally" → "usually"; "after download" → "after a download" (A5).

- **Facts stated twice** (read by hand): before 0, after 0.

<!-- figures 3.5 -->
| | Words (budget 25) | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|
| Before | 24 | 0 | 0 | 0 | 0 |
| After | 25 | 0 | 0 | 0 | 0 |
<!-- /figures -->

### 3.6 Search: Meaning search offered after a keyword search finds nothing

- **Where a reader meets it:** Search, when a keyword search finds nothing and the search model is not yet on the device.
- **Kind:** caption. Its budget is 40 words (§3.3).
- **Keys:** `search.semantic.offer.body`, `FRUSExplorer/Search/SemanticSearchSharedViews.swift`.

**Before**

> Keyword search found nothing, but the app can also search by what an AI model detects your question to mean — including questions whose words never appear in the documents. This needs a one-time 310 MB model download that runs entirely on this device.

**After**

> Keyword search found nothing, but the app can also search by meaning: an AI model reads what your question means, so it can find documents that never use your words. The model is a one-time 310 MB download and runs entirely on this device.

**What changed, and why**
1. "by what an AI model detects your question to mean" → "by meaning: an AI model reads what your question means" (A5).
2. "— including questions whose words never appear" → "so it can find documents that never use your words": the reason, joined to the claim (A12, A8).
3. "This needs a one-time 310 MB model download" → "The model is a one-time 310 MB download" (A4).

- **Facts stated twice** (read by hand): before 0, after 0.

<!-- figures 3.6 -->
| | Words (budget 40) | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|
| Before | 42 | 0 | 0 | 0 | 0 |
| After | 43 | 0 | 0 | 0 | 0 |
<!-- /figures -->

### 3.7 A volume's page: the printed aids

- **Where a reader meets it:** Browse ▸ Annotations, which explains the editors' aids a volume prints and where the app shows them. The two lines are one paragraph on screen.
- **Kind:** caption. Its budget is 40 words (§3.3).
- **Keys:** `browser.annotations.practice.printedAids` and `browser.annotations.app.printedAids`, `FRUSExplorer/Browser/AnnotationsAxis.swift`.

**Before**

> Besides its documents, a volume prints front and back matter to help readers use it: a preface, lists of sources, abbreviations and persons, an index. A volume's page lists them under Front Matter and Back Matter, and the reader opens each one.

**After**

> Besides its documents, a volume prints front and back matter to help you use it: a preface; lists of sources, abbreviations, and persons; and an index. A volume's page lists them under Front Matter and Back Matter, and you can open each one.

**What changed, and why**
1. "to help readers use it", "the reader opens each one" → "to help you use it", "you can open each one" (D2.2, A1).
2. Semicolons between the list's items, and the serial comma inside its middle item (A12).

- **Facts stated twice** (read by hand): before 0, after 0.

<!-- figures 3.7 -->
| | Words (budget 40) | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|
| Before | 42 | 0 | 0 | 0 | 0 |
| After | 43 | 0 | 0 | 0 | 0 |
<!-- /figures -->

## 4. Popovers and Settings footers

### 4.1 Settings: what the semantic axis is, and what no one knows about it yet

- **Where a reader meets it:** Settings ▸ Semantic Match Feedback, the section "About this experiment", read before you give verdicts on related documents.
- **Kind:** settings footer. Its budget is 40 words (§3.3); the header and two paragraphs are one section.
- **Keys:** `settings.semanticFeedback.about.header`, `settings.semanticFeedback.what` and `settings.semanticFeedback.unknown`, `FRUSExplorer/Settings/SemanticFeedbackView.swift`. No values are interpolated.

**Before**

> About this experiment
>
> The “Semantically similar (experimental)” axis in Related Documents finds documents by an AI model’s scoring of the meaning of their language rather than by citations or archival provenance. It contributes to every Related Documents list unless you lower its weight there. It is still experimental: how well it works on nineteenth-century material is not established, which is what the verdicts below are for.
>
> What we do not know is how good it is before 1900. The automatic check we can run relies on the editors’ cross-references, and that citation style only becomes common after 1945 — so it reaches barely 500 early documents out of the whole corpus. Nineteenth-century volumes are exactly where this axis is meant to help most, and exactly where nothing has measured it.

**After**

> About the “Semantically similar” axis
>
> The “Semantically similar (experimental)” axis in Related Documents finds documents whose language an AI model scores as close in meaning, rather than by citations or archival provenance. It contributes to every Related Documents list unless you lower its weight there. It’s still experimental: no one has measured how well it works on nineteenth-century material, and that’s what your verdicts below are for.
>
> The app’s automatic check can’t answer that question. It relies on the editors’ cross-references, and that citation style became common only after 1945, so the check reaches barely 500 early documents in the whole series. Nineteenth-century volumes are where the axis should help most, and where nothing has measured it yet.

**What changed, and why**
1. "What we do not know", "The automatic check we can run" → "The app's automatic check can't answer that question": the app never says "we", and on screen it is "the app" (D2.6).
2. "It is", "do not", "that is" → "It's", "can't", "that's": this is a screen, and the text is conversational (D2.3, A13).
3. "is not established" → "no one has measured": the sentence says who has not done it (A2).
4. "how good it is", "so it reaches" → the question named once, and "the check reaches" (A4).
5. "— so it reaches" → ", so the check reaches" (A12).
6. "is meant to help most" → "should help most"; "only becomes common" → "became common only" (A5).
7. "exactly where … and exactly where" → "where … and where": the reason is stated, not pressed (A8).
8. "the verdicts below" → "your verdicts below" (D2.2, A1).
9. "out of the whole corpus" → "in the whole series": the reader knows the series, not the app's corpus (D2.1).
10. The section's header, "About this experiment" → "About the “Semantically similar” axis": it names the feature as Related Documents shows it (A10).

- **Facts stated twice** (read by hand): before 1, after 0. The first paragraph says how well the axis works on nineteenth-century material is not established, and the second says it again ("What we do not know is how good it is before 1900"); after, the second paragraph opens on the check instead.
- **Left for the owner:** "barely 500 early documents" names no set (A16): the source does not say whether "early" means before 1900 or before 1945, and the trial does not guess.

<!-- figures 4.1 -->
| | Words (budget 40) | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|
| Before | 126 | 0 | 0 | 0 | 1 |
| After | 116 | 0 | 0 | 0 | 0 |
<!-- /figures -->

### 4.2 Settings: compacting the search index

- **Where a reader meets it:** Settings ▸ Volumes & Storage, under the button that compacts the index.
- **Kind:** settings footer. Its budget is 40 words (§3.3).
- **Keys:** `settings.storage.compact.caveat`, `FRUSExplorer/Settings/MacVolumesStorageHub.swift`.

**Before**

> Rewrites the index to give the free space back. Searching is unavailable while it runs — usually a few seconds, longer on a large library. Nothing you have written is affected.

**After**

> Rewrites the search index to return its unused space to your device. You can’t search while it runs, which usually takes a few seconds, longer on a large library. Nothing you’ve written changes.

**What changed, and why**
1. "the index" → "the search index": the reader knows what it is for, not what the app keeps inside (D2.1).
2. "to give the free space back" → "to return its unused space to your device"; "is affected" → "changes" (A5).
3. "Searching is unavailable" → "You can't search" (D2.2, A1).
4. "have written" → "you've written" (D2.3).
5. "— usually a few seconds" → ", which usually takes a few seconds" (A12).

- **Facts stated twice** (read by hand): before 0, after 0.

<!-- figures 4.2 -->
| | Words (budget 40) | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|
| Before | 30 | 0 | 0 | 0 | 0 |
| After | 33 | 0 | 0 | 0 | 0 |
<!-- /figures -->

### 4.3 Browse: the help on the All Volumes tile

- **Where a reader meets it:** on the Mac, the help tag that appears when the pointer rests on Browse's All Volumes tile.
- **Kind:** caption. Its budget is 40 words (§3.3).
- **Keys:** `browser.corpus.tile.catalogue.help`, `FRUSExplorer/Browser/CorpusView.swift`. The tile itself is titled "All Volumes".

**Before**

> One catalogue of every volume — search it, or arrange it by title, publication year, era, or length

**After**

> One catalog of every volume: search it, or arrange it by title, publication year, era, or length.

**What changed, and why**
1. "catalogue" → "catalog" (D2.4).
2. The dash → a colon, and a full stop (A12).

- **Facts stated twice** (read by hand): before 0, after 0.

<!-- figures 4.3 -->
| | Words (budget 40) | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|
| Before | 17 | 0 | 0 | 0 | 0 |
| After | 17 | 0 | 0 | 0 | 0 |
<!-- /figures -->

### 4.4 The Word Cloud: the two numbers on each row

- **Where a reader meets it:** the Word Cloud's information popover, under "The numbers", when the cloud ranks by Distinctive.
- **Kind:** info popover. Its budget is 80 words (§3.3).
- **Keys:** `wordcloud.info.keyness.numbers.detail`, `FRUSExplorer/Analytics/WordCloud/WordCloudView.swift`.

**Before**

> Each row carries two numbers, and they answer different questions. The score on the right is log-likelihood (G²). It measures how strong the evidence is that the difference is real, and the list is ranked on it. “38× more often here” is the effect size: how much more often the word is used here than across the corpus, per word of text. G² grows with the amount of text, so a long volume scores higher than a short collection for the same effect. When you compare two scopes, compare the multiples. A word marked “unpriced” occurs too rarely across the corpus to be counted in the reference, so its multiple is an upper bound.

**After**

> Each row shows two numbers, and they answer different questions. The score on the right, log-likelihood (G²), measures how strong the evidence is that the difference is real, and the list is ranked by it. “38× more often here” is the effect size: how much more often the word is used here than across the whole series, per word of text. The score grows with the amount of text, so a long volume scores higher than a short collection for the same effect. When you compare two scopes, compare the multiples. A word marked “unpriced” is too rare across the series to be counted in the reference, so its multiple is an upper bound.

**What changed, and why**
1. "across the corpus" → "across the whole series", twice: the reader knows the series, not the app's reference corpus (D2.1).
2. "It measures …" and "G² grows" → the score named where "it" and a symbol stood (A4).
3. "carries" → "shows"; "ranked on it" → "ranked by it" (A5).

- **Facts stated twice** (read by hand): before 0, after 0.

<!-- figures 4.4 -->
| | Words (budget 80) | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|
| Before | 113 | 0 | 0 | 0 | 0 |
| After | 113 | 0 | 0 | 0 | 0 |
<!-- /figures -->

### 4.5 Settings: the research export's search appendix

- **Where a reader meets it:** Settings ▸ Export Research Data, under the switch that adds the appendix of your searches.
- **Kind:** settings footer. Its budget is 40 words (§3.3).
- **Keys:** `settings.export.appendix.footer`, `FRUSExplorer/Export/ResearchDataExportView.swift`. The ceiling is 7,500 documents, as in item 1.3.

**Before**

> Every search you ran, in a Markdown table and a CSV. Each row gives the scope the search ran under and how many volumes were indexed at the time. Counts that hit the app’s row ceiling appear as “at least N”, so a partial result is never printed as a total.

**After**

> Every search you ran, in a Markdown table and a CSV. Each row lists the scope the search ran under and how many volumes were indexed at the time. A search that reached the app’s limit of 7,500 counted documents shows its count as “at least 7,500”, so a partial count is never printed as a total.

**What changed, and why**
1. "gives" → "lists": your own edits took "given" out of the app (A5).
2. "the app's row ceiling" → "the app's limit of 7,500 counted documents": a database's rows are machine detail (A14), and the number is the one the point needs (A16). On screen it stays "the app" (D2.6 changes nothing here).
3. "a partial result" → "a partial count", the thing the sentence is about (A4).

- **Facts stated twice** (read by hand): before 0, after 0.

<!-- figures 4.5 -->
| | Words (budget 40) | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|
| Before | 51 | 0 | 0 | 0 | 0 |
| After | 55 | 0 | 0 | 0 | 0 |
<!-- /figures -->

### 4.6 Settings: what Research History records

- **Where a reader meets it:** Settings ▸ Research Sessions, under the switch that records your research history.
- **Kind:** settings footer. Its budget is 40 words (§3.3).
- **Keys:** `settings.sessions.logging.footer.trail.v3`, `FRUSExplorer/Settings/ResearchSessionsView.swift`.

**Before**

> Despite the name, this switch covers everything the app can track about your work. That means the documents you open, the text of the searches you run, and the collections you export. The app keeps one record of each. The History screen, a project’s Recently Read and Recent Searches cards, its Documents Visited and Searches Run counts, and the Session Log all read those same records. The Session Log groups them into sessions, and a session ends after 30 minutes of inactivity. The records stay on this device, and in your private iCloud database if iCloud sync is on. Turn the switch off and all of that recording stops. Those surfaces will thin out and eventually empty. That is the switch working, not a fault. Anything recorded before you turned it off stays until you delete it.

**After**

> Despite its name, this switch covers everything the app can track about your work: the documents you open, the text of the searches you run, and the collections you export. The app keeps one record of each. The History screen, a project’s Recently Read and Recent Searches cards, its Documents Visited and Searches Run counts, and the Session Log all read those same records. The Session Log groups them into sessions, and a session ends after 30 minutes without activity. The records stay on this device, and in your private iCloud database if iCloud sync is on. When you turn the switch off, the recording stops, and those screens and cards empty over time; that’s the switch working, not a fault. Anything recorded before you turned it off stays until you delete it.

**What changed, and why**
1. "… about your work. That means the documents …" → one sentence with a colon; "Turn the switch off … Those surfaces … That is the switch working" → one sentence with a semicolon. Your sentences run about 18 words; these were chopped (A11).
2. "Those surfaces" → "those screens and cards": a surface is the app's word for its own parts (D2.1, A14).
3. "That is" → "that's" (D2.3).
4. "will thin out and eventually empty" → "empty over time"; "of inactivity" → "without activity" (A5).
5. "all of that recording" → "the recording" (A4).

- **Facts stated twice** (read by hand): before 0, after 0.
- **Internal names:** the two the script flags, before and after, are "iCloud", a product name its identifier pattern catches; read by hand, there are none.

<!-- figures 4.6 -->
| | Words (budget 40) | Sentences over 30 words | Internal names | Counts without commas | Facts stated twice |
|---|---|---|---|---|---|
| Before | 136 | 0 | 2 | 0 | 0 |
| After | 132 | 0 | 2 | 0 | 0 |
<!-- /figures -->
